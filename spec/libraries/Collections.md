# Container interfaces and collections

A **container interface** specifies the operations and guarantees a caller can rely on. A **collection implementation** supplies concrete behavior and storage, as `dict` does for `map`. **Collections** is the collective term for such implementations. Clients select bundled collection implementations from the `containers` namespace. [Packing slip, stock tally and checklist examples](../../design/CollectionsAndBuiltinContainers.md#first-edition-scope)

## Public modules

| Module | Public surface |
| --- | --- |
| `containers/interfaces` | The shared vocabulary re-exports builtin `Iterable[T]` and defines `map`, `sorted_map`, `set`, `sorted_set`, `series` and [Hashable](#hashable-keys) with the public named members below. It also publishes the `String`, `UInt32` and `UInt64` views with their hash members. A client can use the vocabulary alone. |
| `containers/deque` | `deque` and its operations on both ends. |
| `containers/vector` | `vector` and its growth and indexed operations. |
| `containers/dict` | `dict` and its insertion-ordered map operations. |
| `containers/hash_set` | `hash_set` and its insertion-ordered set operations. |
| `containers/tree_map` | `tree_map` and its key-ordered map operations. |
| `containers/tree_set` | `tree_set` and its key-ordered set operations. |
| `containers/maybe` | The tagged optional `Maybe` and its alternatives `Just` and `Nothing`. |
| `containers` | A common entry re-exports the shared vocabulary and the six collection implementations with their public members and the vector indexing operators, preserving the defining identities. It also publishes the independently selected free algorithms `fold` and `zip`. |

Selecting a public type selects its public OO member families in that interpretation. For example, `using "containers/deque" deque` admits `pending.push_back(item)` and `pending.pop_back()`. A façade re-exports the type with those members. A new collection declares its own nominal conformance and supplies the corresponding named members on the concrete receiver. An adapter adding members to someone else’s type needs an eligible import of that type. Users select the adapter’s view to see its contributions. A dotted call reaching a free fallback supplies no evidence that a type implements the required OO member. [Type publication and extension](../Modules.md#visibility-and-family-identity) · [Named dotted calls](../Calls.md#named-dotted-calls)

A vector client can select `vector` from `containers/vector` with any permitted reuse manager. The intrinsic manager type `Reuse` and policy family `@reuse` are defined in `cod/lang`. The location of a concrete manager’s bookkeeping is an implementation choice. [Manager selection and field policy](../BuiltinModules.md#manager-selection-and-field-policy)

The installed bootstrap also exports storage names used by other modules. Type selections such as `KeyedStore`, `QueueStore`, `PublicStore`, `VectorCells` and `SavedExtent` retain their identity and owner constraints. Helpers shared by the hash index, tree index and raw backing remain implementation interfaces. Their export between source files creates no operation required of an independent map, set or vector. Apply this distinction also to `SizeClassReuse`: its size-class selection, withdrawal and staged retirement serve the selected manager. In the bootstrap child, the direct StringTable client selects the manager type for `.select_class`, `.withdraw_extent` and `.stage_retirement`. The same receiver owns `.reserve_release`, `.classify_release`, `.discard_release` and `.offer_extent`. The completed `FreeExtent` owns `.publish_release()` because it already records the selected class. The lower-level raw byte-extent helper works with a nullable raw selection, including zero on absence. Keep acquisition, possible refusal and publication in their original order. [Concrete manager and client](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/cod/StringTable.cod)

Re-exporting an existing declaration under another path preserves its defining identity. Moving the declaration itself to a different module changes that identity. A previously published DBMR referring to the old definition remains subject to the ordinary identity and schema compatibility checks. [Package identity and defining filename](../Modules.md#git-package-identity-and-local-worktree-dependencies) · [Persistent type and callable identities](../Regions.md#same-branch-direct-tags-in-the-booter)

<a id="interfaces-and-providers"></a>

The aggregate and the individual implementations are [separate packages](../Modules.md#bundled-package-identities). For example, after a replacement of `containers/dict`, selecting `dict` from `containers` must reach the same selected declaration as a direct selection. Other collections can continue to use the shared vocabulary and storage helpers. A replacement can use different storage while satisfying its callers' contracts.

## Container interfaces and collection implementations

| Container interface or collection implementation | Operations and results |
| --- | --- |
| `map[K,V]` | `m.lookup(k)` yields a nullable loan of the stored V in the map owner. A readonly map yields readonly access. `put` inserts or updates and returns void. `remove` returns whether an entry was removed. `visit` lends a const key and a value with the access allowed by the receiver. |
| `dict[K,V]` | A map that visits in insertion order. Updating an equal key retains its original stored key and position. Deleting and reinserting appends a new entry. |
| `sorted_map[K,V]`, `tree_map[K,V]` | The interface requires key-ordered traversal. The bundled `tree_map` implements it. Key ordering and map equality must agree on which keys are distinct. |
| `set[K]`, `hash_set[K]` | The interface requires each distinct key to be visited once. `add` and `remove` return true on a membership change. The bundled `hash_set` retains first insertion order. |
| `sorted_set[K]`, `tree_set[K]` | The interface requires key-ordered traversal. Equal keys appear once in that traversal. |
| `series` | A readable numeric series exposes its logical length and one independent value at each ordinal from zero up to that length. A strided view or computed series can satisfy this interface. |
| `deque[T]` | `push_front` and `push_back` add at either end. `pop_front` and `pop_back` yield a nullable loan of the detached item slot. A later push cannot recycle a slot already handed out this way. |
| `vector[E,I]` | Growable storage with append, logical length and indexed access under its declared element mode and index domain. `vector[E]` defaults I to `UInt32`. |

A map, set, series, deque or vector exposes its logical count as an independent `UInt64` through `.len()`. The bodyless procedure declaration on the interface admits either callable kind. For example, in the vocabulary and dictionary modules respectively:

```cod
export const proc map[K,V].len() -> UInt64 ∀[K,V];
```

```cod
export const func dict[K,V].len() -> UInt64 ∀[K,V] {
    return index_length(self.index)
}
```

An independent transaction-backed map can implement its own `const proc Inventory.len()` and consult the active transaction. At `stock.len()`, a function caller needs every possible target to be a function, including any reached by dispatch. A procedure may reach either kind. Apply the ordinary family-wide incoming requirements of the selected interpretation and the checked failure contract. Missing supply is diagnosed even when the member call has the right `UInt64` result. [Dotted calls and effects](../Calls.md#named-dotted-calls)

A map lookup borrows the input key under its own owner. Inserting a new key must prepare a suitable key in the map owner before publishing the entry. Allocation failure preserves the previous members and their order. Allocating collections use the reuse manager selected for the instance. Growth must preserve existing valid target loans under the collection’s contract. [Key ownership](#keys-and-traversal-order) · [Collection storage](../BuiltinModules.md#manager-selection-and-field-policy)

## Collection operations

| Call or selection | Applicable collection and result |
| --- | --- |
| `xs.len()` | A collection's logical element count as an independent `UInt64`, regardless of axis or key type. |
| `a.size` | The [builtin array's element count](#array-size-and-index-type) as an independent value of its index type. |
| `xs.contains(k)`, `k in xs`, `k not in xs` | Map or set membership. A stored zero or nullable value counts as present. Infix prepares k first, then xs, once each, calls the Boolean membership member on the prepared receiver and complements the result for `not in`. A failed key skips xs. The ordinary dotted call evaluates its receiver first. |
| `m.lookup(k)` | Map value slot in the map owner, null on absence. Receiver access limits the borrowed value’s access. |
| `m.put(k, v)` | Insert or update a writable map. Success returns void. |
| `s.add(k)`, `xs.remove(k)` | Set insertion or set/map removal. Return true exactly when membership changes. |
| `k.hash()` | A [Hashable](#hashable-keys) receiver returns an independent `UInt64`. Equal keys across owners must have equal hashes. Resolve collisions by key equality. |
| `xs.visit()` with a trailing observer | A map lends a readonly key and a value under receiver access. A set lends a readonly key. An indexed sequence visits each index and item in order, retaining duplicates. A visitor can bind a different item owner at each callback. |
| `xs.iter()` | A fresh traversal of an iterable receiver in its specified order. The collection and loan contracts below govern the offered elements. |
| `fold(xs, seed)`, `zip` with two through five inputs | Independently selected free algorithms. Fold accumulates in visitation order and returns the seed on empty input. Zip consumes one cursor from each input. |
| `q.push_front(x)`, `q.push_back(x)` | Prepare item and link before publishing either end of the deque. |
| `q.pop_front()`, `q.pop_back()` | Mutable deque. Return null on empty or a loan of the detached item slot. |
| `v.append(x)`, `v.grow_filled(count, initial)`, `v.grow_unfilled(count)` | Change a writable vector under its element-mode and initialization rules. Growth preserves the old prefix and publishes replacement storage only after successful preparation. |
| `xs.take_at(i)`, `xs.drain()` | Collections offering consuming access. Commit one removal per successful handoff. Early exit from a drain leaves the suffix. |
| `a[i]`, `a[i] <- x`, `a[i] = target` | Dedicated indexed operations with the declared axis, bounds, mode and access. [Indexed storage](#indexed-storage-and-traversal) |
| `Maybe`, `Just`, `Nothing` | Tagged optional and its constructors. A present nullable payload remains distinct from absence. |

### Traversal capabilities

The nominal `Iterable[T]` interface requires the named OO member `.iter()`. The public `String` view conforms to `Iterable[Rune]`. [Builtin arrays](#array-iteration) provide traversal by element. A [direct loop](../Iteration.md#direct-iteration-over-an-iterable) consumes one such input. A concrete receiver can also offer its own cursor directly. A receiver that supplies `.iter()` need only support traversal. Length, indexed access, a writable slot and a consuming handoff each need their own contract. Map cursors offer keys and values in the order specified for that map, with const keys. Set cursors offer const keys. Deque iteration observes items from front to back. Vector iteration follows logical index order and its slot lifetime rules. A readable series can supply computed values by ordinal. None of these traversals removes an element. Conflicting structural mutation during a traversal remains the author’s responsibility. The dedicated exception batch uses a per-call owner for its observer and an owning handoff on removal. A single borrowed-yield owner cannot describe its independently owned exceptions.

Select the free `fold` and `zip` families explicitly from the bundled `containers` entry or through a re-export. A type selection alone introduces neither bare name. The two- through five-input overloads obtain each iterator once in written order, stop at the first exhaustion and yield the complete group under the labels `first`, `second`, `third`, `fourth`, `fifth` through the selected arity. Each cursor advances only when the consumer continues. For example, pairing text containing `"a界"` with a one-item independently authored collection yields one pair. An immediate return advances neither cursor. [Ordering, Iterable and zip](https://github.com/e-wrks/cod-lang/pull/46) · [Synchronous handoff](../Iteration.md#completion-and-feedback) · [Lexical cursor design](https://github.com/e-wrks/cod-lang/pull/38)

### Migrating free calls and extensions

For the [v0.3.0 free collection families](https://github.com/e-wrks/cod-lang/blob/v0.3.0/spec/libraries/Collections.md#collection-operations), move the collection actual to receiver position as shown above. Remove the bare operation selections from the vocabulary, child and aggregate imports and re-exports. Change an independent implementation’s free method head to a member on its own conforming type. Re-exporting the receiver type preserves its defining identity and selected public member interpretation. The vector child and the aggregate entry retain the explicit `([])` and `([]<-)` operator selections. A bare operator call needs its ordinary selection. Bracket syntax keeps its own fixed/variadic and member/free rules. A former free-family alias or stored reference to a free operation needs an explicitly authored wrapper if its consumer still requires a free callable. The standard surface supplies neither a free `len` nor a macro.

A community library can export a free function `len(x)` that calls `x.len()` wherever the target is guaranteed functional. Another can export a free procedure for clients admitting procedural targets. A client selects its preferred family, retaining its defining module and callable kind. A type import alone publishes no such bare name. [Module-world selection](../Modules.md#visibility-and-family-identity)

## Detached deque items and vector slot loans

A deque push prepares an item slot in the deque’s actual owner, separately from its structural link, before publishing the new end. On a nonempty pop the deque saves the item reference and unlinks the node. Only the structural link is eligible for a shallow offer to the deque’s selected reuse manager. The returned slot survives reuse of that link, including a later push at either end. Pop requires structural write access and can complete without fresh allocation. The caller can leave the item in its owner or offer it for reuse once permitted uses have finished. [Reuse obligations](../BuiltinModules.md#manager-selection-and-field-policy)

The vector controls the lifetime and reuse of its element storage. Indexed access and visitation grant access to an element under its declared mode. The right to detach or spare the vector slot stays with the vector. A loan into an inline cell is valid while that storage remains current and the cell still denotes the selected element. A write to that same live cell is observable through the loan. Publishing replacement storage or removing or repurposing that cell ends the loan. If growth fails before publication, the existing cells remain current. Relocating the enclosing owner’s backing preserves a live loan through its owner-relative reference. [Regional backing movement](../Regions.md#graph-edges-and-backing-movement)

A caller needing the value observed at a particular time copies it into its own destination while the loan is valid and before any operation that could invalidate the loan or change the value. For a bits element, `val saved:UInt8 <- visits[id]` makes such a copy. A reference obtained by following a `ref` or non-null `ptr` element borrows the selected target under its own lifetime and access rules. A target that stays live independently of the vector’s reference slot remains accessible through that target loan after the slot is replaced. An independent copy of a referenced object or graph requires the applicable explicit copy operation. [Payload transfer and reference binding](../Storage.md#payload-transfer-and-place-selection)

## Indexed storage and traversal

The intrinsic `array[E,I]` is one-dimensional. The default axis is `UInt32`. A named array fixes its own identity and index domain. A same-width foreign strict brand is inapplicable. A [comma-separated bracket list](../Source.md#comma-separated-lists) supplies positional arguments to one indexing operation. A range or slice is one selector. In an indexed read, indexed value transfer or indexed reference binding, `m[r, c,]` supplies two arguments. With a matching overload, `m[[r, c,],]` supplies one array argument.

| Operation | Written use | Selected call |
| --- | --- | --- |
| Indexed read (下标读取) | `m[r, c]` | `([])(m, r, c)` |
| Indexed value transfer (下标传值) | `m[rows, c] <- value` | `([]<-)(m, value, rows, c)` |
| Indexed reference binding (下标引用绑定) | `m[r, c] = target` | `([]=)(m, target, r, c)` |

An indexed read supplies the declared value or borrow. Indexed value transfer writes into the selected destination. Indexed reference binding selects a target for an eligible ref or ptr slot. Under default bounds checking an invalid index raises `IndexOutOfBoundsError`. The builtin indexed transfer checks its destination before evaluating the right-hand side. [Bounds failures](#bounds-and-indexed-destinations)

`visit` observes elements in the collection’s specified order and leaves membership intact on a callback departure. `fold(xs, seed)` returns the seed on an empty input. Where a collection supports removal, `take_at` removes one member and `drain` commits one removal per handoff. An early exit leaves the unvisited suffix. The dedicated exception batch transfers the selected exception’s owner on removal. A nullable pointer can represent a slot loan. Use the bundled tagged `Maybe` when absence must be distinguishable from a present nullable payload. [Observation and removal](#observation-and-removal)

### Array size and index type

For `array[E,I]` and every named builtin array with index type `I`, `a.size` yields the exact number of element slots as an independent value of type `I`. It preserves the declared axis, including a numeric brand or unit. The intrinsic member requires no import and is readonly even on a writable array. Assignment to `a.size` is invalid. A default-axis array has a `UInt32` size, including a [static Rune array](../Source.md#static-rune-arrays).

The count is the exclusive stop of the zero-based index domain. An empty array has size zero and no valid index. A nonempty array of size N has indices from zero through N − 1. N must be nonnegative and exactly representable in `I`. For `UInt32`, the maximum count is 4,294,967,295 and the last index at that count is 4,294,967,294. [Backing byte limits](../Regions.md#graph-edges-and-backing-movement) can impose a smaller maximum. Index type and backing pointer width are independent.

Check the requested count before narrowing or establishing the shape. This requirement also applies with generated bounds checks disabled.

| Source of the shape | Required behavior |
| --- | --- |
| Static array literal | Reject a count outside the index type's range at compilation. |
| Runtime construction, including raw allocation, or an array layout size request | An out-of-range count raises [`InvalidCapacityError`](../BuiltinModules.md#standard-exceptions-and-output). No array is established. A valid count still requires a representable layout and sufficient backing for allocation. |
| Bounded fit of an array in existing storage | An unrepresentable count fails the fit and returns null. A successful fit exposes the captured size before initialization. |
| Existing image | Reject an out-of-range stored count before granting typed access. A matching layout alone cannot establish a valid shape. |

A live typed raw view with an established shape exposes the same size. Reading the count requires no element read and grants no additional initialization or access rights. A null pointer alone establishes no shape. [Raw array views](../../design/ConstructionAndAcquisition.md#raw-places-and-explicit-readiness-assertions)

## Bounds and indexed destinations

Generated bounds checks are enabled by default. Check an index against the logical domain before reading or writing. An index equal to the [array size](#array-size-and-index-type) is always outside that domain. An invalid builtin destination with checking enabled raises `IndexOutOfBoundsError` before evaluating the right-hand side. Report the offending index and available bounds, including an axis interval where applicable. With generated bounds checks disabled, an out-of-range builtin access is outside the safe execution contract. The option preserves ordinary type, access, owner, initialization and null obligations. Explicit library guards follow their own source conditions. [Range and slice values](../Iteration.md#range-and-slice-values)

An ordinary bracket call checks the fixed-arity group (including applicable parameter defaults), then the variadic group if the first group is empty. Within a group consider the actual receiver’s OO family first, then visible OO defaults on its nominal abstractions, then the selected free operator family. Apply [overload resolution](../Calls.md#overload-resolution) within the winning level. Require a unique most-specific applicable method. Equally specific unrelated abstract defaults are ambiguous. A repeated path to the same inherited definition counts once. An explicit pack expansion selects only variadic methods. A bracket write prepares the receiver, the selectors from left to right, then the right-hand side. The selected transfer method takes the value immediately after the receiver. A guard in that method runs after argument preparation. An explicitly written operator call evaluates its arguments in their own written order.

## Observation and removal

| Call | Effect on membership | What the caller receives |
| --- | --- | --- |
| `xs.visit() (index, item) => { ... }` | Visits the current elements in collection order. Membership stays intact, including when the callback throws. | The collection’s index and its declared read access to the element. For an owning element this is a readonly target view covered for the callback invocation. |
| `xs.take_at(i)` | Removes the selected element from a writable collection. | An independent bits result for a bits element, or the original owning holder for an independently owned resource. |
| `xs.drain()` in a `for` header | Removes the next element at each handoff. Unvisited elements stay in the collection if execution leaves the loop early. | One result per iteration, under the same element-transfer contract as removal. |

An exception batch owns each retained exception. Non-consuming visitation lends the selected item for the callback. An owning handoff consumes exactly one selected member and transfers its release obligation. Compare the [completion after a drain](../ResultsAndCleanup.md#deferred-failures-and-return-state).

## Hashable keys

`containers/interfaces` defines the nominal abstract type and its one required member. `containers` re-exports the same declaration.

```cod
"""Key equality must be an equivalence relation. Equal keys must hash alike across
owners. Both results must be stable for unchanged keys while indexed. Violating
these laws in a hash collection has undefined behavior."""
export type Hashable;
export const func Hashable.hash() -> UInt64;
```

A hash is an independent `UInt64` on every target. The method reads its receiver under the receiver's actual owner. It requires no allocation authority, incoming symbol or checked exception. A procedure, an unrelated free `hash` reached by dotted fallback, or a same-spelled method without nominal conformance cannot discharge `K <: Hashable`. Migrate [v0.3.0](https://github.com/e-wrks/cod-lang/blob/v0.3.0/spec/libraries/Collections.md#collection-operations) calls from `hash(k)` to `k.hash()`. A key type can derive conformance and the member through a [nominal brand](../Storage.md#nominal-and-opaque-brands) or publish them explicitly. [Named capabilities](../Storage.md#named-library-capabilities)

`containers/interfaces` declares the three builtin conformances and publishes the corresponding type views. Each has a public readonly function member. This excerpt shows one possible implementation for `UInt64`.

```cod
data String <: Hashable;
data UInt32 <: Hashable;
data UInt64 <: Hashable;

export const func UInt64.hash() -> UInt64 {
    return self
}

export String;
export UInt32;
export UInt64;
```

The common `containers` entry re-exports these views. For a direct call to the builtin member, select the receiver’s public type view, for example `using "containers/interfaces" String` for `text.hash()`.

The standard `Hashable` constraint carries the three builtin implementations for its own demands. A hash collection or constrained helper retains those selections through import and re-export. For example, an importer selecting only `hash_of` can call both `hash_of("A1")` and `hash_of(7:UInt64)`. That selection alone leaves the builtin `.hash()` members outside the importer’s direct lookup.

```cod
using "containers/interfaces" Hashable

export func hash_of(key:const K in O) -> UInt64 ∀[K <: Hashable, const owner O] {
    return key.hash()
}
```

String equality covers the full original sequence, including bytes after an interior zero. Integer keys use their ordinary value equality. A [nominal String brand](../Storage.md#string-backed-brands) derives the selected Hashable conformance and can supply its own `.hash()` in place of the inherited implementation. The standard `Eq[String]` also supplies equality for this brand unless a visible implementation for the brand takes precedence. An opaque brand must supply both its hash capability and evidence for `Eq` independently. An adapter adding a conformance and member to a foreign type needs the ordinary extension permission. Publish the resulting type view and select the applicable equality constraint separately.

### Selecting key operations

A new `dict[K,V]` or `hash_set[K]` requires both `K <: Hashable` and [`Eq[K]`](Ordering.md#same-type-equality). The defining modules select `Hashable` from `containers/interfaces` and `Eq` from `cod/operators`.

| Constructor | Declaration clause |
| --- | --- |
| `func dict() -> ref dict[K,V] in O` | `∀[K <: Hashable, V, owner O, Eq[K]]` |
| `func hash_set() -> ref hash_set[K] in O` | `∀[K <: Hashable, owner O, Eq[K]]` |

`Eq[K]` is a requirement and contributes no [binder position](../Calls.md#declaration-and-call-clauses). An algorithm needing just the two key capabilities can write `∀[K <: Hashable, Eq[K]]`. A hash-only helper still needs just `Hashable`. The `map` and `set` interfaces acquire neither requirement.

Resolve the hash member and equality implementation in the constructing client's selected interpretation. A generic factory forwards its selections. Equality must compare two readonly loans of K under independent owners and return `bool`. The owners can coincide. Both selected operations must be function-callable under the collection contract. Check their actual kinds, owner roles, effects and departures. A function `cmp` selected through `Comparable[K]` can supply equality. Reject missing, ambiguous or incompatible operations, including procedure-only equality or comparison. Resolve the pair without executing either operation.

Equality must be an equivalence relation. Equal keys must have equal hashes across owners. Rebinding a source slot or moving its backing leaves an already selected key unchanged. A hash match still requires equality. Both results must remain stable for unchanged keys while the index is in use. A cross-type relation alone supplies neither required operation.

The program author is responsible for equivalence, equal hashes for equal keys and stability for unchanged keys. Using a hash collection with operations that violate these laws has **undefined behavior**. No static proof, runtime check or diagnostic of these laws is required. Distinct keys may share a hash. If equality folds ASCII case, `"A1"` and `"a1"` must hash alike. Replace an inherited hash that distinguishes these keys. [Consistent implementations](../../design/CollectionsAndBuiltinContainers.md#one-spelling-two-key-types)

To migrate a [v0.4.0 key](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/libraries/Collections.md#selecting-key-operations), import `Eq` from `cod/operators` and publish the key's `(==)` method inside `export knowhow Eq[Key]`. Select the enriched `Eq` head at construction. Select its operator separately for direct comparisons. Alternatively, select the applicable `Comparable` head for derived equality. [Stock key example](../../docs/IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code) · [Family visibility](../Modules.md#selecting-knowhow-implementations)

Keep the pair selected at construction, including the original comparison for derived equality. Use it for lookup, membership, update, removal and rebuilding the index. Forwarding the collection through a generic call, an abstract map or set view, or a separately compiled module preserves its selection. A helper that compares keys through `Eq[K]` must receive the stored selection. A different local overload cannot redirect a probe. Equivalent re-exports preserve the original choice. Reject a binding that would require substituting an incompatible pair. This rule requires no particular runtime representation. The hash algorithm and its stability across versions are unspecified. A saved index still requires a [compatible interpretation](../Regions.md#same-branch-direct-tags-in-the-booter) before use. An implementation cannot probe buckets computed with an incompatible hash.

### Retaining a key

A probe borrows its input. Insertion of a new member additionally requires an applicable way to retain `K` under the collection's owner. Use bits transfer for bits keys and the applicable destination construction or graph transfer for keys with references. For String and both kinds of String-backed brand, preserve the entire original spelling in the destination owner, including the brand identity. A probe from another owner can use `stock.lookup(text:AsciiBinCode)` without constructing a second copy of the text.

Prepare any retained key, value, storage and growth before publishing a new entry. On failure propagate the departure and preserve the previous entries and order. Pair acquisition and eligible retirement with the collection's selected manager. Updating an equal key retains the original key and position. In a hash set an equal addition returns false. [Bin code example](../../docs/IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code)

<a id="keys-and-provider-order"></a>

## Keys and traversal order

A map probe borrows the supplied key under its own owner. Key preparation and any fallible growth for insertion precede publication. A retained key must compare consistently while stored. Equal keys denote one entry. Hash-based collections also obey the [selection and retention rules](#selecting-key-operations). The insertion-ordered collections retain the first position and stored key on update. Removing and reinserting puts a new member at the end. Sorted maps and sets require `Comparable[K]` in the selected key interpretation. They visit keys in `cmp` order. Its `EQ` must agree with membership equality across owners. [Ordering and key laws](Ordering.md#natural-and-cross-type-order) A set visitor receives readonly keys. A map visitor also receives the actual value slot with access permitted by the receiver. Outstanding valid loans survive replacement of a separate bucket index. Each allocating collection pairs acquisition and eligible retirement with the actual manager bound at placement. [Storage reuse](../BuiltinModules.md#intrinsic-storage-reuse)

## Iterables and zipped traversal

`containers/interfaces` re-exports the [builtin nominal abstract interface](../BuiltinModules.md#intrinsic-dependencies) `Iterable[T]`. Direct iteration and builtin array conformance use this identity even when the interfaces package is replaced. The aggregate `containers` re-exports it and supplies the free `zip` family. A concrete conformance provides an ordinary `.iter()` member yielding a fresh lexical cursor over that particular input. The concrete cursor type comes from the selected member. Its `.has_current() -> bool` tests availability, `.current()` offers a T under its declared value or loan mode, and `.advance() -> void` moves the cursor one element. Call `.current()` and `.advance()` only after a successful availability test. Each cursor borrows its own actual source owner. Advancing one cursor leaves independently acquired cursor positions intact. Any borrowed item retains its declared access and validity interval.

The public text view supplies `String <: Iterable[Rune]` in Unicode scalar order. A `CString` can use the selected readonly String member through ordinary widening, retaining the actual source owner. A separately authored collection can declare conformance and supply a different cursor type. A conformance establishes traversal alone. An independently selected [ordering implementation](Ordering.md) supplies comparison. A procedure-backed collection may require procedure operations. Check every selected traversal body against the actual cursor methods it reaches. In particular the functional traversal for text and static Rune arrays is usable in a function.

### Array iteration

Every readable builtin `array[E,I]` supplies `Iterable[E]` directly, as does a named builtin array with the corresponding element contract. The builtin conformance and `.iter()` require no import. The same rule covers a literal, a binding and an expression returning an array. Ordinary literal inference applies before traversal. `String[]` supplies an empty input. Bare `[]` still needs independent element-type evidence.

The functional array cursor borrows the selected array in its actual owner. It visits slots in increasing [index order](#array-size-and-index-type), once per slot, including equal elements. An empty array has no current item. Advancing past the last item reaches the exclusive stop without reading it. A [direct loop](../Iteration.md#direct-iteration-over-an-iterable), an explicit cursor and `zip` observe the same element contract.

| Array element | Result of `.current()` |
| --- | --- |
| Bits stored by value, including `Rune` | An independent value read at this visit. A later write to the cell leaves that value unchanged. |
| `String` or another element read by borrowing | A readonly loan of the selected target, subject to its ordinary owner and lifetime. |
| A stored `ref` or `ptr` | Follow the stored selection with at most readonly access. Preserve null as an item for a nullable slot. Only the availability test signals exhaustion. |

Read each element when requested. A permitted write to a later slot before its visit is visible then. [Backing movement](../Regions.md#graph-edges-and-backing-movement) preserves the cursor and live loans. Traversal neither transfers ownership nor lends a writable cell. Use [indexed access](#indexed-storage-and-traversal) on a writable array to update a slot. Raw element slots still require readiness before reading.

### Zipped inputs

There is one free `zip` family with these fixed arities. Each input can have a different iterable type, element type, mode and owner. Each yielded component preserves its corresponding input element's contract.

| Call | Labels of the synchronous yield, in order |
| --- | --- |
| `zip(a,b)` | `first, second` |
| `zip(a,b,c)` | `first, second, third` |
| `zip(a,b,c,d)` | `first, second, third, fourth` |
| `zip(a,b,c,d,e)` | `first, second, third, fourth, fifth` |

Prepare the inputs and obtain each iterator once in written order. Test availability left to right, stopping on the first exhausted cursor. Only after all are current, prepare the current elements in order and offer one complete group. After the consumer continues, advance each cursor in order and repeat. A departure during preparation offers no partial group. A consumer's break, outward return or escaping failure skips every advance for that group and runs the required cleanup. Each generator completes with void and accepts void feedback. For three cursors with an empty middle input, all three iterators are obtained, the third availability test is skipped, and no element is read, offered or advanced. [Synchronous handoff](../Iteration.md#completion-and-feedback)
