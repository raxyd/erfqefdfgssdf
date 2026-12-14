--[[
    UILib - single-file Roblox UI library

    local UI = loadstring(game:HttpGet("YOUR_RAW_URL"))()

    local Win = UI:CreateWindow({
        Title  = "My Hub",
        Key    = Enum.KeyCode.RightShift, -- toggle visibility
    })

    local Main = Win:CreateTab("Main")
    Main:AddSection("Combat")
    Main:AddButton({ Name = "Say hi", Callback = function() print("hi") end })
    Main:AddToggle({ Name = "God mode", Default = false, Callback = function(v) print(v) end })
    Main:AddSlider({ Name = "Speed", Min = 16, Max = 100, Default = 16, Increment = 1, Callback = print })
    Main:AddDropdown({ Name = "Team", Options = {"Red", "Blue"}, Default = "Red", Callback = print })
    Main:AddTextbox({ Name = "Name", Placeholder = "type...", Callback = print })
    Main:AddKeybind({ Name = "Fly", Default = Enum.KeyCode.F, Callback = function() print("pressed") end })
    Main:AddLabel("Plain text")

    UI:Notify({ Title = "Loaded", Text = "Hub ready", Duration = 4 })
    -- Win:Toggle()  Win:Destroy()
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Library = { Windows = {}, Flags = {} }

local Theme = {
	Background = Color3.fromRGB(24, 24, 30),
	Topbar     = Color3.fromRGB(30, 30, 38),
	Sidebar    = Color3.fromRGB(28, 28, 35),
	Element    = Color3.fromRGB(38, 38, 48),
	Hover      = Color3.fromRGB(48, 48, 60),
	Accent     = Color3.fromRGB(110, 90, 255),
	Text       = Color3.fromRGB(235, 235, 245),
	SubText    = Color3.fromRGB(150, 150, 170),
	Font       = Enum.Font.GothamMedium,
}
Library.Theme = Theme

-- helpers ------------------------------------------------------------------

local function create(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	return inst
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 6) })
end

local function padding(p)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p),
		PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p),
	})
end

local function tween(obj, props, t)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function getParent()
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	local ok, core = pcall(function() return game:GetService("CoreGui") end)
	if ok and core then
		-- test write access
		local t = Instance.new("Folder")
		local wok = pcall(function() t.Parent = core end)
		t:Destroy()
		if wok then return core end
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(handle, target)
	local dragging, startPos, startInput
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = target.Position
			startInput = input.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

