# CoD language design contributor instructions

Respond in English unless the user explicitly asks otherwise.

## Repository scope

Maintain the shared CoD language contracts in `design/` and the terminology
and programming guides in `docs/`. Use the owning repository for compiler
delivery, tool changes and working-paper revisions. The
[repository map](README.md) identifies those projects.

## Design authority and decision records

- Start with the [charter](design/RegionalSemanticPlatformCharter.md), the
  current confirmed specification, its dependencies and the original decision
  evidence. Check the exact scope and look for superseding decisions, conflicts
  and uncovered requirements. Use the
  [historical authority registry](https://github.com/complyue/cod-project/blob/c8cf2dc1963a908038efd627858d1cb7cfe081c1/design/DesignAuthorityRegistry.md)
  to trace decisions inherited from `cod-project`.
- Obtain explicit project-owner confirmation for a new or revised language
  commitment, including changes to value relationships, and for changes to
  the charter, approval rules, user-set scope or acceptance. This includes
  changes to behavior, defaults, interfaces or test expectations that alter
  the contract. Look for recorded authorization first. Mark unresolved scope
  `pending-human` or `needs-reconfirmation` in its issue and continue
  independent work.

- Track each unresolved design decision in a GitHub issue in the owning
  repository. Reuse a matching issue when one exists. Cite the current
  contract, give a concrete use case with observable outcomes, and describe the
  alternatives and consequences. Name the evidence or milestone needed to resume
  a deferred decision. Track compiler delivery and its verification in the
  implementing repository and link that evidence from the design issue.
- Submit every change to this repository through a pull request targeting
  `main`. Link the issue and the source of the decision when applicable. Update
  the governing specification and any affected authority notes together.
  Record the decision, rationale and scope once and link that record from the
  other places that need it. For a contract-preserving revision, including an
  editorial revision, record why the existing authority continues to apply and
  what coverage the revision carries forward.
- Honor the user's scoped merge delegation, including authorization already
  given for the PR or its originating discussion. For a substantive decision,
  preserve the decision's source and date, affected rules and acceptance
  boundary. Use the resulting commit on `main` to identify the published
  change. Close the issue on merge when the PR resolves it, and record the
  remaining question and review trigger when it only resolves part of the issue.
  [PR authorization and evidence](https://github.com/complyue/cod-project/blob/c8cf2dc1963a908038efd627858d1cb7cfe081c1/design/ImplementationArchitecture.md#pull-request-authorization-and-design-evidence)

## Design review and delivery

- Start with the real caller, its operation and the expected result. For syntax
  and semantics, use an example from the motivating workload. Use a generic
  collection example when the workload itself calls for one. For delegated
  syntax choices of comparable cost, prefer the form that states the author's
  intent directly.
- Development mainline owns implementation and delivery within the confirmed
  design, including ordinary fixes, helper or fixture choices and verification.
  Bring material structural or algorithmic choices and obstacles to a confirmed
  guarantee to design review before implementing the affected choice, even when
  the proposed change preserves source behavior. Show the failing input,
  affected outcome, alternatives and cost. One design review covers an agreed
  choice through delivery. Report material milestones and blockers as they arise
  and continue authorized work.
- Judge correctness, performance and maintainability against the workload.
  Check the existing path against the real caller when weighing reuse and
  refactoring. Inspect the implementation or ask mainline for a concrete
  input, command or missing result when evidence is incomplete.
  Before adding a delivery requirement, identify the confirmed obligation the
  simplest faithful implementation would miss. Keep proofs for optional
  optimizations with those optimizations. State what an evaluation can decide
  or verify and finish changes that would materially affect its result. Reuse
  existing evidence and gather fresh measurements for a concrete decision,
  an acceptance requirement or a user request.
- On handoff, identify the consuming feature and its end-to-end acceptance.
  Review the real path, including ownership, failures and cleanup where
  relevant. Recheck surprising prerequisites and changes of direction. Group
  related findings by the feature they affect and keep uncovered paths visible.
  Report actual coverage, limitations and expected rework when a decision
  supersedes prior work. Retire superseded assumptions and documentation.
  [Design and delivery responsibilities](https://github.com/complyue/cod-project/blob/c8cf2dc1963a908038efd627858d1cb7cfe081c1/design/ImplementationArchitecture.md#design-review-and-delivery-responsibilities)

## Language contracts and examples

- Mark proposals and open questions explicitly. Describe compiler coverage
  separately from the language contract and link to the implementation
  evidence in its owning repository. A supported subset preserves the meaning
  of accepted programs and diagnoses unsupported forms. Preserve specified
  invalid-input behavior, including the
  [default bounds exception](design/ExceptionControl.md#unchecked-bounds-exceptions-and-optional-checks).
- Keep the distinction between trusted-source translation in the C++ seed and
  soundness checking in the CoD booter and production compiler. Before 2.0,
  check the family-wide incoming effect-symbol requirements after accounting
  for local installations.
  [Effect requirements](design/SymbolicDynamicScope.md#family-wide-effect-requirements-before-20)
- Apply the charter's compiler and concurrency targets in relevant reviews.
  Favor fast host compilation and direct execution in `cod`. Optimized builds
  and cross-builds belong to `cfe`. Design concurrency for work across OS
  threads, processes and machines. A production `go` launch needs an actual
  target swarm and starts with fresh TLS on a dedicated OS thread. The main
  process owns the swarm and child go processes borrow it. Swarm regions stay
  within their live swarm. Typed `chan`s carry ordinary regions.
  [Charter principles](design/RegionalSemanticPlatformCharter.md#核心原则) ·
  [Go launch](design/SymbolicDynamicScope.md#go-process-launch)
- Preserve relocation without rewriting regional edges, owner lifetime,
  allocator pairing and publication guarantees. Bring changes to those
  invariants to design review. Keep YAML optional and handle conversion at the
  I/O boundary independently of region allocation.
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
  treat a recovered file with errors as a compilation failure. For a resolved
  name/identity alias, show both the spelling at the use and the canonical
  fully qualified name, including through renamed re-exports and runtime
  reports tied to a named source use.
  [Parser recovery](https://github.com/complyue/cod-project/blob/c8cf2dc1963a908038efd627858d1cb7cfe081c1/applications/cod-booter/README.md#whole-file-parser-recovery) ·
  [Diagnostic names](https://github.com/complyue/cod-project/blob/c8cf2dc1963a908038efd627858d1cb7cfe081c1/applications/cod-booter/README.md#names-in-diagnostics)
- Use manually prepared project and package roots in bootstrap examples. The
  project and each immediate directory under `.cod/packages/` are module
  roots. Production package management belongs to `e-wrks/cod`.
  [Directory layout](design/CodProjectStructureAndPkgMgmt.md#directory-layout)

## Terminology

Use the [CoD glossary](docs/CoDGlossary.md) in specifications, guides,
diagnostics and discussions.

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

- Describe current contracts, implementation evidence, limits and open
  questions in the maintained documents. Use Issues, PRs and commit permalinks
  for decision history. Keep journals, obsolete snapshots and generated
  binaries outside Git. Review staged changes and preserve concurrent work.
- Use versioned release notes as the repository's release history. Publish
  notes with each version and summarize what that version delivers, including
  material language and documentation changes, compatibility impacts and known
  limitations where relevant. Link the applicable specification sections,
  issues and PRs for details.
- Keep the primary checkout on `main`. Use Git revision queries for read-only
  inspection and named linked worktrees for other branches. Check the primary
  branch at handoff. Use the host's established worktree location. Reuse a
  checkout after verifying that its previous work is preserved and has no
  remaining need for that checkout.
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
