-- PadBag: SavedVariables, defaults, alt bag caching, events, slash commands, and PadBagAPI.
local ADDON, ns = ...

ns.ADDON = ADDON
ns.VERSION = (type(C_AddOns) == "table" and type(C_AddOns.GetAddOnMetadata) == "function" and C_AddOns.GetAddOnMetadata(ADDON, "Version"))
  or (type(GetAddOnMetadata) == "function" and GetAddOnMetadata(ADDON, "Version"))
  or "0.1.34"

local DEFAULTS = {
  enabled = true,
  replaceBlizzard = true,   -- replace default Blizzard bags with unified PadBag window
  language = "auto",        -- "auto" | "enUS" | "plPL" | ...

  -- Auto-open contexts
  autoOpenMerchant = true,
  autoOpenBank = true,
  autoOpenMail = false,     -- PadMail handles auto-open bags itself; avoid double toggle
  autoOpenAH = false,
  autoOpenTrade = false,

  -- Bag behavior
  autoSellJunk = false,     -- off by default for safety
  junkMaxValue = 0,         -- max sell price per junk item in copper, 0 = unlimited
  junkExcludeProfessions = true,  -- never junk-sell crafting reagents / trade-profession items
  junkExcludeEquippable = true,   -- never junk-sell equippable items (tools, gear)
  groupByCategory = false,  -- visually group & sort items by category in All view
  showEmptySlots = true,    -- show empty slots in All view
  showItemLevel = true,     -- show item level badge on armor/weapons
  showVendorPrice = true,   -- show vendor sell price in inspector
  sortMode = "category",    -- "category" | "quality" | "native"
  sortReverse = false,
  sortInterval = 0.08,      -- 0.05..0.30s throttled step interval
  printSummary = true,
  playSound = true,

  -- Gamepad & appearance
  alwaysShowHints = false,
  panelScale = 100,         -- 75..135 (%)
  fontScale = 100,          -- 75..150 (%) text-only size, independent of panelScale
  theme = "classic",        -- "classic" | "modern" | "transparent" | "midnight"
  bagCols = 15,             -- 8..16 columns in dynamic bag grid
  slotSize = 38,            -- 32..48 px slot size
  panelAlpha = 95,          -- 15..100 (%)
  fadeWhenMoving = true,    -- fade entire PadBag window while moving
  fadeWhenMovingPct = 30,   -- 5..85 (% transparency added while moving)
  dontFadeItemIcons = true, -- keep item icons at 100% opacity while window fades during movement
  uiAnimations = "subtle",  -- "off" | "subtle" | "full"

  -- Persistent state (preserved on ResetDefaults)
  window = nil,
  panelPos = nil,
  collapsedGroups = {},     -- [groupKey] = true
  chars = {},               -- [realmKey][charName] = { class, money, used, total, free, lastSeen, items = { ... } }
  itemRequests = { rev = 0, updatedAt = 0, realms = {} },
}

ns.DEFAULTS = DEFAULTS

local function copyTable(src)
  local out = {}
  for k, v in pairs(src) do
    out[k] = type(v) == "table" and copyTable(v) or v
  end
  return out
end

local function ensureDB()
  if ns.db and ns.db == PadBagDB then return end
  if type(PadBagDB) ~= "table" then PadBagDB = {} end
  for k, v in pairs(DEFAULTS) do
    if PadBagDB[k] == nil then
      PadBagDB[k] = type(v) == "table" and copyTable(v) or v
    end
  end
  if type(PadBagDB.chars) ~= "table" then PadBagDB.chars = {} end
  if type(PadBagDB.collapsedGroups) ~= "table" then PadBagDB.collapsedGroups = {} end
  ns.db = PadBagDB
  if ns.Requests and ns.Requests.Register then
    ns.Requests:Register(PadBagDB, function()
      if ns.Panel then
        if ns.Panel.reqUI and ns.Panel.reqUI.OnExternalChange then ns.Panel.reqUI:OnExternalChange() end
        if ns.Panel.frame and ns.Panel.frame:IsShown() then ns.Panel:RequestRefresh() end
      end
    end)
  end
end

function ns.Print(msg)
  if type(DEFAULT_CHAT_FRAME) == "table" and type(DEFAULT_CHAT_FRAME.AddMessage) == "function" then
    DEFAULT_CHAT_FRAME:AddMessage(ns.L("chatPrefix") .. tostring(msg))
  end
end

local scheduleGen = {}
function ns.ScheduleOnce(tag, delay, fn)
  local gen = (scheduleGen[tag] or 0) + 1
  scheduleGen[tag] = gen
  if type(fn) ~= "function" then return end
  if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
    C_Timer.After(delay, function()
      if scheduleGen[tag] == gen then fn() end
    end)
  end
end

