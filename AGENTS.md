# CoD language design contributor instructions

Respond in English unless the user explicitly asks otherwise.

## Repository scope

Maintain the language reference in `spec/`. For each covered feature, keep the
complete list of forms, public names or cases and their contracts in its
specification chapter. Use `design/` for motivating examples, rationale,
alternatives and open questions. Link the examples to the relevant specification
section and update it when the contract changes. Maintain terminology and
programming guides in `docs/`. Use the owning repository for compiler
delivery, tool changes and working-paper revisions. The
[repository map](README.md) identifies those projects.

Keep the [language and engineering records](design/README.md#where-to-follow-a-compiler-decision)
connected. Preserve the guarantee, motivating caller, counterexample, rationale
and open alternatives here. Maintain compiler representations, algorithms,
implementation limits and replay evidence in
[cod-seed/design](https://github.com/e-wrks/cod-seed/blob/main/design/README.md) for the C++ seed and booter and
[cod/design](https://github.com/e-wrks/cod/blob/main/design/README.md) for the CoD seed translator and production compiler.
Use `cod-seed/design/` only to check production coverage. For generics and
other substantial seed work, study the algorithms in both historical
implementations directly. [Reimplement suitable algorithms](design/ProductionCompilerRoadmap.md#production-greenfield-development)
in the owning component using current types and invariants. Confirm
production decisions independently.
Before shortening an account here,
check that its engineering decisions and evidence are available there.
Link to the maintained topic and pin revision-specific claims at the source.
Check incoming references and anchors in both repositories. Keep production
plans distinct from delivered behavior.

## CoD¹ IR reference

Proofing leads the [CoD¹ IR reference](design/CoDIR.md#coverage-and-order-of-work)
in `ir/`. Prioritize comprehensive coverage of the semantic graph with
algebraic data types (ADTs). Follow the links a real caller needs and
identify any missing distinctions. Keep Lean types easy to express in
idiomatic CoD. A data type can be useful before its operations run.

Develop executable semantics and useful proofs just ahead of each
corresponding production compiler change. Show the error the operation
must exclude, its assumptions and how to run the example. Keep data
coverage, reference behavior and production verification distinct.
Prefer clarity for authors and reviewers, then reasonable machine cost.
Omit machinery without a caller.

Design coordinates the work, reviews the architecture and accepts changes.
Bring material choices to the human user. The released specification
governs. Keep production algorithms and verification in `e-wrks/cod`.
No mechanical correspondence with the compiler is required or implied.
Reserve Lean for CoD IR design and proofs. The bootstrap has no Lean,
production IR or proof prerequisite. Keep previous seed assessments as
historical evidence.

## Design issues, pull requests, and releases

- Use this repository's published versions as the authority for the language
  contract. Cite the version and relevant section of its specification. Check
  the release notes, the [charter](design/Manifesto.md)
  and related rules when establishing what already applies. Use the current
  specification as the working text when preparing the first release.
- Use a GitHub issue to raise a design question, propose a change to a language
  rule or project principle, or track an obstacle that could change an agreed
  outcome. Reuse a matching issue in the owning repository. Get the human
  user's confirmation before creating any new issue.
- Human confirmation adopts a design within the confirmed scope. Record the
  decision in the issue and update the governing specification through a PR.
  Reserve proposal labels for unresolved alternatives. Track compiler coverage,
  verification and the release that publishes the rule separately. A gap in
  implementation does not reopen the design.
- Keep the issue current as the discussion develops. Record what prompted it,
  the relevant contract, a concrete case with expected and observed behavior
  where available, the alternatives and their consequences, and remaining
  questions. Summarize the outcome, rationale and scope in your own words.
  For deferred questions, record what evidence or milestone would reopen the
  discussion.
- Submit repository changes through PRs against `main`. Create a PR when
  there is a related issue or the human user directly requests the PR.
  Link the issue and PR to each other when they address the same work. State
  what the PR resolves and put normative changes in the governing
  specification. Close the issue on merge if the PR resolves it, and record
  any remaining question and its next review point in the issue.
- When publishing a version, summarize the changes that version delivers in
  its release notes. Link the released specification and the relevant issues
  and PRs. The issue records the discussion and its outcome, and the released
  version establishes the contract.

## Design review and delivery

- Prioritize [independent production self-hosting](design/ProductionCompilerRoadmap.md#independent-self-hosting)
  throughout this stage. Completing the production lexer and parser with
  bundled pcl is the first milestone. Focus on the compiler's actual
  sources and dependencies. Address anything blocking the build or undermining
  its correctness. Record a peripheral case briefly with its trigger and
  revisit it after self-hosting, or sooner if the build needs it.
- Minimize the time and engineering effort to reach that build. The
  [seed translator and the first compiler it produces](design/ProductionCompilerRoadmap.md#keep-the-bootstrap-simple)
  may both run much more slowly if that simplifies implementation.
  Require a correct, practical build. Apply no speed threshold or
  benchmark gate to either stage. Optimize only when a demonstrated
  bottleneck obstructs the build. Keep the successor's targets intact.
  Prefer simple copies, direct representations and extra passes when
  useful. Share operations across callers as the need arises and avoid
  a separate implementation for each combination of forms.
- Start with the real caller, its operation and the expected result. For syntax
  and semantics, use an example from the motivating workload. Use a generic
  collection example when the workload itself calls for one. For syntax choices
  of comparable cost, prefer the form that states the author's intent directly.
- Design may settle similar contextual keyword choices without further
  confirmation when one reading has a clear advantage. Show the competing
  readings and the decisive example, as for [the case subject](spec/Source.md#choosing-the-subject).
  Keep the decision local to that grammar rule. Bring unresolved tradeoffs
  to the human user.
- Treat [using tests to guard a mental model](design/README.md#when-tests-cannot-settle-a-design-question)
  as a serious engineering anti-pattern. Review the meaning of prose, examples,
  diagrams, diagnostics and implementation assumptions against the contract.
  Never add a test merely to enforce a wording or design preference. Identify
  the observable fault and the independent expectation it can check. During
  CoD¹, record each such design counterexample with its rule as a potential
  CoD² specification proof requirement.
- For [every HLVM](design/README.md#where-an-hlvm-program-gets-its-meaning),
  reject proposals that need a second language or an outside controller to
  supply program meaning. Trace each decision to the typed graph and the
  interpretation of its domain operations. Bring a missing operation to
  domain design. Keep this prohibition in force when reviewing optimizations.
- Reject the “external module” mental model in designs, examples and backlog
  questions. “Which source module supplies the implementation at this use?”
  skips [world formation](spec/Modules.md#a-type-in-the-receiving-module-world).
  Ask where contributions to the same identity merge. Trace [both aliases](design/ModuleWorlds.md#combining-the-same-type-through-two-selections)
  through the receiving world's definition. A preselected answer for each
  alias can hide the mistake even when the checker sees no import path.
- Enforce [module-world isolation](design/ModuleWorlds.md#local-references-during-formation)
  in every compiler, including the seed translator, from the first
  formation step through checking. Reject comparison, ordering, sharing,
  lookup or dereference of another world's type-level objects and local
  indices. A module has no identity. Carry defining keys and UUIDs through
  authorized publication, then re-create the references in the receiver.
  Preserve parent order, per-alias permissions and each body's interpretation.
  Require an explicit [Elaborated or Verbatim definition](design/CoDIR.md#one-identity-one-effective-definition)
  for types and families. Keep symbols separate.
- [Review both interpretations of an imported helper](design/ModuleWorlds.md#importing-a-helper-can-change-its-calls).
  Make information crossing a module boundary explicit. Follow authorized
  descriptions into local facts and trace the affected calls, including
  private and transitive dependencies. `using` preserves the source
  interpretation. `import` adds a receiving interpretation. The fused
  world may inspect and link several established targets through explicit
  operations. It cannot choose the meaning of a call. Check what each
  operation actually reads and decides. Keep useful local reference
  protections without requiring the type system to prevent every
  conceivable deliberate inspection.
- [Review the seed translator on correct CoD](design/ProductionCompilerRoadmap.md#review-what-the-seed-translator-executes).
  Limit type analysis to the facts needed to translate actual callers
  faithfully. Production owns invalid-source rejection and diagnostics.
  Never require the seed translator to reject invalid sources for delivery,
  merge or further self-hosting work. Incidental refusals may remain.
- Never accept silent mistranslation. Require CoD to
  determine grouping, method and constructor selection, argument order,
  inference, conversions, layout, return and exception destinations, and
  the scope of installations and cleanup. Prepare explicit values once
  in written order. Preserve the selected target of a loan and the
  lifetime of a captured slot. C++ deduction, default
  construction, lambdas and RAII may implement those choices only.
  Require an explicit failure at an unsupported use before emitting
  usable output. Before merging, Design reviews the actual path against
  the released rule and checks a contrast on valid CoD with an
  independent expected outcome. Block a wrong result even when the main
  workload compiles. Raise genuine obstacles with the owner early.
- When a real caller needs a settled CoD feature, [commit to implementing
  it immediately](design/ProductionCompilerRoadmap.md#building-from-haskell),
  including the necessary seed translator and pcl support. [Estimate remaining seed
  work and report acceptance](design/ProductionCompilerRoadmap.md#accounting-for-seed-work-and-acceptance)
  against the idiomatic compiler and its dependencies. Choose the implementation
  for authoring ergonomics. Cost, current coverage and workarounds cannot
  postpone that decision. Raise concrete engineering obstacles with the
  owner early, including the caller, consequence, cost and alternatives.
- During design exploration, [distinguish optional analysis from a settled
  guarantee](design/README.md#when-to-defer-stronger-analysis).
  State who establishes the fact, when it must hold and what the public
  contract must guarantee. Prefer an explicit producer contract when
  clients need a static guarantee. Use author-written branches for behavior
  within one contract only when all paths preserve the intended outcomes.
  Protect promised inference, departures and diagnostics. Record a successful
  case, a counterexample, the cost to callers and a reason to revisit open
  questions in the relevant issue. Bring a proposed change to the language
  contract to design review.
- For an admitted overload distinction, check applicability from call facts
  and compare declared requirements under their mandatory consequences.
  Require strict implication for a stronger requirement. Equivalent demands
  add no distinction. Leave incomparable best candidates ambiguous. Never
  invent a tie breaker from counts, proof paths, private implementations,
  expected results, runtime tests or source order. Bring a new distinction
  or a priority between different kinds of requirement to review.
- Development owns implementation and verification within the design, including
  routine fixes, helper and fixture choices, and delivery. Bring material
  structural or algorithmic choices to the appropriate issue while the
  alternatives are still open. If implementation exposes an obstacle to an
  agreed guarantee, add the failing input, affected outcome and cost to the
  issue. Link delivery evidence from the implementing repository and continue
  independent work while the question is discussed.
- Development independently assesses Design's acceptance criteria and
  requested changes. Before adopting a request that exceeds the trusted
  translator's role or delays independent self-hosting without serving it,
  raise the objection with Design. Explain the effect on the caller, the
  cost and a simpler faithful alternative or a reason to defer. Design
  must reconsider the requirement against the caller and the agreed goal.
  Bring unresolved material disagreements to the owner early.
- At handoff or a change of scope, the design mainline checks the goal in
  the development mainline's thread. Keep a matching active goal across
  routine steps and leave queued work separate. If the objective must
  change, ask the human user to delete the existing goal in that thread.
  Wait for deletion before requesting a replacement. When no goal exists,
  ask development to create one for the agreed outcome, acceptance evidence
  and conditions for stopping at a major blocker. Confirm it is active.
- Judge correctness, performance and maintainability against the workload.
  Check the existing path against the real caller when weighing reuse and
  refactoring. Inspect the implementation or ask its owner for a concrete
  input, command or missing result when evidence is incomplete.
  Before adding a delivery requirement, identify the confirmed obligation the
  simplest faithful implementation would miss. Keep proofs for optional
  optimizations with those optimizations. State what an evaluation can decide
  or verify and finish changes that would materially affect its result. Reuse
  existing evidence and gather fresh measurements for a concrete decision,
  an acceptance requirement or a user request.
- [Minimize surprise](design/ProductionCompilerRoadmap.md#keep-the-bootstrap-simple)
  when designing and reviewing the seed translator. Among faithful, practical
  choices, prefer the one a maintainer can predict from the CoD operation
  and ordinary Haskell or C++ idioms. Favor that clarity over speculative
  machine performance. Explain any surprising choice where it is made.
- Use the default pointer width for routine checks. Request or run a check
  at another width only when pointer representation can affect the result,
  such as through layout, relocation or persisted offsets. Reuse coverage
  already provided by the workload. Vary the affected owner's width and
  change `--ptr-bits` only when lexical pointer width matters.
- On handoff, identify the consuming feature and its end-to-end acceptance.
  Review the real path, including ownership, failures and cleanup where
  relevant. Recheck surprising prerequisites and changes of direction. Group
  related findings by the feature they affect and keep uncovered paths visible.
  Report actual coverage, limitations and expected rework when a decision
  supersedes prior work. Retire superseded assumptions and documentation.

## Language contracts and examples

- For a standard library capability implemented by independent types, specify
  its nominal abstract type and required named OO members. Check a real
  consumer through the published type view, including a builtin receiver when
  applicable. A concrete-only member can stand on its own. Keep the protocol
  with the library that consumes it.
  [Named library capabilities](spec/Storage.md#named-library-capabilities)
- Check [declaration identities](spec/Modules.md#declaration-identities)
  independently of visibility. Use the [defining key](spec/Modules.md#stable-uuid-derivation).
  Never use import or export spellings as IDs. Check that recreating a key
  restores the UUID and that incompatible [layouts](spec/Regions.md#layout-checksums)
  fail independently of that match.
  Verify that independent declarations with the same spelling stay distinct
  and that renamed paths to one definition preserve its UUID. For knowhow
  operations, test the declarations before introducing a client selector.
- For each proposed `cod/lang` definition or re-export, identify the language
  intrinsic it serves and check why the declaration belongs there. Keep
  ordinary composition operators such as `·`, `<$>` and `>>=` in the monad
  library. Check the owning library in specifications, imports and handoffs.
  [Bundled module scope](design/ModuleWorlds.md#scope-of-the-bundled-codlang-module)
- Mark proposals and open questions explicitly. Describe compiler coverage
  separately from the language contract and link to the implementation
  evidence in its owning repository. A production compiler supporting a
  subset preserves the meaning of accepted programs and diagnoses unsupported
  forms. Preserve production diagnostics for invalid source and specified
  runtime behavior on invalid data, including the
  [default bounds exception](design/ExceptionControl.md#unchecked-bounds-exceptions-and-optional-checks).
- Follow the [production bootstrap](design/ProductionCompilerRoadmap.md#building-from-haskell).
  Use **CoD seed translator** or **seed translator** for the tool in
  `e-wrks/cod` under `translator/`. Use `seed-translator` on the board
  and `cod-seed-translator` for the executable. Preserve historical
  commands and names with their original evidence.
  Use Haskell and Megaparsec to translate trusted, correct CoD through a
  source AST to C++. Generate a [separate C++ source subdirectory for each module](design/ProductionCompilerRoadmap.md#one-type-two-module-worlds)
  by package and logical path. Verify isolation and the multi-unit link
  independently. Choose the simplest faithful implementation for
  each actual caller. Use C++ facilities where they simplify the work.
  For [region storage and access](https://github.com/e-wrks/cod/blob/main/design/HaskellSeed.md#region-storage-and-access),
  consult the former Lean seed's generated C algorithms first. Check
  them against the released contract and the caller. Keep the actual
  owner and selected offset across growth. Keep nontrivial C++ objects
  outside movable payloads. Build with Clang++
  from the project's pinned LLVM distribution. Share that complete
  toolchain with [C++ package providers](design/NativeInterop.md#native-package-providers-for-nominal-regions)
  behind C interfaces. Pin a Stackage snapshot,
  normally the latest LTS. Upgrades of Stackage or LLVM need human
  confirmation. Check native dependencies without system toolchain fallback.
  Keep compilation single-threaded until self-hosting. The seed translator may omit
  full exception handling and aggregation. Record differences affecting
  actual callers and retain required control flow and cleanup.
  Production owns soundness checks, pcl and final LLVM emission. The earlier
  Lean translator, C++ seed and CoD booter are historical references.
- Before 2.0, check the family-wide incoming effect-symbol requirements after accounting
  for local installations.
  [Effect requirements](design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20)
- Apply the charter's compiler and concurrency targets in relevant reviews.
  Favor fast host compilation and direct execution in `cod`. Optimized builds
  and cross-builds belong to `cfe`. Design concurrency for work across OS
  threads, processes and machines. A production `go` launch needs an actual
  target swarm and starts with fresh TLS on a dedicated OS thread. The main
  process owns the swarm and child go processes borrow it. Swarm regions stay
  within their live swarm. Typed `chan`s carry ordinary regions.
  [Charter principles](design/Manifesto.md#核心原则) ·
  [Go launch](design/SymbolicDynamicScope.md#go-process-launch)
- Preserve relocation without rewriting regional edges, owner lifetime,
  allocator pairing and publication guarantees. Discuss proposed changes to
  these invariants in the relevant design issue. Keep YAML optional and handle
  conversion at the I/O boundary independently of region allocation.
  [Regional ownership](design/RegionalOwnership.md) ·
  [DBMR publication](design/ConstructionAndAcquisition.md#publishing-a-newly-created-dbmr)
- Check relevant changes against the planned fixed-width fractions, including
  grammar, promotion, dispatch, layout, borrowing, transfer and formatting.
  Keep the `//` reservation, `#` line comments and representation-independent
  units in scope while fraction implementation remains deferred.
  [Fraction compatibility](design/FixedWidthFractions.md)
- Follow the [idiomatics guideline](docs/IdiomaticsGuideline.md) and check
  affected examples against confirmed rules. Use
  [commas in field, enum member and receiving lists](design/DomainLanguageDesign.md#comma-separated-fields-and-receivers).
  In executable blocks, including labeled make by init, omit semicolons where
  statement boundaries are clear. Use one to disambiguate the parse or clarify
  grouping. Minimize mandatory semicolons in proposed syntax. Treat newlines
  between tokens like horizontal whitespace.
  [Statement boundaries](design/SymbolicDynamicScope.md#semicolon-omission-and-syntax-ux)
- In diagnostic designs, recover through the whole input with located error
  nodes in the expected roles by default. Report later independent errors and
  treat a recovered file with errors as a compilation failure. Before
  [self-hosting](design/ProductionCompilerRoadmap.md#the-production-parser),
  keep syntax recovery simple with pcl and local grammar boundaries.
  Prioritize valid source forms and the bootstrap. Revisit sophisticated
  repairs and diagnostic polish after self-hosting succeeds. For a resolved
  name/identity alias, show both the spelling at the use and the canonical
  fully qualified name, including through renamed re-exports and runtime
  reports tied to a named source use. For [method errors](spec/Modules.md#method-identities-in-error-reports),
  check both module namespaces and spellings and the full UUID of the
  family or individual method definition identified.
- Use manually prepared project and package roots in `cod-seed` examples. The
  project and each immediate directory under `.cod/packages/` are module
  roots. Production package management belongs to `e-wrks/cod`.
  [Directory layout](design/CodProjectStructureAndPkgMgmt.md#directory-layout)

## Terminology

Use the [CoD glossary](docs/Glossary.md) in specifications, guides,
diagnostics and discussions.

- When a participant uses an imprecise term, give the established CoD term
  in the same reply and explain the distinction using the case at hand.
  Apply this practice to your own wording as well.
- When the existing vocabulary cannot express a distinction the design needs,
  raise it with the user as soon as it appears. Give a concrete example and
  propose a glossary entry or revision for discussion before adopting the term.
- In [generic calls and implementations](docs/Glossary.md#generic-calls-and-implementations),
  identify the judgment and which parameters may be solved. Use a caller
  and a counterexample to explain a disputed distinction. Keep [binder correspondence](docs/Glossary.md#binders-and-equations)
  distinct from renaming. Distinguish mandatory constraint reduction from
  a fallback implementation and both from overload ranking.
- Call `data deque[T]` a **type family**, `deque[UInt64]` a **member type**
  or **concrete member type**, and an object of that type an **instance**.
  [Type families](design/DomainLanguageDesign.md#type-families-and-member-types)
- Use **function value** for `func …` and **functor value** for a
  receiver-bound `func … in O`. Assignment requires the matching callable kind.
  [Callable terminology](design/CallableStorageAndHereAccess.md#function-value-and-functor-value)
- Use **indexed read**, **indexed value transfer** and **indexed reference
  binding** for bracket operations. Reserve getter and setter terminology for
  field accessors.
  [Indexing terminology](design/CollectionsAndBuiltinContainers.md#indexing-terminology)
- Use the qualified terms for bits transfer, reference binding, ownership
  transfer, callable construction and capture, and graph transfer. Preserve
  CoD permissions independently of native byte copies and C++ moves. Preserve
  callable views' lexical storage requirement, including within compound
  values. Keep declared place aliasing, runtime target aliasing and
  name/identity aliasing distinct. State the relevant access, actual owners,
  lifetimes and permitted overlap.
  [Transfer terminology](design/CallableViewsAndCaptures.md#copying-moving-and-graph-transfer) ·
  [Alias terminology](design/CallableViewsAndCaptures.md#alias-terminology)

## Documentation and repository hygiene

- Describe current contracts, limits and open questions in terms of this
  repository's specification and releases. Use external references where
  needed for implementation evidence. Keep journals, obsolete snapshots and
  generated binaries outside Git. Review staged changes and preserve
  concurrent work.
- Use versioned release notes as the repository's release history. Publish
  notes with each version and summarize what that version delivers, including
  material language and documentation changes, compatibility impacts and known
  limitations where relevant.
- The CoD design mainline’s main chat and side chats use this repository’s
  local primary working tree by default to prepare and update pull requests.
  Coordinate branch switches across chats and preserve any work in progress.
  Check out the PR branch there, commit and push the changes, then return to
  `main` at handoff when safe. Use Git revision queries for read-only review.
- For `cod-seed` PRs, the design main chat and its side chats share the
  linked worktree at `/ws/EvtWorks/cod-seed-design/` on this host. Leave
  the primary `cod-seed` checkout on `main` for development. Coordinate one
  writer at a time and follow the handoff rules in `cod-seed/AGENTS.md`.
- For a separate linked worktree, use the host's established worktree
  location. Reuse a checkout after verifying that its previous work is
  preserved and has no remaining need for that checkout.
- When temporary work can outlive a chat, record its path, purpose, continuing
  owner, cleanup trigger and next review point. Arrange custody before creating
  it. On pause, leave a reachable commit or a scoped patch with its required
  inputs. At merge, cancellation, completion or handoff, verify that active
  consumers and unique work are accounted for before removing disposable
  worktrees or outputs. Verify removal of both the worktree registration and
  directory. The continuing owner reviews remaining paths at their recorded
  triggers or during routine hygiene.
- Close external worklogs when their required evidence is available in an
  issue, merged PR or release notes and active consumers have what they need.
  Keep reusable tools in the shared tools area with their source repository
  and full commit ID.
  Keep documentation-only PRs focused on documentation.
