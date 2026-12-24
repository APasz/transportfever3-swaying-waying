local analysis = ug_require("apasz_swaying_waying::/swaying_waying/model_analysis.lua") as SwayingWaying.ModelAnalysis
local policy = ug_require("apasz_swaying_waying::/swaying_waying/model_policy.lua") as SwayingWaying.ModelPolicy
local authoring = ug_require("apasz_swaying_waying::/swaying_waying/model_authoring.lua") as SwayingWaying.ModelAuthoring
local bindings = ug_require("apasz_swaying_waying::/swaying_waying/animation_bindings.lua") as SwayingWaying.AnimationBindings
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua") as SwayingWaying.Constants
local logger = ug_require("apasz_swaying_waying::/swaying_waying/logger.lua") as SwayingWaying.Logger
local reporting = ug_require("apasz_swaying_waying::/swaying_waying/model_reporting.lua") as SwayingWaying.ModelReporting
local normalReports = reporting.create(logger, false)
local detailedReports = reporting.create(logger, true)
local references = ug_require("apasz_swaying_waying::/swaying_waying/model_references.lua") as SwayingWaying.ModelReferences
local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua") as SwayingWaying.ModelNodes
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua") as SwayingWaying.Values
local dynamicTable, dynamicArray = validation.asTable, validation.asArray
local type DynamicTable = SwayingWaying.RawTable
local type StringSet = {string: boolean}
local type NameMap = {string: string}
local type ModelNode = SwayingWaying.ModelNode
local type NodeSet = {ModelNode: boolean}
local type AnimationMap = {string: SwayingWaying.MotionAnimations}
local type ModelDiagnostics = SwayingWaying.ModelContext
local type MotionSection = SwayingWaying.ModelSection
local type AuthorOptions = SwayingWaying.ModelOptions
local type SwayInjectionResult = SwayingWaying.ModelInjectionResult
local MAX_NODE_DEPTH = constants.MAX_MODEL_NODE_DEPTH
local ROOT_NODE_NAME = constants.ROOT_NODE
local enum SectionMode
    "shared"
    "authored"
    "inferred"
end

local record WrappedLod
    groups: StringSet
    count: integer
end

local function onlyGroup(groups: StringSet): string | nil
    local result: string | nil = nil
    for name in pairs(groups) do
        if result ~= nil then
            return nil
        end
        result = name
    end
    return result
end

local function onlyMappedTarget(targets: NameMap): string | nil
    local result: string | nil = nil
    for _, target in pairs(targets) do
        if result ~= nil and result ~= target then
            return nil
        end
        result = target
    end
    return result
end

local function indexFixedPlacementBranches(
    placementGroups: StringSet,
    movingTargets: StringSet,
    branches: NodeSet,
    index: SwayingWaying.NodeIndex
)
    for group in pairs(placementGroups) do
        if not movingTargets[group] then
            local entries = index.names[group]
            if entries ~= nil then
                for _, node in ipairs(entries) do
                    local current: ModelNode | nil = node
                    while current ~= nil and not branches[current as ModelNode] do
                        branches[current as ModelNode] = true
                        current = index.parents[current as ModelNode]
                    end
                end
            end
        end
    end
end

local function registerGroup(targets: SwayingWaying.ReferenceTargets, name: string,
    wrapped: SwayingWaying.WrappedNode, retargetPlacement: boolean)
    targets.attachments[name] = wrapped.contentName
    if retargetPlacement then
        targets.placements[name] = wrapped.swayName
    end
end

local function registerTargets(
    nodeName: string,
    wrapped: SwayingWaying.WrappedNode,
    context: SwayingWaying.LodContext,
    isRoot: boolean,
    retargetPlacement: boolean
)
    local groups = context.bodyGroups
    if groups ~= nil then
        (groups as StringSet)[nodeName ~= "" and nodeName or "<unnamed>"] = true
    end
    if nodeName ~= "" then
        registerGroup(context.model.references, nodeName, wrapped, retargetPlacement)
    end
    if isRoot and nodeName ~= ROOT_NODE_NAME then
        registerGroup(context.model.references, ROOT_NODE_NAME, wrapped, retargetPlacement)
    end
