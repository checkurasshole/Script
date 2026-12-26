if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "Tumatakbo na sa server na ito. Para gumamit ng key, i-tap ang Have a key? na button.", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="Hindi ma-load sa executor mo. Lumipat sa suportadong executor (Wave ang inirerekomenda) at patakbuhin ulit.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nHindi ma-load sa executor mo. Lumipat sa suportadong executor (Wave ang inirerekomenda) at patakbuhin ulit."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "fil" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "Tapos na ang libreng session"
M.EXPIRED_SUB   = "Kumuha ng key sa keys.combowick.com\npara magpatuloy nang walang hintay."

M.KEY_PROMPT         = "🔑 May key ka?"
M.KEY_BOX_TITLE      = "Ilagay ang iyong key"
M.KEY_BOX_PLACEHOLDER = "I-paste ang key mo dito…"
M.KEY_BOX_SUBMIT     = "I-unlock"
M.KEY_BOX_CHECKING   = "Sinusuri…"
M.KEY_BOX_INVALID    = "Hindi wasto ang key na iyon. Suriin at subukan ulit."
M.KEY_BOX_WRONGGAME  = "Ang key na ito ay para sa ibang laro."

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
    Title = "COMBOWICK", Footer = "Libreng bersyon", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("Pangunahin",        "user")
