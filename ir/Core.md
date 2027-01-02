# Which span reached `named`?

[CoD¹ IR](README.md) · [Plan #201](https://github.com/e-wrks/cod-lang/issues/201) · [Prepared operations](../design/CoDIR.md#from-module-worlds-to-execution)

The [lookup translator](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/workloads/booter/lookup/Methods.cod#L22-L25)
recognizes a type such as `SourceLines` by calling
[`named(text, site.first, site.past, name)`](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/compiler/Spelling.cod#L9-L17).
This earlier experiment used `word` in the translator and `locate_span`
in the input. The production reader itself also needs the library’s
`source_position` to [report an error](#which-writes-survive-a-failed-line-lookup)
before any translated program can run.

The span of `SourceLines` in `x SourceLines` is [2, 13). Reuse the
second operand in the third position and the call still takes two
`ByteOffset` values. The length test now sees zero instead of eleven.
Conversely, an empty span can have two equal offsets with the right wiring.

| [Positional argument](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults) to `named` | Required source in `word` |
| --- | --- |
| `source` | The readonly `text` loan, retaining its owner |
| `first` | The first field of the by-value `site` input |
| `past` | The past field of that same input |
| `text` | The readonly `name` loan, retaining its owner |

Both projections use the same [ByteSpan](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/bundled/pcl/IndexedSource.cod#L12).
The two formal owner roles can have the same actual owner. The test is
about the origin of each operand and the selected call whose Boolean
result reaches the return.

## Run the Lean graph

From `ir/` with Lean 4.37.1, run in a POSIX shell.

```sh
(
  set -e
  out=$(mktemp -d)
  trap 'rm -r "$out"' EXIT
  lean -DwarningAsError=true -o "$out/Graph.olean" Graph.lean
  export LEAN_PATH="$out"
  lean -DwarningAsError=true -o "$out/Supplies.olean" Supplies.lean
  lean -DwarningAsError=true Offered.lean
  lean -DwarningAsError=true CapRelay.lean
  lean -DwarningAsError=true -o "$out/Core.olean" Core.lean
  lean -DwarningAsError=true Named.lean
  lean -DwarningAsError=true -o "$out/Position.olean" Position.lean
  lean -DwarningAsError=true -o "$out/Distance.olean" Distance.lean
  lean -DwarningAsError=true -o "$out/Search.olean" Search.lean
  lean -DwarningAsError=true -o "$out/LocateSpan.olean" LocateSpan.lean
  lean -DwarningAsError=true Coordinates.lean
  lean -DwarningAsError=true -o "$out/Location.olean" Location.lean
  lean -DwarningAsError=true -o "$out/ReaderLine.olean" ReaderLine.lean
  lean -DwarningAsError=true -o "$out/Render.olean" Render.lean
  lean -DwarningAsError=true -o "$out/Decimal.olean" Decimal.lean
  lean -DwarningAsError=true -o "$out/Header.olean" Header.lean
  lean -DwarningAsError=true -o "$out/Visible.olean" Visible.lean
  lean -DwarningAsError=true -o "$out/Escape.olean" Escape.lean
  lean -DwarningAsError=true -o "$out/Excerpt.olean" Excerpt.lean
  lean -DwarningAsError=true -o "$out/Unexpected.olean" Unexpected.lean
  lean -DwarningAsError=true -o "$out/Custom.olean" Custom.lean
  lean -DwarningAsError=true -o "$out/CustomOutput.olean" CustomOutput.lean
  lean -DwarningAsError=true -o "$out/Expected.olean" Expected.lean
  lean -DwarningAsError=true -o "$out/Working.olean" Working.lean
  lean -DwarningAsError=true -o "$out/Saved.olean" Saved.lean
  lean -DwarningAsError=true -o "$out/Payload.olean" Payload.lean
  lean -DwarningAsError=true -o "$out/Kept.olean" Kept.lean
  lean -DwarningAsError=true -o "$out/Visitor.olean" Visitor.lean
  lean -DwarningAsError=true -o "$out/Linked.olean" Linked.lean
  lean -DwarningAsError=true Details.lean
)
```

[Core.lean](Core.lean) checks the proofs and prints three pairs.
The first component is for `word`, the second for `miswired`.

| Observation | Original | Changed |
| --- | --- | --- |
| Operand origins accepted | `true` | `false` |
| Length matches eleven at [2, 13) | `some true` | `some false` |
| Length matches zero at [2, 2) | `some true` | `some true` |

## Follow the edges

1. Enter the [body](Graph.lean) at `word.entry`. Two points prepare
   readonly locals from the two projections. Each read records its
   input and field. The local slot identifies the saved result.
2. Follow the second point to the call. `returning` uses that key in
   both the body and the prepared target table. It checks the selected
   interpretation, family and method and follows the normal completion
   to a return of that call's Boolean result.
3. `inputs` checks the four formal links in order and retains the two
   loan sources and owner roles. `accepts` follows each offset operand
   back through the slot it reads. `miswired` changes just the third
   operand to read the first slot.
4. `run` evaluates the projections into slots before reading the
   operands. The theorem `ordered` proves that for any accepted body
   and target table this supplies the four arguments above and returns
   the callee's answer. Taking `read` to be the identity keeps the two
   projection paths visible even when the offsets coincide.

`accepted` establishes acceptance for the concrete Lean graph.
`wordResult` and `repeatedFirst` prove what each graph passes for
arbitrary field values and an arbitrary Boolean implementation of
`named`. The examples use just the length test to expose the difference.

## Where does the comparison stop?

[Named.lean](Named.lean) follows the control points in the callee
[`Spelling.named`](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/compiler/Spelling.cod#L9-L17).
A different length and a different byte both lead to the same false
return. An equal byte resumes the current traversal. Exhausting the
[exclusive range](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Iteration.md#range-and-slice-values)
leads to the true return, including when the range is empty.

Change just the byte mismatch edge to resume. The positive case,
length check and empty case all still pass. Each row below gives
the answer and number of byte pairs compared for `x SourceLines`.
The program prints the two results as options. An unavailable byte
when a read is attempted gives `none`.

| Span | Spelling | Original | Changed |
| --- | --- | --- | --- |
| [2, 13) | `SourceLine` | false, 0 | false, 0 |
| [2, 13) | `XourceLines` | false, 1 | true, 11 |
| [2, 13) | `SourceLineX` | false, 11 | true, 11 |
| [2, 13) | `SourceLines` | true, 11 | true, 11 |
| [2, 2) | empty | true, 0 | true, 0 |

The proofs on the Lean points retain the return point as well as the
answer and count. `differentLength` holds for any source reader.
`firstMismatch` needs readable bytes only through the first difference,
after any matching prefix. `allEqual` uses each byte in the spelling.
`changedEdge` shows that even a differing byte resumes the traversal
in the changed graph.

## Which bytes reached the comparison?

Both operands of [the byte test](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/compiler/Spelling.cod#L14)
are `UInt8`. Keep the back edge and returns unchanged for the following
two experiments. The same loop now reads its operands from `uses`.

- The source element belongs to input 4. The selected addition takes
  `first` from input 5 and the loop's `ByteLength` index. It gives a
  [`ByteOffset`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md#moving-between-endpoints).
- The spelling belongs to input 7. Its byte operation uses that same
  index converted to its [exact backing](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#numeric-brands)
  `UInt64`. It starts at zero within the string.

`operands` proves which two results reach the test for an arbitrary
reader. The loop reads bytes. `sharedOwner` observes the input,
actual owner and position. Equal owners and equal positions still
leave two distinct input links.

`sourceTwice` keeps the spelling read but sends the source byte to
both operands. `spanIgnored` uses `(i:UInt64):ByteOffset` for the source,
an in-bounds offset that drops the displacement. The last eight output
pairs exercise these changes. Numbers count compared byte pairs.

| Change | Source and span | Spelling | Original | Changed |
| --- | --- | --- | --- | --- |
| Repeat source byte | `a界` [1, 4) | `畍` | false, 3 | true, 3 |
| | `a界` [1, 4) | `界` | true, 3 | true, 3 |
| | `a界` [1, 4) | `a` | false, 0 | false, 0 |
| | `a界` [4, 4) | empty | true, 0 | true, 0 |
| Drop displacement | `x SourceLines` [2, 13) | `SourceLines` | true, 11 | false, 1 |
| | `a界!` [1, 4) | `界` | true, 3 | false, 1 |
| | `a界!` [0, 1) | `a` | true, 1 | true, 1 |
| | `a界!` [5, 5) | empty | true, 0 | true, 0 |

## Which argument supplies the line start?

[Position.lean](Position.lean) starts with the selected
[`source_position` declaration](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/pcl/SourceStorage.cod#L9-L12)
and the [call at line 37](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/pcl/SourceStorage.cod#L37).
Both offsets have type `ByteOffset`. At byte 9 of the
[sample](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/workloads/booter/lookup/check.py#L18)
the line starts are 0, 7 and 18. The caller needs `line_index = 1`,
`line_start = 7` and `offset = 9` to report line 2, byte column 3.

The following edits keep the declaration fixed. The written list names
the destination of each argument by **position**. The entry list gives
the saved argument position for each formal. The graph uses distinct
argument and input links for these edges. Zero is a valid position.

| Revision | Arguments of `source_position` | Written → formal | Formal → saved |
| --- | --- | --- | --- |
| 1 | `low, lines[low], offset` | 0,1,2 | 0,1,2 |
| 2 | `low, offset -> offset, lines[low] -> line_start` | 0,2,1 | 0,2,1 |
| 3 | `lines[low] -> line_start, offset -> offset, low -> line_index` | 1,2,0 | 2,0,1 |
| 4 | `low -> line_index, lines[low], offset` | 0,1,2 | 0,1,2 |
| 5 | `offset -> offset, lines[low] -> line_start, low -> line_index` | 2,1,0 | 2,1,0 |
| 6 | `lines[low] -> line_start, low -> line_index, offset -> offset` | 1,0,2 | 1,0,2 |

The [run above](#run-the-lean-graph) prints both directions for revision 3,
then the [saved and received values](Coverage.md#which-offset-starts-the-line)
`[1,9,7]` and `[1,7,9]` for revision 2. Only revision 3 in this table
detects using the forward permutation for both directions.

* `bind` follows [CoD v0.11.0 argument binding](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).
  It derives each destination from the operand's position or written
  label and the formal names before checking `Argument.formal`.
  A default request has no expression. This signature requires three
  explicit arguments. Unknown or duplicate labels, lost or extra slots,
  and default requests produce no plan. `positionalLast` proves that an
  accepted triple ending in a positional argument must be in declaration
  order throughout. Removing the last label fails in revisions 2, 5 and 6,
  even with the middle label in position in revision 5.
* `writtenOrder` and `declarationOrder` give the two link orders.
  `fromSaved` shows that following the bound links to saved observations
  agrees with observing the operands they designate.
* `accepts` also checks this caller's sources. For any accepted operation
  and call, `supplied` proves that the readonly selection uses `lines`
  and `low`, and that entry sees observations of `low`, that element
  and the `offset` input in order. The owner may vary. Swapping only
  formal links fails binding. Swapping only offset operands passes
  binding but fails the origin check, even if their bits agree.

The inputs include the selected callee and signature, its public names,
the call at `siteKey`, and the normal indexed read with its owner.
The read function is a pure observation of each operand. The example
supplies the search results. Parsing, overload selection, owner validity,
evaluation effects and the callee's arithmetic are outside these proofs.

## Does a prepared line reach its receiver?

[`Distance.lean`](Distance.lean) takes the three saved inputs through
the [return in `source_position`](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/pcl/SourceStorage.cod#L9-L12).
The [first expression](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/ResultsAndCleanup.md#structural-results-and-receiving-lists)
prepares line 2. The second calls
[`byte_distance`](https://github.com/e-wrks/cod/blob/b8b7df60982c0db94b2f8aec292d20b11ec5f7a5/bundled/bytes/Storage.cod#L15-L18)
before it can prepare a column. For `first > past`, CoD v0.11.0
[requires a failure](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md#moving-between-endpoints)
before delivery.

`afterSearch` uses the preceding binding and entry operations. The
`lineTwo` controls supply index 1 and line start 7. The two printed
observations give the prepared prefix by field link, the error and the
writes by target.
The prefix records work done before any cancellation.

| Call at byte 9 | Prepared | Error | Fresh receiver writes |
| --- | --- | --- | --- |
| Displaced labels, offsets 7 and 9 | 31 → 2, 32 → 3 | None | 51 → 2, 52 → 3 |
| Exchanged sources, offsets 9 and 7 | 31 → 2 | `AssertionFailedError` | No receipt |

* `interrupted` follows the false edge of `Operation.test` to
  `raiseError` and propagation. For any reversed endpoints the line
  was prepared and neither field is delivered, independently of the
  receiving list. Starting at the distance call loses the prefix.
  Redirecting just the false edge in `bypass` reaches the subtraction
  instead. The check observes that edge before any invalid arithmetic.
* `completed` follows the ordinary return from `ByteOffset` through
  its backing to `ByteLength`. It supplies both fields to reception.
  `freshWrites` derives both writes for the original locals. At byte 7
  both input orders yield column 1.
* Reversing the receiver list keeps each source paired with its own
  target. Selecting only line still prepares the column. An empty
  receiving list gives a successful receipt with zero writes. The
  list identifies entries without imposing an order on their writes.

The theorems start at the selected three-input body. They use integer
arithmetic for the supplied primitive sites. Apply them to representable
inputs and results. The selected methods, the distance call's operand
order and ordinary continuation, the resolved field and local links,
and fresh targets are given. Search, overflow, error object construction,
cleanup, handlers and writes to the caller's final record are outside.
An unsupported path yields `none`. The failed assertion is a distinct
observation with an error and no receipt.

## Which coordinate belongs to each label?

[Coordinates.lean](Coordinates.lean) resolves the labels in the
[`source_position` return](https://github.com/e-wrks/cod/blob/37b8f631df82e22b8cf619e6b40269d348a9953a/bundled/pcl/SourceStorage.cod#L9-L12)
and the [receiving list](https://github.com/e-wrks/cod/blob/37b8f631df82e22b8cf619e6b40269d348a9953a/bundled/pcl/SourceStorage.cod#L37-L39)
against the same declared result. CoD v0.14.0 specifies
[written preparation order](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/ResultsAndCleanup.md#reception-under-a-view-binder)
and [receiving destinations](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/ResultsAndCleanup.md#receiving-destinations-and-overlap).
An omitted source label uses the local name. In
`{ val c <- byte_column, val l <- line }`, the explicit source labels
choose the fields and the local links still choose the destinations.

Run the [Lean sequence](#run-the-lean-graph). At index 1, line start 7
and byte 9 the result is 2:3. Swapping complete entries on just one
side exposes a positional implementation. Swapping both can hide it.

| Edit | Prepared in written order | Fresh locals by target |
| --- | --- | --- |
| Return column first | 32 → 3, 31 → 2 | 51 → 2, 52 → 3 |
| Receive column first | 31 → 2, 32 → 3 | 52 → 3, 51 → 2 |
| Return column first with distance inputs 9 and 7 | Empty before the assertion | No receipt |

`byField` proves the final point receives line `low + 1` and column
`past - first + 1` for both orders on each side when `first ≤ past`.
The proof follows the two return expressions through the distance check,
fresh locals and final field reads. Exchanging **only** the return labels
legally changes the answer to 3:2. A duplicate return label cannot supply
the pair. Two distinct locals can both read the same result field.

Supply the selected two-field declaration, expression sites, fresh local
links and storage, one activation and the successful search inputs.
The theorem uses mathematical integers for representable arithmetic.
The examples vary the return and receipt fragments independently.
Parsing, selection of primitive operations, overflow, cleanup and
production execution are outside this result.

## Which line owns an exact start?

[Search.lean](Search.lean) follows
[`locate_source_position`](https://github.com/e-wrks/cod/blob/863160b6c9a13ec77e40c24fa4d4a21d32ff19a9/bundled/pcl/SourceStorage.cod#L23-L39)
up to the two fresh locals. For the 18-byte sample, supply the
readonly line starts `[0, 7, 18]`. Changing only the comparison of
`lines[middle]` with the requested byte from `<=` to `<` passes
both the size and distance assertions at every offset in the table below.
The search output compares the two receipts as (line, byte column).

| Offset | Original | Strict comparison |
| --- | --- | --- |
| 6 | (1, 7) | (1, 7) |
| 7 | (2, 1) | (1, 8) |
| 9 | (2, 3) | (2, 3) |
| 18, EOF | (3, 1) | (2, 12) |

* `outside` follows the first assertion for any offset past
  [the source size](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Bytes.md#size-and-length).
  This raises `AssertionFailedError` before the search, with no
  prepared fields or receipt. EOF itself is valid. For an empty
  source with starts `[0]`, the loop body never runs and the answer
  is (1, 1).
* `predecessor` assumes a nonempty, nondecreasing table starting at
  zero and an offset within the source or at its end. The start at
  `low` qualifies and all entries from `high` onward are too late.
  While the interval has more than one entry, the midpoint lies
  strictly between the bounds. Each update shrinks the interval, so
  the table size bounds the number of loop tests. At byte 9 the last
  probe reads 18. The final selection reads 7 from `lines[low]`.
* `delivered` follows the original call through binding and
  `byte_distance` to both writes. If `i` is the last qualifying index,
  the values are `i + 1` and `offset - lines[i] + 1`. The same handoff
  runs the labelled controls. Exchanging the two offsets at byte 9
  still leaves a prepared line before the later assertion fails.

The interval proof keeps both reads within the
[logical array domain](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#array-size-and-index-type).
An edit to read `lines[high]` would use index 3 at count 3 on the
first iteration. That operand link is unsupported here (`none`).
The example does not route an indexed exception. It assumes the
table describes this source revision, the selected primitive sites
have their stated meanings and the arithmetic fits. It neither builds
the table nor writes the caller's final record.

## Which record received the end position?

[LocateSpan.lean](LocateSpan.lean) follows
[`locate_span`](https://github.com/e-wrks/cod/blob/863160b6c9a13ec77e40c24fa4d4a21d32ff19a9/compiler/SourcePosition.cod#L59-L66)
into the [two assignments](https://github.com/e-wrks/cod/blob/863160b6c9a13ec77e40c24fa4d4a21d32ff19a9/bundled/pcl/SourceStorage.cod#L37-L39)
after each successful lookup. Take the two ordinary records from
[`diagnostic_span`](https://github.com/e-wrks/cod/blob/863160b6c9a13ec77e40c24fa4d4a21d32ff19a9/compiler/SourcePosition.cod#L78-L87).
Both have the same lexical owner. The example supplies writable loans
to targets 71 (`start`) and 72 (`finish`).

At empty EOF the two positions agree. Redirecting the second loan to
`start` still computes (3, 1) twice, but leaves `finish` untouched.
The output records each [payload transfer](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#payload-transfer-and-place-selection)
as (target, member, value), followed by the byte position of any failed
assertion or propagating call in the caller. Members 33 and 34 are
the record's line and column. Fields 31 and 32 belong to the earlier
structural result.

| Span | Graph | Writes grouped by call | Failure |
| --- | --- | --- | --- |
| [7, 18) | Original | 71 gets (2, 1), 72 gets (3, 1) | None |
| [18, 18) | Original | 71 gets (3, 1), 72 gets (3, 1) | None |
| [18, 18) | Second loan redirected | 71 gets (3, 1) twice | None |
| [7, 9) | Original | 71 gets (2, 1), 72 gets (2, 3) | None |
| [7, 9) | Same record supplied twice | 71 gets (2, 1), then (2, 3) | None |
| [7, 9) | Inner offsets exchanged | 71 gets (2, 1) | Second call at 2387 |

The last row changes both inner calls. The first distance still has
equal endpoints. The next uses 9 then 7 and propagates an assertion
failure. The earlier writes remain. For [9, 18) that edit fails in
the first call at 2331, leaving no writes.

* `reversed` and `pastEnd` prove the two prior failures have no
  writes. The order check at 2275 takes precedence over the source
  size check at 2300.
* `bothFields` follows the local slots to the two assignments.
  `destinations` takes successful local receipts at the two offsets
  and proves which record and member receive each value. The targets
  can coincide. When the caller supplies 71 for both, the second
  call writes that record again.
* The runnable cases use the preceding search with starts
  `[0, 7, 18]`. Each call uses its own local receipt. Its temporary
  targets 51 and 52 have meaning only inside that invocation.

The example starts with the selected calls, source and table inputs,
live loans and established permissions. It observes the ordered field
writes. It leaves record construction, alias analysis, simultaneous
receipt conflicts and later reads of the stored values outside.

## Which revision supplied the line starts?

[Location.lean](Location.lean) follows
[`locate(file, …)`](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/workloads/booter/lookup/Direct.cod#L12-L19)
through [two ordinary calls](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/workloads/booter/lookup/Location.cod#L7-L17).
The first takes a readonly `ReachedText`. The second takes a readonly
`Revision` from `provider.revision`. Both take two byte offsets followed
by two writable points. The second passes `body.source` and `body.lines`
with those same four inputs to `locate_span`.

The [source variants](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/workloads/booter/lookup/check.py#L73-L96)
give both methods the name `locate` and also try
`const ref body = provider.revision`. The example uses the original
argument spans and the edited sites of the local variant. Reversing
the effective candidate list tests order independently of source layout.

* **Selection.** Supply the visible family at each site, the declarations
  in one interpretation and the established type of `file`. For these
  disjoint [CoD v0.11.0 overloads](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#overload-resolution),
  `choose` needs only the nominal first input and the common call shape.
  It looks up the five ordinary inputs of each candidate. `picked`
  proves the choices 21 then 20 and the field links 41, 42 and 43.
  `otherOrder` and `reversedHeads` show why reversing the candidates
  preserves the result, including refusal. A foreign formal link for
  the same `ByteOffset` fails the subsequent link check.
* **Binding.** `project` follows the [product declarations](https://github.com/e-wrks/cod/blob/9f091f988197b72d90954f92e71281c3339ace2f/compiler/Revision.cod#L19-L29).
  The [stored fields](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#stored-fields)
  have fixed bindings and required readonly targets in their container's
  owner. `sameLocal` proves that the fixed local leads to the same path
  as the direct read. Changing its initializer to `provider.path`
  consistently gives the local and its use type `SourceBytes`. Neither
  method accepts that input.
* **Use.** Supply live edges keyed by base and field in one read region.
  `fromRevision` proves that both lookups start at the selected revision
  and pass its source size and line table with the original offsets
  and point loans to the span input. The two points live in a separate
  lexical scope in the sample. The checks then run the existing search,
  distance and field writes.

Both supplied sources have 18 bytes. At [7, 8) the same two destination
records receive different coordinates. Looking only at the size or
even the coordinates would miss a change to the source target alone.

| File | Revision | Source | Line table | Starts | Start 71 | Finish 72 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | 5 | 6 | `[0, 7, 18]` | 2:1 | 2:2 |
| 2 | 4 | 7 | 8 | `[0, 5, 18]` | 2:3 | 2:4 |

This fixture supplies valid live records, unique stored edges, valid
tables and established lifetimes. Reading files, forming the family,
general overload resolution and lowering remain outside the check.

## Which writes survive a failed line lookup?

Delete the last label from the [mixed call](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/workloads/booter/labels/README.md#try-an-edit)
in the input copy of `SourceStorage.cod`, leaving `lines[low] -> )`.
The reader needs its own prepared `source_position` to locate that
syntax error. The input’s damaged call cannot provide it.

### The live visit

[Visitor.lean](Visitor.lean) follows the [loan and refusal](Coverage.md#which-issue-reaches-the-observer)
through the later `report_findings` wrapper. The caller below shows
the earlier inline visit.

In [`analyze`](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/compiler/Project.cod#L74-L95)
the read owns the source, line starts and reached revision.
[`reports.visit`](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/bundled/pcl/DiagnosticBundles.cod#L137-L152)
lends a selected issue while the parse run is live.
[`keep_finding`](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/compiler/Project.cod#L280-L295)
links the client and a [retained diagnostic](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/bundled/pcl/DiagnosticStorage.cod#L97-L109)
in the read owner. They can survive the run’s cleanup.

[`render_finding`](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/compiler/Project.cod#L314-L324)
appends the filename and colon. It takes both arrays from the client
revision even when a declaration note names a different provider.
[`render_diagnostic`](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/bundled/pcl/Diagnostics.cod#L212-L224)
checks the unexpected span before lending a fresh point and the local
`past`. On success it uses the point for the coordinates and takes
the excerpt from `lines[position.line - 1]` up to `past`.

A rendering refusal skips the excerpt and note. The visitor’s
`assert rendered` then fails. A successfully rendered syntax error
can instead leave [`read_project`](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/compiler/Project.cod#L121-L141)
with retained findings and a normal negative result. A checked I/O
departure has its own exceptional route.

### The checked operation

[ReaderLine.lean](ReaderLine.lean) starts at
[`try_locate_line`](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/bundled/pcl/IndexedSource.cod#L18-L33).
It takes the source size, table, issue offset and live destinations as
inputs. It follows the [ordinary call](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/bundled/pcl/SourceStorage.cod#L22-L40)
through `Search.locate`, `source_position`, `byte_distance` and
`LocateSpan.writes`. The point’s one-based line selects the **next**
start directly. Subtracting one from the index here would select the
current start and fail the later test.

| Table, size 18 unless marked | Offset | Return or departure | Point writes | Write through `past` |
| --- | ---: | --- | --- | --- |
| `[0, 7, 18]` | 6 (LF) | true | 1:7 | 6 |
| Same | 9 | true | 2:3 | 17 |
| Same | 18 (EOF) | true | 3:1 | 18 |
| `[0, 7]` | 9 | true | 2:3 | 18 |
| `[0]`, size 0 | 0 | true | 1:1 | 0 |
| `[0, 7, 18]` | 19 | false | None | None |
| `[]` or `[1]` | 9 | false | None | None |
| `[0, 7, 19]` | 9 | false | 2:3 | None |
| Original, index with line minus one | 9 | false | 2:3 | None |
| Original, index with column | 9 | Index 3 outside count 3 | 2:3 | None |
| Original, exchanged inner offsets | 9 | Assertion failure | None | None |

* `needsWrite` excludes saved bits and readonly loans for `past`.
  `beyondSource` proves a normal false result with no writes for any
  table when the offset exceeds the size. This branch precedes the
  first table read.
* `useWrittenLine` starts from the two received scalar locals, proves
  which stores reach the point and uses that line for the index or
  the EOF branch. `lateMiss` retains the preceding writes.
  `lineEnd` writes the next start minus one to the selected scalar
  target. The guard `offset < next` supplies the precondition of the
  [checked subtraction](https://github.com/e-wrks/cod/blob/cf045f4f4d9cc5daf15f6b3a409bbfcb83991137/bundled/bytes/Storage.cod#L25-L28).
* The edited source supplies 1,447 bytes. The issue at byte 1381
  lies between starts 1285 and 1383. The reader writes 37:97 and
  end 1382. The check supplies this offset and the starts independently
  of issue selection and index construction.

CoD v0.11.0 defines [byte positions](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Parser.md#byte-positions-in-a-revision)
and [checked indexing](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#bounds-and-indexed-destinations).
The malformed tables are separate defensive controls supplied directly
to the helper. The example records the offending index and count for an
indexed departure. It supplies the selected primitive meanings and
assumes representable arithmetic.
It does not run the surrounding visit, output, handlers or cleanup.

## Which bytes reach the builder?

[`render_diagnostic`](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/bundled/pcl/Diagnostics.cod#L212-L236)
calls `append_visible_bytes` twice for an ordinary unexpected byte sequence.
In [Report.cod](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/workloads/render/Report.cod#L12-L32)
the detail builder and the issue live in the same region P. The builder
is a separate writable object. The renderer borrows the issue, source
and starts readonly.

[Render.lean](Render.lean) uses the size of the [22-byte input](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/workloads/render/Report.cod#L55-L70)
with starts `[0,2,22]` and the supplied [issue fields](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/bundled/pcl/WorkingDiagnostics.cod#L254-L265).
The two entries take the same builder and source in [written order](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).

| Issue | Position | Excerpt from the line table and local `past` | Unexpected bytes from the issue |
| --- | --- | --- | --- |
| Question mark | 1:1 | [0,1) | [0,1) |
| Tab, NUL and 0xFF | 2:10 | [2,21) | [11,14) |

Changing just the fourth operand of the excerpt to
`issue.unexpected_past` passes the first case. It cuts the second
excerpt short at 14. Passing the scalar’s initial zero instead gives
[2,0) at entry. That control stops before consuming the invalid range.

In a separate control the [project caller](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/compiler/Project.cod#L314-L325)
has already appended a filename and colon. Three observations distinguish
a normal refusal from a later departure.

* `invalid` proves a reversed or oversized unexpected span returns
  `false` with the earlier output intact, before initializing either local.
  The custom failure at byte 23 takes this path.
* `miss` preserves the lookup’s writes and leaves the builder alone.
  An empty index leaves both locals at zero. A damaged next start of 23
  leaves 2:10 in the point. Separately, swapping the inner offsets
  at byte 11 raises the distance assertion before either write.
* `excerptRange` starts with the helper’s successful stores of line
  `i + 1`, column and end. Assume `render_position` on that readonly
  point and the header append both succeed. The theorem preserves
  both effects and derives the first call’s arguments from `lines[i]`
  and the stored end, or a bounds departure with just the builder
  and source loans prepared. At EOF the excerpt is
  [22,22). Changing the subscript to `position.line` attempts index 3
  of 3. The earlier position and header calls still count.

The reference supplies selected sites, live inputs and the association
of their fields and elements with those loans. The effect list records
calls assumed to finish on one builder. To reach the second entry we
supply a null custom message, `UnexpectedBytes`, successful excerpt
output and both intervening appends. The check ends at the argument
boundary. It does not implement formatting, allocation, escaping or
failures within a builder operation. It uses only native Lean memory
and has no contact with a CoD process graph or DBMR.

## What survives a refused digit?

[Decimal.lean](Decimal.lean) follows the
[`render_position` call](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/bundled/pcl/Diagnostics.cod#L204-L210)
whose success the [excerpt example](#which-bytes-reach-the-builder)
supplies. The readonly point comes from the live line lookup for 2:10.
The other controls supply the two point fields directly. One writable
builder receives the row, colon and column in order.

[`append_decimal`](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/bundled/pcl/Diagnostics.cod#L25-L29)
first recurses on the quotient when the value is at least ten.
Each invocation uses its own `utf8_slice` result for the remaining
digit. At 37:97 both 7s use bytes [7,8) of `0123456789` at the same
site in different activations. Substituting the earlier producer in
the later call fails the activation check. Only the copied text goes
into the builder. The trace records the calls for inspection.

Both [dotted calls](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#named-dotted-calls)
use the selected [String overload](https://github.com/e-wrks/cod/blob/828ca58f778bd9f3c8aa5af3ec33e349cab87de3/bundled/string/Builder.cod#L11-L19),
including for the colon literal. Substituting the StringBuilder sibling
at either site leaves the supported fragment (`none`). The reference
supplies the selections and checks their use. It assumes the primitive
arithmetic on UInt64 inputs and the local one-byte String results.

* `trailingZero` starts with a successful quotient call on positive
  `n`. For `10 * n` the suspended invocation must still attempt its
  own zero, even if that append is refused. Changing `>=` to `>` at
  the recursion test preserves 37:97 but turns 10:100 into 0:00.
* `recursiveRefusal` and `rowRefusal` propagate the same refused
  request and the exact state it left. With `file.cod:` already
  present and both fields at the UInt64 maximum, refusing the next
  append at 18 bytes leaves `file.cod:184467440`. The attempted 7
  contributes no byte. Even an unusable separator and column leave
  that outcome unchanged. Refusing the final digit of 37:97 instead
  retains `37:9`.

The refusal is supplied at the boundary of a whole append. The check
stops at return or departure from `render_position`. It covers neither
partial writes within an append nor a growth policy, failure mechanism,
physical backing or general lifetime analysis.

## When can the excerpt start?

[Header.lean](Header.lean) joins the lookup, decimal calls and
[header append](https://github.com/e-wrks/cod/blob/9ac1c702d84de78af4e97d451f0b9e12c0831cc8/bundled/pcl/Diagnostics.cod#L215-L222)
before preparing the excerpt. `Render.run` still supplies both successful
calls and can continue to the unexpected bytes. `Header.run` uses the
same `Render.lookup` and `Render.excerpt`. Between them it runs
`Decimal.render` on the written point and appends the header literal
on the same builder. It stops at the first excerpt entry or an earlier
exit.

For the [fresh detail builder](https://github.com/e-wrks/cod/blob/9ac1c702d84de78af4e97d451f0b9e12c0831cc8/workloads/render/Report.cod#L20-L25),
success leaves `2:10: error\n  ` before [2,21). Refusing the final
zero leaves `2:1` with the local end still 21. Even removing the header
target cannot change that departure. `interruptedPosition` proves the
caller preserves the state and attempted append from a refused position
call.

For the [project prefix](https://github.com/e-wrks/cod/blob/9ac1c702d84de78af4e97d451f0b9e12c0831cc8/compiler/Project.cod#L316-L319)
control, supply `界:` as the filename and colon already in the builder.
At EOF the lookup writes 3:1 and end 22. Use the line number directly
as the subscript in the last two cases.

| Subscript | Header | Builder contents | Excerpt preparation |
| --- | --- | --- | --- |
| 2 | Completed | `界:3:1: error\n  ` | All four arguments, [22,22) |
| 3 | Refused | `界:3:1` | None |
| 3 | Completed | `界:3:1: error\n  ` | Builder and source loans, then bounds failure on 3 of 3 |

`headerDecision` derives these two continuations from the supplied
whole-append decision after a successful position call. Only success
enters [argument preparation](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#argument-binding-and-defaults).
A late lookup miss on a damaged table instead leaves `界:` and the
two point writes without even attempting a digit. The check assumes
the initial bytes and fresh activation keys. It makes no decision
about allocation, capacity or how the excerpt itself is printed.

## How many bytes did the append consume?

[Visible.lean](Visible.lean) takes the four excerpt arguments from
`Header.run`. It checks the writable builder, readonly source and
two ByteOffset inputs through `Render.rangeOf`. Supply valid backing
for those loans and the [22 bytes of Report.cod](https://github.com/e-wrks/cod/blob/816037b3e01e5de3369851fd1343ba5b0df9e1c4/workloads/render/Report.cod#L55-L70)
in that source. The entry checks that the half-open range lies inside
it. The preceding header calls succeed. The detail builder already
contains `2:10: error\n  ` when the loop starts at byte 2.

[`append_visible_bytes`](https://github.com/e-wrks/cod/blob/816037b3e01e5de3369851fd1343ba5b0df9e1c4/bundled/pcl/Diagnostics.cod#L47-L74)
visits each index through 20. The cursor tells it which bytes an earlier
append consumed. Three observations expose different decisions.

* `controlPair` covers `C2 80` at [14,16). This valid encoding of
  U+0080 takes the control branch. Both bytes are escaped regardless
  of what the UTF-8 primitive would return.
* `malformedTail` covers `E2 82 0D` at [18,21). The proposed width
  of three fits exactly. The primitive returns false. Only E2 is
  escaped on that visit. The next two visits escape 82 and CR.
* `noFallback` covers a supplied departure while appending the
  valid rocket at [5,9). It retains the earlier header and 界,
  skips the escape and leaves the remaining indices unvisited.

Advancing by width after an escape loses `80`, then `82` and CR.
Changing the width guard from `>` to `>=` skips the malformed attempt
but prints the same excerpt. The [first line](https://github.com/e-wrks/cod/blob/816037b3e01e5de3369851fd1343ba5b0df9e1c4/workloads/render/Report.cod#L12-L18)
reveals that edit. Its entire range is the single `?` at [0,1), which
now prints as `\x3F`.

The reference supplies [text storage](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/BuiltinModules.md#choosing-standard-receiver-members)
responses by selected byte slice and successful `escape_byte` output
by individual byte. An unsupported request gives `none`. The example
stops before appending the following newline. It implements neither
general UTF-8 validation nor the internals of escaping or builder growth.

## Which digit was refused?

[Escape.lean](Escape.lean) follows a single pending
[`escape_byte`](https://github.com/e-wrks/cod/blob/5fcfdd7721d1538c2f8ade2fa6ffdabc9fc16a5b/bundled/pcl/Diagnostics.cod#L31-L45)
from the [detail excerpt](https://github.com/e-wrks/cod/blob/5fcfdd7721d1538c2f8ade2fa6ffdabc9fc16a5b/workloads/render/Report.cod#L55-L70).
`Visible.run` remains usable with supplied escapes. `Escape.atByte`
uses the same header, range and earlier successful responses. It takes
the selected byte and current cursor from `Visible.select`. Only this
escape’s calls are expanded. The check stops on refusal or just after
the corresponding cursor update.

The five short forms append one literal each. LF lies outside this
excerpt, so its control calls the operation directly. `shortTab`
shows that even a refused tab returns the literal call’s outcome
without reaching the hex path.

For other bytes the first append writes `\x`. The two
`append_hex_digit` calls take the widened byte’s quotient and
remainder by 16 in that order. They use separate activations and
the same [String append](https://github.com/e-wrks/cod/blob/5fcfdd7721d1538c2f8ade2fa6ffdabc9fc16a5b/bundled/string/Builder.cod#L11-L19)
on the detail builder. The local slice must connect the hex digit
table, its slice site and its consumer. The decimal table also has
a zero but cannot supply this site.

| Byte | Ordinary output | Exchanged digit inputs |
| --- | --- | --- |
| 00 | `\x00` | `\x00` |
| FF | `\xFF` | `\xFF` |
| C2 | `\xC2` | `\x2C` |
| E2 | `\xE2` | `\x2E` |

After the malformed [18,21) attempt, refusing E leaves `\x` after
the earlier text. Refusing 2 leaves `\xE`. Both retain cursor 18
and the failed validation event. `partialHex` derives both partial
outputs for arbitrary earlier text. `pending` preserves the cursor
and trace on a refused append. Only success reaches byte 19.

The [call roles](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#named-dotted-calls),
ASCII slice primitive, valid backing and whole-append decisions remain
supplied. Each observation starts separately with fresh local keys.
It makes no claim about partial writes inside one append or the storage
failure mechanism.

## Does the caller append the newline?

[Excerpt.lean](Excerpt.lean) follows the entire [2,21) range in
[Report](https://github.com/e-wrks/cod/blob/5fcfdd7721d1538c2f8ade2fa6ffdabc9fc16a5b/workloads/render/Report.cod#L55-L70)
through the [next call in `render_diagnostic`](https://github.com/e-wrks/cod/blob/5fcfdd7721d1538c2f8ade2fa6ffdabc9fc16a5b/bundled/pcl/Diagnostics.cod#L219-L224).
The CR at byte 20 contributes the two characters `\r`. The LF at
byte 21 lies outside the range. The caller appends its own LF even
for an empty excerpt.

The range and builder come from `Visible.entry` after successful
position and header appends. `Visible.select` takes only the supplied
validation and span append responses. Four spans copy successfully.
All ten escapes run through `Escape.render` and `Escape.resume`.
Each receives the preceding builder state, including the next fresh
activation key. The six hex escapes use twelve separate digit calls.

| UTF-8 bytes already on the detail builder | Refused String append | Cursor | Output retained after the heading |
| --- | --- | --- | --- |
| 47 | E | 18 | Through the `\x` of E2 |
| 48 | 2 | 18 | Through `\xE` |
| 55 | LF | 21 | Entire excerpt, including `\r` |

`stopAtEscape` proves that a selected escape’s refusal skips the
remaining visits and the newline. Removing the newline site still
allows the same earlier refusal. On normal return the missing site
blocks the call. `newlineDecision` shows that the selected String
append either leaves the completed excerpt intact or adds one LF.

These byte counts start with an empty detail builder. They identify
where to supply a whole-append refusal and say nothing about capacity.
The reference ends before the custom message and unexpected bytes.

## Which message follows the excerpt?

[Unexpected.lean](Unexpected.lean) continues from the [first LF](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/Diagnostics.cod#L222-L239)
on the same builder. It keeps the writes to the point and local
`past` from the first lookup. There is no second lookup or header.
The earlier `showUnexpected` request in `Render.run` controls only
that example’s inspection point.

Two [Report visits](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/workloads/render/Report.cod#L29-L32)
use the same [22,22) span and outer builder in separate invocations.
The example supplies the [fields of the issue](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/DiagnosticStorage.cod#L15-L29)
for each visit. The [nullable case](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
selects the custom link once. With a head the next call borrows it
readonly in P. On its normal return the caller returns true. With
no head and `UnexpectedEnd`, the caller appends the end-of-input
line and proceeds to `render_expected`.

A third control keeps the head with `UnexpectedEnd`.
[`unexpected_at`](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/WorkingDiagnostics.cod#L255-L300)
can set this tag at EOF and keep the link.
`unexpected_failure` clears the link. `customFirst` proves that a present
readonly head in P takes priority for every supplied tag.

For the [detail visit](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/workloads/render/Report.cod#L66-L68)
the ordinary `UnexpectedBytes` arm opens a quote and prepares
`out, source, issue.offset, issue.unexpected_past`. The builder and
source loans carry over. Each walk starts its own cursor at its
lower bound. Reusing 21 from the first walk would skip all three
bytes in [11,14), producing empty quotes. Using the earlier `past`
as the upper bound escapes through CR again. That edit is invisible
on the first line where both ranges are [0,1).

| Detail bytes already appended | Next String append | Cursor of the last walk |
| --- | --- | --- |
| 56 | Opening text and quote | 21 |
| 79 | Final F of `\xFF` | 13 |
| 80 | Closing quote and LF together | 14 |

A refusal at 79 skips the closing site. Refusing the close leaves the
escaped bytes intact. Success reaches the expected list with 82 bytes.
The observation stops at entry to either list renderer. It supplies
the earlier text for each separate visit, selected calls, successful
header, span responses and whole-append decisions. It checks neither
issue mutation nor the contents of the lists.

## Which custom message comes next?

[Custom.lean](Custom.lean) takes the writable output and readonly
custom head from the preceding [case](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control).
It follows [`message_count` and `render_custom`](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/Diagnostics.cod#L153-L202).
The [Report visit](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/workloads/render/Report.cod#L29-L30)
selects one seven-byte payload. The LF in `bad\nend` is byte 10
at index 3. Rendering will have to escape that byte before appending
a separate line ending.

The [two nullable heads](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/DiagnosticStorage.cod#L17-L29)
have distinct link types. A message has a required byte target and
a nullable next message in P. Follow next until null to count the
messages. The number of supplied rows only bounds this walk. A missing
row, a foreign link or a budget exhausted before null leaves the check
without a result. The example assumes finite, acyclic input with valid
payloads and a representable count.

On each scan start at the head. Select the first least spelling
strictly after the previous one, comparing [unsigned bytes](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/DiagnosticByteOrder.cod#L10-L24)
and preferring the shorter of two matching prefixes. A separate
supplied chain has the following local identities.

| Message | Payload | Bytes as text | Next |
| --- | --- | --- | --- |
| 10 | 20 | 🚀 | 11 |
| 11 | 21 | note! | 12 |
| 12 | 22 | note | 13 |
| 13 | 23 | note | 14 |
| 14 | 24 | 界 | null |
| 15 | 25 | empty | null |

From 10 the count is five. Row 15 is unreachable. With successful
deliveries the scans select 12, 11, 14 and 10, then find no further
spelling. `equalSpelling` shows why 13 neither replaces 12 nor follows
it. This duplicate is a supplied control. The production
[message union](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/WorkingDiagnostics.cod#L177-L208)
already filters equal spellings.

The selection example supplies successful delivery of each whole
line. It observes payloads and order only. The next check gives the
same scan the results of the individual appends.

## Which LF completes the custom line?

[CustomOutput.lean](CustomOutput.lean) follows the [three calls for a selected message](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/Diagnostics.cod#L192-L199)
on the writable outer builder. The message supplies a readonly
`SourceBytes` target in P. The walk starts at zero and takes its
upper bound from those same bytes. Redirecting just the payload
link from `bad\nend` to `bad\tend` preserves the length and changes
the escape.

In [Report](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/workloads/render/Report.cod#L66-L70)
the preceding excerpt was empty at EOF. A fresh message walk handles
the embedded LF at index 3 with an append of backslash and n.
The indentation and terminating LF belong to the same invocation
of `render_custom`. Only the latter completes the line.

| Refused append | Last observed cursor | Bytes retained after the preceding excerpt LF |
| --- | --- | --- |
| Indentation | 22 in the earlier excerpt | None |
| Embedded LF escape | 3 | Two spaces and `bad` |
| Terminator | 7 | Two spaces and `bad\nend` |

`refusedTerminator` starts with a selected item, completed indentation
and a completed payload walk. It derives the scan’s stop with the
completed bytes and the old `previous` when the final append is refused.
In the longer chain the third terminator can fail after 界. Both
earlier lines and 界 survive. Message 11 remains previous and 14
is pending. On success all four lines share the builder.

The example supplies the earlier text, selected calls, valid backing,
validation and whole-append decisions. It leaves list construction,
storage failures inside one append and the expected-item visitor
outside this check.

## Which LF ends the expected list?

[Expected.lean](Expected.lean) picks up the writable builder and
readonly diagnostic from the ordinary `toExpected` exit. It follows
[`item_rank` through `render_expected`](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/Diagnostics.cod#L76-L151).
The [Report visits](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/workloads/render/Report.cod#L15-L32)
supply different chains on the same issue. Each expectation is
[prepended](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/WorkingDiagnostics.cod#L33-L50).
Counting follows the expected links in P, with the same bounds as
the [custom walk](#which-custom-message-comes-next).

| Reachable items in link order | Items delivered in order | LF after the unexpected line |
| --- | --- | --- |
| Token a, token z, end of input, label value | Token a, token z, label value, end of input | After four deliveries at line 150 |
| Label name, label name | First label name | On the second scan at line 142 |
| Cleared head with old rows still present | None | None |

Each scan [cases on nullable links](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#case-heads-and-control)
and chooses the least item strictly after the previous delivery.
`rankFirst` proves that different kinds decide the comparison without
reading the payloads. Within a kind the unsigned byte comparison decides.
Reversing the two token links still prints `"a" or "z"`. The two
`name` nodes have separate byte targets. Changing one to a token gives
`"name" or label "name"` and takes the full-count exit.

The separator precedes the selected item. A token or label gets a
fresh visible range over its spelling. End of input appends a
literal and returns.
`stopAtItem` shows that a refused String append during this step
leaves earlier writes and the previous delivery intact, skipping
later separators and both LF sites. A separate refused span at the
`l` in `value` leaves both tokens delivered and the line ending in
`label "va`.

The examples assume successful earlier output on the same builder,
a supplied issue and chains for each visit, selected calls, valid
backing, validation and whole-append decisions. They leave issue
mutation, the outer copy of the detail text and storage growth open.

## What changes on the same working issue?

[Working.lean](Working.lean) starts with the [initial fields of ParseRun.issue](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/Run.cod#L21-L24)
and a supplied writable target in P. Each [Report visit](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/workloads/render/Report.cod#L12-L34)
lends that target readonly. The [stored links](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Storage.md#stored-fields)
change with the working issue. Earlier nodes remain in P.

* Two [copies of the label](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/WorkingDiagnostics.cod#L33-L50)
  give nodes 13 and 11 with byte targets 12 and 10. Both visits
  print one label each. The outer builder now has 112 bytes.
* Reset before recording `value` cuts off the old tail. The four new
  nodes print on a separate builder in P. Supplying the successful
  String copy and append brings the outer builder to 249 bytes.
* [Custom failure](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/WorkingDiagnostics.cod#L291-L301)
  clears the expected link. Its EOF header brings the outer builder
  to 263 bytes. The custom line brings it to 274.

At byte 22, even a zero count sets UnexpectedEnd. The two
[updates](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/WorkingDiagnostics.cod#L254-L282)
agree on the tag and the empty span. `unexpected_at` leaves the custom
head live, so the next visit repeats the custom line (299 bytes).
`unexpected_failure` clears both heads and the visit prints end of
input (314 bytes). A final custom message at 23 fails the [span check](https://github.com/e-wrks/cod/blob/84de76273f2dcefb642b2690636d78147cec1dde/bundled/pcl/Diagnostics.cod#L212-L218).
`outside` proves that the prior builder survives with no point initialized.

For an in-bounds start, `clamped` shows why even the largest
[byte count](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Parser.md#byte-positions-in-a-revision)
ends at the source size. Change the width at 11 after adding
the final token. Counts 11 and 2⁶⁴ − 1 both end at 22. They give
338 bytes with expectations and 283 after reset. Count zero ends
at 11 and suppresses the unexpected line, giving 288 and 233.

These are local identities and representable lengths in natural
numbers. The example supplies fresh allocation, UTF-8 copies,
the indexed source, validation, selected calls and successful
appends. It leaves region acquisition, allocation failure and
merging other diagnostics outside the check.

## Which header reaches the callback?

[Saved.lean](Saved.lean) follows [two registrations of the same span](Coverage.md#two-diagnostics-with-one-span).
The [parser API](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Parser.md#parser-library-api)
specifies snapshots in the run owner and ascending offsets, newest
first at a tie, including duplicates. At [registration](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/bundled/pcl/Session.cod#L59-L65)
the [fresh header](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/bundled/pcl/DiagnosticStorage.cod#L31-L40)
copies the working span, tag and two head links. The nodes and their
bytes stay in P. [Finishing a failure](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/bundled/pcl/DiagnosticBundles.cod#L106-L150)
adds one terminal snapshot to the view. `historyUnchanged` shows
that the registered history stays intact for all four outcomes.

For [Review](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/workloads/bundles/Review.cod#L60-L103)
the reference checks a proposed permutation of six collection positions.
It compares offsets from the saved headers, using collection position
to break ties. Position zero is the terminal failure.

| Visit | Collection position | Span | Source |
| --- | --- | --- | --- |
| 1 | 4 | [1,2) | Second registration |
| 2 | 0 | [4,7) | Terminal |
| 3 | 2 | [4,6) | Newer of the equal pair |
| 4 | 3 | [4,6) | Older of the equal pair |
| 5 | 5 | [4,5) | Checkpoint |
| 6 | 1 | [7,8) | Last registration |

Restore the checkpoint and change the working span to [0,1).
`afterRestore` shows that reading an earlier loan still finds the same
header while P stays live. The old bundle yields starts 144447 and
ends 276658. A new successful finish sees only [4,5).

[Project.reported](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Project.cod#L220-L242)
also tests [target identity](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Source.md#reference-identity).
This is a concrete dependency of that caller. A new equal snapshot
at visit three loses the registered target. Exchanging the two loans
also fails the identity check. Both edits preserve every endpoint.

Two separate runs supply the source spans and spellings before
registration. For [Private.cod](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/workloads/projects/writers/Private.cod)
the [first](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Formation.cod#L914-L921)
and [second](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Formation.cod#L5480-L5499)
`@active` reports retain distinct custom messages at [37,44) and
[90,97) under UnexpectedBytes. For [Relative.cod](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/workloads/projects/graph/Relative.cod)
the [missing file](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Discovery.cod#L431-L438)
gives the label `module path` at [33,48). After a further working edit
the checks follow the saved links to the original byte targets.

The example supplies fresh allocation, live owners, outcomes and
well-formed histories. Lists represent the selected entries and
their counts. It checks order without implementing the sort. It stops
at readonly callback arguments, before note selection or any copy
out of P.

## Which owner supplies the retained finding?

[Kept.lean](Kept.lean) follows the [callback](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Project.cod#L74-L91)
into [`keep_finding`](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Project.cod#L254-L295).
First retain the diagnostic in the read owner S. Then look for the
note using the original loan in the still live run P. The local target
number of the copy can even agree with that of the original. Only
the original can belong to the [selected history](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Parser.md#transactional-parsing-state).

The [registration number](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Project.cod#L220-L242)
counts from one at the oldest entry. The search starts at the newest.
`olderPosition` shows that prepending a registration preserves
earlier numbers. `pastCheckpoint` rules out a match beyond the
restored count, even when the callback can still read the loan.
In a control, two registrations and a terminal snapshot have identical
headers at byte 37. Only the first registration matches access 1.

For the two actual `@active` sites, the [retained links](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Revision.cod#L52-L61)
keep the client and the selected access distinct. The primary
[rendering](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Project.cod#L312-L324)
uses the revision of `Private.cod`. Both notes use the bundled
`pcl/Parsing.cod` revision at byte 1218. A project text added at
the same path comes first in the [lookup](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/compiler/Project.cod#L160-L181)
and has the wrong package.

[Choose](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/workloads/failures/Choose.cod#L91-L138)
supplies the payloads for a control. The actual [Choose caller](https://github.com/e-wrks/cod/blob/a13d55c605c4fedb68fe4a37777c4317074c3960/workloads/failures/Choose.cod#L140-L146)
passes `here` for N. The Lean example keeps [Project’s managed S](https://github.com/e-wrks/cod/blob/a13d55c605c4fedb68fe4a37777c4317074c3960/compiler/Project.cod#L280-L286)
as N for both lists. The [two copy loops](https://github.com/e-wrks/cod/blob/18c10c6eec67966999c8b67dcfcdb9cf7df9c3bf/bundled/pcl/DiagnosticStorage.cod#L43-L109)
append at the tail. Follow the stored links using only S.

| Copied chain | First | Second |
| --- | --- | --- |
| Expected | Token `界` | EndOfInput with its own empty byte target |
| Custom | `note` | `界` |

The two spellings of `界` have distinct byte targets. Both tails and
both absent heads carry S. Prepending in either loop reverses that
chain even though a later rendering scan can restore the printed order.

The checks supply the selected history, denial records, reached texts,
revision identities, package mapping, successful fresh allocation
and the merged custom input. The example omits conflict recording,
finding-list insertion, rendering and cleanup. It checks availability
through S alone without simulating disposal of P.

## Can the right location show the wrong line?

Yes. [Linked.lean](Linked.lean) uses the two retained findings for
[`@active` in Private.cod](https://github.com/e-wrks/cod/blob/8ef407e9cb583b674b9ed22147f00e18dc71a7ca/workloads/projects/writers/Private.cod#L1-L3).
Both notes identify the [same declaration](https://github.com/e-wrks/cod/blob/8ef407e9cb583b674b9ed22147f00e18dc71a7ca/bundled/pcl/Parsing.cod#L32-L34).
CoD v0.14.0 defines [byte positions in a revision](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/libraries/Parser.md#byte-positions-in-a-revision).
Sharing the read owner S does not make the two revisions interchangeable.

[Run the Lean graph](#run-the-lean-graph). Linked.lean prints two
observations at separate points in [`render_finding`](https://github.com/e-wrks/cod/blob/8ef407e9cb583b674b9ed22147f00e18dc71a7ca/compiler/Project.cod#L329-L339).

| Report | Offset | Printed position | Input to `append_visible_bytes` |
| --- | --- | --- | --- |
| Client selection | 37 | 1:38 | Client bytes [0,46) |
| Client use | 90 | 3:43 | Client bytes [48,108) |
| Each declaration note | 1218 | 33:10 | No excerpt in `write_location` |

* The primary path follows the [visitor's inputs](Coverage.md#which-issue-reaches-the-observer)
  through line lookup and decimal output to the [excerpt arguments](https://github.com/e-wrks/cod/blob/8ef407e9cb583b674b9ed22147f00e18dc71a7ca/bundled/pcl/Diagnostics.cod#L212-L222).
  Using the provider's line starts keeps the first header at 1:38 but
  requests [0,95). Changing only the source array preserves both headers
  **and both ranges**. Checking the array loan detects that substitution.
* After assumed client success, [`write_declaration`](https://github.com/e-wrks/cod/blob/8ef407e9cb583b674b9ed22147f00e18dc71a7ca/compiler/Project.cod#L312-L325)
  supplies the declaration offset to [`write_location`](https://github.com/e-wrks/cod/blob/8ef407e9cb583b674b9ed22147f00e18dc71a7ca/compiler/Project.cod#L260-L267).
  That call needs only the point. Reusing the client's line starts
  produces 4:1110. Refusing the final zero on the original input keeps
  `bundled/pcl/Parsing.cod:33:1`.

`clientInputs` proves the handoff to `Visitor.renderInputs` for any note,
given the client lookup, the two revision edges and the array observations.
No provider data is needed there. The checks use the 109-byte client and
a 1,269-byte prefix of Parsing.cod through the LF after the declaration
line. The arrays and file prefixes are supplied. Each observation starts
with the relevant filename and colon already written. The comparison
omits the intervening output, actual byte escaping, allocation and
complete command delivery.

## Which bytes follow the header?

[Details.lean](Details.lean) continues the client path from
[Linked.lean](#can-the-right-location-show-the-wrong-line) through
[the visible ranges and both branches](https://github.com/e-wrks/cod/blob/979aaefe71aae5784f1ff28aacc87d7edf709cc7/bundled/pcl/Diagnostics.cod#L222-L239).
The previous example for Report uses one lexical array. Here the source
comes from the selected revision in the project read. The same read
holds the retained issue, list nodes and copied payloads. The parse run
is gone. Each visible range checks the prepared readonly source and
writable builder against the selected targets before walking any bytes.
See CoD v0.14.0 [Byte positions in a revision](https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/libraries/Parser.md#byte-positions-in-a-revision).

* Both [Private.cod](https://github.com/e-wrks/cod/blob/979aaefe71aae5784f1ff28aacc87d7edf709cc7/workloads/projects/writers/Private.cod#L1-L3)
  findings have unexpected bytes and a custom head. Each prints its
  own excerpt and retained message. Redirect only the source edge to
  an array with `界xxxx.cod` in place of `Grammar.cod`. The length stays
  109, the first position stays 1:38 and the range stays [0,46).
  The escaped excerpt must change. An identical array in a different
  region cannot fill in for a missing source.
* In a separate read of [Relative.cod](https://github.com/e-wrks/cod/blob/979aaefe71aae5784f1ff28aacc87d7edf709cc7/workloads/projects/graph/Relative.cod#L2)
  the excerpt spans [26,53). The second walk uses [33,48) of the same
  array for `./cod/operators`. Only then does the expected list supply
  [the label `module path`](https://github.com/e-wrks/cod/blob/979aaefe71aae5784f1ff28aacc87d7edf709cc7/compiler/Discovery.cod#L451).

[Run the Lean graph](#run-the-lean-graph) to print the first client
detail and the relative-path detail. Refusing the span [9,12) for `界`
leaves the first builder ending in `using \"./`, with the cursor at 9.
Given entry and a refused span in the first walk, `beforeLists` proves
that the same partial output and pending range reach the caller for
any tag and both lists. The caller skips even the excerpt LF.

These checks supply the file prefix, arrays and starts, the successfully
selected operations and the validation and append responses. They assume
a successful position and header append. The changed source tests one
link with the findings held fixed. No parsing of that edit, declaration
note output, command delivery or compiler verification is claimed.

## Which subscript fails first?

Both chains in `Kept.retain` use [Payload.lean](Payload.lean) for
[`copy_payload`](https://github.com/e-wrks/cod/blob/a13d55c605c4fedb68fe4a37777c4317074c3960/bundled/pcl/DiagnosticStorage.cod#L43-L47).
Copying an array value wholesale would give the same successful contents
but leave the order of the [builtin checks](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/Collections.md#bounds-and-indexed-destinations)
unobserved. For `copy[i] <- bytes[i]`, follow the two
[`selectElement` operations](Coverage.md#copying-the-two-byte-arrays)
to the indexed value transfer. Each successful iteration selects the
writable destination in S, selects the readonly source in P, reads a
byte, stores it and resumes the traversal.

`界` has bytes `E7 95 8C`. Replace either index or both by `bytes.size`.
The table shows the attempted checks in the failing iteration with
bounds checks enabled. Each departure reports index 3 outside [0,3).

| Destination | Source | Checks before departure |
| --- | --- | --- |
| size | i or size | S at 3 |
| i | size | S at i, then P at 3 |

`destinationFirst` proves the first stop for any right operand on
equal-sized arrays. `sourceSecond` proves the second stop for any
in-range destination index. Both preserve the preceding stores. The
first-iteration edits leave `00 00 00`. Applying each edit only when
`i == 1` leaves `E7 00 00`. Neither failing iteration reads a byte
or returns a loan. Only exhaustion delivers a readonly target to
the receiving node. An empty array takes no element checks. Retaining
the same empty spelling twice yields two distinct live targets in S.

The slice supplies successful allocation, the exclusive range and
the meaning of the conditional index in the later edits. Targets use
the actual owner and an abstract identity, with a separate array index.
The same target number can occur in P and S. Physical offsets, backing
movement, reservation failure and exception handling remain outside
this check.

## Which links survive an interrupted copy?

[Kept.lean](Kept.lean) follows the
[two list builders](https://github.com/e-wrks/cod/blob/a13d55c605c4fedb68fe4a37777c4317074c3960/bundled/pcl/DiagnosticStorage.cod#L50-L109)
through `retain_diagnostic`. Each iteration finishes copying the bytes
before it links a node and moves the tail. If the tail stays at the
first node, a two-item list still looks right. Appending a third item
would overwrite the link to the second.

Use the four expectations from [Report](https://github.com/e-wrks/cod/blob/a13d55c605c4fedb68fe4a37777c4317074c3960/workloads/render/Report.cod#L20-L25)
as a retention input. Report itself renders them directly. Starting at
the returned diagnostic in S, the check follows every `next` through
Token `a`, Token `z`, the empty EndOfInput, Label `value` and null.

For the departure controls, change only the destination subscript
to `bytes.size` under the condition shown. Inspect the local head and
tail while the partial bytes are live, before unwinding.

| Condition | Completed links at the stop | Unfinished bytes |
| --- | --- | --- |
| `i == 1` | `a` → `z` → EndOfInput → null | `value` has `76 00 00 00 00` |
| `bytes.size == 3 && i == 1` | `note` → null | `界` has `E7 00 00` |

In the second control, [adding Token `a`](https://github.com/e-wrks/cod/blob/a13d55c605c4fedb68fe4a37777c4317074c3960/bundled/pcl/WorkingDiagnostics.cod#L33-L50)
keeps the supplied `note` → `界` chain. The expected list has already
completed inside `retain_diagnostic`. The size condition lets all four
bytes of `note` through. Both stops leave the old tail's `next` null.
The interrupted builder delivers no list and the caller receives no
diagnostic. The observations separate completed nodes from the pending
byte array. Allocation succeeds by assumption. Storage for the node
under construction and cleanup after departure remain outside the check.

## Which program needs the operation?

In the [bootstrap plan](https://github.com/e-wrks/cod/blob/main/design/CorePilot.md),
G₀ is the prepared, fused Core for the actual production operations
needed to build the compiler, wired by hand. The seed-built construction
host must open zero production reader or pcl sources. It emits LLVM
for G₀ to link the standalone B₀. B₀ reads the production sources,
constructs G₁ and emits compiler IR. The diagnostic lookup above belongs
to the reader B₀ needs. The Lean reference exercises that operation
in its own memory and performs neither emission.

## Limits

The original `word` example supplies two signatures and identities in one
interpretation. The numbers are local evidence for these declarations.
The caller takes three inputs, and the selected method's formals have
links 4 through 7 in declaration order. The checked shape is two reads,
one direct call and a return without cleanup. The caller proof
ends at the Boolean result of its supplied callee.

The callee example starts at the length test with a valid ordered
span and the [UTF-8 bytes](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md#immutable-text)
of the spelling. It uses the point table of a body, one range and the
ordered operands of three selected primitive sites. The example supplies
the signatures, meaning of each primitive and the two brands' common
backing. It uses natural numbers for representable lengths and offsets.
The spelling reader supplies the current byte from the unvisited suffix.
The separate caller and callee proofs leave primitive implementations,
overload resolution, other exits and source translation outside the check.

The [compiler pilot](https://github.com/e-wrks/cod/blob/main/design/CorePilot.md#one-mistake-in-two-independent-graphs)
uses an independent CoD graph. Lean works exclusively on its own
in-memory graph. It neither reads a CoD process graph or DBMR nor
authorizes emission. There is no correspondence claim.
