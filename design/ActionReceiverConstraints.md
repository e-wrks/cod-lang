# What an action must preserve for the next operator

**Private experiment** · [Language question #71](https://github.com/e-wrks/cod-lang/issues/71) · [Calls](../spec/Calls.md#proposed-capability-contracts-for-actions) · [Library signatures](../spec/libraries/Monad.md#proposed-capabilities-for-composition) · [Joint research question](https://github.com/e-wrks/cod-effects/issues/27)

## One grammar, fresh owners on each call

The [last trial](https://github.com/e-wrks/cod-seed/tree/75424c6/workloads/level-3/action-syntax-and-pcl) let one imported choice run at Boolean, integer and a nominal node index. The [node](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/cases/Tree.cod) is a branded integer. Returning the [whole three-field record](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/limits/Wide.cod) stopped at the receiver result. The [two-word delivery cell](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/compiler.patch#L156-L181) has room for one payload word. A fresh view poses a separate problem even when its components are small.

Construct an expression grammar once in G. On a call, S owns the input, P owns the scratch session and N owns the surviving nodes. Consider the following [proposed signatures](../spec/Calls.md#owners-bound-at-action-invocation). SourceBytes and ParseSession come from pcl. Tree and NodeStore belong to the application.

```cod
view Context[owner S, owner P, owner N] {
    const ref source:const SourceBytes in S,
    const ref session:ParseSession in P,
    const ref nodes:NodeStore in N,
}
view Parsed[owner S, owner N] {
    const ref source:const SourceBytes in S,
    const ref root:const Tree in N,
    val first:UInt64,
    val past:UInt64,
}

proc read(view ctx:Context[S,P,N]) -> Parsed[S,N]
    where [const owner S, owner P, owner N];
```

Give a concrete receiver's call operator the same inputs, result and binders. Compare direct procedure and receiver calls with the following action use.

```cod
action parse:[
    view Context[S,P,N] -> Parsed[S,N]
    where [const owner S, owner P, owner N]
] with Parsing in G = reader

view first := parse(one)
view second := parse(two) where [s2 -> S, p2 -> P, n2 -> N]
```

Construct the action before either session exists. Bind the second context to s2, p2 and n2, distinct from the first run. Exchange the two sessions and reenter the action while the outer call is pending. A mismatch between n2 and the nodes in two must reject. With S and P sharing an actual, allocation through S still fails. Move backing while a result is pending. After P closes, read both the source interval in S and the selected tree in N. Neither the record passed as ctx nor its slots may escape.

| Comparison with the ordinary callable | Evidence to collect |
| --- | --- |
| Boolean, two-word ByteSpan and whole Tree | Deliver each field in order and check a failed later component leaves no partial result. |
| Readonly reference into an input owner | Preserve identity and observe mutation through another authorized alias. Reject stronger access. |
| Reference into an independent result owner | Establish owner and authority at the call. Reject a reference into dying scratch. |
| Mixed-owner view input and fresh result | Forward the caller's result through a wrapper. Check target and slot lifetimes independently. |
| Stored and imported versions of each | Repeat after rebinding and a move. Check the saved selection, the fresh read and a failed cleanup. |

## Forwarding the invocation contract

An outer procedure quantifies over its arguments once per call to that procedure. An action it returns can still quantify over owners independently at each later invocation. Compare three implementations of an imported identity that requires no Monad or parser operations.

1. Use the ordinary checked callable signature directly. Write the invocation binders explicitly in a helper for this grammar.
2. Extend [formal parameter packs](../spec/Calls.md#formal-parameter-packs). Show how the result can still refer to the same S and N as the packed inputs after P has gone out of scope.
3. Test a binder for the complete invocation signature. The following spelling is a sketch. Sig includes the scoped binders, parameter and result contracts and checked invocation obligations. The receiver owner and capability remain separate.

```cod
export proc keep(action x:[Sig] with M in G)
    -> action[Sig] with M in G
    where [signature Sig, M, const owner G] {
    return x
}
```

Require `keep(keep(parse))` to admit both calls above. Then use a single imported choice over two application-defined leaves with a compatible signature. Show how different checked departure sets combine. A repeatable loan can be used again after the left call ends. An input consumed by the left call cannot simply be given to the right. Compare an ordinary caller result destination with the [previous Delivery sum](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/pcl/Alternative.cod). Never fabricate a default reference or publish a failed branch. Account explicitly for the path on which neither branch produces a result.

Use the [dynamic context implementation](https://github.com/e-wrks/cod-seed/blob/75424c6/workloads/level-3/action-syntax-and-pcl/pcl/Boundary.cod) as a control. Keep false, zero, the two groupings, hints, attempted rollback, later recovery and exceptional cleanup. Compare the actual application edits, generated code, reusable library cost, storage and lifetime checks before adopting any syntax.

## From a knowhow implementation to execution

Compare a selected OO method and a selected knowhow operation. For each, record the checked identity, prepared entry and any runtime discriminator needed to reach it in one fused world. Two actions can invoke the same receiver entry and still differ in a publicly promised operation.

Use a hidden action returning 17, a second value 43 and the [same prefer helper](https://github.com/e-wrks/cod-seed/blob/54bf281/workloads/level-3/generic-action-architecture/native/Decide.cod). Give the first a left preference and then a right preference in independently checked presentations. Invocation stays 17. A new composition must give 17 and 43 respectively. Reverse the operands, forward through keep, weaken explicitly and repeat after storage and replacement. Conflicting promised evidence must reject. The [fused comparison](https://github.com/e-wrks/cod-seed/tree/28ee9ae/workloads/level-3/fused-action-evidence) exercised static evidence. It did not serialize two different proofs behind one invocation.

First allow a direct prepared call where selection is known. Then try to preserve any remaining distinction through an image-side table or equivalent dispatch. If a single binding would mix incompatible promised implementations, reject it and compare separate valid call sites. Runtime evidence cannot license an otherwise ambiguous source program. Track descriptor size, allocations, lookups and emitted entries separately. Reopen supported saved selections under reordered compatible builds. Report which meanings were actually stored. [Graph storage](../spec/Regions.md#executable-identity-in-graph-nodes) · [AOT selection](AheadOfTimeExecutionPreparation.md#local-micro-dispatch-points)

## What the second operator needs

```cod
action first = p <|> q
action held = twice(first, unit, unit)
action done = held <|> r
```

Let each leaf print its number. Give 10 and 20 the normal result false, and 30 the result true. With parser choice, expect false after 10. For ordinary Boolean actions use `either(either(p, q), r)` and expect true after 10, 20, 30. Insert the same generic `twice` between the two calls to `either` and compare. A call through `(<|>)` with only an ordinary Boolean signature must fail. The [previous receiver trial](https://github.com/e-wrks/cod-seed/tree/6407c8df/workloads/level-3/action-capabilities) used the same spelling for both behaviors. Retain it as a compatibility control.

The [next baseline](https://github.com/e-wrks/cod-seed/tree/e7ba8814/workloads/level-3/action-contracts) reached one public name through two Boolean workers. Replacing the two direct binds in the result-changing case with `twice(x, to_number, to_bit)` failed. Expanding the workers made the relay grow from 18 to 34 lines. The [generic requirement](https://github.com/e-wrks/cod-seed/blob/e7ba8814/workloads/level-3/action-contracts/native/Monad.cod) stops at 4:12. Count a native success only when the imported requirement itself supplies the evidence for both calls.

The earlier [`on P` and `from F` proposal](https://github.com/e-wrks/cod-lang/blob/161eac0d8d34ccb057af1a6a30311db651bc0dca/design/ActionReceiverConstraints.md) is a pinned control. Compare it with `with M` on an action and an optional `with (…)` on a knowhow **implementation**. Keep released inputs and installed tools available. These sketches describe the experiment, including forms the booter cannot yet check.

## One representation, several method bodies

When the [Dual trial](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/native/Dual.cod.in) named Gate on the definition and Reading in a separate declaration, choice visited 10 and 20. Exchanging the two declarations' roles left just 10. Removing the separate conformance made no difference. The trial looked at the parent written on the definition. There should be no such privileged parent.

Start with the [Price example](../docs/IdiomaticCoD.md). The data body fixes storage. A method body associates the type with an abstraction and contributes implementations. The two spellings below deliberately exercise omitted and explicit forms.

```cod
using "string" { DisplayRenderable, DiagnosticRenderable, UInt64, emit }

export data Price { cents:UInt64 }

data Price <: DisplayRenderable {
    const proc emitStr() -> void {
        self.cents.emitStr()
        emit(" cents")
    }
}

data Price <: DiagnosticRenderable {
    export const proc Price.emitRepr() -> void {
        emit("Price(cents=")
        self.cents.emitStr()
        emit(")")
    }
}
```

Check both renderings of 4200, then exchange the two method bodies. Verify a mismatched explicit receiver fails. Keep the implicit member public through the exported type. A private view stays private. A method body extending a foreign type needs the ordinary permission on that type. Select its published view through an alias and repeat the same calls.

Start with the [two independent size requirements](DomainLanguageDesign.md#one-implementation-for-two-abstract-families) and add an `is_empty` requirement to Counted. Change only the way the concrete methods are grouped.

```cod
export data Tray { used:UInt64 }

data Tray <: Counted {
    const func size() -> UInt64 { return self.used }
}

data Tray <: Measured {}

data Tray <: Counted {
    const func is_empty() -> bool { return self.used == 0:UInt64 }
}
```

The concrete syntax tree records three contributions. The completed type graph has one field, two ordered abstract parents and two ordinary method definitions. It needs no semantic record pairing each method with its enclosing abstract type. Move the size definition to the Measured body, leaving the first Counted body empty. The [same three calls](DomainLanguageDesign.md#one-implementation-for-two-abstract-families) must still reach `Tray.size` and return 41 for a tray with 41 items. Change a required result, add a duplicate body and withhold one contribution independently. Check conflict detection at composition and missing obligations on demand. A split body alone is no reason to reject.

Keep abstract parent order for type-qualified dispatch. Repeat an early parent after another parent and check there is one position for the early parent. Recheck the two cooperative orders and the contradictory list with its source notes. The same ordering rule cannot choose between incompatible interpretations of `Dual`. When both presentations claim incompatible behavior for the same operation, diagnose the conflict at an unqualified action binding, even if unused. Keep the older two-marker example as a control. A second abstract parent alone cannot establish an overlap. In [Local](https://github.com/e-wrks/cod-seed/blob/e7ba8814/workloads/level-3/action-contracts/native/Local.cod), add a valid `P.size` and then the independent Counted relation. The private patch rejects the latter in either order. Require the original action to work under both orders. Permit [explicit adapters](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/native/Adapt.cod) for the two uses of the same objects. [Storage rules](../spec/Storage.md#proposed-data-bodies-and-method-bodies) · [Module order](../spec/Modules.md#method-bodies-in-the-action-experiment)

## The single-parameter test

The proposed [`Monad[M]`](../spec/libraries/Monad.md#proposed-capabilities-for-composition) has one parameter. A and B are local to `(>>=)`. In this independent consumer the first bind uses A and B. The second uses B and C. The two composite receivers can have different representations. The same M and the same evidence for sequencing suffice.

```cod
using "monad" { Monad, (>>=) }

export proc twice(action x:[-> A] with M throwing X in G,
                  action k:[A -> B] with M throwing Y in G,
                  action h:[B -> C] with M throwing Z in G)
    -> action[-> C] with M throwing X | Y | Z in G
    where [M, A, B, C, X, Y, Z, Monad[M], owner G] {
    return x >>= k >>= h
}
```

The helper imports no parser vocabulary. Its caller can still use a separately established choice operation at C. Test Boolean to integer to Boolean, then stop at integer. Integer parser choice can return 0 or 7 depending on order. An ordinary integer intermediate can still sequence. It has no implicit choice. A return to Boolean permits an explicit `either` again. Test a mixed pair in both orders, a missing implementation, a receiver presenting incompatible meanings and a changed result annotation. Neither incoming symbols nor the expected result select a policy.

A single type parameter can serve as an index when the action syntax supplies the separate result position. Compare that design with needing to quantify over a type constructor. The [Haskell helper](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/host/Twice.hs) can do the latter. Its `pure` lifts a value. The earlier native `Unit` returns a scalar. Preserve this distinction and check the [shipment](https://github.com/e-wrks/cod-effects/blob/ffc03b6/applications/monad/shipping.cod), including the borrowed intermediate and explicit `join`. The ordinary library unit should not change identity after a parser import.

## One grammar across the library boundary

Use an independently compiled `monad`, a parser library and an application. Require one generic helper above and one imported choice family. Compare the [manifest](https://github.com/e-wrks/cod-seed/tree/f4a54cc/workloads/level-3/declarative) and its copy and reorder edits with Megaparsec 9.8.3. The target fragments assume initialized rule operands. Keep the grammar's AST result type independent of its parser receivers.

```cod
action declaration =
    Note <|> InlineFrame <|> FrameReference <|> CopyReference <|> Route

action frame_name = keyword("frame") *> identifier("frame name")
action inline_name = attempt(frame_name <* lexeme(byte(91:UInt8)))
action payload = size >>= take \ limit
```

The [installed control](https://github.com/e-wrks/cod-effects/blob/06e4698/papers/examples/BoundPayload.cod) binds a byte limit during construction and reads a decimal when invoked. Both installed stages gave offsets 3, 3 and 2 for `2xx`, short `3xx` and `1xx`. A successful decimal is a fixture precondition. The real production must reject malformed lengths without entering the dependent reader. Preserve the separator policy, the zero-length case, a required payload byte, the exact commitment point and recovery into the next declaration.

Make the library own choice, sequencing, the live parser context and rejection boundaries. Compare whole productions, edits, supporting code and diagnostics. Check that an independently authored parser mapping retains choice at the new result. Keep manual expansion, the procedural grammar and specialized workers as controls. Record a minimal failure when a real caller needs more language support. [Authoring review](https://github.com/e-wrks/cod-effects/issues/10)

## Who supplies the environment?

The head can require other capabilities without knowing the symbols of a particular implementation. The following signatures suppress checked departures. The implementation fragments show the two alternative headers for the **same** body in separate trials.

```cod
export knowhow Parser[M] where [Monad[M], Alternative[M]] {
    export proc attempt(action rule:[-> A] with M in G)
        -> action[-> A] with M in G where [A, owner G]
}
```

```cod
export knowhow Parser[TextParser] {
    # Same attempt implementation in both builds
}
```

```cod
export knowhow Parser[TextParser] with (@input_rule) {
    # Same attempt implementation in both builds
}
```

Here `TextParser` denotes one proposed family index. The selected `Parser[TextParser]` implementation determines a single invocation environment in the selected world. A second alias of that implementation does not create a second environment. Neither `Monad[TextParser]` nor `Alternative[TextParser]` is an alternative implementation of the Parser head. Verify both prerequisites. A pair of prerequisite proofs alone must not imply a Parser implementation.

Use the [existing input view](https://github.com/e-wrks/cod-seed/blob/6407c8df/workloads/level-3/action-capabilities/native/Commit.cod) to give the attempt wrapper a real reason to require `@input_rule`. In the omitted version infer that identity through the retained invocation. The written version must check the same body. Add an unsupplied `@trace` use to a helper and verify the omitted case publishes the extra requirement and the original written case diagnoses it. Install `@trace` locally around that use and verify discharge. An unrelated symbol with the same spelling cannot cover it.

Construct the action before installing the view. Invoke it first under the outer view, then inside a shadowing scope and again after restoration. Repeat with rejection, an actual exception and an `effect return`. An installation lost before transfer cannot satisfy the target. Also require a distinct symbol in the factory itself to distinguish immediate preparation from later execution.

Ordinary procedure bodies already infer the symbols they use. Exercise two visible overloads of one ordinary family, with `@trace` used only in the overload that will not run. Its requirement must still reach the family in that interpretation. Supplying it locally around one call must not cover another. Compare with a view lacking that overload. Do not narrow checking to the executing method. [Pre-2.0 rule](../spec/Calls.md#incoming-bindings-and-checked-departures)

## What an interface must retain

Compare an inferred factory result and a written `action[-> bool] with Parser[TextParser] in G`. Across independent normal paths, hide two different parser receivers behind one public promise. Exchange one return for a predicate. Both the explicit and the inferred form must reject inconsistent delivery at the producer even with no client. Verify compatible assignments and a bad replacement of an unread typed action field. A prepared pair must keep the previous receiver after a field replacement and backing move. A fresh read uses the new selection. Use a local rebind as an independent test.

Try the same external receiver through a named protocol, a free implementation and a bridge. Check imported and renamed operations, the original fixity, repeated use and an incoherent overlap. Measure the costs of the public contract, adapters, retained evidence, generated operations and application edits. Preserve failure and cleanup if a later operand departs or allocation is refused. Use one imported bind and one generic helper for both computation families. Do not enumerate receiver pairs in the consumer.

The [paired reference](https://github.com/e-wrks/cod-effects/blob/2e54efc/papers/examples/CommittedBind.hs) records entry offsets. On `ab`, consume `a` then miss `r`. Expect failure at 1 with (10,0), (20,1). An unconditional retry can give the same failure and cursor with an extra (30,1). Wrapping the entire left in attempt permits (30,0) and success at 1. Keep `ar`, `bb`, the two grouping diagnostics, independent runs and hints. [Losing model](https://github.com/e-wrks/cod-effects/blob/ffc03b6/papers/OsOP.md#when-the-right-type-makes-the-wrong-call)

### Decisions to revisit after the trial

* What is the cost of moving Boolean choice to `either`? Reproduce the 31 shipment observations, including the borrowed intermediate and explicit `join` after the import and call edit.
* Does a conservative written symbol list permit intentional extra requirements? Keep the missing-symbol test independent.
* Which public spelling can hide the concrete receiver while retaining the same family through storage, forwarding and a result change? Record the smallest caller that needs more than a family index.
* Which behavior can the ordinary bind share? Require the exact observations above before concluding that a separate parser implementation is necessary.
