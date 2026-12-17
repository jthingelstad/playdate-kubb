-- The match's full-screen cards in the Woodcut look: the hand-off
-- (docs/design/boards/HandOff.png) and the winner (Winner.png). Each is
-- drawn once into a 400 x 240 image from the facts core/cards gives; the
-- match scene keeps the image and copies it every frame (one image draw),
-- so no text is drawn while a card waits for a button.
--
--   rcards.handoff(c)               c = core/cards.handoff
--   rcards.settle(c)                c = core/cards.settle (the pass card before
--                                   the defender raises, PASS + PLAY)
--   rcards.skipping()               the Playdate's turn, skipped (1.1.0)
--   rcards.togo(c), togoVerdict(c)  the throw to go, before a baton and after both (1.1.0)
--   rcards.winner(c, how, saved)    c = core/cards.winner; how = the
--                                   sentence (core/match.howText); saved =
--                                   the game file was written
import "CoreLibs/graphics"
import "core/tw"
import "render/ui"
import "core/namegen"

local gfx <const> = playdate.graphics
local ui = tw.render.ui

tw.render = tw.render or {}
local rcards = {}

-- Positions are screen pixels from the boards (src/HandOff.html, Winner.html).
rcards.tune = {
	left = 16,
	right = 392,                -- the turn line's right edge
	-- hand-off
	nameTop = 43,               -- the name's cap top (display 32)
	ruleY = 90, ruleW = 240,    -- the 3 px rule under the name
	tookY = 104,                -- "TEAM A JUST TOOK" and its pips
	tookPip = { w = 12, h = 6, step = 16, minStep = 7 },
	tookRight = 282,            -- the row stops here, clear of the map
	throwY = 128,               -- "YOU THROW"
	kubbLineY = 150,            -- the kubb pips and "3 KUBBS IN"
	batonLineY = 174,           -- the baton pips and "THEN 6 BATONS"
	kubbPip = { w = 8, h = 15, step = 13 },
	batonPip = { w = 4, h = 15, step = 7 },
	buttonY = 215,
	orderY = 196,               -- a team of several: who throws which batons
	map = { x = 290, y = 36, w = 94, h = 148, cx = 337, base = 175, far = 45, mPerX = 18 },
	-- winner
	winNameTop = 36,            -- the winner's cap top (display 32)
	winNameRoom = 205,          -- px of the name line clear of the burst; a wider name drops to
	                            -- display 16 (cap top winNameTop + 12), then the label font
	winHowRoom = 236,           -- px of the first stats line clear of the burst's lower points
	winsTop = 82,               -- WINS
	winRuleY = 128, winRuleW = 150,
	statsY = 140, statsStep = 14,
	buttonGap = 18,             -- A REMATCH to B TITLE
}

local function white() gfx.setColor(gfx.kColorWhite) end

-- The small pitch on the right: the far half is the team that just threw.
local function drawMap(c)
	local m = rcards.tune.map
	local label = ui.label()
	local width = 2 * (rcards.tune.right - m.cx)
	if c.fromName then ui.text(label, ui.fitName(c.fromName, width), m.cx, m.y - 16, true, "center") end
	white()
	gfx.fillRect(m.x, m.y, m.w, m.h)
	gfx.setColor(gfx.kColorBlack)
	gfx.setLineWidth(2)
	gfx.drawRect(m.x + 3, m.y + 3, m.w - 6, m.h - 6)
	-- the centerline, dashed 4 on 3
	local cy = (m.base + m.far) // 2
	for x = m.x + 3, m.x + m.w - 4, 7 do gfx.fillRect(x, cy - 1, 4, 2) end
	gfx.setLineWidth(1)
	local sy = (m.base - m.far) / 8
	for _, p in ipairs(c.pieces) do
		local x = math.floor(m.cx + p.x * m.mPerX + 0.5)
		local y = math.floor(m.base - p.y * sy + 0.5)
		if p.kind == "king" then
			gfx.fillRect(x - 3, y - 3, 6, 6)
			gfx.fillPolygon(x - 3, y - 3, x - 3, y - 6, x - 1, y - 4, x, y - 7, x + 1, y - 4, x + 3, y - 6, x + 3, y - 3)
		elseif p.down then
			gfx.drawRect(x - 2, y - 2, 4, 4)
		else
			gfx.fillRect(x - 2, y - 2, 4, 4)
		end
	end
	ui.text(label, ui.fitName(c.toName, width), m.cx, m.y + m.h + 4, true, "center")
	ui.textDots(label, { "TURN " .. c.turn, c.baseText[1], c.baseText[2] }, rcards.tune.right,
		rcards.tune.buttonY + 1, true, "right")
