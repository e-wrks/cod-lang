# CoD construction, bits ADTs and region acquisition

Design revision: 103 · Recorded: 2026-12-06 · Status: DBMR design confirmed (modes, publication and image completion); logical result destinations, named return/receiving forms and result-bound owners confirmed; bounded structural-result and receiving source rules selected; remaining conflicts/extensions and full proofs under review; whole-document approval pending; implementation incomplete.


## Confirmed requirements

Only designated intrinsic resource-reference kinds distinguish owned and borrowed; the current kind is the region reference. Ordinary ref/ptr is borrowed, with target provenance, lifetime and access, without independent release or transfer authority. Storage ownership, reference-slot storage and the holder of region cleanup responsibility are distinct. User ADTs cannot contain intrinsic ownership carriers, including through wrappers.

Every ADT instance/storage view has an actual owner. Direct/val bits fields occupy that owner's storage; ref and non-null ptr fields target the same actual owner. Nominal type identity does not identify an owner instance. A bits copy across owners copies neither owner identity nor cleanup responsibility. Ordinary lexical borrows of outer storage do not become stored graph edges.

R1 admits a concrete ADT as bits when its finite fixed representation recursively consists only of bits fields/alternatives/tags, without stored references, ownership carriers, managed environments or implicit cleanup. This includes finite products, sums and qualifying generic instantiations. A one-word reference is still non-bits. An unresolved/abstract type requires sufficient bits evidence; R1 does not choose the source spelling for that constraint, a sum encoding, ABI, packing or validity of arbitrary bit patterns.

Bits ADTs may occupy lexical or regional storage, including a region root. Fresh lexical bits construction belongs to the current full scope; an ordinary grouping block adds no owner. H-478 selects the same nominal pointer-bearing ADT in either domain, with same-owner fields and automatic addressing for its actual placement. Adding a reference field still invalidates dependent bits uses; lexical eligibility does not make the object an independent bits value. D-28 supplies the selected contract and H-438 owner-qualified construction, while exact layout/allocation transport and complete native coverage remain outstanding. Unsupported lexical layouts retain a diagnosed bits-only implementation fallback. No builtin graph-copy extension follows. The current compiler's product-only/scalar-bits subset is an implementation limit, not the language definition.

