# Audio Priority Bar（个人 Fork）

基于上游 [camguillory/Audio-Priority-Bar](https://github.com/camguillory/Audio-Priority-Bar)（GPL-3.0，基线提交 `2d1cb48` / v2.13.3）建立的个人自用 macOS 菜单栏音频与蓝牙设备管理 Fork。

## 开工卡

- **目的与对象**：欧吉安本机自用（MacBook Pro + 大疆无线麦 `Wireless Mic Rx` + 索尼 / 豆包 / 韶音等多副蓝牙耳机）。核心目标是菜单栏一眼看清当前声音输入与输出、一键切换音频与蓝牙设备、并防止蓝牙耳机/虚拟声卡/iPhone 抢占麦克风。
- **复用与参照**：直接复用 `camguillory/Audio-Priority-Bar` 的 CoreAudio 监听、优先级排序、蓝牙一键连断、Profile 与全局静音框架；后续大疆接收器 USB 开关/电量探测可参考 `racejohnson/audio-priority-menubar-app`（同为 GPL-3.0）及社区 `lavdeck` / `DJI-Mic-Control` 协议说明。
- **首轮交付**：完成本地 Fork 基线建仓、Core 单元测试与本地 Debug App 编译验收；随后按欧吉安选定的定制项逐项落地（暂不做对外分发与 Apple 公证）。
- **关键未知**：1) 上游现有「图标 + 悬浮看名」是否够直觉，还是必须把自定义中文短名常驻菜单栏；2) 手头大疆接收器（`Wireless Mic Rx`）在发射器关机时是否也通过 USB 广播状态包。
- **投入上限**：自用小工具，保持对上游低冲突改造（尽量增量扩展，少改核心切换引擎），方便未来 `git fetch upstream` 同步。
- **下一步信号**：在真机菜单栏挂着连续使用数天，验证切耳机/大疆麦不再被抢且抬头即见。

## 仓库与构建约定

- **远端约定**：`upstream` 指向 `https://github.com/camguillory/Audio-Priority-Bar.git`，`origin` 指向个人 Fork `https://github.com/imfangs/Audio-Priority-Bar.git`；当前工作分支为 `feat/personal-fork`。
- **更新检查边界**：本地 `./build.sh --dev` 不注入 `SPARKLE_FEED_URL`，`UpdateChecker.isAvailable == false`，不会自动被上游 Release 覆盖。
- **本地单元测试（Core）**：
  ```bash
  cd AudioPriorityCore && swift test
  ```
- **本地 Debug 编译**：
  ```bash
  ./build.sh --dev
  ```
- **正式 Release 编译并更新 `/Applications`**：
  ```bash
  ./build.sh && pkill -x AudioPriorityBar; rm -rf /Applications/AudioPriorityBar.app && ditto dist/AudioPriorityBar.app /Applications/AudioPriorityBar.app && open /Applications/AudioPriorityBar.app
  ```
  产物为通用二进制（`arm64 + x86_64`，ad-hoc 签名，`.build/` 与 `dist/` 已在 `.gitignore` 中忽略）。

## 定制进度

1. **自定义设备别名（已完成）**：按设备 UID 持久化别名（自动修剪空白、支持 USB 换口随迁、`Forget Device` 自动清理）；设备列表 `⋯` / 右键菜单提供 `Rename…` 与 `Reset Name`，面板列表、音量标题、悬浮预览、切换提示条统一生效，悬浮与 tooltip 保留原硬件名。
2. **菜单栏常驻短名模式（已完成）**：在 `MenuBarDevices` 中新增 `.bothNamed`（默认开启），菜单栏常驻显示「输入图标+短名 · 输出图标+短名」（按中英半角宽度智能截断，保持静音红麦两层对齐）；右键菜单新增 `Show Device Names` 快速切换，设置 → Menu Bar 可实时预览。
3. **首启保护（已完成）**：首次启动尚无已保存优先级时，自动把当前系统默认输入/输出排到第 1 位，避免刚打开就被 CoreAudio 枚举顺序（如 iPhone 互通麦）抢走当前设备。
4. **大疆接收器状态感知（已完成）**：在 `AudioPriorityCore/DJIMicFeed.swift` 实现 DUML `0x5B/0x03` 只读帧解析（CRC-8/CRC-16、双发射器低电优先、7 格电量映射与低电阈值），在 `AudioPriorityBar/DJIMicMonitor.swift` 通过非抢占 `IOUSBHostInterface`（VID `0x2CA3` / PID `0x4011` / Interface 6 / Pipe `0x86`）只读监听，接入 `LinkOperations`：发射器关机 3 秒防抖后（启动即关机则立即生效）标灰显示 `Mic off` 并自动退回下一顺位麦克风，开机后自动切回并展示电量/充电状态；协议异常或 3 秒无帧时自动 fail-open，绝不阻断录音。
5. **中文界面本地化（已完成）**：新增 `AppLanguage`（`跟随系统` / `简体中文` / `English`）设置项、`AudioPriorityBar/Localization.swift` 运行时语言切换与 `AudioPriorityBar/Localizable.xcstrings`（175 条简体中文词条），面板、右键菜单、重命名/忽略弹窗、悬浮预览与 5 个设置页均支持即时切换无需重启；因本机 macOS 系统语言顺位为 `en-CN` 优先，本机偏好已显式设为 `zh-Hans`。

## 当前状态（2026-12-16）

- **已完成并验证**：
  - 克隆上游 `2d1cb48`（v2.13.3）至 `side/audio-priority-bar`，切出 `feat/personal-fork` 分支，并推送至个人 GitHub Fork `imfangs/Audio-Priority-Bar`。
  - 实现自定义设备别名、菜单栏 `.bothNamed` 短名模式、首次启动当前设备保序修复、大疆 DJI Mic Mini 接收器只读 USB 开关与电量感知，以及完整简体中文/英文双语界面。
  - 单元测试全部通过：`AudioPriorityCoreTests` **159/159** + `AudioPriorityBarTests` **216/216**（共 375 项）。
  - 正式版安装验收：`./build.sh` 编译 Universal Release（`arm64 + x86_64`，含已编译 `zh-Hans.lproj/Localizable.strings` 23.7KB，`SUFeedURL` 为空）并安装至 `/Applications/AudioPriorityBar.app`，`codesign --verify --deep --strict` 通过，本机已设为 `appLanguage = zh-Hans` 并启动运行（PID `18000`）。
- **尚未进行 / 待用户实测**：
  - 中文界面各页观感、大疆麦发射器**开机→自动切回+电量显示**与**开机后关机→3 秒防抖切回备用麦**的实机双向切换待欧吉安亲自体验。
  - 尚未在 App 设置中开启「登录时自动启动」（可在设置 → 应用中自行打开）。
