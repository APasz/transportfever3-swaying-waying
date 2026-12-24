local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local assert = _tl_compat and _tl_compat.assert or assert
local math = _tl_compat and _tl_compat.math or math
local pairs = _tl_compat and _tl_compat.pairs or pairs
local string = _tl_compat and _tl_compat.string or string
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua")

local function dynamicTable(value)
	if type(value) == "table" then
		return value
	end
	return nil
end

local function optionalTable(owner, key)
	local value = owner[key]
	assert(value == nil or type(value) == "table", "Expected a table for " .. key)
	return value
end

local function dynamicArray(value)
	if type(value) == "table" then
		return value
	end
	return nil
end

local function safeNodeSuffix(name)
	return (name:gsub("[^%w_]", "_"))
end

local function finite(value)
	return type(value) == "number" and value > -math.huge and value < math.huge
end

local function nonnegative(value)
	return type(value) == "number" and value >= 0.0 and value < math.huge
end

local function validWheelbase(value)
	return type(value) == "number" and value >= constants.MIN_WHEELBASE and value <= constants.MAX_WHEELBASE
end

local function nonnegativeInteger(value)
	return nonnegative(value) and value % 1 == 0
end

local function positiveInteger(value)
	if nonnegativeInteger(value) and value > 0 then
		return value
	end
	return nil
end

local function denseArraySize(value)
	if type(value) ~= "table" then
		return nil
	end
	local count, highest = 0, 0
	for key in pairs(value) do
		local index = positiveInteger(key)
		if index == nil then
			return nil
		end
		count = count + 1
		if index > highest then
			highest = index
		end
	end
	return highest == count and count or nil
end

local function clamp(value, minimum, maximum)
	if value ~= value or value <= minimum then
		return minimum
	elseif value >= maximum then
		return maximum
	end
	return value
end

local module = {
	asTable = dynamicTable,
	optionalTable = optionalTable,
	clamp = clamp,
	asArray = dynamicArray,
	nodeSuffix = safeNodeSuffix,
	finite = finite,
	nonnegative = nonnegative,
	nonnegativeInteger = nonnegativeInteger,
	wheelbase = validWheelbase,
	positiveInteger = positiveInteger,
	arraySize = denseArraySize,
}
return module
