import Std.Data.HashMap.Basic

/- Data retained by a receiving world. See Coverage.md for the limits of each part. -/
namespace CoDIR

/- Identity and source evidence -/

inductive Declaration where
  | package | type | symbol | family | method | cap | knowhow | global

-- The role distinguishes UUID brands even when all the bits agree.
structure Id (role : Declaration) where
  high : UInt64
  low : UInt64
  deriving BEq, Hashable, ReflBEq, LawfulBEq

inductive PackageRef where
  | samePackage
  | namedPackage (id : Id .package)

-- Relative to the package containing this reference. A module has no UUID.
structure ModulePath where
  packageRef : PackageRef
  path : String

structure Revision where
  source : ModulePath
  revision : Nat

structure Span where
  revision : Revision
  firstByte : Nat
  pastByte : Nat

structure Name where
  spelling : String
  site : Span

inductive Subject where
  | type (id : Id .type)
  | family (id : Id .family)
  | symbol (id : Id .symbol)
  | procedure (symbol : Id .symbol) (family : Id .family)
  | cap (id : Id .cap)
  | knowhow (id : Id .knowhow)
  | global (id : Id .global)

inductive Selection where
  | usingName | importName | symbolFrom | exportFrom

-- Keep the route even if the direct path to the definition skips this module.
structure SelectionStep where
  provider : ModulePath
  request : Span
  selection : Selection
  offered : String
  alias : Option Name

structure Binding where
  target : Subject
  route : List SelectionStep
  spelling : String

-- Resolved content has exactly one representation in this world.
inductive Definition (contents : Type) where
  | elaborated (complete : contents)
  | verbatim (direct : ModulePath)

/- Types and contracts -/

inductive Role where
  | type | owner | ownerSet | resultOwner | mode | requirement | input | field
  | cap | result | departures | argumentContract
  | construction | regionBuild | point | element | traversal | registration
  | functorContract | functor | actionContract | action | placement | endpoint
  | binding | scope | body | hereBody | call | argument | localValue | installation

-- Each role has one index space throughout a World, even for declarations
-- stored inside different bodies or signatures. A callback can refer to an
-- enclosing input. No index crosses a verbatim path into another world.
structure Link (role : Role) where
  index : Nat
  deriving BEq, Hashable, DecidableEq, ReflBEq, LawfulBEq

inductive Access where
  | readOnly | writable

inductive CallableKind where
  | function | procedure

inductive Mode where
  | val | ref | ptr
  | parameter (binder : Link .mode)

inductive Owner where
  | static
  | parameter (binder : Link .owner)
  | bound (binder : Link .resultOwner)  -- in the declared result
  -- One opening per result binder at a receiving declaration. Both
  -- links belong to the receiving world.
  | opened (localSlot : Link .localValue) (binder : Link .resultOwner)
  | lexical (scope : Link .scope)
  | regionInput (slot : Link .input)
  | resultField (field : Link .field)  -- owning sibling in the result contract
  | resource (slot : Link .localValue)
  | building (region : Link .regionBuild)
  | symbolic (symbol : Id .symbol)
  | container  -- the actual backing of the enclosing record

-- A generic head can require Monad[M] before M has a concrete ceiling.
inductive CapRef where
  | declared (id : Id .cap)
  | parameter (slot : Link .cap)

mutual
  inductive TypeRef where
    | nominal (id : Id .type)
    | member (head : Id .type) (arguments : List TypeArgument)
    | parameter (binder : Link .type)

  inductive TypeArgument where
    | type (value : TypeRef)
    | mode (value : Mode)
    | callable (kind : CallableKind)
    | cap (value : CapRef)
    | owner (value : Owner)
    -- SliceValue type arguments can leave either bound to its receiving
    -- axis. A missing step has its own marker, even on a unit-stride axis.
    | omittedBound
    | defaultAdvance
end

-- Keep the declared domain of A in choice and view A in bind.
inductive ResultDomain where
  | ordinary | view

inductive Binder where
  | cap (slot : Link .cap) (name : Name)
  | result (slot : Link .result) (name : Name) (domain : ResultDomain)
  | departures (slot : Link .departures) (name : Name)
  | type (slot : Link .type) (name : Name)
  | owner (slot : Link .owner) (name : Name) (access : Access)
  | mode (slot : Link .mode) (name : Name)

structure Requirement where
  head : Id .knowhow
  arguments : List TypeArgument
  site : Span

-- A constraint consumes no argument position.
structure Parameters where
  binders : List Binder
  requirements : List (Link .requirement × Requirement)

inductive Nullability where
  | required | nullable

structure Loan where
  target : TypeRef
  owner : Owner
  access : Access
  presence : Nullability

inductive Storage where
  | value (type : TypeRef)
  | borrow (loan : Loan)
  | view (type : TypeRef) (access : Access)
  | functorField (contract : Link .functorContract)
  | functorView (contract : Link .functorContract)
  | actionField (contract : Link .actionContract)
  | actionView (contract : Link .actionContract)
  | handle (type : TypeRef) (lender : Owner)
  | ownHandle (type : TypeRef)
  | ownException (type : TypeRef) (access : Access)
  | ownSwarm (provider : TypeRef)
  | borrowedSwarm (provider : TypeRef)
  | ownRegion (schema : TypeRef)
  | borrowedRegion (schema : TypeRef) (access : Access)
  -- A child is always readonly. Its slot can still be writable.
  | childRegion (schema : TypeRef) (parent : Owner)

structure Field where
  slot : Link .field
  name : Name
  binding : Access
  storage : Storage

inductive TypeForm where
  | intrinsic
  | abstractType
  | product (fields : List Field)
  | array (element : Storage) (axis : TypeRef)
  | sum (alternatives : List (Name × List Field))
  | enumeration (backing : TypeRef) (members : List (Name × Int))
  | brand (backing : TypeRef)
  | view (components : List Field)
  | region (roots : List Field)
  | nativeHandle

structure TypeContents where
  form : TypeForm
  parents : List TypeRef
  families : List (Id .family)

