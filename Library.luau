--[[
    AGNX UI Library
    File: Library.luau
    Environment: Roblox executor (gethui supported, CoreGui fallback)
    Style: Black / Red

    Example:
        local Library = loadstring(readfile("Library.luau"))()
        local Window = Library:CreateWindow({Title = "AGNX", Subtitle = "Control panel"})
        local Tab = Window:AddTab("Combat", "⚔")
        local Left = Tab:AddLeftGroupbox("Main")
        Left:AddButton({Text = "Test", Callback = function() print("Clicked") end})
        Left:AddToggle({Text = "Enabled", Default = false, Callback = function(v) print(v) end})
]]

local Library = {}
Library.__index = Library

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local Theme = {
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
    Good = Color3.fromRGB(75, 190, 115),
}

local function New(className, props, parent)
    local object = Instance.new(className)
    for property, value in pairs(props or {}) do
        pcall(function() object[property] = value end)
    end
    object.Parent = parent
    return object
end

local function Corner(object, radius)
    return New("UICorner", {CornerRadius = UDim.new(0, radius or 7)}, object)
end

local function Stroke(object, color, transparency)
    return New("UIStroke", {
        Color = color or Theme.Stroke,
        Transparency = transparency or 0,
        Thickness = 1,
    }, object)
end

local function Pad(object, left, right, top, bottom)
    return New("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
    }, object)
end

local function Tween(object, duration, properties)
    local tween = TweenService:Create(object, TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), properties)
    tween:Play()
    return tween
end

local function Text(parent, value, size, color, bold)
    return New("TextLabel", {
        BackgroundTransparency = 1,
        Text = tostring(value or ""),
        TextColor3 = color or Theme.Text,
        TextSize = size or 13,
        Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        BorderSizePixel = 0,
    }, parent)
end

local function Button(parent, name, text, size, position)
    local button = New("TextButton", {
        Name = name,
        Size = size,
        Position = position or UDim2.new(),
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = text or "",
        TextColor3 = Theme.Text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
    }, parent)
    Corner(button, 6)
    button.MouseEnter:Connect(function() Tween(button, 0.13, {BackgroundColor3 = Theme.SurfaceHover}) end)
    button.MouseLeave:Connect(function() Tween(button, 0.13, {BackgroundColor3 = Theme.Surface2}) end)
    return button
end

