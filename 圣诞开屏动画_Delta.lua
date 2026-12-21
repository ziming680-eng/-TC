local CONFIG = {
	DIR = 1,
	T_FADEIN = 0.40,
	T_IN = 1.35,
	T_SETTLE = 0.35,
	T_TURN = 0.55,
	T_WAVE = 1.35,
	T_OUT = 0.85,
	T_FADEOUT = 1.20,
	SNOW_COUNT = 46,
	SOUND = {
		ENABLED = true,
		MASTER = 1.50,
		BGM = "",
		LAUGH = "",
		OUT = "",
		GIFT = "",
	},
	LOCAL_AUDIO = {
		BGM = "xmas_bgm.wav",
		LAUGH = "xmas_laugh.wav",
		OUT = "xmas_out.wav",
		GIFT = "xmas_gift.wav",
	},
	AUDIO_DIR = "开屏动画音频",
	AUDIO_FALLBACK_DIR = "xmas_audio",
	AUDIO_WAIT = 8.0,
	REMOTE = {
		BGM = "https://raw.githubusercontent.com/ziming680-eng/-TC/refs/heads/main/xmas_bgm.wav",
		GIFT = "https://raw.githubusercontent.com/ziming680-eng/-TC/refs/heads/main/xmas_gift.wav",
		LAUGH = "https://raw.githubusercontent.com/ziming680-eng/-TC/refs/heads/main/xmas_laugh.wav",
		OUT = "https://raw.githubusercontent.com/ziming680-eng/-TC/refs/heads/main/xmas_out.wav",
	},
	GREETING = "Ho Ho Ho!",
	TITLE = "MERRY CHRISTMAS",
	SUBTITLE = "WISH YOU A WARM WINTER",
	DESIGN_W = 1600,
	DESIGN_H = 900,
	SLEIGH_W = 760,
	SLEIGH_H = 420,
}

