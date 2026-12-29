# Which span reached `named`?

[CoD¹ IR](README.md) · [Plan #201](https://github.com/e-wrks/cod-lang/issues/201) · [Prepared operations](../design/CoDIR.md#from-module-worlds-to-execution)

The [lookup translator](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/workloads/booter/lookup/Methods.cod#L22-L25)
recognizes a type such as `SourceLines` by calling
[`named(text, site.first, site.past, name)`](https://github.com/e-wrks/cod/blob/7bd3c2e76715ec4ca8ef9784a67ab4308a8d3d99/compiler/Spelling.cod#L9-L17).
The operation being checked belongs to that translator. The compiler's
`locate_span` and the library's `source_position` are among the sources
the translator has to handle.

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
  lean -DwarningAsError=true -o "$out/Core.olean" Core.lean
  lean -DwarningAsError=true Named.lean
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

## Limits

The example supplies the two signatures and identities in one
interpretation. The numbers are local evidence for these declarations.
The caller takes three inputs, and the selected method's formals have
links 4 through 7 in declaration order. The checked shape is two reads,
one direct call and a return without cleanup. The caller proof
ends at the Boolean result of its supplied callee.

The callee example starts at the length test with a valid ordered
span and the [UTF-8 bytes](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/libraries/String.md#immutable-text)
of the spelling. It uses the point table of a body and the initialization
of one range. It supplies primitive operations at their result sites,
using natural numbers for representable lengths and offsets. The byte
reader supplies input 4 at `first + i` and the current spelling byte
comes from the unvisited suffix. The two proofs about caller and callee
are separate. They leave primitive implementations, overload resolution,
other exits and translation of compiler sources outside the check.

The [compiler pilot](https://github.com/e-wrks/cod/blob/main/design/CorePilot.md#one-mistake-in-two-independent-graphs)
uses an independent CoD graph. Lean works exclusively on its own
in-memory graph. It neither reads a CoD process graph or DBMR nor
authorizes emission. There is no correspondence claim.
