if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "\208\163\208\182\208\181 \208\183\208\176\208\191\209\131\209\137\208\181\208\189\208\190 \208\189\208\176 \209\141\209\130\208\190\208\188 \209\129\208\181\209\128\208\178\208\181\209\128\208\181. \208\167\209\130\208\190\208\177\209\139 \208\178\208\178\208\181\209\129\209\130\208\184 \208\186\208\187\209\142\209\135, \208\189\208\176\208\182\208\188\208\184 \208\186\208\189\208\190\208\191\208\186\209\131 \194\171\208\149\209\129\209\130\209\140 \208\186\208\187\209\142\209\135?\194\187.", Duration = 7 }) end)
    pcall(function() if _G.COMBOWICK_KEYPROMPT == false and _G.__CW_M and _G.__CW_M.showKeyPrompt then _G.__CW_M.showKeyPrompt() end end)
    return
end

-- a second run within a few seconds would rotate the first run's session token and break both
if _G.__CW_STARTING and os.clock() - _G.__CW_STARTING < 6 then return end
_G.__CW_STARTING = os.clock()

local HttpService = game:GetService("HttpService")
local Players     = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

pcall(function() if not game:IsLoaded() then game.Loaded:Wait() end end)
do
    local t = tick()
    while not LocalPlayer and (tick() - t) < 10 do task.wait(); LocalPlayer = Players.LocalPlayer end
end
if not LocalPlayer then return end
if not game.PlaceId or game.PlaceId == 0 then return end

local MODULE_URL = "https://raw.githubusercontent.com/checkurasshole/combowick-loader/main/combowick_module.lua"
local repo       = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"

local M
do
    local ok, m = pcall(function() return loadstring(game:HttpGet(MODULE_URL))() end)
    if ok and type(m) == "table" then M = m; _G.__CW_M = m end
