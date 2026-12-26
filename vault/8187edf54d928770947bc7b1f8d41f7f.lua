if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "\236\157\180 \236\132\156\235\178\132\236\151\144\236\132\156 \236\157\180\235\175\184 \236\139\164\237\150\137 \236\164\145\236\157\180\236\151\144\236\154\148. \237\130\164\235\165\188 \236\147\176\235\160\164\235\169\180 '\237\130\164\234\176\128 \236\158\136\235\130\152\236\154\148?' \235\178\132\237\138\188\236\157\132 \235\136\132\235\165\180\236\132\184\236\154\148.", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="이 실행기에서 불러오지 못했습니다. 지원되는 실행기(Wave 추천)로 바꾼 뒤 다시 실행하세요.", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\n이 실행기에서 불러오지 못했습니다. 지원되는 실행기(Wave 추천)로 바꾼 뒤 다시 실행하세요."
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "ko" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "무료 세션 종료됨"
M.EXPIRED_SUB   = "keys.combowick.com에서 키를 받아\n대기 시간 없이 계속하세요."

M.KEY_PROMPT         = "🔑 키가 있나요?"
M.KEY_BOX_TITLE      = "키 입력"
M.KEY_BOX_PLACEHOLDER = "여기에 키를 붙여넣으세요…"
M.KEY_BOX_SUBMIT     = "잠금 해제"
M.KEY_BOX_CHECKING   = "확인 중…"
M.KEY_BOX_INVALID    = "유효하지 않은 키입니다. 확인 후 다시 시도하세요."
M.KEY_BOX_WRONGGAME  = "이 키는 다른 게임용입니다."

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
    Title = "COMBOWICK", Footer = "무료 버전", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("메인",        "user")
