# Modules and program execution

A package is the unit of dependency resolution. A namespace locates modules inside a package. Each module has its own declarations, interpretations of callable families and explicit exports. A name selected under an alias keeps its defining identity. An ordinary selection does not install a dynamic binding. [Module identities and publication](../design/ModuleWorlds.md#identity-records-aliases-and-publication)

## Selecting a module

| Source operand | Selection |
| --- | --- |
| `using "string"` | Select the defaults exported by the resolved `string/__modu__.cod`. |
| `using "monad" { (·), (<$>) }` | Select exactly the named public operator families, subject to the ordinary associated-name rules. |
| `using "./origin"` | Select the namespace module `origin/__modu__.cod` relative to the selecting file. |
| `using "./origin.cod"` | Select the sibling source file. |
| `using "os" {..}` | Select the complete public table of the resolved module. |

Classify the written path before normalizing it. Only a leading `./` requests lookup relative to the selecting source. A miss there is an error. For logical source paths, search the resolved package set, including the project. Multiple eligible package definitions are ambiguous. A unique package definition shadows a bundled module at the same path and requires a warning identifying both. A read or checking error in the selected definition propagates. Use the toolchain’s bundled fallback only when the package module is absent. Two paths to the same resolved module establish one identity and initialize it once. [Path resolution](../design/ModuleWorlds.md#resolving-source-module-paths)

An omitted selector uses the publisher’s defaults. A module with no defaults requires an explicit selection. `{..}` selects the complete public interface. A parent’s `__modu__.cod` can select private definitions through its explicit relative paths and publish chosen names. Other clients need an eligible public selection. Re-exporting the same declaration under another spelling preserves its identity. [Selections](../design/ModuleWorlds.md#default-and-complete-public-selections) · [Namespace examples](../design/NamespaceModules.md)

## Entry and lifetime

The project directory and each immediate dependency directory under `.cod/packages/` are package roots in the bootstrap layout. A command selects one namespace’s `__main__.cod`. Reusable declarations belong in an ordinary module or a namespace’s `__modu__.cod`. Selecting or re-exporting an entry as a library is an error. A package can provide several commands, a library alone, or both. [Project layout](../design/CodProjectStructureAndPkgMgmt.md#directory-layout) · [Entry selection](../design/ModuleWorlds.md#packages-namespaces-and-entry-selection)

Host launch facilities are ready before CoD module initialization. Establish eligible entry procedure defaults against fresh default TLS. Schedule initialization in the selected dependency closure according to readiness and ordering constraints, including the entry’s `postpon` blocks. Then run the entry’s ordinary top-level body. A procedure named `main` runs when called. On normal shutdown, drain registered module defers in reverse registration order across modules. [Startup sequence](../design/ModuleWorlds.md#static-namespaces-and-the-startup-sequence) · [Shutdown order](../design/ModuleWorlds.md#cross-module-shutdown-order)
