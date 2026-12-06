local _, core = ...;
core.Utils = {};

function core:SetBarFont(fontString, fontSize)
    if not fontString then return; end;
    fontString:SetFont("Fonts\\FRIZQT__.TTF", math.floor((fontSize or 12) * (core.fontScale or 1) + 0.5), "OUTLINE");
end;

local cooldownFontCount = 0;

function core:SetThickCooldownFont(cooldown)
    if not core.thickMode then return; end;
    local path, size, flags = cooldown:GetCountdownFontString():GetFont();
    cooldownFontCount = cooldownFontCount + 1;
    local fontName = "BarsThickCooldownFont" .. cooldownFontCount;
    local font = CreateFont(fontName);
    font:SetFont(path, math.floor(size * core.fontScale / 1.5 + 0.5), flags);
    cooldown:SetCountdownFont(fontName);
end;

function core.Utils:FilterToNewArray(arr, func)
    local newArray = {};
    local newIndex = 1;
    for oldIndex, v in ipairs(arr) do
        if func(v, oldIndex) then
            newArray[newIndex] = v;
            newIndex = newIndex + 1;
        end;
    end;
    return newArray;
end;

function core.Utils:MapUnique(arr, func)
    local newArray = {};
    local newIndex = 1;
    for oldIndex, v in ipairs(arr) do
        local newValue = func(v, oldIndex);
        local newValueFound = false;
        for i = 0, # newArray do
            if newArray[i] == newValue then
                newValueFound = true;
            end;
        end;
        if not newValueFound then
            newArray[newIndex] = newValue;
            newIndex = newIndex + 1;
        end;
    end;
    return newArray;
end;

function core.Utils:FormatTime(seconds)
    local minutes = math.floor(seconds / 60);
    local secondsLeft = seconds % 60;
    if secondsLeft < 10 and minutes > 0 then
        secondsLeft = "0" .. secondsLeft;
    end;
    if minutes > 0 then
        return minutes .. ":" .. secondsLeft;
    else
        return secondsLeft;
    end;
end;

function core.Utils:DefaultsTableChecker(current, defaults)
    for key, value in pairs(defaults) do
        if current[key] == nil then
            current[key] = value;
        end;
    end;
end;
