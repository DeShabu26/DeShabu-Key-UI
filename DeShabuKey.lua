-- DeShabu Key | jnkie key screen in the DeShabu UI (Lumina) look
--
-- Top of any script:
--   local KeyOk = loadstring(game:HttpGet("<raw DeShabuKey.lua link>"))()({
--       ScriptName = "DeShabu Key System",
--       Service = "120515",          -- jnkie service (name or ID)
--       Provider = "33868",          -- jnkie provider (name or ID): decides the Get Key link
--   })
--   if not KeyOk then return end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

local SDK_URL = "https://jnkie.com/sdk/library.lua"
local KEY_FOLDER = "DeShabuKeys"
local DEFAULT_IDENTIFIER = "1243843" -- DeShabu's jnkie user ID (public, not a secret)

local FAMILY = "rbxasset://fonts/families/BuilderSans.json"
local function font(weight) return Font.new(FAMILY, weight) end

local C = {
	purple = Color3.fromHex("#C084FC"),
	blue = Color3.fromHex("#38A8FF"),
	pink = Color3.fromHex("#F59AE6"),
	navy = Color3.fromHex("#131A35"),
	base = Color3.fromHex("#0C0A1C"),
	deep = Color3.fromHex("#140F2B"),
	edge = Color3.fromHex("#3B2F6B"),
	title = Color3.fromHex("#F4F0FF"),
	sub = Color3.fromHex("#C9BEE8"),
	desc = Color3.fromHex("#BEB5DD"),
	faint = Color3.fromHex("#8F86B5"),
	lilac = Color3.fromHex("#E4D4FF"),
	glow = Color3.fromHex("#B57BFF"),
	busy = Color3.fromHex("#7CC4FF"),
	bad = Color3.fromHex("#FF8FB3"),
	good = Color3.fromHex("#A8E77E"),
}

local ACCENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("#F59AE6")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("#C084FC")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("#8B5CF6")),
})

local MESSAGES = {
	KEY_INVALID = "Wrong key. Check it and try again.",
	KEY_EXPIRED = "This key has expired. Get a new one.",
	KEY_INVALIDATED = "This key was disabled. Get a new one.",
	ALREADY_USED = "This key was already used. Get a new one.",
	HWID_MISMATCH = "This key is linked to another device.",
	HWID_BANNED = "This device is banned from this script.",
	SERVICE_MISMATCH = "This key is for a different script.",
	SERVICE_NOT_FOUND = "Key service is unavailable. Try again later.",
	PREMIUM_REQUIRED = "This script needs a premium key.",
	RATE_LIMITTED = "Too many tries. Wait a moment.",
}

-- keys that are definitely dead: a saved copy of these gets deleted
local DEAD = {
	KEY_INVALID = true, KEY_EXPIRED = true, KEY_INVALIDATED = true,
	ALREADY_USED = true, SERVICE_MISMATCH = true, HWID_MISMATCH = true,
}

local function messageFor(code)
	code = tostring(code or "")
	if MESSAGES[code] then return MESSAGES[code] end
	if code == "http 429" then return MESSAGES.RATE_LIMITTED end
	if code == "ERROR" or code == "NETWORK" or code:match("^http") then
		return "Couldn't reach the key server. Check your connection."
	end
	return "Couldn't check the key (" .. code .. ")."
end

---------------------------------------------------------------------------
-- saved key
---------------------------------------------------------------------------

local canFiles = typeof(readfile) == "function" and typeof(writefile) == "function" and typeof(isfile) == "function"

local function keyPath(service)
	return KEY_FOLDER .. "/" .. tostring(service):gsub("[^%w_%-]", "_") .. ".txt"
end

local function loadSaved(service)
	if not canFiles then return nil end
	local ok, text = pcall(function()
		local path = keyPath(service)
		return isfile(path) and readfile(path) or nil
	end)
	if ok and type(text) == "string" and #text > 0 then return text end
	return nil
end

