-- [[ Wallhack Items ]] --
-- Подсвечивает все предметы на карте через стены (администрирование/лут) --

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

-- Настройки
local WHITELIST = {
    -- Типы объектов, которые будут подсвечиваться
    "Tool",           -- Инструменты
    "Part",           -- Детали
    "Model",          -- Модели (сундуки, ящики)
    "Folder",         -- Папки (если внутри есть предметы)
    "BasePart",       -- Все части
    "MeshPart",       -- Меши
    "UnionOperation", -- Объединённые детали
}

local IGNORE_NAMES = {
    "Baseplate", "Terrain", "SpawnLocation", -- Не подсвечивать спавн и террейн
}

local HIGHLIGHT_COLOR = Color3.fromRGB(0, 255, 0) -- Ярко-зелёный
local HIGHLIGHT_TRANSPARENCY = 0.5
local UPDATE_INTERVAL = 0.5 -- Секунд между обновлениями

-- Хранилище для созданных хайлайтов
local highlights = {}
local cache = {}

-- Функция проверки, нужно ли подсвечивать объект
local function shouldHighlight(obj)
    if not obj or not obj.Parent then return false end
    
    -- Игнорируем персонажа и его части
    if obj:IsDescendantOf(player.Character) then return false end
    
    -- Игнорируем по имени
    for _, name in ipairs(IGNORE_NAMES) do
        if obj.Name:find(name) then return false end
    end
    
    -- Проверяем тип
    for _, class in ipairs(WHITELIST) do
        if obj:IsA(class) then
            return true
        end
    end
    
    return false
end

-- Создание/обновление подсветки
local function updateHighlight(obj)
    if not shouldHighlight(obj) then
        -- Удаляем подсветку, если объект больше не подходит
        if highlights[obj] then
            highlights[obj]:Destroy()
            highlights[obj] = nil
        end
        return
    end
    
    -- Если подсветка уже есть - обновляем цвет
    if highlights[obj] then
        highlights[obj].Color3 = HIGHLIGHT_COLOR
        highlights[obj].Transparency = HIGHLIGHT_TRANSPARENCY
        return
    end
    
    -- Создаём новую подсветку
    local highlight = Instance.new("Highlight")
    highlight.Parent = obj
    highlight.Adornee = obj
    highlight.FillColor = HIGHLIGHT_COLOR
    highlight.FillTransparency = HIGHLIGHT_TRANSPARENCY
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.OutlineTransparency = 0.3
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- Сквозь стены
    
    highlights[obj] = highlight
end

-- Сканирование всех объектов в игре
local function scanItems()
    -- Проверяем существующие подсветки
    local toRemove = {}
    for obj, highlight in pairs(highlights) do
        if not obj or not obj.Parent or not shouldHighlight(obj) then
            toRemove[#toRemove + 1] = obj
        end
    end
    
    for _, obj in ipairs(toRemove) do
        if highlights[obj] then
            highlights[obj]:Destroy()
            highlights[obj] = nil
        end
    end
    
    -- Сканируем все объекты в workspace
    local objects = workspace:GetDescendants()
    local count = 0
    
    for _, obj in ipairs(objects) do
        if shouldHighlight(obj) then
            updateHighlight(obj)
            count = count + 1
        end
    end
    
    -- Сканируем ReplicatedStorage (часто там хранятся предметы)
    if game:IsLoaded() then
        local storageItems = game:GetService("ReplicatedStorage"):GetDescendants()
        for _, obj in ipairs(storageItems) do
            if shouldHighlight(obj) then
                updateHighlight(obj)
                count = count + 1
            end
        end
    end
    
    return count
end

-- Основной цикл
local function startWallhack()
    print("🔍 Wallhack Items запущен...")
    
    -- Первое сканирование
    local count = scanItems()
    print("✅ Найдено и подсвечено предметов: " .. count)
    
    -- Периодическое обновление
    RunService.Heartbeat:Connect(function()
        -- Обновляем каждые UPDATE_INTERVAL секунд
        if not cache.lastUpdate or tick() - cache.lastUpdate > UPDATE_INTERVAL then
            cache.lastUpdate = tick()
            scanItems()
        end
    end)
    
    -- Следим за новыми объектами
    workspace.DescendantAdded:Connect(function(obj)
        task.wait(0.1) -- Небольшая задержка для стабильности
        if shouldHighlight(obj) then
            updateHighlight(obj)
        end
    end)
    
    -- Очистка при удалении
    workspace.DescendantRemoving:Connect(function(obj)
        if highlights[obj] then
            highlights[obj]:Destroy()
            highlights[obj] = nil
        end
    end)
end

-- Запуск
startWallhack()

-- Горячие клавиши (опционально)
local UserInputService = game:GetService("UserInputService")
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    if input.KeyCode == Enum.KeyCode.RightBracket then -- Клавиша "]" для ручного обновления
        print("🔄 Принудительное обновление...")
        local count = scanItems()
        print("✅ Подсвечено предметов: " .. count)
    end
    
    if input.KeyCode == Enum.KeyCode.LeftBracket then -- Клавиша "[" для изменения цвета
        local r = math.random(0, 255) / 255
        local g = math.random(0, 255) / 255
        local b = math.random(0, 255) / 255
        HIGHLIGHT_COLOR = Color3.fromRGB(r * 255, g * 255, b * 255)
        print("🎨 Цвет изменён на: " .. HIGHLIGHT_COLOR:ToHex())
        
        -- Обновляем все существующие подсветки
        for obj, highlight in pairs(highlights) do
            highlight.Color3 = HIGHLIGHT_COLOR
        end
    end
end)

print("🎯 Управление:")
print("  [ ] - принудительное обновление")
print("  [ [ - смена цвета случайным образом")
