-- PHẦN 1/3: KHỞI TẠO & DỰNG KHỐI (FIX STICKER RƠI)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local char = player.Character or player.CharacterAdded:Wait()
local cam = workspace.CurrentCamera

local guiParent = (gethui and gethui()) or CoreGui
if guiParent:FindFirstChild("RubikMultiUI") then
    guiParent.RubikMultiUI:Destroy()
end
if cam:FindFirstChild("SolaraRubikVisual") then
    cam.SolaraRubikVisual:Destroy()
end
for _, loc in ipairs({player.Backpack, char}) do
    if loc:FindFirstChild("Rubik Cube") then
        loc["Rubik Cube"]:Destroy()
    end
end

local visualModel = Instance.new("Model")
visualModel.Name = "SolaraRubikVisual"
visualModel.Parent = cam

local tool = Instance.new("Tool")
tool.Name = "Rubik Cube"
tool.RequiresHandle = true
tool.CanBeDropped = false
tool.Grip = CFrame.new(0, -0.45, -0.85)
    * CFrame.Angles(math.rad(-20), math.rad(35), 0)

local handle = Instance.new("Part")
handle.Name = "Handle"
handle.Size = Vector3.new(1, 1, 1)
handle.Transparency = 1
handle.CanCollide = false
handle.Massless = true
handle.Parent = tool

local colors = {
    Front = Color3.fromRGB(0, 185, 85),
    Back = Color3.fromRGB(0, 95, 225),
    Top = Color3.fromRGB(255, 255, 255),
    Bottom = Color3.fromRGB(255, 225, 0),
    Left = Color3.fromRGB(255, 105, 0),
    Right = Color3.fromRGB(220, 30, 65)
}

local currentN = 3
local cubies = {}
local spacing = 0.42
local isEquipped = false
local isRotating = false
local moveHistory = {}
local titleLabel = nil

local function setVisible(state)
    for _, data in ipairs(cubies) do
        data.part.Transparency = state and 0 or 1
        for _, stData in ipairs(data.stickers) do
            stData.part.Transparency = state and 0 or 1
        end
    end
end

local function buildCube(N)
    while isRotating do task.wait() end
    currentN = N
    moveHistory = {}

    for _, data in ipairs(cubies) do
        if data.part then data.part:Destroy() end
    end
    cubies = {}

    spacing = 1.26 / N
    local cubieSize = spacing * 0.96
    local offset = (N - 1) / 2

    for ix = 0, N - 1 do
        for iy = 0, N - 1 do
            for iz = 0, N - 1 do
                local isOuter = (ix == 0 or ix == N - 1)
                    or (iy == 0 or iy == N - 1)
                    or (iz == 0 or iz == N - 1)
                if isOuter then
                    local cubie = Instance.new("Part")
                    cubie.Size = Vector3.new(
                        cubieSize, cubieSize, cubieSize
                    )
                    cubie.Color = Color3.fromRGB(25, 25, 25)
                    cubie.Material = Enum.Material.SmoothPlastic
                    cubie.Anchored = true
                    cubie.CanCollide = false
                    cubie.Transparency = isEquipped and 0 or 1
                    cubie.Parent = visualModel

                    local stList = {}
                    local stSize = cubieSize * 0.90
                    local stThick = 0.02
                    local half = (cubieSize / 2) + (stThick / 2)

                    local function addSticker(dirVec, sizeVec, col)
                        local st = Instance.new("Part")
                        st.Size = sizeVec
                        st.Color = col
                        st.Material = Enum.Material.SmoothPlastic
                        st.Anchored = true
                        st.CanCollide = false
                        st.Transparency = isEquipped and 0 or 1
                        st.Parent = cubie
                        table.insert(stList, {
                            part = st,
                            offsetCF = CFrame.new(dirVec * half)
                        })
                    end

                    local sXY = Vector3.new(stSize, stSize, stThick)
                    local sXZ = Vector3.new(stSize, stThick, stSize)
                    local sYZ = Vector3.new(stThick, stSize, stSize)

                    if iz == 0 then
                        addSticker(Vector3.new(0, 0, -1), sXY, colors.Front)
                    end
                    if iz == N - 1 then
                        addSticker(Vector3.new(0, 0, 1), sXY, colors.Back)
                    end
                    if iy == N - 1 then
                        addSticker(Vector3.new(0, 1, 0), sXZ, colors.Top)
                    end
                    if iy == 0 then
                        addSticker(Vector3.new(0, -1, 0), sXZ, colors.Bottom)
                    end
                    if ix == 0 then
                        addSticker(Vector3.new(-1, 0, 0), sYZ, colors.Left)
                    end
                    if ix == N - 1 then
                        addSticker(Vector3.new(1, 0, 0), sYZ, colors.Right)
                    end

                    local lx = (ix - offset) * spacing
                    local ly = (iy - offset) * spacing
                    local lz = (iz - offset) * spacing
                    table.insert(cubies, {
                        part = cubie,
                        localCF = CFrame.new(lx, ly, lz),
                        stickers = stList
                    })
                end
            end
        end
    end

    if titleLabel then
        titleLabel.Text = string.format("Rubik %dx%d", N, N)
    end
