---
name: do-br-task
description: Complete a branch-review or coding-training project mission end to end. Use when Codex needs to inspect project-specific instructions and reference documents, create docs/plan.md for user confirmation before implementation and track per-step progress in a lightweight docs/todo.md, understand the current codebase, decide which companion skills are needed, add external-contract characterization and golden-master tests (or record the user's explicit authorization to skip them), refactor code, implement requested features with separate RED/GREEN commits, verify behavior, commit each meaningful milestone, and prepare review-ready changes and docs/pr.md PR text across different projects.
---

# Do BR Task

Use this skill to complete project missions that combine code analysis, tests, refactoring, feature work, and final verification. Keep the workflow project-agnostic: derive concrete requirements from the current repository and user-provided reference documents instead of baking in one project's domain rules.

## Companion Skill Selection

Before changing production code, decide whether additional local skills are needed.

- Use a unit-test skill when the mission asks for tests, TDD, legacy characterization, golden-master approval, or behavior preservation before refactoring.
- Use a refactoring skill when the mission asks for code smells, clean code, SRP, maintainability improvements, or review-quality cleanup.
- Use language/framework-specific skills when the project stack clearly requires them.
- If a required companion skill is missing, proceed with the best local conventions and say what guidance is unavailable.

## Inputs To Discover

At the start of the task, collect the mission inputs from the repository and the user message.

1. Read global and repository instructions.
   - Check `AGENTS.md`, `.agents/`, `.codex/`, or any user-specified rules when available.
   - Preserve commit, style, test, and workflow rules from those files.

2. Read mission documents.
   - Inspect user-mentioned files such as PDFs, READMEs, memos, tickets, specs, worksheets, or issue descriptions.
   - If the mission document is missing or unreadable, ask for the minimum missing input needed to continue.
   - Extract acceptance criteria, required outputs, required sequence, constraints, and explicit non-goals.
   - Treat an explicit order in the mission document as binding unless the user overrides it.

3. Inspect the project state.
   - Read the README, source tree, tests, dependency files, entry points, and sample data relevant to the mission.
   - Identify the intended runtime or virtual environment from project files or user instructions.
   - Check `git status --short` before edits and avoid touching unrelated user changes.

## Plan Gate

After initial analysis, create `docs/plan.md` and wait for user feedback and explicit confirmation before implementation.

- Do not edit production code, tests, fixtures, snapshots, or project behavior before `docs/plan.md` is written and the user confirms the plan.
- The only allowed pre-confirmation repository change is creating or updating `docs/plan.md`, unless the user explicitly asks for another preparatory edit.
- If `docs/plan.md` already exists, read it first and update it rather than creating a second plan file.
- Ask the user to review the plan and confirm before starting implementation.
- Treat user feedback as authoritative; revise `docs/plan.md` until the user confirms.
- After confirmation, initialize `docs/todo.md` from the confirmed plan's steps (see Step Status Tracking below) and use it, not `docs/plan.md`, for per-step status going forward.
- At the start of every step, read `docs/todo.md`, write or refine that step's short sub-plan, and mark the step `In Progress`.
- When a step finishes, update `docs/todo.md` with `Done`, verification results, commits made, and any follow-up notes before starting the next step.
- If a step is blocked, mark it `Blocked` in `docs/todo.md` with the reason and the exact user input or external change needed.
- If new information requires a meaningful change to scope, order, public API, test strategy, or commit strategy, update `docs/plan.md` and ask for confirmation again before continuing.

`docs/plan.md` should include:

- Mission summary and source documents used.
- Required order and acceptance criteria.
- Public contract to preserve.
- Safety-net strategy, including whether golden-master tests are required and what observable outputs they protect, or the user's explicit authorization to skip them and why.
- Refactoring slices, each small enough to become a separate commit.
- Feature breakdown, with one RED/GREEN pair per independent feature or acceptance criterion.
- Verification commands and expected checks.
- PR documentation plan for final docs/pr.md.
- Commit plan, including planned commit titles or at least commit-level intent.
- Risks, ambiguities, and questions for the user.
- A pointer to `docs/todo.md` for the live step-by-step status table; do not duplicate that table inside `docs/plan.md`.

## Mission Brief

Before implementation, form a short internal mission brief and write it into `docs/plan.md`:

- Goal: the concrete outcome the user/project expects.
- Required order: the sequence the mission requires, such as baseline review, refactor, tests, then feature work.
- Current behavior: what the code does now and where the main entry points are.
- Public contract: CLI commands, public APIs, file formats, outputs, reports, or other externally observable behavior that can be tested before refactoring.
- Acceptance criteria: observable behaviors that must pass before finishing.
- Test strategy: external-contract characterization tests, golden-master tests, new feature tests, edge cases, and commands to run.
- Refactoring strategy: code smells to address, small slices to commit, and boundaries to preserve.
- Feature commit strategy: one RED/GREEN pair per independent acceptance criterion or feature.
- Risks: data loss, compatibility breaks, ambiguous requirements, flaky tests, missing fixtures, over-constrained tests, or over-large commits.

Do not proceed from the brief to implementation until the user has confirmed `docs/plan.md`.

## Plan Tracking

Use `docs/plan.md` as the source of truth for mission scope, strategy, and contract. Use `docs/todo.md` as the source of truth for per-step execution status, so the larger plan document does not need to be re-read or rewritten on every step.

- Update `docs/plan.md` only when scope, required order, public contract, test strategy, or commit strategy meaningfully changes; re-confirm with the user when that happens.
- For everything else — which step is active, its sub-plan, its verification result, its commit reference — use `docs/todo.md` as described below.

## Step Status Tracking (docs/todo.md)

Keep `docs/todo.md` small and terse; it is read and rewritten far more often than `docs/plan.md`, so its cost should stay low.

- Initialize `docs/todo.md` right after the user confirms `docs/plan.md`, listing each planned step with status `Planned`.
- Read `docs/todo.md` before starting every step, including test, refactoring, feature, discovery, verification, cleanup, and PR-documentation steps.
- Before editing code for a step, update that step's entry with a short sub-plan: files likely to change, tests to run, expected commit boundary, and rollback or compatibility concerns.
- Mark exactly one active step as `In Progress` when work starts.
- Mark the step `Done` only after its verification passes and the intended commit or documented no-commit decision is complete.
- Record verification commands and outcomes immediately after running them.
- Record commit hashes or planned commit titles for each completed step.
- Keep unfinished future steps as `Planned`; do not mark all steps done at the end without incremental updates.
- If the implementation diverges from the confirmed plan in a way that changes scope, order, public API, test strategy, or commit strategy, update `docs/plan.md` first and ask for user confirmation before continuing.

## Safety Net Policy

Build the safety net before broad refactoring or feature work, but do not freeze internal structure unnecessarily.

- Prefer external-contract characterization tests before refactoring: public APIs, CLI output, generated files, reports, API responses, sample input/output, or other behavior visible to a user or caller.
- Add golden-master tests before refactoring when the project has representative sample data, snapshots, CLI output, generated files, API responses, reports, or other observable legacy behavior, unless the user explicitly says golden-master tests are not needed for this mission.
- Capture golden-master outputs from the unrefactored baseline, review that they are deterministic, and commit them before production refactoring begins.
- Use focused unit-level tests before refactoring only through existing public interfaces or stable documented contracts.
- Avoid tests that lock private helpers, temporary data structures, call order, loops, intermediate lists, or implementation details likely to change during refactoring.
- If the current public API is awkward but externally used, preserve it with a compatibility wrapper until the user approves removing or replacing it.
- Use golden masters as regression guards, not as proof that the legacy behavior is correct.
- If a golden master cannot be created, record why and add the strongest feasible external-contract characterization tests before refactoring.
- If the user explicitly authorizes skipping golden-master tests, record that decision and the reason in `docs/plan.md` and rely on the strongest feasible characterization tests instead.
- Do not add golden-master tests after refactoring and present them as proof that the refactor preserved legacy behavior.

## Commit Rhythm

Commit after each meaningful, verified step unless the user says not to commit or the repository rules make committing inappropriate.

- Treat `docs/plan.md` and `docs/todo.md` as working documents, not commit targets: do not commit either as part of normal step, RED/GREEN, refactoring, or cleanup commits.
- Only commit `docs/plan.md` (and `docs/todo.md` if still relevant) when the user explicitly asks to preserve them as repository deliverables.
- Commit focused characterization tests separately from golden-master tests when both are useful.
- Commit golden-master tests before production refactoring starts.
- Commit RED steps when the failing test captures one clear requirement and fails for the expected reason.
- Commit GREEN steps after the smallest implementation passes the targeted test.
- For multiple independent features, create one RED commit and one GREEN commit per feature; three features normally mean six feature commits.
- Commit refactoring steps after tests pass and behavior is preserved.
- Split refactoring commits by one responsibility movement at a time, such as parsing extraction, calculation extraction, aggregation extraction, state synchronization, naming/constants, or duplicate removal.
- Commit final cleanup separately when it only removes duplication, improves names, or updates docs without changing behavior.
- Keep commits small enough for review; avoid combining unrelated test changes, production fixes, refactors, and feature behavior.
- Before every commit, check `git status --short`, inspect the diff, run the narrowest relevant verification, and follow the repository commit-message rules.

## Execution Workflow

1. Analyze and plan.
   - Read mission documents, project rules, current source, tests, sample data, and tooling.
   - Create or update `docs/plan.md` with the mission brief, safety-net strategy, refactoring slices, feature RED/GREEN pairs, verification plan, and commit plan.
   - Ask the user for feedback and explicit confirmation.
   - Stop here until the user confirms the plan.
   - Once confirmed, initialize `docs/todo.md` with the step list from the plan, each marked `Planned`.

2. Establish a safety net.
   - Read `docs/todo.md`, mark this step `In Progress`, and add the detailed safety-net sub-plan before editing tests.
   - Add or strengthen tests before broad refactoring when existing behavior matters.
   - Prefer small deterministic fixtures for focused contract rules and representative project fixtures for golden masters.
   - Cover normal cases, boundary cases, invalid inputs, and regression-prone legacy behavior through public or documented behavior.
   - If the mission asks for golden masters or the code is legacy enough to need them, create and commit those tests before production refactoring, unless the user explicitly authorized skipping them (record that authorization and the reason in `docs/plan.md`).
   - Commit the test safety net after the relevant test command proves the expected RED or characterization result.
   - Update `docs/todo.md` with verification results, commits, and `Done` before starting the next step.

3. Analyze code smells and design pressure.
   - Read `docs/todo.md`, mark this step `In Progress`, and add the detailed analysis/refactoring-slice sub-plan.
   - Look for long functions, large classes, duplicated branches, magic literals, primitive obsession, mutable shared state, mixed responsibilities, and unclear names.
   - Tie each refactoring to a concrete readability, testability, or change-safety benefit.
   - Sketch refactoring slices before editing so each commit can show one understandable movement.
   - If a proposed slice contains several responsibility movements, split it before editing.
   - Update `docs/todo.md` with final slices and `Done` before starting implementation of those slices.

4. Refactor incrementally.
   - Read `docs/todo.md` before each refactoring slice, mark only that slice `In Progress`, and record its detailed sub-plan.
   - Keep behavior stable while wearing the refactoring hat.
   - Separate parsing, validation, domain logic, state mutation, aggregation, persistence, presentation, and external I/O when those responsibilities are mixed.
   - Preserve public APIs and CLI behavior unless the mission explicitly calls for an API change.
   - Keep compatibility wrappers when they reduce migration risk.
   - Commit each refactoring slice after the relevant tests pass.
   - Avoid one large refactoring commit that extracts many responsibilities at once; split by responsibility, not by convenience.
   - Do not add new feature behavior in a refactoring commit.
   - After each slice, update `docs/todo.md` with verification results, commit hash, and `Done` before starting the next slice.

5. Implement required features.
   - Read `docs/todo.md` before each feature RED/GREEN pair, mark only that feature step `In Progress`, and record the detailed RED/GREEN sub-plan.
   - Decompose the mission's feature list into independent acceptance criteria before writing tests.
   - For TDD work, implement each independent feature as its own pair: one RED test commit, then one GREEN implementation commit.
   - If a feature needs several behaviors, prefer a small sequence of RED/GREEN pairs over one broad pair.
   - Add only abstractions that directly support the current feature or remove real duplication.
   - Keep user-facing behavior, output formats, and data contracts aligned with the project documents.
   - Do not bundle multiple independent features into one RED or GREEN commit unless they are inseparable by design; state why if they are inseparable.
   - After each RED and GREEN commit, update `docs/todo.md` with verification results, commit hash, and current status.

6. Handle discoveries separately.
   - Read `docs/todo.md`, add a new discovery step or sub-step, and mark it `In Progress` before changing tests or production code.
   - When tests reveal a bug or data compatibility issue, add or isolate the failing test first.
   - Commit the bug-fix RED test separately when it is meaningful.
   - Commit the production fix separately from broad test additions, feature work, or unrelated refactoring.
   - Keep golden-master updates separate from production fixes unless the changed behavior is intentionally approved.
   - Update `docs/todo.md` with the discovery outcome, verification, commits, and `Done` or `Blocked`.

7. Verify continuously.
   - Read `docs/todo.md`, mark verification `In Progress`, and list the exact commands before running final checks.
   - Run the narrowest relevant test after each meaningful change.
   - Run the full test suite before finishing when feasible.
   - Run formatters, linters, type checks, CLI commands, or app smoke tests when the repository already uses them or the changed surface warrants them.
   - Update `docs/todo.md` with each command result and mark verification `Done`.

8. Finalize review-ready work.
   - Read `docs/todo.md`, mark finalization `In Progress`, and add the `docs/pr.md` sub-plan before writing PR text.
   - Review the diff for accidental churn, unrelated edits, debug prints, brittle tests, stale comments, over-constrained tests, and over-large commits.
   - Create or update `docs/pr.md` with a PR title and detailed PR body before the final response.
   - Include in `docs/pr.md`: title, summary, key changes, commit flow, tests/verification, risks or notes, and reviewer focus points when useful.
   - Make a final cleanup or documentation commit when those changes are distinct from feature behavior.
   - Summarize changed files, behavior added or preserved, commits made, tests run, `docs/pr.md`, and residual risks.
   - Follow repository commit rules exactly for every commit.
   - Update `docs/todo.md` with `docs/pr.md` status, final verification, final commits, and `Done`.

## General Design Guidance

- Let the repository's existing architecture and conventions lead unless they conflict with explicit mission goals.
- Prefer named constants for fixed thresholds, bounds, status codes, layout values, or domain categories.
- Prefer clear loops with early `return` or `break` for candidate-checking logic when that is easier to read than flag-controlled loops.
- Keep pre-refactoring tests focused on external behavior, not private implementation details.
- Add finer unit tests for newly stable internal seams only after the refactoring creates those seams and only when they improve maintainability.
- Avoid speculative frameworks, broad rewrites, and unrelated cleanup.
- Document decisions through clear names and tests first; add comments only for non-obvious domain rules or constraints.

## Common Completion Checklist

- Mission documents and project rules were read or their absence was handled.
- `docs/plan.md` was created or updated after initial analysis.
- The user confirmed docs/plan.md before implementation began.
- docs/todo.md was read and updated at the start and completion of every step; docs/plan.md was updated only when scope or strategy meaningfully changed.
- The required mission sequence was followed or an explicit reason for deviating was recorded in the plan.
- Acceptance criteria are reflected in tests or explicit verification.
- Pre-refactoring tests protect external behavior without unnecessarily freezing internals.
- Golden-master tests were created before refactoring when representative legacy behavior needed preservation, or the user explicitly authorized skipping them with the reason recorded in docs/plan.md.
- Existing behavior needed for compatibility is protected.
- New behavior is implemented and reachable through the expected API, CLI, UI, or workflow.
- Each independent feature has its own RED/GREEN pair unless explicitly inseparable.
- Refactoring improves responsibility boundaries without hiding business rules.
- Refactoring commits are split by responsibility movement, not bundled into one broad rewrite.
- Relevant tests and checks pass using the project's intended environment.
- docs/pr.md contains a ready-to-use PR title and detailed PR body.
- Each meaningful RED, GREEN, refactoring, feature, bug-fix, and cleanup step is committed according to repository rules.
- No commit mixes unrelated test additions, production fixes, feature work, and broad refactoring.
- Final response names what changed, how it was verified, what commits were made, where `docs/plan.md`, `docs/todo.md`, and `docs/pr.md` are, whether the confirmed plan changed, and what risk remains.


