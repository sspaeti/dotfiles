-- nvim-cmp source mimicking Obsidian's nldates plugin:
-- type `@today`, `@tomorrow`, `@yesterday`, `@friday`, `@last monday`, `@in 3 days`
-- and it completes to a wikilink like [[2026-12-04]].
local source = {}

local DATE_FORMAT = "%Y-%m-%d"
local DAY = 24 * 60 * 60

local weekdays = { "sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday" }

-- noon avoids DST edge cases when adding whole days
local function today_noon()
	local t = os.date("*t")
	return os.time({ year = t.year, month = t.month, day = t.day, hour = 12 })
end

local function shift(days)
	return today_noon() + days * DAY
end

-- days until the next given weekday (1..7, never today)
local function next_weekday(wday)
	local diff = (wday - os.date("*t").wday) % 7
	return diff == 0 and 7 or diff
end

-- days since the previous given weekday (1..7, never today)
local function last_weekday(wday)
	local diff = (os.date("*t").wday - wday) % 7
	return diff == 0 and 7 or diff
end

local function candidates(query)
	local list = {
		{ "today", shift(0) },
		{ "tomorrow", shift(1) },
		{ "yesterday", shift(-1) },
		{ "next week", shift(7) },
		{ "last week", shift(-7) },
	}
	for i, name in ipairs(weekdays) do
		table.insert(list, { name, shift(next_weekday(i)) })
		table.insert(list, { "next " .. name, shift(next_weekday(i)) })
		table.insert(list, { "last " .. name, shift(-last_weekday(i)) })
	end
	-- "in N days" / "N days ago" when a number is typed
	local n = tonumber(query:match("%d+"))
	if n then
		table.insert(list, { ("in %d days"):format(n), shift(n) })
		table.insert(list, { ("%d days ago"):format(n), shift(-n) })
	end
	return list
end

function source.new()
	return setmetatable({}, { __index = source })
end

function source:is_available()
	-- markdown, plus unnamed/new buffers without a filetype yet (e.g. :enew, later :saveas foo.md)
	local ft = vim.bo.filetype
	return ft == "markdown" or ft == ""
end

function source:get_debug_name()
	return "nldates"
end

function source:get_trigger_characters()
	return { "@" }
end

-- allow spaces so "@last monday" keeps matching
function source:get_keyword_pattern()
	return [[@\%(\w\|\s\)*]]
end

function source:complete(params, callback)
	local line = params.context.cursor_before_line
	local start = line:find("@[%w ]*$")
	if not start then
		return callback({ items = {}, isIncomplete = false })
	end
	-- don't trigger on emails like foo@bar
	if start > 1 and line:sub(start - 1, start - 1):match("[%w._-]") then
		return callback({ items = {}, isIncomplete = false })
	end

	local query = line:sub(start + 1)
	local row = params.context.cursor.row - 1
	local items = {}
	for i, c in ipairs(candidates(query)) do
		local date = os.date(DATE_FORMAT, c[2])
		local link = ("[[%s]]"):format(date)
		table.insert(items, {
			label = "@" .. c[1],
			filterText = "@" .. c[1],
			sortText = ("%03d"):format(i),
			detail = link .. "  " .. os.date("%A", c[2]),
			kind = vim.lsp.protocol.CompletionItemKind.Event,
			textEdit = {
				newText = link,
				range = {
					start = { line = row, character = start - 1 },
					["end"] = { line = row, character = params.context.cursor.col - 1 },
				},
			},
		})
	end
	callback({ items = items, isIncomplete = true })
end

return source
