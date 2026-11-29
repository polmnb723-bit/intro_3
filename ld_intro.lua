--[[
    شاشة مقدمة "LD Hub" - النسخة 4 (أغنية + زر تخطي)
    تشتغل بالإكسكيوتر (Delta) وبـ Studio
    المدة الكلية: 10 ثوانٍ، والتخطي يوقف كل شيء بتلاشي ناعم
]]

-- ========== الإعدادات ==========
local SONG_URL = "https://raw.githubusercontent.com/polmnb723-bit/Karen/main/intro_song.mp3" -- رابط الأغنية (غيّره إذا رفعتها بمستودع ثاني)
local SONG_FILE = "ld_intro_song_v1.mp3"   -- اسم الملف المحفوظ بجهازك (غيّر v1 إلى v2 إذا بدّلت الأغنية)
local SONG_ASSET_ID = ""                   -- لاستخدام Studio فقط: rbxassetid://رقم_الصوت
local SONG_VOLUME = 1

local TOTAL_TIME = 10            -- المدة الكلية بالثواني
local GAP = 32                   -- نصف المسافة بين "LD" و"Hub" (بكسل)
local CENTER_Y = 0.42            -- ارتفاع الاسم بالنسبة للشاشة
local LINE_H = 0.26              -- ارتفاع الخط الفاصل
local COLOR_LD = Color3.fromRGB(255, 255, 255)
local COLOR_HUB = Color3.fromRGB(255, 214, 102)
local COLOR_LINE = Color3.fromRGB(120, 210, 255)

-- ========== الخدمات ==========
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

local TEXT_SIZE = math.clamp(math.floor(camera.ViewportSize.Y * 0.22), 56, 200)
local WELCOME_SIZE = math.clamp(math.floor(camera.ViewportSize.Y * 0.05), 18, 34)
local playerName = (player.DisplayName ~= "" and player.DisplayName) or player.Name

-- ========== دوال مساعدة ==========
local function tween(obj, info, goal)
    local t = TweenService:Create(obj, info, goal)
    t:Play()
    return t
end

local skipped = false
local t0 = os.clock()
-- انتظار حتى ثانية محددة من بداية المقدمة (ويوقف فوراً إذا ضغطت تخطي)
local function waitUntil(sec)
    while not skipped and os.clock() < t0 + sec do
        task.wait()
    end
end

-- ========== تحميل الأغنية ==========
-- تنزّل الملف مرة وحدة وتحفظه بجهازك، وبعدها تستعمل المحفوظ
local function fetchSong()
    local ok, res = pcall(function()
        if SONG_ASSET_ID ~= "" then return SONG_ASSET_ID end
        if not (writefile and getcustomasset and isfile) then
            error("هالبيئة ما تدعم تحميل الملفات")
        end
        if isfile(SONG_FILE) and #readfile(SONG_FILE) < 5000 then
            delfile(SONG_FILE)                       -- ملف خربان من محاولة سابقة
        end
        if not isfile(SONG_FILE) then
            local data = game:HttpGet(SONG_URL)
            if #data < 5000 then error("الملف غير موجود أو صغير") end
            writefile(SONG_FILE, data)
        end
        return getcustomasset(SONG_FILE)
    end)
    if ok then return res end
    warn("LD Hub intro - ما قدرت أحمّل الأغنية: " .. tostring(res))
    return nil
end

-- ========== إنشاء الواجهة ==========
local gui = Instance.new("ScreenGui")
gui.Name = "LDHubIntro"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = (gethui and gethui()) or playerGui

local root = Instance.new("CanvasGroup")          -- نخفيها كلها دفعة وحدة
root.Size = UDim2.new(1, 0, 1, 0)
root.BackgroundTransparency = 1
root.Parent = gui

local background = Instance.new("Frame")          -- خلفية سوداء كاملة
background.Size = UDim2.new(1, 0, 1, 0)
background.BackgroundColor3 = Color3.new(0, 0, 0)
background.BorderSizePixel = 0
background.Parent = root

