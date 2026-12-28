# Keeping a widget alive between panels

Hide an editor tab, close its panel while a redraw is pending, then restore the editor in a different panel. The user expects the same selection, scroll position and undo history. A second tab left in the first panel should close with it. Closing the restored tab should finally release the editor.

[Issue #141](https://github.com/e-wrks/cod-lang/issues/141) records the agreed plan for the [BUI milestone](ProductionCompilerRoadmap.md#buicod) of the future `e-wrks/cod` distribution. It covers the production compiler, bundled libraries and native providers only. The seed and booter have no part in this feature. The examples sketch the intended interface. The [v0.7.3 native handle rules](https://github.com/e-wrks/cod-lang/blob/v0.7.3/spec/NativeInterop.md#native-handles) are the starting point. This plan adds no released syntax or implementation claim.

## Hide, restore and close

Create a background collection in a scope covered by the live Application and enclosing both panels. The first panel already contains an editor under the bits key `id`.

```cod
view hidden := make here_dict[WidgetId, own handle Widget]();
{{
    view visible := first.children()
    visible.transfer(id, hidden)
}}
```

The loan of the first panel's children has ended. Close the first panel and open the second under the same Application. The background collection still owns the editor.

```cod
{{
    view visible := second.children()
    hidden.transfer(id, visible)
    visible.with(id) (editor) => {
        editor.request_redraw()
    }
    visible.remove(id)
}}
```

The final call returns an owning handle. Discarding that result disposes the editor. A caller can instead keep the result in a lexical slot or pass it straight to another collection. Either of the following snippets can replace the first `visible.transfer(id, hidden)` if the caller accepts detaching the editor before the destination is ready.

```cod
own handle saved:Widget <- visible.remove(id)
hidden.insert(id, saved)
```

```cod
hidden.insert(id, visible.remove(id))
```

## Which widget can move

```cod
handle type Application
handle type Widget
handle type Button <: Widget
handle type Panel <: Widget
```

| Question | Evidence to preserve |
| --- | --- |
| Can a button be drawn by an operation taking a borrowed Widget? | A declared nominal subtype relation. A provider must preserve the selected native object's identity, actual owner, access and remaining loan duration through the conversion. |
| Can a client keep a child created by `make handle T(...) in panel`? | A declaration `handle type T in Panel` supplies a borrow under that particular panel. The client cannot turn it into an owning result. |
| What has to survive a movable editor? | A constructor borrowing `handle within:Application` requires that actual Application through final disposal, including time spent hidden. |
| Who releases the editor? | Responsibility moves from the panel's child collection to a detached result, a lexical owner or the background collection. Exactly one holder is responsible at a time. |

Keep [borrowed handle forwarding](NativeInterop.md#borrowed-handle-locals-and-results) and [parent dependencies](NativeInterop.md#dependent-owning-handle-construction) intact. A movable widget needs an independent disposal obligation from creation. The provider can publish a new editor directly as `own handle Widget` with its correct concrete release operation. The borrowed subtype conversion gives no implicit conversion between owning slots, no writable slot covariance and no downcast. It needs neither inherited field layout nor general virtual dispatch.

A collection may receive the widget only if the original dependencies cover its retention and disposal. For BUI, keep both panels and the independent collection under the same live Application. Reject an unproved lifetime or a different Application even when the types match. A panel owns its remaining subtree. Prevent attaching a panel to itself or to a descendant before changing either membership.

## Lexical resource collections

Expose three builtin type families through the production libraries by re-export, preserving their [builtin identities](../spec/BuiltinModules.md#intrinsic-dependencies). The `here_` prefix describes a lexical binding. The provider manages the dynamic storage. Keep the existing [meaning of the view kind](../spec/Storage.md#results-admitted-by-the-view-kind).

| Initial member type | Use |
| --- | --- |
| `here_vector[own handle Widget]` | Keep children in layout order and select by position. |
| `here_set[own handle Widget]` | Hold each distinct native resource once, using resource identity. |
| `here_dict[WidgetId, own handle Widget]` | Select a visible or hidden editor by a stable bits key. |

Start with independently owning handles and suitable bits keys. A key is data. Access requires a fresh lookup through a live collection. A stale event must never select a replacement widget. Ordinary CoD containers can store IDs and application state under their [existing field rules](../spec/Storage.md#stored-fields).

Keep GUI handle bindings and collection views in fixed lexical slots suitable for registers or the stack. Prohibit retaining them in CoD-owned graphs, including through generic wrappers, sum arms, array elements and stored captures, even for a graph placed `in here`. Apply the restriction independently of escape analysis. A dynamic collection of arbitrary borrowed handles, references or views would need a lifetime contract for each retained loan. Exclude those element forms.

## Independent backing for each collection

Each independently constructed `here_vector`, `here_set` or `here_dict` manages its own dynamic backing. For example, hiding more editors can grow `hidden` without moving a sibling collection or the [DCG](../docs/Glossary.md#dcg) that stores editor state. [Graph growth](../spec/Regions.md#graph-edges-and-backing-movement) likewise leaves the collections in place. Each backing grows and releases storage independently, even within one lexical scope. They can share a native allocator. This needs no scope-wide resource arena or new language-visible owner kind. The graph's `ptr_bits` governs its edges. The provider chooses the native slot layout.

Keep the [lexical slots](../spec/Storage.md#lexical-records) fixed in size. A borrowed view such as `panel.children()` follows the lender's current storage throughout the loan. Two aliases must see the same membership after growth. Caching a copy of the previous buffer address and length can lose newly inserted editors. Keep internal slots private and lend the selected resource only for the callback. Ending a view loan releases neither backing nor members.

The enclosing scope takes one cleanup obligation per independent construction. Borrowing adds none. On normal or exceptional scope exit, each independent collection disposes the members it still owns, then releases its backing through the matching allocator. The actual Application must survive the last dependent disposal. The graph follows its own retirement rules.

## Ownership at each operation

Follow the [owning removal precedent](../spec/libraries/Collections.md#observation-and-removal) and [cleanup of dropped results](../spec/ResultsAndCleanup.md#structural-results-and-receiving-lists). The dictionary illustrates the operations. A successful ownership transfer moves one release obligation with the original resource and its dependencies. An ordinary handle argument still lends the resource. Growth or reordering inside a collection creates no new ownership.

| Operation | Planned outcome |
| --- | --- |
| `len`, `contains` | Return independent observations without lending a resource. |
| `with`, `visit` | Lend one selected member or each member in turn to a synchronous `here` callback. Each loan lasts for one invocation. A departure ends the loan and leaves ownership in the collection. |
| `remove` | Detach one member and deliver its original disposal obligation. Missing membership yields no handle. Dispose a dropped or abandoned result exactly once. |
| `insert` | Consume one owning input on successful insertion. A consumed local cannot be used or released again. A failed preparation leaves the original holder responsible. |
| `transfer` | Prepare the destination while the source still owns the member. Commit the handoff once. On failure preserve both memberships, order and visual attachment. |
| `clear` | Release each remaining member once, including any subtree it still owns. |

**Failure after removal.** In `hidden.insert(id, visible.remove(id))`, removal has already succeeded when insertion encounters a duplicate key or runs out of storage. The abandoned temporary is disposed. With a named owning local, that local retains cleanup responsibility on failed insertion. Use `visible.transfer(id, hidden)` when the editor must remain visible on failure. No operation silently replaces an existing owner.

A child loan cannot survive removal just because its panel is live. Prevent conflicting removal, transfer, clearing or ancestor disposal through any alias during a loan. A callback can request closure by ID. Apply the request after the last affected invocation has returned, including nested event delivery. End pending access before destruction and keep [native disposal](NativeInterop.md#native-handle-disposal) free of calls back into CoD.

## Production review

The compiler checks ownership transfer, lexical reception and cleanup. Library and provider code manage capacity, ordering, lookup and native attachment. This split avoids requiring a generic library author to implement consuming slots and unwind partial handoffs. The compiler needs no widget-specific rule. Ordinary graph collections keep their existing semantics. Revisit general user-defined resource storage when another client demonstrates a need beyond these operations.

Before specifying the public declarations, settle the consuming parameter and result forms, collection constructors and selectors, missing-key and failure reporting, and native handoff contract. Use the same checks through direct `cod` execution and a `cfe` executable. Carry these [counterexamples into CoD² proof research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research).

- Hide editor A with B still attached. Closing the first panel releases B once and A zero times. Restore A, verify its state and undo one edit. Discarding the final removal releases A once. Leaving A hidden through exceptional scope exit also releases it exactly once.
- Keep a second collection with one widget in an inner scope. Grow `hidden` through one alias and find the new editor through another. Grow the editor-state graph and check both collections again. Leaving the inner scope should release only the second collection's widget and backing. Restore the hidden editor and read its state.
- Fail destination preparation. Compare the visible editor after `transfer` with the detached local and the discarded temporary after the two `insert` forms. Check release counts through cleanup.
- Borrow a Button as a Widget. Reject a retained callback loan, a second consumption, a graph wrapper around a handle, a cross-Application attachment and a containment cycle. Close during a pending redraw and verify that no callback reaches a disposed or replacement widget.