structure TypeDecl where
  origin : Name
  parameters : Parameters
  definition : Definition TypeContents

inductive Payload where
  | single (storage : Storage)
  | fields (ordered : List Field)

-- Each term already has a bound. An individual owner contributes
-- its singleton. No term can itself be a union.
inductive UnionTerm where
  | owner (value : Owner)
  | parameter (set : Link .ownerSet)

-- Only a direct parameter occurrence on an input reader collects a
-- contribution. A union uses established bounds even in that position.
inductive OwnerBound where
  | members (first : Owner) (others : List Owner)
  | parameter (set : Link .ownerSet)
  | union (first second : UnionTerm) (others : List UnionTerm)

-- The binder scopes over its payload. Establish the bound outside it.
structure ResultOwner where
  binder : Link .resultOwner
  name : Name
  bound : OwnerBound

inductive Result where
  | parameter (slot : Link .result)  -- a complete result, including any owner bound
  | void | bottom
  | payload (value : Payload)
  -- Sharing follows repeated binder links in the payload. Equal bounds
  -- on separate binders do not establish a shared owner.
  | bounded (first : ResultOwner) (others : List ResultOwner) (value : Payload)

-- X | Y can combine two still-open sets. Each may later be empty.
inductive CheckedDeparture where
  | exception (type : TypeRef)
  | parameter (slot : Link .departures)

structure Effects where
  incoming : List (Id .symbol)
  checked : List CheckedDeparture

structure Signature where
  ownerSets : Std.HashMap (Link .ownerSet) Name  -- no call positions
  parameters : Parameters
  inputs : List (Link .input)
  result : Result
  effects : Effects

-- A receiver-bound function cannot be supplied by a procedure, even
-- when the two signatures have the same empty effects.
structure FunctorContract where
  owner : Owner
  invocation : Signature

-- The receiver lives in this owner. Invocation has its own signature
-- and incoming requirements. An effect set alone grants no nominal cap.
structure ActionContract where
  owner : Owner
  invocation : Signature
  cap : Option CapRef

inductive Input where
  | ordinary (storage : Storage)
  | function (contract : Signature)  -- lexical holder of receiverless code
  | hereBody (contract : Signature)
  -- ∃[arg P, A -> P] qualifies just this action formal. Its invocation
  -- has one positional input referring back to P. A is in the outer scope.
  | qualifiedAction (binder : Link .argumentContract) (name : Name)
      (producer : Result) (contract : Link .actionContract)
  | witness (binder : Link .argumentContract)

inductive SymbolContract where
  | variable (parameters : Parameters) (storage : Storage)
  | procedure (signature : Signature)
  | hereExit (signature : Signature)

structure GlobalDecl where
  origin : Name
  binding : Access
  storage : Storage

structure SymbolDecl where
  origin : Name
  contract : SymbolContract

structure Capability where
  origin : Name
  parents : List (Id .cap)
  declared : List (Id .symbol)
  included : List (Id .symbol)

-- The head promises a signature even before an implementation is
-- selected. The family key also reaches the operation in World.families.
structure OperationContract where
  family : Id .family
  signature : Signature

structure Knowhow where
  origin : Name
  parameters : Parameters
  operations : List OperationContract

/- Checked uses and departures inside a body -/

structure NameUse where
  written : Name
  binding : Link .binding

-- Argument.formal identifies the parameter independently of written order.
-- Every platform recognizes all three options. Default values remain open.
structure PublishInputs where
  builder : Link .input
  filename : Link .input
  linuxFsyncParent : Link .input
  macosFullFsync : Link .input
  windowsWriteThrough : Link .input

-- The field declaration can refer to its container. A projection retains
-- the effective slot permission and storage through this particular base.
inductive Place where
  | global (id : Id .global)
  | input (slot : Link .input)
  | localValue (slot : Link .localValue)
  | active (symbol : Id .symbol)
  | field (base : Place) (member : Link .field) (binding : Access) (storage : Storage)
  | element (selected : Link .element)

inductive CallTarget where
  -- One immediate niladic invocation in the requesting caller. Its own
  -- return supplies the argument. Captures denote live caller places.
  | callerDefault (body : Link .body) (captures : List Place)
  | publish (inputs : PublishInputs)
  | launch (swarm : Place) (entry : Id .family)
  | lexical (family : Id .family)
  -- The opening member of a direct loop needs the actual Iterable[T]
  -- conformance of its receiver, even when the input is empty.
  | iterator (contract : TypeRef) (family : Id .family)
  | qualified (start : TypeRef) (family : Id .family)
  | predecessor (family : Id .family) (method : Id .method)
  -- A generic caller uses its prerequisite. A concrete caller demands
  -- the implementation for the established head arguments at this site.
  | required (constraint : Link .requirement) (operation : Id .family)
  | operation (demand : Requirement) (operation : Id .family)
  | function (input : Link .input)  -- invoke the selection in this formal
  | hereBody (input : Link .input)
  | functor (selection : Link .functor)
  | action (selection : Link .action)
  | perform (symbol : Id .symbol)
  | behave (symbol : Id .symbol)

-- Keep the established array type (including its axis) and ordered
-- elements, including duplicates. Borrow the literal readonly in static.
inductive Literal where
  | boolean (value : Bool)
  | integer (type : TypeRef) (value : Int)
  | text (type : TypeRef) (value : String)
  | array (type : TypeRef) (elements : List Literal)

inductive IdentityTest where
  | same | different

inductive Source where
  | read (place : Place)
  | catchTip (slot : Link .localValue)  -- readonly borrow from this catch
  -- Reuse the delivered result. After advance, the next availability
  -- test sees the updated position of that same lexical cursor.
  | result (call : Link .call)
  | constructed (target : Link .construction)
  -- The canonical readonly receiver can already exist in this owner.
  | singleton (type : TypeRef) (owner : Owner)
  | literal (value : Literal)
  -- Conversion between a numeric brand and its exact backing preserves
  -- bits. A path through that backing retains both brand identities.
  | toBacking (brand : TypeRef) (value : Source)
  | fromBacking (brand : TypeRef) (value : Source)
  | size (array : Place)  -- an independent value of the array’s axis type
  | null (target : TypeRef) (owner : Owner) (access : Access)
  -- An explicit owner test can establish equality on one branch.
  | ownerIdentity (test : IdentityTest) (left right : Owner)
  -- The checked common owner belongs to the selected targets. Keep
  -- the left selection through the right one without reading payloads.
  | referenceIdentity (test : IdentityTest) (shared : Owner) (left right : Place)

