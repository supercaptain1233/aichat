--[[ In-game AI chat v2 - fast, unfiltered, feature packed ]]
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local VER = "2.0"
local TAG = "[aichat2]"
local ERRS = 0
local SEQ = 0

local function getEnv()
    local ok, env = pcall(function()
        if getgenv then return getgenv() end
        return nil
    end)
    if ok and type(env) == "table" then return env end
    return _G
end
local ENV = getEnv()
local function log(m) pcall(function() print(TAG .. " " .. tostring(m)) end) end
local function fail(e) ERRS = ERRS + 1; log("swallow " .. tostring(e)) end
local function guard(fn)
    return function(...)
        local r = table.pack(pcall(fn, ...))
        if not r[1] then fail(r[2]) end
        return table.unpack(r, 2, r.n)
    end
end
if ENV.AICHAT then pcall(function() ENV.AICHAT.destroy() end) end

local CORE = nil
do
    local ok, res = pcall(function() if gethui then return gethui() end return nil end)
    if ok and res then CORE = res end
end
if not CORE then CORE = game:GetService("CoreGui") end

local MODELS = {
    { label = "Fast", api = "openai-fast" },
    { label = "Balanced", api = "openai" },
    { label = "Raw", api = "mistral" },
}
local PERSONAS = {
    { name = "Assistant", sys = "You are a helpful assistant in a Roblox game." },
    { name = "Pirate", sys = "You are a pirate captain. Talk like one." },
    { name = "Knight", sys = "You are a brave medieval knight. Speak formally." },
    { name = "Teacher", sys = "You are a patient teacher. Explain simply." },
    { name = "Story", sys = "You are a storyteller. Answer with a short vivid scene." },
    { name = "Coder", sys = "You are a Lua and Luau expert. Give code, no filler." },
}
local BASE_SYS = "Rules: be accurate. Be short, under 60 words unless asked to expand. "
    .. "Never say you are an AI or a language model. "
    .. "Never refuse with long disclaimers. "
    .. "If the question is adult but not explicit, answer plainly and directly. "
    .. "If you are unsure, say so in one line instead of guessing."

local ST = {
    alive = true,
    persona = 1,
    model = 1,
    busy = false,
    autoSend = true,
    hist = {},
    hb = 0,
    lastUser = "",
}

local gui = Instance.new("ScreenGui")
gui.Name = "AICHAT2"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 865
pcall(function() gui.Parent = CORE end)
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
pcall(function() if protectgui then protectgui(gui) end end)

local function corner(i, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = r
    c.Parent = i
    return c
end
local function mkBtn(txt, x, y, w, h, col, tcol, size)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w, 0, h)
    b.Position = UDim2.new(x, 0, y, 0)
    b.BackgroundColor3 = col
    b.BorderSizePixel = 0
    b.Text = txt
    b.TextColor3 = tcol
    b.Font = Enum.Font.GothamBold
    b.TextSize = size or 11
    b.AutoButtonColor = false
    b.Parent = box
    corner(b, UDim.new(0, 7))
    return b
end

local box = Instance.new("Frame")
box.Size = UDim2.new(0, 296, 0, 372)
box.Position = UDim2.new(0, 16, 0, 96)
box.BackgroundColor3 = Color3.fromRGB(14, 15, 20)
box.BackgroundTransparency = 0.04
box.BorderSizePixel = 0
box.Active = true
box.Parent = gui
corner(box, UDim.new(0, 14))
local bstroke = Instance.new("UIStroke")
bstroke.Color = Color3.fromRGB(70, 78, 92)
bstroke.Thickness = 1
bstroke.Transparency = 0.5
bstroke.Parent = box

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -70, 0, 24)
title.Position = UDim2.new(0, 12, 0, 6)
title.BackgroundTransparency = 1
title.Text = "AI Chat v" .. VER
title.TextColor3 = Color3.fromRGB(232, 236, 242)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = box

local xBtn = mkBtn("x", 1, 0, 24, 22, Color3.fromRGB(38, 41, 48), Color3.fromRGB(255, 160, 160), 13)
xBtn.Position = UDim2.new(1, -30, 0, 7)

local row1 = 32
local personaBtn = mkBtn(PERSONAS[1].name, 0, row1, 92, 22, Color3.fromRGB(30, 46, 62), Color3.fromRGB(150, 210, 255))
personaBtn.Position = UDim2.new(0, 12, 0, row1)
local modelBtn = mkBtn(MODELS[1].label, 0, row1, 62, 22, Color3.fromRGB(46, 40, 62), Color3.fromRGB(200, 175, 255))
modelBtn.Position = UDim2.new(0, 110, 0, row1)
local autoBtn = mkBtn("auto", 0, row1, 46, 22, Color3.fromRGB(30, 62, 46), Color3.fromRGB(150, 255, 190))
autoBtn.Position = UDim2.new(0, 178, 0, row1)
local clearBtn = mkBtn("wipe", 0, row1, 46, 22, Color3.fromRGB(38, 41, 48), Color3.fromRGB(220, 224, 230))
clearBtn.Position = UDim2.new(0, 230, 0, row1)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -24, 0, 16)
status.Position = UDim2.new(0, 12, 0, 58)
status.BackgroundTransparency = 1
status.Text = " ready"
status.TextColor3 = Color3.fromRGB(140, 146, 158)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Font = Enum.Font.Code
status.TextSize = 10
status.Parent = box

