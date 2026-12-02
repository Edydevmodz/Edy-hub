--[[
    EDY HUB  |  BROOKHAVEN  |  v2.0
    Desenvolvedor : Edy Dev
    Dono          : mexicano201932 (admin permanente)
    Discord       : https://discord.gg/jmYB6n3srH
]]

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UIS               = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local SoundService      = game:GetService("SoundService")
local StarterGui        = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService   = game:GetService("TeleportService")

local LP = Players.LocalPlayer

--==================================================================
--  CONFIG  >>> EDITE SOMENTE A LINHA GITHUB_USER <<<
--==================================================================
local CONFIG = {
    DEV     = "Edy Dev",
    VERSION = "2.0",
    DISCORD = "https://discord.gg/jmYB6n3srH",

    GITHUB_USER = "SEU_USER",
    REPO        = "edy-hub",
    BRANCH      = "main",
    FILE_HUB    = "edyhub.lua",
    FILE_ADMINS = "admins.json",

    OWNERS     = { ["mexicano201932"] = true },
    LOCAL_FILE = "edyhub_admins.json",
    PREFIX     = "/ranking",
    TOGGLE_KEY = Enum.KeyCode.RightShift,
}

local RAW_BASE = ("https://raw.githubusercontent.com/%s/%s/%s/"):format(
    CONFIG.GITHUB_USER, CONFIG.REPO, CONFIG.BRANCH)
CONFIG.ADMIN_URL = RAW_BASE .. CONFIG.FILE_ADMINS
CONFIG.LOADER = ('loadstring(game:HttpGet("%s%s?v=%s"))()'):format(
    RAW_BASE, CONFIG.FILE_HUB, CONFIG.VERSION:gsub("%.", ""))

--==================================================================
--  UTIL
--==================================================================
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function notify(title, text, dur)
    local ok = pcall(function()
        StarterGui:SetCore("SendNotification", {Title = title, Text = text, Duration = dur or 5})
    end)
    if not ok then print(("[Edy Hub] %s | %s"):format(tostring(title), tostring(text))) end
end

local function copy(text)
    local done = false
    if setclipboard then done = pcall(setclipboard, text)
    elseif toclipboard then done = pcall(toclipboard, text) end
    notify(done and "Copiado" or "Erro", done and tostring(text) or "Executor sem setclipboard", 4)
end

local function fmtTime(sec)
    if sec <= 0 then return "expirado" end
    local d = math.floor(sec / 86400)
    local h = math.floor((sec % 86400) / 3600)
    local m = math.floor((sec % 3600) / 60)
    return ("%dd %dh %dm"):format(d, h, m)
end

local function httpGet(url)
    local ok, res = pcall(function() return game:HttpGet(url, true) end)
    if ok and type(res) == "string" then return res end
    return nil
end

--==================================================================
--  SISTEMA DE ADMIN
--==================================================================
local Admins  = {}
local AdminUI = {list = nil}

local function isOwner(name)
    return name ~= nil and CONFIG.OWNERS[name:lower()] == true
end

local function isAdmin(name)
    if not name then return false end
    local k = name:lower()
    if isOwner(k) then return true end
    local e = Admins[k]
    return e ~= nil and (e.permanent == true or (e.expires or 0) > os.time())
end

local function saveLocal()
    if not writefile then return end
    pcall(writefile, CONFIG.LOCAL_FILE, HttpService:JSONEncode(Admins))
end

local function loadLocal()
    if not (isfile and isfile(CONFIG.LOCAL_FILE)) then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CONFIG.LOCAL_FILE)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do Admins[k] = v end
    end
end

