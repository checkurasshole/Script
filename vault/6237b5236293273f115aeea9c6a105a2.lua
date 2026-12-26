if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "\217\138\216\185\217\133\217\132 \216\168\216\167\217\132\217\129\216\185\217\132 \217\129\217\138 \217\135\216\176\216\167 \216\167\217\132\216\179\217\138\216\177\217\129\216\177. \217\132\216\167\216\179\216\170\216\174\216\175\216\167\217\133 \217\133\217\129\216\170\216\167\216\173\216\140 \216\167\216\182\216\186\216\183 \216\178\216\177 \217\135\217\132 \217\132\216\175\217\138\217\131 \217\133\217\129\216\170\216\167\216\173\216\159", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="تعذّر التشغيل على المُنفّذ الخاص بك. يرجى التبديل إلى مُنفّذ مدعوم (يُنصح بـ Wave) ثم شغّله مرة أخرى.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="تعذّر تشغيل COMBOWICK على المُنفّذ الخاص بك.\n\nالمُنفّذ غير مدعوم. يرجى التبديل إلى مُنفّذ مدعوم (يُنصح بـ Wave) ثم شغّل السكربت مرة أخرى."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "ar" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB + the M.KEY_* strings
-- below in their language. English keeps these values; the module has matching fallbacks.
M.EXPIRED_TITLE = "انتهت الجلسة المجانية"
M.EXPIRED_SUB   = "احصل على مفتاح من keys.combowick.com\nللمتابعة بدون انتظار."
M.KEY_PROMPT         = "🔑 لديك مفتاح؟"
M.KEY_BOX_TITLE      = "أدخل مفتاحك"
M.KEY_BOX_PLACEHOLDER = "الصق مفتاحك هنا…"
M.KEY_BOX_SUBMIT     = "فتح"
M.KEY_BOX_CHECKING   = "جارٍ التحقق…"
M.KEY_BOX_INVALID    = "هذا المفتاح غير صالح. تحقّق منه وحاول مرة أخرى."
M.KEY_BOX_WRONGGAME  = "هذا المفتاح خاص بلعبة أخرى."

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
    Title = "COMBOWICK", Footer = "النسخة المجانية", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("الرئيسية",        "user")
