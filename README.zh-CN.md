<div align="center">

<img src="Resources/AppIcon.iconset/icon_256x256.png" width="120" alt="ClipVault 图标">

# ClipVault 剪贴宝

**优雅记住你复制过的一切。**

精致、原生的 macOS 剪贴板历史管理工具。
Universal Binary — 原生支持 **Apple 芯片（M 系列）** 与 **Intel** 芯片，需 macOS 13+。

[English](README.md) · [繁體中文](README.zh-TW.md) · **简体中文**

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![Arch](https://img.shields.io/badge/arch-arm64%20%7C%20x86__64-purple)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

<img src="docs/screenshots/panel-dark-zh-Hans.png" width="760" alt="ClipVault 主面板">

</div>

## ✨ 功能特色

- 📋 **完整剪贴板历史** — 纯文本、富文本（RTF）、图片、文件、链接、HEX 色值，全部自动记录
- 🕐 **清晰的时间记录** — 每条保存「复制时间 + 最近使用时间 + 使用次数」；列表按 今天／昨天／本周／更早 分组，悬停与预览可查看完整时间戳
- ⌨️ **全局快捷键** — 任何地方按 `⇧⌘V` 呼出面板（可完全自定义）
- ⚡ **瞬间粘贴** — 点击或按 `⏎` 直接粘贴回原来使用的应用；`⌘1`–`⌘9` 秒贴前九条；`⌥⏎` 以纯文本粘贴
- 🔍 **即时搜索 + 智能分类** — 输入即筛选；自动识别链接与 HEX 色值（附实时色板）
- 📌 **固定收藏** — 常用内容固定置顶，永不被清除
- 👁 **空格键预览** — 按 `Space` 打开 Quick Look 式预览与完整元数据
- 🌐 **语言自定义** — 简体中文、繁体中文、English，即时切换或跟随系统
- 🔄 **自动更新** — 内置 Sparkle：应用会自动检查新版本、弹出更新通知，并可自动下载安装
- 🎨 **精致界面** — 毛玻璃面板、渐变主题、深浅色模式、来源应用图标、可拖拽内容到其他应用
- 🔒 **隐私优先** — 自动跳过密码管理器标记的敏感内容；数据 100% 存储在本机
- ♻️ **智能去重** — 重复复制相同内容自动合并置顶并累计次数，不产生重复记录

## 📦 安装

到 [**Releases**](https://github.com/xiewei3536/ClipVault/releases/latest) 下载最新的 `ClipVault-x.y.z.dmg`，打开后把 **ClipVault** 拖进 **应用程序** 文件夹。

首次启动：

1. 应用为本机 ad-hoc 签名 — 第一次请右键 **ClipVault.app** → **打开**（通过 Gatekeeper）
2. 菜单栏会出现 📋 图标，按 `⇧⌘V` 打开面板
3. 要「直接粘贴」到其他应用，请按提示在 **系统设置 → 隐私与安全性 → 辅助功能** 中允许 ClipVault。未授权时内容仍会复制好，自己按 `⌘V` 即可

> 更新新版本后，可能需要重新授权辅助功能（先在列表中按 **−** 移除 ClipVault，再重新添加），因为 ad-hoc 签名在不同构建间会变化。在 ClipVault 的 **设置 → 通用 → 修复授权…** 可一键完成。

## ⌨️ 快捷键

| 快捷键 | 动作 |
|---|---|
| `⇧⌘V` | 开关面板（可自定义） |
| `↑` `↓` | 移动选择 |
| `⏎` | 粘贴 |
| `⌥⏎` | 以纯文本粘贴 |
| `Space` | 预览（完整内容 + 精确时间戳） |
| `⌘1`–`⌘9` | 快速粘贴第 1–9 条 |
| `⌘P` | 固定／取消固定 |
| `⌘⌫` | 删除选中项 |
| `⌘,` | 设置 |
| `Esc` | 清除搜索／关闭 |

## 🛠 从源码构建

要求：macOS 13+、Swift 5.9+（Xcode 或 Command Line Tools 均可）。

```bash
git clone https://github.com/xiewei3536/ClipVault.git
cd ClipVault
./Scripts/build.sh        # → dist/ClipVault.app（arm64 + x86_64 通用二进制）
```

其他命令：

```bash
swift build                                  # 调试构建（本机架构）
swift run ClipVault --snapshot /tmp/shots    # 离屏渲染 UI 截图（开发工具）
swift Scripts/make_icon.swift "$PWD"         # 重新生成应用图标
./Scripts/release.sh 1.2.3                   # 构建、打包 DMG、签名 appcast、发布 GitHub Release
```

推送 `v*` 标签时，GitHub Actions 也会自动构建并发布（见 `.github/workflows/release.yml`）。

## 🗂 数据与隐私

历史记录存储在本机 `~/Library/Application Support/ClipVault/`（JSON 索引 + 图片/RTF Blob 文件）。所有数据不离开你的 Mac — 唯一的网络访问是 Sparkle 向 GitHub Releases 检查更新。

## 📄 许可证

[MIT](LICENSE)
