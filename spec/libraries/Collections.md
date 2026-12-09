# Container interfaces and collections

For the sequence A, F, B, F, a packing slip must preserve four occurrences. A stock tally must return two for F. A sorted checklist must visit A, B, F once each. These three observations determine which container a caller needs. The `collections` library vocabulary includes nominal interfaces and concrete providers. Indexed arrays also have a language-defined form. [First-edition operations](../../design/CollectionsAndBuiltinContainers.md#first-edition-scope)

## Interfaces and providers

| Interface or provider | Operations and results |
| --- | --- |
| `map[K,V]` | `lookup(m,k)` yields a nullable loan of the stored V in the map owner. A readonly map yields readonly access. `put` inserts or updates and returns void. `remove` returns whether an entry was removed. `visit` lends a const key and a value with the access allowed by the receiver. |
| `dict[K,V]` | A map that visits in insertion order. Updating an equal key retains its original stored key and position. Deleting and reinserting appends a new entry. |
| `sorted_map[K,V]`, `tree_map[K,V]` | The interface requires key-ordered traversal. The bundled tree provider implements it. Key ordering and map equality must agree on which keys are distinct. |
| `set[K]`, `hash_set[K]` | The interface requires each distinct key to be visited once. `add` and `remove` return true on a membership change. The bundled hash provider retains first insertion order. |
| `sorted_set[K]`, `tree_set[K]` | The interface requires key-ordered traversal. For the checklist, inserting F twice leaves a single F in that traversal. |
| `series` | A readable numeric provider exposes its logical length and one independent value at each ordinal from zero up to that length. A strided or computed provider can satisfy this interface. |
| `deque[T]` | `push_front` and `push_back` add at either end. `pop_front` and `pop_back` yield a nullable loan of the detached item slot. A later push cannot recycle a slot already handed out this way. |
| `vector[E,I]` | Growable storage with append, logical length and indexed access under its declared element mode and index domain. `vector[E]` defaults I to `UInt32`. |

`key in collection` and `key not in collection` evaluate the key first and the collection second, then invoke the selected `contains(collection, key)`. Membership in a map tests for the presence of the slot. A stored zero or null still counts as present. The public `hash` of a key yields `UInt64`. Hash collisions require an equality check. [Membership](../../design/CollectionsAndBuiltinContainers.md#collection-membership) · [Hash](../../design/CollectionsAndBuiltinContainers.md#public-hash-result)

`len` gives an independent `UInt64` count. A map lookup borrows the input key under its own owner. Inserting a new key must prepare a suitable key in the map owner before publishing the entry. Allocation failure preserves the previous members and their order. Allocating providers use the reuse manager selected for the instance. Growth must preserve existing valid target loans under the provider’s contract. [Key ownership](../../design/CollectionsAndBuiltinContainers.md#interned-map-keys-and-iteration) · [Collection storage](../../design/CollectionsAndBuiltinContainers.md#storage-for-allocating-collections)

## Indexed storage and traversal

The intrinsic `array[E,I]` is one-dimensional. Its default axis is `UInt32` and its `.size` is `UInt64`. A named array has its own identity and declared axis. In the manifest below, the second adjustment is −2. An independently branded row type with the same backing integer cannot select this slot. [Static arrays](../../design/CollectionsAndBuiltinContainers.md#static-array-literals)

```cod
type SheetRow =: UInt32
default Int32, Int64

const ref adjustments:const array[Int64, SheetRow] in static = [3, -2, 5]
val second <- adjustments[1:SheetRow]
```

An indexed read supplies the declared value or borrow. Indexed value transfer writes into the selected destination. Indexed reference binding selects a target for an eligible ref or ptr slot. Under default bounds checking an invalid index raises `IndexOutOfBoundsError`. An invalid checked destination fails before evaluating the right-hand side. [Indexed operations](../../design/CollectionsAndBuiltinContainers.md#indexing-terminology) · [Bounds failures](../../design/ExceptionControl.md#unchecked-bounds-exceptions-and-optional-checks)

`visit` observes elements in provider order and leaves membership intact on a callback departure. `fold(xs, seed)` returns the seed on an empty input. Where a provider supports removal, `take_at` removes one member and `drain` commits one removal per handoff. An early exit leaves the unvisited suffix. The dedicated exception batch transfers the selected exception’s owner on removal. A nullable pointer can represent a slot loan. Use the bundled tagged `Maybe` when absence must be distinguishable from a present nullable payload. [Observation and removal](../../design/CollectionsAndBuiltinContainers.md#traversal-and-removal)
