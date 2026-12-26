if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "Sudah berjalan di server ini. Untuk pakai key, ketuk tombol Punya key?.", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="Tidak bisa dimuat di eksekutor Anda. Ganti ke eksekutor yang didukung (disarankan Wave) lalu jalankan lagi.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nTidak bisa dimuat di eksekutor Anda. Ganti ke eksekutor yang didukung (disarankan Wave) lalu jalankan lagi."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "id" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "Sesi gratis berakhir"
M.EXPIRED_SUB   = "Dapatkan kunci di keys.combowick.com\nuntuk lanjut tanpa masa tunggu."

M.KEY_PROMPT         = "🔑 Punya kunci?"
M.KEY_BOX_TITLE      = "Masukkan kunci"
M.KEY_BOX_PLACEHOLDER = "Tempel kunci Anda di sini…"
M.KEY_BOX_SUBMIT     = "Buka Kunci"
M.KEY_BOX_CHECKING   = "Memeriksa…"
M.KEY_BOX_INVALID    = "Kunci itu tidak valid. Periksa dan coba lagi."
M.KEY_BOX_WRONGGAME  = "Kunci ini untuk game lain."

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
    Title = "COMBOWICK", Footer = "Versi gratis", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("Utama",        "user")
Tabs.Key     = Window:AddTab("Kunci Premium", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("Saran", "message-square")
Tabs.UI      = Window:AddTab("Pengaturan", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ Modifikasi terdeteksi", Description="Fungsi yang diubah terdeteksi di eksekutor Anda.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("Sesi Gratis", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("Waktu sesi: %s", M.formatTime(preRemaining)) or "Waktu sesi: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("Masa tunggu: %s", M.formatTime(preRemaining)) or "Masa tunggu: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 Game ini belum didukung.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ Versi gratis tidak tersedia di game ini.", true)
else
    InfoGroup:AddLabel("Versi gratis tidak tersedia di setiap game.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("Tingkatkan ke kunci 8 jam untuk menghapus masa tunggu.", true)
InfoGroup:AddButton({
    Text = "Salin tautan kunci", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="Tautan disalin. Tempel ke browser Anda.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("Status", "shield")
local statusLabel = StatusGroup:AddLabel("Memeriksa...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("Masukkan kunci Anda")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "Kunci 🔑",
    Placeholder      = "Tempel kunci Anda di sini...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ Kunci belum dimasukkan", Description="Silakan masukkan kunci Anda.", Time=3})
        return
    end
    Library:Notify({Title="🔑 Memeriksa", Description="Memvalidasi kunci Anda...", Time=2})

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
        local msg = "Kunci itu tidak valid. Periksa dan coba lagi."
        if err == "wrong_game" then
            msg = "Kunci ini untuk game lain. Dapatkan kunci untuk game ini."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "Kesalahan jaringan. Silakan coba lagi."
        end
        Library:Notify({Title="❌ Kunci tidak valid", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 Kunci valid", Description="Belum ada skrip yang diatur untuk game ini.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 Kunci valid",
        Description = (#scripts == 1) and "Memuat skrip..." or "Pilih skrip...",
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
    Text = "✅ Kirim kunci",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 Dapatkan kunci",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="Disalin", Description="Tautan kunci disalin.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("HWID Anda")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 Salin HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="Disalin", Description="HWID disalin.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 Salin HWID terenkripsi",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="Disalin", Description="HWID terenkripsi disalin.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "Pesan kosong.", no_links = "Tautan tidak diperbolehkan.",
    too_long = "Pesan terlalu panjang (maksimal 500 karakter).", rate_limited = "Anda telah mencapai batas 3 pesan. Coba lagi nanti.",
    busy = "Server sedang sibuk. Coba lagi.", banned = "Anda tidak diizinkan mengirim masukan.",
    discord_error = "Pengiriman gagal. Coba lagi.", network = "Kesalahan jaringan.",
    no_request = "Eksekutor Anda tidak dapat mengirim permintaan.", bad_response = "Server mengembalikan respons tak terduga.",
    unreachable = "Eksekutor Anda tidak dapat menjangkau server (kesalahan TLS). Coba eksekutor lain.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("Saran / Bantuan", "message-square")
FG:AddDropdown("FeedbackType", {Text = "Jenis", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "Pesan", Placeholder = "Ketik pesan Anda (maksimal 500 karakter, tanpa tautan)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 Kirim",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("Harap tunggu %d detik sebelum mengirim lagi.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "Pesan kosong."); return end
        if #msg > 500 then safeSet(fbStatus, "Pesan terlalu panjang (maksimal 500 karakter)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "Tautan tidak diperbolehkan."); return
        end
        safeSet(fbStatus, "Mengirim...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ Terkirim. Terima kasih!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "Masukan Anda telah dikirim. Terima kasih!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("Gagal mengirim: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("Maksimal 3 pesan per jam. Tanpa tautan atau sebutan.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("Bantuan / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 Gabung Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Tautan Discord disalin. Tempel ke browser Anda.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ Bagaimana cara mendapatkan premium?\nDapatkan kunci di keys.combowick.com/verify, lalu tempel ke tab Kunci Premium. Cukup satu ketukan.", true)
HelpGroup:AddLabel("⏳ Mengapa saya dalam masa tunggu?\nVersi gratis memiliki masa tunggu antar sesi. Kunci 8 jam menghapusnya sepenuhnya.", true)
HelpGroup:AddLabel("🎮 Tidak berfungsi di game saya.\nVersi gratis tidak tersedia di setiap game. Cek Discord kami untuk daftar game yang didukung.", true)
HelpGroup:AddLabel("🔑 Apa itu HWID saya?\nItu adalah ID perangkat keras Anda. Salin dari tab Kunci Premium jika dukungan memintanya.", true)

task.spawn(function()
    safeSet(statusLabel, "Mengautentikasi...")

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
        safeSet(statusLabel, "Status: Gagal")
        Library:Notify({Title="COMBOWICK", Description="Pemeriksaan sesi gagal.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 Perlu kunci")
            safeSet(hintLabel, "Salinan ini perlu kunci. Akses gratis hanya lewat tautan resmi kami.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="Di sini perlu kunci. Ambil di tab Kunci Premium.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ Game dinonaktifkan")
            safeSet(hintLabel, "Versi gratis tidak tersedia di sini. Dapatkan kunci.")
            Library:Notify({Title="COMBOWICK", Description="Versi gratis dinonaktifkan untuk game ini. Gunakan kunci.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "Status: Gagal")
        else
            safeSet(statusLabel, "Status: Terautentikasi")
            Library:Notify({Title="COMBOWICK", Description="Anda terautentikasi.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("Sisa waktu: %s", fmt))
                    safeSet(lSession, string.format("Waktu sesi: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "Sesi telah berakhir.")
                safeSet(lSession, "Waktu sesi: kedaluwarsa")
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
                safeSet(statusLabel, "Status: Gagal")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Dalam Masa Tunggu")
        safeSet(hintLabel, "Dapatkan kunci 8 jam, atau tunggu masa tunggu selesai.")
        Library:Notify({Title="COMBOWICK", Description="Anda dalam masa tunggu. Dapatkan kunci untuk melewati tunggu.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("Masa tunggu: %s", fmt))
                safeSet(lCooldown, string.format("Masa tunggu: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Masa tunggu telah selesai.")
            safeSet(lCooldown, "Masa tunggu: selesai")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="Masa tunggu telah selesai. Memuat ulang...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "Terlalu Banyak Permintaan")
        safeSet(hintLabel, "Terlalu banyak permintaan. Harap tunggu.")
        Library:Notify({Title="COMBOWICK", Description="Terlalu banyak permintaan. Tunggu sebentar.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("Coba lagi dalam %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "Memuat ulang...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "Layanan Dijeda")
        safeSet(hintLabel, "COMBOWICK sedang offline sementara.")
        Library:Notify({Title="COMBOWICK", Description="Layanan saat ini dinonaktifkan. Coba lagi nanti.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "Diblokir")
        Library:Notify({Title="COMBOWICK", Description="Anda diblokir.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 Game Tidak Didukung")
        safeSet(hintLabel, "Game ini belum didukung. Kunci Premium tetap berfungsi jika ada skrip.")
        Library:Notify({Title="COMBOWICK", Description="Game ini belum didukung.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 Perlu kunci")
        safeSet(hintLabel, "Game ini perlu kunci. Masukkan di tab 'Kunci Premium'.")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "Kesalahan")
        safeSet(hintLabel, "Tidak dapat menjangkau server. Jalankan skrip lagi.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "Terjadi kesalahan yang tidak diketahui."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("Menu", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="Kursor Kustom", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("Pintasan menu"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="Pintasan menu"})
MenuGroup:AddButton({Text="Bongkar", Func=function() pcall(function() Library:Unload() end) end})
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