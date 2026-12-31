-- PadBag: cross-client compatibility helpers (WoW Forever 16001, Classic Era, TBC, WotLK, Cata, MoP, Retail),
-- safe container/item/currency/interaction APIs, gold formatting, gamepad mode detection, and native glyphs.
local ADDON, ns = ...

local Compat = {}
ns.Compat = Compat

local issecret = issecretvalue
local bitband = (type(bit) == "table" and type(bit.band) == "function") and bit.band or nil

function Compat.IsReadable(value)
  return not issecret or not issecret(value)
end

function Compat.InCombat()
  return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

function Compat.Barrier(...)
  local call = securecallfunction
  if type(call) ~= "function" then return pcall(...) end
  return pcall(call, ...)
end

-- Pure Lua 5.1 UTF-8 case-folding for ASCII, Cyrillic, Latin-1, Polish, Czech, Slovak, Hungarian, Turkish, and French.
local UTF8_LOWER_MAP = {
  ["\195\128"]="\195\160", ["\195\129"]="\195\161", ["\195\130"]="\195\162", ["\195\131"]="\195\163",
  ["\195\132"]="\195\164", ["\195\133"]="\195\165", ["\195\134"]="\195\166", ["\195\135"]="\195\167",
  ["\195\136"]="\195\168", ["\195\137"]="\195\169", ["\195\138"]="\195\170", ["\195\139"]="\195\171",
  ["\195\140"]="\195\172", ["\195\141"]="\195\173", ["\195\142"]="\195\174", ["\195\143"]="\195\175",
  ["\195\144"]="\195\176", ["\195\145"]="\195\177", ["\195\146"]="\195\178", ["\195\147"]="\195\179",
  ["\195\148"]="\195\180", ["\195\149"]="\195\181", ["\195\150"]="\195\182", ["\195\152"]="\195\184",
  ["\195\153"]="\195\185", ["\195\154"]="\195\186", ["\195\155"]="\195\187", ["\195\156"]="\195\188",
  ["\195\157"]="\195\189", ["\195\158"]="\195\190",
  ["\196\132"]="\196\133", ["\196\134"]="\196\135", ["\196\140"]="\196\141", ["\196\142"]="\196\143",
  ["\196\152"]="\196\153", ["\196\154"]="\196\155", ["\196\158"]="\196\159", ["\196\176"]="i",
  ["\196\185"]="\196\186", ["\196\189"]="\196\190",
  ["\197\129"]="\197\130", ["\197\131"]="\197\132", ["\197\135"]="\197\136", ["\197\144"]="\197\145",
  ["\197\146"]="\197\147", ["\197\148"]="\197\149", ["\197\152"]="\197\153", ["\197\154"]="\197\155",
  ["\197\158"]="\197\159", ["\197\160"]="\197\161", ["\197\164"]="\197\165", ["\197\174"]="\197\175",
  ["\197\176"]="\197\177", ["\197\184"]="\195\191", ["\197\185"]="\197\186", ["\197\187"]="\197\188",
  ["\197\189"]="\197\190",
  ["\208\129"]="\209\145",
  ["\208\144"]="\208\176", ["\208\145"]="\208\177", ["\208\146"]="\208\178", ["\208\147"]="\208\179",
  ["\208\148"]="\208\180", ["\208\149"]="\208\181", ["\208\150"]="\208\182", ["\208\151"]="\208\183",
  ["\208\152"]="\208\184", ["\208\153"]="\208\185", ["\208\154"]="\208\186", ["\208\155"]="\208\187",
  ["\208\156"]="\208\188", ["\208\157"]="\208\189", ["\208\158"]="\208\190", ["\208\159"]="\208\191",
  ["\208\160"]="\209\128", ["\208\161"]="\209\129", ["\208\162"]="\209\130", ["\208\163"]="\209\131",
  ["\208\164"]="\209\132", ["\208\165"]="\209\133", ["\208\166"]="\209\134", ["\208\167"]="\209\135",
  ["\208\168"]="\209\136", ["\208\169"]="\209\137", ["\208\170"]="\209\138", ["\208\171"]="\209\139",
  ["\208\172"]="\209\140", ["\208\173"]="\209\141", ["\208\174"]="\209\142", ["\208\175"]="\209\143",
}

function Compat.LowerUTF8(str)
  if type(str) ~= "string" or str == "" then return "" end
  local low = str:lower()
  if not low:find("[\195\196\197\208]") then return low end
  return (low:gsub("[\195\196\197\208][\128-\191]", UTF8_LOWER_MAP))
end

------------------------------------------------------------------------
-- Gamepad Mode & Native Controller Glyphs
------------------------------------------------------------------------

Compat.livePadActive = nil
Compat.isGamepadMode = false
local padModeCacheAt = nil
local padModeCacheVal = nil

function Compat.InvalidateGamepadModeCache()
  padModeCacheAt = nil
  padModeCacheVal = nil
end

local function queryInterfaceStyleGamepad()
  if type(C_InputInterfaceStyle) == "table" and type(C_InputInterfaceStyle.GetCurrentStyle) == "function"
      and type(Enum) == "table" and type(Enum.InputDeviceInterfaceType) == "table" then
    local ok, style = pcall(C_InputInterfaceStyle.GetCurrentStyle)
    if ok and style ~= nil then
      return style == Enum.InputDeviceInterfaceType.Gamepad
    end
  end
  return nil
end

function Compat.SetLiveGamepadActive(active)
  if active == true or active == false then
    Compat.livePadActive = active
    Compat.isGamepadMode = active
    padModeCacheVal = active
    padModeCacheAt = type(GetTime) == "function" and GetTime() or nil
  end
end

function Compat.InitInputMode()
  Compat.InvalidateGamepadModeCache()
  local stylePad = queryInterfaceStyleGamepad()
  if stylePad ~= nil then
    Compat.livePadActive = stylePad
    Compat.isGamepadMode = stylePad
    return stylePad
  end
  if ConsolePort and type(ConsolePort.IsCursorActive) == "function" then
    local ok, active = pcall(ConsolePort.IsCursorActive, ConsolePort)
    if ok and active then
      Compat.livePadActive = true
      Compat.isGamepadMode = true
      return true
    end
  end
  if type(C_GamePad) == "table" and type(C_GamePad.IsEnabled) == "function" then
    local ok, enabled = pcall(C_GamePad.IsEnabled)
    if ok and enabled then
      if type(IsGamePadFreelookEnabled) == "function" then
        local ok2, fl = pcall(IsGamePadFreelookEnabled)
        if ok2 and fl then
          Compat.livePadActive = true
          Compat.isGamepadMode = true
          return true
        end
      end
      if type(IsGamePadCursorControlEnabled) == "function" then
        local ok3, cur = pcall(IsGamePadCursorControlEnabled)
        if ok3 and cur then
          Compat.livePadActive = true
          Compat.isGamepadMode = true
          return true
        end
      end
    end
  end
  Compat.livePadActive = false
  Compat.isGamepadMode = false
  return false
end

local function computeGamepadMode()
  local stylePad = queryInterfaceStyleGamepad()
  if stylePad ~= nil then
    return stylePad
  end
  if ConsolePort and type(ConsolePort.IsCursorActive) == "function" then
    local ok, active = pcall(ConsolePort.IsCursorActive, ConsolePort)
    if ok and active then
      return true
    end
  end
  if Compat.livePadActive ~= nil then
    return Compat.livePadActive == true
  end
  if type(InputUtil) == "table" and type(InputUtil.IsGamepadUIEnabled) == "function" then
    local ok, uiPad = pcall(InputUtil.IsGamepadUIEnabled)
    if ok and type(uiPad) == "boolean" then
      return uiPad
    end
  end
  if type(C_GamePad) == "table" and type(C_GamePad.IsEnabled) == "function" then
    local ok, enabled = pcall(C_GamePad.IsEnabled)
    if ok and enabled then
      if type(IsGamePadFreelookEnabled) == "function" then
        local ok2, fl = pcall(IsGamePadFreelookEnabled)
        if ok2 and fl then
          return true
        end
      end
      if type(IsGamePadCursorControlEnabled) == "function" then
        local ok3, cur = pcall(IsGamePadCursorControlEnabled)
        if ok3 and cur then
          return true
        end
      end
    end
  end
  return false
end

function Compat.IsGamepadMode()
  local now = type(GetTime) == "function" and GetTime() or nil
  if padModeCacheAt ~= nil and now ~= nil and (now - padModeCacheAt) < 0.25 then
    return padModeCacheVal
  end
  local val = computeGamepadMode()
  Compat.isGamepadMode = val
  padModeCacheVal = val
  padModeCacheAt = now
  return val
end

function Compat.NotifyInputActivity(isPad)
  isPad = (isPad == true)
  local prev = Compat.IsGamepadMode()
  Compat.livePadActive = isPad
  Compat.InvalidateGamepadModeCache()
  local now = Compat.IsGamepadMode()
  if now ~= prev then
    if ns.Panel and ns.Panel.frame and ns.Panel.OnInputModeChanged then
      ns.Panel:OnInputModeChanged()
    elseif ns.Gamepad then
      if not now and ns.Gamepad.ClearSelection then ns.Gamepad:ClearSelection() end
      if ns.Gamepad.SyncBridge then ns.Gamepad:SyncBridge() end
    end
    if type(ns.UpdateInputHints) == "function" then
      ns.UpdateInputHints()
    end
  end
end

function Compat.OnScreenKeyboardOpen()
  local kb = _G.ClassicConsoleGamepadUIKeyboard
  return type(kb) == "table" and type(kb.IsShown) == "function" and kb:IsShown() == true
end

function Compat.ConsolePortActive()
  return ConsolePort and type(ConsolePort.IsCursorActive) == "function" and ConsolePort:IsCursorActive() == true
end

local FALLBACK_GLYPHS = {
  PAD1 = "[A]",
  PAD2 = "[B]",
  PAD3 = "[X]",
  PAD4 = "[Y]",
  PADDUP = "[Up]",
  PADDDOWN = "[Dn]",
  PADDLEFT = "[Lt]",
  PADDRIGHT = "[Rt]",
  PADLSHOULDER = "[LB]",
  PADRSHOULDER = "[RB]",
  PADLTRIGGER = "[LT]",
  PADRTRIGGER = "[RT]",
  PADLSTICK = "[L3]",
  PADRSTICK = "[R3]",
}

function Compat.KeyGlyph(key, size)
  size = size or 18
  if type(InputIconTextureSetUtility) == "table"
      and type(InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture) == "function"
      and type(CreateAtlasMarkup) == "function" then
    local ok, atlas = pcall(InputIconTextureSetUtility.GetNormalActiveInputIconButtonTexture, key)
    if ok and type(atlas) == "string" and atlas ~= "" then
      return CreateAtlasMarkup(atlas, size, size)
    end
  end
  if ConsolePort and type(ConsolePort.GetFormattedButtonCombination) == "function" then
    local ok, glyph = pcall(ConsolePort.GetFormattedButtonCombination, ConsolePort, key, "")
    if ok and type(glyph) == "string" and glyph ~= "" then return glyph end
  end
  return FALLBACK_GLYPHS[key] or (type(GetBindingText) == "function" and GetBindingText(key, 1)) or tostring(key)
end

function Compat.ShouldShowGamepadHints()
  if ns.db and ns.db.alwaysShowHints then return true end
  return Compat.IsGamepadMode()
end

function Compat.ShouldShowMouseHints()
  return not Compat.ShouldShowGamepadHints()
end

------------------------------------------------------------------------
-- Container / Bag / Item APIs (Classic + Forever + Retail)
------------------------------------------------------------------------

function Compat.GetBagNumSlots(bag)
  if type(C_Container) == "table" and type(C_Container.GetContainerNumSlots) == "function" then
    return C_Container.GetContainerNumSlots(bag) or 0
  end
  if type(GetContainerNumSlots) == "function" then
    return GetContainerNumSlots(bag) or 0
  end
  return 0
end

function Compat.GetBagFreeSlots(bag)
  if type(C_Container) == "table" and type(C_Container.GetContainerNumFreeSlots) == "function" then
    return C_Container.GetContainerNumFreeSlots(bag)
  end
  if type(GetContainerNumFreeSlots) == "function" then
    return GetContainerNumFreeSlots(bag)
  end
  return 0, 0
end

function Compat.ContainerIDToInventoryID(bag)
  if type(C_Container) == "table" and type(C_Container.ContainerIDToInventoryID) == "function" then
    local ok, inv = pcall(C_Container.ContainerIDToInventoryID, bag)
    if ok then return inv end
  end
  if type(ContainerIDToInventoryID) == "function" then
    local ok, inv = pcall(ContainerIDToInventoryID, bag)
    if ok then return inv end
  end
  return nil
end

function Compat.GetBagName(bag)
  if type(C_Container) == "table" and type(C_Container.GetBagName) == "function" then
    local ok, name = pcall(C_Container.GetBagName, bag)
    if ok and type(name) == "string" and name ~= "" then return name end
  end
  if type(GetBagName) == "function" then
    local ok, name = pcall(GetBagName, bag)
    if ok and type(name) == "string" and name ~= "" then return name end
  end
  if bag == 0 then return _G.BACKPACK_TOOLTIP or "Backpack" end
  if type(Enum) == "table" and type(Enum.BagIndex) == "table" then
    if bag == Enum.BagIndex.ReagentBag then return _G.REAGENT_BAG or "Reagent Bag" end
    if bag == Enum.BagIndex.Keyring then return _G.KEYRING or "Keyring" end
  end
  return "Bag " .. tostring(bag)
end

