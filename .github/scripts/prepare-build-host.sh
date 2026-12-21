#!/bin/bash
# SPDX-License-Identifier: MIT
# 优化 GitHub Actions 宿主机工具链，避免在 CI 中从源码编译耗时组件。

set -euo pipefail

REPORT_DIR="${GITHUB_WORKSPACE:-$PWD}/build-reports"
mkdir -p "$REPORT_DIR"

# ---------------------------------------------------------------------------
# 1. 禁用 host Python 的 PGO 优化（仅影响编译宿主机，目标 Python 参数保持不变）
# ---------------------------------------------------------------------------
PYTHON_MAKEFILE=feeds/packages/lang/python/python3/Makefile
if [ -f "$PYTHON_MAKEFILE" ]; then
	sed -i '/^HOST_CONFIGURE_ARGS[[:space:]]*+=/,/^$/s/--enable-optimizations/--disable-optimizations/' "$PYTHON_MAKEFILE"
	# 直接检查 Makefile 的 host configure 参数块，避免在首次构建前依赖 host 工具
	HOST_PYTHON_ARGS=$(awk '
		/^HOST_CONFIGURE_ARGS[[:space:]]*\+=/ { in_block = 1 }
		in_block { print }
		in_block && /^$/ { exit }
	' "$PYTHON_MAKEFILE")
	case "$HOST_PYTHON_ARGS" in
		*--enable-optimizations*)
			echo "failed to disable host Python PGO" >&2
			exit 1
			;;
		*--disable-optimizations*) ;;
		*)
			echo "host Python configure arguments do not expose an optimization setting" >&2
			exit 1
			;;
	esac
fi

# ---------------------------------------------------------------------------
# 2. 直接使用 runner 自带的 Go 引导 Go 包（避免从源码构建 host Go）
# ---------------------------------------------------------------------------
GO_BOOTSTRAP_ROOT=""
if command -v go >/dev/null 2>&1; then
	GO_ROOT=$(go env GOROOT 2>/dev/null || true)
	if [ -n "${GO_ROOT:-}" ] && [ -x "$GO_ROOT/bin/go" ]; then
		GO_BOOTSTRAP_ROOT=$GO_ROOT
	fi
fi

if [ -n "$GO_BOOTSTRAP_ROOT" ]; then
	sed -i '/^CONFIG_GOLANG_BUILD_BOOTSTRAP=/d; /^# CONFIG_GOLANG_BUILD_BOOTSTRAP is not set$/d; /^CONFIG_GOLANG_EXTERNAL_BOOTSTRAP_ROOT=/d' .config
	printf '# CONFIG_GOLANG_BUILD_BOOTSTRAP is not set\nCONFIG_GOLANG_EXTERNAL_BOOTSTRAP_ROOT="%s"\n' "$GO_BOOTSTRAP_ROOT" >> .config
fi

# ---------------------------------------------------------------------------
# 3. 使用宿主机 LLVM/Clang 构建 eBPF（如选择 dae / mcfast 等 BPF 插件）
# ---------------------------------------------------------------------------
CLANG_BIN=$(command -v clang)
LLVM_ROOT=$(dirname "$(dirname "$(readlink -f "$CLANG_BIN")")")
for TOOL in clang llc opt llvm-dis llvm-strip; do
	test -x "$LLVM_ROOT/bin/$TOOL"
done

sed -i '/^CONFIG_BPF_TOOLCHAIN_/d; /^# CONFIG_BPF_TOOLCHAIN_.* is not set$/d' .config
printf 'CONFIG_BPF_TOOLCHAIN_HOST=y\nCONFIG_BPF_TOOLCHAIN_HOST_PATH="%s"\n' "$LLVM_ROOT" >> .config

{
	if [ -n "$GO_BOOTSTRAP_ROOT" ]; then
		"$GO_BOOTSTRAP_ROOT/bin/go" version
		printf 'Go bootstrap root: %s\n' "$GO_BOOTSTRAP_ROOT"
	else
		printf 'Go bootstrap root: not found (falling back to building bootstrap Go)\n'
	fi
	printf 'Host Python PGO: disabled\n'
	printf 'BPF LLVM prefix: %s\n' "$LLVM_ROOT"
	"$LLVM_ROOT/bin/clang" --version
} | tee "$REPORT_DIR/host-toolchains.txt"
