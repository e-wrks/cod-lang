# Idiomatics guideline

Guideline revision: 16 · Updated: 2027-01-01


## Purpose and reader

The planned production formatter is `ffe` (Format For Ever) in `e-wrks/cod`. The source-formatting rules below guide its output.

This document governs the preparation and review of [Idiomatic CoD](IdiomaticCoD.md). That guide is
for readers who already have programming experience and want to make sound choices in CoD. It should
help them express business intent through the language's types, storage, ownership, calls, dynamic
context and control flow, and explain why a particular choice fits a particular problem.

A reader should be able to apply the reasoning to a different application. The central question is:
"Why should I write this way here, and which changed assumptions would justify another choice?"

Write the guide in English. Organize it around programming decisions and their conceptual
dependencies. Give core language relationships appropriate prominence; keep local formatting rules
concise and easy to find. Their smaller explanatory footprint does not reduce their mandatory status.

## Confirmed design is the sole language baseline

1. Trace every normative semantic statement to the relevant published version and specification
   section. Check the scope and any superseding release. Use the working specification while
   preparing the first release.
2. Adopt confirmed source behavior directly. Implementation progress, compiler coverage, engineering
   schedules and unfinished representation or proof work do not change the guide's language or
   examples. Keep implementation-status commentary and temporary implementation workarounds out of
   the guide.
3. Apply scope precisely. Whole-document review status does not cancel independently confirmed
   rules. Approval of one rule does not approve adjacent proposals. A surviving old example is not
   authority to revive a superseded rule.
4. Correct discrepancies using the governing specification. Use the design issue to discuss
   unresolved source rules, conflicts between current rules and proposed semantic changes.

## Quality requirements

### 1. Organize around a programming decision

Each substantive section should address a recognizable task or choice: representing state, choosing
a call contract, preserving a resource lifetime, handling absence, or selecting a control boundary.
The reader must learn how to choose a form, beyond recognizing its syntax.

### 2. Derive recommendations from CoD's model

Explain which identity, access, owner, lifetime, binding or control relationship motivates the idiom.
Connect that relationship to the application's intent. Generic advice such as "keep code clean" is
insufficient without a concrete CoD reason and consequence.

### 3. State the kind of requirement

Distinguish required language semantics, mandatory canonical code style and recommendations whose
correct application depends on the task. State the relevant obligation or trade-off. Both semantic
and formatting violations fail review; contextual recommendations need their stated conditions.
Do not turn an editor's preference into a language rule or an unconfirmed formatting requirement.

### 4. Explain applicability and boundaries

For each major idiom, establish the problem, the preferred choice, its reason and the assumptions
that could change that choice. Qualify broad titles as carefully as their accompanying prose.
"Always", "never" and "prefer" require an adequate basis. Do not manufacture a counterexample or an
exception merely to fill a fixed presentation template.

### 5. Use minimal, sufficient examples

Supply the declarations and preconditions needed to understand the example. Introduce only the
concepts needed for its argument. A local code fragment is acceptable when its context is explicit.
An omitted body, unexplained helper or assumed owner must not hide the fact on which the conclusion
depends. Business names should make the operation understandable without knowledge of compiler
internals or a large surrounding application.

### 6. Compare the same problem

When contrasting forms, keep the business goal and relevant inputs and preconditions consistent.
Make the important difference visible. If a recommended change also changes observable behavior,
identify that change and justify it. Formatting comparisons must preserve program meaning.

### 7. Explain interactions that affect the choice

Cover the combinations that determine whether an idiom is appropriate, such as owner allocation
permission with writable target access, a supplied `here` body's lexical permissions, full scopes
with return and cleanup, and module selection with identity. Ensure the recommended forms compose
correctly. Explain the interactions needed for the decision without reproducing an entire language
specification.

### 8. Make behavior derivable

Where binding, rebinding, dynamic context, argument preparation, exit or cleanup matters, state the
observable result or guarantee. Readers should be able to identify the selected target, evaluation
order, control destination or release responsibility. Assertions that a form is "safer" or
"clearer" need a concrete explanation.

### 9. Use a consistent conceptual vocabulary

Use the [shared CoD glossary](Glossary.md) across guides, papers and implementation discussions. Give a concept one definition in General whenever programmers and designers or implementers need it to discuss behavior, an interface, a diagnostic or tool coverage. A reader-specific section can link to that definition. Reserve specialist definitions for work particular to that audience. Link to the governing contract when an example depends on its precise scope.