function Compat.GetPlayerBagIDs(includeKeyring)
  local list = { 0 }
  local maxBag = NUM_BAG_SLOTS or 4
  for bag = 1, maxBag do
    list[#list + 1] = bag
  end
  if type(Enum) == "table" and type(Enum.BagIndex) == "table" then
    local rb = Enum.BagIndex.ReagentBag
    if type(rb) == "number" and rb > maxBag and Compat.GetBagNumSlots(rb) > 0 then
      list[#list + 1] = rb
    end
    if includeKeyring then
      local kr = Enum.BagIndex.Keyring
      if type(kr) == "number" and Compat.GetBagNumSlots(kr) > 0 then
        list[#list + 1] = kr
      end
    end
  end
  return list
end

function Compat.IsReagentBag(bag)
  return type(Enum) == "table" and type(Enum.BagIndex) == "table"
    and type(Enum.BagIndex.ReagentBag) == "number" and bag == Enum.BagIndex.ReagentBag
end

function Compat.IsKeyringBag(bag)
  return type(Enum) == "table" and type(Enum.BagIndex) == "table"
    and type(Enum.BagIndex.Keyring) == "number" and bag == Enum.BagIndex.Keyring
end

function Compat.GetBagMeta(bag)
  local slots = Compat.GetBagNumSlots(bag)
  local free, bagType = Compat.GetBagFreeSlots(bag)
  local invID = (bag > 0) and Compat.ContainerIDToInventoryID(bag) or nil
  local icon = "Interface\\Icons\\INV_Misc_Bag_08"
  if bag == 0 then
    icon = "Interface\\Buttons\\Button-Backpack-Up"
  elseif Compat.IsKeyringBag(bag) then
    icon = "Interface\\Icons\\INV_Misc_Key_03"
  elseif invID and type(GetInventoryItemTexture) == "function" then
    icon = GetInventoryItemTexture("player", invID) or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag"
  end
  return {
    bagID = bag,
    name = Compat.GetBagName(bag),
    icon = icon,
    slots = slots or 0,
    free = tonumber(free) or 0,
    bagType = tonumber(bagType) or 0,
    invSlotID = invID,
    isReagent = Compat.IsReagentBag(bag),
    isKeyring = Compat.IsKeyringBag(bag),
  }
end

local function toTriBool(v)
  if v == nil then return nil end
  return v == true or v == 1
end

function Compat.GetBagItemInfo(bag, slot)
  if type(C_Container) == "table" and type(C_Container.GetContainerItemInfo) == "function" then
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if type(info) == "table" and info.itemID then
      return {
        itemID = info.itemID,
        link = info.hyperlink,
        icon = info.iconFileID,
        count = tonumber(info.stackCount) or 1,
        locked = info.isLocked == true,
        isBound = toTriBool(info.isBound),
        quality = tonumber(info.quality) or 1,
        readable = info.isReadable == true,
        hasLoot = info.hasLoot == true,
        hasNoValue = info.hasNoValue == true,
      }
    end
    return nil
  end
  if type(GetContainerItemInfo) == "function" then
    local icon, count, locked, quality, readable, lootable, link, _, noValue, itemID, isBound = GetContainerItemInfo(bag, slot)
    if itemID or link then
      return {
        itemID = itemID,
        link = link,
        icon = icon,
        count = tonumber(count) or 1,
        locked = locked == true,
        isBound = toTriBool(isBound),
        quality = tonumber(quality) or 1,
        readable = readable == true,
        hasLoot = lootable == true,
        hasNoValue = noValue == true,
      }
    end
  end
  return nil
end

function Compat.GetBagItemCooldown(bag, slot)
  if type(C_Container) == "table" and type(C_Container.GetContainerItemCooldown) == "function" then
    return C_Container.GetContainerItemCooldown(bag, slot)
  end
  if type(GetContainerItemCooldown) == "function" then
    return GetContainerItemCooldown(bag, slot)
  end
  return 0, 0, 0
end

function Compat.GetBagItemQuestInfo(bag, slot)
  if type(C_Container) == "table" and type(C_Container.GetContainerItemQuestInfo) == "function" then
    local ok, q = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
    if ok and type(q) == "table" then
      return q.isQuestItem == true or (q.questID ~= nil and q.questID > 0), q.questID, q.isActive == true
    end
  elseif type(GetContainerItemQuestInfo) == "function" then
    local ok, isQuest, questID, isActive = pcall(GetContainerItemQuestInfo, bag, slot)
    if ok then
      return isQuest == true or (questID ~= nil and questID > 0), questID, isActive == true
    end
  end
  return false, nil, false
end

function Compat.PickupBagItem(bag, slot)
  if type(C_Container) == "table" and type(C_Container.PickupContainerItem) == "function" then
    return C_Container.PickupContainerItem(bag, slot)
  end
  if type(PickupContainerItem) == "function" then
    return PickupContainerItem(bag, slot)
  end
end

-- Action bar binding (Blizzard gamepad Triangle/[Y] on a bag item): locate the
-- first action slot already holding an item, or the first empty slot, then place
-- a picked-up bag/bank item onto that slot. Returns a status string + slot:
-- "bound" | "already" | "full" | "cursor" | "combat" | "fail".
local ACTION_SLOT_MAX = 120

function Compat.FindItemActionSlot(itemID)
  if not itemID or type(GetActionInfo) ~= "function" then return nil end
  for slot = 1, ACTION_SLOT_MAX do
    local actionType, actionID = GetActionInfo(slot)
    if actionType == "item" and actionID == itemID then return slot end
  end
  return nil
end

function Compat.FindEmptyActionSlot()
  if type(GetActionInfo) ~= "function" then return nil end
  for slot = 1, ACTION_SLOT_MAX do
    if not GetActionInfo(slot) then return slot end
  end
  return nil
end

function Compat.PlaceBagItemOnActionBar(bag, slot, itemID)
  if Compat.InCombat() then return "combat" end
  if type(GetCursorInfo) == "function" then
    local cursorType = GetCursorInfo()
    if cursorType then return "cursor" end
  end
  local existing = itemID and Compat.FindItemActionSlot(itemID)
  if existing then return "already", existing end
  local target = Compat.FindEmptyActionSlot()
  if not target then return "full" end
  Compat.PickupBagItem(bag, slot)
  if type(CursorHasItem) ~= "function" or not CursorHasItem() then return "fail" end
  if type(PlaceAction) ~= "function" then return "fail" end
  if not pcall(PlaceAction, target) then return "fail" end
  if type(GetActionInfo) == "function" then
    local actionType, actionID = GetActionInfo(target)
    if actionType == "item" and (not itemID or actionID == itemID) then return "bound", target end
  end
  if type(CursorHasItem) == "function" and not CursorHasItem() then return "bound", target end
  return "fail"
end

function Compat.SplitBagItem(bag, slot, count)
  if type(C_Container) == "table" and type(C_Container.SplitContainerItem) == "function" then
    return C_Container.SplitContainerItem(bag, slot, count)
  end
  if type(SplitContainerItem) == "function" then
    return SplitContainerItem(bag, slot, count)
  end
end

function Compat.UseBagItemUnsafe(bag, slot)
  if type(C_Container) == "table" and type(C_Container.UseContainerItem) == "function" then
    return pcall(C_Container.UseContainerItem, bag, slot)
  end
  if type(UseContainerItem) == "function" then
    return pcall(UseContainerItem, bag, slot)
  end
  return false
end

function Compat.SortBagsNative()
  if type(C_Container) == "table" and type(C_Container.SortBags) == "function" then
    return pcall(C_Container.SortBags)
  end
  if type(SortBags) == "function" then
    return pcall(SortBags)
  end
  return false
end

function Compat.HasNativeSort()
  return (type(C_Container) == "table" and type(C_Container.SortBags) == "function")
    or type(SortBags) == "function"
end

function Compat.GetItemInfo(item)
  if type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function" then
    return C_Item.GetItemInfo(item)
  end
  if type(GetItemInfo) == "function" then
    return GetItemInfo(item)
  end
  return nil
end

function Compat.GetItemInfoInstant(item)
  if type(C_Item) == "table" and type(C_Item.GetItemInfoInstant) == "function" then
    return C_Item.GetItemInfoInstant(item)
  end
  if type(GetItemInfoInstant) == "function" then
    return GetItemInfoInstant(item)
  end
  return nil
end

function Compat.GetItemFamily(item)
  if type(C_Item) == "table" and type(C_Item.GetItemFamily) == "function" then
    local ok, fam = pcall(C_Item.GetItemFamily, item)
    if ok and type(fam) == "number" then return fam end
  end
  if type(GetItemFamily) == "function" then
    local ok, fam = pcall(GetItemFamily, item)
    if ok and type(fam) == "number" then return fam end
  end
  return 0
end

function Compat.GetDetailedItemLevel(link)
  if not link then return nil end
  if type(C_Item) == "table" and type(C_Item.GetDetailedItemLevelInfo) == "function" then
    local ok, ilvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
    if ok and type(ilvl) == "number" and ilvl > 0 then return ilvl end
  end
  if type(GetDetailedItemLevelInfo) == "function" then
    local ok, ilvl = pcall(GetDetailedItemLevelInfo, link)
    if ok and type(ilvl) == "number" and ilvl > 0 then return ilvl end
  end
  local _, _, _, ilvl = Compat.GetItemInfo(link)
  return tonumber(ilvl)
end

function Compat.GetItemQualityColor(quality)
  if type(C_Item) == "table" and type(C_Item.GetItemQualityColor) == "function" then
    return C_Item.GetItemQualityColor(quality)
  end
  if type(GetItemQualityColor) == "function" then
    return GetItemQualityColor(quality)
  end
  local q = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS[quality]
  if type(q) == "table" then return q.r, q.g, q.b end
  return 0.6, 0.5, 0.3
end

-- Checks whether an item can safely be placed into a container with given bagType / isReagent.
function Compat.CanItemFitBag(itemID, bagType, isReagent, isCraftingReagent)
  if isReagent then
    if isCraftingReagent then return true end
    local _, _, _, _, _, classID = Compat.GetItemInfoInstant(itemID)
    if classID == 7 then return true end
    if bagType and bagType ~= 0 and bitband then
      local fam = Compat.GetItemFamily(itemID)
      return fam ~= 0 and bitband(fam, bagType) ~= 0
    end
    return false
  end
  if not bagType or bagType == 0 then return true end
  if bitband then
    local fam = Compat.GetItemFamily(itemID)
    return fam ~= 0 and bitband(fam, bagType) ~= 0
  end
  return false
end

-- Hidden scanner tooltip for Soulbound vs Warbound / BoE inspection (never touches GameTooltip).
local scanTip
local function ensureScanTip()
  if scanTip then return scanTip end
  scanTip = CreateFrame("GameTooltip", "PadBagScanTooltip", nil, "GameTooltipTemplate")
  scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
  return scanTip
end

local SOULBOUND_SET, WARBOUND_SET, BOE_SET, boundReady = {}, {}, {}, false
local function initBoundStrings()
  if boundReady then return end
  boundReady = true
  for _, g in ipairs({ "ITEM_SOULBOUND", "ITEM_BIND_ON_PICKUP", "ITEM_BIND_QUEST" }) do
    if type(_G[g]) == "string" and _G[g] ~= "" then SOULBOUND_SET[_G[g]] = true end
  end
  for _, g in ipairs({
    "ITEM_ACCOUNTBOUND", "ITEM_BNETACCOUNTBOUND", "ITEM_BIND_TO_ACCOUNT",
    "ITEM_BIND_TO_BNETACCOUNT", "ITEM_ACCOUNTBOUND_UNTIL_EQUIP", "ITEM_BIND_TO_ACCOUNT_UNTIL_EQUIP",
  }) do
    if type(_G[g]) == "string" and _G[g] ~= "" then WARBOUND_SET[_G[g]] = true end
  end
  for _, g in ipairs({ "ITEM_BIND_ON_EQUIP", "ITEM_BIND_ON_USE" }) do
    if type(_G[g]) == "string" and _G[g] ~= "" then BOE_SET[_G[g]] = true end
  end
end

local bindStateCache = {}
local bindCacheDirty = false

function Compat.InvalidateBindCache()
  bindCacheDirty = true
end

local function computeBagItemBindState(bag, slot, isBoundFlag, bindType)
  if isBoundFlag == false then
    if bindType == 0 then return nil end
    if bindType == 4 then return "soulbound" end
    if bindType == 7 or bindType == 8 then return "warbound" end
  end

  if type(C_Item) == "table" and type(C_Item.IsBoundToAccountUntilEquip) == "function"
      and type(ItemLocation) == "table" and type(ItemLocation.CreateFromBagAndSlot) == "function" then
    local okLoc, loc = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    if okLoc and loc then
      local okW, isWuE = pcall(C_Item.IsBoundToAccountUntilEquip, loc)
      if okW and isWuE == true then return "warbound" end
    end
  end

  if isBoundFlag == false and (bindType == 2 or bindType == 3) then
    return "boe"
  end

  initBoundStrings()
  local tip = ensureScanTip()
  tip:SetOwner(WorldFrame, "ANCHOR_NONE")
  tip:ClearLines()
  local ok = pcall(tip.SetBagItem, tip, bag, slot)
  if ok then
    local lines = tip:NumLines() or 0
    for i = 2, math.min(lines, 7) do
      local left = _G["PadBagScanTooltipTextLeft" .. i]
      local text = left and left:GetText()
      if type(text) == "string" then
        if WARBOUND_SET[text] then return "warbound" end
        if SOULBOUND_SET[text] then return "soulbound" end
        if BOE_SET[text] then return "boe" end
      end
    end
  end

  if isBoundFlag == true then return "soulbound" end
  if bindType == 2 or bindType == 3 then return "boe" end
  if bindType == 1 or bindType == 4 then return "soulbound" end
  return nil
end

-- Returns "warbound" | "soulbound" | "boe" | nil
function Compat.GetBagItemBindState(bag, slot, isBoundFlag, bindType, itemLink)
  if isBoundFlag == false and bindType == 0 then
    return nil
  end
  if bag == nil or slot == nil then
    if isBoundFlag == true then return "soulbound" end
    if bindType == 2 or bindType == 3 then return "boe" end
    if bindType == 1 or bindType == 4 then return "soulbound" end
    if bindType == 7 or bindType == 8 then return "warbound" end
    return nil
  end
  if bindCacheDirty then
    for k in pairs(bindStateCache) do bindStateCache[k] = nil end
    bindCacheDirty = false
  end
  local key = (tonumber(bag) or 0) * 256 + (tonumber(slot) or 0)
  local cached = bindStateCache[key]
  if cached and cached.isBound == isBoundFlag and cached.bindType == bindType and cached.link == itemLink then
    return cached.state or nil
  end
  local state = computeBagItemBindState(bag, slot, isBoundFlag, bindType)
  if cached then
    cached.isBound = isBoundFlag
    cached.bindType = bindType
    cached.link = itemLink
    cached.state = state or false
  else
    bindStateCache[key] = { isBound = isBoundFlag, bindType = bindType, link = itemLink, state = state or false }
  end
  return state
end

------------------------------------------------------------------------
-- AlreadyKnown Compatibility & Unusable Item Tinting
------------------------------------------------------------------------

-- 2-generation LRU cache: O(1) rotation drops only the stale half while promoting hits.
local function newBoundedCache(genLimit)
  local limit = genLimit or 256
  local cur, prev, count = {}, {}, 0
  local cache = {}
  function cache:get(k)
    if k == nil then return nil end
    local v = cur[k]
    if v ~= nil then return v end
    v = prev[k]
    if v ~= nil then
      prev[k] = nil
      self:set(k, v)
      return v
    end
    return nil
  end
  function cache:set(k, v)
    if k == nil or v == nil then return end
    if cur[k] == nil then
      count = count + 1
      if count > limit then
        prev = cur
        cur = {}
        count = 1
      end
    end
    cur[k] = v
  end
  function cache:clear()
    cur, prev, count = {}, {}, 0
  end
  return cache
end

local stateCache = newBoundedCache(256)
local actionScanCache = newBoundedCache(256)
local realmMetaCache = newBoundedCache(512)
local realmRestrictCache = newBoundedCache(256)
local petJournalCache = nil
local mountJournalCache = nil
local petKnownPrefix = nil

local function getPetKnownPrefix()
  if petKnownPrefix ~= nil then return petKnownPrefix end
  local raw = _G.ITEM_PET_KNOWN
  if type(raw) == "string" and raw ~= "" then
    petKnownPrefix = raw:match("[^%(]+") or ""
  else
    petKnownPrefix = ""
  end
  return petKnownPrefix
end

function Compat.InvalidateKnownCache()
  stateCache:clear()
  actionScanCache:clear()
  realmRestrictCache:clear()
  petJournalCache = nil
  mountJournalCache = nil
  Compat.InvalidateBindCache()
end

function Compat.InvalidateRealmMetaCache(itemID)
  if itemID == nil then
    realmMetaCache:clear()
    realmRestrictCache:clear()
  else
    realmMetaCache:clear()
  end
end

function Compat.IsAlreadyKnownAddonLoaded()
  if type(_G.AlreadyKnownSettings) == "table" then return true end
  if type(C_AddOns) == "table" and type(C_AddOns.IsAddOnLoaded) == "function" then
    local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "AlreadyKnown")
    if ok and loaded == true then return true end
  elseif type(IsAddOnLoaded) == "function" then
    local ok, loaded = pcall(IsAddOnLoaded, "AlreadyKnown")
    if ok and loaded == true then return true end
  end
  return false
end

function Compat.GetAlreadyKnownColor()
  if not Compat.IsAlreadyKnownAddonLoaded() then return nil end
  local cfg = type(_G.AlreadyKnownSettings) == "table" and _G.AlreadyKnownSettings or nil
  local r = (cfg and tonumber(cfg.r)) or 0
  local g = (cfg and tonumber(cfg.g)) or 1
  local b = (cfg and tonumber(cfg.b)) or 0
  local mono = (cfg and cfg.monochrome == true) or false
  r = math.max(0, math.min(1, r))
  g = math.max(0, math.min(1, g))
  b = math.max(0, math.min(1, b))
  return r, g, b, mono
end

local function isPotentiallyLearnable(rec)
  if not rec or rec.empty then return false end
  local link = rec.link
  if type(link) == "string" and link:find("|Hbattlepet:", 1, true) then return true end
  local cid = tonumber(rec.classID)
  local scid = tonumber(rec.subClassID) or 0
  if cid == 9 or cid == 0 or cid == 15 or cid == 17 or cid == 20 or cid == -1 or cid == nil then
    return true
  end
  if cid == 4 and scid == 5 then return true end
  return false
end

local function needsTooltipVisualScan(rec)
  if not rec or rec.empty then return false end
  if isPotentiallyLearnable(rec) then return true end
  local cid = tonumber(rec.classID)
  -- Weapons (2), Armor (4), Containers (1), Projectiles/Quivers (6/11), Glyphs (16) can have red usability lines
  if cid == 2 or cid == 4 or cid == 1 or cid == 6 or cid == 11 or cid == 16 then
    return true
  end
  return false
end

local function stripColor(s)
  if type(s) ~= "string" then return "" end
  if not s:find("|", 1, true) then return s end
  return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", ""))
end

local function isRedColor(r, g, b)
  return type(r) == "number" and type(g) == "number" and type(b) == "number"
    and r > 0.9 and g < 0.22 and b < 0.22
end

local function extractColorRGB(colorObj)
  if type(colorObj) ~= "table" then return nil, nil, nil end
  if type(colorObj.GetRGB) == "function" then
    local ok, r, g, b = pcall(colorObj.GetRGB, colorObj)
    if ok then return r, g, b end
  end
  return colorObj.r, colorObj.g, colorObj.b
end

local scratchLines = {}

local function setScratchLine(idx, lt, lr, lg, lb, rt, rr, rg, rb)
  local row = scratchLines[idx]
  if not row then
    row = {}
    scratchLines[idx] = row
  end
  row.lt = lt or ""
  row.lr = lr
  row.lg = lg
  row.lb = lb
  row.rt = rt or ""
  row.rr = rr
  row.rg = rg
  row.rb = rb
end

local function scanBagTooltipLines(bag, slot, link)
  local count = 0
  -- Prefer C_TooltipInfo when it yields surfaced leftText strings (Retail / modern clients).
  if type(C_TooltipInfo) == "table" and type(C_TooltipInfo.GetBagItem) == "function" then
    local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
    if ok and type(data) == "table" and type(data.lines) == "table" and #data.lines > 0 then
      if type(TooltipUtil) == "table" and type(TooltipUtil.SurfaceArgs) == "function" then
        pcall(TooltipUtil.SurfaceArgs, data)
      end
      for _, row in ipairs(data.lines) do
        if type(row) == "table" then
          if type(TooltipUtil) == "table" and type(TooltipUtil.SurfaceArgs) == "function" and row.leftText == nil then
            pcall(TooltipUtil.SurfaceArgs, row)
          end
          local lt = Compat.IsReadable(row.leftText) and type(row.leftText) == "string" and row.leftText or nil
          local rt = Compat.IsReadable(row.rightText) and type(row.rightText) == "string" and row.rightText or nil
          if lt or rt then
            local lr, lg, lb = extractColorRGB(row.leftColor)
            local rr, rg, rb = extractColorRGB(row.rightColor)
            count = count + 1
            setScratchLine(count, lt, lr, lg, lb, rt, rr, rg, rb)
          end
        end
      end
    end
  end

  -- Fallback / Classic / WoW Forever: private GameTooltip (SetOwner before every scan!).
  if count == 0 then
    local tip = ensureScanTip()
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    tip:ClearLines()
    local ok = pcall(tip.SetBagItem, tip, bag, slot)
    local n = ok and (tip:NumLines() or 0) or 0
    if n == 0 and type(link) == "string" and link ~= "" then
      tip:SetOwner(WorldFrame, "ANCHOR_NONE")
      tip:ClearLines()
      ok = pcall(tip.SetHyperlink, tip, link)
      n = ok and (tip:NumLines() or 0) or 0
    end
    for i = 1, n do
      local left = _G["PadBagScanTooltipTextLeft" .. i]
      local right = _G["PadBagScanTooltipTextRight" .. i]
      local lt = left and left:GetText()
      local rt = (right and right:IsShown()) and right:GetText() or nil
      lt = (Compat.IsReadable(lt) and type(lt) == "string") and lt or ""
      rt = (Compat.IsReadable(rt) and type(rt) == "string") and rt or ""
      if lt ~= "" or rt ~= "" then
        local lr, lg, lb = nil, nil, nil
        if left and type(left.GetTextColor) == "function" then
          lr, lg, lb = left:GetTextColor()
        end
        local rr, rg, rb = nil, nil, nil
        if rt ~= "" and right and type(right.GetTextColor) == "function" then
          rr, rg, rb = right:GetTextColor()
        end
        count = count + 1
        setScratchLine(count, lt, lr, lg, lb, rt, rr, rg, rb)
      end
    end
  end

  return scratchLines, count
end

local function inspectTooltipState(lines, count, link)
  local spellKnown = _G.ITEM_SPELL_KNOWN
  local toyStr = _G.TOY
  local cosmeticStr = _G.ITEM_COSMETIC
  local notScrap = _G.ITEM_SCRAPABLE_NOT
  local noUnequip = _G.CANNOT_UNEQUIP_COMBAT
  local notDisenchant = _G.ITEM_DISENCHANT_NOT_DISENCHANTABLE
  local petPrefix = getPetKnownPrefix()

  local isKnown = false
  local isUnusable = false
  for i = 2, count do
    local row = lines[i]
    local text = stripColor(row.lt)
    local rtext = stripColor(row.rt)
    if text ~= "" then
      if spellKnown and text == spellKnown then
        isKnown = true
      elseif petPrefix ~= "" and text:find(petPrefix, 1, true) then
        isKnown = true
      elseif toyStr and spellKnown and text == toyStr and (i + 2) <= count and stripColor(lines[i + 2].lt) == spellKnown then
        isKnown = true
      elseif cosmeticStr and text == cosmeticStr and link
          and type(C_TransmogCollection) == "table"
          and type(C_TransmogCollection.PlayerHasTransmogByItemInfo) == "function" then
        local ok, has = pcall(C_TransmogCollection.PlayerHasTransmogByItemInfo, link)
        if ok and has == true then isKnown = true end
      end

      if not isKnown and isRedColor(row.lr, row.lg, row.lb)
          and text ~= spellKnown and text ~= notScrap and text ~= noUnequip and text ~= notDisenchant then
        isUnusable = true
      end
    end
    if rtext ~= "" and isRedColor(row.rr, row.rg, row.rb) then
      isUnusable = true
    end
  end

  return isKnown, isUnusable
end

local function cacheVisualState(key, val)
  stateCache:set(key, val)
end

local function addJournalIconEntry(byIcon, icon, name)
  if not icon or type(name) ~= "string" or name == "" then return end
  local bucket = byIcon[icon]
  if not bucket then
    byIcon[icon] = { name }
  else
    bucket[#bucket + 1] = name
  end
end

local function matchJournalByIcon(byIcon, icon, itemName)
  local bucket = icon and byIcon[icon]
  if not bucket then return false end
  for i = 1, #bucket do
    if itemName:find(bucket[i], 1, true) then return true end
  end
  return false
end

local function getPetJournalCache()
  if petJournalCache then return petJournalCache end
  local cache = { bySpecies = {}, bySpell = {}, byIcon = {} }
  if type(C_PetJournal) == "table" and type(C_PetJournal.GetNumPets) == "function" and type(C_PetJournal.GetPetInfoByIndex) == "function" then
    local okN, numPets = pcall(C_PetJournal.GetNumPets)
    numPets = okN and tonumber(numPets) or 0
    for i = 1, numPets do
      local okP, _, speciesID, owned, _, _, _, _, speciesName, icon = pcall(C_PetJournal.GetPetInfoByIndex, i)
      if okP and owned then
        if speciesID then cache.bySpecies[speciesID] = true end
        addJournalIconEntry(cache.byIcon, icon, speciesName)
      end
    end
  elseif type(GetNumCompanions) == "function" and type(GetCompanionInfo) == "function" then
    local okN, num = pcall(GetNumCompanions, "CRITTER")
    num = okN and tonumber(num) or 0
    for i = 1, num do
      local okC, _, creatureName, spellID, icon = pcall(GetCompanionInfo, "CRITTER", i)
      if okC then
        if spellID then cache.bySpell[spellID] = true end
        addJournalIconEntry(cache.byIcon, icon, creatureName)
      end
    end
  end
  petJournalCache = cache
  return cache
end

local function getMountJournalCache()
  if mountJournalCache then return mountJournalCache end
  local cache = { bySpell = {}, byIcon = {} }
  if type(C_MountJournal) == "table" and type(C_MountJournal.GetNumMounts) == "function" and type(C_MountJournal.GetDisplayedMountInfo) == "function" then
    local okN, num = pcall(C_MountJournal.GetNumMounts)
    num = okN and tonumber(num) or 0
    for i = 1, num do
      local okM, creatureName, spellID, icon, _, _, _, _, _, _, _, isCollected = pcall(C_MountJournal.GetDisplayedMountInfo, i)
      if okM and isCollected then
        if spellID then cache.bySpell[spellID] = true end
        addJournalIconEntry(cache.byIcon, icon, creatureName)
      end
    end
  elseif type(GetNumCompanions) == "function" and type(GetCompanionInfo) == "function" then
    local okN, num = pcall(GetNumCompanions, "MOUNT")
    num = okN and tonumber(num) or 0
    for i = 1, num do
      local okC, _, creatureName, spellID, icon = pcall(GetCompanionInfo, "MOUNT", i)
      if okC then
        if spellID then cache.bySpell[spellID] = true end
        addJournalIconEntry(cache.byIcon, icon, creatureName)
      end
    end
  end
  mountJournalCache = cache
  return cache
end

local function isPetItemKnown(rec)
  if rec.itemID and type(C_PetJournal) == "table"
      and type(C_PetJournal.GetPetInfoByItemID) == "function"
      and type(C_PetJournal.GetNumCollectedInfo) == "function" then
    local okI, _, _, _, _, _, _, _, _, _, _, _, _, speciesID = pcall(C_PetJournal.GetPetInfoByItemID, rec.itemID)
    if okI and speciesID then
      local okC, num = pcall(C_PetJournal.GetNumCollectedInfo, speciesID)
      if okC then return (tonumber(num) or 0) > 0 end
    end
  end
  local cache = getPetJournalCache()
  local _, spellID = Compat.HasItemSpell(rec.link or rec.itemID)
  if spellID and cache.bySpell[spellID] then return true end
  return matchJournalByIcon(cache.byIcon, rec.icon, rec.name)
end

local function isMountItemKnown(rec)
  if rec.itemID and type(C_MountJournal) == "table"
      and type(C_MountJournal.GetMountFromItem) == "function"
      and type(C_MountJournal.GetMountInfoByID) == "function" then
    local okM, mountID = pcall(C_MountJournal.GetMountFromItem, rec.itemID)
    if okM and mountID then
      local okI, _, _, _, _, _, _, _, _, _, _, isCollected = pcall(C_MountJournal.GetMountInfoByID, mountID)
      if okI then return isCollected == true end
    end
  end
  local cache = getMountJournalCache()
  local _, spellID = Compat.HasItemSpell(rec.link or rec.itemID)
  if spellID and cache.bySpell[spellID] then return true end
  return matchJournalByIcon(cache.byIcon, rec.icon, rec.name)
end

local function computeBagItemVisualKind(bag, slot, rec)
  if not needsTooltipVisualScan(rec) then return "normal" end
  local link = rec.link
  local itemID = rec.itemID
  local cacheKey = link or itemID
  local cached = stateCache:get(cacheKey)
  if cached ~= nil then
    return cached
  end

  -- 1. Caged Battle Pet
  if type(link) == "string" and link:find("|Hbattlepet:", 1, true) then
    local speciesID = tonumber(link:match("|Hbattlepet:(%d+)"))
    if speciesID and type(C_PetJournal) == "table" and type(C_PetJournal.GetNumCollectedInfo) == "function" then
      local ok, num = pcall(C_PetJournal.GetNumCollectedInfo, speciesID)
      if ok and (tonumber(num) or 0) > 0 then
        cacheVisualState(cacheKey, "known")
        return "known"
      end
    end
    cacheVisualState(cacheKey, "normal")
    return "normal"
  end

  -- 2. Toy Box
  if itemID and type(PlayerHasToy) == "function" then
    local ok, has = pcall(PlayerHasToy, itemID)
    if ok and has == true then
      cacheVisualState(cacheKey, "known")
      return "known"
    end
  end

  -- 3. Retail Housing Decor
  if rec.classID == 20 and link and type(C_HousingCatalog) == "table"
      and type(C_HousingCatalog.GetCatalogEntryInfoByItem) == "function" then
    local ok, info = pcall(C_HousingCatalog.GetCatalogEntryInfoByItem, link, true)
    if ok and type(info) == "table" and type(info.entryID) == "table"
        and type(Enum) == "table" and type(Enum.HousingCatalogEntrySubtype) == "table" then
      local st = info.entryID.entrySubtype
      local sub = Enum.HousingCatalogEntrySubtype
      if st == sub.OwnedUnmodifiedStack or st == sub.OwnedModifiedStack then
        cacheVisualState(cacheKey, "known")
        return "known"
      end
    end
  end

  -- 4. Tooltip scan (Already Known + Unusable red requirement lines)
  local lines, lineCount = scanBagTooltipLines(bag, slot, link)
  local gotLines = (lineCount > 0)
  local isKnown, isUnusable = false, false
  if gotLines then
    isKnown, isUnusable = inspectTooltipState(lines, lineCount, link)
  end

  -- 5. Companion Pet / Mount journal fallback (O(1) itemID / lazy cached lookup)
  if not isKnown and rec.classID == 15 and rec.name and rec.name ~= "" then
    local scid = tonumber(rec.subClassID) or 0
    if scid == 2 then
      isKnown = isPetItemKnown(rec)
    elseif scid == 5 then
      isKnown = isMountItemKnown(rec)
    end
  end

  local result = isKnown and "known" or (isUnusable and "unusable" or "normal")
  if gotLines or result ~= "normal" then
    cacheVisualState(cacheKey, result)
  end
  return result
end

-- Returns kind ("known"|"unusable"|nil), r, g, b, monochrome
function Compat.GetBagItemIconTint(bag, slot, rec)
  local kind = computeBagItemVisualKind(bag, slot, rec)
  if kind == "known" then
    local r, g, b, mono = Compat.GetAlreadyKnownColor()
    if r then return "known", r, g, b, mono end
    return nil
  elseif kind == "unusable" then
    return "unusable", 1.0, 0.125, 0.125, false
  end
  return nil
end

------------------------------------------------------------------------
-- Primary bag-item action (what Right-Click / [X] will do right now):
-- context overrides first (sell at a merchant, deposit at a bank, attach
-- to mail when Send tab is active, give to trade), then item-kind verbs
-- (equip, read, learn, open, consumable kinds via Enum.ItemConsumableSubclass,
-- weapon/lure apply, or plain use).
--
-- Returns { kind, icon, labelKey } or nil.
-- `icon` points to a 64x64 transparent cutout TGA in Media\Actions\; Panel
-- renders it as a crisp borderless 26x26 cutout beside the pointer in MKB mode
-- (unified visual style, never swapping to blurry legacy Blizzard cursors).
------------------------------------------------------------------------

local ACTION_ART_BASE = "Interface\\AddOns\\PadBag\\Media\\Actions\\"

local PRIMARY_ACTION_ICONS = {
  sell         = ACTION_ART_BASE .. "sell.tga",
  deposit      = ACTION_ART_BASE .. "deposit.tga",
  attach       = ACTION_ART_BASE .. "attach.tga",
  trade        = ACTION_ART_BASE .. "trade.tga",
  apply        = ACTION_ART_BASE .. "apply.tga",
  poison       = ACTION_ART_BASE .. "poison.tga",
  lure         = ACTION_ART_BASE .. "lure.tga",
  food         = ACTION_ART_BASE .. "food.tga",
  drink        = ACTION_ART_BASE .. "drink.tga",
  potion       = ACTION_ART_BASE .. "potion.tga",
  scroll       = ACTION_ART_BASE .. "scroll.tga",
  equip        = ACTION_ART_BASE .. "equip.tga",
  equip_weapon = ACTION_ART_BASE .. "equip_weapon.tga",
  equip_ammo   = ACTION_ART_BASE .. "equip_ammo.tga",
  equip_bag    = ACTION_ART_BASE .. "equip_bag.tga",
  read         = ACTION_ART_BASE .. "read.tga",
  learn        = ACTION_ART_BASE .. "learn.tga",
  open         = ACTION_ART_BASE .. "open.tga",
  use          = ACTION_ART_BASE .. "use.tga",
}

-- Verified Classic/Forever fishing lures & weapon oils (oils/poisons/stones
-- also match via ItemEnhancement subclass and Use:-line scanning below).
local FISHING_LURE_ITEM_IDS = {
  [6529] = true, -- Shiny Bauble
  [6530] = true, -- Nightcrawlers
  [6532] = true, -- Bright Baubles
  [6533] = true, -- Aquadynamic Fish Attractor
}

local WEAPON_OIL_ITEM_IDS = {
  [20748] = true, -- Brilliant Mana Oil
  [20749] = true, -- Brilliant Wizard Oil
  [20750] = true, -- Wizard Oil
}

-- Localized itemSubType fragments — consulted ONLY for class 0 (Consumable)
-- when the numeric subclass is Generic (0) or Other (8) or unmapped.
local FOOD_SUBTYPE_PATTERNS = {
  "food & drink", "food", "essen", "trinken", "jedzenie", "picie",
  "nourriture", "comida", "cibo", "еда", "음식", "食物",
}

local SCROLL_SUBTYPE_PATTERNS = {
  "scroll", "schriftrolle", "zwój", "zwoje", "parchemin", "pergamino",
  "pergaminho", "pergamena", "свиток", "свитки", "두루마리", "卷轴", "卷軸",
}

local POTION_SUBTYPE_PATTERNS = {
  "potion", "elixir", "flask", "trank", "tränke", "elixier", "fläschchen",
  "flacon", "mikstura", "eliksir", "flakon", "flaszka",
  "poción", "poção", "frasco", "pozione", "elisir", "ampolla",
  "зелье", "зелья", "эликсир", "настой", "колба",
  "물약", "영약", "플라스크", "药水", "合剂", "药剂", "藥水", "精煉",
}

local ENHANCE_SUBTYPE_PATTERNS = {
  "enhancement", "gegenstandsverbesserung", "verbesserung", "poison",
  "trucizna", "amélioration", "mejora", "veneno", "melhoria", "miglioramento",
  "veleno", "улучшение", "яд", "아이템 강화", "독", "物品强化", "物品強化",
}

local LURE_USE_PATTERNS = {
  "fishing pole", "fishing rod", "angelrute", "wędk", "canne à pêche",
  "caña de pescar", "vara de pescar", "canna da pesca", "удочк", "낚싯대",
  "鱼竿", "魚竿",
}

local WEAPON_USE_PATTERNS = {
  "your weapon", "a weapon", "target weapon", "bladed weapon", "blunt weapon",
  "melee weapon", "ranged weapon", "coat ", "coat your",
  "waffe", "klingenwaffe", "stumpfe waffe", "nahkampfwaffe",
  "broń", "broni", "votre arme", "une arme", "arme tranchante", "arme contondante",
  "tu arma", "un arma", "sua arma", "la tua arma", "un'arma",
  "оружи", "наносит яд", "무기", "武器",
}

local POISON_PATTERNS = {
  "poison", "trucizn", "veneno", "veleno", "яд", "독", "毒",
}

local MANA_USE_PATTERNS = {
  "mana", "мана", "маны", "마나", "法力",
}

local HEALTH_USE_PATTERNS = {
  "health", "gesundheit", "zdrowi", "points de vie", "vie ", "salud", "saúde",
  "salute", "здоровь", "생명력", "生命",
}

local USE_LINE_PREFIXES = {
  "use:", "benutzen:", "użyj:", "utiliser :", "utiliser:", "utilisez:",
  "uso:", "usar:", "usa:", "использование:", "использовать:", "사용 효과:", "사용:",
  "使用：", "使用:",
}

local OPENABLE_PATTERNS = {
  "right click to open", "rechtsklick zum öffnen", "kliknij prawym, aby otworzyć",
  "clic droit pour ouvrir", "clic derecho para abrir", "clique com o botão direito para abrir",
  "clic destro per aprire", "щелкните правой кнопкой", "우클릭하여 열기",
  "右键点击打开", "右鍵點擊開啟",
}

local function subtypeHas(rec, patterns)
  local st = Compat.LowerUTF8(rec.itemSubType or "")
  if st == "" then return false end
  for _, pat in ipairs(patterns) do
    if st:find(pat, 1, true) then return true end
  end
  return false
end

local function isItemSpellPresent(item)
  if not item then return false, nil end
  if type(C_Item) == "table" and type(C_Item.GetItemSpell) == "function" then
    local ok, sp, spID = pcall(C_Item.GetItemSpell, item)
    if ok and sp ~= nil and sp ~= "" then return true, tonumber(spID) end
  end
  if type(GetItemSpell) == "function" then
    local ok, sp, spID = pcall(GetItemSpell, item)
    if ok and sp ~= nil and sp ~= "" then return true, tonumber(spID) end
  end
  return false, nil
end
Compat.HasItemSpell = isItemSpellPresent

-- External upgrade / junk-veto check: honors any addon registered via
-- PadBagAPI.RegisterJunkGuard and directly queries DoesItDiePlus (UsefulPlatesAndTooltips)
-- StatsInfo so an upgrade (or an item still awaiting StatsInfo evaluation) is never
-- treated as sellable junk.
function Compat.IsProtectedUpgrade(rec)
  if not rec or rec.empty then return false end
  if type(ns.junkGuards) == "table" then
    for _, guard in pairs(ns.junkGuards) do
      if type(guard) == "function" then
        local ok, veto = pcall(guard, rec)
        if ok and veto == true then return true end
      end
    end
  end
  local did = _G.DoesItDiePlusAPI
  if type(did) == "table" and type(rec.link) == "string" and rec.link ~= "" then
    if type(did.IsItemUpgrade) == "function" then
      local ok, up = pcall(did.IsItemUpgrade, rec.link)
      if ok and up == true then return true end
    elseif type(did.GetBagVerdict) == "function" then
      local ok, state, verdict = pcall(did.GetBagVerdict, rec.link)
      if ok and (state == "wait" or (state == "ok" and type(verdict) == "table" and verdict.verdict == "up")) then
        return true
      end
    end
  end
  return false
end

local function isItemUsable(item, skipSpellCheck)
  if not item then return false end
  if not skipSpellCheck and isItemSpellPresent(item) then return true end
  if type(C_Item) == "table" and type(C_Item.IsUsableItem) == "function" then
    local ok, usable = pcall(C_Item.IsUsableItem, item)
    if ok and (usable == true or usable == 1) then return true end
  end
  if type(IsUsableItem) == "function" then
    local ok, usable = pcall(IsUsableItem, item)
    if ok and (usable == true or usable == 1) then return true end
  end
  return false
end

local function startsWithAny(low, prefixes, nativePrefix)
  if nativePrefix and nativePrefix ~= "" and low:sub(1, #nativePrefix) == nativePrefix then
    return true
  end
  for _, pat in ipairs(prefixes) do
    if low:sub(1, #pat) == pat then return true end
  end
  return false
end

local function containsAny(low, patterns)
  for _, pat in ipairs(patterns) do
    if low:find(pat, 1, true) then return true end
  end
  return false
end

-- Scans tooltip lines 2..N once per cached link/itemID and returns
-- { hasUse, hasOpen, useWeapon, useLure, usePoison, useMana, useHealth }.
-- Never matches line 1 (item name) or incidental flavor text outside the anchored Use: line.
local function getTooltipActionFlags(rec)
  if not rec or rec.bag == nil or rec.slot == nil then
    return { hasUse = false, hasOpen = false, useWeapon = false, useLure = false, usePoison = false, useMana = false, useHealth = false }
  end
  local cacheKey = rec.link or rec.itemID
  local cached = actionScanCache:get(cacheKey)
  if cached then
    return cached
  end
  local lines, lineCount = scanBagTooltipLines(rec.bag, rec.slot, rec.link)
  local nativeUse = type(_G.ITEM_SPELL_TRIGGER_ONUSE) == "string" and Compat.LowerUTF8(_G.ITEM_SPELL_TRIGGER_ONUSE) or nil
  local nativeOpen = type(_G.ITEM_OPENABLE) == "string" and Compat.LowerUTF8(_G.ITEM_OPENABLE) or nil
  local isDE = type(GetLocale) == "function" and GetLocale() == "deDE"
  local flags = { hasUse = false, hasOpen = false, useWeapon = false, useLure = false, usePoison = false, useMana = false, useHealth = false }
  for i = 2, lineCount do
    local raw = stripColor(lines[i].lt or "")
    local low = Compat.LowerUTF8(raw:match("^%s*(.-)%s*$") or "")
    if low ~= "" then
      if (nativeOpen and nativeOpen ~= "" and low == nativeOpen) or containsAny(low, OPENABLE_PATTERNS) then
        flags.hasOpen = true
      end
      if startsWithAny(low, USE_LINE_PREFIXES, nativeUse) then
        flags.hasUse = true
        if containsAny(low, LURE_USE_PATTERNS) then
          flags.useLure = true
        elseif containsAny(low, WEAPON_USE_PATTERNS) then
          flags.useWeapon = true
        end
        if containsAny(low, POISON_PATTERNS) or (isDE and low:find("gift", 1, true)) then
          flags.usePoison = true
        end
        if containsAny(low, MANA_USE_PATTERNS) then flags.useMana = true end
        if containsAny(low, HEALTH_USE_PATTERNS) then flags.useHealth = true end
      end
    end
  end
  if cacheKey and lineCount > 0 then
    actionScanCache:set(cacheKey, flags)
  end
  return flags
end

local EQUIP_LOCS = {
  ["INVTYPE_HEAD"] = true, ["INVTYPE_NECK"] = true, ["INVTYPE_SHOULDER"] = true,
  ["INVTYPE_BODY"] = true, ["INVTYPE_CHEST"] = true, ["INVTYPE_ROBE"] = true,
  ["INVTYPE_WAIST"] = true, ["INVTYPE_LEGS"] = true, ["INVTYPE_FEET"] = true,
  ["INVTYPE_WRIST"] = true, ["INVTYPE_HAND"] = true, ["INVTYPE_FINGER"] = true,
  ["INVTYPE_TRINKET"] = true, ["INVTYPE_CLOAK"] = true, ["INVTYPE_TABARD"] = true,
  ["INVTYPE_WEAPON"] = true, ["INVTYPE_2HWEAPON"] = true, ["INVTYPE_WEAPONMAINHAND"] = true,
  ["INVTYPE_WEAPONOFFHAND"] = true, ["INVTYPE_SHIELD"] = true, ["INVTYPE_RANGED"] = true,
  ["INVTYPE_RANGEDRIGHT"] = true, ["INVTYPE_THROWN"] = true, ["INVTYPE_RELIC"] = true,
  ["INVTYPE_BAG"] = true, ["INVTYPE_QUIVER"] = true, ["INVTYPE_AMMO"] = true,
  ["INVTYPE_HOLDABLE"] = true, ["INVTYPE_PROFESSION_TOOL"] = true, ["INVTYPE_PROFESSION_GEAR"] = true,
}

function Compat.IsEquippableItem(rec)
  if not rec or rec.empty then return false end
  local cid = tonumber(rec.classID)
  -- Consumables (scrolls, potions, food, ...) are USED, never equipped.
  if cid == 0 then return false end
  if type(rec.equipLoc) == "string" and EQUIP_LOCS[rec.equipLoc] then return true end
  -- Explicit non-equip sentinel returned by some clients must return false.
  if rec.equipLoc == "INVTYPE_NON_EQUIP" or rec.equipLoc == "INVTYPE_NON_EQUIP_IGNORE" then
    return false
  end
  if cid ~= 1 and cid ~= 2 and cid ~= 4 and cid ~= 6 and cid ~= 11 and cid ~= 19 then return false end
  local item = rec.link or rec.itemID
  if not item then return false end
  if type(C_Item) == "table" and type(C_Item.IsEquippableItem) == "function" then
    local ok, equippable = pcall(C_Item.IsEquippableItem, item)
    if ok and equippable == true then return true end
  end
  if type(IsEquippableItem) == "function" then
    local ok, equippable = pcall(IsEquippableItem, item)
    if ok and equippable == true then return true end
  end
  return false
end

local function consumableSubclassKind(rec)
  local scid = tonumber(rec.subClassID)
  local cs = type(Enum) == "table" and Enum.ItemConsumableSubclass or nil
  local subPotion  = (cs and cs.Potion) or 1
  local subElixir  = (cs and cs.Elixir) or 2
  local subFlask   = (cs and (cs.Flask or cs.FlasksPhials)) or 3
  local subScroll  = (cs and cs.Scroll) or 4
  local subFood    = (cs and (cs.Foodanddrink or cs.FoodAndDrink)) or 5
  local subEnhance = (cs and (cs.Itemenhancement or cs.ItemEnhancement)) or 6
  local subBandage = (cs and cs.Bandage) or 7

  if scid == subPotion or scid == subElixir or scid == subFlask then return "potion" end
  if scid == subScroll then return "scroll" end
  if scid == subFood then return "food" end
  if scid == subEnhance then return "enhance" end
  if scid == subBandage then return "use" end

  -- Generic (0) / Other (8) / unmapped subclass: consult localized itemSubType.
  if subtypeHas(rec, SCROLL_SUBTYPE_PATTERNS) then return "scroll" end
  if subtypeHas(rec, FOOD_SUBTYPE_PATTERNS) then return "food" end
  if subtypeHas(rec, POTION_SUBTYPE_PATTERNS) then return "potion" end
  if subtypeHas(rec, ENHANCE_SUBTYPE_PATTERNS) then return "enhance" end
  if type(GetLocale) == "function" and GetLocale() == "deDE" and subtypeHas(rec, { "gift" }) then
    return "enhance"
  end
  return nil
end

local WEAPON_EQUIP_LOCS = {
  ["INVTYPE_WEAPON"] = true, ["INVTYPE_2HWEAPON"] = true,
  ["INVTYPE_WEAPONMAINHAND"] = true, ["INVTYPE_WEAPONOFFHAND"] = true,
  ["INVTYPE_RANGED"] = true, ["INVTYPE_RANGEDRIGHT"] = true,
  ["INVTYPE_THROWN"] = true, ["INVTYPE_PROFESSION_TOOL"] = true,
}

local function isPoisonAction(rec, f)
  if f and f.usePoison then return true end
  if subtypeHas(rec, POISON_PATTERNS) then return true end
  if type(GetLocale) == "function" and GetLocale() == "deDE" and subtypeHas(rec, { "gift" }) then
    return true
  end
  return false
end

local function makeAction(kind, labelKey, artKey)
  local key = artKey or kind
  if not PRIMARY_ACTION_ICONS[key] then key = "use" end
  return {
    kind = kind,
    icon = PRIMARY_ACTION_ICONS[key],
    labelKey = labelKey,
  }
end

local function isShownFrame(f)
  return type(f) == "table" and type(f.IsShown) == "function" and (not not f:IsShown())
end

function Compat.GetPrimaryBagAction(rec)
  if not rec or rec.empty or rec.locked then return nil end

  -- 1. Interaction-context verbs (mirror what Right-Click actually executes).
  local ctx = Compat.GetInteractionContext()
  if ctx == "merchant" and (tonumber(rec.sellPrice) or 0) > 0 and not rec.hasNoValue then
    return makeAction("sell", "menuSell")
  end
  if ctx == "bank" then
    return makeAction("deposit", "menuDeposit")
  end
  if ctx == "mail" then
    local canAttach = true
    if type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.IsShown) == "function" and _G.PadMailAPI.IsShown() then
      if type(_G.PadMailAPI.IsSendTabOpen) == "function" then
        canAttach = _G.PadMailAPI.IsSendTabOpen() == true
      end
    elseif isShownFrame(_G.MailFrame) and not isShownFrame(_G.SendMailFrame) then
      canAttach = false
    end
    if canAttach then
      return makeAction("attach", "menuAttach")
    end
  end
  if ctx == "trade" then
    return makeAction("trade", "menuTrade")
  end

  local id = tonumber(rec.itemID)
  local cid = tonumber(rec.classID)
  local scid = tonumber(rec.subClassID) or 0

  -- 2. Equippable gear, weapons, ammo, bags and profession tools.
  if Compat.IsEquippableItem(rec) then
    local artKey = "equip"
    if cid == 1 or rec.equipLoc == "INVTYPE_BAG" or rec.equipLoc == "INVTYPE_QUIVER" then
      artKey = "equip_bag"
    elseif cid == 6 or rec.equipLoc == "INVTYPE_AMMO" then
      artKey = "equip_ammo"
    elseif cid == 2 or (type(rec.equipLoc) == "string" and WEAPON_EQUIP_LOCS[rec.equipLoc]) then
      artKey = "equip_weapon"
    end
    return makeAction("equip", "actEquip", artKey)
  end

  -- 3. Readable books/letters.
  if rec.readable then
    return makeAction("read", "actRead")
  end

  -- 4. Verified fishing lures & weapon oils.
  if id and FISHING_LURE_ITEM_IDS[id] then
    return makeAction("lure", "actApplyWeapon")
  end
  if id and WEAPON_OIL_ITEM_IDS[id] then
    return makeAction("apply", "actApplyWeapon")
  end

  -- 5. Lockboxes / clams / crates with direct hasLoot flag (or non-equippable container).
  if rec.hasLoot or cid == 1 then
    return makeAction("open", "actOpen")
  end

  local itemRef = rec.link or rec.itemID
  local hasSpell = isItemSpellPresent(itemRef)
  local usableFast = hasSpell or isItemUsable(itemRef, true)
  local scanFlags = nil
  local function flags()
    if not scanFlags then scanFlags = getTooltipActionFlags(rec) end
    return scanFlags
  end

  -- 6. Recipes / plans / patterns (class 9).
  if cid == 9 and (usableFast or flags().hasUse) then
    return makeAction("learn", "actLearn")
  end

  -- 7. Retail / modern Item Enhancement class (class 8).
  if cid == 8 then
    local f = flags()
    if f.useLure then return makeAction("lure", "actApplyWeapon") end
    if usableFast or f.hasUse then
      return makeAction(isPoisonAction(rec, f) and "poison" or "apply", "actApplyWeapon")
    end
  end

  -- 8. Consumables (strictly class 0 — NEVER class 15 Miscellaneous, so
  --    Hearthstones/Pets/Mounts cannot collide with Food/Potion/Enhancement).
  if cid == 0 then
    local ck = consumableSubclassKind(rec)
    if ck == "enhance" then
      local f = flags()
      if f.useLure then return makeAction("lure", "actApplyWeapon") end
      return makeAction(isPoisonAction(rec, f) and "poison" or "apply", "actApplyWeapon")
    end
    if usableFast or flags().hasUse then
      if ck == "scroll" then return makeAction("scroll", "actUseItem") end
      if ck == "food" then
        local f = flags()
        return makeAction((f.useMana and not f.useHealth) and "drink" or "food", "actEatDrink")
      end
      if ck == "potion" then return makeAction("potion", "actUseItem") end
      if ck == "use" then return makeAction("use", "actUseItem") end
      local f = flags()
      if f.useLure then return makeAction("lure", "actApplyWeapon") end
      if f.useWeapon then
        return makeAction(isPoisonAction(rec, f) and "poison" or "apply", "actApplyWeapon")
      end
      return makeAction("use", "actUseItem")
    end
    return nil
  end

  -- 9. Openable or truly usable Misc / Quest items (require a real item spell
  --    or tooltip Use:/Open line — IsUsableItem alone is true for plain junk).
  if cid == 15 or cid == 12 then
    local f = flags()
    if f.hasOpen then return makeAction("open", "actOpen") end
    if (cid == 15 and (scid == 0 or scid == 4)) then
      if f.useLure then return makeAction("lure", "actApplyWeapon") end
      if f.useWeapon then
        return makeAction(isPoisonAction(rec, f) and "poison" or "apply", "actApplyWeapon")
      end
    end
    if hasSpell or f.hasUse then
      return makeAction("use", "actUseItem")
    end
    return nil
  end

  -- 10. Trade goods (class 7): only when carrying an actual spell (e.g. classic
  --     poisons/stones/explosives), never raw fish/cloth/herbs/ore/reagents.
  if cid == 7 and hasSpell then
    local f = flags()
    if f.useLure then return makeAction("lure", "actApplyWeapon") end
    if f.useWeapon then
      return makeAction(isPoisonAction(rec, f) and "poison" or "apply", "actApplyWeapon")
    end
    if f.hasUse then
      return makeAction("use", "actUseItem")
    end
    return nil
  end

  -- 11. Any other plausibly-usable item (e.g. unknown classID before cache warm).
  if (cid == nil or cid == -1 or rec.category == "consumable" or rec.category == "misc" or rec.category == "quest")
      and (hasSpell or flags().hasUse) then
    return makeAction("use", "actUseItem")
  end

  return nil
end

function Compat.GetAlreadyKnownTint(bag, slot, rec)
  local kind, r, g, b, mono = Compat.GetBagItemIconTint(bag, slot, rec)
  if kind == "known" then return r, g, b, mono end
  return nil
end

function Compat.DebugPrintKnown()
  local r, g, b, mono = Compat.GetAlreadyKnownColor()
  ns.Print(string.format("AlreadyKnown loaded=%s color=%s mono=%s",
    tostring(Compat.IsAlreadyKnownAddonLoaded()),
    r and string.format("%.2f,%.2f,%.2f", r, g, b) or "none",
    tostring(mono)))
  for _, bag in ipairs(Compat.GetPlayerBagIDs(false)) do
    local n = Compat.GetBagNumSlots(bag)
    for slot = 1, n do
      local rec = ns.Engine and ns.Engine:BuildSlotRecord(bag, slot, nil)
      if rec and not rec.empty and needsTooltipVisualScan(rec) then
        local kind = computeBagItemVisualKind(bag, slot, rec)
        if kind ~= "normal" or rec.classID == 9 then
          local _, lineCount = scanBagTooltipLines(bag, slot, rec.link)
          ns.Print(string.format("  [%d:%d] %s (class=%s) -> %s (%d lines)",
            bag, slot, tostring(rec.name), tostring(rec.classID), tostring(kind), lineCount))
        end
      end
    end
  end
end

------------------------------------------------------------------------
-- Interaction Context (Merchant, Bank, Mail, AH, Trade)
------------------------------------------------------------------------

local function isInteracting(enumKey)
  if type(C_PlayerInteractionManager) == "table"
      and type(C_PlayerInteractionManager.IsInteractingWithNpcOfType) == "function"
      and type(Enum) == "table" and type(Enum.PlayerInteractionType) == "table"
      and Enum.PlayerInteractionType[enumKey] then
    local ok, yes = pcall(C_PlayerInteractionManager.IsInteractingWithNpcOfType, Enum.PlayerInteractionType[enumKey])
    if ok and yes == true then return true end
  end
  return false
end

function Compat.GetInteractionContext()
  if isShownFrame(_G.MerchantFrame) or isInteracting("Merchant") then return "merchant" end
  if (type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.IsLiveOpen) == "function" and _G.PadBankAPI.IsLiveOpen())
      or isShownFrame(_G.BankFrame) or isInteracting("Banker") then
    return "bank"
  end
  if (type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.IsLiveOpen) == "function" and _G.PadMailAPI.IsLiveOpen())
      or isShownFrame(_G.SendMailFrame) or isShownFrame(_G.MailFrame) or isInteracting("MailInfo") then
    return "mail"
  end
  if isShownFrame(_G.TradeFrame) or isInteracting("TradePartner") then return "trade" end
  if isShownFrame(_G.AuctionHouseFrame) or isShownFrame(_G.AuctionFrame) or isInteracting("Auctioneer") then
    return "ah"
  end
  return nil
end

------------------------------------------------------------------------
-- Currencies (Cross-Client Safe)
------------------------------------------------------------------------

function Compat.GetCurrencies()
  local out = {}
  if type(C_CurrencyInfo) == "table" and type(C_CurrencyInfo.GetCurrencyListSize) == "function"
      and type(C_CurrencyInfo.GetCurrencyListInfo) == "function" then
    local okN, size = pcall(C_CurrencyInfo.GetCurrencyListSize)
    size = okN and tonumber(size) or 0
    for i = 1, math.min(size, 120) do
      local ok, info = pcall(C_CurrencyInfo.GetCurrencyListInfo, i)
      if ok and type(info) == "table" and not info.isHeader and (tonumber(info.quantity) or 0) > 0 then
        out[#out + 1] = {
          name = tostring(info.name or ""),
          icon = info.iconFileID or "Interface\\Icons\\INV_Misc_Coin_02",
          count = tonumber(info.quantity) or 0,
          maxQuantity = tonumber(info.maxQuantity) or 0,
        }
      end
    end
  elseif type(GetCurrencyListSize) == "function" and type(GetCurrencyListInfo) == "function" then
    local okN, size = pcall(GetCurrencyListSize)
    size = okN and tonumber(size) or 0
    for i = 1, math.min(size, 120) do
      local ok, name, isHeader, _, _, _, count, icon, maximum = pcall(GetCurrencyListInfo, i)
      if ok and not isHeader and (tonumber(count) or 0) > 0 then
        out[#out + 1] = {
          name = tostring(name or ""),
          icon = icon or "Interface\\Icons\\INV_Misc_Coin_02",
          count = tonumber(count) or 0,
          maxQuantity = tonumber(maximum) or 0,
        }
      end
    end
  end
  return out
end

------------------------------------------------------------------------
-- Gold Formatting & Sounds & Class Colors
------------------------------------------------------------------------

local ICON_GOLD   = "|TInterface\\MoneyFrame\\UI-GoldIcon:13:13:0:0|t"
local ICON_SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:13:13:0:0|t"
local ICON_COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:13:13:0:0|t"

function Compat.FormatMoney(copper)
  copper = math.floor(tonumber(copper) or 0)
  if copper <= 0 then
    return "|cffffffff0|r" .. ICON_COPPER
  end
  local g = math.floor(copper / 10000)
  local s = math.floor((copper % 10000) / 100)
  local c = copper % 100
  if g > 0 then
    return string.format("|cffffffff%d|r%s |cffffffff%d|r%s |cffffffff%d|r%s", g, ICON_GOLD, s, ICON_SILVER, c, ICON_COPPER)
  elseif s > 0 then
    return string.format("|cffffffff%d|r%s |cffffffff%d|r%s", s, ICON_SILVER, c, ICON_COPPER)
  end
  return string.format("|cffffffff%d|r%s", c, ICON_COPPER)
end

function Compat.FormatMoneyCompact(copper)
  copper = math.floor(tonumber(copper) or 0)
  if copper <= 0 then
    return "|cffa89f8f0|r" .. ICON_COPPER
  end
  local g = math.floor(copper / 10000)
  local s = math.floor((copper % 10000) / 100)
  local c = copper % 100
  if g >= 100 then
    return string.format("|cffffffff%d|r%s", g, ICON_GOLD)
  elseif g > 0 then
    return string.format("|cffffffff%d|r%s |cffffffff%d|r%s", g, ICON_GOLD, s, ICON_SILVER)
  elseif s > 0 then
    return string.format("|cffffffff%d|r%s |cffffffff%d|r%s", s, ICON_SILVER, c, ICON_COPPER)
  end
  return string.format("|cffffffff%d|r%s", c, ICON_COPPER)
end

function Compat.PlaySound(kind)
  if not (ns.db and ns.db.playSound) then return end
  if type(PlaySound) ~= "function" then return end
  local kit = SOUNDKIT
  if kind == "done" then
    pcall(PlaySound, kit and kit.IG_QUEST_LIST_COMPLETE or 878)
  elseif kind == "warn" then
    pcall(PlaySound, kit and kit.IG_QUEST_LOG_ABANDON_QUEST or 847)
  elseif kind == "open" then
    pcall(PlaySound, kit and kit.IG_BACKPACK_OPEN or 862)
  elseif kind == "close" then
    pcall(PlaySound, kit and kit.IG_BACKPACK_CLOSE or 863)
  elseif kind == "coin" then
    pcall(PlaySound, kit and kit.LOOT_WINDOW_COIN_SOUND or 120)
  elseif kind == "click" then
    pcall(PlaySound, kit and kit.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
  end
end

function Compat.ClassColorHex(classToken)
  local colors = RAID_CLASS_COLORS
  local c = colors and classToken and colors[classToken]
  if type(c) == "table" and c.r and c.g and c.b then
    return string.format("%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
  end
  return "ffffff"
end

function Compat.IconMarkup(path, size)
  size = size or 14
  local s = tostring(path)
  if s:find("Media\\Actions\\", 1, true) or s:find("Media/Actions/", 1, true) then
    return string.format("|T%s:%d:%d:0:0|t", s, size, size)
  end
  return string.format("|T%s:%d:%d:0:0:64:64:5:59:5:59|t", s, size, size)
end

------------------------------------------------------------------------
-- Character Names & Realm / Ruleset Identity (WoW Forever two-word names)
------------------------------------------------------------------------

function Compat.HasRegionalUniqueNames()
  return type(RegionalUniqueNamesEnabled) == "function" and RegionalUniqueNamesEnabled() == true
end

function Compat.NameSurnameSeparator()
  local sep = type(Constants) == "table"
    and type(Constants.CharacterNameSeparatorConsts) == "table"
    and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
  return (type(sep) == "string" and sep ~= "") and sep or " "
end

function Compat.GetRegionalRuleset()
  if type(C_GameRules) == "table" and type(C_GameRules.IsGameRuleActive) == "function"
      and type(Enum) == "table" and type(Enum.GameRule) == "table" then
    local gr = Enum.GameRule
    if gr.PvPRuleset and C_GameRules.IsGameRuleActive(gr.PvPRuleset) then return "PvP" end
    if gr.RPRuleset and C_GameRules.IsGameRuleActive(gr.RPRuleset) then return "RP" end
    if gr.HardcoreRuleset and C_GameRules.IsGameRuleActive(gr.HardcoreRuleset) then return "HC" end
  end
  return "PvE"
end

function Compat.GetPlayerName()
  local first, second
  if type(UnitName) == "function" then
    first, second = UnitName("player")
  end
  if (not Compat.IsReadable(first) or type(first) ~= "string" or first == "")
      and type(UnitFullName) == "function" then
    first, second = UnitFullName("player")
  end
  if not Compat.IsReadable(first) or type(first) ~= "string" or first == "" then
    return nil, nil
  end

  local regional = Compat.HasRegionalUniqueNames()
  if (not Compat.IsReadable(second) or type(second) ~= "string" or second == "")
      and regional and type(UnitFullName) == "function" then
    local _, s2 = UnitFullName("player")
    if Compat.IsReadable(s2) and type(s2) == "string" and s2 ~= "" then
      second = s2
    end
  end

  if Compat.IsReadable(second) and type(second) == "string" and second ~= "" then
    if regional then
      return first .. Compat.NameSurnameSeparator() .. second, first
    end
    local realm = type(GetRealmName) == "function" and GetRealmName() or nil
    local normRealm = type(GetNormalizedRealmName) == "function" and GetNormalizedRealmName() or nil
    if second ~= realm and second ~= normRealm then
      return first .. Compat.NameSurnameSeparator() .. second, first
    end
  end

  return first, first
end

------------------------------------------------------------------------
-- Native Blizzard UI Widget Helpers (Cross-Client Retail / Forever / Classic)
------------------------------------------------------------------------

function Compat.HasAtlas(atlasName)
  if type(atlasName) ~= "string" or atlasName == "" then return false end
  if type(C_Texture) == "table" and type(C_Texture.GetAtlasInfo) == "function" then
    local ok, info = pcall(C_Texture.GetAtlasInfo, atlasName)
    return ok and type(info) == "table"
  end
  return false
end

function Compat.ApplyGradient(tex, orientation, r1, g1, b1, a1, r2, g2, b2, a2)
  if type(tex) ~= "table" then return end
  tex:SetColorTexture(1, 1, 1, 1)
  if type(CreateColor) == "function" and type(tex.SetGradient) == "function" then
    local ok = pcall(tex.SetGradient, tex, orientation,
      CreateColor(r1, g1, b1, a1),
      CreateColor(r2, g2, b2, a2))
    if ok then return end
  end
  if type(tex.SetGradientAlpha) == "function" then
    local ok = pcall(tex.SetGradientAlpha, tex, orientation, r1, g1, b1, a1, r2, g2, b2, a2)
    if ok then return end
  end
  tex:SetColorTexture(r1, g1, b1, math.max(a1 or 0, a2 or 0) * 0.25)
end

-- Native Blizzard CheckButton (UICheckButtonTemplate with UI-CheckBox-* fallback).
function Compat.CreateCheckButton(parent, size)
  size = size or 24
  local ok, btn = pcall(CreateFrame, "CheckButton", nil, parent, "UICheckButtonTemplate")
  if not ok or type(btn) ~= "table" then
    btn = CreateFrame("CheckButton", nil, parent)
  end
  btn:SetSize(size, size)

  if not (type(btn.GetNormalTexture) == "function" and btn:GetNormalTexture()) then
    btn:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
  end
  if not (type(btn.GetPushedTexture) == "function" and btn:GetPushedTexture()) then
    btn:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
  end
  if not (type(btn.GetHighlightTexture) == "function" and btn:GetHighlightTexture()) then
    btn:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
  end
  if not (type(btn.GetCheckedTexture) == "function" and btn:GetCheckedTexture()) then
    btn:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
  end
  if not (type(btn.GetDisabledCheckedTexture) == "function" and btn:GetDisabledCheckedTexture()) then
    btn:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
  end

  local getters = {
    "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture",
    "GetCheckedTexture", "GetDisabledCheckedTexture",
  }
  for _, g in ipairs(getters) do
    local t = type(btn[g]) == "function" and btn[g](btn) or nil
    if type(t) == "table" and type(t.SetAllPoints) == "function" then
      t:ClearAllPoints()
      t:SetAllPoints(btn)
    end
  end
  if type(btn.text) == "table" and type(btn.text.SetText) == "function" then
    btn.text:SetText("")
  elseif type(btn.Text) == "table" and type(btn.Text.SetText) == "function" then
    btn.Text:SetText("")
  end
  return btn
end

-- Native Blizzard Left/Right arrow button with Normal, Pushed, Highlight & Disabled states.
function Compat.CreateArrowButton(parent, direction, size, onClick)
  size = size or 20
  local isLeft = (direction == "left" or direction == "prev")
  local prefix = isLeft and "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-"
    or "Interface\\Buttons\\UI-SpellbookIcon-NextPage-"
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(size, size)
  btn:SetNormalTexture(prefix .. "Up")
  btn:SetPushedTexture(prefix .. "Down")
  btn:SetDisabledTexture(prefix .. "Disabled")
  btn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  if type(btn.SetHitRectInsets) == "function" then
    btn:SetHitRectInsets(-2, -2, -2, -2)
  end
  if type(onClick) == "function" then
    btn:SetScript("OnClick", onClick)
  end
  return btn
end

-- Native Blizzard Close Button (UIPanelCloseButton with RedButton-Exit / UI-Panel-MinimizeButton fallback).
function Compat.CreateCloseButton(parent, size, onClick)
  local ok, btn = pcall(CreateFrame, "Button", nil, parent, "UIPanelCloseButton")
  if not ok or type(btn) ~= "table" then
    btn = CreateFrame("Button", nil, parent)
    if Compat.HasAtlas("RedButton-Exit") then
      local nt = btn:CreateTexture(nil, "ARTWORK")
      nt:SetAllPoints()
      nt:SetAtlas("RedButton-Exit")
      btn:SetNormalTexture(nt)
      if Compat.HasAtlas("RedButton-Exit-Pressed") then
        local pt = btn:CreateTexture(nil, "ARTWORK")
        pt:SetAllPoints()
        pt:SetAtlas("RedButton-Exit-Pressed")
        btn:SetPushedTexture(pt)
      end
      if Compat.HasAtlas("RedButton-Highlight") then
        local ht = btn:CreateTexture(nil, "HIGHLIGHT")
        ht:SetAllPoints()
        ht:SetAtlas("RedButton-Highlight")
        ht:SetBlendMode("ADD")
        btn:SetHighlightTexture(ht)
      end
    else
      btn:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
      btn:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
      btn:SetDisabledTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Disabled")
      btn:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    end
  end
  if size then btn:SetSize(size, size) end
  if type(onClick) == "function" then
    btn:SetScript("OnClick", onClick)
  end
  return btn
end

-- Native Blizzard search-clear button (common-search-clearbutton atlas with ClearBroadcastIcon fallback).
function Compat.CreateClearButton(parent, size, onClick)
  size = size or 16
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(size, size)
  local tex = btn:CreateTexture(nil, "ARTWORK")
  tex:SetAllPoints()
  if type(tex.SetAtlas) == "function" and Compat.HasAtlas("common-search-clearbutton") then
    tex:SetAtlas("common-search-clearbutton")
    tex:SetVertexColor(0.88, 0.80, 0.64, 0.85)
  else
    tex:SetTexture("Interface\\FriendsFrame\\ClearBroadcastIcon")
    tex:SetVertexColor(0.88, 0.80, 0.64, 0.85)
  end
  btn.tex = tex
  btn:SetScript("OnEnter", function() tex:SetVertexColor(1.0, 0.90, 0.50, 1.0) end)
  btn:SetScript("OnLeave", function() tex:SetVertexColor(0.88, 0.80, 0.64, 0.85) end)
  btn:SetScript("OnMouseDown", function() tex:ClearAllPoints(); tex:SetPoint("TOPLEFT", 1, -1); tex:SetPoint("BOTTOMRIGHT", 1, -1) end)
  btn:SetScript("OnMouseUp", function() tex:ClearAllPoints(); tex:SetAllPoints() end)
  if type(onClick) == "function" then
    btn:SetScript("OnClick", onClick)
  end
  return btn
end

------------------------------------------------------------------------
-- Visual themes (Settings > Theme): classic parchment, flat modern,
-- translucent and midnight. Palettes mutate the Panel/Settings COLOR
-- tables IN PLACE (same array identities), so widgets holding pbBaseBg
-- references repaint with the new values on the next Refresh. Panes are
-- registered so their flat/translucent backgrounds can be reapplied.
------------------------------------------------------------------------

Compat.THEME_ORDER = { "classic", "modern", "transparent", "midnight" }

local THEME_PALETTES = {
  classic = {
    window    = { 0.11, 0.09, 0.06, 0.96 },
    titleBg   = { 0.13, 0.09, 0.05, 0.96 },
    frameTint = nil,
    pane      = { 1.00, 0.96, 0.88 },
    paneAlpha = 1.00,
    paneBd    = nil,
    colors    = {},
  },
  modern = {
    window    = { 0.08, 0.09, 0.13, 0.96 },
    titleBg   = { 0.06, 0.08, 0.11, 0.98 },
    frameTint = { 0.62, 0.68, 0.78, 1.00 },
    pane      = { 0.10, 0.12, 0.16 },
    paneAlpha = 0.96,
    paneBd    = { 0.30, 0.37, 0.47, 0.95 },
    colors    = {
      rowBg   = { 0.13, 0.15, 0.20, 0.95 }, rowHov  = { 0.20, 0.24, 0.31, 0.98 }, rowBd   = { 0.35, 0.42, 0.52, 0.95 },
      hotBg   = { 0.16, 0.23, 0.30, 0.97 }, hotBd   = { 0.45, 0.75, 0.95, 1.00 },
      emptyBg = { 0.09, 0.11, 0.14, 0.52 }, emptyBd = { 0.30, 0.38, 0.48, 0.68 },
      slotBg  = { 0.07, 0.09, 0.12, 0.96 }, slotBd  = { 0.38, 0.48, 0.60, 0.95 },
      barBg   = { 0.07, 0.09, 0.12, 0.95 }, barBd   = { 0.32, 0.40, 0.50, 0.95 },
      insetBg = { 0.09, 0.11, 0.15, 0.96 }, insetBd = { 0.35, 0.42, 0.52, 0.95 },
      pillBg  = { 0.05, 0.07, 0.09, 0.96 }, pillBd  = { 0.40, 0.50, 0.63, 0.95 },
      paperBg = { 0.06, 0.08, 0.11, 0.88 }, paperBd = { 0.34, 0.42, 0.52, 0.85 },
      popBg   = { 0.07, 0.09, 0.13, 0.98 }, popBd   = { 0.45, 0.75, 0.95, 1.00 },
      inkRule = { 0.45, 0.55, 0.68, 0.55 },
    },
  },
  transparent = {
    window    = { 0.04, 0.05, 0.06, 0.34 },
    titleBg   = { 0.04, 0.05, 0.07, 0.68 },
    frameTint = { 0.74, 0.80, 0.90, 0.92 },
    pane      = { 0.05, 0.06, 0.08 },
    paneAlpha = 0.36,
    paneBd    = { 0.54, 0.62, 0.74, 0.72 },
    colors    = {
      rowBg   = { 0.07, 0.08, 0.11, 0.56 }, rowHov  = { 0.14, 0.17, 0.22, 0.72 }, rowBd   = { 0.48, 0.54, 0.64, 0.78 },
      hotBg   = { 0.11, 0.19, 0.26, 0.68 }, hotBd   = { 0.55, 0.80, 0.98, 0.95 },
      emptyBg = { 0.05, 0.07, 0.09, 0.28 }, emptyBd = { 0.42, 0.49, 0.59, 0.55 },
      slotBg  = { 0.05, 0.06, 0.08, 0.60 }, slotBd  = { 0.46, 0.55, 0.66, 0.82 },
      barBg   = { 0.05, 0.06, 0.08, 0.54 }, barBd   = { 0.41, 0.48, 0.58, 0.75 },
      insetBg = { 0.05, 0.07, 0.09, 0.60 }, insetBd = { 0.44, 0.51, 0.61, 0.80 },
      pillBg  = { 0.04, 0.05, 0.07, 0.72 }, pillBd  = { 0.50, 0.58, 0.70, 0.85 },
      paperBg = { 0.05, 0.06, 0.08, 0.66 }, paperBd = { 0.45, 0.53, 0.64, 0.78 },
      popBg   = { 0.06, 0.08, 0.11, 0.97 }, popBd   = { 0.55, 0.80, 0.98, 0.95 },
      inkRule = { 0.58, 0.67, 0.80, 0.52 },
    },
  },
  midnight = {
    window    = { 0.05, 0.05, 0.12, 0.96 },
    titleBg   = { 0.07, 0.05, 0.16, 0.98 },
    frameTint = { 0.62, 0.54, 0.84, 1.00 },
    pane      = { 0.07, 0.06, 0.15 },
    paneAlpha = 0.96,
    paneBd    = { 0.36, 0.30, 0.54, 0.95 },
    colors    = {
      rowBg   = { 0.11, 0.10, 0.20, 0.95 }, rowHov  = { 0.18, 0.16, 0.32, 0.98 }, rowBd   = { 0.42, 0.36, 0.62, 0.95 },
      hotBg   = { 0.20, 0.16, 0.34, 0.97 }, hotBd   = { 0.72, 0.58, 1.00, 1.00 },
      emptyBg = { 0.08, 0.07, 0.15, 0.52 }, emptyBd = { 0.34, 0.28, 0.54, 0.65 },
      slotBg  = { 0.06, 0.05, 0.12, 0.96 }, slotBd  = { 0.46, 0.38, 0.68, 0.95 },
      barBg   = { 0.06, 0.05, 0.13, 0.95 }, barBd   = { 0.38, 0.32, 0.58, 0.95 },
      insetBg = { 0.09, 0.08, 0.18, 0.96 }, insetBd = { 0.42, 0.36, 0.62, 0.95 },
      pillBg  = { 0.05, 0.04, 0.10, 0.96 }, pillBd  = { 0.49, 0.42, 0.73, 0.95 },
      paperBg = { 0.06, 0.05, 0.13, 0.88 }, paperBd = { 0.41, 0.35, 0.60, 0.85 },
      popBg   = { 0.07, 0.06, 0.16, 0.98 }, popBd   = { 0.72, 0.58, 1.00, 1.00 },
      inkRule = { 0.53, 0.45, 0.78, 0.58 },
    },
  },
}

local CLASSIC_COLOR_DEFAULTS = {
  rowBg   = { 0.19, 0.14, 0.09, 0.96 }, rowHov  = { 0.31, 0.23, 0.10, 0.98 }, rowBd   = { 0.42, 0.32, 0.18, 1.00 },
  hotBg   = { 0.31, 0.18, 0.07, 0.96 }, hotBd   = { 0.90, 0.56, 0.14, 1.00 },
  emptyBg = { 0.14, 0.10, 0.06, 0.55 }, emptyBd = { 0.30, 0.22, 0.12, 0.65 },
  slotBg  = { 0.09, 0.07, 0.04, 0.96 }, slotBd  = { 0.52, 0.41, 0.24, 1.00 },
  barBg   = { 0.07, 0.05, 0.04, 0.94 }, barBd   = { 0.36, 0.28, 0.18, 0.95 },
  insetBg = { 0.11, 0.08, 0.05, 0.95 }, insetBd = { 0.42, 0.32, 0.18, 1.00 },
  pillBg  = { 0.09, 0.07, 0.05, 0.98 }, pillBd  = { 0.55, 0.43, 0.24, 1.00 },
  paperBg = { 0.95, 0.89, 0.74, 0.55 }, paperBd = { 0.32, 0.21, 0.09, 0.72 },
  popBg   = { 0.09, 0.07, 0.05, 0.98 }, popBd   = { 0.86, 0.68, 0.28, 1.00 },
  inkRule = { 0.24, 0.15, 0.05, 0.60 },
}

local ALPHA_FLOORS = {
  rowBg   = 0.14,
  rowHov  = 0.28,
  hotBg   = 0.24,
  emptyBg = 0.08,
  slotBg  = 0.14,
  barBg   = 0.16,
  insetBg = 0.18,
  pillBg  = 0.45,
  paperBg = 0.35,
}

local NINESLICE_BORDER_KEYS = {
  "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
  "TopEdge", "BottomEdge", "LeftEdge", "RightEdge",
}

local LEGACY_BORDER_KEYS = {
  "TopLeftCorner", "TopRightCorner", "TopBorder",
  "BotLeftCorner", "BotRightCorner", "BottomBorder",
  "LeftBorder", "RightBorder",
  "BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder",
}

local COLOR_SNAPSHOTS = {}
Compat._themePanes = Compat._themePanes or {}
Compat._themeWindows = Compat._themeWindows or {}
Compat._themeBackdrops = Compat._themeBackdrops or {}
Compat._themeRules = Compat._themeRules or {}
Compat._themeCallbacks = Compat._themeCallbacks or {}
Compat._themeCallbackSet = Compat._themeCallbackSet or {}

local function setSolidColor(tex, r, g, b, a)
  if type(tex) ~= "table" then return end
  if type(tex.SetColorTexture) == "function" then
    tex:SetColorTexture(r, g, b, a)
  elseif type(tex.SetTexture) == "function" then
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    if type(tex.SetVertexColor) == "function" then
      tex:SetVertexColor(r, g, b, a)
    end
  end
end

local function disablePixelSnap(tex)
  if type(tex) ~= "table" then return end
  if type(tex.SetSnapToPixelGrid) == "function" then pcall(tex.SetSnapToPixelGrid, tex, false) end
  if type(tex.SetTexelSnappingBias) == "function" then pcall(tex.SetTexelSnappingBias, tex, 0) end
end
Compat.DisablePixelSnap = disablePixelSnap

function Compat.SetShadow(fs)
  if type(fs) == "table" and type(fs.SetShadowOffset) == "function" then
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.95)
  end
  return fs
end

function Compat.CreateSection(parent, text, ruleColor)
  local row = CreateFrame("Frame", nil, parent)
  row:SetHeight(15)
  row.label = ns.Fonts:Ink(row, "OVERLAY", "NormalSmall")
  row.label:SetPoint("LEFT", 0, 0)
  row.label:SetText(text)
  row.rule = row:CreateTexture(nil, "ARTWORK")
  local rc = ruleColor or Compat.GetThemeColor("inkRule")
  if type(rc) == "table" then
    row.rule:SetColorTexture(rc[1], rc[2], rc[3], rc[4] or 0.6)
  end
  if Compat.RegisterThemedRule then Compat.RegisterThemedRule(row.rule) end
  row.rule:SetHeight(1)
  row.rule:SetPoint("LEFT", row.label, "RIGHT", 6, 0)
  row.rule:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  return row
end

function Compat.CreateWoWButton(parent, width, height, text, onClick)
  local ok, btn = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
  if not ok or type(btn) ~= "table" then btn = CreateFrame("Button", nil, parent) end
  btn:SetSize(width, height)
  if type(btn.SetText) == "function" then btn:SetText(text or "") end
  ns.Fonts:Button(btn, height <= 22)
  btn:SetScript("OnClick", onClick)
  btn:HookScript("OnMouseDown", function()
    Compat.NotifyInputActivity(false)
  end)
  return btn
end

function Compat.ApplyBoxBackdrop(frame, bgKey, bdKey, colors, edgeSize, opts)
  if type(frame) ~= "table" or type(frame.SetBackdrop) ~= "function" then return end
  frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = edgeSize or 1 })
  local bg = (type(colors) == "table" and bgKey and colors[bgKey]) or (bgKey and Compat.GetThemeColor(bgKey))
  local bd = (type(colors) == "table" and bdKey and colors[bdKey]) or (bdKey and Compat.GetThemeColor(bdKey))
  if type(bg) == "table" then frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1) end
  if type(bd) == "table" then frame:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1) end
  if Compat.RegisterThemedBackdrop then
    Compat.RegisterThemedBackdrop(frame, bgKey, bdKey, opts)
  end
