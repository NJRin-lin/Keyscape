# Keyscape

Keyscape 是一款离线使用的 macOS 钢琴调性学习工具。选择一个自然大调或自然小调，就能同时看到它在钢琴键盘和高、低音谱表上的位置，适合练琴时快速熟悉调号与音阶。

## 下载

[下载 macOS 安装镜像 Keyscape-macOS.dmg](release/Keyscape-macOS.dmg)

## 功能

- 显示 C2–B5 的四个八度钢琴键盘，并同步显示相同音域的高音谱表和低音谱表。
- 支持自然大调与自然小调，可通过调性列表或圆圈五度图选择调性。
- 保留常用的升号、降号调性拼写；主音和调内音会在键盘与谱面上对应标示。
- 可隐藏调外音，方便专注查看当前音阶。
- 点击并按住琴键可听到钢琴音，同时突出谱面上的对应音符。
- 图标采用高音谱号、五线谱与音符设计。

## 安装与打开

1. 下载上方的 DMG 文件并双击打开。
2. 将 `Keyscape.app` 拖到窗口中的“Applications / 应用程序”快捷方式。
3. 从“应用程序”文件夹打开 Keyscape。

此版本适用于 **macOS 14 或更新版本的 Apple 芯片 Mac（Apple Silicon）**，暂不支持 Intel Mac。应用无需网络连接。

应用使用本机临时签名，没有 Developer ID 公证。首次从网络下载后，macOS 可能显示无法验证开发者的提示。请确认应用来自本项目，再到“系统设置 → 隐私与安全性”中选择仍要打开；操作说明见 [Apple 支持：安全地打开 Mac 上的 App](https://support.apple.com/zh-cn/102445)。

## 从源码构建

需要 macOS 14 或更新版本、Xcode Command Line Tools 和 Python 3。在项目目录运行：

```sh
./build-app.sh
```

构建完成后，应用位于 `dist/Keyscape.app`。如需重新生成可分发的 DMG 安装镜像，运行：

```sh
./package-dmg.sh
```

安装镜像会生成在 `dist/Keyscape-macOS.dmg`。自行构建的版本也使用本机临时签名；向其他用户分发时，系统可能显示相同的安全提示。