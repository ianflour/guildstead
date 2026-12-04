local _, ns = ...
local L = ns.L

-- Gambling game rules only (no WoW API, so the tests run them directly).
-- Modelled on the rules MoneyFight uses for death rolls, plus the classic
-- CrossGambling "cross roll".
--
-- Death Roll (2+ players): players roll in seat order. The first rolls 1-start, each
-- next player rolls 1-(previous roll). Rolling a 1 knocks you out; the next player
-- starts again from the start number. The last player left wins the wager from
-- every player who was knocked out. With two players it is the classic death roll.
--
-- Cross Roll (2+ players): everyone rolls 1-max once. The lowest roller pays the
-- highest roller the difference in gold. Players tied for highest (or lowest) roll
-- again among themselves to decide who wins (or pays); the amount stays the first
-- round's difference. If everyone rolled the same, everyone rolls again.
local R = {}
ns.GambleRules = R

R.DEATH, R.CROSS = "D", "X"
R.MAX_ROLL = 1000000      -- highest value /roll accepts
R.MAX_WAGER = 1000000     -- gold
R.MAX_PLAYERS = 20
R.MAX_LOG = 40
R.DEFAULT_START = 100

local NAMES = { D = L["Death Roll"], X = L["Cross Roll"] }
function R.ModeName(mode) return NAMES[mode] or "?" end

local function Whole(n)
	n = tonumber(n)
	if n and n == math.floor(n) then return n end
end

-- Returns wager, start on success, or nil, reason. Death roll: start defaults to the
-- wager (never below 100). Cross roll: the wager IS the roll maximum (the most anyone
-- can lose), so start = wager.
function R.Validate(mode, wager, start)
	if not NAMES[mode] then return nil, L["Unknown game."] end
	wager = Whole(wager)
	if not wager or wager < 1 or wager > R.MAX_WAGER then
		return nil, L["The stake must be a whole number of gold, 1 to "] .. R.MAX_WAGER .. "."
	end
	if mode == R.CROSS then
		if wager < 2 then return nil, L["A cross roll needs a maximum of at least 2 gold."] end
		return wager, wager
	end
	if start == nil or start == "" or start == 0 then
		start = math.min(math.max(wager, R.DEFAULT_START), R.MAX_ROLL)
	end
	start = Whole(start)
	if not start or start < 2 or start > R.MAX_ROLL then
		return nil, L["The start roll must be a whole number, 2 to "] .. R.MAX_ROLL .. "."
	end
	return wager, start
end

function R.New(id, mode, wager, start, host)
	return {
		id = id, mode = mode, wager = wager, start = start, host = host,
		players = { host }, state = "open", max = start,
		alive = {}, rolled = {}, pool = {}, out = {}, log = {}, round = 1, rolls = 0,
	}
end

function R.Seat(g, name)
	for i, p in ipairs(g.players) do if p == name then return i end end
end

