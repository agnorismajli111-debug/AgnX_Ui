--// AGNX MOBILE EXAMPLE
--// Mobile-sized layout + floating Toggle/Lock buttons + theme colors + .cfg configs

local repo = "https://raw.githubusercontent.com/agnorismajli111-debug/AgnX_Ui/refs/heads/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.luau"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "ThemeManager.luau"))()
local SaveManager = loadstring(game:HttpGet(repo .. "SaveManager.luau"))()

local Options = Library.Options
local Toggles = Library.Toggles

local Window = Library:CreateWindow({
    Title = "AGNX",
    Subtitle = "Mobile Edition",
})

local Tabs = {
    Main = Window:AddTab("Main", "house"),
    ["UI Settings"] = Window:AddTab("UI Settings", "settings"),
}

--// MAIN
local MainLeft = Tabs.Main:AddLeftGroupbox("Main")
local MainRight = Tabs.Main:AddRightGroupbox("Options")

local DemoToggle = MainLeft:AddToggle({
    Text = "Example Toggle",
    Default = false,
    Callback = function(value)
        print("Example Toggle:", value)
    end,
})
SaveManager:Register("ExampleToggle", DemoToggle)

local DemoSlider = MainLeft:AddSlider({
    Text = "Example Slider",
    Default = 50,
    Min = 0,
    Max = 100,
    Callback = function(value)
        print("Slider:", value)
    end,
})
SaveManager:Register("ExampleSlider", DemoSlider)

local DemoDropdown = MainRight:AddDropdown({
    Text = "Example Dropdown",
    Values = {"Option 1", "Option 2", "Option 3"},
    Default = "Option 1",
    Callback = function(value)
        print("Selected:", value)
    end,
})
SaveManager:Register("ExampleDropdown", DemoDropdown)

MainRight:AddButton({
    Text = "Test Notification",
    Callback = function()
        Library:Notify({Title = "AGNX", Description = "Everything is working!"})
    end,
})

--// UI SETTINGS
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")
local ThemeGroup = Tabs["UI Settings"]:AddLeftGroupbox("Theme Manager")
local ConfigGroup = Tabs["UI Settings"]:AddRightGroupbox("Configs")

MenuGroup:AddButton({
    Text = "Unload AGNX",
    Callback = function()
        Library:Destroy()
    end,
})

-- Accent color picker
ThemeGroup:AddColorPicker({
    Text = "Accent Colour",
    Default = Color3.fromRGB(210, 35, 48),
    Callback = function(color)
        Library:SetTheme({Accent = color, AccentDark = color})
    end,
})

-- Outline / border color picker
ThemeGroup:AddColorPicker({
    Text = "Outline Colour",
    Default = Color3.fromRGB(48, 40, 43),
    Callback = function(color)
        Library:SetTheme({Stroke = color})
    end,
})

ThemeManager:SetLibrary(Library)
ThemeManager:SetFolder("AGNX")
ThemeManager:BuildThemeSection(ThemeGroup)

SaveManager:SetLibrary(Library)
SaveManager:SetFolder("AGNX")
SaveManager:BuildConfigSection(ConfigGroup)

print("AGNX Mobile Example loaded")
