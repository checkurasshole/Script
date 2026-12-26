if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "D\195\169j\195\160 lanc\195\169 sur ce serveur. Pour utiliser une cl\195\169, touche le bouton \194\171 Tu as une cl\195\169 ? \194\187.", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="Impossible de charger sur ton exécuteur. Passe à un exécuteur compatible (Wave recommandé) et relance le script.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nImpossible de charger sur ton exécuteur. Passe à un exécuteur compatible (Wave recommandé) et relance le script."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "fr" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "Session gratuite terminée"
M.EXPIRED_SUB   = "Obtenez une clé sur keys.combowick.com\npour continuer sans temps d'attente."

M.KEY_PROMPT         = "🔑 Une clé ?"
M.KEY_BOX_TITLE      = "Entrez votre clé"
M.KEY_BOX_PLACEHOLDER = "Collez votre clé ici…"
M.KEY_BOX_SUBMIT     = "Déverrouiller"
M.KEY_BOX_CHECKING   = "Vérification…"
M.KEY_BOX_INVALID    = "Cette clé n'est pas valide. Vérifiez-la et réessayez."
M.KEY_BOX_WRONGGAME  = "Cette clé est pour un autre jeu."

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
    Title = "COMBOWICK", Footer = "Version gratuite", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("Principal",        "user")
