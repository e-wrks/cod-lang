# CoD project layout and bootstrap dependency roots

## Default production project layout

The project directory is the source and namespace root. The planned `cod prj`
scaffolding in `e-wrks/cod` omits the `src/` layer. Suppose the author wants
two commands to share a greeting formatter.

```text
greetings/
  greet/
    __main__.cod
    __modu__.cod
    format.cod
  preview/
    __main__.cod
```

| Author's choice | File selected |
| --- | --- |
| Run the `greet` command | `greet/__main__.cod` |
| Write `using "greet" format` in either command | `greet/__modu__.cod`, which publishes `format` |
| Write `using "./format.cod" format` in that interface | `greet/format.cod`, which can keep `format` private |

The parent interface publishes the selected helper with `export format`.
Even the adjacent command needs a public path to that private helper.
Running `preview` reaches the library through its selection of `greet` and
leaves `greet/__main__.cod` unexecuted. Neither command can import the other
entry. A file-path launch still needs one unambiguous logical command relative
to its package root. A root-level `__main__.cod` has zero namespace segments.
[Entry selection](ModuleWorlds.md#packages-namespaces-and-entry-selection) ·
[Private helpers](NamespaceModules.md#one-public-operation-backed-by-private-modules)

When `cod` can run this project, verify that its intermediates and temporary
executable stay outside the project tree. Check the same sources with `cfe`
and launch its saved executable separately. Native providers, resources and
project metadata also count as project inputs.

Here the project root identifies `greetings` as the package being edited.
Both `cod` and `cfe` read and process the selected sources afresh on every
invocation. Neither reads or writes a cache file for `greetings`. After a
successful build, introduce a type error in `greet/format.cod` without committing.
Building either entry must diagnose the edit. Fixing the file takes effect
immediately.

### Production dependency sources

| Package selected for this build | Source used by `cod` and `cfe` | Persistent compiler cache |
| --- | --- | --- |
| Package being edited, identified by the project layout | Current project files | None |
| Dependency added manually to the project | Current files in the selected directory or worktree | None |
| Dependency managed by the toolchain | Local checkout under `~/.cache/cod/` | One current intermediate DBMR under `~/.cache/cod/` per repository URL and stable branch |

An explicit local selection takes precedence over a cached checkout of the
same package. The compiler leaves developer-owned worktrees alone.
Only dependencies selected for this build participate in lookup. An unrelated
checkout under `~/.cache/cod/` cannot make a module visible or ambiguous.
The [production cache policy](ProductionCompilerRoadmap.md#package-cache)
uses the selected commit hash to decide when to regenerate the package image.

## Directory layout

For bootstrap compilation, stage each dependency in an immediate subdirectory
of `.cod/packages/` under the project root. Include transitive dependencies
at the same level. An empty `.cod/packages/` marks a project with no staged
dependencies. [Project roots and entry files](../spec/Modules.md#project-roots-and-entry-files)

```text
project/
  app/
    __main__.cod
  .cod/
    packages/
      vendor-a/
        billing/
          __modu__.cod
```

Pass `app/__main__.cod` as the input file from `project/`. The two source
roots are `project/` and `project/.cod/packages/vendor-a/`. The namespace
`billing` starts inside the second root. The staging label `vendor-a` contributes
no path segment and supplies no [package identity](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies).

`app/__main__.cod`

```cod
using "billing" { rate }
assert rate() == 42;
```

`.cod/packages/vendor-a/billing/__modu__.cod`

```cod
"""Supply billing rates to checkout commands."""
default {}

export func rate() -> UInt64 { return 42 }
```

The command checks that `rate()` returns `42`. With `default {}` and no
`default export`, callers must write a selector. The explicit path in
`using "billing/__modu__.cod" { rate }` reaches the same module. Adding
another eligible `.cod/packages/vendor-b/billing/__modu__.cod` makes either
logical path ambiguous. A unique package match shadows a bundled module
with a warning. A failed read or check reports the selected module's error.
Only absence permits bundled fallback. [Module selection](../spec/Modules.md#selecting-a-module) ·
[Publication and defaults](../spec/Modules.md#publication-prefixes-and-module-defaults)

Start from the original input file to find the nearest enclosing project with
a `.cod/packages/` directory. The seed's explicit `--project DIR` selects that
project root, using only its own sources if it has no dependency directory.
All dependency edges use the same set of roots in a bootstrap invocation.
A source file outside a marked project can still use relative imports and
the active toolchain library.

### Building against an unpublished dependency

On a host with directory symlinks, the bootstrap project can stage a developer’s working copy directly. For example, with `.cod/packages/` already present, `ln -s /work/archive-working .cod/packages/archive-dev` makes that worktree a dependency root. A module at `/work/archive-working/archive/schema.cod` still has the logical path `archive/schema.cod`. After editing a selected source file, rebuild the entry to use that edit. A push is unnecessary. [Local worktree dependencies](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies)

## Migrating saved filing records with two local branches

An archive clerk has a saved filing for report `171080`. Two stable branches of the archive's Git repository each export `FilingRecord` from `archive/schema.cod`. On the old branch the record holds `report_number:UInt64`. On the new branch it holds `ref issued:IssuedReport`, whose `number` field contains that same report number. The migration command needs both definitions in one build.

The developer selects the old branch's worktree and a second worktree containing the new definition. The new branch can still be local, and its latest field change can still be uncommitted. The command must compile against that edited definition even if the remote still describes the old shape. Moving either worktree to another directory leaves its package identity intact. [Local worktree dependencies and explicit package selection](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies)

The migration project exposes the new branch as its ordinary archive dependency and binds the old branch to the dependency alias `legacy`. Both provide `archive/schema.cod`. The entry uses both types under the following local names.

| Dependency selected by the entry | Module | Export selected | Local type |
| --- | --- | --- | --- |
| Current archive dependency, ordinary `using` | `archive/schema.cod` | `FilingRecord` | `FilingRecord` |
| Old archive dependency, `using` through `legacy` | `archive/schema.cod` | `FilingRecord as LegacyFilingRecord` | `LegacyFilingRecord` |

The alias `legacy` answers which package supplies the module. The export rename `LegacyFilingRecord` lets its type coexist with `FilingRecord` in the entry. Either selection can use `import` when the caller needs the extension permissions of that verb. If the old schema uses `./codec.cod`, it resolves to its own sibling. Renaming the local dependency alias has no effect on saved tags. [Dependency alias rules](../spec/Modules.md#dependency-aliases-for-coexisting-branches)

Supplying a `LegacyFilingRecord` directly where current code expects its own `FilingRecord` fails the nominal type check. The clerk must construct the new record from the old one. [DBMR migration contract](../spec/Regions.md#migrating-a-dbmr-between-stable-branches)

### Opening the source image and writing the destination

Suppose both branches export a structural region schema named `Archive` with a required `filing` root. The entry selects the old schema through `legacy` under the local name `LegacyArchive`. It selects `Archive`, `FilingRecord` and `IssuedReport` from the current package. With those names in scope, the entry can use ordinary region operations.

```cod
own region src:const LegacyArchive <- make const region(old_file, old_width -> ptr_bits)
own region dst:Archive <- make region(new_width -> ptr_bits) {
    filing = make FilingRecord {
        issued = make IssuedReport { number <- src.filing.report_number }
    }
}
publish(dst, new_file)
```

Opening the old image resolves its root, the type of `src.filing` and any required saved callables against the old package and its declared dependencies. The production type table can map an image-local type number to the stored defining identity and then to its compatible reader definition. Changing the entry’s alias from `legacy` to `prior` still opens the same bytes. Having the current branch’s same-named type in scope grants no fallback. An old filing action keeps its old selection. A migration that retains the job decides how to construct the destination action from the data it reads. Opening or inspecting the job executes no filing effect. [Acquisition and migration](../spec/Regions.md#migrating-a-dbmr-between-stable-branches)

The [package UUID](../spec/Modules.md#stable-uuid-derivation) stays fixed for all checkouts of the old stable branch. The new branch gets a different one. Editing a field in an unpublished worktree can preserve the type UUID on that branch while invalidating an earlier [layout checksum](../spec/Regions.md#layout-checksums). Check both before granting a typed view of the filing.

### Production migration acceptance

The production package manager and reader in `e-wrks/cod` share this end-to-end case.

| Development task | Observable result |
| --- | --- |
| Select the dependencies | One entry builds against both worktrees and sees an unpublished edit to the destination schema. Test both `using` and `import` through the legacy alias. Each selects the old module even though its path and exported type name also exist on the current branch. |
| Open and convert the saved filing | With the correct source width, open the same bytes after changing only the local alias. Both runs read `171080`. Publish each result at a fresh name. A reader of the current schema observes `issued.number == 171080`, and the original bytes remain intact. |
| Reject an incompatible reader | Opening the old image with the current branch’s same-named schema, an incompatible layout, or a missing required callable selection fails before graph access or any filing effect. |

### Proposed mapping for path-based images

Some record-only images store the writer’s absolute defining-module path. For a supported historical format, the migration could supply an explicit mapping for that open, for example from the recorded `/build/archive-v1/__main__.cod` to the corresponding module of the selected legacy package. The historical reader would compare the recorded origin as data, without opening that path as source. It would validate the resulting descriptor, fields, layout, references, target format and original checksum. Such a mapping could identify a historical module but could never reinterpret an unknown tag or convert a field layout. A path alone cannot attest which Git revision produced the image. The migration author would need deployment or build records when that distinction matters.

Review this proposal when a production migration needs a particular path-based format. At that point identify the format and its mapping input, verify an exact historical match, and reject an ambiguous mapping or incompatible descriptor before granting access.

## Historical package snapshots

The broader migration plan for `e-wrks/cod` includes a history of package snapshots. An application may need the historical snapshot **and its own private packages** to interpret a saved DBMR alongside its current dependencies. The two-branch filing example exercises one package within that larger case. Snapshot representation and resolution policy remain open.

## Terminology

A **package** is a dependency and versioning unit. A **project root** supplies the project's own namespace tree. A **staged dependency root** supplies one more namespace tree. A **module** has its own declarations and module world. A namespace groups modules and nested namespaces. It can provide a library interface, a command entry, both or neither. [Namespace and entry selection](ModuleWorlds.md#packages-namespaces-and-entry-selection)

Source acquisition and version selection happen before the bootstrap compiler runs. The user prepares the dependency roots directly. A local build can obtain a dependency’s sources from a selected worktree. The planned `e-wrks/cod` repository owns the package manager `codp` alongside `cod` and `cfe`. Its dependency commands, metadata formats and version policy are future design work. For packages with native sources, the production build uses the toolchain installed by `codup` (planned `e-wrks/cod-mate`).
