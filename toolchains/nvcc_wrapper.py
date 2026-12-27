#!/usr/bin/env python3
"""nvcc wrapper for Buck's C++ toolchain.

Buck passes compiler flags via nested @argsfiles, which nvcc cannot read,
and the shared argsfiles also contain host-compiler-only flags. This wrapper
expands the argsfiles, drops the flags nvcc rejects, and execs real nvcc.
"""

import os
import shlex
import sys

NVCC = "/usr/local/cuda/bin/nvcc"

# Flags that appear in Buck's shared argsfiles but nvcc does not accept.
_DROP_EXACT = {"-fdiagnostics-color=always"}
_DROP_PREFIXES = ("-specs=", "-fdiagnostics-color", "-ffile-prefix-map=")


def _expand(args):
    out = []
    for arg in args:
        if arg.startswith("@") and os.path.isfile(arg[1:]):
            with open(arg[1:], encoding="utf-8") as f:
                out.extend(_expand(shlex.split(f.read())))
        else:
            out.append(arg)
    return out


def main():
    args = [
        a
        for a in _expand(sys.argv[1:])
        if a not in _DROP_EXACT and not a.startswith(_DROP_PREFIXES)
    ]
    os.execv(NVCC, [NVCC] + args)


if __name__ == "__main__":
    main()
