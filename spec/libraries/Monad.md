# Monad

The `monad` library exports the ordinary callable families below. The operands of its composition and mapping factories select initialized receivers in the same actual owner O. Constructing the result requires allocation authority in O. A failed reservation leaves the result unpublished and skips field initialization. Rebinding or expiry of an operand’s lexical holder and movement of the shared backing preserve the receiver and call interpretation selected at construction.

## Operation families

| Operation | Behavior when the result is called |
| --- | --- |
| `g · f` | Call `f(x)`, then pass its normal result to `g`. Two compatible receiver-bound functions produce a member with a `func` call method. The action overload produces a member with a `proc` call method. Both inputs are unary. When one requires the procedural layout, the other may supply a compatible bound function. |
| `mapper <$> source` | Invoke the zero-argument source, then pass its normal result to the bound mapping function. A source requiring an argument is inapplicable. If the mapper returns an action, deliver that action as the result. |
| `p >>= k` | Invoke the first action, then pass its normal result to the selected second action. A value intermediate supplies its bits. A borrowed intermediate retains the selected target, access and owner. |
| `pure` | `pure[val A]` saves independent bits. `pure[ref A]` retains the target and returns a borrow with its permitted access on each invocation. |
| `join` | Invoke the selecting action, then invoke the selected same-owner action. A departure from the selecting action skips the second invocation. |

| Boolean action | Behavior when invoked with no arguments |
| --- | --- |
| `p <&> q` | Call p. On false return false, otherwise invoke q and return its result. |
| `p <\|> q` | Call p. On true return true, otherwise invoke q and return its result. |

Both Boolean operands are prepared at construction. A departure from p bypasses q. Both stages contribute to the declared invocation contract.

At construction, prepare written operands once in source order. Thus `g · f` prepares g before f, although a later invocation calls f first. Respect each stage’s declared input and result mode, checked departures and incoming symbols. Preserve checked ceilings and incoming requirements independently. A quote failure bypasses booking, filing and mapping downstream of that failure. A successful report uses the bindings active at invocation. [Composition](../../design/SymbolicDynamicScope.md#function-composition) · [Typed action fields and bind](../../design/CallableViewsAndCaptures.md#typed-action-fields) · [Library operation examples](https://github.com/e-wrks/cod-effects/blob/ea231e43ff94428545d9e97834e9942f8a3bfe5b/applications/monad/surface/monad.cod)

## One mapped receiver family

The value-result mapping overload has the following shared receiver, factory and call method. The factory’s first parameter requires a receiver-bound function. The source field accepts a ready action with zero arguments. A source that takes an argument uses composition. An action returned by the mapper is the ordinary result B and requires a separate invocation.

```cod
export data (<$>)[A, B, X1, X2, F, owner O] {
    action source:[-> A] throwing X1 from F in O,
    action mapper:[A -> B] throwing X2 in O,
}

export proc (<$>)(mapper:func(A)->B throwing X2 in O,
                  action source:[-> A] throwing X1 from F in O)
    -> ref (<$>)[A, B, X1, X2, F] in O where {A, B, X1, X2, F, owner O} {
    return make (<$>)[A, B, X1, X2, F] in O {
        source = source
        mapper = mapper
    }
}

proc const (<$>)[A, B, X1, X2, F].(())() -> B throwing X1 | X2 from F {
    return self.mapper(self.source())
}
```

**Migration from v0.2.0.** Replace a unary `mapper <$> report` with `mapper · report`. For an immediate result, write `mapper(report(outcome))`. A policy that returns an action must receive its quote before that action can be supplied to `<$>`. A named mapper can use the ordinary `own` shorthand when the expected contract and owner are established. [Released unary form](https://github.com/e-wrks/cod-lang/blob/v0.2.0/spec/libraries/Monad.md#one-mapped-receiver-family) · [Forwarding receivers](../Calls.md#callable-selection-and-storage)

## Function and procedure layouts of composition

When both operands supply the required bound function contracts, the function layout of `data (·)` declares `inner:func(A)->B in O` and `outer:func(B)->C in O`, with the applicable checked ceilings. Its `func` call method may invoke both fields. The procedural layout declares typed action fields and calls them in a `proc`. Its checked ceiling is the union of both stages’ checked ceilings, and its incoming requirements are the union of their incoming symbol sets. It admits compatible bound functions alongside actions, including a function following a procedural stage. Both layouts use the same call order, `self.outer(self.inner(x))`. [Data field contract](../Calls.md#callable-selection-and-storage) · [Composition overloads](../../design/SymbolicDynamicScope.md#function-composition)

**Open declaration question.** Both calls can have a by-value intermediate. The source spelling that identifies the two concrete members in a single family head, the factory result, the `make` expression and the call-method receiver is still open. The field types and observable call behavior above apply to each layout. [Composition decision](https://github.com/e-wrks/cod-lang/issues/17)