end

local function plural(n, one, many) return n .. " " .. (n == 1 and one or many) end

-- A card's big name (cap top `top`): display 32 when it fits `room` px, else display
-- 16, else the label font, as the winner card does. Generated names run to 16 letters
-- (engine 0.12: "WONDERFUL WALNUT"), wider than display 32 leaves beside the map.
rcards.tune.nameRoom = 266   -- the hand-off, pass and settle cards: left to the map's edge less 8
local function bigName(text, top, room)
	local t = rcards.tune
	local d32, d16 = ui.display(32), ui.display(16)
	local up = string.upper(text or "")
	if d32:getTextWidth(up) <= room then return ui.text(d32, up, t.left - 1, top - 1, true) end
	if d16:getTextWidth(up) <= room then return ui.text(d16, up, t.left - 1, top + 11, true) end
	return ui.text(ui.label(), up, t.left, top + 14, true)
end

-- Keep the order left of the map caption. Shorten only the small row.
-- If compact names collide or overflow, the big heading names the holder
-- and the row can still give the next player their full name.
function rcards.orderWords(c)
	local label, order = ui.label(), c.order
	local room = rcards.tune.nameRoom - 8
	local function fit(compact)
		local parts, seen, width = {}, {}, 0
		for i, e in ipairs(order) do
			local name = e.name
			if compact then name = ui.fitName(name, 72) end
			local up = name:upper()
			if seen[up] and seen[up] ~= e.name then return nil end
			seen[up] = e.name
			parts[i] = up .. " " .. e.n
			width = width + label:getTextWidth(parts[i]) + (i > 1 and 10 or 0)
			if width > room then return nil end
		end
		return parts
	end
	local parts = fit(false) or fit(true)
	if parts then return parts end
	local nextUp = order[1].name == c.thrower and order[2] or order[1]
	return { "NEXT " .. nextUp.name, plural(nextUp.n, "baton", "batons") }
end

