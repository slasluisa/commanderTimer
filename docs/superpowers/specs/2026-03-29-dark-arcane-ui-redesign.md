# Dark Arcane UI Redesign — Commander Timer

**Date:** 2026-03-29
**Scope:** Full visual overhaul + file decomposition. No feature changes.

## Overview

Redesign the Commander Timer iOS app from its current light/pastel prototype aesthetic to a "Dark Arcane" theme — deep purples, blacks, magical glow effects, serif typography. The app should feel like a grimoire: mysterious, atmospheric, immersive. Simultaneously decompose the 1,305-line ContentView.swift into focused files with a centralized design system.

## Design System (ArcaneTheme.swift)

### Color Palette

**Background tiers (darkest to lightest):**

| Name     | Hex       | Usage                        |
|----------|-----------|------------------------------|
| Void     | `#0A0A12` | Deepest background           |
| Obsidian | `#12101E` | Surface cards, sections      |
| Dusk     | `#1E1A2E` | Elevated surfaces            |
| Amethyst | `#2D1B4E` | Accent glow base             |

**Accent colors:**

| Name          | Hex       | Usage                                  |
|---------------|-----------|----------------------------------------|
| Arcane Violet | `#7F5AF0` | Primary accent, active states, buttons |
| Ether Blue    | `#9AE3FF` | Secondary accent, links                |
| Relic Gold    | `#D4AF37` | Borders, dividers, highlights          |
| Blood Rose    | `#E05577` | Destructive, eliminated, poison        |

**Text colors:**

| Name       | Value                          | Usage                    |
|------------|--------------------------------|--------------------------|
| Cream      | `#E8E0F0`                     | Primary text, life totals|
| Mist       | `rgba(255,255,255,0.5)`       | Body text, labels        |
| Faded      | `rgba(255,255,255,0.35)`      | Metadata, timestamps     |
| Lavender   | `#C4B5FD`                     | Highlighted labels       |

### Typography

All system fonts — no custom font bundles required.

| Role              | Font                              | Usage                              |
|-------------------|-----------------------------------|------------------------------------|
| Life totals       | Georgia Bold, 96pt                | Hero numbers on battlefield tiles  |
| Section titles    | Georgia Regular, 22–24pt          | Command Center headings, nav titles|
| Player names      | Georgia Bold, 14–17pt             | Tile headers, player list          |
| Body / labels     | SF Pro (system), 11–14pt          | Metadata, clock times, counters    |
| Monospaced digits | SF Pro Monospaced Digit           | Timers, life totals in lists       |
| Flavor text       | Palatino Italic, 13pt             | Victory/defeat messages, quotes    |

### Textures & Effects

- **Radial glow:** Subtle `radialGradient` overlay behind active elements (Arcane Violet at ~12% opacity, fading to transparent).
- **Noise grain:** Very low opacity (~3–4%) repeating pattern on surfaces for tactile depth.
- **Gold borders:** 1px `Relic Gold` at 10–15% opacity on cards and section containers.
- **Vertical gradient depth:** Void-to-Obsidian gradients on scrollable backgrounds.
- **Text shadow glow:** Life totals get `shadow(color: arcaneViolet.opacity(0.3), radius: 20)`.
- **Active player border:** 2px Arcane Violet stroke with `shadow(color: arcaneViolet.opacity(0.3), radius: 8)` on the active tile.

### Button Styles

**PrimaryActionButtonStyle (Arcane Violet):**
- Background: `linearGradient` from `arcaneViolet.opacity(0.25)` to `arcaneViolet.opacity(0.1)`
- Border: 1px `arcaneViolet.opacity(0.3)`
- Text: Lavender (`#C4B5FD`), bold
- Shape: RoundedRectangle cornerRadius 10

**SecondaryActionButtonStyle (Ghost):**
- Background: `white.opacity(0.04)`
- Border: 1px `white.opacity(0.08)`
- Text: `white.opacity(0.5)`, semibold
- Shape: RoundedRectangle cornerRadius 10

