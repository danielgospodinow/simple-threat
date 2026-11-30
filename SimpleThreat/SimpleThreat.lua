local ADDON = ...
-- Threat status: 0 = not tanking, 1 = about to pull, 2 = tanking but insecure, 3 = tanking
local GREEN, YELLOW, RED = CreateColor(0.2, 1, 0.2), CreateColor(1, 1, 0), CreateColor(1, 0.2, 0.2)
local colors = { [0] = RED, [1] = YELLOW, [2] = YELLOW, [3] = GREEN }
local secret = issecretvalue or function() return false end
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local DEFAULTS = { corner = "BOTTOMRIGHT", style = "number" }
-- corner -> marker point, health bar point, x, y
local ANCHORS = {
  TOPLEFT = { "BOTTOMLEFT", "TOPLEFT", 0, 2 },
  TOPRIGHT = { "BOTTOMRIGHT", "TOPRIGHT", 0, 2 },
  BOTTOMLEFT = { "TOPLEFT", "BOTTOMLEFT", 0, -5 },
  BOTTOMRIGHT = { "TOPRIGHT", "BOTTOMRIGHT", 0, -5 },
}
local db = DEFAULTS -- replaced by SimpleThreatDB once loaded
local markers, units = {}, {}

local function marker(plate)
  local m = markers[plate]
  if m then return m end
  m = CreateFrame("Frame", nil, plate)
  m:SetAllPoints()
  m:SetFrameLevel(plate:GetFrameLevel() + 20)
  m.text = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  m.ring = m:CreateTexture(nil, "ARTWORK") -- dark outline so the circle reads on any background
  m.ring:SetTexture(CIRCLE)
  m.ring:SetVertexColor(0, 0, 0)
  m.ring:SetSize(12, 12)
  m.dot = m:CreateTexture(nil, "OVERLAY")
  m.dot:SetTexture(CIRCLE)
  m.dot:SetSize(10, 10)
  m.dot:SetPoint("CENTER", m.ring)
  markers[plate] = m
  return m
end

local function update(unit)
  local plate = C_NamePlate.GetNamePlateForUnit(unit)
  if not plate then return end
  local m = marker(plate)

  local isTanking, status, pct
  if UnitCanAttack("player", unit) then
    isTanking, status, pct = UnitDetailedThreatSituation("player", unit)
  end
  -- Forever hides threat as "secret values" when restricted: they can be displayed but not compared
  if not secret(status) and status == nil then return m:Hide() end

  local r, g, b
  if secret(status) then
    -- ponytail: a secret status can't pick a color, only isTanking can (green/red, no yellow)
    r, g, b = C_CurveUtil.EvaluateColorFromBoolean(isTanking, GREEN, RED):GetRGB()
  else
    r, g, b = colors[status]:GetRGB()
  end

  -- UnitFrame is swapped in and out of the plate, so re-anchor every time
  local uf = plate.UnitFrame
  local bar = uf and uf.healthBar or plate
  local a = ANCHORS[db.corner] or ANCHORS.BOTTOMRIGHT
  local number = db.style == "number"
  m.text:SetShown(number)
  m.ring:SetShown(not number)
  m.dot:SetShown(not number)
  if number then
    m.text:ClearAllPoints()
    m.text:SetPoint(a[1], bar, a[2], a[3], a[4])
    m.text:SetFormattedText("%.0f", pct)
    m.text:SetTextColor(r, g, b)
  else
    m.ring:ClearAllPoints()
    m.ring:SetPoint(a[1], bar, a[2], a[3], a[4])
    m.dot:SetVertexColor(r, g, b)
  end
  m:Show()
end

local function refresh()
  for u in pairs(units) do update(u) end
end

local function registerSettings()
  local cat = Settings.RegisterVerticalLayoutCategory("SimpleThreat")
  local function dropdown(key, name, tooltip, options)
    local setting = Settings.RegisterAddOnSetting(cat, "SimpleThreat_" .. key, key, db, "string", name, DEFAULTS[key])
    setting:SetValueChangedCallback(refresh)
    Settings.CreateDropdown(cat, setting, function()
      local c = Settings.CreateControlTextContainer()
      for _, o in ipairs(options) do c:Add(o[1], o[2]) end
      return c:GetData()
    end, tooltip)
  end
  dropdown("style", "Style", "Show your threat % as a number, or just a colored circle.",
    { { "number", "Number" }, { "circle", "Circle" } })
  dropdown("corner", "Position", "Which corner of the enemy's health bar the marker sits at.",
    { { "TOPLEFT", "Top left" }, { "TOPRIGHT", "Top right" }, { "BOTTOMLEFT", "Bottom left" }, { "BOTTOMRIGHT", "Bottom right" } })
  Settings.RegisterAddOnCategory(cat)
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
f:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
f:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
f:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event, arg)
  if event == "ADDON_LOADED" then
    if arg ~= ADDON then return end
    SimpleThreatDB = SimpleThreatDB or {}
    for k, v in pairs(DEFAULTS) do
      if SimpleThreatDB[k] == nil then SimpleThreatDB[k] = v end
    end
    db = SimpleThreatDB
    local ok, err = pcall(registerSettings)
    if not ok then print("SimpleThreat: settings panel unavailable (" .. tostring(err) .. "); defaults are used.") end
    return
  elseif event == "NAME_PLATE_UNIT_ADDED" then units[arg] = true
  elseif event == "NAME_PLATE_UNIT_REMOVED" then units[arg] = nil return end
  refresh()
end)
