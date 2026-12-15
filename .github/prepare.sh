#!/usr/bin/env bash

if [ ! -f feeds.conf ]; then
    echo "Executed from a wrong directory ($PWD) - must be inside Entware repository!" >&2
    exit 1
fi

#shellcheck disable=SC2155
readonly ROOT_DIR="$(readlink -f "$(dirname "${BASH_SOURCE[0]}")/../")"

if [ -f "$ROOT_DIR/entware.config" ]; then
    echo "Appending to .config:"
    tee -a .config < "$ROOT_DIR/entware.config"
fi

if [ -d "$ROOT_DIR/.overrides" ]; then # better to use patches instead!
    cp -rfv "$ROOT_DIR/.overrides"/. .
fi

# Remove duplicated arguments (to prevent double patching)
mapfile -t args < <(printf '%s\n' "$@" | awk '!seen[$0]++')

# Patch packages that have a patch file
for arg in "${args[@]}"; do
    if [ -f "$ROOT_DIR/.patches/$arg.patch" ]; then
        if grep -Fq "a/package/" "$ROOT_DIR/.patches/$arg.patch"; then # patch core package
            git -v "$ROOT_DIR/.patches/$arg.patch"
        else # patch packages feed
            git -C feeds/packages apply -v "$ROOT_DIR/.patches/$arg.patch"
        fi
    fi

    # Special cases
    case "$arg" in
        transmission)
            if [[ $# -ne 1 ]]; then
                echo "Transmission 4.1+ cannot be compiled together with other packages!" >&2
                exit 1
            fi

            git apply -v "$ROOT_DIR/.patches/transmission-entware.patch"
            make defconfig
            echo "transmission" > .cache_key # different build of tools and toolchain!
        ;;
    esac
done
