# Parser library API

The bundled namespace is `pcl`. A grammar chooses its parsers and combinators and supplies the source revision, grammar, run and output under their actual owners. A public operation whose contract belongs to one session, diagnostic, completed bundle or fixity table is an ordinary named OO member. Independently selected parsing policies and algorithms stay free. The table gives the migration from the [installed parser entry](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/booter/library/pcl/__modu__.cod). These are proposed API changes to that implementation.

| Receiver or free family | Source and behavior |
| --- | --- |
| `ParseSession` | Move `move_cursor`, `restore_choice_entry`, `finish_error`, `register_diagnostic` and `finish_diagnostics` to the session. For example, `session.register_diagnostic(issue)` snapshots the issue in the run owner. `session.finish_diagnostics(issue)` delivers the ordered bundle for the selected history, including the terminal failure when applicable. |
| `Diagnostic` | Move `custom_failure`, `expected_failure` and `unexpected_failure` to the working issue. They keep the original offset and source span, label or message, and their original owner and allocation requirements. |
| `DiagnosticBundle` | Replace `visit_diagnostics(bundle) (issue) => { … }` with `bundle.visit() (issue) => { … }`. The synchronous observer borrows each diagnostic while its run and source revision are live. Preserve ascending offsets, newest first at a tie, including duplicate registrations. |
| `InfixTable` | Move exact spelling lookup `infix_at(table, source, first, past)` to `table.infix_at(source, first, past)`. The table owns its vocabulary. The span still denotes bytes in the caller’s revision. |
| Indexed source | `SourceBytes` aliases a named byte array. Use its intrinsic `.size` for the byte count. Remove the child module’s free `len(source)`. Keep `locate_source_position` free. It takes the bytes and the separate line index of the same revision and fills the result under its own owner. |
| Construction and run | `fresh_run`, `run_in`, `infix_table` and `expression_exit` are free. They construct storage or coordinate caller-selected grammar, observation and state. |
| Parser composition | `attempt`, `look_ahead`, `observing`, `ordered_choice`, `sequence`, `sequence_with_diagnostics`, `with_recovery`, `repeat_to_end`, `repeat_until`, `label` and `end_of_input` stay free. The grammar selects control, commitment, checkpoint and hint behavior independently of the session type. |
| Token and recovery algorithms | `expect_chunk`, `match_chunk`, `match_keyword`, `take_byte_run`, `take_bounded_bytes`, `line_trivia_end`, `skip_line_trivia`, `skip_line`, `recover_line`, `read_bounded_decimal` and `read_bounded_decimal_with_hint` stay free. The grammar supplies its source, bounds, spelling, predicate or recovery policy. |
| Expression algorithms | `classify_operator`, `expression_end`, `expression_arguments`, `parenthesized_expression`, `infix_expression` and `infix_expression_line` stay free. Their authors combine vocabulary, a source revision, typed grammar callbacks and the actual result owner. |
| Rendering | `render_diagnostic` stays free. It combines a selected issue, original indexed revision and explicitly supplied output. Its writer operations use the [writer members](String.md#building-and-rendering). |

The root continues to publish the selected types and aliases for runs, states, errors, outcomes, hints, spans, sources, lines, positions, diagnostics, fixities, operator spans and typed result slots. Each type carries its public member families. A child implementing a new member on a type defined in another child needs a permitted import of that type. Publish the resulting type interpretation from the child and the entry. Remove the migrated bare exports. Source that selected a bare name for extension must select the receiver type with the proper grant.

For example, in the transfer manifest, a recovered parse can call `session.register_diagnostic(issue)`. After finalization, `bundle.visit()` reports offsets 14, 39, 54 and 55 against the same indexed source. The recovered route at [75,95) remains in the output owner after the run owner closes. An end-to-end migration must exercise these calls through the public entry with its free parser combinators. [Existing manifest and runner](https://github.com/e-wrks/cod-seed/tree/37994a028fd8b160ecd1f94876e296a98bb81a90/workloads/level-3/transfer-manifest)

### Direct child selections

A client may also select a public child directly. In `pcl/Diagnostics.cod`, move the operations on a working diagnostic to that receiver. These are `expect`, `expect_byte`, `expect_token_span`, `add_missing`, `union_expected`, `copy_failure`, `snapshot_failure` and `unexpected_at`. For a copy the receiver is the destination. A snapshot allocates an independent header under the same checked owner.

The snapshot method has the signature `export func (const Diagnostic in P).snapshot_failure() -> ref const Diagnostic in P ∀[owner P]`. The [explicit receiver](../Calls.md#short-and-explicit-instance-receivers) reads the diagnostic through readonly `self`. Its declared result in P permits the caller to supply [allocation authority](../Storage.md#owner-qualified-construction) through P. Using `const owner P` would reject the allocation.

The manifest renderer’s direct selection of `expect` becomes selection of the child’s `Diagnostic` interpretation and a call to `issue.expect(kind, spelling)`. Allocation helpers `diagnostic_scratch` and `continuation_label` create a distinct object using an established owner. `merge_choice_failure` applies choice policy to the two branch errors. These are independently selected operations. In `pcl/Fixities.cod`, `unique_fixities` checks spellings and rows before a table is constructed and likewise remains free. Child visibility introduces no additional bare names in the root. [Direct manifest caller](https://github.com/e-wrks/cod-seed/blob/37994a028fd8b160ecd1f94876e296a98bb81a90/workloads/level-3/transfer-manifest/RenderedBytes.cod)

## Transactional parsing state

**Agreed for the next library revision.** A grammar that learns an operator while reading a file must be able to abandon that declaration when an enclosing alternative fails. The [v0.5.1 parser API](https://github.com/e-wrks/cod-lang/blob/v0.5.1/spec/libraries/Parser.md) predates this addition.

`ParseState` has a writable field `visible:UInt64`. `fresh_run` initializes it to zero. When constructing `ParseState` directly, include `visible <- 0` for an empty vocabulary. The grammar determines which of its data are visible at each value. For an append-only operator table, `session.state.visible` counts the visible rows. A grammar with several tables can use it as an index into its own saved states. The cursor, number of published results and number of registered diagnostics have independent meanings.

A **checkpoint** saves the state at entry to a speculative parse. Each nested parse starts with the enclosing layer's current value of `visible`. A successful child ordinarily leaves its value for its parent. The parent's entry checkpoint remains valid. Restoring a checkpoint also restores `visible`, even if the byte offset did not change. The library manages these layers.

| Boundary | Effect on the grammar's visible state |
| --- | --- |
| `attempt` | Retain a successful child's changes. Restore entry on rejection. |
| `ordered_choice` and `choice_of_three` | Start a retry with the entry value. Only a successful alternative can leave its changes. Selecting a failure for its diagnostic or cursor cannot revive its grammar edits. |
| `optional` | Retain the matched child's changes. Restore entry on absence or failure. |
| `look_ahead` | Restore the entry value on both success and failure. |
| `repeat_to_end` and `repeat_until` | Checkpoint each item. Keep earlier successes when an item fails or violates the progress check. Discard that item's changes. The closer in `repeat_until` follows the same rule as the first alternative of an ordered choice. |
| `with_recovery` and `with_line_recovery` | On failure give the recovery rule the original failure and its recovery cursor, with the grammar state from before the failed construct. Keep the recovery rule's changes on success. Discard them if recovery fails. |

The same byte offset can occur in several layers. Passing an offset to `move_cursor` or `restore_choice_entry` alone leaves `visible` unchanged. A successful lookup or a diagnostic can outlive a branch. Keep the data needed by live checkpoints and surviving results intact. Finish initializing a new row before advancing the visible count. Restoring visibility does not reclaim storage, reverse an ownership transfer, or undo other writes or I/O.

These rules preserve the [choice and sequencing policy](Monad.md#choice-and-sequencing-in-the-trial). A committed failure can prevent retry while leaving the previous vocabulary available to recovery. Successful false and zero results still select a branch. Checked departures propagate as before. [Operator example](../../docs/IdiomaticCoD.md#keep-operator-declarations-local-to-a-parse) · [Nested rollback](../../design/ParserCombinatorLibSupport.md#when-a-complete-declaration-must-disappear)
