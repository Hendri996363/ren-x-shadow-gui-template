-- REN X SHADOW GUI TEMPLATE
-- Standalone UI only: no Auto Parry, ESP, aimbot, gameplay, or remote logic.
-- Use _G.RenxShadowGUI:AddFeature({...}) from the same script after loading.

-- REN X SHADOW | NAVY EDITION | Delta Mobile + LuaProtect safe build
-- Features and GUI unchanged. Compatibility-only edits.
-- ============================================================================
-- REN X SHADOW | ELECTRIC NAVY EDITION
-- Architecture: Native REN X Engine + Independent Dual-Scroll Columns
-- Executor Compat: Delta Mobile, LuaProtect, Real, Solara, Synapse X
-- ============================================================================

-- -- Delta Mobile & LuaProtect compatibility shim --------------------------
-- Delta Mobile / LuaProtect / Solara compatibility shim (no feature change)
do
    local function safeWait(t)
        t = tonumber(t) or 0
        if type(task) == "table" and type(task.wait) == "function" then
            return task.wait(t)
        end
        if type(wait) == "function" then
            return wait(t)
        end
        local t0 = os.clock()
        while os.clock() - t0 < t do end
    end

    if type(task) ~= "table" then
        task = {}
    end
    if type(task.wait) ~= "function" then
        task.wait = safeWait
    end
    if type(task.spawn) ~= "function" then
        task.spawn = function(f, ...)
            local a = table.pack(...)
            local co = coroutine.create(function()
                return f(table.unpack(a, 1, a.n))
            end)
            local ok, err = coroutine.resume(co)
            if not ok then
                -- never throw to host (LuaProtect / WASM abort guard)
                pcall(warn, "[REN X SHADOW] spawn:", err)
            end
            return co
        end
    end
    if type(task.delay) ~= "function" then
        task.delay = function(t, f, ...)
            local a = table.pack(...)
            return task.spawn(function()
                task.wait(t)
                f(table.unpack(a, 1, a.n))
            end)
        end
    end
    if type(task.defer) ~= "function" then
        task.defer = function(f, ...)
            local a = table.pack(...)
            return task.spawn(function()
                task.wait()
                f(table.unpack(a, 1, a.n))
            end)
        end
    end
end

if type(table.unpack) ~= "function" then
    table.unpack = unpack
end
if type(table.pack) ~= "function" then
    table.pack = function(...)
        return { n = select("#", ...), ... }
    end
end

if type(getgenv) ~= "function" then
    getgenv = function() return _G end
end

if type(writefile) ~= "function" then writefile = function() end end
if type(readfile) ~= "function" then readfile = function() return "" end end
if type(isfile) ~= "function" then isfile = function() return false end end
if type(makefolder) ~= "function" then makefolder = function() end end
if type(isfolder) ~= "function" then isfolder = function() return false end end
if type(listfiles) ~= "function" then listfiles = function() return {} end end
if type(delfile) ~= "function" then delfile = function() end end

-- Soft newcclosure (some mobile builds crash on real newcclosure)
if type(newcclosure) ~= "function" then
    newcclosure = function(f) return f end
end

if type(checkcaller) ~= "function" then
    checkcaller = function() return false end
end

if type(getnamecallmethod) ~= "function" then
    getnamecallmethod = function() return "" end
end

if type(hookmetamethod) ~= "function" then
    hookmetamethod = function(obj, method, hook)
        local ok, mt = pcall(function()
            return getrawmetatable and getrawmetatable(obj)
        end)
        if not ok or type(mt) ~= "table" then
            return function() end
        end
        local old = rawget(mt, method)
        pcall(function()
            if setreadonly then setreadonly(mt, false) end
        end)
        pcall(function()
            rawset(mt, method, function(...)
                local ok2, a, b, c, d, e = pcall(hook, old, ...)
                if ok2 then return a, b, c, d, e end
                if type(old) == "function" then return old(...) end
            end)
        end)
        pcall(function()
            if setreadonly then setreadonly(mt, true) end
        end)
        return old or function() end
    end
end

if type(gethui) ~= "function" then
    gethui = function()
        local ok, h = pcall(function() return game:GetService("CoreGui") end)
        if ok and h then return h end
        local lp = game:GetService("Players").LocalPlayer
        if lp then return lp:WaitForChild("PlayerGui", 5) end
        return game:GetService("Players")
    end
end

pcall(function()
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
end)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    local okPlr = pcall(function()
        LocalPlayer = Players:GetPropertyChangedSignal("LocalPlayer"):Wait() and Players.LocalPlayer
    end)
    if not okPlr or not LocalPlayer then
        LocalPlayer = Players.PlayerAdded:Wait()
    end
end

local Lucide
pcall(function()
    if type(game.HttpGet) ~= "function" and type(game.HttpGetAsync) ~= "function" then return end
    local rawHttp
    pcall(function()
        if type(game.HttpGet) == "function" then
            rawHttp = game:HttpGet("https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau")
        end
    end)
    if type(rawHttp) ~= "string" or #rawHttp < 20 then return end
    if type(loadstring) ~= "function" then return end
    local fn = loadstring(rawHttp)
    if type(fn) == "function" then
        local okL, lib = pcall(fn)
        if okL then Lucide = lib end
    end
end)

local function GetSafeGuiParent()
    local ok, res = pcall(function()
        if type(gethui) == "function" then
            local h = gethui()
            if typeof(h) == "Instance" then
                return h
            end
        end
        if CoreGui:FindFirstChild("RobloxGui") then
            return CoreGui
        end
        return LocalPlayer:WaitForChild("PlayerGui", 10)
    end)
    if ok and typeof(res) == "Instance" then
        return res
    end
    return LocalPlayer:WaitForChild("PlayerGui", 10)
end

local GuiParent = GetSafeGuiParent()
if GuiParent:FindFirstChild("RenXShadowGui") then
    GuiParent:FindFirstChild("RenXShadowGui"):Destroy()
end

-- ============================================================================
-- 1. CORE RENXSHADOW ENGINE
-- ============================================================================
local RenxShadow = {
    Version = "v5.3",
    FeatureRegistry = {},
    Flags = {},
    Sliders = {},
    Values = {},
    Loops = {},
    Tabs = {},
    SearchRegistry = {}
}

setmetatable(RenxShadow.Flags, {
    __index = function()
        return false
    end
})

setmetatable(RenxShadow.Sliders, {
    __index = function()
        return { Value = 15, Range = 15, Min = 1, Max = 100 }
    end
})

function RenxShadow:BindLoop(id, eventSignal, callback)
    if self.Loops[id] then
        pcall(function() self.Loops[id]:Disconnect() end)
        self.Loops[id] = nil
    end
    if eventSignal and callback then
        self.Loops[id] = eventSignal:Connect(callback)
    end
end

function RenxShadow:UnbindLoop(id)
    if self.Loops[id] then
        pcall(function() self.Loops[id]:Disconnect() end)
        self.Loops[id] = nil
    end
end

function RenxShadow:UnbindAll()
    for id, conn in pairs(self.Loops) do
        pcall(function() conn:Disconnect() end)
        self.Loops[id] = nil
    end
end

function RenxShadow:GetValue(sliderKey, fallback)
    local entry = rawget(self.Sliders, sliderKey)
    if type(entry) == "table" then
        return entry.Value or entry.Range or fallback or 10
    elseif type(entry) == "number" then
        return entry
    end
    return fallback or 10
end

function RenxShadow:GetSelect(selectKey, fallback)
    local value = self.Values and self.Values[selectKey]
    return value ~= nil and value or fallback
end

function RenxShadow:Notify(title, text, duration)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "REN X SHADOW | " .. tostring(title),
            Text = tostring(text),
            Duration = duration or 2.5
        })
    end)
end

-- ============================================================================
-- 2. DARK OBSIDIAN + DEEP PURPLE PALETTE
-- ============================================================================
local Theme = {
    ObsidianVoid = Color3.fromRGB(6, 10, 18),
    ObsidianPanel = Color3.fromRGB(10, 18, 30),
    ObsidianCard = Color3.fromRGB(15, 27, 42),
    ObsidianDrawer = Color3.fromRGB(9, 17, 28),
    RoyalAmethyst = Color3.fromRGB(16, 55, 101),
    AmethystGlow = Color3.fromRGB(49, 139, 255),
    PurpleAccent = Color3.fromRGB(91, 177, 255),
    PurpleMuted = Color3.fromRGB(40, 91, 151),
    PureWhite = Color3.fromRGB(239, 246, 255),
    TextSecondary = Color3.fromRGB(151, 171, 194),
    BorderSubtle = Color3.fromRGB(32, 55, 78),
    OnlineGreen = Color3.fromRGB(67, 211, 145),
    CrimsonDanger = Color3.fromRGB(235, 86, 102)
}

local RENX_ASSETS = {
    logo_id = "rbxassetid://81123012654017",
    bg_id = "rbxassetid://81123012654017",
    bg_transparency = 0.78,
    minisize_logo_id = "rbxassetid://81123012654017"
}

