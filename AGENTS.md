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

## 待选定制清单（待欧吉安确认优先级）

1. **自定义设备别名**：支持把 `Wireless Mic Rx`、`外置耳机` 等系统原始名改成「大疆麦」「索尼」「豆包」等顺眼短名（按设备 UID 持久化）。
2. **菜单栏文字胶囊模式**：在现有 `MenuBarDevices` 选项中增加文字/短名展示模式（如 `🎧索尼 · 🎙大疆`），不用悬浮就能一眼看到当前输入与输出。
3. **大疆接收器状态感知（实验）**：只读探测 `Wireless Mic Rx` 发射器在线状态与电量，关麦自动退回备用麦、开麦自动切回。
4. **中文界面本地化**：菜单、面板和设置页中文化（可选）。

## 当前状态（2026-12-14）

- **已完成并验证**：
  - 克隆上游 `2d1cb48`（v2.13.3）至 `side/audio-priority-bar`，切出 `feat/personal-fork` 分支。
  - `AudioPriorityCore` 单元测试通过：`150 tests passed`（0.093s）。
  - `./build.sh --dev` 编译与 `codesign --verify --deep --strict` 验证通过，产出 `dist/AudioPriorityBar-dev.app`。
- **尚未进行**：
  - 尚未在真机启动运行 `dist/AudioPriorityBar-dev.app` 做交互体验。
  - 尚未在 GitHub（`imfangs`）创建远端 Fork 仓库。
  - 尚未修改任何上游 Swift 源码（待确认首批定制项）。