local function loadRemote()
    local raw = httpGet(CONFIG.ADMIN_URL)
    if not raw then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok or type(data) ~= "table" then return end
    local now = os.time()
    for nick, info in pairs(data) do
        if type(info) == "table" then
            local key = tostring(nick):lower()
            if info.permanent then
                Admins[key] = {display = info.display or nick, permanent = true}
            else
                local m = tonumber(info.meses or info.months or 0) or 0
                local d = tonumber(info.dias  or info.days   or 0) or 0
                local h = tonumber(info.horas or info.hours  or 0) or 0
                local secs = m * 30 * 86400 + d * 86400 + h * 3600
                if info.expira_em then
                    Admins[key] = {display = info.display or nick, expires = tonumber(info.expira_em)}
                elseif secs > 0 then
                    Admins[key] = {display = info.display or nick, expires = now + secs}
                else
                    Admins[key] = {display = info.display or nick, permanent = true}
                end
            end
        end
    end
end

local function refreshAdminUI()
    if not AdminUI.list or not AdminUI.list.Parent then return end
    for _, c in ipairs(AdminUI.list:GetChildren()) do
        if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
    end
    for k in pairs(CONFIG.OWNERS) do
        local row = new("TextLabel", {
            Size = UDim2.new(1,0,0,24), BackgroundColor3 = Color3.fromRGB(52,42,84),
            Text = "  "..k.."  — DONO · permanente", TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Color3.fromRGB(195,175,255),
            BorderSizePixel = 0, Parent = AdminUI.list,
        })
        new("UICorner", {CornerRadius = UDim.new(0,6)}, row)
    end
    for k, e in pairs(Admins) do
        local rest = e.permanent and "permanente" or fmtTime((e.expires or 0) - os.time())
        local row = new("Frame", {
            Size = UDim2.new(1,0,0,24), BackgroundColor3 = Color3.fromRGB(34,34,45),
            BorderSizePixel = 0, Parent = AdminUI.list,
        })
        new("UICorner", {CornerRadius = UDim.new(0,6)}, row)
        new("TextLabel", {
            Size = UDim2.new(1,-30,1,0), BackgroundTransparency = 1,
            Text = ("  %s  — %s"):format(e.display or k, rest),
            TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium,
            TextSize = 12, TextColor3 = Color3.fromRGB(232,232,242), Parent = row,
        })
        local rm = new("TextButton", {
            Size = UDim2.new(0,24,1,0), Position = UDim2.new(1,-26,0,0), BackgroundTransparency = 1,
            Text = "×", TextColor3 = Color3.fromRGB(255,90,100), Font = Enum.Font.GothamBold,
            TextSize = 15, Parent = row,
        })
        rm.MouseButton1Click:Connect(function()
            Admins[k] = nil
            saveLocal(); refreshAdminUI()
            notify("Admin removido", tostring(e.display or k), 3)
        end)
    end
end

local function addAdmin(nick, meses, dias, horas)
    local secs = (meses or 0) * 30 * 86400 + (dias or 0) * 86400 + (horas or 0) * 3600
    local entry = (secs <= 0)
        and {display = nick, permanent = true}
        or  {display = nick, expires = os.time() + secs}
    Admins[nick:lower()] = entry
    saveLocal(); refreshAdminUI()
    return secs
end

local function handleCommand(text, speaker)
    if type(text) ~= "string" then return end
    local args = text:match("^"..CONFIG.PREFIX.."%s+(.+)$")
    if not args then return end
    if not isAdmin(speaker or LP.Name) then
        notify("Sem permissão", "Só admin usa "..CONFIG.PREFIX, 4); return
    end
    local nick, m, d, h = args:match("^(%S+)%s+(%d+)/(%d+)/(%d+)%s*$")
    if not nick then
        notify("Formato", CONFIG.PREFIX.." nick 00/00/00 (mês/dia/hora)", 6); return
    end
    local secs = addAdmin(nick, tonumber(m), tonumber(d), tonumber(h))
    notify("Admin concedido", nick.." → "..(secs > 0 and fmtTime(secs) or "permanente"), 6)
end
--==================================================================
--  TEMA
--==================================================================
local C = {
    bg      = Color3.fromRGB(16,16,22),
    bg2     = Color3.fromRGB(25,25,33),
    bg3     = Color3.fromRGB(34,34,45),
    accent  = Color3.fromRGB(138,92,255),
    accent2 = Color3.fromRGB(90,200,255),
    text    = Color3.fromRGB(240,240,248),
    sub     = Color3.fromRGB(158,158,175),
    good    = Color3.fromRGB(70,210,130),
}

