local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local assert = _tl_compat and _tl_compat.assert or assert
local ipairs = _tl_compat and _tl_compat.ipairs or ipairs
local math = _tl_compat and _tl_compat.math or math
local pairs = _tl_compat and _tl_compat.pairs or pairs
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua")
local logger = ug_require("apasz_swaying_waying::/swaying_waying/logger.lua")
local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua")
local vehicleResponse = ug_require("apasz_swaying_waying::/swaying_waying/vehicle_response.lua")
local compatibility = ug_require("apasz_swaying_waying::/swaying_waying/model_compatibility.lua")
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua")
local references = ug_require("apasz_swaying_waying::/swaying_waying/model_references.lua")
local dynamicTable = validation.asTable
local dynamicArray = validation.asArray
local validLodDistance = validation.nonnegative
local positiveInteger = validation.positiveInteger

local authoring = ug_require("apasz_swaying_waying::/swaying_waying/model_authoring.lua")

local DEFAULT_PIVOT_HEIGHT = 0.85
local MIN_PIVOT_HEIGHT = 0.45
local MAX_PIVOT_HEIGHT = 1.25
local PIVOT_HEIGHT_RATIO = 0.2
local WHEELBASE_LENGTH_RATIO = 0.65

local MIN_SWAY_CUTOFF_DISTANCE = 350.0
local SWAY_CUTOFF_DISTANCE = 500.0
local FALLBACK_ACTIVE_LOD_COUNT = 2
local MAX_NODE_DEPTH = constants.MAX_MODEL_NODE_DEPTH

local AUTHORED_MOTION_FILES = {
	[constants.AUTHORED_SWAY_ANIMATION] = constants.BASE_TILT_ANIMATION,
	[constants.AUTHORED_TENDER_SWAY_ANIMATION] = constants.BASE_TILT_ANIMATION,
	am_lift = "ani/am_lift.ani",
	am_pitch = "ani/am_pitch.ani",
	am_roll = "ani/am_roll.ani",
}

local function carrierOf(metadata)
	local authoredCarrier = nil
	local transportCandidate = dynamicTable(metadata.transportVehicle)
	if transportCandidate ~= nil then
		authoredCarrier = (transportCandidate).carrier
	end
	if type(metadata.railVehicle) == "table" then
		if authoredCarrier == "TRAM" then
			return "TRAM"
		end
		return "RAIL"
	end
	if authoredCarrier == "RAIL" or authoredCarrier == "TRAM" then
		return authoredCarrier
	end
	return nil
end

local function containsPassenger(values)
	local entries = dynamicArray(values)
	if entries == nil then
		return false
	end
	for _, entry in ipairs(entries) do
		if entry == "PASSENGERS" then
			return true
		end
	end
	return false
end

local function passengerLoad(cargo)
	local types = dynamicTable(cargo.cargoTypeSet)
	if types == nil then
		return false
	end
	local included = types
	return containsPassenger(included.cargoClassesIncluded) or containsPassenger(included.cargoTypesIncluded)
end

local function vehicleTags(transportVehicle)
	local result = {
		none = false,
		onlyCamera = false,
		noCamera = false,
		rougher = false,
		smoother = false,
		quick = false,
		slow = false,
	}
	local tags = dynamicArray(transportVehicle.filterTags)
	if tags == nil then
		return result
	end
	for _, value in ipairs(tags) do
		if value == constants.NONE_TAG then
			result.none = true
		elseif value == constants.ONLY_CAMERA_TAG then
			result.onlyCamera = true
		elseif value == constants.NO_CAMERA_TAG then
			result.noCamera = true
		elseif value == constants.ROUGHER_TAG then
			result.rougher = true
		elseif value == constants.SMOOTHER_TAG then
			result.smoother = true
		elseif value == constants.QUICK_TAG then
			result.quick = true
		elseif value == constants.SLOW_TAG then
			result.slow = true
		end
	end
	return result