Tabs.Key     = Window:AddTab("Clé Premium", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("Suggestions", "message-square")
Tabs.UI      = Window:AddTab("Paramètres", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ Modification détectée", Description="Des fonctions modifiées ont été détectées dans ton exécuteur.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("Session gratuite", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("Temps de session : %s", M.formatTime(preRemaining)) or "Temps de session : —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("Temps d'attente : %s", M.formatTime(preRemaining)) or "Temps d'attente : —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 Ce jeu n'est pas encore pris en charge.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ La version gratuite n'est pas disponible dans ce jeu.", true)
else
    InfoGroup:AddLabel("La version gratuite n'est pas disponible dans tous les jeux.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("Passez à une clé de 8 heures pour supprimer le temps d'attente.", true)
InfoGroup:AddButton({
    Text = "Copier le lien de la clé", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="Lien copié. Collez-le dans votre navigateur.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("Statut", "shield")
local statusLabel = StatusGroup:AddLabel("Vérification...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("Entrez votre clé")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "Clé 🔑",
    Placeholder      = "Collez votre clé ici...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ Aucune clé saisie", Description="Veuillez saisir votre clé.", Time=3})
        return
    end
    Library:Notify({Title="🔑 Vérification", Description="Validation de votre clé...", Time=2})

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
        local msg = "Cette clé n'est pas valide. Veuillez la vérifier et réessayer."
        if err == "wrong_game" then
            msg = "Cette clé est pour un autre jeu. Obtenez une clé pour ce jeu."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "Erreur réseau. Veuillez réessayer."
        end
        Library:Notify({Title="❌ Clé invalide", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 Clé valide", Description="Aucun script n'est encore défini pour ce jeu.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 Clé valide",
        Description = (#scripts == 1) and "Chargement du script..." or "Choisissez un script...",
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
    Text = "✅ Valider la clé",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 Obtenir une clé",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="Copié", Description="Lien de la clé copié.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("Votre HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 Copier le HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="Copié", Description="HWID copié.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 Copier le HWID chiffré",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="Copié", Description="HWID chiffré copié.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "Le message est vide.", no_links = "Les liens ne sont pas autorisés.",
    too_long = "Le message est trop long (500 caractères maximum).", rate_limited = "Vous avez atteint la limite de 3 messages. Veuillez réessayer plus tard.",
    busy = "Le serveur est occupé. Veuillez réessayer.", banned = "Vous n'êtes pas autorisé à envoyer des commentaires.",
    discord_error = "L'envoi a échoué. Veuillez réessayer.", network = "Erreur réseau.",
    no_request = "Votre exécuteur ne peut pas envoyer de requêtes.", bad_response = "Le serveur a renvoyé une réponse inattendue.",
    unreachable = "Votre exécuteur ne peut pas joindre le serveur (erreur TLS). Essayez un autre exécuteur.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("Suggestions / Aide", "message-square")
FG:AddDropdown("FeedbackType", {Text = "Type", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "Message", Placeholder = "Saisissez votre message (500 caractères maximum, sans lien)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 Envoyer",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("Veuillez patienter %d secondes avant de renvoyer.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "Le message est vide."); return end
        if #msg > 500 then safeSet(fbStatus, "Le message est trop long (500 caractères maximum)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "Les liens ne sont pas autorisés."); return
        end
        safeSet(fbStatus, "Envoi...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ Envoyé. Merci !")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "Votre commentaire a été envoyé. Merci !", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("Échec de l'envoi : " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("Maximum 3 messages par heure. Aucun lien ni mention.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("Aide / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 Rejoindre Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Lien Discord copié. Collez-le dans votre navigateur.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ Comment obtenir Premium ?\nObtenez une clé sur keys.combowick.com/verify, puis collez-la dans l'onglet Clé Premium. Un seul clic suffit.", true)
HelpGroup:AddLabel("⏳ Pourquoi suis-je en temps d'attente ?\nLa version gratuite impose un délai entre les sessions. Une clé de 8 heures le supprime complètement.", true)
HelpGroup:AddLabel("🎮 Ça ne marche pas dans mon jeu.\nLa version gratuite n'est pas disponible dans tous les jeux. Consultez notre Discord pour la liste des jeux pris en charge.", true)
HelpGroup:AddLabel("🔑 Qu'est-ce que mon HWID ?\nC'est l'identifiant de votre matériel. Copiez-le depuis l'onglet Clé Premium si le support le demande.", true)

task.spawn(function()
    safeSet(statusLabel, "Authentification...")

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
        safeSet(statusLabel, "Statut : Échec")
        Library:Notify({Title="COMBOWICK", Description="La vérification de la session a échoué.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 Clé requise")
            safeSet(hintLabel, "Cette copie a besoin d'une clé. L'accès gratuit passe uniquement par nos liens officiels.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="Une clé est requise ici. Prends-en une dans l'onglet Clé Premium.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ Jeu désactivé")
            safeSet(hintLabel, "La version gratuite n'est pas disponible ici. Obtenez une clé.")
            Library:Notify({Title="COMBOWICK", Description="La version gratuite est désactivée pour ce jeu. Veuillez utiliser une clé.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "Statut : Échec")
        else
            safeSet(statusLabel, "Statut : Authentifié")
            Library:Notify({Title="COMBOWICK", Description="Vous êtes authentifié.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("Temps restant : %s", fmt))
                    safeSet(lSession, string.format("Temps de session : %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "La session a expiré.")
                safeSet(lSession, "Temps de session : expiré")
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
                safeSet(statusLabel, "Statut : Échec")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "En temps d'attente")
        safeSet(hintLabel, "Obtenez une clé de 8 heures ou attendez la fin du temps d'attente.")
        Library:Notify({Title="COMBOWICK", Description="Vous êtes en temps d'attente. Obtenez une clé pour éviter l'attente.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("Temps d'attente : %s", fmt))
                safeSet(lCooldown, string.format("Temps d'attente : %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Le temps d'attente est terminé.")
            safeSet(lCooldown, "Temps d'attente : terminé")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="Le temps d'attente est terminé. Rechargement...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Trop de requêtes")
        safeSet(hintLabel, "Trop de requêtes. Veuillez patienter.")
        Library:Notify({Title="COMBOWICK", Description="Trop de requêtes. Attends un instant.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("Réessai dans %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Rechargement...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "Service en pause")
        safeSet(hintLabel, "COMBOWICK est temporairement hors ligne.")
        Library:Notify({Title="COMBOWICK", Description="Le service est actuellement désactivé. Veuillez réessayer plus tard.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "Banni")
        Library:Notify({Title="COMBOWICK", Description="Vous êtes banni.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 Jeu non pris en charge")
        safeSet(hintLabel, "Ce jeu n'est pas encore pris en charge. Les clés Premium fonctionnent toujours si un script est disponible.")
        Library:Notify({Title="COMBOWICK", Description="Ce jeu n'est pas encore pris en charge.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 Clé requise")
        safeSet(hintLabel, "Ce jeu a besoin d'une clé. Entre-la dans l'onglet « Clé Premium ».")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "Erreur")
        safeSet(hintLabel, "Impossible de joindre le serveur. Veuillez relancer le script.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "Une erreur inconnue s'est produite."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("Menu", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="Curseur personnalisé", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("Raccourci du menu"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="Raccourci du menu"})
MenuGroup:AddButton({Text="Décharger", Func=function() pcall(function() Library:Unload() end) end})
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