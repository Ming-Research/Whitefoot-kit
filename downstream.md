# Building with a Whitefoot release

The rules every project written in Whitefoot follows to build with the
Whitefoot compiler: Snowghost-wf, Halo-wf and Firn-wf, and any later one. A
project's AGENTS.md links here instead of repeating them, and keeps only what
is its own. The decisions behind them are Whitefoot's
[downstream releases](https://github.com/Ming-Research/Whitefoot/blob/main/design/decisions/development/releases.md).

## The pin

- `whitefoot.pin` at the project's root holds exactly one line,
  `release = wf-<12 hex digits>`, naming a release of a commit on
  Whitefoot's `main`. On a work branch it may instead name an experiment
  release, `release = wf-exp-<12 hex digits>`, of an unmerged Whitefoot
  commit ([Trying an unmerged change](#trying-an-unmerged-whitefoot-change)).
- The project builds with exactly the pinned release. It never vendors
  Whitefoot's source and never takes Whitefoot as a submodule.
- `make compiler` ([whitefoot.mk](whitefoot.mk)) downloads the release's
  `whitefootc` for this host, Linux x86-64 or macOS arm64, from
  `https://github.com/Ming-Research/Whitefoot/releases/download/<release>/`,
  checks it against the release's `SHA256SUMS` and checks that the manifest
  `whitefoot-release.json` names the pinned release and commit. The
  compiler builds programs with `/usr/bin/clang`, and on Linux links them
  with `ld.lld`, so a host installs both.
- On Linux, `/usr/bin/clang` must be the LLVM major the release's compiler
  was built with, which the manifest names as `linux_llvm_major`. The
  compiler fixes the forms its build's clang accepts, and another major can
  refuse them: clang 22 refuses the `llvm.coro.end` of a compiler built
  against clang 18.
  - A CI job on a hosted runner runs `make toolchain` before it builds. That
    installs the major from apt.llvm.org and makes it `/usr/bin/clang` and
    `ld.lld`.
  - A host that keeps its own toolchain, such as the shared 14900K runner,
    runs `make toolchain-check`, which refuses another major.
  - A release from before Whitefoot pinned its LLVM names no major, and any
    clang passes. Moving the pin to a release with another major moves the
    project's clang in the same change.
- Every target the compiler builds depends on `whitefoot.pin` as well as on
  the compiler, so moving the pin rebuilds it.
- A release is removed 30 days after it is published unless it is the newest
  release of Whitefoot's `main`. A pin whose release is gone gets it made
  again with the command `make compiler` prints:
  `gh workflow run compiler-release.yml -R Ming-Research/Whitefoot -f commit=<hash>`.

## Reading the language

The pinned Whitefoot commit defines the language. After `make compiler`,
`build/whitefoot/<release>/language/` contains the normative specification
`spec/kernel-spec.md`, the standard library's interfaces
`lib/std/<module>/module.wfm` and its module list `lib/std/modules.wfg`, and
the language manual `docs/manual/` when the release has one, all at the same
commit as the compiler. Including `whitefoot.mk` exports
`WHITEFOOT_LANGUAGE` pointing to this directory.

Releases older than `wf-5dd90db143b1` carry no language package. Read the
language in the Whitefoot repository at the `commit` field of
`build/whitefoot/<release>/whitefoot-release.json`. For example:

```sh
gh api 'repos/Ming-Research/Whitefoot/contents/spec/kernel-spec.md?ref=<commit>' \
  -H 'Accept: application/vnd.github.raw'
```

Use the same command for `lib/std/modules.wfg` and each
`lib/std/<module>/module.wfm`, or `git show <commit>:<path>` in a local
Whitefoot clone.

## Main pins a main release

A revision merged into the project's `main` pins a release `wf-<12 hex>` of a
commit on Whitefoot's `main`, never an experiment release. `make pin-ready`
refuses an experiment pin; the project's readiness workflow runs it on ready
pull requests and on `main`, after its design-tree check.

## Trying an unmerged Whitefoot change

A change the project needs in Whitefoot is made in Whitefoot, under
Whitefoot's AGENTS.md, as a branch and pull request there. While that pull
request is open, a project work branch tries it in CI, by pinning an
experiment release of the pull request's head, `release = wf-exp-<12 hex>`,
published with
`gh workflow run compiler-release.yml -R Ming-Research/Whitefoot -f commit=<hash> -f experiment=true`;
the commit's own gate run must have passed. Nothing is built or checked on a
developer's own machine.

Before the branch is ready, the change is on Whitefoot's `main` and the pin
names its release.

When a missing Whitefoot feature would bend the project's implementation or
architecture, add the feature to Whitefoot instead of working around it.
State the gap as its minimal semantic example, apart from the code that
exposed it, and record it as a backlog item with a priority on the status
board, in the Whitefoot area that owns that work and linked from the
project's item it blocks, until Whitefoot resolves it. A problem
that belongs to the project alone is fixed in the project, not by
generalizing the language.

## Tests in CI

Each project names its tests the same way, so that its CI, its people and the
engine of wf-agents ask for a test by one name.

- A test is a target of the project's Makefile, listed in its `TESTS`. The
  Makefile includes [tests.mk](tests.mk) after `whitefoot.mk`; `make
  tests-list` then prints the tests, one a line. The download of the
  compiler and the toolchain are not tests: they are steps a job takes
  before its tests.
- A test may also be one case of a family: a target that runs a whole suite
  and can run one case of it, such as one test of a cargo test program or
  one unit of a test suite. The Makefile lists the families in
  `TEST_FAMILIES`, words of the form `PATTERN=TARGET`, for example
  `TEST_FAMILIES := network::*=network-case redis-suite/unit/*=redis-unit`.
  Only `*` is special in a pattern, and it matches any characters, `/` and
  `:` among them. `make tests-families` prints the families, one per line.
  A name in `TESTS` is always that test, run whole, so every name that works
  today keeps working. Any other name that matches one family's pattern runs
  as `make TARGET TEST_NAME=<the name as given>`, a make of its own for each
  name. The target reads the name, best as `"$$TEST_NAME"` in its recipe,
  strips its own prefix, and runs only that case. A name that matches the
  patterns of two different targets names no test.
- CI runs each test by itself, as `make <test>`, through
  [ci/run-tests.py](ci/run-tests.py), which prints what the test prints and
  writes what became of it as JUnit XML: a testcase named exactly as it was
  asked for, with its time, and, where it failed, the end of what it printed.
  A step of a job calls it with the job's tests, and the environment names
  the file and the testsuite: `TESTS_JUNIT`, a file named by the job's name;
  `TESTS_SUITE`, the job's name; `TESTS_STOP`, how long one test may run, in
  seconds; `TESTS_BUDGET` (or `--budget`), how long all the tests of the call
  may run together, in seconds. The tests run in the order given. When the
  budget is used up, the test running then is stopped like a test past its
  stop (TERM to its process group, KILL 10 seconds later). It is an `error`
  whose message begins `stopped: the fast check's time ran out`. Each test
  not started yet is `skipped`, with a message that begins `not run: the
  fast check's time was used up`. Either makes the step fail. The job's last
  step, `ci/run-tests.py --end "$STATUS"` with the job's status,
  says in the same file a step other than the tests that failed.
- The workflow that checks a pull request and every push, `check.yml`, is
  the project's full workflow. It also runs by hand with the inputs `commit`
  (the commit to test), `call` (a value its run's name holds) and
  `test_stop`, and gathers every job's file in the artifact `test-results`.
  A push to a branch the engine makes (`work-…`, `wf-try/…`) runs nothing:
  the engine runs what it needs by hand.
- `fast.yml` runs, by hand only, the tests its input `tests` names, one a
  line, on the given `commit`: each by itself, with only the setup the named
  tests need. A name no test has is said in the log and runs nothing. Its
  input `budget_seconds` is the budget of the named tests; where it is empty,
  a variable at the top of the workflow gives the default. The Test step and
  the job each have a `timeout-minutes` of their own, longer than the budget,
  so a stuck script still ends. The job that only merges the JUnit files,
  where there is one, runs on GitHub's `ubuntu-24.04`, not on the owner's
  machine.
- For local builds, keep the work's compiler cache between runs. Use
  `make toolchain-check` on the owner's machine. On a GitHub runner use
  `make toolchain`. A test that needs root runs only on GitHub.
  `fast.yml` runs only by dispatch. An engine request supplies `runner`,
  the self-hosted label or `github` for Ubuntu 24.04.
- The project's `wf-agents.toml` declares these workflows, its tests and its
  heavy commands to the engine; `project.test_names` says that a test is
  named by its target.

## Share the compiler cache

List the local runner first and `github` second in `ci.fast.runners`.
For a new project, keep the same test step and JUnit output for both
runners. After the engine has picked a runner, the fast job can start
like this. A self-hosted runner keeps only the compiler records in its
own checkout. A project that already keeps a directory for each work
can use that instead.

```yaml
runs-on: ${{ inputs.runner == 'github' && 'ubuntu-24.04' || fromJSON(format('["self-hosted","{0}"]', inputs.runner)) }}
steps:
  - uses: actions/checkout@v4
    with:
      ref: ${{ inputs.commit }}
      submodules: true
      clean: false
      persist-credentials: false
  - if: runner.environment == 'self-hosted'
    run: |
      git clean -ffdxq -e /build/whitefoot-cache/
      git submodule foreach --quiet --recursive git clean -ffdxq
      make toolchain-check
  - if: runner.environment == 'github-hosted'
    uses: ./whitefoot-kit/ci/compiler-cache
  - if: runner.environment == 'github-hosted'
    run: make toolchain
```

Use the same cache action in the default branch's hosted build before
its normal compilation. For a fast build with a separate make target,
pass the target as `warm` in a push job instead. Dispatches and pull
requests never write the shared cache.

The default path is `build/whitefoot-cache`. Give this directory to
`whitefootc --cache`. Set `path` for other directories, one per line.
Keep compiler downloads, test results and machine settings out of the
cache. Use one writer for each set of paths. A warm job runs its make
targets only on a miss.
A repository that checks out older kit revisions can use the action at
a fixed commit of Ming-Research/Whitefoot-kit instead.

Only a successful default-branch push job saves records. A dispatch
on that same branch only reads. For a given platform, compiler pin and
set of paths, a change in Whitefoot sources, C inputs, makefiles or
submodule revisions gives the build a new key. On a miss the action
restores the latest compatible archive, if any. The compiler checks the
contents before reuse. A missing archive leaves a normal cold build.

## Upgrading Whitefoot

The owner periodically has an agent move every project to the latest
Whitefoot. For each project:

1. Take the Whitefoot `main` commit to adopt; its gate must have passed. If
   it has no release `wf-<12 hex>`, or the release was removed, make it:
   `gh workflow run compiler-release.yml -R Ming-Research/Whitefoot -f commit=<hash>`.
   A commit that itself changes `.github/workflows` cannot be released;
   take the one after it.
2. On a work branch, set `whitefoot.pin` to `release = wf-<hash>`, and move
   the `whitefoot-kit` submodule to the newest commit on this repository's
   `main` if it has moved.
3. Read what changed between the old and new pinned commits that can affect
   the project: Whitefoot's `spec/log.md` and the specification, the
   standard library's interfaces, and the compiler's diagnostics.
4. Adapt the project to the new language and compiler without weakening any
   check.
5. Run the project's CI (`make check`). The upgrade requires no separate
   benchmark. If a performance task calls for a comparison, follow the
   project's `AGENTS.md` to run its benchmarks in CI with the old and new
   compilers. Report the difference in that task.
6. Open the pull request naming both Whitefoot commits, both specification
   versions and every change the project needed.

## Review items

The project's review checklist includes these:

- A moved pin or submodule names the adopted revisions and why.
- A revision bound for `main` pins a Whitefoot release of a commit on
  Whitefoot's `main`, never an experiment release `wf-exp-`, and submodule
  commits on their repositories' `main`; the project's checks pass with them.
- No Whitefoot source is vendored; Whitefoot enters only through
  `whitefoot.pin`.

## Changing this repository

A change to the shared rules, to `whitefoot.mk`, `tests.mk` or
`ci/run-tests.py` is made here, once, in a pull request whose checks pass.
Each project then moves its `whitefoot-kit` submodule to the new commit,
together with its next pin move or on its own:

```sh
git -C whitefoot-kit fetch origin && git -C whitefoot-kit checkout <commit>
git add whitefoot-kit
```

A project's branch that needs a kit change not yet merged points its
submodule at the commit of the kit's branch, pushed already, and its checks
run with it. The kit's pull request is merged with a merge commit, never
squashed or rebased, so that the branch's commit stays in the history of the
kit's `main` and the project's submodule may keep pointing at it; the
project's branch merges after the kit's.