--==================================================================
--  GUI
--==================================================================
local guiParent = (gethui and gethui()) or LP:WaitForChild("PlayerGui")
local screen = new("ScreenGui", {
    Name = "EdyHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
}, guiParent)

local main = new("Frame", {
    Name = "Main", Size = UDim2.fromOffset(580, 410),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = C.bg, BorderSizePixel = 0, Parent = screen,
})
new("UICorner", {CornerRadius = UDim.new(0,12)}, main)
new("UIStroke", {Color = C.accent, Transparency = 0.55, Thickness = 1.5}, main)

local uiScale = new("UIScale", {Parent = main})
local function fitUI()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    uiScale.Scale = math.clamp(math.min(vp.X / 620, vp.Y / 460), 0.5, 1)
end
fitUI()
pcall(function()
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitUI)
end)

local header = new("Frame", {
    Size = UDim2.new(1,0,0,58), BackgroundColor3 = C.bg2,
    BorderSizePixel = 0, Parent = main,
})
new("UICorner", {CornerRadius = UDim.new(0,12)}, header)
new("Frame", {Size = UDim2.new(1,0,0,14), Position = UDim2.new(0,0,1,-14),
    BackgroundColor3 = C.bg2, BorderSizePixel = 0}, header)

new("TextLabel", {
    Size = UDim2.new(0,240,0,18), Position = UDim2.new(0,14,0,8), BackgroundTransparency = 1,
    Text = "EDY HUB  ·  v"..CONFIG.VERSION, Font = Enum.Font.GothamBold, TextSize = 16,
    TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = header,
})
new("TextLabel", {
    Size = UDim2.new(0,240,0,14), Position = UDim2.new(0,14,0,28), BackgroundTransparency = 1,
    Text = "dev: "..CONFIG.DEV.."   ·   dono: mexicano201932",
    Font = Enum.Font.GothamMedium, TextSize = 10,
    TextColor3 = C.accent2, TextXAlignment = Enum.TextXAlignment.Left, Parent = header,
})

local discordBtn = new("TextButton", {
    Size = UDim2.new(0,232,0,26), Position = UDim2.new(1,-246,0,16),
    BackgroundColor3 = C.bg3, Text = "", AutoButtonColor = false,
    BorderSizePixel = 0, Parent = header,
})
new("UICorner", {CornerRadius = UDim.new(0,8)}, discordBtn)
new("TextLabel", {
    Size = UDim2.new(1,-52,1,0), Position = UDim2.new(0,10,0,0), BackgroundTransparency = 1,
    Text = "Discord  discord.gg/jmYB6n3srH", Font = Enum.Font.GothamMedium,
    TextSize = 11, TextColor3 = C.sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = discordBtn,
})
local copyBtn = new("TextButton", {
    Size = UDim2.new(0,40,0,20), Position = UDim2.new(1,-46,0,3),
    BackgroundColor3 = C.accent, Text = "copiar", Font = Enum.Font.GothamBold,
    TextSize = 10, TextColor3 = C.text, BorderSizePixel = 0, Parent = discordBtn,
})
new("UICorner", {CornerRadius = UDim.new(0,6)}, copyBtn)
copyBtn.MouseButton1Click:Connect(function() copy(CONFIG.DISCORD) end)

local hidBtn = new("TextButton", {
    Size = UDim2.new(0,20,0,20), Position = UDim2.new(1,-26,0,-10),
    BackgroundColor3 = C.accent, Text = "–", Font = Enum.Font.GothamBold,
    TextSize = 15, TextColor3 = C.text, BorderSizePixel = 0, Parent = main,
})
new("UICorner", {CornerRadius = UDim.new(1,0)}, hidBtn)
hidBtn.MouseButton1Click:Connect(function() main.Visible = false end)