-- A caller default gets a checked body at each use. A definition
-- default initializes the parameter at entry in the callee's scope.
inductive ParameterDefault where
  | caller (site : Span)
  | definition (site : Span) (expression : Source)

-- In head:func(Rune) -> bool, head is named and Rune has only a type
-- span. A selected implementation may have its own name for that input.
inductive FormalSite where
  | named (name : Name)
  | unnamed (typeSpan : Span)

structure Formal where
  site : FormalSite
  input : Input
  fallback : Option ParameterDefault

-- Selection precedes use. The destination and the right-hand side can use
-- the same index and still select places in different owners.
structure ArrayElement where
  array : Place
  index : Source
  owner : Owner
  access : Access

inductive StopKind where
  | exclusive | inclusive

inductive Initialization where
  | fields
  | filledArray (count initial : Source)
  -- Evaluate supplied operands in order at construction. A written step
  -- always makes a slice. With no step a slice has at least one open end.
  | range (start stop : Source) (stopKind : StopKind)
  | slice (start stop : Option Source) (stopKind : StopKind) (advance : Option Source)

-- A fresh product can be initialized across several calls. The successful
-- receipt refers to the same construction as its individual field writes.
structure Construction where
  type : TypeRef
  owner : Owner
  initialization : Initialization

-- A region supplies the owner for its roots. Its own acquisition has
-- no placement inside an existing owner.
inductive RegionOption where
  | capacityHint | ptrBits | maxBackingSize | publishHint

inductive InitialPlace where
  | root (region : Link .regionBuild) (member : Link .field)
  | global (id : Id .global)
  | localValue (slot : Link .localValue)
  | field (product : Link .construction) (member : Link .field)

-- A new selection needs a compatible call operator. A field or lexical
-- view already supplies both the selected receiver and its interpretation.
inductive CallableSource where
  | receiver (target : Source) (access : Access) (family : Id .family)
  | read (place : Place)
  -- The producer delivered a view with its receiver already selected.
  | result (producer : Link .call)

inductive Assignment where
  | bind (target : Source)
  | transferBits (value : Source)
  | functor (selection : Link .functor)
  | action (selection : Link .action)

inductive ReturnTarget where
  | supplier (scope : Link .scope)
  | ownInvocation

-- A fresh declaration supplies its own storage and access. Existing
-- destinations resolve in the preceding environment.
inductive ReceiverTarget where
  | fresh (slot : Link .localValue)
  | rebind (slot : Place)
  | writeValue (slot : Place)
  | writeThrough (reference : Place)

-- Select from the established contract in the receiving world. A result
-- field and a handoff input have separate link spaces.
structure Receiver (role : Role) where
  site : Span
  source : Link role
  target : ReceiverTarget

inductive HereHeader where
  | parameters (inputs : List (Link .input))
  -- An empty selection still receives a handoff of the full signature.
  | receive (items : List (Receiver .input))

structure HereBody where
  body : Link .body
  supplier : Link .scope
  header : HereHeader
  captures : List Place
  returns : ReturnTarget

inductive Operand where
  | function (use : NameUse)  -- a named family supplied as a function value
  | selected (source : Source) (asPassed : Storage)
  | functor (selection : Link .functor)
  -- Retain the published bound for collection or an inclusion check.
  | action (selection : Link .action) (offered : Link .actionContract)
  | supplied (site : Link .hereBody)
  -- Read the existing callable in this activation, e.g. both occurrences
  -- of accept in token(accept, accept, label).
  | forwarded (input : Link .input)

structure Argument where
  slot : Link .argument
  site : Span  -- the operand, excluding its label
  label : Option Name  -- value -> name, independent of a no-value DefaultRequest
  formal : Link .input
  operand : Operand

inductive InstallationSource where
  | scalar (value : Source)
  | ownedHandle
  | view (place : Place)
  | hereBody (site : Link .hereBody)
  | namedFamily (family : Id .family) (capture : List (Id .symbol))
  | localBody (body : Link .body)

-- The local declares the catch type and target access through ownException.
-- Each invocation binds a fresh holder at that declaration.
structure CatchClause where
  slot : Link .localValue
  body : Link .body

-- A call prepares its arguments at registration. A block reads its
-- lexical places when it runs. The registering point supplies the site.
inductive Deferred where
  | call (call : Link .call)
  | block (body : Link .body) (catches : List CatchClause) (finalizer : Option (Link .body))
  | handler (first : CatchClause) (others : List CatchClause) (finalizer : Option (Link .body))

-- A single release obligation changes hands through construction,
-- return, local receipt and entry to a consuming operation.
inductive RegionHolder where
  | building (region : Link .regionBuild)
  | pendingResult (region : Link .regionBuild)
  -- A delivered owning field can still be needed during reception.
  | resultField (call : Link .call) (field : Link .field)
  | localValue (slot : Link .localValue)
  | publishing (site : Link .call)
  -- The callee can owe release before the parameter name is bound.
  | input (slot : Link .input)

-- Static exits name a site. A drain retains each actual registration.
inductive Cleanup (entry : Type) where
  | releaseRegion (holder : RegionHolder)
  -- A second installation of a symbol can hide a still-live resource.
  | disposeHandle (installed : Link .installation)
  | restore (installed : Link .installation)
  | deferred (registration : entry)
  | finallyBody (body : Link .body)

-- A bare use takes the incoming tip. For an explicit operand the
-- nearest lexical catch, if any, supplies the identity comparison.
inductive ThrowSource (operand : Type) where
  | incoming (slot : Link .localValue)
  | supplied (value : operand) (nearest : Option (Link .localValue))

