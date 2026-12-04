#!/usr/bin/env python3
"""生成 README 用的深浅两套 hero 头图（SVG）。"""
from pathlib import Path
from string import Template

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"

TEMPLATE = Template("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 320" width="1200" height="320" role="img" aria-label="Skills Manager: browse, search and sync WorkBuddy skills">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="$bg0"/>
      <stop offset="0.55" stop-color="$bg1"/>
      <stop offset="1" stop-color="$bg2"/>
    </linearGradient>
    <linearGradient id="glass" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="$glass0" stop-opacity="$glass0op"/>
      <stop offset="1" stop-color="$glass1" stop-opacity="$glass1op"/>
    </linearGradient>
    <linearGradient id="accent" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#3E6BFF"/>
      <stop offset="1" stop-color="#A855F7"/>
    </linearGradient>
    <filter id="soft" x="-40%" y="-40%" width="180%" height="180%">
      <feGaussianBlur stdDeviation="24"/>
    </filter>
    <filter id="cardShadow" x="-30%" y="-30%" width="160%" height="180%">
      <feDropShadow dx="0" dy="10" stdDeviation="16" flood-color="$shadow" flood-opacity="$shadowop"/>
    </filter>
  </defs>

  <rect width="1200" height="320" rx="24" fill="url(#bg)"/>
  <circle cx="170" cy="60" r="120" fill="$blob1" fill-opacity="$blob1op" filter="url(#soft)"/>
  <circle cx="930" cy="285" r="150" fill="$blob2" fill-opacity="$blob2op" filter="url(#soft)"/>
  <circle cx="600" cy="20" r="95" fill="$blob3" fill-opacity="$blob3op" filter="url(#soft)"/>

  <!-- 主窗口 -->
  <g filter="url(#cardShadow)">
    <rect x="72" y="48" width="700" height="224" rx="24" fill="url(#glass)" stroke="$stroke" stroke-opacity="$strokeop" stroke-width="1.5"/>
  </g>
  <path d="M72 92 H772" stroke="$stroke" stroke-opacity="$dividerop" stroke-width="1"/>
  <circle cx="100" cy="70" r="6" fill="#FF5F57"/>
  <circle cx="120" cy="70" r="6" fill="#FFBD2E"/>
  <circle cx="140" cy="70" r="6" fill="#28C840"/>

  <!-- 搜索框 -->
  <rect x="602" y="58" width="152" height="26" rx="13" fill="$pill" fill-opacity="$pillop" stroke="$stroke" stroke-opacity="$strokeop"/>
  <circle cx="620" cy="71" r="5.5" fill="none" stroke="$icon" stroke-width="2"/>
  <path d="M624 75 L629 80" stroke="$icon" stroke-width="2" stroke-linecap="round"/>
  <rect x="636" y="67" width="86" height="7" rx="3.5" fill="$icon" fill-opacity="0.5"/>

  <!-- 侧栏 skill 列表 -->
  <rect x="72" y="92" width="198" height="180" fill="$panel" fill-opacity="$panelop"/>
  <path d="M270 92 V272" stroke="$stroke" stroke-opacity="$dividerop"/>
  $sidebar_rows

  <!-- 详情区 -->
  <rect x="294" y="110" width="150" height="14" rx="7" fill="$strong" fill-opacity="0.88"/>
  <rect x="294" y="132" width="270" height="7" rx="3.5" fill="$sub" fill-opacity="0.55"/>
  <rect x="294" y="152" width="456" height="104" rx="14" fill="$preview" fill-opacity="$previewop" stroke="$stroke" stroke-opacity="$strokeop"/>
  <rect x="310" y="168" width="424" height="20" rx="6" fill="$rowfill" fill-opacity="$rowop"/>
  <rect x="310" y="194" width="424" height="16" rx="5" fill="$rowfill" fill-opacity="$cellop"/>
  <rect x="310" y="215" width="424" height="16" rx="5" fill="$rowfill" fill-opacity="$cellop2"/>
  <rect x="310" y="236" width="424" height="16" rx="5" fill="$rowfill" fill-opacity="$cellop"/>
  <rect x="310" y="168" width="106" height="20" rx="6" fill="#6C8CFF" fill-opacity="0.28"/>
  <rect x="310" y="236" width="86" height="16" rx="5" fill="#A855F7" fill-opacity="0.30"/>
  <rect x="426" y="242" width="116" height="6" rx="3" fill="$sub" fill-opacity="0.45"/>

  <!-- 右侧功能卡片 -->
  <g filter="url(#cardShadow)">
    <rect x="818" y="58" width="310" height="66" rx="18" fill="url(#glass)" stroke="$stroke" stroke-opacity="$strokeop" stroke-width="1.2"/>
  </g>
  <rect x="834" y="74" width="34" height="34" rx="11" fill="url(#accent)" fill-opacity="0.20"/>
  <circle cx="851" cy="87" r="6.5" fill="none" stroke="#4C7CFF" stroke-width="2.4"/>
  <path d="M856 92 L861 97" stroke="#4C7CFF" stroke-width="2.4" stroke-linecap="round"/>
  <text x="882" y="88" font-family="-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif" font-size="15" font-weight="600" fill="$strong">Search</text>
  <text x="882" y="108" font-family="-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif" font-size="11" fill="$sub">name · path · content</text>

  <g filter="url(#cardShadow)">
    <rect x="846" y="140" width="310" height="66" rx="18" fill="url(#glass)" stroke="$stroke" stroke-opacity="$strokeop" stroke-width="1.2"/>
  </g>
  <rect x="862" y="156" width="34" height="34" rx="11" fill="url(#accent)" fill-opacity="0.20"/>
  <path d="M870 173 H887 M884 168 L889 173 L884 178" stroke="#4C7CFF" stroke-width="2.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M888 166 H881 M876 171 L871 166 L876 161" stroke="#A855F7" stroke-width="2.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
  <text x="910" y="170" font-family="-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif" font-size="15" font-weight="600" fill="$strong">Auto sync</text>
  <text x="910" y="190" font-family="-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif" font-size="11" fill="$sub">detect · copy · replace</text>

  <g filter="url(#cardShadow)">
    <rect x="818" y="222" width="310" height="66" rx="18" fill="url(#glass)" stroke="$stroke" stroke-opacity="$strokeop" stroke-width="1.2"/>
  </g>
  <rect x="834" y="238" width="34" height="34" rx="11" fill="url(#accent)" fill-opacity="0.20"/>
  <rect x="845" y="246" width="20" height="18" rx="3" fill="none" stroke="#4C7CFF" stroke-width="2"/>
  <path d="M849 251 H861 M849 255 H857" stroke="#4C7CFF" stroke-width="1.6" stroke-linecap="round"/>
  <text x="882" y="252" font-family="-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif" font-size="15" font-weight="600" fill="$strong">Markdown preview</text>
  <text x="882" y="272" font-family="-apple-system,BlinkMacSystemFont,Segoe UI,sans-serif" font-size="11" fill="$sub">tables · code · links</text>
</svg>
""")


def sidebar_rows(theme: dict) -> str:
    rows = []
    for i, width in enumerate((78, 64, 86, 70, 58)):
        y = 110 + i * 32
        rows.append(
            f'  <rect x="88" y="{y}" width="172" height="26" rx="9" '
            f'fill="{theme["rowfill"]}" fill-opacity="{theme["rowop"]}"/>\n'
            f'  <circle cx="104" cy="{y + 13}" r="5" fill="url(#accent)" fill-opacity="0.72"/>\n'
            f'  <rect x="116" y="{y + 9}" width="{width}" height="6" rx="3" '
            f'fill="{theme["strong"]}" fill-opacity="0.72"/>\n'
            f'  <rect x="116" y="{y + 18}" width="{width + 32}" height="4" rx="2" '
            f'fill="{theme["sub"]}" fill-opacity="0.48"/>'
        )
    return "\n".join(rows)


LIGHT = dict(
    bg0="#EEF3FF", bg1="#F7F4FF", bg2="#EAFBFF",
    glass0="#FFFFFF", glass1="#FFFFFF", glass0op="0.88", glass1op="0.56",
    stroke="#FFFFFF", strokeop="0.92", dividerop="0.65",
    shadow="#23305C", shadowop="0.14",
    blob1="#6C9BFF", blob1op="0.30", blob2="#A855F7", blob2op="0.20",
    blob3="#64D2FF", blob3op="0.18",
    pill="#FFFFFF", pillop="0.78", panel="#FFFFFF", panelop="0.40",
    preview="#FFFFFF", previewop="0.62",
    rowfill="#FFFFFF", rowop="0.68", cellop="0.46", cellop2="0.36",
    strong="#252B3D", sub="#697186", icon="#6B7285",
)

DARK = dict(
    bg0="#111424", bg1="#181B2E", bg2="#101A26",
    glass0="#323752", glass1="#252A42", glass0op="0.72", glass1op="0.52",
    stroke="#FFFFFF", strokeop="0.16", dividerop="0.12",
    shadow="#000000", shadowop="0.38",
    blob1="#3E6BFF", blob1op="0.32", blob2="#A855F7", blob2op="0.26",
    blob3="#22D3EE", blob3op="0.16",
    pill="#FFFFFF", pillop="0.10", panel="#FFFFFF", panelop="0.06",
    preview="#FFFFFF", previewop="0.09",
    rowfill="#FFFFFF", rowop="0.10", cellop="0.08", cellop2="0.06",
    strong="#F3F5FA", sub="#A9B1C8", icon="#A9B1C8",
)


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)
    for filename, theme in (("hero.svg", LIGHT), ("hero-dark.svg", DARK)):
        values = dict(theme)
        values["sidebar_rows"] = sidebar_rows(theme)
        (ASSETS / filename).write_text(
            TEMPLATE.substitute(values), encoding="utf-8"
        )
        print(f"已生成：{ASSETS / filename}")


if __name__ == "__main__":
    main()
