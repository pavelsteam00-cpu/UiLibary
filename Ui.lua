local Ui = (function()
    local GuiService    = game:GetService("GuiService")
    local Players       = game:GetService("Players")
    local Teams         = game:GetService("Teams")
    local Input         = game:GetService("UserInputService")
    local TweenService  = game:GetService("TweenService")
    local RunService    = game:GetService("RunService")
    local HttpService   = game:GetService("HttpService")
    local TextService   = game:GetService("TextService")

    local player = Players.LocalPlayer
    local Ui, Section = {}, {}
    Ui.__index, Section.__index = Ui, Section

    local error_ui
    local last_error_text, last_error_at
    local reporting_error = false

    local function report_failure(origin, failure)
        local message = tostring(failure or "unknown error")
        local entry = tostring(origin) .. ": " .. message
        local window = error_ui
        if window and not window.destroyed then window.lastError = entry end
        local now = os.clock()
        if reporting_error or (last_error_text == entry and last_error_at and now - last_error_at < 5) then return end
        last_error_text, last_error_at = entry, now
        reporting_error = true
        warn(entry)
        reporting_error = false
    end

    local function safe(fn, ...)
        if type(fn) ~= "function" then return false end
        local ok, result, extra = pcall(fn, ...)
        if not ok then report_failure("ui", result) end
        return ok, result, extra
    end

    local white = Color3.fromRGB(255, 255, 255)
    local textMeasureBounds = Vector2.new(100000, 100000)
    local hudWidth, hudRowHeight, hudChrome = 150, 24, 40
    local watermarkWidth = 450
    local hudMargin, hudGap = 8, 8

    local function configOperation(callback)
        local ok, success, err = pcall(callback)
        if not ok then return false, tostring(success) end
        return success, err
    end

    local function finite(value)
        return type(value) == "number" and value == value
            and value > -math.huge and value < math.huge
    end

    local function headshot(userId)
        if not finite(userId) or userId <= 0 then return "" end
        return ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(userId)
    end

    local defaults = {
        background = Color3.fromRGB(8, 8, 8),
        sidebar    = Color3.fromRGB(12, 12, 12),
        panel      = Color3.fromRGB(12, 12, 12),
        raised     = Color3.fromRGB(19, 19, 19),
        hover      = Color3.fromRGB(27, 27, 28),
        text       = Color3.fromRGB(242, 242, 244),
        muted      = Color3.fromRGB(151, 151, 154),
        outline    = Color3.fromRGB(26, 26, 29),
        accent     = Color3.fromRGB(255, 255, 255),
        ink        = Color3.fromRGB(8, 11, 19),
    }

    local iconAssetIds = {
        target = "128590305982695",
        eye = "96696498191573",
        settings = "124479878555648",
        users = "10747373426",
        search = "10734943674",
        chevron = "10709790948",
        activity = "10709752035",
        wifi = "10747382504",
        clock = "10709805144",
        keyboard = "10723416765",
        ["shield-check"] = "10734951367",
        ["user-check"] = "10747371901",
        focus = "10723377537",
        movement = "6034754445",
    }

    local iconAliases = {
        combat = "target", visuals = "eye", esp = "eye",
        menu = "settings", gear = "settings", players = "users", hub = "settings",
        ["chevron-down"] = "chevron",
        movment = "movement",
    }

    local function create(class, properties, parent)
        local x = Instance.new(class)
        if x:IsA("TextLabel") or x:IsA("TextButton") or x:IsA("TextBox") then
            x.Font = Enum.Font.ArialBold
        end
        if (not properties or properties.BorderSizePixel == nil) and x:IsA("GuiObject") then
            x.BorderSizePixel = 0
        end
        if properties then
            for k, v in pairs(properties) do
                pcall(function() x[k] = v end)
            end
        end
        if class == "ImageLabel" or class == "ImageButton" then
            x.ImageColor3 = white
        end
        if parent then
            pcall(function() x.Parent = parent end)
        end
        return x
    end

    local function round(x, r)
        if not x or not x.Parent then return end
        local c = x:FindFirstChildOfClass("UICorner") or create("UICorner", {}, x)
        if c then c.CornerRadius = UDim.new(0, math.min(2, r or 2)) end
        return c
    end

    local function pill(x)
        local c = round(x)
        if c then c.CornerRadius = UDim.new(0, 2) end
    end

    local function circle(x)
        local c = round(x)
        if c then c.CornerRadius = UDim.new(.5, 0) end
    end
    local function softSquare(x)
        local c = round(x)
        if c then c.CornerRadius = UDim.new(0, 12) end
    end

    local function pad(x, l, r, t, b)
        if not x then return end
        create("UIPadding", {
            PaddingLeft   = UDim.new(0, l or 0),
            PaddingRight  = UDim.new(0, r or l or 0),
            PaddingTop    = UDim.new(0, t or 0),
            PaddingBottom = UDim.new(0, b or t or 0),
        }, x)
    end

    local function layout(x, gap, horizontal)
        if not x then return end
        return create("UIListLayout", {
            Padding       = UDim.new(0, gap or 8),
            SortOrder     = Enum.SortOrder.LayoutOrder,
            FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        }, x)
    end

    local function clone(t)
        local r = {}
        for _, v in ipairs(t or {}) do table.insert(r, v) end
        return r
    end

    local function invoke(callback, ...)
        if type(callback) ~= "function" then return end
        local ok, err = pcall(callback, ...)
        if not ok then report_failure("callback", err) end
        return ok, err
    end

    local function clamp(v, a, b) return math.clamp(tonumber(v) or a, a, b) end

    local keyboardKeys = {}
    pcall(function()
        for _, key in ipairs(Enum.KeyCode:GetEnumItems()) do
            if key ~= Enum.KeyCode.Unknown then keyboardKeys[key.Name:lower()] = key end
        end
    end)

    local keyAliases = {
        ctrl = "LeftControl", control = "LeftControl",
        ["left ctrl"] = "LeftControl", ["right ctrl"] = "RightControl",
        shift = "LeftShift", alt = "LeftAlt", spacebar = "Space",
        ["1"] = "One", ["2"] = "Two", ["3"] = "Three", ["4"] = "Four",
        ["5"] = "Five", ["6"] = "Six", ["7"] = "Seven", ["8"] = "Eight",
        ["9"] = "Nine", ["0"] = "Zero",
        ["mouse left"] = "MouseButton1", ["mouse right"] = "MouseButton2",
        ["mouse middle"] = "MouseButton3",
        mb1 = "MouseButton1", mb2 = "MouseButton2", mb3 = "MouseButton3",
    }

    local function keyOf(name)
        if typeof(name) == "EnumItem" then name = name.Name end
        if type(name) ~= "string" then return nil end
        name = name:gsub("^%s+", ""):gsub("%s+$", "")
        name = keyAliases[name:lower()] or name
        local key = keyboardKeys[name:lower()]
        if key then return key end
        for _, button in ipairs({"MouseButton1", "MouseButton2", "MouseButton3"}) do
            if name:lower() == button:lower() then return Enum.UserInputType[button] end
        end
    end

    local function inputKey(input)
        if not input then return nil end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if input.KeyCode ~= Enum.KeyCode.Unknown then return input.KeyCode.Name end
        elseif input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.MouseButton2
            or input.UserInputType == Enum.UserInputType.MouseButton3 then
            return input.UserInputType.Name
        end
    end

    local function shown(x)
        while x and not x:IsA("ScreenGui") do
            if x:IsA("GuiObject") and x.Visible == false then return false end
            x = x.Parent
        end
        return x ~= nil
    end

    local function keyName(key)
        local map = {
            MouseButton1 = "Mouse Left", MouseButton2 = "Mouse Right",
            MouseButton3 = "Mouse Middle",
            LeftControl  = "Left Ctrl", RightControl = "Right Ctrl",
        }
        return map[key] or key
    end

    local function menuName(value)
        return (tostring(value or ""):gsub("%f[%a]%l", string.upper))
    end

    local function watermarkName(value)
        local name = tostring(value or "UI"):match("^%s*(.-)%s*$")
        return name ~= "" and name or "UI"
    end

    local function featureName(name, section)
        local function strip(value)
            return (tostring(value or ""):gsub("%f[%a][Ee][Nn][Aa][Bb][Ll][Ee]%f[%A]", "")
                :gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", ""))
        end
        local text = strip(name)
        if text == "" and section then text = strip(section.title) end
        return menuName(text ~= "" and text or "toggle")
    end

    local function cleanName(s)
        s = tostring(s or "default"):gsub("^%s+", ""):gsub("%s+$", "")
        s = s:gsub("%.[jJ][sS][oO][nN]$", ""):gsub("[^%w_%-]", "_"):sub(1, 48)
        if s == "auto" then s = "_auto" end
        return s ~= "" and s or "default"
    end

    function Ui:_connect(signal, fn)
        if not signal or type(fn) ~= "function" then return nil end
        local ok, connection = pcall(function()
            return signal:Connect(function(...)
                if self.destroyed or self.destroying then return end
                local success, failure = pcall(fn, ...)
                if not success then report_failure("event", failure) end
            end)
        end)
        if ok and connection then
            table.insert(self.connections, connection)
            return connection
        end
        if not ok then report_failure("connection", connection) end
        return nil
    end

    function Ui:SetErrorHandler(callback)
        self._errorHandler = type(callback) == "function" and callback or nil
        if self.lastError and self._errorHandler then
            pcall(self._errorHandler, self.lastError)
        end
    end

    function Ui:_tween(x, props, duration, style, instant)
        if self.destroyed or not x or not x.Parent then return end
        instant = instant or self._instantUpdate == true
        safe(function()
            local active = self.tweens[x]
            local info
            for property, value in pairs(props) do
                local previous = active and active[property]
                if previous then
                    if not instant and self.tweenGoals[previous] == value
                        and previous.PlaybackState == Enum.PlaybackState.Playing then
                        continue
                    end
                    active[property] = nil
                    self.tweenGoals[previous] = nil
                    pcall(function() previous:Cancel() end)
                end
                if instant then
                    if x[property] ~= value then x[property] = value end
                elseif x[property] ~= value then
                    active = self.tweens[x] or active or {}
                    self.tweens[x] = active
                    info = info or TweenInfo.new(duration or .45, style or self.easing, Enum.EasingDirection.Out)
                    local t = TweenService:Create(x, info, {[property] = value})
                    active[property] = t
                    self.tweenGoals[t] = value
                    t.Completed:Once(function()
                        self.tweenGoals[t] = nil
                        if active[property] == t then active[property] = nil end
                        if not next(active) and self.tweens[x] == active then self.tweens[x] = nil end
                    end)
                    t:Play()
                end
            end
        end)
    end

    function Ui:_changeText(x, text, silent)
        if self.destroyed or not x or not x.Parent then return end
        safe(function()
            text = tostring(text or "")
            if x.Text == text then
                if silent and x.TextTransparency ~= 0 then
                    self:_tween(x, {TextTransparency = 0}, nil, nil, true)
                end
                return
            end
            x.Text = text
            if not silent then
                x.TextTransparency = .45
                self:_tween(x, {TextTransparency = 0}, .25, Enum.EasingStyle.Sine)
            else
                self:_tween(x, {TextTransparency = 0}, nil, nil, true)
            end
        end)
    end

    function Ui:_bind(x, property, role, transform)
        if not x then return end
        if property == "ImageColor3" then
            x.ImageColor3 = white
            return
        end
        local entry = {x = x, property = property, role = role, transform = transform}
        table.insert(self.bindings, entry)
        safe(function()
            x[property] = transform and transform(self.colors[role]) or self.colors[role]
        end)
        return entry
    end

    function Ui:_frame(parent, props, role)
        local x = create("Frame", props, parent)
        if role then self:_bind(x, "BackgroundColor3", role) end
        return x
    end

    function Ui:_text(parent, text, size, role)
        local x = create("TextLabel", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Text = tostring(text or ""), Font = Enum.Font.ArialBold,
            TextSize = (size or 12) + 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
        }, parent)
        if typeof(role) == "Color3" then
            x.TextColor3 = role
        else
            self:_bind(x, "TextColor3", role or "text")
        end
        return x
    end

    function Ui:CreateRingOverlay()
        local gui = self.gui
        local anchor = Vector2.new(.5, .5)
        local center = UDim2.fromScale(.5, .5)
        local function frame(parent, z, size)
            return self:_frame(parent, {
                AnchorPoint = anchor, Position = center, Size = size,
                BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z,
            })
        end
        local ring = frame(gui, 500, UDim2.fromOffset(0, 0))
        ring.Visible = false
        circle(ring)
        local outline = create("UIStroke", {Thickness = 1.5}, ring)
        local outerRing = frame(gui, 499, UDim2.fromOffset(0, 0))
        outerRing.Visible = false
        circle(outerRing)
        local outerStroke = create("UIStroke", {Thickness = 1, Color = Color3.new(0, 0, 0)}, outerRing)
        local innerRing = frame(gui, 499, UDim2.fromOffset(0, 0))
        innerRing.Visible = false
        circle(innerRing)
        local innerStroke = create("UIStroke", {Thickness = 1, Color = Color3.new(0, 0, 0)}, innerRing)
        local dots, glow, layers, smooth
        local dotParts, dotStrokes = {}, {}
        local dotColor, dotTransparency, dotOutlined
        local lastRadius, lastColor, lastTransparency, lastStyle, lastFilled, lastFill
        local lastVisible, lastGlowing, lastGlowSize, lastGlowFade, lastOutlined
        local dotCount, layersPerSide = 80, 12
        local api = {}
        function api:IsVisible()
            return ring.Visible
        end
        function api:Update(radius, color, transparency, style, filled, fill, visible, glowing, glowSize, glowFade, outlined)
            if radius == lastRadius and color == lastColor and transparency == lastTransparency
                and style == lastStyle and filled == lastFilled and fill == lastFill
                and visible == lastVisible and glowing == lastGlowing and glowSize == lastGlowSize
                and glowFade == lastGlowFade and outlined == lastOutlined then return end
            lastRadius, lastColor, lastTransparency, lastStyle, lastFilled, lastFill =
                radius, color, transparency, style, filled, fill
            lastVisible, lastGlowing, lastGlowSize, lastGlowFade, lastOutlined =
                visible, glowing, glowSize, glowFade, outlined
            local diameter = 2 * radius
            ring.Size = UDim2.fromOffset(diameter, diameter)
            ring.Visible = visible
            outerRing.Size = UDim2.fromOffset(diameter + 3, diameter + 3)
            outerRing.Visible = visible and outlined == true and style == "circle"
            innerRing.Size = UDim2.fromOffset(math.max(0, diameter - 3), math.max(0, diameter - 3))
            innerRing.Visible = outerRing.Visible
            if not visible then
                if glow then glow.Visible = false end
                smooth = nil
                return
            end
            outline.Color = color
            outline.Transparency = style == "circle" and transparency or 1
            outerStroke.Transparency = transparency
            innerStroke.Transparency = transparency
            ring.BackgroundColor3 = color
            ring.BackgroundTransparency = filled and 1 - (1 - transparency) * (1 - fill) or 1
            local dotted = style == "dotted"
            if dotted and not dots then
                dots = frame(ring, 501, UDim2.fromScale(1, 1))
                for i = 1, dotCount do
                    local angle = i * (2 * math.pi / dotCount)
                    local dot = frame(dots, 501, UDim2.fromOffset(3, 3))
                    dot.Position = UDim2.fromScale(.5 + .5 * math.cos(angle), .5 + .5 * math.sin(angle))
                    circle(dot)
                    dotParts[i] = dot
                    dotStrokes[i] = create("UIStroke", {Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 1}, dot)
                end
            end
            if dots then
                dots.Visible = dotted
                if dotted and (dotColor ~= color or dotTransparency ~= transparency or dotOutlined ~= outlined) then
                    for i, dot in ipairs(dotParts) do
                        dot.BackgroundColor3 = color
                        dot.BackgroundTransparency = transparency
                        dotStrokes[i].Transparency = outlined and transparency or 1
                    end
                    dotColor, dotTransparency, dotOutlined = color, transparency, outlined
                end
            end
            local pixels = 30 * glowSize
            local showGlow = glowing and radius > 0 and transparency < .999 and pixels > .5 and glowFade < 1
            if showGlow and not glow then
                glow = frame(gui, 501, UDim2.fromOffset(0, 0))
                layers = table.create(layersPerSide * 2)
                for _, side in ipairs({-1, 1}) do
                    for i = 1, layersPerSide do
                        local layer = frame(glow, 501 + i, UDim2.fromOffset(0, 0))
                        circle(layer)
                        layers[#layers + 1] = {
                            frame = layer,
                            stroke = create("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, layer),
                            side = side,
                            step = i / layersPerSide,
                        }
                    end
                end
            end
            if glow then
                glow.Visible = showGlow
                if showGlow then
                    local thickness = math.max(pixels / layersPerSide * 2.2, .8)
                    local opacity = (1 - glowFade) * (1 - transparency)
                    for _, layer in ipairs(layers) do
                        local size = diameter + 2 * layer.side * pixels * layer.step
                        layer.frame.Visible = size > thickness
                        if layer.frame.Visible then
                            layer.frame.Size = UDim2.fromOffset(size, size)
                            layer.stroke.Color = color
                            layer.stroke.Thickness = thickness
                            layer.stroke.Transparency = 1 - (1 - layer.step) ^ 2 * opacity
                        end
                    end
                    glow.Position = ring.Position
                end
            end
        end
        function api:Move(point, delta)
            if not gui.IgnoreGuiInset then point -= game:GetService("GuiService"):GetGuiInset() end
            if not smooth or (point - smooth).Magnitude < .05 then
                smooth = point
            else
                smooth = smooth:Lerp(point, 1 - math.exp(-15 * delta))
            end
            local position = UDim2.fromOffset(smooth.X, smooth.Y)
            if ring.Position ~= position then ring.Position = position end
            if outerRing.Position ~= position then outerRing.Position = position end
            if innerRing.Position ~= position then innerRing.Position = position end
            if glow and glow.Visible and glow.Position ~= position then glow.Position = position end
        end
        return api
    end

    function Ui:_gradient(x)
        return create("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(180, 180, 190)),
        }, x)
    end

    function Ui:_glow(parent, radius)
        local parts = {}
        for i, extra in ipairs(radius and radius >= 25 and {10, 6, 3} or {16, 10, 5}) do
            local f = self:_frame(parent, {
                BackgroundTransparency = 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset((radius and radius >= 25 and 4 or 0) - extra / 2, (radius and radius >= 25 and 4 or 0) - extra / 2),
                Size = UDim2.new(1, extra - (radius and radius >= 25 and 8 or 0), 1, extra - (radius and radius >= 25 and 8 or 0)), ZIndex = 1,
            }, "accent")
            if radius and radius >= 25 then softSquare(f) else round(f, radius + extra / 2) end
            parts[i] = f
        end
        return function(enabled, instant)
            safe(function()
                for i, f in ipairs(parts) do
                    local a = enabled and (.96 - i * .035) or 1
                    if instant then f.BackgroundTransparency = a
                    else self:_tween(f, {BackgroundTransparency = a}, .4, Enum.EasingStyle.Sine) end
                end
            end)
        end
    end

    local function snowPixels()
        local rows = {
            "",
            "",
            "",
            ".466.//////+++",
            ".25./////////////////////+//.421.//////////////////+//++/++/++/+//++/++/99+78999+9++",
            ".25.///++////////////////9++89+//////++/++////////////////.410.//////++/99+99+9++99+78+78+89+78+78+99+89+99+7896796899++++/+/////",
            ".23.////////////+/////9++89+++/789789++////9++9++++/++/++/+//++/++///////.260.//////////////////++/.138.//////////////////+//88+9++99+89+89+78+67989+88+89+89+9++78+89+9++9++////////////+//+++.1.///.3.//////+///////////",
            ".22.///++/+////////++/++/89+78989+5796799++++/9++++/99+++/++/9++78999+++/+/////666.256./////////////////////9++89+9++99+.10.///.124.//////////////////9++++/89+99+9+/9++89+68978978+89+89+99+99+78967978989+++/++/89+9++99+99+///9++++//////////9++9++++/89+++///////",
            ".20.//////++/++/++/9++++/9+/9++78978989+78967999+9++99+++/99+78999+89+67978967989+67999+99+9++++////.114.///.1.///////////////.2.///.127.//////////////////+//9++89+57967978+9+/+//+//+//9+////+//+///////////+//++////.118.////////////////////////+//++/9++78978978+9++89+9++89+78978+78989+99+89+89+89+89+89+78+78999+89+89+9++89+9+/9+/++///////+//++/9+++//99++//+//////////////.83.////////////////////////////////////+9+",
            ".19.//////+//++/++/+//++/89+89+78978+89+88+57857978978989+9++89+88+89+78957856857957946868978978+89++++++/9++.112.///////////////++/9+/++////////////////99+0z0.121.//////////////////++/++/99+89+57857967988+78989+9++99+99+99+89+++///////89+++/++/++////+++.114.++////9+////+///////////9++89+78989+89+67957878989+78978967967957978978978967978+78+68978978978967989+9++99+99+9++++/++/9++99+89++++9++89+89+9+++//++////+//+//999.79.+++/////////+//++/++////++/++/++///////++/++////.10.mnnoop",
            ".3.x15136679+////////++////////////////////////////+//++////++/++/99+88+67956846835846856835867978999+89+99+78967978999+67978989+89+78978989+78989+78957978999++//9++///////////////.101./////////++/9+///////++/89+78+78989+9++++/++/89+78+++///////.93./////////////////////+//++/99+//////.12./////////9++99+++////9++89+89+88+78+57945857857867967989+9+++//++/9++9++99+99+78+88+9++9++89++//+//++/+/////.1.778.106.//////++/9++9++78989+///+//9++89+68945857946835824735835835846846856824735725756846889+56857868967957957956967967946868978+89+6796799++9++78968978989+89+9++++/89+++/++/99+++////++////.72.///////////////99+89+89+///+//89+89+///++/++/99+89+9++89+89+//////.3.//////89+137036567",
            ".2.346247689+//++/++/++/++////++/++/9+/9++++///////++////+/////++/89+++/67956835813724724735724735867967978978+67956878989+3584684684684685687895797897894684686899++78978989+99+++////////////////.79.///////////////.10.///////////////+/////99+//////9++78978978999+9++89+89+78967978999+///////////////.87.///////////////+/////++/99+99+679679///++/++/555.9./////////9++++/88+78978967946835857856835735735846889+67978978989+78989+89+78967957967967957967978989+89+89+9++++////////////////.101./////////++/89+56878978999+789578468247036468026136y15026z26z25y15z26357z26z160360362472474582472572474682473573586794685794684686796897895794683585684685686899++78978+99+99+99+78978989+++/788.69.//////+//++/99+9++78978+89+99+9++78978989+89+9++89+57967967989+99+9++/////////++/99+89+568247679",
            ".2.78+46878989+89+89+89+89++++9++89+89+88+89++/////++/99+99+789679468579358147z26y15x05y25036036026136358358147247147136147z26y15y15z26z2624735735778+78957946857989+56846889+89+9++++/++/+//9++89+99+///.74.////////////+//++/++/78+89++////////.2.+++////////////////////////9++++/67989+9++99+68957989+9++89+56857946835835756878989+++/89+89+9+++////////////////////.2.///.57.///.2.+++.7.//////.3.//////////////////+//89+89+89+88+67978946846868999+67978+889.6.///99+++/++/++/99+789468247358358147036036z26x15z26z2624735825714724735735846857957835803614713703624746857989+9++78+++/9++++/++///////++////+//89+9+/.77.///++/++/++/++/++/++/////////////////////////////////////++/9++89+46856835845856846835835724735889+++/78967956889+99+89+579458568468137x05x05z25y15y15y15z26y15137036247137247147468358247247036136247036y15z26036036358468468358468358458357458679679679++/.9.///////////////777777++/222.48./////////++/+//9++78957935835824746835846846856989+67956846857935845867988+89+89+89+679579679568247468",
            ".1.99+57803603646856857846867935757967924725746867978+789578579468458247147247137036247468468789789136147468137247136136026z26vz4uy3x15z26z26x05x05y1503624724724724735814735867956857967967978967957946889+89++++.8./////////.58.//////++/89+89+9++67957968946835825767967978989+99+9++9++89+99+89+89+9++99+689789468468468578568357147147357247568679247247z2514767978999+89+9++78+99+78+99+89+89+89+89+++/+//++/89+++/++////////////////++/+++.44.//////+//++/9++////////////+////////++/++/////////////++/++/++/9++++/89+89+89+78978+579458458358136z26136247147358568778.4.///9++9++89+78+57989+78968956867988+89+789578468247036x05x0513689+568147036247137147036y15136036137x0503613724745846835878988+78989+78989+67978967967978999+99++++89+9++667.8.+++///.57./////////++/99+78+57935835846835767989+9++//////+///////////+//89+89+789358458247z26y15z2502624778988+78999+89+++/89+89++++9++++/99+9++9++99+89+78+68946857978978967967989+78967989+78967968935857846824746856878+78+789789689579579147036z26137136z26026036036247357458679.5.+++//////++/9++89+89+78978978+99+88+++/89+89+89+889677.29.000.9./////////++/+//89+89+789247358247147036136147036z26136247136147026z26247036036357468357468357147036036x0502646889+",
            ".1.89+468y1514778989+89+++/89+78956835846857956846867989+88+67957899+++/67989+78978+78967989+++/++/++////++/9++99+///++/9++78967956878989+789036026y15x05x05w04vz4x15x15y15y15257z26136136036036036026z2603635778989+89+89+++/+//9++68978957835857999+9+/9++++////++/++///////.27.///++/++/9++9++99+++//////////.8.//////++/89+89+67946835835746846868978+5796794583571361472474587894583583584683584583581371361471374685683572476795686899++9++++/89+57846824713603646835724735735824724703624735846846878956846846856878988+99+89+67956889+89+78+89+99+++/989.17.999.17.//////99+88+67935835757989+57967978989+99+89+89+78967978967989+78+679789568468468357357136136147247357147y15vz4w04z25026y1513635878++//++/99+89+57935735857889+++/+//+//99+++/++////+//++/+//++/78957956878+9++89+88+99+++/+++89+68957889+9++++/9++89+99+9++++/78+7896795684586795783571470261361472475685684684684685689++9+/+//9++89+89+6797896797899++++/9++89+++/999.48.//////+//78+78978967935824713635835767935713725757968978957978978+78978967957968978+78978957935846857989+78978967978967946856867989+89+78978978989+78+78978+789++///////+//++/++/+++9++///+//++/9++9++89+89+99+9++++////++/++/++/+//89+88++++568136x05wz4x05z26y15x05w04w05y15y15z26579++/9++9+/++/99+679789679458247357137147137147578789789468458568568679344.21./////////++/99+78978999+9++++/9++99+++////+//9++89+89+78+789689468357257z2645867989+++/9++89+67967935813724714724746889+9++89+9+/89+89+89+579247147137x05036789++/",
            "55699+789026z266797899++9++//////++/++/++/++////9+++++9++++/99+9+++/////++/9++78956846845835856857967989+99+89+++/9++99+89+99+89+7897897899++679679578568247357257147247579036147247247579579568357468257y1503614746845856845856846835813614724714746846835846867956867978978+9+///////+//.1.999///.13./////////.3.///9+/89+89+89+78989+89+9++++/++/+++888.5.++/++/89+99+68967946846857967967968978989+78+++/++/99+78+6796896797896796794684683576797895794686799++++////++/99+9++///+/////++/++/+++++/++/9++57924735835835824724746824735824714724735735824713735735846867989+57946867957856856889+78978989+9++999.12.+++99+89+67999+++////9++666.8.+++++/++/++/89+46824724724724724746868945824746846846846856835835745846856867935845835856857825746856857989+78989+99+689468468789468y250361373586897895793581361475789++9++9++89+99+68968967957957957946845845856856845846845846878978978978989+78978989+89+9++++////++/++/99+++/+/////++/++/+//++/99+568137357247789568358036z2614745856878967956867935746845825724735735703625767989++/////.28.999999//////+++777.2.+++///++/9+++++////////////89+78+67935824724703613767989+99+67978978978989+67935713713603624788+///9++9++99+89+88+67967978967978978+689468357147579247147468468358458468468468568468468679++/89+78967967989+9++89+89+89+89+89+99+89+89+99+99+9++9++89+67988+68957989+67978978988+679568579578247257247136z2602614757967968978957956835745824713735803613624746878999+78989+89+89+67967989+89+999.3.777666.10.+/////9++89+68989+89+78967967978956846846857878978978+78957967946835835846867989+99+78978988+78978967957957889+89+89+89+89+89+99+9++89+78978+9+++//+//++/89+78+78956824746889+",
            "9+/++/89+247y1524735856857878978967978989+78+99+88+78989+68978988+78+789568468357026z26x05x05x15z2603645835835756856868967956835724724713646856856857978967978989+78978+68967967967957978968968967978968956857835835835746845824756878956856889+78968956856867946846867989+67967978+99+89+89+89+89+78989+99+9++++/++////++/9++67978978978+68946857878999+99+89+89+67967946835878989+78978978957989+9++9++++/+//++/67956867978+9++67935846846846856835735724724735767967967978989+78978978978978978+99+9+/89+89+78978978989+99+99+78+89+89+89+89+78+68978967967989+78989+9++///9++99+89+89+89+68978978978957946835867989+78+89+89+89+89+78957957978957846856846846856867989+///+//.2./////////++/99+78968978956856824746856867945856888+9+/++/++/++/99+89+89+89+57846856845824724725735835878989+78978+78989+78+67978967978978978++//9++++/+++7899++++/++/++/+//++/99+89+67967968946856835724756856867967967999+9++78968978+78+++/99+679468357136247147z26z26026z26y15x05w04x15z26y15x05x15y15y1513645824724724724735767956857967968978978989+9++9++9++9++9++99+89+89+88+789789++/9++89+67967967946846868978978978956867989+68946814714702602624724746878989+78989+99+89+++/9+++//++/+//////////////////////////9++89+9++////////////+//9++++/78967957856857935767978+67946846845856889+++/89+89+78+67967989+468468468679789689357036z26z2624746867989+57935867999+//////++/789679578468358247357358358137036z26y15x05y15y15x05z26z26z26136036147137247357357357579468358247247358568789579468468679679679568789++/78+67946824714724714713724703625756867956846857856867999+67956867967967999+9+/89+78+88+88+89+89+99+78+78957856888+45856824724724735824735746867967978989+88+67989+9++99+++/+//.4.//////9++67956868946845856856867946856846856846846856867957868978999+9++9++78+9++89+++/78+89+78+568357147z26026z2602614735746845835845856846856846867978968968967957967914714735878+112",
            "+//9++468z26y15x05y15z26z26136147147247247357358468357357257358247137z26y15x05vz4uy4sx3uy4ty3sx2sx3tx3uy4w04w04x15y15247358026y15y15x05w04z26026036247247247357358357458247247247137z26026z26z26z26z26357036y15wz4x05vz4w04x05137036247026136136136137036136026036036036257247137247458468468468468247458357468578679789568568136036136136z26z26z26147468358147036y15y15uy4uy4x05z15z25z26036z25036z26137247468358247036y15z26036y15wz4w04vz4w05w04vy4uy4uy3tx3uy3vz4x15z2603635713714724724735745846824724735803603603624724746824724724724746825724713613724756846867957978989+789468468468358358458358357358468458357357247247247136026y15x05x15x05y15z26y15z26z25y15z26137358358568468458358357026x04y15y15y15036y15036036026136y15026137257136247026z26z26y25y15026137358357147y15y1513703624745856867989+88+78989+78978988+67967978957978978+89+679578679579568357247137z26z26x05vz4tx3sx3tx3tx3wz4z2513756878989+89+89+89+789468136z26y15uy3w04w05wz4tx3sx3sx3qv1pu1pu1qv2sx3rw2sx2sx3tx3sx3tx3ty3vz4x04y15036x15026y15137147247147247468468468578578468358468468358458579579679579679468357357247357147z25y15z15y15026z2624735835714703602603603624703602603635835756868957846867967988+7897897897895784683573583583575799++67956835789+247036y15y15y15w04y15y15vz4x05z25036137357247036247136247247137247247247036y15vz4sx3sw2rv2qv1rw2vz4y1535867978989+89+789679679468468147026y15w04x05x05w05wz4wz4tx3tx3tx3sx3sx3sx3sx3uy3uy4uy4w04w05z26z26y15x05y15137137z26z26z26026036137147357137247247247247137247137036z26y15z26y15w04vz4vz4tx3vz4x05y15x05x05y15x05y15y15x05y25z26036247679468568568468568578789468147026036y15z26x05vy4uy4wz4uy4uy3tx3w04y15z26z26x05y15y15y15z26036z26036579568468247679679568358036036z26y15x15y15y15026z26z25x05w05036137z26147357468679679789789789679679468357468137y15vz4vz4tx3sw2qv2rw2tx3uy3w04x15z26036z26z26247358468247247579247147y15w05z2657989+xxy",
            "77889+247x15vz4uy4ty3uy4tx3uy3vz4x05y15y15z26z25z25y15026y15y15y15x05uy3sw2rw2ou1pu1pu1pu1glsglslqxnt0ou1rw2qv1sw2sw2ty3uy3ty3tx3sw2sw2sx2sw2tx3uy3w04uy4vz4x05w04w04w05vz4x05tx3sw2qv2qv2pu1pu1rw2otzqv2mrxintbgmaek.1.bfl.1.ilrosylpujns.4.mqwptykouqv0ty3uy4tx3qu0vz4w04y15y15y25y15x05z26x15z25y15x04ux1wz3y15qtylpufinimreimknskotjnsfinoquloseim.8.dhmgkpehmlpu.2.dhlfimilpfimehmhkqinsdhmeiocgmaekejqlqxhmt.2.dioglrfkrjnupu1tx3vz4wz4vz4tx3uy3vz4w04w04uy3uy3tx3tx3tx3tx3sx3uy3vz4vz4w05vz4vz4w04247036w04x05x05x05x15z26036z26147357036z26026z25x15y15x15x05w04x05x15x15vz4tx3qtyquzosxdhmgkq.2.cfk.1.jnskotknshlq.8.ehmquyqtyfin.3.cgldgleinmpvquyfinehm.3.ehm.8.ilqmqujntimsgjpimsqv1sx3vz4x05x05036147147036137137147137036z25z26026147036036z26y15z26y15w04vz4uy3qv1nsyjoubfk.6.aejnqww04036247036036137147y15uy4sx3rw2pu1rw2ou1ot0kpxjovdho.5.cgmdipinujpwkqxpu1ns0pu1rw2uy3tx3sx3sx2tx3vz4x15x15x05w05x15z26z26137568036y15z26026z26z26136z26036z26z26x05wz4y15x15vz4ux3kou.5.einlotlpt.1.cgkcfkkoulpumqvorwnqvquzy15y15036357z25z26036136247147136z26z26137x15tw0w04rv0osxmpuoqvnqunqvorwnqvloslotbfj.8.imrfinknqeim.2.gjnlotimsdgm.2.einimsglshls.7.quzw04y15z26z26036z26y15z26y15wz4vz4uy3qv2qv2qv1pu1nt0ns0pu1ou1ou1ot0ou1pu1pu1rv2rw2qv2rw2uy3uy3uy3vz4uy4uy3x05wz4vz4wz4w04wz4x05x15w04x05x05x05x05z25w05x05w04w04vz4uy3tx3uy3ty3qv2pu1ot0jpwpu1pu1pu0kpvfjpbfkbfkintejobflhlrnrxty3w04y15z26026026z25x15x05vz4ty3qu0lpvcgm.1.bfkdhn.6.fkqimrjmsilq.4.hkqhlrcflfjofindgk.2.dgkmpttw0lpt.5.cglehlcglfiodhn.2.imrtx2tx3vz4x05y15z26z25z26136136z26z26x05w04w04ty3rw2pu1rw2nt0jpwaflZeldiplrypu1sw2sw2vz4tx3uy4vz4x05x15w04w04x15y15vz4sx3tx3y1567989+xxy",
            "wxz89+468y15sx2pu1ou1ns0ms0ou1qv2ty3ty3vz4vz4vz4vz4uy3vz4tx3rw2sx2vz4qv1lszjpx.9.ejqjpylrzms0nt0nt0pu1nt0ou1pu1ot1pu1nt0ou1qv1qv1pu1qv2rv2pu1ot1pu1pu1kqx.31.cfkhlqvz4rw2jntqv1imsnsynsyosy.52.lqxpu1ot1nt0ms0ns0nt0ot1lqxafl.1.ejp.2.bfkfkqmrzot0pu1pu1pu1rv2sw2uy3sx3rw2rv2sw2tx3sx3uy3uy3uy3vz4vz4vz4sx3tx3sw2qv2pv1pv1rw2qv1pu1qv2ou1dhn.56.cgnnt0nt0qv2sw2rw2rw2sw2tx3uy3tx3qv2pu1tx3tx3tx3tx3tx3tx3rw2rw2nsyhmscgl.14.kouqv2qv2ty3tx3qv1qv2pu1pu1nt0chokpwZdk.17.dipmrzot0ou1pu1ou1qv1sw2rw2rw2tx3vz4tx3uy3uy3vy4vz4ty3uy3vz4vz4wz4wz4tx3tx3uy3uy3pu1lrymrylpw.21.mrww04y15koulousw1mrxuy3uy3kns.1.dgk.48.jouqv2qv2sx2sx3tx3uy3rw2qv2qv2pv1mrzdiqbgn.4.chndiohnvnt0kqzms0nt0ot1ms0nt0ou1pu1qv2rw2uy3sx2vz4tx3sw2sw2sw2sw2ty3tx3tx3sw2sx3sx2tx3uy4sx3sx3rw2tx3rw2rw2pu1pv1rv2mry.15.bflqv1tx3uy3uy3tx3sx3ou1msz.51.cglpu1rw2sw2w04uy4sw2sx3rw2rw2pu1nt0jpxafm.8.hnulrzns0ou1qv2qv2rw2tx3rw2qv2pu1ou1nt0pu1rv2vz4468789ijk",
            "nop679578z26sx3pu1ot1.3.flrou1pu1qv2rv2rw2sw2rv2pu1pu1pu1pu1jpwcgm.148.dipkpwns0nt0ou1ou1ms0ou1ot1ou1pu1ot1ou1qv2pu1pu1ou1lrznt0jovbgn.78.aej.28.bgn.28.Zekgmtkqyms0ms0ot1rw2qv2qv1qv2pu1ot0ot1pu1pu1qv1qv2sx3rw2jovfkq.90.glslqxpu1pu1ms0inv.15.diqekrgmukqyms0nt0pu1ou1pu1pv1sw2pu1qv1rw2qv1qv2rw2pu1ou1pu1pu1qv1qv2pv1ot0ot1nszhms.23.gjodhmbfk.59.ejobgminuhmtfkr.16.Zelinvlqymrzjowiovfks.1.fkrqv1qv2y15247579jkm",
            "iij568147x05rw2pu1fkp.7.ejqjpxkqylryejq.167.afm.146.bhogmtkqzkrznt0ms0kqzgmt.2.eipdipeipein.120.fkrhmulr0nt0ot1nt0ms0ot1ou1pu1nt0ot1nt0ns0lqxchm.1.ejpcgn.118.rv1tx3y15357568opr",
            "ppq89+468y15sx3qv1.598.dhnrw2x05247568uvx",
            "utu///89+036wz4lpv.599.pu1vz4247789rst",
            "rrr///689026vz4.600.eiprw2026568llm",
            "mmm++/568z26sw2.601.qv2y15357",
            ".1.346789358tx3.601.vz4y15ghj",
            ".1.vwx689036osz.601.rv1wz4",
            ".1.noq358x05cgm.601.aflvy4",
            ".1.uwy247wz4.603.nqv",
            ".1.137358nqu",
            ".1.z26y15",
            ".1.x15lpu",
            ".1.tw0",
            ".1.hik",
            "",
        }
        local digits = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local channel = {}
        for i = 1, 64 do
            channel[digits:byte(i)] = math.round((i - 1) * 255 / 63)
        end
        local pixels = buffer.create(610 * 36 * 4)
        for y, row in ipairs(rows) do
            local offset, i = (y - 1) * 610 * 4, 1
            while i <= #row do
                if row:byte(i) == 46 then
                    local stop = assert(row:find(".", i + 1, true))
                    offset += 4 * assert(tonumber(row:sub(i + 1, stop - 1)))
                    i = stop + 1
                else
                    local r, g, b = row:byte(i, i + 2)
                    buffer.writeu8(pixels, offset, channel[r])
                    buffer.writeu8(pixels, offset + 1, channel[g])
                    buffer.writeu8(pixels, offset + 2, channel[b])
                    buffer.writeu8(pixels, offset + 3, 255)
                    offset += 4
                    i += 3
                end
            end
        end
        return pixels
    end

    local function snowTexture(pixels)
        local image
        local ok, content = pcall(function()
            local size = Vector2.new(610, 36)
            image = game:GetService("AssetService"):CreateEditableImage({Size = size})
            if not image then return nil end
            image:WritePixelsBuffer(Vector2.zero, size, pixels)
            return Content.fromObject(image)
        end)
        if ok and content then return image, content end
        if image then image:Destroy() end
        return nil, nil
    end

    local function snowStrips(parent, pixels, count)
        local gradient = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(.30, Color3.fromRGB(245, 248, 252)),
            ColorSequenceKeypoint.new(.53, Color3.fromRGB(221, 231, 244)),
            ColorSequenceKeypoint.new(.67, Color3.fromRGB(244, 249, 253)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(158, 182, 214)),
        })
        for i = 0, count - 1 do
            local x = math.clamp(math.floor((i + .5) * 610 / count), 3, 606)
            local top, bottom
            for y = 0, 35 do
                if buffer.readu8(pixels, (610 * y + x) * 4 + 3) > 0 then
                    top, bottom = top or y, y + 1
                end
            end
            if top then
                local strip = create("Frame", {
                    BackgroundColor3 = white, Active = false, Selectable = false,
                    Position = UDim2.fromScale(i / count, top / 36),
                    Size = UDim2.fromScale(1 / count, (bottom - top) / 36),
                }, parent)
                create("UIGradient", {Color = gradient, Rotation = 90}, strip)
            end
        end
    end

    function Ui:SetSnow(enabled)
        if self.destroyed or self.destroying then return end
        self.snowEnabled = enabled ~= false
        if self._syncSnow then
            self._syncSnow()
            return
        end
        if not self.snowEnabled then return end

        local pixels = snowPixels()
        local image, content = snowTexture(pixels)
        if image then
            self.gui.Destroying:Once(function() image:Destroy() end)
        end

        local function trim(parent, name, height, rise, count, z)
            local props = {
                Name = name, BackgroundTransparency = 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset(-2, -rise), Size = UDim2.new(1, 4, 0, height),
                Active = false, Selectable = false, Interactable = false, ZIndex = z,
            }
            if content then
                local label = create("ImageLabel", props)
                local ok = pcall(function() label.ImageContent = content end)
                if ok then
                    label.Parent = parent
                    return label
                end
                label:Destroy()
            end
            local layer = create("CanvasGroup", props, parent)
            snowStrips(layer, pixels, count)
            return layer
        end

        local target = self.window
        local cap = trim(target.Parent, "WindowSnow", 34, 14, 180, target.ZIndex + 1)
        local mark = trim(self.watermark, "WatermarkSnow", 24, 10, 132, 20)
        local keys = trim(self.keybindPanel, "KeybindSnow", 20, 9, 60, 20)
        local fadeProperty = cap:IsA("ImageLabel") and "ImageTransparency" or "GroupTransparency"

        local height, rise = cap.Size.Y.Offset, -cap.Position.Y.Offset
        local function align()
            if not target.Parent or not cap.Parent then return end
            local p, a, size = target.Position, target.AnchorPoint, target.Size
            local factor = self.windowScale.Scale
            local top = (p.Y.Scale - a.Y * size.Y.Scale * factor) * self.viewport.Y + p.Y.Offset - a.Y * size.Y.Offset * factor
            local lift = math.min(rise * factor, math.max(0, top) + 2 * factor)
            cap.AnchorPoint = Vector2.new(a.X, 0)
            cap.Position = UDim2.new(
                p.X.Scale, p.X.Offset + (4 * a.X - 2) * factor,
                p.Y.Scale - a.Y * size.Y.Scale * factor, p.Y.Offset - a.Y * size.Y.Offset * factor - lift
            )
            cap.Size = UDim2.new(size.X.Scale * factor, (size.X.Offset + 4) * factor, 0, height * factor)
        end
        local function sync()
            cap.Visible = self.snowEnabled and target.Visible
            cap[fadeProperty] = target.GroupTransparency
            mark.Visible = self.snowEnabled
            keys.Visible = self.snowEnabled
        end
        self._syncSnow = sync
        self.gui.Destroying:Once(function() self._syncSnow = nil end)
        for _, prop in ipairs({"Position", "AnchorPoint", "Size"}) do
            self:_ownedConnect(target, target:GetPropertyChangedSignal(prop), align)
        end
        self:_ownedConnect(target, target.Parent:GetPropertyChangedSignal("Size"), align)
        self:_ownedConnect(target, self.windowScale:GetPropertyChangedSignal("Scale"), align)
        self:_ownedConnect(target, target:GetPropertyChangedSignal("Visible"), sync)
        self:_ownedConnect(target, target:GetPropertyChangedSignal("GroupTransparency"), sync)
        target.Destroying:Once(function() cap:Destroy() end)
        align()
        sync()
    end

    function Ui:_edgeGlow(target)
        local layers = {}
        for index = 1, 8 do
            local extra = 16 - index * 2
            local frame = self:_frame(target.Parent, {
                Name = target.Name .. "EdgeGlow" .. index,
                BackgroundTransparency = 1, BorderSizePixel = 0,
                Active = false, ZIndex = 0,
            })
            round(frame, 6)
            local stroke = create("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                Thickness = 3,
            }, frame)
            self:_bind(stroke, "Color", "accent")
            layers[index] = {frame = frame, stroke = stroke, extra = extra,
                alpha = 0.9825 - (index / 8) ^ 2 * 0.10}
        end
        local function sync()
            if not target.Parent then return end
            local anchor, position, size = target.AnchorPoint, target.Position, target.Size
            local fade = target:IsA("CanvasGroup") and target.GroupTransparency or 0
            for _, layer in ipairs(layers) do
                local extra = layer.extra
                layer.frame.AnchorPoint = anchor
                layer.frame.Position = position + UDim2.fromOffset(
                    extra * (anchor.X - .5), extra * (anchor.Y - .5))
                layer.frame.Size = size + UDim2.fromOffset(extra, extra)
                layer.frame.Visible = target.Visible
                layer.stroke.Transparency = layer.alpha + (1 - layer.alpha) * fade
            end
        end
        for _, property in ipairs({"Position", "Size", "AnchorPoint", "Visible"}) do
            self:_ownedConnect(target, target:GetPropertyChangedSignal(property), sync)
        end
        if target:IsA("CanvasGroup") then
            self:_ownedConnect(target, target:GetPropertyChangedSignal("GroupTransparency"), sync)
        end
        sync()
        return layers
    end

    function Ui:_icon(parent, kind, size, role)
        local image
        if type(kind) == "number" then
            image = "rbxassetid://" .. tostring(math.floor(kind))
        elseif type(kind) == "string" then
            local raw = kind:gsub("^%s+", ""):gsub("%s+$", "")
            if raw:match("^rbxassetid://%d+$") then image = raw
            elseif raw:match("^https?://") then image = raw
            elseif raw:match("^%d+$") then image = "rbxassetid://" .. raw
            else kind = raw:lower():gsub("^lucide%-", ""); kind = iconAliases[kind] or kind end
        else
            kind = "users"
        end
        local runner = kind == "movement" or kind == "movment"
        local assetId = iconAssetIds[kind]
        if runner then
            image = ""
        elseif not image then
            if not assetId then kind = "users"; assetId = iconAssetIds.users end
            image = "rbxassetid://" .. assetId
        end

        local host = parent
        local owned = {}
        local inset = parent:FindFirstChildOfClass("UIPadding")
        if inset then
            host = self:_frame(parent, {
                Name = "IconLayer", BackgroundTransparency = 1,
                BorderSizePixel = 0, Active = false, ZIndex = 5,
            })
            local function align()
                safe(function()
                    local l, r, t, b = inset.PaddingLeft, inset.PaddingRight, inset.PaddingTop, inset.PaddingBottom
                    host.Position = UDim2.new(-l.Scale, -l.Offset, -t.Scale, -t.Offset)
                    host.Size = UDim2.new(
                        1 + l.Scale + r.Scale, l.Offset + r.Offset,
                        1 + t.Scale + b.Scale, t.Offset + b.Offset
                    )
                end)
            end
            align()
            for _, property in ipairs({"PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom"}) do
                local c = self:_connect(inset:GetPropertyChangedSignal(property), align)
                if c then table.insert(owned, c) end
            end
        end

        local root = self:_frame(host, {
            Name = "Icon_" .. kind, BackgroundTransparency = 1,
            BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, .5),
            Position = UDim2.fromScale(.5, .5),
            Size = UDim2.fromOffset(26, 26),
            ZIndex = 5, Active = false, ClipsDescendants = false,
        })
        create("UIScale", {Scale = (tonumber(size) or 20) / 26}, root)

        local sprite = create("ImageLabel", {
            Name = "IconImage", BackgroundTransparency = 1,
            BorderSizePixel = 0, Image = image, ImageColor3 = white,
            Size = UDim2.fromScale(1, 1), ZIndex = 5, Active = false,
        }, root)

        local runnerParts
        if runner then
            runnerParts = {}
            local function piece(x, y, w, h, rotation)
                local part = create("Frame", {
                    BackgroundColor3 = white, BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(.5, .5),
                    Position = UDim2.fromOffset(x + 1, y + 1),
                    Size = UDim2.fromOffset(w, h), Rotation = rotation or 0,
                    Active = false, ZIndex = 5,
                }, sprite)
                pill(part)
                runnerParts[#runnerParts + 1] = part
            end
            local function segment(x1, y1, x2, y2, thickness)
                local dx, dy = x2 - x1, y2 - y1
                piece((x1 + x2) * .5, (y1 + y2) * .5,
                    math.sqrt(dx * dx + dy * dy) + thickness, thickness,
                    math.deg(math.atan2(dy, dx)))
            end
            piece(16.8, 4, 5.4, 5.4)
            segment(13.5, 9.2, 10.1, 14.3, 4.5)
            segment(12.8, 9.1, 8.2, 8.5, 3.4)
            segment(8.2, 8.5, 4.4, 11.8, 3.4)
            segment(14, 9.7, 17.2, 13, 3.4)
            segment(17.2, 13, 21.2, 10.5, 3.4)
            segment(10.1, 14.3, 6.8, 18.9, 3.5)
            segment(6.8, 18.9, 3, 18.9, 3.5)
            segment(10.5, 14.4, 16, 16.6, 3.5)
            segment(16, 16.6, 14.6, 21.8, 3.5)
        end

        local function setTint(color)
            if not sprite.Parent then return end
            color = color or white
            if runnerParts then
                for _, part in ipairs(runnerParts) do
                    if part.BackgroundColor3 ~= color then part.BackgroundColor3 = color end
                end
            elseif sprite.ImageColor3 ~= color then
                sprite.ImageColor3 = color
            end
        end

        local paint
        if type(role) == "string" and role ~= "" then
            paint = function()
                safe(setTint, self.colors[role] or white)
            end
            paint()
            table.insert(self.repaint, paint)
        end

        root.Destroying:Once(function()
            for _, connection in ipairs(owned) do
                pcall(function() connection:Disconnect() end)
                local index = table.find(self.connections, connection)
                if index then table.remove(self.connections, index) end
            end
            if paint then
                local index = table.find(self.repaint, paint)
                if index then table.remove(self.repaint, index) end
            end
        end)

        return root, setTint
    end

    local function presetColor(preset)
        preset = type(preset) == "string" and preset:lower() or "default"
        if preset == "yellow" then return Color3.fromRGB(255, 196, 92) end
        if preset == "red" then return Color3.fromRGB(210, 45, 55) end
        return nil
    end

    function Ui:_button(parent, text, isTab, preset)
        local b = create("TextButton", {
            BackgroundColor3 = self.colors.raised, BorderSizePixel = 0,
            Text = menuName(text), TextColor3 = presetColor(preset) or self.colors.text,
            Font = Enum.Font.ArialBold, TextSize = 12, AutoButtonColor = false,
        }, parent)
        round(b, 4)
        if not isTab and not presetColor(preset) then self:_bind(b, "TextColor3", "text") end
        local scale = create("UIScale", {Scale = 1}, b)
        local owned = {}
        local function connect(signal, callback)
            local connection = self:_connect(signal, callback)
            if connection then table.insert(owned, connection) end
        end
        local hover = false
        local function repaint()
            safe(function()
                local selected = b:GetAttribute("Selected")
                self:_tween(b, {
                    BackgroundColor3 = selected and self.colors.accent
                        or (isTab and self.colors.sidebar
                            or (hover and self.colors.hover or self.colors.raised)),
                    BackgroundTransparency = 0,
                }, .3)
                if isTab then
                    self:_tween(b, {TextColor3 = selected and self.colors.ink or (hover and self.colors.text or self.colors.muted)}, .16)
                end
            end)
        end
        connect(b.MouseEnter, function() hover = true repaint() end)
        connect(b.MouseLeave, function() hover = false repaint() self:_tween(scale, {Scale = 1}, .3) end)
        connect(b.MouseButton1Down, function() self:_tween(scale, {Scale = .985}, .15) end)
        connect(b.MouseButton1Up, function() self:_tween(scale, {Scale = 1}, .35, Enum.EasingStyle.Quint) end)
        connect(b:GetAttributeChangedSignal("Selected"), repaint)
        table.insert(self.repaint, repaint)

        b.Destroying:Once(function()
            for _, c in ipairs(owned) do
                pcall(function() c:Disconnect() end)
                local i = table.find(self.connections, c)
                if i then table.remove(self.connections, i) end
            end
            local i = table.find(self.repaint, repaint)
            if i then table.remove(self.repaint, i) end
            for index = #self.bindings, 1, -1 do
                local x = self.bindings[index].x
                if x == b then table.remove(self.bindings, index) end
            end
        end)
        return b
    end

    function Ui:_softFill(parent, radius, fullArea)
        local glow = self:_frame(parent, {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = false,
            Size = UDim2.fromScale(1, 1),
            ZIndex = parent.ZIndex,
        })
        if fullArea then
            local inset = parent:FindFirstChildOfClass("UIPadding")
            if inset then
                local l, r, t, b = inset.PaddingLeft, inset.PaddingRight, inset.PaddingTop, inset.PaddingBottom
                glow.Position = UDim2.new(-l.Scale, -l.Offset, -t.Scale, -t.Offset)
                glow.Size = UDim2.new(1 + l.Scale + r.Scale, l.Offset + r.Offset,
                    1 + t.Scale + b.Scale, t.Offset + b.Offset)
            end
        end
        if radius and radius >= 25 then softSquare(glow) else round(glow, radius or 4) end
        create("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, .6),
                NumberSequenceKeypoint.new(.5, 0),
                NumberSequenceKeypoint.new(1, .6),
            }),
        }, glow)
        return glow
    end

    function Ui:_hoverGlow(button, radius, fullArea)
        local glow
        local repaint = function()
            if glow and glow.Parent and glow.BackgroundColor3 ~= self.accent then
                glow.BackgroundColor3 = self.accent
            end
        end
        local enterConnection = self:_connect(button.MouseEnter, function()
            if not glow then
                glow = self:_softFill(button, radius, fullArea)
                table.insert(self.repaint, repaint)
            end
            repaint()
            self:_tween(glow, {BackgroundTransparency = .88}, .16)
        end)
        local leaveConnection = self:_connect(button.MouseLeave, function()
            if glow then self:_tween(glow, {BackgroundTransparency = 1}, .2) end
        end)
        button.Destroying:Once(function()
            local index = table.find(self.repaint, repaint)
            if index then table.remove(self.repaint, index) end
            for _, connection in ipairs({enterConnection, leaveConnection}) do
                if connection then
                    connection:Disconnect()
                    local index = table.find(self.connections, connection)
                    if index then table.remove(self.connections, index) end
                end
            end
        end)
    end

    function Ui:_input(parent, placeholder, text, role, keepFocusColor)
        local x = create("TextBox", {
            BackgroundColor3 = self.colors[role or "background"], BorderSizePixel = 0,
            ClearTextOnFocus = false, Text = tostring(text or ""),
            PlaceholderText = placeholder or "", TextSize = 12,
            Font = Enum.Font.ArialBold, TextXAlignment = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, 0, 0, 30),
        }, parent)
        self:_bind(x, "BackgroundColor3", role or "background")
        self:_bind(x, "TextColor3", "text")
        self:_bind(x, "PlaceholderColor3", "muted")
        round(x, 4); pad(x, 12, 10)
        if not keepFocusColor then
            self:_ownedConnect(x, x.Focused, function() self:_tween(x, {BackgroundColor3 = self.colors.hover}, .25) end)
            self:_ownedConnect(x, x.FocusLost, function() self:_tween(x, {BackgroundColor3 = self.colors[role or "background"]}, .35) end)
        end
        return x
    end

    function Ui:_hudCard(name, position, anchor, width, height)
        local panel = self:_frame(self.hudLayer, {
            Name = name, BorderSizePixel = 0, Position = position,
            AnchorPoint = anchor, Size = UDim2.fromOffset(width, height),
        }, "panel")
        round(panel, 6)
        self:_edgeGlow(panel)
        local header = self:_frame(panel, {
            Name = "Header", BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, math.min(height, 32)),
        }, "raised")
        round(header, 6)
        if height > 32 then
            self:_frame(header, {
                BorderSizePixel = 0,
                Position = UDim2.new(0, 0, 1, -4),
                Size = UDim2.new(1, 0, 0, 4),
            }, "raised")
        end
        return panel, header
    end

    function Ui:_hudTitle(header, text, counter, icon, iconRole)
        local left = 12
        if icon then
            local holder = self:_frame(header, {
                BackgroundTransparency = 1, BorderSizePixel = 0,
                Position = UDim2.new(1, -26, 0, 9),
                Size = UDim2.fromOffset(14, 14), ZIndex = 3,
            })
            local iconRoot = self:_icon(holder, icon, 14, iconRole or "accent")
            if iconRole then
                local sprite = iconRoot:FindFirstChild("IconImage")
                if sprite then
                    local function paint()
                        safe(function()
                            if sprite.Parent then
                                sprite.ImageColor3 = self.colors[iconRole] or white
                            end
                        end)
                    end
                    paint()
                    table.insert(self.repaint, paint)
                    iconRoot.Destroying:Once(function()
                        local i = table.find(self.repaint, paint)
                        if i then table.remove(self.repaint, i) end
                    end)
                end
            end
        end
        local title = self:_text(header, menuName(text), 12, "accent")
        title.Name = "Title"
        title.Position = UDim2.fromOffset(left, 0)
        title.Size = UDim2.new(1, -(left + (counter and 64 or 36)), 0, 32)
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextYAlignment = Enum.TextYAlignment.Center
        title.TextWrapped = false
        title.TextTruncate = Enum.TextTruncate.AtEnd
        title.ClipsDescendants = true
        title.ZIndex = 3
        if not counter then return title end
        local count = self:_text(header, "0", 11, "accent")
        count.Name = "Count"
        count.AnchorPoint = Vector2.new(1, 0)
        count.Position = UDim2.new(1, -12, 0, 0)
        count.Size = UDim2.fromOffset(44, 32)
        count.TextXAlignment = Enum.TextXAlignment.Right
        count.TextYAlignment = Enum.TextYAlignment.Center
        count.TextWrapped = false
        count.TextTruncate = Enum.TextTruncate.AtEnd
        count.ClipsDescendants = true
        count.ZIndex = 3
        return title, count
    end

    function Ui:_createHUD(options)
        self.hudLayer = self:_frame(self.root, {
            Name = "Hud", BackgroundTransparency = 1,
            BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 250,
        })
        self.watermarkEnabled = options.Watermark ~= false
        self.keybindListEnabled = options.KeybindList ~= false
        self.hudName = watermarkName(options.WatermarkName or options.Title)
        self.keybindRows = {}
        self.keybindDirty = true
        self.keybindVisibleCount = 0
        self.hudStatsDirty = true
        self.frameCount = 0; self.frameElapsed = 0; self.statsElapsed = 0
        self.fps = 0
        self.playerCount = #Players:GetPlayers()
        self.clock = os.date("%H:%M:%S")

        self.watermark = self:_hudCard("Watermark", UDim2.fromOffset(hudMargin / self.scale, hudMargin / self.scale), Vector2.zero, watermarkWidth, 30)
        self.watermark.Visible = self.watermarkEnabled
        self.watermarkTitle = self:_text(self.watermark, self.hudName, nil, "accent")
        self.watermarkTitle.TextXAlignment = Enum.TextXAlignment.Center
        self.watermarkTitle.TextTruncate = Enum.TextTruncate.AtEnd
        self.watermarkItems = {{label = self.watermarkTitle}}
        self.watermarkStats = {}
        local statIcons = {"activity", "wifi", "users", "clock"}
        for i = 1, 4 do
            local label = self:_text(self.watermark, "", 11, "text")
            label.TextXAlignment = Enum.TextXAlignment.Center
            label.TextTruncate = Enum.TextTruncate.AtEnd
            self.watermarkStats[i] = label
            local icon = self:_icon(self.watermark, statIcons[i], 12, "accent")
            table.insert(self.watermarkItems, {label = label, icon = icon})
        end

        local panel, header = self:_hudCard("keybinds", UDim2.new(0, hudMargin / self.scale, 1, -hudMargin / self.scale - hudChrome), Vector2.zero, hudWidth, hudChrome)
        self.keybindPanel = panel
        panel.Visible = self.keybindListEnabled
        self:_hudTitle(header, "keybinds", false, "keyboard")
        local manipulationStatus = self:_text(self.root, "Manipulation: Idle (0%)", 12, "text")
        manipulationStatus.Name = "ManipulationStatus"
        manipulationStatus.AnchorPoint = Vector2.new(.5, 0)
        manipulationStatus.TextXAlignment = Enum.TextXAlignment.Center
        manipulationStatus.Size = UDim2.fromOffset(hudWidth, 20)
        manipulationStatus.Visible = false
        manipulationStatus.ZIndex = 190
        self.manipulationStatus = manipulationStatus
        local manipulationBar = self:_frame(self.root, {
            Name = "ManipulationIndicator", BorderSizePixel = 0,
            Size = UDim2.fromOffset(hudWidth, 6), Visible = false,
            BackgroundColor3 = Color3.fromRGB(45, 45, 45),
            ClipsDescendants = true, ZIndex = 190,
        })
        round(manipulationBar, 3)
        self.manipulationIndicator = manipulationBar
        self.manipulationThickness = 6
        local manipulationFill = self:_frame(manipulationBar, {
            Name = "Progress", BorderSizePixel = 0,
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = Color3.fromRGB(255, 205, 70), ZIndex = 191,
        })
        round(manipulationFill, 3)
        self.manipulationFill = manipulationFill

        self.keybindBody = create("ScrollingFrame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            ClipsDescendants = true, Position = UDim2.fromOffset(0, 36),
            Size = UDim2.new(1, 0, 0, 0), CanvasSize = UDim2.new(),
            ScrollBarThickness = 0, ScrollBarImageTransparency = 1, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        }, panel)
        self:_bind(self.keybindBody, "ScrollBarImageColor3", "accent")
        layout(self.keybindBody, 0)

        self.keybindEmpty = self:_frame(self.keybindBody, {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 1,
        })
        local emptyText = self:_text(self.keybindEmpty, "None", 11, "muted")
        emptyText.Position = UDim2.fromOffset(12, 0)
        emptyText.Size = UDim2.new(1, -24, 1, 0)
        emptyText.TextTruncate = Enum.TextTruncate.AtEnd


        local ok, stat = pcall(function()
            return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]
        end)
        self.pingStat = ok and stat or nil

        self:_connect(Players.PlayerAdded, function()
            self.playerCount = self.playerCount + 1; self.hudStatsDirty = true
        end)
        self:_connect(Players.PlayerRemoving, function()
            self.playerCount = math.max(0, self.playerCount - 1); self.hudStatsDirty = true
        end)

        self.watermarkDragEntry = self:_makeDraggable(self.watermark, self.watermark)
        self.keybindDragEntry = self:_makeDraggable(self.keybindPanel, header)
        self:_sampleHUD()
        self:_paintWatermark()
        self:_layoutHUD()
        pcall(function()
            self:_connect(GuiService:GetPropertyChangedSignal("TopbarInset"), function() self:_layoutHUD() end)
        end)
    end

    function Ui:_sampleHUD()
        safe(function()
            local ok, ping = pcall(function()
                if self.pingStat then return self.pingStat:GetValue() end
                return player:GetNetworkPing() * 1000
            end)
            self.ping = ok and tonumber(ping) or nil
            if self.ping and (self.ping < 0 or self.ping ~= self.ping or self.ping == math.huge) then
                self.ping = nil
            end
            self.clock = os.date("%H:%M:%S")
            self.hudStatsDirty = true
        end)
    end

    function Ui:_paintWatermark()
        self.hudStatsDirty = false
        safe(function()
            local labels = self.watermarkStats
            self:_changeText(labels[1], (self.fps > 0 and tostring(self.fps) or "--") .. " fps", true)
            self:_changeText(labels[2], (self.ping and tostring(math.floor(self.ping + .5)) or "--") .. " ms", true)
            self:_changeText(labels[3], tostring(self.playerCount) .. " players", true)
            self:_changeText(labels[4], self.clock, true)
            self:_layoutWatermark()
        end)
    end

    function Ui:_keybindRow(control)
        local row = {}
        row.root = self:_frame(self.keybindBody, {
            Name = "Binding", BackgroundTransparency = 1,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 24),
        })
        row.icon = self:_icon(row.root, "keyboard", 12)
        row.icon.Position = UDim2.new(1, -18, 0, 12)
        row.iconImage = row.icon:FindFirstChild("IconImage")
        if row.iconImage then row.iconImage.ImageTransparency = .25 end
        row.name = self:_text(row.root, featureName(control.Name, control._section))
        row.name.Position = UDim2.fromOffset(12, 0)
        row.name.Size = UDim2.fromOffset(62, 24)
        row.name.TextTruncate = Enum.TextTruncate.AtEnd
        row.name.ZIndex = 2
        row.key = self:_text(row.root, "", 11, "muted")
        row.key.TextXAlignment = Enum.TextXAlignment.Right
        row.key.Position = UDim2.new(1, -74, 0, 0)
        row.key.Size = UDim2.fromOffset(42, 24)
        row.key.TextTruncate = Enum.TextTruncate.AtEnd
        row.key.ZIndex = 2
        row.paint = function()
            safe(function()
                local active = control:IsActive()
                local color = active and self.accent or self.colors.muted
                if row.paintColor == color and row.paintActive == active then return end
                row.paintColor = color
                row.paintActive = active
                if row.iconImage then
                    self:_tween(row.iconImage, {
                        ImageTransparency = active and 0 or .25,
                        ImageColor3 = color,
                    }, .3)
                end
                self:_tween(row.key, {TextColor3 = color}, .3)
            end)
        end
        table.insert(self.repaint, row.paint)
        self.keybindRows[control] = row
        return row
    end

    function Ui:_refreshKeybinds()
        self.keybindDirty = false
        safe(function()
            local count, known = 0, {}
            local function visibleInSection(control)
                if control.AlwaysInList then return true end
                local section = control._section
                local stop = section and section.tab and section.tab.body
                local node = control.Instance
                while node and node ~= stop do
                    if node:IsA("GuiObject") and not node.Visible then return false end
                    node = node.Parent
                end
                return true
            end
            for _, control in ipairs(self.keybinds) do
                if control and control.Instance then
                    known[control] = true
                    local key = control:Get()
                    local visible = control.Instance.Parent ~= nil
                        and control.Instance.Visible
                        and control.ShowInList
                        and key ~= "None"
                        and visibleInSection(control)
                    local row = self.keybindRows[control]
                    if visible then
                        count = count + 1
                        row = row or self:_keybindRow(control)
                        if row then
                            if not row.root.Visible then row.root.Visible = true end
                            if row.root.LayoutOrder ~= count then row.root.LayoutOrder = count end
                            local name = control.Name
                            local linked = control.LinkedToggle
                            if linked and linked.Caption and linked.Caption.Parent then
                                name = linked.Caption.Text
                            end
                            if row.rawName ~= name then
                                row.rawName = name
                                self:_changeText(row.name, featureName(name, control._section), true)
                            end
                            if row.rawKey ~= key then
                                row.rawKey = key
                                self:_changeText(row.key, keyName(key), true)
                            end
                            row.paint()
                        end
                    elseif row and row.root.Visible then
                        row.root.Visible = false
                    end
                end
            end
            for control, row in pairs(self.keybindRows) do
                if not known[control] then
                    pcall(function() row.root:Destroy() end)
                    self.keybindRows[control] = nil
                    local index = table.find(self.repaint, row.paint)
                    if index then table.remove(self.repaint, index) end
                end
            end
            local resized = self.keybindVisibleCount ~= count
            self.keybindVisibleCount = count
            self.keybindEmpty.Visible = count == 0
            if resized then self:_layoutHUD() end
        end)
    end

    function Ui:SetWatermarkVisible(value)
        if self.destroyed or not self.watermark then return end
        if self.watermarkEnabled == (value == true) then return end
        self.watermarkEnabled = value == true
        self.watermark.Visible = self.watermarkEnabled
        self.frameCount, self.frameElapsed, self.statsElapsed = 0, 0, 0
        if self.watermarkEnabled then
            self:_sampleHUD()
            self:_paintWatermark()
        end
    end

    function Ui:SetKeybindListVisible(value)
        if self.destroyed or not self.keybindPanel then return end
        self.keybindListEnabled = value == true
        self.keybindPanel.Visible = self.keybindListEnabled
    end

    function Ui:SetManipulationIndicator(enabled, progress, status)
        if self.destroyed or not self.manipulationIndicator then return end
        local shown = enabled == true
        self.manipulationIndicator.Visible = shown
        self.manipulationStatus.Visible = shown
        if not shown then return end
        local amount = math.clamp(tonumber(progress) or 0, 0, 1)
        self.manipulationFill.Size = UDim2.new(amount, 0, 1, 0)
        self.manipulationFill.BackgroundColor3 = amount >= 1
            and Color3.fromRGB(100, 255, 130) or Color3.fromRGB(255, 205, 70)
        local description = status == "ready" and "Local ready"
            or status == "partial" and "Partial"
            or status == "direct" and "Direct aim"
            or status == "blocked" and "Blocked" or "Idle"
        self.manipulationStatus.Text = string.format("Manipulation: %s (%d%%)",
            description, math.floor(amount * 100 + 0.5))
    end

    function Ui:SetManipulationBarThickness(value)
        self.manipulationThickness = math.clamp(tonumber(value) or 6, 2, 12)
        if self.manipulationIndicator then self:_layoutHUD() end
    end

    function Ui:SetWatermarkName(value)
        if self.destroyed or not self.watermarkTitle then return end
        self.hudName = watermarkName(value)
        self:_changeText(self.watermarkTitle, self.hudName, true)
        self:_layoutWatermark()
    end


    function Ui:_measureText(label)
        if not label then return 0 end
        local ok, s = pcall(function()
            return math.ceil(TextService:GetTextSize(
                label.Text, label.TextSize, label.Font, textMeasureBounds
            ).X)
        end)
        return ok and s or 0
    end

    function Ui:_measureContent(items, gap)
        if not items then return 0 end
        local contentLayout = items:FindFirstChildOfClass("UIListLayout")
        if contentLayout then
            local measured = contentLayout.AbsoluteContentSize.Y / math.max(self.scale or 1, .001)
            if measured > 0 then return measured end
        end
        local total, count = 0, 0
        for _, child in ipairs(items:GetChildren()) do
            if child:IsA("GuiObject") and child.Visible then
                local height = child.Size.Y.Offset
                if height <= 0
                    or child.Size.Y.Scale ~= 0
                    or child.AutomaticSize == Enum.AutomaticSize.Y
                    or child.AutomaticSize == Enum.AutomaticSize.XY then
                    local scale = 1
                    local node = child
                    while node and node ~= self.gui do
                        local modifier = node:FindFirstChildOfClass("UIScale")
                        if modifier then scale = scale * modifier.Scale end
                        node = node.Parent
                    end
                    local measured = child.AbsoluteSize.Y / math.max(.001, scale)
                    if measured > 0 then height = measured end
                end
                if height > 0 then
                    total = total + height
                    count = count + 1
                end
            end
        end
        if count > 1 then total = total + (count - 1) * (tonumber(gap) or 0) end
        return total
    end

    function Ui:_fitPopupToContent(popup, items, gap, padding, minimum, width)
        gap, padding, minimum = tonumber(gap) or 0, tonumber(padding) or 0, tonumber(minimum) or 0
        width = tonumber(width) or 250
        local function compute()
            return math.max(minimum, self:_measureContent(items, gap) + padding)
        end
        local function apply()
            safe(function()
                if self.destroyed or not popup or not popup.Parent then return end
                local height = compute()
                local entry
                for _, candidate in ipairs(self.popups) do
                    if candidate.panel == popup then
                        entry = candidate
                        break
                    end
                end
                if entry then
                    local anchorY = (entry.anchor.AbsolutePosition.Y - self.popupLayer.AbsolutePosition.Y) / self.scale
                    local anchorHeight = entry.anchor.AbsoluteSize.Y / self.scale
                    local available = entry.above and anchorY - 12
                        or self.viewport.Y - anchorY - anchorHeight - 12
                    height = math.min(height, math.max(1, available))
                    if math.abs((entry.height or 0) - height) < .5 then return end
                    entry.height = height
                    local y = entry.above and anchorY - height - 6 or anchorY + anchorHeight + 6
                    self:_tween(popup, {
                        Position = UDim2.fromOffset(popup.Position.X.Offset, y),
                        Size = UDim2.fromOffset(entry.width, height),
                    }, .25, Enum.EasingStyle.Quint)
                elseif math.abs(popup.Size.Y.Offset - height) >= .5 then
                    popup.Size = UDim2.fromOffset(width, height)
                end
            end)
        end
        local queued = false
        local function schedule()
            if queued or self.destroyed then return end
            queued = true
            self:_schedule(nil, function()
                queued = false
                apply()
            end)
        end
        local itemLayout = items:FindFirstChildOfClass("UIListLayout")
        if itemLayout then
            self:_ownedConnect(popup, itemLayout:GetPropertyChangedSignal("AbsoluteContentSize"), schedule)
        else
            local function watch(child)
                if not child:IsA("GuiObject") then return end
                for _, property in ipairs({"Size", "Visible", "AutomaticSize"}) do
                    self:_ownedConnect(child, child:GetPropertyChangedSignal(property), schedule)
                end
            end
            for _, child in ipairs(items:GetChildren()) do watch(child) end
            self:_ownedConnect(popup, items.ChildAdded, watch)
        end
        self:_ownedConnect(popup, items.ChildAdded, schedule)
        self:_ownedConnect(popup, items.ChildRemoved, schedule)
        apply()
        return compute
    end

    function Ui:_ownedConnect(root, signal, fn)
        if not signal then return nil end
        local connection = self:_connect(signal, fn)
        if connection and root then
            root.Destroying:Once(function()
                pcall(function() connection:Disconnect() end)
                local index = table.find(self.connections, connection)
                if index then table.remove(self.connections, index) end
            end)
        end
        return connection
    end

    function Ui:_cancelPointers(owner)
        local drag = self.controlDrag
        if not drag or (owner and drag.owner ~= owner) then return end
        self.controlDrag = nil
        drag.finish()
    end

    function Ui:_beginControlDrag(owner, input, control, move, finish)
        self:_cancelPointers()
        self.controlDrag = {
            owner = owner,
            touch = input.UserInputType == Enum.UserInputType.Touch and input or nil,
            control = control,
            move = move,
            finish = finish,
        }
    end

    function Ui:_moveControlDrag(input)
        local drag = self.controlDrag
        if not drag then return end
        if drag.touch and input ~= drag.touch then return end
        if not drag.touch and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        if not self.visible or not shown(drag.control) then
            self:_cancelPointers()
            return
        end
        safe(drag.move, input)
    end

    function Ui:_clampDrag(frame, position)
        if not frame or not position then return position end
        local ok, result = pcall(function()
            local size = frame.AbsoluteSize / self.scale
            local a = frame.AnchorPoint
            local isHud = frame == self.watermark or frame == self.keybindPanel
            local margin = isHud and hudMargin / self.scale or 8
            local minX, minY = margin + a.X * size.X, margin + a.Y * size.Y
            local maxX = math.max(minX, self.viewport.X - margin - (1 - a.X) * size.X)
            local maxY = math.max(minY, self.viewport.Y - margin - (1 - a.Y) * size.Y)
            local x = math.clamp(position.X.Scale * self.viewport.X + position.X.Offset, minX, maxX)
            local y = math.clamp(position.Y.Scale * self.viewport.Y + position.Y.Offset, minY, maxY)
            return UDim2.new(
                position.X.Scale, x - position.X.Scale * self.viewport.X,
                position.Y.Scale, y - position.Y.Scale * self.viewport.Y
            )
        end)
        return ok and result or position
    end

    function Ui:_makeDraggable(frame, handle, filter)
        if not frame or not handle then return {frame = frame, default = frame and frame.Position, userMoved = false} end
        local entry = {frame = frame, default = frame.Position, userMoved = false}
        self.dragItems[#self.dragItems + 1] = entry
        handle.Active = true
        self:_connect(frame:GetPropertyChangedSignal("AbsoluteSize"), function()
            if not frame.Parent then return end
            if not entry.userMoved and (frame == self.window) then
                entry.target = nil
                frame.Position = entry.default
                return
            end
            local current = entry.target or frame.Position
            local target = self:_clampDrag(frame, current)
            if target ~= current then
                entry.target = target
                self.dragStepPending = true
            end
        end)
        self:_connect(frame:GetPropertyChangedSignal("Visible"), function()
            if frame.Visible and entry.target then self.dragStepPending = true end
        end)
        self:_connect(handle.InputBegan, function(input)
            if self.dragging then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch then return end
            if Input:GetFocusedTextBox() or (filter and not filter(input)) then return end
            local active = self.tweens[frame]
            if active and active.Position then
                active.Position:Cancel(); active.Position = nil
            end
            entry.start = Vector2.new(input.Position.X, input.Position.Y)
            entry.origin = frame.Position
            entry.touch = input.UserInputType == Enum.UserInputType.Touch and input or nil
            entry.target = nil
            entry.userMoved = true
            self.dragging = entry
            self:ClosePopup()
        end)
        return entry
    end

    function Ui:_stepDraggables(dt)
        local pending = false
        for _, entry in ipairs(self.dragItems) do
            local target = entry.target
            local frame = entry.frame
            if target and frame and frame.Parent and shown(frame) then
                local current = frame.Position
                local targetAbs = Vector2.new(
                    target.X.Scale * self.viewport.X + target.X.Offset,
                    target.Y.Scale * self.viewport.Y + target.Y.Offset
                )
                local currentAbs = Vector2.new(
                    current.X.Scale * self.viewport.X + current.X.Offset,
                    current.Y.Scale * self.viewport.Y + current.Y.Offset
                )
                local lerped = currentAbs:Lerp(targetAbs, math.clamp(dt * 15, 0, 1))
                if (lerped - targetAbs).Magnitude < 1 then
                    frame.Position = target
                    entry.target = nil
                else
                    pending = true
                    frame.Position = UDim2.new(
                        current.X.Scale, lerped.X - current.X.Scale * self.viewport.X,
                        current.Y.Scale, lerped.Y - current.Y.Scale * self.viewport.Y
                    )
                end
            end
        end
        self.dragStepPending = pending
    end

    function Ui:_fitDraggables()
        for _, entry in ipairs(self.dragItems or {}) do
            local frame = entry.frame
            if frame and frame.Parent and not entry.userMoved
                and (frame == self.window) then
                entry.target = nil
                frame.Position = entry.default
            elseif frame and frame.Parent then
                local current = entry.target or frame.Position
                local clamped = self:_clampDrag(frame, current)
                if clamped and (clamped.X.Offset ~= current.X.Offset or clamped.Y.Offset ~= current.Y.Offset
                    or clamped.X.Scale ~= current.X.Scale or clamped.Y.Scale ~= current.Y.Scale) then
                    entry.target = clamped
                    self.dragStepPending = true
                end
            end
        end
    end

    function Ui:_layoutWatermark()
        local width = math.floor(math.min(watermarkWidth, math.max(1, self.viewport.X - 2 * hudMargin / self.scale)))
        local items = self.watermarkItems
        local resized = self._watermarkWidth ~= width
        local changed = resized
        local textWidth = 0
        for i, item in ipairs(items) do
            local text = item.label.Text
            if item.text ~= text or item.font ~= item.label.Font or item.textSize ~= item.label.TextSize then
                item.text, item.font, item.textSize = text, item.label.Font, item.label.TextSize
                item.width = self:_measureText(item.label) + 2
                changed = true
            end
            local naturalWidth = i == 1 and math.min(item.width, width * .3) or item.width
            if item.icon then naturalWidth += 18 end
            item.naturalWidth = naturalWidth
            textWidth += naturalWidth
        end
        if not changed then return end
        if resized then
            self._watermarkWidth = width
            self.watermark.Size = UDim2.fromOffset(width, 30)
        end
        local gapCount = #items + 1
        local minGap = math.min(4, width / (2 * gapCount))
        local available = width - minGap * gapCount
        local textScale = math.min(1, available / math.max(1, textWidth))
        local gap = (width - textWidth * textScale) / gapCount
        local x = gap
        for _, item in ipairs(items) do
            local itemWidth = item.naturalWidth * textScale
            local left, right = math.round(x), math.round(x + itemWidth)
            local iconSpace = 0
            if item.icon then
                item.icon.Visible = right - left >= 28
                if item.icon.Visible then
                    iconSpace = 18
                    item.icon.Position = UDim2.fromOffset(right - 6, 15)
                end
            end
            item.label.Position = UDim2.fromOffset(left, 0)
            item.label.Size = UDim2.fromOffset(math.max(0, right - left - iconSpace), 30)
            x += itemWidth + gap
        end
    end

    function Ui:_hudTop()
        local inset = 0
        local ok, topLeft = pcall(function() return GuiService:GetGuiInset() end)
        if ok then inset = math.max(inset, topLeft.Y) end
        local hasTopbar, topbar = pcall(function() return GuiService.TopbarInset end)
        if hasTopbar and typeof(topbar) == "Rect" then inset = math.max(inset, topbar.Max.Y) end
        return (inset + hudMargin) / self.scale
    end

    function Ui:_layoutHUD()
        if not self.watermark then return end
        safe(function()
            self:_layoutWatermark()
            local margin = hudMargin / self.scale
            local width = math.floor(math.min(hudWidth, math.max(1, self.viewport.X - 2 * margin)))
            local top = self:_hudTop()
            local maxScrollHeight = math.max(hudRowHeight, math.min(400, self.viewport.Y - 2 * margin - hudChrome))
            local keybindLimit = maxScrollHeight
            local keybindListHeight = math.clamp((self.keybindVisibleCount or 0) * hudRowHeight, hudRowHeight, keybindLimit)
            local keybindHeight = keybindListHeight + hudChrome
            self.keybindPanel.Size = UDim2.fromOffset(width, keybindHeight)
            self.keybindBody.Size = UDim2.new(1, 0, 0, keybindListHeight)
            if self.manipulationIndicator then
                self.manipulationStatus.Size = UDim2.fromOffset(width, 20)
                self.manipulationStatus.Position = UDim2.new(.5, 0, 0, top + 2)
                self.manipulationIndicator.AnchorPoint = Vector2.new(.5, 0)
                self.manipulationIndicator.Size = UDim2.fromOffset(width, self.manipulationThickness or 6)
                self.manipulationIndicator.Position = UDim2.new(.5, 0, 0, top + 24)
            end

            self.watermark.AnchorPoint = Vector2.zero

            if not (self.watermarkDragEntry and self.watermarkDragEntry.userMoved) then
                self.watermark.Position = UDim2.fromOffset(margin, top)
                if self.watermarkDragEntry then self.watermarkDragEntry.target = nil end
            end
            if not (self.keybindDragEntry and self.keybindDragEntry.userMoved) then
                self.keybindPanel.Position = UDim2.new(0, margin, .5, -keybindHeight * .5)
                if self.keybindDragEntry then self.keybindDragEntry.target = nil end
            end

            self:_fitDraggables()
        end)
    end

    function Section:_resizeNow()
        if self.ui.destroyed or not self.holder or not self.holder.Parent or not self.items then return end
        safe(function()
            local rowLayout = self.items:FindFirstChildOfClass("UIListLayout")
            local gap = rowLayout and rowLayout.Padding.Offset or 0
            local content = self.ui:_measureContent(self.items, gap)
            local height = self.collapsed and 40 or math.min(self.maxHeight or math.huge, 60 + content)
            if self.items.Size.Y.Offset ~= content then
                self.items.Size = UDim2.new(1, self.scroll and 0 or -24, 0, content)
            end
            if self.holder.Size.Y.Offset ~= height then
                if self.animateResize then
                    self.ui:_tween(self.holder, {Size = UDim2.new(1, 0, 0, height)}, .25, Enum.EasingStyle.Quint)
                else
                    self.holder.Size = UDim2.new(1, 0, 0, height)
                end
            end
            self.animateResize = false
            if self.scroll then
                self.scroll.CanvasSize = UDim2.fromOffset(0, content)
            end
        end)
    end

    function Section:Resize()
        if self.resizeQueued then return end
        self.resizeQueued = true
        self.ui:_schedule(nil, function()
            self.resizeQueued = false
            self:_resizeNow()
        end)
    end

    function Section:_watchRows()
        if not self.items then return end
        local rowLayout = self.items:FindFirstChildOfClass("UIListLayout")
        if rowLayout then
            self.ui:_ownedConnect(self.holder,
                rowLayout:GetPropertyChangedSignal("AbsoluteContentSize"),
                function() self:Resize() end)
        end
        self.ui:_ownedConnect(self.holder, self.items.ChildAdded, function() self:Resize() end)
        self.ui:_ownedConnect(self.holder, self.items.ChildRemoved, function() self:Resize() end)
        self:Resize()
    end

    function Ui.new(options)
        options = options or {}
        assert(player, "UI must run on the roblox client")

        local self = setmetatable({
            colors        = table.clone(defaults),
            connections   = {}, bindings = {}, repaint = {},
            widgets       = {}, features = {}, pages = {},
            Tabs          = {}, Options = {}, Toggles = {},
            Labels        = {}, Buttons = {}, namedControls = {},
            configs       = {}, deletedConfigs = {}, memoryConfigs = {}, unloadCallbacks = {},
            keybinds      = {}, dragItems = {}, popups = {},
            pendingTasks  = {},
            tweens        = setmetatable({}, {__mode = "k"}),
            tweenGoals    = setmetatable({}, {__mode = "k"}),
            easing        = Enum.EasingStyle.Quint,
            visible       = true,
            configFolder  = options.ConfigFolder or "UI",
            toggleKey     = keyOf(options.ToggleKey or "RightShift"),
            size          = Vector2.new(600, 600),
        }, Ui)
        error_ui = self

        self.colors.accent = options.Accent or self.colors.accent
        self.accent = self.colors.accent

        self.gui = create("ScreenGui", {
            Name = "UI_" .. HttpService:GenerateGUID(false),
            IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false,
            DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        })
        local parentGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 10)
        if not parentGui then
            self.gui:Destroy()
            error("UI: PlayerGui unavailable", 0)
        end
        self.gui.Parent = parentGui

        self.root = self:_frame(self.gui, {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)})
        self.rootScale = create("UIScale", {Scale = 1}, self.root)
        self.menuCursor = create("ImageLabel", {
            Name = "MenuCursor", Visible = false, BackgroundTransparency = 1,
            BorderSizePixel = 0, Image = "http://www.roblox.com/asset/?id=5545698398",
            Size = UDim2.fromOffset(36, 36), ZIndex = 10000,
        }, self.gui)
        self.cursorBindingName = "MenuCursor_" .. HttpService:GenerateGUID(false)
        RunService:BindToRenderStep(self.cursorBindingName, Enum.RenderPriority.Camera.Value + 1, function()
            if self.destroyed or self.destroying then return end
            self:_syncMenuCursor()
        end)

        local function fit()
            safe(function()
                local camera = workspace.CurrentCamera
                local v = camera and camera.ViewportSize or Vector2.new(1280, 720)
                self.scale = math.min(1,
                    math.max(.2, (v.X - 24) / self.size.X),
                    math.max(.2, (v.Y - 24) / self.size.Y))
                self.rootScale.Scale = self.scale
                self.root.Size = UDim2.fromOffset(v.X / self.scale, v.Y / self.scale)
                self.viewport = v / self.scale
                self:_fitDraggables()
                if self.watermark then self:_layoutHUD() end
            end)
        end
        fit()

        local cameraConnection
        local function bindCamera()
            if cameraConnection then
                pcall(function() cameraConnection:Disconnect() end)
                local index = table.find(self.connections, cameraConnection)
                if index then table.remove(self.connections, index) end
            end
            if workspace.CurrentCamera then
                cameraConnection = self:_connect(
                    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),
                    function() fit(); self:ClosePopup() end
                )
            end
            fit()
        end
        bindCamera()
        self:_connect(workspace:GetPropertyChangedSignal("CurrentCamera"), bindCamera)

        self.window = create("CanvasGroup", {
            BackgroundColor3 = self.colors.background, BorderSizePixel = 0,
            Size = UDim2.fromOffset(self.size.X, self.size.Y),
            AnchorPoint = Vector2.new(.5, .5),
            Position = UDim2.fromScale(.5, .5), GroupTransparency = 1,
        }, self.root)
        self:_bind(self.window, "BackgroundColor3", "background")
        round(self.window, 6)
        self:_edgeGlow(self.window)
        self.windowScale = create("UIScale", {Scale = 1}, self.window)

        local sidebar = self:_frame(self.window, {
            BorderSizePixel = 0, Size = UDim2.new(0, 60, 1, 0),
        }, "sidebar")
        self:_frame(sidebar, {
            BorderSizePixel = 0, Position = UDim2.new(1, -1, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
        }, "outline")
        self.sideItems = self:_frame(sidebar, {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, .5),
            Position = UDim2.new(0, 5, .5, 0),
            Size = UDim2.fromOffset(50, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        })
        layout(self.sideItems, 8)

        local main = self:_frame(self.window, {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 0),
            Size = UDim2.new(1, -60, 1, 0),
        })
        self.toolbar = self:_frame(main, {
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), Active = true,
        }, "raised")
        self.tabButtons = create("ScrollingFrame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(4, 3),
            Size = UDim2.new(1, -48, 0, 46),
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.X,
            ScrollingDirection = Enum.ScrollingDirection.X,
            ScrollBarThickness = 0, ClipsDescendants = true,
        }, self.toolbar)
        create("UIPadding", {
            PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
        }, self.tabButtons)
        layout(self.tabButtons, 12, true)
        self:_connect(Input.InputChanged, function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
            local tabs = self.tabButtons
            if not tabs or not tabs.Parent then return end
            local mouse = Input:GetMouseLocation()
            local position, size = tabs.AbsolutePosition, tabs.AbsoluteSize
            if mouse.X < position.X or mouse.X > position.X + size.X
                or mouse.Y < position.Y or mouse.Y > position.Y + size.Y then return end
            local maxX = math.max(0, tabs.AbsoluteCanvasSize.X - size.X)
            if maxX > 0 then
                tabs.CanvasPosition = Vector2.new(
                    math.clamp(tabs.CanvasPosition.X - input.Position.Z * 72, 0, maxX), 0)
            end
        end)
        self._tabWheelEnabled = true

        self.searchBox = self:_input(self.toolbar, "Search for a feature", "", "sidebar", true)
        self.searchBox.AnchorPoint = Vector2.new(1, 0)
        self.searchBox.Position = UDim2.new(1, -12, 0, 13)
        self.searchBox.Size = UDim2.fromOffset(26, 26)
        self.searchBox.TextTransparency = 1
        self.searchBox.PlaceholderText = ""
        self.searchBox:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 31)
        local si = self:_icon(self.searchBox, "search", 14)
        si.Position = UDim2.fromScale(.5, .5)
        self:_connect(self.searchBox.Focused, function()
            si.Visible = false
            self.searchBox.TextTransparency = 0
            self.searchBox.PlaceholderText = "Search for a feature"
            self:_tween(self.searchBox, {Size = UDim2.fromOffset(170, 26)}, .25)
            self:_tween(self.tabButtons, {Size = UDim2.new(1, -204, 0, 46)}, .25)
        end)
        self:_connect(self.searchBox.FocusLost, function()
            if self.searchBox.Text ~= "" then return end
            si.Visible = true
            self.searchBox.TextTransparency = 1
            self.searchBox.PlaceholderText = ""
            self:_tween(self.searchBox, {Size = UDim2.fromOffset(26, 26)}, .25)
            self:_tween(self.tabButtons, {Size = UDim2.new(1, -48, 0, 46)}, .25)
        end)

        self.contents = self:_frame(main, {
            BackgroundTransparency = 1, ClipsDescendants = true,
            Position = UDim2.fromOffset(0, 50),
            Size = UDim2.new(1, 0, 1, -50),
        })
        self.popupLayer = self:_frame(self.root, {
            Name = "PopupLayer", BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1), ZIndex = 100, ClipsDescendants = false,
        })
        self.popupBlocker = create("TextButton", {
            Name = "PopupBlocker", BackgroundTransparency = 1, Text = "",
            AutoButtonColor = false, Active = true, Modal = true, Visible = false,
            Size = UDim2.fromScale(1, 1), ZIndex = 1,
        }, self.popupLayer)
        self:_connect(self.popupBlocker.Activated, function() self:ClosePopup() end)
        self.notifications = self:_frame(self.root, {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 10, 1, -10),
            Size = UDim2.new(0, hudWidth, 1, -20), ZIndex = 200,
        })
        local nl = layout(self.notifications, 8)
        nl.VerticalAlignment = Enum.VerticalAlignment.Bottom

        self.searchPanel = self:_makePopup(420, 180)
        self.searchPanel.BackgroundColor3 = self.colors.sidebar
        self.searchList = create("ScrollingFrame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            ScrollBarThickness = 0,
            ScrollBarImageTransparency = 1,
        }, self.searchPanel)
        pad(self.searchList, 10, 10, 7, 7)
        layout(self.searchList, 2)
        self:_connect(self.searchBox:GetPropertyChangedSignal("Text"), function()
            self:_search(self.searchBox.Text)
        end)

        self:_createHUD(options)
        self:SetSnow(options.Snow ~= false)

        self:_makeDraggable(self.window, self.toolbar, function(input)
            local p = Vector2.new(input.Position.X, input.Position.Y)
            local function inside(object)
                if not object or not object.Visible then return false end
                local q, s = object.AbsolutePosition, object.AbsoluteSize
                return p.X >= q.X and p.X <= q.X + s.X and p.Y >= q.Y and p.Y <= q.Y + s.Y
            end
            if inside(self.watermark) or inside(self.keybindPanel) or inside(self.searchBox) then return false end
            for _, page in ipairs(self.pages) do
                for _, tab in ipairs(page.tabs) do
                    if tab.slot.Visible and inside(tab.button) then return false end
                end
            end
            return true
        end)

        self:_connect(Input.InputChanged, function(input)
            self:_moveControlDrag(input)
            local entry = self.dragging
            if not entry then return end
            if (entry.touch and input == entry.touch)
                or (not entry.touch and input.UserInputType == Enum.UserInputType.MouseMovement) then
                local delta = (Vector2.new(input.Position.X, input.Position.Y) - entry.start) / self.scale
                entry.target = self:_clampDrag(entry.frame,
                    UDim2.new(
                        entry.origin.X.Scale, entry.origin.X.Offset + delta.X,
                        entry.origin.Y.Scale, entry.origin.Y.Offset + delta.Y))
                self.dragStepPending = true
            end
        end)

        self:_connect(Input.InputEnded, function(input)
            local drag = self.controlDrag
            if drag and (input == drag.touch
                or (not drag.touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
                self:_cancelPointers()
            end
            local entry = self.dragging
            if entry and ((entry.touch and input == entry.touch)
                or (not entry.touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
                self.dragging = nil
            end
            local key = inputKey(input)
            if key then
                for _, control in ipairs(self.keybinds) do
                    if control:Get() == key then control:Release() end
                end
            end
        end)

        self:_connect(Input.WindowFocusReleased, function()
            self.dragging = nil
            self:_cancelPointers()
            if self.listening then
                safe(function() self.listening:CancelCapture() end)
                self.listening = nil
            end
            for _, control in ipairs(self.keybinds) do safe(function() control:Release() end) end
        end)

        self:_connect(Input.InputBegan, function(input, processed)
            safe(function()
                if self.listening then
                    local control = self.listening
                    local key = inputKey(input)
                    if key then
                        local b = control.Button
                        local p, s = b.AbsolutePosition, b.AbsoluteSize
                        local over = input.UserInputType == Enum.UserInputType.MouseButton1
                            and shown(b)
                            and input.Position.X >= p.X and input.Position.X <= p.X + s.X
                            and input.Position.Y >= p.Y and input.Position.Y <= p.Y + s.Y
                        self.listening = nil
                        if over then
                            control.SkipNextActivation = true
                            control:CancelCapture()
                        else
                            control:Set(key)
                        end
                    end
                    return
                end

                local handled = false
                if (input.UserInputType == Enum.UserInputType.Keyboard or not processed)
                    and not Input:GetFocusedTextBox() then
                    local key = inputKey(input)
                    if key then
                        for _, control in ipairs(self.keybinds) do
                            if control:Get() == key then
                                handled = true
                                control:Press()
                            end
                        end
                    end
                end

                if not handled
                    and (input.UserInputType == Enum.UserInputType.Keyboard or not processed)
                    and not Input:GetFocusedTextBox()
                    and self.toggleKey
                    and (input.KeyCode == self.toggleKey or input.UserInputType == self.toggleKey) then
                    self:Toggle()
                end

                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    local p = Vector2.new(input.Position.X, input.Position.Y)
                    local keep = 0
                    for i, entry in ipairs(self.popups) do
                        for _, x in ipairs({entry.panel, entry.anchor}) do
                            local q, s = x.AbsolutePosition, x.AbsoluteSize
                            if p.X >= q.X and p.X <= q.X + s.X and p.Y >= q.Y and p.Y <= q.Y + s.Y then
                                keep = i
                            end
                        end
                    end
                    local top = self.popups[#self.popups]
                    if keep == 0 and top and top.panel:GetAttribute("StickyKeybindMode") then
                        keep = #self.popups
                    end
                    self:_closeAfter(keep)
                end
            end)
        end)

        self:_connect(RunService.RenderStepped, function(dt)
            if self.watermarkEnabled and dt > 0 then
                self.frameCount += 1
                self.frameElapsed += dt
                if self.frameElapsed >= .5 then
                    local fps = math.floor(self.frameCount / self.frameElapsed + .5)
                    self.frameCount, self.frameElapsed = 0, 0
                    if fps ~= self.fps then
                        self.fps = fps
                        self.hudStatsDirty = true
                    end
                end
            end
            if self.dragStepPending then
                self:_stepDraggables(dt)
            end
        end)

        self:_connect(RunService.Heartbeat, function(dt)
            if self.watermarkEnabled then
                self.statsElapsed += dt
                if self.statsElapsed >= 1 then
                    self.statsElapsed = self.statsElapsed % 1
                    self:_sampleHUD()
                end
                if self.hudStatsDirty then self:_paintWatermark() end
            end
            if self.keybindListEnabled and self.keybindDirty then self:_refreshKeybinds() end
        end)

        self:_tween(self.window, {GroupTransparency = 0}, .45, Enum.EasingStyle.Quint)
        self:_syncMenuCursor()
        return self
    end

    function Ui:_extensionContext()
        return {create = create, round = round, menuName = menuName,
            player = player, Players = Players, Input = Input, RunService = RunService}
    end

    function Ui:SetEasingStyle(name)
        if self.destroyed then return false end
        local ok, v = pcall(function() return Enum.EasingStyle[name] end)
        if not ok or not v then return false, "Unknown easing style: " .. tostring(name) end
        self.easing = v
        self._easingInitialized = true
        return true
    end

    function Ui:SetThemeColor(role, color, instant)
        if self.destroyed or not self.colors[role] or typeof(color) ~= "Color3" then return end
        if self.colors[role] == color then return end
        safe(function()
            local now = os.clock()
            local rapid = instant or self._instantUpdate
                or (self._themeChangeTime ~= nil and (now - self._themeChangeTime) < 0.12)
            self._themeChangeTime = now

            self.colors[role] = color
            if role == "accent" then self.accent = color end
            for i = #self.bindings, 1, -1 do
                local b = self.bindings[i]
                if not b.x or not b.x.Parent then
                    table.remove(self.bindings, i)
                elseif b.property == "ImageColor3" then
                    b.x.ImageColor3 = white
                    table.remove(self.bindings, i)
                elseif b.role == role then
                    local value = color
                    if b.transform then
                        local ok, transformed = pcall(b.transform, color)
                        if ok then value = transformed end
                    end
                    self:_tween(b.x, {[b.property] = value}, .3, nil, rapid)
                end
            end

            if not self._themeBatch and not self._themeRepaintQueued then
                self._themeRepaintQueued = true
                self:_schedule(nil, function()
                    self._themeRepaintQueued = false
                    if self.destroyed or self.destroying or self._themeBatch then return end
                    for _, f in ipairs(self.repaint) do safe(f) end
                end)
            end

        end)
    end

    function Ui:SetAccent(color) self:SetThemeColor("accent", color) end

    function Ui:_syncMenuCursor()
        if not self.menuCursor then return end
        if not self.menuCameraController and os.clock() >= (self.cameraControllerRetryAt or 0) then
            self.cameraControllerRetryAt = os.clock() + 1
            pcall(function()
                local controllers = game:GetService("ReplicatedStorage"):FindFirstChild("Controllers")
                local module = controllers and controllers:FindFirstChild("CameraController")
                if module then self.menuCameraController = require(module) end
            end)
        end
        if self.visible then
            self.menuCursor.Visible = true
            if not self.cursorOwned then
                self.previousMouseBehavior = Input.MouseBehavior
                self.previousMouseIcon = Input.MouseIconEnabled
                self.cursorOwned = true
            end
            pcall(function()
                if Input.MouseBehavior ~= Enum.MouseBehavior.Default then
                    Input.MouseBehavior = Enum.MouseBehavior.Default
                end
            end)
            local controller = self.menuCameraController
            if controller and type(controller.setForceLockOverride) == "function" then
                pcall(controller.setForceLockOverride, "BloxStrikeUI", true)
            elseif controller and type(controller.SetForceLockOverride) == "function" then
                pcall(controller.SetForceLockOverride, controller, "BloxStrikeUI", true)
            end
            pcall(function() Input.MouseIconEnabled = false end)
            local mouse = Input:GetMouseLocation()
            self.menuCursor.Position = UDim2.fromOffset(mouse.X - 18, mouse.Y - 18)
            self.menuCursor.Visible = true
        else
            self.menuCursor.Visible = false
            if self.cursorOwned then
                local controller = self.menuCameraController
                if controller and type(controller.setForceLockOverride) == "function" then
                    pcall(controller.setForceLockOverride, "BloxStrikeUI", false)
                elseif controller and type(controller.SetForceLockOverride) == "function" then
                    pcall(controller.SetForceLockOverride, controller, "BloxStrikeUI", false)
                end
                pcall(function() Input.MouseIconEnabled = self.previousMouseIcon end)
                pcall(function() Input.MouseBehavior = self.previousMouseBehavior end)
                self.cursorOwned = false
            end
        end
    end

    function Ui:SetVisible(visible)
        if self.destroyed then return end
        safe(function()
            if self.dragging and self.dragging.frame == self.window then self.dragging = nil end
            for _, entry in ipairs(self.dragItems) do
                if entry.frame == self.window then entry.target = nil end
            end
            if self.listening then
                safe(function() self.listening:CancelCapture() end)
                self.listening = nil
            end
            if not visible then
                self:_cancelPointers()
                if self.tooltipPanel then self.tooltipPanel.Visible = false end
            end
            self.visible = not not visible
            self:_syncMenuCursor()
            if self._extensionVisibilityChanged then self:_extensionVisibilityChanged() end
            self.keybindDirty = true
            self.visibilityToken = (self.visibilityToken or 0) + 1
            local token = self.visibilityToken
            self:ClosePopup()

            if self.visible then
                self.window.Visible = true
                self:_tween(self.window, {GroupTransparency = 0}, .45, Enum.EasingStyle.Quint)
            else
                self:_tween(self.window, {GroupTransparency = 1}, .35, Enum.EasingStyle.Quint)
                self:_schedule(.36, function()
                    if not self.destroyed and token == self.visibilityToken then
                        self.window.Visible = false
                    end
                end)
            end
        end)
    end

    function Ui:Toggle() self:SetVisible(not self.visible) end

    function Ui:ResetPositions()
        if self.destroyed then return end
        safe(function()
            self.dragging = nil
            self:ClosePopup()

            self.window.AnchorPoint = Vector2.new(.5, .5)
            self.window.Position = UDim2.fromScale(.5, .5)
            if self.watermark then
                self.watermark.Position = UDim2.fromOffset(hudMargin / self.scale, hudMargin / self.scale)
            end

            for _, entry in ipairs(self.dragItems) do
                entry.userMoved = false
                entry.target = nil
            end

            self:_layoutHUD()

        end)
    end

    function Ui:_makePopup(width, height)
        local x = create("CanvasGroup", {
            BackgroundColor3 = self.colors.raised, BorderSizePixel = 0,
            Visible = false, Active = true, GroupTransparency = 1,
            Size = UDim2.fromOffset(width, height), ClipsDescendants = true,
        }, self.popupLayer)
        self:_bind(x, "BackgroundColor3", "raised")
        round(x, 4)
        return x
    end

    function Ui:_closeAfter(index)
        safe(function()
            for i = #self.popups, index + 1, -1 do
                local entry = table.remove(self.popups, i)
                if entry and entry.panel then
                    if entry.connections then
                        for _, c in ipairs(entry.connections) do
                            pcall(function() c:Disconnect() end)
                            local position = table.find(self.connections, c)
                            if position then table.remove(self.connections, position) end
                        end
                    end
                    entry.token = entry.token + 1
                    local token = entry.token
                    entry.panel:SetAttribute("OpenGeneration", token)
                    self:_tween(entry.panel, {
                        GroupTransparency = 1,
                        Position = entry.panel.Position + UDim2.fromOffset(0, entry.above and 4 or -4),
                        Size = UDim2.fromOffset(entry.width, math.max(0, entry.height - 8)),
                    }, .25, Enum.EasingStyle.Quint)
                    invoke(entry.onClose)
                    self:_schedule(.26, function()
                        if not self.destroyed
                            and entry.panel and entry.panel.Parent
                            and entry.panel:GetAttribute("OpenGeneration") == token
                            and not entry.open then
                            entry.panel.Visible = false
                        end
                    end)
                    entry.open = false
                end
            end
            self.popupBlocker.Visible = #self.popups > 0
        end)
    end

    function Ui:ClosePopup()
        self:_cancelPointers()
        self:_closeAfter(0)
    end

    function Ui:_popupOccludes(gui)
        local point = Input:GetMouseLocation()
        for _, entry in ipairs(self.popups) do
            local panel = entry.panel
            if entry.open and panel and panel.Visible and not gui:IsDescendantOf(panel) then
                local p, size = panel.AbsolutePosition, panel.AbsoluteSize
                if point.X >= p.X and point.X <= p.X + size.X
                    and point.Y >= p.Y and point.Y <= p.Y + size.Y then
                    return true
                end
            end
        end
        return false
    end

    function Ui:_openPopup(anchor, panel, width, height, owner, onClose)
        if not self.visible or not anchor or not panel then return false end
        local ok, opened = safe(function()
            for i, e in ipairs(self.popups) do
                if e.panel == panel then
                    self:_closeAfter(i - 1)
                    return false
                end
            end
            local keep = 0
            if owner then
                for i, e in ipairs(self.popups) do
                    if e.panel == owner then keep = i end
                end
            end
            self:_closeAfter(keep)
            local layerPosition = self.popupLayer.AbsolutePosition
            local q = (anchor.AbsolutePosition - layerPosition) / self.scale
            local s = anchor.AbsoluteSize / self.scale
            width = math.min(width, math.max(1, self.viewport.X - 12))
            local x = q.X
            if width > s.X then x = q.X + s.X - width end
            x = math.clamp(x, 6, math.max(6, self.viewport.X - width - 6))
            local below = q.Y + s.Y + 6
            local availableBelow = math.max(0, self.viewport.Y - below - 6)
            local availableAbove = math.max(0, q.Y - 12)
            local above = height > availableBelow and availableAbove > availableBelow
            height = math.min(height, above and availableAbove or availableBelow)
            if height < 1 then return false end
            local y = above and q.Y - height - 6 or below

            panel.ZIndex = 10 + #self.popups * 10
            panel.Position = UDim2.fromOffset(x, y + (above and 4 or -4))
            local entry = panel:GetAttribute("OpenGeneration") or 0
            panel:SetAttribute("OpenGeneration", entry + 1)
            panel.Visible = true
            panel.GroupTransparency = 1
            panel.Size = UDim2.fromOffset(width, math.max(0, height - 8))

            local popupEntry = {
                panel = panel, anchor = anchor, width = width, height = height,
                open = true, above = above, token = entry + 1, onClose = onClose,
                connections = {}
            }

            local parentScroll = anchor:FindFirstAncestorWhichIsA("ScrollingFrame")
            if parentScroll then
                table.insert(popupEntry.connections, self:_connect(parentScroll:GetPropertyChangedSignal("CanvasPosition"), function()
                    if panel.Parent and panel.Visible then
                        local layerPosition2 = self.popupLayer.AbsolutePosition
                        local q2 = (anchor.AbsolutePosition - layerPosition2) / self.scale
                        local s2 = anchor.AbsoluteSize / self.scale
                        local x2 = q2.X
                        if width > s2.X then x2 = q2.X + s2.X - width end
                        x2 = math.clamp(x2, 6, math.max(6, self.viewport.X - width - 6))
                        local y2 = above and q2.Y - popupEntry.height - 6 or q2.Y + s2.Y + 6
                        y2 = math.clamp(y2, 6, math.max(6, self.viewport.Y - popupEntry.height - 6))
                        self:_tween(panel, {Position = UDim2.fromOffset(x2, y2)}, .1, Enum.EasingStyle.Linear)
                    end
                end))
            end

            table.insert(self.popups, popupEntry)
            self.popupBlocker.Visible = true
            self:_tween(panel, {
                GroupTransparency = 0,
                Position = UDim2.fromOffset(x, y),
                Size = UDim2.fromOffset(width, height),
            }, .35, Enum.EasingStyle.Quint)
            return true
        end)
        return ok and opened == true
    end

    function Ui:_register(section, kind, title, obj, options)
        options = options or {}
        if not obj or not obj.Instance then return obj end
        safe(function()
            local legacy = section.path .. "/" .. kind .. "/" .. tostring(title or kind)
            local base = tostring(options.Flag or legacy)
            if base == "" then base = legacy end
            local flag = base
            local i = 2
            while self.widgets[flag] do
                flag = base .. "#" .. i
                i = i + 1
            end

            function obj:SetVisible(value) self.Instance.Visible = value == true end
            function obj:Destroy() self.Instance:Destroy() end
            obj.Instance.Destroying:Once(function()
                if self.widgets[flag] == obj then self.widgets[flag] = nil end
                for i = #self.features, 1, -1 do
                    if self.features[i].obj == obj then table.remove(self.features, i) end
                end
                for i = #self.bindings, 1, -1 do
                    local x = self.bindings[i].x
                    if x == obj.Instance or (x and x:IsDescendantOf(obj.Instance)) then
                        table.remove(self.bindings, i)
                    end
                end
            end)
            obj.Kind = kind
            obj.Flag = flag
            obj._section = section
            obj.LegacyFlag = options.LegacyFlag or legacy
            obj.ThemeRole = kind == "Color" and self.colors[options.ThemeRole] and options.ThemeRole or nil
            obj.ConfigList = options.ConfigList == true
            obj.Save = options.Save ~= false and not obj.ConfigList and kind ~= "Button" and kind ~= "Label"
            local color = presetColor(options.Preset)
            if color then
                local label = menuName(options.Text or title or kind)
                for _, node in ipairs(obj.Instance:GetDescendants()) do
                    if (node:IsA("TextLabel") or node:IsA("TextButton")) and node.Text == label then
                        for bindingIndex = #self.bindings, 1, -1 do
                            local binding = self.bindings[bindingIndex]
                            if binding.x == node and binding.property == "TextColor3" then
                                table.remove(self.bindings, bindingIndex)
                            end
                        end
                        node.TextColor3 = color
                    end
                end
            end
            self.widgets[flag] = obj
            if title and title ~= "" then
                table.insert(self.features, {name = title, section = section, obj = obj})
            end
        end)
        return obj
    end

    function Ui:_search(query)
        if not self.searchList then return end
        safe(function()
            for _, x in ipairs(self.searchList:GetChildren()) do
                if x:IsA("TextButton") then pcall(function() x:Destroy() end) end
            end
            query = tostring(query or ""):lower():gsub("^%s+", "")
            if query == "" then
                if self.popups[1] and self.popups[1].panel == self.searchPanel then
                    self:ClosePopup()
                end
                return
            end
            local count = 0
            for _, feature in ipairs(self.features) do
                if feature.name:lower():find(query, 1, true) then
                    count = count + 1
                    if count > 10 then break end
                    local target = feature
                    local b = self:_button(self.searchList,
                        target.section.path:gsub("/", " > ") .. " > " .. target.name)
                    b.Size = UDim2.new(1, -2, 0, 24)
                    b.TextSize = 12
                    b.TextXAlignment = Enum.TextXAlignment.Left
                    b.TextTruncate = Enum.TextTruncate.AtEnd
                    b.BackgroundTransparency = 1
                    b.Activated:Connect(function()
                        safe(function()
                            self.searchBox.Text = ""
                            self.searchBox:ReleaseFocus()
                            self:ClosePopup()
                            self:Select(target.section.tab.page, target.section.tab)
                            self:_schedule(nil, function()
                                if self.destroyed then return end
                                if target.section.reveal then target.section.reveal() end
                                local scroll = target.section.scroll or target.section.column
                                local row = target.obj.Instance
                                if scroll and row and row.Parent then
                                    local y = (row.AbsolutePosition.Y - scroll.AbsolutePosition.Y) / self.scale
                                        + scroll.CanvasPosition.Y
                                    self:_tween(scroll, {CanvasPosition = Vector2.new(0, math.max(0, y - 14))}, .5, Enum.EasingStyle.Quint)
                                end
                                if row and row.Parent then
                                    local glow = self:_softFill(row)
                                    glow.BackgroundColor3 = self.accent
                                    glow.BackgroundTransparency = .8
                                    self:_tween(glow, {BackgroundTransparency = 1}, 1.2)
                                    self:_schedule(1.3, function()
                                        if glow.Parent then glow:Destroy() end
                                    end)
                                end
                            end)
                        end)
                    end)
                end
            end
            if count == 0 then
                self:ClosePopup()
                return
            end
            local h = math.min(count, 10) * 26 + 14
            if self.popups[1] and self.popups[1].panel == self.searchPanel then
                local e = self.popups[1]
                e.height = h
                self:_tween(self.searchPanel, {Size = UDim2.fromOffset(420, h)}, .25)
            else
                self:_openPopup(self.searchBox, self.searchPanel, 420, h)
            end
        end)
    end

    function Ui:SidebarTab(title, icon)
        title = tostring(title or "Page")
        if type(icon) == "table" then icon = icon.Icon or icon.Image or icon.Asset end
        local page = {ui = self, title = title, Name = title, tabs = {}, Tabs = {}}
        self.Tabs[title] = page
        local slot = self:_frame(self.sideItems, {
            BackgroundTransparency = 1, Size = UDim2.fromOffset(50, 50),
            LayoutOrder = #self.pages + 1,
        })
        page.glow = self:_glow(slot, 25)
        local b = create("TextButton", {
            BackgroundColor3 = self.accent, BackgroundTransparency = 1,
            AutoButtonColor = false, Text = "", BorderSizePixel = 0,
            Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(42, 42), ZIndex = 3,
        }, slot)
        softSquare(b)
        self:_hoverGlow(b, 25)
        local root, tint = self:_icon(b, icon or "users", 26)
        if title:lower() == "players" then
            local sprite = root:FindFirstChild("IconImage")
            if sprite then
                local boldLayer = sprite:Clone()
                boldLayer.Name = "IconBoldLayer"
                boldLayer.Position = UDim2.fromOffset(0.7, 0)
                boldLayer.ImageTransparency = .4
                boldLayer.ZIndex = sprite.ZIndex + 1
                boldLayer.Parent = root
                local originalTint = tint
                tint = function(color)
                    originalTint(color)
                    boldLayer.ImageColor3 = color
                end
            end
        end
        page.button = b
        page.tint = tint
        local scale = root:FindFirstChildOfClass("UIScale")
        self:_connect(b.MouseEnter, function() self:_tween(scale, {Scale = 1.08}, .25, Enum.EasingStyle.Sine) end)
        self:_connect(b.MouseLeave, function() self:_tween(scale, {Scale = 1}, .3, Enum.EasingStyle.Sine) end)
        self:_connect(b.Activated, function()
            local target = page.lastTab or page.tabs[1]
            if target then self:Select(page, target) end
        end)
        table.insert(self.pages, page)
        table.insert(self.repaint, function()
            safe(function()
                local selected = self.selectedPage == page
                self:_tween(b, {
                    BackgroundColor3 = self.accent,
                    BackgroundTransparency = selected and 0 or 1,
                }, .35)
                tint(selected and Color3.fromRGB(0, 0, 0) or self.colors.muted:Lerp(self.colors.text, .35))
                page.glow(selected)
            end)
        end)

        function page:TopTab(name)
            name = tostring(name or "Tab")
            local ui = self.ui
            local tab = {page = self, title = name, Name = name, sections = {}, Groupboxes = {}}
            local width = math.clamp(
                TextService:GetTextSize(menuName(name), 13, Enum.Font.ArialBold, Vector2.new(10000, 10000)).X + 26,
                64, 220
            )
            tab.slot = ui:_frame(ui.tabButtons, {
                BackgroundTransparency = 1, Size = UDim2.fromOffset(width, 30),
                LayoutOrder = #self.tabs + 1, Visible = false,
            })
            tab.glow = ui:_glow(tab.slot, 4)
            tab.button = ui:_button(tab.slot, name, true)
            tab.button.TextTruncate = Enum.TextTruncate.AtEnd
            tab.button.Size = UDim2.fromScale(1, 1)
            tab.button.ZIndex = 3
            tab.button.BackgroundColor3 = ui.colors.sidebar
            tab.button.BackgroundTransparency = 0
            tab.button.TextColor3 = ui.colors.muted
            ui:_hoverGlow(tab.button)
            tab.body = create("CanvasGroup", {
                BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
                Visible = false, GroupTransparency = 1,
            }, ui.contents)

            tab.columns = {}
            tab.columnLayouts = {}

            function tab:ResizeContent() end

            for i = 1, 2 do
                local col = create("ScrollingFrame", {
                    Name = "Column" .. i, BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Position = UDim2.new((i - 1) * .5, i == 1 and 12 or 6, 0, 12),
                    Size = UDim2.new(.5, -20, 1, -24),
                    CanvasSize = UDim2.new(),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ScrollBarThickness = 0,
                    ScrollBarImageTransparency = 1,
                    VerticalScrollBarInset = Enum.ScrollBarInset.None,
                    HorizontalScrollBarInset = Enum.ScrollBarInset.None,
                }, tab.body)
                ui:_bind(col, "ScrollBarImageColor3", "accent")
                pad(col, 0, 1, 0, 2)
                local columnLayout = layout(col, 12)
                tab.columns[i] = col
                tab.columnLayouts[i] = columnLayout
            end

            ui:_connect(tab.button.Activated, function() ui:Select(self, tab) end)
            table.insert(ui.repaint, function()
                safe(function()
                    local selected = ui.selectedTab == tab
                    tab.glow(selected)
                end)
            end)
            table.insert(self.tabs, tab)
            self.Tabs[name] = tab
            self[name] = tab

            function tab:Section(sectionTitle, column, options)
                options = options or {}
                column = math.clamp(column or 1, 1, 2)
                local holder = ui:_frame(self.columns[column], {
                    BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 40),
                    LayoutOrder = #self.sections + 1, ClipsDescendants = true,
                }, "panel")
                round(holder, 6)
                local head = ui:_frame(holder, {
                    BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 40),
                }, "raised")
                round(head, 6)
                ui:_frame(head, {
                    BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -4),
                    Size = UDim2.new(1, 0, 0, 4),
                }, "raised")
                local heading = ui:_text(head, menuName(sectionTitle), nil, presetColor(options.Preset) or options.TitleColor)
                heading.Position = UDim2.fromOffset(14, 0)
                heading.Size = UDim2.new(1, -52, 1, 0)
                local arrow = ui:_icon(head, "chevron", 14, "muted")
                arrow.Position = UDim2.new(1, -22, .5, 0)
                arrow.Rotation = 180
                arrow.ZIndex = 6
                local headerButton = create("TextButton", {
                    BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
                    Size = UDim2.fromScale(1, 1), ZIndex = 5,
                }, head)
                local maxHeight = tonumber(options.MaxHeight)
                if not finite(maxHeight) then maxHeight = nil end
                local scroll
                if maxHeight then
                    maxHeight = math.max(60, maxHeight)
                    scroll = create("ScrollingFrame", {
                        BackgroundTransparency = 1, BorderSizePixel = 0,
                        Position = UDim2.fromOffset(12, 48), Size = UDim2.new(1, -24, 1, -60),
                        CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 2,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                    }, holder)
                    ui:_bind(scroll, "ScrollBarImageColor3", "muted")
                end
                local items = ui:_frame(scroll or holder, {
                    BackgroundTransparency = 1,
                    Position = scroll and UDim2.fromOffset(0, 0) or UDim2.fromOffset(12, 48),
                    Size = UDim2.new(1, scroll and 0 or -24, 0, 0),
                })
                layout(items, 8)
                local section = setmetatable({
                    ui = ui, tab = self, title = sectionTitle,
                    path = self.page.title .. "/" .. self.title .. "/" .. sectionTitle,
                    holder = holder, items = items, column = self.columns[column],
                    scroll = scroll, maxHeight = maxHeight, collapsed = false,
                }, Section)
                function section:SetCollapsed(value)
                    value = value == true
                    if self.collapsed == value then return end
                    self.collapsed = value
                    self.animateResize = true
                    ui:_tween(arrow, {Rotation = value and 0 or 180}, .25, Enum.EasingStyle.Quint)
                    self:_resizeNow()
                end
                section.reveal = function() section:SetCollapsed(false) end
                ui:_ownedConnect(holder, headerButton.Activated, function()
                    section:SetCollapsed(not section.collapsed)
                end)
                section:_watchRows()
                table.insert(self.sections, section)
                self.Groupboxes[sectionTitle] = section
                return section
            end

            function tab:AddLeftGroupbox(sectionTitle, options) return self:Section(sectionTitle, 1, options) end
            function tab:AddRightGroupbox(sectionTitle, options) return self:Section(sectionTitle, 2, options) end
            tab.AddLeftGroupBox = tab.AddLeftGroupbox
            tab.AddRightGroupBox = tab.AddRightGroupbox
            tab.AddGroupbox = tab.AddLeftGroupbox
            tab.AddGroupBox = tab.AddLeftGroupbox
            function tab:AddLeftTabbox(title, options) return ui:_createTabbox(self, 1, title, options) end
            function tab:AddRightTabbox(title, options) return ui:_createTabbox(self, 2, title, options) end
            tab.AddLeftTabBox = tab.AddLeftTabbox
            tab.AddRightTabBox = tab.AddRightTabbox
            tab.AddLeftSubtabBox = tab.AddLeftTabbox
            tab.AddRightSubtabBox = tab.AddRightTabbox

            if not ui.selectedTab then ui:Select(self, tab) end
            return tab
        end

        page.Tab = page.TopTab
        page.AddTab = page.TopTab
        return page
    end

    Ui.Page = Ui.SidebarTab

    function Ui:CreateHudSettings(tab, options)
        options = options or {}
        local window = self
        local section = tab:Section("menu", 2)
        local menuBind = section:Keybind({
            Text = "menu bind",
            Default = "RightShift",
            Callback = function() window:Toggle() end,
        })
        if menuBind then
            menuBind.AlwaysInList = true
            menuBind.IsActive = function() return window.visible end
        end
        local defaultVisible = options.DefaultVisible ~= false
        local items = {
            {"watermark", "hud_watermark", "SetWatermarkVisible"},
            {"keybinds list", "hud_keybinds", "SetKeybindListVisible"},
        }
        for _, item in ipairs(items) do
            local setter = item[3]
            section:Toggle({
                Text = item[1],
                Default = defaultVisible,
                Flag = item[2],
                Callback = function(value)
                    if type(window[setter]) == "function" then window[setter](window, value) end
                end,
            })
        end
        section:Dropdown({
            Text = "notification position",
            Options = {
                "Top left", "Top middle", "Top right",
                "Bottom left", "Bottom middle", "Bottom right",
            },
            Default = "Bottom left",
            Callback = function(value) window:SetNotificationPosition(value) end,
        })
        section:Dropdown({
            Text = "easing style",
            Options = {"Exponential", "Quad", "Sine", "Linear", "Quint"},
            Default = "Quint",
            Callback = function(value) window:SetEasingStyle(value) end,
        })
        section:Button({
            Text = "reset positions",
            Callback = function()
                window:ResetPositions()
                window:Notify("menu", "positions reset", 3)
            end,
        })
        return section
    end

    function Ui:CreateWindow(options) return Ui.new(options) end

    function Ui:Select(page, tab)
        if self.destroyed or not page or not tab or tab.page ~= page then return end
        safe(function()
            local old = self.selectedTab
            local pageChanged = old and old.page ~= page
            local direction = 1
            if old and old ~= tab then
                local items = pageChanged and self.pages or page.tabs
                local from = table.find(items, pageChanged and old.page or old) or 1
                local to = table.find(items, pageChanged and page or tab) or 1
                direction = to >= from and 1 or -1
            end
            self.selectedPage = page
            self.selectedTab = tab
            if self._extensionVisibilityChanged then self:_extensionVisibilityChanged() end
            page.lastTab = tab
            self.keybindDirty = true
            self.selectToken = (self.selectToken or 0) + 1
            for _, p in ipairs(self.pages) do
                for _, t in ipairs(p.tabs) do
                    t.slot.Visible = p == page
                    t.button:SetAttribute("Selected", t == tab)
                end
            end
            if old == tab then return end
            self:ClosePopup()
            local dx, dy = pageChanged and 0 or 18 * direction, pageChanged and 14 * direction or 0
            for _, p in ipairs(self.pages) do
                for _, t in ipairs(p.tabs) do
                    t.transitionToken = (t.transitionToken or 0) + 1
                    local active = self.tweens[t.body]
                    if active then
                        for _, property in ipairs({"GroupTransparency", "Position"}) do
                            local tween = active[property]
                            if tween then
                                active[property] = nil
                                pcall(function() tween:Cancel() end)
                            end
                        end
                    end
                    if t ~= tab and t ~= old then
                        t.body.Visible = false
                        t.body.GroupTransparency = 1
                        t.body.Position = UDim2.fromOffset(0, 0)
                    end
                end
            end
            for _, f in ipairs(self.repaint) do safe(f) end
            if old and old.body.Visible then
                local generation = old.transitionToken
                old.body.ZIndex = 1
                self:_tween(old.body, {
                    GroupTransparency = 1,
                    Position = UDim2.fromOffset(-dx, -dy),
                }, .3, Enum.EasingStyle.Quint)
                self:_schedule(.32, function()
                    if not self.destroyed
                        and old.transitionToken == generation
                        and self.selectedTab ~= old
                        and old.body.Parent then
                        old.body.Visible = false
                        old.body.Position = UDim2.fromOffset(0, 0)
                    end
                end)
            end
            if not tab.body.Visible then
                tab.body.Position = UDim2.fromOffset(dx, dy)
                tab.body.GroupTransparency = old and 1 or 0
            end
            tab.body.ZIndex = 2
            tab.body.Visible = true
            self:_tween(tab.body, {
                GroupTransparency = 0,
                Position = UDim2.fromOffset(0, 0),
            }, .45, Enum.EasingStyle.Quint)
        end)
    end

    function Section:_row(height, parent)
        self.counter = (self.counter or 0) + 1
        return self.ui:_frame(parent or self.items, {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or 24),
            LayoutOrder = self.counter,
        })
    end

    function Section:Label(options)
        options = type(options) == "table" and options or {Text = tostring(options)}
        local row = self:_row(20)
        local text = self.ui:_text(row, menuName(options.Text), nil, options.Color)
        text.Size = UDim2.new(1, 0, 1, 0)
        text.TextWrapped = options.DoesWrap == true or options.Wrap == true
        if text.TextWrapped then
            text.Size = UDim2.new(1, 0, 0, 20)
            text.AutomaticSize = Enum.AutomaticSize.Y
            self.ui:_ownedConnect(row, text:GetPropertyChangedSignal("AbsoluteSize"), function()
                local height = math.max(20, math.ceil(text.AbsoluteSize.Y / math.max(self.ui.scale or 1, .001)))
                if row.Size.Y.Offset ~= height then row.Size = UDim2.new(1, 0, 0, height) end
            end)
        end

        local attachments = self.ui:_frame(row, {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
        })
        local attLayout = create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 4),
        }, attachments)
        self.ui:_ownedConnect(row, attLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            safe(function()
                text.Size = UDim2.new(1, -attachments.AbsoluteSize.X, text.TextWrapped and 0 or 1,
                    text.TextWrapped and 20 or 0)
            end)
        end)

        local obj = {Instance = row, _ui = self.ui, Attachments = attachments}
        function obj:Set(v) self._ui:_changeText(text, v) end
        function obj:Get() return text.Text end
        return self.ui:_register(self, "Label", options.Text, obj, options)
    end

    function Section:Button(options)
        options = type(options) == "table" and options or {Text = tostring(options)}
        options.Callback = options.Callback or options.Func
        local row = self:_row(30)
        local b = self.ui:_button(row, options.Text or "Button", false, options.Preset)
        b.Size = UDim2.fromScale(1, 1)
        self.ui:_hoverGlow(b)
        local obj = {Instance = row, Button = b, _ui = self.ui}
        function obj:Press()
            if row and row.Parent and not self._ui:_popupOccludes(row) then invoke(options.Callback) end
        end
        self.ui:_ownedConnect(row, b.Activated, function() safe(function() obj:Press() end) end)
        return self.ui:_register(self, "Button", options.Text, obj, options)
    end

    local function paired(section, method, height, a, b)
        local row = section:_row(height)
        local left, right = method(section, a), method(section, b)
        for i, obj in ipairs({left, right}) do
            if obj and obj.Instance then
                obj.Instance.Parent = row
                obj.Instance.Position = UDim2.new((i - 1) * .5, i == 1 and 0 or 3, 0, 0)
                obj.Instance.Size = UDim2.new(.5, -3, 1, 0)
            end
        end
        return left, right
    end

    function Section:ButtonPair(a, b) return paired(self, self.Button, 30, a, b) end

    function Section:Output()
        local ui = self.ui
        local row = self:_row(0)
        row.Name = "Output"
        row.AutomaticSize = Enum.AutomaticSize.Y
        row.Visible = false
        layout(row, 2)

        local limit, order = 100, 0
        local lines = {}
        local output = {Instance = row}

        function output:Push(message)
            if not row.Parent then return end
            local index = order % limit + 1
            local line = lines[index]
            if not line then
                line = ui:_text(row, "", 12, "text")
                line.Size = UDim2.new(1, 0, 0, 18)
                line.AutomaticSize = Enum.AutomaticSize.Y
                line.TextWrapped = true
                lines[index] = line
            end
            order += 1
            line.LayoutOrder = order
            line.Text = tostring(message or "")
            line.Visible = true
            row.Visible = true
        end

        function output:Clear()
            if not row.Parent then return end
            for i = 1, math.min(order, limit) do
                lines[i].Visible = false
                lines[i].Text = ""
            end
            order = 0
            row.Visible = false
        end

        return output
    end

    function Section:Toggle(options)
        options = options or {}
        local ui = self.ui
        local row = self:_row(22)
        local track = ui:_button(row, "")
        track.Size = UDim2.fromOffset(32, 18)
        track.Position = UDim2.fromOffset(0, 2)
        pill(track); ui:_gradient(track); ui:_hoverGlow(track, 9)
        local thumb = ui:_frame(track, {
            BorderSizePixel = 0, Position = UDim2.fromOffset(3, 3),
            Size = UDim2.fromOffset(12, 12), ZIndex = 4,
        }, "muted")
        pill(thumb)
        local caption = ui:_text(row, menuName(options.Text or "toggle"), nil, presetColor(options.Preset) or "text")
        caption.Position = UDim2.fromOffset(46, 0)
        caption.Size = UDim2.new(1, -46, 1, 0)

        local attachments = ui:_frame(row, {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
            ClipsDescendants = false,
        })
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 8),
        }, attachments)

        caption.TextTruncate = Enum.TextTruncate.AtEnd
        attachments:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            safe(function()
                caption.Size = UDim2.new(1, -(attachments.AbsoluteSize.X / math.max(ui.scale, .001) + 54), 1, 0)
            end)
        end)

        local state, initialized = false, false
        local obj = {
            Instance = row, Button = track, Caption = caption, Attachments = attachments,
            ColorPickers = {},
        }

        local function paint(instant)
            safe(function()
                local p = {
                    Position = UDim2.fromOffset(state and 17 or 3, 3),
                    BackgroundColor3 = state and ui.colors.background or ui.colors.muted,
                }
                if instant then
                    for k, v in pairs(p) do thumb[k] = v end
                    track.BackgroundColor3 = state and ui.accent or ui.colors.raised
                else
                    ui:_tween(thumb, p, .3)
                    ui:_tween(track, {BackgroundColor3 = state and ui.accent or ui.colors.raised}, .35)
                end
            end)
        end
        function obj:Set(value, silent)
            local nextState = value == true
            local changed = state ~= nextState
            state = nextState
            ui.keybindDirty = true
            track:SetAttribute("Selected", state)
            paint(silent)
            if not silent and (changed or not initialized or options.AlwaysCallback) then
                local wasInitialized = initialized
                initialized = true
                invoke(options.Callback, state)
                if changed and wasInitialized and not ui._loadingConfig
                    and not ui.destroying and not ui.destroyed
                    and (obj.KeyPicker or (obj.KeyPickers and #obj.KeyPickers > 0)) then
                    ui:Notify("keybind", featureName(caption.Text, obj._section) .. (state and " enabled" or " disabled"), 3)
                end
            end
            return state
        end
        function obj:Get() return state end
        function obj:Toggle() return self:Set(not state) end
        ui:_ownedConnect(row, track.Activated, function()
            if not ui:_popupOccludes(row) then safe(function() obj:Toggle() end) end
        end)
        ui:_ownedConnect(row, caption.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                if not ui:_popupOccludes(row) then safe(function() obj:Toggle() end) end
            end
        end)
        local repaint = function() paint(false) end
        table.insert(ui.repaint, repaint)
        row.Destroying:Once(function()
            if state then safe(function() obj:Set(false) end) end
            local index = table.find(ui.repaint, repaint)
            if index then table.remove(ui.repaint, index) end
        end)
        safe(function() obj:Set(options.Default == true, true) end)
        ui:_register(self, "Toggle", options.Text, obj, options)
        if options.FireOnInit ~= false then
            ui:_schedule(nil, function()
                if not ui.destroyed and row.Parent and not initialized then
                    initialized = true
                    invoke(options.Callback, state)
                end
            end)
        else
            initialized = true
        end
        return obj
    end

    local function slider(section, options, isRange)
        options = options or {}
        local ui = section.ui
        local minimum, maximum = options.Min or 0, options.Max or 100
        if maximum <= minimum then return end
        local step = math.max(tonumber(options.Step) or 1, 1e-6)
        local compact = options.Compact == true
        local row = section:_row(compact and 40 or 50)
        local title = ui:_text(row, menuName(options.Text or "slider"))
        title.Size = UDim2.new(.65, 0, 0, 18)
        title.Visible = not compact
        local number = ui:_text(row, "")
        number.TextXAlignment = Enum.TextXAlignment.Right
        number.Position = UDim2.new(compact and 0 or .5, 0, 0, 0)
        number.Size = UDim2.new(compact and 1 or .5, 0, 0, 18)
        local bar = create("TextButton", {
            Text = "", AutoButtonColor = false, BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, compact and 18 or 26),
            Name = "SliderTrack", Size = UDim2.new(1, 0, 0, 18),
        }, row)
        ui:_bind(bar, "BackgroundColor3", "raised")
        pill(bar)
        ui:_hoverGlow(bar, 9)
        local fill = ui:_frame(bar, {BorderSizePixel = 0, Size = UDim2.fromScale(0, 1)}, "accent")
        pill(fill); ui:_gradient(fill)
        local function handle()
            local x = ui:_frame(bar, {
                Name = "SliderHandle", BackgroundTransparency = 0,
                BorderSizePixel = 0, AnchorPoint = Vector2.new(.5, .5),
                Size = UDim2.fromOffset(12, 12), ZIndex = 3, Active = false,
            }, "background")
            pill(x)
            return x
        end
        local right, left = handle(), isRange and handle() or nil
        local lo, hi = minimum, minimum
        local obj = {Instance = row}
        local function quantize(v)
            local numberValue = clamp(v, minimum, maximum)
            if numberValue <= minimum then return minimum end
            if numberValue >= maximum then return maximum end
            local snapped = math.clamp(minimum + math.floor((numberValue - minimum) / step + .5) * step, minimum, maximum)
            return math.round(snapped * 1000000) / 1000000
        end
        local function fmt(v)
            if type(options.FormatDisplayValue) == "function" then
                local ok, formatted = pcall(options.FormatDisplayValue, obj, v)
                if ok and formatted ~= nil then return tostring(formatted) end
            end
            return tostring(v)
        end
        local active
        function obj:Set(a, b, silent)
            safe(function()
                if not isRange then
                    silent = b
                    hi = quantize(a); lo = minimum
                else
                    if type(a) == "table" then
                        silent = type(b) == "boolean" and b or silent
                        b = a[2]; a = a[1]
                    end
                    lo, hi = quantize(a), quantize(b)
                    if lo > hi then lo, hi = hi, lo end
                end
                local f1, f2 = (lo - minimum) / (maximum - minimum), (hi - minimum) / (maximum - minimum)
                local function set(x, p)
                    if not x then return end
                    ui:_tween(x, p, .15, Enum.EasingStyle.Sine, silent or active ~= nil)
                end
                set(fill, {
                    Position = isRange and UDim2.new(f1, -18 * f1, 0, 0) or UDim2.fromOffset(0, 0),
                    Size = isRange
                        and UDim2.new(f2 - f1, 18 - 18 * (f2 - f1), 1, 0)
                        or UDim2.new(f2, 18 - 18 * f2, 1, 0),
                })
                set(right, {Position = UDim2.new(f2, 9 - 18 * f2, .5, 0)})
                if left then set(left, {Position = UDim2.new(f1, 9 - 18 * f1, .5, 0)}) end
                ui:_changeText(number, isRange and (fmt(lo) .. " - " .. fmt(hi)) or fmt(hi), silent or active ~= nil)
                if not silent then
                    if isRange then invoke(options.Callback, lo, hi) else invoke(options.Callback, hi) end
                end
            end)
        end
        function obj:Get() return isRange and {lo, hi} or hi end
        function obj:CancelInput() ui:_cancelPointers(self) end
        local function valueAt(input)
            local width = bar.AbsoluteSize.X
            local inset = math.min(bar.AbsoluteSize.Y / 2, width / 2)
            local fraction = math.clamp(
                (input.Position.X - bar.AbsolutePosition.X - inset) / math.max(1, width - 2 * inset),
                0, 1
            )
            return minimum + fraction * (maximum - minimum)
        end
        local function update(input)
            local n = valueAt(input)
            if active == "overlap" then
                if math.abs(n - lo) < 1e-6 then return end
                active = n < lo and "left" or "right"
            end
            if not isRange then
                if quantize(n) ~= hi then obj:Set(n) end
            elseif active == "left" then
                local nextLo = math.min(n, hi)
                if quantize(nextLo) ~= lo then obj:Set(nextLo, hi) end
            else
                local nextHi = math.max(n, lo)
                if quantize(nextHi) ~= hi then obj:Set(lo, nextHi) end
            end
        end
        ui:_ownedConnect(row, bar.InputBegan, function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch then return end
            if ui:_popupOccludes(row) then return end
            ui:_beginControlDrag(obj, input, bar, update, function() active = nil end)
            local n = valueAt(input)
            active = isRange
                and (lo == hi and "overlap" or (math.abs(n - lo) <= math.abs(n - hi) and "left" or "right"))
                or "right"
            safe(function() update(input) end)
        end)
        row.Destroying:Once(function() obj:CancelInput() end)
        safe(function()
            if isRange then
                obj:Set(options.Default or {minimum, maximum}, nil, true)
            else
                obj:Set(options.Default or minimum, true)
            end
        end)
        return ui:_register(section, isRange and "Range" or "Slider", options.Text, obj, options)
    end

    function Section:Slider(options) return slider(self, options, false) end
    function Section:RangeSlider(options) return slider(self, options, true) end
    function Section:SliderPair(a, b) return paired(self, self.Slider, 50, a, b) end

    function Section:Input(options)
        options = options or {}
        local ui = self.ui
        local row = self:_row(50)
        local t = ui:_text(row, menuName(options.Text or "input"))
        t.Size = UDim2.new(1, 0, 0, 18)
        local field = ui:_input(row, options.Placeholder or "Type here...", options.Default or "", "raised")
        field.ClearTextOnFocus = options.ClearTextOnFocus == true
        field.Position = UDim2.fromOffset(0, 20)
        field:FindFirstChildOfClass("UIPadding").PaddingRight = UDim.new(0, 30)
        local icon = ui:_icon(field, "settings", 13)
        icon.Position = UDim2.new(1, -17, .5, 0)
        local obj = {Instance = row}
        local previous = field.Text
        function obj:Set(value, silent)
            safe(function()
                if options.Numeric then
                    local n = tonumber(value)
                    if not n then return end
                    value = n
                end
                field.Text = tostring(value or "")
                previous = field.Text
                if not silent then invoke(options.Callback, field.Text) end
            end)
        end
        function obj:Get() return field.Text end
        ui:_ownedConnect(row, field:GetPropertyChangedSignal("Text"), function()
            safe(function()
                if options.MaxLength and #field.Text > options.MaxLength then
                    field.Text = field.Text:sub(1, options.MaxLength)
                end
            end)
        end)
        ui:_ownedConnect(row, field.FocusLost, function(enter)
            safe(function()
                if options.Numeric and not tonumber(field.Text) then
                    field.Text = previous
                    return
                end
                previous = field.Text
                invoke(options.Callback, field.Text, enter)
            end)
        end)
        return ui:_register(self, "Input", options.Text, obj, options)
    end

    function Section:Keybind(options)
        options = options or {}
        local ui = self.ui
        local row = self:_row(24)
        local t = ui:_text(row, menuName(options.Text or "keypicker"))
        t.Size = UDim2.new(.54, 0, 1, 0)
        t.TextTruncate = Enum.TextTruncate.AtEnd
        local b = create("TextButton", {
            Name = "KeyButton", BackgroundTransparency = 1, BorderSizePixel = 0,
            AutoButtonColor = false, Text = "", Font = Enum.Font.ArialBold,
            TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
            Size = UDim2.new(0, 0, 1, 0), ZIndex = 3,
        }, row)
        ui:_bind(b, "TextColor3", "muted")
        pad(b, 4)
        ui:_hoverGlow(b, 4, false)
        local key = "None"

        local obj = {
            Instance = row, Button = b,
            Name = options.Name or options.Text or "Keybind",
            Mode = ({always = "Always", hold = "Hold", toggle = "Toggle"})[tostring(options.Mode or "Toggle"):lower()] or "Toggle",
            ShowInList = options.ShowInList ~= false,
            Active = false, Held = false,
        }
        local compactHeight

        local function setKeyText(display, silent)
            ui:_changeText(b, display, silent)
            local measuredWidth = math.max(24, ui:_measureText(b) + 8)
            if compactHeight then
                local size = UDim2.fromOffset(measuredWidth, compactHeight)
                if row.Size ~= size then row.Size = size end
                b.AnchorPoint = Vector2.zero
                b.Position = UDim2.fromScale(0, 0)
                b.Size = UDim2.fromScale(1, 1)
                t.Visible = false
                return
            end
            local available = row.AbsoluteSize.X / math.max(ui.scale or 1, .001)
            local maximum = available > 0 and math.max(24, available - 32) or 130
            local width = math.min(maximum, measuredWidth)
            b.Size = UDim2.new(0, width, 1, 0)
            t.Size = UDim2.new(1, -width - 8, 1, 0)
        end

        function obj:SetCompact(height)
            compactHeight = height or 22
            setKeyText(b.Text, true)
            return self
        end

        local function draw(silent)
            safe(function()
                local display = key == "None" and "None" or keyName(key)
                setKeyText(display, silent)
                ui:_tween(b, {TextColor3 = ui.colors.muted}, .25)
            end)
        end

        function obj:Set(value, silent)
            local parsed = keyOf(value)
            if value ~= "None" and not parsed then return false end
            self:Reset()
            key = parsed and parsed.Name or "None"
            self.Active = false
            self.Held = false
            ui.keybindDirty = true
            if ui.listening == self then ui.listening = nil end
            draw(silent)
            if not silent then invoke(options.Changed, key) end
            return true
        end

        function obj:Get() return key end
        function obj:IsActive()
            if self.Mode == "Always" then return true end
            if self.LinkedToggle then return self.LinkedToggle:Get() == true end
            return self.Active
        end
        function obj:SetActive(value)
            self.Active = value == true
            ui.keybindDirty = true
        end
        function obj:Clear() return self:Set("None") end

        function obj:Press()
            if ui.destroyed or ui.destroying or key == "None" or self.Held then return end
            self.Held = true
            if self.Mode == "Toggle" and self.LinkedToggle then
                self.Active = self.LinkedToggle:Get()
            end
            self.Active = self.Mode == "Toggle" and not self.Active or (self.Mode ~= "Toggle")
            ui.keybindDirty = true
            invoke(options.Callback, key, self.Active)
        end

        function obj:Release()
            if not self.Held then return end
            self.Held = false
            if self.Mode ~= "Toggle" then self.Active = false end
            ui.keybindDirty = true
            if self.Mode == "Hold" then invoke(options.Callback, key, false) end
            invoke(options.Released, key)
        end

        function obj:Reset()
            self:Release()
            if self.Active then
                self.Active = false
                ui.keybindDirty = true
                if self.Mode == "Toggle" then invoke(options.Callback, key, false) end
            end
        end

        function obj:CancelCapture() draw(false) end

        function obj:Capture()
            if ui.listening == self then
                ui.listening = nil
                draw(false)
                return
            end
            if ui.listening then safe(function() ui.listening:CancelCapture() end) end
            local focused = Input:GetFocusedTextBox()
            if focused then focused:ReleaseFocus() end
            ui.listening = self
            setKeyText("...")
            ui:_tween(b, {TextColor3 = ui.accent}, .25)
        end

        local modeButtonHeight, modeGap, modePad = 22, 2, 5
        local modeOptions = {
            {name = "Always", apply = function() obj:Reset(); obj.Mode = "Always"; ui.keybindDirty = true end},
            {name = "Toggle", apply = function() obj:Reset(); obj.Mode = "Toggle"; ui.keybindDirty = true end},
            {name = "Hold", apply = function() obj:Reset(); obj.Mode = "Hold"; ui.keybindDirty = true end},
            {name = "Unbind key", apply = function() obj:Set("None") end},
        }
        local modeCount = #modeOptions
        local modeHeight = modePad * 2 + modeCount * modeButtonHeight + (modeCount - 1) * modeGap
        local modePopup = ui:_makePopup(110, modeHeight)
        modePopup:SetAttribute("StickyKeybindMode", true)
        pad(modePopup, modePad, modePad, modePad, modePad)
        create("UIListLayout", {Padding = UDim.new(0, modeGap), SortOrder = Enum.SortOrder.LayoutOrder}, modePopup)
        local modeButtons = {}
        local function refreshModeSelection()
            for name, btn in pairs(modeButtons) do
                local selected = (name == obj.Mode)
                btn:SetAttribute("Selected", selected)
                btn.TextColor3 = selected and ui.colors.ink or ui.colors.text
            end
        end
        function obj:GetConfig()
            return {key = key, mode = self.Mode}
        end
        function obj:SetConfig(value)
            local nextKey = type(value) == "table" and (value.key or value[1]) or value
            local mode = type(value) == "table" and (value.mode or value[2]) or self.Mode
            if mode ~= "Always" and mode ~= "Hold" and mode ~= "Toggle" then
                return false, "Invalid keybind mode"
            end
            if nextKey ~= "None" and not keyOf(nextKey) then return false, "Invalid keybind" end
            self:Reset()
            self.Mode = mode
            if not self:Set(nextKey) then return false, "Invalid keybind" end
            ui.keybindDirty = true
            refreshModeSelection()
            return true
        end
        for i, entry in ipairs(modeOptions) do
            local btn = ui:_button(modePopup, entry.name)
            btn.Size = UDim2.new(1, 0, 0, modeButtonHeight)
            btn.LayoutOrder = i
            btn.Active = true
            btn.ZIndex = 5
            modeButtons[entry.name] = btn
            btn.Activated:Connect(function()
                safe(function()
                    entry.apply()
                    refreshModeSelection()
                end)
            end)
        end

        local owned = {}
        local function connect(signal, fn)
            local c = ui:_ownedConnect(row, signal, fn)
            if c then table.insert(owned, c) end
        end

        connect(b.Activated, function()
            if obj.SkipNextActivation then
                obj.SkipNextActivation = false
            else
                safe(function() obj:Capture() end)
            end
        end)
        connect(row:GetPropertyChangedSignal("AbsoluteSize"), function()
            setKeyText(b.Text, true)
        end)
        connect(b.MouseEnter, function() ui:_tween(b, {TextColor3 = ui.accent}, .25) end)
        connect(b.MouseLeave, function()
            if ui.listening ~= obj then ui:_tween(b, {TextColor3 = ui.colors.muted}, .3) end
        end)
        connect(b.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                refreshModeSelection(); ui:_openPopup(b, modePopup, 110, modeHeight, self.popupOwner)
            end
        end)

        row.Destroying:Once(function()
            safe(function()
                obj:Reset()
                if ui.listening == obj then ui.listening = nil end
                local index = table.find(ui.keybinds, obj)
                if index then table.remove(ui.keybinds, index) end
                for _, connection in ipairs(owned) do
                    pcall(function() connection:Disconnect() end)
                    index = table.find(ui.connections, connection)
                    if index then table.remove(ui.connections, index) end
                end
                ui.keybindDirty = true
                if modePopup then pcall(function() modePopup:Destroy() end) end
            end)
        end)

        safe(function() obj:Set(options.Default or "None", true) end)
        table.insert(ui.keybinds, obj)
        ui.keybindDirty = true
        return ui:_register(self, "Keybind", options.Text, obj, options)
    end

    function Section:Dropdown(options)
        options = options or {}
        local ui = self.ui
        local row = self:_row(50)
        local t = ui:_text(row, menuName(options.Text or "dropdown"))
        t.Size = UDim2.new(1, 0, 0, 18)
        local b = ui:_button(row, "")
        b.Position = UDim2.fromOffset(0, 20)
        b.Size = UDim2.new(1, 0, 0, 30)
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextTruncate = Enum.TextTruncate.AtEnd
        pad(b, 12, 30)
        ui:_hoverGlow(b, 4, true)
        local arrow = ui:_icon(b, "chevron", 13)
        arrow.Position = UDim2.new(1, -17, .5, 0)
        local choices = clone(options.Options or options.Values)
        local multi = options.Multi == true
        local value = multi and {} or nil
        local popup = ui:_makePopup(220, 150)
        local entries = create("ScrollingFrame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(6, options.Searchable and 38 or 5),
            Size = UDim2.new(1, -12, 1, options.Searchable and -43 or -10),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            ScrollBarThickness = 0,
            ScrollBarImageTransparency = 1,
        }, popup)
        layout(entries, 2)
        local search
        if options.Searchable then
            search = ui:_input(popup, "Search...", "", "sidebar")
            search.Position = UDim2.fromOffset(6, 6)
            search.Size = UDim2.new(1, -12, 0, 27)
        end
        local obj = {Instance = row}
        local populate
        local function visibleChoices()
            local total = 0
            for _, child in ipairs(entries:GetChildren()) do
                if child:IsA("TextButton") and child.Visible then total = total + 1 end
            end
            return total
        end
        local function dropdownHeight()
            local maxVisible = math.max(1, tonumber(options.MaxVisibleDropdownItems) or 4)
            local rows = math.clamp(visibleChoices(), 1, maxVisible)
            return math.max(34, rows * 26 + (search and 43 or 10))
        end
        local function syncPopupHeight()
            safe(function()
                if not popup.Visible or not popup.Parent then return end
                local entry
                for _, candidate in ipairs(ui.popups) do
                    if candidate.panel == popup then
                        entry = candidate
                        break
                    end
                end
                if not entry then return end
                local layerY = ui.popupLayer.AbsolutePosition.Y
                local anchorY = (b.AbsolutePosition.Y - layerY) / ui.scale
                    + b.AbsoluteSize.Y / ui.scale + 6
                local available = math.max(1, ui.viewport.Y - anchorY - 6)
                local height = math.min(dropdownHeight(), available)
                if math.abs((entry.height or 0) - height) < .5 then return end
                entry.height = height
                ui:_tween(popup, {Size = UDim2.fromOffset(entry.width, height)}, .2, Enum.EasingStyle.Quint)
            end)
        end
        local function draw(silent)
            safe(function()
                local text
                if multi then
                    local texts = {}
                    for _, v in ipairs(value) do
                        local display = type(options.FormatDisplayValue) == "function" and options.FormatDisplayValue(v) or nil
                        table.insert(texts, tostring(display or v))
                    end
                    text = #texts > 0 and table.concat(texts, ", ") or (options.Placeholder or "Select...")
                else
                    local display = value ~= nil and type(options.FormatDisplayValue) == "function"
                        and options.FormatDisplayValue(value) or nil
                    text = value ~= nil and tostring(display or value) or (options.Placeholder or "Select...")
                end
                ui:_changeText(b, options.SpecialType and text or menuName(text), silent)
            end)
        end
        function obj:Set(v, silent)
            safe(function()
                if multi then
                    value = {}
                    for _, item in ipairs(type(v) == "table" and v or {}) do
                        if table.find(choices, item) and not table.find(value, item) then
                            table.insert(value, item)
                        end
                    end
                else
                    if table.find(choices, v) then value = v else value = nil end
                end
                draw(silent)
                if popup.Visible then
                    for _, choice in ipairs(entries:GetChildren()) do
                        if choice:IsA("TextButton") then
                            local item = choices[choice:GetAttribute("ChoiceIndex")]
                            local on = multi and table.find(value, item) or (not multi and value == item)
                            choice:SetAttribute("Selected", not not on)
                        end
                    end
                end
                if not silent then invoke(options.Callback, obj:Get()) end
            end)
        end
        function obj:Get() return multi and clone(value) or value end
        function obj:SetOptions(values, keep)
            safe(function()
                local old = obj:Get()
                choices = clone(values or {})
                if keep then obj:Set(old, true)
                else obj:Set(multi and {} or choices[1], true) end
                if popup.Visible then populate() end
            end)
        end
        populate = function()
            safe(function()
                for _, x in ipairs(entries:GetChildren()) do
                    if x:IsA("TextButton") then pcall(function() x:Destroy() end) end
                end
                local query = search and search.Text:lower() or ""
                for index, item in ipairs(choices) do
                    if tostring(item):lower():find(query, 1, true) then
                        local entry = item
                        local choice = create("TextButton", {
                            BackgroundColor3 = ui.colors.hover,
                            BackgroundTransparency = 1, Text = options.SpecialType and tostring(entry) or menuName(entry),
                            Font = Enum.Font.ArialBold, TextSize = 12,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            Size = UDim2.new(1, -3, 0, 24),
                            LayoutOrder = index, AutoButtonColor = false,
                        }, entries)
                        round(choice, 4)
                        pad(choice, 7, 7)
                        choice:SetAttribute("ChoiceIndex", index)
                        local selected = multi and table.find(value, entry) or (not multi and value == entry)
                        choice:SetAttribute("Selected", not not selected)
                        local disabledChoice = type(options.DisabledValues) == "table"
                            and table.find(options.DisabledValues, entry) ~= nil
                        choice:SetAttribute("DisabledChoice", disabledChoice)
                        choice.TextColor3 = disabledChoice and ui.colors.outline
                            or (choice:GetAttribute("Selected") and ui.colors.text or ui.colors.muted)
                        choice.BackgroundTransparency = selected and 0 or 1
                        choice.TextTransparency = .6
                        choice.Active = not disabledChoice
                        ui:_tween(choice, {TextTransparency = 0}, .25)
                        local hovered = false
                        local function paintChoice()
                            local selected = choice:GetAttribute("Selected") == true
                            choice.BackgroundTransparency = selected and 0 or 1
                            ui:_tween(choice, {TextColor3 = disabledChoice and ui.colors.outline
                                or ((selected or hovered) and ui.colors.text or ui.colors.muted)}, .14)
                        end
                        choice.MouseEnter:Connect(function()
                            hovered = not disabledChoice
                            paintChoice()
                        end)
                        choice.MouseLeave:Connect(function()
                            hovered = false
                            paintChoice()
                        end)
                        choice:GetAttributeChangedSignal("Selected"):Connect(paintChoice)
                        choice.Activated:Connect(function()
                            safe(function()
                                if choice:GetAttribute("DisabledChoice") then return end
                                if multi then
                                    local nextValue = clone(value)
                                    local i = table.find(nextValue, entry)
                                    if i then table.remove(nextValue, i) else table.insert(nextValue, entry) end
                                    obj:Set(nextValue)
                                else
                                    obj:Set(entry)
                                    for i, e in ipairs(ui.popups) do
                                        if e.panel == popup then
                                            ui:_closeAfter(i - 1)
                                            break
                                        end
                                    end
                                end
                            end)
                        end)
                    end
                end
                syncPopupHeight()
            end)
        end
        if search then
            ui:_ownedConnect(row, search:GetPropertyChangedSignal("Text"), function() safe(populate) end)
        end
        ui:_ownedConnect(row, b.Activated, function()
            safe(function()
                populate()
                local h = dropdownHeight()
                if ui:_openPopup(
                    b, popup, math.max(140, math.floor(b.AbsoluteSize.X / ui.scale)), h, self.popupOwner,
                    function() ui:_tween(arrow, {Rotation = 0}, .25) end
                ) then
                    ui:_tween(arrow, {Rotation = 180}, .3)
                end
            end)
        end)
        local initial = options.Default
        if initial == nil then initial = multi and {} or choices[1] end
        safe(function() obj:Set(initial, true) end)
        return ui:_register(self, "Dropdown", options.Text, obj, options)
    end

    function Section:List(options)
        options = options or {}
        local ui = self.ui
        local row = self:_row(0)
        local heading = ui:_text(row, menuName(options.Text or "list"))
        heading.Size = UDim2.new(1, 0, 0, 18)
        local search
        local top = 23
        if options.Searchable ~= false then
            search = ui:_input(row, "Search...", "", "sidebar")
            search.Position = UDim2.fromOffset(0, 22)
            search.Size = UDim2.new(1, 0, 0, 28)
            search:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 30)
            local icon = ui:_icon(search, "search", 13)
            icon.Position = UDim2.new(0, 15, .5, 0)
            top = 55
        end
        local scroll = create("ScrollingFrame", {
            BackgroundColor3 = ui.colors.raised, BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, top),
            Size = UDim2.new(1, 0, 1, -top),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(), ScrollBarThickness = 0, ScrollBarImageTransparency = 1,
        }, row)
        ui:_bind(scroll, "BackgroundColor3", "raised")
        ui:_bind(scroll, "ScrollBarImageColor3", "accent")
        round(scroll, 4)
        pad(scroll, 5, 5, 5, 5)
        layout(scroll, 0)
        local choices = clone(options.Options)
        local value = options.Default
        if value == nil then value = choices[1] end
        local maxListHeight = math.max(34, tonumber(options.Height) or (options.ConfigList and 260 or 200))
        local textOnlyHover = options.ConfigList or options.NoHoverOutline
        local rows = {}
        local function paintChoice(entry, instant)
            local selected = entry.value == value
            ui:_tween(entry.button, {
                TextColor3 = (selected or entry.hovered) and ui.colors.text or ui.colors.muted,
                BackgroundColor3 = ui.colors.hover,
                BackgroundTransparency = selected and 0 or (entry.hovered and not textOnlyHover and .9 or 1),
            }, .14, nil, instant)
        end
        local function fitHeight(count)
            local listHeight = math.clamp(count * 24 + 10, 34, maxListHeight)
            local height = top + listHeight
            if math.abs(row.Size.Y.Offset - height) >= .5 then
                row.Size = UDim2.new(1, 0, 0, height)
            end
        end
        local obj = {Instance = row}
        function obj:Get() return value end
        function obj:Set(v, silent)
            safe(function()
                if table.find(choices, v) then value = v else value = nil end
                for _, entry in ipairs(rows) do paintChoice(entry, silent) end
                if not silent then invoke(options.Callback, value) end
            end)
        end
        function obj:SetOptions(values)
            safe(function()
                local nextChoices = values or {}
                local unchanged = #choices == #nextChoices
                if unchanged then
                    for i, item in ipairs(choices) do
                        if item ~= nextChoices[i] then unchanged = false; break end
                    end
                end
                if unchanged then return end
                choices = clone(nextChoices)
                if not table.find(choices, value) then value = choices[1] end
                obj:Refresh()
            end)
        end
        function obj:Refresh()
            safe(function()
                local query = search and search.Text:lower() or ""
                local count = 0
                for i, item in ipairs(choices) do
                    local entry = rows[i]
                    if entry and entry.value ~= item then
                        entry.button:Destroy()
                        entry = nil
                    end
                    if not entry then
                        local text = tostring(item)
                        local b = create("TextButton", {
                            BackgroundTransparency = 1, Text = text,
                            Font = Enum.Font.ArialBold, TextSize = 12,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            Size = UDim2.new(1, 0, 0, 24), LayoutOrder = i,
                            AutoButtonColor = false, TextTruncate = Enum.TextTruncate.AtEnd,
                        }, scroll)
                        round(b, 4)
                        pad(b, 8)
                        entry = {button = b, value = item, searchText = text:lower()}
                        rows[i] = entry
                        local current = entry
                        paintChoice(current, true)
                        b.Activated:Connect(function() obj:Set(current.value) end)
                        b.MouseEnter:Connect(function()
                            current.hovered = true
                            paintChoice(current)
                        end)
                        b.MouseLeave:Connect(function()
                            current.hovered = false
                            paintChoice(current)
                        end)
                    end
                    local visible = query == "" or entry.searchText:find(query, 1, true) ~= nil
                    if entry.button.Visible ~= visible then
                        entry.hovered = false
                        entry.button.Visible = visible
                    end
                    if visible then
                        count += 1
                        paintChoice(entry, true)
                    end
                end
                for i = #rows, #choices + 1, -1 do
                    rows[i].button:Destroy()
                    rows[i] = nil
                end
                fitHeight(count)
            end)
        end
        if search then
            local queued = false
            ui:_ownedConnect(row, search:GetPropertyChangedSignal("Text"), function()
                if queued then return end
                queued = true
                ui:_schedule(nil, function()
                    queued = false
                    if not ui.destroyed and row.Parent then obj:Refresh() end
                end)
            end)
        end
        local repaint = function()
            safe(function()
                for _, entry in ipairs(rows) do paintChoice(entry) end
            end)
        end
        table.insert(ui.repaint, repaint)
        row.Destroying:Once(function()
            local index = table.find(ui.repaint, repaint)
            if index then table.remove(ui.repaint, index) end
        end)
        safe(function() obj:Refresh() end)
        return ui:_register(self, "List", options.Text, obj, options)
    end

    function Section:Colorpicker(options)
        options = options or {}
        local ui = self.ui
        local row = self:_row(24)
        local heading = ui:_text(row, menuName(options.Text or "colorpicker"))
        heading.Size = UDim2.new(1, -35, 1, 0)
        local swatch = create("TextButton", {
            BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
        }, row)
        pill(swatch); ui:_gradient(swatch)
        ui:_hoverGlow(swatch, 9)

        local base = options.Default or Color3.fromRGB(255, 255, 255)
        local h, s, v = base:ToHSV()
        local obj = {Instance = row, Swatch = swatch}
        local refresh
        local active

        local popup = ui:_makePopup(210, 190)

        function obj:Get()
            return {
                r = math.round(base.R * 255), g = math.round(base.G * 255), b = math.round(base.B * 255),
                mode = "Static",
            }
        end

        local function changed(silent)
            safe(function()
                base = Color3.fromHSV(h, s, v)
                local col = base
                swatch.BackgroundColor3 = col
                swatch.BackgroundTransparency = 0
                if refresh and popup.Visible then refresh() end
                if not silent then invoke(options.Callback, col, "Static") end
            end)
        end

        function obj:Set(value, silent)
            safe(function()
                if typeof(value) == "Color3" then
                    h, s, v = value:ToHSV()
                elseif type(value) == "table" then
                    h, s, v = Color3.fromRGB(
                        clamp(value.r or value[1], 0, 255),
                        clamp(value.g or value[2], 0, 255),
                        clamp(value.b or value[3], 0, 255)
                    ):ToHSV()
                else
                    return
                end
                changed(silent)
            end)
        end

        local square = ui:_frame(popup, {
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
            Position = UDim2.fromOffset(10, 10),
            Size = UDim2.new(1, -44, 0, 140), Active = true,
        })
        round(square, 4)
        local sat = create("UIGradient", {
            Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(h, 1, 1)),
        }, square)
        local dark = ui:_frame(square, {
            BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
        })
        create("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0, 0, 0)),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0),
            }),
        }, dark)
        local marker = ui:_frame(square, {
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1,
            BorderSizePixel = 0, Size = UDim2.fromOffset(14, 14),
            AnchorPoint = Vector2.new(.5, .5), ZIndex = 5, Active = false,
        })
        pill(marker)

        local hue = ui:_frame(popup, {
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
            Position = UDim2.new(1, -26, 0, 10),
            Size = UDim2.fromOffset(15, 140), Active = true,
        })
        round(hue, 4)
        local hueColors = {}
        for i = 0, 6 do
            table.insert(hueColors, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
        end
        create("UIGradient", {Rotation = 90, Color = ColorSequence.new(hueColors)}, hue)
        local hueMarker = ui:_frame(hue, {
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1,
            BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, .5),
            Size = UDim2.fromOffset(14, 14), ZIndex = 5, Active = false,
        })
        hueMarker.Position = UDim2.fromScale(0.5, 0)
        pill(hueMarker)

        local rgb = ui:_input(popup, "R, G, B", "")
        rgb.Position = UDim2.fromOffset(10, 156)
        rgb.Size = UDim2.new(1, -20, 0, 28)

        local lastHue
        refresh = function()
            safe(function()
                if lastHue ~= h then
                    sat.Color = ColorSequence.new(white, Color3.fromHSV(h, 1, 1))
                    ui:_tween(hueMarker, {Position = UDim2.fromScale(0.5, h)}, .09, Enum.EasingStyle.Sine, not active)
                    lastHue = h
                end
                ui:_tween(marker, {Position = UDim2.fromScale(s, 1 - v)}, .09, Enum.EasingStyle.Sine, not active)
                if not rgb:IsFocused() then
                    local c = obj:Get()
                    rgb.Text = string.format("%d, %d, %d", c.r, c.g, c.b)
                end
            end)
        end

        local function pick(input)
            safe(function()
                if active == "square" then
                    s = math.clamp((input.Position.X - square.AbsolutePosition.X) / math.max(1, square.AbsoluteSize.X), 0, 1)
                    v = 1 - math.clamp((input.Position.Y - square.AbsolutePosition.Y) / math.max(1, square.AbsoluteSize.Y), 0, 1)
                elseif active == "hue" then
                    h = math.clamp((input.Position.Y - hue.AbsolutePosition.Y) / math.max(1, hue.AbsoluteSize.Y), 0, 1)
                end
                changed(false)
            end)
        end
        for _, entry in ipairs({{square, "square"}, {hue, "hue"}}) do
            ui:_ownedConnect(row, entry[1].InputBegan, function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    ui:_beginControlDrag(obj, input, popup, pick, function() active = nil end)
                    active = entry[2]
                    pick(input)
                end
            end)
        end
        function obj:CancelInput() ui:_cancelPointers(self) end
        ui:_ownedConnect(row, rgb.FocusLost, function()
            safe(function()
                local r, g, b = rgb.Text:match("^%s*([%d%.]+)%s*,%s*([%d%.]+)%s*,%s*([%d%.]+)%s*$")
                if tonumber(r) and tonumber(g) and tonumber(b) then
                    obj:Set({r = r, g = g, b = b})
                end
                refresh()
            end)
        end)

        local section = self
        function obj:Open()
            safe(function()
                refresh()
                local height = rgb.Position.Y.Offset + rgb.Size.Y.Offset + 6
                ui:_openPopup(swatch, popup, 210, height, section.popupOwner, function() obj:CancelInput() end)
            end)
        end
        ui:_ownedConnect(row, swatch.Activated, function() safe(function() obj:Open() end) end)

        row.Destroying:Once(function()
            obj:CancelInput()
            pcall(function() popup:Destroy() end)
        end)

        changed(true)
        return ui:_register(self, "Color", options.Text, obj, options)
    end

    function Section:Colorpickers(options)
        options = options or {}
        local colors = options.Colors or options.Default or {Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255)}
        local count = #colors
        local row = self:_row(24)
        local heading = self.ui:_text(row, menuName(options.Text or "colorpickers"))
        heading.Position = UDim2.fromOffset(0, 0)
        heading.Size = UDim2.new(1, -(count * 24 + 4), 1, 0)

        local container = self.ui:_frame(row, {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(count * 24, 24),
        })
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 4),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, container)

        local result = {}
        for i, color in ipairs(colors) do
            local o = self:Colorpicker({
                Text = (options.Text or "Colorpickers") .. " " .. i,
                Default = color,
                Flag = options.Flag and (options.Flag .. "/" .. i),
                Callback = options.Callback,
            })
            if o and o.Instance then
                o.Instance.Parent = container
                o.Instance.Size = UDim2.fromOffset(20, 24)
                o.Instance.LayoutOrder = i
                for _, x in ipairs(o.Instance:GetChildren()) do
                    if x:IsA("TextLabel") then x.Visible = false end
                end
            end
            table.insert(result, o)
        end
        return table.unpack(result)
    end

    function Section:ToggleColor(options)
        options = options or {}
        local row = self:_row(24)
        local toggle = self:Toggle(options)
        if toggle and toggle.Instance then
            toggle.Instance.Parent = row
            toggle.Instance.Size = UDim2.new(1, -28, 1, 0)
        end
        local color = self:Colorpicker({
            Text = (options.Text or "Toggle") .. " Color",
            Default = options.Color or Color3.fromRGB(65, 136, 163),
            Flag = options.Flag and options.Flag .. "/Color",
            Callback = options.ColorCallback,
        })
        if color and color.Instance then
            color.Instance.Parent = row
            color.Instance.Position = UDim2.new(1, -26, 0, 0)
            color.Instance.Size = UDim2.fromOffset(26, 24)
            for _, x in ipairs(color.Instance:GetChildren()) do
                if x:IsA("TextLabel") then x.Visible = false end
            end
        end
        return toggle, color
    end

    function Section:ToggleKeybind(options)
        options = options or {}
        local row = self:_row(24)
        local toggle = self:Toggle(options)
        if toggle and toggle.Instance then
            toggle.Instance.Parent = row
            toggle.Instance.Size = UDim2.new(1, -80, 1, 0)
        end
        local bind
        bind = self:Keybind({
            Text = (options.Text or "Toggle") .. " Key",
            Name = options.Text or "Toggle",
            Mode = options.Mode or "Toggle",
            Default = options.Key or "None",
            Flag = options.Flag and options.Flag .. "/Key",
            Callback = function(key, active)
                local mode = bind and bind.Mode or options.Mode or "Toggle"
                if mode == "Hold" or mode == "Toggle" then safe(function() toggle:Set(active) end)
                else safe(function() toggle:Toggle() end) end
                invoke(options.KeyCallback, key, toggle:Get())
            end,
        })
        if bind then
            bind.LinkedToggle = toggle
            toggle.KeyPicker = bind
            self.ui.keybindDirty = true
            if bind.Instance then
                bind.Instance.Parent = row
                bind.Instance.AnchorPoint = Vector2.new(1, 0)
                bind.Instance.Position = UDim2.fromScale(1, 0)
                bind:SetCompact(24)
                self.ui:_ownedConnect(row, bind.Instance:GetPropertyChangedSignal("Size"), function()
                    toggle.Instance.Size = UDim2.new(1, -bind.Instance.Size.X.Offset - 8, 1, 0)
                end)
                toggle.Instance.Size = UDim2.new(1, -bind.Instance.Size.X.Offset - 8, 1, 0)
                for _, child in ipairs(bind.Instance:GetChildren()) do
                    if child:IsA("TextLabel") then child.Visible = false end
                end
            end
        end
        return toggle, bind
    end

    function Section:GearToggle(options)
        options = options or {}
        local ui = self.ui
        local row = self:_row(24)
        local toggle = self:Toggle(options)
        if toggle and toggle.Instance then
            toggle.Instance.Parent = row
            toggle.Instance.Size = UDim2.new(1, -26, 1, 0)
        end
        local gear = create("TextButton", {
            Text = "", BackgroundTransparency = 1,
            Size = UDim2.fromOffset(24, 24),
            Position = UDim2.new(1, -24, 0, 0),
        }, row)
        local icon, tint = ui:_icon(gear, "settings", 17)
        icon.Position = UDim2.fromScale(0.5, 0.5)
        ui:_hoverGlow(gear)
        local gearWidth = 210
        local popup = ui:_makePopup(gearWidth, 1)
        local items = create("ScrollingFrame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(8, 8),
            Size = UDim2.new(1, -16, 1, -16),
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 0,
            ScrollBarImageTransparency = 1,
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, popup)
        layout(items, 4)
        local gearHeight = ui:_fitPopupToContent(popup, items, 4, 16, 38, gearWidth)
        local gearSection = setmetatable({
            ui = ui, tab = self.tab,
            title = (options.Text or "Toggle") .. " Gear",
            path = self.path .. "/" .. (toggle and toggle.Flag or "gear") .. "/Gear",
            items = items, column = self.column, popupOwner = popup,
        }, Section)
        local parentSection = self
        gearSection.reveal = function()
            safe(function()
                ui:Select(parentSection.tab.page, parentSection.tab)
                ui:_openPopup(gear, popup, gearWidth, gearHeight(), parentSection.popupOwner)
            end)
        end
        if options.Build then
            invoke(options.Build, gearSection)
        else
            gearSection:Toggle({Text = "gear toggle", Default = true, Callback = options.GearCallback})
            gearSection:Dropdown({Text = "gear dropdown", Options = options.GearOptions or {"Option1", "Option2", "Option3"}})
            gearSection:Slider({Text = "gear slider", Min = 0, Max = 100, Default = 25})
            gearSection:Button({Text = "gear button", Callback = options.GearButtonCallback})
        end
        ui:_ownedConnect(row, gear.MouseEnter, function()
            ui:_tween(icon, {Rotation = 45}, .35); tint(ui.accent)
        end)
        ui:_ownedConnect(row, gear.MouseLeave, function()
            ui:_tween(icon, {Rotation = 0}, .35); tint(ui.colors.muted)
        end)
        ui:_ownedConnect(row, gear.Activated, function()
            safe(function()
                ui:_openPopup(gear, popup, gearWidth, gearHeight(), self.popupOwner)
            end)
        end)
        if toggle then toggle.Gear = gearSection end
        return toggle
    end

    local function shallowCopy(source)
        local result = {}
        for key, value in pairs(source or {}) do result[key] = value end
        return result
    end

    local function normalizeIndexedArgs(index, options, fallbackText)
        if type(index) == "table" then
            options = index
            index = options.Index or options.Idx or options.Flag or options.Text
        end
        options = shallowCopy(options)
        index = index or options.Index or options.Idx or options.Flag or options.Text or fallbackText
        if index ~= nil then index = tostring(index) end
        if options.Text == nil and index then options.Text = index end
        if index and options.Flag == nil then options.Flag = index end
        return index, options
    end

    local function multiValueToArray(value, choices)
        local result = {}
        if type(value) ~= "table" then return result end
        local isArray = #value > 0
        if isArray then
            for _, item in ipairs(value) do
                if table.find(choices, item) and not table.find(result, item) then
                    table.insert(result, item)
                end
            end
        else
            for item, enabled in pairs(value) do
                if enabled and table.find(choices, item) and not table.find(result, item) then
                    table.insert(result, item)
                end
            end
            table.sort(result, function(a, b) return tostring(a) < tostring(b) end)
        end
        return result
    end

    function Ui:_publicValue(control, kind, rawValue, options)
        if rawValue == nil and control and control.Get then
            local ok, value = pcall(control.Get, control)
            if ok then rawValue = value end
        end
        if kind == "Dropdown" and options and options.Multi then
            local map = {}
            for _, item in ipairs(rawValue or {}) do map[item] = true end
            return map
        elseif kind == "Color" then
            if type(rawValue) == "table" then
                return Color3.fromRGB(
                    clamp(rawValue.r or rawValue[1], 0, 255),
                    clamp(rawValue.g or rawValue[2], 0, 255),
                    clamp(rawValue.b or rawValue[3], 0, 255)
                )
            end
        elseif kind == "Range" and type(rawValue) == "table" then
            return {rawValue[1], rawValue[2]}
        end
        return rawValue
    end

    function Ui:_expose(index, control, kind, options)
        if not index or index == "" or not control then return control end
        if self.namedControls[index] then return control end

        options = options or {}
        safe(function()
            self.namedControls[index] = control
            control.Index = index
            control.Value = self:_publicValue(control, kind, nil, options)

            control._changedCallbacks = control._changedCallbacks or {}
            control._clickCallbacks = control._clickCallbacks or {}
            control.Tooltip = options.Tooltip
            control.DisabledTooltip = options.DisabledTooltip

            if (type(options.Tooltip) == "string" and options.Tooltip ~= "")
                or (type(options.DisabledTooltip) == "string" and options.DisabledTooltip ~= "") then
                if not self.tooltipPanel then
                    self.tooltipPanel = self:_frame(self.root, {
                        Name = "ControlTooltip", BackgroundTransparency = 0,
                        BorderSizePixel = 0, Visible = false, ZIndex = 350,
                        Size = UDim2.fromOffset(100, 28),
                    }, "raised")
                    round(self.tooltipPanel, 4)
                    self.tooltipLabel = self:_text(self.tooltipPanel, "", 11, "text")
                    self.tooltipLabel.Position = UDim2.fromOffset(8, 4)
                    self.tooltipLabel.ZIndex = 351
                    self.tooltipLabel.TextWrapped = true
                    self.tooltipLabel.TextYAlignment = Enum.TextYAlignment.Center
                end
                local tooltipPanel = self.tooltipPanel
                local tooltipLabel = self.tooltipLabel
                local function showTooltip()
                    safe(function()
                        if self.destroyed or not self.visible or not control.Instance.Parent then return end
                        local message = control.Disabled and (options.DisabledTooltip or options.Tooltip) or options.Tooltip
                        if type(message) ~= "string" or message == "" then
                            tooltipPanel.Visible = false
                            return
                        end
                        local bounds = TextService:GetTextSize(message, tooltipLabel.TextSize, tooltipLabel.Font, Vector2.new(240, 1000))
                        local width = math.clamp(bounds.X, 60, 240)
                        local height = math.max(20, bounds.Y)
                        tooltipLabel.Text = message
                        tooltipLabel.Size = UDim2.fromOffset(width, height)
                        tooltipPanel.Size = UDim2.fromOffset(width + 16, height + 8)
                        local anchor = control.Instance.AbsolutePosition + Vector2.new(0, control.Instance.AbsoluteSize.Y + 6)
                        local position = (anchor - self.root.AbsolutePosition) / self.scale
                        position = Vector2.new(
                            math.clamp(position.X, 6, math.max(6, self.viewport.X - width - 22)),
                            math.clamp(position.Y, 6, math.max(6, self.viewport.Y - height - 20))
                        )
                        tooltipPanel.Position = UDim2.fromOffset(position.X, position.Y)
                        tooltipPanel.Visible = true
                    end)
                end
                self:_ownedConnect(control.Instance, control.Instance.MouseEnter, showTooltip)
                self:_ownedConnect(control.Instance, control.Instance.MouseLeave, function()
                    safe(function()
                        if tooltipPanel.Parent then tooltipPanel.Visible = false end
                    end)
                end)
            end

            local registry = kind == "Toggle" and self.Toggles
                or kind == "Label" and self.Labels
                or kind == "Button" and self.Buttons
                or self.Options
            registry[index] = control

            local originalCallback = options.Callback
            options.Callback = function(...)
                local args = table.pack(...)
                safe(function()
                    local value
                    local finishedSuppressed = kind == "Input"
                        and options.Finished == true
                        and args.n > 1
                        and args[2] ~= true

                    if kind == "Range" then
                        value = {args[1], args[2]}
                    elseif kind == "Color" then
                        value = args[1]
                        control.Mode = args[2]
                    elseif kind == "Dropdown" and options.Multi then
                        value = self:_publicValue(control, kind, args[1], options)
                    elseif kind == "Keybind" then
                        value = control:Get()
                    elseif kind ~= "Button" and kind ~= "Label" then
                        value = args[1]
                    end

                    if value ~= nil then control.Value = value end
                    if kind ~= "Keybind" and not finishedSuppressed then
                        for _, callback in ipairs(control._changedCallbacks) do
                            invoke(callback, control.Value, table.unpack(args, 1, args.n))
                        end
                    end
                    if not finishedSuppressed then
                        if kind == "Color" then
                            invoke(originalCallback, args[1], args[2])
                        else
                            invoke(originalCallback, table.unpack(args, 1, args.n))
                        end
                    end

                    if kind == "Keybind" then
                        for _, callback in ipairs(control._clickCallbacks) do
                            invoke(callback, table.unpack(args, 1, args.n))
                        end
                    end
                end)
            end

            if kind == "Keybind" then
                local originalChanged = options.Changed
                options.Changed = function(key, ...)
                    local args = table.pack(...)
                    safe(function()
                        control.Value = key
                        for _, callback in ipairs(control._changedCallbacks) do
                            invoke(callback, key, table.unpack(args, 1, args.n))
                        end
                        invoke(originalChanged, key, table.unpack(args, 1, args.n))
                    end)
                end
            end

            function control:OnChanged(callback)
                if type(callback) ~= "function" then return self end
                table.insert(self._changedCallbacks, callback)
                return self
            end

            function control:SetValue(value, ...)
                if kind == "Dropdown" then
                    if options.Multi then
                        value = multiValueToArray(value, options.Options or options.Values or {})
                    elseif type(value) == "number" then
                        value = (options.Options or options.Values or {})[value]
                    end
                elseif kind == "Color" and type(value) == "table" and value.Color then
                    value = value.Color
                elseif kind == "Keybind" and type(value) == "table" then
                    local key, mode = value[1], value[2]
                    local result = self:Set(key)
                    if mode == "Toggle" or mode == "Hold" or mode == "Always" then
                        self.Mode = mode
                    end
                    return result
                end
                if self.Set then return self:Set(value, ...) end
            end

            if kind == "Keybind" then
                function control:OnClick(callback)
                    if type(callback) ~= "function" then return self end
                    table.insert(self._clickCallbacks, callback)
                    return self
                end
                function control:GetState() return self:IsActive() end
            end

            if kind == "Color" then
                function control:SetValueRGB(color)
                    if typeof(color) == "Color3" then return self:Set(color) end
                end
            end

            if kind == "Dropdown" and type(control.SetOptions) == "function" then
                local originalSetOptions = control.SetOptions
                function control:SetOptions(values, ...)
                    options.Options = values or {}
                    options.Values = options.Options
                    return originalSetOptions(self, options.Options, ...)
                end
                control.SetValues = control.SetOptions
            end

            local section = control._section
            if section then
                function control:AddColorPicker(childIndex, childOptions)
                    local color = section:_addIndexed("Colorpicker", childIndex, childOptions, "Color")
                    self.ColorPickers = self.ColorPickers or {}
                    table.insert(self.ColorPickers, color)

                    if self.Attachments then
                        color.Instance.Parent = self.Attachments
                        color.Instance.BackgroundTransparency = 1
                        color.Instance.Size = UDim2.fromOffset(22, 22)
                        color.Instance.LayoutOrder = 1
                        for _, child in ipairs(color.Instance:GetDescendants()) do
                            if child:IsA("TextLabel") then child.Visible = false end
                        end
                        if color.Swatch then
                            color.Swatch.AnchorPoint = Vector2.new(0.5, 0.5)
                            color.Swatch.Position = UDim2.fromScale(0.5, 0.5)
                            color.Swatch.Size = UDim2.fromOffset(18, 18)
                        end
                        if section.Resize then safe(function() section:Resize() end) end
                    else
                        color.Instance.Parent = self.Instance
                        color.Instance.Size = UDim2.fromOffset(22, 22)
                        for _, child in ipairs(color.Instance:GetChildren()) do
                            if child:IsA("TextLabel") then child.Visible = false end
                        end
                    end
                    return self
                end
                function control:AddKeyPicker(childIndex, childOptions)
                    local keybind = section:_addIndexed("Keybind", childIndex, childOptions, "Keybind", self)
                    if self.Kind == "Toggle" and self.Attachments then
                        self.KeyPickers = self.KeyPickers or {}
                        table.insert(self.KeyPickers, keybind)
                        keybind.Instance.Parent = self.Attachments
                        keybind.Instance.BackgroundTransparency = 1
                        keybind.Instance.LayoutOrder = 2 + #self.KeyPickers
                        if keybind.Button then
                            keybind.Button.BackgroundTransparency = 1
                            keybind.Button.TextXAlignment = Enum.TextXAlignment.Center
                            keybind.Button.TextSize = 12
                        end
                        keybind:SetCompact(22)
                        for _, child in ipairs(keybind.Instance:GetDescendants()) do
                            if child:IsA("TextLabel") and child ~= (keybind.Button and keybind.Button:FindFirstChildWhichIsA("TextLabel")) then
                                child.Visible = false
                            end
                        end
                        if childOptions and childOptions.SyncToggleState then
                            self.KeyPicker = keybind
                        end
                        section.ui.keybindDirty = true
                        if section.Resize then safe(function() section:Resize() end) end
                    elseif childOptions and childOptions.SyncToggleState and self.Kind == "Toggle" then
                        keybind.Instance.Parent = self.Instance
                        keybind.Instance.AnchorPoint = Vector2.new(1, 0.5)
                        keybind.Instance.Position = UDim2.fromScale(1, 0.5)
                        keybind:SetCompact(24)
                        self.KeyPicker = keybind
                        section.ui.keybindDirty = true
                    end
                    return self
                end
                function control:AddSettings(childIndex, childOptions)
                    local gear = create("TextButton", {
                        Text = "", BackgroundTransparency = 1,
                        Size = UDim2.fromOffset(22, 22),
                    }, nil)

                    if self.Attachments then
                        local wrapper = create("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.fromOffset(22, 22),
                            ZIndex = 6,
                        }, self.Attachments)
                        wrapper.LayoutOrder = 100
                        gear.Parent = wrapper
                        gear.AnchorPoint = Vector2.new(0.5, 0.5)
                        gear.Position = UDim2.fromScale(0.5, 0.5)
                        gear.Size = UDim2.fromScale(1, 1)
                        gear.ZIndex = 7
                        gear.Active = true
                        self.GearWrapper = wrapper
                    else
                        gear.Parent = self.Instance
                        gear.AnchorPoint = Vector2.new(1, 0.5)
                        gear.Position = UDim2.new(1, -22, 0.5, 0)
                        gear.Active = true
                        gear.ZIndex = 7
                    end

                    local icon, tint = section.ui:_icon(gear, "settings", 17)
                    icon.Position = UDim2.fromScale(0.5, 0.5)
                    section.ui:_hoverGlow(gear)
                    local settingsWidth = 210
                    local popup = section.ui:_makePopup(settingsWidth, 1)
                    local items = create("ScrollingFrame", {
                        BackgroundTransparency = 1, BorderSizePixel = 0,
                        Position = UDim2.fromOffset(8, 8),
                        Size = UDim2.new(1, -16, 1, -16),
                        CanvasSize = UDim2.new(),
                        AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        ScrollBarThickness = 0,
                        ScrollBarImageTransparency = 1,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                    }, popup)
                    layout(items, 4)
                    local settingsHeight = section.ui:_fitPopupToContent(popup, items, 4, 16, 38, settingsWidth)
                    local settingsSection = setmetatable({
                        ui = section.ui, tab = section.tab,
                        title = (childIndex or "Settings") .. " Settings",
                        path = section.path .. "/" .. self.Flag .. "/Settings",
                        items = items, column = section.column, popupOwner = popup,
                    }, Section)
                    settingsSection.reveal = function()
                        safe(function()
                            section.ui:Select(section.tab.page, section.tab)
                            section.ui:_openPopup(gear, popup, settingsWidth, settingsHeight(), section.popupOwner)
                        end)
                    end
                    childOptions = childOptions or {}
                    if childOptions.Build then
                        invoke(childOptions.Build, settingsSection)
                    else
                        settingsSection:Toggle({Text = "enable outline", Default = true, Callback = function(v) self.OutlineEnabled = v end})
                    end
                    section.ui:_ownedConnect(self.Instance, gear.MouseEnter, function()
                        section.ui:_tween(icon, {Rotation = 45}, .35); tint(section.ui.accent)
                    end)
                    section.ui:_ownedConnect(self.Instance, gear.MouseLeave, function()
                        section.ui:_tween(icon, {Rotation = 0}, .35); tint(section.ui.colors.muted)
                    end)
                    section.ui:_ownedConnect(self.Instance, gear.Activated, function()
                        safe(function()
                            section.ui:_openPopup(gear, popup, settingsWidth, settingsHeight(), section.popupOwner)
                        end)
                    end)
                    self.GearButton = gear
                    return self
                end
                function control:AddDropdown(childIndex, childOptions)
                    return section:_addIndexed("Dropdown", childIndex, childOptions, "Dropdown")
                end
                function control:AddButton(childIndex, childOptions)
                    local subButton = section:AddButton(childIndex, childOptions)
                    if self.Kind == "Button" and self.Button and subButton.Button then
                        self._buttonChildren = self._buttonChildren or {self}
                        table.insert(self._buttonChildren, subButton)
                        local count = #self._buttonChildren
                        for position, item in ipairs(self._buttonChildren) do
                            item.Instance.Parent = self.Instance
                            item.Instance.Position = UDim2.new((position - 1) / count, 3 * (position - 1), 0, 0)
                            item.Instance.Size = UDim2.new(1 / count, -3 * (count - 1) / count, 1, 0)
                            item.Button.Position = UDim2.fromScale(0, 0)
                            item.Button.Size = UDim2.fromScale(1, 1)
                        end
                    end
                    return subButton
                end
            end

            if options.Visible == false then safe(function() control:SetVisible(false) end) end
            local disabledValues = {}
            local function setDisabled(disabled)
                disabled = disabled == true
                control.Disabled = disabled
                local root = control.Instance
                if not root or not root.Parent then return end
                local descendants = {root}
                for _, child in ipairs(root:GetDescendants()) do table.insert(descendants, child) end
                for _, child in ipairs(descendants) do
                    if child:IsA("GuiObject") then
                        if disabled then
                            if disabledValues[child] == nil then disabledValues[child] = child.Active end
                            child.Active = false
                            pcall(function() child.Interactable = false end)
                        else
                            if disabledValues[child] ~= nil then child.Active = disabledValues[child] end
                            pcall(function() child.Interactable = true end)
                        end
                    end
                    if child:IsA("TextBox") then
                        pcall(function() child.TextEditable = not disabled end)
                    end
                end

            end
            function control:SetDisabled(value) setDisabled(value) return self end
            if options.Disabled then setDisabled(true) end

            control.Instance.Destroying:Once(function()
                self.namedControls[index] = nil
                registry[index] = nil
            end)
        end)
        return control
    end

    function Section:_addIndexed(methodName, index, options, kind, parentControl)
        index, options = normalizeIndexedArgs(index, options, methodName)
        if methodName == "Dropdown" then
            options.Options = options.Options or options.Values or {}
            if options.SpecialType == "Player" then
                options.Options = {}
                for _, p in ipairs(Players:GetPlayers()) do
                    if not (options.ExcludeLocalPlayer and p == player) then
                        table.insert(options.Options, p.Name)
                    end
                end
            elseif options.SpecialType == "Team" then
                options.Options = {}
                for _, team in ipairs(Teams:GetTeams()) do
                    table.insert(options.Options, team.Name)
                end
            end
            if options.Multi then
                options.Default = multiValueToArray(options.Default, options.Options)
            elseif type(options.Default) == "number" then
                options.Default = options.Options[options.Default]
            end
        elseif methodName == "Colorpicker" then
            options.Text = options.Text or options.Title or index

        elseif methodName == "Input" then
            options.MaxLength = tonumber(options.MaxLength)
        elseif methodName == "Keybind" then
            options.ShowInList = options.ShowInList ~= false and options.NoUI ~= true
            options.Changed = options.Changed or options.ChangedCallback
            if parentControl and options.SyncToggleState and parentControl.Kind == "Toggle" then
                if parentControl.Caption and parentControl.Caption.Text ~= "" then
                    options.Name = parentControl.Caption.Text
                end
                local callback = options.Callback
                options.Callback = function(key, active)
                    safe(function() parentControl:Set(active == true) end)
                    invoke(callback, key, active)
                end
            end
        end

        if methodName == "Button" then
            options.Callback = options.Callback or options.Func
            if options.DoubleClick then
                local callback = options.Callback
                local lastClick = 0
                options.Callback = function(...)
                    local now = os.clock()
                    if now - lastClick <= (tonumber(options.DoubleClickDelay) or .35) then
                        lastClick = 0
                        invoke(callback, ...)
                    else
                        lastClick = now
                    end
                end
            end
        end

        local creator = self[methodName]
        if type(creator) ~= "function" then return nil end
        local ok, control = pcall(creator, self, options)
        if not ok then report_failure("control", control) end
        if not ok or not control then return nil end
        if methodName == "Keybind" and parentControl and options.SyncToggleState and parentControl.Kind == "Toggle" then
            control.LinkedToggle = parentControl
            self.ui.keybindDirty = true
        end
        safe(function() self.ui:_expose(index, control, kind, options) end)
        if methodName == "Dropdown" and options.SpecialType == "Player" then
            local function refreshPlayers()
                local values = {}
                for _, p in ipairs(Players:GetPlayers()) do
                    if not (options.ExcludeLocalPlayer and p == player) then
                        table.insert(values, p.Name)
                    end
                end
                safe(function() control:SetOptions(values) end)
                options.Options = values
            end
            self.ui:_ownedConnect(control.Instance, Players.PlayerAdded, refreshPlayers)
            self.ui:_ownedConnect(control.Instance, Players.PlayerRemoving, refreshPlayers)
        elseif methodName == "Dropdown" and options.SpecialType == "Team" then
            local function refreshTeams()
                local values = {}
                for _, team in ipairs(Teams:GetTeams()) do table.insert(values, team.Name) end
                safe(function() control:SetOptions(values) end)
                options.Options = values
            end
            self.ui:_ownedConnect(control.Instance, Teams.ChildAdded, refreshTeams)
            self.ui:_ownedConnect(control.Instance, Teams.ChildRemoved, refreshTeams)
        end
        return control
    end

    function Section:AddToggle(index, options) return self:_addIndexed("Toggle", index, options, "Toggle") end

    function Section:AddSlider(index, options)
        options = options or (type(index) == "table" and index or {})
        if options.Step == nil and tonumber(options.Rounding) then
            options.Step = 10 ^ -math.max(0, tonumber(options.Rounding))
        end
        return self:_addIndexed("Slider", index, options, "Slider")
    end

    function Section:AddRangeSlider(index, options)
        options = options or (type(index) == "table" and index or {})
        if options.Step == nil and tonumber(options.Rounding) then
            options.Step = 10 ^ -math.max(0, tonumber(options.Rounding))
        end
        return self:_addIndexed("RangeSlider", index, options, "Range")
    end

    function Section:AddInput(index, options) return self:_addIndexed("Input", index, options, "Input") end
    function Section:AddDropdown(index, options) return self:_addIndexed("Dropdown", index, options, "Dropdown") end
    function Section:AddColorPicker(index, options) return self:_addIndexed("Colorpicker", index, options, "Color") end
    function Section:AddKeyPicker(index, options, parentControl) return self:_addIndexed("Keybind", index, options, "Keybind", parentControl) end
    function Section:AddButton(index, options) return self:_addIndexed("Button", index, options, "Button") end

    function Section:AddLabel(index, options, labelIndex)
        local text, opts, finalIndex
        if type(index) == "table" then
            opts = shallowCopy(index)
            finalIndex = opts.Index or opts.Idx or opts.Flag or opts.Text
        elseif type(options) == "table" then
            opts = shallowCopy(options)
            finalIndex = tostring(index)
            opts.Text = opts.Text or tostring(index)
        elseif type(options) == "boolean" then
            opts = {Text = tostring(index), DoesWrap = options}
            finalIndex = labelIndex
        else
            opts = {Text = tostring(index or "Label")}
            finalIndex = labelIndex
        end
        if opts.DoesWrap then opts.Wrap = true end
        local control = self:Label(opts)
        if control then
            if finalIndex then safe(function() self.ui:_expose(tostring(finalIndex), control, "Label", opts) end) end
            function control:SetText(value) return self:Set(value) end
        end
        return control
    end

    function Section:AddList(index, options)
        if type(index) == "table" and options == nil then
            return self:List(index)
        end
        return self:_addIndexed("List", index, options, "List")
    end

    function Section:AddDivider()
        local row = self:_row(1)
        return self.ui:_frame(row, {
            BorderSizePixel = 0, Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, 1),
        }, "outline")
    end

    function Section:AddDependencyBox()
        local tab = self.tab
        local column = self.column == tab.columns[2] and 2 or 1
        local dependency = tab:Section(self.title .. " Dependencies", column)
        dependency.ParentSection = self
        function dependency:SetupDependencies(dependencies)
            safe(function()
                dependencies = dependencies or {}
                local function readValue(control)
                    if not control then return nil end
                    if control.Get then return control:Get() end
                    return control.Value
                end
                local function matches(actual, expected)
                    if type(actual) == "table" then
                        if type(expected) == "table" then
                            for key, value in pairs(expected) do
                                if actual[key] ~= value then return false end
                            end
                            return true
                        end
                        return actual[expected] == true or table.find(actual, expected) ~= nil
                    end
                    return actual == expected
                end
                local function update()
                    safe(function()
                        local visible = true
                        for _, dependencyEntry in ipairs(dependencies) do
                            local control, expected = dependencyEntry[1], dependencyEntry[2]
                            if not matches(readValue(control), expected) then
                                visible = false
                                break
                            end
                        end
                        self.holder.Visible = visible
                        self:Resize()
                        if self.ParentSection then self.ParentSection:Resize() end
                    end)
                end
                for _, dependencyEntry in ipairs(dependencies) do
                    local control = dependencyEntry[1]
                    if control and type(control.OnChanged) == "function" then
                        control:OnChanged(update)
                    end
                end
                update()
            end)
            return self
        end
        return dependency
    end

    function Ui:_createTabbox(tab, column, title, options)
        options = options or {}
        local base = tab:Section(title or "Tabbox", column, options)
        local ui = tab.page.ui
        local bar = ui:_frame(base.items, {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 1,
        })
        layout(bar, 5, true)
        local content = ui:_frame(base.items, {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
        })
        layout(content, 0)
        local tabbox = {Base = base, Tabs = {}, Current = nil}
        function tabbox:AddSubtab(name)
            name = tostring(name or ("Tab " .. tostring(#self.Tabs + 1)))
            local pane = ui:_frame(content, {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Visible = false, LayoutOrder = #self.Tabs + 1,
            })
            layout(pane, 8)
            local proxy = setmetatable({
                ui = ui, tab = tab, title = name,
                path = base.path .. "/" .. name,
                holder = base.holder, items = pane,
                column = base.column, scroll = base.scroll,
            }, Section)
            function proxy:Resize() safe(function() base:Resize() end) end
            local button = ui:_button(bar, name)
            button.Size = UDim2.fromOffset(math.max(68, math.min(140, #name * 8 + 20)), 26)
            button.LayoutOrder = #self.Tabs + 1
            proxy.Button = button
            function proxy:Select()
                safe(function()
                    for _, entry in ipairs(tabbox.Tabs) do
                        entry.Instance.Visible = entry == self
                        entry.Button:SetAttribute("Selected", entry == self)
                    end
                    tabbox.Current = self
                    base:Resize()
                end)
            end
            ui:_ownedConnect(base.holder, button.Activated, function() safe(function() proxy:Select() end) end)
            proxy.Instance = pane
            table.insert(self.Tabs, proxy)
            if #self.Tabs == 1 then safe(function() proxy:Select() end) end
            return proxy
        end
        tabbox.AddTab = tabbox.AddSubtab
        function tabbox:GetSelected() return self.Current end
        return tabbox
    end

    function Ui:SetNotificationPosition(position)
        safe(function()
            local lowerPos = tostring(position or "bottom left"):lower()
            local ax = lowerPos:find("right", 1, true) and 1 or (lowerPos:find("middle", 1, true) and .5 or 0)
            local ay = lowerPos:find("top", 1, true) and 0 or 1
            self.notifications.AnchorPoint = Vector2.new(ax, ay)
            self.notifications.Position = UDim2.new(
                ax, ax == 0 and 10 or (ax == 1 and -10 or 0),
                ay, ay == 0 and 10 or -10
            )
            self.notifications:FindFirstChildOfClass("UIListLayout").VerticalAlignment =
                ay == 0 and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom
        end)
    end

    function Ui:Notify(title, message, duration, titleColor)
        if self.destroyed then return end
        safe(function()
            if message == nil then
                message = tostring(title or "")
                title = "Notification"
                duration = 4
            else
                title = tostring(title or "Notification")
                message = tostring(message or "")
                duration = tonumber(duration) or 4
            end
            duration = math.clamp(duration, 0.5, 12)
            local slots = {}
            for _, child in ipairs(self.notifications:GetChildren()) do
                if child.Name == "NotificationSlot" then
                    slots[#slots + 1] = child
                end
            end
            while #slots >= 6 do
                local oldest = table.remove(slots, 1)
                if oldest and oldest.Parent then oldest:Destroy() end
            end
            local slot = self:_frame(self.notifications, {
                Name = "NotificationSlot", BackgroundTransparency = 1,
                Size = UDim2.fromOffset(hudWidth, 0), ClipsDescendants = false,
            })
            local card = create("CanvasGroup", {
                Name = "NotificationCard", BackgroundColor3 = self.colors.panel,
                BorderSizePixel = 0, Size = UDim2.fromOffset(hudWidth, 50),
                Position = UDim2.fromOffset(-270, 0), GroupTransparency = 1,
                ClipsDescendants = true,
            }, slot)
            round(card, 4)
            local t = self:_text(card, menuName(title or "notification"), 12)
            if typeof(titleColor) == "Color3" then t.TextColor3 = titleColor end
            t.Position = UDim2.fromOffset(10, 8)
            t.Size = UDim2.new(1, -20, 0, 16)
            local body = self:_text(card, message or "", 11, "text")
            body.Position = UDim2.fromOffset(10, 24)
            body.Size = UDim2.new(1, -20, 0, 20)
            body.TextTruncate = Enum.TextTruncate.AtEnd
            self:_tween(slot, {Size = UDim2.fromOffset(hudWidth, 50)}, .45, Enum.EasingStyle.Quint)
            self:_tween(card, {
                Position = UDim2.fromOffset(0, 0), GroupTransparency = 0,
            }, .45, Enum.EasingStyle.Quint)
            self:_schedule(duration or 4, function()
                if self.destroyed or not slot.Parent then return end
                local destination = -(card.AbsolutePosition.X / self.scale) - card.AbsoluteSize.X / self.scale - 24
                self:_tween(card, {Position = UDim2.fromOffset(destination, 0)}, .45, Enum.EasingStyle.Quint)
                self:_schedule(.46, function()
                    if self.destroyed or not slot.Parent then return end
                    self:_tween(slot, {Size = UDim2.fromOffset(hudWidth, 0)}, .25)
                    self:_schedule(.26, function()
                        if slot.Parent then pcall(function() slot:Destroy() end) end
                    end)
                end)
            end)
        end)
    end

    function Ui:PlayerTable(tab, options)
        options = options or {}
        local ui = self
        for _, col in ipairs(tab.columns) do col.Visible = false end

        local panel = ui:_frame(tab.body, {
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(12, 12),
            Size = UDim2.new(1, -24, 1, -24),
        }, "panel")
        round(panel, 6)
        local area = ui:_frame(panel, {
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(12, 12),
            Size = UDim2.new(1, -24, 1, -104),
        }, "background")
        round(area, 4)
        local xPositions = {.02, .34, .67}
        for i, name in ipairs({"Username", "Tags", "Status"}) do
            local t = ui:_text(area, menuName(name), 12, "muted")
            t.Position = UDim2.new(xPositions[i], 0, 0, 5)
            t.Size = UDim2.new(.3, 0, 0, 24)
        end
        local finder = ui:_input(area, "Search players...", "", "raised")
        finder.AnchorPoint = Vector2.new(1, 0)
        finder.Position = UDim2.new(1, -6, 0, 4)
        finder.Size = UDim2.fromOffset(26, 26)
        finder.TextTransparency = 1
        local fi = ui:_icon(finder, "search", 14)
        ui:_connect(finder.Focused, function()
            safe(function()
                fi.Visible = false
                finder.TextTransparency = 0
                ui:_tween(finder, {Size = UDim2.fromOffset(170, 26)}, .3)
            end)
        end)
        ui:_connect(finder.FocusLost, function()
            safe(function()
                if finder.Text == "" then
                    fi.Visible = true
                    finder.TextTransparency = 1
                    ui:_tween(finder, {Size = UDim2.fromOffset(26, 26)}, .3)
                end
            end)
        end)
        local rows = create("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(10, 34),
            Size = UDim2.new(1, -20, 1, -40),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(),
            ScrollBarThickness = 0, ScrollBarImageTransparency = 1,
        }, area)
        ui:_bind(rows, "ScrollBarImageColor3", "accent")
        layout(rows, 5)
        local footer = ui:_frame(panel, {
            BorderSizePixel = 0,
            Position = UDim2.new(0, 12, 1, -82),
            Size = UDim2.new(1, -24, 0, 70),
        }, "raised")
        round(footer, 4)
        local statusActions = ui:_frame(footer, {
            BackgroundTransparency = 1,
            Position = UDim2.new(0.52, 0, 0, 0),
            Size = UDim2.new(0.48, -10, 1, 0),
        })
        local actionLayout = layout(statusActions, 6, true)
        actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        actionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        local portrait = create("ImageLabel", {
            BackgroundTransparency = 1,
            Image = "",
            AnchorPoint = Vector2.new(0, .5),
            Position = UDim2.new(0, 4, .5, 0),
            Size = UDim2.fromOffset(60, 60),
        }, footer)
        round(portrait, 4)
        local nameLabel = ui:_text(footer, "select a player", 11, "muted")
        nameLabel.Position = UDim2.fromOffset(75, 0)
        nameLabel.Size = UDim2.new(.52, -82, 0, 20)
        nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
        local details = ui:_text(footer, "", 11, "muted")
        details.Position = UDim2.fromOffset(75, 21)
        details.Size = UDim2.new(.52, -82, 0, 40)
        details.TextYAlignment = Enum.TextYAlignment.Top

        local selected, status = nil, {}
        local ownerNames = {}
        if type(options.OwnerNames) == "table" then
            for key, value in pairs(options.OwnerNames) do
                local name = type(key) == "number" and value or (value and key or nil)
                if type(name) == "string" then ownerNames[name:lower()] = true end
            end
        end
        local function staffTag(p)
            if p:GetAttribute("Admin") == true then
                return ownerNames[p.Name:lower()] and "[Owner]" or "[Staff]"
            end
            if p:GetAttribute("ModPanel") == true then return "[Mod]" end
            return "[Player]"
        end
        local function playerRank(p)
            if p == player then return 0 end
            if p:GetAttribute("Admin") == true or p:GetAttribute("ModPanel") == true then return 1 end
            return 2
        end
        local api = {}
        local buttons = {}
        function api:GetSelected() return selected end
        function api:GetStatus(p)
            if not p then return "Neutral" end
            return p == player and "LocalPlayer" or status[p.UserId] or "Neutral"
        end
        function api:SetStatus(value)
            if not selected or selected == player then return end
            if not table.find({"Neutral", "Enemy", "Friendly"}, value) then return end
            status[selected.UserId] = value
            api:Refresh()
            invoke(options.StatusChanged, selected, value)
        end
        function api:Refresh()
            safe(function()
                for _, x in ipairs(rows:GetChildren()) do
                    if x:IsA("TextButton") then pcall(function() x:Destroy() end) end
                end
                local query = finder.Text:lower()
                local displayPlayers = Players:GetPlayers()
                table.sort(displayPlayers, function(a, b)
                    local ar, br = playerRank(a), playerRank(b)
                    if ar ~= br then return ar < br end
                    return a.Name:lower() < b.Name:lower()
                end)
                for index, p in ipairs(displayPlayers) do
                    if query == "" or (p.Name .. " " .. p.DisplayName):lower():find(query, 1, true) then
                        local item = p
                        local b = create("TextButton", {
                            Text = "",
                            BackgroundColor3 = ui.accent,
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            AutoButtonColor = false,
                            Size = UDim2.new(1, -2, 0, 30),
                            LayoutOrder = index,
                        }, rows)
                        round(b, 4)
                        ui:_gradient(b)
                        ui:_hoverGlow(b)
                        if item == selected then ui:_tween(b, {BackgroundTransparency = 0.9}, .3) end
                        for i, value in ipairs({
                            item.DisplayName ~= item.Name
                                and (item.DisplayName .. " (" .. item.Name .. ")")
                                or item.Name,
                            staffTag(item),
                            api:GetStatus(item),
                        }) do
                            local t = ui:_text(b, value, 12, "muted")
                            t.Position = UDim2.new(xPositions[i], 0, 0, 0)
                            t.Size = UDim2.new(.32, -5, 1, 0)
                            t.TextTruncate = Enum.TextTruncate.AtEnd
                            t:SetAttribute("CellRole",
                                item == selected and "selected"
                                or (i == 3 and item == player and "local" or "muted"))
                            if item == selected then
                                t.TextColor3 = ui.colors.text
                            elseif i == 3 and item == player then
                                t.TextColor3 = Color3.fromRGB(45, 240, 188)
                            end
                        end
                        b.Activated:Connect(function() safe(function() api:Select(item) end) end)
                    end
                end
                if selected and selected.Parent then
                    nameLabel.Text = selected.DisplayName .. " (" .. selected.Name .. ")"
                    details.Text = tostring(selected.UserId) .. "\n" .. selected.AccountAge .. " days old"
                else
                    selected = nil
                    nameLabel.Text = "select a player"
                    details.Text = ""
                    portrait.Image = ""
                end
                for value, b in pairs(buttons) do
                    local active = selected and api:GetStatus(selected) == value
                    b:SetAttribute("Selected", active == true)
                    ui:_tween(b, {TextColor3 = active and ui.colors.ink or ui.colors.muted}, .3)
                end
            end)
        end
        function api:Select(p)
            if selected == p then return end
            selected = p
            portrait.Image = headshot(p and p.UserId)
            api:Refresh()
            invoke(options.Callback, p, p and api:GetStatus(p))
        end
        for i, value in ipairs({"Neutral", "Enemy", "Friendly"}) do
            local statusValue = value
            local b = ui:_button(statusActions, value)
            b.Size = UDim2.new(1 / 3, -4, 0, 28)
            b.LayoutOrder = i
            b.TextTruncate = Enum.TextTruncate.AtEnd
            ui:_gradient(b)
            buttons[value] = b
            ui:_connect(b.Activated, function() safe(function() api:SetStatus(statusValue) end) end)
        end
        local refreshQueued = false
        local function requestRefresh()
            if refreshQueued then return end
            refreshQueued = true
            ui:_schedule(nil, function()
                refreshQueued = false
                if not ui.destroyed and panel.Parent then api:Refresh() end
            end)
        end
        local playerConnections = {}
        ui:_connect(finder:GetPropertyChangedSignal("Text"), requestRefresh)
        local function watch(p)
            if playerConnections[p] then return end
            playerConnections[p] = {
                ui:_connect(p:GetPropertyChangedSignal("Team"), requestRefresh),
                ui:_connect(p:GetPropertyChangedSignal("DisplayName"), requestRefresh),
                ui:_connect(p:GetAttributeChangedSignal("Admin"), requestRefresh),
                ui:_connect(p:GetAttributeChangedSignal("ModPanel"), requestRefresh),
            }
        end
        for _, p in ipairs(Players:GetPlayers()) do watch(p) end
        ui:_connect(Players.PlayerAdded, function(p) watch(p) requestRefresh() end)
        ui:_connect(Players.PlayerRemoving, function(p)
            local connections = playerConnections[p]
            if connections then
                for _, connection in pairs(connections) do
                    connection:Disconnect()
                    local index = table.find(ui.connections, connection)
                    if index then table.remove(ui.connections, index) end
                end
                playerConnections[p] = nil
            end
            status[p.UserId] = nil
            if selected == p then
                selected = nil
                portrait.Image = ""
            end
            requestRefresh()
        end)
        table.insert(ui.repaint, function()
            safe(function()
                for _, row in ipairs(rows:GetChildren()) do
                    if row:IsA("TextButton") then
                        row.BackgroundColor3 = ui.accent
                        for _, cell in ipairs(row:GetChildren()) do
                            if cell:IsA("TextLabel") then
                                local role = cell:GetAttribute("CellRole")
                                cell.TextColor3 = role == "selected" and ui.colors.text
                                    or (role == "local" and Color3.fromRGB(45, 240, 188) or ui.colors.muted)
                            end
                        end
                    end
                end
            end)
        end)
        safe(function() api:Refresh() end)
        return api
    end

    function Ui:_folder()
        if type(makefolder) == "function" then
            local path = ""
            for segment in self.configFolder:gsub("\\", "/"):gmatch("[^/]+") do
                path = path == "" and segment or path .. "/" .. segment
                if type(isfolder) == "function" then
                    if not isfolder(path) then makefolder(path) end
                else
                    pcall(makefolder, path)
                end
            end
        end
        if not self._legacyIndexRemoved and type(delfile) == "function" then
            self._legacyIndexRemoved = true
            local indexPath = self.configFolder .. "/.config-index.json"
            if type(isfile) ~= "function" or isfile(indexPath) then
                pcall(delfile, indexPath)
            end
        end
    end

    function Ui:_configStorage()
        if type(readfile) ~= "function" or type(writefile) ~= "function" then
            return false, "config persistence requires readfile and writefile support"
        end
        local ok, failure = pcall(function() self:_folder() end)
        if not ok then return false, "config folder unavailable: " .. tostring(failure) end
        return true
    end

    function Ui:_refreshConfigLists()
        local names = self:ListConfigs()
        for _, widget in pairs(self.widgets) do
            if widget.ConfigList and type(widget.SetOptions) == "function" then
                widget:SetOptions(names)
            end
        end
        return names
    end

    local function validWidgetValue(widget, value)
        local kind = widget.Kind
        if kind == "Toggle" then return type(value) == "boolean" end
        if kind == "Slider" then return finite(value) end
        if kind == "Range" then
            return type(value) == "table" and finite(value[1]) and finite(value[2])
        end
        if kind == "Input" then return type(value) == "string" end
        if kind == "Keybind" then
            local key = type(value) == "table" and (value.key or value[1]) or value
            local mode = type(value) == "table" and (value.mode or value[2]) or widget.Mode
            return type(key) == "string" and (key == "None" or keyOf(key) ~= nil)
                and (mode == "Always" or mode == "Toggle" or mode == "Hold")
        end
        if kind == "Color" then
            if type(value) ~= "table" then return false end
            local r, g, b = value.r or value[1], value.g or value[2], value.b or value[3]
            return finite(r) and finite(g) and finite(b)
                and r >= 0 and r <= 255 and g >= 0 and g <= 255 and b >= 0 and b <= 255
        end
        if kind == "Dropdown" then
            return value == nil or type(value) == "string" or type(value) == "number" or type(value) == "table"
        end
        if kind == "List" then return value == nil or type(value) == "string" or type(value) == "number" end
        return true
    end

    function Ui:SaveConfig(name)
        name = cleanName(name)
        return configOperation(function()
            local available, reason = self:_configStorage()
            if not available then return false, reason end
            local data = {version = 3, flags = {}, theme = {}, unset = {}}
            for role, color in pairs(self.colors) do
                data.theme[role] = {color.R, color.G, color.B}
            end
            for flag, widget in pairs(self.widgets) do
                if widget.Save then
                    local getter = widget.GetConfig or widget.Get
                    if type(getter) ~= "function" then return false, "Missing getter: " .. flag end
                    local ok, value = pcall(getter, widget)
                    if not ok then return false, flag .. ": " .. tostring(value) end
                    if value == nil then data.unset[flag] = true
                    else data.flags[flag] = value end
                end
            end
            local encoded = HttpService:JSONEncode(data)
            local snapshot = HttpService:JSONDecode(encoded)
            local path = self.configFolder .. "/" .. name .. ".json"
            writefile(path, encoded)
            local read_ok, stored = pcall(readfile, path)
            if not read_ok or stored ~= encoded then
                return false, "config verification failed: " .. tostring(read_ok and "saved data differs" or stored)
            end
            self.memoryConfigs[name] = nil
            self.deletedConfigs[name] = nil
            self.configs[name] = snapshot
            self:_refreshConfigLists()
            return true
        end)
    end

    function Ui:LoadConfig(name)
        name = cleanName(name)
        return configOperation(function()
            if self._loadingConfig then return false, "Config load already in progress" end
            local data = self.configs[name]
            local fromDisk = false
            if type(readfile) == "function" and not self.memoryConfigs[name] then
                local ok, text = pcall(readfile, self.configFolder .. "/" .. name .. ".json")
                if ok then
                    if type(text) ~= "string" or not text:find("%S") then return false, "Config not found" end
                    local decoded, value = pcall(HttpService.JSONDecode, HttpService, text)
                    if not decoded then return false, "Invalid config json" end
                    data = value
                    fromDisk = true
                elseif not self.memoryConfigs[name] then
                    return false, "Config not found: " .. tostring(text)
                end
            end
            if type(data) ~= "table" or type(data.flags) ~= "table" then return false, "Config not found" end
            local theme = {}
            local savedTheme = data.theme
            if savedTheme ~= nil and type(savedTheme) ~= "table" then return false, "Invalid config theme" end
            if savedTheme == nil and data.accent ~= nil then savedTheme = {accent = data.accent} end
            for role, color in pairs(savedTheme or {}) do
                if self.colors[role] then
                    if type(color) ~= "table" or not finite(color[1]) or not finite(color[2])
                        or not finite(color[3]) or color[1] < 0 or color[1] > 1
                        or color[2] < 0 or color[2] > 1 or color[3] < 0 or color[3] > 1 then
                        return false, "Invalid theme color: " .. tostring(role)
                    end
                    theme[role] = Color3.new(color[1], color[2], color[3])
                end
            end
            if data.unset ~= nil and type(data.unset) ~= "table" then return false, "Invalid unset values" end
            local records = {}
            for flag, widget in pairs(self.widgets) do
                if widget.Save then
                    local value = data.flags[flag]
                    local present = value ~= nil or (data.unset and data.unset[flag] == true)
                    if not present and widget.LegacyFlag and widget.LegacyFlag ~= flag then
                        value = data.flags[widget.LegacyFlag]
                        present = value ~= nil or (data.unset and data.unset[widget.LegacyFlag] == true)
                    end
                    local themeColor = widget.ThemeRole and theme[widget.ThemeRole]
                    if themeColor then
                        if not present then value = widget:Get() end
                        if type(value) ~= "table" then return false, "Invalid value: " .. flag end
                        local colorData = table.clone(value)
                        colorData.r, colorData.g, colorData.b = themeColor.R * 255, themeColor.G * 255, themeColor.B * 255
                        colorData.rainbow = nil
                        colorData.fading = nil
                        colorData.mode = "Static"
                        value, present = colorData, true
                    end
                    if present then
                        if not validWidgetValue(widget, value) then return false, "Invalid value: " .. flag end
                        local setter = widget.SetConfig or widget.Set
                        if type(setter) ~= "function" then return false, "Missing setter: " .. flag end
                        table.insert(records, {
                            flag = flag, widget = widget, setter = setter, value = value,
                            reportsFailure = type(widget.SetConfig) == "function",
                            priority = widget.Kind == "Keybind" and 1 or (widget.Kind == "Toggle" and 3 or 2),
                        })
                    end
                end
            end
            table.sort(records, function(a, b)
                if a.priority ~= b.priority then return a.priority < b.priority end
                return a.flag < b.flag
            end)
            local previousInstant, previousBatch = self._instantUpdate, self._themeBatch
            self._loadingConfig, self._instantUpdate, self._themeBatch = true, true, true
            local applied, failure = pcall(function()
                local errors = {}
                for _, record in ipairs(records) do
                    local ok, result, err = pcall(record.setter, record.widget, record.value)
                    if not ok or (record.reportsFailure and result == false) then
                        table.insert(errors, record.flag .. ": " .. tostring(ok and err or result))
                    end
                end
                for role, color in pairs(theme) do self:SetThemeColor(role, color, true) end
                for _, repaint in ipairs(self.repaint) do repaint() end
                self.keybindDirty = true
                if #errors > 0 then error(table.concat(errors, "\n"), 0) end
            end)
            self._loadingConfig = nil
            self._instantUpdate, self._themeBatch = previousInstant, previousBatch
            if not applied then return false, tostring(failure) end
            self.configs[name] = data
            if fromDisk then self.memoryConfigs[name] = nil end
            return true
        end)
    end

    function Ui:ListConfigs()
        local function isVisibleName(name)
            local key = name:lower():gsub("%.json$", ""):gsub("[%s_%-]", "")
            return key ~= "auto" and key ~= "autodetect" and key ~= "autodetected"
                and key ~= "autoload" and key ~= "autoldetect"
                and key ~= ".configindex" and name:sub(1, 1) ~= "."
        end
        local found = {}
        for name in pairs(self.configs) do
            if isVisibleName(name) and not self.deletedConfigs[name] then
                local exists = true
                if not self.memoryConfigs[name] and type(isfile) == "function" then
                    local ok, value = pcall(isfile, self.configFolder .. "/" .. name .. ".json")
                    if ok then exists = value == true end
                end
                if exists then found[name] = true end
            end
        end
        if type(listfiles) == "function" then
            local ok, files = pcall(function()
                self:_folder()
                return listfiles(self.configFolder)
            end)
            if ok and type(files) == "table" then
                for _, path in ipairs(files) do
                    if type(path) == "string" then
                        local name = path:gsub("\\", "/"):match("([^/]+)%.[jJ][sS][oO][nN]$")
                        if name and isVisibleName(name) then
                            local visible = true
                            if type(readfile) == "function" and not self.memoryConfigs[name] then
                                local read, content = pcall(readfile, self.configFolder .. "/" .. name .. ".json")
                                visible = read and type(content) == "string" and content:find("%S") ~= nil
                            end
                            if visible then
                                self.deletedConfigs[name] = nil
                                found[name] = true
                            else
                                found[name] = nil
                            end
                        end
                    end
                end
            end
        end
        local names = {}
        for name in pairs(found) do table.insert(names, name) end
        table.sort(names)
        return names
    end

    function Ui:DeleteConfig(name)
        name = cleanName(name)
        return configOperation(function()
            local path = self.configFolder .. "/" .. name .. ".json"
            local removed, deleteError = false, nil
            if type(isfile) == "function" then
                local ok, exists = pcall(isfile, path)
                if ok and not exists then removed = true end
            end
            if not removed and type(delfile) == "function" then
                local ok, err = pcall(delfile, path)
                removed, deleteError = ok, err
                if ok and type(isfile) == "function" then
                    local checked, exists = pcall(isfile, path)
                    if checked and exists then removed = false; deleteError = "File still exists" end
                elseif ok and type(readfile) == "function" then
                    local read, content = pcall(readfile, path)
                    if read and content ~= "" then removed = false; deleteError = "File still exists" end
                end
            end
            if not removed and type(writefile) == "function" then
                local ok, err = pcall(writefile, path, "")
                removed, deleteError = ok, err
                if ok and type(readfile) == "function" then
                    local read, content = pcall(readfile, path)
                    if not read or content ~= "" then removed = false; deleteError = "Unable to clear config" end
                end
            end
            if not removed and (self.memoryConfigs[name]
                or (type(readfile) ~= "function" and type(listfiles) ~= "function" and type(writefile) ~= "function")) then
                removed = true
            end
            if not removed then return false, tostring(deleteError or "No config deletion API available") end
            self.configs[name], self.memoryConfigs[name] = nil, nil
            self.deletedConfigs[name] = true
            local autoOk, autoError = true, nil
            local autoName = self.autoLoad
            if type(readfile) == "function" and not self.memoryAutoLoad then
                local read, text = pcall(readfile, self.configFolder .. "/auto.json")
                if read then
                    local decoded, data = pcall(HttpService.JSONDecode, HttpService, text)
                    if decoded and type(data) == "table" then autoName = data.name end
                end
            end
            if type(autoName) == "string" and cleanName(autoName) == name then
                autoOk, autoError = self:SetAutoLoad(nil)
            end
            self:_refreshConfigLists()
            if not autoOk then return false, "config deleted; unable to clear auto load: " .. tostring(autoError) end
            return true
        end)
    end

    function Ui:SetAutoLoad(name)
        local value = name and cleanName(name) or nil
        return configOperation(function()
            local available, reason = self:_configStorage()
            if not available then return false, reason end
            writefile(self.configFolder .. "/auto.json", HttpService:JSONEncode({name = value}))
            self.autoLoad = value
            self.memoryAutoLoad = false
            return true
        end)
    end

    function Ui:LoadAuto()
        return configOperation(function()
            local name = self.autoLoad
            if type(readfile) == "function" and not self.memoryAutoLoad then
                local ok, text = pcall(readfile, self.configFolder .. "/auto.json")
                if ok then
                    local decoded, data = pcall(HttpService.JSONDecode, HttpService, text)
                    if not decoded or type(data) ~= "table" then return false, "Invalid auto load config" end
                    name = data.name
                end
            end
            if type(name) ~= "string" or name == "" then return false, "Auto load disabled" end
            self.autoLoad = cleanName(name)
            return self:LoadConfig(self.autoLoad)
        end)
    end

    function Ui:_schedule(delay, callback)
        if self.destroyed or self.destroying then return nil end
        local thread
        local function run()
            self.pendingTasks[thread] = nil
            if not self.destroyed and not self.destroying then callback() end
        end
        thread = delay and task.delay(delay, run) or task.defer(run)
        self.pendingTasks[thread] = true
        return thread
    end

    function Ui:OnUnload(callback)
        if type(callback) == "function" then table.insert(self.unloadCallbacks, callback) end
        return self
    end

    function Ui:Destroy()
        if self.destroyed or self.destroying then return end
        self.destroying = true
        for thread in pairs(self.pendingTasks) do
            self.pendingTasks[thread] = nil
            if type(task.cancel) == "function" then pcall(task.cancel, thread) end
        end
        for _, control in ipairs(self.keybinds) do safe(function() control:Reset() end) end
        for _, widget in pairs(self.widgets) do
            if widget.Kind == "Toggle" then
                local ok, v = pcall(widget.Get, widget)
                if ok and v then safe(function() widget:Set(false) end) end
            end
        end
        safe(function()
            for _, callback in ipairs(self.unloadCallbacks or {}) do invoke(callback) end
            table.clear(self.unloadCallbacks or {})
        end)
        self.visible = false
        self:_syncMenuCursor()
        if self.cursorBindingName then RunService:UnbindFromRenderStep(self.cursorBindingName) end
        self.destroyed = true
        self.Unloaded = true
        for _, c in ipairs(self.connections) do pcall(function() c:Disconnect() end) end
        for _, properties in pairs(self.tweens) do
            for _, t in pairs(properties) do pcall(function() t:Cancel() end) end
        end
        table.clear(self.connections)
        table.clear(self.repaint)
        table.clear(self.tweens)
        table.clear(self.tweenGoals)
        pcall(function() self.gui:Destroy() end)
        table.clear(self.bindings)
        table.clear(self.keybinds)
        table.clear(self.keybindRows)
        if error_ui == self then error_ui = nil end
        self._errorHandler = nil
    end

    Ui.Section = Section
    Ui.Version = "2.0"
    Ui.Description = "UI library"
    return Ui
end)()

return Ui
