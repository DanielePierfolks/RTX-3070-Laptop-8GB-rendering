# VIctory-NVIDIA-3070-Laptop-8GB

专为 **NVIDIA GeForce RTX 3070 Laptop 8 GB（Ampere SM86 / Windows 10 & Windows 11）** 深度调优的 **VIctory** Direct3D 12 兼容层分支，当前正式推荐版本为 **V16 FINAL（简体中文 F1 菜单）**。

> **免责声明 / Asset Policy**  
> 本仓库仅包含兼容层源代码、启动脚本与文档，**不包含任何游戏文件、二进制镜像、版权素材、NVIDIA/AMD 专有 DLL 或 Microsoft Agility SDK 文件**。所有提交文件均通过 `cargo xtask policy --staged` 静态资产策略检查。

---

## 核心特性（V16 FINAL）

- **五大核心痛点系统性修复（零着色器缓存失效）**：
  1. **长时运行零崩溃**：`HostList::close_refused` 切换新鲜闭合回退列表，彻底根除约 47 分钟偶发 `list.Reset 0x80070057` 崩溃；`Shadow` 对象创建移出 `BUFFERS.write()` 锁外。四存档（`0349` / `1449` / `2145` / `0648`）及 DLSS-G 2X 冒烟测试全部保持 **0 崩溃 / 0 OOM / 0 `past_budget` / 0 管线失败**。
  2. **音频卡顿根治**：新增 `VICTORY_APU_PRIORITY=1`、`VICTORY_XMA_PRIORITY=1`（轮询 `max_blocks=2` 公平调度）、`dsp/convolve.rs` AVX2+FMA 加速，并在 `cores.rs::wanted_title_priority` 中豁免 `thread.set >= 15` 实时音频线程，使 `VICTORY_TITLE_PRIORITY_MOST=1` 在保住 CPU 帧率的同时彻底杜绝音频抢占卡顿。
  3. **贴图模型闪烁与流送延迟大幅优化**：启用 `VICTORY_DS_HOLD=1` + `seed_pending` 重试保护、`VICTORY_TEXSPK_PASS_MS=16`（受限纹理上传通道从 `59.5%` 降至 `8.7%`）、`VICTORY_TEXTURE_SOFT_MB=0` + `VICTORY_TEXTURE_KEEP_FREE_MB=512` 动态显存余量控制、`VICTORY_SPARE_BLOCKS=4` 与 `VICTORY_FRAMEGEN_RESERVE_MB`（开启帧生成时自动预留 450–512 MiB DXGI 预算）。实测 `1449` 室内百叶窗流送从 `~410` 帧提速至 **`+12..16` 帧（26 倍提速）**、屋顶木梁提速 **7 倍**，`0648` 最新剧情入口 `+0` 帧即 100% 全贴图、零闪烁/零白模。
  4. **室内光照自然无黑死**：`ambient.rs` 增加 FXC 安全每通道 `finite_nonneg3`、`raise()` 天空早退（`c.z >= 999.0`）、同帧 `place+gather` 去重与资源级 `uav_barrier_for`，并经 A/B 视觉质检锁定 `VICTORY_AMBIENT_CLEAN=0`，彻底消除门洞变暗、推拉门百叶窗伪影与室内家具黑死。
  5. **CPU / GPU 吞吐逼近 3070 硬件物理上限**：修复 `list.rs::fresh_open` 命中率 Bug（`0% -> 99.6%`，每帧减少 ~226 次 D3D12 Close+Reset）、落地 `VICTORY_HEAP_CACHE=1`（堆扫描 `-38%`、spans `-45%`）、`VICTORY_COMING_AT_SUBMIT=1`（close 等待 `6.7 -> 0.0 ms`）、`VICTORY_NOT_ZEROED=1` 与 `VICTORY_SEND_PREWARM=1`。GPU `CardMeter` 实测 `2145` 纯 GPU 列表耗时较 V15 降低 `-6.1 ms`（`53.0 -> 46.9 ms`），`0349`/`1449` GPU 利用率已达 **95–98%**（`CARD_IDLE 1.0–2.0 ms`）。
