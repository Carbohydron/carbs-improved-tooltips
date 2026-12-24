-- Rewrites wordy "Equip:" stat lines on item tooltips into short "+X Stat" lines.
-- Damage and healing bonuses are shown separately, as "Spell Damage" and "Spell Healing",
-- matching the wording of the default UI's item comparison.

-- Spell damage and healing lines can end with a condition: ". This effect is doubled at Night."
-- or " while in Snowy areas." (any area type). Their patterns capture everything after the amount
-- or "effects", and this returns the text to add to each stat line (", doubled at Night",
-- " while in Snowy areas"), or nil for any other ending so the line is left as it is.
local function conditionSuffix(rest)
    if rest == "." then return "" end
    local area = rest:match("^( while in [%a%- ]+ areas?)%.?$")
    if area then return area end
    if rest:match("^%. This effect is doubled at [Nn]ight%.?$") then return ", doubled at Night" end
end

-- Each rule: an anchored pattern and a function that builds the new text from its captures.
-- Rules are tried in order; the first match wins. Anchoring on "^Equip: " makes most tooltip
-- lines fail each pattern within the first few characters.
local rules = {
    -- Damage and healing
    {
        pattern = "^Equip: Increases damage and healing done by magical spells and effects by up to (%d+)(.*)$",
        format = function(amount, rest)
            local suffix = conditionSuffix(rest)
            if suffix then return "+" .. amount .. " Spell Damage" .. suffix .. "\n+" .. amount .. " Spell Healing" .. suffix end
        end,
    },
    -- Damage only
    {
        pattern = "^Equip: Increases damage done by magical spells and effects by up to (%d+)(.*)$",
        format = function(amount, rest)
            local suffix = conditionSuffix(rest)
            if suffix then return "+" .. amount .. " Spell Damage" .. suffix end
        end,
    },
    -- Damage against a creature type
    {
        pattern = "^Equip: Increases damage done to (%a+) by magical spells and effects by up to (%d+)(.*)$",
        format = function(specific, amount, rest)
            local suffix = conditionSuffix(rest)
            if suffix then return "+" .. amount .. " Spell Damage against " .. specific .. suffix end
        end,
    },
    -- Damage for one school
    {
        pattern = "^Equip: Increases damage done by (%a+) spells and effects by up to (%d+)(.*)$",
        format = function(specific, amount, rest)
            local suffix = conditionSuffix(rest)
            if suffix then return "+" .. amount .. " " .. specific .. " Spell Damage" .. suffix end
        end,
    },
    -- Healing with a smaller damage bonus
    {
        pattern = "^Equip: Increases healing done by up to (%d+) and damage done by up to (%d+) for all magical spells and effects(.*)$",
        format = function(healing, damage, rest)
            local suffix = conditionSuffix(rest)
            if suffix then return "+" .. damage .. " Spell Damage" .. suffix .. "\n+" .. healing .. " Spell Healing" .. suffix end
        end,
    },
    -- Healing only
    {
        pattern = "^Equip: Increases healing done by spells and effects by up to (%d+)(.*)$",
        format = function(amount, rest)
            local suffix = conditionSuffix(rest)
            if suffix then return "+" .. amount .. " Spell Healing" .. suffix end
        end,
    },
    {
        pattern = "^Equip: %+(%d+) Attack Power%.?$",
        format = function(amount) return "+" .. amount .. " Attack Power" end,
    },
    -- Attack power against a creature type
    {
        pattern = "^Equip: %+(%d+) Attack Power against (%a+)%.?$",
        format = function(amount, specific) return "+" .. amount .. " Attack Power against " .. specific end,
    },
    {
        pattern = "^Equip: %+(%d+) [Rr]anged Attack Power%.?$",
        format = function(amount) return "+" .. amount .. " Ranged Attack Power" end,
    },
    {
        pattern = "^Equip: Improves your chance to hit by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Hit" end,
    },
    {
        pattern = "^Equip: Improves your chance to get a critical strike by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Critical Strike chance" end,
    },
    {
        pattern = "^Equip: Increases your chance to [Dd]odge an attack by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Dodge" end,
    },
    {
        pattern = "^Equip: Increases your chance to [Pp]arry an attack by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Parry" end,
    },
    {
        pattern = "^Equip: Reduces chance to be [Dd]odged or [Pp]arried by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Expertise" end,
    },
    {
        pattern = "^Equip: Increases your attack speed and casting speed by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Haste" end,
    },
    {
        pattern = "^Equip: Increases your chance to [Bb]lock attacks with a shield by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Block chance" end,
    },
    {
        pattern = "^Equip: Increases the [Bb]lock [Vv]alue of your shield by (%d+)%.?$",
        format = function(amount) return "+" .. amount .. " Block Value" end,
    },
    {
        pattern = "^Equip: Your spells pierce (%d+) [Mm]agical [Rr]esistance%.?$",
        format = function(amount) return "+" .. amount .. " Magical Penetration" end,
    },
    -- Movement speed, with or without where it applies, e.g. "in Snowy areas"
    {
        pattern = "^Equip: Movement speed increased by ([%d%.]+)%%(.-)%.?$",
        format = function(amount, where) return "+" .. amount .. "% Movement speed" .. where end,
    },
    {
        pattern = "^Equip: Decreases all threat generated by ([%d%.]+)%%%.?$",
        format = function(amount) return "-" .. amount .. "% Threat" end,
    },
    {
        pattern = "^Equip: Increases all threat generated by ([%d%.]+)%%%.?$",
        format = function(amount) return "+" .. amount .. "% Threat" end,
    },
    -- Defense or weapon skill, e.g. "Defense", "Two-Handed Axes" or "Daggers"
    {
        pattern = "^Equip: Increased ([%a%- ]+) %+(%d+)%.?$",
        format = function(skill, amount) return "+" .. amount .. " " .. skill .. " skill" end,
    },
    {
        pattern = "^Equip: Restores (%d+) [Mm]ana per 5 sec%.?$",
        format = function(amount) return "+" .. amount .. " Mana per 5 sec." end,
    },
    {
        pattern = "^Equip: Restores (%d+) [Hh]ealth per 5 sec%.?$",
        format = function(amount) return "+" .. amount .. " Health per 5 sec." end,
    },
}