local TAB_ICONS = {
    Dashboard = { Lucide = "home", Id = "" },
    Elements  = { Lucide = "layout-grid", Id = "" },
    Survivor = { Lucide = "users",    Id = "" },
    Visuals  = { Lucide = "eye",      Id = "" },
    Killer   = { Lucide = "crosshair",Id = "" },
    Misc     = { Lucide = "sparkles", Id = "" },
    Config   = { Lucide = "sliders",  Id = "" }
}

local function CreateLucideIcon(parent, iconName, sizePx, color3, pos, anchor, zIndex)
    if Lucide and type(Lucide.ImageLabel) == "function" then
        local ok, icon = pcall(function()
            return Lucide.ImageLabel(iconName, sizePx or 14, {
                BackgroundTransparency = 1,
                ImageColor3 = color3 or Theme.PurpleAccent,
                Size = UDim2.fromOffset(sizePx or 14, sizePx or 14),
                Position = pos or UDim2.fromScale(0.5, 0.5),
                AnchorPoint = anchor or Vector2.new(0.5, 0.5),
                ZIndex = zIndex or 6,
                Parent = parent
            })
        end)
        if ok and icon then
            icon.ImageColor3 = color3 or Theme.PurpleAccent
            return icon
        end
    end
    return nil
end

-- ============================================================================
-- 3. UI BUILDER UTILITIES
-- ============================================================================
local function Create(className, props, children)
    local inst = Instance.new(className)
    local targetParent = nil
    for k, v in pairs(props or {}) do
        if k == "Parent" then
            targetParent = v
        else
            pcall(function() inst[k] = v end)
        end
    end
    for _, child in ipairs(children or {}) do
        if typeof(child) == "Instance" then
            child.Parent = inst
        end
    end
    if targetParent ~= nil then
        pcall(function() inst.Parent = targetParent end)
    end
    return inst
end

local function AddCorner(parent, px)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, px or 10),
        Parent = parent
    })
end

local function AddStroke(parent, color, thickness, transparency)
    return Create("UIStroke", {
        Color = color or Theme.BorderSubtle,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent
    })
end

-- Static neon treatment: fixed blue/silver highlight, no animated shimmer.
-- This keeps the UI consistent with the REN X SHADOW reference image and lighter on mobile.
local function AddShimmerBeam(strokeInst, baseColor, beamColor, speed)
    return Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(20, 58, 112)),
            ColorSequenceKeypoint.new(0.34, Color3.fromRGB(20, 58, 112)),
            ColorSequenceKeypoint.new(0.47, Color3.fromRGB(49, 139, 255)),
            ColorSequenceKeypoint.new(0.53, Color3.fromRGB(142, 207, 255)),
            ColorSequenceKeypoint.new(0.59, Color3.fromRGB(49, 139, 255)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(11, 29, 61))
        }),
        Rotation = 135,
        Parent = strokeInst
    })
end

local function AddStaticDiagonalAccents(parent, zIndex)
    local group = Create("Frame", {
        Name = "StaticBlueAccents",
        Size = UDim2.new(0, 132, 1, 0),
        Position = UDim2.new(1, -132, 0, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = zIndex or 5,
        Parent = parent
    })
    local function stripe(x, w, color, transparency)
        local f = Create("Frame", {
            Size = UDim2.new(0, w, 0, 190),
            Position = UDim2.new(0, x, 0, -24),
            Rotation = 35,
            BackgroundColor3 = color,
            BackgroundTransparency = transparency,
            BorderSizePixel = 0,
            ZIndex = (zIndex or 5) + 1,
            Parent = group
        })
        AddCorner(f, 3)
    end
    stripe(34, 12, Color3.fromRGB(25, 87, 180), 0.30)
    stripe(59, 9, Color3.fromRGB(49, 139, 255), 0.08)
    stripe(80, 7, Color3.fromRGB(129, 205, 255), 0.22)
    return group
end

-- ============================================================================
-- 4. MAIN WINDOW SHELL
-- ============================================================================
local ScreenGui = Create("ScreenGui", {
    Name = "RenXShadowGui",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Global
})
if not pcall(function() ScreenGui.Parent = GuiParent end) or not ScreenGui.Parent then
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local isMobile = false
local initialScale = 0.78
pcall(function()
    local cam = workspace.CurrentCamera
    if cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0 then
        local vx, vy = cam.ViewportSize.X, cam.ViewportSize.Y
        isMobile = (vx < 820) or (vy < 520) or (vx < vy) or UserInputService.TouchEnabled
        if isMobile then
            local fitX = (vx - 16) / 760
            local fitY = (vy - 16) / 468
            initialScale = math.clamp(math.min(fitX, fitY) * 0.96, 0.56, 0.86)
        else
            local fitX = (vx - 24) / 760
            local fitY = (vy - 24) / 468
            initialScale = math.clamp(math.min(fitX, fitY) * 0.92, 0.70, 0.96)
        end
    end
end)
local UiScale = Create("UIScale", { Scale = initialScale })
RenxShadow.BaseScale = initialScale
RenxShadow.IsMobile = isMobile

local MainWindow = Create("Frame", {
    Name = "MainWindow",
    Size = UDim2.new(0, 760, 0, 468),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = Theme.ObsidianVoid,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Parent = ScreenGui
}, { UiScale })
AddCorner(MainWindow, 22)

local OuterWindowStroke = AddStroke(MainWindow, Theme.AmethystGlow, 1.6, 0.18)
AddShimmerBeam(OuterWindowStroke, Theme.RoyalAmethyst, Theme.PurpleAccent, 1.35)

local AuraBackdrop = Create("Frame", {
    Name = "AuraBackdrop",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(255, 255, 255),
    BackgroundTransparency = 0.84,
    BorderSizePixel = 0,
    ZIndex = 0,
    Parent = MainWindow
})
local AuraGradient = Create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(24, 83, 148)),
        ColorSequenceKeypoint.new(0.35, Color3.fromRGB(8, 20, 36)),
        ColorSequenceKeypoint.new(0.68, Color3.fromRGB(83, 169, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(24, 83, 148))
    }),
    Rotation = 25,
    Parent = AuraBackdrop
})

local AuraPulseLayer = Create("Frame", {
    Name = "AuraPulseLayer",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(27, 98, 176),
    BackgroundTransparency = 0.92,
    BorderSizePixel = 0,
    ZIndex = 1,
    Parent = MainWindow
})
local AuraPulseGrad = Create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(156, 88, 245)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(7, 15, 26)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(20, 70, 126))
    }),
    Offset = Vector2.new(-0.8, 0),
    Parent = AuraPulseLayer
})

-- Background aura is intentionally static to match the hard-coded reference treatment.

-- ============================================================================
-- 5. COMPACT COMMAND SIDEBAR
-- ============================================================================
local Sidebar = Create("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 142, 1, -24),
    Position = UDim2.new(0, 12, 0, 12),
    BackgroundColor3 = Theme.ObsidianPanel,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = MainWindow
})
AddCorner(Sidebar, 18)
AddStroke(Sidebar, Theme.BorderSubtle, 1, 0.25)

local BrandCard = Create("Frame", {
    Name = "BrandCard",
    Size = UDim2.new(1, -16, 0, 62),
    Position = UDim2.new(0, 8, 0, 10),
    BackgroundColor3 = Theme.ObsidianCard,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Sidebar
})
AddCorner(BrandCard, 12)
local BrandCardStroke = AddStroke(BrandCard, Theme.PurpleMuted, 1.1, 0.25)
AddShimmerBeam(BrandCardStroke, Theme.RoyalAmethyst, Theme.PureWhite, 1.5)

local LogoFrame = Create("Frame", {
    Size = UDim2.new(0, 36, 0, 36),
    Position = UDim2.new(0, 10, 0.5, -18),
    BackgroundColor3 = Theme.ObsidianVoid,
    ZIndex = 4,
    Parent = BrandCard
})
AddCorner(LogoFrame, 9)
local LogoStroke = AddStroke(LogoFrame, Theme.PurpleAccent, 1.1, 0.25)
AddShimmerBeam(LogoStroke, Theme.RoyalAmethyst, Theme.PureWhite, 1.8)

Create("ImageLabel", {
    Size = UDim2.new(1, -4, 1, -4),
    Position = UDim2.new(0, 2, 0, 2),
    BackgroundTransparency = 1,
    Image = RENX_ASSETS.logo_id,
    ScaleType = Enum.ScaleType.Fit,
    ZIndex = 5,
    Parent = LogoFrame
})

Create("TextLabel", {
    Size = UDim2.new(1, -62, 0, 17),
    Position = UDim2.new(0, 52, 0, 10),
    BackgroundTransparency = 1,
    Text = "REN X SHADOW",
    Font = Enum.Font.GothamBlack,
    TextSize = 10.5,
    TextColor3 = Theme.PureWhite,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 4,
    Parent = BrandCard
})

