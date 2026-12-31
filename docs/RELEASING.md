# 发布说明

Aureole 使用固定的版本号、Git 标签和 GitHub Releases。版本号在根目录的 `VERSION` 中；Git 标签为 `v<VERSION>`。

## 发布前

1. 更新 `VERSION`。
2. 更新 `CHANGELOG.md`，并新增 `docs/releases/v<VERSION>.md` 作为 GitHub Release 的说明。
3. 在支持的硬件上运行调试版的硬件冒烟测试，确认原有功能与新增功能都通过。
4. 检查 `git status`：源码、文档和版本号应已提交；`build/` 与 `dist/` 不入库。

## 生成 DMG

```sh
make dmg
```

或者：

```sh
./scripts/build-dmg.sh
```

生成的 `dist/Aureole-<VERSION>.dmg` 包含：

- `Aureole.app`
- 指向 `/Applications` 的拖放快捷方式
- 一份简短的安装说明 `Read Me.txt`

脚本同时生成 `dist/SHA256SUMS.txt`。可以用下面的方式核对：

```sh
hdiutil verify dist/Aureole-1.1.0.dmg
cd dist && shasum -a 256 -c SHA256SUMS.txt
```

`dist/` 被 Git 忽略，安装包作为 GitHub Release 资产上传，不提交到仓库。

## 标签与 GitHub Release

```sh
git add .
git commit -m "Release v1.1.0"
git tag -a v1.1.0 -m "Aureole 1.1.0"
git push origin main
git push origin v1.1.0
```

推送 `v*` 标签会触发 `.github/workflows/release.yml`：它校验标签与 `VERSION` 一致、构建 DMG、校验镜像，并把 DMG 与 `SHA256SUMS.txt` 附加到 GitHub Release。

`v1.0.0` 早于这套发布工作流，因此推送该标签不会自动创建 Release。如需同时发布初版，请在 GitHub 网页手动创建 `v1.0.0` Release，并附上 `dist/Aureole-1.0.0.dmg`。

也可以手动发布：

```sh
gh release create v1.1.0 \
  dist/Aureole-1.1.0.dmg dist/SHA256SUMS.txt \
  --title "Aureole 1.1.0" \
  --notes-file docs/releases/v1.1.0.md
```

## 签名与公证

仓库的默认构建使用 ad-hoc 签名，**没有经过 Apple 公证**。面向公众发布时，如果维护者拥有 Developer ID，可以让 `SIGN_IDENTITY` 指向证书，让 `codesign` 用 Developer ID 签名：

```sh
export SIGN_IDENTITY="Developer ID Application: Example (TEAMID)"
./scripts/build-dmg.sh
```

随后可用 `xcrun notarytool submit dist/Aureole-<VERSION>.dmg --keychain-profile <profile> --wait` 提交公证，并用 `xcrun stapler staple` 装订公证票据。CI 的默认工作流不使用 Developer ID，也不会自动提交公证。无论采用哪种方式，发布说明里都应如实写出签名状态。

## 版本记录

- `v1.0.0` 是最初版本。
- `v1.1.0` 加入音乐脉动、DMG 打包和公开发布文档。
- 之后每次发布都应新增一个 `docs/releases/vVERSION.md`，同时保留历次标签，不要重写已经推送的标签。
