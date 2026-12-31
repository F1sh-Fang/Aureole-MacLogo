# 架构

Aureole 只有两层：薄薄的原生菜单栏界面，以及负责与 `corebrightnessd`、Core Audio 打交道的 `AureoleCore`。

```text
Sources/Aureole/
  main.swift              NSApplication 入口与信号清理
  AppDelegate.swift       状态栏、全局热键、首次启动
  StatusBarController.swift  NSStatusItem、NSPopover、右键菜单、动态图标
  AppModel.swift          状态、持久化、所有操作与错误处理
  PopoverView.swift       SwiftUI 控制面板
  Theme.swift             颜色、背景材质、自定义开关
  GlobalHotKey.swift      Carbon 全局快捷键
  SelfTest.swift          调试版硬件冒烟测试
  PanelRenderer.swift     调试版离屏界面渲染

Sources/AureoleCore/      LogoLightCore（MIT）
  LogoController.swift    对外控制器：开关、亮度、光效、睡眠/唤醒
  LightEmitter.swift      CoreBrightness 键、渐变、亮度映射、键盘背光修正
  LogoEffect.swift        五种光效的时间线与 LogoAnimator
  SystemAudioLevel.swift  Core Audio process tap
  SoundLevel.swift        LoudnessMeter 与 SoundFollower
  ...                     状态读取、后备命令、其它上游工具
```

## 标志光控制

`corebrightnessd` 的 light emitter（LE）模块控制标志 LED。Aureole 通过私有框架 `CoreBrightness` 的 `BrightnessSystemClient` 发送属性：

- `LEBacklightMode`：`0` 关、`2` 开。`corebrightnessd` 会将它保存为系统设置，因此退出应用后开关状态仍保留。
- `DisplayLogicalState` 与 `LEPWMFactorFadeDuration`：启动或停止硬件渐变，让标志光的 `Factor` 在 0–1 之间变化。
- `LEBacklightMode` 的底层开关效果与 Apple 的[官方终端命令](https://support.apple.com/zh-cn/149248)一致，但整个过程不需要管理员密码。
- `LEPWMBrightnessNitsMapping`：屏幕亮度到标志光亮度的映射。Aureole 启动后把它改成平坦映射，使标志光不再跟随屏幕亮度；滑块通过控制渐变位置来设定亮度，亮度峰值为 `0.02 + 0.98 × 滑块²`。环境光的安全上限仍然生效，面板显示的 nits 来自实时的 `LEPWMState`。
- 退出时，Aureole 把接手前的亮度映射写回，并清除手动渐变状态，让 macOS 重新自动控制。

在拖动亮度或播放光效时，`LightEmitter` 会把渐变停在目标附近并保持住，而不是直接写 LED 控制器。这减少了闪烁以及与 `corebrightnessd` 的争用。

如果某次运行被强制终止，下一次启动的 `LogoController.start` 会从当前状态接管并在正常退出时恢复；这就是“崩溃后重开再退出即可恢复”的原因。

## 光效

`LogoEffect` 定义光效时间线（何时变亮、变暗、保持多久），`LogoAnimator` 把它转换成硬件渐变调用：

| 模式 | 行为 |
| --- | --- |
| `none` | 恒亮于滑块设定的亮度 |
| `breathe` | 缓慢明暗起伏 |
| `pulse` | 更快的脉冲节律 |
| `heartbeat` | 两次短促脉冲后停顿 |
| `sound` | 跟随系统音频的响度 |

呼吸、脉冲、心跳都有很短的安静期，所以标志光不会停在目标亮度之后继续漂移。显示器休眠、系统休眠、合盖等事件会暂停动画；唤醒后恢复。

## 音乐脉动

`SystemSound.source()` 在 macOS 14.2 及以上创建 `SystemAudioLevel`。它用 `CATapDescription` 建立只读的全局 process tap 和一个私有 aggregate device，然后：

1. 音频线程从 tap 收到的每个缓冲区算出 RMS，并只保留当前响度；
2. `LoudnessMeter` 用快起、快落的包络和自适应上限，把音量换算到 0–1；
3. `SoundFollower` 决定何时开始一次向亮或向暗的硬件渐变，使其峰值落在 `LogoAnimator.level(forBrightness:)` 上。

这条路径不依赖麦克风，也不会把样本发送到任何地方。系统会在第一次启动 tap 时请求“屏幕与系统音频录制”权限。切换效果、关闭标志光或退出应用都会停止 tap。

## 线程与状态

`AppModel` 和 Core 的控制器都在主线程；音频线程只向 `SharedMeter` 写入数值，由锁保护。菜单栏面板只在可见时以 20 Hz 读取 `LEPWMState` 来重绘发光预览，关闭面板后停止轮询。

## 上游来源

`Sources/AureoleCore/` 沿用 LogoLight 的 `LogoLightCore`（MIT）。类名和部分注释沿用上游，便于对照其 CoreBrightness 研究。详细许可见 [LICENSE-LogoLightCore.txt](../LICENSE-LogoLightCore.txt) 与 [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)。
