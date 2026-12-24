local type ScriptKey = SwayingWaying.ScriptKey

local function reference(key: ScriptKey, callback: string): SwayingWaying.ScriptReference
    return { fileName = "transformator.script@" .. key .. "." .. callback, params = {} }
end

local function create(key: ScriptKey): SwayingWaying.TransformatorConfig
    local config: SwayingWaying.TransformatorConfig = {
        updateScript = reference(key, "updateFn"),
        updateParticleSystemScript = reference(key, "updateParticleSystemFn"),
    }
    if key == "any" then
        config.getEmittableModelsScript = reference(key, "getEmittableModelsFn")
        config.computeEmittedModelsScript = reference(key, "computeEmittedModelsFn")
    end
    return config
end

local module: SwayingWaying.TransformatorConfigFactory = { create = create }
return module
