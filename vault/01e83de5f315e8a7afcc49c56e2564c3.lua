if _G.COMBOWICK_ACTIVE then
    -- already running here (free session): say so instead of doing nothing, and bring back the key button
    pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", { Title = "COMBO_WICK", Text = "\229\183\178\229\156\168\230\173\164\230\156\141\229\138\161\229\153\168\232\191\144\232\161\140\227\128\130\232\166\129\228\189\191\231\148\168\229\175\134\233\146\165\239\188\140\232\175\183\231\130\185\227\128\140\230\156\137\229\175\134\233\146\165\239\188\159\227\128\141\230\140\137\233\146\174\227\128\130", Duration = 7 }) end)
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
        game:GetService("StarterGui"):SetCore("SendNotification", {Title="COMBOWICK", Text="无法在你的执行器上加载。请换用受支持的执行器（推荐 Wave）后重新运行。", Duration=15})
    end)
    pcall(function()
        local sg=Instance.new("ScreenGui"); sg.Name="CW_ExecNote"; sg.ResetOnSpawn=false
        sg.Parent=(gethui and gethui()) or game:GetService("CoreGui")
        local f=Instance.new("Frame"); f.Size=UDim2.new(0,440,0,132); f.Position=UDim2.new(0.5,-220,0,24)
        f.BackgroundColor3=Color3.fromRGB(20,20,26); f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=sg
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,0,0,4); bar.BackgroundColor3=Color3.fromRGB(190,60,60); bar.BorderSizePixel=0; bar.Parent=f
        local t=Instance.new("TextLabel"); t.Size=UDim2.new(1,-24,1,-20); t.Position=UDim2.new(0,12,0,14)
        t.BackgroundTransparency=1; t.TextColor3=Color3.fromRGB(240,240,240); t.Font=Enum.Font.GothamBold; t.TextSize=15; t.TextWrapped=true
        t.Text="COMBO_WICK\n\n无法在你的执行器上加载。请换用受支持的执行器（推荐 Wave）后重新运行。"
        t.Parent=f
        task.delay(20, function() pcall(function() sg:Destroy() end) end)
    end)
    return
end

M.LANG = "zh-CN" -- set first: free-session reloads + teleport re-arm use this language
-- [i18n] Translated builds set M.EXPIRED_TITLE / M.EXPIRED_SUB here (English uses module defaults).
M.EXPIRED_TITLE = "免费会话已结束"
M.EXPIRED_SUB   = "前往 keys.combowick.com 获取密钥\n即可继续，无需等待。"

M.KEY_PROMPT         = "🔑 有密钥吗？"
M.KEY_BOX_TITLE      = "输入密钥"
M.KEY_BOX_PLACEHOLDER = "在此粘贴您的密钥…"
M.KEY_BOX_SUBMIT     = "解锁"
M.KEY_BOX_CHECKING   = "正在检查…"
M.KEY_BOX_INVALID    = "该密钥无效。请检查后重试。"
M.KEY_BOX_WRONGGAME  = "此密钥用于其他游戏。"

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
    Title = "COMBOWICK", Footer = "免费版", NotifySide = "Right",
    ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(560, 340),
})
local Tabs = {}
pcall(function() if M.buildHomeTab then Tabs.Info = M.buildHomeTab(Library, Window) end end)
Tabs.Main    = Window:AddTab("主页",        "user")
Tabs.Key     = Window:AddTab("高级密钥", "key")
pcall(function() if M.buildGamesTab then Tabs.Games = M.buildGamesTab(Library, Window) end end)
Tabs.Suggest = Window:AddTab("建议", "message-square")
Tabs.UI      = Window:AddTab("设置", "settings")
pcall(function() Tabs.Main:Show() end) -- land where we always did (Info is just first in the list)

do --[[CWKEYTAB]] local _cf=false pcall(function() if getgenv and getgenv().cb_f==true then _cf=true end end) if not _cf then pcall(function() Tabs.Key:Show() end) end end

if M.looksTampered() then
    Library:Notify({Title="⚠️ 检测到篡改", Description="在你的执行器中检测到被修改的函数。", Time=6})
end

local preRemaining = tonumber(preCheck.remaining) or 0
local preStatus      = preCheck.status
local gameDisabled   = preCheck.disabled == true
local gameUnsupported = preStatus == "game_not_allowed"

