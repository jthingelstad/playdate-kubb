import "device/feedback"

test("power and release have distinct verdicts in the crank guide", function()
	local verdict = tw.feedback.verdict
	expect.eq(verdict { powerV = 0, releaseV = 0, steady = true }, "POWER ON  ON TIME  STEADY")
	expect.eq(verdict { powerV = -1, releaseV = 1 }, "SHORT  HIGH  SHAKY")
	expect.eq(verdict { powerV = 1, releaseV = -1 }, "LONG  LOW  SHAKY")
end)
