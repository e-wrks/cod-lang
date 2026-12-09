# Monad

The `monad` library provides ordinary CoD receivers, factories and call methods for composing work in a common lexical or regional owner. A shipment can retain a booking and a reporting action, then invoke the workflow after the factory returns. Source selects the operator families directly.

```cod
using "monad" { (·), (<$>), (>>=) }

proc shelve_with(mapper:func(ReportId)->ArchiveShelf in O,
                 action report:[BookingOutcome -> ReportId] from (@report_base, @print) in O)
    -> action[BookingOutcome -> ArchiveShelf] from (@report_base, @print) in O
    where {owner O} {
    return mapper <$> report
}
```

The domain types and symbols in this excerpt are supplied by the shipment application. The mapper and the reporting action must select live compatible receivers in the same actual O. The call to the factory requires authority to allocate there. A missing authority or a foreign receiver is an error. Reserving the result can fail. A failed reservation leaves the result unpublished and skips field initialization. Each successful field binding retains its prepared receiver and call interpretation. A later backing move, reassignment or expiry of the supplying lexical holder preserves the selection. [Mapping a report action](../../design/CallableViewsAndCaptures.md#mapping-a-report-action) · [Factory result owner](../Storage.md#binding-access-and-placement)

| Operation | Behavior when the result is called |
| --- | --- |
| `g · f` | Call `f(x)`, then pass its normal result to `g`. Two compatible receiver-bound functions produce a member with a `func` call method. Two unary action operands produce a member with a `proc` call method. |
| `mapper <$> source` | Call the source with its declared arguments, then call the bound mapping function with the normal result. If the mapper returns an action, deliver that action as the result. |
| `p >>= k` | Invoke the first action, then pass its normal result to the selected second action. A value intermediate supplies its bits. A borrowed intermediate retains the selected target, access and owner. |
| `pure` | The value member saves an independent bits value. The reference member retains the original target and returns a borrow on each invocation. |
| `join` | Invoke the selecting action, then invoke the selected same-owner action. A departure from the selecting action skips the second invocation. |

The Boolean action combinators also prepare both receivers when the composite is constructed. At invocation, `p <&> q` skips q when p returns false, and `p <|> q` skips q when p returns true. A departure from p propagates. Both potentially reachable stages contribute to the declared invocation contract. [Boolean actions](https://github.com/e-wrks/cod-effects/blob/ea231e43ff94428545d9e97834e9942f8a3bfe5b/applications/monad/protocol.md#composition)

At construction, prepare written operands once in source order. Thus `g · f` prepares g before f, although a later invocation calls f first. Respect each stage’s declared input and result mode, checked departures and incoming symbols. Preserve checked ceilings and incoming requirements independently. A quote failure bypasses booking, filing and mapping downstream of that failure. A successful report uses the bindings active at invocation. [Composition](../../design/SymbolicDynamicScope.md#function-composition) · [Typed action fields and bind](../../design/CallableViewsAndCaptures.md#typed-action-fields) · [Library operation examples](https://github.com/e-wrks/cod-effects/blob/ea231e43ff94428545d9e97834e9942f8a3bfe5b/applications/monad/surface/monad.cod)

## One mapped receiver family

The library supplies one `data (<$>)` family with typed `action source` and `action mapper` fields. Its unary member calls `self.mapper(self.source(outcome))`. Its niladic member calls `self.mapper(self.source())`. Arity belongs to the stored source call contract. A caller must be able to use both forms through the same imported operator. Two calls through `shelve_with` can map report 171080 to different shelves, 17 and 99, by retaining different mapper receivers. [Mapped receiver contract](../../design/CallableViewsAndCaptures.md#mapping-a-report-action)

**Open declaration details.** The source spelling for the two field signatures in that single family remains to be settled. The function member of `data (·)` also needs a field declaration that enforces function selection on every write. These questions concern library declarations. The client call contracts above determine the behavior each declaration must express. [Family specialization](../../design/DomainLanguageDesign.md#type-family-specializations) · [Function-only field invariant](../../design/CallableViewsAndCaptures.md#typed-action-fields)

A bare named `own func` can supply a forwarding receiver when the expected functor signature and actual owner are unique. For example, `(shelf_for_batch · filing_batch) <$> report` can retain both named selections in the report’s owner if each family has opted in. An already-bound functor directly supplies its selected receiver. A direct ownerless call such as `shelf_for_batch(filing_batch(id))` requires no wrapper. [Forwarding receivers](../Calls.md#callable-selection-and-storage)
