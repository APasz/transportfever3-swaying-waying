local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua") as SwayingWaying.Constants
local logger = ug_require("apasz_swaying_waying::/swaying_waying/logger.lua") as SwayingWaying.Logger
local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua") as SwayingWaying.ModelNodes
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua") as SwayingWaying.Values
local compatibility = ug_require("apasz_swaying_waying::/swaying_waying/model_compatibility.lua") as SwayingWaying.ModelCompatibility
local dynamicTable = validation.asTable
local validWheelbase = validation.wheelbase
local type DynamicTable = SwayingWaying.RawTable
local type ModelNode = SwayingWaying.ModelNode
local type StringSet = {string: boolean}
local type NodeSet = {ModelNode: boolean}
local type Indices = {ModelNode: SwayingWaying.NodeIndex}
local type SkinnedBodyMode = SwayingWaying.SkinnedBodyMode
local authoring = ug_require("apasz_swaying_waying::/swaying_waying/model_authoring.lua") as SwayingWaying.ModelAuthoring
local type MotionSection = SwayingWaying.ModelSection
local type PlacementData = SwayingWaying.PlacementData
local type PlacementExtent = SwayingWaying.PlacementExtent
local MAX_NODE_DEPTH = constants.MAX_MODEL_NODE_DEPTH

local record SectionSupport
    group: string
    center: number
end

local function hasSkin(node: ModelNode): boolean
    return node.skin ~= nil or node.skinMaterials ~= nil
end

