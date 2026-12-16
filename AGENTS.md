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

- **远端约定**：`upstream` 指向 `https://github.com/camguillory/Audio-Priority-Bar.git`；当前工作分支为 `feat/personal-fork`。
- **更新检查边界**：本地 `./build.sh --dev` 不注入 `SPARKLE_FEED_URL`，`UpdateChecker.isAvailable == false`，不会自动被上游 Release 覆盖。
- **本地单元测试（Core）**：
  ```bash
  cd /Users/fangs/workspace/side/audio-priority-bar/AudioPriorityCore && swift test
  ```
- **本地 Debug 编译**：
  ```bash
  cd /Users/fangs/workspace/side/audio-priority-bar && ./build.sh --dev
  ```
  产物输出至 `dist/AudioPriorityBar-dev.app`（ad-hoc 签名，`.build/` 与 `dist/` 已在 `.gitignore` 中忽略）。

## 定制进度

1. **自定义设备别名（已完成）**：按设备 UID 持久化别名（自动修剪空白、支持 USB 换口随迁、`Forget Device` 自动清理）；设备列表 `⋯` / 右键菜单提供 `Rename…` 与 `Reset Name`，面板列表、音量标题、悬浮预览、切换提示条统一生效，悬浮与 tooltip 保留原硬件名。
2. **菜单栏常驻短名模式（已完成）**：在 `MenuBarDevices` 中新增 `.bothNamed`（默认开启），菜单栏常驻显示「输入图标+短名 · 输出图标+短名」（按中英半角宽度智能截断，保持静音红麦两层对齐）；右键菜单新增 `Show Device Names` 快速切换，设置 → Menu Bar 可实时预览。
3. **首启保护（已完成）**：首次启动尚无已保存优先级时，自动把当前系统默认输入/输出排到第 1 位，避免刚打开就被 CoreAudio 枚举顺序（如 iPhone 互通麦）抢走当前设备。
4. **大疆接收器状态感知（待定）**：只读探测 `Wireless Mic Rx` 发射器在线状态与电量，关麦自动退回备用麦、开麦自动切回。
5. **中文界面本地化（待定）**：菜单、面板和设置页中文化（可选）。

## 当前状态（2026-12-14）

- **已完成并验证**：
  - 克隆上游 `2d1cb48`（v2.13.3）至 `side/audio-priority-bar`，切出 `feat/personal-fork` 分支。
  - 实现自定义设备别名、菜单栏 `.bothNamed` 短名模式与首次启动当前设备保序修复。
  - 单元测试全部通过：`AudioPriorityCoreTests` **153/153** + `AudioPriorityBarTests` **214/214**（共 367 项）。
  - `./build.sh --dev` 编译与签名校验通过，已在真机启动运行 `dist/AudioPriorityBar-dev.app` 并回读确认系统输入保持在 `Wireless Mic Rx`、输出保持在 `外置耳机`。
- **尚未进行 / 待用户实测**：
  - 菜单栏实际观感、右键 `Rename…` 改名流畅度与多副蓝牙耳机（索尼/豆包）实机切换体验待欧吉安亲自试用反馈。
  - 尚未安装至 `/Applications` 或开启开机自启，尚未在 GitHub（`imfangs`）创建远端仓库。
