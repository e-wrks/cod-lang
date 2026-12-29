# From a completed parse to a shared graph

[Language contract](../spec/Transfer.md) · [Field list](../spec/Source.md#transfer-declarations) · [Decision #105](https://github.com/e-wrks/cod-lang/issues/105)

## A complete line

The [manifest reader](https://github.com/e-wrks/cod-seed/blob/5124c7f68100494739e596b9168c42bb8af99775/workloads/level-3/parser-authoring/Regular.cod#L85-L99) keeps one scratch node in the parse session and one result node in the caller's region. Use the [pcl span](../spec/libraries/Parser.md#byte-positions-in-a-revision) for its two endpoints.

```cod
using "pcl" ByteSpan
data Node { extent:ByteSpan, name:ByteSpan, value:ByteSpan }
```

After installing the draft, the intended reader can finish with one write to the result.

```cod
val first <- offset()
val empty <- plan.read()
end_line()
scratch.extent.first <- first
scratch.extent.past <- scratch.value.past
root <- scratch
```

After `copy spare from first`, the six offsets are 0, 21, 5, 10, 16 and 21. The next line, `copy x from y junk`, parses both identifiers before failing at byte 36. If we publish before `end_line()`, recovery sees the rejected name and value. Waiting keeps the previous node readable even after scratch closes. Source access still requires the corresponding revision.

[The first-stage comparison at 5124c7f](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7885443424) used six scalar writes. It rejected the single transfer and even the smaller `root.name <- scratch.name`. Both are already covered by [v0.5.2 bits payloads](https://github.com/e-wrks/cod-lang/blob/v0.5.2/spec/Storage.md#bits-payloads). The graph cases below are language acceptance examples for the next compiler work.

## Two paths to one child

Suppose a result names its first and last token. For one token the two names must select the same token. For two distinct tokens with the same spelling they must remain distinct.

```cod
data Token { code:UInt64, ptr next:Token }
data Range { ref first:Token, ref last:Token }
transfer Token { next }
transfer Range { first, last }
```

For `out <- input`, test the following with already initialized destinations. Repeat with their old topology reversed.

| Source | Required after success |
| --- | --- |
| Both fields select A and A.next is null | `out.first is out.last` and `out.first.next is null` |
| A and B each have code 41 and A.next selects B | `out.first is not out.last` and `out.first.next is out.last` |
| A.next selects B and B.next selects A | Following the two mapped edges returns to the first destination token. |

Copying each child independently splits A in the first case. Unconditionally retaining old targets can merge A and B in the second. Even a forward lookup by source identity would allow the merge if two misses both claimed the same old destination. One simple implementation reserves a fresh child for each new source. A more selective one can reuse an eligible child while ensuring it has no incompatible claim. The observable test compares paths after transfer. It cannot require a particular allocation count.

Compare an unlisted `ref` to a bits target. An ordinary write through `out.first.code` changes a number. A transfer of a listed `first` may replace the edge. An alias held by another caller keeps its target in either case. The alias may see a permitted update to that target. No replacement by itself authorizes a call to `spare`.

## Copy the stored payload once

A token's ctor can transform its input. [Intrinsic transfer](../spec/Transfer.md#intrinsic-transfer) takes the resulting payload, even when it must reserve the destination child.

```cod
data Tag { code:UInt64 }
func Tag(raw:UInt64) { code <- raw + 1 }
data Tags { ptr first:Tag, ptr last:Tag }
transfer Tags { first, last }
```

Given two writable regions `s` and `d`, start with no child in `d`.

```cod
const ref tag = make Tag(40) in s
const ref src = make Tags in s { first = tag; last = tag }
const ref dst = make Tags in d { first = null; last = null }
dst <- src
```

Both destination pointers must select the same child in `d`. Its code is 41. Passing the stored 41 through `Tag` again would give 42. Calling `Tag()` would require a nonexistent overload. A trace must show exactly one ctor entry at the original `make Tag(40)`, including when a later transfer can reuse the destination child. A bare reservation and a reused slot both receive the stored payload.

## Tying a required cycle

A circular list cannot use null as an intermediate value for a required `ref`. Consider a source with two links A and B. A.next selects B, and B.next selects A.

```cod
data Link { key:UInt64, ref next:Link }
transfer Link { next }
```

Let P be the destination root. The transfer registers A to P before following A.next. It establishes Q for B and registers B to Q before following B.next. Looking up A supplies P's identity. Q can bind its next field to P while P is unfinished. P can bind its next field to Q. Both objects become readable once their keys and both edges are initialized and the required cleanup succeeds. The same walk on a self-loop needs only P.

Here is a handwritten alternative to `transfer Link { next }`. It always constructs a fresh target for an unseen child. The argument to `register` is an established identity, and the recursive `(<-)` call supplies its initialization.

```cod
using "cod/lang" var @transfer

proc (<-)(init dst:Link in D, src:const Link in S) -> void
    ∀[owner D, const owner S] {
    dst.key <- src.key
    const ref child = src.next
    case @transfer.lookup(child) of {
        ref peer:Link in D -> { (dst.next = peer):void }
        null -> {
            ref fresh:Link, {
                fresh = make Link in D
                @transfer.register(child, fresh)
                fresh <- child
                dst.next = fresh
            }
        }
    }
}
```

The hit arm can install an edge. Replacing it with `dst.key <- peer.key` requires readiness that the lookup alone cannot prove. Replacing the recursive call with a second registration leaves the new target unfinished. Both edits must fail. The [ref group](ConstructionAndAcquisition.md#in-place-construction-in-a-ref-group) and [init formal](ConstructionAndAcquisition.md#init-destinations-and-declared-place-aliasing) describe distinct duties. The call must fill its original target even when the caller supplied an existing one.

## Moving an inspection history

In the [E42 migration](DomainLanguageDesign.md#trying-a-new-ontology-against-production-data),
two occurrences of F share a proof. Only the second occurrence on copy C7
has a reported defect. The agent writing the migration has two jobs.

* **Map the changed business records.** Read the inspection through the
  [stable schema](CodProjectStructureAndPkgMgmt.md#keeping-production-and-experiments-in-one-build).
  Construct an assertion in the candidate that names C7, E42, catalog
  revision 17 and position 3. Connect it to the candidate occurrence and
  retain the inspector and the source record key. A report naming only F
  supplies no position. Keep it unresolved even if a traversal visits
  position 1 first.
* **Transfer the unchanged graph where the types permit it.** Suppose
  both schemas use the same concrete proof and approval types from a
  common package. Transfer the proof graph in one participating
  [transfer session](../spec/Transfer.md#transfer-session). Register
  each mapped root before descending. Both paths to the same proof can
  then reuse one destination proof. If an approval points back to its
  proof, an unfinished hit supplies identity for that edge. Reading the
  payload must wait for [joint initialization](../spec/Transfer.md#joint-initialization-and-failure).

The distinction matters even when the two branches declare identical
fields. For a source of concrete type T, `@transfer.register` requires
a target of that same T and `@transfer.lookup` returns a nullable selection
of T. A readonly source suffices. A dependency alias cannot turn a stable
inspection into a different experimental type. The program must maintain
any correspondence it needs between those records. A general typed
correspondence across schemas remains open.

Reopen the [candidate](ConstructionAndAcquisition.md#keeping-a-stable-database-in-service)
after releasing the migration's source mapping. Check for two distinct
occurrences, one shared proof and a back edge to that proof in the
candidate. Copying each path in a separate session could duplicate the
proof. Merging equal-looking occurrences could lose the position of the
defect. Neither error is visible in a check of the proof's contents alone.

## Choosing a policy

Use the short declaration when the result must reproduce sharing. Use a handwritten `(<-)` to intern tokens by spelling, reuse a particular application object, convert between representations or publish a fresh version only after complete success. Interning intentionally merges identities. Such a policy must take responsibility for that part of the graph rather than claim the default correspondence.

In an ordinary product that writes through two existing references, `dst.x <- src.x` followed by `dst.y <- src.y` can expose the first write to the second read. With crossed references to 10 and 20 both end up as 20. Mapping both edges must preserve the distinct targets and their incoming values. A transfer session alone cannot save an unread payload from an overwrite. An implementation can reserve fresh children or retain needed inputs before updating overlapping storage.

## A failed child allocation

Suppose an outer construction in D selected manager M. The Link method requests `make Link in D`. That request uses M even when the helper calls the owner by another name. A nested construction with `by noreuse` uses fresh storage for its dynamic extent. If its reservation fails, the enclosing handler again sees M. A separate owner keeps its own selection. [Managed construction](ConstructionAndAcquisition.md#managed-backing-construction)

Now suppose P was reserved successfully and Q failed during initialization. The operation cannot publish the pair or let a handler obtain a completed Q from the session. P's reservation and any earlier valid writes may remain. Releasing a newly acquired whole region still follows its acquisition contract. Inside an existing owner, a policy that can prove exclusive retirement may offer an eligible extent to its paired manager. Dropping the map alone proves no such thing.

## Checks for the compiler and library

* Change the two actual owners independently. Exercise two regions, lexical storage and a call through a renamed helper. Grow either backing after registration. Recheck `is` and the destination values after the source closes. Try two equal locator numbers in different owners.
* Exercise the two-token example with one old child, two old children and a missing optional child. Check a fixed slot separately from a readonly target. Reject a missing or ambiguous child operation with the containing field path. Check a stored callable, an owning resource and a changed sum alternative without a suitable policy.
* Reject an unbound peer, reading through a newly installed edge too early, wrong-owner registration, conflicting pairs, missing initialization, and a second initialization of a completed peer. Check that an explicitly written transfer after registration actually runs. A second outer operation starts with no prior mappings.
* Fail the second reservation, a child body and its cleanup independently. Catch a failure inside a policy and verify that no abandoned entry can be retrieved as a successful child. Do not expect an allocation rewind. Check a nested `by noreuse`, two registered managers in one owner and a distinct owner. Restore the enclosing selection even on failure.
* Exercise a typed bits field with a unit or brand. Preserve the [fraction constraints](FixedWidthFractions.md) when fixed-width fractions become available. A transfer cannot reinterpret units or copy representation padding as value data.
