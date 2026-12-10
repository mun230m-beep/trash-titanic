--[[
	Headless Roblox environment used by tests/run_tests.lua.
	It implements just enough of the engine for NOVA UI to load and run:
	Instance, signals, tweens, services, task scheduling, JSON and the
	executor file API (writefile / readfile / listfiles ...).

	Run with Lua 5.4+ (lupa works too). No Roblox needed.
]]

-- Minimal headless Roblox-like environment, just enough to load and exercise NOVA UI.
local M = {}

math.round = math.round or function(x) return math.floor(x + 0.5) end

-- ---------------------------------------------------------------- types
local Color3 = {}
Color3.__index = Color3
function Color3.new(r, g, b)
	return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3)
end
function Color3.fromRGB(r, g, b)
	return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end
function Color3.fromHSV(h, s, v)
	h = (h or 0) % 1
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p = v * (1 - s)
	local q = v * (1 - f * s)
	local t = v * (1 - (1 - f) * s)
	local r, g, b
	if i == 0 then r, g, b = v, t, p
	elseif i == 1 then r, g, b = q, v, p
	elseif i == 2 then r, g, b = p, v, t
	elseif i == 3 then r, g, b = p, q, v
	elseif i == 4 then r, g, b = t, p, v
	else r, g, b = v, p, q end
	return Color3.new(r, g, b)
end
Color3.fromHex = function(text)
	local clean = tostring(text or ""):gsub("#", "")
	return Color3.fromRGB(tonumber(clean:sub(1, 2), 16) or 0, tonumber(clean:sub(3, 4), 16) or 0, tonumber(clean:sub(5, 6), 16) or 0)
end
Color3.__tostring = function(c) return string.format("Color3(%0.3f,%0.3f,%0.3f)", c.R, c.G, c.B) end

local UDim = {}
UDim.__index = UDim
function UDim.new(s, o) return setmetatable({ Scale = s or 0, Offset = o or 0 }, UDim) end

local UDim2 = {}
UDim2.__index = UDim2
function UDim2.new(xs, xo, ys, yo)
	return setmetatable({ X = UDim.new(xs, xo), Y = UDim.new(ys, yo) }, UDim2)
end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end
UDim2.__tostring = function(u)
	return string.format("UDim2(%s,%s)", tostring(u.X.Offset), tostring(u.Y.Offset))
end

local Vector2 = {}
Vector2.__index = Vector2
function Vector2.new(x, y) return setmetatable({ X = x or 0, Y = y or 0 }, Vector2) end
Vector2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
Vector2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
Vector2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end

local TweenInfo = {}
TweenInfo.__index = TweenInfo
function TweenInfo.new(t, style, dir, rep, rev, delay)
	return setmetatable({ Time = t or 1, Style = style, Direction = dir, RepeatCount = rep or 0,
		Reverses = rev or false, DelayTime = delay or 0 }, TweenInfo)
end

local typeTags = setmetatable({}, { __mode = "k" })

-- ---------------------------------------------------------------- Enum
local enumItemMeta = {}
enumItemMeta.__index = enumItemMeta
enumItemMeta.__tostring = function(self) return "Enum." .. self.EnumType .. "." .. self.Name end

local enumTypeMeta = {}
enumTypeMeta.__index = function(self, name)
	local item = setmetatable({ Name = name, EnumType = rawget(self, "__type"), Value = 0 }, enumItemMeta)
	typeTags[item] = "EnumItem"
	rawset(self, name, item)
	return item
end

local Enum = setmetatable({}, {
	__index = function(self, typeName)
		local t = setmetatable({ __type = typeName }, enumTypeMeta)
		rawset(self, typeName, t)
		return t
	end,
})

-- ---------------------------------------------------------------- typeof
local KNOWN = {}

function typeof(value)
	local tag = typeTags[value]
	if tag then return tag end
	local metatable = getmetatable(value)
	if metatable and KNOWN[metatable] then
		return KNOWN[metatable]
	end
	return type(value)
end

typeTags[Color3.new()] = "Color3"
typeTags[UDim.new()] = "UDim"
typeTags[UDim2.new()] = "UDim2"
typeTags[Vector2.new()] = "Vector2"
typeTags[TweenInfo.new()] = "TweenInfo"
KNOWN[Color3] = "Color3"
KNOWN[UDim] = "UDim"
KNOWN[UDim2] = "UDim2"
KNOWN[Vector2] = "Vector2"
KNOWN[TweenInfo] = "TweenInfo"