inductive Destination where
  | nextCall (call : Link .call)
  | next (point : Link .point)
  | resume (traversal : Link .traversal)
  | returnTo (scope : Link .scope)
  | caught (handler : CatchClause)
  | propagate
  | finishFragment  -- advance startup, retaining the module activation

structure ExitPath where
  cleanup : List (Cleanup (Link .registration))
  destination : Destination

structure Installation where
  site : Span
  scope : Link .scope
  symbol : Id .symbol
  source : InstallationSource

inductive Receipt where
  | discard
  | initialize (slot : Link .localValue)
  -- Open every result binder at this fresh local. Only written names
  -- have entries. Proven reuse of an existing owner uses initialize.
  | openOwners (slot : Link .localValue) (names : Std.HashMap (Link .resultOwner) Name)
  -- One field can supply several receivers. The result stays complete.
  | receiveFields (items : List (Receiver .field))
  | deliver
  | install (binding : Link .installation)

inductive Completion where
  | bottom
  -- Preparation leaves through the return boundary. Entry has no
  -- continuation or catch in the departing invocation.
  | transfer (result : Result) (cleanup : List (Cleanup (Link .registration)))
      (boundary : Link .scope)
  | void (exit : ExitPath)
  | normal (result : Payload) (receipt : Receipt) (exit : ExitPath)

inductive DefaultRequest where
  | omitted
  | named (site : Span) (label : Name)  -- the whole request and the name after ->

-- In public binder order. A checked call can substitute a whole
-- result (including a view or an action) and an empty checked set.
-- A private argument witness is obtained from the offered action instead.
inductive GenericActual where
  | argument (value : TypeArgument)
  | result (contract : Result)
  | departures (checked : List CheckedDeparture)

structure Call where
  site : Span  -- begins at the first written token, including a grouped receiver
  scope : Link .scope
  writtenName : Option NameUse  -- a world binding, absent for calls through formals
  target : CallTarget
  substitution : List GenericActual
  explicitArguments : List Argument  -- written order, regardless of formal position
  -- Both lists follow formal order. Prepare caller defaults after all
  -- explicit operands. Definition defaults have no pre-entry argument.
  callerDefaults : List (DefaultRequest × Argument)
  definitionDefaults : List (DefaultRequest × Link .input)
  effects : Effects
  completion : Completion
  failures : List (TypeRef × ExitPath)  -- retain handler order

structure Scope where
  extent : Span
  enclosing : Option (Link .scope)

structure LocalValue where
  name : Name
  scope : Link .scope
  binding : Access
  storage : Storage

-- Each traversal takes its own input once. A resume edge continues that
-- traversal. A second traversal can read the same saved value.
structure RangeTraversal where
  selector : Source
  item : Link .localValue
  body : ExitPath
  exhausted : ExitPath

-- The local contract needs no link into the peer's world.
structure PacketEndpoint where
  slot : Link .endpoint
  message : TypeRef

-- Empty parentheses ask for an ordinary completion, even with a payload.
inductive ReturningTest where
  | bare
  | empty
  | value (slot : Link .localValue)

-- A while back edge reaches the test in the same invocation. An explicit
-- full scope in its body has its own invocation and normal continuation.
inductive Operation where
  -- A send has a normal continuation without a delivery result. Only a
  -- validated whole region can reach the receiving local and its successor.
  | sendPacket (endpoint : PacketEndpoint) (source : Place) (next : ExitPath)
  | receivePacket (endpoint : PacketEndpoint) (slot : Link .localValue) (next : ExitPath)
  | initialize (place : InitialPlace) (assignment : Assignment) (exit : ExitPath)
  -- The destination's ownException declaration fixes type and access
  -- before the consuming handoff selects a target from the live holder.
  | takeException (holder destination : Link .localValue) (next : ExitPath)
  -- A failed predicate can originate a fresh standard error here.
  | raiseError (error : Id .type) (exit : ExitPath)
  | forwardException (source : ThrowSource Place) (exit : ExitPath)
  -- Automatic rethrow constructs a standard wrapper at this point.
  | wrapException (cause : ThrowSource Source) (exit : ExitPath)
  | assign (place : Place) (assignment : Assignment) (exit : ExitPath)
  -- Each option has its own failure edge before acquisition. Only the
  -- successful edge of acquireRegion starts an obligation for this build.
  | regionOption (region : Link .regionBuild) (option : RegionOption)
      (value : Source) (next : ExitPath)
  | acquireRegion (region : Link .regionBuild) (schema : TypeRef) (next : ExitPath)
  -- The selected intrinsic borrows the destination for allocation and
  -- the source for reading. Binding an existing child uses Assignment.bind.
  | embedRegion (destination source : Place) (receipt : Receipt) (next : ExitPath)
  | construct (target : Link .construction) (next : ExitPath)
  | complete (target : Link .construction) (receipt : Receipt) (exit : ExitPath)
  | selectElement (selected : Link .element) (element : ArrayElement) (next : ExitPath)
  | selectFunctor (selection : Link .functor) (source : CallableSource)
      (contract : Link .functorContract) (next : ExitPath)
  | selectAction (selection : Link .action) (source : CallableSource)
      (contract : Link .actionContract) (next : ExitPath)
  | iterate (traversal : Link .traversal) (range : RangeTraversal)
  -- A single-brace body can resume the current yield or end the whole
  -- traversal. A return still uses the body's lexical return target.
  | feedback (value : Option Source)
  | breakTraversal
  | test (condition : Source) (yes no : ExitPath)
  | presence (subject : Source) (absent : ExitPath)
      (loan : Option (Link .localValue)) (present : ExitPath)
  | installScalar (binding : Link .installation) (next : ExitPath)
  | ifReturning (test : ReturningTest) (yes no : ExitPath)
  | registerDefer (site : Link .registration) (action : Deferred) (next : ExitPath)
  | fullScope (body : Link .body) (normal : ExitPath)
  -- Prepare each component under its declared storage where its expression
  -- finishes. The pending fields survive together only on successful exit.
  | prepareField (field : Link .field) (source : Source) (next : ExitPath)
  | returnFields (exit : ExitPath)
  -- The pending result retains release responsibility through cleanup.
  | returnRegion (region : Link .regionBuild) (exit : ExitPath)
  | returnValue (value : Source) (exit : ExitPath)

