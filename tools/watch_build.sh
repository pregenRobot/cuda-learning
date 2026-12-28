#!/usr/bin/env bash
# Poll project sources and rebuild with Buck on every change, so compile
# failures (including nvcc device-pass errors the language server cannot
# see in host-C++ parse mode) land in VS Code's Problems panel while you
# code. Driven by the "Watch build (Buck)" task in .vscode/tasks.json;
# the [watch] markers delimit one build for its background problemMatcher.
set -u
cd "$(dirname "$0")/.." || exit 1

stamp() {
    find . -path ./buck-out -prune -o -path ./.cache -prune -o -type f \
        \( -name '*.cu' -o -name '*.cuh' -o -name '*.cpp' -o -name '*.h' \
           -o -name '*.hpp' -o -name 'BUCK' -o -name '*.bzl' \) \
        -printf '%T@ %p\n' 2>/dev/null | sort | md5sum | cut -d' ' -f1
}

last=""
while true; do
    cur="$(stamp)"
    if [ "$cur" != "$last" ]; then
        echo "[watch] build started"
        buck2 build root//... 2>&1
        echo "[watch] build finished exit=$?"
        last="$cur"
    fi
    sleep 1
done
