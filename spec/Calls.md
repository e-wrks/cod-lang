# Calls, effects and failures

## Callable selection and storage

Resolve a call in the selected module’s interpretation of the callable family. Check the actual operands against the applicable methods, including their types, modes, owners and access. An unresolved or ambiguous selection is an error. A symbolic operator can name an ordinary library family and follows the same selection rules. [Operator families](../design/SymbolicDynamicScope.md#operator-and-intrinsic-overloads)

| Form | What the caller retains |
| --- | --- |
| Function value, `func …` | A selection of callable code. Its holder is lexical. |
| Functor value, `func … in O` | A selected receiver in O and a compatible function call operator. Its holder is lexical. |
| Lexical `action[…]` view | A loan of a selected receiver with a declared invocation signature, checked ceiling and incoming requirements. |
| Backed data field, e.g. `inner:func(A)->B in O` | A same-owner edge to the initialized receiver with its selected function call operator and checked access. Reading it forms a lexical functor view. |
| Typed `action` field | A same-owner receiver edge with the interpretation required to call it. Reading it forms a fresh lexical view. |
| `here` callback | Synchronous access to the specific defining activation, including the live lexical bindings its body uses. |

An ordinary function-value or functor-value holder cannot be embedded in a region, even inside a generic aggregate. Binding a compatible functor into a typed action field preserves the original receiver selection when the lexical holder is later rebound or expires. For a data field declared `inner:func(A)->B in O`, check every initialization and permitted rebind against the function signature, access and actual owner O. A procedure or a general action view that only promises an action fails this check, even with empty checked and incoming sets. Through a typed action field either callable kind can be invoked in an appropriate procedural context. A `here` callback may run or be forwarded only while its defining activation and its borrowed owners are live. [Callable storage](../design/CallableStorageAndHereAccess.md#callable-value-kinds) · [Typed action fields](../design/CallableViewsAndCaptures.md#typed-action-fields) · [Direct lexical access](../design/CallableViewsAndCaptures.md#here-callables-and-direct-lexical-access)

Writing `own func` or `own proc` on any method opts its named ownerless family into forwarding-receiver construction in the selected family view. A bare name can supply the receiver where the required call contract, actual placement and authority are established. Select the compatible method by ordinary overload rules. A renamed import preserves the selection. A lexical variable containing a runtime-selected ownerless function cannot supply this shorthand. [Named callable forwarding](../design/CallableStorageAndHereAccess.md#forwarding-receivers-for-named-callables)

A persisted forwarding receiver identifies its selection by a stable tag derived from the defining package including its declared stable branch, the fully qualified defining name and the semantic kind. The kind distinguishes relevant method interpretations, concrete arguments and call contracts. Reordering declarations or renaming an import preserves identity. A reader must also have compatible layout and behavior for the selected contract. The booter design uses direct stable tags with conflict and compatibility checks. The production toolchain owns the full per-image type table. [Stable tag contract](../design/AheadOfTimeExecutionPreparation.md#stable-tags-for-forwarding-receivers)

## Incoming bindings and checked departures

A symbol has a canonical identity. A scoped installation supplies its active value or procedure for its dynamic extent. Preparing an installation sees the previous bindings. On leaving the scope, restore them. In the pre-2.0 checking model, subtract definitely supplied symbols at each use, then union the outstanding requirements across the visible family in its selected interpretation. A caller carries the remainder. An entry with an unsupplied requirement is invalid. For example, installing `@report_base` around a report call discharges that use, while an independent call outside the scope still needs a supplier. [Family-wide effect requirements](../design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20)

Checked exception ceilings and incoming symbol requirements are independent. A checked departure needs a covering handler or declaration. An unchecked `Error` can still be caught. On a departure, skip the unexecuted normal continuation and perform the applicable cleanup. An owning exception handoff retains its live region until responsibility is transferred or released. The trusted seed can translate valid inputs without performing all soundness checks. The booter and production compiler must enforce the checks for the forms they accept. [Exception obligations](../design/ExceptionControl.md#declared-handling-obligations) · [Exception owners](../design/ExceptionControl.md#exception-object-owners-and-release)
