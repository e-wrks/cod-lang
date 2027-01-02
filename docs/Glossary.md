# CoD glossary

## General context

Use this glossary to identify a term or source form. Follow the section links for rules, rationale and examples. The [specification](../spec/README.md) describes the working language. Each [release](https://github.com/e-wrks/cod-lang/releases) fixes its own contract.

| Topic | Entries |
| --- | --- |
| Language and platform | [CoD and tools](#project-and-tools) · [CoD¹, CoD², CoD³](#design-stages) · [律言 (Lv)](#lv) · [太乙 (sameness)](#taiyi) · [易 (change)](#change) · [功用律 (functional predication)](#functional-predication) · [Domain author](#domain-author) · [Program graph](#program-graph) · [DCG](#dcg) · [DBMR](#dbmr) · [HLVM](#hlvm) · [DSDS](#dsds) · [Ontology](#ontology) |
| Names and types | [Modules and identity](#modules-and-identity) · [Type families](#type-family) · [Method families](#method-family) · [Conformance](#nominal-conformance) · [`knowhow`](#knowhow) · [Generic checks](#generic-calls-and-implementations) |
| Storage | [Regions](#regions-and-graphs) · [Owner](#owner) · [`ptr_bits`](#graph-pointer-width) · [`val`, `ref`, `ptr`, `const`](#val-ref-ptr-and-const) · [`view`](#lexical-record) |
| Operations | [Aliasing](#three-kinds-of-aliasing) · [Transfer and rebinding](#transfer-and-rebinding) · [Construction and reuse](#construction-and-reuse) · [Method selection and dispatch](#from-a-name-to-a-call) · [Type-qualified methods](#type-qualified-method) · [Fixity](#fixity) |
| Calls | [Kinds](#functions-and-procedures) · [Owned callable](#owned-callable) · [Function](#function-value) · [Functor value](#functor-value) · [`action`](#action) · [Cap and capability](#capability) · [`here` by position](#here) · [Effect symbols](#effect-symbol) · [`perform` and `behave`](#handler) · [Far exit](#dynamically-supplied-far-exit) |
| Control | [Return destinations](#full-scope-and-return-destination) · [Generators](#offer-receiving-header-and-feedback) · [Loops](#conditional-loop) · [Results](#result-and-reception) · [Cleanup](#cleanup-and-completion) · [Failures](#checked-exceptions-unchecked-errors-and-deferred-failures) |
| Data and execution | [Numbers and collections](#numbers-and-collections) · [Text](#text-and-rendering) · [Brands](#nominal-brands-opaque-brands-and-synonyms) · [Hashable](#hashable) · [Iteration](#iterator) · [Concurrency](#concurrency) · [Native interfaces](#native-interfaces-and-representation) |
| Further reference | [Worked examples](#user-context) · [Compilers](#compiler-stages-and-profiles) · [Binders and equations](#binders-and-equations) · [Reduction and equality](#reduction-and-equality) · [Compiler terminology](#design-and-implementation-context) |

### Project and tools

**CoD** is the language. Lowercase **`cod`** is its host compile-and-run command.

| Planned command | Purpose |
| --- | --- |
| `cod` (Compile on Demand) | Compile and run an entry immediately on the current host. Leave no user executable. |
| `cfe` (Compile for Ever) | Build and save an optimized executable for the host or a supported cross target. There is no `--run` mode. |
| `codp` | Manage packages. |
| `ffe` (Format For Ever) | Format a [whole CoD document](IdiomaticsGuideline.md#formatting-a-whole-document). |
| `codup` | Install the toolchain and target components. |

[Toolchain repositories](../README.md#compiler-repositories) · [Compiler stages](#compiler-stages-and-profiles) · [Compilation and execution targets](../design/AheadOfTimeExecutionPreparation.md)

#### Design stages

The superscripts mark [three stages toward one goal](../design/Manifesto.md#cod-stages): a traceable path from business intent to native execution and back. They do not count compiler passes or identify [language releases](https://github.com/e-wrks/cod-lang/releases). The same business system, including its participants, remains in operation as the versions and number of deployed software instances evolve.

| Term | Scope |
| --- | --- |
| [CoD¹](../design/ComprehendOnDemand.md#cod-1) | Language and platform design for human–agent authorship, interactive review and direct execution of typed program graphs. |
| [CoD² · Comprehend on Demand](../design/ComprehendOnDemand.md#cod-2) | Research into deriving a CoD¹ implementation from formal intent, [explaining it with proofs](../design/ComprehendOnDemand.md#cod-2-proofs) and using [Lv](#lv) to express and execute [rules that trigger verification](../design/ComprehendOnDemand.md#verification-triggers). |
| [CoD³ · Compile on Demand](../design/ComprehendOnDemand.md#cod-3) | Research into compiling a verified implementation on demand. Before every run, specialized code must be shown to satisfy the business specification and constraints under the current conditions. During execution, the program should recognize when no functional predication covers the next decision. The goal is to [suspend and resume at that decision](../design/ComprehendOnDemand.md#resume-after-review) once the authors supply the missing rules in CoD² and the checks for resumption succeed. |

<a id="lv"></a>

#### 律言

**[Lv](../design/SamenessAndConsensus.md#lv)** (律言) is the formal business modeling language under study for CoD². The name pairs 律, from [功用律](#functional-predication), with 言, to put into words. “Handover” names [a change](#change). “Whoever takes over the case becomes responsible for investigating it” states one consequence that the participants can examine, challenge and revise.

<a id="change"></a>

#### 易

In [CoD² research](../design/SamenessAndConsensus.md#change), **易** means **change** and concerns *the act*. Handing a case over to the next shift is itself a change. The payment notices can stay exactly as they were while responsibility passes to another person.

Suppose a store sends reminders only to the investigator. The name on a reminder gives a **proxy measurement** of who bears responsibility. A [functional predication](#functional-predication) can express the **causal expectation** even if nobody sends a reminder. With all else held fixed, a reminder should go to Lin if Lin takes over and to the day shift otherwise.

*Interaction potential* explains the scope of a change. Who can interact, under what conditions, and what could follow? The next shift may be able to request a review even if nobody ever does. Lv treats a change as a first-class object. Domain authors can name it, refer to it in several claims and ask for proof that a new implementation preserves its effects.

[Reviewing, correcting and extending the system’s definition](../design/SamenessAndConsensus.md#human-review) are themselves changes. They matter as much as deriving and checking consequences of the current definition.

<a id="taiyi"></a>

#### 太乙

**[太乙](../design/SamenessAndConsensus.md#taiyi)** means **sameness** and concerns both *who* and *what*. **Sameness identification** (同一性认定) is the human capacity to recognize, in the context of the whole activity, when different descriptions refer to the same person, object or event. For example, do “the person who signed” and “the person who took over the case” refer to the same person? A signature alone cannot settle this if one person can sign for another. The same question arises for objects. Is the notice the reviewer retrieved the very one Lin received at handover? Even after identifying both notices, the parties may disagree about whether they record the same payment.

What counts as one handover depends on the [level of description](../design/SamenessAndConsensus.md#sameness-levels). At the **inventory level**, do two entries record the same handover? At the **rule level**, do the procedures, rights and responsibilities at two stores amount to the same handover practice? At the **design level**, do both shifts share a single set of handover rules? Who may amend it, on what authority, and which shifts does an amendment bind?

A [role](../design/SamenessAndConsensus.md#roles) represents people in full agreement within the scope under discussion. A [sameness expression](../design/SamenessAndConsensus.md#sameness-expression) connects all relevant [functional predications](#functional-predication) and records where the participating roles agree or disagree.

<a id="functional-predication"></a>

#### 功用律

**[功用律](../design/SamenessAndConsensus.md#functional-predication)** means **functional predication**. In Lv, it is the linguistic form for describing *who or what* (太乙) and *the act* (易). Domain authors express their modeling claims, shared expectations and anticipated disagreements as functional predications. Together these form a corpus for computer-assisted reasoning. Authors can check the modeled system against stated expectations, uncover unexpected disagreements and compare compromises that could resolve them.

For example, one predication says whoever takes over a case becomes responsible for investigating it. Another gives the investigator permission to inspect the original notices. Once the parties identify Lin as the person who took over the case, those two predications establish Lin’s right to inspect its notices.

The [three proposed levels of description](../design/SamenessAndConsensus.md#stratification) use the same relation twice. **Design-level artifacts** describe the collective behavior of **rule-level artifacts**. Rule-level artifacts in turn describe the collective behavior of **inventory-level artifacts**. For example, a design-level claim can explain how three rules together give someone who signs for a colleague access to the original notices.

In the [proposed Lv architecture](../design/SamenessAndConsensus.md#lv-artifacts), all declarations in the data definition language (DDL) belong in design-level `.lv` files. They define the node types, parameters and permitted connections of the rule graph as well as the structure of inventory records. **The same graph serves as data and as a program.** At the design level, the rule manipulation language (RML) lets authors inspect and revise it as data. At the rule level, a compatible [HLVM](#hlvm) directly interprets the graph stored in the [DBMR](#dbmr) image of the appliance. The graph’s data manipulation language (DML) operations act on inventory data, also in DBMR format.

[Holism](../design/SamenessAndConsensus.md#holism) concerns how all relevant predications together define each concept. CoD² draws a modeling requirement from [Morin’s hologrammatic principle](../design/SamenessAndConsensus.md#hologrammatic-principle). Each role must share the vast majority of predications across the system. Failure to achieve that degree of sharing is a modeling error.

[Definitions remain open](../design/SamenessAndConsensus.md#open-definitions). Every role can contribute to every concept, including by disputing which conditions matter. The first author has no exclusive say over later contributions. Agreement on a definition today leaves every role free to challenge it tomorrow. Adopting a rule for use requires its own authority.

Lv has no point at which a concept’s definition becomes final. A concept fulfills its purpose through [individual uses](../design/LvDenotation.md#uses). Two shifts can use “the same payment” to state what the next shift must investigate, then finish handing over the case while the answer remains in dispute.

#### Domain author

The **domain author** (领域作者) is the human and the agent working together. From CoD¹ onward they write, maintain and run two kinds of programs. The [HLVM](#hlvm) interpreter source defines what domain operations mean. The source of the programs that build and revise the [program DBMR](#dbmr) specifies which operations to use and how to connect them.

The agent renders the [program graph](#program-graph) as an interactive 2D interface. The human tries cases, requests revisions and confirms the meaning of the reviewed version. Confirmation is distinct from checking a proof, authorizing publication or executing a live operation.

Using a system does not require authoring its programs. A clerk can flag a single discrepancy without knowing how the system calculated it. When the clerk and agent define how to handle future discrepancies, they are authoring a domain program together.

[The till example](../design/Manifesto.md#cod-stages) · [Learning to author a rule](KnowYourJobDeeper.md#everyday-programming) · [Reviewing a change to a shared rule](../design/SemanticEditing.md#interactive-review)

### Modules and identity

#### Package, namespace and module

A **package** is a unit of dependency resolution. A canonical repository URL and stable branch identify a Git package. Each bundled package has its own stable key. Both have a [package UUID](../spec/Modules.md#stable-uuid-derivation). A **namespace** groups modules and nested namespaces. A **module** has declarations, imports and exports. Its [module world](#module-world-and-tls-world) determines availability. A module has no identity of its own.

A **module doclet** is the triple-quoted documentation before a module’s opening
`default { ... }` group. A **definition doclet** documents the following named definition.
[Doclet attachment](../spec/Source.md#module-and-definition-doclets)

A **command entry** is the selected `__main__.cod`. Running `dispatch` starts
`dispatch/__main__.cod` with its dependencies. Selecting `"dispatch"` as a
library reaches `dispatch/__modu__.cod`. A namespace can have either file,
both or neither. An entry cannot be selected or re-exported as a library.

[Package identity](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies) · [Module selection](../spec/Modules.md#selecting-a-module) · [Entry files](../spec/Modules.md#project-roots-and-entry-files)

#### Intrinsic, builtin and bundled

An **intrinsic** is a mechanism whose meaning the language, compiler or runtime establishes. Direct iteration over a builtin array is one example.

A **builtin** facility supplies an identity or contract required by an intrinsic, or requires privileged integration with one. Builtin facilities are irreplaceable. A **bundled package** is a replaceable ordinary package supplied by the toolchain. The categories are mutually exclusive. Shipping with the compiler or being written in CoD does not decide the classification.

A **community package** is an independently distributed ordinary package. Like a bundled package it may use public builtin operations, with the same permissions. For example, a community vector can implement the builtin `Iterable[T]` contract. Replacing a collection cannot change the meaning of a loop over an array.

[Intrinsic dependencies](../spec/BuiltinModules.md#intrinsic-dependencies) · [Bundled packages](../spec/Modules.md#bundled-package-identities)

#### Package replacement

A **direct dependency** is a package selected by the top-level project itself. A **transitive dependency** is reached through another dependency. One package can be reached both ways. A module selection inside source code does not establish direct dependency status.

**Package replacement** is an explicit substitution for a whole package, declared in the provider's project manifest and activated by direct selection of that provider. Both Billing and Reports can use the same replacement dictionary. **Implicit shadowing** would let one package hide another just by providing the same module path. Such competing providers conflict. Lexical shadowing of a local name is a separate matter.

[Resolution and conflicts](../spec/Modules.md#package-replacement) · [Worked selections](../design/CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports)

#### Dependency alias

A **dependency alias** selects a package for module lookup. A **rename** (`X as Y`) gives a selected declaration a different spelling while preserving its identity.

[Branch selection](../spec/Modules.md#dependency-aliases-for-coexisting-branches) · [Public selectors](../spec/Modules.md#public-selectors)

#### Declaration identity

A [**declaration identity**](../spec/Modules.md#declaration-identities) distinguishes an independently defined entity from every other one. The compiler represents it with a [**UUID**](../spec/libraries/UUID.md) (universally unique identifier). The [**defining key**](../spec/Modules.md#stable-uuid-derivation) records the declaration’s origin, kind and name within its scope. For a top-level type it combines the package UUID, the type tag, the original package-relative filename and the original name. Compare nominal types by their type UUIDs alone. A method definition also distinguishes the overload it contributes. A selection alias preserves the key. A rename of the original declaration changes it. Recreating the same key restores the UUID.

A [**layout checksum**](../spec/Regions.md#layout-checksums) records the physical representation a reader expects. The same declaration can have different layouts across builds. Separately check the identity, the layout and the integrity of the stored bytes.

#### Module world and TLS world

| Term | Meaning |
| --- | --- |
| **Module world** | The identities, types, callable contracts and methods visible in one module’s interpretation. |
| **TLS world** | The typed dynamic bindings currently active in a thread’s thread-local storage (TLS). |
| **Fused world** | The [prepared composition](../design/CoDIR.md#from-module-worlds-to-execution) for one selected program. It preserves the interpretations required by its reachable bodies. |

Ask which declaration a UUID identifies, then ask **via which path** that declaration is available to the caller and with which permissions. Two worlds can see the same type with different methods. [The parcel counterexample](../design/ModuleWorlds.md#global-registration-anti-pattern) shows why a UUID alone cannot answer the second question.

[The two worlds](../design/ModuleWorlds.md#the-two-sets-of-entities) · [Visibility and family identity](../spec/Modules.md#visibility-and-family-identity) · [Active bindings](../spec/Calls.md#incoming-bindings-and-checked-departures)

#### Vocabulary module

A **vocabulary module** declares shared identities. Repeated selections of a declaration preserve its identity. Independent declarations can have the same spelling. A **mixin** takes effect in its importing module and can import shared identities.

[Shared identities](../design/ModuleWorlds.md#vocabulary-modules-establish-shared-identities)

### Types and families

#### Algebraic data type

An **algebraic data type** (ADT) describes a **product** of coexisting fields or a **sum** of alternatives. An instance of a sum holds one alternative at a time. A **data constructor** selects an alternative in construction and identifies it in a pattern.

[Nominal declarations](../spec/Storage.md#nominal-declarations-and-construction) · [Named sums](../design/DomainLanguageDesign.md#named-sum-constructors) · [Case patterns](../spec/Source.md#case-heads-and-control)

#### Typed enum

An **enum** names a closed set of values with fixed-width integer codes and no payload. The integer type is its **backing type**. Two names in one enum can denote the same **member**. Members of separately declared enums have distinct types even if the backing types and codes match.

[Enum values and aliases](../spec/Source.md#typed-enum-domains) · [Expected members](../spec/Source.md#expected-enum-members)

#### Type family

| Expression | Meaning |
| --- | --- |
| `data deque[T]` | Declares the **type family** `deque`. |
| `deque[T]` in a generic method | A **type application**. Its argument can still be a parameter. |
| `deque[UInt64]` | A concrete **member type** of the family. |
| `make deque[UInt64]()` | Constructs an **instance** of that member type. |

The defining family and the ordered canonical arguments determine member identity. This includes the element mode if the family declares one. In kind terminology, `deque` takes one type and produces a type, written `Type → Type`.

[Values and member types](../spec/Storage.md#values-and-member-types) · [Type families and member types](../design/DomainLanguageDesign.md#type-families-and-member-types)

#### Type literal

A **type literal** supplies the identity of a type as an ordinary operand. `CopyReference` in `rule_name(CopyReference)` supplies the single value of `Type[CopyReference]`. An instance of `CopyReference` would be a different argument.

[Type literals](../spec/Source.md#type-literals) · [Type-qualified methods](../spec/Calls.md#type-qualified-methods)

#### Type family specialization

A **specialization** supplies fields, constructors or methods for a narrower pattern of family arguments. A pattern can constrain element modes or a callable kind.

[Specialization](../spec/Storage.md#type-family-specializations-and-callable-kind) · [Member type inference](../spec/Storage.md#member-type-inference-in-make-by-ctor)

#### Method family

A **method family** groups callable methods under one [declaration identity](#declaration-identity). The family UUID identifies the family as a whole. Each method definition has its own identity. Its visible methods are the candidates for [overload resolution](#from-a-name-to-a-call). An **overload** contributes a distinct signature.

A [procedure symbol](#effect-symbol) names a lexical family. The symbol UUID identifies the typed binding. The [derived family UUID](../spec/Modules.md#stable-uuid-derivation) identifies the family even before a method exists. The [selector](../spec/Modules.md#publishing-a-symbol-and-its-family) `export symbol @quote` exposes the typed symbol alone. `export proc @quote` also exposes the family.

In a [method error](../spec/Modules.md#method-identities-in-error-reports), the two module-qualified names locate the use and the original declaration. The UUID identifies the family or the particular method definition that the error concerns.

In a knowhow, the [required signatures of a shared family](../spec/Calls.md#required-overloads-of-a-shared-family) state the minimum set of calls an implementation must support. The family can supply further overloads. A caller relying only on the knowhow has evidence for the required subset.

For a named instance member, the declaring type is part of the family identity. `Counted.size` and `Measured.size` can require the same operation independently. A single `Tray.size` method can satisfy both. [Named instance calls](../spec/Calls.md#named-instance-calls)

A [**knowhow operation**](../spec/Calls.md#knowhow-operation-identity-and-calls) is a receiverless method family declared by a head or explicitly shared with another head or a free family. A **declaring head** introduces a separate family for each fresh operation. `ByWeight::cmp` and `ByVolume::cmp` have distinct family UUIDs. A **short name** such as `cmp` can denote `ByWeight::cmp`. The bare syntax of a call leaves the family’s identity intact.

[Family identity](../spec/Modules.md#visibility-and-family-identity) · [Callable selection](../spec/Calls.md#callable-selection-and-storage)

#### Nominal conformance

An **abstract type** names an interface. A **concrete data type** supplies a representation. **Nominal conformance** (`T <: I`) is a declared relationship visible in the selected type view. A nominal brand derives visible conformances from its backing. A matching method alone can satisfy a direct call. The constraint also requires the declared relationship.

An **adapter** can publish conformance and implementing members for an existing type under the applicable extension permissions.

[Named library capabilities](../spec/Storage.md#named-library-capabilities) · [Publishing an adapter](../spec/libraries/String.md#publishing-and-migrating-a-renderer)

#### Capability

A [**cap**](../spec/Calls.md#cap-declarations-and-parameters) is a nominal declaration that establishes an **incoming environment ceiling** for actions declared under it. Its **capability** is the set of effect symbols those actions may require at invocation. Individual actions may need fewer symbols. Distinct caps can have identical capabilities.

A cap has no instances or storage. It installs no handler and grants no allocation authority or target access.

A **free symbol** is declared independently of a cap. A **member symbol** has one defining cap. A direct member is private to its module unless its declaration carries `export`. A cap can include either kind by `using` the existing symbol. An `extends` edge also establishes nominal ancestry. Both preserve the defining identity and visibility. Private requirements remain in the capability even when absent from the public member table. For a procedure member, distinguish publication of the typed symbol from publication of its lexical family. Extending that family from another module requires an explicit import naming the published family. [Member selection](../spec/Modules.md#selecting-cap-members) · [Inheritance](../spec/Calls.md#inheriting-knowhow-implementations-through-caps)

**Knowhow evidence** or **operation evidence** establishes the operations promised at a particular use. `with TextParser` asserts a declared cap. `with Parser[TextParser]` additionally requires evidence for that application and its mandatory prerequisites. The same effect-free receiver can be presented under two caps. An empty set of actual effects cannot determine how choice treats false.

In `action[-> A] with M in G`, M names a cap, A the invocation result and G the receiver's actual owner. A generic helper can change A and the receiver while preserving M. `cap M` declares the parameter. Both `M::action` and `with M` refer to an existing cap or cap parameter. A knowhow can also take ordinary type parameters, as in `CrossComparable[A,B]`.

[Action contract](../spec/Calls.md#capability-contracts-for-actions) · [Sequencing and choice](../spec/libraries/Monad.md#capabilities-for-composition)

#### `knowhow`

A **`knowhow`** names a constraint and declares or shares required operations. An **implementation block** supplies them for particular arguments, possibly under further constraints. A head may bind cap parameters as well as type parameters. Selection depends on the visible [module world](#module-world-and-tls-world).

A [**knowhow relation**](../spec/Calls.md#knowhow-relations) states how a demand for the left head uses the right head. A **constraint reduction** (`reduces to`) redirects every matching demand before ordinary selection and maps its operations. A **fallback implementation** or **derivation** (`defaults via`) supplies its own bodies using one prerequisite only when no ordinary implementation applies. An ambiguity or a failure of the selected implementation ends the search. A [nominal brand](#nominal-brands-opaque-brands-and-synonyms) can inherit ordinary implementations, which take priority over that fallback.

[Contracts](../spec/Calls.md#knowhow-constraints-and-free-operations) · [Implementation selection](../spec/Modules.md#selecting-knowhow-implementations) · [Comparison example](IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types)

#### Generic calls and implementations

A [generic declaration clause](../spec/Calls.md#declaration-and-call-clauses) such as `∀[T]` (also written `forall [T]`) introduces parameters and can state requirements. A **call clause** such as `where [UInt64]` supplies explicit arguments. In `identity(42) where [UInt64]`, the caller supplies UInt64 for T. Inference can fill omitted slots. Keep the brackets of type family and knowhow applications with their heads.

Consider [`compare_pair(shipping.parcel, warehouse.limit)`](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Both.cod#L27). The [helper](https://github.com/e-wrks/cod-seed/blob/7bc0ded/workloads/level-3/scoped-unification/Infer.cod) calls `relation(a,b)`, a selected spelling of `cross_cmp`. A [name/identity alias](#three-kinds-of-aliasing) preserves the operation's identity. These questions can arise together.

| Judgment | Question for this caller |
| --- | --- |
| **Generic instantiation** | Which arguments specialize the declaration? Here A and B become Parcel and Limit. U and V become the actual owners of the two inputs. Explicit and inferred arguments can give the same signature. |
| **Argument compatibility** | Can each actual supply the required input with its specified access, owner and lifetime? A readonly loan can serve a reader even when the caller may write. |
| **Constraint resolution** or **knowhow resolution** | What supplies `CrossComparable[Parcel,Limit]` in this interpretation? |
| **Implementation checking** | Can the proposed operation serve every call the requirement permits, including two different owners? |
| [**Overload resolution**](#from-a-name-to-a-call) | Which methods in the effective family apply, and does one win under the preference rules? |

These questions describe obligations. Their order here prescribes no compiler algorithm. [Call clauses](../spec/Calls.md#declaration-and-call-clauses) · [Argument binding](../spec/Calls.md#argument-binding-and-defaults) · [Binders and equations](#binders-and-equations)

#### Bottom type

The **bottom type** (`⊥`) has no values. An invocation returning `⊥` has no normal successor. A `void` invocation can complete normally without delivering a value.

[Result rules](../spec/ResultsAndCleanup.md#establishing-a-callable-result) · [Bottom result](../design/CallableResultInference.md#the-bottom-result)

### Regions and graphs

#### Region and root

A **region** provides storage for a graph of objects with a common lifetime. A **root** is a named field providing entry to a structural region’s graph. An ordinary stored reference stays within its actual region.

An **embedded region** occupies an aligned, immutable extent in its immediate parent. It has its own roots, pointer width and offset origin. A **borrowed region field** selects such a child without carrying ownership. All levels of [nested regions](../spec/Regions.md#nested-regions) share the outermost region's lifetime and single release obligation.

[Graph edges](../spec/Regions.md#graph-edges-and-backing-movement) · [Root access](../spec/Regions.md#root-access-and-owner-roles)

#### Owner

An **actual owner** is the particular scope, region or other owning resource that determines a target’s lifetime. An **owner role** such as `O` in `ref x:T in O` names an owner in a signature. Repeated uses of a role require the same actual owner. Distinct roles can select the same owner.

**Allocation authority** permits placing new storage under an owner. Target access and responsibility for release are separate permissions and obligations.

[Owner roles](../spec/Regions.md#root-access-and-owner-roles) · [Allocation authority](../spec/Storage.md#owner-qualified-construction) · [Owner constness and allocation](../design/RegionalOwnership.md#owner-constness-and-allocation) · [Lexical owner](#in-here) · [Native handles](../spec/NativeInterop.md#native-handles)

#### Existential owner binder

In `-> [const owner N within (X,Y)] ref const Tree in N`, N is an **existential owner binder**. A successful return establishes one actual owner for N. The **owner set** consists of the possible actual owners denoted by X and Y. The **owner set bound** `within (X,Y)` requires the selected owner to belong to that set. Two calls with the same bound can deliver loans from different owners.

A **virtual owner** introduced on reception names the selected actual owner even when the caller knows only its bound. Its identity stays fixed for the lifetime of that binding. A test such as `N1 is N2` can establish that two bindings denote the same actual owner on a particular path.

The binder’s position on a [returned reader](../spec/ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader) determines when the owner is established. A binder outside a returned action opens once when receiving that action. A binder inside its invocation result opens on each success.

[Result contract](../spec/ResultsAndCleanup.md#bounded-existential-owners) · [Owner identity tests](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner)

#### Owner set parameter

In `∃[owner set S] proc`, the **owner set parameter** S names a finite, nonempty set of possible actual owners. The prefix qualifies the operation. Omitting `∃` preserves the meaning. To **collect** S, take the union of the published bounds of the input readers whose results directly say `within S`. An exact owner contributes a singleton. The caller has no argument slot for S. In `-> [const owner N within S] ref const Tree in N`, one successful delivery selects one actual owner N in that set. Two deliveries can select different owners.

An ordered pack of owner declarations would preserve binder positions, labels and per-role permissions. A set bound ignores order and repeated identities and confers no access or allocation authority. [Generic matching](../spec/Calls.md#owner-set-parameters) · [Existential owner binder](#existential-owner-binder)

#### Structural and nominal regions

A **structural region** matches a required set of roots and may supply others. An opaque **nominal region** (`region type`) matches by declared identity and exposes operations in place of CoD roots.

An **owner root requirement** names a root needed at placement. A **root binding** records the selection for that instance. Later root rebinding preserves the instance’s original selection.

[Structural regions](../design/GraphGrainedMemoryManagement.md#structural-region-definitions-and-variable-storage) · [Nominal regions](../design/GraphGrainedMemoryManagement.md#opaque-nominal-region-types) · [Root binding](../design/RegionalOwnership.md#owner-root-binding-at-placement)

#### DCG

A **directed graph admitting cycles** (DCG) permits shared targets and cycles. A particular graph may be acyclic.

[Shared rule](../design/SemanticEditing.md#interactive-review) · [Stored edges](../spec/Regions.md#graph-edges-and-backing-movement)

#### Program graph

In CoD¹ a typed **program graph** carries the complete business logic. A compatible [HLVM](#hlvm) executes the graph in its domain vocabulary. Both the interactive view and **readable textual code** (可阅读文本代码) are derived from the same graph revision. The exported text is read-only. All graph edits are written in the source of the programs that construct or revise the DBMR. The HLVM interpreter source defines what the instructions mean.

[Program and execution](../design/ComprehendOnDemand.md#program-execution) · [Structural differences and their presentation](../design/SemanticEditing.md#structural-diff)

#### Regional GADT

A **generalized algebraic data type** (GADT) can constrain the result type of each constructor. In CoD’s platform design, a **regional GADT** uses such types to describe nodes and their permitted connections in a [regional graph](#region-and-root).

[Graph contents and typing](../design/DomainLanguageDesign.md#dl-01) · [Domain instructions](../design/SymbolicDynamicScope.md#typed-dbmr-programs-and-domain-vocabularies)

#### DBMR

A **disk-backed memory region** (DBMR) stores a graph in a file that can be mapped into memory. The term also denotes the saved image. **Publication** makes a completed private graph available as an immutable version under the intrinsic DBMR contract.

[Storage technique](../design/GraphGrainedMemoryManagement.md#dbmr-as-a-storage-technique) · [Acquisition](../spec/Regions.md#dbmr-acquisition-modes) · [Publication](../spec/Regions.md#publishing-a-private-graph) · [Migration](../spec/Regions.md#migrating-a-dbmr-between-stable-branches)

#### HLVM

A **high-level virtual machine** (HLVM) interprets a program graph using the operations of a domain-specific language. A compiled HLVM can execute compatible graphs directly and delegate effect requests to [handlers](#handler). [Where an HLVM program gets its meaning](../design/README.md#where-an-hlvm-program-gets-its-meaning)

[Native execution](../design/ComprehendOnDemand.md#program-execution) · [Instruction representation](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md#the-instruction-is-a-regional-functor) · [Execution paths](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md#compare-execution-paths-with-equal-observations)

#### DSDS

**Domain-Specific Database Solutions** (DSDS) use domain types, access paths and operations under an explicit storage and consistency contract.

[Access paths](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md#publish-the-access-paths-with-the-data) · [Execution](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md#send-a-dml-program-to-the-records-it-changes) · [Consistency](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md#give-each-observation-a-consistency-contract)

#### Ontology

An **ontology** defines concepts, relationships and constraints in a domain. An **ontology database** can use a small vocabulary to describe a vast collection of identifiable objects, facts and assertions, including their sources and conditions of validity. It can also record how concepts in independently maintained domains correspond and when each mapping applies.

Domains can publish shared knowledge in read-only [DBMRs](#dbmr). Each local instance can select a revision and traverse the published graph alongside its own [domain-specific database](#dsds). [Sharing an ontology across domains](../design/DomainLanguageDesign.md#shared-ontology-databases-across-domains)

#### Relocation

A **backing** is the storage containing a graph. **Relocation** changes its base address while preserving the identity of live targets. A **relative locator** still selects the same target after a move.

A **backed graph pointer** is a stored `ref` or `ptr` link represented by an unsigned byte offset from that backing’s base. Targets have positive offsets. Zero denotes null in a nullable field.

[Movement and growth](../spec/Regions.md#graph-edges-and-backing-movement) · [Pointer layout](../design/RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout) · [Pointer width](#graph-pointer-width) · [Graph transfer](#transfer-and-rebinding)

### Bindings and access

#### Loan

A **loan** permits access to a selected **target** within a specified lifetime and access mode. The [owner](#owner) must remain live. Borrowing transfers no release obligation.

A **place** is selected storage. A **reference slot** is a place holding a target selection. Rebinding changes that selection. A write through the reference changes the selected target.

[Binding and access](../spec/Storage.md#binding-access-and-placement) · [Place selection](../spec/Storage.md#payload-transfer-and-place-selection)

#### `val`, `ref`, `ptr` and `const`

A `val` holds a value in its own storage. A readable `ref` selects a non-null target. A `ptr` can also hold `null`. Check the position of `const` to see which operation it restricts.

| Declaration | Can this slot select a different target? | Can this reference write to the target? |
| --- | --- | --- |
| `const ref p:T` | No | Yes, given writable target access |
| `ref p:const T` | Yes, within the slot’s contract | No |
| `const ref p:const T` | No | No |

Binding a target, initializing its contents and obtaining permission to write are separate steps.

[Binding and access rules](../spec/Storage.md#binding-access-and-placement) · [Initialization and absence](../design/RegionalOwnership.md#separate-initialization-absence-and-access) · [Fixed binding or readonly access](IdiomaticCoD.md#distinguish-a-fixed-binding-from-readonly-access)

#### Lexical scope

A **lexical scope** is a source extent in which bindings are visible. An **activation** is one execution of that code. Recursive invocations have distinct activations.

[Direct lexical access](../spec/Calls.md#direct-lexical-access) · [Full scopes](../design/ExceptionControl.md#full-scopes-as-immediate-ordinary-calls)

#### `in here`

In an owner position, **`here`** denotes the current [full lexical scope’s](#full-scope-and-return-destination) owner. A single-brace group shares its enclosing owner. A local binding can borrow a target owned elsewhere.

| Form | Meaning |
| --- | --- |
| `make T in here { … }` | Select this owner explicitly for construction. |
| `ptr p:T in here = null` or `ptr p:T = null in here` | Establish this owner for future targets of the empty slot. |
| `in (here:S { x as r })` | Use a structural owner view with `x` supplying root `r`. |
| `yields ref T in here` | Borrow from the [generator invocation](#generator-invocation-owner). |

[Owner-directed construction](../design/ConstructionAndAcquisition.md#owner-directed-construction) · [Null and owner identity](../design/RegionalOwnership.md#null-literals-tests-and-statically-established-owners) · [Structural views](../design/RegionalOwnership.md#owner-root-binding-at-placement)

#### `owner there`

An operation declaring **`owner there`** receives a lexical owner for placement. An unmarked caller supplies its current full lexical owner. A caller declaring the same role forwards its binding. `where [here -> there]` on a call selects the caller's current owner for that invocation.

[Forwarded lexical placement](../spec/Calls.md#forwarded-lexical-placement) · [Allocation authority](../spec/Storage.md#owner-qualified-construction)

<a id="lexical-graph-width"></a>

#### Graph pointer width

**Graph pointer width** (`ptr_bits`) is the size of the relative offset in a [stored `ref` or `ptr` link](#relocation). Each backing uses 32 or 64 bits independently of native pointer size. A 32-bit backing spans at most 4 GiB including its header. Growth preserves the width.

| Context | Width selection |
| --- | --- |
| Full lexical scope | First applicable setting from `owner here(64 -> ptr_bits)`, the defining module’s `default`, `--ptr-bits`, then 32. |
| Intrinsic region | `make region(64 -> ptr_bits)` selects 64. Omission selects 32. |
| Existing [DBMR](#dbmr) | The caller must supply the published width. A mismatch has undefined behavior. |

[Width and growth](../spec/Regions.md#graph-edges-and-backing-movement) · [Lexical settings](../design/RegionalAndLexicalStorageRefactor.md#selecting-the-width-of-a-lexical-owner) · [Region options](../spec/Storage.md#region-construction-options) · [DBMR open](../spec/Regions.md#dbmr-acquisition-modes) · [Choosing a width](IdiomaticCoD.md#choose-the-graph-pointer-width-for-each-owner)

#### Lexical record

A **lexical record** (`view`) is a nominal, fixed-size group of lexical variable slots. Each slot holds independent bits or a reference or pointer binding. Different components can borrow from different owners. A view formal or a [view symbol](../spec/Calls.md#borrowing-a-lexical-record) borrows the same slots. Delivering components to a new record creates distinct slots and preserves the selected targets. Regional storage excludes lexical records transitively.

[Declaration and storage](../spec/Storage.md#lexical-records) · [Result delivery](../spec/ResultsAndCleanup.md#lexical-record-results) · [Iterator example](IdiomaticCoD.md#use-the-iterator-protocol-to-compare-two-inputs)

### Three kinds of aliasing

| Term | What shares identity | What a later change does |
| --- | --- | --- |
| **Declared place aliasing** | `var a -> slot` gives a second name to the selected place. | A rebind of that reference slot is visible through either name. |
| **Runtime target aliasing** | Two independent bindings select the same target A. | A write to A is visible through both. Rebinding one slot to B leaves the other selecting A. |
| **Name/identity aliasing** | A local spelling, such as a renamed import, denotes an existing declaration. | A type selected under the new spelling retains its nominal identity. |

An [owner test](../spec/ResultsAndCleanup.md#receiving-and-testing-an-owner) such as `L is R` can establish that two loans have the same actual owner. A [reference identity test](../spec/Source.md#reference-identity) such as `a is b` requires that fact and compares the selected targets or absence. [Alias terminology](../design/CallableViewsAndCaptures.md#alias-terminology)

### Transfer and rebinding

| Operation | Effect |
| --- | --- |
| **Bits transfer** | `dst <- src` copies initialized pure bits into destination storage. The source remains available. |
| **Reference binding or rebinding** | `p = target` selects a target for a slot under the required owner and access contract. |
| **Target write** | `p <- value` writes through a writable reference. Other loans of the target can observe the change. |
| **Ownership transfer** | Transfers responsibility for a resource and its eventual release. |
| **Transfer into a borrowed region** | Constructs an immutable child from the source roots and returns a borrow. [Root-directed compaction](../spec/Transfer.md#root-directed-compaction) excludes unreachable storage from the new image. The source retains its ownership. |
| **Callable construction and capture** | Establishes the selected code, receiver and permitted dependencies under the [callable contract](#callables-and-effects). |
| **Graph transfer** | Maps objects into a destination graph under a field policy or an explicit implementation. The default mapping preserves sharing and cycles. [Intrinsic transfer](../spec/Transfer.md#intrinsic-transfer) copies the bits payload and adapts references and pointers without calling a ctor. |
| **Transfer session** | A scoped correspondence between selected source and destination identities during graph transfer. A registered identity can precede a readable payload. |

[Place selection](../spec/Storage.md#payload-transfer-and-place-selection) · [Reference assignment and swap](../spec/Storage.md#reference-assignment-and-swap) · [Transfer sessions](../spec/Transfer.md#transfer-session) · [Transfer terminology](../design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)

### Construction and reuse

| Form | Meaning |
| --- | --- |
| **Make by ctor** · `make T(args)` | Select a constructor, including for an empty argument list. |
| **Make by init** · `make T { x <- v }` | Initialize fields directly when the applicable product or alternative declares no constructor. |

**Readiness** is the established initialization state required for a particular use. A bound reference can select storage that still needs initialization.

[Construction rules](../spec/Storage.md#nominal-declarations-and-construction) · [Construction forms](../design/ConstructionAndAcquisition.md#make-by-ctor-and-make-by-init) · [Initialization and access](../design/RegionalOwnership.md#separate-initialization-absence-and-access)

#### Spare and destructive reuse

A **reuse manager** implements `Reuse`. The `.spare` operation offers storage to the manager under the item type’s field policy. **Destructive reuse** begins when storage is repurposed. Access through an old typed reference then has undefined behavior, even within the owner’s lifetime.

[Intrinsic reuse](../spec/BuiltinModules.md#intrinsic-storage-reuse) · [Field policy](../spec/BuiltinModules.md#manager-selection-and-field-policy) · [Initialization in reused storage](../design/ConstructionAndAcquisition.md#initialization-in-reused-storage)

### Binding, dispatch and call entry

#### Receiver

A **receiver** is the object on which a member is invoked. In `x.m(a)`, `x` is the receiver and `a` an explicit argument. In an instance method, `self` denotes the receiver. A **call operator** lets an object be invoked as `x(a)`.

For a named dotted call, applicable OO members take priority over free families. When the actual receiver type is needed at runtime, **OO dispatch** uses it to find the implementation family in the selected view. **Multiple dispatch** can use evidence from several arguments to determine the overload. For a member call the receiver counts as an argument. The compiler can settle either choice [ahead of time](#from-a-name-to-a-call).

[Member selection](../spec/Calls.md#member-selection-and-receiver-access) · [Dotted lookup and fallback](../spec/Calls.md#named-dotted-calls) · [Call operators](IdiomaticCoD.md#choose-a-field-read-a-named-action-or-a-call-operator)

#### Type-qualified method

A **type-qualified method** (`T::m(args)`) selects an operation through a nominal type without an instance. **C3** orders the type and its ancestors for the selected signature. `super::` continues in that order. A named ancestor selects a specific starting type.

[Type-qualified methods](../spec/Calls.md#type-qualified-methods) · [C3 linearization](../spec/Calls.md#c3-for-type-qualified-calls) · [Inheritance example](IdiomaticCoD.md#publish-a-minimum-charge-before-an-order-exists)

#### Override

A **receiver override** specializes an inherited method on a child receiver. An **imported method override** supplies an implementation of an existing signature in an explicitly extended family in the receiving module. An **operator override** is the operator case.

In a named OO method, `default name(args)` uses the preceding family view. `super.name(args)` starts at the lexical storage parent. Both keep the current `self`. [Override rules](../design/ModuleWorlds.md#imported-method-overrides)

#### From a name to a call

At the [shipping desk](../design/DomainLanguageDesign.md#how-receiver-dispatch-works), `desk.quote(parcel)` costs 2 for a Letter and 15 for a Crate. Suppose the compiler knows the desk is a ShippingDesk. The parcel can still arrive through an abstract view.

| Term | What it determines |
| --- | --- |
| **Name resolution** | The [declaration identity](#declaration-identity) denoted by the spelling in its [module world](#module-world-and-tls-world). A [module selection](../spec/Modules.md#selecting-method-families) can bring a whole [method family](#method-family) into scope. |
| **Overload resolution** | Which methods apply and whether there is a unique most-specific method under the call’s priority rules. The same rules govern method selection and method dispatch. |
| **Method selection** | At compile time, established facts determine the method. If the compiler proves the parcel is a Crate, it can select `ShippingDesk.quote(Crate)`. |
| **Method dispatch** | At runtime, the prepared call uses actual evidence to resolve a remaining method choice. Here the parcel’s concrete type distinguishes the two prices. |
| **Micro-dispatch** | At runtime, evidence local to an operation inside a method determines how to perform it. A polymorphic field can still need this choice even after compile-time method selection. |

A general native body and its specializations can implement the same method. Choosing a native body leaves the method’s [identity](#declaration-identity) unchanged. [CoD IR](../design/CoDIR.md#from-module-worlds-to-execution)

**Operand preparation** evaluates the inputs once in the prescribed order. In `desk.quote(load())`, a failure in `load()` preserves its earlier effects and prevents entry into either method. Even a call with a statically known target must preserve those effects. If dispatch needs the parcel, it uses the value already prepared.

[Overload resolution](../spec/Calls.md#overload-resolution) · [Named instance calls](../spec/Calls.md#named-instance-calls) · [Argument binding and defaults](../spec/Calls.md#argument-binding-and-defaults) · [Local micro-dispatch](../design/AheadOfTimeExecutionPreparation.md#local-micro-dispatch-points)

#### Fixity

**Fixity** specifies how an infix operator groups with others. A higher **rank** binds more tightly. **Associativity** governs grouping at equal rank. A rename preserves the defining family’s fixity.

[Fixity declarations](../spec/Source.md#user-defined-infix-fixity) · [Standard ranks](../spec/Source.md#standard-operator-vocabulary) · [Module selection](../spec/Modules.md#selecting-user-defined-infix-operators)

#### Formal parameter pack

A **formal** declares an input contract. An **actual** supplies an operand. A **formal parameter pack** (`R...`) binds a finite ordered sequence of contracts, possibly empty or heterogeneous. `rest:R...` declares the corresponding formals and `rest...` forwards them in order.

[Pack rules](../spec/Calls.md#formal-parameter-packs) · [Forwarding example](../spec/libraries/Monad.md#an-ordinary-residual-receiver)

### Callables and effects

#### Functions and procedures

**Callable kind** distinguishes a **function** (`func`) from a **procedure** (`proc`). A function can write through permitted inputs. Its own operations cannot read dynamic bindings or call procedures. A procedure can use and install dynamic bindings. CoD has no standalone procedure value.

[Call forms](../spec/Calls.md#procedure-call-forms) · [Functions and procedures](../design/SymbolicDynamicScope.md#functions-and-procedures) · [Choosing a callable](IdiomaticCoD.md#choose-a-callable-by-its-dependencies)

#### Owned callable

An **owned callable** is a [receiver](#receiver) with a call operator. Its owner determines the object's lifetime. In `action copy in g = readCopy`, g owns the [singleton receiver](../spec/Storage.md#read-only-singleton-results) for readCopy and copy borrows it. Dropping the binding does not release the receiver.

A **stateful owned callable** keeps data on the receiver. A frame reader that remembers a byte limit is stateful even when its method only reads that field. A **stateless owned callable** stores no such data. It can take arguments or, for a procedure, consult a different session on every call. [Choosing the declaration](IdiomaticCoD.md#keep-configuration-on-the-receiver)

**`functor`** is an intrinsic declaration kind for a stateless type with one body that supports direct calls and invocation through a read-only receiver. The body has no implicit `self`. The [callable kind](#functions-and-procedures) is function for `functor` and procedure for `M::functor`. Only the plain form can supply a [function value](#function-value) or a [functor value](#functor-value). For example, `isEmpty(0)` invokes the function directly and `counted <&> isEmpty` prepares its receiver for later use.

[Declarations](../spec/Source.md#owned-callable-declarations) · [Construction and invocation](../spec/Calls.md#owned-callables)

#### Function value

A **function value** (`func …`) selects code with a checked signature. Its holder is lexical. It has no bound receiver or captured runtime variables.

[Callable selection and storage](../spec/Calls.md#callable-selection-and-storage) · [Function and functor values](../design/CallableStorageAndHereAccess.md#function-value-and-functor-value)

#### Functor value

A **functor value** (`func … in O`) binds a function call operator to an initialized [receiver](#receiver) in owner `O`. Its holder is lexical. A typed backed field stores an edge to a same-owner receiver and the checked call selection. Reading it forms a lexical view.

[Callable storage](../spec/Calls.md#callable-selection-and-storage) · [Stored fields](../spec/Storage.md#stored-fields)

#### `action`

An **action** is a receiver-bound callable with a declared signature, permitted checked failures and required dynamic bindings. A **ready action** takes no further arguments and still needs invocation.

A **cap-qualified local binding** such as `Parsing::action frameLength = reader` declares frameLength under the [cap](#capability) Parsing. The initializer determines the invocation contract. The name belongs to the local block. A qualified symbol such as `Parsing::@reject` instead selects a member of the cap. [Asserting and forwarding a cap](../spec/Calls.md#asserting-and-forwarding-a-cap)

A **callable view** is held in lexical storage. An action view borrows its receiver. A typed action field retains a same-owner receiver and its call interpretation. Reading it yields a fresh view.

[Callable views](../spec/Calls.md#callable-selection-and-storage) · [Stored fields](../spec/Storage.md#stored-fields) · [Effects composition](IdiomaticCoD.md#effects-composition)

#### View kind, arg kind and passability

In the unreleased form `-> view E`, `E` identifies a type. On a
[bodyless declaration](../spec/ResultsAndCleanup.md#bodyless-view-result-requirements)
the selected implementation fixes delivery. In a
[generic function or procedure](../spec/ResultsAndCleanup.md#forwarding-a-view-result)
the specialized body establishes an independent value or a required
readonly loan and its owner relationship. A fresh binding such as
`view element := input[i]` receives that result once. Under this
result form [`return element`](../spec/ResultsAndCleanup.md#returning-a-freshly-received-element)
preserves the received value or loan. For a synchronous
[`here` formal](../spec/Calls.md#view-results-of-here-producers),
each supplied producer establishes its own contract. Joining
compatible loans preserves the [union of the published bounds](../spec/ResultsAndCleanup.md#joining-results-of-here-producers).
In an [action invocation signature](../spec/Calls.md#view-results-of-action-invocations)
such as `action read:[-> view E] with Parsing in G`, the established
invocation contract fixes the mode. G identifies the receiver owner.
A delivered loan retains its own owner relationship.

In the [bind contract](../spec/libraries/Monad.md#invocation-contracts-under-composition), **`view A`** binds a result contract admitting lossless [lexical reception](../spec/ResultsAndCleanup.md#reception-under-a-view-binder). A [lexical record](#lexical-record) is one possible result. A scalar or a complete action can also qualify.

**`arg P`** binds the complete contract of one formal parameter. **Passability** (`A -> P`) means that a fresh reception of A can supply P under the ordinary argument rules. In `∃[arg P, A -> P] action k:[P -> B]`, k's actual signature supplies P. For instance, a readable `ref UInt64 in N` can supply independent bits to one continuation and a readonly loan to another. Each use retains its own formal. [Parameter qualification](../spec/Calls.md#passability-at-an-action-parameter)

#### Action composition

**Composition** constructs a callable from other callables. The `monad` library prepares operands at construction. The composed operations run on invocation.

**Action invocation** enters the selected receiver's `(())` method. Apply that boundary to each action separately. Preparing an operand or running a factory can have its own effects. Returning an action delivers the selection and leaves its invocation for a caller. The checker accounts for incoming requirements before execution. At run time each request uses the applicable binding. One installation can serve several calls.

| Form | Operation |
| --- | --- |
| `g · f` | Pass the result of `f` to `g`. |
| `f $ x`, `f \ x` | Bind the next argument and retain a callable for the remaining inputs. |
| `g <$> a`, `a <&> g` | Map `g` over the result of ready action `a`. |
| `a >>= k` | Sequence under `Monad[M]`. Pass the successfully received result of a to k. |
| `p <\|> q` | Choose under `Alternative[M]`. In pcl, a successful false result ends the choice. |
| `both(p, q)`, `either(p, q)` | Short-circuit Boolean conjunction and disjunction. Only `either` enters q on false. |
| `join(select)` | Construct a ready action. Each invocation calls `select` and, on success, invokes the returned action. |

[Operation families](../spec/libraries/Monad.md#operation-families) · [Argument binding](../spec/libraries/Monad.md#binding-one-argument) · [Operator ranks](../spec/Source.md#standard-operator-vocabulary)

#### Closure

A **closure** pairs code with bindings from its defining environment. CoD¹ has no closure value. It expresses dependencies through arguments, explicit receivers or synchronous [direct lexical access](#calling-a-supplied-body).

[Language model](../design/CallableViewsAndCaptures.md#language-model-no-closure-abstraction) · [CoD¹ and closures](../design/ComprehendOnDemand.md#彻底排除闭包这一语言抽象)

#### Effect symbol

An **effect** is a request whose interpretation depends on the surrounding environment. An **effect symbol** (`@s`) gives a typed dynamic binding a stable identity. The contract determines whether it supplies a value, reference, borrowed [lexical record](#lexical-record), resource, callable, procedure handler or [synchronous exit](#dynamically-supplied-far-exit).

An **installation** (`effect`) establishes a binding for a **dynamic scope**, including calls made within it. Scope exit restores the previous binding, including during unwinding. [`effect init`](../spec/Calls.md#initializing-a-bits-symbol) initializes a fresh bits payload. A [field write](../spec/Calls.md#writing-a-field-of-an-installed-bits-value) updates that payload for the rest of its installation. Writes through references persist in the target.

[Declaration forms](../spec/Calls.md#declaring-a-symbol-by-kind-or-by-type) · [Installation](../spec/Calls.md#installing-a-declared-symbol) · [Storage categories](../spec/Calls.md#symbolic-storage-categories) · [Symbol identity](IdiomaticCoD.md#select-a-symbols-identity-before-using-its-current-binding)

#### Handler

A **handler** supplies the implementation of an effect request. For a procedure symbol, the call form determines both the selected implementation and the dynamic bindings it observes.

| Call | Selected code | Dynamic bindings |
| --- | --- | --- |
| `@p(args)` | Lexical procedure family | Current |
| `behave @p(args)` | Installed handler | Current |
| `perform @p(args)` | Installed handler | Required bindings saved at installation and replayed for this call |

[Procedure calls](../spec/Calls.md#procedure-call-forms) · [Capture and replay](../design/SymbolicDynamicScope.md#captured-values-and-call-behavior) · [Algebraic effects](../design/ComprehendOnDemand.md#program-execution) · [Worked comparison](IdiomaticCoD.md#choose-which-dynamic-context-an-operation-should-observe)

<a id="bottom-returning-here-symbol"></a>

#### Dynamically supplied far exit

A **dynamically supplied far exit** uses a **bottom-returning `here` symbol** to return across intervening calls. `behave @s(args)` selects the active installation. The single-brace body’s `return` targets the live invocation that supplied it. The transfer is synchronous and runs required [cleanup](#cleanup-and-completion).

The [bottom result](#bottom-type) (`⊥`) rules out normal resumption at the invocation site. The body determines how control leaves, including whether it returns or throws.

[Declarations, installation and invocation](../spec/Calls.md#bottom-returning-here-symbols) · [Explicit forwarding](../spec/Calls.md#direct-lexical-access) · [Nested exits example](IdiomaticCoD.md#let-a-nested-input-handler-finish-the-right-loop)

#### Entry default handler

The command entry can select a symbolic procedure family with `using` or `import`. Before module initialization, the runtime can establish a default handler if the family implements the symbol and the initial [TLS world](#module-world-and-tls-world) supplies all its required bindings. If one is missing, the selection remains available for later activation.

[Entry defaults](../design/AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults)

#### Family-wide effect requirement

The **incoming requirements** of a call are the dynamic symbols its caller must supply. Before 2.0, checking accounts for bindings supplied locally at each use and takes the union of the remaining requirements across all visible methods of the selected family, including transitive requirements. Only the selected method executes.

[Incoming bindings and checked departures](../spec/Calls.md#incoming-bindings-and-checked-departures) · [Family-wide checking](../design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20)

### Control and cleanup

#### `here`

As a parameter modifier, `here` restricts callable use to the active call. In an owner position, it identifies storage.

| Source form | Meaning |
| --- | --- |
| `here f() -> void` | [Non-escaping callable parameter](#here-parameter) |
| `apply() { … }`, `apply() {{ … }}` | [Supplied body and control destinations](#calling-a-supplied-body) |
| `here @s() -> ⊥`, `symbol @s:here () -> ⊥` | [Dynamically supplied far exit](#dynamically-supplied-far-exit) |
| `make T in here { … }`, `ptr p:T in here`, `null in here` | [Current lexical owner](#in-here) |
| `owner here(64 -> ptr_bits)` | [Graph pointer width for this scope](#graph-pointer-width) |
| `yields ref T in here` | [Generator invocation owner](#generator-invocation-owner) |
| `here src() yields T`, `here p = src !> stages` | [Producer parameter and open pipeline in the pipeline design](#here-in-a-pipeline) |

#### `here` parameter

As a parameter modifier, **`here`** declares a **non-escaping callable**. A callee may invoke it zero or more times or forward it synchronously to a compatible `here` parameter. It cannot save or return the supplied callable for later use. A compatible receiver supplied as the argument keeps its own lifetime.

[Direct lexical access](../spec/Calls.md#direct-lexical-access) · [Invocation and forwarding](../design/CallableStorageAndHereAccess.md#here-use-and-procedure-calls)

#### Calling a supplied body

A **supplied body** is code passed at a call site. **Direct lexical access** lets it use the live slots of the particular activation that supplied it. Synchronous forwarding preserves the activation and control destinations.

The receiver calls the supplied body under the [dynamic bindings](#module-world-and-tls-world) active when it runs. The body inherits no snapshot of the supplier’s dynamic bindings. Normal completion continues at the invocation site. An outward transfer follows its own destination. [Which writer receives the byte?](../design/CallableStorageAndHereAccess.md#an-effect-in-a-here-callback)

| Transfer in a single-brace body | Destination |
| --- | --- |
| `continue` | Resume the invoker at this handoff, with feedback if required. |
| `break` | Finish the originating call or traversal. |
| `return` | Return from the lexical supplier, even across intervening calls. |

A **far return** (nonlocal return) crosses calls to a lexically determined destination. It is structured control flow. Catches cannot intercept a successful return. An escaping cleanup failure can cancel delivery.

[Control rules](../spec/Calls.md#direct-lexical-access) · [Feedback and exits](../spec/Iteration.md#completion-and-feedback) · [Cleanup on transfer](../spec/Iteration.md#effects-failures-and-cleanup) · [Structured control example](../design/RangedForAndGenerators.md#returning-from-a-library-traversal)

#### Full scope and return destination

A **full scope** has its own [lexical owner](#in-here), return destination and cleanup. Standalone `{{ … }}` executes immediately. Both supplied forms below are non-escaping.

| Supplied body | Destination of `return x` |
| --- | --- |
| `() => { return x }` | The enclosing callable that supplied the body. |
| `() => {{ return x }}` | This invocation of the supplied body. |

A [single-brace `here` body](../spec/Calls.md#effect-installations-in-here-callbacks) cannot directly install an effect binding. An inner full scope can install and restore its own bindings under the ordinary permissions.

[Full scopes](../spec/ResultsAndCleanup.md#establishing-a-callable-result) · [Single-brace bodies](../design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable) · [Compare the results](IdiomaticCoD.md#preserve-the-intended-control-destination)

#### Offer, receiving header and feedback

A **generator** declares `yields` and invokes an implicit first `here` parameter named `yield`. An **offer** supplies components to a body. Its **receiving header** identifies the components and binding modes. **Feedback** is the result sent back to the invoker when the body continues.

[Generator and loop body](../spec/Iteration.md#generator-and-loop-body) · [Feedback](../spec/Iteration.md#completion-and-feedback) · [Receiving headers](../design/RangedForAndGenerators.md#one-receiving-header-for-both-call-forms)

#### Generator invocation owner

In `yields ref T in here`, `here` denotes the generator’s own activation. Its handoffs share that owner. A loan from it cannot outlive the invocation. An `in here` written in the loop body denotes the body’s enclosing lexical owner.

[Generator handoff](../spec/Iteration.md#generator-and-loop-body) · [Invocation lifetime](../design/RangedForAndGenerators.md#generator-invocation-owner)

#### `here` in a pipeline

In the pipeline design, a **producer** offers items synchronously. A **transformer** consumes an upstream traversal and makes downstream offers. The proposed `here src() yields T` accepts a producer. `here p = src !> stages` names an **open pipeline** awaiting a consumer. Naming it preserves the existing lifetime limits.

[Pipeline operators](../spec/Source.md#standard-operator-vocabulary) · [Producer parameter proposal](../design/ProducersAndTransformers.md#a-transformer-takes-a-producer-as-an-input) · [Open pipelines](../design/ProducersAndTransformers.md#lexical-variables-for-open-pipelines) · [Pipeline example](IdiomaticCoD.md#name-reusable-pipeline-connections)

#### Conditional loop

A **conditional loop** (`while`) tests a Boolean expression before each iteration. A bare `continue` repeats the test. A bare `break` exits the loop. Neither carries generator feedback.

[Conditional loops](../spec/Iteration.md#conditional-loops) · [Control in case arms](../spec/Source.md#case-heads-and-control)

#### Result and reception

A **result** is delivered on normal completion after required cleanup. A value result preserves the saved bits. A borrowed result preserves a selected target and its access and owner. A **receiving list** binds or transfers components of a structural result into destinations.

In a **void context**, a path that completes normally supplies no payload. **Discard** evaluates the reached work and releases unused owning results. In [normal tail position](../spec/ResultsAndCleanup.md#normal-tails-in-a-void-context), alternatives can discard different results independently. A required operand still needs its own type.

[Scalar results](../spec/ResultsAndCleanup.md#scalar-result-reception) · [Structural results](../spec/ResultsAndCleanup.md#structural-results-and-receiving-lists) · [Overlapping destinations](../spec/ResultsAndCleanup.md#receiving-destinations-and-overlap)

#### Cleanup and completion

**Completion** describes how a computation finishes. **Cleanup** runs the work due as a scope exits. **`defer`** registers an action for reverse-order execution on normal or exceptional exit. Module-level registrations share a shutdown order.

**Return state** describes the completion retained during cleanup. Bare `if returning` matches an ordinary normal completion or a pending explicit tail transfer. Parenthesized `if returning ()` matches only ordinary normal completion, including void.

An **explicit tail transfer** (`effect return k(args)`) prepares a call, runs the departing invocation’s cleanup and passes its return destination to the surviving call. The callee enters after the activation retires. [Transfer and stack guarantee](../spec/ResultsAndCleanup.md#explicit-tail-transfer)

[Registration and execution](../spec/ResultsAndCleanup.md#deferred-registration-and-execution) · [Pending return](../spec/ResultsAndCleanup.md#inspecting-a-pending-return) · [Module shutdown](../design/ExceptionControl.md#module-level-deferred-actions)

#### Checked exceptions, unchecked errors and deferred failures

- A **checked exception** requires a covering catch or compatible declaration. A **checked ceiling** bounds the checked failures a callable may propagate.
- **`Error`** is the unchecked branch of `Exception`.
- A **deferred failure** escapes a deferred action into the scope’s failure queue. A bodyless `defer catch` handles matching queued failures. The original body exception has its own propagation path.

[Exception propagation](../spec/Calls.md#exception-construction-and-propagation) · [Checked departures](../spec/Calls.md#incoming-bindings-and-checked-departures) · [Deferred failures](../spec/ResultsAndCleanup.md#deferred-failures-and-return-state) · [Exception ownership](../spec/ResultsAndCleanup.md#exception-ownership)

### Numbers and collections

#### Literals and defaults

In `pick(1)`, the **untyped literal** participates in [overload resolution](#from-a-name-to-a-call) by its value. A uniquely selected parameter supplies the expected type. If equally specific candidates remain, the call is ambiguous. Numeric `default` applies only after other inference is exhausted. In `1:UInt32`, the **typed literal** already specifies its type.

[Overload resolution before literal typing](../design/NumericLiterals.md#overload-resolution-before-literal-typing) · [Literal rules](../spec/Source.md#numeric-inference-and-text-literals)

<a id="numeric-brands-opaque-brands-and-synonyms"></a>

#### Nominal brands, opaque brands and synonyms

Both `=:` forms give a domain its own type identity. The **backing** supplies its representation. The choice of declaration determines what behavior comes with it.

| Declaration | Meaning |
| --- | --- |
| `type Count = UInt64` | A transparent **synonym** gives the same type another name. |
| `type Bin =: String` | A **nominal brand** derives visible conformances, type-owned methods and knowhow implementations. Ordinary free overloads on String stay specific to their declared operands. |
| `type Row =: UInt64` | A **numeric brand** is a nominal brand of an intrinsic numeric type. Inherited arithmetic that produces `UInt64` under the backing rules returns `Row`. A wider numeric result requires explicit conversion. |
| `type TypeId =: UUID` | A [nominal brand of a bits product](../spec/Storage.md#nominal-brands-of-bits-products) exposes the product's public fields, constructors and patterns. Conversion to the backing gives an independent value. |
| `data RowKey =: UInt64` | An **opaque brand** derives no behavior. The author chooses its operations. Numeric backing alone grants neither arithmetic nor literal matching. |
| `data Key =: String` | A String-backed opaque brand has no inherited renderer. Both kinds of String brand preserve the original text, owner and lifetime on explicit conversion. |

[Brand declarations](../spec/Storage.md#nominal-and-opaque-brands) · [Derived signatures](../spec/Calls.md#methods-of-a-nominal-brand) · [Index example](IdiomaticCoD.md#give-row-numbers-a-domain)

#### Hashable

**`Hashable`** is a nominal interface requiring a readonly `.hash()` function returning `UInt64`. Hash collections also require function-callable [`Eq[K]`](../spec/libraries/Ordering.md#same-type-equality). Equal keys must hash alike across owners. Distinct keys can share a hash. Violating the [key laws](../spec/libraries/Collections.md#selecting-key-operations) in a hash collection has undefined behavior.

[Hashable keys](../spec/libraries/Collections.md#hashable-keys) · [Equality and key retention](IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code)

#### Unit of measure

A **unit of measure** (UoM) names what a scalar quantity measures at compile time. Given a declared unit `Length`, both `UInt32(Length)` and `UInt64(Length)` carry that unit. The quantity type determines the representation width. A local alias preserves unit identity.

[Units and nominal domains](../spec/Storage.md#units-and-nominal-scalar-domains) · [Unit identity](../design/ScalarUnitsAndIndexTypes.md#independent-uom-identity) · [Quantity types](../design/ScalarUnitsAndIndexTypes.md#quantity-types-and-lossless-widening)

#### `Rune`

A **`Rune`** represents one Unicode scalar. `"界":Rune` is valid. `"ab":Rune` contains two scalars and is rejected. `Rune["a界"]` is a readonly static array of two scalars. For a Rune `r`, [`r:UInt32`](../spec/Storage.md#rune-scalar-values) gives its scalar value.

[Literal typing](../spec/Source.md#numeric-inference-and-text-literals) · [Static Rune arrays](../spec/Source.md#static-rune-arrays) · [ASCII byte names](../spec/libraries/String.md#byte-oriented-ascii-names)

#### Text and rendering

**`String`** is immutable length-delimited UTF-8. **`CString`** excludes NUL. A **`StringBuilder`** accumulates text. **Display rendering** (`.emitStr()`) and **diagnostic rendering** (`.emitRepr()`) write through the current `@sout`. The free collectors `str` and `repr` return text.

[Text and bytes](../spec/libraries/String.md#immutable-text) · [Rendering and UTF-8 writers](../spec/libraries/String.md#building-and-rendering) · [C text loans](../spec/NativeInterop.md#borrowed-locations)

#### Ordering

**`Ordering`** names three comparison results, `LT`, `EQ` and `GT`. `Comparable[T]` requires `cmp` for like types. `CrossComparable[A,B]` uses `cross_cmp` for an ordered pair and reduces to `Comparable[T]` when both types are T.

**`Eq[T]`** is the knowhow for same-type equality through `(==)`. **`CrossEq[A,B]`** uses `cross_eq` for an ordered pair and reduces to `Eq[T]` when both types are T. In the absence of an applicable ordinary equality implementation, the corresponding comparison can supply it by testing for `EQ`. [Ordering relations](../spec/libraries/Ordering.md#relations-between-the-four-heads)

[Public declarations](../spec/libraries/Ordering.md#public-module) · [Comparison rules](../spec/libraries/Ordering.md#natural-and-cross-type-order)

#### Containers and collections

A **container interface** defines behavior. A **collection implementation** supplies storage and operations. For example, `dict` implements `map`. A **builtin array** has language-defined element and indexing rules.

[Public modules](../spec/libraries/Collections.md#public-modules) · [Interfaces and implementations](../spec/libraries/Collections.md#container-interfaces-and-collection-implementations) · [Operations](../spec/libraries/Collections.md#collection-operations)

#### Iterator

An **iterator** is a cursor recording a traversal position. `Iterable[T]` requires `.iter()` to produce a fresh cursor with `.has_current()`, `.current()` and `.advance()`. A [direct loop](../spec/Iteration.md#direct-iteration-over-an-iterable) obtains one cursor and receives each current value or loan in turn. The free generator `zip` offers complete groups from two through five inputs until one is exhausted.

[Traversal contracts](../spec/libraries/Collections.md#iterables-and-zipped-traversal) · [Iterator example](IdiomaticCoD.md#use-the-iterator-protocol-to-compare-two-inputs)

#### Range and slice

A **range** supplies two bounds and no explicit step. A **slice** omits a bound or specifies a step with `/+` (the operand) or `/-` (its negation). Both are axis selectors. `..` excludes the stop and `..=` includes it.

[Range and slice values](../spec/Iteration.md#range-and-slice-values) · [Indexed traversal](../spec/libraries/Collections.md#indexed-storage-and-traversal)

#### Array index and subscript

An **index** selects a position in a collection. A builtin named array is one-dimensional and declares one index domain. Its [`.size`](../spec/libraries/Collections.md#array-size-and-index-type) has the index type and counts slots. It is the exclusive stop, always outside the valid indices. A library can supply several axes, choose their origins and define the storage layout. The subscript syntax below invokes three different method families.

| Source | Operation |
| --- | --- |
| `m[r, c]` | **Indexed read** supplies both coordinates to one operation. |
| `m[r, c] <- value` | **Indexed value transfer** supplies a value to write. |
| `m[r, c] = target` | **Indexed reference binding** supplies a target to bind. |

With default checks, an invalid builtin index raises `IndexOutOfBoundsError`. A builtin write checks the destination before evaluating the right-hand side.

[Builtin arrays](../design/CollectionsAndBuiltinContainers.md#builtin-containers-and-related-forms) · [Indexing terminology](../design/CollectionsAndBuiltinContainers.md#indexing-terminology) · [Bounds](../spec/libraries/Collections.md#bounds-and-indexed-destinations)

#### Lookup, pop and snapshot

Map **lookup** and deque **pop** return nullable pointers. A missing key or empty deque gives `null`. A successful result borrows a slot under its [owner](#owner).

| What you keep | What a later operation can change |
| --- | --- |
| A successful map lookup | The loan selects a live value slot. A write to that slot is observable through the loan. |
| A successful deque pop | The loan selects a detached slot. Later deque operations leave its immediate value intact. Objects reached through its fields can still change. |
| A **snapshot** of a bits value | The caller keeps an independent copy of the bits as observed. Later writes to the source leave the copy unchanged. |

[Borrowed results](../spec/libraries/Collections.md#detached-deque-items-and-vector-slot-loans) · [What to retain](IdiomaticCoD.md#decide-what-to-retain-from-a-lookup-or-pop)

#### Interned map key

An **interned map key** is the key the map stores on first insertion. An equal-key update replaces the value and preserves the first key and its insertion position. Iteration lends readonly access to the key even when it lends writable access to the value.

[Keys and traversal order](../spec/libraries/Collections.md#keys-and-traversal-order) · [Key interning](../design/CollectionsAndBuiltinContainers.md#interned-map-keys-and-iteration)

### Concurrency

#### Actor, go process and swarm

An **Actor** supplies the computation for a **go process**. In the production design each launch uses a dedicated OS thread with fresh TLS and an actual **swarm**, the resource pool owned by the main process and borrowed by its children.

A **swarm region** belongs to one live swarm. Launch can transfer it to a child of the same swarm under the provider’s declared transfer contract.

[Launch and completion](../spec/Concurrency.md#launch-and-completion) · [Ownership and transfer](../spec/Concurrency.md#ownership-and-transfer) · [Swarm handoff](../design/ActorChannels.md#declaring-a-swarm-providers-handoff-operations)

#### `chan` and packet region

A typed **`chan`** carries only compatible ordinary regions, even within one swarm. The receiver sees a whole validated packet or nothing from that transmission. An ordinary send gives no delivery receipt. A reply or acknowledgement is a separate application message.

[Regions and packets](../design/ActorChannels.md#process-local-regions-pool-bound-regions-and-packets) · [Send and reception](../design/SymbolicDynamicScope.md#actor-concurrency-direction) · [Message contract](../spec/Concurrency.md#typed-messages)

### Native interfaces and representation

#### Native provider and ABI

A **native provider** implements declared native operations through a C interface. An **application binary interface** (ABI) specifies binary calling or representation conventions. The generated provider interface and the compiler’s internal call conventions have distinct contracts.

[Native declarations](../spec/NativeInterop.md#declarations-and-scalar-results) · [Generated C providers](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/booter/docs/LLVMInterop.md#generated-c-providers-for-the-first-booter) · [Nominal region providers](../design/NativeInterop.md#native-package-providers-for-nominal-regions)

#### Native handle

A **native handle** (`handle type`) names an opaque resource. An **owning handle** carries one disposal obligation. A **borrowed handle** retains a dependency on the specified live owner. **Disposal** releases the resource in native code.

[Handle contracts](../spec/NativeInterop.md#native-handles) · [Native disposal](../design/NativeInterop.md#native-handle-disposal)

<a id="owner-and-payload-addresses"></a>

#### Owner address and resolved payload address

An **owner address** identifies an opaque control record for the duration of a loan. A **payload address** locates data for immediate use. For CoD-managed storage, resolve the offset against the current backing base again after every intervening callback.

[Borrowed locations](../spec/NativeInterop.md#borrowed-locations) · [C loan example](../design/NativeInterop.md#regional-loans-across-callbacks)

#### Native C virtual owner

An absolute C pointer locates native storage. The lending resource and loan determine which target is accessible and for how long.

- `in handle` selects a readonly owner with no reuse manager. A permitted writable loan can still update its target. The handle payload stays opaque to CoD.
- `in crt` selects the process-lifetime C runtime heap. Its fixed manager is `crt.reuser`. The author must release each whole allocation and respect its lifetime.

[Source bytes and line records](../design/NativeInterop.md#native-c-as-a-virtual-owner) · [Manual heap placement](../spec/NativeInterop.md#manual-placement-in-the-c-heap)

### Compiler stages and profiles

| Tool | Responsibility |
| --- | --- |
| **CoD seed translator** (short **seed translator**) | The [planned bootstrap tool](../design/ProductionCompilerRoadmap.md#building-from-haskell) in `e-wrks/cod` uses Haskell and Megaparsec to translate trusted CoD to C++. The executable is `cod-seed-translator`. Packaged Clang++ builds the first production compiler from its output. |
| **Lean seed** | The [earlier translator](https://github.com/e-wrks/cod/blob/360ba09dcacc3d4c5a25a15f8ed6fb5a17af0ccb/design/LeanSeed.md) emitted C. Its pinned builds provide historical evidence. |
| **C++ seed** | The `cod-seed` translator builds the first booter from trusted CoD source. It produces LLVM intermediate representation (IR), bitcode and interfaces needed for linking. |
| **Booter** | The CoD compiler in `cod-seed` checks source, including its own. It can build a successor compiler. |
| **Production compiler** | The planned CoD compiler in `e-wrks/cod` checks source, prepares execution and generates native code for [`cod` and `cfe`](#project-and-tools). Independent self-hosting means it can build itself without a seed or booter. |

The C++ seed and booter use [manually prepared project and package roots](../design/CodProjectStructureAndPkgMgmt.md#directory-layout).

A **compiler profile** is the set of forms and operations supported by a given compiler path. Declaration checking, code generation and self-compilation establish distinct results.

The production **concrete syntax tree (CST)** preserves the structure and exact bytes of one
source revision, including comments and [damaged syntax](../design/ProductionCompilerRoadmap.md#keep-damage-in-the-shared-tree).
Following children in source order visits each written occurrence once.
In the shared tree design a [`Piece`](../design/ProductionCompilerRoadmap.md#use-each-piece-as-a-written-leaf)
is a written leaf supplied by the production lexer. It retains a nonempty
span of the revision, including whitespace or damaged bytes where present.
In the planned [indexed input](../design/ParserCombinatorLibSupport.md#indexed-inputs),
`PieceIndex` denotes a position in the compiler's sequence of written
leaves. The [readonly operation `input.byte_offset(i)`](../spec/libraries/Parser.md#indexed-inputs)
maps it to a `ByteOffset` in that revision. The end position
`input.size` has no leaf.
[Typed grammatical roles](../design/ProductionCompilerRoadmap.md#one-tree-with-two-ways-to-read-it)
can refer to the same occurrence, as two case arms can share one semicolon.
The [grammatical parent](../design/ProductionCompilerRoadmap.md#attach-each-error-to-its-grammatical-parent)
holds a missing child in the expected role. That child has a position but no written text.
A rejected part retains its written occurrences. The omitted stop in
[`items[2..]`](../spec/Iteration.md#range-and-slice-values) is valid syntax.
The planned [shared tree](../design/ProductionCompilerRoadmap.md#from-concrete-syntax-to-cod-ir)
serves `ffe`, editor syntax services and the construction of CoD IR.
Only the module containing an occurrence can supply its [semantic display](../design/ModuleWorlds.md#what-the-editor-shows-in-base).

The planned [**CoD IR**](../design/CoDIR.md) is the production compiler's intermediate representation of a program's semantic graph. An **elaborated** definition contains the complete meaning established in the receiving module world. A **verbatim** definition identifies unchanged content by a checked path. Both are resolved.

[Build and self-check](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/README.md#build-on-linux-x86-64) · [Compiler operations](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/booter/docs/CompilerPipeline.md#independently-selectable-compiler-operations)

## User context

| Related terms | Worked example |
| --- | --- |
| [Loan](#loan) · [Runtime target aliasing](#three-kinds-of-aliasing) · [Bits transfer](#transfer-and-rebinding) | [Value and borrowed results](IdiomaticCoD.md#choose-the-result-contract-before-choosing-the-receiver) |
| [Module world](#module-world-and-tls-world) · [Method family](#method-family) · [Handler](#handler) | [Current and replayed bindings](IdiomaticCoD.md#choose-which-dynamic-context-an-operation-should-observe) |
| [`here`](#here) · [Full scope](#full-scope-and-return-destination) · [Completion](#cleanup-and-completion) | [Return destinations](IdiomaticCoD.md#preserve-the-intended-control-destination) |
| [Owner](#owner) · [Swarm](#actor-go-process-and-swarm) · [`chan`](#chan-and-packet-region) | [Launch and message transfer](IdiomaticCoD.md#hand-work-to-a-child-or-send-a-packet) |

## Design and implementation context

### Binders and equations

A **binder** introduces a parameter in a scope. **α-renaming** changes its name and the uses it binds while preserving every binding. **α-equivalence** ignores such spelling differences. A **capture-avoiding substitution** applies a known assignment without letting an inner binder capture a free name in the replacement. For example, substituting U for X in `∀U. C(X,U)` gives `∀V. C(U,V)` with fresh V. The formulas here are discussion notation.

**Matching** solves only for variables in a pattern against a given target. Matching `CrossComparable[?A,?B]` to `CrossComparable[Parcel,Limit]` finds the two types. **Substitution** then applies that answer wherever the parameters occur. **Unification** solves equations that may have **flexible metavariables** on either side. For an ordered pair, `(?A,Limit) = (Parcel,?B)` gives the same answer. A **rigid parameter** must remain arbitrary in the current check.

For [implementation checking](#generic-calls-and-implementations), keep required owner roles L and R rigid. If the parcel uses S and the limit uses T, their uses establish the **binder correspondence** L ↔ S and R ↔ T. Adapting a private list T,S to public L,R requires a **binder permutation** of independent roles. Merely renaming the first binder keeps it first. Public positions and labels remain observable. With only S for both inputs, solving `?S = L` leaves `L = R` unjustified. A call can still supply the same owner twice.

### Reduction and equality

A **reduction** or **rewrite** takes a directed step under a stated rule. **Normalization** seeks a normal form under specified rules. **Conversion** in a calculus relates expressions by its equations, allowing steps in either direction. **Definitional equality** is the equality the system recognizes by definition. State which equations it admits. An ordinary argument conversion such as numeric widening has a separate meaning.

In [ordering](../spec/libraries/Ordering.md#relations-between-the-four-heads), `CrossComparable[T,T] reduces to Comparable[T]` restricts a binary head to its **diagonal**. The head arity drops from two to one. Both sides have one distinct pattern variable. The left pattern is **non-left-linear** because T occurs twice. It tests identity and cannot force independent A and B equal. Reduction need not shrink an expression. The [acyclic graph of heads](../spec/Calls.md#knowhow-relations) gives a decreasing order along declared relations. Circular proofs through bodies or conditions require separate checks.

When comparing models, name the expression being reduced. **Term β** substitutes an argument into a term. In [System F](https://www.cl.cam.ac.uk/teaching/1718/L28/01-lambda-notes.pdf#page=13), applying a polymorphic term to a type can also reduce to a term. **∀-elimination** types the application by instantiating its result type. In [System Fω](https://pauillac.inria.fr/~remy/mpri/cours-fomega.pdf#page=11), **type-operator β** reduces a type expression to a type expression. None of these analogies grants **η-equivalence** between a CoD callable and a forwarding wrapper. Check the receiver, effects, lifetimes and cleanup.

### Phases, facts and traversals

A **producer** records a fact and its dependencies for a revision. **Fact completion** derives further information. A **consumer** uses those facts. Runtime [completion](#cleanup-and-completion) concerns control flow.

A **phase** is a unit of compiler work. A **traversal** visits nodes and edges in a graph. Phases can share a graph while requiring different traversals. A shared traversal must preserve each phase’s inputs, visitation and stopping conditions, results and diagnostic order.

[Compiler pipeline and fact dependencies](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/booter/docs/CompilerPipeline.md#replacing-the-booter-pipeline) · [Callable results](../design/CallableResultInference.md#results-of-proc-func-and-here-bodies)
