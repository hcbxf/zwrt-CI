#!/bin/bash
# SPDX-License-Identifier: MIT
# 构建前对源码默认值的定制（主机名 / LAN IP / 默认 WiFi）
# 同时适配 fxfall/ZWRT 与 czghzh/immortalwrt-wen

set -euo pipefail

# 转义 sed 替换串中的特殊字符（使用 # 作为分隔符）
escape_sed() {
	printf '%s' "$1" | sed -e 's/[\\&#]/\\&/g'
}

REPO_ROOT=${GITHUB_WORKSPACE:-$(cd "$(dirname "$0")/.." && pwd)}
CFG_FILE="./package/base-files/files/bin/config_generate"
SYSTEM_INIT="./package/base-files/files/etc/init.d/system"
ONU_NET="./package/zte/zte-pon-tools/files/99-zte-onu-network"
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"

WRT_NAME_SED=$(escape_sed "${WRT_NAME:-}")
WRT_IP_SED=$(escape_sed "${WRT_IP:-}")
WRT_SSID_SED=$(escape_sed "${WRT_SSID:-}")
WRT_WORD_SED=$(escape_sed "${WRT_WORD:-}")

# 默认主机名（ZWRT 默认 'ZWRT'；immortalwrt-wen 默认 'PonWrt'）
if [ -n "$WRT_NAME_SED" ]; then
	if [ -f "$CFG_FILE" ]; then
		sed -i -E "s#hostname='(ZWRT|PonWrt)'#hostname='${WRT_NAME_SED}'#g" "$CFG_FILE"
	fi
	if [ -f "$SYSTEM_INIT" ]; then
		sed -i -E "s#'hostname:string:(ZWRT|PonWrt)'#'hostname:string:${WRT_NAME_SED}'#g" "$SYSTEM_INIT"
	fi
fi

# 默认 LAN IP（config_generate 与光猫首次启动初始化脚本需保持一致）
if [ -n "$WRT_IP_SED" ]; then
	for FILE in "$CFG_FILE" "$ONU_NET"; do
		[ -f "$FILE" ] && sed -i "s#192\.168\.1\.1#${WRT_IP_SED}#g" "$FILE"
	done
fi

# 默认 WiFi SSID：
#   ZWRT            : <WRT_SSID>-2g / <WRT_SSID>-5g
#   immortalwrt-wen : <WRT_SSID>-2.4G / <WRT_SSID>-5G
if [ -n "$WRT_SSID_SED" ]; then
	if [ -f "$WIFI_UC" ]; then
		sed -i "s#let default_ssid = \`ZWRT-#let default_ssid = \`${WRT_SSID_SED}-#" "$WIFI_UC"
		sed -i \
			-e "s#'PonWrt-2\.4G'#'${WRT_SSID_SED}-2.4G'#g" \
			-e "s#'PonWrt-5G'#'${WRT_SSID_SED}-5G'#g" \
			-e "s#'PonWrt-6G'#'${WRT_SSID_SED}-6G'#g" \
			-e "s#: 'PonWrt'#: '${WRT_SSID_SED}'#g" \
			"$WIFI_UC"
	fi

	for BOARD_WIFI in ./target/linux/*/base-files/etc/board.d/04_wifi; do
		[ -f "$BOARD_WIFI" ] || continue
		sed -i \
			-e "s#'PonWrt-2\.4G'#'${WRT_SSID_SED}-2.4G'#g" \
			-e "s#'PonWrt-5G'#'${WRT_SSID_SED}-5G'#g" \
			-e "s#'PonWrt-6G'#'${WRT_SSID_SED}-6G'#g" \
			"$BOARD_WIFI"
	done
fi

# 默认 WiFi 加密与密码：none/空密码 -> psk2/<WRT_WORD>（6G 保持 owe）
if [ -n "$WRT_WORD_SED" ]; then
	if [ -f "$WIFI_UC" ]; then
		sed -i "s#encryption = 'none';#encryption = 'psk2';#" "$WIFI_UC"
		sed -i "s#|| \"\"#|| \"${WRT_WORD_SED}\"#" "$WIFI_UC"
	fi

	for BOARD_WIFI in ./target/linux/*/base-files/etc/board.d/04_wifi; do
		[ -f "$BOARD_WIFI" ] || continue
		sed -i -E "s#(ucidef_set_wireless (2g|5g|6g) '[^']*') none#\1 psk2 '${WRT_WORD_SED}'#g" "$BOARD_WIFI"
	done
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
