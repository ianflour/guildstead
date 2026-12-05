local _, ns = ...
local L = ns.L

-- Tic-tac-toe for waiting time (flights, dungeon and raid breaks): a small window you
-- can keep open anywhere. Play a guild member who runs the addon, or the computer.
--
-- Multiplayer runs over the guild addon channel (Comm record "T"; everyone ignores
-- games that aren't theirs):
--   T I id to          invite `to` (the inviter plays X and starts)
--   T A id             accept     T D id why    decline ("busy" or "no")
--   T M id n cell      move number n (1-9) in cell 1-9
--   T Q id             quit / give up
-- Both clients check every move (right player, right number, empty cell) and work out
-- the result themselves. During combat or an encounter's messaging lockdown, moves
-- arrive as soon as it ends (as all addon messages do).
local TTT = {}
ns.TTT = TTT

local INVITE_TTL = 60 -- seconds an invite stays open
local LINES = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 }, { 1, 4, 7 }, { 2, 5, 8 }, { 3, 6, 9 }, { 1, 5, 9 }, { 3, 5, 7 } }
local COMPUTER = "*computer*"
local counter = 0

-- game = { id, opp, mark ("X"|"O"), board = {9}, n = moves made, state, result, line }
-- state: "inviting" (waiting for them), "invited" (they asked me), "active", "done"
TTT.game = nil

local function Short(name) return name == COMPUTER and L["Computer"] or ns.Short(name) end

-- "X", "O", "draw" or nil, and the winning line.
function TTT.Winner(board)
	for _, l in ipairs(LINES) do
		local a = board[l[1]]
		if a and a == board[l[2]] and a == board[l[3]] then return a, l end
	end
	for i = 1, 9 do if not board[i] then return nil end end
	return "draw"
end

-- Whose turn: X moves on even move counts.
function TTT.Turn(g) return g.n % 2 == 0 and "X" or "O" end

local function Send(rec)
	if ns.Comm and ns.Comm.Send then ns.Comm.Send("GUILD", rec) end
end

local function Stats(opp)
	ns.db.tttStats = ns.db.tttStats or {}
	ns.db.tttStats[opp] = ns.db.tttStats[opp] or { w = 0, l = 0, d = 0 }
	return ns.db.tttStats[opp]
end

local function Finish(g, result, line)
	g.state, g.result, g.line = "done", result, line
	local s = Stats(g.opp)
	if result == "draw" then s.d = s.d + 1
	elseif result == g.mark then s.w = s.w + 1
	else s.l = s.l + 1 end
	if result == g.mark and SOUNDKIT and SOUNDKIT.UI_GARRISON_MISSION_COMPLETE_ENCOUNTER_CHANCE then
		PlaySound(SOUNDKIT.UI_GARRISON_MISSION_COMPLETE_ENCOUNTER_CHANCE)
	end
end

-- Applies a move by `mark` in `cell`. Returns true if it was legal.
local function Apply(g, mark, cell)
	if g.state ~= "active" or TTT.Turn(g) ~= mark or type(cell) ~= "number" or cell < 1 or cell > 9
		or cell ~= math.floor(cell) or g.board[cell] then
		return false
	end
	g.board[cell] = mark
	g.n = g.n + 1
	local w, line = TTT.Winner(g.board)
	if w then Finish(g, w, line) end
	return true
end

local function Other(mark) return mark == "X" and "O" or "X" end

