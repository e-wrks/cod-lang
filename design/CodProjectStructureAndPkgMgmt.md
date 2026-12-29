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

## One dictionary for Billing and Reports

Billing creates a `dict` keyed by UUID. Reports reads that dictionary. A shop
wants to change the implementation once for the whole application. Its two
libraries already use different public paths.

```cod
# Billing
using "containers/dict" dict
```

```cod
# Reports
using "containers" dict
```

The community package FastDict declares the bundled package key
`containers/dict` as a replacement target in **its own project manifest**.
The shop selects FastDict directly. Neither library needs an edit. The
aggregate must select its dictionary through the resolved dependency.
Both clients see FastDict's one definition. The same hash and equality
requirements apply to the actual keys in the constructing world.
[Decision #206](https://github.com/e-wrks/cod-lang/issues/206) ·
[Replacement rules](../spec/Modules.md#package-replacement) ·
[Selecting key operations](../spec/libraries/Collections.md#selecting-key-operations)

| What the project selects | What its author can expect |
| --- | --- |
| Billing and Reports, both using the default | One bundled dictionary. |
| Billing brings in FastDict and Reports uses the default | Billing cannot switch Reports. If both provide the same eligible module, report the conflict. |
| The same graph plus FastDict directly | One community dictionary. The repeated route through Billing activates nothing extra. No shadowing warning. |
| FastDict and CompactDict directly, both replacing the dictionary | Identify the two providers and their common target. Reordering the dependencies cannot fix it. |
| One provider declaring both `containers/dict` and `containers/hash_set` | Both clients of those packages follow the provider. The bundled vector and tree implementations remain available. |
| A project file named `containers/dict/__modu__.cod` beside the default | Report the collision. A filename cannot express the author's replacement decision. |

A useful diagnostic for the second case gives the author an action they
can take at the project root.

```text
Conflicting providers of containers/dict/__modu__.cod
  Billing -> FastDict
  Reports -> bundled containers/dict
FastDict declares replacement of bundled containers/dict.
Select FastDict directly in the application to use it throughout the build.
```

If FastDict needs SIMD and the displaced package alone needed OldAllocator,
the new build reaches SIMD and drops OldAllocator. Adding an independent
dependency on OldAllocator retains it. Do not expand a displaced subtree
just to look for conflicts. Conversely, FastDict cannot use an alias for
the displaced dictionary to implement itself. That dependency would resolve
back to FastDict.

### What changes when the provider changes

Suppose FastDict defines `dict` at the same relative filename as the
standard dictionary. Apply the [standard derivation](../spec/Modules.md#stable-uuid-derivation)
to the package and then to `D(P, "type", "containers/dict/__modu__.cod", "dict")`.

| Source of P | Package UUID | Type family UUID |
| --- | --- | --- |
| `D(CoD, "bundled-package", "containers/dict")` | `7a831ec6-d963-8c37-864f-592372f1763f` | `32227575-43f5-8019-8f7c-2fda3ce235ee` |
| `D(CoD, "package", "https://example.org/fast-dict", "stable")` | `780b0c8c-90d2-85aa-81cc-abd0196f1613` | `6dbfb6ab-c88a-8e4c-ad9a-14d00c4cb470` |

A selection through the aggregate and a rename in Reports both keep the
selected row's type family UUID. Changing the provider changes that UUID
even if the declaration text and layout happen to match. Check both
libraries again. A stored dictionary with the old tag needs its original
reader or an explicitly supported migration. The builtin `UUID` key type
itself keeps its identity. [Compatibility](../spec/Modules.md#compatibility-checksums)

### Replacing a community package

Suppose B replaces A and C replaces B. Each letter identifies a Git
repository URL and stable branch. A project selecting C can still use A.
Nothing about compatibility with B establishes compatibility with A.
Activating B and C together would make the decision depend on an already
displaced provider. Reject that chain. If C supports both contracts, its
author can declare both targets and the project can select C directly
without activating B. A different stable branch of A is still a distinct
dependency. A second local alias of the replaced branch cannot recover
its old content. [Coexisting branches](../spec/Modules.md#dependency-aliases-for-coexisting-branches)

### Where a package ends

Use the [standard package keys](../spec/Modules.md#bundled-package-identities)
to choose a unit a library author can replace independently. Distribution
directories need not change. Keep the complete package-relative filename
in the defining key.

- **Collections.** The [aggregate](https://github.com/e-wrks/cod/blob/9b0c8bbbf0c46aac96972eb21455c5fb9cb14f62/bundled/containers/__modu__.cod)
  currently selects `./dict`. After the split use a dependency selection
  such as `export from "containers/dict" dict`. Do the same for the other
  independent collections and shared interfaces. The [dictionary](https://github.com/e-wrks/cod/blob/9b0c8bbbf0c46aac96972eb21455c5fb9cb14f62/bundled/containers/dict/__modu__.cod)
  currently reaches `Store.cod` and `HashIndex.cod` through its parent.
  Select shared helpers through the storage dependency. A community
  dictionary can implement the contract without these helpers.
- **Parser.** Keep the [pcl entry](https://github.com/e-wrks/cod/blob/9b0c8bbbf0c46aac96972eb21455c5fb9cb14f62/bundled/pcl/__modu__.cod#L5),
  Parsing, session and recovery together. Under [v0.10.0](https://github.com/e-wrks/cod-lang/blob/v0.10.0/spec/Modules.md#selecting-a-module),
  adding only a project `pcl/Parsing.cod` could give a direct client the
  project cap and the entry's `./Parsing.cod` the bundled cap. That
  [lookup](https://github.com/e-wrks/cod/blob/9b0c8bbbf0c46aac96972eb21455c5fb9cb14f62/compiler/Discovery.cod#L257-L274)
  now illustrates the conflict. With an active replacement of `pcl`,
  omitting its entry makes `using "pcl" Parsing` fail. Neither the old
  entry nor its private helper can fill the hole.
- **Files.** The [compiler's source reader](https://github.com/e-wrks/cod/blob/9b0c8bbbf0c46aac96972eb21455c5fb9cb14f62/compiler/Files.cod)
  passes `PathBytes` to file input and lends the returned `Bytes` to pcl.
  A new `os/file` can supply its own native provider and keep both
  agreements. Sharing `os` with the builtin launch interface gives a
  path library no control over launch state.

These examples describe required outcomes for both commands. The linked
sources precede delivery of the split. Track concrete manifest encoding,
routing, cache validation and migration evidence in
[the compiler project](https://github.com/e-wrks/cod/blob/main/design/Packages.md).
Revisit the boundaries if a real caller would still need authority tied
to a distribution path or a builtin would depend on a replaceable definition.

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
logical path ambiguous. A competing bundled module also conflicts
unless its package was explicitly replaced. Staging both direct and
transitive packages in one directory conveys no replacement authority.
A failed read or check reports the selected module's error. [Module selection](../spec/Modules.md#selecting-a-module) ·
[Publication and defaults](../spec/Modules.md#publication-prefixes-and-module-defaults)

Start from the original input file to find the nearest enclosing project with
a `.cod/packages/` directory. The seed's explicit `--project DIR` selects that
project root, using only its own sources if it has no dependency directory.
All dependency edges use the same set of roots in a bootstrap invocation.
A source file outside a marked project can still use relative imports and
the active toolchain library.

### Building against an unpublished dependency

On a host with directory symlinks, the bootstrap project can stage a developer’s working copy directly. For example, with `.cod/packages/` already present, `ln -s /work/archive-working .cod/packages/archive-dev` makes that worktree a dependency root. A module at `/work/archive-working/archive/schema.cod` still has the logical path `archive/schema.cod`. After editing a selected source file, rebuild the entry to use that edit. A push is unnecessary. [Local worktree dependencies](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies)

## Keeping production and experiments in one build

The catalog team wants to [try a different way to track damaged sheets](DomainLanguageDesign.md#trying-a-new-ontology-against-production-data).
The **stable branch** is serving orders. An agent edits the development
branch and a local migration entry together. The team needs to run that
entry against a particular production revision before it knows whether
the new feature is worth keeping. It may never deploy that branch.

| Selection in the local build | What the entry needs |
| --- | --- |
| Dependency alias `stable` | The managed package for the production schema, at a revision compatible with the selected DBMR. Resolve its imports in its own dependency context. |
| Ordinary project lookup | The experimental schema, read from the active worktree including unpublished commits and uncommitted edits. |
| Local migration entry | Ordinary CoD code maintained and run by the agent for this experiment. It can use both sets of declarations in one program. |

Here `stable` is a dependency alias chosen by the author. In a
[Git package identity](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies),
**stable branch** means the author's compatibility line. In this example
the two packages share a repository URL and have distinct compatibility
lines. The experimental line can exist locally before anyone adopts it.
Checking out a temporary feature branch, moving a worktree or adding
an alias leaves package identity unchanged. Loading incompatible
revisions under one defining identity side by side remains open.

For the two distinct lines, keep both packages after resolution.
[Whole-package replacement](../spec/Modules.md#package-replacement)
would remove the very definitions needed to open the production image.
An edit to the experiment must leave the managed dependency and the
running service intact. Pin the source data revision, record the selected
package revisions and preserve the actual experimental edits needed to
repeat a run. A commit alone cannot describe a dirty worktree.

### Migrating saved filing records with two local branches

A smaller example makes the two selections visible. An archive clerk
reads report `171080` through `archive/schema.cod`. Both compatibility
lines export `FilingRecord`. The stable record holds
`report_number:UInt64`. The experiment uses `ref issued:IssuedReport`
and stores the number on the issued report. The author can also stage
both packages as [local worktrees](#building-against-an-unpublished-dependency)
to try the conversion without pushing either one.

| Route to `archive/schema.cod` | Export | Local name |
| --- | --- | --- |
| Through `stable` | `FilingRecord` | `StableFilingRecord` |
| Ordinary project lookup | `FilingRecord` | `FilingRecord` |

The alias selects the package. The export rename lets the entry refer
to both types. Neither changes the defining identity. Both `using` and
`import` keep their usual permissions. A relative `./codec.cod` in the
stable module still selects its own sibling. A missing module under
`stable` cannot fall back to the experimental project. The table
describes resolution without choosing [alias syntax or metadata](../spec/Modules.md#dependency-aliases-for-coexisting-branches).

### Opening the source image and writing the destination

Select the stable `Archive` schema locally as `StableArchive`. The
experiment supplies `Archive`, `FilingRecord` and `IssuedReport`.
Both schemas require a `filing` root. A `StableFilingRecord` cannot
satisfy the experimental nominal type. The entry maps the value explicitly.

```cod
own region src:const StableArchive <- make const region(stable_file, stable_width -> ptr_bits)
own region dst:Archive <- make region(candidate_width -> ptr_bits) {
    filing = make FilingRecord {
        issued = make IssuedReport { number <- src.filing.report_number }
    }
}
publish(dst, candidate_file)
```

The [typed open](../spec/Regions.md#migrating-a-dbmr-between-stable-branches)
checks the root and nested types against the stable package and its
dependencies. A reader's type table can map an image-local type number
through its stored defining identity to the compatible definition. An
unpublished field edit can preserve a type UUID while invalidating a
layout checksum. Check both before granting typed access.

Resolve any saved callable against its original interpretation. Opening a
filing executes no filing effect. If the candidate retains a job, decide
explicitly which action to construct. A same-named experimental method
cannot inherit the saved selection by renaming it.

### Production migration acceptance

These are design cases for the [production package resolver](https://github.com/e-wrks/cod/blob/main/design/Packages.md#select-before-looking-in-the-cache)
and reader. They cover the [filing caller in #21](https://github.com/e-wrks/cod-lang/issues/21)
and the larger ontology experiment.

| Development task | Observable result |
| --- | --- |
| Select both packages | Open the managed stable schema alongside an unpublished edit. Repeat with two worktrees. Check `using` and `import` through `stable`. Only the experimental reading changes with the edit. |
| Change only the alias or checkout path | The same source bytes still open at the correct width and yield `171080`. Each distinct compatibility line retains its own [package UUID](../spec/Modules.md#stable-uuid-derivation). |
| Reopen the candidate | At a fresh name the experimental reader observes `issued.number == 171080`. The source remains readable and unchanged. [Adoption](ConstructionAndAcquisition.md#keeping-a-stable-database-in-service) is a separate decision. |
| Try an incompatible reader | A wrong defining identity, incompatible [layout checksum](../spec/Regions.md#layout-checksums) even under the same UUID, or unresolved required callable prevents typed access before any filing effect. |

### Proposed mapping for path-based images

Some record-only images store the writer’s absolute defining-module path. For a supported historical format, the migration could supply an explicit mapping for that open, for example from the recorded `/build/archive-v1/__main__.cod` to the corresponding module of the selected source package. The historical reader would compare the recorded origin as data, without opening that path as source. It would validate the resulting descriptor, fields, layout, references, target format and original checksum. Such a mapping could identify a historical module but could never reinterpret an unknown tag or convert a field layout. A path alone cannot attest which Git revision produced the image. The migration author would need deployment or build records when that distinction matters.

Review this proposal when a production migration needs a particular path-based format. At that point identify the format and its mapping input, verify an exact historical match, and reject an ambiguous mapping or incompatible descriptor before granting access.

## Historical package snapshots

The broader migration plan for `e-wrks/cod` includes a history of package snapshots. An application may need the historical snapshot **and its own private packages** to interpret a saved DBMR alongside its current dependencies. The two-branch filing example exercises one package within that larger case. Snapshot representation and resolution policy remain open.

## Terminology

A [**package**](../docs/Glossary.md#package-namespace-and-module) is a dependency and versioning unit. [Replacement](../docs/Glossary.md#package-replacement) changes the selected provider throughout the build. A **project root** supplies the project's own namespace tree. A **staged dependency root** supplies one more namespace tree. A **module** has its own declarations and module world. A namespace groups modules and nested namespaces. It can provide a library interface, a command entry, both or neither. [Namespace and entry selection](ModuleWorlds.md#packages-namespaces-and-entry-selection)

Source acquisition and version selection happen before the bootstrap compiler runs. The user prepares the dependency roots directly. A local build can obtain a dependency’s sources from a selected worktree. The `e-wrks/cod` repository owns the planned package manager `codp` alongside `cod` and `cfe`. Its dependency commands, metadata formats and version policy are future design work. For packages with native sources, the production build uses the toolchain installed by `codup` (planned `e-wrks/cod-mate`).