**DestructiveButtonStyle (Blood Rose):**
- Background: `bloodRose.opacity(0.15)`
- Border: 1px `bloodRose.opacity(0.3)`
- Text: Blood Rose, bold

### Player Tile Themes (8 presets, darkened)

| #  | Primary   | Secondary | Description     |
|----|-----------|-----------|-----------------|
| 1  | `#8B3A1A` | `#D4713A` | Deep ember      |
| 2  | `#1A3A5C` | `#3A7ABD` | Ocean depths    |
| 3  | `#1A4A2A` | `#3A8A4A` | Dark forest     |
| 4  | `#6B1A3A` | `#C04060` | Crimson shadow  |
| 5  | `#2D1B5E` | `#6B3FD0` | Arcane purple   |
| 6  | `#1A2A5C` | `#3060C0` | Midnight blue   |
| 7  | `#5C4A0A` | `#B89A20` | Ancient gold    |
| 8  | `#1A1A2E` | `#3A3A5E` | Twilight slate  |

Each tile gets a thin Relic Gold border at 12% opacity and a radial inner glow (white at 6%, centered, fading to transparent at 70%).

## Battlefield Redesign (BattlefieldViews.swift)

### BattlefieldScreen

- **Background:** `Void` to `Obsidian` vertical `LinearGradient`, `ignoresSafeArea`.
- **Remove the black `RoundedRectangle` container.** Tiles sit directly on the background.
- Tile gap reduced from 10px to 5px.
- Padding around the board: 12px (down from 30px) to maximize tile real estate.
- Layout logic for 2/3/4+ players remains the same.

### BattlefieldTile

- **Background:** `LinearGradient` from `theme.secondaryHex` to `theme.primaryHex` (135deg), same as current but with darkened theme colors.
- **Inner glow overlay:** `radialGradient(ellipse at 40% 30%, white.opacity(0.08), transparent)`.
- **Noise texture overlay:** Very subtle grain at 3% opacity.
- **Gold border:** 1px `relicGold.opacity(0.12)`.
- **Corner radius:** 20px (down from 34px for tighter composition).
- **Active player indicator:** Replace the white stroke with 2px Arcane Violet stroke + violet shadow glow.

**Header row (top of tile):**
- Player name: Georgia Bold 14pt, Cream color. Top-left.
- Clock time: SF Pro 10pt, Faded color. Below name.
- LIVE badge (active player only): `arcaneViolet.opacity(0.3)` fill, 1px `arcaneViolet.opacity(0.5)` border, Lavender text, small capsule/rounded-rect.

**Life total (center):**
- Georgia Bold, large (scale factor 0.4 minimum), Cream color.
- `shadow(color: arcaneViolet.opacity(0.3), radius: 20)` for glow.
- Tappable for manual life entry (unchanged).

**Counter badges (bottom of tile):**
- Poison: Blood Rose tint (`bloodRose.opacity(0.2)` fill, `bloodRose.opacity(0.3)` border, `#FF8AAA` text).
- Energy: Ether Blue tint (`etherBlue.opacity(0.12)` fill, `etherBlue.opacity(0.2)` border, `#9AE3FF` text).
- Other counters: Default to Dusk fill with Mist text.

### LifeAdjustButton

- Replace bare SF Symbols with contained buttons: 44x44 `RoundedRectangle(cornerRadius: 10)`.
- Fill: `white.opacity(0.06)`, border: 1px `white.opacity(0.1)`.
- Symbol color: `white.opacity(0.5)`.
- Tap = ±1, long press = ±10 (unchanged behavior).

### Eliminated State

- Overlay: `Color(hex: "#0A0A12").opacity(0.75)` (heavier than current 0.45 black).
- Blood Rose radial glow: `radialGradient(ellipse at center, bloodRose.opacity(0.1), transparent at 70%)`.
- "DEFEATED" text: Georgia Bold, Blood Rose (`#FF8AAA`), letter-spacing 2.
- Defeat message: Palatino Italic, `rgba(200,180,220,0.5)`.

