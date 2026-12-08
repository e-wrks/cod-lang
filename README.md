# CoD language design

Start with the [language charter](design/RegionalSemanticPlatformCharter.md), the [glossary](docs/CoDGlossary.md), or the [guide to writing CoD](docs/IdiomaticCoD.md). This repository is the shared reference for what a CoD program means. Individual chapters distinguish confirmed rules, proposals and open questions. A compiler can implement a subset. The [design topics](docs/DesignTopics.md) identify questions that still need a concrete use case.

## Specification and design

### Language and modules

- [Domain language design: discussion and decision tracker](design/DomainLanguageDesign.md)
- [Module worlds and flat TLS bindings](design/ModuleWorlds.md)
- [Namespace modules with `__modu__.cod`](design/NamespaceModules.md)
- [CoD project layout and bootstrap dependency roots](design/CodProjectStructureAndPkgMgmt.md)
- [Type-level programming in CoD](design/TypeLevelProgramming.md)

### Values, types and operations

- [Typed enums](design/TypedEnums.md)
- [Numeric literals and module defaults](design/NumericLiterals.md)
- [Scalar units, strict brands and array index domains](design/ScalarUnitsAndIndexTypes.md)
- [Named quantities and lossless numeric compatibility](design/NamedQuantitiesAndNumericCompatibility.md)
- [Fixed-width fractions and representation-independent units](design/FixedWidthFractions.md)
- [Collection interfaces and bundled collections](design/CollectionsAndBuiltinContainers.md)
- [Ranged for-loops and synchronous generators](design/RangedForAndGenerators.md)
- [UTF-8 strings and C string arguments](design/Utf8Strings.md)
- [Building and rendering UTF-8 text](design/StringBuilding.md)

### Owners, storage and construction

- [CoD regional ownership: syntax, semantics and use](design/RegionalOwnership.md)
- [Regional and lexical storage: reference-model refactoring](design/RegionalAndLexicalStorageRefactor.md)
- [CoD Regional Memory Vision and Implementation Tracker](design/GraphGrainedMemoryManagement.md)
- [CoD construction, bits ADTs and region acquisition](design/ConstructionAndAcquisition.md)
- [Reuse managers and placement](design/ReuseImplementationPlan.md)
- [Native C interoperability](design/NativeInterop.md)

### Calls, effects and control

- [Function values, here callables and declared place aliases](design/CallableViewsAndCaptures.md)
- [Callable storage and direct lexical access](design/CallableStorageAndHereAccess.md)
- [Callable result-type inference](design/CallableResultInference.md)
- [Scalar call results and receiving storage](design/ScalarCallResults.md)
- [CoD symbols, dynamic scope and callable kinds](design/SymbolicDynamicScope.md)
- [CoD exception control and regional cleanup](design/ExceptionControl.md)
- [Static checks for deferred execution](design/DeferredExecutionChecks.md)
- [Global Variables Done Right: Module Worlds and TLS Bindings](design/GlobalVariablesDoneRight.md)
- [Pure functions, knot-tying and tail calls: deferred research plan](design/ConstFunctionsAndTailCalls.md)
- [Actors and typed chan: network and cluster research](design/ActorChannels.md)
- [Ahead-of-time execution preparation and runtime micro-dispatch](design/AheadOfTimeExecutionPreparation.md)

### Library and research directions

- [Parser combinator lib support](design/ParserCombinatorLibSupport.md)
- [Producers and Transformers for Nondeterministic Comprehensions](design/ProducersAndTransformers.md)

For source formatting, see the [idiomatics guideline](docs/IdiomaticsGuideline.md).

## Working papers

| Repository | Research question |
| --- | --- |
| [cod-effects](https://github.com/e-wrks/cod-effects) | What do operations capture, and what can independent authors compose from them? |
| [eps](https://github.com/e-wrks/eps) | How do feedback, control and timing change across event pipelines? |
| [cod-mem-mgmt](https://github.com/e-wrks/cod-mem-mgmt) | How does choosing the lifetime of an owner affect retention, reuse and fragmentation? |
| [dsds](https://github.com/e-wrks/dsds) | What does a domain database gain from shared typed graphs, and which guarantees come from transaction and recovery protocols? |

## Compiler repositories

**Planned `e-wrks/cod-seed`.** The `seed/` directory will contain the C++ translator for trusted CoD. It builds the CoD-written bootstrap stage in `booter/`, which checks its own source and produces the next booter. Milestone GitHub Releases will identify delivered bootstrap versions.

**Planned `e-wrks/cod`.** This repository will own `cod` for compile-on-demand, `cfe` for optimized builds, `codp` for package management, and `ffe` (Format For Ever) for source formatting.

**Compiler validation workloads.** Both `e-wrks/cod-seed` and `e-wrks/cod` will organize compiler-validation source files by level in subdirectories of a top-level `workloads/` directory.

**Planned `e-wrks/cod-mate`.** This repository will own the `codup` toolchain installer, the language server, and editor integrations.

Use this repository's [issues](https://github.com/e-wrks/cod-lang/issues) to propose changes
and record the discussion. Confirm with the human user before opening a new issue.
Link repository changes to their issue through a [pull request](https://github.com/e-wrks/cod-lang/pulls).
A direct request from the human user can also authorize a PR on its own. The published
version establishes the language contract. [Contributor workflow](AGENTS.md#design-issues-pull-requests-and-releases)