function ns.RealmKey()
  local realm = type(GetNormalizedRealmName) == "function" and GetNormalizedRealmName() or nil
  if type(realm) ~= "string" or realm == "" then
    realm = type(GetRealmName) == "function" and GetRealmName() or nil
  end
  if type(realm) ~= "string" or realm == "" then
    if ns.Compat and ns.Compat.HasRegionalUniqueNames and ns.Compat.HasRegionalUniqueNames() then
      local region = type(GetCurrentRegionName) == "function" and GetCurrentRegionName() or ""
      local ruleset = ns.Compat.GetRegionalRuleset()
      realm = (type(region) == "string" and region ~= "") and (region .. "-" .. ruleset) or ruleset
    else
      realm = "Default"
    end
  end
  local faction = (type(UnitFactionGroup) == "function" and UnitFactionGroup("player")) or "Neutral"
  return tostring(realm) .. ":" .. tostring(faction)
end

-- Saves a compact cross-alt snapshot of the current character's bags and gold.
function ns.SaveCurrentCharacterSnapshot()
  if not ns.db then return end
  local name = ns.Compat.GetPlayerName()
  if type(name) ~= "string" or name == "" then return end
  local classToken = "PRIEST"
  if type(UnitClass) == "function" then
    local _, tok = UnitClass("player")
    if ns.Compat.IsReadable(tok) and type(tok) == "string" and tok ~= "" then classToken = tok end
  end

  local key = ns.RealmKey()
  ns.db.chars[key] = ns.db.chars[key] or {}

  local items = {}
  local totalSlots, freeSlots, usedSlots = 0, 0, 0
  local bagIDs = ns.Compat.GetPlayerBagIDs(false)
  ns._uncachedSnapItems = ns._uncachedSnapItems or {}
  for _, bag in ipairs(bagIDs) do
    local num = ns.Compat.GetBagNumSlots(bag)
    local free = ns.Compat.GetBagFreeSlots(bag)
    free = tonumber(free) or 0
    totalSlots = totalSlots + num
    freeSlots = freeSlots + free
    for slot = 1, num do
      local info = ns.Compat.GetBagItemInfo(bag, slot)
      if info and info.itemID then
        usedSlots = usedSlots + 1
        local itemName, _, _, _, _, _, _, _, _, _, _, _, _, bindType = ns.Compat.GetItemInfo(info.link or info.itemID)
        if itemName == nil then
          ns._uncachedSnapItems[info.itemID] = true
        end
        local bindState = ns.Compat.GetBagItemBindState and ns.Compat.GetBagItemBindState(bag, slot, info.isBound, bindType, info.link) or nil
        local isSoulbound = (bindState == "soulbound") or (bindState == nil and info.isBound == true and bindType ~= 7 and bindType ~= 8 and bindType ~= 9)
        items[#items + 1] = {
          id = info.itemID,
          link = info.link,
          icon = info.icon,
          count = info.count,
          quality = info.quality,
          isBound = isSoulbound,
          name = (type(itemName) == "string" and itemName ~= "" and itemName)
            or (type(info.link) == "string" and info.link:match("%[(.-)%]"))
            or ("Item #" .. tostring(info.itemID)),
          bag = bag,
          slot = slot,
        }
      end
    end
  end

  -- Guard against wiping cached bags during early loading screens before container data arrives
  if totalSlots <= 0 then return end

  ns._bagDirty = false
  ns._snapQueued = false
  ns._cacheRev = (ns._cacheRev or 0) + 1
  if ns.Requests and ns.Requests.InvalidateCache then ns.Requests:InvalidateCache() end
  ns.db.chars[key][name] = {
    class = classToken,
    money = (type(GetMoney) == "function" and GetMoney()) or 0,
    used = usedSlots,
    free = freeSlots,
    total = totalSlots,
    lastSeen = type(time) == "function" and time() or 0,
    items = items,
  }
end

function ns.UpdateCurrentCharacterMoney()
  local money = (type(GetMoney) == "function" and GetMoney()) or 0
  if not ns.db then return money end
  local name = ns.Compat.GetPlayerName()
  if type(name) ~= "string" or name == "" then return money end
  local bucket = ns.db.chars and ns.db.chars[ns.RealmKey()]
  local entry = bucket and bucket[name]
  if type(entry) == "table" then
    entry.money = money
    if type(time) == "function" then entry.lastSeen = time() end
  else
    ns._bagDirty = true
    if not ns._snapQueued then
      ns._snapQueued = true
      ns.ScheduleOnce("pb_snapshot", 0.35, function()
        ns._snapQueued = false
        ns.SaveCurrentCharacterSnapshot()
      end)
    end
  end
  return money
end

