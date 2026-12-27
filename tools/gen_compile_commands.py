#!/usr/bin/env python3
"""Generate compile_commands.json at the repo root from Buck targets.

Buck's compilation-database BXL emits one entry per compiled source, but
with a wrapper executable and nested @argsfiles that editors cannot read.
This script expands the argsfiles, unwraps the nvcc wrapper, drops
host-only flags, and writes a plain compile_commands.json. Any target you
add (including new third-party deps via deps=) shows up after re-running
this script; VS Code also re-runs it on folder open (see .vscode/tasks.json).
"""

import json
import os
import shlex
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NVCC = "/usr/local/cuda/bin/nvcc"
_DROP_EXACT = {"-fdiagnostics-color=always"}
_DROP_PREFIXES = ("-specs=", "-fdiagnostics-color", "-ffile-prefix-map=")


def _expand(args, base):
    out = []
    for arg in args:
        if arg.startswith("@"):
            path = arg[1:]
            if not os.path.isabs(path):
                path = os.path.join(base, path)
            if os.path.isfile(path):
                with open(path, encoding="utf-8") as f:
                    out.extend(_expand(shlex.split(f.read()), base))
                continue
        out.append(arg)
    return out


def main():
    subprocess.run(["buck2", "build", "root//..."], cwd=ROOT, check=True)
    proc = subprocess.run(
        [
            "buck2",
            "bxl",
            "prelude//cxx/tools/compilation_database.bxl:generate",
            "--",
            "--targets",
            "root//...",
        ],
        cwd=ROOT,
        check=True,
        capture_output=True,
        text=True,
    )
    db_path = proc.stdout.strip().splitlines()[-1]
    if not os.path.isabs(db_path):
        db_path = os.path.join(ROOT, db_path)
    with open(db_path, encoding="utf-8") as f:
        db = json.load(f)

    entries = []
    for entry in db:
        args = _expand(entry["arguments"], entry["directory"])
        # Unwrap toolchain wrapper scripts back to the real compiler.
        if args and os.path.basename(args[0]).startswith("nvcc_wrapper"):
            args[0] = NVCC
        args = [
            a
            for a in args
            if a not in _DROP_EXACT and not a.startswith(_DROP_PREFIXES)
        ]
        # nvcc implicitly knows its toolkit headers; editors parsing this
        # file do not, so make that include path explicit.
        cuda_include = os.path.join(os.path.dirname(os.path.dirname(NVCC)), "include")
        if cuda_include not in args:
            args[1:1] = ["-isystem", cuda_include]
        # The database is editor-only (Buck builds from its own actions),
        # so spell the GPU arch the clang way for clangd.
        args = [
            "--cuda-gpu-arch=" + a.split("=", 1)[1] if a.startswith("-arch=") else a
            for a in args
        ]
        # clangd does not index -isystem headers for completion /
        # auto-include. Present Buck's header trees as ordinary -I so
        # third-party symbols (e.g. thrust::host) become completable.
        args = [
            "-I" if (a == "-isystem" and i + 1 < len(args) and "buck-headers" in args[i + 1]) else a
            for i, a in enumerate(args)
        ]
        entries.append(
            {"directory": entry["directory"], "file": entry["file"], "arguments": args}
        )

    out_path = os.path.join(ROOT, "compile_commands.json")
    if os.path.islink(out_path):
        os.unlink(out_path)
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(entries, f, indent=2)
    print(f"Wrote {out_path} ({len(entries)} entries)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