- **游戏内 F1 设置菜单全简体中文化（Windows GDI 微软雅黑原生渲染）**：
  - 全部 45 项设置标签、选项值、三行功能说明、存档导入/导出与按键绑定界面均已完整汉化。
- **RTX 30 系（Ampere SM86）全套一键启动 `.cmd` 矩阵（`scripts/rtx3070-v16/`）**：
  - 原生 1080p 画质优先 + DLSS 质量/平衡/性能 + `dlssg-sm86` 2X/3X 帧生成自动部署与切换 + V15-B8 一键回退，游戏目录严格只读。

---

## 一键启动脚本说明（`scripts/rtx3070-v16/`）

脚本统一调用 [`Play-GTA6-V16.ps1`](scripts/rtx3070-v16/Play-GTA6-V16.ps1)，按需双击对应 `.cmd` 即可启动：

| 启动文件 | Profile | 渲染与帧生成配置 | 8 GB 显存策略 | 适用场景 |
| --- | --- | --- | --- | --- |
| [`Play-GTA6-V16.cmd`](scripts/rtx3070-v16/Play-GTA6-V16.cmd) | `Native1080p` | Series S、原生 1080p、**DLSS 关 / 帧生成 关 / VRS 关** | `ROOM=96%` / `KeepFree=512MB` / `SOFT_MB=0` | **最清晰无涂抹**，原生对比与画质基准 |
| [`Play-GTA6-V16-QualityFG2X.cmd`](scripts/rtx3070-v16/Play-GTA6-V16-QualityFG2X.cmd) | `QualityFG2X` | Series S、**DLSS 质量（720p 原生）+ RTX 30 DLSS-G 2X** | `ROOM=92%` / `KeepFree=512MB` / `FGReserve=450MB` | **高画质 + 45–60 FPS**，日常推进剧情首选 |
| [`Play-GTA6-V16-FG2X.cmd`](scripts/rtx3070-v16/Play-GTA6-V16-FG2X.cmd) | `SmoothFG2X` | Series S、**DLSS 平衡 + RTX 30 DLSS-G 2X** | `ROOM=92%` / `KeepFree=512MB` / `FGReserve=450MB` | 画质与流畅度均衡 |
| [`Play-GTA6-V16-Performance.cmd`](scripts/rtx3070-v16/Play-GTA6-V16-Performance.cmd) | `Performance` | Series S、**DLSS 性能 + RTX 30 DLSS-G 2X** | `ROOM=92%` / `KeepFree=512MB` / `FGReserve=450MB` | 最高帧率，复杂室外/城区场景最流畅 |
| [`Play-GTA6-V16-FG3X.cmd`](scripts/rtx3070-v16/Play-GTA6-V16-FG3X.cmd) | `FG3X` | Series S、**DLSS 平衡 + RTX 30 DLSS-G 3X（SM86）** | `ROOM=92%` / `KeepFree=512MB` / `FGReserve=512MB` | 高倍插帧模式（`MaxGeneratedFrames=3`） |
| [`Play-GTA6-V16-SafeV15B8.cmd`](scripts/rtx3070-v16/Play-GTA6-V16-SafeV15B8.cmd) | `SafeV15B8` | 一键回退至 **V15-B8 FINAL2** 稳定版本 | `ROOM=96%` / `SOFT_MB=4200` / `KeepFree=192MB` | 独立二进制与缓存一键安全回退 |

> 如需在原生 1080p 下额外获得 `+0.5 ~ 0.8 FPS`（允许轻微 VRS 柔和着色），可运行：  
> `pwsh -NoProfile -ExecutionPolicy Bypass -File Play-GTA6-V16.ps1 -Profile Native1080pFast`

---

## 实测性能与版本对比（RTX 3070 Laptop 8 GB）

