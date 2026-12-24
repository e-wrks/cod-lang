# Product and graph transfer

The expression `dst <- src` can publish the offsets of a parsed node or fill a destination graph from a source graph. The selected operation determines which storage it can change. [Source forms](Source.md#transfer-declarations) · [Worked cases](../design/GraphTransfer.md) · [Decision #105](https://github.com/e-wrks/cod-lang/issues/105)

## Selecting the operation

Evaluate the destination once, then the source once. Retain the selected places and their actual owners across later effects and [backing movement](Regions.md#graph-edges-and-backing-movement). Check initialization, access, lifetimes and any required allocation authority. Ordinary operator lookup applies to `(<-)`, including an explicit call or renamed selection. A selected author implementation determines its own policy. Ambiguity or a failed check on a selected method cannot trigger derivation.

In the absence of an applicable author method, use these rules for the same concrete type after substitution. Ordinary scalar conversions keep their own applicability checks. A materialized destination must be writable. A new destination must also admit the promised initialization.

| Operands | Operation |
| --- | --- |
| [Pure bits](Storage.md#bits-payloads), including products and sums | Transfer the initialized payload into writable storage. The result is a readonly view of the evaluated destination. The operation needs no session. |
| Product with a [field policy](#mapping-selected-edges) | Derive the operation for that policy, including the ordinary fields. |
| Other product with an established operation for every field | Derive [ordinary field transfers](#ordinary-fields). |
| Any remaining case | Require an applicable implementation. Diagnose the first unproved obligation with its field path and relevant declarations. |

Derivation supplies a fallback for the existing operator. It adds no overload priority, conversion, structural conformance or new bits classification. A derived non-bits product operation borrows the destination in D and the source with readonly access in S. It returns `void`. A handwritten operation may instead declare a readonly view of the original destination under the [transfer result rules](../design/RegionalOwnership.md#transfer-results-and-chaining).

Check the complete operation before use, including private fields, inherited storage, parameter modes, actual owners, member identities, checked departures and incoming symbols. Bind field names and component operations in the defining module's interpretation. Publish that evidence with the type, including the derived requirements. Clients need no access to private fields or method bodies. Preserve ordinary visibility and overload rules for an explicit method at the call site. Diagnose an invalid derivation even if the failing field happens to be null in one run.

## Intrinsic transfer

Intrinsic transfer copies the initialized bits payload and adapts `ref` and `ptr` fields according to the selected policy. It never selects or invokes a constructor, including a zero-argument ctor, an embedded parent's ctor or a ctor for a newly reserved child. It does not evaluate field initializers. A ctor's parameters, incoming symbols and departures add no requirements to transfer.

Copy the source's typed payload, including the active alternative and its payload for a bits sum. Preserve brands and units. Padding, inactive storage and owner-relative reference encodings are outside that payload. For each reference or pointer, [write through the existing binding](#ordinary-fields) or [map the edge](#mapping-selected-edges) as declared. Use the destination owner's layout. A complete intrinsic transfer into reserved storage itself establishes initialization, subject to [joint readiness](#joint-initialization-and-failure).

A derived operation can also compose separately selected author implementations of `(<-)`. Those calls retain their declared behavior. If the required work exceeds bits transfer and reference adaptation, require such an implementation for the affected component or the enclosing product. Never infer a constructor call to supply missing behavior.

## Ordinary fields

Visit product storage in declaration order, inherited storage first. At an unlisted field `f`, apply `dst.f <- src.f` with the field's actual contract. Prepare the two outer operands only once. A separately selected component method runs with its own effects, result and failure rules. Discard its result. A departure skips subsequent fields. Earlier writes can be visible through aliases. There is no implied snapshot of all fields.

* A direct bits field receives bits. Its existing location remains the destination.
* For a `ref` or `ptr`, read and write through the selected targets. Preserve the bindings. A fixed binding to a writable target permits this write. A readonly target forbids it. A dereference requires presence evidence or the ordinary checked [NullPointerException](BuiltinModules.md#standard-exceptions-and-output) path, including when both pointers are null. A target write cannot fill a missing binding.
* An embedded product can itself use a declared policy or a checked component operation. If derivation would recurse indefinitely through ordinary fields, require an explicit mapping edge or implementation. A recursive policy is checked once per demanded contract.

An ordinary derived operation retains function eligibility only if every step permits it. A procedural step requires a procedure context. Preserve every component's allocation, [incoming and checked requirements](Calls.md#incoming-bindings-and-checked-departures). A missing or ambiguous component operation rejects the enclosing use. Do not skip a field, copy a stored reference as bits or infer a policy for a resource, callable environment, variable-size container or change of active non-bits alternative. [Ownership transfer and reference rebinding](Storage.md#payload-transfer-and-place-selection) remain separate operations.

For example, a library can define `(<-)` for a variable-size payload. A record containing that payload and an integer can then derive its outer operation if the library method accepts the field places and fulfills their initialization requirements. The record acquires the library method's requirements. A library that needs to validate several fields together can implement `(<-)` on the record itself.

## Mapping selected edges

```cod
data Cell { value:UInt64, ptr next:Cell }
data Pair { ref left:Cell, ref right:Cell }

transfer Cell { next }
transfer Pair { left, right }
```

The list authorizes the derived procedure to establish the destination bindings of those fields. Process fields in product declaration order. List order only selects fields. For a listed `ptr`, map absence to absence without a lookup. A present source requires a present destination on success, including when the old destination pointer was null. A required `ref` must be bound on completion. Every mapped edge stays inside the actual destination owner. No source reference is installed across owners.

The mapped part consists of the root and the targets reached along selected edges, including the policies of their contained products. Apply the following rule to **all paths in that part**, including paths of different lengths, back edges and the empty path to the root. For any two paths ending in present targets, the destination targets compare equal under `is` **if and only if** their source targets compare equal under `is`. Each source target gets one corresponding destination and distinct source targets get distinct destinations. Preserve types, field values under their selected operations and the required edges. Equal contents alone confer no sharing.

The evaluated destination fixes the root. For a newly encountered source target, establish one suitable destination identity, register the pair before traversing its children and complete that target once. On a repeated edge, use the recorded target, including a target still being initialized. Never unfold a back edge recursively. The destination's previous sharing or lack of sharing cannot weaken this rule. An old target may be used only if it satisfies every obligation, including its other live loans. Otherwise obtain suitable storage in the destination owner. Code cannot assume which old children are retained, which are replaced or how many reservations occur.

Unlisted fields retain ordinary transfer semantics. A policy that needs sharing across two paths must cover both paths. Follow ordinary access rules for binding slots. A new fixed slot may be initialized once. A policy cannot replace a fixed binding on a live destination, write through a readonly target or infer authority from an existing edge. Require the capabilities for every possible placement, even if the old graph might fit. Reject an unsupported layout or authority requirement rather than relaxing correspondence.

Use the selected operation of the mapped target to fill it. A bits target needs one payload transfer. A non-bits child must have an operation suitable for the required initialization or update. A write through an unbound ordinary reference cannot initialize its slot. If the policy cannot establish the necessary bindings on fresh storage, require an author implementation. An implementation may choose a different allocation strategy only when it preserves the checked operations, their effects and the entire successful result.

For a default mapping, destination writes must preserve the source values and identities still needed for the mapping. This includes a source and destination in the same owner. Do not use an old target whose overwrite would destroy a later source observation. A handwritten operation defines its own overlap, sharing and failure policy. It may use a different representation or deliberately change sharing. Such a conversion does not establish the default guarantee for any enclosing mapped paths that it contradicts.

## Transfer session

A graph transfer uses the [intrinsic borrowed symbol](BuiltinModules.md#transfer-session-access) `@transfer`. The outermost transfer that requires it, directly or via a component, supplies the binding after operand preparation and before body entry. This includes an explicit invocation of the selected `(<-)` procedure. A session starts empty and has one actual destination owner D. Nested participating operations and synchronous helpers share it through cleanup. A nested transfer to a different destination owner establishes its own binding and restores the previous one on exit.

Register the evaluated source and destination of a mapped root before following any edge. A same-type procedural `(<-)` using the session gets this same root correspondence. An existing identical registration permits entry. A lookup on a repeated edge reuses the registration without a second visit. An explicitly written call still runs its body. A pure bits operation neither installs a session nor requires an entry, even when used as a field operation. Only mapping a reference to bits needs to track the identity of that target.

Registering a correspondence between a source and its copy in D does not compare those two references with [`is`](Source.md#reference-identity). The map uses [reference identity](../design/RegionalAndLexicalStorageRefactor.md#identity-keys-for-graph-libraries), including the actual source owner and the selected target. Rebinding a variable does not change an existing key. Distinguish subobjects even at coincident addresses. Preserve both sides across relocation. Neither a payload hash nor a physical address identifies a target. Lookup must preserve the recorded type, access and lifetime. No entry keeps an owner alive or grants allocation authority.

| Operation | Contract |
| --- | --- |
| `@transfer.lookup(source)` | Borrow a present source target. Return a nullable selection in D of the corresponding target type. Absence means no registration. A hit can supply an identity before it can supply a readable value. |
| `@transfer.register(source, target)` | Borrow two present identities, the second in D. Record the correspondence and return `void`. Repeating exactly that pair is harmless. Never replace a mapping or merge distinct keys. |

For a concrete type T, `source` borrows a T in its actual source owner. A readonly borrow suffices. The registered target is a T in D, and the lookup result is a `ptr` to T in D with at most the registered access. Check that both identities remain live for the use of the entry. An independent bits expression has no identity to register. Presence and identity checks never upgrade access.

Registration asserts that a source has no different destination and a destination has no different source. Reject a statically established conflict, otherwise raise [AssertionFailedError](BuiltinModules.md#standard-exceptions-and-output) before changing the association. The generated policy must choose another eligible target rather than making a conflicting registration. A method implementing a deliberately many-to-one conversion must provide its own correspondence for those targets.

Only the session binding is supplied implicitly. Ordinary dynamic requirements of helpers, field methods and the current manager still apply. A `func` cannot read this symbol. Session bookkeeping is local to the synchronous operation. Discard it on every exit. It cannot escape to a stored action, a persistent image or another process. A completed destination reference can outlive the session under ordinary owner and lifetime checks. Neither a concrete table representation nor a reverse index is required.

## Joint initialization and failure

For required-reference cycles, use the rules of a [joint initialization group](../design/ConstructionAndAcquisition.md#in-place-construction-in-a-ref-group). The component may be discovered during traversal. Apply the following obligations to each target.

1. Reserve suitable typed storage or select an eligible existing target. Reservation establishes identity. It supplies no initialized payload. An unbound slot cannot serve as an identity.
2. Register before descending. Registration accepts an identity without reading its payload. An unfinished hit has the restrictions of `not init ref`. It may be compared for identity with a selection proven to be in D or used to connect an allowed edge inside the group. A presence test, a new alias or an ordinary call cannot turn it into a readable target.
3. Initialize each new target exactly once. For an intrinsic step, complete the payload and required edges by transfer. An [`init ref` formal](../design/ConstructionAndAcquisition.md#init-destinations-and-declared-place-aliasing) owes the writes to its original target. An `init ref var` or `init ptr var` formal owes the caller's slot write. An identity-only peer owes neither. A previously complete target receives an update. A nested initializer can complete its own writes while still depending on a peer in the enclosing group.
4. Permit readable publication only after all required fields and edges of the dependent component are established and the responsible initializations and cleanup succeed. Closing a cycle, returning from an inner call or leaving a block cannot by itself prove readiness. An already published object must never expose an incomplete component through an early edge replacement.

On failure, run ordinary cleanup. An abandoned partial mapping cannot satisfy a later lookup, including after a handler resumes inside the outer operation. No failing group publishes a ready result. Previously valid writes and other effects can remain. There is no allocation rewind or automatic restoration of the old graph.

Reserve through the [current reuse manager](BuiltinModules.md#manager-selection-and-field-policy) of the **actual destination owner**, exactly as for `make … in D`. Respect nested manager selections, including `by noreuse`, their cleanup and restoration, and normal direct allocation when no selection is active. Reuse of an existing live target by updating it is distinct from repurposing storage. Overwriting a binding or dropping a session never authorizes retirement. Any explicit retirement must respect allocator pairing, reachability, outstanding loans and the ordinary reuse policy. Whole-owner cleanup and [DBMR publication](Regions.md#dbmr-acquisition-modes) retain their separate obligations.