local content = Instance.new("Frame")             -- الكلمات والخط (تهتز وقت الانفجار)
content.Size = UDim2.new(1, 0, 1, 0)
content.BackgroundTransparency = 1
content.ZIndex = 1
content.Parent = root

local fx = Instance.new("Frame")                  -- طبقة المؤثرات
fx.Size = UDim2.new(1, 0, 1, 0)
fx.BackgroundTransparency = 1
fx.ZIndex = 10
fx.Parent = root

local flash = Instance.new("Frame")               -- وميض الانفجار
flash.Size = UDim2.new(1, 0, 1, 0)
flash.BackgroundColor3 = Color3.fromRGB(210, 240, 255)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 20
flash.Parent = root

-- ----- الكلمتان -----
local function makeWord(text, color, anchorX, startPos)
    local l = Instance.new("TextLabel")
    l.AnchorPoint = Vector2.new(anchorX, 0.5)
    l.Position = startPos
    l.AutomaticSize = Enum.AutomaticSize.XY
    l.Size = UDim2.new(0, 0, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = text
    l.Font = Enum.Font.GothamBlack
    l.TextSize = TEXT_SIZE
    l.TextColor3 = color
    l.ZIndex = 3
    l.Parent = content
    return l
end

local LD_START = UDim2.new(0, -60, CENTER_Y, 0)
local LD_END = UDim2.new(0.5, -GAP, CENTER_Y, 0)
local HUB_START = UDim2.new(1, 60, CENTER_Y, 0)
local HUB_END = UDim2.new(0.5, GAP, CENTER_Y, 0)

local ldLabel = makeWord("LD", COLOR_LD, 1, LD_START)
local hubLabel = makeWord("Hub", COLOR_HUB, 0, HUB_START)

-- ----- الخط الفاصل المضيء -----
local glow = Instance.new("Frame")
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.Position = UDim2.new(0.5, 0, CENTER_Y, 0)
glow.Size = UDim2.new(0, 12, 0, 0)
glow.BackgroundColor3 = COLOR_LINE
glow.BackgroundTransparency = 0.75
glow.BorderSizePixel = 0
glow.ZIndex = 2
glow.Parent = content
Instance.new("UICorner", glow).CornerRadius = UDim.new(0, 6)

local line = Instance.new("Frame")
line.AnchorPoint = Vector2.new(0.5, 0.5)
line.Position = UDim2.new(0.5, 0, CENTER_Y, 0)
line.Size = UDim2.new(0, 2, 0, 0)
line.BackgroundColor3 = COLOR_LINE
line.BorderSizePixel = 0
line.ZIndex = 3
line.Parent = content

local function fadeEnds(parent)
    local g = Instance.new("UIGradient")
    g.Rotation = 90
    g.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    g.Parent = parent
end
fadeEnds(line)
fadeEnds(glow)

-- ----- نص الترحيب -----
local WELCOME_END = UDim2.new(0.5, 0, 0.67, 0)
local WELCOME_START = UDim2.new(0.5, 0, 0.67, 22)

local welcome = Instance.new("TextLabel")
welcome.AnchorPoint = Vector2.new(0.5, 0.5)
welcome.Position = WELCOME_START
welcome.AutomaticSize = Enum.AutomaticSize.XY
welcome.Size = UDim2.new(0, 0, 0, 0)
welcome.BackgroundTransparency = 1
welcome.Text = "Welcome, " .. playerName
welcome.Font = Enum.Font.GothamMedium
welcome.TextSize = WELCOME_SIZE
welcome.TextColor3 = Color3.fromRGB(200, 205, 225)
welcome.TextTransparency = 1
welcome.ZIndex = 3
welcome.Parent = content

-- ----- نص "جاري التحميل" (أثناء تحميل الأغنية) -----
local loading = Instance.new("TextLabel")
loading.AnchorPoint = Vector2.new(0.5, 1)
loading.Position = UDim2.new(0.5, 0, 1, -28)
loading.AutomaticSize = Enum.AutomaticSize.XY
loading.Size = UDim2.new(0, 0, 0, 0)
loading.BackgroundTransparency = 1
loading.Text = "جاري التحميل..."
loading.Font = Enum.Font.Gotham
loading.TextSize = 16
loading.TextColor3 = Color3.fromRGB(150, 158, 180)
loading.ZIndex = 5
loading.Parent = root

-- ----- زر التخطي (تحت يمين) -----
local skipBtn = Instance.new("TextButton")
skipBtn.AnchorPoint = Vector2.new(1, 1)
skipBtn.Position = UDim2.new(1, -20, 1, -20)
skipBtn.Size = UDim2.new(0, 112, 0, 42)
skipBtn.BackgroundColor3 = Color3.new(0, 0, 0)
skipBtn.BackgroundTransparency = 0.4
skipBtn.Text = "تخطي"
skipBtn.Font = Enum.Font.GothamBold
skipBtn.TextSize = 18
skipBtn.TextColor3 = Color3.new(1, 1, 1)
skipBtn.ZIndex = 30
skipBtn.Parent = root
Instance.new("UICorner", skipBtn).CornerRadius = UDim.new(0, 10)
local skipStroke = Instance.new("UIStroke")
skipStroke.Color = Color3.new(1, 1, 1)
skipStroke.Transparency = 0.5
skipStroke.Thickness = 1.5
skipStroke.Parent = skipBtn

-- ========== تنظيف وإنهاء ==========
local sound = nil
local function cleanup(fade)
    tween(root, TweenInfo.new(fade, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {GroupTransparency = 1})
    if sound then
        tween(sound, TweenInfo.new(fade), {Volume = 0})
    end
    task.wait(fade + 0.05)
    if sound then sound:Destroy() end
    gui:Destroy()
end

-- زر التخطي: يوقف كل المقدمة والأغنية بتلاشي سريع (0.7 ثانية)
skipBtn.Activated:Connect(function()
    if skipped then return end
    skipped = true
    skipBtn.Active = false
    cleanup(0.7)
end)

-- ========== تأثير الانفجار ==========
local PARTICLE_COLORS = {COLOR_LINE, COLOR_HUB, Color3.new(1, 1, 1)}

local function explode()
    local cx, cy = 0.5, CENTER_Y

    -- وميض سريع
    flash.BackgroundTransparency = 0.4
    tween(flash, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1})

    -- موجتا صدمة
    for i = 1, 2 do
        task.delay((i - 1) * 0.12, function()
            local ring = Instance.new("Frame")
            ring.AnchorPoint = Vector2.new(0.5, 0.5)
            ring.Position = UDim2.new(cx, 0, cy, 0)
            ring.Size = UDim2.new(0, 10, 0, 10)
            ring.BackgroundTransparency = 1
            ring.Parent = fx
            Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
            local stroke = Instance.new("UIStroke")
            stroke.Color = COLOR_LINE
            stroke.Thickness = 6
            stroke.Parent = ring
            local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            tween(ring, info, {Size = UDim2.new(0, 1200, 0, 1200)})
            tween(stroke, info, {Transparency = 1})
            Debris:AddItem(ring, 1.1)
        end)
    end

    -- شظايا تتطاير
    for _ = 1, 36 do
        local angle = math.random() * math.pi * 2
        local dist = math.random(160, 600)
        local size = math.random(4, 10)
        local dur = 0.6 + math.random() * 0.6
        local p = Instance.new("Frame")
        p.AnchorPoint = Vector2.new(0.5, 0.5)
        p.Position = UDim2.new(cx, 0, cy, 0)
        p.Size = UDim2.new(0, size, 0, size)
        p.BackgroundColor3 = PARTICLE_COLORS[math.random(1, #PARTICLE_COLORS)]
        p.BorderSizePixel = 0
        p.Parent = fx
        Instance.new("UICorner", p).CornerRadius = UDim.new(1, 0)
        tween(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(cx, math.cos(angle) * dist, cy, math.sin(angle) * dist),
            BackgroundTransparency = 1,
        })
        Debris:AddItem(p, dur + 0.1)
    end

    -- الخط يومض
    line.BackgroundColor3 = Color3.new(1, 1, 1)
    tween(line, TweenInfo.new(0.1), {Size = UDim2.new(0, 8, LINE_H + 0.06, 0)})
    task.delay(0.1, function()
        tween(line, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, 2, LINE_H, 0),
            BackgroundColor3 = COLOR_LINE,
        })
    end)

    -- الكلمتان تنفصلان بقوة ثم ترجعان (بدون التصاق)
    local out = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    tween(ldLabel, out, {Position = UDim2.new(0.5, -GAP - 34, CENTER_Y, 0)})
    tween(hubLabel, out, {Position = UDim2.new(0.5, GAP + 34, CENTER_Y, 0)})
    task.delay(0.08, function()
        local back = TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        tween(ldLabel, back, {Position = LD_END})
        tween(hubLabel, back, {Position = HUB_END})
    end)

    -- هزة خفيفة
    task.spawn(function()
        for i = 1, 12 do
            local power = math.floor(10 * (1 - i / 12))
            content.Position = UDim2.new(0, math.random(-power, power), 0, math.random(-power, power))
            task.wait(0.03)
        end
        content.Position = UDim2.new(0, 0, 0, 0)
    end)
