local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
local gravityNormal = workspace.Gravity
local isRunning = false
local isDestroyed = false
local speed = 1000
local currentTween = nil
local loopToken = 0

local destinations = {
    CFrame.new(-43.6134491, 62.1137619, 672.744934, -0.999842644, -0.00183729955, 0.017645346, 0, 0.994622767, 0.103564225, -0.0177407414, 0.103547923, -0.994466245),
    CFrame.new(-60.1504707, 97.4659729, 8767.91406, -0.99889338, 0.000705028593, 0.0470264405, 0, 0.999887645, -0.0149902813, -0.047031723, -0.0149736926, -0.998781145),
}

local function getUiParent()
    local ok, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok and coreGui then
        local testOk = pcall(function()
            local f = Instance.new("Folder")
            f.Parent = coreGui
            f:Destroy()
        end)
        if testOk then
            return coreGui
        end
    end
    return player:WaitForChild("PlayerGui")
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoFarmUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = getUiParent()

local menu = Instance.new("Frame")
menu.Size = UDim2.fromScale(0.22, 0.27)
menu.Position = UDim2.fromScale(0.4, 0.4)
menu.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
menu.BorderSizePixel = 0
menu.Active = true
menu.Draggable = true
menu.Parent = screenGui

local close = Instance.new("TextButton")
close.Size = UDim2.fromScale(0.15, 0.18)
close.Position = UDim2.fromScale(0.82, 0.04)
close.Text = "X"
close.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
close.TextColor3 = Color3.new(1, 1, 1)
close.Parent = menu

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromScale(0.8, 0.36)
toggle.Position = UDim2.fromScale(0.1, 0.26)
toggle.Text = "AutoFarm + AntiAfk"
toggle.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.Parent = menu

local speedBox = Instance.new("TextBox")
speedBox.Size = UDim2.fromScale(0.8, 0.24)
speedBox.Position = UDim2.fromScale(0.1, 0.68)
speedBox.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
speedBox.TextColor3 = Color3.new(1, 1, 1)
speedBox.PlaceholderText = "Hız (örn: 1000)"
speedBox.Text = tostring(speed)
speedBox.ClearTextOnFocus = false
speedBox.Parent = menu

local function applySpeedInput()
    local parsed = tonumber(speedBox.Text)
    if parsed and parsed > 0 then
        speed = parsed
        speedBox.Text = tostring(speed)
    else
        speedBox.Text = tostring(speed)
    end
end

speedBox.FocusLost:Connect(applySpeedInput)

local function waitForAliveCharacter(token)
    while isRunning and not isDestroyed and token == loopToken do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if char and root and hum and hum.Health > 0 then
            return char, root, hum
        end
        player.CharacterAdded:Wait()
        task.wait(0.8)
    end
    return nil, nil, nil
end

local function moveTo(targetCFrame, setGravity, token)
    local char, root, hum = waitForAliveCharacter(token)
    if not root or not hum then return end

    local distance = (root.Position - targetCFrame.Position).Magnitude
    local currentSpeed = math.max(speed, 1)
    local duration = math.max(distance / currentSpeed, 0.05)

    if currentTween then
        currentTween:Cancel()
        currentTween = nil
    end

    workspace.Gravity = setGravity and gravityNormal or 0

    local done = false
    local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = targetCFrame})
    currentTween = tween

    tween.Completed:Connect(function()
        done = true
    end)

    tween:Play()

    local startTime = os.clock()
    local maxWait = duration + 3
    while not done and isRunning and not isDestroyed and token == loopToken do
        if hum.Health <= 0 or not root.Parent then
            tween:Cancel()
            break
        end
        if (os.clock() - startTime) > maxWait then
            tween:Cancel()
            break
        end
        RunService.Heartbeat:Wait()
    end
end

local function autoFarmLoop(token)
    while isRunning and not isDestroyed and token == loopToken do
        local char, root, hum = waitForAliveCharacter(token)
        if not char or not hum then return end

        for i, cf in ipairs(destinations) do
            if not isRunning or isDestroyed or token ~= loopToken then return end
            moveTo(cf, i == #destinations, token)
        end

        if isRunning and not isDestroyed and token == loopToken then
            workspace.Gravity = gravityNormal
            local curHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if curHum then
                curHum.Health = 0
            end
            task.wait(2.5)
            waitForAliveCharacter(token)
        end
    end
end

local function setAutoFarmState(state)
    if isDestroyed then return end
    applySpeedInput()
    isRunning = state
    loopToken += 1
    local token = loopToken

    if currentTween then
        currentTween:Cancel()
        currentTween = nil
    end

    if not isRunning then
        toggle.Text = "AutoFarm + AntiAfk"
        workspace.Gravity = gravityNormal
    else
        toggle.Text = "Stop AutoFarm"
        task.spawn(function()
            autoFarmLoop(token)
        end)
    end
end

close.MouseButton1Click:Connect(function()
    isDestroyed = true
    setAutoFarmState(false)
    screenGui:Destroy()
end)

task.spawn(function()
    while not isDestroyed do
        task.wait(10)
        if isRunning and not isDestroyed then
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.K, false, game)
                VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.K, false, game)
            end)
        end
    end
end)

task.spawn(function()
    while not isDestroyed do
        task.wait(300)
        if isDestroyed then break end

        setAutoFarmState(not isRunning)
        task.wait(2)
        if isDestroyed then break end

        setAutoFarmState(not isRunning)
        task.wait(0.2)
        if isDestroyed then break end

        if not isRunning then
            setAutoFarmState(true)
        end
    end
end)

toggle.MouseButton1Click:Connect(function()
    setAutoFarmState(not isRunning)
end)
