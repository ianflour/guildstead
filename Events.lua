local _, ns = ...
local W = ns.W
local L = ns.L

-- Raids & Events tab. Everything comes from the Blizzard calendar and the client's raid
-- lockout info; nothing is stored or synced by the addon. Data is re-read every time
-- the tab is opened, and calendar events are only listened to while the tab is visible.
local Events = {}
ns.Pages = ns.Pages or {}
ns.Pages.Events = Events

local DAYS_AHEAD = 35
local SHOWN_TYPES = {
	GUILD_EVENT = L["Guild Event"],
	GUILD_ANNOUNCEMENT = L["Guild Announcement"],
	PLAYER = L["Event"],
	COMMUNITY_EVENT = L["Community Event"],
	RAID_RESET = L["Raid Reset"],
	RAID_LOCKOUT = L["Your Lockout Ends"],
}

-- Enum.CalendarStatus: Invited 0, Available 1, Declined 2, Confirmed 3, Out 4,
-- Standby 5, Signedup 6, NotSignedup 7, Tentative 8.
local STATUS = {
	[0] = { CALENDAR_STATUS_INVITED or "Invited", "NORMAL" },
	[1] = { CALENDAR_STATUS_ACCEPTED or "Accepted", "GREEN" },
	[2] = { CALENDAR_STATUS_DECLINED or "Declined", "RED" },
	[3] = { CALENDAR_STATUS_CONFIRMED or "Confirmed", "GREEN" },
	[4] = { CALENDAR_STATUS_OUT or "Out", "RED" },
	[5] = { CALENDAR_STATUS_STANDBY or "Standby", "NORMAL" },
	[6] = { CALENDAR_STATUS_SIGNEDUP or "Signed Up", "GREEN" },
	[7] = { CALENDAR_STATUS_NOT_SIGNEDUP or "Not Signed Up", "GRAY" },
	[8] = { CALENDAR_STATUS_TENTATIVE or "Tentative", "NORMAL" },
}
local STATUS_RANK = { [3] = 1, [1] = 2, [6] = 2, [8] = 3, [5] = 4, [0] = 5, [7] = 6, [4] = 7, [2] = 8 }

local function StatusText(st)
	local s = st and STATUS[st]
	if not s then return "" end
	local color = _G[s[2] .. "_FONT_COLOR"]
	return color and color:WrapTextInColorCode(s[1]) or s[1]
end

-- Inside instances/encounters/PvP the calendar answers with secret values (Forever's
-- SecretInChatMessagingLockdown); those can't be read by addons and are skipped.
-- Values the game may keep secret (instances, encounters): read only if accessible.
-- canaccessvalue is the current check; older clients only have issecretvalue (or neither).
local canaccessvalue = canaccessvalue or function(v) return not (issecretvalue and issecretvalue(v)) end
local Readable = canaccessvalue

local function Locked()
	return C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() or false
end

local function BlizzardCalendarOpen()
	return CalendarFrame ~= nil and CalendarFrame:IsShown()
end

-- CalendarTime (server time) -> epoch, for sorting and formatting.
local function Epoch(t)
	return time({ year = t.year, month = t.month, day = t.monthDay, hour = t.hour or 0, min = t.minute or 0, sec = 0 })
end

local function When(epoch, withTime)
	return date(withTime == false and "%a %d %b" or "%a %d %b, %H:%M", epoch)
end

local function Countdown(seconds)
	seconds = math.max(0, seconds or 0)
	local d, h, m = math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600), math.floor(seconds % 3600 / 60)
	if d > 0 then return ("%dd %dh"):format(d, h) end
	if h > 0 then return ("%dh %dm"):format(h, m) end
	return ("%dm"):format(m)
end

