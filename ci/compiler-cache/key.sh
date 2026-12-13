#!/usr/bin/env bash
# Run from the project root after checkout. Git already has the digest of
# each input, including the commits of libraries kept in submodules.
set -euo pipefail
pin=$(git rev-parse --verify HEAD:whitefoot.pin)
prefix="whitefoot-v1-$RUNNER_OS-$RUNNER_ARCH-$pin-"
publish=false
if [[ $MAIN_PUSH == true && $(git rev-parse HEAD) == "$GITHUB_SHA" ]]; then
    publish=true
fi
# This decides when to publish. whitefootc checks every record on use,
# including inputs outside this list. The job always runs its own tests.
inputs=$(git ls-tree -r HEAD | LC_ALL=C awk '$1 == "160000" || /[.](wf|wfg|wfm|c|h|mk)$/ || /[[:space:]\/]Makefile$/' | git hash-object --stdin)
{
    echo "prefix=$prefix"
    echo "key=$prefix$inputs"
    echo "publish=$publish"
} >> "$GITHUB_OUTPUT"
