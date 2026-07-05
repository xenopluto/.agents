---
name: make-ut-python
description: Create or improve Python unit tests with pytest using TDD principles. Use when Codex is asked to write Python test code, add unit tests, practice test-first development, cover legacy Python code with tests, choose pytest fixtures or mocks, or review Python tests for TDD/test-smell quality.
---

# Python Unit Tests With TDD

Use this skill to write focused Python test code, usually with `pytest`, following the TDD and xUnit testing guidance from `TDD/TDD_?åÏù¥??pdf`.

## Core Goal

Produce automated tests that are concise, self-checking, repeatable, robust, sufficient, necessary, clear, efficient, specific, independent, maintainable, and traceable.

Prefer tests that check external behavior, not implementation details. A failing test should point to one broken behavior.

## Workflow

1. Inspect the production code, public API, existing tests, and project test conventions before writing tests.
2. Identify the SUT (system under test), its observable behavior, and its DOCs (depended-on components).
3. Choose test cases from three input groups:
   - Good input: normal valid cases.
   - Invalid input: out-of-spec values that should be rejected or handled.
   - Edge cases: boundary, empty, `None`, negative, duplicate, ordering, precision, or unusual-but-valid cases.
4. Write the smallest failing test first when implementing TDD.
5. Add only enough production code to pass the failing test when production changes are requested.
6. Refactor production and test code after green tests, keeping behavior unchanged.
7. Run the narrowest relevant pytest command, then broaden if risk warrants it.

For legacy code, create a failing test for the behavior being changed before editing the production code. If the code is hard to test, introduce seams such as dependency injection, a fake, or a small adapter extraction before broader refactoring.

## Pytest Conventions

Follow local conventions first. If none exist:

- Put tests under `tests/`.
- Name test modules `test_*.py`.
- Name test functions and methods `test_*`.
- Name test classes `Test*`.
- Use pytest `assert` statements rather than unittest-style boilerplate unless the repo already uses `unittest`.
- Group related tests by module, class, feature, or fixture, whichever makes failures easiest to locate.

Useful pytest patterns:

```python
import pytest


def test_adds_two_numbers():
    assert add(1, 2) == 3


def test_rejects_missing_name():
    with pytest.raises(ValueError, match="name"):
        create_user(name="")


@pytest.mark.parametrize(
    "value, expected",
    [
        (1, "one"),
        (2, "two"),
    ],
)
def test_formats_known_values(value, expected):
    assert format_value(value) == expected
```

Use marks deliberately:

- `@pytest.mark.parametrize` for the same behavior over multiple data rows.
- `@pytest.mark.skip` or `skipif` only for unavailable environments or dependencies.
- `@pytest.mark.xfail(strict=True)` for known bugs that should become failures if unexpectedly fixed.
- Register custom marks in `pytest.ini` or the project configuration when adding them.

## Test Shape

Structure tests as Arrange-Act-Assert (Setup-Exercise-Verify, with Teardown when needed):

```python
def test_sends_message_to_email_service(mocker):
    email_service = mocker.Mock()
    mailer = Mailer(email_service)

    mailer.send_message("hello")

    email_service.send_email.assert_called_once_with("hello")
```

Keep one behavior per test. Single assert is a good default, but multiple assertions are acceptable when they verify one coherent result object or state.

Avoid conditional verification logic in tests. Replace `if` checks with direct assertions, guard assertions, parameterized cases, or custom assertions.

## Fixtures

Use fixtures to make setup clear and repeatable:

- Prefer minimal fresh fixtures: create only what the test needs.
- Use shared fixtures only when setup is expensive or logically immutable.
- Place cross-module fixtures in `conftest.py`.
- Use `yield` fixtures for setup and teardown.
- Use `tmp_path` for filesystem tests.
- Use `monkeypatch` for temporary environment, dictionary, attribute, path, or cwd changes.
- Use fixture `params` and readable `ids` when the fixture itself varies.

Example:

```python
@pytest.fixture
def user_repo(tmp_path):
    repo = UserRepository(tmp_path / "users.json")
    yield repo
    repo.close()
```

If a fixture grows large or hides important cause-and-effect, split it, inline the critical setup, or replace it with creation helper functions.

## Test Doubles

Use test doubles to isolate the SUT from slow, nondeterministic, hard-to-create, external, or not-yet-implemented dependencies:

- Dummy: object passed only to satisfy an argument.
- Fake: lightweight working implementation, such as in-memory storage.
- Stub: returns configured values or exceptions.
- Spy: records calls while preserving behavior.
- Mock: verifies expected interaction or indirect output.

