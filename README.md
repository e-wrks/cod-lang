# CoD language design

The [CoD manifesto](design/Manifesto.md) sets out a path from business intent to native execution and back. From CoD¹ onward, a human and an agent work together as the [domain author](docs/Glossary.md#domain-author). They write, maintain and run the programs that interpret domain operations and build or revise the graph that connects them. The typed [program graph](docs/Glossary.md#program-graph) carries the complete business logic. The agent renders it as an [interactive 2D view](design/SemanticEditing.md#interactive-review) for review.

CoD aims to let any number of domains work together while each develops its own [database solutions](docs/Glossary.md#dsds). People and agents can build and maintain [shared ontology databases](design/DomainLanguageDesign.md#shared-ontology-databases-across-domains) to make clear which objects, relationships and facts they mean. Read-only [DBMRs](docs/Glossary.md#dbmr) let local programs traverse and query the published graphs directly.

[Know Your Job Deeper](docs/KnowYourJobDeeper.md) follows a clerk learning to use a fictional reconciliation tool. A computer specialist and a Citizen Developer teach each other how to tell a repeated notification from a second payment. As their experience becomes part of the tool, the next clerk has less to learn on the first shift.

The [glossary](docs/Glossary.md) defines the terms and the [guide to writing CoD](docs/IdiomaticCoD.md) shows them in use.

## Specification and design

- [Language specification](spec/README.md) — language rules, builtin modules and bundled libraries.
- [Language design](design/README.md) — motivating examples, design decisions and open questions.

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

**Planned `e-wrks/cod`.** This repository will own `cod` for compile-on-demand, `cfe` for optimized builds, `codp` for package management, and `ffe` (Format For Ever) for source formatting. Its distribution will include an operator vocabulary module with precedence levels at multiples of 100, leaving room for community operators between those levels. [Infix vocabulary and bootstrap scope](spec/Source.md#user-defined-infix-fixity)

A production DBMR migration may need a historical package snapshot and the application’s private packages. In the two-branch filing example, `codp` selects both worktrees, the reader opens the saved graph under the old schema, and the command publishes a converted graph under the current schema. [Production migration acceptance](design/CodProjectStructureAndPkgMgmt.md#production-migration-acceptance) · [Historical package snapshots](design/CodProjectStructureAndPkgMgmt.md#historical-package-snapshots)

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
