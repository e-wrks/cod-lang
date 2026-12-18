<a id="selecting-composition-by-declared-capabilities"></a>

# Selecting composition by declared knowhow requirements

**Design experiment** · [Question #73](https://github.com/e-wrks/cod-lang/issues/73) · [Proposed selection rule](../spec/Calls.md#proposed-specificity-for-declared-knowhow-constraints) · [Receiver experiment #72](https://github.com/e-wrks/cod-lang/pull/72)

The proposed signatures use [#82](https://github.com/e-wrks/cod-lang/pull/82). Write `∀[…]` or `forall […]` for generic declarations and `where […]` for explicit call arguments. Earlier compiler observations retain their pinned inputs.

## What can the next call rely on?

An author extracts two fragments of a grammar and combines them.

```cod
action left = p <|> q
action right = q <|> r
action rule = left <|> right
```

The author wants to know just one signature, written here as mathematical shorthand.

```text
(<|>)    Parser[T] → Parser[T] → Parser[T]
```

Here T denotes a result type. In the [trial syntax](#selection-with-a-single-computation-family) M names the cap, `Parser[M]` requires its operation evidence and T belongs to the action signature. Fix a common semantic result T and compatible input, run and grammar ownership. A successful construction must produce another parser of T with both children's required supplies and possible departures accounted for. In particular, the third line must work with the **results** of the first two. This is [closure under composition](../docs/Glossary.md#closed-under-composition). It permits different receiver types on the two sides. It does not require currying, a shared object layout or a promise that every parser succeeds.

On `ab`, p tries `ab` followed by `!` and rewinds on failure, q expects `m`, and r expects `a` followed by `r`. Give every choice its own checkpoint and diagnostic merge on invocation.

| Expression | Leaf visits | Final cursor | Expected token and byte |
| --- | ---: | ---: | --- |
| `(p <\|> q) <\|> r` | 3 | 1 | `r` at 1 |
| `p <\|> (q <\|> r)` | 3 | 1 | `!` at 2 |
| `left <\|> right` as above | 4 | 1 | `r` at 1 |

Preserve each row after naming its subexpressions. Regrouping changes the diagnostic, so associativity under these observations fails. A compiler cannot flatten the tree on the strength of closure alone.

The [receiver trial](https://github.com/e-wrks/cod-seed/blob/c339295/workloads/level-3/action-receivers/README.md#what-authors-still-pay) used four concrete factories for two receiver types. Adding a mapped operand required another pairing to keep those four. The trial worked with a local `choose` family. The next test requires **one imported operation** that accepts a new receiver without the application writing another overload for each sibling.

## Which inputs justify a specialization?

First isolate overload selection without actions. A scanner checks a seal against a manifest. In one client the two types have a seal-specific equality implementation. A second client also selects an ordering under an alias. Both call `route(reader.scan, ledger.seal)`.

```cod
using "./Equality.cod" CrossEq
using "ordering" CrossComparable

export func route(a:const A in L, b:const B in R) -> UInt64
    ∀[A, B, CrossEq[A,B], const owner L, const owner R] {
    return 1:UInt64
}

export func route(a:const A in L, b:const B in R) -> UInt64
    ∀[A, B, CrossEq[A,B], CrossComparable[A,B], const owner L, const owner R] {
    return 3:UInt64
}
```

The constant bodies expose which method ran without demanding an operation in the body. E denotes this library's `CrossEq[A,B]`, C denotes `CrossComparable[A,B]` and D denotes `CrossComparable[B,A]`. The [seal equality head](https://github.com/e-wrks/cod-seed/blob/61a41fc/workloads/level-2/knowhow/seals/Equality.cod) is independent of the ordering library's equality derivation.

| Visible evidence | Methods offered | Proposed selection | What it tests |
| --- | --- | --- | --- |
| E | E, EC | E | C is absent. |
| E, C | E, EC | EC | Eligibility alone leaves a tie. |
| E, C | E, C | Ambiguous | Both apply and neither contains the other. |
| E, C | E, C, EC | EC | The joint method dominates both. |
| E, C, D | E, CD | Ambiguous | A larger set can be incomparable. |

The [22-case driver](https://github.com/e-wrks/cod-effects/blob/a1e4a3d/papers/examples/CapabilitySelection.sh) separates the observed baseline from these predictions. Run the same comparisons on conditional implementations of a single head, with real forwarded operations as well as markers. Change import order, reverse the declarations and hide one implementation behind a private import. A second head with the same spelling must remain unrelated. A missing prerequisite and competing best implementations need distinct diagnostics.

### Which changes can affect the choice?

Declare the route family once. At two calls in the same program expose the same family, E and C evidence, and operand types. Spell the family `route` at one use and select it as `classify` with `using` at the other. With E and EC offered, both calls should choose EC. With just E and C offered separately, both should report ambiguity. Trace the same canonical methods and proofs through both spellings. Report the name the caller wrote and the defining identity.

Now give only one interpretation the applicable EC method through a permitted extension. That interpretation should choose EC while the unchanged E and C pair remains ambiguous. Resolve the [module selections](../spec/Modules.md#public-selectors) before comparing the methods. The fused world preserves each decision. Reusing a decision just because the family name or identity matches would lose this distinction.

The [ordinary fee caller](https://github.com/e-wrks/cod-lang/blob/ba6f5ca/design/ParameterUnification.md#one-selection-rule-in-the-module-world) exposes the converse failure. How the compiler retrieved a signature changed which owner checks ran. Establish a common applicability and selection rule before extending it with constraint specificity. Keep the difference between an unavailable implementation and incomplete compiler evidence visible.

### Why compare declared sets?

The [v0.4.0 rule](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Calls.md#argument-binding-and-defaults) rejects identical positional signatures. The experiment permits a narrow exception for distinct declared constraints. It can express a general method with no requirements, a method requiring E, and a method requiring both E and C. An unrelated C method needs an explicit joint case if both specializations should coexist without ambiguity.

* **Eligibility alone** keeps evidence out of specificity. Authors must split the family or arrange disjoint cases to choose EC over E.
* **Counting** chooses CD over E without establishing seal equality. Counting solver steps would also make selection depend on how an implementation was obtained.
* **Declared set inclusion** handles EC versus E with a local comparison of signatures. It deliberately leaves E versus CD unresolved.
* **Logical implication** might compare more sets, but needs a stable account of conditional implementations, ordinary overrides and changing interpretations. Compare a real extra selection it enables before adding that search.

Under the [working relations](../spec/Calls.md#knowhow-relations), `SealMatch[T,T]` always reduces to `SameSeal[T]` in the worked example. Requiring both adds no strength. With independent binders A and B, the pattern does not force that reduction. Requiring both `SealMatch[A,B]` and `SameSeal[A]` adds a requirement to the declaration even if a particular caller gives A and B the same type.

As a control, vary a written label, an unused default, the result destination, a symbol set or the order of proofs without changing the inputs. None can establish a stronger set of declared knowhow requirements. Preserve ordinary preference for a more specific operand and ordinary ambiguity for crossed preferences. A selected body that fails an effect check cannot fall back to another method.

### When the actual types coincide

In a separate family, route two scans with serial 17 from different plants. Use the [scanner declarations and relations](https://github.com/e-wrks/cod-lang/blob/5fde2e3d727fc4ca69844b30dc2b1ef594bea69a/docs/IdiomaticCoD.md#declare-a-relation-in-your-own-library) with the heads and operations visible. The tens digit identifies the method. The units digit records the actual result of `accepts`.

```cod
export proc route(a:const A in L, b:const B in R) -> UInt64
    ∀[A, B, SealMatch[A,B], const owner L, const owner R] {
    if (accepts(a,b)) { return 11:UInt64 }
    return 10:UInt64
}

export proc route(a:const A in L, b:const B in R) -> UInt64
    ∀[A, B, SealMatch[A,B], SameSeal[A], const owner L, const owner R] {
    if (accepts(a,b)) { return 31:UInt64 }
    return 30:UInt64
}
```

Both actuals in `route(left, right)` have type Scan. For **applicability**, reduce `SealMatch[Scan,Scan]` to `SameSeal[Scan]`. The same evidence can satisfy both demands of the second method. For [specificity](../spec/Calls.md#proposed-specificity-for-declared-knowhow-constraints), A and B remain independent in the declarations. Only the second method requires SameSeal on the left for every admissible pair. With only HasSerial available, the fallback compares serials and gives **31**. Add an ordinary SameSeal that also compares plants. Expect **30**. Changing the implementation changes the match while preserving the selected method.

| Change to this family | Expected outcome in the comparison |
| --- | --- |
| Add method 5 requiring `SealMatch[A,B]` and `SameSeal[B]` | Ambiguous between 3 and 5 on the two scans. Method 1 cannot resolve the overlap. |
| Also add method 7 requiring the match and both SameSeal applications | Select 7. Expect 71 with the serial fallback and 70 with the ordinary plant check. |
| Keep all four methods and compare a Scan to a distinct Manifest with a direct, successful match | With SameSeal on neither type, just Scan, just Manifest or both, expect 11, 31, 51 or 71 respectively. |
| Start again with methods 1 and 3. Use one declared T for both input types and remove the spare binder | Reject duplicate fixed signatures even unused. The declaration itself forces the reduction. |

Repeat through a rename of the same family and in both declaration orders. An implementation that compares the substituted proof sets would collapse four distinct declarations on the first call. A declaration check that always keeps the written heads distinct would miss the duplicate in the last row. Keep this experiment separate from [varying input owner equalities](#when-actual-owners-coincide).

### What must a reused proof establish?

Change only the scanner library. Remove the fallback and declare `SameSeal[T] ∀[HasSerial[T]]`. Keep the diagonal reduction of `SealMatch[T,T]` and the ordinary plant-aware SameSeal implementation. Omit HasSerial for Scan. The first [private comparison](https://github.com/e-wrks/cod-seed/tree/4a9b25ca1c9ba88c5998b8dcccbbf80ed037fa75/workloads/level-3/constraint-specificity) let method 1 return 10 and emitted a provider. The SameSeal implementation alone could not justify this call.

Under the [applicability rule](../spec/Calls.md#proposed-specificity-for-declared-knowhow-constraints), require HasSerial even if the body returns a constant or a previous demand found the same implementation. Restore it and method 1 alone gives 10. Alongside method 1, give method 3 just one additional requirement, `HasSerial[A]`. On two scans, both methods now need that proof. Method 3 still wins and gives 30. Only its declaration requires HasSerial for arbitrary A and B. A distinct Manifest can use a direct binary match without reducing and without imposing that prerequisite on method 1.

The [corrected private booter](https://github.com/e-wrks/cod-seed/tree/9fb548494c1df4e1586af7ec5d8c6326daafd556/workloads/level-3/constraint-specificity#mandatory-evidence-after-reduction) rejected the missing evidence with a later independent diagnostic and no provider. The [coverage and limits](https://github.com/e-wrks/cod-seed/tree/9fb548494c1df4e1586af7ec5d8c6326daafd556/workloads/level-3/constraint-specificity#coverage-and-costs) concern ordinary type parameters. The trial used the historical fallback spelling. It did not verify cap parameters or general selection of an operation when two applications of the same head are in scope.

### Does the fallback change rank?

The [scanner library](https://github.com/e-wrks/cod-lang/blob/ae9b61ecb8939acba95f95d553457a84fd7d4e83/docs/IdiomaticCoD.md#declare-a-relation-in-your-own-library) declares `SameSeal[T] defaults via HasSerial[T]`. Compare two proposed `inspect` methods taking the same two scans of T under identical input contracts. One requires only SameSeal and returns 1. The other requires only HasSerial and returns 2.

| Evidence for the scan type | How SameSeal is satisfied | Predicted selection |
| --- | --- | --- |
| An ordinary SameSeal alone | Directly | 1 |
| HasSerial alone | By the fallback body | Ambiguous |
| Both ordinary implementations | Directly | Ambiguous |

With HasSerial alone, counting the fallback's prerequisite as part of the first signature would give it both requirements and make it win. Add an ordinary SameSeal without changing either declaration and that advantage disappears. Comparing declared requirements keeps both choices ambiguous. An explicit third method requiring both should win in the last two rows. This prediction belongs to the [specificity experiment](../spec/Calls.md#proposed-specificity-for-declared-knowhow-constraints). The [keyword decision](https://github.com/e-wrks/cod-lang/pull/79) changes no preference.

## What does Parser[T] stand for?

### Selection with a single computation family

In the [action proposal](https://github.com/e-wrks/cod-lang/blob/4d66362117c28760f29685544f34bcd9c045976e/spec/Calls.md#cap-declarations-and-parameters) the cap M stays fixed when a bind changes the receiver and the result. The head `Parser[cap M] ∀[Monad[M], Alternative[M]]` makes both prerequisites mandatory. The two prerequisite proofs alone cannot establish Parser.

Use the same action inputs and change only the requirement. The markers distinguish the selected methods without invoking either action. A cap has no value representation. The [earlier value-parameter control](https://github.com/e-wrks/cod-lang/blob/040feaa7aa440c7b9cc8b3c1cb22622f9e7662c9/design/CapabilitySelection.md#selection-with-a-single-computation-family) used ordinary types.

```cod
export proc inspect(action a:[-> bool] with M in G,
                    action b:[-> bool] with M in R) -> UInt64
    ∀[cap M, Monad[M], const owner G, const owner R] {
    return 41:UInt64
}
export proc inspect(action a:[-> bool] with M in G,
                    action b:[-> bool] with M in R) -> UInt64
    ∀[cap M, Parser[M], const owner G, const owner R] {
    return 71:UInt64
}
```

Infer M from the actions. With compatible TextParser actions and Parser evidence expect 71. Retain the same cap and only its Monad and Alternative evidence and expect 41. A Boolean value alone supplies neither the action nor its cap. Change one action to Ordinary and the common M fails. No expected result or symbol installation can repair that disagreement.

The first set contains only Monad. The second contains Parser, Monad and Alternative at the same M. The second wins with Parser evidence. With only Monad and Alternative, only the first applies. Writing the implied Monad beside Parser must make no difference. Test a further prerequisite through two paths, an alias and a different type argument. Reject a cycle or an incoherent proof. A condition needed by one implementation, such as a fallback through HasSerial, adds no rank.

The [earlier comparison](https://github.com/e-wrks/cod-seed/blob/e7ba8814/workloads/level-3/action-contracts/README.md#environment-and-ranking) left the literal sets ambiguous in both orders. With prerequisites expanded, a Policy holding 41 produced 71 or 42 as `@trace` changed from 30 to 1. Missing supply failed. Without Parser both rules gave 41. Python supplied the requirement sets and CoD selected the method. The [later native trial](https://github.com/e-wrks/cod-seed/tree/54bf281/workloads/level-3/generic-action-architecture#selection-audit) derived transitive prerequisites for the bounded unary cases. Keep that selection independent of the representation used for execution.

The [cap owns the environment ceiling](https://github.com/e-wrks/cod-lang/blob/4d66362117c28760f29685544f34bcd9c045976e/spec/Calls.md#head-prerequisites-and-implementation-environments). Check each receiver against that ceiling. Operation bodies retain their ordinary inferred requirements. Neither the number of permitted symbols nor the choice of an implementation adds rank. The earlier implementation-level symbol list is a historical control. Adding a local installation cannot change the selected operation. A missing supply after selection must diagnose. Check the pre-2.0 union across the visible family, including an overload that will not run.

In [the previous trial](https://github.com/e-wrks/cod-lang/issues/71#issuecomment-7768411382), moving one abstract parent to the inline definition changed choice behavior. Test [separate method bodies](https://github.com/e-wrks/cod-lang/blob/91efb1e/spec/Storage.md#proposed-data-bodies-and-method-bodies) in both orders. Under [named instance dispatch](../spec/Calls.md#named-instance-dispatch), two requirements can already use a single concrete family. This leaves a separate question for a receiverless operation such as `Alternative::(<|>)`. Which operation evidence does the action promise? Neither the enclosing method body nor the C3 order for type-qualified calls answers it.

### Which operation must the image execute?

The [private compiler](https://github.com/e-wrks/cod-seed/tree/28ee9ae/workloads/level-3/fused-action-evidence#one-prepared-program) checked evidence from every participant. The [invocation trial at 67d54f2](https://github.com/e-wrks/cod-seed/tree/67d54f2/workloads/level-3/action-invocation-and-dispatch#which-implementation-runs) exercised two public promises on the same hidden receiver in one fused program. The original slots all selected locator 48 and invocation tag 1. Reversing the operands gave the following results.

| Operation demanded | First preference promised on x | Second preference promised on y |
| --- | ---: | ---: |
| Invoke x or y | 17 | 17 |
| Compose that selection with plain 43 | 17 | 43 |
| Put plain 43 first | 43 | 17 |

After forwarding and movement, a saved call still returned 17 and a fresh read of the replacement returned 31. Swapping just the two preference bodies in the [provider](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/dispatch/prepare.sh#L11-L19) reversed both composition rows and left the invocation row unchanged. A demand combining incompatible promises failed in both orders. An explicit family-only boundary retained invocation and lost the stronger operation evidence. Supplying an operation through the receiving interpretation after that boundary is a fresh demand.

The checked promise fixed the operation at each demand. The [native run](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/dispatch/observations.txt) retained invocation dispatch without an extra operation lookup. The [separate C model](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/dispatch/table.c) prices two representations if a distinction survives to runtime. [Durable](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/dispatch/Durable.cod#L16) stopped at construction at 16:24. Revisit additional storage when a caller must recover both distinct promises after reload. Preserve [graph identity rules](https://github.com/e-wrks/cod-lang/blob/2361ac9/spec/Regions.md#executable-identity-in-graph-nodes).

### When actual owners coincide

The [reader comparison](ParameterUnification.md#which-owner-pattern-is-more-specific) establishes the owner case. Hold that pattern fixed when testing the proposed ordering of knowhow requirements.

Remove the numeric tier from the [fee comparison](https://github.com/e-wrks/cod-lang/blob/5fde2e3d727fc4ca69844b30dc2b1ef594bea69a/design/ParameterUnification.md#when-an-inapplicable-overload-changes-a-call). The earlier compiler rejected the declarations as duplicates. Under the [owner decision](../spec/Calls.md#specificity-of-input-owner-equalities) both are eligible declarations.

```cod
func fee(a:const UInt64 in O, b:const UInt64 in O) -> UInt64 ∀[const owner O] {
    return a + b
}
func fee(a:const UInt64 in L, b:const UInt64 in R) -> UInt64
    ∀[const owner L, const owner R] {
    return a * 100:UInt64 + b
}
```

With inputs 17 and 43, `fee(x, y)` gives 60 when the call proves a common owner. When the relationship is unknown, the independent method alone applies and gives 1743, even if this execution happens to use one store. A branch proving `L is R` before the call can change applicability. Exchange declaration order and repeat through a rename of the same effective family. Neither change alters these results.

The [ordinary loan example](https://github.com/e-wrks/cod-lang/blob/5fde2e3d727fc4ca69844b30dc2b1ef594bea69a/design/ParameterUnification.md#a-repeated-owner-in-an-ordinary-function) also distinguishes a target from a copy of its bits. Keep the same argument mapping and preparation order through execution.

| Competing patterns | Splits admitting just one | All owners proved equal |
| --- | --- | --- |
| `(X,X,Y)` and `(X,Y,Y)` | red, red, blue and red, blue, blue respectively | Ambiguous. Adding `(O,O,O)` supplies a unique winner. |
| `(A,A,A,B)` and `(C,D,E,E)` | red, red, red, blue and red, blue, blue, blue respectively | Ambiguous. The first requires more equalities but lacks the equality of the last pair. |

Each split witnesses a failed implication. On the overlap, adding a fully independent method leaves both best candidates. If the result promises are identical and the intended behavior depends on actual sharing, the author can instead write one method. For the three inputs, make the overlap explicit.

```cod
func rate(a:const UInt64 in X, b:const UInt64 in Y, c:const UInt64 in Z)
    -> UInt64 ∀[const owner X, const owner Y, const owner Z] {
    if (X is Y && Y is Z) { return a + b + c }
    if (X is Y) { return a + b }
    if (Y is Z) { return b + c }
    return c
}
```

This implementation chooses its own behavior at runtime. Use it only when the caller intends that behavior even without a static proof. A factory such as `pick` can instead need a stronger **static** result when the two input readers promise the same owner. Give it a shared-owner overload that returns a reader whose loans belong to that input owner. A branch inside a method publishing a wider result cannot give its callers the stronger contract.

Keep [declared knowhow requirements](../spec/Calls.md#proposed-specificity-for-declared-knowhow-constraints) aligned when isolating the owner test. A shared pair requiring Monad and an independent pair requiring Parser change both dimensions. Neither comparison decides which should take priority. Revisit the combination with a caller that needs it.

### Earlier receiver comparisons

The table records the [receiver-only design](https://github.com/e-wrks/cod-lang/blob/161eac0d8d34ccb057af1a6a30311db651bc0dca/design/ActionReceiverConstraints.md) and its provisional `on` spelling. In these controls T is the semantic result, and L and R denote the two receivers. The new design uses M for the computation family, moving T to the operation. The [three host prototypes](https://github.com/e-wrks/cod-effects/issues/27#issuecomment-7763312822) preserve the distinctions in this table. Their host representations supply no native CoD lifetime proof.

| Design | Required evidence for L and R | How a result participates again | Decisive test |
| --- | --- | --- | --- |
| Nominal | `L <: Parser[T]` and `R <: Parser[T]` with required named members | A concrete choice or mapper publishes conformance. Try an action result promising `on Parser[T]`. | Hide two possible implementations behind the same public bound. Show how the next invocation reaches the required operations. |
| Knowhow | `Parses[L,T]` and `Parses[R,T]` supply the parser operations | Publish a concrete receiver and a conditional implementation for that choice when its children qualify. Repeat for mapping. | Admit an independently authored receiver through an adapter without a new parent. Determine which receiver details must cross the public boundary. |
| Both | A nominal `Parser[T]` promises the operations. A conditional implementation supplies `Parses[P,T]` for each `P <: Parser[T]`. | The same free family can use the bridge for a public nominal result and direct evidence for an external receiver. | Give one receiver both routes. Test duplicate paths, a deliberate override and incomparable implementations. Require one coherent selection. |

For example, in the knowhow design the parser library could require a free operation to run one parser under observation. An implementation must let the library distinguish rejection from a normal result, even when that result is false. In the nominal design the equivalent obligation could be a named member. In the combined design the free operation could delegate to that member. Exercise the operation through a generic consumer in each case, including a rejection after consuming input. A marker alone would test selection but leave the parser protocol unchecked.

A `knowhow` application is a constraint. It supplies no storage type or implicit receiver. The [named capability rule](../spec/Storage.md#named-library-capabilities) applies to standard named OO protocols. In the second design, describe precisely which obligations are free operations. Flag any need to replace a required named protocol as a separate design question.

For each design try a producer that returns either of two parser implementations based on input. Hide the concrete choice from an independently compiled consumer. A promise of invocation alone allows the consumer to call it. Record whether the consumer also has evidence for the parser operations. If a representation must be exposed, include its full public type and the changes needed to add a new leaf. A nominal promise still needs a way to call its operations with the available evidence.

### Where the operation lives

Keep the family and fixity of [`Alternative::(<|>)`](../spec/libraries/Monad.md#proposed-capabilities-for-composition) in `monad`. Compare the earlier requirement on `Alternative[L,R,T]` with the [single-parameter trial](https://github.com/e-wrks/cod-lang/blob/4d66362117c28760f29685544f34bcd9c045976e/spec/libraries/Monad.md#proposed-capabilities-for-composition). The latter checks the two actions at the same M and T while permitting different receiver types. Select and re-export the head and the short operation name under their [independent publication rules](../spec/Modules.md#selecting-knowhow-implementations). Check a generic relay using only the required signature. A private return type that happens to have a parser implementation cannot strengthen the published result.

Compare a common factory returning a concrete `Choice` whose invocation uses the selected policy. Keep any parser-specific dependency in `pcl`. Show how `monad` can declare its result without depending on that library. Account for the two field contracts, actual grammar owner, incoming symbols and departures omitted from the schematic `Choice` name. Try replacing a leaf with a mapped result of a different semantic type U, first against a parser of U, then against a parser of T. A successful map should permit further choice at U alone when T and U differ.

A Boolean-specific pattern could already outrank a generic one before comparing constraints. Preserve [released Boolean choice](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/libraries/Monad.md#operation-families) as a comparison. In the [new trial](https://github.com/e-wrks/cod-lang/blob/91efb1e/spec/libraries/Monad.md#choice-and-sequencing-in-the-trial), ordinary Boolean retry uses `either(p, q)`. Only Alternative supplies `(<|>)`. A parser accepting false stops. Loss of its evidence must diagnose at a subsequent choice.

## What would establish the result?

* Keep one operator import in the application. Exercise inline, named and signature-checked results, a renamed public factory, an ordinary relay and a call through the knowhow requirement. Add a separately authored parser and a mapper. Count any application changes outside the grammar itself.
* With the same invocation signature and `@print`, `either` visits 10 then 20 on a false first answer. A parser succeeding with false visits only 10. Check all four parser outcomes, both groupings, recovered hints, independent runs and a real exception. Keep the mapper's 2, 0 and 4 observations and the ordinary shipment results.
* Prepare both operands once in source order. A failed second preparation or refused reservation must leave no published choice. Rebind a source field and move the backing. An existing choice retains the original selection, and a fresh read uses the replacement. Reject expiry or insufficient authority.
* Preserve declaration and execution evidence independently. Record visible signatures, adapters, requirement proofs, retained type descriptions and specialization counts. Compare the costs of adding another leaf and hiding a receiver across all three designs. Keep negative and unsupported cases with their original call sites.

These trials decide whether the general selection rule helps and which parser guarantee is sufficient. They leave adoption of syntax, the public library surface and the [parser authoring assessment](https://github.com/e-wrks/cod-effects/issues/10) for review.