---------------------------------------------------------------------------
-- Reading the calendar
---------------------------------------------------------------------------
local function ReadCalendar()
	if (ns.Demo and ns.Demo.active) then return ns.Demo.Calendar() end
	local list, seen = {}, {}
	if not (C_Calendar and C_DateAndTime) or Locked() then return list end
	local today = C_DateAndTime.GetCurrentCalendarTime()
	if not (today and Readable(today)) then return list end
	local startEpoch = Epoch({ year = today.year, month = today.month, monthDay = today.monthDay })
	local endEpoch = startEpoch + DAYS_AHEAD * 86400

	for offset = 0, 2 do
		local info = C_Calendar.GetMonthInfo(offset)
		if not info then break end
		for day = 1, info.numDays do
			local dayEpoch = Epoch({ year = info.year, month = info.month, monthDay = day })
			if dayEpoch >= startEpoch and dayEpoch < endEpoch then
				for index = 1, C_Calendar.GetNumDayEvents(offset, day) do
					local e = C_Calendar.GetDayEvent(offset, day, index)
					local ctype, seq = e and Readable(e) and e.calendarType, e and Readable(e) and e.sequenceType
					if ctype and canaccessvalue(ctype) and canaccessvalue(seq) and SHOWN_TYPES[ctype]
						and seq ~= "INFO" and seq ~= "END" then
						local t = e.startTime and Readable(e.startTime) and Epoch(e.startTime) or dayEpoch
						local key = ctype .. "|" .. tostring(e.title) .. "|" .. t
						if not seen[key] then
							seen[key] = true
							list[#list + 1] = {
								kind = "calendar", t = t, title = e.title or "", ctype = ctype,
								icon = e.iconTexture, status = e.inviteStatus,
								offset = offset, day = day, index = index,
								difficulty = e.difficultyName,
							}
						end
					end
				end
			end
		end
	end
	return list
end

local function ReadLockouts()
	if (ns.Demo and ns.Demo.active) then return ns.Demo.Lockouts() end
	local out = {}
	if not GetNumSavedInstances then return out end
	for i = 1, GetNumSavedInstances() do
		local name, _, reset, _, locked, extended, _, isRaid, maxPlayers, difficultyName, numEncounters, progress = GetSavedInstanceInfo(i)
		if name and (locked or extended) and reset and reset > 0 then
			out[#out + 1] = {
				name = name, raid = isRaid, size = maxPlayers, difficulty = difficultyName,
				bosses = numEncounters or 0, killed = progress or 0, expires = time() + reset, extended = extended,
			}
		end
	end
	table.sort(out, function(a, b)
		if a.raid ~= b.raid then return a.raid end
		return a.name < b.name
	end)
	return out
end

local function WeeklyReset()
	local s = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset and C_DateAndTime.GetSecondsUntilWeeklyReset()
	return s and time() + s or nil
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
function Events:Build(page)
	self.page = page

	local list = W.Inset(page)
	list:SetPoint("TOPLEFT", 4, -60)
	list:SetPoint("BOTTOMLEFT", 4, 26)
	list:SetWidth(470)

	local header = W.Label(page, L["Next "] .. DAYS_AHEAD .. L[" days (server time)"], "GameFontNormal")
	header:SetPoint("BOTTOMLEFT", list, "TOPLEFT", 8, 12)

	self.box = W.ScrollList(list, 40, function(row, data) self:InitRow(row, data) end)
	self.box:SetPoint("TOPLEFT", 4, -4)
	self.box:SetPoint("BOTTOMRIGHT", -22, 4)

	self.emptyList = W.Label(list, "", "GameFontDisable", "CENTER")
	self.emptyList:SetPoint("CENTER")
	self.emptyList:SetWidth(400)

	self.calBtn = W.Button(page, L["Open Calendar"], 130)
	self.calBtn:SetPoint("BOTTOMRIGHT", -6, 3)
	self.calBtn:SetScript("OnClick", function()
		if ToggleCalendar then ToggleCalendar()
		elseif C_AddOns.LoadAddOn("Blizzard_Calendar") and Calendar_Toggle then Calendar_Toggle() end
	end)

	local d = W.Inset(page)
	d:SetPoint("TOPLEFT", list, "TOPRIGHT", 2, 0)
	d:SetPoint("BOTTOMRIGHT", -6, 26)
	self.detail = d
	self:BuildLockouts(d)
	self:BuildEvent(d)

	-- Listen to the calendar only while this tab is visible.
	local ev = CreateFrame("Frame")
	ev:SetScript("OnEvent", function(_, event) self:OnEvent(event) end)
	self.listener = ev
	page:HookScript("OnShow", function() self:Reload() end)
	page:HookScript("OnHide", function()
		ev:UnregisterAllEvents()
		if self.openedEvent then C_Calendar.CloseEvent(); self.openedEvent = nil end
	end)
end

