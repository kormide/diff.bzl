load("@bazel_lib//lib:utils.bzl", "is_external_label", "to_label")
load("@bazel_skylib//lib:partial.bzl", "partial")
load("//diff/private:generated_source_files.bzl", "GeneratedSourceInfo", _generated_source_file_rule = "generated_source_file", _sync_source_files_rule = "sync_source_files")
load("//diff/private:utils.bzl", "label_to_safe_target_name", "source_files_info")
load(":diff.bzl", "diff")

def _generated_source_files(name, files, macro_name):
    # Allow the origin files to be generated easily for tests using partials.
    # The out files by definition must be a source file and cannot be generated.
    for out, origin in files.items():
        if partial.is_instance(origin):
            target = "{}.{}.partial".format(name, label_to_safe_target_name(out))
            partial.call(origin, name = target, out = target + ".in")
            files[out] = target

    files = {to_label(out): origin for out, origin in files.items()}

    package_name = native.package_name()
    for out_label in files:
        if is_external_label(out_label) or out_label.package != package_name:
            fail("""
Error: {} declares a source file that is not in the same package as the target.

{} is not in the package @{}//{}
""".format(macro_name, out, native.repo_name(), native.package_name()))

    (exists, is_directory) = source_files_info(files.keys())
    count = len(exists)

    for i, (out, origin) in enumerate(files.items()):
        # TODO
        out_file_path = "{}/{}".format(out.package, out.name)
        out_label_component = out_file_path.replace("/", "_")
        if exists[i]:
            diff_args = ["--unified"]
            if is_directory[i]:
                diff_args.append("--new-file")
                diff_args.append("--recursive")
            diff(
                name = "{}_patch_{}".format(name, out_label_component),
                srcs = [out, origin],
                patch = "{}_{}.patch".format(name, out_label_component),
                args = ["--unified"] + (["--new-file", "--recursive"] if is_directory[i] else []),
                # source_patch_output_groups = source_patch_output_groups,
                # validate = validate,
                # validation_error_msg = _fix_message(out_file_path, "//{}:{}.preview".format(native.package_name(), name) if preview_target else None, "//{}:{}".format(native.package_name(), name)),
            )

        _generated_source_file_rule(
            # TODO: validation on the out path as a label
            name = "{}_{}".format(name, out_label_component),
            origin = origin,
            out = out_file_path,
            patch = "{}_{}.patch".format(name, out_label_component) if exists[i] else None,
            directory = is_directory[i],
        )

    # out_files = files.keys()
    # origins = files.values()

    # for i in range(len(files)):
    #     if exists[i]:
    #         diff_args = ["--unified"]
    #         if is_directory[i]:
    #             diff_args.append("--new-file")
    #             diff_args.append("--recursive")
    #
    #         diff(
    #             name = "{}_patch_{}".format(name, i),
    #             srcs = [out_files[i], origins[i]],
    #             patch = "{}_{}.patch".format(name, i),
    #             args = diff_args,
    #             # source_patch_output_groups = source_patch_output_groups,
    #             # validate = validate,
    #             # validation_error_msg = _fix_message(out_file_path, "//{}:{}.preview".format(native.package_name(), name) if preview_target else None, "//{}:{}".format(native.package_name(), name)),
    #         )
    #
    # _generated_source_files_rule(
    #     name = name,
    #     origins = origins,
    #     out_paths = {
    #         origins[i]: out_files[i]
    #         for i in range(count)
    #         if exists[i]
    #     },
    #     is_directory = [int(is_dir) for is_dir in is_directory],
    # )

def generated_source_files(name, files):
    _generated_source_files(
        name = name,
        files = files,
        macro_name = "generated_source_files",
    )

def generated_source_file(name, origin, out, sync_mode):
    _generated_source_files(
        name = name,
        files = {
            out: origin,
        },
        macro_name = "generated_source_file",
    )

def _sync_source_files_impl(name, visibility, srcs):
    print(srcs)
    targets = srcs
    if not srcs:
        targets = []
        for r in native.existing_rules().values():
            if r.get("kind") == "generated_source_file":
                targets.append(":{}".format(r.get("name")))

    print(targets)
    _sync_source_files_rule(
        name = name,
        srcs = targets,
    )

sync_source_files = macro(
    implementation = _sync_source_files_impl,
    attrs = {
        "srcs": attr.label_list(allow_empty = True, providers = [GeneratedSourceInfo], doc = ""),
    },
    finalizer = True,
)