-- ---------------------------------------------------------------- signals
local Connection = {}
Connection.__index = Connection
function Connection:Disconnect()
	self.Connected = false
end
Connection.Destroy = Connection.Disconnect

local function newSignal(name)
	local signal = { Name = name, Handlers = {}, Connected = true }
	function signal:Connect(fn)
		local conn = setmetatable({ Handler = fn, Connected = true, Signal = self }, Connection)
		typeTags[conn] = "RBXScriptConnection"
		table.insert(self.Handlers, conn)
		return conn
	end
	function signal:Once(fn) return self:Connect(fn) end
	function signal:Wait()
		coroutine.yield()
	end
	function signal:Fire(...)
		if not self.Connected then return end
		for _, conn in ipairs({ table.unpack(self.Handlers) }) do
			if conn.Connected then
				local ok, err = pcall(conn.Handler, ...)
				if not ok then
					print("[mock] handler error in " .. tostring(self.Name) .. ": " .. tostring(err))
				end
			end
		end
	end
	return signal
end
M.newSignal = newSignal

-- ---------------------------------------------------------------- instances
local Instance = {}
local instanceMeta = {}
KNOWN[instanceMeta] = "Instance"
local EVENT_NAMES = {
	MouseButton1Click = true, MouseButton1Down = true, MouseButton1Up = true,
	MouseEnter = true, MouseLeave = true, InputBegan = true, InputChanged = true,
	InputEnded = true, Changed = true, Focused = true, FocusLost = true,
	TextChanged = true, Activated = true, Destroying = true, Ended = true,
	Completed = true, ChildAdded = true, ChildRemoved = true, AncestryChanged = true,
	TouchTap = true, TouchLongPress = true, TouchMoved = true, TouchEnded = true,
	SelectionChanged = true, DescendantAdded = true, DescendantRemoving = true,
}

local GUIOBJECTS = {
	Frame = true, TextLabel = true, TextButton = true, TextBox = true,
	ScrollingFrame = true, ImageLabel = true, ImageButton = true, CanvasGroup = true,
}

local function classOf(obj) return rawget(obj, "__class") end

instanceMeta.__index = function(self, key)
	local raw = rawget(self, key)
	if raw ~= nil then return raw end
	if key == "ClassName" then return rawget(self, "__class") end
	if key == "AbsoluteSize" then
		local size = rawget(self, "Size")
		return Vector2.new(size and size.X.Offset or 0, size and size.Y.Offset or 0)
	end
	if key == "AbsolutePosition" then return Vector2.new(0, 0) end
	if key == "Children" then return rawget(self, "__children") end
	if key == "IsA" then
		return function(_self, className)
			local c = rawget(_self, "__class")
			if c == className then return true end
			if className == "Instance" then return true end
			if className == "GuiObject" then return GUIOBJECTS[c] == true end
			if className == "LayerCollector" then return c == "ScreenGui" end
			if className == "GuiBase2d" then return GUIOBJECTS[c] == true or c == "ScreenGui" end
			return false
		end
	end
	if key == "FindFirstChild" then
		return function(_self, name)
			for _, child in ipairs(rawget(_self, "__children")) do
				if child.Name == name then return child end
			end
			return nil
		end
	end
	if key == "FindFirstChildOfClass" or key == "FindFirstChildWhichIsA" then
		return function(_self, className)
			local stack = { table.unpack(rawget(_self, "__children")) }
			while #stack > 0 do
				local child = table.remove(stack, 1)
				local c = rawget(child, "__class")
				if c == className or (key == "FindFirstChildWhichIsA" and child:IsA(className)) then
					return child
				end
				for _, grand in ipairs(rawget(child, "__children")) do table.insert(stack, grand) end
			end
			return nil
		end
	end
	if key == "WaitForChild" then
		return function(_self, name) return _self:FindFirstChild(name) end
	end
	if key == "GetChildren" or key == "GetDescendants" then
		return function(_self)
			local out = {}
			for _, child in ipairs(rawget(_self, "__children")) do table.insert(out, child) end
			return out
		end
	end
	if key == "GetPropertyChangedSignal" then
		return function(_self, prop)
			local signals = rawget(_self, "__changed")
			signals[prop] = signals[prop] or newSignal("Changed:" .. prop)
			return signals[prop]
		end
	end
	if key == "Destroy" then
		return function(_self)
			_self:FindFirstChild("x")
			local parent = rawget(_self, "Parent")
			if parent then
				local list = rawget(parent, "__children")
				for i = #list, 1, -1 do
					if list[i] == _self then table.remove(list, i) end
				end
			end
			rawset(_self, "Parent", nil)
			rawset(_self, "__destroyed", true)
		end
	end
	if key == "Clone" then
		return function(_self) return newInstance(rawget(_self, "__class")) end
	end
	if key == "Play" or key == "Stop" or key == "Pause" or key == "Resume" then
		return function() end
	end
	if key == "SetAttribute" then
		return function(_self, name, value) rawget(_self, "__attrs")[name] = value end
	end
	if key == "GetAttribute" then
		return function(_self, name) return rawget(_self, "__attrs")[name] end
	end
	if key == "GetAttributeChangedSignal" then
		return function(_self) return newSignal("AttrChanged") end
	end
	if key == "CaptureFocus" then
		return function(_self) FOCUSED = _self end
	end
	if key == "ReleaseFocus" then
		return function(_self) FOCUSED = nil end
	end
	if key == "GetValue" then
		return function(_self) return rawget(_self, "Value") or 42 end
	end
	if EVENT_NAMES[key] then
		local events = rawget(self, "__events")
		events[key] = events[key] or newSignal(key)
		return events[key]
	end
	-- Unknown properties read as nil, like a missing optional property.
	return nil
