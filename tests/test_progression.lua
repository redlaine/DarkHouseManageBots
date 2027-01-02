-- Fixtures mirror the supplied mod-darkhouse-progression commands, in both
-- server locales. No client/server network traffic is generated.
local dir = arg[1] or "."
for line in io.lines(dir .. "/DarkHouseManageBots.toc") do
    local file = line:match("^%s*([%w_.-]+%.lua)%s*$")
    if file then assert(loadfile(dir .. "/" .. file))("DarkHouseManageBots") end
    if file == "Progression.lua" then break end
end
local P = DHMB_Protocol
local cases = {
    {".dhp stage", {
        "=== PvE-прогрессия DarkHouse ===",
        "Персонаж: Шаманко | Личная стадия: 1 | Общая стадия: 11 | Эффективная: 1",
        "Тестовый режим: награды не ограничиваются.",
        "GM: персональный лимит не применяется.",
        "Боты не получают эмблемы при активной прогрессии.",
        "Личный лимит эмблем: Эмблема героизма",
        "Следующая эмблема: Эмблема доблести | Стадия: 2",
        "Боссы и сундуки: эмблемы ограничены уровнем контента.",
        "LFG обычное (первое): 2 x Эмблема героизма | повторное: без эмблем",
        "Первая награда доступна по квесту.",
        "LFG героическое (первое): 2 x Эмблема доблести | повторное: 2 x Эмблема героизма",
        "Применяется повторная награда.",
        "Начальные героики по прогрессии: 12/12",
        "Открыто по прогрессии:",
        "Наксрамас (10/25); Око Вечности (10); Обсидиановое святилище (25)",
        "Испытание чемпиона (обыч./гер.); Кузня Душ (обыч.); Яма Сарона (гер.)",
        "Склеп Аркавона:",
        "Аркавон | стадия 1 | открыт",
        "Эмалон | стадия 4 | закрыт",
        "Коралон | стадия 6 | закрыт",
        "Торавон | стадия 9 | закрыт",
        "Стандартные требования игры и сложности сохраняются.",
        "Аукцион: лимит ilvl 200 | Крафт исключён: true | Тестовый режим: false",
        "Следующая стадия 2: нужны все достижения",
        "[Выполнено] Крепость Утгард (героич.) (477)",
        "[Не выполнено] Крепость Драк'Тарон (героич.) (493)",
        "[Не выполнено] Очищение Стратхольма (героич.) (500)",
    }},
    {".dhp stage", {
        "=== DarkHouse PvE progression ===",
        "Character: Owner | Personal stage: 1 | Server stage: 11 | Effective: 1",
        "Dry run: rewards are not restricted.",
        "GM: personal cap does not apply.",
        "Bots do not receive emblems with active progression.",
        "Personal emblem cap: Emblem of Heroism",
        "Next emblem: Emblem of Valor | Stage: 2",
        "Boss and chest emblems are capped by content.",
        "LFG normal (first): 2 x Emblem of Heroism | repeat: no emblems",
        "First reward available by quest.",
        "LFG heroic (first): 2 x Emblem of Valor | repeat: 2 x Emblem of Heroism",
        "Repeat reward applies.",
        "Initial heroics by progression: 12/12",
        "Unlocked by progression:",
        "Naxxramas (10/25); Eye of Eternity (10); Obsidian Sanctum (25)",
        "Trial of the Champion (N/H); Forge of Souls (N); Pit of Saron (H)",
        "Vault of Archavon:",
        "Archavon | stage 1 | unlocked",
        "Emalon | stage 4 | locked",
        "Koralon | stage 6 | locked",
        "Toravon | stage 9 | locked",
        "Standard game and difficulty requirements still apply.",
        "Auction: item level cap 200 | Crafted exemption: true | Dry run: false",
        "Next stage 2: requires all achievements",
        "[Done] Utgarde Keep (Heroic) (477)",
        "[Missing] Drak'Tharon Keep (Heroic) (493)",
    }},
    {".dhp stage", {
        "=== PvE-прогрессия DarkHouse ===",
        "Контроль наград отключён или недоступен.",
        "Ограничение по источнику добычи отключено.",
        "Проверка доступа к контенту не активна.",
        "Аукцион: проверка прогрессии недоступна.",
        "Для развития нужен 80 уровень. Сейчас: 75/80",
        "Нет дополнительных подземелий и рейдов.",
        "Вы достигли максимальной стадии.",
    }},
    {".dhp stage", {
        "=== DarkHouse PvE progression ===",
        "Reward restrictions disabled or unavailable.",
        "Content loot cap disabled.",
        "Content access enforcement inactive.",
        "Auction: progression check unavailable.",
        "Reach level 80 to advance. Current: 75/80",
        "No additional dungeons or raids.",
        "You have reached the highest configured stage.",
    }},
    {".dhp pvp", {
        "=== PvP-прогрессия DarkHouse ===",
        "Текущий сезон: S5 | PvP-экипировка до ilvl 200",
        "Следующий сезон: S6 | ilvl 232",
        "Почётные убийства: 15/100 (осталось 85)",
        "Победы на БГ: 2/10 (осталось 8)",
        "Необходимо выполнить оба условия. Обычные требования торговца сохраняются.",
        "Сыграно БГ (статистика): 10 | Победы: 2 | Почётные убийства всего: 15",
        "Честь: 100 | Очки арены: 50",
        "Личный рейтинг арены: 2x2 = 0, 3x3 = 0, 5x5 = 0",
        "Все сезоны: .dhp pvp seasons | Требования товара: .dhp pvp item ID",
        "ВНИМАНИЕ: запись статистики БГ отключена. Новые победы не учитываются.",
        "Ограничения покупки: тестовый режим (без запрета).",
    }},
    {".dhp pvp", {
        "=== DarkHouse PvP progression ===",
        "Current season: S5 | PvP gear up to ilvl 200",
        "Next season: S6 | ilvl 232",
        "Honorable kills: 15/100 (remaining 85)",
        "Battleground wins: 2/10 (remaining 8)",
        "Both requirements must be met. Standard vendor requirements still apply.",
        "BG matches (statistics only): 10 | Wins: 2 | Lifetime HK: 15",
        "Honor: 100 | Arena points: 50",
        "Personal arena rating: 2x2 = 0, 3x3 = 0, 5x5 = 0",
        "All seasons: .dhp pvp seasons | Item requirements: .dhp pvp item ID",
        "WARNING: BG statistics recording is disabled. New wins are not counted.",
        "Purchase restrictions: dry run (no blocking).",
    }},
    {".dhp pvp", {
        "=== PvP-прогрессия DarkHouse ===",
        "Уровень: 79/80. Достигните 80 уровня для открытия S5.",
        "Максимальный сезон открыт. Почётные убийства: 200 | Победы на БГ: 20",
        "Ограничения покупки PvP-экипировки: отключены.",
        "Проверка прогрессии недоступна. Обратитесь к администрации.",
        "Ограничения покупки: включены.",
    }},
    {".dhp pvp", {
        "=== DarkHouse PvP progression ===",
        "Level: 79/80. Reach level 80 to unlock S5.",
        "Highest season unlocked. Honorable kills: 200 | Battleground wins: 20",
        "PvP purchase restrictions: disabled.",
        "Progression check unavailable. Contact an administrator.",
        "Purchase restrictions: enabled.",
    }},
    {".dhp status", {
        "DarkHouse Progression: enabled=true access=true dry_run=false safe_mode=false",
        "Global stage: 11 | configured stages: 11 | map rules: 20",
    }},
    {".dhp validate", {
        "DarkHouse Progression validation: FAILED",
        "Global stage: 11",
        "Configured stage rules: 11",
        "Map access rules: 20",
        "ERROR: Missing achievement 99999",
    }},
    {".dhp help", {
        "DarkHouse Progression commands:",
        ".dhp status - module state and global stage",
        ".dhp stage - your personal stage and next-stage requirements",
        ".dhp pvp - current PvP season eligibility",
        ".dhp pvp seasons - all season requirements",
        ".dhp pvp item ID - item requirements at the selected vendor",
        ".dhp validate - validate configured achievement and map IDs",
    }},
}
local count = 0
for _, fixture in ipairs(cases) do
    local command, lines = fixture[1], fixture[2]
    local req = assert(P.NewProgressRequest(command, 100))
    assert(not P.AppendProgressReply(req, "Your auction has sold.", 100))
    assert(not P.AppendProgressReply(req, "[Missing] Unrelated achievement (123)", 101))
    assert(not P.AppendProgressReply(req, "Global stage: 98", 102))
    assert(not P.AppendProgressReply(req, nil, 102))
    for i, line in ipairs(lines) do
        local packet = i == 1 and ("|cffffff00" .. line .. "|r") or line
        assert(P.AppendProgressReply(req, packet, 105), command .. ": rejected " .. line)
        assert(req.lines[i] == P.DisplayText(line), "text changed: " .. line)
        assert(not P.AppendProgressReply(req, "You have joined a channel.", 105))
        count = count + 1
    end
    assert(#req.lines == #lines)
    assert(not P.AppendProgressReply(req, lines[#lines], 107))
end
-- An unknown command is not granted report parsing.
assert(not P.NewProgressRequest(".dhp admin", 1))
local req = P.NewProgressRequest(".dhp stage", 10)
assert(not P.AppendProgressReply(req, "DarkHouse Progression validation: OK", 10))
assert(P.AppendProgressReply(req, table.concat(cases[1][2], "\r\n"), 11))
assert(#req.lines == #cases[1][2])
assert(not P.AppendProgressReply(req, "Honor: 100 | Arena points: 50", 11))
assert(P.AppendProgressReply(req, "[Не выполнено] Another (123)", 12.9))
assert(P.AppendProgressReply(req, "[Не выполнено] Another (124)", 14.8))
assert(not P.AppendProgressReply(req, "[Не выполнено] Another (125)", 26))
req = P.NewProgressRequest(".dhp stage", 1)
assert(not P.AppendProgressReply(req, cases[1][2][1], 9))
req = P.NewProgressRequest(".dhp validate", 1)
assert(P.AppendProgressReply(req, "DarkHouse Progression validation: FAILED", 2))
for i=1,300 do P.AppendProgressReply(req, "ERROR: Missing achievement " .. i, 2) end
assert(#req.lines == 256 and req.truncated)
req = P.NewProgressRequest(".dhp validate", 1)
assert(P.AppendProgressReply(req, "DarkHouse Progression validation: FAILED", 2))
for i=3,16 do assert(P.AppendProgressReply(req, "ERROR: test", i)) end
assert(not P.AppendProgressReply(req, "ERROR: test", 17))
print("PASS DHP: " .. #cases .. " reports, " .. count .. " server lines, 5 commands; RU/EN, formatting, delayed/multiline replies, unrelated/cross-command rejection, idle/hard timeout and cap")
