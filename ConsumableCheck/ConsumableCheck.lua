local ADDON = ...
local DB


local WHITE = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\FRIZQT__.TTF"
local C = {
  bg     = {0.07, 0.07, 0.08, 0.94},
  bar    = {0.11, 0.11, 0.13, 1},
  border = {0, 0, 0, 1},
  accent = {0.10, 0.72, 0.90},
  green  = {0.25, 0.85, 0.40},
  red    = {0.95, 0.30, 0.30},
  grey   = {0.60, 0.60, 0.62},
  stripe = {1, 1, 1, 0.035},
}


local defaults = {
  autoOnReadyCheck = true,
  autoHideSeconds = 20,
  profiles = {},
  checks = {
    { label = "Flask/Elixir", enabled = true, patterns = {
        "^Flask of", "^Elixir of", "^Greater .- Elixir", "Spirit of Zanza",
        "Greater Defense", "Mageblood", "Gift of Arthas",
    }},
    { label = "Food", enabled = true, patterns = { "^Well Fed" } },
    { label = "Juju/Firewater", enabled = false, patterns = { "^Juju", "Winterfall Firewater" } },
    { label = "Fortitude", enabled = true, patterns = { "^Power Word: Fortitude", "^Prayer of Fortitude" } },
    { label = "Mark of the Wild", enabled = true, patterns = { "^Mark of the Wild", "^Gift of the Wild" } },
    { label = "Arcane Intellect", enabled = true, skip = { WARRIOR = true, ROGUE = true },
      patterns = { "^Arcane Intellect", "^Arcane Brilliance" } },
    { label = "Divine Spirit", enabled = true, skip = { WARRIOR = true, ROGUE = true },
      patterns = { "^Divine Spirit", "^Prayer of Spirit" } },
    { label = "Kings", enabled = true, patterns = { "Blessing of Kings" } },
    { label = "Might", enabled = true, skip = { MAGE = true, WARLOCK = true, PRIEST = true },
      patterns = { "Blessing of Might" } },
    { label = "Wisdom", enabled = true, skip = { WARRIOR = true, ROGUE = true },
      patterns = { "Blessing of Wisdom" } },
    { label = "Salvation", enabled = true, skip = { WARRIOR = true, DRUID = true, PALADIN = true },
      patterns = { "Blessing of Salvation" } },
  },
}


local function copy(t) local n = {} for k,v in pairs(t) do n[k] = type(v)=="table" and copy(v) or v end return n end
local function Print(...) print("|cff1ab8e6ConsumableCheck:|r", ...) end


-- ===== skin helpers =====
local function Backdrop(f, bg, border)
  f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
  f:SetBackdropColor(unpack(bg or C.bg))
  f:SetBackdropBorderColor(unpack(border or C.border))
end