end

local function wrapTargetGroups(
    node: ModelNode,
    targets: StringSet,
    animations: SwayingWaying.MotionAnimations | nil,
    context: SwayingWaying.LodContext,
    isRoot: boolean,
    retargetPlacement: boolean
): integer
    local nodeName = nodes.name(node, "")
    if targets[nodeName] then
        local wrapped = nodes.wrap(node, context, isRoot, animations, nil)
        if wrapped == nil then
            local registry = context.model.wrappers
            wrapped = nodes.wrapLocator(node, animations, registry, nil, nodes.wrapperNames(nodeName, isRoot, registry))
        end
        if wrapped ~= nil then
            registerTargets(nodeName, wrapped as SwayingWaying.WrappedNode, context, isRoot, retargetPlacement)
            return 1
        end
    end

    local count = 0
    local children = node.children
    if children ~= nil then
        for _, child in ipairs(children as {ModelNode}) do
            count = count + wrapTargetGroups(child, targets, animations, context, false, retargetPlacement)
        end
    end
    return count
end

local function wrapMixedBranches(
    node: ModelNode,
    context: SwayingWaying.LodContext,
    isRoot: boolean,
    animations: SwayingWaying.MotionAnimations | nil
): integer
    local nodeName = nodes.name(node, "")
    if context.model.axleNames[nodeName] then
        return 0
    end

    local children = node.children
    if children == nil then
        return 0
    end

    local hasFixed, hasFree = nodes.childBranches(children as {ModelNode}, context.fixedBranches)
    if not hasFixed then return 0 end
    if hasFree or nodes.hasContent(node) or context.model.emissionGroups[nodeName] then
        local wrapped = nodes.wrap(node, context, isRoot, animations, nil)
        if wrapped ~= nil then
            registerTargets(nodeName, wrapped as SwayingWaying.WrappedNode, context, isRoot, true)
            return 1
        end
    end

    local count = 0
    for _, child in ipairs(children as {ModelNode}) do
        if context.fixedBranches[child] then
            count = count + wrapMixedBranches(child, context, false, animations)
        end
    end
    return count
end

local function singleBodyContainer(
    root: ModelNode,
    model: ModelDiagnostics,
    placementGroup: string
): ModelNode
    local placementTarget = model.references.placements[placementGroup]
    local contentTarget: string | nil = nil
    for _, wrapped in pairs(model.wrappers.names) do
        if wrapped.swayName == placementTarget then
            contentTarget = wrapped.contentName
            break
        end
    end
    local container = root
    for _ = 1, MAX_NODE_DEPTH do
        local containerName = container == root and ROOT_NODE_NAME or nodes.name(container, "")
        -- Reuse the earlier LOD's container when a later LOD omits sibling
        -- bogies. All LODs share the same retargeted placement reference.
        if contentTarget ~= nil and model.references.attachments[containerName] == contentTarget then
            break
        end
        local children = container.children
        if nodes.hasContent(container)
            or children == nil
            or #children ~= 1
        then
            break
        end
        local child = nodes.get((children as {ModelNode})[1])
        if child == nil
            or model.axleNames[nodes.name(child as ModelNode, "")]
            or nodes.hasContent(child as ModelNode)
            or dynamicArray((child as ModelNode).children) == nil
        then
            break
        end
        -- Earlier wrappers can contain the body, doors, and fixed axles together.
        container = child as ModelNode
    end
    return container
end

