local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local ipairs = _tl_compat and _tl_compat.ipairs or ipairs
local math = _tl_compat and _tl_compat.math or math
local pairs = _tl_compat and _tl_compat.pairs or pairs
local analysis = ug_require("apasz_swaying_waying::/swaying_waying/model_analysis.lua")
local activeLodRoots = analysis.activeRoots
local validateSectionGroups = analysis.validateSections
local placementBodyTargetsByLod = analysis.placementTargets
local bodyTargetsByLod = analysis.bodyTargets
local automaticSections = analysis.sections
local policy = ug_require("apasz_swaying_waying::/swaying_waying/model_policy.lua")
local injectionLodCount = policy.lodCount
local modelAxisSignFor = policy.axisSign
local pivotHeight = policy.pivot
local inferredWheelbase = policy.wheelbase
local vehiclePlacementData = policy.placement
local axleNames = policy.axles
local authoring = ug_require("apasz_swaying_waying::/swaying_waying/model_authoring.lua")
local bindings = ug_require("apasz_swaying_waying::/swaying_waying/animation_bindings.lua")
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua")
local logger = ug_require("apasz_swaying_waying::/swaying_waying/logger.lua")
local reporting = ug_require("apasz_swaying_waying::/swaying_waying/model_reporting.lua")
local normalReports = reporting.create(logger, false)
local detailedReports = reporting.create(logger, true)
local references = ug_require("apasz_swaying_waying::/swaying_waying/model_references.lua")
local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua")
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua")
local dynamicTable, dynamicArray = validation.asTable, validation.asArray

local MAX_NODE_DEPTH = constants.MAX_MODEL_NODE_DEPTH
local ROOT_NODE_NAME = constants.ROOT_NODE

local function onlyGroup(groups)
	local result = nil
	for name in pairs(groups) do
		if result ~= nil then
			return nil
		end
		result = name
	end
	return result
end

local function onlyMappedTarget(targets)
	local result = nil
	for _, target in pairs(targets) do
		if result ~= nil and result ~= target then
			return nil
		end
		result = target
	end
	return result
end

local function isAxleBranch(value, branches)
	local candidate = dynamicTable(value)
	return candidate ~= nil and branches[candidate] == true
end

local function indexFixedPlacementBranches(placementGroups, movingTargets, branches, index)
	for group in pairs(placementGroups) do
		if not movingTargets[group] then
			local entries = index.names[group]
			if entries ~= nil then
				for _, node in ipairs(entries) do
					local current = node
					while current ~= nil and not branches[current] do
						branches[current] = true
						current = index.parents[current]
					end
				end
			end
		end
	end
end

local function recordBodyGroup(groups, name)
	if groups ~= nil then
		(groups)[name ~= "" and name or "<unnamed>"] = true
	end
end

local function registerTargets(nodeName, wrapped, context, isRoot, retargetPlacement)
	if nodeName ~= "" then
		context.model.references.attachments[nodeName] = wrapped.contentName
		if retargetPlacement then
			context.model.references.placements[nodeName] = wrapped.swayName
		end
	end
	if isRoot then
		context.model.references.attachments[ROOT_NODE_NAME] = wrapped.contentName
		if retargetPlacement then
			context.model.references.placements[ROOT_NODE_NAME] = wrapped.swayName
		end
	end
end

local function wrapTargetGroups(node, targets, animationsByGroup, defaultAnimations, context, isRoot, retargetPlacement)
	local nodeName = nodes.name(node, "")
	if targets[nodeName] then
		local animations = animationsByGroup ~= nil and (animationsByGroup)[nodeName] or defaultAnimations
		local wrapped = nodes.wrap(node, context, isRoot, animations, nil)
		if wrapped ~= nil then
			recordBodyGroup(context.bodyGroups, nodeName)
			registerTargets(nodeName, wrapped, context, isRoot, retargetPlacement)
			return 1
		end
		local locator = nodes.wrapLocator(
			node,
			animations,
			context.model.wrappers,
			nil,
			nodes.wrapperNames(nodeName, isRoot, context.model.wrappers)
		)
		if locator ~= nil then
			recordBodyGroup(context.bodyGroups, nodeName)
			registerTargets(nodeName, locator, context, isRoot, retargetPlacement)
			return 1
		end
	end

	local count = 0
	local children = node.children
	if children ~= nil then
		for _, child in ipairs(children) do
			count = count
				+ wrapTargetGroups(
					child,
					targets,
					animationsByGroup,
					defaultAnimations,
					context,
					false,
					retargetPlacement
				)
		end
	end
	return count
end

