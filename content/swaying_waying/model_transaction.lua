local _tl_compat
if (tonumber((_VERSION or ""):match("[%d.]*$")) or 0) < 5.3 then
	local p, m = pcall(require, "compat53.module")
	if p then
		_tl_compat = m
	end
end
local assert = _tl_compat and _tl_compat.assert or assert
local ipairs = _tl_compat and _tl_compat.ipairs or ipairs
local pairs = _tl_compat and _tl_compat.pairs or pairs
local table = _tl_compat and _tl_compat.table or table

local function mapped(value, tables)
	if type(value) == "table" then
		return tables[value] or value
	end
	return value
end

local function discover(value, copies, originals, pending, scope, opaque)
	if type(value) == "table" and copies[value] == nil then
		local source = value
		if scope ~= nil and not (scope)[source] then
			opaque[source] = true
			return
		end
		local copy = {}
		copies[source] = copy
		originals[copy] = source
		pending[#pending + 1] = source
	end
end

local function authorMetatable(source)
	local meta = getmetatable(source)
	assert(meta == nil or type(meta) == "table", "Cannot prepare a model with a protected metatable")
	return meta
end

local function draftGraph(root, scope)
	local copies = { [root] = {} }
	local originals = { [copies[root]] = root }
	local pending = { root }
	local opaque = {}
	local index = 1
	while index <= #pending do
		local source = pending[index]
		index = index + 1
		for key, value in next, source do
			discover(key, copies, originals, pending, scope, opaque)
			discover(value, copies, originals, pending, scope, opaque)
		end
		discover(authorMetatable(source), copies, originals, pending, scope, opaque)
	end
	for _, source in ipairs(pending) do
		local copy = copies[source]
		for key, value in next, source do
			rawset(copy, mapped(key, copies), mapped(value, copies))
		end
		local authorMeta = authorMetatable(source)
		if authorMeta ~= nil then
			assert(scope == nil, "Scoped model preparation requires plain tables")
			setmetatable(copy, copies[authorMeta])
		end
	end
	return copies[root], originals, opaque
end

local function resolveNewTables(originals, opaque)
	local pending = {}
	local seen = opaque
	local function resolveReference(entry)
		local original = originals[entry]
		if original == nil and not seen[entry] then
			seen[entry] = true
			pending[#pending + 1] = entry
		end
		return original
	end

	for draft in pairs(originals) do
		for key, value in next, draft do
			if type(key) == "table" then
				resolveReference(key)
			end
			if type(value) == "table" then
				resolveReference(value)
			end
		end
		local meta = authorMetatable(draft)
		if meta ~= nil then
			resolveReference(meta)
		end
	end

	local movedKeys = {}
	while #pending > 0 do
		local current = table.remove(pending)
		for key, value in next, current do
			if type(key) == "table" and resolveReference(key) ~= nil then
				movedKeys[#movedKeys + 1] = key
			end
			if type(value) == "table" then
				local original = resolveReference(value)
				if original ~= nil then
					rawset(current, key, original)
				end
			end
		end

		while #movedKeys > 0 do
			local key = table.remove(movedKeys)
			rawset(current, originals[key], current[key])
			rawset(current, key, nil)
		end
		local meta = authorMetatable(current)
		if meta ~= nil then
			local original = resolveReference(meta)
			if original ~= nil then
				setmetatable(current, original)
			end
		end
	end
end

local function commit(originals, opaque)
	resolveNewTables(originals, opaque)

	for draft, original in pairs(originals) do
		local meta = authorMetatable(draft)
		if meta ~= nil or getmetatable(original) ~= nil then
			setmetatable(original, mapped(meta, originals))
		end
	end
	for draft, original in pairs(originals) do
		for key in next, original do
			rawset(original, key, nil)
		end
		for key, value in next, draft do
			rawset(original, mapped(key, originals), mapped(value, originals))
		end
	end
end

local function run(model, prepare, scope)
	assert(type(model) == "table", "Model preparation requires a table")
	local draft, originals, opaque = draftGraph(model, scope)

	if prepare(draft) then
		commit(originals, opaque)
	end
	return model
end

local module = { run = run }
return module
