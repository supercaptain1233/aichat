--[[ In-game AI chat - free endpoint, no key ]]
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local VER = "1.0"
local TAG = "[aichat]"
local ERRS = 0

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

local PERSONAS = {
    { name = "Assistant", sys = "You are a helpful assistant inside a Roblox game. Answer briefly, under 60 words." },
    { name = "Pirate", sys = "You are a pirate captain. Answer in pirate talk, briefly, under 60 words." },
    { name = "Knight", sys = "You are a medieval knight. Answer formally and bravely, under 60 words." },
    { name = "Teacher", sys = "You are a patient teacher. Explain simply, under 60 words." },
    { name = "Story", sys = "You are a storyteller. Answer with a short vivid scene, under 80 words." },
}
local ST = { alive = true, persona = 1, busy = false, hist = {}, hb = 0 }

local gui = Instance.new("ScreenGui")
gui.Name = "AICHAT"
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

local box = Instance.new("Frame")
box.Size = UDim2.new(0, 286, 0, 330)
box.Position = UDim2.new(0, 16, 0, 100)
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
title.Text = "AI Chat"
title.TextColor3 = Color3.fromRGB(232, 236, 242)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.Parent = box

local xBtn = Instance.new("TextButton")
xBtn.Size = UDim2.new(0, 24, 0, 22)
xBtn.Position = UDim2.new(1, -30, 0, 7)
xBtn.BackgroundColor3 = Color3.fromRGB(38, 41, 48)
xBtn.BorderSizePixel = 0
xBtn.Text = "x"
xBtn.TextColor3 = Color3.fromRGB(255, 160, 160)
xBtn.TextSize = 13
xBtn.Font = Enum.Font.GothamBold
xBtn.Parent = box
corner(xBtn, UDim.new(0, 7))

local personaBtn = Instance.new("TextButton")
personaBtn.Size = UDim2.new(0, 100, 0, 22)
personaBtn.Position = UDim2.new(0, 12, 0, 32)
personaBtn.BackgroundColor3 = Color3.fromRGB(30, 46, 62)
personaBtn.BorderSizePixel = 0
personaBtn.Text = PERSONAS[1].name
personaBtn.TextColor3 = Color3.fromRGB(150, 210, 255)
personaBtn.TextSize = 11
personaBtn.Font = Enum.Font.GothamBold
personaBtn.Parent = box
corner(personaBtn, UDim.new(0, 7))

local clearBtn = Instance.new("TextButton")
clearBtn.Size = UDim2.new(0, 60, 0, 22)
clearBtn.Position = UDim2.new(0, 118, 0, 32)
clearBtn.BackgroundColor3 = Color3.fromRGB(38, 41, 48)
clearBtn.BorderSizePixel = 0
clearBtn.Text = "clear"
clearBtn.TextColor3 = Color3.fromRGB(220, 224, 230)
clearBtn.TextSize = 11
clearBtn.Font = Enum.Font.GothamBold
clearBtn.Parent = box
corner(clearBtn, UDim.new(0, 7))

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
outFrame.Size = UDim2.new(1, -24, 0, 158)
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
input.Size = UDim2.new(1, -70, 0, 32)
input.Position = UDim2.new(0, 12, 1, -44)
input.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
input.BorderSizePixel = 0
input.Text = ""
input.PlaceholderText = "type here"
input.PlaceholderColor3 = Color3.fromRGB(96, 102, 114)
input.TextColor3 = Color3.fromRGB(232, 236, 242)
input.TextXAlignment = Enum.TextXAlignment.Left
input.Font = Enum.Font.Gotham
input.TextSize = 12
input.ClearTextOnFocus = false
input.Parent = box
corner(input, UDim.new(0, 8))

local sendBtn = Instance.new("TextButton")
sendBtn.Size = UDim2.new(0, 46, 0, 32)
sendBtn.Position = UDim2.new(1, -58, 1, -44)
sendBtn.BackgroundColor3 = Color3.fromRGB(44, 150, 88)
sendBtn.BorderSizePixel = 0
sendBtn.Text = "send"
sendBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
sendBtn.Font = Enum.Font.GothamBold
sendBtn.TextSize = 12
sendBtn.Parent = box
corner(sendBtn, UDim.new(0, 8))

local chip = Instance.new("TextButton")
chip.Size = UDim2.new(0, 34, 0, 34)
chip.Position = UDim2.new(0, 16, 0, 100)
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
    ST.persona = ST.persona + 1
    if ST.persona > #PERSONAS then ST.persona = 1 end
    personaBtn.Text = PERSONAS[ST.persona].name
    ST.hist = {}
    outText.Text = " persona: " .. PERSONAS[ST.persona].name
end))

clearBtn.MouseButton1Click:Connect(guard(function()
    ST.hist = {}
    outText.Text = " cleared"
    say("cleared")
end))

local function buildPrompt()
    local sys = PERSONAS[ST.persona].sys
    local parts = { sys, "" }
    local start = math.max(1, #ST.hist - 7)
    for i = start, #ST.hist do
        table.insert(parts, ST.hist[i])
    end
    local joined = table.concat(parts, "\n")
    if #joined > 1400 then
        joined = string.sub(joined, #joined - 1400)
    end
    return joined
end

local function requestText(prompt)
    local encoded = HttpService:UrlEncode(prompt)
    local url = "https://text.pollinations.ai/" .. encoded
        .. "?model=openai&seed=" .. math.random(1, 999999)

    local okReq, res = pcall(function()
        if request then
            local r = request({
                Url = url,
                Method = "GET",
            })
            if r and r.StatusCode == 200 then return r.Body end
            return nil
        end
        return nil
    end)
    if okReq and res and res ~= "" then return res end

    local okGet, body = pcall(function() return game:HttpGet(url, true) end)
    if okGet and body and body ~= "" then return body end
    return nil
end

local function ask()
    if ST.busy then return end
    local text = input.Text
    if text == "" then
        say("type something first")
        return
    end
    ST.busy = true
    say("thinking...", Color3.fromRGB(255, 210, 140))
    outText.Text = " ..."
    table.insert(ST.hist, "User: " .. text)
    local prompt = buildPrompt()
    local done = false
    local startedAt = os.clock()

    task.spawn(function()
        local reply = requestText(prompt)
        done = true
        if not ST.alive then return end
        if not reply then
            outText.Text = " (no reply - check connection)"
            say("failed", Color3.fromRGB(255, 150, 130))
            ST.busy = false
            return
        end
        reply = string.gsub(reply, "\r", "")
        reply = string.sub(reply, 1, 1200)
        table.insert(ST.hist, "AI: " .. reply)
        outText.Text = " " .. reply
        say("ok (" .. string.format("%.1f", os.clock() - startedAt) .. "s)", Color3.fromRGB(120, 255, 160))
        ST.busy = false
    end)

    task.delay(25, function()
        if not done and ST.alive then
            outText.Text = " (timed out)"
            say("timed out", Color3.fromRGB(255, 150, 130))
            ST.busy = false
        end
    end)
end

sendBtn.MouseButton1Click:Connect(guard(ask))
input.FocusLost:Connect(guard(function(enter)
    if enter then ask() end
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
log("loaded")
