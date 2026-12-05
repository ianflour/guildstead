local _, ns = ...
local W = ns.W
local L = ns.L

-- Main window, laid out like the stock Guild & Communities window: the guild's tabard
-- as the portrait, the guild on a green button in the left panel, and icon tabs down
-- the right edge. It is a stock ButtonFrameTemplate managed by the default UI panel
-- system (opens on the left, pushes/is pushed by other panels, closes with Escape).
-- Everything here uses art that the WoW Forever client's own guild window uses; every
-- atlas/API that might be missing falls back to plain stock art.
local UI = {}
ns.UI = UI

local SIDEBAR = 170 -- left guild panel, as wide as the Communities list
local PAGE_WIDTH = 786
local PORTRAIT = "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend"
local BLUEMENU = "Interface\\Common\\bluemenu-main"
local GUILDFRAME = "Interface\\GuildFrame\\GuildFrame"

local TABS = {
	{ label = L["Roster"], page = "Roster", icon = "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend" },
	{ label = L["Characters"], page = "Chars", icon = "Interface\\Icons\\INV_Helmet_03" },
	{ label = L["Professions"], page = "Profs", icon = "Interface\\Icons\\Trade_BlackSmithing" },
	{ label = L["Raid Prep"], page = "Prep", icon = "Interface\\Icons\\INV_Potion_62" },
	{ label = L["Classes & Roles"], page = "Comp", icon = "Interface\\Icons\\INV_Misc_GroupNeedMore" },
	{ label = L["Raids & Events"], page = "Events", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01" },
	{ label = L["Polls"], page = "Polls", icon = "Interface\\Icons\\INV_Misc_Note_01" },
	{ label = L["Games"], page = "Gamble", icon = "Interface\\Icons\\INV_Misc_Dice_01" },
}
UI.TABS = TABS

-- SetAtlas when the client has the atlas, otherwise a stock texture region.
local function Art(tex, atlas, file, l, r, t, b)
	if atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
		tex:SetAtlas(atlas)
		return true
	end
	tex:SetTexture(file)
	if l then tex:SetTexCoord(l, r, t, b) end
	return false
end

-- Paints the guild's tabard on emblem/background/border textures, the way the guild
-- window does. Returns false when the client or the guild has no tabard to show.
local function PaintTabard(emblem, background, border)
	if type(SetLargeGuildTabardTextures) ~= "function" or not IsInGuild() then return false end
	local info
	if C_GuildInfo and C_GuildInfo.GetGuildTabardInfo then
		local ok, i = pcall(C_GuildInfo.GetGuildTabardInfo, "player")
		if ok and type(i) == "table" then info = i end
	end
	if C_GuildInfo and C_GuildInfo.GetGuildTabardInfo and not (info and info.emblemFileID) then return false end
	return pcall(SetLargeGuildTabardTextures, "player", emblem, background, border, info) and true or false
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
function UI:Build()
	if self.frame then return end
	local f = CreateFrame("Frame", "GuildsteadFrame", UIParent, "ButtonFrameTemplate")
	f:SetSize(SIDEBAR + PAGE_WIDTH, 524)
	f:Hide()
	-- Above HUD addons (quest trackers etc.); menus, popups and tooltips still draw on top.
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetTitle(ns.NAME)
	if f.SetPortraitToAsset then f:SetPortraitToAsset(PORTRAIT) end
	if f.Inset then f.Inset:Hide() end -- each tab brings its own insets
	-- A free window: drag it anywhere (title bar or any empty spot); the position is saved.
	-- Escape closes it like other windows (a loading screen does not). /guildstead reset puts it back on the left.
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(w)
		w:StopMovingOrSizing()
		w:SetUserPlaced(false) -- the addon saves the spot itself (ns.db.framePos)
		self:SavePosition()
	end)
	ns.SpecialFrame("GuildsteadFrame")
	self.frame = f
	self:RestorePosition()

	f:HookScript("OnShow", function()
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
		if IsInGuild() then C_GuildInfo.GuildRoster() end
		self:UpdateGuild()
		self:Refresh()
	end)
	f:HookScript("OnHide", function() PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE) end)

	self:BuildPortrait(f)
	self:BuildSidebar(f)

	-- Pages fill the area right of the guild panel.
	local content = CreateFrame("Frame", nil, f)
	content:SetPoint("TOPLEFT", SIDEBAR, 0)
	content:SetPoint("BOTTOMRIGHT")
	self.content = content

	self.noGuild = W.Label(content, ERR_GUILD_PLAYER_NOT_IN_GUILD or "You are not in a guild.", "GameFontDisableLarge", "CENTER")
	self.noGuild:SetPoint("CENTER")

	self.pages, self.tabs = {}, {}
	for i, def in ipairs(TABS) do
		local page = CreateFrame("Frame", nil, content)
		page:SetAllPoints()
		page:Hide()
		ns.Pages[def.page]:Build(page)
		self.pages[i] = page

		local tab = CreateFrame("CheckButton", "GuildsteadFrameTab" .. i, f, "GuildsteadSideTabTemplate")
		tab:SetID(i)
		tab.Icon:SetTexture(def.icon)
		if i == 1 then
			tab:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, -36)
		else
			tab:SetPoint("TOPLEFT", self.tabs[i - 1], "BOTTOMLEFT", 0, -20)
		end
		tab:SetScript("OnClick", function(t)
			PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
			self:SelectTab(t:GetID())
		end)
		tab:SetScript("OnEnter", function(t)
			GameTooltip:SetOwner(t, "ANCHOR_RIGHT")
			GameTooltip:SetText(def.label, 1, 1, 1)
			GameTooltip:Show()
		end)
		tab:SetScript("OnLeave", GameTooltip_Hide)
		self.tabs[i] = tab
	end
	self:SelectTab(1)

	ns.On("DATA", function() self:MarkDirty() end)
	ns.On("NAMES", function() self:MarkDirty() end) -- item/quest names the game just loaded
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_GUILD_UPDATE")
	ev:RegisterEvent("GUILD_ROSTER_UPDATE")
	ev:SetScript("OnEvent", function() if f:IsShown() then self:UpdateGuild() end end)
