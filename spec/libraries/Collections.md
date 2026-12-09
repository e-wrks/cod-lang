# Container interfaces and collections

The collection interfaces specify their operations independently of a provider’s backing. Select a provider by its ordering, access and removal guarantees. [Packing slip, stock tally and checklist examples](../../design/CollectionsAndBuiltinContainers.md#first-edition-scope)

## Interfaces and providers

| Interface or provider | Operations and results |
| --- | --- |
| `map[K,V]` | `lookup(m,k)` yields a nullable loan of the stored V in the map owner. A readonly map yields readonly access. `put` inserts or updates and returns void. `remove` returns whether an entry was removed. `visit` lends a const key and a value with the access allowed by the receiver. |
| `dict[K,V]` | A map that visits in insertion order. Updating an equal key retains its original stored key and position. Deleting and reinserting appends a new entry. |
| `sorted_map[K,V]`, `tree_map[K,V]` | The interface requires key-ordered traversal. The bundled tree provider implements it. Key ordering and map equality must agree on which keys are distinct. |
| `set[K]`, `hash_set[K]` | The interface requires each distinct key to be visited once. `add` and `remove` return true on a membership change. The bundled hash provider retains first insertion order. |
| `sorted_set[K]`, `tree_set[K]` | The interface requires key-ordered traversal. Equal keys appear once in that traversal. |
| `series` | A readable numeric provider exposes its logical length and one independent value at each ordinal from zero up to that length. A strided or computed provider can satisfy this interface. |
| `deque[T]` | `push_front` and `push_back` add at either end. `pop_front` and `pop_back` yield a nullable loan of the detached item slot. A later push cannot recycle a slot already handed out this way. |
| `vector[E,I]` | Growable storage with append, logical length and indexed access under its declared element mode and index domain. `vector[E]` defaults I to `UInt32`. |

`key in collection` and `key not in collection` evaluate the key first and the collection second, then invoke the selected `contains(collection, key)`. Membership in a map tests for the presence of the slot. A stored zero or null still counts as present. The public `hash` of a key yields `UInt64`. Hash collisions require an equality check. [Membership](../../design/CollectionsAndBuiltinContainers.md#collection-membership) · [Hash](../../design/CollectionsAndBuiltinContainers.md#public-hash-result)

`len` gives an independent `UInt64` count. A map lookup borrows the input key under its own owner. Inserting a new key must prepare a suitable key in the map owner before publishing the entry. Allocation failure preserves the previous members and their order. Allocating providers use the reuse manager selected for the instance. Growth must preserve existing valid target loans under the provider’s contract. [Key ownership](../../design/CollectionsAndBuiltinContainers.md#interned-map-keys-and-iteration) · [Collection storage](../../design/CollectionsAndBuiltinContainers.md#storage-for-allocating-collections)

## Collection operations

| Call or selection | Applicable provider and result |
| --- | --- |
| `len(xs)`, `a.size` | Independent `UInt64` logical count, or runtime length of a fixed array. The count is independent of the index or key type. |
| `contains(xs, k)`, `k in xs`, `k not in xs` | Map or set membership. The infix forms prepare k before xs. |
| `lookup(m, k)` | Map value slot, null on absence. Receiver access determines whether the borrowed value is writable. |
| `put(m, k, v)` | Insert or update a writable map. Success returns void. |
| `add(s, k)`, `remove(xs, k)` | Set insertion or set/map removal. Return true exactly when membership changes. |
| `hash(k)` | Independent `UInt64`. Equal keys must have equal hashes. |
| `visit(xs)` | A map callback receives a readonly key and a value under receiver access. A set callback receives a readonly key. An ordered indexed sequence visits each index and item in order, retaining duplicates. |
| `fold(xs, seed)` | Accumulate in visitation order, returning the seed on empty input. |
| `push_front(q, x)`, `push_back(q, x)` | Prepare the item in the deque owner before linking. Failure preserves both endpoints. |
| `pop_front(q)`, `pop_back(q)` | Mutable deque. Return null on empty or a loan of the detached slot. |
| `append(v, x)` | Growable vector. Prepare any replacement storage and publish only on success. |
| `take_at(xs, i)`, `drain(xs)` | On providers admitting removal, commit one removal per successful handoff. An early exit leaves the suffix. |
| `Maybe`, `Just`, `Nothing` | Tagged optional payload. A present nullable item and absence are distinguishable. |

## Indexed storage and traversal

The intrinsic `array[E,I]` is one-dimensional. The default axis is `UInt32`. A named array fixes its own identity and index domain. A same-width foreign strict brand is inapplicable. A comma-separated bracket list supplies positional arguments to one indexing operation. A range or slice is one selector.

| Operation | Written use | Selected call |
| --- | --- | --- |
| Indexed read (下标读取) | `m[r, c]` | `([])(m, r, c)` |
| Indexed value transfer (下标传值) | `m[rows, c] <- value` | `([]<-)(m, value, rows, c)` |
| Indexed reference binding (下标引用绑定) | `m[r, c] = target` | `([]=)(m, target, r, c)` |

An indexed read supplies the declared value or borrow. Indexed value transfer writes into the selected destination. Indexed reference binding selects a target for an eligible ref or ptr slot. Under default bounds checking an invalid index raises `IndexOutOfBoundsError`. An invalid checked destination fails before evaluating the right-hand side. [Indexed operations](../../design/CollectionsAndBuiltinContainers.md#indexing-terminology) · [Bounds failures](../../design/ExceptionControl.md#unchecked-bounds-exceptions-and-optional-checks)

`visit` observes elements in provider order and leaves membership intact on a callback departure. `fold(xs, seed)` returns the seed on an empty input. Where a provider supports removal, `take_at` removes one member and `drain` commits one removal per handoff. An early exit leaves the unvisited suffix. The dedicated exception batch transfers the selected exception’s owner on removal. A nullable pointer can represent a slot loan. Use the bundled tagged `Maybe` when absence must be distinguishable from a present nullable payload. [Observation and removal](../../design/CollectionsAndBuiltinContainers.md#traversal-and-removal)
