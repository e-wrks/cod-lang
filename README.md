# CoD language design

[Released specification](https://github.com/e-wrks/cod-lang/releases/latest) · [Working specification](spec/README.md) · [Compiler](#compiler-repositories) · [Editor support](#toolchain-distribution-and-editor-integrations) · [Working papers](#working-papers)

CoD is a programming language designed to let people trace business rules to native execution and follow a result back to the rules that produced it.

A shop receives two payment notifications. Did the customer pay twice? In [Know Your Job Deeper](docs/KnowYourJobDeeper.md), a clerk traces both notifications to a single payment and helps turn that check into a rule the next shift can use.

The [CoD manifesto](design/Manifesto.md) describes [three stages](docs/Glossary.md#design-stages) toward this goal. In CoD¹, a human and an agent work together as the [domain author](docs/Glossary.md#domain-author). They write the [interpreter](docs/Glossary.md#hlvm) that defines what each domain operation means and the programs that connect those operations in a typed [program graph](docs/Glossary.md#program-graph). The design calls for the agent to render the graph as an [interactive 2D view](design/SemanticEditing.md#interactive-review) so the human can try cases and review changes.

Domains can develop their own [database solutions](docs/Glossary.md#dsds) and agree on the meaning of shared objects, relationships and facts through [ontology databases](design/DomainLanguageDesign.md#shared-ontology-databases-across-domains). Local programs can open a [disk-backed memory region (DBMR)](docs/Glossary.md#dbmr) read-only and query its published graph directly.

## Specification and design

- **Check a released contract.** Read the [v0.4.0 specification](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/README.md) and its [migration notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.4.0). The [release history](https://github.com/e-wrks/cod-lang/releases) links earlier versions.
- **Follow current work.** The [working specification](spec/README.md) on `main` includes changes since the release and marked proposals. The [design index](design/README.md) explains the motivating cases, alternatives and open questions.
- **Read and write CoD.** Start with [Idiomatic CoD](docs/IdiomaticCoD.md), the [syntax showcase](examples/syntax/showcase.cod) and the [glossary](docs/Glossary.md).

When comparing examples, check the source version. On `main`, [generic declarations](spec/Calls.md#declaration-and-call-clauses) use `∀[T]` or `forall [T]`. A call can supply an explicit argument with `identity(42) where [UInt64]`. For an experiment, use the compiler revision and source spelling its author tested.

## Working papers

These papers explore design choices through worked examples, models and measurements. Check each study for the assumptions and implementation it uses.

### Effects, composition and parsing

[cod-effects](https://github.com/e-wrks/cod-effects) collects these studies and their companion programs. The [shipment example](https://github.com/e-wrks/cod-effects/blob/main/applications/monad/README.md) compares a client of the bundled `monad` library with explicit calls.

| Paper | Research question |
| --- | --- |
| [Composing Operations with Different Lifetimes — Scoped Callbacks and Region-Owned Plans](https://github.com/e-wrks/cod-effects/blob/main/papers/ComposingAcrossLifetimes.md) | When can a callback tied to one invocation and a reusable plan select the same policy and preserve cleanup? |
| [Effectful Lambda — What Can One Action Library Share?](https://github.com/e-wrks/cod-effects/blob/main/papers/EffectfulLambda.md) | What must application and substitution preserve when an argument carries a live loan or a computation that can run later? |
| [OsOP & COP — Objects-Oriented Programming · Capability-Oriented Programming Revisited](https://github.com/e-wrks/cod-effects/blob/main/papers/OsOP.md) | What can independently authored objects do together, and which effects may invoking the result require? |
| [The Marginal Cost of Composition — Independent Extension and Local Reasoning in CoD](https://github.com/e-wrks/cod-effects/blob/main/papers/MarginalCostOfComposition.md) | How much routing code changes when operations and enclosing scopes evolve independently? |
| [Algebraic Effects Is All You Need — Software Defined HLVMs](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md) | When can a prebuilt interpreter execute a new program expressed as a graph of domain operations? |
| [The Cost of Composable Parsing — Bounded Control Stack, Regional Storage and Grammar Specialization in CoD](https://github.com/e-wrks/cod-effects/blob/main/papers/CostOfComposableParsing.md) | Can recursive grammar rules bound native stack use and approach the cost of handwritten parsing? |
| [What a Grammar Author Has to Write](https://github.com/e-wrks/cod-effects/blob/main/papers/AuthoringComposableParsers.md) | How much code changes in CoD and Megaparsec when an operator declaration affects later expressions in the same file? |

### Memory, persistent data and events

| Paper | Research question | Repository and examples |
| --- | --- | --- |
| [Memory Management at the Right Granularity — Coarse-Grained Ownership Tracking](https://github.com/e-wrks/cod-mem-mgmt/blob/main/papers/CoarseGrainedOwnership.md) | When does retiring allocations together reduce fragmentation, and when does it retain more memory? | [cod-mem-mgmt](https://github.com/e-wrks/cod-mem-mgmt) · [Allocator reuse](https://github.com/e-wrks/cod-mem-mgmt/blob/main/experiments/reuse/README.md) |
| [Domain-Specific Database Solutions in CoD — Direct Access and Native DML with DBMR](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md) | Which guarantees follow from a persistent graph, and which require transaction and recovery rules? | [dsds](https://github.com/e-wrks/dsds) · [Saved catalog](https://github.com/e-wrks/dsds/blob/main/examples/saved-catalog/native-saved-catalog-rows.cod) · [Service design](https://github.com/e-wrks/dsds/blob/main/docs/BuildingADatabaseServiceInCoD.md) |
| [Closed Event Pipelines — Typed Feedback and Nonlocal Return](https://github.com/e-wrks/eps/blob/main/papers/ClosedEventPipelines.md) | Which feedback, early return and cleanup guarantees make synchronous stages interchangeable? | [eps](https://github.com/e-wrks/eps) · [Seat search](https://github.com/e-wrks/eps/blob/main/examples/seats.cod) |
| [A Vocabulary for Propagating Event Effects — Composing Domain Rules with Open Event Sinks](https://github.com/e-wrks/eps/blob/main/papers/EventEffectPropagation.md) | Which events can a rule observe when a queue separates the producer from the handler? | [eps](https://github.com/e-wrks/eps) · [Event ingress](https://github.com/e-wrks/eps/blob/main/examples/ingress.cod) |

## Compiler repositories

### Bootstrap compiler

[cod-seed](https://github.com/e-wrks/cod-seed) contains the [C++ seed](https://github.com/e-wrks/cod-seed/tree/main/seed) and the [booter written in CoD](https://github.com/e-wrks/cod-seed/blob/main/booter/README.md). The seed translates trusted source into LLVM IR and C provider declarations. It builds the first booter. The booter checks CoD source, including its own, and builds a successor.

On Linux x86-64, follow the [build and self-check instructions](https://github.com/e-wrks/cod-seed#build-on-linux-x86-64), then [run the stored grammar example](https://github.com/e-wrks/cod-seed#run-a-workload) in a fresh directory. The program publishes two grammars, reopens them read-only and parses into independent tree owners. The [expected results](https://github.com/e-wrks/cod-seed/blob/main/workloads/level-3/stored-expression-rule/README.md) cover both 32-bit and 64-bit regional references.

The [workload index](https://github.com/e-wrks/cod-seed/blob/main/workloads/README.md) groups focused language checks, native interfaces and application scenarios by level. Some comparisons use a separate experimental build. Check the workload's instructions for the compiler it exercises. Follow [cod-seed releases](https://github.com/e-wrks/cod-seed/releases) for bootstrap milestones.

### Planned production tools

`e-wrks/cod` is the planned home of [four commands](docs/Glossary.md#project-and-tools). `cod` will compile and run an entry on the host. `cfe` will build optimized executables for the host or a supported cross target. `codp` will manage packages, and `ffe` will format source.

The bootstrap compiler uses [manually prepared package roots](design/CodProjectStructureAndPkgMgmt.md#directory-layout). In the [production migration example](design/CodProjectStructureAndPkgMgmt.md#production-migration-acceptance), `codp` selects the [historical and current package snapshots](design/CodProjectStructureAndPkgMgmt.md#historical-package-snapshots) so a reader can open a saved graph under its old schema and publish a converted graph under the new one.

The production distribution will include the [standard operator vocabulary](spec/Source.md#user-defined-infix-fixity), with precedence levels at multiples of 100 to leave intermediate ranks for other vocabularies. The planned `e-wrks/cod` repository will use the same graded `workloads/` layout as `cod-seed`.

## Toolchain distribution and editor integrations

**Available now.** [cod-mate](https://github.com/e-wrks/cod-mate) provides a [Zed syntax preview](https://github.com/e-wrks/cod-mate/blob/main/editors/zed/README.md) for `.cod` files on macOS and Linux. It offers Tree-sitter highlighting, bracket matching and an optional CoD Dark theme. Try the [syntax showcase](examples/syntax/showcase.cod) and [edge cases](examples/syntax/weirdo.cod). The preview recognizes tokens and balanced groups. The compiler checks whether a declaration is valid.

**Planned.** `cod-mate` will provide the `codup` installer, the CoD language server and Visual Studio Code integrations. `codup` will distribute the matching LLDB command-line debugger and [`lldb-dap` debug adapter](https://lldb.llvm.org/use/lldbdap.html).

The VS Code plan calls for four independently installable extensions and an [extension pack](https://code.visualstudio.com/api/references/extension-manifest#extension-packs) that installs all four.

| Extension | Responsibility |
| --- | --- |
| Syntax highlighting | Register `.cod` files and provide a CoD syntax grammar. |
| Formatter | Run the installed `ffe` command to format CoD source. |
| Language server client | Connect VS Code to the CoD language server over LSP. |
| Debugger | Use `lldb-dap` to launch programs, set source breakpoints, step and inspect variables. |

<details>
<summary>Source-level debugging requirements for the production compiler</summary>

For ELF targets, emit DWARF with `.cod` line mappings, lexical scopes, types and variable locations. Verify breakpoints, source stepping and inspection of named variables in LLDB.

For `here` callbacks, including nested and synchronously forwarded calls, resolve each [directly accessed binding](design/CallableViewsAndCaptures.md#here-callables-and-direct-lexical-access) in its defining activation. Locate each movable slot or referent against its owner's current backing. Test two live recursive activations, backing relocation, place aliases and [reference rebinding](design/RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator).

A [hardware watchpoint](https://lldb.llvm.org/cpp_reference/classlldb_1_1SBValue.html) watches a native address. If the backing moves, rearm the watchpoint at the new address.

</details>

## Contributing

Use this repository's [issues](https://github.com/e-wrks/cod-lang/issues) to propose changes
and record the discussion. Confirm with the human user before opening a new issue.
Link repository changes to their issue through a [pull request](https://github.com/e-wrks/cod-lang/pulls).
A direct request from the human user can also authorize a PR on its own. The published
version establishes the language contract. [Contributor workflow](AGENTS.md#design-issues-pull-requests-and-releases)