end
-- PHẦN 2/3: ĐỒNG BỘ TAY CẦM & XOAY MẶT
local renderConn = RunService.RenderStepped:Connect(function()
    if not isEquipped then return end
    local baseCF = nil
    if handle and handle.Parent == tool and tool.Parent == char then
        baseCF = handle.CFrame
    else
        local hand = char:FindFirstChild("RightHand")
            or char:FindFirstChild("Right Arm")
        if hand then
            baseCF = hand.CFrame * CFrame.new(0, -0.8, -0.5)
        end
    end

    if baseCF then
        for _, data in ipairs(cubies) do
            local cubieCF = baseCF * data.localCF
            data.part.CFrame = cubieCF
            for _, stData in ipairs(data.stickers) do
                stData.part.CFrame = cubieCF * stData.offsetCF
            end
        end
    end
end)

local axisNames = {"X", "Y", "Z"}
local function rotateLayer(axisName, layerIdx, dir, speed, record)
    if isRotating or not isEquipped then return end
    isRotating = true

    local offset = (currentN - 1) / 2
    local targetCoord = (layerIdx - offset) * spacing
    local tol = spacing * 0.35
    local targetCubies = {}

    for _, data in ipairs(cubies) do
        local pos = data.localCF.Position
        local coord = (axisName == "X" and pos.X)
            or (axisName == "Y" and pos.Y) or pos.Z
        if math.abs(coord - targetCoord) < tol then
            table.insert(targetCubies, data)
        end
    end

    local finalAngle = math.rad(90 * dir)
    local startCFs = {}
    for _, data in ipairs(targetCubies) do
        startCFs[data] = data.localCF
    end

    local steps = math.max(1, math.floor((speed or 0.14) * 60))
    for i = 1, steps do
        local ang = finalAngle * (i / steps)
        local rot = (axisName == "X" and CFrame.Angles(ang, 0, 0))
            or (axisName == "Y" and CFrame.Angles(0, ang, 0))
            or CFrame.Angles(0, 0, ang)
        for _, data in ipairs(targetCubies) do
            data.localCF = rot * startCFs[data]
        end
        task.wait()
    end

    for _, data in ipairs(targetCubies) do
        local cf = data.localCF
        local ix = math.floor((cf.X / spacing) + offset + 0.5)
        local iy = math.floor((cf.Y / spacing) + offset + 0.5)
        local iz = math.floor((cf.Z / spacing) + offset + 0.5)
        local snapped = Vector3.new(
            (ix - offset) * spacing,
            (iy - offset) * spacing,
            (iz - offset) * spacing
        )
        data.localCF = CFrame.new(snapped) * cf.Rotation
    end

    if record then
        table.insert(moveHistory, {
            axis = axisName, layer = layerIdx, dir = dir
        })
    end
    isRotating = false
end