function ns.GetRealmCharacters()
  if not ns.db then return {}, 0 end
  if ns._bagDirty or ns._snapQueued then
    if ns.Engine then ns.Engine._needsSortCache = nil end
    ns.SaveCurrentCharacterSnapshot()
  end
  local bucket = ns.db.chars[ns.RealmKey()] or {}
  local current = ns.Compat.GetPlayerName()
  local list = {}
  local totalGold = 0
  for charName, data in pairs(bucket) do
    if type(data) == "table" then
      local money = tonumber(data.money) or 0
      totalGold = totalGold + money
      list[#list + 1] = {
        name = charName,
        class = data.class or "PRIEST",
        money = money,
        used = tonumber(data.used) or 0,
        free = tonumber(data.free) or 0,
        total = tonumber(data.total) or 0,
        lastSeen = tonumber(data.lastSeen) or 0,
        items = type(data.items) == "table" and data.items or {},
        isSelf = (current ~= nil and charName == current),
      }
    end
  end
  table.sort(list, function(a, b)
    if a.isSelf ~= b.isSelf then return a.isSelf end
    if a.money ~= b.money then return a.money > b.money end
    return ns.Compat.LowerUTF8(a.name) < ns.Compat.LowerUTF8(b.name)
  end)
  return list, totalGold
end

function ns.UpdateInputHints()
  if ns.Panel and ns.Panel.UpdateInputHints then
    ns.Panel:UpdateInputHints()
  end
  if ns.Settings and ns.Settings.UpdateInputHints then
    ns.Settings:UpdateInputHints()
  end
end

function ns.Set(key, value)
  if not ns.db then return end
  if key == "uiAnimations" and value ~= "off" and value ~= "subtle" and value ~= "full" then
    value = "subtle"
  end
  ns.db[key] = value
  if key == "language" then
    ns.UpdateLanguage()
    if ns.Settings and ns.Settings.Relocalize then ns.Settings:Relocalize() end
    if ns.Panel and ns.Panel.Relocalize then ns.Panel:Relocalize() end
  elseif key == "alwaysShowHints" then
    ns.UpdateInputHints()
  elseif key == "fontScale" then
    if ns.Fonts and ns.Fonts.Update then ns.Fonts:Update() end
  elseif key == "uiAnimations" then
    if ns.Anim then
      ns.Anim:StopAll("moveFade")
      ns.Anim:SyncLoops()
    end
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.Refresh then
      ns.Panel:Refresh()
    end
    if ns.Settings and ns.Settings.Refresh then ns.Settings:Refresh() end
    return
  elseif key == "fadeWhenMoving" or key == "fadeWhenMovingPct" or key == "dontFadeItemIcons" then
    if ns.Panel and ns.Panel.UpdateMoveFade then ns.Panel:UpdateMoveFade(false) end
    if ns.Settings and ns.Settings.Refresh then ns.Settings:Refresh() end
    return
  elseif key == "theme" or key == "panelAlpha" then
    if ns.Compat and ns.Compat.ApplyTheme then ns.Compat.ApplyTheme() end
  elseif key == "enabled" then
    if not value then
      if ns.Engine and ns.Engine.Stop then ns.Engine:Stop(false) end
      if ns.Panel and ns.Panel.Hide then ns.Panel:Hide() end
      if ns.Panel and ns.Panel.SuppressBlizzardBags then ns.Panel:SuppressBlizzardBags(false) end
    end
  elseif key == "replaceBlizzard" then
    if not value and ns.Panel and ns.Panel.SuppressBlizzardBags then
      ns.Panel:SuppressBlizzardBags(false)
    end
  elseif key == "autoOpenBank" then
    if not ns._syncingCompanionAutoOpen and type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.SetAutoOpenBags) == "function" then
      ns._syncingCompanionAutoOpen = true
      pcall(_G.PadBankAPI.SetAutoOpenBags, value == true)
      ns._syncingCompanionAutoOpen = nil
    end
  elseif key == "autoOpenMail" then
    if not ns._syncingCompanionAutoOpen and type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.SetAutoOpenBags) == "function" then
      ns._syncingCompanionAutoOpen = true
      pcall(_G.PadMailAPI.SetAutoOpenBags, value == true)
      ns._syncingCompanionAutoOpen = nil
    end
  end
  if ns.Panel and ns.Panel.ApplySettings then ns.Panel:ApplySettings() end
  if ns.Panel and ns.Panel.Refresh then ns.Panel:Refresh() end
  if ns.Settings and ns.Settings.Refresh then ns.Settings:Refresh() end
end

function ns.ResetDefaults()
  if not ns.db then return end
  local keepChars = ns.db.chars
  local keepRequests = ns.db.itemRequests
  for k, v in pairs(DEFAULTS) do
    if k ~= "chars" and k ~= "itemRequests" then
      ns.db[k] = type(v) == "table" and copyTable(v) or v
    end
  end
  ns.db.chars = keepChars
  ns.db.itemRequests = keepRequests
  ns.UpdateLanguage()
  if ns.Fonts and ns.Fonts.Update then ns.Fonts:Update() end
  if ns.Anim then
    ns.Anim:StopAll("moveFade")
    ns.Anim:SyncLoops()
  end
  if ns.Compat and ns.Compat.ApplyTheme then ns.Compat.ApplyTheme() end
  if ns.Settings and ns.Settings.Relocalize then ns.Settings:Relocalize() end
  if ns.Panel and ns.Panel.Relocalize then ns.Panel:Relocalize() end
  if ns.Panel and ns.Panel.ApplySettings then ns.Panel:ApplySettings() end
  if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.ApplyPosition then
    ns.Panel:ApplyPosition()
  end
  if ns.Settings and ns.Settings.window and ns.Settings.window:IsShown() then
    ns.Settings.window:ClearAllPoints()
    ns.Settings.window:SetPoint("CENTER")
  end
  if ns.Panel and ns.Panel.Refresh then ns.Panel:Refresh() end
  if ns.Settings and ns.Settings.Refresh then ns.Settings:Refresh() end
  ns.UpdateInputHints()
