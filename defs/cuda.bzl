def cuda_binary(name, srcs, copts = [], linker_flags = []):
    obj_deps = []
    for src in srcs:
        base = name + "_" + src.replace("/", "_").replace(".", "_")
        obj_name = base + "_obj"
        lib_name = base + "_lib"
        flags = " ".join(copts)

        native.genrule(
            name = obj_name,
            srcs = [src],
            out = src.replace(".cu", ".o"),
            cmd = "/usr/local/cuda/bin/nvcc -c -Xcompiler -fPIC " + flags + " $SRCS -o $OUT",
        )

        native.prebuilt_cxx_library(
            name = lib_name,
            static_lib = ":" + obj_name,
            preferred_linkage = "static",
            header_only = False,
        )
        obj_deps.append(":" + lib_name)

    native.cxx_binary(
        name = name,
        deps = obj_deps,
        linker_flags = [
            "-L/usr/local/cuda/lib64",
            "-lcudart",
            "-lstdc++",
        ] + linker_flags,
    )
