<p align="center">
  <img src="AudioPriorityBar/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png" width="116" height="116" alt="Audio Priority Bar 图标">
</p>

<h1 align="center">Audio Priority Bar（中文增强版）</h1>

<p align="center">
  <strong>原生 macOS 菜单栏音频与蓝牙设备管家</strong><br>
  一次排好耳机、扬声器与麦克风顺位，菜单栏抬头看清谁在响、谁在听，告别蓝牙抢麦与大疆无线麦空录。
</p>

<p align="center">
  <strong>简体中文</strong> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <a href="https://github.com/imfangs/Audio-Priority-Bar/releases/latest/download/AudioPriorityBar.zip"><img src="https://img.shields.io/badge/下载_macOS_通用版-000000?style=for-the-badge&logo=apple&logoColor=white" alt="下载 macOS 通用版"></a>
</p>

<p align="center">
  <a href="https://github.com/imfangs/Audio-Priority-Bar/releases/latest"><img src="https://img.shields.io/github/v/release/imfangs/Audio-Priority-Bar?label=最新版本" alt="最新版本"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-blue" alt="macOS 14+">
  <img src="https://img.shields.io/badge/架构-Apple_Silicon_%2B_Intel-informational" alt="Universal">
  <a href="LICENSE"><img src="https://img.shields.io/badge/开源协议-GPL--3.0-blue" alt="GPL-3.0"></a>
</p>

---

## 解决哪些日常烦心事

| 常见场景 | macOS 系统默认行为 | 使用 Audio Priority Bar 后 |
| --- | --- | --- |
| **连上蓝牙耳机听歌/开会** | 系统顺手把麦克风也切去蓝牙耳机，声音瞬间掉成 16kHz 电话闷糊音质 | 输出切到蓝牙耳机，**麦克风牢牢锁在你的桌面麦 / 外接麦** |
| **插着大疆无线麦 USB 接收器** | 发射器关机或切去蓝牙模式时，系统仍以为接收器在线，讲话全录成静音 | **只读感知接收器链路状态**：未连发射器标橙色「未连发射器」并自动切去备用麦，连上秒切回并显示电量 |
| **多设备来回切换** | 菜单栏只有一个小喇叭，根本不知道现在谁在响、谁在收音 | **菜单栏常驻短名**（如 `🎙 大疆麦 · 🎧 索尼`），抬头一眼确认 |
| **硬件原始名难认** | 系统只显示 `Wireless Mic Rx` 等冰冷代号，还混着虚拟声卡与 iPhone 互通麦 | **自定义设备别名**（换 USB 口也自动跟随），屏蔽虚拟声卡，一键隐藏不用设备 |
| **外接显示器 / 扩展坞** | 插拔显示器声音经常自己跳去显示器喇叭 | 始终按你的优先级列表自动选择，不被显示器抢走声音 |