end

local function authoredVehicleFactor(fileName, tags)
	if tags.rougher and tags.smoother then
		logger.warnOnce(
			"vehicle-response-conflict:" .. fileName,
			"Ignoring conflicting swaying_waying_rougher and " .. "swaying_waying_smoother tags on " .. fileName
		)

		return 1.0
	elseif tags.rougher then
		return constants.ROUGH_FACTOR
	elseif tags.smoother then
		return constants.SMOOTH_FACTOR
	end
	return 1.0
end

local function authoredMotionProfile(fileName, tags)
	if tags.quick and tags.slow then
		logger.warnOnce(
			"vehicle-profile-conflict:" .. fileName,
			"Ignoring conflicting swaying_waying_quick and " .. "swaying_waying_slow tags on " .. fileName
		)

		return "DEFAULT"
	elseif tags.quick then
		return "QUICK"
	elseif tags.slow then
		return "SLOW"
	end
	return "DEFAULT"
end

local function vehicleMotionSettings(fileName, metadata, vehicleVariation)
	local transportVehicle = dynamicTable(metadata.transportVehicle)
	if transportVehicle == nil then
		return {
			swayEnabled = true,
			cameraEnabled = true,
			swayFactor = 1.0,
			profile = "DEFAULT",
		}
	end
	local presentTransportVehicle = transportVehicle
	local tags = vehicleTags(presentTransportVehicle)
	if tags.none then
		return nil
	end
	if tags.onlyCamera then
		return { swayEnabled = false, cameraEnabled = not tags.noCamera, swayFactor = 1.0, profile = "DEFAULT" }
	end
	local automaticFactor = 1.0
	if vehicleVariation > 0.0 then
		automaticFactor = vehicleResponse.comfortFactor(
			presentTransportVehicle.comfortFactor,
			references.visitCargo(presentTransportVehicle, passengerLoad)
		)

		if vehicleVariation ~= 1.0 then
			automaticFactor = vehicleResponse.scaleFromNeutral(automaticFactor, vehicleVariation)
		end
	end
	return {
		swayEnabled = true,
		cameraEnabled = not tags.noCamera,
		swayFactor = automaticFactor * authoredVehicleFactor(fileName, tags),
		profile = authoredMotionProfile(fileName, tags),
	}
end

local function animationFile(value)
	local animation = dynamicTable(value)
	if animation == nil or (animation).type ~= "FILE_REF" then
		return nil
	end
	local params = dynamicTable((animation).params)
	local id = params ~= nil and (params).id or nil
	return type(id) == "string" and id or nil
end

local function hasAuthoredMotion(value, channels, depth)
	local candidate = dynamicTable(value)
	if candidate == nil or depth > MAX_NODE_DEPTH then
		return false
	end
	local node = candidate
	local animations = dynamicTable(node.animations)
	if animations ~= nil then
		for name, animation in pairs(animations) do
			local file = AUTHORED_MOTION_FILES[name]
			if file ~= nil and animationFile(animation) == file then
				channels[name] = true
				if
					(channels[constants.AUTHORED_SWAY_ANIMATION] and channels[constants.AUTHORED_TENDER_SWAY_ANIMATION])
					or (channels.am_lift and channels.am_pitch and channels.am_roll)
				then
					return true
				end
			end
		end
	end
	local children = node.children
	if children ~= nil then
		for _, child in ipairs(children) do
			if hasAuthoredMotion(child, channels, depth + 1) then
				return true
			end
		end
	end
	return false
end

