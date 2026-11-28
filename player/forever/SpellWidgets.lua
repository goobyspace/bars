local _, core = ...;
local colours = core.colours;

if not core.isForever then return; end;

local config = core.spellWidgets;
local glowColours = colours.spellWidgetGlows;

local function initializeAuraGlow(auraFrame, container, colour)
    auraFrame:SetAllPoints(container);

    local durationBar = CreateFrame("StatusBar", nil, auraFrame);
    durationBar:SetAllPoints();
    durationBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8");
    durationBar:SetStatusBarColor(0, 0, 0, 0);
    auraFrame:SetDurationBar(durationBar, {
        direction = Enum.StatusBarTimerDirection.RemainingTime,
        interpolation = Enum.StatusBarInterpolation.Immediate,
    });

    local glow = core:CreateBarGlow(auraFrame, colour.r, colour.g, colour.b);
    glow:ClearAllPoints();
    glow:SetPoint("TOPLEFT", auraFrame, "TOPLEFT");
    glow:SetPoint("BOTTOMRIGHT", durationBar:GetStatusBarTexture(), "BOTTOMRIGHT");
    glow:SetAlpha(1);
end;

function core:CreateSpellWidgets(hpBar, primaryBar)
    -- the glow sits above the bg so the bar has to be pushed above the glow
    primaryBar.bar.bg = primaryBar.bar:CreateTexture(nil, "BACKGROUND");
    primaryBar.bar.bg:SetAllPoints();
    primaryBar.bar.bg:SetColorTexture(colours.black.r, colours.black.g, colours.black.b);

    -- aura apis hide spell ids in combat, so the aura container does the matching and the glow rides on the aura frame
    -- no scripts on the aura frame itself, secret shown calls fail on frames with handlers
    for _, entry in ipairs(config.resourceAuras) do
        local colour = glowColours[entry.colourKey];
        local container = CreateFrame("AuraContainer", nil, primaryBar, "CustomAuraContainerTemplate");
        container:SetAllPoints(primaryBar);
        container:SetUnit("player");
        container:AddAuraSlot("active", "HELPFUL", {
            candidateFilters = { includeSpellIDs = { [entry.spellID] = true } },
            initializeFrame = function(auraFrame)
                initializeAuraGlow(auraFrame, container, colour);
            end,
        });
    end;

    primaryBar.bar:SetFrameLevel(primaryBar:GetFrameLevel() + 5);

    hpBar.bar.bg = hpBar.bar:CreateTexture(nil, "BACKGROUND");
    hpBar.bar.bg:SetAllPoints(hpBar);
    hpBar.bar.bg:SetColorTexture(colours.black.r, colours.black.g, colours.black.b);
    hpBar.bar:SetFrameLevel(hpBar:GetFrameLevel() + 5);
    hpBar.healPredictionBar:SetFrameLevel(hpBar.bar:GetFrameLevel() + 1);
    hpBar.absorbOverflowBar:SetFrameLevel(hpBar.bar:GetFrameLevel() + 4);

    local playerClass = select(2, UnitClass("player"));
    if playerClass == "DRUID" then
        local colour = glowColours.barkskin;
        local container = CreateFrame("AuraContainer", nil, hpBar, "CustomAuraContainerTemplate");
        container:SetAllPoints(hpBar);
        container:SetUnit("player");
        container:AddAuraSlot("active", "HELPFUL", {
            candidateFilters = { includeSpellIDs = { [config.barkskinSpellID] = true } },
            initializeFrame = function(auraFrame)
                initializeAuraGlow(auraFrame, container, colour);
            end,
        });
    end;

    local usableHealthGlow;
    if playerClass == "WARRIOR" then
        usableHealthGlow = { colour = glowColours.victoryRush, spellID = config.victoryRushSpellID };
    end;

    if usableHealthGlow then
        local colour = usableHealthGlow.colour;
        local spellID = usableHealthGlow.spellID;
        local glow = core:CreateBarGlow(hpBar, colour.r, colour.g, colour.b);
        local function updateUsableHealthGlow()
            if not C_SpellBook.IsSpellKnown(spellID) then
                glow:SetAlpha(0);
                return;
            end;

            local usable = C_Spell.IsSpellUsable(spellID);
            glow:SetAlphaFromBoolean(usable, 1, 0);
        end;

        local eventFrame = CreateFrame("Frame");
        eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD");
        eventFrame:RegisterEvent("SPELLS_CHANGED");
        eventFrame:RegisterEvent("SPELL_UPDATE_USABLE");
        eventFrame:SetScript("OnEvent", updateUsableHealthGlow);
        updateUsableHealthGlow();
    end;
end;
