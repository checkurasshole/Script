if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "Ya se est\195\161 ejecutando en este servidor. Para usar una key, toca el bot\195\179n \194\191Tienes una key?.", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="No se pudo cargar en tu ejecutor. Cambia a un ejecutor compatible (recomendamos Wave) y vuelve a ejecutarlo.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nNo se pudo cargar en tu ejecutor. Cambia a un ejecutor compatible (recomendamos Wave) y vuelve a ejecutarlo."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "es" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "Sesión gratuita finalizada"
M.EXPIRED_SUB   = "Consigue una clave en keys.combowick.com\npara continuar sin tiempo de espera."

M.KEY_PROMPT         = "🔑 ¿Tienes clave?"
M.KEY_BOX_TITLE      = "Introduce tu clave"
M.KEY_BOX_PLACEHOLDER = "Pega tu clave aquí…"
M.KEY_BOX_SUBMIT     = "Desbloquear"
M.KEY_BOX_CHECKING   = "Verificando…"
M.KEY_BOX_INVALID    = "Esa clave no es válida. Compruébala e inténtalo de nuevo."
M.KEY_BOX_WRONGGAME  = "Esta clave es para otro juego."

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
    Title = "COMBOWICK", Footer = "Versión gratuita", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("Principal",        "user")
Tabs.Key     = Window:AddTab("Clave Premium", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("Sugerencias", "message-square")
Tabs.UI      = Window:AddTab("Ajustes", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ Modificación detectada", Description="Se detectaron funciones modificadas en tu ejecutor.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("Sesión gratuita", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("Tiempo de sesión: %s", M.formatTime(preRemaining)) or "Tiempo de sesión: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("Espera: %s", M.formatTime(preRemaining)) or "Espera: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 Este juego aún no es compatible.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ La versión gratuita no está disponible en este juego.", true)
else
    InfoGroup:AddLabel("La versión gratuita no está disponible en todos los juegos.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("Consigue una clave de 8 horas para eliminar el tiempo de espera.", true)
InfoGroup:AddButton({
    Text = "Copiar enlace de la clave", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="Enlace copiado. Pégalo en tu navegador.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("Estado", "shield")
local statusLabel = StatusGroup:AddLabel("Comprobando...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("Introduce tu clave")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "Clave 🔑",
    Placeholder      = "Pega tu clave aquí...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ No se introdujo ninguna clave", Description="Por favor, introduce tu clave.", Time=3})
        return
    end
    Library:Notify({Title="🔑 Verificando", Description="Validando tu clave...", Time=2})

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
        local msg = "Esa clave no es válida. Compruébala e inténtalo de nuevo."
        if err == "wrong_game" then
            msg = "Esta clave es para otro juego. Consigue una clave para este juego."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "Error de red. Inténtalo de nuevo."
        end
        Library:Notify({Title="❌ Clave no válida", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 Clave válida", Description="Aún no hay scripts configurados para este juego.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 Clave válida",
        Description = (#scripts == 1) and "Cargando script..." or "Elige un script...",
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
    Text = "✅ Enviar clave",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 Obtener clave",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="Copiado", Description="Enlace de la clave copiado.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("Tu HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 Copiar HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="Copiado", Description="HWID copiado.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 Copiar HWID cifrado",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="Copiado", Description="HWID cifrado copiado.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "El mensaje está vacío.", no_links = "No se permiten enlaces.",
    too_long = "El mensaje es demasiado largo (máximo 500 caracteres).", rate_limited = "Has alcanzado el límite de 3 mensajes. Inténtalo de nuevo más tarde.",
    busy = "El servidor está ocupado. Inténtalo de nuevo.", banned = "No tienes permiso para enviar comentarios.",
    discord_error = "Error al enviar. Inténtalo de nuevo.", network = "Error de red.",
    no_request = "Tu ejecutor no puede enviar solicitudes.", bad_response = "El servidor devolvió una respuesta inesperada.",
    unreachable = "Tu ejecutor no puede conectar con el servidor (error TLS). Prueba con otro ejecutor.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("Sugerencias / Ayuda", "message-square")
FG:AddDropdown("FeedbackType", {Text = "Tipo", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "Mensaje", Placeholder = "Escribe tu mensaje (máximo 500 caracteres, sin enlaces)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 Enviar",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("Espera %d segundos antes de volver a enviar.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "El mensaje está vacío."); return end
        if #msg > 500 then safeSet(fbStatus, "El mensaje es demasiado largo (máximo 500 caracteres)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "No se permiten enlaces."); return
        end
        safeSet(fbStatus, "Enviando...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ Enviado. ¡Gracias!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "Tu comentario fue enviado. ¡Gracias!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("Error al enviar: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("Máximo 3 mensajes por hora. Sin enlaces ni menciones.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("Ayuda / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 Unirse a Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Enlace de Discord copiado. Pégalo en tu navegador.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ ¿Cómo consigo premium?\nConsigue una clave en keys.combowick.com/verify y pégala en la pestaña Clave Premium. Con un toque basta.", true)
HelpGroup:AddLabel("⏳ ¿Por qué estoy en espera?\nLa versión gratuita tiene un período de espera entre sesiones. Una clave de 8 horas lo elimina por completo.", true)
HelpGroup:AddLabel("🎮 No funciona en mi juego.\nLa versión gratuita no está disponible en todos los juegos. Consulta nuestro Discord para ver la lista de juegos compatibles.", true)
HelpGroup:AddLabel("🔑 ¿Qué es mi HWID?\nEs el ID de tu hardware. Cópialo desde la pestaña Clave Premium si el soporte lo solicita.", true)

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
        safeSet(statusLabel, "Estado: Fallido")
        Library:Notify({Title="COMBOWICK", Description="La verificación de la sesión falló.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 Clave necesaria")
            safeSet(hintLabel, "Esta copia necesita una clave. El acceso gratis es solo desde nuestros enlaces oficiales.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="Aquí se necesita una clave. Consigue una en la pestaña Clave Premium.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ Juego desactivado")
            safeSet(hintLabel, "La versión gratuita no está disponible aquí. Consigue una clave.")
            Library:Notify({Title="COMBOWICK", Description="La versión gratuita está desactivada para este juego. Usa una clave.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "Estado: Fallido")
        else
            safeSet(statusLabel, "Estado: Autenticado")
            Library:Notify({Title="COMBOWICK", Description="Estás autenticado.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("Tiempo restante: %s", fmt))
                    safeSet(lSession, string.format("Tiempo de sesión: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "La sesión ha expirado.")
                safeSet(lSession, "Tiempo de sesión: expirado")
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
                safeSet(statusLabel, "Estado: Fallido")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "En espera")
        safeSet(hintLabel, "Consigue una clave de 8 horas o espera a que termine la espera.")
        Library:Notify({Title="COMBOWICK", Description="Estás en espera. Consigue una clave para saltarte la espera.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("Espera: %s", fmt))
                safeSet(lCooldown, string.format("Espera: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "La espera ha terminado.")
            safeSet(lCooldown, "Espera: finalizada")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="La espera ha terminado. Recargando...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Demasiadas solicitudes")
        safeSet(hintLabel, "Demasiadas solicitudes. Espera.")
        Library:Notify({Title="COMBOWICK", Description="Demasiadas solicitudes. Espera un momento.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("Reintentar en %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Recargando...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "Servicio en pausa")
        safeSet(hintLabel, "COMBOWICK está temporalmente fuera de línea.")
        Library:Notify({Title="COMBOWICK", Description="El servicio está desactivado actualmente. Inténtalo de nuevo más tarde.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "Baneado")
        Library:Notify({Title="COMBOWICK", Description="Estás baneado.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 Juego no compatible")
        safeSet(hintLabel, "Este juego aún no es compatible. Las claves Premium siguen funcionando si hay un script disponible.")
        Library:Notify({Title="COMBOWICK", Description="Este juego aún no es compatible.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 Clave necesaria")
        safeSet(hintLabel, "Este juego necesita una clave. Introdúcela en la pestaña 'Clave Premium'.")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "Error")
        safeSet(hintLabel, "No se pudo conectar con el servidor. Ejecuta el script de nuevo.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "Se produjo un error desconocido."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("Menú", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="Cursor personalizado", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("Atajo del menú"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="Atajo del menú"})
MenuGroup:AddButton({Text="Descargar", Func=function() pcall(function() Library:Unload() end) end})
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