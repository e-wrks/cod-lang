# Results, deferred work and scope exit

## Establishing a callable result

An explicit result or an independently established compatible declaration supplies the result contract, including mode, type, access and owner. The unreleased `-> view E` form names the result type and leaves the definite delivery contract to the [selected implementation](#bodyless-view-result-requirements) or [specialized body](#forwarding-a-view-result). All applicable promises must agree. Otherwise infer from independent normal completions. Recursive uses of the undetermined result supply no independent evidence. Check remaining paths against the established result, including recursive paths and expected enum members. Call-site reception and a candidate overload’s desired result cannot select the method.

A value-producing join uses the unique least common admissible result under the applicable type, access and owner relations. Widen independent numeric values only by whole-type lossless compatibility. A borrow must retain a live compatible target and owner. A path with bottom result `⊥` has no normal successor. Falling through supplies no required value. Diagnose a statically established missing result. A missing required return at runtime raises `MissingReturnError`. Normal completion of a procedure without an explicit value return is void. A function’s eligible value tail supplies its return unless an independent contract requires [void completion](#normal-tails-in-a-void-context). A double-braced full scope `{{ ... }}` establishes and invokes its own niladic callable, including inside a procedure. Its own returns and tails complete that invocation. [Enum result positions](Source.md#expected-enum-members)

**Action results.** A declared result supplies the public invocation names and order and constrains every delivery. For inference, first establish a common invocation and capability contract. Require a written result if any corresponding role differs in [public name or position](Calls.md#public-binder-names-on-an-action-result). Diagnose the conflict at the producer independently of any later call.

## Bodyless view result requirements

**Adopted for the working specification, unreleased.** Write
`-> view E` on a bodyless declaration to require a result of type
`E` with the delivery mode fixed by the selected implementation.
Here `E` names a type, including an ordinary type parameter. The
requirement introduces no binder. The same form is available on
[generic functions and procedures with bodies](#forwarding-a-view-result),
[synchronous `here` formals](Calls.md#view-results-of-here-producers)
and [action invocation signatures](Calls.md#view-results-of-action-invocations).

After substitution, each concrete implementation must independently
establish one definite result contract. It must deliver either

* an independent value of `E` where ordinary value delivery is valid, or
* a required readonly reference to `E` with a valid owner and lifetime.

A nullable pointer cannot satisfy the required loan. Preserve the
actual target, owner, access and lifetime of the selected loan.
Satisfying this requirement performs no implicit payload copy,
materialization of an address for a value, or extension of a lifetime.
A body cannot choose between value and loan on different executions
of the same implementation.

Apply ordinary [member selection and dispatch](Calls.md#member-selection-and-receiver-access).
The desired result and the receiving syntax cannot choose a method or
a mode. Check the selected implementation against every applicable
requirement. Different implementations can deliver the same `E` in
different modes. Preserve each admitted contract through specialization
or dispatch. Check each subsequent use against the contracts that can
reach it. A use that needs an existing target requires that guarantee
on every path reaching the use.

Use [fresh reception](#reception-under-a-view-binder) to receive the
selected result once. The existing [`∀[view A]`](Source.md#view-and-argument-contract-binders)
binds a complete result contract. In `-> view E` the type is already
given and the implementation supplies its definite delivery contract.
See the [indexed read in pcl](libraries/Parser.md#receiving-a-read).

## Forwarding a view result

**Adopted for the working specification, unreleased.** In addition to
bodyless declarations, admit `-> view E` on generic `func` and `proc`
definitions. Reject the form on other declarations with bodies.
Ordinary result inference outside this form is unchanged.

For each specialization, `E` states the result type. Infer one definite
delivery contract and any owner relationship from independent normal result
evidence in the specialized body. The alternatives are the same as for
[a bodyless requirement](#bodyless-view-result-requirements). Neither
`E` alone nor a caller's reception can determine the mode.

* A forwarded independent value remains independent.
* A forwarded required readonly reference keeps the selected target,
  actual owner, access and lifetime. This includes a reference to a
  scalar. Its availability for a later bits read does not permit the
  callable to copy it while forwarding.

The successful result contract is independent of callable kind.
Apply the [ordinary result rules](#establishing-a-callable-result).
A function can use an eligible value tail. A procedure must explicitly
return its result on every successful path. Its [final statement](#normal-tails-in-a-void-context)
cannot stand in for that return. A recursive call with an
undetermined result gives no independent evidence. Check every normal
completion against the established contract. Reject insufficient
evidence or incompatible results. In particular, a join cannot silently
read a loan into bits, invent a target for a value or prolong a loan.

Keep the usual [call permissions](Calls.md#procedure-call-forms)
and rules for [incoming bindings and checked departures](Calls.md#incoming-bindings-and-checked-departures).
An invocation of a [bottom-returning symbol](Calls.md#bottom-returning-here-symbols)
such as `behave Parsing::@reject()` supplies no normal result evidence.
Exceptions retain their ordinary propagation and cleanup. Neither
rejection nor exceptional departure delivers an element.

Evaluate a forwarded producer once. Preserve the selected result
through [cleanup and delivery](#structural-results-and-receiving-lists).
All required owners must survive the loan's uses. A cancelled result
publishes no fresh binding. See [one indexed read through a helper](libraries/Parser.md#forwarding-an-indexed-read).

### Returning a freshly received element

In a generic function or procedure with result `-> view E`, a fresh binding
`view element := producer()` retains the producer's established
delivery contract. A subsequent `return element` forwards that
received value or loan. Use the same rule for a fresh binding
from an indexed read. The named result supplies the same independent
evidence as direct forwarding.

Evaluate the producer once at reception. Perform intervening work in
the written order. Returning the name does not repeat the operation
or look up the source again.

* Independent bits remain values. They require no surviving source target.
* A required readonly loan still selects its original target in its
  actual owner, including when `E` is a scalar. Preserve its access and
  lifetime. Do not read its payload to prepare the return.

The local binding can end while the selected target survives. Apply
the ordinary lifetime and cleanup checks through all intervening work
and delivery. Reject escape from an expiring owner or use of a loan
invalidated by the intervening operation. Returning the name gives
no right to borrow the local slot itself or implicitly duplicate a
[named lexical record](#lexical-record-results).

See [taking one element](libraries/Parser.md#taking-one-element).

### Joining results of here producers

**Unreleased.** Each specialization of an enclosing `-> view E`
callable must still have one definite delivery mode. It may forward
the results of two [`here` producers](Calls.md#view-results-of-here-producers)
directly when their contracts join under the following rules.

* Compatible independent values remain independent.
* For compatible required readonly loans, [collect the union](Calls.md#collecting-producer-bounds)
  of their entire published owner bounds. Two exact X results
  preserve X. Exact X and exact Y give the equivalent of
  `[const owner N within (X,Y)] ref const E in N`. A producer
  promising X or Y still contributes both when paired with one
  promising only X, even if the first currently delivers X.
* A value and a loan cannot join directly. Require explicit
  reconciliation to one admissible contract before returning.
  A borrowed scalar stays a loan unless the author explicitly
  reads its bits. A join cannot insert a copy, invent an address
  or select the delivery mode at runtime.

Each successful loan delivery retains one actual owner and its
selected target. Apply the usual [membership and lifetime checks](#declaring-the-result)
to every path. The union confers no allocation authority, extends
no lifetime and proves no equality between separate receipts.
It gives no preference to either producer. A cancelled result
publishes neither an owner nor a target.

## Normal tails in a void context

In a void context, a path that completes normally supplies no payload. Evaluate the reached work once and discard its unused result. Preserve the producer’s effects, failures, initialization requirements and cleanup. Discard supplies no conversion, overload preference or missing type argument.

| Source | Where discard applies |
| --- | --- |
| Ordinary `proc` | The final item executes as a statement. A non-void procedure still owes an explicit value return. |
| `func` with an independently established `void` result | Its normal tail, including when a separate declaration gives the result. |
| Inline or trailing body supplied to `here … -> void` | Each invocation’s normal tail, for both `{ ... }` and `{{ ... }}`. Use the [selected parameter](Calls.md#direct-lexical-access). |
| Loop with no result receiver | The normal exits of the body and any applicable empty alternative. Preserve [explicit feedback](Iteration.md#completion-and-feedback). |
| [Deferred work](#deferred-registration-and-execution) | `defer` supplies a void context for the deferred call or the normal tails of the delayed body and its attached handlers. A delayed full scope has its own void result. |
| `E:void` | The immediate operand E under the [postfix grouping rules](Source.md#standard-operator-vocabulary). On success the expression has type `void`. |

**Normal paths.** Pass this requirement to the last item of a group and to each normal result path of a terminal `if`, `case` or `try`, including its handlers. A missing payload is allowed. Check each path independently without joining discarded payloads. Evaluate each reached alternative according to its control construct. Keep ordinary control and cleanup rules for guards, fallthrough and `finally`. Check conditions, arguments, initializers, assignment operands and other consumed results under their own contracts. For example, a discarded choice between `true` and `7:UInt64` needs no common type. Passing that choice as one argument still requires a compatible result.

**Scope.** `{ ... }:void` keeps the enclosing control destinations. When discard reaches an immediate `{{ ... }}` on a normal result path, it establishes that invocation’s void result before checking its body. Thus `{{ ... }}:void` completes locally with no payload. A call to an already defined operation still produces its contracted result before the caller discards it. In particular, `visit() {{ ... }}:void` discards the result of `visit`. Its formal determines the callback result. Without an independently established void context, ordinary result inference and required value joins apply. An enclosing statement that ignores a call cannot make an inferred function void.

**Lifetime and disposal.** Check access, readiness and owner lifetime through every actual use. A discarded borrow requires no delivery beyond the block and discard adds no target read. Keep any read the operand itself requests. Complete the ordinary disposal of a fresh unused owning result exactly once at the discard site, before draining the enclosing invocation’s deferred entries. Preserve the order of nested cleanup and the ordinary failure rules for evaluation, partial construction and disposal. Discard cannot extend a loan or discharge obligations retained elsewhere.

**Explicit departures.** Check `return E` against its actual destination without passing implicit discard to E. For a void destination, a normally completing E must itself have type `void`. If `sample()` returns a value, reject `return sample()` and accept `return sample():void`. Successful evaluation of a void operand has the completion of a bare return. An outward return or throw supplies no normal tail. Preserve the respective targets and operand rules of `break`, `continue` and [explicit tail transfer](#explicit-tail-transfer).

## Explicit tail transfer

Write `effect return k(args)` to give a call the current invocation’s return destination after cleanup. The two keywords introduce a statement. Its operand must be a call, including a method call or the invocation of a synchronous `here` parameter. `effect return k` with a bare callable and `effect return k(x) + 1` are invalid. An ordinary `return k(x)` evaluates the call before the returning invocation’s cleanup.

A [call clause](Calls.md#declaration-and-call-clauses) is part of the invocation. Check the actual owner needed at entry, including any [forwarded placement](Calls.md#forwarded-lexical-placement). For example, `effect return assemble()` can forward a surviving outer owner. Reject `effect return assemble() where [here -> there]` when that owner retires before entry.

**Destination.** Use the same lexical destination and restrictions as an explicit return. The departing invocation owns a full scope. A grouping block adds no such boundary. A single-brace callback targets its lexical supplier and unwinds the intervening invocations under the [ordinary transfer rules](Iteration.md#effects-failures-and-cleanup). A double-braced full scope targets its own invocation. There is no local continuation after the transfer.

| Phase | Required behavior |
| --- | --- |
| Prepare | Select and prepare the callable, receiver, explicit arguments and caller-context defaults once in [ordinary call order](Calls.md#argument-binding-and-defaults). A departure skips the remaining preparation and installs no transfer. The current handlers and cleanup obligations still apply. |
| Leave | Retain the prepared call as the pending completion. Run the applicable finally clauses, deferred work, releases and restoration of dynamic bindings as for return. Settle replacements and failures before entry. |
| Enter | If that transfer survives, retire the departing activation and invoke the prepared call exactly once. Definition-context defaults run on entry. The call delivers directly to the original destination. Its failures propagate through the surviving context. An exited catch cannot intercept them. |

**Static checks.** Apply ordinary [overload resolution](Calls.md#overload-resolution) and the callable-kind, initialization, access, owner and result rules. The selected call must be able to deliver the required result, including void, without resuming the departing invocation. Its established result contributes the same inference evidence as an ordinary returned call. An undetermined recursive result supplies no independent type evidence. Check [incoming bindings and checked departures](Calls.md#incoming-bindings-and-checked-departures) separately for preparation and entry.

Prove that the prepared call and everything it can use survive all intervening cleanup. An independent bits argument can read a local during preparation. A loan must retain the selected target and actual owner even if cleanup moves the backing or rebinds the source slot. A forwarded `here` must keep its original supplying activation and control destinations live. Reject a reference into departing storage, a callback needing a departing lexical slot, or any other unproved dependency. Retaining a retired activation to extend a loan is forbidden.

**Space guarantee.** For a chain of accepted transfers, control stack usage is bounded independently of the number of transfers. This includes adapters, result forwarding and failure propagation. No implementation may keep a suspended caller per transfer or silently substitute an ordinary recursive call. Diagnose an unsupported transfer at its source. Separate work in operands, cleanup, ordinary nested calls and explicitly stored data has its own space cost. The guarantee applies in every compilation mode.

## Scalar result reception

In the tables, V() delivers an independent scalar of type T and B() delivers a borrow of a readable T. Delivery happens after the callee’s required cleanup. A value return saves bits before cleanup. A borrow saves its selected target, owner and access. The caller reads through a returned borrow after cleanup.

| New declaration | From V() | From B() |
| --- | --- | --- |
| `val n:T <- ...` | Initialize n's independent lexical bits from the result. | Read the returned target and initialize an independent copy. |
| `val n:T = ...` | Reject; use `<-` for val initialization. | Reject; val initialization copies bits with `<-`, never aliases with `=`. |
| `ref r:T = ...` | Materialize the returned bits in the declaration's enclosing lexical scope; r refers to that new target. | Bind r to the returned existing target, preserving its owner/access. |
| `ref r:T <- ...` | Reject: a ref declaration uses `=`. | Reject: request a separate value copy, then bind a ref to its storage. |

| Existing-variable operation | From V() | From B() |
| --- | --- | --- |
| `n <- ...` | Write the returned bits into n's existing payload. | Read the returned target and copy its bits into n. |
| `n = ...` | Reject: n has no rebindable reference slot. | Reject for the same reason; val cannot become an alias. |
| `r <- ...` | Write the returned bits into r's current target; retain its reference binding. | Copy the returned target's bits into r's current target; retain its reference binding. |
| `r = ...` | Reject: an independent value supplies no existing target for reference assignment. | Rebind r to the returned target only with the same fixed owner and admissible type/access. |

A fresh materialized target belongs to the receiving declaration’s enclosing lexical owner. A later rebind needs an existing target in the same fixed owner. Nullable pointer reception preserves null without a read. A target read requires presence, initialization and sufficient access. A bits transfer produces an independent value. A receiving declaration cannot repair an escaping borrow.

## Bounded existential owners

A parser can lend a cached tree in X or a newly parsed tree in Y. The arguments establish the possible owners. On successful delivery the producer establishes which owner keeps the selected target alive. The caller can [use the loan without naming its owner](../docs/IdiomaticCoD.md#borrow-a-cached-or-fresh-tree) or bind a name to that owner.

### Declaring the result

Write `-> [const owner N within (X,Y)] ref const Tree in N`. The bracketed prefix introduces one or more comma-separated existential owner binders, each of the form `const owner N within (X,Y)`. Each bound lists one or more owner names established independently of the result. A name declared in the callable's outer `∀` clause can appear in a bound. The list denotes a set of actual owners. Order and repeated identities have no effect.

Each existential binder for an actual owner scopes only over the following result contract. It contributes no [generic argument position or label](Calls.md#declaration-and-call-clauses). A caller cannot supply N. The producer must prove on each normal delivery that the selected owner belongs to the bound.

Keep the owner, target and access together through forwarding, backing movement and cleanup. Publish them only on successful delivery. The prefix transfers no ownership, grants no allocation authority and cannot preserve a loan into departing storage. It introduces no implicit common owner for ordinary reference joins.

Check membership statically. To forward a bounded result, prove that every possible owner of the forwarded loan belongs to the promised bound. For example, forwarding `(X,Y)` as `(X)` requires proof that the selected owner is X. A producer's private choice of X on every path cannot narrow a caller's view of its published bound. On failure, identify the return, the supplied owner or bound and the required bound. Preserve later independent diagnostics.

Components using the same binder must have the same actual owner on that delivery. For example, `[const owner N within (X,Y)] Roots[N,N]` permits two distinct targets in X or two in Y. Separate binders allow independent selections even with identical bounds. Forwarding one result preserves its promised equalities. Combining [components of two separate results](../design/ParameterUnification.md#which-two-trees-share-an-owner) requires proof for the new combination.

### Receiving and testing an owner

In `const ref a:const Tree in N1 = select(flag, pair)`, a fresh N1 names the actual owner delivered for the existential binder. The name becomes available with a and stays fixed in its scope. Omitting `in N1` leaves the owner unnamed with the same obligations. Separate receptions introduce independent identities that may turn out to be equal.

**One identity per binding.** Each owner binding, including a [virtual owner](../docs/Glossary.md#existential-owner-binder) introduced by existential reception, denotes one fixed actual owner throughout that binding's lifetime in each execution. Reusing N1 requires static proof at the binding site that the supplied loan has that actual owner. Equal owner sets alone do not prove this. Reception inserts no implicit runtime check. [Examples and rationale](../design/ParameterUnification.md#when-an-owner-name-is-already-in-scope)

**Diagnosing a repeated owner.** Reject unproved reuse at the new `in N1` and point to the binding that established N1. Keep the original binding valid and report later independent errors. [Example diagnostics](../design/ParameterUnification.md#diagnosing-a-repeated-owner)

* If the owners are provably distinct on this path, report that the target belongs to a different owner. Identify the evidence that proves the conflict.
* If equality is unknown, explain why the checker cannot prove it and how the selections could differ. Suggest omitting the owner name for independent use or binding a fresh name and testing identity before an operation that requires a shared owner.

For owner names, [`is` and `is not`](Source.md#symbolic-tokens-and-operations) test actual owner identity. Use the resulting equality or inequality on the paths where it holds, including the reached operand of a short-circuit expression and paths remaining after an early exit. A join retains only facts established on every incoming path. An equality can discharge a repeated owner requirement or permit a [reference identity comparison](Source.md#reference-identity) on that path. It proves neither target identity nor additional access. With N1 bounded by X and Y, `N1 is not X` establishes that N1 is Y on the true path.

Require the actual owner to remain live at every use. Without a narrower proof, use the intersection of the guaranteed live ranges of all possible owners. A test while the loan is valid can narrow those possibilities. A proof of `N1 is X` permits forwarding under X if the selected target and access also survive. No test revives an invalid loan or extends an owner's lifetime.

### Opening an owner on a returned reader

Preserve the producer's existential scope through reception, storage and forwarding. Let Parsing be a [declared cap](Calls.md#cap-declarations-and-parameters). The two placements establish different facts.

| Published result | When the producer supplies H |
| --- | --- |
| `-> [const owner H within (A,B)] action[-> ref const Tree in H] with Parsing in G` | Once on successful delivery of the action. A fresh virtual owner opened there denotes the same actual owner for every loan from that selection. |
| `-> action[-> [const owner H within (A,B)] ref const Tree in H] with Parsing in G` | Separately on each successful invocation. Receiving the action alone supplies no H. |

Check each delivery in its declared scope. A caller cannot choose H, relocate the binder across the action boundary or narrow a published bound by observing one success. The receiver stays in G in both cases. Different targets can share one owner. Opening an owner grants no authority and extends no lifetime.

When clients need a reader promising a particular input owner O, have the producer declare and check that exact result, for example in the [shared-owner overload of pick](../design/ParameterUnification.md#choosing-a-reader-once). Preserve singleton proofs and valid equality guards. No new local annotation form or inference of a stronger reader contract from a wider one is required.

### Collecting bounds from readers

In `∃[owner set S] proc parse`, the input reader contributes its published bound to the [owner set parameter](Calls.md#owner-set-parameters) S. In `-> [const owner R within S] Parsed[B,R]`, each successful return supplies the actual owner R of the root.

When [choice](libraries/Monad.md#invocation-contracts-under-composition) combines two readers lending a readonly T, collect both published bounds in S. The result of each successful invocation is `[const owner N within S] ref const T in N`. Constructing or forwarding the reader preserves the union. Two successful invocations can select different members of S.

## Deferred registration and execution

For a deferred invocation, fix its generic arguments and placement at registration with the call. The selected owner must live through the deferred use. A call written inside a deferred block follows the ordinary placement rules when the block runs.

| Form | Registration | Scope exit |
| --- | --- | --- |
| `defer f(args...);` | Evaluate the callable and prepare its arguments once using normal call evaluation/conversion order. | Invoke the saved callable with the prepared arguments. Discard its delivered result under the callable's established contract. |
| `defer { expressions... }` | Register the group without evaluating its body. | Evaluate the group in a void context. An explicit return keeps its enclosing destination. |
| `defer {{ expressions... }}` | Register a delayed full scope with a void result. | Invoke the full scope and drain its cleanup. An explicit return belongs to this invocation. |

Check [normal tails in a void context](#normal-tails-in-a-void-context) without requiring a common payload. This applies separately to the delayed body and each deferred `catch` or `finally`, including handlers registered without a body. In `defer { run.cuts <- previous }` the [bits transfer](Transfer.md#selecting-the-operation) reads the live slots at cleanup. The group discards the resulting readonly view. Normal completion leaves the enclosing invocation's pending result intact.

The first `{` after `defer` commits to a delayed block. Apply the [adjacency rule](Source.md#adjacent-opening-braces) there. In both `defer {{ work() }}` and `defer { {{ work() }} }`, the full invocation begins during cleanup. In the second form it is an item of the delayed group. A return from the full invocation is local to it. The enclosing callable retains its pending result subject to the [ordinary failure rules](#deferred-failures-and-return-state). In `defer { { work() } }` the nested group adds no independent registration context.

**Explicit returns.** Check the operand against the actual return destination. In a procedure returning `UInt64`, `defer { return 9:UInt64 }` can replace a pending result. In `defer {{ return 9:UInt64 }}` and `defer { {{ return 9:UInt64 }} }`, reject the value returned to the local void invocation. A bare local `return` is valid. For a value-producing `sample()`, use `return sample():void` to evaluate it and exit that invocation early.

A full scope owns its registrations. Drain in reverse registration order while the scope’s resources are live. Delayed code that uses lexical slots must prove access and lifetime at its actual execution. For a prepared call, preserve the callee, the results of eager argument preparation and all required loans until invocation. A registration-time departure prevents that registration.

| Form | Execution and coverage |
| --- | --- |
| `defer { body(); } catch (e:const E) { recover(e); } finally { cleanup(); }` | Run this body's own work once at its reverse-registration position, independently of errors from other actions. Its catches handle only its body's failure. Its finally runs once under ordinary try/catch/finally rules. |
| `defer catch (e:const E) { handle(e); } finally { finish(); }` | At this registration's position, inspect incoming deferred errors oldest first and invoke a matching catch for each applicable error. Leave unmatched errors pending. Optional finally runs once after that visit, including when the queue is empty or no type matches. |

## Deferred failures and return state

Unhandled failures from deferred entries join the pending queue in arrival order. Keep an escaping ordinary body exception separate from this queue. Finish the drain and the applicable handlers before selecting the final outcome.

| Pending ordinary body exception | Residual deferred failures | Completion |
| --- | --- | --- |
| Present | Nonempty | Propagate UnhandledDeferError with that existing body exception in readonly body_exception and the residual failures in exceptions. |
| Absent | Nonempty | Propagate UnhandledDeferError with body_exception absent and the residual failures in exceptions. |
| Present | Empty | Propagate the original body exception unchanged; create no aggregate. |
| Absent | Empty | Deliver the retained ordinary completion or enter the surviving explicit tail transfer. |

| Event | Result state and failure handling |
| --- | --- |
| Natural void exit of the owning invocation | Begin its cleanup in normal completion with no payload. |
| Successful explicit return or prepared func/full-scope here value tail | Install the prepared result; replace any previous result and the callable's ordinary body exception. Preserve unrelated deferred failures. |
| Ordinary exception escapes and cancels a return it was completing | Invalidate that return before propagation continues outside the cancelling construct. A later ordinary catch does not revive it. |
| A local failure is recovered within finally and that finally finishes normally | Preserve the suspended surrounding completion and its return result. |
| Failure escapes a deferred entry | Retain the established result and append the failure to the FIFO queue. |
| Return preparation fails | Install no replacement. Its ordinary or deferred failure path then determines cancellation or queueing as above. |
| Successful preparation of an explicit tail transfer | Retain the prepared call as a completion with no ready result. Like a successful ordinary return, it replaces a previous pending completion, clears the ordinary body exception and preserves unrelated deferred failures. |

A successful replacement return during cleanup supersedes a pending transfer. Later deferred entries inspect the new completion. A queued deferred failure alone leaves the transfer pending during the drain. Enter the target only if the transfer still stands and no failure remains at delivery. Release abandoned prepared resources exactly once. Effects already produced during preparation remain visible under the ordinary scope rules.

## Inspecting a pending return

For an invocation whose result is established as `void`, statically reject a pattern requiring a payload or result owner, including `if returning (val result:UInt64)`. The test concerns the invocation that owns the deferred entry. A single-brace group creates no separate return state. Neither a pattern nor a discarded tail supplies evidence for a value result. The empty test `if returning ()` matches natural void completion and a successful empty return.

An `if returning` in an eligible deferred entry inspects its owning invocation’s retained completion when the test runs. The bare form is written `if returning { … }`. During a pending [explicit tail transfer](#explicit-tail-transfer) only that form matches. Every parenthesized form fails, including `()`, even for a void continuation. There is no result yet. An escaping ordinary body exception matches neither form. Each pattern still undergoes its ordinary static checks. A bound value or borrow obeys its own access rules.

| Form | Required match / binding |
| --- | --- |
| `if returning` | Ordinary normal completion or a pending explicit tail transfer. Binds nothing. |
| `if returning ()` | Ordinary normal completion of any result kind, including an empty return or natural void exit. Binds nothing. |
| `if returning (in o)` | A borrowed ref/ptr result with existing owner o; no value binding, new owner declaration or implicit borrow of an owning result. |
| `if returning (val rtn)` | A val result, bound as an independent value under ordinary val rules. |
| `if returning (val rtn:T)` | The val mode and type T both match; bind rtn. |
| `if returning (ref rtn:T in o)` | The reference mode, type/access and existing owner match; retain the selected target. |
| `if returning (ptr rtn:T in o)` | The nullable-pointer mode, type/access and existing owner match; preserve nullability. |
| `if returning (rtn:T)` | Use the complete result annotation T's ordinary category/mode and access rules, then bind rtn accordingly. |

## Exception ownership

Each propagated occurrence carries one live owner obligation. An owning handoff consumes it. A borrow can outlive a local binding only while the actual owner covers its use. On a transparent wrapper match, the catch sees a typed matched object and retains the incoming tip with its complete cause chain. Ordinary typed access uses the matched object. For an owning reception, establish the receiving type first. Prefer the incoming tip if assignable, otherwise use the assignable matched object. Every possible arrival must be covered. The catch slot’s readonly `tip` identifies the incoming object. Forwarding an occurrence preserves its owner, cause and trace. A residual `UnhandledDeferError` keeps its ordered owning members and its separate optional body failure. [Construction and propagation forms](Calls.md#exception-construction-and-propagation)

## Structural results and receiving lists

Establish the result contract independently of its receiving list. Each normal completion must prepare all required fields under their modes and contracts. A result becomes visible to the caller only after required cleanup. Select receiving destinations before the right-hand side according to the receiving operation. Dropping an owning component discharges its cleanup obligation. A retained borrow must still have a live owner even if a sibling component was discarded.

| Result category | What the logical destination receives |
| --- | --- |
| Independent scalar/bits result | Evaluated, converted, initialized bits. No source owner or target identity accompanies the value. |
| Borrowed ref/ptr result | Selected target/absence, actual owner, access and necessary type/layout evidence. The reference carrier's destination does not allocate or relocate its referent. |
| Complete callable result | A complete independent value under the callable construction, delivery and borrowed-dependency rules. It is not a generic bits payload. |
| Nominal lexical record | Fresh lexical component slots prepared under the declared view result. Each bits component receives its value and each borrowed component its target selection or absence. |
| Fresh non-bits compound, if admitted | Construction in the selected eligible destination, with field initialization and cleanup responsibilities. Returning an existing callee-local object cannot substitute implicit copying, moving or owner promotion. |
| Owning region result | The ownership carrier and release responsibility delivered on successful completion; the regional graph is not moved into the result slot. |
| Void completion | Completion without a payload allocation. An explicit empty return and natural void fallthrough give the same normal-completion observation in the owning defer. |

| Receiving item | Meaning |
| --- | --- |
| `val count <-` | Introduce count from result field count using ordinary val initialization. |
| `val total:u64 <- count` | Introduce typed total from differently named field count. |
| `count <-` | Apply ordinary `<-` to existing count using field count. |
| `total <- count` | Write existing total from field count. |
| `ref selected = node` | Introduce selected using ordinary ref initialization from field node. |
| `selected = node` | Apply ordinary `=` to the existing reference slot selected. |
| `selected =` | Rebind existing selected from field selected. |
| `selected <- count` | Write through existing selected to its scalar target using count. |
| `func handler = callback` | Initialize the lexical function holder from a compatible function-valued result field. |
| `handler <- callback` | Replace the value in an existing writable function holder under its function contract. |

## Lexical record results

With an independently declared view result, `return { expression -> label, ... }` initializes its named components. Supply each declared label exactly once. Reject missing, duplicate and unknown labels. Prepare expressions once in written order. A bits component saves its initialized value and a reference component saves its selected target, actual owner, presence and access. Apply the same cleanup and publication ordering as for labelled result delivery. An earlier component's selection survives a later rebind or backing move. A failed operand skips later operands. A cancelled return publishes no partial record.

A wrapper may forward a fresh compatible result with `return producer()`. All retained targets must survive delivery, the wrapper's cleanup and their subsequent uses. Returning an iterator that borrows the caller's string is admissible. Returning one that borrows text in a region released by the callee, or a target whose lexical storage ends with the callee, rejects. Caller-supplied result slots cannot extend either lifetime.

To obtain an independent cursor from an existing one, the author can supply an ordinary method such as `fork`.

```cod
const func RuneIter[O].fork() -> RuneIter[O] ∀[const owner O] {
    return { self.source -> source, self.utf8_offset -> utf8_offset }
}
```

After `view other := it.fork()`, both records read the originally selected text. Advancing either updates only its own offset. A bare `return it` or `view other := it` cannot silently fork the named record. No component can acquire stronger access during delivery. [Lexical record declaration and reception](Storage.md#lexical-records)

## Reception under a view binder

For a [`here` producer](Calls.md#view-results-of-here-producers) or
[action invocation](Calls.md#view-results-of-action-invocations)
with result `-> view E`, receive the established contract of that
invocation. A fresh binding of a loan preserves the actual target
and owner selected on that success, including for scalar `E`.

The [unreleased named forwarding rule](#returning-a-freshly-received-element)
preserves a freshly received value or required readonly reference
when a generic function or procedure returns the binding under `-> view E`.

Use [named reception](Storage.md#lexical-records) in `view a:A := x()` for [results admitted by the view kind](Storage.md#results-admitted-by-the-view-kind). Omit the annotation when the result is independently established. This declares fresh bindings. It adds neither `a := y()` on an existing record nor `view b := a` to duplicate one. The ordinary [receiving list](#receiving-destinations-and-overlap) still supports explicit operations on existing destinations.

Prepare the logical destinations in the receiving activation. Evaluate x once with the new name out of scope. Prepare result expressions once in written order. The declared result mode of each component fixes its initialization. In `expression -> label`, the arrow identifies the component.

| Result component | Fresh initialization |
| --- | --- |
| Independent bits | Use the semantics of `val f:T <- expression`. Save the converted bits during result preparation. |
| Required reference | Use `ref f:T in N = expression` with the declared qualifiers. Retain the selected target, owner and access. |
| Nullable pointer | Use `ptr f:T in N = expression` with the declared qualifiers. Retain absence when null. |
| Action, function value or functor value | Use the corresponding callable declaration with `=`. Preserve the selection, contract and borrowed dependencies. No implicit invocation occurs. |
| Nominal or anonymous lexical record | Initialize its labelled components recursively, retaining each nested contract. |

Apply the ordinary validity checks for the chosen operation. A failed binding cannot retry as a payload write. A reference result never requests a read of its payload merely to fill a reference slot. A later by-value argument can read that target after delivery. [Same source, two modes](../design/ActionReceiverConstraints.md#what-does-fresh-reception-initialize)

Publish `a` only after the producer's required cleanup succeeds and its pending result survives. Cancellation exposes no partially initialized name. Respect all abandoned-result obligations. An owning result requires its own release and consumption rules. Void supplies no implicit argument to a unary continuation. The [bind contract](libraries/Monad.md#invocation-contracts-under-composition) does not infer an ownership policy or a niladic call from a slot count.

## Receiving destinations and overlap

Write `{ receiving_list } := producer` or `{{ receiving_list }} := producer`. A comma separates items. Each item has a declaration head or existing simple name, then `=` or `<-`, then an optional source-field label. Omitting the label selects the same-named field. The producer and existing destinations resolve in the preceding environment. Evaluate the producer once. A new name becomes available on successful reception. Duplicate declarations and a collision between a new and an existing receiving name reject.

| Situation | Scope of the rule |
| --- | --- |
| One entry writes a target which another entry reads through a borrowed result | Undefined, including a readonly borrowed view when a different writable path performs the write. |
| Independent val output fields swapped into existing variables | No borrowed payload reads remain; ordinary independent value semantics apply. Each write receives its independent result. |
| A new val receiver reads a borrowed field while another entry overwrites that field’s target | Undefined too; declaring the receiving variable val does not retroactively make the producer return a value snapshot. |
| Several borrowed reads share a target, with no conflicting receiving write | Allowed under ordinary access/lifetime rules. |
| Distinct ref/ptr destination slots bind the same returned target | Ordinary runtime target sharing; binding reference identity does not itself read or write the referent payload. |
| One ordinary transfer reads and writes its own target within a single entry | This cross-entry rule adds no prohibition; retain that operation’s established semantics. |
| Multiple entries write overlapping destinations, including independent val outputs | Undefined. Source order supplies no result guarantee. |

A partial list may omit or repeat source fields. An empty list discards all components with their ordinary effects and cleanup. Single braces introduce no full scope. [Adjacent opening braces](Source.md#adjacent-opening-braces) in `{{ receiving_list }} := producer` cover the producer and reception in an explicit temporary full scope, with its usual capture, cleanup and lifetime rules. An existing structural region can supply its addressable roots. Its omitted roots remain untouched. [Region root access](Regions.md#root-access-and-owner-roles)

## Contexts for deferred declarations

A defer declaration targeting a scope that is already draining is a source error. This applies even when its branch is unreachable. Check nested bodies according to the execution boundary in the table.

| Source position | Context for checking defer declarations |
| --- | --- |
| Module execution or an ordinary callable body | Ordinary context, until a deferred body/handler is entered. |
| Callable expression and arguments prepared for a plain deferred call | Their actual enclosing context. Preparing a top-level deferred call is ordinary execution; preparation inside deferred work retains that enclosing deferred context. |
| Explicit delayed block, its catches and attached finally | Deferred execution context anchored at that enclosing defer declaration. |
| Bodyless deferred catches and optional finally | Deferred execution context, independent of whether an error eventually matches. |
| Ordinary group, conditional or loop inside deferred execution | The same deferred execution context; no new cleanup owner. |
| Explicit full scope inside deferred execution | A new independent registration/cleanup context; its own deferred actions cannot append to its draining sequence. Restore the outer context on exit. |
| A separately checked named, local or anonymous callable body | A fresh ordinary callable context. Construction/capture evaluation and the declaration itself retain their enclosing checks. |
| A typeof operand | Structural source constraints retain its enclosing callable/deferred context. Inspection performs no runtime work and still checks the nested source. Separately defined callable bodies still have their independent context. |
