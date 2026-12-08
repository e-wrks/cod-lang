# CoD project layout and bootstrap dependency roots


## Default production project layout

In `e-wrks/cod`, the project directory itself is the source and namespace root.
Default `cod prj` scaffolding omits the `src/` layer. One project can provide
several commands and share library modules among them.

```text
greetings/
  greet/
    __main__.cod     # command body for greet
    __modu__.cod     # public library interface for greet
    format.cod       # ordinary source module
  preview/
    __main__.cod     # separate command body for preview
```

| How the author selects `greet` | Target in this project |
| --- | --- |
| Select `greet` as a command namespace | `greet/__main__.cod` |
| Select a source namespace with `using "greet"` or `import "greet"` | `greet/__modu__.cod` |
| Select a file with `using "greet/format.cod" { format }` | The explicitly named ordinary module, provided it publishes `format` |

An omitted selector uses the library module's declared defaults. From a
source file in `greet/`, `"./format.cod"` names the same ordinary module
relative to that file. The namespace interface can use a named relative
`using` or `import` to select a private helper and decide whether to publish
it. Put reusable definitions in library modules. A command's `__main__.cod`
is an execution root and is unavailable as a source dependency or re-export.
Only the selected command and its actual dependency closure participate in
startup. The adjacent `__modu__.cod` participates when reached through a
dependency, like any other library module. [Source lookup](ModuleWorlds.md#resolving-source-module-paths) ·
[Namespace interfaces](NamespaceModules.md#select-a-library-by-its-namespace)

Every launch must identify one command namespace under its actual package
root. A file-path launch still needs that unambiguous logical identity.
A package-root `__main__.cod` identifies the command with zero namespace
segments. After dependency initialization and the entry's `postpon` blocks,
the selected entry's ordinary top-level code runs as the command body.
Native provider sources, resources and project metadata are also project
inputs. [Entry selection](ModuleWorlds.md#packages-namespaces-and-entry-selection) ·
[Startup order](ModuleWorlds.md#static-namespaces-and-the-startup-sequence)

Implement this default when `e-wrks/cod` first creates and resolves a project. When it first runs the example with `cod`, verify that the command imports the library and runs with the compiler's intermediates and temporary runnable outside the project tree. When `cfe` can build that command, verify the same input tree and the separately published executable. Build cache and executable destinations (planned `e-wrks/cod-seed`)

## Directory layout

For bootstrap compilation, put the project's own sources under the project
root. Place each dependency's source tree in one immediate subdirectory of
`.cod/packages/`. Stage the full set needed by the entry, including transitive
dependencies, at that same level. An empty `.cod/packages/` marks a project
with no staged dependencies.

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

This bootstrap example passes `app/__main__.cod` as the source file for
the command namespace `app`. The two source roots are `project/` and
`project/.cod/packages/vendor-a/`. The latter supplies `billing` as a logical
namespace. The staging label `vendor-a` contributes no path segment.

`app/__main__.cod`

```cod
using "billing" { rate }
assert rate() == 42:UInt64;
```

`.cod/packages/vendor-a/billing/__modu__.cod`

```cod
export func rate() -> UInt64 { return 42:UInt64 }
```

Start from the original input file to find the nearest enclosing project with
a `.cod/packages/` directory. The seed's explicit `--project DIR` selects that
directory as the project root. Without a dependency directory, this explicit
project supplies only its own sources. Every dependency edge in the invocation
uses the same set of roots. Source-relative selections and the active
toolchain library remain available for a compiler input outside a marked
project. A command launch still requires a logical entry identity.

The seed translates the example and the checked booter selects the same
module during declaration checking, provider generation and object emission.
The linked command verifies the rate of `42`. Using the explicit operand
`"billing/__modu__.cod"` resolves the same module. Adding
`.cod/packages/vendor-b/billing/__modu__.cod` makes the logical selection
ambiguous. A project claim that shadows the active toolchain's bundled module
wins with a warning. A broken selected module reports its own error. Each
invocation observes the directories prepared for that run. [Lookup and diagnostics](ModuleWorlds.md#resolving-source-module-paths)


## Terminology

A **package** is a dependency and versioning unit. A **project root** supplies
the project's own namespace tree. A **staged dependency root** supplies the
dependency's namespace tree. A **module** has its own declarations and module
world. A **namespace** groups ordinary modules and subnamespaces. It can
provide an optional namespace module, `__modu__.cod`, and an optional command
entry, `__main__.cod`. [Namespace and entry selection](ModuleWorlds.md#packages-namespaces-and-entry-selection)

Source acquisition and version selection happen before the bootstrap compiler runs. The user prepares the directories directly. The planned `e-wrks/cod` repository owns the package manager `codp` alongside `cod` and `cfe`. Its dependency commands, metadata formats and version policy are future design work. For packages with native sources, the production build uses the toolchain installed by `codup` (planned `e-wrks/cod-mate`).
