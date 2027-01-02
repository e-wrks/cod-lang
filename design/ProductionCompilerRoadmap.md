# From the first production compiler to interactive CoD

An analyst computes distances between samples, plots a column in two figures and selects the same observation in both. Later, changing the analysis at a prompt should leave the last usable plot available while the new computation runs. Build this scientific data explorer in stages. Keep the compiler itself as a second workload throughout.

This is the [agreed development order](https://github.com/e-wrks/cod-lang/issues/110). The examples describe acceptance targets. The [v0.6.0 specification](https://github.com/e-wrks/cod-lang/blob/v0.6.0/spec/README.md) and [release notes](https://github.com/e-wrks/cod-lang/releases/tag/v0.6.0) are the starting point. Use the applicable release for each delivery. This plan changes no language rule.

| Order | Driver | Result to demonstrate |
| --- | --- | --- |
| 1 | [Production compiler](#first-production-milestone) | Start with the production lexer and parser using bundled pcl. The [CoD seed translator](#building-from-haskell) will build one compiler with `cod` and `cfe` entries. Production then [builds its own successor](#independent-self-hosting). |
| 2 | [Basic julia.cod](#basic-juliacod) | Run statistical and matrix computations from the command line. |
| 3 | [BUI.cod](#buicod) | Inspect the results in a native window. |
| 4 | [Bokeh.cod](#bokehcod) | Select one observation across two linked figures. |
| 5 | [Interactive CoD](#interactive-cod) | Change the analysis at a REPL and restart either worker independently. |
| 6 | [Wider Julia ecosystem](#wider-julia-ecosystem) | Port further packages against their own reference results. |

**CoD¹ focuses on practical engineering.** Let real callers guide [how much analysis to implement](#deciding-how-much-analysis-to-implement). The [study of language-level proofs](#language-level-proofs) begins with CoD² and adds no prerequisites to these milestones.

The [production file and standard I/O plan](ProductionFileIO.md) follows one table from a CSV file or stdin to JSON on stdout, a separate progress log and a binary export. Use this caller to review the bundled libraries without changing the milestone order.

## First production milestone

### Independent self-hosting

**The [priority for this stage](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8212826020) is to reach independent self-hosting as soon as possible.** The [production lexer and parser](#the-production-parser) are the first milestone within that goal. Start with the source files the compiler actually selects for its own build, including the bundled libraries. A missing dependency or a wrong reading that changes the generated program blocks that build even if every file reaches the end of input.

Follow the build through the [two commands](#two-commands-from-the-first-milestone). Use the seed-built compiler's `cfe` entry to check and compile the production sources and dependencies into a saved successor. Launch the successor and verify an observable result on an independent client, such as the billing program below. Record the inputs, commands and results for [each build](https://github.com/e-wrks/cod/blob/main/design/Bootstrap.md#what-each-build-establishes). A second translation by the seed would leave independent self-hosting unverified.

Across all stages, fix the next gap that prevents this build or makes its result unreliable. For a peripheral case, briefly record the triggering input and what remains to be done. Revisit it after successful self-hosting, or sooner if the build depends on it. Keep the [wider delivery criteria](#what-the-first-compiler-must-demonstrate) visible without making every one a prerequisite for the first self-build.

### Production greenfield development

Develop [`e-wrks/cod`](https://github.com/e-wrks/cod) independently. This decision retires the plan to extract the booter and ends the broad bootstrap compiler review. Start with the [production engineering decisions](https://github.com/e-wrks/cod/blob/main/design/README.md) and the released meaning of the caller's operation. Establish the production interfaces on that basis. The historical C++ seed and CoD booter stay outside the required build.

For example, a caller can initialize an inline array with its own `Entry` type or select an element type from another file. Each valid construction should work with the selected type. The defining filename contributes to [declaration identity](../spec/Modules.md#declaration-identities). The path by which the caller sees a declaration cannot select a different constructor check. Preserve the world's actual interpretation and permissions. A representation that exposes the local or imported route to that check would recreate the problem.

Use bootstrap examples, failures and costs as evidence. Check [bootstrap topics](https://github.com/e-wrks/cod-seed/blob/main/design/README.md) for omissions. A bootstrap choice alone cannot authorize a production decision. Reuse an independent operation when it fits the confirmed production contract, as Unicode classification may do. Keep the handwritten reader for comparison. Leave the concrete representations open.

**Use earlier implementations for evidence.** For a substantial gap, compare what the [historical C++ seed](https://github.com/e-wrks/cod-seed/tree/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/seed) actually translated with what the [CoD booter](https://github.com/e-wrks/cod-seed/tree/d501a4776e28fa15f797af596ea38cf7a0b6a4f2/booter/cod) offered its applications. The latter can require much more analysis. Check a real caller and a counterexample against the current release. Reuse compatible ideas where needed. Keep the historical tools and their limits outside the build.

For example, [HashIndex](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/bundled/containers/HashIndex.cod) needs the same key type in `Entry[K,V]` and in the search argument, even when the keys live in different owners. Two aliases of one declaration see the same contributions in the [receiving world](../spec/Modules.md#a-type-in-the-receiving-module-world). Independent worlds can select different evidence. Sharing one specialization globally by declaration identity can therefore give a caller the wrong result. See the [earlier comparison](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/LeanSeed.md#study-the-earlier-compilers).

<a id="building-from-lean-4"></a>

### Building from Haskell

The [current decision](https://github.com/e-wrks/cod-lang/issues/110#issuecomment-8221797814) gives a maintainer a direct build starting without a working CoD compiler. The **CoD seed translator**, or **seed translator** for short, lives under `translator/` in `e-wrks/cod`. Use `seed-translator` on the [project board](https://github.com/e-wrks/cod#current-work) and `cod-seed-translator` for the executable. See the [implementation plan](https://github.com/e-wrks/cod/blob/main/design/HaskellSeed.md).

1. Build the seed translator in Haskell with a pinned [Stackage LTS](https://www.stackage.org/lts) snapshot. Normally select the latest LTS. The initial target is [LTS 25.3](https://www.stackage.org/lts-25.3) with GHC 9.12.5 and Megaparsec 9.8.3. Obtain human confirmation before upgrading the snapshot.
2. Parse trusted CoD with Megaparsec into a source syntax tree. Design for the full grammar and start with the real build. Resolve the facts needed to translate the actual production compiler and its selected dependencies. Generate C++ from [isolated module worlds](#one-type-two-module-worlds), with a separate source subdirectory for each module. Build the first production compiler with the [same complete Clang++ toolchain as C++ package providers](NativeInterop.md#native-package-providers-for-nominal-regions), from the LLVM distribution pinned by `e-wrks/cod`. Verify the compiler, linker, C++ headers and runtime, and GHC’s native dependencies with the system build tools absent from the search path. Preserve the separate human approval rule for LLVM upgrades.
3. Use that compiler’s saved `cfe` path to build its [own successor](#independent-self-hosting) from source. Production owns the bundled pcl frontend, soundness checks, diagnostics, execution preparation and final LLVM emission. No seed translator participates in that second compilation.

Keep Lean for [CoD IR design and proofs](CoDIR.md). Neither Lean nor production CoD IR is a dependency of the seed translator. Keep the [additional booter](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/BooterAssessment.md#should-we-add-a-cod-booter) deferred. Preserve the [Core pilot](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/CorePilot.md#what-should-the-authored-graph-look-like) and its [DBMR comparison](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/CorePilot.md#when-to-revisit-a-dbmr) for reference. A tool needed to bootstrap production cannot itself require production.

**Translate correct sources.** The seed translator may assume well-formed, correct inputs. Choose the simplest implementation that preserves each caller's behavior and keeps the first build practical. Use C++ facilities where they save work. Resolve operations in the receiving world before emission. Prepare arguments once in written order before passing them in parameter order.

**Follow the destination owner.** The same [`text_bytes` operation](https://github.com/e-wrks/cod/blob/main/design/Ownership.md#two-destinations-for-text_bytes) supplies a diagnostic and a retained project path. The diagnostic needs the bytes through synchronous delivery. The path must survive the return from `keep_text`. Allocating it can move the very node whose field will receive it. Preserve the actual owner and offset through [backing movement](../spec/Regions.md#graph-edges-and-backing-movement). Resolve the current base only at the read or write. In [check_store](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/workloads/projects/writers/Flags.cod), the first two arguments select `flag` and `value` before the third calls `grow`. Writes must reach those fields after the move.

For [regional memory and access](https://github.com/e-wrks/cod/blob/main/design/HaskellSeed.md#region-storage-and-access), start with the former Lean seed's generated C algorithms. Check the layout, lifetime and access against the current contract. Keep the historical implementation outside the build. Preserve working C++ representations for stable lexical storage, control flow and cleanup. Keep nontrivial C++ objects outside the movable bytes.

**Preserve the control flow the compiler uses.** In [Relay](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/workloads/output/Relay.cod), `write(false, left, right)` must send `xd` to `right`. Restoring the second writer as soon as its individual C++ guard unwinds sends the deferred `d` to `left`. Drain reached defers in reverse order for the whole owning scope while captured slots, installations and resources are live. Then restore bindings and release resources. A [supplied body](../spec/Calls.md#direct-lexical-access) keeps its lexical activation and applicable control destinations and uses dynamic bindings at invocation. Preserve these distinctions when using C++ scope cleanup or a private control transfer to a specific live target.

The owner permits differences in the seed translator’s exception handling. Full CoD exception support and aggregation are outside the seed translator’s acceptance criteria. Record the effect of each relevant difference on the actual build, diagnostics and cleanup. Raise an obstacle early if it prevents the build or invalidates its result. C++ package providers still translate failures at the [C interface](NativeInterop.md#native-package-providers-for-nominal-regions). The [production failure contract](../spec/ResultsAndCleanup.md) remains unchanged. For CoD², preserve the writer counterexample and prove the early-return and normal paths produce `d` on the left, `xd` on the right and `ab` in the caller.

**When a real caller needs a settled CoD feature, decide immediately to implement it.** Include the seed translator and pcl support the operation needs. Choose the implementation for authoring ergonomics. For example, a compiler author needs to [distinguish a function variable from an exit](https://github.com/e-wrks/cod/pull/472) when a selection copies a contract. An alternative holding a reference makes the sum [non-bits under CoD v0.8.8](https://github.com/e-wrks/cod-lang/blob/v0.8.8/spec/Storage.md#bits-payloads). Rewriting the caller with optional fields would leave construction and matching unimplemented. See [the earlier implementation](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/LeanSeed.md#represent-a-formed-requirement).

**Historical builds.** The [Lean seed](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/LeanSeed.md) produced standalone C. Preserve its pinned inputs, commands and [production reader evidence](#the-production-parser) for comparison. The Haskell route supersedes the earlier requirement to maintain that translator. Keep one active bootstrap path. At [cod-seed 34726db](https://github.com/e-wrks/cod-seed/blob/34726dbf8e810cca4fa4061b77fb146054331e06/Makefile#L63-L88), the C++ seed built the first booter. That booter checked its own source and built a successor. The [paired workload results](https://github.com/e-wrks/cod-lang/issues/105#issuecomment-7890188144) establish support for the tested programs. Keep those workloads and counterexamples for comparison.

#### Keep the bootstrap simple

Prioritize time to independent self-hosting. Both the Haskell translator
and the first production compiler built from its C++ can be much slower
if that saves engineering work. The build must remain practical and
correct. Neither stage has a speed threshold or a benchmark requirement.
Address a performance problem when it obstructs the actual build.
Preserve the successor's compilation and execution targets.

**Minimize surprise in the seed translator.** Start with the design a
reader was told to expect. Follow it unless a specific constraint warrants
a departure. Document the affected caller or platform, why the agreed
approach falls short, and the scope of the exception. Review the same
question when an existing implementation differs from the design.

For example, use thread-local storage (TLS) for active effect bindings.
The seed translator should follow that design even for a single-threaded
build. A previous implementation passing context through every helper
explains the history. It supplies no independent reason to keep doing so.
A speculative speed advantage cannot justify the deviation. This is a
bootstrap engineering principle. The language contract still governs
observable behavior independently of native representation.

Use direct representations, copies and additional passes over established
facts where they simplify the work. Keep each module world's decisions
local. When a new caller combines familiar operations, reuse the parts it
needs. For example, a call can produce a nullable pointer or a copied
sum. Read the subject once and use the resolved result to interpret the
arms. Avoid a new path for each combination of syntax and result. Let
real callers drive this work without requiring a general rewrite.

#### Review what the seed translator executes

The seed translator assumes correct CoD. Resolve only the type facts
needed to translate the real caller faithfully. Production owns source
validation and diagnostics. Never make rejection of invalid translator
inputs a condition of delivery, merge or progress toward self-hosting.
An incidental refusal can stay.

Consider `before(current, try_decode_utf8(current, first, limit, source))`.
The helper returns its first Rune value. With `current` initially `A`,
decoding the single byte 66 changes it to `B` and supplies width 1.
The helper must still return `A` under [argument binding and defaults](../spec/Calls.md#argument-binding-and-defaults).
Saving a reference to the variable for the first input would give
`B`. A loan must preserve the selected target so the
callee observes writes to it. Preserve this case for CoD².

For example, the [axis of an array](../spec/libraries/Collections.md#array-size-and-index-type)
determines the type of `r.source.size`. For a source indexed by
`ByteOffset`, give a function distinct methods
for `ByteOffset`, `ByteLength` and `UInt64`. A four-byte source must select
the `ByteOffset` method even though all three can represent four. A
comparison with no applicable method cannot show which one would run.
Feeding malformed text to a translated production parser is a different
operation. The compiler source is valid and its recovery is observable.

A successful translation commits the translator to the behavior of
the operations it accepts. Before merging, Design follows the affected caller through resolution, generation and
execution. Check a valid contrast whose expected outcome follows independently
from the released contract. Include ownership, cleanup or failure when
observable. If the translator cannot preserve the operation, report the
unsupported use at its source before producing a usable program. Keep
implementing the operations needed for the compiler and bring genuine
obstacles to the owner early.

For example, a receiver invokes a [single-brace body](../spec/Calls.md#direct-lexical-access)
and then exits with status 9. An empty body reaches 9. If the body
executes `return`, its lexical supplier returns and the supplier's caller
can exit with status 7. A C++ lambda returning locally reaches 9 in both
cases. A C++ guard scoped to an ordinary `if` can likewise restore a
[handle installation](../spec/Calls.md#symbolic-storage-categories)
before the next read in the same full scope. Neither example requires
exception aggregation.

Resolve [infix grouping](../spec/Modules.md#selecting-user-defined-infix-operators)
under the selected vocabulary and [numeric types](../spec/Source.md#numeric-inference-and-text-literals)
at their written uses. Preserve explicit conversions in the stored result.
Check the layout of a referenced object separately from the width of
its regional link. Use C++ mechanisms only to implement established CoD
choices, including constructor selection, evaluation order and control
destinations. Keep these contrasts as potential CoD² proof obligations.
The [engineering record](https://github.com/e-wrks/cod/blob/main/design/HaskellSeed.md#cases-that-passed-translation-with-the-wrong-meaning)
distinguishes the observed failures from the expected behavior.

#### Accounting for seed work and acceptance

**Question proposed requirements.** Development independently reviews
Design's acceptance criteria and requested changes. If a request exceeds
the translator's role or diverts effort from independent self-hosting,
object before adopting it. Identify the consequence for the actual caller,
the cost and a simpler faithful approach or a point to revisit the work.
Design rechecks the requirement. Escalate unresolved material disagreements
to the owner early.

**Estimate from the idiomatic compiler and the libraries it uses.** Include the work to translate and run the intended operation even when a workaround lets every file in the current checkout build. Discovering an unsupported use reveals unfinished work within the bootstrap goal. Update the estimate in the [compiler project](https://github.com/e-wrks/cod/blob/main/design/Bootstrap.md#what-the-seed-needs) with the caller, the behavior already demonstrated and the implementation and verification still needed.

**Follow each gap through the caller.** The [CoD v0.8.9 module reader example](https://github.com/e-wrks/cod-lang/blob/v0.8.9/design/SymbolicDynamicScope.md#keeping-diagnostic-progress-across-parser-calls) initializes two flags in place. Reading both forms of `effect init` establishes syntax coverage. To demonstrate execution, build and run the [CoD example](https://github.com/e-wrks/cod/blob/ca25c343e275622d88b18e66e188331fae94ff0c/examples/projects/writers/Progress.cod) through the seed translator. The parent must see the helper's edits. The child constructor must produce `(true, false)`, and the parent must recover `(true, true)` on return. A helper that edits only a private copy loses both writes on return. A child that overwrites the active payload without restoring it loses the parent's second flag. Track integration through the actual grammar rule that consumes the flags.

**Judge the seed translator by the build it enables.** A maintainer starting from the pinned Haskell and native toolchains must be able to rebuild the seed translator and use it to build both production commands, `cod` and `cfe`, from their trusted CoD sources and dependencies without a prior CoD compiler. Report which callers have run and what remains to reach that build. Keep [command behavior and independent self-hosting](https://github.com/e-wrks/cod/blob/main/design/Bootstrap.md#what-each-build-establishes) separate in the acceptance record.

### Improving CoD through self-hosting

**Give priority to how well humans and agents can read, write and maintain
large CoD projects.** The production compiler is itself such a project.
Use it throughout bootstrap to discover where the language, its libraries
and development tools make ordinary changes hard. Try each improvement
back in the compiler so the next maintainer benefits.

For example, a grammar author adding a [comma-separated list](../spec/Source.md#comma-separated-lists)
needs to decide whether it can be empty. A reviewer should be able to
locate that decision and see why a trailing comma adds no item. Repeating
the separator loop in every grammar rule makes a later recovery change
easy to miss. A shared operation earns its place when it makes the rule
clearer and the change easier to review across callers.

For ordinary production work after the [bootstrap](#keep-the-bootstrap-simple),
machine performance in the same order of magnitude as hand-optimized code
doing equivalent work is acceptable. Among correct designs in that range,
choose by the effort to understand, implement and review a real change.
Keep [fast feedback after an edit](Manifesto.md#核心原则) part of that
experience. See [how the compiler team evaluates a change](https://github.com/e-wrks/cod/blob/main/design/Bootstrap.md#maintaining-the-compiler-in-cod).

### The production parser

**Adopt pcl for the CoD lexer and parser in both commands.** Following the [grammar authoring review](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7892405231), we consider pcl ready for production use. The production compiler still has to demonstrate its own readiness on [real CoD programs](#what-the-first-compiler-must-demonstrate). Let those programs drive further improvements to pcl.

**First establish that the seed translator can build the production reader for the compiler’s own sources.** Use the production lexer and parser with bundled pcl on the actual `cfe` and `cod` entries and all their selected dependencies. Compare the files selected by each seed translation and each production read. Check that damaged dependencies fail, diagnostics survive and an earlier executable remains intact.

**Historical reader milestone.** At [compiler #979](https://github.com/e-wrks/cod/pull/979#pullrequestreview-6558538930), the Lean seed built both entries. For each entry its production reader and seed selected the same 99 sources. The [frontend checks](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/README.md#milestones) passed all seven groups including 233 direct project reads. The wider survey reached EOF on 301 files, with four findings on bundled files read as project copies. This demonstrates the reader milestone for that revision. After the joint migration of [reserved words](../spec/Source.md#reserved-words) and [adjacent opening braces](../spec/Source.md#adjacent-opening-braces), [#981](https://github.com/e-wrks/cod/pull/981) matched 97 sources per entry. At [#993](https://github.com/e-wrks/cod/pull/993), both seed-built commands still refused program preparation. Repeat the comparison on the Haskell path using the sources actually selected then.

**Continue to [independent self-hosting](#independent-self-hosting) on that basis.** The saved build must produce a runnable successor. Both [working commands](#two-commands-from-the-first-milestone) and complete grammar coverage remain delivery goals. Do not require full parser coverage or peripheral package and project improvements before self-hosting. Handle gaps immediately when they block the actual compiler build or compromise its correctness. Record other triggers for follow-up after self-hosting.

Before successful self-hosting, [keep syntax recovery simple](https://github.com/e-wrks/cod/blob/main/design/Parsing.md#recovery-before-self-hosting). Use pcl commitment and local grammar boundaries to preserve [located errors in the expected roles](ParserCombinatorLibSupport.md#recovering-two-missing-initializers). Continue through the whole input by default, report later independent errors and fail compilation on a damaged read. Revisit complex ambiguous repairs, speculative searches, cascade refinement and editor explanations after self-hosting succeeds.

`e-wrks/cod` carries its own [bundled pcl](https://github.com/e-wrks/cod/tree/main/bundled/pcl). Develop it independently of the copy in `e-wrks/cod-seed` for now. Choose a common home later. The public namespace remains [`pcl`](../spec/Modules.md#parser-combinator-library-namespace). The booter keeps its handwritten parser. Consider a [backport](../docs/DesignTopics.md#production-parser-combinators) separately when there is a demonstrable benefit.

Use combinators where they express the grammar clearly. A production can also use ordinary CoD procedures, loops and recursion with the same pcl session. Both styles share [transactional parsing state](ParserCombinatorLibSupport.md#module-worlds-during-parsing), commitment and recovery.

Build the grammar graph in lexical scope initially. When the graph needs to outlive that scope, construct it in an owned region with a grammar root. Publishing and loading a [`cod.grammar` DBMR](ParserCombinatorLibSupport.md#packaged-production-parser) is a later, optional optimization. Both commands can use the in-memory grammar independently of the [package cache](#package-cache).

#### From concrete syntax to CoD IR

An editor can show the call written in `Base.cod` while the compiler checks an import of
that body in `Adapter.cod`. Both readers need the original occurrence. Only Base can supply
the [answer shown at that occurrence](ModuleWorlds.md#what-the-editor-shows-in-base).
The following six decisions guide production development under [#110](https://github.com/e-wrks/cod-lang/issues/110).

1. **Share one lossless concrete syntax tree (CST) per source file revision.** Build it in
   its own region with one production grammar. The [formatter](../docs/IdiomaticsGuideline.md#canonical-code-style)
   consumes the tree directly. Editor syntax services and the compiler use the
   [same nodes and occurrences](#one-tree-with-two-ways-to-read-it).
   Preserve each occurrence, comment, gap and delimiter. In `visit() { {{ work() }} }` the
   gap after the first brace determines which invocation opens a [full scope](../spec/Source.md#adjacent-opening-braces).
   The tree can retain immutable bytes and interpret [spans in their revision](../spec/libraries/Parser.md#byte-positions-in-a-revision)
   behind its interface. [Attach each error to its grammatical parent](#attach-each-error-to-its-grammatical-parent)
   in that tree, including in an unfinished edit. Exact replay reproduces only what the author wrote.
2. **Form each module world's definitions in its own [CoD IR](CoDIR.md#from-a-spelling-to-a-checked-operation).**
   Build from the CST. Distinguish pending work, a failed check and a legitimate absence.
   Complete required relationships with local `ref` edges, including explicit alternatives
   for generic operations and dynamic dispatch. Keep a single definition graph per world.
3. **Let the containing module supply the display.** Its analysis can fill fields on CST
   nodes for semantic highlighting and navigation. While that answer is pending, keep
   the [syntax highlighting](#highlight-a-revision-in-two-stages) and leave the semantic
   link pending. Importers keep their interpretations in their own IR. They cannot
   fill a gap or add alternatives to that display. No checker may use a display field to
   select a target.
4. **Group once under the defining vocabulary.** An operator family's [rank and associativity](../spec/Source.md#user-defined-infix-fixity)
   travel with its published compile-time vocabulary. Retain written chains and explicit
   parentheses in the CST. Group the chain for CoD IR before overload resolution.
   The [two clients](#one-expression-two-imports) obtain 14 and 10 from the same spelling.
   An imported body retains its grouped operations in IR even when [its calls change interpretation](ModuleWorlds.md#importing-a-helper-can-change-its-calls).
   Family identity and method selection still determine behavior. Execute the grouped
   operations without comparing ranks again.
5. **Reparse edited files in full at first.** In an IDE session, retain the CSTs of unchanged
   project files. Invalidate dependent semantic results separately, initially for a whole
   affected module world when needed. The [fresh project reads](CodProjectStructureAndPkgMgmt.md#default-production-project-layout)
   of `cod` and `cfe` stay in effect.
6. **Check freshness when publishing and using editor results.** Associate each result with
   its document revision and, for semantic results, the relevant analysis version. A changed
   dependency can invalidate Base's display while its text stays fixed. Reject late writes
   from the old analysis. Let existing readers finish with their original data before
   reclaiming or reusing its storage.

**Migrate through real `ffe` work alongside [independent self-hosting](#independent-self-hosting).**
Start with the occurrences and boundaries each caller needs. Typed views over CST nodes and
temporary adapters for existing readers can keep the compiler working during the transition.
Remove each adapter as its last consumer moves. Retire the separate production abstract syntax
tree (AST) incrementally. Avoid maintaining parallel CST and AST parses.
The bootstrap can proceed with the existing parser and AST throughout this migration.
The [Haskell seed translator](#building-from-haskell) keeps its own representation of trusted source.
Follow [the current adapter](https://github.com/e-wrks/cod/blob/main/design/Parsing.md#format-one-revision)
and [planned display updates](https://github.com/e-wrks/cod/blob/main/design/CompilerState.md#display-the-source-modules-answer)
in the compiler repository.

#### One tree with two ways to read it

In [`0 -> 10; -1 -> 20`](../docs/IdiomaticsGuideline.md#formatting-case-arm-separators),
the first arm ends and the second starts at a single separator. Following
every grammatical reference as a child would visit the semicolon twice.
Merging nodes by byte position would make the opposite mistake in
`f(x[y[界)`, where two missing closers share a position.

The production CST has four invariants.

1. **One tree per revision.** Each acquired source file revision has one
   authoritative lossless CST in its own region. This holds for an empty
   file, an unfinished edit and a file with lexical or syntax errors.
2. **Containment gives source order.** Recursively visit all children,
   including comments, separators, missing children and rejected syntax.
   Each [written leaf](#use-each-piece-as-a-written-leaf) appears exactly once.
   Preserve all gaps and trailing bytes for exact replay. Formatting
   can change the spacing of a replacement while replay stays exact.
3. **Typed access reaches those same nodes.** A caller can ask directly
   for a particular grammatical role. In [`read_arm`](https://github.com/e-wrks/cod/blob/1046720ee7b172cdfa8c2187939251436fd4fcd9/compiler/Parser.cod#L2645-L2657),
   `previous.terminator` and `next.prefix` can refer to the same
   written semicolon. A second written semicolon has its own occurrence.
   The [two missing closers](#keep-damage-in-the-shared-tree) are distinct
   children, one per suffix. Neither contributes any bytes to replay.
4. **Preserve committed syntax.** Formatting, editor services and semantic
   analysis leave the written chains, parentheses and child relationships
   intact. Form grouped operations in [CoD IR](CoDIR.md#from-a-spelling-to-a-checked-operation)
   using the defining vocabulary's [fixities](../spec/Source.md#user-defined-infix-fixity).
   Only the module containing the occurrence can supply its
   [semantic display](ModuleWorlds.md#what-the-editor-shows-in-base).
   Refreshing that answer leaves the syntax unchanged.

**Current implementation and direction.** At [compiler #1374](https://github.com/e-wrks/cod/blob/1046720ee7b172cdfa8c2187939251436fd4fcd9/compiler/Concrete.cod#L134-L142)
the grammatical `Unit` and the [delimiter tree of `Occurrence` records](https://github.com/e-wrks/cod/blob/1046720ee7b172cdfa8c2187939251436fd4fcd9/compiler/Concrete.cod#L431-L447)
are separate. The compiler's [grouping step](https://github.com/e-wrks/cod/blob/1046720ee7b172cdfa8c2187939251436fd4fcd9/compiler/Grouping.cod#L449-L469)
can overwrite the result of a written chain. Bring the two structures
together incrementally and keep grouping out of the shared syntax.
Physical storage and useful derived indexes remain open. An index must
agree with the selected tree. The [trusted seed translator](#building-from-haskell)
keeps its separate representation.

#### Share callable signatures

In the [CoD v0.13.1 scoring example](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/ActionReceiverConstraints.md#L397-L408),
`read` produces a fresh record, `score` borrows it and `scale` takes
the resulting number. The first bind checks the result of `read`
against the input of `score`.

```cod
action read:[-> Hit[G]] with M in G,
action score:[view const Hit[G] -> UInt64] with M in G,
action scale:[UInt64 -> UInt64] with M in G
```

`score` names a parameter of `scoreAndScale`. Inside the brackets,
`view const Hit[G]` is one intentionally positional input. The inspector’s
method names the same input `view item:const Hit[G]`. Requiring a name
inside the brackets would reject the client. Dropping `view const` would
lose how the continuation receives the record. A different nominal
view with the same layout cannot supply this
[handoff](../spec/Calls.md#passability-at-an-action-parameter).

**Extend the [recursive result rule](#parse-result-contracts-recursively)
to the whole callable signature.** Share the grammar and lossless CST
node kinds for signatures, inputs and results across ordinary `func` and
`proc`, `here` callbacks, action invocations, knowhow operations and
function types. Reuse the same rules when a callable occurs inside an
input or result. Each occurrence has its own children. A consumer can
select the input, result or clause by grammatical role and also walk
the [written pieces](#use-each-piece-as-a-written-leaf) in source order.

* Keep named and positional inputs distinct. Where a name is required
  but missing, retain a located error in that role. Preserve parameter
  qualifications, modes, access, type arguments, owner relationships,
  written [ellipses](../spec/Calls.md#formal-parameter-packs) and
  [defaults](../spec/Calls.md#argument-binding-and-defaults) where permitted.
* Keep each arrow with its production. In
  [`∃[arg P, A -> P] action k:[P -> B]`](../spec/Source.md#view-and-argument-contract-binders)
  the first arrow asks whether a freshly received A can supply P.
  The second separates the invocation's input P from its result B.
  Treating both as result arrows loses the obligation on the first handoff.
* Keep [invocation binders](../spec/Calls.md#owners-bound-at-action-invocation)
  inside their signature. In the example, the factory supplies G.
  Its uses in `Hit[G]` and `in G` identify the owner of the borrowed tree
  and the action's receiver placement respectively. Retain caps and
  departures on the callable that declares them.

Each enclosing form owns its delimiters, permitted omissions and
[recovery boundaries](#attach-each-error-to-its-grammatical-parent).
Sharing syntax preserves the distinct rules for `here` control
destinations, action storage and capability, and function and procedure
effects. Resolve each occurrence into the receiving world's
[shared semantic signature model](CoDIR.md#share-semantic-callable-signatures).
Reading a signature cannot establish passability or delivery.
Migrate incrementally from the shipment result and the scoring input.
For function types, [follow the lexer's two predicate arguments](CoDIR.md#first-joint-review-of-callable-signatures)
from their written sites through checking and execution preparation.
Track [implementation and coverage](https://github.com/e-wrks/cod/blob/main/design/Parsing.md#read-result-contracts-recursively)
in the compiler. This adds no language forms or prerequisite for
[independent self-hosting](#independent-self-hosting).

#### Parse result contracts recursively

The [CoD v0.13.1 shipment procedure](https://github.com/e-wrks/cod-lang/blob/v0.13.1/docs/IdiomaticCoD.md#L1537-L1547)
returns a job. Invoking the job later produces a report ID. Its header
contains two result positions.

```cod
-> action[-> ReportId] with Shipping throwing QuoteUnavailable in O
```

The outer result is the action. Its signature contains the inner
result `ReportId`. The [cap](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#asserting-and-forwarding-a-cap),
checked exception ceiling and receiver owner belong to that action.
Attaching `throwing QuoteUnavailable` to `shipment` would put the
departure on the call that prepares the job.

**Use one recursive grammar rule and one kind of lossless CST node for
a written result contract.** Ordinary `func` and `proc` declarations,
`here` callbacks, action invocation signatures, knowhow operations and
function types all use it. Give each occurrence its own node. When the
result contains another callable signature, read its result by the same
rule. Preserve the written modes, binders, components and nested types
with their [pieces in source order](#use-each-piece-as-a-written-leaf),
including comments. The enclosing grammar decides whether a result may
be omitted, supplies the delimiters and sets the recovery boundary.

**Keep each binder at its written level.** Compare the two
[returned readers in v0.13.1](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader).

| Result fragment | When the producer supplies H |
| --- | --- |
| `-> [const owner H within (A,B)] action[-> ref const Tree in H] with Parsing in G` | Once when it delivers the action. |
| `-> action[-> [const owner H within (A,B)] ref const Tree in H] with Parsing in G` | On each successful invocation of that action. |

Both receivers live in G. Moving the binder across `[` would change
which loans the caller can prove share an owner.

**Recover at the inner result.** In the [unreleased working rule](../spec/Calls.md#view-results-of-action-invocations)
for `-> action[-> view E] with Parsing in G`, the invocation owns
`view E`. Its producer determines the delivery mode and, for a loan,
the owner relationship. The receiver's `in G` alone establishes neither.
If the author deletes `E`, retain a [zero-width missing type](#attach-each-error-to-its-grammatical-parent)
on the inner result before `]`. Keep the bracket, cap and receiver owner.
For a [`here` producer](../spec/Calls.md#view-results-of-here-producers),
`here read() -> view , count:UInt64` leaves the
comma and the next parameter to the enclosing list.

**Start with ordinary routines returning actions.** [Compiler #1397](https://github.com/e-wrks/cod/pull/1397)
could read a nested action result but stopped at `action` in
`proc wrap() -> action[-> E] in G`. Adding a separate action case to
each caller would repeat that gap for the next result form. Migrate
callers incrementally through the shared rule and node. Keep
callable-specific legality and effects in checking. Reading the
signature establishes no claim about checking or delivering its result.
Track [production coverage](https://github.com/e-wrks/cod/blob/main/design/Parsing.md#retain-each-action-invocation-result)
separately. The migration adds no prerequisite to
[independent self-hosting](#independent-self-hosting).

#### Use each Piece as a written leaf

Consider the [two arguments in `pair`](../docs/IdiomaticsGuideline.md#following-a-comment-between-arguments).
After the comma come a space, a comment, a line ending and another
space. The next argument starts at the second `7`. A reader that skips
trivia to reach that digit must leave the intervening bytes available to
the formatter and editor.

**Lex once per acquired revision.** The production lexer creates one
ordered sequence of `Piece` nodes through EOF. Cover every token,
comment, whitespace span and damaged byte, including any unclassified
tail. An empty revision needs no written leaf. Each piece is itself a
leaf of the lossless CST. Build grammatical parents directly over these
nodes. Retire duplicate `Occurrence` leaves as consumers move. The parser
adds zero-width children for missing syntax. Rejected syntax retains
the pieces that were actually written.

**Keep the orders distinct.** In `outer(pair(7, 7), 8)`, the next piece
after the second `7` is `)`. The next sibling of the first argument in
the outer argument list is the argument `8`. Lexical order and grammatical
sibling order are different relationships over the same tree. Their
links, storage and indexes are implementation choices.

The grammar reuses this sequence during lookahead, retry and recovery.
So do `ffe` and editor services. Never scan the source again to find token
or trivia boundaries. Consumers may read a retained spelling to compare
it, decode its value, render a diagnostic or replay the bytes. Keep a damaged
spelling's entire extent separate from the location of its first bad
byte. In [the malformed quoted token](https://github.com/e-wrks/cod/blob/6c5a70899e137b5f627613e066f12531f2eb20f7/workloads/ffe/Lexical.cod#L122-L125),
byte 4 is invalid inside `[0,9)`. Both `#` characters still belong to
the quote. Starting a new scan at the bad byte could turn the second
one into a comment.

**Migration from the byte reader.** The [concrete reader](https://github.com/e-wrks/cod/blob/6c5a70899e137b5f627613e066f12531f2eb20f7/compiler/Concrete.cod#L1007-L1023)
already retains [pieces through EOF](https://github.com/e-wrks/cod/blob/6c5a70899e137b5f627613e066f12531f2eb20f7/compiler/ConcreteLexical.cod#L64-L100).
It can repeat the trivia scan to recover a malformed spelling's start.
The [grammar reader](https://github.com/e-wrks/cod/blob/6c5a70899e137b5f627613e066f12531f2eb20f7/compiler/TokenReader.cod#L28-L47)
still scans from the byte cursor, [lookahead](https://github.com/e-wrks/cod/blob/6c5a70899e137b5f627613e066f12531f2eb20f7/compiler/Parser.cod#L2042-L2068)
scans again. Since [compiler #1380](https://github.com/e-wrks/cod/blob/1f3db47c9522b3ce7fa8178d155f4e0c3de01f54/design/Parsing.md#use-piece-as-the-written-leaf)
each temporary layout occurrence borrows the actual written piece.
Migrate the grammar readers incrementally while
preserving [pcl cursor and checkpoint behavior](ParserCombinatorLibSupport.md#reuse-the-pieces-with-independent-cursors).
Keep [independent self-hosting](#independent-self-hosting) moving with
the existing readers and trusted seed translator.

#### Parse the Piece sequence through pcl

Use [native token streams in pcl](ParserCombinatorLibSupport.md#one-input-cursor-per-session)
for production CoD parsing. Give each session **one logical input cursor**
over the immutable pieces of the acquired revision. A private lookahead
session and the live reader can share the leaves and move independently.
Within either session, token consumption, lookahead, retry and recovery
must agree on the current input without grammar code synchronizing a
second cursor. The session records [its index in the input](#index-the-written-pieces).

Start with [the selector choice and its commas](ParserCombinatorLibSupport.md#reuse-the-pieces-with-independent-cursors).
A wildcard must leave a complete `..=` untouched. After a separator, the
next significant leaf can start another selector or close the list.
On retry, restore the same leaf and visible grammar. Keep the original
diagnostic byte and the recovery position independently available, even
when the diagnostic points inside a malformed spelling.

The [v0.13.1 byte operations](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
remain available with their existing meanings. Compare both readers on
the same inputs during migration, including trivia, malformed bytes and
discarded probes. Preserve byte spans, cuts, hints and diagnostic history.
The current reader still refreshes tokens from bytes. Move callers
incrementally without adding a bootstrap requirement or changing the
seed translator's parser.

#### Index the written pieces

Use pcl's [`IndexedInput[E,I]`](../spec/libraries/Parser.md#indexed-inputs)
for both inputs. A byte reader uses `IndexedInput[UInt8,ByteOffset]`
through the existing `SourceBytes` alias of `Bytes`. The compiler supplies
`IndexedInput[Piece,PieceIndex]` over the immutable written leaves of one
revision. Keep both compiler types out of pcl. The input must reach the
same leaf used by the grammatical parent and by layout. The
[three readonly operations](ParserCombinatorLibSupport.md#the-indexed-input-contract)
are `input.size`, `input[i]` and `input.byte_offset(i)`.
Each provider owes a dense zero-based integer axis. Keep `E` and `I`
ordinary type parameters. Check the concrete operations wherever the
reader needs zero, comparison or a one-element step returning `I`.
The nominal capability supplies no implicit conversions between
piece indices and byte offsets.

In the [commented call](https://github.com/e-wrks/cod/blob/d5394c23255561afcce80157863182404743dcdb/workloads/ffe/Lexical.cod#L161-L165)
the source ends with a carriage return after `# end`. Counting the
current pieces from zero gives these positions.

| Logical position | Current piece | Original byte span |
| --- | --- | --- |
| 3 | First `7` | `[6,7)` |
| 4 | Comma | `[7,8)` |
| 5 | Space | `[8,9)` |
| 6 | `# 界` | `[9,14)` |
| 7 | CRLF and a space | `[14,17)` |
| 8 | Second `7` | `[17,18)` |
| 13 | Final CR | `[26,27)` |
| 14 | Exclusive end | Empty span `[27,27)` |

Retrying from position 5 must revisit the space. Retrying from 8
must reach the second digit immediately. A private probe can be at
14 throughout. Here `input.size` is 14 in the piece domain.
`input.byte_offset(input.size)` gives `27:ByteOffset`, the value of
`source.size`, without fetching a fifteenth element. A parser that
drops the final CR would stop one byte early.

**Check what one read delivers.** Use the same `77` revision through
both nominal views. Byte count 2 and piece count 1 map to the same
exclusive byte end. Check that mapping first. Then at index zero use
[`view element := input[i]`](../spec/libraries/Parser.md#receiving-a-read)
once. Check the independent byte against `55:UInt8`. Check the
readonly loan by identity against the original leaf, including after
the session advances. Keep the revision alive. An offset comparison
alone would allow a copy. Establish the [producer contract](ParserCombinatorLibSupport.md#receive-the-selected-element)
before inspecting either use. The bodyless `-> view E` requirement
keeps both element and index type parameters ordinary.

Then compare the direct read with [forwarding through `peek`](ParserCombinatorLibSupport.md#forward-one-indexed-read).
Keep one producer evaluation, its actual result and the unchanged
session index. Compare a borrowed scalar with an independent value
of the same type. A later update through a writable path must be
visible only through the loan. Check that a result cannot outlive
its owner or escape failed cleanup.

For [`take`](ParserCombinatorLibSupport.md#advance-after-one-read),
compare both returned targets with the original written leaves in
`7 7`. Inspect the current index after each advance and keep the
first loan live across the second read. Distinguish the last successful
advance to EOF from a subsequent rejection there. On `77`, expect
byte 2 at piece index 1. On empty input expect byte 0. Check that
both rejections leave the cursor alone and make zero indexed reads.
Compare retry and cut, and check that exceptional cleanup publishes
no element. Check the procedure's explicit return independently of
the function's eligible tail.

For [synchronous choice](ParserCombinatorLibSupport.md#when-an-arm-returns-a-span-and-fails)
start with the failed left arm that returns a span. Compare ordinary
retry, cut and cancelled delivery. Check the supplied producer's own
mode and owner through forwarding, the whole static bound and the
one actual owner selected on success. Contrast two loans of a scalar
with a value and a loan of that same type. The existing common-owner
reader alone cannot establish the new join or `here` syntax.

For a [stored reader](ParserCombinatorLibSupport.md#replace-a-stored-reader),
compare a prepared selection with a fresh field read after rebinding.
Vary the invocation owner independently of the receiver. Check bind
with the actual continuation formal and choice with the common result.
Keep the released operator declarations. These comparisons belong to
the callers that need the extensions and add no bootstrap prerequisite.

**Migration.** The [current lexical sequence](https://github.com/e-wrks/cod/blob/d5394c23255561afcce80157863182404743dcdb/compiler/ConcreteLexical.cod#L12-L31)
links pieces and [layout borrows them](https://github.com/e-wrks/cod/blob/d5394c23255561afcce80157863182404743dcdb/design/Parsing.md#use-piece-as-the-written-leaf).
In the [concrete EOF comparison](https://github.com/e-wrks/cod/blob/3805915e37306dbbb3423c2e343283dd3ecfabe5/design/HaskellSeed.md#map-the-end-of-an-indexed-input)
the two counts map to byte 2. The seed translator still stops on the
generic nominal declarations. In [fresh indexed reception](https://github.com/e-wrks/cod/blob/3805915e37306dbbb3423c2e343283dd3ecfabe5/design/HaskellSeed.md#receive-the-selected-element-once)
it stops at the opening bracket even on bytes. Follow the
[engineering record](https://github.com/e-wrks/cod/blob/main/design/HaskellSeed.md#map-the-end-of-an-indexed-input)
for the two callers. [Compiler #1389](https://github.com/e-wrks/cod/blob/cef45d9ed553058a8af797a592c5110d88132595/design/Parsing.md#require-a-view-result-on-a-bodyless-read)
records the earlier restriction and the syntax stop at `view`.
The [working rule](../spec/ResultsAndCleanup.md#forwarding-a-view-result)
now also admits generic `func` and `proc` bodies. Check syntax, selected
operations and actual delivery separately. Keep this work independent
of [production self-hosting](#independent-self-hosting).
Compare leaf identity, progress and byte locations through
retry and recovery before retiring the corresponding scans. The storage
choice between an array and a vector remains open.

#### Keep damage in the shared tree

In `f(x[y[界)`, the brackets opened after `x` and `y` each lack a closing `]`.
Keep the written `)` with the call. Give each opening its own missing closer at the byte
position just before that parenthesis. Indexing errors by position alone would
lose one of the two roles. Exact replay must still produce `f(x[y[界)`.

**Start with the bytes of each acquired revision.** Preserve ordered token and
comment occurrences, every intervening gap and all trailing bytes. Retain the
whole extent of a malformed spelling even if its diagnostic points inside it.
Account for skipped input and any tail the reader could not classify. This
lexical information must survive a failure before the first declaration.
Build grammatical structure over those same occurrences.

* A missing part has a zero-width node in the expected role. Distinct nodes
  can share a [byte position](../spec/libraries/Parser.md#byte-positions-in-a-revision).
* A rejected part has a node retaining the written occurrences. Keep its
  diagnostic and the structure recovered on either side. For example, preserve
  a rejected `using` item for the editor. It supplies no selection or binding.

Preserve the [choice](../spec/libraries/Parser.md#backtracking-at-choice),
[commitment](../spec/libraries/Parser.md#committing-to-a-production) and recovery
rules of pcl. Only the selected path contributes structure. A failed tentative
branch cannot publish a request or definition. An error still fails compilation.
The formatter can independently [format the safe parts](../docs/IdiomaticsGuideline.md#formatting-around-an-error)
of the same revision. Treat collapsing the two missing closers or publishing
a discarded request as counterexamples for [CoD²](#counterexamples-for-proof-research).

**Format the whole revision.** The CST determines which spans need protection.
Apply the same canonical style everywhere else, including on both sides of an
error. A user selection or line range cannot restrict this operation. An editor
may derive minimal edits from the [whole-document result](../docs/IdiomaticsGuideline.md#formatting-a-whole-document).
Apply them only to the input revision and require their combined effect to
reproduce the complete result exactly. No diff algorithm is required in `ffe`.

#### Attach each error to its grammatical parent

Move the [unfinished binding](../docs/IdiomaticsGuideline.md#an-unfinished-binding-in-a-callback)
from an `if` group into the [trailing body](../spec/Calls.md#direct-lexical-access)
of `visit()`. The enclosing call now leads to the block. Inside the block
the same binding still lacks its initializer. Its semicolon is written,
and the calls on either side are complete. A formatter that separately
searches statement groups for damage can miss the callback even when the
parser retained every child.

**Build the relationship during parsing.** As the production parser
constructs the one lossless CST, attach each committed error to the
construct that owns it, in the role where it occurred. The binding owns
the missing initializer. Each bracket suffix owns a distinct missing closer
in [the example above](#keep-damage-in-the-shared-tree). Keep rejected
occurrences and the extent of any uncertain input with the surrounding
syntax. Preserve a legal [omitted slice bound](../spec/Iteration.md#range-and-slice-values)
as an omission. Discard tentative children with their alternative,
including those built by lookahead.

**Decide before writing the fragment.** Make the selected children,
their roles and their lexical boundaries available at the parent. The
[ordinary recursive visit](#format-reliable-parents-and-protect-damaged-children)
can then protect the binding before emitting even its leading gap. By the
time the formatter reaches the empty child it might already have changed
the spaces around `<-`. When a join is uncertain, decide at the smallest
reliable enclosing boundary. The same block operation serves a callback,
a `catch` clause and a braced case arm. Use [syntax alone](#derive-layout-from-the-cst-alone)
both to prepare the formatter's view and to produce output. The CLI reports
diagnostics for the input independently.

**Migration.** At [compiler #1374](https://github.com/e-wrks/cod/blob/1046720ee7b172cdfa8c2187939251436fd4fcd9/compiler/Concrete.cod#L639-L747),
`collect_sections` followed statement groups and alternatives separately.
Checking its result against the parser's committed children caught the
missed callback and prevented an unsafe edit. [Compiler #1384](https://github.com/e-wrks/cod/blob/52c032f461824b28a946d591ca1610923e8ac1f9/design/Parsing.md#keep-damage-on-its-grammatical-owner)
removed that search. The shared traversal now checks the selected block
and the actual pieces on either side of the binding. Preserve those
identities through indexed input. Completion, placement and report
coverage can still veto layout. Retire conservative checks as the
ordinary traversal accounts for the remaining syntax and bytes.
Avoid new parallel searches for errors. Follow the [engineering record](https://github.com/e-wrks/cod/blob/main/design/Parsing.md#format-by-visiting-the-cst)
for current coverage. This work adds no prerequisite to
[independent self-hosting](#independent-self-hosting).

#### Format reliable parents and protect damaged children

In the [three-procedure example](../docs/IdiomaticsGuideline.md#errors-in-separate-procedures),
`a` lacks an initializer and `c` lacks an assignment source. Each procedure
contains a complete binding. Copying everything from the first error to the
last would freeze all three bindings, including the entire body of `b`.
Choosing a layout for each combination of findings would repeat this
decision whenever an author moved a statement into another group.

**Use one recursive CST traversal for the whole document.** Derive
[layout and protection from the CST alone](#derive-layout-from-the-cst-alone).
Apply ordinary layout to a parent whose structure is reliable. Visit its children in
written order, even when a descendant is damaged. At an uncertain child,
copy the smallest fragment whose boundaries the committed grammar and
written occurrences establish safely. Include the necessary separators,
comments and gaps exactly once. Widen to a reliable enclosing boundary
when either join is uncertain. Keep independently safe siblings editable.

Resume in the enclosing group at the column where the copied bytes end.
For example, the `}` in `# }` belongs to a comment. The procedure's actual
closer returns layout to its parent. A protected line may exceed the style
limit. Keep all missing roles and diagnostics even if one copy covers both
missing brackets in [the same call](#keep-damage-in-the-shared-tree).
Never supply a repair.

**Acceptance.** Once a fragment can be protected independently, combining
it with another supported fragment among siblings, inside a nested group
or at module level must use the same traversal wherever the joins are
reliable. Reparse the result. Check the protected bytes, intact structure
and the role of each missing or rejected part even when positions shift.
A second format must yield identical bytes. Keep the [delivery and revision guarantees](#deliver-a-whole-document-with-ffe).

**Migration.** The reader already [retains the lexical pieces before parsing](https://github.com/e-wrks/cod/blob/f4161b3fb74ef019afe6f55e0c9d5b1e7bca7cc7/compiler/Concrete.cod#L763-L831).
At [#1355](https://github.com/e-wrks/cod/blob/1fb053d371fe21396d0cb609b2b7b8b374088bf7/compiler/Concrete.cod#L814-L839)
it retained both fragments, but the procedure layout could resume only
in the first group. Removing that check alone would have left the second
resume site unverified. [The shared traversal in #1359](https://github.com/e-wrks/cod/blob/b9d27f3008c8348d5fdde143905e99626ef6c156/design/Parsing.md#format-by-visiting-the-cst)
checks each join in its own group. It formats all three procedures as well
as [nested groups and module statements](https://github.com/e-wrks/cod/blob/b9d27f3008c8348d5fdde143905e99626ef6c156/workloads/ffe/check.py#L714-L735)
with verified boundaries.

Retire reconstruction from diagnostics and `PartialTree` as their callers
move to committed CST nodes. [Independent self-hosting](#independent-self-hosting)
remains the first production priority.

#### Derive layout from the CST alone

In the [unfinished binding](../docs/IdiomaticsGuideline.md#formatting-around-an-error),
changing the expectation label from `initializer` to `binding value` leaves
the same `MissingInitializer` child before the same semicolon. The formatter
must still protect the statement and its trailing comment and format both
routines. In [the call with two missing brackets](#keep-damage-in-the-shared-tree),
one protected fragment can cover both roles whether the editor shows two
messages, combines them or hides them.

**For a fixed source revision and concrete structure, both layout eligibility
and output bytes are independent of diagnostics.** Varying the labels, count,
rendering, grouping, severity, order or suppression of reports cannot affect
either result. This applies when preparing the tree for layout and when
writing the output. A recursive writer that receives spans inferred from
diagnostics still depends on them.

* The production parser can use failure evidence for [choice and recovery](../spec/libraries/Parser.md#backtracking-at-choice).
  Preserve the committed syntax, including missing and rejected children
  and any unclassified input, independently of which findings are reported.
* Use the CST's written occurrences, gaps, grammar roles and reliable
  enclosing boundaries to decide where ordinary layout can resume. Widen
  protection locally when the structure is uncertain. Neither global parse
  status nor CoD IR selects a layout. A suppressed error cannot establish
  that a boundary is safe.
* The [command](#deliver-a-whole-document-with-ffe) delivers input diagnostics
  separately. A failure to write them is an I/O failure. A spelling that
  cannot fit in editable code can cause a formatting failure. Neither
  outcome changes the meaning of the input syntax.

**Transition.** At [123e7955](https://github.com/e-wrks/cod/blob/123e795509238aa31d015baf296f3b107d1cc565/compiler/Concrete.cod#L793-L807)
the reader used the report count, individual reports and parse
status to prepare layout. It also [matched expectation labels](https://github.com/e-wrks/cod/blob/123e795509238aa31d015baf296f3b107d1cc565/compiler/ConcreteProtection.cod#L323-L344)
against missing children. In a controlled build, changing just the
[initializer label](https://github.com/e-wrks/cod/blob/123e795509238aa31d015baf296f3b107d1cc565/compiler/Parser.cod#L2102-L2105)
as above changed a successful replacement into a refusal for both file
and stdin. The statement still occupied bytes `[37,55)` with LF endings,
and its initializer was still missing at byte 54.

Both labels gave the same successful output in [#1359](https://github.com/e-wrks/cod/blob/b9d27f3008c8348d5fdde143905e99626ef6c156/design/Parsing.md#derive-protection-from-committed-syntax).
Yet [looking up statements through reports](https://github.com/e-wrks/cod/blob/b9d27f3008c8348d5fdde143905e99626ef6c156/compiler/Concrete.cod#L757-L781)
missed the binding when a private build suppressed its report.
The command changed `val count   <-   ;` to `val count <-;`.

In [#1361](https://github.com/e-wrks/cod/blob/3ddf04817d5c0152a61724ef607f67dd6d228cec/design/Parsing.md#derive-protection-from-committed-syntax)
the reader finds that binding through the committed statements. Both
[guide examples](../docs/IdiomaticsGuideline.md#formatting-and-diagnostic-messages)
keep their complete output even when the initializer report is absent.
The missing child still determines which statement needs protection.

**The enclosing syntax matters.** In #1361 the same unfinished binding
inside an `if` group kept its bytes in both builds. In a trailing callback
the statement walk missed it. The ordinary command refused the document,
but suppressing the report let the private build rewrite the binding.
[Keeping the committed statement and child together](https://github.com/e-wrks/cod/blob/75f5058d7e1ed2750dda0dbf14ca75db44560e1e/design/Parsing.md#track-missing-statement-payloads-through-commitment)
made both builds refuse the callback example. A discarded parse must
contribute no such site, even if it saw damage at the same byte.

**Which child is missing?** In `make Box { x <- ; }` the
[named field](https://github.com/e-wrks/cod/blob/f8f2fe10b0e4ddc1ad619f2aa61e43e6933cbdd4/design/Parsing.md#retain-the-selected-field-value)
lacks an initializer. In `make Box { x <- , 7 }` the comma selects
positional inputs. The first expression lacks an operand. The shared
prefix `x <-` cannot establish a field boundary. In `items[2..]` the
[slice](../spec/Iteration.md#range-and-slice-values) deliberately omits
its stop. A zero-width site alone cannot establish damage either.

In [#1366](https://github.com/e-wrks/cod/blob/373c7d25228660a8c93ec2d11eb329bc6e7274fb/design/Parsing.md#visit-missing-operands-before-grouping)
the missing operand still prevents a replacement when its report is
suppressed. The [omitted stop](../docs/IdiomaticsGuideline.md#formatting-and-diagnostic-messages)
formats normally. The reader still checks parse completion and uses
reports for placement and other recoveries. Local protection of the damaged
expressions remains to be delivered.

Until the tree accounts for the affected bytes, keep uncertain boundaries
conservative. Verify independence by varying the reports for the same tree,
including producing none, and comparing both the formatting decision and
the complete output.

#### Deliver a whole document with `ffe`

An unsaved buffer has a [missing initializer between two routines](../docs/IdiomaticsGuideline.md#formatting-around-an-error).
Reading the file on disk would format an older revision. Returning a failure
status just because the initializer is missing would lose a usable result.
[Zed's external formatter](https://github.com/zed-industries/zed/blob/a83ce67129ca2ba66addf5f5707cd2aa775f9f5b/crates/project/src/lsp_store.rs#L2857-L2897)
sends the buffer to standard input and checks process success before accepting
standard output.

**Adopted command contract.** Both [command forms](../docs/IdiomaticsGuideline.md#using-the-formatter-command)
operate on one complete revision. Acquire it from the named file for `ffe FILE`
or read standard input through EOF for `ffe -`. Keep lexical and syntax
diagnostics on standard error at the input's [byte positions](../spec/libraries/Parser.md#byte-positions-in-a-revision).
Only the complete formatted source belongs on standard output.

Return 0 when a safe whole-document replacement has been delivered, even
if the bytes are unchanged or the input has syntax errors. A preview qualifies
only if it is safe to apply as that replacement. Compilation still fails on
syntax errors. If the formatter cannot produce a safe result, return a
nonzero status. Return 74 for I/O failure, including failure to acquire the
input or to deliver either stream. A failed write may leave a prefix. Callers
must wait for success and discard output on failure.

[File input](https://github.com/e-wrks/cod/pull/1351) and
[standard input](https://github.com/e-wrks/cod/pull/1352) now share the same
delivery path for protected replacements and safe placement previews.
A missing file is an input failure and returns 74.
[File and pipe comparisons](https://github.com/e-wrks/cod/blob/796424532d4953e21d93c36f03142d5036e2ee97/workloads/ffe/check.py#L742-L791)
cover the same unfinished initializer, an empty document and a failed
stream read after a complete chunk. Follow the [engineering record](https://github.com/e-wrks/cod/blob/main/design/Parsing.md#deliver-a-formatted-document)
for the remaining limits. Neither compiler entry depends on this work.
Revisit `--check` and its status conventions when a concrete CI caller needs it.

#### Highlight a revision in two stages

**Use one service for Zed and VS Code.** Stop typing immediately after the dot in this file.

```cod
proc f() -> T {
    # inspect
    return item.
```

The comment, keyword, name and dot should still have their syntax colors. A service that
waits for the body to close or for imports to load loses highlighting during ordinary edits.
Use the [shared production CST](#from-concrete-syntax-to-cod-ir) as soon as it is available.

1. **Classify written syntax.** Keep recognizable tokens and comments on both sides of
   damage, including later code reached by recovery. A missing part has a diagnostic
   position and no characters to highlight. Interpret every written range in the
   [revision that supplied it](../spec/libraries/Parser.md#byte-positions-in-a-revision).
2. **Refine those occurrences from the source module's CoD IR.** Apply each available
   display fact to its occurrence. Preserve the syntax classification everywhere else,
   including after a refresh. In [Base](ModuleWorlds.md#what-the-editor-shows-in-base),
   `price` still refers to the method returning 11. Adapter's imported call can select
   the method returning 29. Adapter cannot supply Base's display, even temporarily.
   Checking never selects a target from highlighting or navigation data.

Consider a second edit that leaves the initializer missing.

```cod
val missing <- ; # keep
proc later() -> UInt64 { return 7 }
```

Keep the written `<-`, separator and [comment](../spec/Source.md#delimiters-and-literals).
Highlight the recovered declaration of `later`. Preserve the diagnostic at the gap.
The file still fails compilation. Highlighting can use the written tokens immediately.
Formatting also needs [safe boundaries around the error](../docs/IdiomaticsGuideline.md#formatting-around-an-error).
Treat a refresh that erases the comment or the later declaration as a counterexample
for [CoD²](#counterexamples-for-proof-research).

If a dependency changes with Base's text unchanged, withdraw affected semantic refinements
and keep the syntax. Check the document revision and the relevant analysis version both
when publishing and when applying a refinement. An older analysis finishing last cannot
restore stale colors or links. Keep storage alive for readers of the earlier result.

The [current production reader](https://github.com/e-wrks/cod/blob/5e32af2f2c887680f2e9b9ed1e9ee76ed95b216e/design/Parsing.md#highlight-a-damaged-revision)
retains `later` but cannot yet enumerate all written occurrences on a damaged read.
The unfinished routine illustrates why walking only committed declarations would miss
the very text being edited.

The [editor adapters](https://github.com/e-wrks/cod-mate#editor-integrations) can expose
both stages through one semantic token provider. Full CoD coverage belongs to the shared
production grammar. Keep the existing Zed preview while testing what each editor needs
locally. This is the agreed direction under [#110](https://github.com/e-wrks/cod-lang/issues/110).
Develop it through actual editor uses alongside [independent self-hosting](#independent-self-hosting).
Neither editor support nor a new recovery algorithm is a bootstrap prerequisite.

#### Preserving diagnostic hints after failed recovery

When `e-wrks/cod` brings up its own pcl, preserve eligible hints at the retry position through failed recovery and `observing`. The [manifest reader](https://github.com/e-wrks/cod-effects/blob/main/papers/ComposableParsing.md#which-hints-survive-a-failed-recovery) gives the acceptance case. On `frame broken [x]:abc`, the frame arm fails at byte 14 and the route alternative misses at byte 0. After the recovery attempt also fails, `observing` must leave the caller at byte 0 with the `route` hint while returning the original frame diagnostic at 14. Keep the recovery position at 14. A later failure at entry can use the hint without moving the deeper error to byte 0.

Replay the [four manifest cases](https://github.com/e-wrks/cod-seed/blob/47b5362961be71025755dbc3dc0d28f429e4940a/workloads/level-3/transfer-manifest/IndexedManifest.cod#L815-L835) with the entry hint check enabled. Verify the hint, original diagnostic and positions independently. Record the production revision, command and results in `e-wrks/cod`, then update the paper with the production evidence. The [v0.7.2 choice rule](https://github.com/e-wrks/cod-lang/blob/v0.7.2/spec/libraries/Parser.md#backtracking-at-choice) describes ordinary backtracking. This follow-up concerns the observation after failed recovery.

### Two commands from the first milestone

Build **both `cod` and `cfe` from the start**. Consider an entry that prints the rate from the [billing package](CodProjectStructureAndPkgMgmt.md#directory-layout).

```cod
using "billing" { rate }
symbol from "std:io" @print;
behave @print(rate());
```

| Entry | What happens with a rate of 42 |
| --- | --- |
| `cod` | Compile for the host and run immediately, like the booter’s `--run`. Print 42 once. Leave the user's installed executable untouched. |
| `cfe` | Build and save the executable without starting it. There is no `--run` mode. Launching the saved program later prints 42 once. |

Both commands use the same compiler. Follow a source revision through the [shared CST and CoD IR](#from-concrete-syntax-to-cod-ir), module-world checks and native code generation. Keep inputs, diagnostics and outputs explicit so the eventual REPL can use the same compiler entry. After selecting the findings to report, send [structured records to the scoped `@logger`](ProductionFileIO.md#compiler-diagnostics-through-logging) supplied through the bundled `Logging` cap. A failed compilation cannot launch a stale program or publish a replacement. Only `cfe` offers cross-builds as target support arrives. Let actual package and formatting needs drive `codp` and `ffe`.

The [release targets](https://github.com/e-wrks/cod-seed/blob/72ccdcfc85a6c6861dbc505a1f1e92f8f67974b9/booter/docs/CompilerPipeline.md#running-with-cod-and-building-with-cfe)
for `cfe` are experimental availability in the first release and formal
support in 2.0.

**Semantic graph.** Plan one [CoD IR](CoDIR.md) for both commands. Carry resolved operations, identities, interpretations and source locations from module formation to [execution preparation](AheadOfTimeExecutionPreparation.md#selected-worlds-and-required-dynamic-context). Check the [symbol and family](ModuleWorlds.md#selecting-a-symbolic-procedure-family) through actual selection, a contribution and a call. Preserve source scopes and locations through LLVM lowering for [DWARF and LLDB](../README.md#toolchain-distribution-and-editor-integrations).

The [CoD¹ reference](CoDIR.md#coverage-and-order-of-work) prioritizes
comprehensive ADT coverage. Develop semantics and proofs just ahead of
the production feature that needs them. Production builds and verification
remain independent.

**Initial backend.** Emit verified LLVM bitcode (`.bc`) and use the matching Clang at `-O1` for both commands. This gives the first host clients one code generation path to exercise. The [charter](Manifesto.md#核心原则) sets different priorities. Measure time from an edit to entering the program for `cod`. For `cfe`, weigh build time against executable size and repeated execution time. The settings can diverge when production workloads justify it.

The [bootstrap measurements](https://github.com/e-wrks/cod-seed/blob/main/design/BootstrapAndProduction.md#current-bootstrap)
show why both build time and executable size matter. Measure cold and
cached production builds against the actual application before choosing
defaults for either command.

### Package cache

**Select sources before consulting the cache.** Resolve [whole-package replacements](../spec/Modules.md#package-replacement) first, including through aggregate libraries. Revalidate the consumer even when only the project's direct selections changed. A remaining worktree keeps its manual policy. A displaced package supplies no inputs from its checkout or image.

Both commands use the [project layout](CodProjectStructureAndPkgMgmt.md#production-dependency-sources) to distinguish the active package, dependencies the developer added manually and dependencies the toolchain manages. Make this decision for each package, including transitive dependencies.

**Rebuild the active package and manual dependencies from source.** On every invocation, read their current inputs, parse the modules reached from the entry and check them afresh. Read and write no cache files for these packages, even with clean worktrees and unchanged commits. This applies even if another project previously cached the same package. Within one invocation, share completed work across repeated imports. Discard temporary build files after use. The executable saved by `cfe` is a requested output.

**Cache managed dependencies under `~/.cache/cod/`.** Keep the local checkout and one current [DBMR](../docs/Glossary.md#dbmr) file of reusable compiler intermediates there for each managed Git package. Both commands use the same cache. The [package UUID](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies) identifies the canonical repository URL and stable branch. Record the resolved commit hash in the image. If the selected commit changes, bring the checkout to that revision and regenerate the package file, including when the branch moves back. The package UUID stays the same. Two stable branches have separate files even if both select the same commit.

Suppose the toolchain manages the billing dependency above. Run the caller with `cod`, then build it with `cfe`. Both reprocess the application. Both can reuse the same compatible billing results. Move only the selected billing branch to a commit returning 43. Regenerate its image and invalidate results that depended on the earlier rate. The next `cod` run and a newly built executable must give 43. A saved copy of the original executable still gives 42.

* **Honor manual selection.** Now add a [local billing worktree](CodProjectStructureAndPkgMgmt.md#building-against-an-unpublished-dependency) to the project and edit the rate to 44 without committing. Both commands must use 44 and leave the managed checkout and its image untouched. A loose source needs no invented package identity.
* **Reuse only compatible facts.** Check the dependencies and [module interpretation](#one-type-two-module-worlds) required by the result, the compiler and grammar versions, and any relevant options, target and ABI. Recompute when those facts are unavailable or disagree. A package file can hold results from several modules. It confers no visibility and imposes no LLVM module boundary.
* **Keep publication immutable.** Validate the [image and required layouts](../spec/Regions.md#layout-checksums) before typed access. Treat an absent, incomplete or incompatible cache as a miss. Build privately, [publish under a fresh name](../spec/Regions.md#publishing-a-private-graph), then switch the package’s current selection. Readers already using the previous image can finish. A failed refresh leaves the previous file intact and cannot make it valid for the new inputs.

Plan [persistent reuse after self-hosting](https://github.com/e-wrks/cod/blob/main/design/Packages.md#decide-whether-a-result-still-applies). Start with whole-package regeneration and [completed CoD IR](CoDIR.md#what-can-survive-a-compilation) as the candidate semantic content. Keep the image layout, auxiliary indexes, file naming and eviction policy in the compiler project. Live LLVM handles and process addresses stay local. Measure the cost of a package edit before adding finer invalidation.

### Bootstrap output and production parallelism

**C++ seed and CoD booter.** See [bootstrap build choices and evidence](https://github.com/e-wrks/cod-seed/blob/main/design/BootstrapAndProduction.md#current-bootstrap)
for the earlier single-module builds. The design below concerns production.

**Production architecture.** From the outset, design the CoD production compiler to emit multiple LLVM modules and to analyze and check independent work in parallel. Make the dependencies between semantic decisions explicit. Choose code generation boundaries independently of the [module worlds](#one-type-two-module-worlds) that govern source interpretation. For example, the adapter and the client must each retain their own meaning of `Parcel::minimum()` whether checked together or separately. Neither partitioning nor completion order may change the selected operations or the diagnostics owed to the caller.

**Execution order.** Use single-threaded compilation in the seed translator and the first production compiler it builds. Revisit parallel compilation after self-hosting succeeds. Parallel self-compilation also requires the [OS-thread-based swarm](../spec/Concurrency.md#launch-and-completion).

### What the first compiler must demonstrate

* Build the seed translator from pinned dependencies, then compile its C++ output for both production entries with the packaged Clang++. Use production pcl to parse the compiler's own sources. Record independent self-hosting separately when production can build its own successor without a seed or booter.
* Show how a real compiler change [improved the experience of maintaining CoD](#improving-cod-through-self-hosting). Compare what the author and reviewer had to find, understand and change before and after, including work moved into a shared library.
* Resolve, check and lower representative multi-module programs in the production compiler. Compare immediate execution with a later launch of the saved program. Change a local source without committing, then change only a [dependency revision](#package-cache). Both builds must honor the selected inputs. Report unsupported inputs at their source locations. No silent handoff to a seed or the booter.
* Preserve [module-world isolation](#one-type-two-module-worlds) when reusing declaration identities. Explain how bindings and permissions enter each world and where contributions to one identity merge.
* Recover through [damaged files](ParserCombinatorLibSupport.md#recovering-two-missing-initializers), retaining original byte spans and later independent diagnostics. Reject compilation of a recovered file with errors. Reuse the grammar across independent sessions and release either session's independently owned tree without invalidating the other. The [shared CST migration](#keep-damage-in-the-shared-tree) can continue alongside this work.
* Exercise [module-dependent expression grouping](#one-expression-two-imports) and compare observable results with independent expectations. Record supported forms and remaining limits. Full feature parity with `cod-seed` is unnecessary for this milestone.
* Measure parsing time and peak memory on real projects, including an edit followed by a fresh parse of the active package. Distinguish grammar construction from parsing so the cost of retaining or loading the graph can be evaluated.

### One type, two module worlds

In [compiler reviews](https://github.com/e-wrks/cod/blob/main/design/ModuleWorlds.md), ask which contributions are visible in each body's module world. Apply [isolation from formation](ModuleWorlds.md#local-references-during-formation) to the Haskell seed translator as well as production. For types and families, distinguish [complete local contents and direct verbatim reuse](CoDIR.md#one-identity-one-effective-definition) explicitly. Selection uses the same formed meaning in either case.

The seed translator must generate an independent C++ source subdirectory for **each module**, keeping equal paths in different packages distinct. Treat the package and logical path as output locations. Verify that the checker rejects foreign references independently of compiling and linking those units. Check initialization, active bindings and a single definition of each shared runtime entry point in the linked program. The [compiler record](https://github.com/e-wrks/cod/blob/main/design/HaskellSeed.md#generate-a-source-directory-for-each-module) tracks the correction and its acceptance.

* In [one client](ModuleWorlds.md#combining-the-same-type-through-two-selections), `Packed` and `Timed` both name `Parcel`. Both calls see the [merged definition](../spec/Modules.md#a-type-in-the-receiving-module-world). Following each alias back to its supplier would give different prices.
* In the [separate adapter and client bodies](ModuleWorlds.md#global-registration-anti-pattern), `policy` sees the adapter's private conformance. The client's own call sees only the base rate. Global registration would collapse the two prices.
* For the [imported helper](ModuleWorlds.md#importing-a-helper-can-change-its-calls),
  check both paths in one linked program. Changing only the helper from
  `import` to `using` changes the second answer from 29 to 11. Require
  explicit cross-world access during assembly and verify that it connects
  the targets already established by the respective module worlds.

Trace each body's meaning through reuse. The [existing parcel examples](https://github.com/e-wrks/cod-seed/tree/c739758ab7a0d14824433220632aeaded57d3fdd/workloads/level-2/type-qualified/public/parcel) illustrate the consequences. They add no [production test requirement](README.md#when-tests-cannot-settle-a-design-question).

### One expression, two imports

Two independent vocabulary modules both implement `⊗` as multiplication. One declares `infix left 1450 (⊗)`, the other `infix left 1550 (⊗)`. Each client selects one of them alongside standard addition and compiles the same function.

```cod
func score(a:UInt64, b:UInt64, c:UInt64) -> UInt64 {
    return a ⊗ b + c
}
```

For `score(2, 3, 4)`, addition at rank 1500 gives `2 * (3 + 4)` or **14** in the first client and `(2 * 3) + 4` or **10** in the second. A renamed re-export retains its origin's fixity. Selecting both origins under the same spelling must identify the conflict even if the spelling goes unused.

The [Unicode workload](https://github.com/e-wrks/cod-seed/tree/2bdf2a0073af81516e97678f1e2e10ef633cb862/workloads/level-2/unicode-profile) recognizes token boundaries. The [operator reader](https://github.com/e-wrks/cod-seed/tree/2bdf2a0073af81516e97678f1e2e10ef633cb862/workloads/level-3/operator-declarations) learns declarations within its own grammar. The production case adds [selection by operator family in the caller’s module world](../spec/Modules.md#selecting-user-defined-infix-operators) and [grouping before overload resolution](../spec/Source.md#user-defined-infix-fixity).

## Deciding how much analysis to implement

For each stage, identify what the caller needs, who establishes it and the smallest example that would go wrong without the check. Keep the [guarantees of accepted programs](README.md#when-to-defer-stronger-analysis) intact.

**Before CoD 2.0, do not develop or enable any optimization that depends on escape analysis.** This applies from the first milestone of `e-wrks/cod` to both `cod` and `cfe`, including optimized builds. Prefer a simple implementation whose correctness follows directly from the source operation. Keep the checks that enforce ownership, lifetime and access. See [production engineering guidance](https://github.com/e-wrks/cod/blob/main/design/Ownership.md).

| Decision | Example |
| --- | --- |
| Enforce a required guarantee before admitting the use. | A writable matrix view needs valid access to its actual backing owner. An annotation cannot make an expired loan valid. Preserve cleanup and failure behavior across native calls. |
| Use the simplest sound implementation the contract permits. | Retain checked bounds at runtime. Check explicit owner relationships and producer contracts. Distinguish an unproved requirement from a proven mismatch. Preserve promised inference, overload results and diagnostic recovery. |
| Implement the [first real use of a settled feature](#building-from-haskell). | A statistical caller that needs a binary64 result from C must be able to receive it through a checked boundary. |
| Measure alternatives for delivering the same operation. | Compare host edit-to-run time, peak memory, application results and the work a maintainer must repeat when a rule changes. |

Keep diagnostics actionable from the first milestone. Identify the failing use and the relevant declarations. Distinguish unavailable compiler support from an invalid program. Preserve required rejection, recovery and independent findings. Detailed explanations of a failed proof and automatic repair suggestions can follow [self-hosting](#independent-self-hosting).

Develop the compiler, the application and the checks together. Keep positive results, rejected inputs and resource lifetimes reproducible in the [graded workload layout](../README.md#planned-production-tools). Carry a test forward while it distinguishes an observable failure that matters to the application.

## Basic julia.cod

Start with a command-line analysis of ten measurements. The [numerical study](https://github.com/complyue/cod-project/blob/c58a5efd025d03b26c21a077c28f0a9cabdac35a/design/JuliaPackagePortability.md#two-ports-that-can-disprove-the-proposal) gives the inputs for a one-sample t-test against 5. Check mean 5.55, nine degrees of freedom and a two-sided p-value near 0.00947430516. Compare the confidence interval with a stated tolerance and include a negative statistic. Exercise numerical conversion, reduction, formatting and the [native C boundary](../spec/NativeInterop.md#declarations-and-scalar-results) to Rmath.

Freeze that array interface for an independent distance calculation. Select the first and third columns of a column-major matrix with rows `[1,3,5]` and `[2,4,6]`. Compute squared distances from those two observations to `[1,2]`, `[1,4]` and `[5,6]`. The two result rows must be `[0,4,32]` and `[32,20,0]`. Wrong axes or packed-storage assumptions change the answer. Check writeback through a writable view and rejection after its owner expires. Matrices, axes and strides belong in the library over CoD's [one-dimensional arrays](../spec/libraries/Collections.md#indexed-storage-and-traversal).

## BUI.cod

Put a plot beside a button in a native window. Drag across the plot edge, resize it, redraw two damaged rectangles in one frame and close during a pending redraw. Check event routing, clipping, one model update and resource release on normal and failed paths. Exercise native handles and callbacks. Reuse existing native graphics facilities where they meet the caller's needs. This compiled application already accepts interactive input.

Exercise [widget ownership and lexical resource collections](ProductionWidgetOwnership.md) by hiding an editor, closing its panel and restoring the same editor in another panel. Keep its selection, scroll position and undo history. Check which resource each close releases, including a failed transfer with a redraw pending.

## Bokeh.cod

Use BokehJS WebGL as a visual reference for a native CoD figure. The [plotting study](https://github.com/complyue/cod-project/blob/c58a5efd025d03b26c21a077c28f0a9cabdac35a/design/BUIAndBokehPortability.md#a-julia-view-used-by-two-figures) connects both previous packages.

Take the second row of a column-major matrix with rows `[10,20,30]` and `[11,21,31]`. The resulting stride-two view exposes `11, 21, 31` through the shared [series interface](CollectionsAndBuiltinContainers.md#series-as-a-container-abstraction). The plotting layer's `ColumnarDataSource` associates these values with rows A, B and C. Show B and C on the left and all three on the right. Selecting the first visible point on the left must select **B, value 21** in both.

Give each figure its own region for materialized rendering data. Close the left figure, retire its graphics resources when pending work permits, redraw the right figure and read 21 from the source. Repeat with an ordinary CoD series. Preserve the same row selection and picture.

## Interactive CoD

Introduce the REPL once Bokeh.cod is usable. Keep the main process alive while it starts, stops or restarts either of two **separate OS processes** on demand.

| Process | Responsibility |
| --- | --- |
| REPL main process | Retain the session, source revisions, compilation results, plotting definitions and current data version. Evaluate commands, route diagnostics and supervise both children. |
| Data preparation | Load inputs, perform analysis, construct a private result and publish a complete immutable DBMR version. |
| UI rendering | Own the windows, event loop and graphics resources. Open the selected data read-only and redraw the figures. |

Change the analysis while the previous plot remains usable. A compile error leaves the running application intact. If data preparation fails before publication, keep the previous version available. If the worker dies after [publication](../spec/Regions.md#publishing-a-private-graph) but before reporting success, check the published version before retrying. A successful switch allows old readers to finish with their existing mappings. Restart the UI from retained definitions and the selected data without repeating the analysis. Restart data preparation without closing the UI.

Interprocess communication carries commands, version identities, results and errors. The immutable image carries the shared data. A [go process](../spec/Concurrency.md#launch-and-completion) starts on a dedicated thread in a target swarm. That alone provides no independently restartable OS process. A [channel send](../spec/Concurrency.md#typed-messages) alone gives no evidence of completion. Decide the control protocol, acknowledgement and restart policy against the failure cases above. Leave live code replacement and incremental compilation open until the REPL workload needs them.

## Wider Julia ecosystem

Choose further ports by the new requirement each exposes. Candidates include distributions and stable numerical APIs, tabular processing and schemas, linear algebra and native backends, optimization and higher-order calls, automatic differentiation and specialization cost, differential equations and solver callbacks, and parallel computing across owners. Use upstream examples and tests to compare results and record what still needs an adapter. This stage has no fixed package inventory.

<a id="language-level-proofs"></a>

## GPU application backlog

Defer exploration and implementation until [independent production self-hosting](#independent-self-hosting) succeeds. The first CoD application to compile for GPU execution is [steady-snn](https://github.com/complyue/cod-project/tree/main/applications/steady-snn). Prioritize Apple Silicon for its unified memory capacity and the ease of sharing data between the CPU and GPU.

The GPU target applies only to the compiled application. Compiler execution and the existing milestone order stay unchanged. Backend and language choices remain open.

## Early CoD² research on language-level proofs

A [warehouse planner](https://github.com/e-wrks/cod-effects/blob/a49bd5a055c7b2e19e1092bf4f4f0c1bc4e001aa/papers/AlgebraicEffectsIsAllYouNeed.md#what-the-planner-can-check) wants retail orders to stop requesting stock from B. Urgent orders should still try B if C declines. After A declines a retail order, a faulty implementation could ask B, discard the reply and return the expected backorder decision. **How could an independent checker establish that no retail order ever requests B?**

The references below point to [Rattle’s December 2026 preview](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56). When the study begins, compare the latest Rattle revision with `3237c14` and revisit the examples against the applicable CoD release. The proof language, checker and integration with CoD remain open.

| Question for CoD² | Starting point in Rattle |
| --- | --- |
| Which facts must hold throughout execution? Check the reservation requests even if execution stops before a reply. State separately what holds on return, what [failure and cleanup](../spec/ResultsAndCleanup.md#deferred-failures-and-return-state) can change and when progress is assured. | The zlib example distinguishes [`OnCourse` and `Exits`](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/zlib/README.md#from-functions-to-executables). |
| Can a reviewer keep the human-confirmed agreement fixed while an agent replaces the graph and proof? Try [rechecking the evidence](ComprehendOnDemand.md#cod-2-proofs) without the agent or its conversation. | [Separate specifications, implementations and proofs](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md#setting-up-a-crate). |
| Can a proof follow the `Eq` implementation and `.hash()` selected together at dictionary construction? For [bin codes](../docs/IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code), ASCII case folding requires equal hashes for `A1` and `a1`. Exact equality permits a collision. [CoD v0.7.1](https://github.com/e-wrks/cod-lang/blob/v0.7.1/spec/libraries/Collections.md#selecting-key-operations) leaves these laws to the author. | [Laws for handwritten comparisons](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md#other-features). |
| What does the proof assume about the interpreter, compiler, native provider and external service? If a trace shows a request but no reply, what evidence establishes delivery to B or a change in stock? | [Trusted components and limits of I/O guarantees](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md). |

### Counterexamples for proof research

Collect the [design counterexamples](README.md#when-tests-cannot-settle-a-design-question) encountered during CoD¹ as potential requirements for CoD². Use [Rattle's separation of specifications, code and proofs](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md#setting-up-a-crate) as a research reference. For each case, ask what a person must confirm, which proposition captures it, what the implementation would have to demonstrate and which assumptions an independent checker would trust.

* **Recovery inside a callback.** Can a checker follow the [missing initializer](#attach-each-error-to-its-grammatical-parent) through its own binding and block, verify that formatting preserves the protected bytes exactly once and recover the same role after the surrounding calls change width?
* **Live lexical access.** In the [parser example](https://github.com/e-wrks/cod-seed/blob/a985f20e38d009cc2483147c904261dbf6eda3fb/design/OwnerRelativeReferences.md#managed-targets-before-cod-20), adding an unused loan after a callback made the compiler reject an earlier read. Can a checker establish that each synchronous invocation reads the [live slot of its supplier](https://github.com/e-wrks/cod-lang/blob/v0.7.3/spec/Calls.md#direct-lexical-access), including after an intervening write or backing move?
* **Module worlds.** For every resolved use, can the checker establish that the effective interpretation and permissions follow from bindings and selection paths admitted in that world? A trace of the keys hashed during compilation leaves this question open. Could the checker reestablish the claim when reusing a cached result? The [parcel example](#one-type-two-module-worlds) exposes a missing premise even when two prices happen to agree.
* **Scope of a guarantee.** A [returned reader](../spec/ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader) can choose a fresh owner at each successful invocation. What additional evidence would justify promising a single owner for all invocations? Can the checker identify where an explanation silently moves the choice outside the call?
* **Examples in context.** In the [two parser callers](https://github.com/e-wrks/cod-seed/tree/312bb4645e35050ace6a6a577947bbac07dcf19b/workloads/level-2/borrowed-result-owners#keeping-the-source-and-selected-tree), the same text can name a local cap in one module and an imported cap in another. Can we state which [owner relationships](../spec/ResultsAndCleanup.md#collecting-bounds-from-readers) both callers preserve, allowing different bindings and harmless editorial changes?
* **Documentation changes.** A [generic clause](../spec/Source.md#generic-clause-introducers) can keep the same introducer while a revision changes which parameter borrows a handle. Can a reviewer compare the roles, permissions and obligations claimed in the example with the ones in the declaration? A count of occurrences cannot detect that change.
* **Meaning of an explanation.** Can a reviewer trace “this client may call the method” to the particular binding and permission that justify it? A proof of UUID equality alone leaves that claim unsupported. Explore how to identify the first unsupported inference in a document, diagram or diagnostic. People still judge whether the [formal statement captures the intended meaning](ComprehendOnDemand.md#cod-2-proofs).

### Question for CoD³

Rattle’s [compressor checks the matches proposed by its planner](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/examples/zlib/README.md#the-algorithms). Could a small checker validate a proposed specialization against the original graph? Try code that inlines a preview handler, then switch to live reservations. Which assumptions fail and which evidence can the [verification rules](ComprehendOnDemand.md#verification-triggers) reuse before each execution?