Ordinary data construction uses `make T [in o]`. Exception construction requires an implicit handling owner under [D-17](ExceptionControl.md#exception-object-owners-and-release); intrinsic resource acquisition uses `make region`. Explicit `in o` selects the actual owner and a receiving-variable owner mismatch is a compile error. Equal root types or lifetimes do not establish owner equality. Reference binding preserves provenance and access. Independent bits materialization and explicit bits transfer remain distinct from readonly reference reception; scalar grouping projects independent bits under D-10-PARENS; scalar conditional reception follows the common result contract below. Under H-438, `where {owner o}` supplies allocation access when supported by at least one writable-target input; `where {const owner o}` forbids allocation and is required for all-readonly inputs. A callable may deliberately select const owner with writable inputs. Generic owner construction does not expose a regional root-policy reference or grant resource ownership.

`make const region` restricts access through the resulting region. Opening a published DBMR grants a readonly view of a validated image. Release closes that acquisition. All DBMR construction writes belong to a private builder. [DBMR modes](#dbmr-modes)

Callable payloads retain D-18's complete intrinsic value category and scope-owned backing; they are not bits ADTs or ordinary independently owned references. Local ADT placement alone authorizes no capture or lifetime extension. D-18 admits value snapshots and explicit non-escaping owner-qualified references under H-553–H-556, without promoting lexical cells or copying regional graphs. H-370's deferred owning-argument transfer at invocation and H-365/H-371's scope restrictions remain unchanged.

## Storage eligibility and payload transfer

H-563 prohibits regional storage of callable-view values. H-567/H-568 separately confines whole-payload transfer to pure bits and rejects a C++ object copy/move model. These are independent checks: an ordinary reference-bearing graph may be regional and zero-cost relocatable without being transferable as a whole value; a callable view may have an intrinsic lexical construction contract without being bits. Initialization and bare reservation do not override either check.

| Operation | Contract retained |
| --- | --- |
| Pure bits payload transfer | Require initialized valid bits and the ordinary destination/type/access rules. It copies no object identity, owner or cleanup responsibility. |
| Reference binding | Retain a selected target/actual owner; do not duplicate the referent. |
| Callable-view construction/capture | Use D-18's dedicated complete-environment and borrow rules. This supplies no generic aggregate-copy operation. |
| Whole-region ownership transfer | Consume/pass release responsibility under the explicit owned contract; regional objects remain the same graph. |
| Graph transfer | Explicit destination construction and graph mapping under the selected library contract; no implicit copy/move or automatically chosen policy. |

A regional field, array or generic compound may not contain callable-view values. Proving a field's bytes relocatable is insufficient. The return-only structural result proposal below introduces no stored ADT field and grants no new field permission; ordinary callable-bearing ADT eligibility remains a separate unresolved extension. D-16 bits validity and existing no-owning-resource-in-user-ADT constraints continue.

### Bulk initialization of a vector prefix

In the fulfillment catalog, occurrences A, F, B, F can each hold a reference to a sheet allocated independently in the same owner. Growing the occurrence array constructs new slots. Both F slots must still select the original F. Binding each new slot to its old target writes exactly the offset already stored in the corresponding source slot. The same reasoning covers a nullable field and the active alternative of a sum when the checked source construction supplies the tag and fields. [Catalog workload](CollectionsAndBuiltinContainers.md#first-interface-review-the-fulfillment-catalog) · [Backed graph pointer layout](RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout)

The compiler may implement a sequence of legal bits initializations and reference bindings with one contiguous copy under these conditions:

- The source prefix is ready and the destination admits each initialization or write, including fixed-field initialization, target access and nullability. A fixed binding already initialized cannot be rebound by copying its representation.
- The vector keeps the old array live while acquiring its replacement. The [owner allocation guarantee](#independent-owner-allocations) therefore gives the arrays disjoint storage, including on a reuser hit. Both arrays have the same element type and storage mode in the same actual backing, so each prefix slot has the same layout and stride. The copy covers the logical count times that stride, starting at the element storage of each array. Preserve the replacement header and its own capacity, the unused tail's promised readiness, and any representation requirements for padding or inactive alternatives.
- The selected operation preserves each reference's original target. Its source reads, effects, possible failures, cleanup and any observable intermediate writes are respected. A user-defined indexed operation or initializer with observable work must still run. Destination slots become ready for ordinary reads only as their source operation permits.
- Retain the checked selections across acquisition or any other operation that can move the backing. Resolve them against the actual current base before copying. If every admitted alternative meets these conditions by construction, completed layout, placement and operation facts suffice for the whole prefix. Neither a reference census nor a per-element tag scan is needed.

An owner backing that moves as a whole keeps every object's offset. Replacing an array *within* that owner gives its new slots different offsets. A copied self-link, link to a neighbor, or external loan of a slot still selects its original target. When the operation explicitly constructs a different correspondence, the compiler can copy the qualifying fields and initialize the identified edges with their mapped targets before publication. Any intermediate representation must be unobservable. Under the [vector element-loan rule](CollectionsAndBuiltinContainers.md), an earlier public loan has expired by the time growth publishes the new prefix. The implementation can use a direct `memcpy` for qualifying slots without finding outstanding loans or adjusting pointers on their behalf. An offset into the old prefix still identifies the old storage. A different container that promises a surviving loan must honor that promise. Every stored graph reference and its target belong to the same actual backing. An explicit [graph transfer](CallableViewsAndCaptures.md#copying-moving-and-graph-transfer) constructs edges to the mapped targets in the destination owner.

## Structural result types — return-only proposal

H-572 proposes a **structural result type**, restricted to callable results and a product shape. The result-position spelling omits the data keyword: `-> { ... }`. This role is distinct from ordinary nominal ADTs. H-571’s named return and receiving forms remain selected. The preferred proposal describes named output components; it does not allocate an ADT instance containing those components or create a first-class group value in caller code. It is a source/typing proposal, not current compiler support or a selected native ABI.

```cod
# Proposed result-type use; Node and each owner follow ordinary contracts.
proc inspect(left:Node in A, right:Node in B)
    -> { count:u64, ref first:Node in A, ref second:Node in B }
    where {owner A, owner B} {
    return { 2u64 -> count, left -> first, right -> second };
}
# Proposed receiving items; total, first and second already exist.
# Their declared contracts admit these outputs, whose actual owners are a and b.
{ total <- count, first =, second = } := inspect(left, right);
```

The proposed receiving items update three existing lexical variables without introducing field-name bindings. Each ref/ptr retains its own statically proved target owner; the group has no target owner, storage identity, address, referent or user-visible cleanup resource. The actual receiver slots have their ordinary lexical owners, independently of their referents. Therefore different result components can name different owners without a stored cross-owner ADT edge or an owner union for any individual reference. Borrowed callee-local storage still cannot escape, and caller-provided result storage cannot repair such an escape.

### Product shape and permitted uses

The bounded source boundary is a fixed finite set of uniquely named output contracts. Its semantics include label-to-contract matching, each component’s value/reference/access/owner contract, ordered production and one callable completion. “No structural group” means no first-class group object; eliminating the signature or completion semantics would make return checking and failure behavior undefined.

| Use | Source treatment |
| --- | --- |
| Callable result annotation `-> { ... }` | Admitted within the proposal. Components use independently valid ordinary result contracts. |
| Result position inside a func/proc type or typeof-origin contract | Retain the structural output metadata; this does not turn it into a callable input value. |
| `return { expr -> label, ... };` | Map expressions to the declared/inferred outputs, once in source order. No local product object is implicitly moved. |
| `{ receiving specification } := call();` | H-574/H-575’s explicit operations map fields to new or existing destinations, with optional same-name selectors and no arbitrary expressions. |
| `{{ receiving specification }} := call();` | Temporary form equivalent to an ordinary full scope around the receiving operation. New bindings end with that invocation; captured-value writes stay local, while ordinary borrowed target/place writes remain observable. The spec admits no executable statements. |
| `return other_call();` with a compatible result contract | Recommended direct forwarding of the outputs and their obligations, retaining the outer invocation’s cleanup/replacement boundary. |
| Discard an entire call result | Run the call and required component cleanup; discarding creates no group value. |
| Variable, ordinary value parameter, ADT field, array/container element or region allocation of this structural type | Excluded from the proposed return-only scope, even if every component is bits. |
| Whole-result `.field` access, address-taking, declared place aliasing, capture, equality or payload transfer | No group value/place exists for these operations. Receive selected outputs into ordinary variables first. |
| Structural sum variants or branch-dependent output labels | Excluded. The result schema is one product; branches must satisfy one established schema. |
| A structural result type nested as a component | Not included initially; it would introduce another grouping contract. A callable component may itself have a structural result signature. |

The return-only restriction concerns program values; compiler/type metadata may still describe and inspect the result schema without constructing or executing a group. The product-only restriction concerns the output schema. It does not erase an otherwise valid nominal sum type used under an admitted individual result contract. Schema identity and directional result compatibility follow the rules below; effects retain source order. No new numeric conversion, mutable-reference covariance, row polymorphism or structural equivalence for named ADTs follows.

### Schema identity and callable result projection

H-591 accepts projection as an ordinary consequence of structural results and partial reception. Schema identity uses the same unique label set and the same resolved component contracts, independent of declaration order. Thus `{ count:u64, ready:bool }` and `{ ready:bool, count:u64 }` describe the same result schema. Written producer expressions still evaluate once in source order; canonicalizing type metadata never reorders effects.

Compatibility is directional. A callable producing schema S may satisfy an expected result schema R when every label required by R occurs in S and its complete result contract is compatible under the existing rules. Extra S outputs are discarded using ordinary partial-result cleanup. S and R need not be identical. Missing labels or incompatible type/mode/access/owner/initialization/ownership contracts reject; the projection itself introduces no conversion or permission.

```cod
func inspect() -> { count:u64, ready:bool } {
    return { 7u64 -> count, true -> ready };
}

proc read_count(f:func() -> { count:u64 }) -> u64 {
    { val count <- } := f();
    return count;
}

read_count(inspect);  # Accept; returns 7u64.
```

The same result compatibility applies to ordinary direct forwarding with an independently established destination contract, such as a callable declared to return `{ count:u64 }` executing `return inspect();`. Preserve the forwarding callable's own pending completion and cleanup before delivery. Construction by `return { ... };` still supplies exactly the fields of its established schema: an unexpected label in that explicit construction is an error, not an instruction to silently drop a possibly misspelled field.

Projection selects results, not execution: it does not skip the producer, extra-field expressions, their effects, declared failures or required cleanup. Discarded callable/owning components receive ordinary complete-value cleanup, with failures and partial-preparation/abandonment handled under the existing completion rules. Every retained borrower requires the ordinary proof that its actual owner remains live for the required lifetime; omission is not a separate rejection criterion. Apply the result-bound-owner rule below and account for ordinary release of omitted owning outputs. Projection cannot extend a lifetime, retain an omitted owner implicitly or place a callable in a region. Optimizations must preserve those observable obligations.

The callable must still satisfy the expected input, method-family, effect, throws and owner contracts. Extra-output production cannot erase a checked failure just because its field is omitted. Under `typeof origin`, the origin's public argument names/defaults and complete required method family remain in force; result projection does not select a different overload or hide a missing required method. No new source-level wrapper declaration, group value or closure storage is required. This states source compatibility, not a selected adapter representation or ABI.

An inferred producer schema remains established independently of its receivers. Do not invent a common subset for branches with different output labels, use output projection to select an overload, identify a labelled singleton with an unnamed scalar, or derive general input-record subtyping or generator protocol variance. Those are separate contracts. Named ADTs remain nominal.

**Acceptance / proof scope:** accept reordered equivalent schemas, extra bits/callable outputs under their existing cleanup contracts, compatible callable arguments and declared direct forwarding. Reject missing labels, incompatible retained contracts, narrower throws/effect contracts and unproved owner lifetimes after omitted-output cleanup. Observe once-only source-ordered production, cleanup of omitted outputs, forwarding cleanup before publication and exact release on cancellation. Complete multi-output checker/native/ownership proofs remain required before implementation; this source rule is not evidence of current support.

### Result-bound owners and ordinary liveness

H-594 allows a structural result contract to name an owned-region output as the owner of another result component:

```cod
proc build() -> {
    arena:own region:Graph,
    ref root:Node in arena,
};

{ own region storage:Graph <- arena, ref start = root } := build();
```

Here `arena` denotes the actual region returned by this invocation. It does not denote the lexical storage of the owning handle, the nominal root type Graph or a union of possible owners. The producer must prove that root's selected target belongs to that region. An admissible existing owned region may be returned; the declaration does not require fresh allocation. Receiver renaming preserves the same actual owner dependency, so start depends on the region held by storage, not on the spelling arena.

This is a relationship in the result contract. Resolve result labels and their owner dependencies independently of declaration order; runtime result expressions still evaluate once in source order and obey ordinary consumption checks. Output labels do not become variables visible in the producer body. Nor does this dependency permit arbitrary expressions or references to newly introduced receiver bindings inside a receiving specification. Existing receiver owner constraints must match the actual result owner; a matching nominal region type is insufficient. Every ref/ptr still has one statically provable owner.

There is **no requirement to receive a particular pair of fields**. For each retained reference or other borrowed dependency, prove under the ordinary rules that its actual owner remains live throughout the required lifetime. An unreceived owned-region output is released at the ordinary omitted-output cleanup boundary, exactly once. No hidden owning handle, reference counting, owner duplication or lifetime promotion keeps it alive. Consequently, retaining root beyond that release rejects because the lifetime proof fails. Keeping both outputs does not waive subsequent release, consumption, resize, access or initialization checks.

Independent value reception illustrates why the criterion is lifetime rather than field pairing:

```cod
proc make_number() -> {
    arena:own region:Number,
    ref value:u64 in arena,
};

{ val n <- value } := make_number();
```

An admitted reception reads value while its temporary result owner is still live; n then holds independent bits. Ordinary omitted-output cleanup releases arena after the required read and before leaving the receiving operation. This creates no lasting owner dependency for n. The temporary lifetime and access/readiness proof must actually hold; neither the receiving-overlap UB rule nor a physical optimization can excuse an invalid owner. Retaining a reference instead of transferring its bits requires the longer reference lifetime proof. Keeping only arena or discarding all outputs also follows ordinary component cleanup, without a special owning-result restriction.

Projection and forwarding preserve this dependency evidence. A smaller exposed schema cannot simply erase `in arena` while continuing to return the borrowed root, or secretly retain an omitted owner. Check the exposed contract and its actual owner lifetime after its own omitted-output cleanup; compatible declared owner evidence is required. Receiving bits before cleanup and forwarding a borrowed result across that cleanup are different operations. A forwarding callable still completes its own cleanup before delivering ownership. All result components remain one pending completion under D-17: preparation failure, replacement, cancellation and callee-cleanup failure release abandoned owned components exactly once without publishing a partial successful result.

**Acceptance / proof scope:** cover renamed/reordered receivers, both outputs retained with valid subsequent borrows, owner-only and all-output discard, independent bits reception before temporary-owner release, mismatched actual owners, unproved retained-reference lifetimes, projection that would erase required owner evidence, duplicate consumption and failure/return replacement. Preserve ordinary result inference, effect order, no rollback, regional relocatability, same-owner ADT fields and D-16 bits validity. This selects the source dependency/liveness contract, not a physical descriptor, per-reference owner payload, complete multi-output proof, generator-local lending protocol or implementation support.

### Independent inference and complete result preparation

Reuse D-24's callable-wide inference policy. An explicit result annotation or independently established declaration/expected callable contract provides the schema. Otherwise independent return evidence must establish one unique label set; infer each component using its ordinary permitted result joins, preserving mode, access, initialization, actual owner and callable/ownership obligations. Label order does not matter. An independent `return { 0u64 -> count };` can anchor a recursive result; only forwarding an unresolved recursive call cannot. Every recursive/dependent return is then checked against the established contract.

Different inferred branch label sets do not silently become their intersection or union. Declare the intended result schema and use compatible forwarding/projection or explicit field construction. No receiver type, receiving subset, new local name or if-returning pattern supplies missing producer evidence. A labelled singleton remains a schema; no unnamed scalar conversion follows. Nested result schemas, structural sums and group-valued inputs/storage remain outside the bounded result-only scope; an independently valid nominal component or callable component retains its own contract.

All components form one pending return completion. Prepare written expressions once in source order; snapshot val bits and retain selected borrowed targets with their actual owners. If preparation fails, release only prepared obligations exactly once under the ordinary failure rules; no completed result or new receiving bindings have been published. Prior permitted effects and allocations are not rolled back. A later return prepares its whole replacement before replacing the pending result; failed replacement follows D-17's ordinary/deferred failure distinction rather than inventing a partially replaced field set.

Required callee cleanup, return replacement/cancellation and omitted-output cleanup retain their existing boundaries. A forwarding callable retains its own cleanup before public result delivery. Dropped or abandoned components receive category-specific cleanup, including complete callables and owned resources; caller-provided hidden storage is not a public receiving write. Optimize storage/transport only while preserving those observations and actual-owner validity through growth. Result-bound owners follow the source contract above. Complete multi-output checking/transport still requires proof; an unknown owner dependency rejects rather than granting implicit retention.

For return inspection, existing `if returning ()` can test a pending structural return without binding it. Ordinary single-result patterns do not implicitly select a field, and no whole-group binding or field-level pattern is introduced by receiving syntax. A future labelled inspection form remains a separate extension; it is not required for the bounded receiving/forwarding contract.

### Field mapping without stored aggregate fields

Here “field” means a label in a result contract. Receiving items map labels to ordinary new declarations or existing destinations; it does not introduce a named aggregate that owns them. The producer is evaluated once, and selected receivers use the ordinary bits, reference-binding or dedicated callable operation admitted by that receiving form. Existing-place updates do not acquire the materialization permission of a new ref declaration. Omitted outputs still undergo specified production effects and required cleanup; their payloads need not be read merely to discard them.

Reference outputs carry selected target/owner/access, whereas value outputs carry evaluated independent values. A scalar variable used as a value output is read at return preparation; a borrowed scalar later received into val storage is read under D-23’s post-call receiving rule. Callable outputs retain complete values and their borrowed dependencies without becoming fields in a lexical ADT. References obtained from different output components may share a target; no new exclusivity is inferred.

Mapping fields to lexical variables does not imply contiguous storage. Compiler-private output buffers, registers, stable slots or forwarded destinations may implement the same source contract. There is no source-visible aggregate identity or mandatory one-owner descriptor, and references sharing an actual owner can share sufficient resolution evidence under D-28. Growth must preserve selected destinations and target resolution.

All output preparation, return replacement/cancellation and final delivery retain H-571/D-17. A partially prepared result does not publish a successful subset of the return. A partial receiving pattern does not suppress callee work or repair an invalid producer. The proposal changes no allocation rollback rule. Variables updated or introduced by receiving can subsequently be used, captured or returned only under their own contracts.

### Remaining typing and ownership interfaces

D-24 still requires an independently established complete result contract. A receiving subset cannot choose the callee’s labels, result modes or overload. A bounded inference approach requires matching label sets across returning branches and uses existing permitted joins component by component; different labels do not silently synthesize a sum or optional output. Every reference component still requires one statically provable owner. Recursive inference requires independent evidence for the result schema and its components, not only a receiver pattern.

Forwarding may reuse eligible destinations but must preserve both callees’ completion, ownership and lifetime obligations. A forwarding wrapper must not deliver its result before its own cleanup; a later return replaces the logical set of pending outputs, releasing abandoned components as required. This is not C++ object copying/moving. Direct remapping can instead receive ordinary variables and return another labelled mapping without materializing a group.

The receiving specification below supplies field/local renaming, explicit operations, destination-conflict and scope rules. Result-bound owners use ordinary liveness and omitted-output cleanup as specified above. Broader result variance, nested schemas and field-level if-returning inspection remain separate extensions. Existing `if returning ()` can test a pending return without a payload binding; a first-class binding of the whole structural result is inconsistent with this proposal. No additional pattern syntax is selected. The ordinary ban on owning resources inside user ADT fields remains unchanged because these outputs are not ADT fields. Complete checking and native transport of dependent outputs still require proof.

Ordinary named ADTs retain their nominal identity, existing eligible placements and same-owner stored-reference rules. Callable-bearing or external-owner fields in ordinary ADTs are not required by this multiple-result proposal and remain separate unapproved extensions. No new kind of “lexical ADT” is introduced. The fixed regional callable-view prohibition and pure-bits-only whole-payload transfer continue.

### Caller-provided result destinations

H-571 confirms one internal output model for all result forms: a **caller-provided logical result destination**, whose contents remain governed by the callable's declared result contract. It is not a requirement to allocate a memory cell for every scalar or to pass one raw output pointer in every native ABI. Register/SSA results, scalar replacement and forwarding an eligible construction destination remain possible when observable behavior is preserved.

| Result category | What the logical destination receives |
| --- | --- |
| Independent scalar/bits result | Evaluated, converted, initialized bits. No source owner or target identity accompanies the value. |
| Borrowed ref/ptr result | Selected target/absence, actual owner, access and necessary type/layout evidence. The reference carrier's destination does not allocate or relocate its referent. |
| Complete callable result | A complete independent value under D-18's construction/result and borrowed-dependency rules. It is not a generic bits payload. |
| Fresh non-bits compound, if admitted | Construction in the selected eligible destination, with field initialization and cleanup responsibilities. Returning an existing callee-local object cannot substitute implicit copying, moving or owner promotion. |
| Owning region result | The ownership carrier and release responsibility delivered on successful completion; the regional graph is not moved into the result slot. |
| Void completion | Completion without a payload allocation. An explicit empty return and natural void fallthrough give the same normal-completion observation in the owning defer. |

The callable's selected result contract determines the mode; receiver spelling cannot change a value result into a borrowed result or change overload selection to avoid an omitted field. Independent return-type inference remains D-24's contract. Caller-provided backing does not supply permission to allocate in an arbitrary owner, weaken same-owner fields, extend a capture dependency, or put a callable view in a region.

An owner-qualified result can require allocation access through the callable's
declared `owner O` role. Check that access for the independently selected O at
the call. The logical destination holds the delivered result under its
ordinary contract. The owner requirement also applies when the caller
discards the result. [Owner-qualified construction](RegionalAndLexicalStorageRefactor.md#owner-qualified-construction)

**Preparation is distinct from delivery.** A return first prepares a candidate result, then the invocation completes its required cleanup. A later return can replace it; an applicable escaping failure can cancel/prevent delivery. Reuse D-17/D-23's completion rules and category-specific abandoned-result cleanup. A candidate can occupy caller-owned hidden storage without becoming the caller's visible receiving binding. Direct construction into final storage is an optimization only where it preserves these observations and valid outstanding borrows.

```cod
proc inspect_value(x:u64 in O) -> u64 where {owner O} {
    defer { x <- 9u64; }
    return 7u64;
}
val n:u64 <- 1u64;
n <- inspect_value(n);
# Final n is 7. Writing 7 directly into n before the defer would instead leave 9.
```

If callee cleanup throws, there is no final receiving update, although permitted earlier writes/effects remain. Explicit init-parameter writes are operations on their selected caller places and are not automatically delayed until call success. Thus a hidden return destination may share place/initialization machinery with init parameters without treating an ordinary return as an immediately visible output write. A hidden destination is not an allocation transaction: H-428 still forbids inferring rollback of existing-owner allocations or valid publication effects.

Destination forwarding through nested calls must preserve result replacement, actual owner lifetime, access, construction effects, valid partial-state cleanup and all admitted observations. D-28 additionally requires selected destinations to survive growth of their actual backing through owner-plus-locator resolution or another qualified stable-storage protocol. One raw address retained across a relocating call is insufficient. A common logical interface does not select one physical layout or require heap allocation.

### Init destinations and declared place aliasing

H-601 preserves ordinary parameter shorthand: `init n:Node in O` and `init ref n:Node in O` have the same meaning. Adding init supplies an initialization obligation; it does not add an extra reference indirection, change the declared type/owner, or invent a separate target parameter category. The parameter's ordinary value/reference/place role still determines which storage it exposes.

H-602 makes caller-slot declared place aliasing explicit:

```cod
init ref var n:Node in O
```

Here ref describes the reference binding, var makes n a declared place alias of the caller-selected reference slot, and init supplies the initialization contract. This is distinct from plain init ref n, which does not implicitly alias the caller's reference slot. The target owner O and the owner of that reference slot remain separate evidence. No hidden allocation, capture, ownership transfer or lifetime extension follows.

```cod
data Node { value:u64, ptr next:Node }

proc create(init ref var n:Node in O) where {owner O} {
    n = make Node in O { value <- 1u64; next = null; };
    n.value <- 2u64;
}

# arena is an existing live writable region.
ref node:Node in arena;
create(node);
# node now selects the constructed, initialized Node.
```

The ordinary operators distinguish the places without another parameter modifier. `n = ...` initializes/rebinds the aliased caller reference slot. Once its identity is established, `n.value <- ...` initializes/writes a field of its selected target. If the slot is uninitialized, field selection cannot obtain a target from it. If the target is unfinished, knowing its identity does not make its payload readable. The compiler tracks these facts and mandatory writes separately; writing a target field cannot substitute for an owed reference-slot initialization.

For ordinary target initialization, the existing reference parameter form suffices:

```cod
proc fill(init n:Node in O) where {owner O} {
    n.value <- 1u64;
    n.next = null;
}

ptr reserved:Node in arena = make Node in arena;
fill(reserved);
```

Bare make establishes this non-null target identity without payload readiness. The init reference contract permits that incomplete destination and requires the declared initialization on successful completion; ordinary readable-ref interfaces cannot erase the restriction. Writing init ref n explicitly gives the same contract. Ordinary parameter-local rebinding does not rebind reserved or discharge initialization owed to the originally selected target. No target keyword is needed. A ref awaiting its required constructor in an [explicitly reserved ref group](#in-place-construction-in-a-ref-group) has a different contract. Ordinary argument passage there requires an identity-only `not init ref` formal until the target is ready. The constructor itself receives its own field initialization places.

The same explicit-place composition gives `init val var x:T` for a caller bits place and `init ptr var p:T in O` for a caller nullable reference slot. These are derived combinations of the existing place and initialization roles, not permission to treat every plain init val/ref/ptr parameter as a caller-slot alias. All modifiers retain their ordinary type, access, owner and nullability restrictions; the bounded consequences are specified below, while complete shorthand/combination and nullable-target proof coverage remain separate. A native handle's category must be established before selecting one of these forms.

Initialization facts follow the selected storage through local flow, field writes and compatible helper delegation. Successful completion discharges the declared obligations, including mandatory writes; pre-existing readable caller state does not substitute for promised writes. Argument preparation may select an uninitialized destination without reading its old payload, but cannot obtain an object identity from an uninitialized reference slot. The selected place/target and actual owner must remain valid through effects, cleanup and permitted backing growth. Reference identity use is not a payload read and cannot manufacture missing readiness.

Public init writes take effect when executed; exceptions promise neither complete initialization nor rollback. Init region retains its separate already-selected root-storage contract, and ordinary ADT fields, graph readiness, D-16 numeric validity and sound conservative rejection remain. No implicit graph transfer, whole-object copying/moving, arbitrary resource reinitialization, reference-slot encoding conversion or native ABI follows. D-20's native output planning (planned `e-wrks/cod-seed`) consumes these distinctions without selecting its handle representation.

### Raw places and explicit readiness assertions

`raw` qualifies a typed place. Its type and layout are known, and it may already hold an initialized object. A helper receiving it can leave it untouched on normal return. The ordinary `init` contract can be used to initialize a writable destination and establish its readiness on success. Ordinary reads require readiness.

Selecting an array element or an inline field of a raw place yields a raw place. A derived reference retains that qualification through a local alias, a stored binding, rebinding under its declared contract, and a module interface. A writable projected place can be passed to an appropriate `init` parameter. Selecting a ref or ptr field slot of a raw record permits addressing that slot. Following the reference stored there reads its contents and requires readiness of the slot.

A typed null uses ordinary reference binding, for example `raw ptr request:T in O = null`. It supplies the concrete target type and actual owner to the readonly layout queries. The resulting byte counts can initialize independent `val` bindings. For an inline element, the same queries also work on an uninitialized place selected by a valid index. Selecting that place follows ordinary index evaluation and bounds rules. A query on a typed null can run before an array exists. [Fixed and array request syntax](RegionalOwnership.md#layout-queries-on-typed-raw-pointers)

An established typed raw array view exposes its readonly `.size` as an independent `UInt64`. No-fill construction establishes the count in the initialized header. A successful fit establishes the count from the selected shape even before `init` writes a header. In both cases the element slots remain raw. An uninitialized pointer slot by itself supplies no array view from which to obtain a size. [Fitted storage geometry](RegionalOwnership.md#fitting-and-reusing-storage)

A library or application author can explicitly assert readiness using the existing postfix type-assertion syntax. For example, given `raw ref slot:Entry in O`, the expression `slot : ref Entry in O` selects the place once and yields an ordinary reference to that same entry. A writable place gives read/write access. A readonly place can supply only a readonly view. The assertion applies to the declared type and retains its owner, lifetime, nullability and access restrictions. It performs no initialization, payload read or copy. Separate constructor, mandatory-write and custody obligations still apply.

The author making the assertion takes responsibility for the selected place actually containing an initialized object of its declared type **at that point**. A false readiness assertion has **undefined behavior**, even if the resulting view is never read. The language requires neither a readiness flag nor a runtime test. An implicit passage of a raw place to an ordinary readable interface supplies no such assertion. An ordinary type membership check retains its own static and runtime failure rules. [Expression type assertions](SymbolicDynamicScope.md#expression-type-conversion-and-assertion)

The [StringTable directory](CollectionsAndBuiltinContainers.md#slot-initialization-in-the-stringtable) illustrates the contract. Check that a published entry can be read through the asserted view, that a writable view selects the original storage, and that readonly or wrong-owner access still rejects. An unfinished entry stays outside the published prefix on failure. A false readiness assertion has no prescribed test output.

### Bounded init obligations and nullability

The destination's ordinary role determines the promised write. Init does not mean that an existing payload is absent at runtime, but its contract cannot use pre-existing readiness in place of its promised initialization. Apply H-445's write-before-read rule to the selected init storage, including declared place aliasing and runtime target aliasing through references that retain that initialization responsibility; no implicit input/output parameter mode follows.

| Parameter role | A successful initialization establishes | What does not discharge it |
| --- | --- | --- |
| `init val var tgt:String in D` (text prototype) | Install completed immutable text owned by D in the selected writable direct String place. | Reading the place before the required write, rebinding a different ref slot, or installing text from another owner. |
| `init val var x:T` for bits T | A valid bits write to the selected caller place before reading that init payload. | The caller having initialized x earlier; initializing an unrelated callee-local value. |
| `init ref var r:T in O` | A reference-slot write satisfying its declared non-null owner/access contract, with required target readiness by successful completion. | Merely writing through its old binding; rebinding a separate local ref; writing null. |
| `init ptr var p:T in O` | A nullable reference-slot write preserving O and declared access/readiness obligations for any selected target. | Leaving the old slot untouched, even if already null. |
| `init ref x:T in O` / shorthand `init x:T in O` | Initialization of the originally selected target under its declared obligations. | Establishing identity alone; rebinding the parameter locally to another target. |
| `init ptr x:T in O` | The ordinary target write on every normal completion, with non-nullness established before dereference. | Taking a null branch that completes normally without the promised target write. |

For a pointer-slot destination, null is an initialized absence value with the already established owner:

```cod
proc clear(init ptr var p:u64 in O) where {owner O} {
    p = null;
}

# O is fixed independently of the slot's uninitialized contents.
ptr output:u64 in arena;
clear(output);  # Initializes the slot to null in arena; no target is allocated.
```

This differs from a nullable borrowed target:

```cod
proc maybe_fill(init ptr p:u64 in O) where {owner O} {
    if (p is not null) { p <- 0u64; } else {}
}  # Reject: the null path completes normally without a target write.
```

Null/identity tests are permitted once the reference identity is available. An initializer can require a non-null ref, or use an ordinary failure/assertion path when no target exists; an exceptional exit owes no successful initialization. It cannot silently weaken init into an optional write. If an init reference slot is itself uninitialized, even a null test reads unavailable slot contents; initialize the slot before inspecting it. A bare reserved target identity remains usable without reading its unfinished payload.

```cod
proc increment(init n:u64 in O) where {owner O} {
    n <- n + 1u64;
}  # Reject: reads the init payload before the promised write.
```

Passing an already initialized scalar does not make increment an initializer. Ordinary read/write parameters express that operation. A write followed by a read, or a delegated init helper's successful completion followed by a read, uses the resulting flow evidence. Binding another reference to an init target does not erase its restrictions; distinct binding slots remain distinct places, and no global target-disjointness assumption follows. Unproved relationships may conservatively reject under H-447.

Init does not upgrade readonly target or field-path access. Initialization of a previously uninitialized const binding follows its ordinary one-time initialization permission; it does not permit rebinding an already initialized const slot. A writable target behind a const reference binding remains distinct from permission to rebind that binding. General resource reinitialization and remaining modifier spellings are not supplied by this table.

Promised writes must hold on every successful completion, after its required cleanup. Registering a deferred write establishes nothing until that action executes. A permitted deferred write can contribute to the successful postcondition; a skipped write, failing cleanup or a return path without required initialization cannot manufacture it. Failure leaves already performed public writes/effects intact and provides no blanket completion promise. Ordinary field/readiness facts may remain usable only where separately proved; neither rollback nor automatic publication follows.

**Acceptance / proof scope:** cover initialized and uninitialized actual places, pointer-slot null versus missing target, null tests before/after slot initialization, mandatory writes on normal branches and after cleanup, rejected early reads, identity-only use, const slot versus readonly target, helper delegation, original-target preservation and owner/access invariants. Complete aggregate/publication, generic/callable-view/recursive summaries, remaining modifier grammar and native transport remain work. Existing compiler argument modes and assignment-family destinations do not constitute a general init implementation.

### Named return construction and declaration-directed reception

H-571 selects the named construction form:

```cod
return { n -> count, true -> ready };
```

The form supplies an anonymous named result directly. Under H-572’s return-only proposal it maps expressions to output components, without constructing a first-class group object. Evaluate field expressions once in source order; labels select result fields and must be unique. Apply an independently declared field contract where present, otherwise the established result-inference policy. Do not canonicalize effect order when comparing structural shapes. For scalar value fields, snapshot at return preparation; later cleanup cannot reread n to change count. Missing required fields, incompatible types/modes/owners and incomplete construction reject. Schema identity and projection follow the compatibility section above; per-component destination capability and broader contextual grammar retain their scoped proof requirements.

At this labelled-field boundary, `-> name` denotes a field label. A callable-owner projection used as a field expression needs explicit grouping, as at D-10's named-argument boundary: `(callback -> O) -> owner_field`. This is a grammar distinction only; it does not grant an otherwise inadmissible field kind. Unlabelled return blocks keep their existing expression semantics; empty-product syntax is not selected.

### Receiving specifications

H-574/H-575 supplies a **receiving specification**, normalized below under H-592 delegation: a static association between returned field labels, declared or existing destinations, and explicit receiving operations. It is not an executable body or a first-class structural value:

```cod
# count and selected are new; total and cursor already exist.
{
    val count <-,
    ref selected = node,
    total <- count,
    cursor = node,
} := inspect();
```

Every specification entry requires an explicit `=` or `<-`. A declaration keyword introduces a new variable under ordinary declaration/shadowing rules; without that keyword, the lhs must name an already declared admissible destination. A declaration does not become an update merely because an outer variable has the same name. The rhs of each item is a **source-field selector** (a structural result label or named regional root), not a caller expression. Omitting it supplies the simple lhs variable name. It does not infer an operation or a destination kind.

| Receiving item | Meaning |
| --- | --- |
| `val count <-` | Introduce count from result field count using ordinary val initialization. |
| `val total:u64 <- count` | Introduce typed total from differently named field count. |
| `count <-` | Apply ordinary `<-` to existing count using field count. |
| `total <- count` | Write existing total from field count. |
| `ref selected = node` | Introduce selected using ordinary ref initialization from field node. |
| `selected = node` | Apply ordinary `=` to the existing reference slot selected. |
| `selected =` | Rebind existing selected from field selected. |
| `selected <- count` | Write through existing selected to its scalar target using count. |
| `func action = callback` | Initialize the lexical function holder from a compatible function-valued result field. |
| `action <- callback` | Replace the value in an existing writable function holder under its function contract. |

The bounded standalone grammar is:

```text
receiving_statement := "{" receiving_list? "}" ":=" producer statement_end
                     | "{{" receiving_list? "}}" ":=" producer statement_end
receiving_list      := receiving_item ("," receiving_item)* ","?
receiving_item      := receiver_head ("=" | "<-") field_label?
receiver_head       := ordinary_declaration_head | existing_simple_name
```

An ordinary declaration head contains its existing kind/type/owner/access syntax, without an initializer; otherwise the name must already resolve to an admissible destination. An unknown bare name does not implicitly declare a variable. A comma separates entries. The closing delimiter completes the last item, optionally after a trailing comma. Here `statement_end` denotes the existing termination rule for the enclosing statement. An empty specification discards every component of an independently established structural result, preserving all production effects and required cleanup; it does not introduce an empty structural type or relax producer checking.

Type/owner/access annotations retain their ordinary declaration meanings. A new scalar ref initialized from an independent value may use D-23’s permitted lexical materialization; an existing ref rebound with `=` cannot obtain that permission merely by appearing in a receiving group. A new `val` declaration with `=` or a new `ref` declaration with `<-` still rejects. Preserve independently admitted ptr shorthand rather than inventing a universal ref/ptr declaration rule. Numerical compatibility and D-16 validity remain unchanged; neither labels nor type inference provide a new conversion.

For example, when count is a val scalar output, `{ r <- count } := inspect();` can write an existing writable scalar referent. `{ r = count } := inspect();` rejects for an ordinary existing ref because the field supplies no storage target. `{ ref r = count } := inspect();` is instead a new declaration and may materialize the returned scalar under its existing rules. Explicit operators therefore remove the need to choose an implicit slot-versus-target policy from the alias or field type.

Reference rebinding keeps the destination’s fixed target owner and permitted access. Bits transfer may cross owners without retaining a source reference. A `const ref` slot cannot be rebound but may still support `<-` through a writable target; `ref r:const T` may support admissible rebinding but cannot write the readonly target. Ptr binding can retain null under the fixed-owner contract; payload operations still require valid non-null/readable storage or the already admitted checked operation. Complete callable and owning operations retain their separate preparation, consumption and cleanup rules rather than becoming generic bits copying.

**Selectors and lexical lookup.** The bounded specification uses simple receiver names and simple source-field labels. New-receiver annotations use ordinary declaration/type syntax; they do not introduce arbitrary runtime expressions. An explicit selector is one source-field label. An omitted selector uses the lhs name. In `{ count <-, selected = }`, the comma ends the first item and the closing brace ends the second. They select the fields `count` and `selected`, respectively. Empty-rhs assignment remains invalid outside this grammar. Unknown fields reject even if a caller variable has that name. Missing receiving entries are allowed; missing required fields of a structural result construction are not. Existing-region selection leaves omitted stored roots untouched. A receiving subset supplies no overload-selection or return-type-inference evidence.

No entry may contain arithmetic, a call, indexing, a computed field selector, a nested assignment or control flow. For an independently admissible addressable field/element, the caller can first declare an ordinary place alias outside the spec, then name that alias as an existing receiver. That preserves the ordinary one-time place selection and owner dependency without adding an expression evaluator to the specification. Type/owner annotations and omitted inferred types retain their ordinary static checking; this restriction grants no new type-query effects.

All existing receiver names and the producer expression resolve in the preceding caller environment. A new receiver introduces a binding only under successful reception; it is not an input to another specification entry or to the producer. In `{ val count <-, total <- count } := inspect();`, the second count selects the same output field, not the new local value. Duplicate new declarations and a new/existing receiver-name collision within one specification reject; do not guess whether a bare name denotes a new binding or an outer variable. Reusing an output selector is distinct from conflicting writes to a destination, whose policy remains separately scoped. Ordinary shadowing outside that ambiguity remains unchanged.

Consequently, `{ ref chosen = cell, chosen <- count } := inspect();` cannot use the newly declared chosen as the second destination. That would describe a program which follows one result to determine another destination. Write separate ordinary code after reception if that dependency is intended. The lhs itself declares only destinations and operations, not statements to execute after the call.

Single braces do not add a full lexical scope. Successful new bindings remain in the enclosing scope; existing-only specifications introduce no auxiliary field names at all. Double braces implement H-573’s temporary-scope goal using the same restricted specification:

```cod
# Temporary declaration: count ends with this operation's explicit full scope.
# A captured ref preserves its selected live target.
ref total:u64 = 0u64;
{{ val count <-, total <- count }} := inspect();
# The target update remains; a val total would instead be updated only locally.
```

The standalone double-brace form is equivalent to placing its single-brace receiving statement inside an ordinary explicit full scope: that scope covers producer evaluation, reception and required cleanup/effect restoration. Existing destinations still resolve from the preceding environment; new names are invisible to the producer and do not escape the operation. H-FULL-SCOPE-CALLABLE-20261117 applies ordinary capture rules to those destinations: scalar/callable value writes and independent reference-slot rebinding affect invocation locals; writes through a captured reference or admissible declared place remain observable, without rollback. Use single-brace reception in the enclosing scope to update an enclosing value holder directly. Temporary receiving does not create a special capture-by-place permission. Ordinary full-scope lifetime/access checks forbid escaping a newly materialized target through another receiver or capture.

This syntax adds no arbitrary executable statements, callbacks or explicit defer declarations to the spec. To use the new variables in further code, write an ordinary explicit full scope containing the single-brace receiving statement and those subsequent statements. Existing-only reception needs no temporary names merely to rename fields. Generator headers reuse item mappings but retain D-29's separate repeated-handoff and control-lifetime obligations; this standalone temporary form does not decide their storage lifetime.

### Region sources for receiving

H-595 also admits an independently typed intrinsic structural region as the source of the same receiving specification. Nominal regions have no roots to receive. [D-13 named roots](GraphGrainedMemoryManagement.md#named-root-access-and-receiving-specifications) defines the selected source fields. Existing destination selection precedes RHS evaluation as usual; evaluate the region expression once, then use its actual owner/layout/access and field readiness. New receivers do not become inputs, and ordinary partial/reordered/repeated selectors, temporary scopes and overlap rules continue.

A callable structural result supplies prepared component results; an existing region supplies addressable stored fields. This difference determines ordinary operation and cleanup behavior. `{ ref n = count } := state;` borrows the regional bits place, whereas a callable's independent val result may materialize a new lexical target under D-23. `{ ptr p = next } := state;` creates an independent local reference binding to the selected target, not a declared place alias of the regional slot. Use ordinary `state.next = target` or standalone `var link -> state.next` to update that slot. Receiving introduces no extra item operator or source-place alias form.

Reading an existing region for reception does not consume its owning holder. Unselected roots remain untouched, including unread payloads; there are no omitted-component cleanup actions for those stored fields. An empty spec evaluates its region source but selects no roots. Any temporary owned region produced by that expression still has ordinary temporary cleanup: a retained reference must not outlive it, while independently received bits can. This is not structural-result projection or a new whole-region transfer operation. A callable returning a structural result with an arena component is still governed by its result schema; do not automatically flatten that component's roots.

The reuse adds no first-class structural result value, arbitrary pattern expressions, regional callable storage, owning user-ADT fields or generator form accepting a region in place of a generator call. Accept source-field/mode/owner-compatible reception and exact source effects; reject missing fields, invalid operations, unproved root readiness, access escalation and owner escape. Region construction's per-root initializer is a separate preparation boundary, not a receiving block.

### Receiving semantics and optimization boundary

A specification expresses destination relationships, while the compiler chooses storage and delivery machinery that preserves their semantics. It creates neither a callable body nor a required runtime mapping object. Field resolution and receiving operations are checked statically. Each field retains its independently established value/reference/callable/ownership contract; `=` and `<-` retain the admitted operation rather than asking the compiler to infer intent from types.

**Preserved ordinary boundaries:** existing receivers use D-23’s destination selection before the producer. For `=`, retain the selected binding slot; for `<-`, retain the selected payload target. A pre-existing named place alias retains its earlier selected place. Necessary target/null/lifetime checks follow the ordinary operation, and owner-plus-locator resolution survives permitted backing growth. New receiver storage follows its ordinary declaration/initialization contract; a specification does not turn a new binding into a readable forward reference or add allocation rollback.

Execute the producer exactly once and finish its required cleanup/final return selection before successful receiving updates. An admitted producer-side rebind of r does not change the target already selected by `{ r <- count } := inspect();`. A source-level equivalent optimization may eliminate materialized temporaries or use registers/forwarded private destinations, but it may not write a public receiver early when the producer could observe that write. Independent val outputs retain their prepared bits; borrowed outputs retain selected targets/owners/access, not frozen payloads. The spec grants no hidden lifetime extension or source-variable reread.

<a id="borrowed-read-overlap-and-diagnostics"></a>
### Receiving overlap and diagnostics

H-593 additionally makes **cross-entry write/write overlap undefined behavior**, including when every returned component is an independent val snapshot. Distinct receiving entries must not write overlapping semantic destination storage. This covers payload writes, reference-slot writes and otherwise admitted overlapping subobjects; reference rebinding writes its slot, not the selected referent. Accidental equality of the written values does not create an exception. Compiler-created temporaries or storage reuse cannot manufacture a source-level conflict.

For `{ a <- first, b <- second } := pair();`, where pair returns independent 1 and 2 and a/b select the same target, there is no promised final 1, 2 or other result. To require ordered writes, receive into distinct ordinary values and then execute `a <- first; b <- second;` as separate statements. Those sequential operations retain their ordinary semantics even when a and b share a target.

H-576 makes **cross-entry receiving write / borrowed-read overlap undefined behavior**, under the program author’s responsibility. For distinct spec entries i and j, a receiving write by i must not overlap storage whose payload j reads through a returned borrowed reference. The rule concerns the semantic storage selected by the source program, including otherwise admitted overlapping subobjects; compiler-created temporary reuse cannot manufacture a violation. Neither receiver spelling nor a promise of readonly access proves target disjointness.

```cod
proc views(a:u64 in O, b:u64 in O)
    -> { ref first:u64 in O, ref second:u64 in O }
    where {owner O} {
    return { a -> first, b -> second };
}
val a:u64 <- 1u64;
val b:u64 <- 2u64;
{ a <- second, b <- first } := views(a, b);
# Undefined: each receiving write overlaps the other entry's borrowed read.
```

This spec has no guaranteed (2,2), (2,1) or other result. The compiler may snapshot borrowed payloads, reorder reads/writes or otherwise optimize under the non-overlap requirement. A warning does not select a recovery behavior. This is not an unspecified choice between two permitted outcomes and does not require a runtime check or exception. For defined inputs, ordinary effect, value, owner, initialization, failure and cleanup contracts still govern optimization.

| Situation | Scope of the rule |
| --- | --- |
| One entry writes a target which another entry reads through a borrowed result | Undefined, including a readonly borrowed view when a different writable path performs the write. |
| Independent val output fields swapped into existing variables | No borrowed payload reads remain; ordinary independent value semantics apply. The corresponding a/b example gives (2,1). |
| A new val receiver reads a borrowed field while another entry overwrites that field’s target | Undefined too; declaring the receiving variable val does not retroactively make the producer return a value snapshot. |
| Several borrowed reads share a target, with no conflicting receiving write | Allowed under ordinary access/lifetime rules. |
| Distinct ref/ptr destination slots bind the same returned target | Ordinary runtime target sharing; binding reference identity does not itself read or write the referent payload. |
| One ordinary transfer reads and writes its own target within a single entry | This cross-entry rule adds no prohibition; retain that operation’s established semantics. |
| Multiple entries write overlapping destinations, including independent val outputs | Undefined under H-593; neither source order nor a bounded set of final values is promised. |

The compiler must not turn this scoped condition into a global no-target-sharing assumption. Unique owners do not imply unique targets, and differently named owner parameters need not denote distinct actual owners. Existing single-destination operations outside a receiving spec are unchanged. Owner lifetime, fixed-owner rebinding, non-nullness, access and definite-initialization requirements remain in force; this decision does not relabel unrelated invalid references as permitted source.

**Diagnostic plan.** Report detected receiving write/borrowed-read or write/write overlap as a warning, with opt-in promotion to a compile error. This includes statically established conflicts; warning-as-error is the selected escalation, not a mandatory new runtime trap. The diagnostic should identify the spec entries, selected write and conflicting borrowed-read/write provenance. No warning code or command-line flag spelling is selected here.

Diagnostic completeness is not a prerequisite for the source rule. Cheap direct/proven-place cases are a reasonable first implementation; broader interprocedural, subobject or potential-overlap analysis may follow when its cost is justified. Absence of a warning is not a guarantee of disjointness. Do not impose a universal proof-of-disjointness requirement or automatically reject every uncertain receiving spec. The exact precision policy for possible rather than established overlap remains implementation/design work; no analysis, warning flag or native optimization is claimed implemented.

Acceptance should check warning evidence and opt-in error behavior once the diagnostic exists; a UB program must not acquire a test asserting one particular execution result. Defined controls include value-returning swaps into distinct destinations, read/read target sharing, binding one target into distinct reference slots, sequential writes outside the spec and valid single-entry self-transfer. Preserve diagnosis of independent type/owner/access/init errors and D-16 validity. The bounded receiving grammar is specified above; cleanup/ownership transport and diagnostic precision retain their separate review boundaries.

A producer failure performs no final receiving updates, although earlier permitted destination-preparation/producer effects remain. For defined receiving specifications, a later receiving-operation failure retains earlier valid effects under the applicable operation and initialization-group/unwinding rules; incomplete new bindings are not published as successful results. Retained complete/owning components require exact cleanup; omitted borrowed outputs do not destroy their targets. There is no whole-group transaction, automatic allocation rewind or C++ object copy/move model.

Repeated result selection is permissible only under the component’s ordinary consumption rules: bits may supply several transfers, borrowed targets may be reused under access/lifetime rules, and dedicated callable construction retains its own independence/cleanup. An owning result cannot be consumed twice. Different existing names may denote the same place/target; this supplies no general exclusivity, but H-576/H-593’s cross-entry write/borrowed-read and write/write conditions must be obeyed. Releasing or replacing an owner needed by a pending component/destination remains subject to checked dependencies; unproved combinations reject. The specification no longer requires creating a var alias of an owning holder, but this does not itself qualify a new multi-output ownership protocol.

**Acceptance / unresolved scope.** Cover new/existing/mixed specifications; same-name omission and explicit renaming; partial/reordered/repeated selectors; producer and existing-receiver lookup before new bindings; rejection of arbitrary expressions, forward receiver dependencies and ambiguous new/existing-name collisions; ref initialization versus rebind versus target-write; const/null/owner boundaries; direct/stored/recursive producers; pending return replacement/cleanup; preserved pre-RHS selected destinations; write/borrowed-read and write/write UB boundaries, planned warning/error escalation and defined sharing controls; preparation/receiving/temporary-scope cleanup failures and exact release; rejected scope escape/owning dependency errors; and D-16 compatibility. H-575 selects the declarative/no-arbitrary-expression requirement; H-576/H-593 selects the scoped receiving-overlap UB and warning policy. The bounded standalone grammar/lookup/temporary scope is selected under H-592; diagnostic precision, broader lifetime extensions and full proof/native transport remain pending-human; D-18's separate value-input review and current compiler coverage are unchanged.

### Engineering assessment and acceptance boundary

A return-only structural contract avoids implementing general anonymous aggregate objects, their field mutation/lookup, aggregate storage classification or a group lifetime solely for named multiple results. It still needs checked multi-output signatures, label mappings, shared/specialized native transport, per-component initialization/owner evidence and exact preparation/abandonment cleanup. Reuse the logical pending-result/completion model; a function returning several outputs is not a set of unrelated calls or immediate public init writes. Current general aggregate field support is incomplete, but a result-only design should not require it for independently supported scalar, borrowed or callable output categories.

The mainline developer’s read-only assessment finds this meaningfully smaller than general lexical products, with no unavoidable first-class-product requirement or separate runtime. Current syntax/checking/native paths transport one result payload; adding several outputs is substantive callable-boundary work, not a parser-only change. A checked result-contract sequence with statically mapped labels is a plausible organization, not a selected IR or ABI. Complete callable values may themselves have these result signatures without capturing a group payload. Owned-output dependencies, failure-prefix cleanup and propagation through every general/specialized path remain important proof boundaries. No code/build/tests were performed for that consultation.

Acceptance must cover explicit/inferred/generic callable results; direct/stored and recursive forwarding; label reorder with unchanged effect order; partial reception and omitted callable cleanup; independent per-component owners and dead-owner rejection; preparation failure, return replacement and outer cleanup failure; growth-safe destinations; and rejection of structural group variables, storage, sum schemas and incompatible branch labels. The selected schema identity/projection and result-bound-owner rules need complete checking and transport evidence; foreign transport and new inspection syntax remain under review. No current compiler support, performance estimate or physical ABI is claimed.

### Bounded result and initialization work remaining

The current structural-result, receiving, named-root and init profile has explicit source rules. Its remaining complete proof/native work does not reopen their already selected syntax or ordinary owner/lifetime criteria:

| Area | Selected source boundary | Remaining implementation/qualification scope |
| --- | --- | --- |
| Results and receiving | Result-only labelled products, explicit per-item operations, partial/renamed/new/existing reception, prior destination selection and scoped overlap UB. | Complete multi-output typing, private preparation/delivery, diagnostic coverage and transport through direct/stored/specialized calls. |
| Projection and owners | H-591 ordinary result projection and H-594 result-bound owner dependencies; omitted owned outputs release under ordinary liveness. | Dependency-preserving projection, independent inference, exact omitted/abandoned cleanup and growth-safe destinations. |
| Init destinations | H-601/H-602 ordinary reference versus explicit var-place roles; bounded null/write-before-read/completion rules above. | Complete modifier grammar, aggregate/readiness/publication proofs, recursion/indirect calls and native destination transport. |
| Region construction | Named roots, per-root/free initialization, construction-local owner, whole-region init helpers and no allocation rollback. | Actual-schema completion, conservative partial/recursive proof coverage and exact acquired-region failure cleanup. |

The overlap-warning implementation may begin with direct/proven cases under H-576/H-593; missing diagnostics do not establish safety or change UB into a defined execution order. Common init/construction cases may be recognized first under H-447, with explicit conservative rejection when required facts cannot be proved.

Field-level structural `if returning` patterns, broader variance beyond ordinary admitted component compatibility, first-class anonymous aggregates, callable-bearing ordinary ADTs and generalized stored external-owner fields are separate unselected extensions. They are not required for the current result-only profile. The current `if returning ()` presence check and explicit complete return reconstruction remain available under their existing contracts. This distinction is not blanket implementation approval: each new mechanism still needs its scoped authority and acceptance evidence.

## Bits classification and representation obligations

The proposed compiler separation is nominal type identity → resolved representation facts → placement/view → native transport. Classification must not replace nominal identity, actual-owner facts or abstract dispatch evidence.

| Obligation | Proposed integration / unresolved boundary |
| --- | --- |
| Concrete product | Check each instantiated direct field recursively; reject a ref/ptr or other non-bits constituent. Cache by resolved type identity and arguments, not source alias or actual owner. |
| Finite sum | Check all payloads and tags for finite bits representation. Preserve active-alternative validity. Concrete source/tag/layout work remains required; no tagged-union ABI is selected here. |
| Generic or recursive type | Distinguish unresolved evidence from proved non-bits. Detect infinite by-value expansion; pointer recursion is non-bits rather than a recursion escape in the classifier. Source constraints and diagnostics need an explicit contract. |
| Storage and field access | Address lexical and regional payloads through a common place abstraction retaining owner, access and initialization facts. Stored regional references retain their relative encoding; a temporary native address is not a persisted CoD edge. |
| Payload transfer and borrowing | Only pure bits permit whole-payload transfer, requiring initialized valid contents. Reference binding retains a target/actual owner and does not duplicate the referent. Field readiness does not create generic object copy/move semantics. |
| Layout and native calls | Separate aggregate payload layout from reference transport. Preserve existing regional offsets; choose local aggregate argument/result transport with recursive callable and AOT requirements visible. No ABI choice follows from adding a classifier predicate. |
| Numeric validity | Bits eligibility promises no zero-validity or numeric conversion. D-16 fractions retain fixed payload/nonzero denominator and representation-independent UoM; array SoA/layout policy remains separate. |

The implementation dependency order is representation facts, aggregate places/initialization, payload operations, construction, then parameter/result/capture/TLS integration. Each increment must name incomplete admitted forms rather than present them as forbidden language. Classifying bits ADTs is not permission to make C++ `regional_*` objects stack-copyable.

## Owner-directed construction

The proposed compiler check for the confirmed construction behavior carries the resolved target type, actual destination owner, allocation capability, ordered field initializers and result access. Source forms feed that check; ordinary storage construction and intrinsic acquisition have distinct cleanup responsibility. This is a compiler organization proposal, not a new runtime object or universal allocator interface.

| Source situation | Required behavior and implementation boundary |
| --- | --- |
| Exception type T | Use [`make exception T(...)` or `make exception T { ... }`](ExceptionControl.md#make-exception-expressions) to receive a complete owning result normally. The optional `in region (bytes -> capacity)` configures a fresh region. In `make exception T from cause { ... }`, evaluate the cause once and construct the fields in its region. Combining the clauses rejects. Ordinary `make T [in o]` rejects for an exception subtype. |
| Explicit `make T in r` for ordinary data | Use r only if it supplies the required placement/capability. Reject a conflicting receiver owner before runtime evaluation. H-384 confirms explicit selection and mismatch rejection; H-438 supplies the generic owner allocation-access rule. |
| Ordinary data, omitted owner, receiver has one unique owner and suitable allocation access | Construct there. A field may supply its containing owner to an explicitly written nested make. H-386 accepts this contextual inference. |
| Ordinary data, omitted owner, no contextual target owner | Use the current full lexical scope (`here`) for any lexically eligible type, including a nominal sum with same-owner reference fields. The selected scope must outlive every use. |
| Ordinary data, receiver selects a const owner | Reject construction in that owner, including a fresh readonly result or otherwise admitted implicit target materialization. Do not silently choose another owner. |
| Ordinary data, receiver selects a non-const owner | H-438 permits construction using that actual owner; retain placement, policy, capacity, initialization and failure checks. |
| Initializer retains a reference result | Check actual owner/access. A non-bits graph is never implicitly copied; independent bits materialization and readonly reference reception remain distinct below. |
| Regional scalar `ref` field initialized with `=` | An independent bits result initializes a fresh target in the containing object's actual region. A compatible reference binds its existing same-owner target. [Field rule and example](#initializing-a-regional-scalar-ref-field) |
| Regional scalar `ptr` field initialized with `=` | Independent scalar bits, including numeric zero, initialize a fresh present target in the containing region. A compatible view retains its target or absence. Explicit `null` initializes an absent edge without allocating scalar storage. [Credit-limit example](#initializing-a-regional-scalar-ptr-field) |

An explicit `in here` selects the current full lexical scope and must agree with any required owner. Omission uses the context first. A required owner that is ambiguous, inaccessible or readonly cannot be bypassed by allocating locally. The construction form is `make`; `local` remains available as an ordinary identifier.

Illustrative candidate source, not current parser acceptance:

```text
ref p:Point = make Point { x <- 1; y <- 2 };
ref n:Node in r = make Node in r { ... };
ref bad:Node in r = make Node in s { ... }; # Reject distinct actual owners.
own region arena:Root <- make region(bytes -> capacity_hint) { ... };
```

Completed construction must preserve initializer order and effects and publish only a valid initialized result. Bare typed reservation has the separate identity-only contract below. Existing D-17 failed acquisition cleanup does not promise rollback of effects or arbitrary reservations in an already-live region. Nested constructor naming/access, partial construction and allocator-policy interaction require review before implementing an uncovered case. Explicit owner spelling cannot bypass readonly allocation checks or same-owner stored edges.

### Initializing the storage parent of a product

A `Child` constructor starts with initialization places for its own declared fields and one uninitialized embedded `Parent` destination. It has no reference to the whole child. The inherited fields become accessible together when the parent is ready. Write `super(args)` to run an applicable constructor of **the direct parent**, in place, under the child’s actual owner. A normally completing call, including the parent’s cleanup, establishes parent readiness. From that point the child can read or write inherited fields under their ordinary access rules. An ordinary [OO super-call](DomainLanguageDesign.md#super-calls-in-oo-bodies) requires an initialized receiver. A constructor has field destinations and never acquires such a `self`.

```cod
data Key { id:u64 }
func Key(raw:u64) {
    assert raw != 0u64
    id <- raw
}

data TaggedKey extends Key { tag:u64 }
func TaggedKey(raw:u64, mark:u64) {
    super(raw)
    tag <- mark + id
}
```

`make TaggedKey(7u64, 2u64)` establishes inherited `id` as 7 and then `tag` as 9. A zero ID fails the parent’s assertion before the tag initializer. Moving the read of `id` before `super(raw)`, or assigning `id <- raw` in its place, fails the readiness check. The same rule applies to access in a helper or deferred action at the point it runs. A constructor may prepare arguments and initialize its own independent fields before calling `super`.

Check **exactly once on each normally completing construction path**. Two exclusive branches may call different applicable parent constructors. A branch that omits the call cannot join a later inherited-field read or publish a completed child. Calling a parent twice on one path rejects, even when it has no fields. Each level initializes its own direct parent, so a grandchild cannot jump over its parent constructor. Preparing a failing argument never enters the parent. An escaping parent failure leaves the embedded parent unready and retains ordinary effects and cleanup. Catching the failure alone grants no field access or permission to publish the child.

Ordinary constructor selection applies to the written arguments. `super()` requires an applicable niladic constructor. The storage-parent relation supplies no positional constructor inferred from field order. A flat list of child and inherited field initializers cannot stand in for explicit parent construction. For an exception product, the exception construction operation still establishes the one [runtime base](ExceptionControl.md#runtime-base-of-an-exception) of the whole object. Calling a domain parent constructor creates no second exception, region, trace or cause.

### Initializing a regional scalar ref field

During ordinary ADT construction, a scalar `ref` field can receive either independent bits or a
reference to existing storage. Evaluate the initializer once. For independent bits, the
containing object's actual region supplies storage for one fresh scalar target. Check the
scalar type and allocation permission and initialize the target before making the field
available for reading. The author can write the initializer without a nested `make`.

```cod
data StockCounter { ref remaining:u64 }

ref first = make StockCounter in r { remaining = 12u64; }
ref shared = make StockCounter in r { remaining = first.remaining; }
ref snapshot = make StockCounter in r { remaining = (first.remaining); }

shared.remaining <- 9u64
# first.remaining now reads 9. snapshot.remaining still reads 12.
```

The second constructor binds the target already owned by `r`. The third reads its bits and
initializes a distinct target in `r`. Two initializers using the same literal also yield
distinct targets. Binding an existing view checks its actual owner and target access. A view
from another region or a readonly view supplied to a writable field fails those checks.
An explicit scalar projection such as `(source.remaining)` supplies independent bits.

Only the fresh-target path uses additional region capacity for that scalar. Insufficient
capacity takes the ordinary construction failure path. The enclosing result stays unpublished.
Earlier successful allocations and effects in an existing region follow the ordinary
initialization rules. Later `=` on an initialized field rebinds the edge to an existing target,
and `<-` writes through the selected target. An inline `val` field holds its payload directly.

### Initializing a regional scalar ptr field

```cod
data CreditPolicy { ptr limit:u64 }

ref blocked = make CreditPolicy in r { limit = 0u64; }
ref uncapped = make CreditPolicy in r { limit = null; }
```

The first initializer creates a present target in `r` containing zero. The second initializes
the field to absence and needs no capacity for a scalar target. Both policies still require
storage for the enclosing object. A program can distinguish them with `blocked.limit is not null`
and `uncapped.limit is null`.

Apply the same once-only evaluation, fresh identity, allocation access and initialization
checks as for a scalar `ref` field. Two independent zero initializers produce distinct targets.
An initializer selecting a compatible nullable view preserves its presence and, when present,
its actual same-region target and access. It need not read the scalar to establish the binding.
If allocation for a fresh target fails, construction fails before publishing the policy.
That failure cannot deliver a policy with an absent limit. Later field rebinding and payload
writes use the existing `=` and `<-` rules.

### Sum instances and independent bits

```cod
data Decision = Backorder {} | ShipFrom { warehouse:u64 };
data Plan = Done {} | Again { ref next:Plan };

ref shipped:Decision = make ShipFrom { warehouse <- 2u64; };
ref end:Plan = make Done {};
# archive is a writable region with a direct Decision root named disposition.
archive.disposition <- shipped;
```

Both declarations construct an instance in the current full scope. The assignment transfers the initialized Decision tag and payload into archive's own storage. The result survives release of the lexical owner. The transfer requires every alternative of Decision to be pure bits. Plan has a reference-bearing alternative, so even its fieldless Done case supplies no whole-value transfer for Plan. A new Plan under another owner requires a separate construction or an explicit graph-transfer operation.

For a fresh sum instance, select its dctor with `make`. An explicit receiving owner, as in `ref answer:Decision in archive = make Backorder {};`, supplies the allocation destination. Testing `answer isa Backorder` only inspects the active alternative. A constructor overload may use its destination owner even when its fields contain only bits. A bare dctor call has no independent value-construction contract in the current language. First-class aggregate value expressions and result transport have their own design scope. [Sum construction](DomainLanguageDesign.md#sum-object-construction-and-reference-storage)

## Region construction and named root initializers

An ordinary region needs no swarm at construction. It can serve as local scratch or, if it meets a typed chan’s message contract, travel as a packet. In `own region within(s) r <- ...`, the actual live swarm `s` must release `r`. A same-swarm launch may hand the binding to an eligible entry. Sending the region through any chan is invalid. The right-hand acquisition expression has its own construction rules. [Swarm ownership and region release](ActorChannels.md#swarm-ownership-and-region-release)

H-596 requires individual root initializers; H-597 accepts a construction-local owner name, and H-598/H-599 admits initialization through helpers in a free initialization block. A named structural region schema fixes the root labels, storage kinds and full component contracts; construction supplies their initial contents in the new region. The bounded form uses `make region`, with allocator arguments separate from the initialization block:

```cod
data Node { value:u64 }
region State { count:u64, ref head:Node, ptr optional:Node }

own region state:State <- make region {
    count <- 1u64;
    head = make Node { value <- 7u64; };
    optional = null;
};
```

The head destination supplies the new region as the contextual owner for its nested make; null obtains that same owner from the declared ptr root. Explicit owner annotations must agree. `in here` continues to denote its ordinary lexical owner and is not silently reinterpreted as the region under construction. No omitted constructor schema is inferred merely from arbitrary initializer labels; independently established construction context retains its ordinary inference role.

Every root must be definitely initialized on each successful completion of the block. Named initializer entries cannot name an unknown root; repeated ordinary writes are allowed and do not create another field. Missing initialization rejects; no implicit zero/default-null root initialization is added. An empty block completes only a schema with no outstanding root initialization obligations. Use `<-` for direct bits roots and `=` to establish ref/ptr root bindings, following ordinary field-kind rules. A root ref initialization is not a later write through an uninitialized reference. Implicit materialization beyond the independently admitted bits cases retains its separate D-22 review; the explicit nested make above needs no non-bits transfer or graph copy.

Evaluate allocation arguments once in source order before acquisition. The optional `capacity_hint` supplies the size hint for a whole-page virtual reservation and, where supported, for committing backing. The initial span must fit the actual root allocation. Ordinary allocation follows [live growth of private regions](RegionalAndLexicalStorageRefactor.md#live-growth-of-private-regions). A separate hard budget may bound growth. After acquiring the new owner and reserving its typed root storage, evaluate root initializers once in written order, independently of schema declaration order. Each completed item establishes its root's initialization fact. Root fields are selected by labels inside the braces. The free block admits ordinary initialization statements, admitted local declarations, control flow and helper calls. It executes in source order; it is not an unordered root map. Its local names remain internal to construction, while ordinary explicit full scopes retain their own lifetimes and cleanup. Root labels on initializer destinations select that new region's fields; a local-name collision requires explicit qualification through the construction binder rather than an ambiguous implicit choice.

All roots belong to the same actual region. Their direct bits occupy its storage; every non-null stored ref/ptr targets that same owner. An externally live object in another owner cannot be installed merely because its lifetime is long enough or its type matches. Setting a reference slot does not by itself prove its target readable. Successful construction must satisfy every root's declared access/null/readiness contract under the existing initialization proof; staged graph construction does not gain a bypass.

The new resource has one cleanup responsibility from acquisition until successful delivery. Publish the completed owning result only after all root initializers and required construction cleanup succeed. On failure, release that unfinished region exactly once and perform ordinary cleanup of initializer temporaries. Prior effects on existing storage remain: this is normal cleanup of a newly owned resource, not an allocation checkpoint/transaction for other live regions. A reference published through an initializer must satisfy ordinary lifetime checks including failure paths; do not silently retain failed construction storage to repair an escape. The caller's new owning declaration is not available as an initialized source inside its own RHS.

### Arguments to built-in region construction

Use `own region state:State <- make region { … }` to create a private RAM region. The receiving type supplies the structural schema. The braced block initializes its roots. For intrinsic acquisition, the argument list follows `region` directly. A private builder takes optional labeled arguments written as `expression -> label`. Omitting the list or writing `()` uses the defaults. An explicit structural schema or [construction-local binder](#construction-local-owner-and-helper-initialization) can still precede the braces.

A [nominal region type](GraphGrainedMemoryManagement.md#opaque-nominal-region-types) gets its constructor parameters from its package declaration. Selecting that constructor binds its declared inputs. Intrinsic backing options belong to the intrinsic acquisition, and root labels belong to the structural initializer.

The packet example below uses `max_backing_size` to impose a hard budget. [All intrinsic region construction options and defaults](../spec/Storage.md#region-construction-options)

Evaluate each option once in written order. A runtime expression may select `ptr_bits`. An unsupported value throws immediately at that option, before later options, acquisition or root initialization. Values other than 32 and 64 are reserved. Unknown or repeated labels reject. The hint can be specified independently of the hard maximum. Every allocation must fit the logical backing limit even if page rounding reserves more virtual space. Apply the smaller of the explicit maximum and the format’s representable backing size, using checked arithmetic. A 4 GiB limit for a 32-bit format covers the **whole** backing. The size of a reservation is independent of the width of its stored pointers. [Graph layout and owner rules](RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout)

```cod
region Packet { sequence:UInt64 }
own region small:Packet <- make region { sequence <- 1:UInt64 }
own region bounded:Packet <- make region(72:UInt64 -> max_backing_size) { sequence <- 2:UInt64 }
```

With a receiving type of `Catalog`, the builder can use `make region(requested_bits -> ptr_bits, limit -> max_backing_size) { count <- 4u64 }`. A width of 48 throws before evaluating the limit or initializing the count. The 32-bit default applies to construction. Opening an existing DBMR requires the expected width. [DBMR modes](#dbmr-modes)

### Construction-local owner and helper initialization

H-597 accepts an optional region binder that lets later initializers name already initialized roots and give initialization/allocation helpers the new owner explicitly:

```cod
own region result:State <-
    make region r:State {
        count <- 1u64;
        head = make Node in r { value <- r.count; };
        optional = r.head;
    };
```

The binder r is a construction-local borrowed region name; it does not create another owner, another root or a lexical-scope region. Its field reads require preceding initialization facts, so reversing the first two items would not permit reading count. A whole-region/helper argument must satisfy the helper's actual shape, access and readiness contract; a complete-region annotation cannot launder unfinished roots. Intrinsic allocation may use the established owner without reading root contents. Ordinary region parameters do not bypass whole-region readiness merely by requiring a smaller field subset; initialization helpers retain their explicit init contract. No consuming operation may extract the constructor's cleanup responsibility before success.

Without the optional binder, contextual make/null cases remain expressible. Use the binder for explicit region/root access in helpers and dependent initialization; do not introduce an ambient default allocator or reinterpret here.

H-598/H-599 admits delegation of the whole construction to an init helper:

```cod
proc initialize(init region r:State) {
    r.count <- 1u64;
    r.head = make Node in r { value <- r.count; };
    r.optional = r.head;
}

own region result:State <- make region r:State {
    initialize(r);
};
```

`init region` borrows the already allocated region for root initialization. It does not initialize/rebind the caller's owning handle, transfer cleanup responsibility or accept a region schema as a user-data value. Its normal-completion contract requires initialization of every root in that actual construction schema, with the ordinary mandatory-write obligation; merely receiving already initialized storage cannot substitute for the promised writes. Before a root's first required write, reading that root is forbidden. Passing responsibility to another init helper is permitted and retains the same obligation. An ordinary region parameter requires the whole region to be ready; no guessed helper usage or optimizer evidence weakens that boundary.

Treat whole-region readiness as coarse state: constructing until all root contracts are established, then ready. Local definite-initialization facts for the finite named slots are enough to recognize an earlier initialized count and derive that completion. Branch joins retain only facts established on every continuing path; reads and helper calls cannot manufacture missing facts. No runtime readiness flag or full field-sensitive interprocedural analysis is implied. For the first sound implementation, whole-region init summaries establish the complete set on normal return; unknown partial/recursive relationships may reject. A narrower structural parameter requirement must not mark additional concrete roots ready without proof; require full construction-shape coverage for the whole-region summary.

Explicit `init val var`/`init ref var`/`init ptr var` place parameters may separately initialize eligible root slots under their declared bits/reference-slot roles. Plain init ref preserves ordinary borrowed-target semantics; it does not silently select a root reference slot. Selecting an uninitialized slot as an init destination does not read its old contents; initializing a ref/ptr slot still does not initialize its referent. A helper with only ordinary readable parameters cannot receive an unfinished region. On exceptional helper exit, no successful whole-region completion is promised; construction follows its ordinary cleanup, retaining permitted external effects. Init does not grant owning extraction, early publication with invalid lifetimes or arbitrary storage retyping.

The free block must finish normally with a ready region before make produces its owning result. An escaping exception or other existing abrupt completion abandons the unfinished construction under ordinary cleanup; no constructor-specific return value or implicit final-expression result is added. Concrete syntax/proofs for all init modifier combinations and deeper graphs remain separately bounded.

**Acceptance / proof scope:** cover independent root expressions, declared/written-order differences, mixed direct/ref/ptr roots, contextual make/null and explicit owner mismatch, a root called capacity, missing/unknown roots, repeated valid writes, unreadable slots/targets, initialization failure at every prefix and exact owning-result cleanup. Prior permitted external effects remain observable; stale/escaping construction borrows reject. The optional binder and free-block/init-helper source direction are selected; anonymous schema spelling and complete native/initialization proofs are not qualified by these examples. No regional callable/owned-user-field, implicit graph transfer, allocation rollback or D-16 validity change follows.

## Make by ctor and make by init

| Ordinary ADT construction | Source form | Who initializes the destination |
| --- | --- | --- |
| **make by ctor** | `make T(args) in r` | Call the selected constructor method with the written arguments. Empty parentheses request a zero-argument ctor. |
| **make by init** | `make T in r { ... }` | The written initializer establishes the fields directly. For a sum, the selected alternative determines whether its payload is positional or labeled. |

Here `T` names a product or a selected sum alternative. The optional placement `in r` supplies the destination owner in either form. The booter’s deque (planned `e-wrks/cod-seed`) illustrates both forms. Callers use make by ctor for the deque. Its push methods use make by init for private links. Use the two terms for the construction expression. `init a(args)` calls a ctor on an existing reserved target.

For example, suppose a sheet library publishes length-only constructors for both `ReadingColumn[val Reading]` and `ReadingColumn[ptr Reading]`, each taking the same `UInt64`. At `make ReadingColumn(n) in sheet` both concrete members fit the same n. Even a destination declared for nullable readings cannot break the tie. Write `make ReadingColumn[ptr Reading](n) in sheet` to select the member explicitly. With a value-mode default, `make ReadingColumn[Reading](n) in sheet` selects the value member, including when it has no applicable length constructor. [Member type inference in make by ctor](../spec/Storage.md#member-type-inference-in-make-by-ctor)

For ordinary fixed-layout `make T(args)`, select the destination owner and reserve the target first. If reservation succeeds, prepare each argument once in written order, then enter the selected ctor. A failed reservation skips every argument. An argument failure skips the remaining arguments and the ctor body. The expression delivers a reference only after successful construction and cleanup. This order applies to lexical and regional placement. Intrinsic exception construction has its own [argument and capacity order](ExceptionControl.md#capacity-at-a-fresh-construction-site).

For example, in `make Accepted(arg()) in r`, let `arg()` allocate a second object in `r`, publish it through an existing root, then throw. After the caller catches the exception, the root must still select that second object. The first reservation can remain occupied until `r` is released. Even when there is no intervening allocation, the caller has no guarantee of recovering the reserved capacity for a retry. If a retry needs more than the remaining capacity it can fail before `arg()` runs again. The same rule preserves published objects in a still-live lexical owner. [Initialization effects](#initialization-order-and-allowed-allocation-effects)

## Typed reservation and completed construction

<a id="independent-owner-allocations"></a>
**Independent owner allocations.** For every allocation-capable owner, a successful independent allocation supplies storage disjoint from every other still-live independent allocation. Its extent and alignment satisfy the requested type and shape in the actual owner’s layout. This guarantee applies both to direct reservation and to [managed acquisition](#managed-backing-construction), including requests served by different reusers in the same owner. Once an extent is available for exclusive reuse, it can serve a different type or shape whose layout fits. An inline field, slice or fitted place selects bytes of an existing allocation and can overlap another view of those bytes. [Bounded fit and reuse](RegionalOwnership.md#fitting-and-reusing-storage)

H-562 fixes the distinction through the existing initializer-block syntax. In this table T names an eligible construction operand. A product name identifies its sole constructor. For a nominal sum the [D-07 sum construction rule](DomainLanguageDesign.md#sum-object-construction-and-reference-storage) requires an alternative such as Link. Its parent sum type still annotates ref/ptr bindings and fields.

| Form | Completion contract |
| --- | --- |
| Bare `make DCtor [in o]` for a fieldless sum alternative with zero initializer overloads | Shorthand for make by init with empty braces. Complete the selected alternative. Allocation still requires its ordinary owner capability and may fail. |
| Other bare ordinary `make T [in o]` | Reserve suitably typed storage with a selected owner and a non-null target identity on successful allocation. Required field initialization and constructor obligations must be satisfied before readable publication. |
| Make by init, `make T [in o] { ... }` | Reserve and initialize storage, then provide a completed result. An empty block still requests completion and must satisfy the type's initialization requirements. |

Test the [selected alternative and its visible initializer family](DomainLanguageDesign.md#positional-and-labeled-sum-payloads). An inapplicable overload still prevents the fieldless shorthand. A constructor on a sibling alternative has no effect on the shorthand. This distinction concerns the bare ordinary allocation form. Existing constructor-argument calls and intrinsic resource/exception construction retain their own completion contracts; absence of a trailing block does not reinterpret `make region` or an exception constructor as incomplete raw storage. Type layout and owner allocation capability must be established before reservation. Physical zero-filled bytes are not evidence of initialized fields or valid typed values.

A ptr may retain a reserved target's identity under the existing initialization-flow rules. Fresh allocation supplies non-nullness, not readable payload. Projection of a known field destination, reference-identity assignment and `is` observations require their own owner/layout/reference-slot facts but need not read the target payload. Ordinary readable-ref uses, payload copies, captures or calls cannot erase outstanding initialization restrictions.

```cod
data Node { value:u64, ref next:Node }
# r is an existing live writable owner; design acceptance, not compiler coverage.
ptr a:Node in r = make Node in r;
ptr b:Node in r = make Node in r;
a.value <- 1u64;
b.value <- 2u64;
a.next = b;
b.next = a;
ref ready:Node in r = a;  # Allowed once the complete component is proved ready.
```

The two reference-field assignments establish identities and dependency edges; they do not read the other node's payload. A finite required-reference cycle can become readable when every required field and edge in the tracked component is established. Merely closing a cycle proves no missing bits initialized. Before that point, initialization restrictions follow the targets through local flow and calls under D-28; ordinary readable publication rejects. This is the already selected staged proof model, not an implicit graph copier, runtime readiness tag or lazy evaluation mechanism.

Reservation is an allowed allocation side effect. Abandoning an unread incomplete target need not force a pointless write; its storage remains governed by its actual owner. Failure promises no allocation rewind in a live region, and lexical/whole-region cleanup retains its existing obligations. The distinction does not enlarge a type's storage eligibility: callable-view values remain excluded from regional storage, and D-16 fraction reads require a valid initialized payload, not merely allocated component bytes.

Acceptance covers bare reservation versus empty/nonempty initializer blocks, non-null identity before payload readiness, rejected early reads/ref publication, sequential and branched field initialization, the finite two-node component, and failure/abandonment without rollback. The same source distinction applies to eligible lexical and regional storage. Common proved cases may be implemented first; incomplete aggregate support or unknown lifetime/readiness facts must reject explicitly. Exact field/proof algorithms, qualifier combinations and broader publication precision remain separate.

### In-place construction in a ref group

A bare `ref a:Node` declares a binding slot. Executing `a = make Link in graph` reserves one target in the selected live owner, fixes its alternative and binds its non-null identity. At that point the ref is **not init**. Before reservation the slot cannot supply even an identity. The group does its allocations and calls in written order.

```cod
data Node = Link { key:u64, ref next:Node } | End {};

func Link(k:u64, not init ref peer:Node in O) where {owner O} {
    assert k != 0u64;
    key <- k;
    next = peer
}

# graph is a live writable region, inferred as the target owner of a and b.
ref a:Node, b:Node, {
    a = make Link in graph;
    b = make Link in graph;
    init a(1u64, b);
    init b(2u64, a)
}
```

`init a(args)` selects the reserved target once and invokes the applicable constructor overload for its known alternative in that storage. The [ordinary constructor rules](DomainLanguageDesign.md#named-sum-constructors) supply its field destinations, overload selection, argument order and cleanup. The call performs no second allocation for the target. A constructor must initialize its own fields on normal completion. Once that constructor has succeeded, a second `init` of the same target rejects, even while a reachable peer is still unfinished. This is first construction in typed storage. It grants no raw-address access or replacement of a live object.

As an argument, a reserved, unready ref may go only to a formal explicitly declared `not init ref`. The formal borrows an established non-null identity. It can compare identities or install an edge in an object under construction when actual owner and access permit. It cannot read or write the peer's payload, including through a freshly stored edge or by forwarding to an ordinary readable parameter. An already-ready matching target can also supply this formal. Its body is checked under the same restricted access. The destination of `init a(...)` is the object being constructed. The peer argument carries no duty or permission to initialize that peer.

After the first call, `a.next` selects the reserved identity of `b`. Ordinary consumption of `a` still needs the reachable required fields to be ready. After the second call and its cleanup succeed, both nodes are readable and `a.next is b` and `b.next is a` hold. Readiness follows the actual targets and initialized fields. A closing brace alone supplies no proof. In the compact spelling `a = make Link(1u64, b)` followed by `b = make Link(2u64, a)`, the first argument list would read an unbound `b` and rejects.

**Failure and acceptance.** If the second reservation fails, neither `init` runs and none of its argument expressions is evaluated. A marker written between the reservations remains observable. If the second constructor throws, effects already executed in the first remain, and the group supplies no completed pair. Required cleanup runs under the [ordinary group failure rules](#initialization-order-and-allowed-allocation-effects). An existing live region retains prior allocations. Verify the successful cycle, rejection of an ordinary ref call before readiness, direct and indirect peer dereference, a wrong actual owner, a second initialization and use of an unbound peer. Inject failure at each reservation and in the second constructor, observing execution order and cleanup.

### Managed backing construction

Inside a writable collection method, given `array WorkCells[UInt64]:UInt64` and a `UInt64` capacity, the collection can acquire its backing as follows.

```cod
ref next = make WorkCells(capacity, raw) in O by self.reuser
```

`in O` selects the actual owner. The optional `by` clause selects the current manager for that actual owner during construction. If the new object is itself a managed collection, its placement still establishes its own root binding. In `make WorkCells(capacity, raw) by self.reuser`, the manager’s checked actual owner can supply the omitted placement when it agrees with the ordinary placement context and allocation access is available. An explicit or contextually required owner must agree with the manager’s actual owner. Selecting a manager grants no additional target or allocation access. For a standalone managed construction `by pool` selects the written, [root-registered manager](RegionalOwnership.md#constructing-a-registered-reuse-manager). [Instance binding](RegionalOwnership.md#owner-root-binding-at-placement)

A `func` can reach a procedural manager through this operation, including its inherited form. The policy receives the effective bindings at the acquisition. Written constructor arguments, fill and initializer code retain the permissions of their own lexical sites. [Reuse operations in functions](SymbolicDynamicScope.md#reuse-operations-in-functions)

Evaluate the owner and manager once. Establish the binding before preparing any constructor arguments, including an array’s count and fill. A nested `make … in O` without `by` uses the current policy for that actual owner, including in synchronously called helpers and in the manager’s own bookkeeping code. A helper may name the same owner `R`. An explicit nested `by` temporarily selects its own manager. A different actual owner uses its own current binding, or ordinary owner allocation when it has none. The binding covers destination acquisition, initialization, result preparation and the associated cleanup. On normal delivery or abrupt exit, restore the previous binding before the surrounding computation resumes.

With no written `by`, ordinary `make` follows the current policy for the destination’s actual owner. With no active selection, an ordinary lexical or built-in regional allocation reserves directly from that owner. Writing `make WorkCells(capacity, raw) in O by noreuse` explicitly selects fresh allocation even inside `by pool`. The fresh reservation leaves the pool’s offer available. Here `in O` supplies the destination. If `in` is omitted, ordinary placement establishes the destination independently of `noreuse`. The same-owner calls that prepare the count, initialize the destination or run its associated cleanup inherit `noreuse`. Another explicit selection can shadow it in turn. Normal and abrupt completion restore the prior selection, so the next bare allocation in the outer scope can use the pool again. Other actual owners keep their own policies. The destination still needs ordinary placement and allocation authority, and a failed fresh reserve propagates the owner’s failure once.

Every `Reuse` manager must satisfy an acquisition request or propagate the actual owner’s allocation failure. Its private search can miss. On a fit, initialize in the selected span. On a miss, reserve fresh storage directly from the actual owner, bypassing manager dispatch for that reserve. Subsequent bare allocations during the construction still inherit the selected manager. Propagate the owner’s failure, including out-of-memory, unchanged. A failure preparing an argument or initializing a selected destination runs ordinary cleanup and preserves earlier effects. It never starts another acquisition attempt.

Selection preserves the ordinary construction boundary. For a fixed-layout ctor, secure the destination before preparing the written ctor arguments. For an array, evaluate the count once and use that value for fit and construction. Evaluate the fill once where ordinary array construction requires it. `0` initializes the slots on either path. `raw` establishes the header and leaves the elements raw. Prior effects survive a later failure. For `make Accepted(arg()) in O by pool`, a failed acquisition skips `arg()`. If `arg()` throws after a hit, its effects occur once and no replacement is published. [Fit and owner checks](RegionalOwnership.md#fitting-and-reusing-storage)

### Manual heap placement in crt

CoD exposes two distinct intrinsic owners in the process’s native address space. Native heap placement selects `crt` and obtains malloc-family storage. CoD uses `in handle` for loans of storage supplied by C under the provider’s own allocation and release protocol.

| Owner | Authority available to ordinary CoD code |
| --- | --- |
| `in handle` | Forward an opaque C handle or access a native-backed target under its declared loan. The owner is read-only and has no `reuser` root. A writable loan can still update its already-lent target when the provider permits it. The lending resource and activation determine the lifetime. |
| `in crt` | Select manual C runtime heap storage with `make T in crt`, including through an ordinary allocation-capable owner role bound to `crt`. This process-lifetime owner has one fixed, runtime-registered manager, `crt.reuser`. |

The checker rejects `make T in handle`, selection of `handle.reuser`, and supplying a loan under this owner to `crt.reuser.spare`. This also holds through owner-role forwarding. A C provider may allocate or dispose of its own resources under its declared native protocol. An opaque handle is passed unchanged.

Placement in `crt` and placement explicitly selecting `by crt.reuser` have the same allocation behavior. Each request obtains a fresh `malloc`-family allocation meeting the target’s size and alignment. An unsatisfied allocation propagates the existing `OutOfMemoryError`. Construction follows the usual argument, initialization and publication rules. Omitted placement keeps the existing contextual-owner and lexical defaults.

**Caveat for users.** The author is responsible for release and every subsequent use of a CRT allocation. The owner never sweeps the heap at scope exit or on unwind. An outstanding allocation leaks if the program loses its last means of releasing it. For example, if a later construction throws, an earlier, separately allocated buffer still needs its own cleanup. `crt.reuser.spare` hands each whole, live allocation reached by the ordinary reuse traversal to its matching `free` immediately. A whole CRT allocation may be borrowed and its fields or slices used while it is live. Passing an interior field or fitted subrange of a CRT block to `spare`, freeing a block twice or fabricating disposal authority is undefined behavior. Access after release is also undefined behavior. These are author obligations, with no mandatory per-allocation tracking. Normal CoD access, owner and borrow checks still apply.

For a `Page` with a separately allocated `PageBytes` and the [written bytes policy](RegionalOwnership.md#intrinsic-field-selection-for-reuse), let `shared_dictionary` refer to a live dictionary also placed in `crt`. Its owner is compatible with the page’s field and the bytes policy leaves it for its other users.

```cod
ref payload = make PageBytes(64:UInt64, 0:UInt8) in crt
ref page = make Page in crt {
    bytes = payload
    dictionary = shared_dictionary
    dictionary_is_private <- false
    checksum <- 0:UInt64
}
# After the last use of the page and its bytes:
crt.reuser.spare(page)
```

The policy visits the byte allocation first, then the whole page on normal completion. Its inline checksum belongs to the page allocation. A completed child release survives a later policy failure. Register explicit cleanup with ordinary CoD mechanisms when the program needs it.

Both owners use the [absolute-pointer native addressing convention](NativeInterop.md#native-c-as-a-virtual-owner). A pointer lent by a provider still carries the particular resource, bounds, access and duration of its loan. A shared pointer representation grants no conversion from a native loan to a disposable CRT allocation. A CRT reference lent through a synchronous C call retains its original CRT owner and loan when forwarded back. Choosing `crt` grants no implicit heap promotion, persistence or permission to transport a raw address to another process.

### Initialization in reused storage

A successful [bounded fit](RegionalOwnership.md#fitting-and-reusing-storage) selects the writable destination for `init candi(args)`. It uses ordinary construction and the captured array shape, with no second destination allocation. The count value in `init candi(n, fill)` must equal the count used in the fit. A different expression producing the same value is valid. Supplying another count, even a smaller one that would fit physically, is author-responsibility undefined behavior. No runtime comparison, null result or typed exception is required for a mismatch. A valid initialization occupies exactly the fitted span. Selection of the ctor or initializer, actual owner, access, argument evaluation, and cleanup follow the corresponding `make`. A normal filled result has its header and all required elements initialized. A failed fit leaves the old occupant intact.

For a writable fitted scalar, `init fitted(value)` takes one operand under the ordinary scalar initializer rules, as in `make UInt64 { value }` for a fitted `UInt64`. Prepare the value once. On normal completion resolve the originally selected place after any movement, store once, and return the ready reference under its original owner and access. An abrupt operand prevents the initializer’s store and result. Effects already performed by the operand stand.

With explicit `raw` as the fill, both `make SheetCounts(n, raw) in R` and `init candi(n, raw)` establish the array header, count and checked index domain. Selecting an element gives a raw place whose payload requires initialization before an ordinary read. No default value or required reference target is synthesized. If a provider uses a ready zero fill on its allocation path and raw elements on its reuse path, its common promise is raw elements. A tally that requires zeros uses `0` on both paths.

For the StringTable directory, select the checked next index in the reserved array, initialize that raw slot from the prepared entry, then advance the published count. On failure the old count still governs every reader. A lookup within that prefix can assert the selected slot's readiness under the [ordinary author-responsibility rule](#raw-places-and-explicit-readiness-assertions). This uses indexed places and ordinary initialization. It requires no per-element readiness bitmap or additional indexed-fill syntax.

A throw during construction propagates from `init`, including after the first destructive write. Perform ordinary cleanup, withhold the unfinished replacement, and preserve effects already performed. A manager that published the trailing byte before calling the initializer still has exactly that residual. It cannot reoffer the original 33 bytes as a whole. Access to the displaced object through its old typed view is undefined from destructive reuse. A failed fit and a failed initializer therefore have distinct observable outcomes. [Init destinations and declared place aliasing](#init-destinations-and-declared-place-aliasing)


## Unified lexical and regional initialization — proposal

The proposed common model is: select an owner with construction access, establish storage, initialize it, and establish the completed group bindings. Allocation is an allowed initialization side effect under H-428. P-348/P-350's candidate value is explicit allocation and lifetime policy in readable source, while charter §§3.3/4.3/6.3/7.2 requires preserved sharing, effects, access and failure behavior. H-PARENTHESIZED-VALUES-20261118 selects parenthesized scalar-value projection; H-READONLY-REF-BINDING-20261117 preserves ordinary readonly-reference access checking. Complete typed group transport and native region-resize extensions need the scoped review below. D-28 owns the distinct storage/representation refactoring. H-428 preserves D-17's separation of initialization effects from whole-region cleanup. Source examples illustrate design, not current compiler acceptance.

### RHS categories, grouping and value normalization

Initialization distinguishes an independent bits result from a retained target view. Receiver mutability or owner mismatch cannot silently change the RHS category. The common construction model retains these boundaries:

| RHS category | Ref/ptr initialization with `=` |
| --- | --- |
| Independent val bits, including a scalar value-result call | Allocate a fresh destination in the selected owner and initialize its payload. |
| Readonly target view of initialized bits | Retain the target with readonly access and its actual owner. A writable receiving reference rejects; no implicit fresh-target fallback. Explicit bits transfer may read the source into independent storage. |
| Mutable target view | Bind to the target, preserving actual owner/type and checking destination access compatibility. |
| Non-bits object view | Preserve the actual target, owner and access; readonly access supplies no graph-transfer permission. |
| Nullable/absent pointer view | Preserve pointer absence/provenance under D-14. Neither null nor an ordinary pointer view silently becomes a bits payload read. |

Here readonly describes target access (`ref r:const T`), not declaration-leading const (`const ref r:T`), which only restricts rebinding the reference slot. A const binding may still expose a writable target. Copy eligibility does not depend on a machine representation being one word: ordinary references, intrinsic ownership carriers and callable environments retain their separate categories.

H-PARENTHESIZED-VALUES-20261118 selects the [parenthesized value-expression rule](SymbolicDynamicScope.md#parenthesized-value-expressions-and-operator-idioms): `(x)` projects readable scalar bits to an independent val result. Nested grouping is idempotent with respect to this category; it performs no ownership transfer, invalidation or C++ move. A bare addressable storage expression still supplies its place/view, including when the storage was declared val; the declaration’s storage kind and the expression’s result category are distinct. A scalar view returned by an operator follows the same projection rule when explicitly parenthesized.

See [regional scalar field initialization](#initializing-a-regional-scalar-ref-field) for the identity difference between binding a bare field and initializing from its parenthesized bits.

A `val T in O` remains invalid. Fresh target placement comes from the receiver/containing object or the full-scope default, with usable allocation access; the copied value carries no owner. No owner-mismatch heuristic selects copying. Independent targets remain distinct even when their bits compare equal. Direct/val fields use `<-` to initialize inline payloads, without a separate target. Ref declaration `<-` stays rejected; later `=` rebinding and `<-` payload writes retain their separate contracts. D-14's ptr transfer-declaration shorthand is not silently extended or removed.

Expression parentheses can change admissible parameter behavior and overload selection: `consume(x)` and `consume((x))` do not necessarily supply the same category. `(x) <- value` cannot write x’s scalar storage, and `(x) is x` cannot obtain a target identity for the independent bits. Call argument delimiters do not themselves project values. The operator’s own result stays unchanged: `ref live:const u64 = n <- V();` retains its readonly view, while `ref snapshot:u64 = (n <- V());` materializes explicitly projected bits. Preserve once-only evaluation and completed RHS/callee effects before the projection.

For non-bits operands, the selected principle is still a value-category result, not transparent forwarding of an original source place. This does not invent an owner-free val ADT, generic object transfer or new mutable storage. An admitted computed borrowed result keeps its actual owner/target, nullability and access; readonly access is not removed, and parentheses themselves do not consume an owned region. Callable values retain D-18’s dedicated rules. Exact owning-carrier and non-bits result/place combinations remain typed-operation work; an unknown result carrier must not fall back to transparent original-place forwarding. No physical carrier or lifetime extension is selected here.

### Readonly reference reception and explicit bits transfer

A readonly returned reference remains a reference to existing storage. `=` cannot turn its target writable, and the compiler must not make an incompatible declaration succeed by inventing fresh storage. Readonly access also does not freeze the target: another writable reference may update it.

```text
proc watch(x:const u64 in O) -> ref const u64 in O
    where {const owner O} { return x; }

ref n:u64 = 7u64;
ref live:const u64 = watch(n);    # Retain n's target through a readonly view.
ref bad:u64 = watch(n);          # Reject: readonly target cannot become writable.
val snapshot:u64 <- watch(n);    # Explicitly transfer readable bits.
ref independent:u64 = snapshot; # Bind to snapshot's independent writable storage.
n <- 9u64;
# In the accepted program with bad omitted: live observes 9; snapshot observes 7.
# live is n; independent is snapshot; independent is not n.
```

The rejection is confirmed by H-READONLY-REF-BINDING-20261117; the accepted bindings and bits transfer follow D-23’s existing matrix. An inferred receiving reference preserves the returned view’s access and unique owner; omitting a type annotation cannot obtain writable access. Explicit receiver owners must agree with the retained target. No owner-mismatch or receiver-mutability heuristic selects materialization. Declaration-leading `const ref` constrains the reference slot and cannot remove target constness. Ref-field initialization and new-reference receiving items obey the same access check; existing-reference assignment retains its ordinary checks. A declared place alias has no permission to upgrade the underlying place or target.

Reading initialized readonly bits into an independent value does not change the source’s access. `<-` already makes this operation explicit; a value-result callable also supplies independent bits. H-PARENTHESIZED-VALUES-20261118’s `(watch(n))` is an explicit independent scalar-bits expression and can initialize fresh writable storage; this does not remove constness from the original target. Full typed carrier/implementation qualification remains separate. None of these operations extends the source lifetime or permits whole non-bits object transfer. D-16 numerical compatibility and validity, callable result modes and later assignment operators remain unchanged.

### Conditional results

Infer one result type and one result category for an `if` expression from all its result-producing arms, including `else if` arms. This happens before reception. Every arm that produces a result must support that same contract through admitted operations. Reject an expression with no unique admissible join. A path that leaves by an enclosing return or a throw supplies no value to the join and keeps its usual control flow. Check branch code statically. At runtime evaluate each condition reached once, in order, and evaluate only the selected arm, once.

```cod
proc example(use_n:bool) -> u64 {
    ref n:u64 = 1u64;
    ref chosen:u64 = if (use_n) { n } else { 7u64 };
    chosen <- 9u64;
    return n;
}
```

Both `example(true)` and `example(false)` return `1u64`. A readable scalar target and independent bits of the same type join as `val u64`. The `n` arm reads its payload when it produces that value. The declaration materializes the resulting bits in fresh lexical storage on either path. Consequently `chosen is n` is false on both. If the two arms instead yield `n` and another compatible writable target `m` with the same proven owner, the result retains the selected reference and writing through `chosen` updates that target. Reordering the arms preserves the inferred contract.

A value result carries no owner. A selected readable target can therefore contribute bits from another live owner. Require initialization and ordinary read access at the point of projection. A borrowed call result becomes available after that call's cleanup, so its projection observes completed callee writes. Cleanup enclosing an already evaluated bits result cannot change its snapshot. Reference results retain the common access and require a single statically provable owner. The receiver cannot promote readonly target access or invent an external owner for fresh storage. Later rebinding and borrowed arguments still require an existing target.

The join uses existing type, unit, validity and conversion rules, including D-16 where applicable. It supplies no new implicit dereference of a nullable pointer, whole-object bits transfer, ownership conversion or graph transfer. Other result kinds need an admitted way to produce their common contract.

### Scalar expression checking and lowering

For supported scalar bits and readable scalar targets, the following checks apply to expression parentheses and conditionals. Determine the common result type and category before applying a receiver. Preserve the distinction between expression parentheses and syntax delimiters. On a selected value arm, obtain the independent bits once where that arm produces its value. On a selected reference arm, retain the target, its access and its proven owner through reception. An implementation can use registers, branches or a result destination as long as these observations agree.

```cod
proc observe(left:bool) -> u64 {
    ref a:u64 = 1u64;
    ref b:u64 = 2u64;
    ref chosen:u64 = if (left) { a } else { (b) };
    chosen <- 9u64;
    return a * 10u64 + b;
}
```

| Arms (true / false) | Result used by the receiver | `observe(true)` | `observe(false)` |
| --- | --- | ---: | ---: |
| `a` / `(b)` as written | Independent bits on either path. The declaration supplies fresh storage. | 12 | 12 |
| `a` / `b` | Both writable references have the same lexical owner. The declaration binds the selected target. | 92 | 19 |

Exercise both arm orders. A value receiver transfers bits under its ordinary rules. An existing reference rebind or an argument requiring an existing target must reject a projected value. A bare readonly target retains its access. A retained reference still requires one provable owner. The condition and selected arm execute once. A nonexecuting type query must use the same static result and leave program state untouched. A returning or throwing arm supplies no value to the join. For a call yielding a scalar reference, projection reads after the call’s cleanup and before later enclosing cleanup can change those bits.

Check the examples and these acceptance cases in the checker and in both native lowering modes. Acceptance includes the mixed reference/literal example above and the reference/reference control. Existing numeric types, units and validity rules apply. Non-scalar carriers, implicit ownership or graph transfer and new numeric conversions are outside this scope. [Expression parentheses](SymbolicDynamicScope.md#parenthesized-value-expressions-and-operator-idioms) · [Scalar receiving rules](ScalarCallResults.md#call-site-matrix-new-declarations)

### Initialization order and allowed allocation effects

H-427's joint initialization establishes the group bindings on success; H-428 explicitly permits allocation as an initialization side effect. There is no CoD allocation checkpoint, automatic cursor rewind or implied transaction over initializer effects. Initializers run in source order and evaluate once. For a fresh target, H-416's conceptual order remains reserve, evaluate/convert, initialize; failure to reserve may prevent RHS effects. Earlier bindings are available to later initializers and the final group block. Lookup in an individual initializer still uses the preceding lexical environment. Owner liveness and allocation access must survive every pending write.

Joint initialization is not recursive data binding. Ordinary proc/func groups do not expose later targets or incomplete objects as readable refs. H-317 supplies the nullable-edge route. Explicit [typed reservations](#typed-reservation-and-completed-construction) and [in-place construction](#in-place-construction-in-a-ref-group) also support finite required-reference cycles. H-447 confirms [bounded common-case acceptance followed by demand-driven proof precision](RegionalAndLexicalStorageRefactor.md), including finite cycles when aggregate and completion prerequisites are ready; this does not change ordinary group lookup. Future pure knot-tying is a separate [D-19 research goal](ConstFunctionsAndTailCalls.md#knot-tying-as-a-pure-design-goal), not a change to the ordering or effects rules here.

If a group fails, its incomplete bindings are not made available as successfully initialized results. Allocations already made in an existing live region remain governed by that region, and earlier valid writes/effects remain. An initializer can publish a fully initialized target into pre-existing same-owner state; a subsequent failure does not reclaim that target behind the surviving reference. Merely allocated or partly initialized targets still cannot be exposed as readable valid objects.

```text
data Holder { ptr saved:u64 }
proc publish(x:u64 in r, holder:Holder in r) -> u64 where {owner r} {
    holder.saved = x;
    return 0u64;
}
# holder predates this group; fail() throws; r remains live in the caller.
ref a:u64 in r = 7u64,
    b:u64 in r = publish(a, holder),
    c:u64 in r = fail();
# After catching the failure, holder.saved still targets valid initialized 7u64.
# Allocation and publication were effects; no group rewind invalidates them.
```

D-17's cleanup remains category-specific. A newly acquired whole region that fails before successful acquisition publication releases its resources exactly once. Existing-region construction does not gain that whole-region cleanup responsibility. Scope exit, deferred work and completion replacement retain their existing rules; grouping does not invent an additional defer scope. Neither earlier existing-state writes nor I/O are implicitly undone.

Applications and third-party libraries may provide allocation-undo frameworks with explicit ownership, lifetime and publication contracts, for example constructing in an independently owned temporary region. The language's ordinary validity rules still apply; the possibility of such a framework supplies no general permission to rewind storage behind live references, graph-copy between regions or detach a scope owner. No new standard rollback API or allocator mechanism is selected here.

## Regional and lexical storage boundaries

[Regional and lexical storage refactoring](RegionalAndLexicalStorageRefactor.md) owns the current direction: a regional stored graph uses relative/local references, while H-435/H-436 supports dynamic lexical capacity with separate storage locators and reference contents. A graph field holds a same-backing unsigned offset at the selected width. Only a lexical owner can place payload storage proved unable to enter a graph in registers or on the stack. A nongraph temporary borrow retains the actual target owner and layout. A lexical scope is a lifetime owner, not an implicit region. A view's binding lifetime and the referenced payload's owner remain distinct; libraries/frameworks may exploit that separation to decouple memory management from business processing.

Construction can share an owner/access/initialization model across those domains without sharing their allocator or reference encoding. Current full-scope and ordinary-grouping boundaries retain D-17. Lexical bits construction remains available; H-478 selects reference-bearing lexical placement under D-28's one-ADT contract, whose physical layout and complete native coverage remain outstanding. No scope-region resource, lexical region-capacity hint, automatic capture permission or new outer-selector syntax is implied.

### Lexical ADT construction integration

The [integrated lexical ADT review in D-28](RegionalAndLexicalStorageRefactor.md#lexical-adts-as-part-of-the-complete-model) records H-478's selected one nominal ADT with placement-specific layout/access evidence. Same-owner fields make a bounded lexical graph model possible without first admitting cross-owner view records. Pointer fields remain non-bits even when represented by integer offsets. Required ref initialization, nullable cycles, array/inline layout and partial publication need composed proof/representation coverage; bits-only lexical support remains an implementation fallback.

[Owner-qualified construction in D-28](RegionalAndLexicalStorageRefactor.md#owner-qualified-construction)
defines allocation access for caller-owned and current-scope storage. A
signature can request `owner O` through a writable-target input or a result
whose target or action receiver belongs to O. `const owner O` permits
ordinary target access, including writes to writable targets, and forbids
allocation through that role. Construction in O uses the actual owner's
allocation path carried through the existing owner information at the call.
Caller-owned graph nodes require placement in that actual owner.

Traversal remains in selected library `(<-)` methods, using H-439/[D-28 identity contract](RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator) for owner-plus-locator identity and graph memoization support. Libraries retain sharing/cycle policy and failure expectations; ADTs need no mandatory application ID field merely to distinguish reference targets. H-437 metadata sharing preserves each H-438 qualified access path; it neither merges permissions nor supplies a default graph-copy algorithm. H-478 settles nominal identity and lexical placement; physical allocator transport and concrete layouts remain separately reviewed. H-428 effects, D-16 validity, register/stack optimization and existing capture/TLS boundaries remain unchanged.

### Explicit consuming region resize

Ordinary allocation may grow private backing under the existing owner. Explicit resize transfers ownership at entry and delivers a replacement on success. The two operations have different consequences for outstanding borrows and failure cleanup. See [live growth of private regions](RegionalAndLexicalStorageRefactor.md#live-growth-of-private-regions).

H-432 proposes a unified intrinsic with an explicit capacity argument. The current candidate shape is:

```text
func resize(r:own region:R, new_cap:u64) -> own region:R where {R}
```

[The resize contract in D-28](RegionalAndLexicalStorageRefactor.md#explicit-resize-consumes-and-replaces-the-region) owns the replacement/lifetime boundary. The input's cleanup responsibility transfers at callee entry after argument evaluation/conversion. Success returns ownership of the resized replacement; old direct/external views do not follow it. H-431 explicitly retains ordinary cleanup if failure occurs after entry: release what the callee still owns, with no input ownership restored to the caller. Failure before entry has not transferred the input merely because a call expression began evaluating.

The result preserves root type and graph contents/sharing/cycles without exposing two independently owned copies or adding CoD object move/copy semantics. D-28 recommends new_cap as an exact payload byte budget under D-17 E5, lossless shrink only down to the retained allocated extent, unchanged offsets and a uniform consuming boundary even for equal capacity. Too-small requests throw instead of truncating or compacting; post-entry rejection retains H-431 cleanup, not input preservation. Exact source grammar, capacity/error integration and backend/mapping/file protocols remain under review. Physical relocation and allocator strategy must satisfy the replacement contract; no observable stable-address or automatic-borrow-refresh promise follows.

An open DBMR holds its own readonly mapping through release. Changing the capacity of a published image requires constructing a new version. Tail trimming for publication belongs to the consuming operation below. [Publishing a newly created DBMR](#publishing-a-newly-created-dbmr)

### TLS and numeric boundaries

H-426 retains inline TLS payloads for bits ADTs and the separately defined callable-view category. Explicit symbolic references require an owner contract and valid access/lifetime evidence. D-10/H-561 permits an owner parameter instantiated from a proved lexical or ordinary regional target; the region-selector form keeps its separate constraint. TLS holds a selected reference rather than an inline non-bits object. The lexical owner-base representation supplies no lifetime extension. Intrinsic region-resource bindings retain their ownership/restoration role; no generic ADT can carry an intrinsic owning resource.

D-16 fractions remain fixed valid bits with nonzero denominators. Storage representation, grouping/copying and initialization effects introduce no all-zero default, hidden canonicalization, numeric widening, component-validity relaxation or fraction implementation. General bits-ADT copying and callable transport still need their own representation/ABI integration.


## DBMR modes

The owning declaration supplies the expected structural root schema when opening a published catalog.

```cod
own region book:const Catalog <- make const region(path, width -> ptr_bits)
```

The positional path selects an existing image. Evaluate the path and explicit width once, in that order, before opening it. The expected schema must be determined by the program before reading the file. Check the image against that schema and width under the [image validation contract](#building-and-maintaining-dbmr-versions). The image supplies the initialized roots, so this form takes no root initializer block. A successful open delivers one owner of the readonly mapping. A failed open releases any partial acquisition.

The positional path form requires `make const region` and an explicit `ptr_bits`. A fresh construction may also return a readonly region. It initializes its own roots in braces. Giving a builder the same path as `publish_hint` selects the directory for its private backing and leaves the published catalog untouched.

The caller selects the expected `ptr_bits` **before opening** a published image. For example, a catalog deployment can establish the width from a manifest, a filename or its containing directory. One process can hold both formats open. Supplying the wrong width violates the caller’s precondition and is undefined behavior. Implementations document the checks they perform and the exceptions they may raise. Width-specific magic in a fixed-position prefix can detect a mismatch immediately on the opened file, before any width-dependent root or field access. Passing the documented checks gives no general guarantee that every caller precondition holds. The image’s width stays fixed when a private builder grows, trims and publishes. [Image completion and validation](#building-and-maintaining-dbmr-versions)

**Design status: confirmed.** covers these modes, same-filesystem publication, and image completion after writer-process exit.

An image published through CoD’s intrinsic [DBMR facilities](GraphGrainedMemoryManagement.md#dbmr-as-a-storage-technique) is immutable through CoD. Any number of processes may open it readonly. A process changing a graph works in a private region and publishes a complete new image. Exclusivity belongs to that private region and requires no claim on the destination name. These operations require no file locks, sidecar markers, holder registration or acquisition retries. The C provider implements three modes.

| Operation | While the region is live | Filesystem effect |
| --- | --- | --- |
| Shared readonly open | Validate and map the existing image readonly. Each acquisition holds its own mapping and owner. | CoD opens and releases it without writing any file, including reader metadata. Missing, incomplete or incompatible images fail to open. |
| Publish a RAM region | Build an ordinary owned RAM region. The consuming intrinsic is `publish(region, filename)`. | Produce the persistent image privately on the destination filesystem at publication time, then register the complete image under a fresh name. |
| Exclusive anonymous construction | At `make region` the directory of the path fixes the actual publication filesystem. The filename is a hint. Only the builder can acquire its working image through CoD. Supplying the hint leaves the final name unreserved. | Private dirty pages may reach backing storage during the build. Only an explicit consuming `publish` trims, completes the flush and installs a public name. Dropping the builder releases the private backing. |

The construction basename is a hint within the fixed publication filesystem. It never opens, truncates, reserves or creates the hinted public entry. Two builders can supply the same hint and work independently. Readonly opening and publication use ordinary owner and access checks. `publish` takes the entire private owner at call entry, after argument evaluation and conversion. If computing the filename throws before entry, the caller retains the owner unless argument evaluation itself transferred it. Every use of an earlier borrow must be covered by a still-live owner. On success or an ordinary publication failure the caller has spent the owner. Releasing an unpublished owner merely discards the build.

```cod
region Catalog { count:u64 }

own region a:Catalog <- make region { count <- 3u64; };
publish(a, "versions/v1.dbmr");

own region prior:const Catalog <- make const region("versions/v1.dbmr", 32 -> ptr_bits);

# Build on the same filesystem while the old catalog is open.
own region b:Catalog <- make region(
    50_000_000u64 -> capacity_hint, "versions/v1.dbmr" -> publish_hint
) { count <- prior.count + 1u64; };
publish(b, "versions/v2.dbmr");
```

### Publishing a newly created DBMR

RAM publication and anonymous publication have the same reader-visible result. Establish root readiness and persistent layout, discard the unused capacity tail, set the image’s capacity to the retained allocated extent, and finish the payload checksum and required data flush before installing the final name. Preserve required headers and alignment, every retained offset, shared target and cycle. Gaps and unreachable allocations inside that extent stay in place. This trim requires no traversal to discover live objects or compact their offsets. Checksum verification still covers the logical payload. Publishing an eligible regional representation is a persistence operation with a consumed owner.

Before exposing a public name, the provider finishes all writes to the image and ensures no CoD access path can still mutate its backing. The publication point is one atomic install under an absent name. If the entry exists, leave it intact. If two publishers race, at most one succeeds. A reader opening the name sees either its prior state or a complete image. A provider that lacks an atomic install-if-absent operation or an equivalent guarantee must report that limitation before exposing an image. Once installation succeeds, cleanup may remove only the remaining private staging resources. It must preserve the published entry even if removing a staging name fails. The existing DL-09 planning direction for explicitly replacing a version is separate from the fresh-name intrinsic. [Snapshot and compaction planning](DomainLanguageDesign.md#dl-09)

### Building and maintaining DBMR versions

For the catalog workload, keep version A open while a private builder outgrows its estimate for version B on the selected filesystem. Publish B under a fresh name and reopen it. Check that the image ends at the retained extent, its checksum validates and A’s reader still sees its original graph. Force a private-file flush failure and a collision at installation. In each case the destination keeps its prior state and the consumed builder releases once. Selecting which published version an application calls current is a separate operation.

The final payload checksum marks completion and covers a validated extent. Exclude the checksum record from its own input. Distinguish an absent record from a valid checksum of an empty payload. For a correctly selected width, validate format, bounds, layout, root type and required references before granting graph access. The width precondition and the implementation’s published mismatch checks apply at open. Validate and map the same opened file object, including when a directory entry changes between lookup and mapping. A verified immutable image can be shared while its identity and bytes remain established. A path string alone does not establish the image’s identity.

| Observation | Required result |
| --- | --- |
| The process dies before final-name installation, even after it flushed private pages | This attempt leaves no image at the destination. Any surviving native staging file stays outside ordinary CoD DBMR acquisition and may be reclaimed by the provider. |
| The process dies during installation | The installation point determines whether this attempt placed a complete image at the name. Another publisher’s entry remains intact. |
| Installation succeeded, then the process dies before returning or private staging cleanup fails | The complete published image remains openable. A retry at the occupied name preserves it. |
| Sizing, validation, writing or the required private-file flush fails before installation | Report failure, release the consumed builder once and preserve the destination. |
| The source is a published image and an application needs edits | Read the source readonly, construct the new version privately and publish it separately. |
| Anonymous builder and final directory are on different filesystems | Fail without creating a destination or copying the build. Discard only the consumed private region. |
| The machine loses power | Process-exit visibility alone does not specify directory durability. The power-loss contract remains open. |

### Anonymous backing and capacity

Capacity hints at the private builder’s initial reservation and, where supported, at memory commitment. As the graph grows, apply the [shared page migration strategy](RegionalAndLexicalStorageRefactor.md#live-growth-of-private-regions) to the private file mapping on the publication filesystem selected at construction. A separate explicit budget can bound it. A provider can obtain file-backed pages on demand and let the host write back dirty pages and reclaim clean ones. On a disk filesystem this works even with system swap disabled. A large declared capacity need not occupy the same amount of RAM or allocate all storage blocks eagerly. Touched pages, the current working set, address-space limits, filesystem limits and quotas still matter. A successful virtual reservation does not promise that all future filesystem writes will fit. Providers may reserve disk blocks early or acquire them on demand. A space refusal follows the [filesystem space exhaustion contract](#filesystem-space-exhaustion). [Linux virtual memory and page cache](https://docs.kernel.org/admin-guide/mm/concepts.html)

Anonymity is observable through CoD. Until installation, even a fully checksummed and flushed staging image cannot be acquired as a published DBMR. A provider may use an unnamed inode, a private randomly named file or a provider-controlled location in a recycle area on that same filesystem. A random basename or a recycle directory by itself supplies no access rule. A named strategy must keep staging outside the namespace accepted by ordinary CoD DBMR open, including after a process crash. On abandonment the provider releases its resources. It may reclaim residual native staging later without touching a published image. Raw non-CoD filesystem access is outside this cooperative contract.

On supporting Linux filesystems, `O_TMPFILE` without `O_EXCL` and a subsequent `linkat` can give the finished inode its first name. An ordinary file whose last link was removed generally cannot be published by linking it again this way. Another option for private named staging is a native no-replace rename on a filesystem that supports it. File flush and directory-entry durability are separate operations. [Linux open](https://man7.org/linux/man-pages/man2/open.2.html) · [Linux linkat](https://man7.org/linux/man-pages/man2/linkat.2.html) · [Linux rename](https://man7.org/linux/man-pages/man2/rename.2.html) · [Linux fsync](https://man7.org/linux/man-pages/man2/fsync.2.html)

**One filesystem from construction to publication.** Resolve the hint’s parent directory when creating the anonymous builder and create its actual backing on the filesystem that can install the final directory entry. A different basename or directory is compatible if the provider can perform that same-filesystem atomic install. At publication, resolve the actual destination directory and enforce the boundary at installation. Common path prefixes, the same volume label, or a device number alone do not prove that a native link or rename can cross a mount boundary. A change of mount or directory resolution cannot authorize a cross-filesystem transfer.

For example, suppose `/graphs` and `/archive` are different mounts. A builder created with `"/graphs/hint.dbmr"` may publish as `"/graphs/v2.dbmr"`. Calling `publish(b, "/archive/v2.dbmr")` fails, consumes the passed owner under ordinary call rules and creates no destination. To publish in `/archive`, construct the anonymous builder there to begin with. A RAM region has no prior backing filesystem: `publish(ram, "/archive/v2.dbmr")` creates its file staging there directly. This rule also applies to native temporary or recycle locations. No cross-filesystem copy fallback is permitted. The explicit two-argument form covers both sources. The constructor accepts the path as `publish_hint`. A possible one-argument publication form using the hint remains a separate syntax question. [Linux linkat](https://man7.org/linux/man-pages/man2/linkat.2.html)

#### Filesystem space exhaustion

Use the intrinsic unchecked `DiskSpaceExhaustedError` from `std:exceptions` when the selected filesystem reports insufficient space or an exhausted filesystem quota. Both causes have the same catchable identity. This applies while creating or growing private backing and while writing, flushing or installing a DBMR, including private staging for publication from RAM. Deliver it at the operation that receives the refusal. A successful growth or write may be followed by a space refusal on the required pre-install flush. Linux examples are `ENOSPC` and `EDQUOT`. A generic I/O fault alone supplies no evidence of space exhaustion. [Linux flush errors](https://man7.org/linux/man-pages/man2/fsync.2.html)

A failed nonconsuming growth preserves the original owner, used extent, contents and live borrows. A failed fresh construction cleans up its partial acquisition. Once `publish` has taken the owner, a space refusal before installation releases it once and preserves the destination. A previously published reader continues to see its own version. Exceeding a written byte ceiling raises `RegionCapacityExceededError`. A refusal of required RAM backing raises `OutOfMemoryError`. [Allocation failures](ExceptionControl.md#selected-direction)

In the catalog workload, refuse an in-budget extension on quota and read the old root from the catch. Separately allow the build to finish and report insufficient space on the required flush. Catch the same type, verify the new name remains absent and read the old catalog through its existing mapping. A destination-name collision and an unrelated write error retain their own failure paths. Disk preallocation and the native mechanism for delivering a filesystem refusal remain provider choices.

#### Private backing I/O failures

A filesystem I/O fault such as `EIO` while acquiring or growing a private DBMR builder’s backing raises the intrinsic unchecked `BackingIOError` from `std:exceptions`. Report it at the failing acquisition or placement. An identified space or quota refusal raises [`DiskSpaceExhaustedError`](#filesystem-space-exhaustion). Explicit readonly opening and consuming publication follow their respective operation contracts.

The catalog’s placement helper can keep its empty checked-exception ceiling when called with either a RAM owner or a file-backed owner. On a failed private acquisition, release partially acquired resources once. To verify growth, induce an in-budget backing I/O fault and catch `BackingIOError` around the placement. The handler can read the old root and a previously borrowed target, with the original used extent and owner still live. Exercise space or quota refusal separately and catch its own category.


## Acceptance and decisions before implementation

| Scope | Required evidence |
| --- | --- |
| Bits and owners | Local/regional nested products, finite sums and generic instances; copies independent across owners; aliases retain owner/access; reference/owner/callable-bearing types fail bits classification; invalid local escape and cross-owner edge reject. |
| Owner allocation access | Check readonly inputs with an owner-qualified result and a caller that supplies allocation access. Reject const-only access, authority for a different owner, and an allocating signature with readonly inputs and an independent scalar result. Cover mixed, nullable and binding-const inputs and preserve each role's permissions under shared metadata. |
| Construction | Explicit owner agrees with receiver; equal root type never hides distinct owners; selected inference requires usable capability; existing borrows retain provenance; once-only ordered initialization, premature-read rejection and partial-failure cleanup. |
| Unified initialization proposal | Compare bare places, grouped val results, readonly bits, retained mutable/non-bits views and null across declarations/fields. Check normalized conditional identity, live source reads before cleanup, grouping/dispatch effects, const-binding separation, retained readonly target identity, rejected readonly-to-writable reference binding, explicit independent bits and unchanged later assignment. |
| Initialization effects | A later initializer failure preserves earlier valid publications and allocations in an existing live region; incomplete bindings/readable objects are not exposed. Preserve source order, exact cleanup for failed whole-region acquisition, nested effects and existing defer/completion rules. No implicit allocation or graph rollback. |
| Distinct storage and explicit resize | Use D-28 placement/representation acceptance. Cover grow/shrink/equal-capacity replacement, lossless retained extent, pre-entry failure, consuming entry, old-view invalidation, fresh result views, post-entry rejection/failure cleanup and abandoned owning results. Verify live private growth and its failure separately from replacement, including retained owner, borrows and used extent. |
| Composition | Aggregate arguments/results through native recursion, callable captures/dynamic bindings, deferred execution and loops preserve value/view semantics and existing ownership transfer timing. |
| File acquisition | Check shared readonly opens on a readonly volume, both publication sources, large sparse capacity, tail trimming with stable offsets, absent/valid checksum, exact owner cleanup, process death, a cross-filesystem destination and two racing publishers. Read the original while building a new version. |
| Costs | Compile time, generated text/bitcode, stack/backing bytes, region/mapping count and peak extent; no accidental per-object cleanup or graph copy. No numeric target is assumed. |
