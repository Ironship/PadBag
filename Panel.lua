-- PadBag: Unified native WoW-styled Bag window replacing Blizzard's default bags (taint-free).
-- Bags tab: Full-width 13x5 Secure Live Grid (65 slots/page) + quiet 1-line top toolbar + slim footer (Inspector, Bags, Pager).
-- Alts & Currencies and Settings tabs: clean dual-pane parchment views.
local _, ns = ...

local Panel = {
  frame = nil,
  activeTab = "bags", -- "bags" | "alts" | "settings"
  pageNum = 1,
  filterCat = "all",
  filterBagID = nil,
  searchText = "",
  inspectedItem = nil,
  hoverTip = nil,
  showingBlizzard = false,
  blizzardSuppressed = false,
  hooksInstalled = false,
  autoReasons = {},
  selectedAlt = nil,
  altPageNum = 1,
  altSearch = "",
  altUnifyChars = false,
  altIncBanks = true,
  altIncMail = true,
  altUsableGear = false,
  altOnlyMyLevel = false,
  searchQuery = "",
  searchGridPage = 1,
  searchListPage = 1,
  searchIncBags = true,
  searchIncBanks = true,
  searchIncMail = true,
  searchUnifyChars = true,
  searchUsableGear = false,
  searchOnlyMyLevel = false,
  currPageNum = 1,
  deleteArmedUntil = 0,
  deleteArmedKey = nil,
  _pendingCombatRefresh = false,
  itemOverlays = {},
}
ns.Panel = Panel

local WHITE = "Interface\\Buttons\\WHITE8X8"
local WIN_WIDTH = 688
local WIN_HEIGHT = 512
local DUAL_WIN_WIDTH = 688
local DUAL_WIN_HEIGHT = 512
local RIGHT_PANE_W = 286
local ALTS_RIGHT_W = 216
local SEARCH_RIGHT_W = 248
local MAX_BAG_SLOTS = 200
local ALTS_PER_PAGE = 6
local CURR_PER_PAGE = 7
local SEARCH_RESULTS_PER_PAGE = 5

local COLOR = {
  gold    = { 1.00, 0.85, 0.30, 1.00 },
  cream   = { 0.96, 0.92, 0.84, 1.00 },
  muted   = { 0.85, 0.80, 0.70, 1.00 },
  green   = { 0.36, 0.92, 0.42, 1.00 },
  amber   = { 1.00, 0.68, 0.18, 1.00 },
  red     = { 0.96, 0.34, 0.32, 1.00 },
  rowBg   = { 0.19, 0.14, 0.09, 0.96 },
  rowHov  = { 0.31, 0.23, 0.10, 0.98 },
  rowBd   = { 0.42, 0.32, 0.18, 1.00 },
  hotBg   = { 0.31, 0.18, 0.07, 0.96 },
  hotBd   = { 0.90, 0.56, 0.14, 1.00 },
  emptyBg = { 0.14, 0.10, 0.06, 0.55 },
  emptyBd = { 0.30, 0.22, 0.12, 0.65 },
  slotBg  = { 0.09, 0.07, 0.04, 0.96 },
  slotBd  = { 0.52, 0.41, 0.24, 1.00 },
  barBg   = { 0.07, 0.05, 0.04, 0.94 },
  barBd   = { 0.36, 0.28, 0.18, 0.95 },
  insetBg = { 0.11, 0.08, 0.05, 0.95 },
  insetBd = { 0.42, 0.32, 0.18, 1.00 },
  pillBg  = { 0.09, 0.07, 0.05, 0.98 },
  pillBd  = { 0.55, 0.43, 0.24, 1.00 },
  paperBg = { 0.95, 0.89, 0.74, 0.55 },
  paperBd = { 0.32, 0.21, 0.09, 0.72 },
  popBg   = { 0.09, 0.07, 0.05, 0.98 },
  popBd   = { 0.86, 0.68, 0.28, 1.00 },
  ink     = { 0.14, 0.08, 0.02, 1.00 },
  inkRule = { 0.24, 0.15, 0.05, 0.60 },
}
Panel.COLOR = COLOR

local VALID_POINTS = {
  TOPLEFT = true, TOP = true, TOPRIGHT = true,
  LEFT = true, CENTER = true, RIGHT = true,
  BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}

local function posDim(v, fallback)
  v = tonumber(v)
  return (v and v > 1) and v or fallback
end

local CATEGORIES = {
  { key = "all",        labelKey = "catAll",    icon = "Interface\\Icons\\INV_Misc_Bag_08" },
  { key = "gear",       labelKey = "catGear",   icon = "Interface\\Icons\\INV_Chest_Chain_05" },
  { key = "consumable", labelKey = "catConsum", icon = "Interface\\Icons\\INV_Potion_54" },
  { key = "trade",      labelKey = "catTrade",  icon = "Interface\\Icons\\INV_Misc_Herb_07" },
  { key = "quest",      labelKey = "catQuest",  icon = "Interface\\Icons\\INV_Misc_Book_09" },
  { key = "junk",       labelKey = "catJunk",   icon = "Interface\\Icons\\INV_Misc_Coin_02" },
}

local GROUP_ORDER = {
  { key = "quest",      labelKey = "catQuest",  icon = "Interface\\Icons\\INV_Misc_Book_09" },
  { key = "gear",       labelKey = "catGear",   icon = "Interface\\Icons\\INV_Chest_Chain_05" },
  { key = "consumable", labelKey = "catConsum", icon = "Interface\\Icons\\INV_Potion_54" },
  { key = "trade",      labelKey = "catTrade",  icon = "Interface\\Icons\\INV_Misc_Herb_07" },
  { key = "misc",       labelKey = "catMisc",   icon = "Interface\\Icons\\INV_Misc_Gem_01" },
  { key = "junk",       labelKey = "catJunk",   icon = "Interface\\Icons\\INV_Misc_Coin_02" },
  { key = "empty",      labelKey = "catEmpty",  icon = "Interface\\Icons\\INV_Misc_Bag_07_Black" },
}

local function sortGroupItems(list, isEmpty)
  if isEmpty then
    table.sort(list, function(a, b)
      if (a.bag or 0) ~= (b.bag or 0) then return (a.bag or 0) < (b.bag or 0) end
      return (a.slot or 0) < (b.slot or 0)
    end)
    return
  end
  local lowerUTF8 = ns.Compat.LowerUTF8
  for i = 1, #list do
    local item = list[i]
    if not item._lowName then
      item._lowName = lowerUTF8(item.name or "")
    end
  end
  table.sort(list, function(a, b)
    local qa, qb = tonumber(a.quality) or 1, tonumber(b.quality) or 1
    if qa ~= qb then return qa > qb end
    local ia, ib = tonumber(a.ilvl) or 0, tonumber(b.ilvl) or 0
    if ia ~= ib then return ia > ib end
    local na, nb = a._lowName or "", b._lowName or ""
    if na ~= nb then return na < nb end
    return (tonumber(a.count) or 1) > (tonumber(b.count) or 1)
  end)
end

