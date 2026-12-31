# Changelog

## 0.1.34

- **Cross-Alt Item Requests (shared with PadBank & PadMail)**:
  - Right-click (or press `[X]` on gamepad) any item in **Alts & Currencies** or **Global Search** to request it for your current character — including choosing an exact stack amount (`1`, `5`, `10`, `20`, `Half`, `All`, or custom input).
  - Manage all active requests in the **Requests** popup (*My Requests* / *For Alts*), open cleanly under the mouse cursor without blocking the on-screen keyboard.
  - Requested items now show pulsing indicators and tooltips across live bags, Alts, and Global Search, plus a one-time login reminder in chat when the character you log into holds items requested by another alt.
  - Junk selling protects unbound grey items requested by alts (and any grey items requested by the current character), while properly distinguishing random-suffix gear (*of the Owl* vs *of the Whale*) and caged battle pets.
- **Lightweight UI Animations (`Off / Subtle / Full`)**:
  - Added a new **UI Animations** setting in Settings (defaults to **Subtle**, zero idle CPU, combat-taint safe): smooth tab/panel reveals, soft slot hover fades, gliding gamepad selection cursor, loot arrival highlights, smooth sort/restack progress bar with completion sweep, gentle request badge pulse, animated popups, gliding category bar underline, and smooth grid scrolling.
- **Gamepad, Interop & Performance Fixes**:
  - Fixed gamepad `[B]` escape inside the request quantity box, `[A]` focus preservation after button transitions, Baganator auto-open/preallocation guard, combat ghost-slot badge cleanup, live scale/theme/language sync, and expanded UTF-8 search folding.

## 0.1.33

