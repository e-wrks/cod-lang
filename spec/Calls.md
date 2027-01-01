# Calls, effects and failures

## Callable selection and storage

Resolve a call in the selected module’s interpretation of the callable family. Check the actual operands against the applicable methods, including their types, modes, owners and access. A missing or ambiguous match is an error. A symbolic operator can name an ordinary library family and follows the same [overload resolution](#overload-resolution) rules. [Operator families](Source.md#symbolic-tokens-and-operations)

| Form | What the caller retains |
| --- | --- |
| Function value, `func …` | A selection of callable code. Its holder is lexical. |
| Functor value, `func … in O` | A selected receiver in O and a compatible function call operator. Its holder is lexical. |
| Lexical `action[…]` view | A loan of a selected receiver with a declared invocation signature, checked ceiling and incoming requirements. |
| Backed data field, e.g. `inner:func(A)->B in O` | A same-owner edge to the initialized receiver with its selected function call operator and checked access. Reading it forms a lexical functor view. |
| Typed `action` field | A same-owner receiver edge with the interpretation required to call it. Reading it forms a fresh lexical view. |
| `here` callback | Synchronous access to the specific defining activation, including the live lexical bindings its body uses. |

A lexical holder in a register or stack slot outside the graph may use a native entry address. In a lexically or regionally owned graph node, any stored callable selection uses a [tag for executable identity](Regions.md#executable-identity-in-graph-nodes). The same-owner receiver edge identifies the target object.

An ordinary function-value or functor-value holder cannot be embedded in a region, even inside a generic aggregate. Binding a compatible functor into a typed action field preserves the original receiver selection when the lexical holder is later rebound or expires. For a data field declared `inner:func(A)->B in O`, check every initialization and permitted rebind against the function signature, access and actual owner O. A procedure or a general action view that only promises an action fails this check, even with empty checked and incoming sets. Through a typed action field either callable kind can be invoked in an appropriate procedural context. A `here` callback may run or be forwarded only while its defining activation and its borrowed owners are live. [Callable storage](Storage.md#stored-fields) · [Direct lexical access](#direct-lexical-access)

### Owned callables

**[Decision for v0.5.2](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7874863424).** A [`functor` declaration](Source.md#owned-callable-declarations) introduces a named stateless receiver type with one invocation contract and one body. The same declaration supports a direct call and a call through an [owned callable](../docs/Glossary.md#owned-callable).

| Declaration | Direct call | Read-only receiver in O |
| --- | --- | --- |
| `functor isEmpty(n:UInt64) -> bool` | `isEmpty(0)` calls a function | `counted <&> isEmpty` prepares a function receiver for the mapper |
| `Manifest::functor readCopy() -> bool` | `readCopy()` calls a procedure under Manifest | `frame <\|> readCopy` prepares a procedure receiver under Manifest |

**Receiver state.** Only stateless owned callables can be declared with `functor` or `M::functor`. The parameters are invocation inputs. A procedure may use current dynamic bindings. Neither provides storage on the receiver. For a stateful owned callable, declare the fields on `data`, initialize the object and define its [`(())` method](#short-and-explicit-instance-receivers). Even a [read-only configuration field](../docs/IdiomaticCoD.md#keep-configuration-on-the-receiver) counts as receiver state. Calling that object requires an instance. Its type name alone supplies no implicit instance or direct call.

**Body.** Check the `functor` body as a function or procedure under its written contract. It has no implicit `self`, receiver owner or capture of an enclosing activation. Use an explicit receiver method when target identity matters. Invocation binders belong to each call. Both entries preserve argument modes, labels, checked departures, [forwarded placement](#forwarded-lexical-placement), result lifetimes, control destinations and cleanup. There is one logical invocation, including for a recursive call.

**Procedure requirements.** Check [admission](#asserting-and-forwarding-a-cap) at the declaration even when unused. At either entry require the complete [cap ceiling](#head-prerequisites-and-implementation-environments), including private symbols and unused permissions. A caller's supplies can discharge that invocation. They cannot repair a declaration that exceeds the cap. An empty cap still gives a procedure.

**Direct use.** Resolve the name in the selected [type view](Modules.md#visibility-and-family-identity). When it names this declaration, `F(args)` invokes the declared body without obtaining a receiver, choosing an owner or requiring allocation authority for F. The explicit arguments and body retain their ordinary effects and owner obligations. This call has no static receiver and adds no free overload candidate. A nearer lexical binding keeps its own call rules.

A plain declaration can also supply a [function value](../docs/Glossary.md#function-value), as in `func test = isEmpty`. A cap-qualified declaration cannot supply a function value or a standalone procedure value. An existing function value cannot acquire a receiver by being passed to an owned formal.

**Construction.** In a position requiring a compatible receiver, the bare name of a type T declared by either form supplies [`make ℩ T in O`](Source.md#singleton-construction) in the established owner O. Apply the same [target access and authority checks](Storage.md#read-only-singleton-results) as for the explicit request. Keep the [type-literal reading](Source.md#type-literals) for a formal expecting the type itself.

An enclosing binding or another operand can establish the owner. Require a unique solution and diagnose a conflict or missing placement at the use. For two unplaced operands, `action rule in g = readCopy <|> readRoute` supplies the owner for the whole expression. Never choose a cap, owner or overload from the current dynamic installations.

For `Parsing::functor readCopy() -> bool { … }`, both bindings select the same read-only receiver in g.

```cod
action copy in g = readCopy
Parsing::action selected = make ℩ readCopy in g
```

In `frame <|> readCopy`, the selected [choice operation](libraries/Monad.md#capabilities-for-composition) can establish g from frame. Check both operands under the same cap and require the operation evidence separately. Preserve written operand order and ordinary construction failure. Preparing a rule never enters its body. Sharing its receiver never caches an invocation result. Using an existing bound action retains its selection, including an ordinary explicitly constructed instance.

**Receiver use.** Invoking the selected read-only call operator enters the same body. For example, `copy()` retains the receiver in g while `readCopy()` needs no g. Both see the current dynamic installations. A lexical action or functor value borrows its selected receiver within the owner's lifetime. The binding acquires no independent release obligation. Apply the ordinary [graph storage and identity rules](Regions.md#executable-identity-in-graph-nodes) to a stored selection.

**Selection.** Check a bare declaration independently for each candidate. A function formal can select the plain entry, a compatible owned formal needs an established owner and authority, and `Type[F]` selects the type literal. These readings confer no overload priority. Diagnose a remaining tie. A typed local or an explicit singleton request can distinguish the intended argument.

Ordinary `func` and `proc` families supply no implicit receiver. A family with several overloads or extensions can keep its direct calls and use a [separately declared adapter](../design/CallableStorageAndHereAccess.md#migrating-a-named-family) for a required owned signature.

<a id="proposed-receiver-constraints-on-callable-views"></a>

<a id="proposed-capability-contracts-for-actions"></a>

### Capability contracts for actions

A callable may still state its incoming requirements with `from F`. An effect list alone supplies neither a nominal cap nor the evidence needed by [bind and choice](libraries/Monad.md#capabilities-for-composition).

A [cap](../docs/Glossary.md#capability) is a nominal declaration that establishes the incoming environment ceiling for actions declared under it. Its **capability** is the set of effect symbols those actions may require at invocation. Check the invocation contract, cap identity and any promised operation evidence on the same selection. A selected knowhow implementation supplies the evidence for a joint operation.

#### Cap declarations and parameters

```cod
export cap Parsing {
    using @input_rule,
    export here @reject() -> ⊥,
}
export cap Tracing { export proc @trace(offset:UInt64) }
export cap TextParser extends Parsing, Tracing {}
export cap Ordinary;
```

A cap declaration introduces one canonical static identity. In this example the visible free symbol `@input_rule` already exists. Each direct member declaration introduces a fresh symbol identity in its defining cap. A `using` entry includes an existing free or member symbol with its original contract and identity. It creates no super-cap relationship. A cap can extend several distinct super-caps. Reject cycles.

Form the capability by taking the union of directly declared symbols, included symbols and the capabilities of all super-caps. Count each canonical symbol identity once. No entries and no parents give the empty set. Include private symbols in this calculation. The [member publication](Source.md#cap-declarations-and-binders) determines whether clients can name the symbol and whether they can select its lexical family. Neither choice changes the incoming ceiling, admission or invocation requirements.

Two cap declarations with identical sets remain distinct. An alias preserves the original cap and symbol identities. Follow [member publication and lookup](Modules.md#selecting-cap-members). A cap has no instances, values, storage or runtime payload. It installs no handler and grants no checked exception permission, target access or allocation authority.

Use a visible qualified member wherever its symbol kind is permitted. For instance, `effect TextParser::@reject = () => { return 41:UInt64 }` supplies `behave Parsing::@reject()` within its dynamic extent. Qualification preserves the ordinary requirements of `behave`, `perform`, scalar reads and installations. A bare call of a here symbol still rejects. [Declaration forms](Source.md#cap-declarations-and-binders)

Use [the keyword `cap`](Source.md#cap-declarations-and-binders) for a cap parameter in a knowhow head or a generic declaration. Ordinary unmarked type parameters keep their type kind. A declared `cap M` in a generic clause contributes one slot in the ordinary order. Infer its actual from established input contracts or supply a compatible argument by position or label. A requirement mentioning M adds no slot. Neither `M::action` nor `with M` introduces M. Receiving an action cannot introduce M either.

For example, declare `knowhow Monad[cap M]` and apply it as `Monad[TextParser]`. In `∀[cap M, A, B, C, Monad[M], owner G]` there are five slots. Check the kind at each argument. Reject `Parser[UInt64]` for a cap parameter and reject `TextParser` as a value type. Check knowhow heads and conditional implementations with their declared kinds. The receiver and its `(())` method need no additional nominal membership declaration.

#### Inheriting knowhow implementations through caps

For a demand such as `Alternative[TextParser]`, follow the [knowhow relations](#knowhow-relations) in the selected interpretation. A matching mandatory reduction still redirects the demand first. During ordinary selection include applicable implementations for super-caps reached through `extends`. Mere symbol containment, `using` and a current installation contribute no such candidates. Keep other head arguments and conditional requirements subject to ordinary matching.

* Prefer an applicable explicit implementation for the actual cap over inherited ones. Within the same origin cap keep ordinary implementation specificity. Repeated paths to the same canonical implementation with the same substitution count once.
* Among inherited candidates prefer a strict descendant's implementation over its ancestor's. Distinct incomparable maxima require explicit resolution, for example an implementation on the joining cap. Report the demand, candidate origins and contributing paths. Neither parent order, path length nor method linearization decides the tie.
* Use a fallback implementation only if no ordinary implementation applies. Ambiguity or failure of a selected implementation cannot trigger a retry.

Check the inherited operation for the **actual sub-cap**. Preserve that cap wherever the head parameter governs a formal, result, required operation, stored continuation or invocation. Check the implementation body, prerequisite evidence, family-wide incoming requirements and lifetime obligations under that substitution. Keep independently fixed declarations fixed. An implementation that would lose an additional required symbol or return a weaker contract fails this check. Report the affected operation and sub-cap. Do not reinterpret an existing action as a different cap.

For example, an inherited choice on two TextParser actions still gives a TextParser action. It must account for trace even when the parent implementations use only input and rejection. A caller supplying only the parent symbols cannot invoke that result on the strength of the parent declaration. A caller covering TextParser also covers the symbols of Parsing. This inclusion does not change either action's nominal identity. [Two clients and a diamond](../design/ActionReceiverConstraints.md#what-does-a-sub-cap-inherit)

#### Asserting and forwarding a cap

| Form | Contract |
| --- | --- |
| `action x = expression` | Preserve an unambiguously established invocation, cap and public evidence. |
| `action x:[-> A] in G = expression` | Check invocation and placement. Retain the established cap and evidence. |
| `M::action x = expression` | Bind x locally under the declared cap M and infer the invocation. |
| `action x:[-> A] with M throwing X in G` | Check the cap, invocation, checked ceiling and placement. The same suffix applies to fields and formals. |
| `-> action[-> B] with M in G` | Check the cap at B on every normal delivery. |
| `-> action[-> B] with Parser[M] in G` | Additionally require and publish the selected Parser evidence and its mandatory prerequisites. |

**Cap-qualified local binding.** In `Parsing::action frameLength = make InlineFrame(limit) in g`, the author chooses Parsing. Resolve the qualifier to a declared cap or a bound cap parameter. Infer a unique invocation contract from the initializer, including any roles bound at invocation. Check the selection at the binding even if the client never invokes it. An ambiguous invocation or a conflict with an established cap or operation promise is an error. A unique call method alone cannot infer a nominal cap.

The [declaration](Source.md#cap-qualified-local-actions) binds frameLength in the enclosing block. It adds no member to Parsing. Preparing the initializer has its ordinary effects. The binding leaves invocation for a later call and installs no handler. At each call account for the public ceiling under the [supplies at that call](#head-prerequisites-and-implementation-environments), even when this particular receiver is silent.

Use the qualified form when the cap is the only assertion on a local binding. It replaces the [earlier local spelling](https://github.com/e-wrks/cod-lang/blob/v0.5.0/spec/Calls.md#asserting-and-forwarding-a-cap). For a written signature or an applied assertion, keep contextual `with` after the optional invocation signature and before `throwing` and `in`. Fields, formals and results retain their existing contracts. The [reserved word](Source.md#reserved-words) `from` keeps its clause roles. A procedure declaration alone still supplies no standalone procedure value.

**Admission.** Resolve the declared cap. For a compatible callable receiver, require its [outstanding incoming symbols](#head-prerequisites-and-implementation-environments) to be a subset of the cap's ceiling. Check the argument and result modes, receiver placement, authority, access, loans, lifetime and checked departures independently. A mismatch in any of these remains an error. An effect-free receiver may be explicitly presented under different caps at separate bindings. Neither an effect set, an abstract parent, a Boolean result nor a later call selects a cap. When the presentation is ambiguous require the author to state it. Never silently reinterpret a conflicting established operation promise.

**Applied assertions.** In `with Parser[TextParser]`, resolve the canonical head and the cap, then require unique implementation evidence in the selected module interpretation. In `with Parser[M]` a declared cap parameter and the corresponding generic evidence suffice. Check [mandatory prerequisites](#head-prerequisites-and-implementation-environments) and preserve each promised operation identity. Ordinary operation visibility still applies. A missing, ambiguous or inconsistent proof is an error even at an unused binding. A cap by itself establishes no such proof.

**Publication and forwarding.** Check every delivery against a written result. Otherwise infer a unique common guarantee and diagnose incompatible paths at the producer. A concrete cap-only result need not publish a stronger proof available inside the factory. Transparent generic forwarding preserves established relationships. A helper constrained only by `Monad[M]` may use only the operations it can establish. Its caller retains a separately established Parser promise at the same M through result changes. Preserve operation identities, method-local binders, owner relationships, effects and result contracts. A subsequent imported operation must be checkable from public facts. [Second bind and choice](libraries/Monad.md#capabilities-for-composition)

**Storage.** Check every initializer and permitted rebind against the same guarantee, invocation, actual owner, access and lifetime. Preserve the selected receiver, operation interpretation and required evidence through a typed field. A prepared action keeps its earlier selection across replacement and backing movement. A fresh read observes the replacement. [Actual-type dispatch](../design/ModuleWorlds.md#actual-type-dispatch-and-concrete-type-evidence) may still use the concrete receiver. This contract prescribes no extra object header or runtime dictionary.

#### View results of action invocations

**Adopted for the working specification, unreleased.** The result
of an action invocation signature can be `-> view E`, as in
`action read:[-> view E] with Parsing in G`. The same form applies
to a signature with inputs and to `action[-> view E]` in a result.
`E` names an ordinary type. It introduces no binder or additional
constraint. Establish the selected producer's [definite result](ResultsAndCleanup.md#bodyless-view-result-requirements)
independently of its consumers. Each specialization has one delivery
mode, an independent value or a required readonly loan.

Preserve that complete invocation contract at preparation, storage,
every permitted rebind, forwarding and composition. Check replacement
against the established contract, including published owner bounds.
It cannot change the mode, require stronger access or outlive a
required owner. A prepared action keeps its selected receiver.
A subsequent read of a rebound field selects the replacement.
See [two selections from one field](../design/ParserCombinatorLibSupport.md#replace-a-stored-reader).

The receiver owner G and the owner of a delivered loan have distinct
roles. Preserve fixed owner relationships and [owners bound at
invocation](#owners-bound-at-action-invocation). Storing an action
cannot bind the latter in advance. Check every admitted invocation
substitution. Different successes may select different actual owners
within a published bound. Keep each selected target, actual owner,
access and lifetime together through movement, cleanup and delivery.
No implicit copy, invented target or lifetime extension is permitted.

Keep the cap, promised operation evidence, incoming requirements and
checked departures. Use the established result for [composition](libraries/Monad.md#composing-actions-with-view-results).
The existing `∀[view A]` binds a complete result contract. A fresh
`view a := read()` receives one invocation's result. Neither spelling
chooses the producer's delivery mode.

#### Owners bound at action invocation

A receiver-bound action can expose the invocation contract of an ordinary procedure. The outer `in G` identifies the selected receiver's owner. The cap bounds the incoming effects and knowhow evidence establishes the available operations. The bracketed signature governs one call. An action still requires a compatible callable receiver. A procedure declaration alone cannot be passed as a value.

```cod
action parse:[
    view Context[S,P,N] -> Parsed[S,N]
    ∀[const owner S, owner P, owner N]
] with Parsing in G = reader
```

The inner [generic declaration clause](https://github.com/e-wrks/cod-lang/blob/ea49095e0877fc0f3da9f057043194ee78b6670c/spec/Calls.md#declaration-and-call-clauses) introduces owner parameters for this invocation signature. Both `forall […]` and `∀[…]` are valid. Require the introducer even in an inner signature. Its binders are visible in its inputs and result. Bind them afresh on every invocation, including a nested call on the same receiver. An enclosing signature can still supply fixed owners. In a factory, the `∀` following its result belongs to the factory. Constructing or storing an action neither binds future owners nor acquires their authority.

* **Calling.** Infer the invocation’s actuals or check [explicit arguments](#explicit-arguments-of-an-action-invocation) against the exposed binders. Preserve their role dependencies and public labels. An invocation cannot replace G, reopen a hidden implementation or manufacture [allocation authority](Storage.md#owner-qualified-construction).
* **Compatibility.** Require the selected target to serve every owner substitution admitted by the public signature. A target fixed to one owner cannot satisfy a role that the caller is free to vary. Preserve equalities, access, placement, lifetimes, modes and exits. Separate roles may receive the same actual owner without merging their authority. Apply the same checks through a field and an imported result.
* **Views.** A [view formal](Storage.md#lexical-records) borrows the supplied record for that call. A [view result](ResultsAndCleanup.md#lexical-record-results) initializes fresh caller slots. Returning a compatible fresh result may forward those destinations. Reject escaping slot loans, references into departing storage and a regional capture of a lexical record. Caller slots cannot extend any lifetime.
* **Delivery.** Check value results at their substituted size and layout. A borrowed result keeps the selected target, actual owner, access and presence. Retain those facts across movement and cleanup. Cancellation, a failed initializer or a checked departure cannot expose a partially delivered result.

For a niladic action, the ordinary input list is empty even when the signature declares owners. An invocation can use a [borrowed view symbol](#borrowing-a-lexical-record). Check the required correspondence with the effective installation at each call, including after shadowing and restoration. Equal binder spellings in independent declarations prove nothing. A writable path such as a qualifying view component and the installer's grant can support allocation in N. Merely mentioning N in a fresh view result cannot.

#### Explicit arguments of an action invocation

Apply the [ordinary matching rules](#declaration-and-call-clauses) to the public binders of the action’s inner invocation signature, including when it exposes several binders. The producer establishes [one public name and position per role](#public-binder-names-on-an-action-result).

Expand the invocation declarations before matching any explicit arguments. Each exposed binder contributes one position, including each invocation owner. Repeated uses, constraints, the fixed receiver owner G and the enclosing factory’s parameters add no positions. Two roles supplied with the same actual still occupy two positions.

* Match positional arguments in public declaration order. An in-position label consumes the same position. After an out-of-order label, require labels for all remaining arguments.
* Infer omitted arguments where possible. Check each supplied argument against the input facts. An empty clause is invalid. With no exposed binders, omit the clause.
* Use the contract exposed at the call, including after forwarding, a field read or replacement. In `pick(useA, left, right) where [g] (two) where [n2, s2]`, the first clause belongs to the factory. If the returned action publishes N, S, P in that order, the second clause supplies N and S and leaves P to inference. [Reader examples](../design/ActionReceiverConstraints.md#which-owner-did-the-caller-supply)

#### Public binder names on an action result

A declared action result fixes the public invocation names and order. Check every normal delivery against that contract even if the result is never invoked. Keep the required roles [rigid](https://github.com/e-wrks/cod-lang/blob/70563b384791f9959614500c4b4faad4d1ff6fbb/docs/Glossary.md#binders-and-equations). A consistent permutation of independent implementation binders may satisfy the promise. No renaming can change a result component’s dependency on an input role.

For inference, first establish a common invocation and capability contract across [independent normal completions](ResultsAndCleanup.md#establishing-a-callable-result). Establish binder correspondence by use. Check types, modes, owner equations, authority, lifetimes, repeated uses, result dependencies, checked exits and promised operation evidence. A disagreement in these requirements cannot be repaired by assigning public names.

Infer the public binder list only when each corresponding role has the same public name and position in every source. Otherwise the author must declare the action result, even if all clients omit explicit arguments or use only labels. Do not synthesize names or select an order from a particular return, private implementation or later call.

**Diagnostics.** Locate the conflict at the producer. Point to the competing deliveries and show which role has different names or which roles occupy the same position. Explain where to declare the result and what the author must specify. If a delivery violates a required dependency, identify the component and its required and supplied roles. In that case changing labels or binder order alone cannot help. Continue checking independent errors without inventing a public signature for subsequent calls. [Reader diagnostic](../design/ActionReceiverConstraints.md#which-owner-did-the-caller-supply) · [Root dependencies](../design/ActionReceiverConstraints.md#which-names-can-the-factory-publish)

A transparent relay preserves the published names and order. A separately declared factory contributes its established public result as one source. A field with a written signature exposes its own names and order and checks each write against that contract. These rules introduce no new kind of invocation binder.

#### Structural parameters for an invocation

**Provisional extension of [formal parameter packs](#formal-parameter-packs).** Compare the following declarations with a helper that repeats an application's concrete signature. In `action[P... -> A ∀[W...]] with M throwing X in G` the enclosing helper binds the following parameters.

| Declaration | What the helper binds |
| --- | --- |
| `owners W...` | A possibly empty list of invocation owner declarations retaining their role correspondence, public labels, order and authority. Expanding the list determines how many binders the invocation exposes. |
| `P...` | The ordered ordinary input contracts interpreted in the scope of W. An empty pack gives a niladic call. |
| `result A[W...]` | One result contract in that scope. Preserve its mode, nominal identity, components, access, presence and each dependency on an owner role. A can use all, some or none of W. |
| `cap M`, `X`, `const owner G` | The cap, checked departures and receiver owner for the [forwarding helper](../design/ActionReceiverConstraints.md#forwarding-the-invocation-contract). |

The helper binds contracts once. Expansion of W inside each signature introduces the corresponding invocation slots. Expand P and interpret A under that same correspondence. No actual owner for a future call is captured. Repeating A requires the same dependency at each position, even if two roles happen to receive the same actual. An unbound role in a published contract is an error at its declaration.

When checking a supplied receiver, establish the correspondence from the exposed roles and the declared input relationships. Check the result against that correspondence. Never exchange two roles just to fit a result. Preserve the exposed labels and order through forwarding and check the contract on every write, including a replacement before first use. Reject a fixed owner for a freely varying role. Check each use's required authority separately. Keep substitutions local to each candidate. Neither the expected result at a call site nor an installed symbol ranks candidates. [Field comparison](../design/ActionReceiverConstraints.md#replacing-a-reader-before-the-first-call) · [Specificity proposal](https://github.com/e-wrks/cod-lang/blob/fd6e1bf/spec/Calls.md#proposed-specificity-for-declared-knowhow-constraints)

**Helper scope.** Declare the parameter kinds once on the helper as above. Infer their actual contracts at each use of the helper. Preserve public order, labels, fresh roles and empty packs through a second relay. Matching a declared kind does not establish which input supplies a result component. Check that relationship independently. Defer optional elision of the kind declarations. Correspondence without distinguishing inputs, additional effect-symbol requirements and general type polymorphism at invocation remain separate questions.

Preserve the [scope of an existential result](https://github.com/e-wrks/cod-lang/blob/58f9f70376008e571b7d6e6b83daba9cbdc81c38/spec/ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader) through a relay. An owner opened when receiving a reader stays fixed for that selection. An owner supplied on each successful invocation belongs inside the result of that invocation. Neither contributes a caller-supplied slot in W.

#### Passability at an action parameter

In [`∃[arg P, A -> P] action k:[P -> B]`](Source.md#view-and-argument-contract-binders), `arg P` ranges over one complete formal parameter contract. Retain its mode, type, access, presence requirements, owner dependencies and any callable contract. It consumes one ordinary argument. A [formal parameter pack](#formal-parameter-packs) preserves a list of contracts but supplies no proof of passability.

For each candidate, establish the producer's result A under its own contract and match P to the supplied action's actual formal. Keep the enclosing substitutions consistent. The operand supplies the witness P. The caller cannot choose P with `where`, and the checker cannot change k's signature to make a match. Reject an unproved relationship even if the composite will never run. Apply ordinary ambiguity rules. A successful proof gives no extra overload priority.

**Directional check.** Require that after a successful `view a:A := x()`, the expression `a` can supply the single parameter P in an ordinary call `k(a)`. Check this for every delivery permitted by A, under the established owner equations and access rights. This static test executes neither operand. Keep the following distinctions.

| Result A | Formal P | Required check |
| --- | --- | --- |
| `UInt8` | `UInt64` | Permit ordinary lossless widening. |
| `ref UInt64 in N` | `UInt64` | Read initialized bits at argument preparation, after producer cleanup. |
| `ref UInt64 in N` | `const UInt64 in N` | Lend the selected target under readonly access. |
| `ref const UInt64 in N` | `UInt64 in N` | Reject the request for writable access. |
| `ptr const Tree in N` | `const Tree in N` | Reject when presence is unproved. Insert no implicit assertion. |
| `Hit[N]` | `view const Hit[S]` | Borrow the fresh record synchronously. Require the same nominal declaration and proof of N = S. |
| A complete action | A compatible action formal | Preserve the selection and invocation contract. Passing it invokes no child. |

Each qualification introduces its own witness. Two actions qualified by `A -> P` and `A -> Q` can use different modes. Check the body with each witness fixed and its passability established. Preserve the actual formal and its correspondence when the implementation retains the continuation in a typed field. A private witness cannot appear free in the public result.

Check each actual use for availability, effects and departures. Two separate proofs do not authorize consuming the same resource twice. Check the final result and all surviving references independently of argument admission. In particular, an ordinary call can borrow the intermediate's slots while [transferring the same call](ResultsAndCleanup.md#explicit-tail-transfer) beyond their lifetime must reject. [One result and two continuations](../design/ActionReceiverConstraints.md#can-two-continuations-take-different-arguments)

<a id="prepared-capability-operations"></a>

#### Prepared knowhow operations

A `knowhow` head names a requirement. A selected implementation establishes evidence for a particular application and its operations. Prepare each needed operation under that evidence in the fused program. As for an OO method, a known target can become a direct call. When executions still need to distinguish selections, the image must supply a way to recover the selected behavior. An invocation entry alone suffices only when it preserves all required distinctions. No particular table layout or per-action allocation is prescribed.

Check all participating operands for a demanded operation under its canonical head and substituted arguments. Coalesce equivalent evidence. Diagnose an incompatible promise regardless of operand position. Preserve ordinary name visibility and written evaluation order. An invocation prepared earlier retains its selection. A fresh operation uses the evidence available at that demand.

Inference and transparent generic forwarding preserve an established public promise. A written contract `with TextParser` retains the invocation and exposes the cap without promising knowhow evidence. This applies to locals, formals, fields and results. An explicit `with Alternative[TextParser]` also requires and preserves evidence for choice. A private call in a factory cannot silently enrich its exported result.

Any executable identity actually stored in a lexical or regional [graph node](Regions.md#executable-identity-in-graph-nodes) uses a tag. Preserve the separate receiver edge. Durable tags must retain their meaning in a compatible independently compiled reader. Transient activation slots outside the graph may use resolved entries. [Runtime comparison](../design/ActionReceiverConstraints.md#from-a-knowhow-implementation-to-execution)

#### Head prerequisites and implementation environments

A [knowhow head](#knowhow-constraints-and-free-operations) can require other implementations. In `knowhow Parser[cap M] ∀[Monad[M], Alternative[M]]` both prerequisites are mandatory. Parser evidence implies both, subject to visibility. The converse fails. Reject circular prerequisites. Distinguish these obligations from conditions on an individual implementation and [fallback derivation](#knowhow-relations).

**The cap owns the ceiling.** An implementation block cannot declare its own incoming ceiling. Infer each operation body's requirements normally. Adding an unrelated implementation or changing its body cannot edit the cap or redefine which actions it admits. Unused symbols are allowed on the cap, including ones needed only by independently authored future actions.

* **At binding.** Discharge definitely supplied symbols at each use. Apply the [pre-2.0 family-wide rule](#incoming-bindings-and-checked-departures) to the remaining requirements, including transitive calls and visible overloads that will not run. Check containment by canonical symbol identity. Point to an uncovered demand and the cap declaration. A currently active handler at the binding site cannot cover a future use.
* **At construction.** Check evaluation of operands, factories and any immediate invocations. Constructing or storing an action alone neither incurs its later invocation requirements nor captures or installs any handler.
* **At invocation.** When only the cap ceiling is available, account for the entire published ceiling, even for a particular effect-free actual. Discharge supplies guaranteed around that use. Resolve active bindings at invocation. An installation that ends before [tail transfer](ResultsAndCleanup.md#explicit-tail-transfer) cannot supply the transferred call. Outward rejection after restoration needs its own supply. Preserve cleanup, checked departures and family-wide checking.

**Invocation through a cap parameter.** If p is known only as an action with cap parameter M, calling p contributes the ceiling of M at that use. Through a generic call, substitute the established cap for M. If it is still a parameter of the enclosing declaration, the obligation remains conditional on that parameter. Account for the supplies guaranteed at each invocation before combining outstanding requirements under the family rule. Two uses of the same cap can have different local supplies. Forwarding p alone contributes no invocation of p. See [the two-charge order](../design/ActionReceiverConstraints.md#what-must-a-generic-caller-supply).

[Admission and invocation examples](../design/ActionReceiverConstraints.md#who-supplies-the-environment)

## Declaration and call clauses

A generic declaration introduces its binders and requirements with `forall [item, …]` or the equivalent `∀[item, …]`. The introducer is mandatory whenever the clause appears, including for one item, a list of requirements alone or a declaration without a result annotation. Omit the entire clause when there are no items. Use `where [actual, …]` only to supply explicit arguments at a call.

```cod
func identity(x:T) -> T ∀[T] { return x }
val answer <- identity(42) where [UInt64]
```

The ASCII declaration `func identity(x:T) -> T forall [T] { return x }` has the same meaning. Keep the clause in the declaration's existing position. The rule covers functions, procedures, methods, constructors, generators, bodyless requirements, conditional knowhow implementations, knowhow relations and symbol declarations. Each nested callable signature with its own generic declaration follows the same rule. Bind its parameters in that signature. Type family and knowhow heads and applications retain their own brackets, as in `data deque[T]`, `deque[UInt64]` and `Comparable[T]`.

A binder that names a type obeys the [type name rule](Source.md#type-names). For example, `∀[ref]` cannot declare a type parameter named `ref`. An ordinary formal also needs a legal name, as in `func read(count:UInt64) -> UInt64 { return count }`.

A constraint can refer to a binder in the same list. It contributes no additional slot. In the following operation the caller supplies K and the key establishes O.

```cod
func hash_of(key:const K in O) -> UInt64 ∀[K <: Hashable, const owner O] {
    return key.hash()
}

val h <- hash_of("A1") where [String -> K]
```

The [list rule](Source.md#comma-separated-lists) applies to both clauses. `∀[T,]` binds just T. In `identity(42,) where [UInt64,]`, the call supplies one ordinary argument and one explicit type argument.

An invocation can supply generic arguments with one `where [actual, …]` immediately after its ordinary argument list and before any trailing callback. Each actual is an argument of the binder's kind, optionally followed by `-> name`. A call without a clause uses the ordinary implicit bindings. An empty clause is invalid. The clause has no evaluation step and supplies no ordinary parameter.

| Form | Scope of the explicit arguments |
| --- | --- |
| `read(input) where [Expr]`, `source.read(input) where [Expr]`, `Reader::read(input) where [Expr]` | The invoked free, dotted, type-qualified or [knowhow-qualified](#knowhow-operation-identity-and-calls) operation. |
| `rules[i](input) where [Expr]` | The invocation of the indexed result. |
| `build() where [here -> there] (input) where [Expr]` | The first clause applies to the factory. The second applies to the returned callable. |
| `visit(items) where [Item] (item) => { observe(item) }` | The call to `visit`. The [trailing body](#argument-binding-and-defaults) supplies the first parameter and `items` supplies the second. |
| `p <\|> q() where [T]` | Only the call to q. Write `(<\|>)(p, q) where [T]` to supply an argument to the operator. |

The suffix requires an invocation with parentheses. It cannot specialize a bare name, a bracket operation or an entire infix expression. Keep the same grouping across line breaks. A second clause on the same invocation is invalid. Neither `where` nor `forall` can start an [indexed read](Source.md#a-call-clause-or-an-indexed-read) as a table name.

**Binder positions.** Read the invoked signature's `∀` list in written order. Each declaration of a binder contributes one slot. Include type, mode-constrained, owner, region and [pack](#formal-parameter-packs) binders. Count each other declared parameter, such as an action's checked set, once as well. A use within a bound or a separate requirement contributes none. In `∀[Ta <: Iterable[A], Tb <: Iterable[B], A, B, const owner Oa, const owner Ob]` the order is Ta, Tb, A, B, Oa, Ob. In `∀[A, B, CrossComparable[A,B]]` there are two slots. The order and names are part of the public source contract. Reordering can break positional calls and renaming can break labeled calls. An import alias for the callable changes neither.

**Matching.** For each candidate map positional arguments to successive slots. An in-position label consumes the same slot. After an out-of-order label, all remaining arguments must be labeled. A label refers to a binder in this signature. Reject unknown or repeated slots, extra arguments, a missing actual before an arrow and a disagreement in kind, mode or identity. Use the declared kind's ordinary argument syntax. A type slot takes a type. A mode-aware slot preserves [the element mode and type](Storage.md#type-family-specializations-and-callable-kind). An owner or region slot takes the actual owner or region. A bound pack supplies its whole sequence, including the empty sequence. A reference to an in-scope binder of the required kind forwards it unchanged. A supplied argument must agree with any binding established by the receiver, selected type or other operands. In the example K is String and the key supplies O.

Complete unsupplied slots by the ordinary inference and implicit placement rules. Reject a candidate with unresolved slots or unsatisfied constraints. Use the normal [overload and default rules](#argument-binding-and-defaults) over applicable candidates. The clause gives no extra preference, introduces no result-directed overload choice and cannot distinguish otherwise prohibited duplicate declarations. Check the selected operation's access, effects, owners and lifetimes as usual. Explicit arguments never create allocation authority.

Use the signature exposed at the call. A concrete receiver can expose a generic call operator. A function value, functor value or action with a closed invocation signature exposes no open slots. A clause cannot reopen its implementation, change the selected receiver or rebind its owner. For an [action with invocation binders](#owners-bound-at-action-invocation), count each exposed invocation binder, including those in an inferred public signature. Its order and labels are public under the [ordinary matching rules](#explicit-arguments-of-an-action-invocation). The same restriction applies through an abstract requirement. Use only the binders exposed by the requirement.

## Forwarded lexical placement

A `func` or `proc` can declare `owner there` in its own `∀` clause. This particular declaration introduces a placement role for a live full lexical owner. The spelling is contextual. Other owner declarations retain their ordinary meaning. Use `in there` for a target or result in that owner. The declaration must satisfy the ordinary [allocation authority rules](Storage.md#owner-qualified-construction), including a qualifying writable input or an independently declared target or action receiver result. It grants no access to the caller's local names.

Bind the role once for each invocation that declares it.

1. An explicit argument for this slot supplies the indicated live lexical owner. In particular `where [here -> there]` supplies the current full lexical owner. A regional owner cannot fill this lexical role.
2. Otherwise, if the calling full scope itself declares `owner there`, pass its binding unchanged. This applies to every direct call to a declaring operation, including calls in operands and calls whose results are discarded.
3. Otherwise supply the calling full scope's own `here`. There is no search through earlier activations.

The called signature determines whether the role is present. A call to a declaration with only an ordinary `owner O` continues to use the existing inference rules, even inside a forwarding caller. When invoking through a callable contract, use the role visible in that contract. An already closed placement must still agree with its established actual owner. A single-brace group shares its surrounding scope. An unmarked helper or a fresh `{{ … }}` invocation starts a new scope. A synchronous single-brace supplier uses the placement of its lexical supplier, including when invoked through a helper. Installation of a dynamic symbol cannot change this binding.

```cod
func build() -> ref Tree in there ∀[owner there] {
    const ref scratch = make Scratch in here {}
    const ref probe = leaf() where [here -> there]
    inspect(scratch, probe)
    return assemble()
}
```

If an unmarked `read` calls `build` and both `leaf` and `assemble` declare the role, `assemble` gets read's owner. Scratch and the probe use build's own owner. The override propagates through leaf's declaring callees. It ends with that call. In `pair(leaf(), leaf()) where [here -> there]` only pair receives the override. Both argument calls follow build's ordinary forwarding rule. Reject a required same-owner relationship if these placements disagree.

`make T in here` always selects the current full lexical owner. Placement alone changes no lifetime. Reject a result retaining the local probe beyond build's exit. Retaining a grammar in a region still requires that region and valid edges within it. A deferred call keeps its prepared placement until execution. An [explicit tail transfer](ResultsAndCleanup.md#explicit-tail-transfer) requires every needed owner and grant to survive retirement.

## Formal parameter packs

The ellipsis in a binder or expansion is one [dot token](Source.md#dot-tokens). In a generic parameter declaration, write `R...` to bind an ordered, finite pack of formal parameter contracts. For example, `data BoundValue[I, R..., A, X, F, owner O]` declares the pack in the second slot. A factory can declare it in `∀[I, R..., A, X, F, owner O]`. The pack occupies one generic slot even when empty, so the following parameters keep their positions. In a member application such as `BoundValue[I, R, A, X, F]`, bare `R` passes the whole pack in that slot.

In an action signature, a final `R...` expands the bound pack into the input list. Match `[I, R... -> A]` against an independently selected action signature by taking its first input as I and binding R to its exact remaining inputs, possibly none. A niladic selection fails this pattern. An already bound pack must agree component by component. The closed signature retains each component’s mode, type, access, owner relationships and callable contract. The pack supplies no actual owner or allocation authority.

In a call method, the final formal `rest:R...` introduces one ordinary formal per component of the bound R. In the body, `rest...` in argument position forwards those formals in order under their original contracts. An empty expansion contributes zero arguments. For example, a bits formal followed by a readonly reference delivers the bits and a loan of the same target. A callback or owner that is only passed through must still satisfy its ordinary call and lifetime obligations. A stored action signature carries its declared formal contracts. This expansion adds no argument defaults and performs no element conversions of its own.

The binder determines the reading of `rest:R...`. When the generic declaration binds `R...`, `rest:R...` has one formal for each component of that specialization’s pack. An element type in `items:T...` declares the existing homogeneous variadic parameter, with its ordinary runtime array expansion and overload rules. A pack of formal contracts has no runtime collection value. See the [residual receiver and forwarding call](libraries/Monad.md#an-ordinary-residual-receiver).

## Owner set parameters

A parser can preserve a reader's possible tree owners when adding source bytes and offsets to the result. Choice can combine the bounds of two readers and return an action for later use. Both operations need a name for a finite, nonempty [owner set](../docs/Glossary.md#owner-set-parameter). [Reader and choice examples](../design/ParameterUnification.md#carrying-an-owner-set-through-a-reader)

### Forms and matching

In the following reader, `with Parsing` asserts an existing [cap](#cap-declarations-and-parameters). It introduces no owner or call slot.

Declare one or more sets before `proc` or `func`. The optional `∃` marks the existential qualification of the operation. Both spellings have the same meaning. [Source forms and formatting](Source.md#delimiters-and-literals)

```cod
∃[owner set S] proc parse(bytes:const SourceBytes in B,
    action read:[-> [const owner N within S] ref const Tree in N]
        with Parsing in G)
    -> [const owner R within S] Parsed[B,R]
    ∀[const owner B, const owner G]
```

| Form | Meaning |
| --- | --- |
| `[owner set S] proc …`, `∃[owner set S] func …` | Declare S for the operation. Either callable kind permits either spelling of the prefix. |
| `∃[owner set S, owner set U] proc …` | Collect S and U independently. |
| `within (X,Y)` | Use the [explicit result bound](ResultsAndCleanup.md#declaring-the-result). No set parameter is required. |
| `within S` | An input reader contributes its whole published bound to S. A result using S promises membership in the collected set. |
| `within (S \| U)` | Use the union of the established bounds. |

**Scope.** The declaration makes S available in bounds throughout the signature and body. In parse, S relates the reader's published result to the returned root. The [existential owner binders](ResultsAndCleanup.md#declaring-the-result) N and R each scope over their own result. Reject duplicate declarations and references that let an invocation-local owner escape its scope.

**Call interface.** The prefix contributes no position or label to the [call clause](#declaration-and-call-clauses) of the operation or any nested action. Only B and G have slots in parse. Reject a label targeting S even if the proposed argument agrees. Point to the label and explain which input contracts determine the bound. Consistent renaming of S preserves the call interface.

### Collecting producer bounds

For each candidate, first map arguments to formals. Each direct `within S` on a readonly loan produced by an input action contributes the action's entire published bound. An exact owner contributes its singleton. Establish S as the least set containing every contribution, their union. One input preserves its bound. [Two readers](../design/ParameterUnification.md#union-at-choice) may contribute different bounds to the same S. Keep the union independent of argument order, repeated identities and the result the caller wants.

The [v0.13.1 rule](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#collecting-producer-bounds)
covers input actions. The unreleased [`here` extension](#view-results-of-here-producers)
uses the same collection rule when a view result joins compatible
readonly loans from synchronous producers. In that case the joined
producer results supply the contributions directly, without requiring
a written set parameter.

For example, a reader promising X and one promising either X or Y together establish S as the set containing X and Y. The first reader only has to prove that its results belong to S. An implementation that always returns X under a published bound of X and Y still contributes both possibilities. Each invocation may deliver a different member. Repeated uses of an actual owner still require [identity](ResultsAndCleanup.md#receiving-and-testing-an-owner).

Check result mode, nominal type, access, lifetime, capability and departures independently. Substitute the established bounds into the result contract and check every normal delivery. The returned action retains that guarantee without exposing the declaration's set names. Constructing the action needs no runtime set value or selection of a member. Collection adds no overload preference.

**Limits.** Only the direct producer occurrences above contribute. A receiving annotation, an action's input requirement or an occurrence under union cannot enlarge S. Check such uses against the established bound. A missing contribution is a declaration error. Point to the set and explain which use lacks a direct source. Do not solve for an operand by partitioning a union or subtracting another set.

**Explicit union.** Use `|` between two or more established sets or owners, lifting an owner to its singleton. Ignore order and repetitions. Reject an empty list, unbound name or wrong kind at its use. Keeping [two independent sets](../design/ParameterUnification.md#what-if-two-inputs-both-mention-s) allows an operation to return just one producer's bound.

### Membership and inclusion

Check membership when delivering a target with a known owner. Check inclusion when forwarding a bounded result. Every owner the source can deliver must be admitted by the destination. A proof that each member of S belongs to an established bound U proves inclusion. Mutual inclusion establishes equality of bounds. Use known identities, declared bounds and valid path facts. Distinct names alone prove no inequality. These are static checks with no implicit runtime test.

For example, a result bounded by S can be forwarded under `(S | U)`. A result bounded by `(S | U)` can be forwarded under S only with evidence covering the extra possibilities. A proof about an individual received owner can justify forwarding that loan under a narrower contract. It leaves the producer's general promise intact.

On a failed check, point to the argument or delivery that lacks evidence. Identify the required bound and the supplied owner or bound. For instance, if the supplier promises `(X,Y,Z)` and the receiver requires `(X,Y)`, explain that the supplier may select Z and that its membership in `(X,Y)` is unproved. Report a definite conflict only when the established facts prove it. Preserve later independent diagnostics.

S cannot serve as the owner in `in S`, an allocation destination or an operand of an owner identity test. A successful reception can name one actual owner for an identity test. A set supplies no [allocation grant](Storage.md#owner-qualified-construction), transfer or lifetime extension. A program requiring a shared owner must still establish [identity](ResultsAndCleanup.md#receiving-and-testing-an-owner).

## Incoming bindings and checked departures

A symbol has a canonical identity. A scoped installation supplies its active value, procedure handler or synchronous here body for its dynamic extent. Preparing an installation sees the previous bindings. On leaving the scope, restore them. In the pre-2.0 checking model, subtract definitely supplied symbols at each use, then union the outstanding requirements across the visible family in its selected interpretation. A caller carries the remainder. An entry with an unsupplied requirement is invalid. For example, installing `@report_base` around a report call discharges that use, while an independent call outside the scope still needs a supplier. [Family-wide effect requirements](#symbol-declarations-and-installations)

Checked exception ceilings and incoming symbol requirements are independent. A checked departure needs a covering handler or declaration. An unchecked `Error` can still be caught. On a departure, skip the unexecuted normal continuation and perform the applicable cleanup. An owning exception handoff retains its live region until responsibility is transferred or released. The trusted seed can translate valid inputs without performing all soundness checks. The booter and production compiler must enforce the checks for the forms they accept. [Exception obligations](#exception-construction-and-propagation) · [Exception owners](ResultsAndCleanup.md#exception-ownership)

For [`effect return`](ResultsAndCleanup.md#explicit-tail-transfer), preparation sees the bindings and handlers at the statement. Invocation uses the surviving context after restoration. A local installation can supply an argument read. It cannot discharge the selected family’s incoming requirement at entry if it expires before entry. Account for the outstanding requirement in the enclosing family as usual. Check failures of the transferred call against the declared ceiling and the surviving failure destinations. A handler exited by the transfer covers only operations within its extent.

## Procedure call forms

| Written call | Callee and dynamic bindings |
| --- | --- |
| `p(...)` | Call the lexical binding. A named procedure sees the caller’s current dynamic bindings. |
| `@p(...)`, procedure symbol | Call the lexical procedure family for that symbol under current bindings. |
| `@f(...)`, function-valued symbol | Read and invoke the installed function under its declared contract. |
| `perform @p(...)` | Obtain the active procedure handler, temporarily install its saved bindings, and restore the caller’s bindings on exit. |
| `behave @p(...)`, procedure symbol | Invoke the active procedure handler with current dynamic values. |
| `behave @s(...)`, bottom-returning here symbol | Invoke the active synchronous body under current dynamic bindings. [Here symbols](#bottom-returning-here-symbols) |

For a procedure symbol, `@p(...)` requires access to the named lexical family. For `perform` and `behave` the active handler supplies the family. These two forms require the typed symbol and an effective installation. They can operate with [only the symbol published](Modules.md#publishing-a-symbol-and-its-family). In either case apply [overload resolution](#overload-resolution) within the selected family. Even when the method is known at compile time, invocation can still need the active handler’s bindings.

A function cannot read a dynamic binding or invoke a procedure. Neither `behave` nor `perform` is available there. A synchronous `here` callback can use the actual live slots of its defining activation. Forwarding it preserves that activation and its access permissions.

## Exception construction and propagation

| Form | Object and cause |
| --- | --- |
| `make exception T(...)`, `make exception T { ... }` | Construct an owning exception and return it normally. |
| `throw e` | Evaluate the operand once and propagate the selected existing exception with its identity, cause and trace. |
| `throw` without an operand | Forward the nearest lexically available catch’s incoming tip unchanged. Requires its ownership obligation to remain live. |
| `throw T [from cause] { ... }` | Select the explicit cause and its owner, or acquire fresh storage without a cause. Initialize fields in written order before propagation. |
| `throw T(...) [from cause]` | Construct and propagate T. Omission supplies no implicit cause, including inside a catch. |
| `rethrow T(...) [from cause]` | Construct and propagate T with the explicit cause, or with the incoming tip of the nearest available catch. |
| `rethrow` without an operand | Wrap the active catch’s incoming tip and propagate the new wrapper. |
| `rethrow from cause` | Evaluate the explicit cause once, wrap it and propagate the new wrapper. This form is also available outside a catch. |

In `make exception T(args...) [placement]` or `make exception T [placement] { ... }`, omitting placement selects a fresh region with the image default capacity. Use `in region (bytes -> capacity)` for an explicit fresh capacity or `from cause` to construct in the cause’s owner.

Construction captures a fresh trace. Direct propagation preserves it. When an explicitly supplied cause or propagated operand identifies the object matched by the nearest active lexical catch, use that catch’s incoming tip. Otherwise use the supplied object. A standard wrapper is `RethrownException` for a checked cause and `RethrownError` for an unchecked cause. Initialization failure propagates the actual failure before delivery of the intended exception. [Standard exception identities](BuiltinModules.md#standard-exceptions-and-output)

Result delivery, scalar reception, deferred failures and catch ownership follow [results and scope exit](ResultsAndCleanup.md).

## Direct lexical access

Use [argument binding](#argument-binding-and-defaults) to identify the `here` parameter supplied by an inline or trailing body.

Establish the expected `here` signature independently of the supplied body’s results. A void formal gives an inline or trailing body of either brace form a [void context for normal tails](ResultsAndCleanup.md#normal-tails-in-a-void-context). A value formal still requires its result even if the receiving call is discarded. Check an existing callable against the formal with its established signature. Discard gives no implicit adapter and cannot resolve ambiguous candidates.

Synchronous direct access designates the live lexical slots of the particular supplying activation. Calling the supplied body does not resume the supplier or restore the bindings in effect when it supplied the body. The body uses the [dynamic bindings active at invocation](#effect-installations-in-here-callbacks). Forwarding preserves the supplying activation and applicable control destinations.

A retained ordinary function or functor obeys its own storage and capture contract. A nested callback or deferred use must prove the target owner live at each access, including after a rebind or backing move. An optional callback invocation supplies no definite initialization, and repeated invocation cannot consume the same owning binding twice.

| Source form | Lexical access and control obligations |
| --- | --- |
| Block literal | Standalone `{{ ... }}` invokes immediately. At a here parameter, `{{ ... }}` has its own return and cleanup. An inline or trailing `{ ... }` has supplier-directed return and exception propagation, `continue` for invocation feedback and `break` for the originating call. |
| Here-parameter call, including a `for` body | The supplied body uses its particular defining activation. A receiver may invoke it repeatedly or forward it synchronously to a compatible here formal. The `for` header receives each handoff under its declared modes. In the equivalent single-brace here call, `continue` sends feedback, `break` ends the original call and `return` targets the lexical supplier. [Generator elaboration](Iteration.md#generator-and-loop-body) |
| `effect @s = (args) => { … }`, here symbol | The supplied body retains the live lexical activation and its return and failure destinations through synchronous dynamic invocation. [Here symbols](#bottom-returning-here-symbols) |
| `effect @sym(...) { ... }` body | A reached installation may invoke a method that needs lexical slots only while its particular defining activation is available. Module-world family registration alone supplies no live frame. Scoped replay and restoration must prove those slots live. |
| Module top level | Each incorporated module, including the selected `__main__`, executes its top-level code with direct access to its own initialized lexical slots. Its prefix and `postpon` fragments share that module activation. A callable declared there keeps its own access rules. [Module scope and example](Modules.md#entry-and-lifetime) |
| Functor used as a here callable | A data receiver with a compatible `()` overload can supply a synchronous here argument. Invocation uses the receiver under its actual owner and access permissions. The bounded callable may be forwarded to another compatible here formal while the receiver remains live. The receiver itself keeps its ordinary data type and storage eligibility. |

Apply the [opening brace rule](Source.md#adjacent-opening-braces) at each inline or trailing body, including after `=>`. A group adds no callable or cleanup boundary. A full callback has its own invocation, local return and cleanup each time it is called. An exception escaping that invocation follows the callback's declared departure contract. An exception escaping a supplied group propagates to the supplying activation at its call site, bypassing handlers around invocation of the group in the receiver or a forwarder.

For [`retry_once`](../design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable), `retry_once() {{{ behave @send(); }}}` supplies a full callback whose inner group shares that invocation. The receiver can catch the first failure. In `retry_once() { {{ behave @send(); }} }` the nested invocation is immediate when the group runs. Its local return ends that invocation. An unhandled failure leaving the group reaches the supplier. Preserve these destinations through synchronous forwarding.

### View results of here producers

**Adopted for the working specification, unreleased.** A synchronous
`here` formal can require `-> view E`, as in `here first() -> view E`.
Here `E` names a type. An ordinary type parameter needs no extra
constraint. Establish the formal's invocation requirements by the
usual [argument rules](#direct-lexical-access). Each supplied producer
must independently establish one [definite result](ResultsAndCleanup.md#bodyless-view-result-requirements)
of that type, including its delivery mode, access, any actual owner
relationship and lifetime. Two producers of the same type can differ.

Preserve the complete contract on synchronous forwarding. On each
successful invocation preserve the delivered value or the actual
readonly target and owner through [fresh reception](ResultsAndCleanup.md#reception-under-a-view-binder),
cleanup and return. Invoking or forwarding the producer grants no
additional access, storage duration or permission to retain a callback.
Check uses against each contract that can reach them.

The [brace rule](Source.md#adjacent-opening-braces) still applies.
In `() => {{ return e }}` the return completes the callback after
its own cleanup. In `() => { return e }` the return targets the
lexical supplier. It supplies no result to the invocation of the
group. Keep the original destinations for feedback, departure,
exceptions and deferred work through every forwarder.

The receiver may receive the two results separately. For normal
paths returning them under one `-> view E`, apply the [view result
join](ResultsAndCleanup.md#joining-results-of-here-producers). Collect
the entire published owner bound of each contributing loan, including
possibilities that the current execution does not select.
See [choice in pcl](libraries/Parser.md#choosing-an-element).

### Effect installations in here callbacks

Statically reject a direct [symbol installation](#installing-a-declared-symbol) in **every single-brace `here` body**. This covers inline and trailing arguments, including non-traversal calls, and the body supplied to a [here symbol](#bottom-returning-here-symbols). Check the installation of the symbol itself in its surrounding context. Forwarding, the receiver’s result type, the callback’s result type and the number of invocations do not change the rule.

An installation is direct if no new full scope intervenes between the body and the installation. Check every installation form through ordinary groups and control flow, including unreachable branches. A single-brace callback adds no effect scope or restoration step. A plain group outside a callback inherits the rules of its own context.

For a temporary binding, put the installation and its dependent work in an inner `{{ ... }}` or call a procedure that installs it. A double-brace callback also has its own full scope. Each such invocation follows its ordinary permissions, restores its bindings and releases its temporary resources on every exit.

The body sees the bindings active when it runs. [`perform` and `behave`](#procedure-call-forms) retain their ordinary rules. Writes through existing references persist. [Updates to installed bits fields](#writing-a-field-of-an-installed-bits-value) require no new installation. A direct [`defer`](ResultsAndCleanup.md#deferred-registration-and-execution) registers with the supplier’s nearest enclosing full scope. [`effect return`](ResultsAndCleanup.md#explicit-tail-transfer) installs no binding and retains its control rules.

## Symbol declarations and installations

Resolve a symbolic name to its [defining UUID](Modules.md#declaration-identities). Aliases, re-exports and inclusions of that symbol preserve it. Independently declared symbols with the same spelling and type remain distinct. Caller, handler and the active TLS binding refer to the same symbol identity. A scope restores the previous installation on every exit. Operations in a procedure context distinguish the lexical family, its active handler, an installed function and an installed here body.

The [transfer session](Transfer.md#transfer-session) is a compiler-supplied dynamic binding during participating `(<-)` operations. Account for its use in helpers under the same incoming-requirement rules. Only the supplying transfer boundary discharges that requirement. [Intrinsic identity](BuiltinModules.md#transfer-session-access)

### Declaring a symbol by kind or by type

Write the kind directly before the symbol name in both a free declaration and a direct [cap member](#cap-declarations-and-parameters). The enclosing declaration determines the defining key. A free `val @level:UInt64` and the same text in a cap define distinct symbols. An inclusion with `using` retains the original identity, contract and visibility.

At module level a type-led declaration starts with `symbol`. The table gives complete examples. Alternatives in a row have the same meaning at a single definition site before publication. Preserve every declared label, mode, owner relationship, constraint and result.

| Declaration | What it establishes |
| --- | --- |
| `val @level:UInt64` or `symbol @level:UInt64` | An independent bits value. The same rule applies to a resolved bits type such as an imported enum or its alias. |
| `ref @cell:UInt64 in O ∀[owner O]` | A required borrowed target. A writable installation permits updates to that target. |
| `ptr @limit:const UInt64 in O ∀[owner O]` | A nullable borrowed target with readonly access. A present zero and an absent target are distinct. |
| `view @parser:Parser[S,P] ∀[const owner S, owner P]` | A [borrowed lexical record](#borrowing-a-lexical-record) with its component slots and actual owners. |
| `func @score() -> UInt64` or `symbol @score:func() -> UInt64` | A variable holding an installed function value. |
| `symbol @adjust:func(UInt64) -> UInt64 in O ∀[owner O]` | A variable holding a functor value. An installation retains the selected receiver in its actual owner. |
| `proc @quote(n:UInt64) -> UInt64` or `symbol @quote:proc(n:UInt64) -> UInt64` | A symbolic procedure family and its handler contract. The family starts with zero methods. |
| `here @found(cert:Certificate) -> ⊥` or `symbol @found:here (cert:Certificate) -> ⊥` | A [synchronous exit](#bottom-returning-here-symbols) supplied by an inline installation. |
| `region @arena:State` | A scoped whole-region resource. |
| `symbol @session:own handle Session` | A scoped owning native handle with its disposal obligation. |

For a procedure, both heads carry the same formal labels, types, modes, result, generic and owner constraints, checked exception ceiling and incoming effect requirements. Each bodyless declaration establishes the contract and the named lexical family even before its first method. A definition such as `proc @quote(n:UInt64) -> UInt64 { return n * 2 }` also contributes a method. On a fresh name it establishes the symbol and family. For an existing symbol require the corresponding family and permission to contribute under the ordinary [family rules](Modules.md#publishing-a-symbol-and-its-family). An identity selection alone cannot authorize that definition.

The symbol identifies the typed TLS binding. Its named lexical family has a [separate UUID derived from the symbol](Modules.md#stable-uuid-derivation). Extending that family changes the available methods in the receiving interpretation. It preserves the symbol and its declared contract. A body-bearing installation supplies its own anonymous family for that binding and contributes no lexical method.

On a `ref` or `ptr` declaration, the owner can also be supplied by a region symbol, as in `ref @cell:UInt64 in @arena`. An installation binds the selected target and actual owner together. For a free owner parameter, `effect @limit = null in here` supplies both absence and its actual owner. For a declared `in @arena`, the installed region supplies the owner even for a bare `null`. When the installed target is borrowed readonly, that access applies through capture and restoration. With the same scalar type, `symbol @cell:UInt64` selects bits storage, so writing the reference mode matters.

In `region @state:Pool, @scratch:Scratch` the kind applies to each name. Each symbol has its own root type and can bind an independent region. Grouping alone implies no shared actual owner and performs no installation.

The [storage and installation rules](#symbolic-storage-categories) also cover non-bits object references. A grouped declaration such as `symbol @a:A in r, @b:B in r ∀[region r:Root]` constrains both objects to one actual region. Independent symbols of the same type impose no such relationship.

An attached `export` on a single-name declaration chooses what to publish, at module level or through the [declaring cap](Modules.md#selecting-cap-members). `export proc @quote(n:UInt64) -> UInt64` publishes the symbol and its family. `export symbol @quote:proc(n:UInt64) -> UInt64` publishes only the symbol with its full contract. At module level a later `export proc @quote` also makes the family public. Variable selection keeps `var @name`. See [the publication table](Modules.md#publishing-a-symbol-and-its-family) for existing-name selectors, defaults and re-exports.

### Installing a declared symbol

Direct installations are prohibited in [single-brace here callbacks](#effect-installations-in-here-callbacks) and in [ordinary loop bodies and their zero-iteration alternatives](Iteration.md#loop-body-scope). This includes installing a procedure handler or a here symbol. An installed procedure method runs in its own callable scope.

For the invocation behavior of `@p`, `perform` and `behave`, see the [procedure call forms](#procedure-call-forms). An explicit local method installation and a shared-header installation both last until scope exit. The latter installs the methods under the header as one family.

For a procedure family, a local body installs a compatible local method. `effect proc @p` installs the selected family with its required captured bindings. The pre-2.0 requirement is the union over the whole visible family after definite local supplies. A dynamically reached handler must be available and compatible at the use. For a variable, the declared mode determines whether installation saves a payload, a resource, a reference or a borrow of lexical slots. Bare assignment cannot install a symbolic binding. The object-content transfer overload remains a design proposal.

| Source form | Operation and scope behavior |
| --- | --- |
| `effect @bits <- rhs` | Transfer bits into TLS, save the preceding payload, restore it on scope exit. |
| [`effect init @bits { ... }`](#initializing-a-bits-symbol) | Initialize the new bits payload with the written block. |
| [`effect init @bits(args)`](#initializing-a-bits-symbol) | Invoke the selected constructor on the new bits payload. |
| `effect @resource <- rhs` | Acquire an eligible whole-region owner for this scope, preserve any hidden owner and restore lookup on exit. Releasing the new acquisition does not revive its consumed ordinary source. |
| `effect @object = rhs` | Temporarily rebind the reference; restore the previous reference on exit. Mutations of either referent are not rolled back. |
| `effect @parser = p` | Borrow the existing lexical record `p` for the scope. Restore the preceding borrow on exit. |

### Initializing a bits symbol

[Both forms](Source.md#direct-initialization-of-a-bits-symbol) install a fresh payload for one bits value symbol. Resolve the symbol and its declared type first. The same rules apply to `val @s:T`, its shorthand `symbol @s:T` when T is bits, and a visible `val` cap member. Reject a reference or pointer symbol even if its target is bits. Other [storage categories](#symbolic-storage-categories) keep their own installation forms.

The destination is the new TLS payload. Apply the [ordinary initialization rules](Storage.md#nominal-declarations-and-construction) for that type. A block must complete initialization on every normal exit, including when the block is empty. Parentheses require a unique applicable constructor, as for `init a(args)` on a reserved destination. Prepare arguments once in written order. If preparation fails, skip later arguments and constructor entry. Neither form requires a separate `make` or a copy from an existing value. Keep `effect @s <- value` for bits transfer.

During preparation, field initialization places belong to the new destination. A symbolic use of `@s` still requires and selects the preceding binding. A first installation needs no earlier binding unless preparation itself requires one. Publish the new binding only after initialization and its required cleanup succeed. On failure, leave it unpublished and preserve the effects of work already performed. Both installations yield `void` and follow the [ordinary scope restrictions](#installing-a-declared-symbol). On every scope exit, including unwinding, restore the payload hidden at publication or the prior absence of a binding.

### Writing a field of an installed bits value

In procedural code `@s.field <- value` writes a writable stored field of the active bits payload. Apply the usual field access and bits transfer rules. Require the active binding at this use. A renamed selection of the same symbol reaches the same payload. A helper's write remains visible to its caller while that installation is active. A nested installation hides the edited payload and restores it on exit. A handler replaying captured bits with `perform` writes to the replayed payload. `behave` uses the current binding.

A field write installs nothing. It can occur in an ordinary loop body or a single-brace `here` callback subject to ordinary write permissions. Reject a write to a readonly field and bare replacement of the whole bits binding with `@s <- value` or `@s = value`. [Nested parser example](../design/SymbolicDynamicScope.md#keeping-diagnostic-progress-across-parser-calls)

### Borrowing a lexical record

Declare `view @s:V` for writable access or `view @s:const V` for readonly access to a [lexical record](Storage.md#lexical-records). The symbol has its own [declaration UUID](Modules.md#declaration-identities). Bind any free owner roles in the declaration's `∀` clause. For example, `view @parser:Parser[S,P] ∀[const owner S, owner P]` requires a single S for all source components and a single P for all session components of that `Parser`.

**Installation.** In `effect @s = p`, evaluate the operand once under the previous bindings. It must designate a live lexical record acceptable to the corresponding `view` formal. Check nominal type, component access, actual owner relationships and [allocation authority](Storage.md#owner-qualified-construction). Establish the borrow of all slots and their owner associations together on success. A failed preparation leaves the previous binding in place. Neither bits transfer with `<-` nor fresh reception with `:=` installs a view symbol.

**Use.** In procedural code `@s` designates the borrowed record. Component selection, passing it as a view argument and calling its methods follow the same rules as for the formal. Each borrowed target carries the actual owner and permissions of its role. A callee can therefore pass `@parser.run` and `@parser.issue` together to an operation requiring one allocation-capable owner P. The symbol's owner parameter names are local to its declaration.

**Restoration.** A nested installation can select a different record with different actual owners. On every exit restore the preceding association, including its access and authority. Changes to slots and targets persist. When a procedure handler captures a view symbol, `perform` replays the saved borrow of the same slots and observes their current contents. `behave` uses the current binding.

**Lifetime.** Keep each record and its dependencies live while its binding is active, hidden or saved for replay. The borrow stays within the same synchronous call chain. Reject a use or restoration that could outlive its dependencies, including a transfer that would require a retiring activation's slots at entry. [Incoming bindings and checked departures](#incoming-bindings-and-checked-departures) · [Parser example](../design/SymbolicDynamicScope.md#borrowing-a-parser-context)

### Bottom-returning here symbols

A procedure can install a synchronous exit for use by its callees. `behave` selects the active installation by symbol identity. An outward `return` from the selected single-brace body has the same destination and cleanup obligations as one from an [explicitly forwarded `here` body](#direct-lexical-access). Every intervening call preserves the supplying activation, including calls across module boundaries and calls with no written `here` parameter.

| Source form | Contract |
| --- | --- |
| `here @s(x:T) -> ⊥` or `symbol @s:here (x:T) -> ⊥` | Declare the same synchronous callback contract at a definition site. Either spelling admits an empty parameter list. Preserve the written labels, order, types, modes, access and owner relationships. The type-oriented form also admits the positional signature `symbol @s:here (T1, T2) -> ⊥`. An attached `export` publishes the identity for selection with `symbol from`. |
| `effect @s = (x, y) => { … }` | Check the inline literal against the declared formals and the [single-brace installation restriction](#effect-installations-in-here-callbacks). On reaching the installation, make the body available until scope exit. Installation yields void. The body runs only on invocation. |
| `behave @s(a, b)` | In a procedural context, invoke the effective installation once with the ordinary argument preparation and current dynamic bindings. An argument departure skips the body. Every reachable use requires an active installation, including through a helper. The call has no normal successor. |

**Return destinations.** In a single-brace literal, `return e` belongs to the particular enclosing callable activation that supplied it. Check the operand and its lifetime against that callable's result, and enforce its successful-exit obligations, including promised initialization. A bare return can complete a void supplier. In a double-braced literal the return belongs to the callback itself. Check every installation against `⊥` after its applicable cleanup. Reachable fallthrough, local return or feedback delivering normally to the invoker rejects. An independently permitted throw, a bottom call or divergence can satisfy bottom. The symbol type by itself does not specify a particular return destination. A callback-level `break` in an installed literal has no originating receiving call and rejects. Loops inside the literal retain their own control targets.

**Unwind.** A successful outward return passes ordinary catches, abandons the pending helper calls and runs their entered cleanup. An intermediate frame's `finally` or deferred action can complete locally while the supplier's return remains pending. Delivery waits for the required drains. A failure during argument preparation belongs to the invocation site. A failure escaping a single-brace body follows the supplier's live lexical failure boundary. Check its obligations at the supplying installation. Double braces retain ordinary callback failure checking. An escaping cleanup failure follows the existing replacement and aggregation rules. [Protected exits](Iteration.md#effects-failures-and-cleanup) · [Return state and cleanup](ResultsAndCleanup.md#deferred-failures-and-return-state)

**Availability.** Shadowing saves the previous binding and every scope exit restores it. Two active executions of the same source installation designate distinct activations. The checker must establish the live lexical slots, owners, return and failure destinations, and required incoming effects at each possible invocation. A scoped replay of an ordinary procedure may restore a saved binding only while its original installation and dependencies remain valid on the current synchronous call chain. Check completed initialization, mutation and release across nested calls, recursion and repeated invocations. [Direct lexical access](#direct-lexical-access)

The declared kind admits invocation through `behave`. Bare `@s(...)`, `perform @s(...)`, reading a handler value and installing a procedure family by name are invalid for this kind. A module selection supplies the identity only. Passing the binding to another Actor, retaining it after scope exit or installing it as a startup default cannot supply a live return destination. A new Actor can send a request to the loop for dispatch in its own activation. This form specifies inline installations of bottom-result bodies. [Actor entry](Concurrency.md#launch-and-completion)

## Overload resolution

**Overload resolution** determines which methods apply and whether there is a unique winner for the given inputs under the rules of the call form. The same judgment governs calls with and without a receiver. Distinguish the [module selection of a family](Modules.md#selecting-method-families) from the choice of a method for a call.

* **Method selection** settles the method at compile time when established facts suffice.
* **Method dispatch** resolves a remaining method choice at runtime using actual evidence from the prepared call. The compiler checks the admitted cases and prepares the alternatives. Different inputs can have different winners. Ambiguity for the same inputs remains a static error.

Method selection and method dispatch must agree for the same interpretation and call facts. Preserve [operand preparation and failure](#argument-binding-and-defaults) in either case. A native specialization implements the same method. [Micro-dispatch](../design/AheadOfTimeExecutionPreparation.md#local-micro-dispatch-points) chooses a local operation inside a method at runtime. Neither contributes an overload.

## Member selection and receiver access

Resolve the operation in the call’s selected module interpretation. The written form determines the candidate families and their priority. Within the winning family, the actual receiver and other operands determine the unique most-specific applicable method.

| Written operation | What identifies the field or family |
| --- | --- |
| `x.id` | A stored field is selected through the receiver’s declared view. A computed accessor invokes the visible accessor for that member. Stored fields and computed accessors of the same spelling conflict when brought together. |
| `x.quote(args)` | Consider applicable OO methods first. Within OO try fixed methods, then variadic methods. Within each group prefer the concrete receiver over abstract defaults. Then apply the [named dotted call](#named-dotted-calls) rules for free families. An explicit `super.quote(args)` starts at the lexical storage parent. |
| `x(args)` for a data receiver | The selected type carries its own `(())` family. A forwarding `here` call retains the receiver and the supplying view. |
| `x[i]`, `x[i] <- v`, `x[i] = target` | Indexed read, indexed value transfer and indexed reference binding each have their own receiver family. For ordinary indexing, try fixed methods across all eligible OO and free families before considering variadic methods. See the [per-operation priority](libraries/Collections.md#bounds-and-indexed-destinations) for abstract defaults and free operators. |
| `make T(args)` | The selected constructor initializes a destination under its owner. Constructor `super(args)` initializes the embedded direct parent. |

The unreleased [`-> view E` requirement](ResultsAndCleanup.md#bodyless-view-result-requirements)
on a bodyless member also applies to an indexed read. Select the
implementation by the ordinary call rules before checking its
definite result against the requirement. For a [generic function or
procedure with a body](ResultsAndCleanup.md#forwarding-a-view-result), establish that
contract in the selected specialization. A receiving declaration cannot
resolve an ambiguity.

<a id="named-instance-dispatch"></a>

### Named instance calls

[Selecting](Modules.md#selecting-method-families) `Utf8StreamOut { writeUtf8 }` checks that the abstraction exposes the family. The call still takes its receiver from `out.writeUtf8(piece)`. Use the same overload resolution and access checks as when selecting the type alone.

For an ordinary `x.m(args)` through an abstract type A, check the operation promised by A and the receiver's [nominal conformance](Storage.md#nominal-declarations-and-construction). Keep the [identity of each requirement](Modules.md#visibility-and-family-identity). A bodyless declaration imposes an obligation and supplies no executable candidate.

1. **Receiver.** Use the actual concrete type D of the prepared receiver to find the visible implementation family `D.m` in the call's selected interpretation. Include eligible inherited implementations under the ordinary storage inheritance and [brand](#methods-of-a-nominal-brand) rules. Changing only the abstract view cannot choose a different implementation for the same admitted call.
2. **Overload.** Use the actual receiver and prepared arguments to determine the unique most-specific applicable method. Apply the [member priorities](#member-selection-and-receiver-access) above, trying fixed methods before variadic methods. Within each group try concrete implementations before applicable abstract defaults. If defaults compete, apply ordinary specificity, including the declaring receiver types. Count the same inherited body once. For otherwise identical signatures a strict descendant's default wins over its ancestor's. Equally applicable defaults on unrelated parents are ambiguous. Neither written parent order nor [C3](#c3-for-type-qualified-calls) breaks a tie.
3. **Contract.** Check the winner against every applicable requirement in the selected view. One method can satisfy several distinct families. Preserve parameter modes, access, owners, result, callable kind, checked departures and [family-wide incoming requirements](#incoming-bindings-and-checked-departures). A conflict, ambiguity or failed check is an error. A free helper cannot discharge a required member.

The compiler may settle the receiver family, the overload or both ahead of time. Knowing the family alone can still leave the overload for dispatch. For example, at [`desk.quote(parcel)`](../design/DomainLanguageDesign.md#how-receiver-dispatch-works) a known ShippingDesk can receive either a Letter or a Crate. Dispatch uses the prepared parcel without evaluating the receiver or arguments again. [Shared implementations](../design/DomainLanguageDesign.md#one-implementation-for-two-abstract-families)

### Methods of a nominal brand

For `type B =: T`, use the [selected behavior of T](Modules.md#brand-visibility) to determine which overloads B derives. Each distinct overload keeps its family identity. Determine the signature at B as follows.

| Source | Signature on B |
| --- | --- |
| An implementation of an abstract requirement | Use the requirement under the inherited conformance, with B as the concrete receiver or qualifier. Keep fixed types in the requirement. |
| An independent instance method, including an accessor, indexing member or call operator | Replace the receiver T with B. Keep the explicit parameters and results. |
| An independent type-qualified method | Change `T::m` to `B::m`. Keep the explicit parameters and results. |
| A public constructor of a [bits product](Storage.md#nominal-brands-of-bits-products) | Construct B in the actual destination. Keep the explicit parameters, labels, defaults and requirements of T's constructor. |
| An operation supplied by a knowhow implementation | Instantiate the [operation requirement](#deriving-knowhow-for-a-nominal-brand) with the derived head arguments. |

Use ordinary [overload resolution](#overload-resolution). For the same signature, a visible implementation explicitly supplied for B takes precedence over a derived implementation. An ambiguity, invalid access, unsatisfied effect or failure in a selected implementation cannot trigger a retry on T. A dotted call that finds a free helper on T alone contributes no member to B. Construction and [intrinsic numeric operations](Storage.md#numeric-brands) retain their own rules.

A derived call reuses the original implementation in its definition environment. At the call boundary use the backing representation for the corresponding branded positions. Retain the implementation's actual callable kind even under a `proc` ceiling. Preserve parameter modes, owners, access, lifetimes, incoming bindings and departures. Evaluate each operand once. This adaptation is local to that call. It cannot reinterpret a container of B as a container of T. If the original body cannot serve the derived contract under these rules, the demand fails.

A derived constructor keeps its original family and method identities. Adapt only the construction destination. An explicit parameter of type T still requires T. Reserve once for `make`, before preparing arguments in written order. On a reserved target, `init` uses that target directly. Preserve the original field destinations, parent construction, cleanup and failure behavior. Successful completion delivers B without constructing an intermediate T.

For example, the body of `UInt64.hash()` can return `self`. When `Row` is a nominal brand of `UInt64`, the reused body still receives its UInt64 representation. The [Hashable requirement](libraries/Collections.md#hashable-keys) fixes the result at `UInt64`. Likewise, `String.emitStr()` can pass its receiver to a private helper accepting String. That helper retains its original signature and binding.

### Short and explicit instance receivers

On a short instance head write `const func` or `const proc` for readonly receiver access. Any permitted [publication prefix](Modules.md#publication-prefixes-and-module-defaults) comes first, as in `export const proc Price.emitStr()`. Without `const` the short head requires writable access. Reject `const` between the callable kind and the receiver type. The [v0.3.0 short order](https://github.com/e-wrks/cod-lang/blob/v0.3.0/spec/Calls.md#member-selection-and-receiver-access) has no compatibility period.

This rule applies to definitions and bodyless requirements for named instance methods, field accessors, indexing members and call operators. Each operation retains its ordinary access checks. Free and type-qualified calls have no implicit `self`. Reject the receiver prefix on their declarations and on constructors.

| Declaration head | Use | Implicit callee-local binding |
| --- | --- | --- |
| `const func T.@label()` | `x.label` | `const ref self:const T in O` |
| `func T.@label()` | `x.label` | `const ref self:T in O` |
| `const func T.inspect(n:u64)` | `x.inspect(n)` | `const ref self:const T in O` |
| `func T.update(n:u64)` | `x.update(n)` | `const ref self:T in O` |
| `const proc Price.emitStr()` | `price.emitStr()` | `const ref self:const Price in O` |
| `const proc map[K,V].len()` | `stock.len()` | `const ref self:const map[K,V] in O` |
| `const func Dense.([])(index:UInt64)` | `x[i]` | `const ref self:const Dense in O` |
| `const func T.(())(n:u64)` | `x(n)` | `const ref self:const T in O` |
| `proc T.(())(n:u64)` | `x(n)` | `const ref self:T in O` |

In the calls above, prepare the receiver once before the explicit arguments. [Infix membership](libraries/Collections.md#collection-operations) retains its written order, key first. A later rebind of the supplying slot preserves the selected target, its actual owner and its lifetime constraints. The callee’s `self` slot is fixed in every row. It cannot be rebound or supplied as a rebindable slot. A writable target can supply a readonly receiver. Reject writes through readonly `self` and lending its target for writable access.

O in the table denotes the actual owner. A short head introduces no source name for that role. The readonly short form has the same receiver contract as `(const T in O)` with `const owner O`. It cannot allocate through that role or pass it where allocation authority is required. Independently established access and authority remain available even when two roles select the same actual owner.

To name the owner, write `func` or `proc` followed by `(const T in O)` or `(T in O)` and declare O in the ordinary `∀` clause. Reject a leading receiver `const` on this explicit form. Check its target access and [allocation authority](Storage.md#owner-qualified-construction) independently. Equivalent short and explicit receiver contracts supply the same member signature when the remaining terms agree.

The receiver prefix leaves callable kind, result access, checked failures and [incoming symbol requirements](#incoming-bindings-and-checked-departures) unchanged. For example, `const proc Price.emitStr()` can read the price and write through the installed output stream. Its caller must still meet the [renderer’s requirements](libraries/String.md#building-and-rendering).

### Named dotted calls

The production compiler warns by default when a named dotted call can reach a free family. An option can lower the diagnostic to information.

Resolve `n.score(args)` in the selected module interpretation. Evaluate the receiver once. Use the following order.

1. Try the [named instance methods](#named-instance-calls) visible on the receiver and applicable abstract defaults in the member priority order above.
2. If no OO method applies, try the free family at the written spelling in the caller’s local declarations or explicit selections. Pass the prepared receiver as the first actual, followed by the written arguments.
3. If that family is absent or has no applicable overload for those arguments, try the public free family at that spelling in the nominal receiver type’s defining module, under the receiver’s selected interpretation. A public alias there can select a re-export. A private helper cannot supply this tier. Re-exporting or renaming the receiver type preserves its defining module. Other modules that happen to export the type, define an argument type or appear in the dependency graph do not supply candidates.

The first tier with applicable methods must yield a unique winner. An ambiguity, conflicting interpretation or failed check on the winning method (including access, ownership or effects) is a diagnostic. Only absence or lack of an applicable overload proceeds to the next tier. Discovering a family through the receiver creates neither a local alias nor extension permission. For `score(n, args)`, resolve the bare callee in the caller’s scope. If its family has no applicable overload, diagnose that call. [Module visibility](Modules.md#visibility-and-family-identity)

Suppose the model publishes `Node` and a free `score(Node)`, and `Node` has no applicable OO member named `score`.

| Client selection | `n.score()` | `score(n)` |
| --- | --- | --- |
| Only `Node` | Calls the model’s public family. | Unknown callee. |
| Also an unrelated `score(Int64)` | Calls the model’s public family. | No applicable overload in the selected family. |
| Also a client-selected family with an applicable `score(Node)` | Calls the client-selected family. | Calls the client-selected family. |

If a selected receiver view supplies an applicable OO member, it wins the dotted call in each row. An explicitly selected alias such as `rank` is usable as `rank(n)` or `n.rank()` under its own spelling.

### Type-qualified methods

Write `func T::m(args) -> R` or `proc T::m(args) -> R` to declare a named method on a nominal type. The qualifier is a type, including an applied member type. A method with a body provides an implementation. A bodyless declaration on an abstract type requires a compatible implementation on demand. An abstract type may also publish a concrete body directly. A type-qualified method has only its written parameters. It has no implicit `self`, receiver access qualifier or receiver owner.

| Call form | Selection |
| --- | --- |
| `T::m(args)` | Start at the selected type T in the call’s module interpretation. A type parameter can supply T when its declared constraints admit the operation. Resolve it with the actual bound type and selected interpretation. Demanding a bodyless member on an abstract type alone fails if lookup supplies no implementation. |
| `super::m(args)` in a type-qualified method | Continue in the current call’s type linearization immediately after the type supplying the executing body. Preserve the original starting type and selected interpretation. |
| `super(A)::m(args)` | Require A to be a strict ancestor of the type declaring the enclosing body. Start a fresh qualified lookup at A, as in `A::m(args)`. This explicitly chooses that ancestor’s chain. |
| `super::m(args)` in an instance member or constructor of a product | Start a qualified call at the lexical direct storage parent. The call can run before parent initialization if its written operands are ready. Only a successful constructor `super(args)` establishes parent readiness. |

For the named ancestor form in an instance member or constructor, A must be a strict storage ancestor. A free helper has no lexical type for either super form. A type-qualified body has no instance for `super.m(args)`. An instance-qualified dotted call and a bare free call each keep their own candidate families. Each `::` call with a type qualifier requires a type member and never looks for a free fallback.

Find the member family in the selected type view. Apply ordinary overload resolution to its visible signatures using the **explicit arguments**, including ordinary specificity and ambiguity rules. Apply the type order below to implementations of the **selected signature**. A later parent’s narrower argument overload can win. C3 cannot decide between incomparable argument signatures, merge independently defined families by spelling, or repair a failed access, callable-kind, owner or effects check. Check the selected body against the demanded contract. For a super call the candidates start at the specified point. A missing required body or successor is a located error on demand. The ordinary family-wide effect checks, written operand order, failure and cleanup rules apply. Qualifying a call by T supplies no allocation authority. An inherited factory delivers its declared result type.

#### C3 for type-qualified calls

Use the [final abstract parent list in the receiving module world](Modules.md#a-type-in-the-receiving-module-world). For a product, prepend its single direct storage parent if present. For example, the defining head `type HolidayParcel <: Handling, Peak;` requires Handling before Peak. Every ancestor order used in the merge must correspond to the selected interpretation. C3 consumes the completed lists. Import order has no further role in resolving the call. Instance calls still use ordinary receiver and argument specificity. [Nominal declarations](Storage.md#nominal-declarations-and-construction)

For a type T with ordered parents P1 through Pn, its linearization begins with T. Merge the linearizations of P1 through Pn together with the direct parent list. At each step choose the first nonempty list head that occurs in no other list’s tail. Append it once and remove it from every list where it is the head. With no parents the linearization consists of T alone. Diagnose a cycle, a duplicate direct parent identity, or a nonempty merge with no eligible head at the composition that introduces it. For example, parents that independently require X before Y and Y before X cannot be combined in one ordered head.

For the selected signature, take the first implementation in the linearization. Skip bodyless requirements and retain their obligations. A cooperative `super::` call continues in the same order. The order cannot combine distinct member families or settle a conflict between concrete contributions to the same slot. An imported override of the same member signature uses the ordinary preceding-family interpretation for `default m(args)`. This delegation keeps the original type and position for any subsequent cooperative super call. [Module selection](Modules.md#visibility-and-family-identity) · [Worked tariff](../design/DomainLanguageDesign.md#cooperative-type-qualified-tariffs)

## Symbolic storage categories

| Binding category | Storage and writes |
| --- | --- |
| Bits value symbol, `val @x:T` or `symbol @x:T` when resolved `T` is bits | `effect @x <- rhs` evaluates the RHS and transfers its bits into an independent TLS payload. Later writes to the source leave the installed value intact. [`effect init`](#initializing-a-bits-symbol) initializes that payload directly. [Field writes](#writing-a-field-of-an-installed-bits-value) update it while installed. |
| Function-valued symbol, `func @f()->T` or `symbol @f:func()->T` | `effect @f <- chosen` prepares the ordinary function value and installs that selection for the scope. `@f()` calls the selected function. |
| Functor-valued symbol, with `in O` on the callable | Install a functor value with a receiver in the actual owner. A read preserves the selected receiver and its owner. |
| Existing non-bits object-reference symbol | It references an object inside a region supplied by a region symbol. `effect @x = rhs` may select another such region, subject to the declared type and actual region lifetime. No object is copied into TLS. |
| `ref @x:T in @arena` or `ptr @x:T in @arena` | A borrowed target in the region selected through @arena at installation; T may be scalar/bits or an admissible object type. `effect @x = rhs` installs the reference and actual-owner association. |
| `ref @x:T in S ∀[owner S]` or `ptr @x:T in S ∀[owner S]` | A borrowed target whose one actual owner is established from the RHS; lexical and ordinary regional owners are admitted without installing a region symbol. |
| View symbol | [Borrow the lexical record's slots](#borrowing-a-lexical-record) with their declared access and owner relationships. Component writes follow ordinary lexical rules. |
| Region symbol | It provides the whole-region resource under the existing ownership contract. Shadowing preserves hidden owners; extraction remains forbidden. |
| `symbol @s :own handle S` | `effect @s <- make own handle S(...)` installs one scoped owner. A handle argument borrows the active instance. Shadowing preserves the hidden instance, and leaving the installing scope restores the preceding binding. The [native effect contract](NativeInterop.md#native-handles) specifies cleanup and call-path acceptance. |
| Bottom-returning here symbol | An inline installation supplies a live synchronous body. The binding is scoped and can be invoked with `behave`. [Here symbols](#bottom-returning-here-symbols) |
| Symbolic procedure | A scoped installation supplies a handler. `perform` replays its required symbolic bindings and `behave` uses current bindings. Each selected owner must remain live through use and restoration. |

Every `effect` installation expression yields void. The [`effect return` statement](ResultsAndCleanup.md#explicit-tail-transfer) installs no binding. Selection or definition of a symbolic procedure supplies its identity or methods. An installation supplies its active handler. Assignment of a symbolic procedure with `effect @p = source` rejects. Scoped restoration restores the hidden binding and preserves ordinary updates made to its referents.

## Argument binding and defaults

Ordinary parameter and argument lists follow the [comma-separated list rule](Source.md#comma-separated-lists). An optional final comma leaves all binding and default decisions unchanged.

**Trailing body.** A call may have one trailing body after its argument list and any [`where` clause](#declaration-and-call-clauses). Write `(parameters) => { ... }` or `(parameters) => {{ ... }}`. For a niladic body the trailing form may omit `() =>`. Bind the body to the first parameter of each candidate before mapping the parenthesized arguments. For a [generator](Iteration.md#generator-and-loop-body), that parameter is the implicit `yield`. Positional arguments then start at the second parameter.

A trailing body requires the first parameter to be a `here` parameter. Reject a candidate if it lacks that parameter or if the argument list also supplies it or requests its default. Never search later parameters for a match.

**Inline body.** Inside the argument list, use the same forms with an explicit header, including `() =>` for a niladic body. Ordinary positional or named binding must select a `here` parameter. A label follows the entire literal, as in `() => { send(bytes) } -> deliver`. Several parameters may each receive a body.

In both forms, prepare the arguments in written order, associating each body with its supplying activation at its written position. Run the body only when invoked, with the [lexical access and control destinations](#direct-lexical-access) of its brace form.

A positional argument fills the next declaration slot. An in-position `value -> name` does the same. After the first out-of-order label, every remaining argument must name its parameter. Reject unknown or duplicate names and missing required slots. Explicit null fills its slot. Omission or a written `-> name` requests its declared default. An implicit empty variadic pack uses no declared default.

Resolve overloads using the declared signatures, supplied operands, constraints and default metadata. Ordinary specificity precedes the fewest used defaults. A remaining tie is ambiguous. Apply the [input owner equality rules](#specificity-of-input-owner-equalities) when comparing fixed signatures. Reject a family in which distinct fixed methods offer an identical positional signature, including one introduced by omitting trailing defaults, after applying any permitted explicit override. Inspect the expressions of used defaults only after establishing a unique winning method.

| Default form | Environment and scope |
| --- | --- |
| `{ expression }` | Use the callee's definition environment. It is not an extra full lexical scope merely because it is grouped. |
| `{{ return expression; }}` | Immediately invoke an ordinary niladic callable in the caller context. Its explicit return supplies the default value. An ordinary free local name resolves in that caller context, with direct access to the caller’s live slots. |

Only [adjacent opening braces](Source.md#adjacent-opening-braces) select the caller context. In `n:UInt64 {{ return { amount } } }`, resolve the free name `amount` in the caller. A separated pair starts a definition-context default whose expression begins with the second brace. Check that expression in the definition environment even if the caller has a suitable local. An invalid caller default such as `n:UInt64 {{ amount }}` lacks its required explicit return. Do not retry it as a definition-context expression.

Prepare explicit value arguments once in written order, then evaluate requested or omitted caller-context defaults in parameter order. At callee entry initialize the parameters in declaration order, evaluating any definition-context defaults there. A failure skips the remaining work in its phase and propagates with the applicable ownership and cleanup obligations. The symbolic names in a caller-context default retain their defining identities and read their current bindings at use. An explicitly supplied argument skips its default and its effects.

For the [`source_location()` intrinsic](BuiltinModules.md#source-locations), `{{ return source_location() }}` supplies the written caller’s position. The default `{ source_location() }` supplies the intrinsic’s position in the definition. Explicitly forwarding a location preserves that selection through another call.

### Specificity of input owner equalities

Otherwise aligned fixed overloads can differ in the equalities required between their input owners. This changes the [v0.4.0 duplicate signature check](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#argument-binding-and-defaults) for these patterns. Keep the ordinary family priorities, modes, nominal types, access checks and restrictions on collisions from omitted defaults.

* **Compare declarations.** Align corresponding input positions and the owner uses within them, respecting binding scopes. Record which positions must have the same actual owner, including transitive consequences. A repeated binder requires equality. Independent binders permit equal or different actuals. The fixed owners promised by two input readers can impose such an equality. A fresh selection on each future invocation supplies no fixed identity by itself.
* **Check applicability separately.** Map each call's arguments to that candidate's formals. Require proof of every required equality using the available static facts, including valid branch facts. Unknown equality cannot satisfy a shared requirement. A particular pair of equal actuals never adds an equality to the declaration. Preserve the ordinary checks for each candidate and report unavailable compiler evidence as a limitation.
* **Rank applicable patterns.** Prefer P over Q exactly when P entails every equality required by Q and Q does not entail every equality required by P. Equivalently, P requires a strict superset of the equalities after closure. Renaming a binder or repeating an implied equality gives no distinction for the duplicate check. Neither a count, a result type, an expected destination nor declaration order gives a preference.
* **Require a unique winner.** Report incomparable best candidates at the call. Identify the conflicting requirements by input position. A more general method cannot resolve that tie. Never insert a runtime owner test to decide between overloads. Preserve the selected operation through preparation and execution.

Thus `(O,O)` wins over `(L,R)` when sharing is proved. With no such proof only the second applies. The [reader and crossed patterns](../design/ParameterUnification.md#which-owner-pattern-is-more-specific) show why counting owners fails. When owner and knowhow requirements change together, this rule establishes no priority between them.

<a id="knowhow-constraints-and-free-operations"></a>

## Knowhow constraints and operation families

A new operation in a knowhow introduces a [method family](Modules.md#visibility-and-family-identity) scoped to its declaring head. A [method family selector](Modules.md#selecting-method-families) can bind that family under a short name such as `cross_cmp`. The same rule applies to operators such as [`Monad::(>>=)` and `Alternative::(<|>)`](libraries/Monad.md#capabilities-for-composition).

A module declares a named constraint with `knowhow Head[A, B] { … }`. Its parameters bind types. Its body declares required operation families by signature or refers to existing ones by `using`. A `proc` signature sets a procedure ceiling, allowing compatible `func` and `proc` implementations. A function requirement admits only a function. Match the ordinary argument modes, owner relationships, results and effects. An application such as `CrossComparable[A,B]` is a constraint in a generic declaration clause. It supplies no value type, storage, allocation authority or implicit receiver.

The head and each operation have independent [publication prefixes](Modules.md#selecting-knowhow-implementations).
This applies to both a bodyless operation and its definition in an implementation block.
A mark on either preserves the declared signature, callable-kind ceiling and family identity.

An implementation module imports the existing head and writes `knowhow Head[types…] { … }`, optionally with an outer `∀[…]` clause for conditional applicability. The bound head identifies an implementation block even when some arguments are type parameters. Supply bodies for the head’s own requirements and establish each explicitly shared requirement under its original identity. Importing the head authorizes implementation of its own requirements inside that block. Sharing an operation grants no right to extend its source family. Duplicate or missing requirements and incompatible implementations are errors. A third module may supply an ordinary implementation for two external types. Neither operand needs a new nominal parent. Only the module defining the head may declare its [reductions and derivations](Modules.md#publishing-knowhow-relations).

At a constrained call, substitute the actual types and resolve the requirement in the selected module interpretation. Apply [reductions before choosing implementations and derivations only as a fallback](#knowhow-relations). Among ordinary implementations, check conditional constraints and select one most-specific applicable implementation using ordinary specificity. Equivalent paths to the same implementation coalesce. Distinct equally applicable implementations or incomparable best candidates are ambiguous. An unresolved requirement is an error at the demand. The declaration alone and a same-spelled unrelated operation supply no implementation. Check each selected operation in its real callable context. A `func` may use a conditional implementation only where the selected body and every operation it calls are function-callable. A `proc` may call an eligible function or procedure. A procedure-only cursor does not make a function body that invokes its methods well-typed.

The generic body binds the operation family in its definition world. Its named constraint carries the selected implementation for that specialization through nested constrained calls. Ordinary lookup of other names stays in the defining interpretation. The constraint requires no runtime dictionary allocation. See [module selection](Modules.md#selecting-knowhow-implementations) and the [ordering declarations](libraries/Ordering.md#relations-between-the-four-heads).

The type parameters in `Head[A, B]` illustrate the ordinary case. A [cap binder](#cap-declarations-and-parameters) instead declares a parameter of the cap kind, as in `knowhow Alternative[cap M]`. Apply the head as `Alternative[TextParser]` in a requirement or implementation. Substitute the declared cap identity in operation signatures. Never substitute a receiver type or a list of symbols for the cap. The keywords that introduce a generic declaration clause leave head parameters and applications in their own brackets.

### Knowhow operation identity and calls

Register a fresh operation in its declaring head, with its own [family UUID](Modules.md#declaration-identities). Overloads of that operation in the head share the family. The head can declare several independent operations. Two heads in one module may each declare `cmp` with identical signatures. `ByWeight::cmp` and `ByVolume::cmp` have distinct identities from declaration, even when private or unused. Only a [reference to an existing operation](#sharing-an-operation-by-using) shares that family across heads.

Keep the resolved family and the applicable evidence through generic substitution and inlining. A short name bound in a caller cannot redirect a resolved call in a helper. An application such as `ByWeight[Parcel]` specifies the demand on the family. Neither application nor specialization creates another family. Preserve the defining identity through head aliases, operation aliases and re-exports. For a failed demand in a helper, [identify the operation](Modules.md#method-identities-in-error-reports) by its qualified use in the helper, its qualified declaration and its family UUID.

* `ByWeight::cmp(a,b)` selects the visible operation through the head. Infer the applicable head arguments and method arguments from the call and available constraints under the ordinary rules. Keep an unresolved demand visible. Qualification supplies no evidence. It cannot fall through to a free homonym.
* `cmp(a,b)` and `compareWeight(a,b)` use the family bound to that name by declaration or [selection](Modules.md#selecting-method-families). An alias of a qualified operation selects that same family. Resolve the name before considering overloads. Requiring both `ByWeight[T]` and `ByVolume[T]` cannot choose between two short bindings of `cmp`.
* `Monad::(>>=)(x,k)` names an operator explicitly. Selecting the same operator for `x >>= k` preserves its fixity and family. Keep the written operand order, its single preparation and the ordinary invocation rules.

These are receiverless calls. A knowhow head supplies no type receiver, implicit operand or `super` chain. Resolve the qualifier by declaration kind. [Type-qualified methods](#type-qualified-methods) retain their own overload and inheritance rules. In either spelling of a knowhow operation, use the same applicable constraints, [relations](#knowhow-relations), eligibility and ranking, callable kind, checked exits and family-wide incoming requirements. A competing head's effects cannot enter this check just because a name matches.

### Sharing an operation by using

```cod
knowhow FreightOrder[T] {
    using ByWeight[T]::cmp
    proc surcharge(x:const T in O) -> UInt64 ∀[const owner O]
}
```

In a head body, `using H[args]::m` refers to the visible operation of that application. Check arity and kinds. Substitute the supplied head arguments into the required signatures, preserving their local binders without capture. `FreightOrder::cmp` now denotes the family of `ByWeight::cmp`. A bare `using f` or `using (op)` can likewise refer to a visible, independently declared free family. Resolve the source in the defining interpretation before introducing its member spelling. An unresolved, ambiguous, inaccessible or cyclic reference is an error at the entry.

#### Required overloads of a shared family

A signature on `using` states a **minimum requirement**. The referenced method family must cover every required signature under the actual substitution. Its other visible overloads remain available. [One required quote and two callable overloads](../design/ModuleWorlds.md#one-required-quote-and-two-callable-overloads)

| Entry inside a knowhow declaration | Required contract |
| --- | --- |
| `using H[T]::m` | Take the source member's required signatures after substituting the head arguments. |
| `using f` or `using (op)` | Reuse the unambiguous declared contract of the free family. If the intended contract is unclear, request an explicit signature here. |
| `using func f(…) -> R` | Require the written signature with a function implementation. |
| `using proc f(…) -> R` | Require the written signature with a compatible function or procedure implementation. |

In either explicit form, the name can also be a parenthesized operator or a qualified operation such as `H[T]::m`. Follow the ordinary bodyless signature rules, including any generic declaration clause. Place an optional [publication prefix](Modules.md#selecting-knowhow-implementations) before `using`, as in `export using proc (==)(…)`. Repeat the explicit form for each distinct required overload of the same family. The declaration supplies no body. A plain `proc` or `func` declaration without `using` still declares an operation of the current head. Do not pair adjacent declarations to infer sharing.

Check the two judgments separately.

* **Implementation checking.** Establish each required signature even if no client calls it. Check argument modes, labels, owner relationships, results, callable kind, effects and departures. A compatible implementation can be more general. Additional overloads need no corresponding requirement. A generic client given only the head may rely on the signatures it promises. Any further call needs its own justification.
* **Call resolution.** A shared name denotes the original family in the selected interpretation. Retain all visible overloads for ordinary lookup, applicability and ranking, including through qualification, a short alias or a re-export. Preserve already established evidence for a constrained call. Listing a signature neither filters the candidate set nor gives that signature priority. Retain [family-wide effect checking](#incoming-bindings-and-checked-departures), including requirements contributed by other overloads.

An extra overload can affect an ordinary call or its incoming requirements. It adds no obligation to the head merely by joining the family. For a missing or incompatible required overload, point to the implementation, cite the `using` signature and identify the canonical family. For an ordinary call with no applicable overload, diagnose the call itself.

An implementing block must establish a unique compatible operation for every shared signature under the actual substitution. For a referenced member reuse its established selection or resolve it with ordinary permissions. Reject a missing or competing provider, an incompatible signature or a fresh body that would replace the referenced member. Compare canonical selections under the same substitution and interpretation. Two paths to one selection count once. Never resolve a cycle through the demand being established.

For a free family, an explicit signature on `using` retains ordinary in-block implementation permission when the head and free family have the same defining module. Thus an author importing `Eq` can still define `(==)` inside [`knowhow Eq[AsciiBinCode]`](../docs/IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code). For a foreign free family, any new contribution requires independent extension permission. An existing compatible operation can discharge the slot in a declared implementation. A standalone overload never constructs evidence for the whole head on its own.

Sharing one operation does not imply either complete head. A client with only `FreightOrder[T]` may use its shared comparison. A demand for another operation of `ByWeight[T]` still requires the corresponding evidence. State a whole-head prerequisite as `∀[ByWeight[T]]`. Such a prerequisite alone adds no member spelling. An operation mapping in a reduction redirects a matching demand only. It leaves the original families distinct. [Parcels and counterexamples](../design/ModuleWorlds.md#two-orders-for-the-same-parcels)

### Knowhow relations

The author of any knowhow head can declare how to satisfy a demand for that head using another head. Write the demand on the left. The following declarations belong to a [library that defines `SealMatch`, `SameSeal` and `HasSerial`](../docs/IdiomaticCoD.md#declare-a-relation-in-your-own-library). Two scans of one type use the same operation as a direct request for `SameSeal`. If an implementation of `SameSeal` is missing, the library can compare serial numbers.

```cod
knowhow SealMatch[T,T] reduces to SameSeal[T] ∀[T] {
    accepts = same_seal
}

knowhow SameSeal[T] defaults via HasSerial[T] ∀[T] {
    proc same_seal(a:const T in L, b:const T in R) -> bool
        ∀[const owner L, const owner R] {
        return serial(a) == serial(b)
    }
}
```

Both forms start with `knowhow` and an application of the left head. Follow it with exactly one of `reduces to` or `defaults via`, one application of the right head, an optional `∀[T, …]` and the braced block. The outer clause binds type parameters only. Each must occur on the left and scopes over both applications and the block. Omit the clause for a closed rule. Operation definitions have their own ordinary declaration clauses. [Declaration ownership and visibility](Modules.md#publishing-knowhow-relations)

Match the left pattern against the actual type arguments by identity. Expand synonyms and type family defaults. Match a bound variable to one type, a repeated variable to that same type, and a type application by its family and corresponding arguments. A brand retains its own identity. Numeric promotion, conversions and common storage never establish a match. Keep a demand pending when a generic substitution can still change which rule matches. In particular, two independent binders can receive the same type. A repeated variable in a rule tests an established identity. Matching the rule cannot impose that identity on the demand.

**Constraint reduction.** Write a comma-separated list of `left = right` operation names, using parentheses for symbolic names. Resolve each name against its respective head. Map every left requirement exactly once. After substitution the mapped signature must serve every legal call to the left requirement. Preserve parameter order, argument labels at the call, types, modes, owner relationships, access, result and lifetimes. Match roles by position and permit renaming of local binders. The right requirement must respect the left callable-kind and exception ceilings. Reject a missing, repeated, unknown, ambiguous or incompatible mapping at the declaration. A mapping performs no conversion, argument evaluation or user code of its own.

**Fallback implementation (derivation).** Supply one ordinary operation definition for every left requirement, as in an implementation block. The right application is a prerequisite for the whole block. Bind calls to its required families to that selected implementation. Other names retain the definition's interpretation. Check the complete specialized body. In a derivation template, `func` requires a function and `proc` gives a ceiling. A `proc` template yields a function exactly when the specialized body satisfies all function rules, including the kinds of the calls it makes. A selected ordinary procedure remains a procedure. Check the resulting operations against the left requirements, preserving incoming symbol requirements, checked departures and cleanup.

**Resolution order.** Apply these rules at a demand for a constraint or its operation.

1. Follow a matching reduction, substituting into its right application and composing the operation mappings. The right side is a constraint even for a bare call on the left. An ordinary block whose entire head pattern falls under a reduction is invalid. A broader conditional block can serve its other cases. A brand-derived candidate cannot occupy a reduced case. Failure to satisfy the right side is final.
2. Use an already resolved constraint for the resulting demand when available. Otherwise select among applicable ordinary implementations, including [brand-derived implementations](#deriving-knowhow-for-a-nominal-brand). For an unreduced direct call through either spelling retain the ordinary visibility and overload rules for that family. A standalone overload cannot satisfy a constraint.
3. Only when no ordinary implementation applies, take the matching `defaults via` declaration. Use the prerequisite already carried by the generic caller if available, otherwise resolve the right demand by these same rules. Use the resulting implementation in the derivation body. If neither route supplies the demand, report the missing requirement.

Keep the selected operations and prerequisites through forwarding. A call through a reduction or derivation prepares the original arguments once in written order. Execute only the selected operation or derivation body. Ambiguity, an invalid selected body, an unsatisfied effect requirement or a departure never retries selection. No rule supplies the reverse implication.

**Consistency.** Within one head reject two reductions or two derivations whose left patterns can match the same substitution. A reduction may overlap a derivation because it always applies first. Draw a directed edge from each left head to its right head for both kinds of declaration. Reject cycles by canonical head identity at declaration checking, including through aliases. Also reject a circular proof through conditional implementations or a body that requires the very choice being established. Report the demand and the involved declarations. These checks concern establishing an implementation. Ordinary recursion within an established callable keeps its usual rules.

### Deriving knowhow for a nominal brand

For `type B =: T`, derive from the visible implementation block as a unit. Resolve synonyms in the head, then replace **all** explicit arguments denoting T with B in one step. Keep the other arguments, type binders and conditions. Match explicit positions before inferring generic arguments. An implementation which only mentions T in its body supplies no new candidate.

| Visible implementation for T = `String` | Derived head | Consequence |
| --- | --- | --- |
| `Eq[String]` | `Eq[B]` | Both operands of `(==)` borrow B. A visible `Eq[B]` written for the brand takes precedence. |
| `Comparable[String]` | `Comparable[B]` | Both parameters of `cmp` borrow B. Its result stays `Ordering`. |
| A library's own `SameLength[String,String]` | `SameLength[B,B]` | Both explicit positions change together. The block supplies neither mixed direction. |
| `CrossComparable[String,R] ∀[R <: Iterable[Rune]]` | `CrossComparable[B,R]` with the same constraint | A distinct R can still be a Rune array. For R equal to B, reduction requires `Comparable[B]`. |

Instantiate every operation's declared requirement with that head. The selected implementation supplies its actual kind and body under the [same call rules](#methods-of-a-nominal-brand). Prefer an explicit implementation for the same brand head over its derived counterpart. Ordinary conditional applicability, specificity and ambiguity rules continue to apply. [Separate selection of the head and operation](Modules.md#selecting-knowhow-implementations) still governs constrained and bare calls.

Brand substitution produces candidates for ordinary selection. It never copies or rewrites a relation declaration. For the [standard `CrossEq`](libraries/Ordering.md#relations-between-the-four-heads), a block for `CrossEq[B,String]` still serves that mixed pair. On `CrossEq[B,B]` reduction goes directly to `Eq[B]`, where the usual brand rules apply.
