-- PadBag: Shared DRY Settings UI (embedded as Tab 3 AND standalone /pbag settings window),
-- plus Blizzard Options > AddOns launcher.
local _, ns = ...

local Settings = {
  views = {},
  window = nil,
  optionsRegistered = false,
}
ns.Settings = Settings

local WHITE = "Interface\\Buttons\\WHITE8X8"
local WIN_W = 740
local WIN_H = 474
local RIGHT_W = 296

local COLOR = {
  gold    = { 1.00, 0.85, 0.30, 1.00 },
  cream   = { 0.96, 0.92, 0.84, 1.00 },
  muted   = { 0.68, 0.63, 0.54, 1.00 },
  green   = { 0.36, 0.92, 0.42, 1.00 },
  rowBg   = { 0.19, 0.14, 0.09, 0.96 },
  rowHov  = { 0.31, 0.23, 0.10, 0.98 },
  rowBd   = { 0.42, 0.32, 0.18, 1.00 },
  hotBg   = { 0.26, 0.18, 0.09, 0.98 },
  hotBd   = { 0.80, 0.62, 0.28, 1.00 },
  ink     = { 0.24, 0.14, 0.04, 1.00 },
  inkRule = { 0.30, 0.19, 0.08, 0.55 },
}

local SORT_MODES = { "category", "quality", "native" }

local function setShadow(fs)
  if type(fs) == "table" and type(fs.SetShadowOffset) == "function" then
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.95)
  end
  return fs
end

local function makeSection(parent, text)
  local row = CreateFrame("Frame", nil, parent)
  row:SetHeight(15)
  row.label = ns.Fonts:String(row, "OVERLAY", "NormalSmall")
  row.label:SetPoint("LEFT", 0, 0)
  row.label:SetText(text)
  row.label:SetTextColor(unpack(COLOR.ink))
  row.rule = row:CreateTexture(nil, "ARTWORK")
  row.rule:SetColorTexture(unpack(COLOR.inkRule))
  row.rule:SetHeight(1)
  row.rule:SetPoint("LEFT", row.label, "RIGHT", 6, 0)
  row.rule:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  return row
end

local function makeWoWButton(parent, w, h, text, onClick)
  local ok, btn = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
  if not ok or type(btn) ~= "table" then btn = CreateFrame("Button", nil, parent) end
  btn:SetSize(w, h)
  if type(btn.SetText) == "function" then btn:SetText(text or "") end
  ns.Fonts:Button(btn, h <= 22)
  btn:SetScript("OnClick", onClick)
  return btn
end

local function makeRowButton(parent, height, isHighlight, onClick)
  local ok, btn = pcall(CreateFrame, "Button", nil, parent, "BackdropTemplate")
  if not ok or type(btn) ~= "table" then btn = CreateFrame("Button", nil, parent) end
  btn:SetHeight(height)
  btn.pbBaseBg = isHighlight and COLOR.hotBg or COLOR.rowBg
  btn.pbBaseBd = isHighlight and COLOR.hotBd or COLOR.rowBd
  if type(btn.SetBackdrop) == "function" then
    btn:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    btn:SetBackdropColor(unpack(btn.pbBaseBg))
    btn:SetBackdropBorderColor(unpack(btn.pbBaseBd))
  end
  btn:SetScript("OnClick", onClick)
  btn:SetScript("OnEnter", function(self)
    if type(self.SetBackdropColor) == "function" then
      self:SetBackdropColor(unpack(COLOR.rowHov))
      self:SetBackdropBorderColor(1, 0.85, 0.30, 1)
    end
  end)
  btn:SetScript("OnLeave", function(self)
    if type(self.SetBackdropColor) == "function" then
      self:SetBackdropColor(unpack(self.pbBaseBg))
      self:SetBackdropBorderColor(unpack(self.pbBaseBd))
    end
  end)
  return btn
end