-- Returns the new text, or nil when no rule matches
local function getReplacementText(text)
    for _, rule in ipairs(rules) do
        -- Patterns have at most three captures; rules with fewer just ignore the rest.
        -- A format may return nil to leave the line alone (e.g. an unknown ending).
        local capture1, capture2, capture3 = text:match(rule.pattern)

        if capture1 then
            return rule.format(capture1, capture2, capture3)
        end
    end
end

-- Some Blizzard UI (e.g. the Cooldown Manager) builds tooltips whose text is a "secret" value.
-- Addon code can't read secret strings, so those lines are left alone. Older clients have no
-- issecretvalue, so fall back to treating nothing as secret.
local issecretvalue = issecretvalue or function() return false end

local function rewriteTooltipLines(self, data)
    if not data or not data.lines then return end

    for _, line in ipairs(data.lines) do
        local text = line.leftText
        if type(text) == "string" and not issecretvalue(text) then
            -- Only write lines we change. Every field addon code writes is tainted, and Blizzard
            -- code that later reads it is tainted too, which breaks its handling of secret values
            -- elsewhere in the same tooltip (e.g. "attempt to index local 'color'").
            local replacement = getReplacementText(text)
            if replacement then
                line.leftText = replacement
            end
        end
    end
end

-- Items, plus spells: a profession recipe ("Leatherworking: ...") is a Spell tooltip that
-- lists the item it makes as ordinary lines after a NestedBlock line
TooltipDataProcessor.AddTooltipPreCall(Enum.TooltipDataType.Item, rewriteTooltipLines)
TooltipDataProcessor.AddTooltipPreCall(Enum.TooltipDataType.Spell, rewriteTooltipLines)
