# Which generic parameters must agree?

**Design exploration for [#77](https://github.com/e-wrks/cod-lang/issues/77).** A caller wants to compare objects from two owners. Another wants to reuse a grammar on a second input. Both need the compiler to distinguish a relationship promised for every call from an accident of one call.

The [v0.4.0 release](https://github.com/e-wrks/cod-lang/releases/tag/v0.4.0) establishes [argument binding](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#argument-binding-and-defaults), [formal parameter packs](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#formal-parameter-packs) and [result delivery](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists). Use the working [call clauses](../spec/Calls.md#declaration-and-call-clauses) and [knowhow requirements](../spec/Calls.md#knowhow-constraints-and-free-operations) for the comparison. The action examples below are private research inputs. This chapter proposes tests and candidate rules.

Examples use the [working declaration syntax](../spec/Source.md#generic-clause-introducers) except for the two overloads reproduced in the selection controls below. The linked compiler trials and recorded locations refer to their original source revisions. No trial here establishes support for the newer spelling.

## A comparison with independent owners

The [published operation](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/Vocabulary.cod) has two independent roles.

```cod
knowhow CrossComparable[A,B] {
    proc cross_cmp(a:const A in L, b:const B in R) -> Ordering
        ∀[const owner L, const owner R]
}
```

The [aliased implementation](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/Aliased.cod) writes its own declarations in reverse order. Its argument positions still establish L ↔ S and R ↔ T.

```cod
func cross_cmp(parcel:const Parcel in S, limit:const Limit in T) -> Rank
    ∀[const owner T, const owner S]
```

For `CrossComparable[Parcel,Limit]`, the two types are fixed before checking the operation. Rank names Ordering. The implementation can satisfy the procedure ceiling. Pairing declarations simply by their ordinal would associate the parcel with T. Pairing argument roles produces the required result. The [one-owner variant](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/SameOwner.cod) requires both inputs in S. A call on two objects in the same store cannot establish that this implementation will work for two different stores.

**First distinction.** At a call, the compiler can bind L and R to the same actual. When checking the declared requirement, it must keep the freedom to supply distinct actuals. Test the shared-store call first, then the split-store call, then reverse the order. Check the definitions even with no calls.

**Second distinction.** The signature the author invokes gives positional slots and public labels. A private implementation's binder order cannot silently change that interface. For a call through a requirement, compare mapping the explicitly supplied L and R through the established correspondence with using the implementation's declaration order. Repeat through a renamed selection. At an independently exposed concrete declaration the labels come from that declaration. A rename of the operation never renames a parameter.

### What may the checker solve?

Follow [`compare_pair(shipping.parcel, warehouse.limit)`](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Both.cod#L27) into [`relation(a,b)`](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Infer.cod). The caller fixes the targets. Matching the formal inputs against them gives A ↦ Parcel, B ↦ Limit, U ↦ shipping and V ↦ warehouse. Applying that substitution instantiates the relay. Name resolution identifies Relative with the selected CrossComparable and relation with its cross_cmp. Constraint resolution must still supply the operation. [Generic calls and implementations](https://github.com/e-wrks/cod-lang/blob/ae9b61ecb8939acba95f95d553457a84fd7d4e83/docs/Glossary.md#generic-calls-and-implementations)

For implementation checking let C(X,Y) stand for the fixed operation contract with the parcel in X and the limit in Y. In this notation the following two lists bind in order.

| Contract | After α-renaming in order |
| --- | --- |
| Required `∀L.∀R.C(L,R)` | `∀X.∀Y.C(X,Y)` |
| Offered `∀T.∀S.C(S,T)` | `∀X.∀Y.C(Y,X)` |

The ordered contracts are not α-equivalent. Keep L and R rigid and solve for the implementation's flexible roles by use. The correspondence `?S = L`, `?T = R` gives the private list `[R,L]` for public `[L,R]`. This binder permutation preserves both ordinary operands in order. It describes the proof without requiring a wrapper. With only S, solving `?S = L` leaves an unsupported equation `L = R`. Making all three variables flexible would find a unifier and admit an implementation that fails on the split call.

This is the distinction between instantiating one call and checking a general promise. Opening the required binders with fresh rigid parameters is analogous to [skolemization in polymorphic subsumption](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/putting.pdf#page=18). The analogy leaves the compiler algorithm open. Check access, callable kind, lifetime and result dependencies separately.

The [test vocabulary](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-2/knowhow/Vocabulary.cod) declares its own heads. Only a head declaring the [ordering reduction](https://github.com/e-wrks/cod-lang/blob/ae9b61ecb8939acba95f95d553457a84fd7d4e83/spec/libraries/Ordering.md#relations-between-the-four-heads) redirects `CrossComparable[T,T]` to `Comparable[T]`. The repeated T checks type identity. Sharing a store proves no such identity, and two objects of the same type can still have different owners.

### A repeated owner in an ordinary function

The ordinary [pair](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/argument-defaults/Loans.cod#L11) has a different promise. Both arguments deliberately share L.

```cod
return pair(first -> b, advance(first, last) -> a)
```

In [SharedLoan](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/argument-defaults/SharedLoan.cod#L22), b selects the original target. Preparing a changes that target from 17 to 41 and selects the one holding 31. The calculation is 31 × 100 + 41 = 3141. A premature bits copy would give 3117. Move just the target of b to another store while keeping a's two inputs together. The call must fail even though the two targets have the same element type. Repeat with an independent-owner candidate beside the shared one and change their declaration order. Check which candidate is eligible before considering any ranking.

The installed checked booter accepts Aliased and rejects SameOwner at its implementation. The [direct client](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-2/knowhow/Direct.cod) uses ParcelOrder and gives 41, 42 and 43. It does not exercise a labeled call through Aliased. Keep that stronger test separate.

### Which declaration gives a call its labels?

The [private comparison at 7bc0ded](https://github.com/e-wrks/cod-seed/tree/7bc0dededd1d16708b58d69c5a3d9b540f622690/workloads/level-3/scoped-unification#public-correspondence) tested the [original proposal](https://github.com/e-wrks/cod-lang/blob/95f67e2/design/ParameterUnification.md). In the [generic relay](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Infer.cod), U owns the parcel and V owns the limit. Through the requirement, inference, `where [U,V]` and `where [V -> R,U -> L]` all gave 41, 42 and 43 on both shared and split stores, with either implementation.

An independent replay changed only the requirement's binder order to R then L. The positional clause now needed `[V,U]`. Both `[U -> L,V -> R]` and the partial `[U -> L]` still worked. In a separate edit, naming the public parcel role T and the limit role S required `[U -> T,V -> S]` even though the implementation used those spellings for the opposite roles. The exposed declaration determines the call slots. Uses in the corresponding inputs relate those slots to private roles. Direct calls to the operation outside the relay still hit a compiler limit with explicit owners.

### Two operands and four public slots

The [first driver](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/check.py#L199-L218) varied the clause **inside** compare_pair. The [client](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Both.cod#L20-L32) inferred the arguments of compare_pair itself. The [second driver](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-3/explicit-call-admission/check.py#L177-L208) varied that outer clause while holding the inner call fixed. Compare the [predictions at 55ce912](https://github.com/e-wrks/cod-lang/blob/55ce912/design/ParameterUnification.md#two-operands-and-four-public-slots) from the working [declaration and call clauses](../spec/Calls.md#declaration-and-call-clauses) with the observations below.

```cod
export func compare_pair(a:const A in U, b:const B in V) -> Ordering
    ∀[A, B, Relative[A,B], const owner U, const owner V] {
    return relation(a, b) where [U,V]
}
```

At the outer call the public slots are A, B, U and V. The requirement `Relative[A,B]` consumes no slot. It applies the [head](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-2/knowhow/Vocabulary.cod#L8-L11) to the relay's A and B. Its operation exposes L and R. There `[U,V]` supplies the two actual owners in order. These are separate applications in one fused program.

For `compare_pair(shipping.parcel, warehouse.limit)` both private builds, 7bc0ded and 31922d9, gave the [same outcomes](https://github.com/e-wrks/cod-seed/tree/31922d9/workloads/level-3/explicit-call-admission#two-operands-and-four-public-slots) with either implementation.

| Outer clause | Observed with A, B, U, V in that order |
| --- | --- |
| `where [Parcel,Limit,shipping,warehouse]` | 41, 42 and 43 with all four arguments supplied. |
| `where [warehouse -> V,shipping -> U]` | 41, 42 and 43 with both types inferred. |
| `where [Parcel,Limit,warehouse -> V]` | 41, 42 and 43 with U inferred from the parcel. |
| `where [shipping,warehouse]` | Unsupported type argument. The first slots take types. A precise kind diagnostic remains unverified. |
| `where [shipping -> L,warehouse -> R]` | Code 9. Those labels belong to the inner requirement. |
| `where [Parcel,Parcel,shipping,warehouse]` | Code 2. The limit's nominal type disagrees even though each owner matches its operand. |
| `where [Parcel,Limit,warehouse,shipping]` | Code 5. The owners disagree even though both types match. |

Moving only U to the front changed the full positional form to `[shipping,Parcel,Limit,warehouse]`. The labeled owner pair and the inner `[U,V]` stayed valid. An independent check used the names Pack and Quota for Parcel and Limit and gave both calls explicit clauses. The split call accepted `[warehouse -> V,Quota -> B,shipping -> U,Pack -> A]` and the partial `[warehouse -> V,Pack -> A]` in both declaration orders. The shared call supplied shipping for both owners. Repeating shipping for V in the later split call failed there. Each call checks its own substitutions against the declared positions.

The [ordinary family comparison](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/compiler.patch#L784-L831) can recover owner positions from loans in its restricted profile. Two loan positions alone cannot express these four public slots. The generic relay already retained the ordered declarations. The [direct operation](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-2/knowhow/Direct.cod#L14) worked through inference but stopped at 14:77 with explicit positional owners. Both public and private labels reached a compiler limit. The relay costs an extra declaration.

## One selection rule in the module world

An auditor calls `fee` on two amounts and a tier. Another caller selects the same family as `charge`. Given the same effective family, arguments and requirements, both callers must obtain the same method, substitutions and result contract. If a call is invalid, both must reject it for the same reason. The diagnostic can identify the spelling used at each site as well as the canonical definition.

1. **Resolve the name.** A [module world](../docs/Glossary.md#module-world-and-tls-world) supplies the selected interpretation. Under [v0.4.0 public selectors](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Modules.md#public-selectors), `using` retains the selected source interpretation and `import` grants extension rights in the receiving interpretation. A real extension, override or visibility difference can change the available methods. An alias preserves the defining identity.
2. **Check the effective family.** Apply [argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#argument-binding-and-defaults) and the working [call clauses](../spec/Calls.md#declaration-and-call-clauses) to each potential candidate. Use its public slots and the mapping of actual operands to its formals. A rejected candidate contributes no substitutions to another. Arity can exclude a method when the signature rules permit it. Even one remaining method must satisfy the call. Only applicable methods participate in ranking.
3. **Preserve the decision.** The [fused world](AheadOfTimeExecutionPreparation.md#type-interpretation-and-generic-contracts) retains the selected interpretations for the program. Prepare arguments once in written order for the selected call. Preserve its owners, access, result and checked exits. Check [incoming symbols](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#incoming-bindings-and-checked-departures) across the visible family after accounting for local installations.

Where a declaration was written, the path by which it became visible and the compiler's choice of storage for the facts give no further selection rule. The following comparisons describe how to reproduce compiler behavior. All predictions use the same rules above.

The following two fee overloads retain the historical declaration spelling `where […]` for replay against the pinned builds. Use `∀[…]` on a new declaration. The explicit arguments at the calls retain `where […]` in both versions.

### When an inapplicable overload changes a call

An auditor combines 17 in red and 31 in blue. Import the second [fee method](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Fees.cod#L4-L6) alone as charge. Use the [audit caller](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Audit.cod) with just x and z and an exact UInt64 tier.

```cod
charge(x,z,1:UInt64) where [red -> L,blue -> U]
```

The method computes 17 × 100 + 31 = 1731. Add the following overload, first before the method and then after it.

```cod
export func fee(a:const UInt64 in R, b:const UInt64 in R, tier:bool) -> UInt64 where [const owner R] {
    return a + b
}
```

The new method requires a Boolean tier and one owner for both loans. Neither condition holds. It also exposes neither L nor U. The same UInt64 method should remain applicable throughout.

| Form | Independently observed at 7bc0ded |
| --- | --- |
| Declare charge beside its caller, or infer owners for the renamed fee | 1731 |
| Select the UInt64 method alone as charge, explicit owners | Stops at 9:56 in the reduced caller |
| Same selection with `z -> b,x -> a,1:UInt64 -> tier` and explicit owners | Code 2 at 9:52 |
| Either explicit form with the Boolean method in either position | 1731 |
| Reverse the supplied owners in the two-method family | Rejected |

The single imported method already stopped on the installed checked booter. At 7bc0ded the [family path](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/compiler.patch#L408-L442) published owner positions and labels at the first corresponding loan and [checked explicit clauses before ranking](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/compiler.patch#L840-L875). The single method lost those labels. The [private follow-up at 31922d9](https://github.com/e-wrks/cod-seed/tree/31922d9b49c468887932c269ede8bb372d46f810/workloads/level-3/explicit-call-admission#why-1731-disappeared) shared publication and checked the clause against the argument mapping. Both ordinary argument orders now gave 1731 with or without the Boolean method. A second rename through `export from` worked. The separate `export import` edit stopped during import even with inference.

Hold the exposed declaration, operand facts and family obligations fixed. Each candidate must get the same owner equations and explicit argument checks whether considered alone or beside a known inapplicable method. Preserve rejection of unknown, repeated, conflicting and unconsumed arguments.

As a positive control for a real change in applicability, retain the [original two numeric tiers](https://github.com/e-wrks/cod-seed/tree/7bc0ded/workloads/level-3/scoped-unification#which-method-runs). With shared inputs 17 and 43 and an exact UInt8 tier, inference gives 60. Naming L and U excludes the shared method and gives 1743. Removing the tier from both declarations hit the duplicate-signature diagnostic. The [later owner decision](https://github.com/e-wrks/cod-lang/blob/040feaa7aa440c7b9cc8b3c1cb22622f9e7662c9/design/CapabilitySelection.md#when-actual-owners-coincide) gives the expected behavior without the tier.

The [procedure variant](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-3/explicit-call-admission/check.py#L128-L149) used `@rate` only in the Boolean method. The numeric call still required a supply. Installing 59 gave 1731. Moving the read into the selected method gave 1759. Thus the family can require a symbol even when the selected method never reads it.

### What does selecting by arity establish?

Keep [Run.cod](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-3/explicit-call-admission/Run.cod) unchanged. Insert only this overload before or after the original [Fees.cod](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-3/explicit-call-admission/Fees.cod) method.

```cod
export func fee(ref flat:UInt64 in Q) -> UInt64 where [const owner Q] { return flat }
```

Calling it on x alone gave 17. It cannot receive three arguments. Independent review found the same boundary on both private builds. For the labeled form use `z -> b,x -> a,1:UInt64 -> tier`.

| Three ordinary arguments | Declare charge beside the call | Select fee as charge with `using` |
| --- | --- | --- |
| Positional, inferred owners | 1731 | 1731 |
| Positional, explicit owners | 1731 | Unchecked clause rejected at 9:56 |
| Labeled, inferred or explicit owners | Parameter-default profile limit | 1731 |

Change only the unary target to `flat:const UInt64`. Every valid three-argument form gave 1731. Both declarations use `const owner Q`, which denies allocation through Q. The first permits writing the target. [Target access and allocation authority](../spec/Storage.md#owner-qualified-construction) are independent.

The unary method's `return flat` prepares independent UInt64 bits in the [caller's logical result destination](https://github.com/e-wrks/cod-lang/blob/v0.4.0/design/ConstructionAndAcquisition.md#caller-provided-result-destinations). Q identifies the input target. No output loan or additional owner binder follows from that return. The three-input call never enters this body.

### Where the compiler decisions diverge

The [earlier test driver](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-3/explicit-call-admission/check.py#L52-L59) sometimes replaces the selection with a fresh declaration named charge. This compares equivalent signatures but changes the defining identity. A stronger control keeps the actual family fixed.

In the [private build at 31922d9](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-3/explicit-call-admission/build.sh#L18-L29), the representation of the family still decides which obligations the assembled `OperandChecking.cod` checks.

* `check_fixed_value_families` [marks a family for selection by arity](https://github.com/e-wrks/cod-seed/blob/31922d9/booter/cod/semantics/OperandChecking.cod#L8255-L8276) when the writable loan puts it outside the fixed value profile and its arities are distinct.
* `check_direct_call` [requires the fixed profile](https://github.com/e-wrks/cod-seed/blob/31922d9/booter/cod/semantics/OperandChecking.cod#L11787-L11802) before mapping labeled arguments in this family. It can stop even with no explicit clause. Its positional call selects by count and goes on to check explicit owners.
* `check_imported_value_call` [maps the labeled arguments but skips checking the positional clause](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-3/explicit-call-admission/compiler.patch#L97-L121) when selecting by count. The final guard correctly rejects the unchecked clause.

### Checking one family through two spellings

**Proposed comparison.** Define fee once in Fees.cod. Have one caller in that module use `fee` and another use `using "./Fees.cod" fee as charge`. Run both in the same program on the same two loans. Keep both overloads visible and the same effective interpretation. Compare these calls, then exchange the written argument order at the two sites.

```cod
fee(x,z,1:UInt64) where [red -> L,blue -> U]
charge(z -> b,x -> a,1:UInt64 -> tier) where [blue -> U,red -> L]
```

Both should give 1731. Exchange the owners at just one call. That call must reject the mismatch while the other retains its valid selection. Repeat with inference, the unary method in either position, and the readonly edit. Check the unary call itself on a writable target and keep the numeric and symbol controls above. For a genuine change of interpretation, compare the base family with one extended by a permitted, applicable method. Only the enriched interpretation gains that candidate.

The implementation question is how to supply one overload-selection algorithm with the effective signatures. Compare reading existing facts through accessors with preparing common records as the family is assembled. Keep spelling and locations for diagnostics. Keep any differences in how facts are retrieved outside eligibility, ranking and ambiguity decisions. A fast path for a singleton or distinct arities must still perform the applicable checks. Preserve the final guard and trace the chosen method and operand mapping through execution. [Review and controls](https://github.com/e-wrks/cod-lang/issues/77)

### How can labels change the winning method?

In [Conflict.cod](https://github.com/e-wrks/cod-seed/blob/31922d9/workloads/level-2/argument-defaults/Conflict.cod), exchange just the second method's parameter names. Keep the types in place.

```cod
func price(a:UInt32, b:UInt64, c:UInt64 { 7:UInt64 }) -> UInt64 { return 1:UInt64 }
func price(b:UInt64, a:UInt32) -> UInt64 { return 2:UInt64 }
```

For positional 7 and 8 of type UInt32, each candidate accepts one operand exactly and widens the other. Their preferences cross. Label 7 as a and 8 as b. Now each candidate accepts 7 exactly and widens 8, in either written order. Only now can fewer defaults decide. A comparison by declaration position would miss this change. [Argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#argument-binding-and-defaults)

The [installed checked booter](https://github.com/e-wrks/cod-seed/commit/1259b0c55853a4838c57dacbc60ad5883f509dd4) agreed in both declaration orders during checking, provider generation and hosting. With the original labels all three calls were ambiguous. After the edit the positional call stayed ambiguous and both labeled orders gave 2. Replace the second body with `return (a:UInt64) * 100:UInt64 + b` to observe the mapping. With one family, `price(7:UInt32 -> a, 8:UInt32 -> b)` and its alias `charge(8:UInt32 -> b, 7:UInt32 -> a)` both gave 708. Removing just the labels at charge restored ambiguity there. This is a baseline for the [private comparison](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7805715543).

## A reader with fresh owners

In the proposed signatures below, `Parsing` is a [declared cap](https://github.com/e-wrks/cod-lang/blob/4d66362117c28760f29685544f34bcd9c045976e/spec/Calls.md#cap-declarations-and-parameters) with the permitted incoming symbols for the reader. The assertion `with Parsing` introduces no parameter and supplies no operation by itself. A reader's cap, its receiver owner and the owner of each delivered tree are independent. Earlier executable inputs retain their historical declarations.

In the [private reader](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Forward.cod) the bound receiver lives in g before either parsing session exists.

```cod
action read:[
    view Context[S,P,N] -> Parsed[S,N]
    ∀[const owner S, owner P, owner N]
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

The [later local action](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Third.cod) repeated the third call without the earlier restricted identity helper. [After](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/After.cod) retained the source and tree loans after scratch closed. In the [two-root comparison](https://github.com/e-wrks/cod-lang/blob/e898577/design/ActionReceiverConstraints.md#replacing-a-reader-before-the-first-call), both loans had the same readonly Tree type. The local action worked with one arena and then with two in either order. Exchanging only the implementation's result dependencies and targets failed at binding even without a call. Exchanging both result contracts worked. The action field declaration alone still stopped at 18:5. This separates the local result check from the open storage question.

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

For a niladic wrapper that installs nothing, decide whether its public invocation requirements can carry these equations through forwarding. Check both inferred and explicit calls. Do not try permutations until a desired result happens to fit. Preserve [family-wide symbol checks](../spec/Calls.md#incoming-bindings-and-checked-departures) and the original receiver's fixed owner.

## When the result chooses its owner

In [`cached <|> fresh`](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7809194075), a cache hit returns the first tree. After an empty rejection the fallback returns the second tree. A client wants to inspect the selected tree even when the cache and the current parse live in different regions. Giving the caller an invocation argument N would let it request a particular result owner before the choice runs.

Isolate the successful deliveries in an ordinary procedure. The flag stands for the outcome of the cache probe. These are proposed examples of [bounded existential owners](../spec/ResultsAndCleanup.md#bounded-existential-owners).

```cod
data Tree { ptr next:Tree, atom:UInt64 }
view Roots[owner X, owner Y] {
    const ref before:const Tree in X,
    const ref after:const Tree in Y,
}

proc select(useCache:bool, view pair:Roots[X,Y])
    -> [const owner N within (X,Y)] ref const Tree in N
    ∀[const owner X, const owner Y] {
    if (useCache) { return pair.before }
    return pair.after
}
```

The argument establishes X and Y. The first return supplies X for N, the second supplies Y. A third return from an unrelated owner fails unless it can prove membership. Reject `select(flag, pair) where [red -> N]` at N. The [ordinary call clause](../spec/Calls.md#declaration-and-call-clauses) can still supply X and Y.

### When an owner name is already in scope

Consider two calls with independent flags. A consumer of the two trees requires a common owner.

```cod
func sameAtom(a:const Tree in O, b:const Tree in O) -> bool ∀[const owner O] {
    return a.atom == b.atom
}

proc compare(first:bool, second:bool, view pair:Roots[X,Y]) -> bool
    ∀[const owner X, const owner Y] {
    const ref a:const Tree in N1 = select(first, pair)
    const ref b:const Tree in N2 = select(second, pair)
    if (N1 is N2) {
        const ref c:const Tree in N1 = b
        return sameAtom(a, c)
    }
    return false
}
```

Inside the branch, the proof permits both the binding of c under the established N1 and a direct call of `sameAtom(a, b)`. Equivalently, end with `return N1 is N2 && sameAtom(a, b)`, or return false early on `N1 is not N2`. Before the test, `sameAtom(a, a)` is admissible. The two independent calls alone give no proof of the [repeated owner](../spec/Storage.md#binding-access-and-placement) for `sameAtom(a, b)`.

**Working decision.** An owner binding keeps one identity. Evidence that two identities coincide can depend on control flow. Consider this rejected edit to the body of compare.

```cod
const ref a:const Tree in N1 = select(first, pair)
const ref b:const Tree in N1 = select(second, pair)
return N1 is X
```

Let X be red, Y be blue and the flags be true and false. The first delivery then selects red and the second selects blue. The same bounds also permit two selections of red. [Reject the second binding](#diagnosing-a-repeated-owner) even if the final test is removed.

| Second binding under N1 | Evidence | Result |
| --- | --- | --- |
| `const ref b:const Tree in N1 = a` | Reference binding preserves the selected target and owner. | Accept. |
| Another call with independent flags and the same bound | The calls can select different owners. | Reject at the second binding. |
| Another call when X and Y are provably equal | The bound admits only one actual owner. | Accept. |
| Binding c from b inside the equality guard above | The guard proves that b belongs to N1 on this path. | Accept. |

**Why reject at the binding?** We considered letting unrelated selections share a name when their bounds match, then disabling owner tests while that name could refer to multiple identities. Adding b would invalidate a previously valid test on N1 even if the test only concerned a. The author and checker would need to track when tests become unavailable and when they become usable again across branches, loops, scope exits and cleanup. The readers here gain only the ability to reuse a spelling. Omission and separate names cover the independent cases. A correlated result can still use one binder for several components. Revisit the alternative if a concrete caller needs to share a bound and those forms impose a material cost.

The reverse distinction also matters. Put two different trees in red. Then `N1 is N2` holds for either pair of choices while `a is b` fails if the selections differ. Growing the backing between selections must preserve both observations. With different owners, equal offsets cannot establish owner identity. The implementation must retain enough evidence to resolve the selected target after movement.

#### Diagnosing a repeated owner

**Missing evidence.** In the rejected edit above, the two flags are independent. Both calls have the same bound. Either outcome of an owner comparison is possible. The [diagnostic](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner) points to the rejected binding first, then to the one that established N1.

```text
Cannot prove that the tree returned here belongs to N1.

2 | const ref b:const Tree in N1 = select(second, pair)
  |                        ^^^^^
1 | const ref a:const Tree in N1 = select(first, pair)
  |                        -----
    N1 is already bound to the owner of the tree selected here.

Each call may independently select a tree in X or Y. If X and Y differ,
the first call could select X and the second Y. N1 must keep one identity.

If the trees may have different owners, omit 'in N1' on b.
If an operation needs a shared owner, receive b with 'in N2' and test
'N1 is N2' before using the two trees together.
```

**Proven conflict.** Return to the two independent bindings in `compare`. Try the binding of c on the opposite path.

```cod
if (N1 is not N2) {
    const ref c:const Tree in N1 = b
}
```

Point to `in N1` on c and cite the guard. For example, “The tree referenced by b belongs to N2. The guard proves that N2 differs from N1 here. Bind c on the path where N1 is N2.” The positive branch in `compare` already shows the valid form. Different owner names alone would supply no such proof.

### Refining the lifetime guarantee

Let X outlive Y. Until the caller knows which target it received, every use needs both candidate owners to be live. The shorter live range limits the loan. With overlapping lifetimes take their intersection. The following wrapper can promise X even when the choice can return a loan from Y.

```cod
proc preferLongLived(useCache:bool, view pair:Roots[X,Y])
    -> ref const Tree in X ∀[const owner X, const owner Y] {
    const ref a:const Tree in N = select(useCache, pair)
    if (N is X) return a
    return pair.before
}
```

Removing the guard and always returning a fails when Y can differ from X. A proof obtained while both loans are valid lets the caller use the X result past the retirement of Y, subject to the target's own validity. An unchecked loan cannot be kept past that point just to discover its owner later.

For a correlated result, `[const owner N within (X,Y)] Roots[N,N]` preserves evidence that the two targets share an owner. A delivery with before in X and after in Y needs proof of X = Y. With `[const owner L within (X,Y), const owner R within (X,Y)] Roots[L,R]` that delivery is admissible without the proof. A subsequent call requiring one owner needs the equality again.

### Applying the result to niladic choice

The [earlier comparison](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7809194075) assumed the consumer needed one externally established owner. Retain that comparison for a caller promising a result in X. When the caller can accept either owner, try publishing the bounded result instead. With both trees in red, expect either target in red. With red and blue, expect the selected owner on each success. If both branches return the first component, preserve the stronger result in X. An empty rejection delivers no result. Keep the ordinary commitment, exception, hint and cleanup rules.

The [private adapter](https://github.com/e-wrks/cod-seed/blob/f0687eaa17aaf78cdb4a9dc103f7dea69a98c93b/workloads/level-3/action-invocation-and-dispatch/invocation/Bridge.cod#L48-L67) returns a scalar from the niladic leaf. Its surrounding procedure constructs the borrowed result. The proposed loan through choice still needs a comparison. Check how an effective [view installation](../spec/Calls.md#borrowing-a-lexical-record) establishes X and Y across shadowing and restoration. A symbol declaration's own binders remain local to it. Decide separately whether to infer a bounded result for choice or require an explicit result contract.

This proposal extends [H-417](RegionalOwnership.md#pointer-variables-and-owner-generic-parameters) at an explicit result boundary. The [released reception rule](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists) preserves the actual owner. Here the consumer learns a bound on its identity. The [existing result-bound region](ConstructionAndAcquisition.md#result-bound-owners-and-ordinary-liveness) additionally delivers an owning component. The caller of select acquires no release obligation.

## Carrying an owner set through a reader

The proposed signatures use [#82](https://github.com/e-wrks/cod-lang/pull/82). Write `∀[…]` or `forall […]` for generic declarations and `where […]` for explicit call arguments. Earlier compiler observations retain their pinned inputs.

The [private adapter](https://github.com/e-wrks/cod-seed/blob/f0687eaa17aaf78cdb4a9dc103f7dea69a98c93b/workloads/level-3/action-invocation-and-dispatch/invocation/Bridge.cod#L55-L67) calls a niladic parser for a scalar and builds a view around an independently supplied tree. Let the reader deliver the tree itself. The wrapper still knows the owner B of the input bytes. It needs the reader's whole bound to describe the root in its new result.

Use the adapter's Tree with first and past offsets and the [four-component Parsed view](https://github.com/e-wrks/cod-lang/blob/b39dc5055f821b1993e49d88b861a5574538b61a/design/ActionReceiverConstraints.md#one-grammar-fresh-owners-on-each-call). Assume the parser boundary is installed for these bytes. The examples combine the [owner set proposal](../spec/Calls.md#owner-set-parameters) with the separate [action capability experiment](https://github.com/e-wrks/cod-lang/pull/72). They omit checked departures.

```cod
∃[owner set S] proc parse(bytes:const SourceBytes in B,
    action read:[-> [const owner N within S] ref const Tree in N]
        with Parsing in G)
    -> [const owner R within S] Parsed[B,R]
    ∀[const owner B, const owner G] {
    const ref t = read()
    return { bytes -> source, t -> root, t.first -> first, t.past -> past }
}
```

Let input belong to src. Choose ready readers a, b and c in g that guarantee a tree in X, Y and Z respectively. Keep the three tree owners distinct and supply construction authority in g. Give each independent run fresh parser state.

```cod
action ab = a <|> b
action abc = ab <|> c
view one := parse(input, a)
view two := parse(input, ab) where [src, g]
view three := parse(input, abc)
```

| Reader | S established for parse | Successful delivery |
| --- | --- | --- |
| a | The singleton containing X | The root belongs to X. |
| ab | X and Y | A cache hit can supply X. An empty rejection followed by success can supply Y. |
| abc | X, Y and Z | A success from c can supply Z. Forwarding into a result limited to `(X,Y)` would fail. |

Mutate the chosen tree's past offset through a writable alias. A later read of `three.root.past` should see the new value while `three.past` keeps its delivered value. Replacing `t -> root` with a tree in an unrelated owner must fail at that component without membership evidence. Using S directly in `ref const Tree in S` must fail even for a singleton. To name the selected actual owner in the helper, receive with `const ref t:const Tree in N1 = read()`.

An explicit `within (X,Y)` can describe a two-owner case. A helper forwarding an entire result A unchanged can preserve a larger bound. Here the change from a tree loan to Parsed needs the bound separately. [Comparison without a set parameter](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7812508379)

### Choosing a reader once

The parser chooses a reader at construction and saves it. Both readers can lend several different trees. Each reader promises one fixed tree owner. The [scope of H](../spec/ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader) lets the caller compare two trees even when the choice of reader is hidden.

```cod
proc pick(first:bool,
    action a:[-> ref const Tree in A] with Parsing in G,
    action b:[-> ref const Tree in B] with Parsing in G)
    -> [const owner H within (A,B)] action[-> ref const Tree in H] with Parsing in G
    ∀[const owner A, const owner B, const owner G] {
    if (first) { return a }
    return b
}
```

The return of a establishes H from A. The other return establishes H from B. Call that one hidden identity X. No new spelling for naming X is needed to use the guarantee.

```cod
action saved = pick(flag, cached, fresh)
const ref x = saved()
const ref y = saved()
return sameAtom(x, y)
```

With live loans the [shared-owner consumer](#when-an-owner-name-is-already-in-scope) accepts. Distinct trees in red with atoms 41 and 43 give false. If both atoms are 41 the result is true, even though the targets still differ.

Change the published result to `-> action[-> [const owner H within (A,B)] ref const Tree in H] with Parsing in G`. A cache hit can now lend from red and a later miss can lead to a loan from blue. Reject the unguarded call when sharing is unproved, even if today's implementation always chooses one reader at construction. Receiving the first loan in X cannot establish X for the second. Receive the loans independently and [test identity](#when-an-owner-name-is-already-in-scope) if the caller wants a comparison conditional on sharing.

Another client must pass the selected reader on with a **known input owner**. Give the factory an explicit overload.

```cod
proc pick(first:bool,
    action a:[-> ref const Tree in O] with Parsing in G,
    action b:[-> ref const Tree in O] with Parsing in G)
    -> action[-> ref const Tree in O] with Parsing in G
    ∀[const owner O, const owner G] {
    if (first) { return a }
    return b
}
```

Both input promises must establish the same O. With that proof the [shared pattern wins](../spec/Calls.md#specificity-of-input-owner-equalities). Without it only the independent pattern applies. Requesting an exact result cannot select the overload. The cost is one extra declaration and a second checked body. Revisit automatic recovery if real factories repeatedly need to duplicate this work. No proof from a private body may silently strengthen a wider public contract.

### Which owner pattern is more specific?

The [input equality rule](../spec/Calls.md#specificity-of-input-owner-equalities) gives `pick` a unique winner because every pair that satisfies the shared overload also satisfies the independent one. A pair in different owners distinguishes the converse. More inputs can give two incomparable patterns.

| Patterns | Only the first matches | Only the second matches | All owners proved equal |
| --- | --- | --- | --- |
| `(X,X,Y)` and `(X,Y,Y)` | red, red, blue | red, blue, blue | Ambiguous unless a stricter method such as `(O,O,O)` wins |
| `(A,A,A,B)` and `(C,D,E,E)` | red, red, red, blue | red, blue, blue, blue | Ambiguous even though the first pattern uses fewer owner parameters |

Each split disproves one implication. Adding a fully independent method leaves the two best candidates tied. If the public guarantee is the same and the author intends to choose behavior by actual identity, one method with independent owners and explicit `is` branches can handle the overlap. In `pick`, the caller needs the static guarantee before invoking the result, so the shared-owner overload still matters.

### Union at choice

For the [Alternative comparison](https://github.com/e-wrks/cod-lang/blob/4d66362117c28760f29685544f34bcd9c045976e/spec/libraries/Monad.md#choice-and-sequencing-in-the-trial), try one owner set for both readonly producers. Read the signature as a requirement inside `Alternative[cap M]`. The enclosing head binds M. The method still has just T and G as explicit slots. Keep the receiver owner G fixed when constructing the composite.

```cod
∃[owner set S] proc (<|>)(
    action lhs:[-> [const owner L within S] ref const T in L] with M in G,
    action rhs:[-> [const owner R within S] ref const T in R] with M in G)
    -> action[-> [const owner N within S] ref const T in N] with M in G
    ∀[T, owner G]
```

**Which operation binds each name?** The prefix declares S for the whole operation. Both input contracts contribute to it at call checking. L and R belong to the respective child results. Constructing the composite selects no tree. Its invocation binds N on each success.

For `ab <|> c`, ab contributes X and Y, and c contributes Z. The least set covering both contributions contains X, Y and Z. Each reader can deliver under that common result contract. The returned action must preserve the bound for `parse(input, abc)`. A consumer requiring every root in X or Y must reject abc. A consumer admitting X, Y and Z can use it. An individual reception can still establish a narrower fact.

For `ab <|> (b <|> c)`, Y occurs twice but contributes one identity. For `ab <|> ab`, each call can still select X or Y. Two independent results need the [usual identity proof](#when-an-owner-name-is-already-in-scope). Union says nothing about the order of effects. Preserve left-first execution, commitment, hint merging, checked failures and cleanup.

If both readers guarantee X, the union proves that every successful result belongs to X. The [two-receipt comparison](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7817996479) tests one method through two transparent relays. It checks the loans after invocation. The [factory overload](#choosing-a-reader-once) publishes an exact reader contract at construction. A union alone cannot recover [correlations between two output components](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7810904306) from independent bounds.

**Why before proc?** The [first declaration](https://github.com/e-wrks/cod-lang/blob/3a82fb4e0fef8641d431d3c0aee4682e9ab16b27/spec/Calls.md#owner-set-parameters) gave S a public argument slot. A prefix on one input would privilege that operand. The [outer result qualifier](https://github.com/e-wrks/cod-lang/blob/4546ec1208f06a7b7b12dc7d12943982dd811b7e/spec/Calls.md#owner-set-parameters) required S to scope backwards into the inputs. With `[owner set S] proc`, the declaration precedes every use. The [planned formatter](../docs/IdiomaticsGuideline.md#formatting-owner-set-declarations) supplies the optional ∃. The [actual owner binders](../spec/ResultsAndCleanup.md#declaring-the-result) retain their result-only scope.

| Independent call | Proposed check |
| --- | --- |
| `(<\|>)(a, ab) where [Tree, g]` | Supply T and G. Collect X and Y in S. |
| `(<\|>)(ab -> rhs, a -> lhs) where [g -> G]` | The same formal mapping gives the same bounds. |
| `(<\|>)(a, ab) where [X -> S]` | Reject the label S even when a guarantees X. |
| `(<\|>)(a, ab) where [Tree, g, X]` | Reject the extra argument X. |
| `parse(input, ab) where [(X,Y) -> S]` | Reject the old attempt to supply a set. Only B and G have slots. |

**Direction of inference.** A reader with bound `(X,Y)` contributes both owners in `within S`. In `within (S | X)`, both `(Y)` and `(X,Y)` would work. Choosing the smaller one for distinct owners would require subtraction. With two unknown sets in `within (S | U)`, either set could account for Y. Keep collection limited to direct occurrences. Diagnose the missing direct source at the declaration. A receiving annotation cannot fill the gap.

### What if two inputs both mention S?

For a with exact X and ab with bound `(X,Y)`, both `a <|> ab` and `ab <|> a` collect X and Y. Requiring equal bounds would reject both. Taking the first bound and checking the other for inclusion [changes applicability on reversal](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7812996936). Merely finding some upper bound would also admit X, Y and Z, losing a valid forwarding guarantee. [Collecting the least bound](../spec/Calls.md#collecting-producer-bounds) avoids all three problems.

**Why keep independent sets?** Compare [sequencing](https://github.com/e-wrks/cod-lang/blob/4d66362117c28760f29685544f34bcd9c045976e/spec/libraries/Monad.md#choice-and-sequencing-in-the-trial) on the same readers. Both must succeed, but only the second supplies the result of `*>`. Here is the readonly-loan case at the already declared Parsing cap.

```cod
∃[owner set S, owner set U] proc (*>)(
    action lhs:[-> [const owner L within S] ref const T in L] with Parsing in G,
    action rhs:[-> [const owner R within U] ref const T in R] with Parsing in G)
    -> action[-> [const owner N within U] ref const T in N] with Parsing in G
    ∀[T, owner G]
```

| Expression | Possible successful tree owners | Why |
| --- | --- | --- |
| `ab <\|> c` | X, Y, Z | Either reader can deliver. |
| `ab *> c` | Z | Only c supplies the tree. |
| `ab <* c` | X, Y | Retain the tree from ab through c. |

Reusing S for both inputs and the result of `*>` would needlessly lose the guarantee that the tree belongs to Z. A consumer receiving it in Z distinguishes the two signatures. The two-set spelling of choice can still use `within (S | U)`. It gives the same bound as collecting one S. These are alternative declarations for comparison. Collection gives no preference in [overload selection](https://github.com/e-wrks/cod-lang/issues/73).

### Which two trees share an owner?

A parser returns the first and last tree of a match. Its client uses [sameAtom](#when-an-owner-name-is-already-in-scope) on the two trees. Use the [Roots view](#when-the-result-chooses-its-owner) with two readonly loans. A hit selects both trees from the cache in X. A miss selects both from the new parse in Y. First isolate successful delivery with a flag. Keep both owners fixed and live.

```cod
proc readPair(hit:bool, view cached:Roots[X,X], view fresh:Roots[Y,Y])
    -> [const owner N within (X,Y)] Roots[N,N]
    ∀[const owner X, const owner Y] {
    if (hit) {
        return { cached.before -> before, cached.after -> after }
    }
    return { fresh.before -> before, fresh.after -> after }
}
```

The [repeated N](../spec/ResultsAndCleanup.md#declaring-the-result) relates the two components of one result. An ordinary wrapper can forward that result with `return readPair(hit, cached, fresh)`. A second invocation makes a fresh selection.

```cod
view a := readPair(first, cached, fresh)
view b := readPair(second, cached, fresh)
val x <- sameAtom(a.before, a.after)
val y <- sameAtom(b.before, b.after)
```

Give the two distinct cached trees atoms 41 and 41, and the fresh trees 43 and 41. A hit followed by a miss gives true then false. Change only the first comparison to `sameAtom(a.before, b.after)`. Reject at the call without a proof of sharing. Both atoms can be 41 in different owners. Reversing the two calls must preserve each pair's own relationship.

The same distinction matters at a **producer**. A wrapper combining the beginning of the first match with the end of the second can promise independent owners.

```cod
proc span(first:bool, second:bool, view cached:Roots[X,X], view fresh:Roots[Y,Y])
    -> [const owner L within (X,Y), const owner R within (X,Y)] Roots[L,R]
    ∀[const owner X, const owner Y] {
    view a := readPair(first, cached, fresh)
    view b := readPair(second, cached, fresh)
    return { a.before -> before, b.after -> after }
}
```

Change only the result of span to the repeated N of readPair. Reject the second component even with no caller. Changing `b.after` to `a.after` repairs the proof. Both calls still take place. Conversely, publishing the independent result on readPair loses the client's proof even with the original body. The [crossed producer](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7810904306) can meet that same weaker promise.

For a client that requires **both** sharing and equal atoms, expose the two actual owners through the view formal. This client returns false for the hit followed by a miss even though both selected atoms are 41.

```cod
proc equalIfShared(view pair:Roots[U,V]) -> bool ∀[const owner U, const owner V] {
    if (U is not V) { return false }
    return sameAtom(pair.before, pair.after)
}
```

### Writing the common result at choice

For the [niladic choice comparison](https://github.com/e-wrks/cod-lang/blob/7040b37e1d2980fdef06c1729053a685fd92dfc7/spec/libraries/Monad.md#invocation-contracts-under-composition), let cache and parse be ready actions returning `Roots[X,X]` and `Roots[Y,Y]`. Give them the same declared Parsing cap, available Alternative evidence, receiver owner g and compatible exits. Assume the usual construction grant. Use two explicit result annotations with the same [structural result](https://github.com/e-wrks/cod-lang/blob/7040b37e1d2980fdef06c1729053a685fd92dfc7/spec/Calls.md#structural-parameters-for-an-invocation).

```cod
action left:[-> [const owner N within (X,Y)] Roots[N,N]] with Parsing in g = cache
action right:[-> [const owner N within (X,Y)] Roots[N,N]] with Parsing in g = parse
action read = left <|> right
view pair := read()
val equal <- sameAtom(pair.before, pair.after)
```

Each leaf can meet the written contract because it supplies both targets from one owner. No leaf runs during construction. A successful call opens N once for both components. Keep exact X if both leaves already promise `Roots[X,X]`. If one already publishes the shared bound, only the other exact leaf needs widening. With both already sharing the bound no adaptation is needed. An independent result from span cannot be strengthened this way without additional proof.

This tests an explicit common result. [Direct collection](../spec/Calls.md#collecting-producer-bounds) on a single readonly loan alone cannot establish a relationship inside a view. Revisit automatic inference across components if repeated annotations become costly or a valid caller cannot state the shared promise.

**Evidence for fixed live targets.** In the [private comparison](https://github.com/e-wrks/cod-seed/tree/e3ed96631dfcc259c344d1e1109dd03b1a13f6e5/workloads/level-3/paired-results#from-one-result-to-two), forwarding preserved the pair's shared owner. Publishing independent binders lost that proof even before changing the implementation. A hit and a miss gave true then false. The saved pairs read 41,47 and 53,41 after writes and backing movement. In the [publication control](https://github.com/e-wrks/cod-seed/blob/e3ed96631dfcc259c344d1e1109dd03b1a13f6e5/workloads/level-3/paired-results/Publication.inc), failure during the second delivery withheld the result even when the wrapper would have used only the first pair.

For this caller, keep the explicit result. [Two, one and zero written adaptations](https://github.com/e-wrks/cod-seed/tree/e3ed96631dfcc259c344d1e1109dd03b1a13f6e5/workloads/level-3/paired-results#ready-niladic-leaves) produced identical lowered code for the same targets. The [measured object text](https://github.com/e-wrks/cod-seed/tree/e3ed96631dfcc259c344d1e1109dd03b1a13f6e5/workloads/level-3/paired-results#measured-costs-and-first-limits) was 19,813 bytes in each case. The separate checker admitted the bounded declarations. The closed program selected a scalar arm and delivered a view of already available targets. A hidden reader supplying new targets would still need to carry both loans, their actual owners and the promised relationship through cleanup. The comparison establishes neither general native transport nor a cost for that path.

### When a cache miss creates the loan target

A parser can reuse a cached tree or build a new one in the same store. Two misses can produce equal atoms at different targets. The [closed comparison](https://github.com/e-wrks/cod-seed/tree/165f6e988cf269a24db6fc7865476200ab5cb7b2/workloads/level-3/singleton-choice#costs-and-first-missing-evidence) had both targets before the first call. Isolate what a single [bounded result](../spec/ResultsAndCleanup.md#bounded-existential-owners) must deliver when only the caches exist at that point.

Reuse [Tree](#when-the-result-chooses-its-owner) and [sameAtom](#when-an-owner-name-is-already-in-scope). The flags stand for the source selection and cache lookup. The writable inputs establish X and Y. The caller supplies [allocation authority](../spec/Storage.md#owner-qualified-construction) in each actual owner. Each miss builds a leaf without installing it in the cache.

```cod
proc leaf(hit:bool, ref cached:Tree in O) -> ref const Tree in O ∀[owner O] {
    if (hit) { return cached }
    const ref fresh = make Tree in O {
        next = null
        atom <- cached.atom
    }
    return fresh
}

proc lookup(useLeft:bool, hit:bool, ref left:Tree in X, ref right:Tree in Y)
    -> [const owner N within (X,Y)] ref const Tree in N ∀[owner X, owner Y] {
    if (useLeft) { return leaf(hit, left) }
    return leaf(hit, right)
}
```

Start with two distinct cached trees, both holding 41. Call lookup twice on the left and force a miss each time.

```cod
const ref a:const Tree in N1 = lookup(true, false, left, right)
const ref again = a
const ref b:const Tree in N2 = lookup(true, false, left, right)
left.atom <- 53:UInt64
right.atom <- 59:UInt64
val equal <- N1 is N2 && sameAtom(a, b)
```

Expect `equal` and `a is again` to be true and `a is b` to be false. Binding `again` performs no lookup. Keep all owners live and repeat the observations after [backing movement](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Regions.md#graph-edges-and-backing-movement). Vary the flags independently.

| First and second selections | Same owner | Same target | Atoms after the writes |
| --- | --- | --- | --- |
| Left miss, left miss | Yes | No | 41, 41 |
| Left hit, left hit | Yes | Yes | 53, 53 |
| Left hit, left miss | Yes | No | 53, 41 |
| Left hit, right hit in one store | Yes | No | 53, 59 |
| Left miss, right miss in separate stores | No | No | 41, 41 |

One fixed target per branch would conflate the first row's two misses even if the branch records the hit flag. Comparing role names would miss the shared owner in the fourth row. In the last row even identical offsets in separate stores identify different trees. A selector for X or Y plus the returned locator can suffice if the selector resolves to the actual live owner. The example prescribes no particular layout.

Keep the [proof at reception](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner) independent of the body. With X and Y unconstrained, reusing N1 on the second lookup fails even for two identical calls. A separate N2 and the guard above suffice. Changing only leaf to `const owner O` removes permission to allocate. The readonly result also grants no write access. In a cleanup control, insert `defer { fresh.atom <- 43:UInt64 }` before `return fresh`. A successful miss now reads 43. A cleanup failure that prevents normal delivery must leave the caller without a new loan.

## Authority, reception and lifetime

Suppose a producer allocates in N while its continuation only reads the completed node. Exact equality of permission declarations would exclude this pair. Compare checking each child against a common invocation that has authority in N. Keep the consumer's path nonallocating. Reverse which child allocates and verify that a readonly outer promise cannot conceal either allocation. The [construction rules](../spec/Storage.md#owner-qualified-construction) still require a qualifying path and a real grant. An occurrence of N in the spelling of a returned view alone establishes neither.

In [Pipeline](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Pipeline.cod), the public inspection contract required authority in Nodes. A separate writable target justified that role. The implementation declared `const owner N` and read the result. Both private declaration orders gave 43. Weakening only the caller failed. Weakening the public requirement too succeeded. These were two ordinary calls. The [private comparison](https://github.com/e-wrks/cod-seed/tree/7bc0ded/workloads/level-3/scoped-unification#scope-and-cost) held at most three owner pairs per comparison. It leaves a generic bind and a general representation open.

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
