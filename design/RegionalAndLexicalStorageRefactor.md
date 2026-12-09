# Regional and lexical storage: reference-model refactoring

Design revision: 65 · Recorded: 2026-12-08 · Status: one-ADT placement, scoped storage semantics, private regional and lexical backing growth and bounded retention of idle spans selected. Per-site reservation profiling is planned for production. Complete layout, encoding and backend integration remain under review.


## Backed graph pointer layout

An intrinsic region allocates all its CoD payloads in backing, including the root. Its native controller may live outside that backing. This applies to private RAM regions, DBMR builders and published DBMR images. A lexical owner also places payloads in backing by default. Only a lexical owner permits register or fixed-stack placement, and only when the compiler proves the payload’s storage cannot become part of a graph. Copying a scalar value into a catalog field leaves the original temporary eligible for register placement. If a catalog field may retain the address of a record placed in the catalog owner, allocate that record in the catalog backing from the start. A record belonging to another owner cannot supply that edge. A full scope that needs no backed storage need not materialize a header. An independent scalar argument can use the ordinary value calling convention. Use register or stack placement for a simple lexical value when existing facts establish eligibility and the choice is useful. This optimization carries no dedicated analysis, benchmarking or delivery milestone.

A backed graph’s ordinary `ref` and `ptr` fields store **unsigned byte offsets from the start of the actual owner’s backing**. Reserve a fixed prefix containing magic bytes. Every addressable CoD object and field, including the root, starts at a positive aligned offset. Zero encodes null in a nullable field. An object whose first field refers to itself stores its own positive offset. The same target has the same offset in every field of that backing. Every edge stays within the backing, including the selected target of a stored reuse offer and a collection’s captured manager. A stored same-backing `raw ptr T` to an exact fixed-layout target uses one offset at the owner’s `ptr_bits`. Its concrete type and the owner format determine the target extent, so there is no stored length field for that target. A shaped array needs a recoverable count. A stored erased `raw ptr void` offer preserves its independent checked byte bound across relocation. A manager retaining a residual or a larger donor retains the corresponding bounds. [Layout queries and bounded fit](RegionalOwnership.md#layout-queries-on-typed-raw-pointers) A stack target in the same lexical scope is outside the backing. Reject cross-owner graph edges in either direction.

A lexical graph uses 32-bit offsets by default, with a compile-time opt-in to 64. Each intrinsic region selects `ptr_bits` at construction. Its width is fixed throughout its lifetime, growth, publication and reopening. A single process may operate on 32- and 64-bit regions simultaneously. Field sizes, alignment, layout and allocation sizes follow the selected graph format. The nominal type and lifetime rules continue. A 32-bit-only helper can forward an opaque owner. To borrow an interior target or traverse a 64-bit graph it must explicitly support that layout, even when the target’s offset is small. A helper supporting that layout can keep its own lexical graph 32-bit. The source contract is independent of register allocation.

A 32-bit backing spans at most 2³² bytes in total. Its last representable byte offset is `0xffffffff`. Check lengths and exclusive ends without unsigned wrap, including an end exactly at 2³². A 64-bit format remains subject to host, allocator and explicit size limits. Growth preserves offsets and never silently widens fields. After a possibly moving operation resolve the original selected target against the owner’s current base. A temporary native pointer is usable only for its valid access interval.

Ordinary allocations in `crt` use the malloc family and whole-allocation release through `crt.reuser`. The separate `in handle` owner lends provider storage under its original resource and lifetime. Its native absolute pointer and opaque handle convention grant no CoD allocation authority. Neither native owner uses a CoD graph offset to identify a native allocation. [Native and CRT ownership](ConstructionAndAcquisition.md#manual-heap-placement-in-crt) · [Region options](ConstructionAndAcquisition.md#arguments-to-built-in-region-construction)

For acceptance, use a catalog in both widths with a self-link in the first field, two fields targeting one record, and a null link. Open both widths in one process. Check field stride, cross-owner edge rejection, growth or remapping with a live selection, and the last legal byte and exclusive end of a 32-bit backing. A 64-bit reader must preserve a large offset while a 32-bit-only reader cannot traverse even a small-offset record from that graph.

### Selecting the width of a lexical owner

At the start of an owning full scope, `owner here(64 -> ptr_bits)` selects 64-bit graph links for that scope’s own backing. The same declaration accepts 32. It is a compile-time declaration for the lifetime of the owner. An ordinary grouping block shares the enclosing owner. A fresh nested full scope chooses its own width. A scope whose values qualify for register or stack placement can continue to use that placement.

For each lexical owner, the first specified width takes effect.

1. Its own `owner here(...)` declaration.
2. The defining module’s `default (64 -> ptr_bits)` or `default (32 -> ptr_bits)`.
3. The compilation’s `--ptr-bits 64` or `--ptr-bits 32`.
4. The language default of 32.

The module setting applies to the whole module, including its top-level owner. Specify the key once per module. A source width must be known at compile time and have value 32 or 64. Diagnose an invalid selection at the directive or command option. The module option rules (planned `e-wrks/cod-seed`) govern imports and compilation defaults.

For the catalog acceptance, compile with `--ptr-bits 64`. A report module with `default (32 -> ptr_bits)` builds an ordinary 32-bit lexical catalog and creates a second catalog in a full scope beginning with `owner here(64 -> ptr_bits)`. Pass both catalogs to the same imported reader. It follows each catalog’s links at that owner’s width, including when a selected link survives backing growth. Its own lexical scratch uses its defining module’s settings. A module with no selection gets the command width. In that same invocation a bare `make region` still creates a 32-bit graph. Explicit region construction and the expected width when reopening a DBMR follow the [region options](ConstructionAndAcquisition.md#arguments-to-built-in-region-construction).

## Terms and representation boundaries

| Concept | Proposed precise meaning | Independent obligations |
| --- | --- | --- |
| Backed graph field | Unsigned `ptr_bits`-wide offset from the backing base. Zero denotes absence for `ptr`. | The target belongs to this backing. Check initialization, nullability and access. |
| Lexical storage locator | Locate a materialized variable/binding slot using its storage scope and offset; native optimization may replace or eliminate that physical location. | Slot owner and target owner are distinct; locating a ref/ptr slot is not dereferencing its contents. |
| Lexical ref/ptr contents | A graph field uses the backing’s selected width and targets that same backing. A nongraph local borrow follows its actual target owner. | Every use preserves lifetime, access and target identity. |
| External regional handle | A host/runtime handle used outside a target region to access an object within it. | Carries the information needed to resolve that region's target; it is not a persistable regional edge or a general lexical pointer. |
| Target owner | The lifetime authority for the referenced payload. | Separate from the storage/lifetime of the reference binding itself and from intrinsic cleanup responsibility. |

The owner of a binding slot and the owner of its referent are separate facts. Loading a graph field yields an offset in the containing graph. Borrowed inputs and temporary views retain the actual target owner and its supported layout. Their storage in an activation confers no permission to store an external edge in the graph.

H-437 fixes sharing of actual-owner identity/address information; the private transport for owner evidence remains open. Resolved native addresses remain temporary implementation values. A raw address, a native address plus separately retained owner/type evidence, and an external regional handle are not automatically interchangeable ABIs. Static evidence may erase some runtime metadata without erasing the language obligations.

## Shared owner information from checked declarations

H-437 requires the compiler to track every `in o` declaration and arrange shared runtime information about the actual owner's identity and address, sufficient for every admitted dereference without redundant per-pointer owner tracking/storage. This includes owner relations established by inference under H-417, formal/actual substitutions, inherited field owners, aliases, borrowed results and permitted captures; omission of surface `in` spelling cannot drop provenance. The rule applies to lexical and regional owners, with their respective addressing and lifetime contracts.

A logical owner context denotes the actual owner and supplies the address-resolution information required by admitted representations. References proven to share that owner reuse this information; each still supplies its own target/place information and access/initialization facts. This is a sharing requirement, not a mandatory heap descriptor, global registry, numeric owner-ID format, fat pointer or exact ABI. Static facts may erase owner data or pass it once for a group of parameters/captures. Metadata may be split across a frame/environment and direct hidden arguments when that preserves the same obligations. Same-owner ADT fields reuse their containing owner association; regional relative edges gain no per-edge owner record. The compiler need not emit a runtime owner check on every access when static evidence already establishes the required facts.

```text
proc add_into(dst:u64 in O, src:const u64 in O) where {owner O} {
    ref again:const u64 in O = src;
    dst <- dst + again;
}
```

All three bindings retain the same actual O. The runtime need not store O's identity and base separately beside each target locator. The callee must nevertheless interpret its local slots separately from the external-owner contents under H-436. A later permitted allocation in O must make all subsequent resolutions use current backing; grouping metadata is not permission to cache a stale base at entry.

The following consequences are settled by the existing owner rules plus H-437:

- Group by proven actual-owner relationships, not textual owner names. Recursive invocations may instantiate the same formal name with distinct actual owners; a forwarded owner may instead be the very same instance across many calls.
- Merge owner information only where the sharing is sound. Two formal owner roles may reuse one runtime context when supplied the same proved actual owner; distinct/unknown owners do not acquire static equality because their base addresses happen to match or memory was reused.
- Preserve owner identity independently of current backing address. Lexical backing growth changes resolution state while retaining owner/target identity; consuming region replacement ends the old owner and cannot retarget its borrowed views.
- Every dereference must have sufficient live owner/resolution, selected target, type/layout, access and initialization evidence, either retained at runtime or established statically. An owner context alone does not identify every object's concrete type or grant access.
- Null remains associated with its fixed owner. Null testing does not read a target and does not permit an ambiguous owner or expired reference.
- Passing, returning or storing an admitted view adapts its payload and shares/retains the corresponding owner information. Prepared references, aliases, deferred work and complete callable values must preserve the relevant relationship without adding capture permission or extending owner lifetime.
- Register/stack optimization may remove physical slots, offsets or owner metadata when all observable semantics remain. Conversely, a shared context must remain valid wherever the generated code still needs it; copying raw addresses cannot replace that obligation.

An `in O` relation tracks provenance and lifetime. H-438 separately makes allocation permission explicit in the owner qualifier described below. Sharing identity/resolution information does not merge differently qualified access paths, grant ownership or retain O after scope exit. H-439 separately provides language reference identity; native raw-address exposure and persistent layouts retain their own contracts.

Acceptance compares many references to one owner with references to several owners, explicit versus inferred relations, same-named recursive owner instances, forwarding, null, prepared calls/returns/defer and backing growth. Inspection must establish that repeated pointer fields/variables do not each retain redundant owner identity/base state where a shared or statically erased representation suffices, while all dereferences remain correct. No measured overhead or implementation claim is made here.

## Owner-qualified construction

The allocation-access rule applies to lexical and regional owners. A signature
can declare `where {owner O}` when an input borrows a writable target in O or
when an independently established result contract returns a reference or
action receiver in O. Each is enough to declare the allocation requirement.
For an action result, its outer `in O` names the receiver owner. An owner
used only in that action's invocation signature describes a later call.

| Contract for an independently established O | Admissible owner declaration | Construction through O |
| --- | --- | --- |
| A writable-target parameter in O | `owner O` or `const owner O` | Permitted through `owner O` with caller-supplied authority. |
| Readonly inputs and a declared ref, ptr or action receiver result in O | `owner O` or `const owner O` | Permitted through `owner O` with caller-supplied authority, including for a readonly result. |
| Readonly inputs and no returned target or action receiver in O | `const owner O` | Rejected. |

`const owner O` is available even with a writable target or a result in O.
It permits ordinary access to the selected targets and forbids allocation
through that role. Both owner declarations bind a fixed actual identity.
Target access follows the parameter or result type, independently of the
owner qualifier.

Before entering the callable, resolve the actual O through the ordinary
owner-binding rules and check the caller's authority for that specific owner.
A readonly input can identify O while the caller supplies allocation access
through an available path to the same actual owner. A call with an unresolved
owner, const-only access to O or allocation access only to a different owner
fails that requirement. Ordinary result reception checks the already selected
owner. Establish the result contract independently of the allocating body
under the [callable result inference rules](CallableResultInference.md).

For the parameter route, `ref x:const T in O` has readonly target access.
`const ref x:T in O` has a fixed binding and writable target access. The rule
applies to ref, ptr and implicit external-borrow parameter forms. Independent
val expressions and default by-value parameter copies do not establish an
external owner. Borrowing an existing val variable refers to its storage and
retains its owner under D-23. A nullable ptr retains its owner and access even
when null, so an admissible writable-target ptr can carry the required
association without a dereference. Creating an owner-qualified null cannot
upgrade a const-owner capability.

The following builders request allocation through O. The first has a
writable-target input. The second uses a readonly input to identify O and
declares a readonly result there. Ordinary ADT placement rules apply.

```text
data Node { value:u64, ptr next:Node }
proc prepend(ptr head:Node in O, n:u64)
    -> ref Node in O where {owner O} {
    return make Node in O { value <- n; next = head; };
}

data ShipmentReport { number:UInt64, }
proc draft_report(source:const ShipmentReport in O)
    -> ref const ShipmentReport in O where {owner O} {
    return make ShipmentReport in O { number <- source.number };
}

proc update_only(x:u64 in O) where {const owner O} {
    x <- 9u64;                  # Allowed: existing target is writable.
    # make u64 in O             # Rejected: O has no allocation access.
}

proc inspect(x:const u64 in O) -> val u64 where {const owner O} {
    return x;
}
# Replacing inspect's const owner O with owner O rejects its signature.
```

Check target access and owner requirements independently at a call. An
allocation-capable path can satisfy a const-owner requirement. A const-owner
path fails a non-const-owner requirement, including an indirect allocation
through a helper. Receiving, discarding or forwarding the result preserves
the call's owner requirements. Aliases, null values, returns and permitted
captures keep their existing access limits. Another independently available
non-const owner path may allocate under its own contract.

Readonly targets retain their access in calls that allocate in the same
owner. Distinct formal roles such as `owner D` and `const owner S` retain
their permissions even when they share actual owner and resolution
information. The compiler tracks permission for each role independently
of any shared runtime record.

`make T in O` uses the actual owner's construction path. The caller supplies the checked association through H-437 shared owner information, without an additional user-visible builder argument solely for allocation permission. A plain owner binder requires no roots. A [structurally constrained owner](RegionalOwnership.md#structural-roots-on-general-owners) can supply named policy bindings. Operations requiring a borrowed region itself still require a region-specific binder. The native allocator dispatch/state is still an engineering contract to establish. Allocation remains subject to admitted T placement, initialization, policy, capacity and failure behavior. Allocation may grow private backing under the same owner. Release, consuming resize, graph copy and lifetime extension require their own authority. Implicit target materialization into O, when otherwise admitted, has the same allocation-access check.

For acceptance, call `draft_report` with a readonly source under a caller-owned
region and from a wrapper holding only `const owner O`. The first call
constructs a distinct report in the source owner and returns a readonly
reference. The second call rejects, including if the wrapper supplies an
allocation-capable path to a different region. Repeat with a supported
lexical placement. A `const owner O` callable may forward an existing
readonly result. Changing `inspect` to require `owner O` still rejects its
readonly inputs and independent result. Preserve the existing controls for
mixed access, null forwarding, separate owner roles, capacity failure and
cleanup. Explicit region-resource inputs keep their own contracts.

## Reference identity and the is operator

H-439 establishes one correctness criterion for references: each interpretation uses the selected actual owner and target locator at that observation. The owner supplies the current resolution context. The locator denotes the selected target within that owner, independently of the reference binding's own slot. A graph field supplies a target offset in its actual owner. Equal offsets in different owners designate different locations. Lexical backing growth preserves existing owner/locator pairs while changing their resolved native addresses. Optimizations may share/eliminate metadata, cache a proved-stable address or use registers/stack storage only when they preserve this criterion and observable evaluation.

CoD provides the intrinsic binary operators `is` and `is not`, returning independent val bool results. H-441 defines `a is not b` as the exact negation of `a is b`, equivalent to `!(a is b)` with the same once-only reference-preserving operand evaluation. Both are fixed reference operations; user payload-equality overloads do not redefine them. They use equality-operator precedence, above boolean conjunction/disjunction; chained identity expressions do not implicitly become pairwise comparisons. The two-word is not form is one comparison operation, not is applied to a negated payload. H-442 also admits unary not as the exact spelling synonym of !, with the same tight unary precedence and operation identity; [the unary contract](SymbolicDynamicScope.md#unary-logical-negation) governs. Thus not (a is b), !(a is b) and a is not b agree, while not a is b groups as (not a) is b. Ordinary value equality retains its own contract.

For non-null references, `a is b` is true exactly when their selected actual owners and normalized target locators are equal. Access qualifiers, alternative views of that same target and the slot/representation carrying the reference do not change this result. Distinct targets do not become identical because their payloads, types, layouts or transient addresses match. A target locator preserves semantic subobject selection: an enclosing object and a distinct field/subobject cannot collapse merely because their native starting addresses coincide. Identity comparison grants no cast, type equivalence or stronger target/owner access. The [static owner](RegionalOwnership.md#static-literal-owner) leaves the choice of targets for literals to the compiler. Source sites, generic arguments and nominal types therefore supply no portable sharing or separation test for those literals.

```text
val a:u64 <- 7u64;
val b:u64 <- 7u64;
ref p:u64 = a;
ref alias_of_a:u64 = a;
ptr q:u64 in here = b;

p is alias_of_a;       # true: same selected owner and target.
p is q;                # false: distinct storage, despite equal bits.
p is not q;            # true: exact identity negation.
q = p;
p is q;                # true: q now selects a.
q = null;
q is null;             # true; no target read.
p is not null;         # true for the valid non-null ref.
not (p is null);       # Same result as !(p is null).
# 7u64 is 7u64          # Reject: independent values supply no targets.
```

A storage-denoting expression retains its selected target, including a named val variable or direct bits field with real storage. An independent arithmetic/value-call result has no such identity, and is does not allocate temporaries to invent one. Existing explicit materialization can establish storage before comparison. The pending grouping/value-normalization rules determine operand categories normally; is does not silently reinterpret an already independent value as a reference. Callable-storage identity, where admitted, is identity of that storage, not equality of code, captured contents or semantic method identity.

Evaluate operands once, left to right, retaining each selected owner/locator when its operand completes. A later operand may rebind the source variable or grow backing without changing the earlier selection. There is no short circuit merely because owner inequality could determine the boolean result. The selected reference carriers must be initialized and their owners remain valid. Evaluating a compound operand can dereference intermediate targets or call throwing code; comparing the final references itself does not read their payloads or dereference a nullable target. Growth requires current resolution where an address is needed; ending an owner cannot be repaired by comparing a stale address or identity token.

### Null uses the same identity relation

H-440/H-441 uses `p is null` and `p is not null` for null/non-null testing. A bare null in an identity comparison obtains the expected owner and reference context from the other operand, so the test is well formed even for a null pointer and does not acquire an owner from a future target. `null is p` follows the same symmetric relation. Two unqualified null operands without an established owner context reject; identity comparison does not weaken H-418.

Qualified null retains the pair of its actual owner and the null locator. Same-owner null references compare true; references belonging to distinct owners compare false even when both are null. Thus an explicit `p is null in Other` tests that particular owner/null pair, whereas `p is null` tests absence under p's own fixed owner. A non-null reference never equals the null locator. Comparisons may inspect separately proven owners without creating a mixed-owner reference or permitting cross-owner rebinding.

A boolean null test inspects identity. Nullable payload access and explicit `not null` preparation of [owner-qualified reference arguments](RegionalOwnership.md#owner-qualified-reference-arguments) can each raise checked NPE. The latter selects the reference without accessing its payload. `p is not null` (equivalently `not (p is null)` or `!(p is null)`) can establish non-nullness for a stable selected reference; later rebinding or mutation invalidates the corresponding fact. Comparing a mutable field once does not make a later reload stable. `typeof(p is null)` and `typeof(p is not null)` determine bool without executing p or reading a target. There is no separate null-test intrinsic in the selected source design.

### Identity keys for graph libraries

The language supplies identity/key support matching is, so graph libraries need not add an application ID field to every ADT. Equal identities must produce equal keys/hashes; hash collisions must not be mistaken for identity. Keys remain stable through backing growth and payload writes for the same target. A key extracted from p denotes that selected target, not future rebindings of p. Runtime owner information may be shared with a group of keys; no repeated owner record or globally allocated numeric owner ID is mandated.

Key storage must support traversal memoization across source/destination owners without bypassing same-owner pointer-field rules. A non-dereferenceable key is not a reference capability, does not retain an owner, and cannot restore a target after its lifetime ends. Ordinary val bits still have no owner annotation. The exact library key surface, checked context/lifetime transport and native representation are implementation-contract work; this requirement does not select a universal persistent identity token, raw-address conversion or new cross-owner graph field. Escalate only a material source/lifetime trade-off, rather than asking again whether CoD should provide identity.

Identity denotes selected storage, not an application's enduring entity identity. Whole-fragment growth and cleanup-holder transfer preserve a continuing owner/target; consuming region replacement does not. Pool reuse, container compaction and object movement retain their own validity contracts. No generation table or automatic object-following reference is implied; an invalidated reference cannot be compared to establish continuity. Library graph transfer still controls topology, allocation and failure and receives no default compiler copier.

Acceptance covers aliases versus equal payloads, named val storage versus independent results, readonly views, different owners with equal offsets, regional-edge decoding, slot aliases versus targets, null contextual ownership, selected operands across rebinding/growth, distinct subobjects and optimized storage, key/hash stability and invalid lifetimes. Numeric/fraction value equality, validity, `#` comments and reserved fraction syntax remain unchanged.

## Operations across the boundary

Illustrative CoD, with root already referring to a live object in r:

```text
data Node { ptr next:Node }

ptr cursor:Node in r = root.next;
# root.next is a relative edge in r.
# cursor is an independent lexical binding retaining a view into r.

cursor = null;          # Clear only the lexical binding; retain owner r.
root.next = cursor;     # Store null using the regional edge representation.
```

Loading a regional edge resolves a view; storing that view back checks actual owner/access and stores the target’s base-relative offset using the destination graph’s width. Copying the raw offset bits to another slot is not reference rebinding. The same rule applies when a helper returns a view or a conditional selects it. Reading a ptr value must preserve null without dereferencing its target.

An alias of a regional field is another access path to the same field slot. It does not replace that slot's relative encoding with a lexical pointer cell. D-18's ordinary-place alias and capture rules therefore need to distinguish slot selection from retaining the slot's current referent.

The following semantic dimensions remain separate throughout checking and lowering:

- val bits versus retained reference results;
- the reference binding/field's storage domain and representation;
- the target's actual owner and lifetime;
- binding mutability, target access and nullability;
- target initialization and actual concrete-type evidence;
- intrinsic resource cleanup responsibility.

No representation choice weakens H-417 unique-owner inference. A lexical view still cannot choose between different target owners at runtime without an independently admitted value operation; a regional edge still cannot point outside its owner. H-428 allows allocation effects on initialization failure, with no automatic rewind. H-426/H-427 RHS normalization remains in D-22; selecting a carrier neither approves that pending copy policy nor introduces move semantics.

## Owner-base-relative lexical storage

H-435 confirms dynamic lexical capacity and owner-base offsets independently of the wider ADT/ABI refactoring. H-436 clarifies that locating a lexical variable's storage and interpreting its contents are separate operations. A lexical scope remains the semantic lifetime owner; it does not become a CoD owned region, and regional resize retains its consuming contract.

### Locating storage and interpreting contents

Let S be the lexical owner of a variable's storage slot, and O the statically established target owner if its contents are an ordinary ref/ptr. For graph storage and nongraph activation temporaries:

| Operation / contents | Required interpretation |
| --- | --- |
| Locate the variable/binding slot | Resolve the slot offset against S's current base. This establishes where the contents are stored, not what they mean. |
| Read bits/val contents | Read the typed payload at that location; no second pointer dereference is implied. |
| Dereference ref/ptr contents with O = S | Interpret the reference payload with S's same-scope offset convention and resolve the target using S's current base. Slot offset and target offset are distinct. |
| Dereference a nongraph temporary borrowing from O != S | Apply the supported target layout and O’s actual resolution context. A backed graph field cannot contain this borrow. |

In a nullable graph field, the all-zero offset denotes absence and resolves no target. The slot location itself is not a nullable pointer payload. Owner equality is static under H-417; this distinction does not require a runtime owner tag on every pointer.

For a target in native storage, use the [native C virtual owner](NativeInterop.md#native-c-as-a-virtual-owner): its locator is the absolute pointer supplied under the checked native loan. A nongraph loan temporary may hold this selection. A backed graph field cannot point to the native allocation.

Another lexical scope is also an other-owner case. Its representation may refer to that owner's resolution context, but H-436 does not select the same-scope single-offset representation for it. A regional target retains its regional lifetime/access contract; an external regional handle or temporary resolved address is not automatically the chosen CoD ABI. Exact inter-owner carriers remain open. This concerns admitted ordinary reference bindings and does not relax same-owner stored fields inside ADTs.

Schematic CoD shows why a reference's contents may need different transport even though the referent is unchanged:

```text
proc use_outer(x:u64 in O) where {owner O} {
    ref q:u64 in O = x;
    q <- 2u64;
}
val n:u64 <- 1u64;
ref p:u64 = n;
use_outer(p);
```

In the caller, p's slot and n have the same lexical owner. The callee's x/q slots belong to its own scope, while their target owner remains the caller's O. Argument preparation and reference initialization must preserve that target and adapt representation where required; copying offset bytes and using the callee's base would be incorrect. Aliasing a slot preserves the original slot and its encoding. Creating a new binding to its referent is a different operation. Neither operation copies the target payload or extends its lifetime.

### Physical allocation and optimization

The lexical placement proof above governs register allocation, scalar replacement and fixed stack storage. Native pointers may be used for proven nongraph locals over a valid interval. Dynamic lexical capacity is a language capability, not a mandatory heap allocation for every scope or variable. The compiler may eliminate an offset calculation or the slot itself when it preserves all observable owner, alias, access, initialization, evaluation and cleanup behavior.

Taking a reference does not by itself mandate heap allocation. All surviving aliases and calls must still share the correct target. If a chosen register/stack representation cannot satisfy those access paths, lowering must materialize compatible addressable storage or use another proved-correct representation. It must not encode a fixed stack address as an ordinary offset into a movable fragment and then assume fragment growth preserves that target. Exact materialization/ABI strategies remain open; no optimization grants new source placement or escape permission.

An actual full-scope activation that needs dynamic backing uses one contiguous virtual address span for its dynamic storage. Materialize the span on the first allocation that needs it. Choose a page-rounded initial capacity that covers that request and the initial-size heuristic. A scope with only optimized register or stack storage needs no span. Each live activation has exclusive use of its span. The backend may supply a suitable idle span or acquire new backing. After ordinary cleanup it can retain the span for a later activation.

The shared owner context supplies the span’s current base and allocation state. Same-scope payload offsets and variable-slot offsets can use that context. External references retain their own target-owner interpretation. Recursion has distinct owners. Plain grouping blocks follow D-17 and do not create owners. The anchor lives outside the movable span. Its physical storage and transport remain open.

The owner anchor/resolution metadata cannot depend on an untracked raw address into the fragment being replaced. Its exact storage/cleanup arrangement is open. Relocation must preserve object offsets, alignment, initialized bits and all admitted embedded representations. Callable environments, selected places, cleanup records and native interop cannot be assumed relocatable merely because ordinary data pointer fields use offsets. Ordinary CoD objects acquire no user-visible copy/move operation.

### Selected addresses across allocation

Changing pointer fields is insufficient if generated code retains stale native addresses. Consider this schematic body, where the RHS has independently admitted capability to allocate in p's owner:

```text
p <- value_that_allocates_in_the_same_scope();
```

The lhs is selected before the RHS. For a target in growable lexical backing, lowering retains its target-owner context and location information, evaluates the RHS once, then resolves that same target against the current backing before storing. An external target keeps its own target-owner representation; growth of the pointer variable's slot owner alone does not relocate that external target. It must not rerun an indexed/field selection or reload a rebound pointer variable and accidentally choose a different target. Reference assignment analogously retains the selected destination slot's locator and encodes its new contents under the fixed target-owner contract. Selected aliases, calls/returns, recursion, deferred work and all allowed captures need the same treatment. A generic helper cannot keep a raw pointer alive across an operation that may relocate its owner.

The compiler can retain a resolved address across operations proven unable to relocate that owner. Otherwise it must resolve again after possible growth. H-443 requires foreign adapters to respect this same correctness boundary. An adapter may use a raw address only while its validity is established; it cannot assume that CoD refreshes arbitrary foreign pointers. Foreign expectations do not introduce lexical pinning, suppress ordinary growth or add a new growth-failure condition. CoD-generated native code and its runtime remain fully responsible for preserving the language semantics.

### Growth, transfer and failure

Compute the required extent with the ordinary allocation alignment. Grow only when this extent exceeds capacity. Double the current capacity as many times as necessary to cover the request and target that final size directly in one growth operation. Use checked alignment, extent and doubling arithmetic before changing any mapping. Capacities are whole host pages and bases are page aligned. Select a destination that preserves the alignment of every live object at its existing offset. For example, an object aligned more strictly than a page may need a particular destination-base alignment. Honor any larger mapping granularity required by the host.

Extend the span at its current base where possible. When it must move, remap the existing backing into the prefix of a larger contiguous virtual span and provide new backing for its tail. Old offsets, initialized contents and actual owner and target identities are preserved. Growth copies no existing payload bytes and performs no per-edge fixups or individual object relocation. It can still incur page-table and TLB work. Only the final span is retained after success.

The following facilities are candidates for implementing the hosted contract. A forced-move Linux probe ran in the design discussion. The macOS and Windows paths have API evidence. Integrated CoD qualification remains open on all three hosts.

- **Linux.** Keep the ordinary growable mapping in a single compatible anonymous mapping and use `mremap` with `MREMAP_MAYMOVE`. The kernel can extend it or move it and relinquish the old address range as one operation. Use a controlled aligned destination when ordinary page alignment is insufficient. [Linux manual](https://man7.org/linux/man-pages/man2/mremap.2.html)
- **macOS.** Reserve a larger destination, map the old backing at the destination prefix with `mach_vm_remap` and `copy=false`, and establish the new tail. Keep the old view until the complete replacement is usable. [Apple documentation](https://developer.apple.com/documentation/kernel/1402218-mach_vm_remap) · [XNU implementation](https://github.com/apple-oss-distributions/xnu/blob/main/osfmk/vm/vm_user.c)
- **Windows.** Use pagefile-backed sections from first allocation. Reserve the larger range with placeholders and map the existing section views at their former offsets using `MapViewOfFile3`. Map the new tail with its own backing section. Adjacent native views can implement one contiguous CoD span. Split the destination placeholders to match the base and size of each replacement view. Keep the old views until the full replacement is usable. [VirtualAlloc2 placeholder example](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualalloc2#examples) · [MapViewOfFile3](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-mapviewoffile3)

Publish the new base and capacity only when the full span is usable and before any subsequent access through the owner. Complete any fallible preparation before a successful host operation that invalidates the old view. After that point, installing the prepared anchor state must succeed. Retire old views with their matching native operations when the host has left them mapped. On a failed grow, release only temporary resources, retain the old mapping and allocation state, and report failure through the applicable allocation contract. Ordinary unwinding can still end the scope. Earlier completed effects stand. This internal growth preserves the owner’s existing cleanup obligation and requires no object-level rollback. Exact native transport and validation on each supported host remain implementation work.

Bits transfer still reads and writes typed payloads after resolving each side. A graph-transfer library still constructs destination targets and maps topology according to its contract. Encode a mapped destination target relative to the destination backing base, using that graph’s pointer width. Copying an offset between owners does not establish that mapping. A single nominal ADT remains the UX candidate, with distinct native layout/access evidence.

When a workload uses register or stack placement, check its observable behavior against the ordinary storage rules. Force growth between operand selection and access, independently in the slot and target owners, through nested calls and caller-scope allocation, with same-scope versus other-owner references, aliased slots, null, recursive scope instances, sharing/cycles, abrupt completion and allocation failure. Verify no stale raw address or relocated-anchor dependency survives and cover interval, range, alignment and null encoding. On each supported backend, block in-place growth to exercise a moved base, verify page-rounded doubling and that the existing backing is reused, and force a growth failure to check retained data, capacity and cleanup. Include a request that crosses more than one doubling and an unrepresentable extent. Platform API inspection and a standalone OS probe are separate from compiler/runtime acceptance.

### Reusing spans after lexical cleanup

The native backend maintains a bounded cache of whole spans for dynamic lexical storage. The current per-extent allocation and release path is transitional. Migrate each caller once its selected places and outstanding native uses can survive the required backing moves. Retire the per-extent path when the replacement covers its callers.

On normal or abrupt exit, finish the owner's ordinary cleanup while its storage remains available. End that owner before making its span eligible for another activation. A cache hit gives the new owner exclusive use, starting with an empty allocation prefix. Every new object follows ordinary initialization rules even if its bytes are still present. Prior references expire with their original owner. Nested and recursive activations with overlapping lifetimes use distinct spans. Register- and stack-only activations need no cache operation. User-level `Reuse` continues to manage offered storage within a live owner under its own contract.

Budget idle virtual address space and retained backing pages separately. A frequently reused span can keep its backing. An oversized idle span can give up pages while keeping its address reservation, or the backend can release the whole span. Live growth and its failure disposition follow the [growth contract](#growth-transfer-and-failure).

For acceptance, use successive calls that need dynamic storage and observe a cache hit with a fresh owner and empty prefix. Keep two activations live together and verify their storage is isolated. Exercise cleanup on both normal and abrupt exit before a later acquisition. Under bounded retention, observe page backing relinquished or a whole idle span released as the applicable budget requires. Force a live growth failure and verify the original contents, allocation state and cleanup still work. This stage requires correctness only.

### Future e-wrks/cod reservation profiling

Plan this facility for dynamic lexical storage and for private built-in region construction in production `e-wrks/cod`. Identify lexical reservations, RAM regions and file-backed DBMR builders in the report so an operator can trace growth to the responsible allocation site. A readonly open of a published image uses its recorded extent.

Give each static initial-reservation site a stable slot number in the compiled artifact and associate it with its source location. The number is stable across runs of that artifact, including changes to profiling or overrides. Repeated and recursive activations of the same site contribute to the same slot while retaining independent owners and backing spans. Bind profile data and overrides to the compatible site table so a stale number cannot silently refer to a different source site.

Provide an opt-in command-line profiling mode for an actual application run. Report each observed site’s effective initial reservation after rounding, its observed growth range and a suggested initial size. Use the observed required extent, including alignment, to inform the suggestion. Report the capacity reached during growth separately from the suggested initial capacity. Include the source location and guidance for writing a local pragma when a useful initial size is known statically.

A later run can override an initial reservation by slot from the command line using the same compiled program. Resolve an explicit site override ahead of a source sizing pragma, constructor hint or default heuristic and apply normal alignment and extent rules. At a region site the written `capacity_hint` supplies the source estimate. Evaluate all written constructor inputs once in their ordinary order even when tuning overrides the estimate. The explicit `max_backing_size`, actual root requirements, ownership and publication filesystem keep their ordinary meaning. The tuning affects the starting size only. Further growth follows the existing policy for that backing. The flag names, profile format, pragma spelling and default heuristic remain open under the production compiler modes (planned `e-wrks/cod-seed`).

Initial-reservation tuning controls how much space a site requests when an activation first needs dynamic storage. Retention tuning controls what the backend keeps after owners end. For lexical spans and built-in regions, account separately for idle virtual reservations and retained physical backing. A live region stays charged to its owner, including after ownership transfer. Only resources eligible for reuse after final cleanup enter idle accounting. For a DBMR builder, finish publication or discard private staging under the DBMR contract. A published image and its readers retain their file backing. Any reusable reservation must start the next owner with an empty allocation prefix and preserve stage-file isolation. An implementation may release all backing of a given kind at owner end. The production goal is to let users tune both reservation and eligible retention from actual deployment observations. Retention controls, limits, defaults and command-line spelling remain open for that work.

For acceptance, profile a catalog revision that uses lexical scratch while repeatedly constructing private regions. Exercise a RAM build and a private DBMR build with the previous published revision still open. Report the source site, effective initial size, growth and recommendation for each. Run the same artifact with one regional site overridden and verify that the scratch and other region sites keep their settings, the hard byte ceiling still applies, and the published size and contents agree. Observe idle address and page retention separately after cleanup, preserving the older reader. Diagnose unmatched slots and incompatible profile tables. The production workload will guide deployment controls for a `cfe` artifact while preserving the application’s own arguments.

## Live growth of private regions

The optional `capacity_hint` passed to `make region` is an initial sizing hint for a private built-in RAM region or private DBMR builder. Reserve a virtual span at the nearest whole host-page size to the requested size that can hold the actual initial allocation. Account for required header space, root layout, alignment and any larger host mapping granularity. Where the OS supports a physical-backing commitment hint, supply the requested capacity as that hint. Otherwise pages can acquire backing on demand. The OS controls residency. See the [region constructor arguments](ConstructionAndAcquisition.md#arguments-to-built-in-region-construction) for defaults. The optional `max_backing_size` limits the total logical backing in bytes, including magic, header, root, alignment padding and graph data. OS page rounding can extend the mapping beyond that limit.

Built-in regions use the same [physical-page migration strategy as dynamic lexical backing](#growth-transfer-and-failure). Extend the contiguous virtual span in place when possible. When the base must change, remap the existing backing at its original offsets into the prefix of a larger span and provide backing for the tail. This preserves the existing pages without a payload copy or per-edge repair. For a private DBMR builder the pages retain their backing in the private file on the selected publication filesystem. The host mapping operations can differ for anonymous and file-backed pages.

Growth preserves the actual owner and its single cleanup responsibility. Every existing object keeps its offset and alignment. Stored regional edges, including edges in a Reuse manager, resolve at the new base without per-edge changes. Existing references and deferred borrows still select their original targets. If the left operand of an assignment selects a field or indexed element and its right operand grows the region, complete the write to the originally selected place. Evaluate its selection expressions once. A C adapter may keep the live owner context and original locator over a callback. Each later access to CoD-owned payload resolves from that selection in the frame doing the access. [C reentry contract](NativeInterop.md#regional-loans-across-callbacks)

If growth fails, retain the previous backing, contents, offsets and used extent. Propagate the failure once through ordinary unwinding. Earlier completed effects stand. For RAM, backing refusal raises `OutOfMemoryError`, including a direct owner reserve on a Reuse miss. Exceeding an explicit hard budget raises `RegionCapacityExceededError`. Private file-backed growth follows the [DBMR backing and publication contract](ConstructionAndAcquisition.md#anonymous-backing-and-capacity).

Verify a forced base change after destination selection, then use an existing borrow, a deferred action and stored manager metadata. Exercise a callback that retains a native loan. Separately refuse growth and verify that a handler can still use the earlier allocation. In the regional deque, a small hint can put all three nodes in the first page. The earlier 72-byte payload budget refused the third push. With each pointer width, set `max_backing_size` from the positive root offset, aligned allocations and actual node layout so that two pushes fit and the third raises the capacity error. The first two nodes must remain intact. For the separate forced-move case, cross the effective page-rounded reservation and block extension at the old base. Verify reuse of the original backing, then allocate, write and read a value in the added tail. Use a non-page-sized hint to check the reservation and, on a host with a commitment hint, the amount supplied to that interface. Resident memory is an OS observation.

## Explicit resize consumes and replaces the region

H-430/H-431 establishes explicit consuming replacement and ordinary owned-parameter cleanup. H-432 proposes one lossless intrinsic for both growth and shrinkage. The current candidate signature is:

```text
func resize(r:own region:R, new_cap:u64) -> own region:R where {R}
```

The schematic signature makes the requested capacity explicit; exact generic/parameter spelling remains subject to source integration. This proposed operation consumes cleanup responsibility for its input and returns a replacement on success. Ordinary allocation can instead grow the backing under the continuing owner. This is a design contract under review, not current parser/compiler support.

The direct lifetime consequence of replacement is that the old region's lifetime ends and the output has a new actual owner identity. Root type R is preserved, but type equality does not equate the old and new owners. Existing references, aliases and captured/deferred views into the old region cannot be used after replacement or refreshed merely by receiving the output. A reference binding whose owner is fixed to the input cannot be rebound to the output; callers obtain fresh views instead.

```text
# r is an owned region whose Root schema declares ref entry:Node.
ref before = r.entry;
# Reads/writes through before are valid while r remains live.
own region resized:Root <- resize(r, 65536u64);
ref after = resized.entry;  # Fresh view associated with the returned owner.
# r.entry rejects: r was consumed.
# Using before after resize rejects: its target owner ended.
```

This is distinct from D-14/H-263's ordinary local ownership transfer, which may keep the same region and existing views live under a different cleanup holder. An owned-input/owned-output signature alone does not imply replacement: resize's intrinsic contract supplies that additional fact. Nor does owned mean no borrows exist. The checker must reject surviving uses through aliases, captures, TLS, prepared deferred work or other admitted access paths. A local reference name need not vanish lexically if it is no longer used; no blanket ban on ever taking a borrow before resize follows. Unproved overlapping access is not made safe by a consuming parameter annotation.

The retained regional graph preserves payload, sharing and cycles with relative edges intact under uniform relocation. This is whole-region replacement, with no per-object CoD move/copy operation, implicit graph duplication or per-edge fixup. Runtime base-address equality is not owner identity; no exact physical address or allocator strategy is selected. Root/target access cannot become more permissive through resize.

### Requested capacity and lossless shrinkage

This separate consuming-resize proposal measures new_cap as a usable payload byte budget, including the root, payload allocations and their alignment consumption, excluding the fixed region header. It is neither an increment nor a requested amount of free space. Physical page/allocation rounding may reserve more bytes without increasing that language-visible budget. Header addition, representability and alignment arithmetic must be checked. The creation option `max_backing_size` measures the entire backing.

Let C be the current payload capacity and E the end of the retained allocated payload extent, measured from the payload start. Under the current bump allocator, E corresponds to occupation minus the region-header size. It includes alignment gaps and previously allocated storage; it is not the sum of root-reachable live object sizes. A separately specified reclamation policy may establish a smaller retained extent, but resize does not infer one by tracing or inspecting payloads.

| Request | Recommended outcome |
| --- | --- |
| new_cap > C, representable and supported | Return a larger-capacity replacement, preserving retained contents and offsets. New free storage is not implicitly initialized. |
| E <= new_cap < C | Trim only unused tail capacity; return a smaller-capacity replacement. |
| new_cap == C | Retain the same consuming/result-owner boundary. Backend work may be elided if the contract is preserved; old views do not regain validity based on a runtime size comparison. |
| new_cap < E | Throw rather than truncate allocated storage, silently clamp capacity or compact objects. |
| Invalid/unrepresentable request or provider failure | Throw under the selected failure category; no partial or nullable successful region result. |

Losslessness preserves initialized payloads, validity, root/concrete-type evidence, object offsets, sharing and cycles. The region's capacity metadata changes; no guarantee of copying uninitialized bytes as readable values is implied. Shrinkage does not discard an allocated object merely because it is unreachable from the root. It does not pack holes, rewrite stored offsets or invoke object constructors/copy/move operations. Compaction and application-managed reclamation require their own explicit contracts. A zero request is not an alternate release operation and cannot succeed when the root/retained extent does not fit.

The proposed exception mapping reuses D-17 categories: InvalidCapacityError for invalid/unrepresentable requests or size arithmetic; RegionCapacityExceededError when a representable requested budget cannot contain the retained extent; OutOfMemoryError when the provider cannot supply required backing. Capacity checks inside resize occur after consuming entry. H-431 therefore applies even to a rejected shrink: input ownership is not restored and callee cleanup releases what it still owns. Successful resize is lossless; failure does not promise preservation of the input region. Argument computation/conversion that fails before entry retains the separate E4 rule. Backend/file failures still require a selected resource protocol.

This exact-capacity, offset-preserving shrink and equal-capacity rule is the agent's concrete integration recommendation under H-432 and H-423, with D-17's established capacity units retained. It is not an independently approved compaction algorithm, new exception taxonomy or storage backend.

### Entry, failure and returned ownership

H-431 chooses D-17 E4 exactly; there is no resize-specific ownership recovery exception:

| Boundary / outcome | Input ownership | Returned ownership |
| --- | --- | --- |
| Argument evaluation or conversion fails before entry | This call has not consumed an existing named input; earlier explicit argument effects remain. | None. |
| Callee entry | Caller binding is consumed; callee receives cleanup responsibility. | None yet. |
| Validation/allocation/processing fails after entry | Callee cleans up resources it still owns, including the input or a prepared replacement as applicable. Input ownership is not restored to the caller. | None. |
| Normal result selected, but required cleanup fails | The selected owning result is abandoned and released exactly once. | None. |
| Successful completion including required cleanup | Old input has been replaced/retired under resize's contract. | Caller receives exactly one owning result. |

A catch does not undo the transfer or make the consumed input name usable. Choosing an owning return inside the callee does not deliver it before finally/deferred cleanup completes. If caller-side receiving work later fails, normal temporary/local result cleanup applies; that is not restoration of input ownership. A successful ordinary consuming function may deliberately return the same region, but that is an explicit owning result rather than rollback; resize supplies the stronger replacement rule.

The contract is semantic. The archived source capability reference (planned `e-wrks/cod-seed`) excludes regional values from implemented coverage; existing historical fixtures do not establish current resize support. Implementation acceptance must exercise the complete entry/result/cleanup boundaries with exact resource accounting.

## Integrated operations and lifetimes

The compiler must distinguish semantic type, selected storage location, stored-reference encoding, target owner, target layout/access and intrinsic cleanup responsibility. The following obligations derive from the existing operation contracts; they do not select an intermediate representation, descriptor layout or new source syntax.

| Operation / boundary | Information that must survive | Required behavior |
| --- | --- | --- |
| Declaration and `make` initialization | Destination owner/capability, selected storage, ordered initializer state | Growth during a later initializer cannot invalidate earlier selected locations. Establish completed bindings under existing initialization rules; preserve earlier permitted effects on failure. |
| Ordinary `=` | Selected destination reference slot; source target identity/owner/access | Resolve the source and encode it for the actual destination slot. Fixed-owner checks remain; copying encoded words between unlike slots is not the operation. |
| Bits `<-` | Selected destination payload target and converted source value | Preserve the original target across RHS growth or rebinding; store only after successful RHS completion. |
| Reference `<=>` | Both selected binding slots and their permitted target owners | After ordered operand preparation, decode both current references and encode each for its destination. A regional field and an external lexical binding may need different encodings even when both target the same region. |
| Bits `<->` | Both selected payload targets and both original bits values | Resolve live locations after operand preparation, read both payloads before writing either, preserving overlap and checked-null behavior. |
| Slot alias | Original selected slot and its representation/access | A lexical alias name does not create a new pointer cell or change a regional field into a lexical offset field. |
| Argument preparation and invocation | Prepared value or selected referent/place according to passing mode | Later arguments may grow an owner or rebind a source variable. Refresh locations without changing the already prepared referent or reevaluating arguments. Revalidate owner lifetime at entry. |
| Borrowed return | Selected target, target owner/access and concrete/layout evidence | Cleanup may grow backing or update payloads. Deliver the same selected live target, adapting transport to its receiver. Callee-local storage still cannot escape. |
| Scalar val return | Independent converted bits from the return expression | Cleanup growth or source mutation cannot reread/change saved bits. No observable pointer or owner association is added to val results. |
| Assignment-method result | Original destination role and resulting referent | Retain D-14's result safeguard and readonly/writable rules; representation adaptation does not substitute another destination. |
| Complete callable result | Selected caller destination and complete environment | A raw hidden destination address cannot remain stale across growth of its backing. Use a qualified stable-placement or relocation-aware construction protocol while preserving the complete-value result. |
| Deferred invocation and scope exit | Prepared callable/arguments, selected places and remaining cleanup | Relocation does not change registration order, prepared snapshots, capture permissions or completion replacement. Keep necessary owner metadata valid through its last admitted use. |

For an existing `p <- f()` destination, p's slot owner and its target owner can differ. Growth of the slot owner may move the reference cell without moving the selected target. Growth of the target owner may move the selected target without changing the cell. Neither event permits reloading a rebound p and selecting a different target. Conversely, `p = f()` retains the binding slot and writes a new admitted reference into it. This distinction must survive infix, explicit operator-call and aliased-method forms.

Readonly target access, function/procedure kind and register promotion are not by themselves proofs that an owner cannot grow during a call: another admitted capability may allocate there. A possible compiler organization tracks which owners an operation may relocate, or conservatively refreshes the needed contexts after uncertain calls. Such internal facts do not add a user-visible effect system or make physical addresses specialization keys.

### Backing growth, object movement and owner replacement

| Event | Semantic owner / object identity | What references require |
| --- | --- | --- |
| Lexical fragment growth preserving offsets | Same owner and existing targets | Resolve retained locations through current owner metadata; no per-edge target rewrite. |
| Ordinary region cleanup-holder transfer | Same region while its actual lifetime continues | Preserve existing admitted views under H-263, independent of the consumed holder name. |
| Consuming region `resize` | Replacement owner and retired input | Reject subsequent old-owner views; obtain fresh views from the owning result. |
| Container expansion, compaction or pool reuse that changes object locations inside an owner | Not established by lexical fragment growth | A separate container/identity/borrow contract must preserve or invalidate references appropriately. Offsets alone do not grant address-stable vector growth or arbitrary object relocation. |

[Reference identity](#reference-identity-and-the-is-operator) supplies the actual-owner/target-locator criterion and language key support for memoization. Domain entity IDs remain a library concern. Keys follow the same selected target across backing growth, without promising continuity across incompatible object reuse, compaction or owner replacement. No generation table, exposed raw-offset API or runtime borrow registry follows.

## Lexical ADTs as part of the complete model

Lexical and intrinsic regional graphs encode same-owner fields using their backing’s `ptr_bits`. An ordinary temporary can borrow a target under a different owner when its callable and lifetime contract permits that view.

H-478 selects **one nominal ADT** across its eligible regional and lexical placements. H-563 forbids callable-view values in regions; anonymous syntax or a lexical representation cannot waive that restriction. D-22’s return-only structural result proposal maps outputs to independent lexical variables; it does not introduce another ADT category or relax these stored-edge rules. H-567/H-568 makes storage eligibility independent of whole-payload transfer: only pure bits admit that operation, and CoD has no C++ object copying/moving model. An otherwise admissible pointer-bearing ADT may use either placement under the same owner/access/initialization rules, with the actual placement supplying layout and addressing evidence. Business declarations, conformance and semantic methods are shared. The compiler must adapt admitted field/view operations automatically. The seed compiler (planned `e-wrks/cod-seed`) constructs fixed lexical products with same-owner ref and ptr fields. The seed accepts finite required-reference components built through ordinary first bindings and proved ready before publication. Named direct calls can borrow those products, inspect acyclic field paths and return a whole view across a recursive edge. Ordinary calls can rebind embedded slots under their same-owner contract and publish the updated selection on normal and exceptional completion. Prepared defer with a changing embedded selection, overlap with unproved owner equality, recursive interior access beyond the expanded projection, staging the first required edge in cleanup, growable lexical backing and regional placement remain implementation gaps. Concrete layout, ABI and complete proof coverage retain their separate design boundaries. Layout equality is neither required nor sufficient for nominal equality; pointers encoded as integers remain non-bits.

The seed can return the selected whole view in this example from an admitted lexical allocation.

```text
data Node { value:u64, ptr next:Node }
proc next_of(n:Node in O) -> ptr Node in O where {owner O} {
    return n.next;
}
```

The parameter binding may live in the callee while its Node lives in a different owner. Resolve that object through the admitted inter-owner view, then interpret its field using the object's layout and owner. Read `next` at the width selected for the actual graph, using that owner’s base. The returned view preserves O and nullability without reading its target, and is adapted to the caller's receiving storage. One implementation strategy specializes known layouts; another shares code with retained layout evidence. Neither requires a semantic type or native body per owner instance.

| Construction / field form | Integrated requirement |
| --- | --- |
| Direct bits/val field | Initialize its typed payload in the containing owner's storage. Preserve numeric validity, including D-16 nonzero denominators; no blanket zero initialization. |
| Nullable ptr field | Establish its fixed owner even when null; later rebinding may connect initialized same-owner nodes. Define null and valid-offset encodings without conflating a slot locator with a null reference. |
| Required ref field | Prove an initialized non-null same-owner target before a readable completed object is published. A cycle of required refs does not become constructible merely because offsets support cycles. |
| Same nominal ADT in lexical or regional storage | Choose layout/access from actual placement evidence, retaining method/type identity and owner rules. Do not infer placement from the scope of the temporary variable holding a view. |
| Nested inline payload / product / sum / array | Direct bits constituents retain their category. Admit additional reference-bearing inline layouts only with explicit field, alignment, active-alternative and array policies; ordinary lexical ADTs do not imply arbitrary recursive by-value graphs. |
| Pointer to an outer scope or region | Ordinary lexical bindings retain their existing permission and inter-owner interpretation. A pointer field inside a new lexical ADT remains subject to H-203 same-owner rules; H-478 does not turn it into a cross-owner view record. |

A [first-field self-reference](#first-field-self-reference) uses the target’s positive offset.

[Owner-qualified construction](#owner-qualified-construction) supplies the common `make T in O` permission for caller-owned as well as current-scope storage. A helper with owner O may allocate there; const owner O cannot, even when the helper may edit existing writable targets. Callee-local allocation cannot stand in for caller-owned graph nodes. The underlying allocation/representation dispatch still needs to satisfy the actual owner's policy and admitted placement.

Lexical payloads proved unable to enter the graph can use registers or fixed stack storage when all alias and call paths preserve their targets. A generic operation that lacks those proofs needs a compatible materialized representation. One source ADT therefore need not imply one native allocation strategy.

### Consequences of one nominal ADT

The following source consequences follow H-478 and the existing owner, field, dispatch and operation contracts; they require no additional language mechanism or repeated choice of the storage model.

| Surface | Selected consequence | Limit retained |
| --- | --- | --- |
| Type identity and conformance | Node denotes the same nominal data type in both placements; generic T and nominal assertions retain that identity. | Complete view types still carry owner, access, mode and nullability. Same nominal identity does not equate distinct owners or storage layouts. |
| Semantic method selection | Use the same declarations and ordinary type/constraint rules for either placement. Layout-dependent native access is an implementation choice beneath the selected method. | Placement is not a new implicit overload dimension or public NodeLex/NodeRegion type. Existing explicit owner/capability constraints still apply. |
| Construction | `make Node in O` uses the actual selected owner and its allocation access/path. Both direct bits fields and same-owner reference slots belong to that owner. | Const owner cannot allocate. A callee's own scope is not a substitute for the requested caller owner; construction does not grant resource ownership. With no contextual destination, ordinary `make` selects the current full scope for lexically eligible data. An explicit `in here` selects that same owner. |
| Field access and slot aliases | Decode using the containing object's placement, even when the local name or alias lives elsewhere. Preserve a selected slot's encoding when forwarding it. | Never infer target layout from the scope of the receiving variable or reinterpret offset words as independent bits. |
| Reference assignment and view transport | Preserve logical target/owner and encode for the destination view/slot. The compiler retains or shares sufficient layout/owner evidence across calls and returns. | Same-owner checks remain; an identical native integer is not an interchangeable reference representation. |
| Bits transfer | Read/write admitted direct bits fields using their ordinary type/conversion rules. Their enclosing ADT may itself be non-bits. | No whole-object byte copy, padding copy, new numeric conversion or fraction validity assumption. |
| Lifetimes and completion | Lexical objects live until their actual full scope ends; region objects retain their region lifetime. Results, defers, failures and cleanup preserve the selected targets. | No escaping callee-local graph, implicit promotion to a region, extension of owner lifetime or rollback of published effects. |
| Storage optimization | Registers/stack may replace materialized lexical storage when the complete observable contract is preserved; growable storage resolves through its current owner information. | Preserve target lifetime and every observable owner relation. |
| Captures, TLS and intrinsic resources | Existing D-10/D-15/D-18 eligibility and region-backed symbolic-object requirements continue. | Lexical ADT availability grants no lexical-cell capture, inline TLS graph, intrinsic owning field or runtime self-capture timing policy. |

A target view into a regional Node remains regional when passed through a lexical slot; a target view into a lexical Node remains lexical when called through an owner-generic signature. The semantic method needs each target's actual layout, not one global layout guessed from the nominal type. Known layouts may use direct code; genuinely varying admitted layouts carry sufficient shared evidence. Retain different actual type/layout facts within one owner as needed: owner-base sharing is not proof that every object in that owner has one type/layout. Neither one native body per owner nor a universal per-pointer descriptor is required.

H-478 changes placement eligibility, not the bits predicate. Adding ptr/ref fields still invalidates bits-only uses, ordinary independent-value copying, bits TLS and relevant generic constraints even when lexical allocation is admitted. Nested reference-bearing inline products, sum payload encodings and array strides need their own admitted layouts; no recursive by-value object or automatic non-bits return copying follows. Unsupported combinations receive diagnostics until their representation and proof coverage exist.

### Construction, growth and field provenance

```cod
data Node { value:u64, ptr next:Node }
ref local = make Node in here { value <- 1u64; next = null; };
ref regional = make Node in r { value <- 2u64; next = null; };
# null receives its owner from the containing field's declared contract.
local.next = regional; # Reject: same nominal Node, different target owners.
```

Readonly access remains transitive through the selected fields; changing representation cannot upgrade it. A previously initialized nullable edge may be rebound to an initialized same-owner Node. Required ref fields retain the initialization-flow contract and cannot publish a readable completed object before its obligations are proved. Source ordering, exceptional completion and allowed allocation/publication effects remain unchanged. This does not introduce a group allocation checkpoint or forward data binding.

Lexical backing growth preserves all existing object/field locators and logical identities. Later resolution uses the current base; a nested call allocating in O cannot leave stale raw addresses for a pending read, write, return or deferred operand. A field's slot owner remains the containing object's owner. Offsets are not reinterpreted using an unrelated caller/callee scope merely because its variable holds the view. Region remapping retains zero per-edge repair; consuming resize remains a replacement-owner event that invalidates old views.

<a id="known-first-field-self-reference-quirk"></a>
### First-field self-reference

For a catalog record at byte 24, writing the record to its first nullable pointer field stores 24. Reading it returns the same record. Clearing the field stores zero. No padding field or per-object marker is needed.

### Composed acceptance and engineering sequence

The source contract is settled for the scope above; readiness is checked by composed evidence, not by the existence of a local offset struct.

1. Check one nominal Node and its conformance through both placements, a common owner-generic reader/constructor, and calls where binding scope differs from target owner. Keep owner/access qualifiers and reject cross-owner fields and local escapes.
2. Cover direct bits, nullable edges, aliases and same-owner cycles within admitted initialization rules.
3. Exercise allocation/backing changes during argument preparation, field writes, returned views and cleanup, preserving selected places and shared actual-owner metadata. Preserve region relocation and consuming resize boundaries.
4. Exercise library transfers across all four storage pairs, including shared nodes/cycles, source/destination growth and exceptional partial effects, without byte-copying pointer encodings or adding automatic traversal.
5. Reject unauthorized captures/TLS placement, owning fields, unproved initialization and unsupported aggregate layouts. Verify pure bits/fraction constraints and existing source behavior remain unchanged.

Use a shared semantic place/view operation for regional and lexical access, then supply concrete owner/layout resolution at lowering. Integrate aggregate construction and initialization summaries with that operation instead of introducing a second nominal type system or parallel checker. Share evidence by proven owner/layout facts; specialize access paths only when useful. The graph format fixes stored offset widths. Private descriptor layout and native code sharing remain implementation choices. Measure both memory/code costs and the complete acceptance cases before claiming overhead or coverage; no benchmark or compiler support is asserted by this document.

### Graph transfer with growing source or destination

Region-to-region, region-to-lexical, lexical-to-region and lexical-to-lexical library graph transfers therefore share one semantic interface. Each source/destination access uses its own layout evidence. Copy admitted bits, allocate admitted destination nodes, and construct destination edges under the library algorithm's existing identity/topology/publication policy. A returned view of the source cannot substitute for a new destination edge with a different owner. Mutable source/destination callbacks may grow either backing; retain logical selected places and memo identities, not native addresses. No traversal, automatic graph clone or transactional failure policy is added by the compiler's addressing adaptation.

H-206/H-208/H-351 continues to put graph policy in selected user/library `(<-)` methods. Automatic addressing means the algorithm's field operations, bits transfers and edge assignments use the correct representations; it does not provide a default graph copier.

For a topology-preserving library transfer, the conceptual work is to select source/destination policies and capabilities, establish a destination node for each admitted source identity, transfer typed bits, then connect destination references to the corresponding destination nodes. Memoization and publication order must handle sharing, cycles and required-ref initialization. An algorithm may use a different order or intentionally change topology when its contract says so. Source and destination overlap, reuse, callbacks and partial writes remain part of that contract.

A growing source invalidates address-based memo keys; a growing destination invalidates cached construction addresses. Both must retain the selected logical identities/locations across allocation. Source refs cannot be stored directly as destination edges merely because an offset is numerically representable. Existing valid allocations/publications need not roll back on later failure under H-428. A transfer to a fresh region and consuming region replacement retain their distinct cleanup rules.

The minimum coherent acceptance for lexical pointer-bearing ADTs includes construction capability, required initialization, field access, inter-owner call transport, graph transfer and final scope cleanup. An implementation may retain a diagnosed bits-only lexical subset until that coverage is delivered; it must not invent separate nominal types or accept unsound pointer-bearing cases to bridge the gap.

## Captures, TLS, native interfaces and persistence

Callable-view values and their environments require lexical-scope storage under H-563; they cannot be embedded in regional fields/arrays, including through generic or nested carriers. Existing procedure-symbol bindings select/replay lexical views under their scoped contract; they do not authorize regional storage. View construction and physical environment relocation remain dedicated D-18 mechanisms, not general non-bits object copying. D-22 tracks return-only structural result signatures, per-component destination transport and named receiving as a separate pending integration. A result signature is not an aggregate field carrier; each admitted callable output still obeys D-18.

Here bodies can use outer slots under a checked bound on their originating activation. Resolve actual owners and locators at the time of access. Relocation keeps the logical slot identity. An ordinary function value cannot carry an enclosing lexical slot.

A function entry may be shared across activations. An outlined here entry can borrow a stable activation link or equivalent owner-relative evidence. Resolve current backing before use. Only the required symbolic bindings of an installed handler are saved for replay.

TLS payload categories and effect restoration remain D-10/D-15 contracts. H-482's explicit ref/ptr symbols retain the region selected through their declared owner symbol at installation. H-561's owner-parameter form also admits lexical and ordinary regional targets without an owning-region symbol. Each installed/captured/restored reference retains its actual owner and locator, resolved against that owner's current backing; selector shadows or repeated binder spellings cannot retarget it or equate distinct owners. Shared resolution information grants no ownership or lifetime extension. Bits and admitted callable payloads retain their value behavior. TLS holds the reference, not an inline lexical graph; graph fields retain their same-owner constraints. Restoring a binding cannot revive a consumed region or ended lexical owner. D-10 owns the source acceptance and staged implementation boundary.

Scope exit must keep the state needed by remaining deferred work, prepared results and intrinsic releases valid until their last specified use. Leaving a full scope ends its owner even if backing happens to be retained or reused by an allocator. No new per-object destructor, persistent activation, detached heap lifetime or continuation-capture facility follows. Declaring storage relocatable does not by itself make a suspended execution serializable.

### Foreign interfaces adapt to CoD semantics

H-443 makes completeness and consistency of CoD’s own semantic system the priority. Foreign interfaces receive no additional language-level promise of address stability, layout compatibility, lifetime extension, pinning or allocation behavior. External language/runtime integrations adapt to CoD’s actual owner, locator, access, construction and completion rules. This boundary applies to foreign adapters; CoD-generated native calls and runtime mechanisms must implement the complete selected CoD semantics themselves.

A C borrower can retain a live owner address if the adapter supplies a stable control record outside the movable payload. At the CoD-to-C interface, the locator for CoD-managed storage is a byte offset measured from the selected target owner’s backing base. The loan supplies bounds, access and lifetime. Read the stored offset at the graph’s selected width, check presence, then account for the requested subrange. A lexical slot that points into another owner uses that other owner’s base for its target. [Offset and subrange example](NativeInterop.md#passing-a-location-to-c) Only the address representing the owner can have that stability guarantee for CoD storage across reentry. The resolved base, array header, object, field and element addresses are temporary results of resolving the selection. A slot containing an owner can itself be rebound. A numeric address reused for a later owner carries no authority from the first.

Use the resolved payload address only for immediate native work before reentry or another operation that can invalidate it. Every resumed native access uses the original live selection, including after callbacks through several other activations or after a caught growth refusal. Compiler-private address caching is valid only when observationally equivalent to that rule and invisible to the C provider. A provider API that requires a retained raw pointer to CoD-owned storage across reentry needs an adapter that changes how access is made, or a located implementation limit. Pinning, introducing a growth refusal or substituting a copy for an ordinary live alias would change CoD semantics. Native C uses an absolute pointer as its locator for native-backed ordinary references. Its virtual owner supplies the addressing convention. The original resource and active loan supply lifetime, extent and permitted access, including when two buffers share a resource. An author who selects [CRT heap placement](ConstructionAndAcquisition.md#manual-heap-placement-in-crt) assumes disposal responsibility for the fresh allocation. A provider loan keeps its existing terms. A CoD-owned location forwarded through C preserves its original CoD addressing convention. Opaque handles and explicit value conversions keep their declared native contracts.

The [generated C adapter contract](NativeInterop.md#regional-loans-across-callbacks) traces two suspended C frames reading one regional sample through distinct loans. Exercise growth that changes the base and source slot, a handled refusal, and cleanup after abrupt completion. The [typed C view](NativeInterop.md#typed-c-views-and-independent-values) identifies the owner kind and actual lender or backing along with its exposed layout. Its access contract governs field reads, writes and rebinding. Independent scalar values retain their ordinary calling convention.

### Persistence boundaries

Regional images and DBMR preserve their physical graph/storage contracts. A lexical slot locator, scope anchor or runtime callable address is not a persistent reference. A library may transfer graph data into a region using its selected schema, topology and failure rules. Optional YAML serialization, file publication, mapping permissions and durability remain separate. This review neither changes the region file layout nor introduces an automatic lexical-memory snapshot.

## Global contract and source impact

The table identifies required design integration and current source audit surfaces. It is an impact plan, not permission to activate pending mechanisms. Existing qualified behavior remains the acceptance baseline; only the named extensions remain under review.

| Contract / surface | Required integration | Boundary retained |
| --- | --- | --- |
| Native region storage (planned `e-wrks/cod-seed`) | Use the graph’s base and selected width for stored edges. Preserve provenance for temporary inter-owner loans. | Preserve range, alignment, allocator pairing and whole-image relocation. |
| [D-07 / data and layouts](DomainLanguageDesign.md) | Apply H-478's one-ADT placement contract with sufficient concrete field/sum/array evidence. | Bits eligibility, nominal type/conformance identity and SoA-related constraints; unsupported lexical layouts retain explicit diagnostics. |
| [D-14 / owners and assignment](RegionalOwnership.md) | Retain slot owner versus target owner through rebind, swaps, aliases, initializers and borrowed results. | Fixed owner, access, nullability, initialization and destination-result identity. |
| [D-22 / construction](ConstructionAndAcquisition.md) | Implement owner-qualified construction, graph publication and representation-aware initialization. | Explicit actual owner; H-438 allocation access; allowed effects and no checkpoint/rewind. |
| [D-17 / completion](ExceptionControl.md) | Keep deferred selections/results and necessary owner contexts valid across growth and cleanup. | Existing order, replacement, exact release and consuming-call boundaries. |
| [D-18 / callable values](CallableViewsAndCaptures.md) | Adapt complete environments, prepared arguments and hidden caller destinations to selected storage; audit nested coordinate systems. | Complete values, borrowed captures, existing capture permissions and caller lifetime. |
| [D-23 / scalar reception](ScalarCallResults.md), [D-24 / inferred results](CallableResultInference.md) | Transport inferred or explicit borrowed results with target/layout evidence; retain value snapshots and receiver materialization. | Result mode and inference anchors do not depend on native pointer width or allocation strategy. |
| [D-21 / native preparation](AheadOfTimeExecutionPreparation.md), [D-26 / coverage](AheadOfTimeExecutionPreparation.md#generic-and-recursive-native-coverage) | Cover each admitted layout/access path, allowing shared code or prepared specialization. Keep layout facts separate from same-T evidence. | No semantic type per layout, implementation per owner instance, runtime method registration or loss of outside-catalog behavior. |
| [D-10 / symbols](SymbolicDynamicScope.md), [D-15 / worlds](ModuleWorlds.md) | Preserve current/captured symbolic reference interpretation and owner dependencies during adaptation/restoration. | No TLS category or backing expansion, foreign-world access or retained-owner authority. |
| [D-16 / fractions](FixedWidthFractions.md), numeric preparation | Apply typed payload transfer after resolving locations; preserve validity and representation-independent units. | No fraction implementation, promotion, zero-validity or pointer-as-bits classification. |
| Seed translation data in lang_checked_program.hh (planned `e-wrks/cod-seed`). Earlier verifier representation (planned `e-wrks/cod-seed`) | Review selected slots/targets, actual owners, alias selections, available/initialized state and completion effects. Add sufficient representation facts only after the corresponding contract is qualified. | Existing proofs must not be replaced by a raw address or a runtime tag that excuses ambiguous ownership. |
| Native path: `cod/lang_llvm.hh`, `cod/runtime/cod_lang_runtime.c` | Audit `binding_slot`, `binding_address`, local construction, rebind/transfer/swap, argument/result projection, deferred records and cleanup. Their current address-based paths are not evidence of moving-frame support. | Once-only selection, ordered evaluation and correct native behavior for the current admitted subset. |
| Foreign adapters, diagnostics and tooling | Document adapter representation/access/lifetime limits and unsupported shapes; display semantic owner/target identity across relocation. | H-443 requires adaptation to CoD semantics without extra stable-address/pinning promises or changed ordinary growth. No implicit raw-pointer cast, general foreign ABI or persistent stack snapshot. |