local function GetGuiParent()
    if typeof(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then return result end
    end
    local ok, core = pcall(function() return game:GetService("CoreGui") end)
    if ok and core then return core end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function MakeDraggable(handle, target)
    local dragging = false
    local dragInput, dragStart, startPosition
    handle.InputBegan:Connect(function(input)
        if target:GetAttribute("AGNXLocked") then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)
end

function Library:SetTheme(values)
    local old = {}
    for key, value in pairs(values or {}) do
        if Theme[key] ~= nil and typeof(value) == "Color3" then old[key] = Theme[key]; Theme[key] = value end
    end
    if self.ScreenGui then
        local map = {Background="BackgroundColor3", Sidebar="BackgroundColor3", Surface="BackgroundColor3", Surface2="BackgroundColor3", SurfaceHover="BackgroundColor3", Accent="BackgroundColor3", AccentDark="BackgroundColor3", Text="TextColor3", Muted="TextColor3", Stroke="Color"}
        for _, obj in ipairs(self.ScreenGui:GetDescendants()) do
            for key, property in pairs(map) do
                local previous = old[key]
                if previous then pcall(function() if obj[property] == previous then obj[property] = Theme[key] end end) end
            end
        end
        for _, obj in ipairs(self.ScreenGui:GetDescendants()) do
            if obj:IsA("UIStroke") then obj.Color = Theme.Stroke end
        end
    end
end

function Library:CreateWindow(options)
    options = options or {}
    local self = setmetatable({}, Library)
    self.Tabs = {}
    self.Theme = Theme
    self.Elements = {}
    self.Destroyed = false
    self.Minimized = false
    local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    self.IsMobile = mobile
    self.SidebarWidth = mobile and 112 or 158
    self.SelectedTab = nil
    self.Connections = {}

    local gui = New("ScreenGui", {
        Name = "AGNX_" .. HttpService:GenerateGUID(false):gsub("%-", ""),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
    }, GetGuiParent())
    self.ScreenGui = gui
    pcall(function() if typeof(protectgui) == "function" then protectgui(gui) end end)

    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)
    local mobileWidth = math.max(300, math.min(420, viewport.X - 24))
    local mobileHeight = math.max(300, math.min(430, viewport.Y - 110))
    local defaultSize = mobile and UDim2.fromOffset(mobileWidth, mobileHeight) or UDim2.fromOffset(620, 410)
    local window = New("Frame", {
        Name = "MainWindow",
        Size = options.Size or defaultSize,
        Position = UDim2.new(0.5, -(mobile and math.floor(mobileWidth/2) or 310), 0.5, -(mobile and math.floor(mobileHeight/2) or 205)),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, gui)
    self.Main = window
    Corner(window, 10)
    Stroke(window, Theme.Stroke)

    local topbar = New("Frame", {
        Name = "Topbar", Size = UDim2.new(1, 0, 0, mobile and 44 or 48),
        BackgroundColor3 = Theme.Surface, BorderSizePixel = 0,
    }, window)
    local accentLine = New("Frame", {
        Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
    }, topbar)
    local logo = New("Frame", {
        Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(32, 32),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
    }, topbar)
    Corner(logo, 8)
    local logoText = Text(logo, "A", 20, Color3.new(1,1,1), true)
    logoText.Size = UDim2.fromScale(1, 1)
    logoText.TextXAlignment = Enum.TextXAlignment.Center

    local title = Text(topbar, options.Title or "AGNX", 15, Theme.Text, true)
    title.Position = UDim2.fromOffset(56, 7)
    title.Size = UDim2.new(1, -150, 0, 21)
    local subtitle = Text(topbar, options.Subtitle or "UI LIBRARY", 10, Theme.Muted, false)
    subtitle.Position = UDim2.fromOffset(57, 28)
    subtitle.Size = UDim2.new(1, -150, 0, 14)

    local close = Button(topbar, "Close", "×", UDim2.fromOffset(30, 30), UDim2.new(1, -42, 0, 11))
    close.TextSize = 22
    close.MouseButton1Click:Connect(function() self:Destroy() end)
    local minimize = Button(topbar, "Minimize", "−", UDim2.fromOffset(30, 30), UDim2.new(1, -79, 0, 11))
    minimize.TextSize = 20
    MakeDraggable(topbar, window)

    local headerHeight = mobile and 46 or 50
    local body = New("Frame", {
        Name = "Body", Position = UDim2.fromOffset(0, headerHeight),
        Size = UDim2.new(1, 0, 1, -headerHeight), BackgroundTransparency = 1,
    }, window)

    local sidebar = New("Frame", {
        Name = "Sidebar", Size = UDim2.new(0, self.SidebarWidth, 1, 0),
        BackgroundColor3 = Theme.Sidebar, BorderSizePixel = 0,
    }, body)
    self.Sidebar = sidebar
    Pad(sidebar, 10, 10, 12, 10)

    local search = New("TextBox", {
        Name = "Search", Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Theme.Surface, BorderSizePixel = 0,
        PlaceholderText = "Search controls...", PlaceholderColor3 = Theme.Muted,
        Text = "", TextColor3 = Theme.Text, TextSize = 11,
        Font = Enum.Font.Gotham, ClearTextOnFocus = false,
    }, sidebar)
    Corner(search, 6)
    Pad(search, 9, 7, 0, 0)

    local tabList = New("ScrollingFrame", {
        Name = "TabList", Position = UDim2.fromOffset(0, 42),
        Size = UDim2.new(1, 0, 1, -42), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, sidebar)
    New("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, tabList)

    local content = New("Frame", {
        Name = "Content", Position = UDim2.new(0, self.SidebarWidth, 0, 0),
        Size = UDim2.new(1, -self.SidebarWidth, 1, 0),
        BackgroundTransparency = 1, ClipsDescendants = true,
    }, body)
    self.Content = content

    local footer = Text(sidebar, "AGNX  •  EXECUTOR UI", 9, Theme.Muted, true)
    footer.AnchorPoint = Vector2.new(0, 1)
    footer.Position = UDim2.new(0, 2, 1, -1)
    footer.Size = UDim2.new(1, -4, 0, 16)

    local sizeButton = Button(sidebar, "UISizeToggle", "UI Size: S", UDim2.new(1, -4, 0, 25), UDim2.new(0, 2, 1, -48))
    sizeButton.TextSize = 9
    self.LargeMode = false
    sizeButton.MouseButton1Click:Connect(function()
        self.LargeMode = not self.LargeMode
        local cam = workspace.CurrentCamera
        local view = cam and cam.ViewportSize or Vector2.new(800, 600)
        if self.IsMobile then
            local w = self.LargeMode and math.max(320, math.min(500, view.X - 12)) or math.max(300, math.min(420, view.X - 24))
            local h = self.LargeMode and math.max(360, math.min(560, view.Y - 70)) or math.max(300, math.min(430, view.Y - 110))
            window.Size = UDim2.fromOffset(w, h)
        else
            window.Size = self.LargeMode and UDim2.fromOffset(760, 520) or UDim2.fromOffset(620, 410)
        end
        window.Position = UDim2.new(0.5, -math.floor(window.AbsoluteSize.X/2), 0.5, -math.floor(window.AbsoluteSize.Y/2))
        sizeButton.Text = self.LargeMode and "UI Size: L" or "UI Size: S"
    end)

    minimize.MouseButton1Click:Connect(function()
        self.Minimized = not self.Minimized
        body.Visible = not self.Minimized
        window.Size = self.Minimized and UDim2.new(window.Size.X.Scale, window.Size.X.Offset, 0, headerHeight) or (options.Size or defaultSize)
        minimize.Text = self.Minimized and "+" or "−"
    end)

    search:GetPropertyChangedSignal("Text"):Connect(function()
        local query = string.lower(search.Text)
        for _, item in ipairs(self.Elements) do
            if item.Object and item.Object.Parent then
                item.Object.Visible = query == "" or string.find(string.lower(item.SearchText or ""), query, 1, true) ~= nil
            end
        end
    end)

    function self:ChangeTitle(value) title.Text = tostring(value) end
    function self:SetVisible(value) gui.Enabled = value == true end
    function self:Toggle() gui.Enabled = not gui.Enabled end
    self.Locked = false
    if mobile then
        local buttonGui = New("ScreenGui", {Name="AGNXMobileControls", ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, IgnoreGuiInset=true}, GetGuiParent())
        pcall(function() if typeof(protectgui) == "function" then protectgui(buttonGui) end end)
        self.MobileScreenGui = buttonGui
        local floating = New("Frame", {Name="AGNXMobileButtons", AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-12,1,-18), Size=UDim2.fromOffset(116,38), BackgroundTransparency=1, ZIndex=100}, buttonGui)
        local toggleButton = Button(floating,"Toggle","Toggle",UDim2.fromOffset(55,34),UDim2.fromOffset(0,2))
        toggleButton.TextSize = 11
        local lockButton = Button(floating,"Lock","Lock",UDim2.fromOffset(55,34),UDim2.fromOffset(61,2))
        lockButton.TextSize = 11
        toggleButton.MouseButton1Click:Connect(function() gui.Enabled = not gui.Enabled end)
        lockButton.MouseButton1Click:Connect(function()
            self.Locked = not self.Locked
            window:SetAttribute("AGNXLocked", self.Locked)
            lockButton.Text = self.Locked and "Unlock" or "Lock"
            self:Notify({Title=self.Locked and "UI locked" or "UI unlocked", Description=self.Locked and "Window movement disabled" or "Window movement enabled"})
        end)
        self.MobileButtons = floating
    end
    function self:SetSidebarWidth(width)
        width = math.clamp(tonumber(width) or 158, 58, 230)
        self.SidebarWidth = width
        sidebar.Size = UDim2.new(0, width, 1, 0)
        content.Position = UDim2.new(0, width, 0, 0)
        content.Size = UDim2.new(1, -width, 1, 0)
        search.Visible = width > 90
        footer.Visible = width > 90
        for _, tab in ipairs(self.Tabs) do
            tab.Button.Text = width > 90 and ("   " .. tab.Name) or ""
            tab.IconLabel.Visible = true
        end
    end
    function self:SetCompact(state) self:SetSidebarWidth(state and 64 or 158) end
    function self:Notify(config) return self:_Notify(config) end

    function self:_Notify(config)
        config = config or {}
        local holder = gui:FindFirstChild("Notifications")
        if not holder then
            holder = New("Frame", {Name="Notifications", AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-18,1,-18), Size=UDim2.fromOffset(285,300), BackgroundTransparency=1}, gui)
            New("UIListLayout", {VerticalAlignment=Enum.VerticalAlignment.Bottom, HorizontalAlignment=Enum.HorizontalAlignment.Right, Padding=UDim.new(0,8)}, holder)
        end
        local toast = New("Frame", {Size=UDim2.fromOffset(270,70), BackgroundColor3=Theme.Surface, BorderSizePixel=0}, holder)
        Corner(toast, 8); Stroke(toast, Theme.Accent)
        local bar = New("Frame", {Size=UDim2.new(0,3,1,-16), Position=UDim2.fromOffset(0,8), BackgroundColor3=Theme.Accent, BorderSizePixel=0}, toast)
        local heading = Text(toast, config.Title or "Notification", 13, Theme.Text, true)
        heading.Position=UDim2.fromOffset(13,8); heading.Size=UDim2.new(1,-23,0,20)
        local desc = Text(toast, config.Description or "", 11, Theme.Muted, false)
        desc.Position=UDim2.fromOffset(13,30); desc.Size=UDim2.new(1,-23,0,30); desc.TextWrapped=true; desc.TextYAlignment=Enum.TextYAlignment.Top
        toast.BackgroundTransparency=1; heading.TextTransparency=1; desc.TextTransparency=1
        Tween(toast,0.18,{BackgroundTransparency=0}); Tween(heading,0.18,{TextTransparency=0}); Tween(desc,0.18,{TextTransparency=0})
        task.delay(tonumber(config.Duration) or 3, function()
            if toast.Parent then
                Tween(toast,0.2,{BackgroundTransparency=1}); Tween(heading,0.2,{TextTransparency=1}); Tween(desc,0.2,{TextTransparency=1})
                task.wait(0.22); if toast.Parent then toast:Destroy() end
            end
        end)
        return toast
    end

    function self:Unload() return self:Destroy() end
    function self:Destroy()
        if self.Destroyed then return end
        self.Destroyed = true
        for _, connection in ipairs(self.Connections) do pcall(function() connection:Disconnect() end) end
        if gui then gui:Destroy() end
        if self.MobileScreenGui then self.MobileScreenGui:Destroy() end
    end

    function self:AddTab(name, icon, description)
        name = tostring(name or "Tab")
        local tabButton = New("TextButton", {
            Name = name .. "Tab", Size = UDim2.new(1,0,0,36),
            BackgroundColor3 = Theme.Sidebar, BackgroundTransparency = 1,
            BorderSizePixel = 0, Text = "   " .. name, TextColor3 = Theme.Muted,
            TextSize = mobile and 10 or 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false,
        }, tabList)
        Corner(tabButton, 6)
        local iconLabel = Text(tabButton, icon or "◈", 14, Theme.Muted, true)
        iconLabel.Position = UDim2.fromOffset(5,0); iconLabel.Size=UDim2.fromOffset(17,36); iconLabel.TextXAlignment=Enum.TextXAlignment.Center
        if mobile then
            iconLabel.Visible = false
            tabButton.Text = name
            tabButton.TextXAlignment = Enum.TextXAlignment.Center
            tabButton.TextSize = 10
        end

        local page = New("ScrollingFrame", {
            Name = name .. "Page", Size = UDim2.fromScale(1,1),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
        }, content)
        Pad(page, 14, 14, 14, 14)
        local columns = New("Frame", {Size=UDim2.new(1,0,0,0), BackgroundTransparency=1}, page)
        columns.AutomaticSize = Enum.AutomaticSize.Y
        local left = New("Frame", {Name="LeftColumn", Size=mobile and UDim2.new(1,0,0,0) or UDim2.new(0.5,-6,0,0), BackgroundTransparency=1}, columns)
        left.AutomaticSize = Enum.AutomaticSize.Y
        local right = New("Frame", {Name="RightColumn", Position=mobile and UDim2.new(0,0,0,0) or UDim2.new(0.5,6,0,0), Size=mobile and UDim2.new(1,0,0,0) or UDim2.new(0.5,-6,0,0), BackgroundTransparency=1}, columns)
        right.AutomaticSize = Enum.AutomaticSize.Y
        local leftLayout = New("UIListLayout", {Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, left)
        local rightLayout = New("UIListLayout", {Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, right)
        local function updateColumns()
            if mobile then
                left.Size = UDim2.new(1,0,0,leftLayout.AbsoluteContentSize.Y)
                right.Position = UDim2.new(0,0,0,leftLayout.AbsoluteContentSize.Y + 10)
                right.Size = UDim2.new(1,0,0,rightLayout.AbsoluteContentSize.Y)
                columns.Size = UDim2.new(1,0,0,leftLayout.AbsoluteContentSize.Y + 10 + rightLayout.AbsoluteContentSize.Y)
            else
                left.Size=UDim2.new(0.5,-6,0,leftLayout.AbsoluteContentSize.Y)
                right.Size=UDim2.new(0.5,-6,0,rightLayout.AbsoluteContentSize.Y)
                columns.Size=UDim2.new(1,0,0,math.max(leftLayout.AbsoluteContentSize.Y,rightLayout.AbsoluteContentSize.Y))
            end
        end
        leftLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateColumns)
        rightLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateColumns)

        local tab = {Name=name, Button=tabButton, IconLabel=iconLabel, Page=page, Left=left, Right=right, Window=self}
        table.insert(self.Tabs, tab)
        function tab:Select()
            for _, other in ipairs(self.Window.Tabs) do
                other.Page.Visible = false
                other.Button.BackgroundTransparency = 1
                other.Button.TextColor3 = Theme.Muted
                other.IconLabel.TextColor3 = Theme.Muted
            end
            self.Page.Visible = true
            self.Button.BackgroundColor3 = Theme.SurfaceHover
            self.Button.BackgroundTransparency = 0
            self.Button.TextColor3 = Theme.Text
            self.IconLabel.TextColor3 = Theme.Accent
            self.Window.SelectedTab = self
        end
        tabButton.MouseButton1Click:Connect(function() tab:Select() end)
        if #self.Tabs == 1 then tab:Select() end

        local function AddGroup(parent, groupName)
            local box = New("Frame", {Name=groupName or "Groupbox", Size=UDim2.new(1,0,0,0), BackgroundColor3=Theme.Surface, BorderSizePixel=0}, parent)
            box.AutomaticSize = Enum.AutomaticSize.Y
            Corner(box, 8); Stroke(box, Theme.Stroke)
            local header = Text(box, groupName or "Group", 12, Theme.Text, true)
            header.Position=UDim2.fromOffset(11,7); header.Size=UDim2.new(1,-22,0,22)
            local line = New("Frame", {Position=UDim2.fromOffset(10,32), Size=UDim2.new(1,-20,0,1), BackgroundColor3=Theme.Stroke, BorderSizePixel=0}, box)
            local holder = New("Frame", {Position=UDim2.fromOffset(9,40), Size=UDim2.new(1,-18,0,0), BackgroundTransparency=1}, box)
            holder.AutomaticSize=Enum.AutomaticSize.Y
            local layout=New("UIListLayout", {Padding=UDim.new(0,8), SortOrder=Enum.SortOrder.LayoutOrder}, holder)
            Pad(holder,0,0,0,10)
            local group = {Frame=box, Holder=holder, Tab=tab}

            local function Register(object, searchText)
                table.insert(tab.Window.Elements, {Object=object, SearchText=(groupName .. " " .. (searchText or ""))})
                return object
            end
            function group:AddLabel(value)
                local label=Text(holder,value,11,Theme.Muted,false); label.Size=UDim2.new(1,0,0,18)
                Register(label,value); return label
            end
            function group:AddButton(config)
                config=config or {}
                local button=Button(holder,"ActionButton",config.Text or "Button",UDim2.new(1,0,0,31))
                button.MouseButton1Click:Connect(function() if config.Callback then task.spawn(config.Callback) end end)
                Register(button,config.Text); return button
            end
            function group:AddToggle(config)
                config=config or {}; local value=config.Default==true
                local row=New("Frame",{Size=UDim2.new(1,0,0,30),BackgroundTransparency=1},holder)
                local label=Text(row,config.Text or "Toggle",12,Theme.Text,false); label.Size=UDim2.new(1,-55,1,0)
                local toggle=New("TextButton",{Size=UDim2.fromOffset(38,20),Position=UDim2.new(1,-38,0.5,-10),BackgroundColor3=value and Theme.Accent or Theme.Surface2,Text="",BorderSizePixel=0,AutoButtonColor=false},row); Corner(toggle,10)
                local dot=New("Frame",{Size=UDim2.fromOffset(14,14),Position=value and UDim2.new(1,-17,0,3) or UDim2.fromOffset(3,3),BackgroundColor3=Theme.Text,BorderSizePixel=0},toggle); Corner(dot,8)
                local function set(v,callback)
                    value=v==true; Tween(toggle,0.15,{BackgroundColor3=value and Theme.Accent or Theme.Surface2}); Tween(dot,0.15,{Position=value and UDim2.new(1,-17,0,3) or UDim2.fromOffset(3,3)})
                    if callback and config.Callback then task.spawn(config.Callback,value) end
                end
                toggle.MouseButton1Click:Connect(function() set(not value,true) end)
                Register(row,config.Text); return {SetValue=function(_,v)set(v,true)end, GetValue=function()return value end, Object=row}
            end
            function group:AddSlider(config)
                config=config or {}; local min=tonumber(config.Min) or 0; local max=tonumber(config.Max) or 100; local value=math.clamp(tonumber(config.Default) or min,min,max)
                local row=New("Frame",{Size=UDim2.new(1,0,0,49),BackgroundTransparency=1},holder)
                local label=Text(row,config.Text or "Slider",11,Theme.Text,false); label.Size=UDim2.new(1,-55,0,18)
                local val=Text(row,tostring(value),11,Theme.Muted,false); val.Size=UDim2.fromOffset(50,18); val.Position=UDim2.new(1,-50,0,0); val.TextXAlignment=Enum.TextXAlignment.Right
                local track=New("Frame",{Position=UDim2.fromOffset(0,29),Size=UDim2.new(1,0,0,6),BackgroundColor3=Theme.Surface2,BorderSizePixel=0},row); Corner(track,5)
                local fill=New("Frame",{Size=UDim2.new((value-min)/(max-min==0 and 1 or max-min),0,1,0),BackgroundColor3=Theme.Accent,BorderSizePixel=0},track); Corner(fill,5)
                local dragging=false
                local function set(v,callback)
                    value=math.clamp(v,min,max); local pct=(value-min)/(max-min==0 and 1 or max-min); fill.Size=UDim2.new(pct,0,1,0); val.Text=tostring(math.floor(value*100+0.5)/100)
                    if callback and config.Callback then task.spawn(config.Callback,value) end
                end
                local function inputAt(x) set(min+(max-min)*math.clamp((x-track.AbsolutePosition.X)/track.AbsoluteSize.X,0,1),true) end
                track.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=true; inputAt(i.Position.X) end end)
                UserInputService.InputChanged:Connect(function(i) if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then inputAt(i.Position.X) end end)
                UserInputService.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
                Register(row,config.Text); return {SetValue=function(_,v)set(v,true)end,GetValue=function()return value end,Object=row}
            end
            function group:AddDropdown(config)
                config=config or {}; local options=config.Values or config.Options or {}; local selected=config.Default
                local row=New("Frame",{Size=UDim2.new(1,0,0,52),BackgroundTransparency=1},holder)
                local label=Text(row,config.Text or "Dropdown",11,Theme.Text,false); label.Size=UDim2.new(1,0,0,17)
                local drop=Button(row,"Dropdown",tostring(selected or "Select..."),UDim2.new(1,0,0,29),UDim2.fromOffset(0,20)); drop.TextXAlignment=Enum.TextXAlignment.Left; Pad(drop,9,8,0,0)
                local menu
                local function choose(v) selected=v; drop.Text=tostring(v); if config.Callback then task.spawn(config.Callback,v) end; if menu then menu:Destroy(); menu=nil end end
                drop.MouseButton1Click:Connect(function()
                    if menu then menu:Destroy(); menu=nil; return end
                    menu=New("Frame",{Position=UDim2.new(0,0,1,4),Size=UDim2.new(1,0,0,math.min(#options*27,135)),BackgroundColor3=Theme.Surface2,BorderSizePixel=0,ZIndex=20},drop); Corner(menu,6); Stroke(menu)
                    local list=New("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=21},menu)
                    New("UIListLayout",{Padding=UDim.new(0,2)},list)
                    for _,v in ipairs(options) do local opt=New("TextButton",{Size=UDim2.new(1,-4,0,25),BackgroundTransparency=1,Text=tostring(v),TextColor3=Theme.Text,TextSize=11,Font=Enum.Font.Gotham,BorderSizePixel=0,ZIndex=22},list); opt.MouseButton1Click:Connect(function()choose(v)end) end
                end)
                Register(row,config.Text); return {SetValue=function(_,v)choose(v)end,GetValue=function()return selected end,Object=row}
            end
            function group:AddTextbox(config)
                config=config or {}; local row=New("Frame",{Size=UDim2.new(1,0,0,51),BackgroundTransparency=1},holder)
                local label=Text(row,config.Text or "Textbox",11,Theme.Text,false); label.Size=UDim2.new(1,0,0,17)
                local input=New("TextBox",{Position=UDim2.fromOffset(0,20),Size=UDim2.new(1,0,0,29),BackgroundColor3=Theme.Surface2,BorderSizePixel=0,Text=config.Default or "",PlaceholderText=config.Placeholder or "Enter text...",PlaceholderColor3=Theme.Muted,TextColor3=Theme.Text,TextSize=11,Font=Enum.Font.Gotham,ClearTextOnFocus=false},row); Corner(input,6); Pad(input,8,8,0,0)
                input.FocusLost:Connect(function(enter) if config.Callback then task.spawn(config.Callback,input.Text,enter) end end)
                Register(row,config.Text); return {SetValue=function(_,v)input.Text=tostring(v)end,GetValue=function()return input.Text end,Object=row}
            end
            function group:AddColorPicker(config)
                config = config or {}
                local row = New("Frame", {Size=UDim2.new(1,0,0,52), BackgroundTransparency=1, ZIndex=5}, holder)
                local label = Text(row, config.Text or "Color", 11, Theme.Text, false)
                label.Size = UDim2.new(1,-48,0,17)
                local current = config.Default or Theme.Accent
                local swatch = New("TextButton", {Name="ColorSwatch", Text="", Size=UDim2.fromOffset(40,28), Position=UDim2.new(1,-40,0,19), BackgroundColor3=current, BorderSizePixel=0, AutoButtonColor=false, ZIndex=7}, row)
                Corner(swatch,6)
                local popup
                local palette = {
                    Color3.fromRGB(220,35,48), Color3.fromRGB(235,75,90), Color3.fromRGB(255,120,80), Color3.fromRGB(255,170,60), Color3.fromRGB(245,215,70),
                    Color3.fromRGB(120,200,90), Color3.fromRGB(45,180,130), Color3.fromRGB(40,190,210), Color3.fromRGB(65,135,230), Color3.fromRGB(100,90,220),
                    Color3.fromRGB(160,90,220), Color3.fromRGB(220,90,180), Color3.fromRGB(245,245,245), Color3.fromRGB(185,185,195), Color3.fromRGB(110,110,120),
                    Color3.fromRGB(65,65,72), Color3.fromRGB(40,40,45), Color3.fromRGB(25,25,28), Color3.fromRGB(120,75,55), Color3.fromRGB(220,155,125),
                }
                local function apply(color)
                    current = color
                    swatch.BackgroundColor3 = color
                    if config.Callback then task.spawn(config.Callback, color) end
                end
                swatch.MouseButton1Click:Connect(function()
                    if popup then popup:Destroy(); popup=nil; return end
                    popup = New("Frame", {Name="ColorPalette", Position=UDim2.new(1,-164,0,50), Size=UDim2.fromOffset(160,96), BackgroundColor3=Theme.Surface2, BorderSizePixel=0, ZIndex=40}, row)
                    Corner(popup,7); Stroke(popup,Theme.Stroke)
                    local grid = New("UIGridLayout", {CellSize=UDim2.fromOffset(25,22), CellPadding=UDim2.fromOffset(5,4), SortOrder=Enum.SortOrder.LayoutOrder}, popup)
                    Pad(popup,7,7,7,7)
                    for index,color in ipairs(palette) do
                        local chip = New("TextButton", {Name="Color"..index, Text="", BackgroundColor3=color, BorderSizePixel=0, AutoButtonColor=true, ZIndex=41}, popup)
                        Corner(chip,4)
                        chip.MouseButton1Click:Connect(function() apply(color); popup:Destroy(); popup=nil end)
                    end
                end)
                Register(row, config.Text)
                return {GetValue=function() return current end, SetValue=function(_,v) if typeof(v)=="Color3" then apply(v) end end, Object=row}
            end
            function group:AddKeybind(config)
                config=config or {}; local key=config.Default or Enum.KeyCode.RightShift; local listening=false
                local row=New("Frame",{Size=UDim2.new(1,0,0,30),BackgroundTransparency=1},holder)
                local label=Text(row,config.Text or "Keybind",11,Theme.Text,false); label.Size=UDim2.new(1,-95,1,0)
                local bind=Button(row,"Keybind",key.Name,UDim2.fromOffset(88,27),UDim2.new(1,-88,0,1)); bind.TextSize=10
                bind.MouseButton1Click:Connect(function() listening=true; bind.Text="..." end)
                UserInputService.InputBegan:Connect(function(input,processed)
                    if listening and input.UserInputType==Enum.UserInputType.Keyboard then key=input.KeyCode; listening=false; bind.Text=key.Name; if config.Changed then task.spawn(config.Changed,key) end
                    elseif not processed and not listening and input.KeyCode==key and config.Callback then task.spawn(config.Callback) end
                end)
                Register(row,config.Text); return {SetValue=function(_,v)key=v;bind.Text=v.Name end,GetValue=function()return key end,Object=row}
            end
            function group:AddParagraph(config)
                config=config or {}; local row=New("Frame",{Size=UDim2.new(1,0,0,0),BackgroundTransparency=1},holder); row.AutomaticSize=Enum.AutomaticSize.Y
                local heading=Text(row,config.Title or "Information",12,Theme.Text,true); heading.Size=UDim2.new(1,0,0,18)
                local bodyText=Text(row,config.Content or "",11,Theme.Muted,false); bodyText.Position=UDim2.fromOffset(0,20); bodyText.Size=UDim2.new(1,0,0,0); bodyText.AutomaticSize=Enum.AutomaticSize.Y; bodyText.TextWrapped=true; bodyText.TextYAlignment=Enum.TextYAlignment.Top
                Register(row,(config.Title or "").." "..(config.Content or "")); return {SetText=function(_,v)bodyText.Text=tostring(v)end,Object=row}
            end
            return group
        end
        function tab:AddLeftGroupbox(groupName) return AddGroup(left,groupName) end
        function tab:AddRightGroupbox(groupName) return AddGroup(right,groupName) end
        function tab:AddGroupbox(groupName, side) return AddGroup(side=="Right" and right or left,groupName) end
        return tab
    end

    return self
end

Library.Theme = Theme
return Library
