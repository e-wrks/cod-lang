# Parser library API

The bundled namespace is `pcl`. A grammar chooses its parsers and combinators and supplies the source revision, grammar, run and output under their actual owners. A public operation whose contract belongs to one session, diagnostic, completed bundle or fixity table is an ordinary named OO member. Independently selected parsing policies and algorithms stay free. The table gives the migration from the [installed parser entry](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/library/pcl/__modu__.cod). The member migration is proposed. The sections on [choice](#backtracking-at-choice), [cut](#committing-to-a-production) and [transactional state](#transactional-parsing-state) specify the v0.5.2 parser behavior. Installed libraries can lag these rules.

| Receiver or free family | Source and behavior |
| --- | --- |
| `ParseSession` | Move `move_cursor`, `restore_choice_entry`, `finish_error`, `register_diagnostic` and `finish_diagnostics` to the session. For example, `session.register_diagnostic(issue)` snapshots the issue in the run owner. `session.finish_diagnostics(issue)` delivers the ordered bundle for the selected history, including the terminal failure when applicable. |
| `Diagnostic` | Move `custom_failure`, `expected_failure` and `unexpected_failure` to the working issue. They keep the original offset and source span, label or message, and their original owner and allocation requirements. |
| `DiagnosticBundle` | Replace `visit_diagnostics(bundle) (issue) => { … }` with `bundle.visit() (issue) => { … }`. The synchronous observer borrows each diagnostic while its run and source revision are live. Preserve ascending offsets, newest first at a tie, including duplicate registrations. |
| `InfixTable` | Move exact spelling lookup `infix_at(table, source, first, past)` to `table.infix_at(source, first, past)`. The table owns its vocabulary. The span still denotes bytes in the caller’s revision. |
| Indexed source | `SourceBytes` aliases the named array `Bytes`. Use [`source.size` for the end and `source.byte_length` for the length](#byte-positions-in-a-revision). Remove the child module’s free `len(source)`. Keep `locate_source_position` free. It takes the bytes and the separate line index of the same revision and fills the result under its own owner. |
| Construction and run | `fresh_run`, `run_in`, `infix_table` and `expression_exit` are free. They construct storage or coordinate caller-selected grammar, observation and state. |
| Parser composition | `attempt`, `look_ahead`, `observing`, `ordered_choice`, `sequence`, `sequence_with_diagnostics`, `with_recovery`, `repeat_to_end`, `repeat_until`, `label` and `end_of_input` stay free. The free procedures include [`cut()`](#committing-to-a-production). |
| Token and recovery algorithms | `expect_chunk`, `match_chunk`, `match_keyword`, `take_byte_run`, `take_bounded_bytes`, `line_trivia_end`, `skip_line_trivia`, `skip_line`, `recover_line`, `read_bounded_decimal` and `read_bounded_decimal_with_hint` stay free. The grammar supplies its source, bounds, spelling, predicate or recovery policy. |
| Expression algorithms | `classify_operator`, `expression_end`, `expression_arguments`, `parenthesized_expression`, `infix_expression` and `infix_expression_line` stay free. Their authors combine vocabulary, a source revision, typed grammar callbacks and the actual result owner. |
| Rendering | `render_diagnostic` stays free. It combines a selected issue, original indexed revision and explicitly supplied output. Its writer operations use the [writer members](String.md#building-and-rendering). |

The root continues to publish the selected types and aliases for runs, states, errors, outcomes, hints, spans, sources, lines, positions, diagnostics, fixities, operator spans and typed result slots. Each type carries its public member families. A child implementing a new member on a type defined in another child needs a permitted import of that type. Publish the resulting type interpretation from the child and the entry. Remove the migrated bare exports. Source that selected a bare name for extension must select the receiver type with the proper grant.

For example, in the transfer manifest, a recovered parse can call `session.register_diagnostic(issue)`. After finalization, `bundle.visit()` reports offsets 14, 39, 54 and 55 against the same indexed source. The recovered route at [75,95) remains in the output owner after the run owner closes. An end-to-end migration must exercise these calls through the public entry with its free parser combinators. [Existing manifest and runner](https://github.com/e-wrks/cod-seed/tree/37994a028fd8b160ecd1f94876e296a98bb81a90/workloads/level-3/transfer-manifest)

### Direct child selections

A client may also select a public child directly. In `pcl/Diagnostics.cod`, move the operations on a working diagnostic to that receiver. These are `expect`, `expect_byte`, `expect_token_span`, `add_missing`, `union_expected`, `copy_failure`, `snapshot_failure` and `unexpected_at`. For a copy the receiver is the destination. A snapshot allocates an independent header under the same checked owner.

The snapshot method has the signature `export func (const Diagnostic in P).snapshot_failure() -> ref const Diagnostic in P ∀[owner P]`. The [explicit receiver](../Calls.md#short-and-explicit-instance-receivers) reads the diagnostic through readonly `self`. Its declared result in P permits the caller to supply [allocation authority](../Storage.md#owner-qualified-construction) through P. Using `const owner P` would reject the allocation.

The manifest renderer’s direct selection of `expect` becomes selection of the child’s `Diagnostic` interpretation and a call to `issue.expect(kind, spelling)`. Allocation helpers `diagnostic_scratch` and `continuation_label` create a distinct object using an established owner. `merge_choice_failure` applies choice policy to the two branch errors. These are independently selected operations. In `pcl/Fixities.cod`, `unique_fixities` checks spellings and rows before a table is constructed and likewise remains free. Child visibility introduces no additional bare names in the root. [Direct manifest caller](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/workloads/level-3/transfer-manifest/RenderedBytes.cod)

## Byte positions in a revision

`pcl/__modu__.cod` republishes the [`ByteOffset` and `ByteLength` declarations from `bytes`](Bytes.md#public-names) alongside these source types. These roles apply through the public entry and direct child selections, including callbacks, writable destinations and results. Select the free operations on offsets and lengths from [`bytes`](Bytes.md#moving-between-endpoints).

```cod
export type SourceBytes = Bytes
export array SourceLines[UInt64]:ByteOffset
export data ByteSpan { first:ByteOffset, past:ByteOffset }
```

A span denotes `[first,past)` with `first <= past <= source.size` in one revision. Its public readonly accessor `const func ByteSpan.@byte_length() -> ByteLength` has the result and failure behavior of [`byte_distance(first, past)`](Bytes.md#moving-between-endpoints). An empty span at EOF is valid. The caller keeps the revision for interpretation. The two offsets alone establish neither source identity nor UTF-8 boundaries.

| Role | Type and uses |
| --- | --- |
| Cursor and checkpoint | `ByteOffset` for `ParseState.offset`, `Hints.offset`, `ParseError.offset` and `ParseError.recovery`, the results of `offset()` and `begin_result()` in `pcl/Parsing.cod`, and the positions in `move_cursor`, `restore_choice_entry`, `finish_error` and `continue_result`. A fresh run starts at `0:ByteOffset`. |
| Locations | `ByteOffset` for each line start, the position to locate, line and trivia ends, Rune and token bounds, `Diagnostic.offset` and `unexpected_past`, and the endpoints passed to diagnostic operations. `SourceLines` is indexed by zero-based line index. The one-based line and byte column of `SourcePosition` remain UInt64. |
| Expressions and operators | `ByteOffset` for `ExpressionStep` fields `first`, `past` and `name_past`, the `name_past` argument of `open_call`, `OperatorSpan` fields `first`, `past`, `next` and `limit`, and the input endpoints of `infix_at`. A `Fixity` row's `first` and `past` are offsets into the table's spelling bytes. Ranks and row numbers keep their own types. |
| Byte counts | `ByteLength` for unexpected widths in `reject_token`, `reject_with_hints`, `expected_failure`, `unexpected_failure` and `unexpected_at`. Keep the reported end within the source even when the requested width exceeds the remaining bytes. |
| Payloads | `ByteLength` for the count in `take_bounded_bytes` and `line_bytes_after`, the maximum in `counted_line_bytes`, the maximum and delivered count in `read_byte_count` and both `byte_count` overloads, and the input count and result of `bytes`. The general decimal readers and `decimal_then` still use UInt64 magnitudes. |

For example, the compiler can give `read_rune` its cursor and `source.size` directly. With the cursor at `token.first`, it can give `reject_token` the length `byte_distance(token.first, token.past)`. The compiler and pcl use the same brands throughout. The [grammar mark](#transactional-parsing-state), diagnostic counts, storage widths and Rune values have separate roles.

## Indexed inputs

**Adopted for the working specification, unreleased.** The
[v0.13.1 parser API](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#byte-positions-in-a-revision)
continues to use byte positions. Existing byte clients keep the
contracts above.

`pcl` owns the readonly [nominal abstract type](../Storage.md#named-library-capabilities)
`IndexedInput[E,I]`. An input supplies a stable sequence of elements
of type `E` from one source revision. Both `E` and `I` are ordinary type
parameters with no additional generic constraint, nominal bound or knowhow
requirement. **Each implementation** must provide a dense zero-based
integer axis and represent the exact count in `I`. These are the
complete member requirements.

| Readonly use | Domain | Result |
| --- | --- | --- |
| `input.size` | Any input | The exact [element count](Collections.md#array-size-and-index-type) in `I`, also the exclusive end. |
| `input[i]` | `i` of type `I` in `[0, input.size)` | The [indexed read](Collections.md#indexed-storage-and-traversal) of element `E` at `i`, preserving the [selected result mode](#receiving-a-read). |
| `input.byte_offset(i)` | `i` of type `I` in `[0, input.size]` | The position in the original source as a `ByteOffset`. |

Reuse the indexed read and size operations. The only added member is
`byte_offset`. None of these observations moves the cursor. At
`i == input.size` the session is at EOF. `input.byte_offset(input.size)`
returns the exclusive byte end of the original source, including trailing
trivia. Never read `input[input.size]`. An empty input has size zero,
one valid cursor position and byte end `0:ByteOffset`.

* [`SourceBytes`](Bytes.md#public-names) is the named array `Bytes`.
  It supplies `IndexedInput[UInt8,ByteOffset]`. For every cursor
  position `i`, including EOF, `input.byte_offset(i) == i`.
* The production compiler supplies `IndexedInput[Piece,PieceIndex]`
  over the immutable written leaves of a revision. Each read reaches
  the original leaf. For a readable `i`, `input.byte_offset(i)` is
  `input[i].site.first`. Include whitespace, comments and damaged
  spellings. Missing syntax consumes no element. Both types belong
  to the compiler.

The input index is the session's single logical cursor. Start at zero.
Advance only from a readable position, by one element per step. Check
each operation the generic implementation demands at specialization,
including forming zero, comparing indices and obtaining the successor
in `I`. Apply ordinary [operator selection](../Calls.md#overload-resolution)
and [numeric brand rules](../Storage.md#numeric-brands). A demanded
operation that cannot be supplied for the concrete type fails checking.
The input conformance implies no arithmetic operations on arbitrary types.

The grammar controls trivia consumption. Skipping leading or trailing
trivia counts as progress.
Restoring a checkpoint restores the index in the same input.
Separate sessions may share the sequence and move independently.
Keep [choice and hints](#backtracking-at-choice), [cut](#committing-to-a-production)
and [transactional state](#transactional-parsing-state) unchanged.
An original diagnostic may name a byte inside an element. Preserve
that byte separately from the retry and recovery positions.
[Examples and rationale](../../design/ParserCombinatorLibSupport.md#the-indexed-input-contract)

### Receiving a read

The readonly indexed read uses a [bodyless view result requirement](../ResultsAndCleanup.md#bodyless-view-result-requirements).
The complete member declarations for this input are

```cod
export type IndexedInput[E,I];
export const func IndexedInput[E,I].@size() -> I ∀[E,I];
export const func IndexedInput[E,I].([])(i:I) -> view E ∀[E,I];
export const func IndexedInput[E,I].byte_offset(i:I) -> ByteOffset ∀[E,I];
```

Establish the selected producer's [result contract](../ResultsAndCleanup.md#establishing-a-callable-result)
independently of reception. `E` identifies the element type. The
producer determines how it is delivered. Preserve the result mode,
including the owner and access of a loan.

| Input | Result of one read |
| --- | --- |
| `SourceBytes` | Independent `UInt8` bits. The result carries no source target or owner. |
| The compiler's piece sequence | A required readonly reference to the original `Piece`. Preserve that leaf's identity, actual revision owner, access and lifetime. |

For a readable `i`, a generic consumer can use
[fresh view reception](../ResultsAndCleanup.md#reception-under-a-view-binder).

```cod
view element := input[i]
```

Evaluate the read once. Initialize the fresh binding from its result.
The byte binding saves the bits. The piece binding retains the selected
target without copying its payload or extending its lifetime. Check
operations on `E` as the specialized consumer demands them. Conformance
requires neither a copy operation nor an addressable target for every
element. [Producer declarations and current coverage](../../design/ParserCombinatorLibSupport.md#receive-the-selected-element)

### Forwarding an indexed read

The following generic helper illustrates the [unreleased forwarding rule](../ResultsAndCleanup.md#forwarding-a-view-result).
Its body uses only the indexed read of the selected input view.

```cod
func peek(input:const T in O, i:I) -> view E
    ∀[E, I, T <: IndexedInput[E,I], const owner O] {
    return input[i]
}
```

Given a readable `i` and established type and owner arguments,
`view element := peek(input, i)` receives the result of one read.
The session index stays in place. The byte specialization returns
independent `UInt8` bits. The piece specialization returns the same
required readonly loan as the selected read, in its actual revision
owner. There is no extra member or mode argument. See [the caller
and counterexamples](../../design/ParserCombinatorLibSupport.md#forward-one-indexed-read).

### Taking one element

The generic procedure `take` illustrates [named forwarding](../ResultsAndCleanup.md#returning-a-freshly-received-element)
under the unreleased `-> view E` rule. Let `i` be the session's
authoritative index. Check it against `input.size` before reading.

At EOF, record the expected element at `input.byte_offset(input.size)`
and invoke the installed `behave Parsing::@reject()`. Neither read
`input[input.size]` nor advance the cursor. This [bottom exit](../Calls.md#bottom-returning-here-symbols)
contributes no normal result. Keep the incoming effect requirement,
[choice](#backtracking-at-choice), [cut](#committing-to-a-production),
exception propagation and cleanup rules. Rejection and exceptional
departure publish no element.

At a readable index, let `past` denote its checked successor in `I`.
The successful path ends with an explicit return.

```cod
view element := input[i]
i <- past
return element
```

Read once at the original index, advance one element and return the
received binding. The new position can be EOF. The return performs
no read there. Like [`peek`](#forwarding-an-indexed-read), the helper
uses the indexed read and adds no member to the input. The grammar
still decides when to skip trivia. [Example with two identical spellings](../../design/ParserCombinatorLibSupport.md#advance-after-one-read)

## Rune predicates and lexemes

Select these free operations from `pcl/Parsing.cod`. Import `ByteSpan` and `during` from `pcl`. The three ordinary function values implement the [CoD name and operator character tests](../Source.md#unicode-names-and-operator-characters). `symbol` tests one Rune. It cannot decide whether an entire spelling names an available operation. The current vocabulary supplies that decision.

`symbol(".":Rune)` returns false and `symbol("·":Rune)` returns true. Consequently `token(symbol, "operator")` stops before a dot in `+.` and rejects at entry on `.+`. The literal overload `token("..")` still matches the first two bytes of `..=`. A CoD wildcard parser must establish the [complete dot token](../Source.md#dot-tokens) before accepting it.

```cod
func initial(r:Rune) -> bool
func following(r:Rune) -> bool
func symbol(r:Rune) -> bool

proc token(spelling:const String in T) -> void ∀[const owner T]
proc optional_token(spelling:const String in T) -> bool ∀[const owner T]
proc token(accept:func(Rune) -> bool, label:const String in T)
    -> val ByteSpan ∀[const owner T]
proc token(head:func(Rune) -> bool, tail:func(Rune) -> bool, label:const String in T)
    -> val ByteSpan ∀[const owner T]

proc lexeme(spelling:const String in T) -> void ∀[const owner T]
proc lexeme(accept:func(Rune) -> bool, label:const String in T)
    -> val ByteSpan ∀[const owner T]
proc lexeme(head:func(Rune) -> bool, tail:func(Rune) -> bool, label:const String in T)
    -> val ByteSpan ∀[const owner T]
```

These procedures use the current `Parsing` context supplied by `during` and signal ordinary rejection through `Parsing::@reject`. A literal `token` matches the complete exact spelling at the cursor or rejects at entry. The empty literal succeeds without consuming input. A predicate `token` recognizes a **nonempty** run. Apply `head` to the first Rune and `tail` to each subsequent Rune until the first nonmember or the input bound. The one-predicate form uses `accept` for both. A test takes a Rune by value. Retain the first unaccepted input for the next parser. No leading space is skipped.

On a live parse, `optional_token(spelling)` tests the same exact literal. A match consumes just the spelling and returns true. Absence is an empty success returning false, even after a partial prefix. Restore the [optional parser’s entry state](#transactional-parsing-state) on absence and retain [eligible expectations](#backtracking-at-choice). Neither result skips whitespace. The empty spelling always matches and makes no progress.

Keep earlier consumption and any enclosing [cut](#committing-to-a-production). Only a miss of this literal counts as absence. An existing failure, a rejection after the match or an escaping exception cannot turn into a false result. For example, after a name the [call parser](../../design/ParserCombinatorLibSupport.md#recovering-a-missing-argument) can test for `(` without making the rest of the call optional.

Deliver a `ByteSpan` with `first` at entry and `past` immediately after the last accepted Rune. Both are zero-based byte offsets into the same source revision. Do not copy, normalize or re-encode the spelling. A span contains no source loan. If the first Rune is absent or fails the test, reject at entry with the supplied label and no consumption. Preserve the normal [choice, hint and recovery rules](#backtracking-at-choice). No token operation implies a cut.

Each `lexeme` calls the corresponding `token` behavior and then `space()` on success. `space()` consumes zero or more ASCII spaces or horizontal tabs. It leaves the line break and any other input untouched. The delivered span excludes trailing space. The same rule applies to success on an empty literal. An enclosing loop still requires progress.

| Existing operation in the same child | Default behavior |
| --- | --- |
| `identifier(destination, name)` | Recognize `lexeme(initial, following, name)` and write its span on success. Keep the destination unchanged on rejection. Keyword classification belongs to the grammar. |
| `keyword(word)` | Require an exact literal and no following identifier character at its end. Check that boundary by Rune before advancing. On success skip trailing horizontal space. On failure reject at entry. Thus `keyword("while")` cannot consume the prefix of `while变量`. |

### Bounded input

The free `read_rune(source, first, limit)` in `pcl` borrows `SourceBytes` and takes two `ByteOffset` arguments with `first <= limit <= source.size`. It performs no cursor update. Its `RuneRead` result is `AtEnd` for an empty range, `InvalidUtf8` for an ill-formed or truncated first scalar and `Decoded { value:Rune, past:ByteOffset }` otherwise. The exclusive `past` never exceeds `limit`. U+0000 is a scalar. Do not synthesize U+FFFD, join fragments across the limit or pass an invalid sequence to a predicate.

In `take_bounded_bytes(session, source, diagnostic, span, count, limit, label)`, `count:ByteLength` requests bytes from the entry cursor `first`. The exclusive bound `limit:ByteOffset` must satisfy `first <= limit <= source.size`. If `count <= byte_distance(first, limit)`, write `[first, first + count)` and advance to its end. Zero bytes give empty success. Otherwise consume just the available prefix, leave the destination unchanged and report the requested label at the limit with the ordinary hint rules. Failure is empty exactly when no bytes were available. Even the largest count must follow this rule without overflowing an intermediate end.

Use this same decoding rule in a predicate scan. Malformed input at entry rejects there and remains available to recovery. After a nonempty valid prefix, leave the malformed sequence at the next cursor. A CoD source reader must diagnose it there. A malformed Rune after an exact keyword leaves the keyword complete and the malformed bytes untouched. For a bounded expression probe stop at the given exclusive bound and leave the session unchanged. A probe and a consuming rule using the same input, bound and predicates agree on the matched bytes. Byte-oriented operations such as `take_byte_run` and explicitly sized payload reads keep their byte contracts.

[Operator grammar example](../../docs/IdiomaticCoD.md#read-a-spelling-before-its-trailing-space) · [Scope and migration](../../design/ParserCombinatorLibSupport.md#one-spelling-in-two-places)

## Backtracking at choice

The `pcl/Rules.cod` child supplies the [bind and choice implementations](Monad.md#capabilities-for-composition) for Parsing. Select the infix operations from `monad`. A grammar cap extending Parsing can inherit these implementations while retaining its complete ceiling.

In `p <|> q`, try p first. If p rejects ordinarily, try q from the entry checkpoint, even when p consumed input. Apply the same rule to each arm of `ordered_choice` and `choice_of_three`. The library owns the checkpoint. A grammar can reorder the arms without moving a rewind into the new first arm.

| Exit from an arm | What choice does |
| --- | --- |
| Success, including empty success, false or zero | Publish the selected result after cleanup. Keep its successor state. Skip all remaining arms. |
| Ordinary rejection, with or without consumption | Save the failure evidence. Restore entry before starting the next arm. After the last rejection restore entry and report `EmptyFailure` with the combined diagnostic. An enclosing choice can retry. |
| Rejection reaching a choice committed by `cut()` | Skip the remaining arms. Propagate the selected production's failure to the current recovery boundary. |
| Checked departure | Run required cleanup and propagate the departure. Never enter another arm on that account. |

Restoration includes the input cursor, visible grammar state, published result count, registered diagnostic history and incoming hints. The next arm starts with its own outcome. Preserve failure locations independently of the restored cursor. Choose the farthest diagnostic, regardless of arm order. A label at entry must preserve that evidence when it is deeper than the restored cursor. Combine compatible expectations at a tie and retain the priority of a custom error at that position. On an empty success include eligible hints from earlier failures at that position. A successful arm that consumed input leaves its own hints.

Choice ends when an arm succeeds. In `(p <|> q) *> r`, rejection by r cannot reopen that choice. In `(p *> r) <|> q`, ordinary rejection by r abandons the entire left sequence. The consumption of a sequence still matters for progress, labels and hints. Consumption alone never commits an alternative. Keep the failed arm’s recovery position available separately from the retry cursor. A recovery rule starts there with the restored grammar.

[Manifest example](../../docs/IdiomaticCoD.md#supply-the-current-parse-to-a-reusable-grammar-rule) · [Action results and cleanup](Monad.md#parser-choice-and-sequencing)

### Choosing an element

The following signature illustrates the unreleased [synchronous
producer rule](../Calls.md#view-results-of-here-producers).

```cod
proc choice(here first() -> view E, here second() -> view E) -> view E ∀[E]
```

Each producer establishes its contract independently. The enclosing
procedure must explicitly return the winning result under one
[compatible contract](../ResultsAndCleanup.md#joining-results-of-here-producers).
For readonly loans the bound includes all published possibilities
from both arms. One successful call delivers just the selected loan.
The input still requires only its three operations.

Invoke the first arm under the [choice checkpoint](#backtracking-at-choice).
A producer can return an element while the parse outcome records
failure. Keep the result private until the arm succeeds and required
cleanup permits delivery. Discard a rejected arm's result. On
ordinary rejection restore entry before trying the second arm.
Respect a [cut](#committing-to-a-production) and propagate exceptions
under their ordinary rules. A supplier-directed return retains its
lexical destination. Neither an unsuccessful choice nor a cancelled
delivery writes the caller's destination.

See [the failed arm that returns a span](../../design/ParserCombinatorLibSupport.md#when-an-arm-returns-a-span-and-fails).

A grammar that retains a reader for later calls can use the unreleased
[`action read:[-> view E] with Parsing in G`](../Calls.md#view-results-of-action-invocations).
Preparing it selects the receiver in G. Invoking it observes the
effective parsing context at that call. Preserve the established
invocation result through [bind and choice](Monad.md#composing-actions-with-view-results)
and apply the same success and cleanup requirements. The synchronous
`here` form gives no permission to store its producer as an action.

## Committing to a production

`pcl` provides `proc cut() -> void`. It requires the current parse context. A call commits every choice currently open in the innermost recovery item, then returns normally. The outermost parse supplies the initial scope. The call itself consumes no input, registers no diagnostic and publishes no result.

- Ordinary calls, sequencing and `>>=` share that scope. If the length reader calls `cut()` and returns a length, a later payload failure still commits the enclosing frame choice.
- Choices entered after the call can retry as usual. If they exhaust their arms, a rejection reaching an earlier committed choice skips its siblings in either grouping of `<|>`. Preserve the selected production's diagnostic and recovery position, even if an abandoned sibling failed farther ahead.
- Entering a nested recovery item isolates its cuts and its recovery destination. On leaving the item, restore the enclosing commitment, including a cut made before entry. The items may share a session.

Run required cleanup. A committed rejection discards the failed item's tentative result and restores its entry grammar state before recovery. The recovery policy decides whether to register the error and where to resume. Without recovery the rejection fails the parse. A checked departure keeps its own handling. [Placement and nested recovery](../../design/ParserCombinatorLibSupport.md#where-to-cut)

## Transactional parsing state

A grammar that learns an operator while reading a file must be able to abandon that declaration when an enclosing alternative fails. The [v0.5.1 parser API](https://github.com/e-wrks/cod-lang/blob/v0.5.1/spec/libraries/Parser.md) predates this addition.

`pcl` exports the [nominal numeric brand](../Storage.md#nominal-and-opaque-brands) `type GrammarMark =: UInt64`. The writable field `ParseState.visible` has type `GrammarMark`. `fresh_run` initializes it to `0:GrammarMark`. Use the same initializer when constructing an empty state directly. Assigning a `ByteOffset`, `ByteLength` or plain `UInt64` to this field fails type checking.

The grammar determines which data are visible at each mark. For an append-only operator table the mark counts visible rows. A grammar with several tables can use it as an index into its own saved states. A mark can recur after rollback. The brand supplies neither bounds checking for the table nor proof of which session produced a mark.

A **checkpoint** saves the state at entry to a speculative parse. Each nested parse starts with the enclosing layer's current value of `visible`. A successful child ordinarily leaves its value for its parent. The parent's entry checkpoint remains valid. Restoring a checkpoint also restores `visible`, even if the byte offset did not change. The library manages these layers.

| Boundary | Effect on the grammar's visible state |
| --- | --- |
| `attempt` | Retain a successful child's changes. Restore entry on rejection. |
| `<\|>`, `ordered_choice` and `choice_of_three` | Restore entry on every ordinary rejection, including the last. Only a successful alternative can leave its changes. Selecting a failure for its diagnostic or recovery position cannot revive its grammar edits. |
| `optional` | Retain the matched child's changes. Restore entry on absence or failure. |
| `look_ahead` | Restore the entry value on both success and failure. |
| `repeat_to_end` and `repeat_until` | Checkpoint each item. Keep earlier successes when an item fails or violates the progress check. Discard that item's changes. A closer probe restores its grammar edits on rejection. Its own consumption and progress checks still distinguish an absent closer from a malformed one. |
| `with_recovery` and `with_line_recovery` | On failure give the recovery rule the original failure and its recovery cursor, with the grammar state from before the failed construct. Keep the recovery rule's changes on success. Discard them if recovery fails. |

The same byte offset can occur in several layers. Passing an offset to `move_cursor` or `restore_choice_entry` alone leaves `visible` unchanged. A successful lookup or a diagnostic can outlive a branch. Keep the data needed by live checkpoints and surviving results intact. Finish initializing a new row before advancing the visible count. Restoring visibility does not reclaim storage, reverse an ownership transfer, or undo other writes or I/O.

Use `attempt` when a standalone probe needs restoration on rejection outside a choice. For shared prefixes, ordinary choice already provides it. [Operator example](../../docs/IdiomaticCoD.md#keep-operator-declarations-local-to-a-parse) · [Nested rollback](../../design/ParserCombinatorLibSupport.md#when-a-complete-declaration-must-disappear)
