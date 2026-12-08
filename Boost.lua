-- Friendsmith – Waffen- und Ruestungsverbesserungen
--
-- Wer in der Gilde (oder bei Freunden) Ruestungssets, Wetz- und Gewichtssteine, Zauber- und Manaoele,
-- Zielfernrohre, Schildstacheln, Sporen oder Gegengewichte herstellen kann.
-- Keine eigene Nachricht noetig: die Rezepte stecken schon in rec.recipes (Nachricht "R").
-- Erkannt wird am Namen des hergestellten Gegenstands (englisch und deutsch).

local ADDON, ns = ...
local L = ns.L

-- Reihenfolge = Anzeige-Reihenfolge; erste passende Gruppe gewinnt
local KINDS = {
    { cat = "kit",    part = "armor",  words = { "armor kit", "rüstungsset", "ruestungsset" } },
    { cat = "spike",  part = "armor",  words = { "shield spike", "schildstachel" } },
    { cat = "spurs",  part = "armor",  words = { "spurs", "sporen$" } },
    { cat = "sharp",  part = "weapon", words = { "sharpening stone", "wetzstein" } },
    { cat = "weight", part = "weapon", words = { "weightstone", "gewichtsstein" } },
    { cat = "oil",    part = "weapon", words = { "wizard oil", "mana oil", "frost oil", "shadow oil",
                                                 "zauberöl", "manaöl", "frostöl", "schattenöl" } },
    { cat = "scope",  part = "weapon", words = { "scope", "zielfernrohr" } },
    { cat = "weightc", part = "weapon", words = { "counterweight", "gegengewicht" } },
}

local LABELS = {
    kit = L["Armor kits"],
    spike = L["Shield spikes"],
    spurs = L["Spurs"],
    sharp = L["Sharpening stones"],
    weight = L["Weightstones"],
    oil = L["Weapon oils"],
    scope = L["Scopes"],
    weightc = L["Counterweights"],
}

local ORDER = {}
for i, k in ipairs(KINDS) do ORDER[k.cat] = i end

local cache = {}

-- Art der Verbesserung oder nil
function ns.BoostKind(itemID)
    local c = cache[itemID]
    if c ~= nil then return c or nil end
    local d = ns.ItemData(itemID)
    if not d or not d.name then return nil end -- noch nicht geladen, spaeter erneut
    local low = ns.Lower(d.name)
    local found = false
    for _, k in ipairs(KINDS) do
        for _, w in ipairs(k.words) do
            if low:find(w) then found = k break end
        end
        if found then break end
    end
    cache[itemID] = found
    return found or nil
end

-- { { cat, label, items = { e, ... } }, ... }; e wie beim Buff-Essen (food = true, boost = true),
-- damit Liste, Suche und Details mitlaufen. Rang nach benoetigter Stufe (hoeher = staerker).
function ns.BoostList()
    local DB = FriendsmithDB
    local myGuild = GetGuildInfo("player")
    local now = time()
    local keys = {}
    for key, rec in pairs(DB.chars) do
        if rec.recipes and ns.IsRelevant(rec, myGuild, now) and (not ns.S.onlyMine or rec.mine) then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)

    local items = {}
    for _, key in ipairs(keys) do
        for itemID in pairs(DB.chars[key].recipes) do
            local k = ns.BoostKind(itemID)
            if k then
                local e = items[itemID]
                if not e then
                    local d = ns.ItemData(itemID)
                    e = { food = true, boost = true, levelOnly = true, itemID = itemID, req = d and d.req or 0,
                          ilvl = d and d.ilvl or 0, cat = k.cat, part = k.part,
                          label = (k.part == "armor" and L["Armor"] or L["Weapon"]) .. " · " .. LABELS[k.cat],
                          crafters = {}, text = ns.UseText and ns.UseText(itemID) or nil }
                    items[itemID] = e
                end
                e.crafters[#e.crafters + 1] = key
            elseif ns.ItemData(itemID) == nil then
                ns.pending = true
            end
        end
    end

    local cats, order = {}, {}
    for _, e in pairs(items) do
        local g = cats[e.cat]
        if not g then
            g = { cat = e.cat, label = e.label, items = {} }
            cats[e.cat] = g
            order[#order + 1] = g
        end
        g.items[#g.items + 1] = e
    end
    for _, g in ipairs(order) do
        table.sort(g.items, function(a, b)
            if a.req ~= b.req then return a.req > b.req end
            if a.ilvl ~= b.ilvl then return a.ilvl > b.ilvl end
            return a.itemID < b.itemID
        end)
        for i, e in ipairs(g.items) do
            e.rank = i
            e.best = g.items[1]
        end
    end
    table.sort(order, function(a, b) return ORDER[a.cat] < ORDER[b.cat] end)
    return order
end
