--// DLibrary v2.0.0
--// UI library Roblox untuk developer, dijalankan di client.
--// Pasang sebagai ModuleScript bernama "DLibrary" di ReplicatedStorage.
--//
--// Fitur utama:
--//   - Logo D mengambang: ketuk untuk membuka atau menutup window
--//   - Ikon kustom lewat rbxassetid. Kalau Icon kosong atau tidak valid, logo D dipakai
--//   - Tema Dark, Light, atau tema kustom (tabel warna)
--//   - Flags: widget bisa dibaca dan diatur dari luar lewat Window:GetFlag / SetFlag
--//   - Notifikasi bertipe (info, success, warning, error) dengan ikon opsional
--//   - Layout responsif: sidebar di layar lebar, baris tab di layar sempit/portrait
--//   - Umpan balik sentuh: efek tekan dan hover di desktop

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local DLibrary = {}
DLibrary.Version = "2.0.0"
DLibrary._active = nil

local Window = {}
Window.__index = Window

local Tab = {}
Tab.__index = Tab

local Section = {}
Section.__index = Section

--// Konstanta
local BASE_WINDOW_SIZE = Vector2.new(780, 500)
local TITLE_HEIGHT = 46
local TAB_BAR_HEIGHT = 50
local SIDEBAR_WIDTH = 180
local ROW_HEIGHT = 36
local COMPACT_WIDTH = 640
local COMPACT_TOP = 68
local LOGO_SIZE = 46
local LOGO_OFFSET = 12
local MAX_NOTIFICATIONS = 4
local MAX_NOTIFICATION_TIME = 30
local ANIM_TIME = 0.18
local FAST_TIME = 0.1
local ICON_PREFIXES = { "rbxassetid://", "rbxasset://", "rbxthumb://" }

local GUI_CLASSES = {
	Frame = true,
	TextButton = true,
	TextLabel = true,
	TextBox = true,
	ImageLabel = true,
	ScrollingFrame = true,
}

local LOGO_BACKGROUND = Color3.fromRGB(18, 24, 33)
local LOGO_STROKE = Color3.fromRGB(64, 78, 96)
local LOGO_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(244, 81, 30)),
	ColorSequenceKeypoint.new(0.48, Color3.fromRGB(244, 81, 30)),
	ColorSequenceKeypoint.new(0.52, Color3.fromRGB(255, 182, 41)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 214, 74)),
})
local GLOSS_GRADIENT = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.55),
	NumberSequenceKeypoint.new(1, 1),
})

--// Tipe notifikasi: nama -> token warna di palette
local NOTIFY_TYPES = {
	info = "Info",
	success = "Success",
	warning = "Warning",
	error = "Danger",
}

--// Tema
local DARK = {
	Background = Color3.fromRGB(15, 20, 28),
	Surface = Color3.fromRGB(22, 29, 39),
	SurfaceRaised = Color3.fromRGB(31, 41, 53),
	Border = Color3.fromRGB(44, 56, 71),
	TextPrimary = Color3.fromRGB(242, 245, 249),
	TextSecondary = Color3.fromRGB(152, 164, 179),
	Accent = Color3.fromRGB(255, 182, 41),
	OnAccent = Color3.fromRGB(26, 18, 6),
	Danger = Color3.fromRGB(229, 72, 77),
	Success = Color3.fromRGB(61, 220, 151),
	Warning = Color3.fromRGB(255, 182, 41),
	Info = Color3.fromRGB(102, 170, 255),
	Knob = Color3.fromRGB(255, 255, 255),
}

local LIGHT = {
	Background = Color3.fromRGB(244, 246, 250),
	Surface = Color3.fromRGB(255, 255, 255),
	SurfaceRaised = Color3.fromRGB(236, 240, 246),
	Border = Color3.fromRGB(208, 216, 227),
	TextPrimary = Color3.fromRGB(24, 30, 40),
	TextSecondary = Color3.fromRGB(96, 108, 124),
	Accent = Color3.fromRGB(230, 140, 0),
	OnAccent = Color3.fromRGB(255, 255, 255),
	Danger = Color3.fromRGB(200, 40, 50),
	Success = Color3.fromRGB(30, 150, 90),
	Warning = Color3.fromRGB(200, 130, 0),
	Info = Color3.fromRGB(40, 110, 220),
	Knob = Color3.fromRGB(255, 255, 255),
}

DLibrary.Themes = {
	Dark = DARK,
	Light = LIGHT,
}

local PALETTE_KEYS = {}
for key in pairs(DARK) do
	PALETTE_KEYS[key] = true
end

--// Utilities
local function fail(message)
	error("[DLibrary] " .. message, 3)
end

local function expectType(value, expected, name)
	if typeof(value) ~= expected then
		fail(string.format("'%s' harus bertipe %s, tetapi menerima %s.", name, expected, typeof(value)))
	end
end

local function readConfig(config)
	if config == nil then
		return {}
	end
	expectType(config, "table", "config")
	return config
end

local function optionalString(value, name, default)
	if value == nil then
		return default
	end
	expectType(value, "string", name)
	return value
end

local function requireString(value, name)
	expectType(value, "string", name)
	if value == "" then
		fail(string.format("'%s' tidak boleh kosong.", name))
	end
	return value
end

local function optionalCallback(value, name)
	if value ~= nil then
		expectType(value, "function", name)
	end
	return value
end

local function isKeyCode(value)
	return typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode
end

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function assertAlive(window)
	if window._destroyed then
		fail("Window ini sudah di-destroy dan tidak bisa dipakai lagi.")
	end
end

local function getPlayerGui()
	if RunService:IsServer() then
		fail("DLibrary hanya bisa dipakai di client (LocalScript atau modul yang dipanggil dari client).")
	end
	local player = Players.LocalPlayer
	if not player then
		fail("Players.LocalPlayer belum tersedia.")
	end
	return player:WaitForChild("PlayerGui")
end

local function themeNames()
	local names = {}
	for name in pairs(DLibrary.Themes) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

--// Ikon: menerima URL Roblox atau angka asset. Nilai lain menghasilkan nil (logo D dipakai).
local function resolveIcon(value, name)
	if value == nil or value == "" then
		return nil
	end
	if typeof(value) == "number" then
		return "rbxassetid://" .. tostring(math.floor(value))
	end
	expectType(value, "string", name)
	for _, prefix in ipairs(ICON_PREFIXES) do
		if string.sub(value, 1, #prefix) == prefix then
			return value
		end
	end
	if string.match(value, "^%d+$") then
		return "rbxassetid://" .. value
	end
	warn(string.format(
		"[DLibrary] '%s' (%s) bukan URL Roblox yang didukung (rbxassetid://, rbxasset://, rbxthumb://). Logo D dipakai sebagai gantinya.",
		name,
		value
	))
	return nil
end

--// Tema: string nama, atau tabel { Base = "Dark", Accent = Color3, ... }
local function resolveTheme(value)
	if value == nil then
		return DLibrary.Themes.Dark, "Dark"
	end
	if typeof(value) == "string" then
		local palette = DLibrary.Themes[value]
		if not palette then
			fail(string.format("Theme '%s' tidak dikenal. Pilihan: %s.", value, table.concat(themeNames(), ", ")))
		end
		return palette, value
	end
	expectType(value, "table", "Theme")
	local baseName = optionalString(value.Base, "Theme.Base", "Dark")
	local base = DLibrary.Themes[baseName]
	if not base then
		fail(string.format("Theme.Base '%s' tidak dikenal.", baseName))
	end
	local palette = {}
	for key, color in pairs(base) do
		palette[key] = color
	end
	for key, color in pairs(value) do
		if key ~= "Base" then
			if not PALETTE_KEYS[key] then
				fail(string.format("Token tema '%s' tidak dikenal.", tostring(key)))
			end
			expectType(color, "Color3", "Theme." .. key)
			palette[key] = color
		end
	end
	return palette, "Custom"
end

function DLibrary:RegisterTheme(name, overrides)
	expectType(name, "string", "name")
	if DLibrary.Themes[name] then
		fail(string.format("Theme '%s' sudah ada.", name))
	end
	local spec = { Base = "Dark" }
	if overrides ~= nil then
		expectType(overrides, "table", "overrides")
		for key, value in pairs(overrides) do
			spec[key] = value
		end
	end
	local palette = resolveTheme(spec)
	DLibrary.Themes[name] = palette
	return palette
end

local function make(className, props)
	local instance = Instance.new(className)
	if GUI_CLASSES[className] then
		instance.BorderSizePixel = 0
	end
	local parent = nil
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	instance.Parent = parent
	return instance
end

local function corner(parent, radius)
	return make("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
end

local function padding(parent, horizontal, vertical)
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, horizontal or 0),
		PaddingRight = UDim.new(0, horizontal or 0),
		PaddingTop = UDim.new(0, vertical or 0),
		PaddingBottom = UDim.new(0, vertical or 0),
		Parent = parent,
	})
