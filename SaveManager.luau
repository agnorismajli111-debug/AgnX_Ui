--[[
    AGNX Save Manager
    Executor file-based configuration manager for AGNX Library.luau.
    Register controls with SaveManager:Register("UniqueName", control).
]]

local HttpService = game:GetService("HttpService")

local SaveManager = {
    Folder = "AGNX",
    SubFolder = "",
    Library = nil,
    Registered = {},
}

local function hasFunction(name)
    return type(getgenv()[name]) == "function" or type(_G[name]) == "function"
end

local function getFunction(name)
    local ok, value = pcall(function()
        return getgenv()[name]
    end)
    if ok and type(value) == "function" then return value end
    return _G[name]
end

local function call(name, ...)
    local fn = getFunction(name)
    if type(fn) ~= "function" then
        return false, name .. " is not supported by this executor"
    end
    return pcall(fn, ...)
end

function SaveManager:SetLibrary(library)
    self.Library = library
end

function SaveManager:SetFolder(folder)
    self.Folder = tostring(folder or "AGNX")
    self:EnsureFolders()
end

function SaveManager:SetSubFolder(folder)
    self.SubFolder = tostring(folder or "")
    self:EnsureFolders()
end

function SaveManager:Register(name, control)
    assert(type(name) == "string" and name ~= "", "Register requires a name")
    assert(type(control) == "table", "Register requires a control handle")
    self.Registered[name] = control
    return control
end

function SaveManager:Unregister(name)
    self.Registered[name] = nil
end

function SaveManager:_settingsFolder()
    local path = self.Folder .. "/Configs"
    if self.SubFolder ~= "" then path ..= "/" .. self.SubFolder end
    return path
end

function SaveManager:EnsureFolders()
    local makefolderFn = getFunction("makefolder")
    local isfolderFn = getFunction("isfolder")
    if type(makefolderFn) ~= "function" then return false, "makefolder is unavailable" end

    local paths = {self.Folder, self.Folder .. "/Configs"}
    if self.SubFolder ~= "" then paths[#paths + 1] = self:_settingsFolder() end

    for _, path in ipairs(paths) do
        local exists = false
        if type(isfolderFn) == "function" then
            local ok, result = pcall(isfolderFn, path)
            exists = ok and result == true
        end
        if not exists then
            local ok, err = pcall(makefolderFn, path)
            if not ok then return false, tostring(err) end
        end
    end
    return true
end

local function readControl(control)
    if type(control.GetValue) == "function" then
        local ok, value = pcall(control.GetValue, control)
        if ok then return value end
    end
    if control.Value ~= nil then return control.Value end
    return nil
end

local function writeControl(control, value)
    if type(control.SetValue) == "function" then
        local ok = pcall(control.SetValue, control, value)
        return ok
    end
    return false
end

function SaveManager:Save(name)
    name = tostring(name or ""):gsub("[\\/:*?\"<>|]", "_")
    if name:gsub("%s", "") == "" then return false, "Enter a config name first" end
    local ok, err = self:EnsureFolders()
    if not ok then return false, err end

    local data = {Version = 1, Values = {}}
    for key, control in pairs(self.Registered) do
        data.Values[key] = readControl(control)
    end

    local encodedOk, encoded = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not encodedOk then return false, "Could not encode config: " .. tostring(encoded) end

    local path = self:_settingsFolder() .. "/" .. name .. ".json"
    local writeOk, writeErr = call("writefile", path, encoded)
    if not writeOk then return false, tostring(writeErr) end
    return true
end

function SaveManager:Load(name)
    name = tostring(name or "")
    if name == "" then return false, "Select a config first" end
    local path = self:_settingsFolder() .. "/" .. name .. ".json"
    local readOk, contents = call("readfile", path)
    if not readOk then return false, tostring(contents) end

    local decodeOk, data = pcall(function()
        return HttpService:JSONDecode(contents)
    end)
    if not decodeOk or type(data) ~= "table" or type(data.Values) ~= "table" then
        return false, "Config file is invalid"
    end

    local loaded, skipped = 0, 0
    for key, value in pairs(data.Values) do
        local control = self.Registered[key]
        if control and writeControl(control, value) then
            loaded += 1
        else
            skipped += 1
        end
    end
    return true, string.format("Loaded %d values (%d unavailable)", loaded, skipped)
end

function SaveManager:Delete(name)
    name = tostring(name or "")
    if name == "" then return false, "Select a config first" end
    local path = self:_settingsFolder() .. "/" .. name .. ".json"
    local ok, err = call("delfile", path)
    if not ok then return false, tostring(err) end
    return true
end

function SaveManager:RefreshConfigList()
    self:EnsureFolders()
    local listOk, files = call("listfiles", self:_settingsFolder())
    if not listOk or type(files) ~= "table" then return {} end
    local names = {}
    for _, file in ipairs(files) do
        local name = tostring(file):match("([^/\\]+)%.json$")
        if name then table.insert(names, name) end
    end
    table.sort(names)
    return names
end

function SaveManager:BuildConfigSection(group)
    assert(self.Library, "Call SaveManager:SetLibrary(Library) first")
    self:EnsureFolders()

    group:AddLabel("Save and load your AGNX settings.")
    local nameBox = group:AddTextbox({
        Text = "Config name",
        Placeholder = "my-config",
        Callback = function(value) self.LastName = value end,
    })
    local list = group:AddDropdown({
        Text = "Saved configs",
        Values = self:RefreshConfigList(),
        Default = nil,
        Callback = function(value) self.Selected = value end,
    })

    local function refresh()
        local values = self:RefreshConfigList()
        if list and list.SetValues then list:SetValues(values) end
    end

    group:AddButton({Text = "Create / Save config", Callback = function()
        local name = nameBox.GetValue and nameBox:GetValue() or self.LastName
        local success, message = self:Save(name)
        self.Library:Notify({Title = success and "Config saved" or "Save failed", Description = success and ("Saved " .. tostring(name)) or tostring(message)})
        if success then refresh() end
    end})

    group:AddButton({Text = "Load selected config", Callback = function()
        local name = list.GetValue and list:GetValue() or self.Selected
        local success, message = self:Load(name)
        self.Library:Notify({Title = success and "Config loaded" or "Load failed", Description = success and message or tostring(message)})
    end})

    group:AddButton({Text = "Delete selected config", Callback = function()
        local name = list.GetValue and list:GetValue() or self.Selected
        local success, message = self:Delete(name)
        self.Library:Notify({Title = success and "Config deleted" or "Delete failed", Description = success and tostring(name) or tostring(message)})
        if success then refresh() end
    end})

    group:AddButton({Text = "Refresh config list", Callback = refresh})
end

return SaveManager