local function save(service, key)
	if not canFiles then return end
	pcall(function()
		if typeof(makefolder) == "function" and typeof(isfolder) == "function" and not isfolder(KEY_FOLDER) then
			makefolder(KEY_FOLDER)
		end
		writefile(keyPath(service), key)
	end)
end

local function forget(service)
	if not canFiles then return end
	pcall(function()
		local path = keyPath(service)
		if isfile(path) and typeof(delfile) == "function" then delfile(path) end
	end)
end

---------------------------------------------------------------------------
-- jnkie SDK
---------------------------------------------------------------------------

local function loadSdk(settings)
	local ok, lib = pcall(function()
		return loadstring(game:HttpGet(SDK_URL))()
	end)
	if not ok or type(lib) ~= "table" then return nil end
	lib.service = settings.Service
	lib.identifier = settings.Identifier
	lib.provider = settings.Provider
	return lib
end

local function check(sdk, key)
	local ok, res = pcall(sdk.check_key, key)
	if not ok or type(res) ~= "table" then return false, "NETWORK" end
	if res.valid == true then return true, res.message end
	return false, res.error or "UNKNOWN"
end

---------------------------------------------------------------------------
-- UI helpers
---------------------------------------------------------------------------

local function guiParent()
	if gethui then
		local hui = gethui()
		if hui then return hui end
	end
	local ok = pcall(function() return CoreGui.Name end)
	return ok and CoreGui or LocalPlayer:WaitForChild("PlayerGui")
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thick, trans)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick
	s.Transparency = trans
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function text(parent, str, size, color, weight)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = str
	l.TextSize = size
	l.TextColor3 = color
	l.FontFace = font(weight or Enum.FontWeight.Medium)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function tween(obj, t, props, style)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function glowBlob(parent, color, size, strength, layers)
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	holder.Parent = parent
	local per = 1 - (1 - strength) ^ (1 / layers)
	for i = 1, layers do
		local k = 1 - (i - 1) / layers
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(k, k)
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - per
		f.BorderSizePixel = 0
		f.Parent = holder
		corner(f, 9999)
	end
	return holder
end

---------------------------------------------------------------------------
-- key screen
---------------------------------------------------------------------------

local W, H = 400, 268
local PAD = 40

