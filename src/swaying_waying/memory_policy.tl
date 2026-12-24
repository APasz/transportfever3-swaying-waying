local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua") as SwayingWaying.Constants

local modes: {SwayingWaying.MemoryUsage} = { "Low", "Standard", "High" }
local DEFAULT_INDEX = 2
local budgets: {SwayingWaying.MemoryUsage: SwayingWaying.MemoryBudget} = {
    Low = { carriages = math.max(1, math.floor(constants.MAX_RUNTIME_VEHICLE_STATES / 4)), retention = 10000, sharedWaves = false },
    Standard = { carriages = constants.MAX_RUNTIME_VEHICLE_STATES, retention = 60000, sharedWaves = true },
    High = { carriages = constants.MAX_RUNTIME_VEHICLE_STATES * 4, retention = 300000, sharedWaves = true },
}

local function resolveMode(mode: SwayingWaying.MemoryUsage | nil): SwayingWaying.MemoryUsage
    if mode == nil then return modes[DEFAULT_INDEX] end
    assert(budgets[mode] ~= nil, "Invalid memory usage preset")
    return mode as SwayingWaying.MemoryUsage
end

local function budget(mode: SwayingWaying.MemoryUsage | nil): SwayingWaying.MemoryBudget
    return budgets[resolveMode(mode)]
end

local module: SwayingWaying.MemoryPolicy = {
    modes = modes, defaultIndex = DEFAULT_INDEX, defaultMode = modes[DEFAULT_INDEX],
    resolve = resolveMode, budget = budget,
}
return module
