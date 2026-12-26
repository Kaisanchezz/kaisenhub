-- KryptxHub (Delta): paste and execute, nothing to edit.
-- It saves its own code as KryptxHub.lua in the workspace folder so it can re-run itself after a server hop.
local SOURCE = [============[
-- KryptxHub PART 1/9: UI shell, purple edition (PC + mobile). Parts 2-9 read env.kx. Run 1 > 9 in order.
do -- scoped so Part 1's locals don't count against the 200-local limit of the merged script
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Tweens = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
if env.kryptxStop then pcall(env.kryptxStop) elseif env.dodgeGui then pcall(function() env.dodgeGui:Destroy() end) end
if env.paperStop then pcall(env.paperStop) end
if env.codeEspStop then pcall(env.codeEspStop) end
if env.bankStop then pcall(env.bankStop) end
if env.hopStop then pcall(env.hopStop) end
if env.kryptxToggle then pcall(function() env.kryptxToggle:Destroy() end) end
-- settings (saved to KryptxHub.json when writefile exists)
local FILE = "KaisenHub.json"
local cfg = {dodge = true, loot = true, acc = .8, esp = true, fly = false, scale = 1, head = false, smart = false}
pcall(function()
    if isfile and isfile(FILE) then
        for k, v in pairs(HttpService:JSONDecode(readfile(FILE))) do cfg[k] = v end
    end
end)
cfg.scale = math.clamp(tonumber(cfg.scale) or 1, .6, 1.4)
cfg.acc = math.clamp(tonumber(cfg.acc) or .8, .4, 1)
-- Safe UI: plain Frames instead of CanvasGroups (some phones render CanvasGroups as nothing).
-- turn on with getgenv().KryptxSafeUI = true before the loadstring; it is remembered afterwards.
local SAFE = env.KryptxSafeUI == true or cfg.safeUi == true
local saveGen = 0
local function save()
    if not writefile then return end
    saveGen += 1
    local my = saveGen
    task.delay(.5, function()
        if my == saveGen then pcall(writefile, FILE, HttpService:JSONEncode(cfg)) end
    end)
end
if env.KryptxSafeUI == true and cfg.safeUi ~= true then cfg.safeUi = true save() end
-- shared state: Parts 2, 3, 4 read everything through env.kx
local connections = {}
local kx = {
    token = {}, cfg = cfg, save = save, connections = connections, stops = {},
    enabled = cfg.dodge, chance = cfg.acc, head = cfg.head, headRange = 10,
    smart = cfg.smart == true, smartRange = 5, smartMin = 3, -- Smart Dodge: 3+ players within 5 studs
}
env.kx = kx
env.hub = {looting = cfg.loot}
-- theme (purple)
local A = Color3.fromRGB(112,32,232)           -- accent purple
local A_HI = Color3.fromRGB(150,72,255)        -- bright purple (outlines, toggle on)
local GREY = Color3.fromRGB(48,40,66)
local MUTED = Color3.fromRGB(150,142,172)
local TEXT = Color3.fromRGB(240,238,248)
local BG = Color3.fromRGB(13,9,24)
local HEADBG = Color3.fromRGB(17,12,31)
local PANEL = Color3.fromRGB(20,14,36)
local ROW = Color3.fromRGB(27,20,46)
local RAISED = Color3.fromRGB(40,30,68)
local HOVERBG = Color3.fromRGB(46,32,82)
local LINE = Color3.fromRGB(58,36,108)
local HOVER = A_HI
local OK = Color3.fromRGB(34,214,100)
local STOP = Color3.fromRGB(210,56,80)
local MONEY = Color3.fromRGB(96,196,140)
local LOSS = Color3.fromRGB(214,72,72)
local W, RW, RH = 300, 272, 34
local NAVW, HEAD, BODY_H = 116, 48, 204
local TW = 12 + NAVW + 10 + W + 12
local EXPANDED = HEAD + 10 + BODY_H + 12
local function corner(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = obj
end
local function outline(obj)
    local s = Instance.new("UIStroke")
    s.Color = LINE
    s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end
local function label(parent, msg, pos, size, fontSize, color)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Position = pos
    l.Size = size
    l.Font = Enum.Font.GothamMedium
    l.TextSize = fontSize
    l.TextColor3 = color or TEXT
    l.Text = msg
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end
local function tween(obj, duration, props, style)
    if props.GroupTransparency ~= nil and obj.ClassName ~= "CanvasGroup" then
        local p2 = {}
        for k, v in pairs(props) do if k ~= "GroupTransparency" then p2[k] = v end end
        props = p2
        if next(props) == nil then return end
    end
    local t = Tweens:Create(obj, TweenInfo.new(duration, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end
local function isPress(input)
    return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end
-- squish on press (button must use AnchorPoint .5,.5)
local function pressable(btn)
    local s = Instance.new("UIScale")
    s.Parent = btn
    btn.InputBegan:Connect(function(i) if isPress(i) then tween(s, .07, {Scale = .94}) end end)
    btn.InputEnded:Connect(function(i) if isPress(i) then tween(s, .2, {Scale = 1}) end end)
end
-- touch + mouse drag, st.moved tells a drag from a tap
local function drag(handle, target)
    local st = {}
    handle.InputBegan:Connect(function(i)
        if isPress(i) then st.input, st.from, st.pos, st.moved = i, i.Position, target.Position, false end
    end)
    table.insert(connections, UIS.InputChanged:Connect(function(i)
        if st.input and (i == st.input or (i.UserInputType == Enum.UserInputType.MouseMovement and st.input.UserInputType == Enum.UserInputType.MouseButton1)) then
            local d = i.Position - st.from
            if d.Magnitude > 6 then st.moved = true end
            if st.moved then
                target.Position = UDim2.new(st.pos.X.Scale, st.pos.X.Offset + d.X, st.pos.Y.Scale, st.pos.Y.Offset + d.Y)
            end
        end
    end))
    table.insert(connections, UIS.InputEnded:Connect(function(i)
        if st.input and (i == st.input or i.UserInputType == Enum.UserInputType.MouseButton1) then st.input = nil end
    end))
    return st
end
-- screen fit: shrinks the hub on narrow/portrait phones
local function fit()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    return math.clamp(math.min((vp.X - 16) / TW, (vp.Y - 16) / EXPANDED), .4, 1)
end
local function eff() return cfg.scale * fit() end
-- hub gui
local gui = Instance.new("ScreenGui")
gui.Name = "KaisenhubV1"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999999
gui.Parent = pg
env.kryptxGui = gui
env.dodgeGui = gui
kx.gui = gui

local panel = Instance.new(SAFE and "Frame" or "CanvasGroup")
panel.Size = UDim2.fromOffset(TW, EXPANDED)
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.fromScale(0.5, 0.08)
panel.BackgroundColor3 = BG
panel.BorderSizePixel = 0
if SAFE then panel.ClipsDescendants = true else panel.GroupTransparency = 1 end
panel.Parent = gui
corner(panel, 12)
local panelStroke = outline(panel)
panelStroke.Thickness = 2
panelStroke.Color = Color3.new(1, 1, 1)
local strokeGrad = Instance.new("UIGradient")
strokeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, A_HI), ColorSequenceKeypoint.new(.35, Color3.fromRGB(222,96,255)),
    ColorSequenceKeypoint.new(.65, Color3.fromRGB(70,34,190)), ColorSequenceKeypoint.new(1, A_HI),
})
strokeGrad.Parent = panelStroke
local glow = Instance.new("Frame")
glow.BackgroundColor3 = Color3.new(1, 1, 1)
glow.BorderSizePixel = 0
glow.Size = UDim2.fromScale(1, 1)
glow.Parent = panel
local glowGrad = Instance.new("UIGradient")
glowGrad.Rotation = 90
glowGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(14,10,26)),
    ColorSequenceKeypoint.new(.6, Color3.fromRGB(18,11,34)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(40,16,78)),
})
glowGrad.Parent = glow
local scale = Instance.new("UIScale")
scale.Scale = eff() * .92
scale.Parent = panel

-- header: logo, title, minimize / close
local head = Instance.new("Frame")
head.BackgroundColor3 = Color3.new(1, 1, 1)
head.BorderSizePixel = 0
head.Size = UDim2.fromOffset(TW, HEAD)
head.Active = true
head.Parent = panel
local headGrad = Instance.new("UIGradient")
headGrad.Rotation = 90
headGrad.Color = ColorSequence.new(Color3.fromRGB(30,19,56), Color3.fromRGB(15,10,28))
headGrad.Parent = head
local headLine = Instance.new("Frame")
headLine.BackgroundColor3 = Color3.new(1, 1, 1)
headLine.BorderSizePixel = 0
headLine.Position = UDim2.fromOffset(0, HEAD - 1)
headLine.Size = UDim2.fromOffset(TW, 1)
headLine.Parent = head
local lineGrad = Instance.new("UIGradient")
lineGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(60,24,170)), ColorSequenceKeypoint.new(.5, Color3.fromRGB(214,96,255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(60,24,170)),
})
lineGrad.Parent = headLine
local logo = Instance.new("Frame")
logo.Position = UDim2.fromOffset(14, 8)
logo.Size = UDim2.fromOffset(32, 32)
logo.BackgroundColor3 = Color3.new(1, 1, 1)
logo.BorderSizePixel = 0
logo.Parent = head
corner(logo, 9)
local logoGrad = Instance.new("UIGradient")
logoGrad.Rotation = 45
logoGrad.Color = ColorSequence.new(Color3.fromRGB(176,96,255), Color3.fromRGB(84,22,214))
logoGrad.Parent = logo
local logoStroke = outline(logo)
logoStroke.Color = A_HI
logoStroke.Thickness = 1.5
local logoK = Instance.new("TextLabel")
logoK.BackgroundTransparency = 1
logoK.Size = UDim2.fromScale(1, 1)
logoK.Text = "K"
logoK.Font = Enum.Font.GothamBlack
logoK.TextSize = 20
logoK.TextColor3 = TEXT
logoK.Parent = logo
local divider = Instance.new("Frame")
divider.BackgroundColor3 = LINE
divider.BorderSizePixel = 0
divider.Position = UDim2.fromOffset(58, 11)
divider.Size = UDim2.fromOffset(1, 26)
divider.Parent = head
local title = label(head, 'Kaisen<font color="rgb(150,72,255)">Hub</font>', UDim2.fromOffset(70, 9), UDim2.fromOffset(220, 30), 21, TEXT)
title.Font = Enum.Font.GothamBold
title.RichText = true

local function headButton(text, cx, textSize)
    local b = Instance.new("TextButton")
    b.AnchorPoint = Vector2.new(.5, .5)
    b.Position = UDim2.fromOffset(cx, HEAD / 2)
    b.Size = UDim2.fromOffset(28, 28)
    b.BackgroundColor3 = ROW
    b.Text = text
    b.Font = Enum.Font.GothamBold
    b.TextSize = textSize
    b.TextColor3 = TEXT
    b.AutoButtonColor = false
    b.Parent = head
    corner(b, 8)
    outline(b)
    pressable(b)
    b.MouseEnter:Connect(function() tween(b, .15, {BackgroundColor3 = HOVERBG}) end)
    b.MouseLeave:Connect(function() tween(b, .2, {BackgroundColor3 = ROW}) end)
    return b
end
local DOT_IDLE = OK
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(.5, .5)
dot.Position = UDim2.fromOffset(190, HEAD / 2)
dot.Size = UDim2.fromOffset(7, 7)
dot.BackgroundColor3 = DOT_IDLE
dot.BorderSizePixel = 0
dot.Parent = head
corner(dot, 4)
local minus = headButton("−", TW - 120, 18)
local plus = headButton("+", TW - 88, 18)
local arrow = headButton("▼", TW - 56, 10)
local close = headButton("×", TW - 24, 20)

-- body: sidebar + content
local body = Instance.new(SAFE and "Frame" or "CanvasGroup")
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(0, HEAD)
body.Size = UDim2.fromOffset(TW, EXPANDED - HEAD)
body.Parent = panel

local nav = Instance.new("Frame")
nav.BackgroundTransparency = 1
nav.BorderSizePixel = 0
nav.Position = UDim2.fromOffset(12, 10)
nav.Size = UDim2.fromOffset(NAVW, BODY_H)
nav.Parent = body

local content = Instance.new("Frame")
content.BackgroundColor3 = PANEL
content.BorderSizePixel = 0
content.Position = UDim2.fromOffset(12 + NAVW + 10, 10)
content.Size = UDim2.fromOffset(W, BODY_H)
content.ClipsDescendants = true
content.Parent = body
corner(content, 10)
outline(content)
content.BackgroundColor3 = Color3.new(1, 1, 1)
local contentGrad = Instance.new("UIGradient")
contentGrad.Rotation = 90
contentGrad.Color = ColorSequence.new(Color3.fromRGB(26,18,48), Color3.fromRGB(17,12,32))
contentGrad.Parent = content

local pages, tabButtons, tabLines, tabBars = {}, {}, {}, {}
local ICONS = {Combat = "⚔", Paper = "📄", Bunker = "🏚", Bank = "💰", Farm = "🌾", Gamepass = "🎟"}
local TABS = {"Combat", "Paper", "Bunker", "Bank", "Farm", "Gamepass"}
local current

local function selectTab(name, instant)
    if name == current and not instant then return end
    current = name
    for n, p in pairs(pages) do p.Visible = (n == name) end
    if not instant then
        local p = pages[name]
        if not SAFE then p.GroupTransparency = 1 end
        p.Position = UDim2.fromOffset(0, 20)
        tween(p, .28, {GroupTransparency = 0, Position = UDim2.fromOffset(0, 8)})
    end
    for n, b in pairs(tabButtons) do
        local on = (n == name)
        tween(b, instant and 0 or .2, {BackgroundTransparency = on and 0 or 1, TextColor3 = on and TEXT or MUTED})
        tween(tabLines[n], instant and 0 or .2, {Transparency = on and .3 or 1})
        tween(tabBars[n], instant and 0 or .2, {BackgroundTransparency = on and 0 or 1})
    end
end

for i, name in ipairs(TABS) do
    local b = Instance.new("TextButton")
    b.AnchorPoint = Vector2.new(.5, .5)
    b.Position = UDim2.fromOffset(NAVW / 2, 15 + (i - 1) * 30)
    b.Size = UDim2.fromOffset(NAVW, 27)
    b.BackgroundColor3 = A
    b.BackgroundTransparency = 1
    b.Text = (ICONS[name] or "•") .. "   " .. name
    b.Font = Enum.Font.GothamSemibold
    b.TextSize = 12
    b.TextColor3 = MUTED
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.AutoButtonColor = false
    b.Parent = nav
    corner(b, 8)
    local tl = Instance.new("UIStroke")
    tl.Color = A_HI
    tl.Thickness = 1.5
    tl.Transparency = 1
    tl.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    tl.Parent = b
    tabLines[name] = tl
    local bar = Instance.new("Frame")
    bar.AnchorPoint = Vector2.new(0, .5)
    bar.Position = UDim2.new(0, 4, .5, 0)
    bar.Size = UDim2.fromOffset(3, 14)
    bar.BackgroundColor3 = TEXT
    bar.BackgroundTransparency = 1
    bar.BorderSizePixel = 0
    bar.Parent = b
    corner(bar, 2)
    tabBars[name] = bar
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 12)
    pad.Parent = b
    pressable(b)
    tabButtons[name] = b
    b.MouseEnter:Connect(function() if current ~= name then tween(b, .15, {BackgroundTransparency = .8}) end end)
    b.MouseLeave:Connect(function() if current ~= name then tween(b, .15, {BackgroundTransparency = 1}) end end)
    b.Activated:Connect(function() selectTab(name) end)

    local page = Instance.new(SAFE and "Frame" or "CanvasGroup")
    page.BackgroundTransparency = 1
    page.Position = UDim2.fromOffset(0, 8)
    page.Size = UDim2.fromOffset(W, 158)
    page.Visible = false
    page.Parent = content
    pages[name] = page
end

local foot = label(nav, "🤑  Kaisen Edition", UDim2.fromOffset(10, BODY_H - 24), UDim2.fromOffset(NAVW - 12, 16), 10, A_HI)
foot.Font = Enum.Font.GothamBold
foot.TextTransparency = .25

local info = Instance.new("TextLabel")
info.BackgroundTransparency = 1
info.Position = UDim2.fromOffset(14, 170)
info.Size = UDim2.fromOffset(RW, 30)
info.Font = Enum.Font.Code
info.TextSize = 11
info.TextColor3 = Color3.fromRGB(176,150,236)
info.TextXAlignment = Enum.TextXAlignment.Left
info.TextYAlignment = Enum.TextYAlignment.Top
info.TextWrapped = true
info.Text = "ready"
info.Parent = content
kx.info = info

-- components
local function row(parent, y, title)
    local r = Instance.new("Frame")
    r.Position = UDim2.fromOffset(14, y)
    r.Size = UDim2.fromOffset(RW, RH)
    r.BackgroundColor3 = Color3.new(1, 1, 1)
    r.BorderSizePixel = 0
    r.Parent = parent
    corner(r, 8)
    local rg = Instance.new("UIGradient")
    rg.Rotation = 0
    rg.Color = ColorSequence.new(Color3.fromRGB(40,29,68), Color3.fromRGB(28,20,48))
    rg.Parent = r
    local st = outline(r)
    local function hover(on) tween(st, .2, {Color = on and HOVER or LINE}) end
    r.MouseEnter:Connect(function() hover(true) end)
    r.MouseLeave:Connect(function() hover(false) end)
    return r, label(r, title, UDim2.fromOffset(12, 0), UDim2.fromOffset(130, RH), 13)
end
local function toggle(parent, y, title, initial, change)
    local r, l = row(parent, y, title)
    local track = Instance.new("Frame")
    track.Position = UDim2.fromOffset(RW - 56, 5)
    track.Size = UDim2.fromOffset(46, 24)
    track.BorderSizePixel = 0
    track.Parent = r
    corner(track, 12)
    local tglow = Instance.new("UIStroke")
    tglow.Color = A_HI
    tglow.Thickness = 1.5
    tglow.Transparency = 1
    tglow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    tglow.Parent = track
    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(18, 18)
    knob.BorderSizePixel = 0
    knob.Parent = track
    corner(knob, 9)
    local button = Instance.new("TextButton")
    button.BackgroundTransparency = 1
    button.Size = UDim2.fromScale(1, 1)
    button.Text = ""
    button.Parent = r
    local selected = initial
    local function paint(animate)
        local d = animate and .18 or 0
        tween(track, d, {BackgroundColor3 = selected and A or GREY})
        tween(tglow, d, {Transparency = selected and .35 or 1})
        tween(knob, d, {Position = UDim2.fromOffset(selected and 25 or 3, 3), BackgroundColor3 = selected and Color3.new(1,1,1) or MUTED})
        tween(l, d, {TextColor3 = selected and TEXT or MUTED})
    end
    paint(false)
    button.Activated:Connect(function()
        selected = not selected
        change(selected)
        paint(true)
    end)
    return l, function(v) selected = v paint(true) end
end
local function pill(parent, text, x, w, color, cb)
    local b = Instance.new("TextButton")
    b.AnchorPoint = Vector2.new(.5, .5)
    b.Position = UDim2.fromOffset(x + w / 2, RH / 2)
    b.Size = UDim2.fromOffset(w, 24)
    b.BackgroundColor3 = color
    b.Text = text
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextColor3 = Color3.new(1, 1, 1)
    b.AutoButtonColor = false
    b.Parent = parent
    corner(b, 6)
    pressable(b)
    local hs = Instance.new("UIStroke")
    hs.Color = A_HI
    hs.Thickness = 1
    hs.Transparency = 1
    hs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    hs.Parent = b
    b.MouseEnter:Connect(function() tween(hs, .15, {Transparency = .15}) end)
    b.MouseLeave:Connect(function() tween(hs, .2, {Transparency = 1}) end)
    b.Activated:Connect(cb)
    return b
end

-- busy dot in the header (Part 2 calls setDot while it is moving)
local function setDot(isBusy) tween(dot, .25, {BackgroundColor3 = isBusy and STOP or DOT_IDLE}) end

kx.tab = function() return current end
kx.ui = {
    pages = pages, row = row, toggle = toggle, pill = pill, label = label, tween = tween, setDot = setDot,
    RW = RW, RH = RH,
    -- A = stop / busy colour, GREEN = go colour (Parts 2-3 pills), kept under the old names
    col = {A = STOP, GREEN = A, BLUE = A, GREY = GREY, MUTED = MUTED, TEXT = TEXT, MONEY = MONEY, LOSS = LOSS},
}

local function setScale(v)
    cfg.scale = math.clamp(v, .6, 1.4)
    tween(scale, .2, {Scale = eff()})
    save()
end

-- Combat tab: Auto / Anti categories (Auto logic lives in Part 4, Anti logic is the block below)
local pageCombat = pages.Combat
local function catPage(canvasH)
    local sf = Instance.new("ScrollingFrame")
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.Position = UDim2.fromOffset(0, 30)
    sf.Size = UDim2.fromOffset(W, 128)
    sf.CanvasSize = UDim2.fromOffset(0, canvasH)
    sf.ScrollBarThickness = 3
    sf.ScrollBarImageColor3 = A
    sf.ScrollingDirection = Enum.ScrollingDirection.Y
    sf.Visible = false
    sf.Parent = pageCombat
    return sf
end
local pageAuto, pageAnti = catPage(200), catPage(0)
local catBtns = {}
local function selectCat(name, instant)
    pageAuto.Visible = (name == "Auto")
    pageAnti.Visible = (name == "Anti")
    for n, b in pairs(catBtns) do
        local on = (n == name)
        tween(b, instant and 0 or .18, {BackgroundColor3 = on and A or RAISED, TextColor3 = on and TEXT or MUTED})
    end
end
for i, name in ipairs({"Auto", "Anti"}) do
    local b = Instance.new("TextButton")
    b.Position = UDim2.fromOffset(14 + (i - 1) * 138, 0)
    b.Size = UDim2.fromOffset(134, 24)
    b.Text = name
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.Parent = pageCombat
    corner(b, 6)
    catBtns[name] = b
    b.Activated:Connect(function() selectCat(name) end)
end
selectCat("Auto", true)
kx.dodgeLabel = toggle(pageAuto, 0, "Auto Dodge", cfg.dodge, function(v) kx.enabled = v cfg.dodge = v save() end)
toggle(pageAuto, 40, "Auto Loot", cfg.loot, function(v) env.hub.looting = v cfg.loot = v save() end)
local accRow = row(pageAuto, 80, "Dodge Accuracy")
local accBtns = {}
local function paintAcc(animate)
    for _, o in ipairs(accBtns) do
        local on = math.abs(o.v - kx.chance) < .001
        tween(o.b, animate and .18 or 0, {BackgroundColor3 = on and A or RAISED, TextColor3 = on and TEXT or MUTED})
    end
end
for i, opt in ipairs({{"40%", .4}, {"60%", .6}, {"80%", .8}, {"95%", .95}}) do
    local b = Instance.new("TextButton")
    b.Position = UDim2.fromOffset(RW - 158 + (i - 1) * 39, 5)
    b.Size = UDim2.fromOffset(37, 24)
    b.Text = opt[1]
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.Parent = accRow
    corner(b, 6)
    accBtns[i] = {b = b, v = opt[2]}
    b.Activated:Connect(function()
        kx.chance = opt[2]
        cfg.acc = opt[2]
        paintAcc(true)
        save()
    end)
end
paintAcc(false)
toggle(pageAuto, 120, "Head Aim", cfg.head, function(v) kx.head = v cfg.head = v save() end)
toggle(pageAuto, 160, "Smart Dodge", cfg.smart == true, function(v) kx.smart = v cfg.smart = v save() end)

