-- DarkHouse Progression chat response protocol (WoW 3.3.5a / Lua 5.1).
-- These literals are server wire text, not translatable addon UI strings.
-- The server emits ruRU or English independently of the addon locale.
local api = DHMB_Protocol
local function starts(text, prefix)
    return text:sub(1, #prefix) == prefix
end
local function hasPrefix(text, list)
    for _, prefix in ipairs(list) do
        if starts(text, prefix) then return true end
    end
    return false
end

local headers = {
    [".dhp stage"] = {"=== PvE-прогрессия DarkHouse ===", "=== DarkHouse PvE progression ==="},
    [".dhp pvp"] = {"=== PvP-прогрессия DarkHouse ===", "=== DarkHouse PvP progression ===", "PvP eligibility:"},
    [".dhp status"] = {"DarkHouse Progression: enabled="},
    [".dhp validate"] = {"DarkHouse Progression validation:"},
    [".dhp help"] = {"DarkHouse Progression commands:"},
}

local prefixes = {
    [".dhp stage"] = {
        "Персонаж:", "Character:",
        "Контроль наград отключён или недоступен.", "Reward restrictions disabled or unavailable.",
        "Тестовый режим: награды не ограничиваются.", "Dry run: rewards are not restricted.",
        "GM: персональный лимит не применяется.", "GM: personal cap does not apply.",
        "Боты не получают эмблемы при активной прогрессии.", "Bots do not receive emblems with active progression.",
        "Личный лимит эмблем:", "Personal emblem cap:",
        "Следующая эмблема:", "Next emblem:",
        "Боссы и сундуки: эмблемы ограничены уровнем контента.", "Boss and chest emblems are capped by content.",
        "Ограничение по источнику добычи отключено.", "Content loot cap disabled.",
        "LFG обычное (первое):", "LFG normal (first):",
        "LFG героическое (первое):", "LFG heroic (first):",
        "Первая награда доступна по квесту.", "First reward available by quest.",
        "Применяется повторная награда.", "Repeat reward applies.",
        "Проверка доступа к контенту не активна.", "Content access enforcement inactive.",
        "Начальные героики по прогрессии:", "Initial heroics by progression:",
        "Открыто по прогрессии:", "Unlocked by progression:",
        "Нет дополнительных подземелий и рейдов.", "No additional dungeons or raids.",
        "Склеп Аркавона:", "Vault of Archavon:",
        "Стандартные требования игры и сложности сохраняются.", "Standard game and difficulty requirements still apply.",
        "Аукцион: лимит ilvl", "Auction: item level cap",
        "Аукцион: проверка прогрессии недоступна.", "Auction: progression check unavailable.",
        "Для развития нужен 80 уровень. Сейчас:", "Reach level 80 to advance. Current:",
        "Следующая стадия ", "Next stage ",
        "Вы достигли максимальной стадии.", "You have reached the highest configured stage.",
    },
    [".dhp pvp"] = {
        "Уровень:", "Level:",
        "Текущий сезон:", "Current season:",
        "Следующий сезон:", "Next season:",
        "Почётные убийства:", "Honorable kills:",
        "Победы на БГ:", "Battleground wins:",
        "Необходимо выполнить оба условия.", "Both requirements must be met.",
        "Максимальный сезон открыт.", "Highest season unlocked.",
        "Сыграно БГ (статистика):", "BG matches (statistics only):",
        "Честь:", "Honor:",
        "Личный рейтинг арены:", "Personal arena rating:",
        "Все сезоны: .dhp pvp seasons", "All seasons: .dhp pvp seasons",
        "ВНИМАНИЕ: запись статистики БГ отключена.", "WARNING: BG statistics recording is disabled.",
        "Ограничения покупки PvP-экипировки:", "PvP purchase restrictions:",
        "Проверка прогрессии недоступна.", "Progression check unavailable.",
        "Ограничения покупки:", "Purchase restrictions:",
    },
    [".dhp status"] = {"Global stage:"},
    [".dhp validate"] = {"Global stage:", "Configured stage rules:", "Map access rules:", "ERROR:"},
    [".dhp help"] = {".dhp status - ", ".dhp stage - ", ".dhp pvp - ",
        ".dhp pvp seasons - ", ".dhp pvp item ID - ", ".dhp validate - "},
}

-- ShowPvEContent builds these rows dynamically (up to 3 map names per line).
local maps = {
    "Наксрамас", "Naxxramas", "Око Вечности", "Eye of Eternity",
    "Обсидиановое святилище", "Obsidian Sanctum", "Ульдуар", "Ulduar",
    "Испытание чемпиона", "Trial of the Champion",
    "Испытание крестоносца", "Trial of the Crusader", "Ониксия", "Onyxia",
    "Кузня Душ", "Forge of Souls", "Яма Сарона", "Pit of Saron",
    "Залы Отражений", "Halls of Reflection", "ЦЛК", "ICC",
    "Рубиновое святилище", "Ruby Sanctum",
}
local bosses = {
    "Аркавон", "Archavon", "Эмалон", "Emalon",
    "Коралон", "Koralon", "Торавон", "Toravon",
}

local function stageRow(text)
    if text:match("^%[Выполнено%] .- %(%d+%)$") or text:match("^%[Не выполнено%] .- %(%d+%)$") or
        text:match("^%[Done%] .- %(%d+%)$") or text:match("^%[Missing%] .- %(%d+%)$") or
        text:match("^Stage %d+ requires all") then return true end
    for _, name in ipairs(maps) do
        if starts(text, name .. " (") and text:sub(-1) == ")" then return true end
    end
    for _, name in ipairs(bosses) do
        if starts(text, name .. " | стадия ") or starts(text, name .. " | stage ") then return true end
    end
    return false
end

local function isHeader(command, text)
    if hasPrefix(text, headers[command]) then return true end
    -- Older releases began the stage report with the character line.
    return command == ".dhp stage" and
        (text:match("^Character: .- | personal stage:") or text:match("^Character: .- | Personal stage:") or
         text:find(" | Личная стадия:", 1, true) and starts(text, "Персонаж:"))
end

function api.NewProgressRequest(command, now)
    if not headers[command] then return nil end
    return {command=command, deadline=now+8, hardDeadline=now+16, lines={}, started=false}
end

-- Accept only bounded, recognisable system messages for the requested report.
-- Never consume whispers, addon messages or general player chat. A short idle
-- timer collects the burst, while a hard deadline protects the command queue.
function api.AppendProgressReply(request, message, now)
    if not request or now >= request.deadline or type(message) ~= "string" then return false end
    local changed = false
    -- The core normally sends one line per message; tolerate multiline packets.
    for raw in message:gmatch("[^\r\n]+") do
        local text = raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
        local header = isHeader(request.command, text)
        if header or (request.started and (hasPrefix(text, prefixes[request.command]) or
            request.command == ".dhp stage" and stageRow(text))) then
            request.started = true
            request.deadline = math.min(request.hardDeadline, now + 2)
            if #request.lines < 256 then
                request.lines[#request.lines+1] = api.DisplayText(text)
                changed = true
            elseif not request.truncated then
                request.truncated = true
                changed = true
            end
        end
    end
    return changed
end
