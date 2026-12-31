# 测试与开发

## 编译

```sh
swift build --product Aureole
bash -n scripts/build-app.sh scripts/build-dmg.sh
```

需要 Swift 6 工具链。CI 使用同样的 `swift build` 检查编译；它不运行硬件冒烟测试。

## 离屏渲染 UI

调试构建可以把面板渲染成 PNG，不需要打开窗口，也不会触碰标志光：

```sh
swift build
AUREOLE_RENDER_PANEL="$PWD/.preview" .build/debug/Aureole
```

输出包含恒亮、呼吸、音乐、关闭与浅色主题五种状态。它用于检查字体、排版和状态显示；真实面板使用系统的 vibrancy 背景。截图保存在 `docs/screenshots/`。

## 硬件冒烟测试

仅应在**带有发光 Apple 标志的 PROLED XDR MacBook Pro** 上运行调试版：

```sh
AUREOLE_SELF_TEST=1 .build/debug/Aureole
```

测试会临时接管亮度、改写标志光的亮度映射、点亮/熄灭标志光并播放呼吸；结束时自动恢复。它依次检查：

- 启动时的亮度接管与当前观感匹配；
- 30% 亮度落到预期附近；
- 呼吸会改变 LED 的渐变位置；
- 关闭会把 `LEBacklightMode` 写为 0，重新打开会恢复；
- 退出后精确还原开始时的亮度映射；
- 响度计、`SoundFollower` 的起落逻辑；
- 系统音频源可用；
- 用不触发权限弹窗的模拟音源跑通“选择音乐 → 声音变大 → 静音回落”的整条硬件链路。

平台与权限弹窗无法在自动化里代替用户确认，所以真实的 Core Audio tap 仍需手工确认一次。 

最近一次参考验证在 macOS 27.3.1、MacBook Pro（M5 Pro）上完成，`RESULT failures=0`。这只能说明该版本的硬件路径成立，不代表所有 macOS 版本或所有机型都受支持。

## 调试用环境变量

| 变量 | 作用 |
| --- | --- |
| `AUREOLE_RENDER_PANEL` | 在调试构建中渲染五种面板状态到指定目录后退出 |
| `AUREOLE_SELF_TEST` | 在调试构建中运行硬件冒烟测试 |
| `AUREOLE_OPEN_PANEL` | 启动后在调试构建中打开控制面板 |
| `AUREOLE_DISABLE_SWIFTPM_SANDBOX=1` | 仅把 SwiftPM 子进程的沙箱关闭（宿主平台本身禁止嵌套沙箱时使用） |

这些变量不属于应用的日常使用接口。