local InfoGroup = Tabs.Main:AddLeftGroupbox("免费会话", "info")
local lSession  = InfoGroup:AddLabel(
    (not gameDisabled and (preStatus == "allowed" or preStatus == "session_active") and preRemaining > 0)
        and string.format("会话时间：%s", M.formatTime(preRemaining)) or "会话时间：—", true)
local lCooldown = InfoGroup:AddLabel(
    (preStatus == "cooldown" and preRemaining > 0)
        and string.format("冷却时间：%s", M.formatTime(preRemaining)) or "冷却时间：—", true)
if gameUnsupported then
    InfoGroup:AddLabel("🚫 此游戏暂不支持。", true)
elseif gameDisabled then
    InfoGroup:AddLabel("⛔ 此游戏不提供免费版本。", true)
else
    InfoGroup:AddLabel("并非所有游戏都提供免费版本。", true)
end
InfoGroup:AddDivider()
InfoGroup:AddLabel("升级到 8 小时密钥即可取消冷却时间。", true)
InfoGroup:AddButton({
    Text = "复制密钥链接", Tooltip = "keys.combowick.com/verify/provider-select",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="COMBOWICK", Description="链接已复制。请粘贴到浏览器中。", Time=4})
    end,
})
local StatusGroup = Tabs.Main:AddRightGroupbox("状态", "shield")
local statusLabel = StatusGroup:AddLabel("检查中...", true)
local timerLabel  = StatusGroup:AddLabel("", true)
local hintLabel   = StatusGroup:AddLabel("", true)


local savedKey = M.loadSavedKey()
local keyInputValue = savedKey

local KeyGroup = Tabs.Key:AddLeftGroupbox("输入密钥")
KeyGroup:AddInput("KeyInput", {
    Default          = savedKey,
    Numeric          = false,
    Finished         = false,
    ClearTextOnFocus = false,
    Text             = "密钥 🔑",
    Placeholder      = "在此粘贴你的密钥...",
    Callback         = function(v) keyInputValue = v end,
})
local submitAt = -10
local function submitKey(key)
    if os.clock() - submitAt < 4 then return end   -- double tap = one check
    submitAt = os.clock()
    key = M.cleanKey(key)
    if key == "" then
        Library:Notify({Title="⚠️ 未输入密钥", Description="请输入你的密钥。", Time=3})
        return
    end
    Library:Notify({Title="🔑 正在检查", Description="正在验证您的密钥...", Time=2})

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
        local msg = "该密钥无效。请检查后重试。"
        if err == "wrong_game" then
            msg = "此密钥用于其他游戏。请获取此游戏的密钥。"
        elseif err == "network" or err == "no_request" or err == "bad_response" or err == "empty" then
            msg = "网络错误。请重试。"
        end
        Library:Notify({Title="❌ 密钥无效", Description=msg, Time=5})
        return
    end

    local scripts = data.scripts or {}
    if #scripts == 0 then
        Library:Notify({Title="🔓 密钥有效", Description="此游戏尚未设置任何脚本。", Time=5})
        return
    end

    -- Valid — remember the key for next time, close this GUI, show the selector.
    M.saveKeyLocal(key)
    Library:Notify({
        Title = "🔓 密钥有效",
        Description = (#scripts == 1) and "正在加载脚本..." or "选择一个脚本...",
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
    Text = "✅ 提交密钥",
    Func = function() submitKey(readKeyFromBox()) end,
})
KeyGroup:AddButton({
    Text = "🔗 获取密钥",
    Func = function()
        pcall(function() setclipboard(M.KEY_URL) end)
        Library:Notify({Title="已复制", Description="密钥链接已复制。", Time=2})
    end,
})

local HWIDGroup = Tabs.Key:AddRightGroupbox("你的 HWID")
HWIDGroup:AddLabel(M.hwid, true)
HWIDGroup:AddButton({
    Text = "📋 复制 HWID",
    Func = function()
        pcall(function() setclipboard(M.hwid) end)
        Library:Notify({Title="已复制", Description="HWID 已复制。", Time=2})
    end,
})
HWIDGroup:AddButton({
    Text = "🔒 复制加密的 HWID",
    Func = function()
        pcall(function() setclipboard(M.encryptedHWID) end)
        Library:Notify({Title="已复制", Description="加密的 HWID 已复制。", Time=2})
    end,
})

local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
local ERRMAP = {
    empty = "消息为空。", no_links = "不允许发送链接。",
    too_long = "消息过长（最多 500 个字符）。", rate_limited = "你已达到 3 条消息的上限。请稍后再试。",
    busy = "服务器繁忙。请重试。", banned = "你无权发送反馈。",
    discord_error = "发送失败。请重试。", network = "网络错误。",
    no_request = "你的执行器无法发送请求。", bad_response = "服务器返回了意外的响应。",
    unreachable = "你的执行器无法连接服务器（TLS 错误）。请尝试其他执行器。",
}
local FG = Tabs.Suggest:AddLeftGroupbox("建议 / 帮助", "message-square")
FG:AddDropdown("FeedbackType", {Text = "类型", Values = {"Suggestion", "Bug", "Help"}, Default = "Suggestion", Callback = function() end})
FG:AddInput("FeedbackMsg", {Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = "消息", Placeholder = "输入你的消息（最多 500 个字符，不能含链接）"})
local fbStatus = FG:AddLabel("", true)
FG:AddButton({
    Text = "📨 发送",
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            safeSet(fbStatus, string.format("请等待 %d 秒后再发送。", math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback))))
            return
        end
        local ftype = tostring((Options.FeedbackType and Options.FeedbackType.Value) or "Suggestion"):lower()
        local msg   = M.trim((Options.FeedbackMsg and Options.FeedbackMsg.Value) or "")
        if msg == "" then safeSet(fbStatus, "消息为空。"); return end
        if #msg > 500 then safeSet(fbStatus, "消息过长（最多 500 个字符）。"); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            safeSet(fbStatus, "不允许发送链接。"); return
        end
        safeSet(fbStatus, "发送中...")
        task.spawn(function()
            local sok, err = M.sendFeedback(ftype, msg, (preCheck and preCheck.session_token) or "")
            if sok then
                lastFeedback = tick()
                safeSet(fbStatus, "✅ 已发送。谢谢！")
                pcall(function() Options.FeedbackMsg:SetValue("") end)
                Library:Notify({Title = "COMBOWICK", Description = "你的反馈已发送。谢谢！", Time = 3})
            else
                safeSet(fbStatus, ERRMAP[err] or ("发送失败：" .. tostring(err)))
            end
        end)
    end,
})
FG:AddLabel("每小时最多 3 条消息。不能含链接或提及。", true)

