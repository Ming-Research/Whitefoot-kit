# Maintaining Whitefoot-kit

This file is for agents that maintain the kit. Agents that write Whitefoot
programs read [README.md](README.md) instead. This file holds only what is the
kit's own.

## What lives here

- [whitefoot.mk](whitefoot.mk) and [downstream.md](downstream.md): how a
  project gets and pins the compiler. [tests/run.sh](tests/run.sh) checks
  `whitefoot.mk`.
- [tests.mk](tests.mk) and [ci/run-tests.py](ci/run-tests.py): how a project
  names its tests and the cases of its test families, and how its CI runs
  each within a budget and reports it as JUnit XML (downstream.md, "Tests in
  CI"). [tests/ci-check.sh](tests/ci-check.sh)
  checks them.

## Checks

All checks run in CI ([check.yml](.github/workflows/check.yml)), never on a
developer's machine: the tests of `make check` (`mk-check`, `ci-check`) on
Linux and macOS. On Linux, `mk-check` also downloads and checks the newest
release of Whitefoot's `main`. Each test is a target in `TESTS` of the
Makefile, which CI runs by itself; [fast.yml](.github/workflows/fast.yml) runs
only the tests it is given.

## Coverage: the trial

The manual is validated by dictation: code taken from existing repositories
is turned into a task that says only what to write, and fresh Haiku
sessions that read only the manual, the standard library's interfaces and the
task write it, revising from the compiler's rejections. The trial set covers
fifteen categories, one segment each, chosen for coverage, not count:

1. computation and control flow; 2. structs, enums, generics and
capabilities; 3. ownership; 4. references and cursors; 5. storage choice;
6. text and bytes; 7. Result; 8. modules and the standard library;
9. contracts and proofs; 10. host IO; 11. concurrent IO; 12. shared state and
atomic statements; 13. `--par`; 14. an interpreter; 15. a whole
multithreaded program, dictated as requirements only.

Each segment is dictated to three independent sessions. A session succeeds
when its program is accepted within three compilations, its observable
behavior equals the original's, and it read no file other than the manual,
the interfaces and the task; the segment passes when at least two of its
three sessions succeed, since one session's outcome varies too much between
runs to judge the manual. Every segment's
observable output carries its computed results, so a program that only
returns success fails. A change that rewrites a section of the manual reruns
the trial for the categories that section serves; the owner's acceptance
criterion is that every category passes.

A trial result cited in a pull request names the manual revision, the
compiler release, each segment's outcome and the result of each of its
three sessions.
