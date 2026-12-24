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
local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua")
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua")

local MAX_PLACEMENT_DEPTH = 8

local EMPTY_ENTRIES = {}

local function seatEntries(metadata)
	local provider = validation.asTable(metadata.seatProvider) or validation.asTable(metadata.transportVehicle)
	local entries = provider ~= nil and (provider).seats or metadata.seats
	return validation.asArray(entries) or EMPTY_ENTRIES
end

local function emitters(metadata)
	local particles = validation.asTable(metadata.particleSystem)
	if particles == nil then
		return EMPTY_ENTRIES
	end
	return validation.asArray((particles).emitters) or EMPTY_ENTRIES
end

local function cameras(metadata)
	local config = validation.asTable(metadata.cameraConfig)
	if config == nil then
		return EMPTY_ENTRIES
	end
	return validation.asArray((config).positions) or EMPTY_ENTRIES
end

local SEATS = { entries = seatEntries, field = "group" }
local EMITTERS = { entries = emitters, field = "child" }
local CAMERAS = { entries = cameras, field = "group" }
local INDEXED_ATTACHMENTS = { SEATS, EMITTERS, CAMERAS }

local function originalNodes(model)
	local lods = validation.asArray(model.lods)
	local root = lods ~= nil and nodes.lodRoot((lods)[1]) or nil
	assert(root ~= nil, "Indexed attachment needs LOD 0")
	return nodes.preorder(root)
end

local function resolveIndexed(model)
	local tree
	local names
	for _, spec in ipairs(INDEXED_ATTACHMENTS) do
		local entries = spec.entries(model.metadata)
		if spec ~= CAMERAS and entries ~= EMPTY_ENTRIES and validation.arraySize(entries) == nil then
			error("Attachments for " .. spec.field .. " must be a dense array")
		end
		for _, entry in ipairs(entries) do
			local index = type(entry) == "table" and (entry)[spec.field] or nil
			if type(index) == "number" then
				assert(validation.nonnegativeInteger(index), "Attachment index must be a nonnegative integer")
				if tree == nil then
					tree, names = originalNodes(model)
				end
				local target = (tree)[index + 1]
				if target == nil then
					error("Attachment index out of range: " .. tostring(index))
				end
				local name = nodes.name(target, "")
				if name == "" or (names)[name] ~= 1 then
					error("Indexed attachment needs a unique node name: " .. name)
				end
				(entry)[spec.field] = name
			end
		end
	end
end