end

local function isTextureObject(obj)
  return type(obj) == "table" and type(obj.IsObjectType) == "function" and obj:IsObjectType("Texture")
end

local function isOppositeCornerAnchored(tex)
  if type(tex) ~= "table" or type(tex.GetNumPoints) ~= "function" or type(tex.GetPoint) ~= "function" then
    return false
  end
  local hasTL, hasBR = false, false
  for i = 1, tex:GetNumPoints() or 0 do
    local p = tex:GetPoint(i)
    if p == "TOPLEFT" then hasTL = true
    elseif p == "BOTTOMRIGHT" then hasBR = true end
  end
  return hasTL and hasBR
end

local function ensureColorSnapshot(tbl)
  local orig = COLOR_SNAPSHOTS[tbl]
  if orig then return orig end
  orig = {}
  for k, def in pairs(CLASSIC_COLOR_DEFAULTS) do
    local cur = tbl[k]
    if type(cur) == "table" then
      orig[k] = { cur[1] or def[1], cur[2] or def[2], cur[3] or def[3], cur[4] ~= nil and cur[4] or def[4] }
    else
      local copy = { def[1], def[2], def[3], def[4] }
      tbl[k] = copy
      orig[k] = { def[1], def[2], def[3], def[4] }
    end
  end
  for k, v in pairs(tbl) do
    if not orig[k] and type(v) == "table" then
      orig[k] = { v[1], v[2], v[3], v[4] }
    end
  end
  COLOR_SNAPSHOTS[tbl] = orig
  return orig
