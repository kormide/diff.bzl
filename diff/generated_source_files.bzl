load("@bazel_lib//lib:utils.bzl", "is_external_label", "to_label")
load("@bazel_skylib//lib:partial.bzl", "partial")
load("//diff/private:generated_source_files.bzl", _generated_source_files_rule = "generated_source_files")
load("//diff/private:utils.bzl", "label_to_safe_target_name", "source_files_info")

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

    out_files = files.keys()
    origins = files.values()
    # missing_outs = [out_files[i] for i in range(count) if not exists[i]]
    # missing_origins = [origins[i] for i in range(count) if not exists[i]]
    # missing_out_file_paths = ["{}/{}".format(out_label.package, out_label.name) for out_label in missing_outs]

    _generated_source_files_rule(
        name = name,
        origins = origins,
        out_paths = {
            origins[i]: out_files[i]
            for i in range(count)
            if exists[i]
        },
        is_directory = [int(is_dir) for is_dir in is_directory],
    )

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
