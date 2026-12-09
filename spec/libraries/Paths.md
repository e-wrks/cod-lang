# Filesystem paths

The bundled `os/path` library distinguishes inspecting a spelling, composing a path and asking the host what it resolves to. A package probe can construct the path to a future output without requiring that output to exist. Its component and path values obey the usual text lifetime and ownership rules. [Filesystem paths](../../design/CollectionsAndBuiltinContainers.md#filesystem-paths)

| Operation | Result or failure |
| --- | --- |
| `parse_component(text)` | Inspect a readonly String without I/O. Return an immutable `PathComponent` in the full lexical scope of the call. The alternatives are `CurrentDir`, `ParentDir`, `PathName` and `InvalidPathComponent`. |
| `subpath(component)` | Form one relative step. A valid result survives the input owner’s expiry for the result’s lexical lifetime. An invalid component raises checked `InvalidPathComponentException` before path lookup. |
| `root / step`, `path / step` | Join in written order without I/O. Preserve components whose meaning depends on host resolution, including the parent step in `link/../out` and the directory requirement in `file/.`. |
| `canonicalize(full)` | Resolve an existing target. Return its canonical absolute `FullPath` in the caller’s full lexical scope. A missing or inaccessible target raises checked `IOException`. |

For POSIX components, empty text, a separator and U+0000 are invalid. The invalid alternative retains the complete spelling, reason and zero-based UTF-8 byte offset of the first fault. Thus `parse_component("图/out")` reports `ContainsSeparator` at byte 3. Parsing succeeds with a value the caller can inspect. Asking `subpath` to use that value raises the checked exception. [Component parsing](../../design/CollectionsAndBuiltinContainers.md#parsing-and-using-a-path-component)

The bits symbol `@fs_root_parent` controls how resolution handles a parent step that would leave the selected root. The default `FollowHost` follows normal lookup. `StayAtRoot` keeps that step at the root. `RejectCrossing` raises `IOException` at the crossing. Read the active mode at resolution. Pure joining requires no such binding. A symlink can independently select a different target. Host paths presented to CoD must satisfy the UTF-8 precondition. [Root traversal](../../design/CollectionsAndBuiltinContainers.md#filesystem-paths) · [Host path encoding](../../design/Utf8Strings.md#operating-system-paths)
