# Callable result-type inference

Design revision 21 · [Normal tails in a void context](../spec/ResultsAndCleanup.md#normal-tails-in-a-void-context) · [Decision #145](https://github.com/e-wrks/cod-lang/issues/145)


## Establishing a result contract

See [Callable result selection and completion](../spec/ResultsAndCleanup.md#establishing-a-callable-result).

A callable definition obtains its result contract from an explicit annotation, an independently established applicable declaration/expected callable type, or independent evidence in its body. The body form selects the expressions that contribute result evidence. All callable kinds use the same compatibility, joining and independent-evidence rules. Bodyless declarations require explicit parameter/result signatures under H-258.

A separate declaration already states the result; the definition need not repeat it:

```text
func sum_to(n:u64) -> u64;
func sum_to(n:u64) {
  return n + sum_to(n - 1u64);
}
```

The declaration establishes val u64 before the recursive body is checked. This is an explicit contract, not circular inference. The same principle applies when a callable definition has an independently known expected callable type. It supplies any missing result contract, including result mode, target access and owner constraints. An ordinary scalar result defaults to val when no explicit reference-result contract applies; an owner annotation never attaches an owner to val bits.

All applicable declarations remain obligations. Identical result requirements are consistent; incompatible requirements reject. If applicability or the result remains unresolved, require enough explicit information to establish the contract. An annotation cannot waive an incompatible declaration. A candidate overload's guessed result expectation cannot justify selecting that same candidate; overload resolution cannot use the result type to break a tie.

Context checks a definition or a callable view against an established contract. It does not retroactively change an existing callable's checked method signature for each consumer. A call's receiving val/ref variable and `=`/`<-` operation supply no result-type evidence to the callee; D-23 governs receiving storage after the call's result is established. Parameter inference, new anonymous syntax and capture permissions are separate contracts.

An independently established enum value result supplies the expected type for return operands and eligible value tails, including the expressions that deliver the result of an `if` or `case`. Use [enum member lookup from an expected type](TypedEnums.md#enum-member-expressions-from-an-expected-type) after ordinary lookup. A return that needs this context depends on the established result contract. Infer an omitted result from independent evidence before using it for that lookup.

## Explicit full scopes

H-FULL-SCOPE-CALLABLE-20261117 makes `{{ ... }}` an ordinary implicit niladic callable followed by invocation. Establish the invocation’s contract before checking its exits. An independent [void context](../spec/ResultsAndCleanup.md#normal-tails-in-a-void-context) discards its normal tails and requires explicit returns to deliver void. Otherwise an explicit return or value tail can deliver the inner invocation’s result. That call expression can itself be used in an enclosing return or eligible tail. An outer `return {{ return 7u64; }};` may use the independently established inner result as ordinary call evidence. In a value position, `{{ 7u64; }}` also yields u64, including inside a proc. With no expected result, a standalone throw-only full scope defaults to void. For a valid exception operand e, `typeof({{ throw e; }})` is void and `typeof({{ return 7u64; }})` is u64. An independently established expected result still applies. A throwing path produces no payload. These scope rules also govern full scopes used in caller-context defaults, subject to the parameter’s expected contract. This grants no additional capture, effect or owner permissions. It gives no new role to the expected result in overload resolution. D-10 separately governs trailing callback arguments; the expected callable contract must be established independently before checking their bodies.

## Independent evidence in recursive bodies

```text
func sum_to(n:u64) {
  if (n == 0u64) { return 0u64; } else {};
  return n + sum_to(n - 1u64);
}
```

`return 0u64;` independently establishes u64. The recursive call, addition and remaining return are then checked against that result contract. A typed parameter or nonrecursive expression can also supply independent evidence; a literal is not required. Source order does not change which returns supply evidence.

`return n + sum_to(n - 1u64);` supplies no independent anchor. Knowing n's type, the recursive argument types or possible `+` overloads cannot establish the missing recursive result. Without a declaration, annotation or other independent anchor, this body rejects. An explicit result contract permits type checking without claiming that execution terminates.

Mutual recursion follows the same rule: establish contracts from independent evidence, then check every dependent return. A component whose result constraints only refer back to its unresolved results requires an explicit contract. Repeated body expansion, inferred void and an invented non-returning type cannot repair that cycle.

Evidence belongs to the selected lexical/module context and instantiated type/owner parameters. Recursive references retain the callable’s definition-site evidence even inside a body scope that shadows an enclosing name. A new nested definition uses its own declaration context, including the enclosing body’s visible shadows. Retained type-only evidence does not capture or read runtime payloads, initialize storage or extend an owner lifetime. It does not transfer silently to another world or instantiation. Every returning alternative must satisfy the established result, including permitted conversions and owner/access/initialization checks. These are dependency obligations, not a prescribed compiler pass order.

## Completion without a value

An explicit bare return supplies void evidence. A normally completing func or full-scope here with no result payload also supplies void evidence. Reaching the end of an ordinary proc supplies a normal no-value path. A named or anonymous proc with no value-return obligation can infer void from that path. When an annotation, applicable declaration or independent value return establishes a non-void result, the required-value rule applies. A throw supplies no payload. An unresolved value return cannot be discarded to infer void.

If a value result is established, a path that falls through without providing it retains H-361's missing-return behavior and diagnostics. If the body supplies neither a value result nor normal no-value completion evidence, as with an ordinary throw-only callable definition or an unanchored recursive cycle, require an explicit result contract. The standalone full-scope default above applies only to the throw-only case. An already declared result remains valid across exceptional/non-returning paths; those paths do not fabricate a payload. H-362 governs cleanup replacement. An explicit empty return and natural void completion are equally observable in the owning invocation’s defer.

### Explicit return of a void expression

`void` is a result type. Wherever an explicit return can complete the destination callable with `void`, `return e` accepts an expression `e` whose result type is `void`. Evaluate `e` once, including its cleanup. If it completes normally, prepare the same enclosing return and run the same cleanup as for a bare `return;`. If it throws, its exception follows the ordinary path.

```cod
proc flush() -> void throws IOException;
proc finish() -> void throws IOException {
    return flush()
}
```

On a successful flush, `finish`’s deferred `if returning ()` observes normal completion with no payload. If `flush` propagates `IOException`, cleanup entered on that failure observes no pending return. In `return {{ return; }}`, the inner invocation runs its cleanup and completes before the outer return starts. [Return-state inspection](ExceptionControl.md#return-state-inspection-and-replacement)

An independently typed, normally completing `void` operand supplies the same inference evidence as a bare return. A throw-only path supplies no normal exit, and a destination requiring `UInt64` still requires a value. To discard a value explicitly before returning `void`, write `return value():void`. [Explicit discard](SymbolicDynamicScope.md#void-inference-and-explicit-discard)

### The bottom result

The builtin type token `⊥` (U+22A5) in a result contract declares that the call never returns normally. It has no values. Spell it `⊥` in source, including immediately after `->`. The ordinary identifier `bottom` remains available to authors. In diagnostics use “bottom type (`⊥`): never returns normally.”

```cod
using "os" exit

proc require_count(n:Int32) -> Int32 {
    if (n > 0) { return n } else { exit(64) }
}
```

The imported procedure has contract `proc(Int32) -> ⊥`. Only the positive arm delivers an `Int32`. The call in the other arm has no normal successor. Ordinary call-kind, operand preparation, owner and checked-failure rules apply to bottom-returning functions and procedures, including intrinsics. An operation that throws may transfer to a matching catch.

Check each implementation against its result contract after any applicable cleanup. A callable that always propagates a permitted exception, calls a nonreturning operation or loops forever can satisfy `-> ⊥`. A reachable fallthrough, bare return or value return that delivers normally rejects, including a return from `finally` that would turn a pending throw into success. The operation determines which scopes unwind.

The existing rules continue for omitted results. In particular, an unconstrained standalone throw-only full scope still defaults to `void`, and an unanchored recursion still needs an independent result contract. [Command body and host modules](ModuleWorlds.md#command-body-and-host-modules)

## Unique least common results

When no explicit or independently supplied expected result applies, combine the independently established returning contracts using existing permitted result conversions. Infer their unique least common result. This applies uniformly to func/proc and named/anonymous definitions under H-424.

An explicit `return` in a deferred arm belongs to its lexical return destination. Its independently typed operand participates in that callable’s result join even when the arm tests the pending result. The pattern consumes the established result contract. A use whose type depends on the pattern, such as `return saved` with a mode-only binding, supplies no independent anchor. Returns to a nested callable belong to that nested callable.

```cod
{{
    defer {
        if returning (val saved:UInt32) { return 9:UInt64 }
    }
    7:UInt32
}}
```

Here the join gives `UInt64`, so the diagnostic points to `saved:UInt32`. An explicitly declared `UInt64` result gives the same diagnostic even if the arm only observes `saved`. Changing the example to `if returning (val saved)` lets the binding infer `UInt64`. The tail prepares `7:UInt64` and the deferred return replaces it with `9:UInt64`. [Return-state inspection](ExceptionControl.md#return-state-inspection-and-replacement)

A common result must accept every returning contract through those existing conversions. The least result is a common candidate that is compatible with every other common candidate under the same relation. Choose by semantic type compatibility, not spelling, source order, literal magnitude or shared machine representation. If there is no common candidate or no unique least candidate, require an explicit result contract and valid conversions; an annotation cannot authorize an otherwise invalid conversion.

```text
func choose(flag:bool) {
  if (flag) { return 1u32; } else { return 2u64; };
}
# Inferred result: val u64; the u32 branch widens at its return boundary.
```

| Independent numeric return types | Inferred result under established compatibility |
| --- | --- |
| u32 and u64 | val u64 |
| u32 and f32 | val f64 |
| i64 and u64 | No whole-type lossless numeric join; require an explicit contract and valid explicit conversions. |
| u32 and u64 representations of the same named quantity | That same quantity with u64 representation. |

Every admitted return is checked against the completed contract. A known expected result is checked directly rather than replaced by a synthesized one. The recursive-anchor requirement remains: an unresolved recursive result or operator candidate is not an independent input to the join, and common-result inference cannot make an unanchored recursive component valid. Reordering branches must preserve the result and the conversion obligations.

Conversion happens at the return boundary under D-17/D-23 sequencing and cleanup rules. Inferring a wider result does not change the types or overflow behavior of earlier intermediate computations. Adding a wider independent return can change the inferred signature and downstream overload resolution, including calls reached through the original branch; this is an accepted consequence of inference. The receiving variable does not choose that signature, and ordinary method lookup still does not use an expected result as a tie-breaker.

The relation preserves complete result contracts: value/view mode, target access, owner and nominal identity remain constraints. Bits widening creates no reference covariance, owner union, mutable access or lifetime extension. Named quantities retain their units; the rule introduces no new numeric conversion, implicit unit conversion, synthetic union/intersection type or allocation. Distinct reference owners cannot acquire a common owner through type inference.

Nominal/abstract results may join only through already admitted compatibility, preserving the actual concrete type for overload resolution. Multiple incomparable common contracts require an explicit boundary. Physical type-evidence transport remains in D-18/D-21/D-26; generic/aggregate result classification remains in D-22. Future fraction joins depend on their separately established constructor/promotion/result-width rules; this policy neither selects those conversions nor implements fractions.

## Results of proc, func and here bodies

Use the body form to determine which exits provide a result. Apply the same callable-wide type, category, owner and compatibility checks to those results. [Return-state inspection](ExceptionControl.md#return-state-inspection-and-replacement) is confined to deferred execution of the owning callable.

| Source body | Normal completion | Destination of a written return |
| --- | --- | --- |
| Ordinary named or anonymous proc | Execute the final item as a statement, including effects, failure and disposal of an unused result. A declared or inferred void proc may finish there or use an empty return. A non-void result requires a value return under the ordinary missing-result rule. | This procedure. |
| Ordinary named or anonymous func | A known void contract discards the normal tail. Otherwise a reached final value expression supplies the function result. Early explicit returns remain available. | This function. |
| Full-scope here, including standalone `{{ ... }}` | A void context gives this invocation a void tail. Otherwise a reached final expression supplies its own result, whether written in a proc or func. Locals, effect permissions and cleanup follow the existing full-scope rules. | This here invocation. |
| Single-brace supplied here group or generator loop body | Its normal tail supplies feedback according to the here/yield signature. The existing void feedback rule can discard it. | The lexical supplying callable under D-18/D-29. `continue value;` explicitly delivers feedback to the invocation. |
| [Deferred group or full scope](../spec/ResultsAndCleanup.md#deferred-registration-and-execution) | Each normal path completes with void. The enclosing invocation keeps its pending result. | A group retains the enclosing destination. A full scope has its own void destination. |

```cod
func sum_to(n:u64) {
    if (n == 0u64) { return 0u64; }
    n + sum_to(n - 1u64)
}

proc tick() {
    sum_to(3u64)
}
```

For a body with a value tail, use the normally completing final expression as written. A terminating semicolon delimits it. An explicit `:void` gives the operand a [discard context](../spec/ResultsAndCleanup.md#normal-tails-in-a-void-context). Never scan backward past a final declaration, cleanup registration or void expression to recover an earlier value. Explicit returns and the normal tail use the same least-common-result rules. In sum_to the explicit zero anchors the recursive contract. A body consisting solely of the recursive addition still needs independent result evidence. A final if, case or try contributes its ordinary expression result. Exceptional paths and preceding unconditional returns supply no invented tail evidence.

For an ordinary function or a full-scope here invocation, a successful value tail has the effect of `return E;` at the end of that body's own scope. Evaluate the whole E once, including its own try/finally, then prepare the retained result before draining the callable’s deferred work. Existing result mode, stable owner, successful-init, replacement and abandoned-result cleanup rules apply. A scalar val snapshots bits; a returned reference needs a live owner. A value-producing tail makes `if returning` in that callable’s deferred entries observe the prepared result just like an explicit value return. Natural void completion of a proc, func or full-scope here enters cleanup with the same observable normal state as an explicit empty return. A procedure ending in `<-` performs the transfer and discards its readonly destination view. A throw during preparation follows ordinary exceptional completion. A cleanup body’s final expression alone never replaces an enclosing callable result. It takes an explicit enclosing return to do so.

Standalone double braces denote a here invocation even inside a proc. `typeof({{ 7u64; }})` is u64 in either enclosing kind. A directly attached double-brace case arm uses the same local tail rule; an explicit arm fallthrough still runs its cleanup before scanning continues. A single-brace case arm keeps its own case result and break rules. A here parameter’s signature still controls admissible feedback. The checker does not infer a proc capability, yield contract or overload from a tail. A generator retains its final void contract and its independent feedback contract. A proc generator may naturally exhaust or end early with an empty return. Neither exit issues another yield. A named sum constructor initializes the implicit fields and has its own ban on return; a final field assignment cannot become a callable result. Module toplevels likewise have no ordinary caller result. The [explicit tail transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer) prepares a call in place of an ordinary result. The future purity and implicit TCO contracts remain separate.

```cod
func plus_one(here body() -> u64) -> u64 { body() + 1u64 }
proc demo() -> u64 {
    val n <- plus_one() { return 7u64; };
    return n + 100u64;
}
```

| Body supplied at the plus_one call | Result of demo under the lexical control rule |
| --- | --- |
| `{ 7u64 }` or `{ continue 7u64; }` | 108 |
| `{{ 7u64 }}` or `{{ return 7u64; }}` | 108 |
| `{ break 7u64; }` | 107 |
| `{ return 7u64; }` | 7 |

This distinction preserves the [generalized for-loop](RangedForAndGenerators.md#generalized-for-loops). Making the last row return 108 would retarget an existing outward exit and would also change how a loop body returns from its supplier.

Check declared and inferred void procedures, including anonymous bodies, with a final transfer. Check a func and a full-scope here with the same final transfer followed by an empty return. Without an independent result contract, removing that return exposes the transfer’s value tail and can change the inferred result. With a declared void contract the exposed transfer is discarded. The [formatter rule](../docs/IdiomaticsGuideline.md#canonical-code-style) preserves that difference. [Result destinations](https://github.com/e-wrks/cod-seed/blob/main/design/Results.md)

### Why the callback and the call can both omit a suffix

In the [parser client](https://github.com/e-wrks/cod-seed/blob/ab0cf0ea1a9881824ef1034938d7ba17de2dc873/workloads/level-3/parser-backtracking/Entry.cod#L7-L11), a failed match must update the session and the diagnostic. The caller can inspect both later. Write the last operation of `miss` as

```cod
continue_with(run, issue) {{
    expect_chunk(run, bytes, issue, "x")
}}
```

The [matcher](https://github.com/e-wrks/cod-seed/blob/ab0cf0ea1a9881824ef1034938d7ba17de2dc873/booter/library/pcl/ByteStream.cod#L51-L57) returns a Boolean. The [selected parameter](https://github.com/e-wrks/cod-seed/blob/ab0cf0ea1a9881824ef1034938d7ba17de2dc873/booter/library/pcl/Choice.cod#L97-L103) requires `here next() -> void`, so each invocation discards that Boolean locally. The surrounding procedure discards the separate Boolean from `continue_with`. If a caller tests the latter in a condition, the callback still completes with void. A suffix after the closing braces would act on the call. Inferring the callback contract from that suffix would incorrectly permit a missing result from a value callback.

The [v0.8.0 design](https://github.com/e-wrks/cod-lang/blob/v0.8.0/design/SymbolicDynamicScope.md#void-inference-and-explicit-discard) established a common result before explicit discard. That required some authors to annotate individual alternatives and could require delivering a reference whose only use was inside its scope. Passing discard to normal tails reuses [void feedback](RangedForAndGenerators.md#loop-bodies-with-no-result-receiver) while preserving ordinary argument and explicit return checks. See [the compiler observations](https://github.com/e-wrks/cod-lang/issues/145) for the difference between declaration checking and running this caller.

**Counterexamples for [CoD² proof research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research).** In each pair keep evaluation and cleanup observable.

- In `{{ if (skip) return; sample() }}:void`, a value-producing `sample` runs once on the continuing path only. Changing the tail to `return sample()` must fail. Writing `return sample():void` restores the explicit void exit.
- A terminal choice between a Boolean and a count can discard either outcome. Use the same choice as a required argument and the missing common type matters again.
- End the scope with a loan into a local object. Discard needs no read or outward delivery. Saving the same loan beyond the owner must fail. For a fresh owning result, observe one disposal before the enclosing deferred marker. If acquisition throws, observe the failure and the marker without disposing of an unacquired resource.
- A deferred `if returning ()` observes either normal void exit. A payload pattern in that void invocation must fail statically. In a separate value-producing function, the same typed pattern can observe its result even when the caller discards the call.

### Why deferred work supplies a void context

When the parser [restores its cut count](../docs/IdiomaticCoD.md#restore-a-saved-value-on-exit),
the final transfer has a result even though the cleanup only needs the write.
Requiring a suffix on each such operation makes the author repeat a fact the consumer already supplies.
Inferring a value and discarding it afterward would still require a common type for
`defer { if (flag) { true } else { 7:UInt64 } }`. Checking each normal path in a
[void context](../spec/ResultsAndCleanup.md#normal-tails-in-a-void-context) admits the choice
while preserving all checks on a choice used as a required argument.

For CoD², compare [a local return with a replacement of the pending result](ExceptionControl.md#full-scopes-as-immediate-ordinary-calls).
Changing `previous` after registration should change the restored count.
A bare return from a delayed full scope should leave the pending result intact.
A value return to that void scope must fail even when the enclosing procedure could receive the value.
[Decision #145](https://github.com/e-wrks/cod-lang/issues/145#issuecomment-8255460292)

## Acceptance

1. Equivalent explicit, separately declared, independently contextual and body-inferred contracts produce the same result behavior across func/proc and named/anonymous definitions. Conflicting declarations reject; ordinary call receiving syntax does not change a signature.
2. Literal/parameter/nonrecursive anchors work in either source order and through self/mutual recursion. Recursive-expression-only inference rejects without an explicit contract; checking never uses an overload assumption to prove itself.
3. Numeric joins match the table in both branch orders; identical anchors preserve their contract. Verify downstream overload resolution after widening, conversion at the return boundary and unchanged intermediate arithmetic. Reject absent/incomparable common results and invalid explicit conversions; recursive-only inference still rejects.
4. Normal no-value completion, a missing required value, throw-only bodies and unresolved recursive results remain distinct. Pending/replaced returns and exceptional cleanup preserve D-17's rules.
5. Scalar values, retained reference targets, unique owners, access, initialization and callable environments retain D-14/D-18/D-23's contracts. Copies cannot repair invalid escapes or grant reference covariance; ordinary numerical compatibility and D-16 fraction constraints remain intact.
6. Named, copied, selected and deferred calls establish complete checked result contracts before native transport. Validate generic/world substitutions and finite recursive code graphs; do not claim broad support from one example or this documentation review.
