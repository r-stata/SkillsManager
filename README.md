<div align="center">
<p align="center">
  <img src="Resources/AppIcon.png" width="96" alt="Skills Manager 图标" />
</p>
  <h1>Skills Manager</h1>
  <p><strong>浏览、搜索、同步你的 WorkBuddy Skills</strong></p>
  <p>技能列表 · 路径一键复制 · Markdown 预览 · 监测路径自动同步</p>
  <p><em>Native SwiftUI + AppKit, macOS 13+, frosted glass UI.</em></p>
  <p><strong>简体中文</strong> · <a href="README.en.md">English</a></p>
</div>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%2B-1D1D1F" alt="macOS 13+">
  <img src="https://img.shields.io/badge/Swift-5-F05138" alt="Swift 5">
  <img src="https://img.shields.io/badge/SwiftUI%20%2B%20AppKit-native-0A84FF" alt="SwiftUI + AppKit">
  <img src="https://img.shields.io/badge/arm64%20%7C%20x86__64-30D158" alt="arm64 / x86_64">
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/hero-dark.svg">
    <img src="assets/hero.svg" width="100%" alt="Skills Manager：技能列表、搜索、自动同步与 Markdown 预览">
  </picture>
</p>

Skills Manager 是一个原生 macOS 应用，用来浏览、搜索和同步 WorkBuddy Skills。

**开发者：** 微信公众号 RStata

## 功能

- **Skill 浏览**：读取备份目录中的 skill，展示名称、描述、文件数、修改时间。
- **搜索**：按名称、描述、完整路径和内部文件名实时过滤。
- **复制路径**：skill 行、详情顶部、文件列表中均可一键复制完整路径，并可在 Finder 中显示。
- **Markdown 预览**：内置渲染器支持标题、表格、列表、引用、代码块、粗体/斜体、行内代码和链接，可在「预览 / 源码」之间切换；点击文件列表中的 `.md` 文件即可切换文档。
- **监测路径同步**：可配置任意数量的监测路径（默认 `~/.workbuddy/skills`），点击「检查更新」后按递归文件签名（SHA-256）与最新修改时间判断新增或更新，并自动复制替换到备份目录。支持启动时检查和每 10 分钟自动检查。
- **磨砂玻璃界面**：基于 `NSVisualEffectView` 的半透明窗口、卡片和面板。
- **首次启动引导**：第一次打开时确认 skill 文件夹路径，之后不再提示。

## 下载

| 芯片 | DMG 文件 |
| --- | --- |
| Apple Silicon（M 系列） | `dist/Skills_Manager_AppleSilicon.dmg` |
| Intel | `dist/Skills_Manager_Intel.dmg` |

两份 DMG 均为 ad-hoc 签名、未公证。若系统提示无法验证开发者，可右键点击应用选择「打开」，或执行 `xattr -cr "/Applications/Skills Manager.app"`。

## 使用说明

1. 首次启动会弹出路径设置窗口，确认或选择你的 skill 备份目录（默认指向 `~/Documents/DesktopOrganizer/其他文件/skills 备份`）。
2. 若目录位于「文稿」或「桌面」等受保护位置，macOS 会请求访问权限，请点击「允许」。
3. 在设置（齿轮图标）中可以修改备份目录、增删或启停监测路径。
4. 点击工具栏的「检查更新」开始同步；检查结果会显示新增、更新和失败数量及明细。

设置保存在 `UserDefaults`（`com.ac.skillsmanager`）。恢复初始状态：

```bash
defaults delete com.ac.skillsmanager
```

## 项目结构

```text
.
├── Sources/
│   ├── SkillsManagerApp.swift   # 应用入口与菜单
│   ├── Models.swift             # 设置、扫描、同步引擎、路径复制
│   └── Views.swift              # 界面与 Markdown 渲染器
├── Resources/
│   ├── AppIcon.png              # 图标主图（1024）
│   └── AppIcon.icns             # 应用图标
├── assets/
│   ├── hero.svg                 # README 浅色头图
│   └── hero-dark.svg            # README 深色头图
├── scripts/
│   ├── generate_icon.py         # 图标生成脚本（Pillow）
│   ├── generate_hero.py         # hero 头图生成脚本
│   └── package_dmg.sh           # 按芯片打包 DMG
├── build.sh                     # 单架构编译脚本
├── Info.plist
└── dist/                        # 生成的 DMG
```

## 从源码构建

要求：

- macOS 13 或更高版本
- Xcode（SwiftUI 宏需要 Xcode 自带的 `swift-plugin-server`；仅安装 Command Line Tools 不够）
- Python 3 + Pillow（仅重新生成图标时需要）

```bash
# 重新生成图标（可选）
python3 scripts/generate_icon.py
iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns

# 重新生成 README 头图（可选）
python3 scripts/generate_hero.py

# 构建单个架构（默认输出到项目根目录的 Skills Manager.app）
./build.sh arm64       # Apple Silicon
./build.sh x86_64      # Intel

# 或一次构建两个架构并生成两份 DMG
./scripts/package_dmg.sh
```

构建产物位于 `dist/`。两份 DMG 均通过 `hdiutil verify` 校验，并包含指向 `/Applications` 的快捷方式。
