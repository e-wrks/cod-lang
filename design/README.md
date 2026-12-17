# CoD language design

The [CoD manifesto](Manifesto.md) makes the case for a traceable path from business intent to native execution and back. These chapters use worked examples to explain language decisions, compare alternatives and record open questions. The [language specification](../spec/README.md) catalogs the source forms, public modules and operation contracts covered by this edition. The [design topics](../docs/DesignTopics.md) identify questions that still need a concrete use case.

## When to defer stronger analysis

**Preserve the guarantee and give the author a practical way to establish it.** Start with the fact the caller needs. If a local annotation or branch expresses the caller's intent and the checker can verify it, weigh the cost of that step against the cost of inferring the fact automatically. Defer disproportionate analysis as a routine design decision.

Consider a parser that compares two trees only when they share an owner. Under the [virtual owner proposal](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner), it has received two live loans, a and b, with fixed owners A and B. The author can write the [comparison](ParameterUnification.md#when-an-owner-name-is-already-in-scope) directly.

```cod
if (A is not B) return false
return sameAtom(a, b)
```

The checker must use the equality on the continuing path. It can defer proving the same fact automatically through every [installation and relay](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7814994634). The guard cannot rescue a loan that expired before the test. If returning false would change the caller's intended behavior, that guard is no solution.

When evidence is missing, point to the unproved requirement and distinguish it from a proven conflict. Preserve the specified behavior, including failures. For example, given [the two overloads of route](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7806872424), the author can select one by writing `route(1:UInt64)`. The compiler still owes an [ambiguity diagnostic](../spec/Source.md#numeric-inference-and-text-literals) for `route(1)`. Silently choosing a method would be a correctness defect.

Record the positive case, the counterexample, the extra work left to callers and a concrete reason to revisit the decision. Reopen it when a real caller cannot express the operation safely, repeated checks become costly or the planned analysis review begins. A required inference or diagnostic remains a delivery obligation.

## From business rules to execution

- [Semantic editing](SemanticEditing.md#interactive-review) — how a human and an agent maintain a shared rule. The differences shown in an interactive 2D view and in read-only textual code come from the same [changes to the graph](SemanticEditing.md#structural-diff).
- [Mapping layers in practice](ComprehendOnDemand.md#ogm-save) — how a Spring Data Neo4j save could drop existing relationships, and why [EF Core’s translation of one kind of query](ComprehendOnDemand.md#orm-query) had opposite costs on different workloads.
- [Comprehend on Demand, Compile on Demand](ComprehendOnDemand.md) — how CoD² could express and execute [rules for triggering verification](ComprehendOnDemand.md#verification-triggers) and how CoD³ could use them before running specialized code.
- [Shared ontology databases](DomainLanguageDesign.md#shared-ontology-databases-across-domains) — how any number of domains agree on what to share, retain their own responsibilities and query published graphs locally.
- [Checking two domains together](DomainLanguageDesign.md#checking-two-domains-together) — a first integration test using order and inventory models, handlers and execution paths.

## Language and modules

For the binding and execution rules, see [modules, entry files and startup](../spec/Modules.md).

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
- [Producers and Transformers for Nondeterministic Comprehensions](ProducersAndTransformers.md)
- [Parser combinator lib support](ParserCombinatorLibSupport.md)

For source formatting, see the [idiomatics guideline](../docs/IdiomaticsGuideline.md).
