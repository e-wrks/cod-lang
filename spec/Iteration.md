# Ranges, slices and synchronous iteration

## Range and slice values

Use `lo .. hi` for an exclusive stop and `lo ..= hi` for an inclusive stop. The [dot token rule](Source.md#dot-tokens) applies beside a numeral or sign. Supplying both bounds without a step constructs a `RangeValue[T]`. Omitting either bound or supplying a step constructs a `SliceValue[L,H,S]`. `Range` and `Slice` are siblings under the open nominal `AxisSelector`. Match or dispatch on the value's actual type. A library may define other conformers.

A range exposes readonly `start`, `stop` and `stop_inclusive`. A slice preserves each supplied bound, the inclusion policy and the effective step. Its fields are readonly. The supplied bounds must have a unique compatible coordinate type, preserving any unit or strict brand. The concrete type records the canonical coordinate and advance types and the markers for omitted fields. Endpoint values, the inclusion flag and the spelling of the step marker do not participate in type identity. An omitted endpoint records absence. The receiving axis resolves open bounds and supplies its default advance when a slice has no written step.

Integer traversal of a range advances by one. Unsigned coordinates can descend using a signed step in a slice. A bounded slice follows its step. Positive steps advance towards an upper stop, negative steps towards a lower stop. A step pointing away from the stop yields no items. Inclusive traversal ends at a representable endpoint without overflowing a final increment. A multidimensional bracket operation receives each range or slice as one selector. [Indexed storage and traversal](libraries/Collections.md#indexed-storage-and-traversal)

### Choosing the step marker

Write `lo .. hi /+ d` to step by d and `hi ..= lo /- d` to step by its negation. Either marker works with either separator and with either or both bounds omitted. For example, `m[.. /- 1, j]` selects the first axis in reverse. Both bounds come from that axis.

| Written form | Start | Stop | Stored step |
| --- | --- | --- | --- |
| `1 ..= 6 /+ 2` | 1 | 6 inclusive | 2 |
| `6 .. 1 /- 2` | 6 | 1 exclusive | −2 |
| `.. hi /+ d` | Omitted | hi exclusive | d |
| `lo ..= /- d` | lo | Omitted | −d |
| `.. /+ -1` | Omitted | Omitted | −1 |
| `.. /- -1` | Omitted | Omitted | 1 |

**Grouping.** A [rank 1400](Source.md#standard-operator-vocabulary) range or slice has one separator and at most one step marker. The marker extends that same interval and requires an operand. Tighter operations group inside each field. In `a + 1 .. b - 1 /- k * 2` the step is the negation of `k * 2`. A weaker infix ends the interval. A marker cannot stand alone or reach inside a closed group. Reject `a /+ d`, `(a .. b) /- d`, `a .. /+` and `a .. b /+ d /- e`. Require parentheses to separate another interval or an unrelated infix tied at 1400.

**Construction.** Evaluate the supplied start, stop and step operand once each in source order. Neither marker writes to a bound. `/+` uses the operand directly. `/-` applies ordinary unary negation once to the value of the entire step operand, with its usual applicability and failure rules. Preserve the resulting advance type and units. The advance must be admissible for the coordinate domain when established. Propagate failure without producing a slice. The sign of the stored advance determines direction, including for a runtime operand. A zero step raises unchecked `InvalidSliceStepError` at construction, even for empty or open intervals and with bounds checks disabled.

**Names.** The [reserved word](Source.md#reserved-words) `by` neither supplies a step nor names a routine. In `lo .. limit(k)`, call `limit` once for the stop. In `lo .. /+ limit(k)`, omit the stop and call `limit` once for the step. In `lo .. /+ (k)` the step is k. Before a [word infix](Source.md#a-grouped-operand-or-a-separate-call) such as `and`, an absent stop stays omitted. [Indexed read example](../design/RangedForAndGenerators.md#a-call-named-by)

### Matching a stored step

A mirrored slice pattern in a [case arm](Source.md#case-heads-and-control) or [fixed positional parameter](../design/SymbolicDynamicScope.md#slice-patterns-in-method-parameters) has outer parentheses, a `..` or `..=` separator, at least one omitted endpoint and an optional step field. The separator matches the stored inclusion policy. A blank endpoint requires absence. Each written endpoint and each written step uses `val name`, `val name:T` or `_` for a present field. Apply the ordinary type test when annotated. Bind a named field with its actual type and units. The wildcard binds nothing.

Omitting the marker matches only an axis-default request. Either `/+` or `/-` followed by a field matches an explicit step, including one equal to the default. Match the stored step unchanged. Neither marker tests direction or performs another negation. For `.. /- 1` and `.. /+ -1`, both `(.. /+ val d)` and `(.. /- val d)` bind d to −1. Use a guard such as `d < 0` in a case arm to test direction. Exchanging the two markers alone gives equivalent method requirements. [Matching and forwarding examples](../design/RangedForAndGenerators.md#matching-a-slice-in-a-case-arm)

### Array indices in a range

An inline `for` header, a parenthesized range and a range saved in a local binding use the same coordinate typing rules. Infer a bare integer bound from an established compatible coordinate type before applying [numeric defaults](Source.md#numeric-inference-and-text-literals). The loop variable has the resulting coordinate type.

For `names:const array[String]`, [`names.size`](libraries/Collections.md#array-size-and-index-type) supplies `UInt32`. In `for (i in 0 .. names.size)`, both zero and `i` have type `UInt32` even under `default UInt64`. Thus `names[i]` needs no assertion. An empty array gives zero iterations. At maximum size, traversal stops at the representable exclusive bound without stepping beyond it.

For an axis with [numeric brand](Storage.md#numeric-brands) `SheetRow`, write `0:SheetRow .. rows.size`. A bare numeral cannot acquire a brand. A different brand with the same backing type cannot supply a coordinate. The range rule preserves unit requirements and grants no implicit narrowing of an already typed value.

## Direct iteration over an iterable

```cod
for (name in ["Jo", "Lin"]) {
    on_commit(tx, make_callback(log, name))
}
```

In `for (item in source) { body }`, a value source can supply a visible nominal [`Iterable[T]`](libraries/Collections.md#iterables-and-zipped-traversal) contract. Determine the source type and a unique applicable conformance before checking the body. Use the selected type view and its [named OO member](Storage.md#named-library-capabilities) `.iter()`. A same-spelled member alone or a free fallback cannot establish conformance. Reject a missing or ambiguous contract. The item name and body cannot resolve a tie. Existing [range and slice traversal](#range-and-slice-values) and [explicit generator headers](#generator-and-loop-body) keep their own rules.

1. Evaluate `source` once and call `.iter()` once on the result. Keep that fresh lexical cursor for the traversal. Rebinding the variable that supplied the source leaves the cursor on the original input.
2. Call `.has_current()`. A false result completes the traversal. Otherwise call `.current()` once and introduce a fresh control binding `item` for this body invocation. Receive the declared value or loan, preserving its mode, access, actual owner, nullability and validity interval. The binding is unavailable outside the body.
3. On normal completion or bare `continue`, call `.advance()` once and repeat from the availability test. Feedback is void. Reject `continue expression`. A `break`, outward `return` or escaping failure skips the advance and all further cursor calls. Run the required cleanup on every exit.

Apply [ordinary loop scope](#loop-body-scope) and [synchronous completion](#completion-and-feedback). Check the source and all selected cursor operations in the caller's effect context, even for an empty source. A failed reception enters no body. A procedure-only cursor cannot be traversed from a function.

The example receives two readonly String loans in order under the [builtin array contract](libraries/Collections.md#array-iteration). The factory prepares each selected recipient for its own destination. Receiving an item grants no additional authority to retain it.

## Generator and loop body

Declare a generator with `func` or `proc`, its ordinary parameters, then `yields Y` or `yields Y -> F`. Y supplies the handoff and F the feedback to that yield. Omitted F is void. Parenthesize a callable type used as the entire Y or F. Labeled components keep their names and modes. The generator itself completes with void. The declaration introduces an implicit first synchronous here parameter named `yield`. A `for` header and a compatible trailing here body invoke the same selected traversal. Establish the protocol from the declaration and independent input evidence before checking the body. A body or feedback expression cannot resolve an overload tie.

A synchronous generator invocation prepares its ordinary operands once. Each yield prepares its payload and invokes the loop body. The header receives the payload under its declared modes, access, actual owners and lifetimes. The executing loop body uses the lexical environment of its supplier. It may return feedback to the yielding invocation. The producer resumes after a successful handoff.

| Header | Receiving operation |
| --- | --- |
| `for ref r = gen()` | New reference control binding; ordinary borrowed-target binding or independently admitted scalar materialization. |
| `for r = gen()` | Rebind an existing reference slot, preserving its fixed owner and access. |
| `for val v <- gen()` | New independent bits control binding from the yielded value or readable borrowed payload. |
| `for v <- gen()` | Write an existing val's bits. |
| `for r <- gen()` | Write the selected target of an existing writable reference. |
| `for ref r <- gen()` | Reject under the existing new-ref initialization rule. |
| `for val v = gen()` | Reject under the existing val initialization rule. |

A labelled multi-component yield uses the receiving specification for its fields. Each iteration requires a successful handoff. Existing target selections and aliases retain the ordinary receiving and transfer rules. For loop forms admitting `else`, it runs when the body executes zero times.

## Completion and feedback

For void feedback, apply [normal tail discard](ResultsAndCleanup.md#normal-tails-in-a-void-context) on fallthrough. A built-in loop that consumes no body result has the same rule. A non-void feedback contract still applies when the generator ignores a response.

| Inside the single-brace body | Destination in both spellings |
| --- | --- |
| Normal tail or `continue f;` | Resumes the producer at the current handoff with F. Use bare `continue;` for void feedback. The producer chooses its next step. |
| `break;` | Finishes the whole void traversal, runs required cleanup, and resumes the supplier just after the original call or loop. A generator has no final payload for `break value;`. |
| `return value;` | Returns from the callable containing the supplied body, through traversal cleanup. |
| Escaping checked failure | Reaches the supplying call or loop site. Producer catches around the handoff cannot intercept it. Producer-originated failures retain the producer’s own contract. |

| Feedback contract | Explicit continuation | Rule |
| --- | --- | --- |
| void | `continue;` | Accept; no feedback payload. |
| void | `continue expression;` | Reject regardless of the operand type. Write `expression; continue;` to evaluate then continue. |
| Non-void F | `continue expression;` | Statically require the full F contract, including mode/access/owner/init and permitted conversions. |
| Non-void F | `continue;` | Reject: no feedback payload was supplied. |

A double-braced full scope inside the body has its own callable completion. A borrowed feedback value needs a live owner through its use. A generator can forward a handoff synchronously while the original activation and borrows remain live.

## Effects, failures and cleanup

| Lexical caller | Selected generator | Supplied body's eligibility |
| --- | --- | --- |
| func | func | Function restrictions apply to the body. |
| func | proc | Reject the generator invocation itself. |
| proc | func | Procedure operations are allowed in the body; the generator stays func. |
| proc | proc | Procedure operations are allowed in each one's own code. |

| Failure phase | Checked-contract/handler boundary |
| --- | --- |
| Selecting/evaluating the generator call and explicit caller-side inputs | Ordinary caller-side preparation; generator body handlers are not yet active. |
| Generator operations, including yield-argument evaluation and production conversions | Generator's own checked code; a surrounding generator catch may handle it before body entry. |
| Receiving the prepared yielded payload, body evaluation, feedback preparation, and required body-local completion | Loop-side body invocation. A failure escaping it bypasses generator catches and reaches the caller's for. Failed reception enters no body; failed body execution supplies no feedback. |
| Generator receiving updates after successful yield feedback | Ordinary generator-side receiving operations; generator handlers may catch these distinct failures. |
| Remaining generator operations/cleanup | Ordinary generator operations retain their own failure rules. A local return preserves an incoming body transfer; escaping cleanup failure contributes to the whole for operation under the rules below. |
| Later execution of direct loop-body defers in an outer full scope | That lexical scope's deferred pass; the completed generator cannot catch it retroactively. |

| Generator cleanup outcome | Effect on an already outgoing body exception or enclosing-callable return |
| --- | --- |
| Finishes normally, including a cleanup helper that returns normally | Preserve the body transfer. |
| Executes generator-local `return;` | Complete the generator's own void execution, run remaining required cleanup and preserve the body transfer. Never replace the caller's result with void or consume its exception. |
| A cleanup failure is handled internally and cleanup completes without an escaping failure | Preserve the body transfer. No caught internal failure alone changes the for's outward completion. |
| An ordinary cleanup exception escapes the generator | The new escaping failure completes the whole traversal under the ordinary exception replacement and return cancellation rules. |
| Generator-owned deferred failures remain after their pass | Apply the [deferred failure rules](ResultsAndCleanup.md#deferred-failures-and-return-state). Retain the outstanding body exception separately in `body_exception`. An undeliverable pending return requires ordinary cancellation and exact release. |

## Loop body scope

The ordinary single-brace body of a `for` or `while` shares its enclosing full scope. A `for` header may introduce its own control bindings. Variable declarations in the body require an explicit `{{ ... }}` inside that iteration. The restriction includes aliases, named local callables and region bindings. It applies through ordinary groups and conditionals. Each nested loop has the same rule.

**Effect installations.** Statically reject a direct [symbol installation](Calls.md#installing-a-declared-symbol) in an ordinary loop body or its zero-iteration `else`, where supported. This includes value, resource, reference and view bindings, procedure handlers and [here symbols](Calls.md#bottom-returning-here-symbols). Apply the rule through ordinary grouping and control flow, even on paths that never execute. The [same traversal written as a here call](#generator-and-loop-body) follows the rule for [all single-brace here callbacks](Calls.md#effect-installations-in-here-callbacks).

To install a binding for work inside the loop, enter a full scope there with `{{ ... }}` or call a procedure that installs it. Apply the ordinary permissions and cleanup of that invocation. On every exit it restores the previous bindings and releases its own temporary resources. A full scope around the entire loop cannot authorize a direct installation inside it. An iteration adds no implicit effect scope or restoration step.

An allowed read or invocation uses the active binding. Both forms of [`effect init`](Calls.md#initializing-a-bits-symbol) are installations. A [write to an installed bits field](Calls.md#writing-a-field-of-an-installed-bits-value) needs no new scope. Writes through an existing reference persist. A direct `defer` still registers in the nearest enclosing full scope. [Explicit tail transfer](ResultsAndCleanup.md#explicit-tail-transfer) with `effect return` is a control operation and keeps its own rules.

An explicit `{{ ... }}` starts a separate invocation with its own locals, return destination and cleanup. A slot declared before the loop remains available across iterations. A direct `return` in the single-brace body reaches the enclosing callable. [Loop scoping rules](../design/ExceptionControl.md#loop-scoping-rules) · [Comparison using two cursors](../docs/IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types)

## Conditional loops

`while (condition) { body }` is a pre-test loop with void completion. Evaluate the condition as a `bool` before every prospective iteration, including the first. A false test exits immediately. A true test enters the single-brace body. Falling through or executing a bare `continue` starts a fresh test. A bare `break` exits the nearest targeted loop without another test. This loop has no handoff or feedback payload. A `return` in the body reaches the enclosing callable. A departure from either the test or the body follows ordinary failure and cleanup rules and supplies no further test. Repetition uses bounded control stack, including when a cursor has no known length.

Apply the [loop body scope](#loop-body-scope) rules. Run the cleanup due on each exit from an entered scope, and keep a defer registered with an enclosing full scope attached to that scope. A compound condition obeys ordinary short-circuit evaluation. For example, `while (a.has_current() && b.has_current())` does not test `b` on a false left test. See the [cursor traversal contracts](libraries/Collections.md#iterables-and-zipped-traversal).
