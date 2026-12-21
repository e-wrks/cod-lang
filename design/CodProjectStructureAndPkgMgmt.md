# CoD project layout and bootstrap dependency roots


## Default production project layout

In `e-wrks/cod`, the project directory itself is the source and namespace root. Default `cod prj` scaffolding omits the `src/` layer. This project places its command and library in sibling namespaces.

```text
greetings/
  greet/             # command namespace
    __main__.cod     # entry selected by this namespace
  words/
    format.cod       # reusable module
```

From `greet/`, the logical import `using "words/format.cod" { format }` identifies the library under the project root. A second command can occupy a sibling namespace. Native provider sources, resources and project metadata are also project inputs. The directory names in the example are chosen by the author. The [entry contract](ModuleWorlds.md#packages-namespaces-and-entry-selection) governs entry selection within a command namespace.

Implement this default when `e-wrks/cod` first creates and resolves a project. When it first runs the example with `cod`, verify that the command imports the library and runs with the compiler's intermediates and temporary runnable outside the project tree. When `cfe` can build that command, verify the same input tree and the separately published executable. Build cache and executable destinations (planned `e-wrks/cod-seed`)

## Directory layout

See [Project roots and entry files](../spec/Modules.md#project-roots-and-entry-files).

Put the project's own sources under the project root. Place each dependency's source tree in one immediate subdirectory of `.cod/packages/`. Stage the full set needed by the entry, including transitive dependencies, at that same level. An empty `.cod/packages/` marks a project with no staged dependencies.

```text
project/
  app/
    Main.cod
.cod/
    packages/
      vendor-a/
        billing/
          rates.cod
```

This bootstrap example passes `app/Main.cod` explicitly as the input file. Here `project` and `project/.cod/packages/vendor-a` are the two source roots. The label `vendor-a` organizes the staged directories. The namespace path starts inside that root.

`app/Main.cod`

```cod
using "billing/rates.cod" { rate }
using symbol "std:io" @print;
behave @print(rate());
```

`.cod/packages/vendor-a/billing/rates.cod`

```cod
export func rate() -> u64 { return 42u64 }
```

Start from the original entry file to find the nearest enclosing project with a `.cod/packages/` directory. The seed's explicit `--project DIR` selects that directory as the project root. Without a dependency directory, this explicit project supplies only its own sources. Every dependency edge in the invocation uses this same set of roots. An entry outside a marked project can use its source-relative imports and the active toolchain library.

For the example, a seed run should print `42`. Declaration checking, provider generation and object emission in the booter should select that same file. Adding `vendor-b/billing/rates.cod` under `.cod/packages/` makes the import ambiguous. A project claim that shadows the active toolchain's bundled module wins with a warning. A broken selected module reports its own error. Each new invocation observes the directories as prepared for that run. [Lookup and diagnostics](ModuleWorlds.md#resolving-source-module-paths)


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

A **package** is a dependency and versioning unit. A **project root** supplies the project's own namespace tree. A **staged dependency root** supplies one more namespace tree. A **module** has its own declarations and module world. A namespace can contain several modules or an entry. [Namespace and entry selection](ModuleWorlds.md#packages-namespaces-and-entry-selection)

Source acquisition and version selection happen before the bootstrap compiler runs. The user prepares the dependency roots directly. A local build can obtain a dependency’s sources from a selected worktree. The planned `e-wrks/cod` repository owns the package manager `codp` alongside `cod` and `cfe`. Its dependency commands, metadata formats and version policy are future design work. For packages with native sources, the production build uses the toolchain installed by `codup` (planned `e-wrks/cod-mate`).