local function wrapSingleBodyAttachments(
    body: ModelNode,
    context: SwayingWaying.LodContext,
    animations: SwayingWaying.MotionAnimations | nil,
    index: SwayingWaying.NodeIndex
)
    if context.model.skinnedBody ~= "none" and body.children ~= nil then
        -- Another connector can share the rig without owning a placement bone.
        for _, child in ipairs(body.children as {ModelNode}) do
            if not index.rigid[child] then context.fixedBranches[child] = true end
        end
    end
    local parent = index.parents[body]
    if parent == nil then return end
    local children = (parent as ModelNode).children as {ModelNode}
    if #children == 1 then return end
    local bodyTransform = nodes.transform(body)
    local bodyInverse = nodes.inverse(bodyTransform)
    if bodyInverse == nil then
        logger.warnOnce(
            "attachment-frame:" .. context.model.fileName .. ":" .. nodes.name(body, ""),
            "Cannot align body attachments to a singular or invalid transform on " .. context.model.fileName
        )
        return
    end
    for _, attachment in ipairs(children) do
        if attachment ~= body and index.rigid[attachment] and index.swayable[attachment] then
            local transform = nodes.transform(attachment)
            local inverse = nodes.inverse(transform)
            if inverse ~= nil then
                -- Keep authored placement/yaw outside motion, but rotate its
                -- visible content about the body's pivot in the body's axes.
                local frame: SwayingWaying.MotionFrame = {
                    fromBody = nodes.multiply(inverse as {number}, bodyTransform),
                    toBody = nodes.multiply(bodyInverse as {number}, transform),
                }
                local wrapped = nodes.wrap(attachment, context, false, animations, frame)
                if wrapped ~= nil then
                    context.model.references.attachments[nodes.name(attachment, "")] = (wrapped as SwayingWaying.WrappedNode).contentName
                end
            else
                logger.warnOnce(
                    "attachment-frame:" .. context.model.fileName .. ":" .. nodes.name(attachment, ""),
                    "Cannot align a body attachment with a singular or invalid transform on " .. context.model.fileName
                )
            end
        end
    end
end

local function lodContext(
    root: ModelNode,
    model: SwayingWaying.ModelContext,
    bodyGroups: StringSet | nil
): SwayingWaying.LodContext
    local context: SwayingWaying.LodContext = {
        model = model,
        fixedBranches = {},
        bodyGroups = bodyGroups,
    }
    if next(model.axleNames) ~= nil then
        for node in pairs(model.indices[root].axles) do
            context.fixedBranches[node] = true
        end
    end
    return context
end

local function ensureInactiveAttachments(root: ModelNode, model: ModelDiagnostics)
    local index = model.indices[root]
    for source, target in pairs(model.references.attachments) do
        local entries = index.names[source]
        if entries ~= nil and #entries == 1 and nodes.countNamed(root, target, 0) == 0 then
            for _, wrapped in pairs(model.wrappers.names) do
                if wrapped.contentName == target then
                    nodes.ensureMotionAnchor(entries[1], model.pivot, wrapped)
                    break
                end
            end
        end
    end
end

local function wrapAutomaticLod(
    root: ModelNode,
    model: SwayingWaying.ModelContext,
    singlePlacementGroup: string | nil,
    stableTargets: StringSet | nil,
    animations: SwayingWaying.MotionAnimations | nil,
    bodyGroups: StringSet | nil
): integer
    local context = lodContext(root, model, bodyGroups)
    if stableTargets ~= nil then
        local index = model.indices[root]
        local bodyName = onlyGroup(stableTargets as StringSet)
        local entries = bodyName ~= nil and index.names[bodyName] or nil
        local start = root
        if entries ~= nil and #entries == 1 then
            start = entries[1]
            -- The authored tilt already separates body-local parts from roof gear and connectors.
            if model.skinnedBody ~= "localTilt" then
                wrapSingleBodyAttachments(start, context, animations, index)
            end
        end
        indexFixedPlacementBranches(model.placementGroups, stableTargets as StringSet, context.fixedBranches, index)
        return wrapTargetGroups(start, stableTargets as StringSet, animations, context, start == root, false)
    end
    if singlePlacementGroup ~= nil then
        local body = model.fixedAxleBodies ~= nil and (model.fixedAxleBodies as {ModelNode: ModelNode})[root] or nil
        local container = body or singleBodyContainer(root, model, singlePlacementGroup as string)
        if body ~= nil then
            wrapSingleBodyAttachments(container, context, animations, model.indices[root])
        end
        local isRoot = container == root or body ~= nil
        local wrapped = nodes.wrap(container, context, isRoot, animations, nil)
        if wrapped ~= nil then
            local presentWrapped = wrapped as SwayingWaying.WrappedNode
            model.references.placements[singlePlacementGroup as string] = presentWrapped.swayName
            registerTargets(nodes.name(container, ""), presentWrapped, context, isRoot, true)
            return 1
        end
    end
    if next(model.placementGroups) ~= nil then
        local count = wrapTargetGroups(root, model.placementGroups, animations, context, true, true)
        if count > 0 then return count end
    end
    local count = wrapMixedBranches(root, context, true, animations)
    if count > 0 then return count end
    local wrapped = nodes.wrap(root, context, true, animations, nil)
    if wrapped == nil then return 0 end
    registerTargets(nodes.name(root, ""), wrapped as SwayingWaying.WrappedNode, context, true, true)
    return 1
