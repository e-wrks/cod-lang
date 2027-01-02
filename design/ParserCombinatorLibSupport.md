# Parser combinator lib support

[Production decision](ProductionCompilerRoadmap.md#the-production-parser) · [One input cursor per session](#one-input-cursor-per-session) · [Module worlds during parsing](#module-worlds-during-parsing) · [Optional grammar image](#packaged-production-parser)

Can a grammar author put two productions with a shared prefix in either order without rewriting their bodies? The [pcl decision](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7868323643) puts backtracking at the choice. Megaparsec 9.8.3 supplies an independent implementation for comparison. Its API and its rules for commitment and error selection need not carry over. The first workload is an expression grammar whose next production depends on an operator it just read. The same grammar must parse two source files into independently owned syntax trees. A second workload recovers two malformed declarations and still parses the following statement.


## Where a byte read stops

The [record reader](https://github.com/e-wrks/cod/blob/ec5bceb03b1c9ecafa7cb2b86e9afca0f5f81e87/examples/bytes/Records.cod#L65-L104) reaches `ABC` at byte 14. The line ends at 22. Three bytes should leave the cursor at 17. In [the original call](https://github.com/e-wrks/cod/blob/ec5bceb03b1c9ecafa7cb2b86e9afca0f5f81e87/bundled/pcl/ByteInput.cod#L195-L215), exchanging the two UInt64 arguments translates successfully and fails at runtime because 14 exceeds the resulting limit of 3. With the [shared byte types](../spec/libraries/Bytes.md), the error is at the call.

```cod
using "pcl" { ByteOffset, ByteLength, try_line_past, take_bounded_bytes }

val limit <- 0:ByteOffset
assert try_line_past(source, lines, session.state.offset, limit)
assert take_bounded_bytes(session, source, issue, payload, 3:ByteLength, limit, "payload")
```

### Choosing the array axis

The [file reader](https://github.com/e-wrks/cod/blob/ec5bceb03b1c9ecafa7cb2b86e9afca0f5f81e87/compiler/Files.cod#L28) already lends the bytes of the file directly as `SourceBytes`. Keep the named array and define the brands with that storage. Recreating the types in the compiler or pcl would force conversions at every crossing. Neither the storage library nor the file reader needs to depend on parser state.

An array's [index type also types its size](../spec/libraries/Collections.md#array-size-and-index-type). A length axis would force readers to translate every cursor for indexing. An unbranded axis would let a length pass as an index after a routine conversion to UInt64. The offset axis keeps `source[at]`, `first .. source.size` and `read_rune(source, first, source.size)` direct. A [spelling comparison](https://github.com/e-wrks/cod/blob/ec5bceb03b1c9ecafa7cb2b86e9afca0f5f81e87/compiler/Spelling.cod#L57-L64) needs the other interpretation, `a.byte_length == byte_distance(first, past)`. Both readings use the same array shape.

The compiler and pcl exchange endpoints even across nested calls and retries. Measure a width only where the next operation asks for one. A scanner that already has a span can use `span.byte_length`. With separate endpoints use `byte_distance`. Ordinary subtraction of offsets [preserves their brand](../spec/Storage.md#numeric-brands), and choosing a different result by context would make the expression depend on its destination. Moving by a length has distinct operand types, so the ordinary `(+)` and `(-)` families suffice.

### Two starting positions, one distance

The compiler compares an entire spelling with a slice of a source. The [diagnostic reader](https://github.com/e-wrks/cod/blob/bee88bc70b9a13a3e449d3b3c1b0f86845cfa685/bundled/pcl/WorkingDiagnostics.cod#L64-L91) does the same when it checks whether an expected token is already present. With ordered, in-bounds endpoints in `b`, give the loop a single displacement from the two starts.

```cod
using "bytes" { byte_distance, (+) }
using "cod/operators" (==)
using "pcl" { SourceBytes, ByteOffset, ByteLength }

func matches(a:const SourceBytes in A, b:const SourceBytes in B,
    first:ByteOffset, past:ByteOffset) -> bool ∀[const owner A, const owner B] {
    if (a.byte_length != byte_distance(first, past)) return false
    for (delta in 0:ByteLength .. a.byte_length) {
        if (a[0:ByteOffset + delta] != b[first + delta]) return false
    }
    return true
}
```

Two cursors would have to advance together. Looping over absolute positions would require recovering the distance on each step. Here each indexed read shows its own starting point.

**CoD² proof candidate.** Compare `界` with `[1,4)` of `x界!`. Pair bytes 0, 1 and 2 with 1, 2 and 3 respectively. Registering both spellings as expected tokens must retain one entry. Changing only the second start to zero still type-checks. It compares E7 with 78 at the first step, loses the match and can duplicate the diagnostic entry. A test starting both inputs at zero misses this fault.

### Migration and checks

Use the [parser roles](../spec/libraries/Parser.md#byte-positions-in-a-revision) for cursor state, retained syntax, line starts, error recovery and vocabulary lookups together. A typed UTF-8 adapter can turn the storage decoder's returned width into a length once. It must retain the selected source and limit. Keep the general decimal magnitude distinct until a byte-count reader has accepted it. Clients selecting the library's published types need no UInt64 conversion to pass the results on.

This changes source contracts and can change [layout checksums](../spec/Regions.md#layout-checksums) even when the byte widths agree. Rebuild dependent clients and check persisted layouts before granting typed access. The [design record](https://github.com/e-wrks/cod-lang/issues/190) tracks the decision separately from [compiler delivery](https://github.com/e-wrks/cod/blob/main/design/Parsing.md).

**CoD² proof candidates.** Follow the same declaration through both the storage and pcl entries and through a rename. Exchanging a length and an endpoint or supplying a same-spelled independent brand must fail. For `a界!`, decoding from 1 up to 4 gives `界` and leaves the session untouched. A limit of 3 truncates the Rune. A three-byte payload read at 1 with that limit consumes the two available bytes, reports at 3 and preserves the old destination. The largest count has the same short-read behavior. An enclosing retry must restore the cursor and diagnostic history. The brands alone cannot detect an endpoint from another revision or a swapped pair of offsets.

## One spelling in two places

The [declaration reader](https://github.com/e-wrks/cod-seed/blob/5124c7f68100494739e596b9168c42bb8af99775/workloads/level-3/operator-declarations/Reader.cod#L166-L199) consumes the spelling between parentheses. Later the [expression reader](https://github.com/e-wrks/cod-seed/blob/5124c7f68100494739e596b9168c42bb8af99775/workloads/level-3/operator-declarations/Reader.cod#L133-L140) probes up to a byte limit without moving the cursor. If the declaration accepts `·+` and the probe only recognizes `·`, a grammar can learn a name that it cannot use. The [worked rule](../docs/IdiomaticCoD.md#read-a-spelling-before-its-trailing-space) and the probe therefore use the same predicate and decoding boundaries. The vocabulary decides whether the **whole** spelling is available.

The [CoD default](../spec/Source.md#unicode-names-and-operator-characters) uses versioned Unicode properties. Unicode admits middle dot as an identifier continuation. Keeping that choice would silently change `a·b` from composition to one name. Conversely, treating every mathematical symbol as an operator would split names starting with `℘`. CoD preserves the existing middle dot and grammar markers, then gives name characters priority. Matching the original scalar sequence keeps byte offsets and lookup in agreement. A grammar wanting other characters can pass another function, for example to retain the workload's ASCII question mark as an extra operator character.

```cod
func formulaSymbol(r:Rune) -> bool {
    return symbol(r) || r == ("?":Rune)
}
```

Use [`token` and `lexeme`](../spec/libraries/Parser.md#rune-predicates-and-lexemes) for the consuming rule. A raw byte predicate cannot distinguish the two-byte middle dot from another character with the same first byte. The [existing decoder](https://github.com/e-wrks/cod-seed/blob/5124c7f68100494739e596b9168c42bb8af99775/booter/library/pcl/RuneInput.cod) supplies a Rune and a successor byte offset. A counted binary payload can continue to use byte operations.

### Where a dot ends a token

In [the showcase](../examples/syntax/showcase.cod), `Priority {..}` selects every member. A parser trying the literal `..` first also succeeds on the prefix of `..=` and `...`. Committing there blames a leftover character. Trying names first can change the reported expectation. Give both alternatives the same [complete token](../spec/Source.md#dot-tokens). The grammar can then choose and commit on evidence that survives a retry.

The [numeric example](../examples/syntax/weirdo.cod) needs both decimal points in `1.5..=2.5`. A rule that stops every numeral at a dot loses those points. Keeping the [v0.8.6 operator alphabet](https://github.com/e-wrks/cod-lang/blob/v0.8.6/spec/Source.md#unicode-names-and-operator-characters) and checking a few whole spellings would preserve user operators such as `.+`, but `1..=-3` would still contain the single run `..=-`. Looking for a known operator prefix would let an import change token boundaries.

[Decision #187](https://github.com/e-wrks/cod-lang/issues/187) gives a decimal point its place in the numeral and all other source dots a fixed choice of four spellings. Three bytes suffice to decide a token starting at a dot. This costs operator authors the ASCII dot in their alphabet. It leaves the middle dot in `a·b`, the symbolic run in `甲⊗+乙` and the reserved fraction marker in `1//2` intact.

**CoD² proof candidate.** For one source revision and input extent, show that every visit to a token boundary yields the same spelling and original byte span under different module selections and after a failed alternative. In particular, the wildcard arm must leave `..=` intact for an error or another arm. An operator reader using [pcl](../spec/libraries/Parser.md#rune-predicates-and-lexemes) must stop at the same dot as the compiler.

### Acceptance in the readers

* Exercise a complete file under one `during`. Count setup, imports, rejection handling, the bounded probe and the rank callback along with the production. An [earlier shared view](https://github.com/e-wrks/cod-seed/tree/5124c7f68100494739e596b9168c42bb8af99775/workloads/level-3/reader-adapters#sharing-the-whole-view) saved lines in one rule while increasing the second reader's total.
* Keep the rank and spelling local until the closing delimiter succeeds. Preserve the missing rank and close diagnostics, a standalone `infixl` as a name, both associativities, and rollback of a learned operator on trailing junk. The grammar owns the table and the [checkpoint mark](../spec/libraries/Parser.md#transactional-parsing-state).
* Check a declared and an undeclared `·+`. The [bounded caller](https://github.com/e-wrks/cod-seed/tree/5124c7f68100494739e596b9168c42bb8af99775/workloads/level-3/authored-operators) needs the full span `[2,5)` in `1 ·+ 2` even if only `·` is available. A limit inside `·` cannot supply a partial match. Check an invalid byte at entry and after a valid prefix. Leave the following line available to recovery.
* Check both the compiler and the library on `while变量`, `金额·税率`, `甲⊗+乙`, a combining continuation and a supplementary-plane start. Retain the manifest's ASCII cases, zero lengths and explicit byte limits. Its old lowercase initial predicate is a grammar choice available through the two-predicate form.

The [v0.6.0 acceptance cases](https://github.com/e-wrks/cod-lang/issues/108) cover the [Unicode profile shared by the lexer and pcl](https://github.com/e-wrks/cod-seed/tree/2bdf2a0073af81516e97678f1e2e10ef633cb862/workloads/level-2/unicode-profile).

## One input cursor per session

In [a selector list](https://github.com/e-wrks/cod/blob/63e160ce475fdb2bbfda14bcfc72fcd4097566d8/compiler/grammar/Selections.cod#L204-L219),
the opening brace commits the request. A choice opened **after** that cut
can still try the wildcard and then a list of names. On `{ x, y }` the
second arm must see the same `x` the first arm inspected. Even if a rule
reads past `x` before rejecting, the grammar owes no rewind.

**Adopted direction.** Give pcl native support for token streams. One
session has one authoritative logical input cursor, its [index in the input](#indexed-inputs).
Consumption, lookahead, checkpoint restoration and recovery all use it.
At a restored position the
next token operation observes the same leaf as on the first visit. Restoring
only a byte offset while leaving a grammar's mutable current token at `y`
would silently drop `x`. Keeping an index or a cache consistent with the
cursor belongs inside the stream implementation.

Keep the interface general. The [production CoD reader](ProductionCompilerRoadmap.md#parse-the-piece-sequence-through-pcl)
supplies the revision's immutable sequence of `Piece` nodes. The compiler
owns that type. The grammar decides which leaves count as trivia and which
spellings a production accepts. Skipping a comment leaves it in the tree.
An empty input and a final run of trivia must both allow the reader to
reach the original EOF.

| Operation | What the next rule observes |
| --- | --- |
| Match the CoD wildcard on `..=` | The match fails. The complete `..=` leaf remains at entry. |
| Read the byte literal `token("..")` on `..=` | The match succeeds. The next byte is `=`. |
| Look ahead over a name and its following comma | On return the original name is current again. |
| Retry a rejected alternative that consumed both leaves | The next arm sees the name and the grammar visible at entry. |

The [released literal matcher](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#rune-predicates-and-lexemes)
retains its byte semantics. Existing byte clients can keep using it.
The [byte example](https://github.com/e-wrks/cod/blob/63e160ce475fdb2bbfda14bcfc72fcd4097566d8/workloads/context/Grammar.cod#L261-L277)
deliberately leaves the equals sign. Whole-leaf matching gives the wildcard
rule a different operation.

### Indexed inputs

The two `7` tokens in [a call with a comment](../docs/IdiomaticsGuideline.md#following-a-comment-between-arguments)
start at bytes 6 and 17. In the current lexical sequence they are
elements 3 and 8, counting from zero. Restoring 8 as a byte position
would put the parser immediately after the comma.

**Adopted design.** The bundled pcl library owns `IndexedInput[E,I]`, a
readonly [nominal abstract type](../spec/Storage.md#named-library-capabilities).
`E` is the element type and `I` the logical index type. Both are
ordinary type parameters. A generic rule uses the required named OO
members through that capability. The selected type view must supply
the conformance. A same-spelled free helper cannot satisfy it.

| Input offered to pcl | Element `E` | Session index `I` | Byte position at the index |
| --- | --- | --- | --- |
| `SourceBytes`, the [named array `Bytes`](../spec/libraries/Bytes.md#public-names) | `UInt8` | `ByteOffset` | The index itself |
| The compiler's immutable sequence for one revision | `Piece` | `PieceIndex` | The first byte of that written leaf |

#### The indexed input contract

The [indexed input contract](../spec/libraries/Parser.md#indexed-inputs)
reuses `input[i]` and `input.size`. The only added operation is
`input.byte_offset(i)`. Zero gives the first position and the size
gives the exclusive end. Consecutive indices differ by one.
Separate `start`, `next`, `end` and `item` members would duplicate these
operations and make a builtin array supply a second way to read it.

**What the provider promises.** A conforming implementation supplies
contiguous integer positions starting at zero, with the exact count
representable in `I`. The nominal requirement applies to the input.
Leave `I` an ordinary type parameter. There is no extra index bound or
knowhow requirement. An input that skips an index violates the contract
even if its three operations type-check.

**What the generic caller demands.** A rule that maps a saved position
to a byte location can use `input.byte_offset(i)` without adding one.
A consuming loop must be able to form zero, compare against
`input.size` and advance a readable index by one with a result in `I`.
Check those operations at the concrete uses. For a byte input,
`0:ByteOffset` and [`i + 1:ByteLength`](../spec/libraries/Bytes.md#moving-between-endpoints)
give positions in the right domain. The same expression on a piece
index would need its own applicable operation. Sharing an integer
representation supplies no such cross-brand operation.

**The exclusive end is a position.** Read elements in `[0, size)`
and map positions in `[0, size]`. For a span ending at EOF the caller
needs `input.byte_offset(input.size)` even when no last element exists.
Taking the end from the last significant token would also lose trailing
trivia. Two mapped boundaries give the original half-open byte span.
A position or span alone cannot identify the revision.

Use the [actual leaves](ProductionCompilerRoadmap.md#index-the-written-pieces),
including comments, whitespace and damaged spellings. Reading an element
or its byte position leaves the session in place. Consuming a leaf
advances by one element regardless of its byte length. Trivia skipped
by a grammar counts toward progress. Restoring the entry index on
lookahead or ordinary retry makes any trivia consumed since entry
available again. A loop that merely inspects the current element makes no progress.
After the final trivia, EOF requires no extra step. A parser-created
missing child consumes no element.

Keep the input alive through every use, including a retry and any
independent probe. Each session keeps its own index. A shared mutable
cursor on the input would let a probe move the live reader. Requiring
every input to use byte indices would force a token reader to find the
leaf again and leave interior byte positions ambiguous. With a logical
index, a malformed quote occupies one element while its diagnostic can
still identify a byte within it.

**Delivery.** Existing [byte clients](../spec/libraries/Parser.md#byte-positions-in-a-revision)
keep their byte positions. The [bundled library](https://github.com/e-wrks/cod/blob/2fe955688f3fce8e0e5fc829387d5c1fbf15d479/bundled/pcl/README.md#indexed-input-contract)
still lists the generic interface as planned.
Keep `SourceBytes` a synonym of `Bytes`, with its original owner, access
and lifetime. The compiler owns `Piece` and `PieceIndex`. The choice of
array or vector for the piece sequence remains open. Check the first
generic reader through both published type views. Include a retry after
consuming trivia, an empty input and a position query at the end of a
damaged file.

#### Receive the selected element

Consider a source revision containing just `77`. The byte reader sees
two elements. The lexer keeps one numeric token spanning both bytes.
Both end positions map to byte 2. A generic helper returning
`input.byte_offset(input.size)` needs no operation on `E` and reads no
element. Its success alone would tell us nothing about result delivery.

At position zero in each input use the [same reception](../spec/libraries/Parser.md#receiving-a-read).

```cod
view element := input[i]
```

The byte producer supplies the bits `55:UInt8`. The piece producer lends
the exact leaf for `77` in the revision owner. A second read of that
leaf must select the same target. An equal copy could pass every spelling
and offset check while breaking the link to the grammatical parent.
Conversely, requiring a target for a byte would exclude an independent
value. Preserve the [declared result of the indexed read](../spec/libraries/Collections.md#indexed-storage-and-traversal)
before initializing the fresh binding. A consumer can use a comparison
on bytes or inspect a piece's site when the corresponding specialization
supports it. Neither operation is a requirement on `E`.

**Adopted declaration.** The [bodyless requirement](../spec/ResultsAndCleanup.md#bodyless-view-result-requirements)
settles how to express these results for an ordinary `E`.

```cod
export const func IndexedInput[E,I].([])(i:I) -> view E ∀[E,I];
```

The implementation supplies a definite result. A fixed `val E`
requirement would demand a copy from the piece producer.
A fixed `ref const E in O` would promise
a loan for the byte read. Making `E` an [element-mode parameter](../spec/Storage.md#type-family-specializations-and-callable-kind)
would change the adopted type arguments. A [`view A` binder](../spec/Source.md#view-and-argument-contract-binders)
can carry a complete result contract where there is independent evidence
for `A`. The receiving declaration supplies no such evidence.

**Same element type, different producers.** Consider two implementations
of a bodyless `count() -> view UInt64`. One gives the current count as
bits. The other lends the counter's storage as `ref const UInt64 in O`.
Receive each with `view n := counter.count()` when the count is 3. After
the owner changes its count to 9, the first binding still reads 3 and
the second reads 9. The [concrete count examples](../docs/IdiomaticCoD.md#choose-the-result-contract-before-choosing-the-receiver)
explain why. Inferring a delivery mode from `UInt64` alone would lose
this distinction. Letting the caller choose would make the receiver
change the promise.

Preserve the selected contract even when dispatch happens at runtime.
The implementation cannot switch modes from call to call. The
[compiler comparison](ProductionCompilerRoadmap.md#index-the-written-pieces)
tracks compiler and bundled library coverage separately.

#### Forward one indexed read

A lookahead rule often needs the current element without consuming it.
At a readable position a generic helper can forward the selected read.
The [forwarding rule](../spec/ResultsAndCleanup.md#forwarding-a-view-result)
extends the [initial bodyless requirement](../spec/ResultsAndCleanup.md#bodyless-view-result-requirements)
to generic functions and procedures with bodies.

```cod
func peek(input:const T in O, i:I) -> view E
    ∀[E, I, T <: IndexedInput[E,I], const owner O] {
    return input[i]
}
```

The input and the generic arguments establish the read independently
of the caller receiving it. After specialization, the return expression
supplies the delivery mode and any owner relationship. A second
lookup to recover the owner would evaluate the producer twice.
The helper neither advances the session nor handles EOF. At the end,
map the position without calling `peek`.

| Selected read | What `view element := peek(input, i)` retains |
| --- | --- |
| First byte of `77` | Independent bits equal to `55:UInt8`. |
| The sole piece of `77` | The original readonly leaf in the revision owner. A copy with the same span fails the identity check. |
| A readonly loan of a stored `UInt64` | The selected scalar target. A later permitted update from 3 to 9 through another path is visible through the loan. |

The last example rules out choosing delivery by classifying `E` as
bits. Likewise, a helper that returns the stored loan on one normal
path and an independent computed zero on another has no single
preserving contract. Reject that join. If the intent is a snapshot,
declare a value result and perform the read explicitly. A loan into
a temporary owner retired by the helper would still be invalid.

Keeping `peek` a [generic helper](../spec/libraries/Parser.md#forwarding-an-indexed-read)
lets every input reuse the same code. Adding it as a fourth member
would make each provider repeat an operation already determined by
its indexed read.

#### Advance after one read

[`take`](../spec/libraries/Parser.md#taking-one-element) needs the
current session and its installed rejection destination. Make it a
generic `proc`. It can deliver the same result as `peek` on success
while retaining [procedure permissions](../spec/Calls.md#procedure-call-forms).
A `func` may forward the same read but cannot invoke `behave`.

On a readable input save the result with
`view element := input[i]`, advance the session by one, then
`return element`. The [named forwarding rule](../spec/ResultsAndCleanup.md#returning-a-freshly-received-element)
lets the helper retain the producer's contract across the advance.

For the source `7 7`, the two tokens have equal spelling. The space
between them is itself a written leaf.

| Operation | Current index afterwards | Result |
| --- | --- | --- |
| Take at 0 | 1 | Loan of the first digit at `[0,1)` |
| Grammar skips the space at 1 | 2 | First loan still selects the first digit |
| Take at 2 | 3, EOF | Loan of the second digit at `[2,3)` |
| Take at EOF | 3, EOF | Reject at byte 3 without a read or an advance |

Record the expected element at `input.byte_offset(input.size)` before
`behave Parsing::@reject()`. For the single leaf `77`, the EOF index
is 1 and that byte position is 2. A caller using the index directly
would report a failure inside the token. Rejection supplies no evidence
about result mode. Ordinary choice can restore its entry cursor while
retaining that failure location. An intervening cut can prevent retry.
A thrown exception follows its own propagation and cleanup rules.

Comparing only spelling would miss an implementation that recovered
the second digit for the first loan after skipping trivia. Returning
`input[i]` after the advance would instead read the space on the first
call and go out of bounds on the last. Compare each returned target
with its own retained leaf. A private copy of the piece fails this
comparison even if it preserves the span.

For a byte input the two digit reads both save `55:UInt8`. For a
borrowed counter, an authorized update during the intervening work
remains observable through the returned loan. Always saving bits
would lose that observation. Borrowing the local receiving slot
would leave the caller with expired storage. A loan into storage that
the advance invalidates cannot be returned. The immutable sequence
keeps its leaves alive in the revision owner.

### When an arm returns a span and fails

At byte 8 the digit is `3`. In
[`choose_digit`](https://github.com/e-wrks/cod/blob/348f1a64f24c73901f2767a76fa938a30a8c2c10/workloads/context/Grammar.cod#L53-L79)
the left arm tries `4`. An inner item catches the rejection. The
callback then returns a real span `[8,8)` while the parse outcome still
records failure. The caller already holds `[7,8)`. These three spans
distinguish a callback return from publication by choice.

| Path | What the caller can observe |
| --- | --- |
| Ordinary rejection | Retry at byte 8. The right arm reads `3`, delivers `[8,9)` and leaves the cursor at 9. |
| Cut before the inner item | Skip the right arm. Keep the previous `[7,8)` and report failure at byte 8. |
| Cleanup cancels a prepared delivery | Publish no replacement and follow the applicable departure rules. |

Neither an empty span nor zero bits can identify failure. A parser
can successfully consume nothing. Use the arm's outcome and required
cleanup to decide whether its particular result can escape. A checked
exception propagates without trying the next arm.

The [existing implementation](https://github.com/e-wrks/cod/blob/348f1a64f24c73901f2767a76fa938a30a8c2c10/bundled/pcl/Parsing.cod#L104-L114)
uses two required reference producers with a common owner. The
[generic choice example](../spec/libraries/Parser.md#choosing-an-element)
lets each synchronous producer establish its own result.

```cod
proc choice(here first() -> view E, here second() -> view E) -> view E ∀[E]
```

The order of attempts matters. The [owner bound](ParameterUnification.md#union-at-choice)
is independent of that order. If both arms lend from X, callers can
still rely on X. If the first lends from X and the second from Y,
publish both possibilities. Publishing only X would misdescribe a
successful retry. Assuming a new common owner would lose the very
target selected by the successful arm. Keep the selected loan live
through cleanup and test identity against that arm's original target.

If one arm returns independent `UInt8` bits and the other lends a
`UInt8`, the shared type alone gives no preserving result mode.
They can be received separately. For a choice of snapshots, explicitly
read the borrowed bits while the target is live and return independent
values on both paths. A caller expecting a lasting loan needs two
producers that guarantee one.

### Replace a stored reader

A grammar can select a reader now and invoke it on later inputs.
The [action signature](../spec/Calls.md#view-results-of-action-invocations)
`action read:[-> view E] with Parsing in G` keeps the receiver in G.
It preserves the result contract established for the invocation.
The [synchronous choice](#when-an-arm-returns-a-span-and-fails)
needs no stored callback.

Consider a writable typed action field in G. Its established
invocation lends a readonly piece from the revision supplied at
the call. Both receivers live in G. One selects the first digit of
`7 7`, the other the last digit. Prepare an action from the field,
then replace the selection with the second receiver. Keep the call
context and revision fixed.

| Invocation | Target to compare by identity |
| --- | --- |
| Invoke the prepared action | Original first leaf at `[0,1)` |
| Read the field again and invoke | Original last leaf at `[2,3)` |
| Invoke the prepared action again | Original first leaf at `[0,1)` |

Re-reading the field at every invocation would lose the saved
selection. Using G for the returned loan would give the leaf the
receiver's lifetime. Repeat with a new revision under a fresh
[invocation owner](../spec/Calls.md#owners-bound-at-action-invocation).
Each call must select a leaf of its own revision. Neither receiver
may retain a loan past the lifetime of its input.

For a scalar contrast, let the field promise a readonly `UInt8`
loan from X. Reject a replacement returning independent bits, even
if both give 55, and a replacement lending only from a provably
different Y. With an established bound of X and Y a compatible
producer can deliver either. Each success still selects one owner.

The [existing composition rules](../spec/libraries/Monad.md#composing-actions-with-view-results)
explain the difference between two consumers. A continuation taking
bits can read them from a successful scalar loan. A continuation
requiring a writable target cannot use that readonly loan. An
alternative returning bits cannot join the loan merely because
the bits are readable. Both operations retain the checked departures
and capability of their selected receivers.

### Retry, diagnosis and recovery

Keep the saved retry point, original diagnostic location and recovery
position separate. All three can differ. In the
[committed recovery example](https://github.com/e-wrks/cod/blob/63e160ce475fdb2bbfda14bcfc72fcd4097566d8/workloads/context/Recovery.cod#L33-L69)
the original failure is at byte 3. Recovery starts at 4. If recovery
declines, the residual cursor is 2 and the saved recovery position is
still 4. Using the failure location for either movement loses information.
An [invalid byte inside a quote](ProductionCompilerRoadmap.md#use-each-piece-as-a-written-leaf)
can likewise be at 4 in a single leaf spanning `[0,9)`. Keep that precise
location and the whole spelling. Reporting byte 4 neither splits the leaf
nor moves the cursor. Preserve [`ByteOffset` and half-open spans](../spec/libraries/Parser.md#byte-positions-in-a-revision)
in the original revision.

Preserve [choice](../spec/libraries/Parser.md#backtracking-at-choice),
[cut](../spec/libraries/Parser.md#committing-to-a-production) and
[transactional state](../spec/libraries/Parser.md#transactional-parsing-state).
On ordinary rejection restore the checkpoint, including grammar visibility,
published results, registered diagnostic history and incoming hints. Keep
failure evidence for the farthest diagnostic, ties and eligible hints.
Consumption alone never commits. A cut commits choices already open in
the current recovery item. Recovery receives the original failure and
starts at its recovery position with the item's entry grammar. Retain
the recovery rule's changes on success and discard them on failure.

**CoD² proof candidate.** A byte client's observations survive the addition
of token input. The end position maps to the full byte extent without an
element read, even on empty input. At any token checkpoint a failed arm followed by retry
offers the same leaves and grammar state as entering the next arm directly,
with the specified failure evidence still available. Moving a separate
session over those leaves cannot change that outcome.

## Module worlds during parsing

Two modules use the same grammar and contain the same expression. One selects `⊗` at rank 1450, the other at 1550. Both see addition at 1500.

```cod
func score(a:UInt64, b:UInt64, c:UInt64) -> UInt64 {
    return a ⊗ b + c
}
```

The parser needs the [selection in the current module world](../spec/Modules.md#selecting-user-defined-infix-operators) to choose between `a ⊗ (b + c)` and `(a ⊗ b) + c`. If both families implement multiplication, [`score(2, 3, 4)`](ProductionCompilerRoadmap.md#one-expression-two-imports) gives 14 and 10 respectively. Preserve the original family's fixity through renaming and re-export. Keep an imported helper's own grouping. [Grouping precedes overload resolution](../spec/Source.md#user-defined-infix-fixity).

A call can also depend on that vocabulary. In `a ⊗ b(1)` the callee is b at rank 1899 and the result of `a ⊗ b` at 1900. Attaching the call permanently to b while reading the operand would lose the second tree. Likewise, at 1800 the minus in `-a ⊗ b` applies to the whole binary expression. Compare these trees with `a ⊗ (b(1))` and `(-a) ⊗ b` as [mixed precedence](../spec/Source.md#user-defined-infix-fixity) counterexamples for CoD². [Decision #176](https://github.com/e-wrks/cod-lang/issues/176)

The CoD grammar maintains the evolving view of the module world needed for parsing, including operator identities, visible spellings and fixities. Resolve selections under the module rules. For example, a default group can refer to [later definitions](../spec/Modules.md#publication-prefixes-and-module-defaults). The order in which the parser discovers declarations cannot decide visibility. The reader can retain an unresolved chain until it knows the selected vocabulary.

Use pcl's [transactional parsing state](../spec/libraries/Parser.md#transactional-parsing-state) for this view. Each parse supplies its own input, writable AST owner, checkpoint and recovery state, and live bindings. Ordinary procedures and combinators use the same session. The grammar identifies the visible layer with `ParseState.visible`. A `GrammarMark` has meaning within that session. Keep the reusable grammar graph independent of these layers.

* A successful child can expose a tentative operator to its parent. If the enclosing alternative rejects, its sibling starts with the entry vocabulary, even at the same byte offset. A farther diagnostic from the rejected arm can survive without reviving the operator.
* After [`cut()`](../spec/libraries/Parser.md#committing-to-a-production), a failed item still gives recovery its entry vocabulary. Earlier completed items remain visible. Keep tentative nodes and reports out of the published result. Restoring a mark cannot undo arbitrary writes or reclaim storage.
* Keep the whole token. If the source reads `甲⊗+乙` and the module selects only `⊗` and `+`, diagnose the unavailable `⊗+` at its full byte span. Splitting the spelling would change the source program.

### Recovering two missing initializers

Consider two damaged declarations with explicit statement boundaries.

```cod
proc answer() -> UInt64 {
    val first <- ;
    val second <- ;
    return 42
}
```

When the grammar retains each binding, attach a distinct zero-width child
in its initializer role. Keep the written semicolon with that statement.
Report both locations and retain the `return`. The file fails compilation.
Tools reach [each missing child through its parent](ProductionCompilerRoadmap.md#attach-each-error-to-its-grammatical-parent)
even if an editor combines the messages. Reuse the grammar for a second file
and check that releasing either tree leaves the other usable.

## Packaged production parser

**Start in lexical scope.** Build and use the grammar graph within its lexical lifetime. The [production frontend](ProductionCompilerRoadmap.md#the-production-parser) can combine ordinary CoD rules and pcl operations directly. Use an owned region with a grammar root when the graph needs an independent lifetime. Keep temporary callbacks, source loans and the destination for each parse out of the retained graph. [Rule interface](#the-rule-interface) · [Combinator behavior](#how-the-combinators-route-control)

**Optional later optimization.** If retaining a grammar across processes is worthwhile, a builder can publish its reusable rules and typed child connections as a read-only `cod.grammar` DBMR. The installed frontend could execute that graph with a parsing [HLVM](../docs/Glossary.md#hlvm). Neither the image nor an interpreter is required for the first compiler. The [stored expression rule](https://github.com/e-wrks/cod-seed/tree/2bdf2a0073af81516e97678f1e2e10ef633cb862/workloads/level-3/stored-expression-rule) exercises a smaller case.

**If the image is introduced**, build the reader first. Install a later compatible grammar assembled from its supported vocabulary, then run the ordinary compiler outside the source checkout. The reader opens the grammar under the existing typed DBMR contract with its expected root and pointer width. It validates the required operations and typed rule connections before parsing. A branch producing a name for an expression needs an explicit conversion even when both types are known. An unsupported required operation or incompatible connection reports the problem before a grammar action executes. Keep schema and interpretation evidence meaningful across builds. [Independent grammar-reader observations](https://github.com/e-wrks/cod-effects/blob/main/applications/monad/protocol.md#external-codgrammar-as-the-first-hlvm-workload) · [DBMR access](ConstructionAndAcquisition.md#dbmr-modes)

Parse `((x))` with `x` bound and check tree shape and spans. Repeat the [two missing initializers](#recovering-two-missing-initializers) case and retain the same diagnostics and return statement. Reuse the same image in two parses, release the first output owner and read the second tree. Repeat against a compatible image in a fresh process at a different base. The integer-array grammar experiment demonstrates later composition and recursive recognition at both pointer widths. Typed action fields, AST construction and recovery through the installed parser remain open.

For an interpreted grammar, apply [the rule for every HLVM](README.md#where-an-hlvm-program-gets-its-meaning). In `(p <|> q) *> r`, let the three rules match `a`, `ab` and `c` respectively. On `abc`, `p` succeeds and `r` rejects at `b`. A driver that reopens the choice and tries `q` would accept the input. The [choice operation](../spec/libraries/Parser.md#backtracking-at-choice) already determines where retry ends.

## The rule interface

See [Lifetime and control of synchronous callbacks](../spec/Calls.md#direct-lexical-access).

Use the release source of **Megaparsec 9.8.3** to compare how a rule reports progress. Its rule receives an entry state and four continuations. Each continuation has the same answer type, chosen by the invoking context. A success supplies the semantic value, successor state and hints. A failure supplies a structured parse error and successor state. Consumption is a control decision made by the rule. An explicit parser-state update can change the offset and still select empty success. [Four-way interface](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Internal.hs#L129-L141) · [State operations](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Internal.hs#L632-L639)

| Callback | Payload | Meaning to the caller |
| --- | --- | --- |
| `cok` | value, state, hints | Success with consumption. A following empty failure in a sequence becomes a consumed failure. |
| `cerr` | error, state | Consumed failure. Megaparsec passes it out of choice. In pcl the next arm can run from entry. |
| `eok` | value, state, hints | Empty success. It selects the left alternative just as firmly as consumed success. |
| `eerr` | error, state | Empty failure. Ordered choice may try its right operand from the saved entry state. |

Here is the research signature specialized to expressions. Type and parameter names are illustrative. `ParseState`, `Hints` and `ParseError` are views backed by live run storage. The driver makes the selected state current before handing control to a callback. A retained snapshot needs its own stable logical contents, even if the session mutates in place.

```cod
proc (const ExprRule in G).(())(
    here cok(value:const Expr in N, state:const ParseState in P, hints:const Hints in P) -> void,
    here cerr(error:const ParseError in P, state:const ParseState in P) -> void,
    here eok(value:const Expr in N, state:const ParseState in P, hints:const Hints in P) -> void,
    here eerr(error:const ParseError in P, state:const ParseState in P) -> void,
    session:ParseSession in P, out:AstArena in N
) -> void ∀[const owner G, owner P, owner N]
```

The explicit session and output formals exhibit the actual owner evidence. The runner can install the input, session operations and grammar environment as typed dynamic effects for named productions. Such a call uses the current run's bindings. A writable AST allocator must still have authority for the same actual `N` as the success payload. A callback's lexical activation is a further, separately bounded lifetime. An output node wanted after the call needs a live output owner. [Owner evidence](https://github.com/e-wrks/cod-seed/blob/main/design/ComposedActions.md#where-owner-evidence-comes-from) · [Invocation and dynamic bindings](CallableStorageAndHereAccess.md#an-effect-in-a-here-callback)

Normal completion of one rule invocation selects exactly one callback, once, as its terminal parser action. Call it with the branch's final state already established. An exception, protected transfer or resource failure during that callback propagates through ordinary cleanup. It cannot cause a second callback. CoD's general `here` supports repeated synchronous invocation and forwarding. The stronger completion law belongs to this library. Forwarding four named formals suffices for a transparent wrapper. A combinator can forward existing callbacks or supply an [inline here literal](SymbolicDynamicScope.md#inline-here-arguments) for any of the four outcomes. A trailing block supplies the first formal. [Nested and multiple callback formals](ProducersAndTransformers.md) · [Trailing callbacks](SymbolicDynamicScope.md#trailing-callback-arguments)

The concrete `void` form lets the top-level callbacks deliver into caller-owned destinations. Upstream quantifies over an answer type independently of the rule's semantic value. Compare a scalar-answer and a borrowed-value driver with the `void` driver, including abrupt completion, before treating output slots as a general substitute. `Rule_G(A)` below abbreviates this protocol. It does not presume syntax for a generic ADT, a named parameterized signature, or higher-rank answer polymorphism. [Named signature research](../docs/DesignTopics.md) · [Upstream parser type](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Internal.hs#L129-L141)

<a id="when-to-resume-the-stored-rule-review"></a>

### Linked result for one stored expression rule

Publish one `ExprRule` and reopen it readonly in G. Parse `x` into N1
and `((x))` into N2 using fresh sessions. After N1 closes the caller
can still read the outer, inner and name spans in N2 as `[0,5)`,
`[1,4)` and `[2,3)`. The missing close in `(x` fails after two bytes.
At EOF an empty success can carry the exact zero-width `Missing` node
installed in the caller's arena. [Stored rules and callback results](https://github.com/e-wrks/cod-seed/blob/main/design/ComposedActions.md#call-boundaries-in-parser-libraries)

Revisit the public interface when a caller needs to store independently authored child rules with different receiver layouts while preserving each call’s output owner, or needs an answer type the concrete `void` callbacks cannot express. Bring the first such operation and its expected result. An independently published `cod.grammar` remains an optional later workload. [Reusable rule representations](#reusable-rules-and-the-scope-of-language-support) · [Packaged parser](#packaged-production-parser)

## Tail transfer between productions

The [stored expression rule](https://github.com/e-wrks/cod-seed/blob/e4e5134c5b13e5a0a2d4079be877919e70b5e7c3/workloads/level-3/stored-expression-rule/ExpressionRule.cod#L19-L66) calls `cok` after publishing a completed tree. Once the rule has finished its own work it can use [explicit tail transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer). Here are the two terminal paths after recognizing or rejecting a consumed expression, with the caller’s callbacks and live owners from the rule signature above.

```cod
if (accepted) {
    effect return cok(tree, session.state, session.hints)
}
effect return cerr(session.error, session.state)
```

Use `eok` and `eerr` in the same way for empty outcomes. All four transfers match bare `if returning` during cleanup. A parser failure such as `cerr` is an ordinary protocol outcome. A failed argument or an escaping cleanup failure can prevent the callback from running. Once a continuation starts, its departure must never cause a second outcome. Install any run-wide effects outside the retiring production.

An arm whose rejection must restore entry has work pending, even if it is the last arm. A callback cannot keep a loan of the retired rule’s local fallback flag. A transfer requires a surviving caller to own the saved state, combine errors and finish the choice. The same distinction occurs in [ordered choice](https://github.com/e-wrks/cod-seed/blob/e4e5134c5b13e5a0a2d4079be877919e70b5e7c3/workloads/level-3/stored-expression-rule/ExpressionRule.cod#L91-L110).

### Depth and unfinished work

For `f(g(x))`, recognizing `x` leaves two closing delimiters and two call nodes to finish. The [argument parser](https://github.com/e-wrks/cod-seed/blob/e4e5134c5b13e5a0a2d4079be877919e70b5e7c3/booter/library/pcl/Expressions.cod#L310-L346) still has to accept a child and examine the delimiter. The [precedence climb](https://github.com/e-wrks/cod-seed/blob/e4e5134c5b13e5a0a2d4079be877919e70b5e7c3/booter/library/pcl/Expressions.cod#L388-L421) restores the operator and combines the operands after parsing the right side. Marking only the forwarding calls leaves native stack growth on these paths.

One implementation to evaluate is to record pending grammar work explicitly and transfer between descent and resumption. A run in P can retain offsets, ranks and indices. Keep partial AST edges in N and pass the live grammar, input and result loans through the calls. This preserves regional edge rules without storing a lexical `here` in a region. The choice of representation belongs to the parser implementation.

Check a long mutual transfer chain ending in a forwarded callback, then a deeply nested grammar that actually finishes every pending node. Measure native stack separately from explicit storage and AST size. Inspect spans and the order of construction, an absent close and recovery into the next declaration. A successful deep run alone cannot demonstrate bounded control stack. The linked workloads show existing ordinary calls. The explicit form and the depth comparison await compiler support. [Design decision](https://github.com/e-wrks/cod-lang/issues/58)

## Owners, checkpoints and publication

| Role | Lifetime and contents | Required evidence |
| --- | --- | --- |
| Grammar `G` | Reusable rule receivers, configuration, named recursive entries and same-owner child edges | Readonly while interpreting. Construction needs a writable capability for the actual destination. |
| Input `S` | Source bytes or a token stream with source spans | Lives through every read. An independently retained AST can copy spelling or record source identity and span, with explicit source access to resolve it later. |
| Run `P` | Index in the input, delayed errors, branch checkpoints, diagnostics and transient hints | Each session owns its work. A nested session can temporarily hide the [outer parser binding](SymbolicDynamicScope.md#borrowing-a-parser-context). Its scope restores that binding on exit. An error delivered after rewind must still be readable. |
| Result `N` | Published AST nodes and same-owner edges, including recovered syntax | Results are usable through the lifetime of their actual owner. A driver may use G for N while their uses fit that lifetime. |

G, S, P and N describe owner roles. Their names alone imply no inequality between actual owners. For the independently releasable results workload, the driver supplies separate output owners by construction. A regional AST stores ordinary graph edges only to targets in its own backing. A borrowed diagnostic needs a live owner or a copy for later use. [Owner equality and regional edges](RegionalOwnership.md#pointer-variables-and-owner-generic-parameters)

Restoring an entry checkpoint restores the input index and its corresponding byte position, delayed-error collection and [participating grammar state](../spec/libraries/Parser.md#transactional-parsing-state). A grammar may keep unpublished allocations until run teardown. Reclaiming them earlier requires proof that surviving results remain live. Two examples are the diagnostic retained after choice exhausts its arms and the successful AST returned by `look_ahead` after restoring the cursor. [Full parser and position state](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/State.hs#L38-L111)

### When a complete declaration must disappear

Consider an input to the [operator reader](https://github.com/e-wrks/cod-seed/tree/06f5f0a0397a2c815e1d97ccc5c78f0977776f9a/workloads/level-3/operator-declarations). This small language makes a declaration effective on the following line. CoD source itself uses [module-level fixities](../spec/Source.md#user-defined-infix-fixity).

```text
infixl 6 (+)
a + b + c
```

Choose between a statement followed by EOF and a list of statements. The declaration succeeds, so the enclosing rule can already see `+`. EOF fails. The file reader then starts over. In the [original probe](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7867076390), the cursor and published count returned to zero while the file still reported one definition. Both runs grouped the expression as `(a + b) + c`. Only the first declaration's classification exposed the leak. The retry reported reuse of its own spelling at byte 10.

The [decision](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7867180922) gives each speculative branch a layer. The operator reader represents a layer with a `GrammarMark` counting visible rows. Keeping the prefix intact makes the saved count sufficient, even if the next alternative overwrites a discarded row. An accepted expression increases the number of published statements without defining an operator, so those counts must remain independent.

Now replace the second line with `infixr 9 (**) junk`. Let the declaration make its row visible before the enclosing statement checks the terminator. The [repetition test](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7867277286) must stop at byte 27 with just `+` visible. Rolling back the whole loop would lose `+`. Keeping the second row would make a later `a ** b` parse with a rejected definition. This places the checkpoint at each item.

With line recovery, retain the error at `junk` and continue. The next `a ** b` must diagnose an unknown operator. A later valid declaration can introduce `**`. Selecting an error for its position never makes the corresponding grammar edits visible. [Writing the operator reader](../docs/IdiomaticCoD.md#keep-operator-declarations-local-to-a-parse)

## How the combinators route control

**Sequence and dependent rules.** When the first rule succeeds, invoke the next production with its value and successor state. A consumed first success promotes a following empty success/failure to consumed success/failure. An empty first success leaves the next rule's classification intact. Carry accumulated hints into the next rule's empty outcomes according to the reference. Forward a first failure immediately. Thus a length field may determine a `readExactly(n)` production on the same activation. A simple `map` adapts both success callbacks with the typed conversion and forwards both failure callbacks. A persistent conversion strategy can itself be rule data. [Upstream bind](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Internal.hs#L223-L246)

**Ordered choice.** In `p <|> q`, handle both ordinary failure callbacks from p. Save the diagnostic and recovery evidence, restore the entry checkpoint, then invoke q. If q rejects, merge the errors and restore entry again. A surrounding alternative must see the same input and operator vocabulary it would have received if neither arm had started. Only a trivial error at the current position contributes expected-item hints to an empty right success. [Choice contract](../spec/libraries/Parser.md#backtracking-at-choice)

For example, let p recognize `frame first [4]:ABCD` and q recognize `frame first = previous`. Either order works without a wrapper. On `frame first [x]:ABCD` the misses occur at 13 and 12. Retain the failure at 13 after restoring the retry cursor to 0. A catch-all third arm could still accept the malformed line.

### Where to cut

In `(length >>= payload) <|> alias <|> raw`, the opening bracket selects the inline production. Put [`cut()`](../spec/libraries/Parser.md#committing-to-a-production) immediately after it. A cut before the bracket loses the valid alias. A guard around the length reader alone lets a later payload error fall through to raw. The [four-line comparison](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7870954767) distinguishes all three placements.

Each arm remembers the cut count at entry. On rejection a change means the arm crossed a cut. A later choice sees the new count on entry, so its first arm can still fail ordinarily. The count has a scope per recovery item, independent of the byte offset and the grammar's visible prefix.

If only choices using the current parser context can see `@active.cuts`,
a direct call to `ordered_choice` can try its fallback after a cut.
Store the count once on the session so both APIs observe it.
In `cuts <-:+ 1` the field determines the kind of the declared place
alias and the built-in addition on `UInt64` supplies the literal context.

Consider an inner item that cuts after `[`, recovers at `]` and returns to an outer rule expecting `!`. On `[x]?`, the outer rule may retry from byte 0 and discard the provisional inner error. A prior outer cut instead preserves the failure at 3. Sharing a single mark across both items loses the first behavior. Sharing only the outer exit destination skips the inner repair. The [nested test](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7871355457) uses one session and one procedure with a fresh mark and a local [synchronous exit](../spec/Calls.md#bottom-returning-here-symbols) for each recovery item.

### Recovering a missing argument

After reading a name, the grammar needs one decision. A following `(` starts an argument list. Otherwise it can deliver the name. The [optional literal](../spec/libraries/Parser.md#rune-predicates-and-lexemes) leaves the space after an opener to the list parser. Here `false` in `open_call` disallows a trailing comma.

```cod
val name <- lexeme(initial, following, "term")
if (optional_token("(")) {
    open_call(step, name.past, false)
    return
}
```

Give each open call its own argument list in the result owner. Append through its tail and let the completed call retain that same list. A later sibling starts with a fresh list, so it cannot reset a published chain.

In `f(a,,g(x,y),,z)`, deleting the empty slots changes which parameters receive `g(x,y)` and `z`. The [tolerant grammar](https://github.com/e-wrks/cod-effects/issues/10#issuecomment-7872928926) must preserve all five positions. It supplies a missing node at each gap and reports errors at bytes 4 and 12. The recovered tree remains useful for editing. The file still fails validation.

Publish the expression only after it closes and the end of the statement succeeds. On that path, compare the diagnostic count with its value on entry to distinguish a clean tree from a recovered one. In `f(a,,x` the missing closer prevents publication even though a diagnostic was registered. Line recovery can still reach the next statement. This decision no longer depends on the session’s publication count.

Put the decision in the argument list. It knows that `f()` is empty, whether a trailing comma is legal and which call owns a comma. A missing node can have zero width because the list consumes a separator or the closer. An ordinary argument must still advance. Keep strict parsing available. If an enclosing alternative retries, discard the tentative nodes and diagnostics under the [usual checkpoint rules](../spec/libraries/Parser.md#backtracking-at-choice).

### Reuse the pieces with independent cursors

Independence is between sessions. For example, [probing an exception factory](https://github.com/e-wrks/cod/blob/63e160ce475fdb2bbfda14bcfc72fcd4097566d8/compiler/Parser.cod#L2042-L2068)
uses a private session. Only its answer escapes. The probe and live reader
should share [one lexical sequence](ProductionCompilerRoadmap.md#use-each-piece-as-a-written-leaf),
each with [one input cursor](#one-input-cursor-per-session). Within a
session, a grammar author should be able to call a list combinator without
maintaining a second position.

In `pair( 7, # 界` followed by CRLF and ` 7 )`, the comma occupies
`[7,8)`. After consuming it, skip the retained whitespace and comment
to reach the second `7` at byte 17. If the next significant piece
is `)` instead, the comma is
final and the caller still consumes the close. Reusing the old current
token after pcl consumes the separator would test the wrong spelling.

**Current implementation.** [The list rule](https://github.com/e-wrks/cod/blob/63e160ce475fdb2bbfda14bcfc72fcd4097566d8/bundled/pcl/Parsing.cod#L379-L399)
advances the byte cursor to 8. [The reader](https://github.com/e-wrks/cod/blob/63e160ce475fdb2bbfda14bcfc72fcd4097566d8/compiler/grammar/reader/Reader.cod#L148-L167)
explicitly refreshes its token before testing for the close. The production
migration removes that obligation from the grammar while preserving both
separator outcomes.

### Comparing control flow

**Megaparsec comparison.** Its ordinary choice retries on `eerr` alone. On two empty trivial failures 9.8.3 can prefer an error at choice entry to a deeper one. Compare those outcomes explicitly with pcl's farthest failure. [Choice](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Internal.hs#L351-L385) · [Error merge](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Error.hs#L213-L242) · [Hint conversion](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Internal.hs#L648-L687)

For example, `(pure('x') <|> char('a')) *> char('b')` on `ab` fails at offset 0. The left rule already chose empty success, so failure of the downstream parser cannot reopen that choice. This example distinguishes terminal callbacks from catch-and-retry around the whole success continuation.

| Operation | Observable routing in the reference |
| --- | --- |
| `try p` | On either failure pass its original error to outer `eerr` with the entry state. Preserve each success. Error offset and state offset may now differ. |
| `lookAhead p` | On either success deliver its value via `eok` at entry, with empty hints. Pass both failures through, including consumed failure. |
| `notFollowedBy p` | Either success becomes an empty failure describing the entry token or EOF. Either failure becomes empty success at entry. |
| `label`, `hidden` | A label replaces the expected set on empty trivial failure and updates empty-success hints. Hidden strips the corresponding hints, including on consumed success. Preserve committed failure and custom/fancy errors. |
| `observing p` | Wrap success as a value. Convert each failure into a success carrying its error with the same consumption class and state. Empty failure can produce same-position hints. |
| `withRecovery recover p` | Start recovery at the failing state's position with the original error. On recovery failure reproduce the original error, state and failure class. On recovery success use its success class and state. Discard recovery hints. A consumed original failure followed by consumed recovery success gives empty hints. The other success cases derive hints from the original error at the recovery exit offset. |

[Labels, lookahead, recovery and observation](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Internal.hs#L422-L491)

**Diagnostics and runners.** Compare unexpected tokens, expected sets, labels, custom errors, hints and delayed errors as structured data before comparing rendered text. Finalize a run with a nonempty offset-ordered error bundle if delayed errors survive, even after a successful grammar exit. Preserve the initial position state for rendering. The CoD compiler may additionally retain a recovered syntax tree for tooling and must report failed compilation when the file contains errors. Exhausted workspace is an incomplete run; treating it as a recoverable grammar mismatch can select a different valid-looking program. [Reference runner](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec.hs#L279-L300)

Four callbacks give a control interface. For broader workloads also compare token and auto-backtracking chunk primitives, empty/nonempty takes, EOF, source slices from `match`, get/update state, explicit replies from custom primitives, error registration, custom stream position traversal and bundle rendering. Exercise Unicode source positions, tabs, EOF and token streams whose token offsets differ from byte offsets. Derived repetition, separators and lexer helpers should be tested through productions using them. Record version-specific differences or intentional CoD extensions separately. The earlier roadmap cites 9.7.0, whose empty/empty merge differs on an example below. [Reference primitive surface](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Class.hs) · [Stream contracts](https://github.com/mrkkrp/megaparsec/blob/7a40f5d1b13ab4ff4736676566f6adf458aae8a4/Text/Megaparsec/Stream.hs) · [Earlier choice behavior](https://github.com/mrkkrp/megaparsec/blob/0cae4396a870b7fa5058e957efbec188a224dda5/Text/Megaparsec/Internal.hs#L351-L362)

## Reusable rules and the scope of language support

A concrete ADT may declare an effectful `.(())`, receive fresh callbacks for each call, and supply a synchronous compatible `here` argument. Different receiver layouts can implement the same success payload. For example, `integerExpr <|> nameAsExpr(identifier)` has two rules that produce an `Expr`. A direct `integerExpr <|> identifier` must be rejected when `identifier` produces a `Name` and there is no adapter. A single integer `RuleId` retains neither that result relationship nor the identity of its grammar table.

| Desired use | Candidate representation and question |
| --- | --- |
| Execute a user-defined rule now | A concrete ADT with `proc (const R in G).(())(...)`, prepared once and borrowed synchronously. Store configuration in the receiver. Keep the cursor, recursion frames, checkpoints and callbacks per invocation. |
| Give a selected effectful receiver a local name or return it while its owner lives | An `action … in G` borrows the selected ADT receiver and uses the current dynamic context on each invocation. For a parser rule, also preserve the protocol for the four fresh callbacks and the actual output owner. [Action fields](CallableViewsAndCaptures.md#typed-action-fields) |
| Save a composite or finite recursive grammar in a region | Concrete typed child references or a named sum with same-owner edges can represent a closed grammar. Use a named nonterminal or validated reservation and initialization for a cycle. A parenthesized rule must consume the opening delimiter before calling itself recursively. This supplies no general left-recursion algorithm. |
| Save two arbitrary third-party rule implementations in one reusable `Choice(A)` | Compare compiler specialization with an owner-relative data reference carrying checked invocation-protocol evidence. The two receiver types may differ, both must produce `A`. A lexical callable view or a previous `here` cannot serve as a regional field. Include a `map(Name → Expr)` node to expose the hidden intermediate type, and a second library-defined result type to test extensibility. |

Constructing `p <|> q` can allocate a grammar node while evaluating neither parser on input. The builder needs writable authority for the actual `G` of both children. A dynamically selected builder for another grammar must fail that test. The retained value cannot refer to an operator-local temporary. The parser library supplies ordered-choice semantics for its rule operands. [Callable field placement](CallableViewsAndCaptures.md#callable-views-have-lexical-storage) · [Existing builder authority example](ProducersAndTransformers.md#a-regional-functor-returned-by-an-overload) · [Bootstrap and production split](../docs/DesignTopics.md#production-parser-combinators)

### Keeping the current session private

The library owns the protocol for installing the current parse context. The grammar owns its draft. The [declarations](../spec/Source.md#cap-declarations-and-binders) below put those requirements in different modules.

```cod
# Parser library
export cap Parsing {
    view @active:Context[S, P] ∀[const owner S, owner P],
    export here @reject() -> ⊥,
}

# Grammar module, after selecting Parsing
cap Manifest extends Parsing { using @draft }
```

In the library, `during` prepares a context, writes `effect Parsing::@active = current` and invokes its callback. A client can install the rejection destination through `Parsing::@reject` or `Manifest::@reject`. The [public selector](../spec/Modules.md#selecting-cap-members) `Parsing {..}` gives the client only `@reject` alongside the cap. Neither qualification nor a named selector gives it `@active`.

The checker must still account for all three symbols when invoking a rule under Manifest. With the draft and rejection destination supplied, invoking the rule inside `during` has the required context. Move just the invocation past the return from `during` and the requirement is uncovered. Installing a different symbol named `@active` in the grammar cannot fix it. A diagnostic can identify the original requirement and direct the author to the public supplier.

The [earlier boundary](https://github.com/e-wrks/cod-seed/blob/e8b6ea5e9aed3bbfbc7e7255019373c09736593d/workloads/level-3/parser-authoring/pcl/Boundary.cod#L8-L18) declares private `@active` and public `@reject` as free symbols. An alternative declaration in that module, `export cap Parsing { using @active, using @reject }`, preserves their visibility and original identities. Direct declarations as above create new member identities. Update the library's reads and installations together when moving a symbol into the cap.

### Stateless rules as operands

The [manifest reader](https://github.com/e-wrks/cod-seed/blob/e8b6ea5e9aed3bbfbc7e7255019373c09736593d/workloads/level-3/parser-authoring/Reader.cod#L20-L83) declares four empty procedure receivers and one empty function receiver. The [owned callable decision](../spec/Calls.md#owned-callables) lets the grammar declare each rule once and use its name directly.

The library knows how to read input. Only the application knows about `@draft`. Under the [cap inheritance rules](../spec/Calls.md#inheriting-knowhow-implementations-through-caps), use the [Manifest cap above](#keeping-the-current-session-private) throughout the inner grammar. The [outer reader](https://github.com/e-wrks/cod-seed/blob/e8b6ea5e9aed3bbfbc7e7255019373c09736593d/workloads/level-3/parser-authoring/Reader.cod#L102-L120) installs the draft around the call. A rule that uses only the library's environment could instead be declared under Parsing.

```cod
Manifest::functor readCopy() -> bool {
    named("copy", "copy name")
    keyword("from")
    return target("source frame", 2)
}

functor isEmpty(n:ByteLength) -> bool { return n == 0:ByteLength }

data Plan[owner G] { action read:[-> bool] with Manifest in G }
region Grammar { ref plan:const Plan }
```

For a direct test, `isEmpty(0:ByteLength)` gives true and `isEmpty(3:ByteLength)` gives false without a grammar owner. An immediate `readCopy()` under Manifest uses the current session and draft. Calling the same rule through the grammar must see the supplies active at that later call. Both calls need the complete Manifest ceiling. A naked `readCopy()` outside those supplies cannot borrow an earlier run's environment.

Declare readNote, readReference and readRoute under Manifest in the same way. The [stateful receivers](../docs/IdiomaticCoD.md#keep-configuration-on-the-receiver) keep the limit and payload policy. In particular, `make Body(true) in g` and `make Body(false) in g` must remember different policies even though their type and owner agree. Both receive the length at invocation.

```cod
return make region g:Grammar {
    Manifest::action frameLength = make InlineFrame(limit) in g
    Manifest::action message = make Body(true) in g
    Manifest::action payload = make Body(false) in g
    action note = (readNote >>= message) <&> isEmpty
    action frame = (frameLength >>= payload) <&> isEmpty
    action rule = note <|> frame <|> readReference <|> readCopy <|> readRoute
    plan = make Plan in g { read = rule }
}
```

The later operand message establishes g for readNote. Prepare readNote first. A failed preparation skips the remaining operands of that expression. Each subsequent choice keeps g and Manifest. Reading `copy spare from first` invokes readCopy only if the preceding alternatives reject ordinarily. Its successful false result skips readRoute. A committed frame failure also skips readCopy.

The two uses of isEmpty select [one receiver in g](../spec/Storage.md#read-only-singleton-results). The [two consecutive lines](https://github.com/e-wrks/cod-seed/blob/e8b6ea5e9aed3bbfbc7e7255019373c09736593d/workloads/level-3/parser-authoring/frames.manifest#L4-L5) `frame ok [0]:` and `note tip 3:界` must still give true then false. The mapper runs on each delivered length. Sharing the receiver saves the grammar author from managing a separate binding.

Check a second grammar in h. A bare readCopy selects the singleton there. An action already bound in g cannot serve as the h operand. With neither owner established, `action pair = readCopy <|> readRoute` needs placement. Write `action pair in g = readCopy <|> readRoute`. A cap supplies no allocation authority.

These examples use the [Monad and Alternative operations](../spec/libraries/Monad.md#capabilities-for-composition). The infix grammar needs to work against the bundled entry.
See [isolated controls and their limits](https://github.com/e-wrks/cod-seed/blob/main/design/ComposedActions.md#call-boundaries-in-parser-libraries).

### Declarative composition with type literals

**Research alternative.** The [authoring review](https://github.com/e-wrks/cod-effects/issues/10) used action operands. Start with an edit to the manifest grammar. Add `copy dispatch from notice` beside `frame dispatch = notice`. Both produce the same reference node. Keep the two productions distinct from the AST type. A configured callable object can carry a limit or delimiter, while a rule with no configuration can be named directly.

```cod
Note <|> InlineFrame <|> FrameReference <|> CopyReference <|> Route
```

Here `InlineFrame` is the type literal alone. It carries no limit and supplies no configured receiver. The [factory above](#stateless-rules-as-operands) constructs one explicitly.

One library implementation to test uses [type literals](../spec/Source.md#type-literals) and ordinary generic substitution. In this sketch `Rule[A]` promises a common semantic result and `Choice[L,R]` names the composite rule. Establish the unique A from the selected rule declarations. The library would need authority to extend the selected operator family.

```cod
func (<|>)(left:Type[L], right:Type[R]) -> Type[Choice[L,R]]
    ∀[L <: Rule[A], R <: Rule[A], A] {
    return Choice[L,R]
}
```

Each result can be an operand of the next combination. This needs no evaluation of an infix expression in a type position. The consuming library can invoke an explicit [type-qualified method](../spec/Calls.md#type-qualified-methods) such as `T::parse()` or use a factory convention such as `T::value()`. Neither spelling is required by CoD. Compare with mixed combinations where one or both operands are configured receivers. A stored receiver, a lexical functor value or action, and a completed AST have separate storage contracts.

Keep the behavior of [`either` and parser choice](../spec/libraries/Monad.md#capabilities-for-composition) distinct. A successful parser producing false still succeeds. Either ordinary rejection admits the next alternative. Keep checkpoint restoration, hints and recovery in the library. Use [forwarded placement](../spec/Calls.md#forwarded-lexical-placement) for lexical factories, an explicit grammar owner for retained nodes and fresh per-run state. Bind a borrowed view or a rejection handler only for its live extent. Use terminal transfer only after proving that every continuation input survives cleanup.

Compare the complete production and its edit with Megaparsec, including the support for mapping, a dependent payload length, a named recursive rule and reordered alternatives. Count supporting declarations, retained storage and specialization costs. Exercise a mismatched result, nested calls on one grammar, failure and two runs with independent output owners. These parser spellings are candidates for evaluation. The [public parser contract](../spec/libraries/Parser.md) remains separate.

### Lexical composition or an independently owned plan?

The design choice concerns **what the combination operator produces**. For a rule that must survive its builder, investigate a regional ADT graph first. Its entry can accept the four fresh synchronous `here` arguments on every call. For a connection used only by live callers, the existing lexical representation has a different advantage: it can borrow actual targets from several owners and preserve their current state and control destinations. A lexical action view of a regional entry borrows the retained receiver for its actual lifetime. [Lexical pipeline connections](ProducersAndTransformers.md#lexical-variables-for-open-pipelines) · [Callable storage rules](CallableViewsAndCaptures.md#callable-views-have-lexical-storage)

Take a price filter whose writable limit is initially 100. Compose it, change the original limit to 70, then offer a fare of 80. A `here` plan retaining that receiver reads 70 and rejects the fare. A regional constructor that copied 100 into the plan accepts it. A regional edge to the **same** live receiver inside the plan owner would see 70 as well. This example separates aliasing policy from storage duration. A library overload must specify whether an operand supplies configuration by value or a live node by reference. Receiving the result in a longer-lived variable cannot select a different policy. The existing `InvoiceRule` overload exhibits the snapshot option with two scalar fields. [Regional functor overload](ProducersAndTransformers.md#a-regional-functor-returned-by-an-overload)

**Owner granularity.** Use one independent owner for a complete plan, or for a component with an independently required lifetime. An in-memory plan already benefits from this lifetime boundary. The owning handle carries the responsibility to release the region. The nodes are ordinary ADTs callable through their initialized receivers. CoD prohibits transitively embedding whole-region owners in user-defined ADT fields. A `Pair` containing an owning handle for each child is therefore unavailable. A factory can construct a private region with a typed entry in its root and hand ownership to its caller. Alternatively, a caller supplies the writable destination `G`, and the constructor returns a borrowed `ref … in G`. The existing return-only contract also describes delivering an owning region and a separate entry reference tied to that actual owner. Retaining only a borrow beyond release is invalid. [Owner-bearing types](RegionalOwnership.md#owner-bearing-types-are-intrinsic) · [Region construction](ConstructionAndAcquisition.md#region-construction-and-named-root-initializers) · [Result-bound owners](ConstructionAndAcquisition.md#result-bound-owners-and-ordinary-liveness)

In the grammar builder, an operator joining two initialized rules in the same `G` can allocate a parent and link its two children. In `choice(p, p)` both edges can designate the same receiver. Each entry still executes the rule under the current cursor and effects. For a chain of `n` leaves, adding one parent per composition builds `n − 1` parents. Giving **each binary operator** a fresh owner and importing its entire left prefix on every step instead gives quadratic cumulative node visits for a left-associated chain. This is an algorithmic comparison under the stated copying policy. The builder can equally fuse a known pair into one typed policy object, as in the invoice example, when its specified observations agree. If independent source graphs really must be imported, specify which bits to transfer, how to map each distinct source node to a destination node, when to establish recursive edges and when the new entry becomes visible. A private failed build can be discarded. A failed append in an existing region may leave unused allocations. Keeping the previous entry usable does not require promising allocator rollback. [Graph transfer, sharing, cycles and failure](RegionalAndLexicalStorageRefactor.md#graph-transfer-with-growing-source-or-destination)

**What still needs type evidence.** In a finite grammar, model different layouts as alternatives of a named rule type, or use concrete typed fields for a particular composition. A recursively typed field supports a grammar with an input-dependent number of nodes. Specializing only the shape of each source expression leaves a question for a loop such as `acc = choice(acc, next)`, which needs one stable type across iterations. For an open library, the hard operation is storing two unrelated third-party receivers as children while preserving the fact that each can produce the promised value under **this invocation’s** output owner `N`. A stored `Map` must also connect its child's intermediate result to its transformation. Owner `G` proves neither relationship. A release can close the set of implementations in its selected module world. [Nominal types and heterogeneous fields](DomainLanguageDesign.md#abstract-types-and-data-declarations)

**Proposed composed-rule workload.** Build a finite expression grammar in a private `G` with a shared leaf, a consuming recursive parenthesized rule and an explicit `Name → Expr` adapter. Return its owning region, leave the factory, and drive the entry twice with fresh callbacks and distinct output owners. Release the first AST and read the second. Check that both runs use the same shared leaf, with fresh invocation state, and agree with the reference parser on values, exits and errors. Reject an unadapted `Name` on an `Expr` branch. Then ask whether a new module's rule with a different layout can satisfy the same protocol without editing the library's generic choice implementation. Failure at this second step identifies an open-rule representation problem even if independent ownership already works. The [linked single-rule driver](#linked-result-for-one-stored-expression-rule) supplies the baseline for callback routing and independent AST ownership.

## Workloads and decisions

Use the reference interpreter and a CoD driver on the same inputs. Capture callbacks entered, semantic value or error, residual offset, diagnostic offset and items, hints, delayed reports and published roots. For owner/cleanup cases, additionally observe validity after unwind, reuse and release. Compare shared requirements directly and give each library its own expected observations where the policies differ.

| Workload | Required observation |
| --- | --- |
| `(char('a') *> char('b')) <\|> char('a')` on `ac` | pcl retries from 0 and succeeds at 1. Megaparsec skips the right rule unless the left sequence uses `try`. |
| `(char('a') *> char('x')) <\|> char('y')` on `az` | pcl restores 0 and reports `x` at 1. Megaparsec 9.8.3 with `try` on the left reports `y` at 0. Also compare equal-offset expectations and a custom error at the same offset. |
| Empty left success followed by downstream failure on `ab` | The `pure('x')` example above must fail. Count zero invocations of the right alternative. |
| `lookAhead (char('a') *> char('b'))` on `ac`, then wrap it in `try` | First returns `cerr` at 1. The wrapper returns `eerr` with state 0 and error offset 1. On successful AST lookahead a caller reads the returned node after input restoration. |
| Recover `char('a') *> char('b')` on `ac` using `pure(fallback)` | Empty success at residual offset 1 with eligible expected-`b` hints. A failing recovery instead returns the original failure at 1. |
| One grammar, two runs, one nested invocation | In one lexical scope, reuse the grammar with fresh session state and consume each tree there. In the independently retained variant, release one output, read the other and run the grammar again. Reject a wrong-grammar child or escaping callback. Failure during delivery runs cleanup with no second arm. |
| Value-dependent production and recursive receiver | Read the left expression and operator, consult the active precedence/fixity environment, then parse the right side at the selected threshold. A weaker operator belongs to the enclosing production. Equal-precedence left/right grouping and a disallowed nonassociative pair expose incorrect state restoration. Parse `((x))` through the same receiver to detect shared invocation state. [Edh production](https://github.com/e-wrks/edh/blob/a2e9b95ef1f84cc5677499512c69d4b03a12cbdc/elr/src/Language/Edh/Parser.hs#L2219-L2278) |
| Two missing initializers and a later valid `return` | Recover through EOF, publish two distinct zero-width error nodes in the expected roles and retain the return. No losing branch publishes an extra node or report. A bounded-resource run instead reports incomplete processing. |

The first experiment uses concrete ADTs, four synchronous callbacks and independently constructed grammar/output owners. It can settle routing, diagnostics and ownership before choosing a new value type. Use the receiver-bound action contract for a returned computation. Exercise the additional rule protocol with two independently authored children that agree on the result type and the current invocation’s output owner. Compare that workload with specialization, including source readability and proof of child/output ownership. Report the additional work on common prefixes and the cases where automatic retry changes the selected diagnostic. The [design guide](../docs/DesignTopics.md#production-parser-combinators) gives the independent trigger for a later booter backport.
