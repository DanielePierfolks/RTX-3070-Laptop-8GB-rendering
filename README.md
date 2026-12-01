# VIctory-NVIDIA-3070-Laptop-8GB

专为 **NVIDIA GeForce RTX 3070 Laptop 8 GB（Ampere 架构 / Windows 10 & Windows 11）** 深度调优的 **VIctory** Direct3D 12 兼容层分支，当前稳定版本为 **V15-B8 FINAL2**。

> **免责声明 / Asset Policy**  
> 本仓库仅包含兼容层源代码、启动脚本与文档，**不包含任何游戏文件、二进制镜像、版权素材、NVIDIA/AMD 专有 DLL 或 Microsoft Agility SDK 文件**。所有提交文件均通过 `cargo xtask policy --staged` 静态资产策略检查。

---

## 核心特性（V15-B8 FINAL2）

- **8 GB 显存与原生 1080p 深度优化**：
  - 在关闭 DLSS、关闭帧生成、关闭 VRS 的纯原生 1080p 条件下，保持 **0 崩溃 / 0 OOM / 0 管线失败**，并在双主线存档（`0349` 码头白天 / `2145` 海滩重负载）上通过逐帧视觉质检。
  - 修复多项影响 RTX 30 系 8 GB 显卡的底层渲染与内存问题：`kept_raw` 过期句柄泄漏、NVIDIA Warp 分歧 `memory_smem`、GPU 写入后 `take_blocks` 增量覆盖保护、`HEAP_SKIP` 槽位校验、VGPR 寄存器折叠保护、`console_insn.rs` 多线程 SSE4a 补丁竞态、以及 `HostList::close_refused` 崩溃修复。
  - 集成并实测筛选 CPU/GPU 收益项：`HostList::list6` 缓存（减少 ~8,600 次/帧 COM `QueryInterface`）、`take_clamp_wait` 间接预算 UAV 修复、`safe_sync` 软光追屏障修复、`card_steps` 尾部优化、`card_reserve`（64 MiB 大缓冲保留）、`PLACED_SHARDS=1`（64 分片并发纹理池）、`PAGE_ASK=1`、`QUICK_FIND_WINDOWS=1`、关闭冗余 `SAMPLED_MARKS=0`。
- **游戏内 F1 设置菜单全简体中文化（Windows GDI 微软雅黑原生渲染）**：
  - 在 `crates/victory-gpu/src/host/menu.rs` 中新增 `paint_gdi()` 原生 Windows GDI 渲染通道，使用 **`Microsoft YaHei UI`（微软雅黑 UI）** 抗锯齿字体渲染 UTF-8 简体中文菜单（保留关闭菜单时左上角纯 ASCII `FPS:` 计数的轻量位图快路径）。
  - 全部 45 项设置标签、选项值、三行详细功能说明、操作项、存档导入/导出界面、按键绑定界面与状态提示均已完整汉化，支持键盘方向键、手柄导航以及鼠标悬停/点击/滚轮操作。
- **全套一键启动 `.cmd` 脚本矩阵（`scripts/rtx3070-v15/`）**：
  - 同时提供 **原生 1080p 画质优先**、**DLSS 质量/平衡/性能 + 帧生成（DLSS-G / FSR 3）** 以及 **V15-B6 安全回退** 多套独立配置，所有缓存、日志与存档严格隔离，游戏目录保持只读。
- **Windows 10 Direct3D 12 Agility SDK 1.618.3 开箱兼容**：
  - 二进制只读 `.rdata` 段固定导出 `D3D12SDKVersion = 618`，搭配同目录 `D3D12\D3D12Core.dll` 即可在 Windows 10（如 19045）上完整支持 Shader Model 6.6。

---

## 一键启动脚本说明（`scripts/rtx3070-v15/`）

脚本统一调用 [`Play-GTA6-V15.ps1`](scripts/rtx3070-v15/Play-GTA6-V15.ps1)，按需双击对应 `.cmd` 即可启动：