local dragging, dragStart, startPos = false, nil, nil
main.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dragStart = i.Position; startPos = main.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local sidebar = new("Frame", {
    Size = UDim2.new(0,130,1,-70), Position = UDim2.new(0,8,0,66),
    BackgroundTransparency = 1, Parent = main,
})
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sidebar})

local content = new("Frame", {
    Size = UDim2.new(1,-146,1,-76), Position = UDim2.new(0,138,0,66),
    BackgroundTransparency = 1, Parent = main,
})

local tabs, activeTab = {}, nil

local function activate(name)
    for n, t in pairs(tabs) do t.Visible = (n == name) end
    for _, c in ipairs(sidebar:GetChildren()) do
        if c:IsA("TextButton") then
            local lbl = (c.Text:gsub("^%s+", ""))
            local on = (lbl == name)
            c.BackgroundColor3 = on and C.accent or C.bg2
            c.TextColor3 = on and C.text or C.sub
        end
    end
    activeTab = name
end

local function makeTab(name, order)
    local btn = new("TextButton", {
        Size = UDim2.new(1,0,0,32), BackgroundColor3 = C.bg2, Text = "  "..name,
        Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.sub,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
        BorderSizePixel = 0, LayoutOrder = order, Parent = sidebar,
    })
    new("UICorner", {CornerRadius = UDim.new(0,8)}, btn)

    local page = new("ScrollingFrame", {
        Size = UDim2.new(1,0,1,0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, CanvasSize = UDim2.new(0,0,0,0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = content,
    })
    new("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page})
    new("UIPadding", {PaddingRight = UDim.new(0,6), PaddingBottom = UDim.new(0,10)}, page)

    tabs[name] = page
    btn.MouseButton1Click:Connect(function() activate(name) end)
    return btn, page
end

--==================================================================
--  WIDGETS
--==================================================================
local function widgetLabel(parent, text, order, color)
    return new("TextLabel", {
        Size = UDim2.new(1,0,0,16), BackgroundTransparency = 1, Text = text,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = color or C.sub,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order or 0, Parent = parent,
    })
end

local function widgetButton(parent, text, cb, order)
    local b = new("TextButton", {
        Size = UDim2.new(1,0,0,32), BackgroundColor3 = C.bg3, Text = text,
        Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = C.text,
        AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = order or 0, Parent = parent,
    })
    new("UICorner", {CornerRadius = UDim.new(0,8)}, b)
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = C.accent}):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = C.bg3}):Play()
    end)
    b.MouseButton1Click:Connect(function()
        local ok, err = pcall(cb)
        if not ok then notify("Erro", tostring(err), 6) end
    end)
    return b
end

local function widgetToggle(parent, text, default, cb, order)
    local on = default and true or false
    local row = new("Frame", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.bg3, BorderSizePixel = 0,
        LayoutOrder = order or 0, Parent = parent,
    })
    new("UICorner", {CornerRadius = UDim.new(0,8)}, row)
    new("TextLabel", {
        Size = UDim2.new(1,-56,1,0), Position = UDim2.new(0,10,0,0), BackgroundTransparency = 1,
        Text = text, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.text,
        TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
    })
    local sw = new("TextButton", {
        Size = UDim2.new(0,38,0,18), Position = UDim2.new(1,-46,0.5,-9),
        BackgroundColor3 = on and C.accent or Color3.fromRGB(60,60,72),
        Text = "", AutoButtonColor = false, BorderSizePixel = 0, Parent = row,
    })
    new("UICorner", {CornerRadius = UDim.new(1,0)}, sw)
    local knob = new("Frame", {
        Size = UDim2.new(0,14,0,14),
        Position = on and UDim2.new(1,-16,0,2) or UDim2.new(0,2,0,2),
        BackgroundColor3 = C.text, BorderSizePixel = 0, Parent = sw,
    })
    new("UICorner", {CornerRadius = UDim.new(1,0)}, knob)

    sw.MouseButton1Click:Connect(function()
        on = not on
        TweenService:Create(sw, TweenInfo.new(0.15), {
            BackgroundColor3 = on and C.accent or Color3.fromRGB(60,60,72)}):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = on and UDim2.new(1,-16,0,2) or UDim2.new(0,2,0,2)}):Play()
        local ok, err = pcall(cb, on)
        if not ok then notify("Erro", tostring(err), 6) end
    end)