local HelpGroup = Tabs.Suggest:AddRightGroupbox("帮助 / 常见问题", "life-buoy")
HelpGroup:AddButton({
    Text = "💬 加入 Discord",
    Tooltip = M.DISCORD_INVITE,
    Func = function()
        pcall(function() setclipboard(M.DISCORD_INVITE) end)
        Library:Notify({Title = "COMBOWICK", Description = "Discord 链接已复制。请粘贴到浏览器中。", Time = 4})
    end,
})
HelpGroup:AddDivider()
HelpGroup:AddLabel("❓ 如何获取高级版？\n前往 keys.combowick.com/verify 获取密钥，然后粘贴到高级密钥选项卡。点一下即可。", true)
HelpGroup:AddLabel("⏳ 为什么我在冷却中？\n免费版本在会话之间有等待期。8 小时密钥可完全取消。", true)
HelpGroup:AddLabel("🎮 在我的游戏里不起作用。\n并非所有游戏都提供免费版本。请在我们的 Discord 查看支持的游戏列表。", true)
HelpGroup:AddLabel("🔑 我的 HWID 是什么？\n它是你的硬件 ID。如果客服需要，请在高级密钥选项卡中复制。", true)

task.spawn(function()
    safeSet(statusLabel, "验证中...")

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
        safeSet(statusLabel, "状态：失败")
        Library:Notify({Title="COMBOWICK", Description="会话检查失败。", Time=5})

    elseif result.status == "allowed" or result.status == "session_active" then
        local hasFlag = false
        pcall(function() if getgenv and getgenv().cb_f == true then hasFlag = true end end)
        if result.require_flag == true and not hasFlag then
            safeSet(statusLabel, "🔑 需要密钥")
            safeSet(hintLabel, "此副本需要密钥。只能通过我们的官方链接免费使用。")
            pcall(function() Tabs.Key:Show() end)
            Library:Notify({Title="COMBOWICK", Description="这里需要密钥。请在“高级密钥”标签页获取。", Time=6})
            return
        end
        if result.disabled then
            safeSet(statusLabel, "⛔ 游戏已禁用")
            safeSet(hintLabel, "此处不提供免费版本。请获取密钥。")
            Library:Notify({Title="COMBOWICK", Description="此游戏已禁用免费版本。请使用密钥。", Time=6})
            return
        end
        local token = result.session_token
        if type(token) ~= "string" or #token < 20 then
            safeSet(statusLabel, "状态：失败")
        else
            safeSet(statusLabel, "状态：已验证")
            Library:Notify({Title="COMBOWICK", Description="你已通过验证。", Time=3})
            _G.COMBOWICK_FREE   = true
            _G.COMBOWICK_ACTIVE = true
            local loadFailed = false
            local remaining = tonumber(result.remaining) or 0
            task.spawn(function()
                local endsAt = os.clock() + remaining
                while remaining > 0 and not loadFailed do
                    local fmt = M.formatTime(remaining)
                    safeSet(timerLabel, string.format("剩余时间：%s", fmt))
                    safeSet(lSession, string.format("会话时间：%s", fmt))
                    task.wait(1); remaining = math.ceil(endsAt - os.clock())
                end
                if loadFailed then return end
                safeSet(timerLabel, "会话已过期。")
                safeSet(lSession, "会话时间：已过期")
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
                safeSet(statusLabel, "状态：失败")
                safeSet(timerLabel, "")
            end
        end

    elseif result.status == "cooldown" then
        pcall(function() Tabs.Key:Show() end) --[[CDKEYTAB]]
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "冷却中")
        safeSet(hintLabel, "获取 8 小时密钥，或等待冷却结束。")
        Library:Notify({Title="COMBOWICK", Description="你正在冷却中。获取密钥即可跳过等待。", Time=6})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                local fmt = M.formatTime(remaining)
                safeSet(timerLabel, string.format("冷却时间：%s", fmt))
                safeSet(lCooldown, string.format("冷却时间：%s", fmt))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "冷却已结束。")
            safeSet(lCooldown, "冷却：已结束")
            safeSet(hintLabel, "")
            Library:Notify({Title="COMBOWICK", Description="冷却已结束。正在重新加载...", Time=3})
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "throttled" then
        local remaining = tonumber(result.remaining) or 0
        safeSet(statusLabel, "请求过多")
        safeSet(hintLabel, "请求过多。请稍候。")
        Library:Notify({Title="COMBOWICK", Description="请求过多，请稍等片刻。", Time=5})
        task.spawn(function()
            local endsAt = os.clock() + remaining
            while remaining > 0 do
                safeSet(timerLabel, string.format("%s 后重试", M.formatTime(remaining)))
                task.wait(1); remaining = math.ceil(endsAt - os.clock())
                if Library.Unloaded then return end
            end
            safeSet(timerLabel, "正在重新加载...")
            safeSet(hintLabel, "")
            if _G.__CW_KEYED then return end   -- they entered a key meanwhile: don't start a second copy
            pcall(function() Library:Unload() end)
            task.wait(0.5)
            M.reloadExist()
        end)

    elseif result.status == "disabled" then
        safeSet(statusLabel, "服务已暂停")
        safeSet(hintLabel, "COMBOWICK 暂时离线。")
        Library:Notify({Title="COMBOWICK", Description="服务当前已禁用。请稍后再试。", Time=6})

    elseif result.status == "banned" then
        safeSet(statusLabel, "已封禁")
        Library:Notify({Title="COMBOWICK", Description="你已被封禁。", Time=5})

    elseif result.status == "game_not_allowed" then
        safeSet(statusLabel, "🚫 不支持的游戏")
        safeSet(hintLabel, "此游戏暂不支持。如果有可用脚本，高级密钥仍然有效。")
        Library:Notify({Title="COMBOWICK", Description="此游戏暂不支持。", Time=6})

    elseif result.status == "key_required" then
        safeSet(statusLabel, "🔑 需要密钥")
        safeSet(hintLabel, "此游戏需要密钥，请在“高级密钥”标签页输入。")
        pcall(function() Tabs.Key:Show() end)
    else
        safeSet(statusLabel, "错误")
        safeSet(hintLabel, "无法连接服务器。请重新运行脚本。")
        Library:Notify({Title="COMBOWICK", Description=tostring(result.message or "发生未知错误。"), Time=5})
    end
end)

local MenuGroup = Tabs.UI:AddLeftGroupbox("菜单", "wrench")
MenuGroup:AddToggle("ShowCustomCursor", {Text="自定义光标", Default=false, Callback=function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddLabel("菜单快捷键"):AddKeyPicker("MenuKeybind", {Default="RightShift", NoUI=true, Text="菜单快捷键"})
MenuGroup:AddButton({Text="卸载", Func=function() pcall(function() Library:Unload() end) end})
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