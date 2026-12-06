local _, core = ...;

local frame;

local difficultyKeys = { "trivial", "standard", "difficult", "verydifficult", "impossible" };

local function updateBarColour()
    local isPlayer = UnitIsPlayer("target");
    local threat = UnitThreatSituation("player", "target");
    local reactionColour = not isPlayer and core:GetUnitReactionColor("target");
    if isPlayer then
        if core:SetTRPUnitColor(frame.bar, "target") then return; end;

        local _, name = UnitClass("target");
        if name then
            local color = C_ClassColor.GetClassColor(name);
            frame.bar:SetStatusBarColor(color:GetRGB());
        end;
    elseif core.isForever and threat ~= nil then
        frame.bar:SetStatusBarColor(core.ClassColors["hostile"].r, core.ClassColors["hostile"].g,
            core.ClassColors["hostile"].b);
    elseif reactionColour then
        frame.bar:SetStatusBarColor(reactionColour.r, reactionColour.g, reactionColour.b);
    elseif threat ~= nil or UnitIsEnemy("player", "target") then
        frame.bar:SetStatusBarColor(core.ClassColors["hostile"].r, core.ClassColors["hostile"].g,
            core.ClassColors["hostile"].b);
    elseif UnitIsFriend("player", "target") then
        frame.bar:SetStatusBarColor(core.ClassColors["friendly"].r, core.ClassColors["friendly"].g,
            core.ClassColors["friendly"].b);
    else
        frame.bar:SetStatusBarColor(core.ClassColors["neutral"].r, core.ClassColors["neutral"].g,
            core.ClassColors["neutral"].b);
    end;
end;

local function getLevelDifficultyColour(unit)
    local colours = core.colours.levelDifficulty;
    local getContentDifficulty = C_PlayerInfo and C_PlayerInfo.GetContentDifficultyCreatureForPlayer;
    if getContentDifficulty and Enum and Enum.RelativeContentDifficulty then
        local difficulty = getContentDifficulty(unit);
        if difficulty == Enum.RelativeContentDifficulty.Trivial then return colours.trivial; end;
        if difficulty == Enum.RelativeContentDifficulty.Easy then return colours.standard; end;
        if difficulty == Enum.RelativeContentDifficulty.Fair then return colours.difficult; end;
        if difficulty == Enum.RelativeContentDifficulty.Difficult then return colours.verydifficult; end;
        if difficulty == Enum.RelativeContentDifficulty.Impossible then return colours.impossible; end;
        return colours.difficult;
    end;

    local level = UnitLevel(unit);
    if level == -1 then return colours.impossible; end;

    -- we want to use a custom colour for this :3
    local blizzColour = GetQuestDifficultyColor(level);
    for _, key in ipairs(difficultyKeys) do
        if QuestDifficultyColors[key] == blizzColour then
            return colours[key];
        end;
    end;
    return colours.difficult;
end;

local function updateBar(immediate)
    if not frame then return; end;

    updateBarColour();

    local currentHP, maxHP = core:UpdateHPBarValues(frame, "target", immediate);
    if not maxHP then
        return;
    end;

    frame.hpText:SetText(AbbreviateNumbers(currentHP));

    local name = UnitName("target");
    -- trp turns secret names into "Unknown" so only hand it readable ones
    if not issecretvalue(name) then
        name = core.TRP and TRP3_API.r.name("target") or core.isForever and _G.GetUnitName("target", true) or name;
    end;
    frame.name:SetText(name);
    local function levelText()
        if UnitLevel("target") == -1 then return "??"; else return tostring(UnitLevel("target")); end;
    end;
    frame.level:SetText(levelText());
    local levelColour = getLevelDifficultyColour("target");
    frame.level:SetTextColor(levelColour.r, levelColour.g, levelColour.b);
end;

function core:CreateTargetHPBar(parent)
    frame = core:CreateHPBarBase("TargetHPBarContainer", parent, core.width, core.barBgHeight);
    core:AddMouseoverBorder(frame, parent.click, "target");

    frame.hpText = frame.bar:CreateFontString("PrimaryText");
    frame.hpText:SetDrawLayer("OVERLAY", 1);
    frame.hpText:SetPoint("LEFT", 0, core.labelAboveBar);
    core:SetBarFont(frame.hpText, 12);

    frame.level = frame.bar:CreateFontString("PrimaryText");
    frame.level:SetDrawLayer("OVERLAY", 1);
    frame.level:SetPoint("RIGHT", 0, core.labelAboveBar);
    core:SetBarFont(frame.level, 12);

    frame.name = frame.bar:CreateFontString("PrimaryText");
    frame.name:SetDrawLayer("OVERLAY", 1);
    frame.name:SetPoint("LEFT", frame.hpText, "RIGHT", 4, 0);
    frame.name:SetPoint("RIGHT", frame.level, "LEFT", -4, 0);
    frame.name:SetHeight(core.thickMode and math.floor(12 * core.fontScale + 0.5) or 12);
    frame.name:SetJustifyH("CENTER");
    frame.name:SetWordWrap(false);
    core:SetBarFont(frame.name, 12);

    frame:RegisterEvent("PLAYER_ENTERING_WORLD");
    frame:RegisterUnitEvent("PLAYER_TARGET_CHANGED");
    frame:RegisterUnitEvent("UNIT_ENTERED_VEHICLE", "target");
    frame:RegisterUnitEvent("UNIT_EXITED_VEHICLE", "target");
    frame:RegisterUnitEvent("UNIT_HEALTH", "target");
    frame:RegisterUnitEvent("UNIT_ABSORB_AMOUNT_CHANGED", "target");
    frame:RegisterUnitEvent("UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "target");
    frame:RegisterUnitEvent("UNIT_HEAL_PREDICTION", "target");
    frame:RegisterUnitEvent("UNIT_TARGETABLE_CHANGED", "target");
    frame:RegisterUnitEvent("UNIT_THREAT_LIST_UPDATE", "target");
    frame:RegisterEvent("UPDATE_FACTION");
    frame:RegisterUnitEvent("PLAYER_TARGET_DIED");
    frame:RegisterUnitEvent("UNIT_LEVEL", "target");
    frame:RegisterUnitEvent("UNIT_NAME_UPDATE", "target");
    frame:RegisterEvent("PLAYER_LEVEL_UP");
    frame:RegisterEvent("PET_BATTLE_OPENING_START");
    frame:RegisterEvent("PET_BATTLE_CLOSE");

    local playerClass = select(2, UnitClass("target"));

    if playerClass == "DRUID" then
        frame:RegisterEvent("UPDATE_SHAPESHIFT_FORM");
    end;

    frame:SetScript("OnEvent", function(_, event)
        updateBar(event == "PLAYER_TARGET_CHANGED");
    end);

    if core.TRP then
        TRP3_API.RegisterCallback(TRP3_Addon, TRP3_Addon.Events.REGISTER_DATA_UPDATED, function(_, characterID)
            if UnitIsPlayer("target") and characterID == TRP3_NameUtil.GetQualifiedName("target") then
                if not core:SetTRPUnitColor(frame.bar, "target") then
                    updateBarColour();
                end;
            end;
        end);
    end;

    return frame;
end;
