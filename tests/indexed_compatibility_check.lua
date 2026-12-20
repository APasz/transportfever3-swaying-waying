local fixture = dofile("tests/support/model_fixture.lua")
do
	local env = dofile("tests/support/model_environment.lua").new()
	local modifier = env.require("apasz_swaying_waying::/swaying_waying/model_modifier.lua")
	local constants = env.require("apasz_swaying_waying::/swaying_waying/constants.lua")
	local function indexedModel(group)
		local model = fixture.railModel(nil)
		model.lods[1].node.children = {
			{ name = "cab", children = { { name = "driver", mesh = "driver.msh" } } },
			{ name = "rear", mesh = "rear.msh" },
		}
		model.metadata.cameraConfig = nil
		model.metadata.particleSystem = { emitters = { { child = 0 }, { child = 1 }, { child = "rear" } } }
		model.metadata.seatProvider = {
			seats = {
				{ group = 0 },
				{ group = group, crew = true, animation = "driving", transf = fixture.identity() },
				{ group = "rear" },
			},
		}
		return model
	end
	local model = indexedModel(2)
	modifier.modify("tests::/indexed_seats.mdl", model, { intensity = 1 }, false, {
		swayEnabled = true,
		cameraMode = "Both",
	})
	local seats = model.metadata.seatProvider.seats
	assert(seats[1].group == constants.SWAY_CONTENT_NODE, "the zero-based root seat follows the moving shell")
	assert(seats[2].group == "driver" and seats[3].group == "rear", "resolve preorder indices before adding pivots")
	local emitters = model.metadata.particleSystem.emitters
	assert(emitters[1].child == seats[1].group, "root emitters follow the same pivot as root seats")
	assert(emitters[2].child == "cab" and emitters[3].child == "rear", "emitter anchors retain their original nodes")
	assert(#model.metadata.cameraConfig.positions == 2, "both cameras can follow an indexed driver seat")
	assert(#env.warnings == 0, table.concat(env.warnings, "\n"))
	local legacy = indexedModel(2)
	local transport = legacy.metadata.transportVehicle
	transport.seats, legacy.metadata.seatProvider = legacy.metadata.seatProvider.seats, nil
	modifier.modify("tests::/legacy_transport_seats.mdl", legacy, { intensity = 1 }, false, {
		swayEnabled = true,
		cameraMode = "Both",
	})
	assert(transport.seats[1].group == constants.SWAY_CONTENT_NODE and transport.seats[2].group == "driver")
	assert(#legacy.metadata.cameraConfig.positions == 2, "legacy seats supply the crew camera before game conversion")
	local particles = indexedModel(2)
	particles.metadata.seatProvider = nil
	modifier.modify("tests::/indexed_particles.mdl", particles, { intensity = 1 })
	assert(particles.metadata.particleSystem.emitters[1].child == constants.SWAY_CONTENT_NODE)
	local invalid = indexedModel(2)
	invalid.metadata.particleSystem.emitters[2].child = 4
	modifier.modify("tests::/bad_emitter.mdl", invalid, { intensity = 1 })
	assert(#env.warnings == 1 and not invalid.metadata.transformatorConfig)
	assert(invalid.metadata.seatProvider.seats[1].group == 0 and invalid.metadata.particleSystem.emitters[1].child == 0)
	local sparse = indexedModel(2)
	sparse.metadata.seatProvider.seats[1] = nil
	modifier.modify("tests::/sparse_seats.mdl", sparse, { intensity = 1 })
	assert(not sparse.metadata.transformatorConfig and sparse.metadata.seatProvider.seats[2].group == 2)
	for _, index in ipairs({ -1, 1.5, 4, 2 }) do
		local bad = indexedModel(index)
		if index == 2 then
			bad.lods[1].node.children[2].name = "driver"
		end
		local count = #env.warnings
		modifier.modify("tests::/bad_seat_" .. index .. ".mdl", bad, { intensity = 1 })
		assert(#env.warnings == count + 1 and not bad.metadata.transformatorConfig)
		assert(bad.metadata.seatProvider.seats[1].group == 0, "invalid or ambiguous indices roll back every seat")
	end
end

local function flattened(root)
	local result = {}
	local function visit(node)
		result[#result + 1] = node
		for _, child in ipairs(node.children or {}) do
			visit(child)
		end
	end
	visit(root)
	return result
end

for _, options in ipairs({
	{ swayEnabled = true, cameraMode = "Disabled" },
	{ swayEnabled = true, cameraMode = "Both" },
	{ swayEnabled = false, cameraMode = "Stable" },
}) do
	local env = dofile("tests/support/model_environment.lua").new()
	local builderCalls = 0
	env.overrides["PRR_B6sab_1::/scripts/valvegear_util.lua"] = {
		buildLodTables = function(lods, names, count)
			builderCalls = builderCalls + 1
			assert(names.radiusRodL == "RadiusRodL" and count == 1, "the author's builder receives captured part names")
			local tree = flattened(lods[1].node)
			local parts = {}
			for index, node in ipairs(tree) do
				if node.name == names.radiusRodL then
					parts.radiusRodL = { index = index - 1 }
				end
			end
			return { { count = #tree, parts = parts } }
		end,
	}
	local modifier = env.require("apasz_swaying_waying::/swaying_waying/model_modifier.lua")
	local compatibility = env.require("apasz_swaying_waying::/swaying_waying/model_compatibility.lua")
	local model = fixture.railModel("PRR_B6sab_1::/vehicle.trf")
	model.lods[1].node.children = { { name = "RadiusRodL", transf = fixture.identity(), mesh = "rod.msh" } }
	model.metadata.cameraConfig = nil
	model.metadata.seats = { { crew = true, group = "RootNode", animation = "driving", transf = fixture.identity() } }
	local geometry = { retained = true }
	model.metadata.transformatorConfig.params.valveGear = {
		lods = { { count = 2, parts = { radiusRodL = { index = 1 } } } },
		geo = geometry,
	}
	local file = "PRR_B6sab_1::/locomotive.mdl"
	modifier.modify(file, model, { intensity = 1 }, false, options)
	local gear = model.metadata.transformatorConfig.params.valveGear
	local tree = flattened(model.lods[1].node)
	assert(gear.lods[1].count == #tree and #tree > 2, "hierarchy changes refresh native part counts")
	assert(
		tree[gear.lods[1].parts.radiusRodL.index + 1].name == "RadiusRodL",
		"scripted part indices retain their targets"
	)
	assert(
		gear.geo == geometry and builderCalls == 1,
		"refresh retains solver geometry and delegates to the author API"
	)
	assert(#env.warnings == 0, table.concat(env.warnings, "\n"))
	compatibility.validate(file, model)
	gear.lods[1].count = 2
	assert(not pcall(compatibility.validate, file, model), "offline checking detects stale cached part counts")
end

for _, invalid in ipairs({
	{ value = false, message = "Invalid PRR valve-gear configuration" },
	{ value = { lods = false }, message = "Invalid PRR valve-gear LOD cache" },
	{ value = { lods = { false } }, message = "Invalid PRR valve-gear LOD entry" },
	{
		value = { lods = { { count = 2, parts = { rod = false } } } },
		message = "Invalid PRR valve-gear part cache",
	},
	{
		value = { lods = { { count = 2, parts = { [1] = { index = 1 } } } } },
		message = "Invalid PRR valve-gear part cache",
	},
}) do
	local env = dofile("tests/support/model_environment.lua").new()
	local compatibility = env.require("apasz_swaying_waying::/swaying_waying/model_compatibility.lua")
	local model = fixture.railModel("PRR_B6sab_1::/vehicle.trf")
	model.metadata.transformatorConfig.params.valveGear = invalid.value
	local succeeded, failure = pcall(compatibility.validate, "PRR_B6sab_1::/invalid.mdl", model)
	assert(
		not succeeded and tostring(failure):find(invalid.message, 1, true),
		"invalid caches get explicit diagnostics"
	)
end

do
	local env = dofile("tests/support/model_environment.lua").new()
	env.overrides["PRR_B6sab_1::/scripts/valvegear_util.lua"] = {
		buildLodTables = function()
			return { { count = 1, parts = {} } }
		end,
	}
	local modifier = env.require("apasz_swaying_waying::/swaying_waying/model_modifier.lua")
	local model = fixture.railModel("PRR_B6sab_1::/vehicle.trf")
	model.metadata.transformatorConfig.params.valveGear = {
		lods = { { count = 2, parts = { radiusRodL = { index = 1 } } } },
	}
	local root, children = model.lods[1].node, model.lods[1].node.children
	modifier.modify("PRR_B6sab_1::/broken_adapter.mdl", model, { intensity = 1 })
	assert(root.children == children and #children == 1, "an unsafe adapter leaves the hierarchy unchanged")
	assert(model.metadata.transformatorConfig.params.swayingWaying == nil, "an unsafe adapter cannot install sway")
	assert(#env.warnings == 1, "adapter failures produce a clear model diagnostic")
end
print("Indexed compatibility checks passed")