structure Point where
  site : Span
  scope : Link .scope
  operation : Operation
  failures : List (TypeRef × ExitPath)

structure Body where
  scope : Link .scope
  entry : Destination
  points : Std.HashMap (Link .point) Point
  constructions : Std.HashMap (Link .construction) Construction
  calls : Std.HashMap (Link .call) Call
  locals : Std.HashMap (Link .localValue) LocalValue
  installations : Std.HashMap (Link .installation) Installation

/- One interpretation per identity within this world -/

inductive Implementation where
  | sourceLocation
  | checked (body : Link .body)
  | native (entry : String)
  -- Both calls have bottom result. Only actorDone requests a CoD drain.
  | actorDone
  | hostExit

structure Method where
  origin : Name
  signature : Signature
  implementation : Implementation

inductive FamilyOwner where
  | free
  | symbolic (symbol : Id .symbol)
  | member (receiver : Id .type)
  | operation (head : Id .knowhow)

structure FamilyContents where
  methods : Std.HashMap (Id .method) Method
  outstanding : List (Id .symbol)

structure FamilyDecl where
  origin : Name
  owner : FamilyOwner
  kind : CallableKind
  definition : Definition FamilyContents

-- Local selections and publications are independent. A forwarding path
-- can publish a family without introducing any local binding.
structure Publication where
  binding : Binding
  byDefault : Bool

-- One lexical context spans the ordinary body and all postponed blocks.
-- Startup catches cover only this module's scheduled initialization.
structure TopLevel where
  ordinary : Option (Link .body)
  postponed : List (Link .body)
  catches : List (TypeRef × Link .body)

structure World where
  home : ModulePath
  bindings : List (Link .binding × Binding)
  exports : List Publication
  types : Std.HashMap (Id .type) TypeDecl
  families : Std.HashMap (Id .family) FamilyDecl
  symbols : Std.HashMap (Id .symbol) SymbolDecl
  caps : Std.HashMap (Id .cap) Capability
  knowhows : Std.HashMap (Id .knowhow) Knowhow
  globals : Std.HashMap (Id .global) GlobalDecl
  topLevel : TopLevel
  functorContracts : Std.HashMap (Link .functorContract) FunctorContract
  actionContracts : Std.HashMap (Link .actionContract) ActionContract
  inputs : Std.HashMap (Link .input) Formal
  scopes : Std.HashMap (Link .scope) Scope
  bodies : Std.HashMap (Link .body) Body
  hereBodies : Std.HashMap (Link .hereBody) HereBody

/- Execution preparation. Each interpretation keeps its own local links.
   A reference here selects checked content in this program, never a module UUID. -/

structure InterpretationRef where
  index : Nat
  deriving BEq, Hashable

structure FamilyUse where
  interpretation : InterpretationRef
  family : Id .family

-- Capture-free selection for a closed function contract. The selected
-- method belongs to the retained family interpretation.
structure FunctionValue where
  use : FamilyUse
  method : Id .method

-- A type-qualified call applies the type order to the selected signature.
-- Its qualifier is not an implicit operand.
structure QualifiedMethod where
  linearization : List TypeRef
  provider : TypeRef
  method : Id .method

inductive MethodChoice where
  | ordinary (method : Id .method)
  | qualified (selection : QualifiedMethod)

-- The argument links belong to the calling world, before a winning method
-- is known. Method choices belong to the family's selected interpretation.
structure DispatchCase where
  argumentTypes : List (Link .argument × TypeRef)
  choice : MethodChoice

inductive Resolution where
  | selected (choice : MethodChoice)
  | dispatch (first : DispatchCase) (others : List DispatchCase)

-- A row identifies one placement condition in the launching world.
-- Each owning argument links to the provider's transfer operation.
-- A prepared launch needs a single row covering all owning arguments.
structure LaunchPlacement where
  provider : TypeRef
  condition : Link .placement
  transfers : Std.HashMap (Link .argument) (FamilyUse × MethodChoice)

inductive PreparedTarget where
  | callerDefault
  -- The selected intrinsic keeps its identity. Its static result uses
  -- the start of this original expression in the selected revision.
  | sourceLocation (use : FamilyUse) (method : Id .method) (expression : Span)
  | launch (entry : FamilyUse) (resolution : Resolution) (placement : LaunchPlacement)
  | publish
  | family (use : FamilyUse) (resolution : Resolution)
  | activeHandler
  | function  -- follow the call's input link in the invoking activation
  | suppliedBody
  | functor
  | action

structure Interpretation where
  world : World
  -- Keys refer to calls in this world. A selected family may retain a
  -- different interpretation, for instance the private policy helper.
  calls : Std.HashMap (Link .call) PreparedTarget
  -- Argument keys belong to this supplying interpretation. Equal
  -- signatures can select different functions or the same one twice.
  functions : Std.HashMap (Link .argument) FunctionValue

-- A step names a whole dependency prefix or a postponed block. Its body
-- link belongs to that interpretation, including when two links coincide.
structure Fragment where
  context : InterpretationRef
  body : Link .body

structure Startup where
  entry : InterpretationRef
  hostGlobals : List (Id .global)
  freshTLS : List (Id .symbol)
  -- Installed defaults use the entry's family interpretation. All were
  -- selected against fresh TLS. Two aliases reach one symbol slot.
  entryDefaults : Std.HashMap (Id .symbol) (Id .family)
  -- The entry's own postponed blocks participate. Its ordinary body follows.
  order : List Fragment

structure FusedProgram where
  interpretations : Std.HashMap InterpretationRef Interpretation
  startup : Startup

/- Live evidence, separate from reusable program data. -/

structure ActivationRef where
  index : Nat
  deriving BEq, Hashable

-- Resolve site in the supplier's world. Forwarding keeps both parts for
-- lexical access and control destinations. Invoking the body leaves the
-- current dynamic bindings in place. Never restore TLS from the supplier.
structure LiveHere where
  supplier : ActivationRef
  site : Link .hereBody

