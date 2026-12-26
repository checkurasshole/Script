if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "J\195\161 est\195\161 rodando neste servidor. Para usar uma key, toque no bot\195\163o Tem uma key?.", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="Não foi possível carregar no seu executor. Troque para um executor compatível (recomendamos o Wave) e execute de novo.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nNão foi possível carregar no seu executor. Troque para um executor compatível (recomendamos o Wave) e execute de novo."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "pt" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "Sessão gratuita encerrada"
M.EXPIRED_SUB   = "Obtenha uma chave em keys.combowick.com\npara continuar sem tempo de espera."

M.KEY_PROMPT         = "🔑 Tem uma chave?"
M.KEY_BOX_TITLE      = "Insira sua chave"
M.KEY_BOX_PLACEHOLDER = "Cole sua chave aqui…"
M.KEY_BOX_SUBMIT     = "Desbloquear"
M.KEY_BOX_CHECKING   = "Verificando…"
M.KEY_BOX_INVALID    = "Essa chave não é válida. Verifique e tente novamente."
M.KEY_BOX_WRONGGAME  = "Esta chave é para outro jogo."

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
    Title = "COMBOWICK", Footer = "Versão grátis", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("Principal",        "user")
Tabs.Key     = Window:AddTab("Chave Premium", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("Sugestões", "message-square")
Tabs.UI      = Window:AddTab("Configurações", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ Alteração detectada", Description="Foram detectadas funções modificadas no seu executor.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("Sessão gratuita", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("Tempo de sessão: %s", M.formatTime(preRemaining)) or "Tempo de sessão: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("Espera: %s", M.formatTime(preRemaining)) or "Espera: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 Este jogo ainda não é suportado.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ A versão gratuita não está disponível neste jogo.", true)
else
    InfoGroup:AddLabel("A versão gratuita não está disponível em todos os jogos.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("Adquira uma chave de 8 horas para remover o tempo de espera.", true)
InfoGroup:AddButton({
    Text = "Copiar link da chave", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="Link copiado. Cole no seu navegador.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("Status", "shield")
local statusLabel = StatusGroup:AddLabel("Verificando...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("Insira sua chave")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "Chave 🔑",
    Placeholder      = "Cole sua chave aqui...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ Nenhuma chave inserida", Description="Por favor, insira sua chave.", Time=3})
        return
    end
    Library:Notify({Title="🔑 Verificando", Description="Validando sua chave...", Time=2})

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
        local msg = "Essa chave não é válida. Verifique e tente novamente."
        if err == "wrong_game" then
            msg = "Esta chave é para outro jogo. Obtenha uma chave para este jogo."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "Erro de rede. Tente novamente."
        end
        Library:Notify({Title="❌ Chave inválida", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 Chave válida", Description="Ainda não há scripts definidos para este jogo.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 Chave válida",
        Description = (#scripts == 1) and "Carregando script..." or "Escolha um script...",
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
    Text = "✅ Enviar chave",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 Obter chave",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="Copiado", Description="Link da chave copiado.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("Seu HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 Copiar HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="Copiado", Description="HWID copiado.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 Copiar HWID criptografado",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="Copiado", Description="HWID criptografado copiado.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "A mensagem está vazia.", no_links = "Links não são permitidos.",
    too_long = "A mensagem é muito longa (máximo de 500 caracteres).", rate_limited = "Você atingiu o limite de 3 mensagens. Tente novamente mais tarde.",
    busy = "O servidor está ocupado. Tente novamente.", banned = "Você não tem permissão para enviar feedback.",
    discord_error = "Falha no envio. Tente novamente.", network = "Erro de rede.",
    no_request = "Seu executor não consegue enviar solicitações.", bad_response = "O servidor retornou uma resposta inesperada.",
    unreachable = "Seu executor não consegue acessar o servidor (erro TLS). Tente outro executor.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("Sugestões / Ajuda", "message-square")
FG:AddDropdown("FeedbackType", {Text = "Tipo", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "Mensagem", Placeholder = "Digite sua mensagem (máximo de 500 caracteres, sem links)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 Enviar",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("Aguarde %d segundos antes de enviar novamente.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "A mensagem está vazia."); return end
        if #msg > 500 then safeSet(fbStatus, "A mensagem é muito longa (máximo de 500 caracteres)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "Links não são permitidos."); return
        end
        safeSet(fbStatus, "Enviando...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ Enviado. Obrigado!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "Seu feedback foi enviado. Obrigado!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("Falha ao enviar: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("Máximo de 3 mensagens por hora. Sem links ou menções.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("Ajuda / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 Entrar no Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Link do Discord copiado. Cole no seu navegador.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ Como obtenho o premium?\nObtenha uma chave em keys.combowick.com/verify e cole na aba Chave Premium. Um toque é suficiente.", true)
HelpGroup:AddLabel("⏳ Por que estou em espera?\nA versão gratuita tem um período de espera entre sessões. Uma chave de 8 horas remove isso completamente.", true)
HelpGroup:AddLabel("🎮 Não funciona no meu jogo.\nA versão gratuita não está disponível em todos os jogos. Confira nosso Discord para a lista de jogos suportados.", true)
HelpGroup:AddLabel("🔑 O que é o meu HWID?\nÉ o ID do seu hardware. Copie-o na aba Chave Premium se o suporte solicitar.", true)

task.spawn(function()
    safeSet(statusLabel, "Autenticando...")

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
        safeSet(statusLabel, "Status: Falhou")
        Library:Notify({Title="COMBOWICK", Description="A verificação da sessão falhou.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 Chave necessária")
            safeSet(hintLabel, "Esta cópia precisa de uma chave. O acesso grátis é só pelos nossos links oficiais.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="É preciso ter uma chave aqui. Pegue uma na aba Chave Premium.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ Jogo desativado")
            safeSet(hintLabel, "A versão gratuita não está disponível aqui. Obtenha uma chave.")
            Library:Notify({Title="COMBOWICK", Description="A versão gratuita está desativada para este jogo. Use uma chave.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "Status: Falhou")
        else
            safeSet(statusLabel, "Status: Autenticado")
            Library:Notify({Title="COMBOWICK", Description="Você está autenticado.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("Tempo restante: %s", fmt))
                    safeSet(lSession, string.format("Tempo de sessão: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "A sessão expirou.")
                safeSet(lSession, "Tempo de sessão: expirado")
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
                safeSet(statusLabel, "Status: Falhou")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Em espera")
        safeSet(hintLabel, "Obtenha uma chave de 8 horas ou aguarde o fim da espera.")
        Library:Notify({Title="COMBOWICK", Description="Você está em espera. Obtenha uma chave para pular a espera.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("Espera: %s", fmt))
                safeSet(lCooldown, string.format("Espera: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "O tempo de espera terminou.")
            safeSet(lCooldown, "Espera: concluída")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="O tempo de espera terminou. Recarregando...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Muitas solicitações")
        safeSet(hintLabel, "Muitas solicitações. Aguarde.")
        Library:Notify({Title="COMBOWICK", Description="Muitas solicitações. Aguarde um momento.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("Tentar novamente em %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Recarregando...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "Serviço pausado")
        safeSet(hintLabel, "O COMBOWICK está temporariamente offline.")
        Library:Notify({Title="COMBOWICK", Description="O serviço está desativado no momento. Tente novamente mais tarde.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "Banido")
        Library:Notify({Title="COMBOWICK", Description="Você está banido.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 Jogo não suportado")
        safeSet(hintLabel, "Este jogo ainda não é suportado. As chaves Premium ainda funcionam se houver um script disponível.")
        Library:Notify({Title="COMBOWICK", Description="Este jogo ainda não é suportado.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 Chave necessária")
        safeSet(hintLabel, "Este jogo precisa de uma chave. Digite-a na aba 'Chave Premium'.")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "Erro")
        safeSet(hintLabel, "Não foi possível acessar o servidor. Execute o script novamente.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "Ocorreu um erro desconhecido."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("Menu", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="Cursor personalizado", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("Atalho do menu"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="Atalho do menu"})
MenuGroup:AddButton({Text="Descarregar", Func=function() pcall(function() Library:Unload() end) end})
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