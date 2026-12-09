# Modules and program execution

A package is the unit of dependency resolution. A namespace locates modules inside a package. Each module has its own declarations, interpretations of callable families and explicit exports. A name selected under an alias keeps its defining identity. An ordinary selection does not install a dynamic binding. [Module identities and publication](../design/ModuleWorlds.md#identity-records-aliases-and-publication)

## Selecting a module

| Dependency spelling | What it selects |
| --- | --- |
| `./` followed by a file ending in `.cod` | That file relative to the selecting source. |
| `./` followed by an extensionless namespace | Its `__modu__.cod` relative to the selecting source. |
| Logical path ending in `.cod`, including a bare filename | The exact file in the package namespace, with bundled fallback on absence. |
| Extensionless logical path | The namespace’s `__modu__.cod` under the same search order. |
| Catalog resource such as `std:exceptions` | The selected intrinsic identity. |
| Leading `../` or an absolute host path | Ineligible as an implicit source-relative or host-file dependency. |

Classify the written path before normalizing it. Only a leading `./` requests lookup relative to the selecting source. A miss there is an error. For logical source paths, search the resolved package set, including the project. Multiple eligible package definitions are ambiguous. A unique package definition shadows a bundled module at the same path and requires a warning identifying both. A read or checking error in the selected definition propagates. Use the toolchain’s bundled fallback only when the package module is absent. Two paths to the same resolved module establish one identity and initialize it once. [Path resolution](../design/ModuleWorlds.md#resolving-source-module-paths)

### Public selectors

| Selector | Entries brought into scope |
| --- | --- |
| Omitted | The publisher’s default entries. A module without defaults requires an explicit selection. |
| Module `{..}` | Every explicitly published entry, including named re-exports. |
| Named selection or group | The specified public entries under their selected spellings and ordinary associated-name rules. |
| Type selection with a member list or `{..}` | The named members or all members of the selected type. |

`using` retains the source interpretation. `import` selects the receiving interpretation with extension permission for the explicitly selected family. A body `mixin` requires a body and obeys its destination rules. After default or complete expansion the written verb still governs each entry. In a selector, `var @name` requests a symbolic variable and `proc @name` a symbolic procedure family. A kind or identity conflict is an error. `symbol from` selects the symbol identity.

A parent’s `__modu__.cod` can select private definitions through explicit relative paths and publish chosen names. An exported alias preserves the defining identity. `default { ... }` selects published spellings, including re-exports. `default export` adds the published entry to that set. A mark on a method selects the published family. Repeated marks on the same entry are idempotent.

## Entry and lifetime

The project directory and each immediate dependency directory under `.cod/packages/` are package roots in the bootstrap layout. A command selects one namespace’s `__main__.cod`. Reusable declarations belong in an ordinary module or a namespace’s `__modu__.cod`. Selecting or re-exporting an entry as a library is an error. A package can provide several commands, a library alone, or both. [Project layout](../design/CodProjectStructureAndPkgMgmt.md#directory-layout) · [Entry selection](../design/ModuleWorlds.md#packages-namespaces-and-entry-selection)

The selected entry and its incorporated dependencies start in this order.

1. Populate static namespaces with identities, types, signatures, methods and public-name relationships. Declaring a global makes its name available before its value is ready.
2. Make host facilities available before any CoD initializer. Against fresh default TLS, install eligible symbolic procedure families selected by the entry’s `using` or `import`. A family must implement the symbol’s contract and be able to capture all outstanding incoming bindings. An empty family or unavailable capture leaves the existing binding in place. A later installation of a missing input does not retry startup selection.
3. Execute a ready ordering of the dependency prefixes and all explicit `postpon` blocks, including the entry’s. Each dependency’s ordinary prefix precedes its own blocks, which keep their written order. A ready block of another module may run between them.
4. Execute the selected entry’s ordinary top-level body after successful initialization. A procedure named `main` runs when called.

On normal shutdown, drain registered module defers in reverse registration order across modules. [Host termination operations](BuiltinModules.md#host-modules)
