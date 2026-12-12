# Container interfaces and collections

A **container interface** specifies the operations and guarantees a caller can rely on. A **collection implementation** supplies concrete behavior and storage, as `dict` does for `map`. **Collections** is the collective term for such implementations. Clients select bundled collection implementations from the `containers` namespace. [Packing slip, stock tally and checklist examples](../../design/CollectionsAndBuiltinContainers.md#first-edition-scope)

## Public modules

| Module | Public surface |
| --- | --- |
| `containers/interfaces` | The shared vocabulary defines `map`, `sorted_map`, `set`, `sorted_set` and `series` and publishes the applicable free operation families `lookup`, `contains`, `put`, `add`, `remove`, `len` and `visit`. A client can use the vocabulary alone. |
| `containers/deque` | `deque` and its operations on both ends. |
| `containers/vector` | `vector` and its growth and indexed operations. |
| `containers/dict` | `dict` and its insertion-ordered map operations. |
| `containers/hash_set` | `hash_set` and its insertion-ordered set operations. |
| `containers/tree_map` | `tree_map` and its key-ordered map operations. |
| `containers/tree_set` | `tree_set` and its key-ordered set operations. |
| `containers/maybe` | The tagged optional `Maybe` and its alternatives `Just` and `Nothing`. |
| `containers` | A common entry re-exports the shared vocabulary and the six collection implementations with their operations, preserving the defining identities. |

Select `Iterable` from `containers/interfaces` and the free `zip` family from `containers`. The aggregate also re-exports `Iterable`. [Iterable and cursor contracts](#iterables-and-zipped-traversal)

Each bundled collection implementation has its own defining module. A work queue can select `using "containers/deque" { deque, push_back, pop_back }`. A program extending the shared lookup family can write `import "containers/interfaces" lookup`. Selecting a child requires only its own dependencies. A re-export retains the family identity, and the selected interpretation determines the available methods. [Module selection and extension](../Modules.md#visibility-and-family-identity)

A vector client can select `vector` from `containers/vector` with any permitted reuse manager. The intrinsic manager type `Reuse` and policy family `@reuse` are defined in `cod/lang`. The location of a concrete manager’s bookkeeping is an implementation choice. [Manager selection and field policy](../BuiltinModules.md#manager-selection-and-field-policy)

Re-exporting an existing declaration under another path preserves its defining identity. Moving the declaration itself to a different module changes that identity. A previously published DBMR referring to the old definition remains subject to the ordinary identity and schema compatibility checks. [Package and module identity](../Modules.md#git-package-identity-and-local-worktree-dependencies) · [Persistent type and callable identities](../Regions.md#same-branch-direct-tags-in-the-booter)

<a id="interfaces-and-providers"></a>

## Container interfaces and collection implementations

| Container interface or collection implementation | Operations and results |
| --- | --- |
| `map[K,V]` | `lookup(m,k)` yields a nullable loan of the stored V in the map owner. A readonly map yields readonly access. `put` inserts or updates and returns void. `remove` returns whether an entry was removed. `visit` lends a const key and a value with the access allowed by the receiver. |
| `dict[K,V]` | A map that visits in insertion order. Updating an equal key retains its original stored key and position. Deleting and reinserting appends a new entry. |
| `sorted_map[K,V]`, `tree_map[K,V]` | The interface requires key-ordered traversal. The bundled `tree_map` implements it. Key ordering and map equality must agree on which keys are distinct. |
| `set[K]`, `hash_set[K]` | The interface requires each distinct key to be visited once. `add` and `remove` return true on a membership change. The bundled `hash_set` retains first insertion order. |
| `sorted_set[K]`, `tree_set[K]` | The interface requires key-ordered traversal. Equal keys appear once in that traversal. |
| `series` | A readable numeric series exposes its logical length and one independent value at each ordinal from zero up to that length. A strided view or computed series can satisfy this interface. |
| `deque[T]` | `push_front` and `push_back` add at either end. `pop_front` and `pop_back` yield a nullable loan of the detached item slot. A later push cannot recycle a slot already handed out this way. |
| `vector[E,I]` | Growable storage with append, logical length and indexed access under its declared element mode and index domain. `vector[E]` defaults I to `UInt32`. |

`key in collection` and `key not in collection` evaluate the key first and the collection second, then invoke the selected `contains(collection, key)`. Membership in a map tests for the presence of the slot. A stored zero or null still counts as present. The public `hash` of a key yields `UInt64`. Hash collisions require an equality check.

`len` gives an independent `UInt64` count. A map lookup borrows the input key under its own owner. Inserting a new key must prepare a suitable key in the map owner before publishing the entry. Allocation failure preserves the previous members and their order. Allocating collections use the reuse manager selected for the instance. Growth must preserve existing valid target loans under the collection’s contract. [Key ownership](#keys-and-traversal-order) · [Collection storage](../BuiltinModules.md#manager-selection-and-field-policy)

## Collection operations

| Call or selection | Applicable collection and result |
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
| `take_at(xs, i)`, `drain(xs)` | On collections admitting removal, commit one removal per successful handoff. An early exit leaves the suffix. |
| `Maybe`, `Just`, `Nothing` | Tagged optional payload. A present nullable item and absence are distinguishable. |

## Detached deque items and vector slot loans

A deque push prepares an item slot in the deque’s actual owner, separately from its structural link, before publishing the new end. On a nonempty pop the deque saves the item reference and unlinks the node. Only the structural link is eligible for a shallow offer to the deque’s selected reuse manager. The returned slot survives reuse of that link, including a later push at either end. Pop requires structural write access and can complete without fresh allocation. The caller can leave the item in its owner or offer it for reuse once permitted uses have finished. [Reuse obligations](../BuiltinModules.md#manager-selection-and-field-policy)

The vector controls the lifetime and reuse of its element storage. Indexed access and visitation grant access to an element under its declared mode. The right to detach or spare the vector slot stays with the vector. A loan into an inline cell is valid while that storage remains current and the cell still denotes the selected element. A write to that same live cell is observable through the loan. Publishing replacement storage or removing or repurposing that cell ends the loan. If growth fails before publication, the existing cells remain current. Relocating the enclosing owner’s backing preserves a live loan through its owner-relative reference. [Regional backing movement](../Regions.md#graph-edges-and-backing-movement)

A caller needing the value observed at a particular time copies it into its own destination while the loan is valid and before any operation that could invalidate the loan or change the value. For a bits element, `val saved:UInt8 <- visits[id]` makes such a copy. A reference obtained by following a `ref` or non-null `ptr` element borrows the selected target under its own lifetime and access rules. A target that stays live independently of the vector’s reference slot remains accessible through that target loan after the slot is replaced. An independent copy of a referenced object or graph requires the applicable explicit copy operation. [Payload transfer and reference binding](../Storage.md#payload-transfer-and-place-selection)

## Indexed storage and traversal

The intrinsic `array[E,I]` is one-dimensional. The default axis is `UInt32`. A named array fixes its own identity and index domain. A same-width foreign strict brand is inapplicable. A comma-separated bracket list supplies positional arguments to one indexing operation. A range or slice is one selector.

| Operation | Written use | Selected call |
| --- | --- | --- |
| Indexed read (下标读取) | `m[r, c]` | `([])(m, r, c)` |
| Indexed value transfer (下标传值) | `m[rows, c] <- value` | `([]<-)(m, value, rows, c)` |
| Indexed reference binding (下标引用绑定) | `m[r, c] = target` | `([]=)(m, target, r, c)` |

An indexed read supplies the declared value or borrow. Indexed value transfer writes into the selected destination. Indexed reference binding selects a target for an eligible ref or ptr slot. Under default bounds checking an invalid index raises `IndexOutOfBoundsError`. The builtin indexed transfer checks its destination before evaluating the right-hand side. [Bounds failures](#bounds-and-indexed-destinations)

`visit` observes elements in the collection’s specified order and leaves membership intact on a callback departure. `fold(xs, seed)` returns the seed on an empty input. Where a collection supports removal, `take_at` removes one member and `drain` commits one removal per handoff. An early exit leaves the unvisited suffix. The dedicated exception batch transfers the selected exception’s owner on removal. A nullable pointer can represent a slot loan. Use the bundled tagged `Maybe` when absence must be distinguishable from a present nullable payload. [Observation and removal](#observation-and-removal)

## Bounds and indexed destinations

Generated bounds checks are enabled by default. On a zero-based array, the unsigned count is independent of its index type. Check an index against the logical domain before reading or writing. An invalid builtin destination with checking enabled raises `IndexOutOfBoundsError` before evaluating the right-hand side. Report the offending index and available bounds, including an axis interval where applicable. With generated bounds checks disabled, an out-of-range builtin access is outside the safe execution contract. The option preserves ordinary type, access, owner, initialization and null obligations. Explicit library guards follow their own source conditions. [Range and slice values](../Iteration.md#range-and-slice-values)

An ordinary bracket call checks the fixed-arity group (including applicable parameter defaults), then the variadic group if the first group is empty. Within a group consider the actual receiver’s OO family first, then visible OO defaults on its nominal abstractions, then the selected free operator family. Select the unique most-specific applicable method within the winning level. Equally specific unrelated abstract defaults are ambiguous. A repeated path to the same inherited definition counts once. An explicit pack expansion selects only variadic methods. A bracket write prepares the receiver, the selectors from left to right, then the right-hand side. The selected transfer method takes the value immediately after the receiver. A guard in that method runs after argument preparation. An explicitly written operator call evaluates its arguments in their own written order.

## Observation and removal

| Call | Effect on membership | What the caller receives |
| --- | --- | --- |
| `visit(xs) (index, item) => { ... }` | Visits the current elements in collection order. Membership stays intact, including when the callback throws. | The collection’s index and its declared read access to the element. For an owning element this is a readonly target view covered for the callback invocation. |
| `take_at(xs, i)` | Removes the selected element from a writable collection. | An independent bits result for a bits element, or the original owning holder for an independently owned resource. |
| `drain(xs)` in a `for` header | Removes the next element at each handoff. Unvisited elements stay in the collection if execution leaves the loop early. | One result per iteration, under the same element-transfer contract as removal. |

An exception batch owns each retained exception. Non-consuming visitation lends the selected item for the callback. An owning handoff consumes exactly one selected member and transfers its release obligation. Compare the [completion after a drain](../ResultsAndCleanup.md#deferred-failures-and-return-state).

<a id="keys-and-provider-order"></a>

## Keys and traversal order

A map probe borrows the supplied key under its own owner. Key preparation and any fallible growth for insertion precede publication. A retained key must compare and hash consistently while stored. Equal keys denote one entry. Check equality even when hashes match. The insertion-ordered collections retain the first position and stored key on update. Removing and reinserting puts a new member at the end. Sorted maps and sets require `Comparable[K]` in the selected key interpretation. They visit keys in `cmp` order. Its `EQ` must agree with membership equality across owners. [Ordering and key laws](Ordering.md#natural-and-cross-type-order) A set visitor receives readonly keys. A map visitor also receives the actual value slot with access permitted by the receiver. Outstanding valid loans survive replacement of a separate bucket index. Each allocating collection pairs acquisition and eligible retirement with the actual manager bound at placement. [Storage reuse](../BuiltinModules.md#intrinsic-storage-reuse)

## Iterables and zipped traversal

`containers/interfaces` defines the nominal abstract interface `Iterable[T]`. A concrete conformance provides an ordinary `.iter()` member yielding a fresh lexical cursor over that particular input. The concrete cursor type comes from the selected member. Its `.has_current() -> bool` tests availability, `.current()` offers a T under its declared value or loan mode, and `.advance() -> void` moves the cursor one element. Call `.current()` and `.advance()` only after a successful availability test. Each cursor borrows its own actual source owner. Advancing one cursor leaves independently acquired cursor positions intact. Any borrowed item retains its declared access and validity interval.

The public text view supplies `String <: Iterable[Rune]` in Unicode scalar order. The builtin `array[Rune]` supplies `Iterable[Rune]` directly in index order, including for a static literal. A `CString` can use the selected readonly String member through ordinary widening, retaining the actual source owner. A separately authored collection can declare conformance and supply a different cursor type. A conformance establishes traversal alone. An independently selected [ordering implementation](Ordering.md) supplies comparison. A procedure-backed collection may require procedure operations. Check every selected traversal body against the actual cursor methods it reaches. In particular the functional traversal for text and static Rune arrays is usable in a function.

There is one free `zip` family with these fixed arities. Each input can have a different iterable type, element type, mode and owner. Each yielded component preserves its corresponding input element's contract.

| Call | Labels of the synchronous yield, in order |
| --- | --- |
| `zip(a,b)` | `first, second` |
| `zip(a,b,c)` | `first, second, third` |
| `zip(a,b,c,d)` | `first, second, third, fourth` |
| `zip(a,b,c,d,e)` | `first, second, third, fourth, fifth` |

Prepare the inputs and obtain each iterator once in written order. Test availability left to right, stopping on the first exhausted cursor. Only after all are current, prepare the current elements in order and offer one complete group. After the consumer continues, advance each cursor in order and repeat. A departure during preparation offers no partial group. A consumer's break, outward return or escaping failure skips every advance for that group and runs the required cleanup. Each generator completes with void and accepts void feedback. For three cursors with an empty middle input, all three iterators are obtained, the third availability test is skipped, and no element is read, offered or advanced. [Synchronous handoff](../Iteration.md#completion-and-feedback)
