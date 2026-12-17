# What an action must preserve for the next operator

**Private experiment** · [Language question #71](https://github.com/e-wrks/cod-lang/issues/71) · [Calls](../spec/Calls.md#proposed-capability-contracts-for-actions) · [Library signatures](../spec/libraries/Monad.md#proposed-capabilities-for-composition) · [Joint research question](https://github.com/e-wrks/cod-effects/issues/27)

The proposed signatures use [#82](https://github.com/e-wrks/cod-lang/pull/82). Write `∀[…]` or `forall […]` for generic declarations and `where […]` for explicit call arguments. Earlier compiler observations retain their pinned inputs.

## One grammar, fresh owners on each call

The [first choice trial](https://github.com/e-wrks/cod-seed/tree/75424c6/workloads/level-3/action-syntax-and-pcl) ran one imported choice at Boolean, integer and a nominal node index. The [node](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/cases/Tree.cod) is a branded integer. Returning the [whole three-field record](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/limits/Wide.cod) stopped at the receiver result. The [later reader](https://github.com/e-wrks/cod-seed/tree/67d54f2/workloads/level-3/action-invocation-and-dispatch#which-owner-supplies-a-result) delivered three independent fields and a six-word view in separate calls. The [imported choice](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/pcl/Alternative.cod) still used a one-word payload. These observations cover different paths.

Construct an expression grammar once in G. On a call, S owns the input, P owns the scratch session and N owns the surviving nodes. Consider the following [proposed signatures](../spec/Calls.md#owners-bound-at-action-invocation). SourceBytes and ParseSession come from pcl. Tree and NodeStore belong to the application.

```cod
view Context[owner S, owner P, owner N] {
    const ref source:const SourceBytes in S,
    const ref session:ParseSession in P,
    const ref nodes:NodeStore in N,
}
view Parsed[owner S, owner N] {
    const ref source:const SourceBytes in S,
    const ref root:const Tree in N,
    val first:UInt64,
    val past:UInt64,
}

proc read(view ctx:Context[S,P,N]) -> Parsed[S,N]
    ∀[const owner S, owner P, owner N];
```

Give a concrete receiver's call operator the same inputs, result and binders. Compare direct procedure and receiver calls with the following action use.

```cod
action parse:[
    view Context[S,P,N] -> Parsed[S,N]
    ∀[const owner S, owner P, owner N]
] with Parsing in G = reader

view first := parse(one)
view second := parse(two) where [s2 -> S, p2 -> P, n2 -> N]
```

Construct the action before either session exists. Bind the second context to s2, p2 and n2, distinct from the first run. Exchange the two sessions and reenter the action while the outer call is pending. A mismatch between n2 and the nodes in two must reject. With S and P sharing an actual, allocation through S still fails. Move backing while a result is pending. After P closes, read both the source interval in S and the selected tree in N. Neither the record passed as ctx nor its slots may escape.

| Comparison with the ordinary callable | Evidence to collect |
| --- | --- |
| Boolean, two-word ByteSpan and whole Tree | Deliver each field in order and check a failed later component leaves no partial result. |
| Readonly reference into an input owner | Preserve identity and observe mutation through another authorized alias. Reject stronger access. |
| Reference into an independent result owner | Establish owner and authority at the call. Reject a reference into dying scratch. |
| Mixed-owner view input and fresh result | Forward the caller's result through a wrapper. Check target and slot lifetimes independently. |
| Stored and imported versions of each | Repeat after rebinding and a move. Check the saved selection, the fresh read and a failed cleanup. |

### Which owner did the caller supply?

A grammar author selects a reader before starting a session. On one run the author wants to check just the tree destination. Take two actions exposing the same three roles in different declaration orders.

```cod
proc pick(useA:bool,
    action a:[view Context[S,P,N] -> Parsed[S,N]
              ∀[owner N, const owner S, owner P]] with Parsing in G,
    action b:[view Context[S,P,N] -> Parsed[S,N]
              ∀[owner N, owner P, const owner S]] with Parsing in G)
    ∀[const owner G] {
    if (useA) { return a }
    return b
}
```

Both readers agree on the names for the source S, scratch P and tree N. Their **public positions** differ. Let two use distinct owners s2, p2 and n2 for S, P and N. On a, `where [n2, s2]` binds s2 to S. On b it binds s2 to P, which conflicts with p2. A caller of pick must be able to check the call before learning which reader it receives.

The [factory author chooses the public order](../spec/Calls.md#public-binder-names-on-an-action-result). If both inputs publish N, S, P, infer that order. With the two orders above, require a written result even if the only client writes `chosen(two)`. An illustrative diagnostic uses line numbers within the example.

```text
1  Cannot infer the generic parameter order of the action returned by pick.
7  return a    The second generic argument binds S (source). The order is N, S, P.
8  return b    The second generic argument binds P (scratch). The order is N, P, S.
   Declare the returned action before pick’s outer ∀[const owner G].
   Choose the order callers should use in the action’s inner ∀ clause.
```

Either order can serve both implementations. Avoid a fix that silently chooses the first one. For an author who wants N, S, P, insert this result before the outer clause.

```cod
-> action[view Context[S,P,N] -> Parsed[S,N]
          ∀[owner N, const owner S, owner P]] with Parsing in G
```

Check each delivery against these rigid roles. The private order of a compatible implementation can differ. Try each call with a fresh second context.

```cod
action chosen = pick(useA, left, right) where [g]
view a := chosen(two)
view b := chosen(two) where [n2, s2]
view c := chosen(two) where [p2 -> P, n2 -> N, s2 -> S]
```

The positional g belongs to the factory. The ordinary argument two supplies the context. The second invocation checks N and S and infers P. The [ordinary matching rules](../spec/Calls.md#declaration-and-call-clauses) map the arguments to the same roles whichever reader pick returns.

| Independent edit | Expected with public order N, S, P |
| --- | --- |
| `chosen(two) where [n2]` | Check N and infer S and P. |
| `chosen(two) where [n2 -> N, s2]` | Accept the in-position label followed by the source owner. |
| `chosen(two) where [s2 -> S, n2]` | Reject n2 after the out-of-order label. |
| `chosen(two) where [n2, p2, s2]` | Reject p2 in the source position even when pick returns b. |
| `chosen(two) where [n2 -> N, n2 -> N]` | Reject the second binding for N. |
| `read(two) where [s2,p2,n2]` | Accept for the ordinary procedure declared above. |

A reader can expose a single owner even when it uses that role twice.

```cod
action inspect:[view Roots[L,L] -> UInt64 ∀[const owner L]] with Parsing in g = counter
val count <- inspect(together) where [red]
val again <- inspect(together) where [red -> L]
```

Here both [roots](#replacing-a-reader-before-the-first-call) belong to red. The fixed receiver owner g adds no invocation slot.

**Tradeoff.** The [label-only comparison for multiple binders](https://github.com/e-wrks/cod-lang/blob/00a86a70215c0b000d4412530a77717a910a2b26/design/ActionReceiverConstraints.md#which-owner-did-the-caller-supply) lets pick infer its result despite the two orders. It rejects even `[n2]`. Keeping a [shared prefix](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7807359445) would require carrying which positions are usable through relays and fields. Requiring one order at the producer costs a result annotation when the orders differ and gives every caller ordinary positional and labeled forms. Choosing the first return or the first occurrence in Context would expose an incidental order.

The [private trial](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7808545196) tests the earlier rule. Retain its positional rejections for comparison. The eight explicit reader calls inspected in the [invocation](https://github.com/e-wrks/cod-seed/tree/d5a1747/workloads/level-3/action-invocation-and-dispatch) and [scoped](https://github.com/e-wrks/cod-seed/tree/d5a1747/workloads/level-3/scoped-unification) examples at d5a1747 already used labels. Later comparisons covered [named factory results](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7810946796) and [fixed roles and forwarded diagnostics](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7817973291) within their private profiles. A general structural relay still needs verification.

## Forwarding the invocation contract

An application wants `keep(keep(parse))` before either session exists. A helper written for Context can repeat its declaration. An imported library should also accept a different application's reader without naming either Context or Parsed. The [private projection](https://github.com/e-wrks/cod-seed/tree/67d54f2/workloads/level-3/action-invocation-and-dispatch#how-much-can-a-relay-promise) recognized one identity body. The [earlier proposal](https://github.com/e-wrks/cod-lang/blob/91efb1e/design/ActionReceiverConstraints.md#forwarding-the-invocation-contract) remains a control.

Try [structural parameters](../spec/Calls.md#structural-parameters-for-an-invocation) in the same fused program. This provisional helper requires no Monad or parser operations.

```cod
export proc keep(action x:[P... -> A ∀[W...]] with M throwing X in G)
    -> action[P... -> A ∀[W...]] with M throwing X in G
    ∀[owners W..., P..., result A[W...], M, X, const owner G] {
    return x
}
```

For parse, W declares S, P and N. The helper's P pack contains one view formal. Its name is local to the helper and unrelated to the reader's scratch owner P. A is the fresh Parsed result using roles one and three. Each call of keep fixes this structure. Only a call of the returned action supplies actual invocation owners.

```cod
action saved = keep(keep(parse))
view first := saved(one)
view second := saved(two) where [n2 -> N, s2 -> S, p2 -> P]
```

Use the [two sessions](#one-grammar-fresh-owners-on-each-call) above. Repeat the second call separately with `where [s2, p2, n2]`. Both relays infer their actual parameters. Preserve the order S, P, N and the dependencies of `Parsed[S,N]` after each relay. When the client requires the original signature, keep the same input map and supply a reader publishing `Parsed[N,S]` instead. Reject that binding even if the first session uses a single store. A generic keep may forward the swapped signature faithfully. It cannot repair it for the client.

Also relay a niladic reader with no invocation parameters. Both packs are empty. A result owner [opened on each success](https://github.com/e-wrks/cod-lang/blob/58f9f70376008e571b7d6e6b83daba9cbdc81c38/design/ParameterUnification.md#choosing-a-reader-once) must stay inside that result. A fixed owner opened at action reception stays fixed. Neither adds a generic argument to the niladic call.

**Review boundary.** Spell the parameter kinds once in keep. The caller repeats no application types and writes no new arguments. Eliding kinds at the declaration would save part of one line. Revisit if a real relay needs repeated declarations away from the helper or cannot express a valid contract. Keep that convenience separate from proving the role correspondence.

### Replacing a reader before the first call

The [scoped field](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/limits/Store.cod) stopped at its declaration. A [saved concrete receiver](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Saved.cod) survived replacement and movement. Test an action field by storing the forwarded reader, saving a selection, replacing the field and invoking both through an import. Give the readers steps 1 and 7 on sufficiently long inputs. Each must advance a fresh cursor by its own step, including after G moves. Only the receiver and its selection live in G.

The [one-owner control](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7808783991) separates the field declaration limit from the result dependencies. Bind a single reader to two fields, one declaring N and one declaring D for the same role. Both must accept the same sole positional owner. Each must reject the other field’s label even when the execution target is shared.

To isolate the owner equation, let a comparison of two parse trees borrow an input pair and return a fresh pair of readonly root loans. Both roots have type Tree. Neither role allocates.

```cod
view Roots[owner L, owner R] {
    const ref before:const Tree in L,
    const ref after:const Tree in R,
}
data Comparison[owner G] {
    action select:[view Roots[L,R] -> Roots[L,R] ∀[const owner L, const owner R]]
        with Parsing in G,
}
```

Fix the field's public L and R by the input. An implementation taking `view Roots[U,V]` can return a fresh `Roots[U,V]` selecting the original roots in order. Change only the implementation to publish `Roots[V,U]` and exchange the two targets. Reject that replacement even in an unread field or when the first comparison uses one arena twice. At equal owner widths both results have the same layout, permissions and set of owners. Only the **ordered dependency of each result component** distinguishes the contracts. Two later calls on separate arenas in opposite orders expose any substitution retained from the first call. [Scoped comparison #77](https://github.com/e-wrks/cod-lang/issues/77) · [Ordinary comparison](https://github.com/e-wrks/cod-lang/blob/95f67e2/design/ParameterUnification.md#a-comparison-with-independent-owners)

### Which names can the factory publish?

Start with the same two readonly roots and keep the binder order fixed.

```cod
proc chooseRoots(useA:bool,
    action a:[view Roots[L,R] -> Roots[L,R]
              ∀[const owner L, const owner R]] with Parsing in G,
    action b:[view Roots[U,V] -> Roots[U,V]
              ∀[const owner U, const owner V]] with Parsing in G)
    ∀[const owner G] {
    if (useA) { return a }
    return b
}
```

The two invocation signatures are [α-equivalent](https://github.com/e-wrks/cod-lang/blob/70563b384791f9959614500c4b4faad4d1ff6fbb/docs/Glossary.md#binders-and-equations). Renaming L to U and R to V preserves the ordered bindings. The first root still has two competing public names. The [proposed inference rule](../spec/Calls.md#public-binder-names-on-an-action-result) requires the author to declare the result. Even one disagreement suffices. For a name conflict, point to both returns and explain the role, for example “The first root’s owner is called L in a and U in b. Declare the action result of chooseRoots to give this owner a public name.”

Keep the signature of a fixed. In each row b returns its input roles in the same order as it receives them. Compare the input positions first, then verify the result dependencies.

| Input and result of b | Binder order of b | Inference with positional calls |
| --- | --- | --- |
| `Roots[L,R]` | L, R | Infer L, R. |
| `Roots[U,V]` | U, V | Require a declaration for the competing names. |
| `Roots[L,V]` | L, V | Require a declaration for R versus V. |
| `Roots[L,R]` | R, L | Names agree by role. Require a declaration for the order. |
| `Roots[R,L]` | L, R | The written lists agree. The first role is L in a and R in b. Require a declaration. |

Reordering independent binders while preserving their uses requires a binder permutation beyond α-renaming. To accept both deliveries, insert the result before the factory’s outer `∀[const owner G]`.

```cod
-> action[view Roots[Before,After] -> Roots[Before,After]
          ∀[const owner Before, const owner After]] with Parsing in G
```

Let pair borrow from red and blue in that order. The proposed positional and labeled calls agree through a [transparent relay](#forwarding-the-invocation-contract).

```cod
action selected = keep(chooseRoots(useA, first, second))
view one := selected(pair) where [red, blue]
view two := selected(pair) where [blue -> After, red -> Before]
```

Check both deliveries even without a caller. If b still takes `Roots[U,V]` but returns `Roots[V,U]`, reject the second delivery even with this declared result or a shared test arena. Point to `return b` and the declared result. For example, “The returned action must borrow before from the first input owner Before. The action b supplies it from the second owner After.” Reordering the binders cannot repair that dependency.

In the [original Roots.cod](https://github.com/e-wrks/cod-lang/issues/77), the working proposal admits `inspect(back) where [b,a]` again under public L, R. Keep the [earlier comparison](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7808545196) with that clause rejected and `[b -> L,a -> R]` accepted.

**Why drop generated names?** In the [three-return comparison](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7808471474), numbering a pair early can make a generated label look like agreement with a third source. Gathering all sources first avoids that failure but still requires a numbering and collision policy. Requiring a declaration makes the disagreement local to the producer. A separate helper must establish its own result before a client can use it. The helper’s published names and positions then participate like any other source.

### What can a continuation keep?

For `x >>= k`, let x produce Parsed under an installed writable parser context. Establish N through the writable nodes component and the installer's allocation grant. The invocation of the composite receiver prepares the intermediate slots, runs x once and receives its result. A continuation taking `view item:const Parsed[S,N]` can read the offsets and return a readonly loan to `item.root` in a surviving N. Requiring identical allocation permissions would exclude this consumer. Let the consumer try to allocate through its readonly role instead. That must fail even if the producer allocated the very node it reads.

Compare `return k(item)` with `effect return k(item)` for this view formal. Only the first keeps the borrowed record live during k. As a positive transfer control, change the continuation to take just the readonly tree loan and prepare `effect return k(item.root)`. Require the target, receiver, bindings and owners to survive cleanup. Move N during cleanup, then check the selected root. A cleanup failure left unhandled must prevent entry. [Reception and transfer](../spec/libraries/Monad.md#invocation-contracts-under-composition)

### Which choice can forward a result?

The [unary reader](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Mini.cod) gives 41 on `a(c)`. Reject `a <|> a` because both children still need c. The [adapter](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Bridge.cod) supplies a context inside a niladic leaf. Count those seven adapter lines. The [two niladic leaves](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/limits/TwoErrors.cod) should compose with `Syntax | Build`. Construction stopped at 16:23 even though each self-pair worked. An exception on the left must skip the right.

Try ordinary return through a library-owned synchronous rejection boundary. Each child can deliver directly to the pending destination. On an empty left rejection, preserve the diagnostic and restore the checkpoint before trying the right. The [existing choice](https://github.com/e-wrks/cod-seed/blob/67d54f2/booter/library/pcl/Choice.cod#L220-L260) still has work after a right success.

* On input `z`, let the left expect `x` at offset 0. The right succeeds with 0 without consuming. A subsequent ordinary token failure expecting `y` at 0 should include both `x` and `y` through [hint propagation](https://github.com/e-wrks/cod-seed/blob/67d54f2/booter/library/pcl/Choice.cod#L87-L106).
* Let the right consume `z` and return the same 0. The subsequent failure expects only `y` at 1. A failed cleanup must prevent publication in either case.

Compare a live wrapper doing the merge under [`if returning ()`](../spec/ResultsAndCleanup.md#inspecting-a-pending-return) with a direct tail transfer to the right child. The former can inspect the completed outcome without binding the payload. The latter retires the wrapper before the outcome exists. Bare `if returning` also matches a pending transfer. Neither test promises that later cleanup succeeds. Check the two groupings, commitment, restoration, reentry and recovery before choosing a library implementation.

## From a knowhow implementation to execution

Compare a selected OO method and a selected knowhow operation. For each, record the checked identity, prepared entry and any runtime discriminator needed to reach it in one fused world. Two actions can invoke the same receiver entry and still differ in a publicly promised operation.

Use a hidden action returning 17, a second value 43 and the [same prefer helper](https://github.com/e-wrks/cod-seed/blob/54bf281/workloads/level-3/generic-action-architecture/native/Decide.cod). Give the first a left preference and then a right preference in independently checked presentations. Invocation stays 17. A new composition must give 17 and 43 respectively. Reverse the operands, forward through keep, weaken explicitly and repeat after storage and replacement. Conflicting promised evidence must reject. The [fused comparison](https://github.com/e-wrks/cod-seed/tree/28ee9ae/workloads/level-3/fused-action-evidence) exercised static evidence. It did not serialize two different proofs behind one invocation.

In the [private comparison at 67d54f2](https://github.com/e-wrks/cod-seed/tree/67d54f2/workloads/level-3/action-invocation-and-dispatch#which-implementation-runs), both original selections had locator 48 and invocation tag 1. Their public promises selected different operations at preparation. Both invoked to 17. Compositions gave 17 and 43, then 43 and 17 in reverse order. Conflicting promises failed at a single demand. The [durable case](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/dispatch/Durable.cod#L16) stopped at construction. Revisit additional image-side dispatch when a caller retains a runtime distinction after preparation. [Graph storage](../spec/Regions.md#executable-identity-in-graph-nodes) · [AOT selection](AheadOfTimeExecutionPreparation.md#local-micro-dispatch-points)

## What the second operator needs

```cod
action first = p <|> q
action held = twice(first, unit, unit)
action done = held <|> r
```

Let each leaf print its number. Give 10 and 20 the normal result false, and 30 the result true. With parser choice, expect false after 10. For ordinary Boolean actions use `either(either(p, q), r)` and expect true after 10, 20, 30. Insert the same generic `twice` between the two calls to `either` and compare. A call through `(<|>)` with only an ordinary Boolean signature must fail. The [previous receiver trial](https://github.com/e-wrks/cod-seed/tree/6407c8df/workloads/level-3/action-capabilities) used the same spelling for both behaviors. Retain it as a compatibility control.

The [next baseline](https://github.com/e-wrks/cod-seed/tree/e7ba8814/workloads/level-3/action-contracts) reached one public name through two Boolean workers. Replacing the two direct binds in the result-changing case with `twice(x, to_number, to_bit)` failed. Expanding the workers made the relay grow from 18 to 34 lines. The [generic requirement](https://github.com/e-wrks/cod-seed/blob/e7ba8814/workloads/level-3/action-contracts/native/Monad.cod) stops at 4:12. Count a native success only when the imported requirement itself supplies the evidence for both calls.

The earlier [`on P` and `from F` proposal](https://github.com/e-wrks/cod-lang/blob/161eac0d8d34ccb057af1a6a30311db651bc0dca/design/ActionReceiverConstraints.md) is a pinned control. Compare it with `with M` on an action and an optional `with (…)` on a knowhow **implementation**. Keep released inputs and installed tools available. These sketches describe the experiment, including forms the booter cannot yet check.

## One representation, several method bodies

When the [Dual trial](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/native/Dual.cod.in) named Gate on the definition and Reading in a separate declaration, choice visited 10 and 20. Exchanging the two declarations' roles left just 10. Removing the separate conformance made no difference. The trial looked at the parent written on the definition. There should be no such privileged parent.

Start with the [Price example](../docs/IdiomaticCoD.md). The data body fixes storage. A method body associates the type with an abstraction and contributes implementations. The two spellings below deliberately exercise omitted and explicit forms.

```cod
using "string" { DisplayRenderable, DiagnosticRenderable, UInt64, emit }

export data Price { cents:UInt64 }

data Price <: DisplayRenderable {
    const proc emitStr() -> void {
        self.cents.emitStr()
        emit(" cents")
    }
}

data Price <: DiagnosticRenderable {
    export const proc Price.emitRepr() -> void {
        emit("Price(cents=")
        self.cents.emitStr()
        emit(")")
    }
}
```

Check both renderings of 4200, then exchange the two method bodies. Verify a mismatched explicit receiver fails. Keep the implicit member public through the exported type. A private view stays private. A method body extending a foreign type needs the ordinary permission on that type. Select its published view through an alias and repeat the same calls.

Start with the [two independent size requirements](DomainLanguageDesign.md#one-implementation-for-two-abstract-families) and add an `is_empty` requirement to Counted. Change only the way the concrete methods are grouped.

```cod
export data Tray { used:UInt64 }

data Tray <: Counted {
    const func size() -> UInt64 { return self.used }
}

data Tray <: Measured {}

data Tray <: Counted {
    const func is_empty() -> bool { return self.used == 0:UInt64 }
}
```

The concrete syntax tree records three contributions. The completed type graph has one field, two ordered abstract parents and two ordinary method definitions. It needs no semantic record pairing each method with its enclosing abstract type. Move the size definition to the Measured body, leaving the first Counted body empty. The [same three calls](DomainLanguageDesign.md#one-implementation-for-two-abstract-families) must still reach `Tray.size` and return 41 for a tray with 41 items. Change a required result, add a duplicate body and withhold one contribution independently. Check conflict detection at composition and missing obligations on demand. A split body alone is no reason to reject.

Keep abstract parent order for type-qualified dispatch. Repeat an early parent after another parent and check there is one position for the early parent. Recheck the two cooperative orders and the contradictory list with its source notes. The same ordering rule cannot choose between incompatible interpretations of `Dual`. When both presentations claim incompatible behavior for the same operation, diagnose the conflict at an unqualified action binding, even if unused. Keep the older two-marker example as a control. A second abstract parent alone cannot establish an overlap. In [Local](https://github.com/e-wrks/cod-seed/blob/e7ba8814/workloads/level-3/action-contracts/native/Local.cod), add a valid `P.size` and then the independent Counted relation. The private patch rejects the latter in either order. Require the original action to work under both orders. Permit [explicit adapters](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/native/Adapt.cod) for the two uses of the same objects. [Storage rules](../spec/Storage.md#proposed-data-bodies-and-method-bodies) · [Module order](../spec/Modules.md#method-bodies-in-the-action-experiment)

## The single-parameter test

The proposed [`Monad[M]`](../spec/libraries/Monad.md#proposed-capabilities-for-composition) has one parameter. A and B are local to `(>>=)`. In this independent consumer the first bind uses A and B. The second uses B and C. The two composite receivers can have different representations. The same M and the same evidence for sequencing suffice.

```cod
using "monad" { Monad, (>>=) }

export proc twice(action x:[-> A] with M throwing X in G,
                  action k:[A -> B] with M throwing Y in G,
                  action h:[B -> C] with M throwing Z in G)
    -> action[-> C] with M throwing X | Y | Z in G
    ∀[M, A, B, C, X, Y, Z, Monad[M], owner G] {
    return x >>= k >>= h
}
```

The helper imports no parser vocabulary. Its caller can still use a separately established choice operation at C. Test Boolean to integer to Boolean, then stop at integer. Integer parser choice can return 0 or 7 depending on order. An ordinary integer intermediate can still sequence. It has no implicit choice. A return to Boolean permits an explicit `either` again. Test a mixed pair in both orders, a missing implementation, a receiver presenting incompatible meanings and a changed result annotation. Neither incoming symbols nor the expected result select a policy.

A single type parameter can serve as an index when the action syntax supplies the separate result position. Compare that design with needing to quantify over a type constructor. The [Haskell helper](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/host/Twice.hs) can do the latter. Its `pure` lifts a value. The earlier native `Unit` returns a scalar. Preserve this distinction and check the [shipment](https://github.com/e-wrks/cod-effects/blob/ffc03b6/applications/monad/shipping.cod), including the borrowed intermediate and explicit `join`. The ordinary library unit should not change identity after a parser import.

## One grammar across the library boundary

Use an independently compiled `monad`, a parser library and an application. Require one generic helper above and one imported choice family. Compare the [manifest](https://github.com/e-wrks/cod-seed/tree/f4a54cc/workloads/level-3/declarative) and its copy and reorder edits with Megaparsec 9.8.3. The target fragments assume initialized rule operands. Keep the grammar's AST result type independent of its parser receivers.

```cod
action declaration =
    Note <|> InlineFrame <|> FrameReference <|> CopyReference <|> Route

action frame_name = keyword("frame") *> identifier("frame name")
action inline_name = attempt(frame_name <* lexeme(byte(91:UInt8)))
action payload = size >>= take \ limit
```

The [installed control](https://github.com/e-wrks/cod-effects/blob/06e4698/papers/examples/BoundPayload.cod) binds a byte limit during construction and reads a decimal when invoked. Both installed stages gave offsets 3, 3 and 2 for `2xx`, short `3xx` and `1xx`. A successful decimal is a fixture precondition. The real production must reject malformed lengths without entering the dependent reader. Preserve the separator policy, the zero-length case, a required payload byte, the exact commitment point and recovery into the next declaration.

Make the library own choice, sequencing, the live parser context and rejection boundaries. Compare whole productions, edits, supporting code and diagnostics. Check that an independently authored parser mapping retains choice at the new result. Keep manual expansion, the procedural grammar and specialized workers as controls. Record a minimal failure when a real caller needs more language support. [Authoring review](https://github.com/e-wrks/cod-effects/issues/10)

## Who supplies the environment?

The head can require other capabilities without knowing the symbols of a particular implementation. The following signatures suppress checked departures. The implementation fragments show the two alternative headers for the **same** body in separate trials.

```cod
export knowhow Parser[M] ∀[Monad[M], Alternative[M]] {
    export proc attempt(action rule:[-> A] with M in G)
        -> action[-> A] with M in G ∀[A, owner G]
}
```

```cod
export knowhow Parser[TextParser] {
    # Same attempt implementation in both builds
}
```

```cod
export knowhow Parser[TextParser] with (@input_rule) {
    # Same attempt implementation in both builds
}
```

Here `TextParser` denotes one proposed family index. The selected `Parser[TextParser]` implementation determines a single invocation environment in the selected world. A second alias of that implementation does not create a second environment. Neither `Monad[TextParser]` nor `Alternative[TextParser]` is an alternative implementation of the Parser head. Verify both prerequisites. A pair of prerequisite proofs alone must not imply a Parser implementation.

Use the [existing input view](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/native/Commit.cod) to give the attempt wrapper a real reason to require `@input_rule`. In the omitted version infer that identity through the retained invocation. The written version must check the same body. Add an unsupplied `@trace` use to a helper and verify the omitted case publishes the extra requirement and the original written case diagnoses it. Install `@trace` locally around that use and verify discharge. An unrelated symbol with the same spelling cannot cover it.

Construct the action before installing the view. Invoke it first under the outer view, then inside a shadowing scope and again after restoration. Repeat with rejection, an actual exception and an `effect return`. An installation lost before transfer cannot satisfy the target. Also require a distinct symbol in the factory itself to distinguish immediate preparation from later execution.

Ordinary procedure bodies already infer the symbols they use. Exercise two visible overloads of one ordinary family, with `@trace` used only in the overload that will not run. Its requirement must still reach the family in that interpretation. Supplying it locally around one call must not cover another. Compare with a view lacking that overload. Do not narrow checking to the executing method. [Pre-2.0 rule](../spec/Calls.md#incoming-bindings-and-checked-departures)

## What an interface must retain

Compare an inferred factory result and a written `action[-> bool] with Parser[TextParser] in G`. Across independent normal paths, hide two different parser receivers behind one public promise. Exchange one return for a predicate. Both the explicit and the inferred form must reject inconsistent delivery at the producer even with no client. Verify compatible assignments and a bad replacement of an unread typed action field. A prepared pair must keep the previous receiver after a field replacement and backing move. A fresh read uses the new selection. Use a local rebind as an independent test.

Try the same external receiver through a named protocol, a free implementation and a bridge. Check imported and renamed operations, the original fixity, repeated use and an incoherent overlap. Measure the costs of the public contract, adapters, retained evidence, generated operations and application edits. Preserve failure and cleanup if a later operand departs or allocation is refused. Use one imported bind and one generic helper for both computation families. Do not enumerate receiver pairs in the consumer.

The [paired reference](https://github.com/e-wrks/cod-effects/blob/2e54efc/papers/examples/CommittedBind.hs) records entry offsets. On `ab`, consume `a` then miss `r`. Expect failure at 1 with (10,0), (20,1). An unconditional retry can give the same failure and cursor with an extra (30,1). Wrapping the entire left in attempt permits (30,0) and success at 1. Keep `ar`, `bb`, the two grouping diagnostics, independent runs and hints. [Losing model](https://github.com/e-wrks/cod-effects/blob/ffc03b6/papers/OsOP.md#when-the-right-type-makes-the-wrong-call)

### Decisions to revisit after the trial

* What is the cost of moving Boolean choice to `either`? Reproduce the 31 shipment observations, including the borrowed intermediate and explicit `join` after the import and call edit.
* Does a conservative written symbol list permit intentional extra requirements? Keep the missing-symbol test independent.
* Which public spelling can hide the concrete receiver while retaining the same family through storage, forwarding and a result change? Record the smallest caller that needs more than a family index.
* Which behavior can the ordinary bind share? Require the exact observations above before concluding that a separate parser implementation is necessary.