### CenterHub

- **Replace hexagon with circle (scrying orb):**
  - Size: 72x72.
  - Background: `radialGradient(circle at 35% 35%, amethyst, void)`.
  - Border: 2px `relicGold.opacity(0.3)`.
  - Shadow: `shadow(color: arcaneViolet.opacity(0.2), radius: 20)` + `inner shadow arcaneViolet.opacity(0.1)`.
  - Menu icon: SF Symbol `line.3.horizontal` in `relicGold.opacity(0.7)`.
- **Pass Turn button:** Arcane Violet capsule (PrimaryActionButtonStyle).
- **Active player label:** Georgia Italic 10pt, `rgba(200,180,220,0.5)`, e.g. "Jace's turn".
- **Remove the Hexagon shape** — no longer needed.

## Command Center Redesign (CommandCenterViews.swift)

### Presentation

- Change from `.sheet` to `.fullScreenCover` for the Command Center.
- Background: Void-to-Obsidian vertical gradient, `ignoresSafeArea`.

### Navigation Bar

- Title: "Command Center" in Georgia serif 18pt, Cream color.
- Close button: "CLOSE" text in `relicGold.opacity(0.6)`, letter-spacing 1, top-right.

### Tab Bar

- Custom tab bar replacing the system `TabView` tab items.
- Horizontal row of 5 labels with equal spacing.
- Active tab: Lavender text, bold, 2px Arcane Violet bottom border.
- Inactive tabs: Faded text (`white.opacity(0.35)`).
- Thin `white.opacity(0.04)` divider below tab bar.

### GameCenterView