-- Anti category: Anti Hit Slow / Anti Knockback / Anti Stun (from the standalone scripts, panels dropped, the toggles drive them).
-- one shared character bind + grab detector, each anti hooks into it. Grabs are never touched.
do
    local RunService = game:GetService("RunService")
    local token = kx.token
    local function live() return kx.token == token end
    if env.slowStop then pcall(env.slowStop) end
    if env.kbStop then pcall(env.kbStop) end
    if env.stunStop then pcall(env.stunStop) end

    local GRAB_GRACE = 0.6   -- s after a grab ends where hp loss (slam / throw) is still ignored
    local GRAB_WORDS = { "grab", "carr", "pinn", "held", "hostage", "choke", "captur" }

    local slowOn, kbOn, stunOn = cfg.antiSlow == true, cfg.antiKb == true, cfg.antiStun == true
    local conns, charConns = {}, {}
    local char, hum, hrp, animator
    local lastHealth
    local grabbed, grabUntil = false, 0
    local attrGrabs, grabObjs = {}, {}
    local animUntil, lastPoll, bindTime = 0, 0, 0
    local onBind, onHit, onGrab, onStep = {}, {}, {}, {}

    local function hasWord(n, list)
        n = n:lower()
        for _, w in ipairs(list) do if n:find(w, 1, true) then return true end end
        return false
    end
    local function truthy(v)
        return v == true or (type(v) == "number" and v > 0) or (type(v) == "string" and v ~= "")
    end
    local function valueOn(o)
        if o:IsA("ObjectValue") then return o.Value ~= nil end
        return truthy(o.Value)
    end
    local function humModel(part)
        local m = part:FindFirstAncestorOfClass("Model")
        while m do
            if m:FindFirstChildOfClass("Humanoid") then return m end
            m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
        end
    end
    local function jumpValue()
        return hum.UseJumpPower and hum.JumpPower or hum.JumpHeight
    end

    local function setGrab(v)
        if v then
            if not grabbed then
                grabbed = true
                for _, f in ipairs(onGrab) do f() end -- a grab is not a hit: close any open window
            end
        elseif grabbed then
            grabbed = false
            grabUntil = os.clock() + GRAB_GRACE
        end
    end

    -- polled ~10x/s: attributes, value objects, animations, joints to another character
    local function pollGrab(now)
        local why = false
        for _, t in pairs(attrGrabs) do
            for _, v in pairs(t) do if v then why = true end end
        end
        if not why then
            for o in pairs(grabObjs) do
                if not o.Parent then grabObjs[o] = nil
                elseif valueOn(o) then why = true end
            end
        end
        if not why and now < animUntil then why = true end
        if not why and char and now - bindTime > 1.5 then
            for _, part in ipairs(char:GetChildren()) do
                if part:IsA("BasePart") then
                    for _, j in ipairs(part:GetJoints()) do
                        local a, b
                        if j:IsA("JointInstance") or j:IsA("WeldConstraint") then a, b = j.Part0, j.Part1 end
                        local other = (a and not a:IsDescendantOf(char)) and a or ((b and not b:IsDescendantOf(char)) and b or nil)
                        if other then
                            local m = humModel(other)
                            if m and m ~= char then why = true end
                        end
                    end
                end
            end
        end
        setGrab(why)
    end

    local function bind(c)
        for _, k in ipairs(charConns) do k:Disconnect() end
        charConns = {}
        char = c
        hum = c:WaitForChild("Humanoid", 10)
        hrp = c:WaitForChild("HumanoidRootPart", 10)
        if not (hum and hrp) then return end
        lastHealth = hum.Health
        attrGrabs, grabObjs, animUntil, grabbed = {}, {}, 0, false
        bindTime = os.clock()
        for _, holder in ipairs({ c, hum, lp }) do
            for name, val in pairs(holder:GetAttributes()) do
                if hasWord(name, GRAB_WORDS) then
                    attrGrabs[holder] = attrGrabs[holder] or {}
                    attrGrabs[holder][name] = truthy(val)
                end
            end
            charConns[#charConns + 1] = holder.AttributeChanged:Connect(function(name)
                if hasWord(name, GRAB_WORDS) then
                    attrGrabs[holder] = attrGrabs[holder] or {}
                    attrGrabs[holder][name] = truthy(holder:GetAttribute(name))
                end
            end)
        end
        for _, o in ipairs(c:GetDescendants()) do
            if o:IsA("ValueBase") and hasWord(o.Name, GRAB_WORDS) then grabObjs[o] = true end
        end
        charConns[#charConns + 1] = c.DescendantAdded:Connect(function(o)
            if o:IsA("ValueBase") and hasWord(o.Name, GRAB_WORDS) then grabObjs[o] = true end
        end)
        animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
        if animator then
            charConns[#charConns + 1] = animator.AnimationPlayed:Connect(function(track)
                local n = track.Name .. " " .. (track.Animation and track.Animation.Name or "")
                if hasWord(n, GRAB_WORDS) then
                    animUntil = os.clock() + (track.Length > 0 and track.Length or 2.5)
                end
            end)
        end
        -- hp loss = a hit (ignored during / right after a grab)
        charConns[#charConns + 1] = hum.HealthChanged:Connect(function(h)
            if lastHealth and h < lastHealth - 0.01 then
                local now = os.clock()
                if not (grabbed or now < grabUntil) then
                    for _, f in ipairs(onHit) do f(now) end
                end
            end
            lastHealth = h
        end)
        for _, f in ipairs(onBind) do f(c) end
    end

    -- Anti Hit Slow: puts WalkSpeed / jump back after a hit
    do
        local WINDOW = 2.5      -- seconds after a hit that speed gets restored
        local lastHit, goodSpeed, goodJump = -100, nil, nil
        local samples, guard = {}, false
        local target, delayEnd, lastT = nil, 0, os.clock()

        -- no snap: after a short delay the speed climbs back toward ~80-90% of normal, like a natural recovery
        local function restore(dt)
            if not (slowOn and hum and hum.Parent) then return end
            if grabbed or os.clock() < grabUntil then return end
            if os.clock() - lastHit > WINDOW then return end
            if os.clock() < delayEnd then return end
            guard = true
            if goodSpeed and target and hum.WalkSpeed < target then
                local rate = goodSpeed * (0.35 + math.random() * 0.15) -- per second
                hum.WalkSpeed = math.min(target, hum.WalkSpeed + rate * dt)
            end
            if goodJump and jumpValue() < goodJump * 0.5 then
                if hum.UseJumpPower then hum.JumpPower = goodJump else hum.JumpHeight = goodJump end
            end
            guard = false
        end

        onBind[#onBind + 1] = function()
            samples, goodSpeed, goodJump = {}, nil, nil
            target, delayEnd = nil, 0
        end
        onHit[#onHit + 1] = function(now)
            lastHit = now
            local gs, gj
            for _, s in ipairs(samples) do
                if s.t < now - 0.25 and s.t > now - 2.5 then
                    if not gs or s.ws > gs then gs = s.ws end
                    if not gj or s.jp > gj then gj = s.jp end
                end
            end
            goodSpeed, goodJump = gs or goodSpeed, gj or goodJump
            target = goodSpeed and goodSpeed * (0.8 + math.random() * 0.1) or nil
            delayEnd = now + 0.2 + math.random() * 0.25
        end
        onGrab[#onGrab + 1] = function() lastHit = -100 end
        -- enforce, then remember (so samples hold post-fix values)
        onStep[#onStep + 1] = function(now)
            local t = os.clock()
            local dt = math.min(t - lastT, 0.1)
            lastT = t
            restore(dt)
            samples[#samples + 1] = { t = now, ws = hum.WalkSpeed, jp = jumpValue() }
            while samples[1] and now - samples[1].t > 3 do table.remove(samples, 1) end
        end
    end

    -- Anti Knockback: cancels the push you get from a hit
    do
        local WINDOW = 0.6       -- s after a hit that pushes get cancelled
        local PUSH_LIMIT = 6     -- studs/s of extra horizontal speed tolerated (your own walking is allowed)
        local KEEP_UP = false    -- true = also keep launches that send you upward
        local KB_CLASS = {
            BodyVelocity = true, BodyPosition = true, BodyForce = true, BodyThrust = true,
            BodyAngularVelocity = true, LinearVelocity = true, AngularVelocity = true,
            VectorForce = true, AlignPosition = true,
        }
        local lastHit = -100
        local recent = {}

        onBind[#onBind + 1] = function(c)
            recent = {}
            -- push constraints: kill them if they show up during a hit window, remember them just before one
            charConns[#charConns + 1] = c.DescendantAdded:Connect(function(o)
                if not KB_CLASS[o.ClassName] then return end
                local now = os.clock()
                if kbOn and not grabbed and now - lastHit <= WINDOW then
                    task.defer(function() pcall(function() o:Destroy() end) end)
                else
                    recent[#recent + 1] = { obj = o, t = now }
                    if #recent > 20 then table.remove(recent, 1) end
                end
            end)
        end
        onHit[#onHit + 1] = function(now)
            lastHit = now
            if kbOn then
                for _, r in ipairs(recent) do
                    if r.obj.Parent and now - r.t < 0.35 then
                        pcall(function() r.obj:Destroy() end)
                    end
                end
            end
            recent = {}
        end
        onGrab[#onGrab + 1] = function() lastHit = -100 end
        onStep[#onStep + 1] = function(now)
            if not kbOn or grabbed or now - lastHit > WINDOW then return end
            local v = hrp.AssemblyLinearVelocity
            local md = hum.MoveDirection
            local allowed = Vector3.new(md.X, 0, md.Z) * hum.WalkSpeed
            local excess = Vector3.new(v.X - allowed.X, 0, v.Z - allowed.Z).Magnitude
            local y = v.Y
            if not KEEP_UP then
                local jumpV = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
                y = math.min(y, jumpV * 1.1)
            end
            if excess > PUSH_LIMIT or y ~= v.Y then
                hrp.AssemblyLinearVelocity = Vector3.new(allowed.X, y, allowed.Z)
            end
        end
    end

    -- Anti Stun: undoes the stun you get from a hit
    do
        local STUN_WINDOW = 1      -- s after a hit that stun gets undone (the game's stun is 1s)
        local STUN_MAX = 2         -- hard cap when the stun keeps coming back (combos)
        local STOP_ANIMS = true    -- also stop stun / stagger / ragdoll animations
        local STUN_WORDS = { "stun", "ragdoll", "stagger", "freez", "knockdown", "paraly", "daze", "dizz" }
        local ANIM_WORDS = { "stun", "stagger", "ragdoll", "daze", "dizz", "knockdown" }
        local BAD_STATE = {
            [Enum.HumanoidStateType.Ragdoll] = true,
            [Enum.HumanoidStateType.FallingDown] = true,
            [Enum.HumanoidStateType.PlatformStanding] = true,
        }
        local lastHit, lastFix, lastFlag, lastCtl = -100, -100, 0, 0
        local samples, goodSpeed, goodJump = {}, nil, nil
        local controls

        task.spawn(function()
            pcall(function()
                local pm = require(lp:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 3))
                controls = pm:GetControls()
            end)
        end)

        local function fix() lastFix = os.clock() end

        -- stun-style attributes / values on character, humanoid and player (client side)
        local function clearFlags()
            for _, holder in ipairs({ char, hum, lp }) do
                for name, val in pairs(holder:GetAttributes()) do
                    if hasWord(name, STUN_WORDS) and truthy(val) then
                        holder:SetAttribute(name, type(val) == "boolean" and false or (type(val) == "number" and 0 or nil))
                        fix()
                    end
                end
                for _, c in ipairs(holder:GetChildren()) do
                    if c:IsA("BoolValue") and c.Value and hasWord(c.Name, STUN_WORDS) then
                        c.Value = false
                        fix()
                    end
                end
            end
        end

        onBind[#onBind + 1] = function() samples, goodSpeed, goodJump = {}, nil, nil end
        onHit[#onHit + 1] = function(now)
            lastHit = now
            -- speed the player had just before the hit (samples from 2.5s..0.25s ago)
            local gs, gj
            for _, s in ipairs(samples) do
                if s.t < now - 0.25 and s.t > now - 2.5 then
                    if not gs or s.ws > gs then gs = s.ws end
                    if not gj or s.jp > gj then gj = s.jp end
                end
            end
            goodSpeed, goodJump = gs or goodSpeed, gj or goodJump
        end
        onGrab[#onGrab + 1] = function() lastHit = -100 end
        onStep[#onStep + 1] = function(now)
            if grabbed then return end
            local since = now - lastHit
            local active = stunOn and (since <= STUN_WINDOW or (now - lastFix < 0.5 and since <= STUN_MAX))
            if active then
                if hum.PlatformStand then hum.PlatformStand = false fix() end
                if hum.Sit then hum.Sit = false fix() end
                if BAD_STATE[hum:GetState()] then
                    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                    fix()
                end
                if not hum.AutoRotate then hum.AutoRotate = true fix() end
                if not hum.EvaluateStateMachine then hum.EvaluateStateMachine = true fix() end
                -- hard freeze: speed / jump forced to ~0
                if goodSpeed and goodSpeed > 1 and hum.WalkSpeed < goodSpeed * 0.25 then
                    hum.WalkSpeed = goodSpeed
                    fix()
                end
                if goodJump and goodJump > 1 and jumpValue() < goodJump * 0.25 then
                    if hum.UseJumpPower then hum.JumpPower = goodJump else hum.JumpHeight = goodJump end
                    fix()
                end
                if now - lastFlag > 0.15 then
                    lastFlag = now
                    clearFlags()
                end
                if now - lastCtl > 0.25 then
                    lastCtl = now
                    if controls then pcall(function() controls:Enable() end) end
                end
                if STOP_ANIMS and animator then
                    for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
                        local n = t.Name .. " " .. (t.Animation and t.Animation.Name or "")
                        if hasWord(n, ANIM_WORDS) then
                            t:Stop(0.1)
                            fix()
                        end
                    end
                end
            else
                -- remember normal speeds (post-fix), last 3 s
                samples[#samples + 1] = { t = now, ws = hum.WalkSpeed, jp = jumpValue() }
                while samples[1] and now - samples[1].t > 3 do table.remove(samples, 1) end
            end
        end
    end

    -- before physics, every frame
    conns[#conns + 1] = RunService.Stepped:Connect(function()
        if not (live() and hum and hum.Parent and hrp and hrp.Parent) then return end
        local now = os.clock()
        if now - lastPoll > 0.1 then
            lastPoll = now
            pollGrab(now)
        end
        for _, f in ipairs(onStep) do f(now) end
    end)
    if lp.Character then task.spawn(bind, lp.Character) end
    conns[#conns + 1] = lp.CharacterAdded:Connect(function(c) task.spawn(bind, c) end)
    table.insert(kx.stops, function()
        for _, c in ipairs(conns) do c:Disconnect() end
        for _, c in ipairs(charConns) do c:Disconnect() end
    end)

    toggle(pageAnti, 0, "Anti Hit Slow", slowOn, function(v) slowOn = v cfg.antiSlow = v save() end)
    toggle(pageAnti, 40, "Anti Knockback", kbOn, function(v) kbOn = v cfg.antiKb = v save() end)
    toggle(pageAnti, 80, "Anti Stun", stunOn, function(v) stunOn = v cfg.antiStun = v save() end)
end

-- floating toggle (separate gui so it survives hiding the hub). touch has no RightShift
local tgui = Instance.new("ScreenGui")
tgui.Name = "KryptxToggle"
tgui.ResetOnSpawn = false
tgui.IgnoreGuiInset = true
tgui.DisplayOrder = 999998
tgui.Parent = pg
env.kryptxToggle = tgui
local fab = Instance.new("TextButton")
fab.AnchorPoint = Vector2.new(.5, .5)
fab.Position = UDim2.fromOffset(34, 130)
fab.Size = UDim2.fromOffset(40, 40)
fab.BackgroundColor3 = A
fab.Text = "K"
fab.Font = Enum.Font.GothamBlack
fab.TextSize = 20
fab.TextColor3 = TEXT
fab.AutoButtonColor = false
fab.Parent = tgui
corner(fab, 20)
local fabStroke = outline(fab)
fabStroke.Thickness = 2
fabStroke.Color = A_HI
pressable(fab)

local shown = true
local function setShown(v)
    shown = v
    tween(fab, .2, {BackgroundColor3 = v and A or RAISED})
    if v then
        panel.Visible = true
        tween(scale, .35, {Scale = eff()})
        tween(panel, .25, {GroupTransparency = 0})
    else
        tween(scale, .2, {Scale = eff() * .92})
        tween(panel, .2, {GroupTransparency = 1})
        task.delay(.2, function() if not shown then panel.Visible = false end end)
    end
end
local fabDrag = drag(fab, fab)
fab.Activated:Connect(function()
    if fabDrag.moved then return end
    setShown(not shown)
end)
close.Activated:Connect(function() setShown(false) end)
table.insert(connections, UIS.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then setShown(not shown) end
end))

-- scale, drag, collapse
drag(head, panel)

minus.Activated:Connect(function() setScale(cfg.scale - .1) end)
plus.Activated:Connect(function() setScale(cfg.scale + .1) end)

local collapsed = false
arrow.Activated:Connect(function()
    collapsed = not collapsed
    tween(arrow, .25, {Rotation = collapsed and -90 or 0})
    tween(body, .2, {GroupTransparency = collapsed and 1 or 0})
    tween(panel, .3, {Size = UDim2.fromOffset(TW, collapsed and HEAD or EXPANDED)})
    if collapsed then
        task.delay(.2, function() if collapsed then body.Visible = false end end)
    else
        body.Visible = true
    end
end)

local cam = workspace.CurrentCamera
if cam then
    table.insert(connections, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        if shown then scale.Scale = eff() end
    end))
end

-- motion: spinning border, travelling header light, pulsing glows, floating sparks
do
    local RunService = game:GetService("RunService")
    local sparks = Instance.new("Frame")
    sparks.BackgroundTransparency = 1
    sparks.BorderSizePixel = 0
    sparks.Active = false
    sparks.ZIndex = 20
    sparks.Size = UDim2.fromScale(1, 1)
    sparks.Parent = panel
    local motes = {}
    for k = 1, 20 do
        local sz = math.random(2, 4)
        local f = Instance.new("Frame")
        f.ZIndex = 20
        f.Size = UDim2.fromOffset(sz, sz)
        f.BackgroundColor3 = (k % 3 == 0) and Color3.new(1, 1, 1) or A_HI
        f.BackgroundTransparency = .55 + math.random() * .35
        f.BorderSizePixel = 0
        f.Parent = sparks
        corner(f, 4)
        motes[k] = {f = f, x = math.random(0, TW), y = math.random(0, EXPANDED), sp = math.random(8, 22), ph = math.random() * 6, amp = math.random(3, 8)}
    end
    local t0 = os.clock()
    table.insert(connections, RunService.Heartbeat:Connect(function(dt)
        dt = math.min(dt, .1)
        local t = os.clock() - t0
        local pulse = .5 + .5 * math.sin(t * 2.2)
        fabStroke.Transparency = .1 + .5 * pulse
        if not shown then return end
        strokeGrad.Rotation = (t * 40) % 360
        lineGrad.Offset = Vector2.new(math.sin(t * 1.1) * .5, 0)
        logoStroke.Transparency = .1 + .5 * pulse
        if not collapsed then
            for _, m in ipairs(motes) do
                m.y -= m.sp * dt
                if m.y < -4 then m.y = EXPANDED + 4 m.x = math.random(0, TW) end
                m.f.Position = UDim2.fromOffset(m.x + math.sin(t * .8 + m.ph) * m.amp, m.y)
            end
        end
    end))
end

selectTab("Combat", true)

-- intro
tween(panel, .35, {GroupTransparency = 0})
tween(scale, .45, {Scale = eff()})

-- cleanup for re-execute: kills Parts 2-9 too (they check kx.token)
env.kryptxStop = function()
    kx.token = nil
    for _, f in ipairs(kx.stops) do pcall(f) end
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    pcall(function()
        tween(scale, .2, {Scale = eff() * .92})
        tween(panel, .2, {GroupTransparency = 1})
    end)
    task.delay(.25, function()
        pcall(function() gui:Destroy() end)
        pcall(function() tgui:Destroy() end)
    end)
end
end

-- KryptxHub PART 2/9: Paper ESP/TP + Bunker. Run after Part 1.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer
local env = getgenv and getgenv() or _G
local kx = env.kx
if not (kx and kx.token) then warn("KryptxHub: run Part 1 first") return end
local token = kx.token
local function live() return kx.token == token end

local ui, cfg, save, info, gui = kx.ui, kx.cfg, kx.save, kx.info, kx.gui
local pages, row, toggle, pill, tween, setDot = ui.pages, ui.row, ui.toggle, ui.pill, ui.tween, ui.setDot
local RW = ui.RW
local A, GREEN, GREY = ui.col.A, ui.col.GREEN, ui.col.GREY

if type(cfg.spot) == "table" and cfg.spot.x then
    env.paperBunker = Vector3.new(cfg.spot.x, cfg.spot.y, cfg.spot.z)
end

local P = {} -- callbacks, filled in below

-- Paper tab
local pagePaper = pages.Paper
toggle(pagePaper,0,"Paper ESP",cfg.esp,function(v) P.setEsp(v) end)
toggle(pagePaper,40,"Fly Mode",cfg.fly,function(v) P.setFly(v) end)
local paperRow = row(pagePaper,80,"Next Paper")
local tpBtn = pill(paperRow,"TP NEXT",RW-90,80,GREEN,function() P.press("paper") end)

-- Bunker tab
local pageBunker = pages.Bunker
local bunkerRow = row(pageBunker,0,"Go to Bunker")
local bunkerBtn = pill(bunkerRow,"BUNKER",RW-90,80,GREEN,function() P.press("bunker") end)
local spotRow = row(pageBunker,40,"Saved Spot")
pill(spotRow,"SAVE",RW-136,60,GREEN,function() P.saveSpot() end)
pill(spotRow,"CLEAR",RW-70,60,GREY,function() P.clearSpot() end)

do
    local SPEED = 44   -- studs/s. >=55 got rolled back on arrival, ~41-52 stuck
    local MIN_SPEED = 20
    local MAX_SPEED = 60
    local capSpeed = 47
    local FLY_UP = 40
    local MAX_DIST = 2500
    local SETTLE = 0.1
    local busy, cancel, espOn, fly = false, false, cfg.esp, cfg.fly
    local marks, papers, visited = {}, {}, {}
    local lastSnaps, runStart = 0, 0

    local function v3(v) return string.format("%.1f, %.1f, %.1f", v.X, v.Y, v.Z) end
    local function clean(l)
        return (l.Text:gsub("<[^>]+>", ""):gsub("%s", ""))
    end
    local function root()
        return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    end
    local function humanoid()
        return lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
    end
    local function isPlayerPart(o)
        local m = o:FindFirstAncestorOfClass("Model")
        while m do
            if Players:GetPlayerFromCharacter(m) then return true end
            m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
        end
        return false
    end

    -- papers
    local function findPapers()
        local all = {}
        for _, o in workspace:GetDescendants() do
            if o:IsA("TextLabel") then
                local g = o:FindFirstAncestorWhichIsA("SurfaceGui") or o:FindFirstAncestorWhichIsA("BillboardGui")
                local part = g and (g.Adornee or g.Parent)
                if part and part:IsA("BasePart") and clean(o):match("^%d$") and not isPlayerPart(part) then
                    local normal
                    if g:IsA("SurfaceGui") then
                        normal = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(g.Face))
                    end
                    all[#all + 1] = { part = part, digit = clean(o), normal = normal }
                end
            end
        end
        local out = {}
        for i, a in all do
            local n = 0
            for j, b in all do
                if i ~= j and (a.part.Position - b.part.Position).Magnitude <= 8 then n += 1 end
            end
            local s = a.part.Size
            if n <= 1 and math.max(s.X, s.Y, s.Z) >= 1.2 then out[#out + 1] = a end
        end
        return out
    end

    -- ESP
    local function makeMark(part)
        local h = Instance.new("Highlight")
        h.Adornee = part
        h.FillColor = Color3.fromRGB(255, 220, 60)
        h.FillTransparency = 0.45
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = gui
        local b = Instance.new("BillboardGui")
        b.Adornee = part
        b.AlwaysOnTop = true
        b.Size = UDim2.fromOffset(130, 36)
        b.StudsOffset = Vector3.new(0, 2.5, 0)
        b.Parent = gui
        local l = Instance.new("TextLabel")
        l.Size = UDim2.fromScale(1, 1)
        l.BackgroundTransparency = 1
        l.TextColor3 = Color3.fromRGB(255, 235, 90)
        l.TextStrokeTransparency = 0
        l.Font = Enum.Font.GothamBold
        l.TextSize = 16
        l.Parent = b
        return { h = h, b = b, l = l }
    end

    local function clearMarks(keep)
        for part, mk in pairs(marks) do
            if not keep or not keep[part] then
                mk.h:Destroy()
                mk.b:Destroy()
                marks[part] = nil
            end
        end
    end

    task.spawn(function()
        local last = 0
        while live() do
            task.wait(0.5)
            pcall(function()
                local cam = workspace.CurrentCamera
                if os.clock() - last > 3 and not busy then
                    papers = findPapers()
                    last = os.clock()
                end
                if not espOn or not cam then
                    clearMarks(nil)
                else
                    local keep = {}
                    for _, p in papers do
                        if p.part.Parent then
                            keep[p.part] = true
                            marks[p.part] = marks[p.part] or makeMark(p.part)
                            local d = (p.part.Position - cam.CFrame.Position).Magnitude
                            marks[p.part].l.Text = "[" .. p.digit .. "]  " .. math.floor(d) .. "m"
                        end
                    end
                    clearMarks(keep)
                end
            end)
        end
    end)

    -- ground
    local function groundAt(x, y, z, reach)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { lp.Character }
        params.RespectCanCollide = true
        return workspace:Raycast(Vector3.new(x, y, z), Vector3.new(0, -(reach or 60), 0), params)
    end

    local function standHeight()
        local hum, hrp = humanoid(), root()
        return (hum and hum.HipHeight or 2) + (hrp and hrp.Size.Y / 2 or 1) + 0.3
    end

    -- mover: stepped, self-tuning. on a snap-back it slows down and resumes from where it is
    local function moveTo(target, timeout)
        local char, hum, hrp = lp.Character, humanoid(), root()
        if not (char and hum and hrp) then return false, "no character" end
        local rot = hrp.CFrame - hrp.CFrame.Position

        local legs
        if fly then
            local cruise = math.max(hrp.Position.Y, target.Y) + FLY_UP
            local up = hrp.Position + Vector3.new(0, FLY_UP, 0)
            legs = { up, Vector3.new(target.X, cruise, target.Z), target }
        else
            legs = { target }
        end

        hum.PlatformStand = true
        local t0, expected, snaps = os.clock(), nil, 0
        local ramp = t0
        local why
        for li, wp in legs do
            while live() and not cancel do
                hrp = root()
                if not hrp then why = "character gone" break end
                local pos = hrp.Position
                if expected and (pos - expected).Magnitude > 15 then
                    snaps += 1
                    SPEED = math.max(MIN_SPEED, SPEED * 0.75)
                    capSpeed = SPEED
                    env.paperSpeed, env.paperCap = SPEED, capSpeed
                    expected, ramp = nil, os.clock()
                    info.Text = "pulled back, slowing to " .. math.floor(SPEED)
                    if snaps >= 8 then why = "server keeps pulling you back" break end
                    task.wait(0.25)
                    continue
                end
                local delta = wp - pos
                if delta.Magnitude < 1.5 then break end
                local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
                local spd = SPEED * math.clamp(0.25 + (os.clock() - ramp) / 0.3, 0.25, 1)
                if li == #legs then spd = spd * math.clamp(delta.Magnitude / 10, 0.3, 1) end
                expected = pos + delta.Unit * math.min(spd * dt, delta.Magnitude)
                hrp.CFrame = CFrame.new(expected) * rot
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                if os.clock() - t0 > (timeout or 60) then why = "timeout" break end
            end
            if why or cancel or not live() then break end
        end
        hum = humanoid()
        if hum then hum.PlatformStand = false end
        lastSnaps = snaps
        return why == nil and not cancel, why
    end

    local function walkTo(target)
        local hum, hrp = humanoid(), root()
        if not (hum and hrp) then return false end
        hum:MoveTo(target)
        local t0 = os.clock()
        while live() and not cancel and os.clock() - t0 < 20 and (hrp.Position - target).Magnitude >= 4 do
            task.wait(0.15)
            hrp = root()
            if not hrp then return false end
            if os.clock() - t0 > 2 and hum.MoveDirection.Magnitude == 0 then hum:MoveTo(target) end
        end
        if cancel then
            local h2, r2 = humanoid(), root()
            if h2 and r2 then h2:MoveTo(r2.Position) end
            return false
        end
        return hrp ~= nil and (hrp.Position - target).Magnitude < 8
    end

    local function go(target)
        local okm, why = moveTo(target)
        if okm then
            if lastSnaps == 0 then
                SPEED = math.min(capSpeed, MAX_SPEED, SPEED * 1.05)
                env.paperSpeed = SPEED
            end
            return true
        end
        if cancel or not live() then return false end
        info.Text = "move failed: " .. tostring(why) .. "\nwalking"
        return walkTo(target)
    end

    local function standPoints(paper)
        local p = paper.part.Position
        local flat = paper.normal and Vector3.new(paper.normal.X, 0, paper.normal.Z)
        if not flat or flat.Magnitude < 0.3 then
            local me = root().Position
            flat = Vector3.new(me.X - p.X, 0, me.Z - p.Z)
            if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, 1) end
        end
        flat = flat.Unit

        local pts, h = {}, standHeight()
        for _, off in { flat * 3, flat * 5, -flat * 3, flat * 1.5 } do
            local x, z = p.X + off.X, p.Z + off.Z
            local hit = groundAt(x, p.Y + 4, z, 40)
            if hit then pts[#pts + 1] = hit.Position + Vector3.new(0, h, 0) end
        end
        return pts
    end

    local function facePaper(paper)
        local r = root()
        if r then
            local p = paper.part.Position
            r.CFrame = CFrame.lookAt(r.Position, Vector3.new(p.X, r.Position.Y, p.Z))
        end
    end

    local function nearest()
        local hrp = root()
        if not hrp then return nil end
        local function pickNear()
            local best, bd
            for _, p in papers do
                if p.part.Parent and not visited[p.part] then
                    local d = (p.part.Position - hrp.Position).Magnitude
                    if d <= MAX_DIST and (not bd or d < bd) then best, bd = p, d end
                end
            end
            return best
        end
        local b = pickNear()
        if not b and next(visited) ~= nil then
            visited = {}   -- went through all of them, start the cycle again
            b = pickNear()
        end
        return b
    end

    -- shared "go there, verify arrival, retry slower once"
    local function travel(pt, name, onArrive)
        for try = 1, 2 do
            if cancel or not live() then break end
            info.Text = "going to " .. name .. " at " .. math.floor(SPEED)
            if not go(pt) then break end
            task.wait(SETTLE)
            local r = root()
            if r and (r.Position - pt).Magnitude <= 12 then
                if onArrive then onArrive() end
                info.Text = "at " .. name
                return
            end
            SPEED = math.max(MIN_SPEED, SPEED * 0.75)
            capSpeed = SPEED
            env.paperSpeed, env.paperCap = SPEED, capSpeed
        end
        info.Text = cancel and "stopped" or ("couldn't reach " .. name)
    end

    local function paperJob()
        papers = findPapers()
        local paper = nearest()
        if not paper then info.Text = "no papers found" return end
        local pts = standPoints(paper)
        if #pts == 0 then
            visited[paper.part] = true
            info.Text = "no solid ground next to [" .. paper.digit .. "]"
            return
        end
        travel(pts[1], "[" .. paper.digit .. "]", function()
            facePaper(paper)
            visited[paper.part] = true
        end)
    end

    -- bunker: saved spot first, else the shallowest object named like "bunker"
    local function findBunker()
        if typeof(env.paperBunker) == "Vector3" then return env.paperBunker, "saved spot" end
        local best, bd
        for _, o in workspace:GetDescendants() do
            if (o:IsA("Model") or o:IsA("BasePart")) and o.Name:lower():find("bunker") and not isPlayerPart(o) then
                local depth, c = 0, o
                while c.Parent do depth += 1 c = c.Parent end
                if o:IsA("Model") then depth -= 0.5 end
                if not bd or depth < bd then best, bd = o, depth end
            end
        end
        if not best then return nil end
        local pos = best:IsA("Model") and best:GetPivot().Position or best.Position
        return pos, best:GetFullName()
    end

    local function bunkerJob()
        local pos, what = findBunker()
        if not pos then
            info.Text = "no bunker found"
            return
        end
        local pt = pos
        if what ~= "saved spot" then
            local hit = groundAt(pos.X, pos.Y + 3, pos.Z, 40)
            pt = (hit and hit.Position or pos) + Vector3.new(0, standHeight(), 0)
        end
        travel(pt, "bunker")
    end

    local function requestStop()
        cancel = true
        info.Text = "stopping..."
        local hum, hrp = humanoid(), root()
        if hum then
            hum.PlatformStand = false
            if hrp then hum:MoveTo(hrp.Position) end
        end
    end

    local function refreshBtn()
        tpBtn.Text = busy and "STOP" or "TP NEXT"
        bunkerBtn.Text = busy and "STOP" or "BUNKER"
        setDot(busy)
        tween(tpBtn,.2,{BackgroundColor3 = busy and A or GREEN})
        tween(bunkerBtn,.2,{BackgroundColor3 = busy and A or GREEN})
    end

    local function startRun(job)
        busy, cancel, runStart = true, false, os.clock()
        refreshBtn()
        task.spawn(function()
            local okr, e = pcall(job)
            if not okr then info.Text = "run error: " .. tostring(e) end
            local hum = humanoid()
            if hum then hum.PlatformStand = false end
            busy, cancel = false, false
            refreshBtn()
        end)
    end

    -- one tap starts. taps in the first 0.8s are ignored, after that a tap stops
    local function press(job)
        if busy then
            if os.clock() - runStart > 0.8 then requestStop() end
        else
            startRun(job)
        end
    end

    P.setEsp = function(v) espOn = v cfg.esp = v save() end
    P.setFly = function(v) fly = v cfg.fly = v save() end
    P.press = function(which) press(which == "bunker" and bunkerJob or paperJob) end
    P.saveSpot = function()
        local r = root()
        if r then
            env.paperBunker = r.Position
            cfg.spot = {x = r.Position.X, y = r.Position.Y, z = r.Position.Z}
            save()
            info.Text = "spot saved: " .. v3(r.Position)
        else
            info.Text = "no character"
        end
    end
    P.clearSpot = function()
        env.paperBunker = nil
        cfg.spot = nil
        save()
        info.Text = "saved spot cleared"
    end

    -- Part 1's cleanup calls this
    table.insert(kx.stops, function()
        cancel = true
        local hum = humanoid()
        if hum then hum.PlatformStand = false end
        clearMarks(nil)
    end)
end


-- KryptxHub PART 3/9: Bank balance + Server Hop + Farm tab. Run after Part 1.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
local kx = env.kx
if not (kx and kx.token) then warn("KryptxHub: run Part 1 first") return end
local token = kx.token
local function live() return kx.token == token end

local ui, cfg, save, info, gui, connections = kx.ui, kx.cfg, kx.save, kx.info, kx.gui, kx.connections
local pages, row, toggle, pill, label, tween = ui.pages, ui.row, ui.toggle, ui.pill, ui.label, ui.tween
local RW, RH, col = ui.RW, ui.RH, ui.col
local A, GREEN, MUTED, TEXT, MONEY, LOSS = col.A, col.GREEN, col.MUTED, col.TEXT, col.MONEY, col.LOSS
local RAISED = Color3.fromRGB(46,46,46)

local function isPress(i)
    return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
end

-- Bank tab: balance from player attributes / values / on-screen labels
do
    local pageBank = pages.Bank
    local function bigRow(y,title,color,size)
        local r = row(pageBank,y,title)
        local v = label(r,"?",UDim2.fromOffset(100,0),UDim2.fromOffset(160,RH),size,color)
        v.TextXAlignment = Enum.TextXAlignment.Right
        v.Font = Enum.Font.GothamBold
        return v
    end
    local amount = bigRow(0,"Balance",TEXT,15)
    local chg = bigRow(40,"Last Change",MUTED,13)
    local net = bigRow(80,"Session",MUTED,13)
    amount.Text, chg.Text, net.Text = "searching...", "-", "-"

    local function fmt(n)
        local neg = n < 0
        local s = tostring(math.floor(math.abs(n)))
        s = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
        return (neg and "-$" or "$") .. s
    end
    local function parse(s)
        s = tostring(s):gsub("<[^>]+>", ""):gsub(",", "")
        local num, suf = s:match("(%d+%.?%d*)%s*([KkMmBb]?)")
        num = tonumber(num)
        if not num then return nil end
        local mult = ({ k = 1e3, m = 1e6, b = 1e9 })[suf:lower()] or 1
        return math.floor(num * mult)
    end
    local function nameMatch(n)
        n = n:lower()
        return n:find("bank") or n:find("saving")
    end

    -- floating pill (separate gui, stays visible when the hub is hidden)
    local bankGui = Instance.new("ScreenGui")
    bankGui.Name = "KryptxBank"
    bankGui.ResetOnSpawn = false
    bankGui.IgnoreGuiInset = true
    bankGui.DisplayOrder = 999997
    bankGui.Enabled = cfg.bankPill == true
    bankGui.Parent = pg

    local CW, CH = 112, 24
    local card = Instance.new("Frame")
    card.Size = UDim2.fromOffset(CW, CH)
    card.BackgroundColor3 = Color3.fromRGB(21, 21, 21)
    card.BackgroundTransparency = 0.12
    card.BorderSizePixel = 0
    card.Active = true
    card.Parent = bankGui
    Instance.new("UICorner", card).CornerRadius = UDim.new(1, 0)
    local cstroke = Instance.new("UIStroke", card)
    cstroke.Color = MONEY
    cstroke.Transparency = 0.4
    local coin = Instance.new("TextLabel")
    coin.Size = UDim2.fromOffset(16, 16)
    coin.Position = UDim2.fromOffset(4, 4)
    coin.BackgroundColor3 = MONEY
    coin.BorderSizePixel = 0
    coin.Text = "$"
    coin.Font = Enum.Font.GothamBlack
    coin.TextSize = 11
    coin.TextColor3 = Color3.fromRGB(8, 60, 32)
    coin.Parent = card
    Instance.new("UICorner", coin).CornerRadius = UDim.new(1, 0)
    local cardAmt = Instance.new("TextLabel")
    cardAmt.Position = UDim2.fromOffset(24, 0)
    cardAmt.Size = UDim2.new(1, -30, 1, 0)
    cardAmt.BackgroundTransparency = 1
    cardAmt.Text = "?"
    cardAmt.Font = Enum.Font.GothamBold
    cardAmt.TextColor3 = Color3.fromRGB(240, 255, 246)
    cardAmt.TextXAlignment = Enum.TextXAlignment.Left
    cardAmt.TextScaled = true
    cardAmt.Parent = card
    local cap = Instance.new("UITextSizeConstraint", cardAmt)
    cap.MaxTextSize = 13
    cap.MinTextSize = 7

    local function viewport()
        local cam = workspace.CurrentCamera
        return cam and cam.ViewportSize or Vector2.new(800, 600)
    end
    local function place(x, y)
        local vp = viewport()
        x = math.clamp(x, 2, math.max(2, vp.X - CW - 2))
        y = math.clamp(y, 2, math.max(2, vp.Y - CH - 2))
        card.Position = UDim2.fromOffset(x, y)
        env.bankPos = { x, y }
    end
    do
        local vp = viewport()
        local p = env.bankPos or { vp.X - CW - 12, 64 }
        place(p[1], p[2])
    end
    local dragging, dragInput, dragStart, sx, sy
    card.InputBegan:Connect(function(i)
        if isPress(i) then
            dragging, dragInput, dragStart = true, i, i.Position
            sx, sy = card.AbsolutePosition.X, card.AbsolutePosition.Y
        end
    end)
    table.insert(connections, UIS.InputChanged:Connect(function(i)
        if not dragging then return end
        local mouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if i == dragInput or mouse then
            local d = i.Position - dragStart
            place(sx + d.X, sy + d.Y)
        end
    end))
    table.insert(connections, UIS.InputEnded:Connect(function(i)
        if dragging and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then dragging = false end
    end))

    -- returns value, source description
    local function scan()
        for k, v in lp:GetAttributes() do
            if nameMatch(k) and type(v) == "number" then return v, "attribute " .. k end
        end
        for _, o in lp:GetDescendants() do
            if nameMatch(o.Name) then
                if o:IsA("IntValue") or o:IsA("NumberValue") then return o.Value, "value " .. o.Name end
                if o:IsA("StringValue") then
                    local n = parse(o.Value)
                    if n then return n, "value " .. o.Name end
                end
            end
        end
        for _, o in pg:GetDescendants() do
            if o:IsA("TextLabel") and not o:IsDescendantOf(gui) and not o:IsDescendantOf(bankGui) then
                local t = o.Text:gsub("<[^>]+>", "")
                if nameMatch(t) and t:find("%d") then
                    local n = parse((t:gsub("^[^%d]*", "")))
                    if n then return n, "label '" .. t:sub(1, 20) .. "'" end
                elseif nameMatch(o.Name) and t:find("%d") then
                    local n = parse(t)
                    if n then return n, "label " .. o.Name end
                end
            end
        end
    end

    local function setAmount(v)
        local s = fmt(v)
        amount.Text = s
        cardAmt.Text = s
    end
    local counter = Instance.new("NumberValue")
    counter.Parent = gui
    counter.Changed:Connect(function(v) setAmount(v) end)
    local function signed(d)
        return (d >= 0 and "+" or "-") .. fmt(math.abs(d)), d >= 0 and MONEY or LOSS
    end

    toggle(pageBank,120,"Floating Display",cfg.bankPill == true,function(v)
        cfg.bankPill = v
        bankGui.Enabled = v
        save()
    end)

    task.spawn(function()
        local last, first, misses = nil, nil, 0
        while live() do
            if gui.Enabled or bankGui.Enabled then
                local okb, v, src = pcall(scan)
                if okb and v then
                    misses = 0
                    if last == nil then
                        first = v
                        counter.Value = v
                        setAmount(v) -- direct set: Changed won't fire when the value is 0
                        info.Text = "bank: " .. tostring(src)
                    elseif v ~= last then
                        chg.Text, chg.TextColor3 = signed(v - last)
                        cstroke.Color = v > last and MONEY or LOSS
                        task.delay(.6, function() cstroke.Color = MONEY end)
                        tween(counter,.5,{Value = v})
                    end
                    if v ~= first then net.Text, net.TextColor3 = signed(v - first) end
                    last = v
                else
                    misses += 1
                    if last == nil and misses >= 3 then
                        amount.Text, cardAmt.Text = "not found", "?"
                    end
                end
            end
            task.wait(1)
        end
    end)

    table.insert(kx.stops, function() pcall(function() bankGui:Destroy() end) end)
end

-- Hop tab: Server Hop with Fewest / Random modes
do
    local MIN_PLAYERS, PAGES = 1, 5
    local pageHop = pages.Farm
    local busy, tried = false, {}
    local mode = cfg.hopMode == "random" and "random" or "fewest"

    local function http(url)
        local okh, res = pcall(function() return game:HttpGet(url) end)
        if okh and res and res ~= "" then return res end
        local req = (syn and syn.request) or http_request or request
        if req then
            local okr, r = pcall(req, { Url = url, Method = "GET" })
            if okr and r and r.Body then return r.Body end
        end
    end
    local function page(cursor)
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId
            .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"
            .. (cursor and ("&cursor=" .. cursor) or "")
        local body = http(url)
        if not body then return nil end
        local okj, data = pcall(HttpService.JSONDecode, HttpService, body)
        if not okj or type(data) ~= "table" or not data.data then return nil end
        return data
    end
    local function usable(s)
        return s.id ~= game.JobId and not tried[s.id]
            and s.playing and s.maxPlayers and s.playing < s.maxPlayers
            and s.playing >= MIN_PLAYERS
    end
    -- best server for the current mode, or nil + reason
    local function pickServer()
        local pool, cursor = {}, nil
        for p = 1, PAGES do
            info.Text = "searching page " .. p .. " (" .. mode .. ")..."
            local data = page(cursor)
            if not data then return nil, (#pool > 0) and nil or "request failed / rate limited, wait 10s" end
            for _, s in data.data do
                if usable(s) then pool[#pool + 1] = s end
            end
            if mode == "fewest" and #pool > 0 then break end -- Asc order: first hit is the emptiest
            cursor = data.nextPageCursor
            if not cursor then break end
        end
        if #pool == 0 then return nil, "no servers found" end
        if mode == "fewest" then
            table.sort(pool, function(a, b) return a.playing < b.playing end)
            return pool[1]
        end
        return pool[math.random(#pool)]
    end
    -- Auto Exec: after a hop the script re-runs itself from its own copy in the workspace.
    -- The wrapper at the bottom/top of this file writes that copy (same name as SELF_FILE).
    local SELF_FILE = "KryptxHub.lua"
    local queueTp = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    local STATE_FILE = "KryptxHub_state.json"
    local hopState = function() return false end -- set below, once Auto Hop's own state exists
    local queued = false
    local function queueExec()
        if cfg.autoExec == false then return end
        -- state for the next server: whatever is on right now (rewritten on every hop attempt)
        if writefile then
            local a = env.cashApi
            pcall(writefile, STATE_FILE, HttpService:JSONEncode({
                farm = (a and a.isOn()) and true or false,
                hop = hopState() and true or false,
            }))
        end
        if queued then return end
        if not queueTp then info.Text = "auto exec: executor has no queue_on_teleport" return end
        if not (isfile and isfile(SELF_FILE)) then
            info.Text = "auto exec: " .. SELF_FILE .. " missing in workspace"
            return
        end
        local src = ("if not game:IsLoaded() then game.Loaded:Wait() end; task.wait(2); local E = getgenv and getgenv() or _G; E.KX_RESUME = true; loadstring(readfile(%q))()")
            :format(SELF_FILE)
        if pcall(queueTp, src) then queued = true end
    end
    local function hop()
        if busy then return end
        busy = true
        local s, why = pickServer()
        if not s then
            info.Text = why or "nothing to join"
            busy = false
            return
        end
        tried[s.id] = true
        queueExec()
        info.Text = "joining server with " .. s.playing .. "/" .. s.maxPlayers .. "..."
        local okt, et = pcall(TeleportService.TeleportToPlaceInstance, TeleportService, game.PlaceId, s.id, lp)
        if not okt then
            info.Text = "teleport error: " .. tostring(et)
            busy = false
        end
    end
    table.insert(connections,TeleportService.TeleportInitFailed:Connect(function(_, result)
        if not live() then return end
        info.Text = "failed (" .. tostring(result) .. "), trying another..."
        busy = false
        task.wait(1)
        hop()
    end))

    table.insert(connections,lp.OnTeleport:Connect(function(st)
        if st == Enum.TeleportState.Started then queueExec() end
    end))

    -- Hop Now row: mode (tap to switch FEWEST / RANDOM) + HOP
    local hopRow = row(pageHop,120,"Hop Now")
    local modeBtn
    modeBtn = pill(hopRow,mode == "random" and "RANDOM" or "FEWEST",RW-150,68,RAISED,function()
        mode = mode == "fewest" and "random" or "fewest"
        cfg.hopMode = mode
        modeBtn.Text = mode == "random" and "RANDOM" or "FEWEST"
        save()
    end)
    pill(hopRow,"HOP",RW-76,66,GREEN,function() hop() end)

    -- Auto Hop (from FIT_CashHop): hop when no vault cash for 15s. Fight in a Town only.
    -- reuses hop() above, so the FEWEST / RANDOM mode and the retry-on-failure apply here too
    local CASH_PLACE, CONFIRM, SCAN, COOLDOWN = 8839087061, 15, 2, 20
    local CollectionService = game:GetService("CollectionService")
    -- fresh run in a game session: Auto Hop and Auto Farm start OFF.
    -- after an auto-exec hop they come back exactly as they were before it.
    local resume
    if env.KX_RESUME == true then
        env.KX_RESUME = nil
        local okr, raw = pcall(function() return isfile and isfile(STATE_FILE) and readfile(STATE_FILE) end)
        if okr and raw then
            local okj, data = pcall(HttpService.JSONDecode, HttpService, raw)
            if okj and type(data) == "table" then resume = data end
        end
    end
    env.KX_STATE = resume
    local cashOn = resume ~= nil and resume.hop == true and game.PlaceId == CASH_PLACE
    cfg.cashHop = cashOn
    hopState = function() return cashOn end
    local emptySince, lastHop, lastMsg = nil, -COOLDOWN, ""
    local function say(m)
        if m ~= lastMsg then lastMsg = m info.Text = m end
    end
    local function isCash(o)
        return o:IsA("BasePart") and o:IsDescendantOf(workspace) and type(o:GetAttribute("Bundle")) == "number"
    end
    local function cashExists()
        for _, o in ipairs(CollectionService:GetTagged("VaultCash")) do
            if isCash(o) then return true end
        end
        local f = workspace:FindFirstChild("VaultCash")
        if f then
            for _, o in ipairs(f:GetDescendants()) do
                if isCash(o) then return true end
            end
        end
        return false
    end
    local setCash, cashLbl
    cashLbl, setCash = toggle(pageHop,80,"Auto Hop",cashOn,function(v)
        if v and game.PlaceId ~= CASH_PLACE then
            info.Text = "auto hop: Fight in a Town only"
            setCash(false)
            return
        end
        cashOn, emptySince, lastMsg = v, nil, ""
        cfg.cashHop = v
        save()
        say(v and "auto hop on, watching for vault cash" or "auto hop off")
    end)
    local execBtn
    local function paintExec()
        local on = cfg.autoExec ~= false
        execBtn.Text = on and "EXEC: ON" or "EXEC: OFF"
        execBtn.BackgroundColor3 = on and GREEN or RAISED
    end
    execBtn = pill(cashLbl.Parent,"EXEC: ON",92,70,GREEN,function()
        cfg.autoExec = not (cfg.autoExec ~= false)
        if not cfg.autoExec and queued and clear_teleport_queue then
            pcall(clear_teleport_queue)
            queued = false
        end
        save()
        paintExec()
        info.Text = cfg.autoExec and "auto exec on: script reloads after a hop" or "auto exec off"
    end)
    paintExec()
    task.spawn(function()
        if not game:IsLoaded() then game.Loaded:Wait() end
        if not lp.Character then lp.CharacterAdded:Wait() end
        while live() do
            if cashOn and not busy then
                local okc, found = pcall(cashExists)
                if not okc then
                    emptySince = nil
                    say("cash scan error, retrying")
                elseif found then
                    emptySince = nil
                    say("cash detected, staying")
                else
                    emptySince = emptySince or os.clock()
                    local left = CONFIRM - (os.clock() - emptySince)
                    if left > 0 then
                        say(("no cash, hopping in %d s"):format(math.ceil(left)))
                    elseif os.clock() - lastHop >= COOLDOWN then
                        say("no cash for 15s, hopping")
                        lastHop, emptySince = os.clock(), nil
                        hop()
                        lastMsg = ""
                    end
                end
            end
            task.wait(SCAN)
        end
    end)
end

-- Farm tab: drives the AutoFarm (Parts 5-9) through env.cashApi
do
    local pageFarm = pages.Farm
    local function api() return env.cashApi end
    local function need()
        if api() then return true end
        info.Text = "run AutoFarm parts 5-9 first"
        return false
    end
    local setFarm, setHide
    local _
    _, setFarm = toggle(pageFarm,0,"Auto Farm",false,function(v)
        if need() then api().setOn(v) else setFarm(false) end
    end)
    _, setHide = toggle(pageFarm,40,"Hide Search",true,function(v)
        if need() then api().setHide(v) else setHide(true) end
    end)
    -- after an auto-exec hop: Auto Farm comes back only if it was on before the hop
    task.spawn(function()
        local st = env.KX_STATE
        env.KX_STATE = nil
        if not (st and st.farm == true) then return end
        local t0 = os.clock()
        while live() and not env.cashApi and os.clock() - t0 < 30 do task.wait(.25) end
        if not (live() and env.cashApi) then return end
        if not lp.Character then lp.CharacterAdded:Wait() end
        task.wait(3)
        if live() and env.cashApi then env.cashApi.setOn(true) end
    end)
    -- keep the switches in step with the farm (its own panel / hotkeys can change them too)
    task.spawn(function()
        local seen, lastOn, lastHide
        while live() do
            local a = api()
            if a then
                if not seen then seen = true a.showPanel(false) end
                local o, h = a.isOn(), a.isHide()
                if o ~= lastOn then lastOn = o setFarm(o) end
                if h ~= lastHide then lastHide = h setHide(h) end
            else
                seen = false
            end
            task.wait(.5)
        end
    end)
end

-- KryptxHub PART 4/9: Auto Dodge + Auto Loot + Head Aim. Run after Parts 1, 2, 3.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Stats = game:GetService("Stats")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local env = getgenv and getgenv() or _G
local kx = env.kx
if not (kx and kx.token) then warn("KryptxHub: run Part 1 first") return end
local token = kx.token
local connections = kx.connections
local function live() return kx.token == token end

-- Smart Dodge: active only while more than 2 other players (kx.smartMin = 3) are within kx.smartRange studs.
-- while active it dodges ~97% of incoming swings, even if Auto Dodge itself is off.
local SMART_ACC = .97
local crowdAt, crowdOn = 0, false
local function crowded()
    local now = os.clock()
    if now - crowdAt < .1 then return crowdOn end
    crowdAt = now
    local own = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local n = 0
    if own then
        for _, p in Players:GetPlayers() do
            local ch = p ~= lp and p.Character
            local r = ch and ch:FindFirstChild("HumanoidRootPart")
            local h = ch and ch:FindFirstChildOfClass("Humanoid")
            if r and h and h.Health > 0 and (r.Position - own.Position).Magnitude <= kx.smartRange then n += 1 end
        end
    end
    crowdOn = n >= kx.smartMin
    return crowdOn
end
local function smartOn() return kx.smart and crowded() end
local function dodgeOn() return kx.enabled or smartOn() end

-- accuracy as a shuffle bag: exactly round(chance*20) dodges per 20 in-range swings
local bag, bagAcc = {}, nil
local function roll()
    if smartOn() then return math.random() < SMART_ACC end
    if bagAcc ~= kx.chance or #bag == 0 then
        bagAcc = kx.chance
        bag = {}
        local hits = math.floor(kx.chance * 20 + .5)
        for i = 1, 20 do bag[i] = i <= hits end
        for i = 20, 2, -1 do
            local j = math.random(i)
            bag[i], bag[j] = bag[j], bag[i]
        end
    end
    return table.remove(bag)
end
-- timing error shrinks as accuracy rises (95% ~ +-17ms, 60% ~ +-52ms)
local function jitter()
    return (math.random() * 2 - 1) * (.012 + (1 - (smartOn() and SMART_ACC or kx.chance)) * .1)
end

local function packets()
    local shared = RS:FindFirstChild("Shared")
    local ok, result = pcall(function() return require(shared:FindFirstChild("Packets")) end)
    if ok and type(result) == "table" and result.CombatSwung then return result end
    local codec = RS:FindFirstChild("CharacterCodec", true)
    for _, module in codec and codec.Parent:GetChildren() or {} do
        if module:IsA("ModuleScript") and module ~= codec and module.Name ~= "Config" then
            local good, value = pcall(require, module)
            if good and type(value) == "table" and value.CombatSwung then return value end
        end
    end
end

-- Auto Dodge: only for the expected game modules.
task.spawn(function()
    local dodgeLabel = kx.dodgeLabel
    local shared = RS:WaitForChild("Shared",10)
    local playerScripts = lp:WaitForChild("PlayerScripts")
    local client = playerScripts:WaitForChild("Client",10)
    local ctl = client and client:WaitForChild("Controllers",10)
    if not shared or not ctl then dodgeLabel.Text="Auto Dodge (N/A)" return end
    local styles = require(shared:WaitForChild("Styles"))
    local config = require(shared:WaitForChild("Config"))
    local ok,data = pcall(function() return require(shared:FindFirstChild("PlayerData")) end)
    if not ok then data=nil end
    local combat = require(ctl:WaitForChild("CombatController"))
    local repl = require(ctl:WaitForChild("CharacterReplicationController"))
    local net = packets()
    if not net then dodgeLabel.Text="Auto Dodge (patched)" return end
    local weaveTime = (config.Combat.Weave or {}).Time or .25
    local back = {["Street Fighter"]={[1]=4,[2]=2},["Martial Artist"]={[2]=2}}
    local lastWeave = -1
    local pending = {}
    local pingS
    local function ping()
        local good,v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        local raw = good and v/1000 or .08
        pingS = pingS and (pingS*.7 + raw*.3) or raw
        return pingS
    end
    -- in range + facing us (+ closing speed extends reach), then the accuracy roll
    local function threat(id)
        local me = repl.getLocal()
        if me and me.id == id then return end
        local model = repl.getModel(id)
        local root = model and model:FindFirstChild("HumanoidRootPart")
        local ownRoot = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not root or not ownRoot or model == lp.Character then return end
        local remote = repl.getRemote(id)
        local position = remote and remote.x and Vector3.new(remote.x,remote.y,remote.z) or root.Position
        local offset = ownRoot.Position-position
        local dist = offset.Magnitude
        local closing = dist > .01 and root.AssemblyLinearVelocity:Dot(offset.Unit) or 0
        if dist > 13 + math.clamp(closing,0,30)*.2 then return end
        if dist > 4 and root.CFrame.LookVector:Dot(offset.Unit) < .2 then return end
        if not roll() then return end
        return model
    end
    local function queue(delay,way)
        local now = os.clock()
        local hit = now+delay
        local fire = math.max(hit-weaveTime*.5-ping()+jitter(),now+.01)
        table.insert(pending,{hit=hit,fire=fire,way=way})
    end
    table.insert(connections,RunService.Heartbeat:Connect(function(dt)
        if #pending==0 then return end
        local now = os.clock()
        table.sort(pending,function(a,b) return a.hit<b.hit end)
        local keep = {}
        for _,p in pending do
            if not live() or not dodgeOn() or now>p.hit+.05 then
            elseif p.hit>=lastWeave and p.hit<=lastWeave+weaveTime*.9 then
            elseif now+dt*.5>=p.fire and combat.canAct() then
                lastWeave=now
                pcall(combat.weave,p.way)
            else table.insert(keep,p) end
        end
        pending=keep
    end))
    net.CombatSwung:listen(function(d)
        if not live() or not dodgeOn() then return end
        local kind = d.kind==1 and "M1" or d.kind==2 and "Heavy"
        local model = kind and threat(d.entity)
        if not model then return end
        local plr = Players:GetPlayerFromCharacter(model)
        local name
        if plr and data then
            local good,value = pcall(data.get,plr,"Style")
            if good then name=value end
        end
        if not name or not styles.exists(name) then name=styles.Default end
        local style = styles.get(name)
        local windows = style.windows[kind]
        local window = windows and (windows[d.index] or windows[#windows])
        if not window then return end
        local move = styles.moveOf(name,kind,d.index)
        local way = d.index%2==1 and 1 or 2
        if (back[name] and back[name][d.kind]==d.index) or (move and (move.lunge or move.finish)) then way=3 end
        local speed = math.max(style.stats.Speed or 1,.2)
        for i=1,#window,2 do queue(window[i]/speed,way) end
    end)
    if net.GrabTried then net.GrabTried:listen(function(d)
        if not live() or not dodgeOn() or not threat(d.id) then return end
        local grab = config.Combat.Grab or {}
        local window = d.kind==2 and grab.Dive and grab.Dive.Window or grab.Window
        queue(window and window[1] or .2,3)
    end) end
end)

-- Auto Loot: shares env.hub.looting with the GUI.
local lootFn,busy,cooldownUntil,lastScan = nil,false,0,-10
local function findLootFn()
    if lootFn then return lootFn end
    if os.clock()-lastScan < 5 then return end -- getgc scans are heavy, rate-limit them
    lastScan = os.clock()
    if not (getgc and debug and debug.getconstants and debug.getinfo) then return end
    for _,f in getgc() do
        if type(f)=="function" and (not islclosure or islclosure(f)) then
            local ok,constants = pcall(debug.getconstants,f)
            if ok then
                local found = {}
                for _,v in pairs(constants) do found[v]=true end
                if found["Loot"] and found["YOU LOOTED "] and found["call"] then
                    local good,fi = pcall(debug.getinfo,f)
                    if good and (fi.short_src or ""):find("LootController") then
                        lootFn=f
                        return f
                    end
                end
            end
        end
    end
end
local function lootState()
    if not lootFn or not debug or not debug.getupvalues then return end
    local ok,ups = pcall(debug.getupvalues,lootFn)
    if not ok then return end
    local bodyVal,netLoot
    for _,v in pairs(ups) do
        if type(v)=="table" then
            pcall(function() if rawget(v,"body")~=nil then bodyVal=rawget(v,"body") end end)
            pcall(function() if v.Loot~=nil and netLoot==nil then netLoot=v.Loot end end)
        end
    end
    return bodyVal,netLoot
end
local function notice()
    local gn = pg:FindFirstChild("GiftNotice")
    local line = gn and gn:FindFirstChild("Line")
    local words = line and line:FindFirstChild("Words")
    return words and words.Text or ""
end
-- polls instead of a fixed wait: returns as soon as the notice text changes
local function waitNotice(before,timeout)
    local t0 = os.clock()
    while os.clock()-t0 < timeout do
        if notice()~=before then return true end
        task.wait(.05)
    end
    return notice()~=before
end
local function pressUse()
    local UIS = game:GetService("UserInputService")
    local VIM = game:GetService("VirtualInputManager")
    local USE_KEY = Enum.KeyCode.E -- FILL: the game's actual use/loot key, не проверял
    local mb = pg:FindFirstChild("MovementButtons")
    local button = mb and mb:FindFirstChild("USE")
    -- touch devices: fire the on-screen USE button
    if button and getconnections and UIS.TouchEnabled then
        local pos = button.AbsolutePosition+button.AbsoluteSize/2
        local function fake(state)
            return {UserInputType=Enum.UserInputType.Touch,UserInputState=state,KeyCode=Enum.KeyCode.Unknown,Position=Vector3.new(pos.X,pos.Y,0),Delta=Vector3.zero}
        end
        local function fire(signal,input)
            local ok,found = pcall(getconnections,signal)
            if ok then for _,c in found do if c.Function then pcall(c.Function,input) end end end
        end
        fire(button.InputBegan,fake(Enum.UserInputState.Begin))
        task.wait(.08)
        fire(button.InputEnded,fake(Enum.UserInputState.End))
        return true
    end
    -- PC: press the use key
    local ok = pcall(function()
        VIM:SendKeyEvent(true,USE_KEY,false,game)
        task.wait(.08)
        VIM:SendKeyEvent(false,USE_KEY,false,game)
    end)
    return ok
end
-- one pass over every loot method, first one that changes the notice wins
local function tryLoot()
    findLootFn()
    local before = notice()
    local bodyVal,netLoot = lootState()
    local steps = {
        {"fn()", function() return lootFn and pcall(lootFn) end},
        {"fn(body)", function() return lootFn and bodyVal~=nil and pcall(lootFn,bodyVal) end},
        {"packet", function() return netLoot and bodyVal~=nil and pcall(function() return netLoot:call(bodyVal) end) end},
        {"USE button", pressUse},
    }
    for _,s in steps do
        if s[2]() and waitNotice(before,.7) then return s[1] end
    end
end
local function runLoot(source)
    if not live() or busy or not env.hub.looting or os.clock()<cooldownUntil then return end
    busy=true
    print("LOOT offer via",source)
    task.wait(.35+math.random()*.6)
    if env.hub.looting and live() then
        local worked
        for _=1,2 do
            worked = tryLoot()
            if worked or not live() then break end
            task.wait(.4)
        end
        print(worked and ("LOOT worked: "..worked) or "LOOT failed")
    end
    cooldownUntil=os.clock()+1.2
    busy=false
end
task.delay(3,findLootFn)
task.spawn(function()
    local net = packets()
    if net and net.LootOffer then
        net.LootOffer:listen(function()
            if not live() then return end
            task.spawn(function()
                local ok,err = pcall(runLoot,"LootOffer")
                if not ok then busy=false warn("loot error:",err) end
            end)
        end)
        print("LOOT: listening for LootOffer")
        return
    end
    print("LOOT: no LootOffer packet, watching the screen instead")
    while live() do
        task.wait(.5)
        for _,o in pg:GetDescendants() do
            if o:IsA("TextLabel") and o.Visible and not o:FindFirstAncestor("KryptxHub") then
                local text = o.Text:lower():gsub("<[^>]+>","")
                if #text<=30 and text:find("loot") and text:find("%$") then
                    task.spawn(function()
                        local ok,err = pcall(runLoot,"screen")
                        if not ok then busy=false warn("loot error:",err) end
                    end)
                    break
                end
            end
        end
    end
end)

-- Head Aim: rewrites the hit packet direction toward the nearest target's head.
-- the game can see rewritten hit payloads, this is an account-ban risk.
do
    local WINDOW = 0.8      -- seconds a punch keeps its target locked
    local WALL_CHECK = true
    local SHOW_MARK = false -- red circle on the locked head
    local DEBUG = true      -- status line in the hub info label, set false once it works
    -- packet layout from your log (Reliable remote):
    -- swing 0x0D len 9 : 0d 01 01 <u16> <u32 ms>
    -- hit   0x09 len 30: 09 <dir f32x3 @1> <origin f32x3 @13> <u32 ms @25> 01
    -- 0x0B is Unreliable movement spam, never on Reliable. old 0x0B/0x07 matched nothing
    local OP_PUNCH, OP_HIT, HIT_LEN = 0x0D, 0x09, 30
    local DIR_OFF, POS_OFF = 1, 13
    local cur, win = nil, nil

    local mark = Instance.new("BillboardGui")
    mark.AlwaysOnTop = true
    mark.Enabled = SHOW_MARK
    mark.Size = UDim2.fromOffset(24, 24)
    mark.Parent = kx.gui
    local mf = Instance.new("Frame")
    mf.Size = UDim2.fromScale(1, 1)
    mf.BackgroundTransparency = 1
    mf.Parent = mark
    Instance.new("UICorner", mf).CornerRadius = UDim.new(1, 0)
    local ms = Instance.new("UIStroke", mf)
    ms.Thickness = 2
    ms.Color = Color3.fromRGB(255, 70, 70)
    ms.Transparency = 1 -- invisible, marker logic untouched

    local function myRoot()
        return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    end

    local function pickTarget()
        local r = myRoot()
        if not r then return nil end
        local fwd = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
        if fwd.Magnitude < 0.01 then return nil end
        fwd = fwd.Unit
        local best, bs
        for _, p in Players:GetPlayers() do
            local ch = p ~= lp and p.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local hd = ch and ch:FindFirstChild("Head")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if hum and hd and root and hum.Health > 0 then
                local off = root.Position - r.Position
                local dist = off.Magnitude
                if dist <= kx.headRange then
                    local flat = Vector3.new(off.X, 0, off.Z)
                    local dot = flat.Magnitude > 0.01 and fwd:Dot(flat.Unit) or 1
                    if dot > 0 then
                        local clear = true
                        if WALL_CHECK then
                            local params = RaycastParams.new()
                            params.FilterType = Enum.RaycastFilterType.Exclude
                            params.FilterDescendantsInstances = { lp.Character, ch }
                            params.RespectCanCollide = true
                            clear = workspace:Raycast(r.Position, hd.Position - r.Position, params) == nil
                        end
                        if clear then
                            local s = dist * (2 - dot)
                            if not bs or s < bs then
                                best, bs = { name = p.Name, char = ch, head = hd, root = root, hum = hum }, s
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    task.spawn(function()
        while live() do
            cur = kx.head and pickTarget() or nil
            if not kx.head then win = nil end
            if win and os.clock() > win.untilT then win = nil end
            local shown = (win and win.t) or cur
            mark.Adornee = SHOW_MARK and shown and shown.head or nil
            task.wait(0.1)
        end
        mark:Destroy()
    end)


    if hookmetamethod and getnamecallmethod and buffer then
        local orig
        orig = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local m = getnamecallmethod()
            if live() and kx.head and m == "FireServer" and typeof(self) == "Instance"
                and self.Name == "Reliable" and not (checkcaller and checkcaller()) then
                local a = ...
                if typeof(a) == "buffer" then
                    local len = buffer.len(a)
                    local op = len > 0 and buffer.readu8(a, 0) or -1
                    local now = os.clock()
                    if op == OP_PUNCH then
                        -- lock the target for this swing (combo keeps the same one)
                        if win and now < win.untilT then
                            win.untilT = now + WINDOW
                        elseif cur then
                            win = { t = cur, untilT = now + WINDOW }
                        end
                    elseif op == OP_HIT and len ~= HIT_LEN then
                        if DEBUG then kx.info.Text = "head aim: hit len " .. len .. " ~= " .. HIT_LEN .. " (layout changed)" end
                    elseif op == OP_HIT then
                        local t = (win and now < win.untilT and win.t) or cur
                        if DEBUG and not t then kx.info.Text = "head aim: hit, no target in range" end
                        if t and t.head.Parent and t.hum.Health > 0 then
                            local origin = Vector3.new(
                                buffer.readf32(a, POS_OFF), buffer.readf32(a, POS_OFF + 4), buffer.readf32(a, POS_OFF + 8))
                            local to = t.head.Position - origin
                            if to.Magnitude > 0.1 and to.Magnitude <= kx.headRange + 6 then
                                local d = to.Unit
                                local nb = buffer.create(len)
                                buffer.copy(nb, 0, a)
                                buffer.writef32(nb, DIR_OFF, d.X)
                                buffer.writef32(nb, DIR_OFF + 4, d.Y)
                                buffer.writef32(nb, DIR_OFF + 8, d.Z)
                                if DEBUG then kx.info.Text = "head aim: rewrote hit -> " .. t.name end
                                return orig(self, nb)
                            end
                        end
                    end
                end
            end
            return orig(self, ...)
        end))
    else
        kx.info.Text = "head aim: no hookmetamethod/buffer"
    end
end

-- KryptxHub PART 4b: Gamepass tab. Client-side only: the game's own Passes module is told the pass is lent.
do
    local Players = game:GetService("Players")
    local RS = game:GetService("ReplicatedStorage")
    local lp = Players.LocalPlayer
    local env = getgenv and getgenv() or _G
    local kx = env.kx
    if kx and kx.token then
        local token = kx.token
        local function live() return kx.token == token end
        local ui, cfg, save, info = kx.ui, kx.cfg, kx.save, kx.info
        local page = ui.pages.Gamepass
        local FLIP_PASS_ID = 2079044336 -- "Flips" pass of Fight in a Town

        -- the game's client module PlayerScripts.Client.Modules.Passes: owns(key) / lend(key, bool)
        local passesMod, flipKey
        local function findPasses()
            if passesMod then return passesMod end
            local ps = lp:FindFirstChild("PlayerScripts")
            local m = ps and ps:FindFirstChild("Passes", true)
            if not (m and m:IsA("ModuleScript")) then return nil end
            local okr, mod = pcall(require, m)
            if okr and type(mod) == "table" and mod.lend and mod.owns then
                passesMod = mod
                return mod
            end
            return nil
        end
        local function findKey()
            if flipKey then return flipKey end
            local okc, passes = pcall(function() return require(RS.Shared.Config).Passes end)
            if okc and type(passes) == "table" then
                for key, def in pairs(passes) do
                    if type(def) == "table" and def.Id == FLIP_PASS_ID then flipKey = key end
                end
            end
            flipKey = flipKey or "TrickingParkour"
            return flipKey
        end
        local function lendFlips(on)
            local P = findPasses()
            if not P then return false end
            return (pcall(P.lend, findKey(), on))
        end

        local want = cfg.flips == true
        local statusRow = ui.row(page, 40, "Status")
        local statusLbl = ui.label(statusRow, "off", UDim2.fromOffset(70, 0), UDim2.fromOffset(ui.RW - 82, ui.RH), 12, ui.col.MUTED)
        statusLbl.TextXAlignment = Enum.TextXAlignment.Right
        local function setStatus(t, color)
            statusLbl.Text = t
            statusLbl.TextColor3 = color or ui.col.MUTED
        end

        ui.toggle(page, 0, "Unlock Flips", want, function(v)
            want = v
            cfg.flips = v
            save()
            if v then
                setStatus("lending...", ui.col.TEXT)
                info.Text = "flips: lending the pass (client only)"
            else
                pcall(lendFlips, false)
                setStatus("off")
                info.Text = "flips: back to normal"
            end
        end)
        local hint = ui.label(page, "Only you get the flips. Others may not see them.", UDim2.fromOffset(14, 82), UDim2.fromOffset(ui.RW, 30), 10, ui.col.MUTED)
        hint.TextWrapped = true
        hint.TextYAlignment = Enum.TextYAlignment.Top

        -- keep it lent (the game can reset it after respawns / data reloads)
        task.spawn(function()
            while live() do
                if want then
                    local okp, P = pcall(findPasses)
                    if okp and P then
                        local okq, has = pcall(P.owns, findKey())
                        if okq and not has then lendFlips(true) end
                        local okn, now = pcall(P.owns, findKey())
                        if okn and now then
                            setStatus("flips unlocked", ui.col.MONEY)
                        else
                            setStatus("could not lend", ui.col.LOSS)
                        end
                    else
                        setStatus("Passes module not found", ui.col.LOSS)
                    end
                end
                task.wait(1)
            end
        end)

        table.insert(kx.stops, function() pcall(lendFlips, false) end)
    end
end

-- KryptxHub PART 5/9: AutoFarm slice 1/5. Run parts 1 > 9 in order, part 9 starts the farm.
local E = getgenv and getgenv() or _G
E.__AF = {}
E.__AF[1] = [==========[
local ok, err = pcall(function()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local GuiService = game:GetService("GuiService")
    local VIM = game:GetService("VirtualInputManager")
    local PFS = game:GetService("PathfindingService")
    local HttpService = game:GetService("HttpService")
    local UIS = game:GetService("UserInputService")
    local RS = game:GetService("ReplicatedStorage")
    local lp = Players.LocalPlayer
    local pg = lp:WaitForChild("PlayerGui")

    local env = getgenv and getgenv() or _G
    if env.cashStop then pcall(env.cashStop) end

    local SPEED = 44        -- studs/s. the server rolls you back above ~50
    local MIN_SPEED, MAX_SPEED = 20, 60
    local BASE_CAP = 47     -- speed ceiling while the server is happy
    local capSpeed = BASE_CAP -- lowered on rollbacks, creeps back up after clean runs
    local SETTLE = 0.1
    local TRY_TIME = 4      -- seconds per stack before giving up on it

    local alive, on, busy, cancel = true, false, false, false
    local hideOn = true      -- go underground while searching for the code
    local HIDE_DEPTH = 15
    local holdCF             -- while set, the character is pinned at this CFrame (underground)
    local home, skipped, fails, taken = {}, {}, {}, 0
    local conns = {}
    local DMG_HIDE_SECS = 8  -- damage detector: seconds to stay underground after getting hit
    local dmg = {at = 0, handled = 0, cool = 0, afterCash = false}
    local GREEN = Color3.fromRGB(23, 107, 66)
    local GREY = Color3.fromRGB(60, 60, 64)

    -- log (COPY LOG button)
    local logBuf, t00 = {}, os.clock()
    local function log(m)
        logBuf[#logBuf + 1] = string.format("[%.2f] %s", os.clock() - t00, m)
        if #logBuf > 4000 then table.remove(logBuf, 1) end
    end
    local function dbg(m) log("D " .. m) end
    local function fn(o)
        local okf, n = pcall(o.GetFullName, o)
        return okf and n or tostring(o)
    end
    local function v3(v) return string.format("%.1f,%.1f,%.1f", v.X, v.Y, v.Z) end

    -- GUI. touch: big targets, drag by the title bar. PC: RShift = farm, RCtrl = fold the panel
    local TOUCH = UIS.TouchEnabled and not UIS.MouseEnabled
    local KEYS = UIS.KeyboardEnabled
    local gui = Instance.new("ScreenGui")
    gui.Name = "AutoFarm"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999989
    gui.Parent = pg
    if env.kx and env.kx.token then gui.Enabled = false end

    local PW = TOUCH and 220 or 190
    local BH = TOUCH and 42 or 28
    local TH = TOUCH and 36 or 24
    local TS = TOUCH and 14 or 11
    local STH = TOUCH and 60 or 46
    local PH = TH + 6 + BH + 4 + STH + 4 + BH + 4 + BH + 4 + BH + 4 + BH + 6
    local collapsed, S = false, 1

    local panel = Instance.new("Frame")
    panel.BackgroundColor3 = Color3.fromRGB(21, 21, 21)
    panel.BackgroundTransparency = 0.1
    panel.BorderSizePixel = 0
    panel.Active = true
    panel.ClipsDescendants = true
    panel.Parent = gui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

    local titleBar = Instance.new("Frame")
    titleBar.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
    titleBar.BorderSizePixel = 0
    titleBar.Active = true
    titleBar.Parent = panel
    Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 10)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.BackgroundTransparency = 1
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextColor3 = Color3.fromRGB(190, 230, 200)
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Text = KEYS and "AUTOFARM  [RShift]" or "AUTOFARM"
    titleLbl.Parent = titleBar

    local function mkButton(text, color, parent)
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = color
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.GothamBold
        b.TextSize = 12
        b.Text = text
        b.Parent = parent or panel
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        return b
    end
    local minBtn = mkButton("-", Color3.fromRGB(32, 32, 32), titleBar)
    local btn = mkButton("AUTO FARM: OFF", GREY)
    local copyBtn = mkButton("COPY LOG", GREY)
    local watchBtn = mkButton("WATCH", GREY)
    local hideBtn = mkButton("HIDE SEARCH: ON", GREEN)
    local unstickBtn = mkButton("UNSTICK", Color3.fromRGB(150, 90, 30))
    local recBtn = mkButton("REC ROUTE", Color3.fromRGB(70, 90, 160))

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Font = Enum.Font.Code
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextYAlignment = Enum.TextYAlignment.Top
    status.TextColor3 = Color3.fromRGB(190, 230, 200)
    status.Text = "idle"
    status.Parent = panel
    local function say(t)
        status.Text = t
        local k = env.kx -- running inside KryptxHub: mirror the status on the Farm tab
        if k and k.token and k.tab and k.tab() == "Farm" then pcall(function() k.info.Text = (tostring(t):gsub("\n", " | ")) end) end
    end

    local function guiSize()
        local s = gui.AbsoluteSize
        if s.X < 50 or s.Y < 50 then
            local cam = workspace.CurrentCamera
            s = cam and cam.ViewportSize or Vector2.new(800, 600)
        end
        return s
    end
    -- keep the whole panel on screen
    local function place(x, y)
        local g = guiSize()
        local w, h = panel.Size.X.Offset, panel.Size.Y.Offset
        x = math.clamp(x, 0, math.max(0, g.X - w))
        y = math.clamp(y, 0, math.max(0, g.Y - h))
        panel.Position = UDim2.fromOffset(x, y)
        env.cashPos = panel.Position
    end
    local function layout()
        local g = guiSize()
        S = math.min(1, (g.X - 16) / PW, (g.Y - 16) / PH)
        local function u(n) return math.floor(n * S + 0.5) end
        local ts = math.max(9, math.floor(TS * S))
        local W = PW - 12
        local half = (W - 4) / 2
        panel.Size = UDim2.fromOffset(u(PW), u(collapsed and TH or PH))
        titleBar.Size = UDim2.fromOffset(u(PW), u(TH))
        titleLbl.Position = UDim2.fromOffset(u(10), 0)
        titleLbl.Size = UDim2.fromOffset(u(PW - TH - 14), u(TH))
        titleLbl.TextSize = ts
        minBtn.Position = UDim2.fromOffset(u(PW - TH), 0)
        minBtn.Size = UDim2.fromOffset(u(TH), u(TH))
        minBtn.TextSize = ts + 4
        local y = TH + 6
        btn.Position, btn.Size, btn.TextSize = UDim2.fromOffset(u(6), u(y)), UDim2.fromOffset(u(W), u(BH)), ts
        y += BH + 4
        status.Position, status.Size, status.TextSize = UDim2.fromOffset(u(6), u(y)), UDim2.fromOffset(u(W), u(STH)), math.max(9, ts - 1)
        y += STH + 4
        copyBtn.Position, copyBtn.Size, copyBtn.TextSize = UDim2.fromOffset(u(6), u(y)), UDim2.fromOffset(u(half), u(BH)), ts
        watchBtn.Position, watchBtn.Size, watchBtn.TextSize = UDim2.fromOffset(u(6 + half + 4), u(y)), UDim2.fromOffset(u(half), u(BH)), ts
        y += BH + 4
        hideBtn.Position, hideBtn.Size, hideBtn.TextSize = UDim2.fromOffset(u(6), u(y)), UDim2.fromOffset(u(W), u(BH)), ts
        y += BH + 4
        unstickBtn.Position, unstickBtn.Size, unstickBtn.TextSize = UDim2.fromOffset(u(6), u(y)), UDim2.fromOffset(u(W), u(BH)), ts
        y += BH + 4
        recBtn.Position, recBtn.Size, recBtn.TextSize = UDim2.fromOffset(u(6), u(y)), UDim2.fromOffset(u(W), u(BH)), ts
        place(panel.Position.X.Offset, panel.Position.Y.Offset)
    end
    do
        local g0 = guiSize()
        local p0 = env.cashPos or UDim2.new(0, 12, 0.18, 0)
        panel.Position = UDim2.fromOffset(p0.X.Offset + p0.X.Scale * g0.X, p0.Y.Offset + p0.Y.Scale * g0.Y)
        layout()
    end
    conns[#conns + 1] = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

    local function foldPanel()
        collapsed = not collapsed
        minBtn.Text = collapsed and "+" or "-"
        layout()
    end
    minBtn.Activated:Connect(foldPanel)

    -- drag by the title bar (mouse or finger)
    local dragging, di, ds, sp
    titleBar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, di, ds, sp = true, i, i.Position, panel.Position
        end
    end)
    conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
        if dragging and (i == di or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - ds
            place(sp.X.Offset + d.X, sp.Y.Offset + d.Y)
        end
    end)
    conns[#conns + 1] = UIS.InputEnded:Connect(function(i) if i == di then dragging = false end end)

    local function toggleFarm()
        on = not on
        skipped, fails = {}, {}
        if not on and busy then cancel = true end
        btn.Text = on and "AUTO FARM: ON" or "AUTO FARM: OFF"
        btn.BackgroundColor3 = on and GREEN or GREY
        say(on and "starting..." or "off")
        dbg("farm " .. (on and "ON" or "OFF"))
    end
    btn.Activated:Connect(toggleFarm)

    hideBtn.Activated:Connect(function()
        hideOn = not hideOn
        hideBtn.Text = hideOn and "HIDE SEARCH: ON" or "HIDE SEARCH: OFF"
        hideBtn.BackgroundColor3 = hideOn and GREEN or GREY
    end)

    if KEYS then
        conns[#conns + 1] = UIS.InputBegan:Connect(function(i, gp)
            if gp then return end
            if i.KeyCode == Enum.KeyCode.RightShift and not (env.kx and env.kx.token) then
                toggleFarm()
            elseif i.KeyCode == Enum.KeyCode.RightControl then
                foldPanel()
            end
        end)
    end

    -- no clipboard (most mobile executors): show the log in a box you can select + copy from
    local function showLog(txt)
        gui.Enabled = true -- the log box lives in this gui, show it even if the hub hid the panel
        local old = gui:FindFirstChild("LogBox")
        if old then old:Destroy() end
        if #txt > 16000 then txt = txt:sub(-16000) end
        local f = Instance.new("Frame")
        f.Name = "LogBox"
        f.Size = UDim2.new(0.92, 0, 0.7, 0)
        f.Position = UDim2.new(0.04, 0, 0.12, 0)
        f.BackgroundColor3 = Color3.fromRGB(21, 21, 21)
        f.BorderSizePixel = 0
        f.Active = true
        f.Parent = gui
        Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
        local hint = Instance.new("TextLabel")
        hint.BackgroundTransparency = 1
        hint.Position = UDim2.fromOffset(10, 0)
        hint.Size = UDim2.new(1, -64, 0, 34)
        hint.Font = Enum.Font.Gotham
        hint.TextSize = 13
        hint.TextXAlignment = Enum.TextXAlignment.Left
        hint.TextColor3 = Color3.fromRGB(190, 230, 200)
        hint.Text = "log: long-press the text, select all, copy"
        hint.Parent = f
        local x = mkButton("X", GREY, f)
        x.Position = UDim2.new(1, -52, 0, 3)
        x.Size = UDim2.fromOffset(46, 28)
        x.TextSize = 14
        x.Activated:Connect(function() f:Destroy() end)
        local sf = Instance.new("ScrollingFrame")
        sf.Position = UDim2.fromOffset(6, 38)
        sf.Size = UDim2.new(1, -12, 1, -44)
        sf.BackgroundTransparency = 1
        sf.BorderSizePixel = 0
        sf.ScrollBarThickness = 6
        sf.CanvasSize = UDim2.new()
        sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
        sf.Parent = f
        local tb = Instance.new("TextBox")
        tb.BackgroundTransparency = 1
        tb.Size = UDim2.new(1, -8, 0, 0)
        tb.AutomaticSize = Enum.AutomaticSize.Y
        tb.MultiLine = true
        tb.TextWrapped = true
        tb.ClearTextOnFocus = false
        tb.TextEditable = true
        tb.Font = Enum.Font.Code
        tb.TextSize = 12
        tb.TextXAlignment = Enum.TextXAlignment.Left
        tb.TextYAlignment = Enum.TextYAlignment.Top
        tb.TextColor3 = Color3.new(1, 1, 1)
        tb.Text = txt
        tb.Parent = sf
    end

    local function copyLog()
        -- the position sampler writes a long line every 0.3s: leave those out so the log stays short
        local keep = {}
        for _, l in logBuf do
            if not l:find("] D pos=", 1, true) then keep[#keep + 1] = l end
        end
        local txt = table.concat(keep, "\n")
        if setclipboard then
            local okc = pcall(setclipboard, txt)
            if okc then
                say("log copied (" .. #logBuf .. " lines)")
                return
            end
        end
        showLog(txt)
        say("no clipboard here. log opened, select + copy")
    end
    copyBtn.Activated:Connect(copyLog)

    -- control surface for KryptxHub's Farm tab
    env.cashApi = {
        isOn = function() return on end,
        setOn = function(v) if on ~= v then toggleFarm() end end,
        isHide = function() return hideOn end,
        setHide = function(v)
            hideOn = v
            hideBtn.Text = hideOn and "HIDE SEARCH: ON" or "HIDE SEARCH: OFF"
            hideBtn.BackgroundColor3 = hideOn and GREEN or GREY
        end,
        showPanel = function(v) gui.Enabled = v end,
        copyLog = copyLog,
    }

    -- helpers
    local function root() return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") end
    local function humanoid() return lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") end
    local function clean(l) return (l.Text:gsub("<[^>]+>", ""):gsub("%s", "")) end

    -- root-to-floor distance when standing. R6 reports HipHeight 0 because its legs hang below the
    -- root (2 studs), so the old formula came out ~1.7 studs short and put the feet in the floor
    local function standHeight()
        local hum, hrp = humanoid(), root()
        local hip = hum and hum.HipHeight or 2
        if hum and hum.RigType == Enum.HumanoidRigType.R6 then hip = math.max(hip, 2) end
        return hip + (hrp and hrp.Size.Y / 2 or 1) + 0.3
    end

    -- noclip while we fly or sit underground. without it physics shoves the character out of
    -- the floor and fights every CFrame write: that is the stutter / rollback near the ground
    local noclip, ncSaved, surfY = false, {}, nil
    local groundAt -- defined further down
    local floorsAbove -- defined further down

    -- back on our feet: limp state off, lifted out of the floor if the feet are in it
    local function standUp()
        local hum, hrp = humanoid(), root()
        if not (hum and hrp) then return end
        hum.PlatformStand = false
        hum.Sit = false
        local p = hrp.Position
        -- a single ray from the root misses a floor we are already sunk into (rays don't hit a
        -- part they start inside). cast from well above and take the lowest surface near the feet
        local h = standHeight()
        local minY = p.Y - h - 1
        local fy
        for _, y in floorsAbove(p, minY, h + 8) do
            if y >= minY then
                fy = y
                break
            end
        end
        dbg(("standUp pos=%s ground=%s"):format(v3(p), fy and ("%.1f"):format(fy) or "none"))
        if fy then
            local want = fy + h
            if p.Y < want - 0.4 then
                dbg(("standUp lifts %.1f -> %.1f"):format(p.Y, want))
                hrp.CFrame = CFrame.new(p.X, want, p.Z) * (hrp.CFrame - hrp.CFrame.Position)
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
        end
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    end
    local function ncRestore()
        for p, was in pairs(ncSaved) do
            ncSaved[p] = nil
            if p.Parent then pcall(function() p.CanCollide = was end) end
        end
    end

    -- keep the character pinned while it is underground (otherwise it falls into the void)
    local function pin()
        if not holdCF then return end
        local h = root()
        if not h then return end
        h.CFrame = holdCF
        h.AssemblyLinearVelocity = Vector3.zero
        h.AssemblyAngularVelocity = Vector3.zero
        local hu = humanoid()
        if hu and not hu.PlatformStand then hu.PlatformStand = true end
    end
    conns[#conns + 1] = RunService.Stepped:Connect(function()
        local char = lp.Character
        if char and (noclip or holdCF) then
            for _, p in char:GetDescendants() do
                if p:IsA("BasePart") then
                    if ncSaved[p] == nil then ncSaved[p] = p.CanCollide end
                    if p.CanCollide then p.CanCollide = false end
                end
            end
            pin()
        elseif next(ncSaved) then
            ncRestore()
        end
    end)
    conns[#conns + 1] = RunService.Heartbeat:Connect(pin)

    -- ===== DEBUGGER: everything lands in the same log (COPY LOG) =====
    local dbgExtra = function() return "" end
    local lastUnstick = 0
    local LIMP = {Freefall = true, Physics = true, PlatformStanding = true, FallingDown = true, Ragdoll = true}

    local function stateName(hum)
        return (tostring(hum:GetState()):gsub("Enum%.HumanoidStateType%.", ""))
    end
    local function charInfo()
        local c, t = 0, 0
        local char = lp.Character
        if char then
            for _, p in char:GetDescendants() do
                if p:IsA("BasePart") then
                    t += 1
                    if p.CanCollide then c += 1 end
                end
            end
        end
        return c, t
    end
    -- which world parts overlap the root part right now (tells us what we are stuck in)
    local function insideParts(p)
        local out = {}
        local op = OverlapParams.new()
        op.FilterType = Enum.RaycastFilterType.Exclude
        op.FilterDescendantsInstances = { lp.Character }
        local okq, parts = pcall(workspace.GetPartBoundsInRadius, workspace, p, 1.6, op)
        if okq and parts then
            for i, q in parts do
                if i > 4 then break end
                out[#out + 1] = ("%s(%s c=%s %.0fx%.0fx%.0f)"):format(q.Name, q.ClassName, tostring(q.CanCollide), q.Size.X, q.Size.Y, q.Size.Z)
            end
        end
        return #out > 0 and table.concat(out, ";") or "-"
    end
    local function dbgLine()
        local hrp, hum = root(), humanoid()
        if not (hrp and hum) then return "no character" end
        local p, v = hrp.Position, hrp.AssemblyLinearVelocity
        local gh = groundAt(p.X, p.Y + 3, p.Z, 60)
        local gtxt = gh and ("%s top=%.1f dy=%.1f"):format(gh.Instance.Name, gh.Position.Y, p.Y - gh.Position.Y) or "none"
        local c, t = charInfo()
        return ("pos=%s v=%.1f st=%s plat=%s ws=%.0f hip=%.2f anch=%s coll=%d/%d | on=%s busy=%s cancel=%s hold=%s nc=%s hide=%s spd=%.0f/%.0f | ground=%s inside=%s | %s | %s"):format(
            v3(p), v.Magnitude, stateName(hum), tostring(hum.PlatformStand), hum.WalkSpeed, hum.HipHeight,
            tostring(hrp.Anchored), c, t, tostring(on), tostring(busy), tostring(cancel),
            holdCF and v3(holdCF.Position) or "-", tostring(noclip), tostring(hideOn), SPEED, capSpeed,
            gtxt, insideParts(p), dbgExtra(), (status.Text:gsub("\n", " / ")))
    end

    -- surfaces at this x,z above minY, lowest first
    function floorsAbove(p, minY, span)
        local ys = {}
        local y0 = minY + span
        for _ = 1, 8 do
            local hit = groundAt(p.X, y0, p.Z, y0 - minY + 1)
            if not hit then break end
            table.insert(ys, 1, hit.Position.Y)
            y0 = hit.Position.Y - 0.05
        end
        return ys
    end

]==========]

-- KryptxHub PART 6/9: AutoFarm slice 2/5. Run parts 1 > 9 in order, part 9 starts the farm.
local E = getgenv and getgenv() or _G
E.__AF = E.__AF or {}
E.__AF[2] = [==========[
    -- put the character on the nearest floor at/above it and stand it up
    local function unstick(why)
        local hrp, hum = root(), humanoid()
        if not (hrp and hum) then return false end
        lastUnstick = os.clock()
        local p = hrp.Position
        local ys = floorsAbove(p, p.Y - 4, 16)
        local y
        for _, v in ys do
            if v >= p.Y - 4 then y = v break end
        end
        local strs = {}
        for _, v in ys do strs[#strs + 1] = ("%.1f"):format(v) end
        dbg(("unstick(%s) pos=%s floors=[%s] pick=%s"):format(why, v3(p), table.concat(strs, ","), y and ("%.1f"):format(y) or "none"))
        local rot = hrp.CFrame - hrp.CFrame.Position
        local ny = y and (y + standHeight()) or (p.Y + 6)
        hrp.CFrame = CFrame.new(p.X, ny, p.Z) * rot
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hum.PlatformStand = false
        hum.Sit = false
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        return true
    end
    unstickBtn.Activated:Connect(function()
        dbg("UNSTICK button: " .. dbgLine())
        holdCF = nil
        noclip = false
        ncRestore()
        unstick("button")
        say("unstick done")
    end)

    -- ===== REC ROUTE: walk keypad -> stairs -> cash room once, the farm replays it =====
    local ROUTE_FILE = "AutoFarmRoute.json"
    local recRoute
    pcall(function()
        if isfile and isfile(ROUTE_FILE) then
            local t = HttpService:JSONDecode(readfile(ROUTE_FILE))
            local r = {}
            for _, q in t do r[#r + 1] = Vector3.new(q[1], q[2], q[3]) end
            if #r >= 2 then recRoute = r end
        end
    end)
    -- the map never changes, so the recorded route can be hardcoded here: {x, y, z} points, keypad -> cash room
    local DEFAULT_ROUTE = {
        {-75.6, -28.8, 125.7},
        {-76.3, -28.8, 123.0},
        {-78.6, -28.5, 120.3},
        {-82.2, -28.5, 118.4},
        {-86.2, -28.5, 120.3},
        {-89.9, -28.5, 122.7},
        {-93.5, -28.5, 125.1},
        {-97.8, -28.5, 127.0},
        {-102.0, -28.5, 126.2},
        {-103.7, -30.3, 121.9},
        {-103.3, -32.9, 117.6},
        {-103.1, -35.2, 113.2},
        {-106.0, -36.3, 109.8},
        {-110.0, -36.3, 111.6},
        {-110.0, -37.9, 115.0},
        {-109.3, -41.0, 119.7},
        {-107.9, -43.2, 123.6},
        {-105.7, -43.8, 127.6},
        {-102.0, -43.8, 126.4},
        {-101.8, -45.3, 121.9},
        {-103.6, -47.9, 117.9},
        {-104.0, -50.1, 114.2},
        {-104.6, -51.4, 111.9},
        {-108.0, -51.3, 110.8},
        {-110.2, -51.3, 112.0},
        {-109.4, -53.8, 116.4},
        {-108.1, -56.6, 120.9},
        {-107.3, -58.8, 125.4},
        {-105.0, -58.8, 129.2},
        {-100.3, -58.8, 129.5},
        {-95.4, -58.8, 128.8},
        {-91.3, -58.8, 126.3},
        {-86.9, -58.8, 125.0},
        {-82.3, -58.8, 124.1},
        {-77.1, -58.8, 124.4},
        {-72.4, -58.8, 125.0},
        {-67.1, -58.8, 125.2},
        {-62.2, -58.8, 125.3},
        {-57.0, -58.8, 125.2},
        {-52.0, -58.8, 125.0},
        {-47.0, -58.8, 124.9},
        {-42.4, -58.8, 126.8},
        {-39.7, -58.8, 131.0},
        {-35.4, -58.8, 135.2},
        {-32.4, -58.8, 138.1},
        {-27.6, -58.8, 140.3},
        {-22.6, -58.8, 141.5},
        {-17.5, -58.8, 142.6},
        {-12.5, -58.8, 143.6},
        {-9.2, -58.8, 144.2},
    }
    if not recRoute and #DEFAULT_ROUTE >= 2 then
        recRoute = {}
        for _, q in DEFAULT_ROUTE do recRoute[#recRoute + 1] = Vector3.new(q[1], q[2], q[3]) end
    end
    if recRoute then recBtn.Text = "REC ROUTE (saved)" end
    local rec = {on = false, pts = {}}
    recBtn.Activated:Connect(function()
        if not rec.on then
            if on then toggleFarm() end
            rec.on, rec.pts = true, {}
            recBtn.Text = "STOP + SAVE"
            recBtn.BackgroundColor3 = Color3.fromRGB(170, 50, 50)
            say("recording. stand at the keypad (door open), walk down the stairs to the cash, then tap STOP")
            task.spawn(function()
                while rec.on and alive do
                    local h = root()
                    if h then
                        local last = rec.pts[#rec.pts]
                        if not last or (h.Position - last).Magnitude > 2 then rec.pts[#rec.pts + 1] = h.Position end
                    end
                    task.wait(0.2)
                end
            end)
        else
            rec.on = false
            local h = root()
            if h then rec.pts[#rec.pts + 1] = h.Position end
            recBtn.BackgroundColor3 = Color3.fromRGB(70, 90, 160)
            if #rec.pts >= 3 then
                recRoute = rec.pts
                recBtn.Text = "REC ROUTE (saved)"
                local arr = {}
                for _, v in recRoute do arr[#arr + 1] = {v.X, v.Y, v.Z} end
                if writefile then pcall(writefile, ROUTE_FILE, HttpService:JSONEncode(arr)) end
                log(("route saved: %d points %s -> %s"):format(#recRoute, v3(recRoute[1]), v3(recRoute[#recRoute])))
                local lines = {}
                for _, v in recRoute do lines[#lines + 1] = ("    {%.1f, %.1f, %.1f},"):format(v.X, v.Y, v.Z) end
                local txt = ("-- route, %d points\n"):format(#recRoute) .. table.concat(lines, "\n")
                if setclipboard and pcall(setclipboard, txt) then
                    say(("route saved (%d points) and copied. paste it to me"):format(#recRoute))
                else
                    showLog(txt)
                    say(("route saved (%d points). copy the text box and send it"):format(#recRoute))
                end
            else
                recBtn.Text = recRoute and "REC ROUTE (saved)" or "REC ROUTE"
                say("route too short, nothing saved")
            end
        end
    end)

    -- humanoid events
    local hooked = {}
    local function hookChar(char)
        local hum = char:WaitForChild("Humanoid", 10)
        if not hum or hooked[hum] then return end
        hooked[hum] = true
        dbg("char hooked: " .. char.Name)
        local lastH = hum.Health
        conns[#conns + 1] = hum.HealthChanged:Connect(function(h)
            if h < lastH - 0.5 and h > 0 then
                dmg.at = os.clock()
                dbg(("damage %.0f -> %.0f"):format(lastH, h))
            end
            lastH = h
        end)
        conns[#conns + 1] = hum.StateChanged:Connect(function(old, new)
            local r = root()
            dbg(("state %s -> %s at %s | %s"):format(
                (tostring(old):gsub("Enum%.HumanoidStateType%.", "")),
                (tostring(new):gsub("Enum%.HumanoidStateType%.", "")),
                r and v3(r.Position) or "?", (status.Text:gsub("\n", " / "))))
        end)
        conns[#conns + 1] = hum:GetPropertyChangedSignal("PlatformStand"):Connect(function()
            dbg(("PlatformStand=%s hold=%s nc=%s"):format(tostring(hum.PlatformStand), tostring(holdCF ~= nil), tostring(noclip)))
        end)
        conns[#conns + 1] = hum.Died:Connect(function()
            local r = root()
            dbg("DIED at " .. (r and v3(r.Position) or "?"))
        end)
    end
    conns[#conns + 1] = lp.CharacterAdded:Connect(function(char)
        -- a pin / noclip left over from the old body would drag the new one around
        holdCF, noclip = nil, false
        table.clear(ncSaved)
        dbg("respawn: pin + noclip reset")
        task.spawn(hookChar, char)
    end)
    if lp.Character then task.spawn(hookChar, lp.Character) end

    -- stepped mover, ramped, learns the server's speed limit.
    -- hide=true: dive HIDE_DEPTH below the floor, travel underground, come up at the target
    -- ghost=true: no collisions for this move
    local function moveTo(target, hide, ghost, route)
        local char, hum, hrp = lp.Character, humanoid(), root()
        if not (char and hum and hrp) then return false, "no character" end
        local wasUnder = holdCF ~= nil
        if not wasUnder then surfY = hrp.Position.Y end
        holdCF = nil
        noclip = (hide or wasUnder or ghost) and true or false
        local rot = hrp.CFrame - hrp.CFrame.Position
        local legs
        if route and #route > 0 then
            legs = table.move(route, 1, #route, 1, {})
            legs[#legs + 1] = target
        elseif hide then
            local y = math.min(hrp.Position.Y, target.Y - HIDE_DEPTH)
            legs = { Vector3.new(hrp.Position.X, y, hrp.Position.Z), Vector3.new(target.X, y, target.Z), target }
        else
            legs = { target }
        end
        dbg(("moveTo target=%s hide=%s ghost=%s wasUnder=%s from=%s spd=%.0f"):format(
            v3(target), tostring(hide), tostring(ghost), tostring(wasUnder), v3(hrp.Position), SPEED))
        hum.PlatformStand = true
        -- short ghost hops (stack to stack): skip most of the slow-start / slow-stop
        local short = ghost and not route and not hide and (target - hrp.Position).Magnitude < 25
        local t0, expected, snaps = os.clock(), nil, 0
        local ramp = t0
        local why
        for li, wp in legs do
            while alive and not cancel do
                local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
                hrp = root()
                if not hrp then why = "character gone" break end
                local pos = hrp.Position
                if expected and (pos - expected).Magnitude > 15 then
                    snaps += 1
                    local was = expected
                    SPEED = math.max(MIN_SPEED, SPEED * 0.85)
                    capSpeed = math.max(MIN_SPEED, math.min(capSpeed, SPEED + 4))
                    expected, ramp = nil, os.clock()
                    say("pulled back, slowing to " .. math.floor(SPEED))
                    dbg(("snap #%d: server moved us %.1f studs (pos=%s expected=%s) -> spd %.0f"):format(snaps, (pos - was).Magnitude, v3(pos), v3(was), SPEED))
                    if snaps >= 8 then why = "server keeps pulling you back" break end
                    -- hold still where the server put us instead of free-falling for a moment
                    holdCF = hrp.CFrame
                    task.wait(0.15)
                    holdCF = nil
                    continue
                end
                local delta = wp - pos
                if delta.Magnitude < 1.5 then break end
                local r0 = short and 0.8 or 0.25
                local spd = SPEED * math.clamp(r0 + (os.clock() - ramp) / 0.3, r0, 1)
                if li == #legs then spd = spd * math.clamp(delta.Magnitude / (short and 4 or 10), short and 0.7 or 0.3, 1) end
                expected = pos + delta.Unit * math.min(spd * dt, delta.Magnitude)
                hrp.CFrame = CFrame.new(expected) * rot
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                if os.clock() - t0 > 60 then why = "timeout" break end
            end
            if why or cancel or not alive then break end
        end
        hum = humanoid()
        local hrpEnd = root()
        local done = why == nil and not cancel and alive
        if done and hrpEnd then
            -- land exactly on the target: stopping up to 1.5 studs short leaves the feet in the floor
            hrpEnd.CFrame = CFrame.new(target) * rot
            hrpEnd.AssemblyLinearVelocity = Vector3.zero
        end
        if hide and hrpEnd and hrpEnd.Position.Y < target.Y - 4 then
            -- stopped while underground: stay pinned, never let go of the character down there
            holdCF = hrpEnd.CFrame
        else
            standUp()
        end
        noclip = false
        if done and snaps == 0 then
            SPEED = math.min(capSpeed, MAX_SPEED, SPEED * 1.05)
            capSpeed = math.min(BASE_CAP, capSpeed + 1)
        end
        dbg(("moveTo end done=%s why=%s snaps=%d pos=%s hold=%s"):format(tostring(done), tostring(why), snaps, hrpEnd and v3(hrpEnd.Position) or "?", tostring(holdCF ~= nil)))
        return done, why
    end

    -- sink HIDE_DEPTH straight down and stay pinned there
    local function sink()
        local hrp = root()
        if not (hideOn and hrp) then return end
        if not holdCF then surfY = hrp.Position.Y end
        local down = hrp.Position - Vector3.new(0, HIDE_DEPTH, 0)
        local rot = hrp.CFrame - hrp.CFrame.Position
        local hum = humanoid()
        if hum then hum.PlatformStand = true end
        noclip = true
        dbg("sink from " .. v3(hrp.Position) .. " to " .. v3(down))
        local t0 = os.clock()
        while alive and not cancel and os.clock() - t0 < 5 do
            local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
            hrp = root()
            if not hrp then noclip = false return end
            local delta = down - hrp.Position
            if delta.Magnitude < 1 then break end
            hrp.CFrame = CFrame.new(hrp.Position + delta.Unit * math.min(SPEED * dt, delta.Magnitude)) * rot
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end
        noclip = false
        local h2 = root()
        if h2 then holdCF = h2.CFrame end
        dbg("sink end pos=" .. (h2 and v3(h2.Position) or "?") .. " cancel=" .. tostring(cancel))
    end

    -- come back up (used when the farm is switched off while hiding)
    local function surface()
        local h = root()
        if not (h and holdCF) then holdCF = nil return end
        local p = h.Position
        -- the real floor above us at this x,z (not the height we dived from: the ground may differ here)
        local ys = floorsAbove(p, p.Y + 1, HIDE_DEPTH + 20)
        local y = ys[1] and (ys[1] + standHeight()) or surfY or (p.Y + HIDE_DEPTH)
        local up = Vector3.new(p.X, y, p.Z)
        dbg(("surface from %s to %s floors=%d surfY=%s"):format(v3(p), v3(up), #ys, tostring(surfY)))
        cancel = false
        moveTo(up, false, true)
    end

    -- damage detector: sink underground and stay pinned for a few seconds
    local function vanish(why)
        log("damage: disappearing (" .. why .. ")")
        local prev = hideOn
        hideOn = true
        if not holdCF then sink() end
        hideOn = prev
        local t0 = os.clock()
        while alive and on and not cancel and os.clock() - t0 < DMG_HIDE_SECS do
            say(("hit! hiding %ds"):format(math.ceil(DMG_HIDE_SECS - (os.clock() - t0))))
            task.wait(0.2)
        end
        dmg.cool = os.clock() + 2
    end

    -- GUI button helpers
    local function shown(o)
        if o.AbsoluteSize.X < 2 or o.AbsoluteSize.Y < 2 then return false end
        local cur = o
        while cur and cur ~= pg do
            if cur:IsA("GuiObject") and not cur.Visible then return false end
            if cur:IsA("LayerCollector") and not cur.Enabled then return false end
            cur = cur.Parent
        end
        return true
    end

    local TAKE_EXTRA = {GRAB = true, COLLECT = true, STEAL = true, PICKUP = true, LOOT = true, CASH = true}
    local function takeButtons(extra)
        local res = {}
        for _, o in pg:GetDescendants() do
            local tw = (o:IsA("TextLabel") or o:IsA("TextButton")) and clean(o):upper() or nil
            if tw and not o:IsDescendantOf(gui)
                and (tw == "TAKE" or (extra and TAKE_EXTRA[tw])) and shown(o) then
                local x = o
                while x and x ~= pg and not x:IsA("GuiButton") do x = x.Parent end
                res[#res + 1] = (x and x ~= pg) and x or o
            end
        end
        -- the on-screen USE button (touch mode) goes first
        table.sort(res, function(a, b)
            local ma = a:FindFirstAncestor("MovementButtons") ~= nil
            local mb = b:FindFirstAncestor("MovementButtons") ~= nil
            if ma ~= mb then return ma end
            return false
        end)
        return res
    end

    local function tapAt(o, dur)
        dur = dur or 0.05
        local sg = o:FindFirstAncestorOfClass("ScreenGui")
        local inset = (sg and sg.IgnoreGuiInset) and Vector2.zero or GuiService:GetGuiInset()
        local c = o.AbsolutePosition + o.AbsoluteSize / 2 + inset
        if UIS.TouchEnabled and not UIS.MouseEnabled then
            pcall(VIM.SendTouchEvent, VIM, 9, 0, c.X, c.Y)
            task.delay(dur, function() pcall(VIM.SendTouchEvent, VIM, 9, 2, c.X, c.Y) end)
        else
            pcall(VIM.SendMouseButtonEvent, VIM, c.X, c.Y, 0, true, game, 0)
            task.delay(dur, function() pcall(VIM.SendMouseButtonEvent, VIM, c.X, c.Y, 0, false, game, 0) end)
        end
    end

    local function sendKey(kc)
        pcall(function() VIM:SendKeyEvent(true, kc, false, game) end)
        task.wait(0.05)
        pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
    end

    local function sendKeyHold(kc, secs)
        pcall(function() VIM:SendKeyEvent(true, kc, false, game) end)
        task.wait(secs)
        pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
    end

    local function lastInputName()
        local okl, v = pcall(function() return UIS:GetLastInputType() end)
        return okl and (tostring(v):gsub("Enum.UserInputType.", "")) or "?"
    end

    -- fake key presses (the keypad code) flip the game into PC mode: the touch TAKE button disappears
    -- and taps do nothing. one real-looking touch on our own title bar flips it back
    local modeLogs = 0
    local function restoreTouch()
        if not TOUCH then return false end
        local okl, last = pcall(function() return UIS:GetLastInputType() end)
        if okl and last == Enum.UserInputType.Touch then return false end
        local c = titleBar.AbsolutePosition + titleBar.AbsoluteSize / 2 + GuiService:GetGuiInset()
        pcall(VIM.SendTouchEvent, VIM, 9, 0, c.X, c.Y)
        task.wait(0.03)
        pcall(VIM.SendTouchEvent, VIM, 9, 2, c.X, c.Y)
        task.wait(0.25)
        if modeLogs < 6 then
            modeLogs += 1
            log("input mode was " .. tostring(last) .. ", switched back to touch")
        end
        return true
    end

    -- the key letter the game's prompt plate shows (e.g. "R"), so keyboard players press the real key
    local function capKey(o)
        local x = o
        for _ = 1, 6 do
            if not x or x == pg then break end
            local cap = x:FindFirstChild("Cap", true)
            if cap and cap:IsA("TextLabel") then
                local t = clean(cap):upper()
                if #t == 1 then
                    local okk, kc = pcall(function() return Enum.KeyCode[t] end)
                    if okk and kc then return kc end
                end
            end
            x = x.Parent
        end
    end

    -- real touch on the first one + every visible TAKE's own connections, all at once
    local loggedConns = {}
    local function fireSig(b, name, ...)
        local oks, sig = pcall(function() return b[name] end)
        if not oks or not sig then return end
        local okg, found = pcall(getconnections, sig)
        if not okg then return end
        if not loggedConns[name] then
            loggedConns[name] = true
            log("connections " .. name .. "=" .. #found)
        end
        local args = table.pack(...)
        for _, c in found do
            pcall(function() if c.Function then c.Function(table.unpack(args, 1, args.n)) end end)
        end
    end
    local function fakeInput(b, state)
        local pos = b.AbsolutePosition + b.AbsoluteSize / 2
        return {UserInputType = Enum.UserInputType.Touch, UserInputState = state, KeyCode = Enum.KeyCode.Unknown,
            Position = Vector3.new(pos.X, pos.Y, 0), Delta = Vector3.zero}
    end
    local pressTick = 0
    local function pressAll(bs)
        pressTick += 1
        -- keyboard: the real key on odd tries, GUI tap + signals on even tries. touch: unchanged
        if UIS.KeyboardEnabled and pressTick % 2 == 1 then
            local kc = capKey(bs[1])
            if kc then sendKey(kc) return end
        end
        tapAt(bs[1])
        if not getconnections then return end
        for _, b in bs do fireSig(b, "InputBegan", fakeInput(b, Enum.UserInputState.Begin)) end
        task.wait(0.05)
        for _, b in bs do
            fireSig(b, "InputEnded", fakeInput(b, Enum.UserInputState.End))
            fireSig(b, "Activated", fakeInput(b, Enum.UserInputState.End), 1)
            fireSig(b, "MouseButton1Click")
        end
    end

]==========]

-- KryptxHub PART 7/9: AutoFarm slice 3/5. Run parts 1 > 9 in order, part 9 starts the farm.
local E = getgenv and getgenv() or _G
E.__AF = E.__AF or {}
E.__AF[3] = [==========[
    -- long press, for prompts that have to be held
    local function holdAll(bs, secs, stop)
        local function waitHold()
            local t0 = os.clock()
            while os.clock() - t0 < secs and not (stop and stop()) do task.wait() end
            return os.clock() - t0
        end
        if UIS.KeyboardEnabled then
            local kc = capKey(bs[1])
            if kc then
                pcall(function() VIM:SendKeyEvent(true, kc, false, game) end)
                waitHold()
                pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
                return
            end
        end
        tapAt(bs[1], secs)
        if getconnections then
            for _, b in bs do fireSig(b, "InputBegan", fakeInput(b, Enum.UserInputState.Begin)) end
        end
        waitHold()
        if getconnections then
            for _, b in bs do
                fireSig(b, "InputEnded", fakeInput(b, Enum.UserInputState.End))
                fireSig(b, "Activated", fakeInput(b, Enum.UserInputState.End), 1)
                fireSig(b, "MouseButton1Click")
            end
        end
    end

    -- server packets during a take, counted per id
    local capture, seenIds = false, {}
    pcall(function()
        for _, o in RS:GetDescendants() do
            if o:IsA("RemoteEvent") then
                conns[#conns + 1] = o.OnClientEvent:Connect(function(...)
                    if not capture then return end
                    local a = table.pack(...)
                    local id = "?"
                    if typeof(a[1]) == "buffer" and buffer.len(a[1]) > 0 then
                        id = string.format("%02x/%d", buffer.readu8(a[1], 0), buffer.len(a[1]))
                    end
                    local key = o.Name .. ":" .. id
                    seenIds[key] = (seenIds[key] or 0) + 1
                end)
            end
        end
    end)

    -- cash stacks
    local function cashAlive(part)
        if not part.Parent then return false end
        if part.Transparency >= 0.95 then return false end
        local h = home[part]
        if h and (part.Position - h).Magnitude > 15 then return false end
        return true
    end

    -- names are matched loosely: "VaultCash", "Vault Cash", "vault_cash" all count
    local function norm(n) return (n:lower():gsub("[%s_%-]", "")) end
    local function cashish(n)
        n = norm(n)
        return n:find("cash", 1, true) or n:find("money", 1, true) or n:find("bundle", 1, true)
            or n:find("stack", 1, true) or n:find("bill", 1, true)
    end

    local vault
    local function findVault()
        if vault and vault.Parent then return vault end
        vault = nil
        for _, o in workspace:GetDescendants() do
            if norm(o.Name) == "vaultcash" and (o:IsA("Model") or o:IsA("Folder") or o:IsA("BasePart")) then
                vault = o
                break
            end
        end
        return vault
    end

    local function cashStacks(all)
        local list = {}
        local v = findVault()
        if not v then return list end
        local parts = {}
        if v:IsA("BasePart") then parts[1] = v end
        for _, d in v:GetDescendants() do
            if d:IsA("BasePart") then parts[#parts + 1] = d end
        end
        -- parts that look like cash by name; if none do, every part inside the vault object
        local named = {}
        for _, d in parts do
            if cashish(d.Name) then named[#named + 1] = d end
        end
        for _, d in (#named > 0 and named or parts) do
            if not home[d] then home[d] = d.Position end
            if cashAlive(d) and (all or not skipped[d]) then list[#list + 1] = d end
        end
        return list
    end

    -- what the cash lookup sees (every 6s while the vault is open and nothing was found)
    local lastSearchLog = 0
    local function logVaultSearch()
        if os.clock() - lastSearchLog < 6 then return end
        lastSearchLog = os.clock()
        local v = findVault()
        if v then
            local n, vis = 0, 0
            for _, d in v:GetDescendants() do
                if d:IsA("BasePart") then
                    n += 1
                    if d.Transparency < 0.95 then vis += 1 end
                end
            end
            log(("vault object %s %s: %d parts, %d visible"):format(v.ClassName, fn(v), n, vis))
        else
            log("no VaultCash object in workspace. things named cash/money/vault:")
            local n = 0
            for _, o in workspace:GetDescendants() do
                local nm = o.Name:lower()
                if (nm:find("cash") or nm:find("money") or nm:find("vault")) and n < 20 then
                    n += 1
                    log("  " .. o.ClassName .. " " .. fn(o))
                end
            end
        end
    end

    local function describeCash()
        local found = 0
        for _, o in workspace:GetDescendants() do
            if norm(o.Name) == "vaultcash" then
                found += 1
                log(("VaultCash %s %s children=%d descendants=%d"):format(o.ClassName, fn(o), #o:GetChildren(), #o:GetDescendants()))
                local n = 0
                for _, d in o:GetDescendants() do
                    if d:IsA("BasePart") and n < 4 then
                        n += 1
                        log(("  part %s name=%s transp=%.2f collide=%s pos=%s"):format(
                            d.ClassName, d.Name, d.Transparency, tostring(d.CanCollide), v3(d.Position)))
                        for k, v in pairs(d:GetAttributes()) do log("    attr " .. k .. "=" .. tostring(v)) end
                        for _, c in d:GetChildren() do log("    child " .. c.ClassName .. " " .. c.Name) end
                    end
                end
            end
        end
        if found == 0 then
            log("no object named VaultCash. things named like cash/money:")
            local n = 0
            for _, o in workspace:GetDescendants() do
                local nm = o.Name:lower()
                if (nm:find("cash") or nm:find("money")) and n < 15 then
                    n += 1
                    log("  " .. o.ClassName .. " " .. fn(o))
                end
            end
        end
    end

    local function nearbyInteract(part)
        local prompts, clicks, seen = {}, {}, {}
        local function scan(r)
            for _, d in r:GetDescendants() do
                if not seen[d] then
                    seen[d] = true
                    if d:IsA("ProximityPrompt") then prompts[#prompts + 1] = d
                    elseif d:IsA("ClickDetector") then clicks[#clicks + 1] = d end
                end
            end
        end
        scan(part)
        local m = part:FindFirstAncestorOfClass("Model")
        if m then scan(m) end
        for _, d in workspace:GetDescendants() do
            if (d:IsA("ProximityPrompt") or d:IsA("ClickDetector")) and not seen[d] then
                local par = d.Parent
                local pos = par and (par:IsA("BasePart") and par.Position or (par:IsA("Attachment") and par.WorldPosition))
                if pos and (pos - part.Position).Magnitude <= 8 then
                    seen[d] = true
                    if d:IsA("ProximityPrompt") then prompts[#prompts + 1] = d else clicks[#clicks + 1] = d end
                end
            end
        end
        return prompts, clicks
    end

    local function facePart(part)
        local r = root()
        if r then
            local p = part.Position
            r.CFrame = CFrame.lookAt(r.Position, Vector3.new(p.X, r.Position.Y, p.Z))
        end
    end

    -- what is around the cash, logged for the first few takes (COPY LOG)
    local dumpedTakes = 0
    local function dumpNear(part)
        local r = root()
        log(("  cash dist=%.1f size=%s transp=%.2f collide=%s parent=%s"):format(
            r and (r.Position - part.Position).Magnitude or -1, v3(part.Size), part.Transparency, tostring(part.CanCollide), fn(part.Parent or part)))
        local n, seen = 0, {}
        for _, o in pg:GetDescendants() do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and not o:IsDescendantOf(gui) and shown(o) then
                local t = clean(o)
                if #t > 0 and #t <= 14 and not seen[t] and n < 25 then
                    seen[t] = true
                    n += 1
                    log("  gui text: " .. t .. " | " .. fn(o))
                end
            end
        end
        n = 0
        for _, d in workspace:GetDescendants() do
            if (d:IsA("ProximityPrompt") or d:IsA("ClickDetector")) and n < 12 then
                local par = d.Parent
                local pp = par and (par:IsA("BasePart") and par.Position or (par:IsA("Attachment") and par.WorldPosition))
                if pp and (pp - part.Position).Magnitude <= 20 then
                    n += 1
                    log(("  near %s %s dist=%.1f %s"):format(d.ClassName, fn(d), (pp - part.Position).Magnitude,
                        d:IsA("ProximityPrompt") and ("action=%q obj=%q hold=%.1f"):format(d.ActionText, d.ObjectText, d.HoldDuration) or ""))
                end
            end
        end
    end

    local learn = {hold = 0.1} -- shortest key hold that took a stack so far
    local function takeCash(part)
        local r0 = root()
        log(("TAKE %s pos=%s me=%s"):format(fn(part), v3(part.Position), r0 and v3(r0.Position) or "?"))
        capture, seenIds = true, {}
        local t0, it, method = os.clock(), 0, "?"
        local prompts, clicks, scanned = {}, {}, false
        if dumpedTakes < 3 then
            dumpedTakes += 1
            pcall(dumpNear, part)
        end
        local result, usedHold = false, nil
        while os.clock() - t0 < TRY_TIME and alive and on and not cancel do
            it += 1
            usedHold = nil
            if not cashAlive(part) then result = true break end
            facePart(part)
            restoreTouch()
            local bs = takeButtons(true)
            if #bs > 0 then
                if it <= 2 then log(("  iter %d takeButtons=%d first=%s input=%s"):format(it, #bs, fn(bs[1]), lastInputName())) end
                if bs[1]:FindFirstAncestor("MovementButtons") then
                    -- touch mode: tap the real USE button, every third try hold it
                    if it % 3 == 0 then
                        holdAll({bs[1]}, 1.3, function() return not cashAlive(part) end)
                        method = "touch hold"
                    else
                        pressAll({bs[1]})
                        method = "touch tap"
                    end
                else
                    -- PC mode: press the key on the prompt plate, longer each try
                    local kc
                    for _, b in bs do
                        kc = capKey(b)
                        if kc then break end
                    end
                    if kc then
                        local want, t1 = math.min(1.4, learn.hold + 0.2 * (it - 1)), os.clock()
                        pcall(function() VIM:SendKeyEvent(true, kc, false, game) end)
                        while os.clock() - t1 < want and cashAlive(part) do task.wait() end
                        pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
                        usedHold = os.clock() - t1
                        method = "key " .. kc.Name
                    else
                        pressAll(bs)
                        method = "gui x" .. #bs
                    end
                end
                local p0 = os.clock()
                while os.clock() - p0 < 0.2 and cashAlive(part) do task.wait() end
                if not cashAlive(part) then
                    if usedHold then learn.hold = math.clamp(usedHold + 0.03, 0.08, 1.4) end
                    result = true
                    break
                end
            else
                -- no TAKE prompt on screen: look for prompts / click detectors once
                if not scanned and os.clock() - t0 > 0.4 then
                    scanned = true
                    prompts, clicks = nearbyInteract(part)
                    log(("  no TAKE button, prompts=%d clicks=%d"):format(#prompts, #clicks))
                end
                for _, p in prompts do
                    pcall(function()
                        p.HoldDuration = 0
                        p.MaxActivationDistance = 50
                        p.RequiresLineOfSight = false
                    end)
                    if fireproximityprompt then pcall(fireproximityprompt, p) method = "prompt" end
                end
                for _, c in clicks do
                    if fireclickdetector then pcall(fireclickdetector, c, 0) method = "click" end
                end
                task.wait(0.1)
            end
        end
        log(("  result=%s method=%s alive=%s"):format(tostring(result), method, tostring(cashAlive(part))))
        for k, n in pairs(seenIds) do log("  count " .. k .. " x" .. n) end
        capture, seenIds = false, {}
        return result, method
    end

    -- ===== farm: papers -> code -> keypad -> cash =====
    local KEYPAD_POS = Vector3.new(-75.8, -28.8, 127.2)  -- where you stood with the keypad open (your WATCH log)
    local FLAT = {TAKE = true, LOOT = true}

    function groundAt(x, y, z, reach)
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { lp.Character }
        params.RespectCanCollide = true
        return workspace:Raycast(Vector3.new(x, y, z), Vector3.new(0, -(reach or 60), 0), params)
    end

    local function isPlayerPart(o)
        local m = o:FindFirstAncestorOfClass("Model")
        while m do
            if Players:GetPlayerFromCharacter(m) then return true end
            m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
        end
        return false
    end

    -- papers: digit on a SurfaceGui/BillboardGui, same filter as the hub
    local function findPapers()
        local all = {}
        for _, o in workspace:GetDescendants() do
            if o:IsA("TextLabel") then
                local g = o:FindFirstAncestorWhichIsA("SurfaceGui") or o:FindFirstAncestorWhichIsA("BillboardGui")
                local part = g and (g.Adornee or g.Parent)
                if part and part:IsA("BasePart") and clean(o):match("^%d$") and not isPlayerPart(part) then
                    local normal
                    if g:IsA("SurfaceGui") then
                        normal = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(g.Face))
                    end
                    all[#all + 1] = { part = part, digit = clean(o), normal = normal }
                end
            end
        end
        local out = {}
        for a_i, a in all do
            local n = 0
            for b_i, b in all do
                if a_i ~= b_i and (a.part.Position - b.part.Position).Magnitude <= 8 then n += 1 end
            end
            local sz = a.part.Size
            if n <= 1 and math.max(sz.X, sz.Y, sz.Z) >= 1.2 then out[#out + 1] = a end
        end
        return out
    end

    local function standPoints(paper)
        local p = paper.part.Position
        local flat = paper.normal and Vector3.new(paper.normal.X, 0, paper.normal.Z)
        if not flat or flat.Magnitude < 0.3 then
            local me = root().Position
            flat = Vector3.new(me.X - p.X, 0, me.Z - p.Z)
            if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, 1) end
        end
        flat = flat.Unit
        local pts, h = {}, standHeight()
        for _, off in { flat * 3, flat * 5, -flat * 3, flat * 1.5 } do
            local x, z = p.X + off.X, p.Z + off.Z
            local hit = groundAt(x, p.Y + 4, z, 40)
            if hit then pts[#pts + 1] = hit.Position + Vector3.new(0, h, 0) end
        end
        return pts
    end

    -- the game's own CODE bar, e.g. "___0" / "__30" / "4130"
    local codeAnchor
    local function barCode()
        if not (codeAnchor and codeAnchor.Parent) then
            codeAnchor = nil
            for _, o in pg:GetDescendants() do
                if o:IsA("TextLabel") and not o:IsDescendantOf(gui) and clean(o):upper():find("^CODE") then
                    codeAnchor = o
                    break
                end
            end
        end
        if not codeAnchor then return nil end
        local labels = {}
        for _, o in codeAnchor.Parent:GetDescendants() do
            if o:IsA("TextLabel") then labels[#labels + 1] = o end
        end
        table.sort(labels, function(a, b) return a.AbsolutePosition.X < b.AbsolutePosition.X end)
        local str = ""
        for _, l in labels do str ..= clean(l) end
        str = str:upper():gsub("^CODE:?", "")
        return str:match("^[%d_]+$") and str or nil
    end

    -- fallback: digits ordered by the papers' "Paper" attribute
    local function attrCode()
        local list = {}
        for _, p in findPapers() do
            local idx = tonumber(p.part:GetAttribute("Paper"))
            if idx then list[#list + 1] = {idx, p.digit} end
        end
        if #list == 0 then return nil end
        table.sort(list, function(a, b) return a[1] < b[1] end)
        local out = {}
        for _, e in list do out[#out + 1] = e[2] end
        return table.concat(out)
    end

    -- state
    local takenPaper, paperFails = {}, {}
    local vaultOpen, roundDone, lastN = false, false, nil
    local openTries, lastOpenAt, roundStartTaken, openedAt = 0, 0, 0, 0
    local vaultGaveUpUntil = 0
    local ROUND_RETRY = 60 -- seconds: if nothing signals a new round, go again anyway
    local rs = {doneAt = 0, doneBar = nil, barWas = false, paperChk = 0, sawCash = false, guessing = false, guessTried = {}, idleSince = nil, took = {}}
    -- uses the anchor barCode() just refreshed (farmStep calls barCode() first every tick)
    local function barShown() return codeAnchor ~= nil and codeAnchor.Parent ~= nil and shown(codeAnchor) end
    local function resetRound(why)
        takenPaper, paperFails = {}, {}
        vaultOpen, roundDone, openTries = false, false, 0
        skipped, fails = {}, {}
        lastOpenAt, vaultGaveUpUntil = 0, 0
        roundStartTaken = taken
        rs.sawCash, rs.guessing, rs.guessTried, rs.idleSince, rs.took, rs.pending = false, false, {}, nil, {}, nil
        log("new round: " .. why)
    end
    local function finishRound(why)
        roundDone = true
        rs.doneAt, rs.doneBar, rs.barWas = os.clock(), barCode(), barShown()
        if rs.doneBar and #rs.doneBar > 0 and not rs.doneBar:find("_") and taken > roundStartTaken then rs.spent = rs.doneBar end
        if rs.guessing then rs.guessDone, rs.guessDoneAt = true, os.clock() end
        -- papers still lying around now belong to the round that just ended
        rs.doneSeen = {}
        for _, pp in findPapers() do rs.doneSeen[pp.part] = true end
        -- bar still has a blank (guessed code): don't hunt that digit again, wait for the next round
        if rs.doneBar and rs.doneBar:find("_") then rs.lockBar, rs.lockFrom = rs.doneBar, nil end
        log(("round done (%s), taken %d"):format(why, taken))
    end
    -- exactly one digit missing from the bar: work out which one.
    -- order: digit of a visible paper we never took, then the Paper-attribute order, then 0-9.
    -- returns full code + the digit tried
    local function guessCode(bc)
        if not bc or select(2, bc:gsub("_", "")) ~= 1 then return nil end
        if next(rs.guessTried) then return nil end -- the keypad gets ONE guess per round
        local cand, seen = {}, {}
        local function add(d)
            if d and d ~= "" and not seen[d] and not rs.guessTried[d] then
                seen[d] = true
                cand[#cand + 1] = d
            end
        end
        -- only ever a digit we can SEE: a paper we never picked up and that is still lying there.
        -- (failed ones first, digits already in the bar don't matter). no visible paper = no guess
        local left = {}
        for _, pp in findPapers() do
            if pp.part.Parent and not rs.took[pp.part] then left[#left + 1] = pp end
        end
        table.sort(left, function(a, b) return (paperFails[a.part] or 0) > (paperFails[b.part] or 0) end)
        for _, pp in left do add(pp.digit) end
        local d = cand[1]
        if not d then return nil end
        return (bc:gsub("_", d, 1)), d
    end

]==========]

-- KryptxHub PART 8/9: AutoFarm slice 4/5. Run parts 1 > 9 in order, part 9 starts the farm.
local E = getgenv and getgenv() or _G
E.__AF = E.__AF or {}
E.__AF[4] = [==========[
    -- doors: fire door-ish prompts / click detectors around a point, then the on-screen prompt word (OPEN, ...)
    local DOORWORDS = {"door", "gate", "open", "unlock", "lock", "vault", "enter"}
    local function openDoors(pos)
        local n = 0
        for _, d in workspace:GetDescendants() do
            local isP, isC = d:IsA("ProximityPrompt"), d:IsA("ClickDetector")
            if isP or isC then
                local par = d.Parent
                local pp = par and (par:IsA("BasePart") and par.Position or (par:IsA("Attachment") and par.WorldPosition))
                if pp and (pp - pos).Magnitude <= 16 then
                    local txt = (fn(d) .. " " .. (isP and (d.ActionText .. " " .. d.ObjectText) or "")):lower()
                    for _, w in DOORWORDS do
                        if txt:find(w, 1, true) then
                            n += 1
                            log("door: " .. fn(d))
                            if isP then
                                pcall(function()
                                    d.HoldDuration = 0
                                    d.MaxActivationDistance = 50
                                    d.RequiresLineOfSight = false
                                end)
                                if fireproximityprompt then pcall(fireproximityprompt, d) end
                            elseif fireclickdetector then
                                pcall(fireclickdetector, d, 0)
                            end
                            break
                        end
                    end
                end
            end
        end
        -- no executor helpers / nothing found: press the prompt word on screen if it isn't TAKE or KEYPAD
        if n == 0 or not fireproximityprompt then
            for _, o in pg:GetDescendants() do
                if o:IsA("TextLabel") or o:IsA("TextButton") then
                    if not o:IsDescendantOf(gui) and shown(o) and (o:FindFirstAncestor("Prompt") or o.Name == "USE" or o:FindFirstAncestor("USE")) then
                        local t = clean(o):upper()
                        if #t > 1 and not FLAT[t] and not t:find("KEYPAD", 1, true) then
                            local x = o
                            while x and x ~= pg and not x:IsA("GuiButton") do x = x.Parent end
                            log("door prompt: " .. fn(o) .. " | " .. t)
                            pressAll({(x and x ~= pg) and x or o})
                            n += 1
                            break
                        end
                    end
                end
            end
        end
        return n
    end

    -- papers: TP next to it, press TAKE, check the CODE bar moved
    local function paperStep(code)
        local list = findPapers()
        local hrp = root()
        if not hrp then return false end
        -- digits already in the bar (minus the ones we took ourselves) don't need a paper again
        local budget = {}
        if code then
            for d in code:gmatch("%d") do budget[d] = (budget[d] or 0) + 1 end
            for part in pairs(takenPaper) do
                for _, pp in list do
                    if pp.part == part and budget[pp.digit] then budget[pp.digit] -= 1 end
                end
            end
        end
        local todo = {}
        for _, pp in list do
            if pp.part.Parent and not takenPaper[pp.part] and (paperFails[pp.part] or 0) < 2 then
                if (budget[pp.digit] or 0) > 0 then
                    budget[pp.digit] -= 1
                else
                    todo[#todo + 1] = pp
                end
            end
        end
        if #todo == 0 then return false end
        table.sort(todo, function(a, b)
            return (a.part.Position - hrp.Position).Magnitude < (b.part.Position - hrp.Position).Magnitude
        end)
        local paper = todo[1]
        local pts = standPoints(paper)
        if #pts == 0 then
            paperFails[paper.part] = 9
            log("no ground next to paper " .. paper.digit)
            return true
        end
        local pt = pts[(paperFails[paper.part] or 0) + 1] or pts[1]
        say(("papers: going to [%s]\ncode %s"):format(paper.digit, code or "?"))
        log(("paper [%s] %s stand=%s code=%s"):format(paper.digit, v3(paper.part.Position), v3(pt), tostring(code)))
        local reached, why = moveTo(pt, hideOn)
        if not reached then
            if cancel or not on then return true end
            log("move failed: " .. tostring(why))
            paperFails[paper.part] = (paperFails[paper.part] or 0) + 1
            return true
        end
        task.wait(SETTLE)
        local r = root()
        if r and (r.Position - pt).Magnitude > 12 then
            log("rolled back after arrival (paper)")
            paperFails[paper.part] = (paperFails[paper.part] or 0) + 1
            return true
        end
        facePart(paper.part)
        local before = barCode()
        local t0, got, limit, doorTried = os.clock(), false, 2.5, false
        capture, seenIds = true, {}
        while os.clock() - t0 < limit and alive and on and not cancel do
            local bs = takeButtons()
            if #bs > 0 then
                pressAll(bs)
            elseif not doorTried and os.clock() - t0 > 0.6 then
                -- no TAKE yet: a closed door may be in the way, open whatever is next to the paper
                doorTried = true
                if openDoors(paper.part.Position) > 0 then
                    limit = 6
                    task.wait(0.8)
                end
            end
            task.wait(0.15)
            local now = barCode()
            if not paper.part.Parent or (before and now and now ~= before) then got = true break end
            if #bs > 0 and #takeButtons() == 0 then got = true break end
        end
        log(("  paper [%s] got=%s bar %s -> %s"):format(paper.digit, tostring(got), tostring(before), tostring(barCode())))
        for k, n in pairs(seenIds) do log("  count " .. k .. " x" .. n) end
        capture, seenIds = false, {}
        if got then
            takenPaper[paper.part] = true
            rs.took[paper.part] = true -- survives the takenPaper resets, used by guessCode
            say(("took [%s]\ncode %s"):format(paper.digit, tostring(barCode())))
        else
            paperFails[paper.part] = (paperFails[paper.part] or 0) + 1
        end
        sink()
        return true
    end

    -- keypad
    local function keypadOpen()
        local k = pg:FindFirstChild("Keypad")
        if not k then return false end
        local c = k:FindFirstChild("Close", true)
        return c ~= nil and c:IsA("GuiObject") and shown(c)
    end

    local function keyAction()
        local okb, all = pcall(function() return game:GetService("ContextActionService"):GetAllBoundActionInfo() end)
        if okb and type(all) == "table" then return all["Keypad"] end
    end
    local function hasKey(info, name)
        if not (info and info.inputTypes) then return false end
        for _, it in info.inputTypes do
            if tostring(it) == "Enum.KeyCode." .. name then return true end
        end
        return false
    end
    local function dumpKeypad()
        local k = pg:FindFirstChild("Keypad")
        if not k then return end
        log("--- Keypad tree")
        local info = keyAction()
        if info then
            local parts = {}
            for _, it in info.inputTypes or {} do parts[#parts + 1] = tostring(it) end
            log("bound Keypad inputs: " .. table.concat(parts, ", "))
        else
            log("no bound action named Keypad")
        end
        local n = 0
        for _, d in k:GetDescendants() do
            if d:IsA("GuiObject") and n < 90 then
                n += 1
                local txt = (d:IsA("TextLabel") or d:IsA("TextButton")) and clean(d) or ""
                local okc, found = pcall(function() return #getconnections(d.InputBegan) end)
                log(("  %s %s text=%q pos=%d,%d size=%d,%d inputConns=%s"):format(
                    d.ClassName, d.Name, txt, d.AbsolutePosition.X, d.AbsolutePosition.Y,
                    d.AbsoluteSize.X, d.AbsoluteSize.Y, okc and tostring(found) or "?"))
            end
        end
    end

    local function promptCandidates()
        local res = {}
        for _, o in pg:GetDescendants() do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and not o:IsDescendantOf(gui) and shown(o) then
                local t = clean(o):upper()
                local inPrompt = o:FindFirstAncestor("Prompt") ~= nil
                local isUse = o.Name == "USE" or o:FindFirstAncestor("USE") ~= nil
                if (inPrompt or isUse) and #t > 0 and not FLAT[t] then res[#res + 1] = o end
            end
        end
        return res
    end

    local function clickable(o)
        local x = o
        while x and x ~= pg and not x:IsA("GuiButton") do x = x.Parent end
        return (x and x ~= pg) and x or o
    end

    local function openKeypad()
        for try = 1, 3 do
            if keypadOpen() then return true end
            local cands = promptCandidates()
            log(("keypad try %d, prompt candidates: %d"):format(try, #cands))
            for _, o in cands do log("  " .. fn(o) .. " | " .. clean(o)) end
            if #cands > 0 then
                local list = {}
                for _, o in cands do
                    list[#list + 1] = clickable(o)
                    if clickable(o) ~= o then list[#list + 1] = o end
                end
                pressAll(list)
            end
            local t0 = os.clock()
            while os.clock() - t0 < 0.8 do
                if keypadOpen() then return true end
                task.wait(0.1)
            end
        end
        return keypadOpen()
    end

    -- the keypad's confirm button: by text (OK / ENTER / ...) or by name, keypad GUI first
    local OKWORDS = {OK = true, ENTER = true, SUBMIT = true, CONFIRM = true, DONE = true}
    local function findOk()
        local best
        for _, o in pg:GetDescendants() do
            if o:IsA("GuiObject") and not o:IsDescendantOf(gui) and shown(o) then
                local hit = false
                if (o:IsA("TextButton") or o:IsA("TextLabel")) and OKWORDS[clean(o):upper()] then
                    hit = true
                elseif o:IsA("GuiButton") and (OKWORDS[o.Name:upper()] or o.Name:upper():find("^OK")) then
                    hit = true
                end
                if hit then
                    local b = clickable(o)
                    if o:FindFirstAncestor("Keypad") then return b end
                    best = best or b
                end
            end
        end
        return best
    end

    -- OK on a SurfaceGui (the physical keypad): can't be tapped on screen, fire its handlers instead
    local function fireSurfaceOk()
        local n = 0
        for _, g in workspace:GetDescendants() do
            if g:IsA("SurfaceGui") then
                for _, o in g:GetDescendants() do
                    if o:IsA("GuiButton") then
                        local t = o:IsA("TextButton") and clean(o):upper() or ""
                        if OKWORDS[t] or OKWORDS[o.Name:upper()] then
                            n += 1
                            log("surface OK: " .. fn(o))
                            fireSig(o, "InputBegan", fakeInput(o, Enum.UserInputState.Begin))
                            fireSig(o, "MouseButton1Down")
                            fireSig(o, "InputEnded", fakeInput(o, Enum.UserInputState.End))
                            fireSig(o, "MouseButton1Up")
                            fireSig(o, "MouseButton1Click")
                            fireSig(o, "Activated", fakeInput(o, Enum.UserInputState.End), 1)
                        end
                    end
                end
            end
        end
        return n
    end

    local DIGIT_NAMES = {"Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"}
    local function typeKeypad(code)
        local k = pg:FindFirstChild("Keypad")
        if not k then return false, "keypad closed" end
        dumpKeypad()
        local info = keyAction()
        local usePad = hasKey(info, "KeypadOne") and not hasKey(info, "One")
        for d in code:gmatch("%d") do
            if cancel or not on then return false, "stopped" end
            local name = (usePad and "Keypad" or "") .. DIGIT_NAMES[tonumber(d) + 1]
            sendKey(Enum.KeyCode[name])
            task.wait(0.3)
        end
        task.wait(0.2)
        if hasKey(info, "KeypadEnter") and not hasKey(info, "Return") then
            sendKey(Enum.KeyCode.KeypadEnter)
        else
            sendKey(Enum.KeyCode.Return)
        end
        -- press OK until the keypad closes; dump what the keypad looks like once so we can see it
        for try = 1, 4 do
            task.wait(0.5)
            if not keypadOpen() then break end
            if try == 1 then dumpKeypad() end
            local okb = findOk()
            log("OK try " .. try .. ": " .. (okb and fn(okb) or "no gui button"))
            if okb then
                pressAll({okb})
            elseif fireSurfaceOk() == 0 then
                sendKey(try % 2 == 0 and Enum.KeyCode.KeypadEnter or Enum.KeyCode.Return)
            end
        end
        return true, "typed " .. code .. (usePad and " (keypad keys)" or " (number keys)")
    end

    local function vaultStep(code)
        if os.clock() - lastOpenAt < 6 then
            say(("code %s\nwaiting..."):format(code))
            task.wait(0.4)
            return
        end
        if openTries >= 4 then
            openTries = 0
            lastOpenAt = os.clock() + 24
            say("vault won't open. pausing 30s.\nuse WATCH while opening it by hand")
            return
        end
        lastOpenAt = os.clock()
        openTries += 1
        local hrp = root()
        if hrp and (hrp.Position - KEYPAD_POS).Magnitude > 6 then
            say(("code %s\nto the keypad"):format(code))
            local reached, why = moveTo(KEYPAD_POS, false, true)
            if not reached then
                if not (cancel or not on) then say("couldn't reach the keypad: " .. tostring(why)) end
                lastOpenAt = 0
                return
            end
            task.wait(SETTLE)
        end
        say(("code %s\nopening the keypad"):format(code))
        if not openKeypad() then
            say("couldn't open the keypad.\nCOPY LOG and send it to me")
            log("keypad did not open")
            return
        end
        local live = barCode()
        if live and #live > 0 and not live:find("_") then code = live end -- type exactly what the bar shows
        local typed, how = typeKeypad(code)
        log("typeKeypad: " .. tostring(typed) .. " " .. tostring(how))
        if not typed then
            say("keypad: " .. tostring(how) .. "\nCOPY LOG and send it to me")
            return
        end
        local t0 = os.clock()
        while os.clock() - t0 < 4 and alive and on and not cancel do
            if not keypadOpen() then break end
            task.wait(0.2)
        end
        if keypadOpen() then
            log("keypad still open after typing, closing it")
            local c = pg:FindFirstChild("Keypad") and pg.Keypad:FindFirstChild("Close", true)
            if c then pressAll({c}) end
        end
        restoreTouch()
        vaultOpen, openedAt, roundStartTaken = true, os.clock(), taken
        say(("typed %s\nvault should be open"):format(code))
    end

    -- where to stand to take a stack: on the real surface at/next to it. the stack's centre is
    -- about floor level, so standing "centre + stand height" put the feet inside the floor
    local function cashStand(part)
        local h = standHeight()
        local pos, sz = part.Position, part.Size
        local topY = pos.Y + sz.Y / 2
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = { lp.Character }
        params.RespectCanCollide = true
        local spots = {Vector3.zero, Vector3.new(2.5, 0, 0), Vector3.new(-2.5, 0, 0), Vector3.new(0, 0, 2.5), Vector3.new(0, 0, -2.5)}
        for _, off in spots do
            local x, z = pos.X + off.X, pos.Z + off.Z
            local hit = workspace:Raycast(Vector3.new(x, topY + 3, z), Vector3.new(0, -(sz.Y + 14), 0), params)
            if hit and hit.Position.Y <= topY + 0.5 and topY - hit.Position.Y <= 10 then
                return Vector3.new(x, hit.Position.Y + h, z)
            end
        end
        -- no floor found: stand on top of the stack rather than in it
        return Vector3.new(pos.X, topY + h, pos.Z)
    end

    -- the vault is on another level. walk the real route (door, stairs) instead of cutting
    -- straight through the ground, which is what left the character stuck in the floor
    local function bunkerRoute(to)
        local hrp = root()
        if not hrp then return nil, "no character" end
        local h = standHeight()
        local from = hrp.Position - Vector3.new(0, h, 0)
        local goal = to - Vector3.new(0, h, 0)
        local status = "?"
        for _, radius in {1.5, 1} do -- stairwells are narrow, retry slimmer
            local path = PFS:CreatePath({AgentRadius = radius, AgentHeight = 5, AgentCanJump = true})
            local okp, perr = pcall(function() path:ComputeAsync(from, goal) end)
            status = okp and tostring(path.Status):gsub("Enum.PathStatus.", "") or ("error " .. tostring(perr))
            -- a "Closest..." path still leads to the nearest reachable spot (usually the stairs)
            if okp and (path.Status == Enum.PathStatus.Success or status:find("Closest")) then
                local pts = {}
                for _, wp in path:GetWaypoints() do
                    pts[#pts + 1] = wp.Position + Vector3.new(0, h, 0)
                end
                if #pts > 0 then return pts, status end
            end
        end
        return nil, status
    end

    -- nearest door-ish prompt (OPEN) to us, and a standing spot a few studs in front of it
    local function doorSpot()
        local hrp = root()
        if not hrp then return nil end
        local best, bd
        for _, d in workspace:GetDescendants() do
            if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
                local par = d.Parent
                local pp = par and (par:IsA("BasePart") and par.Position or (par:IsA("Attachment") and par.WorldPosition))
                if pp then
                    local txt = (fn(d) .. " " .. (d:IsA("ProximityPrompt") and (d.ActionText .. " " .. d.ObjectText) or "")):lower()
                    local isDoor = txt:find("door", 1, true) or txt:find("hatch", 1, true) or txt:find("open", 1, true)
                    local other = txt:find("keypad", 1, true) or txt:find("paper", 1, true) or txt:find("take", 1, true)
                    if isDoor and not other then
                        local dd = (pp - hrp.Position).Magnitude
                        if dd < 150 and (not bd or dd < bd) then best, bd = pp, dd end
                    end
                end
            end
        end
        if not best then return nil end
        local flat = Vector3.new(hrp.Position.X - best.X, 0, hrp.Position.Z - best.Z)
        flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
        local x, z = best.X + flat.X * 3, best.Z + flat.Z * 3
        local hit = groundAt(x, best.Y + 2, z, 14)
        local y = hit and (hit.Position.Y + standHeight()) or best.Y
        return best, Vector3.new(x, y, z)
    end

]==========]

-- KryptxHub PART 9/9: AutoFarm slice 5/5. Run parts 1 > 9 in order, part 9 starts the farm.
local E = getgenv and getgenv() or _G
E.__AF = E.__AF or {}
E.__AF[5] = [==========[
    -- replay the route taught with REC ROUTE: fly to its start (the keypad), follow it to the cash room
    local function goDownSaved()
        local hrp = root()
        if not (hrp and recRoute and #recRoute >= 2) then return false, "no saved route" end
        local first, last = recRoute[1], recRoute[#recRoute]
        if (hrp.Position - first).Magnitude > 6 then
            local okm, whym = moveTo(first, false, true)
            if not okm then return false, whym or "couldn't reach the route start" end
        end
        say("going down the saved route...")
        log(("saved route: %d points %s -> %s"):format(#recRoute, v3(first), v3(last)))
        return moveTo(last, false, true, recRoute)
    end

    local function enterBunker(stand)
        if recRoute and #recRoute >= 2 then
            local okd, whyd = goDownSaved()
            if not okd then return false, whyd end
            return moveTo(stand, false, true)
        end
        local t0 = os.clock()
        local pressed = 0
        while alive and on and not cancel and os.clock() - t0 < 8 do
            local route, status = bunkerRoute(stand)
            if route then
                local r0 = root()
                log(("bunker route: %d waypoints (%s) from %s to %s"):format(#route, tostring(status), r0 and v3(r0.Position) or "?", v3(stand)))
                say("going down the stairs...")
                return moveTo(stand, false, true, route)
            end
            log("no route to the cash yet: " .. tostring(status))
            -- door shut: walk to it, press OPEN
            local pp, spot = doorSpot()
            if pp then
                local hrp = root()
                if hrp and (pp - hrp.Position).Magnitude > 7 then
                    local r2 = bunkerRoute(spot)
                    say("going to the bunker door...")
                    log(("to the door %s via %s"):format(v3(pp), r2 and (#r2 .. " waypoints") or "straight line"))
                    moveTo(spot, false, true, r2)
                    if cancel or not on then return false, "stopped" end
                end
                local r1 = root()
                pressed += 1
                local n = openDoors(r1 and r1.Position or pp)
                log(("pressed the door (try %d, %d targets)"):format(pressed, n))
            else
                log("no door prompt found near us")
            end
            say("waiting for the bunker door to open...")
            task.wait(0.5)
        end
        if cancel or not on or not alive then return false, "stopped" end
        -- nothing walkable found: fly straight there with collisions off (never through the ground solid)
        log("no stairs route found, flying in with noclip")
        say("no route found, flying in")
        return moveTo(stand, false, true)
    end

    local function cashStep(list, hrp)
        table.sort(list, function(a, b)
            return (a.Position - hrp.Position).Magnitude < (b.Position - hrp.Position).Magnitude
        end)
        local part = list[1]
        local stand = cashStand(part)
        local dist = (stand - hrp.Position).Magnitude
        say(("cash: taken %d, %d left\nspeed %d"):format(taken, #list, math.floor(SPEED)))
        if dist > 2.5 then
            local keepSpeed, keepCap = SPEED, capSpeed
            local reached, why
            if math.abs(stand.Y - hrp.Position.Y) > 8 then
                -- different level (the bunker below): door, then stairs
                reached, why = enterBunker(stand)
            else
                -- already inside: fly between stacks without collisions
                reached, why = moveTo(stand, false, true)
            end
            local r = root()
            local rolled = reached and r and (r.Position - stand).Magnitude > 12
            if not reached or rolled then
                if cancel or not on then return end
                -- blocked / rolled back at the cash: the vault is probably still closed. don't punish the speed
                SPEED, capSpeed = keepSpeed, keepCap
                if why == "no route" then
                    -- door not open yet: don't go re-typing the code, just ask again
                    task.wait(0.5)
                    return
                end
                vaultOpen = false
                lastOpenAt = 0
                log("blocked at the cash (" .. tostring(why or "rolled back") .. "), back to the keypad")
                return
            end
            if dist > 30 then
                task.wait(SETTLE)
                standUp() -- last check: out of the floor before we start pressing TAKE
            end
        end
        local got, how = takeCash(part)
        if got then
            taken += math.max(1, #list - #cashStacks())
            say(("cash: taken %d via %s"):format(taken, how))
        else
            fails[part] = (fails[part] or 0) + 1
            if fails[part] >= 2 then skipped[part] = true end
            say("cash take failed. COPY LOG and send it to me")
        end
    end

    local function farmStep()
        local hrp = root()
        if not hrp then say("no character") task.wait(1) return end
        -- damage detector: no money yet and cash is there -> take it first, then disappear; otherwise disappear now
        if dmg.at > dmg.handled and os.clock() > dmg.cool then
            dmg.handled = dmg.at
            if vaultOpen and taken <= roundStartTaken and #cashStacks() > 0 then
                dmg.afterCash = true
                log("damage: no money yet, taking the cash first")
            else
                vanish("hit")
                return
            end
        end
        if dmg.afterCash and (roundDone or taken > roundStartTaken or not vaultOpen) then
            dmg.afterCash = false
            vanish("cash taken")
            return
        end
        local bc = barCode()
        local n = bc and select(2, bc:gsub("%d", "")) or nil
        local fresh = n ~= nil and (n == 0 or (lastN ~= nil and n < lastN))
        if n and lastN and n < lastN then
            resetRound("code bar reset")
        end
        if n then lastN = n end
        if fresh then
            rs.spent, rs.opened, rs.guessDone, rs.waitFrom, rs.took = nil, false, false, nil, {} -- new code coming
            rs.guessTried, rs.pending = {}, nil
            rs.lockBar, rs.lockFrom = nil, nil
        elseif bc and #bc > 0 and not bc:find("_") and taken > roundStartTaken then
            rs.spent = bc -- cash was taken with this code, don't type it again
        end
        if rs.guessDone and os.clock() - (rs.guessDoneAt or 0) > 60 then rs.guessDone = false end
        if roundDone then
            local why
            local vis = barShown()
            if vis and not rs.barWas then
                why = "code bar reappeared"
            elseif rs.doneBar and bc and bc ~= rs.doneBar then
                why = "code bar changed"
            elseif #cashStacks() > 0 then
                why = "cash restocked"
            elseif os.clock() - rs.paperChk > 0.5 then
                rs.paperChk = os.clock()
                for _, pp in findPapers() do
                    if pp.part.Parent and not takenPaper[pp.part] and not (rs.doneSeen and rs.doneSeen[pp.part]) then why = "papers are back" break end
                end
            end
            if not why and os.clock() - rs.doneAt > ROUND_RETRY then why = "retry timer" end
            rs.barWas = vis
            if why then
                resetRound(why)
                return
            end
            say(("round done, taken %d\nnext round check in %ds"):format(taken, math.max(0, math.ceil(ROUND_RETRY - (os.clock() - rs.doneAt)))))
            task.wait(0.15)
            return
        end
        if hrp.Position.Y < -50 and not holdCF and not vaultOpen and os.clock() > vaultGaveUpUntil then
            vaultOpen, openedAt = true, os.clock()
        end
        if vaultOpen then
            local list = cashStacks()
            if #list > 0 then
                rs.sawCash = true
                cashStep(list, hrp)
                return
            end
            pcall(logVaultSearch)
            if recRoute and #recRoute >= 2 and taken <= roundStartTaken and hrp.Position.Y > recRoute[#recRoute].Y + 8 then
                local okd, whyd = goDownSaved()
                if not okd then
                    if cancel or not on then return end
                    log("saved route failed: " .. tostring(whyd))
                    task.wait(1)
                end
                return
            end
            -- cash taken, or every stack we saw is gone (last take timed out but it went through)
            if taken > roundStartTaken or (rs.sawCash and #cashStacks(true) == 0) then
                finishRound(taken > roundStartTaken and "cash taken" or "vault looted")
                return
            end
            if os.clock() - openedAt > (rs.guessing and 5 or 12) then
                vaultOpen = false
                vaultGaveUpUntil = os.clock() + (rs.guessing and 3 or 30)
                log("vault open but no cash showed up")
            else
                say(recRoute and "vault open, waiting for cash" or "vault open, no cash seen yet.\nstop, tap REC ROUTE, walk down once")
                task.wait(0.4)
            end
            return
        end
        local full = bc and #bc > 0 and not bc:find("_")
        -- round finished on a guessed code: the bar keeps its blank, that digit is not coming back
        if rs.lockBar and (bc == nil or bc == rs.lockBar) then
            rs.lockFrom = rs.lockFrom or os.clock()
            if os.clock() - rs.lockFrom < 45 then
                say("round finished\nwaiting for the next code")
                task.wait(0.2)
                return
            end
            rs.lockBar, rs.lockFrom = nil, nil -- bar never changed, go again
        end
        -- the vault was opened once with this code (money or not): never back to the keypad, hunt the next code
        if full and ((rs.opened and bc == rs.openedCode) or (rs.spent and bc == rs.spent)) then
            rs.waitFrom = rs.waitFrom or os.clock()
            if os.clock() - rs.waitFrom < 45 then
                if paperStep(nil) then return end
                say("vault done\nlooking for the next code")
                task.wait(0.2)
                return
            end
            rs.opened, rs.spent, rs.waitFrom = false, nil, nil -- bar never changed: maybe the code is fixed, try again
        end
        if not full then
            if paperStep(bc) then
                rs.idleSince = nil
                return
            end
            rs.idleSince = rs.idleSince or os.clock()
            -- a paper can't be picked up and one digit is missing: try the likely digits on the keypad
            local gaveUp = false
            for _, n in pairs(paperFails) do
                if n >= 2 then gaveUp = true break end
            end
            if not rs.guessDone and (gaveUp or os.clock() - rs.idleSince > 2) then
                if not rs.pending then
                    local guess, d = guessCode(bc)
                    if guess then rs.pending = {guess, d} end
                end
                if rs.pending then
                    rs.guessing = true
                    openTries = 0
                    say(("code %s\nmissing digit, trying %s"):format(bc, rs.pending[2]))
                    log(("guess: bar %s -> %s"):format(bc, rs.pending[1]))
                    vaultStep(rs.pending[1])
                    if vaultOpen then -- typed: that was the one try this round
                        rs.guessTried[rs.pending[2]] = true
                        rs.pending = nil
                    end
                    return
                end
            end
            -- last digit can't be found: abandon it, only look for papers (failed ones stay abandoned)
            say(("code %s\nlooking for papers..."):format(tostring(bc)))
            task.wait(0.5)
            return
        end
        rs.guessing = false
        vaultStep(bc)
        if vaultOpen then rs.opened, rs.openedCode = true, bc end
    end

    -- WATCH: 40s recorder. stand at the vault, press WATCH, do it by hand, then COPY LOG
    local function btnSet()
        local set = {}
        for _, o in pg:GetDescendants() do
            if o:IsA("GuiButton") and not o:IsDescendantOf(gui) and shown(o) then
                local txt = o:IsA("TextButton") and o.Text or ""
                if txt == "" then
                    for _, c in o:GetDescendants() do
                        if c:IsA("TextLabel") and c.Text ~= "" then txt = c.Text break end
                    end
                end
                set[fn(o) .. " | " .. (txt:gsub("<[^>]+>", "")) .. " | " .. o.ClassName] = true
            end
        end
        return set
    end
    local D_lastBar
    local watching = false
    watchBtn.Activated:Connect(function()
        if watching then return end
        watching = true
        watchBtn.Text = "WATCHING"
        say("watching 40s. do it by hand now")
        task.spawn(function()
            local wcons = {}
            local okw, e = pcall(function()
                log("=== WATCH start")
                capture, seenIds = true, {}
                log("bar code: " .. tostring(barCode()) .. "  attr code: " .. tostring(attrCode()))
                local r = root()
                if r then log("me: " .. v3(r.Position)) end
                local prev = btnSet()
                for k in pairs(prev) do log("btn(start) " .. k) end
                local added = 0
                wcons[#wcons + 1] = pg.DescendantAdded:Connect(function(o)
                    if added < 80 and o:IsA("GuiObject") then added += 1 log("gui+ " .. o.ClassName .. " " .. fn(o)) end
                end)
                local dumped, prevWords = false, {}
                local t0 = os.clock()
                while alive and os.clock() - t0 < 40 do
                    task.wait(0.4)
                    local cur = btnSet()
                    for k in pairs(cur) do if not prev[k] then log("btn+ " .. k) end end
                    for k in pairs(prev) do if not cur[k] then log("btn- " .. k) end end
                    prev = cur
                    local words = {}
                    for _, o in promptCandidates() do words[clean(o)] = fn(o) end
                    for w, path in pairs(words) do if not prevWords[w] then log("prompt word+ " .. w .. " (" .. path .. ")") end end
                    prevWords = words
                    if keypadOpen() and not dumped then
                        dumped = true
                        dumpKeypad()
                    end
                    local b = barCode()
                    if b and b ~= D_lastBar then
                        D_lastBar = b
                        log("bar code now " .. b)
                    end
                end
                describeCash()
            end)
            if not okw then log("watch error: " .. tostring(e)) end
            for _, c in wcons do pcall(function() c:Disconnect() end) end
            for k, n in pairs(seenIds) do log("count " .. k .. " x" .. n) end
            capture, seenIds = false, {}
            log("=== WATCH end")
            watching = false
            watchBtn.Text = "WATCH"
            say("watch done. COPY LOG")
        end)
    end)

    task.spawn(function()
        while alive do
            if on and not busy then
                busy, cancel = true, false
                local okc, ec = xpcall(farmStep, function(e) return debug.traceback(tostring(e), 2) end)
                if not okc then
                    say("error: " .. tostring(ec))
                    log("error: " .. tostring(ec))
                    task.wait(1)
                end
                local hum = humanoid()
                if hum then hum.PlatformStand = false end
                busy = false
            end
            if holdCF and not busy and (not on or not hideOn) then
                busy, cancel = true, false
                pcall(surface)
                local hum = humanoid()
                if hum then hum.PlatformStand = false end
                busy = false
            end
            task.wait(on and 0.03 or 0.4)
        end
    end)

    -- skipped stacks get another chance every 20s
    task.spawn(function()
        while alive do
            task.wait(20)
            skipped, fails = {}, {}
        end
    end)

    dbgExtra = function()
        return ("vaultOpen=%s roundDone=%s taken=%d code=%s"):format(tostring(vaultOpen), tostring(roundDone), taken, tostring(barCode()))
    end

    -- sampler: logs when something changes (or every 3s) and catches "stuck in the floor"
    task.spawn(function()
        local lastP, lastKey, lastT, badSince = nil, "", 0, nil
        while alive do
            task.wait(0.3)
            local hrp, hum = root(), humanoid()
            if hrp and hum then
                local p = hrp.Position
                local st = stateName(hum)
                local key = table.concat({st, tostring(hum.PlatformStand), tostring(on), tostring(busy),
                    tostring(holdCF ~= nil), tostring(noclip), status.Text}, "|")
                if not lastP or (p - lastP).Magnitude > 2 or key ~= lastKey or os.clock() - lastT > 3 then
                    dbg(dbgLine())
                    lastP, lastKey, lastT = p, key, os.clock()
                end
                local sunk = false
                if not holdCF and not noclip then
                    local sh = standHeight()
                    local minY = p.Y - sh - 1
                    for _, fy in floorsAbove(p, minY, sh + 8) do
                        if fy >= minY then
                            sunk = (p.Y - fy) < (sh - 1.2)
                            break
                        end
                    end
                end
                local still = hrp.AssemblyLinearVelocity.Magnitude < 2
                if not holdCF and not noclip and still and sunk and (LIMP[st] or insideParts(p) ~= "-") then
                    badSince = badSince or os.clock()
                    if os.clock() - badSince > 1 and os.clock() - lastUnstick > 2.5 then
                        dbg("STUCK: " .. dbgLine())
                        for _, q in lp.Character:GetDescendants() do
                            if q:IsA("BasePart") then
                                dbg(("  part %s collide=%s anchored=%s pos=%s"):format(q.Name, tostring(q.CanCollide), tostring(q.Anchored), v3(q.Position)))
                            end
                        end
                        say("stuck in the floor, unsticking")
                        unstick("auto")
                        badSince = nil
                    end
                else
                    badSince = nil
                end
            end
        end
    end)

    env.cashStop = function()
        alive, on, cancel = false, false, true
        env.cashApi = nil
        local hrpC = root()
        if holdCF and hrpC then
            hrpC.CFrame = holdCF + Vector3.new(0, surfY and (surfY - holdCF.Position.Y) or HIDE_DEPTH, 0)
        end
        holdCF = nil
        noclip = false
        ncRestore()
        local hum = humanoid()
        if hum then hum.PlatformStand = false end
        for _, c in conns do pcall(function() c:Disconnect() end) end
        pcall(function() gui:Destroy() end)
    end
end)

if not ok then
    warn("AUTOCASH ERROR: " .. tostring(err))
    pcall(function()
        local g = Instance.new("ScreenGui")
        g.Name = "AutoCashErr"
        g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 0, 120)
        l.Position = UDim2.new(0, 0, 0.3, 0)
        l.BackgroundColor3 = Color3.new(0, 0, 0)
        l.TextColor3 = Color3.new(1, 0.3, 0.3)
        l.TextWrapped = true
        l.TextSize = 14
        l.Text = tostring(err)
        l.Parent = g
    end)
end
]==========]

for i = 1, 5 do
    if type(E.__AF[i]) ~= "string" then
        warn("KryptxHub: AutoFarm part " .. (i + 4) .. " is missing, run parts 5 to 8 first, in order")
        return
    end
end
local code = table.concat(E.__AF)
E.__AF = nil
local f, e = loadstring(code, "=AutoFarm")
if not f then
    warn("AutoFarm compile error: " .. tostring(e))
    return
end
f()

]============]
pcall(writefile, "KryptxHub.lua", SOURCE)

-- errors go on screen too (phones have no console): tap the red box to copy it and close it
local function report(msg)
    local exe = "?"
    pcall(function() exe = table.concat({ identifyexecutor() }, " ") end)
    msg = "exec=" .. exe .. "\n" .. tostring(msg)
    warn("KryptxHub: " .. msg)
    pcall(function()
        local g = Instance.new("ScreenGui")
        g.Name = "KryptxHubError"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 1000001
        g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.92, 0, 0.6, 0)
        b.Position = UDim2.new(0.04, 0, 0.2, 0)
        b.BackgroundColor3 = Color3.fromRGB(110, 18, 30)
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Font = Enum.Font.Code
        b.TextSize = 14
        b.TextWrapped = true
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextYAlignment = Enum.TextYAlignment.Top
        b.Text = ("KryptxHub error (tap to copy + close):\n" .. msg):sub(1, 1800)
        b.Parent = g
        b.Activated:Connect(function()
            if setclipboard then pcall(setclipboard, msg) end
            g:Destroy()
        end)
    end)
end

local fn, err = loadstring(SOURCE, "=KryptxHub")
if not fn then
    report("compile error (is the paste cut off?): " .. tostring(err))
    return
end
local okr, errr = xpcall(fn, function(e) return debug.traceback(tostring(e), 2) end)
if not okr then report("runtime error: " .. tostring(errr)) end

-- if the fade-in never ran (something broke half way) show the hub anyway
task.delay(2.5, function()
    pcall(function()
        local E = getgenv and getgenv() or _G
        local g = E.kryptxGui
        local p = g and (g:FindFirstChildWhichIsA("CanvasGroup") or g:FindFirstChildWhichIsA("Frame"))
        if p and p.Visible and p.ClassName == "CanvasGroup" and p.GroupTransparency > .9 then
            p.GroupTransparency = 0
            warn("KryptxHub: the intro never ran, forced the hub visible")
        end
    end)
end)