end

local function listLayout(parent, options)
	options = options or {}
	return make("UIListLayout", {
		FillDirection = options.Horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, options.Padding or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = options.VerticalAlignment or Enum.VerticalAlignment.Top,
		Parent = parent,
	})
end

local function nextOrder(owner)
	owner._order = (owner._order or 0) + 1
	return owner._order
end

--// Cleanup: koneksi, instance, fungsi, atau janitor lain
local function newJanitor()
	local items = {}
	local janitor = {}

	function janitor:Add(item)
		table.insert(items, item)
		return item
	end

	function janitor:Clean()
		for index = #items, 1, -1 do
			local item = items[index]
			items[index] = nil
			local kind = typeof(item)
			if kind == "RBXScriptConnection" then
				item:Disconnect()
			elseif kind == "Instance" then
				item:Destroy()
			elseif kind == "function" then
				item()
			elseif kind == "table" and item.Clean then
				item:Clean()
			end
		end
	end

	return janitor
end

local function tween(window, instance, goal, duration)
	local previous = window._tweens[instance]
	if previous then
		previous:Cancel()
	end
	local info = TweenInfo.new(duration or ANIM_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local running = TweenService:Create(instance, info, goal)
	window._tweens[instance] = running
	running:Play()
	return running
end

--// Callback user dijalankan dengan pcall; error callback tidak merusak library
local function safeCall(window, label, callback, ...)
	if window._destroyed or callback == nil then
		return
	end
	local ok, err = pcall(callback, ...)
	if not ok then
		warn(string.format("[DLibrary] Callback '%s' error: %s", label, tostring(err)))
	end
end

--// Theme: setiap instance terdaftar dan ikut berubah saat tema diganti
local function paint(window, instance, property, token)
	local resolve = token
	if typeof(token) ~= "function" then
		resolve = function(palette)
			return palette[token]
		end
	end
	table.insert(window._themed, { instance = instance, property = property, resolve = resolve })
	instance[property] = resolve(window._palette)
	return instance
end

local function applyTheme(window)
	local palette = window._palette
	for index = #window._themed, 1, -1 do
		local entry = window._themed[index]
		if entry.instance:IsDescendantOf(window._gui) then
			entry.instance[entry.property] = entry.resolve(palette)
		else
			table.remove(window._themed, index)
		end
	end
end

local function stroke(window, parent, color)
	local line = make("UIStroke", { Thickness = 1, Parent = parent })
	if typeof(color) == "Color3" then
		line.Color = color
	else
		paint(window, line, "Color", color or "Border")
	end
	return line
end

local function textLabel(window, parent, props)
	local label = make("TextLabel", {
		Name = props.Name or "Text",
		BackgroundTransparency = 1,
		Font = props.Font or Enum.Font.Gotham,
		TextSize = props.TextSize or 13,
		TextXAlignment = props.AlignX or Enum.TextXAlignment.Left,
		TextYAlignment = props.AlignY or Enum.TextYAlignment.Center,
		TextWrapped = props.Wrapped ~= false,
		TextTruncate = props.Truncate or Enum.TextTruncate.None,
		Text = props.Text or "",
		Position = props.Position or UDim2.new(),
		Size = props.Size or UDim2.new(1, 0, 0, 0),
		AutomaticSize = props.AutoY and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
		LayoutOrder = props.Order or 0,
		Parent = parent,
	})
	paint(window, label, "TextColor3", props.Color or "TextPrimary")
	return label
end

--// Logo/ikon: kotak gelap berkilap. Jika imageId ada, gambar itu yang tampil.
--// Jika tidak, huruf D dengan gradien merah-kuning.
local function decorateLogo(window, container, radius, imageId, strokeColor)
	container.BackgroundColor3 = LOGO_BACKGROUND
	container.BackgroundTransparency = 0
	container.ClipsDescendants = true
	corner(container, radius)
	stroke(window, container, strokeColor or LOGO_STROKE)

	if imageId then
		make("ImageLabel", {
			Name = "IconImage",
			BackgroundTransparency = 1,
			Image = imageId,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(0.72, 0.72),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Parent = container,
		})
	else
		local glyph = make("TextLabel", {
			Name = "LogoGlyph",
			BackgroundTransparency = 1,
			Text = "D",
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			Size = UDim2.fromScale(0.72, 0.72),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Parent = container,
		})
		make("UIGradient", { Color = LOGO_GRADIENT, Rotation = 90, Parent = glyph })
	end

	local gloss = make("Frame", {
		Name = "Gloss",
		Size = UDim2.new(1, 0, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = container,
	})
	make("UIGradient", { Transparency = GLOSS_GRADIENT, Rotation = 90, Parent = gloss })
end

local function buildIcon(window, parent, imageId, size, radius, order)
	local holder = make("Frame", {
		Name = "Icon",
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		LayoutOrder = order or 0,
		Parent = parent,
	})
	decorateLogo(window, holder, radius, imageId)
	return holder
end

--// Efek sentuh: tombol mengecil sedikit saat ditekan
local function pressable(window, object)
	local scale = make("UIScale", { Scale = 1, Parent = object })
	object.InputBegan:Connect(function(input)
		if isPointer(input) then
			tween(window, scale, { Scale = 0.97 }, FAST_TIME)
		end
	end)
	object.InputEnded:Connect(function(input)
		if isPointer(input) then
			tween(window, scale, { Scale = 1 }, FAST_TIME)
		end
	end)
end

--// Efek hover untuk mouse: warna sedikit lebih terang saat kursor di atas objek
local function hoverable(window, object, token)
	local hovered = false
	local function colorFor(palette, lit)
		local base = palette[token]
		if lit then
			return base:Lerp(Color3.new(1, 1, 1), 0.07)
		end
		return base
	end
	paint(window, object, "BackgroundColor3", function(palette)
		return colorFor(palette, hovered)
	end)
	object.MouseEnter:Connect(function()
		hovered = true
		tween(window, object, { BackgroundColor3 = colorFor(window._palette, true) }, FAST_TIME)
	end)
	object.MouseLeave:Connect(function()
		hovered = false
		tween(window, object, { BackgroundColor3 = colorFor(window._palette, false) }, FAST_TIME)
	end)
end

--// Flags: nilai widget yang bisa dibaca dan diatur dari luar
local function checkFlag(window, flag)
	if flag == nil then
		return
	end
	expectType(flag, "string", "Flag")
	if window._flags[flag] then
		fail(string.format("Flag '%s' sudah dipakai.", flag))
	end
end

local function attachFlag(window, config, widget)
	if config.Flag == nil then
		return
	end
	window._flags[config.Flag] = {
		get = function()
			return widget:GetValue()
		end,
		set = function(value, silent)
			widget:SetValue(value, silent)
		end,
	}
end

local function widgetJanitor(window)
	local janitor = newJanitor()
	window._janitor:Add(janitor)
	return janitor
end

--// Baris standar: judul dan deskripsi di kiri, kontrol di kanan.
--// Jika Interactive, seluruh baris menjadi tombol dengan efek tekan.
local function createRow(window, parent, options)
	local interactive = options.Interactive == true
	local rowProps = {
		Name = "Row",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = options.Order or 0,
		Parent = parent,
	}
	if interactive then
		rowProps.AutoButtonColor = false
		rowProps.Text = ""
	end
	local row = make(interactive and "TextButton" or "Frame", rowProps)

	if options.Filled then
		row.BackgroundTransparency = 0
		hoverable(options.Window, row, "SurfaceRaised")
		corner(row, 10)
		padding(row, 14, 10)
	end
	if interactive then
		pressable(options.Window, row)
	end

	local controlWidth = options.ControlWidth or 0
	local hasControl = controlWidth > 0
	listLayout(row, { Horizontal = true, Padding = 12, VerticalAlignment = Enum.VerticalAlignment.Center })

	local info = make("Frame", {
		Name = "Info",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -(hasControl and controlWidth + 12 or 0), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		Parent = row,
	})
	listLayout(info, { Padding = 2 })

	local title = textLabel(window, info, {
		Name = "Title",
		Text = options.Title or "",
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Size = hasControl and UDim2.new(1, 0, 0, ROW_HEIGHT) or UDim2.new(1, 0, 0, 0),
		AutoY = not hasControl,
		Wrapped = not hasControl,
		Truncate = hasControl and Enum.TextTruncate.AtEnd or nil,
		Order = 1,
	})

	local description
	if options.Description and options.Description ~= "" then
		description = textLabel(window, info, {
			Name = "Description",
			Text = options.Description,
			TextSize = 12,
			Color = "TextSecondary",
			Size = UDim2.new(1, 0, 0, 0),
			AutoY = true,
			Order = 2,
		})
	end

	local control
	if hasControl then
		control = make("Frame", {
			Name = "Control",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, controlWidth, 0, ROW_HEIGHT),
			LayoutOrder = 2,
			Parent = row,
		})
	end

	return { Row = row, Title = title, Description = description, Control = control }
end

--// Slider inti, dipakai oleh AddSlider dan ColorPicker
local function buildSlider(window, parent, cfg, janitor)
	local title = optionalString(cfg.Title, "Title", "Slider")
	local minValue = cfg.Min or 0
	local maxValue = cfg.Max or 100
	local step = cfg.Step or 1
	local suffix = optionalString(cfg.Suffix, "Suffix", "")
	expectType(minValue, "number", "Min")
	expectType(maxValue, "number", "Max")
	expectType(step, "number", "Step")
	if minValue >= maxValue then
		fail("'Min' harus lebih kecil dari 'Max'.")
	end
	if step <= 0 then
		fail("'Step' harus lebih besar dari 0.")
	end
	local defaultValue = cfg.Default
	if defaultValue == nil then
		defaultValue = minValue
	end
	expectType(defaultValue, "number", "Default")
	if defaultValue < minValue or defaultValue > maxValue then
		fail(string.format("'Default' (%s) berada di luar rentang 'Min' sampai 'Max'.", tostring(defaultValue)))
	end

	local root = make("Frame", {
		Name = "Slider",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = cfg.Order or 0,
		Parent = parent,
	})
	listLayout(root, { Padding = 6 })

	local header = make("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = root,
	})
	textLabel(window, header, {
		Name = "Title",
		Text = title,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		Size = UDim2.new(1, -90, 1, 0),
		Wrapped = false,
		Truncate = Enum.TextTruncate.AtEnd,
	})
	local valueLabel = textLabel(window, header, {
		Name = "Value",
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		AlignX = Enum.TextXAlignment.Right,
		Size = UDim2.new(0, 90, 1, 0),
		Position = UDim2.new(1, -90, 0, 0),
		Wrapped = false,
		Color = "Accent",
	})

	local track = make("Frame", {
		Name = "Track",
		Active = true,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		LayoutOrder = 2,
		Parent = root,
	})
	local bar = make("Frame", {
		Name = "Bar",
		Size = UDim2.new(1, 0, 0, 6),
		Position = UDim2.new(0, 0, 0.5, -3),
		Parent = track,
	})
	corner(bar, 3)
	paint(window, bar, "BackgroundColor3", "SurfaceRaised")
	local fill = make("Frame", { Name = "Fill", Size = UDim2.new(0, 0, 1, 0), Parent = bar })
	corner(fill, 3)
	paint(window, fill, "BackgroundColor3", "Accent")
	local knob = make("Frame", {
		Name = "Knob",
		Size = UDim2.fromOffset(18, 18),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Parent = track,
	})
	corner(knob, 9)
	paint(window, knob, "BackgroundColor3", "Knob")
	stroke(window, knob, "Border")

	local value = defaultValue
	local dragging = false
	local lockedScroller = nil

	local function unlockScroll()
		if lockedScroller then
			lockedScroller.ScrollingEnabled = true
			lockedScroller = nil
		end
	end

	local function snap(number)
		local steps = math.floor((number - minValue) / step + 0.5)
		local snapped = math.clamp(minValue + steps * step, minValue, maxValue)
		return tonumber(string.format("%.4f", snapped))
	end

	local function formatValue(number)
		return tostring(math.floor(number * 100 + 0.5) / 100) .. suffix
	end

	local function render()
		local ratio = (value - minValue) / (maxValue - minValue)
		fill.Size = UDim2.new(ratio, 0, 1, 0)
		knob.Position = UDim2.new(ratio, 0, 0.5, 0)
		valueLabel.Text = formatValue(value)
	end

	local function setValue(newValue, silent)
		local nextValue = snap(math.clamp(newValue, minValue, maxValue))
		if nextValue == value then
			return
		end
		value = nextValue
		render()
		if not silent and cfg.OnChanged then
			cfg.OnChanged(value)
		end
	end

	local function setFromPosition(x)
		local width = math.max(track.AbsoluteSize.X, 1)
		local ratio = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
		setValue(minValue + ratio * (maxValue - minValue))
	end

	render()
	janitor:Add(unlockScroll)

	janitor:Add(track.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging = true
			-- Kunci gulir halaman selama slider digeser agar tidak bentrok di layar sentuh
			local scroller = track:FindFirstAncestorOfClass("ScrollingFrame")
			if scroller and not lockedScroller then
				scroller.ScrollingEnabled = false
				lockedScroller = scroller
			end
			setFromPosition(input.Position.X)
		end
	end))
	janitor:Add(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromPosition(input.Position.X)
		end
	end))
	janitor:Add(UserInputService.InputEnded:Connect(function(input)
		if isPointer(input) then
			dragging = false
			unlockScroll()
		end
	end))

	return {
		Root = root,
		SetValue = setValue,
		GetValue = function()
			return value
		end,
	}
