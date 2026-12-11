# Filesystem paths

## Path and component types

| Type | Contract |
| --- | --- |
| `FsRoot` | A filesystem root in a host namespace, including a mount, drive or share root. |
| `SubPath` | A sequence of relative components. |
| `FullPath` | A root and a path from it. The destination can be absent until an operation requires lookup. |
| `PathComponent` | Closed sum. `CurrentDir {}` and `ParentDir {}` represent `.` and `..`. `PathName { spelling }` retains a valid name. `InvalidPathComponent { spelling, reason, byte_offset }` retains the invalid input. |
| `InvalidPathComponentReason` | `EmptyComponent` reports offset zero. On POSIX, `ContainsSeparator` identifies a slash and `ContainsNul` identifies U+0000. The first offending byte determines the reason. |
| `InvalidPathComponentException` | Checked failure with the complete `spelling:String`, `reason:InvalidPathComponentReason` and zero-based `byte_offset:UInt64`. |
| `RootParentMode` | Traversal policy selected through the bits symbol `@fs_root_parent`. Its members are described below. |

## Operations

| Operation | Result or failure |
| --- | --- |
| `parse_component(text)` | Inspect a readonly String without I/O. Return an immutable `PathComponent` in the full lexical scope of the call. The alternatives are `CurrentDir`, `ParentDir`, `PathName` and `InvalidPathComponent`. |
| `subpath(component)` | Form one relative step. A valid result survives the input owner’s expiry for the result’s lexical lifetime. An invalid component raises checked `InvalidPathComponentException` before path lookup. |
| `FsRoot / SubPath → FullPath`, `FullPath / SubPath → FullPath`, `SubPath / SubPath → SubPath` | Join in written order without I/O. Preserve components whose meaning depends on host resolution, including the parent step in `link/../out` and the directory requirement in `file/.`. |
| `full.canonicalize()` | Resolve an existing target. Return its canonical absolute `FullPath` in the caller’s full lexical scope. A missing or inaccessible target raises checked `IOException`. |

Select `FullPath` with its public `.canonicalize()` member. Migrate free calls and remove separate selections of `canonicalize`. The method reads the active root traversal policy and the host filesystem. The free conversion factories `parse_component` and `subpath` belong to the path vocabulary; reading a String need not import path parsing. The binary `(/)` family combines paths. The public exception type carries its [standard diagnostic rendering](#standard-path-diagnostic).

The installed `PathBytes` named array and its aliases keep their defining identity and byte axis. The path-composition child measures and copies ranges and joins; its `parent_path_past` also serves the package loader. These representation helpers and the C-linked `HostPathLookup` operations stay at their existing boundaries. Selecting `FullPath` supplies its named member without publishing bare host or path-storage helpers. [Path implementation](https://github.com/e-wrks/cod-seed/tree/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/library/os/path)

For POSIX components, empty text, a separator and U+0000 are invalid. The invalid alternative retains the complete spelling, reason and zero-based UTF-8 byte offset of the first fault. Thus `parse_component("图/out")` reports `ContainsSeparator` at byte 3. Parsing succeeds with a value the caller can inspect. Asking `subpath` to use that value raises the checked exception. [UTF-8 byte-offset example](../../design/CollectionsAndBuiltinContainers.md#parsing-and-using-a-path-component)

## Standard path diagnostic

The public `os/path` view of `InvalidPathComponentException` carries its original checked exception identity, conformance to `string.DiagnosticRenderable` and its readonly `.emitRepr()` member. The member emits the operation and reason, the original byte offset via `self.byte_offset.emitStr()`, and the quoted spelling via `self.spelling.emitRepr()`. For the checked failure from `subpath(parse_component("图/out"))`, the collected text is `subpath: separator at byte 3 in "图/out"`. Reading or importing the type performs no output.

In the [existing diagnostics child](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/library/os/path/diagnostics/__modu__.cod), migrate the free-family extension and the nested spelling alias together. The child can import the exception from its definition module, declare conformance, define its member and export that same type. The public `os/path` entry re-exports this view. A normal path client selects the free collector from `string` and the type from `os/path`. Both the standard member and nested builtin String member then resolve in the intended views. [Rendering contract](String.md#building-and-rendering)

## Root traversal

The bits symbol `@fs_root_parent` supplies a `RootParentMode` at resolution. Apply it to a parent step at the selected root, including one reached through a symlink.

| Member | When the parent step would cross the root |
| --- | --- |
| `FollowHost` (default) | Follow the host’s parent lookup. |
| `StayAtRoot` | Stay at the selected root and continue with the remaining components. |
| `RejectCrossing` | Raise checked `IOException` at this step. |

A root whose parent is itself has no crossing. Pure joining requires no such binding. A symlink can independently select a different target. Host paths presented to CoD must satisfy the UTF-8 precondition. [Mounted-root example](../../design/CollectionsAndBuiltinContainers.md#filesystem-paths)