- Replace `Form` with `ScrollView` containing custom sections.
- **Match section:** Obsidian card with gold border. Three metric cards in a horizontal row (Game Clock, Current Turn, Turn #) — each with uppercase label in Faded, value in Georgia 20pt Cream. Below: Pass Turn (primary) and Pause Clock (secondary) buttons.
- **Players section:** Obsidian card with gold border. Player stepper at top. Player rows: active player gets violet-tinted background + glowing dot, inactive players get minimal dark rows. Each row shows name + life total in Georgia.
- **Reset section:** "New Game" as DestructiveButtonStyle.

### ToolsView

- Replace `SectionCard` background with Obsidian + gold border cards.
- **Dice & Coin:** Sides and Quantity displayed in small metric cards. Sliders get violet `tint(.arcaneViolet)`. Roll/High Roll/Coin buttons in primary/secondary styles.
- **Timers:** MetricPill restyled with Obsidian background + subtle border. Timer values in Georgia monospaced digits.
- **History:** Entries as dark rows with subtle borders. Message in Mist, timestamp in Faded.

### CardSearchView (CardViews.swift)

- Replace `List` with `ScrollView` + custom rows.
- Search bar: custom `TextField` in dark rounded rectangle with border.
- Card rows: Obsidian background, gold-tinted price text, Georgia card name, card image thumbnails stay as-is.
- Loading overlay: styled `ProgressView` with arcane text.

### CardDetailSheet

- Stays as a sheet (contextual).
- Background: Void-to-Obsidian gradient.
- Card name: Georgia Bold 30pt (unchanged size).
- Market section: SectionCard with Obsidian background, gold borders. Price in Relic Gold.
- Legality badges: `legal` = green-tinted capsule (unchanged logic), `not_legal` = dark capsule with Faded text.
- Printings: same layout, restyled with dark rows.

### ModesView

- Same structure: one SectionCard per ModeKind.
- Restyle with Obsidian cards + gold borders.
- Current card display: additional 1px Arcane Violet border with glow for emphasis.
- Toggle, Draw/Reshuffle buttons in arcane button styles.

### SettingsView

- Replace `Form` with `ScrollView` + custom sections.
- Sliders: `.tint(.arcaneViolet)`.
- "Apply Defaults" in primary style, "New Game" in destructive style.
- Feature set description: Palatino Italic, Faded color.

### PlayerDetailSheet

- Stays as a `.sheet` with `.large` detent.
- Background: Void-to-Obsidian gradient.
- Replace `Form` with `ScrollView` + custom sections (Obsidian cards, gold borders).
- Text fields: dark rounded rectangles with subtle borders, Mist text, Faded placeholder.
- Theme picker: darkened swatches with gold selection ring (2px `relicGold.opacity(0.4)` border on selected).
- Counter steppers: styled inline with dark backgrounds.
- Commander damage editor: same structure, restyled.

### ManualLifeSheet

- Stays as a `.sheet` with `.medium` detent.
- Background: Void-to-Obsidian gradient.
- Life display: Georgia Bold 42pt, Cream, violet text-shadow glow.
- Numpad: 3-column grid of dark rounded rectangles (`white.opacity(0.04)` fill, `white.opacity(0.08)` border). "Set" button in PrimaryActionButtonStyle.

## Shared Components (SharedComponents.swift)

### SectionCard

- Background: Obsidian (`#12101E`) solid fill in `RoundedRectangle(cornerRadius: 14)`.
- Border: 1px `relicGold.opacity(0.1)`.
- Title: Georgia 15pt, Lavender.
- Subtitle: Faded text.
- Padding: 14px.

### MetricPill

- Background: Obsidian fill, 1px `white.opacity(0.06)` border, `RoundedRectangle(cornerRadius: 10)`.
- Label: uppercase, 9pt, Faded, letter-spacing 1.
- Value: Georgia 20pt, Cream.

### SmallCounterBadge

- Semantically tinted per counter type (poison = Blood Rose, energy = Ether Blue, default = Dusk/Mist).
- Border: 1px at 20–30% of the tint color.
- Fill: tint color at 12–20%.
- Text: lighter variant of the tint.

### FlowLayout

- No visual changes — this is a layout utility.

## File Decomposition

| File                      | Contents                                                              | Lines (est.) |
|---------------------------|-----------------------------------------------------------------------|-------------|
| `ArcaneTheme.swift`       | Color constants, font helpers, button styles, Color.init(hex:)        | ~120        |
| `BattlefieldViews.swift`  | TableEdge enum, BattlefieldScreen, BattlefieldBoard, BattlefieldTile, RotatedLifeFace, LifeAdjustButton, CenterHub | ~300        |
| `CommandCenterViews.swift` | CommandCenterTab enum, CommandCenterSheet, GameCenterView, ToolsView, ModesView, SettingsView | ~380        |
| `CardViews.swift`         | CardSearchView, CardDetailSheet, AsyncCardImage                       | ~180        |
| `SharedComponents.swift`  | SectionCard, MetricPill, SmallCounterBadge, FlowLayout               | ~100        |
| `ContentView.swift`       | ContentView entry point only                                          | ~10         |
| `GameStore.swift`         | Unchanged. `formattedDuration` extension stays here (it accesses GameStore state). | ~443   |
| `Models.swift`            | PlayerTheme.presets hex values updated to darkened palette             | ~283        |
| `ScryfallService.swift`   | Unchanged                                                             | ~123        |

## What Does NOT Change

- All existing functionality — life tracking, commander damage, counters, timers, dice, card search, modes, settings.
- Data models structure (only `PlayerTheme.presets` hex values update).
- `GameStore.swift` logic.
- `ScryfallService.swift`.
- The `CommanderTimerApp.swift` entry point.
- User data persistence (existing saved games continue to work — hex values in saved `PlayerState.theme` will still render, just won't match presets until user re-selects).

## Testing

- Build and run after each file is created to catch compilation errors early.
- Verify all 4 player layouts (2, 3, 4, 5+ players) render correctly.
- Verify all sheets present and dismiss properly (PlayerDetail, ManualLife, Command Center fullscreen).
- Verify all 5 Command Center tabs render with new styling.
- Verify life adjustment (+1, -1, +10, -10, manual entry) still works.
- Verify eliminated state overlay renders on a player set to 0 life.
- Spot-check that existing persisted game state loads without crash.
