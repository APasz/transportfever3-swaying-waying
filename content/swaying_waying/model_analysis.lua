local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local assert = _tl_compat and _tl_compat.assert or assert
local ipairs = _tl_compat and _tl_compat.ipairs or ipairs
local math = _tl_compat and _tl_compat.math or math
local pairs = _tl_compat and _tl_compat.pairs or pairs
local table = _tl_compat and _tl_compat.table or table
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua")
local logger = ug_require("apasz_swaying_waying::/swaying_waying/logger.lua")
local nodes = ug_require("apasz_swaying_waying::/swaying_waying/model_nodes.lua")
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua")
local compatibility = ug_require("apasz_swaying_waying::/swaying_waying/model_compatibility.lua")
local dynamicTable = validation.asTable
local validWheelbase = validation.wheelbase

local authoring = ug_require("apasz_swaying_waying::/swaying_waying/model_authoring.lua")

local MAX_NODE_DEPTH = constants.MAX_MODEL_NODE_DEPTH

local function hasSkin(node)
	return node.skin ~= nil or node.skinMaterials ~= nil
end

local function visit(node, parent, index, names, placements)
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
	if animations ~= nil and (animations).tilt ~= nil then
		local tilting = index.tilting or {}
		tilting[#tilting + 1] = node
		index.tilting = tilting
	end
	local hasAxle = names[name] == true
	local swayable = not hasAxle and nodes.hasContent(node)
	local rigid = not hasSkin(node)
	if not rigid then
		index.hasSkin = true
	end
	if node.children ~= nil then
		for _, child in ipairs(node.children) do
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

local function build(lods, names, placements)
	local result = {}
	for _, value in ipairs(lods) do
		local lod = dynamicTable(value)
		local root = lod ~= nil and nodes.get((lod).node) or nil
		if root ~= nil and result[root] == nil then
			local index = {
				names = {},
				parents = {},
				axles = {},
				swayable = {},
				rigid = {},
				seen = {},
				hasSkin = false,
			}
			visit(root, nil, index, names, placements)
			result[root] = index
		end
	end
	return result
end

local function countNamed(root, name, indices)
	local entries = indices[root].names[name]
	return entries ~= nil and #entries or 0
end

local function validateSectionGroups(fileName, roots, sections, warn, indices)
	for lodIndex, root in ipairs(roots) do
		local groups = {}
		for _, section in ipairs(sections) do
			groups[authoring.group(section, lodIndex - 1)] = section.index
		end
		local index = indices[root]
		for _, section in ipairs(sections) do
			local group = authoring.group(section, lodIndex - 1)
			local entries = index.names[group]
			if entries == nil or #entries ~= 1 then
				if warn then
					logger.warnOnce(
						"author-section-group:" .. fileName .. ":" .. group,
						"Skipping sway for "
							.. fileName
							.. ": swayingWaying.sections["
							.. section.index
							.. "] group '"
							.. group
							.. "' must occur exactly once in LOD "
							.. (lodIndex - 1)
							.. " (found "
							.. (entries ~= nil and #entries or 0)
							.. ")"
					)
				end
				return false
			end
			local parent = index.parents[entries[1]]
			while parent ~= nil do
				local parentName = nodes.name(parent, "")
				if groups[parentName] ~= nil then
					if warn then
						logger.warnOnce(
							"author-section-overlap:" .. fileName,
							"Skipping sway for "
								.. fileName
								.. ": swayingWaying.sections["
								.. section.index
								.. "] group '"
								.. group
								.. "' is inside section "
								.. groups[parentName]
								.. " group '"
								.. parentName
								.. "' in LOD "
								.. (lodIndex - 1)
						)
					end
					return false
				end
				parent = index.parents[parent]
			end
		end
	end
	return true
end

local function activeLodRoots(fileName, lods, activeCount)
	local roots = {}
	for lodIndex = 1, activeCount do
		local lod = dynamicTable(lods[lodIndex])
		local root = lod ~= nil and nodes.get((lod).node) or nil
		if root == nil then
			logger.warnOnce(
				"missing-root:" .. fileName,
				"Cannot add sway to model without usable LOD root nodes: " .. fileName
			)

			return nil
		end
		roots[lodIndex] = root
	end
	return roots
end

local function collectBodyTargets(node, names, axleBranches, targets, isRoot, depth)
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
	for _, child in ipairs(children) do
		if axleBranches[child] == true then
			hasAxleBranch = true
		else
			hasFreeBranch = true
		end
	end
	if
		not isRoot
		and not compatibility.isBodyContainer(nodeName)
		and nodeName ~= ""
		and hasAxleBranch
		and hasFreeBranch
	then
		targets[nodeName] = true
		return
	end

	if hasAxleBranch then
		for _, child in ipairs(children) do
			if axleBranches[child] == true then
				collectBodyTargets(child, names, axleBranches, targets, false, depth + 1)
			end
		end
	end
end

local function detectedBodyTargets(root, names, indices)
	local detected = {}
	if next(names) == nil then
		return detected
	end

	local axleBranches = indices[root].axles
	collectBodyTargets(root, names, axleBranches, detected, true, 0)

	return detected
end

local function sameStringSet(left, right)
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

local function withinSkin(node, index)
	local parent = index.parents[node]
	while parent ~= nil do
		local current = parent
		if hasSkin(current) then
			return true
		end
		parent = index.parents[current]
	end
	return false
end

local function isLocalSkin(node, placements)
	if node.skin == nil or node.children == nil then
		return false
	end
	local animated = false
	for _, bone in ipairs(node.children) do
		if
			placements[nodes.name(bone, "")]
			or nodes.hasContent(bone)
			or (bone.children ~= nil and #bone.children > 0)
		then
			return false
		end
		if bone.animations ~= nil and next(bone.animations) ~= nil then
			animated = true
		end
	end
	return animated
end

local function hasOnlyLocalSkins(body, index, placements)
	if index.axles[body] or hasSkin(body) or body.children == nil then
		return false
	end
	local visual = nodes.hasContent(body)
	for _, child in ipairs(body.children) do
		if placements[nodes.name(child, "")] then
			return false
		end
		if index.rigid[child] then
			visual = visual or index.swayable[child] == true
		elseif not isLocalSkin(child, placements) then
			return false
		end
	end
	return visual
end

local function rigidPath(node, container, index)
	local current = node
	while current ~= nil and current ~= container do
		if not index.rigid[current] then
			return false
		end
		current = index.parents[current]
	end
	return current == container
end

local function tiltingBody(tilting, index, placements, container, fallback)
	local candidate = nil
	for _, node in ipairs(tilting) do
		local name = nodes.name(node, "")

		local sibling = index.parents[node] == container
		if
			index.swayable[node]
			and not placements[name]
			and (sibling or (not fallback and rigidPath(node, container, index)))
		then
			if candidate ~= nil then
				return nil
			end
			if not index.rigid[node] and (not fallback or not hasOnlyLocalSkins(node, index, placements)) then
				return nil
			end
			candidate = node
		end
	end
	return candidate
end

local function directAxleCount(node, index, axles)
	if node.children == nil or axles[nodes.name(node, "")] then
		return 0
	end
	local count = 0
	for _, part in ipairs(node.children) do
		if index.axles[part] then
			if not axles[nodes.name(part, "")] then
				return 0
			end
			count = count + 1
		end
	end
	return count
end

local IDENTITY = nodes.identity(0)

local function fixedAxleBodies(roots, indices, axles)
	if #roots < 2 or next(axles) == nil then
		return nil
	end
	local separate, combined = false, false
	local bodies = {}
	for _, root in ipairs(roots) do
		local index = indices[root]
		if index.axles[root] then
			if root.name ~= constants.ROOT_NODE or index.hasSkin or nodes.hasContent(root) or root.children == nil then
				return nil
			end
			local children = root.children
			for _, child in ipairs(children) do
				if index.axles[child] then
					local name = nodes.name(child, "")
					if
						bodies[root] ~= nil
						or name == ""
						or #index.names[name] ~= 1
						or child.animations ~= nil
						or not index.swayable[child]
						or directAxleCount(child, index, axles) < 2
					then
						return nil
					end
					if child.transf ~= nil then
						for i, component in ipairs(child.transf) do
							if component ~= IDENTITY[i] then
								return nil
							end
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

local function bogieLayout(container, index, axles, body)
	if container.children == nil then
		return 0, 0, false
	end
	local branches, axleCount = 0, 0
	local direct = true
	local hasBody = body ~= container
	for _, child in ipairs(container.children) do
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

local function skinnedBody(root, placements, index, fallback)
	if not index.hasSkin then
		return nil, "none"
	end
	local container = root
	local children = root.children
	if children ~= nil and #children == 1 then
		local child = (children)[1]
		if compatibility.isBodyContainer(nodes.name(child, "")) then
			container = child
		end
	end

	local hasBone, separatePlacement = false, false
	for name in pairs(placements) do
		local entries = index.names[name]
		if entries ~= nil then
			for _, entry in ipairs(entries) do
				if withinSkin(entry, index) then
					if #entries ~= 1 then
						return nil, "unsafe"
					end
					hasBone = true
				elseif entry ~= container then
					separatePlacement = true
				end
			end
		end
	end
	if not hasBone or separatePlacement then
		return nil, "none"
	end
	if hasSkin(root) or (container ~= root and hasSkin(container)) then
		return nil, "unsafe"
	end
	if index.tilting == nil then
		return container, "container"
	end
	local body = tiltingBody(index.tilting, index, placements, container, fallback)
	if body == nil then
		return nil, "unsafe"
	end
	return body, fallback and "localTilt" or "rigidTilt"
end

local function consistentSkinnedBody(roots, placements, indices, axles, count, fallback)
	local first = nil
	local mode = "none"
	local expectedBogies, expectedAxles = 0, 0

	for lodIndex = 1, count do
		local root = roots[lodIndex]
		local index = indices[root]
		local body, current = skinnedBody(root, placements, index, fallback)
		if body ~= nil then
			local container = current == "container" and body or index.parents[body]
			local branches, axleCount, valid = bogieLayout(container, index, axles, body)
			if current == "container" and branches < 2 and axleCount == 0 then
				body, current = nil, "none"
			elseif not valid or (branches < 2 and current ~= "rigidTilt") then
				return nil, "unsafe"
			elseif lodIndex == 1 then
				expectedBogies, expectedAxles = branches, axleCount
			elseif branches ~= expectedBogies or axleCount ~= expectedAxles then
				return nil, "unsafe"
			end
		end
		if current == "unsafe" or (lodIndex > 1 and current ~= mode) then
			return nil, "unsafe"
		end
		mode = current
		if body ~= nil then
			local name = nodes.name(body, "")
			if name == "" or #index.names[name] ~= 1 or (first ~= nil and first ~= name) then
				return nil, "unsafe"
			end
			first = name
		end
	end
	return first, mode
end

local function bodyWithSkinnedPlacements(roots, placements, indices, axles, automaticRange)
	local count = #roots
	if count == 0 or next(placements) == nil then
		return nil, "none"
	end
	local first, mode = consistentSkinnedBody(roots, placements, indices, axles, count, false)
	if mode == "unsafe" then
		while count > 0 do
			local root = roots[count]
			if indices[root].axles[root] then
				break
			end
			count = count - 1
		end
		if count == 0 or (count < #roots and not automaticRange) then
			return nil, "unsafe"
		end
		first, mode = consistentSkinnedBody(roots, placements, indices, axles, count, true)
		if first == nil then
			return nil, "unsafe"
		end
	end
	if first == nil then
		return nil, mode
	end
	local target = { [first] = true }
	local result = {}
	for i = 1, count do
		result[i] = target
	end
	return result, mode
end

local function placementBodyTargetsByLod(roots, placementGroups, indices)
	if #roots == 0 or next(placementGroups) == nil then
		return nil
	end
	local targetsByLod = {}
	for lodIndex, root in ipairs(roots) do
		local index = indices[root]
		local targets = {}
		for name in pairs(placementGroups) do
			local entries = index.names[name]
			if entries ~= nil and not compatibility.isBodyContainer(name) then
				for _, node in ipairs(entries) do
					if index.swayable[node] then
						if #entries ~= 1 then
							return nil
						end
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

local function bodyTargetsByLod(roots, names, indices)
	if #roots == 0 then
		return nil
	end
	local primaryTargets = detectedBodyTargets(roots[1], names, indices)
	if next(primaryTargets) == nil then
		return nil
	end

	local targetsByLod = {}
	for lodIndex, root in ipairs(roots) do
		local targets = {}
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

local function automaticSections(fileName, roots, targets, placement, indices)
	if #roots == 0 or next(targets) == nil then
		return nil
	end

	local supports = {}
	for group in pairs(targets) do
		local extent = placement.extents[group]
		if extent == nil then
			return nil
		end
		local present = extent
		local span = present.maximum - present.minimum
		if present.count < 2 or not validWheelbase(span) then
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

	table.sort(supports, function(left, right)
		if left.center == right.center then
			return left.group < right.group
		end
		return left.center > right.center
	end)
	for index = 2, #supports do
		if supports[index - 1].center - supports[index].center < constants.MIN_WHEELBASE then
			return nil
		end
	end
	local leadCenter = supports[1].center
	local sections = {}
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

local module = {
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
