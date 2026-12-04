local _, ns = ...
local L = ns.L

-- Setup check: things the addon needs before it can run without errors.
--   error:   the addon stays off (no sync, no window) and says how to fix it,
--            e.g. the embedded libraries are missing (GitHub "Source code" zip
--            instead of the CurseForge download) or the wrong game client.
--   warning: the addon runs, one part is limited (ForeverDB missing or disabled,
--            a game feature this client lacks). Can be hidden with "Don't show again".
-- Loaded right after Locale.lua and before everything else, so it needs no library.
local P = {}
ns.Prereq = P

local LIBS = { "LibStub", "CallbackHandler-1.0", "AceComm-3.0", "AceSerializer-3.0", "LibDataBroker-1.1", "LibDBIcon-1.0" }
-- Game APIs the addon can't run without (sync, timers, addon info, guild roster).
local CORE_API = { "C_AddOns", "C_ChatInfo", "C_Timer", "C_GuildInfo" }
-- Game features one part needs: { global, the part that won't work }.
local PART_API = {
	{ "C_Calendar", "Raids & Events" },
	{ "C_TradeSkillUI", "Professions" },
	{ "Settings", "the settings page in the game options" },
}

local function MissingLibs()
	local out = {}
	local stub = type(LibStub) == "table" or type(LibStub) == "function"
	for _, lib in ipairs(LIBS) do
		if lib == "LibStub" then
			if not stub then out[#out + 1] = lib end
		elseif not (stub and LibStub(lib, true)) then
			out[#out + 1] = lib
		end
	end
	return out
end

-- "missing", "disabled" or nil when ForeverDB is there and enabled.
function P.ForeverDBState()
	local A = C_AddOns
	if not (A and A.GetAddOnInfo) then return nil end
	local ok, name, _, _, loadable, reason = pcall(A.GetAddOnInfo, "ForeverDB")
	if not ok or not name or reason == "MISSING" then return "missing" end
	if A.GetAddOnEnableState then
		local okState, state = pcall(A.GetAddOnEnableState, "ForeverDB", UnitName("player"))
		if okState and state == 0 then return "disabled" end
	end
	if not loadable and reason == "DISABLED" then return "disabled" end
	return nil
end

local function EnableForeverDB()
	if InCombatLockdown() then return end
	C_AddOns.EnableAddOn("ForeverDB")
	ReloadUI()
end

-- List of { key, level = "error"|"warn", title, text, action = { label, fn } }.
function P.Check()
	local issues = {}
	local libs = MissingLibs()
	if #libs > 0 then
		issues[#issues + 1] = { key = "libs", level = "error", title = L["Files are missing"],
			text = (L["These libraries aren't installed: %s. Install the addon from CurseForge (or the CurseForge app). The 'Source code' download on GitHub doesn't include them."]):format(table.concat(libs, ", ")) }
	end
	local api = {}
	for _, g in ipairs(CORE_API) do if type(rawget(_G, g)) ~= "table" then api[#api + 1] = g end end
	local toc = select(4, GetBuildInfo())
	if #api > 0 or (type(toc) == "number" and math.floor(toc / 10000) ~= 1) then
		issues[#issues + 1] = { key = "client", level = "error", title = L["Wrong game client"],
			text = L["Iemon Crew is made for WoW Forever. This game client is missing what it needs"]
				.. (#api > 0 and (": " .. table.concat(api, ", ")) or "") .. "." }
	end
	local fdb = P.ForeverDBState()
	if fdb == "missing" then
		issues[#issues + 1] = { key = "fdb", level = "warn", title = L["ForeverDB is not installed"],
			text = L["Attunement quest chains need it. Install 'ForeverDB' from CurseForge (the CurseForge app does this automatically). Everything else works without it."] }
	elseif fdb == "disabled" then
		issues[#issues + 1] = { key = "fdb", level = "warn", title = L["ForeverDB is disabled"],
			text = L["Attunement quest chains need it. Enable it here (the UI reloads) or in the AddOns list at the character screen."],
			action = { label = L["Enable and reload"], fn = EnableForeverDB } }
	end
	for _, a in ipairs(PART_API) do
		if type(rawget(_G, a[1])) ~= "table" then
			issues[#issues + 1] = { key = "api-" .. a[1], level = "warn", title = L["Game feature missing"],
				text = (L["This client has no %s, so %s won't work."]):format(a[1], L[a[2]]) }
		end
	end
	return issues
end

-- True when the addon must stay off (checked once: libraries and client don't change).
function P.Blocked()
	if P.blocked == nil then
		P.blocked = false
		for _, i in ipairs(P.Check()) do if i.level == "error" then P.blocked = true end end
	end
	return P.blocked
end

-- Guild access as an issue for the splash (opening the window outside the guild).
function P.GuildIssue()
	if ns.access == "noguild" then
		return { key = "guild", level = "error", title = L["Not in a guild"],
			text = L["Iemon Crew is only available to members of "] .. ns.AllowedGuildNames() .. "." }
	elseif ns.access == "denied" then
		return { key = "guild", level = "error", title = L["Other guild"],
			text = L["Iemon Crew is only available to members of "] .. ns.AllowedGuildNames() .. "." }
	end
end

---------------------------------------------------------------------------
-- Splash
---------------------------------------------------------------------------
local WIDTH = 440
local function H(fs) return tonumber(fs:GetStringHeight()) or 0 end
local ICON = { error = "Interface\\RAIDFRAME\\ReadyCheck-NotReady", warn = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew" }

function P.Build()
	if P.frame then return P.frame end
	local f = CreateFrame("Frame", "IemonCrewSetupCheck", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(WIDTH, 200)
	f:SetPoint("CENTER", 0, 100)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	tinsert(UISpecialFrames, "IemonCrewSetupCheck")
	if type(f.TitleText) == "table" then f.TitleText:SetText(ns.NAME .. " - " .. L["Setup check"]) end

	f.intro = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	f.intro:SetPoint("TOPLEFT", 18, -34)
	f.intro:SetPoint("TOPRIGHT", -18, -34)
	f.intro:SetJustifyH("LEFT")
	f.rows = {}

	local function Button(text, width)
		local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		b:SetSize(width, 22)
		b:SetText(text)
		return b
	end
	f.ok = Button(OKAY or "Okay", 100)
	f.ok:SetPoint("BOTTOMRIGHT", -14, 12)
	f.ok:SetScript("OnClick", function() f:Hide() end)
	f.never = Button(L["Don't show again"], 140)
	f.never:SetPoint("RIGHT", f.ok, "LEFT", -6, 0)
	f.never:SetScript("OnClick", function()
		ns.db.prereqHidden = ns.db.prereqHidden or {}
		for _, i in ipairs(P.shown or {}) do if i.level == "warn" then ns.db.prereqHidden[i.key] = true end end
		f:Hide()
	end)
	P.frame = f
	return f
end

local function Row(f, k)
	local r = f.rows[k]
	if r then return r end
	r = CreateFrame("Frame", nil, f)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(18, 18)
	r.icon:SetPoint("TOPLEFT", 0, 0)
	r.title = r:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	r.title:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, -2)
	r.title:SetPoint("RIGHT", 0, 0)
	r.title:SetJustifyH("LEFT")
	r.text = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	r.text:SetPoint("TOPLEFT", r.title, "BOTTOMLEFT", 0, -4)
	r.text:SetPoint("RIGHT", 0, 0)
	r.text:SetJustifyH("LEFT")
	r.text:SetSpacing(2)
	r.button = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
	r.button:SetSize(150, 22)
	f.rows[k] = r
	return r
end

-- Shows the given issues (default: everything P.Check finds). Returns true if shown.
function P.Show(issues)
	issues = issues or P.Check()
	if #issues == 0 then return false end
	local f = P.Build()
	P.shown = issues
	local blocking = false
	for _, i in ipairs(issues) do if i.level == "error" then blocking = true end end
	f.intro:SetText(blocking and L["Iemon Crew can't start until this is fixed:"] or L["Iemon Crew works, but one part is limited:"])
	local y = -36 - H(f.intro) - 12
	for k, i in ipairs(issues) do
		local r = Row(f, k)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 18, y)
		r:SetWidth(WIDTH - 36)
		r.icon:SetTexture(ICON[i.level])
		r.title:SetText(i.level == "error" and RED_FONT_COLOR:WrapTextInColorCode(i.title) or i.title)
		r.text:SetText(i.text)
		local h = 2 + H(r.title) + 4 + H(r.text)
		r.button:SetShown(i.action ~= nil)
		if i.action then
			r.button:SetText(i.action.label)
			r.button:SetScript("OnClick", i.action.fn)
			r.button:ClearAllPoints()
			r.button:SetPoint("TOPLEFT", r.text, "BOTTOMLEFT", 0, -6)
			h = h + 28
		end
		r:SetHeight(h)
		r:Show()
		y = y - h - 14
	end
	for k = #issues + 1, #f.rows do f.rows[k]:Hide() end
	f.never:SetShown(not blocking)
	f:SetHeight(-y + 44)
	f:Show()
	return true
end

function P.Visible() return P.frame ~= nil and P.frame:IsShown() end

-- At login: errors every time; warnings until "Don't show again". Returns true when
-- something will be shown (the key binding prompt then waits for another login).
function P.CheckAtLogin()
	local hidden = ns.db and ns.db.prereqHidden or {}
	local issues = {}
	for _, i in ipairs(P.Check()) do
		if i.level == "error" or not hidden[i.key] then issues[#issues + 1] = i end
	end
	if #issues == 0 then return false end
	C_Timer.After(5, function()
		if InCombatLockdown() then
			local w = CreateFrame("Frame")
			w:RegisterEvent("PLAYER_REGEN_ENABLED")
			w:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); P.Show(issues) end)
			return
		end
		P.Show(issues)
	end)
	return true
end
