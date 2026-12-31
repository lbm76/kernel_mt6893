#!/bin/sh
# SPDX-License-Identifier: GPL-2.0
# Fetch SukiSU-Nova (builtin-new by default) into .sukisu/KernelSU, wire it
# into drivers/kernelsu, and adapt the 4.14 SUSFS hook symbol names used by
# this tree to the ABI exported by SukiSU-Nova builtin-new.
set -eu

cd "$(dirname "$0")/.."
state="$PWD/.sukisu"
ref="${SUKISU_REF:-builtin-new}"
upstream="${SUKISU_REPO:-https://github.com/SukiSU-Nova/SukiSU-Nova.git}"

# Only touch the SukiSU checkout; never remove unrelated files under .sukisu.
mkdir -p "$state"
rm -rf "$state/KernelSU"
mkdir -p "$state/KernelSU"
git -C "$state/KernelSU" init --quiet
git -C "$state/KernelSU" remote add origin "$upstream"
git -C "$state/KernelSU" fetch --depth 1 origin "$ref"
git -C "$state/KernelSU" checkout --quiet --detach FETCH_HEAD
commit=$(git -C "$state/KernelSU" rev-parse HEAD)
printf 'SukiSU Nova %s resolved to %s\n' "$ref" "$commit"
printf '%s\n' "$commit" > "$state/commit"

ln -sfn ../.sukisu/KernelSU/kernel drivers/kernelsu

python3 - <<'PY'
import re
from pathlib import Path

# fs/exec.c: BakaSU-era names -> SukiSU-Nova builtin-new ABI names.
p = Path("fs/exec.c")
s = p.read_text()
s = s.replace("ksu_handle_post_execveat(", "ksu_handle_post_execveat_sucompat(")
s = s.replace("ksu_prepare_susfs_preinit(", "ksu_setup_preinit_file(")
s = s.replace("ksu_finish_susfs_preinit(", "ksu_preinit_handle_post_execveat(")
p.write_text(s)

# fs/read_write.c: Nova's SUSFS hook takes only the fd.
p = Path("fs/read_write.c")
s = p.read_text()
s = re.sub(
    r"extern int ksu_handle_sys_read\(unsigned int fd, char __user \*\*buf,\s*size_t \*count\);",
    "extern void ksu_handle_sys_read(unsigned int fd);",
    s,
)
s = s.replace("ksu_handle_sys_read(fd, &buf, &count);", "ksu_handle_sys_read(fd);")
p.write_text(s)
PY