end

------------------------------------------------------------------------
-- Event hub
------------------------------------------------------------------------

local events = CreateFrame("Frame")
local registeredEvents = {
  "ADDON_LOADED",
  "PLAYER_LOGIN",
  "PLAYER_ENTERING_WORLD",
  "PLAYER_LOGOUT",
  "BAG_UPDATE_DELAYED",
  "BAG_UPDATE_COOLDOWN",
  "ITEM_LOCK_CHANGED",
  "GET_ITEM_INFO_RECEIVED",
  "PLAYER_MONEY",
  "CURRENCY_DISPLAY_UPDATE",
  "CURSOR_CHANGED",
  "MERCHANT_SHOW",
  "MERCHANT_CLOSED",
  "BANKFRAME_OPENED",
  "BANKFRAME_CLOSED",
  "MAIL_SHOW",
  "MAIL_CLOSED",
  "TRADE_SHOW",
  "TRADE_CLOSED",
  "AUCTION_HOUSE_SHOW",
  "AUCTION_HOUSE_CLOSED",
  "PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
  "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
  "LOOT_OPENED",
  "LOOT_CLOSED",
  "PLAYER_REGEN_DISABLED",
  "PLAYER_REGEN_ENABLED",
  "PLAYER_STARTED_MOVING",
  "PLAYER_STOPPED_MOVING",
  "INPUT_DEVICE_INTERFACE_TRANSITION",
  "GAME_PAD_ACTIVE_CHANGED",
  "LEARNED_SPELL_IN_TAB",
  "NEW_RECIPE_LEARNED",
  "SKILL_LINES_CHANGED",
  "PLAYER_LEVEL_UP",
  "PLAYER_SPECIALIZATION_CHANGED",
  "NEW_PET_ADDED",
  "NEW_MOUNT_ADDED",
  "NEW_TOY_ADDED",
  "COMPANION_LEARNED",
  "TRANSMOG_COLLECTION_UPDATED",
}

for _, ev in ipairs(registeredEvents) do
  pcall(events.RegisterEvent, events, ev)
end

local function debouncedSnapshot()
  ns._bagDirty = true
  if ns.Compat and ns.Compat.InCombat and ns.Compat.InCombat() then return end
  if ns._snapQueued then return end
  ns._snapQueued = true
  ns.ScheduleOnce("pb_snapshot", 0.35, function()
    ns._snapQueued = false
    if ns.Compat and ns.Compat.InCombat and ns.Compat.InCombat() then return end
    if ns.Engine then ns.Engine._needsSortCache = nil end
    ns.SaveCurrentCharacterSnapshot()
  end)
end

local function afterContextOpen()
  if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
    ns.Panel:ApplyPosition()
    ns.Panel:RequestRefresh()
  end
end

local function afterContextClose()
  if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
    if ns.Panel.companionFocus and not ns.Panel:GetCompanionInfo() then
      ns.Panel:SetCompanionFocus(false, true)
    end
    ns.Panel:ApplyPosition()
    ns.Panel:RequestRefresh()
  end
end

local function handleContextShow(kind)
  local baganatorLoaded = (type(_G.Baganator) == "table")
  if kind == "merchant" then
    ns.merchantOpen = true
    if ns.db and ns.db.enabled then
      if not baganatorLoaded and ns.db.autoOpenMerchant and ns.Panel and ns.Panel.OpenAuto then
        ns.Panel:OpenAuto("merchant")
      end
      if ns.db.autoSellJunk and ns.Engine and ns.Engine.SellJunk then
        ns.ScheduleOnce("pb_autosell", 0.25, function()
          if ns.merchantOpen and ns.db and ns.db.autoSellJunk then
            ns.Engine:SellJunk(true)
          end
        end)
      end
    end
  elseif kind == "bank" then
    ns.bankOpen = true
    -- When PadBank is loaded & enabled, let PadBank coordinate bank bag opening cleanly without racing or stealing focus.
    local padBankManaged = type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.IsEnabled) == "function" and _G.PadBankAPI.IsEnabled()
    if not baganatorLoaded and ns.db and ns.db.enabled and ns.db.autoOpenBank and ns.Panel and ns.Panel.OpenAuto and not padBankManaged then
      ns.Panel:OpenAuto("bank")
    end
  elseif kind == "mail" then
    ns.mailOpen = true
    local padMailManaged = type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.IsEnabled) == "function" and _G.PadMailAPI.IsEnabled()
    if not baganatorLoaded and ns.db and ns.db.enabled and ns.db.autoOpenMail and ns.Panel and ns.Panel.OpenAuto and not padMailManaged then
      ns.Panel:OpenAuto("mail")
    end
  elseif kind == "trade" then
    ns.tradeOpen = true
    if not baganatorLoaded and ns.db and ns.db.enabled and ns.db.autoOpenTrade and ns.Panel and ns.Panel.OpenAuto then
      ns.Panel:OpenAuto("trade")
    end
  elseif kind == "ah" then
    ns.ahOpen = true
    if not baganatorLoaded and ns.db and ns.db.enabled and ns.db.autoOpenAH and ns.Panel and ns.Panel.OpenAuto then
      ns.Panel:OpenAuto("ah")
    end
  end
  afterContextOpen()