local function makeToggleRow(parent, height, isHighlight, labelKey, getVal, setVal)
  local row = makeRowButton(parent, height, isHighlight, function()
    setVal(not getVal())
    ns.Compat.PlaySound("click")
  end)
  row.label = setShadow(ns.Fonts:String(row, "OVERLAY", "HighlightSmall"))
  row.label:SetPoint("LEFT", 8, 0)
  row.label:SetPoint("RIGHT", -32, 0)
  row.label:SetJustifyH("LEFT")
  row.label:SetMaxLines(1)
  row.label:SetWordWrap(false)
  row.label:SetTextColor(unpack(isHighlight and COLOR.gold or COLOR.cream))

  local okBox, chk = pcall(CreateFrame, "Frame", nil, row, "BackdropTemplate")
  if not okBox or type(chk) ~= "table" then chk = CreateFrame("Frame", nil, row) end
  chk:SetSize(16, 16)
  chk:SetPoint("RIGHT", -8, 0)
  if type(chk.SetBackdrop) == "function" then
    chk:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    chk:SetBackdropColor(0.08, 0.06, 0.04, 1)
    chk:SetBackdropBorderColor(0.68, 0.54, 0.30, 1)
  end
  chk.mark = setShadow(ns.Fonts:String(chk, "OVERLAY", "NormalSmall"))
  chk.mark:SetPoint("CENTER", 0, 0)
  chk.mark:SetTextColor(unpack(COLOR.green))
  row.chk = chk

  row.pbRefresh = function()
    row.label:SetText(ns.L(labelKey))
    chk.mark:SetText(getVal() and "X" or "")
  end
  return row
end

local function makeStepperRow(parent, height, labelKey, stepFn, formatFn)
  local row = makeRowButton(parent, height, false, function(_, mouseBtn)
    stepFn(mouseBtn == "RightButton" and -1 or 1)
    ns.Compat.PlaySound("click")
  end)
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  row.label = setShadow(ns.Fonts:String(row, "OVERLAY", "HighlightSmall"))
  row.label:SetPoint("LEFT", 8, 0)
  row.label:SetPoint("RIGHT", -124, 0)
  row.label:SetJustifyH("LEFT")
  row.label:SetMaxLines(1)
  row.label:SetWordWrap(false)
  row.label:SetTextColor(unpack(COLOR.cream))

  local okP, pill = pcall(CreateFrame, "Frame", nil, row, "BackdropTemplate")
  if not okP or type(pill) ~= "table" then pill = CreateFrame("Frame", nil, row) end
  pill:SetSize(112, 18)
  pill:SetPoint("RIGHT", -7, 0)
  if type(pill.SetBackdrop) == "function" then
    pill:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    pill:SetBackdropColor(0.09, 0.07, 0.05, 1)
    pill:SetBackdropBorderColor(0.55, 0.43, 0.24, 1)
  end
  pill.text = setShadow(ns.Fonts:String(pill, "OVERLAY", "HighlightSmall"))
  pill.text:SetPoint("CENTER", 0, 0)
  pill.text:SetMaxLines(1)
  pill.text:SetWordWrap(false)
  pill.text:SetTextColor(unpack(COLOR.gold))
  row.pill = pill

  row.pbStepChoice = function(dir)
    stepFn(dir)
    ns.Compat.PlaySound("click")
  end
  row.pbRefresh = function()
    row.label:SetText(ns.L(labelKey))
    pill.text:SetText("<  " .. tostring(formatFn()) .. "  >")
  end
  return row
end