Create("TextLabel", {
    Size = UDim2.new(1, -62, 0, 13),
    Position = UDim2.new(0, 52, 0, 31),
    BackgroundTransparency = 1,
    Text = "CONTROL CENTER",
    Font = Enum.Font.GothamBold,
    TextSize = 8,
    TextColor3 = Theme.PurpleAccent,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 4,
    Parent = BrandCard
})

local SearchBoxFrame = Create("Frame", {
    Name = "SearchBoxFrame",
    Size = UDim2.new(1, -16, 0, 30),
    Position = UDim2.new(0, 8, 0, 72),
    BackgroundColor3 = Theme.ObsidianCard,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Sidebar
})
AddCorner(SearchBoxFrame, 9)
AddStroke(SearchBoxFrame, Theme.BorderSubtle, 1, 0.25)
CreateLucideIcon(SearchBoxFrame, "search", 13, Theme.TextSecondary, UDim2.new(0, 13, 0.5, 0), Vector2.new(0.5, 0.5), 4)

local SearchBar = Create("TextBox", {
    Name = "SearchBar",
    Size = UDim2.new(1, -32, 1, 0),
    Position = UDim2.new(0, 26, 0, 0),
    BackgroundTransparency = 1,
    PlaceholderText = "Find a feature...",
    PlaceholderColor3 = Theme.TextSecondary,
    Text = "",
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextColor3 = Theme.PureWhite,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
    ZIndex = 4,
    Parent = SearchBoxFrame
})

local NavContainer = Create("ScrollingFrame", {
    Name = "NavContainer",
    Size = UDim2.new(1, -12, 1, -172),
    Position = UDim2.new(0, 6, 0, 108),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    ScrollBarImageColor3 = Theme.AmethystGlow,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ZIndex = 3,
    Parent = Sidebar
}, {
    Create("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder
    }),
    Create("UIPadding", {
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 2),
        PaddingLeft = UDim.new(0, 2),
        PaddingRight = UDim.new(0, 4)
    })
})

local MemberCard = Create("Frame", {
    Name = "MemberCard",
    Size = UDim2.new(1, -16, 0, 44),
    Position = UDim2.new(0, 8, 1, -52),
    BackgroundColor3 = Theme.ObsidianCard,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Sidebar
})
AddCorner(MemberCard, 11)
local MemberCardStroke = AddStroke(MemberCard, Theme.PurpleMuted, 1.25, 0.15)
AddShimmerBeam(MemberCardStroke, Theme.RoyalAmethyst, Theme.PureWhite, 1.55)

local AvatarIcon = Create("ImageLabel", {
    Size = UDim2.new(0, 28, 0, 28),
    Position = UDim2.new(0, 8, 0.5, -14),
    BackgroundColor3 = Theme.ObsidianVoid,
    Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150",
    ZIndex = 4,
    Parent = MemberCard
})
AddCorner(AvatarIcon, 14)
local AvatarStroke = AddStroke(AvatarIcon, Theme.PurpleAccent, 1.35, 0.1)
AddShimmerBeam(AvatarStroke, Theme.AmethystGlow, Theme.PureWhite, 1.95)

local OnlineDot = Create("Frame", {
    Name = "OnlinePulseDot",
    Size = UDim2.new(0, 8, 0, 8),
    Position = UDim2.new(1, -6, 1, -6),
    BackgroundColor3 = Theme.OnlineGreen,
    BorderSizePixel = 0,
    ZIndex = 6,
    Parent = AvatarIcon
})
AddCorner(OnlineDot, 999)
AddStroke(OnlineDot, Theme.ObsidianVoid, 1.5, 0)

local ProfileGlowLayer = Create("Frame", {
    Name = "ProfileGlowLayer",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Theme.AmethystGlow,
    BackgroundTransparency = 0.92,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = MemberCard
})
AddCorner(ProfileGlowLayer, 11)

local ProfileGlowGrad = Create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Theme.PurpleAccent),
        ColorSequenceKeypoint.new(0.50, Theme.ObsidianCard),
        ColorSequenceKeypoint.new(1.00, Theme.AmethystGlow)
    }),
    Offset = Vector2.new(-0.6, 0),
    Parent = ProfileGlowLayer
})

Create("TextLabel", {
    Size = UDim2.new(1, -44, 0, 14),
    Position = UDim2.new(0, 42, 0, 8),
    BackgroundTransparency = 1,
    Text = LocalPlayer.DisplayName,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Theme.PureWhite,
    TextTruncate = Enum.TextTruncate.AtEnd,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
    Parent = MemberCard
})

local MemberCardStatus = Create("TextLabel", {
    Size = UDim2.new(1, -44, 0, 13),
    Position = UDim2.new(0, 42, 0, 23),
    BackgroundTransparency = 1,
    Text = "@" .. LocalPlayer.Name,
    Font = Enum.Font.Gotham,
    TextSize = 9,
    TextColor3 = Theme.TextSecondary,
    TextTruncate = Enum.TextTruncate.AtEnd,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
    Parent = MemberCard
})

local AvatarScale = Create("UIScale", { Scale = 1, Parent = AvatarIcon })
local DotScale = Create("UIScale", { Scale = 1, Parent = OnlineDot })

task.spawn(function()
    local t = 0
    while MemberCard and MemberCard.Parent do
        t = t + RunService.RenderStepped:Wait()
        if ProfileGlowGrad and ProfileGlowGrad.Parent then
            ProfileGlowGrad.Offset = Vector2.new(math.sin(t * 1.4) * 0.65, 0)
        end
        if ProfileGlowLayer and ProfileGlowLayer.Parent then
            ProfileGlowLayer.BackgroundTransparency = 0.90 + math.sin(t * 2.1) * 0.03
        end
        if DotScale and DotScale.Parent then
            DotScale.Scale = 1 + math.sin(t * 3.5) * 0.16
        end
        if AvatarIcon and AvatarIcon.Parent and AvatarScale and AvatarScale.Parent then
            AvatarIcon.Rotation = math.sin(t * 1.8) * 2.2
        end
    end
end)

MemberCard.MouseEnter:Connect(function()
    TweenService:Create(MemberCard, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        BackgroundColor3 = Theme.ObsidianDrawer
    }):Play()
    TweenService:Create(MemberCardStroke, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {
        Color = Theme.PurpleAccent,
        Transparency = 0.05
    }):Play()
    TweenService:Create(AvatarScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = 1.1
    }):Play()
    if MemberCardStatus then
        TweenService:Create(MemberCardStatus, TweenInfo.new(0.2), {
            TextColor3 = Theme.PurpleAccent
        }):Play()
    end
end)

MemberCard.MouseLeave:Connect(function()
    TweenService:Create(MemberCard, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        BackgroundColor3 = Theme.ObsidianCard
    }):Play()
    TweenService:Create(MemberCardStroke, TweenInfo.new(0.22, Enum.EasingStyle.Quint), {
        Color = Theme.PurpleMuted,
        Transparency = 0.15
    }):Play()
    TweenService:Create(AvatarScale, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
        Scale = 1.0
    }):Play()
    if MemberCardStatus then
        TweenService:Create(MemberCardStatus, TweenInfo.new(0.2), {
            TextColor3 = Theme.TextSecondary
        }):Play()
    end
end)

-- ============================================================================
-- 6. WIDE COMMAND WORKSPACE
-- ============================================================================
local WorkspacePanel = Create("Frame", {
    Name = "WorkspacePanel",
    Size = UDim2.new(1, -174, 1, -24),
    Position = UDim2.new(0, 162, 0, 12),
    BackgroundColor3 = Theme.ObsidianPanel,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = MainWindow
})
AddCorner(WorkspacePanel, 18)
AddStroke(WorkspacePanel, Theme.BorderSubtle, 1, 0.25)

local TopHeader = Create("Frame", {
    Name = "TopHeader",
    Size = UDim2.new(1, -20, 0, 50),
    Position = UDim2.new(0, 10, 0, 10),
    BackgroundColor3 = Theme.ObsidianCard,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = WorkspacePanel
})
AddCorner(TopHeader, 14)
AddStroke(TopHeader, Theme.BorderSubtle, 1, 0.3)

local HeaderTitle = Create("TextLabel", {
    Size = UDim2.new(0, 210, 0, 18),
    Position = UDim2.new(0, 14, 0, 7),
    BackgroundTransparency = 1,
    Text = "Dashboard",
    Font = Enum.Font.GothamBlack,
    TextSize = 15,
    TextColor3 = Theme.PureWhite,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
    Parent = TopHeader
})

local HeaderDesc = Create("TextLabel", {
    Size = UDim2.new(0, 250, 0, 14),
    Position = UDim2.new(0, 14, 0, 27),
    BackgroundTransparency = 1,
    Text = "Script information & overview",
    Font = Enum.Font.Gotham,
    TextSize = 10.5,
    TextColor3 = Theme.TextSecondary,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
    Parent = TopHeader
})

