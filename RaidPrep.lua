local _, ns = ...
local W = ns.W
local L = ns.L

-- Raid Prep tab: per raid, the likely boss types and biome, useful equipment and
-- consumables, and for each of them who in the guild has it (bags, bank, equipped)
-- and who can craft it (Professions tab data).
--
-- Boss types, biomes and the item picks come from a community preview of the Forever
-- raids (unconfirmed, hence the "?" marks); raid sizes and the Onyxia attunement from
-- Blizzard's raid overview. Item and recipe IDs are checked against ForeverDB and the
-- Forever client's recipe table.
local Prep = {}
ns.Prep = Prep
ns.Pages = ns.Pages or {}
ns.Pages.Prep = Prep

-- Shared entries. `r` = recipe spell IDs (their crafted items count as owned items).
local HEAL_MANA = { r = { 17556, 17580 }, name = "Major Healing & Mana Potions" }
local FLASKS = { r = { 17635, 17636, 17637 }, name = "Flasks", note = "Titans · Distilled Wisdom · Supreme Power" }
local ELIXIRS = {
	r = { 17571, 11472, 17557, 17573, 11476, 26277, 21923, 24365, 17555, 17554 },
	name = "Class elixirs", note = "Mongoose, Giants, Greater Arcane, Shadow/Fire/Frost Power...",
}
local CLEANSE = { r = { 11452, 17572, 23787 }, items = { 6452 }, name = "Restorative · Purification · Anti-Venom" }
local ROYAL_SEAL = { 18465, 18466, 18467, 18468, 18469, 18470, 18471, 18472, 18473 } -- one per class
local function With(entry, note)
	local copy = {}
	for k, v in pairs(entry) do copy[k] = v end
	copy.note = note
	return copy
end

