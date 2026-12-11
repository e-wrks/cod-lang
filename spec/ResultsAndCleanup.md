# Results, deferred work and scope exit

## Establishing a callable result

An explicit result or an independently established compatible declaration supplies the result contract, including mode, type, access and owner. All applicable promises must agree. Otherwise infer from independent normal completions. Recursive uses of the undetermined result supply no independent evidence. Check remaining paths against the established result, including recursive paths and expected enum members. Call-site reception and a candidate overload’s desired result cannot select the method.

A value-producing join uses the unique least common admissible result under the applicable type, access and owner relations. Widen independent numeric values only by whole-type lossless compatibility. A borrow must retain a live compatible target and owner. A path with bottom result `⊥` has no normal successor. Falling through supplies no required value. Diagnose a statically established missing result. A missing required return at runtime raises `MissingReturnError`. Normal completion of a procedure without an explicit value return is void. A function’s eligible value tail supplies its return. A double-braced full scope `{{ ... }}` establishes and invokes its own niladic callable, including inside a procedure. Its own returns and tails complete that invocation. [Enum result positions](Source.md#expected-enum-members)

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

## Deferred registration and execution

| Form | Registration | Scope exit |
| --- | --- | --- |
| `defer f(args...);` | Evaluate the callable and prepare its arguments once using normal call evaluation/conversion order. | Invoke the saved callable with the prepared arguments. |
| `defer { expressions... }` | Register the block without evaluating its body. | Evaluate the block. |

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
| Absent | Empty | Continue the retained normal/return completion under the ordinary completion rules. |

| Event | Result state and failure handling |
| --- | --- |
| Natural void exit of the owning invocation | Begin its cleanup in normal completion with no payload. |
| Successful explicit return or prepared func/full-scope here value tail | Install the prepared result; replace any previous result and the callable's ordinary body exception. Preserve unrelated deferred failures. |
| Ordinary exception escapes and cancels a return it was completing | Invalidate that return before propagation continues outside the cancelling construct. A later ordinary catch does not revive it. |
| A local failure is recovered within finally and that finally finishes normally | Preserve the suspended surrounding completion and its return result. |
| Failure escapes a deferred entry | Retain the established result and append the failure to the FIFO queue. |
| Return preparation fails | Install no replacement. Its ordinary or deferred failure path then determines cancellation or queueing as above. |

## Inspecting a pending return

An `if returning` in an eligible deferred entry inspects its owning invocation’s retained completion. A successful explicit return can replace the retained result once its preparation succeeds. The bound value or borrow obeys its own access rules.

| Form | Required match / binding |
| --- | --- |
| `if returning ()` | The owning invocation is completing normally at this point. Matches every result kind, including void, and binds no result. |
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
| `func action = callback` | Initialize the lexical function holder from a compatible function-valued result field. |
| `action <- callback` | Replace the value in an existing writable function holder under its function contract. |

## Lexical record results

With an independently declared view result, `return { expression -> label, ... }` initializes its named components. Supply each declared label exactly once. Reject missing, duplicate and unknown labels. Prepare expressions once in written order. A bits component saves its initialized value and a reference component saves its selected target, actual owner, presence and access. Apply the same cleanup and publication ordering as for labelled result delivery. An earlier component's selection survives a later rebind or backing move. A failed operand skips later operands. A cancelled return publishes no partial record.

A wrapper may forward a fresh compatible result with `return producer()`. All retained targets must survive delivery, the wrapper's cleanup and their subsequent uses. Returning an iterator that borrows the caller's string is admissible. Returning one that borrows text in a region released by the callee, or a target whose lexical storage ends with the callee, rejects. Caller-supplied result slots cannot extend either lifetime.

To obtain an independent cursor from an existing one, the author can supply an ordinary method such as `fork`.

```cod
func const RuneIter[O].fork() -> RuneIter[O] where {const owner O} {
    return { self.source -> source, self.utf8_offset -> utf8_offset }
}
```

After `view other := it.fork()`, both records read the originally selected text. Advancing either updates only its own offset. A bare `return it` or `view other := it` cannot silently fork the named record. No component can acquire stronger access during delivery. [Lexical record declaration and reception](Storage.md#lexical-records)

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

A partial list may omit or repeat source fields. An empty list discards all components with their ordinary effects and cleanup. Single braces introduce no full scope. Double braces cover the producer and reception in an explicit temporary full scope, with its usual capture, cleanup and lifetime rules. An existing structural region can supply its addressable roots. Its omitted roots remain untouched. [Region root access](Regions.md#root-access-and-owner-roles)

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
