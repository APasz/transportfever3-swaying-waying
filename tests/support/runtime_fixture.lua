local function motionSettings(overrides)
	local settings = {
		rollIntensity = 1.0,
		pitchIntensity = 1.0,
		heaveIntensity = 1.0,
		curveLeanIntensity = 1.0,
		modelAxisSign = 1.0,
		profile = "DEFAULT",
		secondaryMotionEnabled = true,
	}
	if overrides then
		for key, value in pairs(overrides) do
			assert(settings[key] ~= nil, "Unknown motion setting: " .. key)
			settings[key] = value
		end
	end
	return settings
end

local function model(harness, modelFile, settings)
	local constants = harness.require("apasz_swaying_waying::/swaying_waying/constants.lua")
	return {
		schema = constants.RUNTIME_SCHEMA,
		revision = 1,
		modelFile = modelFile,
		originalTransformator = "::/vehicle/train/shared/default_train.trf",
		carrier = "RAIL",
		profile = "DEFAULT",
		axisReversed = false,
		vehicleFactor = 1,
		wheelbase = 10,
		sections = {},
		settings = settings,
	}
end

return { model = model, motionSettings = motionSettings }