Tabs.Key     = Window:AddTab("프리미엄 키", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("제안", "message-square")
Tabs.UI      = Window:AddTab("설정", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ 변조 감지", Description="실행기에서 수정된 함수가 감지되었습니다.", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("무료 세션", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("세션 시간: %s", M.formatTime(preRemaining)) or "세션 시간: —", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("대기 시간: %s", M.formatTime(preRemaining)) or "대기 시간: —", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 이 게임은 아직 지원되지 않습니다.", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ 이 게임에서는 무료 버전을 사용할 수 없습니다.", true)
else
    InfoGroup:AddLabel("무료 버전은 모든 게임에서 제공되지 않습니다.", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("8시간 키로 업그레이드하여 대기 시간을 제거하세요.", true)
InfoGroup:AddButton({
    Text = "키 링크 복사", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="링크가 복사되었습니다. 브라우저에 붙여넣으세요.", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("상태", "shield")
local statusLabel = StatusGroup:AddLabel("확인 중...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("키 입력")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "키 🔑",
    Placeholder      = "여기에 키를 붙여넣으세요...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ 키를 입력하지 않았습니다", Description="키를 입력해 주세요.", Time=3})
        return
    end
    Library:Notify({Title="🔑 확인 중", Description="키 확인 중...", Time=2})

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
        local msg = "유효하지 않은 키입니다. 확인 후 다시 시도하세요."
        if err == "wrong_game" then
            msg = "이 키는 다른 게임용입니다. 이 게임에 맞는 키를 받으세요."
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "네트워크 오류입니다. 다시 시도해 주세요."
        end
        Library:Notify({Title="❌ 잘못된 키", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 키 유효", Description="이 게임에 설정된 스크립트가 아직 없습니다.", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 키 유효",
        Description = (#scripts == 1) and "스크립트 로딩 중..." or "스크립트를 선택하세요...",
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
    Text = "✅ 키 제출",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 키 받기",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="복사됨", Description="키 링크가 복사되었습니다.", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("내 HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 HWID 복사",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="복사됨", Description="HWID가 복사되었습니다.", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 암호화된 HWID 복사",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="복사됨", Description="암호화된 HWID가 복사되었습니다.", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "메시지가 비어 있습니다.", no_links = "링크는 허용되지 않습니다.",
    too_long = "메시지가 너무 깁니다 (최대 500자).", rate_limited = "메시지 3개 한도에 도달했습니다. 나중에 다시 시도하세요.",
    busy = "서버가 사용 중입니다. 다시 시도하세요.", banned = "피드백을 보낼 수 없습니다.",
    discord_error = "전송 실패. 다시 시도하세요.", network = "네트워크 오류.",
    no_request = "실행기가 요청을 보낼 수 없습니다.", bad_response = "서버가 예기치 않은 응답을 반환했습니다.",
    unreachable = "실행기가 서버에 연결할 수 없습니다 (TLS 오류). 다른 실행기를 사용해 보세요.",
}
local FG = Tabs.Suggest:AddLeftGroupbox("제안 / 도움말", "message-square")
FG:AddDropdown("FeedbackType", {Text = "유형", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "메시지", Placeholder = "메시지를 입력하세요 (최대 500자, 링크 불가)"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 보내기",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("%d초 후에 다시 보낼 수 있습니다.", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "메시지가 비어 있습니다."); return end
        if #msg > 500 then safeSet(fbStatus, "메시지가 너무 깁니다 (최대 500자)."); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "링크는 허용되지 않습니다."); return
        end
        safeSet(fbStatus, "전송 중...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ 전송됨. 감사합니다!")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "피드백이 전송되었습니다. 감사합니다!", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("전송 실패: " .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("시간당 최대 3개 메시지. 링크나 멘션 불가.", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("도움말 / FAQ", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 디스코드 참여",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "디스코드 링크가 복사되었습니다. 브라우저에 붙여넣으세요.", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ 프리미엄은 어떻게 받나요?\nkeys.combowick.com/verify에서 키를 받아 프리미엄 키 탭에 붙여넣으세요. 한 번만 누르면 됩니다.", true)
HelpGroup:AddLabel("⏳ 왜 대기 시간이 있나요?\n무료 버전은 세션 사이에 대기 시간이 있습니다. 8시간 키는 이를 완전히 제거합니다.", true)
HelpGroup:AddLabel("🎮 내 게임에서 작동하지 않아요.\n무료 버전은 모든 게임에서 제공되지 않습니다. 지원 게임 목록은 디스코드를 확인하세요.", true)
HelpGroup:AddLabel("🔑 내 HWID는 무엇인가요?\n하드웨어 ID입니다. 지원팀이 요청하면 프리미엄 키 탭에서 복사하세요.", true)

task.spawn(function()
    safeSet(statusLabel, "인증 중...")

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
        safeSet(statusLabel, "상태: 실패")
        Library:Notify({Title="COMBOWICK", Description="세션 확인에 실패했습니다.", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 키 필요")
            safeSet(hintLabel, "이 사본은 키가 필요합니다. 무료 이용은 공식 링크로만 가능합니다.")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="여기서는 키가 필요합니다. 프리미엄 키 탭에서 받으세요.", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ 게임 비활성화됨")
            safeSet(hintLabel, "여기서는 무료 버전을 사용할 수 없습니다. 키를 받으세요.")
            Library:Notify({Title="COMBOWICK", Description="이 게임에서는 무료 버전이 비활성화되어 있습니다. 키를 사용하세요.", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "상태: 실패")
        else
            safeSet(statusLabel, "상태: 인증됨")
            Library:Notify({Title="COMBOWICK", Description="인증되었습니다.", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("남은 시간: %s", fmt))
                    safeSet(lSession, string.format("세션 시간: %s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "세션이 만료되었습니다.")
                safeSet(lSession, "세션 시간: 만료됨")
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
                safeSet(statusLabel, "상태: 실패")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "대기 중")
        safeSet(hintLabel, "8시간 키를 받거나 대기 시간이 끝날 때까지 기다리세요.")
        Library:Notify({Title="COMBOWICK", Description="대기 중입니다. 키를 받아 대기를 건너뛰세요.", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("대기 시간: %s", fmt))
                safeSet(lCooldown, string.format("대기 시간: %s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "대기 시간이 끝났습니다.")
            safeSet(lCooldown, "대기 시간: 완료")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="대기 시간이 끝났습니다. 다시 로드 중...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "요청이 너무 많음")
        safeSet(hintLabel, "요청이 너무 많습니다. 잠시 기다려 주세요.")
        Library:Notify({Title="COMBOWICK", Description="요청이 너무 많습니다. 잠시 기다려 주세요.", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("%s 후 재시도", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "다시 로드 중...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "서비스 일시 중지됨")
        safeSet(hintLabel, "COMBOWICK가 일시적으로 오프라인입니다.")
        Library:Notify({Title="COMBOWICK", Description="현재 서비스가 비활성화되어 있습니다. 나중에 다시 시도하세요.", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "차단됨")
        Library:Notify({Title="COMBOWICK", Description="차단되었습니다.", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 지원되지 않는 게임")
        safeSet(hintLabel, "이 게임은 아직 지원되지 않습니다. 스크립트가 있으면 프리미엄 키는 계속 작동합니다.")
        Library:Notify({Title="COMBOWICK", Description="이 게임은 아직 지원되지 않습니다.", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 키 필요")
        safeSet(hintLabel, "이 게임은 키가 필요합니다. '프리미엄 키' 탭에 입력하세요.")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "오류")
        safeSet(hintLabel, "서버에 연결할 수 없습니다. 스크립트를 다시 실행하세요.")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "알 수 없는 오류가 발생했습니다."), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("메뉴", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="사용자 지정 커서", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("메뉴 단축키"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="메뉴 단축키"})
MenuGroup:AddButton({Text="언로드", Func=function() pcall(function() Library:Unload() end) end})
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