测试平台：**Intel Core i7-11700T / 32 GB RAM / NVIDIA GeForce RTX 3070 Laptop GPU 8 GB / Windows 10 19045（Agility SDK 1.618.3）**。  
所有数据均严格遵循 **两次启动规则（Two-Launch Rule）**（L1 预热着色器缓存 -> 完全退出 -> L2 正式测试），并通过独立诊断帧 PNG 视觉审查。

### 原生 1080p（DLSS OFF / 帧生成 OFF / VRS OFF）演进对比

| 版本 | Git Tag | 存档场景 | 稳态帧率（p50 / 均值 / 尾段） | 帧时间 / GPU 负载 | 峰值显存 | 视觉质检结论 |
| --- | --- | --- | --- | --- | --- | --- |
| **V14-C 基线** | `v14c-rtx3070` | `2145` / `0349` | `14.1` / `16.7` | `70.9` / `59.8 ms` (`85–87%`) | `6,168 / 6,021 MiB` | 无崩溃基准 |
| **V15-B6 CLEAN** | `v15b6-rtx3070` | `2145` / `0349` | `16.1` / `20.0` | `62.1` / `50.1 ms` (`86–91%`) | `6,561 / 6,437 MiB` | 双存档 PASS |
| **V15-B8 FINAL2** | `v15b8-final2-zh-rtx3070` | `2145` / `0349` | `16.9` / `20.2`（`0349` 均 `20.9`） | `56.1–59.6` / `46.0–50.1 ms` (`87–92%`) | `6,603 / 6,558 MiB` | 双存档 PASS |
| **V16-C** *(实验，已回滚)* | `v16c-rtx3070` | `2145` / `0349` | `16.5` / `19.8`（`AHEAD_GAP_KB=512` 降至 `15.7/19.0`） | `60.6` / `50.5 ms` (`85–90%`) | `6,717 / 6,427 MiB` | `0648` 视觉 PASS（含轻微早期流送），性能略逊 V16-B 故回滚 |
| **V16 FINAL（推荐）** | `v16-rtx3070-release` | **`0349` 码头** | **`20.1` / `21.6`（尾段 `19.9–21.5`）** | **`46.5 ms` / `GPU 95–98%`** | `6,425 MiB` (`past_budget=0`) | 0 崩溃 / 0 OOM / 0 管线失败 |
| **V16 FINAL（推荐）** | `v16-rtx3070-release` | **`1449` 室内** | **`20.3`（尾段 `20.1–21.1`）** | **`47.4 ms` / `GPU 96–98%`** | `6,550 MiB` (`past_budget=0`) | **PASS**（百叶窗提速 **26x**、木梁 **7x**、零黑死） |
| **V16 FINAL（推荐）** | `v16-rtx3070-release` | **`2145` 海滩** | **`17.2`（尾段 `17.9`）** | **`55.7 ms` / `GPU 93–95%`** | `6,720 MiB` (`past_budget=0`) | **PASS**（纯 GPU 耗时 `-6.1 ms`，天空/阶段二无伪影） |
| **V16 FINAL（推荐）** | `v16-rtx3070-release` | **`0648` 最新剧情** | **`17.1` / `18.3`**（启动器实测 `17.9`） | **`55.9 ms` / `GPU 89–93%`** | `6,686 MiB` (`past_budget=0`) | **PASS**（`+0f` 全贴图、零白模/零百叶窗闪烁/自然门洞光照） |
| **V16 FINAL `QualityFG2X`** | `v16-rtx3070-release` | **`0648` 最新剧情** | **DLSS 质量 + SM86 FG 2X（`19/19` 插帧激活，`status 0x0`）** | `0.60–0.69 ms` DLSS | `FGReserve=450 MiB`（`past_budget=0`） | 0 崩溃 / 0 OOM，`dlssg_sm86.ini` 自动开关 `Enabled=1/0` |