local function main()
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")
	local RunService = game:GetService("RunService")
	local StarterGui = game:GetService("StarterGui")
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local genv = (getgenv and getgenv()) or _G
	if genv.__XmasIntro_Stop then pcall(genv.__XmasIntro_Stop) end

	local gui = Instance.new("ScreenGui")
	gui.Name = "XmasIntro"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2147483647
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local onCore = false
	pcall(function()
		local cg = game:GetService("CoreGui")
		gui.Parent = cg
		onCore = gui.Parent == cg
	end)
	if not onCore then gui.Parent = playerGui end

	local hiddenGui = {}
	for _, o in ipairs(playerGui:GetChildren()) do
		if o:IsA("ScreenGui") and o ~= gui and o.Enabled then
			pcall(function()
				o.Enabled = false
				table.insert(hiddenGui, o)
			end)
		end
	end
	pcall(function() StarterGui:SetCore("TopbarEnabled", false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
	pcall(function()
		for _, e in ipairs(Enum.CoreGuiType:GetEnumItems()) do
			if e ~= Enum.CoreGuiType.All then
				pcall(function() StarterGui:SetCoreGuiEnabled(e, false) end)
			end
		end
	end)

	local running, stopped = true, false
	local hbConn, resizeConn, bgm = nil, nil, nil
	local soundPool = {}
	local localLaughFull = false
	local ourSounds = {}
	local muteMap = {}
	local groupMap = {}
	local muteTimer, sweepTimer = 0, 0
	local function muteGameAudio(full)
		if full then
			pcall(function()
				for _, o in ipairs(game:GetDescendants()) do
					if o:IsA("Sound") then
						if not ourSounds[o] and muteMap[o] == nil then
							local ok, v = pcall(function() return o.Volume end)
							if ok then muteMap[o] = v end
						end
					elseif o:IsA("SoundGroup") and groupMap[o] == nil then
						local ok, v = pcall(function() return o.Volume end)
						if ok then groupMap[o] = v end
					end
				end
			end)
		end
		for o in pairs(muteMap) do
			if not ourSounds[o] then pcall(function() if o.Volume ~= 0 then o.Volume = 0 end end) end
		end
		for o in pairs(groupMap) do
			pcall(function() if o.Volume ~= 0 then o.Volume = 0 end end)
		end
	end
	local function restoreGameAudio()
		for o, v in pairs(muteMap) do pcall(function() o.Volume = v end) end
		for o, v in pairs(groupMap) do pcall(function() o.Volume = v end) end
		muteMap, groupMap = {}, {}
	end

	local function stop()
		if stopped then return end
		stopped, running = true, false
		if hbConn then pcall(function() hbConn:Disconnect() end) end
		if resizeConn then pcall(function() resizeConn:Disconnect() end) end
		for _, o in ipairs(soundPool) do
			pcall(function() o:Stop() end)
			pcall(function() o:Destroy() end)
		end
		restoreGameAudio()
		for _, o in ipairs(hiddenGui) do pcall(function() o.Enabled = true end) end
		pcall(function() StarterGui:SetCore("TopbarEnabled", true) end)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
		pcall(function() gui:Destroy() end)
		if genv.__XmasIntro_Stop == stop then genv.__XmasIntro_Stop = nil end
	end
	genv.__XmasIntro_Stop = stop
	pcall(muteGameAudio, true)

	local function mkFrame(parent, name, pos, size, color, z, radius, transparency)
		local f = Instance.new("Frame")
		f.Name = name
		f.BackgroundColor3 = color or Color3.new(1, 1, 1)
		f.BackgroundTransparency = transparency or 0
		f.BorderSizePixel = 0
		f.Position = pos
		f.Size = size
		f.ZIndex = z or 1
		f.Parent = parent
		if radius then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(radius, 0)
			c.Parent = f
		end
		return f
	end

	local function outline(obj, color, thickness)
		local s = Instance.new("UIStroke")
		s.Color = color
		s.Thickness = thickness or 2
		s.Parent = obj
		return s
	end

	local textStrokeMap = {}
	local function mkText(parent, name, pos, size, text, color, z, strokeColor)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.BackgroundTransparency = 1
		t.Position = pos
		t.Size = size
		t.ZIndex = z or 1
		t.Font = Enum.Font.GothamBold
		t.Text = text
		t.TextColor3 = color
		t.TextScaled = true
		t.TextTransparency = 1
		t.Parent = parent
		local s = Instance.new("UIStroke")
		s.Color = strokeColor or Color3.fromRGB(12, 20, 46)
		s.Thickness = 2
		s.Parent = t
		textStrokeMap[t] = s
		return t
	end

	local function TI(t, style, dir)
		return TweenInfo.new(t, style or Enum.EasingStyle.Sine,
			dir or Enum.EasingDirection.Out, 0, false, 0)
	end

	local function play(obj, info, props)
		if not running or stopped then return end
		TweenService:Create(obj, info, props):Play()
		task.wait(info.Time)
	end

	local function playAll(items)
		if not running or stopped then return end
		local longest = 0
		for _, it in ipairs(items) do
			TweenService:Create(it[1], it[2], it[3]):Play()
			if it[2].Time > longest then longest = it[2].Time end
		end
		task.wait(longest)
	end

	local RED = Color3.fromRGB(198, 40, 40)
	local RED_D = Color3.fromRGB(146, 26, 32)
	local RED_L = Color3.fromRGB(234, 66, 58)
	local GOLD = Color3.fromRGB(255, 213, 79)
	local GOLD_D = Color3.fromRGB(190, 142, 38)
	local WHITE = Color3.fromRGB(250, 250, 252)
	local FUR = Color3.fromRGB(232, 240, 250)
	local SKIN = Color3.fromRGB(255, 204, 156)
	local SKIN_D = Color3.fromRGB(230, 164, 122)
	local BLACK = Color3.fromRGB(28, 24, 30)
	local GREEN = Color3.fromRGB(46, 125, 50)
	local BLUE = Color3.fromRGB(66, 118, 190)
	local BROWN = Color3.fromRGB(146, 112, 98)
	local BROWN_D = Color3.fromRGB(102, 76, 68)
	local BROWN_L = Color3.fromRGB(182, 146, 126)
	local INK = Color3.fromRGB(64, 28, 36)
	local PINK = Color3.fromRGB(240, 140, 132)
	local GLOW = Color3.fromRGB(255, 244, 205)

	local DIR = CONFIG.DIR

	local root = mkFrame(gui, "Root", UDim2.new(-0.05, 0, -0.05, 0),
		UDim2.new(1.1, 0, 1.1, 0), Color3.fromRGB(9, 14, 38), 1)
	root.Active = true
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, Color3.fromRGB(5, 9, 27)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(17, 29, 68)),
		ColorSequenceKeypoint.new(1.00, Color3.fromRGB(44, 62, 110)),
	})
	grad.Parent = root

	local stage = mkFrame(root, "Stage", UDim2.new(0.5, 0, 0.5, 0),
		UDim2.new(0, CONFIG.DESIGN_W, 0, CONFIG.DESIGN_H), WHITE, 8, nil, 1)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	local stageScale = Instance.new("UIScale")
	stageScale.Scale = 1
	stageScale.Parent = stage
	local function fit()
		local s = gui.AbsoluteSize
		if s.X > 1 and s.Y > 1 then
			stageScale.Scale = math.min(s.X / CONFIG.DESIGN_W, s.Y / CONFIG.DESIGN_H)
		end
	end
	fit()
	resizeConn = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	task.spawn(function() task.wait(0.12) fit() end)

	local camera = mkFrame(stage, "Camera", UDim2.new(0.5, 0, 0.5, 0),
		UDim2.new(1, 0, 1, 0), WHITE, 2, nil, 1)
	camera.AnchorPoint = Vector2.new(0.5, 0.5)
	local camScale = Instance.new("UIScale")
	camScale.Scale = 1
	camScale.Parent = camera

	local moonX, moonY = 0.875, 0.345
	local treeLights = {}
	for i = 1, 3 do
		local d = 322 - (i - 1) * 70
		local g = mkFrame(camera, "MoonHalo" .. i,
			UDim2.new(moonX + (i == 2 and 0.008 or 0), 0,
				moonY - (i == 3 and 0.006 or 0), 0),
			UDim2.new(0, d, 0, d - i * 16), GLOW, 2, 0.5, 0.68 + (i - 1) * 0.07)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Rotation = (i - 1) * 7
		local gr = Instance.new("UIGradient")
		gr.Rotation = 90
		gr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0.00, 1.00),
			NumberSequenceKeypoint.new(0.50, 0.12 + i * 0.07),
			NumberSequenceKeypoint.new(1.00, 1.00),
		})
		gr.Parent = g
	end
	local moon = mkFrame(camera, "Moon", UDim2.new(moonX, 0, moonY, 0),
		UDim2.new(0, 138, 0, 138), Color3.fromRGB(255, 247, 218), 3, 0.5)
	moon.AnchorPoint = Vector2.new(0.5, 0.5)
	local moonStroke = Instance.new("UIStroke")
	moonStroke.Color = Color3.fromRGB(255, 252, 236)
	moonStroke.Thickness = 3
	moonStroke.Transparency = 0.45
	moonStroke.Parent = moon
	mkFrame(moon, "MoonSheen", UDim2.new(0.10, 0, 0.08, 0),
		UDim2.new(0.50, 0, 0.50, 0), Color3.fromRGB(255, 253, 242), 4, 0.5, 0.68)
	local craters = {
		{ 0.24, 0.30, 30 }, { 0.58, 0.20, 19 }, { 0.66, 0.58, 26 },
		{ 0.30, 0.66, 16 }, { 0.46, 0.44, 12 },
	}
	for i, c in ipairs(craters) do
		mkFrame(moon, "Crater" .. i, UDim2.new(c[1], 0, c[2], 0),
			UDim2.new(0, c[3], 0, c[3]), Color3.fromRGB(224, 208, 164), 5, 0.5, 0.52)
	end
	for i = 1, 3 do
		local sx, sy = moonX + ({ -0.055, 0.062, -0.070 })[i], moonY + ({ -0.085, -0.055, 0.082 })[i]
		local st = mkFrame(camera, "MoonStar" .. i, UDim2.new(sx, 0, sy, 0),
			UDim2.new(0, 5, 0, 5), WHITE, 9, 0.5, 0.28)
		st.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	for i = 1, 2 do
		local c = mkFrame(camera, "MoonCloud" .. i,
			UDim2.new(moonX - 0.092 + i * 0.030, 0, moonY + 0.046 + i * 0.024, 0),
			UDim2.new(0.19 + i * 0.035, 0, 16 + i * 5, 0),
			Color3.fromRGB(186, 206, 244), 4, 0.5, 0.78)
		c.Rotation = -7 + i * 4
	end

	local stars = {}
	local function addStar(o, base, amp, spd)
		stars[#stars + 1] = {
			obj = o, phase = math.random() * math.pi * 2,
			base = base, amp = amp, speed = spd,
		}
	end
	for i = 1, 26 do
		local px = math.random(2, 98) / 100
		local py = math.random(2, 72) / 100
		local kind = i % 3
		local sz = 2 + (i % 3)
		local base = 0.28 + (i % 4) * 0.055
		local amp = 0.16 + (i % 5) * 0.06
		local spd = 0.8 + (i % 4) * 0.42
		local o = mkFrame(camera, "Star" .. i, UDim2.new(px, 0, py, 0),
			UDim2.new(0, sz, 0, sz), WHITE, 3, 0.5, base)
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		addStar(o, base, amp, spd)
		if kind == 1 then
			for a = 0, 1 do
				local ray = mkFrame(camera, "StarRay" .. i .. "_" .. a,
					UDim2.new(px, 0, py, 0), UDim2.new(0, 11 + (i % 3) * 3, 0, 1),
					WHITE, 3, 0.5, base + 0.16)
				ray.AnchorPoint = Vector2.new(0.5, 0.5)
				ray.Rotation = a == 0 and 0 or 90
				addStar(ray, base + 0.16, amp * 0.8, spd)
			end
		elseif kind == 2 then
			local d = mkFrame(camera, "StarDiamond" .. i, UDim2.new(px, 0, py, 0),
				UDim2.new(0, sz + 3, 0, sz + 3), WHITE, 3, 0.10, base + 0.12)
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Rotation = 45
			addStar(d, base + 0.12, amp, spd)
		end
	end

	mkFrame(camera, "SnowFar", UDim2.new(-0.12, 0, 0.850, 0), UDim2.new(1.24, 0, 0.28, 0),
		Color3.fromRGB(206, 224, 252), 3, 0.5)
	mkFrame(camera, "SnowMid", UDim2.new(-0.16, 0, 0.900, 0), UDim2.new(1.32, 0, 0.24, 0),
		Color3.fromRGB(234, 244, 255), 5, 0.5)
	mkFrame(camera, "SnowHillL", UDim2.new(-0.04, 0, 0.828, 0), UDim2.new(0.46, 0, 0.18, 0),
		Color3.fromRGB(222, 236, 255), 5, 0.5)
	mkFrame(camera, "SnowHillR", UDim2.new(0.60, 0, 0.831, 0), UDim2.new(0.46, 0, 0.18, 0),
		Color3.fromRGB(228, 240, 255), 5, 0.5)
	mkFrame(camera, "SnowNear", UDim2.new(-0.06, 0, 0.965, 0), UDim2.new(1.12, 0, 0.18, 0),
		WHITE, 6, 0.5)
	mkFrame(camera, "SnowShine", UDim2.new(0.20, 0, 0.973, 0), UDim2.new(0.60, 0, 0.020, 0),
		WHITE, 7, 0.5, 0.35)
	for i = 1, 6 do
		local w = mkFrame(camera, "CloudWisp" .. i,
			UDim2.new(0.030 + i * 0.158, 0, 0.842 + (i % 3) * 0.011, 0),
			UDim2.new(0.125 + (i % 3) * 0.048, 0, 0.015, 0),
			Color3.fromRGB(198, 218, 252), 6, 0.5, 0.70 + (i % 3) * 0.06)
		w.Rotation = (i % 2 == 0) and 2.4 or -2.4
	end
	for i = 1, 7 do
		mkFrame(camera, "SnowTuft" .. i,
			UDim2.new(0.045 + i * 0.137, 0, 0.836 + (i % 3) * 0.006, 0),
			UDim2.new(0.052 + (i % 2) * 0.016, 0, 0.018, 0),
			WHITE, 7, 0.5, 0.20 + (i % 3) * 0.05)
	end
	for i = 1, 16 do
		mkFrame(camera, "SnowGrain" .. i,
			UDim2.new(0.04 + math.random(0, 92) / 100, 0,
				0.862 + math.random(0, 96) / 1000, 0),
			UDim2.new(0, 2 + (i % 2), 0, 2 + (i % 2)),
			WHITE, 7, 0.5, 0.32 + (i % 4) * 0.10)
	end
	local groundHaze = mkFrame(camera, "GroundHaze", UDim2.new(-0.10, 0, 0.772, 0),
		UDim2.new(1.20, 0, 0.056, 0), Color3.fromRGB(8, 14, 38), 7, 0.5, 0.40)
	local hazeGrad = Instance.new("UIGradient")
	hazeGrad.Rotation = 90
	hazeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.00, 1.00),
		NumberSequenceKeypoint.new(1.00, 0.00),
	})
	hazeGrad.Parent = groundHaze

	local function makeTree(x, y, w, h, lit)
		local g = mkFrame(camera, "Tree", UDim2.new(x, 0, y, 0), UDim2.new(w, 0, h, 0),
			WHITE, 7, nil, 1)
		local halfAt = function(t)
			return 0.040 + (t ^ 0.86) * 0.440
		end
		local N = 14
		for i = 1, N do
			local t = (i - 1) / (N - 1)
			local fade = (t ^ 1.35) * (lit and 0.62 or 0.82)
			local half = halfAt(t)
			local lx, lw = 0.5 - half, half * 2
			local yy = 0.010 + t * 0.900
			local row = mkFrame(g, "Needle" .. i,
				UDim2.new(lx, 0, yy, 0), UDim2.new(lw, 0, 0.092, 0),
				Color3.fromRGB(14 + i, 66 + i * 4, 44 + i * 2), 7, 0.44, fade)
			mkFrame(row, "NeedleShade", UDim2.new(0.58, 0, 0.06, 0),
				UDim2.new(0.42, 0, 0.86, 0), Color3.fromRGB(9, 44, 32), 7, 0.44,
				0.42 + fade)
			mkFrame(row, "NeedleHi", UDim2.new(0.05, 0, 0.10, 0),
				UDim2.new(0.26, 0, 0.54, 0), Color3.fromRGB(52, 132, 78), 7, 0.5,
				0.52 + fade * 0.8)
			local snow = mkFrame(g, "SnowEdge" .. i,
				UDim2.new(lx + 0.010, 0, yy + 0.066, 0),
				UDim2.new(lw - 0.020, 0, 0.022, 0), WHITE, 7, 0.5,
				0.22 + fade * 0.9)
			snow.Rotation = (i % 2 == 0) and 1.2 or -1.2
			if i % 2 == 0 then
				mkFrame(g, "SnowPatch" .. i,
					UDim2.new(lx + 0.10 + (i % 3) * 0.14, 0, yy + 0.030, 0),
					UDim2.new(0.16, 0, 0.026, 0), WHITE, 7, 0.5,
					0.38 + fade)
			end
		end
		mkFrame(g, "Tip", UDim2.new(0.478, 0, -0.012, 0),
			UDim2.new(0.044, 0, 0.062, 0), Color3.fromRGB(34, 104, 62), 7, 0.5)
		mkFrame(g, "TipSnow", UDim2.new(0.484, 0, -0.018, 0),
			UDim2.new(0.032, 0, 0.022, 0), WHITE, 7, 0.5, 0.20)
		if lit then
			local function wirePt(t)
				return 0.5 + math.sin(t * math.pi * 3.6) * (0.055 + t * 0.335),
					0.095 + t * 0.775
			end
			for k = 1, 26 do
				local u, v = (k - 1) / 26, k / 26
				local ax, ay = wirePt(u)
				local bx, by = wirePt(v)
				local seg = mkFrame(g, "Wire" .. k,
					UDim2.new((ax + bx) / 2, 0, (ay + by) / 2, 0),
					UDim2.new(0, math.sqrt(((bx - ax) * w * 1600) ^ 2
						+ ((by - ay) * h * 900) ^ 2) + 2, 0, 3),
					Color3.fromRGB(210, 184, 92), 7, 0.5, 0.50)
				seg.AnchorPoint = Vector2.new(0.5, 0.5)
				seg.Rotation = math.deg(math.atan2((by - ay) * h * 900,
					(bx - ax) * w * 1600))
			end
			local palette = {
				Color3.fromRGB(255, 86, 86), Color3.fromRGB(255, 214, 86),
				Color3.fromRGB(110, 200, 255), Color3.fromRGB(196, 138, 255),
				Color3.fromRGB(140, 244, 168),
			}
			for i = 1, 20 do
				local t = (i - 1) / 19
				local xx, yy = wirePt(t)
				local col = palette[(i - 1) % 5 + 1]
				local back = (i % 2 == 0)
				local gz, bz, hz = back and 5 or 7, back and 6 or 7, back and 6 or 7
				local gsz, bsz = back and 19 or 27, back and 11 or 16
				local glow = mkFrame(g, "BulbGlow" .. i,
					UDim2.new(xx, 0, yy, 0), UDim2.new(0, gsz, 0, gsz), col, gz, 0.5,
					back and 0.66 or 0.48)
				glow.AnchorPoint = Vector2.new(0.5, 0.5)
				local bulb = mkFrame(g, "Bulb" .. i,
					UDim2.new(xx, 0, yy, 0), UDim2.new(0, bsz, 0, bsz), col, bz, 0.5,
					back and 0.20 or 0)
				bulb.AnchorPoint = Vector2.new(0.5, 0.5)
				mkFrame(bulb, "BulbHi", UDim2.new(0.16, 0, 0.14, 0),
					UDim2.new(0.36, 0, 0.32, 0), WHITE, hz, 0.5, 0.30)
				treeLights[#treeLights + 1] = {
					obj = bulb, phase = i * 0.58,
					base = back and 0.16 or 0.00, amp = back and 0.24 or 0.30,
				}
				treeLights[#treeLights + 1] = {
					obj = glow, phase = i * 0.58 + 0.2,
					base = back and 0.62 or 0.42, amp = back and 0.20 or 0.30,
				}
			end
			local function softGlow(name, size, col, tr, z)
				local f = mkFrame(g, name, UDim2.new(0.5, 0, 0.004, 0),
					UDim2.new(0, size, 0, size), col, z, 0.5, tr)
				f.AnchorPoint = Vector2.new(0.5, 0.5)
				local gr = Instance.new("UIGradient")
				gr.Rotation = 90
				gr.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0.00, 1.00),
					NumberSequenceKeypoint.new(0.50, 0.20),
					NumberSequenceKeypoint.new(1.00, 1.00),
				})
				gr.Parent = f
				return f
			end
			local sg1 = softGlow("StarGlow", 66, GOLD, 0.62, 7)
			softGlow("StarGlow2", 40, Color3.fromRGB(255, 242, 186), 0.52, 7)
			treeLights[#treeLights + 1] = {
				obj = sg1, phase = 0.4, base = 0.58, amp = 0.24,
			}
			local star = Instance.new("TextLabel")
			star.Name = "StarTop"
			star.Text = "★"
			star.Font = Enum.Font.GothamBold
			star.TextScaled = true
			star.TextColor3 = Color3.fromRGB(255, 226, 112)
			star.BackgroundTransparency = 1
			star.TextTransparency = 0
			star.Size = UDim2.new(0, 46, 0, 46)
			star.Position = UDim2.new(0.5, 0, 0.004, 0)
			star.AnchorPoint = Vector2.new(0.5, 0.5)
			star.ZIndex = 7
			star.Parent = g
			local starEdge = Instance.new("UIStroke")
			starEdge.Color = Color3.fromRGB(255, 246, 198)
			starEdge.Thickness = 1.5
			starEdge.Transparency = 0.30
			starEdge.Parent = star
		end
	end
	makeTree(0.032, 0.692, 0.132, 0.268)
	makeTree(0.145, 0.758, 0.086, 0.200)
	makeTree(0.232, 0.766, 0.084, 0.196, true)
	makeTree(0.845, 0.720, 0.112, 0.238)
	makeTree(0.935, 0.778, 0.076, 0.180)

	local flakes = {}
	for i = 1, CONFIG.SNOW_COUNT do
		local layer = math.random(1, 3)
		local px = 2 + layer * 2
		local fz = (i % 5 == 0) and (10 + layer) or (3 + layer)
		local f = mkFrame(root, "Flake" .. i,
			UDim2.new(math.random(), 0, math.random(), 0),
			UDim2.new(0, px, 0, px), WHITE, fz, 0.5,
			0.22 + (3 - layer) * 0.20)
		flakes[i] = {
			obj = f,
			speed = 0.018 + layer * 0.020,
			phase = math.random() * math.pi * 2,
			sway = 0.008 + layer * 0.004,
		}
	end

	local sleigh = mkFrame(camera, "Sleigh", UDim2.new(0.5, 0, 0.635, 0),
		UDim2.new(0, CONFIG.SLEIGH_W, 0, CONFIG.SLEIGH_H), WHITE, 8, nil, 1)
	sleigh.AnchorPoint = Vector2.new(0.5, 0.5)
	local sleighScale = Instance.new("UIScale")
	sleighScale.Scale = 1
	sleighScale.Parent = sleigh

	local shadow = mkFrame(sleigh, "Shadow", UDim2.new(0.5, 0, 1.00, 0),
		UDim2.new(0.52, 0, 0.055, 0), Color3.fromRGB(126, 156, 208), 6, 0.5, 0.84)
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	local shadowGrad = Instance.new("UIGradient")
	shadowGrad.Rotation = 90
	shadowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.00, 1.00),
		NumberSequenceKeypoint.new(0.50, 0.10),
		NumberSequenceKeypoint.new(1.00, 1.00),
	})
	shadowGrad.Parent = shadow

	local glowLayers = {}
	for i = 1, 3 do
		local g = mkFrame(sleigh, "Glow" .. i,
			UDim2.new(0.47, 0, 0.30, 0),
			UDim2.new(0.26 + i * 0.07, 0, 0.24 + i * 0.06, 0),
			GLOW, 7, 0.5, 1)
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		local gr = Instance.new("UIGradient")
		gr.Rotation = 90
		gr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0.00, 1.00),
			NumberSequenceKeypoint.new(0.50, 0.18 + i * 0.10),
			NumberSequenceKeypoint.new(1.00, 1.00),
		})
		gr.Parent = g
		glowLayers[i] = { obj = g, target = 0.62 + (i - 1) * 0.07 }
	end

	local bob = mkFrame(sleigh, "Bob", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0),
		WHITE, 8, nil, 1)
	local art = mkFrame(bob, "Art", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0),
		WHITE, 8, nil, 1)

	mkFrame(art, "RunnerUnder", UDim2.new(0.155, 0, 0.886, 0), UDim2.new(0.775, 0, 0.020, 0), GOLD_D, 9, 0.5, 0.65)
	mkFrame(art, "RunnerThick", UDim2.new(0.15, 0, 0.871, 0), UDim2.new(0.78, 0, 0.026, 0), GOLD_D, 9, 0.5)
	mkFrame(art, "RunnerMain", UDim2.new(0.15, 0, 0.865, 0), UDim2.new(0.78, 0, 0.030, 0), GOLD, 9, 0.5)
	local curl = mkFrame(art, "RunnerCurl", UDim2.new(0.875, 0, 0.795, 0), UDim2.new(0.115, 0, 0.030, 0), GOLD, 9, 0.5)
	curl.Rotation = -38
	local curlIn = mkFrame(art, "RunnerCurlIn", UDim2.new(0.888, 0, 0.801, 0), UDim2.new(0.088, 0, 0.018, 0), GOLD_D, 10, 0.5, 0.55)
	curlIn.Rotation = -38
	local curlHi = mkFrame(art, "RunnerCurlHi", UDim2.new(0.881, 0, 0.793, 0), UDim2.new(0.098, 0, 0.007, 0), WHITE, 10, 0.5, 0.5)
	curlHi.Rotation = -38
	mkFrame(art, "RunnerTip", UDim2.new(0.955, 0, 0.755, 0), UDim2.new(0.046, 0, 0.046, 0), GOLD, 10, 0.5)
	mkFrame(art, "RunnerTipHi", UDim2.new(0.963, 0, 0.761, 0), UDim2.new(0.017, 0, 0.017, 0), WHITE, 11, 0.5, 0.55)
	mkFrame(art, "RunnerBack", UDim2.new(0.18, 0, 0.915, 0), UDim2.new(0.66, 0, 0.018, 0), GOLD_D, 9, 0.5)
	mkFrame(art, "RunnerShine", UDim2.new(0.17, 0, 0.869, 0), UDim2.new(0.70, 0, 0.008, 0), WHITE, 10, 0.5, 0.55)
	local curlPts = {
		{ 0.162, 0.880 }, { 0.124, 0.860 }, { 0.096, 0.828 }, { 0.078, 0.792 },
	}
	local function curlLayer(tag, col, thick, z, oy, tr)
		for i = 1, #curlPts - 1 do
			local a, b = curlPts[i], curlPts[i + 1]
			local dx, dy = (b[1] - a[1]) * CONFIG.SLEIGH_W,
				(b[2] - a[2]) * CONFIG.SLEIGH_H
			local len = math.sqrt(dx * dx + dy * dy) + 16
			local seg = mkFrame(art, tag .. i,
				UDim2.new((a[1] + b[1]) / 2, 0, (a[2] + b[2]) / 2 + oy, 0),
				UDim2.new(0, len, 0, thick), col, z, 0.5, tr)
			seg.AnchorPoint = Vector2.new(0.5, 0.5)
			seg.Rotation = math.deg(math.atan2(dy, dx))
		end
	end
	curlLayer("BackCurlDark", GOLD_D, 14, 9, 0.008, nil)
	curlLayer("BackCurlGold", GOLD, 11, 10, 0, nil)
	curlLayer("BackCurlHi", WHITE, 3, 11, -0.007, 0.48)
	local backTip = mkFrame(art, "BackCurlTip", UDim2.new(0.076, 0, 0.790, 0),
		UDim2.new(0, 15, 0, 15), GOLD, 10, 0.5)
	backTip.AnchorPoint = Vector2.new(0.5, 0.5)
	mkFrame(art, "BackCurlTipHi", UDim2.new(0.073, 0, 0.787, 0),
		UDim2.new(0, 5, 0, 5), WHITE, 11, 0.5, 0.5)
	mkFrame(art, "Strut1", UDim2.new(0.30, 0, 0.795, 0), UDim2.new(0.022, 0, 0.080, 0), GOLD, 9, 0.3)
	mkFrame(art, "Strut2", UDim2.new(0.78, 0, 0.795, 0), UDim2.new(0.022, 0, 0.080, 0), GOLD, 9, 0.3)

	mkFrame(art, "BodyShadow", UDim2.new(0.225, 0, 0.545, 0), UDim2.new(0.615, 0, 0.285, 0), RED_D, 10, 0.17)
	local body = mkFrame(art, "Body", UDim2.new(0.22, 0, 0.522, 0), UDim2.new(0.62, 0, 0.275, 0), RED, 11, 0.17)
	outline(body, INK, 2)
	mkFrame(art, "BodyHi", UDim2.new(0.238, 0, 0.532, 0), UDim2.new(0.575, 0, 0.045, 0), RED_L, 12, 0.5, 0.55)
	mkFrame(art, "BodyTrimTop", UDim2.new(0.22, 0, 0.510, 0), UDim2.new(0.62, 0, 0.034, 0), GOLD, 13, 0.5)
	mkFrame(art, "BodyTrimBot", UDim2.new(0.22, 0, 0.778, 0), UDim2.new(0.62, 0, 0.022, 0), GOLD_D, 13, 0.5)
	mkFrame(art, "SidePanel", UDim2.new(0.275, 0, 0.605, 0), UDim2.new(0.50, 0, 0.125, 0), RED_D, 12, 0.30, 0.35)
	mkFrame(art, "PanelHi", UDim2.new(0.280, 0, 0.609, 0), UDim2.new(0.49, 0, 0.009, 0), RED_L, 13, 0.5, 0.5)
	for k = 1, 2 do
		local gr = mkFrame(art, "PanelGrain" .. k,
			UDim2.new(0.290, 0, 0.632 + k * 0.036, 0),
			UDim2.new(0.47, 0, 0.004, 0), INK, 13, 0.5, 0.72)
		gr.Rotation = (k % 2 == 0) and 0.5 or -0.5
	end
	for i = 1, 5 do
		local sx = 0.30 + i * 0.09
		mkFrame(art, "StudShade" .. i, UDim2.new(sx + 0.002, 0, 0.658, 0),
			UDim2.new(0.022, 0, 0.021, 0), INK, 12, 0.5, 0.7)
		mkFrame(art, "Stud" .. i, UDim2.new(sx, 0, 0.655, 0),
			UDim2.new(0.020, 0, 0.020, 0), GOLD, 13, 0.5)
		mkFrame(art, "StudHi" .. i, UDim2.new(sx + 0.004, 0, 0.658, 0),
			UDim2.new(0.007, 0, 0.007, 0), WHITE, 14, 0.5, 0.5)
	end
	local backThick = mkFrame(art, "BackThick", UDim2.new(0.212, 0, 0.400, 0), UDim2.new(0.078, 0, 0.170, 0), RED_D, 10, 0.28)
	backThick.Rotation = -11
	local backRest = mkFrame(art, "BackRest", UDim2.new(0.202, 0, 0.395, 0), UDim2.new(0.078, 0, 0.170, 0), RED, 11, 0.28)
	backRest.Rotation = -11
	outline(backRest, INK, 2)
	local backHi = mkFrame(art, "BackHi", UDim2.new(0.208, 0, 0.402, 0), UDim2.new(0.018, 0, 0.150, 0), RED_L, 12, 0.5, 0.5)
	backHi.Rotation = -11
	local backTrim = mkFrame(art, "BackTrim", UDim2.new(0.200, 0, 0.390, 0), UDim2.new(0.080, 0, 0.030, 0), GOLD, 12, 0.5)
	backTrim.Rotation = -11
	for i = 1, 2 do
		local br = mkFrame(art, "BackStud" .. i,
			UDim2.new(0.215, 0, 0.432 + i * 0.052, 0),
			UDim2.new(0.014, 0, 0.014, 0), GOLD, 13, 0.5)
		br.Rotation = -11
	end
	mkFrame(art, "Seat", UDim2.new(0.27, 0, 0.485, 0), UDim2.new(0.31, 0, 0.055, 0), RED_D, 12, 0.35)
	mkFrame(art, "SeatFur", UDim2.new(0.27, 0, 0.478, 0), UDim2.new(0.31, 0, 0.026, 0), WHITE, 13, 0.5)

	local function giftGround(x, w)
		mkFrame(art, "GiftGround" .. math.floor(x * 1000),
			UDim2.new(x + 0.002, 0, 0.528, 0), UDim2.new(w, 0, 0.016, 0),
			INK, 12, 0.5, 0.76)
	end
	local function ribbonDetail(box, fold, edge, z)
		mkFrame(box, "RibbonFold", UDim2.new(0.39, 0, -0.016, 0),
			UDim2.new(0.22, 0, 0.048, 0), fold, z, 0.25)
		mkFrame(box, "RibbonHi", UDim2.new(0.445, 0, 0.02, 0),
			UDim2.new(0.05, 0, 0.96, 0), WHITE, z, 0.5, 0.72)
		mkFrame(box, "RibbonEdge", UDim2.new(0, 0, 0.575, 0),
			UDim2.new(1, 0, 0.016, 0), edge, z, 0.5, 0.55)
	end
	local function giftBow(box, col, z, tilt)
		local l = mkFrame(box, "BowL", UDim2.new(0.20, 0, -0.17, 0),
			UDim2.new(0.32, 0, 0.22, 0), col, z, 0.5)
		l.Rotation = -tilt
		local r = mkFrame(box, "BowR", UDim2.new(0.48, 0, -0.17, 0),
			UDim2.new(0.32, 0, 0.22, 0), col, z, 0.5)
		r.Rotation = tilt
		mkFrame(box, "BowKnot", UDim2.new(0.44, 0, -0.075, 0),
			UDim2.new(0.13, 0, 0.10, 0), col, z + 1, 0.5)
	end

	giftGround(0.520, 0.098)
	giftGround(0.600, 0.066)
	giftGround(0.670, 0.058)
	giftGround(0.562, 0.044)
	giftGround(0.610, 0.040)

	local giftG = mkFrame(art, "GiftGreen", UDim2.new(0.520, 0, 0.385, 0), UDim2.new(0.100, 0, 0.148, 0), GREEN, 13, 0.10)
	outline(giftG, INK, 2)
	mkFrame(giftG, "RibbonV", UDim2.new(0.42, 0, 0, 0), UDim2.new(0.16, 0, 1, 0), GOLD, 14)
	mkFrame(giftG, "RibbonH", UDim2.new(0, 0, 0.43, 0), UDim2.new(1, 0, 0.15, 0), GOLD, 14)
	ribbonDetail(giftG, GOLD_D, GOLD, 15)
	giftBow(giftG, GOLD, 16, 28)

	local giftB = mkFrame(art, "GiftBlue", UDim2.new(0.600, 0, 0.415, 0), UDim2.new(0.068, 0, 0.118, 0), BLUE, 14, 0.10)
	outline(giftB, INK, 2)
	mkFrame(giftB, "RibbonV", UDim2.new(0.42, 0, 0, 0), UDim2.new(0.16, 0, 1, 0), WHITE, 15)
	mkFrame(giftB, "RibbonH", UDim2.new(0, 0, 0.43, 0), UDim2.new(1, 0, 0.15, 0), WHITE, 15)
	ribbonDetail(giftB, Color3.fromRGB(196, 216, 244), WHITE, 16)
	giftBow(giftB, WHITE, 17, 24)

	local giftR = mkFrame(art, "GiftRed", UDim2.new(0.670, 0, 0.441, 0), UDim2.new(0.060, 0, 0.092, 0), RED_L, 16, 0.12)
	outline(giftR, INK, 2)
	mkFrame(giftR, "RibbonV", UDim2.new(0.43, 0, 0, 0), UDim2.new(0.14, 0, 1, 0), WHITE, 17)
	mkFrame(giftR, "RibbonH", UDim2.new(0, 0, 0.43, 0), UDim2.new(1, 0, 0.14, 0), WHITE, 17)
	ribbonDetail(giftR, Color3.fromRGB(206, 222, 246), WHITE, 18)
	giftBow(giftR, WHITE, 19, 22)

	local giftGold = mkFrame(art, "GiftGold", UDim2.new(0.562, 0, 0.463, 0), UDim2.new(0.046, 0, 0.070, 0), GOLD, 18, 0.12)
	outline(giftGold, INK, 2)
	mkFrame(giftGold, "RibbonV", UDim2.new(0.42, 0, 0, 0), UDim2.new(0.16, 0, 1, 0), RED, 19)
	mkFrame(giftGold, "RibbonH", UDim2.new(0, 0, 0.43, 0), UDim2.new(1, 0, 0.15, 0), RED, 19)
	ribbonDetail(giftGold, RED_D, RED, 20)
	giftBow(giftGold, RED, 21, 26)

	local giftViolet = mkFrame(art, "GiftViolet", UDim2.new(0.610, 0, 0.448, 0), UDim2.new(0.042, 0, 0.085, 0), Color3.fromRGB(150, 96, 190), 19, 0.12)
	outline(giftViolet, INK, 2)
	mkFrame(giftViolet, "RibbonV", UDim2.new(0.42, 0, 0, 0), UDim2.new(0.16, 0, 1, 0), WHITE, 20)
	mkFrame(giftViolet, "RibbonH", UDim2.new(0, 0, 0.44, 0), UDim2.new(1, 0, 0.13, 0), WHITE, 20)
	ribbonDetail(giftViolet, Color3.fromRGB(196, 216, 244), WHITE, 21)
	giftBow(giftViolet, WHITE, 22, 24)

	local reinA, reinB = {}, {}
	local reinGroups = { reinA, reinB }
	local function reinRing(tag, x, y, col, z, sz)
		local r = mkFrame(art, tag, UDim2.new(x, 0, y, 0),
			UDim2.new(0, sz, 0, sz), col, z, 0.5)
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		mkFrame(r, "In", UDim2.new(0.22, 0, 0.22, 0),
			UDim2.new(0.56, 0, 0.56, 0), GOLD_D, z + 1, 0.5)
		mkFrame(r, "Hi", UDim2.new(0.20, 0, 0.16, 0),
			UDim2.new(0.30, 0, 0.26, 0), WHITE, z + 2, 0.5, 0.45)
		return r
	end
	local function makeRein(grp, tag, x0, y0, x1, y1, sag, color, thick, z)
		local N = 12
		for i = 1, N do
			local u, v = (i - 1) / N, i / N
			local function pt(t)
				return x0 + (x1 - x0) * t,
					y0 + (y1 - y0) * t + math.sin(math.pi * t) * sag
			end
			local ax, ay = pt(u)
			local bx, by = pt(v)
			local wpx = math.sqrt(((bx - ax) * CONFIG.SLEIGH_W) ^ 2
				+ ((by - ay) * CONFIG.SLEIGH_H) ^ 2) + 2
			local ang = math.deg(math.atan2((by - ay) * CONFIG.SLEIGH_H,
				(bx - ax) * CONFIG.SLEIGH_W))
			local cx, cy = (ax + bx) / 2, (ay + by) / 2
			local seg = mkFrame(art, tag .. i, UDim2.new(cx, 0, cy, 0),
				UDim2.new(0, wpx, 0, thick), color, z, 0.5)
			seg.AnchorPoint = Vector2.new(0.5, 0.5)
			seg.Rotation = ang
			table.insert(grp, {
				obj = seg, x = cx, y = cy, rot = ang,
				w = math.sin(math.pi * (u + v) * 0.5),
			})
		end
		reinRing(tag .. "Hand", x0, y0, color, z + 1, 15)
		local clasp = reinRing(tag .. "Clasp", x1, y1, color, z + 1, 19)
		mkFrame(clasp, "Knot", UDim2.new(0.30, 0, 0.76, 0),
			UDim2.new(0.40, 0, 0.52, 0), GOLD_D, z + 2, 0.5)
	end
	makeRein(reinA, "ReinA", 0.566, 0.448, 1.128, 0.470, 0.040, GOLD, 3, 21)
	makeRein(reinB, "ReinB", 0.578, 0.464, 0.906, 0.506, 0.030, GOLD_D, 3, 20)

	mkFrame(art, "BootL", UDim2.new(0.398, 0, 0.478, 0), UDim2.new(0.078, 0, 0.058, 0), BLACK, 13, 0.35)
	mkFrame(art, "BootR", UDim2.new(0.492, 0, 0.478, 0), UDim2.new(0.078, 0, 0.058, 0), BLACK, 13, 0.35)
	mkFrame(art, "LegL", UDim2.new(0.405, 0, 0.430, 0), UDim2.new(0.068, 0, 0.070, 0), RED_D, 12, 0.30)
	mkFrame(art, "LegR", UDim2.new(0.498, 0, 0.430, 0), UDim2.new(0.068, 0, 0.070, 0), RED_D, 12, 0.30)

	local coat = mkFrame(art, "Coat", UDim2.new(0.382, 0, 0.272, 0), UDim2.new(0.205, 0, 0.230, 0), RED, 14, 0.46)
	outline(coat, INK, 2)
	mkFrame(art, "CoatShade", UDim2.new(0.382, 0, 0.400, 0), UDim2.new(0.205, 0, 0.102, 0), RED_D, 15, 0.45, 0.45)
	mkFrame(art, "CoatHi", UDim2.new(0.398, 0, 0.282, 0), UDim2.new(0.052, 0, 0.195, 0), RED_L, 15, 0.45, 0.55)
	mkFrame(art, "Collar", UDim2.new(0.372, 0, 0.250, 0), UDim2.new(0.225, 0, 0.052, 0), WHITE, 16, 0.5)
	mkFrame(art, "CollarHi", UDim2.new(0.372, 0, 0.248, 0), UDim2.new(0.225, 0, 0.016, 0), FUR, 17, 0.5)
	mkFrame(art, "Belt", UDim2.new(0.382, 0, 0.412, 0), UDim2.new(0.205, 0, 0.048, 0), BLACK, 17, 0.20)
	local buckle = mkFrame(art, "Buckle", UDim2.new(0.462, 0, 0.405, 0), UDim2.new(0.052, 0, 0.062, 0), GOLD, 18, 0.16)
	outline(buckle, GOLD_D, 2)
	mkFrame(art, "BuckleIn", UDim2.new(0.472, 0, 0.415, 0), UDim2.new(0.032, 0, 0.042, 0), BLACK, 19, 0.16)
	mkFrame(art, "Button1", UDim2.new(0.475, 0, 0.330, 0), UDim2.new(0.018, 0, 0.018, 0), GOLD, 18, 0.5)
	mkFrame(art, "Button2", UDim2.new(0.475, 0, 0.372, 0), UDim2.new(0.018, 0, 0.018, 0), GOLD, 18, 0.5)

	local armRest = mkFrame(art, "ArmRest", UDim2.new(0.566, 0, 0.300, 0),
		UDim2.new(0.058, 0, 0.190, 0), RED, 15, 0.38)
	armRest.AnchorPoint = Vector2.new(0.5, 0.06)
	armRest.Rotation = -12 * DIR
	mkFrame(armRest, "Cuff", UDim2.new(-0.10, 0, 0.76, 0), UDim2.new(1.20, 0, 0.20, 0), WHITE, 16, 0.5)
	local gloveRest = mkFrame(armRest, "Glove", UDim2.new(-0.24, 0, 0.86, 0),
		UDim2.new(1.48, 0, 0.42, 0), WHITE, 17, 0.5)
	mkFrame(gloveRest, "Thumb", UDim2.new(0.08, 0, 0.58, 0), UDim2.new(0.30, 0, 0.42, 0), WHITE, 18, 0.5)

	local arm = mkFrame(art, "ArmWave", UDim2.new(0.401, 0, 0.300, 0),
		UDim2.new(0.058, 0, 0.190, 0), RED, 15, 0.38)
	arm.AnchorPoint = Vector2.new(0.5, 0.06)
	arm.Rotation = 16 * DIR
	mkFrame(arm, "Cuff", UDim2.new(-0.10, 0, 0.76, 0), UDim2.new(1.20, 0, 0.20, 0), WHITE, 16, 0.5)
	local glove = mkFrame(arm, "Glove", UDim2.new(-0.24, 0, 0.86, 0),
		UDim2.new(1.48, 0, 0.42, 0), WHITE, 17, 0.5)
	mkFrame(glove, "Thumb", UDim2.new(0.08, 0, 0.58, 0), UDim2.new(0.30, 0, 0.42, 0), WHITE, 18, 0.5)

	local head = mkFrame(art, "Head", UDim2.new(0.5 - 0.022 * DIR, 0, 0.20, 0),
		UDim2.new(1, 0, 1, 0), WHITE, 18, nil, 1)
	head.AnchorPoint = Vector2.new(0.5, 0.20)
	head.Rotation = -20 * DIR
	local headScale = Instance.new("UIScale")
	headScale.Scale = 0.80
	headScale.Parent = head

	local face = mkFrame(head, "Face", UDim2.new(0.422, 0, 0.112, 0), UDim2.new(0.170, 0, 0.170, 0), SKIN, 18, 0.5)
	outline(face, INK, 2)
	mkFrame(head, "FaceShade", UDim2.new(0.422, 0, 0.208, 0), UDim2.new(0.170, 0, 0.074, 0), SKIN_D, 19, 0.5, 0.45)
	local ear = mkFrame(head, "Ear", UDim2.new(0.406, 0, 0.172, 0), UDim2.new(0.036, 0, 0.056, 0), SKIN, 19, 0.5)
	mkFrame(ear, "EarIn", UDim2.new(0.28, 0, 0.22, 0), UDim2.new(0.44, 0, 0.56, 0), SKIN_D, 20, 0.5, 0.5)

	local cheekL = mkFrame(head, "CheekL", UDim2.new(0.442, 0, 0.202, 0), UDim2.new(0.038, 0, 0.026, 0), PINK, 20, 0.5, 0.55)
	local cheekR = mkFrame(head, "CheekR", UDim2.new(0.536, 0, 0.202, 0), UDim2.new(0.038, 0, 0.026, 0), PINK, 20, 0.5, 0.55)
	local nose = mkFrame(head, "Nose", UDim2.new(0.490, 0, 0.184, 0), UDim2.new(0.050, 0, 0.052, 0), Color3.fromRGB(238, 120, 110), 21, 0.5)
	local noseHi = mkFrame(head, "NoseHi", UDim2.new(0.497, 0, 0.190, 0), UDim2.new(0.014, 0, 0.013, 0), WHITE, 22, 0.5, 0.35)
	local browL = mkFrame(head, "BrowL", UDim2.new(0.446, 0, 0.150, 0), UDim2.new(0.044, 0, 0.015, 0), WHITE, 21, 0.5)
	browL.Rotation = -9
	local browR = mkFrame(head, "BrowR", UDim2.new(0.525, 0, 0.150, 0), UDim2.new(0.044, 0, 0.015, 0), WHITE, 21, 0.5)
	browR.Rotation = 9

	local sideEye = mkFrame(head, "SideEye", UDim2.new(0.556, 0, 0.166, 0), UDim2.new(0.026, 0, 0.034, 0), BLACK, 22, 0.5)
	local sideHi = mkFrame(sideEye, "Hi", UDim2.new(0.22, 0, 0.16, 0), UDim2.new(0.40, 0, 0.34, 0), WHITE, 23, 0.5)
	local sideNose = mkFrame(head, "SideNose", UDim2.new(0.578, 0, 0.190, 0), UDim2.new(0.058, 0, 0.052, 0), Color3.fromRGB(238, 120, 110), 23, 0.5)
	local sideBeard = mkFrame(head, "SideBeard", UDim2.new(0.546, 0, 0.230, 0), UDim2.new(0.088, 0, 0.112, 0), WHITE, 23, 0.5)
	sideBeard.Rotation = 14
	local sideMouth = mkFrame(head, "SideMouth", UDim2.new(0.572, 0, 0.248, 0), UDim2.new(0.034, 0, 0.014, 0), Color3.fromRGB(168, 58, 62), 24, 0.5, 0.35)

	local frontL = mkFrame(head, "FrontL", UDim2.new(0.458, 0, 0.166, 0), UDim2.new(0.026, 0, 0.034, 0), BLACK, 22, 0.5, 1)
	local hiL = mkFrame(frontL, "Hi", UDim2.new(0.22, 0, 0.16, 0), UDim2.new(0.40, 0, 0.34, 0), WHITE, 23, 0.5, 1)
	local frontR = mkFrame(head, "FrontR", UDim2.new(0.532, 0, 0.166, 0), UDim2.new(0.026, 0, 0.034, 0), BLACK, 22, 0.5, 1)
	local hiR = mkFrame(frontR, "Hi", UDim2.new(0.22, 0, 0.16, 0), UDim2.new(0.40, 0, 0.34, 0), WHITE, 23, 0.5, 1)

	local beardMain = mkFrame(head, "BeardMain", UDim2.new(0.412, 0, 0.232, 0), UDim2.new(0.190, 0, 0.108, 0), WHITE, 22, 0.5, 1)
	local beardL = mkFrame(head, "BeardL", UDim2.new(0.402, 0, 0.212, 0), UDim2.new(0.062, 0, 0.092, 0), WHITE, 23, 0.5, 1)
	beardL.Rotation = -18
	local beardR = mkFrame(head, "BeardR", UDim2.new(0.550, 0, 0.212, 0), UDim2.new(0.062, 0, 0.092, 0), WHITE, 23, 0.5, 1)
	beardR.Rotation = 18
	local beardChin = mkFrame(head, "BeardChin", UDim2.new(0.452, 0, 0.298, 0), UDim2.new(0.110, 0, 0.068, 0), FUR, 23, 0.5, 1)
	local musL = mkFrame(head, "MustacheL", UDim2.new(0.452, 0, 0.222, 0), UDim2.new(0.068, 0, 0.042, 0), WHITE, 24, 0.5, 1)
	musL.Rotation = 16
	local musR = mkFrame(head, "MustacheR", UDim2.new(0.494, 0, 0.222, 0), UDim2.new(0.068, 0, 0.042, 0), WHITE, 24, 0.5, 1)
	musR.Rotation = -16
	local mouth = mkFrame(head, "Mouth", UDim2.new(0.486, 0, 0.256, 0), UDim2.new(0.044, 0, 0.016, 0), Color3.fromRGB(168, 58, 62), 25, 0.5, 1)

	local hatGroup = mkFrame(head, "HatGroup", UDim2.new(0.50, 0, 0.12, 0),
		UDim2.new(1, 0, 1, 0), WHITE, 24, nil, 1)
	hatGroup.AnchorPoint = Vector2.new(0.5, 0.12)
	hatGroup.Rotation = -6 * DIR
	local hatTip = mkFrame(hatGroup, "HatTip", UDim2.new(0.556, 0, 0.018, 0),
		UDim2.new(0.092, 0, 0.086, 0), RED, 24, 0.48)
	local hatBody = mkFrame(hatGroup, "HatBody", UDim2.new(0.406, 0, 0.038, 0),
		UDim2.new(0.198, 0, 0.108, 0), RED, 25, 0.34)
	outline(hatBody, INK, 2)
	local hatBodyHi = mkFrame(hatGroup, "HatBodyHi", UDim2.new(0.418, 0, 0.048, 0),
		UDim2.new(0.048, 0, 0.082, 0), RED_L, 26, 0.5, 0.55)
	local pom = mkFrame(hatGroup, "Pom", UDim2.new(0.622, 0, 0.012, 0),
		UDim2.new(0.074, 0, 0.074, 0), WHITE, 27, 0.5)
	outline(pom, INK, 2)
	local pomHi = mkFrame(hatGroup, "PomHi", UDim2.new(0.632, 0, 0.020, 0),
		UDim2.new(0.022, 0, 0.020, 0), WHITE, 28, 0.5, 0.4)
	local hatBrim = mkFrame(hatGroup, "HatBrim", UDim2.new(0.398, 0, 0.116, 0),
		UDim2.new(0.222, 0, 0.044, 0), WHITE, 28, 0.5)
	outline(hatBrim, INK, 1.5)
	local hatBrimHi = mkFrame(hatGroup, "HatBrimHi", UDim2.new(0.402, 0, 0.118, 0),
		UDim2.new(0.214, 0, 0.012, 0), FUR, 29, 0.5)
	hatTip.Rotation = 0

	local deerLegs, deerShins, deerBodies, deerBodyBase = {}, {}, {}, {}
	local deerHeads, deerHeadBase, deerNecks, deerNeckBase = {}, {}, {}, {}
	local deerBodySize = {}
	local function makeDeer(tag, ox, oy, sc, dim, zb)
		local BW, BH = 0.30, 0.72
		local function K(c)
			return Color3.new(math.clamp(c.R * dim, 0, 1),
				math.clamp(c.G * dim, 0, 1), math.clamp(c.B * dim, 0, 1))
		end
		local B, BD, BL = K(BROWN), K(BROWN_D), K(BROWN_L)
		local function P(name, u, v, w, h, color, z, radius, tr, parent)
			local pos = UDim2.new(ox + u * BW * sc, 0, oy + v * BH * sc, 0)
			local size = UDim2.new(w * BW * sc, 0, h * BH * sc, 0)
			return mkFrame(parent or art, tag .. name, pos, size, color, zb + z, radius, tr)
		end
		P("Tail", 0.010, 0.300, 0.080, 0.080, BL, 1, 0.5)
		P("TailTip", 0.000, 0.286, 0.048, 0.052, WHITE, 2, 0.5, 0.72)
		P("TailShade", 0.032, 0.332, 0.058, 0.042, BD, 2, 0.5, 0.5)
		local legs = {
			{ "LegFL", 0.130, 0.492, 0.082, 0.523, B, 4 },
			{ "LegFR", 0.250, 0.492, 0.082, 0.523, B, -4 },
			{ "LegBL", 0.440, 0.492, 0.082, 0.523, BD, -5 },
			{ "LegBR", 0.555, 0.492, 0.082, 0.523, BD, 4 },
		}
		for _, d in ipairs(legs) do
			P(d[1] .. "Hip", d[2] - 0.020, d[3] - 0.010, 0.122, 0.100, d[6], 8, 0.45)
			local lg = P(d[1], d[2], d[3], d[4], d[5], d[6], 3, 0.30)
			lg.Rotation = d[7]
			local kn = mkFrame(lg, "Knee", UDim2.new(-0.06, 0, 0.46, 0),
				UDim2.new(1.12, 0, 0.13, 0), d[6], 5, 0.5)
			mkFrame(kn, "KneeHi", UDim2.new(0.16, 0, 0.18, 0),
				UDim2.new(0.30, 0, 0.28, 0), BL, 6, 0.5, 0.55)
			local shin = mkFrame(lg, "Shin", UDim2.new(0.05, 0, 0.50, 0),
				UDim2.new(0.90, 0, 0.50, 0), d[6], 4, 0.30)
			mkFrame(shin, "Hoof", UDim2.new(-0.10, 0, 0.76, 0),
				UDim2.new(1.20, 0, 0.26, 0), BLACK, 5, 0.40)
			table.insert(deerLegs, lg)
			table.insert(deerShins, shin)
		end
		local body = P("Body", 0.080, 0.300, 0.520, 0.270, B, 6, 0.38)
		outline(body, INK, 2)
		local bodyGrad = Instance.new("UIGradient")
		bodyGrad.Rotation = 90
		bodyGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, BL),
			ColorSequenceKeypoint.new(0.46, B),
			ColorSequenceKeypoint.new(1.00, BD),
		})
		bodyGrad.Parent = body
		table.insert(deerBodies, body)
		table.insert(deerBodyBase, body.Position)
		P("Shade", 0.080, 0.470, 0.520, 0.100, BD, 7, 0.5, 0.45)
		P("Hi", 0.120, 0.315, 0.380, 0.055, BL, 7, 0.5, 0.50)
		P("Belly", 0.100, 0.512, 0.470, 0.048, BL, 7, 0.5, 0.32)
		for i = 1, 3 do
			P("Spot" .. i, 0.150 + i * 0.105, 0.340 + (i % 2) * 0.030,
				0.058, 0.040, BL, 7, 0.5, 0.58)
		end
		local neck = P("Neck", 0.550, 0.240, 0.140, 0.220, B, 6, 0.35)
		neck.Rotation = 22
		table.insert(deerNecks, neck)
		local dh = P("Head", 0.620, 0.135, 0.290, 0.170, B, 8, 0.38)
		table.insert(deerHeads, dh)
		table.insert(deerHeadBase, dh.Position)
		outline(dh, INK, 2)
		P("Muzzle", 0.840, 0.205, 0.170, 0.095, BL, 9, 0.5)
		P("Nose", 0.955, 0.212, 0.075, 0.075, Color3.fromRGB(239, 83, 80), 10, 0.5)
		P("NoseHi", 0.972, 0.222, 0.022, 0.022, WHITE, 11, 0.5, 0.4)
		P("Eye", 0.830, 0.168, 0.045, 0.055, BLACK, 10, 0.5)
		P("EyeHi", 0.836, 0.172, 0.014, 0.014, WHITE, 11, 0.5, 0.4)
		local de = P("Ear", 0.575, 0.135, 0.100, 0.065, BD, 9, 0.5)
		de.Rotation = -30
		P("EarIn", 0.588, 0.142, 0.062, 0.038, BL, 10, 0.5, 0.5).Rotation = -30
		local ant = {
			{ "A1", 0.660, 0.005, 0.045, 0.170, -16 },
			{ "A2", 0.615, 0.045, 0.042, 0.128, -55 },
			{ "A3", 0.700, 0.000, 0.042, 0.096, 24 },
			{ "A4", 0.855, 0.005, 0.045, 0.158, 16 },
			{ "A5", 0.900, 0.045, 0.042, 0.136, 55 },
			{ "A6", 0.855, 0.000, 0.042, 0.104, -24 },
		}
		for idx, a in ipairs(ant) do
			local bar = P(a[1], a[2], a[3], a[4], a[5], GOLD_D, 9, 0.40)
			bar.Rotation = a[6]
			if idx % 2 == 1 then
				local fk = P(a[1] .. "F", a[2] + 0.026, a[3] + a[5] * 0.55,
					0.030, a[5] * 0.52, GOLD_D, 9, 0.40)
				fk.Rotation = a[6] + ((idx % 4 == 1) and -34 or 34)
			end
		end
		P("Collar", 0.585, 0.395, 0.165, 0.042, RED, 12, 0.5)
		P("CollarHi", 0.588, 0.392, 0.155, 0.012, RED_L, 13, 0.5, 0.5)
		for i = 1, 2 do
			P("CollarStud" .. i, 0.595 + i * 0.055, 0.404, 0.016, 0.016, GOLD, 14, 0.5)
		end
		P("Ring", 0.570, 0.380, 0.070, 0.070, GOLD, 14, 0.5)
		P("RingIn", 0.582, 0.392, 0.046, 0.046, BD, 15, 0.5)
		P("Knot", 0.600, 0.432, 0.034, 0.060, GOLD_D, 14, 0.5)
		P("Bell", 0.645, 0.415, 0.070, 0.070, GOLD, 13, 0.5)
		P("BellSlit", 0.652, 0.462, 0.056, 0.010, GOLD_D, 14, 0.5)
		P("BellClapper", 0.672, 0.478, 0.018, 0.018, GOLD_D, 14, 0.5)
		P("BellHi", 0.658, 0.425, 0.022, 0.022, WHITE, 14, 0.5, 0.4)
	end
	makeDeer("Rear", 0.762, 0.276, 0.84, 0.72, 34)
	makeDeer("Lead", 0.957, 0.196, 1.00, 1.00, 52)

	local sideOnly = { sideEye, sideNose, sideBeard, sideMouth }
	local frontOnly = {
		{ frontL, 0 }, { hiL, 0 }, { frontR, 0 }, { hiR, 0 },
		{ cheekL, 0.55 }, { cheekR, 0.55 }, { nose, 0 }, { noseHi, 0.35 },
		{ browL, 0 }, { browR, 0 }, { beardMain, 0 }, { beardL, 0 },
		{ beardR, 0 }, { beardChin, 0 }, { musL, 0 }, { musR, 0 }, { mouth, 0.35 },
	}

	if DIR == -1 then
		for _, c in ipairs(art:GetDescendants()) do
			if c:IsA("GuiObject") and c.Size.X.Scale < 0.99 then
				local p, s = c.Position, c.Size
				if c.AnchorPoint.X == 0.5 then
					c.Position = UDim2.new(1 - p.X.Scale, -p.X.Offset,
						p.Y.Scale, p.Y.Offset)
				else
					c.Position = UDim2.new(1 - p.X.Scale - s.X.Scale,
						-p.X.Offset - s.X.Offset, p.Y.Scale, p.Y.Offset)
				end
				c.Rotation = -c.Rotation
			end
		end
	end

	for i = 1, #deerBodies do
		deerBodyBase[i] = deerBodies[i].Position
		deerHeadBase[i] = deerHeads[i].Position
		deerNeckBase[i] = deerNecks[i].Rotation
		deerBodySize[i] = deerBodies[i].Size
	end
	for _, rg in ipairs(reinGroups) do
		for _, sg in ipairs(rg) do
			sg.rot = sg.obj.Rotation
		end
	end

	local hatParts = { hatGroup, hatBody, hatBodyHi, hatTip, pom, pomHi, hatBrim, hatBrimHi }
	local hatSide = {}
	for _, o in ipairs(hatParts) do
		hatSide[o] = { p = o.Position, s = o.Size, r = o.Rotation }
	end
	local function hatItems(front, dur)
		local items = {}
		local function add(o, dx, dy, dw, dh, dr)
			local b = hatSide[o]
			local props = {
				Position = UDim2.new(b.p.X.Scale + dx, b.p.X.Offset, b.p.Y.Scale + dy, b.p.Y.Offset),
				Size = UDim2.new(b.s.X.Scale + dw, b.s.X.Offset, b.s.Y.Scale + dh, b.s.Y.Offset),
			}
			if dr then props.Rotation = b.r + dr end
			table.insert(items, { o, TI(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), props })
		end
		if front then
			add(hatGroup, 0, 0, 0, 0, 6 * DIR)
			add(hatBody, 0.006 * DIR, -0.005, -0.004, 0.004)
			add(hatBodyHi, 0.006 * DIR, -0.005, 0, 0.004)
			add(hatTip, -0.038 * DIR, -0.012, -0.004, 0.006, -18 * DIR)
			add(pom, -0.062 * DIR, -0.010, 0.004, 0.004)
			add(pomHi, -0.062 * DIR, -0.010, 0, 0)
			add(hatBrim, 0.006 * DIR, -0.002, -0.012, 0.004)
			add(hatBrimHi, 0.006 * DIR, -0.002, -0.010, 0)
		else
			for _, o in ipairs(hatParts) do
				local b = hatSide[o]
				table.insert(items, { o, TI(dur, Enum.EasingStyle.Sine), {
					Position = b.p, Size = b.s, Rotation = b.r,
				} })
			end
		end
		return items
	end

	local torsoNames = {
		"Coat", "CoatShade", "CoatHi", "Collar", "CollarHi", "Belt", "Buckle",
		"BuckleIn", "Button1", "Button2", "LegL", "LegR", "BootL", "BootR",
	}
	local torsoParts, torsoBase = {}, {}
	for _, n in ipairs(torsoNames) do
		local c = art:FindFirstChild(n)
		if c then
			table.insert(torsoParts, c)
			torsoBase[c] = { p = c.Position, r = c.Rotation }
		end
	end
	local function torsoItems(front, dur)
		local items = {}
		for _, o in ipairs(torsoParts) do
			local b = torsoBase[o]
			if front then
				table.insert(items, { o, TI(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Position = UDim2.new(b.p.X.Scale + 0.010 * DIR, b.p.X.Offset,
						b.p.Y.Scale - 0.005, b.p.Y.Offset),
					Rotation = b.r + 3.5 * DIR,
				} })
			else
				table.insert(items, { o, TI(dur, Enum.EasingStyle.Sine), {
					Position = b.p, Rotation = b.r,
				} })
			end
		end
		return items
	end

	local breathParts, breathBase = {}, {}
	for _, n in ipairs({ "Coat", "CoatShade", "CoatHi", "Belt" }) do
		local c = art:FindFirstChild(n)
		if c then
			table.insert(breathParts, c)
			breathBase[c] = c.Size
		end
	end
	task.spawn(function()
		local up = TI(0.62, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local dn = TI(0.62, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		while running and not stopped do
			local a, b = {}, {}
			for _, o in ipairs(breathParts) do
				local s = breathBase[o]
				table.insert(a, { o, up, {
					Size = UDim2.new(s.X.Scale, s.X.Offset, s.Y.Scale + 0.006, s.Y.Offset),
				} })
				table.insert(b, { o, dn, { Size = s } })
			end
			playAll(a)
			if not running or stopped then break end
			playAll(b)
		end
	end)

	for _, o in ipairs(sideOnly) do o.BackgroundTransparency = 0 end
	for _, it in ipairs(frontOnly) do it[1].BackgroundTransparency = 1 end

	local legBase = {}
	for i, l in ipairs(deerLegs) do legBase[i] = l.Rotation end
	local legsMoving = true
	local dropGift, dropScale = nil, nil
	local dropParts = {}
	local dropLanded = false
	local fading = false

	local bubble = mkFrame(sleigh, "Bubble", UDim2.new(0.5, 0, 0, -34),
		UDim2.new(0, 300, 0, 82), WHITE, 24, 0.22)
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	outline(bubble, Color3.fromRGB(210, 220, 240), 2)
	local tail = mkFrame(bubble, "Tail", UDim2.new(0.5 - 0.055 * DIR, 0, 1, -5),
		UDim2.new(0, 21, 0, 21), WHITE, 23, 0)
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Rotation = 45
	local tailTip = mkFrame(bubble, "TailTip", UDim2.new(0.5 - 0.072 * DIR, 0, 1, 5),
		UDim2.new(0, 13, 0, 13), WHITE, 23, 0)
	tailTip.AnchorPoint = Vector2.new(0.5, 0.5)
	tailTip.Rotation = 45
	local bubbleText = mkText(bubble, "Text", UDim2.new(0.05, 0, 0.10, 0),
		UDim2.new(0.90, 0, 0.80, 0), CONFIG.GREETING, RED, 25, WHITE)
	bubbleText.TextTransparency = 0
	local bubScale = Instance.new("UIScale")
	bubScale.Scale = 0
	bubScale.Parent = bubble

	local title = mkText(camera, "Title", UDim2.new(0.08, 0, 0.040, 0),
		UDim2.new(0.84, 0, 0.108, 0), CONFIG.TITLE, Color3.fromRGB(255, 226, 142), 26)
	local subtitle = mkText(camera, "Subtitle", UDim2.new(0.20, 0, 0.186, 0),
		UDim2.new(0.60, 0, 0.032, 0), CONFIG.SUBTITLE, Color3.fromRGB(214, 230, 255), 26)
	subtitle.Font = Enum.Font.Gotham

	local introCover = mkFrame(root, "IntroCover", UDim2.new(-0.05, 0, -0.05, 0),
		UDim2.new(1.1, 0, 1.1, 0), Color3.fromRGB(3, 6, 18), 28)

	local SoundService = game:GetService("SoundService")
	local function newSound(id, vol, speed, looped)
		if not CONFIG.SOUND.ENABLED or id == "" then return nil end
		local o
		local ok = pcall(function()
			o = Instance.new("Sound")
			o.SoundId = id
			o.Volume = (vol or 0.5) * CONFIG.SOUND.MASTER
			o.PlaybackSpeed = speed or 1
			o.Looped = looped or false
			o.Parent = SoundService
		end)
		if not ok or not o then return nil end
		soundPool[#soundPool + 1] = o
		ourSounds[o] = true
		return o
	end
	local bgmBaseVol, duckCount = 0, 0
	local function setBgmVol(v, dur)
		if not bgm then return end
		pcall(function()
			if dur and dur > 0 then
				TweenService:Create(bgm, TI(dur, Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut), { Volume = v }):Play()
			else
				bgm.Volume = v
			end
		end)
	end
	local function duckBgm()
		duckCount = duckCount + 1
		if duckCount == 1 then setBgmVol(bgmBaseVol * 0.30, 0.12) end
	end
	local function unduckBgm()
		duckCount = math.max(0, duckCount - 1)
		if duckCount == 0 and not fading then setBgmVol(bgmBaseVol, 0.30) end
	end
	local function sfx(key, vol, speed, delay, life)
		if not CONFIG.SOUND.ENABLED then return end
		local id = CONFIG.SOUND[key]
		if not id or id == "" then return end
		local duck = key == "LAUGH" or key == "OUT" or key == "GIFT"
		task.spawn(function()
			if delay and delay > 0 then task.wait(delay) end
			if not running or stopped then return end
			local o = newSound(id, vol, speed, false)
			if not o then return end
			if duck then duckBgm() end
			pcall(function() o:Play() end)
			task.delay(life or 6.5, function()
				pcall(function() o:Stop() end)
				pcall(function() o:Destroy() end)
				if duck then unduckBgm() end
			end)
		end)
	end
	local audioDir = CONFIG.AUDIO_DIR
	local fallbackDir = CONFIG.AUDIO_FALLBACK_DIR
	local function validWav(s)
		return type(s) == "string" and #s > 1000
			and string.sub(s, 1, 4) == "RIFF" and string.sub(s, 9, 12) == "WAVE"
	end
	local function assetPath(d, file) return d .. "/" .. file end
	local function readCached(p)
		if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
		local ok, s = pcall(function() return isfile(p) and readfile(p) or nil end)
		return ok and validWav(s) and s or nil
	end
	local function ensureFolder(d)
		if type(isfolder) == "function" and type(makefolder) == "function" then
			pcall(function() if not isfolder(d) then makefolder(d) end end)
		end
	end
	local function writeTo(p, body)
		if type(writefile) ~= "function" then return false end
		local ok = pcall(function() writefile(p, body) end)
		return ok
	end
	local function toAsset(p)
		if type(getcustomasset) ~= "function" then return nil end
		local ok, id = pcall(function() return getcustomasset(p) end)
		return ok and id and id ~= "" and id or nil
	end
	local function fetch(url)
		for i = 1, 3 do
			local body
			if type(request) == "function" then
				pcall(function()
					local r = request({ Url = url, Method = "GET" })
					if r and r.Body then body = r.Body end
				end)
			end
			if not validWav(body) and type(http_request) == "function" then
				pcall(function()
					local r = http_request({ Url = url, Method = "GET" })
					if r and r.Body then body = r.Body end
				end)
			end
			if not validWav(body) then
				pcall(function() body = game:HttpGet(url, true) end)
			end
			if validWav(body) then return body end
			if stopped then return nil end
			task.wait(0.15)
		end
		return nil
	end
	if CONFIG.SOUND.ENABLED then
		ensureFolder(audioDir)
		local pending, finished = 0, 0
		for key, file in pairs(CONFIG.LOCAL_AUDIO) do
			local url = CONFIG.REMOTE[key]
			if url then
				pending = pending + 1
				task.spawn(function()
					local mainPath = assetPath(audioDir, file)
					local body = readCached(mainPath)
					if not body then
						body = fetch(url)
						if body then writeTo(mainPath, body) end
					end
					local id = body and toAsset(mainPath) or nil
					if not id and body then
						ensureFolder(fallbackDir)
						local alt = assetPath(fallbackDir, file)
						if writeTo(alt, body) then id = toAsset(alt) end
					end
					if not id and readCached(file) then id = toAsset(file) end
					if id and not stopped then
						CONFIG.SOUND[key] = id
						if key == "LAUGH" then localLaughFull = true end
					end
					finished = finished + 1
				end)
			end
		end
		local waited = 0
		while finished < pending and waited < CONFIG.AUDIO_WAIT do
			task.wait(0.05)
			waited = waited + 0.05
		end
	end
	pcall(muteGameAudio, true)
	if CONFIG.SOUND.ENABLED and CONFIG.SOUND.BGM ~= "" then
		bgm = newSound(CONFIG.SOUND.BGM, 0.45, 1, true)
		if bgm then bgmBaseVol = bgm.Volume end
	end
	if CONFIG.SOUND.ENABLED and CONFIG.SOUND.LAUGH ~= "" then
		newSound(CONFIG.SOUND.LAUGH, 0, 1, false)
	end

	local startX = DIR == 1 and -0.38 or 1.38
	local midX = 0.5
	local endX = DIR == 1 and 1.45 or -0.45
	local baseY = 0.635
	sleigh.Position = UDim2.new(startX, 0, baseY, 0)
	bob.Rotation = -5 * DIR

	task.spawn(function()
		local up = TI(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local dn = TI(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		while running and not stopped do
			play(bob, up, { Position = UDim2.new(0, 0, -0.050, 0) })
			play(bob, dn, { Position = UDim2.new(0, 0, 0, 0) })
		end
	end)

	task.spawn(function()
		local i1 = TI(0.19, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local i2 = TI(0.19, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local br1 = TI(0.62, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		local br2 = TI(0.62, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		while running and not stopped do
			local a, b = {}, {}
			if not legsMoving then
				for j, bd in ipairs(deerBodies) do
					local bs = deerBodySize[j]
					table.insert(a, { bd, br1, {
						Size = UDim2.new(bs.X.Scale, bs.X.Offset, bs.Y.Scale + 0.008, bs.Y.Offset),
					} })
					table.insert(b, { bd, br2, { Size = bs } })
					local ph = deerHeadBase[j]
					table.insert(a, { deerHeads[j], br1, {
						Position = UDim2.new(ph.X.Scale, ph.X.Offset, ph.Y.Scale - 0.003, ph.Y.Offset),
					} })
					table.insert(b, { deerHeads[j], br2, { Position = ph } })
				end
				for _, rg in ipairs(reinGroups) do
					for _, s in ipairs(rg) do
						local cx = s.obj.Position.X.Scale
						table.insert(a, { s.obj, br1, {
							Position = UDim2.new(cx, 0, s.y - 0.002 * s.w, 0),
						} })
						table.insert(b, { s.obj, br2, {
							Position = UDim2.new(cx, 0, s.y, 0),
						} })
					end
				end
				playAll(a)
				if not running or stopped then break end
				playAll(b)
			else
				for i, l in ipairs(deerLegs) do
					local d = (i % 2 == 0) and 9 or -9
					local rest = (i % 2 == 0) and 5 or -5
					table.insert(a, { l, i1, { Rotation = legBase[i] + d } })
					table.insert(a, { deerShins[i], i1, { Rotation = -d * 0.85 } })
					table.insert(b, { l, i2, { Rotation = legBase[i] } })
					table.insert(b, { deerShins[i], i2, { Rotation = rest } })
				end
				for j, bd in ipairs(deerBodies) do
					local pb = deerBodyBase[j]
					local lift = (j % 2 == 0) and -0.010 or -0.006
					table.insert(a, { bd, i1, {
						Position = UDim2.new(pb.X.Scale, pb.X.Offset, pb.Y.Scale + lift, pb.Y.Offset),
						Rotation = (j % 2 == 0) and 1.8 or -1.8,
					} })
					table.insert(b, { bd, i2, { Position = pb, Rotation = 0 } })
					local ph = deerHeadBase[j]
					table.insert(a, { deerHeads[j], i1, {
						Position = UDim2.new(ph.X.Scale, ph.X.Offset, ph.Y.Scale - 0.006, ph.Y.Offset),
						Rotation = 2.2,
					} })
					table.insert(b, { deerHeads[j], i2, { Position = ph, Rotation = 0 } })
					table.insert(a, { deerNecks[j], i1, { Rotation = deerNeckBase[j] + 2.5 } })
					table.insert(b, { deerNecks[j], i2, { Rotation = deerNeckBase[j] } })
				end
				for _, rg in ipairs(reinGroups) do
					for _, s in ipairs(rg) do
						local cx = s.obj.Position.X.Scale
						table.insert(a, { s.obj, i1, {
							Position = UDim2.new(cx, 0, s.y - 0.007 * s.w, 0),
							Rotation = s.rot + 1.4 * s.w,
						} })
						table.insert(b, { s.obj, i2, {
							Position = UDim2.new(cx, 0, s.y, 0),
							Rotation = s.rot,
						} })
					end
				end
				playAll(a)
				playAll(b)
			end
		end
	end)

	local shakeUntil, shakeAmp = 0, 0
	local t0 = os.clock()
	hbConn = RunService.Heartbeat:Connect(function(dt)
		if not running or stopped then return end
		muteTimer = muteTimer + dt
		if muteTimer >= 0.30 then
			muteTimer = 0
			pcall(muteGameAudio, false)
		end
		sweepTimer = sweepTimer + dt
		if sweepTimer >= 1.20 then
			sweepTimer = 0
			pcall(muteGameAudio, true)
		end
		local t = os.clock() - t0
		for _, f in ipairs(flakes) do
			local p = f.obj.Position
			local ny = p.Y.Scale + f.speed * dt
			local nx = p.X.Scale + math.sin(t * 0.9 + f.phase) * f.sway * dt
			if ny > 1.06 then ny, nx = -0.06, math.random() end
			f.obj.Position = UDim2.new(nx, 0, ny, 0)
		end
		if not fading then
			for _, s in ipairs(stars) do
				s.obj.BackgroundTransparency = s.base + s.amp
					* (0.5 + 0.5 * math.sin(t * s.speed + s.phase))
			end
			for _, l in ipairs(treeLights) do
				l.obj.BackgroundTransparency = l.base + l.amp
					* (0.5 + 0.5 * math.sin(t * 2.1 + l.phase))
			end
		end
		local left = shakeUntil - os.clock()
		if left > 0 then
			local a = shakeAmp * (left / 0.38)
			camera.Position = UDim2.new(0.5 + math.sin(t * 74) * a, 0,
				0.5 + math.cos(t * 61) * a * 0.6, 0)
		elseif camera.Position.X.Scale ~= 0.5 then
			camera.Position = UDim2.new(0.5, 0, 0.5, 0)
		end
		shadow.Size = UDim2.new(0.52 - (bob.Position.Y.Scale * -0.9), 0, 0.055, 0)
	end)

	local entrySpraying = false
	local function spawnEntrySnowSpray()
		task.spawn(function()
			while running and not stopped and entrySpraying do
				for i = 1, 2 do
					if not running or stopped then break end
					local sz = 3 + math.random(0, 4)
					local sx = 0.05 + math.random(0, 28) / 100
					local sy = 0.852 + math.random(0, 10) / 100
					local d = mkFrame(bob, "EntrySnow" .. tostring(math.random(1, 99999)),
						UDim2.new(sx, 0, sy, 0), UDim2.new(0, sz, 0, sz),
						WHITE, 12, 0.5, 0.10)
					local tw = TweenService:Create(d,
						TI(0.42 + math.random(0, 22) / 100,
							Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							Position = UDim2.new(sx - DIR * (0.10 + math.random(0, 15) / 100), 0,
								sy + 0.030 + math.random(0, 12) / 100, 0),
							BackgroundTransparency = 1,
						})
					tw:Play()
					task.delay(0.78, function()
						pcall(function() d:Destroy() end)
					end)
				end
				task.wait(0.055)
			end
		end)
	end

	local function spawnSnowSpray()
		task.spawn(function()
			if not running or stopped then return end
			local dots, tw = {}, {}
			for i = 1, 12 do
				local sz = 4 + (i % 4) * 2
				local d = mkFrame(camera, "SnowSpray" .. i,
					UDim2.new(sleigh.Position.X.Scale - DIR * 0.16, 0,
						0.808 + (i % 5) * 0.012, 0),
					UDim2.new(0, sz, 0, sz), WHITE, 9, 0.5, 0.18)
				dots[i] = d
				table.insert(tw, { d, TI(0.52 + (i % 3) * 0.06,
					Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(d.Position.X.Scale - DIR * (0.12 + (i % 4) * 0.035), 0,
						d.Position.Y.Scale - 0.030 - (i % 3) * 0.014, 0),
					BackgroundTransparency = 1,
				} })
			end
			playAll(tw)
			for _, d in ipairs(dots) do pcall(function() d:Destroy() end) end
		end)
	end

	local function spawnSpeedLines()
		task.spawn(function()
			if not running or stopped then return end
			local lines, info = {}, TI(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			for i = 1, 7 do
				local ln = mkFrame(camera, "SpeedLine" .. i,
					UDim2.new(sleigh.Position.X.Scale - DIR * (0.08 + i * 0.012), 0,
						0.48 + (i - 4) * 0.045, 0),
					UDim2.new(0.16, 0, 0, 2), WHITE, 7, 0.5, 0.15)
				lines[i] = ln
				TweenService:Create(ln, info, {
					Position = UDim2.new(ln.Position.X.Scale - DIR * 0.30, 0, ln.Position.Y.Scale, 0),
					BackgroundTransparency = 1,
				}):Play()
			end
			task.wait(0.36)
			for _, ln in ipairs(lines) do pcall(function() ln:Destroy() end) end
		end)
	end

	local function spawnAfterimages()
		task.spawn(function()
			if not running or stopped then return end
			local ghosts, info = {}, TI(0.30, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			for i = 1, 3 do
				local g = mkFrame(camera, "Afterimage" .. i,
					UDim2.new(sleigh.Position.X.Scale - DIR * (0.04 * i), 0, baseY + 0.01, 0),
					UDim2.new(0.16, 0, 0.030, 0), GLOW, 7, 0.5, 0.62 - i * 0.10)
				g.AnchorPoint = Vector2.new(0.5, 0.5)
				ghosts[i] = g
				TweenService:Create(g, info, {
					Size = UDim2.new(0.10, 0, 0.018, 0), BackgroundTransparency = 1,
				}):Play()
			end
			task.wait(0.32)
			for _, g in ipairs(ghosts) do pcall(function() g:Destroy() end) end
		end)
	end

	local function spawnDropGift()
		task.spawn(function()
			if not running or stopped then return end
			local sx = DIR == 1 and 0.470 or 0.530
			local sy = 0.560
			local gx = DIR == 1 and 0.665 or 0.335
			local gy = 0.838
			local g = mkFrame(camera, "DropGift", UDim2.new(sx, 0, sy, 0),
				UDim2.new(0, 118, 0, 88), RED, 20, 0.10)
			g.AnchorPoint = Vector2.new(0.5, 1)
			g.Rotation = -14 * DIR
			outline(g, INK, 2)
			dropGift = g
			dropScale = Instance.new("UIScale")
			dropScale.Scale = 0.55
			dropScale.Parent = g
			local parts = {
				mkFrame(g, "Hi", UDim2.new(0.05, 0, 0.06, 0), UDim2.new(0.90, 0, 0.09, 0), RED_L, 21, 0.5, 0.55),
				mkFrame(g, "RibbonV", UDim2.new(0.43, 0, 0, 0), UDim2.new(0.14, 0, 1, 0), GOLD, 22),
				mkFrame(g, "RibbonH", UDim2.new(0, 0, 0.44, 0), UDim2.new(1, 0, 0.13, 0), GOLD, 22),
			}
			local bl = mkFrame(g, "BowL", UDim2.new(0.24, 0, -0.20, 0), UDim2.new(0.30, 0, 0.26, 0), GOLD, 23, 0.5)
			bl.Rotation = -28
			local br = mkFrame(g, "BowR", UDim2.new(0.46, 0, -0.20, 0), UDim2.new(0.30, 0, 0.26, 0), GOLD, 23, 0.5)
			br.Rotation = 28
			parts[4], parts[5] = bl, br
			parts[6] = mkFrame(g, "Knot", UDim2.new(0.44, 0, -0.10, 0), UDim2.new(0.12, 0, 0.16, 0), GOLD_D, 24, 0.5)
			parts[7] = mkFrame(g, "Tag", UDim2.new(0.70, 0, 0.62, 0), UDim2.new(0.22, 0, 0.20, 0), WHITE, 24, 0.2)
			dropParts = {}
			for i, o in ipairs(parts) do
				dropParts[i] = { obj = o, rot = o.Rotation }
			end

			playAll({
				{ g, TI(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = UDim2.new(sx + DIR * 0.018, 0, sy - 0.028, 0), Rotation = -6 * DIR } },
				{ dropScale, TI(0.13), { Scale = 0.72 } },
			})
			if not running or stopped then return end
			playAll({
				{ g, TI(0.46, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Position = UDim2.new(gx, 0, gy, 0), Rotation = 8 * DIR } },
				{ dropScale, TI(0.46, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 } },
			})
			if not running or stopped then return end
			play(g, TI(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.new(0, 132, 0, 72) })
			play(g, TI(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = UDim2.new(0, 118, 0, 88), Rotation = 0 })
			dropLanded = true

			local puff, puffTw = {}, {}
			for i = 1, 6 do
				local p = mkFrame(camera, "SnowPuff" .. i,
					UDim2.new(gx + (i - 3.5) * 0.008, 0, gy - 0.006, 0),
					UDim2.new(0, 8, 0, 8), WHITE, 21, 0.5, 0.15)
				puff[i] = p
				table.insert(puffTw, { p, TI(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(gx + (i - 3.5) * 0.030, 0, gy - 0.046 - (i % 2) * 0.026, 0),
					BackgroundTransparency = 1 } })
			end
			playAll(puffTw)
			for _, p in ipairs(puff) do pcall(function() p:Destroy() end) end
		end)
	end

	local function fadeAllOut()
		if not running or stopped then return end
		fading = true
		local items = {}
		for _, o in ipairs(gui:GetDescendants()) do
			local props = nil
			if o:IsA("UIStroke") then
				props = { Transparency = 1 }
			elseif o:IsA("TextLabel") then
				props = { TextTransparency = 1, BackgroundTransparency = 1 }
			elseif o:IsA("Frame") or o:IsA("TextButton") then
				props = { BackgroundTransparency = 1 }
			end
			if props and o.Parent then
				table.insert(items, { o, TI(CONFIG.T_FADEOUT, Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut), props })
			end
		end
		for _, it in ipairs(items) do
			pcall(function() TweenService:Create(it[1], it[2], it[3]):Play() end)
		end
		for _, o in ipairs(soundPool) do
			pcall(function()
				TweenService:Create(o, TI(CONFIG.T_FADEOUT, Enum.EasingStyle.Sine,
					Enum.EasingDirection.InOut), { Volume = 0 }):Play()
			end)
		end
		task.wait(CONFIG.T_FADEOUT)
	end

	local function giftShakeAndOpen()
		if not running or stopped or not dropGift then return end
		local g = dropGift
		local gx, gy = g.Position.X.Scale, g.Position.Y.Scale
		for i = 1, 3 do
			play(g, TI(0.085, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{ Rotation = 9 * DIR, Position = UDim2.new(gx, 0, gy - 0.007, 0) })
			play(g, TI(0.085, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{ Rotation = -9 * DIR, Position = UDim2.new(gx, 0, gy, 0) })
		end
		play(g, TI(0.10), { Rotation = 0, Position = UDim2.new(gx, 0, gy, 0) })
		if not running or stopped then return end

		local dirs = {
			{ 0.00, -0.55, -40 }, { 0.00, -0.48, 25 }, { -0.58, 0.06, -30 },
			{ -0.42, -0.42, -65 }, { 0.42, -0.42, 65 }, { 0.00, -0.66, 0 },
			{ 0.48, 0.32, 40 },
		}
		local burst = {}
		for i, it in ipairs(dropParts) do
			local d = dirs[i] or { 0, -0.5, 0 }
			local p = it.obj.Position
			table.insert(burst, { it.obj, TI(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(p.X.Scale + d[1], p.X.Offset, p.Y.Scale + d[2], p.Y.Offset),
				Rotation = it.rot + d[3], BackgroundTransparency = 1,
			} })
		end
		for _, o in ipairs(g:GetDescendants()) do
			if o:IsA("UIStroke") then
				table.insert(burst, { o, TI(0.30), { Transparency = 1 } })
			end
		end
		table.insert(burst, { g, TI(0.16, Enum.EasingStyle.Quad),
			{ Size = UDim2.new(0, 130, 0, 76) } })
		playAll(burst)
		if not running or stopped then return end

		local ring = mkFrame(camera, "GiftRing", UDim2.new(gx, 0, gy - 0.048, 0),
			UDim2.new(0, 120, 0, 120), GOLD, 19, 0.5, 0.40)
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		local ringScale = Instance.new("UIScale")
		ringScale.Scale = 0.4
		ringScale.Parent = ring
		playAll({
			{ ringScale, TI(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 3.4 } },
			{ ring, TI(0.42), { BackgroundTransparency = 1 } },
		})
		pcall(function() ring:Destroy() end)
		if not running or stopped then return end

		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.new(gx, 0, gy - 0.0422, 0)
		g.ZIndex = 26
		g.BackgroundColor3 = GLOW
		local giftGrad = Instance.new("UIGradient")
		giftGrad.Rotation = 45
		giftGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 246, 210)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 213, 110)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(232, 86, 62)),
		})
		giftGrad.Parent = g
		local flash = mkFrame(root, "GiftFlash", UDim2.new(-0.05, 0, -0.05, 0),
			UDim2.new(1.1, 0, 1.1, 0), WHITE, 31, nil, 1)
		sfx("GIFT", 0.62, 1.0, 0, 2.20)
		playAll({
			{ dropScale, TI(0.58, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 20 } },
			{ g, TI(0.58, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Position = UDim2.new(0.5, 0, 0.5, 0), Rotation = 0 } },
		})
		if not running or stopped then return end
		task.wait(0.12)
		play(flash, TI(0.10), { BackgroundTransparency = 0.55 })
		fadeAllOut()
		pcall(function() flash:Destroy() end)
		pcall(function() g:Destroy() end)
		dropGift = nil
	end

	local function timeline()
		play(introCover, TI(CONFIG.T_FADEIN, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 })
		if bgm then pcall(function() bgm:Play() end) end

		entrySpraying = true
		spawnEntrySnowSpray()
		play(sleigh, TI(CONFIG.T_IN, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
			Position = UDim2.new(midX, 0, baseY, 0),
		})

		legsMoving = false
		entrySpraying = false
		task.spawn(function()
			playAll({
				{ title, TI(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Position = UDim2.new(0.08, 0, 0.072, 0), TextTransparency = 0 } },
				{ subtitle, TI(0.40), { TextTransparency = 0.12 } },
			})
		end)
		local settle = {
			{ bob, TI(CONFIG.T_SETTLE, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 } },
			{ camScale, TI(CONFIG.T_SETTLE, Enum.EasingStyle.Sine), { Scale = 1.08 } },
		}
		for i, l in ipairs(deerLegs) do
			table.insert(settle, { l, TI(0.28), { Rotation = legBase[i] } })
			table.insert(settle, { deerShins[i], TI(0.28),
				{ Rotation = (i % 2 == 0) and 5 or -5 } })
		end
		for j, bd in ipairs(deerBodies) do
			table.insert(settle, { bd, TI(0.28), { Position = deerBodyBase[j], Rotation = 0 } })
			table.insert(settle, { deerHeads[j], TI(0.28), { Position = deerHeadBase[j], Rotation = 0 } })
			table.insert(settle, { deerNecks[j], TI(0.28), { Rotation = deerNeckBase[j] } })
		end
		for _, rg in ipairs(reinGroups) do
			for _, s in ipairs(rg) do
				table.insert(settle, { s.obj, TI(0.28), {
					Position = UDim2.new(s.obj.Position.X.Scale, 0, s.y, 0),
					Rotation = s.rot,
				} })
			end
		end
		playAll(settle)
		play(bob, TI(0.13, Enum.EasingStyle.Quad), { Rotation = 2.6 * DIR })
		play(bob, TI(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 })

		local glowOn = {}
		for _, g in ipairs(glowLayers) do
			table.insert(glowOn, { g.obj, TI(0.30), { BackgroundTransparency = g.target } })
		end
		playAll(glowOn)

		local turn = {
			{ head, TI(CONFIG.T_TURN, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Rotation = 0, Position = UDim2.new(0.5, 0, 0.20, 0) } },
			{ headScale, TI(CONFIG.T_TURN, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 } },
		}
		for _, o in ipairs(sideOnly) do
			table.insert(turn, { o, TI(CONFIG.T_TURN * 0.7), { BackgroundTransparency = 1 } })
		end
		for _, it in ipairs(frontOnly) do
			table.insert(turn, { it[1], TI(CONFIG.T_TURN * 0.8), { BackgroundTransparency = it[2] } })
		end
		for _, it in ipairs(hatItems(true, CONFIG.T_TURN)) do table.insert(turn, it) end
		for _, it in ipairs(torsoItems(true, CONFIG.T_TURN)) do table.insert(turn, it) end
		table.insert(turn, { arm, TI(CONFIG.T_TURN, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Rotation = 12 * DIR } })
		table.insert(turn, { armRest, TI(CONFIG.T_TURN, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Rotation = -8 * DIR } })
		playAll(turn)

		task.spawn(function()
			play(bubScale, TI(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		end)
		task.spawn(function()
			for _ = 1, 2 do
				playAll({
					{ frontL, TI(0.10), { Size = UDim2.new(0.026, 0, 0.004, 0) } },
					{ frontR, TI(0.10), { Size = UDim2.new(0.026, 0, 0.004, 0) } },
					{ hiL, TI(0.10), { Size = UDim2.new(0.40, 0, 0, 0) } },
					{ hiR, TI(0.10), { Size = UDim2.new(0.40, 0, 0, 0) } },
				})
				playAll({
					{ frontL, TI(0.12, Enum.EasingStyle.Back), { Size = UDim2.new(0.026, 0, 0.034, 0) } },
					{ frontR, TI(0.12, Enum.EasingStyle.Back), { Size = UDim2.new(0.026, 0, 0.034, 0) } },
					{ hiL, TI(0.12), { Size = UDim2.new(0.40, 0, 0.34, 0) } },
					{ hiR, TI(0.12), { Size = UDim2.new(0.40, 0, 0.34, 0) } },
				})
				task.wait(0.22)
			end
		end)
		if localLaughFull then
			sfx("LAUGH", 0.56, 1, 0, 2.30)
		end
		local waveAngles = { -128, -104, -146, -112, -140, -118 }
		for _, a in ipairs(waveAngles) do
			play(arm, TI(CONFIG.T_WAVE / #waveAngles, Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut), { Rotation = a * DIR })
		end

		local glowOff = {}
		for _, g in ipairs(glowLayers) do
			table.insert(glowOff, { g.obj, TI(0.22), { BackgroundTransparency = 1 } })
		end
		table.insert(glowOff, { camScale, TI(0.25), { Scale = 1.03 } })
		local bubStroke = bubble:FindFirstChildOfClass("UIStroke")
		task.spawn(function()
			local p0 = bubble.Position
			local a = {
				{ bubble, TI(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.new(p0.X.Scale + 0.018 * DIR, 0, 0, p0.Y.Offset - 12),
				} },
				{ bubScale, TI(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.82 } },
				{ bubbleText, TI(0.20), { TextTransparency = 0.55 } },
				{ tail, TI(0.20), { BackgroundTransparency = 0.55 } },
				{ tailTip, TI(0.20), { BackgroundTransparency = 0.55 } },
			}
			if bubStroke then table.insert(a, { bubStroke, TI(0.20), { Transparency = 0.55 } }) end
			playAll(a)
			if not running or stopped then return end
			local b = {
				{ bubble, TI(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.new(p0.X.Scale + 0.055 * DIR, 0, 0, p0.Y.Offset - 46),
					BackgroundTransparency = 1,
				} },
				{ bubScale, TI(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 } },
				{ bubbleText, TI(0.26), { TextTransparency = 1 } },
				{ tail, TI(0.26), { BackgroundTransparency = 1 } },
				{ tailTip, TI(0.26), { BackgroundTransparency = 1 } },
			}
			if bubStroke then table.insert(b, { bubStroke, TI(0.26), { Transparency = 1 } }) end
			playAll(b)
		end)
		playAll(glowOff)

		play(arm, TI(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Rotation = -152 * DIR })
		play(arm, TI(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Rotation = 48 * DIR })
		spawnDropGift()
		task.spawn(function()
			play(arm, TI(0.46, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{ Rotation = 12 * DIR })
		end)
		while not dropLanded and not stopped do task.wait(0.04) end

		legsMoving = true
		sfx("OUT", 0.72, 1.0, 0, 1.95)
		spawnSpeedLines()
		spawnSnowSpray()
		spawnAfterimages()
		shakeUntil, shakeAmp = os.clock() + 0.38, 0.009
		task.spawn(function()
			local out = {
				{ title, TI(0.40), { TextTransparency = 1 } },
				{ subtitle, TI(0.40), { TextTransparency = 1 } },
			}
			for _, t in ipairs({ title, subtitle }) do
				local st = textStrokeMap[t]
				if st then table.insert(out, { st, TI(0.40), { Transparency = 1 } }) end
			end
			playAll(out)
		end)
		task.spawn(function()
			playAll({
				{ arm, TI(0.13, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
					{ Rotation = -158 * DIR } },
				{ armRest, TI(0.13, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
					{ Rotation = -100 * DIR } },
				{ art, TI(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Rotation = -11 * DIR } },
				{ head, TI(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Rotation = -30 * DIR,
						Position = UDim2.new(0.5 - 0.012 * DIR, 0, 0.20, 0) } },
			})
			if not running or stopped then return end
			playAll({
				{ arm, TI(0.46, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Rotation = -132 * DIR } },
				{ armRest, TI(0.46, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Rotation = -76 * DIR } },
				{ art, TI(0.46, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
					{ Rotation = -6 * DIR } },
				{ head, TI(0.46, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
					{ Rotation = -20 * DIR, Position = UDim2.new(0.5, 0, 0.20, 0) } },
			})
		end)
		local depart = {
			{ sleigh, TI(CONFIG.T_OUT, Enum.EasingStyle.Exponential, Enum.EasingDirection.In),
				{ Position = UDim2.new(endX, 0, baseY - 0.055, 0) } },
			{ sleighScale, TI(CONFIG.T_OUT, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Scale = 0.70 } },
			{ bob, TI(CONFIG.T_OUT, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Rotation = -9 * DIR } },
			{ headScale, TI(0.30), { Scale = 0.80 } },
		}
		for _, it in ipairs(hatItems(false, 0.35)) do table.insert(depart, it) end
		for _, it in ipairs(torsoItems(false, 0.35)) do table.insert(depart, it) end
		playAll(depart)

		task.wait(0.14)
		giftShakeAndOpen()
	end

	task.spawn(function()
		local s, e = pcall(timeline)
		if not s then warn("[XmasIntro] " .. tostring(e)) end
		stop()
	end)
end

local ok, err = pcall(main)
if not ok then
	pcall(function() game:GetService("StarterGui"):SetCore("TopbarEnabled", true) end)
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
	warn("[XmasIntro] " .. tostring(err))
end