function rcards.handoff(c)
	local t = rcards.tune
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	local label, d16, d32 = ui.label(), ui.display(16), ui.display(32)
	gfx.pushContext(img)
	ui.text(label, "PASS THE PLAYDATE TO", t.left, 18, true)
	-- a team of several: the first thrower's name (the team's on the throw line)
	bigName(c.thrower or c.toName, t.nameTop, t.nameRoom)
	white()
	gfx.fillRect(t.left, t.ruleY, t.ruleW, 3)

	-- what the other team did last turn
	if c.took then
		local n = c.took.field + c.took.base
		if n == 0 then
			ui.text(label, c.fromName .. " took none", t.left, t.tookY, true)
		else
			local x = t.left
			local parts = {}
			if c.took.field > 0 then parts[#parts + 1] = c.took.field .. " field" end
			if c.took.base > 0 then parts[#parts + 1] = c.took.base .. " base" end
			local count = table.concat(parts, ", ")
			local roomForName = t.tookRight - x - 14 - label:getTextWidth(count:upper()) - label:getTextWidth(" JUST TOOK")
			local name = ui.fitName(c.fromName, roomForName)
			x = x + ui.text(label, name .. " just took", x, t.tookY, true) + 10
			-- The row must end before the map. Many kubbs: close the pips up;
			-- too many even for that: the count alone says it.
			local pip = t.tookPip
			local room = t.tookRight - x - 4 - label:getTextWidth(string.upper(count))
			local step = math.min(pip.step, room // n)
			if step >= pip.minStep then
				local w = pip.w - (pip.step - step)
				gfx.setLineWidth(1)
				white()
				for _ = 1, n do
					gfx.drawRect(x, t.tookY + 3, w, pip.h)
					x = x + step
				end
				x = x + 4
			end
			ui.text(label, count, x, t.tookY, true)
		end
	else
		ui.text(label, "the first turn", t.left, t.tookY, true)
	end

	-- what this team throws
	local action = c.thrower and (c.toName .. " throws") or "you throw"
	if c.rethrow or c.resumed then action = c.thrower and c.toName or "YOUR TURN" end
	ui.text(label, action, t.left, t.throwY, true)
	local lines = {}
	if c.kubbs > 0 then
		local count = plural(c.kubbs, "kubb", "kubbs")
		lines[#lines + 1] = { pip = t.kubbPip, n = c.kubbs,
			text = c.rethrow and ("rethrow " .. count) or (count .. " in") }
	end
	lines[#lines + 1] = { pip = t.batonPip, n = c.batons,
		text = (c.kubbs > 0 and "then " or "") .. plural(c.batons, "baton", "batons") .. (c.resumed and " left" or "") }
	for i, l in ipairs(lines) do
		local y = i == 1 and t.kubbLineY or t.batonLineY
		local x = t.left
		white()
		for _ = 1, l.n do
			gfx.fillRect(x, y, l.pip.w, l.pip.h)
			x = x + l.pip.step
		end
		local big = x + 6 + d16:getTextWidth(l.text:upper()) <= t.tookRight
		ui.text(big and d16 or label, l.text, x + 6, y + (big and -1 or 2), true)
	end
	-- who throws which batons, in order
	if c.order then
		ui.textDots(label, rcards.orderWords(c), t.left, t.orderY, true)
	end

	local w = ui.button("A", "ready", t.left, t.buttonY, true)
	if c.thrower then ui.button("B", "change", t.left + w + t.buttonGap, t.buttonY, true) end
	drawMap(c)
	gfx.popContext()
	return img
end

-- The pass card before the defender raises kubbs and places punishment
-- kubbs (PASS + PLAY): the hand-off card's look, with what the defender does
-- and who it hands the Playdate back to.
function rcards.settle(c)
	local t = rcards.tune
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	local label, d16, d32 = ui.label(), ui.display(16), ui.display(32)
	gfx.pushContext(img)
	ui.text(label, "PASS THE PLAYDATE TO", t.left, 18, true)
	bigName(c.toName, t.nameTop, t.nameRoom)
	white()
	gfx.fillRect(t.left, t.ruleY, t.ruleW, 3)
	ui.text(label, "you raise", t.left, t.tookY, true)
	local lines = {}
	if c.raise > 0 then
		lines[#lines + 1] = { n = c.raise, text = plural(c.raise, "kubb", "kubbs") .. " up" }
	end
	if c.punish > 0 then
		lines[#lines + 1] = { n = c.punish, text = (c.raise > 0 and "and " or "") .. "place "
			.. plural(c.punish, "punishment kubb", "punishment kubbs") }
	end
	local pip = t.kubbPip
	for i, l in ipairs(lines) do
		local y = t.tookY + 24 + (i - 1) * 24
		local x = t.left
		white()
		for _ = 1, l.n do
			gfx.fillRect(x, y, pip.w, pip.h)
			x = x + pip.step
		end
		ui.text(d16, l.text, x + 6, y - 1, true)
	end
	ui.text(label, "then hand it back to " .. c.backName, t.left, t.tookY + 24 + #lines * 24 + 4, true)
	ui.button("A", "ready", t.left, t.buttonY, true)
	gfx.popContext()
	return img
end

-- (1.1.0) The throw to go (scenes/match): before a person's baton,
--   c = { round, pass (PASS + PLAY: the Playdate changes hands), name (who throws) }
-- and the verdict after both,
--   c = { head (the big line), line (what decided it), again (no one first yet) }.
local function fitText(fonts, text, room)
	for _, f in ipairs(fonts) do
		if f:getTextWidth(text) <= room then return f end
	end
	return fonts[#fonts]
end
function rcards.togo(c)
	local t = rcards.tune
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	local label, d16 = ui.label(), ui.display(16)
	gfx.pushContext(img)
	local head = "THROW FOR FIRST" .. ((c.round or 1) > 1 and (", ROUND " .. c.round) or "")
	ui.text(label, c.pass and (head .. ": PASS THE PLAYDATE TO") or head, t.left, 18, true)
	bigName(c.name, t.nameTop, 368)
	white()
	gfx.fillRect(t.left, t.ruleY, t.ruleW, 3)
	ui.text(d16, "one baton at the king", t.left, t.tookY + 4, true)
	ui.text(label, "closest without felling it throws first", t.left, t.throwY + 8, true)
	ui.text(label, "fell the king and the other team throws first", t.left, t.throwY + 24, true)
	ui.button("A", "throw", t.left, t.buttonY, true)
	gfx.popContext()
	return img
end
function rcards.togoVerdict(c)
	local t = rcards.tune
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	local label, d16, d32 = ui.label(), ui.display(16), ui.display(32)
	gfx.pushContext(img)
	ui.text(label, "THROW FOR FIRST", t.left, 18, true)
	local f = fitText({ d32, d16, label }, c.head, 368)
	ui.text(f, c.head, t.left - 1, (f == d32) and (t.nameTop - 1) or (t.nameTop + 11), true)
	white()
	gfx.fillRect(t.left, t.ruleY, t.ruleW, 3)
	if c.line then
		ui.text(fitText({ d16, label }, c.line, 368), c.line, t.left, t.tookY + 4, true)
	end
	ui.button("A", c.again and "throw again" or "play", t.left, t.buttonY, true)
	gfx.popContext()
	return img
end

-- (1.1.0) The Playdate's turn, skipped (scenes/match: A SKIP): shown while its
-- throws and raises run to rest at once.
function rcards.skipping()
	local t = rcards.tune
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	gfx.pushContext(img)
	ui.text(ui.label(), "THE PLAYDATE'S TURN", t.left, 18, true)
	ui.text(ui.display(32), "SKIPPING", t.left - 1, t.nameTop - 1, true)
	white()
	gfx.fillRect(t.left, t.ruleY, t.ruleW, 3)
	ui.text(ui.display(16), "same throws, no waiting", t.left, t.tookY + 4, true)
	gfx.popContext()
	return img
end

-- The pass card inside a team (core/cards.pass): who takes the Playdate,
-- for which throws; A throws, B changes the thrower.
function rcards.pass(c)
	local t = rcards.tune
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	local label, d16, d32 = ui.label(), ui.display(16), ui.display(32)
	gfx.pushContext(img)
	ui.text(label, "PASS THE PLAYDATE TO", t.left, 18, true)
	bigName(c.name, t.nameTop, t.nameRoom)
	white()
	gfx.fillRect(t.left, t.ruleY, t.ruleW, 3)
	-- (no level: a person throws on the one meter since engine 0.13, and the pass card is
	-- never the Playdate's)
	ui.text(label, c.team, t.left, t.tookY, true)
	local what
	if c.kind == "kubbs" then what = "the kubbs in"
	elseif c.from == c.to then what = "baton " .. c.from
	elseif c.to == c.from + 1 then what = "batons " .. c.from .. " and " .. c.to
	else what = "batons " .. c.from .. " to " .. c.to end
	ui.text(d16, what, t.left, t.throwY + 4, true)
	local w = ui.button("A", "throw", t.left, t.buttonY, true)
	ui.button("B", "change", t.left + w + t.buttonGap, t.buttonY, true)
	gfx.popContext()
	return img
end

-- Who takes the throw instead (core/match.candidates): the team's players,
-- the chosen one boxed, those the rules refuse with why.
rcards.WHY = { cap = "two batons already", distinct = "needs another thrower", team = "not on the team" }
function rcards.change(list, chosen, what)
	local t = rcards.tune
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	local label, d16 = ui.label(), ui.display(16)
	gfx.pushContext(img)
	ui.text(label, "who throws " .. what, t.left, 18, true)
	for i, e in ipairs(list) do
		local y = 40 + (i - 1) * 26
		local on = i == chosen
		if on then
			white()
			gfx.fillRect(t.left - 6, y - 4, t.right - t.left + 6, 24)
		end
		local note = e.current and "now" or ((not e.ok) and (rcards.WHY[e.why] or "not now") or nil)
		local right = t.right - 6
		local room = right - t.left
		if note then
			room = room - label:getTextWidth(string.upper(note)) - 12
			ui.text(label, note, right, y + 3, not on, "right")
		end
		if d16:getTextWidth(string.upper(e.name)) <= room then
			ui.text(d16, e.name, t.left, y, not on)
		else
			ui.text(label, ui.fitName(e.name, room), t.left, y + 3, not on)
		end
	end
	local w = ui.button("A", "this one", t.left, t.buttonY, true)
	ui.button("B", "back", t.left + w + t.buttonGap, t.buttonY, true)
	gfx.popContext()
	return img
end

local burst = nil

-- The winner card's first lines, how it was won, beside the burst's lower points: a line
-- wider than winHowRoom drops the winner's name when it leads ("TOPPLED THE KING", the
-- name is just above it); one still too wide, led by the other team's name ("... HIT THE
-- KING TOO SOON", which ran under the burst until 1.5.0), breaks at the last space that
-- fits. Returns the lines.
function rcards.howLines(how, winnerName)
	local t, label = rcards.tune, ui.label()
	local function fits(text) return label:getTextWidth(string.upper(text)) <= t.winHowRoom end
	if not fits(how) then
		local n = #winnerName
		if how:sub(1, n):upper() == winnerName:upper() then how = how:sub(n + 2) end
	end
	if not fits(how) then
		for i = #how, 1, -1 do
			if how:sub(i, i) == " " and fits(how:sub(1, i - 1)) then return { how:sub(1, i - 1), how:sub(i + 1) } end
		end
	end
	return { how }
end

-- The winner card's lines under the rule, each a list of parts (ui.textDots): how it was
-- won (rcards.howLines), turns and minutes, the baton hit rate, then "saved" or each
-- player's hits. Returns the rows and whether players were left out. (1.5.0) When a
-- how broken in two would leave a team of several without the room for all its players,
-- the team's hit rate goes (each player's is shown) rather than a player.
function rcards.winnerRows(c, how, saved, noRate)
	local t, label = rcards.tune, ui.label()
	local rows = {}
	local y = t.statsY
	local function line(parts)
		rows[#rows + 1] = parts
		y = y + t.statsStep
	end
	if how and how ~= "" then
		for _, l in ipairs(rcards.howLines(how, c.winnerName)) do line { l } end
	end
	local first = { plural(c.turns, "turn", "turns") }
	if c.minutes then first[2] = c.minutes < 1 and "under a min" or (c.minutes .. " min") end
	-- a team of several needs the room for its players: "saved" joins this line
	if c.players then first[#first + 1] = saved and "game saved" or "not saved" end
	line(first)
	local rated = c.thrown and c.thrown > 0 and not noRate
	if rated then
		line { string.format("baton hits %d%%", math.floor(100 * c.hits / c.thrown + 0.5)) }
	end
	local left = false
	if c.players then
		-- each player's hits over batons, as many to a line as fit between the
		-- margins; when that takes more lines than there is room for above the
		-- buttons, a generated name is cut to its wood's first seven letters ("REDWOOD",
		-- "GINKGO") and a name typed on an older build to its first six, as before 0.12.0
		local room = math.max(1, (t.buttonY - 4 - y) // t.statsStep)
		local function short(name)
			if tw.namegen.valid("player", name) then return string.sub(name:match("(%S+)$"), 1, 7) end
			return string.sub(name, 1, 6)
		end
		local function pack(cut)
			local lines, parts, w = {}, {}, 0
			for _, p in ipairs(c.players) do
				local nm = cut and short(p.name) or p.name
				local s = nm .. " " .. p.hits .. "/" .. p.thrown
				local sw = label:getTextWidth(string.upper(s))
				local add = (#parts > 0) and (sw + 10) or sw
				if #parts > 0 and w + add > t.right - t.left then
					lines[#lines + 1] = parts
					parts, w, add = {}, 0, sw
				end
				parts[#parts + 1] = s
				w = w + add
			end
			if #parts > 0 then lines[#lines + 1] = parts end
			return lines
		end
		local lines = pack(false)
		if #lines > room then lines = pack(true) end
		if #lines > room then
			if rated then return rcards.winnerRows(c, how, saved, true) end
			left = true
		end
		for i = 1, math.min(#lines, room) do line(lines[i]) end
	else
		line { saved and "game saved" or "not saved" }
	end
	return rows, left
end

function rcards.winner(c, how, saved, saveError)
	local t = rcards.tune
	burst = burst or gfx.image.new("images/winner")
	local img = gfx.image.new(400, 240, gfx.kColorBlack)
	local label, d32 = ui.label(), ui.display(32)
	gfx.pushContext(img)
	burst:draw(0, 0)
	-- a long name would run into the burst: smaller faces until it fits
	local name = string.upper(c.winnerName)
	if d32:getTextWidth(name) <= t.winNameRoom then
		ui.text(d32, name, t.left - 1, t.winNameTop - 1, true)
	elseif ui.display(16):getTextWidth(name) <= t.winNameRoom then
		ui.text(ui.display(16), name, t.left - 1, t.winNameTop + 11, true)
	else
		ui.text(label, name, t.left, t.winNameTop + 14, true)
	end
	ui.text(d32, name == "YOU" and "win" or "wins", t.left - 1, t.winsTop - 1, true)
	white()
	gfx.fillRect(t.left, t.winRuleY, t.winRuleW, 3)
	local y = t.statsY
	for _, parts in ipairs((rcards.winnerRows(c, how, saved))) do
		ui.textDots(label, parts, t.left, y, true)
		y = y + t.statsStep
	end
	if saveError then
		ui.button("A", "retry save", t.left, t.buttonY, true)
	else
		local w = ui.button("A", "rematch", t.left, t.buttonY, true)
		ui.button("B", "title", t.left + w + t.buttonGap, t.buttonY, true)
	end
	gfx.popContext()
	return img
end

tw.render.cards = rcards