Distinguish bits transfer, reference binding, target writes, declared place aliasing, runtime target
aliasing, name/identity aliasing, ownership transfer and graph transfer. Use the
[qualified operation and alias terminology](../design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer)
throughout. Keep names, formatting and abstraction levels coherent across examples. Similar-looking
syntax must not erase different contracts.

For a [generic call](Glossary.md#generic-calls-and-implementations), show what the author supplied, what the checker inferred and which obligation remains. For an implementation, change one actual that the public contract lets the caller vary. Two loans from one store can hide a mistaken requirement that both always share an owner. Use [matching, unification and substitution](Glossary.md#binders-and-equations) for the particular steps they describe. In a proof, identify what each [reduction](Glossary.md#reduction-and-equality) rewrites and what observations an equivalence must preserve.

### 10. Maintain a readable explanatory progression

Introduce concepts when the reader needs them. Use a small set of understandable example contexts
where continuity helps, while allowing each section's decision to be found independently. Link to
precise design sections for detailed rules. Keep decision histories, authority bookkeeping and
unresolved proposals out of the guide's explanatory mainline. Allocate space according to the
importance and difficulty of the programming choice.

## Example acceptance

Every positive example must be valid as a whole under confirmed design. Review all applicable
syntax, types, permissions, actual owners, initialization, nullability, evaluation order, control
destinations, checked failure obligations and cleanup responsibilities. Examining only the feature
named by the section is insufficient. Expected observations must follow from those contracts.

Classify each contrasting or negative example explicitly:

- **Legal but unsuitable here:** it adds unnecessary coupling or reading burden under the stated
  requirements. Explain the cost and the circumstances in which it could be appropriate.
- **Legal with different behavior:** identify the difference and why it does not express this intent.
- **Rejected by the language:** identify the violated rule and the relevant prerequisite.
- **Nonconforming code style:** identify the canonical formatting rule it violates. Use this only
  when the formatting difference is itself the subject of the example.

Positive examples must meet the canonical code style. Other examples must also follow it except for
the explicitly identified violation being demonstrated. Do not use unsupported claims of execution
as evidence; this guide's acceptance rests on the confirmed source contracts and accurate reasoning.

## Canonical code style

**Code style is a hard acceptance requirement. The initial maximum CoD source line width is
100 columns.** Apply this limit to the guide's CoD examples as well as the source conventions it
teaches. A violation is not excused as a personal formatting preference. "Initial" records a
confirmed baseline that may be changed by a subsequent design decision; it is not an optional limit.

CoD's formatting policy is uncompromising. The plan is an **almost configuration-free formatter**
that produces a common canonical form. Recommend automatic formatting in
commit hooks and independent formatting checks as submission or integration gates. These are the
chosen tooling direction and recommended workflow; this document does not install them or specify a
command, configuration schema or CI provider.

The formatter `ffe` takes a [concrete syntax tree (CST)](../design/ProductionCompilerRoadmap.md#from-concrete-syntax-to-cod-ir)
from the production parser and `pcl`. The tree supplies the parsed boundaries, each token occurrence and its spelling, and the
comments in their original positions among those occurrences. `ffe` chooses canonical layout
directly from the tree.

The parser interprets each half-open byte span in its
[original revision](../spec/libraries/Parser.md#byte-positions-in-a-revision).
It can share the immutable source bytes and recover spellings and comments behind the CST interface.
The in-memory operation returns a [whole-document replacement](#formatting-a-whole-document)
tagged with the tree's revision.

Formatting uses the written syntax, including [boundaries around errors](#formatting-around-an-error).
The [CST alone determines layout](../design/ProductionCompilerRoadmap.md#derive-layout-from-the-cst-alone).
The command reports input diagnostics separately.
Keep the operator chain you wrote, including explicit parentheses.
For example, `ffe` leaves `a ⊗ b + c` unparenthesized and keeps the pair
in `a ⊗ (b + c)`. The [defining vocabulary](../spec/Source.md#user-defined-infix-fixity)
determines how the compiler groups the first expression. The
[two vocabulary examples](../design/ProductionCompilerRoadmap.md#one-expression-two-imports)
show why guessing a grouping during formatting could change the result.

[Highlighting starts with that same syntax](../design/ProductionCompilerRoadmap.md#highlight-a-revision-in-two-stages),
even on a damaged revision. At the end of `return item.`, highlight the written dot and
leave the missing member to diagnostics. Keep syntax colors where semantic facts are missing.
Semantic refinements and navigation come from the module containing the occurrence. In the
[Base and Adapter example](../design/ModuleWorlds.md#what-the-editor-shows-in-base), following
`price` in Base always leads to Base's chosen declaration, even when Adapter's import invokes
a different method. If a dependency changes, the editor can keep the unchanged tree while it
refreshes the affected analysis. Apply a semantic result only if both versions still match.

Preserve meaning while formatting. In particular, retain necessary separators and callback
attachment, and preserve the distinction between grouping and a full scope. Follow the confirmed
[semicolon and whitespace rules](../design/SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux).
In a [comma-separated list](../spec/Source.md#comma-separated-lists), you can leave a comma after the last item so that adding another line changes only that line. The same rule applies on one line. Preserve [statement boundaries](../design/DomainLanguageDesign.md#comma-separated-fields-and-receivers) in a labeled make by init block.
When a sum declaration wraps its alternatives onto separate lines, put the head on its own line.
Start the first alternative with `=` and align each following `|` with it. The alternative names
then start in the same column. This formats the existing tokens. Moving the newline across `=`
preserves the parse. [Shipment example](IdiomaticCoD.md#model-the-states-your-program-can-observe)

Canonical layout cannot replace an author's semantic choices about ownership, callable kind,
dynamic context or control flow.

The planned formatter must preserve the extent of every method and its callbacks when it wraps
a group at 100 columns. This boundary has no formatting option. Check the following two inputs
as distinct programs. Assume `read_fee` is a function that returns a `UInt64` fee on a plain
call and returns the callback result when a trailing `here` body is supplied.

```cod
func rate(n:UInt64) -> UInt64 of {
    (0:UInt64) => read_fee();
    (x:UInt64) => { x + 1:UInt64 }
}
```

```cod
func rate(n:UInt64) -> UInt64 of {
    (_) => { read_fee() (x:UInt64) => { x + 1:UInt64 } }
}
```

Format and reparse each program. The first must still have two methods. The second must still
have one method containing one callback with the same control destinations. Preserve a required
`;` at a bare expression boundary, the outer method braces around a direct-level parameterized
trailing callback, and the callback's own single or double braces. A second format must give the
same text. Removing the first program's separator leaves a rejected boundary. Diagnose it and
let the author choose whether to end the method or enclose the entire callback-bearing body.
[Method arm boundaries](../design/SymbolicDynamicScope.md#method-arm-boundaries)

Keep both braces of a [full opener](../spec/Source.md#adjacent-opening-braces) together.
In `visit() { {{ work() }} }`, keep a separator after the outer opener even when removing a
comment or joining lines. Turning that sequence into `visit() {{{ work() }}}` changes which
invocation receives a return or failure. Keep `defer {{ ... }}` adjacent for a delayed full scope.
Preserve each structural delimiter in a receiving or named return list. Match closes by nesting.

For the [caller default](https://github.com/e-wrks/cod/blob/9e7368136bca567dfa04097fd8f48c3afca79028/workloads/projects/types/Caller.cod#L7-L9),
move the intervening comment after the second opener. The separated closing braces are fine.

```cod
func local(n:UInt64 {{ # caller 界
    return { amount } } # close
}) -> UInt64 { return n }

func use(amount:UInt64) -> UInt64 { return local() }
```

A formatter may remove a trailing empty return when fallthrough completes the same invocation
with the same result, scope exits, cleanup order and observable completion at every deferred
entry. An `if returning ()` in that invocation’s defer observes both normal exits identically.
Preserve early exits, value returns and returns from a single-brace supplied callback to its
lexical caller. In a func or full-scope `{{ ... }}`, also check the tail that deletion would expose:

```cod
func set_count(ref n:UInt64 in O) ∀[owner O] {
    n <- 1:UInt64;
    return
}
```

Here the function infers void. Deletion would expose the transfer’s readonly destination view
to result inference. Keep the return. The same check applies to a full scope whose result is inferred independently.
A semicolon alone does not discard a value tail.

For [normal tails in a void context](../spec/ResultsAndCleanup.md#normal-tails-in-a-void-context),
omit redundant `:void` in newly written code. When explicit discard is needed for an independent
block, prefer `{ ... }:void` or `{{ ... }}:void`, including on multiple lines. A trailing callback
belongs to its call. Moving a suffix across those braces changes its operand. Preserve explicit
`return value():void`, required value projections, and any suffix that establishes the result.
Formatting alone must preserve the original binding and control destinations.
[Examples](IdiomaticCoD.md#let-the-receiver-decide-when-to-discard)

Use all other confirmed style rules consistently. Bring unconfirmed formatting details to design
discussion when needed; do not invent extra options or exceptions to the 100-column limit. This
decision concerns CoD source and does not impose a line-width gate on Markdown prose or links.

### Following a comment between arguments

```cod
pair( 7, # 界
 7 ) # end
```

The comment follows the comma and precedes the second argument.
The two digits have the same spelling but different positions.
With CRLF after `界`, they start at byte offsets 6 and 17. The
[lexical pieces](https://github.com/e-wrks/cod/blob/6c5a70899e137b5f627613e066f12531f2eb20f7/workloads/ffe/Lexical.cod#L105-L109)
preserve the comment and the intervening whitespace even though the
grammar skips straight to the second digit. An editor and `ffe`
should read [the same written occurrences](../design/ProductionCompilerRoadmap.md#use-each-piece-as-a-written-leaf)
that the parser used. Exact replay preserves the line endings.
For the [planned token reader](IdiomaticCoD.md#match-a-complete-token),
consuming the separator and skipping the comment must bring the same
session to the second digit. Retrying the list item must find that
same occurrence without a manual token reset.
In [the current sequence](../design/ProductionCompilerRoadmap.md#index-the-written-pieces)
the second digit is leaf 8, counting from zero. Using 8 as a byte offset
would land before the comment. In the [indexed input design](IdiomaticCoD.md#keep-the-input-index-with-its-revision)
use `input.byte_offset(i)` to get byte 17 at that leaf.
When the rule also needs the token, [receive the indexed read once](IdiomaticCoD.md#receive-a-byte-or-a-written-leaf).
The loan must select the second written leaf for `7`. Comparing the
spelling alone cannot distinguish it from the first.

To check a formatter, replace the file at the same path after parsing.
Format the original tree and check its revision. Expect `pair(7,` followed
by a space and `# 界`. The second `7` stays on the next line. Reparse the
output and verify the argument order, literal values and call structure.
Formatting the result again must give identical text.

### Formatting a whole document

`ffe` formats **the whole document only**. Canonical layout can depend on both
sides of a selection. For example, wrapping a sum declaration aligns all its
alternative markers together. Neither an editor selection nor a range of lines
on the command line can limit the operation.

Offer document formatting only in the IDE. The editor can replace the entire
text or compute minimal edits from the full result. Apply them only to the
revision that supplied the tree. Together they must reproduce the complete
output exactly, including changes outside the selection. Computing a diff is
optional and belongs in the adapter.

### Using the formatter command

`ffe FILE` reads the named file and leaves it in place. To read a file
literally named `-`, use `ffe ./-`.

`ffe -` reads standard input through EOF. Use this form for an unsaved
buffer. Send the whole revision and close the input stream. An empty
stream supplies an empty document.

| Outcome | Exit status | What the caller can use |
| --- | --- | --- |
| Complete replacement delivered | 0 | Standard output contains only the full source, even when unchanged. |
| Formatting cannot produce a safe replacement | Nonzero | Keep the original document. Discard any preview. |
| Input, output or diagnostic I/O fails | 74 | Discard the output, even if some bytes arrived. |

Read lexical and syntax diagnostics from standard error. They refer to the
input revision. A diagnostic can accompany status 0. Wait for the exit status
before applying any output, and discard the result if the document has changed.
The [design rationale](../design/ProductionCompilerRoadmap.md#deliver-a-whole-document-with-ffe)
explains how editors use the two streams.

### Formatting around an error

Suppose you run `ffe` while the initializer of `count` is still missing.

```cod
proc  first( ) -> UInt64 {return  1}
val count   <-   ; # still working
proc  later(  ) -> UInt64 { return  7 }
```

With this unsaved buffer as input, `ffe -` reports the missing initializer
at line 2, byte column 18 on standard error. It returns 0 after writing
the following source to standard output. Both routines change. The middle
statement, its spaces, terminator and comment stay intact.

```cod
proc first() -> UInt64 { return 1 }
val count   <-   ; # still working
proc later() -> UInt64 { return 7 }
```

The [missing expression](../design/ProductionCompilerRoadmap.md#keep-damage-in-the-shared-tree)
occupies zero bytes. Protecting only that position would let the formatter change
the statement you are editing. Use the CST to protect the smallest enclosing span
whose boundaries are reliable. Include any separator, comment or gap needed to
preserve the reading on either side. Widen the span when a boundary is uncertain.
For instance, keep the gap in `visit() { {{ work() }} }` so the outer brace still
opens a group. At EOF after
`return item.`, keep the unfinished text. Supply neither a member name nor a closer.

Copy protected bytes verbatim, even across a line longer than 100 columns.
Format every independently safe part of the document, applying the column limit
to the layout `ffe` produces. Reparse the result to check that intact code retains
its structure and each missing or rejected part keeps its role.
Formatting again must give identical bytes. Formatting can succeed while parsing
and compilation still fail. Leave repairs to the author.

**Coverage.** [The file and pipe checks](https://github.com/e-wrks/cod/blob/796424532d4953e21d93c36f03142d5036e2ee97/workloads/ffe/check.py#L742-L791)
verify the example and an unchanged second result.

#### Formatting and diagnostic messages

Changing how errors are reported must leave the formatting decision and
the resulting bytes unchanged for the same document and syntax tree.
For example, the missing initializer above still belongs to `count` if
the message calls it a missing binding value. In `f(x[y[界)`, both
brackets still lack a closing `]` even if your editor shows a single
message at the `)`. Hiding that message cannot authorize a repair.

**Coverage.** In [the file and stdin comparisons for #1361](https://github.com/e-wrks/cod/blob/3ddf04817d5c0152a61724ef607f67dd6d228cec/workloads/README.md#format-a-file),
changing or suppressing the initializer message produced the same
formatted source shown above. Suppressing it in the [three procedures below](#errors-in-separate-procedures)
also preserved the complete output and the separate assignment diagnostic.

An intentional omission can look like an unfinished edit. In `items[2..]`
the [slice](../spec/Iteration.md#range-and-slice-values) leaves its stop
to the receiving axis. In `val x <- 7 + ;` the operator still needs a
right operand. In [the #1366 comparison](https://github.com/e-wrks/cod/blob/373c7d25228660a8c93ec2d11eb329bc6e7274fb/workloads/README.md#format-a-file),
`ffe` formatted the slice and withheld output for the unfinished expression
even when the operand message was suppressed.

[Full independence](../design/ProductionCompilerRoadmap.md#derive-layout-from-the-cst-alone)
remains a design target. Always
[check the command's exit status](#using-the-formatter-command) before
applying its output, even when your editor shows no diagnostics.

#### An unfinished binding in a callback

Suppose you leave `count` unfinished inside a [trailing callback](../spec/Calls.md#direct-lexical-access).

```cod
proc  f( ) {
    visit() {
        before(  7 )
        val count   <-   ; # still working
        after(  7 )
    }
}
```

The missing initializer [belongs to the binding](../design/ProductionCompilerRoadmap.md#attach-each-error-to-its-grammatical-parent).
The semicolon ends that statement. The comment and spaces on its line
should stay exactly as you wrote them while the surrounding calls become
`before(7)` and `after(7)`. Moving the same statements into an `if` group
should preserve the same bytes around `count`.

**Observed behavior.** [Compiler #1374](https://github.com/e-wrks/cod/blob/1046720ee7b172cdfa8c2187939251436fd4fcd9/design/Parsing.md#track-missing-statement-payloads-through-commitment)
formatted the `if` example but withheld the callback. At
[compiler #1384](https://github.com/e-wrks/cod/blob/52c032f461824b28a946d591ca1610923e8ac1f9/workloads/README.md#format-a-file),
both `ffe FILE` and `ffe -` format the surrounding calls in both
examples and return 0. They still report the missing initializer at
line 4, byte column 26 in the original input. The same check passes
in a catch clause and a braced case arm.

#### Errors in separate procedures

Suppose you leave two statements unfinished while editing this document.

```cod
proc  a( ){
val x <- ; # }
val    good  <-  7;
}
proc  b( ){val    good  <-  7;}
proc  c( ){
val    good  <-  7;
count = ; # {
}
```

With LF line endings, [the whole-document command](https://github.com/e-wrks/cod/blob/b9d27f3008c8348d5fdde143905e99626ef6c156/workloads/ffe/check.py#L700-L711)
returns 0 and writes the following source.

```cod
proc a() {
val x <- ; # }
val good <- 7;
}
proc b() { val good <- 7; }
proc c() {
    val good <- 7;
count = ; # {
}
```

All three headers and `good` bindings change. The [recursive traversal](../design/ProductionCompilerRoadmap.md#format-reliable-parents-and-protect-damaged-children)
keeps the two unfinished statements, their comments and surrounding
line breaks intact. The braces in the comments cannot close or open a
group. The first copy ends just before the next `val`, so the first
`good` binding starts at the original column. In `c` that binding
receives the usual indentation.

The same rule applies when you move a damaged statement into a nested
group with reliable boundaries. One copied fragment can contain several
errors. Each diagnostic still points to the corresponding missing or
rejected part of the input.

Standard error reports the missing initializer at line 2, byte column 10
and the missing assignment source at line 8, byte column 9. Adding an
unsupported error such as `count <-:++ ;` in a later procedure still
causes a refusal at this revision. Keep the original document on failure.
See the [current command coverage](https://github.com/e-wrks/cod/blob/main/workloads/README.md#format-a-file).

### Formatting owner set declarations

For an [owner set declaration](../spec/Calls.md#owner-set-parameters) before `proc` or `func`, the planned `ffe` emits one `∃` immediately before the opening bracket. For example, both `[owner set S] proc parse` and `∃[owner set S] proc parse` format as `∃[owner set S] proc parse`. With two sets, emit `∃[owner set S, owner set U]` once.

Use the parsed declaration to identify the bracket. Leave result binders, `action[…]`, `where […]`, indexed reads, comments and literal text alone. Preserve any comment between the marker and bracket. Check both input spellings for the same bindings on reparse and identical output on a second formatting pass.

### Publication and module documentation

Give every major reusable namespace a `__modu__.cod`. Start there when
deciding what a client of the namespace should be able to do. Publish the
operations and types that let callers complete that work without learning
the layout of the implementation.

Ordinary `.cod` files usually hold implementation details. When one serves
a narrower group of callers, document its own interface and defaults.
For example, a specialist can select `missing_proof` from
[`evidence.cod`](../design/NamespaceModules.md#one-freight-library-for-booking-filing-and-audit).
Adding it to that file's defaults leaves `using "freight"` unchanged.
Only the names published by `freight/__modu__.cod` are available through
`using "freight" {..}`.

Put `export` directly before each public definition. For a default entry write `default export`
in that order. Keep the mark with the definition, after its doclet and before any `own`.
Apply this independently to a `knowhow` head and each published operation inside the block.
For an overload family, put the prefix on its first declaration. It marks the whole family.
Retain standalone publication for re-exports and for names that cannot carry individual
prefixes, such as one name in a grouped declaration.

In a [cap body](../spec/Source.md#cap-declarations-and-binders), put `export` before each
direct declaration that clients need to name. For example, write
`export here @reject() -> ⊥` for a public rejection destination. Keep a context supplied
only by the library private. Include an existing symbol with `using` to retain its identity
and visibility. [Parser example](../design/ParserCombinatorLibSupport.md#keeping-the-current-session-private)

For a [shared operation](../spec/Calls.md#required-overloads-of-a-shared-family), use
`using ByWeight[T]::cmp` when the source contract suffices. To state an explicit requirement,
write `using func` or `using proc` followed by the name and signature. Keep any publication
prefix first, as in [`export using proc (==)`](../spec/libraries/Ordering.md#same-type-equality).
List the signatures a generic consumer needs. Other visible overloads stay callable.

Use a [method family selector](../spec/Modules.md#selecting-method-families) to group an
operation with its declaring type or head when the client depends on that relationship.
For example, `using "./text_order.cod" CrossComparable { cross_cmp }` makes both uses
visible in one selection. Keep a flat `using "./text_order.cod" cross_cmp` for a client
that needs only the operation. Prefer a named member when a missing publication
should be diagnosed at the selection. [Writer and comparison](../design/ModuleWorlds.md#selecting-a-writer-and-a-comparison)

Use the following layout for every `__modu__.cod`. Apply it also to an ordinary `.cod` file
when its author intends a particular group of callers to select it with `using` or `import`.

1. Write a triple-quoted module doclet identifying the audience and the work the module supports.
2. Write one `default { ... }` group listing the complete default selection under its public
   spellings, including member selections and renamed re-exports. Use `default {}` when callers
   must select explicitly.
3. Follow with dependencies and definitions. Keep `default export` on default definitions even
   when the group names them.

The group lets a caller see what an omitted selector brings into scope. A maintainer reading
one definition can see its visibility there. Check that the group describes the effective
defaults exactly. A missing entry in this overview is a style error even when a later
`default export` makes the program work. Preserve the author's selection when formatting.
Command entries, private helper files and excerpts showing individual definitions need no
module overview.

[Publication and defaults](../spec/Modules.md#publication-prefixes-and-module-defaults) ·
[Doclet attachment](../spec/Source.md#module-and-definition-doclets) ·
[Library examples](IdiomaticCoD.md#choose-the-public-interface-for-the-workflow)

### Naming the cap of a local action

Write [`Parsing::action`](../spec/Source.md#cap-qualified-local-actions) together when the reader supplies a unique invocation and the author chooses its cap. Keep a composed action bare when its public contract already establishes the choice.

```cod
Parsing::action frameLength = make InlineFrame(limit) in g
Parsing::action payload = make Body(false) in g
action countedFrame = frameLength >>= payload
```

Use a [written contract](../spec/Calls.md#asserting-and-forwarding-a-cap) such as `action read:[-> bool] with Parsing in G` for a field that must preserve a particular signature across replacements. Keep an explicit operation promise such as `with Parser[M]` when a client needs that evidence.

### Formatting an argument contract

For [action parameters](../spec/Source.md#view-and-argument-contract-binders), the planned `ffe` writes a single `∃` immediately before the opening bracket of a parameter qualification. Format both input spellings below as the second line.

```cod
[arg P, A -> P] action k:[P -> B] with M in G
∃[arg P, A -> P] action k:[P -> B] with M in G
```

Keep the prefix attached to its parameter when wrapping lines. Preserve the names and both arrows. Write `forall [view A, view B]` as `∀[view A, view B]` at the declaration. Preserve a call's `where […]` suffix. Reparse and format again to check the same scopes and stable output.

### Formatting case-arm separators

The first direct arm selects the style for its own `case`. Apply that style to every direct arm,
including when the input mixes styles. A nested case makes its own choice.

| First direct arm | Formatter output |
| --- | --- |
| Has a leading `;` | Put `;` at the start of every arm. At an arm boundary that needs a separator, the leading `;` supplies it. |
| Has no leading `;` | Omit optional arm separators. Put each separator needed to preserve the parse at the end of the preceding item. |

For example, a minus sign can continue the preceding result expression. These are the two
formatted spellings of the same arms.

```cod
case code of {
    ; 0 -> 10
    ; -1 -> 20
    ; _ -> code
}
```

```cod
case code of {
    0 -> 10;
    -1 -> 20
    _ -> code
}
```

In `0 -> 10; -1 -> 20`, the semicolon ends the first arm and separates
the next one. Both arms can refer to [that one occurrence](../design/ProductionCompilerRoadmap.md#one-tree-with-two-ways-to-read-it).
Write it once. A comment after the separator stays with it.

Use the parsed items and their original tokens to find the first arm's prefix. A
[misplaced expression before it](../design/DomainLanguageDesign.md#before-the-first-case-arm)
is emitted verbatim through its own terminating semicolon when present. In `audit(); true ->`,
that token belongs to the expression even if it was written on a separate line. In
`audit(); ; true ->`, the second token selects prefixed arms. A misplaced span between arms or
after the last arm also retains its original text and first written terminator. If a later arm needs a prefix in the
selected style, print it outside the preserved span. Keep comments with their occurrences and
construct terminators such as the one in `_ -> throw;` with their constructs.

Check both styles on mixed input, including a nested case with the other style. Formatting twice
must give identical text. Reparse a valid result to the same case items and control. On the
misplaced-expression example, retain the offending bytes and diagnostic and still format the arms.
An author can express the action as `_ -> { audit(); fallthrough }`. Introducing that control
flow is an author edit.

### Formatting generic clauses

Choose ordinary names outside the [reserved list](../spec/Source.md#reserved-words). When migrating, follow a declaration through its callers, labels, field selections, imports and re-exports. For example, rename a field named `action` to `operation` and change `step.action` to `step.operation`. Keep `action` in a callable declaration. Inspect public label changes at callers. Whole names such as `actions`, symbol tokens such as `@action` and quoted paths need no edit.

Use `∀[…]` for a [generic declaration clause](../spec/Source.md#generic-clause-introducers). The planned `ffe` formats both `forall [T]` and `∀[T]` as `∀[T]`. Keep a single space before the introducer when it follows the signature on the same line. Keep comments attached to their original occurrences. Preserve the order of all items.

```cod
func identity(x:T) -> T ∀[T] { return x }
val answer <- identity(42) where [UInt64]
```

Only the declaration introducer normalizes. Preserve the function name, call clause, type arguments and knowhow heads. Test a comment inside the declaration list and a nested callable signature. Check both input spellings for identical bindings on reparse and stable output on a second pass. A formatter cannot infer a missing introducer from a failed type application.

## Coverage review

Review the following decisions across the guide. This is a coverage checklist; chapters may combine
or separate topics to support a coherent reading order. Only their confirmed scope may supply
normative guidance or examples.

| Decision area | What the reader should be able to decide |
| --- | --- |
| Domain modeling | Use domain types, sums, enums, constructors and cases to make state, payloads and operations explicit. |
| Values, storage and ownership | Choose independent bits, a borrowed target, construction or ownership transfer, with the required access and lifetime visible. |
| Computation and caller-supplied work | Choose `func`, `proc`, `here` and suitable data representations according to dependencies and lifetime. |
| Dynamic context and adaptation | Choose lexical calls, symbol identities, installation, `behave` and `perform`, and derive their scoped behavior. |
| Results and control | Choose guards, cases, result reception, explicit discard, grouping and full scopes with the intended return destination. |
| Resources and failures | Distinguish ordinary absence, domain outcomes and exceptions; identify acquisition, cleanup and failure responsibilities. |
| Traversal and composition | Express observation, feedback, early completion and synchronous forwarding using confirmed generator, here and composition contracts. |
| Modules and public interfaces | Choose publication, reuse and extension operations while preserving identity, meaningful dependency groups and definition documentation. |
| Source presentation | Apply the 100-column limit and confirmed separator, layout, naming and comment rules consistently. |

### Choosing region roots

Prefer [named roots](IdiomaticCoD.md#give-a-region-named-entry-points) for the entry points
of a structural region, including a RAM-only graph. For an ownership handoff, show how the
recipient reaches the graph from the `own region` alone. For a DBMR, check that a reader can
start from the declared roots without the builder's local references. Check publication and
persistent compatibility separately.

Keep narrow borrows for calls that need access only. An empty schema can suit scratch with
no entry to recover. This is guidance for authors. It adds no root requirement to the
[language](../spec/Regions.md#root-access-and-owner-roles) or to opaque nominal regions.

### Selecting a symbolic procedure family

Discourage routine `using proc` and `import proc` in application examples. Show a named callable for
a fixed calculation. A billing helper that follows the active tariff needs only the vocabulary
identity (`symbol from`) and a dynamic call (`behave` or `perform`).

Publish just the typed symbol with `export symbol @quote` when that is all clients need. Use `export proc @quote` when clients need the [lexical family](../spec/Modules.md#publishing-a-symbol-and-its-family), including an empty family awaiting its first method.

For a [cap member](../spec/Modules.md#selecting-cap-members), publish the contract alone with `export symbol @quote:proc(n:UInt64) -> UInt64`. Write `export proc @quote(n:UInt64) -> UInt64` when a provider needs the family. A provider contributing its first method should name it in `import "./billing.cod" Billing { @quote }`. A wildcard or default selection leaves the provider without permission to extend it.

A family selector needs a concrete reason. An application entry may use `using proc` to select a
carrier's complete tariff and install it for a billing run. A package adding a refrigerated-shipment
method to that operation can select its identity and gain extension permission in one
`import proc` directive. An explicit `symbol from` is optional for that same identity. Explain who
selects, who installs and who calls. A `using` selection grants no extension
permission. A lexical call to the selected family bypasses a dynamic replacement for that callee.
[Guide example](IdiomaticCoD.md#keep-symbolic-procedure-families-at-integration-boundaries)
[Module contract](../design/ModuleWorlds.md#selecting-a-symbolic-procedure-family)

## Handling undecided design

Use a design issue for a choice that prospective guidance depends on. Reuse a matching issue
and confirm with the human user before creating a new one. Record:

- the applicable version and specification, and the problem that prompted the question;
- the exact unanswered source-language or API question;
- the viable alternatives and their effect on how application code reads and behaves;
- concrete examples and evidence needed to resolve it;
- the discussion, outcome and affected specification sections.

Link the issue and the PR when the result changes the specification or guide. Give normative
guidance within the scope of the applicable specification and record unfinished choices in their
issues. [Design workflow](../AGENTS.md#design-issues-pull-requests-and-releases)

## Final review gate

Before accepting a revision of Idiomatic CoD, verify:

- [ ] Public examples use declaration prefixes and their module overviews match the effective defaults.
- [ ] Every normative claim has a current confirmed scope and a precise design reference.
- [ ] Major recommendations explain their rationale, assumptions and relevant alternatives.
- [ ] Examples are sufficient, jointly valid and classified accurately.
- [ ] Comparisons preserve their stated intent and disclose any behavioral change.
- [ ] Binding, ownership, effects, control and cleanup interactions are consistent throughout.
- [ ] CoD examples satisfy the 100-column maximum and every other confirmed style rule, apart from
  an explicitly identified style violation being taught.
- [ ] Coverage follows the important programming decisions and supports a coherent reading order.
- [ ] Terminology, links and the distinction between rules and conditional recommendations agree.
- [ ] Open design questions are linked to their issues, and dependent guidance stays within the specification's scope.
- [ ] No implementation-status commentary or temporary implementation workaround defines an idiom.

Semantic accuracy, valid authority, correct examples and canonical style are mandatory. The central
measure of explanatory quality is whether readers can make and justify a choice in their own code.