end

-- Portrait: the guild's tabard, like the guild window (stock icon until/unless it has one).
function UI:BuildPortrait(f)
	local o = CreateFrame("Frame", nil, f)
	o:SetAllPoints()
	o:SetFrameLevel(f:GetFrameLevel() + 300)
	o.background = o:CreateTexture(nil, "BACKGROUND", nil, 1)
	o.background:SetSize(60, 60)
	o.background:SetPoint("TOPLEFT", -5, 8)
	o.emblem = o:CreateTexture(nil, "BACKGROUND", nil, 2)
	o.emblem:SetSize(56, 64)
	o.emblem:SetPoint("CENTER", o, "TOPLEFT", 25, -23)
	o.border = o:CreateTexture(nil, "BACKGROUND", nil, 3)
	o.border:SetSize(60, 59)
	o.border:SetPoint("TOPLEFT", -5, 7)
	o:Hide()
	self.portrait = o
end

-- Left panel: the guild on the green "selected guild" button of the Communities list.
function UI:BuildSidebar(f)
	local side = CreateFrame("Frame", nil, f)
	side:SetPoint("TOPLEFT", -1, -23)
	side:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", SIDEBAR, 29)
	self.side = side

	local bg = side:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(BLUEMENU)
	bg:SetTexCoord(0.00390625, 0.82421875, 0.18554688, 0.58984375)
	bg:SetPoint("TOPLEFT", 2, 0)
	bg:SetPoint("BOTTOMRIGHT", -2, 0)
	local top = side:CreateTexture(nil, "BORDER")
	top:SetTexture(BLUEMENU)
	top:SetTexCoord(0.00390625, 0.72656250, 0.12988281, 0.18359375)
	top:SetSize(155, 55)
	top:SetPoint("TOPLEFT", 14, -6)
	local bottom = side:CreateTexture(nil, "BORDER")
	bottom:SetTexture(BLUEMENU)
	bottom:SetTexCoord(0.26171875, 0.98437500, 0.06542969, 0.11914063)
	bottom:SetSize(155, 55)
	bottom:SetPoint("BOTTOMLEFT", 14, 1)

	-- Guild button (selected, like your guild in the Communities list). Click: Roster.
	local e = CreateFrame("Button", nil, side)
	e:SetHeight(68)
	e:SetPoint("TOPLEFT", 0, -40)
	e:SetPoint("TOPRIGHT", 0, -40)
	e.Background = e:CreateTexture(nil, "BACKGROUND")
	e.Background:SetPoint("LEFT"); e.Background:SetPoint("RIGHT"); e.Background:SetHeight(80)
	Art(e.Background, "communities-nav-button-green-normal", BLUEMENU, 0.00390625, 0.87890625, 0.75195313, 0.83007813)
	e.Selection = e:CreateTexture(nil, "BACKGROUND", nil, 1)
	e.Selection:SetPoint("LEFT"); e.Selection:SetPoint("RIGHT"); e.Selection:SetHeight(80)
	Art(e.Selection, "communities-nav-button-green-pressed", BLUEMENU, 0.00390625, 0.87890625, 0.59179688, 0.66992188)
	e.TabardBackground = e:CreateTexture(nil, "BACKGROUND", nil, 2)
	e.TabardBackground:SetSize(52, 51)
	e.TabardBackground:SetPoint("TOPLEFT", 6, -11)
	e.TabardEmblem = e:CreateTexture(nil, "BORDER", nil, 1)
	e.TabardEmblem:SetSize(36, 42)
	e.TabardEmblem:SetPoint("CENTER", e, "TOPLEFT", 32, -31)
	e.TabardBorder = e:CreateTexture(nil, "OVERLAY")
	e.TabardBorder:SetSize(52, 51)
	e.TabardBorder:SetPoint("TOPLEFT", 6, -11)
	e.Icon = e:CreateTexture(nil, "ARTWORK")
	e.Icon:SetSize(38, 38)
	e.Icon:SetPoint("TOPLEFT", 11, -15)
	e.Icon:SetTexture(PORTRAIT)
	e.Name = W.Label(e, "", "GameFontNormal")
	e.Name:SetPoint("LEFT", e.Icon, "RIGHT", 11, 0)
	e.Name:SetPoint("RIGHT", -24, 0)
	e.Name:SetPoint("TOP", 0, -6)
	e.Name:SetPoint("BOTTOM", 0, 6)
	e.Name:SetTextColor(GREEN_FONT_COLOR:GetRGB())
	local hl = e:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("LEFT"); hl:SetPoint("RIGHT"); hl:SetHeight(80)
	hl:SetTexture(BLUEMENU)
	hl:SetTexCoord(0.00390625, 0.87890625, 0.75195313, 0.83007813)
	hl:SetBlendMode("ADD")
	hl:SetAlpha(0.8)
	e:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
		self:SelectTab(1)
	end)
	self.guildButton = e

	-- A few facts under the guild button.
	self.sideInfo = W.Label(side, "", "GameFontHighlightSmall")
	self.sideInfo:SetPoint("TOPLEFT", e, "BOTTOMLEFT", 16, -12)
	self.sideInfo:SetPoint("RIGHT", -12, 0)
	self.sideInfo:SetSpacing(4)

	-- Stock inset border over it all, its own background hidden (as in the guild window).
	local inset = W.Inset(side)
	inset:SetPoint("TOPLEFT", 3, 1)
	inset:SetPoint("BOTTOMRIGHT", 0, -3)
	inset:SetFrameLevel(side:GetFrameLevel() + 20)
	if inset.Bg then inset.Bg:Hide() end