Prep.RAIDS = {
	{
		key = "BARROW", name = "Barrow Deeps", size = 10,
		biome = "Cavernous / Underground · Stronghold (possibly Haunted)",
		bosses = {
			{ "Deepscar Matriarch", "Beast" },
			{ "Khalith the Dreadspinner", "Beast (spider)" },
			{ "Amethrax", "Elemental?" },
			{ "Ravus & Darlissa", "Beast (spider pair)" },
			{ "Elder Tangleclaw", "Beast? Humanoid?" },
			{ "Well of Sorrow", "Undead / Spirit" },
			{ "Del'lynar Songwood", "Humanoid (night elf)" },
			{ "Sonya Darkhallow", "Humanoid / Undead" },
		},
		consumables = {
			{ r = { 17575 } },
			{ r = { 17578 }, note = "barrow / spirits" },
			{ r = { 17577 }, note = "Amethrax?" },
			{ items = { 13180 }, name = "Stratholme Holy Water", note = "AoE damage to undead" },
			With(CLEANSE, "poisons & curses"),
			{ r = { 6624 }, note = "stun & snare immunity" },
			HEAL_MANA, FLASKS, ELIXIRS,
		},
		equipment = {
			{ items = { 13209 }, name = "Seal of the Dawn", note = "AP vs undead" },
			{ items = { 19812 }, name = "Rune of the Dawn", note = "spell damage vs undead" },
			{ items = { 13246 }, name = "Argent Avenger", note = "AP proc vs undead" },
			{ items = { 275347 }, name = "Lichbane", note = "stuns undead" },
			{ items = ROYAL_SEAL, name = "Royal Seal of Eldre'Thalas", note = "humanoids / Cavernous / Haunted (by class)" },
			{ items = { 279910 }, name = "Beastslayer's Trident", note = "beast bosses" },
			{ items = { 280071 }, name = "Flamebreak Talisman", note = "bonus agility near elementals" },
			{ items = { 13966, 274386 }, name = "Mark of Tyranny · Toy Soldier", note = "Stronghold" },
			{ items = { 272440, 19287 }, name = "Defender's Grip Stabilizer · DMC: Heroism", note = "Stronghold" },
			{ items = { 11302, 20512 }, name = "Uther's Strength · Sanctified Orb", note = "Haunted" },
		},
	},
	{
		key = "SUMMIT", name = "Hyjal Summit", size = 20,
		biome = "Forest & Grassland · Mountainous",
		bosses = {
			{ "Bandalar", "Elemental?" },
			{ "Ancient of Decay", "Elemental? Undead?" },
			{ "Time-Lost Battalion", "Humanoid?" },
			{ "Sylvestris Dusksong", "Humanoid? (night elf)" },
			{ "Old Gloomlurker", "Beast? Undead?" },
			{ "Gharalis the Abyssal", "Demon?" },
			{ "Kathris the Haunted", "Undead?" },
			{ "Anara Chillwind", "Elemental? Humanoid?" },
			{ "Elder Minderel", "Elemental? Humanoid?" },
			{ "Tracker Stillwind", "Humanoid?" },
			{ "Council of Thorns", "Humanoid? Elemental?" },
			{ "Nythus the Dreambound", "Dragonkin?" },
			{ "The Wild King", "Beast? (wild god)" },
		},
		consumables = {
			{ r = { 17575 }, note = "Anara Chillwind?" },
			{ r = { 17578 }, note = "Kathris · Gharalis?" },
			{ r = { 17576 } },
			With(CLEANSE, "disease & poison"),
			{ r = { 6624 }, note = "roots & stuns" },
			HEAL_MANA, FLASKS, ELIXIRS,
		},
		equipment = {
			{ items = { 19120, 270275 }, name = "Rune of the Guard Captain · Cleansed Vilebranch Medallion", note = "AP tripled in Forest" },
			{ items = { 270225, 270276 }, name = "Jewel of the Guard Captain · Cleansed Vilebranch Icon", note = "Forest" },
			{ items = { 270226 }, name = "Golden Banana", note = "Forest" },
			{ items = { 272060, 272062, 271904, 271906 }, name = "Relentless Raider's Seal (H) · Volunteer's Lucky Seal (A)", note = "Forest" },
			{ items = { 11819 }, name = "Second Wind", note = "mana, doubled in Mountainous" },
			{ items = { 13209, 19812 }, name = "Seal of the Dawn · Rune of the Dawn", note = "undead" },
			{ items = { 13246 }, name = "Argent Avenger", note = "undead" },
			{ items = { 280071 }, name = "Flamebreak Talisman", note = "elementals" },
			{ items = { 22268 }, name = "Draconic Infused Emblem", note = "Nythus? (dragonkin)" },
		},
	},
	{
		key = "ONY", name = "Onyxia's Lair", mapID = 249, size = 40, attune = "ONY",
		biome = "Cavernous / Underground",
		bosses = { { "Onyxia", "Dragonkin" } },
		consumables = {
			{ r = { 17574 }, note = "breaths & fireballs" },
			{ items = { 12455 }, name = "Juju Ember", note = "+15 fire resistance" },
			{ r = { 1250778 }, note = "+400 health, +500 armor" },
			{ r = { 17570 }, note = "tanks" },
			{ r = { 1251740, 1251734, 1251747 }, name = "Major Frenzy · Spellblasting · Mender's", note = "30 sec burst" },
			HEAL_MANA, FLASKS, ELIXIRS,
		},
		equipment = {
			{ items = { 16309 }, name = "Drakefire Amulet", note = "required to enter (in bags)" },
		},
	},
}

