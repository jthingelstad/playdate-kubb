-- Errors a player can send in: each one the game catches or is about to stop on
-- is printed to the console and appended to errors.txt in the game's Data
-- folder, one entry a line block, so it survives the crash screen and can be
-- read off the data disk later. An entry names the time, the version and build,
-- where it happened (the scene, or the step that failed) and the message with
-- its traceback. errors.txt is kept under about 2 x maxBytes: past maxBytes it
-- becomes errors-1.txt (replacing the older one) and a fresh one starts.
--
-- Pure: the file calls come in as `files` (playdate.file on the device, a fake
-- in tests/lua/test_errlog.lua), the clock as `time` (playdate.getTime()).
-- Nothing here may raise: a log that cannot be written is skipped.
import "core/tw"
import "device/version"

local errlog = {
	path = "errors.txt",
	older = "errors-1.txt",
	maxBytes = 32000,
	maxEntry = 4000,   -- one entry's characters at most (a runaway message)
}

-- "2026-12-18 14:05:09; 3.2.0 (3.2.0) build 32; match; <message>"
function errlog.entry(where, message, time)
	local t = time or {}
	local v = tw.version or {}
	local text = tostring(message)
	if #text > errlog.maxEntry then text = text:sub(1, errlog.maxEntry) .. " ..." end
	return string.format("%04d-%02d-%02d %02d:%02d:%02d; %s build %s; %s; %s",
		t.year or 0, t.month or 0, t.day or 0, t.hour or 0, t.minute or 0, t.second or 0,
		tostring(v.text), tostring(v.build), tostring(where), text)
end

-- Appends the entry through files (exists, getSize, rename, delete, open,
-- kFileAppend). Returns the entry, or nil when it could not be made.
function errlog.write(files, where, message, time)
	local ok, entry = pcall(errlog.entry, where, message, time)
	if not ok then return nil end
	pcall(function()
		local size = files.getSize(errlog.path)
		if size and size > errlog.maxBytes then
			if files.exists(errlog.older) then files.delete(errlog.older) end
			files.rename(errlog.path, errlog.older)
		end
		local f = files.open(errlog.path, files.kFileAppend)
		if f then
			f:write(entry .. "\n")
			f:close()
		end
	end)
	return entry
end

tw.errlog = errlog
