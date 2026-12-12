GeneratedSourceInfo = provider(
    fields = {
        "origin": "",
        "out": "",
        "patch": "",
        "directory": "",
    },
    doc = "",
)

# GeneratedSourcesInfo = provider(
#     fields = {
#         "sources": "",
#     },
#     doc = "",
# )
#
# def _generated_source_files_impl(ctx):
#     sources = [
#         struct(
#             origin = ctx.files.origins[i],
#             out_path = ctx.attr.out_paths.get(ctx.attr.origins[i]),
#             exists = bool(ctx.attr.out_paths.get(ctx.attr.origins[i])),
#             patch = None,
#             is_directory = ctx.attr.is_directory[i] == 1,
#         )
#         for i in range(len(ctx.attr.origins))
#     ]
#
#     return [
#         GeneratedSourcesInfo(
#             sources = sources,
#         ),
#     ]
#
# generated_source_files = rule(
#     implementation = _generated_source_files_impl,
#     attrs = {
#         "origins": attr.label_list(allow_empty = False, allow_files = True, doc = "", mandatory = True),
#         "out_paths": attr.label_keyed_string_dict(allow_empty = True, doc = "", mandatory = True),
#         "is_directory": attr.int_list(doc = "", mandatory = True, allow_empty = False),
#     },
#     doc = "",
# )

def _generated_source_file_impl(ctx):
    # TODO: Also generate the patch?
    return [
        GeneratedSourceInfo(
            origin = ctx.file.origin,
            out = ctx.attr.out,
            patch = ctx.file.patch,
            directory = ctx.attr.directory,
        ),
    ]

generated_source_file = rule(
    implementation = _generated_source_file_impl,
    attrs = {
        "origin": attr.label(allow_single_file = True, mandatory = True, doc = ""),
        "out": attr.string(mandatory = True, doc = ""),
        # TODO accept diff provider?
        "patch": attr.label(allow_single_file = True, doc = ""),
        "directory": attr.bool(mandatory = True, doc = ""),
    },
    doc = "",
)

def _sync_source_files_impl(ctx):
    missing = []
    for src in ctx.attr.srcs:
        info = src[GeneratedSourceInfo]

        if info.patch == None:
            missing.append(info.out)

    valid = ctx.actions.declare_file(ctx.attr.name + ".valid")
    validate_source_files = ctx.actions.declare_file(ctx.attr.name + ".validate_sources.sh")
    ctx.actions.expand_template(
        template = ctx.file._validate_source_files,
        output = validate_source_files,
        is_executable = True,
        substitutions = {
            "%%missing%%": " ".join(missing),
            "%%update_target%%": str(ctx.label),
        },
    )

    ctx.actions.run(
        arguments = [valid.path],
        executable = validate_source_files,
        outputs = [valid],
    )

    exec = ctx.actions.declare_file(ctx.attr.name + ".sh")
    ctx.actions.write(
        output = exec,
        content = """\
#!/usr/bin/env bash

echo "Foobar"
""",
        is_executable = True,
    )

    return [
        OutputGroupInfo(
            _validation = depset([valid]),
        ),
        DefaultInfo(executable = exec),
    ]

sync_source_files = rule(
    implementation = _sync_source_files_impl,
    attrs = {
        "srcs": attr.label_list(allow_empty = True, providers = [GeneratedSourceInfo], mandatory = True, doc = ""),
        "_validate_source_files": attr.label(allow_single_file = True, default = "//diff/private:validate_source_files.tpl.sh"),
    },
    executable = True,
)
