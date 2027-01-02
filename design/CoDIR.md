# What the CoD IR must preserve

[v0.10.0 design plan](https://github.com/e-wrks/cod-lang/issues/201) · [Production roadmap](ProductionCompilerRoadmap.md#first-production-milestone) · [Compiler engineering](https://github.com/e-wrks/cod/blob/main/design/README.md)

The [billing engine](ModuleWorlds.md#selecting-a-symbolic-procedure-family)
calls `behave @quote(shipment)`. The tariff author contributes a method.
A command selects a family for possible installation at startup.
The compiler must check all three operations and explain a failure at
the right declaration, even after a package has been reopened.

Organize the **CoD intermediate representation (CoD IR)** around the
semantic graph of a CoD program. Keep it thin. If a fact already belongs
to a resolved type, contract or operation, refer to that fact. The plan
needs no second instruction language or optimizer. The examples describe
what must survive. The [production compiler](https://github.com/e-wrks/cod/blob/main/design/CompilerState.md)
owns the concrete representation, algorithms and implementation evidence.

## Executable semantic reference

Suppose two tariffs quote the same price. Billing still needs to know
which method ran. A compiler that takes the first method it finds for
the spelling `@quote` can print the right total and attribute the charge
to the wrong tariff. To debug the call, compare the symbol, the family
available at the call and the selected method before comparing prices.

Start with the [billing vocabulary](ModuleWorlds.md#selecting-a-symbolic-procedure-family).
Follow the aliases through the receiving world. Under CoD v0.11.0,
[knowing the symbol](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Modules.md#stable-uuid-derivation)
alone grants no lexical access to its family. For
[`behave @quote(shipment)`](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/Calls.md#procedure-call-forms)
the active handler supplies the family. A comparison that starts with
the winning method already supplied misses that choice.

The [runnable tariff example](../ir/README.md) records methods 2, 3 and 2
for three charges of 10. A local installation changes the active handler
while the command's lexical call still reaches the carrier. This example
assumes one concrete signature and already authorized imports.

The published specification governs the answer. Investigate a disagreement
by tracing the same caller in the [production compiler](https://github.com/e-wrks/cod/blob/main/design/CoDIR.md).
The two implementations can use different representations. There is no
mechanically verified correspondence, automatic translation requirement
or dependency on the reference in the compiler build. Proofs here concern
the stated CoD¹ operations. [CoD² research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research)
has a separate scope.

### Coverage and order of work

**Cover the CoD¹ semantic graph with algebraic data types (ADTs) first.**
Use [`ir/`](../ir/) to make the distinctions and connections inspectable
across the [released language](https://github.com/e-wrks/cod-lang/blob/v0.11.0/spec/README.md).
Keep the Lean declarations close to idiomatic CoD. Follow a caller through
the data. Which facts can it express today? Which links still stop short?
Record partial coverage where a worked example assumes the answer.

For instance, follow two spellings of Parcel from their source revisions
through [selection and publication](#two-paths-to-keep) to one effective
definition. Trace the bound types and owners into a method's signature,
the call's operands, effects and result destinations, and the cleanup on
each departure. Follow the selected interpretation into
[execution preparation](#from-module-worlds-to-execution).
These connections can expose a missing distinction long before the whole
path runs. Reuse the resolved facts. Leave layout and traversal choices
to production.

**Let the production compiler set the pace for semantics and proofs.**
Just before work on a consumer, implement the relevant operations in the
reference and check a claim that helps the developer choose or debug the
implementation. For a diagnostic writer, a failed second write can skip
the flush while cleanup must still restore the previous binding. The two
[selected findings](ProductionFileIO.md#compiler-diagnostics-through-logging)
must remain available to the caller. The ADTs should distinguish the read
that owns them from the shorter delivery session. Showing those owners in
the data and establishing what happens on failure are separate results.

## From a spelling to a checked operation

Build production CoD IR from the [shared concrete syntax tree](ProductionCompilerRoadmap.md#from-concrete-syntax-to-cod-ir).
Read each expression through its [grammatical role](ProductionCompilerRoadmap.md#one-tree-with-two-ways-to-read-it).
Keep the written chain and explicit parentheses intact in the CST. Record
the grouped operations in IR under the body's [defining vocabulary](../spec/Source.md#user-defined-infix-fixity).
When an [import adds an interpretation](ModuleWorlds.md#importing-a-helper-can-change-its-calls),
keep the receiving world's resolutions on its own semantic graph.

**The definitions being formed are already part of the module world's CoD IR.**
Enter identities and available signatures there, then connect the bodies
as checking proceeds. Lookup indexes and temporary work lists can refer to
that graph. Maintaining another complete definition graph would make every
[merged contribution](#when-a-definition-changes) a synchronization problem.

For a written result annotation, distinguish a target still awaiting lookup
from a failed lookup with a located finding. Both differ from a declaration
that legitimately omits the annotation. A `ptr` can represent an optional
link, but null alone cannot communicate all three states. Preserve the
finding and its source location as the compiler constructs a partial graph.
Continue where the grammar allows. Never publish an erroneous tree as a
completed definition.

In a completed [module world](ModuleWorlds.md#module-world-inventory),
resolve required relationships to required local `ref` edges. The target
can itself be a sum. For example, a type occurrence can reach a concrete
declaration, an applied family with its ordered arguments, or a bound
type parameter. A generic comparison can identify the exact required
operation and its binder before any concrete implementation is chosen.
The later substitution has a defined job. It cannot look up the spelling
again in the caller. Likewise, a checked [dynamic dispatch](#from-module-worlds-to-execution)
can identify the family, alternatives and required runtime evidence. The
choice of a method at execution leaves no unresolved name in the graph.

Carry the checked parameter modes, owners, access, evaluation order,
result destinations, effects and cleanup obligations with the operations
that use them. Preserve source revisions, byte spans, bindings and lexical
scopes through lowering. A failure in a renamed call needs both spellings
and the canonical origin. Stepping through a deferred call also needs its
registration site and execution scope. [Diagnostics](../spec/Modules.md#method-identities-in-error-reports)
and [debugger support](../README.md#toolchain-distribution-and-editor-integrations)
need this evidence even when execution uses a direct call.
For a forwarded `here` callback preserve the defining activation. Two
recursive calls can have the same span and different live variables.
After backing growth, locate a captured place against its owner's
current base.

## Share semantic callable signatures

In CoD v0.13.1, [`token(initial, following, "name")`](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#rune-predicates-and-lexemes)
tests the first Rune with `initial` and later Runes with `following`.
On `a1.` it accepts `a1` and leaves the dot. Using `initial` twice
would leave the digit too. The [bundled procedure](https://github.com/e-wrks/cod/blob/9c54efd4480e4c011b93bb621ec201243631d873/bundled/pcl/Parsing.cod#L224-L250)
has two named inputs, `head` and `tail`, with the same nested signature
`func(Rune) -> bool`. Each predicate takes one positional input by value.
Keep the two selections distinct even when a caller supplies the same
function value twice. The procedure uses the parsing context supplied
by `during` and signals rejection through `Parsing::@reject`. The
predicate returns a Boolean.

**Use one recursive semantic signature model.** Resolve the
[shared signature syntax](ProductionCompilerRoadmap.md#share-callable-signatures)
into the receiving module world's existing definition graph. Ordinary
`func` and `proc` declarations, synchronous `here` callbacks, action
invocations, knowhow operations, function types and functor types all
use the same representations for formal inputs, results, generic
parameters, owner relationships, requirements and effects. Follow
another signature whenever an input or result describes a callable.
Preserve observable labels, order, defaults, modes, access, presence
and dependencies at each level. A spelling alone cannot identify a
binder across nested scopes.

### What can each judgment solve?

Share matching, [binder correspondence and capture-avoiding substitution](../docs/Glossary.md#binders-and-equations),
owner constraints and compatibility checks. Identify the flexible
variables at each use. A single test asking whether two signatures
can be made equal would accept the wrong implementation below.

| Judgment | What the checker can establish |
| --- | --- |
| [Generic instantiation](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#declaration-and-call-clauses) | Supply or infer the declaration's open arguments at this use. Two independent owner parameters can receive the same actual owner. |
| [Argument passability](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#passability-at-an-action-parameter) | For a qualified continuation, take its actual formal contract as the private witness. Check whether the freshly received producer result can supply it. Keep the witness fixed inside the implementation. |
| [Callable compatibility](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#public-binder-names-on-an-action-result) | Establish correspondence by role under the promised interface. Keep promised roles rigid. Check the supplied callable's inputs, result dependencies, authority and effects under that correspondence. |
| [Implementation checking](ParameterUnification.md#a-comparison-with-independent-owners) | Fix the required head and keep its operation's independent roles arbitrary. Solve for the implementation's permitted parameters so it serves every admitted call. |
| [Overload resolution](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#overload-resolution) | Check each candidate with its own open parameters against the call facts. Rank applicable declarations under the call form's rules. A desired result cannot break a tie. |

For `cross_cmp`, let the required inputs come from X and Y. A private
implementation can declare T before S and take its inputs from S and T.
Their uses establish S ↔ X and T ↔ Y. Preserve the public positions and
labels through that permutation. An implementation taking both inputs
from S would also need X = Y. One successful call on a shared store
leaves the split-store call unanswered. This is a
[counterexample for proof research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research).

### Which signature owns the promise?

Follow the [two operations in CoD v0.13.1](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Monad.md#invocation-contracts-under-composition).
Preserve the [declared operation family and its evidence](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Monad.md#capabilities-for-composition)
through both calls.

* In `Monad::(>>=)`, M belongs to the head. Each use of the operation
  has its own A and B. In `∃[arg P, A -> P] action k:[P -> B]` the
  qualification scopes P to the continuation. Its operand supplies P.
  The caller cannot choose P with `where`. The first arrow requires
  passability. The second belongs to k's invocation. In
  [`(read >>= score) >>= scale`](ActionReceiverConstraints.md#can-one-monad-handle-a-view-and-a-value-in-the-same-chain),
  score borrows a fresh `Hit[G]` through `view const Hit[G]`. Scale
  receives independent `UInt64` bits. A single `Monad[M]` must support
  both. Fixing one input mode for the implementation loses a handoff.
* In `Alternative::(<|>)`, two ready readers can lend readonly T from
  L and R. [Collect their published bounds](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#collecting-producer-bounds)
  into S. With exact L and R the bound is `(L,R)` in either order.
  In `[const owner N within S] ref const T in N` the bound is established
  outside N. Open N afresh on each success. Choosing L once cannot
  constrain the next invocation. Equal bounds on separate result
  binders establish no equality between the returned owners.

Fix the receiver placement G at construction. Give each invocation
fresh actuals for its own binders. Retain the cap and checked departures
`X | Y` of these operations. Check every action storage and rebind
against the promised invocation contract, actual owner, access, lifetime and
[capability contract](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#capability-contracts-for-actions).
Preserve the distinction between a function value and a receiver-bound
functor value, the permissions of `func` and `proc`, and the supplier
activation and control destinations of [`here`](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access).
Matching effects alone cannot establish any of these distinctions.

### Follow a checked call in its world

Recreate local links from authorized descriptions and defining keys in
each receiving world. Follow [both interpretations of an imported helper](ModuleWorlds.md#importing-a-helper-can-change-its-calls).
Keep the substitution, required operation or established selection,
evidence, interpretation and delivery obligations reachable from the
checked call. Retain operand order and the result, failure and cleanup
destinations. A lookup index can point into this graph. Copying a local
link into another world or maintaining a second set of definitions
breaks the connection to the effective definition.

Build on the CoD¹ [`Signature` and its uses](../ir/Graph.lean).
Ordered input links reach formals with nested function and `here`
signatures. Action and functor contracts carry an invocation signature.
[Follow the continuation](../ir/Coverage.md#which-signature-supplies-the-input)
from its private witness to the supplied action's formal. Relating that
formal to the pack stored in the private receiver remains open.
Keep [data coverage](#coverage-and-order-of-work), executable reference
behavior and [production verification](https://github.com/e-wrks/cod/blob/main/design/CoDIR.md#share-semantic-callable-signatures)
separate. Production can use a different physical representation and
migrate as compiler and pcl callers need it. No Lean build, proof or
upfront refactor gates [independent self-hosting](ProductionCompilerRoadmap.md#independent-self-hosting).

### First joint review of callable signatures

Start at the [production lexer](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/compiler/Lexer.cod#L158-L180).
After `@` it supplies `initial` and `following` to `rune_end`. Once a word
has started, it supplies `following` twice. In [pcl's `token`](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/bundled/pcl/Parsing.cod#L224-L250),
`head` tests the first Rune and the first two arguments of
`rune_end(tail, tail, …)` read the same holder.

Development mainline owns the production CoD IR architecture, including
matching, selection and execution preparation. Development side writes
the [engineering design](https://github.com/e-wrks/cod/blob/main/design/CoDIR.md#share-semantic-callable-signatures)
and leads the function type migration through syntax and formation.
Design coordinates review and acceptance. Review shared representations
and matching while alternatives are open. Follow the same call together.

1. In the [shared concrete syntax tree](ProductionCompilerRoadmap.md#share-callable-signatures),
   each of `head` and `tail` has its own `func(Rune) -> bool`. Preserve
   the outer name and the inner positional input at its written type.
   The selected function's parameter name belongs to its declaration.
2. Resolve both nested types in the receiving world's definition graph.
   Check each written argument against its own formal. Retain its site,
   formal link and selected function value, including the interpretation
   and method, even when both selections agree.
3. Follow each selection through forwarding and execution preparation.
   Preparation consumes the choice established by checking. A closed
   `RunePredicate` representation is valid when the resolved contract
   justifies it. Looking up a predicate again by spelling could change
   the choice.

Use the [Spelling comparison](../ir/Coverage.md#which-predicate-gets-the-first-rune)
alongside the lexer. The [fixture predicates](https://github.com/e-wrks/cod/blob/d35568220ac843b428dbf3ef2c06b592f443d9a9/workloads/predicates/Spelling.cod#L10-L24)
accept only 界 and 🚀 respectively. On `!界🚀🚀界` over [1, 15), expect
exclusive byte offsets 12 for `initial, following`, 1 for
`following, initial` and 4 for `initial, initial`. The last result
alone cannot reveal a lost formal link. Inspect both links as well.

### Second joint review of callable signatures

Which diagnostic reaches the writer? In
[`report_findings`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/Project.cod#L100-L110),
`reports.visit()` lends each diagnostic to a synchronous body. The
body keeps a finding in the project and renders it before the visit
continues. Follow the [same signature model](#share-semantic-callable-signatures)
through the ordinary calls and the `here` handoff. CoD v0.13.1 governs
[bundle order and borrowing](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/libraries/Parser.md#parser-library-api),
[direct lexical access](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Calls.md#direct-lexical-access)
and [owner authority](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Storage.md#owner-qualified-construction).

| Call | Which owner supplies the loan? | What must survive? |
| --- | --- | --- |
| [`collect_issue`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/bundled/pcl/DiagnosticBundles.cod#L24-L28) | The run supplies `owner P`. | The method can allocate a view entry in P. Its `ref issue:const Diagnostic in P` still gives readonly access to that target. |
| [`visit` calling `observe`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/bundled/pcl/DiagnosticBundles.cod#L137-L152) | The same written input refers to the enclosing visitor's `const owner P`. | Lend the selected target in the live run. The loan grants no allocation in P. |
| [`keep_finding`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/Project.cod#L295-L310) | The session and error use run P. The project supplies S for the [retained result](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/bundled/pcl/DiagnosticStorage.cod#L97-L109) via `where [S -> N]`. | Use the original issue to match the registration. Keep the copy, both lists and their bytes in S. |
| [`render_finding`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/Project.cod#L329-L339) calling [`render_diagnostic`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/bundled/pcl/Diagnostics.cod#L212-L225) | Project S supplies both the renderer's P for the copy and its S for the client's source and line starts. Writer M supplies O. | Bind each role at this call. Matching P by spelling would send the renderer back to the parse run. |

Each call to `observe` enters the double-brace body supplied by this
activation of `report_findings`. Keep its live `session`, `reached`,
`client` and `messages`. Each invocation has its own local return and
cleanup. Only normal completion lets `visit` advance to the next entry.
Share the representation of formal inputs. Give each input its own
position, label and link to the enclosing binder. In particular,
`observe` names the callback, `issue` names its formal and `error`
binds the loan in the supplied body.

**Compare three observations.** These are also
[counterexamples for CoD²](ProductionCompilerRoadmap.md#counterexamples-for-proof-research).

1. Register two distinct issues at one offset, with only one tied to
   a denied access. Visit both, newest first. A terminal failure at
   that offset precedes both registrations. Even equal contents
   must leave the declaration note with the registered target.
   [`reported`](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/Project.cod#L237-L257)
   checks [reference identity](https://github.com/e-wrks/cod-lang/blob/v0.13.1/spec/Source.md#reference-identity)
   while both selections belong to P.
2. After retiring the run, follow the retained findings in order.
   Check every expected item, custom message and byte against values
   recorded before retirement. [Render from the document](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/Project.cod#L436-L450)
   using the client's indexed revision for the excerpt, even when
   the note names another file.
3. In a separate live visit, let the middle issue's `unexpected_past`
   exceed the source size. The current finding is already linked.
   The builder keeps earlier output and the current filename and colon.
   Rendering returns false before writing the position. Skip the excerpt
   and note. The callback's `assert rendered` fails and the next
   entry is never visited. A successfully rendered syntax error can
   still give the reader a normal negative result.

**Review in steps.** Development mainline owns production CoD IR and
continues the line lookup. Development side drafts the
[engineering design](https://github.com/e-wrks/cod/blob/bc91a42888e8341651324858228b1a38e0dc8d03/design/CoDIR.md#follow-a-diagnostic-through-a-visitor)
first and coordinates shared changes with mainline. Design
reviews the alternatives and accepts each step. Proofing works just
ahead of the relevant step from [the live visit](../ir/Core.md#the-live-visit).
Distinguish the bounded visitor and its supplied outcomes, actual
rendering and the complete [self-hosting build](ProductionCompilerRoadmap.md#independent-self-hosting).
Record reference behavior separately. Neither proofs nor a general
refactor are prerequisites. Reuse the [recovery review](https://github.com/e-wrks/cod/pull/1456)
for required producer results, nullable recovery and rejection.

The second review kept invocation to zero or one input while preserving
ordered formal lists. [Admission](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/formation/Methods.cod#L434-L440)
and [copying](https://github.com/e-wrks/cod/blob/af9a3b1f595a9b9f8b11405df53cdd1a8d6bfe46/compiler/formation/Methods.cod#L232-L243)
had to advance together for the [next two callers](#third-joint-review-of-callable-signatures).
Return to [bind and choice](#which-signature-owns-the-promise)
and [independent owners](#what-can-each-judgment-solve) as callers
need those judgments.

### Third joint review of callable signatures

Who may select `identify`? The [parent interface][parent-entry] selects
it from `./Leaf.cod` and publishes it as `signature_id`. An [ordinary
client][private-client] first loads the interface through `./grammar`.
Its own direct selection from the leaf must still fail. The alias preserves
the defining identity. Permission to see the private name belongs to the
particular selection under [CoD v0.14.0 public selectors][selectors].

In [`Revision.parse_source`][supplies] both `here` bodies use single braces.
Trace each operand in written order to its selected formal and then
to the corresponding local slot of the supplied body. Share
[argument binding][arguments] and preparation with ordinary calls where
the rules agree.

| Invocation | What the supplied body receives |
| --- | --- |
| [`form` calls `from_file(scope, select)`][outer-call] | `dest` borrows the writable `Bindings` in W. `request` borrows the writable `Request` in N. Preserve each role's allocation grant. |
| [`deliver` calls `found(entries, answer.parent, origin)`][inner-call] | Keep the readonly `Bindings` and `FileOrigin` targets in D distinct. Save the current answer's Boolean between them. |

Choosing by type alone can substitute `entries` for `dest`. Both D loans
share an owner, but only `origin` supplies the package and path. The inner
group reads `dest` and `request` from the current outer invocation in the
supplying `parse_source` activation. A second activation at the same site
cannot supply those slots. Preserve [supplier-directed control][lexical] and
cleanup through both groups. Normal [void fallthrough][void-tail] resumes
the invoker. Neither group introduces a separate return or cleanup scope.

Review delivery in steps under [the third review decision][review-three].

1. Start with a void group that falls through. Check the ordered
   correspondence, then observe the values and loan targets in the body.
2. Enter the nested group. After matching the request site, advance
   `pending.current` exactly once before invoking `found`. A
   `FailedProvider` consumes its answer and skips `found`. An `Available`
   answer for an unresolved request enters `found` and skips
   [`select_group`][select-group]. In each case the next request must
   still get its own answer.
3. For a resolved request, follow the outer slots, current bit and
   selected origin through to [lookup][private-lookup]. [Discovery][discovery-bit]
   computes the bit from the relative path, package and selecting file.
   Put a parent selection before an ordinary one and then reverse them.
   Reading the next answer's bit can deny the parent or admit the
   ordinary client.
   Check both outcomes against the two callers above.

[Ordered signature formation][ordered-inputs] and [copying a complete
method type][copy-review] establish which inputs survive publication.
The [seed-built reader observations][seed-observations] show which calls
the source makes. Record production checking, execution of the emitted
calls and the [independent build](ProductionCompilerRoadmap.md#independent-self-hosting)
separately.

The [CoD¹ delivery example](../ir/Coverage.md#which-answer-reaches-the-nested-body)
takes selected signatures, live supplies, owner substitutions, answers and
unresolved flags as inputs. It stops before the origin projections and
private lookup. The [lookup example](../ir/Coverage.md#does-the-public-name-grant-direct-access-to-the-leaf)
continues with normalized paths and provider tables. It checks the
parent permission and the earlier public binding that survives the
direct miss.

Development mainline owns production CoD IR. Development side drafts the
[engineering design][engineering-three] first and coordinates changes with
mainline. Design reviews and accepts each step. Proofing works just ahead
of the corresponding production work. Independent self-hosting comes first
and requires no general refactor, Lean build or proof.

[parent-entry]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/workloads/projects/graph/grammar/signatures/__modu__.cod#L4-L5
[private-client]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/workloads/projects/graph/Private.cod#L1-L2
[selectors]: https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Modules.md#public-selectors
[supplies]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Revision.cod#L217-L226
[arguments]: https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#argument-binding-and-defaults
[outer-call]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Formation.cod#L8436-L8446
[inner-call]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Discovery.cod#L411-L437
[lexical]: https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Calls.md#direct-lexical-access
[void-tail]: https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/ResultsAndCleanup.md#normal-tails-in-a-void-context
[review-three]: https://github.com/e-wrks/cod-lang/issues/201#issuecomment-8308203632
[select-group]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Formation.cod#L3180-L3188
[private-lookup]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Formation.cod#L2809-L2824
[ordered-inputs]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/design/CoDIR.md#keep-every-input-of-a-synchronous-body
[copy-review]: https://github.com/e-wrks/cod/pull/1497#pullrequestreview-6590335278
[discovery-bit]: https://github.com/e-wrks/cod/blob/05df93178665dca0ba018fe148725a530e8a8907/compiler/Discovery.cod#L376-L384
[seed-observations]: https://github.com/e-wrks/cod/blob/97112834739649e7765762ead80da180cf7faa93/design/CoDIR.md#compare-successive-permissions
[engineering-three]: https://github.com/e-wrks/cod/blob/97112834739649e7765762ead80da180cf7faa93/design/CoDIR.md#follow-the-ordered-inputs-through-delivery

### Fourth joint review of callable signatures

In [`Reported.cod`][reported-alias], why can `out <+> input` stand on
its own before `emit(out)`? The two selections of `<+>` reach one
transfer family. Its alias keeps the [defining fixity][alias-fixity].
Now give [`Combine`][combine-example] the same right-associative rank of
100 and select its ordinary `<+>` instead. The operands group the same
way. The ordinary family cannot make this standalone expression a
transfer. Substituting `blocked` for `transfers` makes the opposite
mistake. It can reject the genuine alias even when lookup succeeded.

[`Revision.parse_source`][group-supplies] supplies three full bodies to
[`group_chain`][group-chain]. Two have exactly the signature
`(first:ByteOffset, past:ByteOffset) -> bool`. A signature can tell us
whether a body fits. Only the [argument binding][arguments] tells us
**which body to invoke**.

| Supplied body | Where its answer matters |
| --- | --- |
| `transfers` | [`complete`][complete-chain] asks whether the selected family for this spelling is the transfer family. |
| `blocked` | [`operator_row`][row-and-operand] asks whether a failed request explains an absent spelling. A successful infix lookup skips the call. `visible_operand` can forward the same body to `operator_row`. |
| `selected` | For an explicit free bracket operator such as [`([])(table, id)`][bracket-call], `visible_operand` lends the actual spelling by readonly `ref` to a `ByteSpan` in N. A hit skips `blocked`. A miss passes the two offsets to `blocked`. |

Follow each actual in written order to its formal and then to the
corresponding local slot, as in the [third review][review-three].
Read `first` and then `past` once each. Reversing them still passes two
`ByteOffset` values but loses the half-open range. Follow each body through
forwarding to the particular supplying activation. All three read
the live scope and source. Only `blocked` also needs the failed requests.
Under [CoD v0.14.0 direct lexical access][lexical], each `{{ ... }}`
invocation owns its return and cleanup. Deliver its Boolean to that
invocation's caller, then continue there.

Check the [fourth review decision][review-four] in stages.

1. Check both bindings and their relays. At execution observe the
   selected body, its arguments, the returned Boolean and the calls
   skipped. The same final diagnostic can hide an extra invocation.
2. In [`RelayPoint.cod`][relay-point], [right association][infix-tie]
   gives `out <+> (middle <- input)` followed by a separate return.
   The alias occupies bytes [176,179) and the written transfer [187,189).
   Check the [grouped expression][relay-tree] as well as the answer for
   the outer operator. The ordinary family at the same rank fails the
   transfer check. In `Reported.cod`, check [the binary statement and
   following call][reported-tree] with the alias at [223,226).
3. In `a ⊗ b ⊕ c`, let a [failed provider][failed-request] account for
   an absent `⊗`. A [positive answer][failed-spelling] suppresses the
   secondary report without supplying a rank. Keep the dependency
   error and check `⊕` independently even though the chain can no
   longer group. Now select a real `⊗` family without a fixity.
   Both uses need a report at the
   [complete token span][alias-fixity]. Restoring the first fixity
   skips `blocked` for `⊗` and leaves the second operator error.

Development side drafts the [engineering design][engineering-four] first.
Development mainline owns production CoD IR and implements each step as
the compiler needs it. Design coordinates acceptance. Proofing works just
ahead of the relevant changes. Distinguish seed-built reader observations,
CoD¹ reference behavior under stated assumptions, production checking,
emitted execution and the independent build. The [readonly void
relay][void-relay] exercises a different caller. The third review's nested
single-brace groups and independent self-hosting retain priority. This
review adds no general refactor, Lean or proof prerequisite.

[review-four]: https://github.com/e-wrks/cod-lang/issues/201#issuecomment-8311248713
[group-supplies]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/compiler/Revision.cod#L232-L243
[group-chain]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/compiler/Grouping.cod#L694-L765
[complete-chain]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/compiler/Grouping.cod#L618-L692
[row-and-operand]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/compiler/Grouping.cod#L559-L594
[failed-request]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/compiler/Revision.cod#L184-L210
[failed-spelling]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/compiler/Formation.cod#L1442-L1456
[bracket-call]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/workloads/projects/vector/Client.cod#L4-L8
[reported-alias]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/workloads/projects/prepare.sh#L245-L267
[relay-point]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/workloads/projects/prepare.sh#L181-L196
[combine-example]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/workloads/projects/types/Combine.cod#L1-L6
[relay-tree]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/workloads/projects/Read.cod#L3689-L3700
[reported-tree]: https://github.com/e-wrks/cod/blob/e9c1d1d8f68168407c02d425589ab17b9c129a7a/workloads/projects/Read.cod#L3718-L3721
[alias-fixity]: https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Modules.md#selecting-user-defined-infix-operators
[infix-tie]: https://github.com/e-wrks/cod-lang/blob/v0.14.0/spec/Source.md#user-defined-infix-fixity
[void-relay]: https://github.com/e-wrks/cod/pull/1511#pullrequestreview-6591004266
[engineering-four]: https://github.com/e-wrks/cod/blob/4a774b27201746b877afccccf06dd69083f3104c/design/CoDIR.md#follow-the-two-boolean-callbacks

## One identity, one effective definition

The compiler can express its own distinctions with ordinary
[nominal brands of bits products](../spec/Storage.md#nominal-brands-of-bits-products).

```cod
using "uuid"
type PackageId =: UUID
type TypeId =: UUID
type SymbolId =: UUID
type FamilyId =: UUID
type MethodId =: UUID
```

A diagnostic routine taking a FamilyId must reject a SymbolId even
though both use two words. An author can edit the fields of a writable
TypeId. Keep the defining ID fixed once established and give readers
readonly access. A brand alone proves neither immutability nor authenticity.

Each receiving module has its [own region](https://github.com/e-wrks/cod/blob/main/design/CompilerState.md#one-region-per-module-world).
Two aliases of one nominal type lead to one local identity with one
TypeId. Its required definition has **one** of two forms. For an applied
type retain its family and ordered canonical arguments, including modes.

| Form | Meaning |
| --- | --- |
| `ElaboratedType` | The complete definition under this interpretation, connected within this region. |
| `VerbatimType` | The exact definition used unchanged, located by a checked package reference and module path. The enclosing identity already supplies the TypeId. |

The [reference graph](../ir/Graph.lean#L63-L82) distinguishes definition
forms and link roles. A role alone cannot establish which world owns an
index. Enforce [confinement](ModuleWorlds.md#local-references-during-formation)
at the operation that resolves a link. When importing a checked description,
establish local links for every referenced type, family, method and nested
field. A direct path may locate a checked interpretation. It never transports
a local index. This requirement also applies to the seed translator's own
representation, independently of the Lean reference.

Both choices are resolved. A verbatim definition can be reached without
a stored edge between regions. A reader can follow a validated path
under the target region's own borrow. Neither access to that region nor
the choice of storage can influence overload resolution. Use the same
distinction for a family where its available methods can change.
An `ElaboratedFamily` carries the complete effective family. A
`VerbatimFamily` locates the unchanged one. A helper can still call a
predecessor through [`default`](ModuleWorlds.md#imported-method-overrides).
Keep that selected predecessor distinct from the latest interpretation
of the same FamilyId.

For a [symbolic procedure](ModuleWorlds.md#selecting-a-symbolic-procedure-family)
keep three type-level objects distinct.

| Object | What the caller needs |
| --- | --- |
| Symbol S | SymbolId and the declared contract, including type references, modes and shared owner constraints. No elaborated/verbatim split. |
| Named lexical family F | FamilyId derived from S, a reference to the naming symbol and the family definition for this interpretation. |
| Contributed method | MethodId, membership in F, signature and body with its established interpretation and provenance. |

The vocabulary declares S and an empty F. A provider imports F and adds
its first method. The engine selecting only S can invoke an active
handler without acquiring that method. Walking from S to a global table
of methods would silently give the engine the provider's lexical family.

## Two paths to keep

Let A define a type, B extend and publish it, C re-export B's public
selection, and D use C unchanged. D's local identity keeps the type
UUID established in A. Preserve both facts below.

* The **access path** through C proves what D may use. Keep each relevant
  selection, alias, permission and dependency, including B's authority to
  extend A. [Publication alone](ModuleWorlds.md#publication-only-re-export)
  gives C no local grant. If C withdraws its export, D loses the route
  even if the same bytes are still reachable in B.
* The **direct path** for D's verbatim definition ends at B. Stopping
  at A would lose the extension. Following C at every use would repeat
  work and could loop on forwarding paths. Require one established
  meaning at the target. If a path and identity cannot distinguish the
  required interpretation, elaborate it. A forwarding cycle alone
  supplies no definition.

These declarations illustrate the distinction for a nominal type.
`ModulePath` stands for a resolved package-relative path and
`TypeContents` for the complete type information.

```cod
data PackageRef = SamePackage {} | NamedPackage { id:PackageId }
data TypeIdentity { const id:const TypeId, const ref definition:const TypeDefinition }
data TypeDefinition
  = ElaboratedType { ref contents:const TypeContents }
  | VerbatimType { package:PackageRef, modu_path:ModulePath }
```

Write `SamePackage` whenever the target belongs to the package containing
**this reference**. Use `NamedPackage` only for another package. A scan
can then recognize every same-package reference without comparing UUIDs.
The enclosing package supplies the real ID for comparison and validation.
No UUID value is reserved.
Use the actual package UUID in any defining key. A module path locates
content within the selected package. A module has [no identity](../spec/Modules.md#declaration-identities).

Suppose B and C belong to package P and D belongs to Q. C records
`SamePackage` for B. D must name P for that same destination. Copying
the tag verbatim could pick Q's unrelated file with the same path.
When copying a record into another package, resolve each relative
reference in its original context before expressing it in the new one.
A target in Q can then become `SamePackage`. Merely reading C from D
leaves C in P. Keep the original access evidence in either case.
Two stable branches at one commit are still [different packages](../spec/Modules.md#git-package-identity-and-local-worktree-dependencies).

Reverse the situation. D in Q selects through C in P, which re-exports
B in Q. The direct path uses `SamePackage` while the access path still
depends on P. Scanning only verbatim destinations would miss that
dependency. The marker says where a target lives, never what a client
may skip checking.

[Replacing the dictionary](CodProjectStructureAndPkgMgmt.md#one-dictionary-for-billing-and-reports) can keep Billing's source, the `containers` entry and a written `dict` selection unchanged while redirecting the definition to a different package. Revalidate the access route and the direct target against the resolved build. A cached path into the displaced package cannot justify reuse. A re-export of builtin `Iterable` can keep the same target even when the library granting access changes.

## When a definition changes

Start with conservative **copy-on-write**. Permit verbatim reuse only
when the entire required meaning agrees. Once any contribution changes
it, elaborate the complete receiving definition. Never consult a base
definition and a list of local patches at the call. The supplying
definition remains unchanged. Connect the new definition to the
receiving world's identity records. A dependency with unchanged
meaning can itself have a verbatim definition.

1. Select both [parcel adapters](ModuleWorlds.md#combining-the-same-type-through-two-selections)
   with `using`. Their parent lists differ. Combine them in the receiving
   world under one Parcel identity. Handling first gives 130 through
   both aliases. Peak first gives 200 through both. Preserve the
   original ancestry needed to check [disjoint constraints](ModuleWorlds.md#shared-disjoint-information-per-module-world).
2. Propagate the need to elaborate upwards through each definition whose
   meaning depends on a changed fact. Reconsider inherited choices,
   derived brand behavior, affected helper calls and transitive family
   requirements. A new overload can change a caller's required bindings
   even when that call still reaches the same method. If independence
   is uncertain, elaborate again under the required interpretation.
3. Stop at an unchanged identity-only dependency or a use whose
   interpretation is fixed independently. The [private policy](ModuleWorlds.md#global-registration-anti-pattern)
   still quotes 130 while the client's own Parcel quotes 100. Copying
   the policy into a new region cannot rebind its private call. A
   different alias or access grant alone need not change a definition.
4. For mutually dependent definitions, account for the affected group
   together. Establish identities and independently available signatures
   first. A change in a recursive helper must reach every dependent
   caller, including one already visited. Finish the required local
   connections and recheck obligations before publication. Circular
   evidence cannot establish its own missing premise.

## From module worlds to execution

The **fused world** retains the interpretations needed by one selected
program. CoD prepares the methods, startup order, method dispatch paths
and remaining runtime checks. The **TLS world** supplies the typed
bindings active at a particular execution point. Neither the act of
fusion nor reopening a package installs a handler.

Trace the [imported helper](ModuleWorlds.md#importing-a-helper-can-change-its-calls)
through both stages. Each module world establishes the required calls
inside `direct`, including any changed dependencies. The builder of the
fused world can explicitly read the two checked targets and connect them
to their uses. It may share code where that preserves both outcomes.
Looking up the source declaration alone would lose the receiving
interpretation. Selecting the richer family globally would corrupt the
source-preserving call.

* **Startup.** [Mutually recursive declarations](ModuleWorlds.md#declaration-only-cycles)
  can succeed with no executable startup dependency. For executable
  code, establish the [entry defaults](AheadOfTimeExecutionPreparation.md#entry-procedure-family-defaults)
  against fresh TLS before initialization. Adding a method that needs
  an unavailable binding can prevent activation. Supplying it later
  does not retry that step.
* **Readiness.** Include each dependency prefix once and preserve each
  module's ordered [`postpon` blocks](ModuleWorlds.md#ordered-top-level-postpon-suffixes),
  including the entry's. If A1 supplies B1 and B1 supplies A2, the
  order A1, B1, A2 can work. Combining A1 and A2 into one indivisible
  block makes that dependency impossible. Check the actual binding
  reaching each read, including every continuing [catch path](ModuleWorlds.md#recovering-a-module-initializer).
  Run the entry body last. Drain module defers in reverse registration order.
* **Calls.** With a selected lexical family, `@quote(x)` calls that
  family. `effect proc @quote` captures its [outstanding requirements](SymbolicDynamicScope.md#family-wide-effect-requirements-before-20).
  Subtract definite installations at each use before taking the union
  over methods and paths, including transitive calls and cleanup.
  If it captures a bits rate of 10 and the current rate is 20,
  `perform @quote(x)` replays 10 and `behave @quote(x)` uses 20.
  Capturing a reference preserves its actual target and access. Restore
  hidden bindings on all exits. A local body installation uses a fresh
  anonymous family. The lexical family stays intact. A [worker launched
  by `go`](../spec/Concurrency.md#launch-and-completion) starts with
  fresh TLS. The symbol keeps its identity.
* **Overload resolution.** For a call such as
  [`desk.quote(parcel)`](DomainLanguageDesign.md#how-receiver-dispatch-works),
  keep the checked family interpretation and the facts that determine
  the winner. If the compiler proves that the desk is a ShippingDesk
  and the parcel is a Crate, **method selection** can settle the call
  at compile time. If only the desk is known, **method dispatch** may
  still be needed at runtime. Preserve the alternatives and the concrete
  type evidence of the prepared parcel. A Letter still costs 2 and a
  Crate 15. Both paths obey the [same rules](../spec/Calls.md#overload-resolution)
  and preserve operand effects and failure.
* **Handler family.** For `behave @quote(shipment)` the active binding
  supplies the handler family. Knowing the symbol alone establishes
  neither that family nor a particular method.
* **Native implementations.** A general body and a specialization of
  one method share the same `MethodId`. Choosing between them cannot
  change the winner of overload resolution.
* **Local choices.** Within one method, two polymorphic fields
  may each need a different [micro-dispatch](AheadOfTimeExecutionPreparation.md#local-micro-dispatch-points)
  for access. Prepare each choice with its own evidence and let it rejoin
  the common body. A conversion depending on both fields needs joint
  evidence. Independent choices need no product of whole-method versions.

CoD settles the program's meaning through the fused world. Lower the
prepared operations to [LLVM](ProductionCompilerRoadmap.md#two-commands-from-the-first-milestone)
and leave physical linking to the native toolchain. Preserve distinct
interpretations even when two bodies have the same declaration UUID.
Neither the fused world nor a native linkage requires an ordinary DCG
edge between module regions.

## What can survive a compilation

Treat completed CoD IR as the candidate reusable semantic content of a
[managed package](ProductionCompilerRoadmap.md#package-cache) after
self-hosting. A [nested image](NestedRegions.md) can hold an immutable
module region. Retain the evidence for its inputs, publications, paths,
compatibility and source locations. Keep syntax that is itself a semantic
input, such as a quoted [`CodeBlock`](../spec/Modules.md#compile-time-selection-of-ordinary-statements).
The concrete syntax tree can outlive parsing while a consumer needs it.
The proposal requires no second complete cached tree for every module.

An editor can reserve fields on a CST occurrence for the
[containing module's display](ModuleWorlds.md#what-the-editor-shows-in-base). Prefer a `ptr` to an
optional display record in the same CST region and `ref` for required links
within a completed record. Populate it with detached facts or declaration
locations tied to their source revisions. Never store a module world's local
IR pointers or indices there. The checker must work identically with every
display field empty.

Keep the original data alive and stable for earlier readers. Check the
document revision and analysis version before making a replacement visible.
Withhold stale results even when their storage is still live. A [reuse manager](../docs/Glossary.md#spare-and-destructive-reuse)
can recycle storage only after its last use. Reusing a slot establishes
nothing about the validity of the next result.

Keep each source revision through its last use. Keep live TLS,
parse scratch, LLVM handles and session diagnostics outside the image.
Changing the selection through C invalidates D's dependent result.
Reporting the error in D must leave B's shared image untouched. Rebuild
active and manually selected packages from source. Keep whole-package
regeneration initially. Measure the cost of a change through a large
recursive group before considering narrower reuse.

## Checking that the meaning survives

For [CoD² proof research](ProductionCompilerRoadmap.md#counterexamples-for-proof-research),
consider two ways to reuse the tariff. Following only the direct path
can accept a withdrawn export. Caching only the previously chosen
method can admit an installation missing a newly required binding.
Both mistakes can leave today's price unchanged. The claim to check
is that reuse preserves the permission and all incoming obligations.

At the shipping desk, compare a direct call for a proven Crate with
dispatch on the same Crate through the Parcel view. Check the method
identity as well as the price. Even two methods that return the same
price can have different effects. In `desk.quote(load())`, a failing
`load()` must retain its earlier effects and enter neither method.
