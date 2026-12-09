# Monad

The `monad` library provides ordinary CoD receivers, factories and call methods for composing work in a common lexical or regional owner. A shipment can retain a booking and a reporting action, then invoke the workflow after the factory returns. Source selects the operator families directly.

```cod
using "monad" { (·), (<$>), (>>=) }

proc shelve_with(mapper:func(ReportId)->ArchiveShelf in O,
                 action workflow:[-> ReportId] throwing QuoteUnavailable from (@tariff, @report_base, @print) in O)
    -> action[-> ArchiveShelf] throwing QuoteUnavailable from (@tariff, @report_base, @print) in O
    where {owner O} {
    return mapper <$> workflow
}
```

The domain types and symbols in this excerpt are supplied by the shipment application. The mapper and the shipment action must select live compatible receivers in the same actual O. The call to the factory requires authority to allocate there. A missing authority or a foreign receiver is an error. Reserving the result can fail. A failed reservation leaves the result unpublished and skips field initialization. Each successful field binding retains its prepared receiver and call interpretation. A later backing move, reassignment or expiry of the supplying lexical holder preserves the selection. [Mapping a report action](../../design/CallableViewsAndCaptures.md#mapping-a-report-action) · [Factory result owner](../Storage.md#binding-access-and-placement)

| Operation | Behavior when the result is called |
| --- | --- |
| `g · f` | Call `f(x)`, then pass its normal result to `g`. Two compatible receiver-bound functions produce a member with a `func` call method. The action overload produces a member with a `proc` call method. Either compatible unary stage may supply a receiver-bound function to this overload. |
| `mapper <$> source` | Invoke the zero-argument source, then pass its normal result to the bound mapping function. A source requiring an argument is inapplicable. If the mapper returns an action, deliver that action as the result. |
| `p >>= k` | Invoke the first action, then pass its normal result to the selected second action. A value intermediate supplies its bits. A borrowed intermediate retains the selected target, access and owner. |
| `pure` | The value member saves an independent bits value. The reference member retains the original target and returns a borrow on each invocation. |
| `join` | Invoke the selecting action, then invoke the selected same-owner action. A departure from the selecting action skips the second invocation. |

The Boolean action combinators also prepare both receivers when the composite is constructed. At invocation, `p <&> q` skips q when p returns false, and `p <|> q` skips q when p returns true. A departure from p propagates. Both potentially reachable stages contribute to the declared invocation contract. [Boolean actions](https://github.com/e-wrks/cod-effects/blob/ea231e43ff94428545d9e97834e9942f8a3bfe5b/applications/monad/protocol.md#composition)

At construction, prepare written operands once in source order. Thus `g · f` prepares g before f, although a later invocation calls f first. Respect each stage’s declared input and result mode, checked departures and incoming symbols. Preserve checked ceilings and incoming requirements independently. A quote failure bypasses booking, filing and mapping downstream of that failure. A successful report uses the bindings active at invocation. [Composition](../../design/SymbolicDynamicScope.md#function-composition) · [Typed action fields and bind](../../design/CallableViewsAndCaptures.md#typed-action-fields) · [Library operation examples](https://github.com/e-wrks/cod-effects/blob/ea231e43ff94428545d9e97834e9942f8a3bfe5b/applications/monad/surface/monad.cod)

## One mapped receiver family

The monad factory binds a same-owner mapping function and a ready, zero-argument action into the typed fields of one `data (<$>)` family. Its procedural call method computes `return self.mapper(self.source())`. If the source throws, the mapper is skipped. Two calls to `shelve_with` can retain different policies for the same workflow and deliver shelf 17 or shelf 99 for report 171080. The choice survives scope exit of the supplying lexical holder and relocation of the shared backing. [Library fields and call body](../../design/CallableViewsAndCaptures.md#mapping-a-report-action)

| Shipment expression | At construction | When the resulting receiver is called |
| --- | --- | --- |
| `mapper <$> shipment(request, limit, report)` | Prepare the mapper, construct the shipment action, then retain both receivers. | `filed()` runs the shipment. Only a successful report reaches the mapper. |
| `mapper <$> policy(quote)` | Prepare the mapper, then call the policy with its quote to select an action. A departure here prevents construction of the mapped receiver. | `filed()` runs the previously selected action and maps its normal result. |
| `mapper · report` | Retain the mapper and the unary reporting receiver. The procedural layout accepts the bound mapper directly. | `filed(outcome)` calls the report with that outcome and maps its normal result. |

**Migration from v0.2.0.** Replace a unary `mapper <$> report` with `mapper · report`. For an immediate result, write `mapper(report(outcome))`. A policy that returns an action must receive its quote before that action can be supplied to `<$>`. A named mapper can use the ordinary `own` shorthand when the expected contract and owner are established. [Released unary form](https://github.com/e-wrks/cod-lang/blob/v0.2.0/spec/libraries/Monad.md#one-mapped-receiver-family) · [Forwarding receivers](../Calls.md#callable-selection-and-storage)

## Function and procedure layouts of composition

When both operands supply the required bound function contracts, the function layout of `data (·)` declares `inner:func(A)->B in O` and `outer:func(B)->C in O`, with the applicable checked ceilings. Its `func` call method may invoke both fields. The procedural layout declares typed action fields and calls them in a `proc`. It admits compatible bound functions alongside actions, including a function following a procedural stage. Both layouts use the same call order, `self.outer(self.inner(x))`. [Data field contract](../Calls.md#callable-selection-and-storage) · [Composition overloads](../../design/SymbolicDynamicScope.md#function-composition)
