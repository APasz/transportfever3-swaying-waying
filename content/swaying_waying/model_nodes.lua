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
local validation = ug_require("apasz_swaying_waying::/swaying_waying/values.lua")
local dynamicTable = validation.asTable
local dynamicArray = validation.asArray
local safeNodeSuffix = validation.nodeSuffix
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua")

local TRANSFORM_SIZE = 16
local MAX_NODE_DEPTH = constants.MAX_MODEL_NODE_DEPTH
local ROOT_NODE_NAME = constants.ROOT_NODE
local MOVED_MESH_SUFFIX = "_swaying_waying_mesh"

local function nodeTable(value)
	if type(value) == "table" then
		return value
	end
	return nil
end

local function lodRoot(value)
	local lod = dynamicTable(value)
	return lod ~= nil and nodeTable((lod).node) or nil
end

local ROOT_CONTENT_KEYS = {
	mesh = true,
	materials = true,
	skin = true,
	skinMaterials = true,
	meshes = true,
}

local function identityTransform(z)
	return {
		1,
		0,
		0,
		0,
		0,
		1,
		0,
		0,
		0,
		0,
		1,
		0,
		0,
		0,
		z,
		1,
	}
end

local function transformOf(node)
	if node ~= nil and (node).transf ~= nil then
		return (node).transf
	end
	return identityTransform(0.0)
end

local function countNamedNodes(value, target, depth)
	local candidate = dynamicTable(value)
	if candidate == nil or depth > MAX_NODE_DEPTH then
		return 0
	end
	local node = candidate
	local count = node.name == target and 1 or 0
	local children = node.children
	if children ~= nil then
		for _, child in ipairs(children) do
			count = count + countNamedNodes(child, target, depth + 1)
		end
	end
	return count
end

local function multiplyTransforms(left, right)
	local result = {}
	for column = 0, 3 do
		for row = 0, 3 do
			local value = 0.0
			for index = 0, 3 do
				value = value + left[index * 4 + row + 1] * right[column * 4 + index + 1]
			end
			result[column * 4 + row + 1] = value
		end
	end
	return result
end

local function inverseAffineTransform(transform)
	if transform[4] ~= 0 or transform[8] ~= 0 or transform[12] ~= 0 or transform[16] ~= 1 then
		return nil
	end
	local a, b, c = transform[1], transform[5], transform[9]
	local d, e, f = transform[2], transform[6], transform[10]
	local g, h, i = transform[3], transform[7], transform[11]
	local determinant = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)
	if determinant == 0 or not validation.finite(determinant) then
		return nil
	end
	local inverse = {
		(e * i - f * h) / determinant,
		(f * g - d * i) / determinant,
		(d * h - e * g) / determinant,
		0,
		(c * h - b * i) / determinant,
		(a * i - c * g) / determinant,
		(b * g - a * h) / determinant,
		0,
		(b * f - c * e) / determinant,
		(c * d - a * f) / determinant,
		(a * e - b * d) / determinant,
		0,
		0,
		0,
		0,
		1,
	}
	for row = 1, 3 do
		inverse[12 + row] = -(
			inverse[row] * transform[13]
			+ inverse[4 + row] * transform[14]
			+ inverse[8 + row] * transform[15]
		)
	end
	for _, value in ipairs(inverse) do
		if not validation.finite(value) then
			return nil
		end
	end
	return inverse
end

local function nameOf(node, fallback)
	return node.name or fallback
end

local function worldTransform(node, index)
	local world = transformOf(node)
	local parent = index.parents[node]
	while parent ~= nil do
		world = multiplyTransforms(transformOf(parent), world)
		parent = index.parents[parent]
	end
	return world
end

