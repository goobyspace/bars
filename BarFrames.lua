local _, core = ...;

-- the pinged unit is read from the unit attribute, dont mixin or set frame.unit ourselves or blizzard refuses to ping a secret guid
local function withPingTemplate(templates)
    if C_XMLUtil.GetTemplateInfo("PingableUnitFrameTemplate") then
        return templates .. ", PingableUnitFrameTemplate";
    end;
    return templates;
end;

function core:AddUnitTooltip(button, unit)
    button:HookScript("OnEnter", function(self)
        if not UnitExists(unit) then return; end;
        GameTooltip_SetDefaultAnchor(GameTooltip, self);
        GameTooltip:SetUnit(unit);
        GameTooltip:Show();
    end);
    button:HookScript("OnLeave", function()
        GameTooltip:Hide();
    end);
end;

function core:InitializeBarFrames()
    core:InitializeLayout();

    -- playerframe
    do
        PlayerFrame:SetScript("OnEvent", nil);
        PlayerFrame:Hide();

        local function disableBlizzardResourceFrame(resourceFrame)
            if not resourceFrame then return; end;
            resourceFrame:SetScript("OnEvent", nil);
            resourceFrame:Hide();
            resourceFrame:HookScript("OnShow", function(self)
                self:Hide();
            end);
        end;

        disableBlizzardResourceFrame(ComboFrame);
        disableBlizzardResourceFrame(PlayerFrame.classPowerBar);

        local playerFrame = CreateFrame("Frame", "PlayerFrameContainer", UIParent, withPingTemplate("SecureHandlerStateTemplate"));
        core:SetPixelSize(playerFrame, core.width, core.playerHeight);
        core:SetPixelPoint(playerFrame, "BOTTOM", UIParent, "CENTER", 0, core.playerFrameY);
        core:SnapToPixelGrid(playerFrame);
        playerFrame:SetAttribute("unit", "player");

        playerFrame.click = CreateFrame("Button", "PlayerFrameClick", playerFrame, withPingTemplate("SecureActionButtonTemplate"));
        playerFrame.click:SetPoint("CENTER");
        core:SetPixelSize(playerFrame.click, core.width, core.playerHeight);

        if core.Debug then
            playerFrame.bg = playerFrame:CreateTexture();
            playerFrame.bg:SetPoint("CENTER");
            playerFrame.bg:SetColorTexture(0, 1, 0, 0.5);
            core:SetPixelSize(playerFrame.bg, core.width, core.playerHeight);
        end;

        playerFrame.click:SetAttribute("unit", "player");
        playerFrame.click:SetAttribute("type1", "target");
        playerFrame.click:SetAttribute("type2", "togglemenu");
        playerFrame.click:RegisterForClicks("AnyUp", "AnyDown");
        core:AddUnitTooltip(playerFrame.click, "player");

        local widgets = core:CreateWidgets(playerFrame);

        local experienceBar = core:CreateExperienceBar(playerFrame);
        if experienceBar then
            core:SetPixelPoint(experienceBar, "BOTTOM", UIParent, "BOTTOM", 0, 4 * core.pixel);
            core:SnapToPixelGrid(experienceBar);
        end;

        if core.CreateReputationBar then
            core:CreateReputationBar(playerFrame, experienceBar);
        end;

        local primaryResourceBar = core:CreatePrimaryBar(playerFrame);
        core:SetPixelPoint(primaryResourceBar, "BOTTOM", playerFrame, "BOTTOM", 0, core.primaryBarOffset);
        core:SnapToPixelGrid(primaryResourceBar);

        -- everything under the bars hangs off the primary bar instead of the frame, thick mode moves that bar around
        core:SetPixelPoint(widgets, "BOTTOM", primaryResourceBar, "BOTTOM", 0, -core.primaryBarOffset);

        local secondaryResourceBar = core:CreateSecondaryBar(playerFrame);
        local tertiaryResourceBar = core:CreateTertiaryBar(playerFrame);

        local swingTimer = core.CreateSwingTimer and core:CreateSwingTimer(playerFrame);

        local castbar = core:CreatePlayerCastbar(playerFrame);
        core:SetPixelPoint(castbar, "TOP", primaryResourceBar, "BOTTOM", 0,
            core.playerCastbarOffsetY - core.primaryBarOffset);

        if core.CreateCooldownTracker then
            core:CreateCooldownTracker(playerFrame, castbar);
        end;

        local flightPathTimer = core:CreateFlightPathTimer(playerFrame);
        core:SetPixelPoint(flightPathTimer, "TOP", primaryResourceBar, "BOTTOM", 0,
            core.playerCastbarOffsetY - core.primaryBarOffset);

        core:CreateBreathBar(UIParent);

        local auraTracker;
        local trackers;
        if core.CreateAuraTracker then
            auraTracker = core:CreateAuraTracker(playerFrame);
            core:SetPixelPoint(auraTracker, "TOP", primaryResourceBar, "BOTTOM", 0, -2 - core.primaryBarOffset);
            trackers = core:CreateTrackers(playerFrame, auraTracker);
        end;

        if core.CreateTotemTracker then
            local totemTracker = core:CreateTotemTracker(playerFrame);
            if totemTracker then
                core:SetPixelPoint(totemTracker, "BOTTOM", trackers and trackers.hasEntries and trackers or auraTracker, "TOPRIGHT",
                    27, -32);
                core:SnapToPixelGrid(totemTracker);
            end;
        end;

        local hpBar = core:CreateHPBar(playerFrame);
        if core.CreateSpellWidgets then
            core:CreateSpellWidgets(hpBar, primaryResourceBar);
        end;

        -- the stock template only sends a guid and the hp ping needs isPlayerResource, overriding is fine here since the player guid is never secret
        local function playerPingInfo()
            return { guid = UnitGUID("player"), isPlayerResource = hpBar:IsMouseOver() };
        end;
        playerFrame.GetTargetInfo = playerPingInfo;
        playerFrame.click.GetTargetInfo = playerPingInfo;

        local petFrame = core:CreatePetFrame(playerFrame, swingTimer);

        local secondaryShown = false;
        local tertiaryShown = false;
        local petShown = false;
        local layoutPending = false;

        local function updateLayout()
            local canMovePet = not InCombatLockdown();
            if not canMovePet then
                layoutPending = true;
            end;

            local primaryOffset = core.primaryBarOffset;
            if core.thickMode then
                -- the hp bar keeps its standard top, so the extra room a secondary bar needs opens up below it
                if not secondaryShown then
                    primaryOffset = primaryOffset + core.rowStep - core.standardRowStep;
                end;
                core:SetPixelPoint(primaryResourceBar, "BOTTOM", playerFrame, "BOTTOM", 0, primaryOffset);
                core:SnapToPixelGrid(primaryResourceBar);
            end;

            local offset = primaryOffset + core.rowStep;

            if secondaryShown then
                core:SetPixelPoint(secondaryResourceBar, "BOTTOM", playerFrame, "BOTTOM", 0,
                    primaryOffset + core.rowStep);
                offset = offset + core.rowStep;
            end;

            core:SetPixelPoint(hpBar, "BOTTOM", playerFrame, "BOTTOM",
                (core.width - hpBar:GetWidth()) / 2, offset);

            core:SetPixelPoint(tertiaryResourceBar, "BOTTOM", playerFrame, "BOTTOM",
                -(core.width - tertiaryResourceBar:GetWidth()) / 2, offset);

            local petOffset = offset + (tertiaryShown and core.rowStep or 0);

            if canMovePet then
                core:SetPixelPoint(petFrame, "BOTTOM", playerFrame, "BOTTOM", -core.width / 6, petOffset);
            end;

            if swingTimer then
                core:SetPixelPoint(swingTimer, "BOTTOM", playerFrame, "BOTTOM", -core.width / 6,
                    petShown and (petOffset + core.rowStep) or petOffset);
            end;

            core:SnapToPixelGrid(secondaryResourceBar);
            core:SnapToPixelGrid(hpBar);
            core:SnapToPixelGrid(tertiaryResourceBar);
            if canMovePet then
                core:SnapToPixelGrid(petFrame);
            end;
            core:SnapToPixelGrid(swingTimer);
        end;

        local layoutRetryFrame = CreateFrame("Frame");
        layoutRetryFrame:RegisterEvent("PLAYER_REGEN_ENABLED");
        layoutRetryFrame:SetScript("OnEvent", function()
            if layoutPending then
                layoutPending = false;
                updateLayout();
            end;
        end);

        petShown = petFrame:IsShown();
        petFrame:HookScript("OnShow", function()
            petShown = true;
            updateLayout();
        end);
        petFrame:HookScript("OnHide", function()
            petShown = false;
            updateLayout();
        end);

        if secondaryResourceBar then
            function secondaryResourceBar:SetHidden(hidden)
                if hidden then
                    secondaryResourceBar:Hide();
                    secondaryShown = false;
                else
                    secondaryResourceBar:Show();
                    secondaryShown = true;
                end;
                updateLayout();
            end;
        end;

        if tertiaryResourceBar then
            function tertiaryResourceBar:SetHidden(hidden)
                if hidden then
                    tertiaryResourceBar:Hide();
                    tertiaryShown = false;
                else
                    tertiaryResourceBar:Show();
                    tertiaryShown = true;
                end;
                updateLayout();
            end;
        end;

        updateLayout();
    end;

    --targetframe
    do
        TargetFrame:SetScript("OnEvent", nil);
        TargetFrame:Hide();

        local targetFrame = CreateFrame("Frame", "TargetFrameContainer", UIParent, withPingTemplate("SecureHandlerStateTemplate"));
        core:SetPixelSize(targetFrame, core.width, core.targetHeight);
        core:SetPixelPoint(targetFrame, "TOP", UIParent, "CENTER", 0, core.targetFrameY);
        core:SnapToPixelGrid(targetFrame);

        targetFrame.click = CreateFrame("Button", "TargetFrameClick", targetFrame, withPingTemplate("SecureActionButtonTemplate"));
        targetFrame.click:SetPoint("CENTER");
        core:SetPixelSize(targetFrame.click, core.width, core.targetHeight);

        if core.Debug then
            targetFrame.bg = targetFrame:CreateTexture();
            targetFrame.bg:SetPoint("CENTER");
            targetFrame.bg:SetColorTexture(0, 0, 1, 0.5);
            core:SetPixelSize(targetFrame.bg, core.width, core.targetHeight);
        end;

        targetFrame.click:SetAttribute("unit", "target");
        targetFrame.click:SetAttribute("type1", "target");
        targetFrame.click:SetAttribute("type2", "togglemenu");
        targetFrame.click:RegisterForClicks("AnyUp", "AnyDown");
        core:AddUnitTooltip(targetFrame.click, "target");

        local hpBar = core:CreateTargetHPBar(targetFrame);
        core:SetPixelPoint(hpBar, "TOP", targetFrame, "TOP", 0, core.targetHpRowOffset);
        core:SnapToPixelGrid(hpBar);

        local widgets = core:CreateTargetWidgets(targetFrame, hpBar);
        widgets:SetPoint("TOP");

        local primaryResourceBar = core:CreateTargetResourceBar(targetFrame);
        core:SetPixelPoint(primaryResourceBar, "TOPLEFT", targetFrame, "TOPLEFT", 0, core.targetResourceRowOffset);
        core:SnapToPixelGrid(primaryResourceBar);

        local targetOfTargetBar = core:CreateTargetTargetHPBar(targetFrame);
        core:SetPixelPoint(targetOfTargetBar, "TOPRIGHT", targetFrame, "TOPRIGHT", 0, core.targetResourceRowOffset);
        core:SnapToPixelGrid(targetOfTargetBar);

        local castbar = core:CreateTargetCastbar(targetFrame);
        if core.isForever then
            core:SetPixelPoint(castbar, "TOP", targetFrame, "BOTTOM", 0, core.targetCastbarOffsetY);
        else
            core:SetPixelPoint(castbar, "BOTTOM", targetFrame, "TOP", 0,
                4 * core.fontScale + core.barGrowth);
        end;

        local BigDebuffs = core:CreateImportantDebuffsFrame(targetFrame);
        core:SetPixelPoint(BigDebuffs, "TOPRIGHT", hpBar.hpText, "TOPLEFT", -4, 0);

        local mainBuffs = core:CreateMainBuffsFrame(targetFrame);
        core:SetPixelPoint(mainBuffs, "TOPLEFT", hpBar, "TOPRIGHT", 4, -6);

        local normalDebuffs = core:CreateNormalDebuffsFrame(targetFrame);
        local targetTextHeight = math.floor(12 * core.fontScale + 0.5);
        local targetTextGap = core.labelAboveBar - targetTextHeight / 2 - core.barBgHeight / 2;
        core:SetPixelPoint(normalDebuffs, "BOTTOMLEFT", hpBar.bar, "LEFT", 0,
            core.labelAboveBar + targetTextHeight / 2 + targetTextGap);
        core:SnapToPixelGrid(normalDebuffs);

        -- taint safe way to hide/show this depending on target
        targetFrame:SetAttribute("unit", "target");
        RegisterUnitWatch(targetFrame, false);
    end;
end;