function R.Join(g, name)
	if g.state ~= "open" or R.Seat(g, name) or #g.players >= R.MAX_PLAYERS then return false end
	g.players[#g.players + 1] = name
	return true
end

function R.Leave(g, name)
	local seat = R.Seat(g, name)
	if g.state ~= "open" or not seat or name == g.host then return false end
	table.remove(g.players, seat)
	return true
end

local function SetPool(g, names)
	g.pool, g.rolled = {}, {}
	for _, n in ipairs(names) do g.pool[n] = true end
end

function R.Start(g)
	if g.state ~= "open" or #g.players < 2 then return false end
	g.state = "active"
	if g.mode == R.DEATH then
		for _, p in ipairs(g.players) do g.alive[p] = true end
		g.left, g.max, g.turn = #g.players, g.start, g.players[1]
	else
		g.max, g.phase = g.start, "all"
		SetPool(g, g.players)
	end
	return true
end

-- The range `name` may roll right now (1-max), or nil.
function R.CanRoll(g, name)
	if g.state ~= "active" then return nil end
	if g.mode == R.DEATH then return g.turn == name and g.max or nil end
	return g.pool[name] and g.rolled[name] == nil and g.max or nil
end

local function NextAlive(g, seat)
	local n = #g.players
	for step = 1, n do
		local p = g.players[(seat + step - 1) % n + 1]
		if g.alive[p] then return p end
	end
end

local function Log(g, name, roll, hi, seen)
	g.rolls = g.rolls + 1
	g.log[#g.log + 1] = { name, roll, hi, seen and true or false }
	while #g.log > R.MAX_LOG do table.remove(g.log, 1) end
end

-- Players in the current cross-roll pool who rolled the highest / lowest.
local function Extremes(g)
	local hi, lo, highs, lows
	for _, p in ipairs(g.players) do
		local r = g.pool[p] and g.rolled[p]
		if r then
			if not hi or r > hi then hi, highs = r, { p } elseif r == hi then highs[#highs + 1] = p end
			if not lo or r < lo then lo, lows = r, { p } elseif r == lo then lows[#lows + 1] = p end
		end
	end
	return hi, lo, highs, lows
end

local function Finish(g)
	g.state, g.turn, g.pool = "done", nil, {}
	return "done"
end

-- Applies one /roll result. Returns nil (not in this game / not active), "notturn",
-- "already", "range", "next", "out" (death: knocked out, game goes on), "tie"
-- (cross: a tie, the tied players roll again) or "done".
function R.ApplyRoll(g, name, roll, lo, hi, seen)
	if g.state ~= "active" or not R.Seat(g, name) then return nil end
	if g.mode == R.DEATH then
		if g.turn ~= name then return "notturn" end
		if lo ~= 1 or hi ~= g.max then return "range" end
		Log(g, name, roll, hi, seen)
		local seat = R.Seat(g, name)
		if roll <= 1 then
			g.alive[name] = false
			g.out[#g.out + 1] = name
			g.left = g.left - 1
			if g.left <= 1 then
				g.winner = NextAlive(g, seat)
				return Finish(g)
			end
			g.max = g.start
			g.turn = NextAlive(g, seat)
			return "out"
		end
		g.max = roll
		g.turn = NextAlive(g, seat)
		return "next"
	end

	-- Cross roll
	if not g.pool[name] then return "notturn" end
	if g.rolled[name] ~= nil then return "already" end
	if lo ~= 1 or hi ~= g.max then return "range" end
	Log(g, name, roll, hi, seen)
	g.rolled[name] = roll
	for p in pairs(g.pool) do if g.rolled[p] == nil then return "next" end end

	local top, bottom, highs, lows = Extremes(g)
	if g.phase == "all" then
		if top == bottom then -- everyone rolled the same: again
			g.round = g.round + 1
			SetPool(g, g.players)
			return "tie"
		end
		g.amount = top - bottom
		g.highs, g.lows = highs, lows
	elseif g.phase == "high" then
		g.highs = highs
	else
		g.lows = lows
	end
	-- Settle the winner first, then the loser; ties roll again among themselves.
	if #g.highs > 1 then
		g.phase = "high"; g.round = g.round + 1; SetPool(g, g.highs)
		return "tie"
	end
	if #g.lows > 1 then
		g.phase = "low"; g.round = g.round + 1; SetPool(g, g.lows)
		return "tie"
	end
	g.winner, g.loser = g.highs[1], g.lows[1]
	return Finish(g)
end

function R.Cancel(g)
	if g.state == "open" or g.state == "active" then
		g.state, g.turn, g.pool = "cancelled", nil, {}
		return true
	end
end

-- What the finished game settles: { { from, to, gold }, ... }
function R.Debts(g)
	local out = {}
	if g.state ~= "done" or not g.winner then return out end
	if g.mode == R.DEATH then
		for _, p in ipairs(g.out) do out[#out + 1] = { p, g.winner, g.wager } end
	elseif g.loser and (g.amount or 0) > 0 then
		out[1] = { g.loser, g.winner, g.amount }
	end
	return out
end

-- One line saying where the game stands.
function R.Status(g, short)
	short = short or function(n) return n end
	if g.state == "open" then
		return (L["Waiting for players (%d joined)"]):format(#g.players)
	elseif g.state == "cancelled" then
		return L["Cancelled"]
	elseif g.state == "done" then
		local d = R.Debts(g)
		if g.mode == R.CROSS and d[1] then
			return (L["%s wins: %s pays %dg"]):format(short(g.winner), short(g.loser), g.amount)
		end
		return (L["%s wins %dg"]):format(short(g.winner or "?"), #d * g.wager)
	elseif g.mode == R.DEATH then
		return (L["%s rolls 1-%d"]):format(short(g.turn or "?"), g.max)
	end
	local waiting = 0
	for p in pairs(g.pool) do if g.rolled[p] == nil then waiting = waiting + 1 end end
	local what = g.phase == "high" and L["Tie for the win"] or g.phase == "low" and L["Tie for last"] or L["Everyone"]
	return (L["%s: roll 1-%d (%d to go)"]):format(what, g.max, waiting)
end

---------------------------------------------------------------------------
-- Wire form: the host sends the whole game; receivers keep only well-formed fields.
---------------------------------------------------------------------------
local STATES = { open = true, active = true, done = true, cancelled = true }
local PHASES = { all = true, high = true, low = true }

local function Str(v, max) return type(v) == "string" and v ~= "" and v:sub(1, max) or nil end
local function Num(v, lo, hi)
	v = Whole(v)
	if v and v >= lo and v <= hi then return v end
end

-- `isName(name)` says whether a name may play (a guild member).
function R.Clean(t, isName)
	if type(t) ~= "table" then return end
	local g = {
		id = Str(t.id, 48), mode = NAMES[t.mode] and t.mode, host = Str(t.host, 64),
		state = STATES[t.state] and t.state, wager = Num(t.wager, 1, R.MAX_WAGER), start = Num(t.start, 2, R.MAX_ROLL),
		max = Num(t.max, 1, R.MAX_ROLL), round = Num(t.round, 1, 10000) or 1, rolls = Num(t.rolls, 0, 100000) or 0,
		phase = PHASES[t.phase] and t.phase or nil, amount = Num(t.amount, 0, R.MAX_ROLL),
		players = {}, alive = {}, rolled = {}, pool = {}, out = {}, log = {}, highs = {}, lows = {},
		chat = t.chat == true,
	}
	if not (g.id and g.mode and g.host and g.state and g.wager and g.start and g.max) or not isName(g.host) then return end
	local seated = {}
	for _, p in ipairs(type(t.players) == "table" and t.players or {}) do
		p = Str(p, 64)
		if p and not seated[p] and isName(p) and #g.players < R.MAX_PLAYERS then seated[p] = true; g.players[#g.players + 1] = p end
	end
	if g.players[1] ~= g.host then return end
	local function Seated(v) v = Str(v, 64); return v and seated[v] and v or nil end
	for _, key in ipairs({ "alive", "pool" }) do
		for p, v in pairs(type(t[key]) == "table" and t[key] or {}) do
			if Seated(p) then g[key][p] = v == true end
		end
	end
	for p, v in pairs(type(t.rolled) == "table" and t.rolled or {}) do
		if Seated(p) and Num(v, 1, R.MAX_ROLL) then g.rolled[p] = v end
	end
	for _, key in ipairs({ "out", "highs", "lows" }) do
		for _, p in ipairs(type(t[key]) == "table" and t[key] or {}) do
			if Seated(p) then g[key][#g[key] + 1] = p end
		end
	end
	for _, e in ipairs(type(t.log) == "table" and t.log or {}) do
		if type(e) == "table" and Seated(e[1]) and Num(e[2], 1, R.MAX_ROLL) and Num(e[3], 1, R.MAX_ROLL) and #g.log < R.MAX_LOG then
			g.log[#g.log + 1] = { e[1], e[2], e[3], e[4] == true }
		end
	end
	g.turn, g.winner, g.loser = Seated(t.turn), Seated(t.winner), Seated(t.loser)
	g.left = 0
	for _, p in ipairs(g.players) do if g.alive[p] then g.left = g.left + 1 end end
	return g
end
