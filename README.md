# PadBag

Gamepad-first World of Warcraft unified bag replacement addon with full mouse & keyboard support — built for **WoW Forever (`16001`)**, **Classic Era (`1.15.9`)**, **TBC Anniversary (`2.5.6`)**, **WotLK Classic (`3.4.5` / `3.80.2`)**, **Cataclysm Classic (`4.4.2`)**, **MoP Classic (`5.5.0` / `5.5.4`)**, and **Retail (`12.1.5` / `12.1.7` / `12.2.0`)**. Version `0.1.32` (GPL-3.0).

Part of the **Pad Suite**: **[PadBag](https://github.com/Ironship/PadBag)** · **[PadMail](https://github.com/Ironship/PadMail)** · **[PadBank](https://github.com/Ironship/PadBank)** · **[ClassicConsoleGamepadUI](https://github.com/Ironship/ClassicConsoleGamepadUI)**.

## Features

- **Unified Bag Window & 4 Left Side Tabs** — Replaces Blizzard's default bags with a native WoW-styled window featuring protruding Left Side Icon Tabs (`Bags | Alts & Currencies | Global Search | Settings`, cycled with `LB`/`RB`), viewport-clamped fixed window sizing across tabs and filters, Addon Compartment click, Blizzard Options launcher, and a one-click **Blizzard UI** switch. Automatically defers to **Baganator** if loaded.
- **Combat-Safe Scrollable Grid & Collapsible Groups** — 244 permanent per-`(bag, slot)` native container buttons preallocated out of combat + secure gamepad override bridge let you open bags, filter, scroll, and right-click or press `[X]` (`PAD3`) to use items, equip gear, sell, deposit, or attach to mail cleanly with zero taint. Supports configurable columns (`8–16`, default `15`), slot size (`32–48px`, default `38`), **Hide empty bag slots**, collapsible **Group by Category** headers (persisted across sessions), Reagent Bag, and Keyring.
- **Single-Row Toolbar & Instant Search** — Flexible search box (keywords: `junk`/`grey`/`gray`, `quest`, `boe`, `soulbound`/`bop`, `reagent`/`trade`, `gear`/`equip`, plus UTF-8 name/type/subtype), 6 category pills (`All`, `Gear`, `Use`, `Trade`, `Quest`, `Junk`) with live counts, and auto-dimmed utility buttons (`Sort`, `Restack`, `Sell Junk`, `Group`).
- **19 Borderless Hover Action Icons & Inspector** — 2-line Selected Item Inspector shows item icon, inline action icon/verb, item level, Warbound/Soulbound/BoE bind, vendor price, and slot. In mouse & keyboard mode, hovering shows a **26×26 borderless transparent cutout** icon (`Sell`, `Deposit`, `Attach`, `Trade`, `Apply`, `Poison`, `Lure`, `Food`, `Drink`, `Potion`, `Scroll`, `Equip`, `Weapon`, `Ammo`, `Bag`, `Read`, `Learn`, `Open`, `Use`); gamepad mode shows a compact slot badge.
- **Docked Right-Edge Item Actions Drawer (`[Y]` / `Middle-Click` / `Alt+Right-Click`)** — Pick Up / Move, Context Transfer (`Alt+Left-Click`) or **Equip**, Bind to Action Bar, Split Stack (half), Link in Chat, Dress Up Preview (MKB), and 4-second 2-step safe Delete.
- **Sorting, Restacking & Smart Junk Seller** — `Category`, `Quality`, or Blizzard native sort, **Fill from bottom**, adjustable step speed (`0.05–0.30s`), bag-family-safe stack combining (**Restack**), and one-press or automatic grey junk selling with max-value cap, hard-excluded profession tools (plus optional equippable/profession exclusions), and `UsefulPlatesAndTooltips` (`DoesItDiePlusAPI`) upgrade protection. Also supports live **AlreadyKnown** tinting and red unusable-item tinting.
- **Alts, Currencies & Cross-Source Global Search** — Browse **All Characters (Unified)** or individual realm alts (supports WoW Forever `First Surname` names), auto-hiding empty Currencies pane, and search across **Bags (`PadBag`) + Banks (`PadBank`) + Incoming Mail (`PadMail`)** with corner source badges, Source Legend, tooltip holder breakdowns, and `Shift+Click` chat links.
- **Themes, Typography & Movement Fade** — 4 live themes (**Classic** parchment, **Modern**, **Transparent**, **Midnight**), panel opacity (`15–100%`, default `95%`), panel scale (`75–135%`), independent font size (`75–150%`), **Fade window when moving** (default ON, `5–85%`, default `30%`), and **Don't fade item icons** while moving (default ON).
- **Pad Suite & Console Synergy** — Auto-opens at Merchant, Bank, Mail, AH, and Trade (with two-way `autoOpenBank` / `autoOpenMail` sync), docks side-by-side without overlap, adds a quick **Bank** tray button, intercepts Right-Click on `PadMail`'s Send tab for direct attach, integrates with **ConsolePort**'s interface cursor, and yields cleanly to **ClassicConsoleGamepadUI**'s on-screen keyboard.
- **11 Translation Tables (14 WoW Locale Codes)** — `enUS`/`enGB`, `plPL`, `deDE`, `frFR`, `esES`/`esMX`, `ptBR`/`ptPT`, `itIT`, `ruRU`, `koKR`, `zhCN`, and `zhTW` with live switching and CJK font detection.

## Controls (Gamepad & Mouse)

- **D-Pad / Left Stick:** 2D navigation with horizontal row wrap & vertical wrap
- **`A` (`PAD1`):** Pick up / drop / activate / focus search / step option
- **`B` (`PAD2`):** Layered back (close drawer → clear cursor → stop batch → clear filters → exit alt view → close window)
- **`X` (`PAD3`):** Taint-free item use or Context Transfer (sell / deposit / attach / trade)
- **`Y` (`PAD4`):** Open Item Actions Drawer (`Middle-Click` or `Alt+Right-Click` with mouse)
- **`LB` / `RB`:** Cycle the 4 side tabs
- **`LT` / `RT` / `R3`:** Jump focus to/from companion PadBank / PadMail (or `R3` starts Sort on Bags)
- **`L3`:** Quick zone jump (grid ↔ toolbar, or left ↔ right pane)
- **`R-Stick`:** Left/Right steps toolbar filters & utilities (or pages); Up/Down scrolls grid `±64px` (or pages)
- **Mouse extras:** `Alt+Left-Click` Context Transfer, `Shift+Click` link in Alts/Global Search, `MouseWheel` scroll/page, `Esc` close.

## Commands

- `/pbag` or `/padbag` (`show`, `toggle`) — Toggle PadBag window
- `/pbag settings` (`config`, `opt`) — Open Settings
- `/pbag sort` — Sort bags
- `/pbag restack` (`stack`) — Merge partial stacks
- `/pbag junk` (`sell`) — Sell junk at merchant (or preview junk value away from merchant)
- `/pbag blizzard` (`classic`) — Switch to Blizzard's default bags
- `/pbag stop` — Stop active sort/restack/sell batch
- `/pbag pad` — Print live gamepad binding diagnostics
- `/pbag ak` (`known`) — Print AlreadyKnown detection diagnostics

## Supported Versions

Classic Era `1.15.9` (`11509`), WoW Forever (`16001`), TBC Anniversary `2.5.6` (`20506`), WotLK Classic `3.4.5`/`3.80.2` (`30405`, `38002`), Cataclysm Classic `4.4.2` (`40402`), MoP Classic `5.5.0`/`5.5.4` (`50500`, `50504`), Retail `12.1.5`/`12.1.7`/`12.2.0` (`120105`, `120107`, `120200`).

GPL-3.0 licence. Source & issues: [github.com/Ironship/PadBag](https://github.com/Ironship/PadBag)