- **Usable Gear & Level Filters in *Alts & Currencies* and *Global Search***:
  - Added **`Usable gear`** (*Do noszenia*) and **`My level`** (*Mój poziom*) filter checkboxes across **Alts & Currencies** (both *All Characters (Unified)* and individual character views) and **Global Search**, localized across all 11 supported languages.
  - Filters cached cross-alt bags, banks, and incoming mail down to equippable gear usable by the currently logged-in character's class (weapons, armor proficiencies by client era, shields, cloaks, rings/necks/trinkets, caster off-hands, and relics; excludes non-gear, shirts, tabards, cosmetics, torches, and fishing poles).
  - Checks `Classes:` / `Races:` tooltip restrictions (bounded cache) and excludes BoP / Soulbound items trapped on other characters (while keeping BoE, Heirloom/Warbound, Warband Bank items, and soulbound items owned by the current character).
  - Sorts equippable-now gear first (by quality and iLvl), followed by upcoming leveling gear in ascending required-level order (honoring Classic level-40 Plate/Mail unlocks) with compact green/amber `L<lvl>` badges and dimmed icons for future-level items.
  - Extended cross-alt search matching to include item type, subtype, equip slot (e.g. `mail`, `plate`, `shield`, `axe`, `chest`), and `gear` / `boe` keywords; persisted `isBound` in character bag snapshots and auto-refreshed *Alts*/*Search* on `GET_ITEM_INFO_RECEIVED`.

## 0.1.32

- **Compact Top Toolbar & Full-Width 15-Column Bag Grid**:
  - Moved the 6 category filter pills (*All*, *Gear*, *Use*, *Trade*, *Quest*, *Junk*) and 4 primary action buttons (*Sort*, *Restack*, *Sell Junk*, *Group*) into a single-row 24px `topBar` beside the flexible Search box, removing the permanent right sidebar so the bag grid spans the full window width (default `bagCols = 15`).
  - Kept the bottom footer bar focused on the compact item inspector, equipped bags strip, free/total slots, and gold.
- **Collapsible Category Groups, 800p ScrollFrame & Docked Action Drawer**:
  - Turned category group headers into clickable, gamepad-focusable collapse/expand buttons (`UI-MinusButton-Up` / `UI-PlusButton-Up`, persisted in `PadBagDB.collapsedGroups`) with combat-safe deferred hiding (`_pendingCombatRefresh`).
  - Added a viewport-clamped `ScrollFrame` for 180-slot / 7-group views on 800p screens, upgraded `PadBagItemMenu` into a docked right-edge item action drawer (icon, quality border, `ilvl`/bind metadata, full-width actions, and 4s armed *Delete*), and added the unified `CornerTri.tga` Source Legend to *Alts* and *Search*.
- **Gamepad UX**:
  - Added **`L3` (`PADLSTICK`)** quick zone jump (*Bags* grid ↔ top toolbar, Left ↔ Right panes on *Alts*/*Search*/*Settings*), **Right-Stick vertical** grid scrolling (`±64px`) and pagination, layered **`B` (`PAD2`)** drawer/alt/filter back before closing bags, horizontal row wrapping on D-Pad edges, and skipping of disabled buttons (`pbDimmed`).
- **Performance, Memory/GC & Critical Sort Fixes**:
  - Fixed `Engine:Step()` spinning per-frame and aborting sort prematurely after 240 frames when slots were locked (moving `anyLockedInBags` before `opsCount` and updating `lastActionTime`), added `Engine:OnLockChanged()`, replaced `O(N²)` `NeedsSort()` with an `O(N)` cached pass using pre-lowercased names, protected Reagent and Specialty bags in `FindNextCombinePair()`, and replaced permanent slot-pair blacklisting with a 3-retry transient policy cleared on confirmed bag updates.
  - Switched `LayoutPanes()` to `_layoutGen` incremental updates with strict `InCombatLockdown()` guards on secure `ContainerFrameItemButtonTemplate` slots, throttled cursor badge `IsGamepadMode()` polling, fixed `pbRec` vs `rec` breaking the 4s delete disarm timer, cleared stale `inspectedItem` on hide, and fixed partial `InstallBagHooks()` locking.
  - Made `PLAYER_MONEY`, `ITEM_LOCK_CHANGED`, and `fadeWhenMoving*` lightweight incremental updates, removed `TRADE_SKILL_UPDATE` tooltip wipes, registered `GET_ITEM_INFO_RECEIVED`, cached `GetBagItemBindState`, replaced 512-entry hard wipes with 2-generation bounded caches, eliminated per-line tooltip tables and `O(items × 1200)` pet/mount journal scans, replaced 18-strip corner badges with 2-texture `Media/CornerTri.tga` badges, removed duplicate `isItemSpellPresent`, and guarded `GetWidth()`/`GetHeight()` fallbacks with `posDim` to prevent first-open layout glitches.

## 0.1.31

- **Right-Side Labeled Filters & Actions Sidebar + Smart Grey-Out**:
  - Moved the 6 category filter buttons (*All*, *Gear*, *Use*, *Trade*, *Quest*, *Junk*) and 4 utility buttons (*Group*, *Sort*, *Sell Junk*, *Restack*) from tiny unlabeled icons in the top bar into a dedicated right-hand labeled sidebar inside the Bags view (all 11 locales), giving the top Search bar full width.
  - Greyed out unavailable/unneeded buttons automatically: *Sell Junk* when not talking to a merchant or with 0 junk, category filters with 0 matching items, *Sort* when bags are already sorted (`Engine:NeedsSort()`), *Restack* when no partial stacks can combine, and *Group* when outside *All* or empty.
- **Hide Empty Bag Slots Checkbox**:
  - Updated the Settings toggle to **Hide empty bag slots** (`setHideEmptySlots`), completely hiding empty slots (including the `Empty` category group) when checked (only keeping 1 drop slot if bags contain zero items) and recalculating window height immediately when toggled.
- **Fade Window When Moving (Default ON) & Classic Parchment Opacity Fix**:
  - Added a **Fade window when moving** toggle (`fadeWhenMoving`, enabled by default), **Move fade amount** slider (`fadeWhenMovingPct`, `5%..85%`, default `30%`), and **Don't fade item icons** toggle (`dontFadeItemIcons`, enabled by default — keeps filled item slots at 100% opacity via `SetIgnoreParentAlpha`) in Settings, smoothly fading PadBag while moving (`PLAYER_STARTED_MOVING` / `PLAYER_STOPPED_MOVING` / `IsPlayerMoving()`) — completely taint-free in combat.
  - Fixed Classic theme parchment ignoring the **Panel opacity** slider (`SetVertexColor(1.00, 0.96, 0.88, 1.0)` was overwriting the alpha set by `SetAlpha(ua)`).
  - Read `ns.VERSION` dynamically from `PadBag.toc` metadata so the Settings footer always shows the live addon version.

## 0.1.30

- **Prevent Right-Click Equip / Consume While PadMail Send Tab Is Open**:
  - When PadMail is open on its Send tab, Right-Clicking a live `ContainerFrameItemButtonTemplate` bag slot now suppresses Blizzard's native `RightButtonUp` `OnClick` (`UseContainerItem`) on `OnMouseDown` and attaches directly via `PadMailAPI.AttachBagSlot` on `OnMouseUp` (matching `Alt+Right-Click`), eliminating the race where Blizzard first tried to equip BoE gear or asynchronously consumed scrolls/potions before PadBag attached them.
  - Restored suppressed slot click registrations on `OnHide` and across multiple pending buttons on combat end, and gated `isPadMailSendActive` / `ContextTransfer` on `PadMailAPI.IsShown()` so switching back to Blizzard's Mail UI behaves cleanly.

## 0.1.29

- **Buttons, Item Menu & Settings Audit Fixes**:
  - Fixed `Middle-Click` and `Alt+Right-Click` on live `ContainerFrameItemButtonTemplate` bag slots so opening the Item Actions menu no longer executes Blizzard's `UseContainerItem` first (and `Alt+Left-Click` transfers cleanly without cursor swap).
  - Prevented `Engine:ContextTransfer` from falling through to `UseBagItemUnsafe` when `PadMail` or `PadBank` is live and declines a transfer (e.g. soulbound item or full bank/mail), hid *Attach to Mail* on Inbox tab, and routed Gamepad `[X]` through `PadMailAPI.AttachBagSlot` when `PadMail` is live.
  - Synchronized `Auto-open at Bank` and `Auto-open at Mailbox` two-way with `PadBank` and `PadMail` (`PadBagAPI.SetAutoOpen`), fixed `groupByCategory = true` window width/height sizing so rows and rightmost columns never clip, added Prev/Next pagination + MouseWheel to the Alts character list, and added drag-and-drop to equipped bag bar slots.
  - Guarded `SwitchToBlizzardUI()` in combat, displayed `SellJunk` preview / no-junk status in the bottom tray, stopped clipping the embedded Settings Reset warning, tracked overlapping `OpenAuto` contexts, cleared Global Search focus on combat start, auto-disarmed the 4s Delete confirm label, honored `printSummary` in native sort, relocalized the Alts search placeholder, aligned `panelAlpha` default to `95`, and removed the unimplemented `Ctrl+F` hint.

## 0.1.28

- **Companion API (`IsEnabled` / `IsReplacing`)**:
  - Exposed `PadBagAPI.IsEnabled()` and `PadBagAPI.IsReplacing()` and guarded `PadBagAPI.Open` on `db.enabled`, so PadMail accurately detects whether PadBag is managing bags vs. disabled / Blizzard UI fallback when auto-opening bags at the mailbox.

## 0.1.27

- **Reliable Right-Click Attach to PadMail Send Tab**:
  - When the mailbox is open on PadMail's Send tab, right-clicking an item in PadBag now syncs PadMail's hidden `SendMailFrame` on mouse-down and automatically falls back to `PadMailAPI.AttachBagSlot` if Blizzard's native `ContainerFrameItemButton` click did not attach it (and also handles right-click attach in fallback button mode).
  - `Compat.GetInteractionContext()` now checks `PadMailAPI.IsLiveOpen()` directly alongside `MailFrame`/`SendMailFrame`.

## 0.1.26

- **DoesItDiePlus (StatsInfo) Upgrade Protection & Safer Sell Junk**:
  - Added `PadBagAPI.RegisterJunkGuard` / `UnregisterJunkGuard` and direct `DoesItDiePlusAPI` (`UsefulPlatesAndTooltips` StatsInfo) compatibility: any item StatsInfo evaluates as an upgrade — or is still awaiting item/worn-gear data for (`"wait"`) — is never marked as junk, never gets the junk coin badge, and is never sold by manual or auto Sell Junk (even when *Never sell equippable items* is turned off).
  - Hardened `Engine:IsJunkSellable` against aggressive false sells: never sells uncached items (`classID < 0` / missing link), readable books, openable containers (`hasLoot`), or items with a `Use:` spell (`GetItemSpell`).

## 0.1.25

- **Unified Cutout Hover Icons & Classification Polish**:
  - Dropped legacy Blizzard cursor swaps (`BUY_CURSOR`, `MAIL_CURSOR`, `ATTACK_CURSOR`, `INTERACT_CURSOR`): every MKB bag hover now displays the crisp 26×26 borderless transparent cutout (`Media/Actions/*.tga`) beside the pointer for one consistent, sharp visual style.
  - Added `equip_ammo.tga` (arrow icon from QuestieNoBG) so arrows and bullets (`INVTYPE_AMMO` / class 6) show an arrow instead of armor shoulders.
  - Tightened Trade Goods (`classID 7`) and Misc/Quest (`classID 15/12`) usability checks to require an actual item spell (`GetItemSpell`) or tooltip `Use:` line instead of `IsUsableItem`, so raw fish, herbs, ore, cloth, and plain junk never show a spurious Use gear.

## 0.1.24

- **Fixed Black-Square Hover Cursor**:
  - Removed custom `SetCursor("Interface\\AddOns\\...\\.blp")` calls (and `Media/Cursors/*.blp`): WoW's `HardwareCursor` rejects arbitrary addon paths in `SetCursor` and turns the hardware cursor into a 32×32 black square.
  - MKB hover now keeps the cursor clean — using Blizzard's built-in tokens (`BUY_CURSOR`, `MAIL_CURSOR`, `ATTACK_CURSOR`, `INTERACT_CURSOR`) where WoW provides one, and a borderless 26×26 transparent cutout (`Media/Actions/*.tga`, no dark box or gold border) with a soft drop shadow for food, drinks, potions, poisons, scrolls, lures, equip (armor/weapon/bag), read, learn, open, deposit, and trade.

## 0.1.23

- **Transparent Cutout Action Icons & Native Cursor Replacement**:
  - Replaced square Blizzard action badges with 18 clean, background-free 64×64 transparent cutout icons (`Media/Actions/*.tga`, curated from QuestieNoBG) and matching 32×32 uncompressed BLP2 cursors (`Media/Cursors/*.blp`): gold coins (Sell), banker sacks (Deposit), envelope (Attach), pouch (Trade), sword (Apply oil/stone), green poison vial (Poison), hook & worm lure (Fishing lure), bread (Food), steaming cup (Drink), red flask (Potion), parchment scroll & quill (Scroll), armor pauldrons / crossed axes / leather bag (Equip), spellbook (Read), crafting tome (Learn), treasure chest (Open), and golden gear (Use).
  - MKB hover now tries true cursor replacement via `SetCursor("Interface\\AddOns\\PadBag\\Media\\Cursors\\<kind>.blp")` first (verifying acceptance via return value or `CURSOR_CHANGED`). When a client blocks custom addon cursor paths, it falls back cleanly to Blizzard's native cursor token or a borderless 28×28 transparent cutout with a soft drop shadow (no dark box or gold frame).
  - Separated Drinks from Food (mana-restoring consumables show the drink cup), Poisons from Weapon Oils/Stones (green poison vial), and Equippable Weapons/Bags from Armor; added `/pbag cursor` diagnostic.

## 0.1.22

- **Themes & Transparent Chrome Rework**:
  - Replaced recursive NineSlice BFS (which hid `frame.NineSlice` whenever no `Center` texture existed, erasing outer window borders in Transparent) with direct per-window chrome snapshotting that hides `Bg`, `TopTileStreaks`, `TitleBg`, and explicit center fills while preserving and tinting the 8 outer border slices.
  - `InsetFrameTemplate` panes now snapshot and hide legacy template borders in non-classic themes and draw crisp 1px pixel-aligned borders with scaled translucent fills; Classic restores parchment, grain, and vignettes smoothly at the chosen opacity.
  - Added dark/transparent drop-shadowed cream ink in `Fonts.lua`, registered all previously hardcoded brown bars/inputs/popups/rules/slots (`itemMenu` stays opaque `popBg`, `utilSort` repaints on refresh), and applied theme/opacity updates on startup, `ns.Set`, `ResetDefaults`, and standalone Settings creation.
- **Real Panel Opacity Slider & Settings Spacing**:
  - Replaced the `< 94% >` stepper for **Panel opacity** with a real draggable, clickable, scroll-wheel, and gamepad-steppable `Slider` (15–100%, step 5%) rendered cleanly above its track, and widened the **Theme** value pill (`100px`) so labels like `Transparent` never clip.
  - Standardized window height to `512px` (`WIN_WIDTH` min `620px`, `RIGHT_PANE_W = 286px`) and adjusted row heights/pitches and control sizes so rows have crisp breathing room with zero overlap.
- **Hover Cursor Affordance & Action Classification Fixes**:
  - Stopped passing unsupported `Interface/Icons/*.crosshair` paths to `SetCursor`; MKB hover now uses native WoW cursor tokens (`BUY_CURSOR`, `MAIL_CURSOR`, `ATTACK_CURSOR`, `INTERACT_CURSOR`) and a crisp 22×22 cursor-following badge for food, potions/elixirs, scrolls, fishing lures, equip, read, learn, open, deposit, and trade, with guaranteed reset on leave, drag, popup open, tab switch, mode change, and window hide (`OnHide`).
  - Replaced nonexistent `INV_Misc_Scroll_03` with `INV_Scroll_03` (`INV_Scroll_06` for recipes), stopped treating `Misc` (`classID 15`) as consumable (Hearthstones, pets, and mounts are no longer misclassified as food/potion/sword), corrected consumable subclass mapping (`1=Potion, 2=Elixir, 3=Flask, 4=Scroll, 5=Food, 6=Item Enhancement, 7=Bandage`), added German `Tränke`/`Fläschchen` subtype keywords, removed unverified weapon-apply IDs, gated mail attach cursor on the Send tab via `PadMailAPI.IsSendTabOpen()`, and detected lockboxes via `hasLoot`/`ITEM_OPENABLE`.
  - Kept the real item icon inside the inspector (appending the action icon + verb in the meta line instead of replacing it).
- **Sell Junk Safeguards**:
  - Added `IsProfessionTool` (expanded verified tool IDs including `10498`, `6366`, `12225`, `19022`, `16207`, fishing pole subclass `2/20`, and Retail profession class `19`), skipped quest items, switched equippable exclusion to `Compat.IsEquippableItem`, added `25s` to the max item value cap options, and gated the slot's copper junk badge on `Engine:IsJunkSellable`.

## 0.1.21

- **Corrected Profession-Tool Junk Protection**:
  - The hardcoded tool ID list was wrong: it contained unknown/misc IDs (including non-tool objects) and omitted the actual classic Skinning Knife (7005). It now covers verified Classic profession tools: Skinning Knife 7005, Mining Pick 2901, Fishing Pole 6256, Strong Fishing Pole 6365, Big Iron Fishing Pole 6367, Blacksmith Hammer 5956, Arclight Spanner 6219 and Runed Copper/Silver/Golden/Truesilver Rods (6218/6339/11130/11145). Also excluded old Reagent class (classID 5) under "Never sell profession items".
- **Transparent Theme: More Robust NineSlice Handling**:
  - The window/pane NineSlice frame is now located recursively (children up to 3 levels deep, not only direct children/properties); non-classic themes hide the center fill of panes while keeping borders, with the whole-NineSlice fallback limited to Transparent.

## 0.1.20

- **Panel Opacity Slider & Classification Audit Fixes**:
  - New **Panel opacity** setting (15–100%, steppers in Interface & Language) finally exposes the existing `panelAlpha` value: it now scales pane/window alphas in every theme (previously clamped to a minimum of 50%/80%, so low values did nothing), including the Transparent theme's base alphas.
  - Primary-action consumable kinds (scroll/food/potion/poison) are now decided by the localized subtype text **first** (scroll > food > potion > poison), with numeric subclasses only as fallback — on clients with shifted subclass IDs (e.g. Forever reports scrolls as subclass 4 and food as 5) this fixes scrolls showing "Eat / Drink" with a bread icon and food showing the sword cursor.
  - NineSlice center detection now also walks child frames and identifies the center fill by its opposite-corner anchors, so window/pane borders survive in the Transparent theme instead of the whole NineSlice disappearing. See `tools/mock/theme-opacity-mock.html` for the intended look.

## 0.1.19

- **Transparent Theme Fix (pane fills)**:
  - The previous fix only addressed the outer window frame. The inset parchment panes have their **own opaque NineSlice center fill** (the dark rock behind the parchment), which kept the window looking solid in the Transparent theme. Transparent now hides the NineSlice center fill of every pane and window (identified by name or by large geometry, with a whole-NineSlice fallback), restoring it for Classic/Modern/Midnight. The world now actually shows through in Transparent.

## 0.1.18

- **Configurable Junk Selling**:
  - New Settings controls under auto-sell: **Junk max item value** (per-item vendor price cap: any value, 1s, 5s, 10s, 50s, 1g, 5g), **Never sell profession items** (crafting reagents/trade goods excluded) and **Never sell equippable items** (tools/gear excluded) — both exclusions on by default.
  - Profession tools (Skinning Knife, Mining Pick, fishing poles) are now hard-excluded from junk selling on every client, so a grey-reported tool can no longer be sold as junk by manual or auto sell-junk. The tray junk value and `/pbag junk` preview only count items that pass all rules.

## 0.1.17

- **Transparent Theme Is Transparent Now**:
  - The Transparent theme now also makes the outer window frame translucent: the opaque NineSlice center fill of the main window (and standalone settings window) is hidden in this theme so the world actually shows through, and the pane/row/slot/bar alphas are lowered (pane 0.48 → 0.30). Borders, portrait and close button remain; switching back to any other theme restores the fill.

## 0.1.16

- **Localized Subtype Classification for Consumable Icons**:
  - Food, scrolls and potions/elixirs are now detected primarily by the localized item subtype text (e.g. deDE "Schriftrolle" / "Essen & Trinken" / "Trank", plPL "Zwój" / "Jedzenie" / "Eliksir") with the numeric subclass only as a fallback. This fixes bread showing the sword (weapon-apply) cursor and scrolls/elixirs showing no action icon at all on clients whose subclass IDs differ. Scrolls and potions now also swap the inspector icon to the scroll/bottle so the affordance is visible even where custom cursor textures are ignored by the client.

## 0.1.15

- **Scroll & Potion Icons, Food Sword Fix**:
  - Scrolls (consumable subclass 3) now show a parchment scroll icon (centered scroll cursor texture in MKB mode, scroll badge in gamepad mode) instead of having no icon.
  - Potions, flasks and elixirs (subclasses 1–2) now show a bottle icon/cursor (`INV_Potion_54`) instead of the generic interact cursor/gear badge.
  - Consumable subcategory checks (food/scrolls) now run before the weapon-apply tooltip fallback, so food can no longer be misread as a weapon application and show the sword cursor; the tooltip scan is now only a late fallback for unknown subclasses.

## 0.1.14

- **Broader Primary-Action Coverage**:
  - Readable books/letters now show **Read**, recipes/plans/patterns show **Learn**, and non-equippable containers (lockboxes, crates) show **Open**, each with its own badge/cursor affordance.
  - Food & Drink only shows **Eat / Drink** when the item actually has a use effect — raw cooking ingredients no longer claim to be edible.
  - Generic **Use** detection now falls back to the localized tooltip "Use:" line when `IsUsableItem` answers no (level/power/cooldown requirements), limited to plausibly-usable classes so reagents and trade goods stay badge-free.

## 0.1.13

- **Equip Detection Fix**:
  - Consumables are never classified as "Equip" anymore: some clients report scrolls/potions as equippable, which made e.g. Scroll of Spirit show the **Equip** verb and gear cursor. Equip is now restricted to wearable classes (weapon/armor/container/projectile) with a real equipment slot (`INVTYPE_*`).

## 0.1.12

- **Mouse Cursor Reflects the Primary Action**:
  - In mouse & keyboard mode, hovering a bag item now changes the actual mouse cursor to match what Right-Click will do (`BUY_CURSOR` coin-purse at merchants, `ATTACK_CURSOR` for poisons/oils/lures applied to your weapon, `MAIL_CURSOR` for mail attachments, centered food/gear/box icons for Eat/Equip/Deposit, `INTERACT_CURSOR` for other usable items) instead of painting a badge over the item icon. The cursor resets on mouse-leave, panel close, and while dragging an item. Gamepad mode keeps the slot badge + inspector icon, since there is no cursor to change.

## 0.1.11

- **Primary-Action Icon & Verb on Hover/Select**:
  - Hovering (or gamepad-selecting) a bag item now signals exactly what Right-Click / `[X]` will do: at a merchant the inspector swaps to a coin icon with a gold border (**Sell**), at a bank/mailbox/trade it shows Deposit/Attach/Trade, food & drink shows **Eat / Drink**, poisons/oils/sharpening stones/fishing lures show a sword (**Apply to Weapon**), equippable gear shows **Equip**, and other usable items (potions, hearthstones, toys, usable quest items) show **Use**. In gamepad mode the selected slot also gets a matching corner badge, and the verb is appended to the inspector meta line in gold.
- **Visual Themes (Settings → Theme)**:
  - Added four live-switchable themes shared across the Pad suite: **Classic** (parchment, default), **Modern** (flat dark slate), **Transparent** (semi-transparent dark glass), and **Midnight** (deep navy/violet). Theme changes repaint panes, rows, slots, bars and section ink instantly — no `/reload` needed.

## 0.1.10

- **Bind Bag Items to the Action Bar**:
  - Added **Bind to Action Bar #N** to the `[Y]` Item Menu (also via middle-click on an item), matching Blizzard bags where Triangle/Y on an item puts it on the hotbar: the item is placed on the first empty action slot, already-bound items report their existing slot, and full bars, busy cursors, combat lockdown, and unplaceable items produce clear chat feedback without ever stranding the item on the cursor.
- **Font Size Setting**:
  - Added **Settings → Font size (75–150%)**, an independent text-size stepper applied live to all PadBag font objects, so readability can be adjusted without scaling the whole window (Panel scale still sizes frames, slots, and icons).
- **Blizzard UI Return Button Fix**:
  - The **PadBag** return button shown over Blizzard's bags now sits inside the bag window's title bar (left of the close button) instead of floating above the window over the quest tracker, hides automatically when the Blizzard bags close, and re-anchors to whichever bag window is still open — including when bags are opened later from gamepad mode, where no bags are auto-opened on switching.

## 0.1.9

- **Item Slot Mouse Hover Highlight**:
  - Added a crisp 2px golden hover border and soft additive icon sheen across all live inventory bag slots (layered cleanly above `pbSkin` and below `pbOverlayHost` upgrade arrows), Alts tab item slots, and bottom bag selector buttons so hovered items stand out immediately.
- **Item Menu Popup Layering Fix**:
  - Raised `PadBagItemMenu` to `DIALOG` strata (`SetFixedFrameStrata(true)` + `Raise()`) above its `HIGH` click-outside catcher so `SetToplevel(true)` can never push the menu underneath its catcher.

## 0.1.8

- **AlreadyKnown Compatibility & Unusable Item Tinting**:
  - Added live **Already Known?** (`AlreadyKnown`) compatibility: already-known recipes, plans, patterns, schematics, formulas, books, pets (including caged battle pets), mounts, toys, cosmetics, and decor in PadBag are tinted using the color and monochrome setting from `AlreadyKnownSettings` (with live updates on `/ak` / `/alreadyknown` and `ColorPickerFrame`, plus automatic cache invalidation when learning new recipes/spells/collections).
  - Added native red icon tinting for unusable items in bags (items with red requirement lines such as unmet profession skill, level, class, or armor/weapon proficiency), preserving item quality borders just like Blizzard default bags and Baganator, with automatic refresh on `PLAYER_LEVEL_UP`, `SKILL_LINES_CHANGED`, and `PLAYER_SPECIALIZATION_CHANGED`.
  - Added `/pbag ak` diagnostic command to inspect detected known/unusable states in chat.

## 0.1.7

- **Mouse & Keyboard Auto-Open Fix (Merchant / Bank / Mail / AH / Trade)**:
  - Fixed PadBag immediately closing itself when opening a Vendor (or Bank/Mail/AH/Trade) in Mouse & Keyboard mode (with Gamepad Mode disabled): Blizzard's `MerchantFrame_OnShow` -> `OpenAllBags` -> `ToggleAllBags` / `ToggleBackpack_Combined` chain previously slipped past the shallow 6-frame `debugstack` filter and triggered `Panel:Toggle()`.
  - Expanded `InstallBagHooks()` to inspect the full `debugstack(2)` across `ToggleAllBags`, `ToggleBackpack`, `ToggleBag`, and `ToggleBackpack_Combined`, added `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` / `HIDE` listeners alongside legacy interaction events, and added an auto-open debounce guard.
- **Combat WASD Movement & Bag Closing Fix**:
  - Removed `EnableKeyboard(true)` / `OnKeyDown` keyboard interception from `PadBagPanel` and `PadBagSettingsWindow` so `WASD` movement, combat keybinds, and bag toggle (`B`) can never be swallowed when entering combat.
  - Registered `PadBagItemMenu`, `PadBagPanel`, and `PadBagSettingsWindow` in Blizzard's `UISpecialFrames` so `Esc` closes them cleanly both out of combat and in combat, added `Panel:OnEnterCombat()` to clear search box focus on combat start, and fixed `Gamepad:SyncBridge()` to immediately hide gamepad catchers on combat lockdown.
- **DoesItDie Plus (`UsefulPlatesAndTooltips`) Upgrade Arrows Compatibility**:
  - Added public `PadBagAPI.RegisterItemOverlay(id, callback)`, `UnregisterItemOverlay(id)`, and `RefreshItemOverlays()` hooks backed by a dedicated non-interactive `pbOverlayHost` layer above every bag slot icon so external addons (including `UsefulPlatesAndTooltips` / DoesItDie Plus `StatsInfo` upgrade arrows & spec badges) render crisply on top of PadBag slots.

## 0.1.6

- **Bottom Stats Footer & Top-Bar Toolbar**:
  - Moved all summary statistics (used/total/free slots, reagent slots, junk value, interaction context, alt totals, version/realm on Settings, and character gold) out of the top header into the unified bottom footer bar (`self.tray`), with centered transient status/tips and clean full-width progress bar takeover during sorting/restacking.
  - Moved the Bags tab single-row Search, Category, and Utility toolbar up into the compact top bar beside the portrait (hidden on Alts & Settings), freeing extra vertical space inside the item grid parchment.

## 0.1.5

- **Pixel-Exact Rounded Selection Highlight & Search Anchor Fix**:
  - Replaced `BackdropTemplate` (`UI-Tooltip-Border`) on the gamepad selection cursor with a pure GPU-anchored `2px` rounded golden frame (`+2px` hug, `3px` smooth rounded corner bevels, subtle amber outer glow) so every item slot, toolbar icon, search bar, and settings row is highlighted at its exact real dimensions with zero `BackdropTemplate` size glitches or bleed into neighbor slots.
  - Fixed `searchBox` toolbar & Alts search anchors (`TOPLEFT` + `TOPRIGHT`, eliminating vertical squashing next to the `R-Stick` glyph), refreshed `focusGlow` on window resize, and added live `Gamepad:SyncSelection()` re-anchoring after every layout/refresh pass.

## 0.1.4

- **Automatic Gamepad vs Keyboard/Mouse Mode Detection**:
  - Fixed `Compat.IsGamepadMode()` false positives when `GamePadEnable` CVar is set while playing with mouse & keyboard; added `InputUtil.IsGamepadUIEnabled` and live `GAME_PAD_ACTIVE_CHANGED` / `INPUT_DEVICE_INTERFACE_TRANSITION` switching (`Panel:OnInputModeChanged`) to immediately toggle controller chrome, focus glow, companion yield state, and `[X]` close button.
- **Keyboard & Mouse UX Polish**:
  - Added `Ctrl+F` search focus (Bags & Alts), safe `Alt+1..3` tab switching (never steals `WASD` or `1..9` action bars), **Middle-Click** (or `Alt+Right-Click`) on any item slot to open the Item Actions popup, mouse-wheel paging on Alts & Currencies, native `GameTooltip` hover popups on all toolbar/category/bag icon buttons, and contextual MKB hints in the status tray.

## 0.1.3

- **Full-Width Alts View When No Currencies**:
  - Automatically hides the empty **Currencies** side panel on the Alts tab when a character has no tracked currencies (e.g. Classic Era / WoW Forever) and expands the character list and alt bag viewer across the full window width (up to 13+ columns / 120 slots per page) with zero window size change.
  - Restores the dual-pane split automatically whenever tracked currencies are present.

## 0.1.2

- **Disenchant / Loot Window & Modal Stacking Fix**:
  - Lowered `PadBagPanel` and `PadBagSettingsWindow` from `DIALOG` to standard `MEDIUM` strata (and `[Y]` item menu to `HIGH`) so Blizzard's Disenchant/Loot popup (`LootFrame` / `GamepadLootFrame`), `StackSplitFrame`, `StaticPopup` confirmations, `GameMenuFrame`, and disenchant addons always draw on top of bags.
  - Added automatic gamepad focus yield on `LOOT_OPENED` / `LOOT_CLOSED` and Blizzard modal overlays (`LootFrame`, `GamepadLootFrame`, `StaticPopup1..4`, `StackSplitFrame`, `GameMenuFrame`) so `[A]` Loot / `[X]` Loot All / `[B]` Close work seamlessly during disenchanting and immediately return control to `PadBag` once loot closes.

## 0.1.1

- **Alts Viewer Layout & Focus Fix**:
  - Replaced hardcoded 9-column alt bag grid with a responsive grid (`altCols` / `altRows`, up to 64 slots/page) and slimmer Currencies sidebar (`216px`) so alt items fit cleanly inside the left parchment pane with zero overflow at any window width.
  - Added single-line truncation on the alt header title and fixed stale gamepad selection highlight remaining on the hidden character list row when opening or leaving an alt's bag view.

## 0.1.0

- Initial release of **PadBag**: gamepad-first unified World of Warcraft bag replacement built on the [PadMail](https://github.com/Ironship/PadMail) architecture with full mouse & keyboard support across Classic Era (`1.15.9`), WoW Forever (`16001`), TBC (`2.5.6`), WotLK (`3.4.5`/`3.80.2`), Cataclysm (`4.4.2`), MoP (`5.5.x`), and Retail (`12.1`–`12.2`).
- **Unified Window & Left Side Tabs**: Baganator-style protruding Left Side Icon Tabs (`Bags | Alts & Currencies | Settings`, cycled with `LB`/`RB`), flush floating gamepad prompt bar, zero-jump locked window sizing across all tabs and category filters, and a one-click **Blizzard UI** toggle.
- **Combat-Safe Bag Opening & Item Use**: Permanent per-`(bag, slot)` `ContainerFrameItemButtonTemplate` slots preallocated on login with per-bag container parents and zero-taint override-binding execution — open bags, filter items, and drink potions or use trinkets even during combat.
- **Dynamic All-Slots Grid & Category Grouping**: Shows every bag slot at once (no slot pagination!) with configurable columns (`8–16`), slot size (`32–48px`), and panel scale (`75–135%`), plus an optional **Group by Category** toggle (`Quest`, `Gear`, `Consumables`, `Trade`, `Other`, `Junk`, `Empty`).
- **Icon-First Toolbar & Quick Actions**: Instant live search (`boe`, `quest`, `junk`, `reagent`, item names & subtypes), 6 icon category filter pills (`All`, `Gear`, `Consumables`, `Trade`, `Quest`, `Junk`, stepped with `R-Stick Left/Right`), Group toggle, Sort & Restack, Sell All Junk (with live count & optional auto-sell at vendors), and Combine Stacks.
- **Inspector, Bag Filter Strip & `[Y]` Item Menu**: Compact Selected Item Inspector strip alongside equipped bag filter icons (Backpack, Bags 1–4, Reagent Bag, Classic Keyring), plus `[Y]` Item Actions popup (Pickup, Context Transfer, Split Stack, Link to Chat, Dress Up, and double-confirmed Delete).
- **Zero-Taint Companion Switching & Smart Docking**: Viewport-aware side-by-side docking with [PadBank](https://github.com/Ironship/PadBank), [PadMail](https://github.com/Ironship/PadMail), Merchant, Trade, Auction House, and Character windows, with seamless `LT`/`RT` gamepad window switching and rounded golden selection highlights.
- **Alts & Currencies Tab + 12 Locales**: Tracks bags, gold, and realm totals across all alts (including WoW Forever two-word names), lets you browse/search any alt's cached bags offline, lists live tracked currencies, and ships full translations for all 12 WoW client locales.