local function wrapMixedBranches(node, context, isRoot, animations)
	local nodeName = nodes.name(node, "")
	if context.model.axleNames[nodeName] then
		return 0
	end

	local children = node.children
	if children == nil then
		return 0
	end

	local hasAxleBranch = false
	local hasFreeBranch = nodes.hasContent(node) or context.model.emissionGroups[nodeName] == true
	for _, child in ipairs(children) do
		if isAxleBranch(child, context.fixedBranches) then
			hasAxleBranch = true
		else
			hasFreeBranch = true
		end
	end

	if hasAxleBranch and hasFreeBranch then
		local wrapped = nodes.wrap(node, context, isRoot, animations, nil)
		if wrapped ~= nil then
			recordBodyGroup(context.bodyGroups, nodeName)
			registerTargets(nodeName, wrapped, context, isRoot, true)
			return 1
		end
	end

	local count = 0
	if hasAxleBranch then
		for _, child in ipairs(children) do
			if isAxleBranch(child, context.fixedBranches) then
				count = count + wrapMixedBranches(child, context, false, animations)
			end
		end
	end
	return count
end

local function singleBodyContainer(root, model, placementGroup)
	local placementTarget = model.references.placements[placementGroup]
	local contentTarget = nil
	for _, wrapped in pairs(model.wrappers.names) do
		if wrapped.swayName == placementTarget then
			contentTarget = wrapped.contentName
			break
		end
	end
	local container = root
	for _ = 1, MAX_NODE_DEPTH do
		local containerName = container == root and ROOT_NODE_NAME or nodes.name(container, "")

		if contentTarget ~= nil and model.references.attachments[containerName] == contentTarget then
			break
		end
		local children = container.children
		if nodes.hasContent(container) or children == nil or #children ~= 1 then
			break
		end
		local child = nodes.get((children)[1])
		if
			child == nil
			or model.axleNames[nodes.name(child, "")]
			or nodes.hasContent(child)
			or dynamicArray((child).children) == nil
		then
			break
		end

		container = child
	end
	return container
end

local function wrapSingleBodyAttachments(body, context, animations, index)
	if context.model.skinnedBody ~= "none" and body.children ~= nil then
		for _, child in ipairs(body.children) do
			if not index.rigid[child] then
				context.fixedBranches[child] = true
			end
		end
	end
	local parent = index.parents[body]
	if parent == nil then
		return
	end
	local children = (parent).children
	if #children == 1 then
		return
	end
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
				local frame = {
					fromBody = nodes.multiply(inverse, bodyTransform),
					toBody = nodes.multiply(bodyInverse, transform),
				}
				local wrapped = nodes.wrap(attachment, context, false, animations, frame)
				if wrapped ~= nil then
					context.model.references.attachments[nodes.name(attachment, "")] = (wrapped).contentName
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

