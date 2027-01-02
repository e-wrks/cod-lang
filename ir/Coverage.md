# CoD¹ semantic graph coverage

[Order of work](../design/CoDIR.md#coverage-and-order-of-work) · [CoD v0.11.0](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/README.md) · [Graph.lean](Graph.lean) · [Core example](Core.md) · [Billing example](README.md#which-tariff-quoted-10)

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
| [Type and parameter uses](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#declaration-and-call-clauses) | Partial | `TypeRef`, `Parameters` and `Signature` connect ordered arguments, owner roles and constraints. A [bounded result](#which-owner-did-the-producer-select) preserves [shared and independent owners](#which-two-trees-share-an-owner). [Owner set parameters](#which-owners-can-abc-supply) relate producer bounds. An [explicit union](#which-reader-supplies-the-tree) can combine established bounds. Packs remain open. |
| [Values and places](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#binding-access-and-placement) | Partial | `Place` follows fields and selected array elements. [Owner tests](#when-can-the-targets-be-compared) can establish a common owner for [reference identity](#two-diagnostics-with-one-span). `Assignment` distinguishes binding from bits transfer. Ordered [literal arrays](#one-cursor-for-two-names) admit repeated elements. [Numeric brand conversions](Core.md#which-bytes-reached-the-comparison) retain the way into or out of the exact backing. General expressions, overloaded indexing and transfer policies remain open. |
| [Calls and effects](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures) | Partial | `Call` links arguments to inputs, separates checked failures from incoming symbols and records the call form. [Parameter defaults](#which-call-requested-the-location) separate caller preparation from entry. [Recursive signatures](#which-signature-supplies-the-input) retain cap parameters, continuation witnesses and checked departures. Evidence search and handler snapshots remain open. |
| [Callable storage](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#callable-selection-and-storage) | Partial | [Function arguments](#which-predicate-gets-the-first-rune), [backed functor fields](#which-receiver-produces-the-batch), typed action fields, [returned action views](#which-receiver-did-the-factory-return), [reader owner openings](#when-does-the-reader-supply-h) and [synchronous `here` inputs](#which-issue-reaches-the-observer) have separate paths. General holders, applied operation evidence and executable tag encoding remain open. |
| [Structural results](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists) | Partial | `prepareField` records each operand before return. [Saved scalars](#which-value-reaches-the-column) retain integer and Boolean results even when omitted. `receiveFields` shares [receiver targets](#one-header-for-each-handoff) with handoffs. [Scalar reception](#what-still-reads-the-payload) separates saved bits from borrowed reads and slot binding. [Result owners](#which-region-did-this-call-return) survive required reads before omission cleanup. Subobject overlap and lifetime checks remain open. |
| [Control and cleanup](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-failures-and-return-state) | Partial | `Body.entry` and `ExitPath` connect calls, tests, presence arms, bounded ranges and full scopes. [Deferred calls](#two-registrations-at-one-site) save prepared inputs. [Handlers](#one-visit-to-the-queue) retain eligible failures. [Tail transfer](#a-callback-after-cleanup) separates preparation from entry. [Handoffs](#one-traversal-two-call-forms) keep feedback separate from break. [Ranges and slices](#one-slice-several-uses) keep construction separate from traversal. Axis resolution remains open. |
| [Exception ownership](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#exception-ownership) | Partial | [Draining a batch](#who-still-owns-a) separates retained members, the loop's obligation and the body failure. [A transparent catch](#which-object-does-the-holder-take) retains the matched object and incoming tip. [The relay](#who-forwards-the-upload-failure) transfers the owner on entry. [Automatic wrapping](#which-cause-does-the-retry-keep) records a fresh object. Matching and trace storage remain open. |
| [Module lifetime](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#entry-and-lifetime) | Partial | `Startup` orders whole fragments before entry. `ModuleLifetime` separates readiness and registered cleanup from declarations. Proving a legal order, capturing defaults and handling deferred failures remain open. |
| [Execution preparation](../design/CoDIR.md#from-module-worlds-to-execution) | Partial | `FamilyUse` keeps an interpretation with the family. `Resolution` records a method or type-based alternatives. Constant patterns, native specializations and local choices remain open. |
| [Live calls](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#direct-lexical-access) | Partial | `LiveHere` and `LiveInstallation` identify the supplying activation and site. [Prepared arguments](#one-offset-and-one-live-tree) distinguish saved bits, lexical slots and managed targets. [Scalar deliveries](#two-yields-two-targets) retain the selected target per handoff. [Zipped inputs](#one-complete-pair) keep payload order independent of delivery. [Call entry](#which-offset-starts-the-line) separates preparation from parameter initialization. General slot contents and lifetimes remain open. |
| [Owned regions](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#region-construction-options) | Partial | Fresh structural regions through acquisition, owning return and local release. [Entry](#who-owns-the-region-before-the-body-starts) transfers a supplied region before parameter initialization. Replacement and competing cleanup failures remain open. |
| [Nested regions](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#nested-regions) | Partial | [Embedding and borrowing](#two-children-and-one-shared-selection) distinguish child identity, immediate containment and outer release. See [mapping](#two-roots-one-correspondence) for the next embedding. |
| [Graph transfer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#root-directed-compaction) | Partial | One `LiveEmbedding` shares target and child correspondences across roots. Policy selection, traversal, joint readiness and failure handling remain open. |
| [Persistence](../design/CoDIR.md#what-can-survive-a-compilation) | Partial | [DBMR publication](#two-writers-one-filename) records the consuming call and which writer installed the image. Image validation, layout compatibility and reader acquisition remain open. |
| [Concurrency](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md#ownership-and-transfer) | Partial | [Named launch](#one-placement-for-two-owners) connects provider support to the target swarm and child. [Typed channels](#a-packet-of-keys) separate send feedback from reception. [Completion](#finishing-one-actor) keeps each child's cleanup separate. Block entries remain open. |

## Two paths into one definition

[Packed and Timed](../design/ModuleWorlds.md#combining-the-same-type-through-two-selections)
can select Parcel through different adapters. Keep both routes in source
order. Their common type key reaches one effective parent list, so reversing
the routes can change the order for **both** names. A forwarding module can
supply access while the [verbatim target](../design/CoDIR.md#two-paths-to-keep)
lies elsewhere. The maps express a single entry per key and leave
production layout open. The data assumes checked identities and resolved
links. It does not compute a merge or validate a cached route.

Each `Link` role has one index space throughout a `World`, including
declarations nested in bodies or signatures. For instance, `Argument.formal`
and the callee's `Signature.inputs` reach the same `World.inputs` entry.
A verbatim path needs its destination's own links. Projecting that signature
into the receiving world remains open.

## Two interpretations of one family

The [private policy](../design/ModuleWorlds.md#global-registration-anti-pattern)
uses Handling's minimum of 130. The client's own Parcel call uses the base
minimum of 100. In `FusedProgram`, a call link is local to its enclosing
`Interpretation`. Both calls can reach the same family UUID with different
`FamilyUse.interpretation` links. Keep the selected signature's
[type order and provider](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#type-qualified-methods)
in that interpretation. For [dispatch](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution),
`DispatchCase` refers to the caller's prepared arguments. No type order or
winning method is computed for this example.

[Location](Core.md#which-revision-supplied-the-line-starts) makes a
static choice between two ordinary signatures using the nominal first
input. It follows the selected field links to the actual readonly loans.
The example takes the effective family as input. It leaves formation,
more-specific candidates and runtime dispatch outside.

## An installed tariff

In [billing](README.md#which-tariff-quoted-10), the
[call form](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#procedure-call-forms)
decides whether to consult a handler. `PreparedTarget.activeHandler`
leaves the choice to the active binding. `Invocation.handler` records
the installation separately from the caller. A direct lexical invocation
needs neither installation nor installer.

## Which call requested the location?

[Answer](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/workloads/delivery/Answer.cod#L104-L153)
passes a finding whose position belongs to a user file. Its second
input identifies where the compiler submitted the report. Follow
[argument binding and defaults](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
from `send_finding(item)` to the `site` formal.

| Source of `site` | Link to follow | [Selected position](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/workloads/delivery/README.md#L48-L62) |
| --- | --- | --- |
| `{{ return origin() }}` | After `item`, the argument in `Call.callerDefaults` uses the result of a niladic `CallTarget.callerDefault`. Its body belongs to the caller. | 148:17, start of `send_finding` |
| Change the declaration to `{ origin() }` | `Call.definitionDefaults` links to `Formal.fallback`. The callee evaluates that expression in its own scope during parameter initialization. | 114:43, start of `origin` in the changed declaration |
| Supply `send_finding(item, origin())` | Both operands are in `explicitArguments`. Neither default runs. An explicit `site` forwarded from a wrapper likewise keeps its value. | 148:36, start of the explicit `origin` |

In the [renamed client](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/workloads/projects/types/Inference.cod#L1-L7),
`warn()` omits the input and `warn(-> site)` names the request.
With the [caller default](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/workloads/projects/types/ReportSite.cod#L3)
the two starts are 5:31 and 6:5. The second request begins at 6:10
and its label at 6:13. In a method call such as `(batch.state).warn(-> site)`,
`Call.site` starts at `(`. `Call.writtenName` records the selector used
for lookup and `DefaultRequest.named` keeps the request and label.

The checked [intrinsic](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#source-locations)
keeps its family interpretation and method through a rename.
`PreparedTarget.sourceLocation` carries the selected expression's span.
Follow its revision to the original logical path, even when the
intrinsic is selected through another package. A same-spelled ordinary
helper keeps its own call behavior. The result uses a required readonly
loan in `static`. These links assume the checked choice and original
positions. Computing locations, instantiating the default and handling
failed parameter initialization remain open.

## Which offset starts the line?

[Position.lean](Position.lean) checks [both directions of binding](Core.md#which-argument-supplies-the-line-start).
`Argument.label` retains the written name and its own span independently of
the expression span and the selected formal. `DefaultRequest.named` keeps
a request with no supplied expression.

Change the positional call on [line 37](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/bundled/pcl/SourceStorage.cod#L37)
to `source_position(low, offset -> offset, lines[low] -> line_start)`.
At byte 9 of the [pilot sample](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/workloads/booter/lookup/check.py#L18),
`low` is 1. Follow the [labelled inputs](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults)
by argument link, here called A, B and C.

| `PreparedCall.arguments` in written order | Saved bits | `Argument.formal` |
| --- | --- | --- |
| A, `low` | 1 as `UInt64` | `line_index` |
| B, `offset` | 9 as `ByteOffset` | `offset` |
| C, selected element `lines[low]` | 7 as `ByteOffset` | `line_start` |

At `CallAttempt.ready`, `BoundInputs` follows [the declaration](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/bundled/pcl/SourceStorage.cod#L9-L12)
and links back to A, C, B. The callee can return line 2 and byte column 3
to the [receiving list](#which-value-reaches-the-column). Binding the two
`ByteOffset` values in preparation order would give `byte_distance(9, 7)`
and violate [`first <= past`](https://github.com/e-wrks/cod/blob/de92e65de0707dc9b0811ce72cf10af0e583d02c/bundled/bytes/Storage.cod#L15-L18).
Checking only the first byte on the line would hide the reversal.
[Distance.lean](Core.md#does-a-prepared-line-reach-its-receiver) follows
the failed assertion through propagation with the line prepared.
[Search.lean](Core.md#which-line-owns-an-exact-start) derives `low`
and selects `lines[low]` using the supplied line table. At the first
byte of a new line, a strict comparison gives the wrong line even
though both assertions pass.

## Who owns the region before the body starts?

In [the two defaults of `f`](../design/SymbolicDynamicScope.md#named-arguments-defaults-and-complete-binding),
the caller prepares `mark(2)` for `b`. At entry
`mark(1)` initializes `a` before the callee binds `b`. Thus the marks
are 2 then 1, while the bound sources are `definition` then `prepared`.

Add a consuming region input `packet` after `b`. In `f(saved -> packet)`,
prepare the owning local `saved` first. Follow its `RegionRef` to
`LiveCalls.regions` at each [ownership boundary](../design/ExceptionControl.md#e4--consuming-calls-and-results).

* If `mark(2)` fails, `preparationFailed` identifies the argument for `b`
  and keeps the earlier region selection. The call never entered.
  With no intervening transfer the caller still holds the region.
* If `mark(1)` fails, `initializationFailed` retains the complete
  prepared call, callee activation and failure at `a`. Even with
  `bound = []`, the callee owes release through `RegionHolder.input`
  for the later region. Waiting for its name to bind would leak it.

Earlier effects stand on both paths. These observations assume the
selected direct call and the actual values, holders and failures.
Executing defaults and proving release remain open.

## A failed diagnostic write

In [diagnostic delivery](../design/ProductionFileIO.md#compiler-diagnostics-through-logging),
follow [Answer](https://github.com/e-wrks/cod/blob/734120b7cb98e90083b4522844974f02a6255354/workloads/delivery/Answer.cod#L26-L55)
into [`with_stderr`](https://github.com/e-wrks/cod/blob/734120b7cb98e90083b4522844974f02a6255354/bundled/os/file/StandardError.cod#L14-L28).
The supplied `HereBody`
captures `reports` and `revision` through `Place.input` links back to
`deliver`. Their loans retain the read's two owner parameters. Those links
identify declarations. In `LiveCalls`, recursive invocations can supply
the same site from different activations. Forwarding one callback keeps
its site **and** original supplier, even inside another callback.

The [handle acquisition](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/NativeInterop.md#native-handles)
has a successful `Receipt.install` for the private destination. Only the
normal exit of the callback leads to flush. On failure writing report two,
follow `Call.failures` through disposal and restoration for **that installation**
and propagation to the caller's catch. Returning 74 must leave both findings
available and the outer handle active. These are requirements on the caller.
The data does not run the delivery or establish those outcomes.

## A short binding to a lasting target

In [`copy_sites`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/compiler/Revision.cod#L79-L105)
follow `Body.entry` to the loop test. The present cursor arm enters a
[fresh full scope](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#loop-body-scope).
The fixed local `copy` lives there. Its [construction](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#owner-qualified-construction)
selects S. Field initializers and completion refer to that construction.
The calls supplying `path` and `head` each retain their own owner arguments.

A null tail binds `sites`. A present tail updates the
[writable slot](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#stored-fields)
`prev.prior` with a readonly target in S. Both arms reach the updates
of `tail` and `cursor` before the full scope exits back to the test.
The links distinguish a misplaced record from either misplaced byte array.
Checking the placements and proving reachability remain separate work.

## Copying the two byte arrays

Both calls to [`copy_bytes`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/compiler/Revision.cod#L72-L76)
map the callee's S to the caller's S. The [`SourceBytes` alias](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/bundled/pcl/SourceStorage.cod#L14)
leads to [`Bytes[ByteOffset]:UInt8`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/bundled/bytes/Storage.cod#L7-L9).
`filledArray` takes the [size](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#array-size-and-index-type)
in `ByteOffset` and a zero in `UInt8`. Completion binds the fixed local
`bytes` to a writable array. The result signature exposes a readonly loan in S.

The [range](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#array-indices-in-a-range)
starts at `0:ByteOffset` and stops before `source.size`. An empty range
goes straight to the return. Otherwise follow `selectElement` first to
`bytes[i]` in S and then to `source[i]` in N. With default [bounds checks](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#bounds-and-indexed-destinations),
a destination failure must bypass the indexed read. The indexed value
transfer reads the second place, writes the first and resumes the same
traversal. These edges describe order without executing checks or iteration.

## One slice, several uses

The [concrete selector type](../design/RangedForAndGenerators.md#concrete-types-of-range-and-slice-literals)
uses `TypeRef.member` with the builtin head and its canonical arguments.
`Initialization` holds the actual operands and `StopKind`. Changing
`..=` to `..` changes the value while preserving the type.

| Expression | Head | Type arguments in order |
| --- | --- | --- |
| `1 ..= 5` | RangeValue | Int64 |
| `1 ..= 5 /+ 1` | SliceValue | Int64, Int64, Int64 |
| `9:UInt64 .. 1:UInt64 /- 2` | SliceValue | UInt64, UInt64, Int64 |
| `..` | SliceValue | omittedBound, omittedBound, defaultAdvance |
| `0 ..` | SliceValue | Int64, omittedBound, defaultAdvance |
| `.. /- 1` | SliceValue | omittedBound, omittedBound, Int64 |

In [`val odd <- 1 ..= 5 /+ 2`](../design/RangedForAndGenerators.md#intervals-and-stepped-selections)
one construction completes into `odd`. Each loop has a distinct traversal
link. Its `RangeTraversal.selector` reads `odd` once. An inline range like
the one in [`copy_bytes`](#copying-the-two-byte-arrays) can instead use
`Source.constructed` directly. The [step operand](../spec/Iteration.md#choosing-the-step-marker)
contributes its effective value. For `/- d` this is the negation of d.
For a dynamic step, the [zero-step failure](../spec/Iteration.md#range-and-slice-values)
belongs to `Point.failures` on construction. That edge skips receipt into
the local and both traversals.

In [`m[.. /- 1, 3]`](../design/CollectionsAndBuiltinContainers.md#multidimensional-subscript-overloads)
one selector argument reaches the first axis and a scalar reaches the second.
The selected call connects each argument to its formal. The same open slice
can serve another axis without acquiring its endpoints in the saved value.
The graph assumes compatible types and supplied fields. Overload choice,
checking the step, resolving open bounds and advancement remain open.

## One cursor for two names

In [`for (name in ["Jo", "Lin"])`](../design/CollectionsAndBuiltinContainers.md#one-cursor-for-a-direct-loop)
the [literal](../design/CollectionsAndBuiltinContainers.md#static-array-literals)
keeps its established type `array[String, UInt32]` including the default
axis. A readonly loan in `Owner.static` supplies the opening call. Follow
`CallTarget.iterator` to the selected nominal
[`Iterable[String]`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#iterables-and-zipped-traversal)
and its `.iter()` family. A same-spelled free family cannot supply the
conformance. The selected result gives the concrete lexical cursor.
Each subsequent receiver uses `Source.result` of this opening call.
A live `RecordSelection.resultView` identifies the call site and activation.
Advancing that cursor updates the position the next test observes.
A second opening on the same array gets an independent cursor. Rebinding
a variable that supplied the array leaves the first cursor on its input.

| [Direct loop edge](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#direct-iteration-over-an-iterable) | Next operation |
| --- | --- |
| Cursor delivered | Call `.has_current()`. |
| False, including on `String[]` | Leave the loop. |
| True | Call `.current()` once. Its receipt initializes the fresh `name` binding before body entry. |
| Body completes or reaches bare `continue` | Call `.advance()` once, then test availability again. |
| `break`, outward return or escaping failure | Follow that exit's cleanup and destination, skipping advance. |

The [array contract](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#array-iteration)
gives each name a readonly String loan in the actual owner. Two equal
literals still occupy two slots. The registration factory needs its own
retained selection for each notice.
This graph assumes the conformance, typed literals and selected calls.
It leaves conformance checking, cursor execution and retention checks open.

## An initializer with an unused result

[Read.cod](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/launch/Read.cod#L20-L30)
calls `check_launch` even though no one reads `argument_count`. Both Read
and [the entry](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/launch/__main__.cod#L1-L6)
can read the same [host global](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#host-modules)
`argv`. A binding in `World` establishes a name. `ModuleLifetime.ready`
records which globals are ready to read. For this launch, take
[`@print`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#standard-exceptions-and-output)
as supplied in `Startup.freshTLS`. Read's `symbol from` gives it the identity
of `@print` and contributes no [entry default](../design/AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults).

On success the call prints the count and delivers it to the initializer.
A [failed assertion](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#standard-exceptions-and-output)
escapes this prefix with no [startup catch](../design/ModuleWorlds.md#recovering-a-module-initializer).
Shutdown then starts without that result or the entry call to `inspect`.
Its [deferred report](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/launch/Read.cod#L37-L47)
belongs to the procedure.

The [startup order](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#entry-and-lifetime)
can interleave A1, B1, A2. Both A fragments share their [top-level activation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#direct-lexical-access).
If each registers one module defer, [drain](../design/ModuleWorlds.md#cross-module-shutdown-order)
A2, B1, A1. Only reached, successful registrations count. The graph
records a supplied order and live evidence. It does not run startup.

## Receiving selected fields

[`message`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/builder/Message.cod#L49-L56)
prepares `saved` from `utf8_size(original)` before evaluating
`utf8_size(latest)` for `extended`. Swapping these two `UInt64` fields
would exchange [18 and 19](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/builder/README.md#freeze-a-message-before-reuse)
without changing a type. Follow `returnFields` through
cleanup to normal delivery. The wrapper receives two locals and prepares
its own pair. [The entry](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/builder/__main__.cod#L4-L9)
receives them by name, then as `original` and `latest` on a second call.
Each receiver links to a field in the caller's view of the result.

A [partial list](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap)
such as `{ val latest <- extended } := prepare_message(64:UInt64)` would
still require both fields. `FieldReception.scalars` has both saved
values and `deliveries` has one write. The [empty list](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/checkpoint/Probe.cod#L133-L137)
on [`copy_source`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/compiler/SourcePosition.cod#L17-L26)
leaves the saved `count` with no receiving write. The producer still
writes to `source`. [Revision](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/compiler/Revision.cod#L149-L152)
receives that count to size the line index.

## Which value reaches the column?

Follow the [three bound inputs](#which-offset-starts-the-line) through
[`source_position`](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/pcl/SourceStorage.cod#L9-L12).
After [successful cleanup](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists),
`FieldReception.producer` identifies the calling activation and site.
Take two live activations of `locate_source_position` at the
[same site](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/pcl/SourceStorage.cod#L37-L39)
with `abcdef\nXYZ` and line starts 0 and 7. The [Lean fragment](Position.lean) uses
field links 31 for `line` and 32 for `byte_column`.

| Calling activation | Offset | Saved by field | Fresh locals |
| --- | ---: | --- | --- |
| A | 9 | 31 → 2, 32 → 3 | `line` gets 2, `byte_column` gets 3 |
| B | 4 | 31 → 1, 32 → 5 | `line` gets 1, `byte_column` gets 5 |

A single result per call site could give A the column from B.
Each receipt keeps its own saved values. If A received `byte_column`
twice into different locals, both would get 3 from field 32. Field 31
would still hold 2 for this receipt.

[Another caller](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/workloads/positions/__main__.cod#L10-L12)
receives the column before the line. Its saved fields are `line` 2 and
`byte_column` 8. Follow each `Receiver.source` in the caller's contract.
The writes take 8 to `second_column` and 2 to `second_line`. Writing by
declaration position would print 8 then 2 instead of 2 then 8. These
are supplied observations of normal delivery. The argument proofs
stop at entry. The [delivery proofs](Core.md#does-a-prepared-line-reach-its-receiver)
start at the selected body with the original fresh locals for the write check.

[The next two assignments](Core.md#which-record-received-the-end-position)
read these fresh locals. A `RecordSelection.lexical` identifies an
ordinary record in a full lexical owner. A `ScalarTarget.field`
pairs that record with the selected member. Both
`ScalarDelivery.write` and `ScalarRead.payload` can use that target.
It cannot stand for a reference slot. In `locate_span`, the two
records in R can receive identical coordinates. The second loan
still determines whether the other record gets any writes.

## What still reads the payload?

In [the swap](../design/ConstructionAndAcquisition.md#receiving-overlap-and-diagnostics),
a and b hold 1 and 2. For `{ a <- second, b <- first }`, follow
`FieldReception.producer` to the call's `receiveFields` list. Select
existing destinations before the producer. A [yield](#two-yields-two-targets)
selects them after preparing its payload. Pair each scalar receiver with
its `ScalarDelivery` in receipt order, including repeated field selections.
Omitted fields have no receiving entry. Receiving writes require
successful producer completion and cleanup.

* With independent `val` results, `write` carries 2 for a and 1 for b.
  Neither entry needs another read of the original variables.
* With `views(a, b)`, neither borrow belongs in `scalars`.
  `copyFrom` into a needs a payload read of b and
  the other entry writes b. The reverse conflict also holds. In
  `{ val saved <- second, b <- first }`, even the fresh `saved` still
  needs that read of b. Readonly access would leave the conflict intact.
* With `{ ref x = first, ref y = first }`, both `borrow` entries select
  a. Their writes go to distinct reference slots x and y. Neither
  accesses a's payload. Two borrowed reads of a without a conflicting
  write are also allowed under ordinary lifetime and access rules.
* For existing `{ x = first, y = first }`, if both names select the
  same reference slot, both entries write it. They conflict even
  though both select a.

The [cross-entry rule](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap)
also covers two writes to one selected destination, even for saved bits.
Conflicting entries have undefined behavior. List order gives no final
value. A single transfer reading and writing its own target falls outside
this rule. The data assumes selected whole scalar locations and leaves
overlap analysis and execution open.

## Which region did this call return?

In [`build()`](../design/ConstructionAndAcquisition.md#result-bound-owners-and-ordinary-liveness),
the loan for `root` uses `Owner.resultField` with the field link for
`arena`. The result contract establishes this link even if `root` comes
first. Keep the [written order of preparation](#receiving-selected-fields).

```cod
{ own region storage:Graph <- arena, ref start = root } := build();
```

For one receipt, `FieldReception.owners` maps `arena` to R. Follow
`recordLoans` at `root` through `RecordLoan.present` to the node in R.
Reordering the receivers preserves both field links. `LiveCalls.regions` now shows
`storage` holding R. The borrow `start` depends on R for its entire use.

A second call at the same site can return another live region S with
the same schema. Pairing its node with R would pass a schema check
but violate the owner link. Follow each receipt's actual `RegionRef`
even when the call and field links coincide.

In `{ val n <- value } := make_number()`, the omitted `arena` still
appears in `owners`. Its `RegionHolder.resultField` identifies the
producer call and that output. Follow `copyFrom` to the managed scalar
in this live region. A `ScalarRead.payload` there can supply 42.
The normal exit's `releaseRegion` discharges the temporary holder after
the read. A later read of n still gives 42 from independent storage.

A [retained loan](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists)
to that scalar beyond release would lack a live owner. Discarding all
fields still owes release. The data assumes actual selections, reads
and cleanup outcomes. It leaves lifetime checking and execution open.

## Two diagnostics with one span

[`latest(session)`](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/workloads/bundles/Review.cod#L16-L21)
returns `ptr const Diagnostic in P`. Its [result contract](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists)
supplies the type and nullability. Follow `RecordReception.producer` to
the call and its destination. An empty history gives a successful
`RecordLoan.absent` with the actual region P and readonly access.
A failed call has no normal receipt. For a structural result, omitting
a receiver leaves the field in `FieldReception.recordLoans`, even for
an absent selection.

[Two registrations](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/workloads/bundles/Review.cod#L76-L92)
of `[4, 6)` take [separate snapshots](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/pcl/Session.cod#L59-L65).
The two `latest` calls give `older` and `newer` readonly
`RecordLoan.present` values. Their `RecordSelection.managed` entries
share one `RegionRef` for P and have distinct `TargetRef` values A and B.
Restoring the session history and editing the working diagnostic leave
both selections live. Follow them through `PreparedArgument.borrow` into
[`check_pair`](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/workloads/bundles/Review.cod#L24-L41).
The present arms bind `first` to A and `second` to B.
The [completed bundle](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/pcl/DiagnosticBundles.cod#L106-L150)
visits the newer registration first at this tie.

| [Bundle visit](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Parser.md#parser-library-api) | `saved` | `current` | `copy` |
| --- | --- | --- | --- |
| Third | B | B | A |
| Fourth | A | A | B |

Swapping the two findings preserves every endpoint and fails
[`original`](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/workloads/bundles/Snapshots.cod#L6-L9).
Its two `Source.referenceIdentity` expressions use `same` for
`saved is current` and `different` for `saved is not copy`.
Each keeps the left selection through evaluation of the right.
The [common owner](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#reference-identity)
is established for the targets through P. Storing the bindings together
would establish nothing about their targets. Neither comparison reads
the payloads or tests the owners at runtime.

This records supplied selections and checked place operands. Owner
checking, general expressions, absence outside regions (including
`null in here`) and execution remain open.

### Which issue reaches the observer?

[Visitor.lean](Visitor.lean) follows [`report_findings`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/Project.cod#L100-L110)
in the [second joint review](../design/CoDIR.md#second-joint-review-of-callable-signatures).
CoD v0.13.1 specifies [bundle order](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#parser-library-api),
[lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [allocation authority](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

**Existing data.** Both ordinary and nested `Signature` inputs use ordered
formal links. The nested `observe` has one input, `issue`. The double-brace
body binds it as `error`. Its `HereBody` records the four captures and its
own return destination. `LiveHere` identifies the supplying activation and
site. No wider callback or new graph representation is needed here.

**What is proved.** For any issue key, `sameIssue` delivers the same
readonly selection to both formals. [`collect_issue`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/bundled/pcl/DiagnosticBundles.cod#L24-L28)
also needs permission to allocate in P. A readonly grant suffices for
[`visit`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/bundled/pcl/DiagnosticBundles.cod#L137-L152).
`supplierKept` recovers the original supplier through the callback slot.
Given a renderer returning false, `refused` preserves the linked finding,
the earlier completions and the reported effects, then records the failed
assertion and enclosing release obligation for any remaining continuation.

**Run the examples.** Follow [Run the Lean graph](Core.md#run-the-lean-graph).
The last two lines show each retained payload and whether it has a note.
In the synthetic bundle, a terminal at byte 9 precedes two registrations,
both at byte 9, newest first. Only registration 2 has a denied access.
Substituting the
older loan for the newer keeps both messages and loses the note.

| Visit | Saved in project S | What happens next |
| --- | --- | --- |
| Three valid spans | `("!", false), ("same", true), ("same", false)` | Read both kinds of chain, their bytes and the note from S. Repeat lookup without P using a fresh writer. Each point is 2:3 with past 17. |
| Middle past 19, size 18 | `("!", false), ("same", true)` | One completed rendering. The next keeps the filename and colon, returns false before point initialization and triggers `assert rendered`. No third entry. |

The [line lookup](Core.md#which-writes-survive-a-failed-line-lookup)
also distinguishes empty starts (no writes) from `[0,7,19]` (point 2:3,
no past write). Both return false. Exchanging the distance inputs raises
`AssertionFailedError` inside the lookup and bypasses the callback test.

**Supplied facts.** Start with selected declarations, a live supplier,
an indexed client revision, a writer and successful allocations.
`Saved.finish` checks the proposed visit order against the collected keys.
[Retention](Core.md#which-owner-supplies-the-retained-finding)
copies under `[S -> N]` and matches the original issue in P. The
renderer's separate P and S both receive project S. O receives writer M.
Assume the filename and colon completed and that a successful lookup
finishes the remaining rendering, including any note. Completion keys
stand for those earlier writes. The failure observation precedes unwind.
Release is an obligation for `analyze` on exit. Physical cleanup, lifetime
checking, exceptional I/O, full output and command delivery remain outside
this example. [Recovery](https://github.com/e-wrks/cod/pull/1456) remains
separate. The input here is required.

## Which answer reaches the nested body?

[Supplies.lean](Supplies.lean) follows the two groups in
[`parse_source`](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Revision.cod#L217-L226).
Both are single-brace supplies. Each keeps its site and the live
`parse_source` activation. The return destination belongs to the
supplier under CoD v0.14.0 [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#direct-lexical-access).

| Invocation operand | Signature input | Group slot | Delivered as |
| --- | --- | --- | --- |
| [`scope`](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Formation.cod#L8439-L8446) | `from_file.dest` | 31 | Writable Bindings in W |
| `select` | `from_file.request` | 32 | Writable Request in N |
| [`entries`](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Discovery.cod#L411-L435) | `found.entries` | 33 | Readonly Bindings in D |
| `answer.parent` | `found.parent` | 34 | Saved Boolean |
| `origin` | `found.origin` | 35 | Readonly FileOrigin in D |

For these positional calls, `enter` checks each argument against the
ordered signature. A group slot refers to the corresponding formal.
The formal refers to a prepared argument by its own link. The inner
group reads slots 31 and 32 through its captures. Choosing by type alone
could confuse the two Bindings. Choosing by owner alone could exchange
the two D loans.

[Run the Lean graph](Core.md#run-the-lean-graph). The [parent entry](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/workloads/projects/graph/grammar/signatures/__modu__.cod#L4)
and [another client](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/workloads/projects/graph/Private.cod#L2)
both select `identify` from the same leaf. Only the former receives
`parent = true`, which matters to [private lookup](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Formation.cod#L2809-L2824).

* For a matching site, `advanced` proves that the nested invocation gets
  the current offer with the cursor already on the remaining answers.
  `failed` proves that a failed provider consumes one answer and skips
  invocation entirely.
* At the parent site, `delivered` checks both ordered handoffs for any
  destination, entries and origin targets, either Boolean and any suffix.
  `unresolved` still enters `found` but skips `select_group`. A separate
  synthetic sequence consumes a failed, unresolved and resolved answer
  in that order. A supply from a different activation cannot read
  these outer slots.

**Limits.** Supply the selected signatures, live groups, owner substitutions,
matched source roles, discovery answers and unresolved flags. The example
checks exact prepared modes. It stops at the inputs to `select_group`,
before projecting the origin's package and path or admitting any names.
Missing evidence and failed checks give `none`. It models neither assertion
handling nor unwinding. Preparing the two body literals themselves stays
open. [Production #1480](https://github.com/e-wrks/cod/pull/1480) compared
formation and copying of the wider signatures separately from invocation.

## Does the public name grant direct access to the leaf?

[Offered.lean](Offered.lean) continues the [third joint review](../design/CoDIR.md#third-joint-review-of-callable-signatures)
from those same two groups. Under CoD v0.14.0 [Public selectors](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Modules.md#public-selectors),
a parent interface can name private definitions along an explicit relative
path. The [discovery decision](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Discovery.cod#L382)
uses the written path, package and [resolved directory](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Discovery.cod#L249-L257).
The caller advances the cursor before invoking `found`. The Boolean
still comes from the answer just consumed.

[Run the Lean graph](Core.md#run-the-lean-graph). For a named ordinary
`using` item, `step` takes the request and destination from the outer
group. It looks up the delivered entries and origin separately. Lookup
starts with the original spelling in the provider's public table.

* `parentHit` proves the parent receives the leaf's private `identify`
  as `signature_id`. In `directMiss`, the first line of `Private.cod`
  receives `identify` through the public interface. Its second request
  still misses at bytes `[65,73)`, the [reported site](https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/workloads/projects/__main__.cod#L45-L47).
  The earlier binding survives. Both proofs leave any remaining answers intact.
* `bothOrders` pairs the local leaf with a synthetic sibling reached via
  `./../signatures2/Leaf.cod`. Both have a private `identify`. Only the
  local leaf supplies it, whether the permission bits are true then false
  or false then true. Dropping the slash after `signatures` grants too much.
* Under [Normal tails in a void context](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context),
  normal completion of each group continues in its invoker. A failed
  provider skips `found`, so even a wrong continuation there goes unused.
  An unresolved item reaches that continuation without looking up a name.

**Limits.** Supply the live groups, exact signature and owner roles as
above, resolved ASCII file paths in one project, request sites, provider
tables and unresolved flags. Check writable W and N grants and the two
normal continuation edges with no intervening cleanup. Only the named
family is projected. Assume the other items succeed and no local conflicts
arise. The example omits filesystem discovery, general admission, diagnostic
delivery and unwinding. It runs independently of production and the build.

## Which activation can mark the cap member?

[CapRelay.lean](CapRelay.lean) follows the [capability relay](https://github.com/e-wrks/cod-lang/issues/201#issuecomment-8310817134)
in the third review. [DefaultParsing.cod](https://github.com/e-wrks/cod/blob/dbcd98f8b85ee895886fbd19459eca212d1c3871/workloads/projects/writers/DefaultParsing.cod#L1)
asks for `P { @reject }` by name and `R {..}` by wildcard. Both reach
[Parsing](https://github.com/e-wrks/cod/blob/dbcd98f8b85ee895886fbd19459eca212d1c3871/bundled/pcl/Parsing.cod#L32-L35).
Only `@reject` is public under CoD v0.14.0 [Selecting cap members](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Modules.md#selecting-cap-members).

[Run the Lean graph](Core.md#run-the-lean-graph). [default_cap](https://github.com/e-wrks/cod/blob/dbcd98f8b85ee895886fbd19459eca212d1c3871/compiler/Formation.cod#L5167-L5185)
supplies the original bodies. [select_symbols](https://github.com/e-wrks/cod/blob/dbcd98f8b85ee895886fbd19459eca212d1c3871/compiler/Formation.cod#L6722-L6771)
forwards both for a name. A wildcard forwards `accept` through
`all_symbols` first. Each `PreparedArgument.hereBody` retains the
same activation and literal site under [Direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#direct-lexical-access).
The relay checks the complete ordered lists after mapping each declaration's
owner roles into the same context. Changing only the last D to N fails
even though the first two inputs still match.

[public_member](https://github.com/e-wrks/cod/blob/dbcd98f8b85ee895886fbd19459eca212d1c3871/compiler/Formation.cod#L6575-L6621)
uses the same positional entry operation as `found`. The two D loans
remain readonly. The supplier's captured layer carries its own
[allocation authority](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Storage.md#owner-qualified-construction).

| Actual | Formal | Local slot |
| --- | --- | --- |
| Current site in N | `selector` | 41, selector |
| Declaring key in D | `origin` | 42, origin |
| Selected requirement in D | `offered` | 43, member |

* Adding private `@active` before `@reject` invokes unary `absent`
  and then delivers the later selector to `accept`.
* Two supplies at the same site reach separate captured layers.
  A different grant in the same region cannot authorize the mark.
* A synthetic second layer competes for `@reject`. Wildcard traversal
  reports the conflict once without invoking either body. It visits
  the other public names with the original wildcard selector.

**Limits.** Supply resolved signatures, owner correspondences, live
captures and ordered rows with one entry per spelling per layer.
The observation ends at the requested mark, absence entry or conflict.
It omits duplicate mark detection, storage, diagnostics and unwinding.
Only these required readonly product inputs and void groups are covered.
Production invocation and self-hosting have separate evidence.

## When can the targets be compared?

In [`sameTarget`](../design/RegionalAndLexicalStorageRefactor.md#reference-identity-and-the-is-operator),
`a` and `b` borrow declarations through independent owner parameters
L and R. For `L is R && a is b`, the entry point holds
`Operation.test` with condition `Source.ownerIdentity .same L R`.
Its two ordinary exit paths suffice for short-circuiting.

| [Owner test](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-and-testing-an-owner) | `yes` path | `no` path |
| --- | --- | --- |
| `L is R` in `L is R && a is b` | Return `a is b` | Return false |
| `L is not R` in `L is not R \|\| a is not b` | Return true | Return `a is not b` |

Only the equality path reaches `Source.referenceIdentity`. It can use L
as the shared owner and the two input places as ordered operands.
Reversing the exits of the first test would reach the comparison
precisely when the owners differ.
In `a is b && L is R` the [comparison](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#reference-identity)
comes too early. Neither edit admits an implicit guard.

Two regions can hold the same model of declarations at equal offsets.
Their distinct `RegionRef` values take the false path in `sameTarget`
without comparing targets. Within one region, two distinct `TargetRef`
values still give false, this time at the target comparison. Two loans
of the same declaration there give true. Both correct and reversed
edges can be represented. Checking the facts on every incoming path
and executing the tests remain open.

## Which owner did the producer select?

[`select`](../design/ParameterUnification.md#when-the-result-chooses-its-owner)
takes a flag and `Roots[X,Y]`. True selects `pair.before` in X and
false selects `pair.after` in Y. It returns
`[const owner N within (X,Y)] ref const Tree in N`. Only X and Y
occupy ordinary positions in `Parameters.binders` and `Call.substitution`.
The selected signature's `Result.bounded` introduces N through a
`Link .resultOwner`. Its `Owner.bound` use resolves inside that payload.
The [bound](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#declaring-the-result)
is nonempty. `(X,Y)` and `(Y,X,X)` admit the same actual owners.
A caller cannot request `red -> N`.

In [`compare`](../design/ParameterUnification.md#when-an-owner-name-is-already-in-scope),
follow each successful call to `Receipt.openOwners`. Open every binder
in the result. For a, the `Completion.normal` loan and
`LocalValue.storage` both use `Owner.opened a N`. For b both use
`Owner.opened b N`. The first receipt records the written `Name` N1
and its span under N. The second records N2 under N. Omitting the name still
opens a fresh owner. `RecordReception.loan` supplies the actual region,
target and readonly access for each invocation.

| Actual X, Y | Flags | a in N1 | b in N2 | `N1 is N2` |
| --- | --- | --- | --- | --- |
| red, blue | true, false | red, tree A | blue, tree B | false |
| red, blue | true, true | red, tree A | red, tree A | true |
| red, red | true, false | red, tree A | red, tree C | true |

The two openings remain distinct in every row. Replacing N2 with
an [existing N1](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-and-testing-an-owner)
requires proof of equality at that binding. The same published bound
or two observed red results cannot supply it. A static proof that X
and Y coincide reduces the bound to one owner and permits reuse.
On the equality path in `compare`, `Operation.initialize` binds c to b
under a's fixed owner without opening an owner or repeating the test.
Only then does `sameAtom(a, c)` read and compare the two atoms.
Equal atoms establish neither shared ownership nor target identity.

In [`preferLongLived`](../design/ParameterUnification.md#refining-the-lifetime-guarantee),
X outlives Y. Test `N is X` while both are live. The true path returns
a under X. The other path returns `pair.before`. A later test cannot
revive an expired loan. Opening N grants no allocation authority,
transfers no ownership and extends no lifetime.

## Which two trees share an owner?

[`readPair` and `span`](../design/ParameterUnification.md#which-two-trees-share-an-owner)
both return a `Roots` view. Follow the
[declared result](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#declaring-the-result)
in the caller's effective signature. `Result.bounded` has a first
binder and any peers. The two owner arguments in `TypeRef.member`
identify which binder each component uses.

| View received | Published payload | Before | After |
| --- | --- | --- | --- |
| a from the first `readPair` | `Roots[N,N]` | (a,N) | (a,N) |
| b from the second `readPair` | `Roots[N,N]` | (b,N) | (b,N) |
| p from `span` | `Roots[L,R]` | (p,L) | (p,R) |

Each pair in the table is an `Owner.opened` key. Both links belong
to the receiving world. All three name tables are empty. L and R
stay separate even when both bounds are (X,Y) and one delivery
puts both trees in X. The keys identify static bindings. Separate
activations can reuse the keys with different actual regions.

For a hit then a miss, follow `FieldReception.recordLoans` to
two distinct cached trees in X with atoms 41 and 41 and two fresh
trees in Y with atoms 43 and 41. With live loans `sameAtom` is
admissible within each pair, giving true then false. Forwarding
one whole result with `return readPair(...)` preserves the
shared owner through `Source.result`. A wrapper can use its own
repeated binder for that promise.

In `span`, the two `prepareField` operations take `a.before` and
`b.after`. Promising one N would require proof of sharing at
the second field. Taking `a.after` instead supplies that proof
and leaves both calls intact. Conversely, publishing only L and R
on `readPair` loses the unconditional comparison even for a hit.

The crossed trees both have atom 41. For distinct X and Y an
unguarded `sameAtom(a.before, b.after)` lacks the required common
owner. In `equalIfShared(p)`, U and V stand for the two component
owners. `Operation.test` on `Source.ownerIdentity .different U V`
takes the true edge to `return false` without reading either atom.
Only the other edge reaches `sameAtom`. These are supplied paths
and outcomes. Checking equality evidence and executing calls remain open.

## When does the reader supply H?

In [`pick`](../design/ParameterUnification.md#choosing-a-reader-once),
the caller saves one reader and calls it twice. Both forms of the
[public contract](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#opening-an-owner-on-a-returned-reader)
put the receiver in G and give the action the Parsing cap. Follow
`Storage.actionView` to its `ActionContract`. The placement of
`Result.bounded` determines which successful delivery opens H.

| Binder on | Receiving `saved` | Receiving x and y from `saved()` |
| --- | --- | --- |
| Factory's `Signature.result` | `Receipt.openOwners saved {}` | Ordinary initialization of both loans under `Owner.opened saved H` |
| Reader's `ActionContract.invocation.result` | `Receipt.initialize saved` | Separate openings `Owner.opened x H` and `Owner.opened y H` |

In the first row the return of `a` supplies A for H, say red.
`LiveAction.opening` records the delivering `Caller` and red's
`RegionRef`. Forwarding through `LiveCallable.action` keeps both,
even if the next caller has a local with the same index. Selecting
`a` again at another call site can yield the same red, receiver and
code with a different opening. The calling activation and site identify
the caller here. Repeated visits to that site can share this key.
The receiver stays in G throughout. Each `Invocation.action` has its
own incoming bindings.

The two `RecordReception` loans can select distinct trees in red.
With both loans live, `sameAtom(x, y)` can compare 41 and 43, or
two occurrences of 41. Keeping one target with the reader in place
of the owner would turn the first comparison into a match.

In the second row `LiveAction.opening` stays absent. Only a successful
invocation supplies H. The two loans can select red then blue. Even
red twice establishes no shared-owner guarantee for this contract.
An [owner test](#which-owner-did-the-producer-select)
can establish equality on the path that needs it.

This observation covers one H on a live reader with a checked contract
and regional owners. Overload choice, membership and lifetime checks
remain open.

## Which owners can abc supply?

In [`parse(input, abc)`](../design/ParameterUnification.md#carrying-an-owner-set-through-a-reader),
start with distinct X, Y and Z. Suppose the reader supplies a tree in
Z. Retaining only Z would lose two possibilities before the next
invocation. Taking only the first contribution would exclude this
success.

Follow [`ab <|> c`](../design/ParameterUnification.md#union-at-choice)
through `Call.explicitArguments`. Each `Argument.formal` leads to the
receiving action contract. The `offered` link on `Operand.action`
selects the reader's own contract in `World.actionContracts` before
adaptation.

| Call | Published inputs contributing to the set | Established bound |
| --- | --- | --- |
| `a <\|> b` | exact X and exact Y | X, Y |
| `ab <\|> c` | X, Y from ab and exact Z from c | X, Y, Z |
| `parse(input, abc)` | X, Y, Z from abc | X, Y, Z |

If X and Z coincide the last two bounds contain only X and Y.
Reversing a and b preserves the set even though the reader tried
first can change the outcome.

Each choice returns an action whose invocation publishes the combined
`OwnerBound.members`. Its construction selects no tree. The set parameter
of [`parse`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#collecting-producer-bounds)
has its own `Signature.ownerSets` link. Only B and G occupy ordinary
positions. The reader's N and the result's R are distinct result binders
with `OwnerBound.parameter` pointing to the same S. Even a singleton S
cannot be used as the owner of a loan.

In the [returned view](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#lexical-record-results)
`Parsed[B,R]`, B is the source owner and this R is Z. The reader's
receiver stays in G. Follow the [four components](../design/ActionReceiverConstraints.md#one-grammar-fresh-owners-on-each-call)
in one `FieldReception`. Its `recordLoans` keep the source and the
selected tree. Its `scalars` save first and past. This single view
has no receiving list. After a writable alias changes the tree's
past from 7 to 9, `ScalarRead.payload` on the selected
[field](Core.md#which-record-received-the-end-position) observes 9
while `three.past` still holds 7.

The bounds, successful selection and later read are supplied.
Inference, inclusion checks and running the alternatives remain open.

## Which reader supplies the tree?

Keep the same inputs but give [each its own set](../design/ParameterUnification.md#what-if-two-inputs-both-mention-s).
The left action promises a tree in X or Y, establishing S. The right
promises Z, establishing U. Assume all three owners are distinct.
Follow the returned action to `ActionContract.invocation.result`.

| Expression | Bound on the invocation's result | Possible owners |
| --- | --- | --- |
| `ab *> c` | `within U` | Z |
| `ab <* c` | `within S` | X, Y |
| `ab <\|> c` | `within (S \| U)` | X, Y, Z |

Both [sequences](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Monad.md#other-combinators)
require two successes. The first row lets a consumer receive the loan
in Z. Collecting both inputs under one name would lose that guarantee.
In the second row the left target survives the call of c. The last
row gives the same bound as [single-set choice](#which-owners-can-abc-supply).

`OwnerBound.union` takes at least two [established terms](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#collecting-producer-bounds).
Each `UnionTerm` names a set or lifts an owner to a singleton.
Order and repetitions leave the bound unchanged. On an input,
`within (S | X)` requires an inclusion check. It supplies no
contribution to S, even if the offered bound is exactly X and Y.
The signature still needs a direct source for S.

## Which signature supplies the input?

Follow [Requests](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/workloads/rules/Requests.cod#L24-L35)
from `(using_ <|> import_) >>= module_name` to the predicates in
`token(initial, following, "module name")`. Each level uses the
[shared signature](../design/CoDIR.md#share-semantic-callable-signatures).
The links below belong to the receiving world. These examples follow
CoD v0.13.1.

* **Two selections.** On `a1.`, [token](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#rune-predicates-and-lexemes)
  needs `following` to accept the digit. The two `Input.function`
  contracts each have a positional Rune input and a Boolean result.
  Only the enclosing procedure needs the parsing context and rejection
  exit. The [lexer](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/compiler/Lexer.cod#L177-L181)
  supplies both functions directly to [rune_end](#which-predicate-gets-the-first-rune).
  The [forwarding overload](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/bundled/pcl/Parsing.cod#L224-L250)
  passes `accept` twice to the three-input `token`. Once `head` accepts
  the first Rune, that procedure passes `tail` twice to `rune_end`.
  Two argument links can use `Operand.forwarded` with the same input
  link to read the retained function in the enclosing activation.
* **Distinct operation families.** [The declarations](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/bundled/monad/Operations.cod#L7-L20)
  put M on each knowhow. Its `OperationContract` retains the promised
  family and signature. For a prerequisite follow `CallTarget.required`
  to the requirement. For the concrete choice and bind in Requests,
  `CallTarget.operation` carries the demand with `CapRef.declared` Parsing.
  Keep the two family keys distinct. At preparation the call link
  reaches `Interpretation.calls` and the selected family interpretation
  and method in [Rules](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/bundled/pcl/Rules.cod#L34-L81).
* **One witness per continuation.** For [bind](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#passability-at-an-action-parameter),
  follow `Argument.formal` to `k` and its `Input.qualifiedAction`.
  Its producer is `Result.parameter A`. The one positional input in
  `k`'s invocation uses `Input.witness P`. Follow the offered contract
  on `Operand.action` through `World.actionContracts` to the invocation
  and its actual formal in `World.inputs`. In Requests this is the
  Boolean input of `module_name`.
  In [scoreAndScale](https://github.com/e-wrks/cod-lang/blob/v0.13.1/design/ActionReceiverConstraints.md#can-one-monad-handle-a-view-and-a-value-in-the-same-chain)
  the first witness borrows fresh `Hit[G]` slots through a readonly view.
  The next takes independent `UInt64` bits. P is private to the qualified
  input. A caller cannot fill it with `where`. The public substitution
  in binder order carries A, B, X, Y and G.
  Each of X and Y can be empty. Their union belongs to the returned
  action's invocation. Construction alone invokes neither child.
* **Two possible owners.** For [choice](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Monad.md#invocation-contracts-under-composition)
  the public substitution carries A, X, Y and G. For two readonly tree
  loans, each offered invocation retains its own bound. A
  `GenericActual.result` can carry their [combined result](#which-owners-can-abc-supply)
  bounded by (L,R). Each successful invocation opens N afresh. Choosing
  L once leaves R possible next time. G fixes the receiver placement at
  construction.

`PreparedArgument.action` keeps the live selection through preparation.
The stored `Requests.head` field uses `Storage.actionField`. A rebind
via `Assignment.action` still needs to meet that field's contract.
A synchronous `here` input instead retains its supplying activation
and [exit destinations](#a-callback-after-cleanup). Neither the cap
nor an empty set of departures can substitute for that evidence.

These are data paths. The [private receiver](https://github.com/e-wrks/cod/blob/eb99026f9041c28ff092572d19116371beabc08a/bundled/pcl/Rules.cod#L7-L19)
stores the continuation through a formal pack. The graph still lacks
that pack and its correspondence with P. Passability, capture-avoiding
substitution, binder correspondence, implementation and rebind checks,
and overload ranking remain open. One call can supply the same owner
twice. An implementation requiring a shared owner would fail a second
call with independent owners. The [five judgments](../design/CoDIR.md#what-can-each-judgment-solve)
differ in which roles may vary. No expected result breaks an overload tie.

## Which predicate gets the first Rune?

[Spelling](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/workloads/predicates/Spelling.cod#L10-L24)
passes two [function values](../docs/Glossary.md#function-value) to
[`rune_end`](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/bundled/pcl/RuneInput.cod#L10-L23).
Both have contract `func(Rune) -> bool`. On
[`!界🚀🚀界`](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/workloads/predicates/__main__.cod#L5-L7) at [1, 15),
`initial` accepts 界 and `following` accepts 🚀. The byte boundaries
after the first three accepted scalars are 4, 8 and 12.

| Function for `head` | Function for `tail` | Expected past | First refusal |
| --- | --- | ---: | --- |
| `initial` | `following` | 12 | Second 界 |
| `following` | `initial` | 1 | First 界 |
| `initial` | `initial` | 4 | First 🚀 |

1. Each `Operand.function` has its own `NameUse`. In the supplying
   interpretation, `Argument.slot` keys `Interpretation.functions`.
   The saved `PreparedArgument.function` retains the selected
   `FunctionValue`, including the family interpretation and method.
2. In the elaborated world, follow `Argument.formal` to the named
   `head` or `tail` input. Its `Input.function` signature has one
   unnamed input. `FormalSite.unnamed` retains the type span of
   `Rune`. The name `r` belongs to the selected implementation alone.
   The [label lookup](Position.lean) only considers written names.
3. At entry, `Activation.invoked` holds a `LiveCallable.function`
   under each formal link. At `head(value)` and `tail(value)`,
   `PreparedTarget.function` follows `CallTarget.function` to the
   corresponding holder. `Invocation.direct` uses the retained
   family and method as `DirectTarget.lexical`. Looking up `initial`
   again inside `rune_end` would lose the caller's choice.

[Names](https://github.com/e-wrks/cod/blob/b2ac3a7d27424fdc52e067afef06ac4bd218dfa8/workloads/unicode/Names.cod#L14-L17)
legitimately passes `symbol` twice. Two argument links and two formal
links can retain the same selection. The middle call consumes · at
[7, 9) in [`总价2·税率`](https://github.com/e-wrks/cod/blob/b2ac3a7d27424fdc52e067afef06ac4bd218dfa8/workloads/unicode/__main__.cod#L5-L8).
The three expected ends are 7, 9 and 15.

The [first joint signature review](../design/CoDIR.md#first-joint-review-of-callable-signatures)
uses these links for CoD v0.13.1 [function values](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#callable-selection-and-storage).
A [functor value](../docs/Glossary.md#functor-value) also needs a receiver.
An action retains its own selection. A `here` input needs the supplying
activation. This example accepts only receiverless function values.

### Run the predicate checks

From `ir/` with Lean 4.37.1, run [Predicates.lean](Predicates.lean).

```sh
(
  set -e
  out=$(mktemp -d)
  trap 'rm -r "$out"' EXIT
  lean -DwarningAsError=true -o "$out/Graph.olean" Graph.lean
  LEAN_PATH="$out" lean -DwarningAsError=true Predicates.lean
)
```

Expect `some (12, 1, 4)` in table order. The last two runs exchange
the selected values and repeat the first value at the original argument
sites. Both edits preserve the two nested types. Reading only the head
slot would give `some (4, 1, 4)`, hiding the error on the last two runs.

* `tied` checks the [overload boundary](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#overload-resolution).
  With two closed methods matching the single Rune input, `pick`
  returns no selection regardless of their results. Only after finding
  one input match does it check function kind, Boolean result and effects.
* `retained` checks preparation, entry and both calls for **any** two
  function values at the Spelling sites. Each invocation gets its
  original family, interpretation and method. The two values may agree.
* `bothTail` starts after [token](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/bundled/pcl/Parsing.cod#L224-L242)
  has accepted the first Rune. Its two forwarded operands read the
  same tail holder. Sending the second one from the head holder would
  break this theorem while leaving all three Spelling results intact.
* `threeEnds` checks the concrete selections through the loop. Each
  accepted Rune advances to its supplied past. A refusal returns the
  current byte offset before that advance.

The Lean example takes the local declarations, resolved bindings,
family interpretations, call sites and closed candidates as given.
It uses the relevant entries of `World.inputs` and the argument map
of `Interpretation.functions`. The invocation sites are already
classified as calls through formals. The source loan and range are
valid. The four [decoded](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/bundled/pcl/RuneDecode.cod#L9-L17)
scalars, their byte boundaries and the two predicate bodies are supplied.
The check does not derive source resolution, general compatibility,
UTF-8 decoding, parser rejection or cleanup. The [lexer's predicates](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/compiler/Lexer.cod#L158-L180)
have different bodies. Production verification remains independent.

## Which receiver produces the batch?

The [archive policy](../docs/IdiomaticCoD.md#retain-an-archive-policy-in-its-owner)
binds `func locate in desk = shelf_for_batch · filing_batch`.
A [functor value](../docs/Glossary.md#functor-value) borrows a receiver.
The [function value](#which-predicate-gets-the-first-rune) path alone
would lose which object to invoke.

1. Prepare `shelf_for_batch`, then `filing_batch`. Each bare name
   supplies a [singleton request](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#owned-callables)
   in desk. Follow `Source.singleton` through `CallableSource.receiver`
   to `Operation.selectFunctor`. Each `Operand.functor` names its
   selection. `PreparedArgument.functor` saves the actual receiver,
   access, family interpretation and selected function method.
   Entry retains both as `LiveCallable.functor`. If the factory cannot
   reserve the composite, neither field is initialized.
2. Both operands have function contracts. The selected
   [member](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Monad.md#function-and-procedure-layouts-of-composition)
   carries `TypeArgument.callable .function`. The
   [factory and constructor](https://github.com/e-wrks/cod/blob/b2ac3a7d27424fdc52e067afef06ac4bd218dfa8/bundled/monad/__modu__.cod#L166-L180)
   take outer then inner, although the product declares inner first.
   Each `InitialPlace.field` identifies the member initialized by
   `Assignment.functor`. Neither stage runs during construction.
3. The factory returns a reference to the composite. Selecting its
   call operator via `Source.result` gives the lexical holder `locate`
   a third receiver. Its `Storage.functorView` and each backed
   `Storage.functorField` reach their respective `FunctorContract`
   with an owner and an invocation signature.

| In the same desk | Selected receiver | Input | Expected result |
| --- | --- | --- | --- |
| `locate` | Composite C | `ReportId` 171080 | `ArchiveShelf` 17 |
| C’s `outer` | `shelf_for_batch` | `FilingBatch` 171 | `ArchiveShelf` 17 |
| C’s `inner` | `filing_batch` | `ReportId` 171080 | `FilingBatch` 171 |

Each `StoredFunctor` observation uses one `RegionRef` for C and the
selected receiver. Their `TargetRef` values are distinct. It describes
the [resolved selection](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#executable-identity-in-graph-nodes)
when reading the field. It prescribes no tag encoding.

For [`self.outer(self.inner(id))`](https://github.com/e-wrks/cod/blob/b2ac3a7d27424fdc52e067afef06ac4bd218dfa8/bundled/monad/__modu__.cod#L182-L184),
`CallableSource.read` selects the outer field first.
`CallAttempt.preparing` retains that `DirectTarget.functor` while
the inner call runs. Only its normal result supplies the pending
argument via `Source.result`. Calling outer first would give it a
report ID where it needs a batch. An inner departure skips outer.

The example assumes the checked function member, successful construction
and live receivers in desk. It leaves the action overload, authority
and lifetime checks, tag resolution and execution outside.

## One pair of readers in two sessions

[`prepare`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/actions/Frame.cod#L85-L106)
stores two actions in `Readers` in G. The [binding call](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Monad.md#binding-one-argument)
uses [`BoundValue`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/bundled/monad/__modu__.cod#L186-L201).
Its `target` retains the selected action. A bits transfer saves the limit
of three. Rereading `settings.limit` after it becomes zero would make
the first reader reject a valid three-byte payload. Two `LiveAction`
values can share code with distinct receivers. The `Fixed` reader
has the same length contract and consumes no input.

In [`frame`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/actions/Frame.cod#L33-L50),
`length` and `body` are lexical views of selections that outlive
`prepare`. Between them, `after_count` uses its [live supplier](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#direct-lexical-access).
The [nested call](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/actions/Frame.cod#L108-L119)
reuses both actions under the same [cap](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#asserting-and-forwarding-a-cap)
with its own [`@active` and `@reject` installations](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/bundled/pcl/Parsing.cod#L32-L75).
Saving the outer session with the receiver could advance the
wrong cursor. `Invocation.action` carries the active supplies separately.
The graph assumes checked selections and live targets. It does not
execute the calls or establish restoration at byte one.

## Three live regions

[`frames`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/actions/Frame.cod#L102-L127)
owns the grammar in `g`. Two nested [`apply` calls](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/workloads/actions/Frame.cod#L64-L83)
borrow those readers and each receive a `ParseRun` in `run`. They share
the local declaration but have distinct activations and `RegionRef` keys.
Width alone cannot identify an instance. The grammar can use the same
width as either run.

Follow [`fresh_run`](https://github.com/e-wrks/cod/blob/2a9d3e742eac09b785b29d9315dd0146b4ca500f/bundled/pcl/Run.cod#L6-L26)
through its [acquisition](../design/ConstructionAndAcquisition.md#region-construction-and-named-root-initializers).
A rejected width leaves no new obligation. After acquisition, failure
building `issue` releases the unfinished region including `session`.
If cleanup cancels an [owning return](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-failures-and-return-state),
the pending result must be released. Neither path initializes the caller's slot.
The outer run and grammar still need their own cleanup on unwind.

On [successful delivery](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists),
`Receipt.initialize` takes the same region into that invocation's `run`.
The inner 64-bit run can then retire while the outer 32-bit run and
`g` remain live. The map records who owes release. It does not
establish that cleanup runs exactly once.

## Two children and one shared selection

In [`assemble`](../design/NestedRegions.md#which-operation-does-the-author-need),
the writable `pkg` and readonly `source` are borrowed inputs. Given allocation
authority in `pkg`, each [`pkg <- source`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#transfer-into-a-borrowed-region)
uses `embedRegion`. Success initializes `x` and then a distinct `y`. Failure
on the second transfer leaves `x` live and delivers no `y`. Both `Entry`
constructions in `pkg` bind their [`tree` fields](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#borrowed-region-fields)
to `x`. The writable slots require readonly children of the immediate
container `Owner.regionInput pkg`. A loan into `x` has owner
`Owner.resource x`. Equal contents in `y` cannot satisfy that owner.

In `LiveCalls.borrows`, the two stored slots have different offsets in
`pkg` and the same `RegionRef`. Read `region m = last.tree`, move the package
backing, then bind `last.tree = y`. The local `m` still selects `x`.
Follow its `RegionLocation.embedded` to the parent and the parent's
current `BackingRef`. The stored selection uses the parent width.
Internal edges use the child width. Only the outer region carries a
`RegionHolder` for release. These records assume valid offsets, containment
and lifetimes. They do not execute relocation or rebinding.

## Two roots, one correspondence

Continue [`assemble`](../design/NestedRegions.md#which-operation-does-the-author-need)
at `archive <- pkg` with both trees still selecting `x`. A `LiveEmbedding`
links the activation and operation to `pkg` and the new package inside
`archive`. Each evaluation has its own [correspondence](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#transfer-session).
A second transfer can copy the same source into a different child.

Follow the observed [edges](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#mapping-selected-edges)
in `MappedFields`. The root `last` and the successor of `first` use one
`targets` entry. Both `tree` fields use one `children` entry for `x`.
The lexical borrow of `y` survives in `LiveCalls.borrows` but contributes
no root. Binding `last.tree = y` would require a second child pair.
The back edge `last.next = first` can reuse the entry for `first` even
while that target is [unfinished](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Transfer.md#joint-initialization-and-failure).
Clearing both roots leaves two absent edges and empty maps despite the cycle.

The records describe observations during transfer. They do not compute
reachability, check that distinct sources have distinct destinations,
establish readiness or execute publication. Session evidence ends on exit.

## Two writers, one filename

In [`publish(draft, path, …)`](../design/ConstructionAndAcquisition.md#platform-options-for-publication),
`PublishInputs` identifies the five formals. Follow `Call.explicitArguments`
in [written order](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).
An omitted option has no supplied value. Its default remains open.
An explicit `false` supplies a value. Even on Linux, evaluating
`choose_policy() -> windows_write_through` can fail. Follow that producer's
failure edge. `PublishExit.argumentFailed` records the interrupted argument.
The caller still owns `draft` absent an earlier transfer.

On [entry](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Regions.md#publishing-a-private-graph),
`RegionHolder.publishing` takes the same builder. Normal and
exceptional exits both owe its release. In the [competing writers](../design/ConstructionAndAcquisition.md#when-synchronization-fails-after-publication)
case, follow `PublishExit.consumed` by activation, call and builder.
Finding `versions/v2.dbmr` alone cannot identify the winner. A quota
refusal during the private flush gives `failedBeforeInstall` with
[`DiskSpaceExhaustedError`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#standard-exceptions-and-output).
After installation, the same refusal during synchronization gives
`syncFailed` with `PostPublishSyncException`. This writer installed the
complete image. Synchronization remains unconfirmed.

Keep the subtype catch before `IOException` in `Call.failures`.
`Raised` refers to the original exception object. The data assumes the
provider outcome and checked routes. It does not execute installation,
inspect native errors, select a catch or establish exactly one release.

## One placement for two owners

For [`build_index(part, sink, id)`](../design/SymbolicDynamicScope.md#go-process-launch),
`CallTarget.launch` keeps the target swarm place alongside the entry family.
Follow `Argument.formal` to the consuming region and handle inputs.
The scalar `id` needs no ownership transfer.

Each [provider placement](../design/ActorChannels.md#declaring-a-swarm-providers-handoff-operations)
has its own `LaunchPlacement`. Suppose one permits only the region and
another permits only the handle. Combining those rows would promise a
child that can receive both without any such placement. A successful
`PreparedTarget.launch` needs one row with both argument links. The
example uses supplied provider methods and placement conditions. It
leaves their declaration form and compatibility checks open.

Even two swarms of the same provider type have distinct `SwarmRef`s.
In `LiveLaunch`, the child borrows the actual target. On handoff the
region holder changes from the launcher's local to the child's input.
The [releasing swarm](../design/ActorChannels.md#swarm-ownership-and-region-release)
stays the one recorded at acquisition and must match the target. A
swarm-independent handle keeps its own release contract.

Reading an installed `@amount` of 7 can supply 7 as `id`. The launcher
retains the installation. The child starts with [fresh TLS](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md#launch-and-completion)
even on a reused worker. The records assume a successful handoff and
initial supplies. They leave scheduling and failed handoffs open.

## A packet of keys

The [coordinator](../design/ActorChannels.md#process-local-regions-pool-bound-regions-and-packets)
sends keys to a worker that uses its own index. Follow `PacketSend.site`
to `sendPacket` and its local `PacketEndpoint.message`. At selection the
source must be an owned [ordinary region](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md#ownership-and-transfer).
The coordinator's swarm index is ineligible even within that swarm.
A [completed outbound transfer](../design/RegionalOwnership.md#post-send-state-without-implicit-null-dereferences)
ends sender access. Ordinary loss cannot restore it.

`PacketReceive` uses the receiver's own endpoint. Incomplete or invalid
[private storage](../design/ActorChannels.md#regional-transport-over-akcp)
still needs cleanup. Only `validated` identifies a whole region for
the receiving local. A worker returning results sends another packet
under its application's contract.

Normal [send feedback](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md#typed-messages)
leaves delivery unknown. A systemic fault concerns subsequent sends.
Its ownership consequences remain open. These observations assume eligibility
and validation. They leave endpoint syntax, timing and backpressure open.

## Finishing one Actor

In [`scan_partition`](../design/ActorChannels.md#finishing-the-current-actor),
withdrawal leads to a call with `Completion.bottom`. Follow the selected
method to `Implementation.actorDone`. The request bypasses ordinary
catches and has no edge to `scan_remaining_rows`. The same bottom result
on [`os.exit`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#host-modules)
with `Implementation.hostExit` terminates the hosting process directly.

Key `LiveCalls.children` by the entry activation, even when a deeper
invocation requests [completion](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Concurrency.md#launch-and-completion).
That child's `ActorDrain` retains the requesting call and entered scopes.
A sibling scanning another partition stays `running`. Follow each
`Cleanup.deferred` to its registration in the indicated activation.
If `close_cursor` fails, its [pending failure](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-failures-and-return-state)
belongs to the inner scope. The caller still owes `release_claim`.
Cleanup failures have their own handling routes.

At the application root, suppose B1 requests completion in the
[startup order](#an-initializer-with-an-unused-result) A1, B1, A2 after
both reached fragments register work. Record `shutdown` with cause
`actorDone`. Local cleanup precedes the module drain B1, A1. Skip A2
and the command body. A successful drain finishes the command successfully.
The data assumes entered scopes and actual registrations. It leaves
catch matching, failure aggregation and execution of the drains open.

## Two registrations at one site

With `count = 2` in the [batch loop](../design/ExceptionControl.md#deferred-work-and-accumulation),
`defer consume(i)` registers two calls at one site. Each `LiveRegistration.call`
keeps its own `PreparedCall`. Read `ScopeDrain.remaining` from the front
to find `begin_cleanup()`, `consume(1)`, `consume(0)`, then `finish_batch()`.
Looking up saved arguments by site would lose the 0. Module registrations
use the same entries in [registration order](#an-initializer-with-an-unused-result).

A [plain deferred call](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
saves the direct target and prepared inputs once. A loan keeps its selected
target. The owner must survive the use. A direct procedure uses the bindings
active at invocation. A `delayed` entry retains the site of a block or handler.
Moving the loop's read of `i` into a delayed block would outlive the index.

Consider `defer f(saved -> packet)` after `defer finish_batch()`, using
[the two defaults](#who-owns-the-region-before-the-body-starts).

* If `mark(2)` fails during registration, `preparationFailed` retains the
  selection of `saved`. No call to `f` joins the drain. With no other
  transfer, the caller still owes release and `finish_batch()`. An escaping
  failure here goes in `ScopeDrain.departure` as `bodyFailure`.
* Success saves the region identity and the result of `mark(2)`. At drain time
  `f` leaves the list and takes ownership on entry. If `mark(1)` fails,
  the callee owes release even with no bound inputs. Its escaping failure
  joins `DeferredFailures.pending`. The scope still owes `finish_batch()`.

These observations assume the selected direct call, valid placement and
actual cleanup obligations. Checking lifetimes and running the drain remain open.

## Which receiver did the factory return?

Take [`defer factory(a())(b())`](../design/ExceptionControl.md#deferred-work-and-explicit-scopes)
with a [lexical action result](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#callable-selection-and-storage)
in G. The factory reads a field holding an action on X. Suppose `b()`
replaces that field with an action on Y. Both `LiveAction` values use the
same [method and interpretation](#one-pair-of-readers-in-two-sessions).
Their `RecordSelection.managed` values share the `RegionRef` for G and
have distinct target identities. G must remain live through invocation.

1. Follow the normal exits from `a()` to `factory` and from its
   `actionView` result to `Operation.selectAction`. Its `CallableSource.result`
   names the factory call. Only this successful path reaches `b()`.
2. The outer `CallTarget.action` uses that selection. Its argument reads
   `Source.result` of `b()`. If `b()` fails, `CallAttempt.preparationFailed`
   retains `some (.action …)` on X even with no prepared arguments.
   Earlier effects stand and [registration stops](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
   without adding an entry to the drain.
3. On success `LiveRegistration.call` keeps `PreparedCallee.action` on X
   and the prepared argument. At scope exit `Invocation.action` uses that
   same receiver, access and code with the incoming bindings then active.
   Reading the field again would invoke Y with the right argument.

This assumes a checked action contract, live receivers and supplied outcomes.
The data leaves general callable storage and execution open.

## One visit to the queue

In the [H, D1, D2 example](../design/ExceptionControl.md#exceptions-between-deferred-actions),
the last registered block D2 fails first. D1 fails next. H visits D2's
error then D1's. A failure escaping the ordinary callable body stays in
`ScopeDrain.departure` as `CallableExit.bodyFailure`, outside the deferred queue.

Now attach a catch to D1. Its only candidate is the `own` failure in
`DeferredFailures.blockFailure`. D2's error stays pending even if D1
recovers. H would then see only D2's error.

For the bodyless form, follow `registerDefer` to `Deferred.handler` and
each `CatchClause.slot` to its local declaration. Each match gives that
declaration a fresh
[owning binding](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#exception-ownership),
even for a readonly target.

For a [visit](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-registration-and-execution)
with arrivals A, B, C, use a narrower catch that forwards A and skips B.
In `visiting`,
`unmatched` holds B, `incoming` holds C and `outgoing` holds the new
occurrence of A with the original object. This visit cannot catch A again.
Forwarding C leaves B, A, C for entries visited later. The lists
describe eligibility without prescribing queue storage.

The optional finalizer belongs to the registration. Even an empty visit
can reach `finalizing` with no pending errors and still call `close_log`
once. Its failure would follow any earlier outputs. The active entry is
already out of `ScopeDrain.remaining`. The observations assume the matches
and outcomes. Catch selection, [aggregation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#deferred-failures-and-return-state)
and module startup exception handling remain open.

## A callback after cleanup

In [`relay`](../design/ExceptionControl.md#cleanup-before-a-continuation),
`effect return k(@mode)` selects the supplied `here` input. Follow the
argument from `Place.active` to the inner installation of 2.
`Completion.transfer` identifies the result contract, cleanup and return
boundary. Preparation can still fail at the statement. Only success
leaves a [pending call](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#explicit-tail-transfer)
in `ScopeDrain.departure`. Failure after entry reaches the surviving
caller, beyond the handlers of `relay`.

`PreparedCall` keeps the argument value 2, the callback supplied by
`check` and the destination at its call to `relay`. If the transfer
survives, follow `ScalarRead.input` in the callback to 2 and
`ScalarRead.active` to the [restored installation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures)
of 1. The expected result is 21. Retaining the argument expression for
a second read would give 11.

The deferred block tests [`if returning ()` before the bare form](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#inspecting-a-pending-return).
Only `ReturningTest.bare` matches a pending transfer, even to a void
continuation. Ordinary void completion matches both. With `bypass`,
`ready` holds 42 in place of the transfer. The callback never runs.
A subsequent `ReturningTest.value` for a compatible local can bind 42.
An ordinary `return k(@mode)` would first compute 22, so the empty
test would match and replace that result with 99.

The observations assume the selected callback, destination, scalar
values and cleanup outcomes. They leave general prepared arguments,
lifetime checks, matching, delivery and the stack bound open.

## A writable scalar input

For the reader’s [line lookup](Core.md#which-writes-survive-a-failed-line-lookup),
`offset` and `past` both concern a `ByteOffset`. The former supplies bits.
The latter supplies `PreparedArgument.scalarLoan` with writable access
to a `ScalarTarget.payload`. A successful lookup writes through that
loan. Neither the scalar itself nor a reference binding slot can
identify that destination. The formal supplies the brand. The
point travels separately as a writable record loan.

## One offset and one live tree

In [`probe`](../design/ActionReceiverConstraints.md#one-offset-as-bits-and-as-a-loan),
`readOne` delivers a [fresh record](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#lexical-record-results).
Its `past` holds 1. Its `root` selects a tree in N whose own `past` is
already 2 after producer cleanup.

For `effect return scoreParts(item.past, item.root)`, follow
`PreparedCall.target` through `PreparedCallee.direct` to `DirectTarget.lexical`
with a family interpretation and method choice. The
[earlier callback](#a-callback-after-cleanup) uses `DirectTarget.hereBody`
with its supplier. Both keep ordered argument links and deliver to the
surviving caller.

* `PreparedArgument.scalar` saves 1 as a `ByteOffset`. Changing the
  wrapper's `item.past` to 7 during cleanup leaves that value intact.
* `PreparedArgument.borrow` carries a `RecordLoan.present` with
  readonly access to the selected `RecordSelection.managed`. Growth can
  change the backing in `LiveCalls.regions` without changing the
  `RegionRef` or `TargetRef`.
  After `revise`, reading the field through `ScalarRead.payload`
  observes 3. The expected score is 13. Reloading the slot gives 73.
  Freezing the field gives 12.

[Another root in N](../design/ActionReceiverConstraints.md#which-tree-reached-the-continuation)
with `past` equal to 8 gives 18. Looking up `it.node` again would lose
that selection. Passing the whole `item` to `score` instead borrows
`localView` in the wrapper activation. An ordinary call can use those
[slots](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#lexical-records).
An [explicit transfer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#explicit-tail-transfer)
would still need them after retirement and must be refused.

The records show dependencies and supplied observations. They do not
check survival, move storage, run the calls or establish a space bound.

## One traversal, two call forms

In [`ascending` and `descending`](../design/RangedForAndGenerators.md#generalized-for-loops),
both a loop and a trailing single-brace body supply the first
`Input.hereBody`. Its signature takes one integer and returns Boolean
feedback. The traversal's own result is void. Follow each
`Argument.formal` to that first input and `Operand.supplied` to the
body. The two calls to `ascending` share the [selected traversal](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#generator-and-loop-body)
in `PreparedTarget.family`. With `continue true` both accumulate 12.
Changing either call to `descending` selects the other method and
gives 21.

For a [handoff](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#completion-and-feedback),
follow `Handoff.body` to its invocation. Its caller identifies the current
yield. `continue false` supplies `feedback` with a Boolean. Both examples
test the first response, so false leaves just 1 or 2 respectively.
A producer can instead use `Receipt.discard` and offer another item.
Even void feedback resumes the producer. A `breakTraversal` carries no
payload and leaves through the traversal call's void exit after cleanup.

In [`first_stocked`](../design/RangedForAndGenerators.md#returning-from-a-library-traversal),
a paging helper can invoke the forwarded body at warehouse 9. Feedback
would resume the helper. Breaking resumes the supplier after
`Handoff.traversal`, reaching `return 0`. An outward return of 9 targets
the invocation identified by `LiveHere.supplier` and skips that fallback.
An escaping body failure reaches the supplying site past the producer's
catches. These [outward exits](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#effects-failures-and-cleanup)
still await cleanup.

The records assume a selected producer and an entered body. They leave
borrowed feedback and cleanup settlement open.

## One header for each handoff

For [`inspect_one(storage)`](../design/RangedForAndGenerators.md#one-receiving-header-for-both-call-forms),
follow the loop and the trailing body to the same receiving operations.

```cod
for { cursor = cell, val n <- count } := inspect_one(storage) { cursor <- n; }
inspect_one(storage) ({ cursor = cell, val n <- count }) => { cursor <- n; };
```

The first input of the selected traversal supplies a `here` signature
with `count` and `cell`. Each `Receiver .input` in `HereHeader.receive`
selects one of those inputs. Reversing the receiver order leaves the
links intact. The [ordinary result list](#receiving-selected-fields)
uses `Receiver .field` with the same destination choices.

| [Receiving item](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#generator-and-loop-body) | Target | What changes |
| --- | --- | --- |
| `cursor = cell` | `rebind` | The existing reference slot selects the yielded target in O. |
| `val n <- count` | `fresh` | Each body invocation gets its own value slot. |
| `ref selected = cell` | `fresh` | The new local's borrow retains the target and owner O. |
| `total <-` from `values()` | `writeValue` | The existing value slot receives the bits. |
| `cursor <-` from `values()` | `writeThrough` | The selected scalar changes while the reference stays bound. |

The write `cursor <- n` in the body follows reception. For
[`values()`](../design/RangedForAndGenerators.md#repeated-destination-selection),
each actual handoff selects existing destinations after argument
preparation and before any receiving write. A [one-shot receipt](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap)
selects them before the producer call.

`({})` gives `receive []`. Both labelled inputs are still prepared.
`()` gives `parameters []` and requires a niladic contract. With no
handoff there is no selection or fresh control.

## One complete pair

For [`zip(argument, spelling)`](../design/CollectionsAndBuiltinContainers.md#static-array-literals),
`argument` supplies text and `spelling` supplies `Rune["--run"]`. Open
[one cursor per input](#one-cursor-for-two-names) in written order.
Test both before reading either Rune. The left false edge exits without
testing the right. With `"--ru"`, four matching pairs fall short of
`spelling.size`. With an empty middle input to a [three-way zip](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#zipped-inputs),
all three openings precede the tests. The middle false edge skips
the last test and every read. Neither exit attempts another yield.

On the all-true path the yield arguments select the `.current()` results
in order. Follow `Argument.formal` to `first` and `second`. Even when
both Runes denote a hyphen, the two argument links differ.
`YieldAttempt.entered` keeps the complete payload alongside the
[handoff](#one-header-for-each-handoff), including when the receiver
selects just `second`. Void feedback reaches both advances in order.
A break or outward exit skips both.

If the second cursor is procedure-backed and its `.current()` throws,
`YieldAttempt.failed` identifies the yield site, the first prepared
argument, the failing argument and the exception. There is no body
activation or receiving write for that group. The graph records supplied
observations. Executing the calls, comparing Runes and settling cleanup
remain open.

## Two yields, two targets

In [`for dst <- values()`](../design/RangedForAndGenerators.md#repeated-destination-selection)
one `writeThrough` names the reference slot throughout the traversal.
`Handoff.deliveries` records each scalar receiver in header order, even
when two receivers select the same input. The first handoff selects
`a` in owner O after preparing the payload. Its `write` retains that target.
Rebinding `dst` to `b` in the body affects the next selection. Following
`dst` again to interpret the first delivery would put both writes in `b`.

In [`distinct_targets`](../design/RangedForAndGenerators.md#fresh-scalar-materialization-keeps-the-enclosing-full-scope-owner)
each `materialize` carries the bits (1 then 2) and a distinct `TargetRef`
in the same [enclosing full scope](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#loop-body-scope).
Each `item` binding ends with its own body invocation. The saved references
`first` and `last` can still identify both targets after the loop.
`ref selected = cell` [borrows the existing target](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#scalar-result-reception)
with its actual owner and access.

These are supplied delivery observations. Deriving selections, checking
lifetime and overlap, and general resource transfers remain open.

## Which object does the holder take?

For [`catch (e:UploadInterrupted)`](../design/ExceptionControl.md#choosing-the-target-of-an-owning-catch-handoff),
follow `Destination.caught` to the clause, then its slot to
`Storage.ownException`. Suppose two transparent wrappers W2 and W1
precede the upload failure U. One `RegionRef` reaches both the sole
release holder e in `LiveCalls.regions` and the chain in `LiveCalls.exceptions`.
Its cause links are W2 → W1 → U. The two wrappers have the same type
and distinct object identities.

* `ExceptionSelection.caught` keeps U as the match and W2 as the tip.
  Reading `e.upload_id` uses U. In `ref w:const Exception in e = e.tip`,
  `Source.catchTip` lends W2 readonly even when the catch can write U.
  Neither read consumes e.
* For `Operation.takeException`, establish the destination type first.
  [Prefer the incoming tip](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#exception-ownership)
  when assignable, otherwise use the assignable match. A wrapper-only
  destination would miss the plain arrival. Each cell below is a
  separate handoff.

| Arrival | `exception saved:Exception <- e` | `exception next:UploadInterrupted <- e` |
| --- | --- | --- |
| W2 → W1 → U | W2 | U |
| U alone | U | U |

On transfer the same region changes holder from e to the destination.
`held` retains the selected object with its [original cause and trace](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation).
Widening `next` later still gives U. Only the catch had the choice of W2.
These observations assume checked destinations, matches and transfers.
They leave assignability, lifetime and exactly-once release unchecked.

## Who forwards the upload failure?

For [`send_failure(e.upload_id, e)`](../design/ExceptionControl.md#exception-ownership-across-control-flow)
use the [wrapped arrival](#which-object-does-the-holder-take) above.
The first `PreparedArgument.scalar` saves the ID bits. The second
argument's formal declares `ownException` of `UploadInterrupted`.
Its `PreparedArgument.ownException` keeps U and the original region R.
R alone would also fit W2. Preparing the pair leaves e responsible.

* In a variant with a third input, suppose `ticket()` in
  `send_failure(e.upload_id, e, ticket())` throws. `preparationFailed`
  retains both earlier arguments. The caller still holds R through e
  and owes its cleanup on exit. No audit runs.
* In the original call, follow `CallAttempt.ready` to the two prepared
  slots. On entry the callee's `RegionHolder.input` for `failure`
  takes responsibility for R. The audit reads the saved ID. If it fails, its own
  [departure](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#incoming-bindings-and-checked-departures)
  carries the audit failure. The callee owes `releaseRegion` for R.
* After a successful audit, `throw failure` uses `Operation.forwardException`
  with `ThrowSource.supplied` of the input and no lexical catch. `Raised`
  carries R and U. In a separate path, `throw` in the original catch uses
  [the incoming tip](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation)
  and carries R and W2. A plain arrival gives U on both paths.

Both forwarding paths put R in `RegionLocation.propagating`, with the
existing cause links and no sender release. These are supplied
observations. Checking transfers and running cleanup remain open.

## Which cause does the retry keep?

In [`relay` and `retry_layer`](../design/ExceptionControl.md#application-facing-failure-contracts),
E is a `NullPointerException`. Both signatures keep E's type in
`Effects.checked`. E and each new `RethrownException` have actual kind
[`checked`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#standard-exceptions-and-output).
Automatic wrapping of an unchecked cause would use `RethrownError`.

Follow `ThrowSource.supplied` to the explicit operand and, separately,
to the nearest lexical catch if present. Evaluate the operand once.
When it [identifies the matched object](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#exception-construction-and-propagation),
use the incoming tip. Otherwise keep the operand itself, including
outside a catch. A bare `incoming` already designates the tip.

| Operation | Selected object | Chain after success |
| --- | --- | --- |
| `relay` executes `rethrow from e` outside a catch | E | W1 → E |
| `retry_layer` catches E through W1 and executes `rethrow from caught` | W1 | W2 → W1 → E |
| Bare `rethrow` in that catch | W1 | another fresh wrapper → W1 → E |
| Bare `throw` in that catch | W1 | W1 → E |
| `rethrow from other` with a distinct instance of E's type | other | a fresh wrapper → other |

Each catch row is an alternative. `Operation.wrapException` adds one
object and one immediate cause edge in the selected cause's region.
`Operation.forwardException` keeps the existing object. Follow
`ExceptionObject.createdAt` to the construction span when observed.
Two constructions at the same span still have distinct `TargetRef` values.
These observations supply the catch context, identities and successful
outcomes. They leave matching, trace storage and execution open.

## Who still owns A?

In [`for exception e:Error <- batch.exceptions.drain()`](../design/ExceptionControl.md#enumerating-and-taking-deferred-failures),
follow `ExceptionDrain.control` to the fresh receiver's `ownException`
declaration. Each `received` links to a distinct `Handoff.body` under
the same traversal. The [loop](../design/RangedForAndGenerators.md#owning-loop-controls)
can still owe a release after that binding goes out of scope.

Start with [A, B, C](../design/CollectionsAndBuiltinContainers.md#removal-order-and-failure).
Follow A through the possible continuations of the first handoff.

| Observation | Members still in the batch | Release obligation |
| --- | --- | --- |
| First `received` | B, C | The loop takes A and replaces nothing. |
| `preparing` B after feedback | B, C | The loop still holds A. |
| `preparationFailed` on B | B, C | No new handoff. A remains held through the failure. |
| Second `received` | C | The overwrite releases A and the loop takes B. |
| `leaving` on break or an escaping failure preparing B | B, C | Loop cleanup owes A. |
| `thrown` when the body throws A itself | B, C | Propagation takes A. Loop cleanup no longer owes it. |

An [empty drain](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#observation-and-removal)
has no handoff and leaves with no held member. In every case the
aggregate retains its separate optional body failure. These observations
assume the handoffs and transfers. They leave removal, cleanup ordering
and exactly-once release unchecked.