local lastSig = ""
local function rotateRandom()
    if isRotating or not isEquipped then return end
    local ax, ly, sig
    repeat
        ax = axisNames[math.random(1, 3)]
        ly = math.random(0, currentN - 1)
        sig = ax .. "_" .. tostring(ly)
    until sig ~= lastSig
    lastSig = sig
    local dir = (math.random(0, 1) == 1) and 1 or -1
    rotateLayer(ax, ly, dir, 0.12, true)
end

tool.Activated:Connect(rotateRandom)
-- PHẦN 3/3: GIAO DIỆN & TRANG BỊ
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RubikMultiUI"
screenGui.ResetOnSpawn = false
screenGui.Enabled = false
screenGui.Parent = guiParent

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 260, 0, 175)
mainFrame.Position = UDim2.new(0.03, 0, 0.35, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 27, 32)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local uiCorner = Instance.new("UICorner")
uiCorner.CornerRadius = UDim.new(0, 8)
uiCorner.Parent = mainFrame

titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 32)
titleLabel.BackgroundColor3 = Color3.fromRGB(35, 38, 45)
titleLabel.Text = "Rubik 3x3 (Click = Xoay)"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 13
titleLabel.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 8)
titleCorner.Parent = titleLabel

local function createBtn(txt, pos, sz, col, cb)
    local btn = Instance.new("TextButton")
    btn.Text = txt
    btn.Position = pos
    btn.Size = sz
    btn.BackgroundColor3 = col
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.Parent = mainFrame

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn
    btn.MouseButton1Click:Connect(cb)
    return btn
end

for i, sz in ipairs({2, 3, 4, 5}) do
    local xPos = 12 + (i - 1) * 60
    createBtn(
        sz .. "x" .. sz,
        UDim2.new(0, xPos, 0, 42),
        UDim2.new(0, 54, 0, 32),
        Color3.fromRGB(59, 130, 246),
        function() task.spawn(function() buildCube(sz) end) end
    )
end

createBtn(
    "Scramble",
    UDim2.new(0, 12, 0, 84),
    UDim2.new(0, 114, 0, 34),
    Color3.fromRGB(217, 119, 6),
    function()
        task.spawn(function()
            for _ = 1, currentN * 7 do
                local ax = axisNames[math.random(1, 3)]
                local ly = math.random(0, currentN - 1)
                local dr = (math.random(0, 1) == 1) and 1 or -1
                rotateLayer(ax, ly, dr, 0.04, true)
            end
        end)
    end
)

createBtn(
    "Auto Solve",
    UDim2.new(0, 134, 0, 84),
    UDim2.new(0, 114, 0, 34),
    Color3.fromRGB(22, 163, 74),
    function()
        task.spawn(function()
            while #moveHistory > 0 do
                local last = table.remove(moveHistory)
                rotateLayer(last.axis, last.layer, -last.dir, 0.08, false)
            end
            lastSig = ""
        end)
    end
)

createBtn(
    "Reset Khối",
    UDim2.new(0, 12, 0, 128),
    UDim2.new(0, 114, 0, 34),
    Color3.fromRGB(75, 85, 99),
    function() task.spawn(function() buildCube(currentN) end) end
)

createBtn(
    "Xóa Tool",
    UDim2.new(0, 134, 0, 128),
    UDim2.new(0, 114, 0, 34),
    Color3.fromRGB(220, 38, 38),
    function()
        renderConn:Disconnect()
        visualModel:Destroy()
        tool:Destroy()
        screenGui:Destroy()
    end
)

tool.Equipped:Connect(function()
    isEquipped = true
    screenGui.Enabled = true
    setVisible(true)
end)

tool.Unequipped:Connect(function()
    isEquipped = false
    screenGui.Enabled = false
    setVisible(false)
end)

tool.Parent = player.Backpack
local hum = char:FindFirstChildOfClass("Humanoid")
if hum then hum:EquipTool(tool) end

task.wait(0.1)
isEquipped = true
screenGui.Enabled = true
buildCube(3)
setVisible(true)
