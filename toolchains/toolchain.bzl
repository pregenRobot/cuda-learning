# toolchains/toolchain.bzl
#
# A C/C++ toolchain like prelude's system_cxx_toolchain, but with a CUDA
# compiler configured: .cu sources in ordinary cxx_library/cxx_binary
# targets are compiled with nvcc (mono style), while .c/.cpp sources and
# linking use the host gcc/g++. Header and link flags from dependencies
# (e.g. //third-party:cccl) are provided by the usual cxx dependency
# machinery, so no per-target genrule is needed.

load("@prelude//cxx:cxx_toolchain_types.bzl", "AsCompilerInfo", "AsmCompilerInfo", "BinaryUtilitiesInfo", "CCompilerInfo", "CudaCompilerInfo", "CxxCompilerInfo", "CxxInternalTools", "CxxPlatformInfo", "DepTrackingMode", "HeaderMode", "LinkerInfo", "LinkerType", "PicBehavior", "ShlibInterfacesMode", "cxx_toolchain_infos")
load("@prelude//cxx:linker.bzl", "is_pdb_generated")
load("@prelude//decls:common.bzl", "buck")
load("@prelude//linking:types.bzl", "LinkStyle", "LtoMode")

def _run_info(args):
    return None if args == None else RunInfo(args = [args])

def _binary_utility(ctx, name):
    return RunInfo(args = [getattr(ctx.attrs, name, None) or name])

def _impl(ctx):
    c_info = CCompilerInfo(
        compiler = _run_info(ctx.attrs.compiler),
        compiler_type = ctx.attrs.compiler_type,
        compiler_flags = cmd_args(ctx.attrs.c_flags),
        preprocessor_flags = [],
        supports_content_based_paths = False,
    )
    cxx_info = CxxCompilerInfo(
        compiler = _run_info(ctx.attrs.cxx_compiler),
        compiler_type = ctx.attrs.compiler_type,
        compiler_flags = cmd_args(ctx.attrs.cxx_flags),
        preprocessor_flags = [],
        supports_two_phase_compilation = False,
        supports_content_based_paths = False,
    )
    cuda_info = CudaCompilerInfo(
        compiler = ctx.attrs.cuda_compiler[RunInfo],
        compiler_type = ctx.attrs.compiler_type,
        compiler_flags = cmd_args(ctx.attrs.cuda_flags),
        preprocessor_flags = [],
        supports_content_based_paths = False,
    )

    linker_type = LinkerType("gnu")
    return [
        DefaultInfo(),
    ] + cxx_toolchain_infos(
            platform_name = "linux-x86_64",
            internal_tools = ctx.attrs.internal_tools[CxxInternalTools],
            linker_info = LinkerInfo(
                linker = _run_info(ctx.attrs.linker),
                linker_flags = ctx.attrs.link_flags,
                post_linker_flags = ctx.attrs.post_link_flags,
                archiver = _run_info("ar"),
                archiver_type = "gnu",
                archiver_supports_argfiles = True,
                generate_linker_maps = False,
                lto_mode = LtoMode("none"),
                type = linker_type,
                link_binaries_locally = True,
                link_libraries_locally = True,
                archive_objects_locally = True,
                use_archiver_flags = True,
                static_dep_runtime_ld_flags = [],
                static_pic_dep_runtime_ld_flags = [],
                shared_dep_runtime_ld_flags = [],
                independent_shlib_interface_linker_flags = [],
                shlib_interfaces = ShlibInterfacesMode("disabled"),
                link_style = LinkStyle("static"),
                link_weight = 1,
                binary_extension = "",
                object_file_extension = "o",
                shared_library_name_default_prefix = "lib",
                shared_library_name_format = "{}.so",
                shared_library_versioned_name_format = "{}.so.{}",
                static_library_extension = "a",
                is_pdb_generated = is_pdb_generated(linker_type, ctx.attrs.link_flags),
            ),
            bolt_enabled = False,
            binary_utilities_info = BinaryUtilitiesInfo(
                nm = _binary_utility(ctx, "nm"),
                objcopy = _binary_utility(ctx, "objcopy"),
                objdump = _binary_utility(ctx, "objdump"),
                ranlib = _binary_utility(ctx, "ranlib"),
                strip = _binary_utility(ctx, "strip"),
                dwp = None,
            ),
            cxx_compiler_info = cxx_info,
            c_compiler_info = c_info,
            cuda_compiler_info = cuda_info,
            as_compiler_info = AsCompilerInfo(
                compiler = _run_info(ctx.attrs.compiler),
                compiler_type = ctx.attrs.compiler_type,
                supports_content_based_paths = False,
            ),
            asm_compiler_info = AsmCompilerInfo(
                compiler = _run_info(ctx.attrs.compiler),
                compiler_type = ctx.attrs.compiler_type,
            ),
            header_mode = HeaderMode("symlink_tree_only"),
            cpp_dep_tracking_mode = DepTrackingMode("makefile"),
            cuda_dep_tracking_mode = DepTrackingMode("none"),
            pic_behavior = PicBehavior("supported"),
            use_dep_files = True,
    )

cuda_cxx_toolchain = rule(
    impl = _impl,
    attrs = {
        "c_flags": attrs.list(attrs.arg(), default = []),
        "compiler": attrs.string(default = "gcc"),
        "compiler_type": attrs.string(default = "gcc"),
        "cuda_compiler": attrs.exec_dep(providers = [RunInfo]),
        "cuda_flags": attrs.list(attrs.arg(), default = []),
        "cxx_compiler": attrs.string(default = "g++"),
        "cxx_flags": attrs.list(attrs.arg(), default = []),
        "internal_tools": attrs.exec_dep(providers = [CxxInternalTools], default = "prelude//cxx/tools:internal_tools"),
        "link_flags": attrs.list(attrs.arg(), default = []),
        "linker": attrs.string(default = "g++"),
        "nm": attrs.option(attrs.string(), default = None),
        "objcopy": attrs.option(attrs.string(), default = None),
        "objdump": attrs.option(attrs.string(), default = None),
        "post_link_flags": attrs.list(attrs.arg(), default = []),
        "ranlib": attrs.option(attrs.string(), default = None),
        "strip": attrs.option(attrs.string(), default = None),
        "_target_os_type": buck.target_os_type_arg(),
    },
    is_toolchain_rule = True,
)