local function lodContext(root, model, bodyGroups)
	local context = {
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

local function ensureInactiveAttachments(root, model)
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

local function wrapAutomaticLod(root, model, singlePlacementGroup, stableTargets, animations, bodyGroups)
	local context = lodContext(root, model, bodyGroups)
	if stableTargets ~= nil then
		local index = model.indices[root]
		local bodyName = onlyGroup(stableTargets)
		local entries = bodyName ~= nil and index.names[bodyName] or nil
		local start = root
		if entries ~= nil and #entries == 1 then
			start = entries[1]

			if model.skinnedBody ~= "localTilt" then
				wrapSingleBodyAttachments(start, context, animations, index)
			end
		end
		indexFixedPlacementBranches(model.placementGroups, stableTargets, context.fixedBranches, index)
		return wrapTargetGroups(start, stableTargets, nil, animations, context, start == root, false)
	end
	local wrappedCount = 0
	if singlePlacementGroup ~= nil then
		local body = model.fixedAxleBodies ~= nil and (model.fixedAxleBodies)[root] or nil
		local container = body or singleBodyContainer(root, model, singlePlacementGroup)
		if body ~= nil then
			wrapSingleBodyAttachments(container, context, animations, model.indices[root])
		end
		local isRoot = container == root or body ~= nil
		local wrapped = nodes.wrap(container, context, isRoot, animations, nil)
		if wrapped ~= nil then
			recordBodyGroup(bodyGroups, nodes.name(container, ""))
			local presentWrapped = wrapped
			model.references.placements[singlePlacementGroup] = presentWrapped.swayName
			registerTargets(nodes.name(container, ""), presentWrapped, context, isRoot, true)
			wrappedCount = 1
		end
	end
	if wrappedCount == 0 and next(model.placementGroups) ~= nil then
		wrappedCount = wrapTargetGroups(root, model.placementGroups, nil, animations, context, true, true)
	end
	if wrappedCount == 0 then
		wrappedCount = wrapMixedBranches(root, context, true, animations)
	end
	if wrappedCount == 0 then
		local wrapped = nodes.wrap(root, context, true, animations, nil)
		if wrapped ~= nil then
			recordBodyGroup(bodyGroups, nodes.name(root, ""))
			registerTargets(nodes.name(root, ""), wrapped, context, true, true)
			wrappedCount = 1
		end
	end
	return wrappedCount
end

local function wrapSectionLod(root, model, sections, lodIndex, animations, retargetPlacement, bodyGroups)
	local context = lodContext(root, model, bodyGroups)
	local index = model.indices[root]
	local targets = {}
	for _, section in ipairs(sections) do
		targets[authoring.group(section, lodIndex - 1)] = true
	end
	if not retargetPlacement then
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
			local wrapped = nodes.wrap(
				node,
				context,
				node == root,
				animations ~= nil and (animations)[section.group] or nil,
				frame,
				names
			)
			if wrapped ~= nil then
				registerTargets(group, wrapped, context, node == root, retargetPlacement)
				recordBodyGroup(bodyGroups, group)
				count = count + 1
			else
				local locatorFrame = nodes.sectionFrame(node, index, section, model.pivot, lodIndex - 1, 0.0)
				local locator = nodes.wrapLocator(
					node,
					animations ~= nil and (animations)[section.group] or nil,
					model.wrappers,
					locatorFrame,
					names
				)
				if locator ~= nil then
					registerTargets(group, locator, context, node == root, retargetPlacement)
					recordBodyGroup(bodyGroups, group)
					count = count + 1
				end
			end
		end
		if animations ~= nil and count == previousCount then
			logger.warnOnce(
				"author-section-content:" .. model.fileName .. ":" .. section.index,
				"Skipping sway for "
					.. model.fileName
					.. ": swayingWaying.sections["
					.. section.index
					.. "] group '"
					.. group
					.. "' in LOD "
					.. (lodIndex - 1)
					.. " has no movable body content; select a body group outside fixed axle branches"
			)
			return 0
		end
	end
	return count
end

local function addSwayNodes(
	fileName,
	model,
	transformatorConfig,
	originalTransformator,
	originalTransformatorName,
	options,
	secondaryMotionEnabled,
	detailed
)
	local reports = detailed and detailedReports or normalReports
	local empty = {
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
	local modelTable = modelCandidate
	local lodCandidate = dynamicArray(modelTable.lods)
	if lodCandidate == nil then
		return empty
	end
	local lods = lodCandidate

	local metadataCandidate = dynamicTable(modelTable.metadata)
	if metadataCandidate == nil then
		return empty
	end
	local metadata = metadataCandidate
	if not options.valid or not authoring.validateLods(fileName, options, #lods) then
		return empty
	end
	local activeCount, inheritedCount =
		injectionLodCount(fileName, lods, transformatorConfig, options, originalTransformator)

	local attachmentBindings = references.collect(metadata)
	local emissionGroups = {}
	for _, binding in ipairs(attachmentBindings) do
		if binding.kind == "emission" then
			emissionGroups[binding.target] = true
		end
	end
	local placement = vehiclePlacementData(attachmentBindings)
	local targets = placement.groups
	local names = axleNames(metadata, fileName)
	local attachmentTargets = {}
	local placementTargets = {}
	local movedMeshes = {}
	local referenceTargets = {
		attachments = attachmentTargets,
		placements = placementTargets,
		meshes = movedMeshes,
	}
	local indices = analysis.index(lods, names, targets)
	local diagnostics = {
		fileName = fileName,
		originalTransformator = originalTransformatorName,
		axleNames = names,
		emissionGroups = emissionGroups,
		placementGroups = targets,
		skinnedBody = "none",
		pivot = pivotHeight(modelTable),
		references = referenceTargets,
		wrappers = nodes.registry(indices),
		indices = indices,
	}
	local activeRootsCandidate = activeLodRoots(fileName, lods, activeCount)
	if activeRootsCandidate == nil then
		reports.skipped(diagnostics, lods, activeCount, "invalid active LOD root")
		return empty
	end
	local activeRoots = activeRootsCandidate
	local sections = options.sections ~= nil and options.sections or {}
	local sectionMode = options.sections ~= nil and "authored" or "shared"
	if
		sectionMode ~= "shared"
		and not validateSectionGroups(fileName, activeRoots, sections, true, diagnostics.indices)
	then
		reports.skipped(diagnostics, lods, activeCount, "invalid section groups")
		return empty
	end

	local pivot = diagnostics.pivot
	local singlePlacementGroup = onlyGroup(targets)
	local automaticBodyTargets = nil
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
			local placed = placementBodyTargetsByLod(activeRoots, targets, indices)
			if placed == nil then
				automaticBodyTargets = bodyTargetsByLod(activeRoots, names, indices)
				if automaticBodyTargets == nil then
					reports.skipped(diagnostics, lods, activeCount, "body groups could not be identified")
					return empty
				end
			else
				local inferred = automaticSections(fileName, activeRoots, (placed)[1], placement, indices)
				if inferred ~= nil then
					sections = inferred
					sectionMode = "inferred"
				else
					automaticBodyTargets = placed
				end
			end
		end
	end
	local automaticAnimations = bindings.get(0, secondaryMotionEnabled)
	local animationsBySection = {}
	local wheelbases = {}
	for _, section in ipairs(sections) do
		animationsBySection[section.group] = bindings.get(section.index, secondaryMotionEnabled)

		wheelbases[section.index] = section.wheelbase
			or options.wheelbase
			or inferredWheelbase(modelTable, placement, authoring.group(section, 0))
	end
	if sectionMode == "shared" then
		wheelbases[1] = options.wheelbase or inferredWheelbase(modelTable, placement, nil)
	end
	local wrappedCounts = detailed and {} or nil
	local reportedGroups = detailed and {} or nil
	local modelAxisSign = sectionMode == "shared" and modelAxisSignFor(lods) or 1.0

	for lodIndex = 1, activeCount do
		local root = activeRoots[lodIndex]
		local wrappedCount
		local bodyGroups = detailed and {} or nil
		if sectionMode ~= "shared" then
			wrappedCount = wrapSectionLod(
				root,
				diagnostics,
				sections,
				lodIndex,
				animationsBySection,
				sectionMode == "authored",
				bodyGroups
			)
		else
			wrappedCount = wrapAutomaticLod(
				root,
				diagnostics,
				singlePlacementGroup,
				automaticBodyTargets ~= nil and (automaticBodyTargets)[lodIndex] or nil,
				automaticAnimations,
				bodyGroups
			)
		end
		if wrappedCount == 0 then
			reports.skipped(diagnostics, lods, activeCount, "no body groups wrapped")
			return empty
		end
		if wrappedCounts ~= nil and reportedGroups ~= nil then
			wrappedCounts[lodIndex] = wrappedCount
			reportedGroups[lodIndex] = bodyGroups
		end
	end

	if activeCount > 0 then
		local rootTarget = attachmentTargets[ROOT_NODE_NAME]
		local defaultLabelTarget = rootTarget
		local defaultLabels = references.defaultLabels(metadata)
		local hasDefaultLabel = #defaultLabels > 0
		if defaultLabelTarget == nil and hasDefaultLabel then
			defaultLabelTarget = onlyMappedTarget(attachmentTargets)
		end
		local needsInactiveAnchors = activeCount < #lods
			and (
				references.hasReferences(attachmentBindings, referenceTargets)
				or (defaultLabelTarget ~= nil and hasDefaultLabel)
			)

		if needsInactiveAnchors then
			for lodIndex = activeCount + 1, #lods do
				local lod = dynamicTable(lods[lodIndex])
				local root = lod ~= nil and nodes.get((lod).node) or nil
				if root ~= nil then
					if sectionMode ~= "shared" then
						wrapSectionLod(root, diagnostics, sections, lodIndex, nil, sectionMode == "authored", nil)
					else
						wrapAutomaticLod(
							root,
							diagnostics,
							singlePlacementGroup,
							automaticBodyTargets ~= nil and (automaticBodyTargets)[1] or nil,
							nil,
							nil
						)
					end
					ensureInactiveAttachments(root, diagnostics)
					if rootTarget ~= nil then
						nodes.ensureRootMotionAnchor(root, pivot, diagnostics.wrappers)
					elseif defaultLabelTarget ~= nil then
						nodes.ensureAttachmentAnchor(root, defaultLabelTarget)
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
		attachments = attachmentTargets,
		wrappers = diagnostics.wrappers,
		modelAxisSign = modelAxisSign,
		activeLodCount = activeCount,
		transformatorLodCount = inheritedCount ~= nil and math.max(activeCount, inheritedCount) or nil,
		wheelbases = wheelbases,
		sections = sections,
		report = function()
			reports.applied(diagnostics, activeCount, #lods, #sections)
			if wrappedCounts == nil or reportedGroups == nil then
				return
			end
			for lodIndex = 1, activeCount do
				reports.active(
					diagnostics,
					lodIndex,
					lods[lodIndex],
					activeRoots[lodIndex],
					reportedGroups[lodIndex],
					wrappedCounts[lodIndex],
					nil
				)
			end
			reports.inactive(diagnostics, lods, activeCount)
		end,
	}
end

local module = { apply = addSwayNodes }
return module
