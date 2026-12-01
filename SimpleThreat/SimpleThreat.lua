local ADDON = ...
-- Threat status: 0 = not tanking, 1 = about to pull, 2 = tanking but insecure, 3 = tanking
local colors -- status -> color, filled by loadColors
local secret = issecretvalue or function() return false end
local SHAPES = { -- style -> texture; the number style has none
  circle = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
  square = "Interface\\Buttons\\WHITE8X8",
}

local DEFAULTS = {
  corner = "BOTTOMRIGHT", style = "number", x = 0, y = 0,
  safe = "ff33ff33", risk = "ffffff00", lost = "ffff3333", -- AARRGGBB, as the settings color swatch stores it
}
-- corner -> marker point, health bar point, x, y, extra x for the circle and square
local ANCHORS = {
  TOPLEFT = { "BOTTOMLEFT", "TOPLEFT", 0, 2, -6 }, -- shape clears the start of the mob's name
  TOPRIGHT = { "BOTTOMRIGHT", "TOPRIGHT", 0, 2 },
  BOTTOMLEFT = { "TOPLEFT", "BOTTOMLEFT", 0, -5 },
  BOTTOMRIGHT = { "TOPRIGHT", "BOTTOMRIGHT", 0, -5 },
}
-- ponytail: Forever has one spec per class (no prot/feral to detect), so the classes that can tank stand in
local TANK_CLASSES = { WARRIOR = true, PALADIN = true, DRUID = true }
local CHAR_DEFAULTS = { enabled = true } -- enabled is set from the player's class once loaded
local db, cdb = DEFAULTS, CHAR_DEFAULTS -- replaced by the saved tables once loaded
local markers, units = {}, {}

local function loadColors()
  local safe, risk, lost = CreateColorFromHexString(db.safe), CreateColorFromHexString(db.risk), CreateColorFromHexString(db.lost)
  colors = { [0] = lost, [1] = risk, [2] = risk, [3] = safe }
end

local function marker(plate)
  local m = markers[plate]
  if m then return m end
  m = CreateFrame("Frame", nil, plate)
  m:SetAllPoints()
  m:SetFrameLevel(plate:GetFrameLevel() + 20)
  m.text = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  m.ring = m:CreateTexture(nil, "ARTWORK") -- dark outline so the shape reads on any background
  m.ring:SetVertexColor(0, 0, 0)
  m.ring:SetSize(12, 12)
  m.dot = m:CreateTexture(nil, "OVERLAY")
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

  local status, isTanking, pct, _
  if UnitCanAttack("player", unit) then
    -- Forever hides threat as "secret values" when restricted: they can be displayed but not compared.
    -- Status comes from its own call because its restriction is separate from that of the detailed values.
    status = UnitThreatSituation("player", unit)
    isTanking, _, pct = UnitDetailedThreatSituation("player", unit)
  end
  if not secret(status) and status == nil or not secret(pct) and pct == nil then return m:Hide() end

  local r, g, b
  if secret(status) then
    -- ponytail: a secret status can't pick a color, only isTanking can (safe/lost, no at-risk color)
    r, g, b = C_CurveUtil.EvaluateColorFromBoolean(isTanking, colors[3], colors[0]):GetRGB()
  else
    r, g, b = colors[status]:GetRGB()
  end

  -- UnitFrame is swapped in and out of the plate, so re-anchor every time
  local uf = plate.UnitFrame
  local bar = uf and uf.healthBar or plate
  local a = ANCHORS[db.corner] or ANCHORS.BOTTOMRIGHT
  local x, y = a[3] + db.x, a[4] + db.y
  local shape = SHAPES[db.style]
  m.text:SetShown(not shape)
  m.ring:SetShown(shape ~= nil)
  m.dot:SetShown(shape ~= nil)
  if not shape then
    m.text:ClearAllPoints()
    m.text:SetPoint(a[1], bar, a[2], x, y)
    m.text:SetFormattedText("%.0f", pct)
    m.text:SetTextColor(r, g, b)
  else
    m.ring:ClearAllPoints()
    m.ring:SetPoint(a[1], bar, a[2], x + (a[5] or 0), y)
    m.ring:SetTexture(shape)
    m.dot:SetTexture(shape)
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
  dropdown("style", "Style", "Show your threat % as a number, or just a colored circle or square.",
    { { "number", "Number" }, { "circle", "Circle" }, { "square", "Square" } })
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
  local function color(key, name, tooltip)
    local setting = Settings.RegisterAddOnSetting(cat, "SimpleThreat_" .. key, key, db, "string", name, DEFAULTS[key])
    setting:SetValueChangedCallback(function() loadColors() refresh() end)
    Settings.CreateColorSwatch(cat, setting, tooltip)
  end
  color("safe", "Color: on you", "The mob is on you.")
  color("risk", "Color: at risk", "You're about to pull the mob, or about to lose it.")
  color("lost", "Color: on someone else", "The mob is on someone else.")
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
    loadColors()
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
