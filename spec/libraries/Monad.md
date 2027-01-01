# Monad

The `monad` entry exports `Monad`, `Alternative`, `Ordinary`, `(>>=)` and `(<|>)`. The two operators are [knowhow operations](../Calls.md#knowhow-operation-identity-and-calls). The entry also exports ordinary families, including the Boolean factories `both` and `either`.

The operands of a composition select initialized receivers in the same actual owner O. Constructing a receiver requires allocation authority in O. A failed reservation leaves the result unpublished and skips field initialization. Rebinding or expiry of an operand’s lexical holder and movement of the shared backing preserve the receiver and call interpretation selected at construction. A re-export preserves operation identity and defining fixity. [Operator vocabulary](../Source.md#standard-operator-vocabulary)

## Operation families

| Operation | Behavior when the result is called |
| --- | --- |
| `g · f` | Call `f(x)`, then pass its normal result to `g`. Two compatible receiver-bound functions produce a member with a `func` call method. The action overload produces a member with a `proc` call method. Both inputs are unary. When one requires the procedural layout, the other may supply a compatible bound function. |
| `target $ x`, `target \ x` | Forward the actual saved at construction followed by the remaining arguments. [Argument binding](#binding-one-argument) |
| `mapper <$> source`, `source <&> mapper` | Invoke the zero-argument source, then pass its normal result to the bound mapping function. A source requiring an argument is inapplicable. If the mapper returns an action, deliver that action as the result. |
| `p >>= k` | Use `Monad[M]` to sequence two actions under M. Pass the successfully received result of p to k. [Handoff](#invocation-contracts-under-composition) |
| `p <\|> q` | Use `Alternative[M]` for two ready actions under M with a common result contract. In [pcl](#parser-choice-and-sequencing), retry q only on ordinary rejection of p. |
| `pure` | `pure[val A]` saves independent bits. `pure[ref A]` retains the target and returns a borrow with its permitted access on each invocation. |
| `join` | Invoke the selecting action, then invoke the selected same-owner action. A departure from the selecting action skips the second invocation. |

The ordinary Boolean actions take two ready Boolean operands. An explicit call to the factory selects short-circuit logic. The result type `bool` establishes no `Alternative` evidence.

| Boolean action | Behavior when invoked with no arguments |
| --- | --- |
| `both(p, q)` | Call p. On false return false, otherwise invoke q and return its result. |
| `either(p, q)` | Call p. On true return true, otherwise invoke q and return its result. |

Both Boolean operands are prepared once in written order. A departure from p bypasses q. Both stages contribute their checked departures and incoming requirements even if the first often decides the answer. Each invocation uses the current supplies for the saved selections. Rebinding an operand’s source leaves the [prepared rule](../../design/ActionReceiverConstraints.md#which-supervisor-gets-the-call) unchanged.

At construction, prepare written operands once in source order. Thus `g · f` prepares g before f, although a later invocation calls f first. Respect each stage’s declared input and result mode, checked departures and incoming symbols. Preserve checked ceilings and incoming requirements independently. A quote failure bypasses booking, filing and mapping downstream of that failure. A successful report uses the bindings active at invocation. [Composition](#function-and-procedure-layouts-of-composition) · [Typed action fields and bind](../Calls.md#callable-selection-and-storage)

<a id="proposed-capabilities-for-composition"></a>

## Capabilities for composition

The [cap](../Calls.md#capability-contracts-for-actions) establishes the public ceiling on incoming symbols. The selected implementation establishes how an operation composes its operands. The following declarations specify the two public heads. A call without a common established cap or a unique implementation fails at the operation, even if the result is unused. Preserve the written operator and report the defining head and the missing or conflicting evidence.

```cod
export knowhow Monad[cap M] {
    export proc (>>=)(
        action x:[-> A] with M throwing X in G,
        ∃[arg P, A -> P] action k:[P -> B] with M throwing Y in G)
        -> action[-> B] with M throwing X | Y in G
        ∀[view A, view B, X, Y, owner G]
}

export knowhow Alternative[cap M] {
    export proc (<|>)(action x:[-> A] with M throwing X in G,
                      action y:[-> A] with M throwing Y in G)
        -> action[-> A] with M throwing X | Y in G
        ∀[A, X, Y, owner G]
}
```

Each head binds one [cap parameter](../Calls.md#cap-declarations-and-parameters) M. In `Monad[TextParser]`, the input actions and the result of `(>>=)` are all under TextParser. The selected implementation supplies the operation. A and B belong to `(>>=)`. Each use can instantiate those binders independently. One `Monad[M]` must support every admitted application of its method. Selecting separate `Monad[M,A,B]` implementations for individual result pairs would give a different contract.

The operation identities are `Monad::(>>=)` and `Alternative::(<|>)`. Each has one family and one [fixity](../Source.md#standard-operator-vocabulary), left 500 and left 600 respectively. The defining module may be a child of `monad`. In that case the entry re-exports those same heads and operations. Neither a locally supplied fixity nor an unrelated head with a same-spelled operation can replace the defining family. Select the operation by its declaration, then resolve the demand on its head using the common cap.

The declaration `export cap Ordinary;` establishes an empty ceiling. The `monad` entry supplies `Monad[Ordinary]`. In ordinary sequencing, call the continuation exactly once after successful reception and skip it on a departure. The `pcl/Rules.cod` child supplies `Monad[Parsing]` and `Alternative[Parsing]` for the cap from `pcl/Parsing.cod`. A grammar can select these implementations and use the operators from `monad` together.

```cod
using "monad" { (>>=), (<|>), (<&>) }
using "pcl/Rules.cod" { Monad, Alternative }

# In the factory, with configured operands under Manifest in g
action frame = (frameLength >>= payload) <&> isEmpty
action rule = frame <|> readCopy
```

Here `Manifest extends Parsing`. A nonempty frame yields false and ends the choice. The [manifest factory](../../design/ParserCombinatorLibSupport.md#stateless-rules-as-operands) also requires the draft belonging to Manifest, even when a selected rule does not read it.

Check each participating action against its cap at presentation, even unused. Check the complete public ceiling at each invocation after accounting for local installations. A [generic helper](../../design/ActionReceiverConstraints.md#the-single-parameter-test) using only Monad evidence preserves M. Its caller can still use separately established Alternative evidence on the result. If B is an action, deliver that selection. `join` explicitly runs the answer. Importing a parser library leaves ordinary `pure` unchanged.

**Bare operands.** Apply the [owned callable rules](../Calls.md#owned-callables) to each operand. In `(frameLength >>= payload) <&> isEmpty`, the mapper can be an unqualified `functor` with a compatible function call operator. Preserve the source cap on the mapped action. A procedure with the same parameter and result types cannot stand in for the mapper. In `frame <|> readCopy`, the bare rule can be a cap-qualified `functor` under the same cap as frame. Prepare both operands, then invoke readCopy only if frame rejects ordinarily. [Manifest example](../../design/ParserCombinatorLibSupport.md#stateless-rules-as-operands)

### Inheriting a sequencing or choice operation

A cap's capability bounds the effect symbols its actions may require. An [inherited knowhow implementation](../Calls.md#inheriting-knowhow-implementations-through-caps) must serve the actual cap. For `TextParser extends Parsing, Tracing`, a selected `Alternative[Parsing]` inherited by TextParser takes two TextParser actions and returns another under TextParser. A second choice can rely on that identity. A bind must likewise preserve the sub-cap through stored actions and both applications of [twice](../../design/ActionReceiverConstraints.md#the-single-parameter-test). An implementation cannot silently narrow the ceiling by forgetting trace.

A second cap that includes all the same symbols through `using` needs its own evidence. Keep the normal rules for mandatory head prerequisites, operation visibility, owner authority, checked departures and discharge of each incoming requirement. An inherited implementation supplies no dynamic installation.

### Invocation contracts under composition

A composition fixes the receiver owner G at construction. Keep the [invocation owner declarations](../Calls.md#structural-parameters-for-an-invocation) open on the result. Each invocation establishes fresh actuals and checks both children under the corresponding substitution. Even a niladic action can expose two invocation owners. Match [explicit generic arguments](../Calls.md#explicit-arguments-of-an-action-invocation) in the resulting action’s public order and by its public labels. Check each child under its own binder correspondence. Require a caller that can supply each child's needs after local installations. Preserve the authority of each role separately. An allocating producer and a readonly consumer can use the same N. A readonly outer promise alone cannot justify the allocation.

**Bind.** In the `(())` invocation of the receiver produced by `x >>= k`, prepare A's [logical result destinations](../ResultsAndCleanup.md#structural-results-and-receiving-lists) in that invocation's lexical scope. Invoke x once. Only after successful reception pass the initialized result to k under [ordinary argument rules](../Calls.md#argument-binding-and-defaults). A view formal can borrow the intermediate record synchronously. A returned loan to a surviving target in N can outlive the record. Reject a loan escaping from its lexical slots. Forward k's compatible final result to the original caller's destination.

At construction, check [passability](../Calls.md#passability-at-an-action-parameter) for k's actual formal P. The implementation must accept each such P, retain the selected k under that contract and keep the witness private. It cannot impose a single input mode or let the caller supply P. At invocation the Ordinary receiver can express the handoff as follows.

```cod
view a:A := self.first()
return self.next(a)
```

For [`(read >>= score) >>= scale`](../../design/ActionReceiverConstraints.md#can-one-monad-handle-a-view-and-a-value-in-the-same-chain), the first result is `Hit[G]` and the first P is `view const Hit[G]`. Lend the [fresh slots](../ResultsAndCleanup.md#reception-under-a-view-binder) for the call. The second result and its continuation's input are both `UInt64`. Pass independent bits. Require no second knowhow or change of provider between these steps. An implementation supporting only the scalar step fails the requirement.

**Action intermediate.** A can denote [one complete action contract](../../design/ActionReceiverConstraints.md#can-one-intermediate-be-an-action-with-its-own-cap). For A equal to `action[-> UInt64] with Pricing in G`, the continuation has one action input. Receiving the selection neither invokes it nor installs its symbols. Check its retained receiver and invocation contract under the [action rules](../Calls.md#asserting-and-forwarding-a-cap). If the continuation calls it, account for Pricing's ceiling after local supplies and check the continuation's own cap. Do not infer equality of the inner and outer caps from the bind.

An ordinary `return k(item)` calls k while the wrapper is live. An [explicit tail transfer](../ResultsAndCleanup.md#explicit-tail-transfer) prepares the call once. Only a transfer that survives cleanup and restoration enters k after retirement. The original destination remains available without resuming its caller or allocating a second result. A prepared argument that still borrows the departing record prevents that transfer. [Two continuation inputs](../../design/ActionReceiverConstraints.md#what-can-a-continuation-keep)

Preserve the mode of each [prepared argument](../../design/ActionReceiverConstraints.md#one-offset-as-bits-and-as-a-loan). An independent scalar argument retains the bits read before cleanup. A loan of a tree retains its target, owner and permitted access through any backing move. Passing those two arguments can permit transfer where borrowing the intermediate view itself would fail. The two-argument example uses a different continuation. Keep the original view borrow valid whenever the stated contract still requires it.

**Choice.** Both operands of `(<|>)` have zero ordinary inputs. They can still declare invocation owners. Compare two `action[-> A ∀[W...]]` contracts with the same result dependencies and compatible requirements. Expose the common invocation contract and the union of their checked departures. Reject two unary actions even when their input contracts match. A separate adapter can prepare a ready computation. It must justify each use of a retained input, including after retry. Restoring a parser checkpoint cannot undo an ownership transfer.

**Readonly loan results.** When both ready readers lend a readonly T, establish their common result A by [collecting their published owner bounds](../Calls.md#collecting-producer-bounds) into S. Each operand must be able to deliver under `[const owner N within S] ref const T in N`. An exact owner contributes its singleton. A reader promising owner L and one promising R give the bound `(L,R)` in either order. When both promise L the result is known to belong to L. Keep the receiver in G, check both caps and retain `X | Y` for the checked departures in the declaration above.

This determines the common result of the existing operation. There is no additional call slot or overload preference. The [result binder](../ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader) opens on each success. A single successful loan cannot narrow the bound for later calls. Check any equality promised across multiple result components separately. [Choice over three readers](../../design/ParameterUnification.md#union-at-choice)

In pcl, use [ordinary result forwarding](../ResultsAndCleanup.md#lexical-record-results) through a library-owned [synchronous exit](../Calls.md#bottom-returning-here-symbols) for `@reject`. Keep the chosen result pending until required processing and cleanup succeed. A rejected branch publishes nothing. If both reject, propagate the combined rejection without fabricating an A. A checked exception propagates without retry. Never require storage of a lexical result in a regional receiver.

<a id="choice-and-sequencing-in-the-trial"></a>

#### Composing actions with view results

The unreleased [invocation result form](../Calls.md#view-results-of-action-invocations)
uses the [existing operation declarations](#capabilities-for-composition)
unchanged. It adds no binder, candidate or overload preference.

* For `read >>= k`, use the complete established result of `read` as
  A. Check the existing [directional requirement `A -> P`](../Calls.md#passability-at-an-action-parameter)
  against the actual formal P of `k` for every permitted delivery.
  A scalar loan can supply an ordinary bits formal by a read during
  argument preparation after successful producer cleanup. That use
  leaves the producer's loan contract intact. An independent value
  supplies no guarantee of an existing target.
* For `left <|> right`, require a common result A. For compatible
  required readonly loans collect both entire published owner bounds.
  Each successful invocation delivers one actual loan. A value and
  a loan of the same element type need explicit reconciliation before
  choice. The element type alone cannot establish A.

Retain the common cap, implementation evidence, receiver placement,
invocation owner relationships and checked departure union. Apply
the selected implementation's rejection and cleanup rules. A rejected
or cancelled intermediate cannot reach the continuation or be
published as the result of choice.

### Parser choice and sequencing

Judge each parser child by its own invocation. A child that returns normally without performing a parser operation contributes an empty success, including when it returns false or zero. A preceding child's outcome cannot decide whether this one succeeded or consumed input. The enclosing operation remains responsible for earlier consumption, eligible hints and any permitted restoration. [A pure reader after a miss](../../design/ActionReceiverConstraints.md#what-did-this-reader-do)

In `pcl`, `x >>= k` enters k exactly once when x delivers a successful parse, including false or zero. If x rejects or throws, skip k. Preserve consumption by either step, including when k succeeds empty or rejects empty after x consumed input. Apply eligible hints across the step. If the composed parser is an alternative, the surrounding choice restores its entry state on rejection. These obligations belong to the parser implementation of bind. A [helper using only Monad](../../design/ActionReceiverConstraints.md#can-a-choice-feed-both-binds) can use that operation twice without inspecting parser state.

The `(<|>)` operation requires `Alternative[M]`. For each A in the operation's declared domain, both ready operands and the resulting action have the same M and A. A is chosen afresh at each application. No additional result constraint is allowed. A caller with [`Parser[M]`](../Calls.md#head-prerequisites-and-implementation-environments) can use choice before and after mapping Boolean to integer. If the operands lack a common result contract or differ in cap, combining them requires an explicit conversion.

For `pcl`, use [backtracking at choice](Parser.md#backtracking-at-choice). Try the right parser from entry on ordinary left rejection. If both reject ordinarily, preserve the combined diagnostic and restore entry for the caller. A successful false or zero finishes the choice, as does an escaping exception. Preserve grouping and eligible hints. In `(x >>= k) <|> y`, consuming input in x still allows retry when k rejects. Calling [`cut()`](Parser.md#committing-to-a-production) in x commits this choice across the handoff to k. Choices opened inside k can still retry. [Choice and hint examples](../../design/ActionReceiverConstraints.md#which-choice-can-forward-a-result)

### Migration from v0.6.0

The [v0.6.0 library](https://github.com/e-wrks/cod-lang/blob/v0.6.0/spec/libraries/Monad.md#operation-families) used `<|>` for Boolean disjunction and ordinary factories for `>>=`. **There is no compatibility overload for either use.** Recheck each call, import, re-export and explicitly named receiver type.

* **Boolean predicates.** Select `either` and change `both(item, customer <|> supervisor)` to `both(item, either(customer, supervisor))`. The disjunction receiver type family is also named `either`. Replace old `(<|>)[X1, X2, F1, F2]` type references with `either[X1, X2, F1, F2]` under the same owner. A stored selection with the old identity needs an explicit schema migration. Never reinterpret it as parser choice.
* **Choice.** Keep `p <|> q` for actions with the same cap M and visible `Alternative[M]` evidence. Reject a missing implementation even if both results are Boolean. With the [same false receiver](../../design/ActionReceiverConstraints.md#what-the-second-operator-needs), parser choice ends on false while `either` enters its second operand.
* **Bind.** Keep `p >>= k` when both operands have the same established cap M and the selected environment supplies `Monad[M]`. Replace references to the old `(>>=)[…]` receiver family with the result’s public action contract. A bare receiver, an identical effect list or an ambient supply cannot establish M. Present the operands explicitly when needed. Keep independent uses of `from` outside this migration.

For example, the [count and body](https://github.com/e-wrks/cod-seed/blob/34726dbf8e810cca4fa4061b77fb146054331e06/workloads/level-2/callback-transfers/Mapping.cod#L24-L55) use their own input context and rejection destination. To retain ordinary sequencing, declare a cap extending Ordinary and include both symbols. Let the receiver methods infer their incoming requirements from their unchanged bodies. Preserve Counting through the receiving formal and the mapped result. The following fragments show the declarations and the construction inside `trial`.

```cod
using "monad" { Ordinary, Monad, (>>=) }
cap Counting extends Ordinary { using @ctx, using @reject }

proc invoke(action parser:[-> bool] with Counting in G, ref answer:bool in R)
    -> bool ∀[const owner G, const owner R] {
    effect @reject = () => { return false }
    answer <- parser()
    return true
}

# In trial, with the grammar owner and is_empty in scope
Counting::action count = make Count in grammar { limit <- maximum }
Counting::action body = make Body in grammar {}
action counted = count >>= body
action empty = counted <&> is_empty
```

The inherited implementation serves Counting. Both symbols are due when the action runs. The caller supplies `@ctx` and `invoke` supplies `@reject`. Omitting either from Counting rejects the corresponding receiver at presentation, even with both symbols installed. A cap that merely includes the same symbols inherits no operation. A grammar requiring pcl sequencing must select that implementation and use the corresponding parser context.

### Other combinators

The two heads above require only `(>>=)` and `(<|>)` respectively. In the separate [parser combinator comparison](../../design/ActionReceiverConstraints.md#can-a-choice-feed-both-binds), `*>` and `<*` sequence two parsers, enter the second only on success and return the right or left result respectively. Preserve consumption, hints, placement and cleanup. Use explicit grouping for mixed expressions. General applicative application, an `Applicative` hierarchy and a generic `empty` factory remain deferred.

For [explicit argument binding](#binding-one-argument), consider `size >>= take \ limit`. The residual accepts the future size. Preserve its invocation requirements and any established cap through the bind. Binding alone supplies no parser evidence. No automatic currying is required.

[The generic helper](../../design/ActionReceiverConstraints.md#the-single-parameter-test) · [Declarative grammar and acceptance](../../design/ActionReceiverConstraints.md#one-grammar-across-the-library-boundary)

## Binding one argument

The two ordinary `monad` families `($)` and `(\)` have distinct defining identities and [fixities](../Source.md#standard-operator-vocabulary). Given an initialized `action[I, R... -> A] throwing X from F in O`, either factory takes an actual for I and returns a receiver in the same O presenting `action[R... -> A] throwing X from F in O`. The remaining inputs can have different types, modes and owners. With an empty tail the result is a ready action. Supplying an already niladic target is an arity error. Ordinary invocation with all remaining arguments calls the original target once and preserves its result mode, nominal type, owner, access, checked departures and incoming symbols.

Prepare the target expression and then the argument expression once. A departure skips subsequent work. The factory reserves its receiver with actual allocation authority in O and publishes it only after its fields are initialized. Effects in a written operand call such as `report $ read_outcome()` occur during preparation. Binding alone invokes neither operand. The returned action reports the target’s checked departures X and uses the incoming bindings F active on each call. An earlier successful operand effect survives a refused reservation. In `f · g $ read_x()`, failure while preparing the composite skips `read_x()`.

| Leading formal | What the receiver retains for each invocation |
| --- | --- |
| Bits by value | The bits prepared at binding. A later change to the supplying variable leaves these bits intact. |
| `ref` or `ptr` | The selected target or permitted null under the declared access. The stored edge must satisfy the actual owner, lifetime and ordinary field rules. A target mutation is visible through the loan. |
| Typed action | A same-owner typed action field holding the selected receiver and call interpretation. The original target decides whether to invoke this argument. |
| Other modes | Require a legal field representation and a legal repeatable handoff under the declared formal contract. Reject a foreign-owner edge, escaping lexical holder or a capture that would consume the same owner twice. |

A move of O preserves the captured edges. No graph copy, implicit call or promotion of a lexical view supplies a missing field representation. If an actual must *produce* I later, use unary composition, ready-action mapping or sequencing. For example, `f $ g $ x` groups as `f $ (g $ x)`. With unary g the outer f receives an action. A formal expecting its scalar result rejects that argument. Report the expected formal and the received action signature. Write `f $ g(x)` for a result computed during construction or `(f · g) $ x` to defer both unary stages. A formal expecting the action can accept it and elect to skip it.

### An ordinary residual receiver

The by-value head and result below use the [formal parameter pack](../Calls.md#formal-parameter-packs) syntax. Both factories select the same ordinary member type. Its `rest` parameters belong to the later invocation.

```cod
data BoundValue[I, R..., A, X, F, owner O] {
    action target:[I, R... -> A] throwing X from F in O,
    saved:I,
}

export proc ($)(action target:[I, R... -> A] throwing X from F in O, x:I)
    -> action[R... -> A] throwing X from F in O ∀[I, R..., A, X, F, owner O] {
    return make BoundValue[I, R, A, X, F] in O {
        target = target
        saved <- x
    }
}

export proc (\)(action target:[I, R... -> A] throwing X from F in O, x:I)
    -> action[R... -> A] throwing X from F in O ∀[I, R..., A, X, F, owner O] {
    return ($)(target, x)
}

const proc BoundValue[I, R, A, X, F].(())(rest:R...) -> A throwing X from F {
    return self.target(self.saved, rest...)
}
```

For a selected target with inputs `UInt64, BookingOutcome, ref const AuditNote in desk`, binding order 17 leaves the two distinct formals `BookingOutcome, ref const AuditNote in desk`. Calling the residual with `outcome, note` forwards `17, outcome, note` once in those positions. A note under a different actual owner rejects. Binding an `action[-> ReportId] in desk` as the *first* formal instead needs a member with a typed action field for that formal and a field binding with `=`. Passing a ready report to a `ReportId` formal rejects even when its invocation has no effects.

For example, suppose `ignore` accepts a ready reporting action and returns zero without calling it. Both `ignore $ file` and `ignore \ file` retain the selected action. Invoking either residual returns zero with no filing or print. Conversely, with a unary g, `f · g \ x` rejects: grouping produces `f · (g \ x)` and its inner action is already niladic. For a binary g the same grouping leaves a unary inner action and accepts a compatible f.

## Migration from v0.3.0

In v0.3.0 `item <&> (customer <|> supervisor)` tests the item before checking approval. Write `both(item, either(customer, supervisor))` and select `both` and `either` from `monad`. Both operands are prepared when building the rule. A false item skips approval at invocation. The new `source <&> mapper` passes every normal result, including false, to a unary receiver-bound function. It prepares source before mapper and can construct the same mapped receiver as `mapper <$> source`. A checked departure from source skips mapper. `job <&> filing_batch <&> shelf_for_batch` therefore maps report 171080 to batch 171 and shelf 17. The Boolean disjunction keeps its short circuit.

Update explicit references to the old conjunction receiver type as well as operator calls. The Boolean receiver has a new nominal identity. A schema referring to the old receiver requires an explicit migration if such an image exists. Reinterpreting an old selection as the flipped mapping operation would change its behavior. [Released Boolean contracts](https://github.com/e-wrks/cod-lang/blob/v0.3.0/spec/libraries/Monad.md#operation-families)

## One mapped receiver family

The value-result mapping overload has the following shared receiver, factory and call method. The factory’s first parameter requires a receiver-bound function. The source field accepts a ready action with zero arguments. A source that takes an argument uses composition. An action returned by the mapper is the ordinary result B and requires a separate invocation.

```cod
export data (<$>)[A, B, X1, X2, F, owner O] {
    action source:[-> A] throwing X1 from F in O,
    action mapper:[A -> B] throwing X2 in O,
}

export proc (<$>)(mapper:func(A)->B throwing X2 in O,
                  action source:[-> A] throwing X1 from F in O)
    -> ref (<$>)[A, B, X1, X2, F] in O ∀[A, B, X1, X2, F, owner O] {
    return make (<$>)[A, B, X1, X2, F] in O {
        source = source
        mapper = mapper
    }
}

export proc (<&>)(action source:[-> A] throwing X1 from F in O,
                  mapper:func(A)->B throwing X2 in O)
    -> ref (<$>)[A, B, X1, X2, F] in O ∀[A, B, X1, X2, F, owner O] {
    return (<$>)(mapper, source)
}

const proc (<$>)[A, B, X1, X2, F].(())() -> B throwing X1 | X2 from F {
    return self.mapper(self.source())
}
```

**Migration from v0.2.0.** Replace a unary `mapper <$> report` with `mapper · report`. For an immediate result, write `mapper(report(outcome))`. A policy that returns an action must receive its quote before that action can be supplied to `<$>`. A plain `functor` can supply a mapper when the contract and owner are established. [Released unary form](https://github.com/e-wrks/cod-lang/blob/v0.2.0/spec/libraries/Monad.md#one-mapped-receiver-family) · [Owned callables](../Calls.md#owned-callables)

## Function and procedure layouts of composition

Both `g · f` and `make (·)(g, f) in O` select a concrete member of the same library family. Compare the **presented operand contracts** in their shared actual owner. Two compatible receiver-bound functions select the `func` member. A compatible unary pair with either operand presented through an `action` contract selects the `proc` member. A bound function can supply the other stage. When both parameter lists admit two bound functions, the overload requiring two function contracts is more specific than the overload accepting two general action contracts. Even with empty checked and incoming sets, a general action operand admits a procedure. The receiving view is checked after selection. [Member type inference in make by ctor](../Storage.md#member-type-inference-in-make-by-ctor)

The following declarations show the by-value case with empty checked and incoming sets. The narrower heads inherit the placement owner O. In the constructors, `inner` and `outer` denote initialization places in the reserved member. The two call methods have initialized receivers.

```cod
export data (·)[(func | proc) K, A, B, C, owner O] {}

data (·)[func, A, B, C] {
    inner:func(A)->B in O,
    outer:func(B)->C in O,
}
data (·)[proc, A, B, C] {
    action inner:[A -> B] in O,
    action outer:[B -> C] in O,
}

func (·)(g:func(B)->C in O, f:func(A)->B in O)
    -> ref (·)[func, A, B, C] in O ∀[A, B, C, owner O] {
    outer = g
    inner = f
}
proc (·)(action g:[B -> C] in O, action f:[A -> B] in O)
    -> ref (·)[proc, A, B, C] in O ∀[A, B, C, owner O] {
    outer = g
    inner = f
}

const func (·)[func, A, B, C].(())(x:A) -> C {
    return self.outer(self.inner(x))
}
const proc (·)[proc, A, B, C].(())(x:A) -> C {
    return self.outer(self.inner(x))
}
```

The ordinary infix factory accepts g first and f second. For the function overload above its result is `ref (·)[func, A, B, C] in O`, and it can construct that result with `make (·)[func, A, B, C](g, f) in O`. The procedural overload uses `proc` in the same member position in its result and its construction. Both overloads can write `make (·)(g, f) in O` once their formal operand contracts determine the member. The constructor initializes one reserved composite.

| Invocation contract | Function member | Procedural member |
| --- | --- | --- |
| Inner and outer selections | Two same-owner fields with the declared function signatures, access and respective checked ceilings. | Two typed same-owner action fields with the respective signatures, access, checked ceilings and incoming symbol requirements. |
| Successful call | Invoke f on the input, then pass its normal result to g. | The same order, using the bindings active at invocation. |
| Checked and incoming requirements | The call preserves the union of the stages’ checked ceilings. | The call preserves the union of checked ceilings and, independently, the union of incoming symbol sets. |

For either member, an inner departure skips the outer invocation. A backing move or expiry of the supplying lexical holder preserves the selected receivers. Construction effects follow the written operation. In `get_mapper() · get_report()`, both operand expressions complete before the ordinary factory attempts its reservation. In `make (·)(get_mapper(), get_report()) in desk`, a refused reservation skips both expressions. [Archive examples](../../design/SymbolicDynamicScope.md#function-composition)
