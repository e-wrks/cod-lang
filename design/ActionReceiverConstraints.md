# What an action must preserve for the next operator

**Private experiment** · [Language question #71](https://github.com/e-wrks/cod-lang/issues/71) · [Calls](../spec/Calls.md#proposed-capability-contracts-for-actions) · [Library signatures](../spec/libraries/Monad.md#proposed-capabilities-for-composition) · [Joint research question](https://github.com/e-wrks/cod-effects/issues/27)

The proposed signatures use [#82](https://github.com/e-wrks/cod-lang/pull/82). Write `∀[…]` or `forall […]` for generic declarations and `where […]` for explicit call arguments. Earlier compiler observations retain their pinned inputs. In the owner examples, `Parsing` names a declared cap with the ceiling for that example. The action does not require a receiver subtype named Parsing. The examples below use [TextParser and Ordinary](#what-the-second-operator-needs) to vary the cap independently of the receiver.

**Reading the experiments.** The [member proposal](#what-does-a-sub-cap-inherit) below supersedes `cap C with (@s, …)`. The earlier examples from the action intermediate through fallback entry retain the [original comparison inputs](https://github.com/e-wrks/cod-lang/blob/dc86a2ea51a29f21f511ec8969068680b7b6f226/design/ActionReceiverConstraints.md#can-one-intermediate-be-an-action-with-its-own-cap) and source positions. To express an old list of free symbols, put one `using @s` per entry in the cap body. This preserves identities. Declaring new members of the same spelling would change them. No earlier run verifies cap inheritance.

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
    ∀[owners W..., P..., result A[W...], cap M, X, const owner G] {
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

#### One offset as bits and as a loan

The client wants the end offset recorded by a parser and the current end offset of its tree. Use the [four-component Parsed and parser context](https://github.com/e-wrks/cod-seed/blob/e3ed96631dfcc259c344d1e1109dd03b1a13f6e5/workloads/level-3/action-invocation-and-dispatch/invocation/Survive.cod#L1-L23). Start at zero on eight copies of the byte for `4`. Let the niladic action x read one byte under an installed context. The continuation k reads the delivered view with readonly access. Assume the same declared cap, available Monad evidence and a live receiver owner with the required construction grant.

```cod
action bound = x >>= k
val answer <- bound()
```

Construction calls neither child. A successful invocation calls each once. Let x call readOne on the installed context and k call score on the borrowed result. Use these ordinary procedures to isolate the handoff before comparing the composed action.

```cod
proc readOne(view it:Context[S,P,N]) -> Parsed[S,N]
    ∀[const owner S, owner P, owner N] {
    val start <- it.session.state.offset
    consume(it)
    it.node.first <- start
    it.node.past <- it.session.state.offset
    defer { (it.node.past <- 2:UInt64):void }
    return { it.bytes -> source, it.node -> root,
             start -> first, it.node.past -> past }
}

func score(view item:const Parsed[S,N]) -> UInt64
    ∀[const owner S, const owner N] {
    return item.past * 10:UInt64 + item.root.past
}

func scoreParts(saved:UInt64, root:const Tree in N) -> UInt64
    ∀[const owner N] {
    return saved * 10:UInt64 + root.past
}
```

Expect 12. The [fresh result](../spec/ResultsAndCleanup.md#lexical-record-results) saves 1 in its bits component. The loan retains the selected tree, whose field becomes 2 during producer cleanup. The continuation reads the record only after delivery. Neither reading both fields before cleanup nor reloading both afterwards gives 12.

For the timing control add cleanup to the wrapper. Give revise the grant to grow N via the writable node. Keep this write out of the ordinary library operator.

```cod
array Growth[UInt64]:UInt8
proc revise(ref node:Tree in N) -> void ∀[owner N] {
    const ref more = make Growth(1048576:UInt64, 0:UInt8) in N;
    (node.past <- 3:UInt64):void
}

proc probe(view it:Context[S,P,N]) -> UInt64
    ∀[const owner S, owner P, owner N] {
    view item := readOne(it)
    defer {
        item.past <- 7:UInt64
        revise(it.node)
    }
    return score(item)
}
```

| Last statement of probe | What the caller can observe |
| --- | --- |
| `return score(item)` | 12. The wrapper still owns the borrowed slots during the call. Later changes cannot rewrite its independent scalar result. |
| `effect return score(item)` | Reject. The prepared view requires the wrapper's retiring slots even if every target survives. |
| `return scoreParts(item.past, item.root)` | 12. The selected call runs before wrapper cleanup. |
| `effect return scoreParts(item.past, item.root)` | 13. Prepare 1 and the loan once. Enter after cleanup and retirement. Reading the slot late would give 73. Freezing the tree field would give 12. |

For a borrowed final result, give probe and the synchronous continuation result type `ref const Tree in N` and let the continuation return `item.root`. The caller sees 3 after wrapper cleanup and 4 after an authorized write to the same tree. The intermediate slots have retired. Reject attempts to return a loan of the past slot, write through the readonly view or allocate in N using only the continuation's readonly role.

Count entries independently of the result. Producer failure, including failed cleanup, prevents reception and continuation entry. With an unhandled wrapper cleanup failure the ordinary continuation has already run, while the pending transfer never enters its target. Neither path publishes an answer. Preserve the previous destination value. [Explicit transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer) · [Existing movement control](https://github.com/e-wrks/cod-seed/blob/e3ed96631dfcc259c344d1e1109dd03b1a13f6e5/workloads/level-2/tail-transfer/Loans.cod)

#### Which tree reached the continuation?

The [private transfer trial](https://github.com/e-wrks/cod-seed/tree/4dfe42f3d70225160f6d086b4959591f22ea0499/workloads/level-3/bind-lifetime#ordinary-calls-and-lifetime) produced 12 for both ordinary calls, rejected transferring the borrowed item and produced 13 for the transferred parts. A synchronously returned tree loan observed 3 and then 4. The [failure traces](https://github.com/e-wrks/cod-seed/tree/4dfe42f3d70225160f6d086b4959591f22ea0499/workloads/level-3/bind-lifetime#failures-and-live-selections) distinguish a call that completed before wrapper cleanup from a prepared call cancelled by that cleanup.

Two different implementations can produce 12. A continuation could receive only the scalar and read the node in the installed context again. Keep the owner N, byte consumed and saved offset 1 fixed. Select another tree in N as the delivered root. The [concrete receiver](https://github.com/e-wrks/cod-seed/blob/4dfe42f3d70225160f6d086b4959591f22ea0499/workloads/level-3/bind-lifetime/Receiver.inc) lends the actual Parsed record. The [scalar adapter](https://github.com/e-wrks/cod-seed/blob/4dfe42f3d70225160f6d086b4959591f22ea0499/workloads/level-3/bind-lifetime/Scalar.inc) uses the imported bind but reads the original node.

| Delivered root | Ordinary score and concrete receiver | Transferred parts | Imported scalar adapter |
| --- | ---: | ---: | ---: |
| Original node, revised to 2 and then 3 | 12 | 13 | 12 |
| Another tree with past 8 | 18 | 18 | 12 |
| Same other tree, written through a separate alias during producer cleanup (5) and wrapper cleanup (6) | 15 | 16 | 12 |

The last row requires the selected target as well as the right owner. Keep it as a control for a generic bind. In the [smaller view example](https://github.com/e-wrks/cod-seed/blob/4dfe42f3d70225160f6d086b4959591f22ea0499/workloads/level-3/bind-lifetime/MiniBind.cod), removing the owner equations still left a stop at the imported operator. [The private entry](https://github.com/e-wrks/cod-seed/tree/4dfe42f3d70225160f6d086b4959591f22ea0499/workloads/level-3/bind-lifetime#why-the-transfer-needs-an-entry) supports a projected loan into a readonly role of a local procedure. Onward transfer from that entry and generic bind over Parsed remain unverified.

#### Can a fixed owner supply the whole intermediate?

A reader returns a saved offset and a loan of the selected tree. Its consumer needs both. The [earlier producer](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/bind-lifetime/Full.inc#L1-L7) read an installed view and promised that the returned loans belonged to G. Isolate the handoff by selecting the tree directly from the reader in G. This proposed test needs no installation, new invocation owners or allocation in the call method.

```cod
region Arena {}
data Tree { past:UInt64 }
view Hit[owner N] {
    val saved:UInt64,
    const ref root:const Tree in N,
}
data Reader { saved:UInt64, ref chosen:Tree, ref following:Tree }
data Inspect { ref spare:Tree }

proc (const Reader in G).(())() -> Hit[G] ∀[const owner G] {
    return { self.saved -> saved, self.chosen -> root }
}

proc (const Inspect in G).(())(view item:const Hit[G]) -> UInt64 ∀[const owner G] {
    val tag <- if (item.root is self.spare) { 100:UInt64 } else { 0:UInt64 }
    return tag + item.saved * 10:UInt64 + item.root.past
}
```

Let the inspector recognize the spare by target identity. With `Ordinary` and its Monad implementation in scope, compare the [proposed imported bind](../spec/libraries/Monad.md#invocation-contracts-under-composition) with ordinary named reception. Keep the same receiver owner g throughout.

```cod
own region g:Arena <- make region {}
const ref original = make Tree in g { past <- 2:UInt64 }
const ref spare = make Tree in g { past <- 8:UInt64 }
const ref reader = make Reader in g {
    saved <- 1:UInt64
    chosen = spare
    following = original
}
const ref inspector = make Inspect in g { spare = spare }
action x:[-> Hit[g]] with Ordinary in g = reader
action k:[view const Hit[g] -> UInt64] with Ordinary in g = inspector
action bound = x >>= k
```

The readonly case gives 118. A later call after the owner sets `reader.chosen` to the original gives 12. Even if both trees have past 2, the two selections must still give 112 and 12. The [scalar trial](https://github.com/e-wrks/cod-seed/tree/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind#evidence-lifetime-and-limits) could lose which tree was delivered. Comparing offsets alone can miss that error.

For the timing test replace only the reader method and supply it through a writable receiver. Keep the consumer readonly. The role `const owner G` grants no allocation authority.

```cod
proc (Reader in G).(())() -> Hit[G] ∀[const owner G] {
    defer {
        self.chosen.past <- 5:UInt64
        self.chosen = self.following;
        (self.saved <- 7:UInt64):void
    }
    return { self.saved -> saved, self.chosen -> root }
}
```

Start afresh. Call bound twice. Expect **115 then 75**. The first delivery saves 1 and selects the spare before cleanup. The consumer reads the spare's updated 5 after cleanup. Reading the tree too early gives 118. Reloading just the selection gives 12, just the bits 175 and both 72. On a separate fresh fixture keep two named [lexical records](../spec/Storage.md#lexical-records) alive at once.

```cod
view first := x()
view second := x()
assert k(second) == 75:UInt64
assert k(first) == 115:UInt64
```

Compare each call with `view item := x()` followed by `return k(item)` inside the composite invocation. Overwriting the slots of `first` on the second reception would give 75 twice. Slots may be reused once their lifetimes end. A [regional field](../spec/Storage.md#lexical-records) containing Hit is invalid even though both trees live in g. Reject a consumer that writes through the readonly record or expects a different nominal view with the same fields.

Keep receiver access, acceptance of x alone, generic method matching and execution of the selected bind separate. If a stage cannot represent a writable receiver, retain the readonly comparison and locate the access limit independently.

**Private evidence at d62c263.** The [ordinary calls, selected actions, concrete pair and imported bind](https://github.com/e-wrks/cod-seed/tree/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/view-bind#native-paths) all gave 118 then 12, 112 then 12 at equal pasts, and 115 then 75 with cleanup. The program used the earlier nominal Ordinary declaration. In the imported operation, `self.next(self.first())` received Hit in three lexical words and lent those slots to the continuation. [Binding the pair](https://github.com/e-wrks/cod-seed/tree/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/view-bind#costs) added one 32-byte regional allocation. Invoking it five times made no further regional request in this client.

Keep a named result live across another invocation. Start afresh with the writable reader and the same inspector.

```cod
view previous := x()
assert bound() == 75:UInt64
spare.past <- 9:UInt64
assert k(previous) == 119:UInt64
assert bound() == 75:UInt64
```

Independent review observed all three answers with backing movement immediately before or after the first bound call. The middle answer identifies the spare, retains the saved 1 and sees the new 9. A fresh result can outlive a later invocation's slots. The [earlier installed-owner example](https://github.com/e-wrks/cod-seed/tree/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/view-bind#limits-and-rejection) still stops on `return readOne(@live)`.

#### Can one Monad handle a view and a value in the same chain?

Scale the inspector's score by ten. The caller wants the [same operation](../spec/libraries/Monad.md#invocation-contracts-under-composition) at both steps. In this proposed client all three actions have the same cap and receiver owner and no checked departures.

```cod
using "monad" { Monad, (>>=) }

proc scoreAndScale(action read:[-> Hit[G]] with M in G,
                   action score:[view const Hit[G] -> UInt64] with M in G,
                   action scale:[UInt64 -> UInt64] with M in G)
    -> action[-> UInt64] with M in G
    ∀[cap M, Monad[M], owner G] {
    return (read >>= score) >>= scale
}
```

Use `action report = scoreAndScale(x, k, scale)` with a fresh writable fixture. Construction should enter no child. Expect 1150 then 750 on invocation. A failure during reader cleanup must skip both continuations. Change only the formal input of score in the helper to a distinct view of the same layout, or require a different actual tree owner. The first bind must reject even if report is never called. The final scalar type cannot repair that mismatch.

**Why swapping signatures fails.** The [private adaptation](https://github.com/e-wrks/cod-seed/blob/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/view-bind/cases.py#L134-L138) changed `[A -> B]` to `[view const A -> B]` in the requirement, the implementation and the stored continuation field. Of the eight combinations, only the version with all three edits ran the Hit client. In the other direction the [scalar control](https://github.com/e-wrks/cod-seed/blob/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/bind-lifetime/cases.py#L153-L156) under Ordinary multiplies 2 by ten. It gave 20 under the value declaration. With the view declaration it stopped at the scalar bind even when both clients were present in either order. Neither run exercised the mixed chain.

**Design decision for [bind-modes](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7841770330).** One [`Monad[M]`](../spec/libraries/Monad.md#proposed-capabilities-for-composition) suffices. Both steps receive once and apply the continuation's ordinary parameter rules. Requiring extra evidence for the first step would allow scalar-only providers to qualify but would expose the distinction in every generic caller of this chain. The chosen requirement excludes such providers. The [private trial](https://github.com/e-wrks/cod-seed/tree/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/view-bind#native-paths) establishes the fixed-owner handoff only.

The [ordinary control](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7842277702) on the installed compiler gave 1150 and 750 with named reception before score. The producer took the selected tree as an extra argument. Each tree had a distinct stored number in place of the identity test. Keeping both results and editing the spare before scoring in reverse order gave 750 and 1190. Failed producer cleanup skipped both later calls and preserved the pending 41. These adaptations make the ordinary handoffs observable.

**One implementation in the [mixed trial](https://github.com/e-wrks/cod-seed/tree/5810ea34495626eadd4460033afa156d87d520c3/workloads/level-3/bind-passability).** The requirement, implementing method and stored `Bound.next` use the same private marker. The checker retains each continuation's actual formal. The provider uses `self.next(self.first())`. Adapted `twice` and `scoreAndScale` both gave 1150 then 750. No child ran at construction. On each successful invocation the reader and its cleanup ran before the inspector and scaler. Failed cleanup skipped both and left the pending 41 intact.

The reviewer set both trees’ `past` fields to five, saved the first `Hit` and let the reader advance to the other tree. The report gave 750. After moving the backing and changing only the inspector’s comparison target, the next report gave 1750. Scoring and scaling the saved `Hit` gave 150, then 1150 on restoring the original comparison target. The inspector could still identify the borrowed tree when the fields of both trees were equal.

The [review](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7843806832) covers a readonly three-word view and a UInt64 argument. The [unchanged helper](https://github.com/e-wrks/cod-seed/blob/5810ea34495626eadd4460033afa156d87d520c3/workloads/level-3/bind-passability/Twice.cod) still stops at ∃. Naming the generic result with `view a:A := self.first()` and accepting a writable loan action remain open. A [separate caller](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7843812872) keeps A and B fixed while changing the continuation's input. One byte can supply either a UInt8 or a UInt64 formal. A UInt64 delivery cannot supply a UInt8 formal even when its value is 41.

#### What does fresh reception initialize?

Give the same writable scalar to two fields. One field records a value and the other observes a live target. This example uses the working declaration spelling with the [released lexical record rules](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/ResultsAndCleanup.md#lexical-record-results).

```cod
view Observation[owner N] {
    val saved:UInt64,
    const ref live:const UInt64 in N,
}

proc observe(n:UInt64 in N) -> Observation[N] ∀[const owner N] {
    defer { (n <- 42:UInt64):void }
    return { n -> saved, n -> live }
}

val n:UInt64 <- 17:UInt64
view a := observe(n)
assert a.saved == 17:UInt64
assert a.live == 42:UInt64
```

Prepare saved as `val saved:UInt64 <- n` and live as `const ref live:const UInt64 in N = n`. Reading both fields before cleanup would give 17 twice. Reading the source again for both fields after cleanup would give 42 twice. Keep the result hidden until successful delivery.

Under the [proposed generalization](../spec/ResultsAndCleanup.md#reception-under-a-view-binder), `view a:A := x()` also works when A is a scalar, a loan, an action selection or a labelled structural result. In the last case `a` names the received components as an anonymous lexical record. The [earlier return-only design](ConstructionAndAcquisition.md#product-shape-and-permitted-uses) required a receiving list. Keep that form for explicit selection of outputs. Preserve nested paths such as `a.hit.root` when flattening lexical storage. A matching layout alone cannot initialize another nominal view or split one argument into several.

The installed compiler reached provider generation on the scalar-loan example but stopped in hosting. A [second control](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7842277702) used a regional Cell. The result contained the saved bits of `n.value` and a readonly loan of n itself. One invocation gave 17 and 42. After writing 51 through n, the same record gave 17 and 51. The extra object changes the target of the loan. A loan of the scalar field still encountered the hosting limit.

#### Can two continuations take different arguments?

Suppose x returns a writable loan of a counter in N. One continuation increments its own bits and the other increments the caller's counter. Both are ordinary legal uses of the received result. Give each parameter its own [existential qualification](../spec/Calls.md#passability-at-an-action-parameter).

```cod
proc example(
    action x:[-> A] with M in G,
    ∃[arg P, A -> P] action f:[P -> UInt64] with M in G,
    ∃[arg Q, A -> Q] action g:[Q -> UInt64] with M in G,
    choose:bool)
    -> UInt64 ∀[cap M, view A, const owner G] {
    view a:A := x()
    if (choose) { return f(a) }
    return g(a)
}
```

Start at 41 on each run. Set A to `ref UInt64 in N`, P to `UInt64` and Q to `UInt64 in N`. Both branches return 42. Only g leaves 42 in the original counter. Change A to `ref const UInt64 in N`. Passing the value to f still works, but the call of example must reject the writable Q even if choose is always true. A readonly Q would be admissible.

A single input projection of A would force both continuations to share a formal. An unconstrained [formal pack](../spec/Calls.md#formal-parameter-packs) would retain their modes without establishing that either can accept `a`. Here each supplied action fixes its own formal. A proof for one use does not justify another use after consumption or invalidation.

#### Which loan survives the bind?

```cod
proc selected(view a:const Observation[N]) -> ref const UInt64 in N
    ∀[const owner N] {
    return a.live
}

proc invalid(view a:const Observation[N]) -> ref const UInt64 in N
    ∀[const owner N] {
    return a.saved
}
```

The first loan designates the selected counter. It can survive the composite invocation if its actual target, access and lifetime permit. Reject the second loan at the return. The slot holding 17 belongs to the intermediate record. A result annotation naming N cannot extend that slot's lifetime. [Earlier slot rejection](https://github.com/e-wrks/cod-seed/blob/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/view-bind/cases.py#L123-L127)

**Local safety argument.** Assume ordinary calls track all borrowed dependencies. Independent bits keep none. A loan retains its selected target and necessary lifetime evidence. A callable retains its receiver and borrowed dependencies. A record retains the union of the dependencies of its components. Taking a loan of a slot adds that slot itself. By induction on the components, flattening preserves this information if it preserves each leaf and its logical path. At each exit, including cleanup replacement, reject any surviving result or stored reference that still depends on a retiring slot. This argument relies on ordinary alias and lifetime checking. A full soundness proof for the language remains outside this comparison.

#### Can one intermediate be an action with its own cap?

In [filing for a quote](https://github.com/e-wrks/cod-seed/blob/d62c26390523230d66e8c246ed2386b2e9f079d3/workloads/level-3/action-syntax-and-pcl/clients/shipping.cod#L18-L42), the policy selects a ready action. The caller explicitly uses `join` to run the selected filing. Suppose the next participant wants to return the action, ignore it, or run it with a local supply.

**Proposed comparison.** Let a complete action contract occupy one generic argument or result position. This is the suggested scalar treatment for matching. Retain [action reception and storage](../spec/Calls.md#callable-selection-and-storage). The selection borrows its receiver. It has no implicit conversion to independent bits.

```cod
using "monad" { Ordinary, Monad, (>>=) }
val symbol @factor:UInt64;
cap Pricing with (@factor);

action pick:[-> action[-> UInt64] with Pricing in g] with Ordinary in g = picker
action drop:[action[-> UInt64] with Pricing in g -> UInt64] with Ordinary in g = discard
action test = pick >>= drop
```

In [the bind comparison](../spec/libraries/Monad.md#invocation-contracts-under-composition), M is Ordinary, A is the entire `action[-> UInt64] with Pricing in g` and B is UInt64. The outer call to test invokes pick and drop once each on success. Let drop return 7 without calling its input. This path needs no factor. Resolving `Monad[Ordinary]` supplies no `Monad[Pricing]` evidence, and the caller needs none to pass the selection.

Change drop's body to call its input. An outstanding factor now exceeds Ordinary's empty ceiling. Supplying the factor **inside** that body can discharge it. With a receiver multiplying 115 by the current factor, local supplies of 10 and 2 should give 1150 and 230. Merely supplying it around construction cannot justify an invocation after restoration.

**What the type preserves.** Check the [complete invocation contract](../spec/Calls.md#structural-parameters-for-an-invocation), nominal cap, promised operations, checked departures, actual receiver owner, access and lifetime through each substitution. A generic relay can forward this selection without learning how to call it. A local receiver cannot escape by instantiating A. A typed field still needs a same-owner selection. Equal result types and equal incoming symbol sets cannot erase different cap identities. An action can occupy one position even when its invocation has several inputs or fresh owner roles.

**The effect and the action.** A request such as `behave @reject()` lets a surrounding [synchronous handler](../spec/Calls.md#bottom-returning-here-symbols) interpret rejection. [Algebraic effects](https://arxiv.org/abs/1312.1399) concern operations and their laws, with handlers supplying interpretations. Passing the computation as one argument is a separate question. The [CoD paper](https://github.com/e-wrks/cod-effects/blob/5c56c3ed9a206e944b23128c9ce3507f54b923e6/papers/AlgebraicEffectsIsAllYouNeed.md#the-cod-parser-as-an-application-of-the-parsing-hlvm) distinguishes a saved rule from each run's environment. Forwarding an action does not save the current rejection destination.

**Installed controls.** On 1259b0c, put two typed identity calls around the action in [Active.cod](https://github.com/e-wrks/cod-seed/blob/1259b0c55853a4838c57dacbc60ad5883f509dd4/workloads/level-2/callback-transfers/Active.cod) before installing any handler. The same selection gave 41, 42 and 99. Removing the final handler left an unsupplied request at the call of test. Returning 7 instead of making that call gave 41, 42 and 7. These runs use the earlier `from (@reject)` form. With a factor-dependent action the installed [join](https://github.com/e-wrks/cod-seed/blob/1259b0c55853a4838c57dacbc60ad5883f509dd4/booter/library/monad/__modu__.cod#L70-L83) ran both steps. Using that selected action as the intermediate of the ordinary bind reached a generic instantiation limit. Neither result proves the proposed cap substitution.

**Where execution starts.** In the [two-call control](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7830860920), preparing the receiver read `@build` and printed 10. Finishing construction of `join(picker)` was marked with 11. Each call then printed 20 at picker entry, 30 at the selected action's entry and 1150 for its answer. Removing both calls and the factor installation kept 10 and 11. Removing the build supply still failed. The [invocation boundary](../docs/Glossary.md#action-composition) applies separately to the composite and each participant.

#### What crossed the bind in the private trial?

In [Forward.cod](https://github.com/e-wrks/cod-seed/blob/d23483376451b60abf0fc1d8a7ef1f222ab74376/workloads/level-3/action-intermediate/Forward.cod#L18-L37), replace drop with a continuation that returns its input. Now **both A and B** of the [same generic operation](../spec/libraries/Monad.md#proposed-capabilities-for-composition) are the whole Pricing action in g. Here is the use after selecting the two receivers.

```cod
action pick:[-> action[-> UInt64] with Pricing in g] with Ordinary in g = picker
action k:[action[-> UInt64] with Pricing in g -> action[-> UInt64] with Pricing in g] with Ordinary in g = receiver
action bound = pick >>= k
action saved = bound()
effect @factor <- 10:UInt64
behave @print(saved())
```

The [private booter at d234833](https://github.com/e-wrks/cod-seed/tree/d23483376451b60abf0fc1d8a7ef1f222ab74376/workloads/level-3/action-intermediate#what-each-compiler-establishes) ran the unchanged generic body. Calling bound entered pick and k. Calling saved then entered the price calculation and gave 1150. Compare [discard and invocation](https://github.com/e-wrks/cod-seed/blob/d23483376451b60abf0fc1d8a7ef1f222ab74376/workloads/level-3/action-intermediate/cases.py#L43-L55) with a [second bind](https://github.com/e-wrks/cod-seed/blob/d23483376451b60abf0fc1d8a7ef1f222ab74376/workloads/level-3/action-intermediate/cases.py#L98-L109) and the independent forwarding control.

| Continuation | When is a factor needed? | Observation |
| --- | --- | --- |
| Discard the input and return 7 | Never | No entry into the price calculation |
| Call with local factor 2 and return the same selection | During the local call and again when the caller invokes saved | 230, then 1150 under 10 |
| Return the selection for the caller to bind another step | During the subsequent computation | 1151 with a separate Monad implementation for Pricing. The outer Ordinary evidence alone was insufficient. |

The [private implementation](https://github.com/e-wrks/cod-seed/tree/d23483376451b60abf0fc1d8a7ef1f222ab74376/workloads/level-3/action-intermediate#mechanism-and-cost) received a locator and an invocation tag in two lexical words. The continuation also needed the live owner controller. Some calls could use the receiver's controller, others needed an extra argument. Forwarding used a second destination. Construction added one 32-byte regional request. Five receipts made no further regional request in this client.

**What remains to check.** This experiment uses nominal declarations and inferred incoming requirements. The [literal cap declaration](https://github.com/e-wrks/cod-seed/tree/d23483376451b60abf0fc1d8a7ef1f222ab74376/workloads/level-3/action-intermediate#observations-and-limits) stops at 6:5. An ambient factor still permits a continuation that calls its input. To test the [empty Ordinary ceiling](../spec/Calls.md#head-prerequisites-and-implementation-environments), keep tracing outside the candidate bodies. Compare returning f, calling f with a local factor, and calling f with only the caller supplying a factor. Under the proposal only the third fails admission to Ordinary. Calling a forwarded action still checks its own Pricing requirements.

#### Can a generic helper invoke just one layer?

A customer selects an offer before the quantity is known. The same catalog then changes its standard offer. The first order should keep the selected receiver and still see a later edit to its price. Try the [complete proposed caller and installed control](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7839368328).

```cod
using symbol "std:io" @print
val symbol @tier:UInt64;
val symbol @units:UInt64;
region Shop {}
cap SelectRate with (@tier);
cap Price with (@units);
data Rate { price:UInt64 }
const proc Rate.(())() -> UInt64 { return self.price * @units }

data Offers[owner G] {
    action standard:[-> UInt64] with Price in G,
    action special:[-> UInt64] with Price in G,
}
proc (const Offers in G).(())() -> action[-> UInt64] with Price in G ∀[const owner G] {
    if (@tier == 0:UInt64) { return self.standard }
    return self.special
}
proc selectRate(action offers:[-> action[-> UInt64] with N in G] with M in G)
    -> action[-> UInt64] with N in G ∀[cap M, cap N, const owner G] {
    return offers()
}
proc order(action rate:[-> UInt64] with N in G) -> UInt64 ∀[cap N, const owner G] {
    return rate()
}
proc demo() -> void {
    own region g:Shop <- make region {};
    const ref a = make Rate in g { price <- 115:UInt64 };
    const ref b = make Rate in g { price <- 75:UInt64 };
    action full:[-> UInt64] with Price in g = a;
    action cheap:[-> UInt64] with Price in g = b;
    const ref r = make Offers in g { standard = full; special = cheap };
    action list:[-> action[-> UInt64] with Price in g] with SelectRate in g = r;
    effect @tier <- 0:UInt64;
    action saved = selectRate(list);
    r.standard = r.special;
    action fresh = selectRate(list);
    a.price <- 119:UInt64;
    effect @units <- 2:UInt64;
    behave @print(order(saved));
    behave @print(order(fresh))
}
demo();
```

The [invocation rule](../spec/Calls.md#head-prerequisites-and-implementation-environments) applies at each layer. Infer M = SelectRate and N = Price. Calling `selectRate(list)` reads the tier and delivers an action with N. Stopping here requires no units. Calling `order(saved)` later needs units and reads the selected receiver's current price. The earlier tier read cannot discharge that requirement.

| When standard is replaced | Saved order | Fresh order |
| --- | ---: | ---: |
| Before both selections | 150 | 150 |
| Between selections | 238 | 150 |
| After both selections | 238 | 238 |

The installed comparison composed a tier reader and a unary Offers receiver with `>>=`. It produced these answers with an inferred local selector. Writing its nested annotation stopped at the binding. Adding an unused helper with the nested formal stopped at the declaration.

**Two ways to get the cap wrong.** Change only the result of selectRate to `with M`. The body promises M and delivers N. Reject at the return even if no client calls the helper. Alternatively use M at both layers throughout the signature and remove N. The body is consistent, but the call with distinct SelectRate and Price must fail.

To isolate nominal identity, give both caps the same sole symbol. Change the price calculation to read `@tier` and install two there after selecting under zero. The two distinct cap declarations still fail the second check. A fresh variant using one cap consistently at both layers should pass and read the later two. Matching the cap at both layers does not bind a value to future invocations.

The [private compiler](https://github.com/e-wrks/cod-seed/tree/7b7f1921693f42d11591927972e1b21864cfa0e2/workloads/level-3/nested-caps#results-from-the-private-compiler) ran the generic caller unchanged. All three rows held. Invoking the first selection again with three units gave 357. Even a discarded selection needed tier. In the shared-symbol case a helper installed zero while selecting. Restoring three gave 357 and 225. Without a later or restored supply the orders failed. Changing only the helper's result to M failed inside the helper. The consistent all-M variant rejected the two distinct caps at the calls, including with equal ceilings.

**A limit on written formals.** With the two empty cap declarations below, the generic selectRate declaration above passes. Fixing either cap and removing its binder, or fixing both, hits a [declaration check](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7841208508) even without a caller.

```cod
cap SelectRate;
cap Price;
proc selectRate(action offers:[-> action[-> UInt64] with Price in G] with SelectRate in G)
    -> action[-> UInt64] with Price in G ∀[const owner G] {
    return offers()
}
```

The private nested path checks a parameter at each layer. A field holding the selector needs a separate test.

#### What does a live order promise?

A customer wants to keep the selected price for one order and let a second order consult the catalog each time. The [released join](../spec/libraries/Monad.md#operation-families) does the latter. Try an explicit presentation of a receiver that performs the same two calls. Keep the definitions of Rate, Offers, selectRate and order above.

```cod
cap Invoice with (@tier, @units);
data Checkout[owner G] {
    action offers:[-> action[-> UInt64] with Price in G] with SelectRate in G,
}
proc (const Checkout in G).(())() -> UInt64 ∀[const owner G] {
    action chosen = selectRate(self.offers);
    return order(chosen)
}
```

In the [complete caller](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7840609348), construct the receiver and bind its action before installing either symbol.

```cod
const ref work = make Checkout in g { offers = list };
action live:[-> UInt64] with Invoice in g = work;
effect @tier <- 0:UInt64;
action saved = selectRate(list);
effect @units <- 2:UInt64;
behave @print(order(live));
r.standard = r.special;
a.price <- 119:UInt64;
behave @print(order(saved));
behave @print(order(live));
effect @units <- 3:UInt64;
behave @print(order(live));
behave @print(order(saved))
```

An installed control using the library's bind and join gave **230, 238, 150, 225, 357**. Each live order entered the selector once. Each order for saved read the original receiver's current price without selecting again.

* Omit either tier or units from Invoice. Reject the unused presentation even under both supplies. Install tier inside Checkout before selecting and a fresh presentation under Price should work. The caller still owes units.
* Add audit to Invoice alone. Compare `live()` and `order(live)` with no audit supplied. Both should reject under the [published ceiling](../spec/Calls.md#head-prerequisites-and-implementation-environments). Constructing live remains possible. Widening the historical explicit list gave 230 directly but stopped through a formal with that same list. Keep those observations separate from the new cap check.

This example uses one author-declared cap for the composite. It neither infers a nominal identity from two sets of symbols nor supplies a Monad implementation.

The [private field comparison](https://github.com/e-wrks/cod-seed/tree/46d2c6f941d965f9771a3e8006844e338129f360/workloads/level-3/joined-cap#native-results) ran the proposed Checkout unchanged. It gave the same five answers as join. Reversing the test in Offers alone made both charge 150 on the first live order. A receiver that knew the catalog's fields and copied the old test still charged 230. Direct and generic calls each required the wider Invoice ceiling, even with no audit read. A fresh Price presentation worked after Checkout supplied tier internally.

[Replacement and restoration](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7842231158) also distinguished the selected method from its answer. Replacing the selector, moving the backing, editing prices and restoring the original gave 230, 146 and 357 on live orders. Different methods and two receivers sharing one method could give those same answers. Entry markers distinguished them. The comparison covers a local field, one owner and two niladic layers. The earlier fixed-formal limit remains.

#### Which decisions can wait until the next invocation?

[Two invocation layers](https://github.com/e-wrks/cod-seed/tree/b669a296ae40627807b2d5874db64d4e467e5e72/workloads/level-3/nested-forwarding#where-requirements-belong) suffice to select a market now and ask its pricing policy for a total later. Even after eight generic returns, the client can invoke the selector once and the resulting policy once. The [earlier inferred build](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7832322453) lost an incoming requirement after the helper returned. Keep the market supply at the first use and the later tier and quantity supplies at the second. Even when two calls request the same symbol, the earlier installation may have expired.

The [order client](https://github.com/e-wrks/cod-effects/blob/f799a0113cfc4d7d1c4e3ef62bfa2d68aa3b72ec/papers/examples/ThreeStops.md) wants a third stopping point. Choose a market, choose a quote from its current rates, then leave quantity open until the order is placed. Each choice returns a ready action. Compare these expressions on **one** catalog in the same live owner. The two explicit calls to join compose the three steps into a single ready order.

```cod
action chooseMarket = route >>= catalog
action live = join(join(chooseMarket)) >>= fee

effect @market <- 0:UInt64
action chooseQuote = chooseMarket()
action fixedMarket = join(chooseQuote) >>= fee

effect @tier <- 0:UInt64
action chosen = chooseQuote()
action fixedQuote = chosen >>= fee
```

Select home and its standard quote at 115. Change that price to 119. Now switch to the away market and special tier with ten units. Expect 551, 751 and 1191 for live, fixedMarket and fixedQuote. The final plan still calls its selected receiver. Saving the earlier price bits would give 1151.

The [first installed control](https://github.com/e-wrks/cod-effects/blob/f799a0113cfc4d7d1c4e3ef62bfa2d68aa3b72ec/papers/examples/ThreeStops.md#running-control) repeats the market decision in the caller. Keep the final market at home. Replace home with away before the first selection, then move the write just after that selection. The control misses the early replacement. [A second installed version](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7832708649) keeps a reference to the selected Rates and passes both orders. Changing just the decision inside the catalog method still leaves the early client following the old policy. Its knowledge of the concrete fields is observable.

The [private inferred trial](https://github.com/e-wrks/cod-seed/tree/afbe6ad4ff318c9295458344d14409ea434fb12b/workloads/level-3/three-stops#what-each-call-fixes) passes both orders through the catalog method. Replacing before selection gives 551, 551, 751. Replacing just afterwards gives 551, 751, 1191. A helper can select a market under a temporary supply, return the selected action and retire. Calling that result selects a quote under the current tier. Only the quote reads quantity. If the helper already selected the quote, the client can omit both market and tier. An [earlier attempt](https://github.com/e-wrks/cod-seed/tree/afbe6ad4ff318c9295458344d14409ea434fb12b/workloads/level-3/three-stops#what-changed-privately) accepted a missing quantity after saving the result of one join and printed zero. The correction rejects that call. Keep the inner requirements attached to every delivered selection, including one obtained through a join.

The comparison covers one receiver owner, local niladic actions and a scalar final result. The installed checker still stops at the [nested method result](https://github.com/e-wrks/cod-effects/blob/f799a0113cfc4d7d1c4e3ef62bfa2d68aa3b72ec/papers/examples/ThreeStops.md#a-single-catalog-for-all-three-paths). General cap substitution remains open.

#### What does rebinding a local action require?

A caller prepares an order with a quote at 7, changes its local selection to a quote at 17 and prepares another order. Both prices are per unit. The fee adds one to each subtotal.

```cod
action x = r.item
action first = x >>= fee
x = s.item
action second = x >>= fee
effect @units <- 3:UInt64
behave @print(first())
behave @print(second())
```

Expect 22 and 52. Rebinding x leaves the receiver selected by first intact. Changing the prices through the original receivers to 11 and 19 before ordering should give 34 and 58. Stopping after preparing second needs no quantity. Invoking either plan needs it. A supply that ends before invocation cannot cover that call.

The installed checker accepts the two plans with a fresh local binding or a write to r.item followed by a fresh read. It stops at the local rebind. The [earlier inferred checker](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7833187604) required units at the rebind even for an unused result. The [private correction](https://github.com/e-wrks/cod-seed/tree/36220a437746507d400b0aa05ca649d2c154bd7f/workloads/level-3/action-rebinding#when-each-input-is-due) gives both pairs of answers above. A saved selection, the first plan, the second plan and a fresh invocation of x give 21, 22, 52 and 51 after leaving the replacement scope.

In [the catalog test](https://github.com/e-wrks/cod-seed/tree/36220a437746507d400b0aa05ca649d2c154bd7f/workloads/level-3/action-rebinding#a-call-during-assignment), `x = chooseMarket()` runs the market reader immediately. The result needs tier to select a quote. Only calling the quote needs quantity. A failure during the market call or its cleanup leaves the previous selection intact. Giving the new quote a different requirement exposed a second error. An earlier build printed zero when that requirement went unsupplied. The correction rejects the call, including through join. See [callable selection](../spec/Calls.md#callable-selection-and-storage) and [incoming bindings](../spec/Calls.md#incoming-bindings-and-checked-departures).

**Limit of inferring a mutable local.** Give [the two quotes different inputs](https://github.com/e-wrks/cod-seed/blob/36220a437746507d400b0aa05ca649d2c154bd7f/workloads/level-3/action-rebinding/clients.py#L251-L262), units and count. Even when the client calls first before the write and stops just after it, the inferred checker requires both. An independent read of r.item for first works with units alone. Binding an alias from x retains the extra demand. Revisit tracking individual writes when only x is available or the repeated reads become costly. Keep this loss of precision separate from a caller deliberately relying on a published ceiling.

#### What can an empty cap admit?

A customer wants a sample price and a later bill. The sample sets a factor of two. The bill uses the customer's current factor of ten. Both invoke the same stored price selection. The proposed [cap contract](../spec/Calls.md#head-prerequisites-and-implementation-environments) gives the sample an empty ceiling and the price one permitted input.

```cod
using symbol "std:io" @print
val symbol @factor:UInt64;
region Shop {}
cap Ordinary;
cap Pricing with (@factor);

data Scale { n:UInt64 }
const proc Scale.(())() -> UInt64 { return self.n * @factor }

data Sample[owner G] { action price:[-> UInt64] with Pricing in G }
proc (const Sample in G).(())() -> UInt64 ∀[const owner G] {
    effect @factor <- 2:UInt64
    return self.price()
}

proc bill(action price:[-> UInt64] with Pricing in G) -> UInt64 ∀[const owner G] {
    return price()
}
proc demo() -> void {
    own region g:Shop <- make region {}
    const ref r = make Scale in g { n <- 115:UInt64 }
    action price:[-> UInt64] with Pricing in g = r
    const ref sample = make Sample in g { price = price }
    effect @factor <- 10:UInt64
    action test:[-> UInt64] with Ordinary in g = sample;
    behave @print(test());
    behave @print(bill(price))
}
demo();
```

Expect **230, then 1150**. No tracing operation occurs in either receiver. The customer's installation surrounds both binding and invocation of test. Remove only the installation inside Sample. That edit must fail admission to Ordinary even if the caller discards test. The caller's current installation can cover a call, but it cannot change which receivers qualify for Ordinary.

Two further edits distinguish checking the [receiver and its public contract](../spec/Calls.md#asserting-and-forwarding-a-cap).

* Let Scale return self.n. Its empty incoming set fits Pricing. Calling through bill still needs the published factor when only Pricing is known. Remove the customer's supply and keep the call to bill to expose this obligation.
* Add a second symbol `@audit` to Pricing while leaving Scale unchanged. Sample must now discharge both requirements of its field to qualify for Ordinary. The caller must cover both for bill. Give Sample audit zero and the customer audit one. The answers stay 230 and 1150. Adding `+ @audit` to Scale then changes only the bill to 1151.

On the installed checked booter the cap declarations stop at the first name. An older explicit-list control gives 230 and 1150, and the two audit results above when all lists and supplies agree. Removing the receiver's list while presenting an effect-free Scale under a nonempty list stops at the binding. Compare that outcome with the proposed subset check. Keep [the earlier nominal bind](#what-crossed-the-bind-in-the-private-trial) separate.

**Private result.** The [checked booter at 4ed6c89](https://github.com/e-wrks/cod-seed/tree/4ed6c8999bf6a4f5c10a48b75309d996c349aab2/workloads/level-3/cap-admission#two-checks) ran the example verbatim. It gave 230 and 1150 and rejected the unused presentation to Ordinary after removal of the inner installation. The effect-free receiver qualified under both caps. Both audit variants gave the expected results. Keeping only the sample call requires no customer factor. Keeping the bill requires one even when the receiver returns a constant. The [nominal control](https://github.com/e-wrks/cod-seed/tree/4ed6c8999bf6a4f5c10a48b75309d996c349aab2/workloads/level-3/cap-admission#historical-comparison-and-measured-cost) with an ambient factor gave 1150 twice after the inner installation was removed.

One diagnostic needs attention. Add an audit read to Scale but keep Pricing limited to factor. The price binding violates the ceiling. With both prints present, an uncovered startup use can hide the more specific error. Identify the binding, uncovered symbol and cap declaration even if there is a later call. The private trial rejected all these inputs. It covered local concrete caps, a single owner, a field and an ordinary formal, both for niladic actions returning UInt64.

#### Can one helper keep both caps?

The sample calls a price internally. An order clerk now wants to keep a quote while the sample switches to a cheaper price. The clerk also wants to pass the sample itself through the same helper. The proposed [cap parameter](../spec/Calls.md#cap-declarations-and-parameters) should let one body do both without calling its argument.

```cod
proc keep(action p:[-> UInt64] with M in G)
    -> action[-> UInt64] with M in G ∀[cap M, const owner G] {
    return p
}
```

In [the caller above](#what-can-an-empty-cap-admit), keep the declarations through the construction of sample. Replace the rest of demo with these statements.

```cod
const ref replacement = make Scale in g { n <- 75:UInt64 }
action cheap:[-> UInt64] with Pricing in g = replacement
const ref other = make Sample in g { price = cheap }
action quoted = keep(keep(price));
sample.price = other.price;
r.n <- 119:UInt64;
action live = keep(sample.price);
action test:[-> UInt64] with Ordinary in g = sample;
action preview = keep(test);
behave @print(preview());
effect @factor <- 10:UInt64;
behave @print(bill(quoted));
behave @print(bill(live))
```

Expect **150, 1190, 750**. The preview calls Sample with a local factor of two after the field changes. The saved quote still selects r and reads its new price of 119. The fresh read selects the replacement at 75. The two bills require the customer's factor. Preview alone needs none. Reading sample.price before the field change in place of price should preserve all three answers. Moving just that field read past the write changes the middle answer to 750.

Check the same body with M inferred as Ordinary and as Pricing. Give a third cap the same ceiling as Pricing and pass a selection established under that cap through keep. The [published identity](../spec/Calls.md#asserting-and-forwarding-a-cap) must still prevent using that result for a Pricing formal. Forwarding the selection creates an independent binding. It grants no permission to retarget the original slot, extend the receiver's lifetime or invoke without the required supplies.

The [first concrete profile](https://github.com/e-wrks/cod-seed/tree/4ed6c8999bf6a4f5c10a48b75309d996c349aab2/workloads/level-3/cap-admission#where-the-compiler-checks-the-contract) stopped at a cap parameter and at a local binding from price. The [private forwarding comparison](https://github.com/e-wrks/cod-seed/tree/7ab1efc22be8e726275d6669b0883768ada5957e/workloads/level-3/cap-forwarding#what-determines-the-price) ran the proposed caller unchanged. It gave 150, 1190, 750 and the expected 150, 750, 750 after moving the field read. Moving a local binding left the middle answer at 1190. An effect-free price still required the factor at a Pricing call. The third cap passed its own formal and failed the Pricing formal.

An [early implementation](https://github.com/e-wrks/cod-seed/tree/7ab1efc22be8e726275d6669b0883768ada5957e/workloads/level-3/cap-forwarding#implementation-and-bounds) combined all the requirements of keep's callers through its formal and result. That charged preview for the customer's factor. Keeping the substitution for each call separate allowed four calls to share [one 163-byte procedure](https://github.com/e-wrks/cod-seed/tree/7ab1efc22be8e726275d6669b0883768ada5957e/workloads/level-3/cap-forwarding#cost-of-forwarding). The cap stayed static. The selected receiver and method still crossed the return.

**Restoring the field.** After the preview, assign `sample.price = quoted` and preview again before billing. The second preview gives 238. The saved live quote still bills 750. Here price and quoted select the same receiver. Assigning price directly still stops at the field write, even through a fresh local binding. Assigning `keep(price)` works at the cost of an extra call. Use quoted when it is already available and still denotes the desired selection. Revisit the direct write if a caller has only the original selection or repeatedly needs that extra call.

#### When must two cap arguments agree?

An order can honor a previous quote or use a new discount. A [caller with two offers](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7835160210) needs both to give one result contract. The following helpers are proposed. The caller establishes the policy during selection. It supplies the price factor later.

```cod
proc selectQuote(
    action offered:[-> UInt64] with M in G,
    action current:[-> UInt64] with M in G)
    -> action[-> UInt64] with M in G ∀[cap M, const owner G] {
    if (@honor == 1:UInt64) { return offered }
    return current
}
proc choose(useOffer:UInt64,
    action old:[-> UInt64] with M in G,
    action fresh:[-> UInt64] with M in G)
    -> action[-> UInt64] with M in G ∀[cap M, const owner G] {
    effect @honor <- useOffer;
    return selectQuote(old,fresh)
}
```

At a call of choose, both action arguments must establish the same cap and actual owner. In the body of choose, its M and G are rigid. The fresh parameters of selectQuote can be instantiated with those roles. Renaming its parameters preserves the [correspondence](https://github.com/e-wrks/cod-lang/blob/5fde2e3d727fc4ca69844b30dc2b1ef594bea69a/docs/Glossary.md#binders-and-equations). Change the `fresh` formal of choose to use an independent cap N and declare N. The inner call would require M and N to agree. No such equality is established. Reject it even if today's callers all supply Pricing twice. The same argument applies to independently bound receiver owners.

Run the selector once under each policy and save both results. Restore the sample's original field. Change the original price to 119 and the replacement to 83. The replacement method subtracts three before multiplying. Under factor ten, expect **1190 and 800**. Rereading the restored field gives 1190 twice. Losing the discount method while retaining its receiver would give 830 for the second bill. The installed explicit-list version gives 1190 and 800. It checks the execution order but cannot establish nominal cap agreement.

**Private result.** The [two-offer comparison](https://github.com/e-wrks/cod-seed/tree/c5b4b2bcf47a0f6ad924d95e0738753eae705f95/workloads/level-3/cap-agreement#what-the-two-procedures-check) ran both procedures unchanged. It gave 238 for the restored sample, then 1190 and 800. At factor two the same choices in reverse order gave 160 and 238. The selector reads the policy while choose's installation is live. The receipt retains its own pricing requirement.

With independent N or H on fresh, the inner call rejected even with no client or identical actuals. Keep the independent declarations and pass `selectQuote(old,old)`. That works even when fresh actually has another cap or owner. Using fresh again in either argument restores the corresponding disagreement. This isolates the equality required by the application. The wrapper itself can accept independent inputs. The [private compiler](https://github.com/e-wrks/cod-seed/tree/c5b4b2bcf47a0f6ad924d95e0738753eae705f95/workloads/level-3/cap-agreement#compiler-evidence) also forwarded an abstract cap through the one-argument helper. Invoking the action under that abstract cap still stopped.

#### What must a generic caller supply?

An order has two charges. The first call installs the item quantity. The second installs the number of boxes. The library knows the invocation signature of both actions. Each cap determines what its call may need. Try this proposed client under the [invocation rule](../spec/Calls.md#head-prerequisites-and-implementation-environments).

```cod
using symbol "std:io" @print
val symbol @units:UInt64;
val symbol @boxes:UInt64;
region Shop {}
cap Items with (@units);
cap Freight with (@boxes);

data Product { rate:UInt64 }
const proc Product.(())() -> UInt64 { return self.rate * @units }
data Parcel { rate:UInt64 }
const proc Parcel.(())() -> UInt64 { return self.rate * @boxes }

proc charge(action p:[-> UInt64] with M in G) -> UInt64 ∀[cap M, const owner G] {
    return p()
}
proc order(action goods:[-> UInt64] with A in G, action shipping:[-> UInt64] with B in G)
    -> UInt64 ∀[cap A, cap B, const owner G] {
    val subtotal <- 0:UInt64;
    {{
        effect @units <- 2:UInt64;
        subtotal <- charge(goods)
    }};
    {{
        effect @boxes <- 3:UInt64;
        subtotal <- subtotal + charge(shipping)
    }};
    return subtotal
}
```

Use an item rate of 7 and a parcel rate of 11. Bind item under Items and box under Freight in one owner. When needed, the customer supplies five units and four boxes. Each row can be checked as a separate caller.

| Arguments to order | First call | Second call | Required from customer | Total |
| --- | ---: | ---: | --- | ---: |
| item, box | 7 × 2 | 11 × 3 | Neither | 47 |
| box, item | 11 × 4 | 7 × 5 | Both | 79 |
| item, item | 7 × 2 | 7 × 5 | Units | 49 |
| box, box | 11 × 4 | 11 × 3 | Boxes | 77 |

The first two rows use the same caps and the same local installations. Pooling either set before matching the individual calls loses the difference. In the third row both calls use Items. The installation in the first full scope has expired by the second call. The customer still owes units there.

In an installed explicit-list comparison, separate concrete helpers for the item and parcel and a matching order declaration for each row gave the table above. Returning just the two rates while keeping the lists gave 18, 18, 14 and 22. The same nine of sixteen supply combinations passed in both versions. A missing supply rejected even when the receiver did no symbol read. The generic version asks for the same outcomes with one definition of charge and one of order.

The [private booter at 216b763](https://github.com/e-wrks/cod-seed/tree/216b763f7d1e09f498b4ed12d70fa360f3c123e9/workloads/level-3/cap-invocation#customer-matrix) checked and ran the 43-line proposal unchanged. Both supply matrices matched the concrete versions. Replacing the invocation in charge with a constant 17 produced four totals of 34 without customer quantities. Keeping the invocation and making only the receivers constant preserved the published requirements. Ordinary reads in charge and requirements of an unused overload of a fee called by charge remained in force.

The [checker](https://github.com/e-wrks/cod-seed/tree/216b763f7d1e09f498b4ed12d70fa360f3c123e9/workloads/level-3/cap-invocation#what-the-compiler-retains) followed each invocation back to the corresponding call. The M of the first call reaches A and the M of the second reaches B. Each edge checks the installations at that call. The resulting program shared one order body and one charge body. Overloading the generic charge procedure itself still reached a separate implementation limit.

#### Can a composite call the same helper again?

The [bundle client](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7836576373) repeatedly builds a new price computation out of two existing ones. Each receiver stores its children in the same live owner. A bundle invokes its included child under a fixed quantity and its extra child after restoration. The receiver's result is a number. The [installed concrete version](https://github.com/e-wrks/cod-effects/blob/d20f4e13170bec3a6e6789fe0b6a9f40dc331362/papers/examples/BundledOrders.md) ran at nine depths through 64. In the proposed version the factory binds each composite as Price and both child calls go through the same generic charge.

Now use a single saved invoice for two estimates. Can the outer receiver promise the empty cap Ordinary while its child requires a quantity? Add the following receiver to the proposed client and use the cap declarations below.

```cod
cap Ordinary;
cap Price with (@units);

data Estimate[owner G] { action invoice:[-> UInt64] with Price in G }
proc (const Estimate in G).(())() -> UInt64 ∀[const owner G] {
    val first <- 0:UInt64;
    {{
        effect @units <- 3:UInt64;
        first <- charge(self.invoice)
    }};
    effect @units <- 5:UInt64;
    return first + charge(self.invoice)
}
```

After saving the two-layer invoice, replace the billing steps with the following calls.

```cod
const ref pair = make Estimate in g { invoice = invoice };
action test:[-> UInt64] with Ordinary in g = pair;
behave @print(1:UInt64);
behave @print(charge(test));
a.rate <- 13:UInt64;
b.rate <- 17:UInt64;
behave @print(charge(test))
```

No customer quantity is installed. Estimate installs three units around its first call to charge and five around its second. Each invokes the same saved invoice, which reenters charge for its children. At depth two, expect 80 + 102 = 182. Edit the rates from 7 and 11 to 13 and 17. Expect 128 + 162 = 290 on the same estimate.

Remove just one local installation. The presentation as Ordinary must now fail even when the customer has installed eleven and never calls test. Present a fresh Estimate as Price instead, keeping the eleven at invocation. With the first supply missing the totals should be 270 and 426. With the second missing they should be 248 and 392. The choice of which call lost its installation is observable.

The installed explicit-list control produced these totals by calling test directly. Passing the empty-list selection to a separate helper stopped at generic instantiation. The [private invocation compiler](https://github.com/e-wrks/cod-seed/tree/c1e6ed7fc4eeea19fb7e708268f7e448a9dc2a99/workloads/level-3/cap-reentry#native-result-on-216b763) ran both proposed callers unchanged. It needed no additional patch for reentry. A depth-two estimate entered charge eleven times. Removing either supply prevented the unused Ordinary presentation. A fresh Price presentation still required a customer quantity when invoked through charge, even with both local supplies present.

**What the caller shares.** Put the previous cart head in both fields of each new Bundle. Each iteration allocates one receiver. Each invocation still calls both children. Each layer doubles the product visits per invoice. At depth seven, the two invoice calls in one estimate reached the product 256 times and gave a total of 5,292 before the price edit and 9,828 afterwards. See the [cost comparison](https://github.com/e-wrks/cod-seed/tree/c1e6ed7fc4eeea19fb7e708268f7e448a9dc2a99/workloads/level-3/cap-reentry#reuse-and-measured-cost). The shared selection can observe different supplies on its two visits. These finite tests establish no general stack or termination guarantee.

#### Which activation receives a rejection?

A value symbol lets a child read a quantity. A [bottom-returning here symbol](../spec/Calls.md#bottom-returning-here-symbols) lets it leave the supplying activation with a result. Does a single call helper preserve the active destination on a nested call and restore the caller's destination on exit? Try this proposed client.

```cod
using symbol "std:io" @print
here symbol @reject() -> ⊥;
region Grammar {}
cap Reader with (@reject);
cap Ordinary;

data Probe { miss:bool }
const proc Probe.(())() -> UInt64 {
    if (self.miss) { behave @reject() }
    return 0:UInt64
}
proc run(action p:[-> UInt64] with M in G) -> UInt64 ∀[cap M, const owner G] {
    return p()
}
data Attempt[owner G] {
    action step:[-> UInt64] with Reader in G,
    tag:UInt64,
}
proc (const Attempt in G).(())() -> UInt64 ∀[const owner G] {
    val tag <- self.tag;
    effect @reject = () => { return tag };
    return run(self.step) + 1:UInt64
}
proc demo() -> UInt64 {
    own region g:Grammar <- make region {};
    const ref r = make Probe in g { miss <- true };
    action saved:[-> UInt64] with Reader in g = r;
    const ref a = make Attempt in g { step = saved; tag <- 41:UInt64 };
    action test:[-> UInt64] with Ordinary in g = a;
    effect @reject = () => { return 99:UInt64 };
    behave @print(run(test));
    r.miss <- false;
    behave @print(run(test));
    a.tag <- 43:UInt64;
    r.miss <- true;
    behave @print(run(test));
    return run(saved) + 1:UInt64
}
behave @print(demo());
```

The probe returns zero normally or requests rejection. A normal zero reaches the addition and gives one. Rejection returns directly from the current Attempt invocation and skips that addition. The subsequent call of saved bypasses Attempt, so the restored installation returns from demo and skips its addition. Expect **41, 1, 43, 99**. No installation exists when saved and test are constructed.

* Remove the outer installation and replace the last call with `return 7:UInt64`. Expect 41, 1, 43, 7. Restore the call without its installation. Reject even if Probe always returns zero. Its Reader contract still permits rejection.
* Remove the installation in Attempt. The outstanding requirement prevents presentation as Ordinary even when unused and surrounded by a live handler. Present a fresh Attempt under Reader instead. With the outer installation active, the first rejection should leave demo immediately with 99.
* Keep the two installations and check cleanup on the way out. An immediate trace inside a helper contributes its own requirements. Account for those separately when checking the [incoming ceiling](../spec/Calls.md#head-prerequisites-and-implementation-environments).

The [private booter](https://github.com/e-wrks/cod-seed/tree/7d6f2ab971e9192cc1b3c57954ea9ac09451af6f/workloads/level-3/cap-handler#native-comparison) ran this caller unchanged. Five call sites shared one `run`. The unused Ordinary presentation failed when Attempt omitted its installation, even under an ambient handler. Under a fresh Reader presentation the first miss instead left demo with 99. Inserting a call under a third installation gave 77 and then 99. An expired installation could not cover the later call.

[Deferred prints](https://github.com/e-wrks/cod-seed/tree/7d6f2ab971e9192cc1b3c57954ea9ac09451af6f/workloads/level-3/cap-handler#cleanup-and-kinds-of-supply) show the order of completion. The child run, Attempt and the enclosing run printed `10 20 10` before each of 41, 1 and 43. The direct call of saved gave `10 99`. Three more Attempts around the original changed the first answer to 44. Only the innermost addition was skipped. Each enclosing Attempt received an ordinary result and added one.

An [installed control](https://github.com/e-wrks/cod-seed/tree/7d6f2ab971e9192cc1b3c57954ea9ac09451af6f/workloads/level-3/cap-handler#installed-comparison) with explicit lists and direct calls of test gave both expected sequences. The named tag records the field value on each entry. No intervening operation changes the field in this caller. Reading the field directly inside the handler is a separate execution limit. A snapshot would change the meaning if the field could change between installation and rejection.

#### Does handler order matter?

Suppose Probe now reads `@token` and requests rejection on nine. Both calls below provide everything Probe needs. Can the order of the two wrappers be chosen on that basis alone?

```cod
cap Reader with (@token, @reject);
cap NeedsToken with (@token);
cap CanReject with (@reject);

proc feed(action p:[-> UInt64] with M in G, v:UInt64) -> UInt64 ∀[cap M, const owner G] {
    effect @token <- v;
    return run(p) + 10:UInt64
}
proc guard(action p:[-> UInt64] with M in G) -> UInt64 ∀[cap M, const owner G] {
    effect @reject = () => { return 41:UInt64 };
    return run(p) + 1:UInt64
}
```

In the [complete caller](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7837938026), `caught` applies guard to the saved Reader and still needs the token. The other action, `fed`, applies feed to that same Reader with a stored token and still needs a rejection destination. Use the same value for the stored token and `v`.

| Call | Token zero | Token nine | Where execution continues on rejection |
| --- | ---: | ---: | --- |
| `feed(caught,v)` | 11 | 51 | The inner guard returns 41 to feed, which adds ten. |
| `guard(fed)` | 11 | 41 | The outer guard returns 41 to its caller. Both additions are skipped. |

The [private generic caller](https://github.com/e-wrks/cod-seed/tree/a2499c01953e3f646fa9a67876f66f202e4d7102/workloads/level-3/handler-order#what-ran-on-the-private-booter) and the earlier explicit lists gave these answers. Each missing inner installation rejected the corresponding unused presentation even under both ambient supplies. An outer omission allowed construction and failed on use. Replacing ten by zero made both answers 41. The [cleanup order](https://github.com/e-wrks/cod-seed/tree/a2499c01953e3f646fa9a67876f66f202e4d7102/workloads/level-3/handler-order#equal-answers-still-expose-the-order) still differed.

Watch the token during the exit. Install five around the calls and let feed install nine. Print `40:UInt64 + @token` in the rejection body, defer printing `20:UInt64 + @token` in guard and defer printing 30 in feed. Include the trace requirements in the marked contracts.

| Outer call | Rejection body | First cleanup | Second cleanup | Answer |
| --- | ---: | --- | --- | ---: |
| feed | 49 | guard sees nine and prints 29 | feed prints 30 | 51 |
| guard | 49 | feed prints 30 and restores five on exit | guard sees five and prints 25 | 41 |

Both rejection bodies run with nine. The extra reads in the outer guard need a token that survives feed. Omitting five leaves only the first call covered. A cap ceiling describes the supplies owed at a call. It cannot justify exchanging the wrappers.

#### Which token reaches the fallback?

Let the failed probe report the offending token. A replacement action reads the current token. Report both numbers in one result. Here is a proposed caller with the callback supplied by demo, which stays live across the [explicit transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer).

```cod
using symbol "std:io" @print
here symbol @reject(site:UInt64) -> ⊥;
val symbol @token:UInt64;
region Grammar {}
cap Reader with (@token, @reject);
cap NeedsToken with (@token);

data Probe {}
const proc Probe.(())() -> UInt64 {
    if (@token == 9:UInt64) { behave @reject(@token) }
    return @token
}

data Replacement {}
const proc Replacement.(())() -> UInt64 { return @token }

proc recover(action q:[-> UInt64] with N in F, at:UInt64) -> UInt64 ∀[cap N, const owner F] {
    behave @print(30:UInt64);
    return at * 100:UInt64 + q()
}
proc attempt(here nextStep(at:UInt64) -> UInt64, action p:[-> UInt64] with M in G, v:UInt64) -> UInt64 ∀[cap M, const owner G] {
    effect @token <- v;
    effect @reject = (at) => { effect return nextStep(at) };
    defer { behave @print(20:UInt64 + @token) }
    return p()
}

proc demo() -> void {
    own region g:Grammar <- make region {};
    const ref r = make Probe in g {};
    action saved:[-> UInt64] with Reader in g = r;
    const ref b = make Replacement in g {};
    action other:[-> UInt64] with NeedsToken in g = b;
    effect @token <- 5:UInt64;
    behave @print(attempt((pos) => {{ return recover(other,pos) }},saved,0:UInt64));
    behave @print(attempt((pos) => {{ return recover(other,pos) }},saved,9:UInt64))
}
demo();
```

Constructing the two actions invokes neither. Zero returns normally and gives `20 0`. On nine, the argument `at` has already been prepared when cleanup starts. Marker 29 comes from attempt. Marker 30 comes from recover just before invoking the replacement.

| Body of the installed handler | Miss trace | Which token the replacement reads |
| --- | --- | --- |
| `return nextStep(at)` | `30 29 909` | Nine, while attempt is active. The result bits are saved before cleanup. |
| `effect return nextStep(at)` | `29 30 905` | Five, restored before entry. The prepared nine still reaches the callback. |

An installed comparison with earlier explicit lists gave both traces. Let the deferred block return 42 after printing 29 on a miss. Both answers become 42, but only ordinary return prints 30. Cleanup replaces the pending transfer before the replacement can run.

Check the [supply at invocation](../spec/Calls.md#incoming-bindings-and-checked-departures). Remove the outer five. Transfer must reject because the local nine expires. Under ordinary return every call of `nextStep` here is covered by the local installation. The installed checker rejects both forms, even with a single direct token read in a smaller synchronous callback. Keep this precision question separate from the lifetime check on the transferred callback.

The [private comparison](https://github.com/e-wrks/cod-seed/tree/430e2c75cbe85a6b9fc163c73eb3d5fc0de81d5e/workloads/level-3/fallback-entry#supply-at-the-callback-entry) ran the proposed caller. Without five, the ordinary version gave `20 0` and `30 29 909`. Transfer still failed, even when cleanup would return 42 in this run. A first ordinary entry under nine did not cover a later transfer. A constant replacement presented under NeedsToken retained the requirement. Presenting that same constant afresh under an empty cap gave 903 without an outer token.

The [bounded proof](https://github.com/e-wrks/cod-seed/tree/430e2c75cbe85a6b9fc163c73eb3d5fc0de81d5e/workloads/level-3/fallback-entry#the-bounded-proof) handles one local first `here` formal. For each scalar requirement, every reference must be accounted for by a covered direct ordinary invocation. Inside a synchronous handler the supply must already cover installation of the handler. A separate argument read, an uncovered branch or a transfer still needs its own proof. Forwarding, delayed use and multiple `here` formals gained no coverage.

To observe preparation separately, replace `nextStep(at)` with `nextStep(record(at))`. Let record print `60:UInt64 + site` and return `site + @token`. Put the replacement in a second owner and have it add seven to the current token. Both paths print 69 once and prepare 18. Ordinary return gives `69 30 29 1816`. Transfer gives `69 29 30 1812`. If cleanup returns 42, the traces become `69 30 29 42` and `69 29 42`. Cancelling entry preserves the effects of preparing the argument.

### Which choice can forward a result?

The [unary reader](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Mini.cod) gives 41 on `a(c)`. Reject `a <|> a` because both children still need c. The [adapter](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Bridge.cod) supplies a context inside a niladic leaf. Count those seven adapter lines. The [two niladic leaves](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/limits/TwoErrors.cod) should compose with `Syntax | Build`. At 67d54f2 construction stopped at 16:23 even though each self-pair worked. An exception on the left must skip the right.

Try ordinary return through a library-owned synchronous rejection boundary. Each child can deliver directly to the pending destination. On an empty left rejection, preserve the diagnostic and restore the checkpoint before trying the right. The [existing choice](https://github.com/e-wrks/cod-seed/blob/67d54f2/booter/library/pcl/Choice.cod#L220-L260) still has work after a right success.

* On input `z`, let the left expect `x` at offset 0. The right succeeds with 0 without consuming. A subsequent ordinary token failure expecting `y` at 0 should include both `x` and `y` through [hint propagation](https://github.com/e-wrks/cod-seed/blob/67d54f2/booter/library/pcl/Choice.cod#L87-L106).
* Let the right consume `z` and return the same 0. The subsequent failure expects only `y` at 1. A failed cleanup must prevent publication in either case.

In the [private retry procedure](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits/Pending.inc#L39-L53), pass the session and saved diagnostic as explicit loans. After an empty miss, `return right()` lets [`if returning ()`](../spec/ResultsAndCleanup.md#inspecting-a-pending-return) merge the hint without binding the payload. With `effect return right()` only the bare `if returning` runs before the wrapper retires. The right reader still returns 0, but the following failure loses `x` at 0. A transfer therefore needs a surviving boundary to perform the merge.

When [wrapper cleanup fails](https://github.com/e-wrks/cod-seed/tree/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits#pending-return), the caller keeps 41 in both cases. Under ordinary return the right reader already ran and may have consumed input. The failed cleanup cancels a transfer before that reader enters. Keeping the destination unchanged does not restore the cursor.

### Which rejection survives the next choice?

Take three ready parsers in g with [Alternative evidence for TextParser](../spec/libraries/Monad.md#proposed-capabilities-for-composition). The first can throw Syntax, the second Build. The last succeeds with 0. Construct both groupings before invoking either.

```cod
action pair:[-> UInt64] with TextParser throwing Syntax | Build in g = first <|> second
action left = pair <|> last
action inner = second <|> last
action right = first <|> inner
```

Run left and right in fresh sessions with the same input. If first throws Syntax, neither later reader runs. If first rejects empty and second throws Build, last stays idle. An enclosing choice must propagate the same exception. A caller that handles only Syntax still owes Build on invocation, even if today's input succeeds in first. Constructing pair does not run either reader.

Now let first and second expect `x` and `w` respectively on input `z`. Both reject empty. After a successful choice require `y` **outside** the choice. With either grouping the three readers run once each and the choice succeeds with 0. Vary only the scope of [pcl's empty label](https://github.com/e-wrks/cod-seed/blob/4dfe42f3d70225160f6d086b4959591f22ea0499/booter/library/pcl/Choice.cod#L146-L174) in the right grouping. Start without prior hints.

| Where the empty label applies | Last returns 0 without consuming | Last consumes `z` and returns 0 |
| --- | --- | --- |
| Nowhere | Expect `x`, `w`, `y` at 0 | Expect `y` at 1 |
| Only around inner | Expect `x`, `y` at 0 | Expect `y` at 1 |
| Around right, before the following token | Expect `y` at 0 | Expect `y` at 1 |

The inner label clears the hint for `w`. The outer choice still owes the hint for `x`. Any implementation that defers merging until the end of the chain must preserve those boundaries. A wrapper that hands off to the last reader and drops its own pending work loses information even though the value, visits and cursor agree.

Finally let first consume `z` before expecting `x`. Its committed failure stops both groupings at 1. Put [attempt](https://github.com/e-wrks/cod-seed/blob/4dfe42f3d70225160f6d086b4959591f22ea0499/booter/library/pcl/Choice.cod#L11-L28) around first alone. The second reader now starts at 0. The [failure at 1 cannot supply a hint at 0](https://github.com/e-wrks/cod-seed/blob/4dfe42f3d70225160f6d086b4959591f22ea0499/booter/library/pcl/Choice.cod#L177-L196). Without labels and with an empty last success, the following failure expects only `w` and `y`.

**What ran at cc0b756.** The [private operator](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/action-syntax-and-pcl/pcl/Alternative.cod) still uses Parsing and a local `Delivery[A]` cell. Both mixed orders of TwoErrors constructed before any reader ran. In [both groupings](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits/Mixed.cod#L103-L117) the [same invocation site](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits/Mixed.cod#L81-L85) reached the Syntax handler for 117 and the Build handler for 243 on different runs. Omitting either handler failed at the call. This checks the union of departures. The proposed cap and direct delivery of a fresh view remain open.

The [label comparison](https://github.com/e-wrks/cod-seed/tree/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits#the-next-token) reproduced the table on nonthrowing runs. Applying the label inside the choice needed a [nine-line adapter](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits/Label.inc#L7-L15) that allocates a fresh arena and rebuilds the inner pair when reached. Count that cost. To replace it, run the inner label on the already prepared pair and let each checked exception reach the caller's handler. Preserve the same hints and cleanup order.

## From a knowhow implementation to execution

Compare a selected OO method and a selected knowhow operation. For each, record the checked identity, prepared entry and any runtime discriminator needed to reach it in one fused world. Two actions can invoke the same receiver entry and still differ in a publicly promised operation.

Use a hidden action returning 17, a second value 43 and the [same prefer helper](https://github.com/e-wrks/cod-seed/blob/54bf281/workloads/level-3/generic-action-architecture/native/Decide.cod). Give the first a left preference and then a right preference in independently checked presentations. Invocation stays 17. A new composition must give 17 and 43 respectively. Reverse the operands, forward through keep, weaken explicitly and repeat after storage and replacement. Conflicting promised evidence must reject. The [fused comparison](https://github.com/e-wrks/cod-seed/tree/28ee9ae/workloads/level-3/fused-action-evidence) exercised static evidence. It did not serialize two different proofs behind one invocation.

In the [private comparison at 67d54f2](https://github.com/e-wrks/cod-seed/tree/67d54f2/workloads/level-3/action-invocation-and-dispatch#which-implementation-runs), both original selections had locator 48 and invocation tag 1. Their public promises selected different operations at preparation. Both invoked to 17. Compositions gave 17 and 43, then 43 and 17 in reverse order. Conflicting promises failed at a single demand. That trial motivates preserving evidence through a result change. It did not implement the cap kind. The [durable case](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/dispatch/Durable.cod#L16) stopped at construction. Revisit additional image-side dispatch when a caller retains a runtime distinction after preparation. [Graph storage](../spec/Regions.md#executable-identity-in-graph-nodes) · [AOT selection](AheadOfTimeExecutionPreparation.md#local-micro-dispatch-points)

## What does a sub-cap inherit?

Two customers use the same state, abort destination, tracing procedure and request identifier. Only one wants to inherit the providers' joint operations. Compare [including symbols](../spec/Source.md#cap-declarations-and-binders) with [extending caps](../spec/Calls.md#inheriting-knowhow-implementations-through-caps).

```cod
default { BaseCap { @state }, Service {..} }

export val symbol @requestId:UInt64;
export cap BaseCap {
    val @state:Int64,
    here @abort() -> ⊥,
}
export cap Tracing { proc @trace(offset:UInt64) }
export cap Service extends BaseCap, Tracing {
    using @requestId,
}
export cap Monitor {
    using @requestId,
    using BaseCap::@state,
    using BaseCap::@abort,
    using Tracing::@trace,
}
export cap Audit { val @state:Int64 }
```

In a client of this module, select the caps explicitly for qualified use.

```cod
using "effects" { BaseCap, Service, Monitor, Audit }

proc readBase() -> Int64 { return BaseCap::@state }

proc demo() -> Int64 {
    effect Service::@state <- 17:Int64
    effect Audit::@state <- 42:Int64
    effect Monitor::@abort = () => { return readBase() }
    behave BaseCap::@abort()
}
```

Predict 17. Service inherits the state symbol, Monitor includes the same abort symbol and Audit defines a different state symbol. Remove the first installation. The Audit installation cannot satisfy readBase. Replace the first qualifier by Monitor and 17 returns again. A [default selection](../spec/Modules.md#selecting-cap-members) gives `@state` once through BaseCap and Service. Opening Audit under the same short spelling conflicts. Selecting just Audit keeps `Audit::@state` distinct.

Let BaseCap supply the only visible `Monad` implementation. A demand for `Monad[Service]` can inherit it. A demand for `Monad[Monitor]` still needs independent evidence despite the identical capability. For Service, require the inherited bind to preserve Service on both action operands, the stored selections and the result. A helper that installs only state and abort cannot cover a child's trace and request identifier. Check those remaining obligations even if the parent implementation never mentions them. If an implementation promises an empty ceiling after covering just the parent, reject that specialization.

| Candidate origins for one demand | Expected resolution |
| --- | --- |
| Left and Right extend BaseCap, both inherit its one implementation, Join extends both | One canonical implementation through both paths. |
| Left supplies its own implementation, Right still inherits BaseCap's | Left is more specific than BaseCap. |
| Left and Right each supply their own implementation | Ambiguous in both parent orders, even with a general fallback. |
| Join explicitly supplies its own implementation | Join wins. Check the actual Join contract and prerequisites. |

These are design checks. Retain the [earlier equal-ceiling comparison](https://github.com/e-wrks/cod-seed/tree/7ab1efc22be8e726275d6669b0883768ada5957e/workloads/level-3/cap-forwarding) as a control for nominal identity. The new comparison must additionally distinguish reuse by `using` from inherited knowhow applicability.

## What the second operator needs

[OsOP & COP](https://github.com/e-wrks/cod-effects/blob/0874671732dc1c669bdbd9718fdb91ac067d0d36/papers/OsOP.md#a-joint-venture-with-a-return-customer) reads `action first = p <|> q` and `action done = first <|> r` from two sides. **Objects-Oriented Programming (OsOP)** asks who supplies the behavior of the participating readers. **Capability-Oriented Programming (COP)** asks which effects the result may require when invoked. The cap fixes that set. A selected knowhow implementation supplies the joint behavior. Its public contract must carry the evidence the client needs to compose `first` with `r`. Check the [actual invocation trace](https://github.com/e-wrks/cod-effects/blob/0874671732dc1c669bdbd9718fdb91ac067d0d36/papers/EffectfulLambda.md#which-guarantee-survives-a-public-result) separately.

Take a callable receiver f in g with no incoming symbols. Its niladic invocation returns false. Bind it twice, without changing the receiver or declaring a parent for its call method. In these fragments the parser library exports TextParser and the ordinary library exports Ordinary. The three symbols are already declared.

```cod
export cap TextParser {
    using @input_rule,
    using @reject,
    using @trace,
}
export cap Ordinary;

action p:[-> bool] with TextParser in g = f
action q:[-> bool] with Ordinary in g = f
action parsed = p <|> fallback
action tested = either(q, alternative)
```

Let both right operands return true and count their entries. Give fallback the TextParser cap and alternative the Ordinary cap. Supply the visible parser choice implementation and the required handlers around invocation. Invoking parsed returns false with zero fallback entries. Invoking tested enters alternative once and returns true. Construction invokes neither leaf. A successful zero is also a success. An exception never stands for an empty rejection.

Remove the parser implementation while keeping the cap. The explicit p binding still checks. Choice requiring the missing Alternative evidence fails. A result that promises `with Parser[TextParser]` must check and publish Parser evidence and its mandatory prerequisites. A result stating only `with TextParser` need not supply those proofs. An independently visible implementation can discharge a new demand. Binding the same raw f twice differs from silently reinterpreting q as a parser. A Boolean result or an empty incoming set cannot decide between these presentations.

Keep the [three-leaf comparison](https://github.com/e-wrks/cod-lang/blob/dbabedfa4fc0408668c0f6316dc3a81edd1cbfa4/design/ActionReceiverConstraints.md#what-the-second-operator-needs). Parser choice stops on the first false at 10. Ordinary retry visits 10, 20 and 30 and returns true. The [previous receiver trial](https://github.com/e-wrks/cod-seed/tree/6407c8df/workloads/level-3/action-capabilities) used the same spelling for both behaviors. Retain it as a compatibility control.

The [next baseline](https://github.com/e-wrks/cod-seed/tree/e7ba8814/workloads/level-3/action-contracts) reached one public name through two Boolean workers. Replacing the two direct binds in the result-changing case with `twice(x, to_number, to_bit)` failed. Expanding the workers made the relay grow from 18 to 34 lines. The [generic requirement](https://github.com/e-wrks/cod-seed/blob/e7ba8814/workloads/level-3/action-contracts/native/Monad.cod) stops at 4:12. Count a native success only when the imported requirement itself supplies the evidence for both calls.

The earlier [`on P` and `from F` proposal](https://github.com/e-wrks/cod-lang/blob/161eac0d8d34ccb057af1a6a30311db651bc0dca/design/ActionReceiverConstraints.md) is a pinned control. The [later implementation-level list](https://github.com/e-wrks/cod-lang/blob/dbabedfa4fc0408668c0f6316dc3a81edd1cbfa4/design/ActionReceiverConstraints.md#who-supplies-the-environment) is also a historical control. Today the [cap owns the ceiling](../spec/Calls.md#head-prerequisites-and-implementation-environments). Keep released inputs and installed tools available. These sketches describe the experiment, including forms the booter cannot yet check.

### What did this reader do?

Keep the effect-free reader p from the example above. Invoke `parsed` directly, then invoke it again as the right operand of `retried`. On input `y`, x expects `x` and misses. Let fallback print 30 and return true. Start the first call with an empty success. In this variation of the [private caller](https://github.com/e-wrks/cod-seed/blob/15c7a1d9aa56c7bc814dffb3226cdfa423915c3d/workloads/level-3/boolean-retry/Common.cod#L40-L62), both calls must return false without printing 30.

```cod
action parsed = p <|> fallback
action retried = x <|> parsed
```

At 15c7a1d the first call passed. The second entered fallback, returned true and left an empty failure at 0. Changing p to return true still entered fallback. [Ordered choice](https://github.com/e-wrks/cod-seed/blob/15c7a1d9aa56c7bc814dffb3226cdfa423915c3d/booter/library/pcl/Choice.cod#L220-L248) restored the cursor and hints before retry. The pure method left the previous failure in the session's outcome field. A second reader that always writes its own outcome hides the error.

Replace fallback with a reader y that consumes the input. Compare `(x <|> p) <|> y` and `x <|> (p <|> y)`. Both entered y at 15c7a1d. A following failure expected only z at 1. The [private correction at 579ebbd](https://github.com/e-wrks/cod-seed/tree/579ebbdb93eb4bb13dccd51eb993d763e2814bfa/workloads/level-3/boolean-retry/after-miss#why-the-boundary-matters) establishes empty success for each entered choice child after any checkpoint restoration. Both groupings then left y idle and the failure expected x and z at 0. A committed failure still skipped the right reader.

#### Which step consumed the input?

The [same caller with two binds](#can-a-choice-feed-both-binds) exposes two independent entry points in [advance](https://github.com/e-wrks/cod-seed/blob/579ebbdb93eb4bb13dccd51eb993d763e2814bfa/workloads/level-3/shared-bind/Boundary.inc#L17-L21). First, finish an unrelated miss on x, then start `twice(want_b, read_r, as_bit)` on r with a pure false want_b and no surrounding choice. At 579ebbd the previous miss prevented both continuations from running. The new call should read r and pass zero to the last step.

Second, on `ar` let the middle reader consume r, then try optional x at 2. A later required y fails. In the [independent comparison](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7829056660), deleting only the [explicit success write](https://github.com/e-wrks/cod-seed/blob/579ebbdb93eb4bb13dccd51eb993d763e2814bfa/workloads/level-3/shared-bind/Reader.cod#L42-L47) from the last step changed the expected tokens from x and y to y alone. The visits and committed failure at 2 were identical. A pure nonzero test lost x too.

The [private comparison at 7944c95](https://github.com/e-wrks/cod-seed/tree/7944c95e36458366d87329c3fd28a293fd51332b/workloads/level-3/boolean-retry/advance#two-points-of-entry) varied the two entries independently with one compiler executable.

| Where the library establishes empty success | Fresh bind on `r` after x misses | Expected tokens after the pure conversion on `ar` |
| --- | --- | --- |
| First step only | Reads r | y |
| Continuation only | Skips the reader | x, y |
| Both steps | Reads r | x, y |

The order matters. [Sequencing](https://github.com/e-wrks/cod-seed/blob/7944c95e36458366d87329c3fd28a293fd51332b/booter/library/pcl/Choice.cod#L75-L131) checks the previous outcome and saves consumption and live hints. Only then does the continuation start with empty success. A pure conversion leaves the hints eligible. The sequence retains the earlier commitment. Moving the second initialization before that check let fallback 60 run on `ar`. A rejecting reader still records failure before invoking `@reject`.

On a [checked departure](https://github.com/e-wrks/cod-seed/tree/7944c95e36458366d87329c3fd28a293fd51332b/workloads/level-3/boolean-retry/advance#exception-observations) the earlier and corrected libraries ran cleanup, skipped fallback and preserved the caller's 88. The session's residual outcome differed on two throws. Restoring the previous field on exceptional exit from the continuation reproduced the earlier log. Restoring at both entries overwrote the inner restoration. Keep this observation separate from normal result delivery. Revisit the field's contract when a recovery caller depends on it.

### Which supervisor gets the call?

The [shipment entry](https://github.com/e-wrks/cod-effects/blob/1aabc5c2841e4bda44caa509d21312463cf190c0/applications/monad/shipment.cod#L60-L72) never calls [eligibility](https://github.com/e-wrks/cod-effects/blob/1aabc5c2841e4bda44caa509d21312463cf190c0/applications/monad/shipping.cod#L105-L110). Its 31 lines check other work, including the borrowed report and `join`. To test the Boolean edit itself, call the [migrated factory](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/action-syntax-and-pcl/clients/shipping.cod#L105-L110). Select `either` from `monad` and write `both(item, either(customer, supervisor))`. Compare the [explicit calls](https://github.com/e-wrks/cod-effects/blob/1aabc5c2841e4bda44caa509d21312463cf190c0/applications/monad/demo.cod#L71-L77).

The [earlier four calls](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/action-syntax-and-pcl/clients/Eligibility.tail) built a new rule for each policy. This time keep two rules alive. The desk owns item 1, account 2 and a reference field initially selecting team 3. Prepare both rules before supplying the stock, approval and duty values.

```cod
action saved = eligibility(desk.item, desk.customer, desk.supervisor)
desk.supervisor = make Supervisor in desk { team <- 9:UInt64 }
action fresh = eligibility(desk.item, desk.customer, desk.supervisor)
```

Keep the item in stock and the account unapproved. A nested call shadows `@on_duty` for both rules. Each [supervisor](https://github.com/e-wrks/cod-effects/blob/1aabc5c2841e4bda44caa509d21312463cf190c0/applications/monad/audit.cod#L25-L28) prints 50 plus its team. The last number below is the result encoded by the caller.

| Invocation | Expected trace |
| --- | --- |
| saved with duty 0 | `51 52 53 0` |
| saved inside duty 1 | `51 52 53 1` |
| fresh inside duty 1 | `51 52 59 1` |
| saved after restoration | `51 52 53 0` |

Looking up the desk field again changes 53 to 59 without changing any answer. Saving the first duty value keeps 53 but loses the inner success. With stock and preapproval, both rules stop at 52. Out of stock, both stop at 51. Omitting the duty supply must still fail at invocation when it is a published requirement, even on an input that skips the supervisor.

Keep the [false parser and ordinary disjunction](#what-the-second-operator-needs) available in the same program. An ordinary Boolean pair lacking Alternative evidence must fail under `(<|>)`. An empty parser success with false must skip the second reader. This protects both callers when the two operations are visible together.

In the [private supervisor trial](https://github.com/e-wrks/cod-seed/tree/15c7a1d9aa56c7bc814dffb3226cdfa423915c3d/workloads/level-3/boolean-retry#observations), both the factory and the explicit expression ran all 64 ordered policy pairs. Consulting the replacement supervisor changed 16 second-call traces with every answer unchanged. Retaining the first duty changed eight answers. [Eleven missing supplies](https://github.com/e-wrks/cod-seed/tree/15c7a1d9aa56c7bc814dffb3226cdfa423915c3d/workloads/level-3/boolean-retry#what-changed-and-what-remains-open) admitted by the earlier compiler all rejected after the checker followed the selected methods of prepared actions. Constructing an idle rule still needed no duty supply. The [shared caller](https://github.com/e-wrks/cod-seed/blob/15c7a1d9aa56c7bc814dffb3226cdfa423915c3d/workloads/level-3/boolean-retry/Common.cod#L8-L20) used two nominal declarations. Parent-free presentation and explicit receiver type annotations remain outside that result.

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

export proc twice(
    action x:[-> A] with M throwing X in G,
    ∃[arg P, A -> P] action k:[P -> B] with M throwing Y in G,
    ∃[arg Q, B -> Q] action h:[Q -> C] with M throwing Z in G)
    -> action[-> C] with M throwing X | Y | Z in G
    ∀[cap M, view A, view B, view C, X, Y, Z, Monad[M], owner G] {
    return (x >>= k) >>= h
}
```

In [the mixed chain](#can-one-monad-handle-a-view-and-a-value-in-the-same-chain), `twice(read, score, scale)` infers A = `Hit[G]` and P = `view const Hit[G]`. B, Q and C are `UInt64`. The last result needs no additional input witness. Check the same cap and evidence throughout. Compare both calls with the concrete `scoreAndScale` above.

The helper imports no parser vocabulary. Its caller can still use a separately established choice operation at C. Test Boolean to integer to Boolean, then stop at integer. Integer parser choice can return 0 or 7 depending on order. An ordinary integer intermediate can still sequence. It has no implicit choice. A return to Boolean permits an explicit `either` again. Test a mixed pair in both orders, a missing implementation, a receiver presenting incompatible meanings and a changed result annotation. Neither incoming symbols nor the expected result select a policy.

For the parser call give x, to_number and to_bit the same TextParser cap and compatible checked departures. Let x return false, to_number convert false to `0:UInt64` and to_bit convert zero to false. Both continuations should run once.

```cod
action changed = twice(x, to_number, to_bit)
action done = changed <|> fallback
```

With `Parser[TextParser]` already established at the caller, done succeeds on false without entering fallback. The first bind returns an integer action and the second a Boolean action. A helper with only `Monad[M]` cannot call `(<|>)` in its own body. Repeat with Ordinary, its own continuations and only Monad evidence. Both binds still work. Choice now needs missing evidence and `either` can express retry. The cap parameter is a static identity, while the result type belongs to the invocation. The [Haskell helper](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/host/Twice.hs) can do the latter. Its `pure` lifts a value. The earlier native `Unit` returns a scalar. Preserve this distinction and check the [shipment](https://github.com/e-wrks/cod-effects/blob/ffc03b6/applications/monad/shipping.cod), including the borrowed intermediate and explicit `join`. The ordinary library unit should not change identity after a parser import.

### Can a choice feed both binds?

An application reads a flag followed by a required `r`. It wants the [same helper](#the-single-parameter-test) between two choices. Prepare all the actions in g before installing a session. The caller has Parser evidence for TextParser. The helper knows only Monad.

```cod
action flag = want_a <|> want_b
action changed = twice(flag, read_r, as_bit)
action result = changed <|> fallback
```

Each reader consumes its named letter on a match and rejects empty on a miss. `want_a` returns false and `want_b` returns true. On success `read_r` maps false to 0 and true to 7. The final step `as_bit` succeeds without consuming and returns whether the number is nonzero. The fallback consumes any one byte and returns true.

| Input | Change | Expected entries with byte offsets | Answer |
| --- | --- | --- | --- |
| `r` | None | a(0), b(0), fallback(0) | true at 1 |
| `r` | Replace only `want_b` with empty success returning false | a(0), empty(0), read_r(0), as_bit(1) | false at 1 |
| `ar` | None | a(0), read_r(1), as_bit(2) | false at 2 |
| `br` | None | a(0), b(0), read_r(1), as_bit(2) | true at 2 |
| `ab` | None | a(0), read_r(1) | Committed failure expecting r at 1 |
| `ab` | Use `attempt(changed)` as the left operand | a(0), read_r(1), fallback(0) | true at 1 |

The first two rows distinguish a rejection from an answer at the same cursor. In the [private scalar control](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits/Flag.inc#L1-L9) a reader can return false after recording either outcome. Passing that scalar unconditionally to `read_r` after **both** readers miss would let it consume `r` and produce a spurious success. In the [proposed protocol](../spec/libraries/Monad.md#choice-and-sequencing-in-the-trial), the rejected choice leaves through `@reject` without delivering a Boolean. Keep the test if a library translates between the two protocols.

Now try `(changed <* need_y) <|> fallback` on `ar`. Despite the empty final success of `as_bit`, the missing y must commit at 2. Wrapping the entire left operand in `attempt` permits fallback at 0. This tests the second bind even when the unextended expression returned the correct bit.

The [earlier two binds](https://github.com/e-wrks/cod-seed/blob/54bf28124e6a6bd621eb699fd23258feb4229e20/workloads/level-3/generic-action-architecture/PacketsTwice.diff) ran after a [guarded payload](https://github.com/e-wrks/cod-seed/blob/54bf28124e6a6bd621eb699fd23258feb4229e20/workloads/level-3/generic-action-architecture/native/Packets.cod) that already propagated rejection and tracked consumption. The [ordinary body](https://github.com/e-wrks/cod-seed/blob/54bf28124e6a6bd621eb699fd23258feb4229e20/workloads/level-3/generic-action-architecture/native/Ordinary.cod#L7-L9) calls the continuation on any normal return. Compare it with a parser implementation that preserves commitment through [each continuation](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/booter/library/pcl/Choice.cod#L75-L84). Keep the operation selection inside `twice` independent of parser vocabulary. Record any extra boundary needed to compose the actual readers.

### What the shared helper preserved

In the [private scalar trial at ea04010](https://github.com/e-wrks/cod-seed/tree/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind#what-the-compiler-executes), the [caller](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind/Reader.cod#L93-L109) built both choices before installing a session. One imported `twice` ran ordinary actions and parsers in the same program. Only the parser implementation entered [advance](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind/Boundary.inc#L17-L21), once per bind. The helper could not [choose under Monad alone](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind/Choose.cod) even when the caller had Alternative evidence.

The [parser receiver](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind/Bind.inc#L7-L24) uses two lexical delivery cells. Rejection unwinds to the current guard. The library retains consumption and eligible hints before propagating the failure. In the [96 comparisons](https://github.com/e-wrks/cod-seed/tree/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind#scope-of-the-96-observations), passing a failed reader's placeholder value to its continuation changed 68 traces. Simply skipping that continuation also falls short if a later empty success erases earlier consumption. On `ar` the extra y test produced a committed failure at 2.

For whole-arm retry with both choices prepared, the 48 cases used a [test-only requirement](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind/Scope.cod) and its supporting code, 43 lines altogether. A [20-line wrapper](https://github.com/e-wrks/cod-seed/blob/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind/Decorate.inc) instead ran the outer choice explicitly. Both restored the entry on retry. A free factory stopped at 110:21. These runs leave a standalone `attempt` on a ready action open.

The experiment used nominal markers and scalar intermediates. At ea04010 a [borrowed intermediate](https://github.com/e-wrks/cod-seed/tree/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind#evidence-lifetime-and-limits) stopped even for a one-slot view. When the producer selected [the other tree](#which-tree-reached-the-continuation), a concrete receiver scored 18, then 15 after the cleanup edit. Looking up the original node from the same owner gave 12 both times. The later [fixed-owner comparison](#can-a-fixed-owner-supply-the-whole-intermediate) uses a different continuation declaration. A single generic helper covering both modes remains open.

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

The parser author wants new traced actions to work without editing the existing operations. Give [the cap](../spec/Calls.md#cap-declarations-and-parameters) a ceiling and the head a cap parameter. Omit checked departures here.

```cod
export knowhow Parser[cap M] ∀[Monad[M], Alternative[M]] {
    export proc attempt(action rule:[-> A] with M in G)
        -> action[-> A] with M in G ∀[A, owner G]
}

proc run(action p:[-> bool] with TextParser in G) -> bool
    ∀[const owner G] {
    return p()
}
```

Consider `Monad[TextParser]`, `Alternative[TextParser]` and `Parser[TextParser]`. Adding an implementation or changing a helper's body must leave the admission test for a new receiver stable. Under the [earlier list proposal](https://github.com/e-wrks/cod-lang/blob/dbabedfa4fc0408668c0f6316dc3a81edd1cbfa4/spec/Calls.md#head-prerequisites-and-implementation-environments) there could be several competing places to look. Use the cap's canonical symbols throughout. Infer the actual requirements of each operation body separately.

| Receiver after local discharge | TextParser permits input_rule and reject | Add trace only to the cap |
| --- | --- | --- |
| Constant false | Admit | Admit |
| Reads `@input_rule` | Admit | Admit |
| Also calls a helper needing `@trace` | Reject at the binding with the outstanding use | Admit even if no library operation mentions trace |
| Definitely installs `@trace` around that use | Admit | Admit |
| Requires an unrelated symbol also spelled `@trace` | Reject | Reject |

The extra flexibility has a cost. When run knows only the wider cap it must account for all three symbols, even if a particular call passes the effect-free f as p. Supplying only input_rule and reject then leaves trace outstanding. A local trace installation covering p's invocation discharges that use. Installing it only when constructing the action cannot do so. An unused permission is legal. An undeclared outstanding demand is an error.

Use the [input view](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/native/Commit.cod) to exercise actual supply. Construct before installation. Invoke under the outer handler, inside a shadowing scope and again after restoration. Repeat with rejection, a checked exception, cleanup and `effect return`. A retired installation cannot satisfy the transferred target. Give the factory a separate immediate demand. Constructing the selection must account for that demand even if no one calls the action.

Exercise two visible overloads with `@trace` used only in the one that will not run. Its requirement still participates under the [pre-2.0 rule](../spec/Calls.md#incoming-bindings-and-checked-departures). Discharge definitely supplied symbols per use. A handler covering one call cannot cover a later call outside its scope.

## What an interface must retain

Compare an inferred factory result and a written `action[-> bool] with Parser[TextParser] in G`. Across independent normal paths, hide two different parser receivers behind one public promise. Exchange one return for a predicate. Both the explicit and the inferred form must reject inconsistent delivery at the producer even with no client. Verify compatible assignments and a bad replacement of an unread typed action field. A prepared pair must keep the previous receiver after a field replacement and backing move. A fresh read uses the new selection. Use a local rebind as an independent test.

Preserve the [earlier nominal, free and bridged designs](https://github.com/e-wrks/cod-lang/blob/dbabedfa4fc0408668c0f6316dc3a81edd1cbfa4/design/ActionReceiverConstraints.md#what-an-interface-must-retain) as controls. Use explicit cap assertions on the external receiver. Check imported and renamed operations, the original fixity, repeated use and an incoherent overlap. Measure the costs of the public contract, adapters, retained evidence, generated operations and application edits. Preserve failure and cleanup if a later operand departs or allocation is refused. Use one imported bind and one generic helper for both computation families. Do not enumerate receiver pairs in the consumer.

The [paired reference](https://github.com/e-wrks/cod-effects/blob/2e54efc/papers/examples/CommittedBind.hs) records entry offsets. On `ab`, consume `a` then miss `r`. Expect failure at 1 with (10,0), (20,1). An unconditional retry can give the same failure and cursor with an extra (30,1). Wrapping the entire left in attempt permits (30,0) and success at 1. Keep `ar`, `bb`, the two grouping diagnostics, independent runs and hints. [Losing model](https://github.com/e-wrks/cod-effects/blob/ffc03b6/papers/OsOP.md#when-the-right-type-makes-the-wrong-call)

### Decisions to revisit after the trial

* What is the cost of moving Boolean choice to `either`? Reproduce the 31 shipment observations, including the borrowed intermediate and explicit `join` after the import and call edit.
* Revisit the cost of the full cap ceiling if real callers repeatedly need redundant installations. Record admission and invocation separately.
* Test the same public Parser evidence through storage, an independent import and two changes of result type. Report a consumer that loses an established operation.
* Which behavior can the ordinary bind share? Require the exact observations above before concluding that a separate parser implementation is necessary.
