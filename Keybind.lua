local _, ns = ...
local L = ns.L

-- Key binding for opening the window (Bindings.xml: GUILDSTEAD_TOGGLE, listed under
-- Esc > Options > Key Bindings > AddOns too).
--
-- At login/reload, when no key is bound, a small dialog offers to bind one: press
-- "Set key", then the key (Shift/Ctrl/Alt combinations work). "Don't ask again" turns the
-- question off; the setting "Ask for a key at login" turns it back on, and the settings
-- page can set or clear the key at any time.
local KB = {}
ns.Keybind = KB
KB.COMMAND = "GUILDSTEAD_TOGGLE"

local MODIFIER_ONLY = {
	LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
	LMETA = true, RMETA = true, UNKNOWN = true,
}

-- The bound key ("CTRL-I"), or nil.
function KB.Key()
	local key = GetBindingKey and GetBindingKey(KB.COMMAND)
	if type(key) == "string" and key ~= "" then return key end
end

-- The key as the game writes it for the player ("Ctrl-I"), or nil.
function KB.KeyText(key)
	key = key or KB.Key()
	if not key then return nil end
	local text = GetBindingText and GetBindingText(key, "KEY_")
	return (type(text) == "string" and text ~= "") and text or key
end

-- Whether the login check should ask.
function KB.ShouldAsk()
	return ns.db and ns.db.keybindAsk ~= false and KB.Key() == nil
end

-- "ALT-CTRL-SHIFT-K", the order the game uses.
function KB.Chord(key)
	local prefix = ""
	if IsAltKeyDown and IsAltKeyDown() then prefix = prefix .. "ALT-" end
	if IsControlKeyDown and IsControlKeyDown() then prefix = prefix .. "CTRL-" end
	if IsShiftKeyDown and IsShiftKeyDown() then prefix = prefix .. "SHIFT-" end
	return prefix .. key
end

local function Save()
	if SaveBindings and GetCurrentBindingSet then SaveBindings(GetCurrentBindingSet()) end
end

