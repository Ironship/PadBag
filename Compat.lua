-- PadBag: cross-client compatibility helpers (WoW Forever 16001, Classic Era, TBC, WotLK, Cata, MoP, Retail),
-- safe container/item/currency/interaction APIs, gold formatting, gamepad mode detection, and native glyphs.
local _, ns = ...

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

-- Pure Lua 5.1 UTF-8 case-folding for ASCII, Cyrillic, Latin-1, and Polish.
local UTF8_LOWER_MAP = {
  ["\195\128"]="\195\160", ["\195\129"]="\195\161", ["\195\130"]="\195\162", ["\195\131"]="\195\163",
  ["\195\132"]="\195\164", ["\195\133"]="\195\165", ["\195\134"]="\195\166", ["\195\135"]="\195\167",
  ["\195\136"]="\195\168", ["\195\137"]="\195\169", ["\195\138"]="\195\170", ["\195\139"]="\195\171",
  ["\195\140"]="\195\172", ["\195\141"]="\195\173", ["\195\142"]="\195\174", ["\195\143"]="\195\175",
  ["\195\144"]="\195\176", ["\195\145"]="\195\177", ["\195\146"]="\195\178", ["\195\147"]="\195\179",
  ["\195\148"]="\195\180", ["\195\149"]="\195\181", ["\195\150"]="\195\182", ["\195\152"]="\195\184",
  ["\195\153"]="\195\185", ["\195\154"]="\195\186", ["\195\155"]="\195\187", ["\195\156"]="\195\188",
  ["\195\157"]="\195\189", ["\195\158"]="\195\190",
  ["\196\132"]="\196\133", ["\196\134"]="\196\135", ["\196\152"]="\196\153", ["\197\129"]="\197\130",
  ["\197\131"]="\197\132", ["\197\154"]="\197\155", ["\197\185"]="\197\186", ["\197\187"]="\197\188",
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
  end
end

function Compat.InitInputMode()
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

function Compat.IsGamepadMode()
  local stylePad = queryInterfaceStyleGamepad()
  if stylePad ~= nil then
    Compat.isGamepadMode = stylePad
    return stylePad
  end
  if ConsolePort and type(ConsolePort.IsCursorActive) == "function" then
    local ok, active = pcall(ConsolePort.IsCursorActive, ConsolePort)
    if ok and active then
      Compat.isGamepadMode = true
      return true
    end
  end
  if Compat.livePadActive ~= nil then
    Compat.isGamepadMode = (Compat.livePadActive == true)
    return Compat.isGamepadMode
  end
  if type(InputUtil) == "table" and type(InputUtil.IsGamepadUIEnabled) == "function" then
    local ok, uiPad = pcall(InputUtil.IsGamepadUIEnabled)
    if ok and type(uiPad) == "boolean" then
      Compat.isGamepadMode = uiPad
      return uiPad
    end
  end
  if type(C_GamePad) == "table" and type(C_GamePad.IsEnabled) == "function" then
    local ok, enabled = pcall(C_GamePad.IsEnabled)
    if ok and enabled then
      if type(IsGamePadFreelookEnabled) == "function" then
        local ok2, fl = pcall(IsGamePadFreelookEnabled)
        if ok2 and fl then
          Compat.isGamepadMode = true
          return true
        end
      end
      if type(IsGamePadCursorControlEnabled) == "function" then
        local ok3, cur = pcall(IsGamePadCursorControlEnabled)
        if ok3 and cur then
          Compat.isGamepadMode = true
          return true
        end
      end
    end
  end
  Compat.isGamepadMode = false
  return false
end

function Compat.NotifyInputActivity(isPad)
  isPad = (isPad == true)
  local prev = Compat.IsGamepadMode()
  Compat.livePadActive = isPad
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
        isBound = info.isBound == true,
        quality = tonumber(info.quality) or 1,
        readable = info.isReadable == true,
        hasNoValue = info.hasNoValue == true,
      }
    end
    return nil
  end
  if type(GetContainerItemInfo) == "function" then
    local icon, count, locked, quality, readable, _, link, _, noValue, itemID, isBound = GetContainerItemInfo(bag, slot)
    if itemID or link then
      return {
        itemID = itemID,
        link = link,
        icon = icon,
        count = tonumber(count) or 1,
        locked = locked == true,
        isBound = isBound == true,
        quality = tonumber(quality) or 1,
        readable = readable == true,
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

-- Returns "warbound" | "soulbound" | "boe" | nil
function Compat.GetBagItemBindState(bag, slot, isBoundFlag, bindType)
  local loc = nil
  if type(ItemLocation) == "table" and type(ItemLocation.CreateFromBagAndSlot) == "function" then
    local okLoc, l = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    if okLoc and l then loc = l end
  end
  if loc and type(C_Item) == "table" and type(C_Item.IsBoundToAccountUntilEquip) == "function" then
    local okW, isWuE = pcall(C_Item.IsBoundToAccountUntilEquip, loc)
    if okW and isWuE == true then return "warbound" end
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

------------------------------------------------------------------------
-- AlreadyKnown Compatibility & Unusable Item Tinting
------------------------------------------------------------------------

local stateCache = {}
local stateCacheCount = 0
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
  for k in pairs(stateCache) do stateCache[k] = nil end
  stateCacheCount = 0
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

local function scanBagTooltipLines(bag, slot, link)
  local lines = {}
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
            lines[#lines + 1] = { lt = lt or "", lr = lr, lg = lg, lb = lb, rt = rt or "", rr = rr, rg = rg, rb = rb }
          end
        end
      end
    end
  end

  -- Fallback / Classic / WoW Forever: private GameTooltip (SetOwner before every scan!).
  if #lines == 0 then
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
        lines[#lines + 1] = { lt = lt, lr = lr, lg = lg, lb = lb, rt = rt, rr = rr, rg = rg, rb = rb }
      end
    end
  end

  return lines
end

local function inspectTooltipState(lines, link)
  local spellKnown = _G.ITEM_SPELL_KNOWN
  local toyStr = _G.TOY
  local cosmeticStr = _G.ITEM_COSMETIC
  local notScrap = _G.ITEM_SCRAPABLE_NOT
  local noUnequip = _G.CANNOT_UNEQUIP_COMBAT
  local notDisenchant = _G.ITEM_DISENCHANT_NOT_DISENCHANTABLE
  local petPrefix = getPetKnownPrefix()

  local isKnown = false
  local isUnusable = false
  local count = #lines
  for i = 2, count do
    local row = lines[i]
    local text = stripColor(row.lt)
    local rtext = stripColor(row.rt)
    if text ~= "" then
      if spellKnown and text == spellKnown then
        isKnown = true
      elseif petPrefix ~= "" and text:find(petPrefix, 1, true) then
        isKnown = true
      elseif toyStr and spellKnown and text == toyStr and lines[i + 2] and stripColor(lines[i + 2].lt) == spellKnown then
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
  if not key then return end
  if stateCacheCount >= 512 then
    Compat.InvalidateKnownCache()
  end
  if stateCache[key] == nil then stateCacheCount = stateCacheCount + 1 end
  stateCache[key] = val
end

local function computeBagItemVisualKind(bag, slot, rec)
  if not needsTooltipVisualScan(rec) then return "normal" end
  local link = rec.link
  local itemID = rec.itemID
  local cacheKey = link or itemID
  if cacheKey and stateCache[cacheKey] ~= nil then
    return stateCache[cacheKey]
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
  local lines = scanBagTooltipLines(bag, slot, link)
  local gotLines = (#lines > 0)
  local isKnown, isUnusable = false, false
  if gotLines then
    isKnown, isUnusable = inspectTooltipState(lines, link)
  end

  -- 5. Companion Pet / Mount journal fallback (Classic/Forever/TBC/Retail)
  if not isKnown and rec.classID == 15 and rec.name and rec.name ~= "" then
    local scid = tonumber(rec.subClassID) or 0
    if scid == 2 then
      if type(C_PetJournal) == "table" and type(C_PetJournal.GetNumPets) == "function" and type(C_PetJournal.GetPetInfoByIndex) == "function" then
        local okN, _, numOwned = pcall(C_PetJournal.GetNumPets)
        numOwned = okN and tonumber(numOwned) or 0
        for i = 1, numOwned do
          local okP, _, _, owned, _, _, _, _, speciesName, icon = pcall(C_PetJournal.GetPetInfoByIndex, i)
          if okP and owned and icon == rec.icon and type(speciesName) == "string" and rec.name:find(speciesName, 1, true) then
            isKnown = true
            break
          end
        end
      elseif type(GetNumCompanions) == "function" and type(GetCompanionInfo) == "function" then
        local okN, num = pcall(GetNumCompanions, "CRITTER")
        num = okN and tonumber(num) or 0
        for i = 1, num do
          local okC, _, creatureName, _, icon = pcall(GetCompanionInfo, "CRITTER", i)
          if okC and icon == rec.icon and type(creatureName) == "string" and rec.name:find(creatureName, 1, true) then
            isKnown = true
            break
          end
        end
      end
    elseif scid == 5 then
      if type(C_MountJournal) == "table" and type(C_MountJournal.GetNumMounts) == "function" and type(C_MountJournal.GetDisplayedMountInfo) == "function" then
        local okN, num = pcall(C_MountJournal.GetNumMounts)
        num = okN and tonumber(num) or 0
        for i = 1, num do
          local okM, creatureName, _, icon, _, _, _, _, _, _, _, isCollected = pcall(C_MountJournal.GetDisplayedMountInfo, i)
          if okM and isCollected and icon == rec.icon and type(creatureName) == "string" and rec.name:find(creatureName, 1, true) then
            isKnown = true
            break
          end
        end
      elseif type(GetNumCompanions) == "function" and type(GetCompanionInfo) == "function" then
        local okN, num = pcall(GetNumCompanions, "MOUNT")
        num = okN and tonumber(num) or 0
        for i = 1, num do
          local okC, _, creatureName, _, icon = pcall(GetCompanionInfo, "MOUNT", i)
          if okC and icon == rec.icon and type(creatureName) == "string" and rec.name:find(creatureName, 1, true) then
            isKnown = true
            break
          end
        end
      end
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
-- to mail, give to trade), then item-kind verbs (apply a poison/lure/oil
-- to your weapon, eat/drink, equip, or plain use). Returns
-- { kind, icon, labelKey, swap } or nil when there is no clear action.
------------------------------------------------------------------------

local PRIMARY_ACTION_ICONS = {
  sell = "Interface\\Icons\\INV_Misc_Coin_02",
  deposit = "Interface\\Icons\\INV_Box_01",
  attach = "Interface\\Icons\\INV_Letter_15",
  trade = "Interface\\Icons\\INV_Misc_Bag_08",
  apply = "Interface\\Icons\\INV_Sword_04",
  food = "Interface\\Icons\\INV_Misc_Food_01",
  equip = "Interface\\Icons\\INV_Misc_Gear_01",
  use = "Interface\\Icons\\INV_Misc_Gear_01",
  read = "Interface\\Icons\\INV_Misc_Book_09",
  learn = "Interface\\Icons\\INV_Misc_Book_09",
  open = "Interface\\Icons\\INV_Box_01",
  scroll = "Interface\\Icons\\INV_Misc_Scroll_03",
  potion = "Interface\\Icons\\INV_Potion_54",
}

-- Well-known weapon-applied consumables whose subclass is not always
-- reported as Item Enhancements across clients (fishing lures + oils).
local WEAPON_APPLY_ITEM_IDS = {
  [5899] = true, [6529] = true, [6533] = true, [6802] = true, [8485] = true,
  [9149] = true, [22650] = true, [8923] = true, [20748] = true, [20749] = true,
}

-- Localized itemSubType fragments (client language, from GetItemInfo).
-- Subclass IDs alone proved unreliable across clients (e.g. food landing
-- in the weapon-apply bucket on Forever), so subtype text is checked first
-- for the consumable kinds and the numeric subclass is only a fallback.
local FOOD_SUBTYPE_PATTERNS = {
  "food & drink", "food", "essen", "trinken", "jedzenie", "picie",
  "nourriture", "comida", "cibo", "еда", "음식", "食物",
}

local SCROLL_SUBTYPE_PATTERNS = {
  "scroll", "schriftrolle", "zwój", "parchemin", "pergamino",
  "pergaminho", "pergamena", "свиток", "두루마리", "卷轴", "卷軸",
}

local POTION_SUBTYPE_PATTERNS = {
  "potion", "elixir", "flask", "trank", "elixier", "mikstura", "eliksir",
  "flakon", "flaszka", "poción", "poção", "pozione", "elisir", "fialetta",
  "зелье", "эликсир", "колба", "물약", "영약", "플라스크",
  "药水", "精灵", "烧瓶", "藥水", "燒瓶",
}

local POISON_SUBTYPE_PATTERNS = {
  "poison", "gift", "trucizna", "veneno", "veleno", "яд", "독", "毒药", "毒藥",
}

local function subtypeHas(rec, patterns)
  local st = Compat.LowerUTF8(rec.itemSubType or "")
  if st == "" then return false end
  for _, pat in ipairs(patterns) do
    if st:find(pat, 1, true) then return true end
  end
  return false
end

local WEAPON_APPLY_PATTERNS = {
  "weapon", "fishing pole", "fishing rod", "your weapon",
  "waffe", "angelrute",
  "broń", "wędk",
  "votre arme", "canne à pêche", "pêche",
  "arma", "caña de pescar",
  "оружи", "удочк",
  "무기", "낚싯대",
  "武器", "鱼竿", "魚竿",
}

local function isItemUsable(item)
  if not item then return false end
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

-- Localized "Use:" tooltip prefixes. Used as a fallback when IsUsableItem
-- says no (level/power/cooldown requirements) but the item clearly has an
-- on-use effect — and to keep raw cooking ingredients (no Use line) from
-- being labelled as food you can eat.
local USE_LINE_PATTERNS = {
  "use:", "use ", "benutzen", "użyj", "utiliser", "utilisez",
  "usar", "usa:", "использовать", "사용", "使用",
}

local function tooltipHasUseLine(rec)
  if not rec or rec.bag == nil or rec.slot == nil then return false end
  local lines = scanBagTooltipLines(rec.bag, rec.slot, rec.link)
  for _, row in ipairs(lines) do
    local text = Compat.LowerUTF8((row.lt or "") .. " " .. (row.rt or ""))
    if text ~= "" then
      for _, pat in ipairs(USE_LINE_PATTERNS) do
        if text:find(pat, 1, true) then return true end
      end
    end
  end
  return false
end

local function isUsableOrUseLine(rec, allowScan)
  if isItemUsable(rec.link or rec.itemID) then return true end
  if allowScan then return tooltipHasUseLine(rec) end
  return false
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
  ["INVTYPE_HOLDABLE"] = true,
}

local function isItemEquippable(rec)
  if not rec then return false end
  local cid = tonumber(rec.classID)
  -- Consumables (scrolls, potions, food, ...) are USED, never equipped, even
  -- when a client reports them as equippable (e.g. Scroll of Spirit showed
  -- up as "Equip" because IsEquippableItem returned true for it).
  if cid == 0 then return false end
  if type(rec.equipLoc) == "string" and EQUIP_LOCS[rec.equipLoc] then return true end
  -- Fall back to the client API only for the wearable classes.
  if cid ~= 2 and cid ~= 4 and cid ~= 1 and cid ~= 6 and cid ~= 11 then return false end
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

-- Strong weapon-apply signals: known item IDs and subclass 5
-- "Item Enhancements" (poisons, oils, sharpening stones, fishing lures).
local function isWeaponApplyStrongItem(rec)
  local id = tonumber(rec.itemID)
  if id and WEAPON_APPLY_ITEM_IDS[id] then return true end
  local cid = tonumber(rec.classID)
  local scid = tonumber(rec.subClassID) or 0
  if (cid == 0 or cid == 15) and scid == 5 then return true end
  return false
end

-- Weak fallback: scan the tooltip Use line for weapon/fishing-pole wording
-- in the client's own language. Only consulted AFTER the explicit consumable
-- subcategories (food/scrolls/potions) so those can never be misread as
-- weapon applications from incidental tooltip wording.
local function isWeaponApplyByTooltip(rec)
  local cid = tonumber(rec.classID)
  local scid = tonumber(rec.subClassID) or 0
  if (cid == 0 or cid == 15) and rec.bag ~= nil and rec.slot ~= nil
      and scid ~= 1 and scid ~= 2 and scid ~= 3 and scid ~= 4 and scid ~= 6 then
    local lines = scanBagTooltipLines(rec.bag, rec.slot, rec.link)
    for _, row in ipairs(lines) do
      local text = Compat.LowerUTF8((row.lt or "") .. " " .. (row.rt or ""))
      if text ~= "" then
        for _, pat in ipairs(WEAPON_APPLY_PATTERNS) do
          if text:find(pat, 1, true) then return true end
        end
      end
    end
  end
  return false
end

function Compat.GetPrimaryBagAction(rec)
  if not rec or rec.empty or rec.locked then return nil end

  -- 1. Interaction-context verbs (mirror Engine:ContextTransfer).
  local ctx = Compat.GetInteractionContext()
  if ctx == "merchant" and (tonumber(rec.sellPrice) or 0) > 0 and not rec.hasNoValue then
    return { kind = "sell", icon = PRIMARY_ACTION_ICONS.sell, labelKey = "menuSell", swap = true, cursor = "BUY_CURSOR" }
  end
  if ctx == "bank" then
    return { kind = "deposit", icon = PRIMARY_ACTION_ICONS.deposit, labelKey = "menuDeposit", swap = true, cursor = "Interface/Icons/INV_Box_01.crosshair" }
  end
  if ctx == "mail" then
    return { kind = "attach", icon = PRIMARY_ACTION_ICONS.attach, labelKey = "menuAttach", swap = true, cursor = "MAIL_CURSOR" }
  end
  if ctx == "trade" then
    return { kind = "trade", icon = PRIMARY_ACTION_ICONS.trade, labelKey = "menuTrade", swap = true, cursor = "INTERACT_CURSOR" }
  end

  local cid = tonumber(rec.classID)
  local scid = tonumber(rec.subClassID) or 0
  local isConsumable = (cid == 0 or cid == 15)

  -- 2. Equippable gear, weapons and bags.
  if isItemEquippable(rec) then
    return { kind = "equip", icon = PRIMARY_ACTION_ICONS.equip, labelKey = "actEquip", swap = true, cursor = "Interface/Icons/INV_Misc_Gear_01.crosshair" }
  end

  -- 3. Readable books/letters are read on use.
  if rec.readable then
    return { kind = "read", icon = PRIMARY_ACTION_ICONS.read, labelKey = "actRead", swap = false, cursor = "INTERACT_CURSOR" }
  end

  -- 4. Recipes/plans/patterns (class 9) are learned on use.
  if cid == 9 and isUsableOrUseLine(rec, true) then
    return { kind = "learn", icon = PRIMARY_ACTION_ICONS.learn, labelKey = "actLearn", swap = false, cursor = "INTERACT_CURSOR" }
  end

  -- 5. Non-equippable containers (lockboxes, crates) are opened on use.
  --    Equippable bags already returned as Equip above.
  if cid == 1 then
    return { kind = "open", icon = PRIMARY_ACTION_ICONS.open, labelKey = "actOpen", swap = true, cursor = "INTERACT_CURSOR" }
  end

  -- 6-8. Consumable kinds are decided by the LOCALIZED SUBTYPE TEXT first
  --    (scroll > food > potion/elixir > poison): numeric subclass IDs are
  --    shifted on some clients (e.g. Forever reports scrolls as subclass 4
  --    and food as 5), so a numeric match must never override a clear
  --    subtype. Numeric subclasses are only a fallback when the subtype
  --    text matches none of the lists. All of these run before the numeric
  --    weapon-apply check so food/scrolls/elixirs can never show the sword.
  if isConsumable and isUsableOrUseLine(rec, true) then
    if subtypeHas(rec, SCROLL_SUBTYPE_PATTERNS) then
      return { kind = "scroll", icon = PRIMARY_ACTION_ICONS.scroll, labelKey = "actUseItem", swap = true, cursor = "Interface/Icons/INV_Misc_Scroll_03.crosshair" }
    end
    if subtypeHas(rec, FOOD_SUBTYPE_PATTERNS) then
      return { kind = "food", icon = PRIMARY_ACTION_ICONS.food, labelKey = "actEatDrink", swap = true, cursor = "Interface/Icons/INV_Misc_Food_01.crosshair" }
    end
    if subtypeHas(rec, POTION_SUBTYPE_PATTERNS) then
      return { kind = "potion", icon = PRIMARY_ACTION_ICONS.potion, labelKey = "actUseItem", swap = true, cursor = "Interface/Icons/INV_Potion_54.crosshair" }
    end
    if subtypeHas(rec, POISON_SUBTYPE_PATTERNS) then
      return { kind = "apply", icon = PRIMARY_ACTION_ICONS.apply, labelKey = "actApplyWeapon", swap = true, cursor = "ATTACK_CURSOR" }
    end
    if scid == 3 then
      return { kind = "scroll", icon = PRIMARY_ACTION_ICONS.scroll, labelKey = "actUseItem", swap = true, cursor = "Interface/Icons/INV_Misc_Scroll_03.crosshair" }
    end
    if scid == 4 then
      return { kind = "food", icon = PRIMARY_ACTION_ICONS.food, labelKey = "actEatDrink", swap = true, cursor = "Interface/Icons/INV_Misc_Food_01.crosshair" }
    end
    if scid == 1 or scid == 2 then
      return { kind = "potion", icon = PRIMARY_ACTION_ICONS.potion, labelKey = "actUseItem", swap = true, cursor = "Interface/Icons/INV_Potion_54.crosshair" }
    end
  end

  -- 9. Poisons / oils / stones / fishing lures apply to your weapon
  --    (strong signals: known item IDs + Item Enhancements subclass).
  if isWeaponApplyStrongItem(rec) then
    return { kind = "apply", icon = PRIMARY_ACTION_ICONS.apply, labelKey = "actApplyWeapon", swap = true, cursor = "ATTACK_CURSOR" }
  end

  -- 10. Weak weapon-apply fallback from the tooltip text (unknown subclasses).
  if isWeaponApplyByTooltip(rec) then
    return { kind = "apply", icon = PRIMARY_ACTION_ICONS.apply, labelKey = "actApplyWeapon", swap = true, cursor = "ATTACK_CURSOR" }
  end

  -- 11. Anything else usable (bandages, explosives, keys, hearthstones,
  --     toys, pets, mounts, usable quest items, ...). Keep the item's own
  --     icon in the inspector; the slot badge + verb (and the interact
  --     cursor in MKB mode) carry the signal. The tooltip Use-line fallback
  --     is limited to plausibly-usable classes so reagent/trade-goods
  --     hovers stay cheap and badge-free.
  local allowScan = (cid == 0 or cid == 9 or cid == 12 or cid == 15 or cid == nil or cid == -1
    or rec.category == "consumable" or rec.category == "misc" or rec.category == "quest")
  if isUsableOrUseLine(rec, allowScan) then
    return { kind = "use", icon = PRIMARY_ACTION_ICONS.use, labelKey = "actUseItem", swap = false, cursor = "INTERACT_CURSOR" }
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
          local lines = scanBagTooltipLines(bag, slot, rec.link)
          ns.Print(string.format("  [%d:%d] %s (class=%s) -> %s (%d lines)",
            bag, slot, tostring(rec.name), tostring(rec.classID), tostring(kind), #lines))
        end
      end
    end
  end
end

------------------------------------------------------------------------
-- Interaction Context (Merchant, Bank, Mail, AH, Trade)
------------------------------------------------------------------------

local function isShownFrame(f)
  return type(f) == "table" and type(f.IsShown) == "function" and f:IsShown() == true
end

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
  if isShownFrame(_G.SendMailFrame) or isShownFrame(_G.MailFrame) or isInteracting("MailInfo") then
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
  return string.format("|T%s:%d:%d:0:0:64:64:5:59:5:59|t", tostring(path), size, size)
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
    pane = { 1.00, 0.96, 0.88 }, paneAlpha = 1.0,
    colors = {},
  },
  modern = {
    pane = { 0.10, 0.12, 0.16 }, paneAlpha = 0.97,
    colors = {
      rowBg = { 0.13, 0.15, 0.19, 0.96 }, rowHov = { 0.20, 0.24, 0.31, 0.98 }, rowBd = { 0.35, 0.42, 0.52, 1.00 },
      hotBg = { 0.16, 0.23, 0.30, 0.97 }, hotBd = { 0.45, 0.75, 0.95, 1.00 },
      emptyBg = { 0.10, 0.12, 0.16, 0.55 }, emptyBd = { 0.30, 0.38, 0.48, 0.70 },
      slotBg = { 0.07, 0.09, 0.12, 0.97 }, slotBd = { 0.38, 0.48, 0.60, 1.00 },
      barBg = { 0.08, 0.10, 0.13, 0.95 }, barBd = { 0.32, 0.40, 0.50, 0.95 },
      insetBg = { 0.11, 0.13, 0.18, 0.96 }, insetBd = { 0.35, 0.42, 0.52, 1.00 },
      inkRule = { 0.45, 0.55, 0.68, 0.55 },
    },
  },
  transparent = {
    pane = { 0.05, 0.06, 0.08 }, paneAlpha = 0.30,
    colors = {
      rowBg = { 0.08, 0.09, 0.11, 0.48 }, rowHov = { 0.16, 0.18, 0.22, 0.58 }, rowBd = { 0.45, 0.50, 0.58, 0.75 },
      hotBg = { 0.12, 0.20, 0.26, 0.58 }, hotBd = { 0.55, 0.80, 0.98, 0.90 },
      emptyBg = { 0.06, 0.07, 0.09, 0.35 }, emptyBd = { 0.35, 0.42, 0.52, 0.50 },
      slotBg = { 0.05, 0.06, 0.08, 0.52 }, slotBd = { 0.42, 0.52, 0.64, 0.80 },
      barBg = { 0.05, 0.06, 0.08, 0.45 }, barBd = { 0.35, 0.42, 0.52, 0.70 },
      insetBg = { 0.07, 0.08, 0.10, 0.50 }, insetBd = { 0.38, 0.44, 0.54, 0.80 },
      inkRule = { 0.50, 0.58, 0.70, 0.40 },
    },
  },
  midnight = {
    pane = { 0.06, 0.05, 0.13 }, paneAlpha = 0.98,
    colors = {
      rowBg = { 0.11, 0.10, 0.20, 0.96 }, rowHov = { 0.18, 0.16, 0.32, 0.98 }, rowBd = { 0.42, 0.36, 0.62, 1.00 },
      hotBg = { 0.20, 0.16, 0.34, 0.97 }, hotBd = { 0.72, 0.58, 1.00, 1.00 },
      emptyBg = { 0.08, 0.07, 0.16, 0.55 }, emptyBd = { 0.34, 0.28, 0.54, 0.65 },
      slotBg = { 0.06, 0.05, 0.12, 0.97 }, slotBd = { 0.46, 0.38, 0.68, 1.00 },
      barBg = { 0.06, 0.05, 0.13, 0.95 }, barBd = { 0.38, 0.32, 0.58, 0.95 },
      insetBg = { 0.09, 0.08, 0.18, 0.96 }, insetBd = { 0.42, 0.36, 0.62, 1.00 },
      inkRule = { 0.48, 0.40, 0.72, 0.55 },
    },
  },
}

local COLOR_SNAPSHOTS = {}

function Compat.GetTheme()
  local t = ns.db and ns.db.theme
  for _, name in ipairs(Compat.THEME_ORDER) do
    if t == name then return t end
  end
  return "classic"
end

-- Hide/show only the CENTER fill texture of a NineSlice frame (identified by
-- name or by its large geometry; unnamed regions are common). Returns true
-- when a center texture was found. Borders/corners stay visible.
local function collectSliceTextures(frame, out, depth)
  if type(frame) ~= "table" or depth > 2 then return end
  if type(frame.GetRegions) == "function" then
    for _, r in ipairs({ frame:GetRegions() }) do
      if type(r) == "table" and type(r.IsObjectType) == "function" and r:IsObjectType("Texture") then
        out[#out + 1] = r
      end
    end
  end
  if type(frame.GetChildren) == "function" then
    for _, c in ipairs({ frame:GetChildren() }) do
      collectSliceTextures(c, out, depth + 1)
    end
  end
end

local function hideNineSliceCenter(nsFrame, hide)
  if type(nsFrame) ~= "table" then return false end
  local textures = {}
  collectSliceTextures(nsFrame, textures, 0)
  local found = false
  for _, tex in ipairs(textures) do
    local n = type(tex.GetName) == "function" and tex:GetName() or nil
    local isCenter = (type(n) == "string" and n:find("Center", 1, true)) or false
    if not isCenter and type(tex.GetNumPoints) == "function" and type(tex.GetPoint) == "function" then
      -- The center fill is the only slice anchored to opposite corners.
      local hasTL, hasBR = false, false
      for i = 1, tex:GetNumPoints() or 0 do
        local p = tex:GetPoint(i)
        if p == "TOPLEFT" then hasTL = true elseif p == "BOTTOMRIGHT" then hasBR = true end
      end
      isCenter = hasTL and hasBR
    end
    if not isCenter and type(tex.GetWidth) == "function" and type(tex.GetHeight) == "function" then
      local w = tex:GetWidth() or 0
      local h = tex:GetHeight() or 0
      if w > 80 and h > 80 then isCenter = true end
    end
    if isCenter then
      found = true
      if hide then tex:Hide() else tex:Show() end
    end
  end
  return found
end


-- Recursively locate the NineSlice frame belonging to a window/pane (it may
-- be exposed as .NineSlice or only exist as an unnamed/named child frame).
local function findNineSliceFrame(root)
  if type(root) ~= "table" then return nil end
  if type(root.NineSlice) == "table" then return root.NineSlice end
  local visited, queue = {}, {}
  local function add(f)
    if type(f) == "table" and not visited[f] then visited[f] = true; queue[#queue + 1] = f end
  end
  add(root)
  local i = 1
  while i <= #queue and i <= 120 do
    local f = queue[i]; i = i + 1
    if f ~= root and type(f.GetName) == "function" then
      local n = f:GetName()
      if type(n) == "string" and n:find("NineSlice", 1, true) then return f end
    end
    if type(f.GetChildren) == "function" then
      for _, c in ipairs({ f:GetChildren() }) do add(c) end
    end
  end
  return nil
end

function Compat.ApplyPaneTheme(pane, theme)
  if type(pane) ~= "table" or type(pane.parchment) ~= "table" then return end
  theme = theme or Compat.GetTheme()
  local pal = THEME_PALETTES[theme] or THEME_PALETTES.classic
  local userAlpha = 0.94
  if ns.db and ns.db.panelAlpha then
    userAlpha = math.max(0.15, math.min(1.0, (tonumber(ns.db.panelAlpha) or 94) / 100))
  end
  local vigs = { pane.vigTop, pane.vigBot, pane.vigLeft, pane.vigRight }
  if theme == "classic" then
    if type(pane.themeBg) == "table" and type(pane.themeBg.Hide) == "function" then pane.themeBg:Hide() end
    pane.parchment:Show()
    pane.parchment:SetAlpha(userAlpha)
    pane.parchment:SetVertexColor(1.00, 0.96, 0.88, 1.0)
    if type(pane.grain) == "table" and type(pane.grain.Show) == "function" then pane.grain:Show() end
    for _, v in ipairs(vigs) do
      if type(v) == "table" and type(v.Show) == "function" then v:Show() end
    end
    local nsFrame = findNineSliceFrame(pane)
    if type(nsFrame) == "table" and type(nsFrame.Show) == "function" then
      nsFrame:Show()
      hideNineSliceCenter(nsFrame, false)
    end
  else
    pane.parchment:Hide()
    local bg = pane.themeBg
    if type(bg) ~= "table" then
      bg = pane:CreateTexture(nil, "BACKGROUND", nil, 1)
      bg:SetPoint("TOPLEFT", pane, "TOPLEFT", 3, -3)
      bg:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -3, 3)
      bg:SetTexture("Interface\\Buttons\\WHITE8X8")
      pane.themeBg = bg
    end
    local a = (pal.paneAlpha or 0.97) * userAlpha
    bg:SetVertexColor(pal.pane[1], pal.pane[2], pal.pane[3], a)
    bg:Show()
    if type(pane.grain) == "table" and type(pane.grain.Hide) == "function" then pane.grain:Hide() end
    for _, v in ipairs(vigs) do
      if type(v) == "table" and type(v.Hide) == "function" then v:Hide() end
    end
    -- The InsetFrameTemplate's own NineSlice center fill is opaque: hide it
    -- in every non-classic theme so the themed fill shows cleanly (whole
    -- NineSlice as a last-resort fallback for Transparent when the center
    -- texture still cannot be identified).
    local nsFrame = findNineSliceFrame(pane)
    if type(nsFrame) == "table" and type(nsFrame.Show) == "function" then
      nsFrame:Show()
      if not hideNineSliceCenter(nsFrame, true) and theme == "transparent" then
        nsFrame:Hide()
      end
    end
  end
end

function Compat.ApplyTheme()
  local theme = Compat.GetTheme()
  local pal = THEME_PALETTES[theme] or THEME_PALETTES.classic
  local targets = {}
  if ns.Panel and type(ns.Panel.COLOR) == "table" then targets[#targets + 1] = ns.Panel.COLOR end
  if ns.Settings and type(ns.Settings.COLOR) == "table" then targets[#targets + 1] = ns.Settings.COLOR end
  for _, tbl in ipairs(targets) do
    local orig = COLOR_SNAPSHOTS[tbl]
    if not orig then
      orig = {}
      for k, v in pairs(tbl) do
        if type(v) == "table" then orig[k] = { v[1], v[2], v[3], v[4] } end
      end
      COLOR_SNAPSHOTS[tbl] = orig
    end
    local src = (theme == "classic") and orig or pal.colors
    for k, vals in pairs(src) do
      local cur = tbl[k]
      if type(cur) == "table" and type(vals) == "table" then
        for i = 1, 4 do
          if vals[i] ~= nil then cur[i] = vals[i] end
        end
      end
    end
  end
  if ns.Fonts and ns.Fonts.ApplyInkTheme then ns.Fonts:ApplyInkTheme() end
  if Compat._themePanes then
    for pane in pairs(Compat._themePanes) do
      Compat.ApplyPaneTheme(pane, theme)
    end
  end
end

-- Native Blizzard Inset / NineSlice parchment panel with aspect-preserving stationery texture
-- (no torn borders or stretching) and soft inner edge shadow vignettes.
-- Makes the OUTER window frame itself translucent in the Transparent
-- theme: a ButtonFrameTemplate's NineSlice center fill (and any backdrop
-- fallback color) is opaque, so a translucent pane over it still looks
-- solid. Hiding the center in Transparent lets the world show through;
-- borders, portrait and close button stay. Restored for other themes.
function Compat.ApplyWindowTheme(frame, theme)
  if type(frame) ~= "table" then return end
  theme = theme or Compat.GetTheme()
  if type(frame.SetBackdropColor) == "function" and type(frame.GetBackdrop) == "function" then
    local ok, bd = pcall(frame.GetBackdrop, frame)
    if ok and type(bd) == "table" then
      local ua = 0.94
      if ns.db and ns.db.panelAlpha then ua = math.max(0.15, math.min(1.0, (tonumber(ns.db.panelAlpha) or 94) / 100)) end
      if theme == "transparent" then
        frame:SetBackdropColor(0.05, 0.06, 0.08, 0.30 * ua)
      elseif theme == "modern" then
        frame:SetBackdropColor(0.08, 0.10, 0.13, 0.95 * ua)
      elseif theme == "midnight" then
        frame:SetBackdropColor(0.06, 0.05, 0.13, 0.98 * ua)
      else
        frame:SetBackdropColor(0.11, 0.09, 0.07, 0.98 * ua)
      end
      return
    end
  end
  local nsFrame = findNineSliceFrame(frame)
  if type(nsFrame) == "table" and type(nsFrame.Show) == "function" then
    nsFrame:Show()
    if theme == "transparent" then
      if not hideNineSliceCenter(nsFrame, true) then nsFrame:Hide() end
    else
      hideNineSliceCenter(nsFrame, false)
    end
  end
  if type(frame.Bg) == "table" and type(frame.Bg.Hide) == "function" then
    if theme == "transparent" then frame.Bg:Hide() else frame.Bg:Show() end
  end
end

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
      end
    end
  end

  -- Hide InsetFrameTemplate's default dark rock fill so warm parchment shows cleanly.
  if type(pane.Bg) == "table" and type(pane.Bg.Hide) == "function" then
    pane.Bg:Hide()
  end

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
    -- Crop strictly inside QuestBG-Parchment's ragged edges for smooth, high-res parchment
    bg:SetTexCoord(l + du * 0.10, r - du * 0.12, t + dv * 0.09, b - dv * 0.09)
  else
    bg:SetTexture("Interface\\QuestFrame\\QuestBG")
    bg:SetTexCoord(0.08, 0.56, 0.08, 0.66)
  end
  bg:SetVertexColor(1.00, 0.96, 0.88, 1.0)
  pane.parchment = bg

  -- 1:1 native-pixel tiled fine grain overlay (eliminates both blur on wide panes and pixelation)
  local grain = pane:CreateTexture(nil, "BACKGROUND", nil, 2)
  grain:SetPoint("TOPLEFT", pane, "TOPLEFT", inset, -inset)
  grain:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -inset, inset)
  grain:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble", "REPEAT", "REPEAT")
  if type(grain.SetHorizTile) == "function" then grain:SetHorizTile(true) end
  if type(grain.SetVertTile) == "function" then grain:SetVertTile(true) end
  grain:SetVertexColor(1.00, 0.94, 0.80, 0.14)
  pane.grain = grain

  -- Soft inner shadow vignettes around parchment perimeter (smooth blend into Inset frame).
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

  if not Compat._themePanes then Compat._themePanes = {} end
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
  bag  = { 1.00, 0.86, 0.16, 1.00 }, -- yellow (top-left corner)
  bank = { 0.24, 0.72, 1.00, 1.00 }, -- blue (top-right corner)
  mail = { 0.98, 0.98, 1.00, 1.00 }, -- white (bottom-left corner)
}

Compat.SOURCE_HEX = {
  bag  = "ffdc28",
  bank = "3db8ff",
  mail = "ffffff",
}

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
    local okSw, sw = pcall(CreateFrame, "Frame", nil, btn, "BackdropTemplate")
    if not okSw or type(sw) ~= "table" then sw = CreateFrame("Frame", nil, btn) end
    sw:SetSize(9, 9)
    sw:SetPoint("LEFT", cb, "RIGHT", 1, 0)
    sw:EnableMouse(false)
    if type(sw.SetBackdrop) == "function" then
      sw:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
      local c = Compat.SOURCE_COLORS[swatchSrc]
      sw:SetBackdropColor(c[1], c[2], c[3], 1)
      sw:SetBackdropBorderColor(0.12, 0.08, 0.04, 0.95)
    end
    btn.swatch = sw
    leftAnchor = sw
    swatchExtra = 12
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

  local function addStrip(layer, subLvl, w, row, r, g, b, a)
    local t = f:CreateTexture(nil, layer, nil, subLvl)
    t:SetSize(w, 1)
    if corner == "TOPLEFT" then
      t:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -row)
    elseif corner == "TOPRIGHT" then
      t:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -row)
    else
      t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, row)
    end
    t:SetColorTexture(r, g, b, a)
    if type(t.SetSnapToPixelGrid) == "function" then pcall(t.SetSnapToPixelGrid, t, false) end
    if type(t.SetTexelSnappingBias) == "function" then pcall(t.SetTexelSnappingBias, t, 0) end
    return t
  end

  -- Dark diagonal backing + crisp colored corner triangle (zero external assets, 45-deg smooth edge)
  for row = 0, sz - 1 do
    addStrip("OVERLAY", 2, sz - row, row, 0.04, 0.03, 0.02, 0.92)
  end
  local fillSz = math.max(3, sz - 2)
  for row = 0, fillSz - 1 do
    addStrip("OVERLAY", 3, fillSz - row, row, color[1], color[2], color[3], color[4] or 1)
  end
  f.corner = corner
  f.color = color
  f:Hide()
  return f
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
          if unify then
            local k = it.id or lowName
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
                sender = it.sender,
                daysLeft = it.daysLeft,
              }
              oMap[itemSrc] = h
              agg.holders[#agg.holders + 1] = h
            end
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
            local k = it.id or lowName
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
                sender = it.sender,
                daysLeft = it.daysLeft,
              }
              sBucket[k] = agg
              out[#out + 1] = agg
            end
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

  if not hasQ then
    return baseList
  end
  local filtered = {}
  for i = 1, #baseList do
    local entry = baseList[i]
    if strFind(entry._low, q, 1, true) then
      filtered[#filtered + 1] = entry
    end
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
end