end

local function widgetSlider(parent, text, min, max, default, cb, order)
    local holder = new("Frame", {
        Size = UDim2.new(1,0,0,42), BackgroundColor3 = C.bg3, BorderSizePixel = 0,
        LayoutOrder = order or 0, Parent = parent,
    })
    new("UICorner", {CornerRadius = UDim.new(0,8)}, holder)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1,-20,0,16), Position = UDim2.new(0,10,0,4), BackgroundTransparency = 1,
        Text = ("%s: %s"):format(text, tostring(default)), Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = holder,
    })
    local track = new("TextButton", {
        Size = UDim2.new(1,-20,0,19), Position = UDim2.new(0,10,0,21),
        BackgroundColor3 = Color3.fromRGB(58,58,70), Text = "", AutoButtonColor = false,
        BorderSizePixel = 0, Parent = holder,
    })
    local fill = new("Frame", {
        Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = C.accent, BorderSizePixel = 0, Parent = track,
    })

    local held = false
    local function setFromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local val = math.floor(min + (max - min) * rel + 0.5)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        lbl.Text = ("%s: %s"):format(text, tostring(val))
        pcall(cb, val)
    end
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            held = true; setFromX(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if held and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            held = false
        end
    end)
end

local function widgetTextBox(parent, placeholder, order, onEnter)
    local box = new("TextBox", {
        Size = UDim2.new(1,0,0,32), BackgroundColor3 = C.bg3, PlaceholderText = placeholder,
        Text = "", Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.text,
        PlaceholderColor3 = C.sub, ClearTextOnFocus = false, BorderSizePixel = 0,
        LayoutOrder = order or 0, Parent = parent,
    })
    new("UICorner", {CornerRadius = UDim.new(0,8)}, box)
    new("UIPadding", {PaddingLeft = UDim.new(0,8)}, box)
    box.FocusLost:Connect(function(enter)
        if enter then
            local ok, err = pcall(onEnter, box.Text, box)
            if not ok then notify("Erro", tostring(err), 6) end
        end
    end)
    return box
end
--==================================================================
--  FEATURES
--==================================================================
local st = {speed = 16, jump = 50, flySpeed = 60}

local function getChar()
    local c = LP.Character
    if not c then return nil, nil, nil end
    return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function applySpeed(v)
    st.speed = v
    local _, hum = getChar()
    if hum then hum.WalkSpeed = v end
end

local function applyJump(v)
    st.jump = v
    local _, hum = getChar()
    if hum then hum.JumpPower = v end
end

local flyBV, flyBG, flyConn = nil, nil, nil
local function stopFly()
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    if flyBV then flyBV:Destroy(); flyBV = nil end
    if flyBG then flyBG:Destroy(); flyBG = nil end
end
local function startFly()
    local _, _, hrp = getChar()
    if not hrp then notify("Voo", "Personagem não carregado", 3); return end
    stopFly()
    flyBV = new("BodyVelocity", {MaxForce = Vector3.new(1e4,1e4,1e4), Velocity = Vector3.zero}, hrp)
    flyBG = new("BodyGyro", {P = 9000, D = 500, MaxTorque = Vector3.new(1e4,1e4,1e4), CFrame = hrp.CFrame}, hrp)
    flyConn = RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        if not cam or not flyBV or not flyBG then return end
        local dir = Vector3.zero
        local cf = cam.CFrame
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0,1,0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0,1,0) end
        flyBV.Velocity = dir * st.flySpeed
        flyBG.CFrame = cf
    end)
end

local noclip = false
RunService.Stepped:Connect(function()
    if not noclip then return end
    local char = getChar()
    if not char then return end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then d.CanCollide = false end
    end
end)

