# Global Variables Done Right: Module Worlds and TLS Bindings

*显式组合，动态上下文 · Explicit composition and dynamic context*

Design revision 41 · 2026-11-30


## Explicit lifetimes, without closures

**CoD has no closure abstraction.** An ordinary function value selects capture-free code. A here body can use the original lexical slots for the duration of its supplying activation. Neither can extend a lexical lifetime.

Lexical scopes give direct access its well-nested lifetime. The compiler proves the lifetime of each slot and of its current target separately. Forwarding a here body through nested synchronous calls preserves both obligations. Ordinary arguments and explicit owner transfers follow their own contracts.

Shared mutable variable state across dynamic call contexts must use explicit, formally specified and statically checked dynamic scoping, with a tracked owner such as `in @region_owner` or H-561's declaration-scoped `in O where {owner O}` supplied by the installed target. The latter admits proved lexical and ordinary regional owners without installing an owning-region symbol. Capturing or replaying a symbolic reference preserves the selected target and actual owner, not an immortal TLS slot. Hidden saved bindings and restoration are subject to the same lifetime proof. Merely assigning a value to a symbolic binding cannot legitimize a dangling reference. D-10 owns supported declaration/installation forms; lexical-owner borrowing alone does not introduce local symbol declarations or a new owner-binding syntax.