local function sectionFrame(node, index, section, pivotHeight, lod, motionPivot)
	local label = "swayingWaying.sections["
		.. section.index
		.. "] group '"
		.. nameOf(node, section.group)
		.. "' in LOD "
		.. lod
	local world = worldTransform(node, index)
	local inverse = inverseAffineTransform(world)
	assert(inverse ~= nil, label .. " has a singular or non-affine coordinate frame")
	local frame = identityTransform(0.0)
	if section.axes == "group" then
		for column = 0, 2 do
			local offset = column * 4
			local length = math.sqrt(world[offset + 1] ^ 2 + world[offset + 2] ^ 2 + world[offset + 3] ^ 2)
			assert(length > 0 and length < math.huge, label .. " has an invalid axis")
			for row = 1, 3 do
				frame[offset + row] = world[offset + row] / length
			end
		end
		for first = 0, 1 do
			for second = first + 1, 2 do
				local dot = 0.0
				for row = 1, 3 do
					dot = dot + frame[first * 4 + row] * frame[second * 4 + row]
				end
				assert(math.abs(dot) < 0.000001, label .. " has sheared group axes; use axes = 'model'")
			end
		end
	end
	local pivot = section.pivot
	local offset = motionPivot or pivotHeight
	frame[13] = (pivot ~= nil and (pivot).x or world[13]) - frame[9] * offset
	frame[14] = (pivot ~= nil and (pivot).y or world[14]) - frame[10] * offset
	frame[15] = (pivot ~= nil and (pivot).z or pivotHeight) - frame[11] * offset
	local frameInverse = inverseAffineTransform(frame)
	assert(frameInverse ~= nil, label .. " has an invalid motion frame")
	return {
		fromBody = multiplyTransforms(inverse, frame),
		toBody = multiplyTransforms(frameInverse, world),
	}
end

local function hasNodeContent(node)
	for key in pairs(ROOT_CONTENT_KEYS) do
		if (node)[key] ~= nil then
			return true
		end
	end
	return false
end

local function childBranches(children, fixed)
	local hasFixed, hasFree = false, false
	for _, child in ipairs(children) do
		if fixed[child] then
			hasFixed = true
		else
			hasFree = true
		end
		if hasFixed and hasFree then
			break
		end
	end
	return hasFixed, hasFree
end

local function movedMeshName(node, movedMeshes, names)
	local nodeName = nameOf(node, "node")
	if node.name ~= nil and movedMeshes[nodeName] ~= nil then
		return movedMeshes[nodeName]
	end
	local baseName = nodeName .. MOVED_MESH_SUFFIX
	local meshName = baseName
	local suffix = 1
	while names.reserved[meshName] do
		suffix = suffix + 1
		meshName = baseName .. "_" .. suffix
	end
	names.reserved[meshName] = true
	if node.name ~= nil then
		movedMeshes[nodeName] = meshName
	end
	return meshName
end

local function moveNodeContent(node, movedMeshes, names)
	local moved = nil
	local source = node
	for key in pairs(ROOT_CONTENT_KEYS) do
		if source[key] ~= nil then
			if moved == nil then
				moved = { name = movedMeshName(node, movedMeshes, names), transf = identityTransform(0.0) }
			end
			(moved)[key] = source[key]
			source[key] = nil
		end
	end
	return moved
end

local function registry(indices)
	local result = { names = {}, reserved = {} }
	for _, index in pairs(indices) do
		for name in pairs(index.names) do
			result.reserved[name] = true
		end
	end
	return result
end

local function wrapperNames(nodeName, isRoot, names)
	local key = isRoot and "root" or "node:" .. nodeName
	local cached = names.names[key]
	if cached ~= nil then
		return cached
	end
	local baseSuffix = isRoot and "" or "_" .. safeNodeSuffix(nodeName)
	local suffix = baseSuffix
	local index = 1
	while true do
		local wrapped = {
			swayName = constants.SWAY_NODE .. suffix,
			pitchName = constants.PITCH_NODE .. suffix,
			rollName = constants.ROLL_NODE .. suffix,
			contentName = constants.SWAY_CONTENT_NODE .. suffix,
		}
		if
			not names.reserved[wrapped.swayName]
			and not names.reserved[wrapped.pitchName]
			and not names.reserved[wrapped.rollName]
			and not names.reserved[wrapped.contentName]
		then
			names.names[key] = wrapped
			names.reserved[wrapped.swayName] = true
			names.reserved[wrapped.pitchName] = true
			names.reserved[wrapped.rollName] = true
			names.reserved[wrapped.contentName] = true
			return wrapped
		end
		index = index + 1
		suffix = baseSuffix .. "_" .. index
	end
end