return function(settings)
	settings = type(settings) == "table" and settings or {}
	settings.Identifier = settings.Identifier or DEFAULT_IDENTIFIER
	local scriptName = tostring(settings.ScriptName or "DeShabu Script")
	local service = settings.Service

	if type(env.__DeShabuKey_Close) == "function" then pcall(env.__DeShabuKey_Close) end

	local conns = {}
	local function on(signal, fn)
		local c = signal:Connect(fn)
		table.insert(conns, c)
		return c
	end

	local result
	local done = Instance.new("BindableEvent")

	local gui = Instance.new("ScreenGui")
	gui.Name = "DeShabuKey"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = guiParent()

	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.BorderSizePixel = 0
	dim.Parent = gui

	local root = Instance.new("CanvasGroup")
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.new(0.5, 0, 0.5, 14)
	root.Size = UDim2.fromOffset(W + PAD * 2, H + PAD * 2)
	root.BackgroundTransparency = 1
	root.GroupTransparency = 1
	root.Parent = gui

	for i, thick in ipairs({ 3, 8, 14 }) do
		local g = Instance.new("Frame")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = UDim2.fromScale(0.5, 0.5)
		g.Size = UDim2.fromOffset(W, H)
		g.BackgroundTransparency = 1
		g.Parent = root
		corner(g, 18)
		stroke(g, C.glow, thick, ({ 0.72, 0.85, 0.93 })[i])
	end

	local card = Instance.new("CanvasGroup")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(W, H)
	card.BackgroundColor3 = C.base
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	card.Parent = root
	corner(card, 18)

	local blobs = {
		{ glowBlob(card, C.purple, 280, 0.42, 22), 0.18, 0.2, 0.0, 0.11 },
		{ glowBlob(card, C.blue, 230, 0.26, 20), 0.85, 0.3, 2.1, 0.09 },
		{ glowBlob(card, C.pink, 210, 0.24, 20), 0.6, 0.95, 4.2, 0.1 },
		{ glowBlob(card, C.navy, 260, 0.55, 20), 0.15, 0.95, 1.3, 0.07 },
	}

	local sheen = Instance.new("Frame")
	sheen.Size = UDim2.fromScale(1, 0.5)
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BorderSizePixel = 0
	sheen.Parent = card
	do
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(0.6, 0.985),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = sheen
	end

	local rim = Instance.new("Frame")
	rim.AnchorPoint = Vector2.new(0.5, 0.5)
	rim.Position = UDim2.fromScale(0.5, 0.5)
	rim.Size = UDim2.fromOffset(W, H)
	rim.BackgroundTransparency = 1
	rim.Parent = root
	corner(rim, 18)
	local rimStroke = stroke(rim, Color3.new(1, 1, 1), 1.2, 0.25)
	local rimGrad = Instance.new("UIGradient")
	rimGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, C.purple),
		ColorSequenceKeypoint.new(0.5, C.blue),
		ColorSequenceKeypoint.new(1, C.pink),
	})
	rimGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.5, 0.65),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	rimGrad.Parent = rimStroke

	-- header
	local title = text(card, scriptName, 22, Color3.new(1, 1, 1), Enum.FontWeight.Heavy)
	title.Position = UDim2.fromOffset(24, 20)
	title.Size = UDim2.new(1, -84, 0, 26)
	title.TextTruncate = Enum.TextTruncate.AtEnd

	local subtitle = text(card, "Key System  ·  by DeShabu", 13, C.sub, Enum.FontWeight.Medium)
	subtitle.Position = UDim2.fromOffset(24, 48)
	subtitle.Size = UDim2.new(1, -84, 0, 16)

	local close = Instance.new("TextButton")
	close.AutoButtonColor = false
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -18, 0, 20)
	close.Size = UDim2.fromOffset(30, 30)
	close.BackgroundColor3 = C.deep
	close.BackgroundTransparency = 0.5
	close.Text = "×"
	close.TextSize = 22
	close.TextColor3 = C.desc
	close.FontFace = font(Enum.FontWeight.Medium)
	close.Parent = card
	corner(close, 10)
	local closeStroke = stroke(close, C.edge, 1, 0.3)

	-- input
	local field = Instance.new("Frame")
	field.Position = UDim2.fromOffset(24, 86)
	field.Size = UDim2.new(1, -48, 0, 44)
	field.BackgroundColor3 = C.deep
	field.BackgroundTransparency = 0.3
	field.Parent = card
	corner(field, 12)
	local fieldStroke = stroke(field, C.edge, 1, 0)

	-- inner glow that breathes with each keystroke
	local fieldGlow = Instance.new("Frame")
	fieldGlow.Size = UDim2.fromScale(1, 1)
	fieldGlow.BackgroundColor3 = C.purple
	fieldGlow.BackgroundTransparency = 1
	fieldGlow.BorderSizePixel = 0
	fieldGlow.Parent = field
	corner(fieldGlow, 12)
	do
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = fieldGlow
	end

	-- the text scrolls inside this clip instead of jumping when it gets long
	local clip = Instance.new("Frame")
	clip.Position = UDim2.fromOffset(14, 0)
	clip.Size = UDim2.new(1, -28, 1, 0)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Parent = field

	local box = Instance.new("TextBox")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundTransparency = 1
	box.ClearTextOnFocus = false
	box.Text = ""
	box.PlaceholderText = ""
	box.TextColor3 = C.title
	box.TextSize = 15
	box.FontFace = font(Enum.FontWeight.Medium)
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Parent = clip

	-- own placeholder so it can glide away instead of popping
	local hint = text(clip, "Paste your key here", 15, C.faint, Enum.FontWeight.Medium)
	hint.Size = UDim2.fromScale(1, 1)
	hint.ZIndex = 0

	-- buttons
	local function button(str, primary, x)
		local b = Instance.new("TextButton")
		b.AutoButtonColor = false
		b.Text = ""
		b.Position = UDim2.new(x, x == 0 and 24 or 6, 0, 142)
		b.Size = UDim2.new(0.5, -30, 0, 42)
		b.BackgroundColor3 = primary and Color3.new(1, 1, 1) or C.deep
		b.BackgroundTransparency = primary and 0 or 0.3
		b.Parent = card
		corner(b, 12)
		if primary then
			local g = Instance.new("UIGradient")
			g.Color = ACCENT
			g.Parent = b
		end
		local s = stroke(b, primary and C.lilac or C.edge, 1, primary and 0.55 or 0)
		local l = text(b, str, 15, primary and Color3.new(1, 1, 1) or C.lilac, Enum.FontWeight.SemiBold)
		l.Size = UDim2.fromScale(1, 1)
		l.TextXAlignment = Enum.TextXAlignment.Center
		local restColor, restTrans = s.Color, s.Transparency
		on(b.MouseEnter, function()
			tween(s, 0.2, { Color = primary and Color3.new(1, 1, 1) or C.purple, Transparency = primary and 0.2 or 0.1 })
		end)
		on(b.MouseLeave, function()
			tween(s, 0.25, { Color = restColor, Transparency = restTrans })
		end)
		on(b.MouseButton1Down, function()
			s.Color = Color3.new(1, 1, 1)
			s.Transparency = 0
			tween(s, 0.6, { Color = restColor, Transparency = restTrans })
		end)
		return b, l
	end

	local submit, submitLabel = button("Submit", true, 0)
	local getKey, getKeyLabel = button("Get Key", false, 0.5)

	-- status
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.fromOffset(26, 208)
	dot.Size = UDim2.fromOffset(8, 8)
	dot.BackgroundColor3 = C.desc
	dot.BorderSizePixel = 0
	dot.Parent = card
	corner(dot, 4)

	local status = text(card, "", 14, C.desc, Enum.FontWeight.Medium)
	status.AnchorPoint = Vector2.new(0, 0.5)
	status.Position = UDim2.fromOffset(42, 208)
	status.Size = UDim2.new(1, -66, 0, 18)
	status.TextTruncate = Enum.TextTruncate.AtEnd

	local footer = text(card, "Your key is saved on this device until it expires.", 12, C.faint, Enum.FontWeight.Medium)
	footer.Position = UDim2.fromOffset(24, 232)
	footer.Size = UDim2.new(1, -48, 0, 16)

	local busy = false
	local KIND = { info = C.desc, busy = C.busy, bad = C.bad, good = C.good }
	local function setStatus(kind, str)
		local color = KIND[kind] or C.desc
		busy = kind == "busy"
		status.Text = str
		status.TextColor3 = color
		status.TextTransparency = 1
		status.Position = UDim2.fromOffset(42, 214)
		tween(status, 0.35, { TextTransparency = 0, Position = UDim2.fromOffset(42, 208) })
		tween(dot, 0.3, { BackgroundColor3 = color, BackgroundTransparency = 0 })
	end

	local function setEnabled(enabled)
		submit.Active = enabled
		getKey.Active = enabled
		box.TextEditable = enabled
		tween(submitLabel, 0.2, { TextTransparency = enabled and 0 or 0.45 })
		tween(getKeyLabel, 0.2, { TextTransparency = enabled and 0 or 0.45 })
	end

	local function shake()
		task.spawn(function()
			for _, dx in ipairs({ 9, -8, 6, -4, 2, 0 }) do
				tween(card, 0.05, { Position = UDim2.new(0.5, dx, 0.5, 0) }, Enum.EasingStyle.Sine).Completed:Wait()
			end
		end)
		fieldStroke.Color = C.bad
		tween(fieldStroke, 0.8, { Color = C.edge })
	end

	-- input feel: focus glow, gliding placeholder, a soft pulse per keystroke
	local function refreshHint()
		local empty = box.Text == ""
		local focused = box:IsFocused()
		tween(hint, 0.3, {
			TextTransparency = empty and (focused and 0.45 or 0) or 1,
			Position = UDim2.fromOffset(empty and (focused and 6 or 0) or 14, 0),
		})
	end
	on(box.Focused, function()
		tween(fieldStroke, 0.25, { Color = C.purple })
		tween(fieldGlow, 0.3, { BackgroundTransparency = 0.88 })
		refreshHint()
	end)
	on(box.FocusLost, function()
		tween(fieldStroke, 0.35, { Color = C.edge })
		tween(fieldGlow, 0.4, { BackgroundTransparency = 1 })
		refreshHint()
	end)
	-- keystroke glow: eases up, then eases back down; quick typing just keeps it gently lit
	local lastLength, pulseId = 0, 0
	local function pulse()
		pulseId += 1
		local id = pulseId
		tween(fieldGlow, 0.18, { BackgroundTransparency = 0.8 }, Enum.EasingStyle.Sine)
		tween(fieldStroke, 0.18, { Color = C.lilac }, Enum.EasingStyle.Sine)
		task.delay(0.18, function()
			if id ~= pulseId or result ~= nil then return end
			local focused = box:IsFocused()
			tween(fieldGlow, 0.55, { BackgroundTransparency = focused and 0.88 or 1 }, Enum.EasingStyle.Sine)
			tween(fieldStroke, 0.55, { Color = focused and C.purple or C.edge }, Enum.EasingStyle.Sine)
		end)
	end
	on(box:GetPropertyChangedSignal("Text"), function()
		refreshHint()
		local len = #box.Text
		if len > lastLength and box:IsFocused() then pulse() end
		lastLength = len
	end)

	-- close button hover
	on(close.MouseEnter, function()
		tween(close, 0.2, { TextColor3 = C.bad })
		tween(closeStroke, 0.2, { Color = C.bad })
	end)
	on(close.MouseLeave, function()
		tween(close, 0.2, { TextColor3 = C.desc })
		tween(closeStroke, 0.2, { Color = C.edge })
	end)

	-- dragging by the header: the card glides after the cursor instead of snapping to it
	local dragging, moving = false, false
	local dragFrom, dragOrigin
	local target, offset = Vector2.zero, Vector2.zero
	do
		local grip = Instance.new("Frame")
		grip.Size = UDim2.new(1, -60, 0, 74)
		grip.BackgroundTransparency = 1
		grip.Active = true
		grip.Parent = card
		on(grip.InputBegan, function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging, moving = true, true
				dragFrom = Vector2.new(input.Position.X, input.Position.Y)
				dragOrigin = target
				tween(rimStroke, 0.25, { Transparency = 0 })
			end
		end)
		on(UserInputService.InputChanged, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				target = dragOrigin + (Vector2.new(input.Position.X, input.Position.Y) - dragFrom)
			end
		end)
		on(UserInputService.InputEnded, function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				tween(rimStroke, 0.4, { Transparency = 0.25 })
			end
		end)
	end

	-- ambient motion: drifting glow, turning rim, pulsing dot while busy
	local clock = 0
	on(RunService.RenderStepped, function(dt)
		clock += dt
		for _, b in ipairs(blobs) do
			local blob, bx, by, phase, speed = b[1], b[2], b[3], b[4], b[5]
			local t = clock * speed + phase
			blob.Position = UDim2.fromScale(bx + math.sin(t) * 0.12, by + math.cos(t * 1.3) * 0.14)
		end
		rimGrad.Rotation = (rimGrad.Rotation + dt * 28) % 360
		if moving then
			offset = offset:Lerp(target, 1 - math.exp(-dt * 16))
			if not dragging and (target - offset).Magnitude < 0.5 then
				offset = target
				moving = false
			end
			root.Position = UDim2.new(0.5, math.round(offset.X), 0.5, math.round(offset.Y))
		end
		if busy then
			dot.BackgroundTransparency = 0.35 + 0.35 * math.sin(clock * 7)
		end
	end)

	local function finish(ok)
		if result ~= nil then return end
		result = ok
		moving, dragging = false, false
		env.__DeShabuKey_Close = nil
		tween(dim, 0.35, { BackgroundTransparency = 1 })
		tween(root, 0.35, { GroupTransparency = 1, Position = root.Position + UDim2.fromOffset(0, 10) })
		task.delay(0.4, function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
			gui:Destroy()
			done:Fire()
		end)
	end
	env.__DeShabuKey_Close = function() finish(false) end

	-- open animation
	tween(dim, 0.45, { BackgroundTransparency = 0.45 })
	tween(root, 0.5, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) })

	-- logic
	local sdk
	local link

	local function ensureSdk()
		if sdk then return true end
		if not service then
			setStatus("bad", "Key system isn't set up yet (missing Service).")
			return false
		end
		sdk = loadSdk(settings)
		if not sdk then
			setStatus("bad", "Couldn't load the key system. Check your connection.")
			return false
		end
		return true
	end

	local function accept(key)
		env.SCRIPT_KEY = key
		save(service, key)
		setStatus("good", "Key accepted. Loading " .. scriptName .. "...")
		task.wait(0.9)
		finish(true)
	end

	local function trySubmit()
		if busy or result ~= nil then return end
		local key = (box.Text:gsub("^%s*(.-)%s*$", "%1"))
		if key == "" then
			setStatus("bad", "Paste your key first.")
			shake()
			return
		end
		setEnabled(false)
		setStatus("busy", "Checking your key...")
		if not ensureSdk() then setEnabled(true) return end
		local ok, code = check(sdk, key)
		if result ~= nil then return end
		if ok then
			accept(key)
		else
			setStatus("bad", messageFor(code))
			shake()
			setEnabled(true)
		end
	end

	local function copyLink()
		if busy or result ~= nil then return end
		setEnabled(false)
		setStatus("busy", "Getting your key link...")
		if not ensureSdk() then setEnabled(true) return end
		if not link then
			local ok, l, err = pcall(sdk.get_key_link, settings.Provider)
			if ok and type(l) == "string" and #l > 0 then
				link = l
			else
				setStatus("bad", messageFor(ok and err or "NETWORK"))
				setEnabled(true)
				return
			end
		end
		local copied = false
		if typeof(setclipboard) == "function" then copied = pcall(setclipboard, link) end
		if copied then
			setStatus("good", "Link copied. Open it in your browser.")
		else
			box.Text = link
			setStatus("info", "Copy the link from the box above.")
		end
		setEnabled(true)
	end

	on(submit.MouseButton1Click, function() task.spawn(trySubmit) end)
	on(getKey.MouseButton1Click, function() task.spawn(copyLink) end)
	on(box.FocusLost, function(enter) if enter then task.spawn(trySubmit) end end)
	on(close.MouseButton1Click, function() finish(false) end)

	-- saved key first
	local saved = loadSaved(service)
	if saved then
		box.Text = saved
		task.spawn(function()
			setEnabled(false)
			setStatus("busy", "Checking your saved key...")
			if not ensureSdk() then setEnabled(true) return end
			local ok, code = check(sdk, saved)
			if result ~= nil then return end
			if ok then
				accept(saved)
				return
			end
			if DEAD[code] then
				forget(service)
				box.Text = ""
				setStatus("bad", code == "KEY_EXPIRED" and "Your saved key expired. Get a new one." or messageFor(code))
			else
				setStatus("bad", messageFor(code))
			end
			setEnabled(true)
		end)
	else
		setStatus("info", "Press Get Key, finish the steps, then paste your key.")
	end

	if result == nil then done.Event:Wait() end
	done:Destroy()
	return result == true
end