end
if not M then
    warn("[COMBOWICK] module failed to load from " .. tostring(MODULE_URL))
    pcall(function() --[[CW_EXECNOTE]]
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="Не удалось загрузить на вашем экзекуторе. Перейдите на поддерживаемый (рекомендуем Wave) и запустите снова.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nНе удалось загрузить на вашем экзекуторе. Перейдите на поддерживаемый (рекомендуем Wave) и запустите снова."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "ru" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "Бесплатная сессия завершена"
M.EXPIRED_SUB   = "Получите ключ на keys.combowick.com\nчтобы продолжить без ожидания."

M.KEY_PROMPT         = "🔑 Есть ключ?"
M.KEY_BOX_TITLE      = "Введите ключ"
M.KEY_BOX_PLACEHOLDER = "Вставьте ключ сюда…"
M.KEY_BOX_SUBMIT     = "Разблокировать"
M.KEY_BOX_CHECKING   = "Проверка…"
M.KEY_BOX_INVALID    = "Этот ключ недействителен. Проверьте его и попробуйте снова."
M.KEY_BOX_WRONGGAME  = "Этот ключ для другой игры."

-- COVERAGE-FIRST (anti-haunt): decide whether this game is one we actually support BEFORE
-- anything visible or persistent. Kills the #1 complaint — the loader popping up in unrelated
-- games (Blade Ball, Brookhaven, …) a player teleported into and can't dismiss.
local preCheck = M.withRetry(M.checkSession, M.hwid)
local preCheckAt = os.clock()
preCheck = preCheck or { status = "error", remaining = 0, disabled = false }
local gameUnsupported = preCheck.status == "game_not_allowed"
local gameKeyRequired = preCheck.key_available == true         -- supported paid/key game
local gameConfidentlyUnsupported = gameUnsupported and not gameKeyRequired

-- Persist across teleports ONLY inside games we support (and only when we're sure — not on a
-- network error). In an uncovered game we never re-arm, so the loader stops following players.
if not gameConfidentlyUnsupported and preCheck.status ~= "error" then M.queueOnTeleport() end

-- Uncovered game with no key path: don't show the bar. Close any prior GUI and bail silently
-- so we never ambush players in games we don't support.
if gameConfidentlyUnsupported then
    pcall(function() if getgenv and getgenv().Library then getgenv().Library:Unload() end end)
    return
end

-- Returning key user with a saved key for THIS game: load its scripts (auto-run 1, picker 2+).
if M.tryNewKey() then return end
_G.__CW_KEYED = false

-- Free session (supported, non-key-locked games only).
if not gameUnsupported then
    if M.tryFreeSession(preCheck) then return end
end

do
    pcall(function() if getgenv and getgenv().Library then getgenv().Library:Unload() end end)
    local targets = {}
    if gethui then local ok, h = pcall(gethui); if ok and h then table.insert(targets, h) end end
    table.insert(targets, game:GetService("CoreGui"))
    for _, target in ipairs(targets) do
        for _, v in ipairs(target:GetChildren()) do
            local n = v.Name
            if n == "Obsidian" or n == "ObsidianLoading" or n == "LinoriaGui" then pcall(v.Destroy, v) end
        end
    end
end

local Library      = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
local Options      = Library.Options

local VaultModule       = M.VaultModule
local execPremiumScript = M.execPremiumScript

local function safeSet(lbl, text) pcall(function() lbl:SetText(text) end) end

local Window = Library:CreateWindow({
    Title = "COMBOWICK", Footer = "Бесплатная версия", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("Главная",        "user")
Tabs.Key     = Window:AddTab("Премиум-ключ", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("Предложения", "message-square")
Tabs.UI      = Window:AddTab("Настройки", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ Обнаружено вмешательство", Description="В вашем экзекуторе обнаружены изменённые функции.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("Бесплатная сессия", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("Время сессии: %s", M.formatTime(preRemaining)) or "Время сессии: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("Ожидание: %s", M.formatTime(preRemaining)) or "Ожидание: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 Эта игра пока не поддерживается.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ Бесплатная версия недоступна в этой игре.", true)
else
    InfoGroup:AddLabel("Бесплатная версия доступна не во всех играх.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("Приобретите 8-часовой ключ, чтобы убрать ожидание.", true)
InfoGroup:AddButton({
    Text = "Копировать ссылку на ключ", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="Ссылка скопирована. Вставьте её в браузер.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("Статус", "shield")
local statusLabel = StatusGroup:AddLabel("Проверка...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("Введите ключ")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "Ключ 🔑",
    Placeholder      = "Вставьте ключ сюда...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ Ключ не введён", Description="Пожалуйста, введите ключ.", Time=3})
        return
    end
    Library:Notify({Title="🔑 Проверка", Description="Проверка ключа...", Time=2})

    -- NEW backend: validate the key + get this game's scripts in one call.
    local data, err
    for attempt = 1, 3 do   -- retry server hiccups (cold start) so a valid key isn't called invalid
        data, err = M.validateKeyNew(key)
        if type(data) == "table" then break end
        local ne = type(err) == "string" and err:lower() or ""
        if not (ne:find("network") or ne:find("request") or ne:find("response") or ne == "empty") then break end
        if attempt < 3 then task.wait(1.2 * attempt) end
    end
    if type(data) ~= "table" then
        local msg = "Этот ключ недействителен. Проверьте его и попробуйте снова."
        if err == "wrong_game" then
            msg = "Этот ключ для другой игры. Получите ключ для этой игры."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "Ошибка сети. Пожалуйста, попробуйте снова."
        end
        Library:Notify({Title="❌ Неверный ключ", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 Ключ действителен", Description="Для этой игры пока не заданы скрипты.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 Ключ действителен",
        Description = (#scripts == 1) and "Загрузка скрипта..." or "Выберите скрипт...",
        Time = 3,
    })
    task.wait(0.4)
    if M.showSelector(scripts) then pcall(function() Library:Unload() end) end
end

local function readKeyFromBox()
    local raw
    pcall(function()
        local holder = Options and Options.KeyInput and Options.KeyInput.Holder
        local box = holder and holder:FindFirstChildOfClass("TextBox")
        if box then raw = box.Text end
    end)
    local key = M.cleanKey(raw)
    if key == "" then key = M.cleanKey(Options and Options.KeyInput and Options.KeyInput.Value) end
    if key == "" then key = M.cleanKey(keyInputValue) end
    return key
end

KeyGroup:AddButton({
    Text = "✅ Отправить ключ",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 Получить ключ",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="Скопировано", Description="Ссылка на ключ скопирована.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("Ваш HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 Копировать HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="Скопировано", Description="HWID скопирован.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 Копировать зашифрованный HWID",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="Скопировано", Description="Зашифрованный HWID скопирован.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "Сообщение пустое.", no_links = "Ссылки запрещены.",
    too_long = "Сообщение слишком длинное (максимум 500 символов).", rate_limited = "Вы достигли лимита в 3 сообщения. Повторите попытку позже.",
    busy = "Сервер занят. Повторите попытку.", banned = "Вам не разрешено отправлять отзывы.",
    discord_error = "Не удалось отправить. Повторите попытку.", network = "Ошибка сети.",
    no_request = "Ваш экзекьютор не может отправлять запросы.", bad_response = "Сервер вернул неожиданный ответ.",
    unreachable = "Ваш экзекьютор не может подключиться к серверу (ошибка TLS). Попробуйте другой экзекьютор.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("Предложения / Помощь", "message-square")
FG:AddDropdown("FeedbackType", {Text = "Тип", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "Сообщение", Placeholder = "Введите сообщение (максимум 500 символов, без ссылок)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 Отправить",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("Подождите %d секунд перед повторной отправкой.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "Сообщение пустое."); return end
        if #msg > 500 then safeSet(fbStatus, "Сообщение слишком длинное (максимум 500 символов)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "Ссылки запрещены."); return
        end
        safeSet(fbStatus, "Отправка...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ Отправлено. Спасибо!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "Ваш отзыв отправлен. Спасибо!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("Не удалось отправить: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("Максимум 3 сообщения в час. Без ссылок и упоминаний.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("Помощь / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 Присоединиться к Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Ссылка на Discord скопирована. Вставьте её в браузер.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ Как получить премиум?\nПолучите ключ на keys.combowick.com/verify и вставьте его во вкладку Премиум-ключ. Одного нажатия достаточно.", true)
HelpGroup:AddLabel("⏳ Почему у меня ожидание?\nВ бесплатной версии между сессиями есть период ожидания. 8-часовой ключ полностью его убирает.", true)
HelpGroup:AddLabel("🎮 Не работает в моей игре.\nБесплатная версия доступна не во всех играх. Список поддерживаемых игр смотрите в нашем Discord.", true)
HelpGroup:AddLabel("🔑 Что такое мой HWID?\nЭто идентификатор вашего оборудования. Скопируйте его во вкладке Премиум-ключ, если поддержка попросит.", true)

task.spawn(function()
    safeSet(statusLabel, "Аутентификация...")

    -- no session token involved: the first check's answer still holds (a check of an active session rotates its token,
    -- so anything that uses a token keeps asking)
    local result
    local preAge = os.clock() - preCheckAt
    if (preCheck.status == "cooldown" or preCheck.status == "key_required" or preCheck.status == "game_not_allowed") and preAge < 60 then
        result = preCheck
        if tonumber(result.remaining) then result.remaining = math.max(0, tonumber(result.remaining) - math.floor(preAge)) end
    else
        result = M.withRetry(M.checkSession, M.hwid)
    end

    if result == nil then
        safeSet(statusLabel, "Статус: Ошибка")
        Library:Notify({Title="COMBOWICK", Description="Не удалось проверить сессию.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 Нужен ключ")
            safeSet(hintLabel, "Для этой копии нужен ключ. Бесплатный доступ только по нашим официальным ссылкам.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="Здесь нужен ключ. Получите его на вкладке Премиум-ключ.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ Игра отключена")
            safeSet(hintLabel, "Бесплатная версия здесь недоступна. Получите ключ.")
            Library:Notify({Title="COMBOWICK", Description="Бесплатная версия отключена для этой игры. Используйте ключ.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "Статус: Ошибка")
        else
            safeSet(statusLabel, "Статус: Аутентифицирован")
            Library:Notify({Title="COMBOWICK", Description="Вы аутентифицированы.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("Осталось времени: %s", fmt))
                    safeSet(lSession, string.format("Время сессии: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "Сессия истекла.")
                safeSet(lSession, "Время сессии: истекло")
                _G.COMBOWICK_ACTIVE = false
                if _G.__CW_KEYED then return end   -- key entered mid-session: keep the paid script open
                if M._keyPromptGui then pcall(function() M._keyPromptGui:Destroy() end); _G.COMBOWICK_KEYPROMPT = false end
                pcall(function() Library:Unload() end)
                M.showExpiredPopup(function() M.reloadExist() end)
            end)
            local scriptUrl = M.getScriptForGame(token)
            if M.loadFreeScript(scriptUrl, token) then task.wait(2); pcall(function() Library:Unload() end); pcall(M.showKeyPrompt)
            else
                loadFailed = true
                _G.COMBOWICK_ACTIVE = false
                safeSet(statusLabel, "Статус: Ошибка")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Ожидание")
        safeSet(hintLabel, "Получите 8-часовой ключ или дождитесь окончания ожидания.")
        Library:Notify({Title="COMBOWICK", Description="У вас ожидание. Получите ключ, чтобы пропустить его.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("Ожидание: %s", fmt))
                safeSet(lCooldown, string.format("Ожидание: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Ожидание завершено.")
            safeSet(lCooldown, "Ожидание: завершено")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="Ожидание завершено. Перезагрузка...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Слишком много запросов")
        safeSet(hintLabel, "Слишком много запросов. Пожалуйста, подождите.")
        Library:Notify({Title="COMBOWICK", Description="Слишком много запросов. Подождите немного.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("Повтор через %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Перезагрузка...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "Сервис приостановлен")
        safeSet(hintLabel, "COMBOWICK временно недоступен.")
        Library:Notify({Title="COMBOWICK", Description="Сервис в данный момент отключён. Повторите попытку позже.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "Заблокирован")
        Library:Notify({Title="COMBOWICK", Description="Вы заблокированы.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 Игра не поддерживается")
        safeSet(hintLabel, "Эта игра пока не поддерживается. Премиум-ключи всё равно работают, если скрипт доступен.")
        Library:Notify({Title="COMBOWICK", Description="Эта игра пока не поддерживается.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 Нужен ключ")
        safeSet(hintLabel, "Для этой игры нужен ключ. Введите его на вкладке «Премиум-ключ».")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "Ошибка")
        safeSet(hintLabel, "Не удалось подключиться к серверу. Запустите скрипт снова.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "Произошла неизвестная ошибка."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("Меню", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="Свой курсор", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("Клавиша меню"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="Клавиша меню"})
MenuGroup:AddButton({Text="Выгрузить", Func=function() pcall(function() Library:Unload() end) end})
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({"MenuKeybind", "KeyInput", "FeedbackMsg"})
ThemeManager:SetFolder("COMBOWICK")
SaveManager:SetFolder("COMBOWICK/game")
SaveManager:BuildConfigSection(Tabs.UI)
ThemeManager:ApplyToTab(Tabs.UI)
pcall(function() if M.addGoldTheme then M.addGoldTheme(Library, Tabs.UI) end end)
SaveManager:LoadAutoloadConfig()