end

local function handleContextClose(kind)
  if kind == "merchant" then
    ns.merchantOpen = false
  elseif kind == "bank" then
    ns.bankOpen = false
  elseif kind == "mail" then
    ns.mailOpen = false
  elseif kind == "trade" then
    ns.tradeOpen = false
  elseif kind == "ah" then
    ns.ahOpen = false
  end
  if ns.Panel and ns.Panel.CloseAuto then ns.Panel:CloseAuto(kind) end
  afterContextClose()
end

local function interactionTypeToKind(interactionType)
  local it = type(Enum) == "table" and Enum.PlayerInteractionType or nil
  if type(it) ~= "table" or interactionType == nil then return nil end
  if interactionType == it.Merchant then return "merchant" end
  if interactionType == it.Banker then return "bank" end
  if interactionType == it.MailInfo then return "mail" end
  if interactionType == it.TradePartner then return "trade" end
  if interactionType == it.Auctioneer then return "ah" end
  return nil
end

events:SetScript("OnEvent", function(_, event, arg1, arg2)
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON then return end
    events:UnregisterEvent("ADDON_LOADED")
    ensureDB()
    ns.UpdateLanguage()
    if ns.Compat and ns.Compat.ApplyTheme then ns.Compat.ApplyTheme() end
    if ns.Settings and ns.Settings.RegisterOptionsLauncher then
      ns.Settings:RegisterOptionsLauncher()
    end
    if ns.Panel and ns.Panel.InstallBagHooks then
      ns.Panel:InstallBagHooks()
    end
    return
  end

  if event == "PLAYER_STARTED_MOVING" then
    ns.isPlayerMoving = true
    if ns.Panel and ns.Panel.UpdateMoveFade then ns.Panel:UpdateMoveFade(false) end
    return
  end

  if event == "PLAYER_STOPPED_MOVING" then
    ns.isPlayerMoving = false
    if ns.Panel and ns.Panel.UpdateMoveFade then ns.Panel:UpdateMoveFade(false) end
    return
  end

  if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
    ns.isPlayerMoving = (type(IsPlayerMoving) == "function" and IsPlayerMoving() == true) or false
    ensureDB()
    local initialLogin = (event == "PLAYER_LOGIN") or (not ns._loginInitialized)
    if initialLogin then
      ns._loginInitialized = true
      ns.UpdateLanguage()
      if ns.Compat and ns.Compat.ApplyTheme then ns.Compat.ApplyTheme() end
      if ns.Compat and ns.Compat.livePadActive == nil and ns.Compat.InitInputMode then
        ns.Compat.InitInputMode()
      end
      if ns.Engine then ns.Engine._needsSortCache = nil end
      ns.SaveCurrentCharacterSnapshot()
    else
      if ns.Compat and ns.Compat.livePadActive == nil and ns.Compat.InitInputMode then
        ns.Compat.InitInputMode()
      end
      debouncedSnapshot()
    end
    if event == "PLAYER_ENTERING_WORLD" and ns.Requests and ns.Requests.ScheduleLoginNotice then
      ns.Requests:ScheduleLoginNotice()
    end
    if type(_G.Baganator) ~= "table" and ns.Panel and ns.Panel.InstallBagHooks then
      ns.Panel:InstallBagHooks()
      if ns.db and ns.db.enabled and ns.db.replaceBlizzard ~= false and not ns.Panel.showingBlizzard then
        ns.Panel:SuppressBlizzardBags(true)
      end
    end
    -- Preallocate PadBag's frame & live ContainerFrameItemButtonTemplate slots out of combat
    -- so opening bags for the very first time during combat never causes creation taint.
    -- Skip preallocation while Baganator is loaded (manual /pbag creates on demand).
    if type(_G.Baganator) ~= "table" and not ns.Compat.InCombat() and ns.Panel and ns.Panel.Create and not ns.Panel.frame then
      ns.Panel:Create()
      if ns.Panel.Refresh then ns.Panel:Refresh() end
    end
    -- Hook AlreadyKnown slash command & color picker so /ak <color> updates PadBag live.
    if not ns._akHooked and ns.Compat.IsAlreadyKnownAddonLoaded and ns.Compat.IsAlreadyKnownAddonLoaded() then
      ns._akHooked = true
      if type(hooksecurefunc) == "function" and type(SlashCmdList) == "table" and type(SlashCmdList.ALREADYKNOWN) == "function" then
        hooksecurefunc(SlashCmdList, "ALREADYKNOWN", function()
          if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
            ns.Panel:RequestRefresh()
          end
        end)
      end
      if type(_G.ColorPickerFrame) == "table" and type(_G.ColorPickerFrame.HookScript) == "function" then
        _G.ColorPickerFrame:HookScript("OnHide", function()
          if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
            ns.Panel:RequestRefresh()
          end
        end)
      end
    end
    return
  end

  if event == "PLAYER_LOGOUT" then
    if ns._bagDirty or ns._snapQueued then
      if ns.Engine then ns.Engine._needsSortCache = nil end
    ns.SaveCurrentCharacterSnapshot()
    end
    return
  end

  if event == "BAG_UPDATE_DELAYED" then
    if ns.Compat and ns.Compat.InvalidateBindCache then ns.Compat.InvalidateBindCache() end
    if ns.Requests and ns.Requests.InvalidateCache then ns.Requests:InvalidateCache() end
    debouncedSnapshot()
    if ns.Engine and ns.Engine.OnBagUpdate then ns.Engine:OnBagUpdate() end
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
      ns.Panel:RequestRefresh()
    end
    return
  end

  if event == "ITEM_LOCK_CHANGED" then
    if ns.Requests and ns.Requests.InvalidateCache then ns.Requests:InvalidateCache() end
    if ns.Engine and ns.Engine.OnLockChanged then ns.Engine:OnLockChanged() end
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.activeTab == "bags" then
      if ns.Panel.RefreshSlotLock then
        ns.Panel:RefreshSlotLock(arg1, arg2)
      end
    end
    return
  end

  if event == "GET_ITEM_INFO_RECEIVED" then
    if arg2 ~= false and arg1 ~= nil then
      if ns._uncachedSnapItems and ns._uncachedSnapItems[arg1] then
        ns._uncachedSnapItems[arg1] = nil
        debouncedSnapshot()
      end
      if ns._uncachedRealmItems and ns._uncachedRealmItems[arg1] then
        ns._uncachedRealmItems[arg1] = nil
        if ns.Compat and ns.Compat.InvalidateRealmMetaCache then
          ns.Compat.InvalidateRealmMetaCache(arg1)
        end
        if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown()
            and (ns.Panel.activeTab == "alts" or ns.Panel.activeTab == "search") then
          ns.Panel:RequestRefresh()
        end
      end
      if ns.Engine and ns.Engine._uncachedItems and ns.Engine._uncachedItems[arg1] then
        ns.Engine._uncachedItems[arg1] = nil
        ns.Engine._needsSortCache = nil
        if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
          ns.Panel:RequestRefresh()
        end
      end
    end
    return
  end

  if event == "BAG_UPDATE_COOLDOWN" then
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.activeTab == "bags" then
      if ns.Panel.RefreshCooldowns then
        ns.Panel:RefreshCooldowns()
      else
        ns.Panel:RequestRefresh()
      end
    end
    return
  end

  if event == "CURSOR_CHANGED" then
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
      if ns.Panel.RefreshCursorUI then
        ns.Panel:RefreshCursorUI()
      else
        ns.Panel:RequestRefresh()
      end
    end
    return
  end

  if event == "PLAYER_MONEY" then
    local money = ns.UpdateCurrentCharacterMoney()
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
      if ns.Panel.RefreshMoney then
        ns.Panel:RefreshMoney(money)
      end
    end
    return
  end

  if event == "CURRENCY_DISPLAY_UPDATE" then
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.activeTab == "alts" then
      ns.Panel:RequestRefresh()
    end
    return
  end

  if event == "LOOT_OPENED" or event == "LOOT_CLOSED" then
    ns.lootOpen = (event == "LOOT_OPENED")
    if ns.Gamepad and ns.Gamepad.SyncBridge then
      ns.Gamepad:SyncBridge()
    end
    return
  end

  if event == "MERCHANT_SHOW" then
    handleContextShow("merchant")
    return
  end

  if event == "MERCHANT_CLOSED" then
    handleContextClose("merchant")
    return
  end

  if event == "BANKFRAME_OPENED" then
    handleContextShow("bank")
    return
  end

  if event == "BANKFRAME_CLOSED" then
    if ns._bagDirty or ns._snapQueued then ns.SaveCurrentCharacterSnapshot() end
    handleContextClose("bank")
    return
  end

  if event == "MAIL_SHOW" then
    handleContextShow("mail")
    return
  end

  if event == "MAIL_CLOSED" then
    if ns._bagDirty or ns._snapQueued then ns.SaveCurrentCharacterSnapshot() end
    handleContextClose("mail")
    return
  end

  if event == "TRADE_SHOW" then
    handleContextShow("trade")
    return
  end

  if event == "TRADE_CLOSED" then
    handleContextClose("trade")
    return
  end

  if event == "AUCTION_HOUSE_SHOW" then
    handleContextShow("ah")
    return
  end

  if event == "AUCTION_HOUSE_CLOSED" then
    handleContextClose("ah")
    return
  end

  if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
    local kind = interactionTypeToKind(arg1)
    if kind then
      if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        handleContextShow(kind)
      else
        handleContextClose(kind)
      end
    end
    return
  end

  if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
    local inCombat = (event == "PLAYER_REGEN_DISABLED")
    if inCombat and ns.Engine and ns.Engine.Stop then ns.Engine:Stop(false) end
    if ns.Gamepad and ns.Gamepad.OnCombatChanged then
      ns.Gamepad:OnCombatChanged(inCombat)
    end
    if inCombat then
      if ns.Panel and ns.Panel.OnEnterCombat then
        ns.Panel:OnEnterCombat()
      elseif ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
        ns.Panel:UpdateChrome()
        ns.Panel:UpdateTrayText()
      end
    elseif ns.Panel and ns.Panel.OnLeaveCombat then
      ns.Panel:OnLeaveCombat()
    end
    if not inCombat and ns._bagDirty and not ns._snapQueued then
      debouncedSnapshot()
    end
    return
  end

  if event == "LEARNED_SPELL_IN_TAB" or event == "NEW_RECIPE_LEARNED"
      or event == "SKILL_LINES_CHANGED" or event == "PLAYER_LEVEL_UP" or event == "PLAYER_SPECIALIZATION_CHANGED"
      or event == "NEW_PET_ADDED" or event == "NEW_MOUNT_ADDED" or event == "NEW_TOY_ADDED"
      or event == "COMPANION_LEARNED" or event == "TRANSMOG_COLLECTION_UPDATED" then
    if ns.Compat and ns.Compat.InvalidateKnownCache then
      ns.Compat.InvalidateKnownCache()
    end
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
      ns.Panel:RequestRefresh()
    end
    return
  end

  if event == "INPUT_DEVICE_INTERFACE_TRANSITION" or event == "GAME_PAD_ACTIVE_CHANGED" then
    if event == "GAME_PAD_ACTIVE_CHANGED" and ns.Compat.SetLiveGamepadActive then
      ns.Compat.SetLiveGamepadActive(arg1 == true)
    elseif ns.Compat then
      if ns.Compat.InvalidateGamepadModeCache then ns.Compat.InvalidateGamepadModeCache() end
      if ns.Compat.IsGamepadMode then ns.Compat.IsGamepadMode() end
    end
    if ns.Panel and ns.Panel.OnInputModeChanged then
      ns.Panel:OnInputModeChanged()
    elseif ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
      ns.Panel:Refresh()
    end
    ns.UpdateInputHints()
    if ns.Settings and ns.Settings.Refresh then ns.Settings:Refresh() end
    return
  end
end)

