-- Scenario "aim-halfrate-odd": "aim-halfrate" with the d-pad held from a frame earlier,
-- so its release frame is the other kind (selftest/aim-halfrate.lua).
import "selftest/aim-halfrate"

tw.selftest.scenarios["aim-halfrate-odd"] = tw.selftest.halfRateScenario(1, true)