> 说明：在 RTX 3070 Laptop 8 GB 上，原生 1080p 无 DLSS 且不降画质时的纯 GPU 物理上限为 ~`20–21.5 FPS`（`0349`/`1449` GPU 利用率已达 `95–98%`）。如需 35–60 FPS 流畅游玩，推荐使用 [`Play-GTA6-V16-QualityFG2X.cmd`](scripts/rtx3070-v16/Play-GTA6-V16-QualityFG2X.cmd)。  
> 完整 V9 → V16 FINAL 演进对比、逐版本 SHA-256 与回退指令请参阅 [`scripts/rtx3070-v16/VERSION-HISTORY.md`](scripts/rtx3070-v16/VERSION-HISTORY.md)。

---

## RTX 3070 Laptop 8 GB 关键实测结论（避坑指南）

1. **必须保持 `VICTORY_TEXTURE_POOL=1`、`VICTORY_TEXTURE_SOFT_MB=0`、`VICTORY_TEXTURE_KEEP_FREE_MB=512`、`VICTORY_TEXSPK_PASS_MS=16`**：在 8 GB 显存下兼顾零溢出与 26 倍更快的室内贴图流送。
2. **必须保持 `VICTORY_AMBIENT_CLEAN=0`**：实测 `=1` 会使门洞变暗约 20%、推拉门百叶窗出现块状伪影并压暗室内暗部。
3. **必须保持 `VICTORY_SUBMIT_DIRTY_PAGES=0`、默认 `VICTORY_AHEAD_GAP_KB`（8 MiB）与 `VICTORY_MESH_AMPLIFY=0`**：三者开启在 3070 Laptop + i7-11700T 上均会引发显著 CPU/GPU 倒退。
4. **必须保持 `VICTORY_CARD_BUFFERS_MIN_KB=1`**：避免默认 64 KiB 阈值将高频小缓冲区逐出至系统内存走 PCIe 读取。
5. **必须遵循两次启动规则（Two-Launch Rule）**：更换新版 `victory.exe` 或新建着色器缓存后，**首次启动仅用于预热编译**，退出后**第二次启动**才能获得完整帧率与干净贴图流送。

---

## 从源码编译

```powershell
$env:RUSTFLAGS = "-C target-cpu=native"
cargo build --profile release-native -p victory --bin victory
```

运行单元测试：

```powershell
cargo test -p victory-gpu --lib host::menu::tests
```

### 运行时依赖

- **Windows 10 Agility SDK**：将 Microsoft `D3D12Core.dll`（`1.618.3`）放入 `victory.exe` 同级目录的 `D3D12\` 文件夹。
- **RTX 30 系 DLSS / 帧生成**：通过 `Get-NVIDIA-DLSS.cmd` 获取 Streamline/DLSS 运行库，并将 `dlssg-sm86-0.4.2`（`version.dll` + `dlssg_sm86\`）放置于 `VIctory-runtime\dlssg-sm86-0.4.2\`，`Play-GTA6-V16.ps1` 会自动按需部署与启停。

---

## 游戏内常用快捷键

| 按键 | 功能 |
| --- | --- |
| **`F1`** | 打开 / 关闭 **简体中文设置菜单**（支持键盘方向键、手柄与鼠标操作） |
| **`F2`** | 开启 / 关闭性能瓶颈实时提示（Advisor） |
| **`F3`** | 开启 / 关闭实时性能监控面板 |
| **`F8`** | 切换载具视角自动回正 |
| **`F9`** | 手动切换鼠标锁定 |
| **`[` / `]`** | 降低 / 提高鼠标灵敏度（步进 15%） |

---

## 致谢与上游项目

感谢社区上游与贡献者项目：[`trustno1-coder/VIctory-NVIDIA`](https://github.com/trustno1-coder/VIctory-NVIDIA)、[`Zignixx/VIctory-7900XTX`](https://github.com/Zignixx/VIctory-7900XTX)、[`Androtim/MiniVI`](https://github.com/Androtim/MiniVI)、[`readmet3xt-lab/foxhound`](https://github.com/readmet3xt-lab/foxhound)、[`ReZOnGithub/VIctory-lap`](https://github.com/ReZOnGithub/VIctory-lap)、[`ProjectLeonida/mandy`](https://github.com/ProjectLeonida/mandy) 以及 [PortWatch VI](https://portwatch-vi.xyz/)。
