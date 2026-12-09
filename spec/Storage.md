# Values, types and owners

## Values and member types

A bits value can supply an independent value by bits transfer. A nominal type can distinguish values with the same underlying representation. A family such as `deque[T]` has concrete member types such as `deque[UInt64]`. Each object constructed with that type is an instance. For a mode-aware family the element mode also contributes to member identity. The declared parameter order and defaults determine the member reached through a type application. [Type families and member types](../design/DomainLanguageDesign.md#type-families-and-member-types) · [Numeric domains](../design/ScalarUnitsAndIndexTypes.md)

For `enum E:B`, the declared members are values of E with integer backing B. A member supplies its code in a by-value B context. Converting an integer to E requires exact membership. In an expression, resolve an ordinary lexical binding first. If there is none, a single independently established expected enum type can supply the member, including in a return or the result arm of a `case`. An ambiguous ordinary lookup is an error. The expected result type and the subject type of a case have independent roles. [Expected enum members](Source.md#expected-enum-members)

## Numeric conversions

Implicit numeric widening requires every source value to be exactly representable at the destination. For the six representations in the initial quantity contract, identity conversions and the following additional destinations are admitted.

| Source | Lossless destinations |
| --- | --- |
| UInt8 | UInt32, UInt64, Int64, Float32, Float64 |
| UInt32 | UInt64, Int64, Float64 |
| Float32 | Float64 |
| Int64, UInt64, Float64 | none |

A quantity retains its unit during representation widening. A mutable reference target cannot be widened. Exact applicable methods take precedence, followed by a unique most-specific applicable signature. For an explicit conversion of a typed value to an integer, require a finite integral value within range or raise `InexactError`. Explicit conversion to a floating type rounds the mathematical value directly to that type. A written numeral is covered by [literal typing](Source.md#numeric-inference-and-text-literals).

## Binding, access and placement

A `ref` must bind a target. A `ptr` can be null and retains its declared owner and access when null. A binding qualifier governs rebinding, and a target qualifier governs writing through the selection.

| Reference declaration | Rebind this slot | Write through the resulting view |
| --- | --- | --- |
| `ptr p:T` / `ref p:T` | Allowed by owner/type/nullability constraints | Allowed by target access |
| `const ptr p:T` / `const ref p:T` | Forbidden | Allowed by target access |
| `ptr p:const T` / `ref p:const T` | Allowed by the underlying slot contract | Forbidden |
| `const ptr p:const T` / `const ref p:const T` | Forbidden | Forbidden |

A repeated owner variable denotes the same actual owner at that call. Two distinct owner variables may identify the same owner. Binding with `=` selects a target. Value or graph transfer with `<-` follows the transfer contract of the destination, including a selected library overload. Forwarding a loan preserves the target, access and lifetime. [Binding and target qualifiers](../design/RegionalOwnership.md#independent-binding-and-target-qualifiers) · [Transfer terminology](../design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)

### Stored fields

| Field | Representation and access |
| --- | --- |
| `count:UInt64`, `val count:UInt64` | The containing instance stores the bits directly. The payload has its own initialization and write permissions. |
| `ref shared:UInt64` | Required binding to a target in the same actual owner. Reading the target also requires its payload to be initialized. |
| `ptr next:Node` | Nullable binding under the same owner. Dereference requires a presence proof or an admitted checked null path. |
| `name:String` | Required same-owner immutable text. See [immutable text](libraries/String.md#immutable-text). |
| Typed `action` or receiver-bound `func` field | Same-owner receiver edge and checked callable interpretation. See [callable selection and storage](Calls.md#callable-selection-and-storage). |

### Owner-qualified construction

Either a writable target input or an independently declared ref, ptr or action receiver result can support an allocation-capable owner declaration. The caller must supply authority in that actual owner. An owner appearing only in an action’s future invocation signature supplies no placement for the receiver itself.

| Contract for an independently established O | Admissible owner declaration | Construction through O |
| --- | --- | --- |
| A writable-target parameter in O | `owner O` or `const owner O` | Permitted through `owner O` with caller-supplied authority. |
| Readonly inputs and a declared ref, ptr or action receiver result in O | `owner O` or `const owner O` | Permitted through `owner O` with caller-supplied authority, including for a readonly result. |
| Readonly inputs and no returned target or action receiver in O | `const owner O` | Rejected. |

A typed null pointer retains its owner and target qualifier for this check. An `owner O` declaration permits allocation with caller-supplied authority. A `const owner O` declaration forbids allocation even when the caller holds that authority. Readonly access through either declaration still permits independently authorized aliases.

## Relocation and publication

An ordinary stored regional edge identifies a target within the same actual owner. Backing growth preserves target identity without rewriting those edges. A later access must find the object through the owner’s current backing. A loan has only its original lifetime. A new backing address cannot extend it. For example, a retained action selecting a report still reads that same report after a desk move, even if another field has since been rebound to a different report. [Backing growth and replacement](../design/RegionalAndLexicalStorageRefactor.md#backing-growth-object-movement-and-owner-replacement)

Construction publishes the new object only after its required initialization succeeds. Apply the operation’s ordering rules to determine which operands have already been evaluated at a failure. For a collection that allocates through a placement-selected reuse manager, growth obtains and retires eligible storage through that instance, respecting outstanding loans. Publishing a new disk-backed managed region (DBMR) also requires the separate persistent publication protocol. [Construction](../design/ConstructionAndAcquisition.md) · [Reuse managers](../design/ReuseImplementationPlan.md) · [DBMR publication](../design/ConstructionAndAcquisition.md#publishing-a-newly-created-dbmr)

## Region construction options

Intrinsic `make region` accepts the following optional labels, written `expression -> label`. Omission of the argument list and `()` both use the defaults.

| Optional label | Meaning | When omitted |
| --- | --- | --- |
| `capacity_hint` | A `UInt64` byte estimate for the initial virtual reservation and any OS-supported commitment hint. | The backend chooses an initial reservation that covers the actual allocation. |
| `ptr_bits` | Integer width of unsigned base-relative graph pointers. Supported values are 32 and 64. | Create a 32-bit graph. |
| `max_backing_size` | A `UInt64` hard ceiling in bytes on the **total logical backing**, including magic, header, alignment, root and data. | The selected pointer format, host representation and backing availability bound growth. |
| `publish_hint` | A path whose parent selects the publication filesystem for a private DBMR builder. The final name is chosen by `publish`. | The constructor selects private RAM backing. |

Evaluate options once in written order. Unknown or repeated labels reject. An unsupported pointer width fails before later options, acquisition or root initialization. Apply the smaller of the hard maximum and the format limit to the entire logical backing. After acquisition, initialize roots in written order and publish only after required initialization and cleanup succeed.