------------------------------------------------------------------------
-- Public Cross-Addon API (for PadMail / PadBank integration)
------------------------------------------------------------------------

function ns.GetCachedBagItems(charName)
  ensureDB()
  -- Atomic flush: never serve stale bag data for the live character during cross-source reads!
  if ns._bagDirty or ns._snapQueued then
    if ns.Engine then ns.Engine._needsSortCache = nil end
    ns.SaveCurrentCharacterSnapshot()
  end
  local out = {}
  local bucket = ns.db and ns.db.chars and ns.db.chars[ns.RealmKey()] or {}
  local targetLow = type(charName) == "string" and charName ~= "" and ns.Compat.LowerUTF8(charName) or nil
  for name, data in pairs(bucket) do
    if type(data) == "table" and (not targetLow or ns.Compat.LowerUTF8(name) == targetLow) then
      for _, it in ipairs(data.items or {}) do
        if type(it) == "table" and (it.id or it.name) then
          out[#out + 1] = {
            owner = name,
            class = data.class or "PRIEST",
            source = "bag",
            id = it.id,
            name = it.name,
            icon = it.icon,
            link = it.link,
            quality = tonumber(it.quality) or 1,
            count = tonumber(it.count) or 1,
            isBound = it.isBound == true,
          }
        end
      end
    end
  end
  return out
