# CoD language design

The [CoD manifesto](Manifesto.md) makes the case for a traceable path from business intent to native execution and back. These chapters use worked examples to explain language decisions, compare alternatives and record open questions. The [language specification](../spec/README.md) catalogs the source forms, public modules and operation contracts covered by this edition. The [design topics](../docs/DesignTopics.md) identify questions that still need a concrete use case.

[One dictionary for Billing and Reports](CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports) follows a package replacement through direct and transitive dependencies, conflicts and re-exports. [Intrinsic dependencies](ModuleWorlds.md#scope-of-the-builtin-codlang-module) explain why some declarations stay builtin even when a replaceable library publishes them.

## Where to follow a compiler decision

Start with the caller and the [published contract](https://github.com/e-wrks/cod-lang/releases).
These notes explain what the caller can rely on, why an alternative fails
and which choices remain open. Follow the
[compiler design index](https://github.com/e-wrks/cod-seed/blob/main/design/README.md) for how the C++ seed and CoD booter
implement a decision, what they cover and how to reproduce a result.

| Question about a program | Engineering account |
| --- | --- |
| Which definition, method and active bindings does the call use? | [Module worlds](https://github.com/e-wrks/cod-seed/blob/main/design/ModuleWorlds.md), [selection](https://github.com/e-wrks/cod-seed/blob/main/design/Selection.md), [call entry](https://github.com/e-wrks/cod-seed/blob/main/design/CallEntry.md) |
| Which owner and target survive growth or a nested callback? | [Owner-relative references](https://github.com/e-wrks/cod-seed/blob/main/design/OwnerRelativeReferences.md), [backing growth](https://github.com/e-wrks/cod-seed/blob/main/design/BackingGrowth.md), [native providers](https://github.com/e-wrks/cod-seed/blob/main/design/NativeBoundary.md) |
| What crosses a deferred call or a parser continuation? | [Cleanup](https://github.com/e-wrks/cod-seed/blob/main/design/Cleanup.md), [composed actions](https://github.com/e-wrks/cod-seed/blob/main/design/ComposedActions.md), [results](https://github.com/e-wrks/cod-seed/blob/main/design/Results.md) |

The [production roadmap](ProductionCompilerRoadmap.md) describes future
callers and milestones. Follow the [greenfield plan](ProductionCompilerRoadmap.md#production-greenfield-development)
to the [production engineering decisions](https://github.com/e-wrks/cod/blob/main/design/README.md).
The [seed translator](ProductionCompilerRoadmap.md#building-from-haskell) and the CoD production compiler share that collection.
For a small example of what a checked operation must preserve, follow the
[CoD¹ IR reference](CoDIR.md#executable-semantic-reference) from a billing call to the selected tariff method.
Use `cod-seed/design/` to check for omissions. Trace each production rule to its own authority.
Keep the [bootstrap evidence](https://github.com/e-wrks/cod-seed/blob/main/design/BootstrapAndProduction.md) with the
compiler that produced it.

## Where an HLVM program gets its meaning

**Reject a second semantic language around any [HLVM](../docs/Glossary.md#hlvm).** The typed program graph specifies which operations the author selected and how they connect. The interpreter defines what each domain operation means. Together they must determine the program's behavior for the supplied inputs and effects. This [charter principle](Manifesto.md#cod-stages) applies to domain applications and to the compiler's own interpreters.

For example, a graph requests an append to a person's employment history. The append operation preserves existing relationships. If a separate script can silently turn that request into replacement, reading the graph and its operations no longer explains which relationships survive. Writing the script in CoD leaves the same problem.

Ask whether a compatible HLVM can execute the graph directly and obtain the intended behavior without the proposed layer. If a rule is missing, bring it to the domain's design. Reject any workaround that hides it in a driver, an extra instruction language or generated control flow. Sharing code, storage or execution machinery is fine when it preserves the graph's meaning.

See [independent quoted guards](TypeLevelProgramming.md#type-evaluation-engine), [choice in a grammar](ParserCombinatorLibSupport.md#packaged-production-parser) and the [production engineering decisions](https://github.com/e-wrks/cod/blob/main/design/README.md).

## When tests cannot settle a design question

**Using tests to guard a mental model is a serious engineering anti-pattern.** Consider the [two parcel quotes](ModuleWorlds.md#global-registration-anti-pattern). A compiler can print 130 and 100 while still consulting the wrong module world on other calls. An author can also describe the two outcomes correctly while teaching that every known declaration is visible everywhere.

**Watch for the opposite mistake.** “Each use gets its own interpretation” can explain 130 and 100 while incorrectly predicting 130 and 200 for [two aliases in one world](ModuleWorlds.md#combining-the-same-type-through-two-selections). Ask the author to derive both calls from the merged parents. Handing the checker two chosen methods assumes the answer.

For a [supplied body](CallableStorageAndHereAccess.md#an-effect-in-a-here-callback), ask which activation supplies a lexical slot, which bindings are active at invocation, and where a return goes. Treating a callback as a switch back to its supplier conflates all three. It would lose the writer installed between supply and invocation.

The wording matters. “Every visible method family has a UUID” follows from [declaration identity](../spec/Modules.md#declaration-identities). “Every method family with a UUID is visible” reverses the implication. Both sentences contain the same key terms. Ask the reviewer what the client may call when it selects only the adapter's policy. That question exposes the difference.

Scope can change a promise just as easily. Compare “each successful call chooses one owner” with “one owner is chosen for all successful calls”. A reader that returns a tree from A, then one from B, satisfies only the first statement. A demonstration that calls the reader once can support either reading. Review the [position of the owner binder](../spec/ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader) before approving the explanation.

| Design area | What a mechanical check can establish | What the reviewer must decide |
| --- | --- | --- |
| Specification, glossary and translation | Links resolve and examples parse. | Who may do what, in which scope, under which conditions? Has a permission become an obligation, or a one-way guarantee become an equivalence? |
| Diagrams and API examples | An example runs and the labels exist. | Does an arrow mean lookup, ownership or permission to extend? Does the example rely on a private selection that the reader lacks? |
| Diagnostics | The [use, definition and UUID](../spec/Modules.md#method-identities-in-error-reports) identify the right entities for this failure. | Does the explanation distinguish missing permission from missing compiler support? Would its advice preserve the author's intent? |
| Compiler architecture | A given caller gets its expected result. | Which facts justify the selection? Could a different caller, module world or cached interpretation invalidate them? |
| Release notes and implementation claims | A tag exists and a workload ran against a particular compiler. | Which rule did the release adopt? Which inputs did the compiler actually handle? Does the summary claim more than either establishes? |

**Do not add ineffective tests.** Before adding one, identify an observable failure it can distinguish, the independent reason for the expected outcome and what existing coverage misses. If the defect is a misleading explanation or an unsound design assumption, correct it at its source. Keyword counts, banned phrases, prose snapshots and tests that pin an internal representation cannot certify meaning. Exact spelling can matter when it is itself part of a public contract.

During CoD¹, record each such counterexample with the affected design or issue as a [candidate for CoD² proof research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research). Preserve the intended claim, the plausible mistake and a case that separates them. Link to that record wherever the distinction matters.

## When to defer stronger analysis

**Start with the guarantee.** Identify who establishes the fact, its scope and when the caller needs it. Try a declaration checked once at the producer. Preserve what clients may infer, including through forwarding, replacement and cleanup. During exploration a simpler rule may make a stronger analysis unnecessary. Once the rule is settled, [the first real need commits its implementation](ProductionCompilerRoadmap.md#building-from-haskell). During [bootstrap](ProductionCompilerRoadmap.md#independent-self-hosting), prioritize the cases that affect the compiler's own build or its correctness. Record peripheral cases briefly for review after self-hosting.

**Keep a static promise visible.** A [factory choosing a reader once](https://github.com/e-wrks/cod-lang/blob/58f9f70376008e571b7d6e6b83daba9cbdc81c38/design/ParameterUnification.md#choosing-a-reader-once) can publish a single hidden owner for that selection. A reader choosing anew on each invocation cannot offer the same proof. A client needing an exact input owner can use a shared-owner overload checked at the producer. An implementation branch behind a weaker public result would leave the client without the required fact.

**Count the author's work.** A [structural relay](https://github.com/e-wrks/cod-lang/blob/dbabedfa4fc0408668c0f6316dc3a81edd1cbfa4/design/ActionReceiverConstraints.md#forwarding-the-invocation-contract) can state its parameter kinds in one declaration. Both calls in `keep(keep(parse))` still infer their actual contracts. Omitting the kind annotations saves part of that declaration. Repeating the application's types at every use would impose a different cost and warrant review.

**Check every branch under one public promise.** Consider a parser that compares two trees only when they share an owner. Under the [owner identity rules](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner), it has received two live loans, a and b, with fixed owners A and B. The author can write the [comparison](ParameterUnification.md#when-an-owner-name-is-already-in-scope) directly.

```cod
if (A is not B) return false
return sameAtom(a, b)
```

The checker must use the equality on the continuing path. This caller needs no automatic proof through every [installation and relay](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7814994634). The guard cannot rescue a loan that expired before the test. If returning false would change the caller's intended behavior, that guard is no solution.

When evidence is missing, point to the unproved requirement and distinguish it from a proven conflict. Preserve the specified behavior, including failures. For example, given [the two overloads of route](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7806872424), the author can select one by writing `route(1:UInt64)`. The compiler still owes an [ambiguity diagnostic](../spec/Source.md#numeric-inference-and-text-literals) for `route(1)`. Silently choosing a method would be a correctness defect.

**Compare obligations by proof.** For a distinction the design already admits, use the facts at the call to check applicability. Compare the declared requirements with their mandatory consequences. A stronger requirement entails the weaker one and the reverse fails. Equivalent requirements give no distinction. For [crossed input equalities](https://github.com/e-wrks/cod-lang/blob/040feaa7aa440c7b9cc8b3c1cb22622f9e7662c9/design/CapabilitySelection.md#when-actual-owners-coincide), exhibit a split admitted on each side alone. Even when both apply, counting equalities cannot resolve the overlap. Preserve the ambiguity. An author can cover the intersection explicitly or consolidate the behaviors in one method if the public promise permits it.

Keep an experimental comparison separate from adopting a new overload distinction. For example, [mandatory prerequisites](https://github.com/e-wrks/cod-lang/blob/040feaa7aa440c7b9cc8b3c1cb22622f9e7662c9/spec/Calls.md#proposed-specificity-for-declared-knowhow-constraints) can distinguish two aligned requirement sets in a trial. Fallback availability can change applicability without adding a declared implication. Neither example establishes a priority between owner equalities and knowhow requirements.

**Record the boundary.** For open questions and deferred diagnostic analysis, keep the positive case, counterexample, extra work left to authors and a concrete reason to revisit the decision. Reopen it when a real caller cannot express the operation safely, repeated checks become costly or the planned analysis review begins. A required inference or diagnostic remains a delivery obligation. Bring a proposed change to public obligations, observable outcomes or departures to review.

## From business rules to execution

For an Lv assistance proposal, work through the same operation in Lean 4 first. Identify what Lean provides, what the domain author or agent had to supply and what someone still has to decide. Then follow the work from modeling to live use and back. Compare the effects on everyone involved, including work that a change shifts to someone else. The Lean exercise is a point of comparison, leaving room to invent other ways for people and agents to work together.

- [Semantic editing](SemanticEditing.md#interactive-review) — how a human and an agent maintain a shared rule. The differences shown in an interactive 2D view and in read-only textual code come from the same [changes to the graph](SemanticEditing.md#structural-diff).
- [Mapping layers in practice](ComprehendOnDemand.md#ogm-save) — how a Spring Data Neo4j save could drop existing relationships, and why [EF Core’s translation of one kind of query](ComprehendOnDemand.md#orm-query) had opposite costs on different workloads.
- [Comprehend on Demand, Compile on Demand](ComprehendOnDemand.md) — how CoD² could express and execute [rules for triggering verification](ComprehendOnDemand.md#verification-triggers), how CoD³ could check specialized code before each run and how execution could [pause for a missing rule and resume](ComprehendOnDemand.md#resume-after-review).
- [CoD² · 计算机辅助业务建模](SamenessAndConsensus.md) — how domain authors write [functional predications (功用律)](SamenessAndConsensus.md#functional-predication) in [Lv (律言)](SamenessAndConsensus.md#lv) to express claims and anticipated disagreements, check a business model against their expectations, uncover further conflicts and [compare compromises](SamenessAndConsensus.md#comparing-compromises). The [proposed architecture](SamenessAndConsensus.md#lv-artifacts) connects `.lv` source files, rules and inventory data.
- [律言 · 指称与操纵](LvDenotation.md) — proposed ways to name a person, identify an empty field and refer to the rule that selects a person. [Two paths through a shared rule](LvDenotation.md#sharing) show how an edit reached through one entry can affect both.
- [律言 · 为什么又要我签一次？](LvCollaboration.md) — a [replayable Lean 4 example](LvCollaboration.md#replay) shows why preserving the question in a handover can still leave an employee signing twice. [People and agents compare procedures](LvCollaboration.md#collaboration), challenge the agreement and check what happens when work resumes. [Computer-assisted cognition during operations](LvCollaboration.md#cognition) asks who frames the choice and which options should return when the next shift identifies an overlooked cost.
- [Shared ontology databases](DomainLanguageDesign.md#shared-ontology-databases-across-domains) — how any number of domains agree on what to share, retain their own responsibilities and query published graphs locally.
- [Checking two domains together](DomainLanguageDesign.md#checking-two-domains-together) — a first integration test using order and inventory models, handlers and execution paths.

## Language and modules

For the binding and execution rules, see [modules, entry files and startup](../spec/Modules.md).

- [Production compiler roadmap](ProductionCompilerRoadmap.md) — the first pcl-based frontend, [which analysis a workload needs](ProductionCompilerRoadmap.md#deciding-how-much-analysis-to-implement), the scientific data explorer and the multi-process REPL.
- [From concrete syntax to CoD IR](ProductionCompilerRoadmap.md#from-concrete-syntax-to-cod-ir) — how the formatter, editor and compiler share a revision, and [which declaration an editor shows](ModuleWorlds.md#what-the-editor-shows-in-base) when importing a body changes its calls.
- [One tree with two ways to read it](ProductionCompilerRoadmap.md#one-tree-with-two-ways-to-read-it) — how source order and typed grammatical access reach the same semicolon.
- [Use each Piece as a written leaf](ProductionCompilerRoadmap.md#use-each-piece-as-a-written-leaf) — how the lexer supplies one sequence to the grammar, formatter and editor.
- [Parse the Piece sequence through pcl](ProductionCompilerRoadmap.md#parse-the-piece-sequence-through-pcl) — how independent sessions share the leaves while [one cursor per session](ParserCombinatorLibSupport.md#one-input-cursor-per-session) keeps retry and lookahead consistent.
- [Indexed inputs](ParserCombinatorLibSupport.md#indexed-inputs) — the [three readonly operations](ParserCombinatorLibSupport.md#the-indexed-input-contract), [byte and leaf delivery](ParserCombinatorLibSupport.md#receive-the-selected-element) and [the exclusive byte end](ProductionCompilerRoadmap.md#index-the-written-pieces).
- [Forward an indexed read](ParserCombinatorLibSupport.md#forward-one-indexed-read) — when to [advance before returning](ParserCombinatorLibSupport.md#advance-after-one-read), [choose an arm](ParserCombinatorLibSupport.md#when-an-arm-returns-a-span-and-fails) or [replace a stored reader](ParserCombinatorLibSupport.md#replace-a-stored-reader).
- [Keep damage in the shared tree](ProductionCompilerRoadmap.md#keep-damage-in-the-shared-tree) — how to retain two missing closers at one byte position and [format around an error](../docs/IdiomaticsGuideline.md#formatting-around-an-error).
- [Attach each error to its grammatical parent](ProductionCompilerRoadmap.md#attach-each-error-to-its-grammatical-parent) — why an unfinished binding needs the same protection in an `if` group and a trailing callback.
- [Format reliable parents and protect damaged children](ProductionCompilerRoadmap.md#format-reliable-parents-and-protect-damaged-children) — why two unfinished statements should leave [all three procedures](../docs/IdiomaticsGuideline.md#errors-in-separate-procedures) available for formatting.
- [Derive layout from the CST alone](ProductionCompilerRoadmap.md#derive-layout-from-the-cst-alone) — why changing or suppressing diagnostics must leave formatting unchanged.
- [Deliver a whole document with `ffe`](ProductionCompilerRoadmap.md#deliver-a-whole-document-with-ffe) — why a successful replacement can carry a syntax diagnostic for the input.
- [Highlight a revision in two stages](ProductionCompilerRoadmap.md#highlight-a-revision-in-two-stages) — what stays visible while typing, during recovery and when a dependency changes.
- [Domain language design: discussion and decision tracker](DomainLanguageDesign.md)
- [Module worlds and flat TLS bindings](ModuleWorlds.md)
- [Namespace modules with `__modu__.cod`](NamespaceModules.md)
- [CoD project layout and bootstrap dependency roots](CodProjectStructureAndPkgMgmt.md)

## Values, types and operations

Look up [source forms and enum members](../spec/Source.md), [numeric and unit conversions](../spec/Storage.md#units-and-nominal-scalar-domains) and [the string library](../spec/libraries/String.md).

- [Typed enums](TypedEnums.md)
- [Numeric literals and module defaults](NumericLiterals.md)
- [Scalar units, strict brands and array index domains](ScalarUnitsAndIndexTypes.md)
- [Named quantities and lossless numeric compatibility](NamedQuantitiesAndNumericCompatibility.md)
- [Fixed-width fractions and representation-independent units](FixedWidthFractions.md)
- [UTF-8 strings and C string arguments](Utf8Strings.md)
- [Building and rendering UTF-8 text](StringBuilding.md)
- [Type-level programming in CoD](TypeLevelProgramming.md)

## Owners, storage and construction

See [construction and owner permissions](../spec/Storage.md), [regional graphs and DBMR publication](../spec/Regions.md), [reuse managers](../spec/BuiltinModules.md#manager-selection-and-field-policy) and [native loans and handles](../spec/NativeInterop.md).

- [CoD regional ownership: syntax, semantics and use](RegionalOwnership.md)
- [Product transfer, shared children and required-reference cycles](GraphTransfer.md)
- [Nested regions, module images and root-directed compaction](NestedRegions.md)
- [CoD Regional Memory Vision and Implementation Tracker](GraphGrainedMemoryManagement.md)
- [Regional and lexical storage: reference-model refactoring](RegionalAndLexicalStorageRefactor.md)
- [CoD construction, bits ADTs and region acquisition](ConstructionAndAcquisition.md)
- [Reuse managers and placement](ReuseImplementationPlan.md)
- [Native C interoperability](NativeInterop.md)

## Calls, effects and control

See [callable and effect forms](../spec/Calls.md), [results and deferred cleanup](../spec/ResultsAndCleanup.md), [Actor and channel contracts](../spec/Concurrency.md) and [monad operation families](../spec/libraries/Monad.md#operation-families).

- [Callable storage and direct lexical access](CallableStorageAndHereAccess.md)
- [Function values, here callables and declared place aliases](CallableViewsAndCaptures.md)
- [Scalar call results and receiving storage](ScalarCallResults.md)
- [Callable result-type inference](CallableResultInference.md)
- [Type and owner parameter unification across calls and stored callables](ParameterUnification.md)
- [CoD symbols, dynamic scope and callable kinds](SymbolicDynamicScope.md)
- [Global Variables Done Right: Module Worlds and TLS Bindings](GlobalVariablesDoneRight.md)
- [CoD exception control and regional cleanup](ExceptionControl.md)
- [Static checks for deferred execution](DeferredExecutionChecks.md)
- [Ahead-of-time execution preparation and runtime micro-dispatch](AheadOfTimeExecutionPreparation.md)
- [Actors and typed chan: network and cluster research](ActorChannels.md)
- [Explicit tail transfer between parser productions](ParserCombinatorLibSupport.md#tail-transfer-between-productions)
- [Pure functions, knot-tying and implicit TCO: deferred research plan](ConstFunctionsAndTailCalls.md)

## Library and research directions

The reference covers [synchronous iteration](../spec/Iteration.md), [collections](../spec/libraries/Collections.md) and [filesystem paths](../spec/libraries/Paths.md).

- [Ranged for-loops and synchronous generators](RangedForAndGenerators.md)
- [Container interfaces and collection implementations](CollectionsAndBuiltinContainers.md)
- [Production libraries for files, data formats, standard streams and logging](ProductionFileIO.md)
- [Production GUI widgets, native handle inheritance and ownership transfer through `here_` collections](ProductionWidgetOwnership.md)
- [Producers and Transformers for Nondeterministic Comprehensions](ProducersAndTransformers.md)
- [Parser combinator lib support](ParserCombinatorLibSupport.md) · [Unicode spelling in declarations and expression probes](ParserCombinatorLibSupport.md#one-spelling-in-two-places)

For source formatting, see the [idiomatics guideline](../docs/IdiomaticsGuideline.md).