| 启动文件 | Profile | 渲染与帧生成配置 | 显存纹理池策略 | 适用场景 |
| --- | --- | --- | --- | --- |
| [`Play-GTA6-V15.cmd`](scripts/rtx3070-v15/Play-GTA6-V15.cmd) | `Native1080p` | Series S、原生 1080p、**DLSS 关 / 帧生成 关 / VRS 关** | `ROOM=96%` / `SOFT_MB=4200` / `FACE=128` | **最清晰无涂抹**，原生对比与画质优先 |
| [`Play-GTA6-V15-QualityFG2X.cmd`](scripts/rtx3070-v15/Play-GTA6-V15-QualityFG2X.cmd) | `QualityFG2X` | Series S、**DLSS 质量（720p 原生）+ 帧生成 2X** | `ROOM=88%` / `SOFT_MB=3600` / `FACE=128` | **高画质 + 高流畅度**，推荐日常推进剧情 |
| [`Play-GTA6-V15-FG2X.cmd`](scripts/rtx3070-v15/Play-GTA6-V15-FG2X.cmd) | `SmoothFG2X` | Series S、**DLSS 平衡 + 帧生成 2X** | `ROOM=88%` / `SOFT_MB=3600` / `FACE=128` | **画质与帧率均衡**（约 35–42+ 体感帧率） |
| [`Play-GTA6-V15-Performance.cmd`](scripts/rtx3070-v15/Play-GTA6-V15-Performance.cmd) | `Performance` | Series S、**DLSS 性能 + 帧生成 2X** | `ROOM=88%` / `SOFT_MB=3600` / `FACE=128` | **最高帧率**，复杂室外/城区场景最流畅 |
| [`Play-GTA6-V15-FG3X.cmd`](scripts/rtx3070-v15/Play-GTA6-V15-FG3X.cmd) | `FG3X` | Series S、**DLSS 平衡 + DLSS-G 3X（SM86 `MaxGeneratedFrames=3`）** | `ROOM=88%` / `SOFT_MB=3600` / `FACE=128` | 高倍插帧模式（通过 `dlssg-sm86` 支持 2X/3X，最高 4X） |
| [`Play-GTA6-V15-SafeB6.cmd`](scripts/rtx3070-v15/Play-GTA6-V15-SafeB6.cmd) | `SafeB6` | 回退至 **V15-B6 CLEAN** 稳定基线 | `ROOM=92%` / `SOFT_MB=3800` / `FACE=384` | 独立二进制与缓存一键安全回退 |

> 如需在原生 1080p 下额外获得 `+0.5 ~ 0.8 FPS`（允许轻微 VRS 柔和着色），可命令行运行：  
> `pwsh -NoProfile -ExecutionPolicy Bypass -File scripts\rtx3070-v15\Play-GTA6-V15.ps1 -Profile Native1080pFast`

---

## 实测性能与版本对比（RTX 3070 Laptop 8 GB）

测试平台：**Intel Core i7-11700T / 32 GB RAM / NVIDIA GeForce RTX 3070 Laptop GPU 8 GB / Windows 10 19045**。  
所有数据均严格遵循 **两次启动规则（Two-Launch Rule）**（L1 预热着色器缓存 -> 完全退出 -> L2 正式测试）并附带独立诊断帧 PNG 视觉审查。

### 原生 1080p（DLSS OFF / 帧生成 OFF）演进对比

| 版本 | Git Tag | 存档场景 | 稳态帧率（p50 / 均值 / 区间） | 帧时间 / CPU Prep / GPU 负载 | 峰值显存 | 视觉质检结论 |
| --- | --- | --- | --- | --- | --- | --- |
| **V14-C 基线** | `v14c-rtx3070` | `2145` 海滩 | `14.1` / `13.9`（`11.0–14.9`） | `70.9 ms` / `56.0 ms` / `85%` | `6,168 MiB` | 无崩溃 / 基准基线 |
| **V14-C 基线** | `v14c-rtx3070` | `0349` 码头 | `16.7` / `16.4`（`13.7–17.6`） | `59.8 ms` / `46.5 ms` / `87%` | `6,021 MiB` | 无崩溃 / 基准基线 |
| **V15-B1** | `v15b1-rtx3070` | `0349` 码头 | `19.1` / `18.6`（`15.1–20.0`） | `52.5 ms` / `34.1 ms` / `98%` | `6,057 MiB` | PASS |
| **V15-B6 CLEAN** | `v15b6-rtx3070` | `0349` / `2145` | `20.0` / `16.1` | `50.1 ms` / `62.1 ms` | `6,437 / 6,561 MiB` | 双存档 PASS（修复人物帽子拉丝尖刺） |
| **V15-B7b CLEAN** | `v15b7b-rtx3070` | `0349` / `2145` | `19.8` / `17.2`（`VRS=soft`） | `48.3–50.3` / `54.5–57.0 ms` | `6,015 / 6,540 MiB` | PASS（修复 B7 尖刺/霓虹/白曝） |
| **V15-B8 FINAL2（推荐）** | `v15b8-final2-zh-rtx3070` | **`0349` 码头** | **`20.2` / `20.9`（`20.0–21.7`，最低 `13.9`）** | **`46.0–50.1 ms` / `33.0 ms` / `92%`** | `6,558 MiB` | **PASS**（0 尖刺 / 0 黑人头 / 0 VRS 块） |
| **V15-B8 FINAL2（推荐）** | `v15b8-final2-zh-rtx3070` | **`2145` 海滩** | **`16.9`（`16.8–17.8`，`VRS=soft` 可达 `18.2`）** | **`56.1–59.6 ms` / `39.8 ms` / `87%`** | `6,603 MiB` | **PASS**（0 尖刺 / 0 丢帧 / Cut #1&#2 首帧全贴图） |

> 完整 V9 → V15-B8 演进记录、逐版本 SHA-256 与回退清单请参阅 [`scripts/rtx3070-v15/VERSION-HISTORY.md`](scripts/rtx3070-v15/VERSION-HISTORY.md)。

---

## RTX 3070 Laptop 8 GB 关键实测结论（避坑指南）

