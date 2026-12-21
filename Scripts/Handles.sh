#!/bin/bash
# SPDX-License-Identifier: MIT
# 针对 ZWRT 源码 / feeds 的兼容性修补（参考 VIKINGYFY/OpenWRT-CI）

set -euo pipefail

FEEDS_PATH="./feeds"

# 修补命令统一入口：FIX <名称> <守卫文件/目录> <命令...>
FIX() {
	local NAME=$1
	local GUARD=$2
	shift 2

	[ -d "$GUARD" ] || [ -f "$GUARD" ] || return 0

	echo " "
	if "$@"; then
		echo "$NAME has been fixed!"
	else
		echo "$NAME fix failed; continuing!"
	fi
}

# 关闭 GnuTLS 的 TPM2 自动探测，避免引入未声明的 TSS2 依赖
GNUTLS_FILE="$FEEDS_PATH/packages/libs/gnutls/Makefile"
FIX "gnutls" "$GNUTLS_FILE" sed -i '/package.mk/a CONFIGURE_ARGS += --without-tpm2' "$GNUTLS_FILE"
