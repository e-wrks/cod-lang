# Values, types and owners

## Values and member types

A bits value can supply an independent value by bits transfer. A nominal type can distinguish values with the same underlying representation. A family such as `deque[T]` has concrete member types such as `deque[UInt64]`. Each object constructed with that type is an instance. For a mode-aware family the element mode also contributes to member identity. The declared parameter order and defaults determine the member reached through a type application. [Type families and member types](../design/DomainLanguageDesign.md#type-families-and-member-types) · [Numeric domains](../design/ScalarUnitsAndIndexTypes.md)

For `enum E:B`, the declared members are values of E with integer backing B. A member supplies its code in a by-value B context. Converting an integer to E requires exact membership. In an expression, resolve an ordinary lexical binding first. If there is none, a single independently established expected enum type can supply the member, including in a return or the result arm of a `case`. An ambiguous ordinary lookup is an error. The expected result type and the subject type of a case have independent roles. [Expected enum members](../design/TypedEnums.md#enum-member-expressions-from-an-expected-type)

## Binding, access and placement

| Form | Contract |
| --- | --- |
| `ref` | A non-null binding to an existing target. |
| `ptr` | A binding that can also be null. It retains its declared owner and target access when null. |
| `x:const T in O` | A readonly target in the actual owner O. Readonly access through this path permits other authorized aliases to exist. |
| `const ref x:T in O` | A fixed binding. Its target has the access declared by T. |
| `where {owner O}` | A fixed actual owner through which the caller must supply allocation authority. |
| `where {const owner O}` | A fixed actual owner through which allocation is forbidden. |

A repeated owner variable denotes the same actual owner at that call. Two distinct owner variables may identify the same owner. Binding with `=` selects a target. Value or graph transfer with `<-` follows the transfer contract of the destination, including a selected library overload. Forwarding a loan preserves the target, access and lifetime. [Binding and target qualifiers](../design/RegionalOwnership.md#independent-binding-and-target-qualifiers) · [Transfer terminology](../design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)

A writable target parameter in O can establish the placement role. Readonly inputs can also identify O when an independently declared result returns a reference, pointer or action receiver in O. Either form can request `owner O`. The caller must hold allocation authority in that very owner. With only readonly inputs and a scalar result, the declaration can use `const owner O` and cannot allocate through it. An owner appearing only in an action’s future invocation signature supplies no placement authority for construction of the action itself. [Owner-qualified construction](../design/RegionalAndLexicalStorageRefactor.md#owner-qualified-construction)

## Relocation and publication

An ordinary stored regional edge identifies a target within the same actual owner. Backing growth preserves target identity without rewriting those edges. A later access must find the object through the owner’s current backing. A loan has only its original lifetime. A new backing address cannot extend it. For example, a retained action selecting a report still reads that same report after a desk move, even if another field has since been rebound to a different report. [Backing growth and replacement](../design/RegionalAndLexicalStorageRefactor.md#backing-growth-object-movement-and-owner-replacement)

Construction publishes the new object only after its required initialization succeeds. Apply the operation’s ordering rules to determine which operands have already been evaluated at a failure. For a collection that allocates through a placement-selected reuse manager, growth obtains and retires eligible storage through that instance, respecting outstanding loans. Publishing a new disk-backed managed region (DBMR) also requires the separate persistent publication protocol. [Construction](../design/ConstructionAndAcquisition.md) · [Reuse managers](../design/ReuseImplementationPlan.md) · [DBMR publication](../design/ConstructionAndAcquisition.md#publishing-a-newly-created-dbmr)