end

function Compat.GetTheme()
  local t = ns.db and ns.db.theme
  for _, name in ipairs(Compat.THEME_ORDER) do
    if t == name then return t end
  end
  return "classic"
end

function Compat.IsDarkTheme(theme)
  return (theme or Compat.GetTheme()) ~= "classic"
end

function Compat.GetPanelAlpha()
  local raw = ns.db and ns.db.panelAlpha
  if raw == nil then return 0.94 end
  return math.max(0.15, math.min(1.0, (tonumber(raw) or 94) / 100))
end

local function computeThemeColor(key, theme, ua)
  local pal = THEME_PALETTES[theme] or THEME_PALETTES.classic
  local base = (theme == "classic") and CLASSIC_COLOR_DEFAULTS[key] or (pal.colors[key] or CLASSIC_COLOR_DEFAULTS[key])
  if type(base) ~= "table" then return nil end
  local a = base[4] ~= nil and base[4] or 1.0
  local floor = ALPHA_FLOORS[key]
  if floor ~= nil then
    a = math.max(floor, a * ua)
  end
  return { base[1], base[2], base[3], a }
end

function Compat.GetThemeColor(key, theme)
  local activeTheme = Compat.GetTheme()
  if not theme or theme == activeTheme then
    local pCol = ns.Panel and type(ns.Panel.COLOR) == "table" and ns.Panel.COLOR[key] or nil
    if type(pCol) == "table" then return pCol end
    local sCol = ns.Settings and type(ns.Settings.COLOR) == "table" and ns.Settings.COLOR[key] or nil
    if type(sCol) == "table" then return sCol end
  end
  return computeThemeColor(key, theme or activeTheme, Compat.GetPanelAlpha())
