# CoD language design

[Released specification](https://github.com/e-wrks/cod-lang/releases/latest) · [Working specification](spec/README.md) · [Compiler](#compiler-repositories) · [Editor support](#toolchain-distribution-and-editor-integrations) · [Working papers](#working-papers) · [Contributing](#contributing)

CoD is a programming language designed to let people trace business rules to native execution and follow a result back to the rules that produced it.

The [CoD manifesto](design/Manifesto.md) describes [three stages](docs/Glossary.md#design-stages) toward this goal. In CoD¹, a human and an agent work together as the [domain author](docs/Glossary.md#domain-author). They write the [interpreter](docs/Glossary.md#hlvm) that defines what each domain operation means and the programs that connect those operations in a typed [program graph](docs/Glossary.md#program-graph). The design calls for the agent to render the graph as an [interactive 2D view](design/SemanticEditing.md#interactive-review) so the human can try cases and review changes.

Domains can develop their own [database solutions](docs/Glossary.md#dsds) and agree on the meaning of shared objects, relationships and facts through [ontology databases](design/DomainLanguageDesign.md#shared-ontology-databases-across-domains). Local programs can open a [disk-backed memory region (DBMR)](docs/Glossary.md#dbmr) read-only and query its published graph directly.

## Specification and design

- **Check a released contract.** Read the [v0.13.1 specification](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/README.md) and its [release notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.13.1). The [release history](https://github.com/e-wrks/cod-lang/releases) links earlier versions.
- **Follow current work.** The [working specification](spec/README.md) on `main` tracks ongoing changes and marks proposals explicitly. The [design index](design/README.md) explains the motivating cases, alternatives and open questions.
- **Read and write CoD.** Start with [Idiomatic CoD](docs/IdiomaticCoD.md), the [syntax showcase](examples/syntax/showcase.cod) and the [glossary](docs/Glossary.md).

When comparing examples, check the source version. Since [v0.5.0](https://github.com/e-wrks/cod-lang/releases/tag/v0.5.0), [generic declarations](spec/Calls.md#declaration-and-call-clauses) use `∀[T]` or `forall [T]`. A call can supply an explicit argument with `identity(42) where [UInt64]`. For an experiment, use the compiler revision and source spelling its author tested.

## Working papers

The most mature drafts come first. Maturity is an editorial judgment about how far each paper develops and tests its main claim. For implementation coverage, see the [bootstrap compiler workloads](https://github.com/e-wrks/cod-seed/blob/main/workloads/README.md) and [production compiler milestones](https://github.com/e-wrks/cod#milestones).

| Paper | Research question | Maturity |
| --- | --- | --- |
| [Composable Parsing in CoD — What the Grammar Author Writes and What the Parser Must Remember](https://github.com/e-wrks/cod-effects/blob/main/papers/ComposableParsing.md) | What state must a parser keep so that authors can change rules locally, recover from errors and bound native stack use? | **Evaluated draft** · Grammar edits, recovery traces, stack, storage and timing measurements |
| [Algebraic Effects Is All You Need — Software Defined HLVMs](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md) | When can a prebuilt interpreter execute a new graph of domain operations, and which choices survive after the builder returns? | **Developed draft** · A running grammar interpreter and hand-derived fare traces for callbacks and saved plans |
| [OsOP & COP — Objects-Oriented Programming · Capability-Oriented Programming Revisited](https://github.com/e-wrks/cod-effects/blob/main/papers/OsOP.md) | What can independently authored objects do together, and which effects may invoking the result require? | **Developed draft** · Typed model and a retry experiment where the result and cursor agree but the calls differ |
| [The Cost of Composition — When M × N becomes M + N](https://github.com/e-wrks/cod-effects/blob/main/papers/CostOfComposition.md) | When can authors add an operation or a scope without writing an adapter for every new pair? | **Developed draft** · Proof of a bound on authored routing code, including explicit interaction rules |
| [Memory Management at the Right Granularity — Coarse-Grained Ownership Tracking](https://github.com/e-wrks/cod-mem-mgmt/blob/main/papers/CoarseGrainedOwnership.md) | Which objects can retire together, and how long must they stay live when stored references force them to share an owner? | **Developed draft** · Tight bound on excess retention and a fragmentation counterexample |
| [Closures Are a Poor Man’s Objects — Direct Lexical Access is all you need](https://github.com/e-wrks/cod-effects/blob/main/papers/ClosuresAreAPoorMansObjects.md) | Why can inlining a two-line helper send both messages to the last recipient? | **Developed draft** · Python and CoD¹ notification examples comparing private and shared state |
| [Effectful Lambda — The Ultimate Union of Values, Invaluables, and Effects](https://github.com/e-wrks/cod-effects/blob/main/papers/EffectfulLambda.md) | How can identical requests end different games, and when can cleanup keep a score from reaching its caller? | **Developed draft** · Mutable slot identity, live return destinations and cleanup failures |
| [Domain-Specific Database Solutions in CoD — Direct Access and Native DML with DBMR](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md) | Which guarantees follow from a persistent graph, and which require transaction and recovery rules? | **Developed draft** · Draft 5 covers a saved catalog and a proposed DML service |
| [Closed Event Pipelines — Typed Feedback and Nonlocal Return](https://github.com/e-wrks/eps/blob/main/papers/ClosedEventPipelines.md) | How can two filters emit the same items yet disagree on whether the producer should continue? | **Early draft** · Proposed stage signatures and a seat search tracing feedback, return and cleanup |
| [A Vocabulary for Propagating Event Effects — Composing Domain Rules with Open Event Sinks](https://github.com/e-wrks/eps/blob/main/papers/EventEffectPropagation.md) | Which events can a rule observe across a queue or during a simultaneous update? | **Early draft** · Paired event histories and a proposed delivery protocol |
| [Objects Are a Poor Man’s Closures](https://github.com/e-wrks/cod-effects/blob/main/papers/ObjectsAreAPoorMansClosures.md) | Who should hear about a room change if enrolment changes between approval and delivery? | **Early draft** · CoD² roster counterexample. Translation and a preservation proof remain open |
| [Parallel Worlds, Shared Vocabulary — Fusing a Reasonable World from Isolated Parallel Worlds](https://github.com/e-wrks/cod-effects/blob/main/papers/Fuse-A-Reasonable-World-From-Isolated-Parallel-Worlds.md) | What must two libraries agree on to work together if each can extend the same pricing model independently? | **Opening draft** · A shipping example distinguishes rate table updates from changes in method selection |

### Effects, composition and parsing

[cod-effects](https://github.com/e-wrks/cod-effects) collects the papers and companion programs on effects and parsing. The [shipment example](https://github.com/e-wrks/cod-effects/blob/main/applications/monad/README.md) compares a client of the bundled `monad` library with explicit calls.

### Memory, persistent data and events

- [cod-mem-mgmt](https://github.com/e-wrks/cod-mem-mgmt) · [Allocator reuse](https://github.com/e-wrks/cod-mem-mgmt/blob/main/experiments/reuse/README.md)
- [dsds](https://github.com/e-wrks/dsds) · [Saved catalog](https://github.com/e-wrks/dsds/blob/main/examples/saved-catalog/native-saved-catalog-rows.cod) · [Service design](https://github.com/e-wrks/dsds/blob/main/docs/BuildingADatabaseServiceInCoD.md)
- [eps](https://github.com/e-wrks/eps) · [Seat search](https://github.com/e-wrks/eps/blob/main/examples/seats.cod) · [Event ingress](https://github.com/e-wrks/eps/blob/main/examples/ingress.cod)

## Compiler repositories

### Bootstrap compiler

[cod-seed](https://github.com/e-wrks/cod-seed) contains the [C++ seed](https://github.com/e-wrks/cod-seed/tree/main/seed) and the [booter written in CoD](https://github.com/e-wrks/cod-seed/blob/main/booter/README.md). The seed translates trusted source into LLVM IR and C provider declarations. It builds the first booter. The booter checks CoD source, including its own, and builds a successor. See [compiler engineering decisions](https://github.com/e-wrks/cod-seed/blob/main/design/README.md) for both stages.

On Linux x86-64, follow the [build and self-check instructions](https://github.com/e-wrks/cod-seed#build-on-linux-x86-64), then [run the stored grammar example](https://github.com/e-wrks/cod-seed#run-a-workload) in a fresh directory. The program publishes two grammars, reopens them read-only and parses into independent tree owners. The [expected results](https://github.com/e-wrks/cod-seed/blob/main/workloads/level-3/stored-expression-rule/README.md) cover both 32-bit and 64-bit regional references.

The [workload index](https://github.com/e-wrks/cod-seed/blob/main/workloads/README.md) groups focused language checks, native interfaces and application scenarios by level. Some comparisons use a separate experimental build. Check the workload's instructions for the compiler it exercises. Follow [cod-seed releases](https://github.com/e-wrks/cod-seed/releases) for bootstrap milestones.

### Planned production tools

The [current goal](design/ProductionCompilerRoadmap.md#independent-self-hosting) is for the production compiler to build its own successor. The [production lexer and parser](design/ProductionCompilerRoadmap.md#the-production-parser) come first, driven by the compiler's own sources and dependencies. The [CoD seed translator](design/ProductionCompilerRoadmap.md#building-from-haskell) will use Haskell and Megaparsec to generate C++ for the [shared Clang++ toolchain](design/NativeInterop.md#native-package-providers-for-nominal-regions). The earlier Lean seed, C++ seed and CoD booter remain available for comparison. Lean work is confined to [CoD IR design and proofs](design/CoDIR.md).

The production commands share a [pcl-based CoD frontend](design/ProductionCompilerRoadmap.md#the-production-parser), [one initial backend](design/ProductionCompilerRoadmap.md#two-commands-from-the-first-milestone) and a [dependency cache](design/ProductionCompilerRoadmap.md#package-cache). Each invocation processes the package being edited from source. A scientific data explorer then drives `julia.cod`, `BUI.cod` and `Bokeh.cod`. The [multi-process REPL](design/ProductionCompilerRoadmap.md#interactive-cod) follows working linked plots.

[`e-wrks/cod`](https://github.com/e-wrks/cod) starts with [greenfield compiler design](design/ProductionCompilerRoadmap.md#production-greenfield-development). It is the home of [four commands](docs/Glossary.md#project-and-tools). `cod` will compile and run an entry on the host. `cfe` will save an executable for the host or a supported cross target without running it. `codp` will manage packages, and `ffe` will format source.

The `cod-seed` tools use [manually prepared package roots](design/CodProjectStructureAndPkgMgmt.md#directory-layout). The production package design lets an agent [select a managed stable schema alongside an edited worktree](design/CodProjectStructureAndPkgMgmt.md#keeping-production-and-experiments-in-one-build). In the [ontology experiment](design/DomainLanguageDesign.md#trying-a-new-ontology-against-production-data), the team validates a proposed change on a small batch and verifies the migration at scale while the stable system continues to serve orders.

The production distribution will include the [standard operator vocabulary](spec/Source.md#user-defined-infix-fixity), with precedence levels at multiples of 100 to leave intermediate ranks for other vocabularies. The `e-wrks/cod` repository will use the same graded `workloads/` layout as `cod-seed`.

## Toolchain distribution and editor integrations

**Available now.** [cod-mate](https://github.com/e-wrks/cod-mate) provides a [Zed syntax preview](https://github.com/e-wrks/cod-mate/blob/main/editors/zed/README.md) for `.cod` files on macOS and Linux. It offers Tree-sitter highlighting, bracket matching and an optional CoD Dark theme. Try the [syntax showcase](examples/syntax/showcase.cod) and [edge cases](examples/syntax/weirdo.cod). The preview recognizes tokens and balanced groups. The compiler checks whether a declaration is valid.

**Planned.** `cod-mate` will provide the `codup` installer, the CoD language server and Visual Studio Code integrations. `codup` will distribute the matching LLDB command-line debugger and [`lldb-dap` debug adapter](https://lldb.llvm.org/use/lldbdap.html).

Zed and VS Code will share [one highlighting service](design/ProductionCompilerRoadmap.md#highlight-a-revision-in-two-stages).
The production parser supplies syntax even while a file is incomplete. The source module's
analysis then refines the same occurrences. Keep the Zed preview working. Limit native editor
support to [needs demonstrated in each editor](https://github.com/e-wrks/cod-mate#editor-integrations).
Offer [whole-document formatting only](docs/IdiomaticsGuideline.md#formatting-a-whole-document).
For an unsaved buffer, the planned adapters send the entire revision to
[`ffe -`](docs/IdiomaticsGuideline.md#using-the-formatter-command). After a successful
exit they can apply the full result with smaller edits on that same revision.

The VS Code plan calls for four independently installable extensions and an [extension pack](https://code.visualstudio.com/api/references/extension-manifest#extension-packs) that installs all four.

| Extension | Responsibility |
| --- | --- |
| Language support | Register `.cod` files and provide the native editing support needed in VS Code. |
| Formatter | Run the installed `ffe` command on the entire document. |
| Language server client | Connect VS Code to the CoD language server over LSP, including both highlighting stages. |
| Debugger | Use `lldb-dap` to launch programs, set source breakpoints, step and inspect variables. |

<details>
<summary>Source-level debugging requirements for the production compiler</summary>

For ELF targets, emit DWARF with `.cod` line mappings, lexical scopes, types and variable locations. Verify breakpoints, source stepping and inspection of named variables in LLDB.

For `here` callbacks, including nested and synchronously forwarded calls, resolve each [directly accessed binding](design/CallableViewsAndCaptures.md#here-callables-and-direct-lexical-access) in its defining activation. Locate each movable slot or referent against its owner's current backing. Test two live recursive activations, backing relocation, place aliases and [reference rebinding](design/RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator).

A [hardware watchpoint](https://lldb.llvm.org/cpp_reference/classlldb_1_1SBValue.html) watches a native address. If the backing moves, rearm the watchpoint at the new address.

</details>

## Contributing

You and your agent can contribute whether or not you belong to the `e-wrks` organization. A small program that exposes an ambiguity is useful on its own.

- **Show what matters to you.** Give your agent the program, the result you expected and what you observed. Ask it to find the relevant [released rule](https://github.com/e-wrks/cod-lang/releases/latest), compare the [working text](spec/README.md) and reduce the example. Check that the smaller program still demonstrates your problem.
- **Discuss a language change.** Search the [issues](https://github.com/e-wrks/cod-lang/issues) and [pull requests](https://github.com/e-wrks/cod-lang/pulls). Add your example to a matching discussion or open an issue if needed. Include a case the rule should accept and one it should reject. For a compiler or editor problem, report the version, command and output in [cod-seed](https://github.com/e-wrks/cod-seed/issues) or [cod-mate](https://github.com/e-wrks/cod-mate/issues).
- **Prepare a focused change.** Put the rule in the [specification](spec/README.md), examples and rationale in [design](design/README.md), and terminology or guidance in [docs](docs/). Ask your agent to check related examples and links. Review the diff yourself and distinguish results you reproduced from predictions.
- **Send a pull request.** If you have write access, push a topic branch here. Otherwise [fork cod-lang](https://github.com/e-wrks/cod-lang/fork) and push the branch to your fork. Open a [pull request](https://github.com/e-wrks/cod-lang/compare) targeting `main` in `e-wrks/cod-lang`. Link any relevant discussion and describe what you checked.
