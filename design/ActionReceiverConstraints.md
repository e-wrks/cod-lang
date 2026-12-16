# Composing an action through its receiver

**Exploration** · [Language question #71](https://github.com/e-wrks/cod-lang/issues/71) · [Candidate rules](../spec/Calls.md#proposed-receiver-constraints-on-callable-views) · [Research comparison](https://github.com/e-wrks/cod-effects/issues/27)

## Can I name the right operand?

On input `ab`, p attempts `ab` followed by `!` and rewinds on failure. q expects `m`. r expects `a` followed by `r`. The author wants to extract a subrule without changing its diagnostic.

```cod
action inline_rule = p <|> (q <|> r)
action pair = q <|> r
action named_rule = p <|> pair
```

Each version should visit each leaf once and commit at cursor 1. For the right grouping the outer choice should observe p's failure at 2 and the **completed** pair's failure at 1. It reports `!` at 2. In `(p <|> q) <|> r` the earlier merge has already lost that expectation. The result is `r` at 1. The [measured Boolean action tree](https://github.com/e-wrks/cod-effects/blob/8aff48d/papers/AuthoringComposableParsers.md#when-does-a-group-have-its-own-diagnostic) gives `r` at 1 for all three trees. Giving the outer parser its own boundary restores the distinction.

That observation motivates two independent checks. Can the operator select parser composition at **construction**? Does the selected receiver establish the right checkpoint on **each invocation**? A new annotation alone cannot fix the second.

## Which type does the caller know?

Suppose q and r are different configured receivers Q and R in grammar owner G. A factory builds a callable `Choice[Q,R]` there. Within this sketch the leaves parse Boolean values. A successful false is a result. A rejected parse exits through the library handler. Compare four bindings to the same selection.

```cod
action a = q <|> r
action b:[-> bool] from (@reader, @reject) in G = q <|> r
action c on Choice[Q,R] = q <|> r
action d:[-> bool] on Choice[Q,R] from (@reader, @reject) in G = q <|> r
```

The invocation signature checks b and d. All four should still be eligible as the right operand of parser choice. Calling b returns a Boolean. Passing b to a combinator can bind its receiver type to `Choice[Q,R]`. Adding the annotation must preserve that binding. An invocation claiming an incompatible result or omitting a required supply fails at initialization. So does a claim of `Choice[R,Q]` when Q and R differ.

The receiver and result type need not determine each other. A numeric reader and a reader of a Boolean flag may both map to a Boolean. The library must preserve the capability of the **mapped receiver** if that result can participate in a further choice. Inspecting the mapper's result type cannot establish it.

## A boundary that exposes just enough

Here is a candidate forwarding signature. `Parser[P]` stands for a library knowhow with an operation required by a parser consumer. The input binds P. The output promises to keep that receiver type. The code uses experimental syntax.

```cod
proc forward(action read:[-> A] on P throwing X from F in G)
    -> action[-> A] on P throwing X from F in G
    where [P, A, X, F, const owner G, Parser[P]] {
    return read
}
```

Returning an existing loan requires its owner to survive. A factory allocating a fresh choice needs actual allocation authority in G. Compare these interfaces for an independently compiled producer, holding its implementation fixed.

| Published receiver guarantee | Consequence for a consumer |
| --- | --- |
| Signature only | `read()` is available. A consumer needing `Parser[P]` cannot assume it from a signature. |
| `on Choice[Q,R]` | A client can use the visible implementation for that concrete application. Changing the representation can break clients. |
| `on P` with P established by an input | Reuse the caller's actual type and forwarded constraint. A new, unbound result-only P would leave inference unresolved. |
| `on Rule[A]` with a nominal abstract type | Hide the representation. To use a knowhow, prove it for the admitted receivers, for example through a visible conditional implementation for every conforming type. The nominal relation alone supplies no unrelated operation. |

Try the last approach before adding a way to publish an unnamed receiver with a list of constraints. Decide whether that additional form is warranted if a public factory needs to hide its representation, cannot require a nominal parent and still needs to guarantee an outside knowhow. Test a producer that can choose two different receivers at run time. A caller must not depend on the optimizer seeing which one it chose.

For a mutable field, check the guarantee at every write. A signature-only field may hold a parser today and a predicate tomorrow. A reader can always use its declared call. A parser-specific operation needs coverage of the possibilities at that read. Capturing the first selection into a composed receiver, replacing the original field and moving the backing must leave the composition pointed at the first selection. A second composition from a fresh read observes the replacement.

## Where selection should happen

Keep the defining `monad` operator family and its fixity. Under the [working rules for knowhow contributions](../spec/Modules.md#selecting-knowhow-implementations), the library owning a head can expose a required free operation. A selected implementation can then supply that operation in the same family. The client needs the corresponding public entries for bare calls and for generic constraints. A same-spelled standalone operator cannot satisfy a constraint.

Try an ordinary conditional implementation over L and R with both parser requirements. Check the common semantic result through the two invocation signatures. The two receiver types need not match. Preserve the original checked ceilings and incoming symbols through preparation and invocation, discharging only requirements actually supplied. Keep the grammar in G and the current run's checkpoint, hints and rejection handler local to the invocation.

### A factory with a predictable result

One alternative to extending the public operator family is to keep a single factory in `monad` and give a free operation inside it the variable behavior. Here is a candidate **signature** for the independent-value case. In this version the full choice type carries the invocation contracts of its two fields. The earlier `Choice[Q,R]` sketches suppress those arguments.

```cod
proc (<|>)(action left:[-> A] on L throwing X1 from F1 in G,
           action right:[-> A] on R throwing X2 from F2 in G)
    -> action[-> A] on Choice[L,R,A,X1,X2,F1,F2]
        throwing X1 | X2 from F1 | F2 in G
    where [L, R, A, X1, X2, F1, F2, owner G, Alternative[L,R,A]]
```

Both inputs establish A. The result mentions only established arguments. The choice stores the two typed action fields in G. Its invocation uses the operation selected for `Alternative[L,R,A]` at construction, even after crossing a module boundary. The implementation must support the stated field contracts and may not add an invisible supply. Test whether the existing selected call interpretation carries that choice through storage. An implementation needing a stronger contract must publish it or be inapplicable.

For `p <|> (q <|> r)`, the second demand now has a concrete right receiver. A library could establish the parser capability of this choice type conditionally on the capabilities of Q and R, each a smaller constituent. This is an ordinary conditional implementation. A self-edge between knowhow heads in a derivation would be a cycle. Compare the growing type descriptions, private types exposed in results and compilation cost against the abstract result above. Neither approach needs a result type selected from the destination of the expression.

### Where a default can fail

Three potential traps make a useful library test.

* **A default can win too soon.** A catch-all ordinary Boolean overload can apply to two parsers returning Boolean. Specify which ordinary candidates are applicable and prove a unique best one. A [derivation](../spec/Calls.md#knowhow-relations) is a fallback after ordinary selection. It cannot outrank a catch-all or repair ambiguity. A general sequencing default can derive from one independently justified capability. A rule needing two parser premises belongs in a conditional implementation.
* **A result can lose the next operation.** If the public operator requirement promises only invocation, a private concrete result in its implementation cannot on its own justify a second constrained operation in generic code. Exercise a three-operand chain through the requirement itself. Publish an adequate common guarantee or keep a concrete factory for that case. A Boolean predicate must still retry on false under the [released choice contract](https://github.com/e-wrks/cod-lang/blob/v0.4.0/spec/libraries/Monad.md#operation-families).
* **Dependencies can coincide.** A predicate can inspect the same reader and have the same incoming requirements as a parser. A parser can add logging without changing its choice behavior. Selecting from membership in F would conflate invocation requirements with the decision about composition. This proposal keeps knowhow parameters as types.

## Syntax and review controls

The candidate `on P` leaves `:` available for the invocation signature and `in G` for placement. A shorter `action pair:Choice[Q,R]` works for a receiver alone but needs another spelling to check both contracts. Using a type assertion at every use repeats the proof and fails to constrain future writes. With no new syntax, a factory can return an ordinary reference to a public callable record. Compare the number of receiver types and owner parameters each client must then name.

Check nested callable positions too. In `action[-> action[-> A] on Inner in G] on Outer in G` the closing bracket separates the two obligations. In `func(A)->B on Mapper in G` the obligation is on the functor's receiver. An ownerless function has none. Keep `on` legal as a binding name, and test a following statement beginning with that name under the [ordinary separator rules](../spec/Source.md#delimiters-and-literals).

For review, compare the named, inline and annotated forms through a renamed import, a generic relay, a typed field and an opaque result. Distinguish a missing implementation from competing implementations. Reject a wrong receiver even when both calls return identical bits, an expired owner, a write through readonly access and treating a general action as a function. Check a failing second operand, a refused allocation, restoration after rejection and an independent exception. Count preparation once per operand in source order and skip publication on failure. Repeat with independent runs and a reused pair. These are proposed checks. The [paper's existing measurements](https://github.com/e-wrks/cod-effects/blob/8aff48d/papers/AuthoringComposableParsers.md#when-does-a-group-have-its-own-diagnostic) cover only the earlier representations.
