local enum ResourceKind
    "transformator"
    "script"
end

local function locationOf(resourceName: string): string, string
    local owner, path = string.match(resourceName, "^([%w_%-%.]*::)(.*)$")
    return owner or "::", (path or resourceName):match("^(.*/)") or "/"
end

local function directoryOf(resourceName: string): string
    local owner, folder = locationOf(resourceName)
    return owner .. folder
end

local function candidatesFor(name: string, importer: string, kind: ResourceKind): {string}
    if name:find("::", 1, true) then return { name } end
    local owner, folder = locationOf(importer)
    if name:sub(1, 1) == "/" then return { owner .. name, "::" .. name } end
    -- A relative transformator can fall back to its owner's root. A script
    -- instead falls back to the same directory in the base game.
    local fallback = kind == "transformator" and owner .. "/" or "::" .. folder
    return { owner .. folder .. name, fallback .. name }
end

local function withLuaExtension(resourceName: string): string
    if resourceName:match("%.lua$") then
        return resourceName
    end
    return resourceName .. ".lua"
end

local function trfCandidates(name: string, modelFile: string): {string}
    local candidates = candidatesFor(name, modelFile, "transformator")
    for index, candidate in ipairs(candidates) do
        candidates[index] = withLuaExtension(candidate)
    end
    return candidates
end

local function scriptCandidates(
    reference: string,
    transformatorFile: string
): {string}, {string}
    local file, memberPath = reference:match("^(.-)@(.+)$")
    if file == nil then
        file = reference
    end

    local bases = candidatesFor(file, transformatorFile, "script")
    local files: {string} = {}
    for _, base in ipairs(bases) do
        if base:match("%.lua$") or base:match("%.tl$") then
            files[#files + 1] = base
        else
            files[#files + 1] = base .. ".lua"
            files[#files + 1] = base .. ".tl"
        end
    end

    local members: {string} = {}
    if memberPath ~= nil then
        for member in memberPath:gmatch("[^%.]+") do
            members[#members + 1] = member
        end
    end
    return files, members
end

local module: SwayingWaying.ResourcePaths = {
    directory = directoryOf,
    trfCandidates = trfCandidates,
    scriptCandidates = scriptCandidates,
}

return module
