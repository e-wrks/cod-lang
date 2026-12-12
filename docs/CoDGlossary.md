# CoD glossary

## General context

CoD is a programming language. This glossary explains the terms you will see in CoD programs, the [programming guide](IdiomaticCoD.md) and the [language specification](../spec/README.md). Start with a spelling you recognize, or follow a question below.

| In the source | What to look up |
| --- | --- |
| `here visit() -> void` | [`here`](#here) lets a caller supply work that can use the caller’s live variables. |
| `@quote`, `effect`, `perform`, `behave` | An [effect symbol](#effect-symbol) names an operation or value. A [handler](#handler) supplies an implementation for a scope. |
| `desk.quote(order)`, `HolidayParcel::minimum()` | The first call has a [receiver](#receiver). The second selects a [type-qualified method](#type-qualified-method). |
| `ref text:const String in O` | A [reference](#val-ref-ptr-and-const) selects a target. Its [owner](#owner) determines how long the loan can last. |
| `p = item`, `p <- value` | Compare [binding a reference and writing a value](#transfer-and-rebinding). |
| `view it := text.iter()` | A [lexical record](#lexical-record) can keep a cursor and a borrowed input together. |
| `data deque[T]`, `deque[UInt64]` | Distinguish a [type family, a member type and an instance](#type-family). |
| `R <: Iterable[Rune]`, `CrossComparable[String,R]` | Compare [nominal conformance](#nominal-conformance) with a [`knowhow` constraint](#knowhow). |
| `func`, `proc`, `action` | Compare [functions and procedures](#functions-and-procedures), [function values](#function-value), [functor values](#functor-value) and [actions](#action). |

**Reading about the platform?** A [DCG](#dcg) describes the shape of a graph, a [DBMR](#dbmr) lets a program reopen it from disk, and an [HLVM](#hlvm) can execute a graph of domain instructions.

| Question | Topics |
| --- | --- |
| Where did this name come from? | [Tools](#project-and-tools) · [Modules and identity](#modules-and-identity) · [Types and families](#types-and-families) |
| What can this line read or change? | [Regions and graphs](#regions-and-graphs) · [Bindings and access](#bindings-and-access) · [Aliasing](#three-kinds-of-aliasing) · [Transfer](#transfer-and-rebinding) · [Construction and reuse](#construction-and-reuse) |
| Which code runs, and where does it return? | [Dispatch](#binding-dispatch-and-call-entry) · [Callables and effects](#callables-and-effects) · [Control and cleanup](#control-and-cleanup) |
| What does this operation require? | [Numbers and collections](#numbers-and-collections) · [Concurrency](#concurrency) · [Native interfaces](#native-interfaces-and-representation) |
| How do I investigate a result? | [Worked examples](#user-context) · [Compiler stages and profiles](#compiler-stages-and-profiles) · [Compiler terminology](#design-and-implementation-context) |

### Project and tools

**CoD** names the language. Lowercase **`cod`** names the production command that compiles and runs a program.

| Command | Purpose |
| --- | --- |
| `cod` (Compile on Demand) | Compile an entry for the current host and run it immediately. |
| `cfe` (Compile for Ever) | Build an optimized executable to run later on the host or a supported cross target. |
| `codp` | Manage packages. |
| `ffe` (Format For Ever) | Format CoD source. |
| `codup` | Install the toolchain, including the native tools and components for target platforms. |

The [toolchain plan](../README.md#compiler-repositories) assigns the first four commands to `e-wrks/cod` and the installer and editor tools to `e-wrks/cod-mate`. For the tools used to build the compiler itself, see [seed and booter](#compiler-stages-and-profiles).

### Modules and identity

#### Package, namespace and module

A **package** groups code that is versioned and selected as a dependency. A Git repository URL and a stable branch identify a Git package. A build can use sources from a selected local worktree.

A **module** is a unit of code with its own declarations and imports. A **namespace** groups modules and nested namespaces.

In the default production layout, the project directory is the source root. Selecting a command namespace such as `dispatch` picks its `__main__.cod` as the **command entry**. Each command starts execution at its own entry. Commands can share ordinary modules. An entry itself cannot be imported.

[Package identity and worktrees](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies) · [Project layout](../design/CodProjectStructureAndPkgMgmt.md#default-production-project-layout) · [Entry selection](../design/ModuleWorlds.md#packages-namespaces-and-entry-selection)

#### Dependency alias

A **dependency alias** such as `legacy` selects a package in which to look up a module. A migration tool can use it to select the old stable branch. An export rename such as `FilingRecord as LegacyFilingRecord` gives an existing declaration a local spelling.

[Dependency alias rules](../spec/Modules.md#dependency-aliases-for-coexisting-branches)

#### Module world and TLS world

| Question | Where to look |
| --- | --- |
| Which operation does this name identify? | A **module world** contains the identities, types, callable contracts and methods a module defines or brings into scope. |
| Which binding is active for that operation now? | The **TLS world** is the flat set of typed symbolic bindings in the current thread’s thread-local storage (TLS). |

Two modules can share the identity of [an effect symbol](#effect-symbol) and use whichever binding is active for it. A symbol can also hold independent bits or a permitted reference under its [actual owner](#owner).

[The two worlds](../design/ModuleWorlds.md#the-two-sets-of-entities)

#### Vocabulary module

A vocabulary module defines names for others to share, such as a type or an effect symbol. Two imports of the same declaration preserve its identity even under different names. Two independent declarations with the same spelling have different identities.

A `mixin` takes effect in its importing module. Mixins that need a common identity can import it from a vocabulary module. [Shared identities](../design/ModuleWorlds.md#vocabulary-modules-establish-shared-identities)

### Types and families

#### Algebraic data type

An **algebraic data type (ADT)** can group fields or describe a choice. A **product** has fields that coexist in each instance. A **sum** holds one of its **alternatives** at a time.

```cod
export data Shipment
  = Queued {}
  | Dispatched { cartons:UInt64 }
```

`Shipment` is a sum. A queued shipment has no payload. A dispatched shipment carries a carton count. The data constructors `Queued` and `Dispatched` select an alternative in [`make`](#construction-and-reuse) and identify it in a pattern.

[Named sums](../design/DomainLanguageDesign.md#named-sum-constructors)

#### Typed enum

An **enum** names a closed set of values with fixed-width integer codes and no payload. The integer type is its **backing type**. Two names in one enum can denote the same **member**. Members of separately declared enums have distinct types even if the backing types and codes match.

[Enum values and aliases](../design/TypedEnums.md#declaration-and-value-identity)

#### Type family

| Expression | Meaning |
| --- | --- |
| `data deque[T]` | Declares the **type family** `deque`. |
| `deque[T]` in a generic method | A **type application**. Its argument can still be a parameter. |
| `deque[UInt64]` | A concrete **member type** of the family. |
| `make deque[UInt64]()` | Constructs an **instance** of that member type. |

The defining family and the ordered canonical arguments determine member identity. This includes the element mode if the family declares one. In kind terminology, `deque` takes one type and produces a type, written `Type → Type`.

[Type families and member types](../design/DomainLanguageDesign.md#type-families-and-member-types)

#### Type family specialization

A narrower parameter pattern can supply fields, constructors and methods to a group of member types. One specialization might cover both value and required-reference elements. Each member keeps its own element semantics. The full declaration determines whether a nullable element member exists. A family can also specialize on a compile-time callable kind. Constructor selection can infer a concrete member when the written arguments determine it.

[Member type inference](../spec/Storage.md#member-type-inference-in-make-by-ctor) · [Specializations and field selection](../design/DomainLanguageDesign.md#type-family-specializations)

#### Method family

A **method family** groups callable methods under one identity. The family visible at a call determines which overloads can participate. [Dispatch](#binding-dispatch-and-call-entry) selects a **method** to run.

For example, `Maybe[UInt64]` names a type, `Just` selects a sum alternative, and a method handles an operation on a value. These are three separate choices. [Callable families](../design/ModuleWorlds.md#callable-families-and-explicit-installation)

#### Nominal conformance

An **abstract type** names an interface. A **concrete data type** specifies a representation, such as the fields of a product or the alternatives of a sum. For example, `Reuse` names an interface and a library’s [reuse manager](#construction-and-reuse) supplies a concrete representation.

**Nominal conformance** is a visible declared relationship between a type and an interface. In `R <: Iterable[Rune]`, R must implement the named traversal capability. An authorized adapter can publish a relationship and the implementing members on an existing type. A path exception can implement `DiagnosticRenderable` this way. A method named `.emitRepr()` can suffice for a direct call. The generic constraint also needs the declared relationship.

[Abstract and concrete types](../design/DomainLanguageDesign.md#abstract-types-and-data-declarations) · [Named library capabilities](../spec/Storage.md#named-library-capabilities)

#### `knowhow`

A `knowhow` declaration names a constraint on one or more types and specifies the free operations it requires. An **implementation block** supplies those operations for given type arguments in a selected [module world](#module-world-and-tls-world).

For example, `CrossComparable[String,R]` requires a way to call `cross_cmp(text, other)`. The authors of the two types can work independently. A third module can supply the comparison for any R that implements `Iterable[Rune]`, subject to the [callable kind](#functions-and-procedures) of the operations it uses.

[Comparison example](IdiomaticCoD.md#use-knowhow-to-compare-independently-authored-types) · [Knowhow contracts](../spec/Calls.md#knowhow-constraints-and-free-operations)

#### Bottom type

The **bottom type** (`⊥`) has no values. A call with this result cannot return normally. For example, `exit(64)` from `"os"` leaves no normal path to the next statement. The host procedure determines what happens to the process. A `void` call can return normally without delivering a value.

[Result contract](../design/CallableResultInference.md#the-bottom-result)

### Regions and graphs

#### Region and root

A **region** keeps a graph of objects in storage with a common lifetime. A **root** is a named field through which code enters the graph of an intrinsic structural region. For example, a routing program can have a retail root and an urgent root. Both can lead to the same backup policy. Direct stored edges in that graph stay within the region.

[Regional ownership](../design/RegionalOwnership.md) · [Region roots](../design/GraphGrainedMemoryManagement.md#structural-region-definitions-and-variable-storage)

#### Owner

The **actual owner** is the particular live scope, region or owning native handle on which storage or a [loan](#loan) depends. A borrowed `ModuleView`, for instance, depends on the particular `LLVMSession` that owns it.

An **owner role** such as `O` in `ref text:const String in O` names a relationship in a signature. Two parameters marked `in O` must refer to the same actual owner at that call. Distinct roles can still refer to the same owner. Permission to access a target, authority to allocate and responsibility for release are separate.

[Regional ownership and access](../design/RegionalOwnership.md) · [Native handles and their owners](../design/NativeInterop.md#declaring-and-borrowing-native-handles)

#### Structural and nominal regions

A **structural region** requirement lists roots that must be present. Additional roots are allowed. An opaque **nominal region** declared with `region type` matches by its declared type identity. It exposes constructors and methods, keeps its representation private and exposes no CoD roots.

An **owner root requirement** such as `ref reuser:Reuse` specifies a root the owner must supply when an object is placed there. A **root binding** records the actual manager selected for that instance under its access and owner rules. Rebinding the root later leaves an existing container using its original manager.

[Structural regions](../design/GraphGrainedMemoryManagement.md#structural-region-definitions-and-variable-storage) · [Opaque nominal regions](../design/GraphGrainedMemoryManagement.md#opaque-nominal-region-types) · [Root binding at placement](../design/RegionalOwnership.md#owner-root-binding-at-placement)

#### DCG

A **directed graph admitting cycles** (DCG) allows several edges to point to the same node and a path to lead back to an earlier node. A particular graph may have no cycles. Two routes can share a backup policy while each order still makes its own reservation request.

A **regional GADT** organizes the graph with generalized algebraic data types. DCG describes the shape of the graph. GADT describes how its contents are typed. Nodes and edges can represent domain concepts, facts and programs that operate on them.

[Catalog graph](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md) · [Regional semantic platform charter](../design/RegionalSemanticPlatformCharter.md)

#### DBMR

A **disk-backed memory region** (DBMR) stores a regional graph on disk in a form that can be opened and accessed in memory. In “open a DBMR,” the term refers to the saved image. [Relative references](#relocation) preserve shared targets and cycles when the image opens at a different address.

A nominal region can use a DBMR or ordinary RAM. Its interface specifies persistence and transaction guarantees.

[DBMR terminology](../design/GraphGrainedMemoryManagement.md#dbmr-as-a-storage-technique) · [Opening a DBMR](../spec/Regions.md#dbmr-acquisition-modes) · [Publishing a graph](../spec/Regions.md#publishing-a-private-graph)

#### HLVM

A **High Level Virtual Machine** (HLVM) interprets a program written in a domain’s own instructions. In the warehouse example a client builds a routing graph. The server runs it by following the edges and asking the installed [handler](#handler) to reserve stock. A compatible executor can run a new graph assembled from instructions it already supports.

**Domain-Specific Database Solutions** (DSDS) use the domain’s types, access paths and operations to serve a workload under a stated storage and update contract. The warehouse program chooses *when* to request a reservation. The stock service determines *how* to carry it out.

[Domain instructions and their interpretation](https://github.com/e-wrks/cod-effects/blob/main/papers/AlgebraicEffectsIsAllYouNeed.md) · [Database service example](https://github.com/e-wrks/dsds/blob/main/papers/DSDS.md#send-a-dml-program-to-the-records-it-changes)

#### Relocation

**Relocation** changes the base address of the storage backing a graph. A **relative locator** still identifies the original target within that backing. A fixed reference to a policy therefore keeps selecting that policy after a move. A [graph transfer](#transfer-and-rebinding) has separate rules for constructing or mapping objects into a destination.

A **backed graph pointer** is a stored `ref` or `ptr` field that locates its target by an unsigned offset from the base of the same lexical or regional backing. `ptr_bits` specifies the offset width. A reserved prefix keeps every target at a positive offset. Zero represents null in a nullable field. `max_backing_size` counts the entire logical backing, including the header.

[Graph layout](../design/RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout) · [Region options](../design/ConstructionAndAcquisition.md#arguments-to-built-in-region-construction) · [Passing addresses to C](#owner-and-payload-addresses)

### Bindings and access

#### Loan

A **loan** gives access to a particular **target** for a limited time, with specified permissions. It can be used only while the [actual owner](#owner) is live. Borrowing does not transfer responsibility for release.

A **place** is storage selected by an operation. A **reference slot** is the place that holds the selection of a target. A slot can select a different target later if rebinding is allowed. Writing through the reference changes the current target.

[Binding and target qualifiers](../design/RegionalOwnership.md#independent-binding-and-target-qualifiers)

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

A **lexical scope** is the part of the source in which a binding is visible. An **activation** is one execution of that code. Two recursive calls can have the same name `count` in scope and still have different storage for it. A [`here` body](#here) uses the binding from the activation that supplied it.

#### Lexical record

A **lexical record** (`view`) gives a type name to a fixed-size group of bindings held in a lexical scope. In `view it := text.iter()`, the cursor holds a binding to the selected text and its own mutable byte offset. The text stays with its original owner. Borrowing the record can advance that same cursor. Explicitly delivering its components into a second cursor gives the second cursor its own offset.

[Lexical records](../spec/Storage.md#lexical-records) · [Two iterators in one loop](IdiomaticCoD.md#use-the-iterator-protocol-to-compare-two-inputs)

### Three kinds of aliasing

| Term | What shares identity | What a later change does |
| --- | --- | --- |
| **Declared place aliasing** | `var a -> slot` gives a second name to the selected place. | A rebind of that reference slot is visible through either name. |
| **Runtime target aliasing** | Two independent bindings select the same target A. | A write to A is visible through both. Rebinding one slot to B leaves the other selecting A. |
| **Name/identity aliasing** | A local spelling, such as a renamed import, denotes an existing declaration. | A type selected under the new spelling retains its nominal identity. |

For example, two route fields can select the same backup policy. Editing that policy affects both routes. Rebinding just one field changes only that route’s selection. [Alias terminology](../design/CallableViewsAndCaptures.md#alias-terminology)

### Transfer and rebinding

Given a writable reference `p` to an integer, `p = item` binds its slot to `item` when rebinding is permitted. `p <- 7` writes 7 to the selected integer. Another reference to that integer can see the write.

[Binding and transfer rules](../spec/Storage.md#payload-transfer-and-place-selection)

| Operation | What happens |
| --- | --- |
| **Bits transfer** | Reads an initialized pure-bits payload and writes the value into destination storage. The transfer leaves the source available and gives the destination the transferred value. |
| **Reference binding or rebinding** | Selects a target for a slot and preserves that target’s actual owner and access. |
| **Target write** | Changes the payload at the selected target. Other references selecting it can observe the change. |
| **Ownership transfer** | Changes who holds responsibility for the resource and its eventual release. Objects in a transferred region retain their identities. |
| **Graph transfer** | An explicit operation constructs or maps objects into a destination graph. Its contract specifies what happens to sharing and cycles. |

For example, binding a reference to a graph root selects the existing root. A library that promises an independent copy of the graph must specify how it performs graph transfer. [Operation terminology](../design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)

### Construction and reuse

| Form | How the object gets its initial contents |
| --- | --- |
| **Make by ctor** | `make deque[UInt64]()` selects a constructor, even with no arguments. |
| **Make by init** | `make Dispatched { cartons <- 2 }` initializes fields directly. |

If a product or selected sum alternative declares a constructor in the applicable view, use a constructor. A fieldless alternative without one can use `make Nothing in r`.

[Construction forms](../design/ConstructionAndAcquisition.md#make-by-ctor-and-make-by-init) · [Named sum alternatives](../design/DomainLanguageDesign.md#named-sum-constructors)

#### Spare and destructive reuse

A **reuse manager** implements `Reuse` and manages available storage. Calling `pool.spare(page)` offers storage according to the item type’s field policy. With `reuse Page { bytes }`, the pool receives the buffer reached through `bytes` and then the page itself. A separate shared dictionary remains in use.

Destructive reuse begins when storage is repurposed. Access through an old typed reference then has undefined behavior even while the owner is live. Initialize the new occupant before reading it.

[Reuse policy](../design/RegionalOwnership.md#intrinsic-field-selection-for-reuse) · [Initialization in reused storage](../design/ConstructionAndAcquisition.md#initialization-in-reused-storage)

### Binding, dispatch and call entry

#### Receiver

The **receiver** is the object on which a member is invoked. In `desk.quote(order)`, `desk` is the receiver and `order` is an explicit argument. The member body refers to its receiver as `self`. A receiver can also supply a call operator, so a pricing rule with its own stored limit can be called as `rule(order)`.

**Receiver-based OO dispatch** uses the receiver and operation to find eligible member families. **Multiple dispatch** can use the actual types of both `self` and the other arguments to choose a method within the winning family. One desk can quote different prices for a letter and a crate. A free call starts with lexical lookup.

[Operation-specific lookup](../design/DomainLanguageDesign.md#how-receiver-dispatch-works) · [Call operators in use](IdiomaticCoD.md#choose-a-field-read-a-named-action-or-a-call-operator)

#### Type-qualified method

`HolidayParcel::minimum()` selects a named `func` or `proc` through the type. It takes the written arguments and needs no parcel instance. A concrete body on an abstract type can be called or inherited. Cooperative `super::` continues in the [C3 order](../spec/Calls.md#c3-for-type-qualified-calls) of the qualified call.

[Type-qualified methods](../spec/Calls.md#type-qualified-methods) · [Minimum charge example](IdiomaticCoD.md#publish-a-minimum-charge-before-an-order-exists)

#### Override

A **receiver override** specializes an inherited method on a child receiver. An **imported method override** supplies an implementation of an existing signature in an explicitly extended family in the receiving module. An **operator override** is the operator case.

In a named OO method, `default name(args)` uses the preceding family view. `super.name(args)` starts at the lexical storage parent. Both keep the current `self`. [Override rules](../design/ModuleWorlds.md#imported-method-overrides)

#### From a name to a call

1. **Name resolution** identifies what the written name denotes in its [module world](#module-world-and-tls-world).
2. **Dispatch** chooses the applicable [method](#method-family) from the visible family.
3. **Operand preparation** evaluates the inputs in order at execution. If one fails, earlier effects survive and the callee has yet to enter.

[Names and identities](../design/ModuleWorlds.md#identity-records-aliases-and-publication) · [Call binding and argument order](../design/SymbolicDynamicScope.md#named-arguments-defaults-and-complete-binding)

### Callables and effects

#### Functions and procedures

A **function** (`func`) operates on explicit inputs. It can write through a permitted writable input. Its own statements cannot read a dynamic binding or call a procedure. A **procedure** (`proc`) may also use or install dynamic bindings. A named procedure can be called directly. CoD has no standalone procedure value.

[Functions and procedures](../design/SymbolicDynamicScope.md#functions-and-procedures) · [Choosing a callable](IdiomaticCoD.md#choose-a-callable-by-its-dependencies)

#### Function value

A **function value** (`func …`) selects code with a checked signature. It has no bound receiver and captures no enclosing runtime variables. A billing function can take both a total and a fee as arguments. Its caller supplies the fee on each call.

#### Functor value

A **functor value** (`func … in O`) binds a function call operator to a particular initialized [receiver](#receiver) under [owner](#owner) O. A billing rule can keep its fee in that receiver. The caller supplies only the total.

A [function value](#function-value) and a functor value remain distinct even if their argument and result types match. A variable holding either kind requires lexical storage. A regional field declared for a functor retains a checked edge to a receiver in the same owner.

[Function and functor values](../design/CallableStorageAndHereAccess.md#function-value-and-functor-value) · [Callable storage](../spec/Calls.md#callable-selection-and-storage)

#### `action`

An **action** gives a caller a way to invoke a selected receiver later, including work that needs dynamic bindings. Its contract specifies the inputs, result, permitted checked failures and required bindings. A **ready action** requires no further arguments. If `file` is ready, `file()` does the work. Preparing `file` can itself allocate storage or fail.

A **callable view** is held in lexical storage. An action view borrows the receiver. A typed action field in a region retains the same-owner receiver and its checked call interpretation. Reading that field gives a fresh view.

[Stored fields](../spec/Storage.md#stored-fields) · [Binding one argument](../spec/libraries/Monad.md#binding-one-argument) · [Filing a report](IdiomaticCoD.md#effects-composition)

#### Action composition

In the `monad` library, `request >>= book >>= report` prepares a shipment action. Invoking it requests a quote, passes the quote to booking, then passes the booking result to reporting. A failure at the first step skips both later calls. Building the action and running it are separate operations.

[Effects composition](IdiomaticCoD.md#effects-composition) · [Operation families](../spec/libraries/Monad.md#operation-families)

#### Forwarding receiver

A **forwarding receiver** is a data object whose call operator forwards to a selected named callable. Writing `own` on any method of an eligible named ownerless family lets a bare name construct such a receiver when its contract, placement and authority are established.

[Forwarding receivers](../design/CallableStorageAndHereAccess.md#forwarding-receivers-for-named-callables)

#### Closure

A closure pairs code with bindings from the environment in which the code was defined. CoD gives authors explicit choices for those dependencies. Pass values as arguments, store state in a receiver, or use [`here`](#here) for synchronous access to live local variables. CoD has no closure value. A `here` body cannot extend a local variable’s lifetime.

[Lexical access and storage](../design/CallableViewsAndCaptures.md#language-model-no-closure-abstraction)

#### Effect symbol

An **effect** can be a request to the surrounding environment, such as “reserve stock for this order.” An **effect symbol** such as `@reserve` gives a binding a stable identity. The binding can supply a value, a procedure handler or a [synchronous exit](#bottom-returning-here-symbol).

An **installation** uses `effect` to make a binding active in a scope. Code called within that scope can use the binding. This is **dynamic scope**. Leaving the scope restores the previous binding, including during unwinding. Writes already made through references remain visible.

[Symbol declarations and installations](../spec/Calls.md#symbol-declarations-and-installations) · [Selecting a symbol’s identity](IdiomaticCoD.md#select-a-symbols-identity-before-using-its-current-binding)

#### Handler

A **handler** supplies an implementation for a request. A reservation handler can contact a warehouse or record a request and return a scripted answer. The business rule decides what to do with the answer. This separation is the use of **algebraic effects** in the [HLVM](#hlvm) example.

For a **procedure symbol** `@quote`, installation saves the dynamic bindings its family requires. The call form decides which bindings the procedure sees.

| Call | Selected code | Dynamic bindings |
| --- | --- | --- |
| `@quote()` | Lexically selected procedure family | Current |
| `behave @quote()` | Installed handler | Current |
| `perform @quote()` | Installed handler | Saved at installation and replayed for this call |

The last two forms prepare arguments in the caller and preserve the handler’s access to its live lexical variables. Suppose the rate was 10 at installation and is now 20. A fee held in a live local variable is now 2. A handler adding the rate and fee returns 12 under `perform` and 22 under `behave`.

[Worked example](IdiomaticCoD.md#choose-which-dynamic-context-an-operation-should-observe) · [Selection and installation](../design/SymbolicDynamicScope.md#lexical-selection-installation-and-invocation) · [Capture and replay](../design/SymbolicDynamicScope.md#captured-values-and-call-behavior)

#### Bottom-returning `here` symbol

`here symbol @endGame(score:GameResult) -> ⊥` declares a synchronous exit. A helper invoking it with `behave` has no normal next step. The [bottom result](#bottom-type) says that much. A `return` in the installed single-brace [`here` body](#here) determines which enclosing invocation returns the score.

[Here symbols](../spec/Calls.md#bottom-returning-here-symbols) · [Game and application exits](IdiomaticCoD.md#let-a-nested-input-handler-finish-the-right-loop)

#### Entry default handler

The command entry can select a symbolic procedure family with `using` or `import`. Before module initialization, the runtime can establish a default handler if the family implements the symbol and the initial [TLS world](#module-world-and-tls-world) supplies all its required bindings. If one is missing, the selection remains available for later activation.

[Entry defaults](../design/AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults)

#### Family-wide effect requirement

The **incoming requirements** of a call are the dynamic symbols its caller must supply. Before 2.0, checking accounts for bindings supplied locally at each use and takes the union of the remaining requirements across all visible methods of the selected family, including transitive requirements. Only the selected method executes.

For example, a refrigerated quote may require `@cold`. An ordinary quote in the same visible family can also require the caller to supply `@cold` even when the refrigerated method will not run. If that method installs its own `@cold` before every use, it contributes no such requirement.

[Checking family requirements](../design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20) · [Incoming bindings and checked departures](../spec/Calls.md#incoming-bindings-and-checked-departures)

### Control and cleanup

#### `here`

A **`here` parameter** lets a caller supply a body of code that the receiving operation can run or forward synchronously. It can use the caller’s live variables. The operation can use the body only while that particular call and the owners it borrows are still live.

```cod
func twice(here visit() -> void) -> void {
    visit()
    visit()
}

func count_quotes() -> UInt64 {
    val count:UInt64 <- 0
    twice() { count <-:+ 1 }
    count
}
```

`count_quotes()` returns **2**. The block after `twice()` is the **supplied body**. Each call to `visit()` runs `count <-:+ 1`, which adds one to the same local `count`. Each active call to `count_quotes` has its own variable. This is **direct lexical access**.

Forwarding a body preserves its particular variables, permissions and control destinations even when another body has the same signature.

#### Full scope and return destination

A **full scope** has its own return and cleanup. For a callback with a result, the number of braces changes where `return` goes.

| Body supplied by a caller | Where `return x` goes |
| --- | --- |
| `() => { return x }` | Returns from the enclosing callable that supplied the body. |
| `() => {{ return x }}` | Returns from this callback invocation to the code that invoked it. |

[Direct lexical access](../spec/Calls.md#direct-lexical-access) · [Supplied bodies and return destinations](../design/CallableStorageAndHereAccess.md#single-brace-bodies-for-a-here-callable) · [Compare the results](IdiomaticCoD.md#preserve-the-intended-control-destination)

#### Offer, receiving header and feedback

When a generator calls `yield`, it **offers** values to the loop body. The **receiving header** names the components to receive and how to bind them. **Feedback** is the value sent back to that invocation when the body continues. The same terms apply to an explicit call with a supplied body.

[Generator and call reception](../design/RangedForAndGenerators.md#one-receiving-header-for-both-call-forms)

#### Cleanup and completion

**Completion** describes how work finishes. A full scope runs the actions registered by **`defer`** in reverse order on exit, including on failure. In `defer init(r)()`, `init(r)` runs at registration and supplies the callable to invoke later. Module-level actions across selected modules share one reverse registration order at shutdown.

During cleanup, `if returning ()` matches a pending bare return or normal fallthrough from a void body. An exception escaping the body takes the failure path.

[Deferred work](../design/ExceptionControl.md#deferred-work-and-explicit-scopes) · [Module shutdown](../design/ExceptionControl.md#module-level-deferred-actions) · [Return state](../design/ExceptionControl.md#return-state-inspection-and-replacement)

#### Checked exceptions, unchecked errors and deferred failures

- A **checked exception** requires a covering catch or a compatible declaration in the caller. A call declared `throws Exception` carries that obligation even if its body happens to throw only unchecked errors.
- **`Error`** is the unchecked branch of `Exception`.
- A failure escaping a deferred action joins the scope’s queue of **deferred failures**. A bodyless `defer catch` handles matching queued failures when cleanup reaches that registration. The original exception from the body follows its own propagation path.

[Exception roots](../design/ExceptionControl.md#checked-exception-and-unchecked-error-roots) · [Declared obligations](../design/ExceptionControl.md#declared-handling-obligations) · [Exceptions during cleanup](../design/ExceptionControl.md#exceptions-between-deferred-actions)

### Numbers and collections

#### Literals and defaults

In `pick(1)`, the **untyped literal** participates in [dispatch](#from-a-name-to-a-call) by its value. A uniquely selected parameter supplies the expected type. If equally specific candidates remain, the call is ambiguous. Numeric `default` applies only after other inference is exhausted. In `1:UInt32`, the **typed literal** already specifies its type.

[Dispatch before literal typing](../design/NumericLiterals.md#dispatch-before-literal-typing) · [Literal rules](../spec/Source.md#numeric-inference-and-text-literals)

#### Numeric brands, opaque brands and synonyms

| Declaration | Meaning |
| --- | --- |
| `type Count = UInt64` | A transparent **synonym** gives the same type another name. |
| `type Row =: UInt64` | A **numeric brand** has its own identity. Inherited arithmetic that produces `UInt64` under the backing rules returns `Row`. A wider numeric result requires explicit conversion. |
| `data RowKey =: UInt64` | An **opaque brand** has its own identity. The backing grants neither arithmetic nor numeric literal matching. The author can define operators. |
| `data AsciiBinCode =: String` | A String-backed **opaque brand** gives immutable text a distinct nominal identity. Conversion preserves the selected spelling, actual owner and lifetime. |

[Brand boundaries](../design/ScalarUnitsAndIndexTypes.md#numeric-and-opaque-brands) · [Give row numbers a domain](IdiomaticCoD.md#give-row-numbers-a-domain) · [String-backed opaque brands](../spec/Storage.md#string-backed-opaque-brands)

#### Hashable

`Hashable` is the nominal abstract type for a key that supplies a readonly `.hash()` function returning `UInt64`. A hash collection also needs key equality. Equal keys have equal hashes across owners. A hash match alone cannot establish equality. [Hashable keys](../spec/libraries/Collections.md#hashable-keys) · [Bin codes](IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code)

#### Unit of measure

A **unit of measure** (UoM) names what a scalar quantity measures at compile time. Given a declared unit `Length`, both `UInt32(Length)` and `UInt64(Length)` carry that unit. The quantity type determines the representation width. A local alias preserves unit identity.

[Unit identity](../design/ScalarUnitsAndIndexTypes.md#independent-uom-identity) · [Quantity types](../design/ScalarUnitsAndIndexTypes.md#quantity-types-and-lossless-widening)

#### `Rune`

A `Rune` represents one Unicode scalar. The text `"界"` takes three UTF-8 bytes and contains one scalar. `"界":Rune` is valid. `"ab":Rune` contains two scalars and is rejected. `Rune["a界"]` is a readonly static array with two elements.

[Text and bytes](../spec/libraries/String.md#immutable-text) · [Static Rune arrays](../spec/Source.md#static-rune-arrays)

#### Containers and collections

A **container interface** specifies behavior a caller can rely on. For example, `map` specifies what `.lookup(key)` returns and how long the caller can use it. A **collection implementation** supplies the operations and storage. The bundled implementation `dict` in `containers/dict` implements `map` with insertion-ordered traversal. *Collections* is the collective term for these implementations.

A **builtin array** gets its element and indexing behavior from the language. A collection can use one for its storage. [Container interfaces and public modules](../spec/libraries/Collections.md#public-modules)

#### Iterator

An **iterator** records a position in a traversal. The `Iterable[T]` interface requires an `.iter()` member. The free operation `zip` obtains an iterator for each input and offers complete groups until one input runs out. For example, pairing `"a界"` and a one-element array offers just one pair.

[Iterators in use](IdiomaticCoD.md#use-the-iterator-protocol-to-compare-two-inputs) · [Traversal contracts](../spec/libraries/Collections.md#iterables-and-zipped-traversal)

#### Array index and subscript

An **index** selects a position in a collection. A builtin named array is one-dimensional and declares one index domain. A library can supply several axes, choose their origins and define the storage layout. The subscript syntax below invokes three different method families.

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

[Container pointer results](../design/CollectionsAndBuiltinContainers.md) · [Interned keys and iteration](../design/CollectionsAndBuiltinContainers.md#interned-map-keys-and-iteration)

### Concurrency

#### Actor, go process and swarm

In the production design, a **go process** runs an **Actor** on a dedicated OS thread with fresh initial thread-local storage, including its dynamic bindings. Each launch needs a target resource pool called a **swarm**. The main process owns the swarm and children borrow it.

A **swarm region** can pass at launch to a child borrowing that same swarm. The compiler checks the swarm provider’s declared transfer support for all owning arguments together. The same live swarm releases the region.

[Go process launch](../design/SymbolicDynamicScope.md#go-process-launch) · [Swarm provider handoff](../design/ActorChannels.md#declaring-a-swarm-providers-handoff-operations)

#### `chan` and packet region

A typed **`chan`** carries only compatible ordinary regions, even within one swarm. The receiver sees a whole validated packet or nothing from that transmission. An ordinary send gives no delivery receipt. A reply or acknowledgement is a separate application message.

[Regions and packets](../design/ActorChannels.md#process-local-regions-pool-bound-regions-and-packets) · [Send and reception](../design/SymbolicDynamicScope.md#actor-concurrency-direction) · [Message contract](../spec/Concurrency.md#typed-messages)

### Native interfaces and representation

#### Native provider and ABI

A **native provider** implements native operations declared in CoD through a C interface. The toolchain generates the C declarations and provider stubs. The implementation can use C++ behind that interface. In library discussions, use the specific role, such as *collection implementation*, *reuse manager* or *module*.

An **application binary interface** (ABI) specifies binary calling or representation conventions. A generated C provider interface and the compiler’s private convention for passing a result or callback serve different callers.

[Generated C providers](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/booter/docs/LLVMInterop.md#generated-c-providers-for-the-first-booter) · [Nominal region providers](../design/NativeInterop.md#native-package-providers-for-nominal-regions)

#### Native handle

A `handle type` names a resource managed by its native implementation. An **owning handle** carries a release obligation. A **borrowed handle** permits the declared operations while the resource remains live. Native **disposal** releases the resource exactly once and stays in native code throughout, including any library close routine. Register CoD finalization with [`defer`](#cleanup-and-completion) after acquisition in the owning scope to run it while the handle is still held.

[Handle declarations and loans](../design/NativeInterop.md#declaring-and-borrowing-native-handles) · [Native disposal](../design/NativeInterop.md#native-handle-disposal)

<a id="owner-and-payload-addresses"></a>

#### Owner address and resolved payload address

A C adapter can retain an opaque **owner address** identifying a control record while the loan is live. For CoD-managed storage the adapter passes the selected target’s byte offset from that owner’s backing base. C resolves a **payload address** for immediate use. Even a backing base at offset zero is a payload address. An intervening callback ends that raw use at any nesting depth. Resolve the location again before the next access.

[C loan example](../design/NativeInterop.md#regional-loans-across-callbacks)

#### Native C virtual owner

An absolute C pointer locates native storage. The lending resource and loan determine which target is accessible and for how long.

- `in handle` selects a readonly owner with no reuse manager. A permitted writable loan can still update its target. The handle payload stays opaque to CoD.
- `in crt` selects the process-lifetime C runtime heap. Its fixed manager is `crt.reuser`. The author must release each whole allocation and respect its lifetime.

[Source bytes and line records](../design/NativeInterop.md#native-c-as-a-virtual-owner) · [Manual heap placement](../spec/NativeInterop.md#manual-placement-in-the-c-heap)

### Compiler stages and profiles

| Tool | Responsibility |
| --- | --- |
| **Seed** | The C++ translator builds the first booter from trusted CoD source. It produces LLVM intermediate representation (IR), bitcode and interfaces needed for linking. |
| **Booter** | The compiler written in CoD checks source, including its own. It can build a successor compiler. |
| **Production compiler** | The planned `e-wrks/cod` toolchain owns [`cod` and `cfe`](#project-and-tools). |

A **compiler profile** is the set of forms and operations a particular path supports. The seed building the booter, the booter checking its own declarations and the booter producing its own object file establish different results. A valid source form may pass checking and still lack code generation on one path. When reporting a limit, name the tool, command and operation that failed.

[Build and self-check](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/README.md#build-on-linux-x86-64) · [Compiler operations](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/booter/docs/CompilerPipeline.md#independently-selectable-compiler-operations)

## User context

| When writing or debugging CoD | Terms to compare | Worked example |
| --- | --- | --- |
| A saved count changes after an update. | [Loan](#loan), [runtime target aliasing](#three-kinds-of-aliasing), [bits transfer](#transfer-and-rebinding) | [Save the count or keep a view](IdiomaticCoD.md#choose-the-result-contract-before-choosing-the-receiver) |
| A different tariff runs in a nested scope. | [Module world](#module-world-and-tls-world), [method family](#method-family), [handler](#handler) | [Trace two calls to the same quote handler](IdiomaticCoD.md#choose-which-dynamic-context-an-operation-should-observe) |
| A callback returns before the surrounding calculation finishes. | [`here`](#here), [full scope](#full-scope-and-return-destination), [completion](#cleanup-and-completion) | [Choose where the return goes](IdiomaticCoD.md#preserve-the-intended-control-destination) |
| A child go process needs a partition. | [Actual owner](#owner), [swarm](#actor-go-process-and-swarm), [`chan`](#chan-and-packet-region) | [Hand off a partition or send a packet](IdiomaticCoD.md#hand-work-to-a-child-or-send-a-packet) |

## Design and implementation context

A source diagnostic about an unavailable symbol uses the [family-wide effect requirement](#family-wide-effect-requirement). When describing which compiler accepted a program, use the [stage and profile terms](#compiler-stages-and-profiles). The terms below describe how the compiler itself works.

### Phases, facts and traversals

**Producer, fact completion and consumer.** A producer records a fact and its dependencies for a revision. Fact completion derives further information from those records. A consumer uses the result. For example, an imported call can use a published callee contract without revisiting the defining body. This is compiler work. A running program’s [completion](#cleanup-and-completion) describes how control leaves a scope.

**Phase, shared graph and traversal.** A phase owns a particular piece of compiler work. Several phases can read the same graph and add their own facts. Checks can share a traversal only when they start at the same roots, visit the same nodes and edges in the same order, take the same branches and stop under the same conditions. Sharing must preserve their inputs, results and diagnostic order. The consumer’s interface excludes operations that could restart a producer.

[Compiler pipeline and fact dependencies](https://github.com/e-wrks/cod-seed/blob/1e6dd973afe2683052527ba8846483e75f3248fe/booter/docs/CompilerPipeline.md#replacing-the-booter-pipeline) · [Callable results](../design/CallableResultInference.md#results-of-proc-func-and-here-bodies)
