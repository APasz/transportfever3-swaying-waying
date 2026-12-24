local harness = dofile("tests/support/harness.lua").new()
local references = harness.require("apasz_swaying_waying::/swaying_waying/model_references.lua")
local targets = {
	attachments = { body = "body_content" },
	placements = { body = "body_placement" },
	meshes = { body = "body_mesh" },
}
local metadata = {
	seats = { { group = "body" } },
	seatProvider = { seats = { { group = "body" }, {}, {}, {} } },
	labelList = { labels = { { childId = "body" }, { childId = "" } } },
	lights = { { meshId = "body" } },
	lightSourceList = { lights = { { meshId = "body" } } },
	particleSystem = { emitters = { { child = "body" } } },
	railVehicle = { config = { group = "body", fakeBogies = { { { group = "body" } } } } },
	loadIndicator = { slots = { { childId = "body" } }, configs = { { cargoBay = { childId = "body" } } } },
	transportVehicle = { compartments = { { loadConfigs = { { cargoEntry = { seats = { { group = "body" } } } } } } } },
	cameraConfig = { positions = { { group = "body" } } },
	foreign = { group = "body", nested = { childId = "body" } },
	swayingWaying = { sections = { { group = "body" } } },
	transformatorConfig = {
		params = {
			randomGroups = { { locators = { "body", "fixed" }, models = { "example::/body.mdl" } } },
			foreign = { locators = { "body" } },
		},
	},
}
local placements = references.placements(metadata)
assert(#placements == 1 and placements[1].target == "body" and placements[1].kind == "placement")
local bindings = references.collect(metadata)
assert(references.hasReferences(bindings, targets))
references.retarget(bindings, targets)
assert(metadata.seats[1].group == "body_content")
assert(metadata.seatProvider.seats[1].group == "body_content")
assert(metadata.labelList.labels[1].childId == "body_content")
assert(metadata.lights[1].meshId == "body_mesh")
assert(metadata.lightSourceList.lights[1].meshId == "body_mesh")
assert(metadata.particleSystem.emitters[1].child == "body_content")
assert(metadata.railVehicle.config.fakeBogies[1][1].group == "body_placement")
assert(metadata.loadIndicator.slots[1].childId == "body_content")
assert(metadata.loadIndicator.configs[1].cargoBay.childId == "body_content")
assert(metadata.transportVehicle.compartments[1].loadConfigs[1].cargoEntry.seats[1].group == "body_content")
assert(metadata.railVehicle.config.group == "body")
assert(metadata.cameraConfig.positions[1].group == "body")
assert(metadata.foreign.group == "body" and metadata.foreign.nested.childId == "body")
assert(metadata.swayingWaying.sections[1].group == "body")
assert(metadata.transformatorConfig.params.randomGroups[1].locators[1] == "body_content")
assert(metadata.transformatorConfig.params.randomGroups[1].locators[2] == "fixed")
assert(metadata.transformatorConfig.params.randomGroups[1].models[1] == "example::/body.mdl")
assert(metadata.transformatorConfig.params.foreign.locators[1] == "body")
assert(not references.hasReferences(references.collect(metadata), targets))
do
	local policy = harness.require("apasz_swaying_waying::/swaying_waying/model_policy.lua")
	local first, last = { group = "body" }, { group = "body" }
	local passengers = { cargoTypeSet = { cargoTypesIncluded = { "PASSENGERS" } }, seats = { first } }
	local transport = {
		comfortFactor = 0,
		compartmentsList = {
			{ loadConfigs = { { cargoEntry = passengers } } },
			{ loadConfigs = { { cargoEntry = { seats = { last } } } } },
		},
	}
	local model = { transportVehicle = transport }
	assert(policy.vehicleSettings("tests::/passengers.mdl", model, 1).swayFactor == 1.10)
	references.retarget(references.collect(model), targets)
	assert(first.group == "body_content" and last.group == "body_content", "retarget every compartment's seats")
end
do
	local cargo = metadata.transportVehicle.compartments[1].loadConfigs[1].cargoEntry
	local indices = { 0, 3, 1 }
	cargo.seats = indices
	references.retarget(references.collect(metadata), targets)
	assert(cargo.seats == indices and table.concat(indices, ",") == "0,3,1", "cargo seat indices must stay intact")
	for _, invalid in ipairs({ -1, 4, 1.5, math.huge, 0 / 0, false, "1", { group = "body" } }) do
		cargo.seats = { 0, invalid }
		assert(not pcall(references.collect, metadata), "malformed seat indices must be rejected")
	end
	for _, invalid in ipairs({ { [2] = 0 }, { [0] = 1 }, { 0, [3] = 1 }, { 0, hidden = 1 }, "0" }) do
		cargo.seats = invalid
		assert(not pcall(references.collect, metadata), "cargo seat lists must be dense arrays")
	end
	assert(not pcall(references.collect, { seatProvider = { seats = indices } }), "only cargo lists accept indices")
end
local labels = references.defaultLabels(metadata)
assert(#labels == 1 and labels[1] == metadata.labelList.labels[2])
local root = {}
local original = { [root] = { names = { body = { {} } } } }
references.validate(bindings, targets, original, { [root] = { body_content = 1, body_mesh = 1, body_placement = 1 } })
assert(not pcall(references.validate, bindings, targets, original, { [root] = {} }))
for _, groups in ipairs({ false, { false }, { named = { locators = { "body" } } }, { { locators = { "body" } } } }) do
	local foreign = { transformatorConfig = { params = { randomGroups = groups } } }
	assert(#references.collect(foreign) == 0, "unsupported randomGroups schemas remain opaque")
end
local emptyChoices =
	{ transformatorConfig = { params = { randomGroups = { { models = {}, locators = { "body" } } } } } }
assert(#references.collect(emptyChoices) == 0, "empty model lists do not declare emitted content")
for _, groups in ipairs({
	{ [2] = { models = { "example::/body.mdl" }, locators = { "body" } } },
	{ { models = { "example::/body.mdl" }, locators = false } },
	{ { models = false, locators = { "body" } } },
	{ { models = { false }, locators = { "body" } } },
}) do
	assert(
		not pcall(references.collect, { transformatorConfig = { params = { randomGroups = groups } } }),
		"invalid emission schemas must fail explicitly"
	)
end
print("Model reference checks passed")
