# Regional graphs and persistent images

## Graph edges and backing movement

A backed regional or lexical graph stores an ordinary `ref` or `ptr` field as an unsigned byte offset from the start of its own actual backing. The reserved prefix includes magic bytes. Every addressable payload, field and root starts at a positive aligned offset. A nullable link uses zero for absence. The same target has the same offset from every stored field in that backing. Stored same-owner edges can express self-links, cycles and shared targets. A target in a different owner cannot be installed in that field. An explicit graph transfer can construct an eligible target in the destination owner.

Each intrinsic region fixes its 32- or 64-bit graph format at construction. A 32-bit graph spans at most 2³² total bytes. Extent and exclusive-end checks must handle an end of 2³² without wrapping. A helper traversing an interior target must support the backing's actual format. Each full lexical owner chooses the first applicable width from its own `owner here(...)` declaration, the defining module's `default (... -> ptr_bits)`, the compilation's `--ptr-bits` option, then the language default of 32. A private backing can move on growth. Resolve live selections through the owner’s current base and preserve target identity, offsets, lifetimes and access. Growth never widens graph links in place.

Explicit resize is a consuming replacement operation. Check borrow and ownership obligations across its consumption boundary. A successful replacement has its own ownership obligation. The operation’s different failure points determine who still holds the input.

| Boundary / outcome | Input ownership | Returned ownership |
| --- | --- | --- |
| Argument evaluation or conversion fails before entry | This call has not consumed an existing named input; earlier explicit argument effects remain. | None. |
| Callee entry | Caller binding is consumed; callee receives cleanup responsibility. | None yet. |
| Validation/allocation/processing fails after entry | Callee cleans up resources it still owns, including the input or a prepared replacement as applicable. Input ownership is not restored to the caller. | None. |
| Normal result selected, but required cleanup fails | The selected owning result is abandoned and released exactly once. | None. |
| Successful completion including required cleanup | Old input has been replaced/retired under resize's contract. | Caller receives exactly one owning result. |

## Nested regions

