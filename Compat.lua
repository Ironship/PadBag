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

function Compat.SetLiveGamepadActive(active)
  if active == true or active == false then
    Compat.livePadActive = active
  end
end

function Compat.IsGamepadMode()
  if type(C_InputInterfaceStyle) == "table" and type(C_InputInterfaceStyle.GetCurrentStyle) == "function"
      and type(Enum) == "table" and type(Enum.InputDeviceInterfaceType) == "table" then
    local ok, style = pcall(C_InputInterfaceStyle.GetCurrentStyle)
    if ok and style ~= nil then
      return style == Enum.InputDeviceInterfaceType.Gamepad
    end
  end
  if type(InputUtil) == "table" and type(InputUtil.IsGamepadUIEnabled) == "function" then
    local ok, uiPad = pcall(InputUtil.IsGamepadUIEnabled)
    if ok and type(uiPad) == "boolean" then
      return uiPad
    end
  end
  if ConsolePort and type(ConsolePort.IsCursorActive) == "function" then
    local ok, active = pcall(ConsolePort.IsCursorActive, ConsolePort)
    if ok and active then return true end
  end
  if Compat.livePadActive ~= nil then
    return Compat.livePadActive == true
  end
  if type(C_GamePad) == "table" and type(C_GamePad.IsEnabled) == "function" then
    local ok, enabled = pcall(C_GamePad.IsEnabled)
    if ok and enabled then
      if type(IsGamePadFreelookEnabled) == "function" then
        local ok2, fl = pcall(IsGamePadFreelookEnabled)
        if ok2 and fl then return true end
      end
      if type(IsGamePadCursorControlEnabled) == "function" then
        local ok3, cur = pcall(IsGamePadCursorControlEnabled)
        if ok3 and cur then return true end
      end
    end
  end
  return false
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
