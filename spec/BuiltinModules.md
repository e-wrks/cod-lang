# Builtin modules and intrinsic identities

A program selects a host facility or intrinsic by its published identity. An import alias retains that identity. Declaring an ordinary module or method with a familiar name grants only the permissions of its own declaration. The bundled `cod/lang` namespace is reserved for declarations closely tied to a language intrinsic. The [module selection rules](Modules.md) also govern ordinary bundled source such as `string`, `monad` and `os/path`.

| Public module or resource | Specified surface |
| --- | --- |
| `std:exceptions` | [Standard exception identities and classifications](#standard-exceptions-and-output). |
| `std:io` | The output procedure symbol `@print`, selected with `symbol from "std:io" @print`. |
| `os` | [Launch values and host operations](#host-modules). |
| `runtime` | `actor_done() -> ⊥` completes the current Actor. |
| `cod/operators` | Builtin operator definitions and documentation of the slots occupied by ordinary bundled families. [Standard vocabulary](Source.md#standard-operator-vocabulary) |
| `cod/lang` | The canonical `Reuse` manager type and `@reuse` policy family for [intrinsic storage reuse](#intrinsic-storage-reuse). |

## Standard exceptions and output

`Exception` is the general root. `Error <: Exception` is the unchecked root. A catch for `Exception` can handle both. An alias preserves classification. The name suffix is a convention for canonical builtins. The declared type determines handling obligations.

| Canonical name | Classification | Condition or role |
| --- | --- | --- |
| `Exception` | Checked root | A catch for the general root admits any exception, including descendants of Error. |
| `Error` | Unchecked root | An exception type descending from Error has no mandatory checked handling obligation. |
| `AssertionFailedError` | Unchecked | An executed predicate assertion is false. |
| `TypeAssertionFailedError` | Unchecked | An explicit runtime type assertion fails. |
| `UnsoundRuntimeTypingError` | Unchecked | Execution contradicts an established typing guarantee. |
| `StaticallyUnknownTypeException` | Checked | A use depends on a type the static interpretation cannot establish under the applicable typing contract. |
| `InexactError` | Unchecked | An explicit integer conversion cannot represent the value exactly. |
| `NullPointerException` | Checked | A possibly null dereference or explicit non-null argument selection encounters absence. |
| `IndexOutOfBoundsError` | Unchecked | A checked index or view exceeds its declared bounds. Bounds checks are enabled by default. |
| `InvalidSliceStepError` | Unchecked | A slice is constructed with a zero step. |
| `UnexpectedCaseError` | Unchecked | An explicit throwing catch-all case arm constructs a fresh failure. |
| `MissingReturnError` | Unchecked | Control falls through where a value must be returned. |
| `InvalidCapacityError` | Unchecked | A requested capacity is invalid. |
| `RegionCapacityExceededError` | Unchecked | A request exceeds the region’s supported backing capacity. |
| `OutOfMemoryError` | Unchecked | An allocation fails for lack of memory. |
| `DiskSpaceExhaustedError` | Unchecked | The selected filesystem refuses space or quota, including during DBMR publication. |
| `BackingIOError` | Unchecked | An I/O fault occurs while acquiring or growing private DBMR backing. |
| `IOException` | Checked | A host operation reports a checked I/O failure, including a failed working-directory query or path lookup. |
| `RethrownException` | Checked | Standard wrapper for a checked cause. |
| `RethrownError` | Unchecked | Standard wrapper for an unchecked cause. |
| `UnhandledDeferError` | Unchecked | An owning drain aggregates residual deferred failures. |

A program that selects `@print` can invoke it with `behave @print(7u64)` in a context that supplies its binding. Selection publishes no output on its own. For formatted text, the bundled string library defines its own writer interface and `@sout` binding. [Symbol identity and dynamic values](Calls.md#symbol-declarations-and-installations) · [String output](libraries/String.md)

## Host modules

The host prepares `os` and `runtime` before the first CoD module initializer. Each supplied launch path is canonical and absolute. Recorded launch values remain readable throughout the invocation, even after a directory change or unlink. Optional paths are readonly nullable text pointers.

| `os` launch value | Source run | Direct launch of a deployed command |
| --- | --- | --- |
| `argv` | Readonly sequence of `CString`. With an explicit entry selector, `argv[0]`, when present, has the selector’s written spelling. | The host supplies the argument spellings. Both modes preserve order, count and empty arguments. |
| `cod_entry_name` | Non-null immutable `CString` with the slash-separated namespace, empty for the package root. | The same logical name survives executable renaming and removal of the source tree. |
| `entry_module_path` | Selected entry source file, including its `__main__.cod` basename for a namespace entry. | Null by default. |
| `entry_module_dir` | Directory containing that file. | Null by default. |
| `project_root` | Resolved project source root. | Null by default. |
| `executable` | Running executable image, including a cached binary. | Running image on the deployment host. |
| `launcher_executable` | CoD launcher when present. | Null. |
| `launch_dir` | Working directory at launch. | Working directory at launch on the deployment host. |

| Host operation | Result and failure |
| --- | --- |
| `os.getenv(name)` | Read a readonly `CString` key. A missing key returns null. A present value, including empty text, yields immutable `CString` in the full lexical scope of the call. An empty key, `=` in the key, invalid returned UTF-8 or host failure raises checked `IOException`. |
| `os.pwd()` | Query the live absolute working directory independently of `PWD`. Success yields non-null immutable `CString` in the full lexical scope of the call. Failure raises checked `IOException`. |
| `os.realpath(path)` | Resolve an existing target to its canonical absolute spelling, following host symlink rules. A missing or inaccessible target reports lookup failure. |
| `os.path_kind(path)` | Distinguish regular file, directory, other kind and missing target. Failure to inspect the target reports an error. |
| `os.home_dir()`, `os.temp_dir()` | Return the current user’s home directory or the host-selected temporary directory, respectively, when available. |
| `os.getpid()` | Return the hosting OS process ID. Workers in the same OS process observe the same ID. |
| `os.exit(ec:Int32) -> ⊥` | Terminate the hosting process through C exit. CoD frames and pending CoD module defers are not drained. |
| `runtime.actor_done() -> ⊥` | End the current Actor with applicable cleanup. During root initialization, skip the remaining initialization and command body and drain established cleanup. |

Each query reads the host state at the call. Earlier successful text results stay valid in their owner even if a later query fails or host data changes. See [path composition and resolution](libraries/Paths.md) for the bundled operations on typed paths.

## Intrinsic storage reuse

`Reuse` and the `@reuse` policy family belong in `cod/lang`. Placement selects the manager for an instance. The type’s reuse declaration selects eligible fields, and the manager governs reuse of the offered extents. Two managers in the same owner can implement different policies. A collection must pair its storage acquisition and retirement with the selected manager. The ordinary composition operators are selected from `monad`. [Reuse field selection](#manager-selection-and-field-policy)

The policy procedure borrows both the manager and the item in the same O. The vocabulary publishes the empty family so the item’s defining module can import it and contribute a policy. [Symbol declaration forms](Calls.md#declaring-a-symbol-by-kind-or-by-type)

```cod
export type Reuse
export proc symbol @reuse(pool:Reuse in O, item:T in O) -> void where {T, owner O}
```

A collection binds its actual manager at construction. Rebinding the root later affects new instances. Existing instances keep using their selected manager. The intrinsic `noreuse` policy obtains fresh storage and retains no offered extent. [Examples with two managers in one region](../design/ReuseImplementationPlan.md#required-manager-shape)

### Manager selection and field policy

A user- or library-constructed manager must be constructed for a root of its actual region or full lexical owner. Construction outside such a root has undefined behavior. Aliases to a registered instance require no second registration. The manager’s persistent metadata and the extents it manages belong to that same actual owner. Select the manager for an allocating collection at placement and retain that selection for subsequent growth and eligible retirement. Claiming replacement storage and retiring the old storage must preserve outstanding loans and publication ordering.

`by noreuse` selects the intrinsic fresh-storage policy without a manager allocation or registration. It confers no allocation authority. The native `handle` owner supplies no reuse manager. The manual heap owner `crt` supplies one fixed manager `crt.reuser` for whole outstanding CRT allocations. Regional and lexical owners can contain multiple managers.

The item's defining module supplies its field policy through `reuse T { ... }` or a method on the canonical `@reuse` family. For a field list, call the selected manager’s `spare` on each selected child in written order, skipping a null pointer. On normal completion offer the enclosing object once. Inline fields are part of its extent. The policy family’s declared checked ceiling is empty. Handle checked operations within the method. An unchecked failure can still occur after a child offer, so earlier effects retain their ordinary meaning. [Storage and transfer operations](Storage.md#payload-transfer-and-place-selection)