> 本项目基于 [camguillory/Audio-Priority-Bar](https://github.com/camguillory/Audio-Priority-Bar)（GPL-3.0）持续维护，零虚拟声卡驱动、零遥测、纯原生 Swift / CoreAudio 构建。

---

## 本版核心增强

在保留上游全部原生能力的基础上，针对中文用户与多耳机 + 无线麦工作流做了 5 项重点增强：

1. **完整简体中文 / 英文双语界面**：覆盖主面板、右键菜单、设备操作弹窗、悬浮预览与全部 5 个设置页；在 `设置 → 应用 → 界面语言` 中支持「跟随系统 / 简体中文 / English」**即时切换，无需重启**。
2. **菜单栏常驻设备短名**：默认以「输入图标+短名 · 输出图标+短名」常驻菜单栏，按中英文字符宽度自动截断防撑爆，静音红麦图层精准对齐；右键点菜单栏图标即可一键开关 `菜单栏显示设备短名`。
3. **自定义设备别名**：在面板设备行点 `⋯` 或右键 → `重命名…`，可把 `Wireless Mic Rx` 等硬件名改成「大疆麦」「索尼」「豆包」；按 CoreAudio UID 持久化，**USB 换口自动跟随**，悬浮预览仍保留原硬件名方便核对。
4. **大疆 DJI Mic Mini / Mic Mini 2 状态与电量感知**：非抢占只读监听 USB 接收器广播的 DUML 状态帧（VID `0x2CA3` / PID `0x4011`，Interface `6` / Pipe `0x86`）：
   - 发射器未连接接收器时（关机、超距或处于蓝牙模式），显示橙色 **`未连发射器`** 并自动退回下一顺位麦克风（使用中掉线带 3 秒防抖）；
   - 发射器重新连上时自动切回，并在行尾显示 7 格电量 / 充电状态 / 低电提醒；
   - **绝不向接收器写入任何字节**，固件不兼容或无状态包时自动 fail-open，绝不阻断录音。
5. **首次启动当前设备保序**：新安装首次打开时，自动将当前系统正在使用的输入与输出排到第 1 位，避免刚启动就被系统枚举顺位（如 iPhone 互通麦）抢走麦克风。

<details>
<summary>查看继承自上游的全部原生能力</summary>

- **独立优先级排序**：耳机、扬声器、麦克风分别维护拖拽顺位，并支持「麦克风顺位跟随当前输出分类」（用耳机和用音箱各配不同麦克风顺位）。
- **面板内一键连/断蓝牙**：已配对蓝牙耳机和音箱即使关机也留在列表原位，点击直接发起连接；支持 AirPods 双耳与充电盒电量。
- **防劫持与手选保持**：手动选中的设备会保持到断开或更高顺位设备接入；系统/App 偷偷抢麦时自动夺回。
- **全局一键静音**：默认 `⌥⇧M` 全局静音所有物理麦克风，菜单栏红麦闪烁提醒，并可在静音时检测是否有应用仍在录音。
- **多场景方案（Profiles）与自动化**：支持多套设备顺位方案，联动 macOS 专注模式（Focus）、快捷指令（Shortcuts）与 `audioprioritybar://` URL 快捷命令。
- **虚拟设备与显示器治理**：默认不对虚拟声卡自动选择，支持自动隐藏新接入的 HDMI / DisplayPort 显示器音频。
- **Jabra Link 耳麦控制**：支持 Jabra Link 接收器上的降噪/通透、侧音、电量与忙碌灯联动。

</details>

---

## 安装与使用

### 方式一：直接下载预编译版（推荐）

支持 **macOS 14 Sonoma 及以上**，Universal 通用安装包同时适配 Apple Silicon（M 系列）与 Intel Mac。

1. 前往 [Releases 页面](https://github.com/imfangs/Audio-Priority-Bar/releases/latest) 下载 `AudioPriorityBar.zip`。
2. 解压后将 `AudioPriorityBar.app` 拖入 `/Applications`（应用程序）文件夹并打开。
3. 如需开机自启，右键菜单栏图标 → `设置…` → `应用` → 开启 **登录时自动启动**。

> [!NOTE]
> 本项目使用个人 ad-hoc 签名，未经 Apple 付费开发者账号公证。首次打开若被 macOS 拦截，请前往 **系统设置 → 隐私与安全性**，在底部点击 **仍要打开**，或在终端执行：
>
> ```bash
> xattr -dr com.apple.quarantine /Applications/AudioPriorityBar.app
> ```

<details>
<summary>下载文件 SHA-256 校验</summary>

从 [最新 Release](https://github.com/imfangs/Audio-Priority-Bar/releases/latest) 同时下载 `AudioPriorityBar.zip.sha256` 到同一目录后执行：

```bash
shasum -a 256 -c AudioPriorityBar.zip.sha256
```

</details>

### 方式二：从源码编译

需要 macOS 14+ 与 Xcode（含 Command Line Tools）。

```bash
git clone https://github.com/imfangs/Audio-Priority-Bar.git
cd Audio-Priority-Bar
./build.sh
```

编译产物位于 `dist/AudioPriorityBar.app`，复制到 `/Applications` 即可使用。快速单架构调试构建请运行 `./build.sh --dev`；核心单测请运行：

```bash
cd AudioPriorityCore && swift test
```

---

## 常用操作速查

- **左键点击菜单栏**：展开设备面板，拖拽调整优先级，点击任意设备立即切换。
- **重命名设备**：悬停设备行 → 点击 `⋯`（或右键）→ `重命名…`，留空即可恢复原始硬件名。
- **右键点击菜单栏**：快速静音麦克风、开关 `菜单栏显示设备短名`、打开设置或退出。
- **按住 `Option` 点击菜单栏**：一键静音 / 取消静音麦克风（或使用快捷键 `⌥⇧M`）。
- **权限说明**：无需录屏或麦克风采集权限；仅在面板点击连/断蓝牙设备时会请求一次蓝牙权限。

---

## 大疆无线麦支持边界

- **已实机验证**：DJI Mic Mini / DJI Mic Mini 2 USB-C 接收器（VID `0x2CA3` / PID `0x4011`，固件 `02.03.11.00`，CoreAudio 名称 `Wireless Mic Rx`），包括发射器离线自动降级、重新连上自动切回与实时电量显示。
- **未覆盖型号**：其他大疆型号（如 DJI Mic 1 / 2）或其他品牌 USB 无线麦若使用不同 PID 或协议，会自动 fail-open 当作普通 USB 麦克风正常使用，欢迎提 Issue 补充设备抓包与适配。

---

## 开源协议与致谢

本项目遵循 [GNU General Public License v3.0](LICENSE) 开源，不含任何遥测、账号系统或联网追踪（本 Fork 本地构建已关闭上游 Sparkle 自动更新，防止覆盖本地定制）。

特别致谢：
- 上游项目 [camguillory/Audio-Priority-Bar](https://github.com/camguillory/Audio-Priority-Bar) 与初版作者 [tobi/AudioPriorityBar](https://github.com/tobi/AudioPriorityBar)
- DJI Mic 接收器 DUML 协议逆向与参考实现：[racejohnson/audio-priority-menubar-app](https://github.com/racejohnson/audio-priority-menubar-app)、[lavdeck](https://github.com/piedol/lavdeck)、[DJI-Mic-Control](https://github.com/ShadowBitBasher/DJI-Mic-Control)、[HaloBattery](https://github.com/HeyOkay/HaloBattery)
