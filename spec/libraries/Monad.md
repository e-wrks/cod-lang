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

Both `g · f` and `make (·)(g, f) in O` select a concrete member of the same library family. Compare the **presented operand contracts** in their shared actual owner. Two compatible receiver-bound functions select the `func` member. A compatible unary pair with either operand presented through an `action` contract selects the `proc` member. A bound function can supply the other stage. When both parameter lists admit two bound functions, the overload requiring two function contracts is more specific than the overload accepting two general action contracts. Even with empty checked and incoming sets, a general action operand admits a procedure. The receiving view is checked after selection. [Member type inference in make by ctor](../Storage.md#member-type-inference-in-make-by-ctor)

The following declarations show the by-value case with empty checked and incoming sets. The narrower heads inherit the placement owner O. In the constructors, `inner` and `outer` denote initialization places in the reserved member. The two call methods have initialized receivers.

```cod
export data (·)[(func | proc) K, A, B, C, owner O] {}

data (·)[func, A, B, C] {
    inner:func(A)->B in O,
    outer:func(B)->C in O,
}
data (·)[proc, A, B, C] {
    action inner:[A -> B] in O,
    action outer:[B -> C] in O,
}

func (·)(g:func(B)->C in O, f:func(A)->B in O)
    -> ref (·)[func, A, B, C] in O where {A, B, C, owner O} {
    outer = g
    inner = f
}
proc (·)(action g:[B -> C] in O, action f:[A -> B] in O)
    -> ref (·)[proc, A, B, C] in O where {A, B, C, owner O} {
    outer = g
    inner = f
}

func const (·)[func, A, B, C].(())(x:A) -> C {
    return self.outer(self.inner(x))
}
proc const (·)[proc, A, B, C].(())(x:A) -> C {
    return self.outer(self.inner(x))
}
```

The ordinary infix factory accepts g first and f second. For the function overload above its result is `ref (·)[func, A, B, C] in O`, and it can construct that result with `make (·)[func, A, B, C](g, f) in O`. The procedural overload uses `proc` in the same member position in its result and its construction. Both overloads can write `make (·)(g, f) in O` once their formal operand contracts determine the member. The constructor initializes one reserved composite.

| Invocation contract | Function member | Procedural member |
| --- | --- | --- |
| Inner and outer selections | Two same-owner fields with the declared function signatures, access and respective checked ceilings. | Two typed same-owner action fields with the respective signatures, access, checked ceilings and incoming symbol requirements. |
| Successful call | Invoke f on the input, then pass its normal result to g. | The same order, using the bindings active at invocation. |
| Checked and incoming requirements | The call preserves the union of the stages’ checked ceilings. | The call preserves the union of checked ceilings and, independently, the union of incoming symbol sets. |

For either member, an inner departure skips the outer invocation. A backing move or expiry of the supplying lexical holder preserves the selected receivers. Construction effects follow the written operation. In `get_mapper() · get_report()`, both operand expressions complete before the ordinary factory attempts its reservation. In `make (·)(get_mapper(), get_report()) in desk`, a refused reservation skips both expressions. [Archive examples](../../design/SymbolicDynamicScope.md#function-composition)