end

-- ========== التشغيل ==========
task.spawn(function()
    -- 1) تحميل الأغنية (زر التخطي شغال أثناء التحميل)
    local songId = fetchSong()
    if skipped then return end

    if songId then
        sound = Instance.new("Sound")
        sound.SoundId = songId
        sound.Volume = SONG_VOLUME
        sound.Parent = gui
        local w = os.clock()
        while not sound.IsLoaded and os.clock() - w < 4 and not skipped do
            task.wait()
        end
        if skipped then return end
    end
    loading:Destroy()

    -- 2) بداية المقدمة: العدّ من 0 والأغنية تبدأ معها
    t0 = os.clock()
    if sound then sound:Play() end

    local slideInfo = TweenInfo.new(1.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.1)
    local arrive = tween(ldLabel, slideInfo, {Position = LD_END})
    tween(hubLabel, slideInfo, {Position = HUB_END})

    local lineInfo = TweenInfo.new(1.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, 0.2)
    tween(line, lineInfo, {Size = UDim2.new(0, 2, LINE_H, 0)})
    tween(glow, lineInfo, {Size = UDim2.new(0, 12, LINE_H + 0.04, 0)})

    -- ننتظر وصولهما فعلاً ثم ننفجر (مع نزول إيقاع الأغنية)
    while not skipped and arrive.PlaybackState ~= Enum.PlaybackState.Completed and os.clock() - t0 < 3 do
        task.wait()
    end
    if skipped then return end
    local okE, errE = pcall(explode)
    if not okE then warn("LD Hub intro - خطأ بالانفجار: " .. tostring(errE)) end

    -- ظهور الترحيب
    waitUntil(2)
    if skipped then return end
    tween(welcome, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        TextTransparency = 0,
        Position = WELCOME_END,
    })

    -- البقاء بالمنتصف مع نبض خفيف
    waitUntil(3)
    if skipped then return end
    tween(glow, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
        BackgroundTransparency = 0.5,
    })

    -- الاختفاء التدريجي (الشاشة والصوت معاً)
    waitUntil(8.5)
    if skipped then return end
    tween(root, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {GroupTransparency = 1})
    if sound then tween(sound, TweenInfo.new(1.5), {Volume = 0}) end

    -- النهاية
    waitUntil(TOTAL_TIME)
    if skipped then return end
    skipped = true
    if sound then sound:Destroy() end
    gui:Destroy()
end)
