# Aureole

一个原生 macOS 菜单栏小工具，用来调节 **MacBook Pro（PROLED XDR 显示屏）背面发光的 Apple 标志**。

![Aureole 控制面板（暗色）](docs/screenshots/steady-dark.png)

## 能做什么

- **亮度**：1%–100% 手动调节，只改标志光，不改屏幕亮度；面板会显示 corebrightnessd 当前报告的实际亮度（nits）。
- **光效**：恒亮、呼吸、脉冲、心跳，全部由标志光自己的硬件渐变完成。
- **一键开关**：面板顶部开关、Option-单击菜单栏图标、或全局快捷键 **⌃⌘B**。
- **实时预览**：面板里的虚拟顶盖会跟随真实的淡入淡出位置发光。
- **体面退出**：正常退出时把亮度映射和渐变状态还给 macOS，让标志光重新跟随系统自动亮度（开关状态仍会保留）。
- **记得你的选择**：退出再打开，会恢复上次的亮度与光效。
- 跟随系统浅色/深色外观；不联网、无遥测；不需要麦克风或辅助功能权限。

呼吸、脉冲和心跳的预览：

![Aureole 呼吸效果](docs/screenshots/breathe-dark.png)

## 使用

1. 打开 [`build/Aureole.app`](build/Aureole.app)，或先把它拖进“应用程序”文件夹。
2. 第一次打开会自动弹出控制面板。之后点菜单栏里的 Apple 标志图标即可；菜单栏太挤时，再次打开 Aureole 也会弹出来。
3. 用顶部开关开关标志光，拖动亮度滑杆，或选择光效。
4. 不用时点右下角 **退出**。退出后 macOS 重新接管自动亮度；若退出时标志光是关的，它会保持关闭。

右上角的 ⓘ 是版本与说明。右键点击菜单栏图标有“打开 / 开关 / 退出”的快捷菜单。

## 支持范围

| | |
| --- | --- |
| 设备 | 配备 PROLED XDR 显示屏、背面有发光 Apple 标志的 MacBook Pro（M5 Pro / M5 Max 代） |
| 系统 | macOS 14 或更新版本；已在本机 **macOS 27.3.1 / MacBook Pro Mac17,13（M5 Pro）** 上实测 |
| 其它 Mac | 可以打开，但会提示不支持；不会尝试写设置 |

Apple 的[官方支持文章](https://support.apple.com/zh-cn/149248)只提供了用 `sudo defaults` 关闭/重新开启发光的方法。Aureole 走的是 macOS 私有的 `CoreBrightness` / `corebrightnessd` 的灯效模块：这是系统没有公开文档的接口，**macOS 更新后可能失效**，这也是这类工具都绕不开的限制。

第一次启动时，Aureole 会选一个和当前观感接近的亮度，再接管亮度；不会突然把标志光开到最大。接管后它不受屏幕亮度滑杆影响，但仍受环境光的安全上限约束，因此在很亮的房间里，最低亮度未必能降到选定的值。

## 恢复与卸载

- **正常退出**（右下角“退出”、⌘Q、右键菜单）会自动恢复 macOS 的自动亮度映射。
- 如果 Aureole 意外退出或崩溃，重新打开它一次再正常退出，即可让 macOS 自动调节恢复。光效、滑杆位置会从上次保存的设置恢复。
- 只删 App 想留设置也可以；要彻底清掉，先退出 Aureole，再在终端运行：

  ```sh
  defaults delete app.aureole.logo
  ```

  然后把 `Aureole.app` 移到废纸篓即可。Aureole 不安装登录项、不写 `/etc`、不装 sudoers 规则。

## 从源码构建

只需要 Xcode 的命令行工具（Command Line Tools）：

```sh
cd Aureole
./scripts/build-app.sh
```

会生成 `build/Aureole.app` 与 `build/Aureole-1.0.0.zip`。当前产物为本地 ad-hoc 签名，未经过 Apple 公证。

工程结构：

```text
Aureole/
  Sources/Aureole/         菜单栏、NSPopover、SwiftUI 面板、状态模型、全局热键
  Sources/AureoleCore/     与硬件对话、渐变、光效（来自 LogoLightCore，MIT）
  Resources/                Info.plist 与 AppIcon
  scripts/                 打包脚本、图标生成
  docs/                    离线渲染截图与硬件测试记录
```

`AppModel` 把界面操作翻译成硬件调用；`AureoleCore` 负责 `BrightnessSystemClient` 的私有键、平滑渐变、亮度映射与光效节奏。应用层代码在 `Sources/Aureole/`。

## 验证

在真实机器上运行的冒烟测试（`AUREOLE_SELF_TEST=1`）会验证：接管亮度映射、30% 亮度、呼吸波形的起落、关闭/重新点亮，以及退出后恢复原始亮度映射。完整记录见 [`docs/selftest.log`](docs/selftest.log)，最后一行是 `RESULT failures=0`。

截图由开发版离屏渲染器生成（`AUREOLE_RENDER_PANEL`），只为验证排版与状态显示，不触碰硬件。真实面板使用系统 vibrancy 背景。

开发模式：

```sh
# 调试构建并渲染 4 个状态的面板
swift build
AUREOLE_RENDER_PANEL="$PWD/.preview" .build/debug/Aureole

# 真机硬件冒烟测试；运行期间会临时改标志光，结束后恢复
AUREOLE_SELF_TEST=1 .build/debug/Aureole
```

## 未包含

没有做音乐律动、随电量变暗、闭盖发光、登录自启动或 Control Center 控件；这些都可以在 `LogoController` / `LogoAnimator` 上继续扩展。Aureole 不是 Apple 官方产品，也未得到 Apple 认可；Apple 与 Apple 标志是 Apple Inc. 的商标。

## 许可与致谢

硬件控制核心来自 [Ark0N/LogoLight](https://github.com/Ark0N/LogoLight) 的 `LogoLightCore`，按 MIT 许可使用。许可全文见 [`LICENSE-LogoLightCore.txt`](LICENSE-LogoLightCore.txt)，来源与改动说明见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。

CoreBrightness 的行为资料还参考了 Apple Support 149248、[HiroakiWest/logoglow](https://github.com/HiroakiWest/logoglow) 和 LogoLight 的公开研究笔记。
