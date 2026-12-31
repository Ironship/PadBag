-- PadBag: Inventory scanner, search & category filters, junk seller, throttled stack combiner, and deterministic sorter.
local _, ns = ...

local Engine = {
  running = false,
  mode = nil, -- "sort" | "combine" | "selljunk"
  lastActionTime = 0,
  stepsDone = 0,
  stepsTotal = 1,
  maxOps = 240,
  opsCount = 0,
  soldCount = 0,
  soldValue = 0,
  skipped = {},
  _bagRev = 0,
  _needsSortCache = nil,
  _uncachedItems = {},
  statusText = nil,
  lastSummary = nil,
  entries = {},
  stats = {
    totalSlots = 0,
    usedSlots = 0,
    freeSlots = 0,
    reagentFree = 0,
    reagentTotal = 0,
    junkCount = 0,
    junkValue = 0,
    stackableCount = 0,
    catCounts = { all = 0, gear = 0, consumable = 0, trade = 0, quest = 0, junk = 0 },
    bagMetas = {},
  },
}
ns.Engine = Engine

local CATEGORY_ORDER = {
  quest = 1,
  gear = 2,
  consumable = 3,
  trade = 4,
  misc = 5,
  junk = 6,
}

local function classifyItem(classID, subClassID, quality, isQuest, hasNoValue, isReagent)
  if isQuest or classID == 12 then return "quest" end
  if quality == 0 and not hasNoValue then return "junk" end
  if classID == 2 or classID == 4 then return "gear" end
  if classID == 0 then return "consumable" end
  if classID == 7 or classID == 9 or classID == 3 or isReagent then return "trade" end
  return "misc"
end

-- Profession tools that must never be treated as junk, even on clients that
-- report them as Poor/grey. Verified item IDs:
-- Skinning Knife 7005, Mining Pick 2901, Blacksmith Hammer 5956,
-- Arclight Spanner 6219, Gyromatic Micro-Adjustor 10498,
-- Fishing Poles 6256/6365/6366/6367/12225/19022,
-- Runed Copper/Silver/Golden/Truesilver/Arcanite Rods 6218/6339/11130/11145/16207.
local TOOL_ITEM_IDS = {
  [7005] = true, [2901] = true, [5956] = true, [6219] = true, [10498] = true,
  [6256] = true, [6365] = true, [6366] = true, [6367] = true, [12225] = true, [19022] = true,
  [6218] = true, [6339] = true, [11130] = true, [11145] = true, [16207] = true,
}

function Engine:IsProfessionTool(rec)
  if not rec or rec.empty then return false end
  if TOOL_ITEM_IDS[tonumber(rec.itemID)] then return true end
  local cid = tonumber(rec.classID)
  local scid = tonumber(rec.subClassID)
  -- All fishing poles across every expansion (Weapon / Fishing Poles).
  local weaponCls = (type(Enum) == "table" and Enum.ItemClass and Enum.ItemClass.Weapon) or 2
  local poleSub = (type(Enum) == "table" and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole) or 20
  if cid == weaponCls and scid == poleSub then return true end
  -- Retail profession tools & accessories (Enum.ItemClass.Profession = 19).
  local profCls = (type(Enum) == "table" and Enum.ItemClass and Enum.ItemClass.Profession) or 19
  if cid == profCls then return true end
  return false
end