end

--// Window: ukuran dan posisi
function Window:_viewport()
	local ok, size = pcall(function()
		return self._gui.AbsoluteSize
	end)
	if ok and size.X > 0 and size.Y > 0 then
		return size
	end
	local camera = Workspace.CurrentCamera
	if camera then
		return camera.ViewportSize
	end
	return Vector2.new(1280, 720)
end

function Window:_clampPosition()
	local viewport = self:_viewport()
	local minX = -(self._size.X - 80)
	local maxX = viewport.X - 80
	local x = math.clamp(self._pos.X, minX, math.max(minX, maxX))
	local y = math.clamp(self._pos.Y, 0, math.max(0, viewport.Y - TITLE_HEIGHT))
	self._pos = Vector2.new(x, y)
	self._frame.Position = UDim2.fromOffset(x, y)
end

function Window:_layout()
	if self._destroyed then
		return
	end
	local viewport = self:_viewport()
	local compact = viewport.X < COMPACT_WIDTH or viewport.X < viewport.Y
	self._compact = compact

	local width, height
	if compact then
		width = math.min(viewport.X - 16, self._baseSize.X)
		height = math.min(self._baseSize.Y, viewport.Y - COMPACT_TOP - 12)
	else
		width = math.min(self._baseSize.X, viewport.X - 40)
		height = math.min(self._baseSize.Y, viewport.Y - 60)
	end
	width = math.max(width, 240)
	height = math.max(height, 200)
	self._size = Vector2.new(width, height)

	if not self._dragged then
		local y = compact and COMPACT_TOP or (viewport.Y - height) / 2
		self._pos = Vector2.new((viewport.X - width) / 2, y)
	end
	self:_clampPosition()
	self._frame.Size = UDim2.fromOffset(width, self._collapsed and TITLE_HEIGHT or height)
	self._body.Visible = not self._collapsed

	local tabPadding = compact and 6 or 10
	self._tabPad.PaddingTop = UDim.new(0, tabPadding)
	self._tabPad.PaddingBottom = UDim.new(0, tabPadding)

	if compact then
		self._tabLayout.FillDirection = Enum.FillDirection.Horizontal
		self._tabBar.ScrollingDirection = Enum.ScrollingDirection.X
		self._sidebar.Size = UDim2.new(1, 0, 0, TAB_BAR_HEIGHT)
		self._divider.Size = UDim2.new(1, 0, 0, 1)
		self._divider.Position = UDim2.fromOffset(0, TAB_BAR_HEIGHT)
		self._content.Position = UDim2.fromOffset(0, TAB_BAR_HEIGHT + 1)
		self._content.Size = UDim2.new(1, 0, 1, -(TAB_BAR_HEIGHT + 1))
		self._notifyStack.AnchorPoint = Vector2.new(0.5, 1)
		self._notifyStack.Position = UDim2.new(0.5, 0, 1, -16)
		self._notifyStack.Size = UDim2.new(1, -32, 0, 0)
	else
		self._tabLayout.FillDirection = Enum.FillDirection.Vertical
		self._tabBar.ScrollingDirection = Enum.ScrollingDirection.Y
		self._sidebar.Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
		self._divider.Size = UDim2.new(0, 1, 1, 0)
		self._divider.Position = UDim2.fromOffset(SIDEBAR_WIDTH, 0)
		self._content.Position = UDim2.fromOffset(SIDEBAR_WIDTH + 1, 0)
		self._content.Size = UDim2.new(1, -(SIDEBAR_WIDTH + 1), 1, 0)
		self._notifyStack.AnchorPoint = Vector2.new(1, 1)
		self._notifyStack.Position = UDim2.new(1, -16, 1, -16)
		self._notifyStack.Size = UDim2.fromOffset(300, 0)
	end

	for _, tab in ipairs(self._tabs) do
		tab:_applyLayout(compact)
	end
	applyTheme(self)
