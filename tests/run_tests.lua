--[[
	NOVA UI test suite (headless).

	Run from the repository root:
		lua tests/run_tests.lua
	or with lupa:
		python -c "import lupa; lupa.LuaRuntime().execute('dofile(\"tests/run_tests.lua\")')"

	Every check prints OK or FAIL and the script exits non zero on failure.
]]

local root = (os.getenv("NOVA_ROOT") or ".")
local libraryPath = root .. "/freebuffarena"
local mockPath = root .. "/tests/mock_roblox.lua"

dofile(mockPath)

-- Executor file API backed by a table, so config/layout tests are real.
local FS, FOLDERS = {}, {}
function writefile(path, text) FS[path] = text return true end
function readfile(path) if FS[path] == nil then error("File not found") end return FS[path] end
function isfile(path) return FS[path] ~= nil end
function isfolder(path) return FOLDERS[path] == true end
function makefolder(path) FOLDERS[path] = true return true end
function delfile(path) FS[path] = nil return true end
function listfiles(folder)
	local out = {}
	for path in pairs(FS) do
		if path:sub(1, #folder + 1) == folder .. "/" then
			table.insert(out, path)
		end
	end
	table.sort(out)
	return out
end
function setclipboard(text) _G.clipboard = text end
function identifyexecutor() return "MockExecutor" end
for _, name in ipairs({ "writefile", "readfile", "isfile", "isfolder", "makefolder",
	"listfiles", "delfile", "setclipboard", "identifyexecutor" }) do
	ENV[name] = _G[name]
end

local source = assert(io.open(libraryPath, "rb")):read("*a")
local function loadLibrary()
	return assert(load(source, "freebuffarena", "t", ENV))()
end

local total, failed = 0, 0
local results = {}

local function check(label, condition, detail)
	total = total + 1
	if not condition then
		failed = failed + 1
	end
	local line = string.format("%-58s %s", label,
		condition and "OK" or ("FAIL: " .. tostring(detail)))
	table.insert(results, line)
	if not condition then
		print(line)
	end
	return condition
end

local function group(name)
	table.insert(results, "")
	table.insert(results, "-- " .. name)
end

local function test(name, fn)
	local ok, err = pcall(fn)
	check(name, ok, err)
end

local Nova = loadLibrary()

--==================================================================
group("load")
--==================================================================

check("library loads and returns API", type(Nova) == "table" and type(Nova.CreateWindow) == "function")
check("version is 1.1.0", Nova.Version == "1.1.0", Nova.Version)
check("executor file API detected", Nova.Caps.Files == true)
check("clipboard detected", Nova.Caps.Clipboard == true)
check("eleven built-in themes", #Nova.ThemeManager:ListThemes() == 11, #Nova.ThemeManager:ListThemes())

--==================================================================
group("window")
--==================================================================

local window = Nova:CreateWindow({
	Title = "NOVA Test",
	Subtitle = "headless",
	Size = UDim2.fromOffset(720, 480),
	SaveLayout = false,
})
check("window created", window ~= nil)

test("tabs and sections", function()
	_G.mainTab = window:Tab({ Name = "Main", Icon = "home" })
	_G.secondTab = window:Tab({ Name = "Visuals", Icon = "eye" })
	_G.section = _G.mainTab:Section({ Name = "Combat" })
	_G.leftSection = _G.mainTab:Section({ Name = "Left side", Side = "Left" })
	_G.rightSection = _G.mainTab:Section({ Name = "Right side", Side = "Right" })
	_G.subsection = _G.section:Subsection({ Name = "Aimbot" })
end)

test("size and scale", function()
	local width, height = window:GetSize()
	check("initial size", width == 720 and height == 480, width .. "x" .. height)
	window:SetSize(840, 520)
	width, height = window:GetSize()
	check("SetSize applies", width == 840 and height == 520, width .. "x" .. height)
	window:SetSize(50, 50)
	width, height = window:GetSize()
	check("SetSize clamps to minimum", width >= 380 and height >= 280, width .. "x" .. height)
	window:SetSize(720, 480)
	check("SetScale returns value", window:SetScale(1.1) == 1.1, window:GetScale())
	window:SetScale(1)
	check("Center works", window:Center() == true)
	check("SetCorner", window:SetCorner(12) == 12, window.CornerRadius)
	check("SetTransparency", window:SetTransparency(0.2) == 0.2, window.Transparency)
end)

test("status bar", function()
	window:SetStatus("Farming 12/40")
	check("status stored", window:GetStatus() == "Farming 12/40", window:GetStatus())
	check("status bar visible", window.StatusBar.Visible == true)
	window:SetStatus("")
	check("status bar hidden", window.StatusBar.Visible == false)
	window:SetFooter("NOVA test build")
	check("footer text", window.Footer.Text == "NOVA test build", window.Footer.Text)
end)

test("maximize and restore", function()
	check("maximise", window:Maximize() == true)
	check("is maximised", window:IsMaximized() == true)
	check("fills viewport width", window.Holder.Size.X.Offset == 1280 - 24, window.Holder.Size.X.Offset)
	check("unmaximise", window:Unmaximize() == true)
	check("size restored", window:GetSize() == 720 or select(1, window:GetSize()) == 720, select(1, window:GetSize()))
	window:ToggleMaximize()
	check("toggle maximises", window:IsMaximized() == true)
	window:ToggleMaximize()
	check("toggle restores", window:IsMaximized() == false)
end)

test("blur effect", function()
	check("blur on", window:SetBlur(true) == true)
	check("blur instance exists", window.Blur ~= nil)
	check("blur size", window:SetBlurSize(24) == 24, window.BlurSize)
	check("blur off", window:SetBlur(false) == false)
end)

test("visibility and minimise", function()
	window:Hide()
	check("hidden", window:IsVisible() == false)
	window:Show()
	check("shown", window:IsVisible() == true)
	window:Minimize()
	check("minimised", window:IsMinimized() == true)
	window:Restore()
	check("restored", window:IsMinimized() == false)
end)

test("toggle key", function()
	window:SetToggleKey(Enum.KeyCode.Insert)
	check("toggle key stored", window:GetToggleKey() == Enum.KeyCode.Insert)
	window:SetToggleKey(Enum.KeyCode.RightShift)
	check("hint updated", window.StatusHint.Text:find("RightShift") ~= nil or window.StatusHint.Text ~= "", window.StatusHint.Text)
end)

test("tab badges", function()
	check("badge set", _G.secondTab:SetBadge(4) == true)
	check("badge value", _G.secondTab:GetBadge() == 4, _G.secondTab:GetBadge())
	check("badge visible", _G.secondTab.Badge.Visible == true)
	_G.secondTab:SetBadge(0)
	check("badge cleared", _G.secondTab.Badge.Visible == false)
end)

--==================================================================
group("elements")
--==================================================================

local section = _G.section
local elements = {}

test("button", function()
	local clicks = 0
	elements.button = section:Button({
		Name = "Run",
		Description = "Calls the callback",
		Callback = function() clicks = clicks + 1 end,
	})
	elements.button.Click()
	check("button callback", clicks == 1, clicks)
	elements.button:SetEnabled(false)
	elements.button.Click()
	check("disabled button ignores clicks", clicks == 1, clicks)
	elements.button:SetEnabled(true)
	elements.button.Click()
	check("re-enabled button works", clicks == 2, clicks)
	elements.danger = section:Button({ Name = "Panic", Variant = "Danger", RightText = "F9" })
	check("danger button hint", elements.danger.HintLabel ~= nil)
end)

test("toggle", function()
	local seen = {}
	elements.toggle = section:Toggle({
		Name = "Auto farm",
		Default = true,
		Callback = function(value) table.insert(seen, value) end,
	})
	check("toggle default", elements.toggle:Get() == true)
	elements.toggle:Toggle()
	check("toggle flips", elements.toggle:Get() == false)
	check("toggle callback fired", #seen == 1, #seen)
	elements.toggle:Set(true)
	check("Set is silent", #seen == 1, #seen)
	check("toggle value after silent Set", elements.toggle:Get() == true)
	elements.toggle:SetValue(false)
	check("SetValue fires callback", #seen == 2 and elements.toggle:Get() == false, #seen)
end)

test("slider", function()
	elements.slider = section:Slider({
		Name = "Delay",
		Min = 0,
		Max = 2,
		Step = 0.25,
		Default = 0.5,
	})
	check("slider default", elements.slider:Get() == 0.5, elements.slider:Get())
	elements.slider:Set(0.8)
	check("slider snaps to step", elements.slider:Get() == 0.75, elements.slider:Get())
	elements.slider:Set(99)
	check("slider clamps to max", elements.slider:Get() == 2, elements.slider:Get())
	elements.decimals = section:Slider({
		Name = "Smoothing",
		Min = 0,
		Max = 1,
		Decimals = 3,
		Default = 0.3333,
	})
	check("decimals derive step", elements.decimals:Get() == 0.333, elements.decimals:Get())
	check("decimals label", elements.decimals.ValueLabel.Text == "0.333", elements.decimals.ValueLabel.Text)
	check("label precision follows step", elements.slider.ValueLabel.Text == "2.0", elements.slider.ValueLabel.Text)
end)

test("dropdown", function()
	elements.dropdown = section:Dropdown({
		Name = "Target",
		Options = { "Head", "Torso", "Root" },
		Default = "Torso",
	})
	check("dropdown default", elements.dropdown:Get() == "Torso", elements.dropdown:Get())
	check("dropdown rejects unknown option", elements.dropdown:Set("Nope") == false)
	elements.dropdown:Set("Head")
	check("dropdown set", elements.dropdown:Get() == "Head", elements.dropdown:Get())
	elements.dropdown:SetOptions({ "Alpha", "Beta" })
	check("removed option clears value", elements.dropdown:Get() == nil, elements.dropdown:Get())
	elements.dropdown:SetOptions({ "Head", "Torso", "Root" })
	elements.dropdown:Set("Root")
	check("value after new options", elements.dropdown:Get() == "Root", elements.dropdown:Get())
end)

test("multi dropdown", function()
	elements.multi = section:MultiDropdown({
		Name = "Pickups",
		Options = { "Coin", "Egg", "Chest" },
		Default = { "Coin", "Egg" },
	})
	local values = elements.multi:Get()
	check("multi default", type(values) == "table" and #values == 2, values and #values)
	elements.multi:Set({ "Chest" })
	values = elements.multi:Get()
	check("multi set", #values == 1 and values[1] == "Chest", values and values[1])
	elements.multi:SetOptions({ "Coin" })
	values = elements.multi:Get()
	check("multi prunes removed options", #values == 0, values and #values)
end)

test("input", function()
	elements.input = section:Input({
		Name = "Webhook",
		Default = "https://example.com/hook",
		ClearButton = true,
	})
	check("input default", elements.input:Get() == "https://example.com/hook", elements.input:Get())
	elements.input:Set("x")
	check("input set", elements.input:Get() == "x")
end)

test("text area", function()
	elements.area = section:TextArea({
		Name = "Notes",
		Default = "hello",
		MaxLength = 64,
	})
	check("text area default", elements.area:Get() == "hello", elements.area:Get())
	elements.area:Append(" world")
	check("text area append", elements.area:Get() == "hello world", elements.area:Get())
	elements.area:Clear()
	check("text area clear", elements.area:Get() == "")
end)

test("radio group", function()
	elements.radio = section:RadioGroup({
		Name = "Mode",
		Options = { "Safe", "Fast", "Legit" },
		Default = "Fast",
	})
	check("radio default", elements.radio:Get() == "Fast", elements.radio:Get())
	check("radio rejects unknown", elements.radio:Set("Nope") == false)
	elements.radio:Set("Safe")
	check("radio set", elements.radio:Get() == "Safe", elements.radio:Get())
	check("radio options", #elements.radio:GetOptions() == 3)
end)

test("progress bar", function()
	elements.bar = section:ProgressBar({ Name = "Progress", Default = 20, Max = 200 })
	check("bar default", elements.bar:Get() == 20, elements.bar:Get())
	elements.bar:Add(100)
	check("bar add", elements.bar:Get() == 120, elements.bar:Get())
	elements.bar:Set(999)
	check("bar clamps", elements.bar:Get() == 200, elements.bar:Get())
end)

test("stat and chip", function()
	elements.stat = section:Stat({ Name = "Coins", Default = 0, Caption = "total" })
	elements.stat:Set(1500)
	check("stat set", elements.stat:Get() == "1500", elements.stat:Get())
	elements.chip = section:Chip({ Name = "Status", Text = "Idle", Tone = "Success" })
	elements.chip:Set("Farming")
	check("chip set", elements.chip:Get() == "Farming", elements.chip:Get())
	elements.chip:SetTone("Warning")
end)

test("keybind", function()
	local fired = 0
	elements.keybind = section:Keybind({
		Name = "Start",
		Key = Enum.KeyCode.G,
		Callback = function() fired = fired + 1 end,
	})
	UserInputService.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.G, Position = Vector2.new(0, 0) }, false)
	check("keyboard keybind fires", fired == 1, fired)
	UserInputService.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.G, Position = Vector2.new(0, 0) }, true)
	check("processed input ignored", fired == 1, fired)
	local ok, conflict = elements.keybind:Set(Enum.KeyCode.H)
	check("keybind set", ok == true, conflict)
	elements.mouseBind = section:Keybind({ Name = "Mouse bind", Key = Enum.UserInputType.MouseButton2 })
	UserInputService.InputBegan:Fire({ UserInputType = Enum.UserInputType.MouseButton2, Position = Vector2.new(0, 0) }, false)
	check("mouse keybind accepted", elements.mouseBind ~= nil)
	check("second bind for key", section:Keybind({ Name = "Other", Key = Enum.KeyCode.H }) ~= nil)
end)

test("keybind conflict", function()
	local first = section:Keybind({ Name = "Conflict A", Key = Enum.KeyCode.Y })
	local second = section:Keybind({ Name = "Conflict B", Key = Enum.KeyCode.U })
	local ok, conflict = second:Set(Enum.KeyCode.Y)
	check("conflict rejected", ok == false)
	check("conflict returns entry", type(conflict) == "table", conflict)
end)

test("keybind manager", function()
	local all = Nova.Keybinds:GetAll()
	check("GetAll returns entries", #all > 0, #all)
	Nova.Keybinds:SetEnabled(false)
	check("disabled state", Nova.Keybinds.Enabled == false)
	Nova.Keybinds:SetEnabled(true)
	check("keybind list overlay built", Nova.KeybindOverlay ~= nil)
end)

test("colorpicker", function()
	elements.picker = section:Colorpicker({ Name = "ESP", Default = Color3.fromRGB(255, 0, 0) })
	check("colorpicker default", elements.picker:Get() ~= nil)
	elements.picker:Set(Color3.fromRGB(0, 255, 0))
	check("colorpicker set", typeof(elements.picker:Get()) == "Color3")
end)

test("label paragraph divider", function()
	check("label", section:Label({ Name = "Hello" }) ~= nil)
	check("paragraph", section:Paragraph({ Title = "Info", Content = "text" }) ~= nil)
	check("divider", section:Divider({ Name = "More" }) ~= nil)
	check("subsection elements", _G.subsection:Slider({ Name = "Smooth", Min = 0, Max = 1, Default = 0.5 }) ~= nil)
end)

test("stable ids", function()
	check("readable id", elements.toggle.Id == "main_combat_auto_farm", elements.toggle.Id)
	local explicit = section:Toggle({ Name = "Pinned", Id = "my_stable_id" })
	check("explicit id honoured", explicit.Id == "my_stable_id", explicit.Id)
	local duplicate = section:Toggle({ Name = "Pinned", Id = "my_stable_id" })
	check("duplicate id suffixed", duplicate.Id ~= "my_stable_id" and duplicate.Id:find("my_stable_id") == 1, duplicate.Id)
end)

test("search", function()
	window:Search("auto farm")
	check("matching row highlighted", elements.toggle.SearchMatched == true)
	check("non matching row dimmed", elements.bar.SearchMatched == false)
	window:Search("zzzzz")
	check("no results hint", window.SearchHint.Visible == true)
	window:Search("")
	check("search cleared", window.SearchHint.Visible == false)
end)

--==================================================================
group("themes")
--==================================================================

test("theme switching", function()
	for _, name in ipairs(Nova.ThemeManager:ListThemes()) do
		Nova:SetTheme(name)
	end
	check("theme after loop", Nova.ThemeManager.Current ~= nil, Nova.ThemeManager.Current)
	check("invalid theme rejected", Nova:SetTheme("Nope") == false)
	Nova:SetTheme("Dark")
end)

test("accent and colors", function()
	Nova:SetAccent(Color3.fromRGB(10, 200, 120))
	check("accent applied", math.abs(Nova.Theme.Accent.G - 200 / 255) < 0.01, Nova.Theme.Accent.G)
	Nova.ThemeManager:SetColor("Border", Color3.fromRGB(90, 90, 90))
	check("color override", math.abs(Nova.Theme.Border.R - 90 / 255) < 0.01)
	Nova:SetTheme("Dark")
end)

test("custom themes", function()
	check("create", Nova.ThemeManager:CreateTheme("MyTheme", Nova.Themes.Ocean, true) == true)
	check("selectable", Nova:SetTheme("MyTheme") ~= false)
	local text = Nova.ThemeManager:ExportTheme("MyTheme")
	check("export", type(text) == "string" and #text > 10, text)
	check("import", Nova.ThemeManager:ImportTheme("Imported", text, true) == true)
	check("delete custom", Nova.ThemeManager:DeleteCustomTheme("Imported") == true)
	Nova.ThemeManager:DeleteCustomTheme("MyTheme")
	Nova:SetTheme("Dark")
end)

test("rgb", function()
	check("rgb on", Nova.ThemeManager:SetRGB(true) == true)
	check("rgb speed", Nova.ThemeManager:SetRGBSpeed(0.2) == 0.2, Nova.ThemeManager.RGBSpeed)
	check("rgb off", Nova.ThemeManager:SetRGB(false) == false)
	Nova.ThemeManager:SetRGBSpeed(0.06)
end)

--==================================================================
group("notifications")
--==================================================================

test("basic notifications", function()
	Nova.Notify({ Title = "Hello", Description = "World", Type = "Success", Duration = 2 })
	Nova.Notify("simple string")
	Nova.Notify("Title", "Body")
	Nova:NotifySuccess("Done", "all good")
	Nova:NotifyError("Oops")
	Nova:NotifyWarning("Careful", "watch out")
	check("notifications created", Nova.Notification:Count() > 0, Nova.Notification:Count())
end)

test("positions", function()
	check("top left", Nova.Notification:SetPosition("TopLeft") == true)
	check("invalid", Nova.Notification:SetPosition("Nowhere") == false)
	Nova.Notification:SetPosition("BottomRight")
end)

test("actions and persistence", function()
	Nova.Notification:Clear()
	local clicked = false
	local entry = Nova.Notify({
		Title = "Update available",
		Description = "Version 1.1",
		Duration = 0,
		Key = "update",
		Actions = { { Text = "Later", Callback = function() clicked = true end } },
	})
	check("entry with actions", entry ~= nil and entry.Instance ~= nil)
	check("key stored", entry.Key == "update", entry.Key)
	local count = Nova.Notification:Count()
	Nova.Notify({ Title = "Update available", Description = "again", Duration = 0, Key = "update" })
	check("dedupe by key", Nova.Notification:Count() == count, Nova.Notification:Count())
end)

test("max visible", function()
	Nova.Notification:Clear()
	Nova.Notification:SetMaxVisible(4)
	for index = 1, 6 do
		Nova.Notify({ Title = "n" .. index, Duration = 0 })
	end
	check("respects max visible", Nova.Notification:Count() <= 4, Nova.Notification:Count())
	Nova.Notification:SetMaxVisible(2)
	check("lowering closes extras", Nova.Notification:Count() <= 2, Nova.Notification:Count())
	Nova.Notification:SetMaxVisible(4)
	Nova.Notification:Clear()
end)

--==================================================================
group("configurations")
--==================================================================

test("save and load round trip", function()
	elements.toggle:Set(false)
	elements.slider:Set(0.75)
	elements.dropdown:Set("Head")
	elements.input:Set("saved text")
	check("save", Nova:SaveConfig("profile") == true)
	check("file written", FS["NovaUI/profile.json"] ~= nil)
	elements.toggle:Set(true)
	elements.slider:Set(1.5)
	elements.dropdown:Set("Torso")
	elements.input:Set("changed")
	check("load", Nova:LoadConfig("profile") == true)
	check("toggle restored", elements.toggle:Get() == false, elements.toggle:Get())
	check("slider restored", elements.slider:Get() == 0.75, elements.slider:Get())
	check("dropdown restored", elements.dropdown:Get() == "Head", elements.dropdown:Get())
	check("input restored", elements.input:Get() == "saved text", elements.input:Get())
end)

test("config list rename delete", function()
	local names = Nova.Config:List()
	check("list contains profile", names[1] == "profile", names[1])
	check("rename", Nova.Config:Rename("profile", "profile2") == true)
	check("renamed file", FS["NovaUI/profile2.json"] ~= nil)
	check("delete", Nova.Config:Delete("profile2") == true)
	check("file removed", FS["NovaUI/profile2.json"] == nil)
end)

test("invalid names", function()
	check("path traversal rejected", Nova:SaveConfig("../evil") == false)
	check("empty name rejected", Nova:SaveConfig("") == false)
end)

test("export and import", function()
	elements.toggle:SetValue(true)
	Nova:SaveConfig("exported")
	local text = Nova.Config:Export("exported")
	check("export returns json", type(text) == "string" and text:find("Values") ~= nil, text and #text)
	Nova.Config:Delete("exported")
	check("import", Nova.Config:Import("imported", text, true, false) == true)
	check("imported file", FS["NovaUI/imported.json"] ~= nil)
	elements.toggle:Set(false)
	check("load imported", Nova:LoadConfig("imported") == true)
	check("imported value applied", elements.toggle:Get() == true, elements.toggle:Get())
	check("import rejects garbage", Nova.Config:Import("bad", "not json", true, false) == false)
end)

test("corrupted file", function()
	FS["NovaUI/broken.json"] = "{nope"
	local ok, err = Nova:LoadConfig("broken")
	check("corrupted rejected", ok == false, ok)
	check("clear message", type(err) == "string" and #err > 0, err)
end)

test("autoload", function()
	Nova.Config:SetAutoLoad(true)
	elements.toggle:SetValue(true)
	Nova:SaveConfig("autoload_cfg")
	elements.toggle:Set(false)
	Nova.Config:LoadAutoload()
	check("autoload restored", elements.toggle:Get() == true, elements.toggle:Get())
	Nova.Config:SetAutoLoad(false)
end)

test("autosave", function()
	Nova.Config:SetAutoSave(true, 5)
	check("autosave on", Nova.Config.AutoSave == true)
	check("autosave thread started", Nova.Config.AutoSaveThread == true)
	Nova.Config:SetAutoSave(false)
	check("autosave off", Nova.Config.AutoSaveThread == false)
end)

test("stable keys across reload", function()
	local blob = Nova.Config:Export("autoload_cfg")
	check("exported blob", blob ~= nil)
	local Nova2 = loadLibrary()
	local window2 = Nova2:CreateWindow({ Title = "Second", SaveLayout = false })
	local tab2 = window2:Tab({ Name = "Main" })
	local section2 = tab2:Section({ Name = "Combat" })
	-- the button is created first here, which used to shift every later key
	section2:Button({ Name = "Added later" })
	local toggle2 = section2:Toggle({ Name = "Auto farm", Default = false })
	check("stable id after reorder", toggle2.Id == "main_combat_auto_farm", toggle2.Id)
	FS["NovaUI/reload.json"] = blob
	local ok, applied = Nova2:LoadConfig("reload")
	check("load with new element order", ok == true and applied >= 1, tostring(ok) .. "/" .. tostring(applied))
	check("value applied to the right element", toggle2:Get() == true, toggle2:Get())
	Nova2:Unload()
end)

--==================================================================
group("layout persistence")
--==================================================================

test("save layout", function()
	local w = Nova:GetWindow()
	w.Config.SaveLayout = true
	w:SetSize(760, 500)
	M.runScheduled()
	check("layout file exists", FS["NovaUI/layout.json"] ~= nil)
	local layout = decodeJSON(FS["NovaUI/layout.json"])
	check("layout width stored", layout.Width == 760, layout.Width)
end)

test("load layout", function()
	FS["NovaUI/layout.json"] = HttpService:JSONEncode({ Width = 900, Height = 600, X = 40, Y = 50, Scale = 1 })
	local w = Nova:CreateWindow({ Title = "Layout test" })
	local width = w:GetSize()
	check("width restored", width == 900, width)
	check("position restored", w.Holder.Position.X.Offset == 40, w.Holder.Position.X.Offset)
	check("reset layout", w:ResetLayout() == true)
	check("layout file removed", FS["NovaUI/layout.json"] == nil)
end)

--==================================================================
group("settings tab")
--==================================================================

test("settings tab builds", function()
	local w = Nova:GetWindow()
	local tab = w:SettingsTab({ Name = "Settings" })
	check("settings tab created", tab ~= nil)
	check("has sections", #tab.Sections >= 2, #tab.Sections)
end)

--==================================================================
group("lifecycle")
--==================================================================
test("unload", function()
	Nova:Unload()
	check("not alive", Nova:IsAlive() == false)
	check("hud removed", Nova.HudGui == nil)
	check("keybinds cleared", #Nova.Keybinds.Entries == 0, #Nova.Keybinds.Entries)
	check("create after unload returns nil", Nova:CreateWindow({ Title = "x" }) == nil)
end)

--==================================================================
print("")
for _, line in ipairs(results) do
	print(line)
end
print(string.format("\n%d checks, %d failed", total, failed))
if failed > 0 then
	os.exit(1)
end
