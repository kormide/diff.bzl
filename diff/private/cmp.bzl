"""Implements the cmp rule."""

load(":utils.bzl", "readable_path")

DIFFUTILS_TOOLCHAIN_TYPE = "@diff.bzl//diff/toolchain:execution_type"

def _validate(ctx, error_message):
    cmp_valid_file = ctx.actions.declare_file(ctx.outputs.out.path + ".valid")
    ctx.actions.run_shell(
        inputs = [ctx.outputs.out],
        outputs = [cmp_valid_file],
        # assert that the cmp output is empty
        command = """
        touch {}
        if [ -s {} ]; then
            echo "{}" >&2
            exit 1
        fi
        """.format(cmp_valid_file.path, ctx.outputs.out.path, error_message),
    )
    return cmp_valid_file

def _cmp_rule_impl(ctx):
    CMP_BIN = ctx.toolchains[DIFFUTILS_TOOLCHAIN_TYPE].diffutilsinfo.cmp_bin

    if len(ctx.attr.srcs) != 2:
        fail("error: srcs attr of cmp rule must contain exactly two targets")

    command = """\
CMP=$({cmp} {args} {file1} {file2})
CODE=$?
if (( $CODE == 0 )); then
    touch {out}
elif (( $CODE == 1 )); then
    echo "$CMP" > {out}
else
    exit $CODE
fi
""".format(
        cmp = CMP_BIN.path,
        args = " ".join(ctx.attr.args),
        file1 = ctx.files.srcs[0].path,
        file2 = ctx.files.srcs[1].path,
        out = ctx.outputs.out.path,
    )

    outputs = [ctx.outputs.out]

    ctx.actions.run_shell(
        inputs = ctx.files.srcs,
        outputs = outputs,
        command = command,
        mnemonic = "DiffutilsCmp",
        progress_message = "Cmping %{input} to %{output}",
        tools = [CMP_BIN],
        toolchain = DIFFUTILS_TOOLCHAIN_TYPE,
    )

    validation_outputs = []

    if ctx.attr.validate:
        # Show a command to replace the first file if it's a source file.
        # NB: the error message we print here allows the user to be in any working directory.
        replace_msg = ""
        if ctx.files.srcs[0].is_source:
            replace_msg = """
To replace {file1}, run:

(cd \\$(bazel info workspace); cp {file2} {file1})""".format(file1 = ctx.files.srcs[0].path, file2 = readable_path(ctx.files.srcs[1]))

        validation_error_msg = ctx.attr.validation_error_msg if ctx.attr.validation_error_msg else """\
ERROR: cmp command exited with non-zero status.
{}
""".format(replace_msg)

        validation_outputs.append(_validate(ctx, validation_error_msg))

    return [
        DefaultInfo(files = depset(outputs)),
        OutputGroupInfo(
            _validation = depset(validation_outputs),
        ),
    ]

cmp_rule = rule(
    implementation = _cmp_rule_impl,
    attrs = {
        "args": attr.string_list(
            doc = """\
              Additional arguments to pass to the cmp command.
            """,
            default = [],
        ),
        "srcs": attr.label_list(allow_files = True),
        "out": attr.output(
            doc = """\
              The output of cmp is written to this file.
            """,
            mandatory = True,
        ),
        "validate": attr.bool(
            doc = """\
              Whether to treat non-empty cmp output (exit 1) as a build validation failure.

              An individual Bazel invocation can run with --norun_validations to skip this behavior.
            """,
            default = False,
        ),
        "validation_error_msg": attr.string(
            doc = "Override the message output to the stdout of the failing validation action when the files differ",
        ),
    },
    toolchains = [DIFFUTILS_TOOLCHAIN_TYPE],
)