-- A grey item is only junk-SELLABLE when it passes all safety and user junk rules:
-- never uncached items, quest items, readable books, openable containers, spell-usable
-- items, profession tools, or upgrades reported by DoesItDiePlus (StatsInfo) / registered
-- junk guards; optionally never equippable items or profession reagents/trade goods, and
-- never above the per-item value cap (copper, 0 = unlimited). Classification (`isJunk`)
-- stays quality-based so the Junk filter still shows grey items; the slot coin badge and
-- Sell Junk follow `IsJunkSellable`.
function Engine:IsJunkSellable(rec)
  if not rec or rec.empty or not rec.isJunk or rec.isQuest then return false end
  if type(rec.link) ~= "string" or rec.link == "" or (tonumber(rec.classID) or -1) < 0 then return false end
  if rec.readable == true or rec.hasLoot == true then return false end
  if self:IsProfessionTool(rec) then return false end
  if ns.Compat and type(ns.Compat.HasItemSpell) == "function" and ns.Compat.HasItemSpell(rec.link or rec.itemID) then
    return false
  end
  if ns.Compat and type(ns.Compat.IsProtectedUpgrade) == "function" and ns.Compat.IsProtectedUpgrade(rec) then
    return false
  end
  if ns.Requests and type(ns.Requests.GetItemSummary) == "function" then
    local sum = ns.Requests:GetItemSummary(rec.itemID, rec.name, rec.link)
    if sum then
      if (sum.myQty or 0) > 0 then return false end
      if (sum.othersQty or 0) > 0 then
        local bind = ns.Compat and ns.Compat.GetBagItemBindState
          and ns.Compat.GetBagItemBindState(rec.bag, rec.slot, rec.isBound, rec.bindType, rec.link)
        if bind ~= "soulbound" then return false end
      end
    end
  end
  local db = ns.db
  if db then
    if db.junkExcludeEquippable ~= false then
      if ns.Compat and type(ns.Compat.IsEquippableItem) == "function" then
        if ns.Compat.IsEquippableItem(rec) then return false end
      elseif type(rec.equipLoc) == "string" and rec.equipLoc ~= ""
          and rec.equipLoc ~= "INVTYPE_NON_EQUIP" and rec.equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
        return false
      end
    end
    if db.junkExcludeProfessions ~= false
        and (rec.isCraftingReagent == true or rec.category == "trade"
          or rec.classID == 7 or rec.classID == 5 or rec.classID == 3 or rec.classID == 9) then
      return false
    end
    local cap = tonumber(db.junkMaxValue) or 0
    if cap > 0 and (tonumber(rec.sellPrice) or 0) > cap then return false end
  end
  return true
end

function Engine:BuildSlotRecord(bag, slot, bagMeta)
  local info = ns.Compat.GetBagItemInfo(bag, slot)
  if not info then
    return {
      bag = bag,
      slot = slot,
      empty = true,
      bagName = bagMeta and bagMeta.name or "",
      bagType = bagMeta and bagMeta.bagType or 0,
      isReagentBag = bagMeta and bagMeta.isReagent or false,
    }
  end

  local name, _, infoQuality, baseIlvl, _, itemType, itemSubType, maxStack, equipLoc, infoIcon, sellPrice, classID, subClassID, bindType, _, _, isCraftingReagent =
    ns.Compat.GetItemInfo(info.link or info.itemID)
  if name == nil and info.itemID then
    self._uncachedItems[info.itemID] = true
  end
  if classID == nil then
    local _, _, _, instEquipLoc, instIcon, instClassID, instSubClassID = ns.Compat.GetItemInfoInstant(info.link or info.itemID)
    classID = instClassID
    subClassID = instSubClassID
    equipLoc = equipLoc or instEquipLoc
    infoIcon = infoIcon or instIcon
  end

  local quality = info.quality
  if quality == nil or quality < 0 then quality = infoQuality or 1 end
  local isQuest = ns.Compat.GetBagItemQuestInfo(bag, slot)
  local category = classifyItem(classID, subClassID, quality, isQuest, info.hasNoValue, isCraftingReagent)
  local ilvl = nil
  if classID == 2 or classID == 4 then
    ilvl = ns.Compat.GetDetailedItemLevel(info.link) or tonumber(baseIlvl)
  end

  return {
    bag = bag,
    slot = slot,
    empty = false,
    itemID = info.itemID,
    link = info.link,
    name = name or (info.link and info.link:match("%[(.-)%]")) or ("Item #" .. tostring(info.itemID)),
    icon = info.icon or infoIcon or "Interface\\Icons\\INV_Misc_QuestionMark",
    count = info.count or 1,
    maxStack = tonumber(maxStack) or 1,
    quality = quality,
    locked = info.locked,
    isBound = info.isBound,
    readable = info.readable,
    hasLoot = info.hasLoot == true,
    hasNoValue = info.hasNoValue,
    sellPrice = tonumber(sellPrice) or 0,
    classID = classID or -1,
    subClassID = subClassID or 0,
    itemType = itemType or "",
    itemSubType = itemSubType or "",
    equipLoc = equipLoc or "",
    bindType = bindType,
    isQuest = isQuest or classID == 12,
    isJunk = (quality == 0 and not info.hasNoValue and (tonumber(sellPrice) or 0) > 0),
    isCraftingReagent = isCraftingReagent == true,
    ilvl = ilvl,
    category = category,
    bagName = bagMeta and bagMeta.name or "",
    bagType = bagMeta and bagMeta.bagType or 0,
    isReagentBag = bagMeta and bagMeta.isReagent or false,
  }
