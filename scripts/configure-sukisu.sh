#!/bin/bash
# SPDX-License-Identifier: GPL-2.0
# Configure a SukiSU-Nova build for the MT6893 (chopin/ares) 4.14 tree.
#   sukisu       : builtin-new + syscall table tamper (recommended on 4.14 ARM64)
#   sukisu-susfs : builtin-new + SUSFS inline hooks
set -euo pipefail

config=$1
mode=$2
shift 2

case "$mode" in
    sukisu)
        options=(-e KALLSYMS -e KALLSYMS_ALL -e JUMP_LABEL -e KSU \
                 -e KSU_TAMPER_SYSCALL_TABLE \
                 -d KSU_SUSFS -d KSU_HACK_ARM64_BRANCH_LINK)
        required=('CONFIG_KSU=y' 'CONFIG_KSU_TAMPER_SYSCALL_TABLE=y' \
                  '# CONFIG_KSU_SUSFS is not set')
        ;;
    sukisu-susfs)
        options=(-e KALLSYMS -e KALLSYMS_ALL -e JUMP_LABEL -e KSU -e KSU_SUSFS \
                 -e KSU_SUSFS_INLINE_HOOK \
                 -e KSU_SUSFS_SUS_PATH -e KSU_SUSFS_SUS_MOUNT \
                 -e KSU_SUSFS_SUS_KSTAT -e KSU_SUSFS_SPOOF_UNAME \
                 -e KSU_SUSFS_ENABLE_LOG -e KSU_SUSFS_HIDE_KSU_SUSFS_SYMBOLS \
                 -e KSU_SUSFS_SPOOF_CMDLINE_OR_BOOTCONFIG \
                 -e KSU_SUSFS_OPEN_REDIRECT -e KSU_SUSFS_SUS_MAP \
                 -e KSU_SUSFS_PRIORITY_UID_FILTER \
                 -d KSU_TAMPER_SYSCALL_TABLE -d KSU_HACK_ARM64_BRANCH_LINK)
        required=('CONFIG_KSU=y' 'CONFIG_KSU_SUSFS=y' \
                  'CONFIG_KSU_SUSFS_INLINE_HOOK=y')
        ;;
    *)
        printf 'Unsupported SukiSU build mode: %s\n' "$mode" >&2
        exit 2
        ;;
esac

scripts/config --file "$config" "${options[@]}"
"$@" olddefconfig

for setting in "${required[@]}"; do
    if ! grep -Fxq -- "$setting" "$config"; then
        printf 'Missing required kernel configuration: %s\n' "$setting" >&2
        exit 1
    fi
done
