--[[
    ИССЛЕДОВАТЕЛЬСКИЙ СКРИПТ: Drive Cars Down a Hill! - Автофарм с GUI и биндом E
    Команда: КРОНОС, проект ОЛИМП
--]]

local player = game:GetService("Players").LocalPlayer
local userInputService = game:GetService("UserInputService")
local runService = game:GetService("RunService")

-- Переменные состояния
local isFarming = false          -- Включён ли фарм
local farmCoroutine = nil        -- Поток фарма (чтобы можно было остановить)
local currentVehicleSeat = nil   -- Текущее сиденье

-- Функция автофарма (будет запущена в корутине)
local function autoFarmLoop()
    while isFarming do
        -- Ожидаем появления персонажа
        local character = player.Character
        if not character or not character.Parent then
            character = player.CharacterAdded:Wait()
        end
        
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not rootPart then
            task.wait(1)
            goto continue_farm
        end
        
        -- 1. Поиск или посадка в машину
        local vehicleSeat = character:FindFirstChildOfClass("VehicleSeat")
        if not vehicleSeat then
            -- Ищем свободное сиденье
            local seats = workspace:GetDescendants()
            for _, obj in ipairs(seats) do
                if obj:IsA("VehicleSeat") and obj.Occupant == nil then
                    rootPart.CFrame = obj.CFrame
                    task.wait(1)
                    vehicleSeat = character:FindFirstChildOfClass("VehicleSeat")
                    if vehicleSeat then break end
                end
            end
        end
        
        if not vehicleSeat then
            -- Не удалось сесть, ждём
            task.wait(2)
            goto continue_farm
        end
        
        currentVehicleSeat = vehicleSeat
        
        -- 2. Движение (устанавливаем газ)
        vehicleSeat.Throttle = 1
        
        -- 3. Мониторинг застревания
        local stuckTime = 0
        local lastPos = rootPart.Position
        local driveStart = os.clock()
        
        while isFarming and (os.clock() - driveStart) < 40 do
            task.wait(1)
            if not isFarming then break end
            
            local newPos = rootPart.Position
            if (newPos - lastPos).Magnitude < 3 then
                stuckTime = stuckTime + 1
            else
                stuckTime = 0
            end
            
            if stuckTime >= 3 then
                break  -- застряли, выходим из езды
            end
            lastPos = newPos
        end
        
        -- 4. Сброс персонажа для перезапуска заезда
        if isFarming then
            humanoid.Health = 0
            task.wait(5)  -- ждём респавна
        end
        
        ::continue_farm::
    end
    
    -- Очистка при остановке
    if currentVehicleSeat then
        currentVehicleSeat.Throttle = 0
        currentVehicleSeat = nil
    end
end

-- Функция включения/выключения фарма
local function toggleFarm()
    isFarming = not isFarming
    
    if isFarming then
        -- Запускаем цикл в новой корутине
        farmCoroutine = coroutine.create(autoFarmLoop)
        coroutine.resume(farmCoroutine)
        updateGUIStatus("ВКЛЮЧЁН")
    else
        -- Останавливаем фарм (цикл сам завершится на следующей итерации)
        updateGUIStatus("ВЫКЛЮЧЕН")
        -- Дополнительно сбрасываем газ, если машина ещё существует
        if currentVehicleSeat then
            currentVehicleSeat.Throttle = 0
        end
    end
end

-- GUI СОЗДАНИЕ
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoFarmGUI"
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Главное окно
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 250, 0, 120)
mainFrame.Position = UDim2.new(0, 10, 0, 10)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

-- Скругление углов
local corners = Instance.new("UICorner")
corners.CornerRadius = UDim.new(0, 8)
corners.Parent = mainFrame

-- Заголовок
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundTransparency = 1
title.Text = "AUTO FARM [КРОНОС]"
title.TextColor3 = Color3.fromRGB(255, 200, 100)
title.Font = Enum.Font.GothamBold
title.TextSize = 18
title.Parent = mainFrame

-- Кнопка включения/выключения
local toggleButton = Instance.new("TextButton")
toggleButton.Size = UDim2.new(0, 100, 0, 35)
toggleButton.Position = UDim2.new(0, 10, 0, 40)
toggleButton.BackgroundColor3 = Color3.fromRGB(70, 70, 90)
toggleButton.Text = "ВКЛЮЧИТЬ"
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.Font = Enum.Font.Gotham
toggleButton.TextSize = 16
local btnCorners = Instance.new("UICorner")
btnCorners.CornerRadius = UDim.new(0, 6)
btnCorners.Parent = toggleButton
toggleButton.Parent = mainFrame

-- Индикатор статуса
local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0, 120, 0, 35)
statusLabel.Position = UDim2.new(0, 120, 0, 40)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "СТАТУС: ВЫКЛ"
statusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 14
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = mainFrame

-- Подсказка о бинде
local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, 0, 0, 20)
hint.Position = UDim2.new(0, 0, 0, 85)
hint.BackgroundTransparency = 1
hint.Text = "БИНД: клавиша E (вкл/выкл)"
hint.TextColor3 = Color3.fromRGB(150, 150, 150)
hint.Font = Enum.Font.Gotham
hint.TextSize = 12
hint.Parent = mainFrame

-- Функция обновления текста статуса и кнопки
function updateGUIStatus(statusText)
    statusLabel.Text = "СТАТУС: " .. statusText
    if isFarming then
        toggleButton.Text = "ВЫКЛЮЧИТЬ"
        toggleButton.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
    else
        toggleButton.Text = "ВКЛЮЧИТЬ"
        toggleButton.BackgroundColor3 = Color3.fromRGB(70, 70, 90)
    end
end

-- Обработчик кнопки GUI
toggleButton.MouseButton1Click:Connect(function()
    toggleFarm()
end)

-- ГЛОБАЛЬНЫЙ БИНД НА КЛАВИШУ E
userInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end  -- Не перехватываем, если чат или другое GUI активно
    
    if input.KeyCode == Enum.KeyCode.E then
        toggleFarm()
        -- Визуальный фидбек (мигание фрейма)
        local originalColor = mainFrame.BackgroundColor3
        mainFrame.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
        task.wait(0.1)
        mainFrame.BackgroundColor3 = originalColor
    end
end)

-- Инициализация GUI
updateGUIStatus("ВЫКЛЮЧЕН")

-- Очистка при выгрузке скрипта (опционально)
player.CharacterAdded:Connect(function(character)
    if isFarming then
        -- Если фарм включён, после перерождения персонажа цикл сам подхватит управление
        -- Ничего дополнительно не делаем
    end
end)