end

local function wrapSectionLod(
    root: ModelNode,
    model: SwayingWaying.ModelContext,
    sections: {MotionSection},
    lodIndex: integer,
    animations: AnimationMap | nil,
    retargetPlacement: boolean,
    bodyGroups: StringSet | nil
): integer
    local context = lodContext(root, model, bodyGroups)
    local index = model.indices[root]
    if not retargetPlacement then
        local targets: StringSet = {}
        for _, section in ipairs(sections) do
            targets[authoring.group(section, lodIndex - 1)] = true
        end
        indexFixedPlacementBranches(model.placementGroups, targets, context.fixedBranches, index)
    end
    local count = 0
    for _, section in ipairs(sections) do
        local previousCount = count
        local group = authoring.group(section, lodIndex - 1)
        local entries = index.names[group]
        if entries ~= nil and #entries == 1 and not model.axleNames[group] then
            local node = entries[1]
            local names = nodes.wrapperNames(section.group, section.group == ROOT_NODE_NAME, model.wrappers)
            local frame = nodes.sectionFrame(node, index, section, model.pivot, lodIndex - 1)
            local animation = animations ~= nil and (animations as AnimationMap)[section.group] or nil
            local wrapped = nodes.wrap(node, context, node == root, animation, frame, names)
            if wrapped == nil then
                -- Empty locators have no nested pivot translation to compensate.
                local locatorFrame = nodes.sectionFrame(node, index, section, model.pivot, lodIndex - 1, 0.0)
                wrapped = nodes.wrapLocator(node, animation, model.wrappers, locatorFrame, names)
            end
            if wrapped ~= nil then
                registerTargets(group, wrapped as SwayingWaying.WrappedNode, context, node == root, retargetPlacement)
                count = count + 1
            end
        end
        if animations ~= nil and count == previousCount then
            logger.warnOnce("author-section-content:" .. model.fileName .. ":" .. section.index,
                "Skipping sway for " .. model.fileName .. ": swayingWaying.sections[" .. section.index
                    .. "] group '" .. group .. "' in LOD " .. (lodIndex - 1)
                    .. " has no movable body content; select a body group outside fixed axle branches")
            return 0
        end
    end
    return count
end

