# 参与贡献

感谢你愿意改进 Aureole。这是一个小型的原生 macOS 工具，欢迎 bug 报告、文档修正和范围清晰的 pull request。

## 开始之前

- **先开 issue**：较大的功能或行为变化，请先提交 issue 说明使用场景，避免做了之后才发现方向不对。
- **范围**：Aureole 只面向带发光 Apple 标志的 PROLED XDR MacBook Pro。与硬件控制无关、或无法在真机上合理验证的改动请先讨论。
- **隐私**：提交日志或截图前，请移除用户名、序列号、文件绝对路径等个人信息。

## 开发环境

需要 macOS、Xcode 16 或更新版本（或带 Swift 6 的 Command Line Tools），以及 Xcode Command Line Tools 提供的 `hdiutil`、`codesign` 等工具。

克隆本仓库后，在仓库根目录运行：

```sh
make app    # build/Aureole.app
make dmg    # dist/Aureole-<VERSION>.dmg
```

`VERSION` 文件保存当前版本号；`scripts/build-app.sh` 会读取它。也可以直接用 SwiftPM：

```sh
swift build --product Aureole
```

## 改动检查

- `swift build` 应无错误（编译器可能针对 Command Line Tools 的搜索路径给出 warning）。
- 修改 shell 脚本后请运行 `bash -n scripts/*.sh`。
- 修改界面后，可按 [docs/TESTING.md](docs/TESTING.md) 的说明离屏渲染面板截图，确认深浅色与五种光效都正常。
- 修改硬件控制或光效后，请在支持的 MacBook Pro 上运行调试版的硬件冒烟测试；这会临时改动标志光并自动还原亮度映射，运行前请确保不会打扰正在进行的演示。
- CI 仅检查编译是否通过，**不能替代真机验证**：CI 没有发光标志，也不能替用户确认系统音频权限。

## 代码风格

- 应用层入口与状态在 `Sources/Aureole/`；硬件抽象与光效在 `Sources/AureoleCore/`。
- 保持 `AppModel` 为主线程状态源，新功能优先在已有模型上增加方法。
- UI 文案使用简体中文；代码注释与类型名用英文。
- 不要引入网络请求、分析 SDK 或额外的自动更新器。
- 改动第三方来源的核心代码时，请保留原版权声明并更新 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 提交 pull request

1. 从 `main` 创建分支。
2. 保持提交聚焦；说明改了什么、为什么，以及如何在真机上验证。
3. 如果是 UI 变化，附上深浅色截图。
4. 如果新增权限或隐私相关行为，请同时更新 [PRIVACY.md](PRIVACY.md) 与 `Resources/Info.plist` 的使用说明。

提交贡献即表示你同意以本仓库的 [MIT License](LICENSE) 授权该贡献。
