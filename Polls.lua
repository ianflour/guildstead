local _, ns = ...
local W = ns.W
local L = ns.L

-- Polls tab: raid sign-ups ("Onyxia Sunday 20:00?") and free-form guild polls
-- ("Which raid day?", roster questions). Polls and votes are ordinary synced records
-- (Comm "P" and "V"), so every member sees the same results; votes are public within
-- the guild, as for a raid sign-up. Anyone can start a poll; its creator and officers
-- can close, reopen or delete it. Ended polls disappear after 30 days.
local Polls = { filter = "open", sort = { key = "created", asc = false } }
ns.Polls = Polls
ns.Pages = ns.Pages or {}
ns.Pages.Polls = Polls

local DAY = 86400
-- Stored and synced in English (so every client agrees); shown translated.
Polls.RAID_OPTIONS = { "Coming", "Late / maybe", "Not coming" }
function Polls.RaidLabels()
	local t = {}
	for i, o in ipairs(Polls.RAID_OPTIONS) do t[i] = L[o] end
	return t
end
Polls.DURATIONS = {
	{ 1 * DAY, L["1 day"] }, { 3 * DAY, L["3 days"] }, { 7 * DAY, L["1 week"] }, { 14 * DAY, L["2 weeks"] }, { 0, L["No end date"] },
}
local MAX_OPEN_PER_MEMBER = 10

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
local counter = 0