local function label(props)
	local l = create("TextLabel", {
		BackgroundTransparency = 1,
		Font = Theme.Font,
		TextSize = 14,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for k, v in pairs(props) do l[k] = v end
	return l
end

-- root gui + notifications -------------------------------------------------

local function getScreenGui()
	if Library._gui and Library._gui.Parent then return Library._gui end
	local gui = create("ScreenGui", {
		Name = "UILib_" .. tostring(math.random(1000, 9999)),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
	})
	gui.Parent = getParent()
	Library._gui = gui

	Library._notifHolder = create("Frame", {
		Name = "Notifications",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 280, 1, -32),
		Parent = gui,
	}, {
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	return gui
end

function Library:Notify(opts)
	opts = opts or {}
	getScreenGui()
	local dur = opts.Duration or 4

	local card = create("Frame", {
		BackgroundColor3 = Theme.Topbar,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = Library._notifHolder,
	}, {
		corner(8),
		padding(10),
		create("UIStroke", { Color = Theme.Accent, Thickness = 1, Transparency = 0.4 }),
		create("UIListLayout", { Padding = UDim.new(0, 2) }),
	})

	local title = label({
		Text = opts.Title or "Notice", Font = Enum.Font.GothamBold,
		Size = UDim2.new(1, 0, 0, 16), TextTransparency = 1, Parent = card,
	})
	local body = label({
		Text = opts.Text or "", TextColor3 = Theme.SubText, TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		TextTransparency = 1, Parent = card,
	})

	tween(card, { BackgroundTransparency = 0 }, 0.2)
	tween(title, { TextTransparency = 0 }, 0.2)
	tween(body, { TextTransparency = 0 }, 0.2)

	task.delay(dur, function()
		tween(card, { BackgroundTransparency = 1 }, 0.25)
		tween(title, { TextTransparency = 1 }, 0.25)
		tween(body, { TextTransparency = 1 }, 0.25)
		task.wait(0.3)
		card:Destroy()
	end)
end

-- window --------------------------------------------------------------------

function Library:CreateWindow(opts)
	opts = opts or {}
	local gui = getScreenGui()
	local Window = { Tabs = {}, Connections = {}, Visible = true }

	local main = create("Frame", {
		Name = "Window",
		BackgroundColor3 = Theme.Background,
		Size = opts.Size or UDim2.new(0, 540, 0, 360),
		Position = UDim2.new(0.5, -270, 0.5, -180),
		ClipsDescendants = true,
		Parent = gui,
	}, {
		corner(10),
		create("UIStroke", { Color = Color3.fromRGB(55, 55, 70), Thickness = 1 }),
	})
	Window.Frame = main

	local topbar = create("Frame", {
		BackgroundColor3 = Theme.Topbar,
		Size = UDim2.new(1, 0, 0, 36),
		Parent = main,
	})
	label({
		Text = opts.Title or "UILib", Font = Enum.Font.GothamBold, TextSize = 15,
		Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -60, 1, 0), Parent = topbar,
	})
	local close = create("TextButton", {
		BackgroundTransparency = 1, Text = "X", Font = Enum.Font.GothamBold, TextSize = 14,
		TextColor3 = Theme.SubText, Size = UDim2.new(0, 36, 1, 0), Position = UDim2.new(1, -36, 0, 0),
		Parent = topbar,
	})
	close.MouseEnter:Connect(function() tween(close, { TextColor3 = Color3.fromRGB(255, 90, 90) }) end)
	close.MouseLeave:Connect(function() tween(close, { TextColor3 = Theme.SubText }) end)
	close.MouseButton1Click:Connect(function() Window:Destroy() end)
	makeDraggable(topbar, main)

	local sidebar = create("ScrollingFrame", {
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 36),
		Size = UDim2.new(0, 130, 1, -36),
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = main,
	}, {
		padding(8),
		create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local content = create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 130, 0, 36),
		Size = UDim2.new(1, -130, 1, -36),
		Parent = main,
	})

	-- toggle key
	if opts.Key ~= false then
		local key = opts.Key or Enum.KeyCode.RightShift
		table.insert(Window.Connections, UIS.InputBegan:Connect(function(input, gp)
			if not gp and input.KeyCode == key then Window:Toggle() end
		end))
	end

	function Window:Toggle(state)
		if state == nil then state = not Window.Visible end
		Window.Visible = state
		main.Visible = state
	end

	function Window:Destroy()
		for _, c in ipairs(Window.Connections) do c:Disconnect() end
		main:Destroy()
		for i, w in ipairs(Library.Windows) do
			if w == Window then table.remove(Library.Windows, i) break end
		end
	end

	function Window:CreateTab(name)
		local Tab = {}

		local btn = create("TextButton", {
			BackgroundColor3 = Theme.Element,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 30),
			Text = name, Font = Theme.Font, TextSize = 14,
			TextColor3 = Theme.SubText,
			AutoButtonColor = false,
			Parent = sidebar,
		}, { corner(6) })

		local page = create("ScrollingFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Visible = false,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.Accent,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			BorderSizePixel = 0,
			Parent = content,
		}, {
			padding(10),
			create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		})

		function Tab:Select()
			for _, t in ipairs(Window.Tabs) do
				t._page.Visible = false
				tween(t._btn, { BackgroundTransparency = 1, TextColor3 = Theme.SubText })
			end
			page.Visible = true
			tween(btn, { BackgroundTransparency = 0, TextColor3 = Theme.Text })
		end
		btn.MouseButton1Click:Connect(function() Tab:Select() end)

		Tab._btn, Tab._page = btn, page
		table.insert(Window.Tabs, Tab)
		if #Window.Tabs == 1 then Tab:Select() end

		local function element(height)
			return create("Frame", {
				BackgroundColor3 = Theme.Element,
				Size = UDim2.new(1, -6, 0, height or 34),
				ClipsDescendants = true,
				Parent = page,
			}, { corner(6) })
		end

		local function flag(o, value)
			if o.Flag then Library.Flags[o.Flag] = value end
		end

		function Tab:AddSection(text)
			label({
				Text = string.upper(text), Font = Enum.Font.GothamBold, TextSize = 11,
				TextColor3 = Theme.Accent, Size = UDim2.new(1, -6, 0, 20), Parent = page,
			})
		end

		function Tab:AddLabel(text)
			local f = element(30)
			local l = label({ Text = text, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -20, 1, 0), TextColor3 = Theme.SubText, Parent = f })
			return { Set = function(_, t) l.Text = t end }
		end

		function Tab:AddButton(o)
			local f = element(34)
			local b = create("TextButton", {
				BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
				Text = o.Name or "Button", Font = Theme.Font, TextSize = 14,
				TextColor3 = Theme.Text, AutoButtonColor = false, Parent = f,
			})
			b.MouseEnter:Connect(function() tween(f, { BackgroundColor3 = Theme.Hover }) end)
			b.MouseLeave:Connect(function() tween(f, { BackgroundColor3 = Theme.Element }) end)
			b.MouseButton1Click:Connect(function()
				tween(f, { BackgroundColor3 = Theme.Accent }, 0.08)
				task.delay(0.1, function() tween(f, { BackgroundColor3 = Theme.Hover }) end)
				if o.Callback then task.spawn(o.Callback) end
			end)
		end

		function Tab:AddToggle(o)
			local f = element(34)
			local state = o.Default == true
			label({ Text = o.Name or "Toggle", Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -70, 1, 0), Parent = f })
			local sw = create("Frame", {
				BackgroundColor3 = state and Theme.Accent or Color3.fromRGB(70, 70, 85),
				Size = UDim2.new(0, 38, 0, 20), Position = UDim2.new(1, -48, 0.5, -10), Parent = f,
			}, { corner(10) })
			local knob = create("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(0, 14, 0, 14),
				Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7), Parent = sw,
			}, { corner(7) })
			local hit = create("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 1, 0), Parent = f })

			local obj = {}
			local function set(v, silent)
				state = v
				tween(sw, { BackgroundColor3 = v and Theme.Accent or Color3.fromRGB(70, 70, 85) })
				tween(knob, { Position = v and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7) })
				flag(o, v)
				if not silent and o.Callback then task.spawn(o.Callback, v) end
			end
			hit.MouseButton1Click:Connect(function() set(not state) end)
			function obj:Set(v) set(v) end
			function obj:Get() return state end
			flag(o, state)
			if state and o.Callback then task.spawn(o.Callback, state) end
			return obj
		end

		function Tab:AddSlider(o)
			local min, max = o.Min or 0, o.Max or 100
			local inc = o.Increment or 1
			local value = math.clamp(o.Default or min, min, max)

			local f = element(48)
			label({ Text = o.Name or "Slider", Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -80, 0, 20), Parent = f })
			local valLbl = label({
				Text = tostring(value), TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -70, 0, 4), Size = UDim2.new(0, 60, 0, 20), TextColor3 = Theme.SubText, Parent = f,
			})
			local bar = create("Frame", {
				BackgroundColor3 = Color3.fromRGB(60, 60, 75),
				Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -20, 0, 6), Parent = f,
			}, { corner(3) })
			local fill = create("Frame", {
				BackgroundColor3 = Theme.Accent,
				Size = UDim2.new((value - min) / (max - min), 0, 1, 0), Parent = bar,
			}, { corner(3) })

			local obj = {}
			local function set(v, silent)
				v = math.clamp(math.floor((v - min) / inc + 0.5) * inc + min, min, max)
				value = v
				valLbl.Text = tostring(v)
				tween(fill, { Size = UDim2.new((v - min) / (max - min), 0, 1, 0) }, 0.05)
				flag(o, v)
				if not silent and o.Callback then task.spawn(o.Callback, v) end
			end

			local dragging = false
			local function fromInput(input)
				local a = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
				set(min + (max - min) * a)
			end
			bar.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					fromInput(input)
				end
			end)
			table.insert(Window.Connections, UIS.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end))
			table.insert(Window.Connections, UIS.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					fromInput(input)
				end
			end))

			function obj:Set(v) set(v) end
			function obj:Get() return value end
			flag(o, value)
			return obj
		end

		function Tab:AddTextbox(o)
			local f = element(34)
			label({ Text = o.Name or "Textbox", Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(0.4, 0, 1, 0), Parent = f })
			local box = create("TextBox", {
				BackgroundColor3 = Theme.Background,
				Position = UDim2.new(0.4, 0, 0.5, -12), Size = UDim2.new(0.6, -10, 0, 24),
				Text = o.Default or "", PlaceholderText = o.Placeholder or "",
				PlaceholderColor3 = Theme.SubText, TextColor3 = Theme.Text,
				Font = Theme.Font, TextSize = 13, ClearTextOnFocus = false, Parent = f,
			}, { corner(5) })
			box.FocusLost:Connect(function(enter)
				flag(o, box.Text)
				if o.Callback then task.spawn(o.Callback, box.Text, enter) end
			end)
			flag(o, box.Text)
			return { Set = function(_, t) box.Text = t end, Get = function() return box.Text end }
		end

		function Tab:AddKeybind(o)
			local f = element(34)
			local current = o.Default
			label({ Text = o.Name or "Keybind", Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -90, 1, 0), Parent = f })
			local b = create("TextButton", {
				BackgroundColor3 = Theme.Background, Size = UDim2.new(0, 70, 0, 24),
				Position = UDim2.new(1, -80, 0.5, -12),
				Text = current and current.Name or "None", Font = Theme.Font, TextSize = 12,
				TextColor3 = Theme.Text, AutoButtonColor = false, Parent = f,
			}, { corner(5) })

			local listening = false
			b.MouseButton1Click:Connect(function()
				listening = true
				b.Text = "..."
			end)
			table.insert(Window.Connections, UIS.InputBegan:Connect(function(input, gp)
				if listening and input.UserInputType == Enum.UserInputType.Keyboard then
					listening = false
					if input.KeyCode == Enum.KeyCode.Escape then
						current = nil
						b.Text = "None"
					else
						current = input.KeyCode
						b.Text = current.Name
					end
					flag(o, current)
					if o.Changed then task.spawn(o.Changed, current) end
				elseif not gp and current and input.KeyCode == current then
					if o.Callback then task.spawn(o.Callback) end
				end
			end))
			return { Get = function() return current end }
		end

		function Tab:AddDropdown(o)
			local options = o.Options or {}
			local selected = o.Default
			local HEAD, ITEM = 34, 26
			local open = false

			local f = element(HEAD)
			label({ Text = o.Name or "Dropdown", Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(0.5, 0, 0, HEAD), Parent = f })
			local valLbl = label({
				Text = selected and tostring(selected) or "Select...", TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, -28, 0, HEAD), TextColor3 = Theme.SubText, Parent = f,
			})
			local arrow = label({
				Text = "v", TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.new(1, -24, 0, 0), Size = UDim2.new(0, 20, 0, HEAD), TextColor3 = Theme.SubText, Parent = f,
			})
			local head = create("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 0, HEAD), Parent = f })

			local list = create("ScrollingFrame", {
				BackgroundColor3 = Theme.Background,
				Position = UDim2.new(0, 6, 0, HEAD),
				Size = UDim2.new(1, -12, 0, 0),
				BorderSizePixel = 0, ScrollBarThickness = 2,
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
				Parent = f,
			}, { corner(5), create("UIListLayout", { Padding = UDim.new(0, 2) }) })

			local function openHeight()
				return HEAD + math.min(#options, 5) * (ITEM + 2) + 6
			end

			local obj = {}
			local function select(v, silent)
				selected = v
				valLbl.Text = tostring(v)
				flag(o, v)
				if not silent and o.Callback then task.spawn(o.Callback, v) end
			end

			local function setOpen(state)
				open = state
				arrow.Text = state and "^" or "v"
				tween(f, { Size = UDim2.new(1, -6, 0, state and openHeight() or HEAD) })
				list.Size = UDim2.new(1, -12, 0, math.min(#options, 5) * (ITEM + 2))
			end

			local function build()
				for _, c in ipairs(list:GetChildren()) do
					if c:IsA("TextButton") then c:Destroy() end
				end
				for _, opt in ipairs(options) do
					local ob = create("TextButton", {
						BackgroundColor3 = Theme.Element, BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, ITEM), Text = tostring(opt),
						Font = Theme.Font, TextSize = 13, TextColor3 = Theme.Text,
						AutoButtonColor = false, Parent = list,
					}, { corner(4) })
					ob.MouseEnter:Connect(function() tween(ob, { BackgroundTransparency = 0 }) end)
					ob.MouseLeave:Connect(function() tween(ob, { BackgroundTransparency = 1 }) end)
					ob.MouseButton1Click:Connect(function()
						select(opt)
						setOpen(false)
					end)
				end
			end
			build()

			head.MouseButton1Click:Connect(function() setOpen(not open) end)

			function obj:Set(v) select(v) end
			function obj:Get() return selected end
			function obj:Refresh(newOptions)
				options = newOptions
				build()
				if open then setOpen(true) end
			end
			flag(o, selected)
			return obj
		end

		return Tab
	end

	table.insert(Library.Windows, Window)
	return Window
end

function Library:Destroy()
	for _, w in ipairs(self.Windows) do
		for _, c in ipairs(w.Connections) do c:Disconnect() end
	end
	if self._gui then self._gui:Destroy() end
	self.Windows = {}
end

return Library
