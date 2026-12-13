local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local assert = _tl_compat and _tl_compat.assert or assert
local ipairs = _tl_compat and _tl_compat.ipairs or ipairs
local pairs = _tl_compat and _tl_compat.pairs or pairs
local pcall = _tl_compat and _tl_compat.pcall or pcall
local string = _tl_compat and _tl_compat.string or string
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua")
local logger = ug_require("apasz_swaying_waying::/swaying_waying/logger.lua")
local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua")
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua")
local dynamicTable = validation.asTable
local dynamicArray = validation.asArray

local MID_CENTURY_BOXCAR = "mid_century_boxcars::/waggon/tmbh/mid_century_boxcar_rndm.mdl"
local MID_CENTURY_AXLE_ALIASES = {
	["front b1 w1"] = "front b2 w3",
	["front b1 w2"] = "front b2 w4",
	["rear b2 w3"] = "rear b1 w1",
	["rear b2 w4"] = "rear b1 w2",
}

local WEATHER_MOD_ID = "just_more_weather_1"
local SNOW_POWDER_MODULE = WEATHER_MOD_ID .. "::/jmw/neige_poudre.lua"

local REAL_TRACK_CANT_REST_PREFIX = "devers_rest"

local REAL_TRACK_CANT_CORE = "devers_1::/vehicle/train/devers/devers_core.lua"

local CAYDE_CANT_TRANSFORMATORS = {
	["cayde_devers_1::/cayde_devers/train/cant_train.trf"] = true,
	["cayde_devers_1::/cayde_devers/train/cant_tilting.trf"] = true,
	["cayde_devers_1::/cayde_devers/train/cant_any.trf"] = true,
}

local enabledMods = {}
local snowPowderChecked = false

local snowPowderAdapter = nil

local PRR_NAMESPACE = "PRR_B6sab_1::/"

