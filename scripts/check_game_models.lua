local manifest = dofile(assert(arg[1], "Expected model-check manifest"))
local harness = dofile("tests/support/harness.lua").new()
harness.overrides["apasz_swaying_waying::/swaying_waying/logging_config.lua"] = manifest.verbose
math.pow = math.pow or function(base, exponent)
	return base ^ exponent
end
local requireResource = dofile("tests/support/resource_loader.lua").new(manifest.roots, harness.require)
harness.setLoader(requireResource)
local modifier = harness.require("apasz_swaying_waying::/swaying_waying/model_modifier.lua")
local constants = harness.require("apasz_swaying_waying::/swaying_waying/constants.lua")
local transaction = harness.require("apasz_swaying_waying::/swaying_waying/model_transaction.lua")
local allModParams = {}
for namespace in pairs(manifest.roots) do
	allModParams[namespace] = {}
end
modifier.configure(allModParams)
local nodes = harness.require("apasz_swaying_waying::/swaying_waying/model_nodes.lua")
local policy = harness.require("apasz_swaying_waying::/swaying_waying/model_policy.lua")
local compatibility = harness.require("apasz_swaying_waying::/swaying_waying/model_compatibility.lua")
local settings = harness.require("apasz_swaying_waying::/swaying_waying/settings.lua").resolve({ intensity = 1 })
local visuals = dofile("tests/support/model_visuals.lua")
local adapted, skipped, failed, nonRail, optedOut, cameraOnly, authored = 0, 0, 0, 0, 0, 0, 0

local function runtimeConfig(model)
	local config = model.metadata.transformatorConfig
	local params = config and config.params
	return params and params[constants.RUNTIME_PARAM]
end

local function checkRailModel(resource, model)
	nodes.validate(model)
	local previous = runtimeConfig(model)
	local originalVisuals = visuals.snapshot(model)
	modifier.modify(resource, model, settings, manifest.verbose)
	visuals.validate(originalVisuals, visuals.snapshot(model), resource)
	local runtime = runtimeConfig(model)
	if runtime and not previous then
		assert(runtime.modelFile == resource, "Runtime configuration belongs to another model")
		nodes.validate(model)
		compatibility.validate(resource, model)
		adapted = adapted + 1
		return "Adapted"
	end
	local vehicleSettings = policy.vehicleSettings(resource, model.metadata, 1)
	if vehicleSettings == nil or (not vehicleSettings.swayEnabled and not vehicleSettings.cameraEnabled) then
		optedOut = optedOut + 1
		return "Opted out"
	elseif not vehicleSettings.swayEnabled then
		cameraOnly = cameraOnly + 1
		return "Camera-only (sway disabled by author)"
	elseif policy.authoredSway(model, model.metadata.transformatorConfig) then
		authored = authored + 1
		return "Author-owned suspension"
	end
	skipped = skipped + 1
	return "Skipped"
end

local function checkModel(resource)
	local model = requireResource(resource)
	assert(type(model) == "table", "Model must export a data() table")
	if not model.metadata or not policy.carrier(model.metadata) then
		nonRail = nonRail + 1
		return "Not rail"
	end
	-- Several resources can import the same model or share its subtrees.
	-- Never leave this check's edits in the loader's cache.
	local result
	transaction.run(model, function(draft)
		result = checkRailModel(resource, draft)
		return false
	end)
	return result
end

for _, resource in ipairs(manifest.resources) do
	local messageStart, warningStart, verboseStart = #harness.messages, #harness.warnings, #harness.verbose
	local succeeded, result = pcall(checkModel, resource)
	if not succeeded then
		failed = failed + 1
		print("Failed: " .. resource .. ": " .. tostring(result))
	elseif manifest.author or manifest.verbose or result == "Skipped" then
		print(result .. ": " .. resource)
	end
	for index = warningStart + 1, #harness.warnings do
		print(harness.warnings[index])
	end
	if manifest.verbose then
		for index = messageStart + 1, #harness.messages do
			print(harness.messages[index])
		end
		for index = verboseStart + 1, #harness.verbose do
			print(harness.verbose[index])
		end
	end
end
print(
	string.format(
		"Models: %d adapted; %d opted out; %d skipped; %d failed; %d non-rail; %d camera-only; %d author-owned",
		adapted,
		optedOut,
		skipped,
		failed,
		nonRail,
		cameraOnly,
		authored
	)
)
if
	failed > 0
	or (adapted + skipped + optedOut + cameraOnly + authored == 0)
	or (manifest.strict and (skipped > 0 or #harness.warnings > 0))
then
	os.exit(1)
end
