#!/bin/bash
# SPDX-License-Identifier: MIT
# ZWRT 构建前对源码默认值的定制（主机名 / LAN IP / 默认 WiFi）

set -euo pipefail

# 转义 sed 替换串中的特殊字符（使用 # 作为分隔符）
escape_sed() {
	printf '%s' "$1" | sed -e 's/[\\&#]/\\&/g'
}

REPO_ROOT=${GITHUB_WORKSPACE:-$(cd "$(dirname "$0")/.." && pwd)}
CFG_FILE="./package/base-files/files/bin/config_generate"
ONU_NET="./package/zte/zte-pon-tools/files/99-zte-onu-network"
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"

WRT_NAME_SED=$(escape_sed "${WRT_NAME:-}")
WRT_IP_SED=$(escape_sed "${WRT_IP:-}")
WRT_SSID_SED=$(escape_sed "${WRT_SSID:-}")
WRT_WORD_SED=$(escape_sed "${WRT_WORD:-}")

# 默认主机名（ZWRT 默认 'ZWRT'）
if [ -n "$WRT_NAME_SED" ] && [ -f "$CFG_FILE" ]; then
	sed -i "s#hostname='ZWRT'#hostname='${WRT_NAME_SED}'#" "$CFG_FILE"
fi

# 默认 LAN IP（config_generate 与光猫首次启动初始化脚本需保持一致）
if [ -n "$WRT_IP_SED" ]; then
	for FILE in "$CFG_FILE" "$ONU_NET"; do
		[ -f "$FILE" ] && sed -i "s#192\.168\.1\.1#${WRT_IP_SED}#g" "$FILE"
	done
fi

# 默认 WiFi SSID：ZWRT-2g / ZWRT-5g -> <WRT_SSID>-2g / <WRT_SSID>-5g
if [ -n "$WRT_SSID_SED" ] && [ -f "$WIFI_UC" ]; then
	sed -i "s#let default_ssid = \`ZWRT-#let default_ssid = \`${WRT_SSID_SED}-#" "$WIFI_UC"
fi

# 默认 WiFi 加密与密码：none/空密码 -> psk2/<WRT_WORD>（6G 保持 owe）
if [ -n "$WRT_WORD_SED" ] && [ -f "$WIFI_UC" ]; then
	sed -i "s#encryption = 'none';#encryption = 'psk2';#" "$WIFI_UC"
	sed -i "s#|| \"\"#|| \"${WRT_WORD_SED}\"#" "$WIFI_UC"
fi

# 基础 LuCI 配置
{
	echo "CONFIG_PACKAGE_luci=y"
	echo "CONFIG_LUCI_LANG_zh_Hans=y"
} >> ./.config

# 私有扩展配置（可选，将自定义 .config 片段保存为 Config/PRIVATE.txt 并提交到仓库）
if [ -f "$REPO_ROOT/Config/PRIVATE.txt" ]; then
	echo "Applying private configurations from PRIVATE.txt..."
	cat "$REPO_ROOT/Config/PRIVATE.txt" >> ./.config
fi

# 手动指定的额外软件包（workflow_dispatch 的 PACKAGE 输入）
if [ -n "${WRT_PACKAGE:-}" ]; then
	printf '%s\n' "$WRT_PACKAGE" >> ./.config
fi