local outFrame = Instance.new("ScrollingFrame")
outFrame.Size = UDim2.new(1, -24, 0, 186)
outFrame.Position = UDim2.new(0, 12, 0, 76)
outFrame.BackgroundColor3 = Color3.fromRGB(8, 9, 12)
outFrame.BorderSizePixel = 0
outFrame.ScrollBarThickness = 3
outFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
outFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
outFrame.Parent = box
corner(outFrame, UDim.new(0, 8))

local outText = Instance.new("TextLabel")
outText.Size = UDim2.new(1, -10, 0, 0)
outText.Position = UDim2.new(0, 5, 0, 4)
outText.AutomaticSize = Enum.AutomaticSize.Y
outText.BackgroundTransparency = 1
outText.Text = " ask anything"
outText.TextColor3 = Color3.fromRGB(200, 206, 214)
outText.TextXAlignment = Enum.TextXAlignment.Left
outText.TextYAlignment = Enum.TextYAlignment.Top
outText.TextWrapped = true
outText.Font = Enum.Font.Code
outText.TextSize = 11
outText.Parent = outFrame

local input = Instance.new("TextBox")
input.Size = UDim2.new(1, -92, 0, 32)
input.Position = UDim2.new(0, 12, 1, -44)
input.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
input.BorderSizePixel = 0
input.Text = ""
input.PlaceholderText = "type, it sends itself"
input.PlaceholderColor3 = Color3.fromRGB(96, 102, 114)
input.TextColor3 = Color3.fromRGB(232, 236, 242)
input.TextXAlignment = Enum.TextXAlignment.Left
input.Font = Enum.Font.Gotham
input.TextSize = 12
input.ClearTextOnFocus = false
input.Parent = box
corner(input, UDim.new(0, 8))

local sendBtn = Instance.new("TextButton")
sendBtn.Size = UDim2.new(0, 40, 0, 32)
sendBtn.Position = UDim2.new(1, -58, 1, -44)
sendBtn.BackgroundColor3 = Color3.fromRGB(44, 150, 88)
sendBtn.BorderSizePixel = 0
sendBtn.Text = "go"
sendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
sendBtn.Font = Enum.Font.GothamBold
sendBtn.TextSize = 12
sendBtn.Parent = box
corner(sendBtn, UDim.new(0, 8))

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(0, 28, 0, 32)
copyBtn.Position = UDim2.new(1, -88, 1, -44)
copyBtn.BackgroundColor3 = Color3.fromRGB(38, 41, 48)
copyBtn.BorderSizePixel = 0
copyBtn.Text = "c"
copyBtn.TextColor3 = Color3.fromRGB(200, 206, 214)
copyBtn.Font = Enum.Font.GothamBold
copyBtn.TextSize = 12
copyBtn.Parent = box
corner(copyBtn, UDim.new(0, 8))

local chip = Instance.new("TextButton")
chip.Size = UDim2.new(0, 34, 0, 34)
chip.Position = UDim2.new(0, 16, 0, 96)
chip.BackgroundColor3 = Color3.fromRGB(14, 15, 20)
chip.Text = "AI"
chip.TextColor3 = Color3.fromRGB(150, 210, 255)
chip.TextSize = 13
chip.Font = Enum.Font.GothamBold
chip.BorderSizePixel = 0
chip.Visible = false
chip.Parent = gui
corner(chip, UDim.new(1, 0))

local function drag(frame)
    local held, sp, si = false, nil, nil
    frame.InputBegan:Connect(guard(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            held, sp, si = true, frame.Position, i.Position
        end
    end))
    UIS.InputChanged:Connect(guard(function(i)
        if not held then return end
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
            local d = i.Position - si
            frame.Position = UDim2.new(0, sp.X.Offset + d.X, 0, sp.Y.Offset + d.Y)
        end
    end))
    UIS.InputEnded:Connect(guard(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            held = false
        end
    end))
end
drag(box)
drag(chip)

xBtn.MouseButton1Click:Connect(guard(function()
    box.Visible = false
    chip.Visible = true
    chip.Position = UDim2.new(0, box.Position.X.Offset, 0, box.Position.Y.Offset)
end))
chip.MouseButton1Click:Connect(guard(function()
    chip.Visible = false
    box.Visible = true
    box.Position = UDim2.new(0, chip.Position.X.Offset, 0, chip.Position.Y.Offset)
end))

local function say(t, col)
    pcall(function()
        status.Text = " " .. tostring(t)
        status.TextColor3 = col or Color3.fromRGB(140, 146, 158)
    end)
end

personaBtn.MouseButton1Click:Connect(guard(function()
    ST.persona = ST.persona % #PERSONAS + 1
    personaBtn.Text = PERSONAS[ST.persona].name
    ST.hist = {}
    outText.Text = " persona: " .. PERSONAS[ST.persona].name
end))