-- Items worth tracking, and each entry's full item list (own items + crafted items).
local WATCH, WATCH_LIST = {}, {}
local function EntryItems(e)
	if e.all then return e.all end
	local all, seen = {}, {}
	local function Add(id) if id and not seen[id] then seen[id] = true; all[#all + 1] = id end end
	for _, id in ipairs(e.items or {}) do Add(id) end
	for _, id in ipairs(e.r or {}) do Add(ns.Recipes.byID[id] and ns.Recipes.byID[id].item) end
	e.all = all
	return all
end
for _, raid in ipairs(Prep.RAIDS) do
	for _, list in ipairs({ raid.consumables, raid.equipment }) do
		for _, e in ipairs(list) do
			for _, id in ipairs(EntryItems(e)) do
				if not WATCH[id] then WATCH[id] = true; WATCH_LIST[#WATCH_LIST + 1] = id end
			end
		end
	end
end
table.sort(WATCH_LIST)
Prep.WATCH = WATCH

---------------------------------------------------------------------------
-- The player's own prep items: flat { itemID, count, itemID, count, ... }
---------------------------------------------------------------------------
local function Count(id)
	local n = 0
	if C_Item and C_Item.GetItemCount then n = C_Item.GetItemCount(id, true) or 0
	elseif GetItemCount then n = GetItemCount(id, true) or 0 end
	if n == 0 and C_Item and C_Item.IsEquippedItem and C_Item.IsEquippedItem(id) then n = 1 end
	return n
end

-- Inside a raid, potions and flasks are used all the time: keep the last count from
-- outside instead of re-sending it after every potion.
function Prep.Collect(previous)
	local _, instanceType = IsInInstance()
	if instanceType == "raid" and previous then return previous end
	local out = {}
	for _, id in ipairs(WATCH_LIST) do
		local n = Count(id)
		if n > 0 then out[#out + 1] = id; out[#out + 1] = math.min(n, 9999) end
	end
	return out
end

---------------------------------------------------------------------------
-- Page
---------------------------------------------------------------------------
local COLS = {
	{ key = "name", label = "Name", width = 218 },
	{ key = "note", label = L["Why"], width = 126 },
	{ key = "have", label = L["Have"], width = 48, justify = "CENTER" },
	{ key = "craft", label = L["Craft"], width = 48, justify = "CENTER" },
}

local function MaxLevel() return (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion()) or 60 end

local function ItemName(id) return ns.ItemName(id) end

-- The raid's name from the game (by instance map ID) where it has one.
local function RaidName(raid)
	local zone = raid.mapID and GetRealZoneText and GetRealZoneText(raid.mapID)
	return (type(zone) == "string" and zone ~= "") and zone or L[raid.name]
end

-- The game's own (localized) item name where the entry is one item; group names are translated.
local function EntryName(e)
	-- One or two items: their names from the game by item ID ("A · B").
	if e.items and #e.items <= 2 and not e.r then
		local names = {}
		for i, id in ipairs(e.items) do names[i] = ns.ItemName(id) end
		if #names == #e.items then return table.concat(names, " · ") end
	end
	if e.name then return L[e.name] end
	local r = e.r and ns.Recipes.byID[e.r[1]]
	return (r and r.item and ItemName(r.item)) or (r and r.en) or "?"
end

local function EntryIcon(e)
	local id = EntryItems(e)[1]
	local icon = id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
	return icon or 134400
end

function Prep:Build(page)
	self.page = page
	self.raid = Prep.RAIDS[1]

	local dd = W.Dropdown(page, 170)
	dd:SetPoint("TOPLEFT", 8, -30)
	dd:SetupMenu(function(_, root)
		local function Is(v) return self.raid == v end
		local function Set(v) self.raid = v; self.selected = nil; self:Refresh() end
		for _, raid in ipairs(Prep.RAIDS) do root:CreateRadio(("%s (%d)"):format(RaidName(raid), raid.size), Is, Set, raid) end
	end)

	self.online = W.Checkbox(page, L["Count online members only"], function(cb)
		self.onlineOnly = cb:GetChecked()
		self:Refresh()
	end)
	self.online:SetPoint("LEFT", dd, "RIGHT", 10, 0)

	local list = W.ColumnList(page, COLS, nil, 20, function(row, data) self:InitRow(row, data) end)
	self.box = list.box

	self.hint = W.Label(page, L["Boss types and picks are from a community preview and may change."], "GameFontDisableSmall")
	self.hint:SetPoint("BOTTOMLEFT", 10, 8)

	local d = W.DetailInset(page, list)
	self.detail = d
	d.head = CreateFrame("Frame", nil, d)
	d.head:SetPoint("TOPLEFT", 10, -10)
	d.head:SetPoint("TOPRIGHT", -10, -10)
	d.head:SetHeight(44)
	d.head:EnableMouse(true)
	d.head:SetScript("OnLeave", GameTooltip_Hide)
	d.icon = d.head:CreateTexture(nil, "ARTWORK")
	d.icon:SetSize(36, 36)
	d.icon:SetPoint("TOPLEFT")
	d.title = W.Label(d.head, "", "GameFontNormalLarge")
	d.title:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 8, -1)
	d.title:SetPoint("RIGHT")
	d.title:SetWordWrap(false)
	d.sub = W.Label(d.head, "", "GameFontHighlightSmall")
	d.sub:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4)
	d.sub:SetPoint("RIGHT")
	d.sub:SetWordWrap(false)
	d.box = W.ScrollList(d, 18, function(row, data) ns.Pages.Profs:InitDetailRow(row, data) end)
	d.box:SetPoint("TOPLEFT", 8, -60)
	d.box:SetPoint("BOTTOMRIGHT", -26, 8)
end

local function ItemTooltip(owner, e)
	local id = EntryItems(e)[1]
	if not id then return end
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(id)
	if e.note then GameTooltip:AddLine(L[e.note], 0.4, 1, 0.8, true) end
	GameTooltip:Show()
end

function Prep:InitRow(row, data)
	if not row.fields then row.fields = W.RowColumns(row, COLS) end
	local f = row.fields
	row:SetScript("OnLeave", GameTooltip_Hide)
	if data.header then
		row.Stripe:Hide()
		row.Selected:Hide()
		row:SetScript("OnClick", nil)
		row:SetScript("OnEnter", nil)
		f.name:SetText(NORMAL_FONT_COLOR:WrapTextInColorCode(data.header))
		f.note:SetText("")
		f.have:SetText("")
		f.craft:SetText("")
		return
	end
	row.Stripe:SetShown(data.idx % 2 == 0)
	if data.boss then
		row.Selected:Hide()
		row:SetScript("OnClick", nil)
		row:SetScript("OnEnter", nil)
		f.name:SetText(data.boss[1])
		f.note:SetText(GREEN_FONT_COLOR:WrapTextInColorCode(L[data.boss[2]]))
		f.have:SetText("")
		f.craft:SetText("")
		return
	end
	local e = data.e
	f.name:SetText(("|T%s:14:14|t %s"):format(EntryIcon(e), EntryName(e)))
	f.note:SetText(e.note and GREEN_FONT_COLOR:WrapTextInColorCode(L[e.note]) or "")
	f.have:SetText(data.owners > 0 and data.owners or GRAY_FONT_COLOR:WrapTextInColorCode("0"))
	if not e.r then
		f.craft:SetText(GRAY_FONT_COLOR:WrapTextInColorCode("-"))
	else
		f.craft:SetText(data.crafters > 0 and data.crafters or RED_FONT_COLOR:WrapTextInColorCode("0"))
	end
	row.Selected:SetShown(self.selected == e)
	row:SetScript("OnEnter", function(r) ItemTooltip(r, e) end)
	row:SetScript("OnClick", function() self.selected = (self.selected ~= e) and e or nil; self:Refresh() end)
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
-- owned[itemID] = { { name, count }, ... } over current guild members.
local function BuildOwners(onlineOnly)
	local owned = {}
	for name, c in pairs(ns.g.chars) do
		local info = ns.roster[name]
		if info and (not onlineOnly or info.online) and type(c.own) == "table" then
			for i = 1, #c.own - 1, 2 do
				local id, n = c.own[i], c.own[i + 1]
				if WATCH[id] then
					owned[id] = owned[id] or {}
					table.insert(owned[id], { name, n })
				end
			end
		end
	end
	return owned
end

-- Distinct people owning any of an entry's items, with their total count.
local function Owners(e, owned)
	local byName, list = {}, {}
	for _, id in ipairs(EntryItems(e)) do
		for _, o in ipairs(owned[id] or {}) do
			if not byName[o[1]] then byName[o[1]] = { o[1], 0 }; list[#list + 1] = byName[o[1]] end
			byName[o[1]][2] = byName[o[1]][2] + o[2]
		end
	end
	return list
end

local function Crafters(e, index, onlineOnly)
	local seen, list = {}, {}
	for _, id in ipairs(e.r or {}) do
		for _, name in ipairs(index.crafters[id] or {}) do
			if not seen[name] and (not onlineOnly or ns.roster[name].online) then seen[name] = true; list[#list + 1] = name end
		end
	end
	return list
end

local function ByOnlineThenName(a, b)
	local na, nb = type(a) == "table" and a[1] or a, type(b) == "table" and b[1] or b
	local oa, ob = ns.roster[na] and ns.roster[na].online, ns.roster[nb] and ns.roster[nb].online
	if oa ~= ob then return oa and true or false end
	return ns.Short(na) < ns.Short(nb)
end

function Prep:Refresh()
	if not (self.page and ns.g) then return end
	local raid = self.raid
	local owned, index = BuildOwners(self.onlineOnly), ns.Recipes.BuildIndex()
	self.owned, self.index = owned, index
	local rows = {}
	rows[#rows + 1] = { header = (L["Likely bosses (%d)"]):format(#raid.bosses) }
	for _, b in ipairs(raid.bosses) do rows[#rows + 1] = { boss = b } end
	for _, section in ipairs({ { L["Useful consumables"], raid.consumables }, { L["Useful equipment"], raid.equipment } }) do
		rows[#rows + 1] = { header = section[1] }
		for _, e in ipairs(section[2]) do
			rows[#rows + 1] = { e = e, owners = #Owners(e, owned), crafters = #Crafters(e, index, self.onlineOnly) }
		end
	end
	for i, r in ipairs(rows) do r.idx = i end
	self.box:SetList(rows)
	self:RefreshDetail()
end

function Prep:RefreshDetail()
	local d, raid, e = self.detail, self.raid, self.selected
	local rows = {}
	if not e then
		d.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
		d.title:SetText(RaidName(raid))
		d.sub:SetText((L["%d players  ·  %s"]):format(raid.size, L[raid.biome]))
		d.head:SetScript("OnEnter", nil)
		local a
		for _, att in ipairs(ns.ATTUNEMENTS) do if att.key == raid.attune then a = att end end
		if a then
			-- Attunement status of max-level members.
			local attuned, missing, unknown = {}, {}, {}
			for _, info in ipairs(ns.rosterList) do
				if (info.level or 0) >= MaxLevel() and (not self.onlineOnly or info.online) then
					local c = ns.GetChar(info.name)
					local has = false
					for _, k in ipairs(c and c.att or {}) do if k == a.key then has = true end end
					table.insert(not c and unknown or has and attuned or missing, info.name)
				end
			end
			rows[#rows + 1] = { header = (L["%s attunement"]):format(a.short) }
			rows[#rows + 1] = { text = (L["%d attuned, %d not attuned, %d unknown (max level)"]):format(#attuned, #missing, #unknown) }
			if #missing > 0 then
				rows[#rows + 1] = { header = (L["Not attuned (%d)"]):format(#missing) }
				table.sort(missing, ByOnlineThenName)
				for _, name in ipairs(missing) do rows[#rows + 1] = { text = ns.ColoredName(name, true) } end
			end
		end
		rows[#rows + 1] = { header = L["How to use"] }
		rows[#rows + 1] = { text = L["Click a consumable or item to see who"] }
		rows[#rows + 1] = { text = L["has it and who can craft it."] }
	else
		d.icon:SetTexture(EntryIcon(e))
		d.title:SetText(EntryName(e))
		d.sub:SetText(e.note and L[e.note] or "")
		d.head:SetScript("OnEnter", function(h) ItemTooltip(h, e) end)
		local owners = Owners(e, self.owned)
		table.sort(owners, ByOnlineThenName)
		rows[#rows + 1] = { header = (L["Have it (%d)"]):format(#owners) }
		if #owners == 0 then rows[#rows + 1] = { text = GRAY_FONT_COLOR:WrapTextInColorCode(L["Nobody (that has the addon)."]) } end
		for _, o in ipairs(owners) do
			rows[#rows + 1] = { text = ns.ColoredName(o[1], true) .. (o[2] > 1 and HIGHLIGHT_FONT_COLOR:WrapTextInColorCode("  x" .. o[2]) or "") }
		end
		if e.r then
			local crafters = Crafters(e, self.index, self.onlineOnly)
			table.sort(crafters, ByOnlineThenName)
			rows[#rows + 1] = { header = (L["Can craft (%d)"]):format(#crafters) }
			if #crafters == 0 then rows[#rows + 1] = { text = GRAY_FONT_COLOR:WrapTextInColorCode(L["Nobody in the guild yet."]) } end
			for _, name in ipairs(crafters) do
				local known = {}
				for _, id in ipairs(e.r) do
					for _, n in ipairs(self.index.crafters[id] or {}) do
						if n == name then known[#known + 1] = ns.Recipes.Name(ns.Recipes.byID[id]) end
					end
				end
				local what = #e.r > 1 and GRAY_FONT_COLOR:WrapTextInColorCode("  " .. table.concat(known, ", ")) or ""
				rows[#rows + 1] = { text = ns.ColoredName(name, true) .. what }
			end
		end
		rows[#rows + 1] = { header = "" }
		rows[#rows + 1] = { text = GRAY_FONT_COLOR:WrapTextInColorCode(L["Click the entry again to go back."]) }
	end
	for i, r in ipairs(rows) do r.idx = i end
	d.box:SetList(rows)
end
