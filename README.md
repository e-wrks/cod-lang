# CoD language design

Start with the [CoD language specification](spec/README.md) for the language rules, builtin modules and bundled libraries. The [language charter](design/RegionalSemanticPlatformCharter.md) sets the project’s goals, the [glossary](docs/CoDGlossary.md) defines its terms and the [guide to writing CoD](docs/IdiomaticCoD.md) shows them in use. The design chapters below distinguish confirmed rules, proposals and open questions. A compiler can implement a subset. The [design topics](docs/DesignTopics.md) identify questions that still need a concrete use case.

## Specification and design

### Language and modules

- [Domain language design: discussion and decision tracker](design/DomainLanguageDesign.md)
- [Module worlds and flat TLS bindings](design/ModuleWorlds.md)
- [Namespace modules with `__modu__.cod`](design/NamespaceModules.md)
- [CoD project layout and bootstrap dependency roots](design/CodProjectStructureAndPkgMgmt.md)

### Values, types and operations

- [Typed enums](design/TypedEnums.md)
- [Numeric literals and module defaults](design/NumericLiterals.md)
- [Scalar units, strict brands and array index domains](design/ScalarUnitsAndIndexTypes.md)
- [Named quantities and lossless numeric compatibility](design/NamedQuantitiesAndNumericCompatibility.md)
- [Fixed-width fractions and representation-independent units](design/FixedWidthFractions.md)
- [UTF-8 strings and C string arguments](design/Utf8Strings.md)
- [Building and rendering UTF-8 text](design/StringBuilding.md)
- [Type-level programming in CoD](design/TypeLevelProgramming.md)

### Owners, storage and construction

- [CoD regional ownership: syntax, semantics and use](design/RegionalOwnership.md)
- [CoD Regional Memory Vision and Implementation Tracker](design/GraphGrainedMemoryManagement.md)
- [Regional and lexical storage: reference-model refactoring](design/RegionalAndLexicalStorageRefactor.md)
- [CoD construction, bits ADTs and region acquisition](design/ConstructionAndAcquisition.md)
- [Reuse managers and placement](design/ReuseImplementationPlan.md)
- [Native C interoperability](design/NativeInterop.md)

### Calls, effects and control

- [Callable storage and direct lexical access](design/CallableStorageAndHereAccess.md)
- [Function values, here callables and declared place aliases](design/CallableViewsAndCaptures.md)
- [Scalar call results and receiving storage](design/ScalarCallResults.md)
- [Callable result-type inference](design/CallableResultInference.md)
- [CoD symbols, dynamic scope and callable kinds](design/SymbolicDynamicScope.md)
- [Global Variables Done Right: Module Worlds and TLS Bindings](design/GlobalVariablesDoneRight.md)
- [CoD exception control and regional cleanup](design/ExceptionControl.md)
- [Static checks for deferred execution](design/DeferredExecutionChecks.md)
- [Ahead-of-time execution preparation and runtime micro-dispatch](design/AheadOfTimeExecutionPreparation.md)
- [Actors and typed chan: network and cluster research](design/ActorChannels.md)
- [Pure functions, knot-tying and tail calls: deferred research plan](design/ConstFunctionsAndTailCalls.md)

### Library and research directions

- [Ranged for-loops and synchronous generators](design/RangedForAndGenerators.md)
- [Collection interfaces and bundled collections](design/CollectionsAndBuiltinContainers.md)
- [Producers and Transformers for Nondeterministic Comprehensions](design/ProducersAndTransformers.md)
- [Parser combinator lib support](design/ParserCombinatorLibSupport.md)

For source formatting, see the [idiomatics guideline](docs/IdiomaticsGuideline.md).

## Working papers

