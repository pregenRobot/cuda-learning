# defs/cuda.bzl

def cuda_binary(name, srcs, copts = [], linker_flags = [], deps = []):
    obj_deps = []

    # Expand -I include flags and -D defines from all dependencies (e.g., //third-party:cccl)
    dep_flags = " ".join(["$(cxxppflags {})".format(d) for d in deps])
    flags = " ".join(copts)

    for src in srcs:
        base = name + "_" + src.replace("/", "_").replace(".", "_")
        obj_name = base + "_obj"
        lib_name = base + "_lib"

        native.genrule(
            name = obj_name,
            srcs = [src],
            out = src.replace(".cu", ".o"),
            cmd = "/usr/local/cuda/bin/nvcc -c -Xcompiler -fPIC " + dep_flags + " " + flags + " $SRCS -o $OUT",
        )

        native.prebuilt_cxx_library(
            name = lib_name,
            static_lib = ":" + obj_name,
            preferred_linkage = "static",
            header_only = False,
            exported_deps = deps,
        )
        obj_deps.append(":" + lib_name)

    native.cxx_binary(
        name = name,
        deps = obj_deps + deps,
        linker_flags = [
            "-L/usr/local/cuda/lib64",
            "-lcudart",
            "-lstdc++",
        ] + linker_flags,
    )