local function indexedNodes(root)
	local result = {}
	local function visit(node)
		result[#result + 1] = node
		for _, child in ipairs(node.children or {}) do
			visit(child)
		end
	end
	visit(root)
	return result
end

local function valveGear(fileName, model)
	if fileName:sub(1, #PRR_NAMESPACE) ~= PRR_NAMESPACE then
		return nil
	end
	local metadata = dynamicTable(model.metadata)
	local config = metadata ~= nil and dynamicTable((metadata).transformatorConfig) or nil
	local params = config ~= nil and dynamicTable((config).params) or nil
	if params == nil then
		return nil
	end
	local value = (params).valveGear
	local gear = dynamicTable(value)
	assert(value == nil or gear ~= nil, "Invalid PRR valve-gear configuration")
	return gear
end

local function validateLodCache(model, value)
	local lods = model.lods
	local cached = dynamicArray(value)
	assert(cached ~= nil and validation.arraySize(cached) ~= nil, "Invalid PRR valve-gear LOD cache")
	for index, entryValue in ipairs(cached) do
		local entry = dynamicTable(entryValue)
		assert(entry ~= nil, "Invalid PRR valve-gear LOD entry")
		assert(lods[index] ~= nil, "PRR valve-gear cache references a missing LOD")
		local tree = indexedNodes(lods[index].node)
		assert((entry).count == #tree, "PRR valve-gear node count does not match the prepared hierarchy")
		local parts = dynamicTable((entry).parts)
		assert(parts ~= nil, "Invalid PRR valve-gear part cache")
		for key, partValue in pairs(parts) do
			local part = dynamicTable(partValue)
			assert(type(key) == "string" and part ~= nil, "Invalid PRR valve-gear part cache")
			local order = (part).index
			assert(
				validation.nonnegative(order) and order % 1 == 0 and tree[order + 1] ~= nil,
				"Invalid PRR valve-gear node index"
			)
		end
	end
	return cached
end

local function validateIndexedParts(fileName, model)
	local gear = valveGear(fileName, model)
	if gear ~= nil then
		nodes.validate(model)
		validateLodCache(model, (gear).lods)
	end
end

local function captureIndexedParts(fileName, model)
	local gear = valveGear(fileName, model)
	if gear == nil then
		return nil
	end
	nodes.validate(model)
	local cached = validateLodCache(model, (gear).lods)
	local names = {}
	local targets = {}
	for index, entry in ipairs(cached) do
		local tree = indexedNodes((model.lods)[index].node)
		targets[index] = {}
		for key, part in pairs(entry.parts) do
			local target = tree[part.index + 1]
			local name = target.name
			assert(name ~= nil and name ~= "", "PRR valve-gear parts need named anchors")
			assert(names[key] == nil or names[key] == name, "PRR valve-gear part names differ across LODs")
			names[key] = name
			targets[index][key] = target
		end
	end
	local builder = ug_require(PRR_NAMESPACE .. "scripts/valvegear_util.lua")
	assert(
		type(builder) == "table" and type(builder.buildLodTables) == "function",
		"PRR valve-gear hierarchy adapter is unavailable"
	)
	return function(prepared)
		local refreshed = validateLodCache(prepared, builder.buildLodTables(prepared.lods, names, #cached))
		assert(#refreshed == #cached, "PRR valve-gear adapter changed the active LOD count")
		for index, original in ipairs(cached) do
			local tree = indexedNodes((prepared.lods)[index].node)
			for key in pairs(original.parts) do
				local part = refreshed[index].parts[key]
				assert(
					part ~= nil and tree[part.index + 1] == targets[index][key],
					"PRR valve-gear adapter lost or changed a scripted part: " .. key
				)
			end
		end
		(valveGear(fileName, prepared)).lods = refreshed
	end
end

local function isModEnabled(modId)
	return enabledMods[modId] == true
end

local function configure(allModParams)
	enabledMods = {}
	if allModParams ~= nil then
		for modId in pairs(allModParams) do
			enabledMods[modId] = true
		end
	end
	snowPowderChecked = false
	snowPowderAdapter = nil
end

local function applySnowPowderCompatibility(fileName, model)
	if not isModEnabled(WEATHER_MOD_ID) then
		return
	end
	if not snowPowderChecked then
		snowPowderChecked = true
		local loaded, candidate = pcall(ug_require, SNOW_POWDER_MODULE)
		local module = loaded and dynamicTable(candidate) or nil
		local adapter = module ~= nil and (module).addToModel or nil
		if type(adapter) == "function" then
			snowPowderAdapter = adapter
		elseif module ~= nil then
			logger.warnOnce(
				"snow-powder-adapter-unavailable",
				"Realistic Environment Pro snow-powder module does not expose addToModel; compatibility adapter unavailable for "
					.. fileName
			)
		elseif not loaded then
			logger.debug("Optional Realistic Environment Pro snow-powder module unavailable: " .. tostring(candidate))
		end
	end
	if snowPowderAdapter == nil then
		return
	end
	local succeeded, failure = pcall(snowPowderAdapter, model)

	if not succeeded then
		error(
			"Could not apply Realistic Environment Pro snow-powder compatibility to "
				.. fileName
				.. ": "
				.. tostring(failure)
		)
	end
end

local REAL_TRACK_CANT_TRANSFORMATORS = {
	["devers_1::/vehicle/train/devers/devers_train.trf"] = true,
	["devers_1::/vehicle/train/devers/devers_tilting.trf"] = true,
	["devers_1::/vehicle/train/devers/devers_tram.trf"] = true,
	["devers_1::/vehicle/train/devers/devers_any.trf"] = true,
}

local DIRECT_TRANSFORMATORS = {
	["devers_1::/vehicle/train/devers/devers_train.trf"] = true,
	["devers_1::/vehicle/train/devers/devers_tilting.trf"] = true,
	["devers_1::/vehicle/train/devers/devers_tram.trf"] = true,
}

local function normalizedTransformatorName(name)
	return (name:gsub("^::/", "/"))
end

local native = {
	train = { name = "::/vehicle/train/shared/default_train.trf", wrapper = constants.TRAIN_TRANSFORMATOR },
	tilting = { name = "::/vehicle/train/shared/tilting_train.trf", wrapper = constants.TILTING_TRANSFORMATOR },
	tram = { name = "::/vehicle/tram/shared/default_tram.trf", wrapper = constants.TRAM_TRANSFORMATOR },
}
local wrappers = {}
for _, definition in pairs(native) do
	local normalized = normalizedTransformatorName(definition.name)
	local sharedName = "::shared/" .. assert(definition.name:match("/shared/(.+)$"))
	wrappers[normalized] = definition.wrapper
	wrappers[sharedName] = definition.wrapper
	DIRECT_TRANSFORMATORS[normalized] = true
	DIRECT_TRANSFORMATORS[sharedName] = true
end

local function wrapperFor(name)
	return wrappers[normalizedTransformatorName(name)] or constants.ANY_TRANSFORMATOR
end

local function defaultFor(carrier)
	return carrier == "TRAM" and native.tram.name or native.train.name
end

local function usesDirectTransformator(name)
	if name == nil then
		return true
	end
	return type(name) == "string" and DIRECT_TRANSFORMATORS[normalizedTransformatorName(name)] == true
end

local function collectRestPoses(node, parentTransform, poses, nodeIndex)
	local transform = nodes.multiply(parentTransform, nodes.transform(node))

	poses[nodeIndex] = transform
	local nextIndex = nodeIndex + 1
	local children = node.children
	if children ~= nil then
		for _, child in ipairs(children) do
			nextIndex = collectRestPoses(child, transform, poses, nextIndex)
		end
	end
	return nextIndex
end

local function clearRealTrackCantRest(params)
	local keys = {}
	for key in pairs(params) do
		if type(key) == "string" and (key):match("^" .. REAL_TRACK_CANT_REST_PREFIX .. "%d+$") then
			keys[#keys + 1] = key
		end
	end
	for _, key in ipairs(keys) do
		params[key] = nil
	end
end

local function refreshRealTrackCantRest(fileName, model, originalTransformator, params)
	if not REAL_TRACK_CANT_TRANSFORMATORS[originalTransformator] then
		return
	end

	local loaded, coreValue = pcall(ug_require, REAL_TRACK_CANT_CORE)
	local coreTable = loaded and dynamicTable(coreValue) or nil
	local encodeValue = coreTable ~= nil and (coreTable).encodeRest or nil
	if type(encodeValue) ~= "function" then
		clearRealTrackCantRest(params)
		local reason = loaded and "missing encodeRest function" or tostring(coreValue)
		logger.warnOnce(
			"real-track-cant-core:" .. fileName,
			"Could not refresh Real Track Cant placement data for "
				.. fileName
				.. ": "
				.. reason
				.. "; absolute vehicle parts will be left to its safe fallback"
		)

		return
	end

	local encodeRest = encodeValue

	local encoded = {}
	local lods = dynamicArray(model.lods)
	if lods ~= nil then
		for lodIndex, lodValue in ipairs(lods) do
			local lod = dynamicTable(lodValue)
			local root = lod ~= nil and nodes.get((lod).node) or nil
			if root ~= nil then
				local poses = {}
				local nodeCount = collectRestPoses(root, nodes.identity(0.0), poses, 0)

				local succeeded, result = pcall(encodeRest, nodeCount, poses)

				if not succeeded or type(result) ~= "string" then
					clearRealTrackCantRest(params)
					logger.warnOnce(
						"real-track-cant-rest:" .. fileName,
						"Could not encode refreshed Real Track Cant placement data for "
							.. fileName
							.. ": "
							.. tostring(result)
					)

					return
				end
				encoded[lodIndex] = result
			end
		end
	end

	clearRealTrackCantRest(params)
	for lodIndex, value in pairs(encoded) do
		params[REAL_TRACK_CANT_REST_PREFIX .. lodIndex] = value
	end
	logger.debug("Refreshed Real Track Cant placement data for " .. fileName)
end

local module = {
	capture = captureIndexedParts,
	validate = validateIndexedParts,
	configure = configure,
	isModEnabled = isModEnabled,
	wrapperFor = wrapperFor,
	defaultFor = defaultFor,
	prepare = applySnowPowderCompatibility,
	refresh = function(fileName, model, originalTransformator, params)
		assert(
			not CAYDE_CANT_TRANSFORMATORS[originalTransformator],
			"Cayde's Track Cant is incompatible with Swaying Waying; disable one of the two mods"
		)
		refreshRealTrackCantRest(fileName, model, originalTransformator, params)
	end,
	isDirect = usesDirectTransformator,
	isBodyContainer = function(name)
		return name == constants.ROOT_NODE or name == "devers_roulis"
	end,
	axleAliases = function(fileName)
		return fileName == MID_CENTURY_BOXCAR and MID_CENTURY_AXLE_ALIASES or nil
	end,
}
return module
