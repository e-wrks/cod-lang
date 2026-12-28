# Builtin modules and intrinsic identities

A program selects a host facility or intrinsic by its published identity. An alias or re-export retains that identity. An ordinary declaration with the same spelling has only its own permissions.

## Intrinsic dependencies

**Builtin** and **bundled** are mutually exclusive. A facility required by an intrinsic mechanism, or one that requires privileged integration with it, is builtin and irreplaceable. This includes the identities and contracts required indirectly. A language rule, runtime operation or builtin definition must never require the presence, representation or identity of a replaceable package. An intrinsic can invoke an implementation chosen by the program under a builtin contract, as in [storage reuse](#intrinsic-storage-reuse).

A [bundled package](Modules.md#bundled-package-identities) is an ordinary, replaceable default distributed with the toolchain. It can use public builtin operations under the same rules as community packages. It cannot conflict with intrinsic semantics. A package name, installation path, native implementation, optimization or [replacement declaration](Modules.md#package-replacement) confers no intrinsic authority. An implementation in CoD can itself be builtin.

Reserve `cod/lang` for declarations closely tied to language intrinsics. For example, array iteration and `source_location()` must work independently of the choices of collection and UUID libraries. The builtin catalog supplies the canonical `Iterable[T]` interface and `UUID` product through `cod/lang`. The ordinary library entries re-export them. Use [builtin identity](Modules.md#stable-uuid-derivation) for these declarations with defining filename `cod/lang/__modu__.cod`. An independently declared lookalike cannot discharge the intrinsic contract.

## Builtin facilities

| Public module or resource | Specified surface |
| --- | --- |
| `std:exceptions` | [Standard exception identities and classifications](#standard-exceptions-and-output). |
| `std:io` | The output procedure symbol `@print`, selected with `symbol from "std:io" @print`. |
| `os` | [Launch values and host operations](#host-modules). |
| `runtime` | `actor_done() -> ⊥` completes the current Actor. |
| `ordering/Scalar.cod` | [Ordering, Comparable and cmp](libraries/Ordering.md#public-module) used by the standard equality fallback. |
| `cod/operators` | Builtin operator definitions, the [Eq constraint on equality](libraries/Ordering.md#same-type-equality) and documentation of the slots occupied by ordinary bundled families. [Standard vocabulary](Source.md#standard-operator-vocabulary) |
| `cod/lang` | [UUID and its constructor](libraries/UUID.md#public-module), [Iterable and its required member](libraries/Collections.md#iterables-and-zipped-traversal), the canonical `Reuse` and `@reuse` for [storage reuse](#intrinsic-storage-reuse), [`alignment(r)`](#region-alignment), the [`@transfer` session](#transfer-session-access) and [`SourceLocation` and `source_location()`](#source-locations). |

## Choosing standard receiver members

A standard interface for independently authored implementations declares a [nominal abstract type with required public named OO members](Storage.md#named-library-capabilities). A concrete type may also have its own public members. An algorithm combining independently supplied operations or a service obtained from the current host or dynamic bindings has its own selection. Third-party libraries choose their own public APIs and supply the named members of any standard interface they implement. Ordinary callable-kind, owner, access, effect and module-world rules apply throughout. [Collection members and migration](libraries/Collections.md#migrating-free-calls-and-extensions) · [Named dotted calls](Calls.md#named-dotted-calls)

| Surface | Selection and contract |
| --- | --- |
| Collections, indexing, ranges and slices | Named container operations follow their receiver. Brackets select the indexing families with the declared axis. Range and slice syntax and their readonly fields retain their own contracts. Tagged optionals keep their constructors. [Collection operations](libraries/Collections.md#collection-operations) · [Ranges](Iteration.md#range-and-slice-values) |
| Text and ASCII | A builder appends and an explicit writer writes. Values implement display and diagnostic rendering independently. The active writer is scoped. Collectors and concatenation have their own selections. ASCII codes are enum members. [String interface](libraries/String.md#building-and-rendering) |
| Paths and host queries | A full path supplies its canonicalization member. Path conversions and joins belong to the path module. The launch values and queries below obtain host state. `os.pwd()` qualifies a module entry. Its dot supplies no object receiver. [Path operations](libraries/Paths.md#operations) |
| Parser and monad | Session, diagnostic, bundle and table members follow their types. Select bind and choice from `monad` and their implementations for Parsing from `pcl/Rules.cod`. A constructed action has a receiver-bound call method. [Parser API](libraries/Parser.md) · [Monad](libraries/Monad.md#operation-families) |
| Storage management | A manager implements its own claim and spare behavior. Explicit owner-level occupancy and capacity queries measure backing bytes. The item’s policy extends the canonical `proc @reuse` from `cod/lang`. `by`, `reuse`, construction, region acquisition and DBMR publication retain their authority, failure and lifetime rules. [Storage reuse](#intrinsic-storage-reuse) · [DBMR publication](Regions.md#publishing-a-private-graph) |
| Exceptions, output and operators | `std:exceptions` publishes type identities, and `std:io` publishes the dynamically installed `@print`. Catch, throw and cleanup retain their control rules. The exception batch’s observation and removal operations are receiver members. Infix and indexed forms retain their defining families and evaluation order. [Exception batch](libraries/Collections.md#observation-and-removal) · [Defining operators](Source.md#standard-operator-vocabulary) |
| Native and concurrent operations | C-linked entries, native handle acquisition and release, and manual placement retain the boundary and owning operations declared for them. Actor completion is a runtime service. A launch selects an actual swarm and a channel handoff transfers a qualified message. The unsettled endpoint and launch spellings stay open. [Handles](NativeInterop.md#native-handles) · [Actors and channels](Concurrency.md) |

The builtin catalog also covers the privileged storage operations exposed through `std:text-storage` and `std:os-storage`. The bootstrap catalog exposes linkage for UTF-8 storage and representation, compiler workspace limits and OS lookup failures. Keep those identities at the implementation boundary. For example, a library may use `std:text-storage.utf8_size` to measure encoded bytes while its public iterator yields runes. Visibility to another bundled source file alone confers no standard collection or text member. [Bootstrap catalog](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/shared/lang_intrinsic_catalog.h)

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
| `DiskSpaceExhaustedError` | Unchecked | The selected filesystem refuses space or quota. For DBMR publication this covers private preparation and installation, up to and including a failed attempt to install the name. [Subsequent synchronization](Regions.md#publishing-a-private-graph) has its own exception. |
| `BackingIOError` | Unchecked | An I/O fault occurs while acquiring or growing private DBMR backing. |
| `IOException` | Checked | A host operation reports a checked I/O failure, including a failed working-directory query or path lookup. |
| `PostPublishSyncException` | Checked subtype of `IOException` | This call [published the DBMR](Regions.md#publishing-a-private-graph) and a subsequent synchronization failed, including for lack of space or quota. Preserve the original native error information. |
| `RethrownException` | Checked | Standard wrapper for a checked cause. |
| `RethrownError` | Unchecked | Standard wrapper for an unchecked cause. |
| `UnhandledDeferError` | Unchecked | An owning drain aggregates residual deferred failures. |

A program that selects `@print` can invoke it with `behave @print(7u64)` in a context that supplies its binding. Selection publishes no output on its own. For formatted text, the bundled string library defines its own writer interface and `@sout` binding. [Symbol identity and dynamic values](Calls.md#symbol-declarations-and-installations) · [String output](libraries/String.md)

## Source locations

The `cod/lang` module exports the nominal result type and the niladic intrinsic below. [Decision #139](https://github.com/e-wrks/cod-lang/issues/139) requires the following source positions in production. The [bootstrap build](../design/ModuleWorlds.md#building-the-compiler-before-locations-are-available) may use one fixed, correctly typed result in the seed and booter.

```cod
export data SourceLocation {
    pkg_uuid:UUID,
    filename:String,
    line:UInt64,
    byte_column:UInt64,
}

export func source_location() -> ref const SourceLocation in static
```

Select these names with `using "cod/lang" { SourceLocation, source_location }`. A rename or re-export preserves the intrinsic. A default that selects the intrinsic in the declaring module keeps that selection at the use. The client need not select the intrinsic separately. An unrelated declaration with the same spelling has ordinary call semantics.

| Field | Value at the selected source position |
| --- | --- |
| `pkg_uuid` | The [UUID](libraries/UUID.md#public-module) of the package containing the selected source, including the [individual package UUID](Modules.md#stable-uuid-derivation) for bundled sources and the builtin catalog UUID for builtin sources. For loose sources use the `adhoc` rule below. |
| `filename` | The [logical path](Modules.md#stable-uuid-derivation) of the source file relative to its own package root. Use `/` separators and keep the actual filename, including `__main__.cod` or `__modu__.cod`. An import alias, checkout directory or absolute host path contributes no part of this value. |
| `line` | One-based source line. Count a CRLF pair as one line break. |
| `byte_column` | One plus the number of UTF-8 bytes from the start of that line to the selected position. A tab counts as one byte. |

**Selecting the position.** A written call to `source_location()` selects the start of that call expression. In a [caller-context default](Calls.md#argument-binding-and-defaults), an intrinsic call written directly in the default selects the start of the call expression that requested the default, whether by omission or an explicit default request. Use the first token of the call, including any written receiver or qualifier. The definition-context form selects the intrinsic call in the declaration. Passing an explicit value skips the default. A call in an ordinary helper body still identifies its own written site. To preserve a prior site, forward the selected value.

Use the original source position before inlining, specialization or code generation. In a generic body, a written call that requests a default belongs to the module containing that body. Instantiating the generic elsewhere does not move the call. [Worked examples](../design/ModuleWorlds.md#source-locations-in-helpers)

**Lifetime.** The result and its filename are immutable in the [static owner](../design/RegionalOwnership.md#static-literal-owner) and live for the program image. The call requires no user allocation, cleanup, dynamic binding, filesystem query or runtime stack walk. The implementation may share image storage. Compare the fields when identifying a position. Reference identity gives no guarantee about the originating site.

**Loose sources.** A compilation with loose source files and no stable package identity uses a virtual `adhoc` package for locations. Reserve `00000000-0000-0000-0000-000000000000` for this marker in `pkg_uuid`. Use paths relative to the source root for that compilation, with the basename for a standalone file at its root. This marker cannot establish stable declaration UUIDs. Retain the [graph-local identity rule](Modules.md#stable-uuid-derivation) and the ordinary [entry requirements](Modules.md#project-roots-and-entry-files).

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

## Region alignment

Select `using "cod/lang" alignment`. The intrinsic function `alignment(r)` borrows one live region for reading and returns its current [required base alignment](Regions.md#required-base-alignment) in bytes as a positive `UInt64`. Evaluate r once. No schema constraint, allocation authority or dynamic binding is required. The function observes the storage guarantee even for a region with no visible roots. Ordinary code cannot assign the requirement. A root named `alignment` remains accessible as `r.alignment`.

## Transfer session access

Select `using "cod/lang" var @transfer` to name the compiler-supplied [transfer session](Transfer.md#transfer-session). This intrinsic provides exactly two operations, `@transfer.lookup(source)` and `@transfer.register(source, target)`. Only the checked transfer entry can bind the session. It can register a reserved identity without exposing a readable reference. An ordinary application map cannot supply that initialization evidence.

Procedural helpers using the session require this canonical symbol. Renaming preserves the requirement. A same-spelled local declaration cannot satisfy it. Reject explicit installation, replacement, storage and use without a live supplying operation. The session is independent of the owner's allocation policy.

## Intrinsic storage reuse

`Reuse` and the `@reuse` policy family belong in `cod/lang`. Placement selects the manager for an instance. The type’s reuse declaration selects eligible fields, and the manager governs reuse of the offered extents. Two managers in the same owner can implement different policies. A collection must pair its storage acquisition and retirement with the selected manager. The ordinary composition operators are selected from `monad`. [Reuse field selection](#manager-selection-and-field-policy)

The policy procedure borrows both the manager and the item in the same O. The vocabulary publishes the empty family so the item’s defining module can import it and contribute a policy. [Symbol declaration forms](Calls.md#declaring-a-symbol-by-kind-or-by-type)

```cod
export type Reuse
export proc symbol @reuse(pool:Reuse in O, item:T in O) -> void ∀[T, owner O]
```

A collection binds its actual manager at construction. Rebinding the root later affects new instances. Existing instances keep using their selected manager. The intrinsic `noreuse` policy obtains fresh storage and retains no offered extent. [Examples with two managers in one region](../design/ReuseImplementationPlan.md#required-manager-shape)

### Manager selection and field policy

A user- or library-constructed manager must be constructed for a root of its actual region or full lexical owner. Construction outside such a root has undefined behavior. Aliases to a registered instance require no second registration. The manager’s persistent metadata and the extents it manages belong to that same actual owner. Select the manager for an allocating collection at placement and retain that selection for subsequent growth and eligible retirement. Claiming replacement storage and retiring the old storage must preserve outstanding loans and publication ordering.

`by noreuse` selects the intrinsic fresh-storage policy without a manager allocation or registration. It confers no allocation authority. The native `handle` owner supplies no reuse manager. The manual heap owner `crt` supplies one fixed manager `crt.reuser` for whole outstanding CRT allocations. Regional and lexical owners can contain multiple managers.

The item's defining module supplies its field policy through `reuse T { ... }` or a method on the canonical `@reuse` family. For a field list, call the selected manager’s `spare` on each selected child in written order, skipping a null pointer. On normal completion offer the enclosing object once. Inline fields are part of its extent. The policy family’s declared checked ceiling is empty. Handle checked operations within the method. An unchecked failure can still occur after a child offer, so earlier effects retain their ordinary meaning. [Storage and transfer operations](Storage.md#payload-transfer-and-place-selection)