1. **必须保持 `VICTORY_TEXTURE_POOL=1`**：关闭纹理池看似账面显存更低，但会触发 `CreateCommittedResource` 严重阻塞（实测 `635 ms/pass`，24,128 张纹理积压），直接导致树叶发白、栏杆发黑与 NPC 黑脸。
2. **Ampere 显卡必须保持 `VICTORY_MESH_AMPLIFY=0`**：`as_6_6` Task/Amplification Shader 对 AMD NGG 友好，但在 NVIDIA Ampere 上每帧 6,000+ 单线程派发会带来 `+16 ms` GPU 额外开销。
3. **8 GB 显存必须设置 `VICTORY_CARD_BUFFERS_MIN_KB=1`**：默认 `64` KiB 阈值在 `<= 9 GiB` 显卡上会把 3,226 个高频小缓冲区驱逐到系统内存走 PCIe 读取（`+7.3 ms` GPU 开销）；设为 `1` 可保留约 3,316 个缓冲区（`1,460 MB`）常驻 GDDR6。
4. **必须遵循两次启动规则（Two-Launch Rule）**：每次更换新版 `victory.exe` 或清理/新建着色器缓存后，**首次运行仅用于预热编译着色器与管线**，退出后**第二次启动**才能获得完整流畅度与干净的贴图流送。

---

## 从源码编译

### 环境要求

- Windows 10（需搭配 D3D12 Agility SDK `1.618.3`）或 Windows 11
- 32 GB 及以上内存 + SSD + NVIDIA GeForce RTX 显卡（推荐 8 GB 及以上显存）
- [Rust 工具链](https://rustup.rs)（`rust-version = 1.89`）与 Visual Studio C++ Build Tools

### 编译命令（本机优化 `release-native`）

```powershell
$env:RUSTFLAGS = "-C target-cpu=native"
cargo build --profile release-native -p victory --bin victory
```

编译产物位于 `target\release-native\victory.exe`。运行游戏内 F1 中文菜单单元测试：

```powershell
cargo test -p victory-gpu --lib host::menu::tests
```

### 运行时依赖说明

- **Windows 10 Agility SDK**：将 Microsoft `D3D12Core.dll`（1.618.3）放入 `victory.exe` 同级目录的 `D3D12\` 文件夹下（或通过 `Get-D3D12.cmd` / `victory.exe get-d3d12` 获取）。
- **NVIDIA DLSS / 帧生成（RTX 30 系 Ampere 专属说明）**：
  - 如需使用 `QualityFG2X` / `FG2X` / `Performance` / `FG3X` 等帧生成模式，请先通过 `Get-NVIDIA-DLSS.cmd` 下载官方 Streamline/DLSS 运行库至 `VIctory-runtime\nvidia-sdk\Streamline\bin\x64`。
  - NVIDIA 官方默认将 DLSS-G 限制在 RTX 40/50 系；在 **RTX 3070 Laptop（Ampere SM86）** 上启用 DLSS 帧生成（2X / 3X / 最高 4X），需在本地 `VIctory-runtime\dlssg-sm86-0.4.2\` 放置 `dlssg-sm86`（`version.dll` + `dlssg_sm86\`）。[`Play-GTA6-V15.ps1`](scripts/rtx3070-v15/Play-GTA6-V15.ps1) 会自动将其部署至 `release-v15b8\` 并在帧生成模式下写入 `dlssg_sm86.ini`（`Enabled=1`）、原生模式下自动切换为 `Enabled=0` 保持零代理开销。
  - 也可选择 **AMD FSR 3 帧生成（2X）** 或第三方模组（如 MFG Unlocker）。

---

## 游戏内常用快捷键

| 按键 | 功能 |
| --- | --- |
| **`F1`** | 打开 / 关闭 **简体中文设置菜单**（支持键盘方向键、手柄及鼠标点击/滚轮，所有修改自动保存） |
| **`F2`** | 开启 / 关闭性能瓶颈实时提示（Advisor） |
| **`F3`** | 开启 / 关闭实时性能监控面板（帧率、帧生成、Draw Call、显存占用） |
| **`F8`** | 实时切换载具视角自动回正开关 |
| **`F9`** | 手动切换鼠标指针锁定 |
| **`[` / `]`** | 降低 / 提高鼠标灵敏度（步进 15%） |

---

## 致谢与上游项目

本分支基于社区开源工作持续演进，感谢以下上游与贡献者项目：

- [`trustno1-coder/VIctory-NVIDIA`](https://github.com/trustno1-coder/VIctory-NVIDIA)
- [`Zignixx/VIctory-7900XTX`](https://github.com/Zignixx/VIctory-7900XTX)
- [`Androtim/MiniVI`](https://github.com/Androtim/MiniVI) / [`readmet3xt-lab/foxhound`](https://github.com/readmet3xt-lab/foxhound) / [`ReZOnGithub/VIctory-lap`](https://github.com/ReZOnGithub/VIctory-lap) / [`ProjectLeonida/mandy`](https://github.com/ProjectLeonida/mandy)

更多底层架构、排错与专题文档请参阅 [`docs/`](docs/) 目录（如 [`docs/troubleshooting.md`](docs/troubleshooting.md)、[`docs/dlss.md`](docs/dlss.md)、[`docs/architecture.md`](docs/architecture.md)）。
