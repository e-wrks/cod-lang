# Values, types and owners

## Values and member types

A bits value can supply an independent value by bits transfer. A nominal type can distinguish values with the same underlying representation. A family such as `deque[T]` has concrete member types such as `deque[UInt64]`. Each object constructed with that type is an instance. For a mode-aware family the element mode also contributes to member identity. The declared parameter order and defaults determine the member reached through a type application. [Type families and member types](#type-family-specializations-and-callable-kind) · [Numeric domains](#units-and-nominal-scalar-domains)

The [type name rule](Source.md#type-names) applies equally to a nominal declaration, a transparent synonym and the parameters that name types in a family. For example, reject `data ref { n:UInt64 }`, `type const = UInt64` and `data Box[ptr] { value:ptr }`. The same [reservation](Source.md#reserved-words) excludes a field named `ref`. Write `data Box[T] { value:T }`.

A nominal type carries its [defining UUID](Modules.md#declaration-identities). A transparent synonym and a renamed selection retain it. A [brand](#nominal-and-opaque-brands) introduces its own identity. For a member type, the family UUID and the ordered canonical arguments, including any element modes, determine which member identity to use. Repeated applications through different aliases agree.

For `enum E:B`, the declared members are values of E with integer backing B. A member supplies its code in a by-value B context. Converting an integer to E requires exact membership. In an expression, resolve an ordinary lexical binding first. If there is none, a single independently established expected enum type can supply the member, including in a return or the result arm of a `case`. An ambiguous ordinary lookup is an error. The expected result type and the subject type of a case have independent roles. [Expected enum members](Source.md#expected-enum-members)

Where a consumer depends on the physical representation of a concrete member type across builds, carry its [layout checksum](Regions.md#layout-checksums) separately. Changing the fields of a `data` declaration can change that checksum while preserving its [defining key](Modules.md#stable-uuid-derivation).

### Type family specializations and callable kind

The defining module can give disjoint groups of member types different fields, constructors and methods by writing narrower `data` heads. The full head contributes declarations common to every member. Overlapping narrower heads are an error at declaration. An import or rename preserves the defining family and its argument meanings.

| Family parameter | Particular member | What the argument identifies |
| --- | --- | --- |
| An element-mode parameter such as `(val \| ref \| ptr) E` | `ReadingColumn[ptr Reading]` | The element mode together with the element type. An unqualified concrete element type uses its existing value-mode default. |
| A callable-kind parameter `(func \| proc) K` | `(·)[func, A, B, C]` once A, B and C are concrete | One compile-time kind, written `func` or `proc`. A narrower head matches that argument exactly. |

[`functor`](Source.md#owned-callable-declarations) classifies a declaration. Its invocation contributes `func` or `proc` where a callable kind is required. Reject `functor` as an actual for K.

A generic use can forward the bound K in the corresponding argument position. The callable kind contributes to canonical member identity, including across compilation and import aliases. Member selection needs no per-instance kind field. Each member’s actual owner and authority to allocate in it are established separately. The author declares the fields and call methods of each specialization. The kind of the selected member is independent of whether its constructor method is written as a function or a procedure. [Ordinary monad composition](libraries/Monad.md#function-and-procedure-layouts-of-composition)

### Member type inference in make by ctor

For ordinary fixed-layout construction written `make Family(args) in O`, determine the concrete member before reserving storage. The following rules also apply to a user-defined family.

1. Honor written type arguments and existing defaults. If these already determine a concrete member, select its constructor by ordinary overload resolution. Failure to find an applicable constructor in that member is an error. In particular, `ReportField[Reading]` still means `ReportField[val Reading]` for a family with a value-mode default.
2. When the member is undetermined, match the written operands against the parameter contracts of the visible constructors for the named family or selected data constructor. Carry each candidate’s type, mode, callable-kind and owner constraints separately. The winning parameter signature under ordinary applicability and specificity must determine one concrete member. A common constructor whose operands leave a family argument undetermined cannot infer that argument. Constructor bodies and runtime choices provide no evidence for this step.
3. Check the receiving declaration against the selected result. Its requested type or callable view cannot rank candidates, supply a missing member argument or resolve a tie. With no applicable candidate, an undetermined member, or an ambiguity, diagnose the construction at `make`. For competing concrete members, identify their explicit type applications so the caller can choose one. Aliases retain the ordinary diagnostic spelling and canonical identity rules.

Static selection evaluates no operand. Once placement and the member are established, reserve the target in its actual owner. Reservation failure skips every operand. After a successful reservation, prepare operands once from left to right and enter the selected constructor. An operand failure skips later operands and constructor entry. Publish only on successful initialization and required cleanup. The rule concerns parentheses in **make by ctor**. Braces in **make by init** and `init` on an already reserved target keep their existing member and initialization rules. [Constructor examples](../design/ConstructionAndAcquisition.md#make-by-ctor-and-make-by-init)

## Numeric conversions

Implicit numeric widening requires every source value to be exactly representable at the destination. For the six representations in the initial quantity contract, identity conversions and the following additional destinations are admitted.

| Source | Lossless destinations |
| --- | --- |
| UInt8 | UInt32, UInt64, Int64, Float32, Float64 |
| UInt32 | UInt64, Int64, Float64 |
| Float32 | Float64 |
| Int64, UInt64, Float64 | none |

A quantity retains its unit during representation widening. A mutable reference target cannot be widened. Exact applicable methods take precedence, followed by a unique most-specific applicable signature. For an explicit conversion of a typed value to an integer, require a finite integral value within range or raise `InexactError`. Explicit conversion to a floating type rounds the mathematical value directly to that type. A written numeral is covered by [literal typing](Source.md#numeric-inference-and-text-literals).

## Rune scalar values

For an operand `r` of type `Rune`, `r:UInt32` returns its Unicode scalar value as an independent `UInt32`. Evaluate the operand once. Reading through a valid readonly loan gives the same result as reading a value. Transparent type synonyms denote the same conversion. All Rune values fit exactly, so the conversion itself cannot fail.

For example, `("\0":Rune):UInt32` is 0, `("界":Rune):UInt32` is 30028 and `("🚀":Rune):UInt32` is 128640. [Rune literals](Source.md#numeric-inference-and-text-literals) denote decoded scalars regardless of their UTF-8 width.

This conversion is explicit and one-way. `Rune` has no numeric promotion rank. Passing a Rune to a `UInt32` parameter requires the conversion. Mixed numeric arithmetic, an intrinsic `<` on two Runes and an integer-to-Rune conversion do not follow from this rule. [Rune comparison](libraries/Ordering.md#natural-and-cross-type-order)

## Binding, access and placement

A `ref` must bind a target. A `ptr` can be null and retains its declared owner and access when null. A binding qualifier governs rebinding, and a target qualifier governs writing through the selection.

| Reference declaration | Rebind this slot | Write through the resulting view |
| --- | --- | --- |
| `ptr p:T` / `ref p:T` | Allowed by owner/type/nullability constraints | Allowed by target access |
| `const ptr p:T` / `const ref p:T` | Forbidden | Allowed by target access |
| `ptr p:const T` / `ref p:const T` | Allowed by the underlying slot contract | Forbidden |
| `const ptr p:const T` / `const ref p:const T` | Forbidden | Forbidden |

A repeated owner variable denotes the same actual owner at that call. Two distinct owner variables may identify the same owner. Binding with `=` selects a target. Value or graph transfer with `<-` follows the transfer contract of the destination, including a selected library overload. Forwarding a loan preserves the target, access and lifetime. [Transfer terminology](#payload-transfer-and-place-selection)

When receiving a [bounded existential result](ResultsAndCleanup.md#bounded-existential-owners), a fresh owner name binds one actual owner. The [owner set](../docs/Glossary.md#existential-owner-binder) limits which owner the producer can deliver. An [owner-name test](ResultsAndCleanup.md#receiving-and-testing-an-owner) can prove that two delivered loans meet a shared owner requirement. A [reference identity test](Source.md#reference-identity) requires that proof before comparing the targets.

### Declared place aliases

```text
[const] [val | ref | ptr] var name [: [const] Type] [in O] -> place
```

Select an existing variable, field or addressable array element once. The alias denotes that slot for its permitted lifetime, including through relocation. Infer the kind from the final place. An explicit kind must agree, even for a currently non-null `ptr`. An optional type checks the view without conversion. Write `:const` to restrict target access without spelling the type. A leading `const` restricts writes to the slot. An owner annotation checks the slot's actual owner. No alias grants stronger access, allocation authority or a longer lifetime.

A whole-region holder, a dynamic binding itself, a temporary or a non-addressable element cannot supply this form. A field reached through a dynamic binding can. For example, the parser's cut counter is a writable `UInt64` field reached through a borrowed session.

```cod
var cuts -> @active.run.cuts
cuts <-:+ 1
```

Here `val var` would agree and `ref var` would fail. The [augmented transfer](Source.md#symbolic-tokens-and-operations) uses the selected arithmetic operation. The right parameter of built-in `UInt64` addition gives `1` its [integer context](Source.md#numeric-inference-and-text-literals). No numeric default directive is needed. Preserve ordinary overload resolution, including ambiguity. [Slot and target examples](../design/CallableViewsAndCaptures.md#declared-place-aliases)

### Stored fields

| Field | Representation and access |
| --- | --- |
| `count:UInt64`, `val count:UInt64` | The containing instance stores the bits directly. The payload has its own initialization and write permissions. |
| `ref shared:UInt64` | Required binding to a target in the same actual owner. Reading the target also requires its payload to be initialized. |
| `ptr next:Node` | Nullable binding under the same owner. Dereference requires a presence proof or an admitted checked null path. |
| `region tree:const Module` | Required borrow of an immutable [immediate child](#borrowed-region-fields) of the field's region. |
| `name:String`, `code:B` for a [String-backed brand](#string-backed-brands) | Required same-owner immutable text with the declared type. See [immutable text](libraries/String.md#immutable-text). |
| Typed `action` or receiver-bound `func` field | Same-owner receiver edge and checked callable interpretation. See [callable selection and storage](Calls.md#callable-selection-and-storage). |

### Borrowed region fields

A structural root, a product field or a field of a sum alternative can hold a [nested region](Regions.md#nested-regions) by borrow. Declare `region tree:const Module`. An explicit `in O` requires O to be the actual region containing the slot. Omission infers that region. A leading `const` fixes the slot independently of the mandatory readonly target. The field is non-bits. It can participate in a DCG, including in a generic instance, only under these same placement and access rules.

Initialize the slot with `=` on every path establishing its containing object or active alternative. A writable slot may later select another compatible immediate child of that same container. Neither operation copies the child. Reject absence, an independently owned region, a child of a different parent and a deeper descendant reached through another child. A lexical loan can still designate a descendant by following each intervening selection.

Reading a slot selects the child at that use. A retained borrow survives rebinding of the slot. In `region m:const Module in pkg = entry.tree`, `in pkg` checks containment. Use `in m` for a reference to storage inside m. A borrowed region result exposing a child must preserve the same containment and lifetime evidence through return and cleanup. Reject a result if the outermost region ends before delivery. Check every later use against that region's continued lifetime and access.

An `own region` variable occupies lexical storage. Only intrinsic ownership carriers can hold release responsibility. Reject an owning field in user data, including through a nested product, sum or generic argument. A borrowed region field carries no release responsibility. Its extent cannot be offered to a reuse manager on rebinding or retirement of the containing object.

### Lexical records

A `view` declaration gives a nominal type to a fixed-size group of lexical variable slots. For example, a string iterator can keep the selected text and the byte offset of its next scalar together.

```cod
view RuneIter[owner O] {
    const ref source:const String in O,
    val utf8_offset:UInt64,
}

func (const String in O).iter() -> RuneIter[O] ∀[const owner O] {
    return { self -> source, 0:UInt64 -> utf8_offset }
}
```

Declare components by unique name in a comma-separated list. The component forms are `val name:T` for a fixed-size bits payload and `ref name:T in O` or `ptr name:T in O` for a lexical target binding. Ordinary binding and target qualifiers apply. In the example the first `const` fixes the selection of `source`, the second permits only reading the text, and `utf8_offset` remains writable. A nullable binding preserves its owner and access even when absent.

**Owner roles.** Declare ordinary type parameters and borrowed owner roles in the view head, for example `view Cursor[C, owner O]` with a `const ref source:const C in O` component. Check the component contracts for each concrete member. In a type use, supply an in-scope owner name in each owner-role position, in declaration order, as in `Cursor[String, T]`. For example, a view declared with `[owner L, owner R]` may be applied as `[T, S]` for two independently borrowed sources, or as `[T, T]` if both are in T. Each component with the same role must select the same actual owner. A signature such as `-> RuneIter[O] ∀[const owner O]` carries its source owner's identity through the call. The owner argument provides neither placement for the record nor authority to allocate in the source. Actual owner equality is a loan check at the use. Renaming a role or calling with a different live owner does not declare a new nominal family or select an overload by owner identity.

**Named reception.** Write `view it := producer()` to introduce a fresh lexical record from an independently established nominal view result. The optional annotation in `view it:RuneIter[O] := producer()` checks the complete type and owner bindings. Evaluate the producer once, with the new name outside its scope. Publish the name only after successful result delivery. A structural result with matching labels, or a distinct view declaration with the same components, cannot initialize this binding implicitly. [Labelled delivery and forwarding](ResultsAndCleanup.md#lexical-record-results)

**Passing and updating.** A formal `view it:RuneIter[O]` borrows the caller's writable lexical record for the invocation. A formal `view it:const RuneIter[O]` accepts readonly access. A named dotted method on a view borrows its receiver by the same rule, with a `const` receiver for readonly access. Thus `it.advance()` can update the caller's `it.utf8_offset` and a subsequent call sees the updated offset. Through a readonly record path both slot updates and writes through derived loans reject. Through a writable path the component's own qualifiers still apply. A borrowed formal or receiver cannot escape its actual record's lifetime. Generic callables can borrow a view under an independently bound type parameter subject to the same checks. [Named dotted calls](Calls.md#named-dotted-calls)

A [view symbol](Calls.md#borrowing-a-lexical-record) borrows the same slots for a dynamic scope. If two paths borrow one record, an update to a bits slot or a permitted rebinding of a reference or pointer slot through either path is visible on the next read through both. A loan already extracted from the slot retains its earlier selection.

**Storage and lifetime.** Each live reference or pointer binding retains its selected target or absence, its actual owner and its permitted access. Rebinding the original source variable leaves the selection intact. Access after a backing move resolves the same target through the owner's current backing. An extracted loan remains bounded by its target's lifetime and the access path that supplied it. A loan of a component *slot* is also bounded by the record's lifetime. Reject use after any required lifetime ends.

The record uses fixed-size lexical slots. Its construction, reception and scope exit require no backing reservation, reuse-manager call or retirement. Registers, stack slots and direct delivery into the caller's slots are permitted. The record requires no contiguous object address. Operations performed by a component initializer or iterator method retain their own allocation and failure behavior. Whole-record `make`, placement `in O`, bits transfer and implicit copying of an existing record are unavailable. To duplicate a position, explicitly deliver new components. To share the position for a call, pass the record to a view formal.

A region cannot store a lexical record or a loan of its slots. The restriction also excludes persisting the record in a DBMR or transporting it inside a region sent over a channel. Apply the restriction through fields, sum arms, array cells and concrete generic members, including a wrapper around a wrapper. It holds even if every source loan points into that same region or a particular arm is inactive. A separately extracted referent may be bound into an ordinary regional field when the field's own owner, access and lifetime checks succeed. [Stored fields](#stored-fields) · [Iterator examples](../design/Utf8Strings.md#two-independent-text-cursors)

### Results admitted by the view kind

A [`view A` binder](Source.md#view-and-argument-contract-binders) ranges over independently admissible result contracts that can be received losslessly into a fixed group of lexical slots. Preserve the original mode, nominal identity, owner relationships, access and lifetime of each component. In particular, `UInt64` stays a scalar and a labelled singleton retains its label. The kind supplies no implicit conversion between nominal records or from a structural result to a nominal record.

An anonymous lexical record gives names to the freshly received slots of a structural result. Preserve its label-to-contract mapping. A nested lexical record retains its logical component paths and any nominal boundaries. For example, a component `view hit:Hit[N]` exposes `a.hit.saved` and `a.hit.root`. An implementation may flatten the slots while retaining these distinctions. Stop at a reference or pointer binding. Its target stays in its actual owner. An action component such as `action quote:[-> UInt64] with Pricing in G` preserves the complete selection, including its borrowed dependencies.

The record needs no contiguous address. It cannot be placed in a region, implicitly duplicated or expanded into several arguments by layout. An existing record passed to a view formal remains a synchronous borrow. A newly constructed non-bits result still needs a legal destination for that construction. This kind supplies no general object copying, ownership transfer or new placement permission. [Slot initialization](ResultsAndCleanup.md#reception-under-a-view-binder) · [Lifetime example](../design/ActionReceiverConstraints.md#which-loan-survives-the-bind)

### Owner-qualified construction

`make T in here` selects the current full lexical owner. In an operation declaring [`owner there`](Calls.md#forwarded-lexical-placement), `make T in there` selects that invocation's bound lexical owner. Both are explicit placements. Check each against any independently required owner. A caller-scope result with a contract that already specifies the immediate caller continues to use that scope unless the signature explicitly declares the forwarding role.

Either a writable target input or an independently declared ref, ptr or action receiver result can support an allocation-capable owner declaration. The caller must supply authority in that actual owner. An owner appearing only in an action’s future invocation signature supplies no placement for the receiver itself.

| Contract for an independently established O | Admissible owner declaration | Construction through O |
| --- | --- | --- |
| A writable target input in O, including a qualifying view component | `owner O` or `const owner O` | Permitted through `owner O` with caller-supplied authority. |
| Readonly inputs and a declared ref, ptr or action receiver result in O | `owner O` or `const owner O` | Permitted through `owner O` with caller-supplied authority, including for a readonly result. |
| Readonly inputs and no returned target or action receiver in O | `const owner O` | Rejected. |

For a view formal, view receiver or [view symbol](Calls.md#borrowing-a-lexical-record), check each owner role separately. A `ref` or `ptr` component in O qualifies when the record path and the component's target both permit writing. A fixed binding such as `const ref run:ParseSession in P` qualifies for P through a writable record. A bits slot, a readonly target or a readonly record path cannot qualify. The caller or installer must supply the requested authority in the actual owner. An `owner P` grant leaves a separate `const owner S` role nonallocating even if both roles denote the same actual owner.

A typed null pointer retains its owner and target qualifier for this check. An `owner O` declaration permits allocation with caller-supplied authority. A `const owner O` declaration forbids allocation even when the caller holds that authority. Readonly access through either declaration still permits independently authorized aliases. A [short readonly instance head](Calls.md#short-and-explicit-instance-receivers) gives the unnamed receiver role the permissions of `const owner O`.

### Read-only singleton results

For a [type T declared by `functor`](Calls.md#owned-callables), [`make ℩ T in O`](Source.md#singleton-construction) returns `ref const T in O`. All successful requests for the same declared type in the same live actual owner select one target. This includes requests at different sites, through aliases and through bare operands. Distinct declarations or distinct actual owners have distinct targets.

A direct invocation makes no singleton request. Check allocation authority on every request, including reuse. The first successful request establishes a fully initialized receiver. A failure publishes no partial receiver. Every caller gets [read-only target access](https://github.com/e-wrks/cod-lang/issues/77#issuecomment-7874118145), including the first. No caller acquires a writable path by rebinding, passing or returning the reference.

An owner can be a region or a full lexical scope. Recursive activations have distinct `here` owners. Requests through [`in there`](Calls.md#forwarded-lexical-placement) select the same target when they refer to the same caller owner and type. A loan cannot extend the owner's lifetime.

The [target qualifier](#binding-access-and-placement) is mandatory. A caller can use `ref r:const T in O` for a rebindable slot or `const ref r:const T in O` for a fixed one. Reject `const ref r:T in O` because it would allow writes through r. A read-only receiver can still invoke its `const proc` under the required dynamic bindings.

Ordinary `make T in O {}` constructs a separate instance. A singleton request never selects such an instance. Preserve the singleton's target identity across backing movement. The [storage representation](../design/CallableStorageAndHereAccess.md#sharing-a-stateless-receiver) remains open.

## Relocation and publication

An ordinary stored regional edge identifies a target within the same actual owner. Backing growth preserves target identity without rewriting those edges. A later access must find the object through the owner’s current backing. A loan has only its original lifetime. A new backing address cannot extend it. For example, a retained action selecting a report still reads that same report after a desk move, even if another field has since been rebound to a different report. [Backing growth and replacement](Regions.md#graph-edges-and-backing-movement)

Construction publishes the new object only after its required initialization succeeds. Apply the operation’s ordering rules to determine which operands have already been evaluated at a failure. For a collection that allocates through a placement-selected reuse manager, growth obtains and retires eligible storage through that instance, respecting outstanding loans. Publishing a new disk-backed memory region (DBMR) also requires the separate persistent publication protocol. [Construction](#member-type-inference-in-make-by-ctor) · [Reuse managers](BuiltinModules.md#manager-selection-and-field-policy) · [DBMR publication](Regions.md#publishing-a-private-graph)

## Region construction options

Intrinsic `make region` accepts the following optional labels, written `expression -> label`. Omission of the argument list and `()` both use the defaults.

| Optional label | Meaning | When omitted |
| --- | --- | --- |
| `capacity_hint` | A `UInt64` byte estimate for the initial virtual reservation and any OS-supported commitment hint. | The backend chooses an initial reservation that covers the actual allocation. |
| `ptr_bits` | Integer width of unsigned base-relative graph pointers. Supported values are 32 and 64. | Create a 32-bit graph. |
| `max_backing_size` | A `UInt64` hard ceiling in bytes on the **total logical backing**, including magic, header, alignment, root and data. | The selected pointer format, host representation and backing availability bound growth. |
| `publish_hint` | A path whose parent selects the publication filesystem for a private DBMR builder. The final name is chosen by `publish`. | The constructor selects private RAM backing. |

Evaluate options once in written order. Unknown or repeated labels reject. An unsupported pointer width fails before later options, acquisition or root initialization. Apply the smaller of the hard maximum and the format limit to the entire logical backing. After acquisition, initialize roots in written order and publish only after required initialization and cleanup succeed.

## Units and nominal scalar domains

A named unit has a compile-time identity independent of a numeric representation. A unit alias preserves identity. A quantity combines a representation with its unit, and `scalar` extracts that representation. Whole-type lossless widening can preserve the unit. An independently declared strict numeric brand remains distinct even when its backing width matches another brand. A literal for a branded index requires its explicit brand. Operations on differently branded values need an applicable declared relation.

| Parameter annotation | Meaning |
| --- | --- |
| `amount:f64(m)` | Require the `m` identity; permit lossless representation widening but no implicit unit conversion. |
| `amount:f64(m*)` | Permit automatic conversion to `m` using the selected pure conversion functions. |
| `amount:f64(m* <- cm <- mm)` | Permit conversion to `m`; a direct conversion wins, otherwise use the declared indirect route `mm → cm → m` when it connects the supplied unit to `m`. |

An exact unit match needs no conversion. Where the parameter admits conversion, prefer a direct applicable conversion, then the declared connected itinerary, then a compile-time search for a unique path. If several routes remain, report the selected route and its alternatives. A compiler option may promote this warning to an error. Conversion and its ordinary numeric effects complete before the next argument. General compound-unit algebra and the fixed-width fraction representation have separate design work.

## Nominal and opaque brands

Both `=:` forms declare a fresh concrete type B with the representation of T. Both accept an intrinsic numeric type or the builtin immutable `String`. The nominal form also accepts a [bits product](#nominal-brands-of-bits-products). Resolve transparent synonyms before checking eligibility. A brand preserves the backing's storage, access, lifetime and placement rules.

| Declaration | Identity | Behavior supplied by T |
| --- | --- | --- |
| `type B = T` | A transparent synonym denotes T itself. | Use T directly. |
| `type B =: T` | A **nominal brand** distinct from T. | Derive visible abstract conformances, type-owned methods and knowhow implementations. A numeric backing supplies the arithmetic below. A bits product supplies its public fields, constructors and patterns. |
| `data B =: T` | An **opaque brand** distinct from T. | None. The author can declare conformances, members and operations explicitly. |

A brand introduces neither a subtype relation to T nor a storage parent. Passing B to a parameter of type T requires an explicit conversion. Two brands with the same backing remain distinct in overload resolution, type literals and type family applications. To change domains explicitly, go through the backing, as in `(row:UInt32):DispatchRow`. An ordinary free overload on T supplies no overload on B. See [brand methods](Calls.md#methods-of-a-nominal-brand), [knowhow implementations](Calls.md#deriving-knowhow-for-a-nominal-brand) and [visibility](Modules.md#brand-visibility).

### Nominal brands of bits products

```cod
using "uuid"
type TypeId =: UUID
type SymbolId =: UUID

func first_word(id:TypeId) -> UInt64 { return id.high }
```

For `type B =: T`, T can be a concrete product satisfying the [bits predicate](#bits-payloads). B is itself bits. Check the entire representation after substitution, including inherited and private fields. For example, `data Pair[E] { left:E, right:E }` admits `type Ends =: Pair[UInt64]`. Reject `Pair[String]`, a product with a stored loan and a product with implicit cleanup as backings.

A finite inline product can contain a bits sum. A sum itself, even a bits sum, is ineligible. The product rule supplies no additional scalar, enum, lexical record or brand backings. It does not extend `data B =: T`.

* **Fields and patterns.** Expose the public fields of T through B. Preserve each field's identity, declared type, access and initialization requirements, including shadowing. A writable B permits writes to its writable fields. A fixed field or readonly target retains its restriction. A product pattern admitted on T can match the corresponding fields on B under B's name and the same reception rules. Check the subject against B. Matching a field of sum type uses that field's own alternatives.
* **Construction.** Use B as the destination type for the [public constructors of T](Calls.md#methods-of-a-nominal-brand). Apply the same eligibility and completion checks to [make by init and make by ctor](#nominal-declarations-and-construction), including embedded parent initialization. A private initializer cannot be bypassed by branding. In the example, `make TypeId(7 -> low, 3 -> high)` constructs a TypeId with high word 3 and low word 7 using the [UUID constructor](libraries/UUID.md#public-module).
* **Conversion.** For a valid initialized value of the exact backing type, `value:B` supplies an independent B. For a B, `value:T` supplies an independent T. Read the operand once under the ordinary access rules. Preserve the typed payload, including any active sum alternative. Invoke no constructor. Padding and inactive storage carry no value. The conversion supplies no writable alias, reinterpretation of a reference or container, or new allocation authority.

Given `raw:UUID` and `sym:SymbolId`, both `first_word(raw:TypeId)` and `first_word((sym:UUID):TypeId)` pass a TypeId. Reject `first_word(sym)` and `sym:TypeId`. A [TypeId pattern](Source.md#case-heads-and-control) cannot receive a SymbolId by layout. The result of `id:UUID` is independent of later changes to `id.high`. Branding supplies no extra validity test on the two words. A consumer relying on a persisted representation checks the [layout](Regions.md#layout-checksums) separately from the brand identity.

### Numeric brands

A **numeric brand** is a nominal brand with an intrinsic numeric backing. For an already typed operand, conversion between either kind of brand and its exact numeric backing preserves the bits. A numeric brand also admits [explicit numeric conversions](#numeric-conversions) through its representation. A numeral requires its explicit numeric brand, such as `7:SheetRow`. Opaque brands have no numeric literal matching.

For intrinsic arithmetic and comparisons involving one numeric brand and otherwise eligible operands, apply the numeric promotion rules to the representations. A numeric result at the backing type carries the brand and follows the backing's overflow rules. A wider numeric result requires explicit conversion. A comparison returns `bool`. Two distinct brands require an applicable declared operation. The result rule for arithmetic leaves member and knowhow signatures intact. For `type Row =: UInt64`, `row + row` gives a Row and the [Hashable](libraries/Collections.md#hashable-keys) member `row.hash()` gives a UInt64.

<a id="string-backed-opaque-brands"></a>

### String-backed brands

```cod
type CaseInsensitiveString =: String
data SecretText =: String
type BinKey = CaseInsensitiveString
```

Both brands borrow immutable text. `BinKey` denotes the same brand as `CaseInsensitiveString`. The nominal brand can reuse String's visible rendering and traversal capabilities. The author of `SecretText` chooses its capabilities explicitly. The brand name supplies no case policy or check on the spelling. Mutable builders and the `CString` refinement are ineligible backings.

Given a String-backed brand `B` and an initialized String selection `text`, `text:B` lends that target under the nominal type `B`. Given a key of this type, `key:String` lends its original String. Evaluate the operand once. Both conversions preserve the selected target, actual owner, access and lifetime. They allocate no backing, copy no bytes and perform no validation or normalization. A nullable source needs the ordinary presence proof. Rebinding the source slot leaves a completed selection intact. A live selection follows backing movement and cannot escape its owner. In particular, `(text:B):String is text` holds for an unchanged selection.

Require the explicit conversion in either direction. Overload resolution, parameter passing and field binding cannot insert it. A literal can supply the String operand of `"A1":B` under the [literal rules](Source.md#numeric-inference-and-text-literals). To change from B to a different String-backed brand C, write `(key:String):C`. Reject a direct `key:C`. To test for C-string eligibility use `(key:String):CString` with the ordinary [NUL check](libraries/String.md#immutable-text).

The brand is non-bits. Ordinary reference and result loans retain the source owner. A `val` bits transfer or a loan outliving that owner is invalid. A field `code:B` is a required immutable text selection of type B under the same owner rule as `name:String`, including in an active sum alternative. Install a ready same-owner selection with `=`. The conversion supplies no writable place, allocation authority or transfer method. To retain the spelling independently, first construct text in the destination under its own allocation authority, then apply the brand there. [Text construction](libraries/String.md#immutable-text) · [Transfer and binding](#payload-transfer-and-place-selection)

A nominal String brand can derive [`Eq[B]`](libraries/Ordering.md#same-type-equality) from `Eq[String]`. A visible implementation for B can override that equality, for example to fold ASCII case. An opaque brand derives neither equality nor hashing. The key author must ensure that the selected hash agrees, including when the nominal brand inherits that hash. [Hashable keys](libraries/Collections.md#hashable-keys) · [Worked example](../docs/IdiomaticCoD.md#keep-the-first-spelling-of-a-bin-code)

## Payload transfer and place selection

| Operation | Contract retained |
| --- | --- |
| Pure bits payload transfer | Require initialized valid bits and the ordinary destination/type/access rules. It copies no object identity, owner or cleanup responsibility. |
| Reference binding | Retain a selected target/actual owner; do not duplicate the referent. |
| Callable-view construction/capture | Preserve the complete callable environment and its borrowed dependencies. This supplies no generic aggregate-copy operation. |
| Whole-region ownership transfer | Consume/pass release responsibility under the explicit owned contract; regional objects remain the same graph. |
| [Transfer into a borrowed region](Transfer.md#transfer-into-a-borrowed-region) | Construct a compact child from the source roots and return a readonly borrow. The source retains its owner. |
| Graph transfer | A [declared field policy or selected implementation](Transfer.md) governs initialization and mapping in the destination owner. |

A declared place alias denotes an existing slot, with its access and lifetime. Two independent reference bindings can select the same actual target at runtime. A module name alias preserves a declaration identity. Binding with `=` preserves the target, owner and allowed access. A bits write through an existing `ref` with `<-` updates its current target. Replacing an owning binding transfers release responsibility. A graph transfer maps the graph in the destination under the selected policy for sharing and cycles. Copying bytes or relocating backing supplies none of these additional permissions.

### Bits payloads

A concrete product or sum is bits when its finite fixed representation consists recursively of bits fields, alternatives and tags. This also applies after generic substitution. A stored reference, ownership carrier, managed environment or implicit cleanup precludes this classification. For an abstract type require sufficient evidence before using a bits transfer.

For example, [`ByteSpan`](libraries/Parser.md#byte-positions-in-a-revision) has two `ByteOffset` fields, `first` and `past`. After a successful parse, `root.name <- scratch.name` can transfer the initialized span into the writable destination even when the two nodes have different owners. The destination retains the offsets after scratch closes. Interpreting them still needs the corresponding source revision. A span containing a reference would require a separate lifetime and storage check. [Representation and ownership](../design/ConstructionAndAcquisition.md#confirmed-requirements)

For a product with references, distinguish [ordinary field transfers](Transfer.md#ordinary-fields) from [mapping selected edges](Transfer.md#mapping-selected-edges). Availability of `(<-)` does not classify a type as bits. A mapped edge may be rebound without changing the identity of the enclosing destination.

## Nominal declarations and construction

An abstract type can inherit from several abstract parents. A concrete data type can declare conformance explicitly. A [nominal brand](#nominal-and-opaque-brands) can also derive conformance from its backing. Matching fields or methods alone confer no such relation. Type aliases preserve the original identity. A demanded call requires a visible compatible implementation. In a defining head such as `type C <: A, B;` or `data D <: A, B { ... }`, the comma-separated parents publish the author’s precedence for [type-qualified methods](Calls.md#c3-for-type-qualified-calls). A product with both kinds of parent writes `data D extends P <: A, B { ... }`. Only P contributes embedded storage. Combine visible conformances in the [receiving module world](Modules.md#a-type-in-the-receiving-module-world) before resolving type-qualified methods.

| Declaration role | Contract |
| --- | --- |
| Abstract type | Declares a nominal abstraction; its methods are separate declarations that may be distributed across modules. There is no Interface body or directly constructible layout. |
| Lexical record | A nominal group of fixed-size lexical slots. Its reference components have individually declared owners. See [lexical records](#lexical-records). |
| Product data | Declares the fields and constructor of a concrete product. Its instance can be placed in an eligible lexical or regional owner. |
| Sum data | Declares the fixed alternatives and their positional or labeled payloads. The physical tag representation remains open. |
| Intrinsic type | Primitive bits, region ownership and intrinsic owner-bearing outcomes retain their language-defined rules; a user data declaration cannot manufacture those privileges. |

| Ordinary ADT construction | Source form | Who initializes the destination |
| --- | --- | --- |
| **make by ctor** | `make T(args) in r` | Call the selected constructor method with the written arguments. Empty parentheses request a zero-argument ctor. |
| **make by init** | `make T in r { ... }` | The written initializer establishes the fields directly. For a sum, the selected alternative determines whether its payload is positional or labeled. |

| Form | Completion contract |
| --- | --- |
| [`make ℩ T in O`](#read-only-singleton-results) for a stateless owned callable | Establish the singleton on first success and reuse it thereafter. Return a read-only reference. |
| Bare `make DCtor [in o]` for a fieldless sum alternative with zero initializer overloads | Shorthand for make by init with empty braces. Complete the selected alternative. Allocation still requires its ordinary owner capability and may fail. |
| Other bare ordinary `make T [in o]` | Reserve suitably typed storage with a selected owner and a non-null target identity on successful allocation. Satisfy the chosen initialization operation's obligations before readable publication. [Intrinsic transfer](Transfer.md#intrinsic-transfer) can initialize the target without calling a ctor. |
| Make by init, `make T [in o] { ... }` | Reserve and initialize storage, then provide a completed result. An empty block still requests completion and must satisfy the type's initialization requirements. |

For [`init destination(args)`](Source.md#recognizing-an-in-place-construction), select the already reserved or fitted destination once. Initialize it in place under its existing owner and access, with no second allocation for the target. Apply [ordinary argument binding and preparation](Calls.md#argument-binding-and-defaults). For a [fitted scalar or array](../design/ConstructionAndAcquisition.md#initialization-in-reused-storage), successful initialization and required cleanup yield a reference to that target. An abrupt exit supplies no result. Preserve the readiness requirements of [reserved peers](../design/ConstructionAndAcquisition.md#in-place-construction-in-a-ref-group) and of array elements initialized with `raw`.

For [`effect init`](Calls.md#initializing-a-bits-symbol), the declared bits type and new TLS payload supply the type and destination. The block uses the same field initialization places and completion checks as make by init. The parenthesized form calls the constructor in that destination, as in `init a(args)`. The symbol supplies no implicit choice of sum alternative. Neither installation returns a reference to the destination.

A product can declare one direct product storage parent with `extends`. Its acyclic chain contributes fields to the same instance. A borrow through an ancestor retains the actual target, owner and access. Shadowed fields are distinct slots selected through the declared receiver view. A sum has a fixed set of alternatives. A constructor selects one alternative, while a reference to the finished object has the sum type. Successful reservation alone establishes target identity. Reading or publishing requires the applicable initialization obligations. A separately published effect of an argument or initializer survives a subsequent failure.

### Proposed data bodies and method bodies

**Trial for [#71](https://github.com/e-wrks/cod-lang/issues/71).** The preceding declarations and [v0.4.0 examples](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/Storage.md#nominal-declarations-and-construction) are the comparison. Use a data body without `<:` to define the representation of D. Keep any `extends` storage parent there. Use separate `data D <: A { … }` method bodies to declare abstract parents and supply conforming overloads. A method body cannot add storage. The existing head-only relation is the empty contribution control.

Conforming overloads must be written inside a method body. Several bodies may contribute to the same relation. No one body must implement all its requirements. Within a body a short instance method may omit the enclosing receiver name, including the dot. Preserve the [ordinary receiver rules](Calls.md#short-and-explicit-instance-receivers) for access, owner roles and fixed `self`. Accept an explicit receiver when it agrees with the enclosing receiver. An explicit long receiver can still name an owner role. Omitted `export` follows the publication of the enclosing contribution through the type view. Accept an agreeing explicit mark. No shorthand exposes a private type view or grants foreign extension rights.

Preserve the written grouping and source sites in the concrete syntax tree. In the type [DCG](../docs/Glossary.md#dcg), retain the ordered abstract parent identities and the accumulated method families independently. No abstract parent belongs to the representation definition by privilege. A definition of m in any method body for D contributes to [`D.m`](Modules.md#visibility-and-family-identity). Apply [the rules for named instance calls](Calls.md#named-instance-calls) to the completed view. The enclosing parent gives the method no additional identity or priority. Preserve [receiving-world order](Modules.md#a-type-in-the-receiving-module-world) separately from overload resolution.

[Split, shared and conflicting method examples](../design/ActionReceiverConstraints.md#one-representation-several-method-bodies)

### Named library capabilities

A standard API that accepts independently authored types for a named capability declares a nominal abstract type and its required named OO members. The library publishes the access, result, allowed callable kind and effects for each operation. Concrete types may also publish members serving only their own callers.

The head-only declaration `data D <: A;` adds conformance to the abstract type A for an existing concrete type D. Both names must resolve. D keeps its identity and representation. The new relation contributes to the declaring module’s view of D. The original declaration’s parent order remains a constraint on that view. The declaration supplies no method body. A module extending another module’s data type must `import` D. An ordinary `using` selection suffices to name A. See [adapter declarations](../design/DomainLanguageDesign.md#abstract-types-and-data-declarations).

The library defining a standard capability can name a builtin type directly in this declaration and in its member definitions. Check the actual declaration and its contributions in the selected world. A [package replacement](Modules.md#package-replacement) alone grants no extension right. A contribution cannot change an intrinsic contract, and a builtin definition cannot require the contribution.

For example, `data UInt64 <: Hashable;` refers to the builtin integer type. The library publishes the relation and its public members with `export UInt64;`. Selecting that [type view](Modules.md#visibility-and-family-identity) leaves other libraries’ views of the same builtin independently selectable. [Hashable keys](libraries/Collections.md#hashable-keys)

A generic call constrained by the capability needs a visible nominal conformance. It can be declared by the type author, inherited through a declared relation, derived for a nominal brand, or contributed by an authorized adapter in the selected world. On each demanded path check the actual member implementation against its contract. An unused operation requires no eager implementation check. An ordinary direct call to a same-spelled member may succeed even when using the value at the abstract constraint rejects. A dotted call reaching a free fallback cannot satisfy the member obligation.

A selected library can contribute a conformance to a bundled capability for an existing builtin type. Its representation, owner, access and lifetime keep their original meaning. For example, the standard `UInt64` implementations participate in generic rendering with an ordinary scalar argument. The public protocols and their members belong to the library that consumes them. Use `cod/lang` for canonical identities on which language intrinsics depend, such as `Reuse` and `@reuse` in placement and retirement. [Receiver selection](Calls.md#named-dotted-calls) · [Rendering](libraries/String.md#building-and-rendering) · [Storage reuse](BuiltinModules.md#intrinsic-storage-reuse)

## Reference assignment and swap

| Destination access | Source access | Builtin behavior | Result access |
| --- | --- | --- | --- |
| Writable | Writable | Rebind | Writable |
| Writable | Read-only | Reject | — |
| Read-only | Writable | Rebind with restricted access | Read-only |
| Read-only | Read-only | Rebind | Read-only |

| Operation | Builtin requirements | What is preserved |
| --- | --- | --- |
| `<=>` | Two rebindable ordinary pointer bindings, identical types, the same fixed owner, and access valid in both directions. | Target contents, owner/lifetime and each binding's access contract. |
| `<->` | Two writable, definitely initialized storage locations of the same bits type; owners may differ. | Each binding's target and owner. |

Evaluate both destinations of a swap once from left to right. Either swap yields void. A reference swap requires eligible caller slots. Each new binding must satisfy its own fixed owner and target-access contract. A bits swap reads and writes initialized compatible writable payloads. It preserves their reference identities.
