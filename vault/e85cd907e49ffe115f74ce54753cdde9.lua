if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "\224\184\129\224\184\179\224\184\165\224\184\177\224\184\135\224\184\151\224\184\179\224\184\135\224\184\178\224\184\153\224\184\173\224\184\162\224\184\185\224\185\136\224\185\131\224\184\153\224\185\128\224\184\139\224\184\180\224\184\163\224\185\140\224\184\159\224\185\128\224\184\167\224\184\173\224\184\163\224\185\140\224\184\153\224\184\181\224\185\137\224\185\129\224\184\165\224\185\137\224\184\167 \224\184\150\224\185\137\224\184\178\224\184\136\224\184\176\224\185\131\224\184\138\224\185\137\224\184\132\224\184\181\224\184\162\224\185\140 \224\185\131\224\184\171\224\185\137\224\185\129\224\184\149\224\184\176\224\184\155\224\184\184\224\185\136\224\184\161 \224\184\161\224\184\181\224\184\132\224\184\181\224\184\162\224\185\140\224\185\132\224\184\171\224\184\161?", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="โหลดบนตัวรันของคุณไม่ได้ โปรดเปลี่ยนไปใช้ตัวรันที่รองรับ (แนะนำ Wave) แล้วรันอีกครั้ง", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\nโหลดบนตัวรันของคุณไม่ได้ โปรดเปลี่ยนไปใช้ตัวรันที่รองรับ (แนะนำ Wave) แล้วรันอีกครั้ง"
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "th" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "เซสชันฟรีสิ้นสุดแล้ว"
M.EXPIRED_SUB   = "รับคีย์ได้ที่ keys.combowick.com\nเพื่อใช้งานต่อโดยไม่ต้องรอ"

M.KEY_PROMPT         = "🔑 มีคีย์ไหม?"
M.KEY_BOX_TITLE      = "ใส่คีย์ของคุณ"
M.KEY_BOX_PLACEHOLDER = "วางคีย์ของคุณที่นี่…"
M.KEY_BOX_SUBMIT     = "ปลดล็อก"
M.KEY_BOX_CHECKING   = "กำลังตรวจสอบ…"
M.KEY_BOX_INVALID    = "คีย์นี้ไม่ถูกต้อง กรุณาตรวจสอบแล้วลองใหม่"
M.KEY_BOX_WRONGGAME  = "คีย์นี้ใช้สำหรับเกมอื่น"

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
    Title = "COMBOWICK", Footer = "เวอร์ชันฟรี", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("หลัก",        "user")