---------------------------------------------------------------------------
-- The computer: win, block, centre, corner, side (with a little randomness so
-- it can be beaten now and then).
---------------------------------------------------------------------------
function TTT.ComputerMove(board, mark)
	local function Find(m)
		for _, l in ipairs(LINES) do
			local count, empty = 0, nil
			for _, c in ipairs(l) do
				if board[c] == m then count = count + 1 elseif not board[c] then empty = c end
			end
			if count == 2 and empty then return empty end
		end
	end
	local cell = Find(mark) or Find(Other(mark))
	if cell then return cell end
	if not board[5] and math.random(10) > 2 then return 5 end
	local free = {}
	for _, c in ipairs({ 1, 3, 7, 9 }) do if not board[c] then free[#free + 1] = c end end
	if #free == 0 or math.random(10) <= 2 then
		for c = 1, 9 do if not board[c] then free[#free + 1] = c end end
	end
	return free[math.random(#free)]
end

local function ComputerTurn(g)
	if g.opp ~= COMPUTER or g.state ~= "active" or TTT.Turn(g) == g.mark then return end
	C_Timer.After(0.6, function()
		if TTT.game == g and g.state == "active" and TTT.Turn(g) ~= g.mark then
			Apply(g, Other(g.mark), TTT.ComputerMove(g.board, Other(g.mark)))
			TTT.Refresh()
		end
	end)
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------
local function NewGame(opp, mark, state, id)
	if not id then
		counter = counter + 1
		id = ("%s-%d-%d"):format(ns.Short(ns.Me()), ns.Now(), counter)
	end
	TTT.game = { id = id, opp = opp, mark = mark, board = {}, n = 0, state = state, t = GetTime() }
	return TTT.game
end

function TTT.Busy()
	local g = TTT.game
	return g ~= nil and (g.state == "active" or g.state == "inviting") and g.opp ~= COMPUTER
end

function TTT.PlayComputer()
	TTT.Quit()
	-- Alternate who starts against the computer.
	TTT.computerStarts = not TTT.computerStarts
	local g = NewGame(COMPUTER, TTT.computerStarts and "O" or "X", "active")
	ComputerTurn(g)
	TTT.Refresh()
end

function TTT.Invite(name)
	if not name or name == ns.Me() then return end
	TTT.Quit()
	local g = NewGame(name, "X", "inviting")
	Send({ "T", "I", g.id, name })
	TTT.Refresh()
	C_Timer.After(INVITE_TTL, function()
		if TTT.game == g and g.state == "inviting" then
			g.state, g.result = "done", "expired"
			TTT.Refresh()
		end
	end)
end

function TTT.Accept()
	local g = TTT.game
	if not (g and g.state == "invited") then return end
	g.state = "active"
	Send({ "T", "A", g.id })
	TTT.Refresh()
end

function TTT.Decline()
	local g = TTT.game
	if not (g and g.state == "invited") then return end
	Send({ "T", "D", g.id, "no" })
	TTT.game = nil
	TTT.Refresh()
end

function TTT.Quit()
	local g = TTT.game
	if not g then return end
	if g.opp ~= COMPUTER and (g.state == "active" or g.state == "inviting") then
		Send({ "T", "Q", g.id })
		if g.state == "active" then Finish(g, Other(g.mark)) end -- giving up counts as a loss
	elseif g.state == "invited" then
		Send({ "T", "D", g.id, "no" })
	end
	TTT.game = nil
end

function TTT.Click(cell)
	local g = TTT.game
	if not g or g.state ~= "active" or TTT.Turn(g) ~= g.mark then return end
	local n = g.n + 1
	if not Apply(g, g.mark, cell) then return end
	if g.opp == COMPUTER then ComputerTurn(g) else Send({ "T", "M", g.id, n, cell }) end
	TTT.Refresh()
end

---------------------------------------------------------------------------
-- Messages from guild members (Comm checked the sender is one)
---------------------------------------------------------------------------
function TTT.OnMessage(sender, r)
	local sub, id, me = r[2], r[3], ns.Me()
	if type(id) ~= "string" or #id > 64 then return end
	local g = TTT.game
	if sub == "I" then
		if r[4] ~= me then return end
		if TTT.Busy() or (g and g.state == "invited") then
			Send({ "T", "D", id, "busy" })
			return
		end
		NewGame(sender, "O", "invited", id)
		if SOUNDKIT and SOUNDKIT.READY_CHECK then PlaySound(SOUNDKIT.READY_CHECK) end
		ns.Print((L["%s challenges you to tic-tac-toe. /guildstead ttt to answer."]):format(ns.Short(sender)))
		if not InCombatLockdown() then TTT.Show() end
		local invited = TTT.game
		C_Timer.After(INVITE_TTL, function()
			if TTT.game == invited and invited.state == "invited" then TTT.game = nil; TTT.Refresh() end
		end)
		TTT.Refresh()
		return
	end
	if not (g and g.id == id and g.opp == sender) then return end
	if sub == "A" and g.state == "inviting" then
		g.state = "active"
		if SOUNDKIT and SOUNDKIT.READY_CHECK then PlaySound(SOUNDKIT.READY_CHECK) end
	elseif sub == "D" and g.state == "inviting" then
		g.state, g.result = "done", r[4] == "busy" and "busy" or "declined"
	elseif sub == "M" then
		local n, cell = r[4], r[5]
		if type(n) == "number" and n == g.n + 1 then Apply(g, Other(g.mark), cell) end
	elseif sub == "Q" then
		if g.state == "active" then Finish(g, g.mark); g.result = "quit" .. g.mark
		elseif g.state == "invited" then TTT.game = nil end
	end
	TTT.Refresh()
end

-- The opponent went offline mid-game: the game ends without a result.
function TTT.CheckOpponent()
	local g = TTT.game
	if g and g.opp ~= COMPUTER and (g.state == "active" or g.state == "inviting") then
		local info = ns.roster[g.opp]
		if info and not info.online then
			g.state, g.result = "done", "left"
			TTT.Refresh()
		end
	end
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local CELL = 56
local COLOR = { X = "|cff66ccff", O = "|cffffb000" }

local function Opponents()
	local list = {}
	for _, name in ipairs(ns.Comm.OnlinePeerNames and ns.Comm.OnlinePeerNames() or {}) do list[#list + 1] = name end
	table.sort(list, function(a, b) return ns.Short(a) < ns.Short(b) end)
	return list
end

function TTT.Build()
	if TTT.frame then return TTT.frame end
	local W = ns.W
	local f = CreateFrame("Frame", "GuildsteadTicTacToe", UIParent, "BasicFrameTemplateWithInset")
	f:SetSize(CELL * 3 + 48, CELL * 3 + 150)
	f:SetPoint("CENTER", 300, 0)
	f:SetFrameStrata("MEDIUM")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()
	ns.SpecialFrame("GuildsteadTicTacToe") -- Escape closes it, like other windows
	if type(f.TitleText) == "table" then f.TitleText:SetText(L["Tic-tac-toe"]) end

	f.status = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	f.status:SetPoint("TOPLEFT", 14, -32)
	f.status:SetPoint("TOPRIGHT", -14, -32)
	f.status:SetHeight(28)
	f.status:SetJustifyH("CENTER")

	f.cells = {}
	for i = 1, 9 do
		local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		b:SetSize(CELL - 4, CELL - 4)
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		b:SetPoint("TOPLEFT", 24 + col * CELL, -64 - row * CELL)
		local fs = b:GetFontString()
		if fs then fs:SetFontObject(GameFontNormalHuge) end
		b:SetScript("OnClick", function() TTT.Click(i) end)
		f.cells[i] = b
	end

	local top = -64 - 3 * CELL - 6
	f.record = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	f.record:SetPoint("TOP", 0, top)

	f.vsComputer = W.Button(f, L["Computer"], 80)
	f.vsComputer:SetPoint("BOTTOMLEFT", 14, 40)
	f.vsComputer:SetScript("OnClick", function() TTT.PlayComputer() end)
	f.vsGuild = W.Dropdown(f, 104)
	f.vsGuild:SetPoint("LEFT", f.vsComputer, "RIGHT", 6, 0)
	f.vsGuild:SetDefaultText(L["Challenge..."])
	f.vsGuild:SetupMenu(function(_, root)
		local list = Opponents()
		if #list == 0 then
			root:CreateTitle(L["Nobody online with the addon"])
			return
		end
		for _, name in ipairs(list) do
			root:CreateButton(ns.ColoredName(name), function() TTT.Invite(name) end)
		end
	end)

	f.accept = W.Button(f, ACCEPT or "Accept", 90)
	f.accept:SetPoint("BOTTOMLEFT", 14, 12)
	f.accept:SetScript("OnClick", function() TTT.Accept() end)
	f.decline = W.Button(f, DECLINE or "Decline", 90)
	f.decline:SetPoint("LEFT", f.accept, "RIGHT", 6, 0)
	f.decline:SetScript("OnClick", function() TTT.Decline() end)
	f.quit = W.Button(f, L["Give up"], 90)
	f.quit:SetPoint("BOTTOMLEFT", 14, 12)
	f.quit:SetScript("OnClick", function() TTT.Quit(); TTT.Refresh() end)
	f.again = W.Button(f, L["Play again"], 90)
	f.again:SetPoint("BOTTOMLEFT", 14, 12)
	f.again:SetScript("OnClick", function()
		local g = TTT.game
		if not g then return end
		if g.opp == COMPUTER then TTT.PlayComputer() else TTT.Invite(g.opp) end
	end)
	TTT.frame = f
	return f
end

local function StatusText(g)
	if not g then return L["Play the computer or challenge a guild member."] end
	local opp = Short(g.opp)
	if g.state == "inviting" then return (L["Waiting for %s to accept..."]):format(opp) end
	if g.state == "invited" then return (L["%s challenges you."]):format(opp) end
	if g.state == "active" then
		local mine = TTT.Turn(g) == g.mark
		return mine and (L["Your turn (%s)"]):format(COLOR[g.mark] .. g.mark .. "|r")
			or (L["%s's turn"]):format(opp)
	end
	local r = g.result
	if r == "draw" then return L["Draw."] end
	if r == "expired" then return (L["%s didn't answer."]):format(opp) end
	if r == "declined" then return (L["%s declined."]):format(opp) end
	if r == "busy" then return (L["%s is already playing."]):format(opp) end
	if r == "left" then return (L["%s went offline."]):format(opp) end
	if r == "quit" .. g.mark then return GREEN_FONT_COLOR:WrapTextInColorCode((L["%s gave up. You win!"]):format(opp)) end
	if r == g.mark then return GREEN_FONT_COLOR:WrapTextInColorCode(L["You win!"]) end
	return RED_FONT_COLOR:WrapTextInColorCode((L["%s wins."]):format(opp))
end

function TTT.Refresh()
	local f = TTT.frame
	if not (f and f:IsShown()) then return end
	local g = TTT.game
	f.status:SetText(StatusText(g))
	local myTurn = g and g.state == "active" and TTT.Turn(g) == g.mark
	local win = {}
	for _, c in ipairs(g and g.line or {}) do win[c] = true end
	for i, b in ipairs(f.cells) do
		local m = g and g.board[i]
		b:SetText(m and ((win[i] and "|cff40ff40" or COLOR[m]) .. m .. "|r") or "")
		b:SetEnabled(myTurn and not m or false)
	end
	if g then
		local s = Stats(g.opp)
		f.record:SetText((L["vs %s: %d won, %d lost, %d drawn"]):format(Short(g.opp), s.w, s.l, s.d))
	else
		f.record:SetText("")
	end
	local state = g and g.state
	-- Starting another game would end this one: only offered when nothing is running.
	local free = not (state == "active" or state == "inviting" or state == "invited")
	f.vsComputer:SetShown(free or (g and g.opp == COMPUTER))
	f.vsGuild:SetShown(free or (g and g.opp == COMPUTER))
	f.accept:SetShown(state == "invited")
	f.decline:SetShown(state == "invited")
	f.quit:SetShown(state == "active" or state == "inviting")
	f.quit:SetText(state == "inviting" and (CANCEL or "Cancel") or L["Give up"])
	f.again:SetShown(state == "done" and g.result ~= "left")
end

function TTT.Show()
	local f = TTT.Build()
	f:Show()
	TTT.Refresh()
end

function TTT.Toggle()
	local f = TTT.Build()
	if f:IsShown() then f:Hide() else TTT.Show() end
end

-- A one-time hint per session when a flight starts.
function TTT.Init()
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_CONTROL_LOST")
	f:SetScript("OnEvent", function()
		C_Timer.After(1, function()
			if TTT.hinted or ns.db.tttFlightHint == false or not (UnitOnTaxi and UnitOnTaxi("player")) then return end
			TTT.hinted = true
			ns.Print(L["Long flight? /guildstead ttt, /guildstead ships or /guildstead rps for a quick game."])
		end)
	end)
	ns.On("DATA", TTT.CheckOpponent) -- roster changes (someone went offline)
end