local function motionLayer(name, height, child, animation, file)
	local layer = { name = name, transf = identityTransform(height), children = { child } }
	if animation ~= nil then
		local reference = { type = "FILE_REF", params = { id = file } }
		layer.animations = { [animation] = reference }
	end
	return layer
end

local function wrappedMotionNode(wrapped, content, pivot, animations)
	local roll = nil
	if animations ~= nil then
		local names = animations
		roll = names.roll
		if names.pitch ~= nil and names.heave ~= nil then
			local rollNode = motionLayer(wrapped.rollName, 0.0, content, roll, constants.BASE_TILT_ANIMATION)
			local pitchNode =
				motionLayer(wrapped.pitchName, pivot, rollNode, names.pitch, constants.PITCH_ANIMATION_FILE)
			return motionLayer(wrapped.swayName, 0.0, pitchNode, names.heave, constants.HEAVE_ANIMATION_FILE)
		end
	end
	return motionLayer(wrapped.swayName, pivot, content, roll, constants.BASE_TILT_ANIMATION)
end

local function writableChildren(root)
	local children = root.children
	if children ~= nil then
		return children
	end
	local result = {}
	root.children = result
	return result
end

local function ensureAttachmentAnchor(root, target)
	if countNamedNodes(root, target, 0) > 0 then
		return
	end
	local children = writableChildren(root)
	children[#children + 1] = {
		name = target,
		transf = identityTransform(0.0),
	}
end

