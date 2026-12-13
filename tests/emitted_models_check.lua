local harness = dofile("tests/support/model_environment.lua").new()
local modifier = harness.require("apasz_swaying_waying::/swaying_waying/model_modifier.lua")
local constants = harness.require("apasz_swaying_waying::/swaying_waying/constants.lua")
local nodes = harness.require("apasz_swaying_waying::/swaying_waying/model_nodes.lua")
local models = dofile("tests/support/models.lua")
local visuals = dofile("tests/support/model_visuals.lua")
local assertions = dofile("tests/assertions.lua")
local settings = { intensity = 1 }
local boxcarFile = "mid_century_boxcars::/waggon/tmbh/mid_century_boxcar_rndm.mdl"
local wheelNames = {
	{ "rear b1 w1", "rear b1 w2", "front b2 w3", "front b2 w4" },
	{ "rear b2 w3", "rear b2 w4", "front b1 w1", "front b1 w2" },
}

local function boxcar(activeLods)
	local model = models.rail({ 100, 300, 1500 })
	model.metadata.seats = nil
	model.metadata.cameraConfig = nil
	model.metadata.swayingWaying.skipFromLod = activeLods
	model.metadata.transformatorConfig = {
		transformator = { name = "emitted_body.trf" },
		skipFromLod = 3,
		params = {
			randomGroups = { { locators = { "RootNode" }, models = { "example::/body.mdl" } } },
		},
	}
	model.metadata.railVehicle.config = { axles = wheelNames[1] }
	for index, lod in ipairs(model.lods) do
		local root = lod.node
		root.mesh = nil
		root.children = { { name = "coupler", mesh = "coupler.msh", transf = models.identity() } }
		for _, name in ipairs(wheelNames[index] or {}) do
			root.children[#root.children + 1] = { name = name, mesh = "wheel.msh", transf = models.identity() }
		end
	end
	return model
end

local function moves(root, target, moving)
	local animations = root.animations or {}
	moving = moving == true
		or animations[constants.SWAY_ANIMATION] ~= nil
		or animations[constants.PITCH_ANIMATION] ~= nil
		or animations[constants.HEAVE_ANIMATION] ~= nil
	if root.name == target then
		return moving
	end
	for _, child in ipairs(root.children or {}) do
		local found = moves(child, target, moving)
		if found ~= nil then
			return found
		end
	end
	return nil
end

local function pose(root, target, parent)
	local world = nodes.multiply(parent or models.identity(), nodes.transform(root))
	if root.name == target then
		return world
	end
	for _, child in ipairs(root.children or {}) do
		local found = pose(child, target, world)
		if found ~= nil then
			return found
		end
	end
end

local function checkEmittedBody(activeLods, emittedOnly)
	local model = boxcar(activeLods)
	local originalPoses = {}
	for index, lod in ipairs(model.lods) do
		if emittedOnly then
			table.remove(lod.node.children, 1)
			lod.node.transf = { 0, 1, 0, 0, -1, 0, 0, 0, 0, 0, 1, 0, index, -2, 3, 1 }
		end
		originalPoses[index] = pose(lod.node, "RootNode")
	end
	local before = visuals.snapshot(model)
	local params = model.metadata.transformatorConfig.params
	local group = params.randomGroups[1]
	local locators = group.locators
	modifier.modify(boxcarFile, model, settings)
	assert(params.swayingWaying, "the emitted-body wagon must adapt")
	assertions.equal(group.locators, locators, "emission locator arrays retain their identity")
	assertions.equal(group.models[1], "example::/body.mdl", "emittable model choices are preserved")
	assert(locators[1] ~= "RootNode", "the emitted body must follow the moving attachment")
	for index, lod in ipairs(model.lods) do
		assertions.equal(moves(lod.node, locators[1]), index <= activeLods, "emitted body follows the sway LOD limit")
		local actual = assert(pose(lod.node, locators[1]), "emission anchors exist in every LOD")
		for component = 1, 16 do
			assertions.near(
				actual[component],
				originalPoses[index][component],
				1e-7,
				"emission neutral pose is preserved"
			)
		end
		for _, name in ipairs(wheelNames[index] or {}) do
			assertions.equal(moves(lod.node, name), false, "authored wheel branches stay outside sway")
		end
	end
	assertions.equal(model.metadata.railVehicle.config.axles, wheelNames[1], "native axle configuration is preserved")
	visuals.validate(before, visuals.snapshot(model), boxcarFile)
	local target = locators[1]
	modifier.modify(boxcarFile, model, settings)
	assertions.equal(locators[1], target, "repeated adaptation keeps the same emission anchor")
end

for _, activeLods in ipairs({ 2, 3 }) do
	for _, emittedOnly in ipairs({ false, true }) do
		checkEmittedBody(activeLods, emittedOnly)
	end
end

local disabled = boxcar(3)
modifier.modify(boxcarFile, disabled, settings, false, { swayEnabled = false, cameraMode = "Disabled" })
assertions.equal(
	disabled.metadata.transformatorConfig.params.randomGroups[1].locators[1],
	"RootNode",
	"disabled sway preserves emission"
)

local unrelated = boxcar(3)
modifier.modify("example::/other_boxcar.mdl", unrelated, settings)
assertions.equal(moves(unrelated.lods[2].node, wheelNames[2][1]), true, "axle aliases apply only to the affected model")

local noBody = boxcar(3)
noBody.metadata.transformatorConfig.params.randomGroups[1].models = {}
for _, lod in ipairs(noBody.lods) do
	table.remove(lod.node.children, 1)
end
modifier.modify(boxcarFile, noBody, settings)
assertions.equal(
	noBody.metadata.transformatorConfig.params.swayingWaying,
	nil,
	"no emitted content needs no motion wrapper"
)

for _, locators in ipairs({ { false }, { [2] = "RootNode" } }) do
	local invalid = boxcar(3)
	local root = invalid.lods[1].node
	local config = invalid.metadata.transformatorConfig
	config.params.randomGroups[1].locators = locators
	modifier.modify(boxcarFile, invalid, settings)
	assertions.equal(config.params.swayingWaying, nil, "invalid emission attachments reject the whole adaptation")
	assertions.equal(config.params.randomGroups[1].locators, locators, "invalid emission attachments survive rollback")
	assertions.equal(#root.children, 5, "rejected emission attachments preserve the hierarchy")
end
print("Emitted model checks passed")
