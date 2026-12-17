-- The crank sets power and a timed press still changes height on Playdate.
-- Share these labels between the tutorial and the result strip.
import "core/tw"

local feedback = {
	power = { [-2] = "SLOW", [-1] = "SHORT", [0] = "POWER ON", [1] = "LONG" },
	release = { [-1] = "LOW", [0] = "ON TIME", [1] = "HIGH" },
}

function feedback.verdict(h)
	return feedback.power[h.powerV] .. "  " .. feedback.release[h.releaseV] .. "  "
		.. (h.steady and "STEADY" or "SHAKY")
end

tw.feedback = feedback
