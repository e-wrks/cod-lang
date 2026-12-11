# Calls, effects and failures

## Callable selection and storage

Resolve a call in the selected module’s interpretation of the callable family. Check the actual operands against the applicable methods, including their types, modes, owners and access. An unresolved or ambiguous selection is an error. A symbolic operator can name an ordinary library family and follows the same selection rules. [Operator families](Source.md#symbolic-tokens-and-operations)

| Form | What the caller retains |
| --- | --- |
| Function value, `func …` | A selection of callable code. Its holder is lexical. |
| Functor value, `func … in O` | A selected receiver in O and a compatible function call operator. Its holder is lexical. |
| Lexical `action[…]` view | A loan of a selected receiver with a declared invocation signature, checked ceiling and incoming requirements. |
| Backed data field, e.g. `inner:func(A)->B in O` | A same-owner edge to the initialized receiver with its selected function call operator and checked access. Reading it forms a lexical functor view. |
| Typed `action` field | A same-owner receiver edge with the interpretation required to call it. Reading it forms a fresh lexical view. |
| `here` callback | Synchronous access to the specific defining activation, including the live lexical bindings its body uses. |

An ordinary function-value or functor-value holder cannot be embedded in a region, even inside a generic aggregate. Binding a compatible functor into a typed action field preserves the original receiver selection when the lexical holder is later rebound or expires. For a data field declared `inner:func(A)->B in O`, check every initialization and permitted rebind against the function signature, access and actual owner O. A procedure or a general action view that only promises an action fails this check, even with empty checked and incoming sets. Through a typed action field either callable kind can be invoked in an appropriate procedural context. A `here` callback may run or be forwarded only while its defining activation and its borrowed owners are live. [Callable storage](Storage.md#stored-fields) · [Direct lexical access](#direct-lexical-access)

Writing `own func` or `own proc` on any method opts its named ownerless family into forwarding-receiver construction in the selected family view. A bare name can supply the receiver where the required call contract, actual placement and authority are established. Select the compatible method by ordinary overload rules. A renamed import preserves the selection. An independently established actual owner from a sibling operand can constrain a nested factory. Prepare each forwarding receiver at its written operand, even when a later operand establishes the static constraint. A failed reservation skips subsequent operands. A unique placement and caller-supplied allocation authority are required. A lexical variable containing a runtime-selected ownerless function cannot supply this shorthand.

A persisted forwarding receiver identifies its selection by a stable tag derived from the defining package’s Git repository URL and stable branch, the fully qualified defining name and the semantic kind. The kind distinguishes relevant method interpretations, concrete arguments and call contracts. Reordering declarations or renaming an import preserves identity. A reader must also have compatible layout and behavior for the selected contract. The booter design uses direct stable tags with conflict and compatibility checks. The production toolchain owns the full per-image type table. [Stable tag contract](Regions.md#stable-receiver-identity)

## Formal parameter packs

In a generic parameter declaration, write `R...` to bind an ordered, finite pack of formal parameter contracts. For example, `data BoundValue[I, R..., A, X, F, owner O]` declares the pack in the second slot. A factory can declare it in `where {I, R..., A, X, F, owner O}`. The pack occupies one generic slot even when empty, so the following parameters keep their positions. In a member application such as `BoundValue[I, R, A, X, F]`, bare `R` passes the whole pack in that slot.

In an action signature, a final `R...` expands the bound pack into the input list. Match `[I, R... -> A]` against an independently selected action signature by taking its first input as I and binding R to its exact remaining inputs, possibly none. A niladic selection fails this pattern. An already bound pack must agree component by component. The closed signature retains each component’s mode, type, access, owner relationships and callable contract. The pack supplies no actual owner or allocation authority.

In a call method, the final formal `rest:R...` introduces one ordinary formal per component of the bound R. In the body, `rest...` in argument position forwards those formals in order under their original contracts. An empty expansion contributes zero arguments. For example, a bits formal followed by a readonly reference delivers the bits and a loan of the same target. A callback or owner that is only passed through must still satisfy its ordinary call and lifetime obligations. A stored action signature carries its declared formal contracts. This expansion adds no argument defaults and performs no element conversions of its own.

The binder determines the reading of `rest:R...`. A `formals` parameter describes a fixed, potentially heterogeneous signature for this specialization. An element type in `items:T...` declares the existing homogeneous variadic parameter, with its ordinary runtime array expansion and overload rules. A pack of formal contracts has no runtime collection value. See the [residual receiver and forwarding call](libraries/Monad.md#an-ordinary-residual-receiver).

## Incoming bindings and checked departures

A symbol has a canonical identity. A scoped installation supplies its active value, procedure handler or synchronous here body for its dynamic extent. Preparing an installation sees the previous bindings. On leaving the scope, restore them. In the pre-2.0 checking model, subtract definitely supplied symbols at each use, then union the outstanding requirements across the visible family in its selected interpretation. A caller carries the remainder. An entry with an unsupplied requirement is invalid. For example, installing `@report_base` around a report call discharges that use, while an independent call outside the scope still needs a supplier. [Family-wide effect requirements](#symbol-declarations-and-installations)

Checked exception ceilings and incoming symbol requirements are independent. A checked departure needs a covering handler or declaration. An unchecked `Error` can still be caught. On a departure, skip the unexecuted normal continuation and perform the applicable cleanup. An owning exception handoff retains its live region until responsibility is transferred or released. The trusted seed can translate valid inputs without performing all soundness checks. The booter and production compiler must enforce the checks for the forms they accept. [Exception obligations](#exception-construction-and-propagation) · [Exception owners](ResultsAndCleanup.md#exception-ownership)

## Procedure call forms

| Written call | Selection and dynamic bindings |
| --- | --- |
| `p(...)` | Call the lexical binding. A named procedure sees the caller’s current dynamic bindings. |
| `@p(...)`, procedure symbol | Call the lexical procedure family for that symbol under current bindings. |
| `@f(...)`, function-valued symbol | Read and invoke the installed function under its declared contract. |
| `perform @p(...)` | Select the active procedure handler, temporarily install its saved bindings, and restore the caller’s bindings on exit. |
| `behave @p(...)`, procedure symbol | Select the active procedure handler and use current dynamic values. |
| `behave @s(...)`, bottom-returning here symbol | Invoke the active synchronous body under current dynamic bindings. [Here symbols](#bottom-returning-here-symbols) |

A function cannot read a dynamic binding or invoke a procedure. A synchronous `here` callback can use the actual live slots of its defining activation. Forwarding it preserves that activation and its access permissions.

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

Synchronous direct access designates the live lexical slots of the particular supplying activation. A retained ordinary function or functor obeys its own storage and capture contract. A nested callback or deferred use must prove the target owner live at each access, including after a rebind or backing move. An optional callback invocation supplies no definite initialization, and repeated invocation cannot consume the same owning binding twice.

| Source form | Lexical access and control obligations |
| --- | --- |
| Block literal | Standalone `{{ ... }}` invokes immediately. At a here parameter, `{{ ... }}` has its own return and cleanup. A trailing `{ ... }` has supplier-directed return and exception propagation, `continue` for invocation feedback and `break` for the originating call. |
| Here-parameter call, including a `for` body | The supplied body uses its particular defining activation. A receiver may invoke it repeatedly or forward it synchronously to a compatible here formal. The `for` header receives each handoff under its declared modes. In the equivalent single-brace here call, `continue` sends feedback, `break` ends the original call and `return` targets the lexical supplier. [Generator elaboration](Iteration.md#generator-and-loop-body) |
| `effect @s = (args) => { … }`, here symbol | The supplied body retains the live lexical activation and its return and failure destinations through synchronous dynamic invocation. [Here symbols](#bottom-returning-here-symbols) |
| `effect @sym(...) { ... }` body | A reached installation may invoke a method that needs lexical slots only while its particular defining activation is available. Module-world family registration alone supplies no live frame. Scoped replay and restoration must prove those slots live. |
| Module top level | Each incorporated module, including the selected `__main__`, executes its top-level code with direct access to its own initialized lexical slots. Its prefix and `postpon` fragments share that module activation. A callable declared there keeps its own access rules. [Module scope and example](Modules.md#entry-and-lifetime) |
| Functor used as a here callable | A data receiver with a compatible `()` overload can supply a synchronous here argument. Invocation uses the receiver under its actual owner and access permissions. The bounded callable may be forwarded to another compatible here formal while the receiver remains live. The receiver itself keeps its ordinary data type and storage eligibility. |

## Symbol declarations and installations

A symbolic name identifies a declaration across aliases and re-exports. Caller, handler and the active TLS binding share that canonical identity. A scope restores the previous installation on every exit. Operations in a procedure context distinguish the lexical family, its active handler, an installed function and an installed here body.

| Resolved type | Explicit declaration | Equivalent shorthand |
| --- | --- | --- |
| Builtin `u64` | `val symbol @level:u64;` | `symbol @level:u64;` |
| `Approval`, a local name for the bits enum `Verdict` | `val symbol @verdict:Approval;` | `symbol @verdict:Approval;` |

For the invocation behavior of `@p`, `perform` and `behave`, see the [procedure call forms](#procedure-call-forms). An explicit local method installation and a shared-header installation both last until scope exit. The latter installs the methods under the header as one family.

For a procedure family, a local body installs a compatible local method. `effect proc @p` installs the selected family with its required captured bindings. The pre-2.0 requirement is the union over the whole visible family after definite local supplies. A dynamically reached handler must be available and compatible at the use. For a variable, the declared mode determines whether installation saves a payload, a resource or a reference. Bare assignment cannot install a symbolic binding. The object-content transfer overload remains a design proposal.

| Source form | Operation and scope behavior |
| --- | --- |
| `effect @bits <- rhs` | Transfer bits into TLS, save the preceding payload, restore it on scope exit. |
| `effect @resource <- rhs` | Acquire an eligible whole-region owner for this scope, preserve any hidden owner and restore lookup on exit. Releasing the new acquisition does not revive its consumed ordinary source. |
| `effect @object = rhs` | Temporarily rebind the reference; restore the previous reference on exit. Mutations of either referent are not rolled back. |

### Bottom-returning here symbols

A procedure can install a synchronous exit for use by its callees. The symbol's identity selects the exit dynamically. The supplied body determines where control goes when invoked.

| Source form | Contract |
| --- | --- |
| `here symbol @s(x:T) -> ⊥` or `symbol @s:here (x:T) -> ⊥` | Declare the same synchronous callback contract at a definition site. Either spelling admits an empty parameter list. Preserve the written labels, order, types, modes, access and owner relationships. The type-oriented form also admits the positional signature `symbol @s:here (T1, T2) -> ⊥`. An attached `export` publishes the identity for selection with `symbol from`. |
| `effect @s = (x, y) => { … }` | Check the inline literal against the declared formals. On reaching the installation, make the body available until scope exit. Installation yields void. The body runs only on invocation. |
| `behave @s(a, b)` | In a procedural context, invoke the effective installation once with the ordinary argument preparation and current dynamic bindings. An argument departure skips the body. Every reachable use requires an active installation, including through a helper. The call has no normal successor. |

**Return destinations.** In a single-brace literal, `return e` belongs to the particular enclosing callable activation that supplied it. Check the operand and its lifetime against that callable's result, and enforce its successful-exit obligations, including promised initialization. A bare return can complete a void supplier. In a double-braced literal the return belongs to the callback itself. Check every installation against `⊥` after its applicable cleanup. Reachable fallthrough, local return or feedback delivering normally to the invoker rejects. An independently permitted throw, a bottom call or divergence can satisfy bottom. The symbol type by itself does not specify a particular return destination. A callback-level `break` in an installed literal has no originating receiving call and rejects. Loops inside the literal retain their own control targets.

**Unwind.** A successful outward return passes ordinary catches, abandons the pending helper calls and runs their entered cleanup. An intermediate frame's `finally` or deferred action can complete locally while the supplier's return remains pending. Delivery waits for the required drains. A failure during argument preparation belongs to the invocation site. A failure escaping a single-brace body follows the supplier's live lexical failure boundary. Check its obligations at the supplying installation. Double braces retain ordinary callback failure checking. An escaping cleanup failure follows the existing replacement and aggregation rules. [Protected exits](Iteration.md#effects-failures-and-cleanup) · [Return state and cleanup](ResultsAndCleanup.md#deferred-failures-and-return-state)

**Availability.** Shadowing saves the previous binding and every scope exit restores it. Two active executions of the same source installation designate distinct activations. The checker must establish the live lexical slots, owners, return and failure destinations, and required incoming effects at each possible invocation. A scoped replay of an ordinary procedure may restore a saved binding only while its original installation and dependencies remain valid on the current synchronous call chain. The usual checks for re-entry, completed initialization, mutation and release apply. [Direct lexical access](#direct-lexical-access)

The declared kind admits invocation through `behave`. Bare `@s(...)`, `perform @s(...)`, reading a handler value and installing a procedure family by name are invalid for this kind. A module selection supplies the identity only. Passing the binding to another Actor, retaining it after scope exit or installing it as a startup default cannot supply a live return destination. A new Actor can send a request to the loop for dispatch in its own activation. This form specifies inline installations of bottom-result bodies. [Actor entry](Concurrency.md#launch-and-completion)

## Member selection and receiver access

Resolve the operation in the call’s selected module interpretation. The written form determines the candidate families and their priority. Within the winning family, the actual receiver and other operands determine the unique most-specific applicable method.

| Written operation | What identifies the field or family |
| --- | --- |
| `x.id` | A stored field is selected through the receiver’s declared view. A computed accessor invokes the visible accessor for that member. Stored fields and computed accessors of the same spelling conflict when brought together. |
| `x.quote(args)` | Select among applicable OO methods first. Within OO try fixed methods, then variadic methods; within each group prefer the concrete receiver over abstract defaults. Then apply the [named dotted call](#named-dotted-calls) rules for free families. An explicit `super.quote(args)` starts at the lexical storage parent. |
| `x(args)` for a data receiver | The selected type carries its own `(())` family. A forwarding `here` call retains the receiver and the supplying view. |
| `x[i]`, `x[i] <- v`, `x[i] = target` | Indexed read, indexed value transfer and indexed reference binding each have their own receiver family. For ordinary indexing, try fixed methods across all eligible OO and free families before considering variadic methods. See the [per-operation priority](libraries/Collections.md#bounds-and-indexed-destinations) for abstract defaults and free operators. |
| `make T(args)` | The selected constructor initializes a destination under its owner. Constructor `super(args)` initializes the embedded direct parent. |

| Declaration head | Use | Implicit callee-local binding |
| --- | --- | --- |
| `func const T.@label()` | `x.label` | `const ref self:const T in O` |
| `func T.@label()` | `x.label` | `const ref self:T in O` |
| `func const T.inspect(n:u64)` | `x.inspect(n)` | `const ref self:const T in O` |
| `func T.update(n:u64)` | `x.update(n)` | `const ref self:T in O` |
| `func const T.(())(n:u64)` | `x(n)` | `const ref self:const T in O` |
| `proc T.(())(n:u64)` | `x(n)` | `const ref self:T in O` |

The short receiver head leaves the actual owner unnamed. Write `(const T in O)` or `(T in O)` and declare O in the ordinary `where` clause when the body or signature names that owner. Prepare the receiver once before the explicit arguments. A later rebind of the supplying slot preserves the selected target. The callee’s `self` slot is fixed. Its target can be writable or readonly independently. The production compiler warns by default when a named dotted call can reach a free family. An option can lower the diagnostic to information.

### Named dotted calls

Resolve `n.score(args)` in the selected module interpretation. Evaluate the receiver once. Use the following order.

1. Try the named OO member families visible on the receiver and applicable abstract defaults in the member priority order above.
2. If no OO method applies, try the free family at the written spelling in the caller’s local declarations or explicit selections. Pass the prepared receiver as the first actual, followed by the written arguments.
3. If that family is absent or has no applicable overload for those arguments, try the public free family at that spelling in the nominal receiver type’s defining module, under the receiver’s selected interpretation. A public alias there can select a re-export. A private helper cannot supply this tier. Re-exporting or renaming the receiver type preserves its defining module. Other modules that happen to export the type, define an argument type or appear in the dependency graph do not supply candidates.

The first tier with applicable methods must yield a unique winner. An ambiguity, conflicting interpretation or failed check on a selected method (including access, ownership or effects) is a diagnostic. Only absence or lack of an applicable overload proceeds to the next tier. Discovering a family through the receiver creates neither a local alias nor extension permission. For `score(n, args)`, resolve the bare callee in the caller’s scope. If its family has no applicable overload, diagnose that call. [Module visibility](Modules.md#visibility-and-family-identity)

Suppose the model publishes `Node` and a free `score(Node)`, and `Node` has no applicable OO member named `score`.

| Client selection | `n.score()` | `score(n)` |
| --- | --- | --- |
| Only `Node` | Calls the model’s public family. | Unknown callee. |
| Also an unrelated `score(Int64)` | Calls the model’s public family. | No applicable overload in the selected family. |
| Also a client-selected family with an applicable `score(Node)` | Calls the client-selected family. | Calls the client-selected family. |

If a selected receiver view supplies an applicable OO member, it wins the dotted call in each row. An explicitly selected alias such as `rank` is usable as `rank(n)` or `n.rank()` under its own spelling.

## Symbolic storage categories

| Binding category | Storage and writes |
| --- | --- |
| Bits value symbol, `val symbol @x:T` or `symbol @x:T` when resolved `T` is bits | `effect @x <- rhs` evaluates the RHS and transfers its bits into an independent TLS payload. Later writes to the source leave the installed value intact. |
| Function-valued symbol, `func symbol @f()->T` or `symbol @f:func()->T` | `effect @f <- chosen` prepares the ordinary function value and installs that selection for the scope. `@f()` calls the selected function. |
| Functor-valued symbol, with `in O` on the callable | Install a functor value with a receiver in the actual owner. A read preserves the selected receiver and its owner. |
| Existing non-bits object-reference symbol | It references an object inside a region supplied by a region symbol. `effect @x = rhs` may select another such region, subject to the declared type and actual region lifetime. No object is copied into TLS. |
| Explicit `ref/ptr symbol @x:T in @arena` | A borrowed target in the region selected through @arena at installation; T may be scalar/bits or an admissible object type. `effect @x = rhs` installs the reference and actual-owner association. |
| Explicit `ref/ptr symbol @x:T in S where {owner S}` | A borrowed target whose one actual owner is established from the RHS; lexical and ordinary regional owners are admitted without installing a region symbol. |
| Region symbol | It provides the whole-region resource under the existing ownership contract. Shadowing preserves hidden owners; extraction remains forbidden. |
| `symbol @s :own handle S` | `effect @s <- make own handle S(...)` installs one scoped owner. A handle argument borrows the active instance. Shadowing preserves the hidden instance, and leaving the installing scope restores the preceding binding. The [native effect contract](NativeInterop.md#native-handles) specifies cleanup and call-path acceptance. |
| Bottom-returning here symbol | An inline installation supplies a live synchronous body. The binding is scoped and can be invoked with `behave`. [Here symbols](#bottom-returning-here-symbols) |
| Symbolic procedure | A scoped installation supplies a handler. `perform` replays its required symbolic bindings and `behave` uses current bindings. Each selected owner must remain live through use and restoration. |

Every `effect` expression yields void. Selection or definition of a symbolic procedure supplies its identity or methods. An installation supplies its active handler. Assignment of a symbolic procedure with `effect @p = source` rejects. Scoped restoration restores the hidden binding and preserves ordinary updates made to its referents.

## Argument binding and defaults

A positional argument fills the next declaration slot. An in-position `value -> name` does the same. After the first out-of-order label, every remaining argument must name its parameter. Reject unknown or duplicate names and missing required slots. Explicit null fills its slot. Omission or a written `-> name` requests its declared default. An implicit empty variadic pack uses no declared default.

Select using the declared signatures, supplied operands, constraints and default metadata. Ordinary specificity precedes the fewest used defaults. A remaining tie is ambiguous. Reject a family in which distinct fixed methods offer an identical positional signature, including one introduced by omitting trailing defaults, after applying any permitted explicit override. Inspect the expressions of used defaults only after selecting a unique method.

| Default form | Environment and scope |
| --- | --- |
| `{ expression }` | Use the callee's definition environment. It is not an extra full lexical scope merely because it is grouped. |
| `{{ return expression; }}` | Immediately invoke an ordinary niladic callable in the caller context. Its explicit return supplies the default value. An ordinary free local name resolves in that caller context, with direct access to the caller’s live slots. |

Prepare explicit value arguments once in written order, then evaluate requested or omitted caller-context defaults in parameter order. At callee entry initialize the parameters in declaration order, evaluating any definition-context defaults there. A failure skips the remaining work in its phase and propagates with the applicable ownership and cleanup obligations. The symbolic names in a caller-context default retain their defining identities and read their current bindings at use. An explicitly supplied argument skips its default and its effects.