end

--// Window: kontrol
function Window:Show()
	assertAlive(self)
	self._open = true
	self._frame.Visible = true
	self._scale.Scale = 0.92
	tween(self, self._scale, { Scale = 1 }, ANIM_TIME)
	applyTheme(self)
end

function Window:Hide()
	assertAlive(self)
	self._open = false
	self._frame.Visible = false
	applyTheme(self)
end

function Window:Toggle()
	if self._open then
		self:Hide()
	else
		self:Show()
	end
end

function Window:IsOpen()
	return self._open
end

function Window:Minimize()
	assertAlive(self)
	self._collapsed = true
	self:_layout()
end

function Window:Restore()
	assertAlive(self)
	self._collapsed = false
	self:_layout()
end

function Window:SetTitle(text)
	assertAlive(self)
	expectType(text, "string", "Title")
	self._titleLabel.Text = text
end

function Window:SetSubtitle(text)
	assertAlive(self)
	expectType(text, "string", "Subtitle")
	self._subtitleLabel.Text = text
end

function Window:SetTheme(theme)
	assertAlive(self)
	local palette = resolveTheme(theme)
	self._palette = palette
	applyTheme(self)
end

--// Flags
function Window:GetFlag(name)
	assertAlive(self)
	expectType(name, "string", "Flag")
	local entry = self._flags[name]
	if not entry then
		fail(string.format("Flag '%s' tidak ditemukan.", name))
	end
	return entry.get()
end

function Window:SetFlag(name, value, silent)
	assertAlive(self)
	expectType(name, "string", "Flag")
	local entry = self._flags[name]
	if not entry then
		fail(string.format("Flag '%s' tidak ditemukan.", name))
	end
	entry.set(value, silent)
end

function Window:GetFlags()
	assertAlive(self)
	local snapshot = {}
	for name, entry in pairs(self._flags) do
		snapshot[name] = entry.get()
	end
	return snapshot
end

--// Tab
function Window:AddTab(config)
	assertAlive(self)
	config = readConfig(config)
	local title = requireString(config.Title, "Title")
	local imageId = resolveIcon(config.Icon, "Icon")

	local tab = setmetatable({ _window = self, _active = false, _order = 0 }, Tab)

	local button = make("TextButton", {
		Name = "Tab_" .. title,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = nextOrder(self),
		Parent = self._tabBar,
	})
	corner(button, 9)
	hoverable(self, button, "SurfaceRaised")
	pressable(self, button)

	local indicator = make("Frame", { Name = "Indicator", Visible = false, Parent = button })
	paint(self, indicator, "BackgroundColor3", "Accent")
	corner(indicator, 2)

	-- Ikon tab: URL kustom jika ada, logo D jika tidak
	local icon = buildIcon(self, button, imageId, 24, 7)
	icon.Position = UDim2.fromOffset(10, 7)

	local label = textLabel(self, button, {
		Name = "Label",
		Text = title,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		Size = UDim2.new(1, -46, 1, 0),
		Position = UDim2.fromOffset(42, 0),
		Wrapped = false,
		Truncate = Enum.TextTruncate.AtEnd,
		Color = function(palette)
			return tab._active and palette.TextPrimary or palette.TextSecondary
		end,
	})

	local page = make("ScrollingFrame", {
		Name = "Page_" .. title,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		Visible = false,
		Parent = self._content,
	})
	paint(self, page, "ScrollBarImageColor3", "Border")
	padding(page, 14, 14)
	listLayout(page, { Padding = 12 })

	tab._button = button
	tab._indicator = indicator
	tab._label = label
	tab._icon = icon
	tab._page = page
	table.insert(self._tabs, tab)

	self._janitor:Add(button.Activated:Connect(function()
		tab:Select()
	end))

	tab:_applyLayout(self._compact)
	if not self._activeTab then
		tab:Select()
	end
	return tab
end

function Tab:_applyLayout(compact)
	if compact then
		self._button.Size = UDim2.fromOffset(132, 38)
		self._indicator.Size = UDim2.new(0.6, 0, 0, 3)
		self._indicator.Position = UDim2.new(0.2, 0, 1, -3)
	else
		self._button.Size = UDim2.new(1, 0, 0, 38)
		self._indicator.Size = UDim2.fromOffset(3, 18)
		self._indicator.Position = UDim2.new(0, 0, 0.5, -9)
	end
end

function Tab:Select()
	local window = self._window
	assertAlive(window)
	for _, other in ipairs(window._tabs) do
		local active = other == self
		local wasVisible = other._page.Visible
		other._active = active
		other._page.Visible = active
		other._indicator.Visible = active
		other._button.BackgroundTransparency = active and 0 or 1
		if active and not wasVisible then
			-- Halaman baru meluncur masuk dengan halus
			other._page.Position = UDim2.fromOffset(18, 0)
			tween(window, other._page, { Position = UDim2.new() }, ANIM_TIME)
		end
	end
	window._activeTab = self
	applyTheme(window)
end

function Tab:AddSection(config)
	local window = self._window
	assertAlive(window)
	local title
	if typeof(config) == "string" then
		title = requireString(config, "Title")
	else
		title = requireString(readConfig(config).Title, "Title")
	end

	local block = make("Frame", {
		Name = "Section_" .. title,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(self),
		Parent = self._page,
	})
	paint(window, block, "BackgroundColor3", "Surface")
	corner(block, 12)
	stroke(window, block, "Border")
	padding(block, 14, 14)
	listLayout(block, { Padding = 10 })

	textLabel(window, block, {
		Name = "Header",
		Text = title,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Size = UDim2.new(1, 0, 0, 22),
		Wrapped = false,
		Truncate = Enum.TextTruncate.AtEnd,
		Order = 1,
	})

	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = block,
	})
	listLayout(body, { Padding = 10 })

	return setmetatable({ _window = window, _body = body, _order = 0 }, Section)
