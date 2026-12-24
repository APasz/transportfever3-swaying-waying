local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua") as SwayingWaying.Constants
local type DynamicTable = SwayingWaying.RawTable

local function dynamicTable(value: any): DynamicTable | nil
    if type(value) == "table" then
        return value as DynamicTable
    end
    return nil
end

local function optionalTable(owner: DynamicTable, key: string): DynamicTable | nil
    local value = owner[key]
    assert(value == nil or type(value) == "table", "Expected a table for " .. key)
    return value as DynamicTable | nil
end

local function dynamicArray(value: any): {any} | nil
    if type(value) == "table" then
        return value as {any}
    end
    return nil
end

local function safeNodeSuffix(name: string): string
    return (name:gsub("[^%w_]", "_"))
end

local function finite(value: any): boolean
    return type(value) == "number" and (value as number) > -math.huge and (value as number) < math.huge
end

local function nonnegative(value: any): boolean
    return type(value) == "number"
        and (value as number) >= 0.0
        and (value as number) < math.huge
end

local function validWheelbase(value: any): boolean
    return type(value) == "number"
        and (value as number) >= constants.MIN_WHEELBASE
        and (value as number) <= constants.MAX_WHEELBASE
end

local function nonnegativeInteger(value: any): boolean
    return nonnegative(value) and (value as number) % 1 == 0
end

local function positiveInteger(value: any): integer | nil
    if nonnegativeInteger(value) and (value as number) > 0 then
        return value as integer
    end
    return nil
end

local function denseArraySize(value: any): integer | nil
    if type(value) ~= "table" then return nil end
    local count, highest = 0, 0
    for key in pairs(value as DynamicTable) do
        local index = positiveInteger(key)
        if index == nil then return nil end
        count = count + 1
        if index > highest then highest = index end
    end
    return highest == count and count or nil
end

local function clamp(value: number, minimum: number, maximum: number): number
    if value ~= value or value <= minimum then
        return minimum
    elseif value >= maximum then
        return maximum
    end
    return value
end

local module: SwayingWaying.Values = {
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