-- Called every time the tab opens: ask the server for fresh calendar + lockout data.
function Events:Reload()
	local ev = self.listener
	for _, e in ipairs({ "CALENDAR_UPDATE_EVENT_LIST", "CALENDAR_OPEN_EVENT", "CALENDAR_UPDATE_INVITE_LIST",
		"CALENDAR_UPDATE_EVENT", "UPDATE_INSTANCE_INFO" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	if RequestRaidInfo then RequestRaidInfo() end
	if C_Calendar and not BlizzardCalendarOpen() then
		local today = C_DateAndTime.GetCurrentCalendarTime()
		if today and canaccessvalue(today) and canaccessvalue(today.month) and canaccessvalue(today.year) then
			C_Calendar.SetAbsMonth(today.month, today.year)
		end
		C_Calendar.OpenCalendar()
	end
	self:Refresh()
end

function Events:OnEvent(event)
	if event == "CALENDAR_OPEN_EVENT" or event == "CALENDAR_UPDATE_INVITE_LIST" or event == "CALENDAR_UPDATE_EVENT" then
		if self.openedEvent then self:RenderEvent() end
		if event == "CALENDAR_UPDATE_EVENT" then self:Refresh() end
	else
		self:Refresh()
	end
end

function Events:InitRow(row, data)
	if not row.title then
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(28, 28)
		row.icon:SetPoint("LEFT", 6, 0)
		row.title = W.Label(row, "", "GameFontNormal")
		row.title:SetPoint("TOPLEFT", 42, -5)
		row.title:SetPoint("RIGHT", -110, 0)
		row.title:SetWordWrap(false)
		row.when = W.Label(row, "", "GameFontHighlightSmall")
		row.when:SetPoint("BOTTOMLEFT", 42, 6)
		row.when:SetPoint("RIGHT", -110, 0)
		row.when:SetWordWrap(false)
		row.status = W.Label(row, "", "GameFontHighlightSmall", "RIGHT")
		row.status:SetPoint("RIGHT", -8, 0)
	end
	row.icon:SetTexture(data.icon or "Interface\\Icons\\INV_Misc_PocketWatch_01")
	if data.kind == "weekly" then
		row.title:SetText(L["Weekly raid reset"])
		row.when:SetText(When(data.t) .. L["  -  in "] .. Countdown(data.t - time()))
		row.status:SetText("")
	else
		local title = data.title
		if data.ctype == "RAID_RESET" then title = L["Raid reset: "] .. title
		elseif data.ctype == "RAID_LOCKOUT" then title = L["Lockout ends: "] .. title end
		row.title:SetText(title)
		local timed = data.ctype ~= "RAID_RESET" and data.ctype ~= "RAID_LOCKOUT"
		row.when:SetText(When(data.t, timed) .. "  -  " .. SHOWN_TYPES[data.ctype])
		row.status:SetText(StatusText(data.status))
	end
	row.Stripe:SetShown(data.idx % 2 == 0)
	row.Selected:SetShown(self.selectedKey == data.key)
	row:SetScript("OnClick", function() self:Select(data) end)
end

---------------------------------------------------------------------------
-- Right panel: lockouts (default) or one calendar event
---------------------------------------------------------------------------
function Events:BuildLockouts(d)
	local v = CreateFrame("Frame", nil, d)
	v:SetAllPoints()
	self.lockView = v
	v.title = W.Label(v, L["Raid Lockouts"], "GameFontNormalLarge")
	v.title:SetPoint("TOPLEFT", 14, -14)
	v.reset = W.Label(v, "", "GameFontHighlight")
	v.reset:SetPoint("TOPLEFT", v.title, "BOTTOMLEFT", 0, -6)
	v.body = W.Label(v, "", "GameFontHighlightSmall")
	v.body:SetPoint("TOPLEFT", v.reset, "BOTTOMLEFT", 0, -14)
	v.body:SetPoint("RIGHT", -14, 0)
	v.body:SetSpacing(4)
end

function Events:RenderLockouts()
	local v = self.lockView
	local weekly = WeeklyReset()
	v.reset:SetText(weekly and (L["Weekly reset: %s (in %s)"]):format(When(weekly), Countdown(weekly - time())) or "")
	local lines = {}
	for _, l in ipairs(ReadLockouts()) do
		local name = NORMAL_FONT_COLOR:WrapTextInColorCode(l.name)
		local extra = l.difficulty and l.difficulty ~= "" and (" (" .. l.difficulty .. ")") or ""
		local done = l.bosses > 0 and l.killed >= l.bosses
		local bosses = l.bosses > 0 and ((done and GREEN_FONT_COLOR or HIGHLIGHT_FONT_COLOR):WrapTextInColorCode((L["%d/%d bosses"]):format(l.killed, l.bosses))) or ""
		lines[#lines + 1] = (L["%s%s  %s\n   ID expires %s%s"]):format(name, extra, bosses, When(l.expires),
			l.extended and GRAY_FONT_COLOR:WrapTextInColorCode(L[" (extended)"]) or "")
	end
	v.body:SetText(#lines > 0 and table.concat(lines, "\n") or GRAY_FONT_COLOR:WrapTextInColorCode(L["You are not saved to any raid or dungeon."]))
end

function Events:BuildEvent(d)
	local v = CreateFrame("Frame", nil, d)
	v:SetAllPoints()
	v:Hide()
	self.eventView = v

	v.title = W.Label(v, "", "GameFontNormalLarge")
	v.title:SetPoint("TOPLEFT", 14, -14)
	v.title:SetPoint("RIGHT", -14, 0)
	v.when = W.Label(v, "", "GameFontHighlight")
	v.when:SetPoint("TOPLEFT", v.title, "BOTTOMLEFT", 0, -6)
	v.by = W.Label(v, "", "GameFontDisableSmall")
	v.by:SetPoint("TOPLEFT", v.when, "BOTTOMLEFT", 0, -4)
	v.desc = W.Label(v, "", "GameFontHighlightSmall")
	v.desc:SetPoint("TOPLEFT", v.by, "BOTTOMLEFT", 0, -8)
	v.desc:SetPoint("RIGHT", -14, 0)
	v.desc:SetWordWrap(true)
	v.desc:SetMaxLines(4)
	v.counts = W.Label(v, "", "GameFontHighlightSmall")
	v.counts:SetPoint("TOPLEFT", v.desc, "BOTTOMLEFT", 0, -8)

	v.box = W.ScrollList(v, 18, function(row, data) self:InitInviteRow(row, data) end)
	v.box:SetPoint("TOPLEFT", 8, -150)
	v.box:SetPoint("BOTTOMRIGHT", -26, 40)

	v.note = W.Label(v, "", "GameFontDisableSmall", "CENTER")
	v.note:SetPoint("CENTER", v.box, "CENTER")
	v.note:SetWidth(240)

	v.accept = W.Button(v, CALENDAR_STATUS_ACCEPTED or "Accept", 92)
	v.accept:SetPoint("BOTTOMLEFT", 8, 10)
	v.tentative = W.Button(v, CALENDAR_STATUS_TENTATIVE or "Tentative", 92)
	v.tentative:SetPoint("LEFT", v.accept, "RIGHT", 4, 0)
	v.decline = W.Button(v, DECLINE or "Decline", 92)
	v.decline:SetPoint("LEFT", v.tentative, "RIGHT", 4, 0)
	v.tentative:SetScript("OnClick", function() self:Respond(C_Calendar.EventTentative) end)
	v.decline:SetScript("OnClick", function() self:Respond(C_Calendar.EventDecline) end)
end

function Events:InitInviteRow(row, data)
	if not row.name then
		row:EnableMouse(false)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(14, 14)
		row.icon:SetPoint("LEFT", 6, 0)
		row.name = W.Label(row, "", "GameFontHighlightSmall")
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
		row.status = W.Label(row, "", "GameFontHighlightSmall", "RIGHT")
		row.status:SetPoint("RIGHT", -6, 0)
	end
	local atlas = data.role and ns.ROLE_ATLAS[data.role]
	row.icon:SetShown(atlas ~= nil)
	if atlas then row.icon:SetAtlas(atlas) end
	local color = data.class and C_ClassColor.GetClassColor(data.class)
	row.name:SetText(color and color:WrapTextInColorCode(data.name) or data.name)
	row.status:SetText(StatusText(data.status))
	row.Stripe:SetShown(data.idx % 2 == 0)
	row.Selected:Hide()
end

function Events:Select(data)
	self.selectedKey = data.key
	if self.openedEvent then C_Calendar.CloseEvent(); self.openedEvent = nil end
	if data.kind == "calendar" and data.ctype ~= "RAID_RESET" and data.ctype ~= "RAID_LOCKOUT" then
		self.selectedEvent = data
		if data.demo then
			-- demo event: details come with it, the real calendar is not opened
		elseif not BlizzardCalendarOpen() and C_Calendar.OpenEvent(data.offset, data.day, data.index) then
			self.openedEvent = data
		end
	else
		self.selectedEvent = nil
	end
	self:Refresh()
end

function Events:Respond(fn)
	if not self.openedEvent or not fn then return end
	fn()
	C_Calendar.OpenCalendar() -- refresh my status in the list
end

-- Renders the event opened with C_Calendar.OpenEvent (called on CALENDAR_OPEN_EVENT).
function Events:RenderEvent()
	local v, data = self.eventView, self.selectedEvent
	if not data then return end
	v.title:SetText(data.title)
	v.when:SetText(When(data.t) .. L[" (server time)"])

	local info = data.demo or (self.openedEvent and C_Calendar.GetEventInfo())
	if not (info and Readable(info)) then
		v.by:SetText(SHOWN_TYPES[data.ctype])
		v.desc:SetText("")
		v.counts:SetText("")
		v.box:SetList({})
		v.note:SetText(BlizzardCalendarOpen() and L["Close the Blizzard calendar to see details here."]
			or Locked() and L["Calendar details are hidden while in an instance."]
			or L["Loading..."])
		for _, b in ipairs({ v.accept, v.tentative, v.decline }) do b:Disable() end
		return
	end

	v.by:SetText(SHOWN_TYPES[data.ctype] .. (info.creator and (L[" by "] .. info.creator) or ""))
	v.desc:SetText(info.description or "")

	local rows, counts = {}, { TANK = 0, HEALER = 0, DAMAGER = 0, yes = 0 }
	local count = data.demo and #data.demo.invites or (C_Calendar.GetNumInvites() or 0)
	for i = 1, count do
		local inv = data.demo and data.demo.invites[i] or C_Calendar.EventGetInvite(i)
		if inv and Readable(inv) and inv.name then
			local rec = ns.GetMember(ns.FullName(inv.name))
			local role = rec and rec.role ~= "" and rec.role or nil
			rows[#rows + 1] = { name = inv.name, class = inv.classFilename, status = inv.inviteStatus, role = role }
			if inv.inviteStatus == 1 or inv.inviteStatus == 3 or inv.inviteStatus == 6 then
				counts.yes = counts.yes + 1
				if role then counts[role] = counts[role] + 1 end
			end
		end
	end
	table.sort(rows, function(a, b)
		local ra, rb = STATUS_RANK[a.status] or 9, STATUS_RANK[b.status] or 9
		if ra ~= rb then return ra < rb end
		return a.name < b.name
	end)
	for i, r in ipairs(rows) do r.idx = i end
	v.box:SetList(rows)
	v.note:SetText(#rows == 0 and L["No sign-ups yet."] or "")
	v.counts:SetText((L["%d coming:  %s %d  %s %d  %s %d"]):format(counts.yes,
		ns.RoleIcon("TANK"), counts.TANK, ns.RoleIcon("HEALER"), counts.HEALER, ns.RoleIcon("DAMAGER"), counts.DAMAGER))

	-- Announcements take sign-ups; invitations take accept/tentative/decline.
	local announcement = data.ctype == "GUILD_ANNOUNCEMENT"
	v.accept:SetText(announcement and (CALENDAR_STATUS_SIGNEDUP or "Sign Up") or (ACCEPT or "Accept"))
	v.accept:SetScript("OnClick", function()
		self:Respond(announcement and C_Calendar.EventSignUp or C_Calendar.EventAvailable)
	end)
	local canRespond = not data.demo and (announcement or info.inviteStatus ~= nil)
	for _, b in ipairs({ v.accept, v.tentative, v.decline }) do b:SetEnabled(canRespond) end
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
function Events:Refresh()
	if not self.page then return end
	local list
	if not C_Calendar then
		list = {}
		self.emptyList:SetText(L["The calendar isn't available on this client."])
	elseif Locked() then
		list = {}
		self.emptyList:SetText(L["The calendar is hidden while in a dungeon, raid or PvP match."])
	else
		list = ReadCalendar()
		self.emptyList:SetText(L["No upcoming events in the calendar."])
	end

	local hasReset = false
	for _, e in ipairs(list) do if e.ctype == "RAID_RESET" then hasReset = true break end end
	local weekly = WeeklyReset()
	if weekly and not hasReset then
		list[#list + 1] = { kind = "weekly", t = weekly, icon = "Interface\\Icons\\INV_Misc_PocketWatch_01" }
	end

	table.sort(list, function(a, b)
		if a.t ~= b.t then return a.t < b.t end
		return (a.title or "") < (b.title or "")
	end)
	for i, e in ipairs(list) do
		e.idx = i
		e.key = (e.ctype or e.kind) .. "|" .. (e.title or "") .. "|" .. e.t
	end
	self.box:SetList(list)
	self.emptyList:SetShown(#list == 0)

	local showEvent = self.selectedEvent ~= nil
	self.eventView:SetShown(showEvent)
	self.lockView:SetShown(not showEvent)
	if showEvent then self:RenderEvent() else self:RenderLockouts() end
end