end

--// Section: widget
function Section:AddLabel(config)
	config = readConfig(config)
	local label = textLabel(self._window, self._body, {
		Name = "Label",
		Text = optionalString(config.Text, "Text", ""),
		Size = UDim2.new(1, 0, 0, 0),
		AutoY = true,
		Order = nextOrder(self),
		TextSize = 13,
		Color = "TextPrimary",
	})
	local widget = {}
	function widget:SetText(text)
		expectType(text, "string", "Text")
		label.Text = text
	end
	function widget:GetText()
		return label.Text
	end
	function widget:Destroy()
		label:Destroy()
	end
	return widget
end

function Section:AddParagraph(config)
	config = readConfig(config)
	local window = self._window
	local block = make("Frame", {
		Name = "Paragraph",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(self),
		Parent = self._body,
	})
	listLayout(block, { Padding = 4 })
	if config.Title ~= nil then
		textLabel(window, block, {
			Name = "Title",
			Text = optionalString(config.Title, "Title", ""),
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			Size = UDim2.new(1, 0, 0, 0),
			AutoY = true,
			Order = 1,
		})
	end
	local content = textLabel(window, block, {
		Name = "Content",
		Text = optionalString(config.Content, "Content", ""),
		TextSize = 13,
		Color = "TextSecondary",
		Size = UDim2.new(1, 0, 0, 0),
		AutoY = true,
		Order = 2,
	})
	local widget = {}
	function widget:SetContent(text)
		expectType(text, "string", "Content")
		content.Text = text
	end
	function widget:Destroy()
		block:Destroy()
	end
	return widget
end

function Section:AddDivider()
	local line = make("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 1),
		LayoutOrder = nextOrder(self),
		Parent = self._body,
	})
	paint(self._window, line, "BackgroundColor3", "Border")
	local widget = {}
	function widget:Destroy()
		line:Destroy()
	end
	return widget
end

function Section:AddButton(config)
	config = readConfig(config)
	local window = self._window
	local title = requireString(config.Title, "Title")
	local callback = optionalCallback(config.Callback, "Callback")
	local row = createRow(window, self._body, {
		Window = window,
		Order = nextOrder(self),
		Title = title,
		Description = optionalString(config.Description, "Description", nil),
		Interactive = true,
		Filled = true,
	})
	local janitor = widgetJanitor(window)
	janitor:Add(row.Row.Activated:Connect(function()
		safeCall(window, "Button:" .. title, callback)
	end))
	local widget = {}
	function widget:Destroy()
		janitor:Clean()
		row.Row:Destroy()
	end
	return widget
end

function Section:AddToggle(config)
	config = readConfig(config)
	local window = self._window
	local title = optionalString(config.Title, "Title", "Toggle")
	local value = config.Default
	if value == nil then
		value = false
	end
	expectType(value, "boolean", "Default")
	local callback = optionalCallback(config.Callback, "Callback")
	checkFlag(window, config.Flag)

	local row = createRow(window, self._body, {
		Window = window,
		Order = nextOrder(self),
		Title = title,
		Description = optionalString(config.Description, "Description", nil),
		Interactive = true,
		ControlWidth = 46,
	})
	local track = make("Frame", {
		Name = "Track",
		Size = UDim2.fromOffset(46, 26),
		Position = UDim2.new(0, 0, 0.5, -13),
		Parent = row.Control,
	})
	corner(track, 13)
	local knob = make("Frame", {
		Name = "Knob",
		Size = UDim2.fromOffset(20, 20),
		Position = UDim2.fromOffset(3, 3),
		Parent = track,
	})
	corner(knob, 10)
	paint(window, knob, "BackgroundColor3", "Knob")
	paint(window, track, "BackgroundColor3", function(palette)
		return value and palette.Accent or palette.Border
	end)

	local function render(animate)
		local knobPosition = value and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
		local trackColor = value and window._palette.Accent or window._palette.Border
		if animate then
			tween(window, knob, { Position = knobPosition }, 0.15)
			tween(window, track, { BackgroundColor3 = trackColor }, 0.15)
		else
			knob.Position = knobPosition
			track.BackgroundColor3 = trackColor
		end
	end

	local function commit(newValue, silent)
		if newValue == value then
			return
		end
		value = newValue
		render(true)
		if not silent then
			safeCall(window, "Toggle:" .. title, callback, value)
		end
	end

	local janitor = widgetJanitor(window)
	janitor:Add(row.Row.Activated:Connect(function()
		commit(not value, false)
	end))
	render(false)

	local widget = {}
	function widget:GetValue()
		return value
	end
	function widget:SetValue(newValue, silent)
		expectType(newValue, "boolean", "Value")
		commit(newValue, silent)
	end
	function widget:Destroy()
		janitor:Clean()
		row.Row:Destroy()
	end
	attachFlag(window, config, widget)
	return widget
end

function Section:AddSlider(config)
	config = readConfig(config)
	local window = self._window
	local title = optionalString(config.Title, "Title", "Slider")
	local callback = optionalCallback(config.Callback, "Callback")
	checkFlag(window, config.Flag)
	local janitor = widgetJanitor(window)

	local slider = buildSlider(window, self._body, {
		Title = title,
		Min = config.Min,
		Max = config.Max,
		Step = config.Step,
		Suffix = config.Suffix,
		Default = config.Default,
		Order = nextOrder(self),
		OnChanged = function(newValue)
			safeCall(window, "Slider:" .. title, callback, newValue)
		end,
	}, janitor)

	local widget = {}
	function widget:GetValue()
		return slider.GetValue()
	end
	function widget:SetValue(newValue, silent)
		expectType(newValue, "number", "Value")
		slider.SetValue(newValue, silent)
	end
	function widget:Destroy()
		janitor:Clean()
		slider.Root:Destroy()
	end
	attachFlag(window, config, widget)
	return widget
end

