# What an action must preserve for the next operator

**Action composition** · [Decision #71](https://github.com/e-wrks/cod-lang/issues/71) · [Calls](../spec/Calls.md#capability-contracts-for-actions) · [Library signatures](../spec/libraries/Monad.md#capabilities-for-composition) · [Joint research question](https://github.com/e-wrks/cod-effects/issues/27)

The signatures use [#82](https://github.com/e-wrks/cod-lang/pull/82). Write `∀[…]` or `forall […]` for generic declarations and `where […]` for explicit call arguments. Earlier compiler observations retain their pinned inputs. In the owner examples, `Parsing` names a declared cap with the ceiling for that example. The action does not require a receiver subtype named Parsing. The examples below use [TextParser and Ordinary](#what-the-second-operator-needs) to vary the cap independently of the receiver.

The [verification baseline](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7851271137) separates the contracts from compiler coverage. The [public migration](../spec/libraries/Monad.md#migration-from-v060) replaces Boolean disjunction with `either` and requires cap evidence for bind and choice. The [earlier comparisons](https://github.com/e-wrks/cod-lang/blob/3c30624460bcc1f657beeb613aac6987b0f61abd/design/ActionReceiverConstraints.md) retain the exact historical sources and observations. In these examples, `using @s` in a cap includes the existing symbol. A member declaration would introduce a distinct identity.

## Reading a grammar under one cap

An inline frame gives its payload length before the bytes. The body reader needs that number to know where to stop. The grammar author can name the [cap](../spec/Calls.md#asserting-and-forwarding-a-cap) once on each independent reader and let the bind carry it forward.

```cod
Parsing::action frameLength = make InlineFrame(limit) in g
Parsing::action payload = make Body(false) in g
action countedFrame = frameLength >>= payload
```

Read the first line as “declare frameLength under Parsing.” Both actions are under the same nominal cap. Its [capability](../docs/Glossary.md#capability) bounds what either reader can ask of its caller. Each receiver supplies its own invocation contract. `frameLength` takes no arguments and `payload` takes one `UInt64`.

Suppose another cap includes exactly the symbols in Parsing. Changing only `payload` to that cap leaves its effect ceiling unchanged. The bind still fails because the two operands must agree on one cap. With both actions under Parsing, the third line needs evidence for `Monad[Parsing]`. Without that evidence the first two lines can still succeed and the third must fail.

The left qualifier also helps distinguish two questions. In `Parsing::@reject`, which symbol can a handler supply? In `Parsing::action`, which effects may the caller have to cover? The grammar can be assembled before the parsing session exists. If a reader needs a symbol outside the ceiling, reject its binding even in a session that happens to supply it. A handler active only during construction cannot cover rejection during a later invocation.

The [source rule](../spec/Source.md#cap-qualified-local-actions) leaves the opening parenthesis of a call with its callee. An earlier [comparison](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7864294352) needed nine extra separators for a parenthesized qualifier. The [decision](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7864852763) keeps the cap in the same position as in a symbol reference and leaves the single colon available for a written invocation signature.

## One grammar, fresh owners on each call

The [first choice trial](https://github.com/e-wrks/cod-seed/tree/75424c6/workloads/level-3/action-syntax-and-pcl) ran one imported choice at Boolean, integer and a nominal node index. The [node](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/cases/Tree.cod) is a branded integer. Returning the [whole three-field record](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/limits/Wide.cod) stopped at the receiver result. The [later reader](https://github.com/e-wrks/cod-seed/tree/67d54f2/workloads/level-3/action-invocation-and-dispatch#which-owner-supplies-a-result) delivered three independent fields and a six-word view in separate calls. The [imported choice](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/pcl/Alternative.cod) still used a one-word payload. These observations cover different paths.

Construct an expression grammar once in G. On a call, S owns the input, P owns the scratch session and N owns the surviving nodes. Consider the following [invocation signatures](../spec/Calls.md#owners-bound-at-action-invocation). SourceBytes and ParseSession come from pcl. Tree and NodeStore belong to the application.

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

A positional argument identifies a public slot. When branches disagree about that interface the factory author supplies one, even if every current caller happens to use labels.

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

Store the forwarded reader, save a selection, replace the field and invoke both readers. Give them steps 1 and 7 on sufficiently long inputs. Each must advance a fresh cursor by its own step, even after G moves. The [stored-action check](https://github.com/e-wrks/cod-seed/tree/35157c24d5e5ba128fbcb71c4fdc809e015c84bd/workloads/level-3/stored-action) covers local selections with one view input.

Bind a single reader to two fields, one declaring N and one declaring D for the same role. Both accept the same sole positional owner. Each rejects the other field's label even when the execution target is shared.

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

The two invocation signatures are [α-equivalent](https://github.com/e-wrks/cod-lang/blob/70563b384791f9959614500c4b4faad4d1ff6fbb/docs/Glossary.md#binders-and-equations). Renaming L to U and R to V preserves the ordered bindings. The first root still has two competing public names. The [inference rule](../spec/Calls.md#public-binder-names-on-an-action-result) requires the author to declare the result. Even one disagreement suffices. For a name conflict, point to both returns and explain the role, for example “The first root’s owner is called L in a and U in b. Declare the action result of chooseRoots to give this owner a public name.”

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

Let pair borrow from red and blue in that order. The positional and labeled calls agree through a [transparent relay](#forwarding-the-invocation-contract).

```cod
action selected = keep(chooseRoots(useA, first, second))
view one := selected(pair) where [red, blue]
view two := selected(pair) where [blue -> After, red -> Before]
```

Check both deliveries even without a caller. If b still takes `Roots[U,V]` but returns `Roots[V,U]`, reject the second delivery even with this declared result or a shared test arena. Point to `return b` and the declared result. For example, “The returned action must borrow before from the first input owner Before. The action b supplies it from the second owner After.” Reordering the binders cannot repair that dependency.

Compare all normal returns together. Adding a third branch cannot give a name to two roles whose public names already disagree. Diagnose that disagreement at the producer. An explicit signature can resolve names and positions only after the underlying dependencies agree.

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

The last row requires the selected target as well as the right owner. A continuation that looks up the context again can silently read the wrong tree.

#### Can a fixed owner supply the whole intermediate?

A reader returns a saved offset and a loan of the selected tree. Keep the targets and the receivers in G to isolate what the consumer actually receives.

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

Let the inspector recognize the spare by target identity. With `Ordinary` and its Monad implementation in scope, compare the [imported bind](../spec/libraries/Monad.md#invocation-contracts-under-composition) with ordinary named reception. Keep the same receiver owner g throughout.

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

#### Can one Monad handle a view and a value in the same chain?

Scale the inspector's score by ten. The caller wants the [same operation](../spec/libraries/Monad.md#invocation-contracts-under-composition) at both steps. In this client all three actions have the same cap and receiver owner and no checked departures.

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

The [bind decision](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7841770330) requires one [`Monad[M]`](../spec/libraries/Monad.md#capabilities-for-composition) to support both handoffs. A scalar-only provider fails the first one. A fixed view argument fails the second. Each continuation supplies its own formal.

The [mixed execution](https://github.com/e-wrks/cod-seed/tree/5810ea34495626eadd4460033afa156d87d520c3/workloads/level-3/bind-passability) obtained both answers with a private encoding. Native checking of the written existential parameters remains a separate obligation.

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

Under the [reception rules](../spec/ResultsAndCleanup.md#reception-under-a-view-binder), `view a:A := x()` also works when A is a scalar, a loan, an action selection or a labelled structural result. In the last case `a` names the received components as an anonymous lexical record. The [earlier return-only design](ConstructionAndAcquisition.md#product-shape-and-permitted-uses) required a receiving list. Keep that form for explicit selection of outputs. Preserve nested paths such as `a.hit.root` when flattening lexical storage. A matching layout alone cannot initialize another nominal view or split one argument into several.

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
cap Pricing { using @factor }

action pick:[-> action[-> UInt64] with Pricing in g] with Ordinary in g = picker
action drop:[action[-> UInt64] with Pricing in g -> UInt64] with Ordinary in g = discard
action test = pick >>= drop
```

In [the bind comparison](../spec/libraries/Monad.md#invocation-contracts-under-composition), M is Ordinary, A is the entire `action[-> UInt64] with Pricing in g` and B is UInt64. The outer call to test invokes pick and drop once each on success. Let drop return 7 without calling its input. This path needs no factor. Resolving `Monad[Ordinary]` supplies no `Monad[Pricing]` evidence, and the caller needs none to pass the selection.

Change drop's body to call its input. An outstanding factor now exceeds Ordinary's empty ceiling. Supplying the factor **inside** that body can discharge it. With a receiver multiplying 115 by the current factor, local supplies of 10 and 2 should give 1150 and 230. Merely supplying it around construction cannot justify an invocation after restoration.

**What the type preserves.** Check the [complete invocation contract](../spec/Calls.md#structural-parameters-for-an-invocation), nominal cap, promised operations, checked departures, actual receiver owner, access and lifetime through each substitution. A generic relay can forward this selection without learning how to call it. A local receiver cannot escape by instantiating A. A typed field still needs a same-owner selection. Equal result types and equal incoming symbol sets cannot erase different cap identities. An action can occupy one position even when its invocation has several inputs or fresh owner roles.

**The effect and the action.** A request such as `behave @reject()` lets a surrounding [synchronous handler](../spec/Calls.md#bottom-returning-here-symbols) interpret rejection. [Algebraic effects](https://arxiv.org/abs/1312.1399) concern operations and their laws, with handlers supplying interpretations. Passing the computation as one argument is a separate question. The [CoD paper](https://github.com/e-wrks/cod-effects/blob/5c56c3ed9a206e944b23128c9ce3507f54b923e6/papers/AlgebraicEffectsIsAllYouNeed.md#the-cod-parser-as-an-application-of-the-parsing-hlvm) distinguishes a saved rule from each run's environment. Forwarding an action does not save the current rejection destination.

An effectful factory still has immediate obligations. If it reads `@setup` to select a receiver, discarding its result cannot excuse that read. Conversely, passing a selection through two generic relays requires neither a call to the selected method nor a supply for its future invocation.

#### Can a generic helper invoke just one layer?

A customer selects an offer before the quantity is known. Replacing the catalog entry changes a fresh selection. Editing the original price changes the answer of a saved selection.
```cod
using symbol "std:io" @print
val symbol @tier:UInt64;
val symbol @units:UInt64;
region Shop {}
cap SelectRate { using @tier }
cap Price { using @units }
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

**Two ways to get the cap wrong.** Change only the result of selectRate to `with M`. The body promises M and delivers N. Reject at the return even if no client calls the helper. Alternatively use M at both layers throughout the signature and remove N. The body is consistent, but the call with distinct SelectRate and Price must fail.

To isolate nominal identity, give both caps the same sole symbol. Change the price calculation to read `@tier` and install two there after selecting under zero. The two distinct cap declarations still fail the second check. A fresh variant using one cap consistently at both layers should pass and read the later two. Matching the cap at both layers does not bind a value to future invocations.

The [two-layer comparison](https://github.com/e-wrks/cod-seed/tree/7b7f1921693f42d11591927972e1b21864cfa0e2/workloads/level-3/nested-caps) checked these outcomes with one owner and the earlier declaration spelling. The generic helper preserved each cap independently. A discarded selection still required tier.

#### What does a live order promise?

A customer wants to keep the selected price for one order and let a second order consult the catalog each time. The [released join](../spec/libraries/Monad.md#operation-families) does the latter. Try an explicit presentation of a receiver that performs the same two calls. Keep the definitions of Rate, Offers, selectRate and order above.

```cod
cap Invoice { using @tier, using @units }
data Checkout[owner G] {
    action offers:[-> action[-> UInt64] with Price in G] with SelectRate in G,
}
proc (const Checkout in G).(())() -> UInt64 ∀[const owner G] {
    action chosen = selectRate(self.offers);
    return order(chosen)
}
```

Replace the body of demo after binding list with the following statements.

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

The [live order comparison](https://github.com/e-wrks/cod-seed/tree/46d2c6f941d965f9771a3e8006844e338129f360/workloads/level-3/joined-cap) gave **230, 238, 150, 225, 357** under the earlier cap spelling. Each live order selects again. Each saved order reads the original receiver's current price.

* Omit either tier or units from Invoice. Reject the unused presentation even under both supplies. Install tier inside Checkout before selecting and a fresh presentation under Price should work. The caller still owes units.
* Add audit only to Invoice. Both `live()` and `order(live)` need the supply, even when the body never reads it. Construction remains possible without audit.

A field or local replacement changes the next read. A previously composed action keeps its own selection. A right-hand side such as `chooseMarket()` must meet its immediate requirements before the write. If cleanup fails, the previous selection survives. Check each future call with the cap of the result it actually receives.

#### What must a generic caller supply?

An order has two charges. The first call installs the item quantity. The second installs the number of boxes. The library knows the invocation signature of both actions. Each cap determines what its call may need. Try this proposed client under the [invocation rule](../spec/Calls.md#head-prerequisites-and-implementation-environments).

```cod
using symbol "std:io" @print
val symbol @units:UInt64;
val symbol @boxes:UInt64;
region Shop {}
cap Items { using @units }
cap Freight { using @boxes }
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

A [private comparison](https://github.com/e-wrks/cod-seed/tree/216b763f7d1e09f498b4ed12d70fa360f3c123e9/workloads/level-3/cap-invocation) used one generic charge with the earlier spelling. A composite can [reenter the same helper](https://github.com/e-wrks/cod-seed/tree/c1e6ed7fc4eeea19fb7e708268f7e448a9dc2a99/workloads/level-3/cap-reentry). Using one saved selection in both slots causes two visits. Sharing the receiver does not authorize sharing the answers.

#### Does handler order matter?

Let feed install token nine and add ten after its child succeeds. Let guard handle a rejection with 41. The same reader rejects on nine in both orders. With feed outside, guard returns 41 and feed adds ten. With guard outside, rejection skips the addition. Even with zero added, [cleanup distinguishes the orders](https://github.com/e-wrks/cod-seed/tree/a2499c01953e3f646fa9a67876f66f202e4d7102/workloads/level-3/handler-order). Under ambient five, the inner guard drains under nine, while an outer guard drains after restoration to five. Equal incoming requirements cannot justify exchanging the wrappers.

#### Which token reaches the fallback?

Let the failed probe report the offending token. A replacement action reads the current token. Report both numbers in one result. Here is a proposed caller with the callback supplied by demo, which stays live across the [explicit transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer).

```cod
using symbol "std:io" @print
here symbol @reject(site:UInt64) -> ⊥;
val symbol @token:UInt64;
region Grammar {}
cap Reader { using @token, using @reject }
cap NeedsToken { using @token }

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

If the deferred block returns 42 after printing 29, both answers become 42. Only ordinary return prints 30. Cleanup replaces the pending transfer before the replacement can run.

Remove the outer five. Transfer must reject because the local nine expires. Ordinary return can rely on nine when every invocation is covered. The [callback comparison](https://github.com/e-wrks/cod-seed/tree/430e2c75cbe85a6b9fc163c73eb3d5fc0de81d5e/workloads/level-3/fallback-entry#supply-at-the-callback-entry) used the earlier cap spelling.

The [bounded proof](https://github.com/e-wrks/cod-seed/tree/430e2c75cbe85a6b9fc163c73eb3d5fc0de81d5e/workloads/level-3/fallback-entry#the-bounded-proof) handles one local first `here` formal. For each scalar requirement, every reference must be accounted for by a covered direct ordinary invocation. Inside a synchronous handler the supply must already cover installation of the handler. A separate argument read, an uncovered branch or a transfer still needs its own proof. Forwarding, delayed use and multiple `here` formals gained no coverage.

To observe preparation separately, replace `nextStep(at)` with `nextStep(record(at))`. Let record print `60:UInt64 + site` and return `site + @token`. Put the replacement in a second owner and have it add seven to the current token. Both paths print 69 once and prepare 18. Ordinary return gives `69 30 29 1816`. Transfer gives `69 29 30 1812`. If cleanup returns 42, the traces become `69 30 29 42` and `69 29 42`. Cancelling entry preserves the effects of preparing the argument.

### Which choice can forward a result?

The [unary reader](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Mini.cod) gives 41 on `a(c)`. Reject `a <|> a` because both children still need c. The [adapter](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/invocation/Bridge.cod) supplies a context inside a niladic leaf. Count those seven adapter lines. The [two niladic leaves](https://github.com/e-wrks/cod-seed/blob/67d54f2/workloads/level-3/action-invocation-and-dispatch/limits/TwoErrors.cod) should compose with `Syntax | Build`. At 67d54f2 construction stopped at 16:23 even though each self-pair worked. An exception on the left must skip the right.

Try ordinary return through a library-owned synchronous rejection boundary. Each child can deliver directly to the pending destination. On any ordinary left rejection, preserve the diagnostic and restore the checkpoint before trying the right. The [existing choice](https://github.com/e-wrks/cod-seed/blob/67d54f2/booter/library/pcl/Choice.cod#L220-L260) still has work after a right success.

* On input `z`, let the left expect `x` at offset 0. The right succeeds with 0 without consuming. A subsequent ordinary token failure expecting `y` at 0 should include both `x` and `y` through [hint propagation](https://github.com/e-wrks/cod-seed/blob/67d54f2/booter/library/pcl/Choice.cod#L87-L106).
* Let the right consume `z` and return the same 0. The subsequent failure expects only `y` at 1. A failed cleanup must prevent publication in either case.

In the [private retry procedure](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits/Pending.inc#L39-L53), pass the session and saved diagnostic as explicit loans. After an empty miss, `return right()` lets [`if returning ()`](../spec/ResultsAndCleanup.md#inspecting-a-pending-return) merge the hint without binding the payload. With `effect return right()` only the bare `if returning` runs before the wrapper retires. The right reader still returns 0, but the following failure loses `x` at 0. A transfer therefore needs a surviving boundary to perform the merge.

When [wrapper cleanup fails](https://github.com/e-wrks/cod-seed/tree/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits#pending-return), the caller keeps 41 in both cases. Under ordinary return the right reader already ran and may have consumed input. The failed cleanup cancels a transfer before that reader enters. Keeping the destination unchanged does not restore the cursor.

### Which rejection survives the next choice?

Take three ready parsers in g with [Alternative evidence for TextParser](../spec/libraries/Monad.md#capabilities-for-composition). The first can throw Syntax, the second Build. The last succeeds with 0. Construct both groupings before invoking either.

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

Finally let first consume `z` before expecting `x`. Both groupings [restore entry](../spec/libraries/Parser.md#backtracking-at-choice) and start second at 0. The [failure at 1 cannot supply a hint at 0](https://github.com/e-wrks/cod-seed/blob/4dfe42f3d70225160f6d086b4959591f22ea0499/booter/library/pcl/Choice.cod#L177-L196). Without labels and with an empty last success, the following failure expects only `w` and `y`.

The [choice controls](https://github.com/e-wrks/cod-seed/tree/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits) exercised checked departures separately from the inner label adapter. Count that adapter when evaluating the whole grammar.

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
    export val @state:Int64,
    export here @abort() -> ⊥,
}
export cap Tracing { export proc @trace(offset:UInt64) }
export cap Service extends BaseCap, Tracing {
    using @requestId,
}
export cap Monitor {
    using @requestId,
    using BaseCap::@state,
    using BaseCap::@abort,
    using Tracing::@trace,
}
export cap Audit { export val @state:Int64 }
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

Remove only `export` on BaseCap's `@state`. The defining module can still read and install the symbol. Its named default selection now fails. After removing that selection, the client's `BaseCap::@state` read and installations through either `Service::@state` or `Monitor::@state` still fail. The wildcard on Service now skips the name. Both caps retain the same state requirement. An installation of `Audit::@state` satisfies neither. [Private parser context](ParserCombinatorLibSupport.md#keeping-the-current-session-private)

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

For three leaves, parser choice stops on the first false at 10. Ordinary retry visits 10, 20 and 30 and returns true. The public operation determines which rule applies.

### What did this reader do?

Keep the effect-free reader p from the example above. Invoke `parsed` directly, then invoke it again as the right operand of `retried`. On input `y`, x expects `x` and misses. Let fallback print 30 and return true. Start the first call with an empty success. In this variation of the [private caller](https://github.com/e-wrks/cod-seed/blob/15c7a1d9aa56c7bc814dffb3226cdfa423915c3d/workloads/level-3/boolean-retry/Common.cod#L40-L62), both calls must return false without printing 30.

```cod
action parsed = p <|> fallback
action retried = x <|> parsed
```

Both calls must succeed on false without entering fallback. In the second call, leaving the outcome of x in the session can cause even a pure true to enter fallback. A child that always writes its own outcome hides this error.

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

The order matters. [Sequencing](https://github.com/e-wrks/cod-seed/blob/7944c95e36458366d87329c3fd28a293fd51332b/booter/library/pcl/Choice.cod#L75-L131) checks the previous outcome and saves consumption and live hints. Only then does the continuation start with empty success. A pure conversion leaves the hints eligible. The sequence retains the earlier consumption. Under the earlier commitment rule, moving the second initialization before that check let fallback 60 run on `ar`. A rejecting reader still records failure before invoking `@reject`.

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

The [`Monad[M]`](../spec/libraries/Monad.md#capabilities-for-composition) has one parameter. A and B are local to `(>>=)`. In this independent consumer the first bind uses A and B. The second uses B and C. The two composite receivers can have different representations. The same M and the same evidence for sequencing suffice.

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
| `ab` | None | a(0), read_r(1), fallback(0) | true at 1 |
| `ab` | Run changed alone | a(0), read_r(1) | Missing r at 1 |

The first two rows distinguish a rejection from an answer at the same cursor. In the [private scalar control](https://github.com/e-wrks/cod-seed/blob/cc0b75692084bdeae59f0f1b138e40faa5c742b5/workloads/level-3/choice-exits/Flag.inc#L1-L9) a reader can return false after recording either outcome. Passing that scalar unconditionally to `read_r` after **both** readers miss would let it consume `r` and produce a spurious success. In the [proposed protocol](../spec/libraries/Monad.md#parser-choice-and-sequencing), the rejected choice leaves through `@reject` without delivering a Boolean. Keep the test if a library translates between the two protocols.

Now try `(changed <* need_y) <|> fallback` on `ar`. The left sequence consumed two bytes before missing y. Choice enters fallback at 0 and returns true at 1. Move the final check outside, to `(changed <|> fallback) <* need_y`. Now changed has already succeeded with false. The miss at 2 stands and fallback never runs.

The [earlier shared helper](https://github.com/e-wrks/cod-seed/tree/ea04010609c25506a8b3513188453942e012c473/workloads/level-3/shared-bind) needed an adapter to retry a whole arm. Keep its measurements as a historical control. Verify the full chain with the written argument witnesses and a borrowed result separately.

## One grammar across the library boundary

Use an independently compiled `monad`, a parser library and an application. Require one generic helper above and one imported choice family. Compare the [manifest](https://github.com/e-wrks/cod-seed/tree/f4a54cc/workloads/level-3/declarative) and its copy and reorder edits with Megaparsec 9.8.3. The target fragments assume initialized rule operands. Keep the grammar's AST result type independent of its parser receivers.

```cod
action declaration =
    Note <|> InlineFrame <|> FrameReference <|> CopyReference <|> Route

action frame_name = keyword("frame") *> identifier("frame name")
action inline_name = frame_name <* lexeme(byte(91:UInt8))
action payload = size >>= take \ limit
```

The [installed control](https://github.com/e-wrks/cod-effects/blob/06e4698/papers/examples/BoundPayload.cod) binds a byte limit during construction and reads a decimal when invoked. Both installed stages gave offsets 3, 3 and 2 for `2xx`, short `3xx` and `1xx`. A successful decimal is a fixture precondition. The real production must reject malformed lengths without entering the dependent reader. Preserve the separator policy, the zero-length case, a required payload byte, the farthest failure location and recovery into the next declaration.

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

The [Megaparsec reference](https://github.com/e-wrks/cod-effects/blob/2e54efc/papers/examples/CommittedBind.hs) records entry offsets. On `ab`, consume `a` then miss `r`. The reference's plain choice stops at 1 after (10,0), (20,1). The reference with `try` and the default pcl choice should both enter (30,0) and succeed at 1. Entering (30,1) would retry from the wrong place. Keep `ar`, `bb`, the two grouping diagnostics, independent runs and hints.

### Verification against the caller

Check the shipment observations, including borrowed results, after moving ordinary Boolean retry to `either`. Check the same public Parser evidence through storage, a library import and two changes of result type. Measure any repeated installation or adapter costs in the [complete grammar](https://github.com/e-wrks/cod-effects/issues/10). Reopen a design choice when a caller exposes a conflict or a material cost.
