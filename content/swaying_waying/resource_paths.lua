local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local ipairs = _tl_compat and _tl_compat.ipairs or ipairs
local string = _tl_compat and _tl_compat.string or string

local function locationOf(resourceName)
	local owner, path = string.match(resourceName, "^([%w_%-%.]*::)(.*)$")
	return owner or "::", (path or resourceName):match("^(.*/)") or "/"
end

local function directoryOf(resourceName)
	local owner, folder = locationOf(resourceName)
	return owner .. folder
end

local function candidatesFor(name, importer, kind)
	if name:find("::", 1, true) then
		return { name }
	end
	local owner, folder = locationOf(importer)
	if name:sub(1, 1) == "/" then
		return { owner .. name, "::" .. name }
	end

	local fallback = kind == "transformator" and owner .. "/" or "::" .. folder
	return { owner .. folder .. name, fallback .. name }
end

local function withLuaExtension(resourceName)
	if resourceName:match("%.lua$") then
		return resourceName
	end
	return resourceName .. ".lua"
end

local function trfCandidates(name, modelFile)
	local candidates = candidatesFor(name, modelFile, "transformator")
	for index, candidate in ipairs(candidates) do
		candidates[index] = withLuaExtension(candidate)
	end
	return candidates
end

local function scriptCandidates(reference, transformatorFile)
	local file, memberPath = reference:match("^(.-)@(.+)$")
	if file == nil then
		file = reference
	end

	local bases = candidatesFor(file, transformatorFile, "script")
	local files = {}
	for _, base in ipairs(bases) do
		if base:match("%.lua$") or base:match("%.tl$") then
			files[#files + 1] = base
		else
			files[#files + 1] = base .. ".lua"
			files[#files + 1] = base .. ".tl"
		end
	end

	local members = {}
	if memberPath ~= nil then
		for member in memberPath:gmatch("[^%.]+") do
			members[#members + 1] = member
		end
	end
	return files, members
end

local module = {
	directory = directoryOf,
	trfCandidates = trfCandidates,
	scriptCandidates = scriptCandidates,
}

return module
