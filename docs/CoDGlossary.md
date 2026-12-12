# CoD glossary

## General context

| Subject | Terms |
| --- | --- |
| What runs, and where names come from | [Project and tools](#project-and-tools) · [Modules and identity](#modules-and-identity) · [Compiler stages and profiles](#compiler-stages-and-profiles) |
| What a value denotes | [Types and families](#types-and-families) · [Numbers and collections](#numbers-and-collections) |
| Which storage an operation can affect | [Regions and graphs](#regions-and-graphs) · [Bindings and access](#bindings-and-access) · [Aliasing](#three-kinds-of-aliasing) · [Transfer and rebinding](#transfer-and-rebinding) · [Construction and reuse](#construction-and-reuse) |
| Which code runs, with which obligations | [Binding and dispatch](#binding-dispatch-and-call-entry) · [Callables and effects](#callables-and-effects) · [Control and cleanup](#control-and-cleanup) · [Concurrency](#concurrency) · [Native interfaces](#native-interfaces-and-representation) |

### Project and tools

**CoD** names the language. The production command **`cod`** (Compile on Demand) compiles an entry for the host and runs it immediately. **`cfe`** (Compile for Ever) builds an optimized executable for later use on the host or a supported cross target. **`codup`** installs the toolchain, including the native tools and target components used to build packages. The planned `e-wrks/cod` repository owns `cod`, `cfe`, the package manager `codp`, and the source formatter `ffe` (Format For Ever). The planned `e-wrks/cod-mate` repository owns `codup` and editor tooling.

### Modules and identity

**Package, namespace, module, command entry.** A package is a dependency and versioning unit. A Git package is identified by its Git repository URL and stable branch. A local worktree can supply the sources for that package to a build. [Package identity and worktrees](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies)

A namespace groups modules and nested namespaces. In the default production layout the project directory is the source root. Selecting a command namespace, such as `dispatch`, selects its `__main__.cod` and its dependencies. Other commands in the package can share ordinary modules. Each entry is an execution root and cannot itself be imported. [Project layout](../design/CodProjectStructureAndPkgMgmt.md#default-production-project-layout) · [Entry selection](../design/ModuleWorlds.md#packages-namespaces-and-entry-selection)

**Dependency alias.** A local name for a resolved package, for example `legacy` for the old stable branch in a migration project. It selects the package in which to look up a module. An export rename such as `FilingRecord as LegacyFilingRecord` names a declaration from the selected module in the caller’s scope. [Dependency alias rules](../spec/Modules.md#dependency-aliases-for-coexisting-branches)

**Module world, TLS world.** Each module has its own semantic environment, its *module world*, with the symbol identities, types, callable contracts and methods it defines or integrates. The *TLS world* is the flat set of typed symbolic bindings in the current thread’s thread-local storage (TLS). A symbol can hold independent bits or a permitted reference to storage under its actual owner. Two modules can agree on an effect symbol’s identity and invoke whichever binding is active for it. [The two worlds](../design/ModuleWorlds.md#the-two-sets-of-entities)

**Vocabulary module.** A module that defines names for others to share, such as a type or an effect symbol. Importing the same identity through two paths preserves it, even under different local names. Two modules that independently define the same spelling introduce separate identities. A `mixin` takes effect in its importing module. Code intended to share an identity across mixins can obtain it from a vocabulary module. [Shared identities](../design/ModuleWorlds.md#vocabulary-modules-establish-shared-identities)

### Types and families

**Bottom type (`⊥`).** A type with no values. As a callable result it means “never returns normally.” For example, after selecting `exit` from `"os"`, a call to `exit(64)` has no normal successor. Its host procedure defines what happens to the process. A callable returning `void` can complete normally without a payload. [Result contract](../design/CallableResultInference.md#the-bottom-result)

**Abstract type, concrete data type.** An abstract type names a nominal interface to which concrete types can conform. A concrete product or sum declared with `data` specifies a representation. For example, `Reuse` names the shared interface and a library’s storage manager supplies a concrete representation. [Abstract types and data declarations](../design/DomainLanguageDesign.md#abstract-types-and-data-declarations)

**Nominal conformance.** A visible declared relation lets a type satisfy an abstract type constraint. An adapter with extension authority can publish that relation and the implementing members on the same concrete type identity. For example, a path exception can implement `DiagnosticRenderable` and supply `.emitRepr()`. A method with that spelling alone suffices only for the applicable direct call. [Named library capabilities](../spec/Storage.md#named-library-capabilities)

**Algebraic data type (ADT), product, sum, alternative.** A product has fields that coexist in each instance. A sum holds one of its declared alternatives at a time, along with that alternative’s payload. Here `Shipment` is the sum type. The data constructor names `Queued` and `Dispatched` select alternatives in `make` and identify them in a pattern. `Queued` is fieldless and `Dispatched` carries a carton count. [Named sums](../design/DomainLanguageDesign.md#named-sum-constructors)

```cod
export data Shipment
  = Queued {}
  | Dispatched { cartons:UInt64 }
```

**Typed enum, member, backing type.** An enum declares a closed set of payload-free values with fixed-width integer codes. Each member belongs to its nominal enum type. Two names in the same enum can denote one member. Two enum types with the same backing type and codes retain distinct identities. [Enum values and aliases](../design/TypedEnums.md#declaration-and-value-identity)

**Type family, type application, member type, instance.** Use *type family* for `deque`, declared by `data deque[T]`. `deque[T]` in a generic method is a type application. `deque[UInt64]` denotes a concrete member type, and `make deque[UInt64]()` constructs an instance. The defining family and its ordered canonical arguments determine member identity, including an element mode when the head declares one. In kind terminology, `deque` is a unary type constructor of kind `Type → Type`. [Type families and member types](../design/DomainLanguageDesign.md#type-families-and-member-types)

**Type family specialization.** A narrower head describes a group of member types. For example, one specialization can provide fields, constructors and generic methods for both value and required-reference elements. Each member keeps its own element semantics. The full head determines whether a nullable element member exists at all. A family can also specialize on a compile-time callable kind. Constructor overload resolution can infer a concrete member when the written operands determine it. [Member type inference in make by ctor](../spec/Storage.md#member-type-inference-in-make-by-ctor) · [Specializations and field selection](../design/DomainLanguageDesign.md#type-family-specializations)

**Method family, method.** A method family groups callable methods under one identity. The family visible at a call determines which overloads can participate. Dispatch selects a method for that call. For a type family such as `Maybe`, `Maybe[UInt64]` is a member type and `Just` is a sum alternative. These terms distinguish choosing a type, choosing a representation within a sum, and choosing code to run. [Callable families](../design/ModuleWorlds.md#callable-families-and-explicit-installation) · [Type families](../design/DomainLanguageDesign.md#type-families-and-member-types)

**Knowhow** is a named constraint on one or more types with required free operation families. An **implementation block** contributes those operations for specified type arguments in a selected module interpretation. For example, `CrossComparable[String,R]` relates two operands whose authors may be independent. A **nominal conformance** such as `R <: Iterable[Rune]` establishes a property of R and the required receiver behavior. [Knowhow contracts](../spec/Calls.md#knowhow-constraints-and-free-operations)

### Regions and graphs

**Region, root.** A region holds storage for a graph of objects with a common lifetime. A root is a named field through which CoD accesses an intrinsic structural region. Direct pointer edges in a regional graph stay inside that region. [Regional ownership](../design/RegionalOwnership.md) · [Region roots](../design/GraphGrainedMemoryManagement.md#structural-region-definitions-and-variable-storage)

**Owner root requirement, root binding.** A requirement such as `ref reuser:Reuse` describes a root the placement owner must supply. The container’s root binding records which actual manager satisfies that requirement for this instance, under the checked owner and access rules. If the source root is rebound, existing containers keep their selected manager. [Owner root binding at placement](../design/RegionalOwnership.md#owner-root-binding-at-placement)

**Structural region, nominal region.** A structural requirement names the roots a region must provide and admits additional roots. An opaque nominal `region type` matches by exact declared type identity. It exposes no CoD roots. Its constructors and methods form the CoD interface. The nominal region implementation controls its private representation. [Structural regions](../design/GraphGrainedMemoryManagement.md#structural-region-definitions-and-variable-storage) · [Opaque nominal regions](../design/GraphGrainedMemoryManagement.md#opaque-nominal-region-types)

**Directed graph admitting cycles (DCG), regional GADT.** A DCG can contain shared nodes and cycles. Two catalog entries can lead to the same stock record. A *regional GADT* is a regional graph organized using generalized algebraic data types. In the project charter, typed nodes and edges can represent domain concepts, facts and programs that operate on them. DCG describes the shape of the graph and regional GADT describes how its contents are typed. [Catalog graph](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md) · [Regional semantic platform charter](../design/RegionalSemanticPlatformCharter.md)

**Disk-backed memory region (DBMR).** A storage technique for keeping a regional graph on disk in a form that can be opened and accessed in memory. In “open a DBMR,” the term denotes an image made with that technique. Relative references can preserve sharing and cycles when the image opens at another base address. A nominal region implementation may choose DBMR or ordinary RAM. Persistence and transaction guarantees come from the particular interface. [DBMR terminology](../design/GraphGrainedMemoryManagement.md#dbmr-as-a-storage-technique)

**Domain-Specific Database Solutions (DSDS), High Level Virtual Machine (HLVM).** A domain-specific database uses the domain’s types, access paths and operations to serve its workload under a stated storage and update contract. An HLVM interprets programs in a domain’s instruction vocabulary. In the warehouse research example, the client builds a reservation program as a typed graph and the server’s HLVM runs it against stock. [Database service example](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md#send-a-dml-program-to-the-records-it-changes) · [Domain instructions and their interpretation](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md)

**Owner role, actual owner.** The actual owner is the particular live instance on which storage or a loan depends. It can be a lexical scope, a region, or an owning native handle. For example, a borrowed `ModuleView` depends on the specific `LLVMSession` that owns it. A signature uses a role such as `O` to express an owner relationship. Formals sharing `O` must agree on the actual owner at that call. Access to a target, authority to allocate, and responsibility to release are separate parts of the contract. [Regional ownership and access](../design/RegionalOwnership.md) · [Native handles and their owners](../design/NativeInterop.md#declaring-and-borrowing-native-handles)

<a id="owner-and-payload-addresses"></a>

**Owner address, resolved payload address.** A C adapter may retain an opaque address for the actual owner’s control record while the loan is live. For a location in CoD-managed storage the adapter passes C the selected target’s byte offset from the owner’s backing base. C resolves the payload address for immediate use. An intervening callback ends that raw use at any nesting depth. A region’s current base is a payload address even when the selected offset is zero. [C loan example](../design/NativeInterop.md#regional-loans-across-callbacks)

**Backed graph pointer.** A stored `ref` or `ptr` field locates a target within its own lexical or intrinsic regional backing. `ptr_bits` gives the width of the unsigned offset from the backing base. A magic prefix places every graph target at a positive offset. Null in a nullable field is zero. `max_backing_size` counts the entire logical region backing, including its header. [Graph layout](../design/RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout) · [Region options](../design/ConstructionAndAcquisition.md#arguments-to-built-in-region-construction)

**Native C virtual owner.** In the native address space, an absolute C pointer locates native storage. The actual supplying resource and the live loan determine which target can be accessed and for how long. The intrinsic owner written `in handle` is read-only and has no reuser. Written `in crt` selects the separate process-lifetime C runtime heap, with one fixed `crt.reuser` root. The author must release each whole allocation and respect its lifetime. A native handle payload is opaque to CoD. [Source bytes and line records](../design/NativeInterop.md#native-c-as-a-virtual-owner)

**Relocation, relative locator.** Relocation changes where the backing is mapped while preserving the logical graph. A relative locator identifies a target in that backing independently of its current base address. Reopening a DBMR elsewhere can therefore preserve two edges to the same object. [DBMR storage](../design/GraphGrainedMemoryManagement.md#dbmr-as-a-storage-technique) · [Graph transfer](#transfer-and-rebinding)

### Bindings and access

**Place, slot, target, loan.** A place is storage selected by an operation. A reference slot is the place holding a target selection. The target is the object or place selected. A loan gives access to that target under its actual owner and access permissions. A loan can be used only while that owner is live. [Binding and target qualifiers](../design/RegionalOwnership.md#independent-binding-and-target-qualifiers)

**`val`, `ref`, `ptr`, `const`.** A `val` holds a value in its own storage. A readable `ref` selects a non-null target. A `ptr` can represent absence with null. Establishing a binding, initializing a target’s payload and permitting a write are separate questions. A fixed binding may still select a writable target, and a rebindable slot may select a read-only target. [Initialization, absence and access](../design/RegionalOwnership.md#separate-initialization-absence-and-access) · [Independent qualifiers](../design/RegionalOwnership.md#independent-binding-and-target-qualifiers)

**Lexical record (`view`).** A nominal group of fixed-size lexical bindings. In `view it := text.iter()`, the caller holds the record's source binding and mutable byte offset. The text stays in its actual owner. Borrowing the record lets a method advance that same offset. Explicit component delivery can create a second cursor with its own offset. [Lexical records](../spec/Storage.md#lexical-records)

### Three kinds of aliasing

| Term | What shares identity | What a later change does |
| --- | --- | --- |
| **Declared place aliasing** | `var a -> slot` gives a second name to the selected place. | A rebind of that reference slot is visible through either name. |
| **Runtime target aliasing** | Two independent bindings select the same target A. | A write to A is visible through both. Rebinding one slot to B leaves the other selecting A. |
| **Name/identity aliasing** | A local spelling, such as a renamed import, denotes an existing declaration. | A type selected under the new spelling retains its nominal identity. |

Use the qualified term when a claim depends on which identity is shared. [Alias terminology](../design/CallableViewsAndCaptures.md#alias-terminology)

### Transfer and rebinding

| Operation | What happens |
| --- | --- |
| **Bits transfer** | Reads an initialized pure-bits payload and writes the value into destination storage. The transfer leaves the source available and gives the destination the transferred value. |
| **Reference binding or rebinding** | Selects a target for a slot and preserves that target’s actual owner and access. |
| **Target write** | Changes the payload at the selected target. Other references selecting it can observe the change. |
| **Ownership transfer** | Changes who holds responsibility for the resource and its eventual release. Objects in a transferred region retain their identities. |
| **Graph transfer** | An explicit operation constructs or maps objects into a destination graph. Its contract specifies what happens to sharing and cycles. |

For example, binding a reference to a graph root selects the existing root. A library that promises an independent copy of the graph must specify how it performs graph transfer. [Operation terminology](../design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)

### Construction and reuse

**Make by ctor, make by init.** `make deque[UInt64]()` selects a constructor, including when there are no written arguments. Braces supply an initializer, as in `make Dispatched { cartons <- 2 }`. For a product or selected sum alternative, a declared ctor in the applicable view requires construction through a ctor. A fieldless alternative with no ctor can use `make Nothing in r`. [Construction forms](../design/ConstructionAndAcquisition.md#make-by-ctor-and-make-by-init) · [Named sum alternatives](../design/DomainLanguageDesign.md#named-sum-constructors)

**Spare, destructive reuse.** Offering an object for reuse applies its defining type’s field policy. For example, `reuse Page { bytes }` selects the backing reached through `bytes` along with the page’s own storage. The concrete **reuse manager** implements `Reuse` and manages available storage. Destructive reuse begins when the storage is repurposed. The caller must initialize the new occupant before reading it. Access through an older typed reference after repurposing has undefined behavior even if the owner is still live. [Reuse policy](../design/RegionalOwnership.md#intrinsic-field-selection-for-reuse) · [Initialization in reused storage](../design/ConstructionAndAcquisition.md#initialization-in-reused-storage)

### Binding, dispatch and call entry

**Type-qualified method.** A named `func` or `proc` selected through a type, as in `HolidayParcel::minimum()`. It takes the written arguments and has no instance receiver. A concrete body on an abstract type can be called or inherited. Cooperative `super::` continues in the C3 order of the qualified call. [Type-qualified methods](../spec/Calls.md#type-qualified-methods)

**Receiver-based OO dispatch and multiple dispatch.** The receiver and operation help select the eligible member families. Within a family, the actual types of `self` and the other arguments can decide which method runs. For example, a single shipping desk can quote a different price for a letter and a crate. A free call starts with lexical lookup. [Operation-specific lookup](../design/DomainLanguageDesign.md#how-receiver-dispatch-works)

**Override.** A *receiver override* specializes an inherited method on a child receiver. An *imported method override* supplies an implementation of an existing signature in an explicitly extended family’s receiving module. An *operator override* is the operator case. In a named OO method, `default name(args)` uses the preceding family view with the current `self`. `super.name(args)` starts at the lexical storage parent. [Override rules](../design/ModuleWorlds.md#imported-method-overrides)

**Name resolution, dispatch, operand preparation.** Resolution identifies what a written name denotes in its module world. Dispatch chooses the applicable method from the visible family. At execution the caller prepares the written operands in order. If an operand fails, earlier effects survive and the callee has yet to enter. Separate these steps when reporting whether a name was found, a call was ambiguous, or a selected call actually ran. [Names and identities](../design/ModuleWorlds.md#identity-records-aliases-and-publication) · [Call binding and argument order](../design/SymbolicDynamicScope.md#named-arguments-defaults-and-complete-binding)

### Callables and effects

**Function, procedure.** A `func` operates on explicit inputs and can write through an admitted writable input. A `proc` may also consult or install dynamic effect bindings. **Function value** (`func …`) means a capture-free function selection with its checked signature. **Functor value** (`func … in O`) binds a selected call operator to a particular initialized receiver under owner `O`. These are distinct callable types. [Functions and procedures](../design/SymbolicDynamicScope.md#functions-and-procedures) · [Function and functor values](../design/CallableStorageAndHereAccess.md#function-value-and-functor-value)

**Forwarding receiver.** A data receiver whose call operator forwards to a selected named callable. `own` on any method of a named ownerless family allows such a receiver to be constructed from the bare name in a compatible owner-bound context. [Forwarding receivers](../design/CallableStorageAndHereAccess.md#forwarding-receivers-for-named-callables)

**Effect symbol, installation, handler.** An effect symbol identifies a binding that can change with the dynamic scope. Installing a procedure handler for `@quote` saves the bindings its family requires. `perform @quote()` prepares arguments in the caller, then replays those bindings for the invocation. `behave @quote()` invokes the installed handler under the current bindings. Both retain live access to the handler’s lexical slots. A direct `@quote()` on a procedure symbol calls the lexically selected family. [Selection and installation](../design/SymbolicDynamicScope.md#lexical-selection-installation-and-invocation) · [Capture and replay](../design/SymbolicDynamicScope.md#captured-values-and-call-behavior)

**Bottom-returning here symbol.** A symbol such as `@endGame:here (GameResult) -> ⊥` identifies a scoped synchronous operation. Invoking it has no normal successor in the requesting helper. A single-brace installed body can return a game result to its lexical supplier’s caller. [Here symbols](../spec/Calls.md#bottom-returning-here-symbols)

**Entry default handler.** The handler established before module initialization for a symbolic procedure family selected by the command entry with `using` or `import`. The selected family must implement the symbol and fresh default TLS must supply its complete capture. If a binding is missing, the selection remains available and the application can activate the family later. [Entry defaults](../design/AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults)

**Family-wide effect requirement.** The set of dynamic symbols a visible method family needs from its caller after accounting for bindings installed locally at each use. Before 2.0 the checking rule takes the union across the visible methods, including transitive requirements. A call can therefore require a symbol used only by an unselected overload. Call execution still enters the selected method. [Checking family requirements](../design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20)

### Control and cleanup

**`here` parameter, supplied body, full scope.** A `here` parameter lets the receiver invoke or forward a supplied callable synchronously. Each actual retains its own lexical access and control destinations, even when two formals have identical signatures. In `() => { return x }`, `return` goes to the supplying callable. In `() => {{ return x }}`, the double braces introduce a full scope and the return delivers `x` to the invoker of that callback. [Supplied bodies and return destinations](../design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable)

**Offer, receiving header, feedback.** A generator offers values when it invokes `yield`. The loop’s receiving header says which offered components to receive and how to bind them. Feedback is the value delivered to that invocation when the supplied body continues. These terms also apply to the equivalent explicit call with a supplied body. [Generator and call reception](../design/RangedForAndGenerators.md#one-receiving-header-for-both-call-forms)

**`defer`, cleanup, completion.** A full scope runs its registered actions in reverse order on exit, including on failure. Module-level actions across selected modules share one reverse registration order at shutdown. In `defer init(r)()`, `init(r)` runs at registration and supplies the callable to invoke later. During cleanup, `if returning ()` observes both a pending bare return and normal void fallthrough. An escaping body exception takes the failure path. [Deferred work](../design/ExceptionControl.md#deferred-work-and-explicit-scopes) · [Module shutdown](../design/ExceptionControl.md#module-level-deferred-actions) · [Return state](../design/ExceptionControl.md#return-state-inspection-and-replacement)

**Checked exception, unchecked error, deferred failure.** `Error` is the unchecked branch of `Exception`. An ordinary call declared `throws Exception` requires a covering catch or a compatible caller declaration, even if its body happens to throw only unchecked errors. A failure escaping a deferred action enters the scope’s queue of deferred failures. A bodyless `defer catch` handles matching queued failures when cleanup reaches that registration. The original body exception follows its own propagation path. [Exception roots](../design/ExceptionControl.md#checked-exception-and-unchecked-error-roots) · [Declared obligations](../design/ExceptionControl.md#declared-handling-obligations) · [Exceptions during cleanup](../design/ExceptionControl.md#exceptions-between-deferred-actions)

### Numbers and collections

**Untyped literal, typed literal, `default`.** In `pick(1)` the untyped literal participates in dispatch. Once there is a unique candidate, its parameter supplies the expected type. Candidates still tied after ordinary specificity make the call ambiguous. `default` applies only after other inference is exhausted. `1:UInt32` specifies a type at the literal itself. [Dispatch before literal typing](../design/NumericLiterals.md#dispatch-before-literal-typing)

**Numeric brand, opaque brand, synonym.** `type Row =: UInt64` declares a numeric brand. Inherited arithmetic that produces `UInt64` under the backing rules returns `Row`. A wider numeric result requires explicit conversion. `data RowKey =: UInt64` declares an opaque brand. Its backing grants neither numeric literal matching nor arithmetic, and its author can define operators. `type Count = UInt64` introduces a transparent synonym for the same type. [Brand boundaries](../design/ScalarUnitsAndIndexTypes.md#numeric-and-opaque-brands)

**Unit of measure (UoM).** A unit is a named compile-time identity that says what a scalar quantity measures. Given a declared unit `Length`, both `UInt32(Length)` and `UInt64(Length)` carry that unit. The representation width belongs to the quantity type. Selecting `Length` under a local alias preserves its unit identity. [Unit identity](../design/ScalarUnitsAndIndexTypes.md#independent-uom-identity) · [Quantity types](../design/ScalarUnitsAndIndexTypes.md#quantity-types-and-lossless-widening)

**Container interfaces and collection implementations.** A *container interface* specifies behavior a caller can rely on. For example, `map` specifies the result and loan of its public `.lookup(key)` member. A *collection implementation* supplies the concrete operations and storage representation. For example, `dict` implements `map` with insertion-ordered traversal. *Collections* is the collective term for these implementations. A *bundled collection implementation* ships with CoD, as `dict` does in `containers/dict`. A *builtin array* gets its element and indexing semantics directly from the language and can serve as a collection’s backing. [Container interfaces and public modules](../spec/libraries/Collections.md#public-modules)

**Array index, subscript.** A builtin named array is one-dimensional and declares one index domain. A library can define several axes, their origins and the storage layout. An **indexed read** `m[r, c]` supplies both coordinates to one operation. An **indexed value transfer** `m[r, c] <- value` supplies a value to write. An **indexed reference binding** `m[r, c] = target` supplies a target to bind. Each operation has its own method family. [Builtin arrays](../design/CollectionsAndBuiltinContainers.md#builtin-containers-and-related-forms) · [Indexing terminology](../design/CollectionsAndBuiltinContainers.md#indexing-terminology)

**Lookup, pop, snapshot.** Map lookup and deque pop return nullable pointers to item storage. A missing key or empty deque gives null. A successful lookup borrows a live value slot. A successful pop borrows a detached slot whose immediate value survives later deque operations. Objects reached through its fields can still change. Both borrows depend on the slot’s actual owner. A snapshot of a bits value is an independent copy taken at observation time. [Container pointer results](../design/CollectionsAndBuiltinContainers.md)

**Interned map key.** A map stores its own key on first insertion. An equal-key update replaces the value and preserves the first key and its insertion position. Iteration lends const access to the stored key even when it lends writable access to the value. [Interned keys and iteration](../design/CollectionsAndBuiltinContainers.md#interned-map-keys-and-iteration)

### Concurrency

**Actor, go process, swarm** (planned beyond bootstrap). A go process runs an Actor on a dedicated OS thread with fresh initial thread-local storage, including its dynamic bindings. Each launch requires a target resource pool called a *swarm*. The main process owns the swarm and children borrow it. A swarm-bound region can pass at launch to a child of the same actual swarm. The compiler checks the swarm provider’s declared transfer support for all owning arguments together. The same live swarm releases the region. [Go process launch](../design/SymbolicDynamicScope.md#go-process-launch) · [Swarm provider handoff](../design/ActorChannels.md#declaring-a-swarm-providers-handoff-operations)

**Chan, packet region.** A typed `chan` carries only compatible ordinary regions, even within one swarm. The receiver sees a whole validated packet or nothing from that transmission. An ordinary send gives no delivery receipt. A reply or acknowledgement, when needed, is a separate application message. [Regions and packets](../design/ActorChannels.md#process-local-regions-pool-bound-regions-and-packets) · [Send and reception](../design/SymbolicDynamicScope.md#actor-concurrency-direction)

### Native interfaces and representation

**Native provider, C interface, application binary interface (ABI).** A *native provider* implements native operations declared in CoD through the C interface. Use the qualified term for that role. For a CoD library discussion, name the role directly, for example *collection implementation*, *reuse manager* or *module*. The toolchain generates the C declarations and native provider stubs. The implementation may use C++ behind the C interface. An *ABI* specifies binary calling or representation conventions. A generated provider interface and a compiler’s private convention for passing a result or callback serve different callers. Generated C providers (planned `e-wrks/cod-seed`) · [Nominal region providers](../design/NativeInterop.md#native-package-providers-for-nominal-regions)

**Handle, owning handle, borrowed handle, disposal.** A `handle type` names a resource managed by its native implementation. An owning binding carries the release obligation. A borrow permits the declared operations while the resource remains live. Native disposal releases the acquired resource exactly once and stays in native code throughout, including any library close routine. Register CoD finalization with `defer` after acquisition in the owning scope to run it while the handle is still held. [Handle declarations and loans](../design/NativeInterop.md#declaring-and-borrowing-native-handles) · [Native disposal](../design/NativeInterop.md#native-handle-disposal)

### Compiler stages and profiles

**Seed, booter, production compiler.** The C++ seed translates trusted CoD source to LLVM IR and bitcode and supplies interfaces needed to link the CoD-written booter. The booter is the CoD-written stage of the bootstrap. It checks CoD source, including its own. “The seed compiled the booter,” “the booter checked its own source,” and “the booter compiled itself to an object” describe three different results. `e-wrks/cod` is the planned production compiler. Seed and booter responsibilities (planned `e-wrks/cod-seed`) · Stage policy (planned `e-wrks/cod-seed`)

**Compiler profile.** The set of source forms and operations a particular compiler path implements. When reporting a profile limit, name the tool, command and operation, for example an object writer that can read a declaration but cannot lower a call using it. Language validity, successful source checking and successful code generation each have their own evidence. Stage policy and diagnostics (planned `e-wrks/cod-seed`)

## User context

| When writing or debugging CoD | Shared vocabulary | Worked example |
| --- | --- | --- |
| A saved count changes after an update. | [Loan and slot](#bindings-and-access), [runtime target aliasing](#three-kinds-of-aliasing), [bits transfer](#transfer-and-rebinding) | [Save the count or keep a view](IdiomaticCoD.md#choose-the-result-contract-before-choosing-the-receiver) |
| A different tariff runs in a nested scope. | [Module world](#modules-and-identity), [method family](#types-and-families), [installation and replay](#callables-and-effects) | [Trace two calls to the same quote handler](IdiomaticCoD.md#choose-which-dynamic-context-an-operation-should-observe) |
| A callback returns before the surrounding calculation finishes. | [Supplied body, full scope and completion](#control-and-cleanup) | [Choose where the return goes](IdiomaticCoD.md#preserve-the-intended-control-destination) |
| A child go process needs a partition. | [Actual owner](#regions-and-graphs), [owning launch and typed chan](#concurrency) | [Hand off a partition or send a packet](IdiomaticCoD.md#hand-work-to-a-child-or-send-a-packet) |

## Design and implementation context

Use this section when discussing how a compiler pass obtains and consumes information. For a source diagnostic about an unavailable symbol, use the shared [family-wide effect requirement](#callables-and-effects). For a report about which compiler accepted a program, use the [stage and profile terms](#compiler-stages-and-profiles).

### Phases, facts and traversals

**Producer, fact completion, consumer.** A producer records a particular kind of fact and its dependencies for a revision. Completion derives any further facts from those records. A consumer reads the completed result. For example, an imported call can use a published callee contract without visiting the defining body again. Here *completion* describes compiler work. A program’s own normal or abrupt completion is a control-flow outcome. Consuming completed behavior (planned `e-wrks/cod-seed`) · [Callable results](../design/CallableResultInference.md#results-of-proc-func-and-here-bodies)

**Phase, shared graph, traversal.** A phase owns a particular piece of compiler work. Phases can read the same graph and add their own facts to it. Checks can share a traversal only when they start at the same roots, visit the same nodes and edges in the same order, take the same branches and stop under the same conditions. Combining them must preserve their inputs, results and diagnostic order. A consumer’s interface excludes operations that could restart a producer. Sharing a traversal (planned `e-wrks/cod-seed`) · Pass restart rule (planned `e-wrks/cod-seed`)