structure LiveInstallation where
  installer : ActivationRef
  site : Link .installation

-- A prepared scalar has no place to read again.
inductive Scalar where
  | integer (type : TypeRef) (value : Int)
  | boolean (value : Bool)

inductive HandlerEntry where
  | named (use : FamilyUse) (method : Id .method)
  | localBody  -- the installation itself identifies the anonymous body

-- Abstract target identity within this run. Two receivers can share
-- the same code and owner while retaining different saved arguments.
structure TargetRef where
  index : Nat
  deriving BEq, Hashable

-- The invoking activation can differ from both supplier and installer.
-- Its call site retains the requested call form, including perform vs behave.
structure Caller where
  activation : ActivationRef
  site : Link .call

-- Keep the same instance across delivery. The current holder's links
-- are local to its activation. Nested calls can share a local declaration.
structure RegionRef where
  index : Nat
  deriving BEq, Hashable

-- A borrowed view needs the slots of a particular activation. A managed
-- record keeps its identity through changes to the region's backing.
inductive RecordSelection where
  | lexical (owner : ActivationRef) (target : TargetRef)  -- ordinary data in here
  | localView (activation : ActivationRef) (slot : Link .localValue)
  | resultView (producer : Caller)  -- e.g. the cursor from this opening
  | managed (owner : RegionRef) (target : TargetRef)

-- The contract supplies the target type and nullability. This slice
-- covers absence in a region. A receiver still requires RecordSelection.
inductive RecordLoan where
  | present (selection : RecordSelection) (access : Access)
  | absent (owner : RegionRef) (access : Access)

-- Follow producer to the original openOwners receipt. Forwarding the
-- reader keeps this region even when invocations lend different targets.
structure OwnerOpening where
  producer : Caller
  actual : RegionRef

-- The method is the selected function call operator. The lexical value
-- needs the full receiver selection. In a regional field both targets
-- belong to the one enclosing region.
structure FunctorSelection (target : Type) where
  receiver : target
  access : Access
  use : FamilyUse
  method : Id .method

abbrev FunctorValue := FunctorSelection RecordSelection

-- Observation after resolving the stored tag in this interpretation.
structure StoredFunctor where
  owner : RegionRef
  object : TargetRef
  member : Link .field
  selection : FunctorSelection TargetRef

structure LiveAction where
  receiver : RecordSelection
  access : Access
  use : FamilyUse
  choice : MethodChoice
  opening : Option OwnerOpening  -- none for a binder on invocation

-- A forwarded here input keeps its supplier. A passed action keeps the
-- receiver and code. Only invocation needs the current installations.
inductive LiveCallable where
  | function (value : FunctionValue)
  | functor (value : FunctorValue)
  | hereBody (supplied : LiveHere)
  | action (selection : LiveAction)

-- These selections survive preparation without capturing entry-time supplies.
inductive DirectTarget where
  | functor (value : FunctorValue)
  | lexical (use : FamilyUse) (choice : MethodChoice)
  | hereBody (supplied : LiveHere)

inductive Invocation where
  | direct (target : DirectTarget)
  | handler (active : LiveInstallation) (entry : HandlerEntry)
  | action (selection : LiveAction) (incoming : List LiveInstallation)

inductive Activation where
  | topLevel (context : InterpretationRef)
  | invoked (caller : Option Caller) (invocation : Invocation)
      (callables : Std.HashMap (Link .input) LiveCallable)
  | fullScope (enclosing : ActivationRef) (site : Link .point)

-- A rebind writes the slot. A write through it changes the payload.
inductive ScalarRole where
  | payload | referenceSlot

-- A bits field identifies the payload by both record and member.
-- It cannot stand in for a reference binding slot.
inductive ScalarTarget : ScalarRole → Type where
  | lexical (owner : ActivationRef) (target : TargetRef) : ScalarTarget role
  | managed (owner : RegionRef) (target : TargetRef) : ScalarTarget role
  | field (base : RecordSelection) (member : Link .field) : ScalarTarget .payload

-- Resolve the formal in the reading activation and the installation in
-- its installer. Neither lookup requires the departing caller to be live.
inductive ScalarRead where
  | payload (reader : ActivationRef) (source : ScalarTarget .payload) (value : Scalar)
  | input (reader : ActivationRef) (slot : Link .input) (value : Scalar)
  | active (reader : ActivationRef) (binding : LiveInstallation) (value : Scalar)

inductive GraphWidth where
  | bits32 | bits64

-- Moving the outer storage changes its backing identity. Every child
-- keeps its position relative to its immediate parent.
structure BackingRef where
  index : Nat

structure SwarmRef where
  index : Nat
  deriving BEq, Hashable

structure LiveSwarm where
  provider : Id .type
  owner : ActivationRef  -- owning activation in the main process

-- The owner of the binding changes at handoff. The swarm responsible
-- for release stays the same. An ordinary local region has no swarm.
inductive RegionLocation where
  | owned (activation : ActivationRef) (holder : RegionHolder) (backing : BackingRef)
      (swarm : Option SwarmRef)
  | embedded (parent : RegionRef) (byteOffset : Nat)
  | propagating (backing : BackingRef)  -- no remaining obligation on the sender

structure LiveRegion where
  width : GraphWidth
  location : RegionLocation

-- A stored slot and the child it selects have separate positions in the
-- container. A lexical borrow retains the selected RegionRef across rebinds.
inductive BorrowedRegionSlot where
  | input (activation : ActivationRef) (slot : Link .input)
  | localValue (activation : ActivationRef) (slot : Link .localValue)
  | stored (container : RegionRef) (byteOffset : Nat)
  deriving BEq, Hashable

-- Observations in the source region. Absence needs no registration.
-- A child has its own identity outside the reference lookup interface.
inductive MappedEdge where
  | absent
  | target (source : TargetRef)
  | child (source : RegionRef)