end

-- Guild name, tabard and the facts in the left panel.
function UI:UpdateGuild()
	if not self.frame then return end
	local e, o = self.guildButton, self.portrait
	e.Name:SetText(GetGuildInfo("player") or ns.NAME)

	Art(e.TabardBackground, "communities-guildbanner-background", GUILDFRAME, 0.63183594, 0.69238281, 0.61914063, 0.74023438)
	Art(e.TabardBorder, "communities-guildbanner-border", GUILDFRAME, 0.63183594, 0.69238281, 0.74414063, 0.86523438)
	local listTabard = PaintTabard(e.TabardEmblem, e.TabardBackground, e.TabardBorder)
	e.TabardBackground:SetShown(listTabard); e.TabardEmblem:SetShown(listTabard); e.TabardBorder:SetShown(listTabard)
	e.Icon:SetShown(not listTabard)

	o.background:SetTexture(GUILDFRAME)
	o.background:SetTexCoord(0.63183594, 0.69238281, 0.61914063, 0.74023438)
	o.border:SetTexture(GUILDFRAME)
	o.border:SetTexCoord(0.63183594, 0.69238281, 0.74414063, 0.86523438)
	local portraitTabard = PaintTabard(o.emblem, o.background, o.border)
	o:SetShown(portraitTabard)
	local stock = self.frame.GetPortrait and self.frame:GetPortrait()
	if stock then stock:SetShown(not portraitTabard) end

	local lines = {}
	if ns.g then
		local online, total = 0, 0
		for _, info in ipairs(ns.rosterList or {}) do
			total = total + 1
			if info.online then online = online + 1 end
		end
		lines[#lines + 1] = (L["Online: |cffffffff%d|r / %d"]):format(online, total)
		lines[#lines + 1] = (L["With %s: |cffffffff%d|r"]):format(ns.NAME, ns.Comm.OnlinePeers() + 1)
		local _, rank = GetGuildInfo("player")
		if (ns.Demo and ns.Demo.active) then rank = ns.Demo.RANK end
		if rank then lines[#lines + 1] = (L["Rank: |cffffffff%s|r"]):format(rank) end
	end
	self.sideInfo:SetText(NORMAL_FONT_COLOR:WrapTextInColorCode(table.concat(lines, "\n")))
end

---------------------------------------------------------------------------
-- Snapshots for logo images, drawn with the game's own art in the middle of the screen
-- and taken twice, on black and on white; tools/logo_images.ps1 turns the pair into
-- transparent PNGs. Sizes are in physical pixels so the script knows where to look.
--   /guildstead tabard          the guild tabard: round portrait left, list banner right
--   /guildstead logo [icon]     the addon logo: medallion left, medallion with the name right
--                               (icon: a file name from Interface\Icons, e.g. inv_banner_03)
---------------------------------------------------------------------------
UI.SNAPSHOT_PANEL = 540 -- each half is 540x540 screen pixels, together 1080x540, centred
local PORTRAIT_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

function UI:Snapshot(kind, icon)
	if InCombatLockdown() or (kind == "tabard" and not IsInGuild()) then
		ns.Print(kind == "tabard" and L["Only out of combat, in the guild."] or "Only out of combat.")
		return
	end
	local f = self.snapshot
	if not f then
		-- On WorldFrame, so it stays visible while the interface (UIParent) is hidden
		-- for the shot: nothing else (unit frames, bars, chat) can be in the way.
		f = CreateFrame("Frame", nil, WorldFrame)
		f:SetFrameStrata("TOOLTIP")
		f:SetFrameLevel(9000)
		f:SetToplevel(true)
		-- Instructions, below the captured area (the script only reads the middle).
		f.hint = WorldFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
		f.hint:SetPoint("BOTTOM", WorldFrame, "BOTTOM", 0, 60)
		f.hint:Hide()
		-- Escape cancels; every other key (Print Screen!) goes on to the game.
		f:EnableKeyboard(true)
		f:SetScript("OnKeyDown", function(_, key)
			if key == "ESCAPE" then
				f:SetPropagateKeyboardInput(false)
				self:SnapshotStop()
				ns.Print("Snapshot cancelled.")
			else
				f:SetPropagateKeyboardInput(true)
			end
		end)
		f:RegisterEvent("PLAYER_REGEN_DISABLED")
		f.bg = f:CreateTexture(nil, "BACKGROUND")
		f.bg:SetAllPoints()
		local function Tex(layer, sub) return f:CreateTexture(nil, layer, nil, sub) end
		-- Left: the portrait (guild window layout, scaled 8x).
		f.pBg, f.pEmblem, f.pBorder = Tex("ARTWORK", 1), Tex("ARTWORK", 2), Tex("ARTWORK", 3)
		-- Right: the Communities list banner (scaled 9x).
		f.bBg, f.bEmblem, f.bBorder = Tex("ARTWORK", 1), Tex("ARTWORK", 2), Tex("ARTWORK", 3)
		f.tabardParts = { f.pBg, f.pEmblem, f.pBorder, f.bBg, f.bEmblem, f.bBorder }
		-- Logo: the guild-window portrait ring around an icon, left alone and right with the
		-- name in the quest-title font (Morpheus) and a line in the UI font (Friz Quadrata).
		f.lBg, f.lIcon, f.lBorder = Tex("ARTWORK", 1), Tex("ARTWORK", 2), Tex("ARTWORK", 3)
		f.rBg, f.rIcon, f.rBorder = Tex("ARTWORK", 1), Tex("ARTWORK", 2), Tex("ARTWORK", 3)
		f.title = f:CreateFontString(nil, "OVERLAY")
		f.sub = f:CreateFontString(nil, "OVERLAY")
		f.logoParts = { f.lBg, f.lIcon, f.lBorder, f.rBg, f.rIcon, f.rBorder, f.title, f.sub }
		f:RegisterEvent("SCREENSHOT_SUCCEEDED")
		f:RegisterEvent("SCREENSHOT_FAILED")
		f:SetScript("OnEvent", function(_, event)
			if not f.step then return end
			if event == "PLAYER_REGEN_DISABLED" then -- combat: give the interface back at once
				self:SnapshotStop()
				ns.Print("Snapshot cancelled: you entered combat.")
				return
			end
			if event == "SCREENSHOT_FAILED" then
				self:SnapshotHint("The screenshot failed. Press Print Screen to try again, Escape to cancel.")
				return
			end
			if f.step == "black" then
				f.step = "white"
				f.bg:SetColorTexture(1, 1, 1, 1)
				self:SnapshotHint("Taking the screenshot on white...  (Escape cancels)")
				self:SnapshotShoot()
				return
			end
			self:SnapshotStop()
			ns.Print(("Done: two screenshots in _forever_\\Screenshots. Now run tools\\logo_images.ps1 -Kind %s to make the image files."):format(f.kind))
		end)
		self.snapshot = f
	end
	if f.step then -- the command again: stop
		self:SnapshotStop()
		ns.Print("Snapshot stopped.")
		return
	end
	f.kind = kind
	for _, t in ipairs(f.tabardParts) do t:SetShown(kind == "tabard") end
	for _, t in ipairs(f.logoParts) do t:SetShown(kind == "logo") end

	-- UI units for a given number of physical pixels at this frame's scale.
	local _, physH = GetPhysicalScreenSize()
	local unit = 768 / (physH * f:GetEffectiveScale())
	local function Px(n) return n * unit end
	local P = UI.SNAPSHOT_PANEL
	f:SetSize(Px(2 * P), Px(P))
	f:ClearAllPoints()
	f:SetPoint("CENTER", WorldFrame, "CENTER")

	if kind == "logo" then
		if not self:LayoutLogo(f, Px, P, icon) then return end
	else
		f.pBg:SetTexture(GUILDFRAME); f.pBg:SetTexCoord(0.63183594, 0.69238281, 0.61914063, 0.74023438)
		f.pBorder:SetTexture(GUILDFRAME); f.pBorder:SetTexCoord(0.63183594, 0.69238281, 0.74414063, 0.86523438)
		f.pBg:SetSize(Px(480), Px(480)); f.pBg:ClearAllPoints(); f.pBg:SetPoint("CENTER", f, "LEFT", Px(P / 2), 0)
		f.pBorder:SetSize(Px(480), Px(472)); f.pBorder:ClearAllPoints(); f.pBorder:SetPoint("TOP", f.pBg, "TOP", 0, -Px(8))
		f.pEmblem:SetSize(Px(448), Px(512)); f.pEmblem:ClearAllPoints(); f.pEmblem:SetPoint("CENTER", f.pBg, "CENTER", 0, -Px(8))

		Art(f.bBg, "communities-guildbanner-background", GUILDFRAME, 0.63183594, 0.69238281, 0.61914063, 0.74023438)
		Art(f.bBorder, "communities-guildbanner-border", GUILDFRAME, 0.63183594, 0.69238281, 0.74414063, 0.86523438)
		f.bBg:SetSize(Px(468), Px(459)); f.bBg:ClearAllPoints(); f.bBg:SetPoint("CENTER", f, "RIGHT", -Px(P / 2), 0)
		f.bBorder:SetSize(Px(468), Px(459)); f.bBorder:ClearAllPoints(); f.bBorder:SetPoint("CENTER", f.bBg)
		f.bEmblem:SetSize(Px(324), Px(378)); f.bEmblem:ClearAllPoints(); f.bEmblem:SetPoint("CENTER", f.bBg, "CENTER", 0, Px(49))

		if not (PaintTabard(f.pEmblem, f.pBg, f.pBorder) and PaintTabard(f.bEmblem, f.bBg, f.bBorder)) then
			ns.Print("The game didn't give a tabard for your guild.")
			return
		end
	end
	f.bg:SetColorTexture(0, 0, 0, 1)
	f:Show()
	-- Lossless PNG, so the two shots can be compared exactly. Some clients don't let
	-- addons change these settings; JPG at top quality works too, just a little less clean.
	f.cvars = {}
	for cvar, value in pairs({ screenshotFormat = "png", screenshotQuality = "10" }) do
		local ok, old = pcall(GetCVar, cvar)
		if ok and old and pcall(SetCVar, cvar, value) then f.cvars[cvar] = old end
	end
	f.step = "black"
	-- Hide the whole interface (like Alt+Z) so nothing covers the tabard.
	if UIParent:IsShown() and pcall(UIParent.Hide, UIParent) then f.hidUI = true end
	self:SnapshotHint("Taking the screenshot on black...  (Escape cancels)")
	self:SnapshotShoot()
	-- Never leave the interface hidden for long, whatever happens.
	f.run = (f.run or 0) + 1
	local run = f.run
	C_Timer.After(60, function()
		if f.step and f.run == run then
			self:SnapshotStop()
			ns.Print("Snapshot timed out.")
		end
	end)
end

-- One medallion: the guild window's round portrait (background and ring) around an icon.
local function Medallion(bg, iconTex, ring, size, icon)
	bg:SetTexture(GUILDFRAME); bg:SetTexCoord(0.63183594, 0.69238281, 0.61914063, 0.74023438)
	bg:SetVertexColor(0.16, 0.13, 0.10)
	ring:SetTexture(GUILDFRAME); ring:SetTexCoord(0.63183594, 0.69238281, 0.74414063, 0.86523438)
	ring:SetVertexColor(1, 1, 1)
	bg:SetSize(size, size)
	ring:SetSize(size, size * 59 / 60); ring:ClearAllPoints(); ring:SetPoint("TOP", bg, "TOP", 0, -size / 60)
	iconTex:SetTexture(icon)
	iconTex:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- trim the icon's own border
	if iconTex.SetMask then iconTex:SetMask(PORTRAIT_MASK) end
	iconTex:SetSize(size * 0.84, size * 0.84); iconTex:ClearAllPoints(); iconTex:SetPoint("CENTER", bg, "CENTER", 0, -size / 120)
end

function UI:LayoutLogo(f, Px, P, icon)
	local file = icon and ("Interface\\Icons\\" .. icon) or PORTRAIT
	if icon and not (C_Texture and C_Texture.GetFileIDFromPath and C_Texture.GetFileIDFromPath(file)) then
		ns.Print(("No icon called %s in the game."):format(icon))
		return false
	end
	-- Left: the medallion alone (square logo, e.g. for CurseForge).
	Medallion(f.lBg, f.lIcon, f.lBorder, Px(480), file)
	f.lBg:ClearAllPoints(); f.lBg:SetPoint("CENTER", f, "LEFT", Px(P / 2), 0)
	-- Right: a smaller medallion with the name under it.
	Medallion(f.rBg, f.rIcon, f.rBorder, Px(300), file)
	f.rBg:ClearAllPoints(); f.rBg:SetPoint("CENTER", f, "RIGHT", -Px(P / 2), Px(95))
	local titleFont = (QuestTitleFont and QuestTitleFont:GetFont()) or "Fonts\\MORPHEUS.TTF"
	local uiFont = (GameFontNormal and GameFontNormal:GetFont()) or "Fonts\\FRIZQT__.TTF"
	f.title:SetFont(titleFont, Px(84), "")
	f.title:SetTextColor(1, 0.82, 0)
	f.title:SetShadowColor(0, 0, 0, 1)
	f.title:SetShadowOffset(Px(3), -Px(3))
	f.title:SetText(ns.NAME)
	f.title:ClearAllPoints(); f.title:SetPoint("TOP", f.rBg, "BOTTOM", 0, -Px(14))
	f.sub:SetFont(uiFont, Px(28), "")
	f.sub:SetTextColor(0.9, 0.86, 0.75)
	f.sub:SetShadowColor(0, 0, 0, 1)
	f.sub:SetShadowOffset(Px(2), -Px(2))
	f.sub:SetText(L["Your guild's home"])
	f.sub:ClearAllPoints(); f.sub:SetPoint("TOP", f.title, "BOTTOM", 0, -Px(6))
	return true
end

-- Text under the tabard while the interface (and so the chat window) is hidden.
function UI:SnapshotHint(text)
	local f = self.snapshot
	f.hint:SetText(text)
	f.hint:SetShown(text ~= nil)
end

-- Takes the screenshot for the current step. If the client doesn't let addons take
-- screenshots, asks for the Print Screen key instead.
function UI:SnapshotShoot()
	local f, step = self.snapshot, self.snapshot.step
	f.shots = (f.shots or 0) + 1
	local shot = f.shots
	C_Timer.After(0.5, function()
		if f.step ~= step or f.shots ~= shot then return end
		pcall(Screenshot)
		C_Timer.After(2, function()
			if f.step == step and f.shots == shot then
				self:SnapshotHint(("Press |cffffffffPrint Screen|r now (%s on %s).  Escape cancels."):format(f.kind, step))
			end
		end)
	end)
end

function UI:SnapshotStop()
	local f = self.snapshot
	f.step, f.shots = nil, (f.shots or 0) + 1
	f:Hide()
	self:SnapshotHint(nil)
	if f.hidUI then
		f.hidUI = nil
		pcall(UIParent.Show, UIParent)
	end
	for cvar, old in pairs(f.cvars or {}) do pcall(SetCVar, cvar, old) end
	f.cvars = nil
end

---------------------------------------------------------------------------
-- Tabs and refresh
---------------------------------------------------------------------------
function UI:SelectTab(id)
	self.tab = id
	for i, tab in ipairs(self.tabs) do tab:SetChecked(i == id) end
	self.frame:SetTitle(("%s - %s"):format(ns.NAME, TABS[id].label))
	self:Refresh()
end

-- Coalesce bursts of sync updates into one redraw.
function UI:MarkDirty()
	if self.dirty or not (self.frame and self.frame:IsShown()) then return end
	self.dirty = true
	C_Timer.After(0.2, function()
		self.dirty = false
		if self.frame:IsShown() then self:Refresh() end
	end)
end

-- Where the window opens: the saved spot, or the left side like the game's own panels.

function UI:SavePosition()
	local f = self.frame
	if not (f and ns.db) then return end
	local point, _, relPoint, x, y = f:GetPoint(1)
	if point then ns.db.framePos = { point, relPoint, math.floor(x + 0.5), math.floor(y + 0.5) } end
end

function UI:RestorePosition()
	local f = self.frame
	if not f then return end
	---@type FramePoint, FramePoint, number, number
	local point, rel, x, y = "TOPLEFT", "TOPLEFT", 16, -116
	local p = ns.db and ns.db.framePos
	if type(p) == "table" and type(p[1]) == "string" and type(p[2]) == "string"
		and type(p[3]) == "number" and type(p[4]) == "number" then
		point, rel, x, y = p[1], p[2], p[3], p[4]
	end
	f:ClearAllPoints()
	f:SetPoint(point, UIParent, rel, x, y)
end

function UI:ResetPosition()
	if ns.db then ns.db.framePos = nil end
	self:RestorePosition()
end

function UI:Refresh()
	if not self.frame then return end
	if ns.access == "noguild" and self.frame:IsShown() then
		self.frame:Hide()
		return
	end
	local inGuild = ns.g ~= nil
	self.noGuild:SetShown(not inGuild)
	for i, page in ipairs(self.pages) do page:SetShown(inGuild and i == self.tab) end
	for _, tab in ipairs(self.tabs) do tab:SetShown(inGuild) end
	if inGuild then ns.Pages[TABS[self.tab].page]:Refresh() end
end

function UI:Toggle()
	if not ns.db then return end
	if ns.Prereq.Blocked() then ns.Prereq.Show(); return end
	local guild = ns.Prereq.GuildIssue()
	if guild then ns.Prereq.Show({ guild }); return end
	self:Build()
	-- A plain window (not the game's panel manager): it opens where it was left and
	-- works the same in combat.
	self.frame:SetShown(not self.frame:IsShown())
end