end

function ns.GetCacheRev()
  if ns._bagDirty or ns._snapQueued then
    if ns.Engine then ns.Engine._needsSortCache = nil end
    ns.SaveCurrentCharacterSnapshot()
  end
  local b = ns.db and ns.db.chars and ns.db.chars[ns.RealmKey()]
  return tostring(ns._cacheRev or 0) .. ":" .. tostring(b)
end

_G.PadBagAPI = {
  Open = function(yieldPad)
    ensureDB()
    if not (ns.db and ns.db.enabled) then return end
    if ns.Panel and ns.Panel.Show then
      ns.Panel:Show(false, yieldPad)
    end
  end,
  Close = function()
    if ns.Panel and ns.Panel.Close then ns.Panel:Close() end
  end,
  Toggle = function()
    ensureDB()
    if ns.Panel and ns.Panel.Toggle then ns.Panel:Toggle() end
  end,
  IsShown = function()
    return ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() == true or false
  end,
  IsEnabled = function()
    ensureDB()
    return ns.db and ns.db.enabled == true
  end,
  IsReplacing = function()
    ensureDB()
    if type(_G.Baganator) == "table" then return false end
    if not (ns.db and ns.db.enabled and ns.db.replaceBlizzard ~= false) then return false end
    if ns.Panel and ns.Panel.showingBlizzard then return false end
    return true
  end,
  GetCachedItems = function(charName)
    return ns.GetCachedBagItems(charName)
  end,
  GetCacheRev = function()
    return ns.GetCacheRev()
  end,
  AutoOpenAllowed = function(context)
    ensureDB()
    if not (ns.db and ns.db.enabled) then return false end
    if context == "bank" then return ns.db.autoOpenBank ~= false end
    if context == "mail" then return ns.db.autoOpenMail == true end
    return true
  end,
  SetAutoOpen = function(context, on)
    ensureDB()
    if ns._syncingCompanionAutoOpen then return end
    ns._syncingCompanionAutoOpen = true
    if context == "bank" then
      ns.Set("autoOpenBank", on == true)
    elseif context == "mail" then
      ns.Set("autoOpenMail", on == true)
    end
    ns._syncingCompanionAutoOpen = nil
  end,
  SetPadActive = function(on)
    if not (ns.Panel and ns.Panel.frame) then return end
    if ns.Panel.SetCompanionFocus then
      ns.Panel:SetCompanionFocus(not (on == true), true)
    else
      ns.Panel.frame.pbPadActive = (on == true)
      if ns.Gamepad and ns.Gamepad.SyncFramePad then ns.Gamepad:SyncFramePad() end
    end
  end,
  Focus = function()
    if ns.Panel and ns.Panel.FocusSelf then ns.Panel:FocusSelf() end
  end,
  SyncDock = function()
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.ApplyPosition then
      ns.Panel:ApplyPosition()
    end
  end,
  RegisterItemOverlay = function(id, callback)
    if ns.Panel and ns.Panel.RegisterItemOverlay then
      return ns.Panel:RegisterItemOverlay(id, callback)
    end
    return false
  end,
  UnregisterItemOverlay = function(id)
    if ns.Panel and ns.Panel.UnregisterItemOverlay then
      ns.Panel:UnregisterItemOverlay(id)
    end
  end,
  RefreshItemOverlays = function()
    if ns.Panel and ns.Panel.RefreshItemOverlays then
      ns.Panel:RefreshItemOverlays()
    end
  end,
  RegisterJunkGuard = function(id, callback)
    if type(id) ~= "string" or id == "" or type(callback) ~= "function" then return false end
    ns.junkGuards = ns.junkGuards or {}
    ns.junkGuards[id] = callback
    if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.RequestRefresh then
      ns.Panel:RequestRefresh()
    end
    return true
  end,
  UnregisterJunkGuard = function(id)
    if type(ns.junkGuards) == "table" and id ~= nil then
      ns.junkGuards[id] = nil
      if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() and ns.Panel.RequestRefresh then
        ns.Panel:RequestRefresh()
      end
    end
  end,
}