Tabs.Key     = Window:AddTab("مفتاح بريميوم", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("الاقتراحات", "message-square")
Tabs.UI      = Window:AddTab("إعدادات الواجهة", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ تلاعب", Description="تم اكتشاف دوال معدّلة في المُنفّذ الخاص بك.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("جلسة مجانية", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("وقت الجلسة: %s", M.formatTime(preRemaining)) or "وقت الجلسة: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("فترة الانتظار: %s", M.formatTime(preRemaining)) or "فترة الانتظار: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 هذه اللعبة غير مدعومة بعد.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ النسخة المجانية غير متاحة في هذه اللعبة.", true)
else
    InfoGroup:AddLabel("النسخة المجانية غير متاحة في كل الألعاب.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("رقِّ إلى مفتاح لمدة 8 ساعات لإزالة فترة الانتظار.", true)
InfoGroup:AddButton({
    Text = "نسخ رابط المفتاح", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="تم نسخ الرابط. الصقه في متصفحك.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("الحالة", "shield")
local statusLabel = StatusGroup:AddLabel("جارٍ التحقق...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("أدخل مفتاحك")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "المفتاح 🔑",
    Placeholder      = "الصق مفتاحك هنا...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ لم يتم إدخال مفتاح", Description="يرجى إدخال مفتاحك.", Time=3})
        return
    end
    Library:Notify({Title="🔑 جارٍ التحقق", Description="جارٍ التحقق من مفتاحك...", Time=2})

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
        local msg = "هذا المفتاح غير صالح. يرجى التحقق منه والمحاولة مرة أخرى."
        if err == "wrong_game" then
            msg = "هذا المفتاح خاص بلعبة أخرى. احصل على مفتاح لهذه اللعبة."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "خطأ في الشبكة. يرجى المحاولة مرة أخرى."
        end
        Library:Notify({Title="❌ مفتاح غير صالح", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 المفتاح صالح", Description="لا توجد سكربتات لهذه اللعبة بعد.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 المفتاح صالح",
        Description = (#scripts == 1) and "جارٍ تحميل السكربت..." or "اختر سكربتًا...",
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
    Text = "✅ إرسال المفتاح",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 احصل على مفتاح",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="تم النسخ", Description="تم نسخ رابط المفتاح.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("معرّف جهازك (HWID)")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 نسخ HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="تم النسخ", Description="تم نسخ HWID.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 نسخ HWID المشفّر",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="تم النسخ", Description="تم نسخ HWID المشفّر.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "الرسالة فارغة.", no_links = "الروابط غير مسموح بها.",
    too_long = "الرسالة طويلة جدًا (500 حرف كحد أقصى).", rate_limited = "لقد وصلت إلى الحد الأقصى وهو 3 رسائل. يرجى المحاولة لاحقًا.",
    busy = "الخادم مشغول. يرجى المحاولة مرة أخرى.", banned = "غير مسموح لك بإرسال الملاحظات.",
    discord_error = "فشل الإرسال. يرجى المحاولة مرة أخرى.", network = "خطأ في الشبكة.",
    no_request = "المُنفّذ الخاص بك لا يستطيع إرسال الطلبات.", bad_response = "أعاد الخادم استجابة غير متوقعة.",
    unreachable = "لا يستطيع المُنفّذ الوصول إلى الخادم (خطأ TLS). يرجى تجربة مُنفّذ آخر.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("الاقتراحات / المساعدة", "message-square")
FG:AddDropdown("FeedbackType", {Text = "النوع", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "الرسالة", Placeholder = "اكتب رسالتك (500 حرف كحد أقصى، بدون روابط)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 إرسال",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("يرجى الانتظار %d ثانية قبل الإرسال مرة أخرى.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "الرسالة فارغة."); return end
        if #msg > 500 then safeSet(fbStatus, "الرسالة طويلة جدًا (500 حرف كحد أقصى)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "الروابط غير مسموح بها."); return
        end
        safeSet(fbStatus, "جارٍ الإرسال...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ تم الإرسال. شكرًا لك!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "تم إرسال ملاحظاتك. شكرًا لك!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("فشل الإرسال: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("3 رسائل كحد أقصى في الساعة. بدون روابط أو إشارات.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("المساعدة / الأسئلة الشائعة", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 انضم إلى ديسكورد",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "تم نسخ رابط ديسكورد. الصقه في متصفحك.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ كيف أحصل على بريميوم؟\nاحصل على مفتاح من keys.combowick.com/verify، ثم الصقه في تبويب مفتاح بريميوم. نقرة واحدة تكفي.", true)
HelpGroup:AddLabel("⏳ لماذا أنا في فترة انتظار؟\nللنسخة المجانية فترة انتظار بين الجلسات. مفتاح الـ 8 ساعات يزيلها تمامًا.", true)
HelpGroup:AddLabel("🎮 لا يعمل في لعبتي.\nالنسخة المجانية غير متاحة في كل الألعاب. راجع ديسكورد الخاص بنا لمعرفة قائمة الألعاب المدعومة.", true)
HelpGroup:AddLabel("🔑 ما هو HWID الخاص بي؟\nإنه معرّف جهازك. انسخه من تبويب مفتاح بريميوم إذا طلبه الدعم.", true)

task.spawn(function()
    safeSet(statusLabel, "جارٍ المصادقة...")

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
        safeSet(statusLabel, "الحالة: فشل")
        Library:Notify({Title="COMBOWICK", Description="فشل التحقق من الجلسة.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 مطلوب مفتاح")
            safeSet(hintLabel, "هذه النسخة تحتاج إلى مفتاح. الوصول المجاني متاح فقط عبر روابطنا الرسمية.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="مطلوب مفتاح هنا. احصل على واحد من تبويب مفتاح بريميوم.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ اللعبة معطّلة")
            safeSet(hintLabel, "النسخة المجانية غير متاحة هنا. احصل على مفتاح.")
            Library:Notify({Title="COMBOWICK", Description="النسخة المجانية معطّلة لهذه اللعبة. يرجى استخدام مفتاح.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "الحالة: فشل")
        else
            safeSet(statusLabel, "الحالة: تمت المصادقة")
            Library:Notify({Title="COMBOWICK", Description="تمت مصادقتك.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("الوقت المتبقي: %s", fmt))
                    safeSet(lSession, string.format("وقت الجلسة: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "انتهت الجلسة.")
                safeSet(lSession, "وقت الجلسة: منتهٍ")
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
                safeSet(statusLabel, "الحالة: فشل")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "في فترة انتظار")
        safeSet(hintLabel, "احصل على مفتاح لمدة 8 ساعات، أو انتظر حتى تنتهي فترة الانتظار.")
        Library:Notify({Title="COMBOWICK", Description="أنت في فترة انتظار. احصل على مفتاح لتخطي الانتظار.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("فترة الانتظار: %s", fmt))
                safeSet(lCooldown, string.format("فترة الانتظار: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "انتهت فترة الانتظار.")
            safeSet(lCooldown, "فترة الانتظار: انتهت")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="انتهت فترة الانتظار. جارٍ إعادة التحميل...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "طلبات كثيرة جدًا")
        safeSet(hintLabel, "طلبات كثيرة جدًا. يرجى الانتظار.")
        Library:Notify({Title="COMBOWICK", Description="طلبات كثيرة جدًا. يرجى الانتظار لحظة.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("إعادة المحاولة خلال %s", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "جارٍ إعادة التحميل...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "الخدمة متوقفة مؤقتًا")
        safeSet(hintLabel, "COMBOWICK غير متاح مؤقتًا.")
        Library:Notify({Title="COMBOWICK", Description="الخدمة معطّلة حاليًا. يرجى المحاولة لاحقًا.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "محظور")
        Library:Notify({Title="COMBOWICK", Description="أنت محظور.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 اللعبة غير مدعومة")
        safeSet(hintLabel, "هذه اللعبة غير مدعومة بعد. مفاتيح بريميوم تعمل إذا كان هناك سكربت متاح.")
        Library:Notify({Title="COMBOWICK", Description="هذه اللعبة غير مدعومة بعد.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 مطلوب مفتاح")
        safeSet(hintLabel, "هذه اللعبة تحتاج إلى مفتاح — أدخله في تبويب 'مفتاح بريميوم'.")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "خطأ")
        safeSet(hintLabel, "تعذّر الوصول إلى الخادم. يرجى تشغيل السكربت مرة أخرى.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "حدث خطأ غير معروف."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("القائمة", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="مؤشر مخصص", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("مفتاح القائمة"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="مفتاح القائمة"})
MenuGroup:AddButton({Text="إلغاء التحميل", Func=function() pcall(function() Library:Unload() end) end})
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