end

local function applyBackdropEntry(frame, entry)
  if type(frame) ~= "table" or type(entry) ~= "table" then return end
  local opts = entry.opts
  local onlyBg = opts and opts.onlyBg
  local onlyBd = opts and opts.onlyBd
  if not onlyBd and type(frame.SetBackdropColor) == "function" then
    local c = (opts and opts.bgField and type(frame[opts.bgField]) == "table" and frame[opts.bgField])
      or (entry.bg and Compat.GetThemeColor(entry.bg))
    if type(c) == "table" then
      local a = (c[4] ~= nil and c[4] or 1.0) * ((opts and opts.bgAlphaMult) or 1.0)
      frame:SetBackdropColor(c[1], c[2], c[3], a)
    end
  end
  if not onlyBg and type(frame.SetBackdropBorderColor) == "function" then
    local c = (opts and opts.bdField and type(frame[opts.bdField]) == "table" and frame[opts.bdField])
      or (entry.bd and Compat.GetThemeColor(entry.bd))
    if type(c) == "table" then
      local a = (c[4] ~= nil and c[4] or 1.0) * ((opts and opts.bdAlphaMult) or 1.0)
      frame:SetBackdropBorderColor(c[1], c[2], c[3], a)
    end
  end
end

function Compat.RegisterThemedBackdrop(frame, bgKey, bdKey, opts)
  if type(frame) ~= "table" then return end
  local entry = { bg = bgKey, bd = bdKey, opts = opts }
  Compat._themeBackdrops[frame] = entry
  applyBackdropEntry(frame, entry)