end

instanceMeta.__newindex = function(self, key, value)
	if key == "Parent" then
		local old = rawget(self, "Parent")
		if old then
			local list = rawget(old, "__children")
			for i = #list, 1, -1 do
				if list[i] == self then table.remove(list, i) end
			end
		end
		rawset(self, "Parent", value)
		if value then
			table.insert(rawget(value, "__children"), self)
		end
		return
	end
	rawset(self, key, value)
	local events = rawget(self, "__events")
	local changed = events[key]
	if changed then changed:Fire(value) end
	local generic = rawget(self, "__changed") and rawget(self, "__changed")[key]
	if generic then generic:Fire(value) end
end

function newInstance(className)
	local self = setmetatable({
		Name = className,
		ClassName = className,
	}, instanceMeta)
	rawset(self, "__class", className)
	rawset(self, "__children", {})
	rawset(self, "__events", {})
	rawset(self, "__changed", {})
	rawset(self, "__attrs", {})
	rawset(self, "Parent", nil)
	rawset(self, "Enabled", true)
	rawset(self, "Visible", true)
	typeTags[self] = "Instance"
	return self
end

Instance.new = function(className)
	return newInstance(className)
end

-- ---------------------------------------------------------------- tween service
local TweenService = { ClassName = "TweenService" }
function TweenService:Create(instance, info, props)
	local tween = { Instance = instance, Props = props, Playing = false }
	typeTags[tween] = "Tween"
	function tween:Play()
		self.Playing = true
		for key, value in pairs(self.Props) do
			pcall(function() instance[key] = value end)
		end
		local completed = instance.Completed
		if completed then completed:Fire("Completed") end
		local ended = instance.Ended
		if ended then ended:Fire("Completed") end
	end
	tween.Completed = newSignal("Completed")
	tween.Ended = newSignal("Ended")
	function tween:Cancel() self.Playing = false end
	function tween:Pause() self.Playing = false end
	return tween
end

-- ---------------------------------------------------------------- services
local Players = { ClassName = "Players" }
local playerGui = newInstance("PlayerGui")
playerGui.Name = "PlayerGui"
local localPlayer = newInstance("Player")
localPlayer.Name = "LocalPlayer"
rawset(localPlayer, "PlayerGui", playerGui)
function localPlayer:FindFirstChildOfClass(className) return playerGui end
localPlayer.WaitForChild = function(_self, name) return playerGui end
Players.LocalPlayer = localPlayer

local UserInputService = { ClassName = "UserInputService", TouchEnabled = false, KeyboardEnabled = true,
	InputBegan = newSignal("InputBegan"), InputChanged = newSignal("InputChanged"),
	InputEnded = newSignal("InputEnded"), TouchStarted = newSignal("TouchStarted") }
