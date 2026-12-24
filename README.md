# ZWRT-CI（ZTE ZXHN G7615A / G7615AV5 云编译）

基于 GitHub Actions 的 OpenWrt / ImmortalWrt 云编译项目，支持以下两个源码仓库与机型：

- [fxfall/ZWRT](https://github.com/fxfall/ZWRT)（`next` 分支）：**ZTE ZXHN G7615A**（Profile：`zte_g7615a`）
- [czghzh/immortalwrt-wen](https://github.com/czghzh/immortalwrt-wen)（`master` 分支）：**ZTE ZXHN G7615AV5**（Profile：`zte_g7615av5`）

项目结构与构建流程参考 [VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI)。

---

## 特性

- **单机型编译**：每个工作流只选择一个设备 Profile，不启用 `CONFIG_TARGET_MULTI_PROFILE`，不会连带生成其他设备固件。
- **自动跟踪源码**：每次构建自动克隆对应源码仓库的目标分支最新提交；feeds 沿用各源码仓库自带的 `feeds.conf.default`，避免第三方包源冲突。
- **构建缓存**：缓存 `ccache`、宿主机工具和交叉工具链，并在新缓存产生后自动滚动清理旧世代缓存。
- **完整产物**：同时发布固件、`SHA256SUMS` 和本次构建的 `.config`；额外上传 GitHub Actions Artifact，便于在 Release 不可用时下载。
- **构建报告**：收集编译后的主机工具链信息、ccache 统计、feeds 版本、`.config` 等，随 Artifact 上传。
- **默认值定制**：`Scripts/Settings.sh` 同时适配 ZWRT 与 immortalwrt-wen 的默认主机名、LAN IP、WiFi SSID / 加密方式 / 密码。
- **手动参数**：支持手动追加软件包配置（`PACKAGE`）以及“仅生成配置不编译”（`TEST`）。
- **自动清理**：定时清理旧 Release / Workflow 记录和 Actions 缓存。

---

## 目录结构

```text
.
├── .github/
│   ├── scripts/
│   │   ├── collect-build-reports.sh   # 收集构建报告
│   │   ├── prepare-build-host.sh      # 优化宿主机 Python / Go / LLVM 工具链
│   │   └── prepare-i2c-tools.sh       # 按需启用 i2c-tools 的 Python 绑定
│   └── workflows/
│       ├── Auto-Clean.yml             # 清理旧 Release 与 Workflow 运行记录
│       ├── Cache-Clean.yml            # 清空 Actions 缓存
│       ├── WRT-CORE.yml               # 可复用的编译核心
│       ├── WEN-G7615AV5.yml           # immortalwrt-wen G7615AV5 主工作流
│       └── ZWRT-G7615A.yml            # ZWRT G7615A 主工作流
├── Config/
│   ├── G7615A.txt                     # ZWRT G7615A 目标三行配置
│   ├── G7615AV5.txt                   # immortalwrt-wen G7615AV5 目标三行配置
│   └── GENERAL.txt                    # 通用编译选项
├── Scripts/
│   ├── Handles.sh                     # 针对源码 / feeds 的兼容性修补
│   └── Settings.sh                    # 默认主机名 / LAN IP / WiFi 定制
├── .gitattributes
├── .gitignore
├── LICENSE
└── README.md
```

---

## 工作流说明

| 工作流 | 触发方式 | 说明 |
| :--- | :--- | :--- |
| `ZWRT-G7615A.yml` | `workflow_dispatch` 手动运行 | 调用 `WRT-CORE.yml`，只编译 ZWRT 的 G7615A |
| `WEN-G7615AV5.yml` | `workflow_dispatch` 手动运行 | 调用 `WRT-CORE.yml`，只编译 immortalwrt-wen 的 G7615AV5 |
| `WRT-CORE.yml` | 由主工作流通过 `workflow_call` 调用 | 安装依赖、克隆源码、更新 feeds、写入配置、下载并编译、打包发布、缓存滚动 |
| `Auto-Clean.yml` | 每天北京时间 `21:13` 定时运行；可手动运行 | 删除旧 Release / Tag，仅保留最近 3 个 Release；删除 7 天前的 Workflow 运行记录 |
| `Cache-Clean.yml` | 每周日北京时间 `20:12` 定时运行；可手动运行 | 执行 `gh cache delete --all` 清空全部 Actions 缓存 |

> 定时任务只在默认分支上生效；GitHub 仓库连续 60 天无活动时，平台会自动停用定时工作流，需要重新启用。

### 手动运行

1. 进入仓库的 **Actions** 页面，确认工作流已启用。
2. 在仓库 **Settings → Actions → General → Workflow permissions** 中选择 **Read and write permissions**（发布 Release 需要写权限）。
3. 选择 **ZWRT-G7615A** 或 **WEN-G7615AV5** 工作流，点击 **Run workflow**。
4. 可选参数：
   - **PACKAGE**：临时追加的 `.config` 配置，每个包一行，例如：

     ```text
     CONFIG_PACKAGE_luci-app-ttyd=y
     CONFIG_PACKAGE_luci-i18n-ttyd-zh-cn=y
     ```

   - **TEST**：设为 `true` 时只生成并发布配置文件，跳过下载源码包与固件编译。

---

## 默认配置

| 项目 | ZWRT-G7615A | WEN-G7615AV5 |
| :--- | :--- | :--- |
| 源码仓库 | `https://github.com/fxfall/ZWRT.git` | `https://github.com/czghzh/immortalwrt-wen.git` |
| 源码分支 | `next` | `master` |
| Target / Subtarget | `zte` / `zx279133` | `zx279133` / `generic` |
| Profile | `zte_g7615a` | `zte_g7615av5` |
| 默认主机名 | `ZWRT-G7615A` | `PonWrt-G7615AV5` |
| LAN 地址 | `192.168.1.1` | `192.168.1.1` |
| 默认 Wi-Fi SSID | `ZWRT-G7615A-2g` / `ZWRT-G7615A-5g` | `PonWrt-G7615AV5-2.4G` / `PonWrt-G7615AV5-5G` |
| 默认 Wi-Fi 加密 / 密码 | `psk2`（WPA2）/ `12345678` | `psk2`（WPA2）/ `12345678` |
| LuCI | 默认简体中文、`luci-theme-design` 主题（由 ZWRT 自带配置启用） | 默认简体中文（由通用配置与源码默认包启用） |

### 目标配置

`Config/G7615A.txt` 只包含以下三行目标配置，**请勿删除或改动为其他机型**：

```text
CONFIG_TARGET_zte=y
CONFIG_TARGET_zte_zx279133=y
CONFIG_TARGET_zte_zx279133_DEVICE_zte_g7615a=y
```

`Config/G7615AV5.txt` 包含以下目标配置，以及 immortalwrt-wen 必需的预编译 Rust 工具链选项（避免依赖上游 feeds 已移除的 `rust/host`；**请勿删除或改动为其他机型**）：

```text
CONFIG_TARGET_zx279133=y
CONFIG_TARGET_zx279133_generic=y
CONFIG_TARGET_zx279133_generic_DEVICE_zte_g7615av5=y
CONFIG_RUST_TOOLCHAINOPTS=y
CONFIG_RUST_TOOLCHAIN_PREBUILT=y
```

`Config/GENERAL.txt` 默认开启 `CONFIG_DEVEL=y`、`CONFIG_CCACHE=y`、`CONFIG_LUCI_LANG_zh_Hans=y`。ZWRT 的 `Config.in` 会在选中 G7615A 时自动启用 NPU/PON 驱动和独立 initramfs 相关配置；immortalwrt-wen 的 `target/linux/zx279133/image/generic.mk` 为 G7615AV5 预设了 PON、Wi-Fi、LuCI 等默认软件包，无需手动添加。

---

## 编译产物

### G7615A（ZWRT）

构建目录为 `bin/targets/zte/zx279133/`，主要产物：

| 文件 | 用途 |
| :--- | :--- |
| `zwrt-zte-zx279133-zte_g7615a-initramfs.itb` | 内存引导测试包（64-bit FIT，`conf@132SG`，兼容原厂与 Syzygy U-Boot） |
| `zwrt-zte-zx279133-zte_g7615a-squashfs-sysupgrade.bin` | 持久化刷机包（Syzygy `prod-single-104` 双 UBI 布局） |
| `*.manifest` | 本次固件的软件包清单（用于提取内核版本和 LuCI 插件列表） |

GitHub Release 中的产物会按构建时间重命名，并附带校验文件：

```text
G7615A-next-<年.月.日-时.分.秒>-initramfs.itb
G7615A-next-<年.月.日-时.分.秒>-squashfs-sysupgrade.bin
SHA256SUMS
config-G7615A-next-<年.月.日-时.分.秒>.txt
zwrt-zte-zx279133-zte_g7615a.manifest
```

### G7615AV5（immortalwrt-wen）

构建目录为 `bin/targets/zx279133/generic/`，主要产物：

| 文件后缀 | 说明 |
| :--- | :--- |
| `*-factory-ubi.bin` | UBI 工厂镜像，用于首次通过 BootWeb 刷入目标分区 |
| `*-sysupgrade.bin` | Sysupgrade 升级包，用于通过 LuCI 或 `sysupgrade` 在线保留配置升级 |
| `*-initramfs-uImage.itb` | 内存启动调试镜像 |
| `*.manifest` | 本次固件的软件包清单（用于提取内核版本和 LuCI 插件列表） |

GitHub Release 中的产物会按构建时间重命名，并附带校验文件：

```text
G7615AV5-master-<年.月.日-时.分.秒>-factory-ubi.bin
G7615AV5-master-<年.月.日-时.分.秒>-sysupgrade.bin
G7615AV5-master-<年.月.日-时.分.秒>-initramfs-uImage.itb
SHA256SUMS
config-G7615AV5-master-<年.月.日-时.分.秒>.txt
```

其中时间戳使用北京时间，`SHA256SUMS` 仅包含重命名后的固件文件。每次成功的工作流还会上传：

- `ZWRT-G7615A-fxfall-<时间戳>-<run_attempt>`（ZWRT 构建）或 `immortalwrt-wen-G7615AV5-czghzh-<时间戳>-<run_attempt>`（immortalwrt-wen 构建）：固件与配置文件 Artifact（保留 7 天；`TEST` 模式下仅包含配置文件）。
- `build-reports-G7615A-fxfall-<run_attempt>` 或 `build-reports-G7615AV5-czghzh-<run_attempt>`：构建报告 Artifact（保留 7 天）。

下载后可用 `sha256sum -c SHA256SUMS` 校验文件完整性。

---

## 追加软件包与定制

### 永久追加软件包

编辑 `Config/GENERAL.txt`，按 OpenWrt `.config` 语法追加即可，例如：

```text
CONFIG_PACKAGE_luci-app-wol=y
CONFIG_PACKAGE_luci-i18n-wol-zh-cn=y
```

也可以将私有配置保存为 `Config/PRIVATE.txt`（需要提交到仓库，否则 CI 检出时不可见）。可选包以各源码仓库的 feeds 和软件包矩阵为准；不宜照搬 VIKINGYFY 的第三方 `Packages.sh` 去克隆大量额外仓库，以免与固定 feeds 冲突。

> immortalwrt-wen 自带 `custom-kit/`（BTF / BPF LSM、本机离线 `/www/kmods` apk 源等增强套件），默认不会由本 CI 启用；如需使用，请先阅读该仓库的 `custom-kit/README.md` 并自行集成。

### 修改默认主机名 / IP / Wi-Fi

在对应工作流中修改以下参数并提交：

```yaml
WRT_NAME: ZWRT-G7615A               # 默认主机名
WRT_SSID: ZWRT-G7615A               # WiFi SSID 前缀，ZWRT 实际为 <前缀>-2g / <前缀>-5g，immortalwrt-wen 实际为 <前缀>-2.4G / <前缀>-5G
WRT_WORD: 12345678                  # WiFi 密码（WPA2）
WRT_IP: 192.168.1.1                 # 默认 LAN IP
```

- ZWRT 修改 `.github/workflows/ZWRT-G7615A.yml`；
- immortalwrt-wen 修改 `.github/workflows/WEN-G7615AV5.yml`（发布页刷机提示通过 `WRT_NOTES` 配置）。

`Scripts/Settings.sh` 会在编译前自动修改：

- `package/base-files/files/bin/config_generate`：默认主机名与 LAN IP（同时兼容 ZWRT 的 `ZWRT` 与 immortalwrt-wen 的 `PonWrt` 默认值）；
- `package/base-files/files/etc/init.d/system`：系统初始化时的默认主机名回退值（immortalwrt-wen 等包含该文件时）；
- `package/zte/zte-pon-tools/files/99-zte-onu-network`：首次启动时写入的 LAN IP，避免被覆盖回 `192.168.1.1`（ZWRT）；
- `package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc`：默认 SSID、2.4G/5G 加密方式与密码（6G 保持 OWE）；
- `target/linux/*/base-files/etc/board.d/04_wifi`：immortalwrt-wen 目标板的默认 SSID、加密方式与密码（避免 `board.json` 覆盖回 `none`）。

> 说明：`WRT_IP` 修改后会同步到系统默认配置和首次启动脚本；failsafe/preinit 阶段的救援 IP（`TARGET_PREINIT_IP`）仍保持源码默认的 `192.168.1.1`，且 `TARGET_DEFAULT_LAN_IP_FROM_PREINIT` 默认关闭。

### 构建辅助脚本

- `Scripts/Handles.sh`：对 feeds 中的 GnuTLS 关闭 TPM2 自动探测（`--without-tpm2`），避免引入未声明的宿主机依赖；后续可在此扩展其他兼容修补。
- `.github/scripts/prepare-i2c-tools.sh`：仅当选中 `python3-smbus` 时才需要 host `python-setuptools`，避免默认的 `i2c-tools` 触发额外的宿主机 Python 依赖。
- `.github/scripts/prepare-build-host.sh`：关闭宿主机 Python 的 PGO 优化（目标 Python 不变）、直接使用 runner 自带 Go 作为 Go 包引导工具链、使用宿主机 LLVM/Clang（`BPF_TOOLCHAIN_HOST`）构建 eBPF 组件。
- 缓存路径：`./wrt/.ccache`、`./wrt/staging_dir/host*`、`./wrt/staging_dir/tool*`；缓存主键包含目标与源码提交哈希，并保留旧提交缓存作为恢复回退。

---

## G7615A 刷机注意事项

> **刷机有风险，请先完整阅读 ZWRT 官方文档并自行承担风险。**

### 硬件与支持状态

- 中兴 ZXHN G7615A：`ZX279132` 四核 A53、512 MiB DDR、256 MiB SPI-NAND、双光芯片 BoB 上行（GN28L95 + GN25L95）、1× 2.5G + 3× 1G 网口、双 USB、MT7916 Wi-Fi 6。
- 官方标记为“已验证”：基于 Syzygy U-Boot 的双 UBI 分区持久化、Wi-Fi 与 USB 已实测；**外置 FPGA 从光猫口（下行 FTTR）暂不支持**。

### 分区与引导要求

- G7615A 使用 Syzygy **`prod-single-104` 双 UBI** 方案：13 MiB 只读校准保护区 + 12 MiB 64-bit FIT `kernel` + 1 MiB 只读 `bootmeta` + 104 MiB 单卷 `rootfs` UBI + 125 MiB 独立 `rootfs_data` UBIFS + 1 MiB 只读 `bbt_reserved`。
- **持久化刷入 `squashfs-sysupgrade.bin` 前，必须先刷入现代 Syzygy U-Boot**（官方文档提到 `M6.16-OPEN`）。若设备仍是原厂 ZTE `U-Boot 2016.01`，固件内的 `platform.sh` 会拒绝直接刷写以防变砖。
- `initramfs.itb` 是内存引导测试包，可兼容原厂 U-Boot 与 Syzygy U-Boot，适合首次通过 TTL + TFTP 验证系统；请勿与其他机型的 `initramfs.itb` 混用（G7615A 需要 64-bit FIT 与 `conf@132SG`）。
- 本机型使用内置的 Syzygy 分区方案，无需像 SR7420 那样传入外部二进制或设置 `SR7420_*` 环境变量。

### 安全红线

1. **严禁接 `VCC`**：使用 3.3V USB 转 TTL（只接 `TX`、`RX`、`GND`），串口参数 `115200 8N1`、关闭流控。
2. **先内存版验证，再写闪存**：首次上机先通过 TFTP 启动 `initramfs.itb`，进入系统后核对 `/proc/mtd`，并备份所有只读校准分区；未确认内存版可用前不要提前修改引导环境。
3. **严禁擦写只读 / 校准分区**：`u-boot`、`others`、`parameter tags`、`wlan`、`usercfg`、`bbt_reserved` 等分区包含每台设备唯一的光模块与无线校准数据，擦除后光口或 Wi-Fi 可能无法正常工作。
4. **不要跨机型照搬分区或刷机命令**；G7615A 的 `vid=139` 分区布局与 G7615、G7615AV5 等机型不同。

官方参考文档：

- [刷机安全须知与机型总表](https://github.com/fxfall/ZWRT/blob/next/docs/flashing/README.md)
- [G7615 / G7615A TTL 引导与 Syzygy 双 UBI 说明](https://github.com/fxfall/ZWRT/blob/next/docs/flashing/ttl-flash-g7615.md)
- [编译说明](https://github.com/fxfall/ZWRT/blob/next/docs/build-and-packages/build-guide.md)
- [软件包矩阵](https://github.com/fxfall/ZWRT/blob/next/docs/build-and-packages/packages-matrix.md)

---

## G7615AV5 刷机注意事项

> **刷机有风险，请先完整阅读 immortalwrt-wen 仓库说明并自行承担风险。**

- 中兴 ZXHN G7615AV5：`ZX279133` 四核 A53、512 MiB RAM、SPI-NAND、10G PON、1× 2.5GbE + 3× 1GbE、MT7916 Wi-Fi 6、USB 3.0。
- 产物用途：
  - `*-factory-ubi.bin`：UBI 工厂镜像，用于首次通过 BootWeb 刷入目标分区；
  - `*-sysupgrade.bin`：Sysupgrade 升级包，可用于 LuCI 或 `sysupgrade` 在线保留配置升级；
  - `*-initramfs-uImage.itb`：内存启动调试镜像。
- 刷机前请务必完整备份原厂闪存及校准 / 身份分区数据；不要跨机型照搬分区或刷机命令。
- 详细适配说明、驱动能力、BootWeb 使用方式和风险提示请阅读：

  - [immortalwrt-wen 仓库 README](https://github.com/czghzh/immortalwrt-wen)

---

## 常见问题

- **Release 发布失败（403 / Resource not accessible）**：检查仓库 Settings → Actions → General → Workflow permissions 是否允许读写。
- **编译失败**：下载本次运行的 `build-reports-*` Artifact，查看 `config.txt`、`source-commit.txt`、`ccache.txt`、`python-after-build.txt` 等；也可手动运行并临时复用日志。
- **下载源码包失败**：工作流已对 feeds 执行最多 3 次重试，并对 `make download` 提供 `-j1` 回退；若仍失败，通常是上游下载源临时不可用，稍后重跑即可。
- **定时任务不运行**：确认仓库默认分支正确、仓库近期有活动，且 Actions 定时工作流处于启用状态。
- **想保留更多 Release**：修改 `.github/workflows/Auto-Clean.yml` 中的 `releases_keep_latest` 和 `workflows_keep_day`。

---

## 致谢与许可

- 工作流结构与构建思路参考 [VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI)。
- 固件源码：[fxfall/ZWRT](https://github.com/fxfall/ZWRT)、[czghzh/immortalwrt-wen](https://github.com/czghzh/immortalwrt-wen)；特别感谢 ZWRT 项目、PonWrt / immortalwrt-wen 项目及 Syzygy U-Boot 对 ZX279132 / ZX279133 平台的支持。
- 本项目采用 [MIT License](LICENSE)。固件编译产物与刷机风险由使用者自行承担。