Prefer state verification for final observable results. Use behavior verification with mocks only when the interaction itself is the contract, such as sending an email, publishing an event, retrying an API call, or calling an injected collaborator.

With `pytest-mock`, prefer `mocker.patch(...)`, `mocker.patch.object(...)`, `mocker.spy(...)`, and `mocker.stub(...)` over manual monkey-patching. Use `autospec=True` or `spec_set` when practical to catch interface drift.

Patch where the SUT looks up the dependency, not necessarily where the dependency is originally defined.

## Testable Design Choices

When production code changes are allowed, prefer these before complex tests:

- Dependency injection for replaceable DOCs.
- Dependency lookup for legacy systems where injection is too invasive.
- Humble object extraction for GUI, threads, processes, framework adapters, or asynchronous boundaries.
- Test hooks only as a temporary last resort for legacy code, then refactor them away.

Keep test-only logic out of production code. If a test-specific subclass is needed for legacy access, name it clearly in the test layer.

## Assertions

Use assertions that explain intent:

- Compare complete expected objects when that is clearer than checking many fields.
- Write custom assertion helpers for repeated domain checks.
- Use delta assertions when the meaningful result is the before/after difference.
- Add assertion messages only when pytest output would otherwise be ambiguous.

Avoid duplicating production logic in expected values. Precompute explicit expected values in the test data instead.

## Smell Checklist

Before finishing, scan for these issues and fix them:

- Eager test: verifies too many behaviors.
- Mystery guest: important fixture or expected data is hidden far away.
- General fixture: setup contains irrelevant objects or attributes.
- Hard-coded data with unclear causality: expected values cannot be traced to the behavior.
- Indirect testing: tests business logic through unrelated UI/API layers when a direct SUT exists.
- Flexible test: test changes what it verifies based on environment or branches.
- Conditional verification: `if` or loops decide expected outcomes.
- Production logic in test: test reimplements the algorithm being tested.
- Cut-and-paste duplication: repeated setup or assertions should become helpers.
- Assertion roulette: failure does not reveal which behavior broke.
- Erratic test: order, time, random, shared resources, or leaked state affects results.
- Fragile test: overspecified implementation details break tests after harmless changes.
- Manual intervention: test needs manual setup, manual checking, or external services.
- Slow test: unnecessary sleeps, network, real DB, or heavyweight fixtures.

Make random, time, UUIDs, filesystem, network, and external services deterministic with fixtures, fakes, monkeypatching, or mocks.

## Verification Commands

Pick commands from the project tooling. Common pytest commands:

```bash
pytest tests/path/to/test_file.py -q
pytest tests/path/to/test_file.py::test_specific_behavior -q
pytest -k "behavior_keyword" -q
pytest --lf -q
pytest --maxfail=1 -q
pytest --durations=10 -q
```

When adding or changing mocks or fixtures, run at least the affected test module. When touching shared behavior, run the related package or full suite if feasible.

## Additional Pytest Guidance

Use `parametrize` when the arrange-act-assert shape is the same and only the input/output rows vary, especially for boundary tables, equivalence classes, or repeated expected outcomes. Keep unrelated rules in separate tests so a failure still points to one behavior.

Use `xfail(strict=True)` for agreed known gaps, such as validation, edge-case handling, or compatibility behavior that the current code does not implement yet. Add a reason that names the missing behavior, and remove the mark once the implementation is expected to pass.

Do not add a `pytest.fixture` just because another test uses one. Prefer plain helper functions for simple object creation or report rendering. Use fixtures when setup is shared across multiple tests, expensive, needs teardown, or benefits from pytest features such as `tmp_path`, `monkeypatch`, or parametrized fixtures.

Use golden master tests for legacy code when broad behavior must be preserved during refactoring and detailed unit coverage is incomplete. Treat the golden master as a snapshot of current observable behavior, not proof that every behavior is correct.

Golden master flow:

1. Choose representative inputs that exercise normal cases, edge cases, special cases, and important state transitions.
2. Generate the expected output from the current legacy behavior instead of hand-typing it.
3. Review the generated file once, then commit it as a fixture under a test fixture directory.
4. In pytest, render the current output deterministically and compare it with the committed fixture.
5. Update the golden master only when an output change is intentional.

Prefer in-memory rendering plus `Path.read_text()` when possible. If a test must write generated output, use `tmp_path` instead of writing temporary files into the repository tree. Keep the generated-output file separate from the committed golden fixture.

Pick enough input rows, iterations, dates, or events to reveal meaningful transitions. Very short snapshots can miss important behavior; overly long snapshots can become noisy and hard to review.