**Declared place aliasing is explicit; runtime object-identity aliasing through independent ref/ptr slots is allowed without an alias declaration. CoD introduces no implicit variable-slot aliasing.** “Compile-time aliasing” may denote the declared source-contract layer; it does not require the selected address to be known at compile time. An explicit `var a -> items[i]` may select its place at runtime. Runtime target equality may be statically proved in particular cases, but need not be; owner/access/lifetime rules still govern every use. Unique owners and readonly access do not establish exclusive access or disjoint targets. Optimization must preserve legitimate target and place overlap. The [alias glossary](CallableViewsAndCaptures.md#alias-terminology) is authoritative: compiler-facing discussions, documentation, comments, diagnostics and interface names must state declared place aliasing, runtime target aliasing or name/identity aliasing; unqualified alias/aliasing is not a substitute.

**Compiler developer rule.** Keep declaration identity, slot and selected target distinct. A here body can directly rebind the supplier’s mutable ref slot. An independent ref parameter has its own binding. A storable function cannot retain either slot. Resist promoting a frame or introducing a hidden mutable cell to accept an escaping body.

Do not repair an invalid escape by boxing a lexical variable, retaining a frame, reference-counting a hidden shared cell or extending a whole lexical owner. Heap backing for valid scope-owned values is permitted, as are stack/register allocation and copy elimination that preserve observable behavior. Physical allocation or delayed allocator reuse does not change logical scope exit. Internal references must remain valid and owned backing must be released on normal and exceptional paths. OOM is an exceptional allocation outcome, not a reason to substitute shared mutable captures for value semantics.

A dynamically scoped resource can be hidden, replayed and restored while its actual owner remains live; these operations neither prolong nor duplicate ownership. Existing explicit region transfer remains separately checked. Actor scheduling, continuations and detached callbacks need their own qualified lifetime contracts; this vision grants no asynchronous escape mechanism. The [callable contract](CallableViewsAndCaptures.md#language-model-no-closure-abstraction) specifies capture distinctions and acceptance, and the [storage refactor](RegionalAndLexicalStorageRefactor.md#captures-tls-native-interfaces-and-persistence) carries the same rule into owner/locator lowering.

## No C++ object copy/move model

H-567/H-568 makes operation responsibility explicit: CoD has no C++-style object copying/moving semantics. Pure bits transfer, reference binding, owned-region responsibility transfer and dedicated callable-view construction/capture retain their own contracts. Graph transfer explicitly constructs/maps a destination graph; lexical placement, relocation or return syntax does not silently duplicate or move objects. Compiler byte operations do not grant source permission. Callable-view values use lexical-scope storage under H-563 and cannot enter regions; dynamic symbolic bindings retain their established lexical/borrowed lifetime constraints. Return-only structural result types and named mapping to independent lexical variables are reviewed in [D-22](ConstructionAndAcquisition.md#structural-result-types--return-only-proposal).

## Two complementary worlds

“Global Variables Done Right” includes both **independent module worlds** and **typed dynamic bindings across modules**. The module-world architecture is part of the vision itself, not merely an implementation detail of TLS.

| Part of the vision | Semantic contents and responsibility |
| --- | --- |
| Each module's dedicated world copy | Types, functions/procedures, overloaded methods, module bindings and related semantic information/values. A module explicitly exports what receivers may integrate. Information about identical imported identities merges in the receiver's own world; source worlds remain independent. |
| Each Actor's typed dynamic-binding collection | Typed symbolic bindings. Bits payloads live directly in TLS; non-bits object references point into regions supplied by region symbols and retain their lifetime dependencies. Symbol identity S and declared type identity T remain distinct; a compatible value may originate from another module-world copy without importing that world into TLS. |

Each go process starts with fresh initial TLS on its dedicated OS thread. If a swarm reuses a worker, the next entry observes initial bindings. A parent installation of a symbol supplies no binding to the child, even when both select the same symbol identity. The child can install its own value. Module initialization and shutdown ownership remain separate. [Go process launch](SymbolicDynamicScope.md#go-process-launch)

The worlds do not model the same set of entities. A type or callable in a module world is distinct from a typed symbolic binding. Symbol identity, type identity, the value's identity/address and its originating world are separate facts. Different local names for the same symbol reach the same TLS entry; different symbol identities do not collapse because their names match.

For example, worlds A and B may each supply a value whose type has identity T. A symbol S declared with type T may point to A's value, then be rebound to B's compatible value. Its type obligation is checked by identity compatibility, not by comparing the addresses of the worlds' type information. This rebinding merges neither world and transfers no region ownership merely by changing visibility. Existing lifetime, capture and effect-transfer rules still apply.

The module world is closer to Julia's semantic runtime environment than to a declaration index alone. The essential CoD distinction is independent module world copies. Julia's documented global method/binding state and task-local world-age visibility do not provide that same architecture, and its world-age mechanism is not CoD's TLS pointer set. [Julia world-age model](https://docs.julialang.org/en/v1/manual/worldage/) · [Detailed CoD inventory](ModuleWorlds.md)

Module integration and dynamic rebinding have different combination laws. Integration composes selected semantic information by identity and explicit export. Effects change the current bits payload or reference under a symbol and restore preceding bindings as scopes end. Scoped handler snapshots and referenced regional payloads keep their own semantics; TLS is not another type/method catalog or a copy of every payload it reaches.

A module constructs only its own module world. Cross-module world editing is impossible at compile time and runtime: source exports are read to construct receiver-local information, without rewriting the source. Compilation determines the flattened TLS shape and declared type constraints. Runtime effects change and restore the typed bindings within that shape, using `<-` for bits/ownership transfer and `=` for object-reference rebinding. A reached handler definition installs a symbolic procedure. Binding a value from another module-world copy does not permit editing that world (H-245).

H-236 requires the architecture before local lookup repairs. Receiver-owned construction, identity-based composition and runtime binding must remain coherent. No cross-module world editor or TLS editor-target protocol belongs to this vision; ordinary CoD calls do not expose internal construction or invocation machinery.

## Definitions, values and execution

A symbol object carries identity and meaning in the selected module world. For a callable, that meaning includes its contracts and methods. Defining or extending those methods is semantic construction; it does not capture current execution state or install a TLS binding. A reached handler definition takes a snapshot of its required symbolic bindings and installs the handler for its scope.

```cod
symbol @reader:proc()->u64
effect @reader() -> u64 { return @gain }
val result <- perform @reader()
```

Module selection establishes which family a definition uses. Ordinary lexical procedures can be called by name. A symbolic procedure can be invoked through its installed binding. [Definition-installed effectful procedures](SymbolicDynamicScope.md#definition-installed-effectful-procedures)

Installed handlers preserve families and use actual argument types to select methods, including through abstract interfaces. Whole-program compilation prepares the admitted alternatives before execution; direct method selection is an optimization. This lets business code retain abstraction and module interpretation without depending on whether the compiler can specialize a particular call. [Canonical world model](ModuleWorlds.md) · [AOT execution preparation](AheadOfTimeExecutionPreparation.md)

At startup the entry’s selected symbolic procedure families can supply the initial dynamic handlers. A missing default-TLS capture leaves selection valid and permits explicit installation later. The same test applies to the entry’s extended family. See [entry procedure family defaults](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults) and [dependency initialization writes](AheadOfTimeExecutionPreparation.md#entry-installation-and-unused-dependency-code).

## Shared vocabularies, independent worlds

H-242 makes vocabulary modules the common identity origin for symbols, types and their method collections. Types are primarily abstract, with a small number of supporting ADTs as needed. Shared method/callable identities and signatures make the vocabulary a semantic contract, rather than only a list of dynamic variable names.

Modules selecting the same resolved vocabulary retain those identities in their separate world copies. The common identities support both module-local information merging and TLS type compatibility across values originating in different worlds. Aliases do not change them; separate definitions or package versions remain distinguishable. Shared identities do not imply a shared mutable method table or world.

Vocabularies follow explicit export and re-export rules. Declaring a typed symbol supplies its identity/type, not a default dynamic binding. The detailed [vocabulary inventory](ModuleWorlds.md#vocabulary-modules-establish-shared-identities) separates these identity declarations from method-head implementation choices, which remain part of the architecture review.

## Scoped execution context

See [Symbol declarations and scoped installation](../spec/Calls.md#symbol-declarations-and-installations).

The TLS side of the vision supplies dynamically scoped execution context. At the language level, a symbol such as `@gain` works like a named register. Its identity is fixed, and its value comes from the active execution context. `effect @gain <- value` transfers bits into its TLS payload, installs a scoped binding and yields void. Object-reference symbols use `effect @target = object` and may select different live targets under their declared owner constraints; H-561's owner-parameter form also admits lexical and ordinary regional owners. Leaving that scope restores the prior binding; an established dynamic region resource cannot be consumed or emptied by extracting its ownership. Procedures can use these registers across calls, while functions use explicit inputs and lexical constants and may edit reachable memory without accessing those registers. [Symbol identity and bindings](SymbolicDynamicScope.md#symbol-identity-variable-identity-and-compiled-location) · [Callable kinds](SymbolicDynamicScope.md#functions-and-procedures)

`perform` uses the selected procedure’s captured bindings. `behave` runs it with the current bindings. If the reader definition activates with `@gain` equal to 1 and the caller later binds it to 7, `perform` reads `1` and `behave` reads `7`. Both leave the caller’s binding at `7`. A regional reference capture preserves the reference value and its owner association; it neither freezes the referent nor extends the region’s lifetime. Later reads see the referent’s current contents, and writes through it survive binding restoration. [Capture semantics](SymbolicDynamicScope.md#captured-values-and-call-behavior) · [Regional lifetimes](SymbolicDynamicScope.md#storage-carriers-capture-types-and-lifetime)

For a captured whole-region resource, temporary visibility does not transfer ownership. If the caller has R2 under an identity and `perform` exposes captured R1 under it, R2 keeps its owner throughout. Removing the shadow exposes R2 again and does not release R1. Destruction belongs to actual owning-scope exit. [Resource shadowing](SymbolicDynamicScope.md#regional-resource-capture-preserves-owners)

This gives user programs an ISA-like way to design execution protocols. In the supported whole-program model, CoD resolves the selected callee and checks the required bindings, types and live regional references along the demanded call paths. The program defines what those values mean and what sequence of operations is valid for the domain. For example, a simulation step can bind its source and destination frame references. The program is responsible for reading frame A, writing frame B and swapping their roles only after the update completes. [Whole-program checking](SymbolicDynamicScope.md#call-path-binding-checks) · Application validation plan (planned steady-snn repository)

## Binding presence is not business optionality

A resource symbol can declare a direct region-reference type. H-181 prohibits moving ownership out and WPO rejects an access without a supplied binding; the language need not insert Maybe. The design also permits a deliberate `symbol @x :: Maybe<SomeRegion>`: bound absence is a business value, whereas an unbound @x is still a compile error. General sum construction/matching and this illustrative type spelling are not implemented. Declaring the symbol does not establish either a region or an absent value. Shadowing and captured perform preserve the underlying resource owners in both cases. [Typed binding contract](SymbolicDynamicScope.md#binding-availability-and-optional-resource-values)

## Synchronous acceptance

Earlier compiler support, implementation entry points and validation commands are recorded in the archived source capability reference (planned `e-wrks/cod-seed`). Language requirements in this document remain subject to their recorded qualification; examples specify acceptance targets, not evidence that every target is implemented.

Acceptance must preserve nominal identities, explicit publication, independent receiving worlds, captured/current call contexts, exact cleanup and scoped TLS restoration. Module construction determines definitions; runtime binding changes do not edit method sets. Synchronous acceptance does not establish Actor scheduling or packet lifecycle.

## Actor direction and region holding

An Actor receives messages through statically typed chan. A regional work package could carry a user-defined root, inputs and a typed description of computation. The receiving Actor supplies its interpretation and execution context. The message type answers which payloads are admitted; region holding and transfer answer who may access their storage and who releases it. Actor, chan, a network session and a native OS process are distinct identities. [Actor contract](SymbolicDynamicScope.md#actor-concurrency-direction) · [Network and cluster research](ActorChannels.md)

| Established boundary or open design | Acceptance target |
| --- | --- |
| Actor execution and static message typing | Reject an incompatible payload and demonstrate independent dynamic bindings in two Actors, each on its dedicated OS thread. |
| Fire-and-forget sending with systemic-fault feedback | Ordinary loss produces no delivery report; a fault expected to compromise subsequent sending is reported under a specified classification policy. |
| Region holding and transfer | Specify holders and access at each stage, including systemic fault and abandonment. An admitted exclusive handoff preserves graph sharing, revokes stale sender access and permits receipt after sender scope exit. |
| Work-package interpretation | Define the admitted protocol and the receiver's effects; exercise the same work description under two receiver contexts. |

## Actor implementation readiness

The execution mapping is settled: one Actor runs on one dedicated OS thread with isolated TLS. The remaining work is a typed chan and lifecycle contract, followed by its bounded implementation review. [D-32](ActorChannels.md) supplies network and cluster workloads to test these choices. The sources describe semantic requirements; a queue or native thread alone does not establish them.

| Established boundary | Consequence for an Actor increment |
| --- | --- |
| Actor identity, dedicated execution thread and isolated dynamic context | Actor entry must establish the intended bindings and owners; exit must account for them. No shared-worker context switch is needed for the selected model. |
| Independently modeled, statically typed chan ends | Check the message family and direction at each end. Model the formal pipeline roles once CoD has higher-kinded type synonyms. |
| AKCP over UDP for remote regions | Admit a complete validated region to the receiver. Account for incomplete regions and apply backpressure as assembly or ready queues consume capacity. |
| Fire-and-forget sending except for qualifying systemic faults | Ordinary loss needs runtime disposal, not a delivery receipt. Fault classification and its owner postcondition remain explicit design questions. |
| Existing region and reference contracts | The handoff must preserve graph identity/sharing, actual owners, source consumption and valid access through every outcome. |
| Scoped here and non-storable proc definitions | Both forms supply explicit inputs to the child. The entry procedure receives owners through its parameters. The block receives them through its owner list. Ordinary synchronous here calls still use their defining activation. |
| Ordinary cleanup and exception contracts | Actor termination, waiting operations and native faults need defined integration; existing synchronous cleanup is not an asynchronous cancellation protocol. |

### Proposed first executable milestone

A candidate first milestone uses two Actors in one native OS process, with one dedicated OS thread for each Actor. It must demonstrate isolated bindings and the selected typed-chan owner transitions. Queueing, receiving, waiting and shutdown still need their own contract. The 1:1 mapping does not select queue order, capacities or a global serial-handler policy.

Use one declared regional work-package protocol and receiver entry bodies whose input and effect requirements can be checked. A receiving Actor invokes its own implementation under the required live owners. Use the [two swarm-targeted launch forms](SymbolicDynamicScope.md#go-process-launch) when starting a new go process. Endpoint carriers and the wire envelope remain open. Runtime envelope bookkeeping grants no user record a direct pointer into another region.

Exclusive whole-region handoff is a useful first candidate because it preserves internal sharing without sender mutation after completed handoff. In one address space, transferring system responsibility need not move payload bytes. Wire transport has separate byte, validation and compatibility costs. The [holding review](GraphGrainedMemoryManagement.md#actor-holding-and-transfer-review) compares the lifetime obligations without selecting the system-fault outcome.

The milestone should include a controlled loss path as well as delivery, account for all retained payload storage and preserve the sender's fire-and-forget observation. A separate controlled systemic fault should exercise the selected error and ownership policy. A received result, if the workload requests one, is an application message; it is not evidence that the send primitive provides acknowledgements.

### Work that can proceed and decisions before implementation

The [research questions](ActorChannels.md#decisions-to-discuss-next) are concrete enough to compare source-level alternatives. Close each affected contract before implementation review under AGENTS.md.

| Decision still needed | Workload that distinguishes the alternatives |
| --- | --- |
| Endpoint identity, receive authority and transfer of reply routes | A REPL request carries a response route; multiple workers share a collector whose lifetime is owned elsewhere. |
| Exact send boundary and systemic-fault ownership | Compare retained-source rejection, an intrinsic returned owner and consuming disposal while preserving H-262/H-263. Ordinary loss returns no per-message outcome. |
| Queue resources, waiting and close/drain | A slow receiver, bounded storage, late sends and Actor exit must have defined retention and release responsibilities. |
| Actor entry, module lifetime and dynamic resources | Two Actors share semantic identities without sharing current bindings or implicitly duplicating module initialization. |
| Failure, cancellation and shutdown | Distinguish a lost stop request, an observed response, completed cleanup and native failure of the hosting OS process. |
| Region framing on AKCP and application reliability | The same typed request runs locally and remotely. Validate an entire multi-record region before remote publication and use application-defined replies, attempts and settlement. |

H-180/H-181 preserves captured and hidden dynamic owners and prohibits extracting them. Message ownership is separate from effect replay. H-262 makes a transferred ordinary source statically unavailable without implicit null; H-263 preserves local views only while the new holder permits access. A returned packet, if admitted for systemic-fault recovery, would not automatically restore the original name or revoked views. The exact recovery contract remains open.

Acceptance should send an admitted shared/cyclic graph, end the sender scope before receipt, run the work under two receiver contexts and account for one responsible holder at every stage. Rejection cases include an incompatible payload and stale references through ordinary or dynamic paths. Close/exit and fault cases must account for retained messages without promoting local acceptance to reception or completion. Supervision, persistence and arbitrary saved continuations remain separate extensions; the dedicated-thread decision does not select them.

## Dynamic value categories and lifetime

H-482 admits region-symbol-backed interior references, and H-561's owner-parameter form adds proved lexical and ordinary regional targets, alongside inline TLS bits. All selected references preserve their actual owner through save/capture/restoration; no owner is implicitly installed or retained. Whole-region resources and statically selected procedures keep their respective ownership/capture contracts. The [regional analysis](GraphGrainedMemoryManagement.md#proposed-dynamic-value-boundary-and-soundness) distinguishes rebinding a TLS reference from changing regional graph edges or owning the region. A known procedure body does not make its captured resource instance immortal.

Borrowed-result branches and folds require a live actual-owner association; escaping a nested region or joining incompatible owners is rejected. A new dynamic resource may shadow another, while each owner stays tied to its acquisition scope. Ordinary packet-owner outcomes require their own contract.
