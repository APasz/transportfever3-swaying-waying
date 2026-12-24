local function reference(key, callback)
	return { fileName = "transformator.script@" .. key .. "." .. callback, params = {} }
end

local function create(key)
	local config = {
		updateScript = reference(key, "updateFn"),
		updateParticleSystemScript = reference(key, "updateParticleSystemFn"),
	}
	if key == "any" then
		config.getEmittableModelsScript = reference(key, "getEmittableModelsFn")
		config.computeEmittedModelsScript = reference(key, "computeEmittedModelsFn")
	end
	return config
end

local module = { create = create }
return module
