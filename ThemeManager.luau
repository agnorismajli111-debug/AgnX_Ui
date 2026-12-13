--[[
    AGNX Theme Manager
    Preset and custom theme manager for AGNX Library.luau.
]]

local HttpService = game:GetService("HttpService")

local ThemeManager = {
    Folder = "AGNX",
    Library = nil,
    Presets = {
        ["AGNX Red"] = {
            Background = Color3.fromRGB(10, 10, 12),
            Sidebar = Color3.fromRGB(14, 14, 17),
            Surface = Color3.fromRGB(20, 20, 24),
            Surface2 = Color3.fromRGB(27, 27, 32),
            SurfaceHover = Color3.fromRGB(36, 24, 27),
            Accent = Color3.fromRGB(210, 35, 48),
            AccentDark = Color3.fromRGB(130, 20, 30),
            Text = Color3.fromRGB(245, 245, 247),
            Muted = Color3.fromRGB(145, 145, 153),
            Stroke = Color3.fromRGB(48, 40, 43),
        },
        ["Crimson"] = {
            Background = Color3.fromRGB(12, 8, 10),
            Sidebar = Color3.fromRGB(18, 10, 13),
            Surface = Color3.fromRGB(28, 14, 18),
            Surface2 = Color3.fromRGB(39, 18, 24),
            SurfaceHover = Color3.fromRGB(55, 22, 31),
            Accent = Color3.fromRGB(235, 45, 70),
            AccentDark = Color3.fromRGB(150, 20, 42),
            Text = Color3.fromRGB(255, 240, 243),
            Muted = Color3.fromRGB(170, 135, 145),
            Stroke = Color3.fromRGB(75, 35, 45),
        },
        ["Midnight"] = {
            Background = Color3.fromRGB(8, 10, 16),
            Sidebar = Color3.fromRGB(12, 15, 23),
            Surface = Color3.fromRGB(19, 23, 34),
            Surface2 = Color3.fromRGB(27, 32, 46),
            SurfaceHover = Color3.fromRGB(35, 40, 58),
            Accent = Color3.fromRGB(220, 45, 65),
            AccentDark = Color3.fromRGB(135, 25, 43),
            Text = Color3.fromRGB(240, 243, 250),
            Muted = Color3.fromRGB(140, 150, 170),
            Stroke = Color3.fromRGB(43, 49, 67),
        },
        ["Mono"] = {
            Background = Color3.fromRGB(9, 9, 9),
            Sidebar = Color3.fromRGB(14, 14, 14),
            Surface = Color3.fromRGB(22, 22, 22),
            Surface2 = Color3.fromRGB(31, 31, 31),
            SurfaceHover = Color3.fromRGB(42, 42, 42),
            Accent = Color3.fromRGB(220, 220, 220),
            AccentDark = Color3.fromRGB(145, 145, 145),
            Text = Color3.fromRGB(248, 248, 248),
            Muted = Color3.fromRGB(150, 150, 150),
            Stroke = Color3.fromRGB(50, 50, 50),
        },
    },
}

local function getFunction(name)
    local ok, value = pcall(function() return getgenv()[name] end)
    if ok and type(value) == "function" then return value end
    return _G[name]
end

local function call(name, ...)
    local fn = getFunction(name)
    if type(fn) ~= "function" then return false, name .. " is unavailable" end
    return pcall(fn, ...)
end

function ThemeManager:SetLibrary(library)
    self.Library = library
end

function ThemeManager:SetFolder(folder)
    self.Folder = tostring(folder or "AGNX")
    self:EnsureFolders()
end

function ThemeManager:EnsureFolders()
    local makefolderFn, isfolderFn = getFunction("makefolder"), getFunction("isfolder")
    if type(makefolderFn) ~= "function" then return false end
    for _, path in ipairs({self.Folder, self.Folder .. "/Themes"}) do
        local exists = false
        if type(isfolderFn) == "function" then
            local ok, result = pcall(isfolderFn, path)
            exists = ok and result == true
        end
        if not exists then pcall(makefolderFn, path) end
    end
    return true
end

function ThemeManager:Apply(name)
    assert(self.Library, "Call ThemeManager:SetLibrary(Library) first")
    local theme = self.Presets[name]
    if not theme then
        local path = self.Folder .. "/Themes/" .. tostring(name) .. ".json"
        local readOk, contents = call("readfile", path)
        if not readOk then return false, "Theme not found" end
        local decodeOk, decoded = pcall(function() return HttpService:JSONDecode(contents) end)
        if not decodeOk then return false, "Theme file is invalid" end
        theme = {}
        for key, hex in pairs(decoded) do
            if type(hex) == "string" then
                local ok, color = pcall(Color3.fromHex, hex)
                if ok then theme[key] = color end
            end
        end
    end
    self.Library:SetTheme(theme)
    self.Current = name
    return true
end

function ThemeManager:Save(name)
    name = tostring(name or ""):gsub("[\\/:*?\"<>|]", "_")
    if name:gsub("%s", "") == "" then return false, "Enter a theme name first" end
    if not self.Library then return false, "Library is not set" end

    local theme = {}
    local current = self.Library.Theme or {}
    for key, value in pairs(current) do
        if typeof(value) == "Color3" then theme[key] = "#" .. value:ToHex() end
    end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(theme) end)
    if not ok then return false, tostring(encoded) end
    self:EnsureFolders()
    local writeOk, err = call("writefile", self.Folder .. "/Themes/" .. name .. ".json", encoded)
    if not writeOk then return false, tostring(err) end
    return true
end

function ThemeManager:List()
    self:EnsureFolders()
    local ok, files = call("listfiles", self.Folder .. "/Themes")
    local names = {}
    if ok and type(files) == "table" then
        for _, file in ipairs(files) do
            local name = tostring(file):match("([^/\\]+)%.json$")
            if name then table.insert(names, name) end
        end
    end
    table.sort(names)
    return names
end

function ThemeManager:BuildThemeSection(group)
    assert(self.Library, "Call ThemeManager:SetLibrary(Library) first")
    self:EnsureFolders()
    local names = {}
    for name in pairs(self.Presets) do table.insert(names, name) end
    table.sort(names)

    group:AddLabel("Choose an AGNX color preset.")
    local preset = group:AddDropdown({
        Text = "Built-in themes",
        Values = names,
        Default = "AGNX Red",
        Callback = function(value)
            local ok, err = self:Apply(value)
            self.Library:Notify({Title = ok and "Theme applied" or "Theme error", Description = ok and value or tostring(err)})
        end,
    })

    local customName = group:AddTextbox({
        Text = "Custom theme name",
        Placeholder = "My theme",
    })

    group:AddButton({Text = "Save current theme", Callback = function()
        local name = customName:GetValue()
        local ok, err = self:Save(name)
        self.Library:Notify({Title = ok and "Theme saved" or "Save failed", Description = ok and name or tostring(err)})
    end})

    local customList = group:AddDropdown({
        Text = "Saved themes",
        Values = self:List(),
        Default = nil,
    })

    group:AddButton({Text = "Load selected theme", Callback = function()
        local name = customList:GetValue()
        local ok, err = self:Apply(name)
        self.Library:Notify({Title = ok and "Theme loaded" or "Load failed", Description = ok and tostring(name) or tostring(err)})
    end})

    group:AddButton({Text = "Refresh theme list", Callback = function()
        if customList.SetValues then customList:SetValues(self:List()) end
    end})
end

return ThemeManager
