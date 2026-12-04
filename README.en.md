<div align="center">
<p align="center">
  <img src="Resources/AppIcon.png" width="96" alt="Skills Manager icon" />
</p>
  <h1>Skills Manager</h1>
  <p><strong>Browse, search and sync your WorkBuddy Skills</strong></p>
  <p>Skill library · One-click path copy · Markdown preview · Auto sync from watched folders</p>
  <p><em>Native SwiftUI + AppKit, macOS 13+, frosted glass UI.</em></p>
  <p><a href="README.md">简体中文</a> · <strong>English</strong></p>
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
    <img src="assets/hero.svg" width="100%" alt="Skills Manager: skill library, search, auto sync and Markdown preview">
  </picture>
</p>

Skills Manager is a native macOS app for browsing, searching and syncing WorkBuddy Skills.

**Developer:** WeChat Official Account RStata (微信公众号 RStata)

## Features

- **Skill library**: reads skills from a backup folder and shows name, description, file count and modification date.
- **Search**: filters instantly by name, description, full path and file names inside each skill.
- **Copy path**: copy the full path with one click from the skill row, detail header or file list; reveal in Finder as well.
- **Markdown preview**: built-in renderer supports headings, tables, lists, blockquotes, code blocks, bold/italic, inline code and links. Switch between Preview and Source; click any `.md` file in the list to preview it.
- **Watched-folder sync**: configure any number of watched paths (default `~/.workbuddy/skills`). "Check for Updates" compares recursive file signatures (SHA-256) and latest modification times, then copies new or updated skills into the backup folder. Optional launch check and 10-minute automatic check.
- **Frosted glass UI**: translucent window, cards and panels built with `NSVisualEffectView`.
- **First-run setup**: choose or confirm the skill folder on first launch; it will not ask again.

## Downloads

| Chip | DMG file |
| --- | --- |
| Apple Silicon | `dist/Skills_Manager_AppleSilicon.dmg` |
| Intel | `dist/Skills_Manager_Intel.dmg` |

Both DMGs are ad-hoc signed and not notarized. If macOS says the developer cannot be verified, right-click the app and choose "Open", or run `xattr -cr "/Applications/Skills Manager.app"`.

## Getting started

1. On first launch, confirm or choose your skill backup folder (defaults to `~/Documents/DesktopOrganizer/其他文件/skills 备份`).
2. If the folder is in Documents or Desktop, macOS will ask for file access; click "Allow".
3. Use the gear icon in Settings to change the backup folder or add/remove/toggle watched paths.
4. Click "Check for Updates" in the toolbar to sync. The report shows added, updated and failed items.

Settings live in `UserDefaults` (`com.ac.skillsmanager`). To reset:

```bash
defaults delete com.ac.skillsmanager
```

## Project structure

```text
.
├── Sources/
│   ├── SkillsManagerApp.swift   # app entry and menus
│   ├── Models.swift             # settings, scanning, sync engine, path copy
│   └── Views.swift              # UI and Markdown renderer
├── Resources/
│   ├── AppIcon.png              # 1024px icon master
│   └── AppIcon.icns             # app icon
├── assets/
│   ├── hero.svg                 # light README hero
│   └── hero-dark.svg            # dark README hero
├── scripts/
│   ├── generate_icon.py         # icon generator (Pillow)
│   ├── generate_hero.py         # README hero generator
│   └── package_dmg.sh           # per-chip DMG packaging
├── build.sh                     # single-architecture build script
├── Info.plist
└── dist/                        # generated DMGs
```

## Build from source

Requirements:

- macOS 13 or later
- Xcode (SwiftUI macros need the `swift-plugin-server` shipped with Xcode; Command Line Tools alone is not enough)
- Python 3 + Pillow (only for regenerating the icon)

```bash
# Regenerate the icon (optional)
python3 scripts/generate_icon.py
iconutil -c icns build/AppIcon.iconset -o Resources/AppIcon.icns

# Regenerate the README hero images (optional)
python3 scripts/generate_hero.py

# Build one architecture (default output: Skills Manager.app in the project root)
./build.sh arm64       # Apple Silicon
./build.sh x86_64      # Intel

# Or build both architectures and package both DMGs at once
./scripts/package_dmg.sh
```

Artifacts are written to `dist/`. Both DMGs pass `hdiutil verify` and include a shortcut to `/Applications`.
