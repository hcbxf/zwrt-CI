#!/bin/bash
# SPDX-License-Identifier: MIT
# 收集编译诊断信息，随 workflow artifact 上传

set -euo pipefail

REPORT_DIR="${GITHUB_WORKSPACE:-$PWD}/build-reports"
mkdir -p "$REPORT_DIR"

git rev-parse HEAD > "$REPORT_DIR/source-commit.txt"
if [ -f .config ]; then
	cp .config "$REPORT_DIR/config.txt"
fi
./scripts/feeds list -fs > "$REPORT_DIR/feeds.buildinfo" 2>&1 || true

CCACHE_CFG=$(sed -n 's/^CONFIG_CCACHE_DIR="\(.*\)"$/\1/p' .config 2>/dev/null || true)
CCACHE_DIR=${CCACHE_CFG:-$PWD/.ccache}
export CCACHE_DIR

if [ -x ./staging_dir/host/bin/ccache ]; then
	./staging_dir/host/bin/ccache -s > "$REPORT_DIR/ccache.txt" 2>&1 || true
fi

if [ -x ./staging_dir/hostpkg/bin/python3 ]; then
	./staging_dir/hostpkg/bin/python3 -c \
		'import sys, sysconfig; print(sys.executable); print(sys.version); print(sysconfig.get_config_var("CONFIG_ARGS"))' \
		> "$REPORT_DIR/python-after-build.txt" 2>&1 || true
fi

for GO_BIN in ./staging_dir/hostpkg/bin/go1.*; do
	[ -x "$GO_BIN" ] || continue
	"$GO_BIN" version >> "$REPORT_DIR/go-after-build.txt" 2>&1 || true
done