local HubBadge = Create("Frame", {
    Size = UDim2.new(0, 120, 0, 26),
    Position = UDim2.new(1, -192, 0.5, -13),
    BackgroundColor3 = Theme.ObsidianVoid,
    BorderSizePixel = 0,
    ZIndex = 4,
    Parent = TopHeader
})
AddCorner(HubBadge, 13)
local HubBadgeStroke = AddStroke(HubBadge, Theme.PurpleMuted, 1.1, 0.2)
AddShimmerBeam(HubBadgeStroke, Theme.RoyalAmethyst, Theme.PureWhite, 1.6)

Create("TextLabel", {
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundTransparency = 1,
    Text = "REN X SHADOW",
    Font = Enum.Font.GothamBold,
    TextSize = 9,
    TextColor3 = Theme.PureWhite,
    TextTruncate = Enum.TextTruncate.AtEnd,
    ZIndex = 5,
    Parent = HubBadge
})

local MinBtn = Create("TextButton", {
    Size = UDim2.new(0, 26, 0, 26),
    Position = UDim2.new(1, -62, 0.5, -13),
    BackgroundColor3 = Theme.ObsidianVoid,
    AutoButtonColor = false,
    Text = "",
    ZIndex = 4,
    Parent = TopHeader
})
AddCorner(MinBtn, 8)
AddStroke(MinBtn, Theme.BorderSubtle, 1, 0.3)
local minIcon = CreateLucideIcon(MinBtn, "minus", 14, Theme.PureWhite, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 5)
if not minIcon then
    MinBtn.Text = "-"
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.TextSize = 13
    MinBtn.TextColor3 = Theme.PureWhite
end

local CloseBtn = Create("TextButton", {
    Size = UDim2.new(0, 26, 0, 26),
    Position = UDim2.new(1, -32, 0.5, -13),
    BackgroundColor3 = Theme.ObsidianVoid,
    AutoButtonColor = false,
    Text = "",
    ZIndex = 4,
    Parent = TopHeader
})
AddCorner(CloseBtn, 8)
AddStroke(CloseBtn, Theme.CrimsonDanger, 1, 0.45)
local closeIcon = CreateLucideIcon(CloseBtn, "x", 14, Theme.CrimsonDanger, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 5)
if not closeIcon then
    CloseBtn.Text = "X"
    CloseBtn.Font = Enum.Font.GothamBold
    CloseBtn.TextSize = 13
    CloseBtn.TextColor3 = Theme.CrimsonDanger
end

local FloatingDock = Create("ImageButton", {
    Name = "FloatingDock",
    Size = UDim2.new(0, 48, 0, 48),
    Position = UDim2.fromOffset(20, 120),
    AnchorPoint = Vector2.new(0, 0),
    BackgroundColor3 = Theme.ObsidianVoid,
    Image = RENX_ASSETS.minisize_logo_id,
    ScaleType = Enum.ScaleType.Fit,
    AutoButtonColor = false,
    Visible = false,
    ZIndex = 30,
    Parent = ScreenGui
})
AddCorner(FloatingDock, 12)
local DockStroke = AddStroke(FloatingDock, Theme.AmethystGlow, 1.4, 0.15)
AddShimmerBeam(DockStroke, Theme.RoyalAmethyst, Theme.PureWhite, 1.6)

local ConfirmBackdrop = Create("Frame", {
    Name = "ConfirmBackdrop",
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(4, 3, 8),
    BackgroundTransparency = 0.32,
    Visible = false,
    ZIndex = 60,
    Parent = MainWindow
})
AddCorner(ConfirmBackdrop, 18)

local ConfirmDialog = Create("Frame", {
    Size = UDim2.new(0, 296, 0, 138),
    Position = UDim2.new(0.5, -148, 0.5, -69),
    BackgroundColor3 = Theme.ObsidianCard,
    ZIndex = 61,
    Parent = ConfirmBackdrop
})
AddCorner(ConfirmDialog, 14)
AddStroke(ConfirmDialog, Theme.AmethystGlow, 1.3, 0.2)

Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 22),
    Position = UDim2.new(0, 12, 0, 14),
    BackgroundTransparency = 1,
    Text = "Close REN X SHADOW?",
    Font = Enum.Font.GothamBlack,
    TextSize = 14,
    TextColor3 = Theme.PureWhite,
    ZIndex = 62,
    Parent = ConfirmDialog
})

Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 32),
    Position = UDim2.new(0, 12, 0, 40),
    BackgroundTransparency = 1,
    Text = "Are you sure you want to close REN X SHADOW?",
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = Theme.TextSecondary,
    TextWrapped = true,
    ZIndex = 62,
    Parent = ConfirmDialog
})

local BtnYes = Create("TextButton", {
    Size = UDim2.new(0, 124, 0, 34),
    Position = UDim2.new(0, 16, 1, -46),
    BackgroundColor3 = Theme.CrimsonDanger,
    Text = "Yes",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = Theme.PureWhite,
    ZIndex = 62,
    Parent = ConfirmDialog
})
AddCorner(BtnYes, 8)

local BtnNo = Create("TextButton", {
    Size = UDim2.new(0, 124, 0, 34),
    Position = UDim2.new(1, -140, 1, -46),
    BackgroundColor3 = Theme.RoyalAmethyst,
    Text = "No",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = Theme.PureWhite,
    ZIndex = 62,
    Parent = ConfirmDialog
})
AddCorner(BtnNo, 8)
AddStroke(BtnNo, Theme.PurpleMuted, 1, 0.35)

CloseBtn.MouseButton1Click:Connect(function() ConfirmBackdrop.Visible = true end)
BtnNo.MouseButton1Click:Connect(function() ConfirmBackdrop.Visible = false end)
BtnYes.MouseButton1Click:Connect(function()
    RenxShadow:UnbindAll()
    ScreenGui:Destroy()
end)

local DockScale = Create("UIScale", { Scale = 1, Parent = FloatingDock })

MinBtn.MouseButton1Click:Connect(function()
    local tw = TweenService:Create(UiScale, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
        Scale = initialScale * 0.85
    })
    tw:Play()
    tw.Completed:Connect(function()
        MainWindow.Visible = false
        UiScale.Scale = initialScale
        DockScale.Scale = 0.7
        FloatingDock.Visible = true
        TweenService:Create(DockScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Scale = 1.0
        }):Play()
    end)
end)

local function AttachDrag(dragHandle, moveTarget, onTapCallback)
    local dragging = false
    local dragInput = nil
    local startMouse = Vector2.zero
    local startPos = moveTarget.Position
    local movedDist = 0

    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            startMouse = input.Position
            startPos = moveTarget.Position
            movedDist = 0
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    local wasTap = dragging and (movedDist < 10)
                    dragging = false
                    dragInput = nil
                    if wasTap and type(onTapCallback) == "function" then
                        onTapCallback()
                    end
                end
            end)
        end
    end)

    dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - startMouse
            movedDist = math.max(movedDist, delta.Magnitude)

            local cam = workspace.CurrentCamera
            local vx = (cam and cam.ViewportSize.X > 0 and cam.ViewportSize.X) or 1280
            local vy = (cam and cam.ViewportSize.Y > 0 and cam.ViewportSize.Y) or 720
            local sc = (moveTarget == MainWindow and UiScale and UiScale.Scale) or 1
            local sw = (moveTarget == MainWindow and (760 * sc)) or (moveTarget.AbsoluteSize.X * sc)
            local sh = (moveTarget == MainWindow and (468 * sc)) or (moveTarget.AbsoluteSize.Y * sc)

            if moveTarget == FloatingDock then
                local curAbsX = (startPos.X.Scale * vx) + startPos.X.Offset + delta.X
                local curAbsY = (startPos.Y.Scale * vy) + startPos.Y.Offset + delta.Y
                local clampedX = math.clamp(curAbsX, 2, math.max(2, vx - sw - 2))
                local clampedY = math.clamp(curAbsY, 2, math.max(2, vy - sh - 2))
                moveTarget.Position = UDim2.fromOffset(clampedX, clampedY)
            else
                local newX = startPos.X.Offset + delta.X
                local newY = startPos.Y.Offset + delta.Y
                local margin = 6
                local halfW = sw * 0.5
                local halfH = sh * 0.5
                local absX = vx * 0.5 + newX
                local absY = vy * 0.5 + newY
                absX = math.clamp(absX, halfW + margin, math.max(halfW + margin, vx - halfW - margin))
                absY = math.clamp(absY, halfH + margin, math.max(halfH + margin, vy - halfH - margin))
                moveTarget.Position = UDim2.new(startPos.X.Scale, absX - vx * 0.5, startPos.Y.Scale, absY - vy * 0.5)
            end
        end
    end)
end

AttachDrag(TopHeader, MainWindow)
AttachDrag(BrandCard, MainWindow)
AttachDrag(FloatingDock, FloatingDock, function()
    FloatingDock.Visible = false
    UiScale.Scale = initialScale * 0.88
    MainWindow.Visible = true
    TweenService:Create(UiScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = initialScale
    }):Play()