end

local function matchesSearch(rec, q)
  if q == "" then return true end
  if rec.empty then return false end
  if q == "junk" or q == "grey" or q == "gray" then return rec.isJunk or rec.quality == 0 end
  if q == "quest" then return rec.isQuest end
  if q == "boe" then return rec.bindType == 2 and not rec.isBound end
  if q == "soulbound" or q == "bop" then return rec.isBound == true end
  if q == "reagent" or q == "trade" then return rec.category == "trade" or rec.isCraftingReagent end
  if q == "gear" or q == "equip" then return rec.category == "gear" end
  local lowName = rec._lowName
  if not lowName then
    lowName = ns.Compat.LowerUTF8(rec.name)
    rec._lowName = lowName
  end
  if lowName:find(q, 1, true) then return true end
  if rec.itemType ~= "" and ns.Compat.LowerUTF8(rec.itemType):find(q, 1, true) then return true end
  if rec.itemSubType ~= "" and ns.Compat.LowerUTF8(rec.itemSubType):find(q, 1, true) then return true end
  return false
end

function Engine:Scan(filterBagID, category, searchText, showEmpty)
  local bagIDs = ns.Compat.GetPlayerBagIDs(true)
  local stats = {
    totalSlots = 0,
    usedSlots = 0,
    freeSlots = 0,
    reagentFree = 0,
    reagentTotal = 0,
    junkCount = 0,
    junkValue = 0,
    stackableCount = 0,
    catCounts = { all = 0, gear = 0, consumable = 0, trade = 0, quest = 0, junk = 0 },
    bagMetas = {},
  }

  local q = ns.Compat.LowerUTF8(tostring(searchText or ""):match("^%s*(.-)%s*$") or "")
  local cat = category or "all"
  local filtered = {}
  local partialSeen = {}
  local firstEmpty = nil

  for _, bag in ipairs(bagIDs) do
    local meta = ns.Compat.GetBagMeta(bag)
    if meta.slots > 0 or (bag >= 0 and bag <= (NUM_BAG_SLOTS or 4)) then
      stats.bagMetas[#stats.bagMetas + 1] = meta
    end
    if not meta.isKeyring then
      if meta.isReagent then
        stats.reagentTotal = stats.reagentTotal + meta.slots
        stats.reagentFree = stats.reagentFree + meta.free
      else
        stats.totalSlots = stats.totalSlots + meta.slots
        stats.freeSlots = stats.freeSlots + meta.free
      end
    end

    local includeThisBag = (filterBagID == nil and not meta.isKeyring) or (filterBagID == bag)
    for slot = 1, meta.slots do
      local rec = self:BuildSlotRecord(bag, slot, meta)
      if not rec.empty then
        if not meta.isKeyring and not meta.isReagent then
          stats.usedSlots = stats.usedSlots + 1
        end
        if self:IsJunkSellable(rec) then
          stats.junkCount = stats.junkCount + 1
          stats.junkValue = stats.junkValue + (rec.sellPrice * rec.count)
        end
        if not meta.isKeyring and rec.maxStack > 1 and rec.count < rec.maxStack then
          if partialSeen[rec.itemID] then
            stats.stackableCount = stats.stackableCount + 1
          else
            partialSeen[rec.itemID] = true
          end
        end
        if includeThisBag then
          stats.catCounts.all = (stats.catCounts.all or 0) + 1
          if rec.category and stats.catCounts[rec.category] ~= nil then
            stats.catCounts[rec.category] = stats.catCounts[rec.category] + 1
          end
          local catOk = (cat == "all") or (rec.category == cat)
          if catOk and matchesSearch(rec, q) then
            filtered[#filtered + 1] = rec
          end
        end
      else
        if includeThisBag then
          if not firstEmpty then firstEmpty = rec end
          if showEmpty and cat == "all" and q == "" then
            filtered[#filtered + 1] = rec
          end
        end
      end
    end
  end

  -- When empty slots are hidden, hide them completely unless the bag has zero visible items.
  if not showEmpty and #filtered == 0 and cat == "all" and q == "" and firstEmpty then
    filtered[#filtered + 1] = firstEmpty
  end

  self.stats = stats
  self.entries = filtered
  return filtered, stats
end

------------------------------------------------------------------------
-- Throttled Batch Engine (Sell Junk, Combine Stacks, Custom Sort)
------------------------------------------------------------------------

local ticker = CreateFrame("Frame")
ticker:Hide()

function Engine:IsRunning()
  return self.running == true
end

function Engine:GetProgress()
  if not self.running then return 0, 0, 1 end
  local total = math.max(1, self.stepsTotal or 1)
  return math.max(0, math.min(1, (self.stepsDone or 0) / total)), self.stepsDone or 0, total
end

function Engine:Finish(reason, customSummary)
  local wasRunning = self.running
  local mode = self.mode
  self.running = false
  self.mode = nil
  self._needsSortCache = nil
  ticker:Hide()

  if not wasRunning then return end

  local summary = customSummary
  if reason == "stopped" then
    summary = ns.L("statusStopped")
  elseif not summary then
    if mode == "selljunk" then
      if self.soldCount > 0 then
        summary = ns.L("statusSoldJunk", self.soldCount, ns.Compat.FormatMoney(self.soldValue))
      else
        summary = ns.L("statusNoJunk")
      end
    elseif mode == "combine" then
      summary = self.stepsDone > 0 and ns.L("statusCombined", self.stepsDone) or ns.L("statusAlreadyClean")
    elseif mode == "sort" then
      summary = ns.L("statusSorted")
    end
  end

  if summary and reason ~= "silent" then
    self.lastSummary = summary
    self.statusText = summary
    if ns.db and ns.db.printSummary then ns.Print(summary) end
    ns.Compat.PlaySound(mode == "selljunk" and self.soldCount > 0 and "coin" or "done")
  end

  if reason == "done" and ns.Panel and ns.Panel.OnEngineFinish then
    if mode == "sort" or (mode == "combine" and (self.stepsDone or 0) > 0) or (mode == "selljunk" and (self.soldCount or 0) > 0) then
      ns.Panel:OnEngineFinish(mode)
    end
  end

  if ns.Panel and ns.Panel.RequestRefresh then ns.Panel:RequestRefresh() end
end

function Engine:Stop(notify)
  if not self.running then return end
  self:Finish(notify and "stopped" or "silent")
end

local function anyLockedInBags(bagIDs)
  for _, bag in ipairs(bagIDs) do
    local n = ns.Compat.GetBagNumSlots(bag)
    for slot = 1, n do
      local info = ns.Compat.GetBagItemInfo(bag, slot)
      if info and info.locked then return true end
    end
  end
  return false
end

local MAX_PAIR_RETRIES = 3

local function resolveCombineDirection(prev, cur)
  local prevSpec = prev.isReagent or prev.bagType ~= 0
  local curSpec = cur.isReagent or cur.bagType ~= 0
  if not prevSpec and not curSpec then
    return cur, prev
  elseif prevSpec and not curSpec then
    -- General -> Reagent/Specialty
    return cur, prev
  elseif not prevSpec and curSpec then
    -- General -> Reagent/Specialty (never pull out of Reagent/Specialty!)
    return prev, cur
  elseif prev.isReagent == cur.isReagent and prev.bagType == cur.bagType then
    -- Same specialty or reagent bag type
    return cur, prev
  end
  return nil, nil
end

function Engine:FindNextCombinePair(ignoreSkipped)
  local bagIDs = ns.Compat.GetPlayerBagIDs(false)
  local partials = {}
  for _, bag in ipairs(bagIDs) do
    local meta = ns.Compat.GetBagMeta(bag)
    local isReagent = meta.isReagent == true
    local bagType = tonumber(meta.bagType) or 0
    for slot = 1, meta.slots do
      local info = ns.Compat.GetBagItemInfo(bag, slot)
      if info and info.itemID and not info.locked then
        local _, _, _, _, _, _, _, maxStack = ns.Compat.GetItemInfo(info.link or info.itemID)
        maxStack = tonumber(maxStack) or 1
        if maxStack > 1 and info.count < maxStack then
          local key = info.itemID
          local cur = {
            bag = bag,
            slot = slot,
            count = info.count,
            bagType = bagType,
            isReagent = isReagent,
          }
          local bucket = partials[key]
          if bucket then
            for i = 1, #bucket do
              local src, dst = resolveCombineDirection(bucket[i], cur)
              if src and dst then
                local pairKey = string.format("%d:%d:%d>%d:%d:%d", src.bag, src.slot, key, dst.bag, dst.slot, key)
                if ignoreSkipped or (self.skipped[pairKey] or 0) < MAX_PAIR_RETRIES then
                  return src.bag, src.slot, dst.bag, dst.slot, pairKey
                end
              end
            end
            bucket[#bucket + 1] = cur
          else
            partials[key] = { cur }
          end
        end
      end
    end
  end
  return nil
end

local function sortComparator(a, b, mode)
  if mode == "quality" then
    if a.quality ~= b.quality then return a.quality > b.quality end
    local na, nb = a._lowName or "", b._lowName or ""
    if na ~= nb then return na < nb end
    if a.itemID ~= b.itemID then return a.itemID < b.itemID end
    return a.count > b.count
  end
  -- Default: category -> quality -> ilvl -> name -> itemID -> count
  local ca = CATEGORY_ORDER[a.category] or 5
  local cb = CATEGORY_ORDER[b.category] or 5
  if ca ~= cb then return ca < cb end
  if a.quality ~= b.quality then return a.quality > b.quality end
  local ia, ib = a.ilvl or 0, b.ilvl or 0
  if ia ~= ib then return ia > ib end
  local na, nb = a._lowName or "", b._lowName or ""
  if na ~= nb then return na < nb end
  if a.itemID ~= b.itemID then return a.itemID < b.itemID end
  return a.count > b.count
end

function Engine:CollectGeneralSortData()
  -- Sort general-purpose bags (bagType == 0, non-reagent, non-keyring) safely without violating bag families.
  local bagIDs = ns.Compat.GetPlayerBagIDs(false)
  local slots = {}
  local items = {}
  local lowerUTF8 = ns.Compat.LowerUTF8

  for _, bag in ipairs(bagIDs) do
    local meta = ns.Compat.GetBagMeta(bag)
    if meta.slots > 0 and meta.bagType == 0 and not meta.isReagent and not meta.isKeyring then
      for slot = 1, meta.slots do
        local rec = self:BuildSlotRecord(bag, slot, meta)
        slots[#slots + 1] = rec
        if not rec.empty then
          if not rec._lowName then rec._lowName = lowerUTF8(rec.name) end
          items[#items + 1] = rec
        end
      end
    end
  end

  if #items <= 1 then return slots, items, nil end

  local sortMode = (ns.db and ns.db.sortMode) or "category"
  local desired = {}
  for i = 1, #items do desired[i] = items[i] end
  table.sort(desired, function(a, b) return sortComparator(a, b, sortMode) end)
  return slots, items, desired
end

function Engine:FindNextSortSwap(ignoreSkipped)
  local slots, items, desired = self:CollectGeneralSortData()
  if not desired or #items <= 1 then return nil end

  local bySig = {}
  for j = 1, #slots do
    local s = slots[j]
    if not s.empty and not s.locked then
      local sig = string.format("%d:%d:%d", s.itemID or 0, s.count or 1, s.quality or 1)
      local bucket = bySig[sig]
      if not bucket then
        bySig[sig] = { j }
      else
        bucket[#bucket + 1] = j
      end
    end
  end

  local reverse = ns.db and ns.db.sortReverse == true
  for rank = 1, #desired do
    local targetIdx = reverse and (#slots - rank + 1) or rank
    local dst = slots[targetIdx]
    local want = desired[rank]
    if dst and want and not dst.locked then
      local same = (not dst.empty) and dst.itemID == want.itemID and dst.count == want.count and dst.quality == want.quality
      if not same then
        local sig = string.format("%d:%d:%d", want.itemID or 0, want.count or 1, want.quality or 1)
        local bucket = bySig[sig]
        if bucket then
          for bi = 1, #bucket do
            local j = bucket[bi]
            local s = slots[j]
            local alreadySettled = reverse and (j > targetIdx) or (j < targetIdx)
            if j ~= targetIdx and not alreadySettled then
              local swapKey = string.format("%d:%d:%d<>%d:%d:%d",
                s.bag, s.slot, s.itemID or 0, dst.bag, dst.slot, dst.itemID or 0)
              if ignoreSkipped or (self.skipped[swapKey] or 0) < MAX_PAIR_RETRIES then
                return s.bag, s.slot, dst.bag, dst.slot, swapKey
              end
            end
          end
        end
      end
    end
  end
  return nil
end

function Engine:NeedsSort()
  if self.running then return false end
  local mode = (ns.db and ns.db.sortMode) or "category"
  if mode == "native" and ns.Compat.HasNativeSort() then
    return ((self.stats and self.stats.usedSlots) or 0) > 1
  end
  local reverse = (ns.db and ns.db.sortReverse == true) and "1" or "0"
  local cacheKey = mode .. ":" .. reverse .. ":" .. tostring(self._bagRev or 0)
  if self._needsSortCache and self._needsSortCache.key == cacheKey then
    return self._needsSortCache.val
  end

  local needed = false
  if self:FindNextCombinePair(true) ~= nil then
    needed = true
  else
    local slots, items, desired = self:CollectGeneralSortData()
    if desired and #items > 1 then
      local rev = (reverse == "1")
      for rank = 1, #desired do
        local targetIdx = rev and (#slots - rank + 1) or rank
        local dst = slots[targetIdx]
        local want = desired[rank]
        if dst and want then
          local same = (not dst.empty) and dst.itemID == want.itemID and dst.count == want.count and dst.quality == want.quality
          if not same then
            needed = true
            break
          end
        end
      end
    end
  end

  self._needsSortCache = { key = cacheKey, val = needed }
  return needed
end

function Engine:FindNextJunkSlot()
  local bagIDs = ns.Compat.GetPlayerBagIDs(false)
  for _, bag in ipairs(bagIDs) do
    local meta = ns.Compat.GetBagMeta(bag)
    for slot = 1, meta.slots do
      local rec = self:BuildSlotRecord(bag, slot, meta)
      if not rec.empty and not rec.locked and self:IsJunkSellable(rec) then
        local key = bag .. ":" .. slot .. ":" .. rec.itemID
        if not self.skipped[key] then
          return rec, key
        end
      end
    end
  end
  return nil
end

function Engine:Step()
  if not self.running then
    ticker:Hide()
    return
  end
  if ns.Compat.InCombat() then
    self:Finish("stopped")
    return
  end
  local now = GetTime()
  local interval = (ns.db and tonumber(ns.db.sortInterval)) or 0.08
  if self.mode == "selljunk" then interval = math.max(interval, 0.12) end
  if now - (self.lastActionTime or 0) < interval then return end

  if self.mode == "selljunk" then
    if ns.Compat.GetInteractionContext() ~= "merchant" then
      self:Finish("done")
      return
    end
    local rec, key = self:FindNextJunkSlot()
    if not rec then
      self:Finish("done")
      return
    end
    self.opsCount = (self.opsCount or 0) + 1
    if self.opsCount > self.maxOps then
      self:Finish("done")
      return
    end
    self.lastActionTime = now
    self.skipped[key] = true
    ns.Compat.UseBagItemUnsafe(rec.bag, rec.slot)
    self.soldCount = (self.soldCount or 0) + 1
    self.soldValue = (self.soldValue or 0) + (rec.sellPrice * rec.count)
    self.stepsDone = self.soldCount
    self.statusText = ns.L("statusSellingJunk", self.soldCount, self.stepsTotal)
    if ns.Panel and ns.Panel.UpdateTrayText then ns.Panel:UpdateTrayText() end
    return
  end

  local bagIDs = ns.Compat.GetPlayerBagIDs(false)
  if anyLockedInBags(bagIDs) then
    self.lastActionTime = now
    return
  end

  self.opsCount = (self.opsCount or 0) + 1
  if self.opsCount > self.maxOps then
    self:Finish("done")
    return
  end

  if type(ClearCursor) == "function" then pcall(ClearCursor) end

  -- Both "combine" and "sort" combine partial stacks first.
  local sBag, sSlot, dBag, dSlot, pairKey = self:FindNextCombinePair()
  if sBag then
    self.lastActionTime = now
    self.skipped[pairKey] = (self.skipped[pairKey] or 0) + 1
    ns.Compat.PickupBagItem(sBag, sSlot)
    ns.Compat.PickupBagItem(dBag, dSlot)
    if type(ClearCursor) == "function" then pcall(ClearCursor) end
    if ns.Panel and ns.Panel.OnEngineSlotTouch then
      ns.Panel:OnEngineSlotTouch(dBag, dSlot, "combine")
    end
    self.stepsDone = (self.stepsDone or 0) + 1
    self.statusText = self.mode == "combine" and ns.L("statusCombining", self.stepsDone) or ns.L("statusSorting", self.stepsDone)
    if ns.Panel and ns.Panel.UpdateTrayText then ns.Panel:UpdateTrayText() end
    return
  end

  if self.mode == "combine" then
    self:Finish("done")
    return
  end

  if self.mode == "sort" then
    local aBag, aSlot, bBag, bSlot, swapKey = self:FindNextSortSwap()
    if not aBag then
      self:Finish("done")
      return
    end
    self.lastActionTime = now
    self.skipped[swapKey] = (self.skipped[swapKey] or 0) + 1
    ns.Compat.PickupBagItem(aBag, aSlot)
    ns.Compat.PickupBagItem(bBag, bSlot)
    if type(ClearCursor) == "function" then pcall(ClearCursor) end
    if ns.Panel and ns.Panel.OnEngineSlotTouch then
      ns.Panel:OnEngineSlotTouch(bBag, bSlot, "sort")
    end
    self.stepsDone = (self.stepsDone or 0) + 1
    self.stepsTotal = math.max(self.stepsTotal, self.stepsDone + 4)
    self.statusText = ns.L("statusSorting", self.stepsDone)
    if ns.Panel and ns.Panel.UpdateTrayText then ns.Panel:UpdateTrayText() end
  end
end

ticker:SetScript("OnUpdate", function()
  if Engine.running then Engine:Step() else ticker:Hide() end
end)

function Engine:StartCombine()
  if ns.Compat.InCombat() then
    ns.Print(ns.L("chatCombatBlocked"))
    return false
  end
  if self.running then self:Stop(false) end
  self.running = true
  self.mode = "combine"
  self.opsCount = 0
  self.stepsDone = 0
  self.stepsTotal = math.max(1, (self.stats and self.stats.stackableCount) or 1)
  self.skipped = {}
  self.lastActionTime = 0
  self.statusText = ns.L("statusCombining", 0)
  ticker:Show()
  self:Step()
  return true
end

function Engine:StartSort()
  if ns.Compat.InCombat() then
    ns.Print(ns.L("chatCombatBlocked"))
    return false
  end
  if self.running then self:Stop(false) end

  local mode = (ns.db and ns.db.sortMode) or "category"
  if mode == "native" and ns.Compat.HasNativeSort() then
    ns.Compat.SortBagsNative()
    self._needsSortCache = nil
    self.lastSummary = ns.L("statusSorted")
    self.statusText = self.lastSummary
    if ns.db and ns.db.printSummary then ns.Print(self.lastSummary) end
    ns.Compat.PlaySound("done")
    if ns.Panel and ns.Panel.OnEngineFinish then ns.Panel:OnEngineFinish("sort") end
    if ns.Panel and ns.Panel.RequestRefresh then ns.Panel:RequestRefresh() end
    return true
  end

  self.running = true
  self.mode = "sort"
  self.opsCount = 0
  self.stepsDone = 0
  self.stepsTotal = math.max(8, (self.stats and self.stats.usedSlots) or 12)
  self.skipped = {}
  self.lastActionTime = 0
  self.statusText = ns.L("statusSorting", 0)
  ticker:Show()
  self:Step()
  return true
end

function Engine:SellJunk(isAuto)
  if ns.Compat.InCombat() then
    if not isAuto then ns.Print(ns.L("chatCombatBlocked")) end
    return false
  end
  self:Scan(nil, "all", "", false)
  local count = self.stats.junkCount or 0
  local val = self.stats.junkValue or 0
  if count <= 0 then
    if not isAuto then
      self.statusText = ns.L("statusNoJunk")
      self.lastSummary = self.statusText
      ns.Print(ns.L("statusNoJunk"))
      if ns.Panel and ns.Panel.UpdateTrayText then ns.Panel:UpdateTrayText() end
    end
    return false
  end
  if ns.Compat.GetInteractionContext() ~= "merchant" then
    local msg = ns.L("statusJunkPreview", count, ns.Compat.FormatMoney(val))
    self.statusText = msg
    self.lastSummary = msg
    ns.Print(msg)
    if ns.Panel and ns.Panel.UpdateTrayText then ns.Panel:UpdateTrayText() end
    return false
  end
  if self.running then self:Stop(false) end
  self.running = true
  self.mode = "selljunk"
  self.opsCount = 0
  self.stepsDone = 0
  self.stepsTotal = count
  self.soldCount = 0
  self.soldValue = 0
  self.skipped = {}
  self.lastActionTime = 0
  self.statusText = ns.L("statusSellingJunk", 0, count)
  ticker:Show()
  self:Step()
  return true
end

function Engine:ContextTransfer(bag, slot)
  if ns.Compat.InCombat() then return false end
  local ctx = ns.Compat.GetInteractionContext()
  if ctx == "bank" and type(_G.PadBankAPI) == "table" and type(_G.PadBankAPI.IsLiveOpen) == "function" and _G.PadBankAPI.IsLiveOpen()
      and type(_G.PadBankAPI.DepositBagSlot) == "function" then
    local ok, moved = pcall(_G.PadBankAPI.DepositBagSlot, bag, slot)
    if ok and moved then
      ns.Compat.PlaySound("click")
      return true
    end
    return false
  end
  local padMailShown = type(_G.PadMailAPI) == "table"
    and type(_G.PadMailAPI.IsLiveOpen) == "function" and _G.PadMailAPI.IsLiveOpen()
    and (type(_G.PadMailAPI.IsShown) ~= "function" or _G.PadMailAPI.IsShown() == true)
  if ctx == "mail" and padMailShown and type(_G.PadMailAPI.AttachBagSlot) == "function" then
    if type(_G.PadMailAPI.IsSendTabOpen) == "function" and not _G.PadMailAPI.IsSendTabOpen() then
      return false
    end
    local ok, attached = pcall(_G.PadMailAPI.AttachBagSlot, bag, slot)
    return ok and attached == true
  end
  if ctx == "mail" and not (type(_G.SendMailFrame) == "table" and _G.SendMailFrame:IsShown()) then
    return false
  end
  if ctx == "merchant" or ctx == "bank" or ctx == "mail" or ctx == "trade" then
    ns.Compat.UseBagItemUnsafe(bag, slot)
    ns.Compat.PlaySound(ctx == "merchant" and "coin" or "click")
    return true
  end
  return false
end

function Engine:DeleteItem(bag, slot)
  if ns.Compat.InCombat() then return false end
  if type(ClearCursor) == "function" then pcall(ClearCursor) end
  ns.Compat.PickupBagItem(bag, slot)
  if type(CursorHasItem) == "function" and CursorHasItem() and type(DeleteCursorItem) == "function" then
    pcall(DeleteCursorItem)
    ns.Compat.PlaySound("warn")
    return true
  end
  return false
end

function Engine:OnLockChanged()
  -- Allow immediate next tick once server confirms unlock, without invalidating bag rev.
  if self.running then
    self.lastActionTime = 0
  end
end

function Engine:OnBagUpdate()
  self._bagRev = (self._bagRev or 0) + 1
  self._needsSortCache = nil
  -- Allow immediate next tick once server confirms move/unlock, and clear transient retries.
  if self.running then
    self.lastActionTime = 0
    if self.mode == "sort" or self.mode == "combine" then
      for k, v in pairs(self.skipped) do
        if type(v) == "number" and v < MAX_PAIR_RETRIES then
          self.skipped[k] = nil
        end
      end
    end
  end
end
