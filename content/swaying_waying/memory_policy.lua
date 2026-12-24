local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local assert = _tl_compat and _tl_compat.assert or assert
local math = _tl_compat and _tl_compat.math or math
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua")

local modes = { "Low", "Standard", "High" }
local DEFAULT_INDEX = 2
local budgets = {
	Low = {
		carriages = math.max(1, math.floor(constants.MAX_RUNTIME_VEHICLE_STATES / 4)),
		retention = 10000,
		sharedWaves = false,
	},
	Standard = { carriages = constants.MAX_RUNTIME_VEHICLE_STATES, retention = 60000, sharedWaves = true },
	High = { carriages = constants.MAX_RUNTIME_VEHICLE_STATES * 4, retention = 300000, sharedWaves = true },
}

local function resolveMode(mode)
	if mode == nil then
		return modes[DEFAULT_INDEX]
	end
	assert(budgets[mode] ~= nil, "Invalid memory usage preset")
	return mode
end

local function budget(mode)
	return budgets[resolveMode(mode)]
end

local module = {
	modes = modes,
	defaultIndex = DEFAULT_INDEX,
	defaultMode = modes[DEFAULT_INDEX],
	resolve = resolveMode,
	budget = budget,
}
return module
