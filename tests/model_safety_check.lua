local harness = dofile("tests/support/harness.lua").new()
local models = dofile("tests/support/models.lua")
local assertions = dofile("tests/assertions.lua")
local modifier = harness.require("apasz_swaying_waying::/swaying_waying/model_modifier.lua")
local config = { intensity = 1, pitchBalance = 1, heaveBalance = 1 }

local partial = models.rail({ 100, 400 })
partial.lods[1].node.mesh = nil
local firstRoot, secondRoot = partial.lods[1].node, partial.lods[2].node
local originalConfig = partial.metadata.transformatorConfig
modifier.modify("tests::/partial.mdl", partial, config)
assertions.equal(partial.metadata.seats[1].group, "RootNode", "unsafe partial adaptation preserves seat references")
assertions.equal(partial.lods[1].node, firstRoot, "skipping preserves the first root identity")
assertions.equal(partial.lods[2].node, secondRoot, "skipping preserves the second root identity")
assertions.equal(secondRoot.mesh, "body.msh", "skipping preserves the complete original hierarchy")
assertions.equal(partial.metadata.transformatorConfig, originalConfig, "skipping preserves authored configuration")
assert(#harness.warnings > 0, "unsafe adaptation reports a reason")

do
	local policy = harness.require("apasz_swaying_waying::/swaying_waying/model_policy.lua")
	local empty = policy.placement({})
	local defaultHeight = policy.pivot({})
	local defaultWheelbase = policy.wheelbase({}, empty)
	for _, invalid in ipairs({ math.huge, 0 / 0, -math.huge }) do
		local model = { boundingInfo = { bbMin = { 0, 0, 0 }, bbMax = { invalid, 1, invalid } } }
		assert(policy.pivot(model) == defaultHeight, "non-finite model heights must not select a pivot limit")
		assert(policy.wheelbase(model, empty) == defaultWheelbase, "non-finite model lengths cannot set wheelbase")
	end
	local model = models.rail({ 120, 400, 1400 })
	model.metadata.swayingWaying = nil
	local original = model.metadata.transformatorConfig
	original.transformator.name = ""
	original.skipFromLod = 1
	modifier.modify("tests::/empty_transformator_name.mdl", model, config)
	assert(original.skipFromLod == 2, "empty names use the carrier default's native LOD limits")
end

for _, key in ipairs({ "transformatorConfig", "transformator", "name", "params" }) do
	local model = models.rail({ 400 })
	local metadata = model.metadata
	local authored = metadata.transformatorConfig
	local owner = key == "transformatorConfig" and metadata or key == "name" and authored.transformator or authored
	owner[key] = false
	local warnings = #harness.warnings
	modifier.modify("tests::/invalid_" .. key .. ".mdl", model, config)
	assert(owner[key] == false, "malformed transformator fields must survive rejection")
	assert(model.lods[1].node.mesh == "body.msh" and metadata.seats[1].group == "RootNode")
	assert(#harness.warnings == warnings + 1 and harness.warnings[#harness.warnings]:find(key, 1, true))
end

for _, sparse in ipairs({ false, true }) do
	local malformed = models.rail({ 100, 400 })
	local lods, metadata = malformed.lods, malformed.metadata
	local originalRoot, secondLod = lods[1].node, lods[2]
	metadata.swayingWaying.skipFromLod = 1
	metadata.seats = nil
	if sparse then
		lods[3], lods[2] = secondLod, nil
	else
		lods.hidden = secondLod
	end
	modifier.modify("tests::/malformed_lods_" .. tostring(sparse) .. ".mdl", malformed, config)
	assert(
		originalRoot.mesh == "body.msh" and originalRoot.children == nil,
		"malformed LOD arrays leave the source hierarchy unchanged"
	)
	assert(metadata.transformatorConfig.params == nil, "malformed LOD arrays install no runtime configuration")
end

local function validateNames(node, names)
	assert(not names[node.name], "adaptation must never introduce duplicate node names: " .. tostring(node.name))
	names[node.name] = true
	for _, child in ipairs(node.children or {}) do
		validateNames(child, names)
	end
end

for _, authored in ipairs({ false, true }) do
	local collision = models.rail({ 400 })
	local root = collision.lods[1].node
	root.mesh = nil
	root.children = {
		{ name = "body-a", mesh = "body.msh", children = { { name = "wheel_a", mesh = "wheel.msh" } } },
		{ name = "body_a", mesh = "body.msh", children = { { name = "wheel_b", mesh = "wheel.msh" } } },
	}
	collision.metadata.railVehicle.config = {
		axles = { "wheel_a", "wheel_b" },
		fakeBogies = {
			{
				{ group = "body-a", position = 5 },
				{ group = "body-a", position = -5 },
				{ group = "body_a", position = 5 },
				{ group = "body_a", position = -5 },
			},
		},
	}

	if authored then
		collision.metadata.swayingWaying.sections = {
			{ group = "body-a", lag = 0 },
			{ group = "body_a", lag = 10 },
		}
	end
	modifier.modify("tests::/collision_" .. tostring(authored) .. ".mdl", collision, config)
	local configured = assert(collision.metadata.transformatorConfig.params.swayingWaying)
	assert(not authored or #configured.sections == 2, "authored colliding suffixes retain independent sections")
	validateNames(collision.lods[1].node, {})
end

local ordinary = models.rail({ 100, 400 })
local camera = ordinary.metadata.cameraConfig.positions[1]
local oldRoot = ordinary.lods[1].node
modifier.modify("tests::/ordinary.mdl", ordinary, config)
assertions.equal(ordinary.lods[1].node, oldRoot, "successful adaptation preserves root identity")
assertions.equal(ordinary.metadata.cameraConfig.positions[1], camera, "camera metadata remains author-owned")
assertions.equal(camera.group, "RootNode", "the stable camera frame remains available")

local meshCollision = models.rail({ 100, 400 })
meshCollision.lods[2].node.children = {
	{ name = "RootNode_swaying_waying_mesh", mesh = "authored.msh" },
	{ name = "RootNode_swaying_waying_mesh_2", mesh = "also_authored.msh" },
}
meshCollision.metadata.lights = { { meshId = "RootNode" } }
modifier.modify("tests::/mesh_collision.mdl", meshCollision, config)
assert(meshCollision.metadata.transformatorConfig.params, "generated mesh names must avoid authored names")
local meshTarget = meshCollision.metadata.lights[1].meshId
assert(meshTarget == "RootNode_swaying_waying_mesh_3", "mesh references use a free name across every LOD")
local function find(root, name)
	if root.name == name then
		return root
	end
	for _, child in ipairs(root.children or {}) do
		local found = find(child, name)
		if found then
			return found
		end
	end
end
for _, lod in ipairs(meshCollision.lods) do
	validateNames(lod.node, {})
	assert(find(lod.node, meshTarget).mesh == "body.msh", "all LODs share the generated mesh reference")
end
assert(
	find(meshCollision.lods[2].node, "RootNode_swaying_waying_mesh").mesh == "authored.msh",
	"authored mesh names remain unchanged"
)

local duplicated = models.rail({ 400 })
duplicated.lods[1].node.children = {
	{ name = "wheel", mesh = "wheel.msh" },
	{ name = "wheel", mesh = "wheel.msh" },
}
duplicated.metadata.railVehicle.config = { axles = { "wheel" } }
modifier.modify("tests::/duplicate_axles.mdl", duplicated, config)
assert(
	duplicated.metadata.transformatorConfig.params.swayingWaying,
	"valid authored duplicate axle names must not prevent adaptation"
)

local unresolved = models.rail({ 400 })
local customConfig = unresolved.metadata.transformatorConfig
customConfig.transformator.name = "missing::/authored.trf"
modifier.modify("tests::/missing_origin.mdl", unresolved, config)
assert(
	customConfig.transformator.name == "missing::/authored.trf" and customConfig.params == nil,
	"unresolved authored callbacks must leave the whole model unchanged"
)

local occupied = models.rail({ 400 })
local occupiedRoot = occupied.lods[1].node
local authorPayload = { ownedByAuthor = true }
occupied.metadata.transformatorConfig.params = { swayingWaying = authorPayload }
modifier.modify("tests::/occupied_namespace.mdl", occupied, config)
assert(
	occupied.metadata.transformatorConfig.params.swayingWaying == authorPayload,
	"an occupied private namespace must not overwrite authored parameters"
)
assert(
	occupiedRoot.mesh == "body.msh" and occupiedRoot.children == nil,
	"namespace conflicts must reject the entire prepared hierarchy"
)

local placeholder = models.rail({ 160, 470, 1410 })
placeholder.metadata.railVehicle.config = {
	axles = { "w1", "w2" },
	fakeBogies = {
		{},
		{ { group = "", position = 0 } },
		{ { group = "RootNode", position = -4.5 }, { group = "RootNode", position = 4.5 } },
	},
}
for _, lod in ipairs(placeholder.lods) do
	lod.node.children = { { name = "w1", mesh = "wheel.msh" }, { name = "w2", mesh = "wheel.msh" } }
end
placeholder.metadata.railVehicle.config.fakeBogies.foreign = { group = "foreign-layout", position = 100 }
modifier.modify("tests::/empty_placement.mdl", placeholder, config)
assert(
	placeholder.metadata.transformatorConfig.params.swayingWaying,
	"empty placement names must not create phantom body groups"
)
assert(
	placeholder.metadata.railVehicle.config.fakeBogies[2][1].group == "",
	"empty native placement placeholders remain unchanged"
)
local fixture = dofile("tests/support/model_fixture.lua")
do
	local constants = harness.require("apasz_swaying_waying::/swaying_waying/constants.lua")
	local visuals = dofile("tests/support/model_visuals.lua")
	local function locomotive()
		local model = models.rail({ 100, 250, 800, 1700 })
		model.metadata.swayingWaying.skipFromLod = 3
		model.metadata.railVehicle.config = {
			axles = { "front", "rear" },
			fakeBogies = { { group = "RootNode", position = 1 }, { group = "RootNode", position = -1 } },
		}
		model.metadata.particleSystem = { emitters = { { child = "RootNode" } } }
		for i, lod in ipairs(model.lods) do
			local children = { { name = "shell", mesh = "shell.msh" } }
			if i <= 2 then
				children[2] = { name = "front", mesh = "front.msh" }
				children[3] = { name = "rear", mesh = "rear.msh" }
			end
			lod.node.mesh = nil
			lod.node.children = { { name = "frame" .. i, transf = fixture.identity(), children = children } }
		end
		model.lods[1].node.children[2] = { name = "windows", mesh = "glass.msh" }
		return model
	end
	local model = locomotive()
	local original = visuals.snapshot(model)
	modifier.modify("tests::/split_fittings.mdl", model, config)
	visuals.validate(original, visuals.snapshot(model), "split fittings")
	local target = model.metadata.seats[1].group
	assert(target == constants.SWAY_CONTENT_NODE and model.metadata.particleSystem.emitters[1].child == target)
	for i, lod in ipairs(model.lods) do
		local pivot = assert(fixture.descendantNamed(lod.node, constants.SWAY_NODE))
		assert(fixture.descendantNamed(pivot, target) and fixture.descendantNamed(pivot, "shell"))
		assert((pivot.animations ~= nil) == (i <= 3), "inactive anchors must remain neutral")
		if i <= 2 then
			local frame = fixture.childNamed(lod.node, "frame" .. i)
			assert(fixture.childNamed(frame, "front") and fixture.childNamed(frame, "rear"))
		end
	end
	local windows = fixture.childNamed(model.lods[1].node, "windows")
	assert(fixture.childNamed(windows, constants.SWAY_NODE .. "_windows"), "separate glass shares the body pivot")
	local shifted = locomotive()
	shifted.lods[2].node.children[1].transf[13] = 1
	modifier.modify("tests::/shifted_frame.mdl", shifted, config)
	assert(not shifted.metadata.transformatorConfig.params, "offset frames cannot share the root attachment")
end

local function bogie(index, wheel)
	return {
		name = "bogie" .. index,
		children = { { name = "frame" .. index, mesh = "frame.msh" }, { name = wheel, mesh = "wheel.msh" } },
	}
end

do
	local constants = harness.require("apasz_swaying_waying::/swaying_waying/constants.lua")
	local visuals = dofile("tests/support/model_visuals.lua")
	local child, descendant = fixture.childNamed, fixture.descendantNamed
	local activeCount = 2
	local function carriage(layout)
		local model = models.rail(layout.boundaries or { 100, 400, 1600 })
		local containerName = layout.wrapper or layout.root
		local wheel = layout.secondWheel or "wheel2"
		local placements = {}
		if layout.inherited then
			model.metadata.transformatorConfig.skipFromLod = layout.inherited
		end
		if layout.automatic then
			model.metadata.swayingWaying = nil
		else
			model.metadata.swayingWaying.skipFromLod = activeCount
		end
		model.metadata.railVehicle.config = { axles = { "wheel1", wheel }, fakeBogies = placements }
		model.metadata.seatProvider = { seats = { { group = containerName } } }
		for index, lod in ipairs(model.lods) do
			local root = lod.node
			root.name, root.mesh = layout.root, nil
			local container = root
			if layout.wrapper then
				container = { name = containerName, animations = { devers_roll = {} } }
				root.children = { container }
			end
			local body = { name = "shell", mesh = "shell.msh" }
			local children = { layout.grouped and { name = "body", children = { body } } or body }
			container.children = children
			local entries = {}
			placements[index] = entries
			if layout.placementFrom and index >= layout.placementFrom then
				entries[1] = { group = containerName, position = 7 }
				entries[2] = { group = containerName, position = -7 }
			end
			if index <= activeCount then
				for _, name in ipairs({ "interior", "door", "light" }) do
					children[#children + 1] = { name = name, mesh = name .. ".msh" }
				end
				child(container, "door").animations = { open_all_doors = {} }
				children[#children + 1] = bogie(1, "wheel1")
				children[#children + 1] = bogie(2, wheel)
			end
			if index <= activeCount or layout.keepGangway then
				local bones = {}
				children[#children + 1] = { name = "gangway", skin = "gangway.msh", children = bones }
				for _, name in ipairs(layout.bones and layout.bones[index] or { "own", "peer" }) do
					bones[#bones + 1] = { name = name }
					entries[#entries + 1] = { group = name, position = 7 }
				end
			end
		end
		return model
	end

	for _, layout in ipairs({
		{ name = "mariyung", root = "RootNode", placementFrom = 1 },
		{ name = "cant", root = "RootNode", placementFrom = 1, wrapper = "devers_roulis" },
		{ name = "e2", root = "RootNode", placementFrom = 3, secondWheel = "wheel1" },
		{ name = "e7", root = "vehicle", grouped = true, bones = { { "own0", "peer0" }, { "own1", "peer1" } } },
		{ name = "e657", root = "root", bones = { { "own", "peer", "jumper" }, { "own", "peer" } } },
		{
			name = "e257",
			root = "RootNode",
			boundaries = { 72, 322, 2450 },
			automatic = true,
			placementFrom = 3,
			keepGangway = true,
		},
		{ name = "681", root = "RootNode", boundaries = { 35, 100, 425, 2000 }, automatic = true },
		{
			name = "two_distant",
			root = "RootNode",
			boundaries = { 35, 100, 175, 425 },
			automatic = true,
			inherited = 1,
		},
	}) do
		local model = carriage(layout)
		local resource = "tests::/skinned_" .. layout.name .. ".mdl"
		local original = visuals.snapshot(model)
		local containerName = model.metadata.seatProvider.seats[1].group
		local warningCount = #harness.warnings
		local originalLimit = model.metadata.transformatorConfig.skipFromLod
		modifier.modify(resource, model, config)
		visuals.validate(original, visuals.snapshot(model), resource)
		assert(#harness.warnings == warningCount, resource)
		assertions.equal(
			model.metadata.transformatorConfig.skipFromLod,
			math.max(originalLimit, activeCount),
			resource .. " extends callbacks only as far as sway requires"
		)
		local anchor = model.metadata.seatProvider.seats[1].group
		assert(anchor ~= containerName, resource .. " passengers must follow the body")
		local suffix = layout.wrapper and "_" .. layout.wrapper or ""
		for index, lod in ipairs(model.lods) do
			local container = assert(descendant(lod.node, containerName))
			local pivot = assert(child(container, constants.SWAY_NODE .. suffix))
			local content = assert(descendant(pivot, anchor))
			if index <= activeCount then
				assert(pivot.animations[constants.HEAVE_ANIMATION])
				assert(descendant(pivot, constants.PITCH_NODE .. suffix).animations[constants.PITCH_ANIMATION])
				assert(descendant(pivot, constants.ROLL_NODE .. suffix).animations[constants.SWAY_ANIMATION])
				for _, name in ipairs({ "shell", "interior", "door", "light" }) do
					assert(descendant(content, name), resource .. " missing moving " .. name)
				end
				assert(child(content, "door").animations.open_all_doors)
				for _, name in ipairs({ "bogie1", "bogie2", "gangway" }) do
					local fixed = assert(child(container, name))
					assert(not descendant(fixed, constants.SWAY_NODE .. "_" .. name))
				end
			else
				assert(pivot.animations == nil, "distant passenger anchor must stay neutral")
			end
			for _, placement in ipairs(model.metadata.railVehicle.config.fakeBogies[index]) do
				assert(placement.group == containerName or descendant(child(container, "gangway"), placement.group))
			end
		end
	end

	local function expectUnsafe(model, case)
		local root = model.lods[1].node
		modifier.modify("tests::/unsafe_simplification_" .. case .. ".mdl", model, config)
		assert(not model.metadata.transformatorConfig.params, "unsafe LOD range accepted: " .. case)
		assert(model.lods[1].node == root and child(root, "shell"), "failed detection must not change earlier LODs")
	end

	local function simplified()
		return carriage({ root = "RootNode", boundaries = { 35, 100, 425 }, automatic = true, keepGangway = true })
	end
	local explicit = simplified()
	explicit.metadata.swayingWaying = { skipFromLod = 3 }
	expectUnsafe(explicit, "explicit")
	local partialBogie = simplified()
	table.insert(partialBogie.lods[3].node.children, bogie(1, "wheel1"))
	expectUnsafe(partialBogie, "partial")
	local gap = simplified()
	gap.lods[2].node, gap.lods[3].node = gap.lods[3].node, gap.lods[2].node
	expectUnsafe(gap, "gap")

	local missingWheel = simplified()
	table.insert(child(missingWheel.lods[1].node, "bogie1").children, { name = "wheel1", mesh = "wheel.msh" })
	expectUnsafe(missingWheel, "missing_wheel")

	local bareFrame = simplified()
	for index = 1, activeCount do
		table.insert(bareFrame.lods[index].node.children, bogie(3, "wheel1"))
	end
	child(bareFrame.lods[2].node, "bogie3").children[2] = nil
	expectUnsafe(bareFrame, "bare_bogie_frame")

	local singleBogie = carriage({ root = "RootNode" })
	local duplicateBone = carriage({ root = "RootNode" })
	local frameTilt = carriage({ root = "RootNode" })
	for index = 1, activeCount do
		local root = singleBogie.lods[index].node
		root.children = { child(root, "shell"), child(root, "bogie1"), child(root, "gangway") }
		local gangway = assert(child(duplicateBone.lods[index].node, "gangway"))
		table.insert(gangway.children, { name = "own" })
		local frame = assert(descendant(frameTilt.lods[index].node, "frame1"))
		frame.animations = { tilt = {} }
	end
	expectUnsafe(singleBogie, "single_direct_bogie")
	expectUnsafe(duplicateBone, "duplicate_placement_bone")
	expectUnsafe(frameTilt, "tilt_inside_bogie")

	for _, nestedLods in ipairs({ { 1 }, { 2 }, { 1, 2 } }) do
		local model = carriage({ root = "RootNode", placementFrom = 1 })
		for _, index in ipairs(nestedLods) do
			local rear = assert(child(model.lods[index].node, "bogie2"), "missing rear bogie")
			rear.children = { { name = "nested", children = rear.children } }
		end
		expectUnsafe(model, "nested_" .. table.concat(nestedLods, "_"))
	end

	local skinnedRoot = carriage({ root = "RootNode" })
	local noRigidBody = carriage({ root = "RootNode" })
	for index = 1, activeCount do
		skinnedRoot.lods[index].node.skin = "root.msh"
		local root = noRigidBody.lods[index].node
		local shell = child(root, "shell")
		shell.mesh, shell.skin = nil, "shell.msh"
		root.children = { shell, child(root, "bogie1"), child(root, "bogie2"), child(root, "gangway") }
	end
	expectUnsafe(skinnedRoot, "skin_root")
	expectUnsafe(noRigidBody, "no_rigid_body")

	local mixedRig = carriage({ root = "vehicle" })
	local second = mixedRig.lods[2].node
	second.name = "other"
	table.insert(second.children, { name = "vehicle", mesh = "fitting.msh", animations = { tilt = {} } })
	expectUnsafe(mixedRig, "same_name_different_role")

	local grouped = carriage({ root = "vehicle", grouped = true })
	for index = 1, activeCount do
		local root = grouped.lods[index].node
		local body = assert(child(root, "body"), "missing grouped body")
		body.children[2] = { name = "locator" }
		root.children = {
			body,
			child(root, "bogie1"),
			child(root, "bogie2"),
			child(root, "gangway"),
			{ name = "rearGangway", skin = "rear.msh", children = { { name = "bone" } } },
		}
	end
	modifier.modify("tests::/grouped_with_locator.mdl", grouped, config)
	local root = grouped.lods[1].node
	assert(descendant(assert(child(root, constants.SWAY_NODE)), "shell"), "empty locators keep the body rigid")
	assert(child(root, "rearGangway"), "a second skinned connector stays outside the pivot")
end

local function tiltingCarriage(peerCount)
	local model = models.rail({ 30, 425, 2000 })
	model.metadata.swayingWaying.skipFromLod = 2
	model.metadata.railVehicle.config = { axles = { "wheel1", "wheel2" }, fakeBogies = {} }
	for index, lod in ipairs(model.lods) do
		lod.node.mesh = nil
		lod.node.children = {
			{ name = "body_tilt", animations = { tilt = {} }, children = { { name = "body", mesh = "body.msh" } } },
			bogie(1, "wheel1"),
			bogie(2, "wheel2"),
		}
		model.metadata.railVehicle.config.fakeBogies[index] = {}
		for peer = 1, peerCount do
			local name = "peer" .. peer
			lod.node.children[#lod.node.children + 1] =
				{ name = "gangway" .. peer, skin = "gangway.msh", children = { { name = name, mesh = "peer.msh" } } }
			for _, offset in ipairs({ 0, 5 }) do
				table.insert(
					model.metadata.railVehicle.config.fakeBogies[index],
					{ group = name, position = peer * 20 + offset }
				)
			end
		end
		if peerCount == 2 then
			lod.node.children = { { name = "devers_roulis", children = lod.node.children } }
		end
	end
	return model
end

do
	local model = tiltingCarriage(1)
	local rear = assert(fixture.childNamed(model.lods[2].node, "bogie2"))
	rear.children[2] = nil
	modifier.modify("tests::/tilt_missing_axle.mdl", model, config)
	assert(not model.metadata.transformatorConfig.params, "a bare bogie frame cannot become a rigid tilt fitting")
end

for _, peerCount in ipairs({ 1, 2 }) do
	local model = tiltingCarriage(peerCount)
	modifier.modify("tests::/skinned_gangways_" .. peerCount .. ".mdl", model, config)
	for index = 1, 2 do
		local root = model.lods[index].node
		local body = assert(fixture.descendantNamed(root, "body_tilt"))
		assert(fixture.descendantNamed(body, "swaying_waying_pivot_body_tilt"), "sway follows the tilting body")
		assert(
			not fixture.descendantNamed(fixture.descendantNamed(root, "bogie1"), "swaying_waying_pivot_bogie1"),
			"bogies stay fixed"
		)
		for peer = 1, peerCount do
			assert(
				model.metadata.railVehicle.config.fakeBogies[index][peer * 2 - 1].group == "peer" .. peer,
				"gangway placement stays on the peer bone"
			)
		end
	end
end

do
	local model = tiltingCarriage(1)
	model.metadata.swayingWaying = nil
	model.lods[2].visibleTo, model.lods[3].visibleFrom = 175, 175
	for index, lod in ipairs(model.lods) do
		local parts = lod.node.children
		local body = parts[1]
		if index < 3 then
			table.insert(body.children, { name = "arm", mesh = "arm.msh", animations = { tilt = {} } })
			table.insert(body.children, {
				name = "blinds",
				skin = "blinds.msh",
				children = { { name = "header" }, { name = "slider", animations = { draw = {} } } },
			})
			table.insert(parts, { name = "pantograph", mesh = "roof.msh" })
		else
			lod.node.children = { body, fixture.childNamed(lod.node, "gangway1") }
		end
	end
	modifier.modify("tests::/local_tilt.mdl", model, config)
	assert(model.metadata.transformatorConfig.params.swayingWaying)
	for index, lod in ipairs(model.lods) do
		local body = assert(fixture.childNamed(lod.node, "body_tilt"), "missing tilt group")
		assert(body.animations.tilt and fixture.childNamed(lod.node, "gangway1"))
		local pivot = fixture.childNamed(body, "swaying_waying_pivot_body_tilt")
		if index < 3 then
			assert(pivot and pivot.animations and fixture.descendantNamed(pivot, "body"), "missing active body pivot")
			assert(fixture.descendantNamed(pivot, "arm").animations.tilt, "preserve nested tilt compensation")
			assert(fixture.descendantNamed(pivot, "slider").animations.draw)
			for _, part in ipairs({ "bogie1", "bogie2", "pantograph" }) do
				assert(fixture.childNamed(lod.node, part), part .. " must stay outside body tilt")
			end
		else
			assert(not pivot or not pivot.animations, "the distant shell no longer follows the tilt group")
		end
	end
end

do
	local analysis = harness.require("apasz_swaying_waying::/swaying_waying/model_analysis.lua")
	local body = { name = "body", animations = { tilt = {} }, children = { { mesh = "body.msh" } } }
	local peer = { name = "peer" }
	local root = { name = "root", children = { body, { skin = "gangway.msh", children = { peer } } } }
	local lods = { { node = root } }
	local placements = { peer = true }
	local axles = { wheel1 = true, wheel2 = true }
	local function classify()
		return analysis.bodyWithSkinnedPlacements(
			{ root },
			placements,
			analysis.index(lods, axles, placements),
			axles,
			true
		)
	end
	local targets, mode = classify()
	assert(mode == "rigidTilt" and targets[1].body, "a unique rigid tilting body is selected")
	root.children[#root.children + 1] = { name = "other", animations = { tilt = {} }, mesh = "other.msh" }
	targets, mode = classify()
	assert(mode == "unsafe" and targets == nil, "ambiguous tilting bodies are rejected")
	root.children[3] = nil
	body.children[#body.children + 1] = { skin = "flex.msh" }
	targets, mode = classify()
	assert(mode == "unsafe" and targets == nil, "unidentified skinned content is not reparented")
	body.children[2] = nil
	local otherRoot = { name = "root", children = { { name = "body", animations = { tilt = {} }, mesh = "body.msh" } } }
	local roots = { root, otherRoot }
	local inconsistentLods = { { node = root }, { node = otherRoot } }
	targets, mode = analysis.bodyWithSkinnedPlacements(
		roots,
		placements,
		analysis.index(inconsistentLods, axles, placements),
		axles,
		true
	)
	assert(mode == "unsafe" and targets == nil, "missing peer bones in another active LOD are rejected")

	root.children[3], root.children[4] = bogie(1, "wheel1"), bogie(2, "wheel2")
	local bone = { name = "slider", animations = { draw = {} } }
	body.children[2] = { skin = "blind.msh", children = { bone } }
	targets, mode = classify()
	assert(mode == "localTilt" and targets[1].body)
	body.children[3] = { name = "arm", animations = { tilt = {} }, mesh = "arm.msh" }
	targets, mode = classify()
	assert(mode == "localTilt" and targets[1].body, "a lone counter-tilt arm cannot become the body")
	body.children[3] = nil
	root.children[5] = { name = "another", animations = { tilt = {} }, mesh = "other.msh" }
	assert(not classify(), "ambiguous sibling bodies must remain unsafe")
	root.children[5] = nil
	placements.slider = true
	assert(not classify(), "independently placed bones cannot follow the body")
	placements.slider = nil
	bone.children = { { name = "nested" } }
	assert(not classify(), "nested rigs are not local accessory bones")
	bone.children, bone.animations = nil, nil
	assert(not classify(), "a static skin may be another gangway")
end
for _, activeCount in ipairs({ 2, 3 }) do
	for _, nestedBogies in ipairs({ false, true }) do
		local tilting = models.rail({ 30, 425, 2000 })
		tilting.metadata.swayingWaying.skipFromLod = activeCount
		tilting.metadata.railVehicle.config = { axles = { "wheel" }, fakeBogies = {} }
		local bodies = {}
		for index, lod in ipairs(tilting.lods) do
			local body = {
				name = "body_tilt",
				transf = models.identity(),
				animations = { tilt = { type = "FILE_REF", params = { id = "authored_tilt.ani" } } },
				children = { { name = "body", mesh = "body.msh" } },
			}
			body.transf[15] = 1.1
			bodies[index] = body
			lod.node.mesh = nil
			lod.node.children = { body }
			if index < 3 then
				local container = nestedBogies and body or lod.node
				container.children[2] = { name = "bogie", children = { { name = "wheel", mesh = "wheel.msh" } } }
			end
			tilting.metadata.railVehicle.config.fakeBogies[index] = {
				{ group = "body_tilt", position = 7.2 },
				{ group = "body_tilt", position = -7.2 },
			}
		end
		modifier.modify(
			"tests::/tilting_lod_" .. activeCount .. "_" .. tostring(nestedBogies) .. ".mdl",
			tilting,
			config
		)
		assert(tilting.metadata.transformatorConfig.params.swayingWaying, "simplified tilting LODs must allow sway")
		local placement = tilting.metadata.railVehicle.config.fakeBogies[1][1].group
		for index, lod in ipairs(tilting.lods) do
			local container = nestedBogies and bodies[index] or lod.node
			local sway =
				assert(fixture.childNamed(container, placement), "placement stays on the same container in every LOD")
			assert(
				fixture.descendantNamed(lod.node, "body_tilt") == bodies[index],
				"the authored tilt node is retained"
			)
			assert(bodies[index].animations.tilt.params.id == "authored_tilt.ani", "authored tilting is retained")
			assert((sway.animations ~= nil) == (index <= activeCount), "only active LODs animate")
			assert(tilting.metadata.railVehicle.config.fakeBogies[index][1].group == placement)
			if index < 3 then
				assert(fixture.childNamed(container, "bogie"), "bogies stay outside procedural motion")
			end
		end
	end
end

local compatibility = harness.require("apasz_swaying_waying::/swaying_waying/model_compatibility.lua")
for _, kind in ipairs({ "train", "tilting", "tram" }) do
	local file = kind == "tilting" and "tilting_train.trf" or "default_" .. kind .. ".trf"
	local alias = "::shared/" .. file
	local canonical = "::/vehicle/" .. (kind == "tram" and "tram" or "train") .. "/shared/" .. file
	assert(
		compatibility.wrapperFor(alias) == compatibility.wrapperFor(canonical),
		"native shorthand uses the native wrapper"
	)
	assert(compatibility.isDirect(alias), "native shorthand retains native LOD policy")
	assert(not compatibility.isDirect("shared/" .. file), "relative custom resources are not native aliases")
	assert(not compatibility.isDirect("custom::shared/" .. file), "another namespace owns its shorthand")
end
local shortNative = models.rail({ 400 })
shortNative.metadata.transformatorConfig.transformator.name = "::shared/default_train.trf"
modifier.modify("tests::/short_native.mdl", shortNative, config)
assert(
	shortNative.metadata.transformatorConfig.params.swayingWaying,
	"native shorthand requires no custom callback lookup"
)
print("Model safety checks passed")
