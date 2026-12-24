local logger = ug_require("apasz_swaying_waying::/swaying_waying/logger.lua") as SwayingWaying.Logger
local constants = ug_require("apasz_swaying_waying::/swaying_waying/constants.lua") as SwayingWaying.Constants
local cache = ug_require("apasz_swaying_waying::/swaying_waying/bounded_cache.lua") as SwayingWaying.Cache
local motion = ug_require("apasz_swaying_waying::/swaying_waying/motion.lua") as SwayingWaying.Motion
local switches = ug_require("apasz_swaying_waying::/swaying_waying/motion_config.lua") as SwayingWaying.MotionConfig
local config = ug_require("apasz_swaying_waying::/swaying_waying/runtime_config.lua") as SwayingWaying.RuntimeConfig
local bindings = ug_require("apasz_swaying_waying::/swaying_waying/animation_bindings.lua") as SwayingWaying.AnimationBindings
local memory = ug_require("apasz_swaying_waying::/swaying_waying/memory_policy.lua") as SwayingWaying.MemoryPolicy

local models: SwayingWaying.BoundedCache<string, SwayingWaying.RuntimeModel> = cache.create(constants.MAX_RUNTIME_VEHICLE_STATES)
local carriages: SwayingWaying.BoundedCache<integer, SwayingWaying.CarriageState> = cache.create(constants.MAX_RUNTIME_VEHICLE_STATES)
local overflow: SwayingWaying.CarriageState | nil = nil
local selectedBudget: SwayingWaying.MemoryBudget | nil = nil

local function compileSection(profile: SwayingWayingMotionProfile, secondary: boolean,
    index: integer, lag: number, wheelbase: number): SwayingWaying.RuntimeSection
    return {
        lag = lag,
        geometry = motion.secondaryGeometry(profile, wheelbase),
        animations = bindings.get(index, secondary),
    }
end

local function compile(source: SwayingWaying.ModelRuntimeConfig): SwayingWaying.CompiledMotion
    local selected = config.validate(source)
    local secondary = config.usesSecondaryAnimations(selected)
    local motionSettings: SwayingWaying.MotionSettings = {
        rollIntensity = selected.intensity * selected.rollBalance,
        pitchIntensity = selected.intensity * selected.pitchBalance,
        heaveIntensity = selected.intensity * selected.heaveBalance,
        curveLeanIntensity = selected.curveLeanIntensity,
        modelAxisSign = source.axisReversed and -1.0 or 1.0,
        profile = source.profile,
        secondaryMotionEnabled = secondary,
    }
    local sections: {SwayingWaying.RuntimeSection} = {}
    if #source.sections == 0 then
        sections[1] = compileSection(source.profile, secondary, 0, 0.0, source.wheelbase)
    else
        for index, section in ipairs(source.sections) do
            sections[index] = compileSection(source.profile, secondary, index, section.lag, section.wheelbase)
        end
    end
    return {
        memoryUsage = selected.memoryUsage or memory.defaultMode,
        sharedWaves = memory.budget(selected.memoryUsage).sharedWaves,
        modelFile = source.modelFile,
        speedDependent = selected.speedDependent,
        trackInfluence = selected.trackInfluence,
        samplingDistance = selected.samplingDistance,
        curveSamplingDistance = selected.curveSamplingDistance,
        curveBalance = selected.curveBalance,
        vehicleVariation = selected.vehicleVariation,
        vehicleFactor = source.vehicleFactor,
        revision = source.revision,
        motion = motionSettings,
        proceduralMotionEnabled = motion.hasProceduralMotion(motionSettings),
        secondaryMotionEnabled = motion.hasSecondaryMotion(motionSettings),
        curveLeanEnabled = switches.roll and switches.curveLean and selected.curveLeanIntensity > 0.0,
        sections = sections,
    }
end

local function model(source: SwayingWaying.ModelRuntimeConfig): SwayingWaying.RuntimeModel
    local existing = cache.get(models, source.modelFile)
    if existing ~= nil and (existing as SwayingWaying.RuntimeModel).revision == source.revision then
        return existing as SwayingWaying.RuntimeModel
    end
    local entry: SwayingWaying.RuntimeModel = {
        source = source, revision = source.revision, originLoaded = false,
    }
    local succeeded, compiled = pcall(compile, source)
    if succeeded then
        entry.compiled = compiled as SwayingWaying.CompiledMotion
        if existing ~= nil and (existing as SwayingWaying.RuntimeModel).compiled == nil then
            logger.info("Sway configuration recovered [model=" .. source.modelFile
                .. ", revision=" .. source.revision .. ", transformator=" .. source.originalTransformator .. "]")
        end
    else
        logger.warnOnce("runtime-config:" .. tostring(source.modelFile) .. ":" .. tostring(source.revision),
            "Disabling sway for invalid model configuration: " .. tostring(compiled)
                .. " [model=" .. tostring(source.modelFile) .. ", revision=" .. tostring(source.revision)
                .. ", transformator=" .. tostring(source.originalTransformator) .. "]")
    end
    cache.put(models, source.modelFile, entry)
    return entry
end

local function get(source: SwayingWaying.ModelRuntimeConfig, entity: integer, purchaseTime: integer,
    time: integer | nil): SwayingWaying.CarriageState | nil
    if time ~= nil then
        cache.advance(carriages, time as integer)
    end
    local existing = cache.get(carriages, entity)
    if existing ~= nil then
        local present = existing as SwayingWaying.CarriageState
        if present.purchaseTime == purchaseTime and present.model.modelFile == source.modelFile
            and present.model.revision == source.revision
        then
            return present
        end
    end
    local compiled = model(source).compiled
    if compiled == nil then
        return nil
    end
    local presentCompiled = compiled as SwayingWaying.CompiledMotion
    local budget = memory.budget(presentCompiled.memoryUsage)
    if budget ~= selectedBudget then
        cache.configure(carriages, budget.carriages, budget.retention)
        selectedBudget = budget
        overflow = nil
    end
    local retained = existing ~= nil or cache.canPut(carriages)
    if not retained and overflow ~= nil then
        local state = overflow as SwayingWaying.CarriageState
        state.purchaseTime, state.model = purchaseTime, presentCompiled
        state.responseTime, state.curveSampleDistance, state.curvature = nil, nil, nil
        state.motionVelocity, state.curveVelocity = 0.0, 0.0
        state.waves, state.waveBasis, state.sample.waves = nil, nil, nil
        state.sample.motionScale, state.sample.curveTilt = 0.0, 0.5
        return state
    end
    local state: SwayingWaying.CarriageState = {
        retained = retained,
        purchaseTime = purchaseTime,
        model = presentCompiled,
        motionVelocity = 0.0,
        curveVelocity = 0.0,
        sample = {
            motionScale = 0, distance = 0, phaseSeed = 0,
            sharedDistance = 0, sharedPhaseSeed = 0, sharedAxisReversed = false,
            curveTilt = 0.5, swayFactor = 1, shortWeight = constants.NEUTRAL_TRACK_SHORT_WEIGHT,
        },
    }
    if retained then
        cache.put(carriages, entity, state)
    else
        overflow = state
        logger.warnOnce("memory-capacity:" .. presentCompiled.memoryUsage,
            "Carriage history budget reached (" .. presentCompiled.memoryUsage .. ", " .. budget.carriages
                .. " per Lua context); excess carriages use motion without retained damping history. "
                .. "Select a larger Memory usage preset when available.")
    end
    return state
end

local module: SwayingWaying.RuntimeState = { get = get, model = model }
return module
