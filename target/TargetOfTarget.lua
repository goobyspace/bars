local _, core = ...;

local frame = nil;
local requestedCharacterID;

local function updateBar()
    if not frame or not frame:IsShown() then return; end;

    local isPlayer = UnitIsPlayer("targettarget");
    local threat = UnitThreatSituation("player", "targettarget");
    local reactionColour = not isPlayer and core:GetUnitReactionColor("targettarget");
    if core.TRP then
        local characterID = isPlayer and UnitIsHumanPlayer("targettarget") and
            TRP3_NameUtil.GetQualifiedName("targettarget") or nil;
        if characterID ~= requestedCharacterID then
            requestedCharacterID = characterID;
            if characterID then
                TRP3_API.r.sendQuery(characterID);
                TRP3_API.r.sendMSPQuery(characterID);
            end;
        end;
    end;
    if isPlayer then
        if not core:SetTRPUnitColor(frame.bar, "targettarget") then
            local _, name = UnitClass("targettarget");
            local color = C_ClassColor.GetClassColor(name);
            frame.bar:SetStatusBarColor(color:GetRGB());
        end;
    elseif core.isForever and threat ~= nil then
        frame.bar:SetStatusBarColor(core.ClassColors["hostile"].r, core.ClassColors["hostile"].g,
            core.ClassColors["hostile"].b);
    elseif reactionColour then
        frame.bar:SetStatusBarColor(reactionColour.r, reactionColour.g, reactionColour.b);
    elseif threat ~= nil or UnitIsEnemy("player", "targettarget") then
        frame.bar:SetStatusBarColor(core.ClassColors["hostile"].r, core.ClassColors["hostile"].g,
            core.ClassColors["hostile"].b);
    elseif UnitIsFriend("player", "targettarget") then
        frame.bar:SetStatusBarColor(core.ClassColors["friendly"].r, core.ClassColors["friendly"].g,
            core.ClassColors["friendly"].b);
    else
        frame.bar:SetStatusBarColor(core.ClassColors["neutral"].r, core.ClassColors["neutral"].g,
            core.ClassColors["neutral"].b);
    end;

    local _, maxHP = core:UpdateHPBarValues(frame.hp, "targettarget");
    if not maxHP then
        return;
    end;

    local percentHP = string.format("%.0f%%", UnitHealthPercent("targettarget", true, CurveConstants.ScaleTo100));
    frame.hpText:SetText(tostring(percentHP));
    frame.name:SetText(UnitName("targettarget"));
end;

function core:CreateTargetTargetHPBar(parent)
    local targetWidth = core:EvenPixels(core.width / 3 - 2 * core.pixel);
    local targetHeight = core:EvenPixels(28);

    frame = CreateFrame("Frame", "TargetTargetHPBarContainer", parent, "SecureHandlerStateTemplate");
    core:SetPixelSize(frame, targetWidth, targetHeight);
    frame.hp = core:CreateHPBarBase(nil, frame, targetWidth, core.barBgHeight);
    frame.hp:SetPoint("TOP");
    frame.bar = frame.hp.bar;

    frame.hpText = frame.bar:CreateFontString("PrimaryText");
    frame.hpText:SetDrawLayer("OVERLAY", 1);
    frame.hpText:SetPoint("LEFT", 0, core.labelBelowBar);
    core:SetBarFont(frame.hpText, 10);

    frame.name = frame.bar:CreateFontString("PrimaryText");
    frame.name:SetDrawLayer("OVERLAY", 1);
    frame.name:SetPoint("RIGHT", 0, core.labelBelowBar);
    frame.name:SetSize(targetWidth * 0.6, core.barBgHeight);
    core:SetBarFont(frame.name, 10);

    frame.click = CreateFrame("Button", "TargetFrameClick", frame, "SecureActionButtonTemplate");
    frame.click:SetPoint("CENTER");
    core:SetPixelSize(frame.click, targetWidth, targetHeight);
    frame.click:SetFrameLevel(frame.bar:GetFrameLevel() + 1);

    if core.Debug then
        frame.bg = frame:CreateTexture();
        frame.bg:SetPoint("CENTER");
        frame.bg:SetColorTexture(1, 0, 0, 0.5);
        core:SetPixelSize(frame.bg, targetWidth, targetHeight);
    end;

    frame.click:SetAttribute("unit", "targettarget");
    frame.click:SetAttribute("type1", "target");
    frame.click:SetAttribute("type2", "togglemenu");
    frame.click:RegisterForClicks("AnyUp", "AnyDown");
    core:AddMouseoverBorder(frame.hp, frame.click, "targettarget", parent.click, "target");
    core:AddUnitTooltip(frame.click, "targettarget");

    frame:RegisterEvent("PLAYER_ENTERING_WORLD");
    frame:RegisterUnitEvent("PLAYER_TARGET_CHANGED");
    frame:RegisterUnitEvent("UNIT_ENTERED_VEHICLE", "targettarget");
    frame:RegisterUnitEvent("UNIT_EXITED_VEHICLE", "targettarget");
    frame:RegisterUnitEvent("UNIT_HEALTH", "targettarget");
    frame:RegisterUnitEvent("UNIT_ABSORB_AMOUNT_CHANGED", "targettarget");
    frame:RegisterUnitEvent("UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "targettarget");
    frame:RegisterUnitEvent("UNIT_HEAL_PREDICTION", "targettarget");
    frame:RegisterUnitEvent("UNIT_TARGETABLE_CHANGED", "targettarget");
    frame:RegisterUnitEvent("UNIT_THREAT_LIST_UPDATE", "targettarget");
    frame:RegisterEvent("UPDATE_FACTION");
    frame:RegisterUnitEvent("UNIT_TARGET", "target");
    frame:RegisterUnitEvent("UNIT_NAME_UPDATE", "targettarget");
    frame:RegisterUnitEvent("PLAYER_TARGET_DIED");
    frame:RegisterEvent("PET_BATTLE_OPENING_START");
    frame:RegisterEvent("PET_BATTLE_CLOSE");

    frame:HookScript("OnEvent", function()
        updateBar();
    end);

    frame:HookScript("OnShow", function()
        updateBar();
    end);

    frame:HookScript("OnHide", function()
        requestedCharacterID = nil;
    end);

    if core.TRP then
        TRP3_API.RegisterCallback(TRP3_Addon, TRP3_Addon.Events.REGISTER_DATA_UPDATED, function(_, characterID)
            if UnitIsPlayer("targettarget") and
                (not characterID or characterID == TRP3_NameUtil.GetQualifiedName("targettarget")) then
                updateBar();
            end;
        end);
    end;

    frame:SetAttribute("unit", "targettarget");
    RegisterUnitWatch(frame, false);

    return frame;
end;