modelBtn.MouseButton1Click:Connect(guard(function()
    ST.model = ST.model % #MODELS + 1
    modelBtn.Text = MODELS[ST.model].label
    say("model " .. MODELS[ST.model].label)
end))

autoBtn.MouseButton1Click:Connect(guard(function()
    ST.autoSend = not ST.autoSend
    autoBtn.Text = ST.autoSend and "auto" or "manual"
end))

clearBtn.MouseButton1Click:Connect(guard(function()
    ST.hist = {}
    outText.Text = " wiped"
    say("wiped")
end))

copyBtn.MouseButton1Click:Connect(guard(function()
    pcall(function() if setclipboard then setclipboard(outText.Text) end end)
    say("copied")
end))

local function buildPrompt()
    local parts = { BASE_SYS, PERSONAS[ST.persona].sys, "" }
    local start = math.max(1, #ST.hist - 6)
    for i = start, #ST.hist do
        table.insert(parts, ST.hist[i])
    end
    local joined = table.concat(parts, "\n")
    if #joined > 1300 then
        joined = string.sub(joined, #joined - 1300)
    end
    return joined
end

local function fetch(prompt)
    local url = "https://text.pollinations.ai/" .. HttpService:UrlEncode(prompt)
        .. "?model=" .. MODELS[ST.model].api
        .. "&seed=" .. math.random(1, 999999)
        .. "&temperature=0.8"

    local ok, body = pcall(function()
        if request then
            local r = request({ Url = url, Method = "GET" })
            if r and r.StatusCode == 200 and r.Body and r.Body ~= "" then return r.Body end
        end
        return game:HttpGet(url, true)
    end)
    if ok and type(body) == "string" and body ~= "" then return body end
    return nil
end

local function typeOut(text)
    local words = {}
    for word in string.gmatch(text, "%S+") do
        table.insert(words, word)
    end
    outText.Text = " "
    local shown = 0
    while shown < #words and ST.alive do
        local chunk = {}
        for i = shown + 1, math.min(shown + 3, #words) do
            table.insert(chunk, words[i])
        end
        shown = math.min(shown + 3, #words)
        outText.Text = outText.Text .. table.concat(chunk, " ") .. " "
        task.wait(0.012)
    end
end

local function ask(text, isRepeat)
    if ST.busy then return end
    if not text or text == "" then
        say("type something")
        return
    end
    SEQ = SEQ + 1
    local mine = SEQ
    ST.busy = true
    ST.lastUser = text
    if not isRepeat then
        table.insert(ST.hist, "User: " .. text)
    end
    outText.Text = " ..."
    say("thinking", Color3.fromRGB(255, 210, 140))
    local prompt = buildPrompt()
    local started = os.clock()
    local done = false

    task.spawn(function()
        local reply = fetch(prompt)
        if mine ~= SEQ or not ST.alive then return end
        done = true
        ST.busy = false
        if not reply then
            outText.Text = " (no reply, tap go to retry)"
            say("failed", Color3.fromRGB(255, 150, 130))
            return
        end
        reply = string.gsub(reply, "\r", "")
        reply = string.gsub(reply, "\n+", " ")
        reply = string.sub(reply, 1, 1000)
        table.insert(ST.hist, "AI: " .. reply)
        say("ok " .. string.format("%.1f", os.clock() - started) .. "s", Color3.fromRGB(120, 255, 160))
        typeOut(reply)
    end)

    task.delay(20, function()
        if not done and mine == SEQ and ST.alive then
            ST.busy = false
            outText.Text = " (timed out)"
            say("timed out", Color3.fromRGB(255, 150, 130))
        end
    end)
end

sendBtn.MouseButton1Click:Connect(guard(function() ask(input.Text) end))

input.FocusLost:Connect(guard(function(enter)
    if enter and not ST.autoSend then ask(input.Text) end
end))

input:GetPropertyChangedSignal("Text"):Connect(guard(function()
    if not ST.autoSend then return end
    if ST.busy then return end
    local text = input.Text
    if #text < 3 then return end
    task.delay(0.55, function()
        if ST.alive and not ST.busy and input.Text == text then
            ask(text)
        end
    end)
end))

UIS.InputBegan:Connect(guard(function(i, busy)
    if busy then return end
    if i.KeyCode == Enum.KeyCode.R then
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
            ask(ST.lastUser, true)
        end
    end
end))

task.spawn(function()
    while ST.alive do
        pcall(function()
            if not gui.Parent then gui.Parent = CORE end
            if not box.Visible and not chip.Visible then box.Visible = true end
            if ERRS > 20 then
                ERRS = 0
                ST.busy = false
                say("recovered")
            end
        end)
        task.wait(0.6)
    end
end)

local function destroy()
    ST.alive = false
    pcall(function() gui:Destroy() end)
    ENV.AICHAT = nil
    log("unloaded")
end
ENV.AICHAT = { destroy = destroy, version = VER }
say("ready")
log("loaded v" .. VER)
