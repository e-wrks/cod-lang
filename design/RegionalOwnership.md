# CoD regional ownership: syntax, semantics and use

Design revision: 170 · Recorded: 2026-12-08 · Status: design draft with scoped confirmed requirements.


## Ref and ptr declaration direction

H-567/H-568 forbids inferring C++ object copying/moving from these declarations or operators. Whole-payload transfer is limited to pure bits. Reference binding retains target identity and actual owner; ownership transfer changes release responsibility, not the regional graph. Explicit graph transfer and callable construction retain their separate contracts. H-563 confines callable-view storage to lexical scopes; a region or regional field cannot store such a value. [D-22](ConstructionAndAcquisition.md#storage-eligibility-and-payload-transfer) owns compound consequences.

H-309 confirms `ptr next:Node` as the declaration shape for a stored pointer field. It also directs ordinary variables toward ref or ptr declarations, eliminating let/var-style variable declarations. H-311 separately permits direct bits fields with val or no modifier. For reference declarations, ref must reject reads before initialization at compile time; dereferencing ptr may produce a null-pointer exception. H-313 accepts the coordinated checked-NPE and val increment; native evidence and remaining source boundaries are recorded separately.

Ordinary declarations use ref/ptr for reference bindings and val for independent bits storage. An object view is annotated with its target type, such as Node, with owner annotations where needed. Ordinary construction and builtin indexing of an addressable array element supply such views. Dedicated region declarations and symbolic effects retain their separate resource/binding contracts. Let/var declarations and reference type constructors have no compatibility parser path.

### Separate initialization, absence and access

Three facts must remain distinct:

1. Whether a binding or stored edge has an established target.
2. Whether the target's payload has been initialized sufficiently for the requested read.
3. Whether that target's owner is still live and this access has the required permissions.

H-309/H-313 requires compile-time rejection before initialization. A readable ref denotes a non-null valid target; a potentially null ptr cannot silently acquire that guarantee. A ptr may represent absence and raise NPE when an actual dereference needs a target. This is not permission to read an arbitrary uninitialized address or bits payload. H-297's payload-read checks, fixed owners, no pointer arithmetic, same-owner stored edges and const access remain independent constraints.

No target absence policy makes a dangling reference acceptable. A null check cannot establish that an already-consumed or expired owner is live. NPE delivery should integrate with the established exception/cleanup mechanism rather than rely on a host segmentation fault. Its checked status is specified separately in [D-17](ExceptionControl.md#checked-nullpointerexception); the accepted allocation failures remain unchecked. NullPointerException is the accepted intrinsic checked category; broader pointer-conversion syntax remains separate.

The keyword distinction does not imply that ref bindings are immutable or ptr bindings own their targets. The existing const-binding versus readonly-target distinction should remain orthogonal. Ref rebinding requires a proven non-null target with the same owner and admissible access. Declaration groups retain definite payload initialization; parameter omission retains the accepted callee-local default.

### Independent binding and target qualifiers

The wider ownership draft retains its separate qualification and implementation boundaries.

H-366–H-369 give one qualifier rule for ordinary declarations, parameters, fields and aliases. Declaration-leading `const` restricts mutation of the declared binding/storage. Type-leading `const` restricts access to its target. The two restrictions combine independently; neither freezes storage globally or extends a lifetime.

| Reference declaration | Rebind this slot | Write through the resulting view |
| --- | --- | --- |
| `ptr p:T` / `ref p:T` | Allowed by owner/type/nullability constraints | Allowed by target access |
| `const ptr p:T` / `const ref p:T` | Forbidden | Allowed by target access |
| `ptr p:const T` / `ref p:const T` | Allowed by the underlying slot contract | Forbidden |
| `const ptr p:const T` / `const ref p:const T` | Forbidden | Forbidden |

A readonly source never becomes writable through a declaration, cast, alias, rebind, helper call, capture or returned view. With an omitted annotation, the initializer supplies its target-access restriction. An explicit writable target annotation must be satisfied by the source. Initializers establish a const binding once; target payload initialization remains a separate operation. Group-leading const applies to every declared binding, while each type annotation controls its own target access.

Ordinary parameter syntax is `[const] [val | ref | ptr] name : [const] T [in O]`. Leading const restricts the callee-local parameter binding and is excluded from callable signature identity and ordinary overload selection. Type const remains an access contract and retains H-302's qualifier-sensitive method selection. H-272 default bits arguments still materialize independent callee-local storage; an explicit owner selects an external borrow. Weakening writable access to readonly does not copy or freeze the borrowed target. Assignment-family destination parameters still select the caller's destination slot under their separate contract; a local qualifier cannot bypass that slot's access/type constraints.

For val storage there is no separate reference slot: declaration const protects its own bits payload; type const also restricts access to that payload. Copies can create independent writable bits storage when their destination contract allows it. For a complete callable value, readonly holder access prevents holder replacement without making its invocation pure or changing independently permitted captured-owner access. Ref/ptr bindings referring to callable holders retain the two independent dimensions and existing nullable rules.

Aliases use `[const] [val | ref | ptr] var name [: [const] T] [in O] -> lvalue`; `:const` may infer the target type. Alias selection always denotes the same place. Leading const restricts writes to the selected slot through that alias; target const restricts accesses derived from its target. Other writable names remain usable. Rebinding through a readonly-target alias still has to satisfy the underlying slot's declared target permission: it cannot store a readonly target in a slot that supplies writable views through another name.

Field qualifiers obey the same rule. A const reference field can be initialized during construction, then cannot be rebound; its writable-declared target remains writable through an otherwise writable path. A readonly-target field may be rebound through a writable containing object, subject to its declared target access. A readonly containing-object path prohibits both field mutation and target writes reached through reference fields. Stored field qualifier contracts participate in structural field matching, so a generic view cannot change the permissions of the actual slot. Qualifiers do not change field layout or relative-reference representation.

Target readonly access propagates through reference fields to other objects, arrays, aliases and further derived views. `p:const Parent` forbids `p.child.value <- 7` even when Parent declares `ref child:Child`. The shallow alternative is explicitly rejected by H-368. Independently obtained writable aliases may still change those objects; readonly readers can observe those changes under H-202. This is access-path restriction, not immutable memory or an optimizer invariant.

Dedicated region carriers retain existing ownership/consumption rules. Leading const does not replace those rules with a new ownership policy; target access is written after the root annotation, such as `region r:const Root`. Ordinary result qualifiers have no named result binding: `[ref | ptr] const T in O` describes readonly target access, while ordinary scalar `T`, `val T` and `const T` supply independent bits. Scalar `T in O` abbreviates `ref T in O`; `const T in O` abbreviates `ref const T in O`. Val has no owner restriction/association and `val T in O` is invalid. Assignment-family destination-view results retain their separate contract. Callable-type parameters/results record target access and nullable modes, not a callee-local binding qualifier. Pure callable behavior is separate and remains deferred under D-19.

Acceptance covers the four reference combinations, fields and grouped/inferred declarations, ordinary parameter signature identity, aliases of reference slots, no access laundering through helpers/captures/results, transitive readonly access with independent writable aliases, same-owner rebind/swaps, default copies versus explicit borrows, callable holder replacement, checked nullability and owner lifetime. D-16 numeric types/promotion, fraction layout, intrinsics, transfers and formatting are unchanged. No regional copy/move, ownership extension, allocator/toolchain change or purity implementation follows.

### Field storage: val, ref and ptr

H-311 distinguishes direct value storage from stored references. H-310 applies to fields explicitly declared ref or ptr, including scalar targets; it does not require every field to be reference-marked.

| Field declaration | Storage in the containing object | Access contract |
| --- | --- | --- |
| `count:i64` | The i64 bits directly; equivalent to val for field storage. | Read/write the field payload, subject to initialization and access checks. |
| `val count:i64` | The i64 bits directly. | Same storage contract as an unmodified bits field. |
| `ref shared:i64` | A reference to i64 storage in the same owner. | The ref initialization-check direction applies. |
| `ptr next:Node` | A potentially null reference to Node in the same owner. | Dereference may produce checked NPE under D-17. |

```text
data Node {
  count:i64,       # Direct bits; equivalent to val count:i64.
  val flags:u32,   # Direct bits.
  ref shared:i64,  # A stored reference, including for a scalar target.
  ptr next:Node,   # A stored, potentially null reference.
}
```

A val/unmodified field occupies payload storage within the containing object. `node.count <- 3` writes those bits; it needs no separate scalar target allocation. The field does not contain a pointer slot that = may rebind. Val describes value storage, not immutability; access qualifiers remain independent. The confirmed decision covers bits fields and does not authorize copying/moving non-bits regional objects inline. H-313 accepts the local/parameter extension below.

For a reference field, its target occupies distinct storage in the same owner. `node.shared` reads the referenced bits, `node.shared <- amount` writes those bits, and `node.shared = other` rebinds the field edge to an admissible same-owner target. Two reference fields may share one target; a payload write is then observable through both, while rebinding one field leaves the other unchanged. Separate target storage does not require a separate host-heap allocation, per-object owner or destructor.

A regional reference field cannot point to a caller/callee stack scalar even when it is alive. Initializing that field must bind valid same-region storage, including fresh storage for an independent scalar initializer. Direct bits-field initialization simply transfers the bits and retains no source reference. No constructor or field assignment may hide a cross-owner edge by copying its native pointer bits.

Intrinsic numeric payloads remain fixed bits. A val/unmodified fraction field may embed those bits; a ref/ptr fraction field stores an edge to a same-owner payload. [D-16](FixedWidthFractions.md#storage-access-and-regional-integration) preserves this distinction. Dense scalar array-element layout is not implicitly changed by the field declaration rule.

Memory accounting distinguishes direct payload fields from reference slots and their targets, counting shared targets once. Stored references remain relocation-safe; neither ref nor ptr introduces pointer arithmetic or cross-owner stored edges. The field representation must preserve relocation without pointer repair.

### Val locals and parameters

H-313 accepts explicit bits storage in lexical scopes and function/procedure parameters. A local val owns its bits storage in its lexical scope; a val parameter receives independent callee-local bits. Neither owns a region or copies a regional object. Val does not imply const. `<-` updates writable payloads; `=` has no builtin reference binding to replace on an existing val. Ref/ptr variables may refer to val storage under the same owner, initialization and access rules. LLVM may keep unaliased bits in registers.

```text
val n:i64 <- 3;
ref borrowed = n;
borrowed <- 4;
function copied(val x:i64) -> i64 { x <- 9; return x; }
```

Fresh val declaration initialization materializes independent lexical bits; `make T` can explicitly reserve the new storage, including delayed initialization. Reads still require definite initialization. H-272/H-273's omitted-parameter behavior remains: default bits parameters target callee-local storage; externally borrowed parameters require their owner annotation. Val parameters cannot name an external owner. Val is not a new overload-selection dimension or permission to allocate non-bits regional objects on the stack. Ordinary scalar results follow H-413/H-414: bare T is val, T in O is ref T in O, and explicit ref/ptr retains its view contract.

A reference to local val storage cannot escape that scope or be stored in a regional object. Future fraction val storage uses D-16's fixed bits with its nonzero-denominator validity requirement; no implicit zero initialization, layout, widening, canonicalization or fraction execution follows. Typed local storage and initialized reference targets remain separate from the nullable-pointer contract.

A val initializer requests a bits copy before its result-producing lexical block, conditional branch or handler ends. This permits copying an intrinsic exception payload out of an ending region. Ref/ptr initialization requests a view and still rejects escaping storage. Const ref may bind a statically known procedure as a fixed lexical callable alias; this is compile-time metadata and introduces no hidden shared-cell allocation or mutable callable-pointer model.

### Scalar results and receiving storage

[Scalar call results](ScalarCallResults.md) owns the complete declaration/assignment matrix and acceptance criteria. A scalar value result carries independent bits, including when its return expression reads existing storage. A new ref/ptr initialized with `=` from that value materializes lexical storage under H-292; initialized with `=` from a borrowed result, it aliases the existing target. Val initialization uses `<-`; ref initialization uses `=` and rejects declaration `<-` under H-416. An explicit independent copy can use `val copy:T <- source; ref r:T = copy;`. The separately confirmed ptr declaration transfer shorthand is unchanged. Later `<-` writes the existing destination, while later `=` only rebinds an existing reference slot; it neither writes a val payload nor creates a target from a bare scalar value. H-415 requires `<-` for scalar val declaration initialization and rejects `val n:T = expression`.

Independent values have no owner association. Their receiving storage still belongs to a lexical scope or region, so references to that storage retain normal lifetime and same-owner constraints. The scalar default does not change non-bits regional results, complete callable values or assignment-family destination views. No receiving context can recover a source alias from an independent result.

### Null literals, tests and statically established owners

H-440 selects `p is null` for null testing under the H-439 reference-identity rule; null remains a reserved literal. H-417 requires a unique statically provable owner even for a nullable ptr. H-418 requires that owner on the receiving declaration or the null literal: `ptr p:T = null` rejects. Accepted forms include `ptr p:T in O = null`, `ptr p:T = null in O` and `ptr p:T = null in here`. If both sides specify owners, the compiler must prove they are the same. Clearing a pointer to bare null uses that pointer's already established owner; it does not forget or change it. The owner must be established when the pointer is initialized. Owner/lifetime checks still reject expired targets; null testing never repairs invalid lifetime.

`here` denotes the current full lexical lifetime scope under D-17: a callable invocation, module scope or explicit `{{ ... }}` scope. H-FULL-SCOPE-CALLABLE-20261117 makes that explicit scope an ordinary implicit invocation: captured vals become local values, while captured references keep their original targets/owners. Ordinary `{ ... }` does not introduce a new owner. A named qualifier denotes an available region or generic owner already admitted by ordinary owner syntax, with the same static uniqueness/lifetime checks. Owner-qualified null supplies an absence value with an owner constraint; it does not allocate a target, create an owner or grant access to region allocation. The target type still comes from the receiving type contract.

H-604 gives `here` a specific invocation-relative role in `yields ref T in here`: it names the selected generator invocation's lexical owner, bound once at entry and retained throughout that for. [D-29](RangedForAndGenerators.md#generator-invocation-owner) specifies the lifetime, views and cleanup consequences. The caller's own in here still names its own scope. This is neither an owner union nor a permission to return ordinary callee-local references after their owner ends; each recursive activation remains a distinct actual owner.

H-419 excludes `outer` and repeated-outer syntax. To refer to storage owned by an enclosing scope, initialize from a variable declared there. A nullable source retains its owner even when null; `=` forwards that null view without reading a target. It copies the selected reference value into a new binding, not a live alias of the source's pointer slot.

```text
proc local_views() -> void {
  ptr anchor:u64 = null in here;
  ref value:u64 = 1u64;
  {{
    ptr p:u64 = anchor;  # Null, with anchor's enclosing-scope owner.
    p = value;          # Captured ref retains the enclosing target/owner.
    p = null;           # Preserve that established owner.

    ptr local_view:u64 = null in here; # This inner full scope's owner.
    # p = local_view; rejects even though local_view is null: different owners.
  }};
}

proc external_view(x:u64 in O) -> void where {owner O} {
  ptr p:u64 in O = null,  # Owner specified by the receiving declaration.
  ptr q:u64 = null in O,  # The literal supplies that same owner.
}
```

A literal's owner qualifier participates in ordinary fixed-owner checks even when the literal has no target. An explicitly mismatched `null in other_owner` cannot clear or initialize an O-owned pointer. A conditional initializer may infer one owner from its qualified/declared view alternatives; null absence itself adds no second owner. Bare null is accepted only with an established expected owner, never as an owner-inference source.

A pointer field inherits its containing region owner and can be initialized/rebound with `=`. Bare/val bits fields use `<-` to initialize their direct payloads. Ref fields reject null or unproven nullable sources and require the containing owner. In an ordinary readable object their targets must be initialized. Within H-562's tracked reservation/construction flow, a field may first receive an established non-null identity whose target still has initialization obligations; those restrictions persist until the required component is ready. During ordinary ADT construction, an independent scalar bits initializer for a ref field creates a fresh target in the containing region. Selecting an existing target preserves its identity. `p is null` inspects the selected reference, whereas a payload read/write can raise checked NPE. Ordinary value-argument evaluation cannot replace this operator’s reference selection, because it may already dereference the argument.

Loop and cleanup checks combine fixed-owner constraints with reaching target, nullability and initialization facts. An initially null pointer already has a statically established owner and can acquire a target within that owner through an ordinary or deferred assignment; its entry path remains null until that assignment succeeds. Static provenance queries cover visible aliases, same-owner conditional results, declared borrowed results and existing regional destinations without executing their effects. Deferred queue paths select the corresponding current region and owning-handle facts at shared branches; a subsequent consumption or release still invalidates access. Unsupported provenance and broader relational analysis remain implementation work. The final reference comparison in p is null does not dereference p. typeof(p is null) and typeof(object.reference_field) inspect declarations without loading the target or raising NPE.

### Reference identity

H-439 selects is as intrinsic reference identity; H-441 adds is not as its exact negation. H-440/H-441 uses p is null and p is not null for absence/non-null testing. Both comparisons select operands once in the same order; negation changes only the resulting boolean. The [D-28 identity contract](RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator) defines the single criterion: selected actual owner plus normalized target locator, interpreted with current owner resolution information. Identity ignores payload equality and binding-slot identity, preserves readonly views, and survives backing growth. Distinct subobjects remain distinct targets even where raw addresses coincide. Optimizations must preserve these observations.

Both operands are evaluated once, left to right, retaining each selected target across later rebinding/growth. The final comparison reads no target payload; intermediate operand evaluation retains ordinary effects, checked NPE and lifetime obligations. Named val storage and direct bits fields can supply existing targets; independent value results do not, and comparison introduces no materialization. This preserves the distinction between owner-free bits and references to their storage.

Bare null obtains the other reference operand’s owner context. Same-owner null pairs compare true, different-owner pairs false; bare null versus bare null without an established owner rejects. Null tests preserve stable-path refinement without extending it across mutation. CoD supplies compatible graph identity-key support; exact transport must preserve same-owner fields, owner-free values and owner lifetimes. No identity operation restores an expired reference, upgrades access or supplies a default graph copier.

### Construction and conversion review

[D-28](RegionalAndLexicalStorageRefactor.md) tracks H-429's distinct regional/lexical reference model. Regional stored edges use relative/local representation; lexical views retain their target owner independently of binding storage, with H-436 distinguishing the lexical slot locator from its contents. Every backed graph field targets the same backing and uses its selected unsigned offset width. Only lexical payloads proved unable to enter the graph may occupy registers or stack storage. Inter-owner loans use nongraph temporaries with the actual target owner and supported layout. [D-28-OWNERS](RegionalAndLexicalStorageRefactor.md#shared-owner-information-from-checked-declarations) records H-437: the compiler tracks explicit, inferred and inherited owner relations and shares sufficient actual-owner identity/current-resolution information across references. Target locators and access/initialization evidence remain distinct; same names or native addresses cannot establish owner equality. H-478/D-28-ADT selects the same nominal reference-bearing ADT in lexical or regional storage, preserving same-owner fields; exact layouts and native support remain outstanding. This supplies no implicit scope region, owner union or lifetime extension.

H-428 treats allocation as an allowed initialization side effect. Failure of a later initializer does not rewind prior allocations or valid publications into an existing live region. Incomplete bindings/readable objects remain unavailable; D-17's failed whole-region acquisition cleanup remains exact. The language provides no allocation checkpoint or automatic undo; applications/libraries may define their own framework within ordinary lifetime/access rules.

A direct `val count:i64` field holds its bits inline. In ordinary regional ADT construction, independent bits supplied to a scalar `ref` or `ptr` field initialize a fresh same-region target. An existing compatible view preserves the selected target, and `null` initializes a ptr to absence. After construction, `<-` writes through the selected target and `=` rebinds the edge. [Scalar field examples](ConstructionAndAcquisition.md#initializing-a-regional-scalar-ptr-field)

The first source rule must handle both a delayed reference target and an allocated-but-uninitialized bits destination. An allocated slot can be a valid destination before it is readable. A ref-backed graph may likewise need its nodes allocated before all cyclic edges can be filled. Merely sharing one region cannot prove those edges initialized. H-562 permits bare typed reservation through `make T [in o]`; an attached initializer block requests completed construction. Identity-only ptr use may precede readiness, but ordinary readable-ref publication requires proved field/target completion. D-22 owns this source distinction and the bounded staged-cycle acceptance; exact aggregate proof coverage remains implementation work. No general runtime initialization registry is introduced.

Pointer declarations require an initializer; explicit null represents absence without reading indeterminate storage. H-417 permits omitted owner annotation only when a unique owner is statically inferable from initialization and its established context. Stored fields inherit the containing owner.

A potentially nullable ptr assigned to ref needs an established non-null fact. Existing branch refinement and H-469's `assert p is not null` may supply it; the latter resolves statically when proven and otherwise checks at runtime with unchecked predicate failure. A following type assertion may narrow the target type but cannot itself add the non-null fact. Refinement preserves the declared ptr type, owner/access/lifetime and payload-init obligations. Rebinding or a possible alias write invalidates relevant facts; a mutable-field test does not justify a later reload after mutation. A fact from assertion success does not reach a handler that catches failure and continues, unless the handler independently establishes it. [D-10](SymbolicDynamicScope.md#predicate-assertions-and-flow-refinement) owns syntax and acceptance. A separate pointer-conversion operation remains unselected; H-273 parameter omission still preserves callee-local bits versus external-owner contracts.

An initialized graph field can refer to its own containing object, including from its first field. Its positive offset from the backing’s magic prefix identifies the object. Zero in a nullable field denotes absence. [Backed graph pointer layout](RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout)

<a id="pending-decisions-and-acceptance"></a>
### Reference initialization and acceptance

H-310–H-315 define direct and reference field storage, readable-reference guarantees, explicit null and checked NPE. H-417 requires a statically established owner. H-317 covers explicit ptr/ref result modes. The [selected graph format](RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout) fixes the encoding for backed fields.

Verify initialized reference targets, rejected nullable sources for required refs, value initialization, checked null dereference with cleanup, and preservation of owner, sharing and relocation. In a placement-init group, verify peer identity before readiness and reject payload access until the required targets have completed construction.

### Nullable call boundaries and cyclic construction

H-317 confirms RO-Q3: explicit ptr parameters and results forward nullable views without reading their targets. For example, `function find(table:Table in O, key:i64) -> ptr Node in O where {owner O};`. An explicit `ptr node:Node in O` parameter may test node is null without a target dereference; actual target access requires checked NPE unless the compiler proves non-nullness. Ref and default object results promise non-null targets. Forwarded views retain an explicit, live external owner even when null. Null does not erase lifetime, same-owner or access checks; this is separate from optional owned-region carriers.

A nullable edge can close a cycle by rebinding to a ready target. A finite cycle of required refs can instead reserve both destinations in one group and pass each identity through a `not init ref` parameter during construction. Readability depends on completion of the required fields and targets. [In-place construction and failure cases](ConstructionAndAcquisition.md#in-place-construction-in-a-ref-group). The evaluation and ownership rules for pure knot-tying remain a [deferred design topic](ConstFunctionsAndTailCalls.md#knot-tying-as-a-pure-design-goal).

## Static literal owner

`in static` names the intrinsic readonly owner of program-image literals. A helper can return a readonly borrow of a string or array literal that remains live for the program image’s lifetime. A readonly owner formal may borrow it. This owner supplies no writable access, user allocation, reuser, spare operation or user cleanup.

The compiler chooses the identities of objects in `static`. It may give literal results shared or separate storage across evaluations, written sites, generic substitutions, imports and concrete types. For two separately obtained literals the language prescribes no identity outcome from those facts. A legal `is` comparison observes the implementation’s selected targets. An already held reference can be forwarded with its ordinary owner, access and lifetime. Where `==` is defined, it follows the selected equality operation and reads the values according to their types. [Reference identity](RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator)

Literal results with the same payload layout may use one readonly image payload, even for incompatible CoD types, when its alignment, extent, initialized representation and any stored references serve every typed use. For example, a `Float32` array containing 1.0 and a `UInt32` array containing its binary32 bit pattern can share storage on a host with the same array layout. Each reference retains its declared element type and index domain. Sharing supplies neither a conversion nor an equality overload. The compiler can also emit each payload separately. [Generic calibration example](CollectionsAndBuiltinContainers.md#static-array-literals)

A static borrow can outlive a lexical call. A field in a separately owned backed graph still requires a target in its own backing. For a manifest initialized from an image string, the selected [text transfer](Utf8Strings.md#storage-and-transfer-policies) can install or reuse destination-owned immutable text. A dynamic string or readonly DBMR view retains its actual owner. [Array literals](CollectionsAndBuiltinContainers.md#static-array-literals)

## Unified callable captures and region owners

[CallableViewsAndCaptures.md](CallableViewsAndCaptures.md#value-snapshots-and-invocation-local-captures) specifies aliases, inferred/explicit captures and owner associations. H-553 gives scalar and complete callable captures retained value snapshots plus independent invocation-local bindings. H-554/H-556 forbids hidden shared capture cells or implicit source-lifetime extension. A captured ref/ptr is a snapshot of target/owner/access, not of its source binding slot; later source rebinding does not retarget it, while permitted target writes remain observable. An explicit var alias retains its selected place under H-327/H-329, including through capture when its owner outlives every use; an ordinary ref/ptr copy does not alias its source binding slot. The [compiler rule](CallableViewsAndCaptures.md#compiler-rule-target-sharing-is-not-binding-slot-aliasing) separates place aliasing from shared targets, identity aliases and assignment-family slot capabilities. H-555 also admits explicit lexical-owner references when every use remains within that owner's proven lifetime; no source cell is promoted. D-10 owns explicit symbolic shared-state declarations and installation/restoration constraints. Initialization, const, nullability and unique-owner checks remain.

Owner lifetime does not promise a historical business identity for a reused library slot. [Item validity](#reuse-is-not-whole-region-release) remains a library policy. Lexical callable captures do not change perform/behave's separate dynamic binding semantics. CoD defines callable views rather than a closure abstraction. Current implementation coverage for captures, local writes and owner proofs is recorded separately in the source capability reference.

## Pointer variables and owner-generic parameters

H-271 establishes the following source model for user-program variables. `ptr` declares a reference-semantic variable; it is not a raw-address type exposed to arithmetic. A variable's initializer determines the identity of the owner of its target storage: a particular region instance or lexical-scope instance. That owner identity remains fixed for the binding's lifetime. The target may change within that owner, subject to its type and access permissions. Rebinding to a different owner is a compile error, even if both owners are alive and both targets have identical types.

H-417 requires one statically provable owner for every ref/ptr. An omitted `in O` asks the compiler to infer it from the initializer, including any established destination/field contract. Unknown or multiple possible owners reject. An explicit annotation imposes the same proof obligation; it cannot relabel a target from another owner. All reachable initializer alternatives must establish one owner after proven owner equalities and statically eliminated alternatives are considered. Merely keeping all candidate owners alive does not admit an owner union.

Uniqueness concerns owner identity, not target identity. Runtime selection among several objects within one owner is permitted. A symbolic owner parameter is sufficient when the compiler proves that all relevant references share it; its numeric address need not be a compile-time constant. Different invocations may instantiate that parameter with different owner instances. Multiple references in one callable environment may each have their own uniquely established owner; the rule does not require all captures to share one owner.

The same requirement follows a view through calls, returns, aliases and reference-valued joins. A returned view must satisfy the declared single-owner relation, and every selected callable path supplying one ref/ptr must prove the same owner for that result. Missing owner proof cannot be repaired by a runtime owner tag, lifetime extension or an implicit bits copy. Complete independent callable values and scoped symbolic bindings retain their separate contracts; they cannot erase required reference provenance.

```text
proc same_owner(a:u64 in O, b:u64 in O, first:bool)
  -> u64 in O where {owner O} {
  return if (first) { a } else { b };
}

proc example(first:bool) -> void {
  ref a:u64 = 10u64;
  ref b:u64 = 20u64;
  ref same = same_owner(a, b, first); # One owner: this call's lexical scope.
  {{
    ref c:u64 = 30u64;
    ref mixed = if (first) { a } else { c }; # Reject: two possible owners.
  }};
}
```

Acceptance distinguishes different targets under one owner, inferred/explicit owner equality, rejected different/unknown owner joins, single-owner borrowed returns, generic owner substitution and null initialization with/without an owner. It does not require runtime owner metadata or make separately pending aggregate/type-evidence mechanisms qualified.

The scope containing a pointer binding need not own its referent. A local pointer can refer into a region, or into an enclosing live lexical scope; its fixed owner is that referent's owner. This does not create a stored cross-owner graph edge. A pointer field within an object remains subject to H-203: its containing object and target must share the same owner.

Variable names in read positions always denote their dereferenced contents. For a numeric target, `p + 1` therefore computes on the number, not on the address. `p.field` accesses the target object. `=` uses the source referent's identity to rebind the destination pointer; it must not erase that identity by eagerly reducing every expression to loaded bits. `<-` transfers payload bits or admitted whole-region responsibility under its existing typed contract. No source-level address arithmetic, hidden dereference syntax or arbitrary native-address conversion follows from `ptr`.

Schematic declarations, with the established `ptr` keyword and the existing assignment distinction:

```text
# Both region shapes declare a ref entry:Node root.
ptr current = first_region.entry;
ptr next = another_node_in_first_region;
current = next;                      # Same owner: rebind, without copying Node.
current = second_region.entry;       # Different owner: compile error.
current.count <- second_region.entry.count; # Bits transfer can cross owners.
```

The two regions may both have the same root type. Type identity does not establish allocation-owner identity. Repeated calls to one allocation site likewise create distinct owner instances. A control-flow join cannot forget the initializer's fixed owner or accept a cross-owner rebind simply because both paths are individually live. New `ptr` shadowing declarations have their own initialization; rebinding an existing pointer does not redeclare it.

### Dynamic symbols have a separate owner rule

H-482 adds `ref/ptr symbol @name:T in @region_symbol`, including scalar T. Its effect installs a borrowed target with one actual owner selected from that region symbol at installation. This association survives later owner-symbol shadows and reference capture/restoration while the original owning region effect lives. Each new installation may select a different actual owner; any ordinary reference derived from an installed reference retains its selected owner rather than following future TLS rebinding. Null ptr effects retain owner context, and ref requires established non-nullness. Reads/writes retain target access and initialization obligations. Shared-owner symbol groups impose their separate equality constraint; naming one owner selector does not silently create such a group. Owner-resolution metadata and captures grant neither cleanup authority nor extra lifetime. D-10 specifies publication order, accepted consequences and rejection cases.

H-277–H-281 distinguishes ordinary initialization-fixed `ptr` owners from symbolic bindings. Independent bits payloads reside directly in TLS and require `effect @bits <- rhs`. Explicit ref/ptr symbolic bindings borrow bits or object targets. H-561 adds `ref/ptr symbol @name:T in S where {owner S}`: each installation establishes S from the RHS's one proved actual owner, including lexical and ordinary regional owners without a prior owning-region symbol. Existing region-selector/group forms keep their additional constraints. Rebinding changes the selected TLS reference, not a stored graph edge or ownership responsibility. Active, hidden saved and captured references must all remain within their actual owner lifetimes. [Symbolic storage](SymbolicDynamicScope.md#owner-parameter-reference-symbols-and-implementation-cost) owns acceptance; unproved relationships reject, and exact proof/native mechanisms remain separate.

### Default parameters target callee-local storage

H-272 confirms that a default function/procedure parameter has a target owned by the callee's lexical scope. Passing a bits argument evaluates and converts its value into independent local storage. The callee's parameter remains a pointer variable, but edits through it do not modify the caller's bits slot. Thus all variables have reference semantics without making every call borrow the caller's storage.

For `f(ptr x:i64)`, a caller supplying n does not let `x <- 9` modify n. This applies to both functions and procedures. It replaces H-201's unqualified-bits-parameter default borrowing; const is no longer required solely to isolate such an argument's bits. H-413/H-414 separately specify scalar result defaults and owner shorthand; the parameter decision does not change those result rules. Evaluation/conversion must still finish for each argument before the next argument is evaluated.

Non-bits regional objects cannot be implicitly copied into callee-local storage: regional-only allocation and no object copy/move remain constraints. Such arguments need an explicit external-owner parameter, or a separately admitted whole-region consuming signature. A local reference to a whole-region ownership carrier must not duplicate its cleanup responsibility. The carrier's storage owner and the region whose lifetime it manages are distinct facts; the exact `ptr` spelling for that resource case still needs to preserve the established consumed-state and cleanup contract.

### Confirmed owner syntax

H-273 confirms the owner-generic spelling required by H-271. H-317 gives an explicit ptr with an external owner the additional nullable-forwarding contract. An omitted mode on an ordinary owner-qualified formal selects a non-null ref. Default owner-free bits targets remain callee-local. Ref/ptr do not introduce distinct referent type identities or nullability-based overload selection. Local bindings use ref/ptr; val selects independent bits storage.

```text
# Both external targets must have the same owner instance.
function combine(dst:i64 in O, src:i64 in O)
  -> void where {owner O};

# Independent owner variables: equal or different instances are permitted.
function copy_bits(dst:i64 in D, src:const i64 in S)
  -> void where {owner D, const owner S};

# A returned view retains the external owner; the bool parameter is local.
function choose(a:Node in O, b:Node in O, second:bool)
  -> Node in O where {owner O};
```

For example, `a:Node in O` and `ref a:Node in O` are equivalent parameters. An explicit external ptr accepts absence. Likewise, `second:bool` and `ptr second:bool` both target a callee-local copy. This applies to function and procedure signatures, including signature-only declarations. These forms are confirmed source syntax. The prototype accepts both regional and lexical storage for generic owner constraints.

`in O` associates a parameter or borrowed result with an owner variable. `where {owner O}` and `where {const owner O}` introduce a fixed lexical owner binding in the callable body, alongside but distinct from type parameters. The binding is inferred per invocation and cannot be rebound. Introducing the owner binder fails if `O` already names a visible symbol identity. The fixed binding identity is distinct from the allocation-access qualifier: owner O permits allocation and const owner O forbids it under H-438. Neither extends a lifetime or grants intrinsic cleanup responsibility. H-437 shares necessary runtime owner information; no particular descriptor or ABI is mandatory. One O constrains all of its occurrences to one actual owner; distinct variables D and S do not assert inequality. A caller need not pass an owner-ID value: the compiler checks the arguments' tracked provenance. O is neither a type identity, a TLS symbol, nor a requirement for RTTI. The same source method can be specialized for different owner instances without erasing their distinction within a call.

An annotation describes the referent's owner, not where the callee happens to store its pointer metadata. This permits deep forwarding and same-owner graph operations while preserving the original lifetime. Borrowed results must name an owner that survives the call; returning a view into default callee-local bits is invalid. A separate owner parameter can also represent an external lexical scope, so the mechanism is not limited to regions. A borrowed pointer's owner annotation never grants whole-region ownership or extraction rights.

### Owner-qualified reference arguments

For an ordinary formal, `x:T in O` means `ref x:T in O`. Both spellings bind the same non-null, initialized target under the same actual owner. They have one callable signature in declarations, definitions, callable types, forwarding and overload checking. Spelling both versions cannot introduce a second method. A target-qualified `x:const T in O` requires only readonly target access. A leading `const` restricts the local binding. Explicit `ptr x:T in O` can receive a null selection under its established owner. Presence alone does not rank overloads.

```cod
proc increment(n:u64 in O) -> void where {owner O} {
    n <- n + 1u64;
    return;
}

proc maybe_increment(ptr p:u64 in O) -> void where {owner O} {
    if (p is not null) { increment(p); }
    return;
}

proc require_increment(ptr p:u64 in O) -> void
    throws NullPointerException where {owner O} {
    increment(not null p);
    return;
}
```

At a ref argument, a plain actual requires proof of presence for the selection that reaches that argument. A ref supplies it directly. A ptr may supply it through its initializer or an applicable flow fact. Rebinding a tested slot or a possible write to it invalidates the fact for a later selection. An unproved plain `increment(p)` rejects even inside a matching catch or a callable declaring NPE.

`not null` at the start of a supplied ref argument explicitly selects its operand in reference mode. Select the actual owner and locator exactly once in written argument order. On absence, raise checked `NullPointerException` at that argument. On presence, prepare the same reference with its target access. Selection adds no read of the selected payload. A field base, index or call needed to locate it still performs its own operations and checks. A dynamic ptr result such as `increment(not null choose(p))` calls `choose` once. Presence proven in advance permits eliding the check while preserving operand effects. A well-typed, owner-established ptr known to be null still throws when execution reaches the argument. For example, `ptr absent:u64 in O = null;` followed by `increment(not null absent);` takes the checked failure path. The literal itself needs its ordinary type and owner evidence.

The prefix covers the supplied reference expression up to its argument boundary, before an optional named destination as in `increment(not null p -> n)`. Calls and selectors inside that expression use their ordinary grouping. Recognize the two words here when a distinct operand follows, then check that operand for reference selection. An owner qualifier immediately attached to a null literal still belongs to that literal. `p is not null` remains a boolean identity test, `not (p is null)` remains ordinary negation, and an ordinary `not` applied to a null literal retains its grammar. This form prepares an ordinary non-null ref input. Method lookup uses ordinary signature evidence. The prefix supplies no overload tie-breaker. Only the written word pair requests this preparation. Local initialization, return expressions and general value expressions retain their existing rules.

Once prepared, the reference denotes its selected target even if a later argument rebinds the source slot. The target's actual owner must remain live and its locator resolvable through the call. A later ownership operation that invalidates that borrow rejects. Narrowing supplies only presence. Prove access, actual-owner compatibility and ordinary readable-target initialization independently. A selected reference grants neither a caller binding slot nor release responsibility. Dedicated `init`, `var`, handle and owner-free value forms retain their own contracts.

```cod
func first_value(x:const u64 in O, tag:u64) -> u64 where {const owner O} {
    return x;
}

proc observe(ptr p:u64 in O, other:u64 in O) -> u64
    throws NullPointerException where {owner O} {
    return first_value(not null p, {{ p = other; return 0u64; }});
}
```

If `p` selects a target holding 7 and `other` holds 9, `observe` returns 7. The later argument changes the slot used to select the first argument. Passing a null `p` instead throws before that rebinding or entry to `first_value`.

A failed selection skips later arguments and callee entry. Earlier effects stand and caller-side temporaries follow ordinary cleanup. An owning formal transfers at successful entry. In a prepared `defer f(not null p)`, selection happens at registration. Failure registers no action. A successful registration retains the selected reference subject to the usual lifetime proof. A nonexecuting `typeof(f(not null p))` uses the same formal and operand contract for type evidence. The query performs no selection, throw or refinement of subsequent executable code. [Call entry and cleanup](ExceptionControl.md#e4--consuming-calls-and-results)

**Compiler acceptance.** Check both spellings with writable arrays, records and readonly formals. Run a proven ptr, a known-null checked failure caught by the caller, and nullable forwarding to an explicit ptr. For a call with several arguments, observe earlier effects, the skipped later argument and cleanup on failure. On success, rebind the original slot in a later argument and observe the original target in the callee. Check an unstable presence proof, unreadied target, expired owner and readonly-to-writable attempt. Apply the same formal mode to callable matching, signature queries and direct, indirect and prepared calls wherever those paths are supported.

### Owner constness and allocation

H-438 selects allocation permission through owner qualifiers. At least one writable-target parameter in O permits `where {owner O}`; if all such parameters are readonly, only `where {const owner O}` is admissible. A callable may choose const owner O even with writable parameters. The latter retains their ordinary target writes while denying construction in O. Both owner names are fixed identity bindings; this const is not a second rule for rebinding them.

Target-leading const controls this distinction, not a leading parameter-binding const. `const ref x:T in O` still has writable target access, whereas `ref x:const T in O` does not. Nullable ptr parameters carry the same owner/access relation even when null; default by-value parameter copies and independent val expressions cannot establish an external owner. A borrow of existing val storage retains that storage’s owner; val’s owner-free payload is distinct from the storage holding it. A result-only owner name cannot invent an actual owner instance.

Calls may weaken non-const owner access to const, but cannot strengthen const-owner access by forwarding a writable reference, creating a null, renaming a binder or materializing a callable. Distinct qualified roles retain their permissions even when they share one actual-owner runtime context. A separately available non-const owner path may allocate; const owner neither freezes all aliases nor makes the backing address stable. Non-const owner access grants allocation, not stronger access to readonly parameters or a right to release/resize the owner.

[The construction contract](RegionalAndLexicalStorageRefactor.md#owner-qualified-construction) supplies examples and acceptance for direct/indirect allocation, optional restriction with writable targets, null, mixed input access and shared owner metadata. Exact native allocator transport and callable-qualifier matching/dispatch integration remain review work; the selected source rule is not a claim of current compiler support.

### Region owners with root-policy access

Owner qualifiers distinguish allocation permission; H-274/H-275 additionally distinguishes root-policy access:

| Owner declaration | Accepted owner | What the body receives |
| --- | --- | --- |
| `owner O` | Region or lexical scope, with H-438 writable-input eligibility | Fixed actual owner plus allocation access through make; no direct region-root view or root-policy methods are implied. |
| `const owner O` | Region or lexical scope, including all-readonly inputs or a deliberate weaker contract | Fixed actual owner with no allocation through this path; declared writable-target access remains independent. |
| Region-specific owner constrained by a root schema | A region whose named roots satisfy the structural field requirement | An implicit const lexical binding and a usable borrowed region reference; named policy roots supply the objects needed by authorized library methods. |

The `region r:NodeStore` binder requires an intrinsic structural region. A [nominal region](GraphGrainedMemoryManagement.md#opaque-nominal-region-types) matches its declared type exactly and provides no root evidence. The region-specific binder retains H-275's actual-owner role. Its structural requirement names roots used by the helper; an ordinary named policy object can retain an abstract nominal interface:

```cod
type PoolPolicy;
region NodeStore { ref pool:PoolPolicy }
func extend(node:Node in r) -> ref Node in r
    where {region r:NodeStore} {
    return allocate_neighbour(r, r.pool, node);
}
```

NodeStore describes the required root fields, while PoolPolicy describes the selected pool object's interface. `allocate_neighbour` is an ordinary library callable. The actual region is inferred from node's tracked owner; matching a schema does not locate a region, read an ambient effect or supply a separate user owner ID. Generic `owner O` remains unchanged and supplies no root schema by itself.

Nominal abstract constraints on a selected root retain explicit conformance and module visibility. Structural region matching retains concrete layout/owner evidence without a base-layout cast, product-to-object conversion or general RTTI. Two arguments `in r` must name the same actual region even when separate regions satisfy the same shape. A lexical-scope-owned argument cannot satisfy a region-specific declaration.

The region reference conveys borrowed access rather than cleanup responsibility. It cannot be consumed, sent away or installed as a new owning effect. The method may call permitted user allocation/reuse operations while the region remains live. Its root-policy reference does not bypass const restrictions or manufacture write permission from read-only input; the exact const/permission spelling remains part of the wider qualifier work. A function receives the reference explicitly through its signature and therefore needs no dynamic-context access. Returning `Node in r` retains the same lifetime dependency.

This connects the owner annotation to the actual-region requirement of H-206/H-208: graph-transfer methods need the source and destination regions to invoke their respective storage policies. Distinct region binders permit different policies; sharing one binder asserts identical ownership. A method with no input carrying the region cannot infer its instance merely from a desired root type; allocation-only factories still need an admitted explicit region input or fresh owning construction. No global default allocator is implied.

Acceptance for the region-specific binder must use a root-policy method that allocates or reuses storage in the correct actual region, including a result constrained to that region. It must reject a lexical owner, an unavailable root conformance, and different-region operands constrained to one binder. A second concrete root implementation should use the same abstractly constrained helper through selected methods. Existing explicit-region pool examples motivate this requirement but do not validate the inferred region binder.

### Structural roots on general owners

A structural schema in `owner O:CollectionStore` qualifies either a structural region with matching roots or a full lexical scope that directly declares matching bindings. The schema selects by name, binding mode, required access and type, including established nominal conformance. For `ref reuser:Reuse`, a constructed manager must have the same actual owner as the container. A placement view can also supply intrinsic `noreuse` directly. A concrete manager may satisfy the declared `Reuse` interface. A nominal opaque region supplies no structural evidence. The existing `where {region r:CollectionStore}` continues to admit structural regions only.

A [family head](DomainLanguageDesign.md#element-modes-and-placement-in-a-family-head) can bind the placement owner by this rule. A callable can name the same requirement in `where {owner O:CollectionStore}` for an input in `O`. A managed collection retains its selected manager in a fixed reference field. Its methods read `self.reuser`, and a free helper reads the field of the collection it operates on. A shared owner parameter still identifies the storage owner of every argument constrained to it. The ordinary owner and target access checks still apply, including allocation restrictions through a const owner.

For example, let a full scope directly declare `ref reuser:Reuse` selecting its own manager, then place a vector there. Ordinary grouping preserves that placement owner. Placing another vector in a fresh inner full scope requires that inner owner to qualify independently. Merely seeing the outer name or declaring a local ref to the outer manager supplies no such evidence. An inner caller operating on the already placed outer vector uses the manager selected for that vector at construction.

Check the owner shape at placement. A container that binds a required manager selects an initialized, accessible target when it is constructed, including when it is initially empty or placed inline. Each growth uses that instance’s manager when acquiring backing and handing off the old backing. Reading the container’s length needs no manager access. Failure while preparing a handoff preserves the old backing under the [growth contract](ReuseImplementationPlan.md).

<a id="proposed-owner-root-alias-view"></a>

### Owner root binding at placement

An **owner root requirement** declares what an owner must supply. A placed container’s **root binding** provides the evidence that its owner satisfies that requirement. It associates the statically checked root name, mode, type and access with the actual owner and the target selected at construction. The same actual owner can satisfy the same requirement several ways. The binding retains the manager’s identity, so later mutations to that manager’s state remain observable.

A structural owner view uses `actual as required` to adapt a root name. In a compatible Reuse binding, the source can also denote intrinsic `noreuse`. The cast design below includes both a named region and the current full lexical scope. `CollectionStore` is a structural schema and `WorkList` requires `owner O:CollectionStore`.

```cod
region CollectionStore { ref reuser:Reuse, }
region FulfillmentStore { ref packing:Reuse, ref proofs:Reuse, }

# r is a live FulfillmentStore.
ref orders = make WorkList() in (r:CollectionStore { packing as reuser })
ref checks = make WorkList() in (r:CollectionStore { proofs as reuser })

# In a full scope that directly declares a qualifying initialized ref packing.
ref picks = make WorkList() in (here:CollectionStore { packing as reuser })
```

In the last line, `here` selects the current full lexical owner. The root `packing` must be a direct binding of that owner, selecting a suitable manager in that same owner. An ordinary brace group keeps its full lexical owner. A fresh `{{ ... }}` has its own full owner, so seeing the outer `packing` by name is insufficient. The cast maps the name to `reuser` and grants only the access already supplied by that path.

For a packing worklist that always needs fresh backing, the caller can write `make WorkList() in (r:CollectionStore { noreuse as reuser })`. The lexical form is `make WorkList() in (here:CollectionStore { noreuse as reuser })`. The intrinsic supplies the policy even when the actual owner has no manager root or binding. The cast gives the new instance its fixed policy and leaves the actual owner, its root schema and its active allocation policy unchanged. A subsequent `make … by self.reuser` therefore reserves fresh storage in that owner. Every other required root still needs a qualifying source. [Intrinsic policy](#constructing-a-registered-reuse-manager)

Suppose `packing` selects A at construction. After a legal rebind to B, grow the existing list, construct a second list at the same site and pass each through the same helper. The first list must reuse through A and the second through B. A call that chooses either list at runtime can use the binding carried by the selected instance. Normal consumers never have to select a matching manager again.

For `WorkList` the declaration `const ref reuser:Reuse,` records the placement selection in the instance. Placement initializes this field once from the selected policy, including for an empty list. Initial backing can use the selected target during construction. Reading the field later returns that same target with the access permitted through the collection. An alias of the collection preserves the binding. A collection that uses only ordinary placement can omit a reuser field.

Consider a call to `orders.append_from(checks)` on these two lists. If `orders` needs more backing, the method obtains it by `self.reuser` and hands off the displaced backing through that same manager. A free helper can name `orders.reuser` explicitly. Both lists live in `r`. `checks.reuser` is a valid reference in `r`, but using it in `by` for the replacement of `orders` incurs collection-author undefined behavior if the two fields select different managers. Any reference that actually selects the bound manager is valid. Checking or comparing manager identity at each allocation is optional. This author obligation concerns an operation specified to use the instance’s binding. [Managed construction](ConstructionAndAcquisition.md#managed-backing-construction)

The checker rejects a missing or unready root, a wrong mode or target type, a foreign-owner target, insufficient access, and rebinding a fixed field. Allocation on a miss also requires ordinary allocation access to the actual owner. An opaque region supplies no structural names to adapt. Binding a root creates no new owner or lifetime.

The recorded association is a semantic obligation. Known selections can reuse existing evidence; a runtime-dependent selection must remain recoverable wherever the instance is admitted. The declared field supplies the root-binding evidence. Its private representation can reuse a known selection or a relocatable reference without duplicating that evidence. A persistent instance must preserve its selected target under ordinary relocation, including after reopening a DBMR where supported. Its encoding remains an implementation question. [Named structural roots](GraphGrainedMemoryManagement.md#named-root-access-and-receiving-specifications) · [Owner-relative storage](RegionalAndLexicalStorageRefactor.md#shared-owner-information-from-checked-declarations)

### Shared owner constraints across symbolic references

H-284 proposes `symbol @o1:T1 in r, @o2:T2 in r where {region r:RT};`, applying actual-region identity and root constraints to symbolic object bindings. This reuses owner relations without imposing ordinary ptr's permanently fixed target owner: a whole group may be shadowed into another suitable live region. The object references still require backing by a region symbol, and inferring r grants no ownership or new ambient region binding. [D-10](SymbolicDynamicScope.md#shared-region-symbol-declarations) records H-285's left-to-right RHS evaluation followed by joint installation, preservation of the effective same-owner relation, and H-286's rejection of incompatible partial replay. Explicit `touch @o2` includes the companion in the procedure's capture dependencies without accessing its object contents or extending its region lifetime. Existing region owner parameters and ordinary whole-region transfer rules are unchanged.

### Region as a declaration keyword throughout the language

H-275 selects this language-wide direction. An intrinsic structural region declaration identifies the storage resource and its root schema; a ptr declaration identifies an object or bits view. The actual region is distinct from each selected root: `r.name` or a receiving spec supplies the corresponding field view, while r supplies regional access to storage-policy helpers. Generic `owner O` remains a provenance constraint accepting regions and lexical scopes; it introduces no resource value by itself.

The root annotation must not be reinterpreted as allocating a RootType object in the surrounding lexical scope. The resource remains intrinsic; a borrowed region reference does not gain cleanup responsibility, and an owned region still has exactly one transferable cleanup obligation. Removing a user-facing type-constructor spelling does not erase the compiler's distinction between a whole-region reference, a region owner and an interior object view.

The declaration shape covers locals, explicit parameters, results and symbolic procedure signatures. The root annotation is optional for an untyped region resource. The compiler retains the actual root where known and rejects incompatible declared roots:

| Role | Declaration form | Meaning and remaining boundary |
| --- | --- | --- |
| Inferred owner and actual region reference | `where {region r:NodeStore}` | Confirmed by H-275; infer r from arguments marked `in r`, check its root constraint and provide borrowed access. |
| Explicit borrowed region parameter | `function edit(region r:NodeStore, node:Node in r) -> void` | The caller supplies r explicitly; the node must belong to that same instance. This also serves calls with no interior argument from which to infer a region. |
| Borrowed local region binding | `region view:Pool = existing_region;` | No ownership acquisition; retain the actual region and its lifetime dependency. |
| Owning local region binding | `own region packet:Packet <- make region(bytes -> capacity_hint) { sequence <- initial };` | The holder has the single transfer or release obligation under E4/E5. |
| Consuming region parameter | `function process(own region packet:Packet) -> void` | Preserve consumption at callee entry after arguments/conversions succeed. |
| Borrowed or owning region result | `-> region :Pool` / `-> own region :Pool` | Unnamed result declaration; avoids adding a named-result scope solely to remove the type-constructor spelling. Borrowed provenance and owning-result transfer remain distinct. |
| Typed symbolic region resource | `region symbol @state:Pool;` | Preferred symbol declaration form under H-276. It does not install a value; installation still uses `effect @state <- rhs`, and lookup cannot extract ownership. |

The prefix `region symbol` applies to the entire comma-separated declaration. Every item declares a region-reference symbol, with its own identity and root annotation; different root types are allowed. Non-region symbols use a separate declaration:

```text
region symbol @state:Pool, @scratch:Scratch;
symbol @step:u64;
```

Grouping shares only the declaration kind. It does not require the symbols to bind the same region, allocate a region or install a dynamic value. Their values still come from effect bindings with the established capture, shadow and restoration semantics. A line break is formatting; the declaration ends at its terminator.

For explicit parameters, `region` identifies a whole-region reference rather than a root-object parameter. `function edit(region r:Pool, node:Node in r)` requires both arguments to denote the same actual region; it also makes r available for root-policy operations. `region r:const Pool` restricts writes through that borrowed parameter; leading `const region r:Pool` restricts its binding and preserves independently writable target access. Bodyless signatures, callable selections and generic root aliases preserve this distinction. A plain generic value parameter cannot hide a whole-region argument. No user-data field can store a whole-region handle.

A borrowed result uses `-> region :Pool in r`; an owning result uses `-> own region :Pool`. A symbolic procedure signature uses forms such as `proc(own region :Pool) -> own region :Pool`. Locals use `region view = existing` or `own region value <- fresh`; omitting the root annotation infers it without omitting the declaration keyword. Region declarations yield void. Whole-region values cannot be held by ordinary ref/ptr/val declarations or expressed by the former angle-bracket type constructor. There is no compatibility parser path. Resource installation, captured shadows, no-extraction, single cleanup responsibility and zero-cost relocation retain their established contracts. General owner-bearing optional/results remain separate design work.

### Integration and acceptance boundaries

The compiler needs to retain a pointer's target type, target storage, fixed owner and access permission separately from a bits value loaded for computation. This is semantic information, not a requirement to allocate a pointer object or runtime owner record for every scalar. LLVM may eliminate storage when the program cannot observe its address or aliases. Same-owner proof must survive nested calls, rebindings and branch joins; inlining cannot extend a source lifetime.

The following details remain to be coordinated with the confirmed principle: general owner-bearing optional/result carrier storage; and parameter/result conversions that create new storage. An external-owner annotation cannot be treated as mere documentation while a conversion silently substitutes an unrelated local object. These are affected interfaces, not permission to silently introduce copyable regional objects or runtime owner dispatch. Symbolic effects retain their separate shadow/restore and no-extraction contracts; this pointer declaration rule does not authorize bare `@x = rhs` or `@x <- rhs`.

Acceptance should demonstrate same-owner local rebinding and rejection across owners of identical types; implicit numeric reads without address arithmetic; a default bits parameter whose mutation leaves the caller unchanged; an owner-generic parameter whose permitted payload write is visible to the caller; same-owner checks through a deep helper call; and rejection of a borrowed result from callee-local storage. Writing or omitting `ref` on an ordinary owner-qualified formal must yield identical binding, dispatch and owner checks. Explicit `ptr` retains nullable forwarding. H-270's destination-view/const-result cases remain necessary. K-429 records native checks for this bounded storage and call contract; the limits below remain explicit. Fixed-width fractions remain bits for storage/transfer purposes; this rule introduces no fraction implementation, layout or promotion policy.

### Pointer and initialization obligations

H-438 owner-qualifier checking and construction access remain to be integrated; the native evidence here does not establish that new contract. Ordinary `ptr` bindings retain target storage independently of a loaded numeric value. Local scalar/quantity/bool targets lower to LLVM storage places; default bits parameters receive independent callee-local targets. `where {owner O}` accepts a region or lexical owner, while `where {region r:Root}` accepts only a qualifying region and exposes its borrowed reference. Non-bits parameters require an explicit external owner. A parameter with target-qualified const remains read-only after rebinding within that owner. Leading parameter const instead prevents rebinding that local slot. Signature-only result-owner promises are checked against the selected method's actual returned storage.

Local construction and initialization must preserve the following storage contract. A plain alias initializer retains its source target, owner and permissions. Bits `<-` writes the target; ordinary-pointer `=` rebinds within its fixed owner. Both associate rightward; builtin `=` preserves the destination access and `<-` yields a read-only target view. A fresh ordinary const bits result is copied; an explicitly owner-qualified result remains a view. A group block's result is discarded. Initializer names resolve before the new declaration enters scope, and each runtime RHS is evaluated once.

A builtin writable ptr rebind rejects a read-only source view, even when owner and type match (H-299). A new alias may retain a read-only view, and `<-` may copy bits into independently writable storage. H-302 makes builtin `=` retain the destination's access: writable `a = b = c` aliases the same live owner/storage, while read-only destinations remain read-only. Overload selection precedes this builtin check. A `(writable lhs, const rhs)` method is permitted; its body must establish any new writable target through independently valid access. Returning a borrowed view does not expose a rebindable pointer slot.

Exact initialization facts belong to allocations, so aliases and inlined external-owner calls share them. A repeating pointer can also carry a proven-initialized target without an exact allocation identity. Such a view does not let a later write mark an unrelated tracked allocation initialized. Loop backedges must preserve the entry initialization guarantee; branches and exceptional exits keep their own facts. Reaching branches and exception handlers intersect definite facts; a possibly empty loop cannot establish initialization solely from its body. Local slots are not zeroed, and no runtime initialization flags or owner tags are emitted. An explicit borrowed argument can supply an uninitialized destination, but every read inside its callee still checks that storage. A default copied argument must already be initialized at its own evaluation point, before later arguments run.

The bounded `typeof` query reads declaration/operand types without emitting the operand's evaluation. It supports known bindings, scalar literals and operations, fields and indices, selected intrinsic forms and calls with established result contracts; implementation availability is recorded in the source reference. It can inspect an uninitialized slot's type without reading its payload. Omitted callable results may use the independent body evidence specified by [D-24](CallableResultInference.md); unresolved result obligations require an explicit contract. Querying does not execute the body or provide runtime reflection or general RTTI. Storage-exchange queries use the selected operation and declaration contracts, preserving destination shape, fixed-slot, target-access and owner requirements. They inspect the void result without reading or exchanging payloads, requiring initialized/non-null payloads or contributing initialization facts. Assignment queries inspect the destination type with the same storage, binding, access, conversion and owner constraints. Transfer results are readonly target views; reference assignment results preserve destination access and expose no binding slot. Neither query executes its operands, changes a binding or establishes initialization. Broader statement and construction queries retain their separate scope.

Current implementation availability and proof limits are maintained in the source reference (planned `e-wrks/cod-seed`). Ref/ptr/val and region declarations retain their distinct roles; bits ADT construction belongs to D-22, and general graph transfer and fraction execution retain their separate review scope.

LLVM promotion may remove unobservable local storage; source-level owner identity does not require a runtime registry.

### Fixed pointer bindings

`const ptr a = expression, b = expression, { ... };` declares a group of non-rebindable bindings. Each initializer establishes its target once; the optional final initialization block can write target contents but cannot rebind a declared name. `const ptr n = make i64; n <- 3;` is valid: allocating a target and initializing its bits are separate events.

The prefix qualifies the pointer binding, not its referent. A writable referent stays writable; a readonly source view stays readonly. `ptr alias = fixed` creates a separate, rebindable alias with the same owner and target access. Ordinary function/procedure parameters likewise have their own local binding unless the operation explicitly denotes the caller's binding. `=` and `<=>` reject a const-ptr destination, including explicit intrinsic calls and overload invocation. No method can bypass this by receiving the actual caller binding. `<-` and `<->` may edit writable target storage. The qualifier is checked at compile time and introduces no runtime wrapper or const-based overload family.

### Runtime targets and loop invariants

A pointer's target address may vary while its declared type, initializer-fixed owner and target access remain unchanged. Runtime address slots represent that variation; compiler flow information describes the valid views and definite-initialization obligations. For initialized loop-carried targets, the loop header retains those invariants without claiming a particular allocation identity. Every normally continuing backedge must preserve initializedness. Reading a newly selected uninitialized target still rejects; merely selecting it does not initialize it.

The initialized-target abstraction cannot mark a particular allocation initialized after writing through a possibly different target. Conditional joins retain both tracked obligations and initialized alternatives. This keeps allocation-specific initialization proofs separate from the changing address and avoids a general alias-history solver. Exact access/owner checks apply to every rebind, and region consumption/lifetime checks still apply to loops and exceptional exits. Constant zero/single-iteration ranges retain their simpler flow facts. Known-good A/B exchanges need neither a runtime initialization flag nor compile-time parity tracking.

### Loop initialization and optional empty-range branch

Initialization before a possibly empty loop is an accepted workaround under H-299. The loop cannot supply a definite-initialization fact on a path that never executes its body. A writable-to-read-only rebind is independently invalid, rather than a permission change to model across iterations. Same-owner A/B swaps between initialized writable targets preserve the type, owner/lifetime, access and initialization invariants. Their validity does not require proving which allocation is selected on each iteration or tracking swap parity.

H-304 confirms an optional range `for ... else` branch that executes only when the body runs zero times:

```text
ptr result = make i64;
for (i in first .. last) {
  result <- i;
} else {
  result <- fallback;
};
# Both normally completing alternatives initialize result.
```

For the existing finite range loop, this is a small bounded extension: evaluate the bounds once, branch on the initial range test, and reuse normal branch joins and lexical cleanup. The nonempty path contributes the body's initialization facts; the empty path contributes the else block's facts. A read after the loop requires initialization on every normally completing alternative. Neither bounds failure nor a body exception invokes the else block. No runtime initialization flag or iteration counter is needed. A read before the first body write still rejects.

Range `for` has a void result and an else branch without the loop index. [D-17’s loop scoping rules](ExceptionControl.md#loop-scoping-rules) govern declarations, effect resources and deferred work in both body and else. A library fold returns its seed on empty input. Break/continue and future loop forms are outside this bounded assessment. The parser, LLVM control-flow construction, initialization join and lexical dependency scan must preserve these distinct branch and lifetime responsibilities. Focused acceptance covers empty/nonempty dynamic ranges, partial initialization, exceptions and once-only bounds evaluation. This is independent of general loop-carried alias analysis.

The branch means **zero body executions only**; it is not an exhaustion callback. The construct yields void regardless of either block's final expression. Dynamic bindings installed by either block restore on that block's exit. Both source blocks are checked even when constant bounds make one unreachable; only feasible, normally completing paths contribute post-loop initialization facts.

## Bounded local lifecycle and remaining construction scope

The bounded local lifecycle constructs an initialized region, edits it through a borrow, returns or installs its ownership, and releases it exactly once. H-267 accepts this E1–E5 package; The candidate value path is C-10 → C-54/P-143 → D-14/P-155: explicit lifetime responsibility lets a business program prepare data safely for either scoped use or transport. H-267 qualifies D-17 E1–E5 for the bounded lifecycle; wider D-14 proposals retain their recorded status. H-262 confirms the named-source post-state, H-263 the local-view lifetime rule, and H-264 the initial declaration/construction spelling below. chan delivery, generic graph conversion and full fraction arithmetic are not prerequisites for this local milestone.

### Confirmed named-source post-state

Consider an existing declaration `own region packet:Packet` and the operation:

```text
effect @state <- packet;
```

H-262 makes `packet` unavailable in the compiler's control-flow state. A later `packet.sequence` or second transfer is a compile error; the runtime value does not become an implicit nullable region. The installed resource remains alive under `@state`, whose reads provide non-extractable access. This chooses a source post-state, not an allocation layout or a new runtime ownership wrapper.

A transferable named region need not occupy optional storage. Explicit optional/result types express runtime absence or a returned send-error outcome; they are not inserted to represent a consumed ordinary variable. Provenance, capture and branch checks remain necessary.

Under this contract, every path reaching a use must retain a valid owner. If one path transfers and another retains it, an unconditional later access is invalid. Explicit optional/results remain useful when the business program needs a runtime outcome, including a returned packet after local send failure. An [independent owning assignment](#reinitialization-and-direct-self-assignment) can establish a fresh live instance on every path that reaches successful delivery. H-263 keeps pre-existing views usable while the new local owner remains alive and permits their access. Ending that ownership scope invalidates those views; sending the region out revokes sender access. A returned send-error owner does not automatically settle whether old revoked views become usable again.

### Replacing an occupied region owner

An ordinary writable `own region p:Packet` can receive a newly constructed, distinct owning result with `p <- rhs`. If the RHS only borrows the old region, that region stays live throughout RHS evaluation and required cleanup. Successful delivery replaces the holder's responsibility and releases the old region exactly once. A failure before delivery leaves the old region and its borrows live. Ordinary RHS side effects still apply. If an operation in the RHS explicitly consumes p, D-17's consuming-entry rule applies at that operation. Failure after that entry cannot restore the consumed owner. A successfully delivered owning result can reinitialize the holder.

```cod
region Packet { sequence:u64 }

proc advance() -> u64 {
    own region p:Packet <- make region Packet {
        sequence <- 7u64;
    };
    ref before:u64 in p = p.sequence;
    p <- make region Packet {
        sequence <- before + 1u64;
    };
    ref after:u64 in p = p.sequence;
    return after;     # 8
    # Replacing the return above with "return before;" must reject.
}
```

The two `in p` declarations select their actual owners when the respective references are established. A use of a reference must prove that the selected instance still lives on every path reaching that use. Release invalidates all views into that instance, including views forwarded through calls, stored in admitted captures or retained for a deferred action. A fresh borrow from the current p is valid. An independent bits snapshot obtained before release remains valid. A local transfer that keeps the **same** region alive still preserves access under H-263.

If only one branch performs the replacement, an unconditional read of `before` after the join rejects. A read confined to a proven path on which the original region remains live can succeed. An earlier deferred action that uses `before` after replacement must also reject. This concerns the owner at the time of the deferred access, even when registration was valid. A loop backedge cannot equate different dynamic acquisitions merely because they execute the same `make` site. The allocator may even reuse the same address.

**Implementation cost assessment.** The checked representation (planned `e-wrks/cod-seed`) already separates owner proof identities from executable handles. The checker (planned `e-wrks/cod-seed`) carries owner facts through storage and control flow. Its current `owner_alive` predicate recognizes external owners and active lexical scopes. An independently releasable region needs an additional lifetime fact. A bounded implementation can record which region instance the holder currently owns, attach that instance to selected borrows, and end its liveness at successful replacement. At each use, check that fact on all reaching paths. No scan of outstanding pointers, runtime generation field per reference, or traversal of regional relative edges is required. D-28's [shared owner information](RegionalAndLexicalStorageRefactor.md#shared-owner-information-from-checked-declarations) still governs runtime address resolution.

Straight-line replacement adds modest proof work once ordinary owning expressions and cleanup are available. Integrating normal and exceptional completion, loop backedges, deferred accesses and call/capture evidence is the larger cost. Calls also need proof that a callee or callback cannot release a still-needed instance through another admitted access path. A sound initial checker can diagnose an unproved crossing while accepting fresh borrows and supported ordinary uses. In a loop, discard proof for a prior instance on a replacing backedge unless the proof distinguishes it from the current one. No unbounded sequence of static IDs is required. Validate the example, conditional and deferred rejection, surviving same-instance transfer, and exact resource accounting on success and failed construction. The current compiler coverage (planned `e-wrks/cod-seed`) and archived owning-region fixtures (planned `e-wrks/cod-seed`) distinguish available infrastructure from acceptance of this new operation.

### Reinitialization and direct self-assignment

An existing writable named region holder can receive a distinct fresh owner even when its previous contents were consumed on some or all incoming paths. The write needs a destination. Any RHS use of the old contents still requires them to be live on every path reaching that use.

```cod
# archive consumes its argument. make_packet returns a fresh owned region.
proc rotate(send_old:bool) -> u64 {
    own region p:Packet <- make_packet(4096u64, 1u64);
    if (send_old) { archive(p); }
    p <- make_packet(4096u64, 2u64);
    ref seq:u64 in p = p.sequence;
    p <- p;
    return seq;  # 2, through the same live region
}
```

On successful delivery, release the displaced owner exactly once on paths where the destination still holds it. Install the fresh owner on every successful path. If independent RHS preparation fails, each path keeps its previous holder state. If the RHS itself consumes the holder, ordinary consuming-entry semantics determine its state on failure. Old views retain their original owner dependency. Reusing the name never revives a released region.

Direct `p <- p` on the same writable holder requires a live RHS on every reaching path. It preserves the region instance, existing borrows and the single cleanup obligation. Placing this line directly after the conditional handoff above rejects, as does using it after unconditional consumption. The no-op follows from the identity of the holder place. Equal native addresses are insufficient. In `p <- resize(p, new_cap)` the RHS call executes with its ordinary ownership and failure effects.

### Local view validity after ownership transfer

The source name and the storage reached by an existing view have different validity rules:

```text
ref view = packet.sequence;
effect @state <- packet;
view <- 9u64; # Valid while @state's owner remains alive and accessible.
# packet.sequence is invalid: the original owning declaration was consumed.
```

H-263 selects this behavior. Transferring a whole-region handle changes cleanup responsibility, not the region instance or its internal references. The compiler must associate view validity with that actual region and the new owner's lifetime/access. It must not blindly attach every borrow to the original variable's availability. Conversely, consuming an outer owner into an inner scope can shorten the region's remaining lifetime: views may be used within the inner owning scope, but not after it ends. Dynamic shadowing alone does not end a hidden owner's lifetime; H-180's capture/shadow rule remains unchanged.

The analysis may reject uncertain paths but cannot accept use after the actual owner ends. Branches, argument evaluation and nested calls must preserve this distinction. This does not add a runtime borrow registry, reference count or per-pointer generation field, nor does it settle how revoked sender views behave if a send error later returns the same region.

### Explicit consuming resize

Ordinary allocation in a private built-in region preserves owner identity across [live growth of private regions](RegionalAndLexicalStorageRefactor.md#live-growth-of-private-regions). H-432 separately proposes resize(r, new_cap) for lossless consuming replacement. [D-28](RegionalAndLexicalStorageRefactor.md#explicit-resize-consumes-and-replaces-the-region) states the replacement boundary and proposed capacity rules, separately from H-263's same-region local transfer. The original owner binding is consumed at callee entry, and successful replacement ends the old target lifetime: direct/external references do not follow the output. Fresh views must be obtained from the returned owner; the root type's equality does not equate owner identities.

H-431 retains D-17 E4: argument evaluation/conversion precedes entry; after entry, failure releases resources still owned by the callee without restoring input ownership. An owning result is delivered only after successful completion of required cleanup. Catching a failure cannot undo the transfer. General same-region ownership transfer still preserves borrows when their actual region remains alive; grow has the stronger replacement contract. Size policy, no-op requests and backend/mapping protocols remain pending, and no current implementation support is claimed.

### Construction-to-installation walkthrough

The H-264 construction contract, expressed with the H-307 declaration surface, is `own region packet:Packet <- make region(bytes -> capacity_hint) { sequence <- initial };`: capacity may be a runtime expression, the root initializes directly inside the new region, and the result transfers ownership into the declaration. D-17 governs construction cleanup and unchecked allocation/capacity failures; current source support is limited as recorded in the source capability reference. The extended walkthrough below expresses the target qualifier/field-transfer surface; bits edits use field `<-`, and ref/ptr edge replacement uses `=`. Wider const/resource combinations remain separate from the validated make/call/result lifecycle.

```text
region Packet { sequence:u64 }
region symbol state:Packet;

function make_packet(bytes:const u64, initial:const u64)
    -> own region :Packet {
  return make region(bytes -> capacity_hint) { sequence <- initial; };
}

{
  own region packet:Packet <- make_packet(4096u64, 7u64);
  packet.sequence <- 8u64;
  effect @state <- packet;
  proc @inspect() -> const u64 { return @state.sequence; }
  {
    effect @state <- make_packet(4096u64, 20u64);
    perform @inspect(); # 8; the captured resource retains its owner.
    behave @inspect();  # 20; the current binding supplies access.
  };
  behave @inspect();    # 8; the first binding is restored.
};
```

Construction returns responsibility for one initialized region; it does not create a stack Packet and copy it. The first effect takes that responsibility from the lexical source. The second effect temporarily hides the first resource without releasing it. The inner scope releases only its own resource; the enclosing scope then releases the first. Capturing or replaying `@inspect` creates no additional release responsibility. The name `packet` is consumed. A view obtained before the transfer can still access that region while its new owning effect remains live and accessible, under H-263.

The matching ordinary-use example returns an owner from the same factory and passes borrowed access through a helper:

```text
function update(region packet:Packet, value:const u64) -> void {
  packet.sequence <- value;
  {}
}

{
  own region packet:Packet <- make_packet(4096u64, 7u64);
  update(packet, 9u64);
}; # The caller releases its region once; update never owns it.
```

D-17 E4 admits a borrowed argument without transferring responsibility. An owning parameter explicitly consumes at callee entry after argument evaluation/conversion; an owning result transfers after required finally work. H-271/H-272 requires an external-owner declaration for the borrowed path. The prototype still accepts bare region parameters as borrows while that source interface awaits migration.

### Remaining gates and implementation evidence

| Gate | Decision required | Existing implementation and acceptance boundary |
| --- | --- | --- |
| Construction | D-17 E5 governs budget failures and every-field initialization in written order. | `make region(bytes -> capacity_hint) { field <- value }` reserves root storage before evaluating fields and releases unfinished construction on exception. Named root access selects borrowed fields under the actual owner; no whole-product intrinsic is exposed. |
| Access and assignment | H-302 fixes ordinary reference-assignment qualifier selection; wider const/place propagation remains bounded. | LLVM storage places support explicit field/element edits. Fresh owning region declarations use `<-`; unqualified region parameters/results borrow. |
| Ownership flow | D-17 E4 fixes consuming entry/result boundaries; owner reassignment remains excluded. | Holder availability and region liveness are separate compiler facts. Normal/exceptional joins track consumed names and permit different fresh owning results; potentially ended borrows reject. |
| Failure and exit | D-17 fixes exact intrinsic catches, finally replacement and cleanup without graph rollback. H-269 retains explicit causes beyond catch exit; K-414 validates their fallible creation and storage. | Native checks cover failure before entry, failure inside the callee, failed root initialization and abandoned owning results. |
| Typed chan transport | Decide receiving ownership, sender-view invalidation, the exact consumption point and ownership on a qualifying systemic communication fault. | Ordinary sending remains fire-and-forget. Local retention is not reception or application-completion evidence. |

Acceptance requires exact allocation/release accounting and rejection of escaped borrows, duplicate transfers and invalid conditional transfers. No RTTI, pointer-encoding change, per-object owner, runtime borrow registry or allocator-policy intrinsic is selected.

## Exceptional construction and cleanup

H-265 requests `try`/`catch`/`finally` support and classifies ultimate out-of-memory failure as unchecked. Successful make returns its owner normally; OOM does not produce an implicit null or force every call into an optional/result type. The three intrinsic allocation/capacity failures propagate through the accepted catch/finally control; uncaught failure exits nonzero.

[Exception control](ExceptionControl.md) coordinates partial-root cleanup, effect restoration, consumed names, surviving views and handler-entry ownership facts. A failed initializer must retain cleanup responsibility until its unfinished region is released. Exception handling does not reverse already completed transfers or caller-region edits.

H-267 confirms the initial catch payload/selection and finally-failure rule, with retained explicit causes under H-269. General user exception graphs, RTTI, automatic growth/retry and transport results are not prerequisites inferred from unchecked OOM.

## Agreed behavior and undefined vocabulary

The current constraints are stronger than the source-level ownership vocabulary:

- A region is the intrinsic lifetime/ownership unit. Regional objects do not copy/move; user code may recycle typed slots or manage reusable space inside a still-owned region. Such reuse does not return part of the region to the system or acquire a separate intrinsic owner.
- A fresh owned declaration and borrowed/owning calls/results have the D-17 contract and implementation. Owner reassignment, general writable-place rules and optional owner storage remain separate.
- Installing such a region as an effect resource consumes the source’s ownership. The resource cannot subsequently be taken out of the dynamic binding.
- A procedure captures used dynamic values. Perform temporarily shadows lookup with those values; it does not consume, replace or destroy either the captured or hidden resource owner. Behave uses current values.
- WPO rejects an unavailable required binding. An explicitly absent optional value is different from an unavailable binding.

Here **ownership responsibility** means responsibility for retaining, releasing or transferring a region. H-200 supplies the owning type mode and H-262 supplies static unavailability of a named source after transfer. D-17 fixes fresh declaration initialization, call/result transfer and the bounded local-view checks. General reassignment, qualifier and transfer-expression choices retain their separate status.

## Intrinsic region ownership versus intra-region library policy

**CoD checks a reference’s lifetime only against its actual owner. A reference to an item may outlive the item’s membership in a collection.** The owner can be a region or a lexical scope.

 sets the division of responsibility. CoD must know when a whole region is created, held, transferred or released, and whether a reference still has a live region. Inside that region, user programs choose graph membership, free-list links, pool capacity classes, slot selection and reuse policy. Those choices do not become language ownership primitives merely because a library calls an operation `allocate`, `release` or `free`.

| Layer | Responsibility | What it does not imply |
| --- | --- | --- |
| CoD region resource | One lifetime/cleanup responsibility, admitted ownership sources, effect installation/shadowing, consuming call/result/send paths and invalidation of access when the region leaves the caller. | Per-object owners, destructors, reference counting, GC or an allocator policy. |
| Ordinary typed CoD operations | Regional placement, intra-region pointer edges, bounded field/array access, initialization/type validity and the function/procedure boundary. | Knowledge of a pool's live/free membership or its business object identity. |
| User library in the region | Pool/free-list topology and metadata, reuse eligibility, logical item identity and any library-specific stale-handle/double-return checks. | Authority to free or transfer the enclosing region, invent an owning handle, or bypass typed storage rules. |

Lexical scopes and regions provide default user storage. The [explicit `crt` owner](ConstructionAndAcquisition.md#manual-heap-placement-in-crt) also permits manual heap storage. Temporary local values/references can still be used while operating on regional data. The clarification concerns ownership and allocation policy; it does not require every compiler temporary or stack bits value to become a regional object.

### Reuse is not whole-region release

A minimal typed pool can allocate stable slots once, then update their fields or associated SoA arrays and maintain a free-slot list/index structure. Returning a slot changes library membership. Acquiring it again uses existing storage; native region occupation need not increase. No regional object is moved and no per-object system `free` occurs. Typed indices, borrowed element views and field and indexed writes supply these operations. The native example below validates this bounded use, including function-based allocation-policy updates.

There are two different validity questions:

- **Region validity:** after the whole region is released or successfully transferred out, its old references must not remain usable under the sender's access context. This is an intrinsic concern even when the reference was obtained from a pool.
- **Library item validity:** a pool stores 7 in a typed slot. A caller retains a reference to it. The pool can return that slot to its free list and reuse it for 13 while the owner lives. Reading the slot through the reference now yields 13. A library that promises to detect obsolete logical handles can implement that policy itself.

The typed slot in this example continues to hold the same type of object. A library that repurposes storage for another object follows the rules below.

### Fitting and reusing storage

A `reuse.cod` reuser can be constructed for a direct root of an outer full lexical scope. An inner block or synchronous `here` body with direct lexical access can use that same reuser. A region can instead supply one through a structural root such as `ref reuser:Reuse`. In either case the backing keeps its actual owner. If an inner call needs fresh backing for the outer scope, its ordinary `make` must select that outer owner with allocation access. Retaining a pointer in the reuser follows the ordinary outlives rule. [Direct lexical access](CallableViewsAndCaptures.md#here-callables-and-direct-lexical-access) · [Root-policy access](#region-owners-with-root-policy-access)

Write `envelope.cargo : raw ptr void in O` to erase the type of the selected field in its actual owner O. This postfix expression selects the place once and yields a bounded span with the same extent, nullness, access and owner. It leaves the occupant intact. For the whole object, `envelope : raw ptr void in O` covers the envelope. Reuse managers typically work with erased spans. Containers can keep concrete typed raw pointers to their arrays or elements.

On an erased operand, `extent:SheetCounts(n)` requests a bounded layout for the named array at the supplied count. The fixed-layout form uses the target type alone. Evaluate the extent and written shape inputs once in order. A fit accounts for alignment padding, header and elements with checked size arithmetic. Null input, an unrepresentable extent for the requested layout, or insufficient room yields null before any initialization. An exception evaluating an input propagates normally.

On success the result is a `raw ptr SheetCounts` to the fitted span with its captured shape. The following example uses one evaluated count on both paths. This provider promises raw element storage. A provider promising initialized counts can supply the same fill on both paths.

```cod
array SheetCounts[UInt64]:UInt64

# Inside a provider with a writable extent and allocation access to R.
val n <- requested_count()
case extent:SheetCounts(n) of {
    null -> { return make SheetCounts(n, raw) in R }
    raw ptr candi -> {
        raw ptr residue = candi.leftover
        keep_if_useful(residue)
        return init candi(n, raw)
    }
}
```

For a concrete field-boundary check, take a 48-byte envelope with a 32-byte inline cargo field at offset 8. On the workload's layout a one-element `SheetCounts` occupies 24 bytes and fits inside cargo. Three elements need 40 bytes and the fit returns null, even though the following sibling occupies another eight bytes. Check the original cargo on the miss and both siblings on either path.

The intrinsic observations describe geometry without loading an object. `.nbytes` gives the number of bytes in the selected span. `.alignment` gives usable alignment at its start under the owner's storage guarantee. On a fit, `.prefix` covers the alignment padding preceding the fitted target and `.leftover` covers the contiguous suffix immediately following it. Both are bounded `raw ptr void` in the original owner, retaining its access. Each piece can be fitted independently within its own bounds. For an unfitted erased span the whole offer is described by its extent, and its residual projections are empty. An empty piece supplies zero bytes. A successfully fitted typed raw array also exposes the captured element count through `.size` before initialization. The fit supplies this shape without reading a header from the old occupant. These observations impose no pointer ABI or manager splitting policy.

The [33-byte model](https://github.com/e-wrks/cod-mem-mgmt/blob/main/experiments/reuse/representation/README.md#external-offers-and-bounded-construction) fits a 16-aligned, 24-byte array into an 8-aligned selected field. Relative to that field, `prefix` is [0, 8), the target is [8, 32), and `leftover` is [32, 33). The suffix can supply at most one byte. A larger count misses without touching the field or its neighbors. Mere selection or subdivision neither writes payload nor grants readiness. A manager publishing a residual must withdraw the original whole offer from circulation. That earlier publication survives a later initializer failure.

A library performing an explicit fit can use ordinary `make` on a miss. That expression follows the current binding of its actual owner. The fallback within a [managed acquisition](ConstructionAndAcquisition.md#managed-backing-construction) reserves directly from the owner. On a hit the caller is responsible for [initialization in the fitted storage](ConstructionAndAcquisition.md#initialization-in-reused-storage). Recording a spare in separate metadata, or checking its fit, leaves the current object in place. Once destructive reuse begins, reading or writing the displaced object through an old typed reference is **author-responsibility undefined behavior**. If a free list overwrites the object header with its own link, that write already repurposes the storage, even if the next allocation comes later. Keeping the reference does not itself perform such an access. CoD requires no per-item owner, generation check or scan for older references.

For example, an old `SourceBytes` loan can observe a later byte write while the same array remains in place. If the library constructs a `Visits` array over that storage, it may expose the initialized `Visits` on success. Access through the displaced `SourceBytes` loan then has undefined behavior. Acceptance checks the failed fit with the old array still usable and the successful placement through the new type. Assign no expected value to a stale read. A container must also honor its public guarantees, including the detached slot returned by deque pop. [Container pointer results](CollectionsAndBuiltinContainers.md)

#### Layout queries on typed raw pointers

A reuser that knows the requested type parameter `T` and actual owner `O` can choose a size class before any storage has been offered. For a concrete fixed-layout target, bind a typed null and read its required size and alignment in bytes. Both results are independent `UInt64` values.

```cod
raw ptr request:T in O = null
val bytes <- request.layout_nbytes
val alignment <- request.layout_alignment
```

The queries use the layout of the concrete member bound to `T` in `O`. A record containing reference fields can therefore give different answers in 32-bit and 64-bit owners in the same invocation. An abstract type alone supplies insufficient evidence for the layout of a concrete implementation. The queries need neither a payload read nor an allocation.

For a whole array the caller supplies the requested element count. The same form applies to a named array such as `VectorCells[E]`.

```cod
raw ptr request:array[E, I] in O = null
val bytes <- request.layout_nbytes(n)
val alignment <- request.layout_alignment
```

Use the same checked layout calculation as array construction and fit, including the header, padding and element stride for `n` elements. Zero elements still require the empty array’s layout. The operand is a count independent of the index domain `I`. A null pointer has no established array shape. An existing raw array view obtains its `.size` from its established shape. [Raw array construction](ConstructionAndAcquisition.md#raw-places-and-explicit-readiness-assertions)

For just the inline element layout, write `raw ptr request:E in O = null`. This also works on the first allocation of an empty collection. When the actual element is needed, `raw ptr element:E in O = a[i]` selects its place in a present array, evaluating the index and checking the bounds. On successful selection both declarations give the same layout answers for the same fixed-layout `E` and `O`. The selected place retains its bounds and access for erasure or initialization. Following a stored reference requires a ready reference slot. Its encoded width and the layout of its pointee are separate quantities.

On the supply side, `raw ptr offered = manager.donor` receives the manager’s `raw ptr donor:void` field. A present erased offer exposes its available `.nbytes` and its usable starting `.alignment`. The erased type has no target layout to query. After choosing a bin, fit the actual offer with `offered:T` or `offered:VectorCellsE (planned `e-wrks/cod-seed`)` before withdrawing it. In the 33-byte example above, the fitted target’s 24-byte layout alone cannot recover the original 8-byte prefix or 1-byte suffix. [Stored offsets and bounds](RegionalAndLexicalStorageRefactor.md#backed-graph-pointer-layout)

### Reuse managers and owner roots

A concrete `Reuse` manager keeps all persistent management metadata in the same actual owner as its managed storage. This includes its control block, free-list heads, size-class indexes, bitmaps, extent descriptors, persistent counters and auxiliary records added during growth. Metadata may be stored separately from reusable payload while retaining that owner. Ordinary temporary execution values keep their existing lexical rules. User requirements

One region naturally supports several named owner roots selecting different reuse strategies. Each root supplies its actual manager instance through the existing [root-policy access](#region-owners-with-root-policy-access) mechanism. Multiple instances of one implementation can also coexist. The actual owner remains the region; selecting a root determines the manager and its strategy. An owner alone does not identify a unique manager. For example, a structural region can require:

```cod
region WorkingSet {
    ref nodes:Reuse,
    ref buffers:Reuse,
    ref other_buffers:Reuse,
}
```

If manager A supplies storage in `r`, manager B in `r` must accept an otherwise valid `spare` of that extent. The same rule applies to storage obtained directly from `r`. An allocator-origin stamp, a test for the supplying manager or membership in a private allocator pool cannot be a reason to refuse the handoff. The offer must still meet the ordinary bounds, alignment, access, availability and lifetime requirements. Only one manager may make the extent available for allocation at a time. Its choice of how to record an eligible span or use its residuals remains private. The collection author still owes the destination instance its specified manager when acquiring or handing off backing. [Collection instance policy](#owner-root-binding-at-placement)

The concrete managers can implement fixed-slot and variable-size reuse, with separate state for the two variable-size instances. Their metadata and backing follow ordinary same-owner references and access. These requirements do not prescribe fixed contiguous per-root partitions, a central manager, a manager-to-manager transfer protocol or a physical metadata encoding. A provider's managed extent set must respect the supplied storage bounds. The [field policy](#intrinsic-field-selection-for-reuse) remains independent of the selected root and storage strategy.

Acceptance interleaves reuse through two different strategies and a second instance of one strategy in a single region. Verify that each operation reaches the selected instance and that all persistent metadata, including growth and failure paths, retains the same owner. Wrong-owner pairing follows the ordinary owner rule. The [practical validation plan](ReuseImplementationPlan.md) distinguishes native experiments, representation models and the actual CoD workload. The provider protocol, metadata representation and full compiler/runtime support remain implementation or separately scoped design work.

#### Constructing a registered Reuse manager

Every user- or library-constructed `Reuse` manager must be constructed for a root of its actual owner. For a region, `buffers = make Pool { … }` in the root initializer constructs and registers that instance when initialization succeeds. A direct manager binding serving as a root of a full lexical owner can do the same. A library may define the concrete type and implement its construction. Independently constructing a manager outside root construction is **author-responsibility undefined behavior**, even if nobody uses it. Later assignment to a root cannot legitimize that earlier construction. Ordinary construction of a manager’s bookkeeping records still follows their own types.

The intrinsic `noreuse` policy requires neither a manager allocation nor root registration. Select it directly as `by noreuse` in an eligible allocation owner. An ordinary allocation can select this policy in an owner with no manager root. A managed collection with a declared placement requirement can receive the same intrinsic through its required binding, including directly through [`noreuse as reuser` in the placement cast](#owner-root-binding-at-placement). That binding supplies the collection field. Registering a constructed manager is a different operation. The policy value supplies no storage owner or allocation permission of its own. In particular, a compiler representing it in a stored manager field must preserve the enclosing graph’s same-owner and relocation rules. A shallow handoff to this policy retains no extent and allocates no retirement record. [Managed backing construction](ConstructionAndAcquisition.md#managed-backing-construction)

Registration belongs to the constructed instance. An alias, a helper parameter, a collection’s fixed `reuser` field and a `by` clause can all select an already registered manager. They need no second registration. In the mixed-root workload (planned `e-wrks/cod-seed`), the region constructs managers 13 and 29 in its roots. Rebinding `store.selected` to `store.other` leaves the first vector with 13 and gives a newly placed vector 29. Both are valid while their owner and targets are live. This rule requires no global registry, per-call root scan or mandatory runtime diagnostic for UB.

The intrinsic owner written `in handle` is read-only and has no Reuse manager. The distinct `crt` owner supplies one fixed root, `crt.reuser`, established by the runtime. This is the only valid manager for that owner. It accepts a whole outstanding CRT allocation for immediate release under the [manual heap contract](ConstructionAndAcquisition.md#manual-heap-placement-in-crt). Regional and full lexical owners retain bounded field and residual offers and can register several manager instances in the same owner.

### Intrinsic field selection for reuse

The bundled module `"cod/lang"` declares the nominal abstract type `Reuse` and the symbolic procedure family `@reuse`. Its source belongs at `cod/library/cod/lang/__modu__.cod`. Concrete managers such as `LinkedReuse` and `SizeClassReuse` live in libraries and declare ordinary nominal conformance. The caller selects the manager instance that receives offers.

The public declarations in `"cod/lang"` give the policy both borrowed arguments explicitly. A function can reach this procedure through the Reuse `spare` operation. It carries the policy’s incoming effect requirements under the [function call rules](SymbolicDynamicScope.md#reuse-operations-in-functions).

```cod
export type Reuse
symbol @reuse : proc(pool:Reuse in O, item:T in O) -> void where {T, owner O}
export proc @reuse
```

The manager and item must belong to the same actual owner. The item’s defining module specializes `T` on its nominal type. The header omits `throws`, giving it the empty [checked-exception ceiling](ExceptionControl.md#checked-exception-ceiling-of-a-method-family). A policy may call a helper that declares a checked failure if it handles that failure within the method. An overload declaring `throws` or letting a checked exception escape rejects. An unchecked failure such as `OutOfMemoryError` can escape after a child offer.

```cod
array PageBytes[UInt64]:UInt8
data Dictionary { version:UInt64, }
data Page {
    ref bytes:PageBytes,
    ref dictionary:Dictionary,
    dictionary_is_private:bool,
    checksum:UInt64,
}
reuse Page { bytes }
```

The last declaration implicitly contributes a method for `Page` to the canonical `@reuse` family. Its field list calls `pool.spare` on each selected child in written order. Here the method visits only `page.bytes`. On normal completion the common `spare` operation offers the page itself once. Its inline fields are already part of that extent. A null selected pointer has no child target.

A page implementation that sometimes owns its dictionary can use an explicit method in place of the field list. The module defining `Page` writes `import "cod/lang" proc @reuse` to extend the same family. Its method body can read the current page before choosing children.

```cod
pool.spare(page.bytes)
if (page.dictionary_is_private) {
    pool.spare(page.dictionary)
}
```

For a shared dictionary the offer order is the byte buffer, then the page. For a private dictionary it is the byte buffer, dictionary, then page. If the dictionary visit propagates an unchecked failure, the completed buffer offer stands and the page stays unavailable. If the policy handles a checked child failure and completes normally, the common operation offers the page once. Calling only `pool.spare(page.bytes)` in the explicit method gives the same order as the shorthand. Each child call on the supplied manager continues the current traversal.

Only the defining module can supply a policy for its nominal type. A type with neither form receives shallow reuse in every application. An import, rename or re-export preserves the policy. Reject a foreign module's attempt to add or replace it, including for a type that defaults to shallow reuse. The entry composes the canonical family before the first use. Each call supplies the actual manager and item under their same-owner relationship. Erased extents retain the owner and access established at selection. [Entry preparation](AheadOfTimeExecutionPreparation.md#entry-installation-and-unused-dependency-code)

Track a reached target before descending and mark it complete when its extent has been offered. A second visit in the same traversal triggers a [reuse traversal diagnostic](#reuse-traversal-diagnostics). On abrupt completion, clear the active marks as unfinished visits unwind. Previously completed children stay offered and the unfinished parent stays unavailable. [Reference identity](RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator) · [Container guarantees](CollectionsAndBuiltinContainers.md)

**Distinct extents must be disjoint.** An array and its first element are distinct targets under `is` even though their bytes overlap. If a field policy offers both extents, its execution has undefined behavior attributable solely to the type author. The same rule applies when one extent is reached through several levels of field selection. Merely storing two such references is valid. A concrete `Reuse` implementation has no duty to detect or prevent an overlapping offer. The traversal diagnoses exact repeats and cycles by target identity. Neither diagnostic requires searching for overlapping byte ranges.

Acceptance uses distinct page instances with the two concrete managers above, shared and cyclic targets, and a child failure after a previous child completed. Both providers must observe the same traversal outcome and the same completed offers under the selected diagnostic settings. Verify that a policy survives a renamed import, a type without a policy stays shallow, and a foreign declaration for either type rejects. An overlapping offer has no prescribed runtime result or required diagnostic. A provider that writes free-list metadata over the old object starts [destructive reuse](#fitting-and-reusing-storage) at that write. The public detached slot of a deque continues to obey its lifetime and shallow stability contract.

#### Reuse traversal diagnostics

Classify the repeated edge by the state of its exact target in the current traversal. Both categories raise an unchecked runtime `Error` by default. Each category has an independent compile-time opt-in to emit a runtime warning when the program reaches that edge. With warning severity, deliver the occurrence through [runtime logging](SymbolicDynamicScope.md#runtime-logging). When reporting returns normally, skip the repeated edge and continue in field order. If reporting propagates `IOException`, apply ordinary abrupt cleanup to the failing traversal call. An enclosing `@reuse` policy that invokes that checked operation must handle the exception within its method. Completed offers survive the failing visit. A parent whose policy terminates abruptly stays unavailable. The repeated edge is skipped. These settings belong to the compiled program and apply across concrete `Reuse` implementations. [Unchecked errors and catch](ExceptionControl.md#checked-exception-and-unchecked-error-roots)

| Category | Example | Default error | When the warning handler returns normally |
| --- | --- | --- | --- |
| Cycle through an active target | `A → B → A`, starting at A | Raise at the edge from B back to A. Both visits unwind with their extents still unavailable. | Warn at B's back edge, skip it and resume B. On normal completion, offer B and then A. |
| Duplicate completed target | `Page.left` and `Page.right` both select the same buffer | The first visit offers the buffer. Raise at the second edge. The buffer stays offered and the page stays unavailable. | Warn at the second edge, skip it and finish the page. The buffer is offered once. |

Verify both mixed settings. Downgrading cycles alone leaves a duplicate completed target as an error, and downgrading duplicates alone leaves a cycle as an error. Distinct targets with overlapping bytes retain the type-author UB rule in every setting. The public flag spellings and any finer `Error` subtypes remain open. The traversal implementation chooses its bookkeeping representation.

### Owner-bearing types are intrinsic

H-196 requires any type whose values contain a whole-region owner to be a CoD intrinsic type. An `own region packet:Packet` declaration has that intrinsic ownership kind; any admitted optional/result form containing ownership must also be intrinsic. An unqualified region view does not itself carry ownership. A user-defined product, sum or generic instantiation cannot acquire that capability by embedding an owner directly or through another field/alternative. This is a transitive containment restriction. Mentioning an owning type in a callable signature is distinct from storing an owner in a user-defined data object.

The compiler must check transfer, projections, arguments/results and cleanup for those intrinsic resource forms. Arbitrary library wrappers cannot convert a dynamic access reference into a transferable owner. The eventual syntax may share pattern machinery with general ADTs, but the owner-bearing type and its lifetime rules remain intrinsic. `Packet` is non-owning and can appear in permitted intra-region data structures while retaining its region provenance.

This does not admit owning handles as arbitrary fields inside another region. Such containment would need an explicit inter-region ownership contract; no per-object pool requirement implies it. Existing direct-pointer edges remain region-local. Packet transport and dynamic-resource installation remain separate uses of whole-region ownership.

## Types, expression categories and storage permissions

The following notation is for analysis, not proposed runtime wrapper types:

| Notion | Meaning |
| --- | --- |
| `T` | The full declared value type of a binding. |
| `R` | A typed whole-region resource. It is distinct from a regional object type allocated inside another region. |
| `Opt(T)` | Semantic optionality, independent of whichever CoD spelling is selected. `Maybe<T>` is an example, not the required type constructor. |
| Bits datum and bits storage | Bits can be copied without regional object copy/move. A ptr variable targets bits storage rather than being a fresh scalar datum; H-272 copies default parameter targets into the callee scope and H-413/H-414 give bare scalar results independent bits and owner-annotated results a view. H-292 supplies fresh lexical materialization; D-23 owns the receiving-operation matrix and confirmed val-initializer spelling. Pointer-sized representation alone does not classify a resource or reference as independent bits. |
| Transferable temporary | A transient expression result with one available region-lifetime responsibility that has not been installed in a dynamic binding. Precisely which results qualify remains to be chosen. |
| Writable optional place | A storage location whose contained resource may be removed and whose value can be replaced with its defined absent alternative. This is a candidate permission, not merely a pointer to mutable bytes. |
| Resource access | Permission to read or edit the region’s contents under the existing owner’s lifetime, without taking ownership. |

A resource’s type alone therefore cannot decide whether an expression may initialize an owning dynamic binding. A dynamic `@y : R` provides access but no consuming capability. A dynamic `@y : Opt(R)` likewise cannot have its optional storage emptied by extraction. Procedure access to the region’s contents can still be mutable: the optional slot and the graph it refers to have different permissions.

Aliases, casts, wrappers and functions cannot upgrade access to consuming permission. Constructing a fresh wrapper around a reference is not construction of a fresh region or a new owner. Captures retain their existing lifetime dependencies; they do not acquire an independent destruction responsibility.

## Candidate rule for effect-resource initialization

H-182’s example is:

```text
effect @x : R <- rhs
```

The annotation syntax itself is proposed; the current parser only accepts the unannotated effect form. The following is a candidate contract specifically for new resource installation. It does not redefine packet send, every ordinary assignment, or implicit perform replay.

For a bits-valued binding, evaluate the RHS as a value and bind its checked result. There is no region-ownership extraction. For a direct regional resource, H-262 admits a live named `own region :RT` source: installation consumes that source and makes subsequent use of its name a compile error. Construction and optional extraction need their own source forms:

1. A newly constructed transferable resource temporary of the required type.
2. A writable optional source place that owns a present resource of the required type and supports replacement by absence. This is an optional modeling facility, not a requirement for all named owners.

The second condition is stronger than “writable reference to an optional type.” The source must actually hold the resource, the contained reference must carry its lifetime responsibility, and the current path must establish presence or explicitly handle absence. An unknown runtime optional value does not become a direct `R` merely because the reference is writable. Requiring a present match arm is one candidate; a checked extraction with explicit failure is another. No implicit trap, default region or universal automatic unwrap is selected.

On successful installation from a present source place:

```text
before: source = Present(r); source is responsible for r
 after: source = Absent;     the new dynamic owning scope is responsible for r
```

The old binding of `@x`, if any, is only shadowed and retains its owner. Source clearing and destination acquisition form one semantic transfer with one remaining cleanup responsibility. This does not prescribe a multithreaded atomic primitive or runtime transaction structure.

| RHS situation | Candidate result for a direct `R` target |
| --- | --- |
| Verified fresh whole-region construction result | Transfer its temporary lifetime responsibility into the effect. |
| Writable optional place holding an owned `R`, with presence established | Remove the resource, leave absence and install it. |
| Writable optional place whose presence is unknown | Need an explicit present path or defined checked-failure behavior. |
| Read-only optional place | Reject as a consuming source. |
| Dynamic `@y : R` | Reject: access does not supply a transferable temporary. |
| Dynamic `@y : Opt(R)` | Reject: the symbolic slot is not writable/extractable. |
| A call, cast, projection or fresh wrapper returning a reference to an existing dynamic resource | Reject: expression shape does not create ownership. |
| A live named `own region :RT` variable | H-262: transfer responsibility into the effect; mark the source name unavailable. No implicit absent value. Borrowed `region :RT` remains non-consuming. |

An owning constructor result and a writable optional place need to be compiler-distinguishable from an ordinary value read. Whether the effect initializer recognizes the place contextually, or source syntax explicitly requests its consuming use, remains a syntax decision. A pure conversion function cannot secretly perform this extraction; CoD’s existing pure UoM conversion semantics are not a suitable implementation shortcut.

### Perform is not an ownership-source initializer

Perform already has a different contract. It uses a procedure’s saved values to shadow the corresponding identities without creating new region owners. It does not need its captured resource to satisfy the fresh/writable-optional source alternatives. Applying the public new-resource initializer rule to replay would wrongly reject capture or consume ownership. Lowering can share ordinary lookup machinery only while preserving that semantic difference.

## Optionality must be specified by meaning

Any selected optional spelling, nullable-type shorthand, sum form, presence test, pattern, unwrap and optional projection must preserve the same resource permissions. Examples such as `Maybe<R>`, `R?` or an explicit absent/present sum are possible notations to evaluate; listing them does not admit them all into CoD grammar.

The source and target optionalities also differ:

- For a direct `R` target, a source optional must provide its present resource. Absence cannot establish the required value.
- For an explicitly optional `Opt(R)` target, an explicitly constructed absent value is valid and owns no region. A present initializer must still obtain its resource from a legitimate source. H-181’s optional domain modeling must not be excluded by a literal “every non-bits type is a bare R” formulation.
- Optional bits values can be classified by the ordinary semantic bits rules; an optional resource does not become bits because its representation fits in a scalar.
- Nested optionality need not be flattened: outer absence and a present inner absence can have different business meaning. A consuming source path must identify which place and which resource it selects.
- An arbitrary resource-bearing sum is not automatically an optional owner with a uniquely defined empty value. If it has several resource-free alternatives or requires data in those alternatives, explicit case handling must determine the post-transfer value; the compiler must not guess it.

A read-only pattern or projection from `@y : Opt(R)` cannot yield a writable owning source place. It may permit access to the selected resource under the dynamic binding’s lifetime. Shadowing a present dynamic value with explicit absence preserves the hidden owner and restores that value at scope exit. These checks apply to semantic operations, not just to a type named Maybe.

## Procedure-valued effects retain their own contract

The bare rule “bits or region only” does not describe all effect bindings. H-184 explicitly permits both ordinary lexical procedure definitions and symbolic dynamic procedure definitions, and installing an already defined lexical procedure as an effect. These carry lexical meaning and captured dynamic values. They cannot be declared independent bits merely because machine code has an address, nor assumed to be freshly allocated regions.

For this draft, the fresh/optional-source rule applies to resource-valued data effects. Procedure declarations, using/import and procedure-value bindings retain their own callable rules while their representation is designed. A unified type/category account may cover them later, but this draft does not silently remove them or invent a hidden shared-cell allocation.

### Typed symbols and procedure installation

H-184 gives the symbol-declaration form `symbol a : T1, b : T2`; every symbol definition must declare its type, including procedure types. A symbol declaration introduces a compile-time identity/alias and its value type, not a runtime lexical variable or an initial value. Reads use `@a`; writes require `effect`, with `<-` for bits/ownership and `=` for object-reference rebinding. A symbol selected from another vocabulary retains that identity’s declared type.

An ordinary named procedure can supply a lexical callable value. A symbol-named method registers or extends module-world semantics; explicit effects supply a dynamic binding. Naming does not determine purity: both forms may use effects. Runtime value construction captures required values under H-180; bare symbolic registration does not capture. Reinstalling an existing callable preserves its environment and actual owners. Using/import/mixin selects or constructs semantic information under H-230/H-232 without implicitly installing a receiver TLS value. Family views retain that interpretation when installed under another compatible symbol.

A registered symbolic family can be called lexically or installed in the dynamic scope:

```cod
proc @direct(value:i64) -> i64 { return value }
effect proc @direct;
```

In a procedure context, `@direct(x)` uses the lexical family and current effects. Both `perform @direct(x)` and `behave @direct(x)` require a live installation. Replaying an activation requires the captured resource to remain live. None of these operations transfers ownership of its region. A lexical procedure returning a fresh region is checked by its owning-result contract. [Handler lifetime and installation](SymbolicDynamicScope.md#lexical-selection-installation-and-invocation)

## Whole-region construction needs a separate contract

A “newly constructed R value” must not mean an ordinary rvalue expression, a new view of existing storage, or a stack-allocated regional object. The construction must establish a region’s storage/lifetime responsibility and initialize its contents in regional storage. Returning an owning handle does not copy/move the graph.

Two notions of “fresh” need comparison:

| Interpretation | Consequence |
| --- | --- |
| Newly allocated region instance | Direct construction and a factory proven to allocate a new region can supply it. Merely forwarding an existing resource cannot. |
| Exclusively transferable temporary result | Also permits a result whose responsibility has been transferred out of a legitimate source. It needs a precise result/cleanup contract, not just proof that the syntax is a call. |

H-182 proposes the first wording; the second is an agent alternative, not a confirmed generalization. H-183 leaves the overall ownership language open. A factory or block result must not be deemed fresh merely because it has type R.

### Syntax candidates

| Form to explore | Semantic requirement | Practical trade-off |
| --- | --- | --- |
| Explicit resource expression, illustratively `make region(bytes -> capacity_hint) { ... }` | Create and initialize one whole region; yield a checked owning temporary. | Makes effectful construction visible at the use site, but requires syntax for construction inputs, internal access and root completion. |
| Procedure factory, illustratively `behave @make_R(...)` | Its checked result must satisfy the same temporary/ownership contract. | Reuses named, testable procedural construction and composition; owning return semantics must be defined first. |
| Contextual optional source, illustratively `effect @x : R <- source_place` | The initializer consumes a writable present optional place rather than reading/copying its value. | Concise and consistent with the transfer arrow, but diagnostics and source typing must expose the consumption. |
| Explicit extraction expression before effect installation | Extraction produces a valid transferable result with a specified absent-source behavior. | Makes removal visible outside the effect form, but introduces another operation and broadens the temporary-result contract. No such operation is selected without a concrete need. |

These are alternatives for discussion, not implemented grammar. A declaration of writable local optional storage is also missing: the ordinary declaration forms do not select optional-owner extraction syntax or its mutation contract. The design must settle that declaration together with references to its storage, presence tests and installation; a standalone ownership keyword would not resolve the rest.

### Required construction semantics

1. **Allocation capability:** H-197/H-198 permits construction and explicit-memory editing inside functions while excluding dynamic-variable access and procedure calls. The prototype can allocate payloads in an explicitly supplied region. Whole-region make still requires the construction and ownership type contracts below; there is no ordinary read-only snapshot baseline.
2. **Construction access:** the body needs access to the region while building it. It must not obtain that access by irreversibly installing the same owner into an ordinary user dynamic resource and later moving it back out; H-181 forbids that. The construction-local access syntax still needs design.
3. **Final regional placement:** create root and nested objects in their region, preserving sharing, cycles and self-relative references. No temporary regional object is copied from the stack into its final position.
4. **Completion:** decide what makes a construction result usable, including its typed root and required initialized fields. This draft selects neither a graph-wide validator nor an auxiliary runtime structure.
5. **Transfer and cleanup:** completion yields one responsibility. Successful effect installation takes it; abandonment or a supported construction-failure path must have a defined cleanup responsibility. How source failure/control flow is expressed remains a separate language choice.
6. **Scope order:** RHS evaluation precedes installation. A failed construction must not be treated as a successful new binding or as destruction of the previously visible resource. Owning-scope exit and removal of captured shadows remain distinct.
7. **Composition:** factories, branches and block results must preserve the source category on every reachable path. A branch returning a fresh region and another returning a dynamic reference cannot be unified into transferable ownership merely because both are spelled R.

## Practical acceptance and the next coherent slice

Three use cases keep the draft grounded:

- **Local effect resource:** construct it, install it, capture its value in a procedure, call that procedure under another resource binding, restore lookup, then release each region at its actual owning scope.
- **Resource prepared before installation:** retain one whole-region owner, edit its contents and transfer that responsibility into an effect binding. H-262 selects compiler-tracked consumption; H-263 preserves permitted views under the new local owner; H-264 supplies the first typed declaration/construction form. D-17 E1–E5 supplies the bounded failure and call/result contract; wider forms remain separate.
- **Regional packet:** create, edit, send or receive it under its own transfer protocol. This draft does not impose effect installation or its optional-source rule on that separate scenario.

D-17 E1–E5 supplies the coordinated local resource/construction/call/result/cleanup contract. Optional-source extraction remains separate and is not required for every named owner. Dynamic-source extraction and wrapper laundering reject. A factory returning an owned region is explicit in its signature; not every function result is a fresh owner.

The prototype supports typed ordinary owners through D-17 E4/E5: initialized make, root borrowing/editing, consuming function/procedure parameters/results, installation into non-extractable effects and scope cleanup. Fresh owner declarations use `own region packet:Packet <- ...`; unqualified region parameters borrow. Compiler checks distinguish consumed source names from valid views under a surviving local owner. Full const/reference-assignment, owner reassignment, optional and chan outcomes remain outside this increment.

For this effect-owned subset, liveness follows the responsible resource lifetime. An explicit full scope or loop iteration closes its local acquisitions; ordinary conditional grouping introduces no independent lifetime. Captured and hidden enclosing resources remain protected under [D-17’s loop scoping rules](ExceptionControl.md#loop-scoping-rules). Module acquisitions remain live through process exit, and captured replay changes lookup without closing a holding. Reference joins still require one region, returned views cannot outlive their owner, and unscoped conditional effect rebinding is rejected.

## Remaining syntax, semantics and idiom validation

The local construction/edit/call/transfer/cleanup lifecycle is implemented. Further work should serve concrete programs while keeping region ownership separate from allocation policy inside a region.

| Topic | Confirmed foundation | Remaining design and decisive check |
| --- | --- | --- |
| Pointer variables and parameters | H-271 fixes a ptr binding's owner at initialization; H-272 copies default bits arguments into callee-local targets. External borrowing requires owner generics. | H-273 confirms owner annotations; coordinate external const access, local temporary lifetimes and result provenance. |
| Assignment and transfer | `=` rebinds references within a fixed owner; `<-` transfers bits/ownership. Both associate rightward and expose destination views: `=` preserves proven access and `<-` is readonly; owning moves use separate steps. | H-270/H-271 fixes result views and owner identity; H-293 requires an external destination owner and preserves read-only aliases. Indexed transfer syntax and general qualifier composition remain separate. |
| Owner reassignment and optional outcomes | Fresh ordinary owners have a consumed state; local transfer preserves permitted views. | Occupied ordinary holders accept distinct owning results under the [replacement contract](#replacing-an-occupied-region-owner). An independent assignment can reinitialize a consumed holder. Intrinsic owner-bearing optional/results remain open. |
| Typed chan handoff | Fire-and-forget, except for a reported systemic communication fault likely to compromise subsequent sends; no reception guarantee or receipt. | Specify the exact consumption point, fault ownership outcome, receiving responsibility and revoked sender views. Validate a complete inter-Actor lifecycle under the selected contract. |

The library-pool example below already demonstrates allocator policy in CoD. It requires no language-level free-list, per-object owner or generation registry. New mechanisms need a reproduced limitation or a confirmed business requirement.

### Native user-library example

pool-interface.cod (planned `e-wrks/cod-seed`) defines the shared `Slot` UoM and nominal store interfaces. reusable-pool.cod (planned `e-wrks/cod-seed`) uses that identity for separate payload/link arrays and an initialized regional root containing a free-list head and references to those arrays. Functions read, initialize, acquire and release slots through borrowed Pool views; no dynamic binding is accessed inside those functions. The `create(region arena, capacity:u32)` overload allocates in a caller-supplied region and returns a borrowed Pool view. The `create(bytes:u64, capacity:u32) -> own region :Pool` overload constructs its typed root with make, allocates the two arrays, initializes the free chain and returns ownership. The root is not published before initialization succeeds; partial construction retains one cleanup responsibility. The library has no host heap, per-object owner or new compiler intrinsic.

The capacity index is the library's exhaustion sentinel; an exhausted acquire leaves storage unchanged. A slot belongs to this pool only until its next release. Returning a still-acquired slot exactly once, and discarding references to its previous logical item, are explicit caller preconditions. The example does not claim double-return or stale-logical-item detection; no membership/generation array is allocated merely to anticipate those requirements. Language bounds checks remain effective for actual array access.

The pool library example (planned `e-wrks/cod-seed`) specifies typed-root allocation, exhaustion, reuse and returned payload-cell aliasing. Source algorithms (planned `e-wrks/cod-seed`) define replace/peek/locate against interfaces; the adapter (planned `e-wrks/cod-seed`) selects concrete storage methods and explicitly re-exports the adapted helpers. Acceptance requires demanded implementation checks, exact release on partial construction failure, rejected scope escape/cross-region edges and relocation without pointer repair. Independent image relocation does not establish resumption of CoD execution against a moved region.

### Algorithms across existing regions

A cross-pool composition example places Pool and Single layouts in separate effect-owned regions, each explicitly conforming to the shared store interface through its adapter. An integration module selects both and imports one source algorithm:

```text
function copy_into(destination:SlotStore, to:Slot,
                   source:SlotStore, from:Slot) -> i64 {
  ref target = cell(destination, to);
  target <- read(source, from);
  target
}
```

The algorithm's source module knows the interface and Slot identity. Its selected read/cell implementations dispatch on the two concrete arguments; neither pool needs the other's layout. The copied item is an i64 value, so no stored reference crosses the owner boundary. Returning target preserves the destination region association. Both directions run, and subsequent writes through the returned view affect the destination while leaving the other pool's payload unchanged. Occupation of both persistent regions remains constant.

A companion helper copies the value and returns the source cell instead. A procedure using a temporary destination may return that source view, which remains usable after the destination scope ends. Returning the temporary destination's cell is rejected as an escaping regional result. The two variants distinguish the result's actual owner from the fact that both owners participated in the call.

These are ordinary explicit-memory calls using existing primitives. They do not supply the proposed reference-assignment/transfer operators, const permissions, whole-region movement, graph conversion or chan lifecycle. Slot validity retains the existing library preconditions; no pool metadata, allocator policy or runtime borrow mechanism is added. The record preserves complete generated sources and actual results without expanding the permanent fixture suite.

### Imported factories and allocation provenance

An adapted-factory acceptance case combines selected implementations with borrowed regional results: a source-private function allocates Node in a supplied region and computes its value through score; an exported procedure supplies that region and a dynamic gain. The adapter selects a more-specific score implementation. The body, Node identity and captures stay source-defined despite an unrelated receiver-local Node.

The frozen procedure produces11 under captured gain10 and21 under current gain20; the imported procedure selects score7 and produces17/27. A captured-region result remains usable after an unrelated inner resource scope ends, supports later field writes and links to another allocation in that captured region. The hidden outer caller region retains its occupied size. A current inner-region result cannot escape; a stored edge from a captured-region object to a caller-region object also rejects, with both acquisition locations reported.

The record's K-382 supplement forwards those factory values through four modules to a router with a `proc(Metric) -> Output` parameter. The router explicitly installs the supplied value in a symbolic binding and invokes perform or behave. The selected factory context and its source captures survive forwarding; the returned reference retains the region actually used by that invocation. Under inner gain 40, current source/adapted calls produce 41/47, while captured adapted calls retain 17. The captured object remains writable after the inner region ends and can link to another object in its original region. Returning a current inner-region allocation through the same router is rejected at the enclosing scope. This exercises statically known procedure values and borrowed results, without itself adding direct calls on procedure parameters or a callable-view transport.

These results distinguish implementation selection from allocation ownership. Import adaptation does not allocate a replacement region, move a captured owner or change the source representation. This is placement within existing regions and borrowing of the resulting objects; whole-region factory results and typed make have separate D-17 evidence above.

## Resource types and extended construction

H-192 asks for the language-level meaning of holding a region before selecting its post-transfer policy. The design starts with actual allocation, editing, procedure results, effect installation and chan handoff. There is no proposed user operation named `consume`; transfer is a semantic property of an operation that needs the whole region. An application that merely edits a packet should not unexpectedly acquire responsibility for destroying it.

### Type vocabulary

The type categories below distinguish borrowed whole-region access from ownership responsibility under H-200. H-271/H-272 separately governs ptr declarations and parameter owners; the type category alone does not choose a parameter's target owner:

| Source type | What the program receives | Lifetime responsibility |
| --- | --- | --- |
| `Packet` declared by `data` | A typed object in regional storage, accessible through a valid region-associated reference. | No independently releasable object, stack construction, regional copy or move. |
| `Packet` in a variable/parameter/result | Borrowed access to a Packet object in a live region; it need not be the root. | No transfer/destruction authority; retain region provenance. The implemented prototype still uses `Packet`. |
| `region packet:Packet` | Borrowed access to the whole region with its designated Packet root. | No release/transfer responsibility and no lifetime extension. |
| `own region packet:Packet` | Whole-region ownership tied to the holding declaration's scope. | One release-or-transfer responsibility; borrowing does not duplicate it. |

A `region packet:Packet` declaration denotes an intrinsic resource with the D-17 borrowed/owning call contract. It is not a library struct containing a pointer and destructor. Its region schema is a structural field requirement; names, storage kinds and full component contracts matter, and a matching layout alone proves nothing. Nominal data types used by its fields retain their own identity. The physical image need not contain a new runtime owner object merely because the source type is explicit. Region storage and regional objects remain the same intrinsic lifetime unit.

H-200 selects the short unqualified spelling for borrowed access. An owning declaration uses `own region packet:Packet`; the declaration always states region and ownership, while the root may be inferred. A single scope manages the region's lifetime at a time. If an authorized operation transfers ownership, its destination becomes responsible and the source cannot also release it. Returning ownership from a factory therefore cannot leave cleanup attached to the factory's expired scope.

In particular, `region symbol @state:Packet` can remain a direct resource type under H-181. Reading `@state` supplies access under its dynamic owner; it does not authorize removal. Named root access such as `@state.sequence` supplies the selected field view, while installation into a second owning binding or sending the resource remains invalid. This requires checking the expression's source permission as well as its declared type. A matching `region :Packet` annotation alone cannot convert a dynamic resource read into a transferable result. Making every named whole-region value have identical extraction permissions would contradict the confirmed dynamic-resource rule.

Functions operate on explicitly supplied regional data and may read or modify it without accessing dynamic context. Returned object references retain their region provenance; function return does not itself end a caller-owned region. H-197/H-198 supplies the mutable baseline, with the implementation boundary recorded below.

H-478/D-28-ADT selects one nominal ADT across lexical and regional placement, including same-owner pointer-bearing graphs. Region-only non-bits coverage remains an implementation fallback until the lexical layout/initialization contract is delivered; it is not a separate semantic type. H-383/H-384 admits recursively finite bits ADTs to lexical or regional storage and refines H-193’s broader allocation boundary; [D-22](ConstructionAndAcquisition.md#confirmed-requirements) defines the confirmed predicate and pending integration. H-209 uses `data` for concrete representations and `type` for abstractions. The prototype implements regional product data with positional `alloc` construction and borrowed views/results. It rejects representation bodies on type declarations, regional type modifiers and ordinary by-value data constructors. Composite results may use caller-provided regional storage; the layout/index example allocates one reusable result slot. Primitive bits and scalar UoMs retain scalar representations. The current implementation does not supply aggregate bits globals, captures or lexical temporaries; this limitation is not a rejection of the confirmed bits-ADT category. Typed make initializes concrete product roots. Sum construction and implicit borrowed-field notation remain separate work.

### Reference provenance and escape checking

A selected root or interior object view must retain a compile-time association with its enclosing region. In analysis notation, `Node@rho` means a reference whose access depends on region `rho`; this is not a selected source lifetime-parameter syntax or a stored region ID in every pointer.

- `packet.sequence` inherits packet's region association. Field/index traversal and returned references preserve the association; following an intra-region reference stays in that same region.
- Ordinary aliases, branch results and demanded calls must retain enough provenance to check subsequent access. A join cannot discard region information merely because both alternatives have the same element type. Uncertain joins must be represented soundly or rejected.
- A reference may return from a function while the caller still owns a sufficiently long-lived region. Ending the call does not destroy that caller-owned region. A reference cannot escape the actual enclosing region lifetime or the sender's valid access after handoff.
- Captured references/resources retain their access dependencies. Capturing a value cannot extend ownership or make an expired reference usable through perform. Existing non-consuming captured shadows preserve still-live owners.
- WPO supplies demanded call paths, not advance knowledge of every runtime branch or allocation instance. Provenance is a symbolic relationship across executions; two allocations at the same source site are not automatically one region instance.

The compiler already carries a `region_id` for the supported reference subset and rejects cross-region stored references and some escaping results. That is limited implementation evidence, not a complete proof for future branch-returned owners, sums or chan transfer. These checks remain at region granularity and do not establish a pool slot's logical-item identity after reuse.

### Make allocation expression

H-264 selects the construction and initialization contract with allocation parameters separate from in-place root initialization and H-200's explicit ownership qualifier:

```text
region Packet { sequence:u64 }
{
  own region packet:Packet <-
    make region(65536u64 -> capacity_hint) { sequence <- 7u64 };
  ref view = packet.sequence;
  view <- 8u64;
  # Ordinary scope exit releases the still-held region.
};
```

H-264 establishes the in-place root initializer. D-22 defines the optional arguments to the allocator. H-307 supplies the owning region declaration shown here. D-17 E5 governs this construction; current implementation coverage remains in the source capability reference. Typed root access must preserve the same region provenance as the existing object-access operations. The receiving type `Packet` supplies the structural root schema; the result carries whole-region ownership, while unqualified `region :Packet` supplies borrowed access. The initializer is an in-place root initializer in the newly allocated region, not evaluation of a stack Packet followed by copying it. Named root selection transfers no ownership.

A private RAM region can omit the allocator arguments. Use `capacity_hint` for an estimate, `max_backing_size` for a total byte limit and `ptr_bits` for the pointer layout. The braces initialize the root's fields. A root may have a field named `capacity` or `ptr_bits`. Its initializer belongs in the braces. Allocator arguments may be runtime expressions. For private built-in regions, `capacity_hint` guides the whole-page virtual reservation and at backing commitment where the OS supports it. The actual aligned root allocation must fit. Ordinary allocation grows the [private-region backing](RegionalAndLexicalStorageRefactor.md#live-growth-of-private-regions) as needed. An explicitly selected hard limit bounds subsequent placement.

Useful semantic boundaries for the proposed expression:

- `make` allocates and initializes a whole region. Procedures/module execution can perform such operations; H-197 permits them in functions as well. Allocation does not by itself require reading a user dynamic variable.
- Root initialization and any supported nested allocation happen in the new region. Until successful completion, no usable owning result is exposed. A supported failed construction path releases its unfinished region and leaves a preceding dynamic binding unchanged.
- Its result is the new whole-region resource. Binding that result must not make a second copy of its lifetime responsibility.
- Use `make T(args) in arena` to place an object or named array inside an existing region. The result borrows that owner. Symbolic owner access follows the ordinary callable permissions. The library owns any slot or free-list policy.
- Complex graph initialization must eventually define how initializer code addresses the new region, how root constructor procedures participate, and how errors leave it. These questions do not justify adding an artificial dynamic owner that must later be extracted. The simple field initializer does not decide a general constructor-body ABI.

H-196 requires the whole-region wrapper to remain intrinsic. The `region r:Root` declaration exposes the user-defined root identity without making the owning wrapper user-defined. A possible source alias would have to preserve the intrinsic type and permissions; it cannot be a user-defined nominal product/sum with an owner field. General type aliases and additional construction forms remain open; H-264 supplies the first typed owning declaration and make spelling.

### Actual operations and transfer boundaries

For editing, a procedure can accept an existing object reference without owning the region:

```text
proc set_sequence(packet:Packet in O, value:const u64) -> void where {owner O} {
  packet.sequence <- value;
  return;
}
```

A factory would instead return the newly made resource:

```text
proc make_packet(sequence:const u64, bytes:const u64) -> own region :Packet {
  return make region(bytes -> capacity_hint) { sequence <- sequence; };
}
```

Under the proposed result rule, returning that expression transfers the new region's lifetime responsibility to the caller. It copies no Packet and needs no `consume` primitive. A procedure intentionally accepting and forwarding an entire region must have a whole-region parameter/result contract; this is distinct from the reference-taking editing procedure above. Owning result/parameter syntax follows the current direction; E4/E5 fixes the bounded construction and source-consumption rules; broader forms remain pending.

| Real operation | Required semantic distinction |
| --- | --- |
| Obtain the root, read or edit fields | Access to contents; the existing region responsibility stays with its holder. |
| Return a newly made region | Pass that responsibility from the construction/invocation to the caller; no release of the returned region at callee exit. |
| Install `effect @state <- make Packet(...) { ... }` | Pass responsibility into the new dynamic owning scope. The previous binding remains alive but hidden. |
| Send an ordinarily held packet | Use the eventual chan ownership contract. Sending remains fire-and-forget except for a qualifying systemic communication fault; the transfer point and fault ownership outcome are still open. |
| Exit a scope still holding a region | Release the entire region once. Individual objects and returned pool slots have no intrinsic destructor. |

The chan contract reports qualifying systemic communication faults while ordinary sending remains fire-and-forget. Ownership on such a fault, including any intrinsic returned-owner carrier, still needs an explicit decision; no per-message outcome sum or exact send-consumption boundary is selected. Root access does not make a packet sendable if its owner is a non-extractable dynamic resource.

H-196 reserves owner-bearing carriers for the language. If systemic-fault recovery admits such a carrier, it must be intrinsic; a user-defined regional sum or payload field cannot contain a whole-region owner. Each selected path must preserve one release responsibility. A generic sum label does not decide the fault surface, storage or ownership transition.

### Function and procedure parameter contracts

H-194/H-197 requires argument/result semantics, readable types and escape checking to agree. Callable kind controls access to dynamic context; it does not independently decide whether passing a region borrows or transfers it. The owning/unqualified intrinsic region types below make that distinction in signatures for both functions and procedures.

An object parameter or interior reference carries the enclosing region association. Memory operations inside nested functions can change reachable contents, so there is no automatic read-only snapshot boundary. Returning a reference into a still-live caller region is valid; returning a reference into a region released at callee exit is not. A whole-region owning result would transfer cleanup responsibility rather than copy a regional object. User-defined compound values remain regional even inside function signatures; their construction must use valid regional storage.

Necessary call/escape checks are region-grained:

1. Actual argument provenance survives parameters, field traversal and returned references. Same-root-type arguments from distinct region instances are not conflated.
2. Non-owning access does not transfer the caller's cleanup responsibility. Its callee cannot turn access into an owning result solely because the root type matches.
3. A handoff changes the source's availability according to the selected owning-source contract. Returning ownership in a result supplies an explicit new source of access; the handling of earlier aliases remains part of that contract.
4. Captured resources/references retain the same lifetime obligations. A procedure value neither extends a captured region's life nor permits later access after handoff.
5. Argument evaluation must not hide a lifetime change: if a later argument hands off/releases a region used by an earlier argument, invocation still needs valid provenance and permissions. Duplicate transfers and unsupported alias correlations are rejected rather than repaired by implicit null checks.

WPO supplies demanded call paths, not complete runtime values. The implementation must infer sound relationships or reject unsupported cases. No source lifetime-parameter language, per-object owner, runtime reference counter or per-pointer generation field is required by this initial whole-region distinction.

### Function rule: no dynamic context, with explicit memory operations

H-197/H-198 establishes the function rule for implementation and validation: functions exclude dynamic effect-variable access, while explicit region construction/editing and explicit-argument chan send are permitted. This replaces the automatic read-only snapshot guarantee from H-124/H-127/H-129. H-198 establishes this as the ordinary-function baseline and removes the read-only fallback plan. A separate const-function design may be considered when a concrete business need requires read-only semantics; no such mode is implemented.

This rule uses region-grained ownership and compiler-checked lifetimes. A function can obtain regions through permitted explicit parameters, create a local region with make, edit accessible contents, and release still-owned local regions at scope exit. It must not acquire access to `@state` indirectly through a helper, captured dynamic context or an intrinsic that reads a dynamic binding. The call boundary retains function-to-function calls and procedure-to-function/procedure calls; dynamic procedure calls remain unavailable from functions. Selected memory intrinsic overloads need the same rule as their bodies, rather than a blanket assumption that store or allocation implies dynamic access.

H-198 uses Haskell ST as the model for ordinary memory operations: scoped mutable state with statically checked escape, supplied by the language rather than explicit monadic syntax. Haskell's [ST documentation](https://hackage.haskell.org/package/base/docs/Control-Monad-ST.html) describes destructive updates indexed by a state parameter; runST encapsulates that state. CoD uses its region provenance/lifetime rules for the corresponding concern. This analogy does not import a rank-2 runST API or revoke H-197's explicit-argument chan send. CoD does not promise that every function is observationally pure.

The function keyword guarantees independence from dynamic context, not mathematical referential transparency. A function that increments an input region changes what its caller observes; repeated calls need not return the same result. The conceptual state relation is `(arguments, reachable region state) -> (result, updated region state)`. The source need not expose a state tuple or runtime effect object to make that distinction clear.

| Concern | Consequence of the adopted function rule |
| --- | --- |
| Local allocation and scope exit | make-created regions are locally owned until legitimately returned/transferred. Still-owned regions release once at lexical exit; forwarded owners are excluded from that cleanup. Allocation/failure semantics still need their own explicit contract. |
| Caller-owned input region | An access parameter may allow content edits without transferring the owner's cleanup responsibility. Exiting the function must not free the caller's region. Returning an interior reference is allowed only while its caller-region provenance remains valid. |
| Local reference escape | Returning only `T` into a region destroyed at function exit is rejected. Return the intrinsic whole-region resource instead, or allocate the result inside a supplied live region. No hidden lifetime extension or nullable dangling-reference state. |
| Returned whole region | An explicit `return packet;` under an owning-result contract transfers the intrinsic region responsibility under D-17 E4/E5, without copying its contents. H-262 supplies the consumed named-source state; delivery follows successful required cleanup. An occupied holder follows the ordinary replacement contract. A fresh owning result can also reinitialize a consumed holder. chan recovery remains separate. |
| Snapshot semantics | Nested functions may now change input-reachable data, so the earlier automatic read-only snapshot guarantee no longer holds. Keeping read-only inputs would require a separately specified parameter restriction; merely calling the code a function cannot supply it. |
| Sequencing and optimization | Preserve source evaluation order around observable memory effects. Do not infer LLVM readonly/readnone, memoization, repeated-call elimination or reorderability from the function keyword. Existing inlining can expose actual loads/stores to LLVM; no new optimizer is required. |
| Errors | Lexical cleanup releases owned storage; it does not undo earlier edits to a caller region. Failed effect initialization preserves the prior binding/owner, but does not promise rollback of graph edits made while evaluating its RHS. |
| Intrinsics with external consequences | H-197 explicitly permits chan send with entirely explicit arguments in a function. It still needs the chan, packet ownership and result contracts; permission is not evidence of a native transport implementation. |

Same-region pointer rules continue to reject storing a reference to a short-lived local region inside another region's graph. Allowing edits inside a function does not grant cross-region pointer storage, user-defined owner containers, per-object destruction or implicit native heap placement. Explicit `in crt` uses the manual heap contract. Object-pool algorithms remain ordinary region-internal code.

The compiler separates function-context checks from memory operations. The language permits payload writes, field rebinding and function overloads that mutate explicit regional arguments; it preserves rejection of symbolic reads/writes, perform/behave and procedure calls. Bare region locals/parameters/results borrow an already held region. Functions can allocate data and arrays into that explicit input using `make T(args) in arena`. Returned regional views retain the same owner. Typed make and explicit owning results additionally create and transfer whole-region responsibility under D-17 E4/E5. chan transport remains unavailable. Concrete data products use the regional path, and returned views remain dependent on their existing owners. Field writes accept an explicit record reference or an already dereferenced borrowed record view; both use the same checked native address and field encoding. This does not add per-object allocation, copy/move, lifetime extension or a new pointer representation.

### Whole-region access and ownership requirements

H-271/H-272 governs the target `ptr` variable and parameter model above. The source forms in this subsection describe the implemented E4/E5 subset; their bare-parameter borrowing default does not override the new requirement for explicit external-owner parameters. Resource ownership and cleanup are preserved during that source-interface migration.

H-200 assigns unqualified region declarations to borrowed whole-region access and requires the ownership qualifier for lifetime responsibility. No separate `borrowed` keyword or `region_ref` type constructor is planned. Borrowed access may pass through many function/procedure scopes while exactly one owning scope remains responsible. Borrowing does not retain, count or extend the region's lifetime, and it does not grant exclusive access.

Raw `region r` and rooted `region r:Root` borrows carry access to the actual owner without creating cleanup responsibility. Local views, parameters, results and same-owner folds retain that provenance. Installing a borrow as an owning effect is rejected, and a local resource cannot escape by borrowed return. Ordinary scalar result and receiving-operation rules are specified in D-23; they do not change region-reference borrowing or release responsibility.

The following signatures illustrate this direction. `Packet` as the object-view spelling follows the user's proposal; the full grammar and lowering are not implemented:

```text
function create(bytes:const u64) -> own region :Packet
function edit(region packet:Packet, sequence:const u64) -> void
function entry(region packet:Packet) -> Packet
function forward(own region packet:Packet) -> own region :Packet
```

The same types carry the same storage contract in a procedure. A function excludes dynamic-context lookup, rather than imposing read-only memory. An unqualified region parameter preserves the caller's owner and may edit valid contents. It cannot be sent, installed as a new owning effect, or converted to an owning result. An owning parameter/result transfers responsibility when supplied by an authorized owning source; the declared `own region` mode makes that transfer explicit. H-262 supplies the named-source consumed state; H-263 preserves permitted views under a live accessible local owner.

An `own region` declaration may infer its root from make; a borrowed region declaration never acquires cleanup responsibility by inference. A region parameter explicitly declares whole-resource borrowing or consumption. Interior object parameters separately require external-owner annotations. An owned parameter consumes at callee entry after successful argument evaluation/conversion. UoM conversions cannot silently substitute a new storage owner.

A returned Packet or region view retains its actual storage provenance. A borrowed result from a caller-owned live region is admissible; a view into a local region freed at return is not. A borrow from an owning parameter is invalid after the callee releases that owner. Local owner forwarding and external send must be distinguished: access follows actual region lifetime/disposition, not only a variable name. Mere inlining cannot make an escaping local valid.

The declaration of a dynamic resource and reads of that resource serve different roles. `effect @state <- rhs` installs ownership in its dynamic scope under the confirmed no-extraction rule; reading `@state` only supplies access. Borrowed-by-default naming fits this boundary. Region symbols use the region-first declaration and every effect returns void; a matching type never permits extracting the owner. Captured perform shadows lookup without consuming either the captured or hidden resource.

### Object views without an explicit ref wrapper

The proposed `p:Packet` names access to an existing regional object. It does not construct a Packet on the stack, copy/move the regional object, or create an independently owned Packet. The compiler must retain the same enclosing-region association currently tracked for `Packet`. A local native address or register used to access that object is an execution artifact, not stack allocation of the object itself.

Source-level elision must not erase distinctions required by stored graphs. A stored reference still needs relocation-safe encoding; an arbitrary native pointer cannot become a payload field merely because source says Packet. Typed nullability remains a separate explicit optionality contract; the elision does not select implicit nullable Packet or a hidden NPE.

H-203 fixes the permitted stored edge independently of physical layout: a field storing a reference and its target must share one allocation owner. The lifetime carrier is a region instance or lexical-scope instance. H-310/H-311 distinguishes val/unmodified bits payload fields from ref/ptr stored edges, including edges to bits. Assignment must respect each field's declared storage role.

### Local bits storage and initialization

H-292 confirms that a fresh bits result used to initialize a ptr is materialized in the enclosing lexical scope. With no contextual owner the explicit form is `make T { expression }`. Write `make T in here { expression }` to name that owner. For an expression of type i64, the following are equivalent:

```text
ptr n = 3 + b;
ptr n = make i64 { 3 + b };
```

These are alternative declarations, not two declarations of n in one scope. The implicit form infers the computed result type; it does not force every scalar to i64 or select a new numeric conversion. The initializer is evaluated once. The enclosing full lexical scope owns the target in these examples. The initializer braces create no lifetime owner for it. No source-visible owning-bits wrapper or native heap allocation is required.

Initializing from existing storage remains borrowing:

```text
ptr alias = existing;
```

The alias retains that storage's actual owner and access permissions; it does not copy the bits simply because their type is scalar. An independent scalar function result can be materialized in the caller's scope. Returning an inner-scope reference does not materialize a copy or extend that target's lifetime. Default parameter copies retain the separately confirmed H-272 callee-local rule.

H-478 selects owner-qualified lexical construction for the same pointer-bearing ADT; the supported subset remains limited by actual aggregate/layout coverage. Local construction cannot stack-copy a regional graph or duplicate region ownership. Lexical representation does not instantiate a C++ regional type outside its region. LLVM may keep unobservable storage in registers while preserving source aliasing, evaluation and lifetime semantics.

#### Individual value initializers and declaration-group blocks

H-296 distinguishes two source positions. A block attached directly to the scalar `make T` expression supplies the initial bits value of that one allocation. A block introduced after the final comma belongs to the entire ptr declaration group; it executes after the individual declarations, and its result is ignored.

```text
# One allocation initialized from the block's bits result.
ptr n = make typeof(b) { b };

# One declaration followed by an explicit group initialization block.
ptr n = make typeof(b), { n <- b };

# A group may combine individual value initialization and explicit writes.
ptr a = make i64 { 1 },
    b = make i64,
    { b <- a + 1 };
```

The comma is semantic punctuation: it separates the group block from an individual initializer. There is no heuristic based on the last expression's type to decide which role a block plays. The individual value block supplies bits; it does not implicitly denote a method body or discard that result. The group block runs ordinary expressions over the declared variables, can initialize several targets, and does not implicitly assign its final value to one of them.

Individual declarations evaluate in source order, each RHS once; the group block follows all of them. An initializer resolves its references in the preceding lexical environment. A newly declared name is available to subsequent declarations and to the final group block. Consequently, an individual initializer in a nested shadowing declaration can read the outer name, while the final group block uses the newly declared name. The shorthand's source expression must retain that resolution when lowered; the compiler must not accidentally redirect an outer reference to the new uninitialized destination.

The allocated bits belong to the lexical scope enclosing the declaration, not to the final initialization block. Ordinary locals created inside that block retain the block's own lifetime and cannot escape through these pointers. The declarations neither change fixed-owner rebinding nor permit stored cross-owner edges. Initializer failure follows normal exception unwinding; it does not roll back unrelated earlier writes or effects.

#### Transfer shorthand and compile-time typeof

The H-294 transfer initializer uses the comma-separated group form:

```text
ptr n <- b;
# Equivalent allocation and transfer:
ptr n = make typeof(b), { n <- b };
```

This constructs independent local bits storage, then applies the ordinary transfer contract. In contrast, `ptr n = b` borrows existing storage. A bits copy from read-only access may create independent writable storage; it does not make an alias of the original target writable. Constructing an eligible non-bits object with `make` selects its actual owner under the [ordinary placement rule](ConstructionAndAcquisition.md#owner-directed-construction). Transferring an existing graph requires the appropriate explicit operation.

H-292's arithmetic shorthand keeps its individual value initializer:

```text
ptr n = 3 + b;
# For an i64 expression result:
ptr n = make i64 { 3 + b };
```

H-295 makes typeof a compile-time operation with no runtime execution. `typeof(b)` does not evaluate b, allocate its value or invoke its procedures. Runtime initialization evaluates the source once; this supplies no RTTI or general runtime reflection mechanism. A known type can be queried even when its storage has not yet been initialized: the query does not read that payload. Broader typeof applicability and type-query forms remain separate from this local-initializer contract.

#### Definite initialization may extend beyond the declaration

H-297 permits a group to finish with allocated but uninitialized slots:

```text
ptr a = make i64,
    b = make i64,
    { a <- 1 };

# Reading b here is a compile error.
b <- 2;
# Reading b now is valid.
```

Storage existence and initialized contents are separate compiler facts. The pointer can identify a valid initialization destination without authorizing a read of its old contents. There is no implicit zero initialization or runtime uninitialized-value exception. A read requires a successful prior initialization on every path reaching it. If an overload reads the destination before initializing it, that read must reject; choosing an overload does not bypass the rule.

Initialization follows actual storage identity through aliases and explicit-owner calls, not merely the spelling of a variable. Initializing through one writable alias permits subsequent reads through another alias of that storage. Scope exit, invalid owner lifetime or a read-only view retains its independent constraints. Any initializer read remains subject to definite initialization even if its eventual result is unused.

Acceptance must distinguish the two block positions, preserve source order and shadowing, permit deferred initialization and reject premature reads across branches/calls, while preserving alias identity and enclosing-scope lifetime. These are confirmed source obligations covered by the bounded implementation below; no new per-value runtime initialization flags or allocator protocol is selected.

Under H-272, default bits parameters target independent callee-local storage. H-413/H-414 make bare scalar results independent values and owner-annotated scalar results views; H-270's assignment-family results retain destination views. An explicit external-owner parameter is needed to retain a caller's slot. H-273 confirms the owner grammar above; `x:const T in O` provides readonly external bits access under the independent qualifier contract. Ownership transfer through `own region` is a separate resource case; no bits argument rule grants a copyable owner or regional object.

Bits arguments must be obtained during that argument's evaluation/conversion, before evaluating the next argument under the established sequencing rule. A later argument's mutation cannot retroactively change an earlier copied value. An explicitly borrowed external argument preserves access to its owner's slot; all supplied views still need valid storage at the call boundary. This distinguishes a callee-local bits copy from a read-only view of external storage.

The resulting obligations are:

| Case | Required semantic distinction |
| --- | --- |
| A bits parameter and another alias may reach the caller's slot | A default parameter has its own callee-local copy. An explicit external-owner parameter retains the original slot and observes permitted intervening writes. |
| A literal or `a + b` initializes a ptr with a fresh scalar | Enclosing lexical-scope bits storage, equivalent here to `make T { expression }` with the inferred bits type; no arbitrary extension of an existing borrow. |
| A function returns a scalar | Bare i64 or explicit val i64 supplies independent bits; i64 in O means ref i64 in O. Val i64 in O rejects. An explicit borrowed result cannot expose callee-local storage; a value result may copy its initialized bits. |

Independent scalar results can be lowered without preserving callee stack addresses; this does not select a permanent ABI. H-292 gives fresh scalar ptr initializers enclosing-scope storage; existing borrowed results retain their source owner and cannot escape it. An owned i64 is not required merely to return a computed scalar.

For non-bits objects, H-202 defines `const Packet` as read-only borrowed access. It does not copy/freeze the object or promise unchanged contents; a writable alias may change what later reads observe. This preserves the region lifetime dependency and narrows H-201's independent-value rule to bits. `own region :const RT` retains the existing single-owner consumption/result rules while restricting target access; no owner may be duplicated through a const view.

Semantic borrowing also does not mandate a physical pointer or stack slot for every scalar. Once source aliasing and lifetime behavior are fixed, LLVM can keep unobservable storage in registers and eliminate loads/stores as usual. This is ordinary lowering, not permission to erase observable aliases or rescue an invalid escaping reference through WPO.

Acceptance must distinguish caller-visible external borrows from default callee-local bits parameters and ordinary scalar value results, reject local-storage escapes and unsupported local aggregate construction until H-478 coverage is implemented, preserve borrowed caller-object returns, and keep compact regional bits fields/arrays relocation-safe. These are design acceptance obligations, not newly implemented or tested features. Existing K-311 native evidence covers the earlier explicit-reference mutable-function subset only.

### Const access and allocation-owner validity

| Source form | Access and lifetime |
| --- | --- |
| ptr variable initialized from existing T storage | Borrow with the initializer-fixed owner and permitted access; no lifetime extension. |
| Default bits parameter | Pointer to an independent callee-local bits copy under H-272. |
| Explicit external-owner parameter | Borrow external storage under its declared owner constraint; type-leading const restricts the target, independently of a leading binding qualifier. |
| Ordinary scalar result without an owner | Independent evaluated bits under H-413/H-414, with optional val or const; no value-owner association. H-270 separately specifies assignment destination views. |
| Ordinary scalar result T in O | Ref T in O: an existing live target with its actual owner/access; explicit ptr retains nullable forwarding. |
| const non-bits T | Read-only borrow under H-202; writable aliases may still change the target. |
| `own region :RT` | One whole-region release-or-transfer responsibility. |

A holder of const non-bits access cannot modify the target through that access; an independently writable alias may still modify it. Reading inline fields does not grant permission to overwrite those fields. H-293 requires a new alias of a read-only view to remain read-only. Passing it through another variable, a field or an assignment result cannot restore write access. An operation requiring a writable view must reject a read-only one; independent copies of bits are different storage. See the assignment discussion below. No whole-graph freezing or non-aliasing is assumed. LLVM must not infer invariant memory or eliminate a reload across a possible aliasing write solely from const. The qualifier does not itself settle concurrency or race freedom.

A field's storage and a reference's target have distinct provenance facts. For an inline field, storage belongs to its containing object. For a stored reference, the target belongs to its actual allocation owner. H-203 requires exact equality of those owners, not merely overlapping or sufficiently long lifetimes:

```text
owner(containing object) == owner(referenced target)
```

Two regions of one root type are still different owners. A region owner and a lexical owner differ; two lexical activations differ even if produced by one source block. Moving a region's ownership handle does not change that region instance or rewrite its internal edges. Same-owner checking can follow compiler provenance; it does not prescribe a new runtime owner ID in every reference.

Ordinary borrowed bindings and parameters are access paths, not newly allocated payload objects. Passing a Packet through nested calls retains its region owner; it does not create a cross-owner stored edge simply because the callee has its own scope. The existing dynamic-resource installation/capture contract is also distinct from a user object field. This distinction grants no permission to persist captured handles or native stack addresses inside a regional payload.

Stored cross-owner references are compilation errors even while both owners are live. Same-owner references still require valid access at every use: a lexical view cannot escape the end of its source scope, and sender access cannot survive a handoff merely because the receiving region remains allocated elsewhere. WPO must preserve provenance through parameters, returns, branches and stores; unprovable validity is rejected rather than converted into a hidden nullable reference. It need not accept every mathematically safe program or know every runtime branch in advance.

The rule reinforces relocation-safe regional edges and does not admit non-bits stack objects. Independent bits copied into another owner have destination-owned storage and no retained source-reference dependency.

### Reference assignment and the ownership/bits transfer operator

H-204/H-205 names `<-` the ownership/bits transfer operator. H-270 confirms that ordinary `lhs = rhs` always performs pointer/reference assignment. It never falls back to payload copying, including when the source is bits or the owners differ. Behavior depends on semantic type, not native representation size:

| Operation | Meaning | Source and destination obligations |
| --- | --- | --- |
| Rebind a ptr name with = | Make that binding refer to the RHS target; copy no object payload. | H-271 fixes the owner at initialization: only same-owner targets are permitted. Retain target type/access checks; no lifetime extension. |
| Store a reference in an object with = | Change the stored edge. | Containing object and target must have the same owner; the edge slot must be writable and have a reference representation. |
| Copy bits with <- | Evaluate typed source bits and write them into existing destination storage. | Destination must be writable. Cross-owner copies are allowed; source remains usable and later source writes do not alter the copied bits. |
| Transfer owned region with <- | Pass the region's single cleanup responsibility to an admitted owning destination. | Source loses ownership availability; no graph copy, duplicated owner or extraction from a borrowed/dynamic resource. |
| Apply <- to a pointer-bearing object | No default graph transfer; a selected user overload may reconstruct/convert its graph. | Use permitted source/destination storage interfaces and form only same-owner edges. Existing regional objects do not gain intrinsic copy/move semantics. |

Existing-destination source forms (stored reference-field rebinding remains outside the bounded ptr implementation):

```text
alias = packet;                 # Borrowed name refers to the same Packet.
packet.next = next_packet;      # Stored edge: require the same region owner.
packet.count <- local_count;    # Copy bits across storage owners.
local_count <- local_count + 1; # Read and update the local bits slot.
```

When an assignment is rejected because the reference would cross owners, the diagnostic must identify the incompatible owners and explain that `=` assigns a reference: “You may want `<-` for bits transfer.” This is guidance, not an automatic rewrite. A pointer-bearing graph still requires a suitable user-defined transfer; replacing `=` with `<-` does not make an arbitrary graph copy valid.

Assignment reads its source without modifying it under H-223/H-224. H-293 prevents an alias from obtaining write permission through a read-only source view; independently supplied writable access retains its own permission. The general overload-body protocol remains separate from ordinary ptr rebinding. Writes through an explicitly const destination are forbidden. A reference or region handle is not copyable bits because its native representation happens to be a machine word. Wrappers, scalar casts and byte-copy helpers must not bypass the semantic category or owner-bearing-container restriction.

A val/unmodified scalar field and a dense numeric array slot use <- for their directly stored bits; = cannot manufacture a pointer slot or change their layout. A ref/ptr scalar field uses <- to write its target bits and = to rebind its stored edge. The indexed payload counterpart is `([]<-)(container, value, index)` under H-307, alongside the distinct `([]=)` family. It supports logical writes with void results as well as destination views; see the logical indexed transfer contract below. Current `(=)`/`([]=)` methods can implement arbitrary memory edits and must be reviewed before reusing their evidence for the new distinction. Typed overloads remain subject to const, owner and lifetime checks; method bodies cannot opt out of intrinsic ownership rules.

Symbolic bindings are separate from ordinary pointer destinations: `effect @x <- rhs` transfers bits/ownership, while `effect @x = rhs` rebinds a regional object reference. Bits symbols reject the `=` form. Both forms restore the preceding binding on scope exit. Its bits case installs a value; its owned-region case consumes an admitted owner into the dynamic scope. A previous binding/owner remains hidden and alive, then becomes reachable on scope exit. Ordinary bits stores are not rolled back on scope exit. Captured perform is a non-consuming replay path. Bare symbolic binding assignment remains forbidden. The proposed `@object <- rhs` edits its regional referent through an overload; it provides no second way to rebind @x.

For a symbolic procedure, `effect proc @p;` installs the lexically selected family without extension. A body-bearing effect installs an anonymous family containing exactly its written methods. Activation snapshots required bindings and preserves their actual owners through the scope. Assignment installation and extracting a procedure value reject. [Handler contract](SymbolicDynamicScope.md#lexical-selection-installation-and-invocation)

Ordinary owning assignment follows these boundaries.

- An occupied ordinary holder accepts a distinct owning result under [the replacement rule](#replacing-an-occupied-region-owner). The [reuse rules](#reinitialization-and-direct-self-assignment) cover consumed destinations and direct self-assignment. Scoped effect shadowing retains its own restoration rules.
- **Expression result:** H-206 selects a const reference to the destination value, not another owner. H-207 requires explicit steps for ownership moves; the following sections specify the chain boundary. H-288 makes every scoped-effect result void; it supplies no assignment-chain view.
- **Evaluation and failure:** select/validate the destination and evaluate the source once, preserve the established argument/conversion order, and ensure failure cannot lose or duplicate responsibility. The consumption point and failure postcondition must agree with the operation. Send may return ownership only if the eventual systemic-fault contract selects that path; it cannot implicitly revive a consumed source. [Fault alternatives](GraphGrainedMemoryManagement.md#ownership-when-a-systemic-fault-is-reported) remain open.
- **Source post-state and branches:** H-262 makes a transferred ordinary source unavailable at compile time, without an implicit NPE. Optional/result storage has separately specified presence semantics. Cross-process send also revokes sender views; local forwarding can preserve views only while the actual region remains accessible under its new owner.

These are targeted language decisions, not reasons to add a second allocator, a runtime borrow registry or per-object ownership. Bits transfer, owner transfer and reference assignment need distinct checked paths even if they share parts of the native lowering.

### Reference and bits swap operators

`a <=> b` exchanges two ordinary pointer bindings' current targets. `a <-> b` exchanges the bits stored at two writable target locations. Both evaluate operands once, left-to-right, and yield void; they cannot be chained. Operand effects occur during evaluation and are not rolled back if the second operand throws. The swap itself starts only after both operands are available and checked. For reference swap, evaluating an operand selects its binding; the current two targets are obtained after operand evaluation. For bits swap, evaluating an operand selects its storage location; both stored values are read before either is written.

| Operation | Builtin requirements | What is preserved |
| --- | --- | --- |
| `<=>` | Two rebindable ordinary pointer bindings, identical types, the same fixed owner, and access valid in both directions. | Target contents, owner/lifetime and each binding's access contract. |
| `<->` | Two writable, definitely initialized storage locations of the same bits type; owners may differ. | Each binding's target and owner. |

Self-swap is valid and leaves the selected binding or bits unchanged. A non-bits graph has no builtin bits-swap implementation. Numerical widening and UoM conversion cannot manufacture a destination; builtin swaps do not insert them. Future fraction swaps must retain D-16's fixed bits and exact type requirements; fractions remain unimplemented.

Parenthesized `(<=>)` and `(<->)` are overloadable compiler operation names, with both function and procedure methods allowed. Each method has exactly two non-variadic parameters declaring explicit external owners and yields void. Both are destinations, so their const qualifiers match exactly and no automatic argument-value conversion is inserted. Reference-swap parameters denote the actual caller bindings; bits-swap parameters denote their target storage. Function overloads remain unable to access dynamic effects, and procedure overloads use current bindings. Inside their respective overloads, `default (<=>)(a, b)` and `default (<->)(a, b)` delegate to the preceding operator view. The existing assignment-result destination safeguard remains specific to assignment operations; a swap returns no destination view.

<a id="explicit-checked-builtin-invocation"></a>

### Delegating from a storage operator

Inside an overload, [`default (operator)(arguments...)`](SymbolicDynamicScope.md#delegating-to-the-preceding-operator-family) selects the applicable implementation in the preceding family view. For a reference assignment whose predecessor selects the checked builtin:

```cod
func (=)(lhs:Int64 in O, rhs:Int64 in O) -> Int64 in O where {owner O} {
    default (=)(lhs, rhs)
    lhs
}
```

The destination parameter denotes the caller’s binding. Prepare the written arguments once in order. Check types, actual owners, access, lifetime and initialization as usual. A builtin rebind preserves destination access. A builtin bits transfer yields a readonly destination view. A method adapting a readonly source to a writable destination must independently obtain a writable target before delegating. The required final destination-parameter result continues to apply to assignment methods.

The same selection rule applies to bits transfer `(<-)`, both swaps and indexed transfer `([]<-)`. Upstream user implementations remain eligible. At the builtin layer there is no graph-transfer `(<-)` or indexed rebind `([]=)` implementation to select. Arithmetic retains its numerical widening and UoM identity rules. The existing fraction scope and function/procedure effect boundary continue.

### Const-qualified reference-assignment methods

Parameter `const` is part of a method signature under H-302, while the underlying data/type identity is unchanged. Matching retains the actual owner and concrete data type. Qualifier information is compile-time metadata, not RTTI or a runtime wrapper. Return qualifiers describe the selected method's result and do not choose an overload.

For ordinary reference rebinding of compatible types within one owner:

| Destination access | Source access | Builtin behavior | Result access |
| --- | --- | --- | --- |
| Writable | Writable | Rebind | Writable |
| Writable | Read-only | Reject | — |
| Read-only | Writable | Rebind with restricted access | Read-only |
| Read-only | Read-only | Rebind | Read-only |

An applicable user method is selected before the builtin path. A `(writable lhs, const rhs)` method may read its source, obtain a target through another valid writable reference, and rebind the destination to that target. The qualifier pair does not cause rejection before method lookup. Its body cannot turn the readonly source itself into writable access, change the destination owner, or escape the target lifetime. A failing selected body produces a compile error; the compiler does not retry a different method or the builtin operation.

Exact type/qualifier matches take precedence when they uniquely dominate. Otherwise a writable input may be viewed as read-only without copying storage; readonly-to-writable borrowed adaptation is forbidden. The destination qualifier must match exactly and is never weakened to find a method. `=` does not insert numerical widening or UoM conversion: those produce values rather than aliases of the original object. Abstract-interface admission can preserve the concrete target. Default bits parameters keep their separately defined callee-local copy semantics; a private writable copy of readonly input is not writable borrowing of that input.

Specificity compares applicable type, owner and qualifier constraints together. A candidate must be no worse on every relevant dimension and better on at least one to dominate another. A concrete readonly method and a broader writable method can therefore remain ambiguous for a writable concrete argument. Declaration order and return types do not break ties. Missing applicable user methods leave the checked builtin operation available; its owner/access/type rules still apply.

`a = b = c` associates as `a = (b = c)`. A writable builtin inner result can feed the outer writable assignment. An overload may explicitly return a const destination view; that result remains readonly when used by an outer expression. Transfer `<-` retains its const destination result, and ownership moves still require separate steps. The result always denotes the destination's resulting referent, never an owning handle or a public binding-cell pointer.

The assignment method's destination parameter denotes the caller's pointer binding; ordinary parameters retain their usual local bindings. H-303 requires the method body to finish with that destination parameter as a semantic safeguard. Returning another parameter or alias rejects even if it denotes the same storage; a copied value or temporary also rejects. A body may perform branches and updates, then return its destination parameter. The parameter need not be spelled `lhs`: its declared role and binding identity determine the check. This keeps the result explicitly tied to the destination selected for the operation and is not a missing alias-equivalence optimization. Recursive overload calls retain the prototype's existing recursion rejection. A delegating overload can use `default (=)(lhs, target)` and finish with the required destination parameter.

H-293 requires the assignment-overload destination to declare an external owner. An unannotated lhs is not silently upgraded from the default callee-local target into caller storage. Reject that declaration/use and explain the missing owner annotation. For example, a same-type reference-assignment contract can use:

```text
function (=)(lhs:T in O, rhs:const T in O)
  -> const T in O where {T, owner O};
```

A procedure overload has the same owner obligation. A root-constrained regional destination may use the existing region binder instead. The declared owner must resolve to the actual caller-selected destination and survive the call; a formal owner name alone is not proof. For reference assignment, source and destination must satisfy the fixed-owner rule. Copying an argument into callee-local storage cannot satisfy an external-owner destination contract.

The destination of reference assignment is the selected binding/reference field being rebound. It is not permission to overwrite the object formerly reached through that binding. Owner/provenance and destination access are compiler facts; this requirement introduces no public pointer-to-pointer wrapper, runtime owner argument or binding-cell API. Its acceptance must demonstrate a caller-visible rebind and diagnose a missing external owner with a suggested `in O` / `where {owner O}` declaration.

The following are semantic probes for the target design, not runnable prototype source. They assume the relevant storage remains live and any subsequent write has independently valid permission.

| Probe | Required distinction |
| --- | --- |
| Rebind a to b, then update b's bits payload through an existing writable access. | If a now aliases b's storage, reading a observes that update. Passing only an independent copy of b's bits cannot establish this storage identity. |
| Retain the result view of a <- b, then update a through another permitted alias. | H-206's destination view observes a's updated contents; it is not a frozen copy of the earlier value. |
| Pass that view to an ordinary x:const i64 parameter, then mutate a while the call remains active. | H-272's default parameter observes its evaluated bits value, although the separate view still denotes mutable storage. |
| Chain destination conversion across different value types. | The outer overload receives the inner destination's type/result, not the unconverted original source or a new owning handle. |

H-272 makes default bits parameters independent callee-local values; explicit-owner parameters borrow external storage with their declared target access. H-413/H-414 make ordinary scalar results without an owner independent values; H-202 makes const non-bits access read-only borrowing. H-206 separately requires a destination-reference result for transfer, and H-224 supplies the const destination-typed assignment overload shape. The implementation must distinguish the assignment expression's retained storage target from a normal const bits function result. Reading a const source does not discard the need to track where a borrowed result points, nor allow a reference to a callee-local bits copy to escape.

**Confirmed RO-Q1 — assignment-method result category.** H-270 requires destination-view results rather than ordinary copied const bits. H-302 refines `=` access: builtin reference assignment preserves the destination permission, and an overload's declared result may retain or restrict proven access. A writable borrowed result cannot return a readonly view. Transfer `<-` keeps its readonly destination result. A normal `-> i64`, `-> val i64` or `-> const i64` result copies bits; assignment-family results retain destination storage and lifetime.

Infix `a = b`, explicit `(=)(a, b)` and callable aliases of selected assignment methods enforce the same owner/access/result rules. Assignment methods require an explicit external destination owner. The caller's pointer binding changes through the lhs parameter, while independently declared pointer aliases retain their own bindings. A result is not a pointer-slot capability and cannot rebind that caller name. Existing indexed-operation fixtures remain bounded compatibility evidence; this increment does not redefine general indexed destinations or graph-transfer algorithms.

**Assignment results expose targets, not binding slots.** confirms that builtin `=` returns the destination target view only. `p = q = r` remains valid: the inner result supplies the selected target to the outer assignment. `(p = q) <- value` writes that target when its access permits. `(p = q) = r`, a reference swap using the result as a binding, and a slot alias of the result reject. Select p explicitly when its binding slot is needed. Grouping, conditionals, cleanup and deferred preparation cannot restore a slot capability to that result.

The target view retains its exact type, fixed owner, lifetime and destination access; it does not create a copy or a new owner. Transfer `<-` retains its readonly destination result. Ordinary borrowed method returns likewise expose targets, not callee-local slots. Type inspection preserves these categories without performing the assignment, reading its payload or producing initialization facts. This confirmation resolves only the result-capability boundary; wider assignment-method and representation integration retain their separate status.

Lean acceptance distinguishes writable chaining, readonly transfer results, exact and weakened input matches, actual caller rebinding, readonly access preservation, cross-owner rejection, ambiguous type/qualifier tradeoffs, invalid selected bodies and invalid destination results. No overload can obtain missing access from its declared return type.

**Confirmed RO-Q2 — local pointer owner is fixed.** H-271 rejects `a = b` after `ptr a = regionA.entry; ptr b = regionB.entry;` when A and B are distinct owners, even if both remain live and have the same type. Rebinding within the initializer's owner remains permitted. H-270's owner-mismatch diagnostic applies. The pointer's own local declaration does not allow it to switch target owners; H-203 separately constrains stored graph edges. RO-Q1's destination identity/lifetime rule remains; H-302 defines reference-result access.

H-293 forbids a newly established alias from regaining write permission through a read-only source. In a chain, the inner assignment's read-only destination result remains read-only when borrowed by the outer assignment. Independently held writable aliases can still modify the target; the RHS is never required to be writable merely to read it. The existing ([]=) hook and scalar-by-value prototype do not prove the proposed general reference-assignment, qualifier or storage-result contract.

### Transfer results and chaining

Builtin bits transfer returns a const reference to the destination value. A user `(<-)` overload declares either void or a const destination view (H-307). The view form follows H-206/H-270: It observes the destination's type and stored result, including any selected conversion, and remains dependent on that destination's lifetime. The operation does not return the original source, a new region owner or a frozen snapshot. A later permitted write through another alias may change what a retained result view observes.

For bits transfer, right-nested chaining is useful:

```text
a <- (b <- c);
```

H-209 makes the unparenthesized `a <- b <- c` parse as `a <- (b <- c)`. The inner operation finishes writing/converting b; the outer one reads the resulting const view of b. The outer dispatch therefore uses b's value type and owner, not c's. A default bits parameter of a subsequently called function obtains an independent bits value when evaluated; the transfer expression's const reference is itself a view. The compiler must distinguish reference-result expression category from ordinary const bits call results. This distinction does not yet select an extra public ref wrapper or overload-result syntax.

H-207 requires ownership moves to use explicit steps:

```text
b <- c;
a <- b;
```

After the first move b is the owner; after the second a is the owner. `a <- (b <- c)` cannot move ownership through the const result of the inner operation. A const reference to an owning destination provides non-consuming access, not a second independently transferable owner. Left-nested `(a <- b) <- c` also cannot write through the read-only result. Right association is fixed by H-209; ownership chains fail because the intermediate result is const, without a separate chain-specific ban.

Association fixes grouping, not a new evaluation order. H-148's left-to-right operand/argument evaluation and per-argument conversion rule still applies: evaluate each destination access once, perform the inner transfer before the outer store, and retain/check the outer destination's validity across inner effects. Indexed accesses must not be reevaluated merely because the operator chains. Exact precedence against other new assignment forms remains part of the grammar review.

A nonvoid ordinary `(<-)` method must return the original evaluated destination as a const view; the compiler checks its owner and identity. A void method returns no view and cannot supply a value to a surrounding transfer. Explicit calls and renamed selections obey the same rules. Return type does not participate in overload selection: otherwise identical void and view methods are ambiguous. No invalid result is replaced by a manufactured destination view.

The expected everyday use of `a <- b <- c` is bits transfer. Under H-308, a third-party library intending or recommending such chains should keep their meaning aligned with bits transfer. A library that does not promise or recommend chaining has no additional copy-like semantic obligation. Its normal type, access, lifetime, effects and declared-result contracts still apply. Whole-region moves use explicit steps; user-defined object writes need not promise a chain.

### Logical indexed transfer

For multiple axes, `container[row, col] <- source` selects `([]<-)(container, source, row, col)`. Each selector retains its source type, including units and explicit or omitted range bounds. The matching reference-binding family is `([]=)`. [Typed subscript overloads](CollectionsAndBuiltinContainers.md#multidimensional-subscript-overloads)

`container[index] <- source` selects `([]<-)(container, source, index)` before assuming any addressable element. The container and index retain their types for dispatch. A packed representation can implement the write and return void without exposing an element reference or indexed read method. The native array fallback writes the actual element and returns its readonly view; in an overload, `default ([]<-)(container, source, index)` reaches this fallback when the preceding family selects it.

Builtin indexed reads, writes and view selection follow [D-17-BOUNDS](ExceptionControl.md#unchecked-bounds-exceptions-and-optional-checks): runtime bounds checks are enabled by default and failure raises unchecked IndexOutOfBoundsError. An explicit compiler option may disable those checks at the programmer's risk; it does not disable owner/access/initialization checks or grant writable storage. User-defined indexing keeps its selected method contract, including any builtin operations it invokes. Operand preparation and conversion order remain unchanged.

A nonvoid indexed method declares a const view in the destination container's owner. The method supplies the logical destination view; the compiler checks its lifetime, owner and access without inventing a physical element for an arbitrary container. The ordinary `(<-)` safeguard continues to require its original destination. Function and procedure methods use the existing pure/current-dynamic-context rules. Operands are evaluated once, left-to-right, and selected input conversions finish before the next operand. Destination conversions cannot replace writable storage with a numeric temporary. A void write used as a chain's intermediate value fails ordinary type checking.

indexed-transfer.cod (planned `e-wrks/cod-seed`) and region-declarations.cod (planned `e-wrks/cod-seed`) specify packed payloads, destination views, void writes, owner pairing and surviving local views. Their execution coverage is governed by the current source reference.

### Symbolic destinations in ordinary transfer expressions

H-282 proposes `@object <- rhs` as an overload-backed edit of the current regional referent. H-283 explicitly distinguishes it from the effect-prefixed binding operation `effect @object <- rhs`, which the proposal rejects for non-bits object symbols. No binding is changed by the bare transfer expression and no rollback is implied. [D-10](SymbolicDynamicScope.md#scoped-bindings-versus-object-transfer) reviews its syntax, permissions, single destination evaluation, actual-region arguments and destination-view result. This extends the graph-transfer surface without weakening same-owner stored edges or permitting extraction of the supporting region resource. General graph-conversion algorithms remain user-library work.

### Reference representation integration

[D-28](RegionalAndLexicalStorageRefactor.md#integrated-operations-and-lifetimes) applies these semantic operations across regional edges, lexical slots and other-owner reference contents. Rebinding decodes the source referent and encodes it for the selected destination slot; reference swap must decode/re-encode both sides rather than swap representation words. Bits transfer/swap operates on the selected payload targets. Backing growth does not permit reevaluating selections or changing target owners. A slot alias retains its original encoding; a new reference binding may need representation adaptation while preserving the same referent. These are preservation obligations, not new copy/move, field-owner or pointer-arithmetic permissions.

### Bits-field transfer and user-defined graph conversion

H-206 permits language-supported bits-field assignment across region/lexical storage. The built-in operation writes declared bits payloads into existing compatible destination storage, without retaining source references. It is field-value assignment, not an implicit regional copy constructor, object move or byte dump of padding/runtime bookkeeping. Bits classification and H-478 placement eligibility follow D-22/D-28 independently; selecting a bits-field transfer does not copy the enclosing graph.

A whole object containing references has no default cross-owner transfer. The compiler rejects it unless a matching user-defined (<-) function/procedure implements the transformation; it must not silently copy only some fields and leave the reference topology unspecified. Individually selected bits fields remain assignable. The user algorithm may allocate/initialize destination objects through the actual destination owner's admitted allocation path (or its explicit region policy), transfer their bits, and connect them using references owned by that destination. It cannot store source-owner pointers into the destination graph.

Graph transformation is distinct from moving a whole-region handle. A read-only source overload can preserve the source while creating a different destination representation. If a library algorithm intentionally edits source pool state, it must declare and receive the necessary writable source access; it cannot be selected from a const source/result. Source recycling remains user-level regional policy rather than implicit whole-region ownership consumption.

Sharing/cycles must be handled according to the algorithm's declared graph semantics. A conversion intended to preserve topology must map repeated/cyclic source references consistently; a naive recursive field copy is not sufficient. The language need not impose a universal deep-copy algorithm, map, scratch heap or graph traversal framework. Domain algorithms may instead intentionally transform the topology, with their own acceptance conditions.

The storage rules remain intact: operands may be permitted bits storage or admitted views into lexical/regional objects under H-478. Graph-transfer overload selection does not itself allocate, promote, copy or move a regional object; any destination construction uses its explicitly established owner. Source/destination overlap, destination capacity failure and partially completed writes require explicit overload contracts. The notation alone promises neither rollback nor source immutability in the presence of other aliases.

### Root-policy dispatch and actual owner arguments

H-206 requires selection using both sides' region contracts. Structural root requirements retain their concrete layouts and can name policy objects with nominal abstract interfaces; those objects supply the library memory-management strategy. H-208 requires the selected function/procedure to receive both actual region references so it can call those methods. Type information alone cannot allocate into the intended region instance.

H-274 extends this requirement to ordinary owner-constrained signatures. [The region-owner form](#region-owners-with-root-policy-access), with its where binder confirmed by H-275, supplies both the root constraint and the actual borrowed region; generic owner constraints support common construction under H-438 when direct regional root-policy access and a region-only restriction are unnecessary. The graph-overload expansion below must use that same owner/reference relationship rather than infer a region from root-type identity alone. Use explicit region declarations and named policy roots; no whole-root conversion is implied.

The proposed logical dispatch inputs are destination value/access type, destination owner/root type, source value/access type and source owner/root type. The concrete owner instances remain distinct facts: two region :PoolRoot operands can name different allocations, and matching their root types does not satisfy the same-owner edge check.

A proposed graph-overload parameter layout pairs each object with its region:

```text
function (<-)(
  region destination_region:WritableNodeStore, destination:Node,
  region source_region:const ReadableNodeStore, source:const Node
) { ... }
```

WritableNodeStore and ReadableNodeStore stand for structural region requirements with appropriately typed named policy roots; the policy objects retain nominal conformance. The exact graph-overload adaptation/header/result syntax remains separately reviewed. The two region parameters are borrowed. The destination supports the permitted allocation/access methods; source permissions are declared by the algorithm. Both function and procedure overloads may use explicit region references; only procedures may additionally use dynamic context.

For the two-operand source form destination <- source, the proposed compiler expansion supplies the matching owner arguments from tracked provenance. It must prove each region argument actually owns its paired object, including for explicit operator-call syntax; matching types alone is insufficient. This is not ambient @region lookup, user heap allocation or permission to recover a writable region from a const operand. Precise owner-argument adaptation, including how const access limits allocation methods, remains part of the source contract.

Region-owner arguments are real borrowed values, not just static tags. They do not consume ownership, rebind effects or create cross-region stored edges; they let the method traverse the source and use destination allocation policy while both owners remain live. If a method requires writable source access, it must receive that independently valid permission rather than obtaining it through a read-only operand.

Abstract-root matching is proposed as satisfying an interface constraint while retaining the actual concrete RT and owner instance. It is not unchecked covariance of mutable regions, a layout cast to a base root, or an automatic conversion of one allocator's representation into another. The root interface exposes only operations promised by its contract; whole-region release/transfer remains intrinsic, while internal pool/free-list strategy belongs to user code.

H-209 requires a unique most-specific applicable method independently of declaration order; no match or ambiguity is a compile error. For nominal argument constraints, a candidate narrower on every constrained argument dominates a broader fallback. Crossed source/destination specializations may be incomparable and require an explicit method for their intersection. No score based on declaration order or arbitrary inheritance distance is introduced. H-210/H-211 selects nominal abstract <: relations. Data applicability uses declared conformance supplied by the selected adapter context under H-218/H-220. Multiple unrelated declared interfaces do not gain relative priority from declaration order. H-258 supplies typed callable declarations and generic bounds for the existing argument types. Root constraints and inferred region access have bounded native support under K-426; K-429 adds lexical-owner arguments and explicit assignment-destination owner checks. The complete overload-body protocol remains migration work. Existing UoM conversion-route ambiguity policy remains distinct from method-selection ambiguity.

The declaration split is `type` for abstract roots and `data` for concrete product/sum representations. A relationship such as `data ArenaRoot <: NodeStore` is an explicit conformance declaration. It may be head-only and supplied by a module separate from the representation definition. The same root may declare other interfaces in other modules; the adapter must import the ADT before declaring conformance, while a consumer may obtain it using the adapter. Signatures/fields do not infer conformance. Abstract-to-abstract inheritance stays nominal, and an abstract type may have multiple abstract parents under H-605. Each parent contributes its inherited method contracts; existing visibility and unique-best dispatch rules govern use. This does not imply concrete storage/layout inheritance. Body completeness is checked only as demanded operations require implementations. H-216 makes abstract inheritance confer methods and data annotations interface claims; abstract methods may be distributed across modules, with no Interface body and no eager completeness check. H-217 makes implicit method names shadowable by explicit names. The proposed lookup stage must select a region-policy operation before dispatch and must not use a hidden policy as fallback. Interface and selection requirements are reviewed in [D-07](DomainLanguageDesign.md#abstract-types-and-data-declarations). Matching a generic root R constrained by R <: NodeStore must preserve R and the actual owner instance. Using/import of root types brings source-visible associated methods under H-211; import preserves their definitions and permits extension, while mixin redefines a body in the receiver. This does not cast one root layout into another or create new ownership permissions.

With concrete root types known on demanded WPO paths, selection and specialization can happen at compile time. Runtime alternatives need an explicit type/sum discrimination contract rather than a claim that WPO knows all values. No vtable, dynamic dispatch service or general inheritance framework is required merely to make this first use possible. Abstract identities must follow the eventual module/type identity contract; matching spelling, method signatures or memory layout alone is not conformance.

Bits transfers involving lexical storage do not require invented regions for the stack. Region-specific overloads apply where real regional operands exist; lexical-owner adaptation for more general overloads is a separate source form. The same-owner check continues to use the actual region/lexical instance, independently of abstract root matching.

Lean acceptance should cover a bits-field copy across owners, a read-only destination-result chain that observes the intermediate representation, rejected chained ownership moves, and one reference-bearing graph conversion with relevant sharing/cycle behavior. Add exact/abstract dispatch and a cross-specialization ambiguity case, wrong object/owner pairing rejection, and const-source permission rejection. Typed-owner parameters, implicit owner-argument adaptation and graph-transfer overloads are design targets without native implementation. Ordinary abstract argument dispatch is implemented separately; its evidence does not validate owner pairing or graph transfer.

### Named owner consumption

H-262 selects non-optional ordinary owners with a compiler-tracked consumed state. After an operation transfers ownership, the source declaration is unavailable on that path: reading, borrowing from or transferring it again is a compile error. Its type is not rewritten to an optional and no hidden null value is introduced. An optional/result is explicit when runtime absence or an operation outcome is part of the business model.

A local transfer into an effect keeps the region alive under the dynamic owning scope. H-180/H-181's captured shadows and non-extraction rule remain unchanged. Consumption of the lexical name and validity of already obtained views are separate facts. H-263 preserves local views while the new owner remains alive and accessible; ending that ownership scope or sending the region away revokes access. Replacing an occupied holder releases its old region under [the replacement rule](#replacing-an-occupied-region-owner). A fresh result can reinitialize a consumed holder. The status of earlier views after a failed send returns its owner remains separate.

The compiler must preserve the consumed fact across demanded calls and branch joins. An unconditional use requires valid ownership on every reaching path. H-264/H-267/E4–E5 fixes the first construction and call/result transfer points; more general path-correlation analysis remains separate. WPO does not imply that runtime branch choices or allocation identities are known in advance.

### Post-send state without implicit null dereferences

Under H-262, a completed ownership transfer removes the source declaration's availability in the compiler's control-flow state. It does not turn the value into an implicit nullable type or define a null payload that fails on a later dereference. Reads and a second transfer through the consumed name reject. H-263 separately preserves views across a local transfer only while the new holder permits access; an outbound transfer revokes sender access.

The [Actor/chan feedback contract](SymbolicDynamicScope.md#actor-concurrency-direction) is fire-and-forget except for reported systemic communication faults likely to compromise subsequent sends. It does not return a delivery outcome for each message. Ordinary loss cannot revive the sender's name, restore old views or return a packet automatically.

A systemic fault needs a defined ownership postcondition. The exact send boundary, whether the source remains held, whether an intrinsic result returns ownership, or whether the runtime disposes of an accepted payload remain undecided. H-170's returned-region example is a recovery proposal, not the default send signature. An owner-bearing carrier must be intrinsic under H-196; a user regional sum cannot acquire that permission by containing a borrowed root.

If returned ownership is admitted, its result must have one responsible holder. The unchanged physical address of an allocation does not establish validity of earlier sender views. Their reuse needs an explicit access rule. [Fault recovery alternatives](GraphGrainedMemoryManagement.md#ownership-when-a-systemic-fault-is-reported) compare the choices without selecting source syntax.

Conditional handoff must retain a sound static postcondition. If one branch transfers a region and another retains it, unconditional later use is invalid on some paths. Each path must account for its holder and views; a runtime null check cannot substitute for missing owner proof. Explicit optional storage retains its own absence/extraction rules and does not replace the consumed state of an ordinary owner.

Acceptance must distinguish source consumption, outbound access revocation, a selected systemic-fault recovery path, ordinary loss and eventual disposal. The local ownership and cleanup contracts remain in force; their evidence does not itself qualify chan delivery or returned-owner validity.

### Scoped resource and capture walkthrough

The following proposed forms avoid a named transfer source; the resource shadow/capture behavior itself is already confirmed:

```text
region symbol state:Packet;
effect @state <- make_packet(1u64, 65536u64);
proc read_state() -> u64 { return @state.sequence; }
symbol probe : proc() -> u64;
effect @probe = read_state;
{{
  effect @state <- make_packet(2u64, 65536u64);
  behave @print(perform @probe()); # 1: access captured when read_state was constructed.
  behave @print(behave @probe());  # 2: current access.
}}; # Release R2, restore lookup of still-owned R1.
```

`perform` temporarily restores access to R1 and hides R2; it acquires or destroys neither. The top-level owner of R1 lasts until program exit. `effect @other <- @state`, sending `@state`, and routing it through a purported owning identity function remain invalid. Effect installation yields void; an explicit subsequent symbol read gives non-extractable access under the installed owner.

Regional capture acceptance must distinguish live hidden owners, per-iteration cleanup, skipped acquisition and rejected extraction. Routing a dynamic region through a conditional or procedure result does not grant ownership. These requirements do not select ordinary packet-transfer syntax.

Acceptance for the new type/construction increment must demonstrate initialized root access, actual editing, factory return and resource installation with exact cleanup, plus rejection of copies, dynamic extraction and expired views/captures. Named transfer, branches and optional send-error recovery require their coordinated source contract. Capacity/allocation errors require distinct coverage: H-265 selects unchecked ultimate OOM, while D-17 distinguishes an invalid capacity from exceeding an explicit hard budget. The examples must validate the user's lifecycle, not introduce a no-op ownership-disposal API to stand in for it.
