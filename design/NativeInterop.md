# Native C interoperability

The [language contract](../spec/NativeInterop.md) governs these examples.
Follow the [native provider design](https://github.com/e-wrks/cod-seed/blob/main/design/NativeBoundary.md#tracing-the-generated-provider)
and [generated interfaces and workload evidence](https://github.com/e-wrks/cod-seed/blob/main/booter/docs/LLVMInterop.md)
for the bootstrap implementations.

### Native package providers for nominal regions

The package declares a nominal region's constructors and methods in CoD.
The native provider is responsible for acquisition, rollback and release.
A provider written in C++ must translate failures at the C boundary into
the declared failure path. Whether independently distributed providers
need binary compatibility across releases remains open.

The CoD distribution needs a complete C++ toolchain because a package
can supply a C++ implementation behind this C interface. The
[seed translator](ProductionCompilerRoadmap.md#building-from-haskell)
uses the same packaged Clang++ for generated C++. The package boundary
still uses C linkage and declared C representations. Keep C++ objects,
ownership conventions and exceptions inside the provider.

For example, compile a C caller separately from a C++ provider whose
`extern "C"` entry reads a vector. A valid index returns the selected
value. A failing indexed read must translate the C++ exception into the
declared failure channel before control crosses back into C. Check the
compiler and linker paths, target headers, startup objects, C and C++
libraries, unwinding support and runtime resolution with system
development tools hidden. This demonstrates the host toolchain. Verify
production package selection, launch and publication with their actual
callers in [the compiler project](https://github.com/e-wrks/cod/blob/main/design/README.md).

### Native callable kind and C linkage

See [Native callable declarations and ordinary results](../spec/NativeInterop.md#declarations-and-scalar-results).

Use `func "C"` when the operation can honor the ordinary [CoD function contract](SymbolicDynamicScope.md#callable-context-and-memory-access) using its explicit inputs, the owner selected at construction, and local resources. Use `proc "C"` when the implementation requires procedure permissions, including a call to an ordinary CoD procedure. This classification follows transitive behavior. A function may mutate an explicitly writable target, acquire a resource, or report a declared failure. A call to a supplied synchronous `here` body uses [its lexical permissions and the dynamic bindings active at invocation](../spec/Calls.md#direct-lexical-access). These operations alone do not require a procedure declaration. The compiler checks CoD bodies and calls. For a handwritten provider, the declaration is a promise its implementation must uphold. Optimizers need independent evidence for memory-effect attributes.

Both callable kinds preserve the actual owner of a regional argument. The declaration’s callable permissions and C linkage alone specify no address or owner-word layout for that argument. [Regional loans across callbacks](#regional-loans-across-callbacks)

A function can inspect a view constructed under an explicit session.
Selecting that session through `@llvmSession` requires procedure permissions.
With two live sessions of the same type the provider must see the one
selected by the caller.

### Typed C views and independent values

In the [catalog rows report](https://github.com/e-wrks/dsds/blob/main/examples/saved-catalog/native-saved-catalog-rows.cod),
a readonly row lends its array. A saved view still names the original
rows after a callback moves the backing and replaces the field. A new
selection sees the replacement. A writable link can only accept a
compatible target in the same owner, even when a foreign target has
the same offset and width. Readiness, permission to change the link and
permission to write the target are separate.

Passing `used:UInt64` as an independent count lets C change
its local copy without changing the source field. The same independence
applies to an admitted by-value bits record. Borrowing the count's place
preserves the identity and access of that place.
[Borrowed locations](../spec/NativeInterop.md#borrowed-locations)

### Passing a location to C

When CoD conveys a location in CoD-managed storage to C, the C-facing interface carries its **byte offset from the actual target owner's backing base**, including for a leaf call. This applies equally to an ordinary argument and a location delivered by an admitted callback or result. Supply the live owner context with the offset or share it through the checked call. Preserve the selected extent, element layout, access and loan lifetime. For an in-bounds access the byte address is the owner’s **current backing base + the supplied offset**. The owner context identifies that base each time resolution is required. A C provider can resolve once for an uninterrupted loop. After calling CoD it resolves again under the [callback rule](#regional-loans-across-callbacks).

For example, the two bytes of a regional `Sample` start at owner offset 24. Lending just its second byte supplies offset 25 and extent 1. A stored edge at offset 64 contains the unsigned target offset 24. Load it at the owner’s `ptr_bits` width and select the requested byte. Preserve the full offset when forwarding it. The stored width sets no public C descriptor layout. If a lexical binding holds the reference, use the owner of the selected bytes. The binding slot, owner control record and array header have their own addresses. Derive the offset from the checked backing and selection. Subtracting pointers to independent C allocations cannot establish one. Selection and any index expression run once before later argument effects. An address-taken lexical target must have a valid offset in its actual owner's backing when exposed this way. Preserve the same target for every alias, including writes through C.

At this interface, offset zero can describe a present location when the loan contract admits it. The graph’s magic prefix places all addressable CoD fields at positive offsets. A nullable loan carries presence independently. A present zero-length range permits no dereference, including at the end of the selected span. Derive subranges within the original loan, with checked byte arithmetic for element stride, length and end, and verify alignment for the requested access. Equal offsets in distinct owners identify distinct locations. The offset does not confer access to neighboring bytes or allocation authority. The generator may share owner evidence and derive static layout from the signature. Both generators and the C provider must agree on the offset and its interpretation.

An opaque native `handle` crosses under its declared CType. C interprets its payload. CoD forwards the selected payload unchanged, with the actual owner witness required for a borrowed handle, and enforces the declared ownership and cleanup. A [native CString conversion](Utf8Strings.md#borrowing-text-for-a-c-call) supplies the string value through its declared C representation. Independent scalar values, native resource tokens and C-owned converted text do not identify a location in a CoD backing.

### Native C as a virtual owner

Native C acts as a virtual owner for addressing native storage in the current process. Its locator is an **absolute C pointer**. In the owner-base model its origin is conceptually zero. Preserve the native pointer and its association with the selected allocation. This convention needs no pointer-to-integer conversion, arithmetic on a null pointer, or common allocation for the objects a native resource owns. The declared resource and supplying activation still establish the actual owner and duration of each loan. A native address alone grants no access, allocation or disposal authority. The intrinsic owner written `in handle` exposes no allocation permission or `reuser` root. A writable target lent by C still allows the writes specified by the checked loan. Ordinary CoD can deliberately acquire a whole allocation in the separate `crt` owner under the [manual heap contract](ConstructionAndAcquisition.md#manual-heap-placement-in-crt). Its location uses the native absolute pointer, and the author may release the whole allocation through `crt.reuser`. A pointer received under a C loan still requires the original lender’s authority.

A declaration that reads one borrowed native buffer can use the intrinsic directly.

```cod
func "C" source_length(ref bytes:const SourceBytes in handle) -> UInt64;
```

The selected bytes must stay live. When source bytes and line records
must come from one `SourceRevision`, require a shared owner role. Separate
opaque handles of the right type alone cannot establish that relationship.
See [manual placement in the C heap](../spec/NativeInterop.md#manual-placement-in-the-c-heap).

Use the owner of the **slot** to find the slot, then interpret its contents according to their declared type and target owner. A lexical slot can hold a native reference. A callback can also forward a CoD regional loan through C and back. That loan keeps the regional owner and byte offset through the round trip. Resolving it for a C read preserves its CoD origin. Reads, writes, identity, nullability, same-owner storage constraints and scope exit follow the ordinary CoD rules. An admitted write through a native borrow updates the original allocation. Rebinding a writable CoD slot changes that slot’s selection. A native provider lending its own address must keep that allocation valid for the promised interval. An expired loan stays expired if the address is later reused. The native address belongs to its process and cannot be persisted as a regional edge.

If the same C declaration admits a CoD-backed array and a native-backed array, the generated caller and provider must agree on the origin and interpretation of each selected argument. The element type and call direction alone cannot distinguish them. An existing checked owner context can carry this distinction. No fixed descriptor layout is prescribed.

### Regional loans across callbacks

C and CoD can call back into each other to arbitrary synchronous depth. Each callback is a nested call. Its [lexical access](CallableStorageAndHereAccess.md#an-effect-in-a-here-callback) gives it no authority to restore another invocation’s dynamic bindings. For CoD-owned storage the enduring selection is the **actual live owner and the original target locator**, with the loan’s extent, access and required layout. An adapter may expose an opaque address for the owner’s control record that stays valid for the loan. That record can outlive a change of backing base. Its address grants neither ownership nor allocation permission. An implementation may instead share a scoped resolution context. The owner’s current backing base, a pointer to an owner-holding variable, and an address inside the backing (even at offset zero) have different meanings.

Select the target once when evaluating the argument. Keep the selection across later argument evaluation. Resolve its address for immediate C use after those arguments have been prepared. Finish using every derived pointer before any direct or indirect call back into CoD, or any native operation that can relocate or invalidate the target. This includes an interior pointer, a cached base, an iterator and a one-past-end pointer. Save indices or subranges relative to the original selection when C needs a position again. On resumption, resolve from that frame’s still-live loan before the next payload access. Apply the rule even if the callback was readonly, growth was refused or resolution yields exactly the same bits. A native helper can use one resolved address for a bounded loop if it makes no callbacks and the target remains valid throughout.

| Nested `Sample` call | What each C activation can use |
| --- | --- |
| CoD lends two bytes to outer C, which reads 17 and calls CoD | Outer C keeps its loan for the selected two bytes and the index it plans to read next. Its raw access ends before the call. |
| CoD lends the second byte to inner C, which also calls CoD | Inner C keeps its own one-byte selection. The innermost callback grows the original owner through another role and rebinds the selection slot to a new tail. Both C activations are suspended. |
| Control returns normally through inner C and then outer C | Each resolves its own original selection before reading. Inner C sees 31. Outer C sees the original two-byte span, including 31 at index one. A subsequent write through an authorized alias is visible through the live loan. |
| A callback exits abruptly | Only a continuation that actually runs can access data. Cleanup in a still-live C loan resolves before access. End the loan as its supplying activation unwinds. Deliver the resulting completion under the ordinary cleanup and replacement rules. |

Passing an interior pointer back as callback user data does not renew its validity. Forward the scoped loan and subrange if the next activation needs that selection. Each activation can share an owner context while retaining its own selection and permissions. Two owners can contain a target at the same offset. Several loans in one owner can select different subranges or have different permissions. A live owner alone cannot authorize use of an expired loan or revive an object displaced by destructive reuse. Apply ordinary lifetime and access rules before resolution. A change to the source variable alone leaves the earlier target selected. [Foreign adaptation and target identity](RegionalAndLexicalStorageRefactor.md#foreign-interfaces-adapt-to-cod-semantics)

Refused growth leaves each original subrange usable while its loan lasts.
The [callback examples and observers](https://github.com/e-wrks/cod-seed/blob/main/booter/docs/LLVMInterop.md#regional-loans-across-callbacks)
distinguish this case from actual movement, equal offsets in different
owners and cleanup during an outward return.

### Ordinary native Boolean results

For `func "C" path_ready(handle prepared:PathOwner in P) -> bool ∀[const owner P]`,
only successful delivery of `false` can select the not-ready branch.
A failed transport or a noncanonical Boolean cannot take that branch.
An ordinary `u8` result still admits all 256 values.

### Ordinary native u64 results

An independent `u64` result must preserve zero, values above 255 and the high
bit across a module boundary. A failure cannot publish a tentative result.
[Scalar results](../spec/NativeInterop.md#declarations-and-scalar-results)

### Native handle disposal

Every native handle disposal hook must keep control in native code until it returns. The provider must uphold this rule through the functions it calls, including a library close routine that invokes user callbacks. Invoking a CoD entry or a lent CoD callback during disposal violates the provider contract. Ordinary native operations retain the callback permissions of their declared interface.

Use `defer prepare_cleanup(res_var)()` for cleanup written in CoD. At registration, `prepare_cleanup(res_var)` runs and returns the callable to save. At scope exit, the final `()` invokes that callable. If the owning handle was acquired earlier in the same scope and is still held there, reverse registration order runs the CoD action while the handle is live, then runs native disposal. If initialization fails, that call registers no action. If the registered CoD cleanup throws, D-17 processes the failure and continues draining earlier releases. [Deferred work and explicit scopes](ExceptionControl.md#deferred-work-and-explicit-scopes)

### Declaring and borrowing native handles

See [Native handle declarations and ownership](../spec/NativeInterop.md#native-handles).

The [production GUI plan](ProductionWidgetOwnership.md#which-widget-can-move) explores nominal handle inheritance and transfer of an existing disposal obligation. The editor in that plan can outlive its original panel. A borrowed handle constructed under that panel remains subject to the rules below.

`handle type S;` declares a nominal resource type. CoD constructs an owning instance with `make own handle S(...)`. For `handle type T in S;`, CoD constructs a borrow with `make handle T(...) in s` under a live actual owner of type S. The opposite construction in either case rejects. A declaration alone supplies no constructor. Lending an existing owner to a handle formal and receiving a native loan at a C entry create no new owning instance. Here `LLVMSession` is a nominal type. At the use site, `session` is one live instance. Ordinary module lookup resolves the type identities. A dependent declaration such as `handle type ModuleView in LLVMSession` requires a nominal parent CType. Writing `handle type ModuleView in handle` selects the intrinsic owner and fails that requirement.

```cod
handle type LLVMSession;
handle type ModuleView in LLVMSession;
func "C" ModuleView(val index:u64);
func "C" inspect_module(handle module_view:ModuleView in O) ∀[const owner O];

# Inside a caller with a live binding declared as own handle session:LLVMSession:
inspect_module(make handle ModuleView(0u64) in session);
```

The constructor takes its written arguments and receives the selected owner through `in session`. Check its declared owner CType, actual binding, access and lifetime before lending. The provider attaches any newly acquired disposable child to that instance before publishing the borrow. A borrow-only CType cannot be acquired with `make own handle` or used as an owning CType for another declaration. Its borrow carries no destructor obligation. A fieldless owner CType can itself be borrowed. For example, `source_use(src)` passes the same owned `SourceRevision` to the ordinary `handle revision:SourceRevision in S` parameter and binds S to its actual owner. The caller keeps the release obligation.

Selecting between two views of one session is valid. Selecting between
views of two independent sessions into one result requires proof of one
actual owner under the [ordinary owner rules](RegionalOwnership.md#pointer-variables-and-owner-generic-parameters).
Equal native words cannot supply that proof.

### Swarm-qualified owning handles

In the planned production compiler, `handle type H within(s)` constrains every owning acquisition of `H` to a live swarm of the declared type. Successful acquisition makes that actual swarm responsible for release. It can invoke the native destructor to discharge the obligation. Both normal and exceptional cleanup use that single release obligation. Borrowing the handle adds no destructor. If construction fails, the provider rolls back its partial acquisition and the swarm has no published handle to release. [Swarm type and instance at construction](ActorChannels.md#swarm-bound-handle-types)

The qualifier applies to the nominal handle declaration. A constructor parameter such as `handle within:Database` specifies which native parent must survive the child’s destruction. The swarm qualifier supplies no evidence for that separate lifetime requirement.

### Dependent owning handle construction

```cod
handle type Database;
handle type Transaction;
handle type Cursor;
handle type CachedPage in Database;

func "C" Database();
func "C" Transaction(handle within:Database);
func "C" Cursor(handle within:Transaction);
func "C" CachedPage(val index:u64);

proc scan() -> void {
    own handle db:Database <- make own handle Database();
    own handle tx:Transaction <- make own handle Transaction(db);
    own handle cursor:Cursor <- make own handle Cursor(tx);
    return;
}
```

The `within` contract borrows the selected container through destruction of the newly acquired resource. The caller retains responsibility for `db`. Each successful owning construction establishes its own release obligation. Both a normal return and an escaping exception after all three acquisitions release cursor, transaction, then database. During each child destructor its specific parent is still live. If cursor construction fails, C unwinds the acquired prefix of that construction before reporting the declared failure. CoD schedules no cursor destructor. The live transaction and database follow their own scope exits, including when the failure is caught inside their scope.

Check this relationship against the selected constructor signature and the actual parent instance. A second live database of the same type cannot keep this transaction alive. A borrow supplied by a helper or synchronous `here` invocation can serve as the parent when its proved loan covers child destruction. Reject any escape, replacement or consumption that could destroy the parent first. Ordinary parent borrowing continues while the child is live, subject to access and provider operation contracts. Lexically nested owning locals can use their existing cleanup registrations. The ordering rule and static checks do not require a process-wide resource registry.

An ordinary handle argument can be needed only during acquisition. A file
provider may borrow a `Path` just to open the file. Every
construction path for a dependent transaction must keep its particular
database alive through transaction destruction.

**Who releases a swarm-independent handle.** Only a successful `make own handle` establishes a CoD handle cleanup. Each cleanup scope runs its live owning handle destructors exactly once in reverse order of successful acquisition. Each enclosing owner survives the complete destruction of its dependent resources. New bindings of existing borrows, ordinary handle arguments, native entry loans and `make handle ... in O` establish no CoD destructor. A generated owning destructor can call the C provider, which releases its own attached resources. A constructor that returns a view of existing storage may have nothing new to dispose.

```cod
own handle db:Database <- make own handle Database();
{{
    own handle tx:Transaction <- make own handle Transaction(db);
    handle page:CachedPage in db = make handle CachedPage(0u64) in db;
}};  # CoD destroys tx. The page binding goes out of scope.
# If the provider attached page backing to db, it still belongs to db.
```

For two owning transactions acquired against the same database and drained together, the second transaction is destroyed first. If a later acquisition fails, only previously published owning handles appear in that scope's cleanup. Verify both normal and exceptional exits and observe the C provider's cleanup of attached backing separately from CoD's owning destructor calls.

### Borrowed handle locals and results

```cod
proc forward(handle input:ModuleView in O) -> handle ModuleView in O
    ∀[const owner O] {
    handle module_view:ModuleView in O = input;
    return module_view;
}

# Inside a caller with a live session:
handle first:ModuleView = make handle ModuleView(0u64) in session;
handle observed:ModuleView in session = forward(first);
```

In a lexical declaration, `=` binds the borrow produced by the initializer. Omitting `in O` infers its single proven actual owner. Writing `in O` checks the initializer against an owner already in scope. Either spelling also checks the nominal handle CType, access and lifetime. Initializing from another local gives the new binding the same selected borrow. Dropping either local leaves responsibility for the native child with the session.

For an ordinary CoD callable, `-> handle T in O` ties the result to an actual owner established by an input. Each returning path must establish T and O and respect all access and loan-duration restrictions through cleanup and delivery to the caller. Returning an input through a lexical local is valid. Returning a child of a session acquired by the callee rejects when that session ends at return. A callback-confined borrow cannot escape its loan merely because its resource owner survives. Forwarding a readonly capability cannot authorize a writable native operation. Check both native words when a consumer passes the result on to C.

A mutable borrowed-handle local may be rebound after initialization. In `module_view = other`, both borrows must have the same nominal handle type and the compiler must prove the same live **owner instance** established for `module_view` at initialization. This also applies when the initializer inferred the owner. The assignment selects the new payload for subsequent reads of `module_view`. Every successful `make handle T(...) in session` remains valid under that live session, including after its original local is rebound.

```cod
# Inside a caller with a live owning LLVMSession named session
handle module_view:ModuleView in session = make handle ModuleView(0u64) in session
handle saved:ModuleView = module_view
handle other:ModuleView = make handle ModuleView(1u64) in session
module_view = other
inspect_module(module_view)   # Module 1
inspect_module(saved)  # Module 0
```

The provider retains responsibility for any child resources attached to the session. Rebinding registers no destructor and releases neither child. If the RHS fails before assignment, the local retains its previous selection. A borrow from a second live `LLVMSession` cannot replace `module_view`. The local’s binding mutability, the selected handle’s access and any shorter loan duration are checked independently. In particular, assigning a callback-confined borrow cannot make it usable after the callback returns.

### Owning native handle effects

Declare a symbol with an ownable nominal handle type. The following uses the booter’s existing LLVM constructor and verification operation.

```cod
# NativeLLVM.cod
export symbol @llvmSession :own handle LLVMSession;

# ObjectCompiler.cod
symbol from "./NativeLLVM.cod" @llvmSession;
using "./NativeLLVM.cod" { LLVMSession, LLVMOpenException, llvm_verify };

proc verify_active() -> UInt8 {
    return llvm_verify(@llvmSession);
}
proc verify_new_session() -> UInt8 throws LLVMOpenException {
    effect @llvmSession <- make own handle LLVMSession();
    return verify_active();
}
```

The exported declaration publishes one typed identity. A separate `symbol @llvmSession :own handle LLVMSession;` followed by `export var @llvmSession` publishes the same typed variable resource. Selecting its identity with `symbol from` requires no live session. Direct procedure calls can use the current installation across any number of calls. Every reachable use must have a live binding under the ordinary symbolic call-path rules. A func cannot read the symbol. Declaring an owning symbol of a borrow-only type rejects.

Evaluate the constructor against the preceding bindings. A successful installation transfers its one release obligation to the installing effect scope. The effect expression has type `void`. If acquisition fails, C cleans its acquired prefix before the declared exception propagates. This installs nothing, schedules no destructor for the failed acquisition and leaves any preceding session available. A native handle argument such as `llvm_verify(@llvmSession)` borrows the selected instance with its existing access and actual-owner word. Reading, selecting, forwarding or replaying a binding confers no ownership. In particular, `effect @other <- @llvmSession;` cannot extract the session.

Each successful shadow owns its own acquisition. On normal or exceptional exit restore the preceding binding (or its absence) and release exactly the resources owned by the exiting scope. A borrow selected under the outer installation continues to name the outer instance while it is hidden. For `make own handle Child(@llvmSession)` with a `within` parameter, the selected session must live through the child's destructor. Reinstalling the same symbol with another session cannot satisfy that obligation. Owning children and parents drained together follow reverse successful acquisition order. Native views attached by the provider follow its disposal contract.

Deferred calls follow [argument preparation and scope exit](ExceptionControl.md#deferred-work-and-explicit-scopes). For example, `defer llvm_verify(@llvmSession);` prepares a borrow of the session visible at registration. In `defer { verify_active(); }`, the procedure looks up the session when the block executes. An admitted use during cleanup must run with its selected owner still live. Inside a loop, place the installation and the deferred call in an explicit `{{ ... }}`. The session expires on exit from that scope. Reject an enclosing callable’s deferred borrow that would outlive it. [Loop body scope](../spec/Iteration.md#loop-body-scope)

This example covers fresh acquisition in a procedure's effect scope.
Handle fields, general consuming parameters and fallible destructors
remain outside that scope. See [disposal responsibilities](https://github.com/e-wrks/cod-seed/blob/main/design/NativeBoundary.md#who-owns-disposal).
