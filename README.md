# Aureole

**MacBook Pro 发光标志的控制台。**

Aureole 是一个轻巧的原生 macOS 菜单栏应用，用来控制配备 PROLED XDR 显示屏的 MacBook Pro 顶盖上那颗发光的 Apple 标志。调节亮度、切换恒亮、呼吸、脉冲、心跳或音乐脉动，也可以一键把它关掉。

![macOS 14.0+](https://img.shields.io/badge/macOS-14.0%2B-1c1c1e)
![License MIT](https://img.shields.io/badge/license-MIT-37d6b0)
![Not affiliated with Apple](https://img.shields.io/badge/not%20affiliated%20with-Apple-6e6e73)

![Aureole 控制面板](docs/screenshots/steady-dark.png)

## 功能

- **亮度**：1%–100% 手动调节，只改标志光，不改屏幕亮度；面板显示 corebrightnessd 当前报告的实际 nits。
- **光效**：恒亮、呼吸、脉冲、心跳与音乐脉动，全部使用标志光自身的硬件渐变。
- **音乐脉动**：跟随 Mac 正在播放的系统音频强弱。声音越大，标志光越亮；静音时变暗。亮度滑杆决定脉动的峰值，而不是系统音量。
- **快速开关**：面板顶部开关、Option-单击菜单栏图标，或全局快捷键 `⌃⌘B`。
- **实时预览**：面板里的虚拟顶盖会跟随真实的淡入淡出位置发光。
- **体面退出**：正常退出时把亮度映射和渐变状态交还给 macOS，让标志光重新跟随系统自动亮度（开关状态仍会保留）。
- **记得你的选择**：退出再打开，会恢复上次的亮度与光效。
- 跟随系统浅色/深色外观；无账户、无遥测、无网络请求。

![Aureole 音乐脉动](docs/screenshots/music-dark.png)

## 安装

从 [Releases](../../releases/latest) 下载最新版本的 `Aureole-1.1.0.dmg`：

1. 打开 DMG，把 **Aureole** 拖进“应用程序”文件夹。
2. 启动后，菜单栏会出现一个 Apple 标志图标。第一次启动会自动弹出控制面板；再次打开应用也能把它叫出来。
3. 想长期使用时，可在系统设置的登录项中手动添加 Aureole。

Aureole 没有 Dock 图标，常驻菜单栏。退出时会自动恢复系统自动调节。

> **关于 Gatekeeper**：本项目发布的构建目前为 ad-hoc 签名，未经过 Apple 公证。首次打开时 macOS 可能提示无法验证开发者。请在 Finder 中按住 Control 点击 **Aureole** 并选择“打开”，或到“系统设置 → 隐私与安全性”点击“仍要打开”。

## 音乐脉动和音频权限

在“光效”里选择 **音乐** 后，Aureole 会读取 Mac 当前播放的系统音频，让标志光随声音强弱快速亮起、缓缓回落：

- 亮度滑杆决定脉动的峰值；静音时标志光会变暗。
- 它跟随整体音量强弱，不是逐拍检测，也不分析乐器。
- Aureole 只把每一小段声音换算成响度，不录制、不保存、不上传音频。
- 首次选择“音乐”时，macOS 会请求 **屏幕与系统音频录制** 权限。请点“允许”，然后再次选择“音乐”。
- 如果之前拒绝过，请到 **系统设置 → 隐私与安全性 → 屏幕与系统音频录制** 为 Aureole 打开开关。面板中的提示也提供“打开系统设置”按钮。

权限只在选择“音乐”时才会请求，不影响其他光效。

## 使用

- 点菜单栏图标打开面板，再点一次或点面板外关闭。
- 顶部开关控制标志光；拖动亮度滑杆或点“微光 / 柔和 / 清晰 / 满亮”预设。
- 在光效栏选择恒亮、呼吸、脉冲、心跳或音乐。
- 右键点菜单栏图标，可以快速“打开 / 开关 / 退出”。
- Option-单击菜单栏图标，或按 `⌃⌘B`，可以快速开关。
- 点右下角“退出”，会把亮度交还给 macOS。若退出时标志光是关的，它会保持关闭。
- 面板右上角的 ⓘ 显示版本、原理和第三方许可信息。

## 支持范围

| | |
| --- | --- |
| 设备 | 配备 **PROLED XDR 显示屏**、背面带发光 Apple 标志的 MacBook Pro |
| 系统 | macOS 14.0 或更新版本；**音乐脉动**需要 macOS 14.2 或更新版本 |
| 其它 Mac | 可以打开，但会说明不支持，不会尝试写入设置 |

Aureole 是为带有这颗标志灯的 PROLED XDR MacBook Pro 设计的。macOS 设置里没有它的亮度选项，Apple 的[官方支持文章](https://support.apple.com/zh-cn/149248)只给出了在终端中关闭或重新开启它的命令。Aureole 使用 macOS 的 `CoreBrightness` / `corebrightnessd` 灯效模块——这是没有公开文档的接口，**macOS 更新后可能失效**。应用不上架 Mac App Store，也不是 Apple 官方产品。

第一次启动时，Aureole 会选择一个和当前观感接近的亮度，再接管亮度，不会突然把标志光开到最大。接管后它不受屏幕亮度滑杆影响，但仍受环境光的安全上限约束；因此在非常明亮的房间里，最低亮度未必能降到选定值。

## 恢复与卸载

- 正常退出（右下角“退出”、`⌘Q`、右键菜单）会自动恢复 macOS 的自动亮度映射。
- 如果 Aureole 意外退出或崩溃，重新打开它一次再正常退出，即可恢复自动调节。亮度、光效会从上次保存的设置恢复。
- 要彻底删除应用与设置：先退出 Aureole，然后在终端运行：

  ```sh
  defaults delete app.aureole.logo
  ```

  再把 `Aureole.app` 移到废纸篓。Aureole 不安装登录项、不写 `/etc`、不安装 sudoers 规则。

## 从源码构建

需要带有 Swift 6 工具链的 macOS（Xcode 16 或更新版本，或 Command Line Tools）、Xcode Command Line Tools 与 `hdiutil`：

克隆本仓库后，在仓库根目录运行：

```sh
make app   # → build/Aureole.app
make dmg   # → dist/Aureole-1.1.0.dmg
```

也可以直接运行 `./scripts/build-dmg.sh`。版本号在仓库的 `VERSION` 文件中，构建脚本会把它写入 Info.plist。

## 版本与发布

- 版本记录见 [CHANGELOG.md](CHANGELOG.md)
- Git 标签形如 `v1.1.0`；`v1.0.0` 是最初版本，`v1.1.0` 加入音乐脉动与 DMG 发布包。
- 发布流程、GitHub Release 和签名注意事项见 [docs/RELEASING.md](docs/RELEASING.md)。
- 开发、测试和构建环境的说明见 [docs/TESTING.md](docs/TESTING.md)。
- 架构与私有接口概览见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

## 隐私

Aureole 不需要账户，没有分析、崩溃收集或更新 SDK，也不会连接网络。音乐脉动只在内存中计算响度，不保存音频。详细说明见 [PRIVACY.md](PRIVACY.md)。

## 参与贡献

欢迎提交 issue 和 pull request。提交之前请先看 [CONTRIBUTING.md](CONTRIBUTING.md)。安全相关问题请按 [SECURITY.md](SECURITY.md) 私下报告。

## 已知限制

- 依赖未公开的 CoreBrightness 接口，macOS 更新后可能需要适配。
- 仅支持带有发光 Apple 标志的 PROLED XDR MacBook Pro。
- 音乐脉动需要 macOS 14.2+ 的 Core Audio process tap 和用户授权；它不是节拍检测。
- 目前没有随电量变暗、闭盖发光、登录自启动或 Control Center 控件。

## 许可与致谢

Aureole 的应用层代码采用 [MIT License](LICENSE)。

标志光硬件控制核心来自 [Ark0N/LogoLight](https://github.com/Ark0N/LogoLight) 的 `LogoLightCore`，按 MIT 许可使用；许可全文见 [LICENSE-LogoLightCore.txt](LICENSE-LogoLightCore.txt)，来源与改动说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

CoreBrightness 行为资料参考了 Apple Support 149248、[HiroakiWest/logoglow](https://github.com/HiroakiWest/logoglow) 与 LogoLight 的公开研究笔记。

Apple 与 Apple 标志是 Apple Inc. 的商标。Aureole 与 Apple Inc. 没有关联，也未得到 Apple 认可或赞助。

---

<details>
<summary><b>English</b></summary>

**Aureole** is a small native macOS menu-bar controller for the illuminated Apple logo on MacBook Pro models with a PROLED XDR display. It provides manual brightness, Constant / Breathe / Pulse / Heartbeat effects, an optional loudness-reactive Music effect, a global shortcut, and live preview. It requires macOS 14.0+; the Music effect uses Core Audio process taps and needs macOS 14.2+ and the system audio-capture permission.

Audio is reduced to a loudness value in memory and is never recorded or transmitted. The app makes no network requests and has no accounts, analytics, or telemetry. It relies on the private CoreBrightness interface, so future macOS updates may require changes. Local builds are ad-hoc signed and not notarized. See the Chinese sections above for installation, permissions, privacy, build and release details. Aureole is not affiliated with Apple.

</details>