local function Text(parent, size, color, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFont(FONT, size or 13, "OUTLINE")
  fs:SetShadowOffset(0, 0)
  local c = color or {1, 1, 1}
  fs:SetTextColor(c[1], c[2], c[3])
  fs:SetJustifyH(justify or "LEFT")
  return fs
end


local function CreateCloseButton(parent, onClick)
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(18, 18)
  Backdrop(b, C.bar, C.border)
  b.x = Text(b, 13, C.grey, "CENTER")
  b.x:SetPoint("CENTER", 0, 0); b.x:SetText("x")
  b:SetScript("OnEnter", function(s) s:SetBackdropColor(0.5, 0.1, 0.1, 1); s.x:SetTextColor(1, 1, 1) end)
  b:SetScript("OnLeave", function(s) s:SetBackdropColor(unpack(C.bar)); s.x:SetTextColor(unpack(C.grey)) end)
  b:SetScript("OnClick", onClick)
  return b
end


local function CreateFlatButton(parent, label, w, h, onClick)
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(w, h)
  Backdrop(b, C.bar, C.border)
  b.text = Text(b, 11, {0.9, 0.9, 0.9}, "CENTER")
  b.text:SetPoint("CENTER"); b.text:SetText(label)
  b:SetScript("OnEnter", function(s) s:SetBackdropBorderColor(unpack(C.accent)) end)
  b:SetScript("OnLeave", function(s) s:SetBackdropBorderColor(unpack(C.border)) end)
  b:SetScript("OnMouseDown", function(s) s.text:SetPoint("CENTER", 0, -1) end)
  b:SetScript("OnMouseUp", function(s) s.text:SetPoint("CENTER", 0, 0) end)
  b:SetScript("OnClick", onClick)
  return b
end


local function CreateCheck(parent, label, onToggle)
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(16, 16)
  Backdrop(b, {0.03, 0.03, 0.04, 1}, {0.25, 0.25, 0.28, 1})
  b.mark = b:CreateTexture(nil, "OVERLAY")
  b.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  b.mark:SetPoint("TOPLEFT", -4, 4); b.mark:SetPoint("BOTTOMRIGHT", 4, -4)
  b.mark:SetVertexColor(unpack(C.accent)); b.mark:SetDesaturated(false)
  b.text = Text(b, 12, {0.88, 0.88, 0.9})
  b.text:SetPoint("LEFT", b, "RIGHT", 8, 0); b.text:SetText(label or "")
  b.checked = false; b.mark:Hide(); b.onToggle = onToggle
  function b:SetChecked(v) self.checked = v and true or false; self.mark:SetShown(self.checked) end
  function b:GetChecked() return self.checked end
  b:SetScript("OnEnter", function(s) s:SetBackdropBorderColor(unpack(C.accent)) end)
  b:SetScript("OnLeave", function(s) s:SetBackdropBorderColor(0.25, 0.25, 0.28, 1) end)
  b:SetScript("OnClick", function(s)
    s:SetChecked(not s.checked)
    if s.onToggle then s.onToggle(s.checked) end
  end)
  return b
end


local function CreateWindow(name, w, h, title)
  local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
  f:SetSize(w, h); f:SetFrameStrata("DIALOG")
  Backdrop(f, C.bg, C.border)
  f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton"); f:SetClampedToScreen(true)
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f.bar = CreateFrame("Frame", nil, f, "BackdropTemplate")
  f.bar:SetPoint("TOPLEFT", 1, -1); f.bar:SetPoint("TOPRIGHT", -1, -1); f.bar:SetHeight(24)
  Backdrop(f.bar, C.bar, C.bar)
  f.accent = f.bar:CreateTexture(nil, "OVERLAY")
  f.accent:SetTexture(WHITE); f.accent:SetVertexColor(unpack(C.accent))
  f.accent:SetPoint("BOTTOMLEFT"); f.accent:SetPoint("BOTTOMRIGHT"); f.accent:SetHeight(1)
  f.title = Text(f.bar, 12, {1, 1, 1})
  f.title:SetPoint("LEFT", 8, 0); f.title:SetText(title)
  f.close = CreateCloseButton(f.bar, function() f:Hide() end)
  f.close:SetPoint("RIGHT", -3, 0)
  f:Hide()
  tinsert(UISpecialFrames, name)
  return f
end


-- ===== logic =====
local function InstanceName() return (GetInstanceInfo()) or "World" end
local function ActiveProfile() return DB.profiles[InstanceName()] end
local function IsEnabled(c)
  local p = ActiveProfile()
  if p and p[c.label] ~= nil then return p[c.label] end
  return c.enabled
end
local function SetEnabled(c, v)
  local p = ActiveProfile()
  if p then p[c.label] = v else c.enabled = v end
end


local function GetBuffNames(unit)
  local names = {}
  if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
    for i = 1, 40 do
      local a = C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL")
      if not a then break end
      names[#names+1] = a.name
    end
  else
    for i = 1, 40 do
      local n = UnitBuff(unit, i)
      if not n then break end
      names[#names+1] = n
    end
  end
  return names
end


local function Matches(c, name)
  if type(name) ~= "string" then return false end
  for _, p in ipairs(c.patterns) do
    if c.plain then
      if name:lower():find(p:lower(), 1, true) then return true end
    elseif name:find(p) then return true end
  end
  return false
end


local function GroupUnits()
  local units = {}
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do units[#units+1] = "raid"..i end
  else
    units[1] = "player"
    for i = 1, GetNumSubgroupMembers() do units[#units+1] = "party"..i end
  end
  return units
end


local function Scan()
  local results = {}
  for _, unit in ipairs(GroupUnits()) do
    if UnitExists(unit) and UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) then
      local names = GetBuffNames(unit)
      local r = { name = UnitName(unit), class = select(2, UnitClass(unit)), missing = {}, found = {}, buffs = names }
      for _, c in ipairs(DB.checks) do
        if IsEnabled(c) and not (c.skip and c.skip[r.class]) then
          local hit
          for _, n in ipairs(names) do if Matches(c, n) then hit = n break end end
          if hit then r.found[#r.found+1] = { c.label, hit } else r.missing[#r.missing+1] = c.label end
        end
      end
      results[#results+1] = r
    end
  end
  table.sort(results, function(a, b) return a.name < b.name end)
  return results
end


-- ===== results window =====
local ROW_H = 18
local f = CreateWindow("ConsumableCheckFrame", 300, 90, "ConsumableCheck")
f:SetPoint("CENTER", 0, 150)


f.footer = CreateFrame("Frame", nil, f)
f.footer:SetPoint("BOTTOMLEFT", 6, 6); f.footer:SetPoint("BOTTOMRIGHT", -6, 6); f.footer:SetHeight(20)
local lastAll = false
local ShowResults
f.rescan = CreateFlatButton(f.footer, "Rescan", 70, 20, function() ShowResults(false, lastAll) end)
f.rescan:SetPoint("LEFT")
f.toggle = CreateFlatButton(f.footer, "Show all", 70, 20, function() ShowResults(false, not lastAll) end)
f.toggle:SetPoint("LEFT", f.rescan, "RIGHT", 4, 0)
f.cfg = CreateFlatButton(f.footer, "Settings", 70, 20, function() SlashCmdList["CONSUMABLECHECK"]("config") end)
f.cfg:SetPoint("RIGHT")


local rows = {}
local function GetRow(i)
  if rows[i] then return rows[i] end
  local b = CreateFrame("Button", nil, f)
  b:SetHeight(ROW_H)
  b:SetPoint("TOPLEFT", 6, -30 - (i-1)*ROW_H); b:SetPoint("TOPRIGHT", -6, -30 - (i-1)*ROW_H)
  b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetTexture(WHITE)
  b.bg:SetVertexColor(unpack(C.stripe)); b.bg:SetShown(i % 2 == 0)
  b.hl = b:CreateTexture(nil, "HIGHLIGHT"); b.hl:SetAllPoints(); b.hl:SetTexture(WHITE)
  b.hl:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.15)
  b.icon = b:CreateTexture(nil, "OVERLAY"); b.icon:SetSize(14, 14); b.icon:SetPoint("LEFT", 3, 0)
  b.name = Text(b, 12); b.name:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
  b.info = Text(b, 11, C.red, "RIGHT"); b.info:SetPoint("RIGHT", -4, 0)
  b:SetScript("OnEnter", function(self)
    local r = self.data
    if not r then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(r.name, 1, 1, 1)
    for _, fd in ipairs(r.found) do GameTooltip:AddDoubleLine(fd[1], fd[2], C.green[1], C.green[2], C.green[3], 1, 1, 1) end
    for _, m in ipairs(r.missing) do GameTooltip:AddDoubleLine(m, "MISSING", C.red[1], C.red[2], C.red[3], C.red[1], C.red[2], C.red[3]) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(("%d buffs total"):format(#r.buffs), 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rows[i] = b
  return b
end


local hideTimer
ShowResults = function(auto, showAll)
  if InCombatLockdown() then Print("can't scan in combat.") return end
  lastAll = showAll and true or false
  f.toggle.text:SetText(lastAll and "Show missing" or "Show all")
  local res = Scan()
  local list, bad = {}, 0
  for _, r in ipairs(res) do
    if #r.missing > 0 then bad = bad + 1 end
    if showAll or #r.missing > 0 then list[#list+1] = r end
  end
  for _, row in ipairs(rows) do row:Hide() end
  local tag = ActiveProfile() and ("  |cff999999["..InstanceName().."]|r") or ""
  f.title:SetText(("ConsumableCheck  |cff%s%d/%d ready|r%s"):format(bad == 0 and "40d966" or "f24d4d", #res - bad, #res, tag))
  if #list == 0 then
    local row = GetRow(1); row.data = nil
    row.icon:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    row.name:SetText("Everyone is buffed"); row.name:SetTextColor(unpack(C.green))
    row.info:SetText(""); row:Show()
    f:SetHeight(30 + ROW_H + 34)
  else
    for i, r in ipairs(list) do
      local row = GetRow(i); row.data = r
      local ok = #r.missing == 0
      row.icon:SetTexture(ok and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady")
      local col = RAID_CLASS_COLORS[r.class]
      if col then row.name:SetTextColor(col.r, col.g, col.b) else row.name:SetTextColor(1, 1, 1) end
      row.name:SetText(r.name)
      row.info:SetTextColor(unpack(ok and C.green or C.red))
      row.info:SetText(ok and "OK" or (#r.missing > 3 and (#r.missing .. " missing") or table.concat(r.missing, ", ")))
      row:Show()
    end
    f:SetHeight(30 + #list * ROW_H + 34)
  end
  f:Show()
  if hideTimer then hideTimer:Cancel() hideTimer = nil end
  if auto and DB.autoHideSeconds > 0 then
    hideTimer = C_Timer.NewTimer(DB.autoHideSeconds, function() f:Hide() end)
  end
end


-- ===== settings panel =====
local panel = CreateWindow("ConsumableCheckPanel", 310, 140, "ConsumableCheck  |cff999999Settings|r")
panel:SetPoint("CENTER")


local autoBox, profBox
local boxes = {}
local function RefreshPanel()
  if not autoBox then
    autoBox = CreateCheck(panel, "Scan automatically on ready check", function(v) DB.autoOnReadyCheck = v end)
    autoBox:SetPoint("TOPLEFT", 14, -38)
    profBox = CreateCheck(panel, "", function(v)
      local inst = InstanceName()
      if v then
        local p = {}
        for _, c in ipairs(DB.checks) do p[c.label] = c.enabled end
        DB.profiles[inst] = p
      else
        DB.profiles[inst] = nil
      end
      RefreshPanel()
    end)
    profBox:SetPoint("TOPLEFT", 14, -62)
    panel.sep = panel:CreateTexture(nil, "ARTWORK"); panel.sep:SetTexture(WHITE)
    panel.sep:SetVertexColor(1, 1, 1, 0.08); panel.sep:SetHeight(1)
    panel.sep:SetPoint("TOPLEFT", 10, -88); panel.sep:SetPoint("TOPRIGHT", -10, -88)
    panel.hdr = Text(panel, 11, C.grey); panel.hdr:SetPoint("TOPLEFT", 14, -96)
    panel.hdr:SetText("CHECKS")
    panel.scan = CreateFlatButton(panel, "Scan now", 80, 20, function() ShowResults(false, lastAll) end)
  end
  autoBox:SetChecked(DB.autoOnReadyCheck)
  profBox.text:SetText("Own settings for: |cff1ab8e6"..InstanceName().."|r")
  profBox:SetChecked(ActiveProfile() ~= nil)
  for _, b in ipairs(boxes) do b:Hide() end
  for i, c in ipairs(DB.checks) do
    local b = boxes[i]
    if not b then b = CreateCheck(panel, ""); boxes[i] = b end
    b.text:SetText(c.label .. (c.plain and "  |cff999999(custom)|r" or ""))
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", 14, -116 - (i-1)*22)
    b:SetChecked(IsEnabled(c))
    b.onToggle = function(v) SetEnabled(c, v) end
    b:Show()
  end
  panel.scan:ClearAllPoints()
  panel.scan:SetPoint("BOTTOMRIGHT", -10, 10)
  panel:SetHeight(116 + #DB.checks * 22 + 38)
end


-- ===== events =====
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("READY_CHECK")
ev:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON then
    ConsumableCheckDB = ConsumableCheckDB or copy(defaults)
    DB = ConsumableCheckDB
    for k, v in pairs(defaults) do if DB[k] == nil then DB[k] = copy(v) end end
    for _, d in ipairs(defaults.checks) do
      local found
      for _, c in ipairs(DB.checks) do
        if c.label == d.label then found = c break end
      end
      if found then
        if not found.plain then
          found.patterns = copy(d.patterns)
          found.skip = d.skip and copy(d.skip) or nil
        end
      else
        DB.checks[#DB.checks + 1] = copy(d)
      end
    end
  elseif event == "READY_CHECK" and DB and DB.autoOnReadyCheck then
    C_Timer.After(1, function() ShowResults(true, false) end)
  end
end)


-- ===== slash =====
local function FindCheck(label)
  for i, c in ipairs(DB.checks) do if c.label:lower() == label:lower() then return c, i end end
end


SLASH_CONSUMABLECHECK1 = "/cc"
SLASH_CONSUMABLECHECK2 = "/consumables"
SlashCmdList["CONSUMABLECHECK"] = function(msg)
  msg = msg or ""
  local cmd, rest = msg:match("^(%S*)%s*(.-)$")
  cmd = cmd:lower()
  if cmd == "" then ShowResults(false, false)
  elseif cmd == "all" then ShowResults(false, true)
  elseif cmd == "config" or cmd == "options" then
    RefreshPanel(); panel:SetShown(not panel:IsShown())
  elseif cmd == "hide" then f:Hide()
  elseif cmd == "auto" then
    DB.autoOnReadyCheck = not DB.autoOnReadyCheck
    Print("auto on ready check:", DB.autoOnReadyCheck and "ON" or "OFF")
  elseif cmd == "add" then
    local label, text = rest:match("^(%S+)%s+(.+)$")
    if not label then Print("usage: /cc add <label> <buff name text>") return end
    if FindCheck(label) then Print("a check named", label, "already exists") return end
    table.insert(DB.checks, { label = label, patterns = { text }, plain = true, enabled = true })
    Print("added", label, "- matches buffs containing:", text)
    if panel:IsShown() then RefreshPanel() end
  elseif cmd == "remove" then
    local c, i = FindCheck(rest)
    if c and c.plain then
      table.remove(DB.checks, i); Print("removed", rest)
      if panel:IsShown() then RefreshPanel() end
    else Print("only custom checks can be removed") end
  elseif cmd == "list" then
    for _, c in ipairs(DB.checks) do
      Print(c.label, IsEnabled(c) and "(on)" or "(off)", c.plain and "custom" or "built-in")
    end
  else
    Print("/cc, /cc all, /cc config, /cc auto, /cc hide, /cc list, /cc add <label> <text>, /cc remove <label>")
  end
end


-- ===== minimap button =====
local mmBtn


local function MMPlace()
  local a = math.rad(DB.minimap.angle)
  local r = Minimap:GetWidth() / 2 + 4
  local cx, cy = math.cos(a), math.sin(a)
  if GetMinimapShape and GetMinimapShape() == "SQUARE" then
    local m = math.max(math.abs(cx), math.abs(cy))
    cx, cy = cx / m, cy / m
  end
  mmBtn:ClearAllPoints()
  mmBtn:SetPoint("CENTER", Minimap, "CENTER", cx * r, cy * r)
end


local mmInit = CreateFrame("Frame")
mmInit:RegisterEvent("PLAYER_LOGIN")
mmInit:SetScript("OnEvent", function()
  DB.minimap = DB.minimap or { angle = 215, hide = false }
  mmBtn = CreateFrame("Button", "ConsumableCheckMinimapButton", Minimap, "BackdropTemplate")
  mmBtn:SetSize(26, 26)
  mmBtn:SetFrameStrata("MEDIUM"); mmBtn:SetFrameLevel(8)
  Backdrop(mmBtn, C.bar, C.border)
  mmBtn.icon = mmBtn:CreateTexture(nil, "ARTWORK")
  mmBtn.icon:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  mmBtn.icon:SetPoint("TOPLEFT", 4, -4); mmBtn.icon:SetPoint("BOTTOMRIGHT", -4, 4)
  mmBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  mmBtn:RegisterForDrag("LeftButton")


  mmBtn:SetScript("OnEnter", function(self)
    self:SetBackdropBorderColor(unpack(C.accent))
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("ConsumableCheck", 1, 1, 1)
    GameTooltip:AddLine("Left-click: scan group", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Right-click: settings", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Drag: move button", 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  mmBtn:SetScript("OnLeave", function(self)
    self:SetBackdropBorderColor(unpack(C.border))
    GameTooltip:Hide()
  end)
  mmBtn:SetScript("OnClick", function(self, button)
    if self.dragging then return end
    if button == "RightButton" then SlashCmdList["CONSUMABLECHECK"]("config")
    else SlashCmdList["CONSUMABLECHECK"]("") end
  end)
  mmBtn:SetScript("OnDragStart", function(self)
    self.dragging = true
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local px, py = GetCursorPosition()
      local s = Minimap:GetEffectiveScale()
      local ang = (math.atan2 or math.atan)(py / s - my, px / s - mx)
      DB.minimap.angle = math.deg(ang)
      MMPlace()
    end)
  end)
  mmBtn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    C_Timer.After(0.1, function() self.dragging = false end)
  end)


  MMPlace()
  mmBtn:SetShown(not DB.minimap.hide)
end)


local oldSlash = SlashCmdList["CONSUMABLECHECK"]
SlashCmdList["CONSUMABLECHECK"] = function(msg)
  if (msg or ""):lower():match("^minimap") then
    DB.minimap.hide = not DB.minimap.hide
    if mmBtn then mmBtn:SetShown(not DB.minimap.hide) end
    Print("minimap button:", DB.minimap.hide and "hidden" or "shown")
  else
    oldSlash(msg)
  end
end