end)

-- ============================================================================
-- 7. DUAL-COLUMN INDEPENDENT SCROLLING TAB SYSTEM
-- ============================================================================
local PagesStage = Create("Frame", {
    Name = "PagesStage",
    Size = UDim2.new(1, -20, 1, -112),
    Position = UDim2.new(0, 10, 0, 70),
    BackgroundTransparency = 1,
    ZIndex = 3,
    Parent = WorkspacePanel
})

local TelemetryBar = Create("Frame", {
    Name = "TelemetryBar",
    Size = UDim2.new(1, -20, 0, 26),
    Position = UDim2.new(0, 10, 1, -36),
    BackgroundColor3 = Theme.ObsidianCard,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = WorkspacePanel
})
AddCorner(TelemetryBar, 8)
AddStroke(TelemetryBar, Theme.BorderSubtle, 1, 0.35)
AddStaticDiagonalAccents(TelemetryBar, 4)

local TelemetryText = Create("TextLabel", {
    Size = UDim2.new(1, -20, 1, 0),
    Position = UDim2.new(0, 12, 0, 0),
    BackgroundTransparency = 1,
    Text = "SCRIPT PREMIUM REN X SHADOW  ||  SCRIPT TOP",
    Font = Enum.Font.GothamSemibold,
    TextSize = 10.5,
    TextColor3 = Theme.TextSecondary,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
    Parent = TelemetryBar
})

-- Footer branding statis; FPS dan ping tidak lagi dipantau.

local function DrawOrganicTabIcon(holder, tabName)
    local accent = Theme.PurpleAccent
    local glow = Theme.AmethystGlow
    local iconScale = Create("UIScale", { Scale = 1, Parent = holder })

    if tabName == "Dashboard" then
        local halo = Create("Frame", { Size = UDim2.new(0, 11, 0, 11), Position = UDim2.new(0.5, -5.5, 0.5, -5.5), BackgroundTransparency = 1, ZIndex = 7, Parent = holder })
        AddCorner(halo, 999); AddStroke(halo, accent, 1.2, 0.15)
        local core = Create("Frame", { Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(0.5, -2.5, 0.5, -2.5), BackgroundColor3 = glow, BorderSizePixel = 0, ZIndex = 8, Parent = holder })
        AddCorner(core, 999)
    elseif tabName == "Survivor" then
        local aura = Create("Frame", { Size = UDim2.new(0, 11, 0, 11), Position = UDim2.new(0.5, -5.5, 0.5, -5.5), BackgroundColor3 = glow, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 7, Parent = holder })
        AddCorner(aura, 999); AddStroke(aura, accent, 1.2, 0.15)
        local pulse = Create("Frame", { Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(0.5, -2.5, 0.5, -2.5), BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 8, Parent = holder })
        AddCorner(pulse, 999)
    elseif tabName == "Visuals" then
        local lens = Create("Frame", { Size = UDim2.new(0, 12, 0, 8), Position = UDim2.new(0.5, -6, 0.5, -4), BackgroundColor3 = glow, BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 7, Parent = holder })
        AddCorner(lens, 999); AddStroke(lens, accent, 1.2, 0.1)
        local pupil = Create("Frame", { Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(0.5, -2.5, 0.5, -2.5), BackgroundColor3 = glow, BorderSizePixel = 0, ZIndex = 8, Parent = holder })
        AddCorner(pupil, 999)
    elseif tabName == "Killer" then
        local outer = Create("Frame", { Size = UDim2.new(0, 11, 0, 11), Position = UDim2.new(0.5, -5.5, 0.5, -5.5), BackgroundColor3 = glow, BackgroundTransparency = 0.82, BorderSizePixel = 0, ZIndex = 7, Parent = holder })
        AddCorner(outer, 999); AddStroke(outer, accent, 1.2, 0.1)
        local core = Create("Frame", { Size = UDim2.new(0, 4, 0, 4), Position = UDim2.new(0.5, -2, 0.5, -2), BackgroundColor3 = Theme.PureWhite, BorderSizePixel = 0, ZIndex = 9, Parent = holder })
        AddCorner(core, 999)
    elseif tabName == "Misc" then
        local n1 = Create("Frame", { Size = UDim2.new(0, 5, 0, 5), Position = UDim2.new(0.5, -5, 0.5, -4), BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 7, Parent = holder }); AddCorner(n1, 999)
        local n2 = Create("Frame", { Size = UDim2.new(0, 4, 0, 4), Position = UDim2.new(0.5, 1, 0.5, -2), BackgroundColor3 = glow, BorderSizePixel = 0, ZIndex = 7, Parent = holder }); AddCorner(n2, 999)
        local n3 = Create("Frame", { Size = UDim2.new(0, 4, 0, 4), Position = UDim2.new(0.5, -2, 0.5, 2), BackgroundColor3 = Theme.TextSecondary, BorderSizePixel = 0, ZIndex = 7, Parent = holder }); AddCorner(n3, 999)
    else
        local trackTop = Create("Frame", { Size = UDim2.new(0, 11, 0, 2), Position = UDim2.new(0.5, -5.5, 0.5, -3), BackgroundColor3 = accent, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 7, Parent = holder }); AddCorner(trackTop, 999)
        local beadTop = Create("Frame", { Size = UDim2.new(0, 4, 0, 4), Position = UDim2.new(0.5, 1, 0.5, -4), BackgroundColor3 = accent, BorderSizePixel = 0, ZIndex = 8, Parent = holder }); AddCorner(beadTop, 999)
        local trackBot = Create("Frame", { Size = UDim2.new(0, 11, 0, 2), Position = UDim2.new(0.5, -5.5, 0.5, 1.5), BackgroundColor3 = glow, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 7, Parent = holder }); AddCorner(trackBot, 999)
        local beadBot = Create("Frame", { Size = UDim2.new(0, 4, 0, 4), Position = UDim2.new(0.5, -4, 0.5, 0.5), BackgroundColor3 = glow, BorderSizePixel = 0, ZIndex = 8, Parent = holder }); AddCorner(beadBot, 999)
    end
    return iconScale
end

local function BuildTabBadge(parent, tabName)
    local iconCfg = TAB_ICONS[tabName] or { Lucide = "circle", Id = "" }
    local Badge = Create("Frame", { Name = "IconBadge", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 8, 0.5, -12), BackgroundColor3 = Theme.ObsidianVoid, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 5, Parent = parent })
    AddCorner(Badge, 8)
    local BStroke = AddStroke(Badge, Theme.BorderSubtle, 1, 0.4)
    local iconScale, iconImage

    if iconCfg.Id and iconCfg.Id ~= "" then
        iconImage = Create("ImageLabel", { Size = UDim2.new(0, 14, 0, 14), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = iconCfg.Id, ImageColor3 = Theme.TextSecondary, ScaleType = Enum.ScaleType.Fit, ZIndex = 6, Parent = Badge })
        iconScale = Create("UIScale", { Scale = 1, Parent = iconImage })
    else
        iconImage = CreateLucideIcon(Badge, iconCfg.Lucide or "circle", 14, Theme.TextSecondary, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 6)
        if iconImage then
            iconScale = Create("UIScale", { Scale = 1, Parent = iconImage })
        else
            iconScale = DrawOrganicTabIcon(Badge, tabName)
        end
    end
    return Badge, BStroke, iconScale, iconImage
end

