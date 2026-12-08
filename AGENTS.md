# CoD language design contributor instructions

## Repository scope

Maintain the shared CoD language contracts in `design/` and the terminology
and programming guides in `docs/`. Use the owning repository for compiler
delivery, tool changes and working-paper revisions. The [repository map](README.md)
identifies those projects.

## Issues and pull requests

- Track each unresolved design decision in a GitHub issue in the owning
  repository. Reuse a matching issue when one exists. Cite the current
  contract, give a concrete use case with observable outcomes, and name the
  evidence or milestone needed to resume a deferred decision.
- Submit every change to this repository through a pull request targeting
  `main`. Link the relevant issue when there is one. Record the confirmed
  decision and its scope in the PR and update the governing specification.
  Close the issue when the resolving PR merges, or leave it open with the
  remaining question and its next review trigger.

## Editing language documents

- Mark proposals and open questions explicitly. Describe compiler coverage
  separately from the language contract and link to the implementation
  evidence in its owning repository.
- Use the [CoD glossary](docs/CoDGlossary.md) and follow the
  [idiomatics guideline](docs/IdiomaticsGuideline.md) for CoD examples.
  Check affected examples and cross-references against the confirmed rules.