function Settings:BuildView(leftPane, rightPane, hostFrame)
  local view = {
    hostFrame = hostFrame,
    leftPane = leftPane,
    rightPane = rightPane,
    rows = {},
  }

  -- LEFT PANE: Behavior & Auto-Open
  local secBeh = makeSection(leftPane, ns.L("setSecBehavior"))
  secBeh:SetPoint("TOPLEFT", 0, 0)
  secBeh:SetPoint("TOPRIGHT", 0, 0)
  view.secBeh = secBeh

  local leftDefs = {
    { kind = "toggle", hot = true, key = "setReplaceBlizzard",
      get = function() return ns.db and ns.db.replaceBlizzard ~= false end,
      set = function(v) ns.Set("replaceBlizzard", v) end },
    { kind = "toggle", key = "setAutoOpenMerchant",
      get = function() return ns.db and ns.db.autoOpenMerchant ~= false end,
      set = function(v) ns.Set("autoOpenMerchant", v) end },
    { kind = "toggle", key = "setAutoOpenBank",
      get = function() return ns.db and ns.db.autoOpenBank ~= false end,
      set = function(v) ns.Set("autoOpenBank", v) end },
    { kind = "toggle", key = "setAutoOpenMail",
      get = function() return ns.db and ns.db.autoOpenMail == true end,
      set = function(v) ns.Set("autoOpenMail", v) end },
    { kind = "toggle", key = "setAutoOpenAH",
      get = function() return ns.db and ns.db.autoOpenAH == true end,
      set = function(v) ns.Set("autoOpenAH", v) end },
    { kind = "toggle", key = "setAutoOpenTrade",
      get = function() return ns.db and ns.db.autoOpenTrade == true end,
      set = function(v) ns.Set("autoOpenTrade", v) end },
    { kind = "toggle", key = "setAutoSellJunk",
      get = function() return ns.db and ns.db.autoSellJunk == true end,
      set = function(v) ns.Set("autoSellJunk", v) end },
    { kind = "toggle", key = "setGroupByCategory",
      get = function() return ns.db and ns.db.groupByCategory == true end,
      set = function(v) ns.Set("groupByCategory", v) end },
    { kind = "toggle", key = "setShowEmptySlots",
      get = function() return ns.db and ns.db.showEmptySlots ~= false end,
      set = function(v) ns.Set("showEmptySlots", v) end },
    { kind = "toggle", key = "setShowItemLevel",
      get = function() return ns.db and ns.db.showItemLevel ~= false end,
      set = function(v) ns.Set("showItemLevel", v) end },
    { kind = "toggle", key = "setShowVendorPrice",
      get = function() return ns.db and ns.db.showVendorPrice ~= false end,
      set = function(v) ns.Set("showVendorPrice", v) end },
  }

  local y = -18
  for _, d in ipairs(leftDefs) do
    local r = makeToggleRow(leftPane, 23, d.hot, d.key, d.get, d.set)
    r:SetPoint("TOPLEFT", 0, y)
    r:SetPoint("TOPRIGHT", 0, y)
    y = y - 26
    view.rows[#view.rows + 1] = r
  end

  -- RIGHT PANE: Sorting & Interface
  local secSort = makeSection(rightPane, ns.L("setSecSorting"))
  secSort:SetPoint("TOPLEFT", 0, 0)
  secSort:SetPoint("TOPRIGHT", 0, 0)
  view.secSort = secSort

  local rightDefs = {
    { kind = "step", key = "setSortMode",
      step = function(d)
        local cur = (ns.db and ns.db.sortMode) or "category"
        local idx = 1
        for i, m in ipairs(SORT_MODES) do if m == cur then idx = i break end end
        idx = ((idx - 1 + d) % #SORT_MODES) + 1
        ns.Set("sortMode", SORT_MODES[idx])
      end,
      fmt = function()
        local cur = (ns.db and ns.db.sortMode) or "category"
        if cur == "quality" then return ns.L("sortModeQuality")
        elseif cur == "native" then return ns.L("sortModeNative") end
        return ns.L("sortModeCategory")
      end },
    { kind = "toggle", key = "setSortReverse",
      get = function() return ns.db and ns.db.sortReverse == true end,
      set = function(v) ns.Set("sortReverse", v) end },
    { kind = "step", key = "setSortSpeed",
      step = function(d)
        local v = math.floor(((ns.db.sortInterval or 0.08) + d * 0.02) * 100 + 0.5) / 100
        ns.Set("sortInterval", math.max(0.05, math.min(0.30, v)))
      end,
      fmt = function() return string.format("%.2fs", ns.db and ns.db.sortInterval or 0.08) end },
  }

  local ry = -18
  for _, d in ipairs(rightDefs) do
    local r = d.kind == "step"
      and makeStepperRow(rightPane, 22, d.key, d.step, d.fmt)
      or makeToggleRow(rightPane, 22, false, d.key, d.get, d.set)
    r:SetPoint("TOPLEFT", 0, ry)
    r:SetPoint("TOPRIGHT", 0, ry)
    ry = ry - 24
    view.rows[#view.rows + 1] = r
  end

  ry = ry - 4
  local secUI = makeSection(rightPane, ns.L("setSecAppearance"))
  secUI:SetPoint("TOPLEFT", 0, ry)
  secUI:SetPoint("TOPRIGHT", 0, ry)
  view.secUI = secUI
  ry = ry - 17

  local uiDefs = {
    { kind = "step", key = "setLanguage",
      step = function(d)
        local list = (ns.GetAvailableLocales and ns.GetAvailableLocales()) or ns.LOCALE_LIST or { { code = "auto" } }
        local cur = ns.db and ns.db.language or "auto"
        local idx = 1
        for i, c in ipairs(list) do if c.code == cur then idx = i break end end
        idx = ((idx - 1 + d) % #list) + 1
        ns.Set("language", list[idx].code)
      end,
      fmt = function()
        local list = (ns.GetAvailableLocales and ns.GetAvailableLocales()) or ns.LOCALE_LIST or {}
        local cur = ns.db and ns.db.language or "auto"
        for _, c in ipairs(list) do
          if c.code == cur then return c.label or ns.L("langAuto") end
        end
        return ns.L("langAuto")
      end },
    { kind = "step", key = "setPanelScale",
      step = function(d) ns.Set("panelScale", math.max(75, math.min(135, (ns.db.panelScale or 100) + d * 5))) end,
      fmt = function() return tostring(ns.db and ns.db.panelScale or 100) .. "%" end },
    { kind = "step", key = "setBagCols",
      step = function(d) ns.Set("bagCols", math.max(8, math.min(16, (ns.db.bagCols or 12) + d))) end,
      fmt = function() return tostring(ns.db and ns.db.bagCols or 12) end },
    { kind = "step", key = "setSlotSize",
      step = function(d) ns.Set("slotSize", math.max(32, math.min(48, (ns.db.slotSize or 38) + d * 2))) end,
      fmt = function() return tostring(ns.db and ns.db.slotSize or 38) .. "px" end },
    { kind = "toggle", key = "setAlwaysShowHints",
      get = function() return ns.db and ns.db.alwaysShowHints == true end,
      set = function(v) ns.Set("alwaysShowHints", v) end },
    { kind = "toggle", key = "setPrintSummary",
      get = function() return ns.db and ns.db.printSummary ~= false end,
      set = function(v) ns.Set("printSummary", v) end },
    { kind = "toggle", key = "setPlaySound",
      get = function() return ns.db and ns.db.playSound ~= false end,
      set = function(v) ns.Set("playSound", v) end },
  }

  for _, d in ipairs(uiDefs) do
    local r = d.kind == "step"
      and makeStepperRow(rightPane, 22, d.key, d.step, d.fmt)
      or makeToggleRow(rightPane, 22, false, d.key, d.get, d.set)
    r:SetPoint("TOPLEFT", 0, ry)
    r:SetPoint("TOPRIGHT", 0, ry)
    ry = ry - 24
    view.rows[#view.rows + 1] = r
  end

  -- Compact gamepad controls legend card at bottom of right pane
  local okCard, card = pcall(CreateFrame, "Frame", nil, rightPane, "BackdropTemplate")
  if not okCard or type(card) ~= "table" then card = CreateFrame("Frame", nil, rightPane) end
  card:SetPoint("BOTTOMLEFT", 0, 1)
  card:SetPoint("BOTTOMRIGHT", 0, 1)
  card:SetHeight(54)
  if type(card.SetBackdrop) == "function" then
    card:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    card:SetBackdropColor(0.11, 0.08, 0.05, 0.94)
    card:SetBackdropBorderColor(0.42, 0.32, 0.18, 1)
  end
  card.text = setShadow(ns.Fonts:String(card, "OVERLAY", "HighlightSmall"))
  card.text:SetPoint("TOPLEFT", 8, -7)
  card.text:SetPoint("BOTTOMRIGHT", -8, 7)
  card.text:SetJustifyH("LEFT")
  card.text:SetJustifyV("TOP")
  card.text:SetWordWrap(true)
  card.text:SetTextColor(unpack(COLOR.cream))
  view.legendCard = card

  function view:Refresh()
    self.secBeh.label:SetText(ns.L("setSecBehavior"))
    self.secSort.label:SetText(ns.L("setSecSorting"))
    self.secUI.label:SetText(ns.L("setSecAppearance"))
    for _, r in ipairs(self.rows) do
      if r.pbRefresh then r.pbRefresh() end
    end
    local G = ns.Compat.KeyGlyph
    self.legendCard.text:SetText(ns.L("setControlsLegend", G("PAD1", 16), G("PAD3", 16), G("PAD4", 16), G("PADRSTICK", 16)))
  end

  self.views[#self.views + 1] = view
  view:Refresh()
  return view
end

function Settings:IsResetArmed()
  return self.resetArmedUntil ~= nil and GetTime() < self.resetArmedUntil
end

function Settings:DisarmReset()
  self.resetArmedUntil = 0
end

function Settings:HandleResetClick()
  local now = GetTime()
  if self:IsResetArmed() then
    self:DisarmReset()
    ns.ResetDefaults()
    ns.Compat.PlaySound("done")
    return
  end
  self.resetArmedUntil = now + 5
  ns.Compat.PlaySound("warn")
  self:RefreshStandaloneChrome()
  if ns.Panel and ns.Panel.UpdateTrayText then ns.Panel:UpdateTrayText() end
  ns.ScheduleOnce("pb_reset_confirm", 5.05, function()
    Settings:DisarmReset()
    Settings:RefreshStandaloneChrome()
    if ns.Panel and ns.Panel.UpdateTrayText then ns.Panel:UpdateTrayText() end
  end)
end

function Settings:ApplyStandaloneScale()
  local w = self.window
  if not w then return end
  local scale = math.max(0.75, math.min(1.35, (ns.db and ns.db.panelScale or 100) / 100))
  w:SetScale(scale)
end

function Settings:Refresh()
  for _, v in ipairs(self.views) do v:Refresh() end
  self:ApplyStandaloneScale()
  if self.window and self.window:IsShown() then
    self:RefreshStandaloneChrome()
  end
end

function Settings:Relocalize()
  self:Refresh()
  if self.optionsDesc then self.optionsDesc:SetText(ns.L("addonSummary")) end
  if self.optionsOpenBtn then self.optionsOpenBtn:SetText(ns.L("btnOpenSettings")) end
end

local function makeParchment(parent)
  local ok, p = pcall(CreateFrame, "Frame", nil, parent, "BackdropTemplate")
  if not ok or type(p) ~= "table" then p = CreateFrame("Frame", nil, parent) end
  if type(p.SetBackdrop) == "function" then
    p:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
    p:SetBackdropBorderColor(0.30, 0.22, 0.12, 1)
  end
  local bg = p:CreateTexture(nil, "BACKGROUND", nil, 1)
  bg:SetPoint("TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", -1, 1)
  local okA = type(bg.SetAtlas) == "function" and pcall(bg.SetAtlas, bg, "QuestBG-Parchment")
  if not okA then
    bg:SetTexture("Interface\\QuestFrame\\QuestBG")
    bg:SetTexCoord(0.02, 0.62, 0.02, 0.72)
  end
  bg:SetVertexColor(0.95, 0.90, 0.78, 1)
  return p
end

function Settings:RefreshStandaloneChrome()
  local w = self.window
  if not w then return end
  if type(w.SetTitle) == "function" then w:SetTitle(ns.L("titleSettings"))
  elseif type(w.TitleText) == "table" then w.TitleText:SetText(ns.L("titleSettings")) end
  ns.Fonts:ApplyTitle(w)
  local chars = ns.GetRealmCharacters()
  w.stripText:SetText(string.format("|cffffd200PadBag|r v%s   |cffc8bca6%s|r   |cff5ceb6b%s|r",
    ns.VERSION, ns.RealmKey(), ns.L("settingsCharsCount", #chars)))
  local armed = self:IsResetArmed()
  w.resetBtn:SetText(armed and ns.L("resetArmedBtn") or ns.L("btnReset"))
  w.trayText:SetText(armed and ("|cffff6655" .. ns.L("resetArmedMsg") .. "|r") or ns.L("settingsTrayHint"))
end

function Settings:EnsureStandalone()
  if self.window then return self.window end
  local ok, w = pcall(CreateFrame, "Frame", "PadBagSettingsWindow", UIParent, "ButtonFrameTemplate")
  if not ok or type(w) ~= "table" then w = CreateFrame("Frame", "PadBagSettingsWindow", UIParent) end
  w:SetSize(WIN_W, WIN_H)
  local pos = ns.db and ns.db.window
  if type(pos) == "table" and pos.point then
    w:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
  else
    w:SetPoint("CENTER")
  end
  w:SetFrameStrata("MEDIUM")
  w:SetClampedToScreen(true)
  w:SetMovable(true)
  w:EnableMouse(true)
  w:RegisterForDrag("LeftButton")
  w:SetScript("OnDragStart", function(selfFrame) selfFrame:StartMoving() end)
  w:SetScript("OnDragStop", function(selfFrame)
    selfFrame:StopMovingOrSizing()
    if ns.db and type(selfFrame.GetPoint) == "function" then
      local pt, _, relPt, x, y = selfFrame:GetPoint()
      if pt then ns.db.window = { point = pt, relPoint = relPt, x = x, y = y } end
    end
  end)
  if type(ButtonFrameTemplate_ShowPortrait) == "function" then pcall(ButtonFrameTemplate_ShowPortrait, w) end
  if type(ButtonFrameTemplate_HideButtonBar) == "function" then pcall(ButtonFrameTemplate_HideButtonBar, w) end
  if type(w.Inset) == "table" and type(w.Inset.Hide) == "function" then w.Inset:Hide() end
  if type(w.SetPortraitShown) == "function" then pcall(w.SetPortraitShown, w, true) end
  if type(w.SetPortraitToAsset) == "function" then
    pcall(w.SetPortraitToAsset, w, "Interface\\Icons\\INV_Misc_Gear_01")
  else
    local portrait = (type(w.GetPortrait) == "function" and w:GetPortrait())
      or (type(w.PortraitContainer) == "table" and w.PortraitContainer.portrait)
      or w.portrait
    if type(portrait) == "table" then
      if type(SetPortraitToTexture) == "function" then
        pcall(SetPortraitToTexture, portrait, "Interface\\Icons\\INV_Misc_Gear_01")
      elseif type(portrait.SetTexture) == "function" then
        pcall(portrait.SetTexture, portrait, "Interface\\Icons\\INV_Misc_Gear_01")
      end
    end
  end
  if type(w.CloseButton) == "table" then
    w.CloseButton:SetScript("OnClick", function() w:Hide() end)
    w.CloseButton.pbPadFocus = false
  end

  local okS, strip = pcall(CreateFrame, "Frame", nil, w, "BackdropTemplate")
  if not okS or type(strip) ~= "table" then strip = CreateFrame("Frame", nil, w) end
  strip:SetPoint("TOPLEFT", 58, -28)
  strip:SetPoint("TOPRIGHT", -12, -28)
  strip:SetHeight(28)
  if type(strip.SetBackdrop) == "function" then
    strip:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    strip:SetBackdropColor(0.08, 0.06, 0.04, 0.94)
    strip:SetBackdropBorderColor(0.36, 0.28, 0.18, 0.95)
  end
  w.stripText = setShadow(ns.Fonts:String(strip, "OVERLAY", "HighlightSmall"))
  w.stripText:SetPoint("LEFT", 10, 0)

  local rightOuter = makeParchment(w)
  rightOuter:SetPoint("TOPRIGHT", -10, -64)
  rightOuter:SetPoint("BOTTOMRIGHT", -10, 44)
  rightOuter:SetWidth(RIGHT_W)

  local leftOuter = makeParchment(w)
  leftOuter:SetPoint("TOPLEFT", 10, -64)
  leftOuter:SetPoint("BOTTOMLEFT", 10, 44)
  leftOuter:SetPoint("RIGHT", rightOuter, "LEFT", -8, 0)

  local leftInner = CreateFrame("Frame", nil, leftOuter)
  leftInner:SetPoint("TOPLEFT", 7, -7)
  leftInner:SetPoint("BOTTOMRIGHT", -7, 7)

  local rightInner = CreateFrame("Frame", nil, rightOuter)
  rightInner:SetPoint("TOPLEFT", 7, -7)
  rightInner:SetPoint("BOTTOMRIGHT", -7, 7)

  local okT, tray = pcall(CreateFrame, "Frame", nil, w, "BackdropTemplate")
  if not okT or type(tray) ~= "table" then tray = CreateFrame("Frame", nil, w) end
  tray:SetPoint("BOTTOMLEFT", 10, 8)
  tray:SetPoint("BOTTOMRIGHT", -10, 8)
  tray:SetHeight(30)
  if type(tray.SetBackdrop) == "function" then
    tray:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    tray:SetBackdropColor(0.07, 0.05, 0.04, 0.94)
    tray:SetBackdropBorderColor(0.36, 0.28, 0.18, 0.95)
  end

  w.resetBtn = makeWoWButton(tray, 110, 22, ns.L("btnReset"), function() Settings:HandleResetClick() end)
  w.resetBtn:SetPoint("RIGHT", -5, 0)

  w.trayText = setShadow(ns.Fonts:String(tray, "OVERLAY", "HighlightSmall"))
  w.trayText:SetPoint("LEFT", 10, 0)
  w.trayText:SetPoint("RIGHT", w.resetBtn, "LEFT", -8, 0)
  w.trayText:SetJustifyH("LEFT")

  w.view = self:BuildView(leftInner, rightInner, w)

  if type(w.EnableKeyboard) == "function" then
    w:SetScript("OnKeyDown", function(selfFrame, key)
      if ns.Compat.InCombat() then return end
      if key == "ESCAPE" then
        if type(selfFrame.SetPropagateKeyboardInput) == "function" then pcall(selfFrame.SetPropagateKeyboardInput, selfFrame, false) end
        w:Hide()
      elseif type(selfFrame.SetPropagateKeyboardInput) == "function" then
        pcall(selfFrame.SetPropagateKeyboardInput, selfFrame, true)
      end
    end)
  end

  w:SetScript("OnShow", function()
    w.pbPadActive = true
    Settings:ApplyStandaloneScale()
    if not ns.Compat.InCombat() and type(w.EnableKeyboard) == "function" then
      pcall(w.EnableKeyboard, w, true)
      if type(w.SetPropagateKeyboardInput) == "function" then pcall(w.SetPropagateKeyboardInput, w, true) end
    end
    Settings:Refresh()
    if ns.Compat.IsGamepadMode() and not ns.Compat.ConsolePortActive() then
      ns.Gamepad:SyncBridge()
      local nodes = ns.Gamepad:CollectNodes(w)
      if nodes[1] then ns.Gamepad:SelectNode(w, nodes[1]) end
    end
  end)
  w:SetScript("OnHide", function()
    w.pbPadActive = false
    Settings:DisarmReset()
    if not ns.Compat.InCombat() and type(w.EnableKeyboard) == "function" then
      pcall(w.EnableKeyboard, w, false)
    end
    ns.Gamepad:SyncBridge()
  end)

  ns.Gamepad:Attach(w, function(_, key)
    if key == "PAD2" then w:Hide(); return true end
    return ns.Gamepad:Navigate(w, key)
  end)

  w:Hide()
  self.window = w
  self:ApplyStandaloneScale()
  return w
end

function Settings:Open()
  if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
    ns.Panel:SelectTab("settings")
    return
  end
  self:EnsureStandalone():Show()
end

function Settings:Toggle()
  if ns.Panel and ns.Panel.frame and ns.Panel.frame:IsShown() then
    ns.Panel:SelectTab(ns.Panel.activeTab == "settings" and "bags" or "settings")
    return
  end
  local w = self:EnsureStandalone()
  if w:IsShown() then w:Hide() else w:Show() end
end

function Settings:RegisterOptionsLauncher()
  if self.optionsRegistered then return end
  self.optionsRegistered = true

  local panel = CreateFrame("Frame")
  panel.name = "PadBag"

  local title = ns.Fonts:String(panel, "OVERLAY", "NormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("PadBag  v" .. ns.VERSION)

  local desc = ns.Fonts:String(panel, "OVERLAY", "Highlight")
  desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
  desc:SetWidth(520)
  desc:SetJustifyH("LEFT")
  desc:SetWordWrap(true)
  desc:SetText(ns.L("addonSummary"))
  self.optionsDesc = desc

  local openBtn = makeWoWButton(panel, 170, 26, ns.L("btnOpenSettings"), function()
    -- Never call HideUIPanel() in Gamepad Mode (taints FrameControlsManager / InputBindingManager).
    if not ns.Compat.IsGamepadMode() then
      if HideUIPanel and SettingsPanel and SettingsPanel:IsShown() then
        pcall(HideUIPanel, SettingsPanel)
      elseif HideUIPanel and InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then
        pcall(HideUIPanel, InterfaceOptionsFrame)
      end
    end
    Settings:Open()
  end)
  openBtn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
  self.optionsOpenBtn = openBtn

  if _G.Settings and type(_G.Settings.RegisterCanvasLayoutCategory) == "function" then
    local okCat, cat = pcall(_G.Settings.RegisterCanvasLayoutCategory, panel, panel.name)
    if okCat and cat and type(_G.Settings.RegisterAddOnCategory) == "function" then
      pcall(_G.Settings.RegisterAddOnCategory, cat)
    end
  elseif type(InterfaceOptions_AddCategory) == "function" then
    pcall(InterfaceOptions_AddCategory, panel)
  end
end