local function visit(node: ModelNode, parent: ModelNode | nil, index: SwayingWaying.NodeIndex, names: StringSet, placements: StringSet)
    assert(not index.seen[node], "Model hierarchy reuses a node in multiple positions")
    index.seen[node] = true
    index.parents[node] = parent
    local name = nodes.name(node, "")
    local entries = index.names[name]
    if entries == nil then
        entries = {}
        index.names[name] = entries
    end
    entries[#entries + 1] = node
    local animations = node.animations
    if animations ~= nil and (animations as DynamicTable).tilt ~= nil then
        local tilting: {ModelNode} = index.tilting or {}
        tilting[#tilting + 1] = node
        index.tilting = tilting
    end
    local hasAxle = names[name] == true
    local swayable = not hasAxle and nodes.hasContent(node)
    local rigid = not hasSkin(node)
    if not rigid then index.hasSkin = true end
    if node.children ~= nil then
        for _, child in ipairs(node.children as {ModelNode}) do
            visit(child, node, index, names, placements)
            hasAxle = hasAxle or index.axles[child] == true
            swayable = swayable or index.swayable[child] == true
            rigid = rigid and index.rigid[child] == true and not placements[nodes.name(child, "")]
        end
    end
    if hasAxle then
        index.axles[node] = true
    end
    if not names[name] and swayable then
        index.swayable[node] = true
    end
    if rigid and not hasAxle then
        index.rigid[node] = true
    end
end

local function build(lods: {any}, names: StringSet, placements: StringSet): Indices
    local result: Indices = {}
    for _, value in ipairs(lods) do
        local lod = dynamicTable(value)
        local root = lod ~= nil and nodes.get((lod as DynamicTable).node) or nil
        if root ~= nil and result[root as ModelNode] == nil then
            local index: SwayingWaying.NodeIndex = {
                names = {}, parents = {}, axles = {}, swayable = {}, rigid = {}, seen = {}, hasSkin = false,
            }
            visit(root as ModelNode, nil, index, names, placements)
            result[root as ModelNode] = index
        end
    end
    return result
end

local function countNamed(root: ModelNode, name: string, indices: Indices): integer
    local entries = indices[root].names[name]
    return entries ~= nil and #entries or 0
end

local function validateSectionGroups(fileName: string, roots: {ModelNode}, sections: {MotionSection}, warn: boolean, indices: Indices): boolean
    for lodIndex, root in ipairs(roots) do
        local groups: {string: integer} = {}
        for _, section in ipairs(sections) do
            groups[authoring.group(section, lodIndex - 1)] = section.index
        end
        local index = indices[root]
        for _, section in ipairs(sections) do
            local group = authoring.group(section, lodIndex - 1)
            local entries = index.names[group]
            if entries == nil or #entries ~= 1 then
                if warn then
                    logger.warnOnce("author-section-group:" .. fileName .. ":" .. group,
                        "Skipping sway for " .. fileName .. ": swayingWaying.sections[" .. section.index
                            .. "] group '" .. group .. "' must occur exactly once in LOD " .. (lodIndex - 1)
                            .. " (found " .. (entries ~= nil and #entries or 0) .. ")")
                end
                return false
            end
            local parent: ModelNode | nil = index.parents[entries[1]]
            while parent ~= nil do
                local parentName = nodes.name(parent as ModelNode, "")
                if groups[parentName] ~= nil then
                    if warn then
                        logger.warnOnce("author-section-overlap:" .. fileName,
                            "Skipping sway for " .. fileName .. ": swayingWaying.sections[" .. section.index
                                .. "] group '" .. group .. "' is inside section " .. groups[parentName]
                                .. " group '" .. parentName .. "' in LOD " .. (lodIndex - 1))
                    end
                    return false
                end
                parent = index.parents[parent as ModelNode]
            end
        end
    end
    return true
end

local function activeLodRoots(
    fileName: string,
    lods: {any},
    activeCount: integer
): {ModelNode} | nil
    local roots: {ModelNode} = {}
    for lodIndex = 1, activeCount do
        local lod = dynamicTable(lods[lodIndex])
        local root = lod ~= nil
            and nodes.get((lod as DynamicTable).node)
            or nil
        if root == nil then
            logger.warnOnce(
                "missing-root:" .. fileName,
                "Cannot add sway to model without usable LOD root nodes: "
                    .. fileName
            )
            return nil
        end
        roots[lodIndex] = root as ModelNode
    end
    return roots
end

local function collectBodyTargets(
    node: ModelNode,
    names: StringSet,
    axleBranches: NodeSet,
    targets: StringSet,
    isRoot: boolean,
    depth: integer
)
    if depth > MAX_NODE_DEPTH then
        return
    end
    local nodeName = nodes.name(node, "")
    if names[nodeName] then
        return
    end

    local children = node.children
    if children == nil then
        return
    end
    local hasAxleBranch = false
    local hasFreeBranch = nodes.hasContent(node)
    for _, child in ipairs(children as {ModelNode}) do
        if axleBranches[child] == true then
            hasAxleBranch = true
        else
            hasFreeBranch = true
        end
    end
    if not isRoot
        and not compatibility.isBodyContainer(nodeName)
        and nodeName ~= ""
        and hasAxleBranch
        and hasFreeBranch
    then
        targets[nodeName] = true
        return
    end

    if hasAxleBranch then
        for _, child in ipairs(children as {ModelNode}) do
            if axleBranches[child] == true then
                collectBodyTargets(
                    child,
                    names,
                    axleBranches,
                    targets,
                    false,
                    depth + 1
                )
            end
        end
    end
end

local function detectedBodyTargets(
    root: ModelNode,
    names: StringSet,
    indices: Indices
): StringSet
    local detected: StringSet = {}
    if next(names) == nil then
        return detected
    end

    local axleBranches = indices[root].axles
    collectBodyTargets(
        root,
        names,
        axleBranches,
        detected,
        true,
        0
    )
    return detected
end

local function sameStringSet(left: StringSet, right: StringSet): boolean
    for value in pairs(left) do
        if not right[value] then
            return false
        end
    end
    for value in pairs(right) do
        if not left[value] then
            return false
        end
    end
    return true
end

local function withinSkin(node: ModelNode, index: SwayingWaying.NodeIndex): boolean
    local parent = index.parents[node]
    while parent ~= nil do
        local current = parent as ModelNode
        if hasSkin(current) then
            return true
        end
        parent = index.parents[current]
    end
    return false
end

-- Blinds and wipers can use a skin driven entirely by local animation bones.
-- A placement, nested rig or unanimated skin could instead link two vehicles.
local function isLocalSkin(node: ModelNode, placements: StringSet): boolean
    if node.skin == nil or node.children == nil then return false end
    local animated = false
    for _, bone in ipairs(node.children as {ModelNode}) do
        if placements[nodes.name(bone, "")] or nodes.hasContent(bone)
            or (bone.children ~= nil and #bone.children > 0) then return false end
        if bone.animations ~= nil and next(bone.animations) ~= nil then animated = true end
    end
    return animated
end

local function hasOnlyLocalSkins(body: ModelNode, index: SwayingWaying.NodeIndex, placements: StringSet): boolean
    if index.axles[body] or hasSkin(body) or body.children == nil then return false end
    local visual = nodes.hasContent(body)
    for _, child in ipairs(body.children as {ModelNode}) do
        if placements[nodes.name(child, "")] then return false end
        if index.rigid[child] then
            visual = visual or index.swayable[child] == true
        elseif not isLocalSkin(child, placements) then
            return false
        end
    end
    return visual
end

-- A frame can have its own tilt animation inside an axle-bearing bogie.
-- Only a rigid path to the body container can identify a nested body.
local function rigidPath(node: ModelNode, container: ModelNode, index: SwayingWaying.NodeIndex): boolean
    local current: ModelNode | nil = node
    while current ~= nil and current ~= container do
        if not index.rigid[current] then return false end
        current = index.parents[current]
    end
    return current == container
end

local function tiltingBody(
    tilting: {ModelNode}, index: SwayingWaying.NodeIndex, placements: StringSet, container: ModelNode, fallback: boolean
): ModelNode | nil
    local candidate: ModelNode | nil = nil
    for _, node in ipairs(tilting) do
        local name = nodes.name(node, "")
        -- A skinned tilt group beside the bogies must participate in ambiguity
        -- checks. Otherwise a lone rigid counter-tilt arm can win by default.
        local sibling = index.parents[node] == container
        if index.swayable[node] and not placements[name]
            and (sibling or (not fallback and rigidPath(node, container, index))) then
            if candidate ~= nil then return nil end
            if not index.rigid[node] and (not fallback or not hasOnlyLocalSkins(node, index, placements)) then
                return nil
            end
            candidate = node
        end
    end
    return candidate
end

local function directAxleCount(node: ModelNode, index: SwayingWaying.NodeIndex, axles: StringSet): integer
    if node.children == nil or axles[nodes.name(node, "")] then return 0 end
    local count = 0
    for _, part in ipairs(node.children as {ModelNode}) do
        if index.axles[part] then
            if not axles[nodes.name(part, "")] then return 0 end
            count = count + 1
        end
    end
    return count
end

local IDENTITY = nodes.identity(0)

-- Some fixed-axle locomotives move the windows inside the chassis in later
-- LODs. The chassis can share the root pivot only in the same rigid frame.
local function fixedAxleBodies(roots: {ModelNode}, indices: Indices, axles: StringSet): {ModelNode: ModelNode} | nil
    if #roots < 2 or next(axles) == nil then return nil end
    local separate, combined = false, false
    local bodies: {ModelNode: ModelNode} = {}
    for _, root in ipairs(roots) do
        local index = indices[root]
        if index.axles[root] then
            if root.name ~= constants.ROOT_NODE or index.hasSkin or nodes.hasContent(root) or root.children == nil then
                return nil
            end
            local children = root.children as {ModelNode}
            for _, child in ipairs(children) do
                if index.axles[child] then
                    local name = nodes.name(child, "")
                    if bodies[root] ~= nil or name == "" or #index.names[name] ~= 1 or child.animations ~= nil
                        or not index.swayable[child] or directAxleCount(child, index, axles) < 2
                    then return nil end
                    if child.transf ~= nil then
                        for i, component in ipairs(child.transf as {number}) do
                            if component ~= IDENTITY[i] then return nil end
                        end
                    end
                    bodies[root] = child
                end
            end
            separate = separate or #children > 1
            combined = combined or #children == 1
        end
    end
    return separate and combined and bodies or nil
end

-- An axle-free bogie frame looks like a rigid body fitting. Check the running
-- gear across detailed LODs before allowing any of those fittings to move.
local function bogieLayout(
    container: ModelNode, index: SwayingWaying.NodeIndex, axles: StringSet, body: ModelNode
): integer, integer, boolean
    if container.children == nil then return 0, 0, false end
    local branches, axleCount = 0, 0
    local direct = true
    local hasBody = body ~= container
    for _, child in ipairs(container.children as {ModelNode}) do
        if index.axles[child] then
            local count = directAxleCount(child, index, axles)
            direct = direct and count > 0
            branches = branches + 1
            axleCount = axleCount + count
        elseif index.rigid[child] and index.swayable[child] then
            hasBody = true
        end
    end
    return branches, axleCount, direct and hasBody
end

local function skinnedBody(
    root: ModelNode, placements: StringSet, index: SwayingWaying.NodeIndex, fallback: boolean
): ModelNode | nil, SkinnedBodyMode
    if not index.hasSkin then return nil, "none" end
    local container = root
    local children = root.children
    if children ~= nil and #children == 1 then
        local child = (children as {ModelNode})[1]
        if compatibility.isBodyContainer(nodes.name(child, "")) then
            container = child
        end
    end
    -- Placement names span all LODs. Gangway bones can differ between them.
    local hasBone, separatePlacement = false, false
    for name in pairs(placements) do
        local entries = index.names[name]
        if entries ~= nil then
            for _, entry in ipairs(entries) do
                if withinSkin(entry, index) then
                    if #entries ~= 1 then return nil, "unsafe" end
                    hasBone = true
                elseif entry ~= container then
                    separatePlacement = true
                end
            end
        end
    end
    if not hasBone or separatePlacement then return nil, "none" end
    if hasSkin(root) or (container ~= root and hasSkin(container)) then return nil, "unsafe" end
    if index.tilting == nil then return container, "container" end
    local body = tiltingBody(index.tilting as {ModelNode}, index, placements, container, fallback)
    if body == nil then return nil, "unsafe" end
    return body, fallback and "localTilt" or "rigidTilt"
end

local function consistentSkinnedBody(
    roots: {ModelNode}, placements: StringSet, indices: Indices, axles: StringSet, count: integer, fallback: boolean
): string | nil, SkinnedBodyMode
    local first: string | nil = nil
    local mode: SkinnedBodyMode = "none"
    local expectedBogies, expectedAxles = 0, 0
    -- A match in any active LOD rules out the generic bogie search in every LOD.
    for lodIndex = 1, count do
        local root = roots[lodIndex]
        local index = indices[root]
        local body, current = skinnedBody(root, placements, index, fallback)
        if body ~= nil then
            local container = current == "container" and body or index.parents[body]
            local branches, axleCount, valid = bogieLayout(container, index, axles, body)
            if current == "container" and branches < 2 and axleCount == 0 then
                -- A Jacobs cab has a nested bogie. A single direct bogie would
                -- instead make the generic search select the frame as a body.
                body, current = nil, "none"
            elseif not valid or (branches < 2 and current ~= "rigidTilt") then
                return nil, "unsafe"
            elseif lodIndex == 1 then
                expectedBogies, expectedAxles = branches, axleCount
            elseif branches ~= expectedBogies or axleCount ~= expectedAxles then
                return nil, "unsafe"
            end
        end
        if current == "unsafe" or (lodIndex > 1 and current ~= mode) then return nil, "unsafe" end
        mode = current
        if body ~= nil then
            local name = nodes.name(body, "")
            if name == "" or #index.names[name] ~= 1 or (first ~= nil and first ~= name) then return nil, "unsafe" end
            first = name
        end
    end
    return first, mode
end

local function bodyWithSkinnedPlacements(
    roots: {ModelNode}, placements: StringSet, indices: Indices, axles: StringSet, automaticRange: boolean
): {StringSet} | nil, SkinnedBodyMode
    local count = #roots
    if count == 0 or next(placements) == nil then return nil, "none" end
    local first, mode = consistentSkinnedBody(roots, placements, indices, axles, count, false)
    if mode == "unsafe" then
        -- Only a trailing run without any axles can be a simplified distant rig.
        -- Keep authored limits strict and reject gaps or partial bogie layouts.
        while count > 0 do
            local root = roots[count]
            if indices[root].axles[root] then break end
            count = count - 1
        end
        if count == 0 or (count < #roots and not automaticRange) then return nil, "unsafe" end
        first, mode = consistentSkinnedBody(roots, placements, indices, axles, count, true)
        if first == nil then return nil, "unsafe" end
    end
    if first == nil then return nil, mode end
    local target: StringSet = { [first as string] = true }
    local result: {StringSet} = {}
    for i = 1, count do result[i] = target end
    return result, mode
end

local function placementBodyTargetsByLod(
    roots: {ModelNode}, placementGroups: StringSet, indices: Indices
): {StringSet} | nil
    if #roots == 0 or next(placementGroups) == nil then return nil end
    local targetsByLod: {StringSet} = {}
    for lodIndex, root in ipairs(roots) do
        local index = indices[root]
        local targets: StringSet = {}
        for name in pairs(placementGroups) do
            local entries = index.names[name]
            if entries ~= nil and not compatibility.isBodyContainer(name) then
                for _, node in ipairs(entries) do
                    if index.swayable[node] then
                        if #entries ~= 1 then return nil end
                        targets[name] = true
                    end
                end
            end
        end
        if next(targets) == nil or (lodIndex > 1 and not sameStringSet(targetsByLod[1], targets)) then
            return nil
        end
        targetsByLod[lodIndex] = targets
    end
    return targetsByLod
end

local function bodyTargetsByLod(
    roots: {ModelNode},
    names: StringSet,
    indices: Indices
): {StringSet} | nil
    if #roots == 0 then
        return nil
    end
    local primaryTargets = detectedBodyTargets(roots[1], names, indices)
    if next(primaryTargets) == nil then
        return nil
    end

    local targetsByLod: {StringSet} = {}
    for lodIndex, root in ipairs(roots) do
        local targets: StringSet = {}
        for target in pairs(primaryTargets) do
            if countNamed(root, target, indices) == 1 then
                targets[target] = true
            end
        end
        if lodIndex > 1 then
            for target in pairs(detectedBodyTargets(root, names, indices)) do
                targets[target] = true
            end
        end
        if next(targets) == nil then
            return nil
        end
        targetsByLod[lodIndex] = targets
    end
    return targetsByLod
end

local function automaticSections(
    fileName: string,
    roots: {ModelNode},
    targets: StringSet,
    placement: PlacementData,
    indices: Indices
): {MotionSection} | nil
    if #roots == 0 or next(targets) == nil then
        return nil
    end

    local supports: {SectionSupport} = {}
    for group in pairs(targets) do
        local extent = placement.extents[group]
        if extent == nil then
            return nil
        end
        local present = extent as PlacementExtent
        local span = present.maximum - present.minimum
        if present.count < 2
            or not validWheelbase(span)
        then
            return nil
        end
        supports[#supports + 1] = {
            group = group,
            center = (present.minimum + present.maximum) * 0.5,
        }
    end
    if #supports < 2 or #supports > constants.MAX_SECTION_COUNT then
        return nil
    end

    table.sort(supports, function(left: SectionSupport, right: SectionSupport): boolean
        if left.center == right.center then
            return left.group < right.group
        end
        return left.center > right.center
    end)
    for index = 2, #supports do
        if supports[index - 1].center - supports[index].center
            < constants.MIN_WHEELBASE
        then
            return nil
        end
    end
    local leadCenter = supports[1].center
    local sections: {MotionSection} = {}
    for index, support in ipairs(supports) do
        sections[index] = {
            group = support.group,
            axes = "model",
            lag = math.max(0.0, leadCenter - support.center),
            wheelbase = nil,
            index = index,
        }
    end
    if not validateSectionGroups(fileName, roots, sections, false, indices) then
        return nil
    end
    return sections
end

local module: SwayingWaying.ModelAnalysis = {
    index = build,
    activeRoots = activeLodRoots,
    validateSections = validateSectionGroups,
    placementTargets = placementBodyTargetsByLod,
    bodyTargets = bodyTargetsByLod,
    fixedAxleBodies = fixedAxleBodies,
    bodyWithSkinnedPlacements = bodyWithSkinnedPlacements,
    sections = automaticSections,
}
return module
