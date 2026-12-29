# CoD¹ semantic graph coverage

[Order of work](../design/CoDIR.md#coverage-and-order-of-work) · [CoD v0.11.0](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/README.md) · [Graph.lean](Graph.lean) · [Billing example](README.md#which-tariff-quoted-10)

**Covered** means the data can express the distinction in that row.
**Partial** identifies where a caller still needs more evidence.
**Outstanding** means the graph has no representation yet. These are data
claims. Run `lean -DwarningAsError=true Graph.lean` from this directory
to check the declarations with Lean 4.37.1.

| Area | Coverage | What to follow |
| --- | --- | --- |
| [Source and identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#declaration-identities) | Covered | `Name` → `Span` → `Revision` preserves written spelling and byte range. `Id` distinguishes declaration roles. `Link` is local to a graph. |
| [Selection and publication](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#public-selectors) | Covered | `Binding` retains a route to a subject. `World` separates local bindings and exports. A publication alone supplies no local grant. |
| [Effective definitions](../design/CoDIR.md#one-identity-one-effective-definition) | Covered | A type or family key reaches one `Definition` in a world, either elaborated or verbatim. Its direct location can skip a forwarding module on the access route. |
| [Type and parameter uses](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaration-and-call-clauses) | Partial | `TypeRef`, `Parameters` and `Signature` connect ordered arguments, owner roles and constraints. Packs, owner sets and existential bounds remain open. |
| [Values and places](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement) | Partial | `Storage` distinguishes values, loans and ownership. Projection, transfer sessions and relocation evidence remain open. |
| [Calls and effects](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures) | Partial | `Call` links arguments to inputs, separates checked failures from incoming symbols and records the call form. Defaults on entry, overload evidence and cap implementation evidence remain open. |
| [Control and cleanup](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-failures-and-return-state) | Partial | `ExitPath` keeps cleanup with its destination. Loops, deferred failure queues and surviving tail transfers remain open. |
| Globals and helpers | Outstanding | Module state and initialization, and a helper fixed to its source interpretation beside a locally extended family. |
| [Execution preparation](../design/CoDIR.md#from-module-worlds-to-execution) | Outstanding | Keep each selected interpretation, direct or dispatched entry, live callback activation, startup and worker obligations. |
| [Persistence](../design/CoDIR.md#what-can-survive-a-compilation) and [concurrency](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md#ownership-and-transfer) | Outstanding | Nested images, layout compatibility, publication, swarm ownership and channel transfers. |

## Two paths into one definition

[Packed and Timed](../design/ModuleWorlds.md#combining-the-same-type-through-two-selections)
can select Parcel through different adapters. Keep both routes in source
order. Their common type key reaches one effective parent list, so reversing
the routes can change the order for **both** names. A forwarding module can
supply access while the [verbatim target](../design/CoDIR.md#two-paths-to-keep)
lies elsewhere. The maps express a single entry per key and leave
production layout open. The data assumes checked identities and resolved
links. It does not compute a merge or validate a cached route.

A `Link` has a single index space per role throughout a `World`, including
declarations nested in bodies or signatures. For instance, `Argument.formal`
and the callee's `Signature.inputs` reach the same `World.inputs` entry.
A verbatim path needs its destination's own links. Projecting that signature
into the receiving world remains open.

## A failed diagnostic write

In [diagnostic delivery](../design/ProductionFileIO.md#compiler-diagnostics-through-logging),
follow the `Answer` caller into `with_stderr`. The supplied `HereBody`
captures `reports` and `revision` through `Source.input` links back to
`deliver`. Their loans retain the read's two owner parameters. Those links
identify declarations. Recursive calls still need distinct live activations.

The [handle acquisition](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md#native-handles)
has a successful `Receipt.install` for the private destination. Only the
normal exit of the callback leads to flush. On failure writing report two,
follow `Call.failures` through disposal and restoration for **that installation**
and propagation to the caller's catch. Returning 74 must leave both findings
available and the outer handle active. These are requirements on the caller.
The data does not run the delivery or establish those outcomes.
