local ADDON = ...
-- Threat status: 0 = not tanking, 1 = about to pull, 2 = tanking but insecure, 3 = tanking
local GREEN, YELLOW, RED = CreateColor(0.2, 1, 0.2), CreateColor(1, 1, 0), CreateColor(1, 0.2, 0.2)
local colors = { [0] = RED, [1] = YELLOW, [2] = YELLOW, [3] = GREEN }
local secret = issecretvalue or function() return false end
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local DEFAULTS = { corner = "BOTTOMRIGHT", style = "number", x = 0, y = 0 }
-- corner -> marker point, health bar point, x, y, extra x for the circle
local ANCHORS = {
  TOPLEFT = { "BOTTOMLEFT", "TOPLEFT", 0, 2, -6 }, -- circle clears the start of the mob's name
  TOPRIGHT = { "BOTTOMRIGHT", "TOPRIGHT", 0, 2 },
  BOTTOMLEFT = { "TOPLEFT", "BOTTOMLEFT", 0, -5 },
  BOTTOMRIGHT = { "TOPRIGHT", "BOTTOMRIGHT", 0, -5 },
}
-- ponytail: Forever has one spec per class (no prot/feral to detect), so the classes that can tank stand in
local TANK_CLASSES = { WARRIOR = true, PALADIN = true, DRUID = true }
local CHAR_DEFAULTS = { enabled = true } -- enabled is set from the player's class once loaded
local db, cdb = DEFAULTS, CHAR_DEFAULTS -- replaced by the saved tables once loaded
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
  if not cdb.enabled then return m:Hide() end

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
  local x, y = a[3] + db.x, a[4] + db.y
  local number = db.style == "number"
  m.text:SetShown(number)
  m.ring:SetShown(not number)
  m.dot:SetShown(not number)
  if number then
    m.text:ClearAllPoints()
    m.text:SetPoint(a[1], bar, a[2], x, y)
    m.text:SetFormattedText("%.0f", pct)
    m.text:SetTextColor(r, g, b)
  else
    m.ring:ClearAllPoints()
    m.ring:SetPoint(a[1], bar, a[2], x + (a[5] or 0), y)
    m.dot:SetVertexColor(r, g, b)
  end
  m:Show()
end

local function refresh()
  for u in pairs(units) do update(u) end
end

local function registerSettings()
  local cat = Settings.RegisterVerticalLayoutCategory("SimpleThreat")
  local enabled = Settings.RegisterAddOnSetting(cat, "SimpleThreat_enabled", "enabled", cdb, "boolean", "Enabled", CHAR_DEFAULTS.enabled)
  enabled:SetValueChangedCallback(refresh)
  Settings.CreateCheckbox(cat, enabled, "Show threat markers on this character. On by default for warriors, paladins and druids. Saved per character.")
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
  local function slider(key, name, tooltip)
    local setting = Settings.RegisterAddOnSetting(cat, "SimpleThreat_" .. key, key, db, "number", name, DEFAULTS[key])
    setting:SetValueChangedCallback(refresh)
    local opts = Settings.CreateSliderOptions(-50, 50, 1)
    opts:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
    Settings.CreateSlider(cat, setting, opts, tooltip)
  end
  slider("x", "Horizontal offset", "Move the marker left (negative) or right (positive), in pixels.")
  slider("y", "Vertical offset", "Move the marker down (negative) or up (positive), in pixels.")
  Settings.RegisterAddOnCategory(cat)
  SLASH_SIMPLETHREAT1 = "/st"
  SlashCmdList.SIMPLETHREAT = function() Settings.OpenToCategory(cat:GetID()) end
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
    local _, class = UnitClass("player")
    CHAR_DEFAULTS.enabled = TANK_CLASSES[class] or false
    SimpleThreatCharDB = SimpleThreatCharDB or {}
    for k, v in pairs(CHAR_DEFAULTS) do
      if SimpleThreatCharDB[k] == nil then SimpleThreatCharDB[k] = v end
    end
    cdb = SimpleThreatCharDB
    local ok, err = pcall(registerSettings)
    if not ok then print("SimpleThreat: settings panel unavailable (" .. tostring(err) .. "); defaults are used.") end
    return
  elseif event == "NAME_PLATE_UNIT_ADDED" then units[arg] = true
  elseif event == "NAME_PLATE_UNIT_REMOVED" then units[arg] = nil return end
  refresh()
end)