local function bind(owner, field, kind, bindings)
	local target = owner[field]
	if target == nil or target == "" then
		return
	end
	assert(type(target) == "string", "Invalid model reference: " .. tostring(field))
	bindings[#bindings + 1] = { owner = owner, field = field, target = target, kind = kind }
end

local function emissionGroup(value)
	local group = validation.asTable(value)
	if group ~= nil and (group).models ~= nil and (group).locators ~= nil then
		return group
	end
	return nil
end

local function emissionArray(value, label)
	local entries = validation.asTable(value)
	local count = validation.arraySize(entries)
	assert(count ~= nil, "Random model " .. label .. " must be a dense array")
	return entries, count
end

local function emissionReferences(metadata, bindings)
	local config = validation.asTable(metadata.transformatorConfig)
	local params = config ~= nil and validation.asTable((config).params) or nil
	if params == nil or (params).randomGroups == nil then
		return
	end
	local groups = validation.asTable((params).randomGroups)
	if groups == nil then
		return
	end
	local recognized = false
	for _, entry in pairs(groups) do
		if emissionGroup(entry) ~= nil then
			recognized = true
			break
		end
	end
	if not recognized then
		return
	end
	local entries, groupCount = emissionArray(groups, "groups")
	for groupIndex = 1, groupCount do
		local group = emissionGroup(entries[groupIndex])
		if group ~= nil then
			local choices, choiceCount = emissionArray((group).models, "choices")
			local locators, count = emissionArray((group).locators, "locators")
			for index = 1, choiceCount do
				assert(
					type(choices[index]) == "string" and choices[index] ~= "",
					"Random model choices must be non-empty resource strings"
				)
			end
			if choiceCount > 0 then
				for index = 1, count do
					bind(locators, index, "emission", bindings)
				end
			end
		end
	end
end

local function arrayReferences(value, field, kind, bindings)
	local entries = validation.asArray(value)
	if entries == nil then
		return
	end
	for _, entry in ipairs(entries) do
		local owner = validation.asTable(entry)
		assert(owner ~= nil, "Model attachment entries must be tables")
		bind(owner, field, kind, bindings)
	end
end

local function cargoSeatReferences(value, bindings, seatCount)
	if value == nil then
		return
	end
	local seats = validation.asArray(value)
	assert(seats ~= nil and validation.arraySize(seats) ~= nil, "Cargo seats must be a dense array")

	if type((seats)[1]) == "table" then
		arrayReferences(seats, "group", "attachment", bindings)
		return
	end
	for _, index in ipairs(seats) do
		assert(validation.nonnegativeInteger(index), "Cargo seat indices must be nonnegative integers")
		assert(index < seatCount, "Cargo seat index out of range")
	end
end

local function placements(value, bindings, depth)
	local fields = validation.asTable(value)
	if fields == nil then
		return
	end
	assert(depth <= MAX_PLACEMENT_DEPTH, "Vehicle placements exceed the supported depth")
	local present = fields
	if present.group ~= nil then
		bind(present, "group", "placement", bindings)
	end
	for key, child in pairs(present) do
		if type(key) == "number" and type(child) == "table" then
			placements(child, bindings, depth + 1)
		end
	end
end

local function collectPlacements(metadata)
	local bindings = {}
	local rail = validation.asTable(metadata.railVehicle)
	local config = rail ~= nil and validation.asTable((rail).config) or nil
	if config ~= nil then
		placements((config).fakeBogies, bindings, 0)
	end
	return bindings
end

local function visitCargo(transport, visit)
	local compartments = validation.asArray(transport.compartments) or validation.asArray(transport.compartmentsList)
	if compartments == nil then
		return false
	end
	for _, value in ipairs(compartments) do
		local group = validation.asTable(value)
		local loads = group ~= nil and validation.asArray((group).loadConfigs) or nil
		if loads ~= nil then
			for _, loadConfig in ipairs(loads) do
				local fields = validation.asTable(loadConfig)
				local cargo = fields ~= nil and validation.asTable((fields).cargoEntry) or nil
				if cargo ~= nil and visit(cargo) then
					return true
				end
			end
		end
	end
	return false
end

local function collect(metadata)
	local bindings = collectPlacements(metadata)
	emissionReferences(metadata, bindings)
	arrayReferences(metadata.lights, "meshId", "mesh", bindings)
	arrayReferences(metadata.lightSources, "meshId", "mesh", bindings)

	local seats = seatEntries(metadata)
	if metadata.seats ~= seats then
		arrayReferences(metadata.seats, SEATS.field, "attachment", bindings)
	end
	arrayReferences(seats, SEATS.field, "attachment", bindings)
	arrayReferences(emitters(metadata), EMITTERS.field, "attachment", bindings)
	local lights = validation.asTable(metadata.lightSourceList)
	if lights ~= nil then
		arrayReferences((lights).lights, "meshId", "mesh", bindings)
	end
	local labels = validation.asTable(metadata.labelList)
	if labels ~= nil then
		arrayReferences((labels).labels, "childId", "attachment", bindings)
	end
	local indicator = validation.asTable(metadata.loadIndicator)
	if indicator ~= nil then
		local present = indicator
		arrayReferences(present.slots, "childId", "attachment", bindings)
		local configs = validation.asTable(present.configs)
		if configs ~= nil then
			for _, entry in pairs(configs) do
				local fields = validation.asTable(entry)
				local bay = fields ~= nil and validation.asTable((fields).cargoBay) or nil
				if bay ~= nil then
					bind(bay, "childId", "attachment", bindings)
				end
			end
		end
	end
	local transport = validation.asTable(metadata.transportVehicle)
	if transport ~= nil then
		visitCargo(transport, function(cargo)
			cargoSeatReferences(cargo.seats, bindings, #seats)
			return false
		end)
	end
	return bindings
end

local function targetFor(binding, targets)
	if binding.kind == "placement" then
		return targets.placements[binding.target]
	elseif binding.kind == "mesh" then
		return targets.meshes[binding.target]
	end
	return targets.attachments[binding.target]
end

local function hasReferences(bindings, targets)
	for _, binding in ipairs(bindings) do
		if targetFor(binding, targets) ~= nil then
			return true
		end
	end
	return false
end

local function retarget(bindings, targets)
	for _, binding in ipairs(bindings) do
		local target = targetFor(binding, targets)
		if target ~= nil then
			binding.owner[binding.field] = target
		end
	end
end

local function validate(bindings, targets, original, prepared)
	for _, binding in ipairs(bindings) do
		local target = targetFor(binding, targets)
		if target ~= nil then
			for root, index in pairs(original) do
				if index.names[binding.target] ~= nil then
					assert(prepared[root][target], "Prepared LOD is missing model reference: " .. target)
				end
			end
		end
	end
end

local function defaultLabels(metadata)
	local result = {}
	local labels = validation.asTable(metadata.labelList)
	local entries = labels ~= nil and validation.asArray((labels).labels) or nil
	for _, label in ipairs(entries or {}) do
		if type(label) == "table" and (label).childId == "" then
			result[#result + 1] = label
		end
	end
	return result
end

local module = {
	seats = seatEntries,
	visitCargo = visitCargo,
	resolveIndexed = resolveIndexed,
	placements = collectPlacements,
	collect = collect,
	hasReferences = hasReferences,
	retarget = retarget,
	validate = validate,
	defaultLabels = defaultLabels,
}
return module