end

function Compat.RegisterThemedRule(tex, alphaMult)
  if type(tex) ~= "table" then return end
  local mult = tonumber(alphaMult) or 1.0
  Compat._themeRules[tex] = mult
  local c = Compat.GetThemeColor("inkRule")
  if type(c) == "table" then
    setSolidColor(tex, c[1], c[2], c[3], (c[4] or 0.5) * mult)
  end
end

function Compat.RegisterThemedCallback(fn)
  if type(fn) ~= "function" then return end
  if not Compat._themeCallbackSet[fn] then
    Compat._themeCallbackSet[fn] = true
    Compat._themeCallbacks[#Compat._themeCallbacks + 1] = fn
  end
  pcall(fn, Compat.GetTheme(), Compat.GetPanelAlpha())
end

function Compat.RegisterThemedWindow(frame)
  if type(frame) ~= "table" then return end
  Compat._themeWindows[frame] = true
  Compat.ApplyWindowTheme(frame)
end

local function ensurePaneBorder(pane)
  local bd = pane.themeBorder
  if type(bd) == "table" then return bd end
  local top = pane:CreateTexture(nil, "BORDER", nil, 1)
  top:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  disablePixelSnap(top)

  local bot = pane:CreateTexture(nil, "BORDER", nil, 1)
  bot:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  disablePixelSnap(bot)

  local left = pane:CreateTexture(nil, "BORDER", nil, 1)
  left:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, -1)
  left:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 0, 1)
  left:SetWidth(1)
  disablePixelSnap(left)

  local right = pane:CreateTexture(nil, "BORDER", nil, 1)
  right:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, -1)
  right:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 1)
  right:SetWidth(1)
  disablePixelSnap(right)

  bd = { top, bot, left, right }
  pane.themeBorder = bd
  return bd
end

function Compat.ApplyPaneTheme(pane, theme)
  if type(pane) ~= "table" or type(pane.parchment) ~= "table" then return end
  theme = theme or Compat.GetTheme()
  local pal = THEME_PALETTES[theme] or THEME_PALETTES.classic
  local ua = Compat.GetPanelAlpha()
  local vigs = { pane.vigTop, pane.vigBot, pane.vigLeft, pane.vigRight }
  local nsFrame = type(pane.NineSlice) == "table" and pane.NineSlice or nil

  -- Always keep InsetFrameTemplate's dark rock fill hidden.
  if type(pane.Bg) == "table" and type(pane.Bg.Hide) == "function" then pane.Bg:Hide() end
  if nsFrame and type(nsFrame.Center) == "table" and type(nsFrame.Center.Hide) == "function" then
    nsFrame.Center:Hide()
  end

  if theme == "classic" then
    if type(pane.themeBg) == "table" and type(pane.themeBg.Hide) == "function" then pane.themeBg:Hide() end
    if type(pane.themeBorder) == "table" then
      for _, edge in ipairs(pane.themeBorder) do
        if type(edge.Hide) == "function" then edge:Hide() end
      end
    end
    if nsFrame and type(nsFrame.Show) == "function" then
      nsFrame:Show()
      if type(nsFrame.Center) == "table" and type(nsFrame.Center.Hide) == "function" then
        nsFrame.Center:Hide()
      end
    end
    if type(pane._tplRegions) == "table" then
      for _, entry in ipairs(pane._tplRegions) do
        if entry.origShown and type(entry.tex.Show) == "function" then
          entry.tex:Show()
        elseif type(entry.tex.Hide) == "function" then
          entry.tex:Hide()
        end
      end
    end
    if pane._hasFallbackBackdrop and type(pane.SetBackdropBorderColor) == "function" then
      pane:SetBackdropBorderColor(0.55, 0.44, 0.28, 1.0)
    end
    pane.parchment:Show()
    pane.parchment:SetVertexColor(1.00, 0.96, 0.88, ua)
    if type(pane.parchment.SetAlpha) == "function" then pane.parchment:SetAlpha(ua) end
    if type(pane.grain) == "table" then
      if type(pane.grain.Show) == "function" then pane.grain:Show() end
      if type(pane.grain.SetVertexColor) == "function" then
        pane.grain:SetVertexColor(1.00, 0.94, 0.80, 0.14 * ua)
      end
    end
    for _, v in ipairs(vigs) do
      if type(v) == "table" then
        if type(v.Show) == "function" then v:Show() end
        if type(v.SetAlpha) == "function" then v:SetAlpha(ua) end
      end
    end
  else
    pane.parchment:Hide()
    if type(pane.grain) == "table" and type(pane.grain.Hide) == "function" then pane.grain:Hide() end
    for _, v in ipairs(vigs) do
      if type(v) == "table" and type(v.Hide) == "function" then v:Hide() end
    end
    if nsFrame and type(nsFrame.Hide) == "function" then nsFrame:Hide() end
    if type(pane._tplRegions) == "table" then
      for _, entry in ipairs(pane._tplRegions) do
        if type(entry.tex.Hide) == "function" then entry.tex:Hide() end
      end
    end
    if pane._hasFallbackBackdrop and type(pane.SetBackdropBorderColor) == "function" then
      pane:SetBackdropBorderColor(0, 0, 0, 0)
    end

    local bg = pane.themeBg
    if type(bg) ~= "table" then
      bg = pane:CreateTexture(nil, "BACKGROUND", nil, 1)
      bg:SetPoint("TOPLEFT", pane, "TOPLEFT", 1, -1)
      bg:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -1, 1)
      pane.themeBg = bg
    end
    setSolidColor(bg, pal.pane[1], pal.pane[2], pal.pane[3], (pal.paneAlpha or 0.96) * ua)
    bg:Show()

    local bd = ensurePaneBorder(pane)
    local bc = pal.paneBd or { 0.35, 0.42, 0.52, 0.9 }
    for _, edge in ipairs(bd) do
      setSolidColor(edge, bc[1], bc[2], bc[3], bc[4])
      edge:Show()
    end
  end
end