Tabs.Key     = Window:AddTab("คีย์พรีเมียม", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("ข้อเสนอแนะ", "message-square")
Tabs.UI      = Window:AddTab("การตั้งค่า", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ ตรวจพบการดัดแปลง", Description="ตรวจพบฟังก์ชันที่ถูกแก้ไขในตัวรันของคุณ", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("เซสชันฟรี", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("เวลาเซสชัน: %s", M.formatTime(preRemaining)) or "เวลาเซสชัน: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("เวลารอ: %s", M.formatTime(preRemaining)) or "เวลารอ: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 ยังไม่รองรับเกมนี้", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ เวอร์ชันฟรีไม่พร้อมใช้งานในเกมนี้", true)
else
    InfoGroup:AddLabel("เวอร์ชันฟรีไม่พร้อมใช้งานในทุกเกม", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("อัปเกรดเป็นคีย์ 8 ชั่วโมงเพื่อลบเวลารอ", true)
InfoGroup:AddButton({
    Text = "คัดลอกลิงก์คีย์", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="คัดลอกลิงก์แล้ว วางลงในเบราว์เซอร์ของคุณ", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("สถานะ", "shield")
local statusLabel = StatusGroup:AddLabel("กำลังตรวจสอบ...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("ใส่คีย์ของคุณ")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "คีย์ 🔑",
    Placeholder      = "วางคีย์ของคุณที่นี่...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ ยังไม่ได้ใส่คีย์", Description="กรุณาใส่คีย์ของคุณ", Time=3})
        return
    end
    Library:Notify({Title="🔑 กำลังตรวจสอบ", Description="กำลังตรวจสอบคีย์ของคุณ...", Time=2})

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
        local msg = "คีย์นี้ไม่ถูกต้อง กรุณาตรวจสอบแล้วลองใหม่"
        if err == "wrong_game" then
            msg = "คีย์นี้ใช้สำหรับเกมอื่น รับคีย์สำหรับเกมนี้"
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "เกิดข้อผิดพลาดของเครือข่าย โปรดลองอีกครั้ง"
        end
        Library:Notify({Title="❌ คีย์ไม่ถูกต้อง", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 คีย์ถูกต้อง", Description="ยังไม่มีการตั้งค่าสคริปต์สำหรับเกมนี้", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 คีย์ถูกต้อง",
        Description = (#scripts == 1) and "กำลังโหลดสคริปต์..." or "เลือกสคริปต์...",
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
    Text = "✅ ส่งคีย์",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 รับคีย์",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="คัดลอกแล้ว", Description="คัดลอกลิงก์คีย์แล้ว", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("HWID ของคุณ")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 คัดลอก HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="คัดลอกแล้ว", Description="คัดลอก HWID แล้ว", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 คัดลอก HWID ที่เข้ารหัส",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="คัดลอกแล้ว", Description="คัดลอก HWID ที่เข้ารหัสแล้ว", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "ข้อความว่างเปล่า", no_links = "ไม่อนุญาตให้ใส่ลิงก์",
    too_long = "ข้อความยาวเกินไป (สูงสุด 500 ตัวอักษร)", rate_limited = "คุณส่งครบ 3 ข้อความแล้ว กรุณาลองใหม่ภายหลัง",
    busy = "เซิร์ฟเวอร์ไม่ว่าง กรุณาลองใหม่", banned = "คุณไม่ได้รับอนุญาตให้ส่งความคิดเห็น",
    discord_error = "ส่งไม่สำเร็จ กรุณาลองใหม่", network = "ข้อผิดพลาดเครือข่าย",
    no_request = "ตัวรันของคุณไม่สามารถส่งคำขอได้", bad_response = "เซิร์ฟเวอร์ส่งการตอบกลับที่ไม่คาดคิด",
    unreachable = "ตัวรันของคุณเชื่อมต่อเซิร์ฟเวอร์ไม่ได้ (ข้อผิดพลาด TLS) กรุณาลองใช้ตัวรันอื่น",
}
local FG = Tabs.Suggest:AddLeftGroupbox("ข้อเสนอแนะ / ช่วยเหลือ", "message-square")
FG:AddDropdown("FeedbackType", {Text = "ประเภท", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "ข้อความ", Placeholder = "พิมพ์ข้อความของคุณ (สูงสุด 500 ตัวอักษร ห้ามใส่ลิงก์)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 ส่ง",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("กรุณารอ %d วินาทีก่อนส่งอีกครั้ง", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "ข้อความว่างเปล่า"); return end
        if #msg > 500 then safeSet(fbStatus, "ข้อความยาวเกินไป (สูงสุด 500 ตัวอักษร)"); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "ไม่อนุญาตให้ใส่ลิงก์"); return
        end
        safeSet(fbStatus, "กำลังส่ง...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ ส่งแล้ว ขอบคุณ!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "ส่งความคิดเห็นของคุณแล้ว ขอบคุณ!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("ส่งไม่สำเร็จ: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("สูงสุด 3 ข้อความต่อชั่วโมง ห้ามใส่ลิงก์หรือการกล่าวถึง", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("ช่วยเหลือ / คำถามที่พบบ่อย", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 เข้าร่วม Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "คัดลอกลิงก์ Discord แล้ว วางลงในเบราว์เซอร์ของคุณ", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ จะรับพรีเมียมได้อย่างไร?\nรับคีย์ที่ keys.combowick.com/verify แล้ววางในแท็บคีย์พรีเมียม แตะครั้งเดียวก็พอ", true)
HelpGroup:AddLabel("⏳ ทำไมฉันถึงต้องรอ?\nเวอร์ชันฟรีมีช่วงรอระหว่างเซสชัน คีย์ 8 ชั่วโมงจะลบออกทั้งหมด", true)
HelpGroup:AddLabel("🎮 ใช้ไม่ได้ในเกมของฉัน\nเวอร์ชันฟรีไม่พร้อมใช้งานในทุกเกม ดูรายชื่อเกมที่รองรับได้ใน Discord ของเรา", true)
HelpGroup:AddLabel("🔑 HWID ของฉันคืออะไร?\nคือรหัสฮาร์ดแวร์ของคุณ คัดลอกจากแท็บคีย์พรีเมียมหากทีมสนับสนุนขอ", true)

task.spawn(function()
    safeSet(statusLabel, "กำลังยืนยันตัวตน...")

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
        safeSet(statusLabel, "สถานะ: ล้มเหลว")
        Library:Notify({Title="COMBOWICK", Description="การตรวจสอบเซสชันล้มเหลว", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 ต้องใช้คีย์")
            safeSet(hintLabel, "สำเนานี้ต้องใช้คีย์ ใช้งานฟรีได้ผ่านลิงก์ทางการของเราเท่านั้น")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="ที่นี่ต้องใช้คีย์ รับคีย์ได้ในแท็บ คีย์พรีเมียม", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ เกมถูกปิดใช้งาน")
            safeSet(hintLabel, "เวอร์ชันฟรีไม่พร้อมใช้งานที่นี่ รับคีย์")
            Library:Notify({Title="COMBOWICK", Description="เวอร์ชันฟรีถูกปิดใช้งานสำหรับเกมนี้ กรุณาใช้คีย์", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "สถานะ: ล้มเหลว")
        else
            safeSet(statusLabel, "สถานะ: ยืนยันแล้ว")
            Library:Notify({Title="COMBOWICK", Description="คุณได้รับการยืนยันแล้ว", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("เวลาที่เหลือ: %s", fmt))
                    safeSet(lSession, string.format("เวลาเซสชัน: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "เซสชันหมดอายุแล้ว")
                safeSet(lSession, "เวลาเซสชัน: หมดอายุ")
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
                safeSet(statusLabel, "สถานะ: ล้มเหลว")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "กำลังรอ")
        safeSet(hintLabel, "รับคีย์ 8 ชั่วโมง หรือรอจนกว่าเวลารอจะสิ้นสุด")
        Library:Notify({Title="COMBOWICK", Description="คุณกำลังรออยู่ รับคีย์เพื่อข้ามการรอ", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("เวลารอ: %s", fmt))
                safeSet(lCooldown, string.format("เวลารอ: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "เวลารอสิ้นสุดแล้ว")
            safeSet(lCooldown, "เวลารอ: เสร็จสิ้น")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="เวลารอสิ้นสุดแล้ว กำลังโหลดใหม่...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "คำขอมากเกินไป")
        safeSet(hintLabel, "คำขอมากเกินไป กรุณารอสักครู่")
        Library:Notify({Title="COMBOWICK", Description="คำขอมากเกินไป โปรดรอสักครู่", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("ลองใหม่ใน %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "กำลังโหลดใหม่...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "บริการถูกหยุดชั่วคราว")
        safeSet(hintLabel, "COMBOWICK ออฟไลน์ชั่วคราว")
        Library:Notify({Title="COMBOWICK", Description="ขณะนี้บริการถูกปิดใช้งาน กรุณาลองใหม่ภายหลัง", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "ถูกแบน")
        Library:Notify({Title="COMBOWICK", Description="คุณถูกแบน", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 ไม่รองรับเกม")
        safeSet(hintLabel, "ยังไม่รองรับเกมนี้ คีย์พรีเมียมยังใช้ได้หากมีสคริปต์")
        Library:Notify({Title="COMBOWICK", Description="ยังไม่รองรับเกมนี้", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 ต้องใช้คีย์")
        safeSet(hintLabel, "เกมนี้ต้องใช้คีย์ ใส่คีย์ในแท็บ 'คีย์พรีเมียม'")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "ข้อผิดพลาด")
        safeSet(hintLabel, "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณารันสคริปต์อีกครั้ง")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "เกิดข้อผิดพลาดที่ไม่ทราบสาเหตุ"), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("เมนู", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="เคอร์เซอร์กำหนดเอง", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("ปุ่มลัดเมนู"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="ปุ่มลัดเมนู"})
MenuGroup:AddButton({Text="ยกเลิกการโหลด", Func=function() pcall(function() Library:Unload() end) end})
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