local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua") as SwayingWaying.Values
local type RawTable = SwayingWaying.RawTable
local type Binding = SwayingWaying.ModelReference
local MAX_PLACEMENT_DEPTH = 8

local function bind(owner: RawTable, field: string | integer, kind: SwayingWaying.ReferenceKind, bindings: {Binding})
    local target = owner[field]
    if target == nil or target == "" then
        return
    end
    assert(type(target) == "string", "Invalid model reference: " .. tostring(field))
    bindings[#bindings + 1] = { owner = owner, field = field, target = target as string, kind = kind }
end

local function emissionGroup(value: any): RawTable | nil
    local group = validation.asTable(value)
    if group ~= nil and (group as RawTable).models ~= nil and (group as RawTable).locators ~= nil then
        return group
    end
    return nil
end

local function emissionArray(value: any, label: string): RawTable, integer
    local entries = validation.asTable(value)
    local count = entries ~= nil and validation.arraySize(entries as RawTable) or nil
    assert(count ~= nil, "Random model " .. label .. " must be a dense array")
    return entries as RawTable, count as integer
end

local function emissionReferences(metadata: RawTable, bindings: {Binding})
    local config = validation.asTable(metadata.transformatorConfig)
    local params = config ~= nil and validation.asTable((config as RawTable).params) or nil
    if params == nil or (params as RawTable).randomGroups == nil then
        return
    end
    local groups = validation.asTable((params as RawTable).randomGroups)
    if groups == nil then
        return
    end
    local recognized = false
    for _, entry in pairs(groups as RawTable) do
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
            local choices, choiceCount = emissionArray((group as RawTable).models, "choices")
            local locators, count = emissionArray((group as RawTable).locators, "locators")
            for index = 1, choiceCount do
                assert(type(choices[index]) == "string" and choices[index] ~= "",
                    "Random model choices must be non-empty resource strings")
            end
            if choiceCount > 0 then
                for index = 1, count do
                    bind(locators, index, "emission", bindings)
                end
            end
        end
    end
end

local function arrayReferences(value: any, field: string, kind: SwayingWaying.ReferenceKind, bindings: {Binding})
    local entries = validation.asArray(value)
    if entries == nil then
        return
    end
    for _, entry in ipairs(entries as {any}) do
        local owner = validation.asTable(entry)
        assert(owner ~= nil, "Model attachment entries must be tables")
        bind(owner as RawTable, field, kind, bindings)
    end
end

local function placements(value: any, bindings: {Binding}, depth: integer)
    local fields = validation.asTable(value)
    if fields == nil then
        return
    end
    assert(depth <= MAX_PLACEMENT_DEPTH, "Vehicle placements exceed the supported depth")
    local present = fields as RawTable
    if present.group ~= nil then
        bind(present, "group", "placement", bindings)
    end
    for key, child in pairs(present) do
        if type(key) == "number" and type(child) == "table" then
            placements(child, bindings, depth + 1)
        end
    end
end

local function collect(metadata: RawTable): {Binding}
    local bindings: {Binding} = {}
    emissionReferences(metadata, bindings)
    arrayReferences(metadata.seats, "group", "attachment", bindings)
    arrayReferences(metadata.lights, "meshId", "mesh", bindings)
    arrayReferences(metadata.lightSources, "meshId", "mesh", bindings)
    local seats = validation.asTable(metadata.seatProvider)
    if seats ~= nil then
        arrayReferences((seats as RawTable).seats, "group", "attachment", bindings)
    end
    local lights = validation.asTable(metadata.lightSourceList)
    if lights ~= nil then
        arrayReferences((lights as RawTable).lights, "meshId", "mesh", bindings)
    end
    local labels = validation.asTable(metadata.labelList)
    if labels ~= nil then
        arrayReferences((labels as RawTable).labels, "childId", "attachment", bindings)
    end
    local particles = validation.asTable(metadata.particleSystem)
    if particles ~= nil then
        arrayReferences((particles as RawTable).emitters, "child", "attachment", bindings)
    end
    local rail = validation.asTable(metadata.railVehicle)
    local config = rail ~= nil and validation.asTable((rail as RawTable).config) or nil
    if config ~= nil then
        placements((config as RawTable).fakeBogies, bindings, 0)
    end
    local indicator = validation.asTable(metadata.loadIndicator)
    if indicator ~= nil then
        local present = indicator as RawTable
        arrayReferences(present.slots, "childId", "attachment", bindings)
        local configs = validation.asTable(present.configs)
        if configs ~= nil then
            for _, entry in pairs(configs as RawTable) do
                local fields = validation.asTable(entry)
                local bay = fields ~= nil and validation.asTable((fields as RawTable).cargoBay) or nil
                if bay ~= nil then
                    bind(bay as RawTable, "childId", "attachment", bindings)
                end
            end
        end
    end
    local transport = validation.asTable(metadata.transportVehicle)
    if transport ~= nil then
        local fields = transport as RawTable
        local compartments = validation.asArray(fields.compartments) or validation.asArray(fields.compartmentsList)
        for _, compartment in ipairs(compartments or {}) do
            local group = validation.asTable(compartment)
            local loads = group ~= nil and validation.asArray((group as RawTable).loadConfigs) or nil
            for _, loadConfig in ipairs(loads or {}) do
                local loadFields = validation.asTable(loadConfig)
                local cargo = loadFields ~= nil and validation.asTable((loadFields as RawTable).cargoEntry) or nil
                if cargo ~= nil then
                    arrayReferences((cargo as RawTable).seats, "group", "attachment", bindings)
                end
            end
        end
    end
    return bindings
end

local function targetFor(binding: Binding, targets: SwayingWaying.ReferenceTargets): string | nil
    if binding.kind == "placement" then
        return targets.placements[binding.target]
    elseif binding.kind == "mesh" then
        return targets.meshes[binding.target]
    end
    return targets.attachments[binding.target]
end

local function hasReferences(bindings: {Binding}, targets: SwayingWaying.ReferenceTargets): boolean
    for _, binding in ipairs(bindings) do
        if targetFor(binding, targets) ~= nil then
            return true
        end
    end
    return false
end

local function retarget(bindings: {Binding}, targets: SwayingWaying.ReferenceTargets)
    for _, binding in ipairs(bindings) do
        local target = targetFor(binding, targets)
        if target ~= nil then
            binding.owner[binding.field] = target
        end
    end
end

local function validate(bindings: {Binding}, targets: SwayingWaying.ReferenceTargets,
    original: {SwayingWaying.ModelNode: SwayingWaying.NodeIndex},
    prepared: {SwayingWaying.ModelNode: {string: integer}})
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

local function defaultLabels(metadata: RawTable): {RawTable}
    local result: {RawTable} = {}
    local labels = validation.asTable(metadata.labelList)
    local entries = labels ~= nil and validation.asArray((labels as RawTable).labels) or nil
    for _, label in ipairs(entries or {}) do
        if type(label) == "table" and (label as RawTable).childId == "" then
            result[#result + 1] = label as RawTable
        end
    end
    return result
end

local module: SwayingWaying.ModelReferences = {
    collect = collect, hasReferences = hasReferences, retarget = retarget, validate = validate, defaultLabels = defaultLabels,
}
return module