local function buildCategoryGroups(entries)
  local buckets = {}
  for _, rec in ipairs(entries or {}) do
    local k = rec.empty and "empty" or (rec.category or "misc")
    if not buckets[k] then buckets[k] = {} end
    buckets[k][#buckets[k] + 1] = rec
  end
  local groups = {}
  local ordered = {}
  for _, def in ipairs(GROUP_ORDER) do
    local list = buckets[def.key]
    if list and #list > 0 then
      sortGroupItems(list, def.key == "empty")
      groups[#groups + 1] = { key = def.key, labelKey = def.labelKey, icon = def.icon, items = list }
      for _, rec in ipairs(list) do
        ordered[#ordered + 1] = rec
      end
    end
  end
  return groups, ordered
end

------------------------------------------------------------------------
-- Shared UI Widget Helpers
------------------------------------------------------------------------

local function setShadow(fs)
  return ns.Compat.SetShadow(fs)
end

local function makeWoWButton(parent, width, height, text, onClick)
  local btn = ns.Compat.CreateWoWButton(parent, width, height, text, onClick)
  btn:HookScript("OnEnter", function(self)
    if self.pbTip then
      Panel.hoverTip = self.pbTip
      Panel:UpdateTrayText()
      if GameTooltip and not ns.Compat.IsGamepadMode() then
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.pbTip, 1, 0.85, 0.30, 1, true)
        GameTooltip:Show()
      end
    end
  end)
  btn:HookScript("OnLeave", function(self)
    if Panel.hoverTip == self.pbTip then
      Panel.hoverTip = nil
      Panel:UpdateTrayText()
    end
    if GameTooltip and self.pbTip then GameTooltip:Hide() end
  end)
  return btn
end

local function makeParchmentPane(parent)
  return ns.Compat.CreateParchmentPane(parent)
end

local function makeSection(parent, text)
  return ns.Compat.CreateSection(parent, text, COLOR.inkRule)
end

local function makeSearchBox(parent, placeholder, onChanged)
  local okBg, box = pcall(CreateFrame, "Frame", nil, parent, "BackdropTemplate")
  if not okBg or type(box) ~= "table" then box = CreateFrame("Frame", nil, parent) end
  box:SetHeight(24)
  if type(box.SetBackdrop) == "function" then
    box:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    box:SetBackdropColor(unpack(COLOR.pillBg))
    box:SetBackdropBorderColor(unpack(COLOR.pillBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(box, "pillBg", "pillBd")
    end
  end

  local clearBtn = ns.Compat.CreateClearButton(box, 16)
  clearBtn:SetPoint("RIGHT", -4, 0)
  clearBtn.pbSkipPad = true
  clearBtn.pbPadFocus = false
  clearBtn:Hide()

  local mag = box:CreateTexture(nil, "ARTWORK")
  mag:SetSize(12, 12)
  mag:SetPoint("LEFT", 6, -1)
  mag:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  mag:SetVertexColor(0.82, 0.74, 0.56, 0.85)

  local edit = CreateFrame("EditBox", nil, box)
  edit:SetPoint("TOPLEFT", 21, -2)
  edit:SetPoint("BOTTOMRIGHT", -22, 2)
  edit:SetAutoFocus(false)
  edit:SetMaxLetters(48)
  edit:SetFontObject(ns.Fonts.object.HighlightSmall or GameFontHighlightSmall)
  edit:SetTextColor(0.96, 0.92, 0.84)
  edit.pbHighlightFrame = box

  local ph = setShadow(ns.Fonts:String(box, "OVERLAY", "HighlightSmall"))
  ph:SetPoint("LEFT", 22, 0)
  ph:SetPoint("RIGHT", -22, 0)
  ph:SetJustifyH("LEFT")
  ph:SetMaxLines(1)
  ph:SetWordWrap(false)
  ph:SetTextColor(unpack(COLOR.muted))
  ph:SetText(placeholder or "")

  edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  edit:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  edit:HookScript("OnKeyDown", function()
    if ns.Compat and not ns.Compat.OnScreenKeyboardOpen() and ns.Compat.NotifyInputActivity then
      ns.Compat.NotifyInputActivity(false)
    end
  end)
  edit:SetScript("OnEditFocusGained", function()
    if type(box.SetBackdropBorderColor) == "function" then box:SetBackdropBorderColor(1, 0.85, 0.30, 1) end
    if ns.Gamepad and ns.Gamepad.SyncBridge then ns.Gamepad:SyncBridge() end
  end)
  edit:SetScript("OnEditFocusLost", function()
    if type(box.SetBackdropBorderColor) == "function" then box:SetBackdropBorderColor(unpack(COLOR.pillBd)) end
    if ns.Gamepad and ns.Gamepad.SyncBridge then ns.Gamepad:SyncBridge() end
  end)
  edit:SetScript("OnTextChanged", function(self)
    local txt = self:GetText() or ""
    ph:SetShown(txt == "")
    clearBtn:SetShown(txt ~= "")
    if type(onChanged) == "function" then onChanged(txt) end
  end)
  clearBtn:SetScript("OnClick", function()
    edit:SetText("")
    edit:ClearFocus()
    ns.Compat.PlaySound("click")
  end)

  box.edit = edit
  box.placeholder = ph
  box.clearBtn = clearBtn
  return box, edit
end

local function makeSlotFrame(parent, size)
  local okS, slot = pcall(CreateFrame, "Frame", nil, parent, "BackdropTemplate")
  if not okS or type(slot) ~= "table" then slot = CreateFrame("Frame", nil, parent) end
  slot:SetSize(size, size)
  if type(slot.SetBackdrop) == "function" then
    slot:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    slot:SetBackdropColor(unpack(COLOR.slotBg))
    slot:SetBackdropBorderColor(unpack(COLOR.slotBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(slot, "slotBg", "slotBd", { onlyBg = true })
    end
  end
  slot.icon = slot:CreateTexture(nil, "ARTWORK")
  slot.icon:SetPoint("TOPLEFT", 2, -2)
  slot.icon:SetPoint("BOTTOMRIGHT", -2, 2)
  slot.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  slot.count = setShadow(ns.Fonts:String(slot, "OVERLAY", "Number"))
  slot.count:SetPoint("BOTTOMRIGHT", -2, 1)
  return slot
end

local function attachSlotHover(btn, visualParent)
  local host = visualParent or btn
  local hover = CreateFrame("Frame", nil, host)
  hover:SetAllPoints(host)
  hover:EnableMouse(false)
  if type(hover.SetFrameStrata) == "function" and type(host.GetFrameStrata) == "function" then
    pcall(hover.SetFrameStrata, hover, host:GetFrameStrata() or "MEDIUM")
  end
  if type(hover.SetFrameLevel) == "function" and type(host.GetFrameLevel) == "function" then
    pcall(hover.SetFrameLevel, hover, (host:GetFrameLevel() or 1) + 1)
  end

  local sheen = hover:CreateTexture(nil, "OVERLAY", nil, 4)
  sheen:SetPoint("TOPLEFT", 2, -2)
  sheen:SetPoint("BOTTOMRIGHT", -2, 2)
  sheen:SetColorTexture(1.0, 0.90, 0.55, 0.24)
  if type(sheen.SetBlendMode) == "function" then pcall(sheen.SetBlendMode, sheen, "ADD") end

  local function edge()
    local t = hover:CreateTexture(nil, "OVERLAY", nil, 6)
    t:SetColorTexture(1.0, 0.88, 0.32, 0.96)
    if ns.Compat and ns.Compat.DisablePixelSnap then ns.Compat.DisablePixelSnap(t) end
    return t
  end
  local top = edge()
  top:SetHeight(2)
  top:SetPoint("TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", 0, 0)

  local bot = edge()
  bot:SetHeight(2)
  bot:SetPoint("BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", 0, 0)

  local left = edge()
  left:SetWidth(2)
  left:SetPoint("TOPLEFT", 0, -2)
  left:SetPoint("BOTTOMLEFT", 0, 2)

  local right = edge()
  right:SetWidth(2)
  right:SetPoint("TOPRIGHT", 0, -2)
  right:SetPoint("BOTTOMRIGHT", 0, 2)

  hover.sheen = sheen
  local showHover, hideHover
  if ns.Anim and ns.Anim.AttachHoverFade then
    showHover, hideHover = ns.Anim:AttachHoverFade(hover, sheen)
  else
    showHover = function() hover:Show() end
    hideHover = function() hover:Hide() end
  end
  hover:Hide()
  btn:HookScript("OnEnter", function() showHover() end)
  btn:HookScript("OnLeave", function() hideHover(false) end)
  btn:HookScript("OnHide", function() hideHover(true) end)
  return hover
end

local function makeSolidRow(parent, height, slotSize, iconPath, shortcutKey, onClick)
  local okTpl, btn = pcall(CreateFrame, "Button", nil, parent, "BackdropTemplate")
  if not okTpl or type(btn) ~= "table" then btn = CreateFrame("Button", nil, parent) end
  btn:SetHeight(height)
  if type(btn.SetBackdrop) == "function" then
    btn:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    btn:SetBackdropColor(unpack(COLOR.rowBg))
    btn:SetBackdropBorderColor(unpack(COLOR.rowBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(btn, "rowBg", "rowBd", { bgField = "pbBaseBg", bdField = "pbBaseBd" })
    end
  end

  local slot = makeSlotFrame(btn, slotSize)
  slot:SetPoint("LEFT", 6, 0)
  if iconPath then slot.icon:SetTexture(iconPath) end
  btn.slot = slot

  btn.topRight = setShadow(ns.Fonts:String(btn, "OVERLAY", "NormalSmall"))
  btn.topRight:SetPoint("TOPRIGHT", -7, -6)
  btn.topRight:SetJustifyH("RIGHT")

  btn.botRight = setShadow(ns.Fonts:String(btn, "OVERLAY", "HighlightSmall"))
  btn.botRight:SetPoint("BOTTOMRIGHT", -7, 4)
  btn.botRight:SetJustifyH("RIGHT")
  btn.pbShortcutKey = shortcutKey

  btn.title = setShadow(ns.Fonts:String(btn, "OVERLAY", "NormalSmall"))
  btn.title:SetPoint("TOPLEFT", slot, "TOPRIGHT", 7, -1)
  btn.title:SetPoint("RIGHT", btn.topRight, "LEFT", -4, 0)
  btn.title:SetJustifyH("LEFT")
  btn.title:SetMaxLines(1)
  btn.title:SetWordWrap(false)
  btn.title:SetTextColor(1, 0.88, 0.42)

  btn.sub = setShadow(ns.Fonts:String(btn, "OVERLAY", "HighlightSmall"))
  btn.sub:SetPoint("BOTTOMLEFT", slot, "BOTTOMRIGHT", 7, 1)
  btn.sub:SetPoint("RIGHT", btn.botRight, "LEFT", -4, 0)
  btn.sub:SetJustifyH("LEFT")
  btn.sub:SetMaxLines(1)
  btn.sub:SetWordWrap(false)
  btn.sub:SetTextColor(unpack(COLOR.cream))

  btn.pbShowArrow = true

  btn:SetScript("OnEnter", function(self)
    if type(self.SetBackdropColor) == "function" then
      self:SetBackdropColor(unpack(COLOR.rowHov))
      self:SetBackdropBorderColor(1, 0.85, 0.30, 1)
    end
    if self.pbTip then
      Panel.hoverTip = self.pbTip
      Panel:UpdateTrayText()
      if GameTooltip and not ns.Compat.IsGamepadMode() then
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.pbTip, 1, 0.85, 0.30, 1, true)
        GameTooltip:Show()
      end
    end
  end)
  btn:SetScript("OnLeave", function(self)
    if type(self.SetBackdropColor) == "function" then
      self:SetBackdropColor(unpack(self.pbBaseBg or COLOR.rowBg))
      self:SetBackdropBorderColor(unpack(self.pbBaseBd or COLOR.rowBd))
    end
    if Panel.hoverTip == self.pbTip then
      Panel.hoverTip = nil
      Panel:UpdateTrayText()
    end
    if GameTooltip and self.pbTip then GameTooltip:Hide() end
  end)
  btn:SetScript("OnClick", onClick)
  btn:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  return btn
end

local function makeQuietToolBtn(parent, width, height, onClick)
  local okB, btn = pcall(CreateFrame, "Button", nil, parent, "BackdropTemplate")
  if not okB or type(btn) ~= "table" then btn = CreateFrame("Button", nil, parent) end
  btn:SetSize(width, height)
  btn.pbBaseBg = COLOR.rowBg
  btn.pbBaseBd = COLOR.rowBd
  if type(btn.SetBackdrop) == "function" then
    btn:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    btn:SetBackdropColor(unpack(COLOR.rowBg))
    btn:SetBackdropBorderColor(unpack(COLOR.rowBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(btn, "rowBg", "rowBd", { bgField = "pbBaseBg", bdField = "pbBaseBd" })
    end
  end
  btn.label = setShadow(ns.Fonts:String(btn, "OVERLAY", "HighlightSmall"))
  btn.label:SetPoint("LEFT", 4, 0)
  btn.label:SetPoint("RIGHT", -4, 0)
  btn.label:SetJustifyH("CENTER")
  btn.label:SetMaxLines(1)
  btn.label:SetWordWrap(false)
  btn.label:SetTextColor(unpack(COLOR.cream))
  btn:SetScript("OnEnter", function(self)
    if type(self.SetBackdropColor) == "function" then
      self:SetBackdropColor(unpack(COLOR.rowHov))
      self:SetBackdropBorderColor(1, 0.85, 0.30, 1)
    end
    if self.pbTip then
      Panel.hoverTip = self.pbTip
      Panel:UpdateTrayText()
      if GameTooltip and not ns.Compat.IsGamepadMode() then
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.pbTip, 1, 0.85, 0.30, 1, true)
        GameTooltip:Show()
      end
    end
  end)
  btn:SetScript("OnLeave", function(self)
    if type(self.SetBackdropColor) == "function" then
      self:SetBackdropColor(unpack(self.pbBaseBg or COLOR.rowBg))
      self:SetBackdropBorderColor(unpack(self.pbBaseBd or COLOR.rowBd))
    end
    if Panel.hoverTip == self.pbTip then
      Panel.hoverTip = nil
      Panel:UpdateTrayText()
    end
    if GameTooltip and self.pbTip then GameTooltip:Hide() end
  end)
  btn:SetScript("OnClick", onClick)
  btn:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  return btn
end

local function makeSideTab(parent, iconPath, tipKey, onClick)
  local okTpl, btn = pcall(CreateFrame, "Button", nil, parent, "BackdropTemplate")
  if not okTpl or type(btn) ~= "table" then btn = CreateFrame("Button", nil, parent) end
  btn:SetSize(36, 36)
  btn:SetFrameLevel((parent:GetFrameLevel() or 42) + 4)
  if type(btn.SetBackdrop) == "function" then
    btn:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 10,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
  end
  btn.accentBar = btn:CreateTexture(nil, "OVERLAY")
  btn.accentBar:SetWidth(3)
  btn.accentBar:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -5)
  btn.accentBar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 2, 5)
  btn.accentBar:SetColorTexture(1.0, 0.86, 0.30, 1.0)
  btn.accentBar:Hide()

  btn.icon = btn:CreateTexture(nil, "ARTWORK")
  btn.icon:SetSize(22, 22)
  btn.icon:SetPoint("CENTER", 0, 0)
  btn.icon:SetTexture(iconPath)
  btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  btn.flash = btn:CreateTexture(nil, "OVERLAY")
  btn.flash:SetPoint("TOPLEFT", 3, -3)
  btn.flash:SetPoint("BOTTOMRIGHT", -3, 3)
  btn.flash:SetColorTexture(1.0, 0.88, 0.36, 1.0)
  if type(btn.flash.SetBlendMode) == "function" then pcall(btn.flash.SetBlendMode, btn.flash, "ADD") end
  btn.flash:Hide()

  btn.pbTipKey = tipKey
  btn.pbPadFocus = false
  btn:SetScript("OnClick", onClick)
  btn:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  btn:SetScript("OnEnter", function(selfBtn)
    local tip = ns.L(selfBtn.pbTipKey)
    Panel.hoverTip = tip
    Panel:UpdateTrayText()
    if not selfBtn.pbIsActive and type(selfBtn.SetBackdropBorderColor) == "function" then
      selfBtn:SetBackdropBorderColor(0.95, 0.80, 0.30, 1.0)
    end
    if GameTooltip and tip then
      GameTooltip:SetOwner(selfBtn, "ANCHOR_LEFT")
      GameTooltip:SetText(tip, 1, 0.85, 0.30)
      GameTooltip:Show()
    end
  end)
  btn:SetScript("OnLeave", function(selfBtn)
    local tip = ns.L(selfBtn.pbTipKey)
    if Panel.hoverTip == tip then
      Panel.hoverTip = nil
      Panel:UpdateTrayText()
    end
    if not selfBtn.pbIsActive and type(selfBtn.SetBackdropBorderColor) == "function" then
      selfBtn:SetBackdropBorderColor(unpack(COLOR.rowBd))
    end
    if GameTooltip then GameTooltip:Hide() end
  end)
  return btn
end

local function setWindowPortrait(f, texture)
  if type(f) ~= "table" then return end
  if type(f.SetPortraitShown) == "function" then pcall(f.SetPortraitShown, f, true) end
  if type(f.PortraitContainer) == "table" and type(f.PortraitContainer.Show) == "function" then
    f.PortraitContainer:Show()
  end
  local portrait = (type(f.GetPortrait) == "function" and f:GetPortrait())
    or (type(f.PortraitContainer) == "table" and f.PortraitContainer.portrait)
    or f.portrait
  local applied = false
  if type(f.SetPortraitToAsset) == "function" then
    applied = pcall(f.SetPortraitToAsset, f, texture)
  end
  if not applied and type(portrait) == "table" then
    if type(SetPortraitToTexture) == "function" then
      applied = pcall(SetPortraitToTexture, portrait, texture)
    end
    if not applied and type(portrait.SetTexture) == "function" then
      applied = pcall(portrait.SetTexture, portrait, texture)
      if type(portrait.GetParent) == "function" and type(portrait.AddMaskTexture) == "function" then
        local holder = portrait:GetParent()
        if type(holder) == "table" and type(holder.CreateMaskTexture) == "function" and not portrait._pbMask then
          local mask = holder:CreateMaskTexture()
          mask:SetAllPoints(portrait)
          mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
          portrait:AddMaskTexture(mask)
          portrait._pbMask = mask
        end
      end
    end
  end
  if type(portrait) == "table" then
    if type(portrait.Show) == "function" then portrait:Show() end
    if type(portrait.SetAlpha) == "function" then portrait:SetAlpha(1) end
  end
end

local function qualityBorder(quality)
  if tonumber(quality) and quality >= 2 then
    local r, g, b = ns.Compat.GetItemQualityColor(quality)
    if r and g and b then return r, g, b, 1 end
  elseif tonumber(quality) == 0 then
    return 0.52, 0.52, 0.52, 0.95
  end
  return unpack(COLOR.slotBd)
end

------------------------------------------------------------------------
-- Taint-free Blizzard Default Bags Suppression & Restoration
-- Uses a hidden parent host (like Baganator on WoW Forever) so Blizzard's
-- ContainerFrameCombinedBags never fires OnShow into FrameControlsManager or
-- InputBindingManager, and PadBag NEVER calls CloseAllBags/OpenAllBags in
-- Gamepad Mode (which would taint SetPreferredGamepadInteractTarget).
------------------------------------------------------------------------

local returnToPadBagBtn
local hiddenBagHost
local returnBtnHooked = {}

local function getHiddenBagHost()
  if not hiddenBagHost then
    hiddenBagHost = CreateFrame("Frame", "PadBagHiddenBlizzHost", UIParent)
    hiddenBagHost:Hide()
  end
  return hiddenBagHost
end

local function getBlizzardBagFrames()
  local list = {}
  if type(_G.ContainerFrameCombinedBags) == "table" then
    list[#list + 1] = _G.ContainerFrameCombinedBags
  end
  for i = 1, 6 do
    local f = _G["ContainerFrame" .. i]
    if type(f) == "table" then list[#list + 1] = f end
  end
  return list
end

local function visibleBagAnchor()
  for _, f in ipairs(getBlizzardBagFrames()) do
    if type(f.IsVisible) == "function" and f:IsVisible() then return f end
  end
  return nil
end

local function showReturnButton(shown)
  if not shown or not Panel.showingBlizzard then
    if returnToPadBagBtn then returnToPadBagBtn:Hide() end
    return
  end
  local anchor = visibleBagAnchor()
  if not anchor then
    -- No Blizzard bag window is actually visible right now: stay hidden and let
    -- the OnShow hook (or a deferred refresh) place the button once bags open.
    if returnToPadBagBtn then returnToPadBagBtn:Hide() end
    return
  end
  if not returnToPadBagBtn then
    returnToPadBagBtn = makeWoWButton(UIParent, 86, 24, "PadBag", function()
      Panel.showingBlizzard = false
      showReturnButton(false)
      Panel:Show()
    end)
    returnToPadBagBtn:SetFrameStrata("HIGH")
  end
  returnToPadBagBtn:ClearAllPoints()
  -- Sit inside the Blizzard bag title bar (left of its close button) so the
  -- button travels with the bag window instead of floating over the quests.
  returnToPadBagBtn:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -38, -5)
  returnToPadBagBtn:Show()
end

local function ensureReturnBtnHooks()
  for _, f in ipairs(getBlizzardBagFrames()) do
    if type(f.HookScript) == "function" and not returnBtnHooked[f] then
      returnBtnHooked[f] = true
      f:HookScript("OnShow", function()
        if Panel.showingBlizzard then
          showReturnButton(true)
        elseif ns.db and ns.db.enabled and ns.db.replaceBlizzard ~= false and not ns.Compat.InCombat() then
          Panel:SuppressBlizzardBags(true)
        end
      end)
      f:HookScript("OnHide", function()
        -- Re-anchor to another still-open bag frame, or hide when the last one closes.
        showReturnButton(Panel.showingBlizzard)
      end)
    end
  end
end

function Panel:SuppressBlizzardBags(suppress)
  if type(_G.Baganator) == "table" then return end
  if ns.Compat.InCombat() then return end
  self.savedBagParents = self.savedBagParents or {}
  local frames = getBlizzardBagFrames()
  if suppress then
    self.blizzardSuppressed = true
    local host = getHiddenBagHost()
    for _, f in ipairs(frames) do
      if type(f.GetParent) == "function" and type(f.SetParent) == "function" then
        local cur = f:GetParent()
        if cur ~= host then
          if not self.savedBagParents[f] then
            self.savedBagParents[f] = cur or UIParent
          end
          pcall(f.SetParent, f, host)
        end
      end
    end
  elseif self.blizzardSuppressed then
    self.blizzardSuppressed = false
    for _, f in ipairs(frames) do
      local orig = self.savedBagParents[f] or UIParent
      if type(f.SetParent) == "function" then
        pcall(f.SetParent, f, orig)
      end
      self.savedBagParents[f] = nil
    end
  end
end

function Panel:SwitchToBlizzardUI()
  if ns.Compat.InCombat() then
    ns.Print(ns.L("chatCombatBlocked"))
    return
  end
  self.showingBlizzard = true
  self:Hide()
  self:SuppressBlizzardBags(false)
  ensureReturnBtnHooks()
  -- Never call OpenAllBags() from addon code in Gamepad Mode: doing so taints
  -- Blizzard's FrameControlsManager / InputBindingManager (SetPreferredGamepadInteractTarget).
  if not ns.Compat.IsGamepadMode() and type(OpenAllBags) == "function" then
    self._internalToggle = true
    pcall(OpenAllBags)
    self._internalToggle = false
  end
  showReturnButton(true)
end

function Panel:InstallBagHooks()
  if self.hooksInstalled then return end
  if type(_G.Baganator) == "table" then return end

  local function shouldReplace()
    return ns.db and ns.db.enabled and ns.db.replaceBlizzard ~= false and not Panel.showingBlizzard
  end

  -- Suppress Blizzard bag frames up front out of combat so they never enter FrameControlsManager.
  if shouldReplace() then
    self:SuppressBlizzardBags(true)
  end

  if not self._bagHookToggleOnce then
    local lastToggleAt = 0
    local function toggleOnce()
      if Panel.showingBlizzard and not Panel._internalToggle then
        -- Blizzard bags were just toggled open by the original handler; (re)anchor
        -- the return button once they are actually shown.
        ns.ScheduleOnce("pb_return_btn", 0.05, function() showReturnButton(true) end)
        return
      end
      if Panel._internalToggle or not shouldReplace() then return end
      local now = GetTime()
      if (now - lastToggleAt) < 0.05 then return end
      if Panel.lastAutoAt and (now - Panel.lastAutoAt) < 0.08 then return end
      lastToggleAt = now
      Panel:Toggle()
    end

    local AUTO_BAG_STACK_PATTERNS = {
      "OpenAllBags",
      "CloseAllBags",
      "OpenAllBagsMatchingContext",
      "OpenBackpack",
      "CloseBackpack",
      "OpenBag",
      "CloseBag",
      "MerchantFrame",
      "BankFrame",
      "MailFrame",
      "SendMailFrame",
      "TradeFrame",
      "AuctionHouseFrame",
      "AuctionFrame",
      "PlayerInteractionFrameManager",
    }

    local function isAutomatedBagCall(stack)
      if type(stack) ~= "string" or stack == "" then return false end
      for _, pat in ipairs(AUTO_BAG_STACK_PATTERNS) do
        if stack:find(pat, 1, true) then
          return true
        end
      end
      return false
    end

    self._bagHookToggleOnce = toggleOnce
    self._bagHookDirectToggle = function()
      local stack = type(debugstack) == "function" and debugstack(2) or ""
      if isAutomatedBagCall(stack) then
        return
      end
      toggleOnce()
    end
  end

  -- Show the "PadBag" return button when the user opens Blizzard bags after clicking "Blizzard UI".
  ensureReturnBtnHooks()

  -- Hook Backpack & Bag bar buttons (read-only post-hooks); track individually so late-created frames aren't missed.
  self._hookedBagBtns = self._hookedBagBtns or {}
  local bagBtnTargets = { _G.MainMenuBarBackpackButton, _G.CharacterReagentBag0Slot }
  for i = 0, 3 do
    bagBtnTargets[#bagBtnTargets + 1] = _G["CharacterBag" .. i .. "Slot"]
  end
  local allBtnsHooked = true
  for _, b in ipairs(bagBtnTargets) do
    if type(b) == "table" and type(b.HookScript) == "function" then
      if not self._hookedBagBtns[b] then
        self._hookedBagBtns[b] = true
        b:HookScript("OnClick", self._bagHookToggleOnce)
      end
    else
      allBtnsHooked = false
    end
  end

  self._hookedToggleFns = self._hookedToggleFns or {}
  local allFnsHooked = false
  if type(hooksecurefunc) == "function" then
    allFnsHooked = true
    for _, fnName in ipairs({ "ToggleAllBags", "ToggleBackpack", "ToggleBag", "ToggleBackpack_Combined" }) do
      if type(_G[fnName]) == "function" then
        if not self._hookedToggleFns[fnName] then
          self._hookedToggleFns[fnName] = true
          hooksecurefunc(fnName, self._bagHookDirectToggle)
        end
      elseif fnName ~= "ToggleBackpack_Combined" then
        allFnsHooked = false
      end
    end
  end

  if allBtnsHooked and allFnsHooked then
    self.hooksInstalled = true
  end
end

------------------------------------------------------------------------
-- Saved Position, Smart Side-by-Side Docking & Companion Window Focus
------------------------------------------------------------------------

local function isBlizzFrameShown(f)
  return type(f) == "table" and type(f.IsShown) == "function" and f:IsShown() == true
end

local OTHER_BLIZZ_PANELS = {
  "SpellBookFrame", "PlayerTalentFrame", "TalentFrame", "QuestLogFrame",
  "GossipFrame", "QuestFrame", "ClassTrainerFrame", "TradeSkillFrame",
  "CraftFrame", "ProfessionsFrame", "FriendsFrame", "GuildFrame",
  "InspectFrame", "LootFrame",
}

function Panel:GetCompanionInfo()
  if type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.IsShown) == "function" and _G.PadBankAPI.IsShown() then
    return "padbank", ns.L("ctx_bank")
  end
  if (type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.IsShown) == "function" and _G.PadMailAPI.IsShown())
      or isBlizzFrameShown(_G.PadMailPanel) then
    return "padmail", ns.L("ctx_mail")
  end
  if isBlizzFrameShown(_G.MerchantFrame) or ns.merchantOpen then return "merchant", ns.L("ctx_merchant") end
  if isBlizzFrameShown(_G.TradeFrame) or ns.tradeOpen then return "trade", ns.L("ctx_trade") end
  if isBlizzFrameShown(_G.AuctionHouseFrame) or isBlizzFrameShown(_G.AuctionFrame) or ns.ahOpen then return "ah", ns.L("ctx_ah") end
  if isBlizzFrameShown(_G.MailFrame) or ns.mailOpen then
    return "mail", ns.L("ctx_mail")
  end
  if isBlizzFrameShown(_G.BankFrame) or ns.bankOpen then return "bank", ns.L("ctx_bank") end
  if isBlizzFrameShown(_G.CharacterFrame) then return "character", ns.L("lblCharacters") end
  for _, name in ipairs(OTHER_BLIZZ_PANELS) do
    if isBlizzFrameShown(_G[name]) then
      return "blizzard", ns.L("lblOtherWindow")
    end
  end
  return nil, nil
end

function Panel:SavePosition()
  local f = self.frame
  if not f or not ns.db or type(f.GetPoint) ~= "function" then return end
  local point, _, relPoint, x, y = f:GetPoint(1)
  if VALID_POINTS[point] and type(x) == "number" and type(y) == "number" then
    ns.db.panelPos = {
      point = point,
      relPoint = VALID_POINTS[relPoint] and relPoint or point,
      x = x,
      y = y,
    }
  end
end

function Panel:ApplyPosition()
  local f = self.frame
  if not f then return end
  f:ClearAllPoints()
  local scale = (type(f.GetScale) == "function" and f:GetScale()) or 1
  if scale <= 0 then scale = 1 end
  local p = ns.db and ns.db.panelPos
  if type(p) == "table" and VALID_POINTS[p.point] and type(p.x) == "number" and type(p.y) == "number" then
    f:SetPoint(p.point, UIParent, VALID_POINTS[p.relPoint] and p.relPoint or p.point, p.x, p.y)
    ns.Compat.ClampFrameToViewport(f, 48, 8, 8, 48)
    return
  end
  -- Smart viewport-aware side-by-side docking: reserves room for PadBag's 42px Left Side Tabs
  -- and stays cleanly on-screen alongside PadBank, PadMail, Merchant, Trade, Mail, AH, or Character!
  local compKind = self:GetCompanionInfo()
  local screenW = (type(UIParent) == "table" and type(UIParent.GetWidth) == "function" and UIParent:GetWidth()) or 1366
  local bagW = posDim(f:GetWidth(), WIN_WIDTH) * scale
  local suiteFrame = nil
  local fallbackSuiteW = 620
  if compKind == "padbank" and isBlizzFrameShown(_G.PadBankPanel) then
    suiteFrame = _G.PadBankPanel
    fallbackSuiteW = 620
  elseif compKind == "padmail" and isBlizzFrameShown(_G.PadMailPanel) then
    suiteFrame = _G.PadMailPanel
    fallbackSuiteW = 724
  end
  if suiteFrame then
    local cScale = (type(suiteFrame.GetScale) == "function" and suiteFrame:GetScale()) or 1
    if cScale <= 0 then cScale = 1 end
    local compRightPx = nil
    if type(suiteFrame.GetRight) == "function" then
      local cr = suiteFrame:GetRight()
      if type(cr) == "number" then compRightPx = cr * cScale end
    end
    local compW = posDim(type(suiteFrame.GetWidth) == "function" and suiteFrame:GetWidth(), fallbackSuiteW) * cScale
    local gap = math.floor(52 * scale)
    if not compRightPx then
      local startX = math.max(math.floor(48 * cScale), math.floor((screenW - (compW + gap + bagW)) / 2))
      compRightPx = startX + compW
    end
    local maxLeft = math.max(math.floor(48 * scale), screenW - bagW - 8)
    local leftPx = math.max(math.floor(48 * scale), math.min(maxLeft, compRightPx + gap))
    f:SetPoint("LEFT", UIParent, "LEFT", math.floor(leftPx / scale), 20)
  elseif compKind then
    local desiredPx = math.floor(screenW * 0.5) + math.floor(46 * scale)
    local maxLeft = math.max(math.floor(48 * scale), screenW - bagW - 8)
    local leftPx = math.min(desiredPx, maxLeft)
    f:SetPoint("LEFT", UIParent, "LEFT", math.floor(leftPx / scale), 20)
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  end
  ns.Compat.ClampFrameToViewport(f, 48, 8, 8, 48)
end

function Panel:EnsureCompanionReturnCatcher()
  if self.compReturnCatcher then return self.compReturnCatcher end
  local c = CreateFrame("Frame", "PadBagReturnCatcher", UIParent)
  c:SetSize(1, 1)
  c:SetPoint("CENTER")
  c:SetFrameStrata("TOOLTIP")
  c:SetFrameLevel(9991)
  c:EnableMouse(false)
  c:Hide()
  if type(c.EnableGamePadButton) == "function" then
    c:SetScript("OnGamePadButtonDown", function(selfFrame, key)
      if ns.Compat.InCombat() then return end
      local typing = type(GetCurrentKeyBoardFocus) == "function" and GetCurrentKeyBoardFocus() ~= nil
      local isSwitchKey = (key == "PADLTRIGGER" or key == "PADRTRIGGER" or key == "PADRSTICK")
      local take = (not typing) and isSwitchKey
      if type(selfFrame.SetPropagateKeyboardInput) == "function" then
        pcall(selfFrame.SetPropagateKeyboardInput, selfFrame, not take)
      end
      if take then
        local now = GetTime()
        if not _G.PadSuiteFrameSwitchAt or (now - _G.PadSuiteFrameSwitchAt) >= 0.12 then
          _G.PadSuiteFrameSwitchAt = now
          Panel:FocusSelf()
          ns.Compat.PlaySound("click")
        end
      end
    end)
    c:SetScript("OnGamePadButtonUp", function(selfFrame, key)
      if ns.Compat.InCombat() then return end
      local take = (key == "PADLTRIGGER" or key == "PADRTRIGGER" or key == "PADRSTICK")
      if type(selfFrame.SetPropagateKeyboardInput) == "function" then
        pcall(selfFrame.SetPropagateKeyboardInput, selfFrame, not take)
      end
    end)
  end
  self.compReturnCatcher = c
  return c
end

function Panel:SetCompanionFocus(yielded, skipBankNotify)
  if not self.frame then return end
  local compKind = self:GetCompanionInfo()
  if yielded and not compKind then yielded = false end
  self.companionFocus = (yielded == true)

  if self.companionFocus then
    if self.reqUI and self.reqUI:IsShown() then self.reqUI:Close(true) end
    self:CloseItemMenu(true)
    self.frame.pbPadActive = false
    ns.Gamepad:ClearSelection()
    ns.Gamepad:SyncFramePad()
    if compKind == "padbank" or compKind == "padmail" then
      if self.compReturnCatcher and self.compReturnCatcher:IsShown() then
        if not ns.Compat.InCombat() and type(self.compReturnCatcher.EnableGamePadButton) == "function" then
          pcall(self.compReturnCatcher.EnableGamePadButton, self.compReturnCatcher, false)
        end
        self.compReturnCatcher:Hide()
      end
      local api = (compKind == "padbank") and _G.PadBankAPI or _G.PadMailAPI
      if not skipBankNotify and type(api) == "table" and type(api.Focus) == "function" then
        pcall(api.Focus)
      end
    elseif ns.Compat.IsGamepadMode() and not ns.Compat.InCombat() then
      local c = self:EnsureCompanionReturnCatcher()
      c:Show()
      if type(c.EnableGamePadButton) == "function" then pcall(c.EnableGamePadButton, c, true) end
      if type(c.SetPropagateKeyboardInput) == "function" then pcall(c.SetPropagateKeyboardInput, c, true) end
    end
  else
    if self.compReturnCatcher and self.compReturnCatcher:IsShown() then
      if not ns.Compat.InCombat() and type(self.compReturnCatcher.EnableGamePadButton) == "function" then
        pcall(self.compReturnCatcher.EnableGamePadButton, self.compReturnCatcher, false)
      end
      self.compReturnCatcher:Hide()
    end
    if self.frame:IsShown() then
      if not skipBankNotify and (compKind == "padbank" or compKind == "padmail") then
        local api = (compKind == "padbank") and _G.PadBankAPI or _G.PadMailAPI
        if type(api) == "table" and type(api.SetPadActive) == "function" then
          pcall(api.SetPadActive, false)
        end
      end
      self.frame.pbPadActive = true
      ns.Gamepad:SyncFramePad()
      self:SelectInitialNode()
    end
  end
  self:UpdateChrome()
  self:UpdateTrayText()
  self:UpdatePromptBar()
  self:RefreshHoveredCursor()
  self:SyncMoveFadeIcons()
  if ns.Gamepad and ns.Gamepad.SyncSelection then
    local hadSel = ns.Gamepad.selectedNode ~= nil and ns.Gamepad.selectedHost == self.frame
    local ok = ns.Gamepad:SyncSelection()
    if hadSel and not ok and ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() and self.frame.pbPadActive ~= false and not self.companionFocus then
      self:SelectInitialNode()
    end
  end
end

function Panel:FocusSelf()
  if not (self.frame and self.frame:IsShown()) then return end
  if self.companionFocus or self.frame.pbPadActive == false then
    self:SetCompanionFocus(false, false)
  end
end

------------------------------------------------------------------------
-- Selected Item Inspector & Item Actions Popup ([Y])
------------------------------------------------------------------------

function Panel:UpdateInspector(rec)
  self.inspectedItem = rec
  local ins = self.bagsUI and self.bagsUI.inspector
  if not ins then return end

  local showPad = ns.Compat.ShouldShowGamepadHints()
  local G = ns.Compat.KeyGlyph

  if type(CursorHasItem) == "function" and CursorHasItem() then
    local cType, cId, cLink = GetCursorInfo()
    if cType == "item" then
      local cName, _, cQual, _, _, _, _, _, _, cIcon = ns.Compat.GetItemInfo(cLink or cId)
      ins.slot.icon:SetTexture(cIcon or "Interface\\Icons\\INV_Misc_QuestionMark")
      ins.slot.icon:Show()
      ins.slot.count:SetText("")
      if type(ins.slot.SetBackdropBorderColor) == "function" then
        ins.slot:SetBackdropBorderColor(1, 0.85, 0.30, 1)
      end
      ins.name:SetText("|cffffd200" .. ns.L("inspMoving") .. "|r " .. tostring(cName or ""))
      ins.meta:SetText(showPad and ns.L("inspDropHintPad", G("PAD1", 14), G("PAD2", 14)) or ns.L("inspDropHintMKB"))
      ins.price:SetText("")
      ins.loc:SetText("")
      return
    end
  end

  if not rec or rec.empty then
    self._lastInspectedKey = nil
    ins.slot.icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
    ins.slot.icon:SetAlpha(0.35)
    ins.slot.icon:Show()
    ins.slot.count:SetText("")
    if type(ins.slot.SetBackdropBorderColor) == "function" then
      ins.slot:SetBackdropBorderColor(unpack(COLOR.emptyBd))
    end
    ins.name:SetText("|cffc4baa6" .. (rec and ns.L("inspEmptySlot") or ns.L("inspSelectItem")) .. "|r")
    local defHint = showPad and ns.L("inspHintDefaultPad", G("PAD3", 14), G("PAD1", 14)) or ns.L("inspHintDefaultMKB")
    ins.meta:SetText(rec and string.format("%s · %s %d", rec.bagName or "", ns.L("lblSlot"), rec.slot or 0) or defHint)
    ins.price:SetText("")
    ins.loc:SetText("")
    return
  end

  -- Primary-action affordance: keep the real item icon in the inspector and
  -- append the action icon + verb in the meta line (gold border for sell).
  local action = nil
  if ns.Compat and ns.Compat.GetPrimaryBagAction then
    local okA, resA = pcall(ns.Compat.GetPrimaryBagAction, rec)
    if okA then action = resA end
  end
  self._inspectorAction = action
  ins.slot.icon:SetTexture(rec.icon)
  ins.slot.icon:SetAlpha(1)
  ins.slot.icon:Show()
  ins.slot.count:SetText(rec.count > 1 and tostring(rec.count) or "")
  if type(ins.slot.SetBackdropBorderColor) == "function" then
    if action and action.kind == "sell" then
      ins.slot:SetBackdropBorderColor(1, 0.85, 0.30, 1)
    else
      ins.slot:SetBackdropBorderColor(qualityBorder(rec.quality))
    end
  end

  local r, g, b = ns.Compat.GetItemQualityColor(rec.quality)
  ins.name:SetText(rec.name or "")
  ins.name:SetTextColor(r or 1, g or 1, b or 1)

  local metaParts = {}
  if rec.itemSubType and rec.itemSubType ~= "" then
    metaParts[#metaParts + 1] = rec.itemSubType
  elseif rec.itemType and rec.itemType ~= "" then
    metaParts[#metaParts + 1] = rec.itemType
  end
  if rec.ilvl and rec.ilvl > 1 then
    metaParts[#metaParts + 1] = "iLvl " .. tostring(rec.ilvl)
  end
  local bind = ns.Compat.GetBagItemBindState(rec.bag, rec.slot, rec.isBound, rec.bindType, rec.link)
  if bind == "warbound" then
    metaParts[#metaParts + 1] = "|cff44ccff" .. ns.L("bindWarbound") .. "|r"
  elseif bind == "soulbound" then
    metaParts[#metaParts + 1] = "|cffc8bca6" .. ns.L("bindSoulbound") .. "|r"
  elseif bind == "boe" then
    metaParts[#metaParts + 1] = "|cff5ceb6b" .. ns.L("bindBoE") .. "|r"
  end
  if bind ~= "soulbound" and ns.Requests and ns.Requests.GetItemSummary then
    local rSum = ns.Requests:GetItemSummary(rec.itemID, rec.name, rec.link)
    if rSum and rSum.othersQty > 0 then
      local first = rSum.others and rSum.others[1]
      local reqLbl
      if first then
        reqLbl = ns.L("reqInspectorTag", first.requester, first.qty or rSum.othersQty)
        if #rSum.others > 1 then
          reqLbl = reqLbl .. " +" .. tostring(#rSum.others - 1)
        end
      else
        reqLbl = ns.L("reqShortTag", rSum.othersQty)
      end
      metaParts[#metaParts + 1] = "|cff6ef282" .. ns.Compat.IconMarkup("Interface\\Icons\\INV_Letter_15", 11) .. " " .. reqLbl .. "|r"
    end
  end
  if action and action.labelKey then
    local actIco = action.icon and (ns.Compat.IconMarkup(action.icon, 12) .. " ") or ""
    metaParts[#metaParts + 1] = actIco .. "|cffffd200" .. ns.L(action.labelKey) .. "|r"
  end
  ins.meta:SetText(table.concat(metaParts, " · "))

  local nextKey = tostring(rec.bag) .. ":" .. tostring(rec.slot) .. ":" .. tostring(rec.itemID)
  if nextKey ~= self._lastInspectedKey then
    self._lastInspectedKey = nextKey
    if ins.flash and self.frame and self.frame:IsShown() and ns.Anim and ns.Anim.PlayFlash then
      ns.Anim:PlayFlash(ins.flash, 0.16, 0.14)
    end
  end

  if ns.db and ns.db.showVendorPrice ~= false and (rec.sellPrice or 0) > 0 and not rec.hasNoValue then
    local total = rec.sellPrice * (rec.count or 1)
    ins.price:SetText(ns.Compat.FormatMoneyCompact(total))
  elseif rec.isQuest then
    ins.price:SetText("|cffffd200" .. ns.L("catQuest") .. "|r")
  else
    ins.price:SetText("")
  end
  ins.loc:SetText(string.format("%s · #%d", rec.bagName or "", rec.slot or 0))
  return action
end

local function isCursorBusy()
  return (type(CursorHasItem) == "function" and CursorHasItem())
    or (type(CursorHasSpell) == "function" and CursorHasSpell())
    or (type(CursorHasMoney) == "function" and CursorHasMoney())
    or (type(CursorHasMacro) == "function" and CursorHasMacro())
end

local function positionCursorBadge(badge)
  if type(GetCursorPosition) ~= "function" then return end
  local cx, cy = GetCursorPosition()
  local scale = (UIParent and type(UIParent.GetEffectiveScale) == "function" and UIParent:GetEffectiveScale()) or 1
  if scale <= 0 then scale = 1 end
  if badge._lastCx == cx and badge._lastCy == cy and badge._lastScale == scale then return end
  badge._lastCx = cx
  badge._lastCy = cy
  badge._lastScale = scale
  badge:ClearAllPoints()
  badge:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (cx / scale) + 14, (cy / scale) - 14)
end

-- Borderless transparent cutout icon following the pointer (no dark box or border).
local function ensureActionCursorBadge(panel)
  local badge = panel._cursorBadge
  if type(badge) == "table" then return badge end
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(26, 26)
  f:SetFrameStrata("TOOLTIP")
  f:SetFrameLevel(100)
  f:EnableMouse(false)
  f.shadow = f:CreateTexture(nil, "BORDER")
  f.shadow:SetPoint("TOPLEFT", 1.5, -1.5)
  f.shadow:SetPoint("BOTTOMRIGHT", 1.5, -1.5)
  f.shadow:SetTexCoord(0, 1, 0, 1)
  f.shadow:SetVertexColor(0, 0, 0, 0.55)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetAllPoints()
  f.icon:SetTexCoord(0, 1, 0, 1)
  f:Hide()
  panel._cursorBadge = f
  return f
end

local function hideActionCursorBadge(panel)
  local badge = panel._cursorBadge
  if type(badge) == "table" then
    badge:SetScript("OnUpdate", nil)
    badge:Hide()
  end
end

function Panel:IsItemMenuOpen()
  return self.itemMenu and self.itemMenu:IsShown() == true and (not self.itemMenu._paClosing)
end

local function cursorBadgeOnUpdate(selfB, elapsed)
  local slot = Panel._hoveredSlot
  if not Panel.frame or not Panel.frame:IsShown() or Panel.activeTab ~= "bags"
      or Panel:IsItemMenuOpen()
      or (Panel.reqUI and Panel.reqUI:IsShown()) or isCursorBusy()
      or Panel._lastPadMode == true
      or (slot and (not slot:IsVisible() or (type(slot.IsMouseOver) == "function" and not slot:IsMouseOver()))) then
    Panel._hoveredSlot = nil
    Panel:SetActionCursor(nil)
    return
  end
  local acc = (selfB._padCheckAcc or 0) + (tonumber(elapsed) or 0.016)
  if acc >= 0.2 then
    selfB._padCheckAcc = 0
    if ns.Compat.IsGamepadMode() or ns.Compat.ConsolePortActive() then
      Panel._hoveredSlot = nil
      Panel:SetActionCursor(nil)
      return
    end
  else
    selfB._padCheckAcc = acc
  end
  positionCursorBadge(selfB)
end

-- Mouse-cursor affordance for the primary bag action (MKB mode): renders a
-- unified, crisp 26x26 borderless transparent cutout beside the pointer for
-- every action (never swaps to low-res legacy Blizzard cursor icons).
function Panel:SetActionCursor(action, ownerSlot)
  if ownerSlot ~= nil then self._hoveredSlot = ownerSlot end
  local padLike = ns.Compat.IsGamepadMode() or ns.Compat.ConsolePortActive()
  local blocked = padLike or isCursorBusy()
    or self:IsItemMenuOpen()
    or (self.reqUI and self.reqUI:IsShown())
    or (self.frame and not self.frame:IsShown())
    or (self.activeTab ~= "bags")
  if type(action) ~= "table" or blocked or type(action.icon) ~= "string" or action.icon == "" then
    hideActionCursorBadge(self)
    return
  end

  local badge = ensureActionCursorBadge(self)
  if self._cursorBadgeIcon ~= action.icon then
    badge.shadow:SetTexture(action.icon)
    badge.icon:SetTexture(action.icon)
    self._cursorBadgeIcon = action.icon
  end
  positionCursorBadge(badge)
  if not badge:IsShown() then
    badge._padCheckAcc = 0
    badge:Show()
    badge:SetScript("OnUpdate", cursorBadgeOnUpdate)
  end
end

function Panel:RefreshHoveredCursor()
  local slot = self._hoveredSlot
  if not slot or not self.frame or not self.frame:IsShown() or self.activeTab ~= "bags" then
    self._hoveredSlot = nil
    self:SetActionCursor(nil)
    return
  end
  if not slot:IsVisible() or (type(slot.IsMouseOver) == "function" and not slot:IsMouseOver()) then
    self._hoveredSlot = nil
    self:SetActionCursor(nil)
    return
  end
  if ns.Compat.IsGamepadMode() or ns.Compat.ConsolePortActive() or isCursorBusy()
      or self:IsItemMenuOpen()
      or (self.reqUI and self.reqUI:IsShown()) then
    self:SetActionCursor(nil)
    return
  end
  local action = nil
  if slot.pbRec and not slot.pbRec.empty and ns.Compat and ns.Compat.GetPrimaryBagAction then
    local okA, resA = pcall(ns.Compat.GetPrimaryBagAction, slot.pbRec)
    if okA then action = resA end
  end
  self:SetActionCursor(action, slot)
end

local function registerSpecialFrame(name)
  if type(_G.UISpecialFrames) ~= "table" or type(name) ~= "string" or name == "" then return end
  for _, existing in ipairs(_G.UISpecialFrames) do
    if existing == name then return end
  end
  table.insert(_G.UISpecialFrames, name)
end

local DRAWER_W = 256

function Panel:BuildItemMenu(host)
  local catcher = CreateFrame("Button", nil, UIParent)
  catcher:SetAllPoints(UIParent)
  catcher:SetFrameStrata("HIGH")
  catcher:SetFrameLevel(10)
  catcher:EnableMouse(true)
  catcher:Hide()
  catcher:SetScript("OnClick", function() Panel:CloseItemMenu() end)

  local okP, pop = pcall(CreateFrame, "Frame", "PadBagItemMenu", host, "BackdropTemplate")
  if not okP or type(pop) ~= "table" then pop = CreateFrame("Frame", "PadBagItemMenu", host) end
  registerSpecialFrame("PadBagItemMenu")
  if type(pop.SetFixedFrameStrata) == "function" then pcall(pop.SetFixedFrameStrata, pop, true) end
  pop:SetFrameStrata("DIALOG")
  pop:SetFrameLevel(20)
  pop:SetSize(DRAWER_W, 240)
  pop:SetPoint("TOPLEFT", host, "TOPRIGHT", 6, -24)
  pop:SetClampedToScreen(true)
  pop:EnableMouse(true)
  if type(pop.SetBackdrop) == "function" then
    pop:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    pop:SetBackdropColor(unpack(COLOR.popBg))
    pop:SetBackdropBorderColor(unpack(COLOR.popBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(pop, "popBg", "popBd")
    end
  end
  if ns.Anim and ns.Anim.AttachPopupAnim then
    ns.Anim:AttachPopupAnim(pop, 8, 0)
  end
  pop:SetScript("OnHide", function()
    catcher:Hide()
    Panel.deleteArmedUntil = 0
    Panel.deleteArmedKey = nil
  end)
  pop:Hide()
  pop.catcher = catcher

  pop.iconFrame = makeSlotFrame(pop, 34)
  pop.iconFrame:SetPoint("TOPLEFT", 10, -10)

  local closeBtn = ns.Compat.CreateCloseButton(pop, 22, function() Panel:CloseItemMenu() end)
  closeBtn:SetPoint("TOPRIGHT", -3, -3)
  closeBtn.pbSkipPad = true
  closeBtn.pbPadFocus = false
  pop.closeBtn = closeBtn

  pop.title = setShadow(ns.Fonts:String(pop, "OVERLAY", "NormalSmall"))
  pop.title:SetPoint("TOPLEFT", pop.iconFrame, "TOPRIGHT", 8, -1)
  pop.title:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
  pop.title:SetJustifyH("LEFT")
  pop.title:SetMaxLines(1)
  pop.title:SetWordWrap(false)
  pop.title:SetTextColor(unpack(COLOR.gold))

  pop.meta = setShadow(ns.Fonts:String(pop, "OVERLAY", "DisableSmall"))
  pop.meta:SetPoint("BOTTOMLEFT", pop.iconFrame, "BOTTOMRIGHT", 8, 1)
  pop.meta:SetPoint("RIGHT", pop, "RIGHT", -10, 0)
  pop.meta:SetJustifyH("LEFT")
  pop.meta:SetMaxLines(1)
  pop.meta:SetWordWrap(false)
  pop.meta:SetTextColor(unpack(COLOR.muted))

  pop.rule = pop:CreateTexture(nil, "ARTWORK")
  pop.rule:SetHeight(1)
  pop.rule:SetPoint("TOPLEFT", 10, -50)
  pop.rule:SetPoint("TOPRIGHT", -10, -50)
  pop.rule:SetColorTexture(unpack(COLOR.barBd))

  pop.btns = {}
  local function makeMenuBtn(idx)
    local okB, b = pcall(CreateFrame, "Button", nil, pop, "BackdropTemplate")
    if not okB or type(b) ~= "table" then b = CreateFrame("Button", nil, pop) end
    b:SetHeight(25)
    b:SetPoint("TOPLEFT", 10, -58 - (idx - 1) * 29)
    b:SetPoint("TOPRIGHT", -10, -58 - (idx - 1) * 29)
    if type(b.SetBackdrop) == "function" then
      b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
      b:SetBackdropColor(unpack(COLOR.rowBg))
      b:SetBackdropBorderColor(unpack(COLOR.rowBd))
      if ns.Compat and ns.Compat.RegisterThemedBackdrop then
        ns.Compat.RegisterThemedBackdrop(b, "rowBg", "rowBd", { bgField = "pbBaseBg", bdField = "pbBaseBd" })
      end
    end
    b.label = setShadow(ns.Fonts:String(b, "OVERLAY", "HighlightSmall"))
    b.label:SetPoint("LEFT", 10, 0)
    b.label:SetPoint("RIGHT", -10, 0)
    b.label:SetJustifyH("LEFT")
    b.label:SetTextColor(unpack(COLOR.cream))
    b.pbShowArrow = true
    b:SetScript("OnEnter", function(self)
      if type(self.SetBackdropColor) == "function" then
        self:SetBackdropColor(unpack(COLOR.rowHov))
        self:SetBackdropBorderColor(1, 0.85, 0.30, 1)
      end
    end)
    b:SetScript("OnLeave", function(self)
      if type(self.SetBackdropColor) == "function" then
        self:SetBackdropColor(unpack(self.pbBaseBg or COLOR.rowBg))
        self:SetBackdropBorderColor(unpack(self.pbBaseBd or COLOR.rowBd))
      end
    end)
    b:SetScript("OnClick", function(self)
      if type(self.pbRun) == "function" then self.pbRun() end
    end)
    return b
  end

  for i = 1, 8 do pop.btns[i] = makeMenuBtn(i) end

  pop.hint = setShadow(ns.Fonts:String(pop, "OVERLAY", "DisableSmall"))
  pop.hint:SetPoint("BOTTOMLEFT", 10, 8)
  pop.hint:SetPoint("BOTTOMRIGHT", -10, 8)
  pop.hint:SetJustifyH("CENTER")
  pop.hint:SetTextColor(unpack(COLOR.muted))
  pop.hint:Hide()

  self.itemMenu = pop
  return pop
end

function Panel:OpenItemMenu(rec, anchorNode)
  if not rec or rec.empty or not self.itemMenu then return end
  if self.reqUI and self.reqUI:IsShown() then self.reqUI:Close() end
  self._hoveredSlot = nil
  self:SetActionCursor(nil)
  local pop = self.itemMenu
  self.menuAnchorNode = anchorNode
  pop.rec = rec

  if pop.iconFrame then
    pop.iconFrame.icon:SetTexture(rec.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    pop.iconFrame.icon:SetAlpha(1)
    pop.iconFrame.icon:Show()
    pop.iconFrame.count:SetText((rec.count or 1) > 1 and tostring(rec.count) or "")
    if type(pop.iconFrame.SetBackdropBorderColor) == "function" then
      pop.iconFrame:SetBackdropBorderColor(qualityBorder(rec.quality))
    end
  end

  local qr, qg, qb = ns.Compat.GetItemQualityColor(rec.quality)
  pop.title:SetText(tostring(rec.name or ""))
  pop.title:SetTextColor(qr or 1, qg or 1, qb or 1)

  local metaParts = {}
  if rec.ilvl and rec.ilvl > 1 then
    metaParts[#metaParts + 1] = "iLvl " .. tostring(rec.ilvl)
  end
  local bind = ns.Compat.GetBagItemBindState(rec.bag, rec.slot, rec.isBound, rec.bindType, rec.link)
  if bind == "warbound" then
    metaParts[#metaParts + 1] = "|cff44ccff" .. ns.L("bindWarbound") .. "|r"
  elseif bind == "soulbound" then
    metaParts[#metaParts + 1] = "|cffc8bca6" .. ns.L("bindSoulbound") .. "|r"
  elseif bind == "boe" then
    metaParts[#metaParts + 1] = "|cff5ceb6b" .. ns.L("bindBoE") .. "|r"
  end
  if rec.itemSubType and rec.itemSubType ~= "" then
    metaParts[#metaParts + 1] = rec.itemSubType
  elseif rec.itemType and rec.itemType ~= "" then
    metaParts[#metaParts + 1] = rec.itemType
  end
  pop.meta:SetText(#metaParts > 0 and table.concat(metaParts, " · ") or string.format("%s #%d", rec.bagName or "", rec.slot or 0))

  local actions = {}
  actions[#actions + 1] = {
    text = ns.L("menuPickup"),
    run = function()
      ns.Compat.PickupBagItem(rec.bag, rec.slot)
      ns.Compat.PlaySound("click")
      Panel:CloseItemMenu()
      Panel:RequestRefresh()
    end,
  }

  local ctx = ns.Compat.GetInteractionContext()
  local padMailShown = type(_G.PadMailAPI) == "table"
    and type(_G.PadMailAPI.IsLiveOpen) == "function" and _G.PadMailAPI.IsLiveOpen()
    and (type(_G.PadMailAPI.IsShown) ~= "function" or _G.PadMailAPI.IsShown() == true)
  local mailCanAttach = (ctx == "mail") and (
    (padMailShown and type(_G.PadMailAPI.IsSendTabOpen) == "function" and _G.PadMailAPI.IsSendTabOpen())
    or ((not padMailShown) and type(_G.SendMailFrame) == "table" and _G.SendMailFrame:IsShown())
  )
  if ctx == "merchant" or ctx == "bank" or ctx == "trade" or mailCanAttach then
    local lblKey = ctx == "merchant" and "menuSell" or (ctx == "bank" and "menuDeposit" or (ctx == "mail" and "menuAttach" or "menuTrade"))
    actions[#actions + 1] = {
      text = "|cffffd200" .. ns.L(lblKey) .. "|r",
      run = function()
        ns.Engine:ContextTransfer(rec.bag, rec.slot)
        Panel:CloseItemMenu()
        Panel:RequestRefresh()
      end,
    }
  elseif ns.Compat.IsEquippableItem and ns.Compat.IsEquippableItem(rec) and type(AutoEquipCursorItem) == "function" then
    actions[#actions + 1] = {
      text = "|cffffd200" .. ns.L("actEquip") .. "|r",
      run = function()
        if not ns.Compat.InCombat() then
          ns.Compat.PickupBagItem(rec.bag, rec.slot)
          if type(CursorHasItem) == "function" and CursorHasItem() then
            pcall(AutoEquipCursorItem)
          end
          ns.Compat.PlaySound("click")
        end
        Panel:CloseItemMenu()
        Panel:RequestRefresh()
      end,
    }
  end

  if rec.bag ~= nil and rec.slot ~= nil then
    local existingSlot = rec.itemID and ns.Compat.FindItemActionSlot(rec.itemID)
    local emptySlot = (not existingSlot) and ns.Compat.FindEmptyActionSlot()
    local bindText = existingSlot and ns.L("menuOnActionBar", existingSlot)
      or (emptySlot and ("|cffffd200" .. ns.L("menuBindActionBar", emptySlot) .. "|r") or ns.L("menuActionBarFull"))
    actions[#actions + 1] = {
      text = bindText,
      run = function()
        local status, slot = ns.Compat.PlaceBagItemOnActionBar(rec.bag, rec.slot, rec.itemID)
        Panel:CloseItemMenu()
        if status == "bound" then
          ns.Print(ns.L("chatBoundActionBar", rec.name or "", slot or 0))
          ns.Compat.PlaySound("done")
        elseif status == "already" then
          ns.Print(ns.L("chatActionBarAlready", rec.name or "", slot or 0))
        elseif status == "cursor" then
          ns.Print(ns.L("chatCursorBusy"))
        elseif status == "full" then
          ns.Print(ns.L("chatActionBarFull"))
        elseif status == "combat" then
          ns.Print(ns.L("chatCombatBlocked"))
        else
          ns.Print(ns.L("chatActionBarFail", rec.name or ""))
        end
        Panel:RequestRefresh()
      end,
    }
  end

  if (rec.count or 1) > 1 then
    actions[#actions + 1] = {
      text = ns.L("menuSplitHalf", math.floor(rec.count / 2)),
      run = function()
        ns.Compat.SplitBagItem(rec.bag, rec.slot, math.max(1, math.floor(rec.count / 2)))
        ns.Compat.PlaySound("click")
        Panel:CloseItemMenu()
        Panel:RequestRefresh()
      end,
    }
  end

  if rec.link and (not ns.Compat.IsGamepadMode() or (type(ChatEdit_GetActiveWindow) == "function" and ChatEdit_GetActiveWindow() ~= nil)) then
    actions[#actions + 1] = {
      text = ns.L("menuLinkChat"),
      run = function()
        -- Never open Blizzard's chat box from addon code in Gamepad Mode (taints InputBindingManager).
        local box = type(ChatEdit_GetActiveWindow) == "function" and ChatEdit_GetActiveWindow() or nil
        if box and type(box.Insert) == "function" then
          pcall(box.Insert, box, rec.link)
        elseif not ns.Compat.IsGamepadMode() and type(ChatEdit_InsertLink) == "function" then
          pcall(ChatEdit_InsertLink, rec.link)
        end
        ns.Compat.PlaySound("click")
        Panel:CloseItemMenu()
      end,
    }
  end

  if not ns.Compat.IsGamepadMode() and rec.link and (rec.classID == 2 or rec.classID == 4) and type(DressUpItemLink) == "function" then
    actions[#actions + 1] = {
      text = ns.L("menuDressUp"),
      run = function()
        pcall(DressUpItemLink, rec.link)
        ns.Compat.PlaySound("click")
        Panel:CloseItemMenu()
      end,
    }
  end

  local delKey = rec.bag .. ":" .. rec.slot .. ":" .. tostring(rec.itemID)
  local delArmed = (self.deleteArmedKey == delKey and GetTime() < (self.deleteArmedUntil or 0))
  actions[#actions + 1] = {
    text = delArmed and ("|cffff5555" .. ns.L("menuConfirmDelete") .. "|r") or ("|cffff8877" .. ns.L("menuDelete") .. "|r"),
    hot = delArmed,
    run = function()
      local now = GetTime()
      if Panel.deleteArmedKey == delKey and now < (Panel.deleteArmedUntil or 0) then
        Panel.deleteArmedKey = nil
        Panel.deleteArmedUntil = 0
        ns.Engine:DeleteItem(rec.bag, rec.slot)
        Panel:CloseItemMenu()
        Panel:RequestRefresh()
      else
        Panel.deleteArmedKey = delKey
        Panel.deleteArmedUntil = now + 4.0
        ns.Compat.PlaySound("warn")
        Panel:OpenItemMenu(rec, anchorNode)
        ns.ScheduleOnce("pb_del_disarm", 4.05, function()
          if Panel.deleteArmedKey == delKey and GetTime() >= (Panel.deleteArmedUntil or 0) then
            Panel.deleteArmedKey = nil
            Panel.deleteArmedUntil = 0
            if Panel.itemMenu and Panel.itemMenu:IsShown() and Panel.itemMenu.rec == rec then
              Panel:OpenItemMenu(rec, anchorNode)
            end
          end
        end)
      end
    end,
  }

  for i = 1, #pop.btns do
    local b = pop.btns[i]
    local a = actions[i]
    if a then
      b.label:SetText(a.text)
      b.pbRun = a.run
      b.pbBaseBg = a.hot and { 0.34, 0.10, 0.09, 0.98 } or COLOR.rowBg
      b.pbBaseBd = a.hot and { 0.94, 0.32, 0.28, 1 } or COLOR.rowBd
      if type(b.SetBackdropColor) == "function" then
        b:SetBackdropColor(unpack(b.pbBaseBg))
        b:SetBackdropBorderColor(unpack(b.pbBaseBd))
      end
      b:Show()
    else
      b.pbRun = nil
      b:Hide()
    end
  end

  local showHint = ns.Compat.ShouldShowGamepadHints()
  if pop.hint then
    if showHint then
      local G = ns.Compat.KeyGlyph
      pop.hint:SetText(ns.L("hintMenu", G("PAD1", 15), G("PAD2", 15)))
      pop.hint:Show()
    else
      pop.hint:Hide()
    end
  end

  local footerPad = showHint and 26 or 8
  pop:SetSize(DRAWER_W, 58 + #actions * 29 + footerPad)

  pop:ClearAllPoints()
  local host = self.frame
  if host then
    local scale = (type(host.GetEffectiveScale) == "function" and host:GetEffectiveScale())
      or (type(host.GetScale) == "function" and host:GetScale()) or 1
    if scale <= 0 then scale = 1 end
    local screenW = (type(UIParent) == "table" and type(UIParent.GetWidth) == "function" and UIParent:GetWidth()) or 1366
    local hostRight = (type(host.GetRight) == "function" and host:GetRight()) or nil
    if hostRight and ((hostRight * scale) + ((DRAWER_W + 10) * scale) <= (screenW - 4)) then
      pop:SetPoint("TOPLEFT", host, "TOPRIGHT", 6, -24)
    else
      pop:SetPoint("TOPRIGHT", host, "TOPRIGHT", -10, -32)
    end
  end

  if pop.catcher then
    pop.catcher:SetFrameStrata("HIGH")
    pop.catcher:SetFrameLevel(10)
    pop.catcher:Show()
  end
  local wasShown = self:IsItemMenuOpen()
  pop:SetFrameStrata("DIALOG")
  pop:SetFrameLevel(20)
  pop:Show()
  if type(pop.Raise) == "function" then pcall(pop.Raise, pop) end
  if (not wasShown) and type(pop._animOpen) == "function" then
    pop:_animOpen()
  else
    pop:SetAlpha(1)
    pop:EnableMouse(true)
  end
  self.frame.pbPopup = pop
  ns.Gamepad:SyncSelectedSecureItem(nil)
  if ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() then
    local nodes = ns.Gamepad:CollectNodes(self.frame)
    if nodes[1] then ns.Gamepad:SelectNode(self.frame, nodes[1]) end
  end
end

function Panel:CloseItemMenu(instant)
  local pop = self.itemMenu
  if self.frame and self.frame.pbPopup == pop then
    self.frame.pbPopup = nil
  end
  if pop and pop.catcher then
    pop.catcher:Hide()
  end
  if pop and pop:IsShown() then
    if (not instant) and type(pop._animClose) == "function" then
      pop:_animClose(false)
    elseif type(pop._animSnapHide) == "function" then
      pop:_animSnapHide()
    else
      pop:Hide()
    end
  end
  if self.frame and self.frame:IsShown() and not self.companionFocus and self.frame.pbPadActive ~= false
      and not ns.Compat.InCombat() and ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() then
    local target = (self.menuAnchorNode and self.menuAnchorNode:IsVisible()) and self.menuAnchorNode or nil
    if not target then
      local nodes = ns.Gamepad:CollectNodes(self.frame)
      target = nodes[1]
    end
    if target then ns.Gamepad:SelectNode(self.frame, target) end
  end
end

------------------------------------------------------------------------
-- Tab Builders
------------------------------------------------------------------------

local function buildBagsHero(heroPane, topBar)
  local ui = {}
  Panel.bagsUI = ui
  local barHost = topBar or heroPane

  -- TopBar compact single-row 24px icon toolbar: Search Box (flex) | [R-Stick] 6 Category Pills | Sort, Stack, Junk, Group
  local searchBox, searchEdit = makeSearchBox(barHost, ns.L("searchPlaceholder"), function(txt)
    Panel.searchText = txt
    if ns.Compat.InCombat() then Panel._pendingCombatRefresh = true end
    Panel:Refresh()
  end)
  searchBox:SetHeight(24)
  searchBox:SetPoint("TOPLEFT", barHost, "TOPLEFT", 4, -3)
  ui.searchBox = searchBox
  ui.searchEdit = searchEdit

  ui.ltGlyph = setShadow(ns.Fonts:String(barHost, "OVERLAY", "HighlightSmall"))
  ui.ltGlyph:Hide()

  local function makeToolbarIconBtn(parent, width, height, iconPath, onClick)
    local okB, b = pcall(CreateFrame, "Button", nil, parent, "BackdropTemplate")
    if not okB or type(b) ~= "table" then b = CreateFrame("Button", nil, parent) end
    b:SetSize(width, height)
    b.pbBaseBg = COLOR.rowBg
    b.pbBaseBd = COLOR.rowBd
    if type(b.SetBackdrop) == "function" then
      b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
      b:SetBackdropColor(unpack(COLOR.rowBg))
      b:SetBackdropBorderColor(unpack(COLOR.rowBd))
      if ns.Compat and ns.Compat.RegisterThemedBackdrop then
        ns.Compat.RegisterThemedBackdrop(b, "rowBg", "rowBd", { bgField = "pbBaseBg", bdField = "pbBaseBd" })
      end
    end
    b.activeBar = b:CreateTexture(nil, "OVERLAY")
    b.activeBar:SetHeight(2)
    b.activeBar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 2, 1)
    b.activeBar:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 1)
    b.activeBar:SetColorTexture(1.0, 0.86, 0.28, 1.0)
    b.activeBar:Hide()

    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(16, 16)
    b.icon:SetPoint("CENTER", 0, 1)
    b.icon:SetTexture(iconPath)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    b.badge = setShadow(ns.Fonts:String(b, "OVERLAY", "DisableSmall"))
    b.badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 3)
    b.badge:SetJustifyH("RIGHT")
    b.badge:Hide()

    b:SetScript("OnClick", function(selfBtn, mouseBtn)
      if selfBtn.pbDisabled then return end
      if type(onClick) == "function" then onClick(selfBtn, mouseBtn) end
    end)
    b:HookScript("OnMouseDown", function()
      if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
    end)
    b:SetScript("OnEnter", function(selfBtn)
      if not selfBtn.pbDisabled and type(selfBtn.SetBackdropColor) == "function" then
        selfBtn:SetBackdropColor(unpack(COLOR.rowHov))
        selfBtn:SetBackdropBorderColor(1, 0.85, 0.30, 1)
      end
      local tip = selfBtn.pbTip or (selfBtn.pbLabelKey and ns.L(selfBtn.pbLabelKey))
      if tip then
        Panel.hoverTip = tip
        Panel:UpdateTrayText()
        if GameTooltip and not ns.Compat.IsGamepadMode() then
          GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
          GameTooltip:SetText(tip, 1, 0.85, 0.30, 1, true)
          GameTooltip:Show()
        end
      end
    end)
    b:SetScript("OnLeave", function(selfBtn)
      if type(selfBtn.SetBackdropColor) == "function" then
        selfBtn:SetBackdropColor(unpack(selfBtn.pbBaseBg or COLOR.rowBg))
        selfBtn:SetBackdropBorderColor(unpack(selfBtn.pbBaseBd or COLOR.rowBd))
      end
      local tip = selfBtn.pbTip or (selfBtn.pbLabelKey and ns.L(selfBtn.pbLabelKey))
      if tip and Panel.hoverTip == tip then
        Panel.hoverTip = nil
        Panel:UpdateTrayText()
      end
      if GameTooltip then GameTooltip:Hide() end
    end)
    return b
  end

  ui.catBtns = {}
  for i, c in ipairs(CATEGORIES) do
    local b = makeToolbarIconBtn(barHost, 30, 24, c.icon, function(selfBtn)
      Panel.filterCat = selfBtn.pbCatKey
      Panel.toolbarFocusIdx = i
      ns.Compat.PlaySound("click")
      if ns.Compat.InCombat() then Panel._pendingCombatRefresh = true end
      Panel:Refresh()
    end)
    b.pbCatKey = c.key
    b.pbLabelKey = c.labelKey
    ui.catBtns[i] = b
  end

  local catUnderlineHost = CreateFrame("Frame", nil, barHost)
  catUnderlineHost:SetAllPoints(barHost)
  catUnderlineHost:EnableMouse(false)
  catUnderlineHost:SetFrameLevel((barHost:GetFrameLevel() or 10) + 5)
  local catUnderline = catUnderlineHost:CreateTexture(nil, "OVERLAY", nil, 5)
  catUnderline:SetHeight(2)
  catUnderline:SetColorTexture(1.0, 0.86, 0.28, 1.0)
  if ns.Compat and ns.Compat.DisablePixelSnap then ns.Compat.DisablePixelSnap(catUnderline) end
  catUnderline:Hide()
  ui.catUnderlineHost = catUnderlineHost
  ui.catUnderline = catUnderline

  ui.utilSort = makeToolbarIconBtn(barHost, 28, 24, "Interface\\Icons\\INV_Misc_Bag_10_Blue", function()
    ns.Engine:StartSort()
  end)

  ui.utilStack = makeToolbarIconBtn(barHost, 28, 24, "Interface\\Icons\\INV_Box_02", function()
    ns.Engine:StartCombine()
  end)

  ui.utilJunk = makeToolbarIconBtn(barHost, 28, 24, "Interface\\Icons\\INV_Misc_Coin_02", function()
    ns.Engine:SellJunk(false)
  end)

  ui.utilGroup = makeToolbarIconBtn(barHost, 28, 24, "Interface\\Icons\\INV_Misc_Note_06", function()
    ns.Set("groupByCategory", not (ns.db and ns.db.groupByCategory == true))
    ns.Compat.PlaySound("click")
  end)

  -- Full-width scrollable grid viewport inside heroPane (clips cleanly above footer;
  -- works even in combat via ScrollFrame:SetVerticalScroll without touching secure slots!)
  local gridScroll = CreateFrame("ScrollFrame", nil, heroPane)
  gridScroll:SetPoint("TOPLEFT", heroPane, "TOPLEFT", 0, -2)
  gridScroll:SetPoint("BOTTOMRIGHT", heroPane, "BOTTOMRIGHT", 0, 52)
  gridScroll:EnableMouseWheel(true)
  gridScroll:SetScript("OnMouseWheel", function(_, delta)
    local step = Panel._gridScrollStep or 38
    local base = Panel._gridScrollTarget or gridScroll:GetVerticalScroll() or 0
    Panel:SetGridScroll(base - (delta or 0) * step)
  end)
  ui.gridScroll = gridScroll

  local gridContent = CreateFrame("Frame", nil, gridScroll)
  gridContent:SetSize(1, 1)
  gridScroll:SetScrollChild(gridContent)
  ui.gridContent = gridContent

  Panel.slotFX = (ns.Anim and ns.Anim.CreateSlotFXPool) and ns.Anim:CreateSlotFXPool(gridContent, 12) or nil
  Panel.sweepFX = (ns.Anim and ns.Anim.CreateSweepFX) and ns.Anim:CreateSweepFX(heroPane) or nil
  Panel._seenSlotID = {}
  Panel._seenSlotCount = {}
  Panel._seenSeeded = false

  local sbTrack = CreateFrame("Frame", nil, heroPane)
  sbTrack:SetWidth(4)
  sbTrack:SetPoint("TOPRIGHT", gridScroll, "TOPRIGHT", -1, -2)
  sbTrack:SetPoint("BOTTOMRIGHT", gridScroll, "BOTTOMRIGHT", -1, 2)
  sbTrack:EnableMouse(false)
  sbTrack.bg = sbTrack:CreateTexture(nil, "BACKGROUND")
  sbTrack.bg:SetAllPoints()
  sbTrack.bg:SetColorTexture(0, 0, 0, 0.25)
  sbTrack.thumb = sbTrack:CreateTexture(nil, "ARTWORK")
  sbTrack.thumb:SetWidth(4)
  sbTrack.thumb:SetPoint("TOP", sbTrack, "TOP", 0, 0)
  sbTrack.thumb:SetHeight(24)
  sbTrack.thumb:SetColorTexture(0.88, 0.70, 0.28, 0.85)
  sbTrack:Hide()
  ui.gridScrollTrack = sbTrack

  -- Reusable collapsible, gamepad-focusable section headers for grouped "All" category view
  ui.groupHeaders = {}
  for i = 1, 8 do
    local h = CreateFrame("Button", nil, gridContent)
    h:SetHeight(16)
    h.pbGroupHeader = true
    h.pbShowArrow = true
    h.hl = h:CreateTexture(nil, "HIGHLIGHT")
    h.hl:SetPoint("TOPLEFT", 0, 0)
    h.hl:SetPoint("BOTTOMRIGHT", 0, 1)
    h.hl:SetColorTexture(1.0, 0.85, 0.30, 0.14)
    h.flash = h:CreateTexture(nil, "OVERLAY")
    h.flash:SetPoint("TOPLEFT", 0, 0)
    h.flash:SetPoint("BOTTOMRIGHT", 0, 1)
    h.flash:SetColorTexture(1.0, 0.86, 0.30, 1.0)
    if type(h.flash.SetBlendMode) == "function" then pcall(h.flash.SetBlendMode, h.flash, "ADD") end
    h.flash:Hide()
    h.arrow = h:CreateTexture(nil, "ARTWORK")
    h.arrow:SetSize(14, 14)
    h.arrow:SetPoint("LEFT", 1, 0)
    h.arrow:SetTexture("Interface\\Buttons\\UI-MinusButton-Up")
    h.label = ns.Fonts:Ink(h, "OVERLAY", "NormalSmall")
    h.label:SetPoint("LEFT", h.arrow, "RIGHT", 4, 0)
    h.label:SetPoint("RIGHT", h, "RIGHT", -4, 0)
    h.label:SetJustifyH("LEFT")
    h.rule = h:CreateTexture(nil, "ARTWORK")
    h.rule:SetHeight(1)
    h.rule:SetPoint("BOTTOMLEFT", 0, 0)
    h.rule:SetPoint("BOTTOMRIGHT", 0, 0)
    h.rule:SetColorTexture(unpack(COLOR.inkRule))
    if ns.Compat and ns.Compat.RegisterThemedRule then ns.Compat.RegisterThemedRule(h.rule) end
    h:SetScript("OnClick", function(selfBtn)
      if not selfBtn.pbGroupKey or not ns.db then return end
      ns.db.collapsedGroups = ns.db.collapsedGroups or {}
      if ns.db.collapsedGroups[selfBtn.pbGroupKey] then
        ns.db.collapsedGroups[selfBtn.pbGroupKey] = nil
      else
        ns.db.collapsedGroups[selfBtn.pbGroupKey] = true
      end
      ns.Compat.PlaySound("click")
      if ns.Compat.InCombat() then
        Panel._pendingCombatRefresh = true
      end
      Panel._seenSeeded = false
      Panel:Refresh()
      if selfBtn.flash and ns.Anim and ns.Anim.PlayFlash then
        ns.Anim:PlayFlash(selfBtn.flash, 0.45, 0.14)
      end
    end)
    h:HookScript("OnMouseDown", function()
      if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
    end)
    h:Hide()
    ui.groupHeaders[i] = h
  end

  -- Lightweight per-bag parent containers (SetID = bagID) + PERMANENT per-(bag, slot)
  -- ContainerFrameItemButtonTemplate buttons!
  -- Because every slot button stays permanently attached to its own bag holder with its
  -- permanent slot ID (ZERO runtime SetParent, ZERO fixed skin FrameLevel!), slots NEVER
  -- vanish after sort/combine/group AND work 100% IN COMBAT (open, filter, drink potions!).
  ui.bagHolders = {}
  local function getBagHolder(bagID)
    bagID = tonumber(bagID) or 0
    local h = ui.bagHolders[bagID]
    if not h then
      h = CreateFrame("Frame", nil, gridContent)
      h:SetAllPoints(gridContent)
      local baseStrata = (Panel.frame and Panel.frame:GetFrameStrata()) or "MEDIUM"
      local contentLvl = (gridContent:GetFrameLevel() or 14)
      pcall(h.SetFrameStrata, h, baseStrata)
      pcall(h.SetFrameLevel, h, contentLvl + 1)
      if type(h.SetID) == "function" then h:SetID(bagID) end
      h:Show()
      ui.bagHolders[bagID] = h
    end
    return h
  end
  ui.getBagHolder = getBagHolder

  local useItemButton = (WOW_PROJECT_ID ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE)
    or (type(GetBuildInfo) == "function" and select(4, GetBuildInfo()) == 16001)
    or (type(_G.ContainerFrameCombinedBags) == "table")

  local BLIZZ_HIDE_REGIONS = {
    "NormalTexture", "PushedTexture", "IconBorder", "IconOverlay", "IconOverlay2",
    "NewItemTexture", "BattlepayItemTexture", "IconQuestTexture", "JunkIcon",
    "UpgradeIcon", "Count", "Stock", "SlotBackground", "EmptySlot", "icon",
    "SearchOverlay", "searchOverlay", "ItemContextOverlay", "ExtendedSlot",
  }

  local function syncReqBadgeForAction(btn)
    local rb = type(btn) == "table" and btn._padReqBadge or nil
    if not rb then return end
    local actShown = type(btn.pbActionBadge) == "table" and btn.pbActionBadge:IsShown() == true
    if actShown then
      rb:Hide()
      if ns.Anim and ns.Anim.SyncStarGlint then ns.Anim:SyncStarGlint(rb, false) end
    elseif btn._padReqActive or rb._padReqActive then
      rb:Show()
      if ns.Anim and ns.Anim.SyncStarGlint then ns.Anim:SyncStarGlint(rb, rb._style ~= "mini") end
    end
  end
  Panel._syncReqBadgeForAction = syncReqBadgeForAction

  local function onSlotEnter(selfBtn)
    local action = Panel:UpdateInspector(selfBtn.pbRec)
    local padLike = ns.Compat.IsGamepadMode() or ns.Compat.ConsolePortActive()
    if type(selfBtn.pbActionBadge) == "table" then
      if padLike and action and action.icon then
        -- Gamepad has no mouse cursor: badge on the selected slot instead.
        selfBtn.pbActionBadge:SetTexture(action.icon)
        selfBtn.pbActionBadge:Show()
      else
        selfBtn.pbActionBadge:Hide()
      end
      syncReqBadgeForAction(selfBtn)
    end
    if not padLike then
      Panel._hoveredSlot = selfBtn
      Panel:SetActionCursor(isCursorBusy() and nil or action, selfBtn)
    else
      Panel._hoveredSlot = nil
      Panel:SetActionCursor(nil)
    end
    if GameTooltip and selfBtn.pbHasItem and selfBtn.pbBag ~= nil and selfBtn.pbSlot ~= nil then
      GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
      pcall(GameTooltip.SetBagItem, GameTooltip, selfBtn.pbBag, selfBtn.pbSlot)
      local rec = selfBtn.pbRec
      if rec and not rec.empty and ns.Requests and ns.Requests.AddTooltipLines then
        local bind = ns.Compat.GetBagItemBindState(rec.bag, rec.slot, rec.isBound, rec.bindType, rec.link)
        ns.Requests:AddTooltipLines(GameTooltip, rec.itemID, rec.name, bind == "soulbound", rec.link)
      end
      GameTooltip:Show()
    end
  end

  local function onSlotLeave(selfBtn)
    if type(selfBtn) == "table" and type(selfBtn.pbActionBadge) == "table" then
      selfBtn.pbActionBadge:Hide()
      syncReqBadgeForAction(selfBtn)
    end
    if Panel._hoveredSlot == selfBtn then Panel._hoveredSlot = nil end
    Panel:SetActionCursor(nil)
    if GameTooltip then GameTooltip:Hide() end
  end

  ui.bagSlotMap = {}
  ui.allSlots = {}
  ui.slots = {}
  local slotSeq = 0

  local function isPadMailSendActive()
    if type(_G.PadMailAPI) ~= "table" or type(_G.PadMailAPI.IsSendTabOpen) ~= "function" then
      return false
    end
    if type(_G.PadMailAPI.IsShown) == "function" then
      local okS, shown = pcall(_G.PadMailAPI.IsShown)
      if not (okS and shown == true) then return false end
    end
    local ok, open = pcall(_G.PadMailAPI.IsSendTabOpen)
    return ok and open == true
  end

  local function isMailSendActive()
    if type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.IsShown) == "function" then
      local okS, shown = pcall(_G.PadMailAPI.IsShown)
      if okS and shown == true then
        return isPadMailSendActive()
      end
    elseif isPadMailSendActive() then
      return true
    end
    return type(_G.SendMailFrame) == "table" and type(_G.SendMailFrame.IsVisible) == "function"
      and _G.SendMailFrame:IsVisible() == true
  end

  local function restoreNativeSlotClicks(selfBtn)
    if not selfBtn or not selfBtn._pbRestoreClicks then return end
    selfBtn._pbRestoreClicks = nil
    if not ns.Compat.InCombat() then
      pcall(selfBtn.RegisterForClicks, selfBtn, "LeftButtonUp", "RightButtonUp")
      if Panel._pbPendingRestoreClicks then Panel._pbPendingRestoreClicks[selfBtn] = nil end
    else
      Panel._pbPendingRestoreClicks = Panel._pbPendingRestoreClicks or {}
      Panel._pbPendingRestoreClicks[selfBtn] = true
    end
  end

  local function createBagSlot(bagID, slotIdx)
    bagID = tonumber(bagID) or 0
    slotIdx = tonumber(slotIdx) or 1
    local holder = getBagHolder(bagID)
    slotSeq = slotSeq + 1
    local btnName = "PadBagSlotButton" .. slotSeq
    local s = nil
    local nativeContainer = false
    -- Create on gridContent first then SetParent(holder) once at preallocation: on WoW Forever 16001 /
    -- Retail, ContainerFrameItemButtonTemplate initializes at a lower strata/level than DIALOG until
    -- explicitly reparented & synced to holder's DIALOG strata/level!
    if useItemButton then
      local okIB, btn = pcall(CreateFrame, "ItemButton", btnName, gridContent, "ContainerFrameItemButtonTemplate")
      if okIB and type(btn) == "table" then
        s = btn
        nativeContainer = true
      end
    end
    if not s then
      local okCB, btn = pcall(CreateFrame, "Button", btnName, gridContent, "ContainerFrameItemButtonTemplate")
      if okCB and type(btn) == "table" then
        s = btn
        nativeContainer = true
      end
    end
    if not s then
      local okFB, btn = pcall(CreateFrame, "Button", btnName, gridContent, "BackdropTemplate")
      s = (okFB and type(btn) == "table") and btn or CreateFrame("Button", btnName, gridContent)
    end
    if type(s.SetParent) == "function" then pcall(s.SetParent, s, holder) end
    if type(s.SetFixedFrameStrata) == "function" then pcall(s.SetFixedFrameStrata, s, false) end
    if type(s.SetFixedFrameLevel) == "function" then pcall(s.SetFixedFrameLevel, s, false) end
    local baseStrata = (Panel.frame and Panel.frame:GetFrameStrata()) or "MEDIUM"
    local slotLvl = math.max((holder:GetFrameLevel() or 13) + 1, (heroPane:GetFrameLevel() or 12) + 2)
    pcall(s.SetFrameStrata, s, baseStrata)
    pcall(s.SetFrameLevel, s, slotLvl)
    if type(s.SetScale) == "function" then pcall(s.SetScale, s, 1) end
    if type(s.SetBagID) == "function" then pcall(s.SetBagID, s, bagID) end
    s.pbNativeContainer = nativeContainer
    if type(s.SetID) == "function" then s:SetID(slotIdx) end
    s:SetSize(38, 38)
    -- Never register MiddleButtonUp on native ContainerFrameItemButtonTemplate so Middle-Click
    -- never falls into Blizzard's non-LeftButton UseContainerItem branch; handled in OnMouseUp.
    if nativeContainer then
      s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    else
      s:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    end
    s:RegisterForDrag("LeftButton")

    if nativeContainer then
      for _, rk in ipairs(BLIZZ_HIDE_REGIONS) do
        local reg = s[rk]
        if type(reg) == "table" then
          if type(reg.SetAlpha) == "function" then pcall(reg.SetAlpha, reg, 0) end
          if type(reg.Hide) == "function" then pcall(reg.Hide, reg) end
        end
      end
      if type(s.GetNormalTexture) == "function" then
        local nt = s:GetNormalTexture()
        if type(nt) == "table" then nt:SetAlpha(0); nt:Hide() end
      end
      if type(s.GetPushedTexture) == "function" then
        local pt = s:GetPushedTexture()
        if type(pt) == "table" then pt:SetAlpha(0); pt:Hide() end
      end
      if type(s.GetHighlightTexture) == "function" then
        local ht = s:GetHighlightTexture()
        if type(ht) == "table" then
          ht:SetAlpha(0)
          ht:Hide()
        end
      end
      if type(s.Cooldown) == "table" then s.Cooldown:Hide() end
    end

    -- Clean non-interactive visual skin frame synced explicitly above s & heroOuter by SyncSlotLayers()
    local okSkin, skin = pcall(CreateFrame, "Frame", nil, s, "BackdropTemplate")
    if not okSkin or type(skin) ~= "table" then skin = CreateFrame("Frame", nil, s) end
    skin:SetAllPoints(s)
    skin:EnableMouse(false)
    if type(skin.SetFixedFrameStrata) == "function" then pcall(skin.SetFixedFrameStrata, skin, false) end
    if type(skin.SetFixedFrameLevel) == "function" then pcall(skin.SetFixedFrameLevel, skin, false) end
    pcall(skin.SetFrameStrata, skin, baseStrata)
    pcall(skin.SetFrameLevel, skin, slotLvl + 1)
    skin:SetAlpha(1)
    skin:Show()
    if type(skin.SetBackdrop) == "function" then
      skin:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
      skin:SetBackdropColor(unpack(COLOR.emptyBg))
      skin:SetBackdropBorderColor(unpack(COLOR.emptyBd))
    end
    s.pbSkin = skin

    s.pbIcon = skin:CreateTexture(nil, "ARTWORK")
    s.pbIcon:SetPoint("TOPLEFT", 2, -2)
    s.pbIcon:SetPoint("BOTTOMRIGHT", -2, 2)
    s.pbIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    s.pbIcon:Hide()

    local okCd, cd = pcall(CreateFrame, "Cooldown", nil, skin, "CooldownFrameTemplate")
    if okCd and type(cd) == "table" then
      cd:SetAllPoints(s.pbIcon)
      cd:Hide()
      s.pbCooldown = cd
    end

    s.pbCount = setShadow(ns.Fonts:String(skin, "OVERLAY", "HighlightSmall"))
    s.pbCount:SetPoint("BOTTOMRIGHT", -2, 2)

    s.pbIlvl = setShadow(ns.Fonts:String(skin, "OVERLAY", "DisableSmall"))
    s.pbIlvl:SetPoint("TOPLEFT", 2, -2)
    s.pbIlvl:SetTextColor(1, 0.90, 0.48)

    s.pbBadge = setShadow(ns.Fonts:String(skin, "OVERLAY", "NormalSmall"))
    s.pbBadge:SetPoint("TOPRIGHT", -2, -2)

    -- Primary-action badge (sell coin / weapon / food / equip / use), shown
    -- only while the slot is hovered or gamepad-selected.
    s.pbActionBadge = skin:CreateTexture(nil, "OVERLAY")
    s.pbActionBadge:SetSize(18, 18)
    s.pbActionBadge:SetPoint("BOTTOMLEFT", 0, 0)
    s.pbActionBadge:SetTexCoord(0, 1, 0, 1)
    s.pbActionBadge:Hide()

    -- Dedicated non-interactive overlay host above pbSkin for external item badges (e.g. DoesItDie Plus / UsefulPlatesAndTooltips)
    local overlayHost = CreateFrame("Frame", nil, skin)
    overlayHost:SetAllPoints(skin)
    overlayHost:EnableMouse(false)
    if type(overlayHost.SetFixedFrameStrata) == "function" then pcall(overlayHost.SetFixedFrameStrata, overlayHost, false) end
    if type(overlayHost.SetFixedFrameLevel) == "function" then pcall(overlayHost.SetFixedFrameLevel, overlayHost, false) end
    pcall(overlayHost.SetFrameStrata, overlayHost, baseStrata)
    pcall(overlayHost.SetFrameLevel, overlayHost, slotLvl + 3)
    overlayHost:Show()
    s.pbOverlayHost = overlayHost
    if ns.Requests and ns.Requests.AttachBadge then
      ns.Requests:AttachBadge(s, "live")
    end

    s.pbLiveSlot = true
    s.pbPadFocus = false
    s:Hide()

    if nativeContainer then
      -- Preserve Blizzard's untainted ContainerFrameItemButton_OnClick & drag scripts so Right-Click
      -- drinks potions, uses trinkets, sells at vendors, and deposits at banks EVEN IN COMBAT!
      if type(s.HookScript) == "function" then
        s:HookScript("OnDragStart", function() Panel:SetActionCursor(nil); Panel:RequestRefresh() end)
        s:HookScript("OnReceiveDrag", function() Panel:RequestRefresh() end)
        s:HookScript("OnMouseUp", function(selfBtn, mouseBtn)
          restoreNativeSlotClicks(selfBtn)
          local rec = selfBtn.pbRec
          local over = type(selfBtn.IsMouseOver) ~= "function" or selfBtn:IsMouseOver()
          if selfBtn._pbAltMenuPending then
            selfBtn._pbAltMenuPending = nil
            if mouseBtn == "RightButton" and over and rec and not rec.empty and not ns.Compat.InCombat() then
              Panel:OpenItemMenu(rec, selfBtn)
            end
            return
          end
          if selfBtn._pbAltTransferPending then
            selfBtn._pbAltTransferPending = nil
            if mouseBtn == "LeftButton" and over and rec and not rec.empty and not ns.Compat.InCombat() then
              ns.Engine:ContextTransfer(rec.bag, rec.slot)
              Panel:RequestRefresh()
            end
            return
          end
          if selfBtn._pbMailAttachPending then
            selfBtn._pbMailAttachPending = nil
            if mouseBtn == "RightButton" and over and rec and not rec.empty and not ns.Compat.InCombat()
                and isPadMailSendActive()
                and type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.AttachBagSlot) == "function" then
              pcall(_G.PadMailAPI.AttachBagSlot, rec.bag, rec.slot)
              Panel:RequestRefresh()
            end
            return
          end
          if mouseBtn == "MiddleButton" and over and rec and not rec.empty and not ns.Compat.InCombat() then
            Panel:OpenItemMenu(rec, selfBtn)
          end
        end)
        s:HookScript("OnHide", function(selfBtn)
          selfBtn._pbAltMenuPending = nil
          selfBtn._pbAltTransferPending = nil
          selfBtn._pbMailAttachPending = nil
          restoreNativeSlotClicks(selfBtn)
        end)
        s:HookScript("OnClick", function(selfBtn)
          if selfBtn.pbBag == nil or selfBtn.pbSlot == nil then return end
          Panel:RequestRefresh()
        end)
      end
    else
      s:SetScript("OnDragStart", function(selfBtn)
        if not ns.Compat.InCombat() and selfBtn.pbBag ~= nil and selfBtn.pbSlot ~= nil and selfBtn.pbHasItem then
          ns.Compat.PickupBagItem(selfBtn.pbBag, selfBtn.pbSlot)
          Panel:SetActionCursor(nil)
          Panel:RequestRefresh()
        end
      end)
      s:SetScript("OnReceiveDrag", function(selfBtn)
        if not ns.Compat.InCombat() and selfBtn.pbBag ~= nil and selfBtn.pbSlot ~= nil then
          ns.Compat.PickupBagItem(selfBtn.pbBag, selfBtn.pbSlot)
          Panel:SetActionCursor(nil)
          Panel:RequestRefresh()
        end
      end)
      s:SetScript("OnClick", function(selfBtn, mouseBtn)
        if selfBtn.pbBag == nil or selfBtn.pbSlot == nil then return end
        local rec = selfBtn.pbRec
        local altHeld = type(IsAltKeyDown) == "function" and IsAltKeyDown()
        if (mouseBtn == "MiddleButton" or (mouseBtn == "RightButton" and altHeld))
            and rec and not rec.empty and not ns.Compat.InCombat() then
          Panel:OpenItemMenu(rec, selfBtn)
          return
        end
        if mouseBtn == "LeftButton" then
          if rec and not rec.empty and not ns.Compat.IsGamepadMode() and type(IsControlKeyDown) == "function" and IsControlKeyDown() and rec.link and type(DressUpItemLink) == "function" then
            pcall(DressUpItemLink, rec.link)
            return
          end
          if rec and not rec.empty and not ns.Compat.IsGamepadMode() and type(IsShiftKeyDown) == "function" and IsShiftKeyDown() and rec.link then
            local box = type(ChatEdit_GetActiveWindow) == "function" and ChatEdit_GetActiveWindow() or nil
            if box and type(box.Insert) == "function" then
              pcall(box.Insert, box, rec.link)
              return
            elseif type(ChatEdit_InsertLink) == "function" and pcall(ChatEdit_InsertLink, rec.link) then
              return
            end
          end
          if rec and not rec.empty and altHeld and not ns.Compat.InCombat() then
            if ns.Engine:ContextTransfer(rec.bag, rec.slot) then
              Panel:RequestRefresh()
              return
            end
          end
          if not ns.Compat.InCombat() then
            ns.Compat.PickupBagItem(selfBtn.pbBag, selfBtn.pbSlot)
            ns.Compat.PlaySound("click")
            Panel:RequestRefresh()
          end
        elseif mouseBtn == "RightButton" and rec and not rec.empty and not ns.Compat.InCombat() then
          local ctx = ns.Compat.GetInteractionContext()
          if ctx == "bank" or ctx == "merchant" or ctx == "trade" or (ctx == "mail" and isMailSendActive()) then
            ns.Engine:ContextTransfer(rec.bag, rec.slot)
            Panel:RequestRefresh()
          end
        end
      end)
    end

    s.pbOnPadActivate = function(selfBtn)
      if ns.Compat.InCombat() or selfBtn.pbBag == nil or selfBtn.pbSlot == nil then return end
      ns.Compat.PickupBagItem(selfBtn.pbBag, selfBtn.pbSlot)
      ns.Compat.PlaySound("click")
      Panel:RequestRefresh()
    end

    s:SetScript("OnEnter", onSlotEnter)
    s.UpdateTooltip = onSlotEnter
    s:SetScript("OnLeave", onSlotLeave)
    if type(s.HookScript) == "function" then
      s:HookScript("OnMouseDown", function(selfBtn, mouseBtn)
        if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
        if selfBtn.pbNativeContainer and not ns.Compat.InCombat() then
          local rec = selfBtn.pbRec
          local altHeld = type(IsAltKeyDown) == "function" and IsAltKeyDown()
          if altHeld and rec and not rec.empty then
            if mouseBtn == "RightButton" then
              -- Suppress Blizzard's RightButton OnClick so Alt+Right-Click opens Item Menu without UseContainerItem!
              selfBtn._pbAltMenuPending = true
              selfBtn._pbRestoreClicks = true
              pcall(selfBtn.RegisterForClicks, selfBtn, "LeftButtonUp")
              return
            elseif mouseBtn == "LeftButton" then
              local ctx = ns.Compat.GetInteractionContext()
              if ctx == "merchant" or ctx == "bank" or ctx == "trade" or (ctx == "mail" and isMailSendActive()) then
                -- Suppress Blizzard's LeftButton OnClick so Alt+Left-Click transfers cleanly without cursor swap.
                selfBtn._pbAltTransferPending = true
                selfBtn._pbRestoreClicks = true
                pcall(selfBtn.RegisterForClicks, selfBtn, "RightButtonUp")
                return
              end
            end
          elseif not altHeld and mouseBtn == "RightButton" and rec and not rec.empty
              and isPadMailSendActive()
              and type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.AttachBagSlot) == "function" then
            -- Suppress Blizzard's RightButton OnClick so right-clicking a bag item while PadMail's
            -- Send tab is open ALWAYS attaches directly without UseContainerItem trying to equip/use it!
            if type(_G.PadMailAPI.SyncSendFrame) == "function" then
              pcall(_G.PadMailAPI.SyncSendFrame)
            end
            selfBtn._pbMailAttachPending = true
            selfBtn._pbRestoreClicks = true
            pcall(selfBtn.RegisterForClicks, selfBtn, "LeftButtonUp")
            return
          end
        end
        if mouseBtn == "RightButton" and not ns.Compat.InCombat()
            and isPadMailSendActive()
            and type(_G.PadMailAPI.SyncSendFrame) == "function" then
          pcall(_G.PadMailAPI.SyncSendFrame)
        end
      end)
    end
    s.pbHover = attachSlotHover(s, s.pbSkin)

    ui.bagSlotMap[bagID] = ui.bagSlotMap[bagID] or {}
    ui.bagSlotMap[bagID][slotIdx] = s
    ui.allSlots[#ui.allSlots + 1] = s
    return s
  end

  local function getBagSlot(bagID, slotIdx)
    bagID = tonumber(bagID) or 0
    slotIdx = tonumber(slotIdx) or 1
    local map = ui.bagSlotMap[bagID]
    if map and map[slotIdx] then return map[slotIdx] end
    if ns.Compat.InCombat() then return nil end
    return createBagSlot(bagID, slotIdx)
  end
  ui.getBagSlot = getBagSlot

  -- Preallocate permanent buttons for all player bags out of combat (Classic, Forever & Retail!)
  local PREALLOC = { { -2, 32 }, { 0, 32 }, { 1, 36 }, { 2, 36 }, { 3, 36 }, { 4, 36 }, { 5, 36 } }
  for _, spec in ipairs(PREALLOC) do
    for slotIdx = 1, spec[2] do
      createBagSlot(spec[1], slotIdx)
    end
  end

  -- BOTTOM COMPACT FOOTER (46px): Slim Inspector Strip (left) | Mini Bag Filter Icons (right, ZERO pager!)
  local footer = CreateFrame("Frame", nil, heroPane)
  footer:SetHeight(46)
  footer:SetPoint("BOTTOMLEFT", heroPane, "BOTTOMLEFT", 0, 0)
  footer:SetPoint("BOTTOMRIGHT", heroPane, "BOTTOMRIGHT", 0, 0)
  ui.footer = footer

  ui.bagBtns = {}
  for i = 1, 7 do
    local okB, b = pcall(CreateFrame, "Button", nil, footer, "BackdropTemplate")
    if not okB or type(b) ~= "table" then b = CreateFrame("Button", nil, footer) end
    b:SetSize(34, 44)
    if type(b.SetBackdrop) == "function" then
      b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
      b:SetBackdropColor(unpack(COLOR.rowBg))
      b:SetBackdropBorderColor(unpack(COLOR.rowBd))
      if ns.Compat and ns.Compat.RegisterThemedBackdrop then
        ns.Compat.RegisterThemedBackdrop(b, "rowBg", "rowBd", { bgField = "pbBaseBg", bdField = "pbBaseBd" })
      end
    end
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(22, 22)
    b.icon:SetPoint("TOP", 0, -4)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.free = setShadow(ns.Fonts:String(b, "OVERLAY", "DisableSmall"))
    b.free:SetPoint("BOTTOM", 0, 3)
    b.free:SetTextColor(unpack(COLOR.cream))
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(selfBtn)
      if selfBtn.pbInvSlotID and not ns.Compat.InCombat() and type(PickupBagFromSlot) == "function" then
        pcall(PickupBagFromSlot, selfBtn.pbInvSlotID)
        Panel:RequestRefresh()
      end
    end)
    b:SetScript("OnReceiveDrag", function(selfBtn)
      if selfBtn.pbInvSlotID and not ns.Compat.InCombat() and type(PickupInventoryItem) == "function" then
        pcall(PickupInventoryItem, selfBtn.pbInvSlotID)
        ns.Compat.PlaySound("click")
        Panel:RequestRefresh()
      end
    end)
    b:SetScript("OnClick", function(selfBtn)
      if selfBtn.pbBagID == nil then return end
      if type(CursorHasItem) == "function" and CursorHasItem() and selfBtn.pbInvSlotID and not ns.Compat.InCombat() then
        if type(PickupInventoryItem) == "function" then pcall(PickupInventoryItem, selfBtn.pbInvSlotID) end
        ns.Compat.PlaySound("click")
        Panel:RequestRefresh()
        return
      end
      if Panel.filterBagID == selfBtn.pbBagID then
        Panel.filterBagID = nil
      else
        Panel.filterBagID = selfBtn.pbBagID
      end
      ns.Compat.PlaySound("click")
      if ns.Compat.InCombat() then Panel._pendingCombatRefresh = true end
      Panel:Refresh()
    end)
    b:SetScript("OnEnter", function(selfBtn)
      if selfBtn.pbMeta then
        local tip = string.format("%s (%d / %d %s)", selfBtn.pbMeta.name, selfBtn.pbMeta.free, selfBtn.pbMeta.slots, ns.L("lblFree"))
        Panel.hoverTip = tip
        Panel:UpdateTrayText()
        if GameTooltip and not ns.Compat.IsGamepadMode() then
          GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
          GameTooltip:SetText(selfBtn.pbMeta.name, 1, 0.85, 0.30)
          GameTooltip:AddLine(string.format("%d / %d %s", selfBtn.pbMeta.free, selfBtn.pbMeta.slots, ns.L("lblFree")), 0.90, 0.88, 0.80)
          GameTooltip:Show()
        end
      end
    end)
    b:SetScript("OnLeave", function()
      Panel.hoverTip = nil
      Panel:UpdateTrayText()
      if GameTooltip then GameTooltip:Hide() end
    end)
    b:HookScript("OnMouseDown", function()
      if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
    end)
    b.pbHover = attachSlotHover(b)
    b:Hide()
    ui.bagBtns[i] = b
  end

  -- Slim 2-line Selected Item Inspector Strip
  local okI, ins = pcall(CreateFrame, "Frame", nil, footer, "BackdropTemplate")
  if not okI or type(ins) ~= "table" then ins = CreateFrame("Frame", nil, footer) end
  ins:SetHeight(46)
  ins:SetPoint("BOTTOMLEFT", footer, "BOTTOMLEFT", 0, 0)
  ins:SetPoint("BOTTOMRIGHT", footer, "BOTTOMRIGHT", 0, 0)
  if type(ins.SetBackdrop) == "function" then
    ins:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    ins:SetBackdropColor(unpack(COLOR.insetBg))
    ins:SetBackdropBorderColor(unpack(COLOR.insetBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(ins, "insetBg", "insetBd")
    end
  end
  ins.slot = makeSlotFrame(ins, 34)
  ins.slot:SetPoint("LEFT", 6, 0)

  ins.price = setShadow(ns.Fonts:String(ins, "OVERLAY", "HighlightSmall"))
  ins.price:SetPoint("TOPRIGHT", -7, -6)
  ins.price:SetJustifyH("RIGHT")

  ins.loc = setShadow(ns.Fonts:String(ins, "OVERLAY", "DisableSmall"))
  ins.loc:SetPoint("BOTTOMRIGHT", -7, 6)
  ins.loc:SetJustifyH("RIGHT")
  ins.loc:SetTextColor(unpack(COLOR.muted))

  ins.name = setShadow(ns.Fonts:String(ins, "OVERLAY", "NormalSmall"))
  ins.name:SetPoint("TOPLEFT", ins.slot, "TOPRIGHT", 7, -1)
  ins.name:SetPoint("RIGHT", ins.price, "LEFT", -6, 0)
  ins.name:SetJustifyH("LEFT")
  ins.name:SetMaxLines(1)
  ins.name:SetWordWrap(false)

  ins.meta = setShadow(ns.Fonts:String(ins, "OVERLAY", "HighlightSmall"))
  ins.meta:SetPoint("BOTTOMLEFT", ins.slot, "BOTTOMRIGHT", 7, 1)
  ins.meta:SetPoint("RIGHT", ins.loc, "LEFT", -6, 0)
  ins.meta:SetJustifyH("LEFT")
  ins.meta:SetMaxLines(1)
  ins.meta:SetWordWrap(false)
  ins.meta:SetTextColor(unpack(COLOR.cream))
  local insFlash = ins:CreateTexture(nil, "OVERLAY")
  insFlash:SetAllPoints(ins)
  insFlash:SetColorTexture(1.0, 0.88, 0.40, 1.0)
  if type(insFlash.SetBlendMode) == "function" then pcall(insFlash.SetBlendMode, insFlash, "ADD") end
  insFlash:Hide()
  ins.flash = insFlash
  ui.inspector = ins
end

local function formatRealmResultSub(it)
  local function srcTag(src)
    local hex = (ns.Compat.SOURCE_HEX and ns.Compat.SOURCE_HEX[src]) or "ffdc28"
    local lbl = src == "bank" and ns.L("srcBank") or (src == "mail" and ns.L("srcMail") or ns.L("srcBag"))
    return "|cff" .. hex .. lbl .. "|r"
  end
  if it.unified and type(it.holders) == "table" and #it.holders > 1 then
    local tags = {}
    if it.sources then
      if (it.sources.bag or 0) > 0 then tags[#tags + 1] = srcTag("bag") end
      if (it.sources.bank or 0) > 0 then tags[#tags + 1] = srcTag("bank") end
      if (it.sources.mail or 0) > 0 then tags[#tags + 1] = srcTag("mail") end
    end
    local seen, owners = {}, {}
    for _, h in ipairs(it.holders) do
      if not seen[h.owner] then
        seen[h.owner] = true
        owners[#owners + 1] = h.owner
      end
    end
    local who
    if #owners == 1 then
      local h1 = it.holders[1]
      local hex = h1.isWarband and "6bc8ff" or ns.Compat.ClassColorHex(h1.class)
      who = "|cff" .. hex .. owners[1] .. "|r"
    else
      who = ns.L("lblCharsCount", #owners)
    end
    return who .. " · " .. table.concat(tags, "/")
  end
  local ownerHex = it.isWarband and "6bc8ff" or ns.Compat.ClassColorHex(it.class)
  local src = it.source or "bag"
  return string.format("|cff%s%s|r · %s", ownerHex, tostring(it.owner or "?"), srcTag(src))
end

local function layoutFilterChecks(bar, checks, maxW)
  if not bar or not checks then return 0 end
  local x, y, rows = 0, 0, 1
  local rowH = 19
  local gapX = 6
  local shownAny = false
  for _, chk in ipairs(checks) do
    if chk and chk:IsShown() then
      shownAny = true
      local w = posDim(chk:GetWidth(), 60)
      if x > 0 and (x + w) > maxW then
        x = 0
        y = y + rowH
        rows = rows + 1
      end
      chk:ClearAllPoints()
      chk:SetPoint("TOPLEFT", bar, "TOPLEFT", x, -y)
      x = x + w + gapX
    end
  end
  local h = shownAny and (rows * rowH) or 0
  bar:SetHeight(math.max(1, h))
  bar:SetShown(shownAny)
  return h
end

local function makeRealmSlotButton(parent, size)
  local okS, s = pcall(CreateFrame, "Button", nil, parent, "BackdropTemplate")
  if not okS or type(s) ~= "table" then s = CreateFrame("Button", nil, parent) end
  s:SetSize(size, size)
  if type(s.SetBackdrop) == "function" then
    s:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 2 })
    s:SetBackdropColor(unpack(COLOR.slotBg))
    s:SetBackdropBorderColor(unpack(COLOR.slotBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(s, "slotBg", "slotBd", { onlyBg = true })
    end
  end
  s.icon = s:CreateTexture(nil, "ARTWORK")
  s.icon:SetPoint("TOPLEFT", 2, -2)
  s.icon:SetPoint("BOTTOMRIGHT", -2, 2)
  s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  s.count = setShadow(ns.Fonts:String(s, "OVERLAY", "Number"))
  s.count:SetPoint("BOTTOMRIGHT", -3, 2)
  s.lvlBadge = setShadow(ns.Fonts:String(s, "OVERLAY", "DisableSmall"))
  s.lvlBadge:SetPoint("BOTTOMRIGHT", -2, 2)
  ns.Compat.AttachSourceBadges(s)
  if ns.Requests and ns.Requests.AttachBadge then ns.Requests:AttachBadge(s, "realm") end
  if type(s.RegisterForClicks) == "function" then s:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
  s:SetScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  s:SetScript("OnClick", function(selfBtn, mouseBtn)
    if mouseBtn == "RightButton" or (ns.Compat.IsGamepadMode() and mouseBtn == "LeftButton") then
      if selfBtn.pbEntry and Panel.reqUI then
        Panel:CloseItemMenu()
        Panel.reqUI:OpenRealmItemMenu(selfBtn.pbEntry, selfBtn)
        ns.Compat.PlaySound("click")
      end
      return
    end
    if selfBtn.pbLink and IsShiftKeyDown() and not ns.Compat.IsGamepadMode() and type(ChatEdit_InsertLink) == "function" then
      pcall(ChatEdit_InsertLink, selfBtn.pbLink)
    end
  end)
  s:SetScript("OnEnter", function(selfBtn)
    if GameTooltip and (selfBtn.pbLink or selfBtn.pbEntry) then
      GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
      if selfBtn.pbLink then
        pcall(GameTooltip.SetHyperlink, GameTooltip, selfBtn.pbLink)
      elseif selfBtn.pbEntry and selfBtn.pbEntry.name then
        GameTooltip:SetText(selfBtn.pbEntry.name, 1, 1, 1)
      end
      ns.Compat.AddSourceTooltipLines(GameTooltip, selfBtn.pbEntry)
      GameTooltip:Show()
    end
  end)
  s:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  s.pbHover = attachSlotHover(s)
  return s
end

local function populateRealmSlots(slots, list, startIdx, perPage, showBagBadge, showUsableHints)
  for i = 1, #slots do
    local s = slots[i]
    local it = (i <= perPage) and list[startIdx + i] or nil
    if it then
      s.pbLink = it.link
      s.pbEntry = it
      s.icon:SetTexture(it.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      s.icon:Show()
      local cnt = tonumber(it.count) or 1
      s.count:SetText(cnt > 1 and tostring(cnt) or "")
      if showUsableHints then
        local canNow = (it._canEquipNow ~= false)
        local reqLvl = tonumber(it._effReqLevel) or tonumber(it._reqLevel) or 0
        s.icon:SetAlpha(canNow and 1.0 or 0.68)
        if s.lvlBadge then
          if cnt <= 1 and reqLvl > 1 then
            s.lvlBadge:SetText((canNow and "|cff6ef282L" or "|cffff944dL") .. tostring(reqLvl) .. "|r")
          else
            s.lvlBadge:SetText("")
          end
        end
      else
        s.icon:SetAlpha(1.0)
        if s.lvlBadge then s.lvlBadge:SetText("") end
      end
      if type(s.SetBackdropBorderColor) == "function" then
        s:SetBackdropBorderColor(qualityBorder(it.quality))
      end
      ns.Compat.ApplySourceBadges(s, it, showBagBadge)
      if ns.Requests and ns.Requests.UpdateBadge then
        ns.Requests:UpdateBadge(s, it.id, it.name, "realm", false, it.link)
      end
      s:Show()
    else
      s.pbLink = nil
      s.pbEntry = nil
      s.icon:SetAlpha(1.0)
      if s.lvlBadge then s.lvlBadge:SetText("") end
      ns.Compat.ApplySourceBadges(s, nil)
      if ns.Requests and ns.Requests.UpdateBadge then
        ns.Requests:UpdateBadge(s, nil)
      end
      s:Hide()
    end
  end
end

local function buildAltsPanes(leftPane, rightPane)
  local ui = {}
  Panel.altsUI = ui

  -- LEFT: Realm Characters List (swaps with inline Cached Alt Bag / Cross-Source Browser)
  local charListBox = CreateFrame("Frame", nil, leftPane)
  charListBox:SetAllPoints(leftPane)
  charListBox:EnableMouseWheel(true)
  charListBox:SetScript("OnMouseWheel", function(_, delta)
    Panel.charListPage = math.max(1, (Panel.charListPage or 1) + ((delta or 0) > 0 and -1 or 1))
    Panel:Refresh()
  end)
  ui.charListBox = charListBox

  charListBox.head = makeSection(charListBox, ns.L("secRealmChars"))
  charListBox.head:SetPoint("TOPLEFT", 0, 0)
  charListBox.head:SetPoint("TOPRIGHT", 0, 0)

  charListBox.rows = {}
  for i = 1, ALTS_PER_PAGE do
    local r = makeSolidRow(charListBox, 44, 30, "Interface\\Icons\\INV_Misc_Bag_08", nil, function(selfBtn)
      if selfBtn.pbCharData then
        Panel.selectedAlt = selfBtn.pbCharData
        Panel.altUnifyChars = (selfBtn.pbCharData.isUnified == true)
        Panel.altPageNum = 1
        Panel.altSearch = ""
        if ui.altSearchEdit then ui.altSearchEdit:SetText("") end
        ns.Compat.PlaySound("click")
        ns.Gamepad:ClearSelection()
        Panel:LayoutPanes()
        Panel:Refresh()
        Panel:SelectInitialNode()
      end
    end)
    r:SetPoint("TOPLEFT", charListBox.head, "BOTTOMLEFT", 0, -(4 + (i - 1) * 48))
    r:SetPoint("TOPRIGHT", charListBox.head, "BOTTOMRIGHT", 0, -(4 + (i - 1) * 48))
    charListBox.rows[i] = r
  end

  local cpager = CreateFrame("Frame", nil, charListBox)
  cpager:SetHeight(24)
  cpager:SetPoint("BOTTOMLEFT", 0, 0)
  cpager:SetPoint("BOTTOMRIGHT", 0, 0)
  cpager.prevBtn = makeWoWButton(cpager, 76, 22, ns.L("btnPrev"), function()
    Panel.charListPage = math.max(1, (Panel.charListPage or 1) - 1)
    Panel:Refresh()
  end)
  cpager.prevBtn:SetPoint("LEFT", 0, 0)
  cpager.nextBtn = makeWoWButton(cpager, 76, 22, ns.L("btnNext"), function()
    Panel.charListPage = (Panel.charListPage or 1) + 1
    Panel:Refresh()
  end)
  cpager.nextBtn:SetPoint("RIGHT", 0, 0)
  cpager.label = ns.Fonts:Ink(cpager, "OVERLAY", "NormalSmall")
  cpager.label:SetPoint("CENTER", cpager, "CENTER", 0, 0)
  cpager:Hide()
  charListBox.pager = cpager

  -- Inline Alt Cached Bag / Cross-Source Viewer
  local altView = CreateFrame("Frame", nil, leftPane)
  altView:SetAllPoints(leftPane)
  altView:EnableMouseWheel(true)
  altView:SetScript("OnMouseWheel", function(_, delta)
    Panel.altPageNum = math.max(1, (Panel.altPageNum or 1) + ((delta or 0) > 0 and -1 or 1))
    Panel:Refresh()
  end)
  altView:Hide()
  ui.altView = altView

  altView.backBtn = makeWoWButton(altView, 92, 22, ns.L("btnBack"), function()
    Panel:ExitAltView()
  end)
  altView.backBtn:SetPoint("TOPLEFT", 0, 0)

  local sBox, sEdit = makeSearchBox(altView, ns.L("searchPlaceholder"), function(txt)
    Panel.altSearch = txt
    Panel.altPageNum = 1
    Panel:Refresh()
  end)
  sBox:SetHeight(22)
  sBox:SetPoint("TOPLEFT", altView.backBtn, "TOPRIGHT", 6, 0)
  sBox:SetPoint("TOPRIGHT", altView, "TOPRIGHT", 0, 0)
  ui.altSearchBox = sBox
  ui.altSearchEdit = sEdit

  local altFilterBar = CreateFrame("Frame", nil, altView)
  altFilterBar:SetPoint("TOPLEFT", altView, "TOPLEFT", 0, -25)
  altFilterBar:SetPoint("TOPRIGHT", altView, "TOPRIGHT", 0, -25)
  altFilterBar:SetHeight(19)
  altView.filterBar = altFilterBar

  altView.chkBanks = ns.Compat.CreateMiniCheck(altFilterBar, ns.L("chkSearchBanks"), function(on)
    Panel.altIncBanks = on
    Panel.altPageNum = 1
    Panel:Refresh()
  end, "bank")
  altView.chkMail = ns.Compat.CreateMiniCheck(altFilterBar, ns.L("chkSearchMail"), function(on)
    Panel.altIncMail = on
    Panel.altPageNum = 1
    Panel:Refresh()
  end, "mail")
  altView.chkUsableGear = ns.Compat.CreateMiniCheck(altFilterBar, ns.L("chkUsableGear"), function(on)
    Panel.altUsableGear = on
    Panel.altPageNum = 1
    Panel:Refresh()
  end)
  altView.chkMyLevel = ns.Compat.CreateMiniCheck(altFilterBar, ns.L("chkMyLevel"), function(on)
    Panel.altOnlyMyLevel = on
    Panel.altPageNum = 1
    Panel:Refresh()
  end)
  altView.filterChecks = { altView.chkBanks, altView.chkMail, altView.chkUsableGear, altView.chkMyLevel }

  altView.sourceLegend = ns.Compat.CreateSourceLegend(altFilterBar)
  altView.sourceLegend:SetPoint("TOPRIGHT", altFilterBar, "TOPRIGHT", 0, -1)
  altView.sourceLegend:Hide()

  altView.title = ns.Fonts:Ink(altView, "OVERLAY", "NormalSmall")
  altView.title:SetPoint("TOPLEFT", altFilterBar, "BOTTOMLEFT", 2, -2)
  altView.title:SetPoint("TOPRIGHT", altFilterBar, "BOTTOMRIGHT", -2, -2)
  altView.title:SetJustifyH("LEFT")
  altView.title:SetMaxLines(1)
  altView.title:SetWordWrap(false)

  altView.slots = {}
  for i = 1, 120 do -- dynamic responsive cached slots grid (full-width when no currencies!)
    altView.slots[i] = makeRealmSlotButton(altView, 44)
  end

  local apager = CreateFrame("Frame", nil, altView)
  apager:SetHeight(24)
  apager:SetPoint("BOTTOMLEFT", 0, 0)
  apager:SetPoint("BOTTOMRIGHT", 0, 0)
  apager.prevBtn = makeWoWButton(apager, 76, 22, ns.L("btnPrev"), function()
    Panel.altPageNum = math.max(1, (Panel.altPageNum or 1) - 1)
    Panel:Refresh()
  end)
  apager.prevBtn:SetPoint("LEFT", 0, 0)
  apager.nextBtn = makeWoWButton(apager, 76, 22, ns.L("btnNext"), function()
    Panel.altPageNum = (Panel.altPageNum or 1) + 1
    Panel:Refresh()
  end)
  apager.nextBtn:SetPoint("RIGHT", 0, 0)
  apager.label = ns.Fonts:Ink(apager, "OVERLAY", "NormalSmall")
  apager.label:SetPoint("CENTER", 0, 0)
  altView.pager = apager

  -- RIGHT: Currencies List
  rightPane:EnableMouseWheel(true)
  rightPane:SetScript("OnMouseWheel", function(_, delta)
    Panel.currPageNum = math.max(1, (Panel.currPageNum or 1) + ((delta or 0) > 0 and -1 or 1))
    Panel:Refresh()
  end)
  rightPane.head = makeSection(rightPane, ns.L("secCurrencies"))
  rightPane.head:SetPoint("TOPLEFT", 0, 0)
  rightPane.head:SetPoint("TOPRIGHT", 0, 0)

  rightPane.rows = {}
  for i = 1, CURR_PER_PAGE do
    local okR, r = pcall(CreateFrame, "Frame", nil, rightPane, "BackdropTemplate")
    if not okR or type(r) ~= "table" then r = CreateFrame("Frame", nil, rightPane) end
    r:SetHeight(34)
    r:SetPoint("TOPLEFT", rightPane.head, "BOTTOMLEFT", 0, -(4 + (i - 1) * 38))
    r:SetPoint("TOPRIGHT", rightPane.head, "BOTTOMRIGHT", 0, -(4 + (i - 1) * 38))
    if type(r.SetBackdrop) == "function" then
      r:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
      r:SetBackdropColor(unpack(COLOR.rowBg))
      r:SetBackdropBorderColor(unpack(COLOR.rowBd))
      if ns.Compat and ns.Compat.RegisterThemedBackdrop then
        ns.Compat.RegisterThemedBackdrop(r, "rowBg", "rowBd")
      end
    end
    r.ico = r:CreateTexture(nil, "ARTWORK")
    r.ico:SetSize(22, 22)
    r.ico:SetPoint("LEFT", 6, 0)
    r.ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.val = setShadow(ns.Fonts:String(r, "OVERLAY", "NormalSmall"))
    r.val:SetPoint("RIGHT", -8, 0)
    r.val:SetTextColor(unpack(COLOR.gold))
    r.name = setShadow(ns.Fonts:String(r, "OVERLAY", "HighlightSmall"))
    r.name:SetPoint("LEFT", r.ico, "RIGHT", 7, 0)
    r.name:SetPoint("RIGHT", r.val, "LEFT", -6, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetMaxLines(1)
    r.name:SetWordWrap(false)
    r.name:SetTextColor(unpack(COLOR.cream))
    rightPane.rows[i] = r
  end

  rightPane.emptyText = ns.Fonts:Ink(rightPane, "OVERLAY", "HighlightSmall")
  rightPane.emptyText:SetPoint("TOPLEFT", rightPane.head, "BOTTOMLEFT", 4, -14)
  rightPane.emptyText:SetPoint("TOPRIGHT", rightPane.head, "BOTTOMRIGHT", -4, -14)
  rightPane.emptyText:SetWordWrap(true)
  rightPane.emptyText:Hide()

  local cpager = CreateFrame("Frame", nil, rightPane)
  cpager:SetHeight(24)
  cpager:SetPoint("BOTTOMLEFT", 0, 0)
  cpager:SetPoint("BOTTOMRIGHT", 0, 0)
  cpager.prevBtn = ns.Compat.CreateArrowButton(cpager, "left", 24, function()
    Panel.currPageNum = math.max(1, (Panel.currPageNum or 1) - 1)
    Panel:Refresh()
  end)
  cpager.prevBtn:SetPoint("LEFT", 2, 0)
  cpager.prevBtn:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  cpager.nextBtn = ns.Compat.CreateArrowButton(cpager, "right", 24, function()
    Panel.currPageNum = (Panel.currPageNum or 1) + 1
    Panel:Refresh()
  end)
  cpager.nextBtn:SetPoint("RIGHT", -2, 0)
  cpager.nextBtn:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  cpager.label = ns.Fonts:Ink(cpager, "OVERLAY", "NormalSmall")
  cpager.label:SetPoint("CENTER", 0, 0)
  rightPane.pager = cpager
end

local function buildSearchPanes(leftPane, rightPane)
  local ui = {}
  Panel.searchUI = ui

  -- LEFT: Cross-Source Realm Item Grid (Bags + Banks + Incoming Mail, Unified or Per-Character)
  leftPane:EnableMouseWheel(true)
  leftPane:SetScript("OnMouseWheel", function(_, delta)
    Panel.searchGridPage = math.max(1, (Panel.searchGridPage or 1) + ((delta or 0) > 0 and -1 or 1))
    Panel:Refresh()
  end)

  ui.head = makeSection(leftPane, ns.L("secRealmItems"))
  ui.head:SetPoint("TOPLEFT", 0, 0)
  ui.head:SetPoint("TOPRIGHT", 0, 0)

  ui.sourceLegend = ns.Compat.CreateSourceLegend(ui.head)
  ui.sourceLegend:SetPoint("RIGHT", ui.head, "RIGHT", 0, 2)
  ui.sourceLegend:Hide()

  local sBox, sEdit = makeSearchBox(leftPane, ns.L("globalSearchPh"), function(txt)
    Panel.searchQuery = txt
    Panel.searchGridPage = 1
    Panel.searchListPage = 1
    Panel:Refresh()
  end)
  sBox:SetHeight(22)
  sBox:SetPoint("TOPLEFT", ui.head, "BOTTOMLEFT", 0, -4)
  sBox:SetPoint("TOPRIGHT", ui.head, "BOTTOMRIGHT", 0, -4)
  ui.searchBox = sBox
  ui.searchEdit = sEdit

  local fBar = CreateFrame("Frame", nil, leftPane)
  fBar:SetPoint("TOPLEFT", sBox, "BOTTOMLEFT", 0, -4)
  fBar:SetPoint("TOPRIGHT", sBox, "BOTTOMRIGHT", 0, -4)
  fBar:SetHeight(19)
  ui.filterBar = fBar

  ui.chkUnify = ns.Compat.CreateMiniCheck(fBar, ns.L("chkUnifyChars"), function(on)
    Panel.searchUnifyChars = on
    Panel.searchGridPage = 1
    Panel.searchListPage = 1
    Panel:Refresh()
  end)
  ui.chkBags = ns.Compat.CreateMiniCheck(fBar, ns.L("chkSearchBags"), function(on)
    Panel.searchIncBags = on
    Panel.searchGridPage = 1
    Panel.searchListPage = 1
    Panel:Refresh()
  end, "bag")
  ui.chkBanks = ns.Compat.CreateMiniCheck(fBar, ns.L("chkSearchBanks"), function(on)
    Panel.searchIncBanks = on
    Panel.searchGridPage = 1
    Panel.searchListPage = 1
    Panel:Refresh()
  end, "bank")
  ui.chkMail = ns.Compat.CreateMiniCheck(fBar, ns.L("chkSearchMail"), function(on)
    Panel.searchIncMail = on
    Panel.searchGridPage = 1
    Panel.searchListPage = 1
    Panel:Refresh()
  end, "mail")
  ui.chkUsableGear = ns.Compat.CreateMiniCheck(fBar, ns.L("chkUsableGear"), function(on)
    Panel.searchUsableGear = on
    Panel.searchGridPage = 1
    Panel.searchListPage = 1
    Panel:Refresh()
  end)
  ui.chkMyLevel = ns.Compat.CreateMiniCheck(fBar, ns.L("chkMyLevel"), function(on)
    Panel.searchOnlyMyLevel = on
    Panel.searchGridPage = 1
    Panel.searchListPage = 1
    Panel:Refresh()
  end)
  ui.filterChecks = { ui.chkUnify, ui.chkBags, ui.chkBanks, ui.chkMail, ui.chkUsableGear, ui.chkMyLevel }

  ui.slots = {}
  for i = 1, 64 do
    ui.slots[i] = makeRealmSlotButton(leftPane, 40)
  end

  local gpager = CreateFrame("Frame", nil, leftPane)
  gpager:SetHeight(24)
  gpager:SetPoint("BOTTOMLEFT", 0, 0)
  gpager:SetPoint("BOTTOMRIGHT", 0, 0)
  gpager.prevBtn = makeWoWButton(gpager, 76, 22, ns.L("btnPrev"), function()
    Panel.searchGridPage = math.max(1, (Panel.searchGridPage or 1) - 1)
    Panel:Refresh()
  end)
  gpager.prevBtn:SetPoint("LEFT", 0, 0)
  gpager.nextBtn = makeWoWButton(gpager, 76, 22, ns.L("btnNext"), function()
    Panel.searchGridPage = (Panel.searchGridPage or 1) + 1
    Panel:Refresh()
  end)
  gpager.nextBtn:SetPoint("RIGHT", 0, 0)
  gpager.label = ns.Fonts:Ink(gpager, "OVERLAY", "NormalSmall")
  gpager.label:SetPoint("CENTER", 0, 0)
  ui.pager = gpager

  -- RIGHT: Matching Results Breakdown List
  rightPane:EnableMouseWheel(true)
  rightPane:SetScript("OnMouseWheel", function(_, delta)
    Panel.searchListPage = math.max(1, (Panel.searchListPage or 1) + ((delta or 0) > 0 and -1 or 1))
    Panel:Refresh()
  end)
  rightPane.head = makeSection(rightPane, ns.L("secGlobalSearchAll"))
  rightPane.head:SetPoint("TOPLEFT", 0, 0)
  rightPane.head:SetPoint("TOPRIGHT", 0, 0)

  rightPane.rows = {}
  for i = 1, SEARCH_RESULTS_PER_PAGE do
    local r = makeSolidRow(rightPane, 38, 26, "Interface\\Icons\\INV_Misc_QuestionMark", nil, function(selfBtn, mouseBtn)
      if mouseBtn == "RightButton" or (ns.Compat.IsGamepadMode() and mouseBtn == "LeftButton") then
        if selfBtn.pbEntry and Panel.reqUI then
          Panel:CloseItemMenu()
          Panel.reqUI:OpenRealmItemMenu(selfBtn.pbEntry, selfBtn)
          ns.Compat.PlaySound("click")
        end
        return
      end
      if selfBtn.pbLink and IsShiftKeyDown() and not ns.Compat.IsGamepadMode() and type(ChatEdit_InsertLink) == "function" then
        pcall(ChatEdit_InsertLink, selfBtn.pbLink)
      end
    end)
    if type(r.RegisterForClicks) == "function" then r:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    ns.Compat.AttachSourceBadges(r.slot)
    if ns.Requests and ns.Requests.AttachBadge then ns.Requests:AttachBadge(r.slot, "mini") end
    r:SetPoint("TOPLEFT", rightPane.head, "BOTTOMLEFT", 0, -(6 + (i - 1) * 42))
    r:SetPoint("TOPRIGHT", rightPane.head, "BOTTOMRIGHT", 0, -(6 + (i - 1) * 42))
    r:HookScript("OnEnter", function(selfBtn)
      if GameTooltip and (selfBtn.pbLink or selfBtn.pbEntry) then
        GameTooltip:SetOwner(selfBtn, "ANCHOR_RIGHT")
        if selfBtn.pbLink then
          pcall(GameTooltip.SetHyperlink, GameTooltip, selfBtn.pbLink)
        elseif selfBtn.pbEntry and selfBtn.pbEntry.name then
          GameTooltip:SetText(selfBtn.pbEntry.name, 1, 1, 1)
        end
        ns.Compat.AddSourceTooltipLines(GameTooltip, selfBtn.pbEntry)
        GameTooltip:Show()
      end
    end)
    r:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    rightPane.rows[i] = r
  end

  rightPane.hintText = ns.Fonts:Ink(rightPane, "OVERLAY", "HighlightSmall")
  rightPane.hintText:SetPoint("TOPLEFT", rightPane.head, "BOTTOMLEFT", 4, -14)
  rightPane.hintText:SetPoint("TOPRIGHT", rightPane.head, "BOTTOMRIGHT", -4, -14)
  rightPane.hintText:SetWordWrap(true)

  local spager = CreateFrame("Frame", nil, rightPane)
  spager:SetHeight(24)
  spager:SetPoint("BOTTOMLEFT", 0, 0)
  spager:SetPoint("BOTTOMRIGHT", 0, 0)
  spager.prevBtn = ns.Compat.CreateArrowButton(spager, "left", 24, function()
    Panel.searchListPage = math.max(1, (Panel.searchListPage or 1) - 1)
    Panel:Refresh()
  end)
  spager.prevBtn:SetPoint("LEFT", 2, 0)
  spager.prevBtn:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  spager.nextBtn = ns.Compat.CreateArrowButton(spager, "right", 24, function()
    Panel.searchListPage = (Panel.searchListPage or 1) + 1
    Panel:Refresh()
  end)
  spager.nextBtn:SetPoint("RIGHT", -2, 0)
  spager.nextBtn:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
  end)
  spager.label = ns.Fonts:Ink(spager, "OVERLAY", "NormalSmall")
  spager.label:SetPoint("CENTER", 0, 0)
  rightPane.pager = spager
end

local function getMaxGridBounds(topBarH, footerH)
  local uiH = (type(UIParent) == "table" and type(UIParent.GetHeight) == "function" and tonumber(UIParent:GetHeight()))
    or (type(GetScreenHeight) == "function" and tonumber(GetScreenHeight())) or 768
  local scale = math.max(0.75, math.min(1.35, (tonumber(ns.db and ns.db.panelScale) or 100) / 100))
  local promptReserve = (ns.Compat and ns.Compat.ShouldShowGamepadHints and ns.Compat.ShouldShowGamepadHints()) and 52 or 16
  local maxWinH = math.max(460, math.floor((uiH - promptReserve) / scale))
  local maxGridH = math.min(520, math.max(260, maxWinH - (topBarH + footerH + 124)))
  return maxWinH, maxGridH
end

local function applyGridScrollVisual(self, val)
  local ui = self.bagsUI
  if not ui or not ui.gridScroll then return end
  local maxScroll = self._gridMaxScroll or 0
  local clamped = math.max(0, math.min(maxScroll, tonumber(val) or 0))
  ui.gridScroll:SetVerticalScroll(clamped)
  local track = ui.gridScrollTrack
  if track then
    if maxScroll > 0 then
      local viewH = math.max(1, self._gridViewH or posDim(ui.gridScroll:GetHeight(), 300))
      local contentH = math.max(viewH + 1, self._gridContentH or viewH)
      local trackH = math.max(24, posDim(track:GetHeight(), viewH) - 4)
      local thumbH = math.max(18, math.floor(trackH * (viewH / contentH) + 0.5))
      local travel = math.max(0, trackH - thumbH)
      local yOff = math.floor((clamped / maxScroll) * travel + 0.5)
      track.thumb:SetHeight(thumbH)
      track.thumb:ClearAllPoints()
      track.thumb:SetPoint("TOP", track, "TOP", 0, -yOff)
      track:Show()
    else
      track:Hide()
    end
  end
end

local function gridScrollStep(dt)
  local ui = Panel.bagsUI
  if not (ui and ui.gridScroll and Panel.frame and Panel.frame:IsShown() and Panel.activeTab == "bags") then
    Panel._gridScrollTarget = nil
    return false
  end
  local cur = ui.gridScroll:GetVerticalScroll() or 0
  local tgt = math.max(0, math.min(Panel._gridMaxScroll or 0, Panel._gridScrollTarget or 0))
  local nxt = ns.Anim:StepExp(cur, tgt, 22, dt)
  if math.abs(nxt - tgt) < 0.5 then
    applyGridScrollVisual(Panel, tgt)
    Panel._gridScrollTarget = nil
    return false
  end
  applyGridScrollVisual(Panel, nxt)
  return true
end

function Panel:SetGridScroll(offset, instant)
  local ui = self.bagsUI
  if not ui or not ui.gridScroll then return end
  local maxScroll = self._gridMaxScroll or 0
  local clamped = math.max(0, math.min(maxScroll, tonumber(offset) or 0))
  if instant or (not (ns.Anim and ns.Anim.IsEnabled and ns.Anim:IsEnabled())) or maxScroll <= 0 then
    if ns.Anim and ns.Anim.Unregister then ns.Anim:Unregister("gridScroll") end
    self._gridScrollTarget = nil
    applyGridScrollVisual(self, clamped)
    return
  end
  local cur = ui.gridScroll:GetVerticalScroll() or 0
  if math.abs(clamped - cur) < 0.5 then
    if ns.Anim and ns.Anim.Unregister then ns.Anim:Unregister("gridScroll") end
    self._gridScrollTarget = nil
    applyGridScrollVisual(self, clamped)
    return
  end
  self._gridScrollTarget = clamped
  ns.Anim:Register("gridScroll", gridScrollStep)
end

function Panel:EnsureSlotVisible(slot)
  local ui = self.bagsUI
  if not (ui and ui.gridScroll and type(slot) == "table" and (slot.pbLiveSlot or slot.pbGroupHeader)) then return end
  if (self._gridMaxScroll or 0) <= 0 then return end
  local topY = slot._pbLayoutY
  local h = slot._pbLayoutH
  if not topY or not h then return end
  local viewH = self._gridViewH or posDim(ui.gridScroll:GetHeight(), 300)
  local cur = ui.gridScroll:GetVerticalScroll() or 0
  local botY = topY + h
  if topY < cur then
    self:SetGridScroll(math.max(0, topY - 4), true)
  elseif botY > (cur + viewH) then
    self:SetGridScroll(botY - viewH + 4, true)
  end
end

function Panel:LayoutBagsToolbar()
  if not self.bagsHero or not self.bagsUI then return end
  local ui = self.bagsUI
  local barHost = self.topBar or self.bagsHero
  local padX = (barHost == self.topBar) and 4 or 0
  local padY = (barHost == self.topBar) and -3 or 0
  local showPad = ns.Compat.ShouldShowGamepadHints()
  local barW = (type(barHost.GetWidth) == "function" and barHost:GetWidth()) or ((self.stableWinW or WIN_WIDTH) - 68)
  if barW <= 10 then barW = (self.stableWinW or WIN_WIDTH) - 68 end

  local stackW = (ui.utilStack and ui.utilStack.badge and ui.utilStack.badge:IsShown()) and 38 or 28
  local junkW = (ui.utilJunk and ui.utilJunk.badge and ui.utilJunk.badge:IsShown()) and 38 or 28
  local rightBtns = {
    { btn = ui.utilGroup, w = 28 },
    { btn = ui.utilJunk,  w = junkW },
    { btn = ui.utilStack, w = stackW },
    { btn = ui.utilSort,  w = 28 },
  }

  local uGap = 3
  local catGap = 2
  local catW = 30
  local rightTotalW = padX * 2 + 7
  for idx, item in ipairs(rightBtns) do
    rightTotalW = rightTotalW + item.w + (idx > 1 and uGap or 0)
  end
  local catsTotalW = #ui.catBtns * catW + math.max(0, #ui.catBtns - 1) * catGap
  if (barW - rightTotalW - catsTotalW) < 120 then
    catW = 28
    catsTotalW = #ui.catBtns * catW + math.max(0, #ui.catBtns - 1) * catGap
  end

  local prevBtn = nil
  for _, item in ipairs(rightBtns) do
    local b = item.btn
    if b then
      b:ClearAllPoints()
      b:SetSize(item.w, 24)
      if not prevBtn then
        b:SetPoint("TOPRIGHT", barHost, "TOPRIGHT", -padX, padY)
      else
        b:SetPoint("RIGHT", prevBtn, "LEFT", -uGap, 0)
      end
      prevBtn = b
    end
  end

  local catAnchor = prevBtn
  for i = #ui.catBtns, 1, -1 do
    local b = ui.catBtns[i]
    b:ClearAllPoints()
    b:SetSize(catW, 24)
    if catAnchor then
      b:SetPoint("RIGHT", catAnchor, "LEFT", (i == #ui.catBtns) and -7 or -catGap, 0)
    else
      b:SetPoint("TOPRIGHT", barHost, "TOPRIGHT", -padX, padY)
    end
    catAnchor = b
  end

  local rightOffset = -5
  if showPad and ui.ltGlyph and (barW - rightTotalW - catsTotalW - 24) >= 110 then
    ui.ltGlyph:SetText(ns.Compat.KeyGlyph("PADRSTICK", 16))
    ui.ltGlyph:ClearAllPoints()
    ui.ltGlyph:SetPoint("RIGHT", catAnchor, "LEFT", -4, 0)
    ui.ltGlyph:Show()
    local gw = math.max(18, math.ceil(ui.ltGlyph:GetStringWidth() or 18))
    rightOffset = -(gw + 9)
  elseif ui.ltGlyph then
    ui.ltGlyph:Hide()
  end

  ui.searchBox:ClearAllPoints()
  ui.searchBox:SetHeight(24)
  ui.searchBox:SetPoint("TOPLEFT", barHost, "TOPLEFT", padX, padY)
  if catAnchor then
    ui.searchBox:SetPoint("TOPRIGHT", catAnchor, "TOPLEFT", rightOffset, 0)
  else
    ui.searchBox:SetPoint("TOPRIGHT", barHost, "TOPRIGHT", -padX, padY)
  end

  if ui.catUnderline and ui.catUnderlineHost then
    local activeBtn = nil
    for _, b in ipairs(ui.catBtns) do
      if b.pbCatKey == self.filterCat then activeBtn = b; break end
    end
    if activeBtn then
      local barResized = (self._lastBarW ~= barW)
      self._lastBarW = barW
      local catChanged = (self._lastUnderlineCat ~= nil and self._lastUnderlineCat ~= self.filterCat)
      local firstLayout = (self._lastUnderlineCat == nil)
      self._lastUnderlineCat = self.filterCat
      local hbarKey = "hbar_" .. tostring(ui.catUnderline)
      local gliding = ns.Anim and ns.Anim.IsActive and ns.Anim:IsActive(hbarKey)
      if catChanged then
        if ns.Anim and ns.Anim.GlideHorizontalBar then
          ns.Anim:GlideHorizontalBar(ui.catUnderline, ui.catUnderlineHost, activeBtn, barResized)
        else
          ui.catUnderline:ClearAllPoints()
          ui.catUnderline:SetPoint("BOTTOMLEFT", activeBtn, "BOTTOMLEFT", 2, 1)
          ui.catUnderline:SetPoint("BOTTOMRIGHT", activeBtn, "BOTTOMRIGHT", -2, 1)
          ui.catUnderline:Show()
        end
      elseif barResized or firstLayout or (not gliding) then
        if ns.Anim and ns.Anim.GlideHorizontalBar then
          ns.Anim:GlideHorizontalBar(ui.catUnderline, ui.catUnderlineHost, activeBtn, true)
        else
          ui.catUnderline:ClearAllPoints()
          ui.catUnderline:SetPoint("BOTTOMLEFT", activeBtn, "BOTTOMLEFT", 2, 1)
          ui.catUnderline:SetPoint("BOTTOMRIGHT", activeBtn, "BOTTOMRIGHT", -2, 1)
          ui.catUnderline:Show()
        end
      end
    else
      ui.catUnderline:Hide()
    end
  end
end

function Panel:ComputeStableSize(fullCapacity, groupedH)
  local cols = math.max(8, math.min(16, tonumber(ns.db and ns.db.bagCols) or 15))
  local slotSz = math.max(32, math.min(48, tonumber(ns.db and ns.db.slotSize) or 38))
  local gap = 4
  local topBarH = 2 -- toolbar now lives in self.topBar beside the portrait!
  local footerH = 52
  local maxWinH, maxGridH = getMaxGridBounds(topBarH, footerH)

  local cap = tonumber(fullCapacity)
  if not cap or cap < 1 then
    cap = 0
    for _, bag in ipairs(ns.Compat.GetPlayerBagIDs(false)) do
      cap = cap + ns.Compat.GetBagNumSlots(bag)
    end
    if cap < 36 then cap = 48 end
  end

  local useGrouped = (ns.db and ns.db.groupByCategory == true)
  local rows = math.max(4, math.ceil(cap / cols))
  local estH = tonumber(groupedH) or (rows * slotSz + (rows - 1) * gap + (useGrouped and 96 or 0))
  while estH > maxGridH and cols < 16 do
    cols = cols + 1
    rows = math.max(4, math.ceil(cap / cols))
    estH = tonumber(groupedH) or (rows * slotSz + (rows - 1) * gap + (useGrouped and 96 or 0))
  end
  if estH > maxGridH then
    slotSz = math.max(28, math.floor((maxGridH - (useGrouped and 96 or 0) + gap) / math.max(4, rows)) - gap)
    estH = math.min(maxGridH, rows * slotSz + (rows - 1) * gap + (useGrouped and 96 or 0))
  end

  local gridW = cols * slotSz + (cols - 1) * gap
  local innerW = math.max(652, gridW + 16)
  local innerH = math.max(388, topBarH + estH + footerH)
  local winW = innerW + 36 -- min 688 px (WIN_WIDTH), full-width heroPane grid, constant across ALL tabs!
  local winH = math.min(maxWinH, innerH + 124) -- clamped to viewport height, constant across ALL tabs!
  return winW, winH, cols, slotSz
end

function Panel:SyncSlotLayers()
  if not self.frame or not self.bagsHero or not self.bagsUI then return end
  local inCombat = ns.Compat.InCombat()
  local baseStrata = self.frame:GetFrameStrata() or "MEDIUM"
  local nsLvl = (self.heroOuter and type(self.heroOuter.NineSlice) == "table" and type(self.heroOuter.NineSlice.GetFrameLevel) == "function")
    and (self.heroOuter.NineSlice:GetFrameLevel() or 12) or 0
  local heroLvl = math.max(
    self.bagsHero:GetFrameLevel() or 13,
    (self.heroOuter and self.heroOuter:GetFrameLevel() or 11) + 2,
    nsLvl + 1,
    (self.frame:GetFrameLevel() or 10) + 3
  )
  if (self.bagsHero:GetFrameLevel() or 0) ~= heroLvl then
    pcall(self.bagsHero.SetFrameLevel, self.bagsHero, heroLvl)
  end
  local scrollLvl = heroLvl + 1
  local contentLvl = heroLvl + 2
  if self.bagsUI.gridScroll and (self.bagsUI.gridScroll:GetFrameLevel() or 0) ~= scrollLvl then
    pcall(self.bagsUI.gridScroll.SetFrameLevel, self.bagsUI.gridScroll, scrollLvl)
  end
  if self.bagsUI.gridContent and (self.bagsUI.gridContent:GetFrameLevel() or 0) ~= contentLvl then
    pcall(self.bagsUI.gridContent.SetFrameLevel, self.bagsUI.gridContent, contentLvl)
  end
  local holderLvl = heroLvl + 3
  local slotLvl = heroLvl + 4
  local skinLvl = heroLvl + 5
  for _, h in pairs(self.bagsUI.bagHolders or {}) do
    if type(h.GetFrameStrata) == "function" and h:GetFrameStrata() ~= baseStrata then
      pcall(h.SetFrameStrata, h, baseStrata)
    end
    if type(h.GetFrameLevel) == "function" and (h:GetFrameLevel() or 0) ~= holderLvl then
      pcall(h.SetFrameLevel, h, holderLvl)
    end
    if not h:IsShown() then h:Show() end
  end
  for _, s in ipairs(self.bagsUI.slots or {}) do
    if not inCombat then
      if type(s.GetFrameStrata) == "function" and s:GetFrameStrata() ~= baseStrata then
        pcall(s.SetFrameStrata, s, baseStrata)
      end
      if type(s.GetFrameLevel) == "function" and (s:GetFrameLevel() or 0) ~= slotLvl then
        pcall(s.SetFrameLevel, s, slotLvl)
      end
      if type(s.SetScale) == "function" and (s:GetScale() or 1) ~= 1 then
        pcall(s.SetScale, s, 1)
      end
    end
    local skin = s.pbSkin
    if skin then
      if type(skin.GetFrameStrata) == "function" and skin:GetFrameStrata() ~= baseStrata then
        pcall(skin.SetFrameStrata, skin, baseStrata)
      end
      if type(skin.GetFrameLevel) == "function" and (skin:GetFrameLevel() or 0) ~= skinLvl then
        pcall(skin.SetFrameLevel, skin, skinLvl)
      end
      if not skin:IsShown() then skin:Show() end
      if not (inCombat and s.pbDimmed) then
        skin:SetAlpha(1)
      end
    end
    local hov = s.pbHover
    if hov then
      if type(hov.GetFrameStrata) == "function" and hov:GetFrameStrata() ~= baseStrata then
        pcall(hov.SetFrameStrata, hov, baseStrata)
      end
      if type(hov.GetFrameLevel) == "function" and (hov:GetFrameLevel() or 0) ~= (skinLvl + 1) then
        pcall(hov.SetFrameLevel, hov, skinLvl + 1)
      end
    end
    local ov = s.pbOverlayHost
    if ov then
      local ovLvl = skinLvl + 2
      if type(ov.GetFrameStrata) == "function" and ov:GetFrameStrata() ~= baseStrata then
        pcall(ov.SetFrameStrata, ov, baseStrata)
      end
      if type(ov.GetFrameLevel) == "function" and (ov:GetFrameLevel() or 0) ~= ovLvl then
        pcall(ov.SetFrameLevel, ov, ovLvl)
      end
      if not ov:IsShown() then ov:Show() end
      local rg = s._padReqGlow
      if rg then
        if type(rg.GetFrameStrata) == "function" and rg:GetFrameStrata() ~= baseStrata then
          pcall(rg.SetFrameStrata, rg, baseStrata)
        end
        if type(rg.GetFrameLevel) == "function" and (rg:GetFrameLevel() or 0) ~= ovLvl then
          pcall(rg.SetFrameLevel, rg, ovLvl)
        end
      end
      local rb = s._padReqBadge
      if rb then
        if type(rb.GetFrameStrata) == "function" and rb:GetFrameStrata() ~= baseStrata then
          pcall(rb.SetFrameStrata, rb, baseStrata)
        end
        if type(rb.GetFrameLevel) == "function" and (rb:GetFrameLevel() or 0) ~= (ovLvl + 3) then
          pcall(rb.SetFrameLevel, rb, ovLvl + 3)
        end
      end
    end
  end
  if self.focusGlow then
    local gLvl = skinLvl + 6
    if type(self.focusGlow.GetFrameStrata) == "function" and self.focusGlow:GetFrameStrata() ~= baseStrata then
      pcall(self.focusGlow.SetFrameStrata, self.focusGlow, baseStrata)
    end
    if type(self.focusGlow.GetFrameLevel) == "function" and (self.focusGlow:GetFrameLevel() or 0) ~= gLvl then
      pcall(self.focusGlow.SetFrameLevel, self.focusGlow, gLvl)
    end
  end
end

function Panel:LayoutPanes(displayEntries, groups)
  if not self.frame or not self.bagsHero or not self.bagsUI then return end
  local ui = self.bagsUI
  local inCombat = ns.Compat.InCombat()
  local showPad = ns.Compat.ShouldShowGamepadHints()
  local gap = 4
  local topBarH = 2 -- toolbar now lives in self.topBar beside the portrait!
  local footerH = 52 -- 6 gap + 46 footer
  local maxWinH, maxGridH = getMaxGridBounds(topBarH, footerH)
  local headerH = 18
  local groupGap = 6

  local st = ns.Engine.stats or {}
  local fullCap = (tonumber(st.totalSlots) or 0) + (tonumber(st.reagentTotal) or 0)
  if fullCap < 1 then
    fullCap = 0
    for _, bag in ipairs(ns.Compat.GetPlayerBagIDs(false)) do
      fullCap = fullCap + ns.Compat.GetBagNumSlots(bag)
    end
    if fullCap < 36 then fullCap = 48 end
  end

  local useGroups = (type(groups) == "table" and #groups > 0)
  local cols = math.max(8, math.min(16, tonumber(ns.db and ns.db.bagCols) or 15))
  local slotSz = math.max(32, math.min(48, tonumber(ns.db and ns.db.slotSize) or 38))
  local isUnfilteredAll = (self.activeTab == "bags" and self.filterCat == "all" and not self.filterBagID and (self.searchText or "") == "")
  local collapsedMap = (ns.db and type(ns.db.collapsedGroups) == "table") and ns.db.collapsedGroups or {}

  local measuredGroupH = nil
  if useGroups then
    local function calcGroupedH(c, sz)
      local y = 0
      for gi, g in ipairs(groups) do
        if gi > 1 then y = y + groupGap end
        y = y + headerH
        local r = math.max(1, math.ceil(#g.items / c))
        y = y + r * sz + (r - 1) * gap
      end
      return y
    end
    while calcGroupedH(cols, slotSz) > maxGridH and cols < 16 do
      cols = cols + 1
    end
    while calcGroupedH(cols, slotSz) > maxGridH and slotSz > 28 do
      slotSz = slotSz - 2
    end
    measuredGroupH = calcGroupedH(cols, slotSz)
  end

  local showEmpty = not ns.db or ns.db.showEmptySlots ~= false
  local sizeCap = showEmpty and fullCap or math.max(1, (tonumber(st.usedSlots) or 0) + (tonumber(st.reagentTotal) or 0) - (tonumber(st.reagentFree) or 0))

  -- Lock a single stable window size across ALL tabs (Bags/Alts/Settings) & ALL category filters!
  local cfgSig = string.format("%d:%d:%d:%s:%s:%d",
    fullCap, tonumber(ns.db and ns.db.bagCols) or 15, tonumber(ns.db and ns.db.slotSize) or 38,
    tostring(ns.db and ns.db.groupByCategory == true), tostring(showEmpty), maxWinH)

  if self.stableCfgSig ~= cfgSig or not self.stableWinW then
    local w, h, c, sz
    if isUnfilteredAll and measuredGroupH then
      local gW = cols * slotSz + (cols - 1) * gap
      w = math.max(652, gW + 16) + 36
      local clampedGroupH = math.min(maxGridH, measuredGroupH)
      h = math.min(maxWinH, math.max(388, topBarH + clampedGroupH + footerH) + 124)
      c, sz = cols, slotSz
    else
      w, h, c, sz = self:ComputeStableSize(sizeCap, nil)
    end
    self.stableCfgSig = cfgSig
    self.stableWinW = w
    self.stableWinH = h
    self.stableCols = c
    self.stableSlotSz = sz
  elseif isUnfilteredAll and measuredGroupH then
    local gW = cols * slotSz + (cols - 1) * gap
    local needW = math.max(652, gW + 16) + 36
    local clampedGroupH = math.min(maxGridH, measuredGroupH)
    local needH = math.min(maxWinH, math.max(512, topBarH + clampedGroupH + footerH + 124))
    if needW > self.stableWinW then
      self.stableWinW = needW
    end
    if needH > self.stableWinH then
      self.stableWinH = needH
    end
    self.stableCols = cols
    self.stableSlotSz = slotSz
  elseif isUnfilteredAll and not showEmpty and type(displayEntries) == "table" then
    local usedRows = math.max(4, math.ceil(math.max(1, #displayEntries) / cols))
    local usedH = usedRows * slotSz + (usedRows - 1) * gap
    local needH = math.min(maxWinH, math.max(512, topBarH + math.min(maxGridH, usedH) + footerH + 124))
    if needH > self.stableWinH then
      self.stableWinH = needH
    end
  end

  local winW = self.stableWinW
  local winH = self.stableWinH
  cols = self.stableCols or cols
  slotSz = self.stableSlotSz or slotSz
  local gridW = cols * slotSz + (cols - 1) * gap
  local innerW = winW - 36

  self.frame:SetSize(winW, winH)
  if self.focusGlow and type(self.focusGlow.OnBackdropSizeChanged) == "function" then
    pcall(self.focusGlow.OnBackdropSizeChanged, self.focusGlow)
  end

  if self.activeTab == "bags" then
    self:LayoutBagsToolbar()

    -- Position permanent per-(bag,slot) buttons cleanly (ZERO reparenting, ZERO holes, combat-safe!)
    if type(displayEntries) == "table" then
      local gridAreaW = math.max(gridW, innerW - 8)
      local startX = math.max(0, math.floor((gridAreaW - gridW) / 2))
      local list = displayEntries
      local anchorHost = ui.gridContent or self.bagsHero

      self._layoutGen = (self._layoutGen or 0) + 1
      local gen = self._layoutGen
      local prevSlots = ui.slots or {}
      local nextSlots = {}
      local contentH = 1

      local function placeSlot(s, x, y)
        s._pbLayoutGen = gen
        s._pbLayoutY = y
        s._pbLayoutH = slotSz
        if not inCombat then
          if not s._pbShown or s._pbX ~= x or s._pbY ~= y or s._pbSz ~= slotSz then
            s:ClearAllPoints()
            s:SetSize(slotSz, slotSz)
            s:SetPoint("TOPLEFT", anchorHost, "TOPLEFT", x, -y)
            s:Show()
            s._pbShown = true
            s._pbX = x
            s._pbY = y
            s._pbSz = slotSz
          end
        elseif not s._pbShown or s._pbX ~= x or s._pbY ~= y or s._pbSz ~= slotSz then
          self._pendingCombatRefresh = true
        end
        nextSlots[#nextSlots + 1] = s
      end

      if useGroups then
        local curY = 0
        for gi, g in ipairs(groups) do
          if gi > 1 then curY = curY + groupGap end
          local isCollapsed = (collapsedMap[g.key] == true)
          local hdr = ui.groupHeaders and ui.groupHeaders[gi]
          if hdr then
            hdr.pbGroupKey = g.key
            hdr._pbLayoutY = curY
            hdr._pbLayoutH = 16
            hdr:ClearAllPoints()
            hdr:SetSize(gridW, 16)
            hdr:SetPoint("TOPLEFT", anchorHost, "TOPLEFT", startX, -curY)
            if hdr.arrow then
              hdr.arrow:SetTexture(isCollapsed
                and "Interface\\Buttons\\UI-PlusButton-Up"
                or "Interface\\Buttons\\UI-MinusButton-Up")
            end
            local ico = g.icon and (ns.Compat.IconMarkup(g.icon, 13) .. " ") or ""
            hdr.label:SetText(string.format("%s%s (%d)", ico, ns.L(g.labelKey), #g.items))
            hdr:Show()
          end
          curY = curY + headerH
          if not isCollapsed then
            local gRows = math.max(1, math.ceil(#g.items / cols))
            for itemIdx, rec in ipairs(g.items) do
              local s = ui.getBagSlot and ui.getBagSlot(rec.bag, rec.slot) or nil
              if s then
                local col = (itemIdx - 1) % cols
                local row = math.floor((itemIdx - 1) / cols)
                placeSlot(s, startX + col * (slotSz + gap), curY + row * (slotSz + gap))
              end
            end
            curY = curY + gRows * slotSz + (gRows - 1) * gap
          end
        end
        for hi = #groups + 1, #(ui.groupHeaders or {}) do
          ui.groupHeaders[hi]:Hide()
        end
        contentH = math.max(1, curY)
      else
        for hi = 1, #(ui.groupHeaders or {}) do
          ui.groupHeaders[hi]:Hide()
        end
        local rows = math.max(1, math.ceil(math.max(1, #list) / cols))
        for idx, rec in ipairs(list) do
          local s = ui.getBagSlot and ui.getBagSlot(rec.bag, rec.slot) or nil
          if s then
            local col = (idx - 1) % cols
            local row = math.floor((idx - 1) / cols)
            placeSlot(s, startX + col * (slotSz + gap), row * (slotSz + gap))
          end
        end
        contentH = math.max(1, rows * slotSz + (rows - 1) * gap)
      end

      -- Only clear/hide previously visible slots that left the active grid
      for _, s in ipairs(prevSlots) do
        if s._pbLayoutGen ~= gen then
          if self._seenSlotID and s.pbBag ~= nil and s.pbSlot ~= nil then
            local sk = (tonumber(s.pbBag) or 0) * 64 + (tonumber(s.pbSlot) or 0)
            self._seenSlotID[sk] = nil
            self._seenSlotCount[sk] = 0
          end
          s.pbRec = nil
          s.pbHasItem = false
          s.pbDimmed = true
          s.pbPadFocus = false
          if type(s.pbActionBadge) == "table" then s.pbActionBadge:Hide() end
          if s._pbHadOverlay then
            self:UpdateSlotOverlays(s, nil)
            s._pbHadOverlay = false
          end
          if ns.Requests and ns.Requests.UpdateBadge then
            ns.Requests:UpdateBadge(s, nil)
          end
          if not inCombat then
            s:Hide()
            s._pbShown = false
            s._pbX = nil
            s._pbY = nil
            s._pbSz = nil
          else
            -- In combat, keep secure button visible/unmoved and fade its non-secure skin instead
            self._pendingCombatRefresh = true
            if s.pbIcon then s.pbIcon:Hide() end
            if s.pbCount then s.pbCount:SetText("") end
            if s.pbIlvl then s.pbIlvl:SetText("") end
            if s.pbBadge then s.pbBadge:SetText("") end
            if s.pbCooldown then s.pbCooldown:Hide() end
            if s.pbSkin then s.pbSkin:SetAlpha(0.25) end
          end
        end
      end
      ui.slots = inCombat and prevSlots or nextSlots

      if ui.gridContent then
        ui.gridContent:SetSize(math.max(1, gridAreaW), contentH)
      end
      local availGridH = math.max(1, winH - 124 - topBarH - footerH)
      self._gridViewH = availGridH
      self._gridContentH = contentH
      self._gridMaxScroll = math.max(0, contentH - availGridH)
      self._gridScrollStep = slotSz + gap
      local curScroll = (ui.gridScroll and ui.gridScroll:GetVerticalScroll()) or 0
      self:SetGridScroll(self._gridMaxScroll > 0 and curScroll or 0, true)

      self:SyncSlotLayers()
    end
  else
    -- Dual-pane tabs (Alts / Search / Settings) keep the EXACT SAME stable window size — zero jumping!
    -- On Alts tab, hide the Currencies pane completely when there are no tracked currencies
    -- and expand the left pane across the full window width for alt bags & character rows!
    local isAlts = (self.activeTab == "alts")
    local isSearch = (self.activeTab == "search")
    local hasCurrs = isAlts and (self.hasCurrencies == true)
    if self.rightOuter then
      self.rightOuter:SetShown((not isAlts) or hasCurrs)
    end
    if self.altsRight then
      self.altsRight:SetShown(isAlts and hasCurrs)
    end
    local curRightW = isAlts and (hasCurrs and ALTS_RIGHT_W or 0) or (isSearch and SEARCH_RIGHT_W or RIGHT_PANE_W)
    if self.leftOuter then
      self.leftOuter:ClearAllPoints()
      self.leftOuter:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, -64)
      if curRightW > 0 then
        self.leftOuter:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -(10 + curRightW + 10), 44)
      else
        self.leftOuter:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -10, 44)
      end
    end
    if isAlts and self.altsUI and self.altsUI.altView and self.altsLeft then
      local lw = (curRightW > 0) and (winW - 20 - curRightW - 10 - 14) or (winW - 20 - 14)
      local fbH = 0
      if self.altsUI.altView.filterBar and self.altsUI.altView.filterChecks then
        local legW = (self.altsUI.altView.sourceLegend and self.altsUI.altView.sourceLegend:IsShown())
          and (posDim(self.altsUI.altView.sourceLegend:GetWidth(), 120) + 8) or 0
        fbH = layoutFilterChecks(self.altsUI.altView.filterBar, self.altsUI.altView.filterChecks, math.max(120, lw - legW))
      end
      local altSig = string.format("%d:%d:%d:%d", winW, winH, curRightW, fbH)
      if self._lastAltLayoutSig ~= altSig then
        self._lastAltLayoutSig = altSig
        if self.altsUI.altView.title then
          self.altsUI.altView.title:ClearAllPoints()
          if fbH > 0 then
            self.altsUI.altView.title:SetPoint("TOPLEFT", self.altsUI.altView.filterBar, "BOTTOMLEFT", 2, -2)
            self.altsUI.altView.title:SetPoint("TOPRIGHT", self.altsUI.altView.filterBar, "BOTTOMRIGHT", -2, -2)
          else
            self.altsUI.altView.title:SetPoint("TOPLEFT", self.altsUI.altView, "TOPLEFT", 2, -28)
            self.altsUI.altView.title:SetPoint("TOPRIGHT", self.altsUI.altView, "TOPRIGHT", -2, -28)
          end
        end
        local topGridY = (fbH > 0) and (25 + fbH + 20) or 46
        local subGap = 4
        local targetCell = (curRightW > 0) and 34 or 36
        local maxCols = (curRightW > 0) and 9 or 16
        local altCols = math.max(5, math.min(maxCols, math.floor((lw + subGap) / (targetCell + subGap))))
        local subSlot = math.max(26, math.min(40, math.floor((lw - subGap * (altCols - 1)) / altCols)))
        local totalW = subSlot * altCols + subGap * (altCols - 1)
        local startX = math.max(0, math.floor((lw - totalW) / 2))
        local availH = math.max(140, winH - 125 - 14 - topGridY - 28)
        local altRows = math.max(3, math.min(10, math.floor((availH + subGap) / (subSlot + subGap))))
        local perPage = math.min(#self.altsUI.altView.slots, altCols * altRows)
        self.altSlotsPerPage = perPage
        for i, s in ipairs(self.altsUI.altView.slots) do
          if i <= perPage then
            local col = (i - 1) % altCols
            local row = math.floor((i - 1) / altCols)
            s:ClearAllPoints()
            s:SetSize(subSlot, subSlot)
            s:SetPoint("TOPLEFT", self.altsUI.altView, "TOPLEFT", startX + col * (subSlot + subGap), -(topGridY + row * (subSlot + subGap)))
          else
            s:Hide()
          end
        end
      end
    end
    if isSearch and self.searchUI and self.searchLeft then
      local lw = winW - 20 - SEARCH_RIGHT_W - 10 - 14
      local fbH = layoutFilterChecks(self.searchUI.filterBar, self.searchUI.filterChecks, lw)
      local searchSig = string.format("%d:%d:%d", winW, winH, fbH)
      if self._lastSearchLayoutSig ~= searchSig then
        self._lastSearchLayoutSig = searchSig
        local topGridY = 16 + 4 + 22 + 4 + fbH + 6
        local subGap = 4
        local sCols = math.max(5, math.min(9, math.floor((lw + subGap) / (34 + subGap))))
        local sSlot = math.max(26, math.min(40, math.floor((lw - subGap * (sCols - 1)) / sCols)))
        local totalW = sSlot * sCols + subGap * (sCols - 1)
        local startX = math.max(0, math.floor((lw - totalW) / 2))
        local availH = math.max(120, winH - 125 - 14 - topGridY - 28)
        local sRows = math.max(3, math.min(8, math.floor((availH + subGap) / (sSlot + subGap))))
        local perPage = math.min(#self.searchUI.slots, sCols * sRows)
        self.searchSlotsPerPage = perPage
        for i, s in ipairs(self.searchUI.slots) do
          if i <= perPage then
            local col = (i - 1) % sCols
            local row = math.floor((i - 1) / sCols)
            s:ClearAllPoints()
            s:SetSize(sSlot, sSlot)
            s:SetPoint("TOPLEFT", self.searchLeft, "TOPLEFT", startX + col * (sSlot + subGap), -(topGridY + row * (sSlot + subGap)))
          else
            s:Hide()
          end
        end
      end
    end
  end
end

------------------------------------------------------------------------
-- Window Construction
------------------------------------------------------------------------

function Panel:Create()
  if self.frame then return self.frame end
  if ns.Compat and ns.Compat.ApplyTheme then ns.Compat.ApplyTheme() end

  local okTpl, f = pcall(CreateFrame, "Frame", "PadBagPanel", UIParent, "ButtonFrameTemplate")
  local nativeChrome = okTpl and type(f) == "table"
  if not nativeChrome then
    local okBg, fb = pcall(CreateFrame, "Frame", "PadBagPanel", UIParent, "BackdropTemplate")
    f = (okBg and type(fb) == "table") and fb or CreateFrame("Frame", "PadBagPanel", UIParent)
    if type(f.SetBackdrop) == "function" then
      f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
      })
      f:SetBackdropColor(0.11, 0.09, 0.07, 0.98)
      f:SetBackdropBorderColor(0.60, 0.48, 0.28, 1)
    end
    f.CloseButton = ns.Compat.CreateCloseButton(f, nil, function() Panel:Close() end)
    f.CloseButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    f.CloseButton.pbSkipPad = true
  else
    if type(ButtonFrameTemplate_ShowPortrait) == "function" then pcall(ButtonFrameTemplate_ShowPortrait, f) end
    if type(ButtonFrameTemplate_HideButtonBar) == "function" then pcall(ButtonFrameTemplate_HideButtonBar, f) end
    if type(f.Inset) == "table" then f.Inset:Hide() end
    setWindowPortrait(f, "Interface\\Icons\\INV_Misc_Bag_08")
    if type(f.CloseButton) ~= "table" then
      f.CloseButton = ns.Compat.CreateCloseButton(f, nil, function() Panel:Close() end)
      f.CloseButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
    else
      f.CloseButton:SetScript("OnClick", function() Panel:Close() end)
    end
    f.CloseButton.pbSkipPad = true
  end

  f:SetSize(WIN_WIDTH, WIN_HEIGHT)
  f:SetFrameStrata("MEDIUM")
  f:SetFrameLevel(10)
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", function(selfFrame)
    if type(selfFrame.StopMovingOrSizing) == "function" then selfFrame:StopMovingOrSizing() end
    Panel:SavePosition()
  end)
  f:Hide()
  self.frame = f
  if ns.Compat and ns.Compat.RegisterThemedWindow then ns.Compat.RegisterThemedWindow(f) end

  local okGlow, glow = pcall(CreateFrame, "Frame", nil, f, "BackdropTemplate")
  if not okGlow or type(glow) ~= "table" then glow = CreateFrame("Frame", nil, f) end
  glow:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 4)
  glow:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -4)
  glow:SetFrameLevel((f:GetFrameLevel() or 42) + 12)
  glow:EnableMouse(false)
  if type(glow.SetBackdrop) == "function" then
    glow:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14 })
    glow:SetBackdropBorderColor(0.96, 0.80, 0.28, 0.92)
  end
  self.focusGlow = glow

  -- Top compact toolbar strip beside portrait (shown on Bags tab only — stats live at the bottom!)
  local okTop, topBar = pcall(CreateFrame, "Frame", nil, f, "BackdropTemplate")
  if not okTop or type(topBar) ~= "table" then topBar = CreateFrame("Frame", nil, f) end
  topBar:SetPoint("TOPLEFT", f, "TOPLEFT", 58, -29)
  topBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -29)
  topBar:SetHeight(30)
  if type(topBar.SetBackdrop) == "function" then
    topBar:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    topBar:SetBackdropColor(unpack(COLOR.barBg))
    topBar:SetBackdropBorderColor(unpack(COLOR.barBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(topBar, "barBg", "barBd")
    end
  end
  self.topBar = topBar

  -- Full-width parchment hero pane for Bags tab
  local heroOuter = makeParchmentPane(f)
  heroOuter:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -64)
  heroOuter:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 44)
  self.heroOuter = heroOuter

  -- Dual parchment panes for Alts & Settings tabs
  local leftOuter = makeParchmentPane(f)
  leftOuter:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -64)
  leftOuter:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(10 + RIGHT_PANE_W + 10), 44)
  leftOuter:Hide()
  self.leftOuter = leftOuter

  local rightOuter = makeParchmentPane(f)
  rightOuter:SetPoint("TOPLEFT", leftOuter, "TOPRIGHT", 10, 0)
  rightOuter:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 44)
  rightOuter:Hide()
  self.rightOuter = rightOuter

  local function inner(p, pad, hidden)
    local c = CreateFrame("Frame", nil, p)
    c:SetPoint("TOPLEFT", pad, -pad)
    c:SetPoint("BOTTOMRIGHT", -pad, pad)
    local nsLvl = (type(p.NineSlice) == "table" and type(p.NineSlice.GetFrameLevel) == "function")
      and (p.NineSlice:GetFrameLevel() or 12) or 0
    c:SetFrameLevel(math.max((p:GetFrameLevel() or 11) + 2, nsLvl + 1))
    if type(c.SetClipsChildren) == "function" then c:SetClipsChildren(true) end
    if hidden then c:Hide() end
    return c
  end

  self.bagsHero = inner(heroOuter, 8, false)
  self.altsLeft = inner(leftOuter, 7, true)
  self.altsRight = inner(rightOuter, 7, true)
  self.searchLeft = inner(leftOuter, 7, true)
  self.searchRight = inner(rightOuter, 7, true)
  self.settingsLeft = inner(leftOuter, 7, true)
  self.settingsRight = inner(rightOuter, 7, true)

  buildBagsHero(self.bagsHero, self.topBar)
  buildAltsPanes(self.altsLeft, self.altsRight)
  buildSearchPanes(self.searchLeft, self.searchRight)
  if ns.Settings and ns.Settings.BuildView then
    self.settingsView = ns.Settings:BuildView(self.settingsLeft, self.settingsRight, f)
  end
  self:BuildItemMenu(f)
  if ns.Requests and ns.Requests.CreatePopupController then
    self.reqUI = ns.Requests:CreatePopupController({
      host = f,
      prefix = "pb",
      color = COLOR,
      onChanged = function() Panel:RequestRefresh() end,
    })
    if self.reqUI and self.reqUI.frame and type(self.reqUI.frame.HookScript) == "function" then
      self.reqUI.frame:HookScript("OnShow", function() Panel:UpdatePromptBar() end)
      self.reqUI.frame:HookScript("OnHide", function() Panel:UpdatePromptBar() end)
    end
  end

  -- Unified Bottom Stats + Status + Progress Tray
  local okTray, tray = pcall(CreateFrame, "Frame", nil, f, "BackdropTemplate")
  if not okTray or type(tray) ~= "table" then tray = CreateFrame("Frame", nil, f) end
  tray:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 10, 8)
  tray:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 8)
  tray:SetHeight(30)
  if type(tray.SetBackdrop) == "function" then
    tray:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    tray:SetBackdropColor(unpack(COLOR.barBg))
    tray:SetBackdropBorderColor(unpack(COLOR.barBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(tray, "barBg", "barBd")
    end
  end
  self.tray = tray

  tray.blizzBtn = makeWoWButton(tray, 32, 22, "", function() Panel:SwitchToBlizzardUI() end)
  tray.blizzBtn:SetPoint("RIGHT", -5, 0)

  tray.bankBtn = makeWoWButton(tray, 32, 22, "", function()
    if type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.Toggle) == "function" then
      _G.PadBankAPI.Toggle()
      ns.Compat.PlaySound("click")
    end
  end)
  tray.bankBtn:SetPoint("RIGHT", tray.blizzBtn, "LEFT", -4, 0)
  tray.bankBtn:Hide()

  tray.reqBtn = ns.Compat.CreateWoWButton(tray, 46, 22, "", function(selfBtn)
    if Panel.reqUI then
      Panel:CloseItemMenu()
      Panel.reqUI:OpenManager(selfBtn)
      ns.Compat.PlaySound("click")
    end
  end)
  tray.reqBtn:SetPoint("RIGHT", tray.bankBtn, "LEFT", -4, 0)
  tray.reqBtn:HookScript("OnEnter", function(selfBtn)
    if selfBtn.pbTip then
      Panel.hoverTip = selfBtn.pbTip
      Panel:UpdateTrayText()
    end
    if GameTooltip and not ns.Compat.IsGamepadMode() and selfBtn.pbTip then
      GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
      GameTooltip:SetText(ns.L("reqMgrTitle"), 1, 0.85, 0.30)
      GameTooltip:AddLine(selfBtn.pbTip, 0.92, 0.90, 0.82, true)
      GameTooltip:Show()
    end
  end)
  tray.reqBtn:HookScript("OnLeave", function(selfBtn)
    if Panel.hoverTip == selfBtn.pbTip then
      Panel.hoverTip = nil
      Panel:UpdateTrayText()
    end
    if GameTooltip then GameTooltip:Hide() end
  end)
  tray.reqBtn:Hide()

  tray.resetBtn = makeWoWButton(tray, 96, 22, ns.L("btnReset"), function()
    if ns.Settings and ns.Settings.HandleResetClick then ns.Settings:HandleResetClick() end
  end)
  tray.resetBtn:SetPoint("RIGHT", tray.blizzBtn, "LEFT", -6, 0)
  tray.resetBtn:Hide()

  tray.statsLeft = setShadow(ns.Fonts:String(tray, "OVERLAY", "HighlightSmall"))
  tray.statsLeft:SetPoint("LEFT", 10, 0)
  tray.statsLeft:SetJustifyH("LEFT")
  tray.statsLeft:SetWordWrap(false)
  if type(tray.statsLeft.SetMaxLines) == "function" then tray.statsLeft:SetMaxLines(1) end

  tray.statsRight = setShadow(ns.Fonts:String(tray, "OVERLAY", "HighlightSmall"))
  tray.statsRight:SetPoint("RIGHT", tray.blizzBtn, "LEFT", -10, 0)
  tray.statsRight:SetJustifyH("RIGHT")
  tray.statsRight:SetWordWrap(false)
  if type(tray.statsRight.SetMaxLines) == "function" then tray.statsRight:SetMaxLines(1) end

  tray.status = setShadow(ns.Fonts:String(tray, "OVERLAY", "HighlightSmall"))
  tray.status:SetPoint("LEFT", tray.statsLeft, "RIGHT", 10, 0)
  tray.status:SetPoint("RIGHT", tray.statsRight, "LEFT", -10, 0)
  tray.status:SetJustifyH("CENTER")
  tray.status:SetWordWrap(false)
  if type(tray.status.SetMaxLines) == "function" then tray.status:SetMaxLines(1) end

  local bar = CreateFrame("StatusBar", nil, tray)
  bar:SetPoint("TOPLEFT", 4, -4)
  bar:SetPoint("BOTTOMRIGHT", -82, 4)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetStatusBarColor(0.86, 0.66, 0.14, 0.96)
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  bar.bg = bar:CreateTexture(nil, "BACKGROUND")
  bar.bg:SetAllPoints()
  bar.bg:SetColorTexture(unpack(COLOR.pillBg))
  if ns.Compat and ns.Compat.RegisterThemedCallback then
    ns.Compat.RegisterThemedCallback(function()
      if type(bar.bg.SetColorTexture) == "function" then
        bar.bg:SetColorTexture(unpack(COLOR.pillBg))
      end
    end)
  end
  bar.text = setShadow(ns.Fonts:String(bar, "OVERLAY", "HighlightSmall"))
  bar.text:SetPoint("CENTER", 0, 0)
  bar:Hide()
  tray.bar = bar

  tray.stopBtn = makeWoWButton(tray, 72, 22, ns.L("actStop"), function() ns.Engine:Stop(true) end)
  tray.stopBtn:SetPoint("RIGHT", -5, 0)
  tray.stopBtn:Hide()

  -- Baganator-style Left Side Icon Tabs (high visibility, zero bottom clutter!)
  self.tabBags = makeSideTab(f, "Interface\\Icons\\INV_Misc_Bag_08", "tabBags", function() Panel:SelectTab("bags") end)
  self.tabAlts = makeSideTab(f, "Interface\\Icons\\INV_Misc_GroupLooking", "tabAlts", function() Panel:SelectTab("alts") end)
  self.tabSearch = makeSideTab(f, "Interface\\Icons\\INV_Misc_Spyglass_03", "tabSearch", function() Panel:SelectTab("search") end)
  self.tabSettings = makeSideTab(f, "Interface\\Icons\\Trade_Engineering", "tabSettings", function() Panel:SelectTab("settings") end)

  self.lbGlyph = setShadow(ns.Fonts:String(f, "OVERLAY", "Normal"))
  self.lbGlyph:SetPoint("BOTTOM", self.tabBags, "TOP", 0, 4)

  self.rbGlyph = setShadow(ns.Fonts:String(f, "OVERLAY", "Normal"))
  self.rbGlyph:SetPoint("TOP", self.tabSettings, "BOTTOM", 0, -4)

  -- Floating Gamepad Prompt Bar (docked flush beneath the window!)
  local okPrompt, prompt = pcall(CreateFrame, "Frame", nil, f, "BackdropTemplate")
  if not okPrompt or type(prompt) ~= "table" then prompt = CreateFrame("Frame", nil, f) end
  prompt:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -6)
  prompt:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -6)
  prompt:SetHeight(36)
  if type(prompt.SetBackdrop) == "function" then
    prompt:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 12,
      insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    prompt:SetBackdropColor(unpack(COLOR.barBg))
    prompt:SetBackdropBorderColor(unpack(COLOR.barBd))
    if ns.Compat and ns.Compat.RegisterThemedBackdrop then
      ns.Compat.RegisterThemedBackdrop(prompt, "barBg", "barBd")
    end
  end
  prompt.text = setShadow(ns.Fonts:String(prompt, "OVERLAY", "Highlight"))
  prompt.text:SetPoint("CENTER", 0, 0)
  self.promptBar = prompt

  -- Use Blizzard's UISpecialFrames for Escape closing instead of EnableKeyboard(true),
  -- so WASD movement, action keys, and closing bags (B / Esc / X) are NEVER blocked in combat.
  registerSpecialFrame("PadBagPanel")

  f:HookScript("OnMouseDown", function()
    if ns.Compat and ns.Compat.NotifyInputActivity then ns.Compat.NotifyInputActivity(false) end
    Panel:FocusSelf()
    Panel:SyncSlotLayers()
    if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
      C_Timer.After(0, function()
        if Panel.frame and Panel.frame:IsShown() then Panel:SyncSlotLayers() end
      end)
    end
  end)

  local watchAcc = 0
  local padCursorX, padCursorY = nil, nil
  f:SetScript("OnUpdate", function(_, elapsed)
    watchAcc = watchAcc + (elapsed or 0)
    if watchAcc < 0.25 then return end
    watchAcc = 0
    local padNow = ns.Compat.IsGamepadMode()
    if padNow and not (type(C_InputInterfaceStyle) == "table" and type(C_InputInterfaceStyle.GetCurrentStyle) == "function") then
      local gpCur = type(IsGamePadCursorControlEnabled) == "function" and IsGamePadCursorControlEnabled()
      local gpFree = type(IsGamePadFreelookEnabled) == "function" and IsGamePadFreelookEnabled()
      if not gpCur and not gpFree and type(GetCursorPosition) == "function" then
        local cx, cy = GetCursorPosition()
        if padCursorX and padCursorY and cx and cy
            and (math.abs(cx - padCursorX) > 8 or math.abs(cy - padCursorY) > 8) then
          padCursorX, padCursorY = nil, nil
          ns.Compat.NotifyInputActivity(false)
          padNow = ns.Compat.IsGamepadMode()
        else
          padCursorX, padCursorY = cx, cy
        end
      else
        padCursorX, padCursorY = nil, nil
      end
    else
      padCursorX, padCursorY = nil, nil
    end
    if Panel._lastPadMode ~= nil and Panel._lastPadMode ~= padNow then
      Panel._lastPadMode = padNow
      Panel:OnInputModeChanged()
      if type(ns.UpdateInputHints) == "function" then ns.UpdateInputHints() end
    else
      Panel._lastPadMode = padNow
    end
    if Panel.companionFocus and not Panel:GetCompanionInfo() then
      Panel:SetCompanionFocus(false, true)
    elseif ns.Gamepad and ns.Gamepad.SyncBridge then
      ns.Gamepad:SyncBridge()
    end
    if Panel._hoveredSlot then
      local hs = Panel._hoveredSlot
      if not hs:IsVisible() or (type(hs.IsMouseOver) == "function" and not hs:IsMouseOver()) then
        Panel._hoveredSlot = nil
        Panel:SetActionCursor(nil)
      end
    end
  end)

  f:SetScript("OnShow", function()
    Panel._seenSeeded = false
    f.pbPadActive = not Panel.companionFocus
    Panel:ApplySettings()
    Panel:Refresh()
    if type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.SyncDock) == "function" then
      pcall(_G.PadBankAPI.SyncDock)
    end
    if type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.SyncDock) == "function" then
      pcall(_G.PadMailAPI.SyncDock)
    end
    Panel:ApplyPosition()
    Panel:SyncSlotLayers()
    if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
      C_Timer.After(0, function()
        if Panel.frame and Panel.frame:IsShown() then
          Panel:SyncSlotLayers()
          if ns.Gamepad.selectedNode and ns.Gamepad.selectedHost == f then
            ns.Gamepad:SelectNode(f, ns.Gamepad.selectedNode)
          end
        end
      end)
    end
    ns.Gamepad:SyncFramePad()
  end)
  f:SetScript("OnHide", function()
    Panel._seenSeeded = false
    Panel._lastInspectedKey = nil
    Panel._gridScrollTarget = nil
    if Panel.slotFX then Panel.slotFX:StopAll() end
    if ns.Anim and ns.Anim.Unregister then
      ns.Anim:Unregister("gridScroll")
      ns.Anim:Unregister("moveFade")
    end
    Panel._hoveredSlot = nil
    Panel:SetActionCursor(nil)
    Panel.inspectedItem = nil
    Panel._inspectorAction = nil
    f.pbPadActive = false
    Panel.companionFocus = false
    Panel.autoReasons = {}
    if Panel.compReturnCatcher and Panel.compReturnCatcher:IsShown() then
      if not ns.Compat.InCombat() and type(Panel.compReturnCatcher.EnableGamePadButton) == "function" then
        pcall(Panel.compReturnCatcher.EnableGamePadButton, Panel.compReturnCatcher, false)
      end
      Panel.compReturnCatcher:Hide()
    end
    Panel:CloseItemMenu(true)
    if Panel.reqUI and Panel.reqUI:IsShown() then Panel.reqUI:Close(true) end
    if ns.Gamepad.selectedHost == f then ns.Gamepad:ClearSelection() end
    ns.Gamepad:SyncFramePad()
    if type(_G.PadBankAPI) == "table" then
      if type(_G.PadBankAPI.Focus) == "function" then pcall(_G.PadBankAPI.Focus) end
      if type(_G.PadBankAPI.SyncDock) == "function" then pcall(_G.PadBankAPI.SyncDock) end
    end
    if type(_G.PadMailAPI) == "table" then
      if type(_G.PadMailAPI.Focus) == "function" then pcall(_G.PadMailAPI.Focus) end
      if type(_G.PadMailAPI.SyncDock) == "function" then pcall(_G.PadMailAPI.SyncDock) end
    end
  end)

  f.pbOnNodeSelected = function(node)
    Panel:EnsureSlotVisible(node)
  end

  ns.Gamepad:Attach(f, function(_, key) return Panel:OnPadButton(key) end)
  self:ApplySettings()
  return f
end

function Panel:ExitAltView()
  if not self.selectedAlt then return false end
  self.selectedAlt = nil
  self.altUnifyChars = false
  ns.Compat.PlaySound("click")
  if ns.Gamepad and ns.Gamepad.ClearSelection then ns.Gamepad:ClearSelection() end
  self:LayoutPanes()
  self:Refresh()
  if ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() and not self.companionFocus then
    self:SelectInitialNode()
  end
  return true
end

------------------------------------------------------------------------
-- Tabs, Paging & Gamepad Input
------------------------------------------------------------------------

local TAB_ORDER = { "bags", "alts", "search", "settings" }

function Panel:SelectInitialNode()
  if not (self.frame and self.frame:IsShown() and ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive()) then
    return
  end
  if self.frame.pbPopup and self.frame.pbPopup:IsShown() and not self.frame.pbPopup._paClosing then
    local nodes = ns.Gamepad:CollectNodes(self.frame)
    if nodes[1] then ns.Gamepad:SelectNode(self.frame, nodes[1]) end
    return
  end
  if self.activeTab == "bags" and self.bagsUI and self.bagsUI.slots then
    local first = self.bagsUI.slots[1]
    if first and first.pbPadFocus and first:IsShown() then
      ns.Gamepad:SelectNode(self.frame, first)
      return
    end
  elseif self.activeTab == "alts" and self.altsUI then
    if self.selectedAlt and self.altsUI.altView then
      local first = self.altsUI.altView.slots and self.altsUI.altView.slots[1]
      local target = (first and first:IsShown()) and first or self.altsUI.altView.backBtn
      if target and target:IsVisible() then
        ns.Gamepad:SelectNode(self.frame, target)
        return
      end
    elseif self.altsUI.charListBox and self.altsUI.charListBox.rows then
      local first = self.altsUI.charListBox.rows[1]
      if first and first:IsShown() then
        ns.Gamepad:SelectNode(self.frame, first)
        return
      end
    end
  end
  local nodes = ns.Gamepad:CollectNodes(self.frame)
  if nodes[1] then ns.Gamepad:SelectNode(self.frame, nodes[1]) end
end

function Panel:SelectTab(tab)
  if tab ~= "bags" and tab ~= "alts" and tab ~= "search" and tab ~= "settings" then tab = "bags" end
  local prevTab = self.activeTab
  self._hoveredSlot = nil
  self._seenSeeded = false
  self:SetActionCursor(nil)
  self:CloseItemMenu(true)
  if self.reqUI and self.reqUI:IsShown() then self.reqUI:Close(true) end
  self.activeTab = tab
  if ns.Settings and ns.Settings.DisarmReset then ns.Settings:DisarmReset() end
  local isHero = (tab == "bags")
  local hasCurrs = (tab == "alts") and (#(ns.Compat.GetCurrencies()) > 0) or false
  if tab == "alts" then self.hasCurrencies = hasCurrs end
  if self.topBar then self.topBar:SetShown(isHero) end
  if self.heroOuter then self.heroOuter:SetShown(isHero) end
  if self.leftOuter then self.leftOuter:SetShown(not isHero) end
  if self.rightOuter then self.rightOuter:SetShown((not isHero) and (tab ~= "alts" or hasCurrs)) end
  if self.altsLeft then self.altsLeft:SetShown(tab == "alts") end
  if self.altsRight then self.altsRight:SetShown(tab == "alts" and hasCurrs) end
  if self.searchLeft then self.searchLeft:SetShown(tab == "search") end
  if self.searchRight then self.searchRight:SetShown(tab == "search") end
  if self.settingsLeft then self.settingsLeft:SetShown(tab == "settings") end
  if self.settingsRight then self.settingsRight:SetShown(tab == "settings") end
  self:LayoutPanes()
  self:Refresh()
  if self.frame and self.frame:IsShown() and prevTab ~= tab and ns.Anim then
    if ns.Anim.PlayPaneReveal then
      if tab == "bags" then
        if self.topBar then ns.Anim:PlayPaneReveal(self.topBar, false) end
      elseif tab == "alts" then
        if self.altsLeft then ns.Anim:PlayPaneReveal(self.altsLeft) end
        if hasCurrs and self.altsRight then ns.Anim:PlayPaneReveal(self.altsRight) end
      elseif tab == "search" then
        if self.searchLeft then ns.Anim:PlayPaneReveal(self.searchLeft) end
        if self.searchRight then ns.Anim:PlayPaneReveal(self.searchRight) end
      elseif tab == "settings" then
        if self.settingsLeft then ns.Anim:PlayPaneReveal(self.settingsLeft) end
        if self.settingsRight then ns.Anim:PlayPaneReveal(self.settingsRight) end
      end
    end
    if ns.Anim.PlayFlash then
      local activeTabBtn = (tab == "bags" and self.tabBags)
        or (tab == "alts" and self.tabAlts)
        or (tab == "search" and self.tabSearch)
        or (tab == "settings" and self.tabSettings)
      if activeTabBtn and activeTabBtn.flash then
        ns.Anim:PlayFlash(activeTabBtn.flash, 0.36, 0.16)
      end
    end
  end
  if self.frame then
    ns.Gamepad:ClearSelection()
    self:SelectInitialNode()
  end
end

function Panel:StepTab(delta)
  local idx = 1
  for i, t in ipairs(TAB_ORDER) do if t == self.activeTab then idx = i break end end
  idx = ((idx - 1 + delta) % #TAB_ORDER) + 1
  self:SelectTab(TAB_ORDER[idx])
end

function Panel:StepToolbar(delta)
  if self.activeTab ~= "bags" or not self.bagsUI then return end
  local ui = self.bagsUI
  -- Sequence matches left-to-right topBar order: 1..#CATEGORIES (All..Junk) + Sort, Stack, Junk, Group
  local seq = {}
  for i, c in ipairs(CATEGORIES) do
    seq[#seq + 1] = { kind = "cat", catKey = c.key, node = ui.catBtns[i] }
  end
  seq[#seq + 1] = { kind = "act", node = ui.utilSort }
  seq[#seq + 1] = { kind = "act", node = ui.utilStack }
  seq[#seq + 1] = { kind = "act", node = ui.utilJunk }
  seq[#seq + 1] = { kind = "act", node = ui.utilGroup }

  local cur = self.toolbarFocusIdx
  if not cur then
    local sel = ns.Gamepad.selectedNode
    for i, item in ipairs(seq) do
      if item.node == sel then cur = i break end
    end
  end
  if not cur then
    for i, c in ipairs(CATEGORIES) do
      if c.key == self.filterCat then cur = i break end
    end
    cur = cur or 1
  end

  local nextIdx = cur
  local target = nil
  for _ = 1, #seq do
    nextIdx = ((nextIdx - 1 + delta) % #seq) + 1
    local cand = seq[nextIdx]
    if cand and cand.node and not cand.node.pbDisabled then
      target = cand
      break
    end
  end
  if not target then return end

  self.toolbarFocusIdx = nextIdx
  ns.Compat.PlaySound("click")
  if target.kind == "cat" then
    self.filterCat = target.catKey
    if ns.Compat.InCombat() then self._pendingCombatRefresh = true end
    self:Refresh()
    if self.frame and ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() then
      local first = ui.slots and ui.slots[1]
      if first and first.pbPadFocus and first:IsShown() then
        ns.Gamepad:SelectNode(self.frame, first)
      elseif target.node and target.node:IsVisible() then
        ns.Gamepad:SelectNode(self.frame, target.node)
      end
    end
  elseif target.node and self.frame and target.node:IsVisible() then
    ns.Gamepad:SelectNode(self.frame, target.node)
  end
end

function Panel:PageStep(delta)
  if self.activeTab == "bags" then
    self:StepToolbar(delta)
  elseif self.activeTab == "alts" then
    if self.selectedAlt then
      self.altPageNum = math.max(1, (self.altPageNum or 1) + delta)
    else
      self.charListPage = math.max(1, (self.charListPage or 1) + delta)
    end
    ns.Compat.PlaySound("click")
    self:Refresh()
  elseif self.activeTab == "search" then
    self.searchGridPage = math.max(1, (self.searchGridPage or 1) + delta)
    ns.Compat.PlaySound("click")
    self:Refresh()
  end
end

function Panel:JumpPadZone()
  if not (self.frame and self.frame:IsShown()) then return false end
  if self:IsItemMenuOpen() then return true end
  local sel = ns.Gamepad.selectedNode
  local isDesc = ns.Gamepad.IsDescendantOf

  if self.activeTab == "bags" and self.bagsUI then
    local inTopBar = sel and self.topBar and type(isDesc) == "function" and isDesc(sel, self.topBar)
    if inTopBar then
      local target = nil
      for _, s in ipairs(self.bagsUI.slots or {}) do
        if s and s.pbPadFocus and s:IsVisible() then
          target = s
          break
        end
      end
      if not target and self.bagsHero and type(isDesc) == "function" then
        for _, n in ipairs(ns.Gamepad:CollectNodes(self.frame)) do
          if isDesc(n, self.bagsHero) then
            target = n
            break
          end
        end
      end
      if target then
        ns.Gamepad:SelectNode(self.frame, target)
        ns.Compat.PlaySound("click")
      end
      return true
    elseif self.topBar then
      local target = nil
      for _, b in ipairs(self.bagsUI.catBtns or {}) do
        if b and b.pbCatKey == self.filterCat and not b.pbDisabled and b:IsVisible() then
          target = b
          break
        end
      end
      if not target and type(isDesc) == "function" then
        for _, n in ipairs(ns.Gamepad:CollectNodes(self.frame)) do
          if isDesc(n, self.topBar) then
            target = n
            break
          end
        end
      end
      if target then
        ns.Gamepad:SelectNode(self.frame, target)
        ns.Compat.PlaySound("click")
      end
      return true
    end
  elseif self.activeTab == "alts" or self.activeTab == "search" or self.activeTab == "settings" then
    if self.leftOuter and self.rightOuter and type(isDesc) == "function" then
      local inRight = sel and isDesc(sel, self.rightOuter)
      local targetPane = inRight and self.leftOuter or self.rightOuter
      if targetPane and targetPane:IsVisible() then
        for _, n in ipairs(ns.Gamepad:CollectNodes(self.frame)) do
          if isDesc(n, targetPane) then
            ns.Gamepad:SelectNode(self.frame, n)
            ns.Compat.PlaySound("click")
            return true
          end
        end
      end
    end
  end
  return true
end

function Panel:OnPadButton(key)
  if self.reqUI and self.reqUI:IsShown() then
    local handled = self.reqUI:HandlePadButton(key)
    self:UpdatePromptBar()
    if handled then return true end
    return ns.Gamepad:Navigate(self.frame, key)
  end
  if key == "PAD2" then
    if self:IsItemMenuOpen() then
      self:CloseItemMenu()
      ns.Compat.PlaySound("click")
    elseif type(CursorHasItem) == "function" and CursorHasItem() then
      if type(ClearCursor) == "function" then pcall(ClearCursor) end
      ns.Compat.PlaySound("click")
      self:RequestRefresh()
    elseif ns.Engine:IsRunning() then
      ns.Engine:Stop(true)
    elseif self.activeTab == "bags" and ((self.searchText and self.searchText ~= "") or (self.filterCat and self.filterCat ~= "all") or self.filterBagID ~= nil) then
      self.filterCat = "all"
      self.filterBagID = nil
      self.toolbarFocusIdx = 1
      self.searchText = ""
      if self.bagsUI and self.bagsUI.searchEdit and (self.bagsUI.searchEdit:GetText() or "") ~= "" then
        self.bagsUI.searchEdit:SetText("")
      else
        if ns.Compat.InCombat() then self._pendingCombatRefresh = true end
        self:Refresh()
      end
      ns.Compat.PlaySound("click")
    elseif self.activeTab == "alts" and self.selectedAlt then
      self:ExitAltView()
    else
      self:Close()
    end
    return true
  elseif key == "PADLSHOULDER" then
    self:StepTab(-1)
    ns.Compat.PlaySound("click")
    return true
  elseif key == "PADRSHOULDER" then
    self:StepTab(1)
    ns.Compat.PlaySound("click")
    return true
  elseif key == "PADLTRIGGER" or key == "PADRTRIGGER" then
    local now = GetTime()
    if _G.PadSuiteFrameSwitchAt and (now - _G.PadSuiteFrameSwitchAt) < 0.12 then
      return true
    end
    local compKind = self:GetCompanionInfo()
    if compKind then
      _G.PadSuiteFrameSwitchAt = now
      self:SetCompanionFocus(true)
      ns.Compat.PlaySound("click")
      return true
    end
    return true
  elseif key == "PADLSTICK" then
    return self:JumpPadZone()
  elseif key == "PADRSTICKLEFT" then
    self:PageStep(-1)
    return true
  elseif key == "PADRSTICKRIGHT" then
    self:PageStep(1)
    return true
  elseif key == "PADRSTICKUP" or key == "PADRSTICKDOWN" then
    if self.activeTab == "bags" and self.bagsUI and self.bagsUI.gridScroll then
      local cur = self._gridScrollTarget or self.bagsUI.gridScroll:GetVerticalScroll() or 0
      self:SetGridScroll(cur + (key == "PADRSTICKUP" and -64 or 64))
      return true
    elseif self.activeTab == "alts" or self.activeTab == "search" then
      self:PageStep(key == "PADRSTICKUP" and -1 or 1)
      return true
    end
  elseif key == "PADRSTICK" then
    local now = GetTime()
    local compKind = self:GetCompanionInfo()
    if compKind then
      if not _G.PadSuiteFrameSwitchAt or (now - _G.PadSuiteFrameSwitchAt) >= 0.12 then
        _G.PadSuiteFrameSwitchAt = now
        self:SetCompanionFocus(true)
        ns.Compat.PlaySound("click")
      end
      return true
    elseif self.activeTab == "bags" then
      ns.Engine:StartSort()
      return true
    end
  elseif key == "PAD3" then
    -- Reached here only when [X] was NOT delegated to secure bridge (e.g. bank deposit or non-item node).
    local sel = ns.Gamepad.selectedNode
    if self.activeTab == "bags" and sel and sel.pbLiveSlot and sel.pbHasItem and sel.pbRec then
      if ns.Engine:ContextTransfer(sel.pbBag, sel.pbSlot) then
        self:RequestRefresh()
        return true
      end
    end
    return true
  elseif key == "PAD4" then
    local sel = ns.Gamepad.selectedNode
    if self.activeTab == "bags" and sel and sel.pbLiveSlot and sel.pbHasItem and sel.pbRec then
      self:OpenItemMenu(sel.pbRec, sel)
      ns.Compat.PlaySound("click")
      return true
    elseif (self.activeTab == "alts" or self.activeTab == "search") and sel and sel.pbEntry and self.reqUI then
      self:CloseItemMenu()
      self.reqUI:OpenRealmItemMenu(sel.pbEntry, sel)
      ns.Compat.PlaySound("click")
      return true
    end
  end
  return ns.Gamepad:Navigate(self.frame, key)
end

------------------------------------------------------------------------
-- Refresh & Chrome
------------------------------------------------------------------------

function Panel:UpdateClampInsets()
  local f = self.frame
  if not f or type(f.SetClampRectInsets) ~= "function" then return end
  local bottomPad = (self.promptBar and self.promptBar:IsShown()) and -44 or -6
  f:SetClampRectInsets(-44, 4, 4, bottomPad)
end

local function moveFadeStep(dt)
  local f = Panel.frame
  if not f or not f:IsShown() then
    return false
  end
  local target = Panel._moveFadeTarget or 1.0
  local cur = (type(f.GetAlpha) == "function" and tonumber(f:GetAlpha())) or 1.0
  local nxt = (ns.Anim and ns.Anim.StepExp) and ns.Anim:StepExp(cur, target, 18, dt) or target
  if math.abs(target - nxt) <= 0.005 then
    f:SetAlpha(target)
    return false
  end
  f:SetAlpha(nxt)
  return true
end

function Panel:SyncMoveFadeIcons()
  local keepCrisp = (not ns.db or ns.db.dontFadeItemIcons ~= false)
    and (not ns.db or ns.db.fadeWhenMoving ~= false)
  if self.bagsUI and self.bagsUI.allSlots then
    for _, s in ipairs(self.bagsUI.allSlots) do
      local hasItem = (s.pbHasItem == true)
      local skin = s.pbSkin
      if type(skin) == "table" and type(skin.SetIgnoreParentAlpha) == "function" then
        pcall(skin.SetIgnoreParentAlpha, skin, keepCrisp and hasItem)
      elseif type(s.pbIcon) == "table" and type(s.pbIcon.SetIgnoreParentAlpha) == "function" then
        pcall(s.pbIcon.SetIgnoreParentAlpha, s.pbIcon, keepCrisp and hasItem)
      end
    end
  end
  local function applySimpleSlots(list)
    if type(list) ~= "table" then return end
    for _, s in ipairs(list) do
      if type(s) == "table" and type(s.SetIgnoreParentAlpha) == "function" then
        local has = s:IsShown() and (s.pbItem ~= nil or s.pbRec ~= nil)
        pcall(s.SetIgnoreParentAlpha, s, keepCrisp and has)
      end
    end
  end
  if self.altsUI and self.altsUI.altView then
    applySimpleSlots(self.altsUI.altView.slots)
  end
  if self.searchUI then
    applySimpleSlots(self.searchUI.slots)
  end
end

function Panel:UpdateMoveFade(instant)
  local f = self.frame
  if not f or type(f.SetAlpha) ~= "function" then return end
  self:SyncMoveFadeIcons()
  local enabled = not ns.db or ns.db.fadeWhenMoving ~= false
  local pct = math.max(5, math.min(85, tonumber(ns.db and ns.db.fadeWhenMovingPct) or 30))
  local fadeAlpha = math.max(0.15, math.min(0.95, 1.0 - (pct / 100)))
  self._moveFadeAlpha = fadeAlpha
  local moving = ns.isPlayerMoving == true
  if not moving and type(IsPlayerMoving) == "function" then
    local okM, m = pcall(IsPlayerMoving)
    if okM and m == true then moving = true end
  end
  local target = (enabled and moving) and fadeAlpha or 1.0
  self._moveFadeTarget = target
  if instant or not f:IsShown() then
    if ns.Anim and ns.Anim.Unregister then ns.Anim:Unregister("moveFade") end
    f:SetAlpha(target)
    return
  end
  local cur = (type(f.GetAlpha) == "function" and tonumber(f:GetAlpha())) or 1.0
  if math.abs(target - cur) < 0.005 then
    if ns.Anim and ns.Anim.Unregister then ns.Anim:Unregister("moveFade") end
    f:SetAlpha(target)
  elseif ns.Anim and ns.Anim.Register then
    ns.Anim:Register("moveFade", moveFadeStep)
  else
    f:SetAlpha(target)
  end
end

function Panel:ApplySettings()
  local f = self.frame
  if not f or not ns.db then return end
  local scale = math.max(0.75, math.min(1.35, (tonumber(ns.db.panelScale) or 100) / 100))
  f:SetScale(scale)
  if self.reqUI and self.reqUI.SyncScale then self.reqUI:SyncScale() end
  if ns.Compat and ns.Compat.ApplyTheme then ns.Compat.ApplyTheme() end
  self:UpdateMoveFade(false)
  if self.bagsUI and self.bagsUI.inspector and not self.inspectedItem then
    self:UpdateInspector(nil)
  end
  if not self.showingBlizzard then
    self:SuppressBlizzardBags(ns.db.enabled and ns.db.replaceBlizzard ~= false)
  end
  self.stableCfgSig = nil
  self:LayoutPanes()
  self:UpdateChrome()
  self:UpdatePromptBar()
  self:UpdateClampInsets()
end

local function paintSideTab(btn, active, baseY)
  if not btn then return end
  btn.pbIsActive = (active == true)
  btn:ClearAllPoints()
  if active then
    btn:SetSize(42, 38)
    btn:SetPoint("TOPRIGHT", btn:GetParent(), "TOPLEFT", 2, baseY + 1)
    if type(btn.SetBackdropColor) == "function" then
      btn:SetBackdropColor(unpack(COLOR.hotBg))
      btn:SetBackdropBorderColor(unpack(COLOR.hotBd))
    end
    if btn.icon then
      btn.icon:SetSize(24, 24)
      btn.icon:SetAlpha(1.0)
    end
    if btn.accentBar then btn.accentBar:Show() end
  else
    btn:SetSize(36, 36)
    btn:SetPoint("TOPRIGHT", btn:GetParent(), "TOPLEFT", 2, baseY)
    if type(btn.SetBackdropColor) == "function" then
      btn:SetBackdropColor(unpack(COLOR.rowBg))
      btn:SetBackdropBorderColor(unpack(COLOR.rowBd))
    end
    if btn.icon then
      btn.icon:SetSize(22, 22)
      btn.icon:SetAlpha(0.78)
    end
    if btn.accentBar then btn.accentBar:Hide() end
  end
end

function Panel:OnInputModeChanged()
  if not self.frame then return end
  local isPad = ns.Compat.IsGamepadMode()
  self._lastPadMode = isPad
  if not isPad then
    if self.bagsUI and self.bagsUI.allSlots then
      for _, s in ipairs(self.bagsUI.allSlots) do
        if type(s.pbActionBadge) == "table" then
          s.pbActionBadge:Hide()
          if self._syncReqBadgeForAction then self._syncReqBadgeForAction(s) end
        end
      end
    end
    if self.companionFocus then
      self.companionFocus = false
      if self.compReturnCatcher and self.compReturnCatcher:IsShown() then
        if not ns.Compat.InCombat() and type(self.compReturnCatcher.EnableGamePadButton) == "function" then
          pcall(self.compReturnCatcher.EnableGamePadButton, self.compReturnCatcher, false)
        end
        self.compReturnCatcher:Hide()
      end
    end
    self.frame.pbPadActive = true
    if ns.Gamepad then
      ns.Gamepad:ClearSelection()
      ns.Gamepad:SyncFramePad()
    end
  else
    self._hoveredSlot = nil
    self:SetActionCursor(nil)
    if GameTooltip and GameTooltip:IsShown() then GameTooltip:Hide() end
  end
  self:UpdateInputHints()
  if self.frame:IsShown() then
    self:Refresh()
    if isPad and ns.Gamepad then
      ns.Gamepad:SyncFramePad()
      if self.frame.pbPadActive ~= false and not self.companionFocus then
        self:SelectInitialNode()
      end
    end
  end
end

function Panel:UpdateInputHints()
  if not self.frame then return end
  self:UpdateChrome()
  self:UpdateTrayText()
  self:UpdatePromptBar()
  self:RefreshHoveredCursor()
  self:SyncMoveFadeIcons()
  if self.activeTab == "bags" and self.bagsUI then
    self:LayoutPanes()
    self:UpdateInspector(self.inspectedItem)
  end
end

function Panel:UpdateChrome()
  if not self.frame then return end
  local showPad = ns.Compat.ShouldShowGamepadHints()
  local inCombat = ns.Compat.InCombat()
  local titleStr = self.activeTab == "alts" and ns.L("titleAlts")
    or (self.activeTab == "search" and ns.L("titleSearch")
    or (self.activeTab == "settings" and ns.L("titleSettings") or ns.L("titleBags")))
  if type(self.frame.SetTitle) == "function" then self.frame:SetTitle(titleStr)
  elseif type(self.frame.TitleText) == "table" then self.frame.TitleText:SetText(titleStr) end
  ns.Fonts:ApplyTitle(self.frame)

  if self.focusGlow then
    self.focusGlow:SetShown(ns.Compat.IsGamepadMode() and not inCombat and self.frame.pbPadActive ~= false and not self.companionFocus)
  end
  if type(self.frame.CloseButton) == "table" then
    self.frame.CloseButton:SetShown((not ns.Compat.IsGamepadMode()) or inCombat)
  end

  paintSideTab(self.tabBags, self.activeTab == "bags", -84)
  paintSideTab(self.tabAlts, self.activeTab == "alts", -128)
  paintSideTab(self.tabSearch, self.activeTab == "search", -172)
  paintSideTab(self.tabSettings, self.activeTab == "settings", -216)

  if self.lbGlyph and self.rbGlyph then
    if showPad then
      self.lbGlyph:SetText(ns.Compat.KeyGlyph("PADLSHOULDER", 22))
      self.rbGlyph:SetText(ns.Compat.KeyGlyph("PADRSHOULDER", 22))
      self.lbGlyph:ClearAllPoints()
      self.lbGlyph:SetPoint("BOTTOM", self.tabBags, "TOP", 0, 4)
      self.rbGlyph:ClearAllPoints()
      self.rbGlyph:SetPoint("TOP", self.tabSettings, "BOTTOM", 0, -4)
      self.lbGlyph:Show()
      self.rbGlyph:Show()
    else
      self.lbGlyph:Hide()
      self.rbGlyph:Hide()
    end
  end
end

function Panel:UpdateTrayText()
  if not self.tray then return end
  local eng = ns.Engine
  local running = eng:IsRunning()
  local isSet = self.activeTab == "settings"
  local hasPadBank = type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.Toggle) == "function"

  local resetArmed = ns.Settings and ns.Settings.IsResetArmed and ns.Settings:IsResetArmed() or false
  local hideStatsForReset = (not running) and isSet and resetArmed

  local totalReqs = (ns.Requests and ns.Requests.GetTotalCount and ns.Requests:GetTotalCount()) or 0
  local ful = (totalReqs > 0 and ns.Requests and ns.Requests.GetCurrentCharFulfillment) and ns.Requests:GetCurrentCharFulfillment() or nil
  local holdBag = (ful and ful.totalBagTypes) or 0
  local holdBank = (ful and ful.totalBankTypes) or 0
  local showReqBtn = (not running) and (not isSet) and (totalReqs > 0)

  self.tray.bar:SetShown(running)
  self.tray.stopBtn:SetShown(running)
  if self.tray.statsLeft then self.tray.statsLeft:SetShown((not running) and (not hideStatsForReset)) end
  if self.tray.statsRight then self.tray.statsRight:SetShown((not running) and (not hideStatsForReset)) end
  self.tray.status:SetShown(not running)
  self.tray.blizzBtn:SetShown(not running)
  self.tray.resetBtn:SetShown((not running) and isSet)
  self.tray.bankBtn:SetShown((not running) and (not isSet) and hasPadBank)
  if self.tray.reqBtn then
    self.tray.reqBtn:ClearAllPoints()
    self.tray.reqBtn:SetPoint("RIGHT", hasPadBank and self.tray.bankBtn or self.tray.blizzBtn, "LEFT", -4, 0)
    self.tray.reqBtn:SetShown(showReqBtn)
    if showReqBtn then
      local fs = (ns.Fonts and tonumber(ns.Fonts.fontUserScale)) or 1
      local digits = #tostring(totalReqs)
      local reqW = math.max(46, math.ceil((44 + math.max(0, digits - 1) * 7) * math.max(1.0, fs)))
      self.tray.reqBtn:SetWidth(reqW)
      local cHex = (holdBag > 0 or holdBank > 0) and "6ef282" or "5ce1ff"
      self.tray.reqBtn:SetText(ns.Compat.IconMarkup("Interface\\Icons\\INV_Letter_15", 13) .. " |cff" .. cHex .. tostring(totalReqs) .. "|r")
      if holdBag > 0 or holdBank > 0 then
        self.tray.reqBtn.pbTip = ns.L("reqTrayHoldTip", holdBag, holdBank)
      else
        self.tray.reqBtn.pbTip = ns.L("reqTrayManageTip", totalReqs)
      end
    end
  end

  local rightAnchor = isSet and self.tray.resetBtn
    or (showReqBtn and self.tray.reqBtn
    or (hasPadBank and self.tray.bankBtn or self.tray.blizzBtn))
  if self.tray.statsRight then
    self.tray.statsRight:ClearAllPoints()
    self.tray.statsRight:SetPoint("RIGHT", rightAnchor, "LEFT", -10, 0)
  end
  self.tray.status:ClearAllPoints()
  if (not hideStatsForReset) and self.tray.statsLeft and self.tray.statsRight then
    self.tray.status:SetPoint("LEFT", self.tray.statsLeft, "RIGHT", 10, 0)
    self.tray.status:SetPoint("RIGHT", self.tray.statsRight, "LEFT", -10, 0)
  else
    self.tray.status:SetPoint("LEFT", 10, 0)
    self.tray.status:SetPoint("RIGHT", rightAnchor, "LEFT", -8, 0)
  end

  if running then
    local pct = eng:GetProgress()
    local barInstant = (not self._trayBarWasShown) or (pct <= 0)
    self._trayBarWasShown = true
    if ns.Anim and ns.Anim.SetBarValue then
      ns.Anim:SetBarValue(self.tray.bar, pct, barInstant)
    else
      self.tray.bar:SetValue(pct)
    end
    self.tray.bar.text:SetText(eng.statusText or "")
    self.tray.stopBtn:SetText(ns.L("actStop"))
    return
  elseif self._trayBarWasShown then
    self._trayBarWasShown = false
    if ns.Anim and ns.Anim.SetBarValue then
      ns.Anim:SetBarValue(self.tray.bar, 0, true)
    else
      self.tray.bar:SetValue(0)
    end
  end

  self.tray.resetBtn:SetText(resetArmed and ns.L("resetArmedBtn") or ns.L("btnReset"))
  self.tray.blizzBtn:SetText(ns.Compat.IconMarkup("Interface\\Icons\\INV_Misc_Gear_01", 15))
  self.tray.blizzBtn.pbTip = ns.L("btnBlizzardUI")
  self.tray.bankBtn:SetText(ns.Compat.IconMarkup("Interface\\Icons\\INV_Box_01", 15))
  self.tray.bankBtn.pbTip = ns.L("btnBank")

  if isSet then
    if resetArmed then
      self.tray.status:SetText(ns.L("resetArmedMsg"))
      self.tray.status:SetTextColor(unpack(COLOR.red))
    else
      self.tray.status:SetText("")
    end
  elseif type(CursorHasItem) == "function" and CursorHasItem() then
    local G = ns.Compat.KeyGlyph
    local cursorMsg = ns.Compat.ShouldShowGamepadHints()
      and ns.L("statusCursorActivePad", G("PAD1", 14), G("PAD2", 14))
      or ns.L("statusCursorActiveMKB")
    self.tray.status:SetText(cursorMsg)
    self.tray.status:SetTextColor(unpack(COLOR.gold))
  elseif self.hoverTip then
    self.tray.status:SetText(self.hoverTip)
    self.tray.status:SetTextColor(0.92, 0.88, 0.78)
  elseif eng.lastSummary then
    self.tray.status:SetText(eng.lastSummary)
    self.tray.status:SetTextColor(0.68, 0.94, 0.70)
  else
    if (holdBag > 0 or holdBank > 0) and self.activeTab == "bags" then
      self.tray.status:SetText(ns.Compat.IconMarkup("Interface\\Icons\\INV_Letter_15", 12) .. " |cff6ef282" .. ns.L("reqTrayHoldShort", holdBag, holdBank) .. "|r")
      self.tray.status:SetTextColor(0.45, 0.94, 0.50)
    elseif ns.Compat.ShouldShowMouseHints() then
      self.tray.status:SetText((self.activeTab == "search" or (self.activeTab == "alts" and self.selectedAlt ~= nil)) and ns.L("hintMouseSearchReq") or ns.L("hintMouseMenu"))
      self.tray.status:SetTextColor(unpack(COLOR.muted))
    else
      self.tray.status:SetText("")
      self.tray.status:SetTextColor(unpack(COLOR.muted))
    end
  end
end

function Panel:UpdatePromptBar()
  if not self.promptBar then return end
  if not ns.Compat.ShouldShowGamepadHints() then
    self.promptBar:Hide()
    self:UpdateClampInsets()
    return
  end
  local compKind, compName = self:GetCompanionInfo()
  -- When PadBank is open AND currently focused, hide PadBag's prompt bar so only the active window shows prompts!
  if self.frame and self.frame.pbPadActive == false and (compKind == "padbank" or compKind == "padmail") then
    self.promptBar:Hide()
    self:UpdateClampInsets()
    return
  end
  self.promptBar:Show()
  self:UpdateClampInsets()
  local G = ns.Compat.KeyGlyph
  local trigPair = G("PADLTRIGGER", 20) .. "/" .. G("PADRTRIGGER", 20)
  if self.companionFocus and compName then
    self.promptBar.text:SetText(ns.L("companionFocusBanner", compName, trigPair))
  elseif self.reqUI and self.reqUI:IsShown() then
    if self.reqUI.mode == "qty" then
      self.promptBar.text:SetText(ns.L("reqHintQtyPad", G("PAD1", 22), G("PAD2", 22)))
    elseif self.reqUI.mode == "manager" then
      if self.reqUI.mgrTab == "mine" then
        self.promptBar.text:SetText(ns.L("reqMgrHintPad", G("PAD1", 22), G("PAD4", 22), G("PAD2", 22)))
      else
        self.promptBar.text:SetText(ns.L("reqMgrHintOthersPad", G("PAD4", 22), G("PAD2", 22)))
      end
    else
      self.promptBar.text:SetText(ns.L("hintMenu", G("PAD1", 22), G("PAD2", 22)))
    end
  elseif self:IsItemMenuOpen() then
    self.promptBar.text:SetText(ns.L("hintMenu", G("PAD1", 22), G("PAD2", 22)))
  elseif self.activeTab == "bags" then
    local ctx = ns.Compat.GetInteractionContext()
    local xLbl = ctx == "merchant" and ns.L("menuSell")
      or (ctx == "bank" and ns.L("menuDeposit")
      or (ctx == "mail" and ns.L("menuAttach") or ns.L("hintUse")))
    if compName then
      self.promptBar.text:SetText(ns.L("hintBagsBank", G("PAD1", 22), G("PAD3", 22), xLbl, G("PAD4", 22), trigPair, compName, G("PAD2", 22)))
    else
      self.promptBar.text:SetText(ns.L("hintBags", G("PAD1", 22), G("PAD3", 22), xLbl, G("PAD4", 22), G("PADRSTICK", 20), G("PAD2", 22)))
    end
  elseif self.activeTab == "alts" or self.activeTab == "search" then
    self.promptBar.text:SetText(ns.L("hintAltsReq", G("PAD1", 22), G("PAD4", 22), G("PADLSHOULDER", 22), G("PADRSHOULDER", 22), G("PAD2", 22)))
  else
    self.promptBar.text:SetText(ns.L("hintSettings", G("PAD1", 22), G("PADDLEFT", 18), G("PADDRIGHT", 18), G("PAD2", 22)))
  end
end

function Panel:RefreshCooldowns()
  if not (self.frame and self.frame:IsShown() and self.activeTab == "bags" and self.bagsUI) then return end
  for _, s in ipairs(self.bagsUI.slots or {}) do
    if s.pbCooldown and s.pbHasItem and s.pbBag ~= nil and s.pbSlot ~= nil then
      local cdStart, cdDur, cdEn = ns.Compat.GetBagItemCooldown(s.pbBag, s.pbSlot)
      if cdEn and cdEn ~= 0 and (cdStart or 0) > 0 and (cdDur or 0) > 0 then
        s.pbCooldown:SetCooldown(cdStart, cdDur)
        s.pbCooldown:Show()
      else
        s.pbCooldown:Hide()
      end
    end
  end
end

function Panel:RefreshSlotLock(bag, slot)
  if not (self.frame and self.frame:IsShown() and self.activeTab == "bags" and self.bagsUI) then return end
  local ui = self.bagsUI
  local function syncSlot(s)
    if not s or not s.pbHasItem or not s.pbRec or s.pbBag == nil or s.pbSlot == nil then return end
    local info = ns.Compat.GetBagItemInfo(s.pbBag, s.pbSlot)
    local locked = (info and info.locked == true) or false
    if s.pbRec.locked ~= locked then
      s.pbRec.locked = locked
      if s.pbIcon then
        s.pbIcon:SetDesaturated(locked or (s.pbTintMono == true))
        s.pbIcon:SetAlpha(locked and 0.55 or 1.0)
      end
    end
  end
  if bag ~= nil and slot ~= nil then
    local map = ui.bagSlotMap and ui.bagSlotMap[tonumber(bag) or bag]
    local s = map and map[tonumber(slot) or slot]
    if s and s:IsShown() then syncSlot(s) end
  else
    for _, s in ipairs(ui.slots or {}) do
      syncSlot(s)
    end
  end
end

function Panel:RefreshMoney(money)
  if not (self.frame and self.frame:IsShown()) then return end
  local cur = tonumber(money) or (type(GetMoney) == "function" and GetMoney()) or 0
  if self.tray and self.tray.statsRight then
    self.tray.statsRight:SetText(ns.Compat.FormatMoney(cur))
    self.tray.statsRight:SetTextColor(unpack(COLOR.cream))
  end
  if self.activeTab == "alts" then
    self:RequestRefresh()
  end
end

function Panel:RefreshCursorUI()
  if not (self.frame and self.frame:IsShown()) then return end
  if self.activeTab == "bags" and self.bagsUI then
    self:UpdateInspector(self.inspectedItem)
  end
  self:RefreshHoveredCursor()
  self:UpdateTrayText()
end

function Panel:RequestRefresh()
  if not (self.frame and self.frame:IsShown()) then return end
  if self._refreshQueued then return end
  if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
    self._refreshQueued = true
    C_Timer.After(0, function()
      Panel._refreshQueued = false
      if Panel.frame and Panel.frame:IsShown() then Panel:Refresh() end
    end)
  else
    self:Refresh()
  end
end

function Panel:Refresh()
  if not self.frame then return end
  self._refreshQueued = false

  local tab = self.activeTab or "bags"
  local showPad = ns.Compat.ShouldShowGamepadHints()

  local entries, stats
  if tab == "bags" then
    local showEmpty = not ns.db or ns.db.showEmptySlots ~= false
    entries, stats = ns.Engine:Scan(self.filterBagID, self.filterCat, self.searchText, showEmpty)
  end
  local money = (type(GetMoney) == "function" and GetMoney()) or 0

  -- Bottom summary stats (moved from top into the unified bottom footer!)
  if self.tray and self.tray.statsRight then
    self.tray.statsRight:SetText(ns.Compat.FormatMoney(money))
    self.tray.statsRight:SetTextColor(unpack(COLOR.cream))
  end

  if tab == "settings" then
    local chars = ns.GetRealmCharacters()
    if self.tray and self.tray.statsLeft then
      self.tray.statsLeft:SetText(string.format("|cffffd200PadBag|r v%s   |cffc8bca6%s|r   %s |cff5ceb6b%d|r",
        ns.VERSION, ns.RealmKey(), ns.Compat.IconMarkup("Interface\\Icons\\INV_Misc_GroupLooking", 13), #chars))
    end
    if self.settingsView then self.settingsView:Refresh() end
    self:UpdateChrome()
    self:UpdateTrayText()
    self:UpdatePromptBar()
    return
  elseif tab == "alts" or tab == "search" then
    local chars, totalGold = ns.GetRealmCharacters()
    if self.tray and self.tray.statsLeft then
      self.tray.statsLeft:SetText(string.format("%s |cffe2be68%d|r    %s",
        ns.Compat.IconMarkup("Interface\\Icons\\INV_Misc_GroupLooking", 14), #chars, ns.Compat.FormatMoney(totalGold)))
    end
  else
    local parts = {}
    local freeColor = stats.freeSlots == 0 and "ff5550" or (stats.freeSlots <= 5 and "ffad2e" or "5ceb6b")
    parts[#parts + 1] = string.format("%s %d/%d (|cff%s%d|r)",
      ns.Compat.IconMarkup("Interface\\Icons\\INV_Misc_Bag_08", 13), stats.usedSlots, stats.totalSlots, freeColor, stats.freeSlots)
    if stats.reagentTotal > 0 then
      parts[#parts + 1] = string.format("%s |cff88ccff%d/%d|r",
        ns.Compat.IconMarkup("Interface\\Icons\\INV_Misc_Bag_10_Blue", 13), stats.reagentTotal - stats.reagentFree, stats.reagentTotal)
    end
    if stats.junkCount > 0 then
      parts[#parts + 1] = string.format("%s %s",
        ns.Compat.IconMarkup("Interface\\Icons\\INV_Misc_Coin_02", 13), ns.Compat.FormatMoneyCompact(stats.junkValue))
    end
    local ctx = ns.Compat.GetInteractionContext()
    if ctx then
      parts[#parts + 1] = "|cff5ceb6b[" .. ns.L("ctx_" .. ctx) .. "]|r"
    end
    if self.tray and self.tray.statsLeft then
      self.tray.statsLeft:SetText(table.concat(parts, "   "))
    end
  end

  if tab == "bags" then
    local ui = self.bagsUI
    ui.searchBox.placeholder:SetText(ns.L("searchPlaceholder"))

    local function applyToolBtnVisual(b, disabled, bg, bd, showActiveBar)
      b.pbDisabled = (disabled == true)
      b.pbDimmed = (disabled == true)
      if disabled then
        b.pbBaseBg = COLOR.rowBg
        b.pbBaseBd = COLOR.rowBd
        if b.icon then
          if type(b.icon.SetDesaturated) == "function" then b.icon:SetDesaturated(true) end
          b.icon:SetVertexColor(0.55, 0.55, 0.55, 0.72)
          b.icon:SetAlpha(0.72)
        end
        if b.activeBar then b.activeBar:Hide() end
        b:SetAlpha(0.45)
      else
        b.pbBaseBg = bg or COLOR.rowBg
        b.pbBaseBd = bd or COLOR.rowBd
        if b.icon then
          if type(b.icon.SetDesaturated) == "function" then b.icon:SetDesaturated(false) end
          b.icon:SetVertexColor(1, 1, 1, 1)
          b.icon:SetAlpha(showActiveBar and 1.0 or 0.92)
        end
        if b.activeBar then b.activeBar:SetShown(showActiveBar == true) end
        b:SetAlpha(1.0)
      end
      if type(b.SetBackdropColor) == "function" then
        b:SetBackdropColor(unpack(b.pbBaseBg))
        b:SetBackdropBorderColor(unpack(b.pbBaseBd))
      end
    end

    -- TopBar Category Filter icon pills with live count badges (active underline glides smoothly via ui.catUnderline)
    local catCounts = (stats and stats.catCounts) or {}
    for _, b in ipairs(ui.catBtns) do
      local active = (self.filterCat == b.pbCatKey)
      local cnt = tonumber(catCounts[b.pbCatKey]) or 0
      local disabled = (cnt == 0) and (not active)
      b.pbTip = string.format("%s (%d)", ns.L(b.pbLabelKey), cnt)
      applyToolBtnVisual(b, disabled,
        active and COLOR.hotBg or COLOR.rowBg,
        active and COLOR.hotBd or COLOR.rowBd,
        false)
      if b.icon and active and not disabled then b.icon:SetAlpha(1.0) end
      if b.badge then
        if cnt > 0 then
          b.badge:SetText(tostring(cnt))
          b.badge:SetTextColor(unpack(disabled and { 0.54, 0.52, 0.48, 1 } or (active and COLOR.gold or COLOR.cream)))
          b.badge:ClearAllPoints()
          b.badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 3)
          b.badge:Show()
          if b.icon then
            b.icon:ClearAllPoints()
            b.icon:SetPoint("CENTER", -3, 1)
          end
        else
          b.badge:Hide()
          if b.icon then
            b.icon:ClearAllPoints()
            b.icon:SetPoint("CENTER", 0, 1)
          end
        end
      end
    end

    -- Dynamic Combat-Safe Permanent Slot Grid (ALL slots visible at once, optional Category Grouping in All view!)
    local displayEntries = entries
    local groups = nil
    if ns.db and ns.db.groupByCategory == true and self.filterCat == "all" and #entries > 0 then
      groups, displayEntries = buildCategoryGroups(entries)
    end
    self:LayoutPanes(displayEntries, groups)
    local ctx = ns.Compat.GetInteractionContext()
    local panelVisible = self.frame and self.frame:IsShown()
    local engRunning = ns.Engine and ns.Engine:IsRunning()
    local filterSig = tostring(self.filterCat) .. ":" .. tostring(self.filterBagID) .. ":" .. tostring(self.searchText) .. ":" .. tostring(ns.db and ns.db.groupByCategory == true)
    if self._seenFilterSig ~= filterSig then
      self._seenFilterSig = filterSig
      self._seenSeeded = false
    end
    if engRunning then
      self._seenSeeded = false
    end
    local seenID = self._seenSlotID
    local seenCnt = self._seenSlotCount
    local canPlayLootFX = panelVisible and self._seenSeeded and (not engRunning) and (self.slotFX ~= nil) and (seenID ~= nil)

    for _, rec in ipairs(displayEntries) do
      local s = ui.getBagSlot and ui.getBagSlot(rec.bag, rec.slot) or nil
      if s and s._pbLayoutGen == self._layoutGen then
        local skin = s.pbSkin or s
        s.pbRec = rec
        s.pbBag = rec.bag
        s.pbSlot = rec.slot
        s.pbHasItem = not rec.empty
        s.pbDimmed = false
        s.pbPadFocus = true
        local sk = (tonumber(rec.bag) or 0) * 64 + (tonumber(rec.slot) or 0)

        if not rec.empty then
          if canPlayLootFX then
            local prevID = seenID[sk]
            local prevCnt = seenCnt[sk] or 0
            local newCnt = tonumber(rec.count) or 1
            if prevID ~= rec.itemID or newCnt > prevCnt then
              local qr, qg, qb = ns.Compat.GetItemQualityColor(rec.quality or 1)
              self.slotFX:Play(s.pbOverlayHost or s, qr or 1.0, qg or 0.85, qb or 0.30, "loot")
            end
          end
          if seenID then
            seenID[sk] = rec.itemID
            seenCnt[sk] = tonumber(rec.count) or 1
          end
          s.pbIcon:SetTexture(rec.icon)
          local tintKind, tintR, tintG, tintB, tintMono = ns.Compat.GetBagItemIconTint(rec.bag, rec.slot, rec)
          s.pbTintMono = (tintMono == true)
          if tintKind then
            s.pbIcon:SetDesaturated((rec.locked == true) or (tintMono == true))
            s.pbIcon:SetVertexColor(tintR, tintG, tintB, 1.0)
          else
            s.pbIcon:SetDesaturated(rec.locked == true)
            s.pbIcon:SetVertexColor(1.0, 1.0, 1.0, 1.0)
          end
          s.pbIcon:SetAlpha(rec.locked and 0.55 or 1.0)
          s.pbIcon:Show()
          s.pbCount:SetText(rec.count > 1 and tostring(rec.count) or "")
          if ns.db and ns.db.showItemLevel ~= false and rec.ilvl and rec.ilvl > 1 then
            s.pbIlvl:SetText(tostring(rec.ilvl))
          else
            s.pbIlvl:SetText("")
          end
          if rec.isQuest then
            s.pbBadge:SetText("|cffffd200!|r")
          elseif ns.Engine:IsJunkSellable(rec) then
            s.pbBadge:SetText("|TInterface\\MoneyFrame\\UI-CopperIcon:11:11:0:0|t")
          else
            s.pbBadge:SetText("")
          end
          if s.pbCooldown then
            local cdStart, cdDur, cdEn = ns.Compat.GetBagItemCooldown(rec.bag, rec.slot)
            if cdEn and cdEn ~= 0 and (cdStart or 0) > 0 and (cdDur or 0) > 0 then
              s.pbCooldown:SetCooldown(cdStart, cdDur)
              s.pbCooldown:Show()
            else
              s.pbCooldown:Hide()
            end
          end
          if type(skin.SetBackdropColor) == "function" then
            skin:SetBackdropColor(unpack(COLOR.slotBg))
            if tintKind == "known" then
              skin:SetBackdropBorderColor(tintR, tintG, tintB, 1.0)
            else
              skin:SetBackdropBorderColor(qualityBorder(rec.quality))
            end
          end
          self:UpdateSlotOverlays(s, rec)
          if ns.Requests and ns.Requests.UpdateBadge then
            local bindState = ns.Compat.GetBagItemBindState(rec.bag, rec.slot, rec.isBound, rec.bindType, rec.link)
            ns.Requests:UpdateBadge(s, rec.itemID, rec.name, "live", bindState == "soulbound", rec.link)
          end
          s._pbHadOverlay = true
        else
          if seenID then
            seenID[sk] = nil
            seenCnt[sk] = 0
          end
          s.pbTintMono = false
          s.pbIcon:SetVertexColor(1.0, 1.0, 1.0, 1.0)
          s.pbIcon:SetDesaturated(false)
          s.pbIcon:Hide()
          s.pbCount:SetText("")
          s.pbIlvl:SetText("")
          s.pbBadge:SetText("")
          if s.pbCooldown then s.pbCooldown:Hide() end
          if type(skin.SetBackdropColor) == "function" then
            skin:SetBackdropColor(unpack(COLOR.emptyBg))
            skin:SetBackdropBorderColor(unpack(COLOR.emptyBd))
          end
          if s._pbHadOverlay then
            self:UpdateSlotOverlays(s, nil)
            s._pbHadOverlay = false
          end
          if ns.Requests and ns.Requests.UpdateBadge then
            ns.Requests:UpdateBadge(s, nil)
          end
        end
        if skin and skin ~= s then skin:SetAlpha(1.0) end
        s:SetAlpha(1.0)
      end
    end
    if panelVisible and not engRunning then
      self._seenSeeded = true
    end

    -- TopBar Utility Action icon buttons (greyed out whenever an action isn't currently usable/needed)
    local inCombat = ns.Compat.InCombat()
    local engBusy = ns.Engine:IsRunning()
    local groupedOn = (ns.db and ns.db.groupByCategory == true)
    local groupDisabled = (self.filterCat ~= "all") or ((stats.usedSlots or 0) == 0)
    applyToolBtnVisual(ui.utilGroup, groupDisabled,
      groupedOn and COLOR.hotBg or COLOR.rowBg,
      groupedOn and COLOR.hotBd or COLOR.rowBd,
      groupedOn and (not groupDisabled))
    ui.utilGroup.pbTip = ns.L("setGroupByCategory")

    local canSort = (not inCombat) and (not engBusy) and ns.Engine:NeedsSort()
    applyToolBtnVisual(ui.utilSort, not canSort, COLOR.rowBg, COLOR.rowBd, false)
    ui.utilSort.pbTip = ns.L("actSortBagsTip")

    local atVendor = (ctx == "merchant")
    local junkCount = stats.junkCount or 0
    local canSellJunk = atVendor and (junkCount > 0) and (not inCombat) and (not engBusy)
    applyToolBtnVisual(ui.utilJunk, not canSellJunk,
      canSellJunk and COLOR.hotBg or COLOR.rowBg,
      canSellJunk and COLOR.hotBd or COLOR.rowBd,
      false)
    if ui.utilJunk.badge then
      if junkCount > 0 then
        ui.utilJunk.badge:SetText(tostring(junkCount))
        ui.utilJunk.badge:SetTextColor(unpack(canSellJunk and COLOR.gold or { 0.54, 0.52, 0.48, 1 }))
        ui.utilJunk.badge:ClearAllPoints()
        ui.utilJunk.badge:SetPoint("RIGHT", ui.utilJunk, "RIGHT", -3, 0)
        ui.utilJunk.badge:Show()
        ui.utilJunk.icon:ClearAllPoints()
        ui.utilJunk.icon:SetPoint("LEFT", ui.utilJunk, "LEFT", 4, 0)
      else
        ui.utilJunk.badge:Hide()
        ui.utilJunk.icon:ClearAllPoints()
        ui.utilJunk.icon:SetPoint("CENTER", 0, 1)
      end
    end
    ui.utilJunk.pbTip = junkCount > 0
      and (ns.L("actSellJunkTip") .. " (" .. ns.Compat.FormatMoneyCompact(stats.junkValue) .. ")")
      or ns.L("actSellJunkTip")

    local stackable = stats.stackableCount or 0
    local canStack = (stackable > 0) and (not inCombat) and (not engBusy)
    applyToolBtnVisual(ui.utilStack, not canStack,
      canStack and { 0.11, 0.24, 0.13, 0.96 } or COLOR.rowBg,
      canStack and COLOR.green or COLOR.rowBd,
      false)
    if ui.utilStack.badge then
      if stackable > 0 then
        ui.utilStack.badge:SetText(tostring(stackable))
        ui.utilStack.badge:SetTextColor(unpack(canStack and COLOR.green or { 0.54, 0.52, 0.48, 1 }))
        ui.utilStack.badge:ClearAllPoints()
        ui.utilStack.badge:SetPoint("RIGHT", ui.utilStack, "RIGHT", -3, 0)
        ui.utilStack.badge:Show()
        ui.utilStack.icon:ClearAllPoints()
        ui.utilStack.icon:SetPoint("LEFT", ui.utilStack, "LEFT", 4, 0)
      else
        ui.utilStack.badge:Hide()
        ui.utilStack.icon:ClearAllPoints()
        ui.utilStack.icon:SetPoint("CENTER", 0, 1)
      end
    end
    ui.utilStack.pbTip = ns.L("actCombineStacksTip")
    self:LayoutBagsToolbar()

    -- Mini Equipped Bags Strip (anchored right-to-left along right edge of footer!)
    local metas = stats.bagMetas or {}
    local bCount = math.min(#metas, #ui.bagBtns)
    local bW = bCount >= 7 and 30 or 34
    local bGap = 3
    local leftmostBag = nil
    for i = 1, #ui.bagBtns do
      local b = ui.bagBtns[i]
      local m = metas[i]
      if m and i <= bCount then
        b.pbBagID = m.bagID
        b.pbInvSlotID = m.invSlotID
        b.pbMeta = m
        b.icon:SetTexture(m.icon)
        b.free:SetText(tostring(m.free))
        local active = (self.filterBagID == m.bagID)
        if type(b.SetBackdropColor) == "function" then
          b:SetBackdropColor(unpack(active and COLOR.hotBg or COLOR.rowBg))
          b:SetBackdropBorderColor(unpack(active and COLOR.gold or COLOR.rowBd))
        end
        b:ClearAllPoints()
        b:SetSize(bW, 44)
        local revIdx = bCount - i
        b:SetPoint("RIGHT", ui.footer, "RIGHT", -(revIdx * (bW + bGap)), 0)
        b:Show()
        if i == 1 then leftmostBag = b end
      else
        b.pbBagID = nil
        b:Hide()
      end
    end

    -- Anchor slim Inspector from left edge cleanly up to the first visible bag icon
    ui.inspector:ClearAllPoints()
    ui.inspector:SetPoint("BOTTOMLEFT", ui.footer, "BOTTOMLEFT", 0, 0)
    if leftmostBag then
      ui.inspector:SetPoint("RIGHT", leftmostBag, "LEFT", -8, 0)
    else
      ui.inspector:SetPoint("BOTTOMRIGHT", ui.footer, "BOTTOMRIGHT", 0, 0)
    end

    -- Refresh inspector if pointing to a still-valid slot; clear stale inspectedItem if gone
    if ns.Gamepad.selectedNode and ns.Gamepad.selectedNode.pbLiveSlot then
      self:UpdateInspector(ns.Gamepad.selectedNode.pbRec)
      ns.Gamepad:SyncSelectedSecureItem(ns.Gamepad.selectedNode)
    else
      local insp = self.inspectedItem
      if insp then
        local map = insp.bag ~= nil and ui.bagSlotMap and ui.bagSlotMap[insp.bag]
        local liveSlot = (map and insp.slot ~= nil) and map[insp.slot] or nil
        if liveSlot and liveSlot:IsShown() and not liveSlot.pbDimmed
            and liveSlot.pbRec and not liveSlot.pbRec.empty
            and (insp.empty or liveSlot.pbRec.itemID == insp.itemID) then
          insp = liveSlot.pbRec
        else
          insp = nil
        end
      end
      self:UpdateInspector(insp)
    end
  elseif tab == "alts" then
    local hasPadBank = type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.GetCachedItems) == "function"
    local hasPadMail = type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.GetCachedItems) == "function"
    local currs = ns.Compat.GetCurrencies()
    local hasCurrs = (#currs > 0)
    if self.hasCurrencies ~= hasCurrs then
      self.hasCurrencies = hasCurrs
      self:LayoutPanes()
    end
    if self.rightOuter then self.rightOuter:SetShown(hasCurrs) end
    if self.altsRight then self.altsRight:SetShown(hasCurrs) end

    local ui = self.altsUI
    local viewingAlt = self.selectedAlt ~= nil
    ui.charListBox:SetShown(not viewingAlt)
    ui.altView:SetShown(viewingAlt)

    local av = ui.altView
    av.chkBanks:SetLabel(ns.L("chkSearchBanks"))
    av.chkBanks:SetChecked(self.altIncBanks == true)
    av.chkBanks:SetShown(hasPadBank)
    av.chkMail:SetLabel(ns.L("chkSearchMail"))
    av.chkMail:SetChecked(self.altIncMail == true)
    av.chkMail:SetShown(hasPadMail)
    av.chkUsableGear:SetLabel(ns.L("chkUsableGear"))
    av.chkUsableGear:SetChecked(self.altUsableGear == true)
    av.chkUsableGear:Show()
    av.chkMyLevel:SetLabel(ns.L("chkMyLevel"))
    av.chkMyLevel:SetChecked(self.altOnlyMyLevel == true)
    av.chkMyLevel:SetShown(self.altUsableGear == true)
    if av.sourceLegend then
      av.sourceLegend:SyncLayout()
      av.sourceLegend:SetShown(hasPadBank or hasPadMail)
    end

    if viewingAlt then self:LayoutPanes() end

    if ui.altSearchBox and ui.altSearchBox.placeholder then
      ui.altSearchBox.placeholder:SetText(ns.L("searchPlaceholder"))
    end
    if not viewingAlt then
      ui.charListBox.head.label:SetText(ns.L("secRealmChars"))
      local chars, totalGold = ns.GetRealmCharacters()
      local display = {}
      if #chars > 0 or hasPadBank or hasPadMail then
        display[#display + 1] = {
          name = ns.L("lblAllCharsUnified"),
          isUnified = true,
          money = totalGold or 0,
          sub = ns.L("lblAllCharsSub"),
          icon = "Interface\\Icons\\INV_Misc_GroupLooking",
          charCount = #chars,
        }
      end
      for _, c in ipairs(chars) do display[#display + 1] = c end
      local maxCP = math.max(1, math.ceil(#display / ALTS_PER_PAGE))
      self.charListPage = math.max(1, math.min(maxCP, self.charListPage or 1))
      local cStart = (self.charListPage - 1) * ALTS_PER_PAGE
      for i = 1, ALTS_PER_PAGE do
        local r = ui.charListBox.rows[i]
        local c = display[cStart + i]
        if c then
          r.pbCharData = c
          r.pbPadFocus = true
          r.slot:Show()
          r.slot.icon:SetTexture(c.icon or "Interface\\Icons\\INV_Misc_Bag_08")
          if c.isUnified then
            r.title:SetText("|cffffd200" .. c.name .. "|r")
            r.sub:SetText(c.sub or "")
            r.topRight:SetText(ns.Compat.FormatMoneyCompact(c.money))
            r.topRight:SetTextColor(unpack(COLOR.gold))
            r.botRight:SetText(ns.L("lblCharsCount", c.charCount or 0))
            r.botRight:SetTextColor(unpack(COLOR.green))
          else
            local hex = ns.Compat.ClassColorHex(c.class)
            r.title:SetText("|cff" .. hex .. c.name .. "|r" .. (c.isSelf and (" |cff5ceb6b(" .. ns.L("lblCurrent") .. ")|r") or ""))
            local myReqHere = (not c.isSelf and ns.Requests and ns.Requests.CountMyRequestedOnChar) and ns.Requests:CountMyRequestedOnChar(c.name) or 0
            local reqSuffix = myReqHere > 0 and ("  |cff5ce1ff" .. ns.Compat.IconMarkup("Interface\\Icons\\INV_Letter_15", 11) .. " " .. ns.L("reqAltRowTag", myReqHere) .. "|r") or ""
            r.sub:SetText(string.format("%s: %d / %d (%d %s)", ns.L("tabBags"), c.used, c.total, c.free, ns.L("lblFree")) .. reqSuffix)
            r.topRight:SetText(ns.Compat.FormatMoneyCompact(c.money))
            r.topRight:SetTextColor(unpack(COLOR.gold))
            r.botRight:SetText(ns.L("lblItemsCount", #(c.items or {})))
            r.botRight:SetTextColor(unpack(COLOR.muted))
          end
          r:Show()
        else
          r.pbCharData = nil
          r:Hide()
        end
      end
      local cp = ui.charListBox.pager
      if cp then
        cp:SetShown(maxCP > 1)
        cp.prevBtn:SetText(ns.L("btnPrev"))
        cp.nextBtn:SetText(ns.L("btnNext"))
        cp.prevBtn:SetEnabled(self.charListPage > 1)
        cp.nextBtn:SetEnabled(self.charListPage < maxCP)
        cp.label:SetText(string.format("%d / %d", self.charListPage, maxCP))
      end
    else
      local c = self.selectedAlt
      av.backBtn:SetText(ns.L("btnBack"))
      local unify = (self.altUnifyChars == true) or (c.isUnified == true)
      local list = ns.Compat.CollectRealmItems({
        query = self.altSearch,
        charName = (not unify) and c.name or nil,
        unifyChars = unify,
        includeBags = true,
        includeBanks = hasPadBank and (self.altIncBanks == true),
        includeMail = hasPadMail and (self.altIncMail == true),
        usableGear = self.altUsableGear == true,
        onlyMyLevel = self.altUsableGear == true and self.altOnlyMyLevel == true,
        localSource = "bag",
        localGetter = ns.GetCachedBagItems,
      })
      if unify then
        av.title:SetText(string.format("%s  —  %s", ns.L("lblAllCharsUnified"), ns.L("lblItemsCount", #list)))
      else
        local hex = ns.Compat.ClassColorHex(c.class)
        av.title:SetText(string.format("|cff%s%s|r  —  %s  (%d / %d)",
          hex, c.name, ns.Compat.FormatMoney(c.money), c.used, c.total))
      end
      local showBagBadge = (hasPadBank and self.altIncBanks) or (hasPadMail and self.altIncMail)
      local perPage = self.altSlotsPerPage or 48
      local maxP = math.max(1, math.ceil(#list / perPage))
      if self.altPageNum > maxP then self.altPageNum = maxP end
      local sIdx = (self.altPageNum - 1) * perPage
      populateRealmSlots(av.slots, list, sIdx, perPage, showBagBadge, self.altUsableGear == true)
      av.pager.prevBtn:SetText(ns.L("btnPrev"))
      av.pager.nextBtn:SetText(ns.L("btnNext"))
      av.pager.prevBtn:SetEnabled(self.altPageNum > 1)
      av.pager.nextBtn:SetEnabled(self.altPageNum < maxP)
      av.pager.label:SetText(ns.L("pageLabel", self.altPageNum, maxP, #list))
    end

    -- Right Pane: Live Currencies (hidden automatically when character has no tracked currencies)
    if hasCurrs then
      local rp = self.altsRight
      rp.head.label:SetText(ns.L("secCurrencies"))
      local maxCP = math.max(1, math.ceil(#currs / CURR_PER_PAGE))
      if self.currPageNum > maxCP then self.currPageNum = maxCP end
      local cStart = (self.currPageNum - 1) * CURR_PER_PAGE
      for i = 1, CURR_PER_PAGE do
        local r = rp.rows[i]
        local item = currs[cStart + i]
        if item then
          r.ico:SetTexture(item.icon)
          r.name:SetText(item.name)
          r.val:SetText(item.maxQuantity > 0 and (item.count .. "/" .. item.maxQuantity) or tostring(item.count))
          r:Show()
        else
          r:Hide()
        end
      end
      rp.emptyText:SetText(ns.L("currEmpty"))
      rp.emptyText:SetShown(#currs == 0)
      rp.pager:SetShown(maxCP > 1)
      rp.pager.prevBtn:SetEnabled(self.currPageNum > 1)
      rp.pager.nextBtn:SetEnabled(self.currPageNum < maxCP)
      rp.pager.label:SetText(string.format("%d / %d", self.currPageNum, maxCP))
    end
  elseif tab == "search" then
    local ui = self.searchUI
    local rp = self.searchRight
    local hasPadBank = type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.GetCachedItems) == "function"
    local hasPadMail = type(_G.PadMailAPI) == "table" and type(_G.PadMailAPI.GetCachedItems) == "function"
    local hasCompanions = hasPadBank or hasPadMail

    ui.head.label:SetText(ns.L("secRealmItems"))
    ui.searchBox.placeholder:SetText(ns.L("globalSearchPh"))
    ui.chkUnify:SetLabel(ns.L("chkUnifyChars"))
    ui.chkUnify:SetChecked(self.searchUnifyChars == true)
    ui.chkUnify:Show()
    ui.chkBags:SetLabel(ns.L("chkSearchBags"))
    ui.chkBags:SetChecked(self.searchIncBags == true)
    ui.chkBags:SetShown(hasCompanions)
    ui.chkBanks:SetLabel(ns.L("chkSearchBanks"))
    ui.chkBanks:SetChecked(self.searchIncBanks == true)
    ui.chkBanks:SetShown(hasPadBank)
    ui.chkMail:SetLabel(ns.L("chkSearchMail"))
    ui.chkMail:SetChecked(self.searchIncMail == true)
    ui.chkMail:SetShown(hasPadMail)
    ui.chkUsableGear:SetLabel(ns.L("chkUsableGear"))
    ui.chkUsableGear:SetChecked(self.searchUsableGear == true)
    ui.chkUsableGear:Show()
    ui.chkMyLevel:SetLabel(ns.L("chkMyLevel"))
    ui.chkMyLevel:SetChecked(self.searchOnlyMyLevel == true)
    ui.chkMyLevel:SetShown(self.searchUsableGear == true)
    if ui.sourceLegend then
      ui.sourceLegend:SyncLayout()
      ui.sourceLegend:SetShown(hasCompanions)
    end
    self:LayoutPanes()

    local list = ns.Compat.CollectRealmItems({
      query = self.searchQuery,
      unifyChars = self.searchUnifyChars == true,
      includeBags = (not hasCompanions) or (self.searchIncBags == true),
      includeBanks = hasPadBank and (self.searchIncBanks == true),
      includeMail = hasPadMail and (self.searchIncMail == true),
      usableGear = self.searchUsableGear == true,
      onlyMyLevel = self.searchUsableGear == true and self.searchOnlyMyLevel == true,
      localSource = "bag",
      localGetter = ns.GetCachedBagItems,
    })

    local perPage = self.searchSlotsPerPage or 35
    local maxP = math.max(1, math.ceil(#list / perPage))
    if self.searchGridPage > maxP then self.searchGridPage = maxP end
    local gStart = (self.searchGridPage - 1) * perPage
    local showBagBadge = (hasPadBank and self.searchIncBanks) or (hasPadMail and self.searchIncMail)
    populateRealmSlots(ui.slots, list, gStart, perPage, showBagBadge, self.searchUsableGear == true)
    ui.pager.prevBtn:SetText(ns.L("btnPrev"))
    ui.pager.nextBtn:SetText(ns.L("btnNext"))
    ui.pager.prevBtn:SetEnabled(self.searchGridPage > 1)
    ui.pager.nextBtn:SetEnabled(self.searchGridPage < maxP)
    ui.pager.label:SetText(ns.L("pageLabel", self.searchGridPage, maxP, #list))

    -- Right Pane: Matching Results List
    rp.head.label:SetText(ns.L("secGlobalSearchAll"))
    local maxLP = math.max(1, math.ceil(#list / SEARCH_RESULTS_PER_PAGE))
    if self.searchListPage > maxLP then self.searchListPage = maxLP end
    local rStart = (self.searchListPage - 1) * SEARCH_RESULTS_PER_PAGE
    for i = 1, SEARCH_RESULTS_PER_PAGE do
      local r = rp.rows[i]
      local it = list[rStart + i]
      if it then
        local qr, qg, qb = ns.Compat.GetItemQualityColor(it.quality)
        r.pbLink = it.link
        r.pbEntry = it
        r.slot:Show()
        r.slot.icon:SetTexture(it.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        ns.Compat.ApplySourceBadges(r.slot, it, true)
        if ns.Requests and ns.Requests.UpdateBadge then
          ns.Requests:UpdateBadge(r.slot, it.id, it.name, "mini", false, it.link)
        end
        r.title:SetText(it.name or "")
        r.title:SetTextColor(qr or 1, qg or 1, qb or 1)
        r.sub:SetText(formatRealmResultSub(it))
        r.topRight:SetText("x" .. tostring(it.count))
        r.topRight:SetTextColor(unpack(COLOR.gold))
        local rSum = ns.Requests and ns.Requests.GetItemSummary and ns.Requests:GetItemSummary(it.id, it.name, it.link) or nil
        local reqTag = nil
        if rSum and rSum.totalQty > 0 then
          local cHex = (rSum.myQty > 0) and "5ce1ff" or "6ef282"
          reqTag = "|cff" .. cHex .. ns.L("reqShortTag", rSum.myQty > 0 and rSum.myQty or rSum.othersQty) .. "|r"
        end
        if self.searchUsableGear == true and (tonumber(it._effReqLevel) or 0) > 1 then
          local canNow = (it._canEquipNow ~= false)
          local lvlStr = (canNow and "|cff6ef282L" or "|cffff944dL") .. tostring(it._effReqLevel) .. "|r"
          r.botRight:SetText(reqTag and (lvlStr .. " · " .. reqTag) or lvlStr)
        elseif reqTag then
          r.botRight:SetText(reqTag)
        else
          r.botRight:SetText("")
        end
        r:Show()
      else
        r.pbLink = nil
        r.pbEntry = nil
        ns.Compat.ApplySourceBadges(r.slot, nil)
        if ns.Requests and ns.Requests.UpdateBadge then
          ns.Requests:UpdateBadge(r.slot, nil)
        end
        r:Hide()
      end
    end
    local hasQuery = (tostring(self.searchQuery or ""):match("^%s*(.-)%s*$") or "") ~= ""
    if #list == 0 then
      rp.hintText:SetText(hasQuery and ns.L("globalSearchNone") or ns.L("globalSearchAllHint"))
      rp.hintText:Show()
    else
      rp.hintText:Hide()
    end
    rp.pager:SetShown(maxLP > 1)
    rp.pager.prevBtn:SetEnabled(self.searchListPage > 1)
    rp.pager.nextBtn:SetEnabled(self.searchListPage < maxLP)
    rp.pager.label:SetText(string.format("%d / %d", self.searchListPage, maxLP))
  end

  self:UpdateChrome()
  self:UpdateTrayText()
  self:UpdatePromptBar()
  self:RefreshHoveredCursor()
  self:SyncMoveFadeIcons()
  if ns.Gamepad and ns.Gamepad.SyncSelection then
    local hadSel = ns.Gamepad.selectedNode ~= nil and ns.Gamepad.selectedHost == self.frame
    local ok = ns.Gamepad:SyncSelection()
    if hadSel and not ok and ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() and self.frame.pbPadActive ~= false and not self.companionFocus then
      self:SelectInitialNode()
    end
  end
end

function Panel:RegisterItemOverlay(id, callback)
  if type(id) ~= "string" or id == "" or type(callback) ~= "function" then return false end
  self.itemOverlays = self.itemOverlays or {}
  self.itemOverlays[id] = callback
  if self.frame and self.frame:IsShown() and self.activeTab == "bags" then
    self:RefreshItemOverlays()
  end
  return true
end

function Panel:UnregisterItemOverlay(id)
  if type(id) ~= "string" or not self.itemOverlays then return end
  local cb = self.itemOverlays[id]
  self.itemOverlays[id] = nil
  if type(cb) == "function" and self.bagsUI and self.bagsUI.allSlots then
    for _, s in ipairs(self.bagsUI.allSlots) do
      pcall(cb, s, nil)
    end
  end
end

function Panel:UpdateSlotOverlays(slotBtn, rec)
  if not self.itemOverlays or next(self.itemOverlays) == nil or not slotBtn then return end
  local data = nil
  if rec and not rec.empty then
    data = {
      bag = rec.bag,
      slot = rec.slot,
      itemID = rec.itemID,
      itemLink = rec.link,
      count = rec.count,
      quality = rec.quality,
      host = slotBtn.pbOverlayHost or slotBtn.pbSkin or slotBtn,
    }
  end
  for _, cb in pairs(self.itemOverlays) do
    if type(cb) == "function" then
      pcall(cb, slotBtn, data)
    end
  end
end

function Panel:RefreshItemOverlays()
  if not (self.itemOverlays and next(self.itemOverlays) ~= nil) then return end
  if not (self.bagsUI and self.bagsUI.slots) then return end
  if not (self.frame and self.frame:IsShown() and self.activeTab == "bags") then return end
  for _, s in ipairs(self.bagsUI.slots) do
    local rec = s.pbRec
    local has = rec and not rec.empty
    self:UpdateSlotOverlays(s, has and rec or nil)
    s._pbHadOverlay = has == true
  end
end

function Panel:OnEngineSlotTouch(bag, slot, kind)
  if not (self.frame and self.frame:IsShown() and self.activeTab == "bags" and self.slotFX and self.bagsUI) then
    return
  end
  local map = self.bagsUI.bagSlotMap and self.bagsUI.bagSlotMap[tonumber(bag) or bag]
  local s = map and map[tonumber(slot) or slot]
  if not (s and s:IsShown()) then return end
  local r, g, b = 1.0, 0.86, 0.34
  if kind == "combine" then
    r, g, b = 0.42, 0.96, 0.52
  elseif s.pbRec and not s.pbRec.empty and (s.pbRec.quality or 1) >= 2 then
    local qr, qg, qb = ns.Compat.GetItemQualityColor(s.pbRec.quality)
    if qr then r, g, b = qr, qg, qb end
  end
  self.slotFX:Play(s.pbOverlayHost or s, r, g, b, kind or "sort")
end

function Panel:OnEngineFinish(kind)
  self._seenSeeded = false
  if not (self.frame and self.frame:IsShown() and self.activeTab == "bags" and self.sweepFX) then
    return
  end
  if kind == "combine" then
    self.sweepFX:Play(0.42, 0.96, 0.52)
  elseif kind == "selljunk" then
    self.sweepFX:Play(1.0, 0.82, 0.22)
  else
    self.sweepFX:Play(1.0, 0.88, 0.38)
  end
end

function Panel:Relocalize()
  if self.reqUI and self.reqUI.Relocalize then self.reqUI:Relocalize() end
  if self.frame then self:Refresh() end
end

------------------------------------------------------------------------
-- Show / Hide / Auto-Open Lifecycle
------------------------------------------------------------------------

function Panel:Show(fromBlizzHook, yieldPad)
  local inCombat = ns.Compat.InCombat()
  if not self.frame then
    if inCombat then
      ns.Print(ns.L("chatCombatBlocked"))
      return
    end
    self:Create()
  end
  if not inCombat and ns.Settings and ns.Settings.window and ns.Settings.window:IsShown() then
    ns.Settings.window:Hide()
  end
  self.showingBlizzard = false
  self.openedManually = not fromBlizzHook
  self.companionFocus = (yieldPad == true)
  showReturnButton(false)
  if not inCombat and ns.db and ns.db.replaceBlizzard ~= false then
    self:SuppressBlizzardBags(true)
  end
  self.frame:Show()
  self:UpdateMoveFade(true)
  if yieldPad and not inCombat then
    self:SetCompanionFocus(true, true)
    return
  end
  if not fromBlizzHook then ns.Compat.PlaySound("open") end
  local compKind = self:GetCompanionInfo()
  if not inCombat and (compKind == "padbank" or compKind == "padmail") then
    local api = (compKind == "padbank") and _G.PadBankAPI or _G.PadMailAPI
    if type(api) == "table" and type(api.SetPadActive) == "function" then
      pcall(api.SetPadActive, false)
    end
  end
  if not inCombat and ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() then
    ns.Gamepad:SyncBridge()
    self:SelectInitialNode()
  end
end

function Panel:Hide()
  self.pendingHideAfterCombat = false
  self._hoveredSlot = nil
  self.inspectedItem = nil
  self._inspectorAction = nil
  if self.SetActionCursor then self:SetActionCursor(nil) end
  self:CloseItemMenu(true)
  if self.reqUI and self.reqUI:IsShown() then self.reqUI:Close(true) end
  if self.frame and self.frame:IsShown() then
    pcall(self.frame.Hide, self.frame)
    if self.frame:IsShown() and ns.Compat.InCombat() then
      self.pendingHideAfterCombat = true
    end
  end
end

function Panel:Close()
  self.autoReasons = {}
  self:Hide()
  -- Never call CloseAllBags() here: Blizzard bags are already parked in PadBagHiddenBlizzHost,
  -- and calling CloseAllBags() from addon code taints FrameControlsManager / InputBindingManager.
  ns.Compat.PlaySound("close")
end

function Panel:Toggle()
  if self.frame and self.frame:IsShown() then
    self:Close()
  else
    self:Show(false)
  end
end

function Panel:OpenAuto(reason)
  self.lastAutoAt = GetTime()
  local yieldPad = ns.Compat.IsGamepadMode() and (reason == "merchant" or reason == "bank" or reason == "mail" or reason == "trade" or reason == "ah")
  if self.frame and self.frame:IsShown() then
    if next(self.autoReasons) ~= nil then
      self.autoReasons[reason] = true
    end
    self:ApplyPosition()
    if yieldPad and not ns.Compat.InCombat() then self:SetCompanionFocus(true, true) end
    return
  end
  if ns.Compat.InCombat() then return end
  self.autoReasons[reason] = true
  -- When auto-opening alongside Merchant/Bank/Trade/AH in Gamepad Mode, keep focus on the
  -- companion window so the player can immediately buy/bank/trade and tap [L2/R2] to jump to Bags!
  self:Show(true, yieldPad)
end

function Panel:CloseAuto(reason)
  if not self.autoReasons[reason] then return end
  self.autoReasons[reason] = nil
  if next(self.autoReasons) == nil then
    self.lastAutoAt = GetTime()
    self:Close()
  end
end

function Panel:OnEnterCombat()
  if type(GetCurrentKeyBoardFocus) == "function" then
    local focus = GetCurrentKeyBoardFocus()
    if focus and ((self.bagsUI and focus == self.bagsUI.searchEdit)
        or (self.altsUI and focus == self.altsUI.altSearchEdit)
        or (self.searchUI and focus == self.searchUI.searchEdit)) then
      if type(focus.ClearFocus) == "function" then pcall(focus.ClearFocus, focus) end
    end
  end
  self:CloseItemMenu(true)
  if self.reqUI and self.reqUI:IsShown() then self.reqUI:Close(true) end
  if self.frame and self.frame:IsShown() then
    self:UpdateChrome()
    self:UpdateTrayText()
  end
end

function Panel:OnLeaveCombat()
  if self._pbPendingRestoreClicks then
    for btn in pairs(self._pbPendingRestoreClicks) do
      if type(btn) == "table" and type(btn.RegisterForClicks) == "function" then
        pcall(btn.RegisterForClicks, btn, "LeftButtonUp", "RightButtonUp")
      end
    end
    self._pbPendingRestoreClicks = nil
  end
  if not self.frame and type(_G.Baganator) ~= "table" then
    self:Create()
  end
  local hadPending = (self._pendingCombatRefresh == true)
  self._pendingCombatRefresh = false
  if self.pendingHideAfterCombat then
    self:Hide()
  elseif self.frame and (self.frame:IsShown() or hadPending) then
    if self.frame:IsShown() then
      self:LayoutPanes()
      self:Refresh()
      ns.Gamepad:SyncFramePad()
      if ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() and not self.companionFocus then
        self:SelectInitialNode()
      end
    else
      self:Refresh()
    end
  end
end