-- Binds key to the window (replacing this addon's old key). Returns true, or nil and why.
function KB.Bind(key)
	if InCombatLockdown() then return nil, L["Key bindings can't be changed in combat."] end
	for _, old in ipairs({ GetBindingKey(KB.COMMAND) }) do SetBinding(old) end
	if not SetBinding(key, KB.COMMAND) then return nil, L["The game refused that key."] end
	Save()
	ns.Fire("KEYBIND")
	return true
end

function KB.Clear()
	if InCombatLockdown() then return nil, L["Key bindings can't be changed in combat."] end
	for _, old in ipairs({ GetBindingKey(KB.COMMAND) }) do SetBinding(old) end
	Save()
	ns.Fire("KEYBIND")
	return true
end

-- What a key does now, as the game names the action ("" when free).
local function ActionName(key)
	local action = GetBindingAction and GetBindingAction(key) or ""
	if action == "" or action == KB.COMMAND then return nil end
	local name = _G["BINDING_NAME_" .. action]
	return (type(name) == "string" and name ~= "") and name or action
end

---------------------------------------------------------------------------
-- Dialog
---------------------------------------------------------------------------
function KB:Build()
	if self.frame then return self.frame end
	local f = CreateFrame("Frame", "GuildsteadKeybindDialog", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(380, 170)
	f:SetPoint("CENTER", 0, 120)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	ns.SpecialFrame("GuildsteadKeybindDialog") -- Escape closes it (when not capturing)
	if type(f.TitleText) == "table" then f.TitleText:SetText(ns.NAME .. " - " .. (KEY_BINDING or "Key Binding")) end

	f.text = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	f.text:SetPoint("TOPLEFT", 18, -36)
	f.text:SetPoint("TOPRIGHT", -18, -36)
	f.text:SetJustifyH("LEFT")
	f.text:SetSpacing(2)

	f.status = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	f.status:SetPoint("TOPLEFT", f.text, "BOTTOMLEFT", 0, -10)
	f.status:SetPoint("RIGHT", -18, 0)
	f.status:SetJustifyH("LEFT")

	local function Button(text, width)
		local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		b:SetSize(width, 22)
		b:SetText(text)
		return b
	end
	f.set = Button(L["Set key"], 110)
	f.set:SetPoint("BOTTOMLEFT", 14, 12)
	f.set:SetScript("OnClick", function() KB:Capture(true) end)
	f.later = Button(L["Not now"], 110)
	f.later:SetPoint("LEFT", f.set, "RIGHT", 6, 0)
	f.later:SetScript("OnClick", function() f:Hide() end)
	f.never = Button(L["Don't ask again"], 120)
	f.never:SetPoint("LEFT", f.later, "RIGHT", 6, 0)
	f.never:SetScript("OnClick", function()
		ns.db.keybindAsk = false
		ns.Print(L["You won't be asked again. Settings: /guildstead options."])
		f:Hide()
	end)
	f.clear = Button(L["Remove key"], 120)
	f.clear:SetPoint("LEFT", f.later, "RIGHT", 6, 0)
	f.clear:SetScript("OnClick", function()
		local ok, err = KB.Clear()
		if not ok then f.status:SetText(RED_FONT_COLOR:WrapTextInColorCode(err)) return end
		KB:Update()
	end)

	f:SetScript("OnKeyDown", function(_, key) KB:OnKey(key) end)
	f:SetScript("OnHide", function() KB:Capture(false) end)
	f:RegisterEvent("PLAYER_REGEN_DISABLED")
	f:SetScript("OnEvent", function() f:Hide() end) -- combat: get out of the way
	self.frame = f
	return f
end

function KB:Update()
	local f = self.frame
	local key = KB.KeyText()
	if self.capturing then
		f.text:SetText(L["Press the key (or key combination with Shift, Ctrl or Alt) that should open Guildstead. Escape cancels."])
		f.set:SetText(CANCEL or "Cancel")
	elseif key then
		f.text:SetText((L["Guildstead opens with %s."]):format(NORMAL_FONT_COLOR:WrapTextInColorCode(key))
			.. " " .. L["Set another key or remove it here."])
		f.set:SetText(L["Set key"])
	else
		f.text:SetText(L["No key opens Guildstead yet. Set one now? It can be changed later in the settings (/guildstead options) or under Key Bindings."])
		f.set:SetText(L["Set key"])
	end
	-- From the login check: "Don't ask again"; from the settings: "Remove key".
	f.never:SetShown(self.fromLogin and not key)
	f.clear:SetShown(not self.fromLogin and key ~= nil)
end

function KB:Capture(on)
	local f = self.frame
	if not f then return end
	if on and self.capturing then on = false end -- the button doubles as Cancel
	self.capturing = on and true or false
	self.pending = nil
	f:EnableKeyboard(self.capturing)
	if f.SetPropagateKeyboardInput then f:SetPropagateKeyboardInput(not self.capturing) end
	if not self.capturing then f.status:SetText("") end
	if f:IsShown() then self:Update() end
end

function KB:OnKey(key)
	if not self.capturing then return end
	if key == "ESCAPE" then self:Capture(false) return end
	if MODIFIER_ONLY[key] then return end
	local chord = KB.Chord(key)
	local f = self.frame
	-- Taken by another action: say so; the same key again replaces it.
	local other = ActionName(chord)
	if other and self.pending ~= chord then
		self.pending = chord
		f.status:SetText((L["%s is used for '%s'. Press it again to use it for Guildstead anyway, or press another key."])
			:format(KB.KeyText(chord), other))
		return
	end
	local ok, err = KB.Bind(chord)
	self:Capture(false)
	if not ok then
		f.status:SetText(RED_FONT_COLOR:WrapTextInColorCode(err))
		return
	end
	ns.Print((L["Guildstead opens with %s."]):format(KB.KeyText(chord)))
	if self.fromLogin then f:Hide() else self:Update() end
end

-- fromLogin: the reminder (offers "Don't ask again"); otherwise opened from the settings.
function KB:Show(fromLogin)
	if InCombatLockdown() then ns.Print(L["Key bindings can't be changed in combat."]) return end
	local f = self:Build()
	self.fromLogin = fromLogin and true or false
	self:Capture(false)
	self:Update()
	f:Show()
	f:Raise()
end

-- Login/reload: ask once, a little after the loading screen, never in combat.
function KB.CheckAtLogin()
	C_Timer.After(12, function()
		if not (ns.access == "ok" and KB.ShouldAsk()) then return end
		if InCombatLockdown() then
			local w = CreateFrame("Frame")
			w:RegisterEvent("PLAYER_REGEN_ENABLED")
			w:SetScript("OnEvent", function(self)
				self:UnregisterAllEvents()
				if KB.ShouldAsk() then KB:Show(true) end
			end)
			return
		end
		KB:Show(true)
	end)
end
