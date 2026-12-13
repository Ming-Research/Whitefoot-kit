#!/usr/bin/env bash
# A hosted Linux build runs clang and links with LLD. The general LLVM
# installer also brings in the debugger, language server and development kit.
set -euo pipefail
major=$1
[[ $major =~ ^[1-9][0-9]*$ ]] || { echo "Invalid LLVM major: $major" >&2; exit 1; }

if [[ ! -x /usr/bin/clang-$major || ! -x /usr/bin/ld.lld-$major ]]; then
    source /etc/os-release
    base=/etc/apt/sources.list.d/ubuntu.sources
    if [[ ! -f $base ]]; then base=/etc/apt/sources.list; fi
    dir=$(mktemp -d)
    trap 'rm -rf "$dir"' EXIT
    # APT reads the key as its own user. Only this source uses it.
    chmod 755 "$dir"
    curl -fsSL --retry 3 -o "$dir/llvm.asc" https://apt.llvm.org/llvm-snapshot.gpg.key
    echo "deb [signed-by=$dir/llvm.asc] https://apt.llvm.org/${VERSION_CODENAME:?}/ llvm-toolchain-$VERSION_CODENAME-$major main" > "$dir/llvm.list"
    # Leave the runner's other package sources and their indexes alone.
    apt=(sudo apt-get -o "Dir::Etc::sourcelist=$base" -o "Dir::Etc::sourceparts=$dir")
    "${apt[@]}" -o APT::Update::Error-Mode=any --no-list-cleanup update
    "${apt[@]}" install -y --no-install-recommends "clang-$major" "lld-$major"
fi

for tool in clang ld.lld; do
    sudo ln -sf "/usr/bin/$tool-$major" "/usr/bin/$tool"
    "/usr/bin/$tool" --version
done
