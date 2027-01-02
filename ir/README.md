# CoD¹ IR reference

Start with the [coverage map](Coverage.md) and [graph declarations](Graph.lean).
The graph uses `CoDIR.Id` for distinct declaration roles. The [billing
example](Quote.lean) works through the symbol, family and method roles
with local tokens for one signature. Its definitions and proofs are
specific to that case.

[Run the predicate checks](Coverage.md#run-the-predicate-checks) to
follow the selected functions through `rune_end`. The Spelling example
checks three byte offsets. A separate proof checks that `token`
forwards its tail twice.

[Follow a parser call](Coverage.md#which-signature-supplies-the-input)
from the two predicates of `token` to the private continuation input of
bind and the result owners of choice. This describes data coverage.

[Follow the visitor](Coverage.md#which-issue-reaches-the-observer) from
the diagnostic loan to the retained finding. Two errors at the same byte
with the same message can differ in which one gets a declaration note.
[Visitor.lean](Visitor.lean) also checks where the visit stops if the
renderer returns false.

[Supplies.lean](Supplies.lean) follows [two nested groups](Coverage.md#which-answer-reaches-the-nested-body)
in `parse_source`. The current answer supplies two loans and a Boolean
after the cursor has advanced. [Offered.lean](Offered.lean) checks
[which caller may select a private name](Coverage.md#does-the-public-name-grant-direct-access-to-the-leaf)
even when both callers already know its spelling.
[CapRelay.lean](CapRelay.lean) follows a named selection and a wildcard
to [the original supplier’s layer](Coverage.md#which-activation-can-mark-the-cap-member).

## Which line did the reader use?

[ReaderLine.lean](ReaderLine.lean) follows the production
[diagnostic lookup](Core.md#which-writes-survive-a-failed-line-lookup)
through the search, distance check and writes. A lookup can return
`false` after writing the point and before writing the line end.
[Render.lean](Render.lean) follows those writes into the [excerpt and
unexpected byte ranges](Core.md#which-bytes-reach-the-builder) and
checks which earlier builder calls survive an indexed departure.
[Decimal.lean](Decimal.lean) follows the [individual digit appends](Core.md#what-survives-a-refused-digit)
when writing the position, including a refusal during recursion.
[Header.lean](Header.lean) joins those calls to the [header and excerpt](Core.md#when-can-the-excerpt-start)
on the same builder.
[Visible.lean](Visible.lean) checks [how many bytes were consumed](Core.md#how-many-bytes-did-the-append-consume)
when copying or escaping the excerpt.
[Escape.lean](Escape.lean) follows one such [escape through the digit calls](Core.md#which-digit-was-refused)
and the cursor update.
[Excerpt.lean](Excerpt.lean) checks [when the caller can append LF](Core.md#does-the-caller-append-the-newline)
after all the copies and escapes on one builder.
[Unexpected.lean](Unexpected.lean) follows [the next message](Core.md#which-message-follows-the-excerpt)
and the second visible range on that builder.
[Custom.lean](Custom.lean) checks [which linked message comes next](Core.md#which-custom-message-comes-next)
when spellings repeat.
[CustomOutput.lean](CustomOutput.lean) distinguishes [the two line feeds](Core.md#which-lf-completes-the-custom-line)
in a message with an embedded newline.
[Expected.lean](Expected.lean) follows the ranked item links to
[the two sites that can append LF](Core.md#which-lf-ends-the-expected-list).
[Working.lean](Working.lean) follows [updates on one issue](Core.md#what-changes-on-the-same-working-issue)
through both visitors and two builders.
[Saved.lean](Saved.lean) checks [which saved header reaches each visit](Core.md#which-header-reaches-the-callback)
after restoring the session history.
[Kept.lean](Kept.lean) checks [which owner supplies each link](Core.md#which-owner-supplies-the-retained-finding)
when keeping the report and matching its declaration note.
[Linked.lean](Linked.lean) follows [both revisions](Core.md#can-the-right-location-show-the-wrong-line)
to the client excerpt and the provider's printed location.
[Details.lean](Details.lean) checks [which bytes follow the header](Core.md#which-bytes-follow-the-header)
through the retained custom and expected lists.
[Payload.lean](Payload.lean) checks [which subscript fails first](Core.md#which-subscript-fails-first)
when copying the retained bytes. Follow the [old tail](Core.md#which-links-survive-an-interrupted-copy)
when a later copy stops before linking its node.
The [run instructions](Core.md#run-the-lean-graph) use Lean memory
alone. See [the bootstrap boundary](Core.md#which-program-needs-the-operation)
for the distinction between the reader and its input.

## Which span reached the call?

[Core.lean](Core.lean) constructs a native Lean graph of the earlier
lookup experiment's `word` caller, then changes one argument edge. Both graphs
read `site.first` and `site.past`. Only one passes both results to
`named`. The [walkthrough and run instructions](Core.md) explain the
proof, including why an empty input can hide the error.
[Named.lean](Named.lean) checks [where the comparison stops](Core.md#where-does-the-comparison-stop)
when a byte differs. Redirecting that edge lets two different spellings
of the same length compare equal.

[Position.lean](Position.lean) follows the [three required arguments](Core.md#which-argument-supplies-the-line-start)
of `source_position` from written labels to saved values. Two offsets
can have the right type and still reach the wrong parameters.
[Distance.lean](Distance.lean) follows the [assertion and delivery](Core.md#does-a-prepared-line-reach-its-receiver).
With line first, reversing 7 and 9 leaves a prepared line but no receiver writes.
[Coordinates.lean](Coordinates.lean) follows [return and receipt labels](Core.md#which-coordinate-belongs-to-each-label)
through both orders to the point's fields.
[Search.lean](Search.lean) supplies both operations from the
[last qualifying line start](Core.md#which-line-owns-an-exact-start).
A strict comparison can report the previous line at EOF.
[LocateSpan.lean](LocateSpan.lean) tracks the
[two destination records](Core.md#which-record-received-the-end-position)
even when they receive equal coordinates.
[Location.lean](Location.lean) follows the [selected revision](Core.md#which-revision-supplied-the-line-starts)
through a readonly field or a fixed local. Two files of equal size in
the same owner can still give different coordinates.

This slice works exclusively in Lean memory. It has no contact with a
CoD process graph or DBMR and gives no permission to emit code.

## Which tariff quoted 10?

In the [billing example](../design/CoDIR.md#executable-semantic-reference),
the engine calls `behave @quote(shipment)`. If it charged the lexical tariff
during a local installation, the total could still be right. [Quote.lean](Quote.lean)
records which method supplied each price.

From this directory, with [Elan](https://github.com/leanprover/elan) and
the pinned Lean 4.37.1, run

```sh
lean -DwarningAsError=true Quote.lean
```

Lean checks the proofs and prints three observations for symbol 1.

| Observation | Call | Family | Method | Price |
| --- | --- | --- | --- | --- |
| `before` | Engine's `behave` after the command installs via `@quote` | Named by 1 | 2 | 10 |
| `during` | Engine's `behave` inside the local installation via `@rate` | Anonymous at site 4 | 3 | 10 |
| `lexical` | Command's direct `@quote` in that same scope | Named by 1 | 2 | 10 |

## Where the choice happens

The command imports the vocabulary's empty family as `@quote` and the
carrier's contribution as `@rate`. Both imports enter one receiving world.
The engine has only `symbol from` for the same symbol.

* `bothAliases` checks both import orders for any two distinct names. Even
  the name from the empty vocabulary finds the carrier method.
  `repeatedRoute` counts the same contribution once. `equalPriceConflict`
  rejects competing definitions of this signature even at equal prices.
* `unrelatedTariff` puts another symbol's method first in the receiving
  world's list. It has the same signature and price. The command's
  direct `@quote` and the engine's `behave` after installation through
  `@rate` must still reach the carrier's method.
* `access` distinguishes the engine's lack of lexical access from the
  vocabulary's visible family with no applicable method.
* `activeAndLexical` starts with the two imports and any prior handlers.
  It checks both installations and all three calls for arbitrary tariffs.
  `unrelatedHandler` rules out using the newest handler for a different
  symbol. The final example compares the two prices and method identities.

## Inputs and limits

The inputs are authorized selections and completed flat tariffs for one
concrete `Shipment` signature. Each family has zero or one applicable method.
The method body returns its fixed price and needs no other bindings.
The conflict case uses independent fixed definitions and excludes overrides.
The numbers stand for distinct symbol, method and local installation evidence.
`named` represents the family key derived from the symbol. Neither the
anonymous family nor its method token claims a stable UUID.

This [CoD¹ reference](https://github.com/e-wrks/cod-lang/issues/201) covers
family lookup and installation for these calls. UUID computation, checking
the input declarations, general overload resolution, startup, capture and
restoration are outside the example. The proofs concern these Lean operations
alone.

CoD v0.11.0 defines [public selectors](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#public-selectors),
[stable UUID derivation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#stable-uuid-derivation),
[visibility and family identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#visibility-and-family-identity),
[procedure call forms](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#procedure-call-forms)
and [installation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#installing-a-declared-symbol).