In `region child:const Module = pkg <- source`, the [transfer](Transfer.md#transfer-into-a-borrowed-region) constructs a compact image in the writable borrowed region `pkg`. The new region is **embedded** in `pkg`. It occupies one contiguous aligned extent there. The extent is opaque to ordinary operations on the parent. The child has its own header, roots, layout and offset origin. Preserve the source's graph pointer width at each level. Allow any finite depth subject to the ordinary size and layout limits.

**Lifetime.** Only the outermost region carries release responsibility. Every descendant is borrowed until that outermost instance ceases to be live and accessible to the caller. A local name can end sooner. Moving responsibility for the outer owner preserves the existing rules for surviving loans. No child can be extracted as an owner, consumed by resize or publication, sent independently as a packet or released separately. The outer region's own transport restrictions continue to apply.

**Immutability.** Complete the child before making it available. Its capacity and maximum extent equal its compacted size, including required metadata and padding. It cannot grow. No path through a root, stored edge, method, raw span or allocator may mutate or repurpose its storage. A writable parent can acquire more children and change its own writable slots. Rebinding the last such slot leaves existing loans into the old child valid.

**Two owner checks.** For a [stored region field](Storage.md#borrowed-region-fields), check the immediate container of the selected child. For an interior target check the child itself. In `region m = entry.tree`, the target of a reference root `m.root` has owner `m`. Sharing the lifetime of the package cannot establish equality of two module owners. Apply [owner tests](ResultsAndCleanup.md#receiving-and-testing-an-owner) before a [reference comparison](Source.md#reference-identity) when equality needs proof.

Two fields selecting the same child establish the same region identity. Two independent transfers establish distinct identities, even for identical contents. Equal offsets in a source, its copy and a sibling identify no common target. Ordinary references remain local at every level. A parent cannot store a direct reference into a child, nor can a child link back into its parent or across to a sibling.

**Relocation.** A stored child selection locates the start of the child relative to its immediate parent, using the parent's graph width. Each internal edge uses the selected image's own base and width. A live selection must survive a move of the outer backing without rewriting stored edges. A later use must still reach the originally selected child, even if the field used to reach it has changed.

## Required base alignment

The read-only [`alignment(r)` query](BuiltinModules.md#region-alignment) reports the alignment required of the base of r in bytes. Record the requirement in the header of every region. It covers the header, roots, ordinary allocations and each embedded extent. Use the least alignment satisfying all these requirements, the maximum for power-of-two alignments. Each placement offset must independently satisfy the placed item's alignment. Incidental extra alignment of a current address does not change the answer.

An allocation can strengthen the requirement even when unused capacity suffices. Establish a suitably aligned base and preserve existing offsets before exposing that allocation. All later growth and relocation must honor the requirement, even above the system page size. On failed growth retain a valid backing for all prior selections. A compacted image establishes its own requirement from what it retains. An omitted child imposes none.

Check placement, alignment padding and exclusive ends without wraparound against each affected region's format and capacity. A 64-bit parent can contain a 32-bit child. A 32-bit parent can contain a 64-bit child only if the entire parent fits. Neither placement changes an internal link width.

## Executable identity in graph nodes

A [DCG](../docs/Glossary.md#dcg) node owned by a lexical scope or a region may identify executable behavior only by tag. The executing image resolves the tag. The node must never store machine code, a function pointer, an entry-table address or a process-local pointer to dispatch evidence for that purpose. Receiver edges and ordinary data keep their own representations.

A lexical variable in a register or stack slot outside the graph may retain a native entry address for its valid lifetime. If that variable supplies a [callable field](Calls.md#callable-selection-and-storage) in a graph node, the field must encode any stored executable identity by tag. Reading the field may resolve the tag to a native entry again.

Selections saved in a DBMR also require [stable identity across compatible executable images](#stable-receiver-identity).

## DBMR acquisition modes

An intrinsic disk-backed memory region (DBMR) publishes immutable versions. The positional path form is `make const region(path, width -> ptr_bits)`. The receiving declaration supplies the expected root schema independently of the file. Evaluate path then width once before opening. The caller must supply the correct width. A width mismatch violates the caller’s precondition and has undefined behavior. At the correct width validate format, bounds, layout, root type and required references before granting access. Validation and mapping must use the same opened file object. A failed open disposes of partial acquisition.

| Operation | While the region is live | Filesystem effect |
| --- | --- | --- |
| Shared readonly open | Validate and map the existing image readonly. Each acquisition holds its own mapping and owner. | CoD opens and releases it without writing any file, including reader metadata. Missing, incomplete or incompatible images fail to open. |
| Publish a RAM region | Build an ordinary owned RAM region and call the consuming [`publish` intrinsic](#publishing-a-private-graph). | Produce the persistent image privately on the destination filesystem at publication time, then register the complete image under a fresh name. |
| Exclusive anonymous construction | At `make region` the directory of the path fixes the actual publication filesystem. The filename is a hint. Only the builder can acquire its working image through CoD. Supplying the hint leaves the final name unreserved. | Private dirty pages may reach backing storage during the build. Only an explicit consuming `publish` trims, completes the flush and installs a public name. Dropping the builder releases the private backing. |

### Opening an image with nested regions

Obtain the base alignment from the header of the same opened file to prepare the mapping. Before typed access check that the requirement is present, valid, supported and sufficient for the layout and that the chosen mapping satisfies it. Apply the caller's width precondition to the outer image. Obtain each child's width from its own header. Reject malformed child metadata as an invalid image.

Validate containment and the required graph evidence at every level. Each child extent must lie wholly within its parent at an aligned offset and have the frozen capacity. Distinct immediate children occupy disjoint ranges, separate from the parent's other storage. Multiple edges may select one child. Reject partial overlap, cyclic containment, an ordinary edge crossing an image boundary, or an edge naming a child through the wrong parent. Check the appropriate root contracts, layouts, tags, offsets and bounds with each image's own origin and width. Include embedded bytes in the enclosing payload integrity check. The [layout agreement](#layout-checksums) must distinguish a borrowed region field from an ordinary edge.

Failure at any depth prevents exposure of the acquired graph and releases the partial acquisition. A new open establishes a fresh outer owner and corresponding child identities. Sharing within that acquisition survives. Existing readers retain their own identities and access.

## Publishing a private graph

`publish(region, filename)` consumes the private owner at call entry after argument preparation. A failure while evaluating the name or an option leaves the caller’s ownership intact unless an earlier operand effect already transferred it. An entered publish releases the consumed builder exactly once on success or ordinary failure. RAM publication prepares a private image on the destination filesystem. An anonymous builder must publish on the filesystem selected at construction by `publish_hint`.

Both kinds of builder accept the same optional `bool` parameters after `filename`. A caller can [supply all three together](../design/ConstructionAndAcquisition.md#platform-options-for-publication) on every target.

| Parameter | What `true` requests on the corresponding platform |
| --- | --- |
| `linux_fsync_parent` | Synchronize the parent directory with `fsync` after installing the name on Linux. |
| `macos_full_fsync` | Request `F_FULLFSYNC` on the image file on macOS. |
| `windows_write_through` | Request write-through for the name installation on Windows. |

Apply ordinary [argument binding and defaults](Calls.md#argument-binding-and-defaults). Check every argument and evaluate explicit arguments once in written order, even for other platforms. Only the native provider selects which options apply. An explicit `false` omits the corresponding request. All three parameters have defaults so the two-argument call remains valid. The default values remain open.

Check root readiness and persistent layout. Trim only the unused tail, set capacity to the retained extent, preserve required headers, alignment, offsets and internal gaps, and finish the payload checksum and required flush. The completion checksum excludes its own record and distinguishes a completed empty payload from an absent record. End writable access before exposure. Atomically install the complete image at a fresh name. With concurrent publishers at most one can succeed at that name. An existing entry stays intact.

Direct publication preserves allocated children and other internal allocations even when unreachable. Use [root-directed compaction](Transfer.md#root-directed-compaction) to build a new graph that omits them. Publish the outer image as a unit. Embedded images need no separate file, mapping or publication name.

**Publication succeeds at atomic installation of the name.** If a subsequent synchronization performed by this `publish` fails, raise [`PostPublishSyncException`](BuiltinModules.md#standard-exceptions-and-output) from `std:exceptions`. This checked subtype of `IOException` preserves the original native error information, including the native error code when supplied. It covers every such synchronization failure, including space or quota exhaustion. A handler for `IOException` also covers it.

The exception establishes that this call installed the complete image. Preserve that entry and release the consumed builder exactly once. The requested synchronization remains unconfirmed. Before installation succeeds, a space or quota refusal still raises `DiskSpaceExhaustedError`.

| Observation | Required result |
| --- | --- |
| The process dies before final-name installation, even after it flushed private pages | This attempt leaves no image at the destination. Any surviving native staging file stays outside ordinary CoD DBMR acquisition and may be reclaimed by the provider. |
| The process dies during installation | The installation point determines whether this attempt placed a complete image at the name. Another publisher’s entry remains intact. |
| Installation succeeded, then the process dies before returning or private staging cleanup fails | The complete published image remains openable. A retry at the occupied name preserves it. |
| Installation succeeded, then synchronization fails | Raise `PostPublishSyncException`. Keep the published image openable. |
| Sizing, validation, writing or the required private-file flush fails before installation | Report failure, release the consumed builder once and preserve the destination. |
| The source is a published image and an application needs edits | Read the source readonly, construct the new version privately and publish it separately. |
| Anonymous builder and final directory are on different filesystems | Fail without creating a destination or copying the build. Discard only the consumed private region. |
| The machine loses power | Process-exit visibility alone does not specify directory durability. The power-loss contract remains open. |

## Layout checksums

When another build consumes a concrete `data` representation, associate the [declaration UUID and concrete arguments](Storage.md#values-and-member-types) with a separate layout checksum. This applies to typed access to a persisted layout and to a separately compiled interface that depends on the layout. Keep this evidence in the applicable layout metadata. It need not occur in every value, edge or graph node.

Use the full 32 octets of SHA-256 over `K("data-layout", profile, fields…)` with the [same field framing](Modules.md#stable-uuid-derivation) as declaration IDs. The profile identifies a versioned layout agreement. It fixes the descriptor encoding, including which facts it supplies implicitly. The profile and descriptor together must account for the following facts where applicable.

* Include the concrete representation, size, alignment, byte order, relevant pointer widths and variant discriminants.
* Preserve the mapping of declared fields to offsets, sizes, types and storage modes. Include ordered variants, array strides, presence and edge representations. Distinguish swapped meanings even for fields with identical byte widths.
* Identify referenced nominal types by their defining identities and actual arguments. Check every required dependent layout. A descriptor can refer to another entry by identity. Check each reachable entry once, including across cycles, without recursively expanding an edge back to the same layout.
* For a [nominal brand of a bits product](Storage.md#nominal-brands-of-bits-products), retain the brand's own identity and account for its exact backing type, arguments and product layout. A change to the backing's field meanings can invalidate a stored brand even when its declaration, size and alignment stay the same.

Before granting typed access, verify the recorded layout against the expected one. A missing required descriptor or checksum, unsupported profile, mismatch or conflicting description fails the check. A matching digest cannot override a known disagreement. A layout change can invalidate a representation while the declaration UUID stays the same. A different UUID with an identical layout still denotes a different declaration. [Swapped parcel fields](../design/ModuleWorlds.md#checking-a-reused-parcel-layout)

Keep the [payload checksum](#publishing-a-private-graph), root and reference validation, and callable selection checks independent. The layout checksum covers the descriptor. The payload checksum covers a particular image. A writer and reader may use an existing versioned format’s layout metadata where it supplies the required evidence. These rules do not specify a new on-disk type table or grant access to an older unchecked representation.

## Migrating a DBMR between stable branches

A single local migration entry can select the old and new branches of the same Git package. A package-defined nominal type in a persistent schema keeps its defining package identity at every occurrence, including nested fields and concrete type arguments. A stored callable selection likewise retains the defining identities needed to interpret it. A compatible reader built from another checkout of the same package can reopen the image. Distinct branches can publish types and callable families with identical names while retaining distinct identities. [Selecting both branches with a dependency alias](Modules.md#dependency-aliases-for-coexisting-branches)

A [declaration UUID](Modules.md#declaration-identities) identifies a defining key. Recreating the key can reproduce the UUID. Require the [layout checksums](#layout-checksums) and the expected schema even when the UUID matches.

The production toolchain resolves the source DBMR in the context of the expected old schema. An entry can bind the old branch’s exported `Archive` as `LegacyArchive` and use it in `own region src:const LegacyArchive <- make const region(old_file, old_width -> ptr_bits)`. This establishes the expected schema before reading the file. For a format carrying stable identities, resolve each required stored type and callable selection against its defining package, module and interpretation in the reader. This includes referenced definitions from other packages. The entry’s dependency alias and its local name `LegacyArchive` never enter that comparison. An incompatible layout or an unresolved identity required for the typed open fails before graph access. A stored callable must resolve to a unique compatible selection before it can be used.

Keep the source image readonly. Construct the destination privately under the new schema, explicitly mapping the values, graph edges and saved callable selections that the migration retains. A tag identifying an old selection cannot authorize calling a same-named new method. Publish the completed image at a fresh name. A reader selecting the new schema can reopen it. Ordinary layout, reference and callable compatibility checks apply to each image. The two-branch migration entry and its namespace resolution are production `e-wrks/cod` work. The booter’s direct stable-tag scope is specified below.

## Stable receiver identity

For a persisted [`functor` receiver selection](Calls.md#owned-callables), hash a canonical encoding of the defining package's Git repository URL and stable branch, the fully qualified defining name and the semantic kind. Distinguish the receiver declaration, concrete arguments, call contract including any cap identity and observably different method interpretations. Renaming a selection or reordering declarations preserves identity. The use site, actual owner instance and native address do not participate. The graph edge separately identifies the target.

A [v0.5.1 forwarding receiver](https://github.com/e-wrks/cod-lang/blob/v0.5.1/spec/Regions.md#stable-receiver-identity) has a different semantic kind. A matching name and signature cannot authorize retagging it as a `functor` receiver. Preserve the compatible old reader or [migrate the graph](#migrating-a-dbmr-between-stable-branches). Reject an unresolved required selection before graph access.

The package author maintains structural compatibility on the stable branch. Reading requires a compatible layout and an available call interpretation. Producer and reader must agree on the encoding and hash for a supported format.

### Same-branch direct tags in the booter

For a supported DBMR, an independently built reader for the same package must resolve the saved tags across checkout moves, reordered declarations and renamed imports. The booter uses the tag directly. At the correct image width, check the layout and require a unique compatible, executable interpretation for each saved selection required by the typed open. An unknown required tag, an incompatible selection or conflicting meanings in the admitted tag vocabulary must cause rejection before the reader grants access. Writer and reader can also prepare selections unused by this image.

The production `e-wrks/cod` toolchain owns the per-image type table. Its durable format and broader schema evolution remain design work. [Cross-branch migration](#migrating-a-dbmr-between-stable-branches)

## Root access and owner roles

A structural region exposes its declared roots. A nominal region exposes no structural root fields for selection. The access to a root slot, to its selected target and to allocation in its actual owner are separate permissions.

| Owner declaration | Accepted owner | What the body receives |
| --- | --- | --- |
| `owner O` | Region or lexical scope under the [allocation signature and call rules](Storage.md#owner-qualified-construction) | Fixed actual owner plus allocation access through make; no direct region-root view or root-policy methods are implied. |
| `const owner O` | Region or lexical scope, including all-readonly inputs or a deliberate weaker contract | Fixed actual owner with no allocation through this path; declared writable-target access remains independent. |
| Region-specific owner constrained by a root schema | A region whose named roots satisfy the structural field requirement | An implicit const lexical binding and a usable borrowed region reference; named policy roots supply the objects needed by authorized library methods. |

| Declared root field | Selected meaning and permitted destination operation |
| --- | --- |
| Direct/unmodified or val bits field | An addressable bits place in r. Value reception reads independent bits; ref reception borrows that place with owner r. `r.count <- bits` writes it; `r.count = target` rejects because it has no reference slot. This does not create an owner-qualified independent val type. |
| ref field | Its non-null selected target has owner r and admitted target access. `r.head = target` rebinds its regional slot; `r.head <- bits` writes the selected referent when that payload operation is admitted. |
| ptr field | Its nullable target/absence retains owner r. `r.next = target_or_null` updates the slot; `<-` writes through the selected non-null target under ordinary access/readiness/null rules. Ref reception still needs valid non-null evidence. |
| `region tree:const Module` | A required [borrowed region field](Storage.md#borrowed-region-fields) selecting an immediate child of r. A writable slot accepts `r.tree = child`. The child remains immutable. |