| Paper | Repository | Research question |
| --- | --- | --- |
| [Memory Management at the Right Granularity — Coarse-Grained Ownership Tracking](https://github.com/e-wrks/cod-mem-mgmt/blob/main/papers/CoarseGrainedOwnership.md) | [cod-mem-mgmt](https://github.com/e-wrks/cod-mem-mgmt) | How does grouping allocations by owner affect lifetime, retention and fragmentation? |
| [Composing Operations with Different Lifetimes — Scoped Callbacks and Region-Owned Plans](https://github.com/e-wrks/cod-effects/blob/main/papers/ComposingAcrossLifetimes.md) | [cod-effects](https://github.com/e-wrks/cod-effects) | What must a composition retain when its parts have different lifetimes? |
| [Effectful Lambda — The Ultimate Trivially Composable Monad Library](https://github.com/e-wrks/cod-effects/blob/main/papers/EffectfulLambda.md) | [cod-effects](https://github.com/e-wrks/cod-effects) | What must operation authors provide when one library supplies action sequencing? |
| [The Marginal Cost of Composition — Independent Extension and Local Reasoning in CoD](https://github.com/e-wrks/cod-effects/blob/main/papers/MarginalCostOfComposition.md) | [cod-effects](https://github.com/e-wrks/cod-effects) | How much source changes when operations and enclosing scopes evolve independently? |
| [Algebraic Effects Is All You Need — Software Defined HLVMs](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md) | [cod-effects](https://github.com/e-wrks/cod-effects) | When can a prebuilt interpreter execute new programs from an existing domain vocabulary? |
| [Closed Event Pipelines — Typed Feedback and Nonlocal Return](https://github.com/e-wrks/eps/blob/main/papers/ClosedEventPipelines.md) | [eps](https://github.com/e-wrks/eps) | Which feedback, return and cleanup guarantees make synchronous pipeline stages interchangeable? |
| [A Vocabulary for Propagating Event Effects — Composing Domain Rules with Open Event Sinks](https://github.com/e-wrks/eps/blob/main/papers/EventEffectPropagation.md) | [eps](https://github.com/e-wrks/eps) | How can independently authored event rules compose across asynchronous or reactive boundaries? |
| [Domain-Specific Database Solutions in CoD — Direct Access and Native DML with DBMR](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md) | [dsds](https://github.com/e-wrks/dsds) | Which guarantees follow from typed persistent graphs, and which need transaction and recovery rules? |

## Compiler repositories

**Planned `e-wrks/cod-seed`.** The `seed/` directory will contain the C++ translator for trusted CoD. It builds the CoD-written bootstrap stage in `booter/`, which checks its own source and produces the next booter. Milestone GitHub Releases will identify delivered bootstrap versions.

**Planned `e-wrks/cod`.** This repository will own `cod` for compile-on-demand, `cfe` for optimized builds, `codp` for package management, and `ffe` (Format For Ever) for source formatting.

The production compiler will emit source-level debug information for CoD programs, including `.cod` line mappings, lexical scopes, types and variable locations.
Use DWARF for ELF targets and verify line breakpoints, source stepping and inspection of named variables in LLDB.
In `here` callbacks, cover every live enclosing binding used through direct lexical access, including uses in nested or synchronously forwarded callbacks.
Resolve each binding in its defining activation and locate each movable slot or referent against its own owner’s current backing.
Exercise two live recursive activations, actual backing relocation, place aliases and reference rebinding in the debugger.
[Direct lexical access](design/CallableViewsAndCaptures.md#here-callables-and-direct-lexical-access) · [Reference identity](design/RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator)

**Known hardware watchpoint limitation.** LLDB watches the native address it resolves when the watchpoint is set. If the owner’s backing moves, rearm the watchpoint at the new address. [LLDB watchpoints](https://lldb.llvm.org/cpp_reference/classlldb_1_1SBValue.html)

**Compiler validation workloads.** Both `e-wrks/cod-seed` and `e-wrks/cod` will organize compiler-validation source files by level in subdirectories of a top-level `workloads/` directory.

## Toolchain distribution and editor integrations

**Planned `e-wrks/cod-mate`.** This repository will own the `codup` toolchain installer, the CoD language server and editor integrations. `codup` will distribute LLDB with the toolchain, including the `lldb` command-line debugger and `lldb-dap` for editor integration. [LLDB Debug Adapter Protocol](https://lldb.llvm.org/use/lldbdap.html)

The repository will provide four individually installable Visual Studio Code extensions.

| Extension | Responsibility |
| --- | --- |
| Syntax highlighting | Register `.cod` files and provide a CoD syntax grammar. |
| Formatter | Wrap the installed `ffe` command as the editor’s CoD formatting provider. |
| Language server client | Connect VS Code to the CoD language server over LSP. |
| Debugger | Use the toolchain’s `lldb-dap` to launch CoD programs, set source breakpoints, step and inspect variables. |

A CoD extension pack will install all four together through VS Code’s `extensionPack` manifest field. [VS Code extension packs](https://code.visualstudio.com/api/references/extension-manifest#extension-packs)

## Contributing

Use this repository's [issues](https://github.com/e-wrks/cod-lang/issues) to propose changes
and record the discussion. Confirm with the human user before opening a new issue.
Link repository changes to their issue through a [pull request](https://github.com/e-wrks/cod-lang/pulls).
A direct request from the human user can also authorize a PR on its own. The published
version establishes the language contract. [Contributor workflow](AGENTS.md#design-issues-pull-requests-and-releases)