------------------------------------------------------------------------
-- Slash commands & Addon Compartment
------------------------------------------------------------------------

SLASH_PADBAG1 = "/pbag"
SLASH_PADBAG2 = "/padbag"

SlashCmdList.PADBAG = function(msg)
  ensureDB()
  local cmd = (tostring(msg or ""):match("^%s*(%S+)") or ""):lower()
  if cmd == "" or cmd == "show" or cmd == "toggle" then
    if ns.Panel and ns.Panel.Toggle then ns.Panel:Toggle() end
  elseif cmd == "config" or cmd == "settings" or cmd == "opt" then
    if ns.Settings and ns.Settings.Toggle then ns.Settings:Toggle() end
  elseif cmd == "sort" then
    if ns.Engine and ns.Engine.StartSort then ns.Engine:StartSort() end
  elseif cmd == "restack" or cmd == "stack" then
    if ns.Engine and ns.Engine.StartCombine then ns.Engine:StartCombine() end
  elseif cmd == "junk" or cmd == "sell" then
    if ns.Engine and ns.Engine.SellJunk then ns.Engine:SellJunk(false) end
  elseif cmd == "blizzard" or cmd == "classic" then
    if ns.Panel and ns.Panel.SwitchToBlizzardUI then ns.Panel:SwitchToBlizzardUI() end
  elseif cmd == "stop" then
    if ns.Engine and ns.Engine.Stop then ns.Engine:Stop(true) end
  elseif cmd == "pad" then
    if ns.Gamepad and ns.Gamepad.DebugPrint then ns.Gamepad:DebugPrint() end
  elseif cmd == "ak" or cmd == "known" then
    if ns.Compat and ns.Compat.DebugPrintKnown then ns.Compat.DebugPrintKnown() end
  else
    ns.Print(ns.L("chatHelp"))
  end
end

function PadBag_OnAddonCompartmentClick()
  ensureDB()
  if ns.Panel and ns.Panel.Toggle then ns.Panel:Toggle() end
end