local function activeLodCount(lods, transformatorConfig)
	if transformatorConfig == nil then
		return #lods
	end
	local skipFromLod = positiveInteger((transformatorConfig).skipFromLod)

	if skipFromLod == nil then
		return #lods
	end
	return math.min(#lods, skipFromLod)
end

local function distanceLodCount(fileName, lods)
	local closestCount = #lods
	local closestDifference = math.huge
	local previousEnd = 0.0
	for lodIndex, lodValue in ipairs(lods) do
		local lod = dynamicTable(lodValue)
		local visibleTo = nil
		if lod ~= nil then
			visibleTo = (lod).visibleTo
		end
		if visibleTo == nil then
			logger.debug(
				"Using legacy sway LOD selection on " .. fileName .. ": missing visibleTo for LOD " .. (lodIndex - 1)
			)

			return nil
		end
		if not validLodDistance(visibleTo) or visibleTo < previousEnd then
			logger.warnOnce(
				"lod-distance:" .. fileName,
				"Using legacy sway LOD selection on "
					.. fileName
					.. ": invalid or unordered visibleTo for LOD "
					.. (lodIndex - 1)
			)

			return nil
		end
		local distance = visibleTo
		local difference = math.abs(distance - SWAY_CUTOFF_DISTANCE)
		if distance >= MIN_SWAY_CUTOFF_DISTANCE and difference < closestDifference then
			closestCount = lodIndex
			closestDifference = difference
		end
		previousEnd = distance
	end
	return closestCount
end

local function injectionLodCount(fileName, lods, transformatorConfig, options, originalTransformator)
	if options.skipFromLod ~= nil then
		return options.skipFromLod, activeLodCount(lods, transformatorConfig)
	end
	local distanceCount = distanceLodCount(fileName, lods)
	local defaultCount = distanceCount or math.min(#lods, FALLBACK_ACTIVE_LOD_COUNT)
	if transformatorConfig == nil then
		return defaultCount, nil
	end
	local rawInherited = (transformatorConfig).skipFromLod
	if rawInherited == nil then
		return distanceCount or #lods, distanceCount ~= nil and #lods or nil
	end
	local inherited = positiveInteger(rawInherited)
	if inherited == nil then
		logger.warnOnce("inherited-lod:" .. fileName, "Replacing invalid inherited skipFromLod on " .. fileName)

		return distanceCount or #lods, #lods
	end
	local inheritedCount = math.min(#lods, inherited)
	if compatibility.isDirect(originalTransformator) then
		return distanceCount or math.max(defaultCount, inheritedCount), inherited
	end
	return math.min(distanceCount or #lods, inheritedCount), inherited
end

local function transformatorName(config)
	if config == nil then
		return nil
	end
	local transformator = validation.optionalTable(config, "transformator")
	if transformator == nil then
		return nil
	end
	local name = (transformator).name
	assert(name == nil or type(name) == "string", "Expected a string for transformator.name")
	if name == "" then
		return nil
	end
	return name
end

local function hasAuthoredSwayAnimations(model, transformatorConfig)
	local name = transformatorName(transformatorConfig)
	if name == nil or compatibility.isDirect(name) then
		return false
	end
	local lodsCandidate = dynamicArray(model.lods)
	if lodsCandidate == nil then
		return false
	end
	local lods = lodsCandidate
	local activeCount = activeLodCount(lods, transformatorConfig)
	if activeCount == 0 then
		return false
	end
	for lodIndex = 1, activeCount do
		local root = nodes.lodRoot(lods[lodIndex])
		if root == nil or not hasAuthoredMotion(root, {}, 0) then
			return false
		end
	end
	return true
end

local function modelAxisSignFor(lods)
	for _, lodValue in ipairs(lods) do
		local root = nodes.lodRoot(lodValue)
		if root ~= nil then
			return nodes.transform(root)[1] < 0 and -1.0 or 1.0
		end
	end
	return 1.0
end

local function boundsFrom(value)
	local candidate = dynamicTable(value)
	if candidate == nil then
		return nil, nil
	end
	local bounds = candidate
	return dynamicArray(bounds.bbMin), dynamicArray(bounds.bbMax)
end

local function modelBounds(model)
	local metadata = dynamicTable(model.metadata)
	if metadata ~= nil then
		local minimum, maximum = boundsFrom((metadata).extent)
		if minimum ~= nil and maximum ~= nil then
			return minimum, maximum
		end
	end
	return boundsFrom(model.boundingInfo)
end

local function axisExtent(model, axis)
	local minimum, maximum = modelBounds(model)
	if minimum == nil or maximum == nil then
		return nil, nil
	end
	local first = tonumber((minimum)[axis])
	local last = tonumber((maximum)[axis])
	if not validation.finite(first) or not validation.finite(last) or last <= first then
		return nil, nil
	end
	local span = last - first
	if not validation.finite(span) then
		return nil, nil
	end
	return first, span
end

local function pivotHeight(model)
	local base, height = axisExtent(model, 3)
	if base == nil or height == nil then
		return DEFAULT_PIVOT_HEIGHT
	end
	return validation.clamp(base + height * PIVOT_HEIGHT_RATIO, MIN_PIVOT_HEIGHT, MAX_PIVOT_HEIGHT)
end

local function railVehicleConfig(metadata)
	local railVehicle = dynamicTable(metadata.railVehicle)
	if railVehicle == nil then
		return nil
	end
	return dynamicTable((railVehicle).config)
end

local function vehiclePlacementData(bindings)
	local result = { groups = {}, extents = {} }
	for _, binding in ipairs(bindings) do
		if binding.kind == "placement" then
			local group = binding.target
			result.groups[group] = true
			local position = binding.owner.position
			if validation.finite(position) then
				local extent = result.extents[group]
				if extent == nil then
					result.extents[group] = { minimum = position, maximum = position, count = 1 }
				else
					local present = extent
					present.minimum = math.min(present.minimum, position)
					present.maximum = math.max(present.maximum, position)
					present.count = present.count + 1
				end
			end
		end
	end
	return result
end

local function extentWheelbase(extent)
	if extent == nil then
		return nil
	end
	local present = extent
	local span = present.maximum - present.minimum
	if present.count < 2 or not validation.finite(span) or span < constants.MIN_WHEELBASE then
		return nil
	end
	return math.min(span, constants.MAX_WHEELBASE)
end

local function inferredWheelbase(model, placement, group)
	if group ~= nil then
		local grouped = extentWheelbase(placement.extents[group])
		if grouped ~= nil then
			return grouped
		end
	else
		local representative = 0.0
		for _, extent in pairs(placement.extents) do
			local wheelbase = extentWheelbase(extent)
			if wheelbase ~= nil then
				representative = math.max(representative, wheelbase)
			end
		end
		if representative > 0.0 then
			return representative
		end
	end

	local _, length = axisExtent(model, 1)
	if length == nil then
		return constants.DEFAULT_WHEELBASE
	end
	return validation.clamp(length * WHEELBASE_LENGTH_RATIO, constants.MIN_WHEELBASE, constants.MAX_WHEELBASE)
end

local function axleNames(metadata, fileName)
	local names = {}
	local config = railVehicleConfig(metadata)
	if config == nil then
		return names
	end
	local axles = dynamicArray((config).axles)
	if axles ~= nil then
		for _, name in ipairs(axles) do
			if type(name) == "string" then
				names[name] = true
			end
		end
	end
	local aliases = compatibility.axleAliases(fileName)
	if aliases ~= nil then
		for alias, original in pairs(aliases) do
			if names[original] then
				names[alias] = true
			end
		end
	end
	return names
end

local module = {
	options = authoring.options,
	carrier = carrierOf,
	vehicleSettings = vehicleMotionSettings,
	lodCount = injectionLodCount,
	transformatorName = transformatorName,
	authoredSway = hasAuthoredSwayAnimations,
	axisSign = modelAxisSignFor,
	pivot = pivotHeight,
	wheelbase = inferredWheelbase,
	placement = vehiclePlacementData,
	axles = axleNames,
	animationFile = animationFile,
}
return module