function Section:AddDropdown(config)
	config = readConfig(config)
	local window = self._window
	local title = optionalString(config.Title, "Title", "Dropdown")
	local options = config.Options
	expectType(options, "table", "Options")
	if #options == 0 then
		fail("'Options' tidak boleh kosong.")
	end
	for index, option in ipairs(options) do
		expectType(option, "string", "Options[" .. index .. "]")
	end
	local value = optionalString(config.Default, "Default", options[1])
	if not table.find(options, value) then
		fail(string.format("'Default' (%s) tidak ada di 'Options'.", value))
	end
	local callback = optionalCallback(config.Callback, "Callback")
	checkFlag(window, config.Flag)
	local janitor = widgetJanitor(window)

	local container = make("Frame", {
		Name = "Dropdown",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Parent = self._body,
	})
	listLayout(container, { Padding = 6 })

	local row = createRow(window, container, {
		Window = window,
		Order = 1,
		Title = title,
		Description = optionalString(config.Description, "Description", nil),
		Interactive = true,
		ControlWidth = 160,
	})
	local box = make("Frame", { Name = "Box", Size = UDim2.new(1, 0, 1, 0), Parent = row.Control })
	corner(box, 9)
	paint(window, box, "BackgroundColor3", "SurfaceRaised")
	stroke(window, box, "Border")
	local valueLabel = textLabel(window, box, {
		Name = "Value",
		Text = value,
		TextSize = 13,
		Size = UDim2.new(1, -24, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		Wrapped = false,
		Truncate = Enum.TextTruncate.AtEnd,
	})

	local rowHeight = 34
	local list = make("ScrollingFrame", {
		Name = "Options",
		Visible = false,
		Size = UDim2.new(1, 0, 0, math.min(#options, 5) * (rowHeight + 2) + 10),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		LayoutOrder = 2,
		Parent = container,
	})
	paint(window, list, "BackgroundColor3", "SurfaceRaised")
	corner(list, 9)
	stroke(window, list, "Border")
	paint(window, list, "ScrollBarImageColor3", "TextSecondary")
	padding(list, 5, 5)
	listLayout(list, { Padding = 2 })

	local function choose(option, silent)
		list.Visible = false
		if option == value then
			return
		end
		value = option
		valueLabel.Text = option
		applyTheme(window)
		if not silent then
			safeCall(window, "Dropdown:" .. title, callback, option)
		end
	end

	for index, option in ipairs(options) do
		local item = make("TextButton", {
			Name = "Option",
			Size = UDim2.new(1, 0, 0, rowHeight),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = option,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = index,
			Parent = list,
		})
		corner(item, 7)
		padding(item, 10, 0)
		paint(window, item, "TextColor3", function(palette)
			return option == value and palette.Accent or palette.TextPrimary
		end)
		janitor:Add(item.Activated:Connect(function()
			choose(option, false)
		end))
	end

	janitor:Add(row.Row.Activated:Connect(function()
		list.Visible = not list.Visible
	end))

	local widget = {}
	function widget:GetValue()
		return value
	end
	function widget:SetValue(newValue, silent)
		expectType(newValue, "string", "Value")
		if not table.find(options, newValue) then
			fail(string.format("Nilai '%s' tidak ada di 'Options'.", newValue))
		end
		choose(newValue, silent)
	end
	function widget:Destroy()
		janitor:Clean()
		container:Destroy()
	end
	attachFlag(window, config, widget)
	return widget
end

function Section:AddInput(config)
	config = readConfig(config)
	local window = self._window
	local title = optionalString(config.Title, "Title", "Input")
	local placeholder = optionalString(config.Placeholder, "Placeholder", "")
	local maxLength = config.MaxLength or 64
	expectType(maxLength, "number", "MaxLength")
	if maxLength < 1 then
		fail("'MaxLength' harus minimal 1.")
	end
	local numeric = config.Numeric == true
	local value = optionalString(config.Default, "Default", "")
	if #value > maxLength then
		fail("'Default' lebih panjang dari 'MaxLength'.")
	end
	if numeric and value ~= "" and tonumber(value) == nil then
		fail("'Default' harus berupa angka karena 'Numeric' aktif.")
	end
	local callback = optionalCallback(config.Callback, "Callback")
	checkFlag(window, config.Flag)
	local janitor = widgetJanitor(window)

	local row = createRow(window, self._body, {
		Window = window,
		Order = nextOrder(self),
		Title = title,
		Description = optionalString(config.Description, "Description", nil),
		ControlWidth = 160,
	})
	local box = make("TextBox", {
		Name = "Box",
		Size = UDim2.new(1, 0, 1, 0),
		Text = value,
		PlaceholderText = placeholder,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row.Control,
	})
	corner(box, 9)
	paint(window, box, "BackgroundColor3", "SurfaceRaised")
	paint(window, box, "TextColor3", "TextPrimary")
	paint(window, box, "PlaceholderColor3", "TextSecondary")
	stroke(window, box, "Border")
	padding(box, 12, 0)

	janitor:Add(box.FocusLost:Connect(function()
		local text = box.Text
		if #text > maxLength then
			text = string.sub(text, 1, maxLength)
		end
		if numeric and text ~= "" and tonumber(text) == nil then
			box.Text = value
			warn(string.format("[DLibrary] Input '%s' hanya menerima angka.", title))
			return
		end
		box.Text = text
		if text ~= value then
			value = text
			safeCall(window, "Input:" .. title, callback, text)
		end
	end))

	local widget = {}
	function widget:GetValue()
		return value
	end
	function widget:SetValue(newValue, silent)
		expectType(newValue, "string", "Value")
		if #newValue > maxLength then
			fail("'Value' lebih panjang dari 'MaxLength'.")
		end
		if numeric and newValue ~= "" and tonumber(newValue) == nil then
			fail("'Value' harus berupa angka karena 'Numeric' aktif.")
		end
		box.Text = newValue
		if newValue == value then
			return
		end
		value = newValue
		if not silent then
			safeCall(window, "Input:" .. title, callback, newValue)
		end
	end
	function widget:Destroy()
		janitor:Clean()
		row.Row:Destroy()
	end
	attachFlag(window, config, widget)
	return widget
end

function Section:AddKeybind(config)
	config = readConfig(config)
	local window = self._window
	local title = optionalString(config.Title, "Title", "Keybind")
	local value = config.Default
	if value ~= nil and not isKeyCode(value) then
		fail("'Default' harus Enum.KeyCode atau nil.")
	end
	local callback = optionalCallback(config.Callback, "Callback")
	local onChanged = optionalCallback(config.OnChanged, "OnChanged")
	checkFlag(window, config.Flag)
	local janitor = widgetJanitor(window)
	local listening = false

	local row = createRow(window, self._body, {
		Window = window,
		Order = nextOrder(self),
		Title = title,
		Description = optionalString(config.Description, "Description", nil),
		Interactive = true,
		ControlWidth = 140,
	})
	local box = make("Frame", { Name = "Box", Size = UDim2.new(1, 0, 1, 0), Parent = row.Control })
	corner(box, 9)
	paint(window, box, "BackgroundColor3", "SurfaceRaised")
	stroke(window, box, function(palette)
		return listening and palette.Accent or palette.Border
	end)
	local keyLabel = textLabel(window, box, {
		Name = "Key",
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		AlignX = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		Wrapped = false,
	})

	local function refresh()
		if listening then
			keyLabel.Text = "Tekan tombol..."
		elseif value then
			keyLabel.Text = value.Name
		else
			keyLabel.Text = "Tidak ada"
		end
		applyTheme(window)
	end

	local function commit(newValue, silent)
		if newValue == value then
			return
		end
		value = newValue
		refresh()
		if not silent then
			safeCall(window, "Keybind:" .. title, onChanged, value)
		end
	end

	janitor:Add(row.Row.Activated:Connect(function()
		listening = not listening
		refresh()
	end))

	janitor:Add(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if window._destroyed then
			return
		end
		-- Jangan mencuri input saat TextBox sedang diketik
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if listening then
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			listening = false
			if input.KeyCode == Enum.KeyCode.Escape then
				refresh()
			else
				commit(input.KeyCode, false)
			end
			return
		end
		if gameProcessed then
			return
		end
		if value and input.KeyCode == value then
			safeCall(window, "Keybind:" .. title, callback, value)
		end
	end))

	refresh()

	local widget = {}
	function widget:GetValue()
		return value
	end
	function widget:SetValue(newValue, silent)
		if newValue ~= nil and not isKeyCode(newValue) then
			fail("'Value' harus Enum.KeyCode atau nil.")
		end
		commit(newValue, silent)
	end
	function widget:Destroy()
		janitor:Clean()
		row.Row:Destroy()
	end
	attachFlag(window, config, widget)
	return widget
end

function Section:AddColorPicker(config)
	config = readConfig(config)
	local window = self._window
	local title = optionalString(config.Title, "Title", "Color")
	local color = config.Default or Color3.fromRGB(255, 182, 41)
	expectType(color, "Color3", "Default")
	local callback = optionalCallback(config.Callback, "Callback")
	checkFlag(window, config.Flag)
	local janitor = widgetJanitor(window)

	local initialHue, initialSat, initialVal = color:ToHSV()

	local container = make("Frame", {
		Name = "ColorPicker",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(self),
		Parent = self._body,
	})
	listLayout(container, { Padding = 6 })

	local row = createRow(window, container, {
		Window = window,
		Order = 1,
		Title = title,
		Description = optionalString(config.Description, "Description", nil),
		Interactive = true,
		ControlWidth = 46,
	})
	local swatch = make("Frame", {
		Name = "Swatch",
		Size = UDim2.fromOffset(46, 26),
		Position = UDim2.new(0, 0, 0.5, -13),
		BackgroundColor3 = color,
		Parent = row.Control,
	})
	corner(swatch, 9)
	stroke(window, swatch, "Border")

	local panel = make("Frame", {
		Name = "Panel",
		Visible = false,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = container,
	})
	paint(window, panel, "BackgroundColor3", "SurfaceRaised")
	corner(panel, 9)
	stroke(window, panel, "Border")
	padding(panel, 12, 12)
	listLayout(panel, { Padding = 8 })

	local preview = make("Frame", {
		Name = "Preview",
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = color,
		LayoutOrder = 0,
		Parent = panel,
	})
	corner(preview, 7)

	local hueSlider, saturationSlider, brightnessSlider
	local function currentColor()
		return Color3.fromHSV(
			math.clamp(hueSlider.GetValue() / 360, 0, 1),
			math.clamp(saturationSlider.GetValue() / 100, 0, 1),
			math.clamp(brightnessSlider.GetValue() / 100, 0, 1)
		)
	end

	local function setColor(newColor, silent)
		color = newColor
		swatch.BackgroundColor3 = newColor
		preview.BackgroundColor3 = newColor
		if not silent then
			safeCall(window, "ColorPicker:" .. title, callback, newColor)
		end
	end

	local function onSliderChanged()
		setColor(currentColor(), false)
	end

	hueSlider = buildSlider(window, panel, {
		Title = "Hue", Min = 0, Max = 360, Step = 1, Default = initialHue * 360, Order = 1, OnChanged = onSliderChanged,
	}, janitor)
	saturationSlider = buildSlider(window, panel, {
		Title = "Saturation", Min = 0, Max = 100, Step = 1, Default = initialSat * 100, Order = 2, OnChanged = onSliderChanged,
	}, janitor)
	brightnessSlider = buildSlider(window, panel, {
		Title = "Brightness", Min = 0, Max = 100, Step = 1, Default = initialVal * 100, Order = 3, OnChanged = onSliderChanged,
	}, janitor)

	janitor:Add(row.Row.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end))

	local widget = {}
	function widget:GetValue()
		return color
	end
	function widget:SetValue(newColor, silent)
		expectType(newColor, "Color3", "Value")
		if newColor == color then
			return
		end
		local hue, sat, bright = newColor:ToHSV()
		hueSlider.SetValue(hue * 360, true)
		saturationSlider.SetValue(sat * 100, true)
		brightnessSlider.SetValue(bright * 100, true)
		setColor(newColor, silent)
	end
	function widget:Destroy()
		janitor:Clean()
		container:Destroy()
	end
	attachFlag(window, config, widget)
	return widget
end

--// Notifikasi
function Window:Notify(config)
	assertAlive(self)
	config = readConfig(config)
	local title = optionalString(config.Title, "Title", "Notification")
	local content = optionalString(config.Content, "Content", "")
	local kind = optionalString(config.Type, "Type", "info")
	local colorToken = NOTIFY_TYPES[kind]
	if not colorToken then
		fail(string.format("Type '%s' tidak dikenal. Pilihan: info, success, warning, error.", kind))
	end
	local imageId = resolveIcon(config.Icon, "Icon")
	local duration = config.Duration or 4
	expectType(duration, "number", "Duration")
	if duration <= 0 then
		fail("'Duration' harus lebih besar dari 0.")
	end
	duration = math.min(duration, MAX_NOTIFICATION_TIME)

	local item = make("Frame", {
		Name = "Notification",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = nextOrder(self),
		Parent = self._notifyStack,
	})
	paint(self, item, "BackgroundColor3", "SurfaceRaised")
	corner(item, 12)
	stroke(self, item, "Border")
	padding(item, 12, 10)
	listLayout(item, { Horizontal = true, Padding = 10 })

	if imageId then
		buildIcon(self, item, imageId, 30, 8, 1)
	else
		-- Titik berwarna sebagai penanda tipe notifikasi
		local dotHolder = make("Frame", {
			Name = "Marker",
			Size = UDim2.fromOffset(10, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			Parent = item,
		})
		local dot = make("Frame", {
			Name = "Dot",
			Size = UDim2.fromOffset(10, 10),
			Position = UDim2.fromOffset(0, 4),
			Parent = dotHolder,
		})
		corner(dot, 5)
		paint(self, dot, "BackgroundColor3", colorToken)
	end

	local textBlock = make("Frame", {
		Name = "Text",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, imageId and -40 or -20, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = item,
	})
	listLayout(textBlock, { Padding = 3 })
	textLabel(self, textBlock, {
		Name = "Title",
		Text = title,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		Size = UDim2.new(1, 0, 0, 0),
		AutoY = true,
		Color = colorToken,
		Order = 1,
	})
	if content ~= "" then
		textLabel(self, textBlock, {
			Name = "Content",
			Text = content,
			TextSize = 13,
			Color = "TextSecondary",
			Size = UDim2.new(1, 0, 0, 0),
			AutoY = true,
			Order = 2,
		})
	end

	table.insert(self._notes, item)
	while #self._notes > MAX_NOTIFICATIONS do
		local oldest = table.remove(self._notes, 1)
		if oldest then
			oldest:Destroy()
		end
	end

	task.delay(duration, function()
		local index = table.find(self._notes, item)
		if index then
			table.remove(self._notes, index)
		end
		if item.Parent then
			item:Destroy()
		end
	end)
	return item
end

--// Dialog: selalu tampil di atas window; window dibuka dan diperbesar jika perlu
function Window:Dialog(config)
	assertAlive(self)
	config = readConfig(config)
	local title = optionalString(config.Title, "Title", "Dialog")
	local content = optionalString(config.Content, "Content", "")
	local confirmText = optionalString(config.ConfirmText, "ConfirmText", "Confirm")
	local cancelText = optionalString(config.CancelText, "CancelText", "Cancel")
	local onConfirm = optionalCallback(config.OnConfirm, "OnConfirm")
	local onCancel = optionalCallback(config.OnCancel, "OnCancel")

	if not self._open then
		self:Show()
	end
	if self._collapsed then
		self:Restore()
	end

	local overlay = make("Frame", {
		Name = "DialogOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Active = true,
		ZIndex = 20,
		Parent = self._frame,
	})
	corner(overlay, 12)

	local card = make("Frame", {
		Name = "Card",
		Size = UDim2.new(1, -32, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 21,
		Parent = overlay,
	})
	make("UISizeConstraint", { MaxSize = Vector2.new(360, 10000), Parent = card })
	paint(self, card, "BackgroundColor3", "Surface")
	corner(card, 14)
	stroke(self, card, "Border")
	padding(card, 18, 18)
	listLayout(card, { Padding = 14 })

	textLabel(self, card, {
		Name = "Title",
		Text = title,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		Size = UDim2.new(1, 0, 0, 0),
		AutoY = true,
		Order = 1,
	})
	if content ~= "" then
		textLabel(self, card, {
			Name = "Content",
			Text = content,
			TextSize = 13,
			Color = "TextSecondary",
			Size = UDim2.new(1, 0, 0, 0),
			AutoY = true,
			Order = 2,
		})
	end

	local buttons = make("Frame", {
		Name = "Buttons",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 38),
		LayoutOrder = 3,
		Parent = card,
	})
	listLayout(buttons, { Horizontal = true, Padding = 10 })

	local function makeButton(text, primary, order)
		local button = make("TextButton", {
			Size = UDim2.new(0.5, -5, 1, 0),
			AutoButtonColor = false,
			Text = text,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			LayoutOrder = order,
			Parent = buttons,
		})
		corner(button, 9)
		if primary then
			hoverable(self, button, "Accent")
			paint(self, button, "TextColor3", "OnAccent")
		else
			hoverable(self, button, "SurfaceRaised")
			paint(self, button, "TextColor3", "TextPrimary")
		end
		pressable(self, button)
		return button
	end

	local cancelButton = makeButton(cancelText, false, 1)
	local confirmButton = makeButton(confirmText, true, 2)

	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		overlay:Destroy()
	end

	cancelButton.Activated:Connect(function()
		close()
		safeCall(self, "Dialog:Cancel", onCancel)
	end)
	confirmButton.Activated:Connect(function()
		close()
		safeCall(self, "Dialog:Confirm", onConfirm)
	end)

	return {
		Close = function()
			close()
		end,
	}
end

function Window:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	for _, running in pairs(self._tweens) do
		running:Cancel()
	end
	self._janitor:Clean()
	self._themed = {}
	self._tabs = {}
	self._notes = {}
	self._flags = {}
	if DLibrary._active == self then
		DLibrary._active = nil
	end
end

--// Public API
function DLibrary:CreateWindow(config)
	config = readConfig(config)
	local title = optionalString(config.Title, "Title", "DLibrary")
	local subtitle = optionalString(config.Subtitle, "Subtitle", "UI Library")
	local palette, themeName = resolveTheme(config.Theme)
	local toggleKey = config.ToggleKey
	if toggleKey ~= nil and not isKeyCode(toggleKey) then
		fail("'ToggleKey' harus Enum.KeyCode atau nil.")
	end
	local logoImage = resolveIcon(config.LogoImage, "LogoImage")
	local size = config.Size or BASE_WINDOW_SIZE
	expectType(size, "Vector2", "Size")
	local playerGui = getPlayerGui()

	-- Hanya satu window utama yang aktif agar tidak ada dua logo
	local previous = DLibrary._active
	if previous and not previous._destroyed then
		warn("[DLibrary] Window sebelumnya masih aktif dan akan di-destroy. DLibrary mendukung satu window utama.")
		previous:Destroy()
	end

	local window = setmetatable({}, Window)
	window._janitor = newJanitor()
	window._themed = {}
	window._tweens = setmetatable({}, { __mode = "k" })
	window._flags = {}
	window._theme = themeName
	window._palette = palette
	window._baseSize = size
	window._tabs = {}
	window._activeTab = nil
	window._notes = {}
	window._open = false
	window._collapsed = false
	window._dragged = false
	window._pos = Vector2.new(0, 0)
	window._size = size
	window._compact = false
	window._destroyed = false

	local gui = make("ScreenGui", {
		Name = "DLibraryWindow",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
	})
	window._gui = gui
	window._janitor:Add(gui)

	-- Frame utama window
	local frame = make("Frame", {
		Name = "Window",
		Active = true,
		ClipsDescendants = true,
		Visible = false,
		Size = UDim2.fromOffset(BASE_WINDOW_SIZE.X, BASE_WINDOW_SIZE.Y),
		Parent = gui,
	})
	paint(window, frame, "BackgroundColor3", "Background")
	corner(frame, 14)
	stroke(window, frame, "Border")
	window._frame = frame
	window._scale = make("UIScale", { Scale = 1, Parent = frame })

	-- Title bar: ikon, judul, dan tombol minimize/close
	local titleBar = make("Frame", {
		Name = "TitleBar",
		Active = true,
		Size = UDim2.new(1, 0, 0, TITLE_HEIGHT),
		Parent = frame,
	})
	paint(window, titleBar, "BackgroundColor3", "Surface")
	window._titleBar = titleBar

	local titleIcon = buildIcon(window, titleBar, logoImage, 30, 9)
	titleIcon.Position = UDim2.fromOffset(12, 8)

	window._titleLabel = textLabel(window, titleBar, {
		Name = "WindowTitle",
		Text = title,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		Size = UDim2.new(1, -160, 0, 20),
		Position = UDim2.fromOffset(52, 5),
		Wrapped = false,
		Truncate = Enum.TextTruncate.AtEnd,
	})
	window._subtitleLabel = textLabel(window, titleBar, {
		Name = "WindowSubtitle",
		Text = subtitle,
		TextSize = 11,
		Color = "TextSecondary",
		Size = UDim2.new(1, -160, 0, 14),
		Position = UDim2.fromOffset(52, 26),
		Wrapped = false,
		Truncate = Enum.TextTruncate.AtEnd,
	})

	local function titleButton(offsetX)
		local button = make("TextButton", {
			Size = UDim2.fromOffset(32, 32),
			Position = UDim2.new(1, offsetX, 0, 7),
			AutoButtonColor = false,
			BackgroundTransparency = 0,
			Text = "",
			Parent = titleBar,
		})
		corner(button, 9)
		hoverable(window, button, "Surface")
		pressable(window, button)
		return button
	end

	local function iconBar(parent, rotation, width)
		local bar = make("Frame", {
			Size = UDim2.fromOffset(width, 2),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Rotation = rotation,
			Parent = parent,
		})
		corner(bar, 1)
		paint(window, bar, "BackgroundColor3", "TextSecondary")
	end

	local minimizeButton = titleButton(-80)
	iconBar(minimizeButton, 0, 12)
	local closeButton = titleButton(-42)
	iconBar(closeButton, 45, 14)
	iconBar(closeButton, -45, 14)

	-- Body: sidebar tab + area konten
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, TITLE_HEIGHT),
		Size = UDim2.new(1, 0, 1, -TITLE_HEIGHT),
		Parent = frame,
	})
	window._body = body

	local sidebar = make("Frame", {
		Name = "Sidebar",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0),
		Parent = body,
	})
	window._sidebar = sidebar

	local tabBar = make("ScrollingFrame", {
		Name = "TabBar",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.XY,
		ScrollBarThickness = 0,
		Parent = sidebar,
	})
	window._tabBar = tabBar
	window._tabPad = padding(tabBar, 10, 10)
	window._tabLayout = listLayout(tabBar, { Padding = 6 })

	local divider = make("Frame", { Name = "Divider", Parent = body })
	paint(window, divider, "BackgroundColor3", "Border")
	window._divider = divider

	local content = make("Frame", { Name = "Content", BackgroundTransparency = 1, Parent = body })
	window._content = content

	-- Notifikasi: di luar frame agar tetap terlihat walau window tertutup
	local notifyStack = make("Frame", {
		Name = "Notifications",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromOffset(300, 0),
		Parent = gui,
	})
	listLayout(notifyStack, { Padding = 8 })
	window._notifyStack = notifyStack

	-- Logo mengambang: selalu terlihat, ketuk untuk membuka atau menutup window
	local logo = make("TextButton", {
		Name = "LogoButton",
		Size = UDim2.fromOffset(LOGO_SIZE, LOGO_SIZE),
		Position = UDim2.fromOffset(LOGO_OFFSET, LOGO_OFFSET),
		AutoButtonColor = false,
		Text = "",
		Parent = gui,
	})
	decorateLogo(window, logo, 14, logoImage, function(palette)
		return window._open and palette.Accent or LOGO_STROKE
	end)
	pressable(window, logo)
	window._logo = logo

	-- Koneksi
	window._janitor:Add(logo.Activated:Connect(function()
		window:Toggle()
	end))
	window._janitor:Add(closeButton.Activated:Connect(function()
		window:Hide()
	end))
	window._janitor:Add(minimizeButton.Activated:Connect(function()
		if window._collapsed then
			window:Restore()
		else
			window:Minimize()
		end
	end))

	local dragging = false
	local dragStart = Vector2.new(0, 0)
	local startPos = Vector2.new(0, 0)
	window._janitor:Add(titleBar.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging = true
			dragStart = input.Position
			startPos = window._pos
			local endedConnection
			endedConnection = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					endedConnection:Disconnect()
				end
			end)
		end
	end))
	window._janitor:Add(UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local delta = input.Position - dragStart
		window._pos = startPos + Vector2.new(delta.X, delta.Y)
		window._dragged = true
		window:_clampPosition()
	end))

	if toggleKey then
		window._janitor:Add(UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed or window._destroyed then
				return
			end
			if UserInputService:GetFocusedTextBox() then
				return
			end
			if input.KeyCode == toggleKey then
				window:Toggle()
			end
		end))
	end

	local sizeOk = pcall(function()
		window._janitor:Add(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			window:_layout()
		end))
	end)
	if not sizeOk then
		warn("[DLibrary] Perubahan ukuran layar memakai ViewportSize kamera.")
	end
	local camera = Workspace.CurrentCamera
	if camera then
		window._janitor:Add(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			window:_layout()
		end))
	end

	gui.Parent = playerGui
	DLibrary._active = window
	window:_layout()
	if config.Open == true then
		window:Show()
	end
	return window
end

function DLibrary:Notify(config)
	local window = DLibrary._active
	if not window or window._destroyed then
		warn("[DLibrary] Notify dilewati karena belum ada window aktif. Panggil DLibrary:CreateWindow terlebih dahulu.")
		return nil
	end
	return window:Notify(config)
end

return DLibrary