-- Snapshot ONLY the direct template chrome of a top-level ButtonFrameTemplate
-- window (never BFS into child frames, and never hide frame.NineSlice itself,
-- because ButtonFrameTemplate.NineSlice carries the 8 outer border/corner
-- slices without a Center texture on modern/Forever clients).
local function snapshotWindowChrome(frame)
  local chrome = frame._themeChrome
  if type(chrome) == "table" then return chrome end

  local fname = type(frame.GetName) == "function" and frame:GetName() or nil
  local function named(key)
    local v = frame[key]
    if type(v) == "table" then return v end
    if type(fname) == "string" and fname ~= "" and type(_G[fname .. key]) == "table" then
      return _G[fname .. key]
    end
    return nil
  end

  local seenBg, seenBorder = {}, {}
  local borders, centers = {}, {}

  local function isShown(obj)
    if type(obj) ~= "table" then return false end
    if type(obj.IsShown) ~= "function" then return true end
    return not not obj:IsShown()
  end

  local bg = named("Bg") or named("Background")
  local topTile = named("TopTileStreaks")
  local titleBg = named("TitleBg")
  if bg then seenBg[bg] = true end
  if topTile then seenBg[topTile] = true end
  if titleBg then seenBg[titleBg] = true end

  local nsFrame = type(frame.NineSlice) == "table" and frame.NineSlice or nil
  if nsFrame then
    for _, key in ipairs(NINESLICE_BORDER_KEYS) do
      local t = nsFrame[key]
      if type(t) == "table" and not seenBorder[t] then
        seenBorder[t] = true
        borders[#borders + 1] = t
      end
    end
    if type(nsFrame.Center) == "table" and not seenBg[nsFrame.Center] then
      seenBg[nsFrame.Center] = true
      centers[#centers + 1] = { tex = nsFrame.Center, origShown = isShown(nsFrame.Center) }
    end
    if type(nsFrame.Bg) == "table" and not seenBg[nsFrame.Bg] then
      seenBg[nsFrame.Bg] = true
      centers[#centers + 1] = { tex = nsFrame.Bg, origShown = isShown(nsFrame.Bg) }
    end
    if type(nsFrame.GetRegions) == "function" then
      for _, r in ipairs({ nsFrame:GetRegions() }) do
        if isTextureObject(r) and not seenBorder[r] and not seenBg[r] then
          local rn = type(r.GetName) == "function" and r:GetName() or ""
          local layer = type(r.GetDrawLayer) == "function" and select(1, r:GetDrawLayer()) or nil
          if type(rn) == "string" and rn:find("Center", 1, true) then
            seenBg[r] = true
            centers[#centers + 1] = { tex = r, origShown = isShown(r) }
          elseif layer == "BACKGROUND" and isOppositeCornerAnchored(r) then
            seenBg[r] = true
            centers[#centers + 1] = { tex = r, origShown = isShown(r) }
          elseif layer ~= "BACKGROUND" then
            seenBorder[r] = true
            borders[#borders + 1] = r
          end
        end
      end
    end
  end

  for _, key in ipairs(LEGACY_BORDER_KEYS) do
    local t = named(key)
    if type(t) == "table" and not seenBorder[t] and not seenBg[t] then
      seenBorder[t] = true
      borders[#borders + 1] = t
    end
  end

  if type(frame.GetRegions) == "function" then
    for _, r in ipairs({ frame:GetRegions() }) do
      if isTextureObject(r) and not seenBg[r] and not seenBorder[r]
          and r ~= frame.themeWindowBg and r ~= frame.themeTitleBg then
        local layer = type(r.GetDrawLayer) == "function" and select(1, r:GetDrawLayer()) or nil
        if layer == "BACKGROUND" then
          local rn = type(r.GetName) == "function" and r:GetName() or ""
          local skip = type(rn) == "string" and (
            rn:find("Portrait", 1, true) or rn:find("Close", 1, true)
            or rn:find("Border", 1, true) or rn:find("Corner", 1, true)
            or rn:find("Edge", 1, true) or rn:find("Icon", 1, true)
            or rn:find("Highlight", 1, true) or rn:find("Shadow", 1, true)
            or rn:find("Glow", 1, true)
          )
          if not skip then
            local bgMatch = type(rn) == "string" and (
              rn:find("Bg", 1, true) or rn:find("Background", 1, true)
              or rn:find("Center", 1, true) or rn:find("Tile", 1, true)
              or rn:find("Streak", 1, true)
            )
            if bgMatch or isOppositeCornerAnchored(r) then
              seenBg[r] = true
              centers[#centers + 1] = { tex = r, origShown = isShown(r) }
            end
          end
        end
      end
    end
  end

  chrome = {
    bg = bg,
    bgShown = isShown(bg),
    topTile = topTile,
    topTileShown = isShown(topTile),
    titleBg = titleBg,
    titleBgShown = isShown(titleBg),
    nsFrame = nsFrame,
    centers = centers,
    borders = borders,
    hasTemplateChrome = (bg ~= nil) or (topTile ~= nil) or (titleBg ~= nil) or (nsFrame ~= nil) or (#borders > 0),
  }
  frame._themeChrome = chrome
  return chrome
end

function Compat.ApplyWindowTheme(frame, theme)
  if type(frame) ~= "table" then return end
  theme = theme or Compat.GetTheme()
  local pal = THEME_PALETTES[theme] or THEME_PALETTES.classic
  local ua = Compat.GetPanelAlpha()
  local chrome = snapshotWindowChrome(frame)

  if not chrome.hasTemplateChrome and type(frame.SetBackdropColor) == "function" and type(frame.GetBackdrop) == "function" then
    local ok, bd = pcall(frame.GetBackdrop, frame)
    if ok and type(bd) == "table" then
      local w = pal.window or { 0.11, 0.09, 0.06, 0.96 }
      frame:SetBackdropColor(w[1], w[2], w[3], w[4] * ua)
      if type(frame.SetBackdropBorderColor) == "function" then
        if pal.frameTint then
          frame:SetBackdropBorderColor(pal.frameTint[1], pal.frameTint[2], pal.frameTint[3], pal.frameTint[4])
        else
          frame:SetBackdropBorderColor(0.60, 0.48, 0.28, 1.0)
        end
      end
      return
    end
  end

  if chrome.nsFrame and type(chrome.nsFrame.Show) == "function" then
    chrome.nsFrame:Show()
  end

  if theme == "classic" then
    if type(frame.themeWindowBg) == "table" and type(frame.themeWindowBg.Hide) == "function" then
      frame.themeWindowBg:Hide()
    end
    if type(frame.themeTitleBg) == "table" and type(frame.themeTitleBg.Hide) == "function" then
      frame.themeTitleBg:Hide()
    end
    if chrome.bg and chrome.bgShown then
      chrome.bg:Show()
      if type(chrome.bg.SetAlpha) == "function" then chrome.bg:SetAlpha(ua) end
    end
    if chrome.topTile and chrome.topTileShown then
      chrome.topTile:Show()
      if type(chrome.topTile.SetAlpha) == "function" then chrome.topTile:SetAlpha(ua) end
    end
    if chrome.titleBg and chrome.titleBgShown then
      chrome.titleBg:Show()
      if type(chrome.titleBg.SetAlpha) == "function" then chrome.titleBg:SetAlpha(math.max(0.55, ua)) end
    end
    for _, entry in ipairs(chrome.centers) do
      if entry.origShown and type(entry.tex.Show) == "function" then
        entry.tex:Show()
        if type(entry.tex.SetAlpha) == "function" then entry.tex:SetAlpha(ua) end
      elseif type(entry.tex.Hide) == "function" then
        entry.tex:Hide()
      end
    end
    for _, btex in ipairs(chrome.borders) do
      if type(btex.SetDesaturated) == "function" then pcall(btex.SetDesaturated, btex, false) end
      if type(btex.SetVertexColor) == "function" then btex:SetVertexColor(1, 1, 1, 1) end
    end
  else
    if chrome.bg and type(chrome.bg.Hide) == "function" then chrome.bg:Hide() end
    if chrome.topTile and type(chrome.topTile.Hide) == "function" then chrome.topTile:Hide() end
    if chrome.titleBg and type(chrome.titleBg.Hide) == "function" then chrome.titleBg:Hide() end
    for _, entry in ipairs(chrome.centers) do
      if type(entry.tex.Hide) == "function" then entry.tex:Hide() end
    end

    local wbg = frame.themeWindowBg
    if type(wbg) ~= "table" then
      wbg = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
      wbg:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -21)
      wbg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
      frame.themeWindowBg = wbg
    end
    local wc = pal.window or { 0.08, 0.09, 0.13, 0.96 }
    setSolidColor(wbg, wc[1], wc[2], wc[3], wc[4] * ua)
    wbg:Show()

    local tbg = frame.themeTitleBg
    if type(tbg) ~= "table" then
      tbg = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
      tbg:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
      tbg:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
      tbg:SetHeight(20)
      frame.themeTitleBg = tbg
    end
    local tc = pal.titleBg or { 0.06, 0.08, 0.11, 0.98 }
    setSolidColor(tbg, tc[1], tc[2], tc[3], math.max(0.28, tc[4] * ua))
    tbg:Show()

    local tint = pal.frameTint
    for _, btex in ipairs(chrome.borders) do
      if type(btex.SetDesaturated) == "function" then pcall(btex.SetDesaturated, btex, true) end
      if tint and type(btex.SetVertexColor) == "function" then
        btex:SetVertexColor(tint[1], tint[2], tint[3], tint[4])
      end
    end
  end
end

function Compat.ApplyTheme()
  local theme = Compat.GetTheme()
  local pal = THEME_PALETTES[theme] or THEME_PALETTES.classic
  local ua = Compat.GetPanelAlpha()

  local targets = {}
  if ns.Panel and type(ns.Panel.COLOR) == "table" then targets[#targets + 1] = ns.Panel.COLOR end
  if ns.Settings and type(ns.Settings.COLOR) == "table" then targets[#targets + 1] = ns.Settings.COLOR end
  for _, tbl in ipairs(targets) do
    local orig = ensureColorSnapshot(tbl)
    local src = (theme == "classic") and orig or pal.colors
    for k, vals in pairs(src) do
      local cur = tbl[k]
      if type(cur) ~= "table" and type(vals) == "table" then
        cur = {}
        tbl[k] = cur
      end
      if type(cur) == "table" and type(vals) == "table" then
        cur[1] = vals[1]
        cur[2] = vals[2]
        cur[3] = vals[3]
        local a = vals[4] ~= nil and vals[4] or 1.0
        local floor = ALPHA_FLOORS[k]
        if floor ~= nil then
          a = math.max(floor, a * ua)
        end
        cur[4] = a
      end
    end
  end

  if ns.Fonts and ns.Fonts.ApplyInkTheme then ns.Fonts:ApplyInkTheme() end

  for frame in pairs(Compat._themeWindows) do
    Compat.ApplyWindowTheme(frame, theme)
  end
  for pane in pairs(Compat._themePanes) do
    Compat.ApplyPaneTheme(pane, theme)
  end
  local ruleCol = Compat.GetThemeColor("inkRule")
  if type(ruleCol) == "table" then
    for tex, mult in pairs(Compat._themeRules) do
      setSolidColor(tex, ruleCol[1], ruleCol[2], ruleCol[3], (ruleCol[4] or 0.5) * mult)
    end
  end
  for frame, entry in pairs(Compat._themeBackdrops) do
    applyBackdropEntry(frame, entry)
  end
  for _, fn in ipairs(Compat._themeCallbacks) do
    pcall(fn, theme, ua)
  end
end

-- Native Blizzard Inset / NineSlice parchment panel with aspect-preserving stationery texture
-- (no torn borders or stretching) and soft inner edge shadow vignettes.
function Compat.CreateParchmentPane(parent)
  local pane = nil
  local hasInsetChrome = false

  local okInset, f = pcall(CreateFrame, "Frame", nil, parent, "InsetFrameTemplate")
  if okInset and type(f) == "table" then
    pane = f
    hasInsetChrome = true
  else
    pane = CreateFrame("Frame", nil, parent)
    if type(NineSliceUtil) == "table" and type(NineSliceUtil.ApplyLayoutByName) == "function" then
      local okNS = pcall(NineSliceUtil.ApplyLayoutByName, pane, "InsetFrameTemplate")
      if okNS then hasInsetChrome = true end
    end
  end

  if not hasInsetChrome then
    local okBd, fb = pcall(CreateFrame, "Frame", nil, parent, "BackdropTemplate")
    if okBd and type(fb) == "table" then
      pane = fb
      if type(pane.SetBackdrop) == "function" then
        pane:SetBackdrop({
          edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
          edgeSize = 12,
          insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        pane:SetBackdropBorderColor(0.55, 0.44, 0.28, 1.0)
        pane._hasFallbackBackdrop = true
      end
    end
  end

  -- Hide InsetFrameTemplate's default dark rock fill so warm parchment shows cleanly.
  if type(pane.Bg) == "table" and type(pane.Bg.Hide) == "function" then
    pane.Bg:Hide()
  end

  -- Snapshot initial direct template textures before attaching parchment/vignettes
  -- so non-classic themes can cleanly hide legacy inset borders and Classic restores them.
  local tplRegions = {}
  if type(pane.GetRegions) == "function" then
    for _, r in ipairs({ pane:GetRegions() }) do
      if isTextureObject(r) and r ~= pane.Bg then
        local shown = (type(r.IsShown) ~= "function") and true or (not not r:IsShown())
        tplRegions[#tplRegions + 1] = { tex = r, origShown = shown }
      end
    end
  end
  pane._tplRegions = tplRegions

  local inset = 3
  local bg = pane:CreateTexture(nil, "BACKGROUND", nil, 1)
  bg:SetPoint("TOPLEFT", pane, "TOPLEFT", inset, -inset)
  bg:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -inset, inset)
  local atlasInfo = type(C_Texture) == "table" and type(C_Texture.GetAtlasInfo) == "function"
    and C_Texture.GetAtlasInfo("QuestBG-Parchment") or nil
  if atlasInfo and type(bg.SetAtlas) == "function" and pcall(bg.SetAtlas, bg, "QuestBG-Parchment") then
    local l = tonumber(atlasInfo.leftTexCoord) or 0
    local r = tonumber(atlasInfo.rightTexCoord) or 1
    local t = tonumber(atlasInfo.topTexCoord) or 0
    local b = tonumber(atlasInfo.bottomTexCoord) or 1
    local du, dv = r - l, b - t
    if type(bg.SetHorizTile) == "function" then bg:SetHorizTile(false) end
    if type(bg.SetVertTile) == "function" then bg:SetVertTile(false) end
    bg:SetTexCoord(l + du * 0.10, r - du * 0.12, t + dv * 0.09, b - dv * 0.09)
  else
    bg:SetTexture("Interface\\QuestFrame\\QuestBG")
    bg:SetTexCoord(0.08, 0.56, 0.08, 0.66)
  end
  bg:SetVertexColor(1.00, 0.96, 0.88, 1.0)
  pane.parchment = bg

  -- 1:1 native-pixel tiled fine grain overlay
  local grain = pane:CreateTexture(nil, "BACKGROUND", nil, 2)
  grain:SetPoint("TOPLEFT", pane, "TOPLEFT", inset, -inset)
  grain:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -inset, inset)
  grain:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble", "REPEAT", "REPEAT")
  if type(grain.SetHorizTile) == "function" then grain:SetHorizTile(true) end
  if type(grain.SetVertTile) == "function" then grain:SetVertTile(true) end
  grain:SetVertexColor(1.00, 0.94, 0.80, 0.14)
  pane.grain = grain

  -- Soft inner shadow vignettes around parchment perimeter
  local vigTop = pane:CreateTexture(nil, "BACKGROUND", nil, 3)
  vigTop:SetPoint("TOPLEFT", pane, "TOPLEFT", inset, -inset)
  vigTop:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -inset, -inset)
  vigTop:SetHeight(10)
  Compat.ApplyGradient(vigTop, "VERTICAL", 0.11, 0.06, 0.02, 0.0, 0.11, 0.06, 0.02, 0.18)

  local vigBot = pane:CreateTexture(nil, "BACKGROUND", nil, 3)
  vigBot:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", inset, inset)
  vigBot:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -inset, inset)
  vigBot:SetHeight(10)
  Compat.ApplyGradient(vigBot, "VERTICAL", 0.11, 0.06, 0.02, 0.18, 0.11, 0.06, 0.02, 0.0)

  local vigLeft = pane:CreateTexture(nil, "BACKGROUND", nil, 3)
  vigLeft:SetPoint("TOPLEFT", pane, "TOPLEFT", inset, -inset)
  vigLeft:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", inset, inset)
  vigLeft:SetWidth(8)
  Compat.ApplyGradient(vigLeft, "HORIZONTAL", 0.11, 0.06, 0.02, 0.14, 0.11, 0.06, 0.02, 0.0)

  local vigRight = pane:CreateTexture(nil, "BACKGROUND", nil, 3)
  vigRight:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -inset, -inset)
  vigRight:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -inset, inset)
  vigRight:SetWidth(8)
  Compat.ApplyGradient(vigRight, "HORIZONTAL", 0.11, 0.06, 0.02, 0.0, 0.11, 0.06, 0.02, 0.14)

  pane.vigTop = vigTop
  pane.vigBot = vigBot
  pane.vigLeft = vigLeft
  pane.vigRight = vigRight

  Compat._themePanes[pane] = true
  Compat.ApplyPaneTheme(pane)

  return pane
end

function Compat.ClampFrameToViewport(f, leftMargin, rightMargin, topMargin, bottomMargin)
  if type(f) ~= "table" or type(f.GetLeft) ~= "function" then return end
  if type(UIParent) ~= "table" or type(UIParent.GetWidth) ~= "function" then return end
  local scale = (type(f.GetScale) == "function" and f:GetScale()) or 1
  if scale <= 0 then scale = 1 end
  local sw = (UIParent:GetWidth() or 1366) / scale
  local sh = (UIParent:GetHeight() or 768) / scale
  local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
  if not (l and r and t and b) then return end
  local dx, dy = 0, 0
  if l < leftMargin then
    dx = leftMargin - l
  elseif r > (sw - rightMargin) then
    dx = (sw - rightMargin) - r
  end
  if b < bottomMargin then
    dy = bottomMargin - b
  elseif t > (sh - topMargin) then
    dy = (sh - topMargin) - t
  end
  if dx ~= 0 or dy ~= 0 then
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", math.floor(l + dx), math.floor(b + dy))
  end
end


------------------------------------------------------------------------
-- Cross-Source Realm Search, Source Mini-Badges & Mini Checkboxes
------------------------------------------------------------------------

Compat.SOURCE_ICONS = {
  bag  = "Interface\\Icons\\INV_Misc_Bag_10_Blue",
  bank = "Interface\\Icons\\INV_Box_02",
  mail = "Interface\\Icons\\INV_Letter_15",
}

Compat.SOURCE_COLORS = {
  bag  = { 0.29, 0.87, 0.50, 1.00 }, -- green (top-left corner)
  bank = { 0.38, 0.65, 0.98, 1.00 }, -- blue (top-right corner)
  mail = { 0.98, 0.75, 0.14, 1.00 }, -- gold (bottom-left corner)
}

Compat.SOURCE_HEX = {
  bag  = "4ade80",
  bank = "60a5fa",
  mail = "fbbf24",
}

local CORNER_TRI_TEX = "Interface\\AddOns\\" .. ADDON .. "\\Media\\CornerTri.tga"

local CORNER_TRI_COORDS = {
  TOPLEFT     = { 0, 1, 0, 1 },
  TOPRIGHT    = { 1, 0, 0, 1 },
  BOTTOMLEFT  = { 0, 1, 1, 0 },
  BOTTOMRIGHT = { 1, 0, 1, 0 },
}

local SOURCE_CORNERS = {
  bag  = "TOPLEFT",
  bank = "TOPRIGHT",
  mail = "BOTTOMLEFT",
}

local function buildCornerTriTextures(frame, corner, color, sz)
  local tc = CORNER_TRI_COORDS[corner] or CORNER_TRI_COORDS.BOTTOMLEFT
  local anchor = CORNER_TRI_COORDS[corner] and corner or "BOTTOMLEFT"

  local bg = frame:CreateTexture(nil, "OVERLAY", nil, 2)
  bg:SetSize(sz, sz)
  bg:SetPoint(anchor, frame, anchor, 0, 0)
  bg:SetTexture(CORNER_TRI_TEX)
  bg:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
  bg:SetVertexColor(0.04, 0.03, 0.02, 0.92)
  disablePixelSnap(bg)

  local fillSz = math.max(3, sz - 2)
  local fill = frame:CreateTexture(nil, "OVERLAY", nil, 3)
  fill:SetSize(fillSz, fillSz)
  fill:SetPoint(anchor, frame, anchor, 0, 0)
  fill:SetTexture(CORNER_TRI_TEX)
  fill:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
  fill:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
  disablePixelSnap(fill)
  return bg, fill
end

local function makeCornerTriangle(slot, corner, color)
  local slotW = (type(slot.GetWidth) == "function" and tonumber(slot:GetWidth())) or 36
  local sz = (slotW > 0 and slotW <= 28) and 8 or 10
  local f = CreateFrame("Frame", nil, slot)
  f:SetSize(sz, sz)
  if corner == "TOPLEFT" then
    f:SetPoint("TOPLEFT", slot, "TOPLEFT", 2, -2)
  elseif corner == "TOPRIGHT" then
    f:SetPoint("TOPRIGHT", slot, "TOPRIGHT", -2, -2)
  else
    f:SetPoint("BOTTOMLEFT", slot, "BOTTOMLEFT", 2, 2)
  end
  f:SetFrameLevel((slot:GetFrameLevel() or 2) + 3)
  f:EnableMouse(false)

  buildCornerTriTextures(f, corner, color, sz)
  f.corner = corner
  f.color = color
  f:Hide()
  return f
end

local function makeCornerSwatchBox(parent, src, boxSz)
  local okSw, sw = pcall(CreateFrame, "Frame", nil, parent, "BackdropTemplate")
  if not okSw or type(sw) ~= "table" then sw = CreateFrame("Frame", nil, parent) end
  sw:SetSize(boxSz, boxSz)
  sw:EnableMouse(false)
  if type(sw.SetBackdrop) == "function" then
    sw:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    sw:SetBackdropColor(0.10, 0.08, 0.05, 0.92)
    sw:SetBackdropBorderColor(0.32, 0.24, 0.14, 0.90)
  end
  local corner = SOURCE_CORNERS[src] or "BOTTOMLEFT"
  local color = Compat.SOURCE_COLORS[src] or Compat.SOURCE_COLORS.bag
  local tri = CreateFrame("Frame", nil, sw)
  tri:SetSize(boxSz - 2, boxSz - 2)
  tri:SetPoint("TOPLEFT", sw, "TOPLEFT", 1, -1)
  tri:SetPoint("BOTTOMRIGHT", sw, "BOTTOMRIGHT", -1, 1)
  buildCornerTriTextures(tri, corner, color, boxSz - 2)
  sw.tri = tri
  return sw
end

function Compat.CreateSourceLegend(parent)
  local legend = CreateFrame("Frame", nil, parent)
  legend:SetHeight(16)
  legend:EnableMouse(false)
  legend.items = {}
  local order = {
    { src = "bag",  key = "chkSearchBags" },
    { src = "bank", key = "srcBank" },
    { src = "mail", key = "chkSearchMail" },
  }
  for i, spec in ipairs(order) do
    local sw = makeCornerSwatchBox(legend, spec.src, 11)
    local lbl = ns.Fonts:Ink(legend, "OVERLAY", "DisableSmall")
    lbl:SetText(ns.L(spec.key))
    legend.items[i] = { src = spec.src, key = spec.key, sw = sw, lbl = lbl }
  end
  function legend:SyncLayout()
    local x = 0
    for i, it in ipairs(self.items) do
      if i > 1 then x = x + 6 end
      it.lbl:SetText(ns.L(it.key))
      it.sw:ClearAllPoints()
      it.sw:SetPoint("LEFT", self, "LEFT", x, 0)
      x = x + 13
      it.lbl:ClearAllPoints()
      it.lbl:SetPoint("LEFT", self, "LEFT", x, 0)
      local tw = (type(it.lbl.GetStringWidth) == "function" and it.lbl:GetStringWidth()) or (#tostring(it.lbl:GetText() or "") * 5.5)
      x = x + math.ceil(tw)
    end
    self:SetWidth(math.max(10, x))
  end
  legend:SyncLayout()
  return legend
end

function Compat.CreateMiniCheck(parent, labelText, onToggle, swatchSrc)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetHeight(18)
  local cb = Compat.CreateCheckButton(btn, 18)
  cb:SetPoint("LEFT", btn, "LEFT", 0, 0)
  cb.pbSkipPad = true; cb.pbPadFocus = false
  cb.pmSkipPad = true; cb.pmPadFocus = false
  cb.pbkSkipPad = true; cb.pbkPadFocus = false
  btn.cb = cb

  local leftAnchor = cb
  local swatchExtra = 0
  if swatchSrc and Compat.SOURCE_COLORS[swatchSrc] then
    local sw = makeCornerSwatchBox(btn, swatchSrc, 11)
    sw:SetPoint("LEFT", cb, "RIGHT", 1, 0)
    btn.swatch = sw
    leftAnchor = sw
    swatchExtra = 13
  end

  local lbl = ns.Fonts:Ink(btn, "OVERLAY", "NormalSmall")
  lbl:SetPoint("LEFT", leftAnchor, "RIGHT", swatchExtra > 0 and 3 or 1, 0)
  lbl:SetText(labelText or "")
  btn.label = lbl

  local function syncW()
    local tw = (type(lbl.GetStringWidth) == "function" and lbl:GetStringWidth()) or (#tostring(lbl:GetText() or "") * 6)
    btn:SetWidth(math.max(46, math.ceil(19 + swatchExtra + tw + 4)))
  end
  syncW()

  local checked = false
  function btn:SetChecked(v)
    checked = (v == true)
    if type(cb.SetChecked) == "function" then cb:SetChecked(checked) end
  end
  function btn:GetChecked() return checked end
  function btn:SetLabel(txt)
    lbl:SetText(txt or "")
    syncW()
  end

  local function fireToggle()
    btn:SetChecked(not checked)
    Compat.PlaySound("click")
    if type(onToggle) == "function" then onToggle(checked) end
  end
  btn:SetScript("OnClick", fireToggle)
  cb:SetScript("OnClick", fireToggle)
  btn:HookScript("OnMouseDown", function() Compat.NotifyInputActivity(false) end)
  cb:HookScript("OnMouseDown", function() Compat.NotifyInputActivity(false) end)
  btn:HookScript("OnEnter", function() if type(cb.LockHighlight) == "function" then cb:LockHighlight() end end)
  btn:HookScript("OnLeave", function() if type(cb.UnlockHighlight) == "function" then cb:UnlockHighlight() end end)
  return btn
end

function Compat.AttachSourceBadges(slot)
  if type(slot) ~= "table" or slot.srcBadgeBag then return slot end
  slot.srcBadgeBag  = makeCornerTriangle(slot, "TOPLEFT",    Compat.SOURCE_COLORS.bag)
  slot.srcBadgeBank = makeCornerTriangle(slot, "TOPRIGHT",   Compat.SOURCE_COLORS.bank)
  slot.srcBadgeMail = makeCornerTriangle(slot, "BOTTOMLEFT", Compat.SOURCE_COLORS.mail)
  return slot
end

function Compat.ApplySourceBadges(slot, entry, showBagBadge)
  if type(slot) ~= "table" then return end
  if not slot.srcBadgeBag then Compat.AttachSourceBadges(slot) end
  if not entry then
    if slot.srcBadgeBag then slot.srcBadgeBag:Hide() end
    if slot.srcBadgeBank then slot.srcBadgeBank:Hide() end
    if slot.srcBadgeMail then slot.srcBadgeMail:Hide() end
    return
  end
  local hasBag, hasBank, hasMail = false, false, false
  if type(entry.sources) == "table" then
    hasBag  = (entry.sources.bag or 0) > 0
    hasBank = (entry.sources.bank or 0) > 0
    hasMail = (entry.sources.mail or 0) > 0
  elseif entry.source then
    hasBag  = (entry.source == "bag")
    hasBank = (entry.source == "bank")
    hasMail = (entry.source == "mail")
  end
  if slot.srcBadgeBag then slot.srcBadgeBag:SetShown(hasBag and (showBagBadge ~= false)) end
  if slot.srcBadgeBank then slot.srcBadgeBank:SetShown(hasBank) end
  if slot.srcBadgeMail then slot.srcBadgeMail:SetShown(hasMail) end
end

local realmIndexCacheKey = nil
local realmIndexCacheList = nil

local clientTOCVersion = nil
local function getClientTOCVersion()
  if clientTOCVersion then return clientTOCVersion end
  if type(GetBuildInfo) == "function" then
    local _, _, _, toc = GetBuildInfo()
    clientTOCVersion = tonumber(toc) or 11509
  else
    clientTOCVersion = 11509
  end
  return clientTOCVersion
end

local EXCLUDED_GEAR_EQUIP_LOCS = {
  [""] = true,
  INVTYPE_NON_EQUIP = true,
  INVTYPE_NON_EQUIP_IGNORE = true,
  INVTYPE_BAG = true,
  INVTYPE_QUIVER = true,
  INVTYPE_BODY = true,
  INVTYPE_TABARD = true,
  INVTYPE_AMMO = true,
  INVTYPE_PROFESSION_TOOL = true,
  INVTYPE_PROFESSION_GEAR = true,
}

local UNIVERSAL_ARMOR_EQUIP_LOCS = {
  INVTYPE_CLOAK = true,
  INVTYPE_NECK = true,
  INVTYPE_FINGER = true,
  INVTYPE_TRINKET = true,
}

local HOLDABLE_CLASSES = {
  MAGE = true, PRIEST = true, WARLOCK = true,
  DRUID = true, SHAMAN = true, PALADIN = true, MONK = true, EVOKER = true,
}

local SHIELD_CLASSES = {
  WARRIOR = true, PALADIN = true, SHAMAN = true,
}

-- Weapon subclasses (Enum.ItemWeaponSubclass):
-- 0=1HAxe 1=2HAxe 2=Bow 3=Gun 4=1HMace 5=2HMace 6=Polearm 7=1HSword 8=2HSword
-- 9=Warglaive 10=Staff 13=Fist 15=Dagger 16=Thrown 18=Crossbow 19=Wand
local CLASS_WEAPON_SUBS = {
  WARRIOR     = { [0]=true, [1]=true, [2]=true, [3]=true, [4]=true, [5]=true, [6]=true, [7]=true, [8]=true, [10]=true, [13]=true, [15]=true, [16]=true, [18]=true },
  PALADIN     = { [0]=true, [1]=true, [4]=true, [5]=true, [6]=true, [7]=true, [8]=true },
  HUNTER      = { [0]=true, [1]=true, [2]=true, [3]=true, [6]=true, [7]=true, [8]=true, [10]=true, [13]=true, [15]=true, [16]=true, [18]=true },
  ROGUE       = { [0]=true, [2]=true, [3]=true, [4]=true, [7]=true, [13]=true, [15]=true, [16]=true, [18]=true },
  PRIEST      = { [4]=true, [10]=true, [15]=true, [19]=true },
  DEATHKNIGHT = { [0]=true, [1]=true, [4]=true, [5]=true, [6]=true, [7]=true, [8]=true },
  SHAMAN      = { [0]=true, [1]=true, [4]=true, [5]=true, [10]=true, [13]=true, [15]=true },
  MAGE        = { [7]=true, [10]=true, [15]=true, [19]=true },
  WARLOCK     = { [7]=true, [10]=true, [15]=true, [19]=true },
  MONK        = { [0]=true, [4]=true, [6]=true, [7]=true, [10]=true, [13]=true },
  DRUID       = { [4]=true, [5]=true, [6]=true, [10]=true, [13]=true, [15]=true },
  DEMONHUNTER = { [0]=true, [7]=true, [9]=true, [13]=true },
  EVOKER      = { [0]=true, [1]=true, [4]=true, [5]=true, [7]=true, [8]=true, [10]=true, [13]=true, [15]=true },
}

local function getAllowedArmorTier(classToken, subClassID, toc)
  -- subClassID: 1=Cloth, 2=Leather, 3=Mail, 4=Plate
  -- Returns allowed (bool), unlockLevel (number, 0 if available at level 1)
  if classToken == "MAGE" or classToken == "PRIEST" or classToken == "WARLOCK" then
    return subClassID == 1, 0
  elseif classToken == "ROGUE" or classToken == "MONK" or classToken == "DEMONHUNTER" then
    return subClassID == 2, 0
  elseif classToken == "DRUID" then
    if toc < 40000 then return (subClassID == 2 or subClassID == 1), 0 end
    return subClassID == 2, 0
  elseif classToken == "HUNTER" or classToken == "SHAMAN" then
    if toc < 70000 then
      if subClassID == 2 then return true, 0 end
      if subClassID == 3 then return true, 40 end
      return false, 0
    end
    return subClassID == 3, 0
  elseif classToken == "EVOKER" then
    return subClassID == 3, 0
  elseif classToken == "WARRIOR" or classToken == "PALADIN" then
    if toc < 40000 then
      if subClassID == 2 or subClassID == 3 then return true, 0 end
      if subClassID == 4 then return true, 40 end
      return false, 0
    elseif toc < 70000 then
      if subClassID == 3 then return true, 0 end
      if subClassID == 4 then return true, 40 end
      return false, 0
    end
    return subClassID == 4, 0
  elseif classToken == "DEATHKNIGHT" then
    return subClassID == 4, 0
  end
  return false, 0
end

local function extractGlobalPrefix(raw)
  if type(raw) ~= "string" or raw == "" then return nil end
  local p = raw:match("^(.-)%%s")
  return (type(p) == "string" and p ~= "") and p or nil
end

local function isHyperlinkRestrictedForPlayer(link, playerClassLocal)
  if type(link) ~= "string" or link == "" then return false end
  local cached = realmRestrictCache:get(link)
  if cached ~= nil then return cached == true end

  local classPrefix = extractGlobalPrefix(_G.ITEM_CLASSES_ALLOWED)
  local racePrefix = extractGlobalPrefix(_G.ITEM_RACES_ALLOWED)
  local restricted = false
  local gotLines = false

  local function checkLine(text, r, g, b)
    if type(text) ~= "string" or text == "" then return end
    local clean = stripColor(text)
    if classPrefix and clean:sub(1, #classPrefix) == classPrefix then
      if isRedColor(r, g, b) then
        restricted = true
      elseif type(playerClassLocal) == "string" and playerClassLocal ~= "" then
        local rest = clean:sub(#classPrefix + 1)
        if not rest:find(playerClassLocal, 1, true) then
          restricted = true
        end
      end
    elseif racePrefix and clean:sub(1, #racePrefix) == racePrefix then
      if isRedColor(r, g, b) then
        restricted = true
      end
    end
  end

  if type(C_TooltipInfo) == "table" and type(C_TooltipInfo.GetHyperlink) == "function" then
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if ok and type(data) == "table" and type(data.lines) == "table" and #data.lines > 0 then
      gotLines = true
      if type(TooltipUtil) == "table" and type(TooltipUtil.SurfaceArgs) == "function" then
        pcall(TooltipUtil.SurfaceArgs, data)
      end
      for i = 2, #data.lines do
        local row = data.lines[i]
        if type(row) == "table" then
          if type(TooltipUtil) == "table" and type(TooltipUtil.SurfaceArgs) == "function" and row.leftText == nil then
            pcall(TooltipUtil.SurfaceArgs, row)
          end
          if Compat.IsReadable(row.leftText) and type(row.leftText) == "string" then
            local lr, lg, lb = extractColorRGB(row.leftColor)
            checkLine(row.leftText, lr, lg, lb)
            if restricted then break end
          end
        end
      end
    end
  end

  if not gotLines then
    local tip = ensureScanTip()
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    tip:ClearLines()
    local ok = pcall(tip.SetHyperlink, tip, link)
    local n = ok and (tip:NumLines() or 0) or 0
    if n > 0 then
      gotLines = true
      for i = 2, n do
        local left = _G["PadBagScanTooltipTextLeft" .. i]
        local lt = left and left:GetText()
        if Compat.IsReadable(lt) and type(lt) == "string" and lt ~= "" then
          local lr, lg, lb = nil, nil, nil
          if type(left.GetTextColor) == "function" then lr, lg, lb = left:GetTextColor() end
          checkLine(lt, lr, lg, lb)
          if restricted then break end
        end
      end
    end
  end

  if gotLines then
    realmRestrictCache:set(link, restricted)
  end
  return restricted
end

local function getRealmItemMeta(entry)
  local itemRef = entry.link or entry.id
  if not itemRef then return nil end
  local cached = realmMetaCache:get(itemRef)
  if cached ~= nil then return cached end

  local _, _, infoQual, ilvl, reqLevel, itemType, itemSubType, _, equipLoc, _, _, classID, subClassID, bindType =
    Compat.GetItemInfo(itemRef)
  local fullyCached = (classID ~= nil)
  if not fullyCached then
    local _, instType, instSubType, instEquipLoc, _, instClassID, instSubClassID =
      Compat.GetItemInfoInstant(itemRef)
    itemType = itemType or instType
    itemSubType = itemSubType or instSubType
    equipLoc = equipLoc or instEquipLoc
    classID = instClassID
    subClassID = instSubClassID
    local reqID = tonumber(entry.id) or (type(entry.link) == "string" and tonumber(entry.link:match("item:(%d+)")))
    if reqID then
      ns._uncachedRealmItems = ns._uncachedRealmItems or {}
      ns._uncachedRealmItems[reqID] = true
      if type(C_Item) == "table" and type(C_Item.RequestLoadItemDataByID) == "function" then
        pcall(C_Item.RequestLoadItemDataByID, reqID)
      end
    end
  end

  local slotGlobal = (type(equipLoc) == "string" and equipLoc ~= "" and type(_G[equipLoc]) == "string") and _G[equipLoc] or ""
  local meta = {
    classID = tonumber(classID) or -1,
    subClassID = tonumber(subClassID) or 0,
    equipLoc = type(equipLoc) == "string" and equipLoc or "",
    reqLevel = tonumber(reqLevel) or 0,
    ilvl = tonumber(ilvl) or 0,
    bindType = tonumber(bindType) or 0,
    quality = tonumber(infoQual) or tonumber(entry.quality) or 1,
    lowType = Compat.LowerUTF8(itemType or ""),
    lowSubType = Compat.LowerUTF8(itemSubType or ""),
    lowSlot = Compat.LowerUTF8(slotGlobal),
    fullyCached = fullyCached,
  }
  if fullyCached then
    realmMetaCache:set(itemRef, meta)
  end
  return meta
end

local function isEntryAccessibleToPlayer(entry, meta, currentPlayer)
  if not meta then return true end
  -- Heirlooms (quality 7) and permanent Bind-on-Account items (bindType 7/8) can always be used across alts.
  -- Warbound-until-Equipped (bindType 9) is only transferable while unbound (hasUnbound ~= false).
  if meta.quality == 7 or meta.bindType == 7 or meta.bindType == 8 then
    return true
  end
  local isBoP = (meta.bindType == 1)
  if type(entry.holders) == "table" and #entry.holders > 0 then
    for i = 1, #entry.holders do
      local h = entry.holders[i]
      if h.isWarband == true or (currentPlayer and h.owner == currentPlayer) then
        return true
      end
      if not isBoP and h.hasUnbound ~= false then
        return true
      end
    end
    return false
  end
  if entry.isWarband == true or (currentPlayer and entry.owner == currentPlayer) then
    return true
  end
  if isBoP or entry.hasUnbound == false then
    return false
  end
  return true
end

-- Evaluates whether a cached realm item is equippable gear usable by the current character's class.
-- Returns usableByClass (bool), equippableNow (bool), effectiveReqLevel (number), meta (table).
function Compat.EvaluateRealmUsableGear(entry, classToken, classLocal, playerLevel, currentPlayer)
  if type(entry) ~= "table" then return false, false, 0, nil end
  local meta = getRealmItemMeta(entry)
  if not meta then return false, false, 0, nil end
  local cid = meta.classID
  if cid ~= 2 and cid ~= 4 then return false, false, 0, meta end
  local eloc = meta.equipLoc
  if EXCLUDED_GEAR_EQUIP_LOCS[eloc] then return false, false, 0, meta end

  local toc = getClientTOCVersion()
  local scid = meta.subClassID
  local armorUnlockLvl = 0

  if cid == 2 then
    if scid == 14 or scid == 20 then return false, false, 0, meta end
    local allowed = CLASS_WEAPON_SUBS[classToken]
    if not (allowed and allowed[scid]) then return false, false, 0, meta end
    if classToken == "ROGUE" and scid == 0 and toc < 30000 then return false, false, 0, meta end
    if classToken == "DRUID" and scid == 6 and toc < 30000 then return false, false, 0, meta end
  else
    -- Armor (classID == 4)
    if scid == 5 then return false, false, 0, meta end -- Cosmetic
    if UNIVERSAL_ARMOR_EQUIP_LOCS[eloc] then
      -- Cloak (even though subClassID == 1 Cloth), Neck, Ring, Trinket
    elseif eloc == "INVTYPE_HOLDABLE" then
      if not HOLDABLE_CLASSES[classToken] then return false, false, 0, meta end
    elseif scid == 6 or eloc == "INVTYPE_SHIELD" then
      if not SHIELD_CLASSES[classToken] then return false, false, 0, meta end
    elseif scid == 7 then
      if classToken ~= "PALADIN" then return false, false, 0, meta end
    elseif scid == 8 then
      if classToken ~= "DRUID" then return false, false, 0, meta end
    elseif scid == 9 then
      if classToken ~= "SHAMAN" then return false, false, 0, meta end
    elseif scid == 10 then
      if classToken ~= "DEATHKNIGHT" then return false, false, 0, meta end
    elseif scid == 11 then
      if classToken ~= "PALADIN" and classToken ~= "DRUID" and classToken ~= "SHAMAN" and classToken ~= "DEATHKNIGHT" then
        return false, false, 0, meta
      end
    elseif scid == 0 then
      -- Misc armor with a valid combat slot (e.g. engineering goggles)
    else
      local okArmor, unlockLvl = getAllowedArmorTier(classToken, scid, toc)
      if not okArmor then return false, false, 0, meta end
      armorUnlockLvl = unlockLvl or 0
    end
  end

  if not isEntryAccessibleToPlayer(entry, meta, currentPlayer) then
    return false, false, 0, meta
  end
  if entry.link and isHyperlinkRestrictedForPlayer(entry.link, classLocal) then
    return false, false, 0, meta
  end

  local effReq = math.max(meta.reqLevel or 0, armorUnlockLvl)
  local canNow = (effReq <= (playerLevel or 1))
  return true, canNow, effReq, meta
end

local function getSourceRev(src, opts)
  if opts.localSource == src then
    if type(ns.GetCacheRev) == "function" then return tostring(ns.GetCacheRev()) end
    return "0"
  end
  local api = src == "bag" and _G.PadBagAPI or (src == "bank" and _G.PadBankAPI or _G.PadMailAPI)
  if type(api) == "table" and type(api.GetCacheRev) == "function" then
    local ok, r = pcall(api.GetCacheRev)
    if ok and r ~= nil then return tostring(r) end
  end
  return "none"
end

local function canonicalRealmKey(id, name, lowName, link)
  if ns.Requests and type(ns.Requests.CanonicalItemKey) == "function" then
    local ck = ns.Requests:CanonicalItemKey(id, name, link)
    if type(ck) == "string" and ck ~= "" then return ck end
  end
  if type(link) == "string" then
    local speciesID = link:match("|Hbattlepet:(%d+)")
    if speciesID then return "battlepet:" .. speciesID end
  end
  local numID = tonumber(id)
  if numID == 82800 then
    return (lowName ~= "" and ("battlepet:" .. lowName)) or "82800"
  end
  if numID and numID > 0 then
    if lowName ~= "" then
      if type(link) == "string" then
        local randProp = link:match("|Hitem:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:|]*)")
        local n = tonumber(randProp)
        if n and n ~= 0 then
          return tostring(numID) .. ":" .. lowName
        end
      end
      local baseName = Compat.GetItemInfo(numID)
      if type(baseName) == "string" and baseName ~= "" and Compat.LowerUTF8(baseName) ~= lowName then
        return tostring(numID) .. ":" .. lowName
      end
    end
    return tostring(numID)
  end
  return lowName
end

function Compat.CollectRealmItems(opts)
  opts = opts or {}
  local lowerUTF8 = Compat.LowerUTF8
  local strFind = string.find
  local q = lowerUTF8(tostring(opts.query or ""):match("^%s*(.-)%s*$") or "")
  local hasQ = (q ~= "")
  local unify = (opts.unifyChars == true)
  local charFilter = (not unify) and opts.charName or nil

  local revBag  = opts.includeBags  and getSourceRev("bag", opts)  or "-"
  local revBank = opts.includeBanks and getSourceRev("bank", opts) or "-"
  local revMail = opts.includeMail  and getSourceRev("mail", opts) or "-"
  local cacheKey = string.format("%s|%s|%s|%s|%s|%s",
    revBag, revBank, revMail, unify and "1" or "0", tostring(charFilter or ""),
    tostring(ns.RealmKey and ns.RealmKey() or ""))

  local baseList
  if realmIndexCacheKey == cacheKey and realmIndexCacheList then
    baseList = realmIndexCacheList
  else
    local out = {}
    local byItem = {}

    local function appendFrom(src, fn)
      if type(fn) ~= "function" then return end
      local ok, items = pcall(fn, charFilter)
      if not ok or type(items) ~= "table" then return end
      for i = 1, #items do
        local it = items[i]
        if type(it) == "table" and (it.id or it.name) then
          local name = it.name or ("Item #" .. tostring(it.id or 0))
          local lowName = lowerUTF8(name)
          local owner = it.owner or "?"
          local itemSrc = it.source or src
          local cnt = tonumber(it.count) or 1
          local qual = tonumber(it.quality) or 1
          local k = canonicalRealmKey(it.id, name, lowName, it.link)
          if unify then
            local agg = byItem[k]
            if not agg then
              agg = {
                id = it.id,
                name = name,
                _low = lowName,
                icon = it.icon,
                link = it.link,
                quality = qual,
                count = 0,
                unified = true,
                sources = { bag = 0, bank = 0, mail = 0 },
                holders = {},
                _hMap = {},
              }
              byItem[k] = agg
              out[#out + 1] = agg
            else
              if not agg.link and it.link then agg.link = it.link end
              if not agg.icon and it.icon then agg.icon = it.icon end
              if type(agg.name) == "string" and agg.name:match("^Item #%d+$") and name ~= "" and not name:match("^Item #%d+$") then
                agg.name = name
                agg._low = lowName
              end
            end
            agg.count = agg.count + cnt
            agg.sources[itemSrc] = (agg.sources[itemSrc] or 0) + cnt
            local oMap = agg._hMap[owner]
            if not oMap then
              oMap = {}
              agg._hMap[owner] = oMap
            end
            local h = oMap[itemSrc]
            if not h then
              h = {
                owner = owner,
                _lowOwner = lowerUTF8(owner),
                class = it.class,
                isWarband = it.isWarband == true,
                source = itemSrc,
                count = 0,
                hasUnbound = false,
                sender = it.sender,
                daysLeft = it.daysLeft,
              }
              oMap[itemSrc] = h
              agg.holders[#agg.holders + 1] = h
            end
            if it.isBound ~= true then h.hasUnbound = true end
            h.count = h.count + cnt
          else
            local oBucket = byItem[owner]
            if not oBucket then
              oBucket = {}
              byItem[owner] = oBucket
            end
            local sBucket = oBucket[itemSrc]
            if not sBucket then
              sBucket = {}
              oBucket[itemSrc] = sBucket
            end
            local agg = sBucket[k]
            if not agg then
              agg = {
                owner = owner,
                class = it.class,
                isWarband = it.isWarband == true,
                source = itemSrc,
                sources = { [itemSrc] = 0 },
                id = it.id,
                name = name,
                _low = lowName,
                icon = it.icon,
                link = it.link,
                quality = qual,
                count = 0,
                hasUnbound = false,
                sender = it.sender,
                daysLeft = it.daysLeft,
              }
              sBucket[k] = agg
              out[#out + 1] = agg
            else
              if not agg.link and it.link then agg.link = it.link end
              if not agg.icon and it.icon then agg.icon = it.icon end
              if type(agg.name) == "string" and agg.name:match("^Item #%d+$") and name ~= "" and not name:match("^Item #%d+$") then
                agg.name = name
                agg._low = lowName
              end
            end
            if it.isBound ~= true then agg.hasUnbound = true end
            agg.count = agg.count + cnt
            agg.sources[itemSrc] = (agg.sources[itemSrc] or 0) + cnt
          end
        end
      end
    end

    if opts.includeBags then
      if opts.localSource == "bag" then
        appendFrom("bag", opts.localGetter)
      elseif type(_G.PadBagAPI) == "table" and type(_G.PadBagAPI.GetCachedItems) == "function" then
        appendFrom("bag", _G.PadBagAPI.GetCachedItems)
      end
    end
    if opts.includeBanks then
      if opts.localSource == "bank" then
        appendFrom("bank", opts.localGetter)
      elseif type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.GetCachedItems) == "function" then
        appendFrom("bank", _G.PadBankAPI.GetCachedItems)
      end
    end
    if opts.includeMail then
      if opts.localSource == "mail" then
        appendFrom("mail", opts.localGetter)
      elseif type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.GetCachedItems) == "function" then
        appendFrom("mail", _G.PadMailAPI.GetCachedItems)
      end
    end

    if unify then
      for i = 1, #out do
        local agg = out[i]
        agg._hMap = nil
        local holders = agg.holders
        if #holders > 1 then
          table.sort(holders, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            return a._lowOwner < b._lowOwner
          end)
        elseif #holders == 1 then
          local h1 = holders[1]
          agg.owner = h1.owner
          agg.class = h1.class
          agg.source = h1.source
          agg.isWarband = h1.isWarband
        end
      end
    end

    table.sort(out, function(a, b)
      if a.quality ~= b.quality then return a.quality > b.quality end
      if a.count ~= b.count then return a.count > b.count end
      return a._low < b._low
    end)

    realmIndexCacheKey = cacheKey
    realmIndexCacheList = out
    baseList = out
  end

  local usableGear = (opts.usableGear == true)
  local onlyMyLevel = usableGear and (opts.onlyMyLevel == true)
  if not hasQ and not usableGear then
    return baseList
  end

  local classLocal, classToken
  if usableGear and type(UnitClass) == "function" then
    local okC, loc, tok = pcall(UnitClass, "player")
    if okC then
      classLocal = Compat.IsReadable(loc) and loc or nil
      classToken = Compat.IsReadable(tok) and tok or nil
    end
  end
  local playerLevel = (usableGear and type(UnitLevel) == "function" and tonumber(UnitLevel("player"))) or 1
  local currentPlayer = usableGear and Compat.GetPlayerName() or nil

  local filtered = {}
  for i = 1, #baseList do
    local entry = baseList[i]
    local ok = true
    local meta = nil
    local canNow, effReq = true, 0
    if usableGear then
      local isUsable
      isUsable, canNow, effReq, meta = Compat.EvaluateRealmUsableGear(entry, classToken, classLocal, playerLevel, currentPlayer)
      if not isUsable or (onlyMyLevel and not canNow) then
        ok = false
      end
    end
    if ok and hasQ then
      if not strFind(entry._low, q, 1, true) then
        meta = meta or getRealmItemMeta(entry)
        local extraMatch = false
        if meta then
          if q == "gear" and (meta.classID == 2 or meta.classID == 4) and not EXCLUDED_GEAR_EQUIP_LOCS[meta.equipLoc] then
            extraMatch = true
          elseif q == "boe" and meta.bindType == 2 then
            extraMatch = true
          elseif (meta.lowSubType ~= "" and strFind(meta.lowSubType, q, 1, true))
              or (meta.lowType ~= "" and strFind(meta.lowType, q, 1, true))
              or (meta.lowSlot ~= "" and strFind(meta.lowSlot, q, 1, true)) then
            extraMatch = true
          end
        end
        if not extraMatch then ok = false end
      end
    end
    if ok then
      if usableGear then
        entry._canEquipNow = canNow
        entry._effReqLevel = effReq
        entry._reqLevel = meta and meta.reqLevel or 0
        entry._ilvl = meta and meta.ilvl or 0
      end
      filtered[#filtered + 1] = entry
    end
  end

  if usableGear and #filtered > 1 then
    table.sort(filtered, function(a, b)
      local aNow = a._canEquipNow == true
      local bNow = b._canEquipNow == true
      if aNow ~= bNow then return aNow end
      if not aNow then
        local ar = a._effReqLevel or 0
        local br = b._effReqLevel or 0
        if ar ~= br then return ar < br end
      end
      if a.quality ~= b.quality then return a.quality > b.quality end
      local ai = a._ilvl or 0
      local bi = b._ilvl or 0
      if ai ~= bi then return ai > bi end
      return a._low < b._low
    end)
  end
  return filtered
end

function Compat.AddSourceTooltipLines(tooltip, entry)
  if type(tooltip) ~= "table" or type(entry) ~= "table" then return end
  local function srcTag(src)
    local hex = Compat.SOURCE_HEX[src] or Compat.SOURCE_HEX.bag
    local lbl = src == "bank" and ns.L("srcBank") or (src == "mail" and ns.L("srcMail") or ns.L("srcBag"))
    return "|cff" .. hex .. lbl .. "|r"
  end
  tooltip:AddLine(" ")
  if type(entry.holders) == "table" and #entry.holders > 0 then
    for i = 1, math.min(#entry.holders, 10) do
      local h = entry.holders[i]
      local hex = h.isWarband and "6bc8ff" or (h.class and Compat.ClassColorHex(h.class) or "f4ead5")
      local left = string.format("|cff%s%s|r · %s", hex, tostring(h.owner), srcTag(h.source))
      tooltip:AddDoubleLine(left, "x" .. tostring(h.count), 1, 1, 1, 1, 0.88, 0.35)
    end
    if #entry.holders > 1 then
      tooltip:AddLine(ns.L("lblTotalCount", entry.count or 0), 0.45, 0.94, 0.50)
    end
  elseif entry.owner then
    local hex = entry.isWarband and "6bc8ff" or (entry.class and Compat.ClassColorHex(entry.class) or "f4ead5")
    local src = entry.source or "bag"
    local left = string.format("|cff%s%s|r · %s", hex, tostring(entry.owner), srcTag(src))
    tooltip:AddDoubleLine(left, "x" .. tostring(entry.count or 1), 1, 1, 1, 1, 0.88, 0.35)
  end
  if ns.Requests and ns.Requests.AddTooltipLines then
    ns.Requests:AddTooltipLines(tooltip, entry.id, entry.name, false, entry.link)
  end
end
