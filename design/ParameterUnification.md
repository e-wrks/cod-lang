# Which generic parameters must agree?

**Design exploration for [#77](https://github.com/e-wrks/cod-lang/issues/77).** A caller wants to compare objects from two owners. Another wants to reuse a grammar on a second input. Both need the compiler to distinguish a relationship promised for every call from an accident of one call.

The [v0.4.0 release](https://github.com/e-wrks/cod-lang/releases/tag/v0.4.0) establishes [argument binding](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#argument-binding-and-defaults), [formal parameter packs](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#formal-parameter-packs) and [result delivery](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists). Use the working [call clauses](../spec/Calls.md#declaration-and-call-clauses) and [knowhow requirements](../spec/Calls.md#knowhow-constraints-and-free-operations) for the comparison. The action examples below are private research inputs. This chapter proposes tests and candidate rules.

## A comparison with independent owners

The [published operation](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/Vocabulary.cod) has two independent roles.

```cod
knowhow CrossComparable[A,B] {
    proc cross_cmp(a:const A in L, b:const B in R) -> Ordering
        where [const owner L, const owner R]
}
```

The [aliased implementation](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/Aliased.cod) writes its own declarations in reverse order. Its argument positions still establish L ↔ S and R ↔ T.

```cod
func cross_cmp(parcel:const Parcel in S, limit:const Limit in T) -> Rank
    where [const owner T, const owner S]
```

For `CrossComparable[Parcel,Limit]`, the two types are fixed before checking the operation. Rank names Ordering. The implementation can satisfy the procedure ceiling. Pairing declarations simply by their ordinal would associate the parcel with T. Pairing argument roles produces the required result. The [one-owner variant](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/SameOwner.cod) requires both inputs in S. A call on two objects in the same store cannot establish that this implementation will work for two different stores.

**First distinction.** At a call, the compiler can bind L and R to the same actual. When checking the declared requirement, it must keep the freedom to supply distinct actuals. Test the shared-store call first, then the split-store call, then reverse the order. Check the definitions even with no calls.

**Second distinction.** The signature the author invokes gives positional slots and public labels. A private implementation's binder order cannot silently change that interface. For a call through a requirement, compare mapping the explicitly supplied L and R through the established correspondence with using the implementation's declaration order. Repeat through a renamed selection. At an independently exposed concrete declaration the labels come from that declaration. A rename of the operation never renames a parameter.

### A repeated owner in an ordinary function

The ordinary [pair](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/argument-defaults/Loans.cod#L11) has a different promise. Both arguments deliberately share L.

```cod
return pair(first -> b, advance(first, last) -> a)
```

In [SharedLoan](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/argument-defaults/SharedLoan.cod#L22), b selects the original target. Preparing a changes that target from 17 to 41 and selects the one holding 31. The calculation is 31 × 100 + 41 = 3141. A premature bits copy would give 3117. Move just the target of b to another store while keeping a's two inputs together. The call must fail even though the two targets have the same element type. Repeat with an independent-owner candidate beside the shared one and change their declaration order. Check which candidate is eligible before considering any ranking.

The installed checked booter accepts Aliased and rejects SameOwner at its implementation. The [direct client](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/Direct.cod) uses ParcelOrder and gives 41, 42 and 43. It does not exercise a labeled call through Aliased. Keep that stronger test separate.

## A reader with fresh owners

In the [private reader](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Forward.cod) the bound receiver lives in g before either parsing session exists.

```cod
action read:[
    view Context[S,P,N] -> Parsed[S,N]
    where [const owner S, owner P, owner N]
] with Parsing in g = receiver
```

A context borrows source bytes in S, scratch session and diagnostic in P and a writable tree in N. A fresh result borrows the source and tree and copies two offsets. Its lifetime can extend past the end of P. Use the same signature for the ordinary procedure, direct receiver call, stored action, imported relay and generic consumer.

| Invocation | S | P | N | Expected observation |
| --- | --- | --- | --- | --- |
| First | bytes | parsing | arena | First interval [0,1) |
| Second | s2 | p2 | n2 | Second interval [0,1) |
| Third | s2 | parsing | arena | First cursor advances to 2, second stays at 1 |

To repeat the independent third-call check, use two bytes of value 52 for the second source in Forward. Insert these lines after the second call and before changing the second tree.

```cod
view third := context(other, parsing.session, parsing.issue, span)
view end := read(third) where [arena -> N, s2 -> S, parsing -> P]
assert end.first == 1 && end.past == 2
assert answer.first == 0 && answer.past == 1 && second.past == 1
assert answer.root.past == 2 && second.root.past == 1
(other[1:UInt64] <- 71:UInt8):void
assert end.source[1:UInt64] == 71:UInt8 && answer.source[0:UInt64] == 52:UInt8
```

Update the final assertion about `answer.root.past` to expect 2. The independent review observed those values. Supplying `p2 -> P` for the third call disagreed with the actual context and failed. The [independent lifetime caller](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Independent.cod) separately closes each P before examining its result.

The reusable contract relates the two result roles to the first and third roles of Context. The first call's actual owners cannot become part of that contract. Check a receiver returning `Parsed[N,S]` with the original inputs. Check another receiver that always uses the original arena. Both should fail as implementations of the displayed signature, even if a particular test uses the same actual for S and N.

## A candidate rule for scoped matching

1. **Identify the declarations.** Resolve names in the selected interpretation of the fused program. Keep the public spelling for diagnostics and the canonical declaration for equality. Preserve distinct nominal types even when their layouts match.
2. **Separate the scopes.** Keep parameters fixed by the surrounding application distinct from the callable's invocation parameters. Give every invocation fresh substitutions. When proving a callable implements a requirement, treat the required roles as independently variable except for the equalities it actually states.
3. **Establish correspondence.** Map explicit arguments to the exposed slots. Compare formal positions, receiver applications, type arguments and known owner relationships. A second occurrence of the same parameter checks the established binding. A failed candidate leaves no binding in another candidate. Test reordering the methods and the imports independently.
4. **Check the direction of use.** Check argument reception, access, owner authority, lifetime, callable kind and checked obligations against the established correspondence. A method can use less authority than its caller has. A stronger demand needs its own justification. Retain the written role on every access when different roles share an actual.
5. **Check results and publish the guarantee.** Apply the same correspondence to declared results. Check each delivery, including through a field write and an imported return. A desired call-site result cannot choose an overload. A header that deliberately promises less limits what a subsequent consumer can assume. Keep the information for ordinary checking, completion analysis and emission consistent.

These are semantic dependencies. An implementation can gather independent facts in a different order. In particular, the caller can present a declared result contract when checking a supplied callable. That differs from inferring a winning overloaded method from a receiving variable.

### What if a binder has no ordinary input?

Consider two niladic parser actions that return a source interval and a tree. There is no Context parameter to establish the roles. A nested [view symbol](../spec/Calls.md#borrowing-a-lexical-record) can supply a different record with fresh actual owners on each invocation. Its declaration's local S and N do not identify the invocation's S and N by spelling.

Compare three choices in cases where permissions alone cannot distinguish the roles.

| Source of correspondence | Useful case | Discriminating failure |
| --- | --- | --- |
| Public slot positions | A caller explicitly supplies both actuals | A privately reordered binder list cannot silently remap a known input relationship |
| Checked evidence from a symbol use | The implementation returns exactly the installed source and root | Change only the source under a nested installation and keep a stale explicit source |
| Explicit adaptation when correspondence is ambiguous | Two indistinguishable free roles have no independent mapping | A compiler guessing between the roles may accept a result whose owners are exchanged |

For a niladic wrapper that installs nothing, decide whether the invocation requirements can carry these equations across an imported boundary. Check both inferred and explicit calls. Do not try permutations until a desired result happens to fit. Preserve [family-wide symbol checks](../spec/Calls.md#incoming-bindings-and-checked-departures) and the original receiver's fixed owner.

## Authority, reception and lifetime

Suppose a producer allocates in N while its continuation only reads the completed node. Exact equality of permission declarations would exclude this pair. Compare checking each child against a common invocation that has authority in N. Keep the consumer's path nonallocating. Reverse which child allocates and verify that a readonly outer promise cannot conceal either allocation. The [construction rules](../spec/Storage.md#owner-qualified-construction) still require a qualifying path and a real grant. An occurrence of N in the spelling of a returned view alone establishes neither.

In a call of the composite produced by `x >>= k`, prepare the intermediate result destinations in that invocation. Receive x once. Pass the initialized slots to k under ordinary argument rules. For a fresh view, k can borrow the record synchronously. It can return a loan to a surviving target in N if permitted. Reject a loan to the intermediate lexical slots. Test a failing producer, cleanup failure and a continuation that allocates enough to move N. Keep owner identity and access through that move.

| Body of the composite invocation | When does k enter? | Can k borrow the intermediate slots? |
| --- | --- | --- |
| `return k(intermediate)` | While this invocation is live | Yes, if ordinary reception allows it |
| `effect return k(intermediate)` | Only after cleanup and retirement | No, if the call depends on those departing slots |
| `effect return k(value)` with independent prepared bits | After retirement if cleanup preserves the transfer | The bits have already been prepared |

The original caller supplies the logical final result destination. Ordinary return can forward it while preserving the wrapper's live scope and pending completion. With [explicit tail transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer), the wrapper selects the call and prepares its arguments, then leaves. A surviving call runs in the restored context with the same destination. The original caller need not resume to dispatch it. Replacing the pending transfer or leaving a residual cleanup failure suppresses entry. No second result buffer or particular machine calling convention follows from this description.

In [SharedOwner](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/tail-transfer/SharedOwner.cod) the relay can retire. Both prepared loans refer to a target owned by its caller. The callee grows the backing through the allocating role, writes 41 and reads 41 through the nonallocating role. Change only the lifetime of the required storage to end with the relay and the transfer must fail.

## What would change the proposal?

* If owner correspondence through a public requirement depends on the implementation's declaration order, retain a concrete counterexample before choosing a rule for private permutations.
* If a stored specialization accepts only the actuals seen at its first call, compare the open contract before publication, after selection and after replacement. Check the actual lowered receiver and result owner independently.
* If checking the ordinary caller needs a parser-specific exception, reduce the disagreement to a smaller ordinary signature. Also compare a planned [fixed-width fraction](FixedWidthFractions.md#family-dispatch-compatibility) with a layout-compatible nominal record. A future conversion should be considered by ordinary applicability rules after identity has been established. No fraction implementation is needed here.

The [progress record](https://github.com/e-wrks/cod-lang/issues/77) tracks separate decisions on structural pack syntax, the niladic choice protocol and symbol requirements. [Action capabilities](https://github.com/e-wrks/cod-lang/pull/72) and [constraint specificity](https://github.com/e-wrks/cod-lang/pull/74) are companion proposals.
