# PadBag

Gamepad-first World of Warcraft unified bag replacement addon built on the [PadMail](https://github.com/Ironship/PadMail) architecture, with full mouse & keyboard support (WoW Forever `16001`, Classic Era `1.15.9`, TBC Anniversary `2.5.6`, WotLK Classic `3.4.5`/`3.80.2`, Cataclysm `4.4.2`, MoP `5.5.x`, and Retail `12.1`–`12.2`).

Part of the **Pad Suite**: **[PadMail](https://github.com/Ironship/PadMail)** · **[PadBag](https://github.com/Ironship/PadBag)** · **[PadBank](https://github.com/Ironship/PadBank)**.

## Features

- **Unified Bag Replacement & Left Side Tabs** — Replaces Blizzard's default bags with a native WoW-styled window featuring Baganator-style protruding Left Side Icon Tabs (`Bags | Alts & Currencies | Settings`, cycled with `LB`/`RB`), zero-jump fixed window sizing across tabs and filters, and a one-click **Blizzard UI** switch.
- **Combat-Safe Opening & Zero-Taint Item Use** — Permanent per-`(bag, slot)` native container buttons preallocated out of combat + secure gamepad override-binding bridge so you can open bags, filter, and right-click or press `[X]` (`PAD3`) to drink potions, eat food, use Hearthstone, equip gear, sell at merchants, deposit to bank, or attach to mail cleanly without taint.
- **Dynamic All-Slots Grid + Category Grouping** — Displays all bag slots at once (no slot pagination) with configurable columns (`8–16`), slot size (`32–48px`), panel scale (`75–135%`), four live **Themes** (Classic parchment, Modern flat slate, Transparent glass, Midnight navy) with a `15–100%` panel opacity slider, plus one-click **Group by Category** sections (`Quest`, `Gear`, `Consumables`, `Trade`, `Other`, `Junk`, `Empty`).
- **Icon-First Toolbar & Instant Search** — Filter by `All`, `Gear`, `Consumables`, `Trade`, `Quest`, or `Junk` (stepped with `R-Stick Left/Right`), search by name/subtype/keywords (`boe`, `junk`, `quest`, `reagent`), or click equipped bag icons in the footer to focus a single bag (supports Reagent Bag & Keyring).
- **Selected Item Inspector & `[Y]` Item Menu** — Compact 2-line inspector strip showing item quality, type, item level, binding, vendor value, and bag slot; hovering/selecting an item keeps its real icon in the inspector while appending an inline action icon and gold verb label to the meta line (with a native cursor token or 22×22 cursor-following badge in mouse & keyboard mode, and a slot badge in gamepad mode — **Sell** at a merchant, **Deposit** at a bank, **Attach** on the mail Send tab, **Apply to Weapon** for poisons/oils/lures, **Eat / Drink**, **Use** for potions/scrolls/hearthstones, **Equip**, **Read**, **Learn**, or **Open** for lockboxes), so you always see what Right-Click/`[X]` will do; `[Y]` opens quick actions (Pickup, Context Transfer, Bind to Action Bar, Split Stack, Link to Chat, Dress Up, and 2-step safe Delete).
- **Sort & Restack, Combine Stacks & Sell Junk** — Merge partial stacks, sort using either Blizzard's native sorter or PadBag's deterministic bag-family-safe throttled sorter, and sell grey junk at merchants in one press (or enable auto-sell on vendor open), with configurable safeguards: a per-item max-value cap plus "never sell profession items / equippable items" exclusions (profession tools like the Skinning Knife are hard-excluded).
- **PadBank, PadMail & Vendor Synergy** — Opens automatically at Vendors, Banks, Mailboxes, Auction House, and Trade (configurable per interaction), docks cleanly side-by-side inside the viewport with zero overlap, and lets you jump focus between windows with `LT`/`RT`.
- **Alts & Currencies Tab** — Tracks bags, gold, and realm totals across all alts (including WoW Forever `First Surname` two-word names), lets you search and inspect any alt's cached bags offline, and displays tracked currencies.
- **All 12 WoW Locales** — Full translations for English (`enUS`/`enGB`), Polish (`plPL`), German (`deDE`), French (`frFR`), Spanish (`esES`/`esMX`), Portuguese (`ptBR`/`ptPT`), Italian (`itIT`), Russian (`ruRU`), Korean (`koKR`), Simplified Chinese (`zhCN`), and Traditional Chinese (`zhTW`) with live language switching.

## Commands

- `/pbag` or `/padbag` — Toggle PadBag window
- `/pbag settings` — Open Settings
- `/pbag sort` — Sort & restack bags
- `/pbag junk` — Sell all junk at a merchant (or print junk value)
- `/pbag blizzard` — Switch to Blizzard's default bags
- `/pbag pad` — Print live gamepad binding diagnostics