function UserInputService:GetFocusedTextBox() return nil end
function UserInputService:IsKeyDown() return false end
rawset(UserInputService, "GetMouseLocation", function() return Vector2.new(0, 0) end)

local GuiService = { ClassName = "GuiService" }
function GuiService:GetGuiInset() return Vector2.new(0, 36) end

local HttpService = { ClassName = "HttpService" }
local function encode(value)
	local t = type(value)
	if t == "nil" then return "null" end
	if t == "number" then return tostring(value) end
	if t == "boolean" then return value and "true" or "false" end
	if t == "string" then
		return '"' .. value:gsub('[%z\1-\31\\"]', function(c)
			if c == '"' then return '\\"' end
			if c == "\\" then return "\\\\" end
			if c == "\n" then return "\\n" end
			return string.format("\\u%04x", c:byte())
		end) .. '"'
	end
	if t == "table" then
		if rawget(value, "__class") then return "null" end
		local isArray = true
		local count = 0
		for k in pairs(value) do
			count = count + 1
			if type(k) ~= "number" then isArray = false break end
		end
		if isArray and count > 0 then
			local parts = {}
			for i, v in ipairs(value) do parts[i] = encode(v) end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for k, v in pairs(value) do
			parts[#parts + 1] = '"' .. tostring(k) .. '":' .. encode(v)
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return "null"
end
function HttpService:JSONEncode(value) return encode(value) end
function HttpService:JSONDecode(text) return _G.decodeJSON and _G.decodeJSON(text) or nil end

local RunService = { ClassName = "RunService", Heartbeat = newSignal("Heartbeat"),
	RenderStepped = newSignal("RenderStepped"), Stepped = newSignal("Stepped") }
function RunService:IsStudio() return false end
function RunService:IsClient() return true end

local SoundService = { ClassName = "SoundService" }
local stats = { Network = { ServerStatsItem = { ["Data Ping"] = { GetValue = function() return 42 end } } } }
stats.ServerStatsItem = stats.Network.ServerStatsItem

local camera = { ViewportSize = Vector2.new(1280, 720), ClassName = "Camera" }
local workspace = { CurrentCamera = camera, ClassName = "Workspace" }

local services = {
	Players = Players,
	UserInputService = UserInputService,
	GuiService = GuiService,
	HttpService = HttpService,
	RunService = RunService,
	SoundService = SoundService,
	TweenService = TweenService,
	CoreGui = newInstance("CoreGui"),
	Stats = stats,
	Workspace = workspace,
	StarterGui = newInstance("StarterGui"),
	Lighting = newInstance("Lighting"),
}

local gameObj = { ClassName = "DataModel" }
function gameObj:GetService(name)
	if not services[name] then
		services[name] = newInstance(name)
	end
	return services[name]
end

-- ---------------------------------------------------------------- task scheduler
local scheduler = { delayed = {}, deferred = {}, waits = 0 }

local task = {}
function task.wait(seconds) scheduler.waits = scheduler.waits + 1 coroutine.yield() end
function task.delay(seconds, fn, ...)
	table.insert(scheduler.delayed, { at = seconds, fn = fn, args = { ... } })
end
function task.defer(fn, ...)
	table.insert(scheduler.deferred, { fn = fn, args = { ... } })
end
function task.spawn(fn, ...)
	local co = coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then warn("[mock] task.spawn error: " .. tostring(err)) end
	return co
end
function task.cancel() end
function task.synchronize(fn) fn() end

-- run queued work (delayed tasks fire regardless of elapsed time)
function M.runScheduled()
	for _, item in ipairs(scheduler.deferred) do
		local ok, err = pcall(item.fn, table.unpack(item.args))
		if not ok then warn("[mock] deferred error: " .. tostring(err)) end
	end
	scheduler.deferred = {}
	local delayed = scheduler.delayed
	scheduler.delayed = {}
	for _, item in ipairs(delayed) do
		local ok, err = pcall(item.fn, table.unpack(item.args))
		if not ok then warn("[mock] delayed error: " .. tostring(err)) end
	end
	return #delayed
end
M.scheduler = scheduler


-- Tiny JSON decoder for the mock engine.
local decodeJSON

function decodeJSON(text)
	local pos = 1
	local function skip()
		local s, e = text:find("[^ \t\r\n]", pos)
		pos = s or (#text + 1)
	end
	local parseValue

	local function parseString()
		pos = pos + 1
		local out = {}
		while true do
			local c = text:sub(pos, pos)
			if c == "" then error("unterminated string") end
			if c == '"' then
				pos = pos + 1
				break
			end
			if c == "\\" then
				local n = text:sub(pos + 1, pos + 1)
				local map = { n = "\n", t = "\t", r = "\r", b = "\b", f = "\f" }
				if map[n] then
					out[#out + 1] = map[n]
					pos = pos + 2
				elseif n == '"' or n == "\\" or n == "/" then
					out[#out + 1] = n
					pos = pos + 2
				elseif n == "u" then
					out[#out + 1] = string.char(tonumber(text:sub(pos + 2, pos + 5), 16) % 256)
					pos = pos + 6
				else
					error("bad escape at " .. pos)
				end
			else
				out[#out + 1] = c
				pos = pos + 1
			end
		end
		return table.concat(out)
	end

	function parseValue()
		skip()
		local c = text:sub(pos, pos)
		if c == "{" then
			pos = pos + 1
			local obj = {}
			skip()
			if text:sub(pos, pos) == "}" then
				pos = pos + 1
				return obj
			end
			while true do
				skip()
				local key = parseString()
				skip()
				if text:sub(pos, pos) ~= ":" then error("expected colon at " .. pos) end
				pos = pos + 1
				obj[key] = parseValue()
				skip()
				local sep = text:sub(pos, pos)
				pos = pos + 1
				if sep == "}" then break end
				if sep ~= "," then error("bad object at " .. pos) end
			end
			return obj
		elseif c == "[" then
			pos = pos + 1
			local arr = {}
			skip()
			if text:sub(pos, pos) == "]" then
				pos = pos + 1
				return arr
			end
			while true do
				arr[#arr + 1] = parseValue()
				skip()
				local sep = text:sub(pos, pos)
				pos = pos + 1
				if sep == "]" then break end
				if sep ~= "," then error("bad array at " .. pos) end
			end
			return arr
		elseif c == '"' then
			return parseString()
		elseif text:sub(pos, pos + 3) == "true" then
			pos = pos + 4
			return true
		elseif text:sub(pos, pos + 4) == "false" then
			pos = pos + 5
			return false
		elseif text:sub(pos, pos + 3) == "null" then
			pos = pos + 4
			return nil
		end
		local num = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
		if not num or num == "" then error("unexpected char at " .. pos .. ": " .. c) end
		pos = pos + #num
		return tonumber(num)
	end

	return parseValue()
end



_G.decodeJSON = decodeJSON

-- ---------------------------------------------------------------- env
math.clamp = math.clamp or function(v, lo, hi)
	if lo and v < lo then return lo end
	if hi and v > hi then return hi end
	return v
end
math.sign = math.sign or function(v) return v > 0 and 1 or (v < 0 and -1 or 0) end

ENV = {
	Color3 = Color3, UDim = UDim, UDim2 = UDim2, Vector2 = Vector2, TweenInfo = TweenInfo,
	Enum = Enum, Instance = Instance, game = gameObj, workspace = workspace,
	typeof = typeof, task = task, warn = function(msg) print("[warn] " .. tostring(msg)) end,
	math = math, string = string, table = table, os = os, coroutine = coroutine,
	print = print, pcall = pcall, error = error, type = type, tostring = tostring,
	tonumber = tonumber, pairs = pairs, ipairs = ipairs, next = next, select = select,
	unpack = table.unpack, require = function() error("no require") end,
	delay = task.delay, spawn = task.spawn, tick = os.clock, time = os.time,
	assert = assert, setmetatable = setmetatable, getmetatable = getmetatable,
	rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen,
	collectgarbage = collectgarbage, load = load,
	bit32 = bit32, utf8 = utf8,
}

for key, value in pairs(ENV) do
	_G[key] = value
end
ENV._G = ENV
_G.M = M
_G.UserInputService = UserInputService
_G.RunService = RunService
_G.GuiService = GuiService
_G.Players = Players
_G.HttpService = HttpService
_G.Enum = Enum
_G.newSignal = newSignal
