--[[
	NOVA UI — demo script
	=====================
	Shows every element of the library on one screen. Use it as a starting
	point for a new script: copy the parts you need and delete the rest.

	The first line loads the library straight from this repository.
]]

local LIBRARY_URL = "https://raw.githubusercontent.com/mun230m-beep/trash-titanic/arena/8f8f15e6-trash-titanic/freebuffarena"

local Nova = loadstring(game:HttpGet(LIBRARY_URL))()

--==================================================================
-- Window
--==================================================================

local Window = Nova:CreateWindow({
	Title = "NOVA Demo",
	Subtitle = "v" .. Nova.Version,
	Size = UDim2.fromOffset(720, 480),
	ToggleKey = Enum.KeyCode.RightShift,
	SaveLayout = true,          -- remembers size / position between sessions
	Blur = false,               -- set true for a blurred game background
	Status = "Ready",
})

local Main = Window:Tab({ Name = "Main", Icon = "home" })
local Visuals = Window:Tab({ Name = "Visuals", Icon = "eye" })
local Stats = Window:Tab({ Name = "Stats", Icon = "gauge" })

--==================================================================
-- Main tab
--==================================================================

local farm = Main:Section({ Name = "Farming", Side = "Left" })

local statusChip = farm:Chip({ Name = "Status", Text = "Idle", Tone = "Warning" })

farm:Toggle({
	Name = "Auto farm",
	Description = "Runs the farm loop",
	Default = false,
	Keybind = Enum.KeyCode.F,
	Callback = function(enabled)
		statusChip:Set(enabled and "Farming" or "Idle")
		statusChip:SetTone(enabled and "Success" or "Warning")
		Window:SetStatus(enabled and "Farming..." or "Ready")
		Nova:NotifySuccess("Auto farm", enabled and "Started." or "Stopped.")
	end,
})

farm:Slider({
	Name = "Loop delay",
	Description = "Seconds between actions",
	Min = 0.05,
	Max = 2,
	Step = 0.05,
	Decimals = 2,
	Suffix = "s",
	Default = 0.2,
})

farm:Slider({
	Name = "Walk speed",
	Min = 16,
	Max = 200,
	Step = 1,
	Default = 16,
	Suffix = " studs",
})

local progress = farm:ProgressBar({
	Name = "Session progress",
	Max = 100,
	Default = 0,
	Suffix = "%",
})

farm:Dropdown({
	Name = "Strategy",
	Description = "How the loop moves",
	Options = { "Nearest", "Lowest health", "Biggest reward" },
	Default = "Nearest",
	Searchable = true,
})

local actions = Main:Section({ Name = "Actions", Side = "Right" })

actions:Button({
	Name = "Complete one step",
	Description = "Adds 10% to the progress bar",
	Variant = "Accent",
	Icon = "play",
	RightText = "Enter",
	Callback = function()
		local value = progress:Get() + 10
		if value > 100 then
			value = 0
		end
		progress:Set(value)
	end,
})

actions:Button({
	Name = "Reset progress",
	Description = "Back to zero",
	Icon = "refresh",
	Callback = function()
		progress:Set(0)
	end,
})

actions:Button({
	Name = "Danger example",
	Description = "Styled destructive action",
	Variant = "Danger",
	Icon = "trash",
	Callback = function()
		Nova:NotifyWarning("Nothing happened", "This is only a style demo.")
	end,
})

actions:RadioGroup({
	Name = "Mode",
	Options = { "Safe", "Fast", "Legit" },
	Default = "Safe",
})

actions:Input({
	Name = "Webhook URL",
	Description = "Optional logging target",
	Placeholder = "https://discord.com/api/webhooks/...",
	ClearButton = true,
})

actions:Keybind({ Name = "Panic key", Key = Enum.KeyCode.Delete })

--==================================================================
-- Visuals tab
--==================================================================

local esp = Visuals:Section({ Name = "ESP", Side = "Left" })

esp:Toggle({ Name = "Enabled", Default = false })
esp:Colorpicker({
	Name = "Highlight color",
	Description = "Box and name tag color",
	Default = Color3.fromRGB(59, 158, 255),
})
esp:Slider({ Name = "Line thickness", Min = 1, Max = 5, Step = 1, Default = 2 })
esp:MultiDropdown({
	Name = "Draw",
	Options = { "Box", "Name", "Health", "Distance" },
	Default = { "Box", "Name" },
})

local camera = Visuals:Section({ Name = "Camera", Side = "Right" })
camera:Toggle({ Name = "Free camera", Default = false })
camera:Slider({ Name = "Field of view", Min = 40, Max = 120, Step = 1, Default = 70 })
camera:Dropdown({
	Name = "Preset",
	Options = { "Default", "Close", "Wide" },
	Default = "Default",
})

local notes = Visuals:Section({ Name = "Notes", Side = "Right" })
notes:TextArea({
	Name = "Scratch pad",
	Description = "Saved with the configuration",
	Placeholder = "Anything you want to keep...",
	MaxLength = 400,
})
notes:Paragraph({
	Title = "Element gallery",
	Content = "This tab shows the color picker, multi select, text area and toggles.",
})

--==================================================================
-- Stats tab
--==================================================================

local live = Stats:Section({ Name = "Live", Side = "Left" })
local coins = live:Stat({ Name = "Coins", Default = "0", Caption = "collected" })
local kills = live:Stat({ Name = "Kills", Default = "0", Caption = "this session" })
local uptime = live:Stat({ Name = "Uptime", Default = "0s", Caption = "script runtime" })

local started = os.clock()
task.spawn(function()
	while Nova:IsAlive() do
		task.wait(1)
		uptime:Set(string.format("%ds", math.floor(os.clock() - started)))
	end
end)

local controls = Stats:Section({ Name = "Controls", Side = "Right" })
controls:Button({
	Name = "Add coin",
	Icon = "play",
	Callback = function()
		coins:Set(tonumber(coins:Get()) + 1)
	end,
})
controls:Button({
	Name = "Add kill",
	Icon = "sword",
	Callback = function()
		kills:Set(tonumber(kills:Get()) + 1)
	end,
})
controls:Button({
	Name = "Notify with actions",
	Description = "Toast with two buttons",
	Callback = function()
		Nova.Notify({
			Title = "Session finished",
			Description = "Coins: " .. coins:Get() .. "  Kills: " .. kills:Get(),
			Type = "Info",
			Duration = 8,
			Actions = {
				{ Text = "Copy", Callback = function()
					setclipboard("Coins: " .. coins:Get() .. " Kills: " .. kills:Get())
					Nova:NotifySuccess("Copied")
				end },
				{ Text = "Reset", Callback = function()
					coins:Set(0)
					kills:Set(0)
				end },
			},
		})
	end,
})

--==================================================================
-- Settings tab (configurations, themes, sound, overlays, about)
--==================================================================

Window:SettingsTab()

Nova:Notify({
	Title = "Loaded",
	Description = "NOVA " .. Nova.Version .. " is ready. Press Right Shift to toggle.",
	Type = "Success",
	Duration = 4,
})
