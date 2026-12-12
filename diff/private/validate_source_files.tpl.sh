#!/usr/bin/env bash

set -o errexit -o nounset -o pipefail

missing="%%missing%%"
update_target="%%update_target%%"
# patches="%%patches%%"

missing=( $missing )

if ((${#missing[@]} > 0)); then
    echo -e "Missing files (${#missing[@]}):\n"
    printf '%s\n' "${missing[@]}"
    echo ""

    echo -e "To create missing files, run:\n"
    echo "bazel run ${update_target} --norun_validations"
    echo ""

    exit 1
fi


touch "$1"
exit 0
