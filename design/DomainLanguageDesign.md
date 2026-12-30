# Domain language design: discussion and decision tracker

Discussion revision: 268

Recorded: 2026-12-12

Phase: coordinated language/SNN design, implementation planning and validation.


## Declaration annotations

Type annotations use one colon: `val count:i64`, `ref node:Node in O`, `symbol @limit:u64`, `region arena:Root` and `∀[region r:NodeStore]`. Callable result annotations use an arrow, such as `function size(node:Node in O) -> const u64 ∀[owner O]`. A double colon used for a type annotation receives the migration diagnostic. The exact `::` token introduces a [type-qualified method](../spec/Calls.md#type-qualified-methods) when the qualifier and member occur in that grammar. `<:` remains the separate subtype token; module paths are quoted; UoM and planned fraction syntax retain their existing roles. H-318 covers this source grammar and migration, with no numeric or representation change.

## Module-world architecture

Each module constructs its own world, explicitly exports information available to receivers, and merges information about identical imported identities in its own copy. Cross-module world editing is impossible at compile time and runtime under H-245. Compilation determines the flattened TLS shape; runtime effects change and restore typed symbolic pointers. Registered symbol objects, types, callable declarations and methods are module-world entities. Definitions/extensions compose those semantics without effects; reached handler definitions install scoped activations. Bare symbol lookup, TLS reads, construction and invocation are distinct. [Module worlds](ModuleWorlds.md) records the construction, publication and execution boundaries.

H-236 requires architecture to govern local lookup behavior. Receiver-owned identity records unify information reached through several aliases; selected callable interpretations retain their distinct contexts. H-235 keeps construction and invocation machinery internal. Ordinary calls do not require a public world object or an invocation protocol. Local-value versus direct-call lookup remains a separate naming question; this architecture does not silently decide it.

H-237/H-238 distinguishes different entity sets rather than two views of the same generic objects. H-239 defines TLS as a flat collection of typed symbolic pointers: symbol and type identities are independent, and a current value may originate from another module-world copy if its type identity is compatible. H-240 gives each module its own semantic world, using Julia as a comparison. H-241 places this architecture in [Global Variables Done Right](GlobalVariablesDoneRight.md). Execution stage is a separate dimension; [D-15](ModuleWorlds.md) inventories the entities, construction rules and their WPO implementation. No cross-module world editor is part of the model.

H-247 defines export as publication of an identity under an alias. H-248 requires identity-centered records with independent local/public aliases; source selection is read-only. H-253 requires conflicting inherited or selected overloads to reject. Future arbitration syntax and full-document qualification remain pending-human.

H-375 requires overload resolution to use actual types, including through abstract parameters and results. Compile-time method selection can eliminate runtime dispatch when the facts suffice. H-376 requires WPO/AOT coverage before execution of the selected composition. H-396 directs shared native method bodies and local micro-dispatch, using concrete-type discriminators and proven facts at call sites; coverage does not require tuple-specific method bodies. The remaining H-251 questions concern physical type evidence, ABI and reflection, not whether a valid abstract call may dispatch dynamically. [Concrete-type evidence](ModuleWorlds.md#actual-type-dispatch-and-concrete-type-evidence) and [D-21](AheadOfTimeExecutionPreparation.md) separate that mechanism work from the settled behavior. Static parallel module interpretations coexist independently of the AOT/JIT strategy.

H-257/H-258 requires nearest lexical callee lookup, shadowing warnings, distinct callable identities and signature-only declarations, and separate evaluated bits/storage places. Declarations require parameter/result signatures and permit type parameters and varargs. H-256 reserves fraction comments; H-260/H-261 requires representation-independent quantities and lossless widening. D-16 remains the fraction compatibility constraint; current compiler coverage is recorded separately.

## Confirmed direction

Cross-process send/receive of regional packets and region-backed resources shared through dynamic context are distinct scenarios under H-180. They share storage/lifetime invariants, but capture replay, resource installation and packet consumption are different operations. Neither scenario defines the other’s access or cleanup contract.

The following table summarizes the scope of the working design. Use the published version and its specification to cite the released contract. [Design workflow](../AGENTS.md#design-issues-pull-requests-and-releases)

| Goal | Confirmed direction | Discussion coverage |
| --- | --- | --- |
| G-01 | Use a memory region (`mem_region` in the discussion) as an IPC packet. Its header includes the total binary length. After complete reception, invoke a designated member method on the packet's entry object to apply it. | DL-02, DL-04, DL-05 |
| G-02 | Use DBMR as the local ontology database, supporting business retrieval, statistics and CRUD. Ordinary operations do not reclaim space; periodically rebuild its payload and backing file for compaction. | DL-06–DL-09, [shared read-only revisions](#shared-ontology-databases-across-domains) |
| G-03 | Give the domain language explicit ADT semantics, including sum/product types, method invocation and memory management. | DL-01–DL-03 |
| G-04 | Provide C/C++ compatibility interfaces for interoperability with other language runtimes. | DL-11 |
| G-05 | Advance language and SNN design, implementation and validation together, using simulator requirements to choose useful initial language features. | H-96; DL-12–DL-16 |
| G-06 | Nominal symbols, Actor-local scoped effects, captured/current procedure invocation, lexical functions and lexical or symbol-bound procedures, with whole-program call-path checking. | H-96–H-98, H-102–H-104, H-180; DL-02, DL-14, DL-15 |
| G-07 | User storage defaults to lexical or regional placement. The intrinsic `crt` owner permits explicit manual heap storage. Captures are bits or regional pointers. Each region contains one direct-pointer graph. Relationships between regions are logical business associations. | H-99/H-100/H-156/H-157, P-851, DL-03, DL-08, DL-15 |

H-352 assigns update/versioning behavior to the selected library's `<-` methods rather than one mandatory DBMR-wide policy. Actor-model design supplies language-level facilities for application outcomes and recovery; applications choose their business protocol. Snapshot save/replace and intrinsic SPI support are planning directions, with their operational interfaces still to be designed.

## Scope and invariants

The discussion joins language semantics, IPC entry execution, DBMR operations and compaction into one coherent design. It also tracks how the language relates to the charter's typed business graphs, ontology, effects, multi-region integration and readable views of program graphs.

The [charter](Manifesto.md#核心原则) states the guiding principles. [Regional ownership](RegionalOwnership.md) requires zero-cost whole-region relocation, region-only allocation for regional objects, no regional copy/move semantics, and explicit region-aware references and lifetimes. A language proposal must explain how it preserves these constraints. They do not imply that object-by-object compaction is free.

H-96 puts coordinated language/application development in scope. Define a bounded contract for each increment and track unresolved choices in design issues. A concrete parser, type theory, transport, transaction model, concurrent collector, wire ABI, query language and code-generation dependency remain choices for their respective designs. Follow the implementing repository's rules for its toolchain, builds and tests. The scope of the first language version is open. Keep the broader GADT, kind-level and multi-domain goals in view when choosing it.

`apply`, `Result`, `execution_context` and similar names below are explanatory notation, not chosen syntax or API names. The host language does not determine CoD semantics.

## Discussion dashboard

**Status vocabulary.** An `open` topic needs discussion. A `proposed` topic has a candidate answer. The status `confirmed` marks a settled design with a stated scope. A `superseded` entry points to its replacement. Earlier `pending-human` entries mark open questions. Discuss open questions in their issues and link any specification changes to their PRs. The published version establishes the contract, and compiler coverage is tracked separately.

The sixteen topics contain confirmed local propositions and open implementation/design questions. DL-14/DL-15 link the current symbol, callable and storage decisions; DL-16 links the application-owned development plan. Topic completion does not follow from a direction alone.

| Topic | Decision to reach | Related topics |
| --- | --- | --- |
| [DL-01](#dl-01) | Semantic units, ADTs and the initial type/ontology core | DL-02, DL-08, DL-10 |
| [DL-02](#dl-02) | Methods, effects and entry-object execution | DL-01, DL-03, DL-05 |
| [DL-03](#dl-03) | Region ownership, borrowing and allocation | DL-04, DL-07, DL-08 |
| [DL-04](#dl-04) | Packet lifecycle, framing and binary compatibility | DL-01, DL-03, DL-08 |
| [DL-05](#dl-05) | Application outcomes, durability and retry behavior | DL-02, DL-06, DL-09 |
| [DL-06](#dl-06) | Database updates, visibility and history | DL-05, DL-07, DL-09 |
| [DL-07](#dl-07) | Retrieval, statistics and indexes | DL-03, DL-06, DL-08 |
| [DL-08](#dl-08) | Identity, references, versions and domain integration | DL-01, DL-03, DL-09 |
| [DL-09](#dl-09) | Compaction, retention and backing-file publication | DL-05, DL-06, DL-08 |
| [DL-10](#dl-10) | Program graphs, diagnostics and semantic editing | DL-01, DL-08, DL-12 |
| [DL-11](#dl-11) | C/C++ and foreign-runtime interfaces | DL-02, DL-03, DL-04 |
| [DL-12](#dl-12) | Initial implementation scope and execution strategy | DL-01, DL-02, DL-10, DL-11 |
| [DL-13](#dl-13) | Worked examples, acceptance and development timing | All topics |
| [DL-14](#dl-14) | Symbols, dynamic bindings and whole-program call-path checking | DL-02, DL-08, DL-12 |
| [DL-15](#dl-15) | Callable kinds, expression results, storage and captures | DL-01–DL-03, DL-14 |
| [DL-16](#dl-16) | Paired language/SNN implementation and validation increments | DL-12–DL-15 |

## Topic records

<a id="dl-01"></a>
### DL-01 — Semantic units, ADTs and ontology

**Question:** What does the language define and preserve: domain types and values, method/program graphs, ontology relations, or which initial subset of them?

- Preserve strict branded identity under H-125 and independent compile-time UoM identities under H-128; structural layout alone does not establish equivalence. Use the named sum constructors and [case contract](#case-expressions-and-branch-local-variables) for ordinary alternatives and advisory coverage. Recursive types, equality and admissible regional fields retain their own scopes. Keep semantic type identity separate from physical layout.
- Distinguish ordinary ADTs from indexed GADTs. Specify the initial role of type parameters, kind checking, inference and type equivalence without silently treating the full long-term type theory as already selected.
- Decide which ontology relations and constraints are first-class, what is explicitly asserted versus inferred, when a missing fact means unknown rather than false, and who can authorize a mapping. Similar field layouts do not establish conceptual equivalence.
- Explain how domain signatures can be loaded and checked without requiring every domain constructor to become a fixed host-language enum. Distinguish published definitions from parser/solver scratch state.

**Current scalar discussion:** [ScalarUnitsAndIndexTypes](ScalarUnitsAndIndexTypes.md), D-11, compares newtype-style wrappers with UoM arithmetic against actual pool formulas. Arrays declare an index type; scalar operations must preserve or explicitly transform its meaning. H-128 makes UoMs independent named compile-time entities with first-class type identities, same-name distinct definitions and identity-preserving local aliases; they are not represented by symbols. H-130 supplies pure conversion methods with Julia-style overload resolution on argument types. H-134 specifies fresh UoM definitions and one-shot using selections, with no UoM import. H-135–H-138 specify parameter-controlled conversion and compile-time route choice. H-131 adds parenthesized operator names such as `(+)` for readable method definitions; D-11 distinguishes pure conversion/index functions from the mixed function/procedure operation overloads specified by H-153–H-155/H-158/H-159 in D-10; unary/binary methods use argument count and types. H-132 plans compound UoMs for future physical-quantity use and defers their implementation; compound equivalence/inference does not block this increment. Index origins and literal rules remain open within the bounded interface discussion. H-126 requests analysis before selecting the mechanism.

**Planned fraction compatibility:** [FixedWidthFractions](FixedWidthFractions.md), D-16, describes intrinsic fixed-width `Int64//Int32`-style bits representations independent of UoM, unreduced arithmetic, explicit same-type `canonical`, `//` construction/output and `#` line comments. The compiler reserves `//` with a diagnostic and uses `#` comments under K-401. Fraction implementation is deferred. K-401/K-402 establish the separate H-256 comment/UoM prerequisites; H-260/H-261 supplies independent unit declarations, typed quantities and lossless primitive widening. Subsequent language designs and implementations must check this plan; conflicts with accepted requirements are design obstacles for human discussion before implementing the affected choice. Exact promotion, layout, qualifier and precedence rules remain open. This does not introduce denominator units, arbitrary precision or fraction-specific ownership.

**Proposal to discuss:** start from a small explicit sum/product and method core whose checked representation can carry business logic and evolve toward regional GADTs. Decide the necessary indexed features from concrete programs.

A domain's **ontology** defines its concepts, relationships and constraints. In order processing, a product may be sold by the box. Inventory tracks stock units. [Using both ontologies together](#binding-orders-to-inventory) requires a mapping valid for the product, packaging revision and order in question. **Facts** identify the quantity ordered and the inventory revision read. A **program** determines when to reserve stock and how to handle acceptance, refusal or failure. All three can be typed graphs with independent identities, access rules and lifetimes.

A [DCG](../docs/Glossary.md#dcg) lets several operations share one rule. A [regional GADT](../docs/Glossary.md#regional-gadt) can constrain which instructions connect by their input, result and effect requirements. [DBMR](GraphGrainedMemoryManagement.md#dbmr-as-a-storage-technique) preserves a graph. A compatible [HLVM](../docs/Glossary.md#hlvm) interprets its instructions. None of these roles establishes that a service reports a refusal truthfully. [Constructor example](SymbolicDynamicScope.md#typed-dbmr-programs-and-domain-vocabularies) · [Kinds, types and values](TypeLevelProgramming.md#semantic-levels-and-evaluation-stages)

**Decision evidence:** one domain definition, one business program with a result-dependent branch, an invalid construction that is rejected, and the exact boundary between value, type and kind representations.

#### Comma-separated fields and receivers

Product fields and enum members need unambiguous boundaries when an author splits a declaration across lines.

A product such as `data SourceSpan { first:ByteOffset, past:ByteOffset }` separates its two fields in the same way as a pattern receiving them. [Rule for all comma-separated lists](../spec/Source.md#comma-separated-lists) · [Static literals and index arguments](CollectionsAndBuiltinContainers.md#static-array-literals)

The [production parser review](https://github.com/e-wrks/cod/pull/61) raised the same question for ordinary parameters and calls. A developer adding a fourth argument on its own line can leave the previous line intact. In `score(2, 3, 4,)` the closing parenthesis finishes a three-argument call. In `score(2,,4)` the second comma exposes a missing entry. Preserve that distinction during recovery. A grammar for another language can still [require an argument after every comma](ParserCombinatorLibSupport.md#recovering-a-missing-argument). [Decision #174](https://github.com/e-wrks/cod-lang/issues/174)

The same entry and trailing-comma rule applies to positional make by init and named return lists. A named return already uses commas, as in `return { n -> count, ok -> ready }`. An omitted source label in a labeled receiving item ends at the comma or the closing delimiter. In `{ val count <-, val ready <- } := inspect()`, each receiver selects its same-named field. The comma introduces no evaluation, new scope or sequencing guarantee. Each production preserves its field order, access and evaluation rules. [Receiving specifications](ConstructionAndAcquisition.md#receiving-specifications)

Executable blocks keep ordinary statement boundaries. For example, `make Bounds in r { high <- 9; low <- 3 }` runs two field writes. The same distinction applies to ctor bodies, exception initialization and case arm bodies. The vertical bar still separates sum alternatives. A semicolon after a closing delimiter belongs to the enclosing production. [Statement boundaries](SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux)

Reject a retired separator at the offending list and report later
independent errors. A failed compilation must preserve prior outputs.

#### Abstract types and data declarations

H-209 separates declarations by purpose: `type` declares an abstract type; `data` declares a concrete product/sum representation. H-210 uses `<:` to declare subtype relationships. Both are type definitions with nominal module-defined identities; data is not a value declaration, and an abstract type is not a symbolic dynamic variable.

The builtin module `"cod/lang"` declares the abstract type `Reuse` and the `@reuse` procedure family. Concrete storage managers declare ordinary nominal conformance. In the module defining `Page`, `reuse Page { bytes }` implicitly extends that family. For a per-instance choice the author writes `import "cod/lang" proc @reuse` and defines the method with ordinary CoD control flow. Omitting both forms selects shallow reuse everywhere. [Field policy and example](RegionalOwnership.md#intrinsic-field-selection-for-reuse)

Illustrative product and abstract declaration headers follow. Abstract declarations have no Interface body:

```text
type RegionStore;
type NodeStore <: RegionStore;

data ArenaRoot <: NodeStore { used:u64, limit:u64 }
data PoolRoot  <: NodeStore { head:u32, count:u32 }
```

The abstract NodeStore <: RegionStore edge is nominal and inherits methods. Data-to-abstract <: explicitly declares interface conformance under H-218; it is required rather than informational. Neither relationship implies shared fields or offsets. The illustrative names/headers specify no allocator behavior and are not executable fixtures. Type aliases preserve the original nominal identity, independently of whether a conformance declaration is visible in the receiving module.

See [Nominal declarations and construction](../spec/Storage.md#nominal-declarations-and-construction).

Abstract-to-abstract <: stays nominal; similar method signatures do not make abstract declarations parent/child or identical. An abstract type may have multiple abstract parents. Each declared parent contributes its nominal inherited methods and applicable abstract-method obligations; ordinary visibility, declaration compatibility and the unique-best rule for overload resolution continue to govern their use. This is not concrete-layout inheritance or a second data representation. A concrete data identity may independently conform to several abstractions through explicit declarations.

H-218 requires a declared relation for data applicability to an abstract constraint. Matching method signatures or fields cannot manufacture that relation. With an available declaration, the compiler can select methods constrained by the abstraction and then validate each demanded call's signature, access, effects, lifetime and visible implementation. An uncalled missing implementation does not invalidate the declaration. There is no Interface body, eager complete-body inventory or structural-conformance inference.

Two adapter modules can publish different conformances for the same data type using head-only declarations.

```cod
# adapter-a.cod
import "model.cod" SomeADT;
using "interfaces.cod" SomeAbsType;
data SomeADT <: SomeAbsType;
export SomeADT;

# adapter-b.cod
import "model.cod" SomeADT;
using "interfaces.cod" AnotherAbsType;
data SomeADT <: AnotherAbsType;
export SomeADT;
```

H-527–H-535 adds [disjoint declarations with existing endpoint-ancestry exemptions](SymbolicDynamicScope.md#disjoint-declarations-and-exempt-inheritance-paths) as a separately scoped constraint on the fused inheritance graph. A shorter conformance declaration for an already established indirect relation accepts with a warning: show the existing path and explain that intermediate abstractions and their method contracts remain applicable. This does not add a new independent path, erase an old path or eagerly require every method implementation. Publication carries the original record; H-532 requires a locally defined or explicitly imported endpoint for each newly constrained pair. A subtype cannot independently select two listed parents: X <: A followed by X <: B rejects even when B <: A is exempt; X <: B followed by X <: A only restates an existing relationship and warns. This general rule also prevents adding Error conformance to an established checked exception. The existing type graph supplies exemptions without a separate path store. D-10 retains finite generic/cyclic proof boundaries.

Neither adapter defines fields, allocates an object or creates another identity named SomeADT. The declarations add explicit relationships between resolved identities. A relation to a child abstraction can reach its nominal ancestors; satisfying multiple unrelated abstractions does not rank those abstractions against one another. If methods constrained by two unrelated applicable abstractions are equally specific, overload resolution reports ambiguity in either declaration order.

H-220 distinguishes declaration permission from consumer visibility. An adapter must explicitly import the ADT before declaring `data D <: A;`; merely using D supplies no permission to extend it. A third-party consumer can use the adapter to obtain the declared conformance, without acquiring extension permission. The abstract endpoint must resolve to its intended type identity; H-220 does not impose an additional import requirement on that endpoint just to name the relation.

The consumer can select the first adapter alone.

```cod
using "adapter-a.cod" SomeADT;
```

A consumer selecting `SomeADT` through the adapter sees its published conformance. Selecting only the original representation module leaves that contribution outside the consumer’s view. Aliases keep the same data identity. [Public type views](../spec/Modules.md#visibility-and-family-identity)

The same head-only form lets two libraries describe independent uses of a builtin. The collection library declares `data String <: Hashable;` and the rendering library declares `data String <: DiagnosticRenderable;`. Each publishes its own String view. An audit writer can select both views and keep the original immutable text in its actual owner. A caller selecting only the hash helper needs no rendering methods. [Named library capabilities](../spec/Storage.md#named-library-capabilities) · [Hashable keys](../spec/libraries/Collections.md#hashable-keys) · [Rendering](../spec/libraries/String.md#building-and-rendering)

A declaration supplies admissibility, not a method body, storage permission or promise of complete behavior. Generic parent implementations become candidates through declared relationships, not through circular proof that those candidates themselves demonstrate conformance. The previous circular structural-inference issue therefore no longer requires a solver; method lookup, inherited applicability and demanded body checking still require precise rules. Duplicate declarations of the same identity pair should be idempotent evidence rather than repeated methods; that diagnostic/merging policy remains proposed.

Methods for an abstraction may be declared in several modules. There is no Interface body and no requirement for the defining module to enumerate or implement a closed method inventory. A module may provide one operation and another module a different operation; absence of an unused implementation does not invalidate the type or its claim. A demanded call must find a visible, applicable implementation during WPO compilation. “At the call” means compile-time checking of the demanded program path, not a runtime missing-method trap. Ambiguous calls, invalid signatures, forbidden effects and lifetime errors retain their existing checks.

Inheritance and visibility are independent: inheriting a method does not make an unselected module globally visible. Conformance declarations may reach consumers through using or import of the adapter; declaring new conformance on an external ADT requires import permission. Source-preserving using/import retains the body's lexical identities and captures; mixin supplies a new receiving definition. The current prototype combines source methods with caller-selected ordinary implementations and preserves established conformance of concrete arguments. H-230 distinguishes the callable interpretations selected by extensions. H-232 makes using preserve a source helper's implementation context and import adapt it to the receiving module, as specified below. Inherited applicability does not require cloning a body, recapturing effects, or allocating an object-layout prefix. Inclusion of inherited/generic methods in a type's source-visible selection also remains part of the association contract.

Neither nominal abstract inheritance nor an explicit data conformance declaration implies a shared concrete field layout. Code constrained by NodeStore uses the applicable visible methods; field access still requires a concrete representation or a separately valid operation. A region must be created with a concrete supported root representation, rather than attempting to allocate an unspecified abstract root. Root matching retains the actual concrete RT and owner instance.

Generic argument matching and generic subtyping must remain distinct. The intended root method can constrain a parameter R by `R <: NodeStore` and receive region :R; this does not automatically establish `region :ArenaRoot <: region :NodeStore` as a mutable-value conversion. The generic bound/header syntax is still proposed. Similar constraints apply to array element types, const access and owning qualifiers; <: cannot erase ownership or permission differences.

Sum alternatives and abstract descendants serve different roles. A nominal data sum declares a fixed set of alternatives suitable for exhaustive matching. An abstract family may acquire nominal abstract descendants and explicitly conforming data types in other modules; neither current set is an implicit closed sum. The defining sum determines alternative identity. A selected module world may add initializer overloads for an existing data constructor to the parent type’s constructor overload family. Future GADT constructors may refine indices of the declared data family; subtype syntax alone does not define those refinements or permit unchecked casts.

Storage classification is independent of nominal declaration identity. H-563 excludes callable-view values from regions; H-567/H-568 confines whole-payload transfer to pure bits and rejects C++ object copying/moving semantics. D-22 reviews return-only structural result signatures and named mapping to independent lexical variables. This candidate introduces no first-class aggregate or stored field and leaves ordinary ADT field permissions unchanged; callable-bearing named ADTs remain a separate unapproved extension. H-383/H-384 admits recursively finite bits ADTs to lexical or regional storage; stored references, ownership carriers, managed environments and implicit cleanup exclude that category. H-478/D-28-ADT extends placement to same-owner pointer-bearing lexical graphs while retaining the same nominal ADT. Full native layouts/initialization coverage remain outstanding; regional instances still use relative edges and C++ regional types remain region-only. The `data` keyword alone does not establish bits eligibility, immutability or GC. [D-22](ConstructionAndAcquisition.md#confirmed-requirements) records the confirmed boundary and its incomplete implementation. Ordinary references borrow, const non-bits references restrict holder writes without freezing aliases, and owned remains an intrinsic resource responsibility. User data containing owned-region fields, including through variants/generic instantiation, remains forbidden by H-196. Builtin resource optional/results are a separate intrinsic facility.

Static abstract bounds on a selected named root do not require a runtime object wrapper or a whole-region-to-object conversion. Persisting heterogeneous abstract-typed fields or dispatching on a runtime sum nevertheless needs a sound representation/discrimination contract; WPO does not make runtime alternatives constant. No object header, fat pointer or general inheritance runtime is selected solely to support the first root-policy method.

**Primary-language comparison:** Julia explicitly declares nominal subtyping, makes abstract types non-instantiable and concrete types non-subclassable, and does not generally make parametric types covariant. These are useful reference points; CoD has its own data sums, storage and ownership semantics. [Julia types](https://docs.julialang.org/en/v1/manual/types/)

A library fold accumulator retains its explicit type guarantees and facts for its concrete value and possible stored-reference targets, including cycles. Unrelated facts visible only in a factory module do not become loop invariants. This is evidence preservation, not structural interface inference; unknown layouts cannot justify erasing required guarantees.

Lean acceptance must show one data identity with head-only conformance declarations in different modules, rejection of structural lookalikes without a declaration, adapter-import permission versus using-only declaration rejection, and consumer acceptance through using the adapter, invalid direct abstract construction, a unique winner under overload resolution and an ambiguous crossed-specialization rejection. Product/sum construction and exhaustiveness need separate acceptance cases; no full GADT or general multiple-inheritance implementation is implied by this declaration split.

#### How receiver dispatch works

CoD uses the receiver and the written operation to identify and prioritize eligible families. An OO method receives `x` as its implicit `self`. The spelling of the operation determines where family lookup begins. Resolve the written operation in the module interpretation of the call. Within an eligible family, the receiver and the other arguments participate in ordinary applicability and specificity. A free call such as `quote(x)` starts with the lexical binding of `quote`. A local binding can therefore change the free call even when the type and object passed as `x` are unchanged.

Consider two methods in a shipping desk’s `quote` family.

```cod
const func ShippingDesk.quote(parcel:Letter) -> UInt64 { return 2:UInt64 }
const func ShippingDesk.quote(parcel:Crate) -> UInt64 { return 15:UInt64 }
```

Hold `desk` fixed. At `desk.quote(parcel)`, a `Letter` supplied through a common abstract parcel view costs 2 and a `Crate` costs 15. The actual type of the non-receiver argument distinguishes the overloads.

* **Overload resolution** requires the unique most-specific applicable method in either case.
* **Method selection** is possible at compile time when the desk and the concrete parcel type are known. A proven Crate permits a direct call to the method returning 15.
* **Method dispatch** uses the prepared parcel at runtime when its actual type is still needed. If the receiver type is also unknown, OO dispatch finds the implementation family. Multiple dispatch can use evidence from both operands.

For `desk.quote(load())`, evaluate `load()` once. Even if its result is known to be a Crate on success, replacing the call with 15 could lose an effect or a failure. A failing load keeps its earlier effects and enters neither method. This is a [CoD² proof obligation](CoDIR.md#checking-that-the-meaning-survives) for both execution paths.

A **receiver override** specializes an inherited method on a child receiver. An ordinary dotted call through a parent view can reach it by either path.

[Member lookup](../spec/Calls.md#member-selection-and-receiver-access) · [Overload resolution](../spec/Calls.md#overload-resolution) · [Terminology decision #204](https://github.com/e-wrks/cod-lang/issues/204)

A field read and a method call on the same object illustrate the distinction. Given a `Child` with its own stored `id` and `score` method, a `Parent` reference reads the parent’s `id` but can invoke the child’s `score()`. An ancestor implementation reached by `super` can itself call an ordinary member on `self`, which again uses the actual child. Both references retain the same object throughout. A more specific body must preserve readonly access. [Field shadowing](#product-storage-inheritance) · [Super-calls](#super-calls-in-oo-bodies)

For indexing, keep **family priority** separate from **specificity within a family**. A fixed free two-index value transfer can specialize an operation for which the concrete receiver provides a variadic implementation. An explicit pack expansion admits only variadic methods. Two equally good, unrelated abstract defaults give an ambiguity even when a free method could handle the call. A runtime failure from the selected method propagates at that call. For each family the call can select, the pre-2.0 checker adds its outstanding effects to the caller’s requirements after accounting for local installations. It diagnoses missing supply when checking the compiled entry. A lower family that cannot win adds no obligation. Ahead-of-time compilation covers the possible selections in the chosen module interpretation and can emit a direct call when the actual type is known. [Indexing examples and evaluation order](CollectionsAndBuiltinContainers.md#receiver-families-for-indexing) · [Family-wide effects](SymbolicDynamicScope.md#family-wide-effect-requirements-before-20) · [AOT coverage](AheadOfTimeExecutionPreparation.md#actual-type-dispatch-and-wpo-coverage)

#### One implementation for two abstract families

Two independent clients need the size of a tray. Each names its own abstraction.

```cod
type Counted;
type Measured;
const proc Counted.size() -> UInt64;
const proc Measured.size() -> UInt64;

data Tray <: Counted { used:UInt64 }
data Tray <: Measured;
const func Tray.size() -> UInt64 { return self.used }

func count(x:const T in O) -> UInt64 ∀[T <: Counted, const owner O] {
    return x.size()
}
func measure(x:const T in O) -> UInt64 ∀[T <: Measured, const owner O] {
    return x.size()
}
```

Given a tray t with 41 items, `count(t)`, `measure(t)` and `t.size()` all return 41. There are three [family identities](../spec/Modules.md#visibility-and-family-identity). The two requirements permit a function implementation. The same `Tray.size` serves both. Moving Measured to the defining head and Counted to the separate declaration leaves the calls unchanged. Removing the Measured relation makes `measure(t)` invalid even though `t.size()` still works.

The [shipping desk](#how-receiver-dispatch-works) illustrates the second choice. Suppose Quoter and Estimator both require `quote(parcel:Parcel) -> UInt64` and ShippingDesk conforms to both. Through either view of the same desk, a Crate reaches `ShippingDesk.quote(Crate)` and costs 15. A Letter reaches the other overload and costs 2. A compiler that knows the desk type can still have to distinguish the parcels at runtime.

Now give two unrelated abstract parents their own implementations.

```cod
type A;
type B;
const func A.score() -> UInt64 { return 10:UInt64 }
const func B.score() -> UInt64 { return 20:UInt64 }
data Desk <: A, B { code:UInt64 }
```

| Change to this example | Ordinary `d.score()` for a Desk with code 41, including through either parent |
| --- | --- |
| Keep both defaults, in either parent order | Ambiguous on demand |
| Replace B's body with a bodyless requirement | A supplies 10 |
| Make B extend A and give Desk just B as its direct parent | B supplies 20 |
| Keep both defaults and add `const func Desk.score() -> UInt64 { return self.code }` | Desk supplies 41 |

An abstract annotation checks what the client may ask of the object. Using it to pick a default would let a change of annotation alter the answer. The [instance rule](../spec/Calls.md#named-instance-calls) leaves that decision to specificity or an explicit concrete implementation. [Type-qualified calls](../spec/Calls.md#type-qualified-methods) have their own starting type and order.

#### When a dotted call uses a free callable

Suppose `Grid`’s defining module publishes a free `quote(Grid)` returning 9. A client selects `Grid`. If the receiver has no applicable OO member or abstract default, `g.quote()` returns **9**. For the bare call `quote(g)`, the client must also have a binding for `quote`. Selecting only a free `quote(Int64)` leaves that bare call ill-typed and the dotted call still returns **9**. If the client instead selects an applicable free `quote(Grid)` returning 5, both calls return **5**. If the receiver now supplies an applicable member returning 2, the dotted call returns **2** and the free call still returns **5**. [Named dotted calls](../spec/Calls.md#named-dotted-calls)

For a concrete example, let the only OO implementation be `const func Grid.quote(args:Int64...) -> Int64 { 1 }` and let the visible free `quote(g, i:Int64)` return 3. Then `g.quote(7)` returns 1 and `quote(g, 7)` returns 3. With the equivalent indexed read methods, `g[7]` returns 3. An explicit expansion restricts eligibility to variadic methods in the lookup belonging to its written call form.

The production compiler (`e-wrks/cod`) emits a **warning by default** at a dotted call site that can select a free implementation. A compile-time option lowers this finding to **info**. Identify the written member and the resolved free callable by its canonical name. At a generic site, say which receiver can reach the free callable. Rewriting that site as `quote(x)` would also change the receivers that currently use members. Suggest an explicit free call only where it preserves the intended behavior. When all admitted targets use members, there is no fallback to report. Both severities preserve the selected method and its execution. The diagnostic applies to named dotted calls. An intentional free call and an indexed write reaching its free operator have their own call forms. Seed and booter delivery carry no requirement to issue this production diagnostic.

The [indexed read examples](CollectionsAndBuiltinContainers.md#fixed-arity-oo-indexed-reads) cover both an inherited pack and a pack declared directly on the child. An applicable fixed one-index abstract default wins in both cases.

#### Constructor and call-operator method families

A nominal data type owns its constructor overload family. Each data constructor (dctor) is a method of that family. The type can also provide a call-operator family. The source operation selects the family before overload resolution, even when the explicit argument lists coincide.

| Expression | Method family | Instance at entry | Result |
| --- | --- | --- | --- |
| `make Accepted(7u64) in batch` | Constructor family of `Receipt`, selecting its `Accepted` dctor | The destination supplies its owner and the selected fields as initialization places. | A reference to the initialized instance on success. |
| `r(7u64)` for `r:Receipt in batch` | Call operators for the data receiver | The receiver supplies a reference to an initialized instance with its actual owner and access. | The selected method’s ordinary result. |

Adding a call operator leaves the initializer count of every constructor unchanged. A constructor overload alone cannot make a data value callable. See [named sum constructors](#named-sum-constructors) for the field contract and [functor receivers](#functor-receivers-and-callback-arguments) for receiver access and here arguments.

#### Constructor labels that match field names

The [UUID constructor](../spec/libraries/UUID.md#public-module) lets callers name both words. In `make UUID(7 -> low, 3 -> high)`, [argument binding](../spec/Calls.md#argument-binding-and-defaults) puts 3 in the first slot and 7 in the second. The resulting fields are `high == 3` and `low == 7`.

The library can use a [method group](SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch) with one arm. The constructor determines the result. The header gives the slots their public names. The arm binds both inputs at their declared types.

```cod
data UUID { high:UInt64, low:UInt64 }

func UUID(high:UInt64, low:UInt64) of {
    (hi:UInt64, lo:UInt64) => {
        high <- hi
        low <- lo
    }
}
```

Inside the arm, `high` and `low` are the [field initialization places](#named-sum-constructors). Only `hi` and `lo` name the inputs there. Naming the first arm parameter `high` would introduce a duplicate binding. Writing `self.high` cannot resolve it because the ctor has no initialized receiver. Callers cannot use `hi` or `lo` as labels.

#### Product storage inheritance

`data Child extends Parent { ... }` declares a nominal product with one direct product storage parent. The definition fixes that parent, including across module selections and aliases. The chain must be acyclic. A child has the inherited fields and its declared fields in one object. It is usable through a reference to any storage ancestor and retains the ancestor’s established nominal conformance. An adapter may establish an ordinary abstract conformance under the existing import rules. It cannot add or replace a storage parent. A sum still owns its fixed alternatives.

A borrow through the parent selects the original target with the same actual owner, access and lifetime. Two references selecting the same field declaration observe each other’s writes to that field. Upcasting a target gives no permission to rebind a caller’s child-typed slot to a plain parent, or to use a writable array of children as an array of parents. Storage classification examines all inherited and declared fields. A new independent value follows ordinary construction and bits-transfer rules. The reference relationship supplies no implicit slicing operation or fixed native field offsets. [Reference slots](RegionalOwnership.md#reference-assignment-and-the-ownershipbits-transfer-operator) · [Construction and storage](ConstructionAndAcquisition.md#confirmed-requirements)

**A child may shadow an inherited stored field.** Each declaration denotes its own storage, with its own type and initialization obligation. A stored-field selection starts at the product type through which the receiver is viewed and selects the nearest declaration on its storage-parent chain. Inside a method declared on the parent, `self` selects stored fields through the parent view even when the concrete object is a child.

```cod
data Parent { id:u64 }
data Child extends Parent { id:u64 }

func Parent(raw:u64) { id <- raw }
func Child(parent_id:u64, child_id:u64) {
    id <- child_id
    super(parent_id)
}
```

For `ref c = make Child(7u64, 9u64)`, `c.id` reads 9. Bind `ref p:Parent = c` and `p.id` reads 7 from the same object. Writing `p.id <- 11u64` changes only the parent field. An ordinary call such as `p.score()`, when defined, still uses the actual concrete type. The child constructor’s bare `id` means its own field both before and after `super(parent_id)`. Only the parent constructor initializes the embedded parent. [Parent readiness](ConstructionAndAcquisition.md#initializing-the-storage-parent-of-a-product)

Two stored declarations named `id` in the same product still conflict. Shadowing applies between ordinary stored fields on distinct levels. The existing [member-name collision rule](#receivers-in-field-accessors-and-member-methods) rejects a stored field against a computed accessor or named method of the same spelling, including across levels. Reserved intrinsic members such as the exception catch binding’s [`tip`](ExceptionControl.md#the-catch-bindings-readonly-tip-field) retain their contracts. A method specialized on the child may belong to the same family as the parent method. Ordinary visibility, extension permission and unique-best selection apply.

The child constructor starts with an uninitialized embedded parent. Before reading or writing inherited fields it must explicitly complete `super(...)` on the direct parent. Successful construction requires that parent and the child’s own fields to be ready. The [parent initialization contract](ConstructionAndAcquisition.md#initializing-the-storage-parent-of-a-product) covers branches, failure and the distinction from a member call.

#### Production diagnostic for a shadowed stored field

When a child declares a stored field whose spelling already denotes an inherited stored field, the production compiler in `e-wrks/cod` reports a **warning by default**. Report at the child’s field name and point to the nearest ancestor declaration it hides. In the example above the primary location is `Child.id` and the related location is `Parent.id`. Report the shadow once at its declaration even if neither field is read. A grandchild that only inherits `Child.id` adds no warning.

The user may explicitly select **info** to retain the finding as an informational message, or **error** to make the compilation fail. At warning or info severity the otherwise valid example compiles and its two fields keep their independent values. All three settings apply only to legal stored-field shadowing. A duplicate field within one product or a collision with a named method or computed accessor still fails its own required check. Configuration spelling is left to the production compiler.

#### Cooperative type-qualified tariffs

A checkout can display the minimum shipping charge before it has a parcel. Suppose handling adds 30 cents and the peak tariff doubles the charge below it. Both policies are useful on their own. A holiday tariff must tell the customer whether the handling fee is doubled. Its declaration publishes that business choice.

The [tariff declarations and their callers](../docs/IdiomaticCoD.md#publish-a-minimum-charge-before-an-order-exists) appear together in the programming guide.

| Call | Implementations entered | Cents |
| --- | --- | ---: |
| `BaseRate::minimum()` | BaseRate | 100 |
| `Handling::minimum()` | Handling, BaseRate | 130 |
| `HolidayParcel::minimum()` | Handling, Peak, BaseRate | 230 |
| `PeakWithHandling::minimum()` | Peak, Handling, BaseRate | 260 |

Returning from the innermost call gives `100 * 2 + 30` for HolidayParcel and `(100 + 30) * 2` for PeakWithHandling. The same Handling body can therefore call Peak or BaseRate. It can explicitly call `BaseRate::minimum()` if it always wants the unadjusted charge. Nothing automatically invokes the remaining methods after a body returns.

A caller with T constrained by BaseRate can ask for `T::minimum()` with no parcel operand. A policy that only declares the signature still needs a body on the actual selected path. An instance charge depending on the parcel’s weight continues to use its receiver, for example `parcel.quote()`. The two interfaces can coexist. [Type-qualified method rules](../spec/Calls.md#type-qualified-methods) · [C3 linearization](https://docs.python.org/3/howto/mro.html)

#### Super-calls in OO bodies

`super.method(args)` starts receiver lookup at the direct storage parent of the type **declaring the body**. `super(Ancestor).method(args)` starts it at the named strict storage ancestor. If that ancestor inherits the method, its inherited implementation is eligible. Resolve the name and other arguments in the ordinary selected method world. A descendant overload cannot re-enter the candidate set for this receiver. The selected body receives the original `self`. Its own ordinary calls on `self` again use the actual concrete type.

```cod
data Base { code:u64 }
data Sub extends Base { detail:u64 }
data Leaf extends Sub { attempt:u64 }

const func Base.score() -> u64 { return self.code }
const func Sub.score() -> u64 { return super.score() + self.detail }
const func Leaf.score() -> u64 { return super(Base).score() + self.attempt }
```

For a leaf whose `code`, `detail` and `attempt` fields hold 10, 3 and 1 respectively, an ordinary call through a borrowed `Base` returns 11. Replacing only `super(Base)` with `super` in the leaf body gives 14. Inside `Sub.score`, `super` continues to start at `Base` even on a leaf. An assertion such as `(leaf:Base).score()` uses [the actual concrete type](#concrete-data-dispatch-through-abstract-parameters) and gives the same result as `leaf.score()`.

In an application module authorized to override the upstream `Sub.score()` of this example, the following method delegates with the current `self`.

```cod
const func Sub.score() -> u64 { return default score() }
```

On a `Sub` with `code` 10 and `detail` 3, this returns 13 through the upstream `Sub.score()`. Replacing the body with `return super.score()` returns 10 through `Base.score()` on that same object. The former selects the preceding module view of the family. The latter starts at the storage parent of the type declaring the body. [Imported method overrides](ModuleWorlds.md#imported-method-overrides)

A dotted super-call requires the implicit receiver of an OO member method, field accessor or functor call-operator body. An ordinary helper taking the same reference cannot perform that call. Neither an unrelated type nor a `<:` conformance supplies the required storage ancestry. The named form rejects the declaring type itself, a sibling or a descendant. There is no first-class `super` reference to store or pass. Check receiver access and ownership, other arguments in written order, checked failures, and normal cleanup just as for the selected ordinary signature. A readonly `self` cannot invoke a writable-only ancestor method. The restriction on receiver selection ends with the call.

<a id="nominal-type-families-and-member-types"></a>
<a id="generic-adts-and-member-types"></a>

#### Type families and member types

The declaration `data deque[T] { … }` introduces the **type family** `deque`. Like a method family, a type family has its own nominal identity and can be selected under a new name. Its individual members retain their own identities. A type application selects a **member type** by its ordered type arguments. With `UInt64` supplied, `deque[UInt64]` is a **concrete member type**. An object made by `make deque[UInt64]()` is an **instance** of that type.

In a discussion of kinds, `deque` is a *unary type constructor* of kind `Type → Type`. In a signature, `deque[T]` applies that constructor to an in-scope parameter. In the declaration head, `T` introduces the parameter. Overload resolution applies when an operation is called. Forming `deque[UInt64]` needs only the family and the type argument.

**Identity rule.** Two applications denote the same member type exactly when their type family identities and corresponding canonical arguments agree, including the chosen mode of any declared element-mode parameter. A transparent synonym for `UInt64` selects the same member. `deque[Int64]` selects a different member. Argument order matters for families with several parameters. Storage owner, field layout and code sharing do not enter this identity.

Suppose `first.cod` and `second.cod` each declare and export their own `deque[T]`, with identical definitions. A consumer can select each under its own name.

```cod
using "./first.cod" deque as WorkQueue
using "./second.cod" deque as OtherQueue
```

`WorkQueue[UInt64]` names the original member from `first.cod` under a new spelling. `OtherQueue[UInt64]` belongs to an independently declared type family, so a parameter requiring `WorkQueue[UInt64]` cannot accept it on layout alone. If `second.cod` instead re-exports `deque` from `first.cod`, both applications have the same identity. The same rule applies recursively when an argument is itself an applied type. [Module-world identity and aliases](ModuleWorlds.md#identity-records-aliases-and-publication) · Transparent type synonyms (planned julia.cod repository)

For a sum, `Maybe[UInt64]` is a member type of `Maybe`. `Just` and `Nothing` are alternatives of that sum. Use *type-level function* for a computation on types. The proposal for such computations builds on [static module parameters for mixin](TypeLevelProgramming.md#module-parameters-and-nominal-identity).

<a id="brackets-in-generic-type-heads"></a>

#### Brackets in type family heads

A generic product declares its type parameters in square brackets after its name. In a declared type, brackets after a nominal type name supply its ordered type arguments. This applies to fields, lexical bindings, parameters and results, including nested applications. A construction head can supply those arguments before its ordinary initializer and optional placement.

```cod
data Link[T] { item:T, ptr next:Link[T] }
data Pair[A, B] { first:A, second:B }

# r is a live writable owner.
ref link:Link[UInt64] in r = make Link[UInt64] in r { item <- 7; next = null }
```

Here the field and the call site select the same concrete `Link[UInt64]`. The declaration supplies the field modes. `Link[ptr UInt64]` cannot select a different mode for `item`. The same grammar admits `deque[UInt64]`, `map[K,V]` and the [public deque constructor](CollectionsAndBuiltinContainers.md) in `make deque[UInt64]()`. A type application resolves a generic declaration and supplies its required type arguments. A trailing parameter can declare a default type in the defining family, as in `vector[E, I = UInt32]`. Omitting that argument supplies its declared default before determining the member's canonical identity. `vector[E]` and `vector[E, UInt32]` denote one member. A required argument without a default must still be supplied. [Array and vector index domains](CollectionsAndBuiltinContainers.md#static-array-literals)

Brackets are delimiters. A value expression such as `q[i]` uses indexing. A family application such as `Link[UInt64]` can itself supply a [type literal](../spec/Source.md#type-literals). For a generic operation use a [call clause](../spec/Calls.md#declaration-and-call-clauses). [Value-only generic items](CollectionsAndBuiltinContainers.md) · [Operator tokens](SymbolicDynamicScope.md#symbolic-operator-tokens)

Consider a rule table that can also parse input directly. `rules[Identifier](input)` selects a rule by its type literal and invokes that result. `rules(input) where [Identifier]` invokes the table's generic call operator. Both calls can be meaningful on the same instance. Attaching the clause to the invocation also works for an expression that first constructs a receiver. A syntax restricted to free names would leave the generic operator inaccessible.

The [factory returning an action](../spec/Calls.md#explicit-arguments-of-an-action-invocation) needs the same grouping in a return as in an argument. In `return pick(useA, left, right) where [g] (two) where [n2, s2]`, splitting before the first `where` would return the action and leave its invocation unreachable. The [call clause rule](../spec/Source.md#a-call-clause-or-an-indexed-read) keeps both calls together. A caller intending a separate indexed use can end the first statement explicitly.

The [placement example](https://github.com/e-wrks/cod/blob/17c5dd7f101e99a4c0ee363569454f01166bf737/workloads/projects/types/Placements.cod#L13-L15) shows the cost of that choice. To keep the indexed value transfer, write `where(next); where[i] <- first`. Without the separator, the call named `where` takes i as a generic argument and its result supplies the destination. A CoD² specification proof should distinguish the two destinations and preserve them across changes of whitespace and comments.

The [dictionary length method](../spec/libraries/Collections.md) shows why the declaration needs an introducer. Compare these signatures independently.

```cod
export const func dict[K,V].len() -> UInt64 forall [K,V]
export const func dict[K,V].len() -> UInt64 ∀[K,V]
export const func dict[K,V].len() -> UInt64 [K,V]
```

The first two declare K and V on the method. In the third, the type grammar takes the brackets as part of `UInt64[K,V]`. Even a newline and a line comment leave the application intact. A genuine result such as `-> Entry[K,V] ∀[K,V]` needs both lists. Reinterpreting the last list after a failed lookup would make parsing depend on the type environment. Allowing omission in selected positions would also require an author to reconsider the spelling when adding a result type. Require the [introducer](../spec/Source.md#generic-clause-introducers) in every declaration clause.

The [production reader](https://github.com/e-wrks/cod/pull/124) exposed an overlap in `func f(x:T) -> val forall[T] { return x }`. Under the [v0.8.5 spelling rules](https://github.com/e-wrks/cod-lang/blob/v0.8.5/spec/Source.md#generic-clause-introducers), reading `val` as a type declares T in the following clause. Reading `val` as a mode instead applies a family named `forall` to an existing T. Giving either reading priority could silently change which T the author meant.

[Decision #181](https://github.com/e-wrks/cod-lang/issues/181) excludes five exact [type names](../spec/Source.md#type-names). Rename the type or spell the intended result, as in `-> val T forall[T]`. Reserving all five words globally would also lose the [fields named after modes](https://github.com/e-wrks/cod/blob/6bd485ad955eed7f3497d56764912e1ebdb6393d/examples/projects/types/FieldNames.cod) and the [routine named forall](../examples/syntax/weirdo.cod). Only the type declarations and type uses in those roles need to change. A CoD² specification proof should distinguish a forbidden type occurrence from a field, a callable or a value of the same spelling and preserve binder scope under changes of whitespace.

A method can declare `∀[T, owner R]` and a caller can choose `where [here -> R]` while T is inferred. Publishing positional arguments means preserving the order of binders across refactoring. Publishing labels means preserving the binder names. Reordering requirements alone keeps the slots unchanged.

In an expression annotation, the same nominal type grammar consumes one bracketed argument list after the type name. In `x:T[i]` the annotation target is the type application `T[i]`. The parser commits to this grouping before name resolution. If `T` is an ordinary concrete type, `i` names only a value, or the arity is wrong, report the type error at the written application. To index the annotated expression, write `(x:T)[i]`. In `x:Table[K][i]` the first bracket group completes the annotation and the second indexes the result.

A line break or a `#` comment between the name and the opening bracket preserves this grouping. Both lines below form one expression. An editor can identify `K` as a type argument from these tokens alone. [Postfix expression annotations](SymbolicDynamicScope.md#expression-type-conversion-and-assertion) · [Newlines between tokens](SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux)

```cod
x:Table # key type follows
    [K]
```

#### Generic named arrays

```cod
array SourceBytes[UInt64]:UInt8
array VectorCells[T][UInt64]:T

# In a body with writable owner r and length n.
ref cells:VectorCells[UInt8] in r = make VectorCells[UInt8](n, 0) in r
val first <- cells[0]
```

In a named array declaration with one bracket group, the group declares the index domain. With two successive groups, the first binds the family's ordered type parameters and the second declares its single index domain. Here `VectorCells[UInt8]` is a concrete member type with `UInt8` elements and `UInt64` indices. Its identity is determined by the defining family and its canonical type argument. The ordinary named-array construction takes a length and fill value. For positive `n`, the indexed read in the example yields zero. A multi-axis indexed read uses ordinary overload resolution in the library family. [Builtin array rank](CollectionsAndBuiltinContainers.md#builtin-containers-and-related-forms)

#### Element modes and placement in a family head

A family declares which element modes it admits. Consider the following *candidate* for repeated fields in a telemetry report. A bucket count is appended by value. For an exemplar the report builder can return a writable reference to the new entry so the caller can fill its measurement and trace information. The [collection design](CollectionsAndBuiltinContainers.md#candidate-for-type-family-specialization) compares this option with two dedicated collections. The names below illustrate CoD syntax.

```cod
array FieldSlots[(val | ref) E][UInt64]:E
data ReportField[(val | ref) E] {
    size:UInt64,
    ptr slots:FieldSlots[E],
}

data HistogramFields {
    ptr counts:ReportField[UInt64],
    ptr examples:ReportField[ref Exemplar],
}
data Bad { ptr examples:ReportField[ptr Exemplar], }   # Rejected at the application
```

`ReportField[UInt64]` abbreviates `ReportField[val UInt64]`. For a given underlying type the value and required-reference modes select distinct member types. Forwarding `E` into `FieldSlots[E]` preserves its mode. An ordinary parameter such as `T` in `Link[T]` still takes only a type. With this two-mode head, naming `ReportField[ptr Exemplar]` fails before constructor or method lookup. The outer `ptr examples` is a field binding with its own nullability. A rename or synonym preserves the admitted modes. The mode constraint concerns the immediate element; fields inside its type follow their own declarations.

A value slot receives its element under ordinary transfer rules. A required-reference slot binds an initialized target in the containing owner. Relocating the backing preserves that selected target, and retiring the backing alone never surrenders the pointee. Spare capacity contributes no logical elements. A positive-length ordinary array of required references still requires a valid fill.

An author whose collection needs a root can bind its placement owner alongside its type parameter, as in `data WorkList[T, owner O:CollectionStore] { const ref reuser:Reuse, size:UInt64, }`. The placement requirement applies to an instance, including an empty or inline instance. The family takes one written type argument and its member identity is independent of the actual owner. Placement initializes `reuser` with the selected manager. Subsequent backing acquisition through `self.reuser` uses that instance’s [root binding](RegionalOwnership.md#owner-root-binding-at-placement). Element-mode selection and a structural placement requirement can be used independently or in the same head.

<a id="specializing-the-operations-of-a-type-family"></a>

#### Type family specializations

A *type family specialization* describes the members selected by a narrower argument pattern. The defining module may use narrower `data` heads to give disjoint groups their own stored fields, constructors and methods. An abstract `type` family retains its interface role. Use *member type* for a particular type and *type application* for an expression such as `vector[E]` in a generic method. [Shared vocabulary](../docs/Glossary.md#types-and-families)

As a syntax illustration, a measurement table has a logical row for each sample time. One column must have a reading at every row. Another may start with all readings missing and accept late arrivals. A library can express both contracts in the same family. In this illustration `ReadingCells` stores contiguous entries and `ReadingPages` represents a page directory.

```cod
data ReadingColumn[(val | ref | ptr) E] { size:UInt64, }
data ReadingColumn[(val | ref) E] { ptr cells:ReadingCells[E], }
data ReadingColumn[ptr E] { ptr pages:ReadingPages[E], }
```

All three members can share `len()`. The nullable member's length constructor can establish three missing readings and populate the middle one on arrival, even if its measured value is zero. The observation is then missing, present zero, missing, with length three. A constructor for three required references would need live targets. Each constructor initializes its member's fields. Choosing paged storage would need separate evidence about the actual workload. A missing reading can also be encoded as a value. A caller depends on the published field and operation contracts.

Check narrower heads for overlap at declaration. For example, `(val | ref) E` and `(ref | ptr) E` both claim `ReadingColumn[ref Reading]` and reject together. The full head contributes common declarations to every member. The defining family determines the stored fields across imports and aliases. Any future property that selects fields must have a stable answer for the member across callers.

Once a type application determines its member, that member supplies the available constructors and methods. When make by ctor leaves a family argument undetermined, the visible constructors’ parameter contracts can establish the member from the written operands. The archive uses this for the callable-kind argument of its composition receiver. [Specializations and constructor inference](../spec/Storage.md#member-type-inference-in-make-by-ctor) If only the nullable group declares a length-only constructor, `make ReadingColumn[ref Reading](n)` fails at constructor lookup for a valid member. In the earlier two-mode field family, even naming `ReportField[ptr Exemplar]` fails at type formation. [Collection design workloads](CollectionsAndBuiltinContainers.md#workloads-for-the-collection-design)

#### Element-mode coverage in a shared method

A shared method can state that it accepts any admitted member of a family. In a method’s input pattern, a bare method parameter `E` occupying an element-mode position in `F[E]` binds the actual member’s **mode and underlying type**. Its domain comes from that position of the defining family in the selected revision. The `∀` clause introduces the name once.

```cod
const func ReportField[E].len() -> UInt64 ∀[E] {
    return self.size
}
```

The histogram exporter can call this method on both its counts and its exemplars. If the family later admits `ptr`, the same declaration covers the new members when compiled against that revision. It reads the shared size, so the presence of any particular exemplar is immaterial. The qualifier `const` applies to the field being inspected. Element mode describes what the field stores.

| Method input pattern | What the author asks to match |
| --- | --- |
| `ReportField[E]` with `∀[E]` | Every mode admitted in that position. Forwarding `E` into another mode-aware position preserves both components. |
| `ReportField[ref T]` with `∀[T]` | Required-reference elements only. Here `T` binds the underlying type. Use `ReportField[val T]` for an explicitly value-only method. |
| `ReportField[E]` with `∀[(val \| ref) E]` | An explicitly bounded group. Adding `ptr` to the family leaves this method’s coverage at `val` and `ref`. |

The shorthand is specific to matching a method binder in a mode-aware input position. A concrete type application such as `ReportField[UInt64]` still denotes `ReportField[val UInt64]`. An ordinary type-only family parameter continues to take a type. Two mode-aware input patterns that use the same `E` must agree on both components. For example, `ReportField[val Reading]` and `ReportField[ref Reading]` cannot jointly satisfy two `ReportField[E]` inputs. A method expressly relating those two cases can write `ReportField[val T]` and `ReportField[ref T]` to share only the underlying type.

The resolved signature determines coverage. In the measurement example, a method that uses `ReadingColumn.cells` can declare the narrower `val | ref` group that provides the field. If a broad method is checked for a `ptr` member that lacks `cells`, report the invalid field access. Silently dropping `ptr` from its signature would hide an error and could change overload resolution. Renames preserve the defining family, and any newly applicable overload follows the ordinary specificity and ambiguity rules.

Both spellings can use the same bound method pattern. With automatic coverage its mode set comes from the selected family parameter. A written restriction supplies the additional filter. For each actual input the concrete member already determines its mode. Record the family-head dependency so a change to the admitted modes refreshes the affected signature and its checks. This requires no mode search in method bodies, runtime test of a collection element, or source pass restart. The bootstrapping work common to both spellings includes carrying mode in the canonical application and method substitution wherever it distinguishes members. The current seed matches the family and its ordered arguments, and the booter’s admitted generic call profile obtains its substitution from a prepared concrete receiver. [Receiver matching](https://github.com/e-wrks/cod-seed/blob/main/design/Selection.md)

#### Stored element modes and shared type bounds

An element-mode parameter carries the mode and underlying type into an array element, a product field or a sum payload. The defining family chooses the admitted modes. In the following three declarations, a concrete argument `ref Reading` makes the array element, the `item` field and the `Just` payload each select a present `Reading` in the containing owner. An argument `ptr Reading` permits a null selection. A concrete `Reading` argument uses inline value storage.

```cod
array Samples[(val | ref | ptr) E][UInt64]:E
data TaggedSample[(val | ref | ptr) E] { tag:UInt64, item:E, }
data Maybe[(val | ref | ptr) E]
  = Nothing {}
  | Just { E }
```

`bits` constrains an underlying type wherever a parameter is bound. For example, `[bits T]` in a family declaration requires each actual type to support independent bits transfer. In a method, `∀[bits T]` imposes that requirement on the method’s own type parameter. A type application supplies the actual type and any declared storage mode. Writing `Maybe[bits T]` at a use site is invalid.

```cod
func first_snapshot(field:const ReportField[ref T] in O) -> val Maybe[val T]
    ∀[bits T, const owner O]
```

The fixed `ref T` input binds the underlying type of the selected item. The result stores an independent snapshot. A live inspection can instead return `ptr const T in O` from that same field, including when `T` contains a reference. The result loan keeps its actual owner and access. [Bits classification](ConstructionAndAcquisition.md#bits-classification-and-representation-obligations)

An abstract family can expose a logical item type through explicit nominal conformance. Here a telemetry pipeline relates two independently selected types through a shared sample type.

```cod
type Container[T]
type SampleSource[T] <: Container[T]
type SampleSink[T] <: Container[T]

proc forward_one(src:const C in S, dst:D in R, row:UInt64) -> void
    ∀[bits T, C <: SampleSource[T], D <: SampleSink[T],
           const owner S, owner R]
```

Matching the written inputs and visible conformances must establish one common canonical `T`. For `C <: Container[T], D <: Container[T]` the same rule applies. Two paths to the same type count once. If a source offers both `LatencyNs` and `ByteCount` and the sink accepts only `LatencyNs`, the shared type is `LatencyNs`. Different nominal brands stay distinct even with the same backing. Zero common types makes the signature inapplicable. Two remaining distinct common types leave its substitution ambiguous. Each call in the body still resolves on its own written operands. In particular, a sink expecting `LatencyNs` cannot select between two reads of `src` that differ only in result. These are ordinary bounds on type family members. A general type-level equality expression remains a separate design question.

#### Typed enums

A [typed enum](TypedEnums.md#declaration-and-value-identity) declares a closed nominal bits type with named members. Two member names can denote one value for source compatibility. Select members using the type selector and match them by name in a short or parenthesized case head. An enum member requires no allocation or constructor call.

#### Named sum constructors

Each alternative of a nominal sum has a directly visible data constructor name. The same identity selects the alternative in `make Accepted(...)` and tests it in `r isa Accepted`. The predicate checks the active alternative without calling an initializer. An initialized null ptr tests false. A successful ptr test refines the target and non-null facts while the binding and the active alternative remain stable. The parent sum supplies the nominal result type.

```cod
data Receipt
  = Accepted { id:u64, ptr prior:Receipt }
  | Skipped {};

func Accepted(raw:u64) -> ref Receipt in O ∀[owner O] {
    assert raw != 0u64;
    id <- raw;
    prior = null;
}

# batch is a live writable owner.
ref a:Receipt in batch = make Accepted(42u64) in batch;
ref s:Receipt in batch = make Skipped in batch {};
```

The destination owner comes from ordinary `make` placement. The header may omit the result annotation because the constructor declaration already determines the parent sum, reference mode and actual destination owner. An explicit annotation must agree. The body can name the supplied owner with `∀[owner O]`. The construction destination supplies this owner even for a fieldless alternative. Writing an ordinary callable result annotation still cannot invent an owner.

The selected alternative’s fields enter the ctor as individual initialization places. Here they behave as `init val var id:u64` and `init ptr var prior:Receipt in O`. Field writes, reads of initialized fields and delegation to an `init` helper follow the [place rules](ConstructionAndAcquisition.md#init-destinations-and-declared-place-aliasing). Explicit parameters determine overload matching and can include references to other initialized objects. A parameter with the same name as an implicit field at the same binding level is a duplicate declaration.

The object under construction has no initialized instance receiver anywhere in the ctor body or its deferred cleanup, including after the last field write. A destination address passed by the compiler grants only the source-level field permissions. The caller [reserves the fixed-layout target before preparing the constructor arguments](ConstructionAndAcquisition.md#make-by-ctor-and-make-by-init). The ctor follows ordinary lexical scope, effects and cleanup. Every normal exit must establish that all fields of the selected alternative are ready after cleanup. Only then does `make` deliver the reference. An escaping failure delivers no completed result. Bare and value-bearing returns targeting the ctor are forbidden, including from its deferred actions. A nested callable or standalone `{{ ... }}` owns its own returns.

Within the type’s merged constructor family, check for user-declared initializer overloads **for the named dctor, before testing applicability**. With the declaration above, `make Accepted in batch { id <- 0u64; prior = null; }` rejects and `make Accepted() in batch` reports a missing applicable overload. A `proc` initializer still counts when the call site only permits a `func`. Skipped has no initializer overload, so its empty block supplies a complete payload. An initializer-free alternative with required fields must initialize each on every normally completing path. For a sum, reserve a named alternative under the [sum construction rule](#sum-object-construction-and-reference-storage). A constructor-backed alternative needs its initializer before it can become an ordinary readable result.

#### Positional and labeled sum payloads

Each sum alternative declares its own payload form. Types listed in braces declare positional fields in public order. Labeled fields have their established names and modes. The two forms can occur in different alternatives of the same sum. A use must follow the selected alternative's form.

```cod
data Maybe[(val | ref | ptr) E]
  = Nothing {}
  | Just { E }
data Limits = Both { Int64, Int64 } | Bounds { low:Int64, high:Int64 }

ref n:Maybe[Int64] in r = make Nothing in r
ref j:Maybe[Int64] in r = make Just in r { 7 }
ref pair:Limits in r = make Both in r { 3, 9 }
ref bounds:Limits in r = make Bounds in r { high <- 9; low <- 3 }
```

The selected member determines the stored item mode. For `Maybe[Int64]`, initialize `Just` from a cell holding 7, then write 13 to the source cell. Receiving `Just { val x }` yields 7. For `Maybe[ref Node]`, `Just` retains its selected same-owner target. For `Maybe[ptr Node]`, `Just` can hold a null of that owner, and the active tag still matches `Just`. Borrowing the optional object or its payload follows ordinary owner and access rules. [Optional results and telemetry patch](CollectionsAndBuiltinContainers.md)

For direct positional construction supply one operand per field, in declaration order. Evaluate each reached operand once from left to right. A singleton needs no trailing comma. Labeled initialization retains its field writes, ordinary initializer blocks and readiness rules. The declaration determines how to interpret a single expression in braces. Positional and labeled braces both request [make by init](ConstructionAndAcquisition.md#make-by-ctor-and-make-by-init), which requires zero visible ctor overloads for the selected alternative in the current method world. Parentheses request make by ctor and invoke the selected method. A user-defined initializer may validate or transform its input before it publishes the alternative.

Case reception reads the stored fields after matching the tag. For example, the two `Limits` arms can both return the lower limit:

```cod
return case limits of {
    Both { val lo, _ } -> lo;
    Bounds { val lo <- low } -> lo
}
```

A positional receiving spec accounts for each position, with `_` skipping an unneeded field. A labeled spec can select any subset in any written order. The existing tag-only head, such as `Just -> found()`, needs no payload spec. A one-field positional arm can bind `Just { val x } -> x`. Reject a label on `Just`, a positional list on `Bounds`, and a mix of selectors and positions within one spec. Apply the same shape check to direct initialization. Preserve ordinary transfer, target selection, owner, access and readiness for each field. Matching reads the stored result even when a constructor method computed it.

For a fieldless alternative with no ctor overload in the selected family, `make Nothing in r` is shorthand for make by init with empty braces. It and `make Nothing in r {}` complete the same tagged object in `r`, with the same allocation and failure behavior. The ordinary lexical placement follows the same rule. A generic use still needs a determined nominal sum instance. A constructor-backed alternative requires its selected initializer to complete, even when it has no fields. [Typed reservation and completion](ConstructionAndAcquisition.md#typed-reservation-and-completed-construction)

#### Sum object construction and reference storage

For a nominal sum, the operand naming the object in `make` must select a data constructor. With the declaration below, `Node` is the type accepted by variables, parameters and reference fields. `Link` and `End` select layouts for construction. Reject `make Node in graph`, `make Node() in graph` and `make Node in graph { ... }` even when the receiving type or some field names are known. A product such as `data Pair { left:u64, right:u64 }` retains its existing `make Pair` spelling: the product name also identifies its sole constructor. Scalar allocation and intrinsic resource construction retain their own forms.

```cod
data Node = Link { key:u64, ref next:Node } | End {};

# No Link initializer overloads in this world. graph is a writable region.
ptr a:Node in graph = make Link in graph;
ptr b:Node in graph = make Link in graph;
a.key <- 1u64;
b.key <- 2u64;
a.next = b;
b.next = a;
ref first:Node in graph = a;  # The required component is ready here.
```

Bare `make Link in graph` reserves one target with a known alternative and a stable identity. Forming destinations for its Link fields uses that construction evidence. Binding another edge can use the identity before the payload is readable. An ordinary payload read still requires initialization. `make End in graph` and `make End in graph {}` both complete the fieldless alternative when End has zero initializer overloads. `make DCtor(args) in graph`, including a call with zero arguments, selects an initializer by the ordinary overload rules. If Link has an overload, scattered field writes cannot substitute for it. For a ref group with explicitly reserved targets, [`init a(args)`](ConstructionAndAcquisition.md#in-place-construction-in-a-ref-group) invokes that alternative’s initializer on the existing target. A constructor can bind a same-owner edge to a peer supplied as `not init ref`. Its fields become ordinarily readable when the required component is ready.

A declaration such as `ref r:Node in graph;` makes a local binding whose eventual non-null target must belong to graph. `ptr p:Node in graph = null;` gives a local binding an initialized absence with that same target owner. An uninitialized slot has no readable reference identity. Neither declaration allocates a Node. Named roots and fields can already store references, and `var edge -> graph.head;` can name an existing root slot.

The forms `make ref Node in graph` and `make ptr Node in graph` allocate anonymous reference and pointer slots, respectively. In this regional example the result denotes a writable place in graph, subject to the same regional rule as a stored edge: every non-null target must also belong to graph. Whether a lexical slot points into another owner is already expressible by the named lexical declaration above. The new expression supplies a place to a declared place alias or compatible init-place parameter. It creates no Node and supplies no implicit forward reference.

```cod
var edge -> make ptr Node in graph;  # New uninitialized regional pointer slot.
edge = null;                         # Now reading its identity is valid.
ptr saved:Node in graph = edge;      # Independent lexical binding, currently null.
edge = make End in graph {};
# saved is still null.

var required -> make ref Node in graph;
required = edge;  # edge is known non-null here; required = null would reject.
```

Before the first binding write, `edge is null` would read an uninitialized slot. Passing the slot to a compatible `init ptr var` helper instead is valid. After binding, `=` changes the selected target and `<-` writes through it where the payload type admits that operation. A declared place alias or init-place parameter can use this storage directly. Anonymous lexical slot placement with a separately specified target owner is outside this scope.

#### Publishing and selecting data constructors

Exporting a nominal sum type publishes its constructor overload family. Every named alternative, including one with zero initializer overloads, has a dctor identity in that family. Selecting a dctor by name brings all its visible initializer overloads. The same identity determines `r isa Accepted` and which entries of the constructor family are eligible for `make Accepted(...)`. A product’s name identifies its sole dctor.

The receiving module [merges contributions from each selected view of the same nominal type](ModuleWorlds.md#merging-type-owned-method-families). The `make` site uses the resulting family. Equal explicit parameter signatures on distinct dctors, such as `Accepted(u64)` and `Skipped(u64)`, coexist because the construction expression names the dctor. Two independent conflicting definitions of `Skipped(u64)` reject the module composition even without a `make Skipped` expression. An overload confined to a parallel world has no effect.

The constructor selector goes after the existing module source and type name:

```cod
using  "model.cod" Receipt {Accepted};          # Select Receipt and the complete Accepted constructor.
import "model.cod" Receipt {Accepted, Skipped}; # Explicitly import both named dctors with their overloads.
import "model.cod" Receipt {..};                # Explicitly import all Receipt constructors.
```

Names in the list must denote constructors of the selected type. A misspelling or a constructor of a different type rejects. `using` preserves the published implementation context. `import` permits adding overloads to the selected constructor in the receiving world. Such an extension preserves the underlying alternative identity, so values remain recognizable across worlds that select that identity. The selector names constructors. No module operation selects an individual initializer out of a constructor.

```cod
# model.cod: Receipt includes the fieldless Skipped and declares no Skipped initializer.
export Receipt;

# audited.cod
import "model.cod" Receipt {Skipped};
func Skipped(reason:u64) { assert reason != 0u64; }
export Receipt;

# A client using the Skipped constructor from model.cod:
ref first:Receipt in batch = make Skipped in batch {};

# A different client using the Skipped constructor from audited.cod:
ref next:Receipt in batch = make Skipped(7u64) in batch;
# make Skipped in batch {} rejects here, even though Skipped has no fields.

# ranges.cod contributes a different overload for that same dctor.
import "model.cod" Receipt {Skipped};
func Skipped(first:u64, last:u64) { assert first <= last; }
export Receipt;

# app.cod selects both views of Receipt.
using  "audited.cod" Receipt {Skipped};
import "ranges.cod" Receipt {Skipped};
ref one:Receipt in batch = make Skipped(7u64) in batch;
ref span:Receipt in batch = make Skipped(7u64, 9u64) in batch;
```

A constructor list makes the listed names explicit. For `using "model.cod" Receipt {Accepted};`, ordinary public-source fallback can still find Skipped at lower priority. That implicit selection grants no extension permission. Selecting a subset leaves the full set of alternatives intact for type checking and coverage diagnostics.

Haskell 2010 spells the analogous import `import Model (Receipt(Accepted))` or `import Model (Receipt(..))`. Within explicit lists, bare `Receipt` selects the type alone. Haskell’s wildcard also covers exported record field names. CoD uses its ordinary `export Receipt;` to publish all constructors and their overloads. [Haskell 2010 Report, §§5.2–5.3](https://www.haskell.org/onlinereport/haskell2010/haskellch5.html)

#### Case expressions and branch-local variables

Grouped method arms use `=>` to introduce callable bodies. A `case` uses `->` to enter a selected branch within the executing body. Constant heads share typed literal and nominal enum matching with [method groups](SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch). Overload resolution uses specificity. A `case` tries its arms in source order.

The full source form is `case subject of { (pattern) | guard -> { body }; ... }`. A guard is optional. In the full form, parentheses delimit the pattern and preserve the subject’s established result mode. Parentheses written around the subject itself follow ordinary expression rules. Every executable direct item in the case body must be an arm. An arm header and its `->` must be a direct item of the body of the case that owns it. An ordinary group, `if`, full scope or callback nested in that body cannot declare another arm of that case. A nested `case ... of` owns a new arm sequence. Arrows in other grammar productions, such as `value -> parameter` in a call, retain their ordinary interpretation. After `->`, single braces group statements in the enclosing callable and double braces invoke a full scope. An empty header `()` and a wildcard `(_)` accept any subject without binding it, including a null pointer. A written bare `|` before `->` supplies no predicate. Thus `() | -> {{ ... }}` is a catch-all with a local return. With `() | ready() -> {{ ... }}`, call ready once when reached and enter the body only if it returns true. A trailing here argument uses `=>` and has its own handoff contract. Haskell’s case expressions supply the precedent for constructor patterns, source order and guards over pattern-bound names. [Haskell 2010 `3.13](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html#x8-460003.13)

<a id="which-case-owns-the-first-arm-list"></a>
**Which `case` owns the first arm list?** The [production syntax client](https://github.com/e-wrks/cod/blob/2e5428a7214fc7388edecca1251cbab30f6b4a9b/workloads/syntax/__main__.cod#L434-L443) puts a call named `case` on one side of `and` and a nested match on the other. Give the call a Boolean identity function and the choice changes the result.

```cod
func case(b:bool) -> bool { return b }

func choose(p:bool, q:bool) -> bool {
    return case case(p) and case(q) of {
        true -> false
        _ -> true
    } of {
        true -> true
        _ -> false
    }
}
```

The [first viable keyword](../spec/Source.md#choosing-the-subject) makes the inner match test `(p) and case(q)`. When `p` is false, [short circuiting](../spec/Source.md#standard-operator-vocabulary) skips the call. The inner match produces true and the outer one returns true.

Write `case (case(p)) and case(q) of` on the return line to call `case(p)` first. Its false result skips the entire match on `(q)`, so the outer match returns false. A CoD² proof should distinguish the evaluated calls and the returned Boolean even when the identifier `case` is in scope in both versions.

The [decision](https://github.com/e-wrks/cod-lang/issues/32#issuecomment-8208776400) keeps the same arm list with the inner match when a grouped operand becomes a signed expression or an array literal. With only one list, the enclosing match needs it. A name lookup that changed this grouping could change which branch runs after a rename.

**Axis-relative slice patterns.** A [mirrored slice head](RangedForAndGenerators.md#matching-a-slice-in-a-case-arm) such as `(.. /+ val d)` selects the matching builtin slice shape and binds a supplied field. Its parentheses delimit the pattern. The optional guard and arm use the usual branch scope and control.

<a id="short-case-heads-and-arm-separators"></a>
**Short case heads and arm separators.** Certain direct case heads may omit their outer parentheses and still take a guard. See [Case heads and arm control](../spec/Source.md#case-heads-and-control).

Recognize a complete pattern followed at case-item depth by the arm arrow or a standalone guard bar. A direct `Name -> expr` takes the established pattern interpretation even when a local has that name. A misspelled constructor or member is a pattern error. The parser recognizes a declaration such as `ref x = p` or a place alias such as `var slot -> place` in its ordinary grammar. If it occupies a direct case-item position, checking reports the misplaced declaration. The arrow in a place alias belongs to the declaration. In `ref node:Node in O | ready(node -> candidate) -> inspect(node)`, the inner arrow labels an argument and the final arrow introduces the body. Nested cases own their arms, and `||` and `|>` retain their operator meanings. Compound mirrored slice patterns such as `(.. /+ val step)` keep their delimiters. Matching an integer literal invokes no expression evaluation, user equality or conversion.

After a short head a single result expression has the result and effects of the sole expression in a single-brace arm. Braced and double-brace bodies retain their respective control destinations. Multiple operations and explicit control transfers use the existing braced forms. The special unguarded `_ -> throw;` fallback retains its unbraced spelling and its fresh-error behavior. Full forms such as `(null) -> { … }` remain valid.

In `0 -> lo .. val n | ready(n) -> n ..`, the guard and the second result use the received `n`. Reading `val` as the stop would turn `n` into a bare pattern and lose that binding. [Keeping the receiver](../spec/Source.md#case-heads-and-control) preserves the scope when the author omits an explicit type from `val n:UInt8`. Write `0 -> lo .. val; n -> y` to select the other boundary. A CoD² proof should check that the receiver and its scope survive, including when names `val` and `n` are already visible, and that a [written step](../spec/Iteration.md#choosing-the-step-marker) takes its required operand. In `0 -> lo .. /+ val n -> y`, the name `val` supplies the step and `n` starts the next arm.

An author may place a semicolon immediately before any direct arm, including the first arm after `of {`. Between items, a single semicolon can both terminate the preceding item and introduce the next arm. A preceding item with its own written terminator may also be followed by a prefixed arm. The separator contributes no case item, result or control transfer. The [production formatter](../docs/IdiomaticsGuideline.md#formatting-case-arm-separators) takes the separator style for this case from its first direct arm. The [usual semicolon guidance](SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux) still applies. A space, newline or comment between tokens has the same effect here.

```cod
func adjustment(code:Int32) -> Int32 {
    return case code of {
        ; 0  -> 10
        ; -1 -> 20
        ; _  -> code
    }
}
```

Putting the semicolon before `-1` makes the preceding expression boundary explicit. Writing `0 -> 10; -1 -> 20; _ -> code` gives the same arms and results. A parenthesized head accepts the same prefix. A malformed head still requires a located diagnostic and recovery through later independent arms.

<a id="before-the-first-case-arm"></a>
<a id="case-body-items"></a>
**Direct case items.** Expressions and statements belong inside arms. Before the first arm, between arms, after the final arm, or as the sole item, a direct non-arm expression or statement is misplaced. This also applies after an exhaustive match. Comments and arm separators are ordinary non-executable source material.

The parser recognizes the expression or statement in its own grammar and records it as a misplaced case item with its original span and first terminating semicolon when present. It continues with the following arm or the closing brace and retains independent errors. Checking rejects each misplaced item at its source, regardless of reachability. A well-formed misplaced call has a placement error at checking. A malformed operand can additionally require ordinary syntax recovery. A failed compilation preserves previous outputs. The formatter reproduces the misplaced span verbatim and formats the surrounding arms.

To run an unconditional action inside the case before testing a specific pattern, write an unguarded wildcard arm with an explicit `fallthrough`.

```cod
case flag of {
    _ -> { audit(); fallthrough }
    true -> handle_true()
    false -> handle_false()
}
```

After the subject is evaluated, the wildcard matches every value. If `audit()` returns normally, `fallthrough` resumes scanning at `true`. An exception from `audit()` takes its ordinary exit. Both the unconditional action and the decision to keep matching are visible where they execute.

In `case flag of { audit(); true -> 1; false -> 0 }`, the sole semicolon after `audit()` belongs to the misplaced expression. The first arm has no prefix. In `case flag of { audit(); ; true -> 1; false -> 0 }`, the second semicolon prefixes the first arm. Spaces, newlines and comments between those two tokens preserve that distinction. Both inputs report the same misplaced expression. Without a preceding expression, the single semicolon in `case flag of { ; true -> 1; false -> 0 }` prefixes the first arm.

Using the Receipt declaration above, suppose `latest` is writable storage independent of the receipt fields. In this example `audit(n)` records n and returns bool.

```cod
proc classify(ptr r:Receipt in O, latest:UInt64 in O) -> UInt64 ∀[owner O] {
    return case r of {
        null -> 0:UInt64;
        Accepted { val n <- id, latest <- id } | audit(n) -> n;
        Accepted -> latest;
        _ -> 0:UInt64
    };
}
```

**Entry order.** Evaluate the subject once. An independent bits value retains its bits. A borrowed subject retains its selected target, actual owner and locator. Rebinding the source variable cannot redirect this selection. Try headers in source order. A constructor test uses the identity and active alternative established by `isa`. Overload resolution, initializer arguments and their effects play no part. Only after the test succeeds may the spec receive fields of that alternative. Check the spec as a group using the [declared positional or labeled shape](#positional-and-labeled-sum-payloads) and ordinary initialization, owner/access and overlap rules, then evaluate the optional Boolean guard once. A pattern miss or a false guard skips that body and resumes at the next arm. An unguarded match or true guard enters the body once. Normal body completion finishes the entire case immediately. An executed `fallthrough;` leaves the arm and resumes at the next arm, if any. Each later header runs its own test, reception and guard if reached.

**Branch-local variables and effects.** A declaration in the spec introduces a branch-local variable. Its name is visible to this guard and body, and remains unavailable to sibling arms and code after the case. Simultaneous receiving items resolve their inputs and existing destinations in the preceding environment. Reusing the same local spelling in a sibling introduces a fresh binding. As with loop controls, a header can introduce its pattern bindings with either body spelling. A single-brace arm body forbids direct variable declarations, including through nested ordinary groups. A double-brace body may declare new variables local to that invocation. Its new declarations become visible in ordinary source order inside the body; the guard cannot see them. The arm has direct access to its enclosing lexical context, with the enclosing callable’s ordinary effect permissions and control destinations. Single braces supply no independent callable, cleanup scope, or implicit storage owner. Ordinary exits end the branch bindings. Escaping references, including deferred uses, need their own lifetime proof.

A constructor mismatch in the example skips both reception and `audit`. If Accepted carries id 7 and `audit(7u64)` logs a rejection and returns false, reception has already written 7 to `latest`. The log and the write persist. The next Accepted arm can read the current outer slot. A guard or receiving operation that raises propagates the failure with its ordinary checked obligations. The compiler must preserve the observable order and frequency of attempted operations. A programmer who wants a write conditional on the guard puts the write in the body.

**Fields and live references.** `(Accepted)` tests only the tag. `(Accepted { val n <- id, ptr previous = prior })` also fetches the id bits and binds the independent nullable reference slot to the selected prior target in its actual owner. A null prior is a valid received value. Omitted fields need no payload read. A readiness proof for the tag alone cannot authorize reading unfinished fields. A branch-local ref to an inline field needs the containing target and the field’s active alternative to remain valid at each use. A saved independent reference to another object retains that object’s own lifetime requirements. A guard may rebind an outer slot or call a procedure; use normal flow invalidation if it changes a necessary fact. The match supplies no snapshot of a graph. Further discrimination of a field can already be written as a nested case. The baseline uses an inner case for nested matching. It specifies no recursively nested field-pattern shorthand.

**Types, assertions and coverage.** Typed heads such as `(ref n:Node in O)` test a present target’s membership under the existing nominal/conformance rules, then bind it with the proven owner and access. A null or nonmember can proceed to the next arm. A receiver annotation inside a constructor’s field spec has its ordinary declaration/receiving meaning. Readiness, owner, readonly or lifetime violations are static errors. For a value subject, `(val n:UInt8)` can match an actual `UInt8`. If the established subject type is `UInt64`, reject that concrete type pattern at its head. A failed value guard or a different active alternative of the subject’s nominal sum follows the ordinary ordered scan. For scalar alternatives, built-in Boolean and fixed-width integer literals use typed value matching. Numeric pattern extensions preserve unit and fraction type identity and the independent D-16 conversion rules.

An explicit `x : T` in the subject, guard or body is an ordinary expression. For example, inside an arm receiving an abstract Entity ref, `ref n = x:ref Node in O` may raise TypeAssertionFailedError. A proved impossible assertion rejects statically. Nullable-to-ref requires a prior non-null fact. For example, given a nullable Entity slot p, `p isa Node` as a guard tests membership and establishes non-nullness on success. A later rebind of p requires fresh evidence for that slot. An ordinary numeric `x : u8` retains the specialization-based conversion and potential-loss rules. A failed `assert predicate;` raises AssertionFailedError under its own contract. None of these exceptions implicitly retries matching. [Type tests and assertions](SymbolicDynamicScope.md#expression-type-conversion-and-assertion)

**Coverage diagnostics.** A void case may be partial, including over an open abstract type. A value-producing case requires static evidence of completion, supplied by exhaustive arms or by an explicit fallback. Both can benefit from diagnostics about omitted constructors or null, guards that can decline, and shadowed arms. A partial import leaves the declared sum intact. Definite initialization, owner validity and sound field access remain mandatory.

Join normal arm results under the [conditional result rules](ConstructionAndAcquisition.md#conditional-results). A single-brace `return` exits the enclosing callable. A double-brace `return v;` supplies this arm’s result after its own cleanup, and execution continues with the case’s consumer. A normally completing double-brace value tail supplies the same local arm result. Prepare it before running the arm’s [full-scope cleanup](ExceptionControl.md#full-scopes-as-immediate-ordinary-calls). Do not return a reference to that invocation’s fresh storage. A reference to a sufficiently long-lived outer target retains its ordinary owner. An early case break also supplies a result. Paths that leave by an enclosing return, throw or arm fallthrough contribute no result to the join.

**Exhaustive arms or an explicit fallback.** A value-producing case can omit the final unguarded catch-all when the checker proves that scanning cannot reach the end without a result or an ordinary exit. Two completing arms for true and false suffice for a stable Boolean. For a closed enum, completing arms for its distinct [member identities](TypedEnums.md#names-and-case-matching) suffice, including when only some names were imported. For a non-null closed sum, one completing arm for each declared constructor suffices. Count constructor identities from the whole sum definition, including alternatives outside an explicit import list. A nullable subject also requires coverage of null unless a valid non-null fact excludes it. Enumerating known descendants alone gives no completeness proof for an open abstract type.

```cod
func fee(expedited:bool) -> UInt64 {
    return case expedited of {
        true -> 5:UInt64;
        false -> 0:UInt64
    };
}

func receipt_id(r:const Receipt in O) -> u64 ∀[const owner O] {
    return case r of {
        (Accepted { val n <- id }) -> { n };
        (Skipped) -> { 0u64 };
    };
}
```

Check paths through the arm sequence. A guard that can decline leaves its input available to later arms. A reachable `fallthrough;` also continues at the following arm. For borrowed subjects, a call or write that may change the target’s discriminator invalidates prior elimination facts on that path. For example, testing a borrowed Boolean for true, writing true in a wildcard arm that falls through and then testing for false can miss both arms when the incoming value is false. Independent bits retain the original value. A receiving action or guard that throws leaves by ordinary exception control. Use established flow facts for these checks. An implementation may not depend on optimizations or executing a user guard to accept the basic Boolean and closed-sum cases.

Where completion cannot be proved, require a final unguarded wildcard arm. Its head can be `_`, `(_)` or `()`. Its normal completion supplies the common result. It may also exit explicitly, for example by throwing. A reachable fallthrough past the last arm leaves the value requirement unsatisfied. A partial void case may finish normally. Discarding a successful result leaves the expression’s static result contract intact. The compiler never supplies an implicit throwing fallback.

**Explicit throwing fallback.** As a direct, unguarded catch-all arm, `_ -> throw;`, `() -> throw;` and `(_) -> throw;` each mean `() -> throw UnexpectedCaseError;`. In ordinary construction syntax its body is `{ throw UnexpectedCaseError(); }`. If the scan reaches this arm, construct a fresh built-in unchecked error at its source site with no implicit cause. A throwing path satisfies completion without contributing a value to the result type.

```cod
func checked_id(ptr r:const Receipt in O) -> u64 ∀[const owner O] {
    return case r of {
        (Accepted { val n <- id }) -> { n };
        (Skipped) -> { 0u64 };
        () -> throw;
    };
}
```

Here the explicit fallback handles null. It has the same meaning inside a lexical catch. The braced arm `() -> { throw; };` contains an ordinary bare throw statement, which requires a current catch and propagates its incoming exception under the [exception rules](ExceptionControl.md#exception-construction-throw-and-rethrow). The shorthand introduces no general rule for omitting constructors in ordinary throw statements.

**Actions during matching and fallthrough.** An unguarded wildcard arm runs on every path that reaches it. Write `fallthrough` in that arm to try the next pattern. An arm that completes normally finishes the case, even when it produces void. At the end of the case a final `_ -> { ... }` can perform an action and finish normally. A fallthrough path contributes no value to the case result.

```cod
# receipt is a nullable Receipt. The procedures below record or process it.
case receipt of {
    null -> { note_missing(); fallthrough }
    _ -> { count_attempt(); fallthrough }
    Accepted { val n <- id } | can_ship(n) -> { ship(n) }
    _ -> { log_fallback(); manual_review() }
}
```

| Subject and guard | Calls in order |
| --- | --- |
| null | `note_missing()`, `count_attempt()`, `log_fallback()`, `manual_review()` |
| Accepted with id 7, guard true | `count_attempt()`, `can_ship(7)`, `ship(7)` |
| Accepted with id 7, guard false | `count_attempt()`, `can_ship(7)`, `log_fallback()`, `manual_review()` |
| Skipped | `count_attempt()`, `log_fallback()`, `manual_review()` |

Each header establishes its own bindings and refinements. In the example `n` exists for the Accepted guard and body. Both wildcard arms can run with a null receipt. They have no `n` binding or proof of an Accepted receipt. An action can change outer state read by the next guard. If it throws, ordinary exception propagation applies.

Only an arm body can execute `fallthrough;`. A guard cannot use it. In a single-brace body an ordinary nested `if` may choose the transfer on one path. Other paths can still complete the case. A nested case handles its own arms. A helper or independently nested full-scope callable cannot transfer to its caller’s arm. The model needs no following arm as a jump destination. A final arm may fall through to the end of a void case. A value case must prove that its scan cannot reach the end, including along an explicit fallthrough path.

A directly attached `-> {{ ... }}` arm runs its full-scope cleanup on exit. A local `return v;` or a normal value tail supplies the completed arm’s result. An explicit `fallthrough;` requests continued scanning after cleanup succeeds. For example, `() -> {{ defer audit(); fallthrough; }};` runs audit before the next arm is tried. An escaping cleanup exception follows ordinary propagation. A local cleanup that explicitly returns and successfully delivers a replacement result completes this arm under the ordinary full-scope rule. A fallthrough request alone sets no callable return value. Independently nested full scopes and separately called helpers retain their own control boundaries.

**Case scope for break and continue.** On entry to the case body, the case shadows both outer control destinations. It supplies a break destination for the case expression and blocks lookup of an outer continue destination. Resolve the construct that owns the statement lexically before checking its operand. This is a contextual source restriction. A loop or supplied single-brace here body nested in an arm establishes its own break and continue destinations under the [existing here control rules](CallableStorageAndHereAccess.md#break-and-continue-in-a-single-brace-here-body). An ordinary nested `if` introduces neither.

```cod
# items() and parts(n) are generators with void feedback.
for val n <- items() {
    val score <- case n of {
        (0u64) -> { break 10u64; };
        () -> {
            for val part <- parts(n) {
                if (part == 0u64) { continue; }
                observe(part);
            }
            if (n == 1u64) { break 20u64; }
            30u64
        };
    };
    consume(score);
    continue;
}
```

For n equal to zero, `consume(10u64)` runs in the current outer iteration. For n equal to one, the nested traversal runs and `consume(20u64)` follows. Placing either `continue;` or `continue value;` directly in either arm is a source error, even when the enclosing loop accepts the corresponding feedback. The inner continue belongs to parts, and the final continue belongs to items. A nested case establishes its own boundary. Forwarding or inlining a here body preserves its original control destinations.

In a single-brace arm, `break v;` can finish the case from any ordinary nested statement group. Evaluate v once and join this result with the other value-producing case paths under the ordinary conditional result rules, including mode, owner and lifetime. A bare `break;` is a void completion. A value/void mismatch rejects at the chosen case, even if an outer target could accept the exit. Throwing during operand evaluation follows ordinary exception control. Run cleanup for scopes actually exited before delivering the result. The enclosing callable’s return and deferred actions keep their ordinary destinations. Case completion itself registers no return in the enclosing callable. Fallthrough requires an active arm and resumes the scan. Double-brace arms retain their local return and the specific fallthrough permission above. There is no general transfer across an independently invoked full scope.

#### Receivers in field accessors and member methods

A field accessor is declared with `func T.@name()` and read as `x.name`. A member method is declared with `func T.name(...)` and called as `x.name(...)`. Both receive the initialized target selected by `x` as their implicit first argument, `self`. For a readonly receiver write `const func T.@name()` or `const func T.name(...)`. A short head without the prefix requires writable access. The declaration marker `@` identifies an accessor in this position. Reading the member uses its receiver without looking up a dynamic symbol.

A library can expose virtual fields such as `.size` and `.shape` on its own array types through these accessors. Each library, including the independent `julia.cod` project, chooses its names, result types and dimension conventions. The one-dimensional builtin array has the language-defined [readonly size member](CollectionsAndBuiltinContainers.md#builtin-array-size).

The [short receiver prefix](../spec/Calls.md#short-and-explicit-instance-receivers) lets readers see the access a call requires before working through a receiver type and its arguments. For example, `const proc Price.emitStr()` reads the price and writes to the installed stream. The callable remains a procedure. A single short spelling keeps requirements and implementations consistent across libraries.

The leading `const ref` fixes the callee’s reference slot at entry for the whole invocation. A rebinding such as `self = other` is a source error even when `other` has the same type and actual owner. The slot also cannot be supplied to a helper that requires a rebindable reference slot. With a writable receiver, `self.n <- step` can update a writable field on the selected object. With a readonly receiver that write is a source error. The slot qualifier follows the ordinary callee-local parameter rule and adds no overload distinction.

The short declaration head introduces no source name for the receiver’s actual owner. A readonly short head withholds allocation authority through that role just as `const owner O` does in an explicit declaration. Prepare the receiver once, before the written arguments, under ordinary reference and completion rules. If a later argument rebinds the source slot, the call keeps the already selected target. If preparation fails, its later effects and the member body do not execute. A readonly target admits a readonly receiver. A fixed reference slot can still supply a writable target. For overloads otherwise identical, ordinary receiver-access ranking gives the writable match to a writable target. [Reference parameters](RegionalOwnership.md#owner-qualified-reference-arguments) · [Call-operator precedent](#functor-receivers-and-callback-arguments)

Receiver access, result access and allocation permission have separate contracts. A writable accessor returning `u64` supplies independent bits. Its receiver qualifier alone supplies no setter or destination for a write to the property. A borrowed result keeps its declared mode, target access and actual owner. `Exception.cause` already selects a nullable readonly target under the receiver’s owner. In contrast, `tip` belongs to the individual catch binding. Passing the matched object to a method supplies the ordinary receiver and its owner. Access to that catch’s incoming tip requires selecting it at the catch binding. [Call results](ScalarCallResults.md) · [Exception cause](ExceptionControl.md#returning-a-locally-caught-exception) · [Catch-binding tip](ExceptionControl.md#the-catch-bindings-readonly-tip-field)

**Explicit receiver owner.** Write `func (T in O).method(...)` or `func (const T in O).method(...)` to associate the receiver with O. The same receiver head applies before `.@name()`. The ordinary `∀` clause declares O and its allocation permission. In the following method, the selected exception and its nullable cause have the same actual owner. Another argument declared under P would introduce its own owner constraint.

```cod
func (const Exception in O).get_cause() -> ptr const Exception in O
    ∀[const owner O] {
    return self.cause
}
```

**One name per visible member.** For a given receiver type a spelling can denote a stored data field, a computed accessor family or a named method family. Reject any collision between these categories where the declarations first become visible together, including at module composition. Two [stored fields on different storage-parent levels](#product-storage-inheritance) belong to the same category and may shadow. For example, `data Policy { check:Threshold }` conflicts with `const func Policy.check(n:u64)` even when the data field itself supports a call operator. A declaration of `Policy.@check()` also conflicts with that stored field. Check this when establishing the member set even if nobody writes `policy.check`. Unrelated receiver types may use the same spelling. Overloads within one family follow ordinary signature and access rules.

A writable accessor can change its receiver. Two evaluated reads of `counter.next` invoke the accessor twice and may produce different values. The choice between that interface and a named `counter.advance()` method belongs to the program author. Both use ordinary function, evaluation and result rules. The same receiver head also applies to [the functor call operator](#functor-receivers-and-callback-arguments). Extension permissions, setter declarations and bound method extraction have their own scope.

#### Functor receivers and callback arguments

A receiver with a compatible call operator can serve as a here argument. A direct call such as `limit(12u64)` invokes that operator on the data receiver. The selected method retains its function or procedure permissions. The here use grants bounded access to the receiver and carries no permission for its method body to read arbitrary caller locals.

Declare a data call operator with an OO receiver head followed by `.(())`. This grammar applies to both `func` and `proc`, in signature-only declarations and in definitions. The head introduces `self` as a fixed reference to the initialized receiver, with the [same slot and target qualifiers as other OO members](#receivers-in-field-accessors-and-member-methods). It is the implicit first argument for overload resolution. The parameter list after `.(())` contains only the caller’s explicit arguments. An explicit formal named `self` would duplicate the binding.

```cod
data Threshold { minimum:u64 }

const func Threshold.(())(x:u64) -> bool { x >= self.minimum }

const func Threshold.(())(x:u64, y:u64) -> bool {
    x + y >= self.minimum
}

func (const Threshold in O).(())() -> ref const u64 in O ∀[const owner O] {
    self.minimum
}
```

These overloads admit `limit(x)`, `limit(x, y)` and `limit()` respectively. The zero-argument method names O because its result borrows a field from the selected receiver. Reading that result while the owner is live is valid. Returning or storing it where it could outlive that owner is an error. Use the same owner in a parameter when it must share the receiver’s actual owner. A short head leaves that owner unnamed.

The receiver expression is evaluated once before the explicit arguments. With `limit.minimum` equal to 10 and `strict.minimum` equal to 20, `limit({{ limit = strict; return 12u64 }})` compares 12 against 10. The next `limit(12u64)` compares it against 20. A reserved, uninitialized target cannot supply the receiver. `make Threshold(...)` selects an initializer with field destinations. A direct call uses the initialized instance. Passing it synchronously to a compatible `here` parameter borrows it through the handoff. Binding a compatible `func` as a functor value retains its actual owner for every use. [Function value and functor value](CallableStorageAndHereAccess.md#function-value-and-functor-value)

Use `const func` or `const proc` for a short readonly call operator. Omitting the prefix requires writable access, including in a promise such as `proc Counter.(())(step:u64) -> void;`. A readonly target cannot call that procedure. A fixed reference slot can still select a writable target. For a writable target an exact writable match wins over an otherwise identical readonly overload. The `∀[const owner O]` constraint independently withholds allocation authority through O. Ordinary overload, result and checked-failure rules apply.

For example, this procedure updates the selected Counter. After `count(3u64)` its initial value of 2 has become 5. Calling through `view` would require writable access to the same target.

```cod
data Counter { n:u64 }
proc Counter.(())(step:u64) { self.n <- self.n + step }

ref count = make Counter { n <- 2u64 }
ref view:const Counter = count
count(3u64)
```

**Diagnostic and rewrite.** The following signature is invalid source:

```cod
func (())(self:const Threshold in O, x:u64, y:u64) -> bool ∀[const owner O];
```

Locate the bare operator head and suggest this declaration:

```cod
func (const Threshold in O).(())(x:u64, y:u64) -> bool ∀[const owner O];
```

Move the receiver type, its access and its owner into the head. Keep the callable kind, remaining arguments in order, result, constraints and any body. Apply this diagnostic to definitions as well as promises, including `proc`. Check the body with the fixed `self` binding after rewriting the head. Any assignment that rebinds `self` still requires a source correction. The explicit owner survives even when the method returns independent bits. Ordinary operators such as `func (+)(...)` and `func (|>)(...)` keep their existing declaration syntax.

For a predicate with one u64 input, `test` has **two outer parameters**. Its first parameter is itself callable.

```cod
func test(here pred(x:u64) -> bool, n:u64) -> bool {
    return pred(n);
}

# current is a reference to a Threshold with the readonly call overload above.
test(current, 12u64);                         # pred gets current; n gets 12.
test(12u64) (x) => {{ return current(x); }};     # pred gets the trailing body; n gets 12.
```

With this signature, write `12u64` for `n:u64`. A bare `12` has type i64, which has no implicit whole-type widening to u64. The first argument supplies the predicate directly.

The `x` in the signature belongs to pred. Calling `pred(n)` supplies x inside the predicate. In a parenthesized argument position, `{{ current = strict; return 12u64; }}` is an immediate [full-scope expression](ExceptionControl.md#full-scopes-as-immediate-ordinary-calls) with result type u64. Thus `test(current, {{ current = strict; return 12u64; }})` has a u64 second argument. In the trailing spelling above the braces supply the predicate and execute when test invokes it.

**Receiver preparation.** Evaluate the receiver expression once at its written argument position. Bind its selected target, owner and access to the here argument. Forwarding the argument preserves that selection. If a later argument rebinds `current` from a threshold of 10 to one of 20, the direct predicate still tests 12 against 10 and returns true. If code instead changes the original target’s minimum to 20 before invocation, the same predicate returns false. An explicit body evaluating `current(x)` reads the lexical slot when invoked. A computed receiver such as `choose_limit()` runs once during argument preparation even when the callee skips or repeats the predicate. Ordinary checks must prove the target’s owner stays live throughout its use.

**Competing data and here overloads.** Consider this overload family on its own. Both declarations can use the same Threshold defined above.

```cod
func test(rule:const Threshold in O, n:u64) -> bool ∀[const owner O];
func test(here pred(x:u64) -> bool, n:u32) -> bool;

test(current, 12u32);                  # Ambiguous.
test(current -> rule, 12u32);          # Data overload. n widens to u64.
test(current -> pred, 12u32);          # Here overload. n is u32.
test(12u32) (x) => { current(x) };     # The trailing body supplies pred.
```

The first declaration accepts the receiver directly as data and needs numeric widening. The second binds the receiver as a here predicate and matches the numeric argument exactly. With the same remaining matches, direct receipt as data wins over binding the receiver as a here argument. In this example each declaration has a better match on a different argument. Reject the bare call as ambiguous. Apply the [named argument rules](SymbolicDynamicScope.md#named-arguments-defaults-and-complete-binding) to each signature before ranking. The distinguishing label selects a parameter that only one declaration has, so the ordinary second argument can remain positional. The trailing spelling explicitly asks for a first here parameter. Its body reads `current` when invoked. The directly supplied predicate retains the receiver selected at argument preparation.

#### Type-level call-operator lookup

For an object r, `r(args)` selects the visible `(())` family of its nominal receiver type at the call site. Each applicable method competes only within that family. A direct functor-to-here argument uses the same lookup at its supplying site. Synchronous forwarding preserves the bound receiver and the family selected at the supplying site. Invocation uses ordinary overload resolution within that family and dispatches if needed. A [direct call on a `functor` declaration](../spec/Calls.md#owned-callables) instead uses its declared invocation without obtaining an object.

```cod
# Each module publishes a data type with a call operator accepting u64.
using "limits.cod" Threshold;
using "scales.cod" Scale;

func accepts(t:const Threshold in O) -> bool ∀[const owner O] {
    t(12u64)
}
```

Only Threshold’s methods participate in this call. For extension permission and competing adapters of the *same* type, see [publication of type-carried call operators](ModuleWorlds.md#publication-of-type-carried-call-operators).

**Sum alternatives in method signatures.** Use the visible constructor name in the OO receiver head. Resolve it to its declaring sum before registering the call method. The implicit first argument then carries the alternative constraint.

```cod
const func Receipt.(())() -> u64 { 0u64 }
const func Accepted.(())() -> u64 { self.id }

func read_id(r:const Receipt in O) -> u64 ∀[const owner O] { r() }
```

The `const Accepted` head binds `self` as a readonly reference with the receiver’s actual owner to an initialized Receipt whose active alternative is Accepted. Entering that method establishes the fact needed to read `self.id`, subject to ordinary invalidation if the alternative changes. Both methods belong to Receipt’s call-operator family. Matching uses the alternative’s identity irrespective of which initializer built the receipt. This use in a parameter needs no new nominal subtype or predicate evaluation in overload lookup.

The receiver participates in ordinary overload resolution. For an Accepted receipt, both signatures apply and the Accepted method is more specific. For a Skipped receipt, only the Receipt method applies. Thus `read_id(r)` returns 42 for an Accepted with id 42 and zero for a Skipped, including when the alternative is known only at runtime. A caller-side `isa` test is unnecessary. The [preparation and coverage rules](AheadOfTimeExecutionPreparation.md#actual-type-dispatch-and-wpo-coverage) allow method selection when the compiler proves the alternative and require a prepared path for every admitted case.

#### One callback parameter for different owner counts

The same here signature accepts bodies using zero, one or several separately proved owners. Each body uses its own declaration sites and particular supplying activation. The receiving function can invoke it or forward it synchronously. A later use through a released target rejects even if its former slot now holds another live owner. See [the callable contract](CallableStorageAndHereAccess.md#what-an-invocation-needs) for recursion, relocation and a shared invocation interface.

#### Standalone callable declarations

With a complete public signature, `;` ends a declaration, `{ … }` supplies one method body, and `of { (…) => … }` supplies a group. The public parameters provide slots, labels and admitted types. Each arm may accept the full slot, refine its actual type, require a typed constant value or refine a fixed slot with a [slice pattern](SymbolicDynamicScope.md#slice-patterns-in-method-parameters). A single method may also write the slice pattern directly in its parameter list. A body-bearing group contributes real methods to the permitted named family, including a symbolic procedure family. An `effect` with a method group instead installs its own complete anonymous family when reached. [Canonical grammar and selection](SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch) · [Method arm boundaries](SymbolicDynamicScope.md#method-arm-boundaries)

[D-10](SymbolicDynamicScope.md#callable-declarations-and-methods) owns callable identities, signature declarations and methods. H-258 requires explicit parameter/result signatures on a bodyless declaration. [D-24](CallableResultInference.md#establishing-a-result-contract) applies H-423: an independently established declaration can supply a definition's omitted result contract. The same rules govern func/proc and named/anonymous definitions where applicable.

A bodyless declaration supplies requirements only. Ordinary body-bearing methods compete under the existing applicability/specificity rules. An applicable inherited or generic body may satisfy a more-specific declaration if it meets that declaration's result, kind, access and owner obligations. A declaration does not implicitly introduce a negative or abstract override that blocks an otherwise applicable body.

A demanded call requires an applicable implementation satisfying the applicable declarations in its selected module world. A bodyless `func` requires a function target. A bodyless `proc` admits a function or procedure target. A result mismatch or a target exceeding an applicable callable-kind ceiling is an error even for a caller that could invoke the body independently. Multiple applicable declarations bind together. Overload resolution uses the ordinary argument rules independently of result type and declaration order. In a mixed family, caller permission depends on every possible target. Each call contributes the visible family’s union to its caller after discharging bindings supplied at that call. The enclosing function or procedure carries the remainder to its own callers. [Method families and callable kinds](SymbolicDynamicScope.md#callable-declarations-and-methods)

Declaration visibility, import/extension permission, explicit nominal conformance and selected module contexts remain governed by D-10/D-15. A declaration performs no capture or execution and does not manufacture a body, publish an unselected adapter or select general result covariance/effect subtyping.

#### Type-associated method visibility and extension

| Selection | Calls and extensions |
| --- | --- |
| `using` a type | Its public OO member families are usable under the selected source interpretation. |
| `import` a type | Its public member view can be used and extended under the nominal receiver’s existing permissions. |
| `using` a free family | Its whole published overload family is usable by the selected local name. |
| `import` a free family | Its selected alias names the family for receiving-context calls and eligible extensions. |

The [module specification](../spec/Modules.md#visibility-and-family-identity) governs publication. The [call specification](../spec/Calls.md#named-dotted-calls) gives the order for consulting an explicitly available free family and the receiver’s defining module.

H-212/H-232 separates three operations. Using preserves the selected definition and implementation context. Import permits extension and adapts an imported callable to the receiving implementation context; H-230 gives this extension context a distinct callable identity. It does not clone a type, rebind non-callable lexical resources or recapture effects. Mixin redefines a source body in the receiving lexical/dynamic context, with the existing compile-time symbol-map semantics. Import specialization is distinct from that new body-definition event. Categories beyond the existing procedure-body mixin mechanism remain open.

A free factory returning the selected type needs its own explicit selection to be usable by name. A local function sharing the spelling of an external free family has its own identity unless the client imports the family for extension.

H-227 selects caller-selected ordinary implementation views rather than program-wide publication. The native implementation separates semantic-family provenance from selected callable identity. H-230 keeps the extended callable interpretations distinct. Differently aliased selections retain separate method sets, while a same-alias virtual union has its own callable identity in the receiving world. H-232 connects this contract to H-227: using preserves the selected implementation context, while import adapts a helper's callable dependencies to the receiving module's implementations. In either case overload resolution requires a unique most-specific method in the effective family. Equally specific distinct bodies are ambiguous. Neither overload resolution nor aliasing publishes unrelated conformance, changes a procedure capture, or adds a runtime dictionary or module namespace.

Compiler operation/intrinsic overloads retain lexical views in this increment, preserving source-helper native fallback. UoM's H-134 one-shot bundle selection and prohibition on copying/rebinding unit definitions remain unchanged. Source-preserving using/import, lexical/symbolic procedure mixin and once-only module incorporation retain their contracts; D-15 governs the emitted initialization order. Cross-alias extension grants and standalone abstract-signature syntax remain outside this increment.

Julia permits unqualified extension after import, and also permits extension through qualified function names. CoD adopts the using/import extension distinction but H-214 excludes module-qualified callable names: there is no corresponding qualified-name bypass. A nominal receiver can supply its public members at a dotted call. [Julia modules](https://docs.julialang.org/en/v1/manual/modules/#using-and-import-with-specific-identifiers,-and-adding-methods)

H-214 keeps modules out of the receiving local namespace. A source path belongs in a selection declaration. The local name or a name/identity alias gives access to the selected definition. This retains package/version identity without introducing module-valued namespace objects. A diagnostic about a name selected under a name/identity alias shows the local spelling together with its canonical fully qualified name. [Method errors](../spec/Modules.md#method-identities-in-error-reports) qualify both spellings with their module namespaces and identify the family or method definition by UUID. IDE navigation can use the same identity. Object fields retain their usual dot syntax. Diagnostic qualification is display notation and grants no `Module.f` or `Module.@p` expression form.

H-215 proposes a separate explicit `import "source" method as local_alias;` declaration for local method renaming. It retains the source body and grants import's extension permission; H-232 also supplies receiving implementation-context adaptation. It does not perform mixin redefinition. A selector containing only a callable name naturally selects its source-visible overload family; H-490 excludes selecting a particular method signature as a using/import unit. Compile-time aliases and explicit TLS installation are separate: installing a compatible source-family view may deliberately target another identity without changing either method world. The prototype’s implicit symbolic-selection installation path requires migration under H-372/H-373.

Two libraries can publish different free families under the same spelling. A client can give each family a local name.

```text
using "arena.cod" ArenaRoot;
using "pool.cod" PoolRoot;
import "arena.cod" reserve as arena_reserve;
import "pool.cod" reserve as pool_reserve;
```

The aliases select the respective free families. Each alias names all visible overloads of the selected family. A bare call uses the nearest lexical value binding, including a callable parameter or local. An inapplicable selected family or a non-callable shadow makes that call ill-typed. Receiver-directed lookup applies only at a named dotted call. [Lexical calls and shadowing](SymbolicDynamicScope.md#lexical-calls-and-shadowing) · [Named dotted calls](../spec/Calls.md#named-dotted-calls)

<a id="method-selection-examples-and-evidence"></a>

#### Overload resolution examples and evidence

An imported extension has its receiving-module callable identity. A local declaration establishes an independent family unless the author explicitly imports the extension target. Two equally specific distinct implementations remain ambiguous. [Type selection and free callable names](ModuleWorlds.md#type-selection-and-free-callable-names)

Callable-dependency analysis follows expression meaning: the selector in `record.field` is a compile-time field label even when a lexical function has the same spelling. It cannot make an otherwise source-bound method depend on the importing module. Calls in the object or stored-value expressions remain ordinary dependencies.

Interface-only algorithms must select implementations from the permitted receiving context and check unavailable bodies when demanded.

#### Concrete-data dispatch through abstract parameters

H-229 requires overload resolution to use the actual concrete data type. An Entity parameter or result checks that interface requirement. It preserves both the Node type for later calls and any established Node <: Weighted relation. When a later call needs runtime evidence, dispatch uses the actual Node. Source and caller-selected implementations still need a unique most-specific match for the concrete argument types. Abstract inheritance and explicit adapter selection determine applicability; field shape and mere module loading establish no conformance.

A grouped public input may therefore admit `Shipment` while a method binds a readonly `Refrigerated` input in the same owner. If an independent method specializes another argument to the enum member `Express`, a refrigerated express shipment needs a unique best implementation at that intersection. The [worked example](SymbolicDynamicScope.md#grouped-method-definitions-and-value-dispatch) covers all four combinations.

For Node <: Weighted <: Entity, the winning method is score(Weighted)=2 through direct, broad-parameter, nested and Weighted-helper calls. An exact score(Node)=7 remains more specific on all paths. Selecting the original Node without its adapter must still fail an Entity requirement.

Concrete identity, region provenance and established conformance must survive argument/result forwarding and borrowed traversal. The compiler may retain the needed evidence as compile-time metadata; it must not add runtime interface wrappers or new ownership. Branch joins and loop-carried values cannot manufacture an interface fact that lacks justification on a reachable path. These checks preserve explicit selection rather than publishing unrelated adapter relations to every source body.

Overload resolution considers visible candidates. The declared interface does not cap the specificity of the actual concrete type. Direct, broad, nested, returned, field and nullable paths must preserve established concrete-type relations. A helper can use those relations for another instance of that concrete type without making unrelated caller relations ambient. Alias candidate visibility remains a separate review scope.

Same-owner branches retain the common interface requirements and selected concrete target; returned views still alias original storage. Reject unsupported narrowing, cross-owner branch results and escaping local views. Returning from a factory does not publish its adapter conformance onto unrelated fresh caller values. Source-preserved and import-adapted implementations retain their distinct contexts.

Symbolic reads retain the selected binding value’s established conformance facts. Perform uses the captured reference and its facts; behave uses the current reference and its facts. Rebinding does not accumulate previous interface guarantees on the symbol itself. This requires no runtime interface tag, new reference permission or owner-lifetime extension.

#### Extension-module callable identities and local unions

H-230 assigns distinct identities and method sets to base/ext1/ext2 versions of the same semantic callable. A using module preserves those identities when local aliases differ. When it selects those versions under the same alias, it forms a virtual method union with a fresh identity in that receiving module. This is compile-time composition, not mutation of the source modules or program-wide publication.

```text
using "base.cod" score as base;
using "ext.cod" score as extended;
function indirect(x:Sample) -> i64 { base(x) }
# base defines score(Metric)=1; ext adds score(Sample)=7.
base(x);      # required: 1
extended(x);  # required: 7
indirect(x);  # required: 1
```

All three calls use the concrete type Sample. Candidate sets differ. Entering a wrapper cannot add extended’s candidates to the distinct base identity. Acceptance requires the results 1, 7, 1.

```text
using "base.cod" score;
using "ext.cod" score;
# score names the consumer's new union identity.
```

The required composition must preserve original method definitions and source provenance. A shared inherited method reached twice is one candidate; two distinct equally specific implementations remain ambiguous under H-209. Source-defined unit constructors retain their lexical type identity and do not by themselves make an imported method context-dependent. Calls inside constructor arguments still participate in implementation selection. Declaration order cannot select a winner. A union through using does not grant import's extension permission. These constraints do not require a runtime registry, new object layout or module-qualified calls. Keeping provenance of the original semantic family separately from the selected identity is a compiler representation candidate, not a new user-visible symbol mechanism. Whether unrelated same-spelled families may be explicitly fused, and how a local method extends a union selected with mixed permissions, remain outside this confirmed scope.

**Helper dependency context follows using/import.** H-232 confirms the following schematic source, with standalone export-list syntax proposed below:

```text
# base.cod
function score(x:Metric) -> i64 { 1 }
function twice(x:Metric) -> i64 { score(x) + score(x) }
export score, twice;

# ext.cod
import "base.cod" score;
function score(x:Sample) -> i64 { 7 }
using "base.cod" twice;  # replace with import to select ext's implementation context
export score, twice;

# client.cod
using "ext.cod" twice;
twice(sample);
```

With `using "base.cod" twice;`, the client call returns2. Replacing that line with `import "base.cod" twice;` makes it return14. The consumer's using preserves whichever context ext exports. Import therefore has an observable adaptation role even when ext adds no overload to twice itself. It cannot be implemented as only an extension-permission bit on an otherwise unchanged callable alias.

| Reuse form | Callable implementation context | Body and other lexical resources |
| --- | --- | --- |
| using | Preserve the selected source context. A further using/re-export does not substitute consumer implementations. | Source-defined body and its non-callable lexical bindings remain. |
| import | Use the receiving module's selected implementations for the imported helper's callable dependencies; retain an extension-module callable identity. | Source-defined body and non-callable lexical bindings remain; this is not general body redefinition. |
| mixin | Redefine the body in the receiving lexical/dynamic context under its existing contract. | Receiving definition rules, explicit symbol-role mappings and new captures apply. |

This refines H-212's source-preserving import contract for callable implementation context, without changing type or symbol identity, private-resource selection permissions, source globals or captured effect values. Import is not an instruction to recapture a procedure, nor to replace every source name by an equal local spelling. The separately aliased base callable and a local wrapper using that alias must still return1; import adaptation cannot leak into unrelated calls. Definitions may share source bodies and machine code where equivalent, but compiler provenance must distinguish their selected contexts.

For the reusable pool algorithm, an integration module imports the source-defined total and selects the adapter's lookup(Pool), then explicitly exports the integrated total. A consumer can use that exported helper without reconstructing the adapter context or duplicating the algorithm. Native acceptance must show the2/14 distinction, preservation through a further using/re-export, restoration between integration paths, deep demanded helper calls and the1,7,1 alias trace. Merely changing an expected output while retaining ambient caller-method accumulation is insufficient.

H-253 requires conflicting inherited and receiver-selected overloads to reject during import adaptation. If A's helper uses score(Sample)=7 and the receiver selects B's score(Sample)=11, both definitions participate in the demanded dependency and neither silently wins. Repeated aliases of the same identity contribute once; repeated views of one declaration are distinguished from independent definitions. Overload resolution detects conflicts and reports their locations. Direct alias selection and using-preserved helper contexts retain their own identity boundaries. Explicit conflict-arbitration syntax remains future design. The native compiler carries interpretation separately from source body resolution; import does not recapture procedures or become mixin.

#### Whole-callable selections and shared aliases

Selecting a callable brings in its whole published family. Different selected module views may contribute their available family information, but aliases do not own filtered copies. When their identity is equal, the receiver merges the information into one local record. Both aliases and an adapted helper consult that record. Different identities remain distinct; spelling alone cannot merge their semantic records. Repeated import of one source callable into the same receiving module selects one receiver identity even when aliases differ. Locally declared overloads under an explicitly imported alias join that identity and are visible through its other aliases. This does not grant extension permission through using or merge distinct extended callable interpretations. H-252 requires a warning when one module declares overloads through multiple aliases of that shared identity, with opt-in promotion to an error. Selecting aliases without multi-alias declarations remains warning-free. [D-15](ModuleWorlds.md#identity-records-aliases-and-publication) describes the identity-based check and preservation of helper contexts through successive imports.

```text
using "base.cod" First;
using "base.cod" score as zipped;
export import "base.cod" relay;
```

If the published score contains score(First) and score(Second), selecting it as zipped gives access to both overloads; the receiver's aliases and adapted relay share the corresponding information. Information from admitted source views still merges by identity. The source module's own information is unchanged. Even after a receiver merges methods, the source helper cannot use an unselected method. [World isolation](https://github.com/e-wrks/cod-seed/blob/main/design/ModuleWorlds.md)

Compound adapted contexts and broader extension permission remain separate review boundaries.

#### Explicit exports and private module resources

Module resources start private (H-231). Ordinary clients select published names.
A parent namespace's `__modu__.cod` can also select a private descendant by
name through `using` or `import` with a path beginning with `./`. For example,
the [freight interface](NamespaceModules.md#one-freight-library-for-booking-filing-and-audit)
selects `review_evidence` from its defining file and publishes it as `audit_origin`.
The helper stays private in its own file. The same relative selection in
an adjacent command entry gives no such access.

Check visibility before aliasing or method composition. A receiving alias
becomes public through explicit publication (H-233). The caller's selection
verb determines its permissions. Publishing an alias preserves the defining
identity and leaves initialization unchanged.
[Public selectors](../spec/Modules.md#public-selectors) ·
[Visibility and family identity](../spec/Modules.md#visibility-and-family-identity)

A standalone export publishes an existing local binding. Use `proc` to identify a symbolic procedure family, as in [public selectors](../spec/Modules.md#public-selectors).

```text
export Sample;
export score;
export proc @print;
export (+);
```

To publish the receiving interpretation directly, put `export` before `import` (H-233).

```text
export import "base.cod" twice;
export import "adapter.cod" Sample;
```

The first import publishes the receiving-context helper. A downstream `using` preserves that interpretation. The second publishes `Sample` and its public type-owned behavior. To also offer a free `score` under its own name, write `export import "adapter.cod" { Sample, score }` if both are public there. Plain `import` selects the same interpretation without publishing the names. The export modifier adds no dependency encounter or runtime operation.

H-488/H-491 adds `export from "source.cod" name [as public_name];` as publication-only source selection. It preserves the upstream object's identity/context and creates a public alias without creating an own local alias or extension target. A private local namesake remains private and keeps its local meaning; downstream lookup uses the explicit public identity. Ordinary export name still publishes the locally resolved object; export import still imports and publishes. The selected upstream resource must be public, and conflicting public alias identities reject. Source dependency/initialization rules remain; no TLS installation or capture is implied. [D-15](ModuleWorlds.md#publication-only-re-export) owns acceptance. Private resources, unexported aliases and ordinary imports are not automatically public.

A symbolic procedure selected by export import is also explicitly public under its receiving alias. Its source captures remain intact; publishing it neither re-executes the source module nor recaptures the caller’s later bindings.

For a local alias such as `audit_origin`, use a standalone `export`.
An ordinary client can now select `audit_origin` from `freight`. Directly
requesting `review_evidence` from its defining file still fails for that client.
A type appearing in an exported signature also needs its own publication
for direct selection.

Publishing `score` exposes the family. Publishing `Sample` carries its public
type-owned behavior, including inherited public methods. A free factory
returning `Sample` needs its own selection. A [method family selector](../spec/Modules.md#selecting-method-families)
selects a family through an abstract type or knowhow head. It selects no
individual overload (H-490). Public bodies retain their own private dependencies.

H-247 and H-248 associate each public alias with its defining identity.
Consumers resolve that identity directly. Multiple aliases can refer to the
same definition. Reject conflicting publications at one public spelling.
`export import` publishes the selected interpretation even when a local
helper has the same spelling. The separate-alias example still gives 1, 7, 1.
In the `twice` example `using` preserves 2 and `import` adapts the result to 14.
[Declaration identities](../spec/Modules.md#declaration-identities) ·
[Callable aliases and local unions](#extension-module-callable-identities-and-local-unions)

A unit bundle can select a published alias for an existing conversion while
its original spelling stays private. Two aliases for one formula in the same
context contribute one conversion path. Ordinary callable import alone
registers no new conversion formula. A body mixin still follows the receiving
context's name rules. The `export import` shorthand gives no corresponding
`export using` or `export mixin` form. Grouped standalone exports, broader
non-callable bundles and cyclic re-exports remain separate design questions.

Lean acceptance should exercise explicit conformance without eager body completeness, rejection of undeclared conformance despite matching signatures, unrelated declared abstract constraints remaining ambiguous, and unused missing implementations remaining allowed while demanded missing implementations fail. An adapter's declared conformance must be usable through using without granting declaration permission; an unrelated same-identity view or mere WPO inclusion must not silently publish it. Different field layouts must be irrelevant to interface matching. Module cases need distributed parent/child methods, explicit free callable selections, duplicate-path identity handling, using-only extension rejection and permitted import extension. Alias cases must show aliases for competing public families, unchanged operation identity/source captures, and a failed bare call on an explicitly selected family. The native abstract checkpoint covers the explicit-conformance/applicability portion. The linked increment evidence covers the native association, name-priority and caller-view subset; unimplemented qualifier and owner contracts remain separate; K-400 covers the bounded typed-signature increment.

<a id="dl-02"></a>
### DL-02 — Methods, effects and entry execution

H-492 admits declaration-only module cycles after identities and independent signatures are registered; callable bodies may refer across the cycle. H-495–H-498 requires static definitions in runtime module namespaces before executable initialization. The compiler orders each dependency prefix as one implicit postpon block with all explicit ordered postpon suffixes, retaining each module's context; the entry's ordinary executable prefix runs last, after its own postponed blocks. Emit a fixed native order, rejecting unproved/cyclic readiness without runtime scheduling or block splitting. [D-15](ModuleWorlds.md#module-dependency-cycles-and-initialization) owns ordering, entry default and explicit installation interactions and remaining proof/representation work.

A package can provide several commands (H-499/H-500). Each command selects
its namespace's `__main__.cod` and actual dependencies. A library selection
such as `using "freight"` reaches `freight/__modu__.cod`. The same namespace
can supply both. An entry cannot be selected or re-exported as a dependency.
Namespace ancestry alone grants no imports, publication, module ownership or
initialization. [Entry and lifetime](../spec/Modules.md#entry-and-lifetime) ·
[Command selection](ModuleWorlds.md#packages-namespaces-and-entry-selection)

**Confirmed local direction:** functions are lexical, may operate on explicitly supplied mutable memory, and exclude direct dynamic access and ordinary procedure calls (H-197/H-198). A [registered Reuse policy](SymbolicDynamicScope.md#reuse-operations-in-functions) may execute a procedure on a function’s behalf. Procedures may have ordinary lexical names or belong to symbol-identified module families and may access effects in either case. Bare symbolic definitions register/extend methods; explicit effects install compatible views (H-372). Actual argument types determine the winning methods, with admitted combinations compiled ahead of execution (H-375/H-376). `perform` installs captured values temporarily; `behave` uses current dynamic bindings. Module top-level scopes survive initialization until process exit under H-166. H-180 preserves both captured and shadowed regional owners. [D-10](SymbolicDynamicScope.md) specifies callable and selected implementation contexts. The bounded source frontend implements typed dispatch; packet entry-method application and the broader ownership grammar remain separate design work.

**Question:** What is a method's meaning, and how does the receiver select and execute the entry object's designated method?

- Specify receiver binding, arguments/results, dispatch, method identity/version and access to the execution context. Decide whether definitions travel with a packet, are imported, or are resolved from already loaded definitions.
- Distinguish explicit-argument operations from ambient dynamic-context access. A database write or external operation is not excluded from a function merely because it changes external state; its required inputs and allowed intrinsic contract must be explicit. Define ordering, errors and capability binding; suspension, persistent continuations and cancellation remain separate choices.
- In CoD¹ the typed program graph must carry the complete business logic. Identify which primitives are supplied by native handlers and how two environments can interpret the same business program.

**Proposal to discuss:** an illustrative `entry.apply(context) -> Result<Response, ApplyError>` contract in which explicit definitions and bindings determine which method runs. Serialized native function/member-function addresses would not provide a relocatable cross-process method identity.

**Decision evidence:** trace a method invocation, including the method selected at compile time or reached by runtime dispatch, a branch based on an effect result, a missing capability and an application error. Record the chosen semantics rather than merely the spelling of `apply`.

<a id="dl-03"></a>
### DL-03 — Regions, ownership and lifetimes

H-262 permits a named non-optional owning region to supply an effect installation; after transfer its name is unavailable at compile time, with no implicit null value. H-182’s writable optional source is a separate facility for explicit optionality. H-183 still requires the remaining ownership language to be coherent. The [regional ownership draft](RegionalOwnership.md) coordinates construction, expression categories, writable-place syntax, optionality, borrow validity and cleanup. H-263 preserves pre-existing views while the new local owner remains alive and permits access; ending that scope or sending the region out revokes access. H-264 selects the first typed let/make/root-initializer form. H-267 qualifies D-17 E1–E5 for bounded typed construction, borrowing/owning calls and exception control; H-269 retains explicit causes beyond catch. K-414 records native acceptance. Extended qualifiers, reassignment and transport remain separate.

**Confirmed local direction:** ordinary user storage uses lexical scopes and regions; H-277 additionally places symbolic bits payloads directly in TLS. Ordinary users can opt into [explicit heap placement in `crt`](ConstructionAndAcquisition.md#manual-heap-placement-in-crt) and take responsibility for its lifetime. H-180 reaffirms capture of permitted dynamic values; resource capture/replay does not copy the graph or consume ownership. H-277 admits region-symbol-backed interior references with lifetime checks; H-280/H-281 distinguishes their scoped rebinding from bits transfer. H-177 allows ordinary owning handles. Each region holds one direct-pointer graph, and all of its pointer edges stay inside that region. H-99/H-100/H-156/H-157. [Capture and lifetime discussion](SymbolicDynamicScope.md#storage-carriers-capture-types-and-lifetime)

**Regional access:** functions operate on explicitly supplied regional data and may modify it; they cannot read/write dynamic bindings or invoke procedures. Procedures may call functions. H-197/H-198 establishes this mutable-state baseline. The [deferred `pure` declaration](ConstFunctionsAndTailCalls.md#declaration-surface) concerns behavior across the whole invocation. The `const func` instance head restricts access through the receiver. Regional references preserve their enclosing region association and lifetime across nested calls and returned views. See [D-10 storage semantics](SymbolicDynamicScope.md#storage-carriers-capture-types-and-lifetime).

**Ownership boundary:** H-190 makes whole-region ownership intrinsic. Intra-region allocation/reuse policies belong to CoD user code, including free lists and pools. Typed slot reuse neither releases part of the region nor guarantees that an old reference still identifies the same logical item. D-14 prioritizes the missing ordinary holder, construction/result, optionality and reference-validity contract before chan transfer.

Lifecycle acceptance requires each selected short-circuit scope to release its local region before the next iteration, skipped operands to allocate nothing, and captured/hidden enclosing owners to remain live. These requirements do not decide pending owning construction, transfer or chan choices.

**Question:** Which region owns every value and reference throughout packet application, querying and persistence?

- **Confirmed transfer mechanism:** cross-region object-graph transfer, including packet-to-DBMR and DBMR-to-DBMR reconstruction, uses `<-` with third-party library overloads for the graph data structures concerned (H-351). [The transfer contract](RegionalOwnership.md#bits-field-transfer-and-user-defined-graph-conversion) supplies owner/access checks and rejects default transfer of pointer-bearing objects without a matching method. Library algorithms define topology handling and failure behavior; this does not select a universal compiler-generated graph copier.
- Distinguish packet construction/receive storage, persistent DBMR storage, query scratch and response storage. Define allocation, borrowing, mutation and region destruction rules.
- The selected library defines which graph is transferred into DBMR and how its data is updated; the application's persistence protocol determines when those changes are durable. Independently retained regions participate through business identity/lifetime protocols; a short-lived packet pointer cannot become a stored cross-owner edge.
- Require each selected graph-transfer library to state its sharing/cycle and runtime-resource semantics. Cross-region reconstruction neither copies/moves a regional C++ object nor transfers whole-region ownership merely by using the same operator spelling.
- Specify when bindings or borrows pin a region and what happens on remapping, unloading and generation changes. Decide which guarantees the checker proves and which a runtime boundary verifies.

**Application/library work:** select the packet/database graph library and document its update, failure and temporary-storage contracts for each workflow. The language does not select one update/history policy for all libraries. Actor support and snapshot persistence retain the separate design boundaries in DL-05/DL-09.

**Decision evidence:** a lifetime diagram for one request, including a rejected escaping reference, a result surviving packet disposal and a query whose temporary allocations can be released.

<a id="dl-04"></a>
### DL-04 — Packet lifecycle, framing and compatibility

**Question:** What exact bytes form a complete, interpretable packet, and when may its entry method run?

**Initial compatibility decision (H-352):** use a manually assigned root-type compatibility identifier, such as a UUID. It records the producer/consumer's declared compatibility agreement; it is distinct from the compiler's type identity and does not itself derive compatibility from layouts. The identifier's exact declaration, encoding and location remain protocol details.

**Later direction:** consider compatibility checking across the layouts of all ADTs involved, with a checksum for fast matching. The layout description, dependency coverage, comparison rules and checksum choice remain to be designed. This direction neither introduces general RTTI nor establishes cross-architecture portability by itself.

- Define total-length meaning, header encoding, occupied bytes versus reserved capacity, root location/type and dependency identification. Decide what is carried in the packet versus pinned in the connection context.
- On the inter-Actor AKCP/UDP path, partial bytes stay private until the complete region passes admission. A failed transfer publishes no root. Define region framing across bounded records, recovery of the next boundary, structural validation and disposal of partial storage. [Whole-region transfer](ActorChannels.md#regional-transport-over-akcp)
- Specify the layout/ABI agreement represented by the initial manual identifier, including byte order, field widths and alignment. Semantic/schema versions remain distinct from layout and ABI compatibility; builds on multiple architectures do not establish image compatibility.
- Decide mutation rights during construction, after sending and after reception. Whole-region relocation preserves valid relative layouts; arbitrary truncation or object movement does not follow from that property.

**Proposal to discuss:** construction → sealing → complete reception → validation/binding → application. The total binary length is confirmed; sealing and this exact state model remain proposals.

**Decision evidence:** annotated packet layout, split/combined input examples, an incompatible root/dependency example and a declared byte-order, width and alignment policy for the chosen peers.

<a id="dl-05"></a>
### DL-05 — Application, commit and retry

**Question:** What observable event means that a packet has “taken effect”?

**Assigned design responsibility (H-352):** [Actor-model design](GlobalVariablesDoneRight.md#actor-implementation-readiness) must design the language-level support applications use for outcomes, failure and recovery. The packet format and graph-transfer operator do not impose a database transaction protocol.

- Actor design must state sending/receiving, handler completion and failure boundaries. D-10-ACTOR-CHAN refines H-168: sending is fire-and-forget except for reported systemic communication faults likely to compromise subsequent sends. It supplies no reception guarantee, receipt or application-completion acknowledgement.
- Applications use the Actor facilities to define any response, retry, duplicate-handling or compensation protocol they need. Distinguish fully received, applied in memory and durably committed outcomes in that protocol.
- Snapshot/file operations supply the persistence boundary in DL-09; their failure behavior must be explicit before applications can rely on it. D-10-ACTOR-CHAN fixes one dedicated OS thread per Actor. Priority/fairness policy, supervision, exactly-once application protocols and cross-region transactions retain their separate scope.

**Decision evidence:** a small outcome table for failure before application, during application, after commit but before acknowledgment, and during retry. Select only the guarantees needed for the first business workflow.

<a id="dl-06"></a>
### DL-06 — Updates, visibility and history

**Confirmed responsibility (H-352):** importing different libraries selects different `<-` overload logic for data processing. DBMR does not impose a universal overwrite, immutable-version or tombstone policy. Overload resolution uses the existing module-world rules. An import does not mutate another module's methods.

Each library/application contract must state:

- Insertion/update/deletion behavior, visible records and statistics, retained history and any tombstone scheme.
- The relation between logical updates, allocation/reuse, event history and audit records. Allocation policy alone does not require recording reads or retaining every prior value.
- Writer/reader coordination, snapshot boundaries and index visibility using the selected Actor/persistence facilities.
- Which facts are authoritative, which derived structures can be rebuilt and which changes invalidate cached results or specializations.

These are contracts of the selected libraries and application, rather than one unresolved language-wide choice between overwrite and append.

**Decision evidence:** show the visible records, statistics and retained bytes after create → update → delete, including the same sequence across close/reopen.

<a id="dl-07"></a>
### DL-07 — Retrieval, statistics and indexes

**Question:** How does business code express queries, and what meaning, ownership and cost do their results have?

- Express lookup, traversal, filtering and aggregate operations through user-program libraries under H-352's extension direction. Dedicated query syntax is not selected; library contracts define their available operations and costs.
- Define result types, ordering where observable, visibility and errors. Decide whether results are borrowed views, iterators pinned to a snapshot, or independently owned response graphs.
- Specify index semantics, maintenance and rebuildability. Record when an index is merely an acceleration structure versus part of a required business constraint.
- Keep temporary query allocations distinct from permanent database growth; choose representative measurements before setting performance targets.

**Decision evidence:** lookup plus a filtered aggregate before/after updates and compaction, with explicit result lifetimes and a correct path when a rebuildable index is absent.

<a id="dl-08"></a>
### DL-08 — Identity, references and versions

**Question:** Which identities survive transport, independent region loading, compaction and definition changes?

DL-04's root-type compatibility identifier identifies a representation agreement, not a business entity or its location. Libraries/applications still define the logical keys used to find transferred or rebuilt data.

- Distinguish domain entity, graph node, type/method definition, region, physical location, execution and effect-occurrence identities. Decide which require persistent identifiers.
- Define efficient intra-region references and business protocols for relationships between independently managed regions. The protocol determines identity and version selection, missing targets and any access lifetimes.
- Decide how packets refer to existing entities when compaction moves them. Compare stable logical IDs and version-qualified business keys.
- Specify schema evolution and migration boundaries, plus how independent domain identities and mappings remain explicit. Type identity, schema revision and layout compatibility are separate questions.

**Proposal to discuss:** stable logical identity at externally retained boundaries, with compact relative references inside pinned regional layouts. The particular identifier, lookup structure and generation mechanism are open.

**Decision evidence:** independently reload two related regions, then compact one and resolve an earlier packet's target under the chosen version policy.

#### Shared ontology databases across domains

CoD aims to support collaboration across any number of domains. Each can develop its own language and [domain-specific database solutions (DSDS)](../docs/Glossary.md#dsds). For each business question, people and agents need to agree on which objects they mean, which relations and facts they share, and who can make each judgment. The mappings, their scope and the evidence for them are themselves knowledge that participants can maintain and reuse.

Consider an extension of the [facsimile catalog](https://github.com/e-wrks/cod-effects/blob/9cee318fc34a4e24ab77d4dc59debf4d20761803/papers/AlgebraicEffectsIsAllYouNeed.md#shared-ontology-packages-and-dbmr-databases). **Can we sell and ship a complete printed copy of edition E42 to this customer today?** The catalog identifies the work, the edition and its ordered sheet occurrences. In [catalog revision 17](CollectionsAndBuiltinContainers.md#first-interface-review-the-fulfillment-catalog), E42 calls for A, F, B, F. A physical copy has its own identity. Both occurrences of F must be present in that copy.

| Domain | What it needs to identify | Judgment it contributes |
| --- | --- | --- |
| Editorial | The edition, catalog revision and proofs for the required sheets | Which proofs are approved for this edition? |
| Printing | The approved proofs and the print run that produced this copy | Did the run use those proofs? |
| Fulfillment | The copy, its contents and the order | Is the copy complete and available for this order? |
| Sales | The product code on the order and the offer in effect at purchase | Which edition and format did we promise? |
| Distribution rights | The edition, format, destination and date of sale | Does the applicable grant cover this sale? |

The boundary depends on the question. A packing check needs the ordered occurrences and the copy. For this sale, the offer must connect the ordered product to the printed edition covered by the grant, and the copy must come from a run using the approved proofs. A grant for a digital edition alone would leave the sale of this printed copy unresolved. A cataloger can correct a sheet attribution without gaining authority to approve a proof or release an order.

**Build and maintain the shared knowledge.** An [ontology](../docs/Glossary.md#ontology) package can define a small vocabulary. An ontology database can use it to record billions of occurrences, relationships, aliases and assertions with their provenance. People and agents can correct the catalog, check the [published indexes](https://github.com/e-wrks/dsds/blob/29ef6ffdb15c6e23a9559c6db7903fd909c97d24/papers/DSDS.md#publish-the-access-paths-with-the-data) against the underlying facts, and [publish a new graph](../spec/Regions.md#publishing-a-private-graph). Each domain can adopt revision 18 on its own schedule. A reader using revision 17 can finish against that revision. Orders, reservations and approvals continue to change in their own databases under their own update rules.

**Use the published structure locally.** A local instance can [open and validate](../spec/Regions.md#dbmr-acquisition-modes) the selected read-only DBMR. Each opening has its own [owner](../docs/Glossary.md#owner). Where the typed interface exposes the graph, a program can follow the original edges directly. To find editions in which F occurs twice, a reader can traverse each edition's occurrences and count matches, even if the publisher supplied no query or reverse index for that question. With a reverse index it can start from F and group occurrences by edition. Both paths must preserve multiplicity.

Several independently published databases can contribute to one answer. Record the domain keys and revisions used, acquire read access to each graph and resolve each key within its own opening. [Direct edges stay within a region](GraphGrainedMemoryManagement.md#relationships-between-regions). Suppose a print run cites the second F at position 3 (counting from zero) in revision 17. Revision 18 moves that occurrence to the front. Resolve the reference against revision 17 or establish the correspondence before using revision 18. Sharing the vocabulary alone leaves the revision, and therefore the answer to a positional lookup, undetermined.

The goal is low overhead when using very large data sources locally. Direct traversal avoids rebuilding the graph for each reader, converting each record or making a remote call for each step. Measure opening and validation separately from repeated queries. Report the working set, storage I/O and number of occurrences visited for each access path. A scan still pays for the data it visits.

##### Trying a new ontology against production data

**Can we hold just the affected copies when a printer reports a damaged
sheet?** The stable branch serves orders today. Its DBMR may contain
years of catalog facts, relationships, assertions and evidence. The
development branch is an experiment. The team may revise it repeatedly
or drop it while production continues to use the stable system.

Suppose the printer identifies a defect on copy C7 at position 3 in
E42, revision 17. Positions 1 and 3 both use F and share the same approved
proof. A proposed model that attaches the defect to the proof would also
condemn the first F and every other copy using that proof. A count of
four sheets would still pass.

**Small-batch validation.** Does the proposed model preserve what the
inspector meant and let fulfillment make the right decision? For this
feature an agent writes an ordinary CoD migration entry and runs it on
demand. It
[selects the stable schema beside the edited worktree](CodProjectStructureAndPkgMgmt.md#keeping-production-and-experiments-in-one-build),
opens the selected stable revision readonly and builds a fresh candidate
DBMR. The agent explicitly maps the business values and graph edges.
Include C7, a fully inspected clear copy C8, and a copy C9 for
which the inspection record says only “F”. Include the proofs, run,
inspection records and source revisions needed to interpret them.

| Ask the printer and fulfillment team | Expected answer in the candidate |
| --- | --- |
| Where was the defect observed? | C7, revision 17, position 3. Both occurrences still refer to the approved proof. The report identifies its inspector and source. |
| Which copy does this report hold? | C7. C8 remains clear of this defect. Other release checks still apply. |
| Which F was inspected on C9? | Unresolved. Preserve the original assertion and ask for evidence before attributing it to a position. |

If the model cannot express these distinctions, change the experimental
schema, the query and the migration together. Rerun from the stable
revision. An earlier candidate may already have discarded the distinction
the next experiment needs. The agent maintains the mapping for this
experiment. No general automatic migration engine is required.

**Large-scale verification.** Once the answers make sense to the people
making the decision, run the same mapping over a full production
revision. Reconcile the source and destination by print run and copy.
Account for every source assertion and relationship, including
unresolved cases and any deliberate exclusions.
Compare the affected-copy index with a traversal of the facts. Follow
the reported occurrences back to their evidence, check [sharing and
cycles](GraphTransfer.md#moving-an-inspection-history) and reopen the
candidate under its intended schema. A plausible answer for C7 can
still hide a missing print run or an index that dropped repeated sheets.

Measure elapsed time, peak memory, temporary and final disk use, I/O
and the effect on live order lookups. Can the migration finish within
the available operating window while the stable service keeps working?
If it cannot, revise the experiment or abandon it. Even a
[successfully published candidate](ConstructionAndAcquisition.md#keeping-a-stable-database-in-service)
needs a separate decision before any domain adopts it.

#### Binding orders to inventory

A domain governs meaning, a region bounds storage and lifetime, and a process hosts an execution. One process can open several versions of a domain's model and facts in separate regions alongside another domain. Sharing a process supplies neither native-code isolation nor a transaction across those regions.

The retailer sells a product by the box; inventory counts individual units. Both counts are integers. To fill an order across these domains:

1. Select the product-to-SKU mapping and the packaging rule in force for this order. Check the types, units and conversion conditions. If the number of units per box is missing, report the gap to the authority for that rule rather than guessing.
2. Select the reservation contract. Check what counts as a refusal, what a timeout means, and which concurrency and retry guarantees the service supplies.
3. Check that the executor supports the required instructions and interpretations. A new order policy can use prepared operations. A new instruction to lock two warehouses together may require a changed vocabulary, generator and native executor before the program can run. [Execution preparation](AheadOfTimeExecutionPreparation.md#responsibilities-and-native-path)

One option is a separate integration region recording the selections, their scope and provenance without rewriting either domain. Retain enough information to find each image's roots, identity, domain, semantic level, model and format versions, and dependencies. Their placement in the graph, a header, index or manifest is open.

An order can store a product identity. An address or offset into the inventory region cannot serve as that identity. Resolve the key under the selected version, mapping, type or role and permissions. A loan can survive backing movement even when a native address cannot. Resolve the target against the current backing before access. Remapping, unloading, switching versions or replacing native code must respect live dependencies. [Relationships between regions](GraphGrainedMemoryManagement.md#relationships-between-regions) · [Graph edges and backing movement](../spec/Regions.md#graph-edges-and-backing-movement)

<a id="dl-09"></a>
### DL-09 — Compaction and backing-file publication

**Question:** Which retained semantic graph is rebuilt, and how does the new backing file become authoritative?

**Language support direction (H-352):** plan an operation that saves a region snapshot directly to a disk file, including replacement of an existing file. Applications decide and implement the business workflow around it. This is a required design work item, not an implemented API or a selected crash/durability guarantee.

- Applications and their libraries select roots, reachability and retention rules for current facts, history, tombstones, dependencies and live execution state. Retaining all history limits what compaction can discard.
- Reconstruct retained graphs using their transfer contracts, including library `<-` methods under DL-03. [Decision #198](NestedRegions.md) establishes [root-directed compaction](../spec/Transfer.md#root-directed-compaction) when transferring a region into a borrowed destination. It takes all actual roots together. Applications that want a different retention policy first establish the roots and edges they need. Ordinary relocation preserves offsets. [Direct publication](../spec/Regions.md#publishing-a-private-graph) trims the unused tail and keeps internal allocations.
- Applications choose when to rebuild and how active users or queued requests are coordinated, then invoke the snapshot/file facility. An exclusive maintenance boundary and online rebuilding are application strategies, neither mandated by this language direction.
- The snapshot operation still needs a precise capture/consistency, byte-range, error, replacement and durability contract. Applications use that contract to implement publication, reopening, recovery and old-file removal. File replacement alone does not supply a transaction or recovery protocol.

**Remaining language work:** specify the snapshot save/replace interface and its observable outcomes. Library graph transfer supplies reconstruction; the application supplies compaction scheduling, retention and publication policy.

**Decision evidence:** retained facts/identities and query results agree before/after rebuilding; discarded state no longer occupies the new payload; interrupted publication has the outcome promised by DL-05.

<a id="dl-10"></a>
### DL-10 — Program graphs, diagnostics and editing

**CoD¹ design direction.** The human and the agent work together as the [domain author](../docs/Glossary.md#domain-author). They write, maintain and run the HLVM interpreter and the programs that construct and revise its program DBMR. The interpreter source defines the meaning of the operations. The construction and editing source specifies which operations the graph uses and how they connect. The typed graph carries the complete business logic.

How can a person trace an operation on screen to its definition, change a rule with the agent and inspect the consequences before publication?

- The agent renders the graph as an [interactive 2D interface](SemanticEditing.md#interactive-review). The human can inspect examples, challenge a branch and confirm the revised behavior. Record every graph edit in the source of the program that constructs or revises the DBMR. Run that program to produce a private candidate.
- Export readable textual code from the graph for inspection only. It is neither compiler input nor an editing format. Preserve identity, sharing, cycles, bindings, imports, versions, comments and provenance across persistence and reload. Optional YAML conversions have a separate I/O contract.
- Derive the changes shown in both the text and the 2D view from the [structural difference](SemanticEditing.md#structural-diff) between graph revisions. Reuse the identities of checked definitions for previews, diagnostics, completion, hover and navigation. Distinguish screen positions and source locations from those identities.
- Specify a bounded first editing workflow, including version conflicts and failed checks. Decide what is needed for the first language milestone versus later IDE integration.

The native source prototype reports selected implementation contexts alongside ambiguous method candidates and identifies the selected procedure declaration when a function demands an effectful method. These are source/checker diagnostics, not an implemented semantic-graph IDE protocol.

**Decision evidence.** Persist and reopen a shared graph with imports. In the [reconciliation example](SemanticEditing.md#interactive-review), identify both users of a shared rule. Revise the editing program and run it on a private draft. Both views must show the same change to the shared target and both affected uses. Moving a card alone leaves the graph unchanged. Preview the results without writing to the live ledger. The current C++ clangd acceptance does not establish these future DSL capabilities.

#### Definition doclets

A library reader needs to know what the whole module offers before looking up one operation.
The [module doclet](../spec/Source.md#module-and-definition-doclets) belongs immediately before
the opening `default { ... }` group. That group distinguishes the module description from a
doclet on the first definition, even when the definition starts with `default export`.
See the [single-file library](NamespaceModules.md#a-single-file-module).

Place a definition doclet immediately before the definition, including its `export` or other
prefixes. The [source rules](../spec/Source.md#module-and-definition-doclets) attach it by
grammar position, including for a method overload, data constructor or named field. Comments
and blank lines may intervene. A semicolon breaks the association. A triple-quoted operand,
initializer or callable result remains a [runtime text literal](Utf8Strings.md#multiline-string-literals).

```cod
"""Checks whether a row contains a node. See AstSlot."""
export func occupied(slot:const AstSlot in O) -> bool ∀[const owner O] {
    case slot of { Occupied -> true; Vacant -> false }
}
```

Doclets have no evaluation, storage, checked effects or export identity. The language server in `e-wrks/cod-mate` retains the doclet’s source range and the documented declaration’s identity. A tooltip at a reference follows the resolved definition, including through renamed imports and re-exports. A call resolved to one overload shows that declaration’s documentation. Where an incomplete reference has multiple candidates, the IDE preserves the distinction between them.

The tooltip supports navigable links in its text. For a link on `AstSlot` in this example, the destination is the definition selected by that name in the **documented declaration’s** context. Opening the tooltip in another module cannot retarget the link to that module’s same-spelled type. An unresolved or ambiguous link keeps its text available. Rich markup, rendering and IDE protocol details belong to the tooling. Verify the feature from a reference site with a renamed import and a shadowing name. Verify separately that adding the doclet leaves compiler behavior unchanged and returning the same text still produces its bytes.

<a id="dl-11"></a>
### DL-11 — C/C++ and other runtimes

**Question:** What interoperability contract exposes useful operations while preserving regional and language semantics?

**Planning direction (H-352):** provide a service provider interface (SPI) through which third parties can extend intrinsics; other extension logic belongs in CoD user-program libraries. External C and C++ systems can integrate through CoD’s C native interface. The SPI is the intended extension path. Provider registration and loading remain open.

- Specify ownership of buffers/regions, borrowed-view lifetimes, allocation/deallocation symmetry, error results, calling threads and callbacks. Separate physical image compatibility from a function-call ABI.
- Decide which foreign values must be materialized and which runtime handles can be temporarily bound. Native heap pointers, callbacks and operating-system handles need an explicit execution-lifetime treatment.
- Define how providers expose typed intrinsic operations and how external runtimes construct/check packets, invoke methods, consume responses and bind effects while preserving language invariants. Provider selection must fit module-world visibility and function/procedure contracts; it does not imply mutable shared registries or dynamic code loading.

**Remaining interface work:** typed provider declarations, compiler/runtime integration, native argument/result and error conventions, owner/lifetime checking and provider version compatibility. The CoD-facing interface uses C. A provider can adapt its own implementation language behind that boundary. Handle representation and the need for a wrapper depend on the operation. No third-party intrinsic extension is claimed implemented here.

**Decision evidence:** trace one foreign-runtime caller through construction, application, result consumption and release, including an error and a rejected lifetime violation.

<a id="dl-12"></a>
### DL-12 — Initial scope and execution strategy

**Question:** What is the smallest language and runtime implementation that can demonstrate the selected semantics without making the host language their only definition?

- Keep source semantics and persistent program information independent of
  derived code. [Execution preparation](https://github.com/e-wrks/cod-seed/blob/main/design/ExecutionPreparation.md)
  explains H-143 and the H-144 and H-145 constraints on engineering work.
- Decide which typed representation, checking rules and handler interfaces are shared. Layout/validation facilities must follow one defined type contract; graph transfer/compaction algorithms remain library code under H-351/H-352, with no implicit compiler-generated universal traversal.
- Bound syntax, ADT/GADT features, effects, query primitives and FFI for an initial version. Distinguish deliberate omissions from restrictions that would prevent multi-domain integration or later type/kind work.
- H-106 separates complete dependency scanning/registration from entry-driven compilation of execution semantics. Top-level procedure declarations do not execute during scanning. H-495–H-498 orders once-incorporated initialization blocks statically, with static namespaces ready first and entry execution last.
- Keep program intent separate from native code and caches. H-96/H-102 specify demand-driven whole-program compilation, with the complete caller paths available and no independent module compilation. Collect required symbolic variables, check binding availability/types, then lay out direct access in each Actor's dynamic context on its dedicated OS thread. Concrete lowering, specialization and cache dependencies remain to be specified; this does not select machine-code JIT.

A persistent regional typed program core, general GADTs and a stable
interoperation ABI remain design work. See [the bootstrap and production
boundary](https://github.com/e-wrks/cod-seed/blob/main/design/BootstrapAndProduction.md) for delivery and engineering choices.

**Decision evidence:** a scoped feature list, one lowering/execution trace and a comparison criterion between reference behavior and the selected production handler.

<a id="dl-13"></a>
### DL-13 — Worked examples and readiness for development

**Question:** Which concrete example and acceptance boundaries make the first implementation worthwhile and reviewable?

**Selected first application for discussion:** steady recurrent SNN activation (planned steady-snn repository), supplied by the user in H-08 and maintained separately under H-11. Its model, resource planning and application decisions belong to that document set. Only explicitly selected reusable requirements enter the language topics here.

Candidate observations to agree during discussion:

1. A checked sum/product model and typed method express a selected application state transition, including a branch based on an input or computed result.
2. Framing, root resolution and entry invocation follow a stated protocol; incomplete or incompatible input cannot accidentally invoke the operation.
3. Packet, persistent and temporary data obey the chosen lifetime rules; references do not outlive their storage.
4. State visibility, statistics and any selected persistence/commit outcomes match the specified model, including its explicitly selected failure cases.
5. Rebuilding preserves retained identities, graph relationships and query results while removing the state the retention policy permits discarding.
6. One business program runs under reference and optimized interpretations, with the same defined semantics and explicitly bounded numerical differences where relevant. Persisting/reloading state is a separate acceptance item if included in the milestone.
7. Check that saving and reopening the graph preserves the behavior a foreign caller observes within the selected milestone.

This first local example is a possible intermediate milestone. [Checking two domains together](#checking-two-domains-together) is the smallest test of integration. The wider goal is to [combine knowledge across as many domains as the business question requires](#shared-ontology-databases-across-domains). When to introduce the second domain remains open.

**Development boundary:** H-96 explicitly places joint development in scope. The paired development plan (planned steady-snn repository) proposes a small symbol/call-path core followed by one complete incoming-gather frame. Record each implemented portion's explicit decisions, value derivation, invariants, interfaces, non-goals and acceptance criteria as a qualified contract. Unrelated open topics need not all be solved first, but the selected portion's dependencies and unresolved limits must be clear. Build and test authorization remains governed by repository rules.

#### Checking two domains together

Follow one order through the two independently maintained [order and inventory models](#binding-orders-to-inventory). These targets describe the platform design. Compiler coverage is tracked separately.

1. Check kinds, signatures and instruction connections. Reject invalid combinations. In the reference interpretation, distinguish acceptance, explicit refusal and service failure.
2. Open the two regions in one process. Select an explicit product mapping and packaging rule. Reject incompatible images or mappings. After reopening the graph, references to a shared conversion rule must still designate the same target. Separate orders retain their own inputs, state and reservation requests.
3. Use the native HLVM to run the same graph with a preview handler and an authorized live handler. Check each against its own contract. Reject missing capabilities. Fix the inputs, relevant mappings and replies when comparing request traces, results and failures with the reference interpretation.
4. Have a running service select domain models for composition, check their signatures at compilation and run the resulting image. Separately run a new graph of familiar instructions on the existing executor without recompilation.
5. Change the mapping through the source of the DBMR editing program. [Review the resulting graph](SemanticEditing.md#structural-diff) in both the textual and 2D views. Exercise competing edits from one base. A conflict must leave published versions intact.

For specialized machine code, the [research goal](ComprehendOnDemand.md#verification-triggers) is to run the verification rules before every execution, including reuse. Execution requires evidence that the code meets the business specification and constraints under the current conditions. Compare each applicable path with the business contract. At an external mapping boundary, check [which relationships survived a write](ComprehendOnDemand.md#ogm-save) separately from [the cost of repeated queries](ComprehendOnDemand.md#orm-query).

When evaluating cost, distinguish loading and validation, cold and warm queries, cross-domain binding, native dispatch, local rendering, incremental checking, publication and recovery. Include generation and compilation time, verification costs per run and actual reuse counts when comparing specialization with direct interpretation.

<a id="dl-14"></a>
### DL-14 — Symbols and dynamic call paths

**Confirmed:** module-defined symbols have strict identity, imported aliases retain it, and independent origins/versions remain distinct. A typed symbol declaration fixes the binding type; use requires a supplied value along the demanded call path. Reads use `@name`; bits/ownership transfer uses `effect @name <- value`, and object-reference rebinding uses `effect @name = value`, restoring on scope exit. Bits symbols reject the equals form; reference effects satisfy their declared owner contract: region-selector/group forms retain their resource constraints, while H-561's explicit owner-parameter form admits proved lexical and ordinary regional owners. Each installation preserves its selected target and actual owner through restoration/capture. Runtime handler definition activation snapshots required symbolic bindings; module method registration does not; `perform` temporarily installs them, `behave` retains current bindings. Demand-driven WPO checks required bindings over caller paths; missing values are compilation errors, not runtime fallback.

**Confirmed module practice:** H-242 vocabulary modules define typed symbols, types (primarily abstract, with some supporting ADTs) and their method collections, with comments explaining their meaning. Selecting the same resolved vocabulary establishes common identities across independent module-world copies; this does not create one shared mutable world. H-242 broadens H-105's earlier symbol-only idiom. The [two-world inventory](ModuleWorlds.md#vocabulary-modules-establish-shared-identities) records the identity role. The following using/import/mixin rules describe the confirmed prototype baseline whose detailed world interaction remains under architecture review: `using` preserves the selected source definition and callable implementation context. `import` retains its source body, non-callable lexical bindings and captures, selects the receiving module's ordinary callable implementation context, and permits extension under H-230/H-232. `mixin` redefines a source body in the receiving lexical/dynamic scopes under H-212. These definition and implementation choices are separate from `perform`/`behave`'s captured/current value choice. D-10 records the native subset and pending compound-selection boundaries. Under H-231/H-233, [selecting a private helper](#explicit-exports-and-private-module-resources) and publishing it for clients are separate choices.

**Confirmed module phases:** H-106/H-107 permit symbol/function definitions and bits globals initialized by literals or function calls, plus top-level `effect`/`perform`/`behave` expressions. Procedure definitions register during scanning; neither their definition semantics nor global initializers/top-level expressions execute during that scan. All entry dependencies are scanned/loaded before entry execution is compiled. Under H-495–H-498, static namespaces precede the fixed initialization sequence, dependency prefixes join that sequence as implicit blocks, and entry execution follows all initialization; source encounter does not override readiness.

**Confirmed immediate review:** every cross-module reference triggers module execution semantics (H-109). Its top-level scope remains alive until process exit (H-166); `using`/`import`/`mixin` retain H-110’s explicit selection of effective resources. Initialization completion is not resource destruction. Every `effect` yields void (H-288); object-reference rebinding uses `=`. A body-bearing effect installs its own anonymous family. `effect proc @p;` activates an existing lexical family explicitly.

**Implementation boundary:** the native subset checks typed bindings, demanded captures and bits-global initializers. Durable package/symbol identity encoding, general capture admissibility, scheduled initialization details and runtime layout/caching remain open; declaration-only cycles are permitted by H-492 but unimplemented in [SymbolicDynamicScope](SymbolicDynamicScope.md). The bounded implementation does not supply a persistent symbol ABI or independent module compilation.

**Origin/alias review:** H-112 requires explicit provenance and local aliases. H-113 excludes lexical symbolic variables and ordinary assignment. Selections resolve symbol names at compile time. The bare expression provides the selected identity at runtime. The symbolic value read accesses its active binding. H-115 permits a body alias map with matching-name defaults, now belonging to mixin under H-212. The prototype H-116 destination form uses `mixin "module" @source as @local`; its implicit installation requires migration under H-372/H-373. [D-10's relationship model](SymbolicDynamicScope.md#symbol-origins-aliases-and-dynamic-values) separates identity selection, handler definition activation and body translation. H-117 proposes `symbol from "module" @source as @local` and `with { @local as @source_role; }`, read as supplying a local symbol for the source body’s role. H-118 authorizes implementing these discussed forms. The target compiler must separate selection from explicit effect installation and resolve body aliases before runtime capture analysis; existing implicit-installation paths require migration. Broader mapping edge policies remain open; unsupported cases receive explicit diagnostics.

**Selection migration:** H-372/H-373 supersedes the implicit-installation portion of H-119/H-120’s using abbreviation. Selection/aliases and runtime installation must be separate; preserve same-identity aliases, explicit definition installation and once-only source initialization. The compiler’s current shorthand/destination paths remain implementation evidence pending coordinated migration, not the final stage contract. [D-10](SymbolicDynamicScope.md#source-selection-and-explicit-installation) identifies this boundary. Namespace and exact grammar choices remain DD-AOT-07 work.

**Entry installation.** The command entry’s selected symbolic procedure family supplies a default when initial TLS can satisfy its capture. An ineligible family remains selected and can be installed explicitly once its requirements are available. See [entry procedure family defaults](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults) and the [dependency-write boundary](AheadOfTimeExecutionPreparation.md#entry-installation-and-unused-dependency-code).

**Decision evidence:** alias/version separation, nested effects, both call modes, transitive `behave` dependencies, a reachable path missing a required binding, scan-time absence of effects/captures and an encounter order different from dependency scan order. No independent module compiler is presumed.

<a id="dl-15"></a>
### DL-15 — Callable definitions, expressions and storage

**Confirmed:** functions are lexically defined and use explicit inputs/outputs. H-184 permits procedures with ordinary lexical names or symbolic dynamic bindings; both may access effects. A named lexical procedure supports direct calls. A handler definition can call such a procedure by name. H-186/H-187 allows `proc @p(...) -> RT { ... }` to introduce the symbol and method; H-372 separates this compile-time registration from runtime installation. An effect with a body installs its written local method or [grouped installation](SymbolicDynamicScope.md#installing-a-local-family-with-several-methods) for dynamic calls. The keyword `proc` is optional in that form. `effect proc @p;` activates the selected family. A direct `@p(...)` call selects that family lexically and uses current dynamic bindings. A symbolic procedure signature uses `proc(T1, T2) -> RT`. H-189 gives direct lexical calls current dynamic bindings; symbolic perform alone replays captured values. Module initialization is the top-level dynamic scope. Symbol reads and writes are expressions, and `void` indicates a result with no meaningful value. User storage is stack or regions, with ordinary owners and region-backed dynamic resources as separate uses. H-180 reaffirms dynamic-value capture; shadowing preserves owners and does not release hidden regions. Physical references stay within their region. Business associations between regions follow H-157.

**Open:** family-view compatibility/representation, concrete-type evidence through abstract results, coverage closure, namespace/staging and diagnostic mechanisms in D-21; the first regional GADT construction contract and business protocols for logical relationships between regions retain their separate scope. A scope-local `effect` restores on exit under either call mode; `behave` does not make rebinding permanent. No `malloc` closure, raw stack reference capture or user-visible host address is inferred.

**Decision evidence:** lexical function lookup and dynamic handler selection, effect access rejected in functions, expression result typing, scope restoration, and capture/lifetime examples. H-98–H-104, D-10.

<a id="dl-16"></a>
### DL-16 — Language and SNN development together

H-96 establishes coordinated language and SNN development within qualified scopes. LanguageCoDesign (planned steady-snn repository) proposes application-driven increments; [current source support](SymbolicDynamicScope.md) is maintained separately. H-94’s target-owned two-frame pull bounds the application without fixing neuronal equations or training algorithms.

**Current increment:** H-221 authorizes ten hours of active language/runtime work, excluding waits, under the confirmed module, type, method and regional-access contracts. H-122/H-123 keeps SNN modeling and learning outside this scope. Ordinary overload resolution uses the caller’s selected implementation views. New unresolved policies remain queued for consolidated review under H-160. Application-shaped arithmetic fixtures validate programming facilities without becoming model equations.

The applications combine arithmetic on named units with caller-owned
allocation, borrowed traversal and repeated multi-module gathers.
H-139–H-141 motivate once-only incorporation after scanning and evaluation
on deep compositions. [Native preparation and body sharing](https://github.com/e-wrks/cod-seed/blob/main/design/ExecutionPreparation.md#sharing-native-bodies)

Numerical evaluation motivates functions with explicit inputs; dynamic frame context and ambient services motivate procedures. Functions may edit explicitly supplied memory. Each increment requires semantic examples and execution evidence before optimization or SNN learning success is claimed. The case catalog (planned steady-snn repository) specifies application-driven targets. Full catalog and neuronal acceptance remain separate.

<a id="immediate-increment-decisions"></a>
#### Immediate increment decisions

H-133–H-138, H-148–H-150 and H-153–H-155/H-158/H-159 resolve the following choices without requiring another lifetime mechanism or compound-unit algebra:

| ID | Decision | Current rule |
| --- | --- | --- |
| LI-01 | Result references from a function | H-133/H-197: returning an existing input-reachable reference retains its source-region lifetime. Mutation is allowed; returning a view cannot keep a locally released region alive. |
| LI-02 | UoM definition reuse | H-134: fresh definitions and one-shot using only; no UoM import. Select the intended UoMs and their associated conversions together. Partial selections exclude conversions involving omitted UoMs; repeated using does not extend the bundle. |
| LI-03 | Conversion during overload resolution | H-135: H-260/H-261 `amount:f64(m)` preserves unit identity while allowing lossless representation widening; `amount:f64(m*)` also permits selected unit conversions. This is a user-declared parameter policy, not a universal language restriction. |
| LI-04 | Conversion route selection | H-136: discover routes at compile time, choose a unique route automatically, warn about unresolved alternatives and allow warnings-as-errors. H-137/H-138: a direct conversion wins; otherwise use the declared indirect route, illustrated by `m* <- cm <- mm`. |
| LI-05 | Argument/conversion order | H-148: evaluate each argument once and finish its selected conversions before evaluating the next argument. An earlier failure prevents later argument effects. |
| LI-06 | Local value names | H-149: nested scopes may shadow outer locals; declarations within one scope must be unique. The initializer sees the outer value, and scope exit restores its visibility. Function parameters and loop bindings share their body’s declaration scope. |
| LI-07 | Reserved expression names | Reserve literal and control spellings that preclude lookup. The ten [ordinary names](SymbolicDynamicScope.md#ordinary-names-for-traversal-and-storage) use ordinary binding and dispatch. `touch @symbol` declares a symbolic dependency. |
| LI-08 | Intrinsic/operator overloads | H-153–H-155: reserve ordinary keyword names and allow parenthesized operation methods of either callable kind. H-158: intrinsics use compiler-internal representation, separate from CoD symbols. H-159: a selected procedural operation uses current bindings, like `behave`. UoM conversions remain pure. |

The run develops structured product values, named UoMs with these selection/conversion rules, Julia-style argument-type methods and parenthesized operator names, bounded numerical iteration, static SoA regional arrays and owner-tracked explicit-memory traversal. Regional references preserve lifetime and relocation. A first-field self-reference stores the enclosing object’s positive offset. [Local value shadowing](SymbolicDynamicScope.md#local-value-shadowing) follows H-149; symbolic writes still require `effect`. Compound-unit algebra, general GADT machinery, custom operator precedence and cross-region representation remain separate increments. H-161 reserves primary module-form words against ordinary declarations and aliases. H-162 selects the distinct `(=)` family; the [current indexed assignment signature](CollectionsAndBuiltinContainers.md#multidimensional-subscript-overloads) is `([]=)(array, value, index)` while preserving nominal container/index types. Field writes use `record.field <- value` or `record.field = target` according to the destination. General computed field selectors remain open. The completed H-147 work period and H-160 review retain their historical scopes. No new SNN dynamics or learning rule enters this work.

Validation uses CoD language/runtime component checks and arithmetic fixtures: strict versus convertible parameters, using-bundle selection, route preference/warnings, structured index conversion, rejected domain mismatches, nested alias-sensitive reads and writes, returned input references, and repeated numerical gather/A-B execution. Existing numeric failure behavior supplies a reference for invalid arithmetic; no new exception/recovery framework is required. Source-only compilation uses the repository's active build tree and normal build command; build configuration and toolchains remain unchanged.