function RenxShadow:CreateTab(tabName, subtitle, orderIdx, isHome)
    local NavBtn = Create("TextButton", { Name = tabName .. "TabBtn", Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Theme.ObsidianCard, BackgroundTransparency = 0.6, AutoButtonColor = false, Text = "", LayoutOrder = orderIdx, ZIndex = 4, Parent = NavContainer })
    AddCorner(NavBtn, 11)
    local NavStroke = AddStroke(NavBtn, Theme.BorderSubtle, 1, 0.55)
    local Badge, BadgeStroke, IconScale, IconImage = BuildTabBadge(NavBtn, tabName)

    local ActiveGlow = Create("Frame", { Name = "ActiveGlow", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Theme.RoyalAmethyst, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4, Parent = NavBtn })
    AddCorner(ActiveGlow, 11)
    Create("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Theme.PurpleAccent), ColorSequenceKeypoint.new(1, Theme.RoyalAmethyst) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 0.88) }), Rotation = 0, Parent = ActiveGlow })

    local ActivePill = Create("Frame", { Name = "ActivePill", Size = UDim2.new(0, 3, 0, 0), Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Theme.PurpleAccent, BorderSizePixel = 0, ZIndex = 7, Parent = NavBtn })
    AddCorner(ActivePill, 2)
    Create("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Theme.PureWhite), ColorSequenceKeypoint.new(0.5, Theme.PurpleAccent), ColorSequenceKeypoint.new(1, Theme.AmethystGlow) }), Rotation = 90, Parent = ActivePill })

    local NavLabel = Create("TextLabel", { Name = "NavLabel", Size = UDim2.new(1, -46, 1, 0), Position = UDim2.new(0, 36, 0, 0), BackgroundTransparency = 1, Text = tabName, Font = Enum.Font.GothamBold, TextSize = 11.5, TextColor3 = Theme.TextSecondary, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, Parent = NavBtn })

    local PageHolder = Create("Frame", { Name = tabName .. "Page", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 3, Parent = PagesStage })

    local LeftScroll, RightScroll
    if not isHome then
        -- Satu kolom penuh: setiap fitur mendapat satu baris panjang.
        LeftScroll = Create("ScrollingFrame", { Name = "FeatureScrollColumn", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.AmethystGlow, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Active = true, ZIndex = 4, Parent = PageHolder }, { Create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }), Create("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 5) }) })
        RightScroll = nil
    end

    local tabObj = { Name = tabName, Subtitle = subtitle, Button = NavBtn, Label = NavLabel, Pill = ActivePill, ActiveGlow = ActiveGlow, Stroke = NavStroke, Badge = Badge, BadgeStroke = BadgeStroke, IconScale = IconScale, IconImage = IconImage, Page = PageHolder, Left = LeftScroll, Right = RightScroll, Active = false }
    self.Tabs[tabName] = tabObj

    NavBtn.MouseEnter:Connect(function()
        if not tabObj.Active then
            TweenService:Create(NavBtn, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.3 }):Play()
            TweenService:Create(NavLabel, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, 38, 0, 0), TextColor3 = Theme.PureWhite }):Play()
            TweenService:Create(NavStroke, TweenInfo.new(0.18), { Color = Theme.PurpleMuted, Transparency = 0.3 }):Play()
            if IconScale then TweenService:Create(IconScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.12 }):Play() end
            if IconImage then TweenService:Create(IconImage, TweenInfo.new(0.18), { ImageColor3 = Theme.PurpleAccent }):Play() end
        end
    end)

    NavBtn.MouseLeave:Connect(function()
        if not tabObj.Active then
            TweenService:Create(NavBtn, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.6 }):Play()
            TweenService:Create(NavLabel, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, 36, 0, 0), TextColor3 = Theme.TextSecondary }):Play()
            TweenService:Create(NavStroke, TweenInfo.new(0.2), { Color = Theme.BorderSubtle, Transparency = 0.55 }):Play()
            if IconScale then TweenService:Create(IconScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Scale = 1.0 }):Play() end
            if IconImage then TweenService:Create(IconImage, TweenInfo.new(0.2), { ImageColor3 = Theme.TextSecondary }):Play() end
        end
    end)

    NavBtn.MouseButton1Click:Connect(function()
        if tabObj.Active then return end
        for _, t in pairs(self.Tabs) do
            t.Active = false; t.Page.Visible = false
            TweenService:Create(t.Button, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.6 }):Play()
            TweenService:Create(t.Label, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, 36, 0, 0), TextColor3 = Theme.TextSecondary }):Play()
            TweenService:Create(t.Stroke, TweenInfo.new(0.22, Enum.EasingStyle.Quint), { Color = Theme.BorderSubtle, Transparency = 0.55 }):Play()
            if t.Pill then TweenService:Create(t.Pill, TweenInfo.new(0.2, Enum.EasingStyle.Quint), { Size = UDim2.new(0, 3, 0, 0) }):Play() end
            if t.ActiveGlow then TweenService:Create(t.ActiveGlow, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play() end
            if t.BadgeStroke then TweenService:Create(t.BadgeStroke, TweenInfo.new(0.22), { Color = Theme.BorderSubtle, Transparency = 0.45 }):Play() end
            if t.Badge then TweenService:Create(t.Badge, TweenInfo.new(0.22), { BackgroundColor3 = Theme.ObsidianVoid, BackgroundTransparency = 0.25 }):Play() end
            if t.IconScale then TweenService:Create(t.IconScale, TweenInfo.new(0.2), { Scale = 1.0 }):Play() end
            if t.IconImage then TweenService:Create(t.IconImage, TweenInfo.new(0.2), { ImageColor3 = Theme.TextSecondary }):Play() end
        end
        tabObj.Active = true
        PageHolder.Position = UDim2.new(0, 12, 0, 0); PageHolder.Visible = true
        TweenService:Create(PageHolder, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, 0, 0, 0) }):Play()
        TweenService:Create(ActiveGlow, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0 }):Play()
        TweenService:Create(NavBtn, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.05 }):Play()
        TweenService:Create(NavLabel, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0, 38, 0, 0), TextColor3 = Theme.PureWhite }):Play()
        TweenService:Create(NavStroke, TweenInfo.new(0.26, Enum.EasingStyle.Quint), { Color = Theme.PurpleAccent, Transparency = 0.1 }):Play()
        TweenService:Create(ActivePill, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 3, 0, 20) }):Play()
        TweenService:Create(Badge, TweenInfo.new(0.26), { BackgroundColor3 = Theme.RoyalAmethyst, BackgroundTransparency = 0 }):Play()
        TweenService:Create(BadgeStroke, TweenInfo.new(0.26), { Color = Theme.PurpleAccent, Transparency = 0.1 }):Play()
        if IconScale then TweenService:Create(IconScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play() end
        if IconImage then TweenService:Create(IconImage, TweenInfo.new(0.24), { ImageColor3 = Theme.PureWhite }):Play() end
        HeaderTitle.Text = tabName; HeaderDesc.Text = subtitle
    end)

    return tabObj
end