-- The interpretation supplies the concrete type and its field links,
-- including roots hidden by the caller's view. Only observed edges appear.
structure MappedFields where
  context : InterpretationRef
  type : TypeRef
  edges : List (Link .field × MappedEdge)

structure TargetMapping where
  destination : TargetRef
  access : Access  -- upper bound on access through this registration
  fields : MappedFields

-- One evaluation of embedRegion. All roots share these registrations.
-- Target keys are relative to the source region. Corresponding targets
-- belong to the new child inside the evaluated left operand. Registration
-- supplies identity even before the destination payload is readable.
structure LiveEmbedding where
  activation : ActivationRef
  site : Link .point
  source : RegionRef
  destination : RegionRef
  roots : MappedFields
  targets : Std.HashMap TargetRef TargetMapping
  children : Std.HashMap RegionRef RegionRef

structure HandleRef where
  index : Nat

inductive LaunchedOwner where
  | region (resource : RegionRef)  -- follow its location to the releasing swarm
  | handle (resource : HandleRef) (swarm : Option SwarmRef)

-- Successful handoff at a named entry. Follow the launcher's argument
-- links to the receiving formals. The child borrows the target swarm.
-- The launcher's active installations stay with the launcher.
structure LiveLaunch where
  launcher : Caller
  target : SwarmRef
  child : ActivationRef
  owners : Std.HashMap (Link .argument) LaunchedOwner
  launcherBindings : List LiveInstallation
  childInitialTLS : List (Id .symbol)

-- The actual category of a cause determines its standard wrapper.
-- The callable's declared checked departures remain in Effects.
inductive ExceptionKind where
  | checked | unchecked

structure ExceptionObject where
  type : TypeRef
  object : TargetRef
  kind : ExceptionKind
  createdAt : Option Span  -- observed construction site, independent of identity

-- Follow the same owner through propagation, even after the sending
-- activation ends. RegionLocation identifies who owes release.
structure Raised where
  owner : RegionRef
  target : ExceptionObject

-- Only a catch retains both views. A plain arrival uses the same object
-- for both. The next holder gets only the selected object, even on widening.
inductive ExceptionSelection where
  | caught (matched tip : ExceptionObject)
  | held (target : ExceptionObject)

-- Follow immediate causes within one owner. Existing objects retain
-- their identities. The trace itself is outside these observations.
structure ExceptionChain where
  selection : ExceptionSelection
  causes : Std.HashMap TargetRef ExceptionObject

-- Observations in an ordinary full scope. Each list is in arrival order.
-- An active registration has already left ScopeDrain.remaining.
inductive DeferredFailures where
  | pending (queue : List Raised)
  | blockFailure (entry : Link .registration) (own : Raised) (pending : List Raised)
  -- Between catch invocations only incoming is eligible for this visit.
  | visiting (entry : Link .registration)
      (unmatched incoming outgoing : List Raised)
  | finalizing (entry : Link .registration) (pending : List Raised)

inductive PreparedArgument where
  | hereBody (supplied : LiveHere)  -- retain the original synchronous supply
  | function (value : FunctionValue)
  | action (selection : LiveAction)
  | functor (value : FunctorValue)
  | scalar (value : Scalar)
  | scalarLoan (target : ScalarTarget .payload) (access : Access)
  | borrow (loan : RecordLoan)
  -- Preparing a consuming input identifies the region. RegionLocation
  -- records who still holds the release obligation at this point.
  | ownRegion (region : RegionRef)
  -- Two possible destinations can take different objects in that region.
  | ownException (region : RegionRef) (target : ExceptionObject)

-- In preparation order, before any receiving list reorders or omits inputs.
abbrev PreparedArguments := List (Link .argument × PreparedArgument)

-- An acquired action retains its receiver and method through later operands.
-- Only Invocation.action records the installations at entry.
inductive PreparedCallee where
  | direct (target : DirectTarget)
  | action (selection : LiveAction)

-- Argument links belong to the preparing call in context. On a tail
-- transfer the destination belongs to the surviving caller.
structure PreparedCall where
  context : InterpretationRef
  site : Link .call
  target : PreparedCallee
  arguments : PreparedArguments
  destination : Caller

-- One occurrence per successful registration, even at a repeated site.
-- A delayed block or handler reads its lexical places when it runs.
inductive LiveRegistration where
  | call (site : Link .registration) (prepared : PreparedCall)
  | delayed (site : Link .registration)

-- A prepared value already exists under the caller's argument link.
-- A definition default produces its value during initialization instead.
inductive ParameterSource where
  | prepared (slot : Link .argument)
  | definition (value : PreparedArgument)

-- In declaration order, with input links in the callee's interpretation.
abbrev BoundInputs := List (Link .input × ParameterSource)

-- A failure leaves only the completed prefix of the interrupted phase.
-- A method may still await dispatch on the arguments. An action acquired
-- before the first argument already has a selection even if that input fails.
-- Both entered cases retain every prepared input, including owning ones
-- whose parameter names have yet to be initialized.
inductive CallAttempt where
  -- In outer(inner(x)), the outer target survives while inner runs.
  | preparing (caller : Caller) (selected : Option PreparedCallee)
      (prepared : PreparedArguments) (argument : Link .argument)
  | preparationFailed (caller : Caller) (selected : Option PreparedCallee)
      (prepared : PreparedArguments) (argument : Link .argument) (failure : Raised)
  | initializationFailed (call : PreparedCall) (callee : ActivationRef)
      (bound : BoundInputs) (input : Link .input) (failure : Raised)
  | ready (call : PreparedCall) (callee : ActivationRef) (bound : BoundInputs)

inductive CallableExit where
  | bodyFailure (failure : Raised)
  | void
  | ready (value : Scalar)
  | transfer (prepared : PreparedCall)

-- Observed before settling intervening cleanup. A void response is still
-- feedback. The traversal's own final void completion belongs to its Call.
inductive HandoffExit where
  | feedback (value : Option Scalar)
  | breakTraversal
  | outward (departure : CallableExit)

