-- Threat status: 0 = not tanking, 1 = about to pull, 2 = tanking but insecure, 3 = tanking
local GREEN, YELLOW, RED = CreateColor(0.2, 1, 0.2), CreateColor(1, 1, 0), CreateColor(1, 0.2, 0.2)
local colors = { [0] = RED, [1] = YELLOW, [2] = YELLOW, [3] = GREEN }
local secret = issecretvalue or function() return false end
local labels, units = {}, {}

local function update(unit)
  local plate = C_NamePlate.GetNamePlateForUnit(unit)
  if not plate then return end
  local label = labels[plate]
  if not label then
    local holder = CreateFrame("Frame", nil, plate)
    holder:SetAllPoints()
    holder:SetFrameLevel(plate:GetFrameLevel() + 20)
    label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    labels[plate] = label
  end
  -- UnitFrame is swapped in and out of the plate, so re-anchor every time
  local uf = plate.UnitFrame
  label:ClearAllPoints()
  label:SetPoint("TOPLEFT", uf and uf.healthBar or plate, "BOTTOMLEFT", 0, -5)

  local isTanking, status, pct
  if UnitCanAttack("player", unit) then
    isTanking, status, pct = UnitDetailedThreatSituation("player", unit)
  end
  -- Forever hides threat as "secret values" when restricted: they can be displayed but not compared
  if not secret(status) and status == nil then return label:Hide() end

  label:SetFormattedText("%.0f", pct)
  if secret(status) then
    -- ponytail: a secret status can't pick a color, only isTanking can (green/red, no yellow)
    label:SetTextColor(C_CurveUtil.EvaluateColorFromBoolean(isTanking, GREEN, RED):GetRGB())
  else
    label:SetTextColor(colors[status]:GetRGB())
  end
  label:Show()
end

local f = CreateFrame("Frame")
f:RegisterEvent("NAME_PLATE_UNIT_ADDED")
f:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
f:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
f:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event, unit)
  if event == "NAME_PLATE_UNIT_ADDED" then units[unit] = true
  elseif event == "NAME_PLATE_UNIT_REMOVED" then units[unit] = nil return end
  for u in pairs(units) do update(u) end
end)
