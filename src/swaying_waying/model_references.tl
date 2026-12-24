local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua") as SwayingWaying.ModelNodes
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua") as SwayingWaying.Values
local type RawTable = SwayingWaying.RawTable
local type ModelNode = SwayingWaying.ModelNode
local type Binding = SwayingWaying.ModelReference
local MAX_PLACEMENT_DEPTH = 8

local EMPTY_ENTRIES: {any} = {}

local function seatEntries(metadata: RawTable): {any}
    -- The base game promotes transportVehicle seats to seatProvider.
    local provider = validation.asTable(metadata.seatProvider) or validation.asTable(metadata.transportVehicle)
    local entries = provider ~= nil and (provider as RawTable).seats or metadata.seats
    return validation.asArray(entries) or EMPTY_ENTRIES
end

local function emitters(metadata: RawTable): {any}
    local particles = validation.asTable(metadata.particleSystem)
    if particles == nil then return EMPTY_ENTRIES end
    return validation.asArray((particles as RawTable).emitters) or EMPTY_ENTRIES
end

local function cameras(metadata: RawTable): {any}
    local config = validation.asTable(metadata.cameraConfig)
    if config == nil then return EMPTY_ENTRIES end
    return validation.asArray((config as RawTable).positions) or EMPTY_ENTRIES
end

local record IndexedAttachment
    entries: function(RawTable): {any}
    field: string
end

local SEATS: IndexedAttachment = { entries = seatEntries, field = "group" }
local EMITTERS: IndexedAttachment = { entries = emitters, field = "child" }
local CAMERAS: IndexedAttachment = { entries = cameras, field = "group" }
local INDEXED_ATTACHMENTS: {IndexedAttachment} = { SEATS, EMITTERS, CAMERAS }

local function originalNodes(model: RawTable): {ModelNode}, {string: integer}
    local lods = validation.asArray(model.lods)
    local root = lods ~= nil and nodes.lodRoot((lods as {any})[1]) or nil
    assert(root ~= nil, "Indexed attachment needs LOD 0")
    return nodes.preorder(root as ModelNode)
end

-- Legacy attachments count nodes in zero-based preorder before any LOD 0 edits.
local function resolveIndexed(model: RawTable)
    local tree: {ModelNode} | nil
    local names: {string: integer} | nil
    for _, spec in ipairs(INDEXED_ATTACHMENTS) do
        local entries = spec.entries(model.metadata as RawTable)
        if spec ~= CAMERAS and entries ~= EMPTY_ENTRIES and validation.arraySize(entries) == nil then
            error("Attachments for " .. spec.field .. " must be a dense array")
        end
        for _, entry in ipairs(entries) do
            local index = type(entry) == "table" and (entry as RawTable)[spec.field] or nil
            if type(index) == "number" then
                assert(validation.nonnegativeInteger(index), "Attachment index must be a nonnegative integer")
                if tree == nil then tree, names = originalNodes(model) end
                local target = (tree as {ModelNode})[(index as integer) + 1]
                if target == nil then error("Attachment index out of range: " .. tostring(index)) end
                local name = nodes.name(target, "")
                if name == "" or (names as {string: integer})[name] ~= 1 then
                    error("Indexed attachment needs a unique node name: " .. name)
                end
                (entry as RawTable)[spec.field] = name
            end
        end
    end
end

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
    local count = validation.arraySize(entries)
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

local function cargoSeatReferences(value: any, bindings: {Binding}, seatCount: integer)
    if value == nil then return end
    local seats = validation.asArray(value)
    assert(seats ~= nil and validation.arraySize(seats) ~= nil, "Cargo seats must be a dense array")
    -- Native cargo lists index seatProvider.seats. Only legacy seat records bind nodes.
    if type((seats as {any})[1]) == "table" then
        arrayReferences(seats, "group", "attachment", bindings)
        return
    end
    for _, index in ipairs(seats as {any}) do
        assert(validation.nonnegativeInteger(index), "Cargo seat indices must be nonnegative integers")
        assert((index as integer) < seatCount, "Cargo seat index out of range")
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

local function collectPlacements(metadata: RawTable): {Binding}
    local bindings: {Binding} = {}
    local rail = validation.asTable(metadata.railVehicle)
    local config = rail ~= nil and validation.asTable((rail as RawTable).config) or nil
    if config ~= nil then
        placements((config as RawTable).fakeBogies, bindings, 0)
    end
    return bindings
end

-- Stop at the first match when the caller only needs to know whether a cargo is present.
local function visitCargo(transport: RawTable, visit: function(RawTable): boolean): boolean
    local compartments = validation.asArray(transport.compartments) or validation.asArray(transport.compartmentsList)
    if compartments == nil then return false end
    for _, value in ipairs(compartments as {any}) do
        local group = validation.asTable(value)
        local loads = group ~= nil and validation.asArray((group as RawTable).loadConfigs) or nil
        if loads ~= nil then
            for _, loadConfig in ipairs(loads as {any}) do
                local fields = validation.asTable(loadConfig)
                local cargo = fields ~= nil and validation.asTable((fields as RawTable).cargoEntry) or nil
                if cargo ~= nil and visit(cargo as RawTable) then return true end
            end
        end
    end
    return false
end

local function collect(metadata: RawTable): {Binding}
    local bindings = collectPlacements(metadata)
    emissionReferences(metadata, bindings)
    arrayReferences(metadata.lights, "meshId", "mesh", bindings)
    arrayReferences(metadata.lightSources, "meshId", "mesh", bindings)
    -- Authored cameras keep their original group even when a seat follows a new pivot.
    local seats = seatEntries(metadata)
    if metadata.seats ~= seats then arrayReferences(metadata.seats, SEATS.field, "attachment", bindings) end
    arrayReferences(seats, SEATS.field, "attachment", bindings)
    arrayReferences(emitters(metadata), EMITTERS.field, "attachment", bindings)
    local lights = validation.asTable(metadata.lightSourceList)
    if lights ~= nil then
        arrayReferences((lights as RawTable).lights, "meshId", "mesh", bindings)
    end
    local labels = validation.asTable(metadata.labelList)
    if labels ~= nil then
        arrayReferences((labels as RawTable).labels, "childId", "attachment", bindings)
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
        visitCargo(transport as RawTable, function(cargo: RawTable): boolean
            cargoSeatReferences(cargo.seats, bindings, #seats)
            return false
        end)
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
    seats = seatEntries,
    visitCargo = visitCargo,
    resolveIndexed = resolveIndexed,
    placements = collectPlacements,
    collect = collect, hasReferences = hasReferences, retarget = retarget, validate = validate, defaultLabels = defaultLabels,
}
return module