local infJump = false
UIS.JumpRequest:Connect(function()
    if not infJump then return end
    local _, hum = getChar()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

local espOn, espList = false, {}
local function applyESP()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local hl = espList[p]
            if not hl or not hl.Parent then
                hl = new("Highlight", {
                    FillColor = Color3.fromHSV(math.random(), 0.85, 1),
                    FillTransparency = 0.55, OutlineColor = Color3.new(1,1,1),
                    Parent = p.Character,
                })
                espList[p] = hl
            end
            hl.Enabled = espOn
        end
    end
end
task.spawn(function()
    while task.wait(1) do
        if espOn then applyESP() end
    end
end)

local rainbowConn = nil
local function toggleRainbow(on)
    if rainbowConn then rainbowConn:Disconnect(); rainbowConn = nil end
    if not on then return end
    local hue = 0
    rainbowConn = RunService.Heartbeat:Connect(function(dt)
        hue = (hue + dt * 0.35) % 1
        local char = getChar()
        if not char then return end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then d.Color = Color3.fromHSV(hue, 0.8, 1) end
        end
    end)
end

local invisBl = nil
local function setInvisible(on)
    local char = getChar()
    if not char then return end
    if on then
        invisBl = new("Highlight", {FillTransparency = 1, OutlineTransparency = 1,
            Adornee = char, Parent = char})
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
                d.LocalTransparencyModifier = 1
            end
        end
    else
        if invisBl then invisBl:Destroy(); invisBl = nil end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then d.LocalTransparencyModifier = d.Transparency end
        end
    end
end

local function fireRemote(names, ...)
    local args = table.pack(...)
    for _, name in ipairs(names) do
        local re = ReplicatedStorage:FindFirstChild(name, true)
        if re and re:IsA("RemoteEvent") then
            local ok = pcall(function() re:FireServer(table.unpack(args, 1, args.n)) end)
            if ok then return true end
        end
    end
    return false
end

local function tryKill(p)
    if not p or p == LP then return false end
    local char = p.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local fired = fireRemote({"Kill", "Damage", "Hit", "Death", "UseItem"}, p)
    pcall(function() hum:TakeDamage(hum.Health + 5) end)
    return fired
end

local function tpTo(p)
    local _, _, hrp = getChar()
    local th = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if hrp and th then
        hrp.CFrame = th.CFrame + Vector3.new(0, 3, 0)
        notify("Teleporte", "Você foi para "..p.Name, 3)
    end
end

local music = new("Sound", {Volume = 0.4, Looped = true, Parent = SoundService})
local function playSong(id)
    local sid = tostring(id or "")
    if sid == "" then notify("Música", "Informe um ID de áudio", 3); return end
    if not sid:match("^rbxassetid://") then sid = "rbxassetid://"..sid end
    music.SoundId = sid
    music:Play()
    notify("Música", "Tocando: "..sid, 3)
end

local TRACKS = {
    {name = "Funk — Automotivo",    id = ""},
    {name = "Funk — Bruxaria",      id = ""},
    {name = "Sertanejo — Modão",    id = ""},
    {name = "Pagode — Mesa de Bar", id = ""},
    {name = "Forró — Piseiro",      id = ""},
    {name = "MC — Beat Bolha",      id = ""},
}

--==================================================================
--  TAB GERAL
--==================================================================
makeTab("Geral", 1)
local geral = tabs["Geral"]
widgetLabel(geral, "CONTA · SERVIDOR · DEV", 1)
widgetButton(geral, "Copiar Discord", function() copy(CONFIG.DISCORD) end, 2)
widgetButton(geral, "Copiar linha única do hub", function() copy(CONFIG.LOADER) end, 3)
widgetButton(geral, "Rejoin", function()
    TeleportService:Teleport(game.PlaceId, LP)
end, 4)
widgetButton(geral, "Server Hop", function()
    local raw = httpGet("https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100")
    if not raw then notify("Erro", "Falha ao buscar servidores", 4); return end
    local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok or not data.data or #data.data == 0 then notify("Erro", "Nenhum servidor", 4); return end
    local pick
    for _, s in ipairs(data.data) do
        if s.id ~= game.JobId and s.playing < s.maxPlayers then pick = s.id; break end
    end
    pick = pick or data.data[1].id
    TeleportService:TeleportToPlaceInstance(game.PlaceId, pick, LP)
end, 5)
widgetButton(geral, "Resetar personagem", function()
    local _, hum = getChar()
    if hum then hum.Health = 0 end
end, 6)
widgetButton(geral, "Recarregar admins do GitHub", function()
    loadRemote(); loadLocal(); refreshAdminUI()
    notify("Admins", "Lista sincronizada", 4)
end, 7)
widgetButton(geral, "Esconder UI", function() main.Visible = false end, 8)
widgetLabel(geral, "Dev: "..CONFIG.DEV, 9, C.accent2)
widgetLabel(geral, "Dono: mexicano201932", 10, C.accent2)

--==================================================================
--  TAB JOGADOR
--==================================================================
makeTab("Jogador", 2)
local jog = tabs["Jogador"]
widgetLabel(jog, "MOVIMENTO", 1)
widgetSlider(jog, "Velocidade", 16, 250, 16, applySpeed, 2)
widgetSlider(jog, "Força do pulo", 50, 400, 50, applyJump, 3)
widgetToggle(jog, "Voo (WASD + Space/Ctrl)", false, function(on)
    if on then startFly() else stopFly() end
end, 4)
widgetSlider(jog, "Velocidade do voo", 10, 400, 60, function(v) st.flySpeed = v end, 5)
widgetToggle(jog, "Noclip", false, function(on) noclip = on end, 6)
widgetToggle(jog, "Pulo infinito", false, function(on) infJump = on end, 7)
widgetToggle(jog, "ESP", false, function(on) espOn = on; applyESP() end, 8)
widgetToggle(jog, "Rainbow", false, toggleRainbow, 9)
widgetToggle(jog, "Invisível (local)", false, setInvisible, 10)

--==================================================================
--  TAB JOGADORES
--==================================================================
makeTab("Jogadores", 3)
local plrPage = tabs["Jogadores"]
widgetLabel(plrPage, "JOGADORES NA SALA", 1)
local plrList = new("Frame", {
    Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1, LayoutOrder = 3, Parent = plrPage,
})
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = plrList})
widgetButton(plrPage, "Atualizar lista", function()
    for _, c in ipairs(plrList:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    local i = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            i = i + 1
            local row = new("Frame", {
                Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.bg3,
                BorderSizePixel = 0, LayoutOrder = i, Parent = plrList,
            })
            new("UICorner", {CornerRadius = UDim.new(0,8)}, row)
            new("TextLabel", {
                Size = UDim2.new(1,-160,1,0), Position = UDim2.new(0,10,0,0), BackgroundTransparency = 1,
                Text = p.Name, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.text,
                TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
            })
            local function mini(text, x, cb)
                local b = new("TextButton", {
                    Size = UDim2.new(0,50,0,20), Position = UDim2.new(1, x, 0.5, -10),
                    BackgroundColor3 = C.bg2, Text = text, Font = Enum.Font.GothamBold,
                    TextSize = 10, TextColor3 = C.text, BorderSizePixel = 0, Parent = row,
                })
                new("UICorner", {CornerRadius = UDim.new(0,6)}, b)
                b.MouseButton1Click:Connect(function()
                    local ok, err = pcall(cb)
                    if not ok then notify("Erro", tostring(err), 6) end
                end)
            end
            mini("TP", -158, function() tpTo(p) end)
            mini("KILL", -104, function()
                tryKill(p); notify("Kill", "Tentativa em "..p.Name, 3)
            end)
            mini("VER", -50, function()
                local t = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                if t and workspace.CurrentCamera then
                    workspace.CurrentCamera.CFrame = CFrame.new(t.Position + Vector3.new(0, 8, 12), t.Position)
                end
            end)
        end
    end
    notify("Lista", i.." jogador(es)", 3)
end, 2)

--==================================================================
--  TAB MÚSICA
--==================================================================
makeTab("Música", 4)
local mus = tabs["Música"]
widgetLabel(mus, "PLAYER (client-side)", 1)
widgetTextBox(mus, "Cole o ID ou rbxassetid://ID e aperte Enter", 2, function(txt) playSong(txt) end)
widgetButton(mus, "Parar música", function() music:Stop() end, 3)
widgetSlider(mus, "Volume", 0, 100, 40, function(v) music.Volume = v / 100 end, 4)
widgetLabel(mus, "BRASIL (cole o ID no campo acima)", 5)
for i, t in ipairs(TRACKS) do
    widgetButton(mus, t.name, function()
        if t.id == "" then
            notify("Sem ID", "Adicione o ID de "..t.name.." na tabela TRACKS", 5)
        else
            playSong(t.id)
        end
    end, 5 + i)
end

--==================================================================
--  TAB ADMIN
--==================================================================
makeTab("Admin", 5)
local admPage = tabs["Admin"]
widgetLabel(admPage, "PAINEL DE ADMIN", 1)
local statusLbl = new("TextLabel", {
    Size = UDim2.new(1,0,0,26), BackgroundColor3 = C.bg3, LayoutOrder = 2,
    Text = "", Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.good,
    TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, Parent = admPage,
})
new("UICorner", {CornerRadius = UDim.new(0,8)}, statusLbl)

widgetTextBox(admPage, "/ranking nick 00/00/00  (mês/dia/hora)", 3, function(txt)
    local nick, m, d, h = txt:match("^%s*/?ranking%s+(%S+)%s+(%d+)/(%d+)/(%d+)%s*$")
    if not nick then notify("Formato", "/ranking nick 00/00/00", 5); return end
    if not isAdmin(LP.Name) then notify("Sem permissão", "Só admin concede", 4); return end
    local secs = addAdmin(nick, tonumber(m), tonumber(d), tonumber(h))
    notify("Admin concedido", nick.." → "..(secs > 0 and fmtTime(secs) or "permanente"), 5)
end)

widgetLabel(admPage, "ADMINS ATIVOS", 5)
AdminUI.list = new("Frame", {
    Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1, LayoutOrder = 6, Parent = admPage,
})
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = AdminUI.list})

