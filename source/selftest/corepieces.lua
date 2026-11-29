-- Scenario "corepieces" (engine 1.7.0, game 1.3.0): in the game as built, with main.lua's
-- imports and device/enginetune applied, every faithful switch of the core is off, the
-- pieces and the computer's hand are the core's (device/corepieces.check), and the
-- Playdate's own tune is as it was (cpu.tune.king.step 0.3, throw.tune.halfRateM 9).
-- One frame: the title.
import "core/tw"
import "device/corepieces"
import "scenes/throw"
import "scenes/title"
import "input"

tw.selftest.scenarios.corepieces = {
	step = function(ctx)
		local why = tw.corepieces.check()
		if why then error(why, 0) end
		if tw.cpu.tune.king.step ~= 0.3 then error("cpu.tune.king.step is " .. tostring(tw.cpu.tune.king.step), 0) end
		local hr = tw.scenes.throw.tune.halfRateM
		if hr ~= 9 then error("throw.tune.halfRateM is " .. tostring(hr), 0) end
		local title = tw.scenes.title
		title.draw(title.new(tw.input.scripted({})))
		ctx:capture()
		ctx.note = "switches_off=" .. #tw.corepieces.off
		return true
	end,
}