local function ensureMotionAnchor(node, pivot, wrapped)
	if countNamedNodes(node, wrapped.contentName, 0) > 0 then
		return
	end

	local content = {
		name = wrapped.contentName,
		transf = identityTransform(-pivot),
		children = {},
	}
	local children = writableChildren(node)
	children[#children + 1] = wrappedMotionNode(wrapped, content, pivot, nil)
end

local function ensureRootMotionAnchor(root, pivot, names)
	ensureMotionAnchor(root, pivot, wrapperNames(ROOT_NODE_NAME, true, names))
end

local function wrapNode(node, context, isRoot, animations, frame, sectionNames)
	local nodeName = nameOf(node, "node")
	local wrapped = sectionNames or wrapperNames(nodeName, isRoot, context.model.wrappers)
	local children = node.children or {}
	for _, child in ipairs(children) do
		if child.name == wrapped.swayName then
			return wrapped
		end
	end

	local fixedChildren = {}
	local swayingChildren = {}
	local movedContent = moveNodeContent(node, context.model.references.meshes, context.model.wrappers)
	if movedContent ~= nil then
		swayingChildren[#swayingChildren + 1] = movedContent
	end
	for _, child in ipairs(children) do
		if context.fixedBranches[child] then
			fixedChildren[#fixedChildren + 1] = child
		else
			swayingChildren[#swayingChildren + 1] = child
		end
	end
	local emittedBody = context.model.emissionGroups[nodeName]
		or (isRoot and context.model.emissionGroups[ROOT_NODE_NAME])
	if #swayingChildren == 0 and not emittedBody then
		return nil
	end

	local content = {
		name = wrapped.contentName,
		transf = identityTransform(-context.model.pivot),
		children = swayingChildren,
	}
	local swayNode = wrappedMotionNode(wrapped, content, context.model.pivot, animations)
	if frame ~= nil then
		local present = frame
		swayNode.transf = multiplyTransforms(present.fromBody, transformOf(swayNode))

		content.transf = multiplyTransforms(transformOf(content), present.toBody)
	end
	fixedChildren[#fixedChildren + 1] = swayNode
	node.children = fixedChildren
	return wrapped
end

local function wrapPlacementLocator(node, animations, names, frame, sectionNames)
	local nodeName = nameOf(node, "")
	local children = node.children
	if nodeName == "" or hasNodeContent(node) or node.animations ~= nil or (children ~= nil and #children > 0) then
		return nil
	end
	local wrapped = sectionNames or wrapperNames(nodeName, false, names)

	local originalLocator = {}
	local originalKeys = {}
	for key, value in pairs(node) do
		(originalLocator)[key] = value
		originalKeys[#originalKeys + 1] = key
	end
	for _, key in ipairs(originalKeys) do
		(node)[key] = nil
	end

	local locatorTransform = transformOf(originalLocator)
	originalLocator.transf = identityTransform(0.0)
	local contentTransform = frame ~= nil and (frame).toBody or identityTransform(0.0)

	local content = {
		name = wrapped.contentName,
		transf = contentTransform,
		children = { originalLocator },
	}
	local motionNode = wrappedMotionNode(wrapped, content, 0.0, animations)

	for key, value in pairs(motionNode) do
		(node)[key] = value
	end
	node.transf = locatorTransform
	if frame ~= nil then
		node.transf = multiplyTransforms(locatorTransform, (frame).fromBody)
	end
	return wrapped
end

local function validTransform(value)
	local transform = dynamicArray(value)
	if transform == nil or #transform ~= TRANSFORM_SIZE then
		return false
	end
	for index = 1, TRANSFORM_SIZE do
		if not validation.finite((transform)[index]) then
			return false
		end
	end
	return true
end

local function validPose(value)
	return validTransform(value) and inverseAffineTransform(value) ~= nil
end

local function validateNode(value, checked, names, depth, order)
	if type(value) ~= "table" then
		error("Model children must be node tables")
	end
	local node = value
	if depth > MAX_NODE_DEPTH then
		error("Model hierarchy exceeds the supported depth")
	end
	if checked[node] ~= nil then
		assert(checked[node], "Model hierarchy contains a cycle")
		assert(order == nil, "Indexed hierarchy reuses a node in multiple positions")
		return
	end
	if order ~= nil then
		(order)[#order + 1] = node
	end
	if node.name ~= nil and type(node.name) ~= "string" then
		error("Model node names must be strings")
	end
	if node.name ~= nil and node.name ~= "" then
		local name = node.name
		names[name] = (names[name] or 0) + 1
	end
	if node.transf ~= nil then
		assert(validTransform(node.transf), "Model node transforms must contain 16 finite numbers")
	end
	if node.animations ~= nil and type(node.animations) ~= "table" then
		error("Model node animations must be a table")
	end
	if node.children ~= nil then
		if type(node.children) ~= "table" then
			error("Model node children must be an array")
		end
		local count = validation.arraySize(node.children)
		if count == nil then
			error("Model node children must be a dense array")
		end
		checked[node] = false
		for index = 1, count do
			validateNode((node.children)[index], checked, names, depth + 1, order)
		end
	end
	checked[node] = true
end

local function preorder(root)
	local result = {}
	local names = {}
	validateNode(root, {}, names, 0, result)
	return result, names
end

local function validate(model, original)
	local result = {}
	local candidate = dynamicTable(model)
	local lods = candidate ~= nil and dynamicArray((candidate).lods) or nil
	if lods == nil then
		return result
	end
	assert(validation.arraySize(lods) ~= nil, "Model LODs must be a dense array")
	for _, value in ipairs(lods) do
		local root = lodRoot(value)
		if root ~= nil then
			local names = {}
			validateNode(root, {}, names, 0, nil)
			if original ~= nil then
				local previous = (original)[root]
				assert(previous ~= nil, "Prepared LOD root identity changed")
				for name, count in pairs(names) do
					local entries = previous.names[name]
					assert(
						count <= 1 or (entries ~= nil and count <= #entries),
						"Adaptation introduced a duplicate node name: " .. name
					)
				end
			end
			result[root] = names
		end
	end
	return result
end

local module = {
	get = nodeTable,
	lodRoot = lodRoot,
	preorder = preorder,
	validate = validate,
	identity = identityTransform,
	transform = transformOf,
	countNamed = countNamedNodes,
	multiply = multiplyTransforms,
	inverse = inverseAffineTransform,
	validTransform = validTransform,
	validPose = validPose,
	worldTransform = worldTransform,
	name = nameOf,
	hasContent = hasNodeContent,
	childBranches = childBranches,
	ensureAttachmentAnchor = ensureAttachmentAnchor,
	ensureMotionAnchor = ensureMotionAnchor,
	ensureRootMotionAnchor = ensureRootMotionAnchor,
	registry = registry,
	wrapperNames = wrapperNames,
	sectionFrame = sectionFrame,
	wrap = wrapNode,
	wrapLocator = wrapPlacementLocator,
}
return module