function Polls.Create(q, opts, raid, multi, duration)
	if not ns.g then return nil, L["Not in the guild."] end
	local me, now = ns.Me(), ns.Now()
	q = strtrim(q or "")
	if q == "" then return nil, L["Enter a question."] end
	if raid then
		opts, multi = Polls.RAID_OPTIONS, false
	else
		local clean = {}
		for _, o in ipairs(opts or {}) do
			o = strtrim(o or "")
			if o ~= "" then clean[#clean + 1] = o end
		end
		opts = clean
		if #opts < 2 then return nil, L["Enter at least two options."] end
	end
	local open = 0
	for _, p in pairs(ns.g.polls) do if p.owner == me and not ns.PollEnded(p) then open = open + 1 end end
	if open >= MAX_OPEN_PER_MEMBER then return nil, L["You already have "] .. open .. L[" open polls. Close one first."] end
	counter = counter + 1
	local id = ("%s-%d-%d"):format(ns.Short(me), now, counter):sub(1, 48)
	local copy = {}
	for i, o in ipairs(opts) do copy[i] = o end
	local rec = { owner = me, q = q, opts = copy, multi = multi and true or false, raid = raid and true or false,
		ends = (duration or 0) > 0 and now + duration or 0, closed = false, del = false, created = now, u = now, by = me }
	if not ns.ApplyPoll(id, rec) then return nil, L["That poll isn't valid."] end
	ns.Comm.Publish("P", id)
	ns.Fire("DATA")
	return id
end

function Polls.CanManage(p) return p and (p.owner == ns.Me() or ns.IAmOfficer()) end

local function Update(id, change)
	local p = ns.g and ns.g.polls[id]
	if not Polls.CanManage(p) then return end
	local rec = {}
	for k, v in pairs(p) do rec[k] = v end
	change(rec)
	rec.u, rec.by = math.max(ns.Now(), p.u + 1), ns.Me()
	if ns.ApplyPoll(id, rec) then
		ns.Comm.Publish("P", id)
		ns.Fire("DATA")
	end
end

function Polls.Close(id) Update(id, function(r) r.closed = true end) end
function Polls.Reopen(id)
	Update(id, function(r)
		r.closed = false
		if r.ends > 0 and r.ends <= ns.Now() then r.ends = ns.Now() + DAY end
	end)
end
function Polls.Delete(id) Update(id, function(r) r.del = true end) end

function Polls.MyVote(id)
	return ns.g and ns.g.votes[ns.VoteKey(id, ns.Me())]
end

-- Toggles option `i` (single choice: picks it, or clears it when picked again).
function Polls.Vote(id, i, note)
	local p = ns.g and ns.g.polls[id]
	if not p or ns.PollEnded(p) then return end
	local cur = Polls.MyVote(id)
	local c = {}
	if i then
		local had = false
		for _, x in ipairs(cur and cur.c or {}) do
			if x == i then had = true elseif p.multi then c[#c + 1] = x end
		end
		if not had then c[#c + 1] = i end
		table.sort(c)
	else
		for k, x in ipairs(cur and cur.c or {}) do c[k] = x end
	end
	local key, now = ns.VoteKey(id, ns.Me()), ns.Now()
	local rec = { c = c, note = note or (cur and cur.note) or "", u = math.max(now, cur and cur.u + 1 or 0), by = ns.Me() }
	if ns.ApplyVote(key, rec) then
		ns.Comm.Publish("V", key)
		ns.Fire("DATA")
	end
end

-- Tally: counts[i], voters[i] = { names }, total voters, roles[i] = { TANK=n, ... }
function Polls.Tally(id)
	local p = ns.g.polls[id]
	local counts, voters, roles, total = {}, {}, {}, 0
	for i = 1, #p.opts do counts[i], voters[i], roles[i] = 0, {}, { TANK = 0, HEALER = 0, DAMAGER = 0, [""] = 0 } end
	local prefix = id .. "|"
	for key, v in pairs(ns.g.votes) do
		if key:sub(1, #prefix) == prefix and #v.c > 0 then
			total = total + 1
			local voter = ns.VoteOwner(key)
			local role = Polls.RoleOf(voter)
			for _, i in ipairs(v.c) do
				if counts[i] then
					counts[i] = counts[i] + 1
					voters[i][#voters[i] + 1] = { name = voter, note = v.note, role = role }
					roles[i][role] = roles[i][role] + 1
				end
			end
		end
	end
	return counts, voters, total, roles
end

-- Role from the Roster tab, else the active spec (as in Classes & Roles).
function Polls.RoleOf(name)
	local m = ns.GetMember(name)
	local role = m and m.role or ""
	if role == "" and ns.Chars and ns.Chars.SpecInfo then
		local c = ns.GetChar(name)
		local _, specRole = ns.Chars.SpecInfo(c and c.spec, c and c.spec and c.spec.a)
		role = specRole or ""
	end
	return role
end

local function Remaining(sec)
	local floor = math.floor
	if sec >= DAY then return ("%dd %dh"):format(floor(sec / DAY), floor(sec % DAY / 3600)) end
	if sec >= 3600 then return ("%dh %dm"):format(floor(sec / 3600), floor(sec % 3600 / 60)) end
	return ("%dm"):format(math.max(1, floor(sec / 60)))
end

function Polls.EndText(p)
	if p.del then return L["Deleted"] end
	if p.closed then return L["Closed"] end
	if p.ends == 0 then return L["Open"] end
	local left = p.ends - ns.Now()
	if left <= 0 then return L["Ended"] end
	return L["Ends in "] .. Remaining(left)
end

function Polls.Init()
	ns.On("NEWPOLL", function(id)
		local p = ns.g and ns.g.polls[id]
		if p and ns.db.pollNotify ~= false then
			ns.Print((L["New %s by %s: %s  (/iemon, Polls)"]):format(p.raid and L["raid sign-up"] or L["poll"], ns.Short(p.owner), p.q))
		end
	end)
end

---------------------------------------------------------------------------
-- Page
---------------------------------------------------------------------------
local COLS = {
	{ key = "q", label = L["Question"], width = 226 },
	{ key = "kind", label = L["Type"], width = 74 },
	{ key = "votes", label = L["Votes"], width = 46, justify = "CENTER" },
	{ key = "ends", label = L["Status"], width = 96 },
}

function Polls:Build(page)
	self.page = page

	local filter = W.Dropdown(page, 150)
	filter:SetPoint("TOPLEFT", 8, -30)
	filter:SetupMenu(function(_, root)
		local function Is(v) return self.filter == v end
		local function Set(v) self.filter = v; self:Refresh() end
		root:CreateRadio(L["Open polls"], Is, Set, "open")
		root:CreateRadio(L["All polls"], Is, Set, "all")
		root:CreateRadio(L["Raid sign-ups"], Is, Set, "raid")
		root:CreateRadio(L["Not voted yet"], Is, Set, "todo")
	end)

	self.newButton = W.Button(page, L["New poll"], 110)
	self.newButton:SetPoint("LEFT", filter, "RIGHT", 10, 0)
	self.newButton:SetScript("OnClick", function() self.selected = nil; self.creating = true; self:Refresh() end)

	local list = W.ColumnList(page, COLS, nil, 20, function(row, data) self:InitRow(row, data) end)
	self.box = list.box

	self.hint = W.Label(page, L["Votes are visible to the whole guild."], "GameFontDisableSmall")
	self.hint:SetPoint("BOTTOMLEFT", 10, 8)

	local d = W.DetailInset(page, list)
	self.detail = d
	d.empty = W.Label(d, L["Select a poll, or start a new one."], "GameFontDisable", "CENTER")
	d.empty:SetPoint("CENTER")
	self:BuildPoll(d)
	self:BuildForm(d)
end

function Polls:BuildPoll(d)
	local v = CreateFrame("Frame", nil, d)
	v:SetAllPoints()
	d.poll = v
	v.title = W.Label(v, "", "GameFontNormalLarge")
	v.title:SetPoint("TOPLEFT", 14, -14)
	v.title:SetPoint("RIGHT", -14, 0)
	v.title:SetWordWrap(true)
	v.sub = W.Label(v, "", "GameFontHighlightSmall")
	v.sub:SetPoint("TOPLEFT", v.title, "BOTTOMLEFT", 0, -4)

	-- Options with your vote (click to vote) and a share bar.
	v.options = W.ScrollList(v, 24, function(row, data) self:InitOptionRow(row, data) end)
	v.options:SetPoint("TOPLEFT", v.sub, "BOTTOMLEFT", -6, -8)
	v.options:SetPoint("RIGHT", -26, 0)
	v.options:SetHeight(24 * 4)

	v.noteLabel = W.Label(v, L["Note"], "GameFontHighlightSmall")
	v.noteLabel:SetPoint("TOPLEFT", v.options, "BOTTOMLEFT", 6, -10)
	v.note = W.EditBox(v, 190, 60)
	v.note:SetPoint("LEFT", v.noteLabel, "RIGHT", 10, 0)
	v.note:SetScript("OnEnterPressed", function(eb)
		eb:ClearFocus()
		if self.selected then Polls.Vote(self.selected, nil, eb:GetText()) end
	end)

	-- Who voted what.
	v.voters = W.ScrollList(v, 18, function(row, data) self:InitVoterRow(row, data) end)
	v.voters:SetPoint("TOPLEFT", v.noteLabel, "BOTTOMLEFT", -6, -12)
	v.voters:SetPoint("BOTTOMRIGHT", -26, 40)

	v.close = W.Button(v, L["Close"], 90)
	v.close:SetPoint("BOTTOMLEFT", 10, 10)
	v.close:SetScript("OnClick", function()
		local p = ns.g.polls[self.selected or ""]
		if p and p.closed then Polls.Reopen(self.selected) else Polls.Close(self.selected) end
	end)
	v.delete = W.Button(v, DELETE or "Delete", 90)
	v.delete:SetPoint("LEFT", v.close, "RIGHT", 6, 0)
	v.delete:SetScript("OnClick", function()
		Polls.Delete(self.selected)
		self.selected = nil
		self:Refresh()
	end)
end

function Polls:BuildForm(d)
	local f = CreateFrame("Frame", nil, d)
	f:SetAllPoints()
	d.form = f
	self.newRaid, self.newDuration = true, 3 * DAY

	f.title = W.Label(f, L["New poll"], "GameFontNormalLarge")
	f.title:SetPoint("TOPLEFT", 14, -14)

	local kind = W.Dropdown(f, 130)
	kind:SetPoint("TOPLEFT", 12, -42)
	kind:SetupMenu(function(_, root)
		local function Is(v) return self.newRaid == v end
		local function Set(v) self.newRaid = v; self:Refresh() end
		root:CreateRadio(L["Raid sign-up"], Is, Set, true)
		root:CreateRadio(L["Poll"], Is, Set, false)
	end)
	local duration = W.Dropdown(f, 120)
	duration:SetPoint("LEFT", kind, "RIGHT", 8, 0)
	duration:SetupMenu(function(_, root)
		local function Is(v) return self.newDuration == v end
		local function Set(v) self.newDuration = v end
		for _, dd in ipairs(Polls.DURATIONS) do root:CreateRadio(dd[2], Is, Set, dd[1]) end
	end)

	local qLabel = W.Label(f, L["Question"], "GameFontHighlightSmall")
	qLabel:SetPoint("TOPLEFT", 16, -76)
	f.q = W.EditBox(f, 262, 120)
	f.q:SetPoint("TOPLEFT", 20, -92)

	f.optLabel = W.Label(f, L["Options"], "GameFontHighlightSmall")
	f.optLabel:SetPoint("TOPLEFT", 16, -122)
	f.opts = {}
	for i = 1, 6 do
		local eb = W.EditBox(f, 262, 40)
		eb:SetPoint("TOPLEFT", 20, -138 - (i - 1) * 24)
		f.opts[i] = eb
	end
	f.raidText = W.Label(f, L["Members answer: "] .. table.concat(Polls.RaidLabels(), ", ")
		.. L[". Sign-ups are counted by role (from the Roster tab or the active spec)."], "GameFontHighlightSmall")
	f.raidText:SetPoint("TOPLEFT", 16, -126)
	f.raidText:SetPoint("RIGHT", -16, 0)
	f.raidText:SetSpacing(2)

	f.multi = W.Checkbox(f, L["Allow more than one answer"], function() end)
	f.multi:SetPoint("TOPLEFT", 14, -284)

	f.error = W.Label(f, "", "GameFontRedSmall")
	f.error:SetPoint("BOTTOMLEFT", 16, 40)
	f.error:SetPoint("RIGHT", -14, 0)

	f.create = W.Button(f, L["Start poll"], 120)
	f.create:SetPoint("BOTTOMLEFT", 10, 10)
	f.create:SetScript("OnClick", function()
		local opts = {}
		for i, eb in ipairs(f.opts) do opts[i] = eb:GetText() end
		local id, err = Polls.Create(f.q:GetText(), opts, self.newRaid, f.multi:GetChecked(), self.newDuration)
		f.error:SetText(err or "")
		if id then
			f.q:SetText("")
			for _, eb in ipairs(f.opts) do eb:SetText("") end
			self.creating, self.selected = false, id
			self:Refresh()
		end
	end)
	f.cancel = W.Button(f, CANCEL or "Cancel", 90)
	f.cancel:SetPoint("LEFT", f.create, "RIGHT", 6, 0)
	f.cancel:SetScript("OnClick", function() self.creating = false; self:Refresh() end)
end

function Polls:InitRow(row, data)
	if not row.fields then row.fields = W.RowColumns(row, COLS) end
	local f, p = row.fields, data.p
	f.q:SetText(p.q)
	f.kind:SetText(p.raid and L["Raid sign-up"] or (p.multi and L["Multi choice"] or L["Poll"]))
	f.votes:SetText(data.total)
	local status = Polls.EndText(p)
	f.ends:SetText(ns.PollEnded(p) and GRAY_FONT_COLOR:WrapTextInColorCode(status) or status)
	local dim = ns.PollEnded(p) and 0.6 or 1
	f.q:SetTextColor(dim, dim, dim)
	if data.voted == false and not ns.PollEnded(p) then f.q:SetTextColor(1, 0.82, 0) end -- not answered yet
	row.Stripe:SetShown(data.idx % 2 == 0)
	row.Selected:SetShown(self.selected == data.id)
	row:SetScript("OnClick", function()
		self.creating = false
		self.selected = self.selected ~= data.id and data.id or nil
		self:Refresh()
	end)
end

function Polls:InitOptionRow(row, data)
	if not row.check then
		row.bar = row:CreateTexture(nil, "BACKGROUND", nil, 1)
		row.bar:SetPoint("TOPLEFT", 0, -2)
		row.bar:SetPoint("BOTTOMLEFT", 0, 2)
		row.bar:SetColorTexture(1, 0.82, 0, 0.15)
		row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
		row.check:SetSize(22, 22)
		row.check:SetPoint("LEFT", 2, 0)
		row.check:EnableMouse(false) -- the whole row is the button
		row.text = W.Label(row, "", "GameFontHighlight")
		row.text:SetPoint("LEFT", row.check, "RIGHT", 4, 0)
		row.text:SetPoint("RIGHT", -70, 0)
		row.count = W.Label(row, "", "GameFontHighlight", "RIGHT")
		row.count:SetPoint("RIGHT", -6, 0)
		row.count:SetWidth(64)
	end
	row.check:SetChecked(data.mine)
	row.check:SetEnabled(not data.ended)
	row.text:SetText(data.text)
	row.count:SetText(data.count)
	row.bar:SetWidth(math.max(1, data.share * 270))
	row.Stripe:Hide()
	row.Selected:Hide()
	row:SetScript("OnClick", function()
		if data.ended then return end
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		Polls.Vote(self.selected, data.i, self.detail.poll.note:GetText())
	end)
end

function Polls:InitVoterRow(row, data)
	if not row.name then
		row:EnableMouse(false)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(14, 14)
		row.icon:SetPoint("LEFT", 6, 0)
		row.name = W.Label(row, "", "GameFontHighlightSmall")
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
		row.note = W.Label(row, "", "GameFontDisableSmall", "RIGHT")
		row.note:SetPoint("RIGHT", -6, 0)
		row.note:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
	end
	row.Selected:Hide()
	if data.header then
		row.icon:Hide()
		row.name:SetFontObject(GameFontNormal)
		row.name:SetText(data.header)
		row.note:SetText(data.extra or "")
		row.Stripe:Hide()
		return
	end
	row.name:SetFontObject(GameFontHighlightSmall)
	local atlas = ns.ROLE_ATLAS[data.role or ""]
	row.icon:SetShown(atlas ~= nil)
	if atlas then row.icon:SetAtlas(atlas) end
	row.name:SetText(ns.ColoredName(data.name, true))
	row.note:SetText(data.note or "")
	row.Stripe:SetShown(data.idx % 2 == 0)
end

local function RoleSummary(r)
	return ("%s %d  %s %d  %s %d"):format(ns.RoleIcon("TANK"), r.TANK, ns.RoleIcon("HEALER"), r.HEALER, ns.RoleIcon("DAMAGER"), r.DAMAGER)
end

function Polls:ShowPoll(id, p)
	local v = self.detail.poll
	local counts, voters, total, roles = Polls.Tally(id)
	local ended = ns.PollEnded(p)
	v.title:SetText(p.q)
	v.sub:SetText((L["%s by %s   %s   %d voted"]):format(p.raid and L["Raid sign-up"] or L["Poll"], ns.Short(p.owner), Polls.EndText(p), total))

	local mine = {}
	local my = Polls.MyVote(id)
	for _, i in ipairs(my and my.c or {}) do mine[i] = true end
	if not v.note:HasFocus() then v.note:SetText(my and my.note or "") end
	v.note:SetEditable(not ended)

	local opts, top = {}, 0
	for i = 1, #p.opts do top = math.max(top, counts[i]) end
	for i, text in ipairs(p.opts) do
		opts[i] = { i = i, text = p.raid and L[text] or text, count = counts[i], mine = mine[i] == true, ended = ended, share = top > 0 and counts[i] / top or 0 }
	end
	v.options:SetHeight(24 * math.min(#opts, 6))
	v.options:SetList(opts)

	local rows = {}
	for i, text in ipairs(p.opts) do
		if #voters[i] > 0 then
			table.sort(voters[i], function(a, b) return ns.Short(a.name) < ns.Short(b.name) end)
			rows[#rows + 1] = { header = ("%s (%d)"):format(p.raid and L[text] or text, #voters[i]), extra = p.raid and RoleSummary(roles[i]) or nil }
			for _, who in ipairs(voters[i]) do rows[#rows + 1] = who end
		end
	end
	for k, r in ipairs(rows) do r.idx = k end
	v.voters:SetList(rows)

	local manage = Polls.CanManage(p)
	v.close:SetShown(manage)
	v.delete:SetShown(manage)
	v.close:SetText(p.closed and L["Reopen"] or L["Close"])
end

function Polls:Refresh()
	if not (self.page and ns.g) then return end
	local me, rows, totals = ns.Me(), {}, {}
	for key, v in pairs(ns.g.votes) do -- one pass over all votes
		if #v.c > 0 then
			local id = key:match("^(.-)|")
			totals[id] = (totals[id] or 0) + 1
		end
	end
	for id, p in pairs(ns.g.polls) do
		if not p.del then
			local total = totals[id] or 0
			local my = ns.g.votes[ns.VoteKey(id, me)]
			local voted = my ~= nil and #my.c > 0
			local ended = ns.PollEnded(p)
			local keep = self.filter == "all" or (self.filter == "open" and not ended) or (self.filter == "raid" and p.raid)
				or (self.filter == "todo" and not ended and not voted)
			if keep then rows[#rows + 1] = { id = id, p = p, total = total, voted = voted } end
		end
	end
	table.sort(rows, function(a, b)
		local ea, eb = ns.PollEnded(a.p), ns.PollEnded(b.p)
		if ea ~= eb then return eb end
		if a.p.created ~= b.p.created then return a.p.created > b.p.created end
		return a.id < b.id
	end)
	for i, r in ipairs(rows) do r.idx = i end
	self.box:SetList(rows)

	local d = self.detail
	local p = self.selected and ns.g.polls[self.selected]
	if p and p.del then p, self.selected = nil, nil end
	d.poll:SetShown(p ~= nil and not self.creating)
	d.form:SetShown(self.creating == true)
	d.empty:SetShown(not p and not self.creating)
	if self.creating then
		local f = d.form
		f.optLabel:SetShown(not self.newRaid)
		for _, eb in ipairs(f.opts) do eb:SetShown(not self.newRaid) end
		f.raidText:SetShown(self.newRaid)
		f.multi:SetShown(not self.newRaid)
	elseif p then
		self:ShowPoll(self.selected, p)
	end
end