-- ============================================================================
-- 8. Wofly-style toggle row engine
-- ============================================================================
function RenxShadow:AddFeature(options)
    options = options or {}
    local tabObj = self.Tabs[options.Tab]
    if not tabObj or not tabObj.Left then return end
    local column = tabObj.Left
    local flagKey = options.Flag or options.Title or ("Feature_" .. tostring(#self.FeatureRegistry + 1))
    local enabled = options.Default == true
    local locked = options.Locked == true
    local selectCfg = options.Select
    local sliderCfg = options.Slider or (options.Sliders and options.Sliders[1])
    local mode = locked and "locked" or (selectCfg and "select" or (sliderCfg and "slider" or "toggle"))
    self.Flags[flagKey] = enabled
    self.Values = self.Values or {}
    self.Sliders = self.Sliders or {}

    local cardH = mode == "slider" and 82 or 58
    local Card = Create("Frame", {
        Name = tostring(options.Title or flagKey), Size = UDim2.new(1, 0, 0, cardH),
        BackgroundColor3 = Theme.ObsidianPanel, BackgroundTransparency = 0.24,
        BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 5, Parent = column,
    })
    AddCorner(Card, 12)
    Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 62, 94)),
            ColorSequenceKeypoint.new(0.48, Theme.ObsidianCard),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(19, 29, 48)),
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.22),
            NumberSequenceKeypoint.new(0.48, 0.08),
            NumberSequenceKeypoint.new(1, 0.24),
        }),
        Rotation = 18,
        Parent = Card,
    })
    local CardStroke = AddStroke(Card, Theme.PurpleMuted, 1.1, 0.28)
    local rightW = mode == "select" and 132 or (mode == "locked" and 86 or 78)
    local TitleLabel = Create("TextLabel", {
        Size = UDim2.new(1, -(rightW + 34), 0, 19), Position = UDim2.new(0, 16, 0, 8),
        BackgroundTransparency = 1, Text = tostring(options.Title or "Feature"),
        Font = Enum.Font.GothamSemibold, TextSize = isMobile and 12 or 11,
        TextColor3 = Color3.fromRGB(245, 245, 250), TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, Parent = Card,
    })
    local DescLabel = Create("TextLabel", {
        Size = UDim2.new(1, -(rightW + 34), 0, 18), Position = UDim2.new(0, 16, 0, 30),
        BackgroundTransparency = 1, Text = tostring(options.Desc or ""), Font = Enum.Font.Gotham,
        TextSize = isMobile and 10 or 9.5, TextColor3 = Color3.fromRGB(164, 166, 180),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6, Parent = Card,
    })

    local Track, Knob
    local function fire(value)
        if type(options.Callback) == "function" then task.spawn(options.Callback, value) end
    end
    if mode == "locked" then
        local Badge = Create("TextButton", {
            Name = "LockedBadge", Size = UDim2.new(0, 78, 0, 28),
            Position = UDim2.new(1, -94, 0.5, -14), BackgroundColor3 = Theme.ObsidianVoid,
            BackgroundTransparency = 0.16,
            Text = tostring(options.LockedText or "Locked"), Font = Enum.Font.GothamBold, TextSize = 10,
            TextColor3 = Color3.fromRGB(178, 180, 193), AutoButtonColor = false, ZIndex = 7, Parent = Card,
        })
        AddCorner(Badge, 14); AddStroke(Badge, Theme.PurpleMuted, 1, 0.16)
        Badge.MouseButton1Click:Connect(function() RenxShadow:Notify(options.Title or "Feature", options.LockedDesc or "This feature is locked.", 2) end)
    elseif mode == "select" then
        local values = selectCfg.Options or selectCfg.Values or {}
        local selected = selectCfg.Default or values[1]
        local selectKey = selectCfg.Key or (flagKey .. "_Select")
        self.Values[selectKey] = selected
        local SelectButton = Create("TextButton", {
            Name = "SelectButton", Size = UDim2.new(0, 122, 0, 28), Position = UDim2.new(1, -138, 0.5, -14),
            BackgroundColor3 = Theme.ObsidianVoid, BackgroundTransparency = 0.12, Text = tostring(selected) .. "  v",
            Font = Enum.Font.GothamSemibold, TextSize = 9, TextColor3 = Color3.fromRGB(239, 240, 247),
            TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false, ZIndex = 7, Parent = Card,
        })
        AddCorner(SelectButton, 8); AddStroke(SelectButton, Theme.PurpleMuted, 1, 0.16)
        SelectButton.MouseButton1Click:Connect(function()
            if #values == 0 then return end
            local idx = 1
            for i, value in ipairs(values) do if value == selected then idx = i break end end
            selected = values[(idx % #values) + 1]
            self.Values[selectKey] = selected
            SelectButton.Text = tostring(selected) .. "  v"
            if selectCfg.Callback then task.spawn(selectCfg.Callback, selected) end
        end)
    elseif mode == "slider" then
        local minV, maxV = tonumber(sliderCfg.Min) or 0, tonumber(sliderCfg.Max) or 100
        local stepV = tonumber(sliderCfg.Step or sliderCfg.Rounding) or 1
        local value = tonumber(sliderCfg.Default) or minV
        local sliderKey = sliderCfg.Key or (flagKey .. "_Value")
        self.Sliders[sliderKey] = { Value = value, Min = minV, Max = maxV }
        local ValueLabel = Create("TextLabel", {
            Size = UDim2.new(0, 62, 0, 18), Position = UDim2.new(1, -78, 0, 10), BackgroundTransparency = 1,
            Text = tostring(value), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Color3.fromRGB(239, 240, 247),
            TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7, Parent = Card,
        })
        local Bar = Create("TextButton", {
            Name = "SliderBar", Size = UDim2.new(1, -32, 0, 8), Position = UDim2.new(0, 16, 0, 57),
            BackgroundColor3 = Theme.ObsidianVoid, BackgroundTransparency = 0.1,
            Text = "", AutoButtonColor = false, ZIndex = 7, Parent = Card,
        })
        AddCorner(Bar, 4)
        local Fill = Create("Frame", { Size = UDim2.new(math.clamp((value - minV) / math.max(maxV - minV, 0.001), 0, 1), 0, 1, 0), BackgroundColor3 = Theme.PurpleAccent, BackgroundTransparency = 0.08, BorderSizePixel = 0, ZIndex = 8, Parent = Bar })
        AddCorner(Fill, 4)
        local dragging = false
        local function setSliderFromX(x)
            local ratio = math.clamp((x - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)
            value = math.clamp(math.floor(((minV + (maxV - minV) * ratio) / stepV) + 0.5) * stepV, minV, maxV)
            self.Sliders[sliderKey].Value = value; ValueLabel.Text = tostring(value)
            Fill.Size = UDim2.new((value - minV) / math.max(maxV - minV, 0.001), 0, 1, 0)
            if sliderCfg.OnChanged then task.spawn(sliderCfg.OnChanged, value) end
        end
        Bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; setSliderFromX(input.Position.X) end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then setSliderFromX(input.Position.X) end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end)
    else
        local trackW, trackH = 54, 28
        Track = Create("TextButton", {
            Name = "WoflyToggle", Size = UDim2.new(0, trackW, 0, trackH),
            Position = UDim2.new(1, -(trackW + 16), 0.5, -(trackH * 0.5)),
            BackgroundColor3 = enabled and Theme.RoyalAmethyst or Theme.ObsidianVoid,
            BackgroundTransparency = enabled and 0.08 or 0.16,
            BorderSizePixel = 0, AutoButtonColor = false, Text = "", ZIndex = 7, Parent = Card,
        })
        AddCorner(Track, 14); AddStroke(Track, enabled and Theme.PurpleAccent or Theme.PurpleMuted, 1, 0.16)
        local knobSz, knobPad = 20, 4
        Knob = Create("Frame", { Name = "Knob", Size = UDim2.new(0, knobSz, 0, knobSz), Position = enabled and UDim2.new(1, -(knobSz + knobPad), 0.5, -10) or UDim2.new(0, knobPad, 0.5, -10), BackgroundColor3 = Color3.fromRGB(232, 233, 241), BorderSizePixel = 0, ZIndex = 8, Parent = Track })
        AddCorner(Knob, 10)
        Track.MouseButton1Click:Connect(function()
            enabled = not enabled; self.Flags[flagKey] = enabled
            TweenService:Create(Track, TweenInfo.new(0.16), { BackgroundColor3 = enabled and Theme.RoyalAmethyst or Theme.ObsidianVoid, BackgroundTransparency = enabled and 0.08 or 0.16 }):Play()
            TweenService:Create(Knob, TweenInfo.new(0.16), { Position = enabled and UDim2.new(1, -(knobSz + knobPad), 0.5, -10) or UDim2.new(0, knobPad, 0.5, -10) }):Play()
            fire(enabled)
        end)
    end

    table.insert(self.FeatureRegistry, { FlagKey = flagKey, RawDesc = options.Desc or "", Card = Card, DescLabel = DescLabel, Track = Track, Knob = Knob, CardStroke = CardStroke, Callback = options.Callback })
    table.insert(self.SearchRegistry, { Title = string.lower(tostring(options.Title or "")), Desc = string.lower(tostring(options.Desc or "")), Card = Card })
    return Card
end

function RenxShadow:AddStatusCard(options)
    options = options or {}
    local tabObj = self.Tabs[options.Tab or "Main"]
    if not tabObj or not tabObj.Left then return end
    local Card = Create("Frame", { Name = options.Title or "Status", Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Theme.ObsidianPanel, BackgroundTransparency = 0.20, BorderSizePixel = 0, ZIndex = 5, Parent = tabObj.Left })
    AddCorner(Card, 12)
    Create("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 62, 94)), ColorSequenceKeypoint.new(0.5, Theme.ObsidianCard), ColorSequenceKeypoint.new(1, Color3.fromRGB(19, 29, 48)) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.20), NumberSequenceKeypoint.new(0.5, 0.06), NumberSequenceKeypoint.new(1, 0.22) }), Rotation = 18, Parent = Card })
    AddStroke(Card, Theme.PurpleMuted, 1.1, 0.24)
    Create("TextLabel", { Size = UDim2.new(1, -112, 0, 23), Position = UDim2.new(0, 16, 0, 9), BackgroundTransparency = 1, Text = tostring(options.Title or "System Status"), Font = Enum.Font.GothamSemibold, TextSize = isMobile and 14 or 13, TextColor3 = Color3.fromRGB(245, 245, 250), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = Card })
    Create("TextLabel", { Size = UDim2.new(1, -32, 0, 20), Position = UDim2.new(0, 16, 0, 37), BackgroundTransparency = 1, Text = tostring(options.Desc or options.Status or "Ready"), Font = Enum.Font.Gotham, TextSize = isMobile and 11.5 or 10.5, TextColor3 = Color3.fromRGB(181, 192, 210), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, Parent = Card })
    Create("TextLabel", { Size = UDim2.new(0, 82, 0, 22), Position = UDim2.new(1, -98, 0, 10), BackgroundTransparency = 1, Text = tostring(options.Status or "READY"), Font = Enum.Font.GothamBold, TextSize = isMobile and 10.5 or 10, TextColor3 = Theme.PurpleAccent, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6, Parent = Card })
    return Card
end

SearchBar:GetPropertyChangedSignal("Text"):Connect(function()
    local q = string.lower(SearchBar.Text)
    for _, item in ipairs(RenxShadow.SearchRegistry) do
        item.Card.Visible = (q == "" or string.find(item.Title, q, 1, true) ~= nil or string.find(item.Desc, q, 1, true) ~= nil)
    end
end)

-- ============================================================================
-- 9. INITIALIZE GUI TABS
-- ============================================================================
local HomeTab       = RenxShadow:CreateTab("Dashboard", "Overview, status, and release information", 1, true)
local ElementsTab   = RenxShadow:CreateTab("Elements",  "Reusable UI component examples",             2, false)
local SurvivorTab   = RenxShadow:CreateTab("Main",      "Feature toggles",                           3, false)
local VisualsTab    = RenxShadow:CreateTab("Visuals",   "Visual features",                            4, false)
local KillerTab     = RenxShadow:CreateTab("Combat",    "Combat and action features",                 5, false)
local MiscTab       = RenxShadow:CreateTab("Misc",      "Utilities and automation",                   6, false)
local ConfigTab     = RenxShadow:CreateTab("Config",    "UI scaling and session settings",            7, false)
local ConfigUITab   = RenxShadow:CreateTab("Config & UI", "Theme, layout, and interface settings",   8, false)

-- ============================================================================
-- 10. HOME TAB
-- ============================================================================
Create("ImageLabel", { Name = "HomeFullBgLogo", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 1, Image = RENX_ASSETS.bg_id, ImageTransparency = RENX_ASSETS.bg_transparency, ScaleType = Enum.ScaleType.Crop, ZIndex = 3, Parent = HomeTab.Page })

local HeroBanner = Create("Frame", { Size = UDim2.new(1, 0, 0, 132), Position = UDim2.new(0, 0, 0, 2), BackgroundColor3 = Theme.ObsidianCard, BackgroundTransparency = 0.22, ClipsDescendants = true, ZIndex = 4, Parent = HomeTab.Page })
AddCorner(HeroBanner, 12)
local HeroStroke = AddStroke(HeroBanner, Theme.AmethystGlow, 1.2, 0.25)
AddShimmerBeam(HeroStroke, Theme.RoyalAmethyst, Theme.PureWhite, 1.5)
AddStaticDiagonalAccents(HeroBanner, 5)

local HeroLogoBox = Create("Frame", { Size = UDim2.new(0, 86, 0, 86), Position = UDim2.new(0, 18, 0.5, -43), BackgroundColor3 = Theme.ObsidianVoid, ZIndex = 5, Parent = HeroBanner })
AddCorner(HeroLogoBox, 12)
local HeroLogoStroke = AddStroke(HeroLogoBox, Theme.PurpleAccent, 1.2, 0.25)
AddShimmerBeam(HeroLogoStroke, Theme.RoyalAmethyst, Theme.PureWhite, 1.8)
Create("ImageLabel", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.new(0, 3, 0, 3), BackgroundTransparency = 1, Image = RENX_ASSETS.logo_id, ScaleType = Enum.ScaleType.Fit, ZIndex = 6, Parent = HeroLogoBox })

Create("TextLabel", { Size = UDim2.new(1, -126, 0, 22), Position = UDim2.new(0, 120, 0, 18), BackgroundTransparency = 1, Text = "REN X SHADOW", Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = Theme.PureWhite, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = HeroBanner })
Create("TextLabel", { Size = UDim2.new(1, -126, 0, 42), Position = UDim2.new(0, 120, 0, 46), BackgroundTransparency = 1, Text = "REUSABLE GUI TEMPLATE — FAST, CLEAN, AND BUILT FOR MOBILE.", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Theme.TextSecondary, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = HeroBanner })
Create("TextLabel", { Size = UDim2.new(1, -126, 0, 16), Position = UDim2.new(0, 120, 0, 106), BackgroundTransparency = 1, Text = "● GUI STATUS: ONLINE   |   READY FOR YOUR FEATURES", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.OnlineGreen, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Parent = HeroBanner })

local SocialGrid = Create("Frame", { Size = UDim2.new(1, 0, 0, 90), Position = UDim2.new(0, 0, 0, 144), BackgroundTransparency = 1, ZIndex = 4, Parent = HomeTab.Page }, { Create("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 82), CellPadding = UDim2.new(0, 10, 0, 10) }) })

local function AddHomeSocialCard(cleanTitle, descText, copyLink)
    local Box = Create("Frame", { BackgroundColor3 = Theme.ObsidianCard, BackgroundTransparency = 0.08, ClipsDescendants = true, ZIndex = 5, Parent = SocialGrid })
    AddCorner(Box, 14); AddStroke(Box, Theme.AmethystGlow, 1.1, 0.48)
    local cardIconName = cleanTitle == "DISCORD" and "link" or "info"
    CreateLucideIcon(Box, cardIconName, 16, Theme.PurpleAccent, UDim2.new(0, 16, 0, 17), Vector2.new(0.5, 0.5), 7)
    Create("TextLabel", { Size = UDim2.new(1, -56, 0, 18), Position = UDim2.new(0, 38, 0, 9), BackgroundTransparency = 1, Text = cleanTitle, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.PureWhite, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = Box })
    local DescLbl = Create("TextLabel", { Size = UDim2.new(1, -56, 0, 14), Position = UDim2.new(0, 38, 0, 29), BackgroundTransparency = 1, Text = descText, Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = Theme.TextSecondary, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6, Parent = Box })
    local CopyBtn = Create("TextButton", { Size = UDim2.new(0, 94, 0, 22), Position = UDim2.new(0, 12, 1, -29), BackgroundColor3 = Theme.RoyalAmethyst, Text = "Copy Link", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.PureWhite, ZIndex = 6, Parent = Box })
    AddCorner(CopyBtn, 6); AddStroke(CopyBtn, Theme.PurpleMuted, 1, 0.35)
    CopyBtn.MouseButton1Click:Connect(function()
        if setclipboard then setclipboard(copyLink) end
        RenxShadow:Notify("Copied", copyLink, 2)
    end)
    return DescLbl, Box
end

AddHomeSocialCard("DISCORD",         "Support, updates & community",           "https://discord.gg/KJgyMMccpz")
local PlayerInfoDescLabel = AddHomeSocialCard("PLAYER INFO", "User: " .. LocalPlayer.Name .. " (" .. tostring(LocalPlayer.UserId) .. ")", LocalPlayer.Name)
RenxShadow.PlayerInfoDescLabel = PlayerInfoDescLabel


-- ============================================================================
-- RUNTIME SHELL
-- Tidak ada feature/gameplay demo di template. Fitur nyata didaftarkan oleh
-- script pemanggil melalui RenxShadow:AddFeature({...}); semua feature memakai
-- toggle glass yang sama di seluruh tab.
-- ============================================================================
-- ============================================================================
-- TEMPLATE API
-- Tambahkan fitur script lain dengan RenxShadow:AddFeature({...}).
-- Tidak ada gameplay logic di file ini.
-- ============================================================================
_G.RenxShadowGUI = RenxShadow
_G.RenxShadowAddFeature = function(options)
    return RenxShadow:AddFeature(options)
end

-- ============================================================================
-- ELEMENTS EXAMPLES
-- Semua contoh di bawah memakai renderer reusable yang sama dengan feature nyata.
-- Tab ini sengaja terpisah agar template bisa dipreview tanpa logic gameplay.
-- ============================================================================
RenxShadow:AddFeature({
    Tab = "Elements",
    Title = "Slide Toggle Example",
    Desc = "Switch on/off untuk feature boolean sederhana.",
    Flag = "TemplateSlideToggle",
    Default = false,
    Callback = function(enabled)
        RenxShadow:Notify("Slide Toggle", enabled and "Enabled" or "Disabled", 1.5)
    end,
})

RenxShadow:AddFeature({
    Tab = "Elements",
    Title = "Toggle Select Example",
    Desc = "Pilih mode dari beberapa opsi pada card yang sama.",
    Flag = "TemplateToggleSelect",
    Select = {
        Key = "TemplateToggleSelectValue",
        Default = "Normal",
        Options = { "Low", "Normal", "High" },
        Callback = function(value)
            RenxShadow:Notify("Toggle Select", "Mode: " .. tostring(value), 1.5)
        end,
    },
})

RenxShadow:AddFeature({
    Tab = "Elements",
    Title = "Locked Example",
    Desc = "State terkunci untuk feature premium atau permission-gated.",
    Flag = "TemplateLockedExample",
    Locked = true,
    LockedText = "Locked",
    LockedDesc = "Feature ini membutuhkan akses premium.",
})

RenxShadow:AddStatusCard({
    Tab = "Elements",
    Title = "System Status",
    Desc = "Card untuk ringkasan status, health, atau kesiapan modul.",
    Status = "100/100",
})

RenxShadow:AddStatusCard({
    Tab = "Elements",
    Title = "Feature Guide",
    Desc = "Gunakan title + desc untuk menjelaskan fungsi card atau state.",
    Status = "READY",
})

RenxShadow:AddFeature({
    Tab = "Elements",
    Title = "Example Slider",
    Desc = "Slider untuk nilai kontinu seperti volume atau opacity.",
    Flag = "TemplateExampleSlider",
    Slider = { Key = "TemplateSliderValue", Label = "Value", Min = 0, Max = 100, Step = 1, Default = 50 },
})

-- Feature runtime tambahan didaftarkan oleh script pemanggil setelah API siap.

-- Elements dibuka saat template selesai dijalankan agar semua contoh komponen
-- langsung terlihat saat template dipreview.
for _, tab in pairs(RenxShadow.Tabs) do
    tab.Active = false
    tab.Page.Visible = false
end
ElementsTab.Active = true
ElementsTab.Page.Visible = true
ElementsTab.Button.BackgroundTransparency = 0.08
_G.RenxShadowGUIReady = true
