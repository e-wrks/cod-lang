# Pure functions, knot-tying and tail calls: deferred research plan

Design revision 7 · 2026-12-14 · Purity, persistence and implicit TCO remain deferred research.


## Priority and scope

See [Current callable kinds and storage](../spec/Calls.md#callable-selection-and-storage).

Recursive calls are a required part of the current callable/runtime work, for functions and procedures. Recursion does not require a tail-call guarantee, and success at finite source inlining is not a substitute for recursion support.

The optional functional-programming direction combines const functions with persistent data structures. The proposed **implicit** tail-call optimization (TCO) starts with `pure` functions. The working language separately defines [explicit tail transfer](../spec/ResultsAndCleanup.md#explicit-tail-transfer) for ordinary callables. Its author chooses cleanup before entry and receives a bounded-stack guarantee for accepted transfers. [The parser workload](ParserCombinatorLibSupport.md#tail-transfer-between-productions) motivates this independent feature.

D-14’s ordinary binding and target qualifiers remain independent of purity checking. Ordinary recursion and explicit transfer can be implemented without a purity checker.

## Declaration surface

`pure f(...) -> T { ...; expression }` declares a const function with its final body expression as the result. Ordinary funcs and full-scope here invocations also admit final-expression results. A void procedure can finish naturally after executing its final item as a statement. A non-void procedure still needs a value return. Purity admission and tail-call optimization have their own criteria. This declaration spelling is recorded for future implementation; callable-type syntax, helper/callback admission and purity checking remain unimplemented.

Binding const, target readonly access (including reference traversal) and result qualifiers follow [D-14](RegionalOwnership.md#independent-binding-and-target-qualifiers). None alone establishes a pure callable. A readonly callable holder can still invoke a body with separately permitted effects; pure is a behavioral boundary across the whole invocation.

## Boundary of a const function

The intended observation interval is the outermost const-function invocation, from entry through its immediate return. Over that interval:

1. Pre-existing external state reachable through parameters, captures, field references, aliases or further dereferences is readonly.
2. Computation may use mutable local variables and allocate, initialize, edit and release private regions. Private state must not become an externally observable mutation of pre-existing state.
3. No dynamic effects, actor mailbox send/receive or other external effects are permitted. Admission of observations such as ambient clocks/randomness and native services must respect the same boundary.
4. The entire nested call tree, including callbacks and selected overloads, must preserve these conditions. Passing callables internally does not itself violate the contract.
5. Results retain the existing owner/access/lifetime obligations. Internal mutation does not authorize returning a reference into a destroyed private region, extending a captured owner or introducing regional copy/move.

Conceptually, the invocation maps an input-state snapshot to an immediate result while leaving pre-existing external state unchanged. “Snapshot” denotes this observation boundary, not a copied graph or a new runtime storage mechanism. A proof requires the input state to remain stable during the invocation; shared-memory/concurrent mutation needs a separately established stability contract.

This boundary permits ST-like private mutable construction. It does not require all local bindings to be const or every private object to be readonly. The checking mechanism must distinguish private mutable state from external readonly state throughout nested calls. Whether this uses explicit const callable types, contextual checking of ordinary helpers, or a bounded combination remains open.

## Immediate results and later observations

The initial discussion covers non-callable results: val results and ref/ptr results. A returned reference selects a target at the return point; it does not freeze that target. Later mutation and dereferencing occur outside this invocation's purity boundary. A fresh result may also become mutable afterward without retroactively violating the invocation's contract.

For example, a const selection operation can return a readonly view of one node in an input graph. The caller may subsequently modify that node through another permitted alias. That later read/write is a separate observation, not evidence that the earlier selection mutated its input.

Consequently, this plan does not authorize memoization by pointer identity, moving calls across input mutations, or permanent immutability assumptions. It does not define the purity of a later invocation of an escaped callable; returned callable results remain outside this first research scope. Internal callable use must still preserve the outer call boundary.

A persistent-data library can retain earlier logical versions by leaving their published nodes unchanged. This stronger library property is distinct from readonly access during one call. Sharing nodes across owners remains subject to the regional-reference contract; no cross-region sharing mechanism is chosen here.

## Private construction and escape

Private region construction serves useful algorithms without exposing their temporary updates. The Haskell ST analogy concerns encapsulation of state; it does not import Haskell's exact type syntax or compiler machinery. An output must use an already legal surviving owner/result path.

Two construction cases remain distinct:

- A newly created private region can be mutated internally and released, or returned through an authorized owning-result contract if that result form is included in a later scope.
- Allocating nodes in a caller-provided region can change pre-existing allocator state and observable occupancy. Such allocation does not automatically qualify as private construction merely because its new nodes were previously unreachable. Any exception or explicit output-construction capability needs a separate decision.

The immediate non-callable result discussion does not settle whole-region result syntax, freezing, publication or ownership transfer. Existing valid borrow/transfer rules continue to apply; no new escape channel is inferred.

## Knot-tying as a pure design goal

H-444 requires serious evaluation aimed at supporting Haskell-like knot-tying in future pure functions. The cost-based deferral of required-ref cycles in ordinary proc/func does not dismiss this goal. It also does not select a general lazy language or schedule purity implementation now.

Distinguish two research cases:

- **Finite cyclic construction:** a known set of objects whose required references close a cycle. Private allocation followed by checked edge initialization and publication may suffice without delayed evaluation. For example, two nodes with `a.next is b` and `b.next is a` need identities before their fields are complete, but need not read incomplete payloads.
- **Recursive computation tied to its result:** construction may depend on information produced by the same recursive computation. A representative goal is rebuilding a tree so every output leaf receives the minimum computed by that traversal. Fixed edge patching alone does not specify how such a dependency evaluates. Compare explicit construction/fixpoint forms, static scheduling or multiple passes, and bounded delayed evaluation; establish expressiveness, sharing and costs before choosing a mechanism. Productive unbounded structures and demand cycles are separate scope questions, not promised merely by supporting finite rings.

Haskell's recursive let bindings and non-strict semantics provide the reference behavior ([Haskell 2010 Report §§3.1/3.12](https://www.haskell.org/onlinereport/haskell2010/haskellch3.html)). CoD purity alone supplies neither property. A reserved target identity is not a readable value, and accepting an edge cycle is not permission to evaluate an uninitialized field.

The research must reconcile:

1. Recursive name scope, allowed demands, sharing/identity, and the boundary between productive construction and premature recursive reads. If evaluation is delayed, specify repeated demand, recursive demand, failures and retained storage; no thunk representation or runtime cycle detector is selected.
2. Whole-call external-state preservation and private mutation. A const owner cannot allocate; internal construction needs an admitted private owner. Caller-owned allocator mutation is not automatically private, and a result still needs a legal surviving owner. No implicit capture promotion, owner extension or region copy/move follows.
3. Completion and cleanup. An eagerly completed result must satisfy required-field guarantees before publication. A delayed result would need its own explicit contract for later computation, owner lifetime, failure and observations; the current immediate-return boundary cannot silently cover those later actions. Effects are not rolled back by grouping.
4. Relocatable regional edges, lexical owner/locator resolution and observable reference identity. Supporting knots must not force per-edge relocation work or a process-address-based persisted graph. Numeric fields, including planned fractions, retain their ordinary validity before being read.

Future evidence should include finite cycles with shared subgraphs, a recursive computation such as the tree-minimum example, invalid premature reads, a failure before publication, and a result whose owner survives legally. Compare allocation, retained memory and compilation/checking complexity against ordinary explicit construction. This is a proposed research checklist; exact guarantees, surface syntax, support for infinite structures and implementation remain pending-human. Any later decision that makes the goal materially impossible needs the conflict review already required by H-348; an eager ordinary-call path today is not such a conflict.

## TCO and the callable ABI

Plan to reuse the implementation of `effect return` for eligible implicit calls. The additional work for `pure` is to identify tail positions and prove that the transfer preserves the ordinary meaning of the source. This plan introduces no new syntax for `pure` and gives an unmarked call no new space guarantee today.

Consider a pure traversal that passes the remaining input and a bits accumulator to its next step. If the input owner survives, the accumulator has been prepared and the caller has no outstanding work, the next step can take the original result destination. Check two independent obligations.

1. **Can the activation retire?** Reuse the explicit transfer checks for the selected target, prepared operands, surviving owners, callable dependencies and result destination. Include compiler-generated adapters and failure propagation in the bounded-stack proof.
2. **Would earlier cleanup be observable?** Preserve ordinary evaluation, return conversions, handlers, cleanup order, resource failures and result inspection. For example, if a deferred entry can replace a prepared result of 7 with 8, it must still observe 7. Even `if returning ()` distinguishes an ordinary prepared result from a pending transfer. Purity permits private state, so checking for external mutation alone cannot answer this question.

Use the shared transfer mechanism only after both proofs. An unproved optimization leaves the ordinary call semantics in force. An explicit request instead requires the transfer guarantee or a diagnostic. A compiler cannot obtain implicit TCO by mechanically rewriting every syntactic tail to `effect return`.

TCO bounds execution frames. Repeatedly wrapping a previous callable by value can still grow its environment.

The current callable direction is compatible in principle:

- Native callable entries/adapters make call boundaries representable independently of source inlining.
- A forwarding call can pass an incoming caller-owned result destination onward. A temporary destination allocated in the departing frame does not have the same lifetime.
- Complete callable-value construction avoids pointers into an expired factory environment. Borrowed regions retain their own lifetime obligations.
- Lexical lifetime ownership does not mandate physical stack backing. Scope-owned heap backing is not inherently incompatible with future TCO, but cleanup must remain correct.

Start the implicit trial with self-tail recursion, then assess compatible mutual and indirect calls. Compare the traversal with a case where observing the prepared result changes the answer. Measure control-stack use separately from result storage. Which implicit cases might eventually carry a language guarantee remains open.

## Compatibility review during current work

A material conflict must be explained to a human before the incompatible choice is activated. Identify the requirement, concrete conflicting behavior, alternatives and cost; continue unrelated qualified work. In particular, review choices that would:

- Permanently equate function calls with unbounded source expansion, or prevent representable recursive call cycles.
- Force callable/result environments to borrow a frame that must already have ended, or hide owner/cleanup obligations needed for later tail-call reasoning.
- Make readonly external access impossible to preserve through aliases, callback calls, imported methods or native services.
- Commit to observable writes to pre-existing state as an unavoidable part of every supposedly boundary-pure call.
- Require broad semantic changes merely to distinguish callable-body constness from const storage/access or a const result.
- Permanently prevent recursive data construction or required-ref cycles in pure, without assessing H-444's knot-tying goal and explaining the conflict. Current eager proc/func construction and its bounded support remain valid.

A compiler can conservatively decline an implicit optimization. For an explicit transfer it must deliver the stack guarantee or issue a diagnostic. The contract leaves the choice of calling convention and lowering strategy to the implementation.

D-16 review: no fraction syntax, representation, promotion, overflow behavior, formatting, UoM identity or transfer rule changes. A future const checker must examine the selected numeric/conversion method's behavior rather than assume purity from its operator spelling. Tail-call lowering must preserve evaluation/conversion order and numerical failure semantics.

## Decisions and evidence for the future increment

Before implementation, settle only what the selected increment needs:

- Callable-type syntax and its distinction from const bindings, access views and result qualifiers; the declaration keyword is pure.
- Checking of private state, helper calls, callbacks, overload dispatch and native services, including input stability assumptions.
- Supported output construction/escape forms and exception/resource-failure behavior; no implicit rollback or ignored cleanup.
- Knot-tying scope and evaluation/publication strategy, including finite graph identity, recursive demands and any delayed-result lifetime/observation boundary.
- Implicit TCO eligibility and diagnostics for pure functions, including generic, mutual and indirect recursion. Revisit any additional guarantee with the first pure traversal.

Focused acceptance should demonstrate external-state preservation, allowed private mutation, immediate-result semantics and rejected dangling output. Tail recursion should execute far beyond ordinary call-stack capacity with measured bounded frame use, while preserving failures, cleanup and results. Add mutual/indirect cases only when they exercise supported mechanisms. Persistent-data experiments should assess version preservation and allocation cost separately from call-stack use.

Implementation remains deferred until explicitly scheduled. These are proposed acceptance observations, not a request to create a large test matrix now.

## Technical references

- [Control.Monad.ST](https://hackage-content.haskell.org/package/base-4.20.2.0/docs/Control-Monad-ST.html): private destructive updates with an encapsulated state parameter.
- [Data.Array.ST](https://hackage-content.haskell.org/package/array-0.5.8.0/docs/Data-Array-ST.html): mutable construction can yield an immutable array through a safe boundary without an obligatory array copy. CoD has not selected this particular publication mechanism.
- [LLVM call instruction](https://llvm.org/docs/LangRef.html#call-instruction): tail versus musttail, ABI restrictions and the departing-frame lifetime condition. Backend mechanisms are implementation references, not CoD semantic authority.
