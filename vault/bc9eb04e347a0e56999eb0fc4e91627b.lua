if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "L\195\164uft schon auf diesem Server. F\195\188r einen Key tippe auf \226\128\158Hast du einen Key?\226\128\156.", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="Konnte in deinem Executor nicht geladen werden. Wechsle zu einem unterstützten Executor (Wave empfohlen) und starte erneut.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nKonnte in deinem Executor nicht geladen werden. Wechsle zu einem unterstützten Executor (Wave empfohlen) und starte erneut."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "de" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "Kostenlose Sitzung beendet"
M.EXPIRED_SUB   = "Hol dir einen Schlüssel auf keys.combowick.com\num ohne Wartezeit fortzufahren."

M.KEY_PROMPT         = "🔑 Schlüssel?"
M.KEY_BOX_TITLE      = "Schlüssel eingeben"
M.KEY_BOX_PLACEHOLDER = "Schlüssel hier einfügen…"
M.KEY_BOX_SUBMIT     = "Freischalten"
M.KEY_BOX_CHECKING   = "Wird geprüft…"
M.KEY_BOX_INVALID    = "Dieser Schlüssel ist ungültig. Bitte überprüfe ihn und versuche es erneut."
M.KEY_BOX_WRONGGAME  = "Dieser Schlüssel ist für ein anderes Spiel."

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
    Title = "COMBOWICK", Footer = "Kostenlose Version", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("Start",        "user")
