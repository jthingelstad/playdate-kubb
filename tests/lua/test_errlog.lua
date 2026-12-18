-- device/errlog: the entry's form, rotation past maxBytes, and that a failing
-- file system never raises.
import "device/errlog"
local errlog = tw.errlog

-- A Data folder in memory with the playdate.file calls errlog uses.
local function fakeFiles()
	local disk = {}
	local files = { kFileAppend = 4, disk = disk }
	function files.exists(p) return disk[p] ~= nil end
	function files.getSize(p) return disk[p] and #disk[p] or nil end
	function files.delete(p) disk[p] = nil; return true end
	function files.rename(a, b) disk[b], disk[a] = disk[a], nil; return true end
	function files.open(p, mode)
		assert(mode == files.kFileAppend)
		return {
			write = function(_, s) disk[p] = (disk[p] or "") .. s end,
			close = function() end,
		}
	end
	return files
end

local T = { year = 2026, month = 12, day = 18, hour = 14, minute = 5, second = 9 }

test("errlog: an entry names the time, version, build, place and message", function()
	local e = errlog.entry("match", "scenes/match.lua:10: boom", T)
	expect.eq(e, "2026-12-18 14:05:09; " .. tw.version.text .. " build " .. tw.version.build
		.. "; match; scenes/match.lua:10: boom")
end)

test("errlog: entries append to errors.txt", function()
	local files = fakeFiles()
	errlog.write(files, "title", "one", T)
	errlog.write(files, "match", "two\nstack traceback:\n\tmain.lua:1", T)
	local text = files.disk["errors.txt"]
	expect.truthy(text:find("; title; one\n", 1, true), "first entry")
	expect.truthy(text:find("; match; two\nstack traceback:\n\tmain.lua:1\n", 1, true), "second entry")
end)

test("errlog: past maxBytes the log rotates to errors-1.txt", function()
	local files = fakeFiles()
	files.disk["errors.txt"] = string.rep("x", errlog.maxBytes + 1)
	files.disk["errors-1.txt"] = "oldest"
	errlog.write(files, "match", "new", T)
	expect.eq(#files.disk["errors-1.txt"], errlog.maxBytes + 1, "the full log moved aside")
	expect.truthy(files.disk["errors.txt"]:find("; match; new\n", 1, true), "a fresh log")
end)

test("errlog: a long message is cut", function()
	local e = errlog.entry("match", string.rep("y", errlog.maxEntry + 50), T)
	expect.truthy(#e < errlog.maxEntry + 100, "cut to maxEntry")
	expect.truthy(e:sub(-4) == " ...", "marked as cut")
end)

test("errlog: a failing file system never raises", function()
	local files = fakeFiles()
	files.open = function() error("disk full") end
	local e = errlog.write(files, "match", "lost", T)
	expect.truthy(e and e:find("lost", 1, true), "the entry is still handed back for the console")
	expect.eq(errlog.write({}, "match", "no files", nil) ~= nil, true, "no file calls at all")
end)