-- Selected transfers. A borrowed payload read remains visible even
-- when the destination is a fresh value. Binding alone reads no payload.
inductive ScalarDelivery where
  | write (destination : ScalarTarget .payload) (value : Scalar)
  | copyFrom (destination source : ScalarTarget .payload) (sourceAccess : Access)
  | borrow (slot : ScalarTarget .referenceSlot)
      (source : ScalarTarget .payload) (access : Access)
  -- A new reference can materialize bits in the enclosing full scope.
  | materialize (slot : ScalarTarget .referenceSlot)
      (owner : ActivationRef) (target : TargetRef) (value : Scalar)

-- A successful single result. Follow producer to the call for its
-- destination. Returning null is a receipt even without a target.
structure RecordReception where
  producer : Caller
  loan : RecordLoan

-- Fields of a delivered view or structural result in the caller's contract.
-- Keep owning fields even when omitted from receiveFields.
structure FieldReception where
  producer : Caller
  -- Independent scalar results after successful cleanup, including
  -- fields selected zero or several times. A borrowed read stays separate.
  scalars : Std.HashMap (Link .field) Scalar
  owners : Std.HashMap (Link .field) RegionRef
  recordLoans : Std.HashMap (Link .field) RecordLoan
  -- Existing destinations are fixed before the producer call. One entry
  -- per scalar receiver in receipt order, without ordering the writes.
  deliveries : List ScalarDelivery

-- The body's invoking Caller identifies the yield, possibly in a forwarding
-- helper. Its LiveHere identifies the supplier. Break resumes after the call.
structure Handoff where
  traversal : Caller
  body : ActivationRef
  -- In scalar receiver order, including repeated selections of one input.
  -- Existing destinations are fixed after payload preparation, before writes.
  deliveries : List ScalarDelivery
  exit : HandoffExit

-- A failed argument leaves only the earlier inputs. On success follow
-- the entered body's caller to the yield site, even for an empty header.
inductive YieldAttempt where
  | failed (offer : Caller) (prepared : PreparedArguments)
      (argument : Link .argument) (failure : Raised)
  | entered (payload : PreparedArguments) (handoff : Handoff)

-- Each member carries its own release obligation. A nested batch occupies
-- one position. The separate body failure never supplies a drain item.
structure ExceptionBatch where
  aggregate : Raised
  members : List Raised
  bodyFailure : Option Raised

-- Observations of one owning control. Only reception identifies a new
-- Handoff.body. A preceding body can end while its member is still held.
inductive DrainPoint where
  | preparing (held : Option Raised)
  | preparationFailed (held : Option Raised) (failure : Raised)
  | received (body : ActivationRef) (incoming : Raised) (replaced : Option Raised)
  | leaving (held : Option Raised)
  | thrown (member : Raised)  -- propagation now owns this member

structure ExceptionDrain where
  traversal : Caller
  control : Link .localValue
  batch : ExceptionBatch  -- members still in the collection at this point
  point : DrainPoint

-- Inside one Actor, retain the outer work while an inner scope drains.
-- Deferred failures belong to the scope that owns the registrations.
structure ScopeDrain where
  activation : ActivationRef
  scope : Link .scope
  remaining : List (Cleanup LiveRegistration)  -- next first
  departure : Option CallableExit  -- absent for a drain without a callable exit
  deferredFailures : DeferredFailures

structure ActorDrain where
  request : Caller
  scopes : List ScopeDrain  -- innermost first

inductive ChildPhase where
  | running (current : ActivationRef)
  | draining (work : ActorDrain)

structure LiveCalls where
  program : FusedProgram
  activations : Std.HashMap ActivationRef Activation
  regions : Std.HashMap RegionRef LiveRegion
  -- Keep the chain with its owner as the release obligation moves.
  exceptions : Std.HashMap RegionRef ExceptionChain
  borrows : Std.HashMap BorrowedRegionSlot RegionRef
  embeddings : List LiveEmbedding
  swarms : Std.HashMap SwarmRef LiveSwarm
  children : Std.HashMap ActivationRef ChildPhase  -- keyed by LiveLaunch.child

inductive SendFeedback where
  | noFaultReported
  | systemicFault

-- The source region must be ordinary. Check its location at selection,
-- independently of the Actor's swarm membership. Feedback concerns the
-- facility and gives no evidence of this packet's delivery.
structure PacketSend where
  sender : ActivationRef
  site : Link .point
  source : RegionRef
  feedback : SendFeedback

-- A private assembly can still need release without exposing a typed root.
-- The receiver has no dependency on a sender activation or send outcome.
inductive PacketReception where
  | incomplete (storage : BackingRef)
  | invalid (storage : BackingRef)
  | validated (packet : RegionRef)

structure PacketReceive where
  receiver : ActivationRef
  site : Link .point
  reception : PacketReception

inductive PublishResult where
  | failedBeforeInstall (failure : Raised)
  | installed
  | syncFailed (failure : Raised)  -- this call installed the complete image

-- Both cases name the publishing call in its caller's activation. Only
-- entry transfers release responsibility. The consumed builder identifies
-- this attempt after release without granting further access to the region.
inductive PublishExit where
  | argumentFailed (caller : Caller) (argument : Link .argument) (failure : Raised)
  | consumed (caller : Caller) (builder : RegionRef) (filename : String)
      (result : PublishResult)

inductive ShutdownCause where
  | normal
  | startupFailure (activation : ActivationRef) (failure : TypeRef)
  | commandFailure (failure : TypeRef)
  | actorDone (localWork : ActorDrain)  -- module registrations stay in ModuleLifetime

-- The active fragment shares its module's activation across intervening
-- fragments. A successful catch continues after the interrupted fragment.
inductive ProgramPhase where
  | initializing (activation : ActivationRef) (body : Link .body)
  | recovering (activation : ActivationRef) (interrupted handler : Link .body)
  | command (activation : ActivationRef)
  | shutdown (cause : ShutdownCause)

structure ModuleLifetime where
  live : LiveCalls
  phase : ProgramPhase
  ready : List (Id .global)
  -- Successful module registrations in actual registration order across
  -- all prefixes, blocks and the command. Drain from the end.
  registered : List (ActivationRef × LiveRegistration)

end CoDIR