Tabs.Key     = Window:AddTab("Premium Key", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("Mga Suhestiyon", "message-square")
Tabs.UI      = Window:AddTab("Mga Setting", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ May nabagong bahagi", Description="May nakitang binagong function sa executor mo.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("Libreng Session", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("Oras ng session: %s", M.formatTime(preRemaining)) or "Oras ng session: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("Cooldown: %s", M.formatTime(preRemaining)) or "Cooldown: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 Hindi pa suportado ang larong ito.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ Hindi available ang libreng bersyon sa larong ito.", true)
else
    InfoGroup:AddLabel("Hindi available ang libreng bersyon sa bawat laro.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("Mag-upgrade sa 8-oras na key para alisin ang cooldown.", true)
InfoGroup:AddButton({
    Text = "Kopyahin ang link ng key", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="Nakopya ang link. I-paste ito sa iyong browser.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("Katayuan", "shield")
local statusLabel = StatusGroup:AddLabel("Sinusuri...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("Ilagay ang iyong key")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "Key 🔑",
    Placeholder      = "I-paste ang iyong key dito...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ Walang key na inilagay", Description="Pakilagay ang iyong key.", Time=3})
        return
    end
    Library:Notify({Title="🔑 Sinusuri", Description="Vinevalidate ang iyong key...", Time=2})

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
        local msg = "Hindi wasto ang key na iyon. Pakisuri at subukang muli."
        if err == "wrong_game" then
            msg = "Ang key na ito ay para sa ibang laro. Kumuha ng key para sa larong ito."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "May error sa network. Pakisubukan ulit."
        end
        Library:Notify({Title="❌ Di-wastong key", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 Valid ang key", Description="Wala pang script na naka-set para sa larong ito.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 Valid ang key",
        Description = (#scripts == 1) and "Nilo-load ang script..." or "Pumili ng script...",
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
    Text = "✅ Isumite ang key",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 Kumuha ng key",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="Nakopya", Description="Nakopya ang link ng key.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("Iyong HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 Kopyahin ang HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="Nakopya", Description="Nakopya ang HWID.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 Kopyahin ang naka-encrypt na HWID",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="Nakopya", Description="Nakopya ang naka-encrypt na HWID.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "Walang laman ang mensahe.", no_links = "Hindi pinapayagan ang mga link.",
    too_long = "Masyadong mahaba ang mensahe (500 karakter maximum).", rate_limited = "Naabot mo na ang limitasyong 3 mensahe. Subukang muli mamaya.",
    busy = "Abala ang server. Subukang muli.", banned = "Hindi ka pinapayagang magpadala ng feedback.",
    discord_error = "Nabigo ang pagpapadala. Subukang muli.", network = "Error sa network.",
    no_request = "Hindi makapagpadala ng request ang iyong executor.", bad_response = "Nagbalik ang server ng hindi inaasahang tugon.",
    unreachable = "Hindi maabot ng iyong executor ang server (TLS error). Sumubok ng ibang executor.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("Mga Suhestiyon / Tulong", "message-square")
FG:AddDropdown("FeedbackType", {Text = "Uri", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "Mensahe", Placeholder = "I-type ang iyong mensahe (500 karakter maximum, walang link)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 Ipadala",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("Maghintay ng %d segundo bago magpadala muli.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "Walang laman ang mensahe."); return end
        if #msg > 500 then safeSet(fbStatus, "Masyadong mahaba ang mensahe (500 karakter maximum)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "Hindi pinapayagan ang mga link."); return
        end
        safeSet(fbStatus, "Ipinapadala...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ Naipadala. Salamat!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "Naipadala ang iyong feedback. Salamat!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("Nabigong ipadala: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("Maximum 3 mensahe kada oras. Walang link o mention.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("Tulong / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 Sumali sa Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Nakopya ang Discord link. I-paste ito sa iyong browser.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ Paano ako makakakuha ng premium?\nKumuha ng key sa keys.combowick.com/verify, tapos i-paste sa Premium Key tab. Isang tap lang ang kailangan.", true)
HelpGroup:AddLabel("⏳ Bakit ako naka-cooldown?\nMay panahon ng paghihintay ang libreng bersyon sa pagitan ng mga session. Inaalis ito nang buo ng 8-oras na key.", true)
HelpGroup:AddLabel("🎮 Hindi ito gumagana sa laro ko.\nHindi available ang libreng bersyon sa bawat laro. Tingnan ang aming Discord para sa listahan ng mga suportadong laro.", true)
HelpGroup:AddLabel("🔑 Ano ang HWID ko?\nIto ang hardware ID mo. Kopyahin ito mula sa Premium Key tab kung hihilingin ng support.", true)

task.spawn(function()
    safeSet(statusLabel, "Nagpapatotoo...")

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
        safeSet(statusLabel, "Katayuan: Nabigo")
        Library:Notify({Title="COMBOWICK", Description="Nabigo ang pagsuri ng session.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 Kailangan ng key")
            safeSet(hintLabel, "Kailangan ng key ang kopyang ito. Libre lang ito sa mga opisyal naming link.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="Kailangan ng key dito. Kumuha sa tab na Premium Key.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ Naka-disable ang laro")
            safeSet(hintLabel, "Hindi available dito ang libreng bersyon. Kumuha ng key.")
            Library:Notify({Title="COMBOWICK", Description="Naka-disable ang libreng bersyon para sa larong ito. Gumamit ng key.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "Katayuan: Nabigo")
        else
            safeSet(statusLabel, "Katayuan: Napatotohanan")
            Library:Notify({Title="COMBOWICK", Description="Napatotohanan ka na.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("Natitirang oras: %s", fmt))
                    safeSet(lSession, string.format("Oras ng session: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "Nag-expire na ang session.")
                safeSet(lSession, "Oras ng session: nag-expire")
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
                safeSet(statusLabel, "Katayuan: Nabigo")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Naka-cooldown")
        safeSet(hintLabel, "Kumuha ng 8-oras na key, o hintayin matapos ang cooldown.")
        Library:Notify({Title="COMBOWICK", Description="Naka-cooldown ka. Kumuha ng key para laktawan ang paghihintay.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("Cooldown: %s", fmt))
                safeSet(lCooldown, string.format("Cooldown: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Tapos na ang cooldown.")
            safeSet(lCooldown, "Cooldown: tapos na")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="Tapos na ang cooldown. Nire-reload...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Napakaraming Request")
        safeSet(hintLabel, "Napakaraming request. Maghintay lang.")
        Library:Notify({Title="COMBOWICK", Description="Masyadong maraming request. Maghintay sandali.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("Subukan muli sa %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Nire-reload...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "Naka-pause ang Serbisyo")
        safeSet(hintLabel, "Pansamantalang offline ang COMBOWICK.")
        Library:Notify({Title="COMBOWICK", Description="Kasalukuyang naka-disable ang serbisyo. Subukang muli mamaya.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "Na-ban")
        Library:Notify({Title="COMBOWICK", Description="Na-ban ka.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 Hindi Suportado ang Laro")
        safeSet(hintLabel, "Hindi pa suportado ang larong ito. Gumagana pa rin ang Premium key kung may available na script.")
        Library:Notify({Title="COMBOWICK", Description="Hindi pa suportado ang larong ito.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 Kailangan ng key")
        safeSet(hintLabel, "Kailangan ng key ang larong ito. Ilagay sa tab na 'Premium Key'.")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "May error")
        safeSet(hintLabel, "Hindi maabot ang server. Patakbuhin muli ang script.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "May naganap na hindi kilalang error."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("Menu", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="Custom na Cursor", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("Keybind ng menu"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="Keybind ng menu"})
MenuGroup:AddButton({Text="I-unload", Func=function() pcall(function() Library:Unload() end) end})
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