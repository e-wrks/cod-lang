# Container interfaces and collection implementations

<a id="collections-and-builtin-containers"></a>

Design revision 70 · 2026-12-30 · Source design draft


## First edition scope

A catalog reader needs three different answers about A, F, B, F. The packing slip visits all four occurrences. A dictionary tally returns two for F. A sorted set visits A, B, F once each. These observable differences determine the interface required by each caller. A plotter reading independent samples can accept any implementation of `series`, including a strided view. [Container interfaces and collection implementations](../spec/libraries/Collections.md#container-interfaces-and-collection-implementations) · [Collection operation contracts](../spec/libraries/Collections.md#collection-operations)

The tally operations have different access requirements. In a map owned by `O`, a writable lookup can yield `ptr V in O`, while a readonly lookup yields `ptr const V in O`. The lookup key is read under its own actual owner. Probing grants no write access to it. Creating an entry needs storage in the map owner, and the bundled dictionary compares keys when hashes collide. For sets, membership probes borrow the supplied key. Inserted keys live under the set’s owner, and traversal lends them readonly. Deque pushes likewise need the destination owner's allocation permission. Pop needs structural write access and no fresh allocation.

The `UInt32` default applies to the public axis of `array[E]` and `vector[E]`. The tally and checklist take a key of type `K`. Deque callers select the front or back by operation name. A named array declares its own index type, and `len` counts members independently of any key or position type. [Static array literals](#static-array-literals)

The growable vector remains the bundled sequence for append, logical length and indexed access under its existing element-mode and instance-bound reuser contract. Growth prepares replacement backing and publishes it on success. The catalog and plotting interfaces leave the backing strategy to each implementation. [Vector workload and publication](ReuseImplementationPlan.md)

Consider the packing station that pops order A and still reads it after queuing B. The deque can reuse A’s detached link for B because A’s item slot remains in the deque owner. An inline item in the recycled link would let the push overwrite the caller’s A. Preparing the slot and link before attaching either keeps a failed push from changing the queue. [Deque and vector storage contracts](../spec/libraries/Collections.md#detached-deque-items-and-vector-slot-loans)

The compiler’s visit vector has a different caller. Suppose visit `id` holds the byte 19 and the vector is full. The caller wants that original byte for a comparison after appending another visit and updating the first one.

```cod
val saved:UInt8 <- visits[id]
visits.append(0:UInt8)
visits[id] <- 31:UInt8
```

The copy still reads 19 and a fresh indexed read gives 31. The append can replace the entire cell array. Retaining a loan into the old array would give the caller no valid way to read the new slot. A vector of references can likewise replace its array of reference slots while the independently live targets stay where their references lead. [Visit-vector workload at extraction](https://github.com/e-wrks/cod-seed/blob/fe0349bf6b8a064f78b091189b6d092d75cfe042/workloads/level-2/vector-index-storage.cod#L10-L31)

Separate list, queue and stack representations would duplicate operations already served here. The editor needs an occurrence's position in a pinned revision. A stable handle across unrelated edits or constant-time splicing would need another consumer. Call-scoped variadic packs support their declared item modes and ordered forwarding, with their existing call lifetime. They acquire no independent storage or structural mutation API. Matrix shapes, slicing rules and origins belong to the defining library. The dedicated exception batch retains its owning handoff. This edition introduces no general collection of independently owned elements. The telemetry example motivates a codec-specific experiment, with no additional bundled type.

### Storage for allocating collections

Prefer `func` for the ordinary operations of bundled in-memory collections, including mutations through a writable receiver. A [procedural Reuse policy](SymbolicDynamicScope.md#reuse-operations-in-functions) can serve these methods.

Implement each bundled collection that acquires storage with its placement-selected Reuse manager from its first delivery. Use its fixed `reuser` reference for the initial and replacement backing, entries and nodes that the collection itself acquires. In the destination collection’s methods, use `make … by self.reuser` or the equivalent through the destination receiver. Submit storage eligible for retirement to that same manager under the collection’s loan and publication rules. A fixed-storage view over an existing plotting column has no acquisition or retirement to perform. [Managed construction](ConstructionAndAcquisition.md#managed-backing-construction)

When memory pressure is low, the caller may supply intrinsic `noreuse` as the collection’s placement-selected policy. Supplying that value requires no manager construction or registration. The same collection code then obtains fresh storage from the actual owner. A shallow handoff to this policy retains no extent and allocates no retirement record. When reclamation is valuable, the caller can select a manager that retains and supplies suitable offers. Implementing a collection includes the manager operations its first allocation shapes need. [Reuse delivery plan](ReuseImplementationPlan.md)

For the catalog tally and checklist, `dict` and `hash_set` acquire both entries and bucket arrays this way. Rebuilding the index prepares the replacement and any fallible handoff bookkeeping before publication, then submits the old bucket array once. This shallow offer leaves a value slot borrowed from an independently allocated entry live. Removing a member alone cannot establish that storage still serving a permitted loan is eligible for reuse. The same distinction applies to a detached deque item and to nodes in the tree-based collections. [Container pointer results](CollectionsAndBuiltinContainers.md)

## Collection vocabulary

A **bundled collection implementation** ships with CoD as ordinary library code. A **container interface** publishes a set of bodyless method declarations for the operations its callers can rely on. Each declaration specifies its inputs, result, owner and access obligations, and maximum callable kind. A bundled module, another library or an application can provide an implementation. The booter’s declaration-demand traversal pushes pending definitions onto a deque and pops them as it works. Its public import is `using "containers/deque" deque`. The linked implementation can use ordinary CoD links and owner-scoped allocation. [Compiler caller at extraction](https://github.com/e-wrks/cod-seed/blob/fe0349bf6b8a064f78b091189b6d092d75cfe042/booter/cod/semantics/DeclarationDemand.cod#L295-L317)

Use **builtin** for forms whose semantics CoD defines directly, such as the one-dimensional named array. A bundled collection may use that array or a general language facility such as `raw` storage. A [bundled package](../docs/Glossary.md#intrinsic-builtin-and-bundled) is a replaceable default. Its presence implies neither pre-import into a module nor a particular implementation of the underlying storage. [Language-defined forms](#language-defined-forms-used-by-collections)

### Public names

Choose the vocabulary a caller recognizes at the point of use. The bundled growable sequence is `vector` and the double-ended queue is `deque`. Membership consumers select `set` or `sorted_set`. Their bundled implementations are `hash_set` and `tree_set`. The keyed interfaces are `map` and `sorted_map`. Their bundled implementations are the insertion-ordered `dict` and the key-sorted `tree_map`. The plotting interface is `series`. A caller can select the CoD `vector` and a Julia-facing `Vector` in the same module. Clients select `vector` from `containers/vector` independently of the manager chosen at placement. `containers/maybe` defines the tagged optional `Maybe` with alternatives `Just` and `Nothing`. Select the native array as `CArray`, the Julia array as `Array`, and use the intrinsic `array` for a CoD array. FIFO and LIFO callers use the two ends of `deque`. Matrix and tensor vocabulary belongs to the providing library. Array vocabulary (planned julia.cod repository) · [Collection inventory](#first-edition-scope)

### Filesystem paths

The bundled path library gives three different roles public names. An `FsRoot` denotes a filesystem root as reached in a host namespace, for example the POSIX namespace root, a selected mounted filesystem at `/mnt/data`, a Windows drive root such as `C:\`, or a UNC share root. An ordinary package directory is a `FullPath` and works as the left operand of a join. Recognizing the initial `/` in an absolute spelling needs no OS query. Establishing that an interior directory is a mount point requires mount information from the host. On Windows, `C:out` depends on the drive’s working directory and cannot supply a fully qualified path by itself. [Windows path syntax](https://learn.microsoft.com/en-us/windows/win32/fileio/naming-a-file#fully-qualified-vs-relative-paths)

A `SubPath` is a sequence of relative components. A `FullPath` has a root and a path from it and can name a destination that has yet to be created. The closed sum `PathComponent` describes the result of parsing one whole component. Its three valid alternatives are `CurrentDir` for `.`, `ParentDir` for `..`, and `PathName` carrying the spelling of a name such as `.cod`. The two navigation alternatives have no payload. The fourth alternative retains [invalid input](#parsing-and-using-a-path-component). These spellings are recognized inside filesystem paths. CoD field selection and range expressions retain their grammar. [Sum constructors](DomainLanguageDesign.md#named-sum-constructors)

The ordinary `/` overload concatenates relative components in written order. A root or full path followed by a subpath gives a full path. Two subpaths compose to a subpath. Join is I/O-free. Keep `link/../out` intact so a symlink named `link` can select a different parent during resolution. Preserve a final directory requirement such as `file/.`; resolving it can fail if `file` is a regular file. The current directory in a `CurrentDir` step is the directory reached so far in this path. A bounded view can borrow spelling from its live inputs, or a caller can render a chain once into scratch. A retained path needs backing that covers its lifetime. CoD text and the native pathname boundary follow the [UTF-8 and interior-NUL rules](Utf8Strings.md#operating-system-paths). [Slash family](ScalarUnitsAndIndexTypes.md#eager-arithmetic-and-fixed-operators)

The procedure member `full.canonicalize()` resolves an existing target and returns its canonical absolute spelling as an immutable `FullPath` in the caller’s full lexical scope. Missing targets, denied lookup and other OS resolution failures raise checked `IOException`. Allocation follows the ordinary storage failure rules. Joining a path to pass to a publisher needs no successful lookup of the future destination. [Host path queries](ModuleWorlds.md#host-environment-and-paths)

**Parent at a selected root.** The path module supplies the bits value symbol `@fs_root_parent` of enum type `RootParentMode`. The library supplies `FollowHost` as its ordinary default binding before a query needs it. A caller can install a scoped override with, for example, `effect @fs_root_parent <- StayAtRoot`. `canonicalize` reads the active mode for this invocation. The pure join needs no binding. [Scoped value symbols](SymbolicDynamicScope.md#declaring-a-bits-value-symbol)

For a mounted `/mnt/data`, following its host parent can reach `/mnt/out`. Clamping the same step to the selected root looks up `/mnt/data/out`. [All root traversal modes](../spec/libraries/Paths.md#root-traversal)

Apply the mode when resolving a parent step at the actual selected root, including a step reached through symlink resolution. For a host root whose parent is itself, no crossing occurs. Ordinary parent steps elsewhere follow the host. This option governs upward traversal at that root. A symlink can independently select another target. If lookup reaches a different root, the returned full path names the resolved target in the host namespace. A resolved spelling describes the successful query at the time it ran. [Linux mount traversal](https://docs.kernel.org/filesystems/path-lookup.html)

#### Parsing and using a path component

The [path and component types](../spec/libraries/Paths.md#path-and-component-types) enumerate every parse outcome. The bundled free function `os/path.parse_component(text)` takes a readonly `String` and returns an immutable `PathComponent` in the full lexical scope of the call. Parsing performs no I/O. Every component spelling has a normal result, including empty text and text containing U+0000. A caller may retain, match, forward or display any of the four alternatives after reusing the input scratch. Both `PathName` and `InvalidPathComponent` retain the original spelling for that lifetime. Allocation follows the ordinary storage failure rules. [CoD text and OS paths](Utf8Strings.md#operating-system-paths)

`InvalidPathComponent { spelling, reason, byte_offset }` exposes three readonly fields. `spelling` is the complete original `String`. `reason` identifies the violated component rule. `byte_offset` is a zero-based `UInt64` position in the original UTF-8 encoding. On POSIX the reasons are `EmptyComponent`, `ContainsSeparator` for `/`, and `ContainsNul` for U+0000. Empty input reports position zero, where a component was expected. For nonempty input the first offending byte in written order determines the reason and position.

The bundled free function `subpath(component)` takes a readonly `PathComponent` and forms a single relative step. It returns an immutable `SubPath` in the caller’s full lexical scope. The result remains usable after the input owner ends. `CurrentDir` contributes `.`, `ParentDir` contributes `..`, and `PathName` contributes its spelling unchanged. For example, the package probe can form `project / subpath(parse_component(".cod"))`. Both forming the step and joining it are I/O-free.

The first operation that requires a usable path step raises the library’s checked `InvalidPathComponentException` for the invalid alternative. Thus `subpath(component)` declares `throws InvalidPathComponentException` and raises it before publishing a result or looking up a path. The exception retains the spelling, reason and position under ordinary exception ownership. Its diagnostic identifies the attempted operation, describes the violated rule, gives the byte offset and quotes the spelling with control characters escaped. For example, `parse_component("图/out")` returns `InvalidPathComponent` with reason `ContainsSeparator` and offset 3. Attempting to use `parse_component("a\0b")` as a step reports the NUL at byte 1 and displays the trailing `b`. A caller can inspect either result without triggering the exception. Once a valid `SubPath` is formed, the existing join and lookup contracts apply. [Exception object owners](ExceptionControl.md#exception-object-owners-and-release)

## Workloads for the collection design

Design the interfaces alongside their bundled and application-provided implementations. For each candidate, identify a consumer, a call it needs to make, and an observable result that distinguishes two plausible contracts. The table identifies the distinguishing workloads for the edition. The operations and collection implementations are recorded above.

| Interface or collection | Consumer and distinguishing observation |
| --- | --- |
| Ordered occurrences, growable sequence, list | The fulfillment catalog puts foldout F between plates A and B and can include F twice. The packing list must preserve both positions. For an editorial correction, move just the second occurrence. Determine whether editing needs a stable occurrence reference or whether a position and revision suffice before adding a list-specific operation. A growable collection must preserve the published prefix on failed growth. [Catalog workload](https://github.com/e-wrks/dsds/blob/main/docs/BuildingADatabaseServiceInCoD.md#1-publish-the-catalog-that-both-readers-need) |
| Set, keyed map, optional lookup | For that edition the distinct-sheet report lists F once, and a packing tally maps F to two copies. Looking up an absent sheet must be distinguishable from a stored count of zero. Releasing the input containing the spelling must leave an inserted map key intact. Use the case to separate membership, enumeration order and key/value access. [Catalog workload](https://github.com/e-wrks/dsds/blob/main/docs/BuildingADatabaseServiceInCoD.md#1-publish-the-catalog-that-both-readers-need) · [Map keys](#interned-map-keys-and-iteration) |
| FIFO queue, LIFO stack, deque | A packing station accepts ready orders A then B and takes A first. The booter's declaration walk pushes discovered definitions and pops the most recent first. Check which end each caller needs and retain an already popped item across the next push. These can be different interfaces backed by one deque. [Detached pop](CollectionsAndBuiltinContainers.md) |
| Indexed storage, one-dimensional builtin array | Keep catalog availability counts in a named array indexed by sheet row. Reading the last row succeeds. An edition row with the same underlying integer is the wrong domain. A checked out-of-range write leaves the old counts intact. Work out writable access and bounds separately from growth. [Typed subscript requirements](ScalarUnitsAndIndexTypes.md#the-requirement) |
| Readable `series`, slice/view | Two figures consume the same three logical samples, once through a contiguous column and once through a strided row view. Selecting the first visible point in the filtered figure must identify original row B, value 21, in both. This exercises logical order, index translation and the live owner without requiring contiguous data from every series. Linked figures (planned BUI library repository) |
| Traversal and fold, call-scoped variadic packs | A packing report totals a sequence of sheet occurrences, counts both foldouts and returns its seed for an empty edition. A report writer forwarding zero or several selected column names must preserve argument order and the receiving modes. Decide which read operations a pack can share under its call lifetime. [Fold](#fold-and-array-access) · [Pack forwarding](SymbolicDynamicScope.md#runtime-array-expansion-and-one-variadic-parameter) |

**Workload criterion for this edition.** For each candidate, identify the actual caller, what it must accomplish, and what the simplest existing operation fails to deliver. Keep the narrower solution when it serves the business need. Omitting an interface is a valid outcome. A worked example that merely exercises a proposed API does not establish demand for it.

For cleanup failures the dedicated [exception aggregate](ExceptionControl.md#region-and-members-of-unhandleddefererror) already retains the payloads and traces for reporting or individual extraction. Its independently owned members justify that specific custody contract. The packing, reporting and plotting callers above all work without generalizing it.

### First interface review: the fulfillment catalog

Take edition E42 with sheet occurrences A, F, B, F in packing order. Fulfillment and editorial open the same revision read-only under distinct owners. A reservation needs quantities by sheet key, while an editor preparing the next revision may move just the second F. [Source workload](https://github.com/e-wrks/dsds/blob/main/docs/BuildingADatabaseServiceInCoD.md#1-publish-the-catalog-that-both-readers-need)

| Caller | Smallest operation that serves it | Observation |
| --- | --- | --- |
| Packing slip | Traverse occurrences in order. | Emit A, F, B, F. The same sheet key can occur at two positions. |
| Stock reservation | Look up and update a count for each key in writable scratch. | The tally is A → 1, F → 2, B → 1. A lookup for absent K yields null. A stored zero is a present value. |
| Distinct-sheet report | Where a `dict` tally exists, enumerate its keys. An editorial reader preparing the first-seen sheet checklist without quantities can build a `hash_set` directly. | Both emit A, F, B, in order of first appearance. |
| Editor | Address the occurrence by its position in the pinned revision. | Moving the last F to the front gives F, A, F, B. Identifying it only by sheet key would also match the earlier F. |

For the two read-only openings, resolve an occurrence through its own catalog owner. Count by sheet key across openings. A pointer to a sheet in the fulfillment opening cannot stand in for a pointer in the editorial opening. The tally stores its key under the existing [map key contract](#interned-map-keys-and-iteration). Enumeration lends a const key even where the count is writable.

An editor traverses edition E42 in catalog revision 17, builds revision 18 separately, then publishes the completed replacement. At zero-based position 3 in revision 17 a reader still finds the second F, even when revision 18 puts it first. A failed build leaves revision 17 published. An old reader finishes against its own live opening. Retire the old backing when the application's reader and owner contract allows it. A manager bound at placement governs eligible private storage. Publishing revision 18 or replacing the manager root grants no permission to recycle storage promised to a revision 17 reader.

Here `slip` supplies occurrences, `seen` and `tally` are writable under their respective owners. `lookup` selects the value slot once. The existing-value branch publishes a new count without changing key order.

```cod
slip.visit() (position, sheet) => {
    seen.add(sheet):void
    case tally.lookup(sheet) of {
        null -> { tally.put(sheet, 1) }
        ref count -> { count <-:+ 1 }
    }
}
tally.visit() (sheet, count) => { write_quantity(sheet, count) }
```

Preparing a new dictionary entry completes the key transfer, value initialization and any growth needed before publishing membership or an order position. Failure leaves earlier entries, their order and successful caller effects intact. Updating an existing entry keeps its selected value slot. Removing an absent key returns false. Removing a present key ends membership. Existing loans keep their ordinary owner, type and access rules. A client needing the count it saw before an update copies it. The same prepare-before-publication rule applies to set insertion.

### Maps and dictionaries

`map[K,V]` is a nominal abstract type family. The bundled data type family `dict[K,V]` explicitly conforms to it. A stock reservation can take any map implementation satisfying `M <: map[K,V]` and ask for a quantity by key. It uses the ordinary `lookup`, `put`, `remove`, `len` and `visit` operations under the actual owner and access permissions. A miss yields null. A hit borrows the stored value under the map’s owner, and iteration lends a const key for each entry. The abstract contract leaves the traversal order to the concrete map. [Explicit nominal conformance](DomainLanguageDesign.md#type-families-and-member-types)

The stock reader selects only the vocabulary it uses. The code that builds the tally also uses a concrete dictionary. These selections can appear in different modules.

```cod
# Stock reader
using "containers/interfaces" map
```

```cod
# Tally builder
using "containers/dict" dict
```

In an interpretation that includes the dictionary’s `lookup` method, the reader finds the stored count of two for F. An independent inventory map declares conformance and defines the public lookup member on its own receiver. An external adapter needs an eligible import of the receiver type it extends. [Public module contracts](../spec/libraries/Collections.md#public-modules)

The map interface declares a bodyless `proc` member for lookup. Its receiver supplies the map and its argument supplies the key. The bundled dictionary supplies a `func` method. An inventory map may supply a `proc` method that records the read through `@audit`. In the catalog tally, both must return the stored count for F and null for a missing sheet, preserving the value-slot loan and receiver access. A procedure receiving either map can call the shared declaration. A function can use it when all possible selected targets at its call are functions.

A report using the mixed family carries `@audit` even when its argument is a known dictionary. A command that installs `@audit` before calling the report satisfies that requirement. Calling the same report before that installation fails the entry check unless an earlier binding already covers the call. With supply established, the dictionary lookup reads the count without recording an event. The inventory method records one event. A client of the bundled-only view can read the dictionary without that binding. [Call-path binding checks](SymbolicDynamicScope.md#call-path-binding-checks)

The packing report builds its first-seen tally in a `dict`. A stock reservation taking a `map` view of that dictionary can borrow a quantity by key. Passing the dictionary through the abstract view preserves its actual iteration order.

Length distinguishes callable kind from the abstraction’s ceiling. After inserting A, F, B and updating F, a function taking the concrete dictionary can read `stock.len()` and obtain 3. An inventory map counting the rows visible to the active transaction can implement the same declared member as a procedure. A report procedure reads that transaction’s count. A function that could reach this implementation rejects at the call. To check family priority, explicitly select a community free `len` that returns a distinguishable value: `stock.len()` must still reach the member, while `len(stock)` reaches the selected free family. Without that selection the bare call has no binding. Run the lookup, put and length cases also through a separately selected independent map implementation. [Bodyless member declaration and migration](../spec/libraries/Collections.md#container-interfaces-and-collection-implementations)

### Collection membership

The catalog can ask `sheet in seen` through a readonly `set[K]` and `sheet not in tally` through a readonly `map[K,V]`. Both use the collection’s Boolean `collection.contains(key)` operation. Set membership uses the set’s member equality. Map membership asks whether lookup would find a value slot for that key. A recorded quantity of zero and a present slot holding null both count as hits. A missing key is a miss. A collection can answer from its index without loading the value. [Lookup results](CollectionsAndBuiltinContainers.md)

For either spelling, evaluate the key, then the collection, and pass those prepared operands to the selected membership method. A failing key skips collection evaluation. A failing collection skips the membership call. The negative spelling complements the one successful Boolean result. In the catalog, removing F changes both membership answers on the next query, regardless of the collection’s traversal order. [Expression grammar and evaluation](SymbolicDynamicScope.md#collection-membership-operators)

### Key-sorted maps

`type sorted_map[K,V] <: map[K,V]` declares the nominal abstract family for callers that require key-ordered visits. The bundled concrete `tree_map[K,V]` stores entries in a search tree and explicitly conforms to `sorted_map[K,V]`. A report accepting the abstraction can use any conforming sorted map. Both views retain the ordinary map rules for lookup, membership, value-slot loans and access. The key order must distinguish the same keys as map equality so that updating an equal key still updates one entry. [Abstract types and data declarations](DomainLanguageDesign.md#abstract-types-and-data-declarations)

Insert the catalog keys A, F, B, F, counting each occurrence. Through a `map` view, both maps return two for F. The `dict` visits A, F, B. With ascending spelling, a `sorted_map` view of the `tree_map` visits A, B, F. After removing and reinserting A, the dictionary visits F, B, A and the tree visits A, B, F. This distinguishes first insertion from key order even after a membership change.

### Set families

`set[K]` is a nominal abstract type family for membership. Its `visit` exposes each member once, in the concrete set’s traversal order. `type sorted_set[K] <: set[K]` adds a key-order guarantee. The bundled concrete `hash_set[K]` conforms to `set[K]`, uses a hash index, and preserves insertion order. The bundled concrete `tree_set[K]` conforms to `sorted_set[K]` and uses a search tree. Its key ordering agrees with membership equality. Both obey the same owner, access and publication rules. [Key-sorted maps](#key-sorted-maps)

In the catalog checklist, add A, F, B, F. The second addition of F returns false and both sets have three members. The hash set visits A, F, B. With ascending spelling the tree set visits A, B, F. After removing and reinserting A, the hash set visits F, B, A and the tree set visits A, B, F. Passing either through a `set` view preserves the concrete set’s traversal order.

<a id="insertion-ordered-map-and-set"></a>
<a id="insertion-ordered-dict-and-set"></a>

### Insertion-ordered dictionary and hash set

The [bundled dictionary](#interned-map-keys-and-iteration) and `hash_set` guarantee insertion order. A successful insertion of a new key or member appends it. Updating an equal map key or adding an equal set member again preserves its first position. Deletion removes that position. Reinsertion appends at the end. Rehashing preserves the visible order. A membership query consumes only equality and hashing.

For the catalog, add A, F, B, F. Both the dictionary’s keys and the hash set iterate A, F, B. The tally for F is two. Remove F, then insert F again: both iterate A, B, F. Exercise distinct keys with identical hashes and a growth that rebuilds the index between insertions. A failed insertion must preserve every previously published member and its position. The editorial checklist can store keys alone. The packing report can enumerate its existing tally.

**What Python established.** Python 3.7 guaranteed insertion order for `dict`. Its builtin `set` remains unordered. CPython 3.6 separately reported that its compact dict used 20–25% less memory than the 3.5 implementation. The 2017 discussion also compared a prototype `OrderedDict` built on the compact dict with the existing `OrderedDict`: the prototype used about half the memory and iterated about twice as fast. Construction improved, while `move_to_end` and comparison were slower. These figures have different baselines. [Python 3.7 decision](https://docs.python.org/3/whatsnew/3.7.html#summary-release-highlights) · [Python set contract](https://docs.python.org/3/library/stdtypes.html#set-types-set-frozenset) · [CPython 3.6 memory result](https://docs.python.org/3/whatsnew/3.6.html#new-dict-implementation) · [Prototype results and decision](https://mail.python.org/pipermail/python-dev/2017-December/151283.html)

**Which properties could transfer to CoD?** CPython’s combined table separates small sparse hash indices from entries appended in insertion order. A probe follows an index to an entry. Iteration walks the entries, skipping deleted positions, so it can avoid both empty hash buckets and a separate link per entry. In ordinary CoD the same arrangement could support expected constant-time lookup and amortized constant-time insertion in the number of entries, given well-distributed hashes, bounded load and fixed-cost key operations. Interning a variable-length key has its own hash, comparison and transfer costs. A set can omit the value field altogether. [CPython 3.7 table layout and order](https://github.com/python/cpython/blob/v3.7.17/Objects/dictobject.c#L17-L93) · [Original layout proposal](https://mail.python.org/pipermail/python-dev/2012-December/123028.html)

The choice for CoD turns on what storage the caller can already observe. A map lookup can lend its live value slot. One candidate keeps such slots in stable owner-backed storage and puts relocatable locators in the insertion-order entries. Rebuilding the hash index or compacting the order entries then preserves the selected slot. The locator and its extra access consume some of the space and locality savings. A set returning only membership can use a denser key-only layout where its iteration loans permit it. Consider a comparison with a table with a doubly linked insertion order. The links cost space and add traversal indirection, but an already located entry can be unlinked without leaving a hole in the iteration order.

The catalog tally is mostly inserts and updates followed by a full scan. That workload favors compact indices and sequential iteration. With frequent deletion and reinsertion, holes increase the number of entries scanned per live member. Compaction and growth can also leave old backing in the region. When a choice between map layouts needs measurements, compare these layouts on the same input and ownership contract: lookup and full-report time, bytes per live key, and peak owner storage including old backing. Include a held value slot through growth and a failed insertion. Python’s percentages supply historical evidence. CoD throughput and memory savings remain unmeasured.

<a id="open-question-about-slot-initialization"></a>

### Slot initialization in the StringTable

The compiler's StringTable needs room for new spellings while lookup may expose only fully initialized entries. Consider the next unused directory slot. Interning can select it as a destination, initialize the entry and then publish its ID. If preparation fails before publication, earlier IDs still resolve and lookup cannot expose the unfinished slot. The directory can reserve capacity without initializing every entry at creation. [Initialized prefixes](https://github.com/e-wrks/cod-seed/blob/main/design/CompilerStorage.md#publish-initialized-prefixes)

The field declaration is `raw ref entries:StringEntries`. The named array remains `array StringEntries[StringId]:StringEntry`, so another binding can hold a ready-filled array of the same type. Once the directory field is bound, `table.entries.size` gives its capacity. `table.entries[id]` and its inline fields remain raw. A lookup can use the published prefix to justify one explicit assertion:

```cod
export func string_span(table:const StringTable in G, id:StringId, span:StringSpan in S)
    -> bool ∀[const owner G, owner S] {
    if ((id:UInt64) >= table.count) return false
    ref entry = table.entries[id] : ref const StringEntry in G
    span.first <- entry.first
    span.past <- entry.past
    return true
}
```

Growth can allocate `make StringEntries(capacity, raw) in G`. Initialize replacement slots for the published entries before rebinding the field. Preserve the raw view through the local binding and the imported field signature. A failed growth leaves the earlier IDs readable. The unused suffix needs no fill.

An intern hit returns the existing ID and may leave the next raw slot untouched. On a miss, the table completes the entry and directory slot before extending the published prefix. A later lookup checks the ID against that prefix. The table author can then explicitly assert the selected slot’s readiness and expose an ordinary readonly entry. The assertion depends on every publishing path maintaining the prefix invariant. If a path publishes an unfinished slot and lookup asserts its readiness, that assertion has undefined behavior. [Raw places and explicit readiness assertions](ConstructionAndAcquisition.md#raw-places-and-explicit-readiness-assertions)

### Candidate for type family specialization

A metrics exporter gives a concrete use for different element operations. In OpenTelemetry a histogram data point includes both `bucket_counts` (repeated unsigned counts) and `exemplars` (repeated messages). The C++ Protobuf API for a repeated number takes its value on append. For a repeated message it can create a new element and return a mutable pointer for the caller to populate. No null element is required by either operation. [OpenTelemetry histogram schema](https://github.com/open-telemetry/opentelemetry-proto/blob/9bff3f876f1eac8ea1171789acb50032260f6a49/opentelemetry/proto/metrics/v1/metrics.proto#L483-L505) · [Repeated numeric fields](https://protobuf.dev/reference/cpp/cpp-generated/#repeatednumeric) · [Repeated message fields](https://protobuf.dev/reference/cpp/cpp-generated/#repeatedmessage)

A CoD codec could model the first operation with value slots and the second with required references to report-owned entries. A repeated-field family could share length and ordering while giving the two groups distinct construction APIs. This is a candidate library design. Protobuf itself uses distinct C++ container types. The first edition leaves that choice to the codec. An ordinary count sequence and an exemplar builder already serve these two callers. Encoding a nested message alone does not require a CoD reference element.

The fulfillment catalog demonstrates ordered occurrences, membership and tallying. The plotting workload demonstrates reading a contiguous column and a strided view through `series`. Both already have useful interfaces without selecting field layouts by element mode. The nullable measurement column in the language discussion is a syntax illustration. The planned growable vector exercises [backing growth and Reuse](ReuseImplementationPlan.md); none of these example API shapes is a prerequisite for delivering it.


## Public hash result

The [Hashable](../spec/libraries/Collections.md#hashable-keys) member `key.hash()` returns `UInt64` on every target. A hash-based collection may use fewer bits for its bucket index or cached fingerprint. Colliding hashes require key equality to distinguish entries. The width decision leaves the hash algorithm and any cross-version persistence guarantee to their own contracts.

### Equality from a comparison

A scanner has already selected a natural order for its labels. A duplicate check only needs to know whether two labels match. Requiring it to accept a comparator would exclude clients that have equality alone. The helper can ask for [`Eq[T]`](../spec/libraries/Ordering.md#same-type-equality) and use the caller's choice.

```cod
using "cod/operators" { Eq, (==) }

export func different(a:const T in L, b:const T in R) -> bool
    ∀[T, Eq[T], const owner L, const owner R] {
    return a != b
}
```

With only a function implementation of `Comparable[Label]` available, `different` is false for `EQ` and true for `LT` or `GT`. Supply operands from separate owners. Observe each operand once in written order, then one comparison. If the comparison departs, keep the previous result. With an explicit equality that agrees on the answer, only equality should run. A procedure-only equality must fail at this function demand even if a function comparison is available.

The comparison needs an independent way to decide `EQ`. For example, a shipment label whose identity is its numeric code can compare those codes. The integer equality used here has its own implementation.

```cod
import "ordering" Comparable
using "ordering" Ordering {..}

export data Label { code:UInt32 }

export knowhow Comparable[Label] {
    export func cmp(a:const Label in L, b:const Label in R) -> Ordering
        ∀[const owner L, const owner R] {
        if (a.code < b.code) return LT;
        if (a.code == b.code) return EQ;
        return GT
    }
}
```

Select the published `Comparable` head and pass labels with codes 2 and 3, 3 and 3, then 4 and 3 to `different`. Expect true, false and true. Calling `a == b` inside this `cmp` would depend on the very equality being derived. The [key contract](../spec/libraries/Collections.md#selecting-key-operations) separately requires a compatible hash when using Label in a hash index.

## Interned map keys and iteration

The bundled `dict[K,V]` interns each distinct key in its own storage. Construction selects `Eq[K]` across actual owners and an owner-independent `.hash()` returning `UInt64`. Equal keys must have equal hashes. When a comparison supplies equality, a probe tests only for `EQ`. The comparison never changes iteration order.

A successful first insertion stores the supplied key payload and appends an entry. Pure bits keys use ordinary bits transfer. For a key containing references, the applicable graph transfer constructs the stored key and its required data under the dictionary’s owner. Lookup and update can probe with a temporary key from another owner. Once insertion succeeds, ending the input loan or changing the caller’s original data leaves the stored key intact. A failed key transfer publishes no new entry or iteration position. [Bits and graph transfer](CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)

An equal-key update replaces only the value and keeps the original key payload and position. Deletion removes that position. A later successful insertion appends a new entry using the key supplied then. Iteration always provides const access to the stored key, including through its selected fields. A writable iteration interface may yield writable access to the value alongside that const key. The key continues to compare and hash consistently while stored.

For the packing slip, let sheet keys compare by spelling. Both occurrences of `"F"` in `["A", "F", "B", "F"]` compare equal whether the compiler shares their static text or stores each separately. Visiting the four occurrences gives the tally and checklist three keys in order A, F, B. The F count is two. The tally and checklist each store a new key under their own owner. A lookup may borrow the static key directly. [Static literal identity](RegionalOwnership.md#static-literal-owner) · [Text storage and transfer](Utf8Strings.md#storage-and-transfer-policies)

The [bin-code example](#one-spelling-two-key-types) shows how to keep the original spelling even when the collection treats two spellings as equal.

For `type SheetRow =: UInt32` with inherited `Hashable` and `Eq[SheetRow]`, write `7:SheetRow in seen` to find a checklist member and `7:SheetRow not in tally` to test for a missing tally key. Use `tally.lookup(7:SheetRow)` when the caller needs the value slot. A bare `7` cannot supply either branded key. A tally declared with `UInt32` keys can accept the same bare numeral. Both key types retain the public `UInt64` hash result. [Numeric brands](ScalarUnitsAndIndexTypes.md#numeric-and-opaque-brands)

### Parentheses around the checklist

Suppose the checklist contains row 7. In `val found <- 7:SheetRow in(seen)`, adding parentheses around `seen` preserves the question the caller asked. The [word operator rule](../spec/Source.md#a-grouped-operand-or-a-separate-call) gives `found` the Boolean value true. If the author instead writes `val row <- 7:SheetRow; in(seen)`, the binding holds the row key and the next statement invokes a routine named `in`.

Inferring a statement break before `in` could silently run that routine just because the author grouped the collection. Requiring parentheses around the entire test would burden the ordinary membership check. A semicolon states the separate call directly. The same distinction protects short-circuiting in `val keep <- enabled and(check())`.

For CoD², establish both the value bound and which calls run. With a routine named `in` that records visits, the membership test must leave the visit count unchanged. The separated call must add one visit. Replacing the space before the word with a line break must preserve each reading. [Decision and compiler evidence](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8210327151)

### One spelling, two key types

The [warehouse scanner](../docs/IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code) feeds an exact audit dictionary and a stock dictionary that ignores ASCII letter case. Both receive the original scan. A transparent synonym of String would give both keys the same identity. A separate hash function could change the bucket while leaving the equality test unchanged. A record with a spelling field could express the domain but would require a separate object and a transfer rule for its field. A [nominal brand](../spec/Storage.md#string-backed-brands) lets the scanner lend one immutable String under either interpretation. No new backing is needed to probe.

The packing slip uses the original spelling. `type AsciiBinCode =: String` lets `str(key)` keep that spelling without a second renderer. An opaque brand would require the author to supply rendering or project `key:String`. The selected String view also provides `Hashable`. Its byte-sensitive hash can distinguish spellings that the stock dictionary must merge. Replace it on the brand and supply `Eq[AsciiBinCode]` with the same folding policy. Exact `Eq[String]` remains available for the audit dictionary. Select the enriched `Eq` head when building the index. Test a consistent pair and a deliberate collision. A [key law violation](../spec/libraries/Collections.md#selecting-key-operations) has no prescribed lookup result.

The application owns the folding rule. Here are the two helpers used in `bin.cod`, written against the [bootstrap text storage operations](../spec/BuiltinModules.md#choosing-standard-receiver-members). They treat bytes outside ASCII A–Z literally. Thus `"A\0X"` matches `"a\0x"` and differs from `"a\0y"`. The two spellings `"Ä"` and `"ä"` remain distinct. A product needing Unicode case folding would have to specify its own folding and normalization policy.

```cod
# ascii_keys.cod
using "std:text-storage" { utf8_size, utf8_byte }

func fold_ascii(byte:UInt8) -> UInt64 {
    val n <- byte:UInt64
    if (n >= 65 && n <= 90) return n + 32;
    return n
}

export func equal_codes(a:const String in L, b:const String in R) -> bool
    ∀[const owner L, const owner R] {
    val size <- utf8_size(a)
    if (size != utf8_size(b)) return false;
    for (i in 0:UInt64 .. size) {
        if (fold_ascii(utf8_byte(a, i)) != fold_ascii(utf8_byte(b, i))) return false
    };
    return true
}

export func code_hash(key:const String in S) -> UInt64 ∀[const owner S] {
    val h <- 0:UInt64
    for (i in 0:UInt64 .. utf8_size(key)) {
        h <- (h * 131 + fold_ascii(utf8_byte(key, i)) + 1) % 72057594037927936:UInt64
    };
    return h
}
```

Each step starts below 2⁵⁶, so multiplying by 131 and adding at most 256 fits in `UInt64`. The example preserves byte order in the calculation. The [public contract](../spec/libraries/Collections.md#hashable-keys) leaves the algorithm open. For a collision control, use `(h + fold_ascii(utf8_byte(key, i))) % 256:UInt64` instead. Then `"A1"` and `"1A"` both hash to 146 and must occupy distinct entries.

| Scan | Exact audit dictionary | Stock dictionary |
| --- | --- | --- |
| Insert A1 → 1 and B2 → 2 | A1 → 1, B2 → 2 | A1 → 1, B2 → 2 |
| Put a1 → 3 | A1 → 1, B2 → 2, a1 → 3 | A1 → 3, B2 → 2 |
| Remove A1 and put a1 → 4 | B2 → 2, a1 → 4 | B2 → 2, a1 → 4 |

Pass the live stock dictionary to a module with a different equality interpretation. The receiver still finds the first entry for `"a1"` after the second step. Selecting its local equality on each call could turn an update into another insertion. Keep the [selected key operations](../spec/libraries/Collections.md#selecting-key-operations) through the handoff. Test a renamed re-export, an independently owned probe after the scanner closes and a lookup after the dictionary backing moves. Failed key preparation or index growth must preserve the two entries and their positions. The corresponding hash set keeps the first spelling and returns false for the second addition of that bin.

## One cursor for a direct loop

In [CommitNotice.register](https://github.com/e-wrks/cod-effects/blob/61565fe63ad3257947abc0a9c816c441b680ffa6/papers/examples/CommitNotice.cod#L52-L71), the factory needs a name. It has no use for the index. The [direct loop](../spec/Iteration.md#direct-iteration-over-an-iterable) makes the registration order visible.

```cod
for (name in ["Jo", "Lin"]) {
    on_commit(tx, make_callback(log, name))
}
```

The array supplies two readonly String loans. The factory constructs each retained name in G and gives each notice a separate selection before commit. With two copies of `"Jo"` there are still two registrations. With `String[]` there are none. The [shared selection](https://github.com/e-wrks/cod-effects/blob/61565fe63ad3257947abc0a9c816c441b680ffa6/papers/examples/CommitNotice.cod#L73-L82) deliberately makes both callbacks consult the same slot at commit. A different loop spelling cannot give that slot two independent histories.

[CoD v0.7.2](https://github.com/e-wrks/cod-lang/blob/v0.7.2/spec/libraries/Collections.md#iterables-and-zipped-traversal) already used a lexical cursor for Rune arrays and a synchronous handoff for `zip`. [Decision #134](https://github.com/e-wrks/cod-lang/issues/134) generalizes the [array cursor](../spec/libraries/Collections.md#array-iteration) and lets a loop use one iterable directly. A literal-only expansion would leave a bound array behind. A separate array-only loop would duplicate traversal rules and leave independently authored iterables out. One input needs neither a new public generator nor an additional `zip` overload.

**CoD² proof candidate.** Compare a direct loop with reading successive slots of the once-selected array. Given two writable bits cells holding 17 and 29, change the first to 42 and the second to 59 during the first visit. The first received value stays 17 and the next is 59. This distinguishes a writable alias from a value and detects an eager snapshot of the whole array. Rebinding the original array variable or moving the backing preserves the selected input. With an independently authored cursor that records advances, `break` on the first item must leave the advance count at zero. A bare `continue` must advance once.

<a id="builtin-containers-and-related-forms"></a>

## Language-defined forms used by collections

CoD’s only builtin array is one-dimensional. A named regional array declares one index domain and one element type. Libraries and applications define higher-dimensional arrays, including each axis’s origin (zero, one or a custom origin), how coordinates select elements, and whether slicing copies elements or borrows a view. The bundled native interop vocabulary is explicitly selected as `CArray`. The `julia.cod` library can export `Array`. Library-defined arrays and the native C boundary (planned julia.cod repository) · Stepped subscripts (planned julia.cod repository)

<a id="builtin-array-size"></a>
**Builtin array size.** In the factory branch of [CommitNotice.register](https://github.com/e-wrks/cod-effects/blob/6d9ae469bfec8721bd0255b9188e3796dc0f1645/papers/examples/CommitNotice.cod#L67-L79), the array supplies both the names and the limit. The caller can now use the same index throughout the loop.

```cod
const ref names = ["Jo", "Lin"]
for (i in 0 .. names.size) {
    recipient = lookup(book, names[i])
    on_commit(tx, make_callback(recipient))
}
```

The [array size](../spec/libraries/Collections.md#array-size-and-index-type) and [range coordinate](../spec/Iteration.md#array-indices-in-a-range) are both `UInt32`. The factory still prepares the selected Person for retention in the transaction's owner. Traversing the indices grants no permission to retain an element loan.

[CoD v0.7.2](https://github.com/e-wrks/cod-lang/blob/v0.7.2/spec/libraries/Collections.md#collection-operations) gave every array a `UInt64` count. With that upper bound, `names[i:UInt32]` required an assertion on each use. A separate traversal of indices could preserve all 2³² slots, but would leave the type mismatch for other uses of the count. [Decision #132](https://github.com/e-wrks/cod-lang/issues/132) gives up one slot so the exclusive stop always fits. A branded count carries the same domain as its indices. Use an explicit conversion when a caller needs the underlying integer.

**CoD² proof candidate.** For every admitted count N, the half-open range from zero to N visits each valid index once, in order. At zero there is no first item. At the largest count the final advance reaches N exactly. Admitting one more element on a `UInt32` axis and truncating the count would make a full array appear empty.

The readonly virtual member counts slots, independently of the byte extent and any occupied prefix. A [typed raw array](ConstructionAndAcquisition.md#raw-places-and-explicit-readiness-assertions) exposes the count as soon as its shape is established. A collection can widen that count for its ordinary length method.

```cod
array Samples[UInt32]:UInt32

export const func Samples.len() -> UInt64 {
    return self.size:UInt64
}
```

A telemetry batch may have sixteen sample slots and three occupied readings. In that state `batch.samples.size` is 16 and a visible `batch.len()` method can return 3. An empty array’s size is zero. Algorithms using `xs.len()` follow ordinary method lookup. Library-defined arrays can use [computed field accessors](DomainLanguageDesign.md#receivers-in-field-accessors-and-member-methods) for dimensions.

| Form | Element and owner model | Design and source status |
| --- | --- | --- |
| Named regional array, e.g. `array Rates[UInt32(Neuron)]:Float32` | The declaration fixes the index domain and element type. An allocated array has a runtime length and an actual region owner. A view of an addressable element depends on that owner. | A runtime length alone implies no insertion, removal or growth operations. [Element loans](https://github.com/e-wrks/cod-seed/blob/main/design/OwnerRelativeReferences.md#implementation-map) |
| `UnhandledDeferError.exceptions` | Language-defined ordered exception batch with one independently owning `exception` holder per residual error. The aggregate owns the collection. Each element owns its own region. | Use `visit`, `take_at` and `drain` as specified for the dedicated exception batch. Each successful removal transfers the selected member’s owner. [Exception contract](ExceptionControl.md#region-and-members-of-unhandleddefererror) |
| Variadic parameter `rest:T...` | A call supplies one logical pack. The element passing mode and owner constraints come from the parameter. | D-10 owns argument expansion and forwarding. An array can supply the pack through `values...`. Pack indexing or expansion grants no structural mutation of the source. [Runtime-array expansion](SymbolicDynamicScope.md#runtime-array-expansion-and-one-variadic-parameter) |

The [first edition](#first-edition-scope) assigns these operations to bundled and application-defined collections. The implementation can use the general operations available to other CoD libraries. [Regional storage and library policy](RegionalOwnership.md#intrinsic-region-ownership-versus-intra-region-library-policy)

### Static array literals

The intrinsic type `array[E, I]` names a one-dimensional array with element type `E` and index domain `I`. Writing `array[E]` supplies `UInt32` for `I`. Equal canonical arguments identify the same intrinsic member across modules. Independently declared named arrays retain their nominal identities and declared axes. A `UInt32` axis permits at most 2³² − 1 elements, subject also to the backing’s byte limit. Even an empty literal has the [size type of its axis](#builtin-array-size). The index type imposes no graph-pointer width.

The [renderer](https://github.com/e-wrks/cod/blob/6bd485ad955eed7f3497d56764912e1ebdb6393d/examples/render/Report.cod#L53-L59) passes 22 bytes to `diagnose`. Its last line ends in `13,10,` before the closing bracket. Adding a byte on the next line should leave that line intact. In the [entry review](https://github.com/e-wrks/cod/pull/141), removing just seven such commas let the production reader finish four more example projects. Restricting this convenience to calls or to multiline literals would make punctuation depend on the caller or on line wrapping. [Decision #180](https://github.com/e-wrks/cod-lang/issues/180) extends the [common list rule](../spec/Source.md#comma-separated-lists) to every comma-separated list.

A CoD² specification proof should show that adding the optional comma preserves the ordered operands at every nesting depth. For example, `m[[r, c,],]` passes one two-element array and `m[r, c,]` passes two coordinates. In `m[r,,c]` a coordinate is missing. Recovery must preserve that position and report the error.

For a command-line spelling, `Rune["--run"]` has five scalar elements. A prefix matcher can count the matching pairs from `zip(argument, spelling)` and compare the count with `spelling.size`. A shorter argument never completes the expected prefix. [Static Rune arrays](../spec/Source.md#static-rune-arrays) · [Zipped traversal](../spec/libraries/Collections.md#iterables-and-zipped-traversal)

A manifest can keep signed adjustments under its own row domain:

```cod
type SheetRow =: UInt32
type EditionRow =: UInt32
default Int32, Int64

const ref adjustments:const array[Int64, SheetRow] in static = [3, -2, 5]
val adjustment <- adjustments[1:SheetRow]
```

The indexed read returns `-2`. The size is `3:SheetRow`, so `0:SheetRow .. adjustments.size` covers all three rows. An `EditionRow` or a bare `1` cannot select that slot. A literal can be written `E[v, …]` with an explicit element type or `[v, …]` with inferred elements. `Int64[3, -2, 5]` supplies `Int64` and uses the receiving intrinsic array’s index domain when independently established, or `UInt32` otherwise. A written type `array[Int64]` has already selected `UInt32`. Two otherwise equally applicable overloads with different branded axes leave a bare literal ambiguous. A typed binding as above supplies the missing choice. Existing type application and value indexing keep their grammar. [Bracket grouping](DomainLanguageDesign.md#brackets-in-generic-type-heads)

Literal elements must be image-constructible constants. Evaluating the expression selects the readonly array in the [static owner](RegionalOwnership.md#static-literal-owner). `[3, read_port()]` cannot perform a runtime call as part of a literal. A foldable runtime operation gains no static lifetime from optimization. Runtime array construction uses its ordinary owner and initialization contract. A source form for a runtime element list in a selected owner is outside this decision. `["draft", "posted"]` can infer `String` elements with text and array in the same static owner. In `E[]` the count is zero and the readonly array is present. Bare `[]` requires independent element-type evidence. The [empty variadic expansion](SymbolicDynamicScope.md#runtime-array-expansion-and-one-variadic-parameter) keeps its contextual call rule.

Infer one element type for the whole list. Use the explicit element type, the selected formal or receiving type, and the constraints supplied by already typed elements. An established type must accept each element under ordinary compatibility, including the [explicit numeric brand rule](ScalarUnitsAndIndexTypes.md#numeric-and-opaque-brands). With `default Int32, Int64` at the written site, `[3, -2, 5]` selects `Int32` and `[3, 2147483648]` selects `Int64` in either element order. `[3, 5:UInt8]` selects `UInt8`. Defaults apply jointly to the remaining unresolved numerals after other inference. They cannot choose between equally applicable overloads or invent an element type for an empty list. [Numeric literal typing](NumericLiterals.md#overload-resolution-before-literal-typing)

For a calibration manifest, one generic literal `[16777217.0:P]` can return `const array[Float64, SheetRow] in static`. With `P = Float32` the assertion rounds to 16777216 and widening preserves it. With `P = Float64` the element is 16777217. Both calls must read their own value, in either compilation or call order. At `[1.0:P]` both calls read exactly 1.0. Their references may compare either way with `is`. The same freedom applies to present empty arrays and distinct sites with equal elements. Where element or array equality is available its ordinary semantics apply. [Static storage and sharing](RegionalOwnership.md#static-literal-owner)

The library family `vector[E, I = UInt32]` uses the same parameter order. `vector[E]` names exactly `vector[E, UInt32]`. With `vector[E, SheetRow]` the index operand of its public indexed operations takes `SheetRow`. Logical counts and private backing indices can use a wider representation. The public read checks the logical length before selecting a backing cell. The library uses a [quoted option guard](TypeLevelProgramming.md#selecting-ordinary-statements-with-an-option) to include that check by default. The seed and booter always include the ordinary logical check. In a production build that omits the guard, the caller is responsible for staying within the vector’s logical range. A vector remains a constructed collection with its selected owner and captured reuser. Creating a static array literal does not construct a mutable vector.

## Fold and array access

An ordinary library `fold` takes a synchronous `here` step as its first parameter. A half-open range overload can be written entirely in CoD.

```cod
func fold(here step(acc:UInt64, item:UInt64) -> UInt64,
          first:UInt64, past:UInt64, seed:UInt64) -> UInt64 {
    val acc <- seed;
    for (i in first .. past) { acc <- step(acc, i); };
    return acc;
}

val total <- fold(0:UInt64, 4:UInt64, 10:UInt64) (acc, i) => { acc + i };
val empty <- fold(4:UInt64, 4:UInt64, 10:UInt64) (acc, i) => { acc + i };
```

The results are 16 and 10. The written bounds and seed are evaluated once in that order. An empty input performs no step and still type-checks the supplied body. The step result must satisfy the accumulator contract, including applicable lossless conversions and owner/access evidence for a borrowed accumulator. An overload accepting a compatible producer visits in that producer’s order and honors its feedback contract. A single-brace step can `continue value` to deliver the next accumulator, `break value` to complete the fold call or `return value` from its lexical supplier. A double-brace callback has its own return target. All exits retain the applicable cleanup obligations.

For a writable `array Counts[UInt32]:UInt64` in a live owner, the builtin selection in `ref cell = counts[i]` borrows that element. After `counts[i] <- 9:UInt64`, `cell` reads 9. In contrast, `val saved <- counts[i]` retains the bits read at reception. A readonly array supplies at most a readonly view. Preserve bounds checks, nominal index domains and once-only evaluation. An indexed read with a by-value result grants no borrow of the element’s storage. A packed collection can provide indexed value transfer without exposing a borrow of its internal storage. A library needing a specifically named borrow can publish an ordinary function returning `ref T in O`. A visible `len` method for the array can return `counts.size`.

## Multidimensional subscript overloads

For a library or application receiver, `m[1, 2]` makes one indexed read with two typed operands. Ordinary overload resolution determines the method that interprets those coordinates. Consider two dense receivers, each with two rows and three columns, whose six backing elements in storage order are 10, 11, 12, 13, 14 and 15. With zero-based axes and row-major layout, `m[1, 2]` reads 15 at element offset 5. With one-based axes and column-major layout, the same expression reads 12 at offset 2. Each method defines its coordinate-to-offset mapping. A borrowed result retains its backing owner and permitted access.

After a collection receiver, commas inside brackets separate positional arguments to **one** indexing operation. For a two-axis matrix, `m[r, c]` supplies two arguments. `m[[r, c]]` supplies one array argument when `r` and `c` can form a static literal and a matching overload accepts it. Scalar indices keep their ordinary argument types. A range or slice is one argument, irrespective of its length. Both keep the endpoint policy and supplied coordinates. An explicit `/+` or `/-` selects a slice and preserves its effective typed step. An axis-relative slice records which endpoints need the receiving axis. A library can inspect those values at the call without receiving an enumerated list, byte offsets or fabricated first/last coordinates. No public tuple, allocation or physical selector layout is required.

### Indexing terminology

**Indexing** (下标访问) covers the three bracket operations. Name the operation when explaining which method wins or why the call fails.

In a sheet update, `m[rows, c] <- value` selects `([]<-)(m, value, rows, c)`. [All bracket operations and their operand order](../spec/libraries/Collections.md#indexed-storage-and-traversal)

An **indexed read method** implements `([])`. Its declared result determines whether the caller receives a value or can borrow a place. Reserve *field getter* and *field setter* for named field accessors such as a computed `x.size`.

A method that rejects a coordinate can raise `IndexOutOfBoundsError(index, bounds)` with the public interval or fully bounded slice for that axis. A window onto a sheet can therefore report its first and last exposed row while the backing sheet is larger. The zero-based vector can use `IndexOutOfBoundsError(index, length)`. [Logical index bounds](ExceptionControl.md#logical-index-bounds)

For `m[1 ..= 6 /+ 2, 3]` the indexed read method receives a bounded slice with start 1, written inclusive bound 6 and step 2, followed by the scalar 3. Its last visited row is 5. For `m[.. /- 1, 3]` the first selector has two absent bounds and an explicit step of −1. Selection distinguishes a scalar, a range and a slice. Slice field types distinguish bounded and axis-relative forms. The actual numbers and endpoint policy are available to the selected body. The [literal type contract](RangedForAndGenerators.md#concrete-types-of-range-and-slice-literals) gives both selectors concrete ADT identities before overload resolution.

`m[r][c]` performs two lookups and may have a different meaning. Each lookup follows the [receiver, abstract-default and free-family order](#abstract-defaults-and-free-indexing-operators). Within the applicable level, ordinary arity, parameter modes and specificity govern selection. For example, indexed read methods taking two scalars or a range and a scalar can return an element and a column selection respectively. A rank mismatch with no applicable method is a normal call error. One composite index explicitly passed in brackets remains one argument. Scalar indices, a full-axis selector (`..`), and omitted ends (`lo ..`, `.. hi`, `.. /- 1`) stay distinguishable. The library supplies an omitted bound from the corresponding axis and direction. Copies, borrowed views, bounds policy, result rank and memory strides follow the selected operation.

Prepare the receiver first, then each selector left to right, then any written RHS. Complete each argument's evaluation and required conversions before the next. A failure during preparation skips subsequent operands and method entry. The selected method binds the prepared RHS immediately after the receiver, leaving a final index pack available. Thus `m[next_row(), next_col()] <- produce()` evaluates both selectors before `produce()`. The explicitly written call `([]<-)(m, produce(), next_row(), next_col())` prepares its actuals in its own written order. An explicit expansion in `m[axes...] <- value` supplies the index pack, including at a length for which a fixed indexed value transfer method exists. Unitless integers still bind integer formals directly. A pack mixing integers and selectors needs an element contract that admits both. Any check performed inside a user-defined indexed value transfer runs at its ordinary point after argument preparation. Preserve the established destination-before-RHS checks of the builtin indexed transfer. The result, mutation and allowed access follow the chosen operation, including its owner and cleanup obligations.

### Receiver families for indexing

A nominal collection type carries separate families for `([])` (read), `([]<-)` (value transfer) and `([]=)` (reference binding) wherever it provides those operations. The family’s identity is the receiver type and operation. Its visible methods belong to the module interpretation selected at the call site. A type synonym retains the original family. The builtin array operations keep their existing representation, bounds and ownership contracts.

An OO head such as `func Dense.([]<-)(value:Int64, idxs:Int64...) -> void` adds an indexed value transfer method for writable `Dense`. The receiver binds the usual fixed `self` with its actual owner. A library that explicitly imports the receiver type can publish an adapter adding a two-axis method to that same family. Consumers that select the extended type view see both methods. Another module can keep the original view. Family membership requires a binding to the receiver and permission to contribute. A coincidentally visible free operator spelling by itself supplies neither. The OO head makes the receiver explicit, including in an adapter. Bracket expressions keep the argument preparation order above. [OO receivers](DomainLanguageDesign.md#how-receiver-dispatch-works) · [Module publication](ModuleWorlds.md#merging-type-owned-method-families)

Suppose `Dense` and `Sparse` both declare conformance to `Matrix`. Each defines its own variadic indexed value transfer for integer indices. A selected adapter adds a fixed `(value, row, col)` method for `Dense`. In a generic writer whose receiver is declared as writable `Matrix`, the same two source calls have these outcomes:

| Expression in the generic body | Actual `Dense` | Actual `Sparse` |
| --- | --- | --- |
| `m[row, col] <- value` | Fixed `Dense.([]<-)` from the adapter | Variadic `Sparse.([]<-)` |
| `m[axes...] <- value`, with the same two indices | Variadic `Dense.([]<-)` | Variadic `Sparse.([]<-)` |

One receiver's variadic method never competes with another receiver's variadic method. Within the chosen family, ordinary tuple specificity and the explicit pack rule apply. Its methods may specialize an index type, a selector pattern or the value. An ambiguous concrete choice needs resolution in that family. Within a given arity group, an applicable concrete method takes priority. A shape missing on the concrete receiver can use an [abstract default or a free operator](#abstract-defaults-and-free-indexing-operators). An invocation failure propagates through ordinary cleanup. A read-only receiver keeps its access when its concrete type becomes known.

A caller can pass or forward a `Matrix` view without a cast or a user-written type switch. Its declared conformance and the selected world determine which concrete types the call can admit. Ahead-of-time compilation checks coverage of each demanded call, including its result, access, ownership and effects. When the compiler can prove which method wins, method selection permits a direct call. Otherwise it preserves the receiver and operand evidence needed for method dispatch at runtime. A shared generic body can execute both rows of the table. A call known to use `Dense.([]<-)` needs that family’s incoming effects. When several receiver types or call shapes remain reachable, cover every family the call can reach, including an abstract or free fallback. Apply the pre-2.0 incoming-symbol rule to each selected family. Concrete type evidence can rule out an entire receiver family. Each remaining family contributes its full incoming set, including requirements of sibling overloads. [Family-wide incoming effects](SymbolicDynamicScope.md#family-wide-effect-requirements-before-20) [AOT coverage](AheadOfTimeExecutionPreparation.md#actual-type-dispatch-and-wpo-coverage)

Verify the same actual through concrete and abstract formals, both receiver types through one call site, and two module views with and without the adapter. In the original view the direct two-axis `Dense` call reaches its variadic body. A reachable type with no permitted implementation for the demanded write must fail coverage, and an unused conformer outside the admitted call need not supply it.

#### Abstract defaults and free indexing operators

See [Indexing selection and bounds](../spec/libraries/Collections.md#bounds-and-indexed-destinations).

For each bracket operation, ordinary indexing first considers applicable fixed methods, including those using declared defaults. If that group is empty it considers variadic methods. Within each group, use the following family order:

1. The actual concrete receiver’s OO family.
2. Visible OO defaults on abstractions to which that receiver has declared conformance, including inherited abstractions. Conformance makes an applicable default available automatically. A concrete author can specialize a fixed default by supplying a matching fixed method.
3. The unprefixed free operator family for that operation, resolved by ordinary name lookup in the call’s selected module interpretation.

Within each group, family priority precedes comparison of refinements across levels. For example, a free method that explicitly names `Dense` and the exact index type still yields to an applicable `Matrix` default. Within a level use the established applicability and unique-most-specific rules, including nominal conformance, access, units and typed patterns. The same inherited definition reached twice counts once. If two unrelated abstractions offer equally good defaults for the same arguments, a call reaching those defaults is ambiguous even if the free family has an exact match. A concrete implementation for that shape can resolve it.

Suppose `Dense` declares conformance to `Matrix` and supplies a two-index value transfer method. `Matrix` supplies a one-index default that translates a linear index into a row and column and calls the two-index operation. A library can also author methods in an unprefixed family, for example with the head `func ([]<-)(m:Dense in O, value:Int64, i:Int64) -> void ∀[const owner O]`. It can define a local free callable or explicitly import a free family to extend it. This declaration contributes to that free family. An OO head such as `func Dense.([]<-)(…)` contributes to the receiver family under its own extension grant. The free family follows ordinary aliases, shadowing and visibility in the selected world. Another package’s private or unselected family is outside lookup.

| Write to an actual `Dense`, also when passed as `Matrix` | Selected implementation |
| --- | --- |
| `m[row, col] <- v` | The concrete two-index value transfer. |
| `m[i] <- v`, with both the `Matrix` default and the exact free method above | The one-index `Matrix` default. Its delegated two-index write reaches `Dense`. |
| `m[label] <- v`, with a nominal label accepted only by a visible free method | The free indexed value transfer for the label. Without that family the demanded call lacks coverage. |

The written call form determines eligibility at every level. If `Dense` supplies only a variadic indexed value transfer for the call, a fixed abstract or visible free method can win. For `m[axes...] <- v`, only variadic implementations participate. A fixed concrete method therefore leaves room for an applicable variadic abstract default, then a visible free variadic implementation if the OO levels lack one. The one-variadic limit remains per family. [Fixed and expanded calls](SymbolicDynamicScope.md#runtime-array-expansion-and-one-variadic-parameter)

This ordering selects one implementation. Ambiguity at the winning level, a missing required effect, a failed argument conversion, a bounds failure or a throw from the selected body do not trigger another attempt. Use the same prepared receiver and argument values. Both bracket notation and the corresponding explicit indexing operator call keep their established written evaluation orders. Explicit `intrinsic` indexing retains its existing builtin contract. Check the three calls above in two worlds with different free-family visibility, explicit pack selection through a missing OO shape, and a throwing default with a free indexed value transfer whose observable write must be skipped.

#### Fixed-arity OO indexed reads

For an ordinary indexed read, prefer an applicable fixed method over a variadic one. A declared default can fill an omitted fixed slot. This applies across the concrete receiver, its storage ancestors and its declared abstractions. A fixed method still needs compatible index types and receiver access. Explicit expansion `g[axes...]` selects a variadic method even for a single element.

Suppose `ChildGrid extends BaseGrid` and declares conformance to `Matrix`. The method `const func Matrix.([])(i:Int64) -> Int64 { 2 }` supplies the one-index default. Compare two alternative definitions of the pack method:

| Pack method in the example | `g[7]` on an actual `ChildGrid` | `g[7, 8]` |
| --- | --- | --- |
| A. `const func BaseGrid.([])(axes:Int64...) -> Int64 { 1 }` | 2 | 1 |
| B. `const func ChildGrid.([])(axes:Int64...) -> Int64 { 1 }` | 2 | 1 |

A visible free one-index method returning 3 leaves A and B at 2. In C, remove the `Matrix` method from B. The child still offers its pack, and the free method now handles `g[7]` and returns 3. A free fixed method taking `row:Int64, col:Int64 { 0 }` also returns 3 for this call when it replaces the free one-index method. The default fills the column after selection. Writing `g[axes...]` for an actual one-element pack reaches the child’s variadic method and returns 1 in all three cases.

### Unitless and unit-bearing axes

Builtin integer axes accept representable unitless numerals and ranges. A matrix overload taking the numeric brands `SheetRow` and `EditionRow` accepts `grid[1:SheetRow, 2:EditionRow]`. With that overload alone, `grid[1, 2]` and swapped brands are rejected. With builtin integer axes, `m[1 ..= 5 /+ 2, 2]` can select a range of rows and one column. A library declaring row and column units can instead provide a method taking `UInt32(Row)` and `UInt32(Column)`. For that method `grid[Row(1:UInt32), Column(2:UInt32)]` is valid and reversing the arguments fails. Comparing primitive widths or stripping a unit during overload resolution would erase this distinction. Existing same-unit whole-type widening and conversions enabled by the formal parameter keep their established rules. A domain-specific library may separately publish a unitless ordinal overload and specify how an ordinal maps to its axis. The ordinary numerical profile needs no unit annotations at the call site. Bounds and index origin remain properties of the receiving array.

Both endpoints of a fully bounded selector belong to a common coordinate domain. A slice’s step is an advance, which can have a different representation or type from a coordinate. A discrete row domain can define `/+ 2` as two row advances. A physical coordinate domain can require a typed displacement. For data sampled every five milliseconds, an overload taking `.. /+ 2` as every second position visits samples ten milliseconds apart. A step of `ms(2:UInt32)` asks for a two-millisecond advance and needs its own applicable coordinate operation. A dimensionless step does not automatically acquire a physical unit. A fully bounded slice keeps its progression when used with another array. For an open selector such as `grid[.. /+ 2, c]`, a library may interpret the unitless step as every second position on that row axis. A user-defined shift or conversion must respect the original coordinate identity and operand effects. [Scalar units and index domains](ScalarUnitsAndIndexTypes.md#the-requirement)

Acceptance compares the ordered values observed by user-defined indexed read and indexed value transfer methods for a unitless matrix and a nominal grid. Cover a scalar versus a range, swapped units, open and negative steps, and a selector producer that fails before a later selector or the RHS. A numeric `1 ..= 6 /+ 2` visits 1, 3 and 5. An inclusive singleton at the largest coordinate visits it exactly once. Check a write observed through a borrowed strided view and an empty selection with no backing dereference.

<a id="proposed-common-operations"></a>

## Traversal and removal

The indexed visit below serves ordered indexed collections. For a collection indexed by `SheetRow`, the callback receives that typed position and can pass it directly to its indexed read. The map and set use the key and value forms in the [edition table](#first-edition-scope). A fixed-size array permits visits without offering deletion. An explicitly consuming traversal can release one item per handoff under the collection’s contract.

See [Traversal, handoff and removal contracts](../spec/libraries/Collections.md#observation-and-removal).

For example, assume `samples` is a writable, resizable sequence of `UInt64` accepting the index `i`:

```cod
val sample:UInt64 <- samples.take_at(i);
for val remaining <- samples.drain() {
    record_sample(remaining);
}
```

### Observation and owner scope

A visit passes the callback as the first parameter under the ordinary trailing-callback rules. Each callback call that borrows an owning element binds the actual owner of that element for that call. This permits one visit to inspect objects from several regions. A reference derived from the callback argument requires a live, statically provable owner at every later use. Conflicting structural mutation of this same collection during ordinary traversal is author-responsibility undefined behavior. Retaining a reference to an item adds no outlives check at a later mutation. A callback failure preserves completed user effects. [Trailing callback arguments](SymbolicDynamicScope.md#trailing-callback-arguments)

`visit` and its observer normally finish void. Assume `is_noise`, `report` and `requires_attention` accept a readonly member. The caller can express filtering and short-circuiting without adding a stop flag to the collection API:

```cod
batch.exceptions.visit() (index, member) => {
    if (is_noise(member)) { continue; } else {};
    report(index, member);
    if (requires_attention(member)) { break; } else {};
};
```

A skipped member stays in the batch. The first member requiring attention is reported, then the visit ends and the caller resumes after it. Later members are untouched. An empty batch invokes no observer. A search written in an enclosing bool-returning procedure could instead `return true;` on a match, and return false after a visit that finds none. Double braces remain available when the author wants a local callback return and ordinary callback exception handling.

For independent member regions A and B, the same observer can borrow A on its first invocation and B on its second. Each invocation needs its own actual owner proof. Visiting the dedicated batch needs this even if the callback never exits early. Expressing this as a single ref-yield component with owner O would require O to denote both A and B during one generator invocation, which violates the fixed-owner rule.

For a generator-compatible visiting overload on a regional array, suppose each handoff supplies the labels `index` and `item`, with a readonly UInt64 item in the array’s owner. Both call sites select these labels explicitly. Swapping their order in the declared schema leaves each receiving operation unchanged. The second spelling uses the same spec in its parenthesized header. [Shared receiving header](RangedForAndGenerators.md#one-receiving-header-for-both-call-forms)

```cod
for { val index <-, ref item:const UInt64 = } := xs.visit() { report(index, item); }
xs.visit() ({ val index <-, ref item:const UInt64 = }) => { report(index, item); };
```

A visit relies on three facts. The collection remains available for traversal, the selected entry retains its release responsibility, and the observer may read the selected target while its actual owner is live. Each callback entry binds the owner of that particular target, including when one compiled callback body visits several regions. An index selects the entry at that step. Compaction can change a surviving element’s index while preserving its owner.

The author is responsible for indirect structural mutation as well. A helper that removes the first item through another handle to the collection being visited violates the contract. No alias analysis, dynamic guard or particular result is required for that execution. Ordinary readonly, access and owner checks still apply. Through a writable map iterator the author can update an existing V in its slot, including the current one. The key remains const. Inserting, deleting, or reordering entries conflicts with the visit. Building a distinct collection during the scan is ordinary supported use.

A borrowed generator yield requires one fixed owner for that output over the invocation. Per-call binding in a visitor preserves that rule. The generator contract separately governs a consuming loop’s body, early return and required cleanup. [Borrowed yields](RangedForAndGenerators.md#one-fixed-owner-per-borrowed-yield-component) · [For headers](RangedForAndGenerators.md#for-headers)

### Removal, order and failure

`take_at` evaluates the collection and index once, in written order. The index must belong to the collection’s declared domain. With bounds checking enabled, an out-of-range index raises `IndexOutOfBoundsError` before removal. In a densely indexed sequence the length decreases by one and later indices shift down. The surviving elements keep their relative order. A successful owning handoff preserves the selected target, its region and its access permissions. Ordinary consumption and cleanup apply even when a subsequent consumer throws. [Index domains](ScalarUnitsAndIndexTypes.md#the-requirement) · Bounds policy

A consuming traversal (`drain`) requires structural write access. Each successful handoff removes exactly one member. An owning member passes to the receiver with its release obligation. A bits member supplies its independent value. Until the next handoff, the collection owns the entire unvisited suffix in its original order. Early exit by `break`, outward `return` or `throw` preserves that suffix. Failure while preparing the next member leaves it in the collection. The matching single-brace call commits the same removals. The drain’s own prescribed removal is valid. A separate conflicting structural mutation through any path during that traversal is author-responsibility UB.

For a batch containing A, B and C, a body that inspects A and breaks leaves B and C in the batch. Loop cleanup releases A if the control still owns it. If the body instead throws A itself, the exception propagates with its owner. If the body continues, the producer can observe that A is still live while preparing B. Overwriting the control with B releases A at that assignment. [Owning loop controls](RangedForAndGenerators.md#owning-loop-controls)

## First owning instance

`UnhandledDeferError.exceptions` supplies an ordered collection of independently owning `exception` elements of static type `Error`. A visit borrows each selected object under its member owner. Taking one hands off that owner and leaves the other members and the separate `body_exception` in the batch. The owning loop header receives one independent member owner at each handoff. D-17 governs FIFO publication, member identity, wrapper chains and aggregate disposal. [Exception membership and CoD examples](ExceptionControl.md#enumerating-and-taking-deferred-failures)

## Acceptance boundary

Trace releases while draining three distinct owners. After the first body continues, the producer must observe zero releases of A between handoffs. On entry to the second body, A has been released once and B is live. Check exhaustion after the last member and failure before the second overwrite. Check early exit after A by break, outward return and throwing an independent exception. In each early-exit case B and C stay in order and loop cleanup releases A once. Throwing A itself must deliver that same live owner to the handler.

For an empty sequence, visit and drain make zero handoffs. For a three-element indexed sequence, taking the middle element delivers it once and leaves the first and last in order. Cover an invalid checked index, a throwing observer, and early exit after one draining handoff. In the owning instance, verify that a readonly collection supports observation, that a removed member survives disposal of the batch, and that sibling regions and the body failure remain live while the batch retains them. For members A, B and C from three distinct owners, take B, then visit A and C with the same callback body. C is now at the former index of B and the callback must read C under its own owner. On batch disposal A and C are released exactly once, and the holder of B retains responsibility for its later release. The aggregate’s internal holder array is a dedicated builtin. Ordinary regional user data remains subject to its existing element and relocatability restrictions, including the exclusion of callable views. Existing subscript read/write methods continue to have their declared result and access modes. [Logical indexed transfer](RegionalOwnership.md#logical-indexed-transfer)

## Series as a container abstraction

`series` is a CoD abstract type in the shared container interface vocabulary. It is not a new builtin collection and does not require every collection to conform. A collection implementation conforms explicitly when its semantics provide a typed logical sequence suitable for `series` operations. The first readable numeric profile supplies `column.len() -> UInt64` and an indexed value read for each logical ordinal in the half-open interval from zero to that length. The concrete series translates this ordinal to its own axis and checks the access. `column.visit()` can use those two operations. A caller requiring an addressable native element or a writable projection must select a series implementation that grants that access. For a branded sheet column a `series` view translates the second logical position (ordinal 1) to the corresponding `SheetRow`. A view of the second row of a one-based Julia matrix can translate that same ordinal to column 2. With logical samples 11, 21, 31, both reads yield 21. A caller of the original branded column still supplies its declared index type. A view retains its actual backing owner. For computed samples there need be no borrowed sample slot. An independent bulk-upload protocol needs a consumer that these ordinary operations cannot serve.

The CoD builtin array remains one-dimensional. CoD collection implementations can conform to `series` where appropriate; `julia.cod` can make its arrays and views conform, including a strided view of a matrix row. Matrix and Tensor remain library-level abstractions supplied by `julia.cod`, not CoD builtin collection types. Tuple is not added to the container inventory by this decision.

Plotting's `ColumnarDataSource` consumes the shared `series` abstraction to resolve named columns and relate their logical positions to source rows. That plotting-specific structure does not define the general container interface. BUI/Bokeh shared series design (planned BUI library repository) · Julia arrays as plotting series (planned julia.cod repository) · [Abstract type semantics](DomainLanguageDesign.md#abstract-types-and-data-declarations)
