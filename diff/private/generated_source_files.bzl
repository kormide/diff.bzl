GeneratedSourcesInfo = provider(
    fields = {
        "sources": "",
    },
    doc = "",
)

def _generated_source_files_impl(ctx):
    sources = [
        struct(
            origin = origin,
            out_path = "",
            exists = False,
            patch = None,
            is_directory = False,
        )
        for origin in ctx.files.origins
    ]

    return [
        GeneratedSourcesInfo(
            sources = [source],
        ),
    ]

generated_source_files = rule(
    implementation = _generated_source_files_impl,
    attrs = {
        "origins": attr.label_list(allow_empty = False, allow_files = True, doc = "", mandatory = True),
        "out_paths": attr.string_keyed_label_dict(allow_empty = True, doc = "", mandatory = True),
        "is_directory": attr.int_list(doc = "", mandatory = True, allow_empty = False),
    },
    doc = "",
)