new("TextLabel", {
    Size = UDim2.new(1,0,0,38), BackgroundTransparency = 1, LayoutOrder = 7,
    Text = "Chat: /ranking nick 00/00/00\nEx.: /ranking joao 00/15/08 → 15 dias e 8 horas",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = C.sub,
    TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = admPage,
})
widgetButton(admPage, "Atualizar lista de admins", function()
    loadRemote(); loadLocal(); refreshAdminUI()
end, 8)

--==================================================================
--  BOOT
--==================================================================
local function updateStatus()
    local e = Admins[LP.Name:lower()]
    if isOwner(LP.Name) then
        statusLbl.Text = "  "..LP.Name.." — DONO · permanente"
        statusLbl.TextColor3 = C.accent2
    elseif isAdmin(LP.Name) then
        statusLbl.Text = "  "..LP.Name.." — admin · "..
            (e and e.permanent and "permanente" or fmtTime((e and e.expires or 0) - os.time()))
        statusLbl.TextColor3 = C.good
    else
        statusLbl.Text = "  "..LP.Name.." — visitante"
        statusLbl.TextColor3 = C.sub
    end
end

task.spawn(function()
    while task.wait(1) do
        pcall(updateStatus)
        if activeTab == "Admin" then pcall(refreshAdminUI) end
    end
end)

LP.Chatted:Connect(function(m) handleCommand(m, LP.Name) end)
Players.PlayerAdded:Connect(function(p)
    p.Chatted:Connect(function(m) handleCommand(m, p.Name) end)
end)

UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == CONFIG.TOGGLE_KEY then main.Visible = not main.Visible end
end)

pcall(loadLocal)
pcall(loadRemote)
pcall(refreshAdminUI)
pcall(updateStatus)
pcall(activate, "Geral")

notify("Edy Hub v"..CONFIG.VERSION, "dev "..CONFIG.DEV.." · dono mexicano201932", 5)