Tabs.Key     = Window:AddTab("Premium-Schlüssel", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("Vorschläge", "message-square")
Tabs.UI      = Window:AddTab("Einstellungen", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ Manipulation erkannt", Description="In deinem Executor wurden veränderte Funktionen erkannt.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("Kostenlose Sitzung", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("Sitzungszeit: %s", M.formatTime(preRemaining)) or "Sitzungszeit: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("Abklingzeit: %s", M.formatTime(preRemaining)) or "Abklingzeit: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 Dieses Spiel wird noch nicht unterstützt.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ Die kostenlose Version ist in diesem Spiel nicht verfügbar.", true)
else
    InfoGroup:AddLabel("Die kostenlose Version ist nicht in jedem Spiel verfügbar.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("Hol dir einen 8-Stunden-Schlüssel, um die Abklingzeit zu entfernen.", true)
InfoGroup:AddButton({
    Text = "Schlüssel-Link kopieren", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="Link kopiert. Füge ihn in deinen Browser ein.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("Status", "shield")
local statusLabel = StatusGroup:AddLabel("Wird geprüft...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("Schlüssel eingeben")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "Schlüssel 🔑",
    Placeholder      = "Füge deinen Schlüssel hier ein...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ Kein Schlüssel eingegeben", Description="Bitte gib deinen Schlüssel ein.", Time=3})
        return
    end
    Library:Notify({Title="🔑 Überprüfung", Description="Schlüssel wird überprüft...", Time=2})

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
        local msg = "Dieser Schlüssel ist ungültig. Bitte überprüfe ihn und versuche es erneut."
        if err == "wrong_game" then
            msg = "Dieser Schlüssel ist für ein anderes Spiel. Hol dir einen Schlüssel für dieses Spiel."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "Netzwerkfehler. Bitte versuche es erneut."
        end
        Library:Notify({Title="❌ Ungültiger Schlüssel", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 Schlüssel gültig", Description="Für dieses Spiel sind noch keine Skripte festgelegt.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 Schlüssel gültig",
        Description = (#scripts == 1) and "Skript wird geladen..." or "Wähle ein Skript...",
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
    Text = "✅ Schlüssel absenden",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 Schlüssel holen",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="Kopiert", Description="Schlüssel-Link kopiert.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("Deine HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 HWID kopieren",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="Kopiert", Description="HWID kopiert.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 Verschlüsselte HWID kopieren",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="Kopiert", Description="Verschlüsselte HWID kopiert.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "Die Nachricht ist leer.", no_links = "Links sind nicht erlaubt.",
    too_long = "Die Nachricht ist zu lang (maximal 500 Zeichen).", rate_limited = "Du hast das Limit von 3 Nachrichten erreicht. Bitte versuche es später erneut.",
    busy = "Der Server ist ausgelastet. Bitte versuche es erneut.", banned = "Du darfst kein Feedback senden.",
    discord_error = "Senden fehlgeschlagen. Bitte versuche es erneut.", network = "Netzwerkfehler.",
    no_request = "Dein Executor kann keine Anfragen senden.", bad_response = "Der Server hat eine unerwartete Antwort zurückgegeben.",
    unreachable = "Dein Executor kann den Server nicht erreichen (TLS-Fehler). Bitte versuche einen anderen Executor.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("Vorschläge / Hilfe", "message-square")
FG:AddDropdown("FeedbackType", {Text = "Art", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "Nachricht", Placeholder = "Gib deine Nachricht ein (maximal 500 Zeichen, keine Links)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 Senden",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("Bitte warte %d Sekunden, bevor du erneut sendest.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "Die Nachricht ist leer."); return end
        if #msg > 500 then safeSet(fbStatus, "Die Nachricht ist zu lang (maximal 500 Zeichen)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "Links sind nicht erlaubt."); return
        end
        safeSet(fbStatus, "Wird gesendet...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ Gesendet. Danke!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "Dein Feedback wurde gesendet. Danke!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("Senden fehlgeschlagen: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("Maximal 3 Nachrichten pro Stunde. Keine Links oder Erwähnungen.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("Hilfe / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 Discord beitreten",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Discord-Link kopiert. Füge ihn in deinen Browser ein.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ Wie bekomme ich Premium?\nHol dir einen Schlüssel auf keys.combowick.com/verify und füge ihn im Tab Premium-Schlüssel ein. Ein Tippen genügt.", true)
HelpGroup:AddLabel("⏳ Warum habe ich eine Abklingzeit?\nDie kostenlose Version hat eine Wartezeit zwischen den Sitzungen. Ein 8-Stunden-Schlüssel entfernt sie vollständig.", true)
HelpGroup:AddLabel("🎮 Es funktioniert in meinem Spiel nicht.\nDie kostenlose Version ist nicht in jedem Spiel verfügbar. Schau in unseren Discord für die Liste der unterstützten Spiele.", true)
HelpGroup:AddLabel("🔑 Was ist meine HWID?\nDas ist deine Hardware-ID. Kopiere sie im Tab Premium-Schlüssel, falls der Support danach fragt.", true)

task.spawn(function()
    safeSet(statusLabel, "Wird authentifiziert...")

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
        safeSet(statusLabel, "Status: Fehlgeschlagen")
        Library:Notify({Title="COMBOWICK", Description="Die Sitzungsprüfung ist fehlgeschlagen.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 Schlüssel erforderlich")
            safeSet(hintLabel, "Diese Kopie braucht einen Schlüssel. Kostenlosen Zugang gibt es nur über unsere offiziellen Links.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="Hier brauchst du einen Schlüssel. Hol dir einen im Tab Premium-Schlüssel.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ Spiel deaktiviert")
            safeSet(hintLabel, "Die kostenlose Version ist hier nicht verfügbar. Hol dir einen Schlüssel.")
            Library:Notify({Title="COMBOWICK", Description="Die kostenlose Version ist für dieses Spiel deaktiviert. Bitte verwende einen Schlüssel.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "Status: Fehlgeschlagen")
        else
            safeSet(statusLabel, "Status: Authentifiziert")
            Library:Notify({Title="COMBOWICK", Description="Du bist authentifiziert.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("Verbleibende Zeit: %s", fmt))
                    safeSet(lSession, string.format("Sitzungszeit: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "Die Sitzung ist abgelaufen.")
                safeSet(lSession, "Sitzungszeit: abgelaufen")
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
                safeSet(statusLabel, "Status: Fehlgeschlagen")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "In Abklingzeit")
        safeSet(hintLabel, "Hol dir einen 8-Stunden-Schlüssel oder warte, bis die Abklingzeit endet.")
        Library:Notify({Title="COMBOWICK", Description="Du hast eine Abklingzeit. Hol dir einen Schlüssel, um die Wartezeit zu überspringen.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("Abklingzeit: %s", fmt))
                safeSet(lCooldown, string.format("Abklingzeit: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Die Abklingzeit ist beendet.")
            safeSet(lCooldown, "Abklingzeit: beendet")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="Die Abklingzeit ist beendet. Wird neu geladen...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Zu viele Anfragen")
        safeSet(hintLabel, "Zu viele Anfragen. Bitte warte.")
        Library:Notify({Title="COMBOWICK", Description="Zu viele Anfragen. Bitte warte einen Moment.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("Erneut in %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Wird neu geladen...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "Dienst pausiert")
        safeSet(hintLabel, "COMBOWICK ist vorübergehend offline.")
        Library:Notify({Title="COMBOWICK", Description="Der Dienst ist derzeit deaktiviert. Bitte versuche es später erneut.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "Gebannt")
        Library:Notify({Title="COMBOWICK", Description="Du bist gebannt.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 Spiel nicht unterstützt")
        safeSet(hintLabel, "Dieses Spiel wird noch nicht unterstützt. Premium-Schlüssel funktionieren weiterhin, wenn ein Skript verfügbar ist.")
        Library:Notify({Title="COMBOWICK", Description="Dieses Spiel wird noch nicht unterstützt.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 Schlüssel erforderlich")
        safeSet(hintLabel, "Dieses Spiel braucht einen Schlüssel. Gib ihn im Tab „Premium-Schlüssel“ ein.")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "Fehler")
        safeSet(hintLabel, "Server konnte nicht erreicht werden. Bitte führe das Skript erneut aus.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "Ein unbekannter Fehler ist aufgetreten."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("Menü", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="Benutzerdefinierter Cursor", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("Menü-Tastenkürzel"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="Menü-Tastenkürzel"})
MenuGroup:AddButton({Text="Entladen", Func=function() pcall(function() Library:Unload() end) end})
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