local function addSwayNodes(
    fileName: string,
    model: any,
    transformatorConfig: DynamicTable | nil,
    originalTransformator: any,
    originalTransformatorName: string,
    options: AuthorOptions,
    secondaryMotionEnabled: boolean,
    detailed: boolean
): SwayInjectionResult
    local reports = detailed and detailedReports or normalReports
    local empty: SwayInjectionResult = {
        added = false,
        modelAxisSign = 1.0,
        activeLodCount = 0,
        transformatorLodCount = nil,
        wheelbases = {},
        sections = {},
        report = nil,
        attachments = {},
        wrappers = nil,
    }
    local modelCandidate = dynamicTable(model)
    if modelCandidate == nil then
        return empty
    end
    local modelTable = modelCandidate as DynamicTable
    local lodCandidate = dynamicArray(modelTable.lods)
    if lodCandidate == nil then
        return empty
    end
    local lods = lodCandidate as {any}

    local metadataCandidate = dynamicTable(modelTable.metadata)
    if metadataCandidate == nil then
        return empty
    end
    local metadata = metadataCandidate as DynamicTable
    if not options.valid or not authoring.validateLods(fileName, options, #lods) then
        return empty
    end
    local activeCount, inheritedCount = policy.lodCount(
        fileName,
        lods,
        transformatorConfig,
        options,
        originalTransformator
    )
    local attachmentBindings = references.collect(metadata)
    local emissionGroups: StringSet = {}
    for _, binding in ipairs(attachmentBindings) do
        if binding.kind == "emission" then
            emissionGroups[binding.target] = true
        end
    end
    local placement = policy.placement(attachmentBindings)
    local targets = placement.groups
    local names = policy.axles(metadata, fileName)
    local referenceTargets: SwayingWaying.ReferenceTargets = { attachments = {}, placements = {}, meshes = {} }
    local indices = analysis.index(lods, names, targets)
    local diagnostics: ModelDiagnostics = {
        fileName = fileName,
        originalTransformator = originalTransformatorName,
        axleNames = names,
        emissionGroups = emissionGroups,
        placementGroups = targets,
        skinnedBody = "none",
        pivot = policy.pivot(modelTable),
        references = referenceTargets,
        wrappers = nodes.registry(indices),
        indices = indices,
    }
    local activeRootsCandidate = analysis.activeRoots(fileName, lods, activeCount)
    if activeRootsCandidate == nil then
        reports.skipped(diagnostics, lods, activeCount, "invalid active LOD root")
        return empty
    end
    local activeRoots = activeRootsCandidate as {ModelNode}
    local sections: {MotionSection} = options.sections or {}
    local sectionMode: SectionMode = options.sections ~= nil and "authored" or "shared"
    if sectionMode == "authored" and not analysis.validateSections(fileName, activeRoots, sections, true, indices) then
        reports.skipped(diagnostics, lods, activeCount, "invalid section groups")
        return empty
    end

    local singlePlacementGroup = onlyGroup(targets)
    local automaticBodyTargets: {StringSet} | nil = nil
    if sectionMode == "shared" and next(targets) ~= nil then
        automaticBodyTargets, diagnostics.skinnedBody =
            analysis.bodyWithSkinnedPlacements(activeRoots, targets, indices, names, options.skipFromLod == nil)
        if diagnostics.skinnedBody == "unsafe" then
            reports.skipped(diagnostics, lods, activeCount, "no consistent body for skinned placements")
            return empty
        elseif automaticBodyTargets ~= nil then
            activeCount = #automaticBodyTargets
        elseif singlePlacementGroup == ROOT_NODE_NAME then
            diagnostics.fixedAxleBodies = analysis.fixedAxleBodies(activeRoots, indices, names)
        elseif singlePlacementGroup == nil then
            local placed = analysis.placementTargets(activeRoots, targets, indices)
            if placed == nil then
                automaticBodyTargets = analysis.bodyTargets(activeRoots, names, indices)
                if automaticBodyTargets == nil then
                    reports.skipped(diagnostics, lods, activeCount, "body groups could not be identified")
                    return empty
                end
            else
                local inferred = analysis.sections(fileName, activeRoots, (placed as {StringSet})[1], placement, indices)
                if inferred ~= nil then
                    sections = inferred as {MotionSection}
                    sectionMode = "inferred"
                else
                    automaticBodyTargets = placed
                end
            end
        end
    end
    local automaticAnimations = bindings.get(0, secondaryMotionEnabled)
    local animationsBySection: AnimationMap = {}
    local wheelbases: {number} = {}
    for _, section in ipairs(sections) do
        animationsBySection[section.group] = bindings.get(
            section.index,
            secondaryMotionEnabled
        )
        wheelbases[section.index] = section.wheelbase
            or options.wheelbase
            or policy.wheelbase(modelTable, placement, authoring.group(section, 0))
    end
    if sectionMode == "shared" then
        wheelbases[1] = options.wheelbase
            or policy.wheelbase(modelTable, placement, nil)
    end
    local details: {WrappedLod} | nil = detailed and {} or nil
    local modelAxisSign = sectionMode == "shared" and policy.axisSign(lods) or 1.0

    local function wrapLod(root: ModelNode, lodIndex: integer, bodyGroups: StringSet | nil): integer
        local active = lodIndex <= activeCount
        if sectionMode ~= "shared" then
            return wrapSectionLod(root, diagnostics, sections, lodIndex,
                active and animationsBySection or nil, sectionMode == "authored", bodyGroups)
        end
        -- Distant LODs keep the primary attachment targets without animation.
        local groups = automaticBodyTargets ~= nil and (automaticBodyTargets as {StringSet})[active and lodIndex or 1] or nil
        return wrapAutomaticLod(root, diagnostics, singlePlacementGroup, groups,
            active and automaticAnimations or nil, bodyGroups)
    end

    for lodIndex = 1, activeCount do
        local bodyGroups: StringSet | nil = detailed and {} or nil
        local wrappedCount = wrapLod(activeRoots[lodIndex], lodIndex, bodyGroups)
        if wrappedCount == 0 then
            reports.skipped(diagnostics, lods, activeCount, "no body groups wrapped")
            return empty
        end
        if details ~= nil then
            (details as {WrappedLod})[lodIndex] = { groups = bodyGroups as StringSet, count = wrappedCount }
        end
    end

    if activeCount > 0 then
        local rootTarget = referenceTargets.attachments[ROOT_NODE_NAME]
        local defaultLabelTarget = rootTarget
        local defaultLabels = references.defaultLabels(metadata)
        local hasDefaultLabel = #defaultLabels > 0
        if defaultLabelTarget == nil and hasDefaultLabel then
            defaultLabelTarget = onlyMappedTarget(referenceTargets.attachments)
        end
        local needsInactiveAnchors = activeCount < #lods
            and (
                references.hasReferences(attachmentBindings, referenceTargets)
                or (defaultLabelTarget ~= nil and hasDefaultLabel)
            )
        if needsInactiveAnchors then
            for lodIndex = activeCount + 1, #lods do
                local root = nodes.lodRoot(lods[lodIndex])
                if root ~= nil then
                    wrapLod(root as ModelNode, lodIndex, nil)
                    ensureInactiveAttachments(root as ModelNode, diagnostics)
                    if rootTarget ~= nil then
                        nodes.ensureRootMotionAnchor(root as ModelNode, diagnostics.pivot, diagnostics.wrappers)
                    elseif defaultLabelTarget ~= nil then
                        nodes.ensureAttachmentAnchor(
                            root as ModelNode,
                            defaultLabelTarget as string
                        )
                    end
                end
            end
        end
        references.retarget(attachmentBindings, referenceTargets)
        if defaultLabelTarget ~= nil then
            for _, label in ipairs(defaultLabels) do
                label.childId = defaultLabelTarget
            end
        end
    end
    references.validate(attachmentBindings, referenceTargets, indices, nodes.validate(model, indices))
    return {
        added = activeCount > 0,
        attachments = referenceTargets.attachments,
        wrappers = diagnostics.wrappers,
        modelAxisSign = modelAxisSign,
        activeLodCount = activeCount,
        transformatorLodCount = inheritedCount ~= nil and math.max(activeCount, inheritedCount) or nil,
        wheelbases = wheelbases,
        sections = sections,
        report = function()
            reports.applied(diagnostics, activeCount, #lods, #sections)
            if details == nil then return end
            for lodIndex, lod in ipairs(details as {WrappedLod}) do
                reports.active(diagnostics, lodIndex, lods[lodIndex], activeRoots[lodIndex],
                    lod.groups, lod.count, nil)
            end
            reports.inactive(diagnostics, lods, activeCount)
        end,
    }
end

local module: SwayingWaying.ModelInjection = { apply = addSwayNodes }
return module
