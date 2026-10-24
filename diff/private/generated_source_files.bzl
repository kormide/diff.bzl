GeneratedSourcesInfo = provider(
    fields = {
        "sources": "",
    },
    doc = "",
)

def _generated_source_files_impl(ctx):
    sources = [
        struct(
            origin = ctx.files.origins[i],
            out_path = ctx.attr.out_paths.get(ctx.attr.origins[i]),
            exists = bool(ctx.attr.out_paths.get(ctx.attr.origins[i])),
            patch = None,
            is_directory = False,
        )
        for i in range(len(ctx.attr.origins))
    ]

    return [
        GeneratedSourcesInfo(
            sources = sources,
        ),
    ]

generated_source_files = rule(
    implementation = _generated_source_files_impl,
    attrs = {
        "origins": attr.label_list(allow_empty = False, allow_files = True, doc = "", mandatory = True),
        "out_paths": attr.label_keyed_string_dict(allow_empty = True, doc = "", mandatory = True),
        "is_directory": attr.int_list(doc = "", mandatory = True, allow_empty = False),
    },
    doc = "",
)
