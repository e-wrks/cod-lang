# CoD language specification

Use the specification to look up a source form, public name, signature, result or failure. Read the version tag for the contract delivered by a release. [Release history](https://github.com/e-wrks/cod-lang/releases)

| Chapter | Reference |
| --- | --- |
| [Reading CoD source](Source.md) | Expected enum members, delimiters, comma-separated forms, numeric inference and text literals. |
| [Modules and program execution](Modules.md) | Dependency path forms, public selectors, entry selection, startup and shutdown order. |
| [Values, types and owners](Storage.md) | [Type family specializations](Storage.md#type-family-specializations-and-callable-kind), [member type inference in make by ctor](Storage.md#member-type-inference-in-make-by-ctor), numeric conversions, reference qualifiers, allocation authority, relocation and region options. |
| [Calls, effects and failures](Calls.md) | Callable storage and forwarding, procedure call forms, incoming bindings, exception construction and propagation. |

## Builtin modules and bundled libraries

| Module or resource | Public reference |
| --- | --- |
| `std:exceptions`, `std:io` | [Standard exception identities, classification and output](BuiltinModules.md#standard-exceptions-and-output) |
| `os`, `runtime` | [Launch values, host queries and process or Actor termination](BuiltinModules.md#host-modules) |
| `cod/lang` | [Intrinsic storage reuse](BuiltinModules.md#intrinsic-storage-reuse) |
| `string` | [Text types](libraries/String.md#immutable-text) and [builder, rendering and UTF-8 writer interfaces](libraries/String.md#building-and-rendering) |
| `ASCII` | [Default selection and all 128 member names and codes](libraries/String.md#byte-oriented-ascii-names) |
| `monad` | [Operation families](libraries/Monad.md#operation-families), [mapping receiver](libraries/Monad.md#one-mapped-receiver-family) and [composition layouts](libraries/Monad.md#function-and-procedure-layouts-of-composition) |
| `collections` and related sequence providers | [Interfaces and providers](libraries/Collections.md#interfaces-and-providers), [operation contracts](libraries/Collections.md#collection-operations) and [indexing](libraries/Collections.md#indexed-storage-and-traversal) |
| `os/path` | [Path types and component alternatives](libraries/Paths.md#path-and-component-types), [operations](libraries/Paths.md#operations) and [root traversal modes](libraries/Paths.md#root-traversal) |

A rule in these chapters describes the observable behavior of a conforming program. Compiler coverage is a separate question. A compiler supporting a subset must preserve the specified behavior of programs it accepts and diagnose unsupported forms. An explicitly open question remains open at publication. Subsequent changes to this specification follow the [design issue, PR and release process](../AGENTS.md#design-issues-pull-requests-and-releases).

## Scope of this edition

These chapters cover the core forms and public library interfaces listed above. The [design chapters](../design/README.md) explain the choices with worked examples. The [glossary](../docs/CoDGlossary.md) defines the shared terminology, and the [idiomatic guide](../docs/IdiomaticCoD.md) and [syntax showcase](../examples/syntax/showcase.cod) illustrate usage.

The catalogs describe the public language and library contracts in this edition. A toolchain can also provide compiler and storage helpers for its own implementation.

The full grammar, native interoperability, generator protocols, persistent storage formats and concurrency await dedicated specification chapters. The design discussions for those topics distinguish established decisions, proposals and open questions.
