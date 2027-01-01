--[[
    Park Voice

    P ........ abre / fecha
    X ........ esconde o painel (P reabre)
    Menu ..... (as 3 barras) recolhe / expande a coluna de abas
    Arraste o painel pela barra do título.
    Executar de novo substitui a instância anterior (não duplica o painel nem a tecla).

    Visual copiado do HUD do Park Voice: fonte FredokaOne, header branco com título verde,
    X vermelho, cards verdes, botão escuro estilo "VIP", fundo branco com linhas
    topográficas e placa verde/amarela igual às placas do mapa (Ilha da Música).
]]

local __PV_STAGE = "inicio"
local __PV_ok, __PV_res = xpcall(function()

-- Este script só funciona no Park Voice (PlaceId 103727985432337). Em outro jogo não carrega nada.
local GAME_PLACE_ID = "103727985432337"
if tostring(game.PlaceId) ~= GAME_PLACE_ID then
	local msg = "[ParkVoice] Este script só funciona no jogo Park Voice. Nada foi carregado."
	;(warn or print)(msg)
	pcall(function()
		local g = Instance.new("ScreenGui")
		g.Name = "ParkVoiceADM_JogoErrado"
		g.ResetOnSpawn = false
		g.DisplayOrder = 1000
		local t = Instance.new("TextLabel")
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.new(0.5, 0, 0, 24)
		t.Size = UDim2.fromOffset(420, 52)
		t.BackgroundColor3 = Color3.fromRGB(214, 62, 62)
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextWrapped = true
		t.Font = Enum.Font.FredokaOne
		t.TextSize = 18
		t.Text = "Este script só funciona no jogo Park Voice."
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = t
		t.Parent = g
		local ok, c = pcall(function() return gethui() end)
		g.Parent = (ok and typeof(c) == "Instance") and c or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
		task.delay(6, function()
			pcall(function() g:Destroy() end)
		end)
	end)
	return nil
end

local CONFIG = {
	ToggleKey = Enum.KeyCode.P,
	Title = "Park Voice",
	Tabs = { "Início", "Jogador", "Jogadores", "Ilhas", "Auto", "Tags", "Configurações" },
	Width = 640,
	Height = 440,
	StartOpen = true,
	LogoImage = "", -- opcional: "rbxassetid://NÚMERO" de uma imagem sua para o lugar do título animado
}

local THEME = {
	Font = Enum.Font.FredokaOne,

	-- tema "prancheta" do menu novo do jogo: madeira laranja, pergaminho creme, contorno marrom, verde-limão
	White = Color3.fromRGB(255, 255, 255),
	Stroke = Color3.fromRGB(92, 52, 24), -- contorno marrom escuro
	Brown = Color3.fromRGB(92, 52, 24),
	Ink = Color3.fromRGB(82, 44, 16), -- texto marrom
	Paper = Color3.fromRGB(253, 241, 208), -- pergaminho
	Wood = Color3.fromRGB(236, 150, 48),
	WoodDark = Color3.fromRGB(204, 116, 32),
	Lime = Color3.fromRGB(139, 224, 26), -- aba ativa
	LimeDark = Color3.fromRGB(88, 160, 18),
	Leaf = Color3.fromRGB(98, 184, 52),
	EspGreen = Color3.fromRGB(32, 222, 108),

	Green = Color3.fromRGB(255, 246, 222), -- cartões (creme)
	GreenHover = Color3.fromRGB(255, 252, 238),
	GreenDark = Color3.fromRGB(208, 120, 36), -- botões de madeira
	Muted = Color3.fromRGB(134, 94, 56),
	TopoLine = Color3.fromRGB(240, 222, 178), -- linhas do fundo de pergaminho

	BurgerTop = Color3.fromRGB(255, 248, 226),
	BurgerBottom = Color3.fromRGB(238, 208, 150),

	RedTop = Color3.fromRGB(255, 118, 96),
	RedBottom = Color3.fromRGB(214, 56, 46),
	RedEdge = Color3.fromRGB(92, 52, 24),
	CloseHover = Color3.fromRGB(228, 228, 228),

	SignBoard = Color3.fromRGB(226, 140, 46), -- placa do nome da aba
	SignBorder = Color3.fromRGB(92, 52, 24),
	SignText = Color3.fromRGB(255, 246, 222),
	SignTextEdge = Color3.fromRGB(92, 52, 24),
}

local GUI_NAME = "ParkVoiceADM"
local ENV_KEY = "__ParkVoiceADM"

local HEADER_H = 64
local GAP = 8
local BODY_Y = HEADER_H + GAP
local PAD = 14
local SIDEBAR_W = 156
local PLAQUE_H = 46
local HEADER_RADIUS = 20
local BODY_RADIUS = 26

-- ===================== serviços =====================
__PV_STAGE = "servicos"

local function ref(object)
	if typeof(cloneref) == "function" then
		local ok, cloned = pcall(cloneref, object)
		if ok and cloned ~= nil then
			return cloned
		end
	end
	return object
end

local Players = ref(game:GetService("Players"))
local UserInputService = ref(game:GetService("UserInputService"))
local TweenService = ref(game:GetService("TweenService"))
local TextService = ref(game:GetService("TextService"))
local RunService = ref(game:GetService("RunService"))
local CoreGui = ref(game:GetService("CoreGui"))

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	LocalPlayer = Players.LocalPlayer
end

-- ============ remove a instância anterior (re-execução) ============
__PV_STAGE = "reexecucao"

local ENV = _G
if typeof(getgenv) == "function" then
	local ok, env = pcall(getgenv)
	if ok and type(env) == "table" then
		ENV = env
	end
end

local previous = ENV[ENV_KEY]
if type(previous) == "table" and type(previous.Destroy) == "function" then
	pcall(previous.Destroy)
end
ENV[ENV_KEY] = nil

-- ===== aba Usuários: só para o dono e amigos =====
local USERS_TAB_IDS = {
	[11256967716] = true, -- dono (Lua UI)
	[978201916] = true, -- amigo
}
local USERS_TAB_NAMES = {} -- DESCONHECIDO: @usuário Roblox do amigo, ex. { "NomeDoAmigo" } (não diferencia maiúsculas)
local function usersTabAllowed()
	if USERS_TAB_IDS[LocalPlayer.UserId] then
		return true
	end
	local me = string.lower(LocalPlayer.Name)
	for _, name in ipairs(USERS_TAB_NAMES) do
		if string.lower(tostring(name)) == me then
			return true
		end
	end
	return false
end
if usersTabAllowed() then
	table.insert(CONFIG.Tabs, #CONFIG.Tabs, "Usuários")
end

-- ===================== helpers =====================

local connections = {}
local function track(connection)
	connections[#connections + 1] = connection
	return connection
end

local FAST = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SLIDE = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP_IN = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local POP_OUT = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.In)

local function tween(instance, info, goal)
	local t = TweenService:Create(instance, info, goal)
	t:Play()
	return t
end

local function round(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
	return corner
end

local function pill(object)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = object
	return corner
end

local function border(object, color, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.Parent = object
	return stroke
end

local function outline(textObject, color, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.Parent = textObject
	return stroke
end

-- UIGradient multiplica a cor do objeto, por isso o fundo fica branco.
local function verticalGradient(object, top, bottom)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Parent = object
	return gradient
end

local function label(parent, name, text, size, color)
	local textLabel = Instance.new("TextLabel")
	textLabel.Name = name
	textLabel.BackgroundTransparency = 1
	textLabel.BorderSizePixel = 0
	textLabel.Font = THEME.Font
	textLabel.Text = text
	textLabel.TextSize = size
	textLabel.TextColor3 = color
	textLabel.Parent = parent
	return textLabel
end

local HOVER = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- Hover: cresce ~10% e volta ao sair (como o botão VIP do jogo). Clique: encolhe.
local function pressable(button, pressedScale, hoverScale)
	hoverScale = hoverScale or 1.1
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local inside, down = false, false
	local function refresh()
		if down then
			tween(scale, FAST, { Scale = pressedScale })
		elseif inside then
			tween(scale, HOVER, { Scale = hoverScale })
		else
			tween(scale, FAST, { Scale = 1 })
		end
	end
	button.MouseEnter:Connect(function()
		inside = true
		refresh()
	end)
	button.MouseLeave:Connect(function()
		inside, down = false, false
		refresh()
	end)
	button.MouseButton1Down:Connect(function()
		down = true
		refresh()
	end)
	button.MouseButton1Up:Connect(function()
		down = false
		refresh()
	end)
	return scale
end

-- ===================== janela =====================
__PV_STAGE = "janela"

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999

local window = Instance.new("Frame")
window.Name = "Window"
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.Size = UDim2.fromOffset(CONFIG.Width, CONFIG.Height)
window.BackgroundTransparency = 1
window.Visible = false
window.Parent = gui

local windowScale = Instance.new("UIScale")
windowScale.Scale = 0.01
windowScale.Parent = window

local function shadow(name, position, size, radius)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.ZIndex = 0
	frame.Position = position + UDim2.fromOffset(0, 5)
	frame.Size = size
	frame.BackgroundColor3 = Color3.new(0, 0, 0)
	frame.BackgroundTransparency = 0.82
	frame.BorderSizePixel = 0
	round(frame, radius)
	frame.Parent = window
	return frame
end

shadow("HeaderShadow", UDim2.new(), UDim2.new(1, 0, 0, HEADER_H), HEADER_RADIUS)
shadow("BodyShadow", UDim2.fromOffset(0, BODY_Y), UDim2.new(1, 0, 1, -BODY_Y), BODY_RADIUS)

-- ===================== header (igual ao "Menu" do jogo) =====================
__PV_STAGE = "header"

local header = Instance.new("Frame")
header.Name = "Header"
header.ZIndex = 1
header.Size = UDim2.new(1, 0, 0, HEADER_H)
header.BackgroundColor3 = THEME.White
header.BorderSizePixel = 0
round(header, HEADER_RADIUS)
verticalGradient(header, Color3.fromRGB(246, 166, 62), Color3.fromRGB(214, 122, 34))
border(header, THEME.Stroke, 3)
header.Parent = window

-- título em duas linhas, "Park" em cima e "Voice" embaixo, centralizado
local title = label(header, "Title", (CONFIG.Title:gsub(" ", "\n")), 27, THEME.SignText)
outline(title, THEME.Brown, 2.5)
title.LineHeight = 0.82
title.TextWrapped = true
title.ZIndex = 1
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.5)
title.Size = UDim2.new(1, -150, 1, 0)
title.TextTruncate = Enum.TextTruncate.AtEnd

local dragArea = Instance.new("TextButton")
dragArea.Name = "DragArea"
dragArea.ZIndex = 2
dragArea.Position = UDim2.fromOffset(70, 0)
dragArea.Size = UDim2.new(1, -140, 1, 0)
dragArea.BackgroundTransparency = 1
dragArea.Text = ""
dragArea.AutoButtonColor = false
dragArea.Parent = header

local burger = Instance.new("TextButton")
burger.Name = "MenuButton"
burger.ZIndex = 3
burger.AnchorPoint = Vector2.new(0, 0.5)
burger.Position = UDim2.new(0, 16, 0.5, 0)
burger.Size = UDim2.fromOffset(42, 38)
burger.BackgroundTransparency = 1
burger.Text = ""
burger.AutoButtonColor = false
burger.Parent = header

for i = 0, 2 do
	local bar = Instance.new("Frame")
	bar.Name = "Bar" .. (i + 1)
	bar.Position = UDim2.fromOffset(0, i * 14)
	bar.Size = UDim2.new(1, 0, 0, 10)
	bar.BackgroundColor3 = THEME.White
	bar.BorderSizePixel = 0
	pill(bar)
	verticalGradient(bar, THEME.BurgerTop, THEME.BurgerBottom)
	border(bar, THEME.Brown, 1.5)
	bar.Parent = burger
end
pressable(burger, 0.88)

local close = Instance.new("TextButton")
close.Name = "CloseButton"
close.ZIndex = 3
close.AnchorPoint = Vector2.new(1, 0.5)
close.Position = UDim2.new(1, -14, 0.5, 0)
close.Size = UDim2.fromOffset(42, 42)
close.BackgroundColor3 = THEME.White
close.BorderSizePixel = 0
close.Text = ""
close.AutoButtonColor = false
pill(close)
verticalGradient(close, THEME.RedTop, THEME.RedBottom)
border(close, THEME.Brown, 3)
close.Parent = header

local closeGlyph = label(close, "Glyph", "X", 28, THEME.White)
closeGlyph.Size = UDim2.fromScale(1, 1)
outline(closeGlyph, THEME.Brown, 1.5)
pressable(close, 0.88)

-- ===================== corpo =====================

local body = Instance.new("Frame")
body.Name = "Body"
body.ZIndex = 1
body.Position = UDim2.fromOffset(0, BODY_Y)
body.Size = UDim2.new(1, 0, 1, -BODY_Y)
body.BackgroundColor3 = THEME.Paper
body.BorderSizePixel = 0
round(body, BODY_RADIUS)
border(body, THEME.Stroke, 3)
body.Parent = window

-- ===================== enfeites da prancheta (só visual, não pegam clique) =====================
do
	local deco = Instance.new("Frame")
	deco.Name = "Deco"
	deco.ZIndex = 6
	deco.Size = UDim2.fromScale(1, 1)
	deco.BackgroundTransparency = 1
	deco.BorderSizePixel = 0
	deco.Parent = window
	local function piece(name, x, y, w, h, color, radius, z, rot, anchor)
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
		f.Position = UDim2.new(x[1], x[2], y[1], y[2])
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.ZIndex = z
		f.Rotation = rot or 0
		if radius == "pill" then
			pill(f)
		elseif radius then
			round(f, radius)
		end
		border(f, THEME.Brown, 2.5)
		f.Parent = deco
		return f
	end
	local TAN = Color3.fromRGB(232, 196, 118)
	local GREY = Color3.fromRGB(176, 182, 190)
	local YELLOW = Color3.fromRGB(250, 208, 52)
	-- chapéu de safári + folhas
	piece("HatDome", { 0.5, 0 }, { 0, -34 }, 46, 26, TAN, 14, 1)
	piece("HatBand", { 0.5, 0 }, { 0, -25 }, 46, 8, Color3.fromRGB(58, 136, 62), 2, 2)
	piece("HatBrim", { 0.5, 0 }, { 0, -19 }, 90, 14, TAN, "pill", 3)
	piece("LeafL", { 0.5, -58 }, { 0, -18 }, 30, 14, THEME.Leaf, "pill", 1, -22)
	piece("LeafR", { 0.5, 58 }, { 0, -18 }, 30, 14, THEME.Leaf, "pill", 1, 22)
	-- presilha com coroa e dois rebites
	piece("Clip", { 0.5, 0 }, { 0, -4 }, 104, 22, GREY, 8, 4)
	piece("RivetL", { 0.5, -40 }, { 0, -4 }, 9, 9, Color3.fromRGB(120, 126, 134), "pill", 5)
	piece("RivetR", { 0.5, 40 }, { 0, -4 }, 9, 9, Color3.fromRGB(120, 126, 134), "pill", 5)
	piece("CrownBase", { 0.5, 0 }, { 0, -2 }, 30, 14, YELLOW, 4, 5)
	piece("CrownL", { 0.5, -10 }, { 0, -11 }, 8, 8, YELLOW, "pill", 4)
	piece("CrownM", { 0.5, 0 }, { 0, -13 }, 9, 9, YELLOW, "pill", 4)
	piece("CrownR", { 0.5, 10 }, { 0, -11 }, 8, 8, YELLOW, "pill", 4)
	-- lápis verde na lateral direita
	piece("PencilBody", { 1, -2 }, { 0, 118 }, 12, 150, Color3.fromRGB(96, 190, 60), 4, 2, 0)
	piece("PencilBand", { 1, -2 }, { 0, 124 }, 12, 14, GREY, 2, 3, 0)
	piece("PencilTip", { 1, -2 }, { 0, 200 }, 12, 14, TAN, 2, 3, 0)
	piece("Tassel", { 1, -8 }, { 0, 108 }, 10, 10, Color3.fromRGB(226, 76, 60), "pill", 3, 0)
	-- folhas no canto de baixo à esquerda
	piece("CornerLeaf1", { 0, 10 }, { 1, -12 }, 34, 15, THEME.Leaf, "pill", 3, -35)
	piece("CornerLeaf2", { 0, 26 }, { 1, -7 }, 30, 14, THEME.Leaf, "pill", 3, 8)
end

-- Fundo topográfico: anéis só com contorno dentro de um CanvasGroup com o mesmo
-- canto do corpo, então as linhas vão até a borda sem vazar pelos cantos.
local topo = Instance.new("CanvasGroup")
topo.Name = "Topo"
topo.ZIndex = 0
topo.Size = UDim2.fromScale(1, 1)
topo.BackgroundTransparency = 1
topo.BorderSizePixel = 0
round(topo, BODY_RADIUS)
topo.Parent = body

local HILLS = {
	{ x = 0.06, y = 0.12, w = 64, h = 36, rings = 8, step = 30, rot = -14, dx = 3, dy = 2 },
	{ x = 0.94, y = 0.28, w = 52, h = 80, rings = 7, step = 32, rot = 16, dx = -3, dy = 2 },
	{ x = 0.60, y = 0.98, w = 84, h = 40, rings = 7, step = 34, rot = 4, dx = 2, dy = -3 },
	{ x = 0.33, y = 0.40, w = 34, h = 22, rings = 5, step = 28, rot = -22, dx = 2, dy = 1 },
}
for hillIndex, hill in ipairs(HILLS) do
	for ring = 0, hill.rings - 1 do
		local line = Instance.new("Frame")
		line.Name = "Contour" .. hillIndex .. "_" .. ring
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.new(hill.x, hill.dx * ring, hill.y, hill.dy * ring)
		line.Size = UDim2.fromOffset(hill.w + hill.step * ring, hill.h + hill.step * ring * 0.78)
		line.Rotation = hill.rot + ring * 1.5
		line.BackgroundTransparency = 1
		line.BorderSizePixel = 0
		pill(line)
		border(line, THEME.TopoLine, 2)
		line.Parent = topo
	end
end

-- Coluna das abas (largura interna fixa: ao recolher ela é cortada, não espremida)
local side = Instance.new("Frame")
side.Name = "Side"
side.ZIndex = 1
side.Position = UDim2.fromOffset(PAD, PAD)
side.Size = UDim2.new(0, SIDEBAR_W, 1, -PAD * 2)
side.BackgroundTransparency = 1
side.ClipsDescendants = true
side.Parent = body

local tabList = Instance.new("ScrollingFrame")
tabList.Name = "Tabs"
tabList.Size = UDim2.new(0, SIDEBAR_W, 1, 0)
tabList.BackgroundTransparency = 1
tabList.BorderSizePixel = 0
tabList.ScrollBarThickness = 0
tabList.ScrollingDirection = Enum.ScrollingDirection.Y
tabList.CanvasSize = UDim2.new()
tabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
tabList.Parent = side

-- folga para o hover (a aba cresce) não ser cortada pela lista
local tabPadding = Instance.new("UIPadding")
tabPadding.PaddingLeft = UDim.new(0, 8)
tabPadding.PaddingRight = UDim.new(0, 8)
tabPadding.PaddingTop = UDim.new(0, 8)
tabPadding.PaddingBottom = UDim.new(0, 8)
tabPadding.Parent = tabList

local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 5)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Parent = tabList

-- Área de conteúdo
local content = Instance.new("Frame")
content.Name = "Content"
content.ZIndex = 1
content.Position = UDim2.fromOffset(PAD * 2 + SIDEBAR_W, PAD)
content.Size = UDim2.new(1, -(PAD * 3 + SIDEBAR_W), 1, -PAD * 2)
content.BackgroundTransparency = 1
content.Parent = body

-- Placa com o nome da aba (estilo placa do mapa)
local plaque = Instance.new("Frame")
plaque.Name = "Plaque"
plaque.AnchorPoint = Vector2.new(0.5, 0)
plaque.Position = UDim2.new(0.5, 0, 0, 4)
plaque.Size = UDim2.fromOffset(180, PLAQUE_H)
plaque.BackgroundColor3 = THEME.SignBoard
plaque.BorderSizePixel = 0
round(plaque, 10)
border(plaque, THEME.SignBorder, 3)
plaque.Parent = content

local plaqueScale = Instance.new("UIScale")
plaqueScale.Parent = plaque

local plaqueText = label(plaque, "Text", "", 25, THEME.SignText)
plaqueText.Size = UDim2.fromScale(1, 1)
outline(plaqueText, THEME.SignTextEdge, 1.5, 0.25)

local pages = Instance.new("Frame")
pages.Name = "Pages"
pages.Position = UDim2.fromOffset(0, PLAQUE_H + 18)
pages.Size = UDim2.new(1, 0, 1, -(PLAQUE_H + 18))
pages.BackgroundTransparency = 1
pages.Parent = content

local function setPlaque(text)
	plaqueText.Text = text
	local bounds = TextService:GetTextSize(text, plaqueText.TextSize, THEME.Font, Vector2.new(1000, 100))
	plaque.Size = UDim2.fromOffset(math.max(160, bounds.X + 56), PLAQUE_H)
	plaqueScale.Scale = 0.85
	tween(plaqueScale, POP_IN, { Scale = 1 })
end

-- ===================== páginas e abas =====================

local function makePage(name)
	local page = Instance.new("Frame")
	page.Name = "Page_" .. name
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = pages

	-- Lista pronta para receber as funções depois (ordem por LayoutOrder).
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.ZIndex = 1
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = THEME.WoodDark
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = page

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = list

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = list

	local empty = label(page, "Empty", "Nada aqui ainda", 20, THEME.Muted)
	empty.ZIndex = 2
	empty.AnchorPoint = Vector2.new(0.5, 0.5)
	empty.Position = UDim2.fromScale(0.5, 0.42)
	empty.Size = UDim2.new(1, -20, 0, 28)

	-- Some sozinho quando alguma função for colocada na lista.
	local function refreshEmpty()
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("GuiObject") then
				empty.Visible = false
				return
			end
		end
		empty.Visible = true
	end
	list.ChildAdded:Connect(refreshEmpty)
	list.ChildRemoved:Connect(refreshEmpty)
	refreshEmpty()

	return page, list
end

local tabs = {}
local currentTab = nil

local function paintTab(name, hovered)
	local tab = tabs[name]
	if not tab then
		return
	end
	local color = THEME.Green
	if name == currentTab then
		color = THEME.Lime
	elseif hovered then
		color = THEME.GreenHover
	end
	tween(tab.Button, FAST, { BackgroundColor3 = color })
end

local function selectTab(name)
	if not tabs[name] or name == currentTab then
		return
	end
	local previousTab = currentTab
	currentTab = name
	for tabName, tab in pairs(tabs) do
		local active = tabName == name
		tab.Page.Visible = active
		tab.Indicator.Visible = active
	end
	if previousTab then
		paintTab(previousTab, false)
	end
	paintTab(name, false)
	setPlaque(name)
end

for order, name in ipairs(CONFIG.Tabs) do
	local button = Instance.new("TextButton")
	button.Name = "Tab_" .. name
	button.LayoutOrder = order
	button.Size = UDim2.new(1, 0, 0, 36)
	button.BackgroundColor3 = THEME.Green
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = THEME.Font
	button.Text = name
	button.TextColor3 = THEME.Ink
	button.TextSize = (#name > 11) and 17 or 20
	round(button, 14)
	border(button, THEME.Brown, 2.5)
	button.Parent = tabList
	pressable(button, 0.96, 1.06)

	local indicator = Instance.new("Frame")
	indicator.Name = "Indicator"
	indicator.AnchorPoint = Vector2.new(0, 0.5)
	indicator.Position = UDim2.new(0, 8, 0.5, 0)
	indicator.Size = UDim2.fromOffset(4, 18)
	indicator.BackgroundColor3 = THEME.Brown
	indicator.BorderSizePixel = 0
	indicator.Visible = false
	pill(indicator)
	indicator.Parent = button

	local page, list = makePage(name)
	tabs[name] = { Button = button, Indicator = indicator, Page = page, List = list }

	button.MouseEnter:Connect(function()
		paintTab(name, true)
	end)
	button.MouseLeave:Connect(function()
		paintTab(name, false)
	end)
	button.MouseButton1Click:Connect(function()
		selectTab(name)
	end)
end

local featureCleanup = nil

-- ===================== biografia (aba Início) =====================

local BIO = {
	{
		"Park Voice",
		"Mapa de voice chat do Roblox, feito para o público brasileiro. Os jogadores entram, ligam o microfone e conversam em tempo real, conhecem gente nova e fazem amizades. Aqui não tem objetivo nem competição: o jogo é o encontro.",
	},
	{
		"Comunidade",
		"Segundo a própria comunidade, cada sessão é diferente e todo mundo é bem-vindo, principalmente quem chega agora. Existe um servidor oficial no Discord, em português, onde os jogadores aparecem em vídeos e momentos do mapa.",
	},
	{
		"Em números",
		"Mais de 1,8 milhão de visitas e cerca de 26,9 mil favoritos. O pico de jogadores ao mesmo tempo foi de 259, em agosto de 2026, e a média dos últimos 30 dias ficou perto de 95 jogadores. Dados do site Bloxodes, de novembro de 2026; o monitoramento deles começa em junho de 2026.",
	},
}

local function bioCard(order, titleText, bodyText)
	local card = Instance.new("Frame")
	card.Name = "Bio_" .. order
	card.LayoutOrder = order
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Color3.fromRGB(255, 248, 228)
	card.BorderSizePixel = 0
	round(card, 14)
	border(card, Color3.fromRGB(214, 184, 128), 2)

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = card

	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, 4)
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Parent = card

	local heading = label(card, "Heading", titleText, 22, THEME.Ink)
	heading.LayoutOrder = 1
	heading.Size = UDim2.new(1, 0, 0, 26)
	heading.TextXAlignment = Enum.TextXAlignment.Left

	local body = label(card, "Body", bodyText, 16, Color3.fromRGB(112, 74, 40))
	body.LayoutOrder = 2
	body.Size = UDim2.new(1, 0, 0, 0)
	body.AutomaticSize = Enum.AutomaticSize.Y
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	return card
end

do
	local home = tabs[CONFIG.Tabs[1]]
	if home then
		for order, entry in ipairs(BIO) do
			bioCard(order, entry[1], entry[2]).Parent = home.List
		end
	end
end

-- ===================== funções (aba Jogador) =====================
-- Voar e Correr portados do Lua UI (sem áudio), nas cores do Park Voice.
-- Áudio: vento, whoosh, explosão e passos gerados para o Park Voice (precisa de writefile + getcustomasset).
-- Controles: Voar = W A S D + Espaço (sobe) + Ctrl esquerdo (desce); Shift = turbo;
-- Shift duas vezes (segurando) = super turbo. Correr: Shift = turbo; Shift duas vezes = super.

local PLAYER_TAB = "Jogador"
local featureApi = {}

-- Salvamento automático das opções (toggles e seletores). Sem botão: cada mudança grava sozinha
-- em ParkVoice_opcoes.json e volta ao executar de novo. Ao descarregar o painel o salvo é preservado.
featureApi.persist = (function()
	local FILE = "ParkVoice_opcoes.json"
	local HttpService = game:GetService("HttpService")
	local P = { data = {}, ready = false, frozen = false, queue = {}, pending = false }
	local function canFile()
		return typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
	end
	pcall(function()
		if canFile() and isfile(FILE) then
			local loaded = HttpService:JSONDecode(readfile(FILE))
			if type(loaded) == "table" then
				for k, v in pairs(loaded) do
					if type(k) == "string" and (type(v) == "boolean" or type(v) == "string") then
						P.data[k] = v
					end
				end
			end
		end
	end)
	function P.flush()
		P.pending = false
		if not canFile() then
			return
		end
		pcall(function()
			writefile(FILE, HttpService:JSONEncode(P.data))
		end)
	end
	function P.get(key)
		return P.data[key]
	end
	function P.set(key, value)
		if P.frozen or P.data[key] == value then
			return
		end
		P.data[key] = value
		if not P.pending then
			P.pending = true
			task.delay(0.3, function()
				if P.pending then
					P.flush()
				end
			end)
		end
	end
	-- religa, depois da montagem, as opções que estavam ligadas
	function P.register(key, set)
		if P.data[key] ~= true then
			return
		end
		if P.ready then
			task.defer(set, true)
		else
			P.queue[#P.queue + 1] = set
		end
	end
	function P.start()
		P.ready = true
		local list = P.queue
		P.queue = {}
		for _, set in ipairs(list) do
			task.defer(set, true)
		end
	end
	-- descarregar: grava o que está pendente e congela (a limpeza não pode apagar o salvo)
	function P.freeze()
		if P.pending then
			P.flush()
		end
		P.frozen = true
	end
	return P
end)()

do
	local Lighting = ref(game:GetService("Lighting"))
	local ContextActionService = ref(game:GetService("ContextActionService"))
	local K = Enum.KeyCode

	local FLY_V = 80 -- velocidade base do voo (studs/s)
	local WALK_V = 32 -- velocidade base do Correr
	local FLY_DOUBLE_TAP = 0.35
	local SPEED_DOUBLE_TAP = 0.45

	local COL = {
		ice = Color3.fromRGB(236, 255, 244),
		azure = THEME.EspGreen,
		deep = Color3.fromRGB(24, 160, 74),
		navy = Color3.fromRGB(6, 52, 28),
	}

	local on = { fly = false, speed = false, shake = true, power = true }
	local surfaces = {} -- preenchido no bloco de superfícies (Noclip, andar em superfícies/ar/água)

	-- ---------- áudio (sons gerados para o Park Voice) ----------
	-- Precisa de writefile + getcustomasset no executor; sem eles o painel funciona sem som.
	local SoundService = ref(game:GetService("SoundService"))
	local AUDIO = {
		vento = { file = "ParkVoice_v1_vento.ogg", b64 = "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" },
		whoosh = { file = "ParkVoice_v1_whoosh.ogg", b64 = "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" },
		explosao = { file = "ParkVoice_v1_explosao.ogg", b64 = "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" },
		passos = { file = "ParkVoice_v1_passos.ogg", b64 = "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" },
	}
	local audioSrc = {}
	local audioFailed = false
	local audioSounds = {} -- todos os sons vivos (para limpar)
	local audioSlots = {} -- sons em loop: vento, passos

	local function b64decode(data)
		local candidates = {
			function() return crypt.base64decode end,
			function() return crypt.base64.decode end,
			function() return base64_decode end,
			function() return base64.decode end,
		}
		for _, getter in ipairs(candidates) do
			local ok, decoder = pcall(getter)
			if ok and type(decoder) == "function" then
				local ok2, raw = pcall(decoder, data)
				if ok2 and type(raw) == "string" and #raw > 0 then
					return raw
				end
			end
		end
		return nil
	end

	local function audioSource(name)
		if audioSrc[name] then
			return audioSrc[name]
		end
		if audioFailed then
			return nil
		end
		local entry = AUDIO[name]
		local source = nil
		pcall(function()
			if typeof(getcustomasset) ~= "function" or typeof(writefile) ~= "function" or typeof(isfile) ~= "function" then
				return
			end
			if not isfile(entry.file) then
				local raw = b64decode(entry.b64)
				if not raw then
					return
				end
				writefile(entry.file, raw)
			end
			if isfile(entry.file) then
				source = getcustomasset(entry.file)
			end
		end)
		if source then
			audioSrc[name] = source
		else
			audioFailed = true
			local report = warn or print
			report("[ParkVoice] áudio indisponível neste executor (precisa de writefile e getcustomasset)")
		end
		return source
	end

	local function soundCreate(name, volume, looped)
		local source = audioSource(name)
		if not source then
			return nil
		end
		local sound = Instance.new("Sound")
		sound.Name = "ParkVoiceSnd_" .. name
		sound.SoundId = source
		sound.Volume = volume
		sound.Looped = looped
		sound.Parent = SoundService
		sound:Play()
		audioSounds[sound] = true
		return sound
	end

	local function soundDrop(sound)
		if sound then
			audioSounds[sound] = nil
			pcall(function()
				sound:Destroy()
			end)
		end
	end

	local function soundOnce(name, volume, pitch)
		local sound = soundCreate(name, volume, false)
		if sound then
			sound.PlaybackSpeed = pitch or 1
			sound.Ended:Connect(function()
				soundDrop(sound)
			end)
		end
		return sound
	end

	local function slotStop(slot)
		soundDrop(audioSlots[slot])
		audioSlots[slot] = nil
	end

	-- loop com volume que sobe/desce suave até "goal"
	local function loopFade(slot, name, goal, pitch, dt)
		local sound = audioSlots[slot]
		if goal > 0.01 and not sound then
			sound = soundCreate(name, 0, true)
			audioSlots[slot] = sound
		end
		if sound then
			local volume = sound.Volume + math.clamp(goal - sound.Volume, -dt * 4, dt * 4)
			sound.Volume = volume
			sound.PlaybackSpeed = pitch
			if goal <= 0.01 and volume <= 0.01 then
				slotStop(slot)
			end
		end
	end

	local function audioStopAll()
		for sound in pairs(audioSounds) do
			pcall(function()
				sound:Destroy()
			end)
		end
		audioSounds, audioSlots = {}, {}
	end

	local function create(className, props, children)
		local object = Instance.new(className)
		for key, value in pairs(props) do
			object[key] = value
		end
		for _, kid in ipairs(children or {}) do
			kid.Parent = object
		end
		return object
	end

	local function parts()
		local character = LocalPlayer.Character
		return character,
			character and character:FindFirstChildOfClass("Humanoid"),
			character and character:FindFirstChild("HumanoidRootPart")
	end

	local function axis(a, b)
		return (UserInputService:IsKeyDown(a) and 1 or 0) - (UserInputService:IsKeyDown(b) and 1 or 0)
	end

	local function overlayParent()
		return gui.Parent
	end

	-- ---------- Shift não pode acionar o shift lock enquanto voa/corre ----------
	local shiftBlocked = false
	local prevMouseLock = nil
	local function shiftBlock(block)
		if block and not shiftBlocked then
			shiftBlocked = true
			prevMouseLock = LocalPlayer.DevEnableMouseLock
			pcall(function()
				LocalPlayer.DevEnableMouseLock = false
			end)
			pcall(function()
				ContextActionService:BindActionAtPriority("ParkVoiceShiftBlock", function()
					return Enum.ContextActionResult.Sink
				end, false, Enum.ContextActionPriority.High.Value, K.LeftShift, K.RightShift)
			end)
			pcall(function()
				if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				end
			end)
		elseif not block and shiftBlocked then
			shiftBlocked = false
			pcall(function()
				ContextActionService:UnbindAction("ParkVoiceShiftBlock")
			end)
			pcall(function()
				if prevMouseLock ~= nil then
					LocalPlayer.DevEnableMouseLock = prevMouseLock
				end
			end)
		end
	end

	-- ---------- rastro e faíscas do turbo ----------
	local fx = nil -- { a0, a1, trail, sparks }
	local fxRoot = nil
	local function fxDestroy()
		if fx then
			for _, object in pairs(fx) do
				pcall(function()
					object:Destroy()
				end)
			end
		end
		fx, fxRoot = nil, nil
	end
	local function trailSet(root, enabled)
		if enabled and (not fx or fxRoot ~= root or not fx.trail.Parent) then
			fxDestroy()
			local a0 = create("Attachment", { Name = "PVTrailA", Position = Vector3.new(0, 0.7, 0.5), Parent = root })
			local a1 = create("Attachment", { Name = "PVTrailB", Position = Vector3.new(0, -0.7, 0.5), Parent = root })
			local trail = create("Trail", {
				Name = "PVFlyTrail",
				Attachment0 = a0,
				Attachment1 = a1,
				Lifetime = 0.75,
				MinLength = 0.05,
				FaceCamera = true,
				LightEmission = 0.5,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, COL.azure),
					ColorSequenceKeypoint.new(0.3, COL.azure),
					ColorSequenceKeypoint.new(0.7, COL.deep),
					ColorSequenceKeypoint.new(1, COL.navy),
				}),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(0.6, 0.6),
					NumberSequenceKeypoint.new(1, 1),
				}),
				WidthScale = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(1, 0.05),
				}),
				Enabled = false,
				Parent = root,
			})
			local sparks = create("ParticleEmitter", {
				Name = "PVFlySparks",
				Texture = "rbxasset://textures/particles/sparkles_main.dds",
				Rate = 45,
				Lifetime = NumberRange.new(0.45, 0.9),
				Speed = NumberRange.new(1, 4),
				SpreadAngle = Vector2.new(180, 180),
				LightEmission = 1,
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-60, 60),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) }),
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, COL.ice),
					ColorSequenceKeypoint.new(0.5, COL.azure),
					ColorSequenceKeypoint.new(1, COL.deep),
				}),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
				Enabled = false,
				Parent = root,
			})
			fx = { a0 = a0, a1 = a1, trail = trail, sparks = sparks }
			fxRoot = root
		end
		if fx then
			fx.trail.Enabled = enabled and true or false
			fx.sparks.Enabled = enabled and true or false
		end
	end

	-- ---------- efeito de poder (bordas, linhas, estrelas, onda, bloom) ----------
	local PW = {
		v = 0, gui = nil, lines = {}, stars = {}, edges = {}, vig = {}, grads = {},
		cc = nil, bloom = nil, blur = nil, ring = nil, halo = nil, flash = nil,
		was = false, burstAt = -10, kick = 0, burstReq = false,
	}
	local function powerDestroy()
		for _, object in ipairs({ PW.gui, PW.cc, PW.bloom, PW.blur }) do
			if object then
				pcall(function()
					object:Destroy()
				end)
			end
		end
		PW.gui, PW.cc, PW.bloom, PW.blur, PW.ring, PW.halo, PW.flash = nil, nil, nil, nil, nil, nil, nil
		PW.lines, PW.stars, PW.edges, PW.vig, PW.grads, PW.v, PW.was, PW.kick = {}, {}, {}, {}, {}, 0, false, 0
	end
	local function powerBuild()
		if PW.gui and PW.gui.Parent then
			return
		end
		local parent = overlayParent()
		if not parent then
			return
		end
		powerDestroy()
		PW.gui = create("ScreenGui", {
			Name = "ParkVoiceFlyPower",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			DisplayOrder = 40,
			Parent = parent,
		})

		local function vig(position, size, rotation)
			local frame = create("Frame", {
				Position = position, Size = size, BackgroundColor3 = COL.navy, BackgroundTransparency = 1,
				BorderSizePixel = 0, Active = false, ZIndex = 1, Parent = PW.gui,
			}, {
				create("UIGradient", {
					Rotation = rotation,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.25),
						NumberSequenceKeypoint.new(0.5, 0.75),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			})
			PW.vig[#PW.vig + 1] = frame
		end
		vig(UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.3), 90)
		vig(UDim2.fromScale(0, 0.7), UDim2.fromScale(1, 0.3), 270)
		vig(UDim2.fromScale(0, 0), UDim2.fromScale(0.2, 1), 0)
		vig(UDim2.fromScale(0.8, 0), UDim2.fromScale(0.2, 1), 180)

		local function edge(position, size, rotation)
			local gradient = create("UIGradient", {
				Rotation = rotation,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.2),
					NumberSequenceKeypoint.new(0.3, 0.65),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, COL.ice),
					ColorSequenceKeypoint.new(0.35, COL.azure),
					ColorSequenceKeypoint.new(1, COL.deep),
				}),
			})
			local frame = create("Frame", {
				Position = position, Size = size, BackgroundColor3 = COL.azure, BackgroundTransparency = 1,
				BorderSizePixel = 0, Active = false, ZIndex = 2, Parent = PW.gui,
			}, { gradient })
			PW.edges[#PW.edges + 1] = frame
			PW.grads[#PW.grads + 1] = gradient
		end
		edge(UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.15), 90)
		edge(UDim2.fromScale(0, 0.85), UDim2.fromScale(1, 0.15), 270)
		edge(UDim2.fromScale(0, 0), UDim2.fromScale(0.1, 1), 0)
		edge(UDim2.fromScale(0.9, 0), UDim2.fromScale(0.1, 1), 180)

		PW.halo = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10),
			BackgroundTransparency = 1, ZIndex = 3, Parent = PW.gui,
		}, {
			create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke", { Thickness = 2, Color = COL.azure, Transparency = 1 }),
		})
		PW.ring = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10),
			BackgroundTransparency = 1, ZIndex = 4, Parent = PW.gui,
		}, {
			create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke", { Thickness = 5, Color = COL.ice, Transparency = 1 }),
		})

		for i = 1, 26 do
			PW.lines[i] = {
				f = create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(2, 40),
					BackgroundColor3 = (i % 3 == 0) and COL.ice or COL.azure, BackgroundTransparency = 1,
					BorderSizePixel = 0, Active = false, ZIndex = 5, Parent = PW.gui,
				}),
				p = math.random(),
				a = math.random() * math.pi * 2,
			}
		end
		for i = 1, 20 do
			PW.stars[i] = {
				f = create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6), Rotation = 45,
					BackgroundColor3 = COL.ice, BackgroundTransparency = 1, BorderSizePixel = 0, Active = false,
					ZIndex = 6, Parent = PW.gui,
				}, { create("UIStroke", { Thickness = 1.5, Color = COL.azure, Transparency = 1 }) }),
				p = math.random(),
				a = math.random() * math.pi * 2,
				sz = 4 + math.random() * 7,
				sp = 0.5 + math.random() * 0.8,
			}
		end
		PW.flash = create("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = COL.azure, BackgroundTransparency = 1,
			BorderSizePixel = 0, Active = false, ZIndex = 7, Parent = PW.gui,
		})
		PW.cc = create("ColorCorrectionEffect", { Name = "PVFlyCC", Enabled = true, Parent = Lighting })
		PW.bloom = create("BloomEffect", {
			Name = "PVFlyBloom", Intensity = 0, Size = 28, Threshold = 0.95, Enabled = true, Parent = Lighting,
		})
		PW.blur = create("BlurEffect", { Name = "PVFlyBlur", Size = 0, Enabled = true, Parent = Lighting })
	end

	-- devolve o "chute" extra de FOV
	local function powerUpdate(dt, active, frac)
		PW.v = PW.v + ((active and 1 or 0) - PW.v) * math.min(1, dt * (active and 7 or 3.5))
		if PW.v < 0.01 then
			if PW.gui then
				powerDestroy()
			end
			return 0
		end
		powerBuild()
		if not PW.gui then
			return 0
		end
		local now, v = os.clock(), PW.v
		if PW.burstReq then
			PW.burstReq = false
			PW.burstAt = now
			PW.kick = 18
		end
		if active and not PW.was then
			PW.burstAt = now
			PW.kick = 11
		end
		PW.was = active
		PW.kick = PW.kick * math.max(0, 1 - dt * 5)
		local pulse = 0.85 + 0.15 * math.sin(now * 9)
		local viewport = workspace.CurrentCamera.ViewportSize
		local cx, cy, diag = viewport.X / 2, viewport.Y / 2, viewport.Magnitude / 2
		for _, frame in ipairs(PW.vig) do
			frame.BackgroundTransparency = 1 - v * 0.9
		end
		for _, frame in ipairs(PW.edges) do
			frame.BackgroundTransparency = 1 - v * pulse
		end
		for i, gradient in ipairs(PW.grads) do
			gradient.Offset = Vector2.new(math.sin(now * 3 + i) * 0.06, math.cos(now * 2.6 + i) * 0.06)
		end

		local haloSize = diag * (0.55 + 0.03 * math.sin(now * 3)) * 2
		PW.halo.Size = UDim2.fromOffset(haloSize, haloSize)
		local haloStroke = PW.halo:FindFirstChildOfClass("UIStroke")
		if haloStroke then
			haloStroke.Transparency = 1 - v * 0.28 * (0.7 + 0.3 * math.sin(now * 4))
		end

		local burstTime = now - PW.burstAt
		local ringStroke = PW.ring:FindFirstChildOfClass("UIStroke")
		if burstTime < 0.7 then
			local k = burstTime / 0.7
			local ringSize = diag * 2.4 * (1 - (1 - k) ^ 3)
			PW.ring.Size = UDim2.fromOffset(ringSize, ringSize)
			if ringStroke then
				ringStroke.Transparency = k
				ringStroke.Thickness = 7 * (1 - k) + 1
			end
			PW.flash.BackgroundTransparency = 1 - 0.5 * (1 - k) ^ 2
			PW.blur.Size = 14 * (1 - k) ^ 2
		else
			if ringStroke then
				ringStroke.Transparency = 1
			end
			PW.flash.BackgroundTransparency = 1
			PW.blur.Size = 0
		end
		local speed = 1.3 + frac * 1.8
		for _, line in ipairs(PW.lines) do
			line.p = line.p + dt * speed
			if line.p > 1 then
				line.p = line.p - 1
				line.a = math.random() * math.pi * 2
			end
			local radius = (0.2 + 0.55 * line.p) * diag
			line.f.Position = UDim2.fromOffset(cx + math.cos(line.a) * radius, cy + math.sin(line.a) * radius)
			line.f.Rotation = math.deg(line.a) - 90
			line.f.Size = UDim2.fromOffset(2, 24 + 170 * line.p * (0.5 + frac))
			line.f.BackgroundTransparency = 1 - v * math.sin(line.p * math.pi) * (0.5 + 0.4 * frac)
		end
		for _, star in ipairs(PW.stars) do
			star.p = star.p + dt * star.sp * (0.7 + frac)
			if star.p > 1 then
				star.p = star.p - 1
				star.a = math.random() * math.pi * 2
			end
			local radius = (0.12 + 0.62 * star.p ^ 1.3) * diag
			star.f.Position = UDim2.fromOffset(cx + math.cos(star.a) * radius, cy + math.sin(star.a) * radius)
			local size = star.sz * (0.4 + star.p)
			star.f.Size = UDim2.fromOffset(size, size)
			star.f.Rotation = 45 + now * 60
			local transparency = 1 - v * math.sin(star.p * math.pi) * (0.65 + 0.35 * math.sin(now * 12 + star.a * 5))
			star.f.BackgroundTransparency = transparency
			local stroke = star.f:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = transparency
			end
		end
		if PW.cc then
			PW.cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(214, 236, 222), v * 0.8)
			PW.cc.Saturation = -0.2 * v
			PW.cc.Contrast = 0.18 * v
			PW.cc.Brightness = 0.03 * v * pulse
		end
		if PW.bloom then
			PW.bloom.Intensity = 0.4 * v * pulse
			PW.bloom.Size = 24 + 14 * v
		end
		return PW.kick
	end

	-- ---------- animações de voo (pose parada / voo) ----------
	local ANIM_IDS = { pose = "rbxassetid://104879320142507", voo = "rbxassetid://98142339361750" }
	local anim = { tracks = {}, current = nil, failed = {} }
	local function animLoad(humanoid, which)
		if anim.tracks[which] then
			return anim.tracks[which]
		end
		if anim.failed[which] then
			return nil
		end
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return nil
		end
		local ok, track = pcall(function()
			local animation = Instance.new("Animation")
			animation.AnimationId = ANIM_IDS[which]
			local loaded = animator:LoadAnimation(animation)
			animation:Destroy()
			loaded.Priority = Enum.AnimationPriority.Action2
			loaded.Looped = true
			return loaded
		end)
		if ok and track then
			anim.tracks[which] = track
			return track
		end
		anim.failed[which] = true
		return nil
	end
	local function animSet(humanoid, which)
		local existing = anim.tracks[which]
		if anim.current == which and existing and existing.IsPlaying then
			return
		end
		local track = animLoad(humanoid, which)
		if not track then
			return
		end
		for name, other in pairs(anim.tracks) do
			if name ~= which and other.IsPlaying then
				pcall(function()
					other:Stop(0.2)
				end)
			end
		end
		pcall(function()
			track:Play(0.2, 1, 1)
		end)
		anim.current = which
	end
	local function animIsOn()
		local track = anim.current and anim.tracks[anim.current]
		return track ~= nil and track.IsPlaying
	end
	local function animStop()
		for _, track in pairs(anim.tracks) do
			pcall(function()
				track:Stop(0.2)
				track:Destroy()
			end)
		end
		anim.tracks, anim.current = {}, nil
	end

	-- ---------- VOAR ----------
	local fl = {
		bv = nil, bg = nil, vel = Vector3.new(), roll = 0, pitch = 0, shakeAmp = 0, baseFov = nil,
		superT = false, impulse = false, launchUntil = 0, lastDown = 0, prevBoost = 1,
	}

	local function flyClean()
		local _, humanoid, root = parts()
		if root then
			fxDestroy()
		end
		if fl.bv then
			fl.bv:Destroy()
			fl.bv = nil
		end
		if fl.bg then
			fl.bg:Destroy()
			fl.bg = nil
		end
		fl.vel, fl.roll, fl.pitch = Vector3.new(), 0, 0
		fl.superT, fl.impulse, fl.prevBoost = false, false, 1
		slotStop("wind")
		shiftBlock(false)
		animStop()
		powerDestroy()
		fl.shakeAmp = 0
		pcall(function()
			local camera = workspace.CurrentCamera
			if camera and fl.baseFov then
				camera.FieldOfView = fl.baseFov
			end
		end)
		fl.baseFov = nil
		if humanoid then
			humanoid.PlatformStand = false
			humanoid.CameraOffset = Vector3.new()
		end
	end

	track(RunService.RenderStepped:Connect(function(dt)
		if not on.fly then
			return
		end
		local _, humanoid, root = parts()
		local camera = workspace.CurrentCamera
		if not (humanoid and root and camera) then
			return
		end
		if not fl.bv or fl.bv.Parent ~= root then
			if fl.bv then
				fl.bv:Destroy()
			end
			if fl.bg then
				fl.bg:Destroy()
			end
			fl.bv = create("BodyVelocity", {
				Name = "PVFlyBV", MaxForce = Vector3.new(1e5, 1e5, 1e5), P = 10000, Velocity = Vector3.new(), Parent = root,
			})
			fl.bg = create("BodyGyro", {
				Name = "PVFlyBG", MaxTorque = Vector3.new(4e5, 4e5, 4e5), P = 3000, D = 500, CFrame = root.CFrame, Parent = root,
			})
		end
		humanoid.PlatformStand = true
		shiftBlock(true)

		local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
		local typing = UserInputService:GetFocusedTextBox() ~= nil
		local fwd, side = 0, 0
		if not typing then
			fwd, side = axis(K.W, K.S), axis(K.D, K.A)
		end
		if fwd == 0 and side == 0 then
			-- sem teclado (analógico): usa a direção de movimento do personagem
			local moveDirection = humanoid.MoveDirection
			if moveDirection.Magnitude > 0.05 then
				local flatLook = Vector3.new(look.X, 0, look.Z)
				local flatRight = Vector3.new(right.X, 0, right.Z)
				flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.new(0, 0, -1)
				flatRight = flatRight.Magnitude > 0.01 and flatRight.Unit or Vector3.new(1, 0, 0)
				fwd, side = moveDirection:Dot(flatLook), moveDirection:Dot(flatRight)
			end
		end
		local up = math.clamp(typing and 0 or axis(K.Space, K.LeftControl), -1, 1)
		local direction = look * fwd + right * side + Vector3.new(0, 1, 0) * up
		local shiftHeld = (not typing) and (UserInputService:IsKeyDown(K.LeftShift) or UserInputService:IsKeyDown(K.RightShift))
		if not shiftHeld then
			fl.superT = false
		end
		local launching = fl.superT and os.clock() < fl.launchUntil
		if launching and direction.Magnitude < 0.05 then
			direction = look
		end
		local boost = (fl.superT and shiftHeld) and 3.5 or (shiftHeld and 2 or 1)
		local target = direction.Magnitude > 0.05 and direction.Unit * (FLY_V * boost) or Vector3.new()
		local rate = launching and 20 or ((target.Magnitude > 0) and 5 or 8)
		if fl.impulse then
			fl.impulse = false
			local d0 = direction.Magnitude > 0.05 and direction.Unit or look
			fl.vel = d0 * (FLY_V * 3.5)
		else
			fl.vel = fl.vel:Lerp(target, 1 - math.exp(-rate * math.min(dt, 0.1)))
		end
		fl.bv.Velocity = fl.vel
		trailSet(root, boost > 1 and fl.vel.Magnitude > FLY_V * 1.2)

		-- áudio do voo: vento acompanha a velocidade, whoosh ao ligar o turbo
		local speedNow = fl.vel.Magnitude
		local superActive = fl.superT and shiftHeld
		if boost > 1 and fl.prevBoost <= 1 and not superActive then
			soundOnce("whoosh", 0.6, 1)
		end
		fl.prevBoost = boost
		local windGoal = 0
		if speedNow > 6 and not superActive then
			windGoal = boost > 1 and 0.5 or 0.22 * math.min(1, speedNow / FLY_V)
		end
		loopFade("wind", "vento", windGoal, 0.85 + 0.3 * math.clamp(speedNow / (FLY_V * 3.5), 0, 1), dt)

		if not fl.baseFov then
			fl.baseFov = camera.FieldOfView
		end
		local wantShake = boost > 1 and on.shake
		fl.shakeAmp = fl.shakeAmp
			+ ((wantShake and (boost > 3 and 0.3 or 0.16) or 0) - fl.shakeAmp) * math.min(1, dt * (wantShake and 6 or 4))
		if fl.shakeAmp > 0.004 then
			local t = os.clock() * 38
			humanoid.CameraOffset = Vector3.new(
				math.noise(t, 1.3, 0) * fl.shakeAmp * 2.2,
				math.noise(t, 7.1, 0) * fl.shakeAmp * 2.2,
				0
			)
		elseif humanoid.CameraOffset.Magnitude > 0 then
			humanoid.CameraOffset = Vector3.new()
		end
		local kick = powerUpdate(dt, boost > 1 and on.power, math.clamp(fl.vel.Magnitude / math.max(FLY_V * 2, 1), 0, 1)) or 0
		local wantFov = fl.baseFov + (wantShake and (boost > 3 and 22 or 12) or 0) + kick
		camera.FieldOfView = camera.FieldOfView + (wantFov - camera.FieldOfView) * math.min(1, dt * 5)

		local flatLook = Vector3.new(look.X, 0, look.Z)
		flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.new(0, 0, -1)
		local frac = math.clamp(fl.vel.Magnitude / math.max(FLY_V * 2, 1), 0, 1)
		local spd = math.clamp(fl.vel.Magnitude / math.max(FLY_V * 0.8, 1), 0, 1)
		local targetPitch = animIsOn() and 0 or (-1.3 * math.clamp(fwd, 0, 1) * spd + 0.35 * math.clamp(-fwd, 0, 1) * spd)
		fl.pitch = fl.pitch + (targetPitch - fl.pitch) * math.min(1, dt * 5)
		animSet(humanoid, (fwd > 0 and spd > 0.15) and "voo" or "pose")
		fl.roll = fl.roll + ((-side * 0.35 * frac) - fl.roll) * math.min(1, dt * 8)
		fl.bg.CFrame = CFrame.lookAt(root.Position, root.Position + flatLook) * CFrame.Angles(fl.pitch, 0, fl.roll)
	end))

	track(UserInputService.InputBegan:Connect(function(input)
		if not on.fly then
			return
		end
		if input.KeyCode ~= K.LeftShift and input.KeyCode ~= K.RightShift then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end
		local now = os.clock()
		if now - fl.lastDown < FLY_DOUBLE_TAP and not fl.superT then
			fl.lastDown = 0
			fl.superT = true
			fl.impulse = true
			fl.launchUntil = now + 1.5
			PW.burstReq = true
			soundOnce("explosao", 1, 1)
		else
			fl.lastDown = now
		end
	end))

	-- ---------- CORRER (Speed) ----------
	local SP = { held = false, super = false, lastDown = 0, prevHeld = false, fx = 0 }
	local wsHum, wsBase = nil, nil
	local speedGui, speedFlash = nil, nil

	local function speedFxBuild()
		if speedGui and speedGui.Parent and SP.cc then
			return
		end
		local parent = overlayParent()
		if not parent then
			return
		end
		pcall(function()
			local old = parent:FindFirstChild("ParkVoiceSpeedFx")
			if old then
				old:Destroy()
			end
		end)
		speedGui = create("ScreenGui", {
			Name = "ParkVoiceSpeedFx", ResetOnSpawn = false, IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 997, Parent = parent,
		})
		speedFlash = create("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 1,
			BorderSizePixel = 0, ZIndex = 50, Parent = speedGui,
		})
		SP.cc = create("ColorCorrectionEffect", { Name = "PVSpCC", Parent = Lighting })
		SP.bloom = create("BloomEffect", { Name = "PVSpBloom", Intensity = 0, Size = 28, Threshold = 0.95, Parent = Lighting })
		SP.blur = create("BlurEffect", { Name = "PVSpBlur", Size = 0, Parent = Lighting })
		SP.edges = {}
		local function edge(position, size, rotation)
			SP.edges[#SP.edges + 1] = create("Frame", {
				Position = position, Size = size, BackgroundColor3 = COL.azure, BackgroundTransparency = 1,
				BorderSizePixel = 0, ZIndex = 5, Parent = speedGui,
			}, {
				create("UIGradient", {
					Rotation = rotation,
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.2),
						NumberSequenceKeypoint.new(0.35, 0.7),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			})
		end
		edge(UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.22), 90)
		edge(UDim2.fromScale(0, 0.78), UDim2.fromScale(1, 0.22), 270)
		edge(UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0)
		edge(UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180)
		SP.ring = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40),
			BackgroundTransparency = 1, ZIndex = 45, Parent = speedGui,
		}, {
			create("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 255, 255), Transparency = 1 }),
		})
		SP.stars = {}
		for i = 1, 14 do
			SP.stars[i] = {
				a = math.random() * math.pi * 2,
				ph = math.random(),
				f = create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6), Rotation = 45,
					BackgroundColor3 = COL.ice, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 41, Parent = speedGui,
				}),
			}
		end
		SP.lines = {}
		for i = 1, 22 do
			local angle = (i / 22) * math.pi * 2
			SP.lines[i] = {
				a = angle,
				ph = (i * 0.37) % 1,
				f = create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 60), Rotation = math.deg(angle) - 90,
					BackgroundColor3 = (i % 3 == 0) and COL.ice or COL.deep, BackgroundTransparency = 1,
					BorderSizePixel = 0, ZIndex = 40, Parent = speedGui,
				}),
			}
		end
	end

	local function speedDust(humanoid, active, strong)
		local emitter = humanoid:FindFirstChild("PVSpeedDust")
		if active and not emitter then
			emitter = create("ParticleEmitter", {
				Name = "PVSpeedDust",
				Texture = "rbxasset://textures/particles/smoke_main.dds",
				Lifetime = NumberRange.new(0.2, 0.45),
				Speed = NumberRange.new(2, 6),
				Size = NumberSequence.new(0.6, 0),
				Transparency = NumberSequence.new(0.4, 1),
				Color = ColorSequence.new(Color3.fromRGB(110, 150, 124), Color3.fromRGB(235, 250, 240)),
				EmissionDirection = Enum.NormalId.Back,
				Parent = humanoid,
			})
		end
		if emitter then
			emitter.Rate = strong and 90 or 34
			emitter.Enabled = active
		end
	end

	local function speedFxStop()
		SP.held, SP.super, SP.prevHeld = false, false, false
		slotStop("steps")
		local _, humanoid = parts()
		if humanoid then
			pcall(speedDust, humanoid, false)
			pcall(function()
				local animator = humanoid:FindFirstChildOfClass("Animator")
				if animator then
					for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
						playing:AdjustSpeed(1)
					end
				end
			end)
		end
		SP.fx = 0
		for _, line in ipairs(SP.lines or {}) do
			pcall(function()
				line.f.BackgroundTransparency = 1
			end)
		end
		for _, edge in ipairs(SP.edges or {}) do
			pcall(function()
				edge.BackgroundTransparency = 1
			end)
		end
		for _, star in ipairs(SP.stars or {}) do
			pcall(function()
				star.f.BackgroundTransparency = 1
			end)
		end
		pcall(function()
			if SP.cc then
				SP.cc:Destroy()
				SP.bloom:Destroy()
				SP.blur:Destroy()
				SP.cc, SP.bloom, SP.blur = nil, nil, nil
			end
		end)
		pcall(function()
			if speedGui then
				speedGui:Destroy()
			end
			speedGui, speedFlash = nil, nil
			SP.lines, SP.edges, SP.stars, SP.ring = nil, nil, nil, nil
		end)
		shiftBlock(false)
	end

	local function speedBurst()
		soundOnce("explosao", 0.9, 1)
		SP.super = true
		SP.stillT = nil
		SP.relT = nil
		pcall(function()
			speedFxBuild()
			if not speedGui then
				return
			end
			speedFlash.BackgroundTransparency = 0.35
			tween(speedFlash, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
			SP.ring.Size = UDim2.fromOffset(40, 40)
			local stroke = SP.ring:FindFirstChildOfClass("UIStroke")
			stroke.Transparency = 0.1
			local out = TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			tween(SP.ring, out, { Size = UDim2.fromOffset(1500, 1500) })
			tween(stroke, out, { Transparency = 1 })
		end)
		pcall(function()
			local camera = workspace.CurrentCamera
			if camera then
				local base = camera.FieldOfView
				local up = tween(camera, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { FieldOfView = base + 16 })
				up.Completed:Connect(function()
					tween(camera, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { FieldOfView = base })
				end)
			end
		end)
		pcall(function()
			local _, humanoid, root = parts()
			if root and humanoid then
				local camera = workspace.CurrentCamera
				local look = camera and camera.CFrame.LookVector or root.CFrame.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude > 0.01 then
					root.AssemblyLinearVelocity = flat.Unit * 95 + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
				end
			end
		end)
	end

	track(RunService.Heartbeat:Connect(function(dt)
		if not on.speed or on.fly then
			if SP.held or SP.super then
				speedFxStop()
			end
			slotStop("steps")
			return
		end
		local now = os.clock()
		local focused = UserInputService:GetFocusedTextBox() ~= nil
		local shiftHeld = (not focused) and (UserInputService:IsKeyDown(K.LeftShift) or UserInputService:IsKeyDown(K.RightShift))

		if shiftHeld and not SP.prevHeld then
			if (now - SP.lastDown) < SPEED_DOUBLE_TAP and not SP.super then
				SP.lastDown = 0
				speedBurst()
			else
				SP.lastDown = now
				soundOnce("whoosh", 0.5, 1)
			end
		end
		SP.prevHeld = shiftHeld
		if SP.super then
			if shiftHeld then
				SP.relT = nil
			else
				SP.relT = SP.relT or now
				if now - SP.relT > 0.12 then
					SP.super = false
				end
			end
		end
		SP.held = shiftHeld
		shiftBlock(true)
		pcall(function()
			UserInputService.MouseIconEnabled = true
		end)

		local want = SP.super and 1 or (shiftHeld and 0.6 or 0)
		SP.fx = SP.fx + (want - SP.fx) * 0.18
		if SP.fx > 0.02 then
			pcall(speedFxBuild)
			local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			local half = viewport.Magnitude / 2
			for _, line in ipairs(SP.lines or {}) do
				line.ph = (line.ph + (SP.super and 0.045 or 0.022)) % 1
				local radius = half * (0.3 + 0.7 * line.ph)
				line.f.Position = UDim2.fromOffset(viewport.X / 2 + math.cos(line.a) * radius, viewport.Y / 2 + math.sin(line.a) * radius)
				line.f.Size = UDim2.fromOffset(3, 30 + 90 * line.ph * (SP.super and 1.6 or 1))
				line.f.BackgroundTransparency = 1 - (0.75 * SP.fx) * math.sin(math.pi * line.ph)
			end
			for _, edge in ipairs(SP.edges or {}) do
				edge.BackgroundTransparency = 1 - 0.55 * SP.fx
			end
			for _, star in ipairs(SP.stars or {}) do
				star.ph = (star.ph + 0.012 * (SP.super and 2.2 or 1)) % 1
				local radius = half * (0.15 + 0.85 * star.ph)
				star.f.Position = UDim2.fromOffset(viewport.X / 2 + math.cos(star.a) * radius, viewport.Y / 2 + math.sin(star.a) * radius)
				star.f.BackgroundTransparency = 1 - 0.8 * SP.fx * math.sin(math.pi * star.ph)
			end
		elseif SP.lines then
			for _, line in ipairs(SP.lines) do
				line.f.BackgroundTransparency = 1
			end
			for _, edge in ipairs(SP.edges or {}) do
				edge.BackgroundTransparency = 1
			end
			for _, star in ipairs(SP.stars or {}) do
				star.f.BackgroundTransparency = 1
			end
		end
		if SP.cc and SP.cc.Parent then
			SP.cc.TintColor = Color3.new(1 - 0.05 * SP.fx, 1 - 0.04 * SP.fx, 1)
			SP.cc.Saturation = -0.4 * SP.fx
			SP.cc.Contrast = 0.12 * SP.fx
			SP.bloom.Intensity = 0.7 * SP.fx
			SP.blur.Size = (SP.super and 7 or 2) * SP.fx
		end
		local _, humanoid = parts()
		if humanoid then
			if SP.super then
				if humanoid.MoveDirection.Magnitude < 0.1 then
					SP.stillT = SP.stillT or now
					if now - SP.stillT > 0.5 then
						SP.super = false
					end
				else
					SP.stillT = nil
				end
			end
			local multiplier = SP.super and 3 or (shiftHeld and 1.7 or 1)
			if wsHum ~= humanoid then
				wsHum, wsBase = humanoid, humanoid.WalkSpeed
			end
			humanoid.WalkSpeed = SP.super and (FLY_V * 3.5) or (WALK_V * multiplier)

			pcall(function()
				local animator = humanoid:FindFirstChildOfClass("Animator")
				if animator and (SP.super or SP.slowOn) then
					for _, playing in ipairs(animator:GetPlayingAnimationTracks()) do
						playing:AdjustSpeed(SP.super and 0.2 or 1)
					end
					SP.slowOn = SP.super
				end
			end)
			pcall(speedDust, humanoid, shiftHeld or SP.super, SP.super)

			-- passos acelerados enquanto corre
			local moving = humanoid.MoveDirection.Magnitude > 0.1
			local stepGoal = moving and (SP.super and 0.5 or (shiftHeld and 0.4 or 0.22)) or 0
			loopFade("steps", "passos", stepGoal, SP.super and 1.6 or (shiftHeld and 1.2 or 0.95), dt)
		end
	end))

	-- ---------- liga / desliga ----------
	featureApi.setFly = function(value)
		on.fly = value
		if value and surfaces.isWall() and surfaces.wallOff then
			surfaces.wallOff()
		end
		if value and on.speed then
			speedFxStop()
		end
		if not value then
			flyClean()
		end
	end
	featureApi.setSpeed = function(value)
		on.speed = value
		if not value then
			speedFxStop()
			local _, humanoid = parts()
			if humanoid and wsHum == humanoid and wsBase then
				humanoid.WalkSpeed = wsBase
			end
			wsHum, wsBase = nil, nil
		end
	end

	-- ---------- superfícies: Noclip, andar em qualquer superfície, no ar e na água ----------
	-- (mesma lógica do Lua UI, na paleta do Park Voice)
	do
		local Workspace = workspace
		local SP = {
			on = false,
			up = Vector3.new(0, 1, 0),
			vis = Vector3.new(0, 1, 0),
			face = Vector3.new(0, 0, -1),
			vvel = Vector3.new(),
			detach = 0,
			snap = nil,
			snapT = 0,
			bv = nil,
			bg = nil,
			tracks = {},
			cur = nil,
			rp = nil,
			rpT = 0,
			pending = false,
		}
		local yAxis = Vector3.new(0, 1, 0)
		local noclipOn, airOn, waterOn = false, false, false

		local function unitOr(v, fallback)
			if v.Magnitude < 0.001 then
				return fallback
			end
			return v.Unit
		end

		-- vetor de movimento (PlayerModule quando existe; senão WASD)
		local controls = nil
		pcall(function()
			local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
			local module = scripts and scripts:FindFirstChild("PlayerModule")
			if module then
				controls = require(module):GetControls()
			end
		end)
		local function moveVec()
			if controls then
				local ok, v = pcall(function()
					return controls:GetMoveVector()
				end)
				if ok and typeof(v) == "Vector3" then
					return v
				end
			end
			local v = Vector3.new(axis(K.D, K.A), 0, axis(K.S, K.W))
			if v.Magnitude > 1 then
				return v.Unit
			end
			return v
		end

		-- ---------- Noclip ----------
		local saved = setmetatable({}, { __mode = "k" })
		local cache, cacheChar, cacheT = {}, nil, 0
		local function noclipRestore()
			for part in pairs(saved) do
				if part.Parent then
					pcall(function()
						part.CanCollide = true
					end)
				end
			end
			saved = setmetatable({}, { __mode = "k" })
		end
		track(RunService.Stepped:Connect(function()
			local character = LocalPlayer.Character
			if not (noclipOn and character) then
				return
			end
			local now = os.clock()
			if character ~= cacheChar or now - cacheT > 1 then
				cacheChar, cacheT, cache = character, now, {}
				for _, part in ipairs(character:GetDescendants()) do
					if part:IsA("BasePart") then
						cache[#cache + 1] = part
					end
				end
			end
			for _, part in ipairs(cache) do
				if part.Parent and part.CanCollide then
					saved[part] = true
					part.CanCollide = false
				end
			end
		end))

		-- ---------- andar em qualquer superfície ----------
		local function spParams()
			if SP.rp and os.clock() < SP.rpT then
				return SP.rp
			end
			local list = {}
			for _, player in ipairs(Players:GetPlayers()) do
				if player.Character then
					list[#list + 1] = player.Character
				end
			end
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = list
			rp.IgnoreWater = true
			pcall(function()
				rp.RespectCanCollide = true
			end)
			SP.rp, SP.rpT = rp, os.clock() + 0.5
			return rp
		end

		local function spMovers(root)
			if not SP.bv or not SP.bv.Parent then
				SP.bv = create("BodyVelocity", {
					Name = "PVSpiderBV",
					MaxForce = Vector3.new(math.huge, math.huge, math.huge),
					P = 20000,
					Velocity = Vector3.new(),
				})
				SP.bv.Parent = root
			end
			if not SP.bg or not SP.bg.Parent then
				SP.bg = create("BodyGyro", {
					Name = "PVSpiderBG",
					MaxTorque = Vector3.new(math.huge, math.huge, math.huge),
					P = 20000,
					D = 800,
					CFrame = root.CFrame,
				})
				SP.bg.Parent = root
			end
		end

		local function spTracks(humanoid, character)
			SP.tracks, SP.cur = {}, nil
			pcall(function()
				local animator = humanoid:FindFirstChildOfClass("Animator")
				if not animator then
					animator = create("Animator", {})
					animator.Parent = humanoid
				end
				local animate = character:FindFirstChild("Animate")
				local function make(folder, key, fallback)
					local f = animate and animate:FindFirstChild(folder)
					local a = f and (f:FindFirstChild(key) or f:FindFirstChildOfClass("Animation"))
					if not (a and a:IsA("Animation")) and fallback then
						a = create("Animation", { AnimationId = fallback })
					end
					if a and a:IsA("Animation") then
						local t = animator:LoadAnimation(a)
						t.Priority = Enum.AnimationPriority.Action
						t.Looped = true
						return t
					end
				end
				local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
				SP.tracks.walk = make("walk", "WalkAnim", r15 and "rbxassetid://507777826" or "rbxassetid://180426354")
				SP.tracks.idle = make("idle", "Animation1", r15 and "rbxassetid://507766388" or "rbxassetid://180435571")
			end)
		end

		local function spAnim(name)
			if SP.cur == name then
				return
			end
			SP.cur = name
			for key, t in pairs(SP.tracks) do
				pcall(function()
					if key == name then
						if not t.IsPlaying then
							t:Play(0.15)
						end
					else
						t:Stop(0.15)
					end
				end)
			end
		end

		local function spInput(camera, up, typing)
			if typing then
				return Vector3.new()
			end
			local mv = moveVec()
			local x, z = mv.X, -mv.Z
			if math.abs(x) < 0.05 and math.abs(z) < 0.05 then
				return Vector3.new()
			end
			local cf = camera.CFrame
			local look, right = cf.LookVector, cf.RightVector
			local f = look - up * look:Dot(up)
			if f.Magnitude < 0.25 then
				local cu = cf.UpVector
				f = cu - up * cu:Dot(up)
			end
			local r = right - up * right:Dot(up)
			f = unitOr(f, Vector3.new())
			r = unitOr(r, Vector3.new())
			return unitOr(f * z + r * x, Vector3.new())
		end

		local function stopSpider()
			for _, t in pairs(SP.tracks) do
				pcall(function()
					t:Stop(0.1)
				end)
			end
			SP.tracks, SP.cur = {}, nil
			if SP.bv then
				pcall(function()
					SP.bv:Destroy()
				end)
				SP.bv = nil
			end
			if SP.bg then
				pcall(function()
					SP.bg:Destroy()
				end)
				SP.bg = nil
			end
			SP.snap = nil
			local _, humanoid, root = parts()
			if humanoid then
				pcall(function()
					humanoid.PlatformStand = false
				end)
			end
			if root then
				pcall(function()
					local lv = root.CFrame.LookVector
					local flat = Vector3.new(lv.X, 0, lv.Z)
					if flat.Magnitude < 0.05 then
						flat = Vector3.new(0, 0, -1)
					end
					root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
					root.AssemblyLinearVelocity = Vector3.new()
					root.AssemblyAngularVelocity = Vector3.new()
				end)
			end
			if humanoid then
				pcall(function()
					humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
				end)
			end
		end

		local function startSpider()
			local character, humanoid, root = parts()
			if not (character and root and humanoid) or humanoid.Health <= 0 then
				return false
			end
			SP.up, SP.vis, SP.vvel, SP.detach, SP.snap = yAxis, yAxis, Vector3.new(), 0, nil
			local lv = root.CFrame.LookVector
			local flat = Vector3.new(lv.X, 0, lv.Z)
			SP.face = (flat.Magnitude > 0.05) and flat.Unit or Vector3.new(0, 0, -1)
			humanoid.PlatformStand = true
			spMovers(root)
			spTracks(humanoid, character)
			return true
		end

		local function spStep(dt)
			local _, humanoid, root = parts()
			local camera = Workspace.CurrentCamera
			if not (root and humanoid and camera) or humanoid.Health <= 0 then
				return
			end
			spMovers(root)
			if not humanoid.PlatformStand then
				humanoid.PlatformStand = true
			end

			local speed = humanoid.WalkSpeed
			local typing = UserInputService:GetFocusedTextBox() ~= nil
			local origin = root.Position
			local off = root.Size.Y / 2 + ((humanoid.RigType == Enum.HumanoidRigType.R15) and humanoid.HipHeight or 2)
			local rp = spParams()
			local up = SP.up
			local moveDir = spInput(camera, up, typing)
			local now = os.clock()
			local detached = now < SP.detach
			local attached, snapping = false, false
			local vel = Vector3.new()

			if SP.snap then
				local d = SP.snap - origin
				if detached or now > SP.snapT or d.Magnitude < 0.4 then
					SP.snap = nil
				else
					snapping, attached = true, true
					moveDir = Vector3.new()
					vel = d.Unit * math.min(d.Magnitude * 14, 40)
					SP.vvel = Vector3.new()
				end
			end

			if not detached and not snapping then
				if moveDir.Magnitude > 0 then
					local fh = Workspace:Raycast(origin, moveDir * (off + 0.3), rp)
					if fh and fh.Normal:Dot(up) < 0.75 then
						up = fh.Normal
						SP.up = up
						moveDir = spInput(camera, up, typing)
					end
				end
				local hit = Workspace:Raycast(origin, -up * (off + 2), rp)
				local wrapped = false
				if not hit and moveDir.Magnitude > 0 then
					local h2 = Workspace:Raycast(origin - up * (off + 0.6), -moveDir * (off + 0.5), rp)
					if h2 and h2.Normal:Dot(up) < 0.75 then
						hit, wrapped = h2, true
					end
				end
				if hit and wrapped then
					SP.up = hit.Normal
					SP.snap = hit.Position + hit.Normal * off
					SP.snapT = now + 0.3
					local d = SP.snap - origin
					moveDir = Vector3.new()
					vel = (d.Magnitude > 0.001) and (d.Unit * math.min(d.Magnitude * 14, 40)) or Vector3.new()
					SP.vvel = Vector3.new()
					attached = true
				elseif hit then
					SP.up = unitOr(up:Lerp(hit.Normal, math.clamp(dt * 20, 0, 1)), hit.Normal)
					up = SP.up
					moveDir = spInput(camera, up, typing)
					local hh = (origin - hit.Position):Dot(up)
					local stick = -up * math.clamp((hh - off) * 12, -35, 35)
					vel = moveDir * speed + stick
					SP.vvel = Vector3.new()
					attached = true
				end
			end

			if not attached then
				SP.vvel = SP.vvel + Vector3.new(0, -Workspace.Gravity * dt, 0)
				if SP.vvel.Magnitude > 250 then
					SP.vvel = SP.vvel.Unit * 250
				end
				SP.up = unitOr(SP.up:Lerp(yAxis, math.clamp(dt * 5, 0, 1)), yAxis)
				moveDir = spInput(camera, SP.up, typing)
				vel = moveDir * (speed * 0.6) + SP.vvel
			end

			SP.vis = unitOr(SP.vis:Lerp(SP.up, math.clamp(dt * 12, 0, 1)), SP.up)
			local vis = SP.vis
			local face = (moveDir.Magnitude > 0) and moveDir or SP.face
			face = face - vis * face:Dot(vis)
			if face.Magnitude < 0.05 then
				local ref2 = (math.abs(vis.Y) < 0.9) and yAxis or Vector3.new(1, 0, 0)
				face = ref2 - vis * ref2:Dot(vis)
			end
			face = face.Unit
			SP.face = face
			local back = -face
			SP.bg.CFrame = CFrame.fromMatrix(origin, vis:Cross(back), vis, back)
			SP.bv.Velocity = vel

			local walking = attached and moveDir.Magnitude > 0
			spAnim(walking and "walk" or "idle")
			if walking and SP.tracks.walk then
				pcall(function()
					SP.tracks.walk:AdjustSpeed(math.clamp(speed / 16, 0.5, 3))
				end)
			end
		end

		track(RunService.Heartbeat:Connect(function(dt)
			if not SP.on or on.fly then
				return
			end
			if SP.pending then
				-- depois de respawn: espera o novo corpo existir
				local _, humanoid, root = parts()
				if not (humanoid and root) then
					return
				end
				SP.pending = false
				if not startSpider() then
					SP.on = false
					if surfaces.wallOff then
						surfaces.wallOff()
					end
					return
				end
			end
			pcall(spStep, dt)
		end))

		-- pular solta da parede por um instante
		track(UserInputService.JumpRequest:Connect(function()
			if SP.on and not SP.pending then
				local now = os.clock()
				if now >= SP.detach then
					SP.detach = now + 0.25
					SP.vvel = SP.up * 50
				end
			end
		end))

		-- ---------- andar no ar ----------
		local airPart, airY, airJumpT
		local function airClean()
			if airPart then
				airPart:Destroy()
				airPart = nil
			end
			airY, airJumpT = nil, nil
		end
		local function feetOffset(humanoid, root)
			return humanoid.RigType == Enum.HumanoidRigType.R6 and 3 or (humanoid.HipHeight + root.Size.Y / 2)
		end
		track(RunService.Heartbeat:Connect(function(dt)
			if not airOn then
				return
			end
			local _, humanoid, root = parts()
			if not (humanoid and root) then
				return
			end
			local feet = feetOffset(humanoid, root)
			if not airPart or not airPart.Parent then
				airPart = create("Part", {
					Name = "PVAirPlatform",
					Anchored = true,
					CanCollide = true,
					Transparency = 1,
					Size = Vector3.new(7, 1, 7),
				})
				airPart.Parent = Workspace
				airY = root.Position.Y - feet - 0.5
			end
			local footY = root.Position.Y - feet
			if UserInputService:IsKeyDown(K.LeftControl) and not UserInputService:GetFocusedTextBox() then
				airY = math.max(airY - 24 * dt, footY - 0.5 - 12)
				airJumpT = nil
			elseif airJumpT then
				if os.clock() - airJumpT > 1.6 then
					airJumpT = nil
				elseif footY > airY + 1.2 and root.AssemblyLinearVelocity.Y <= 1 then
					airY = footY - 0.5
					airJumpT = nil
				end
			end
			airPart.CFrame = CFrame.new(root.Position.X, airY, root.Position.Z)
		end))
		track(UserInputService.JumpRequest:Connect(function()
			if airOn and airY and not SP.on then
				airJumpT = os.clock()
			end
		end))

		-- ---------- andar na água ----------
		local waterPart
		local waterRP = RaycastParams.new()
		waterRP.FilterType = Enum.RaycastFilterType.Exclude
		waterRP.IgnoreWater = false
		local function waterClean()
			if waterPart then
				waterPart:Destroy()
				waterPart = nil
			end
		end
		track(RunService.Heartbeat:Connect(function()
			if not waterOn then
				return
			end
			local character, humanoid, root = parts()
			if not (character and humanoid and root) then
				return
			end
			waterRP.FilterDescendantsInstances = waterPart and { character, waterPart } or { character }
			local footY = root.Position.Y - feetOffset(humanoid, root)
			local hit = Workspace:Raycast(root.Position + Vector3.new(0, 4, 0), Vector3.new(0, -300, 0), waterRP)
			local isWater = hit
				and (hit.Material == Enum.Material.Water or (hit.Instance and hit.Instance.Name:lower():find("water") ~= nil))
			if isWater and footY >= hit.Position.Y - 1.5 then
				if not waterPart or not waterPart.Parent then
					waterPart = create("Part", {
						Name = "PVWaterPlatform",
						Anchored = true,
						CanCollide = true,
						Transparency = 1,
						Size = Vector3.new(8, 1, 8),
					})
					waterPart.Parent = Workspace
				end
				waterPart.CFrame = CFrame.new(root.Position.X, hit.Position.Y - 0.5, root.Position.Z)
			elseif waterPart then
				waterPart.CFrame = CFrame.new(root.Position.X, -1e4, root.Position.Z)
			end

			if
				humanoid:GetState() == Enum.HumanoidStateType.Swimming
				and UserInputService:IsKeyDown(K.Space)
				and not UserInputService:GetFocusedTextBox()
			then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, 45, v.Z)
			end
		end))

		-- ---------- respawn ----------
		track(LocalPlayer.CharacterAdded:Connect(function()
			pcall(airClean)
			waterPart = nil
			if SP.on then
				SP.bv, SP.bg, SP.tracks, SP.cur, SP.snap = nil, nil, {}, nil, nil
				SP.pending = true
			end
		end))

		-- ---------- teleporte no clique (Ctrl + clique) ----------
		local ctpOn = false
		local ctpRP = RaycastParams.new()
		ctpRP.FilterType = Enum.RaycastFilterType.Exclude
		track(UserInputService.InputBegan:Connect(function(input, processed)
			if processed or not ctpOn or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			if not (UserInputService:IsKeyDown(K.LeftControl) or UserInputService:IsKeyDown(K.RightControl)) then
				return
			end
			local location = UserInputService:GetMouseLocation()
			-- clique dentro do painel aberto não teleporta
			if window.Visible then
				local p0, sz = window.AbsolutePosition, window.AbsoluteSize
				if location.X >= p0.X and location.X <= p0.X + sz.X and location.Y >= p0.Y and location.Y <= p0.Y + sz.Y then
					return
				end
			end
			local character, humanoid, root = parts()
			local camera = Workspace.CurrentCamera
			if not (character and humanoid and root and camera) then
				return
			end
			local ray = camera:ViewportPointToRay(location.X, location.Y)
			local filter = { character }
			if airPart then
				filter[#filter + 1] = airPart
			end
			if waterPart then
				filter[#filter + 1] = waterPart
			end
			ctpRP.FilterDescendantsInstances = filter
			local hit = Workspace:Raycast(ray.Origin, ray.Direction * 5000, ctpRP)
			if not hit then
				return
			end
			local lv = root.CFrame.LookVector
			local flat = Vector3.new(lv.X, 0, lv.Z)
			if flat.Magnitude < 0.05 then
				flat = Vector3.new(0, 0, -1)
			end
			local target = hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 1, 0)
			root.CFrame = CFrame.lookAt(target, target + flat.Unit)
			root.AssemblyLinearVelocity = Vector3.new()
			SP.vvel = Vector3.new()
			SP.snap = nil
		end))

		-- ---------- câmera infinita (zoom sem limite) ----------
		local zoomOn, zoomBase = false, nil
		local function zoomRestore()
			if zoomBase then
				LocalPlayer.CameraMaxZoomDistance = zoomBase[1]
				LocalPlayer.CameraMinZoomDistance = zoomBase[2]
				zoomBase = nil
			end
		end
		track(RunService.Heartbeat:Connect(function()
			if zoomOn then
				LocalPlayer.CameraMaxZoomDistance = 1e6
				LocalPlayer.CameraMinZoomDistance = 0
			end
		end))

		-- ---------- liga / desliga ----------
		surfaces.setNoclip = function(value)
			noclipOn = value
			if not value then
				noclipRestore()
			end
		end
		surfaces.setWall = function(value)
			if value then
				if on.fly and featureApi.flyToggle then
					featureApi.flyToggle(false)
				end
				if not startSpider() then
					if surfaces.wallOff then
						surfaces.wallOff()
					end
					return
				end
				SP.on, SP.pending = true, false
			elseif SP.on then
				SP.on, SP.pending = false, false
				stopSpider()
			end
		end
		-- ---------- Ponto de spawn (ao morrer, nasce de novo no mesmo lugar) ----------
		-- O tempo de respawn é do jogo e não dá para pular pelo cliente; o que este toggle faz é
		-- levar o personagem novo para onde o anterior estava logo antes de morrer.
		local spawnOn = false
		local spawnCf = nil -- último CFrame com o personagem vivo
		local spawnBusy = false
		track(RunService.Heartbeat:Connect(function()
			if not spawnOn or spawnBusy then
				return
			end
			local character = LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				spawnCf = root.CFrame
			end
		end))
		track(LocalPlayer.CharacterAdded:Connect(function(character)
			if not spawnOn or not spawnCf then
				return
			end
			local target = spawnCf
			spawnBusy = true
			task.spawn(function()
				local root = character:WaitForChild("HumanoidRootPart", 5)
				if root then
					-- o jogo pode recolocar no spawn dele logo depois; reaplica por ~1 s
					for _ = 1, 10 do
						if not (spawnOn and root.Parent) then
							break
						end
						root.CFrame = target
						task.wait(0.1)
					end
				end
				spawnBusy = false
			end)
		end))
		surfaces.setSpawn = function(value)
			spawnOn = value
			if not value then
				spawnCf = nil
			end
		end

		-- ---------- Tropeçar (derruba o personagem; ao desligar ele levanta) ----------
		local tripOn = false
		local function tripRelease()
			local character = LocalPlayer.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Parent then
				hum.PlatformStand = false
				pcall(function()
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				end)
			end
		end
		track(RunService.Heartbeat:Connect(function()
			if not tripOn then
				return
			end
			local character = LocalPlayer.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and not hum.PlatformStand then
				hum.PlatformStand = true
			end
		end))
		surfaces.setTrip = function(value)
			tripOn = value
			local character = LocalPlayer.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not (hum and root) then
				return
			end
			if value then
				pcall(function()
					hum:ChangeState(Enum.HumanoidStateType.FallingDown)
				end)
				hum.PlatformStand = true
				-- empurrãozinho para frente, como quem tropeça andando
				root.AssemblyLinearVelocity = root.CFrame.LookVector * 22 + Vector3.new(0, 8, 0)
				root.AssemblyAngularVelocity = root.CFrame.RightVector * 6
			else
				tripRelease()
			end
		end

		-- ---------- Auto Orquestra (toca a sua parte da orquestra) ----------
		-- A pista da orquestra (ReplicatedStorage.Orchestra.Highway) é um objeto local; achado via getgc.
		-- Chama direto o _press/_release da pista na hora de cada nota: não depende das teclas A S J K L, de toque nem de menu aberto.
		-- Não testado no jogo.
		local orqOn = false
		local orqHw, orqLast, orqCursor = nil, 0, 1
		local orqRel = {}
		local function orqIsHighway(t)
			local ok, res = pcall(function()
				if type(rawget(t, "chart")) ~= "table" or type(rawget(t, "active")) ~= "table" or type(rawget(t, "lanes")) ~= "table" or type(rawget(t, "inputs")) ~= "table" or type(rawget(t, "sampleAt")) ~= "number" or type(rawget(t, "time")) ~= "number" then
					return false
				end
				local mt = getmetatable(t)
				local idx = type(mt) == "table" and rawget(mt, "__index")
				return type(idx) == "table" and type(rawget(idx, "_press")) == "function" and type(rawget(idx, "_release")) == "function"
			end)
			return ok and res == true
		end
		local function orqFind()
			if type(getgc) ~= "function" then
				return nil
			end
			local ok, all = pcall(getgc, true)
			if ok and type(all) == "table" then
				for _, t in ipairs(all) do
					if type(t) == "table" and orqIsHighway(t) and not rawget(t, "dead") and not rawget(t, "finished") then
						return t
					end
				end
			end
			-- plano B: a pista fica guardada como upvalue dos eventos de input dela
			if type(getconnections) == "function" and type(getupvalues) == "function" then
				for _, sig in ipairs({ UserInputService.InputBegan, UserInputService.InputEnded }) do
					local okc, conns = pcall(getconnections, sig)
					if okc and type(conns) == "table" then
						for _, c in ipairs(conns) do
							local fn = c.Function
							if type(fn) == "function" then
								local oku, ups = pcall(getupvalues, fn)
								if oku and type(ups) == "table" then
									for _, u in pairs(ups) do
										if type(u) == "table" and orqIsHighway(u) and not rawget(u, "dead") and not rawget(u, "finished") then
											return u
										end
									end
								end
							end
						end
					end
				end
			end
			return nil
		end
		local function orqLetGo(h)
			for lane in pairs(orqRel) do
				orqRel[lane] = nil
				if h then
					pcall(h._release, h, lane)
				end
			end
		end
		track(RunService.Heartbeat:Connect(function()
			if not orqOn then
				return
			end
			local h = orqHw
			if not h or rawget(h, "dead") or rawget(h, "finished") then
				if h then
					orqLetGo(nil)
					orqHw, orqCursor = nil, 1
				end
				if os.clock() - orqLast < 2 then
					return
				end
				orqLast = os.clock()
				h = orqFind()
				if not h then
					return
				end
				orqHw, orqCursor = h, 1
			end
			local now = h.time + math.max(0, os.clock() - h.sampleAt)
			for lane, at in pairs(orqRel) do
				if now >= at then
					orqRel[lane] = nil
					pcall(h._release, h, lane)
				end
			end
			local chart = h.chart
			while chart[orqCursor] and (chart[orqCursor].done or chart[orqCursor].quality ~= nil or chart[orqCursor].t < now - 0.15) do
				orqCursor = orqCursor + 1
			end
			local i = orqCursor
			while chart[i] and chart[i].t - now <= 0.006 do
				local n = chart[i]
				local lane = n.lane
				if not n.done and n.quality == nil and type(lane) == "number" and h.lanes[lane] and not orqRel[lane] then
					local ln = h.lanes[lane]
					if ln.down then
						pcall(h._release, h, lane)
					end
					pcall(h._press, h, lane)
					orqRel[lane] = (n.stop and n.stop > n.t) and n.stop or (now + 0.04)
				end
				i = i + 1
			end
		end))
		surfaces.setOrquestra = function(value)
			orqOn = value
			if not value then
				orqLetGo(orqHw)
				orqHw, orqCursor = nil, 1
			end
		end

		-- ---------- Auto Esportes (ilha de esportes: Futebol, Basquete, Vôlei, Queimada, Altinha) ----------
		-- Usa o estado do próprio cliente (IslandSports: modo, fase, self, players, bolas, status, restart) e o remote
		-- IslandSports.Control ("hold", "act", "cancel"), como o cliente do jogo faz. Alcances, lado do gol e algumas forças são
		-- ESTIMATIVAS não calibradas no jogo (tabela ESP). A barra de força do jogo tem faixa verde em 0.66-0.82. Não testado.
		;(function()
		local espOn = false
		local espS, espScan = nil, 0
		local espCharge = nil -- { at, power }
		local espTap = {}
		local ESP = {
			reach = 6.5, -- distância (studs) para agir sobre a bola
			chargeTime = 0.9, -- o cliente usa tempo segurado / 0.9 como força (0..1)
			shootFootball = 26, -- distância horizontal ao gol para chutar
			shootBasket = 14, -- distância à cesta para arremessar
			shotPower = 0.74, -- dentro da faixa verde (0.66-0.82)
			powerDodge = 0.74,
			powerVolley = 0.3,
			powerServe = 0.75,
			powerAltinha = 0.3,
			powerPass = 0.35,
			tapGap = 0.4,
			tp = true, -- teleporta para a bola / o ponto de contato (todos os esportes)
			log = {},
		}
		function ESP.note() end
		local function espControl()
			local f = game:GetService("ReplicatedStorage"):FindFirstChild("IslandSports")
			return f and f:FindFirstChild("Control")
		end
		local function espIsState(t)
			local ok, res = pcall(function()
				return type(rawget(t, "mode")) == "string" and type(rawget(t, "phase")) == "string" and type(rawget(t, "players")) == "table" and type(rawget(t, "samples")) == "table" and type(rawget(t, "balls")) == "table" and type(rawget(t, "self")) == "table"
			end)
			return ok and res == true
		end
		local function espFresh(t)
			local sm = t.samples
			local last = sm and sm[#sm]
			return last and type(last.at) == "number" and os.clock() - last.at < 0.6
		end
		local function espFind()
			if type(getgc) ~= "function" then
				return nil
			end
			local ok, all = pcall(getgc, true)
			if not ok or type(all) ~= "table" then
				return nil
			end
			local best, bestAt = nil, -1
			for _, t in ipairs(all) do
				if type(t) == "table" and espIsState(t) and rawget(t.self, "id") == LocalPlayer.UserId then
					local sm = t.samples
					local at = sm[#sm] and sm[#sm].at or 0
					if at > bestAt then
						best, bestAt = t, at
					end
				end
			end
			return best
		end
		local function espRoot(id)
			local plr = Players:GetPlayerByUserId(id)
			local c = plr and plr.Character
			return c and c:FindFirstChild("HumanoidRootPart")
		end
		local function espFlat(a, b)
			return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
		end
		local function espFire(ctrl, kind, aim, power)
			ESP.note(string.format("act %s p=%.2f aim=(%.2f,%.2f,%.2f)", tostring(kind), power or 0, aim and aim.X or 0, aim and aim.Y or 0, aim and aim.Z or 0))
			pcall(ctrl.FireServer, ctrl, "act", kind, aim, power or 0, nil)
		end
		-- segura o botão principal e solta com a força pedida (como o cliente faz)
		local function espPrimary(ctrl, aim, power)
			local now = os.clock()
			if not espCharge then
				if now - (espTap.primary or 0) < ESP.tapGap then
					return
				end
				espCharge = { at = now, power = power }
				ESP.note("hold")
				pcall(ctrl.FireServer, ctrl, "hold")
				return
			end
			if now - espCharge.at >= espCharge.power * ESP.chargeTime then
				local p = math.clamp((now - espCharge.at) / ESP.chargeTime, 0, 1)
				espCharge = nil
				espTap.primary = now
				espFire(ctrl, "primary", aim, p)
			end
		end
		-- vôlei: começa a segurar quando a bola se aproxima e solta só quando ela está ao alcance
		local function espCharged(ctrl, aim, power, approach, ready)
			local now = os.clock()
			if not espCharge then
				if approach and now - (espTap.primary or 0) >= ESP.tapGap then
					espCharge = { at = now, power = power }
					pcall(ctrl.FireServer, ctrl, "hold")
				end
				return
			end
			if ready and now - espCharge.at >= power * ESP.chargeTime then
				local p = math.clamp((now - espCharge.at) / ESP.chargeTime, 0, 1)
				espCharge = nil
				espTap.primary = now
				espTap.bump = now
				espFire(ctrl, "primary", aim, p)
			elseif now - espCharge.at > 2.5 then
				espCharge = nil
				pcall(ctrl.FireServer, ctrl, "cancel")
			end
		end
		local function espCancel(ctrl)
			if espCharge then
				espCharge = nil
				pcall(ctrl.FireServer, ctrl, "cancel")
			end
		end
		-- Altura de contato (relativa ao root) de cada toque, tirada de Motion.incoming; gravidade de Visuals/IslandSports
		local ESP_CONTACT = {
			Volleyball = { primary = 0.15, secondary = 2.55, skill = 3.1, defend = -1.35 },
			Altinha = { primary = -1.28, secondary = -1.17, skill = 2.55, defend = 1.05 },
		}
		local ESP_G = { Volleyball = 38, Altinha = 40 }
		local ESP_HIT = 4.3 -- alcance horizontal no momento do contato (Motion usa 4.5 * escala + 1)
		-- quando (t) e onde (pos) a bola passa pela altura de contato, descendo; nil se já passou
		local function espPlan(mode, kind, ball, rp, court)
			local h = ESP_CONTACT[mode] and ESP_CONTACT[mode][kind]
			local g = ESP_G[mode]
			if not h or not g then
				return nil
			end
			local vel = ball.vel
			local vy = vel and vel.Y or 0
			local yT = math.max(rp.Y + h, court.floor + court.radius)
			local a, b, c = g / 2, -vy, yT - ball.pos.Y
			local disc = b * b - 4 * a * c
			if disc < 0 then
				return nil
			end
			local t = (-b + math.sqrt(disc)) / (2 * a)
			if t < -0.05 then
				return nil
			end
			t = math.max(t, 0)
			local vx, vz = vel and vel.X or 0, vel and vel.Z or 0
			return t, Vector3.new(ball.pos.X + vx * t, yT, ball.pos.Z + vz * t)
		end
		-- leva o personagem para o ponto de contato, olhando para a direção pedida
		function ESP.snap(root, cp, face)
			local pos = Vector3.new(cp.X, root.Position.Y, cp.Z)
			local look = Vector3.new(face.X, pos.Y, face.Z)
			if (look - pos).Magnitude < 0.1 then
				look = pos + Vector3.new(1, 0, 0)
			end
			root.CFrame = CFrame.lookAt(pos, look)
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
		end
		local function espTapAct(ctrl, key, kind, aim)
			local now = os.clock()
			if now - (espTap[key] or 0) > ESP.tapGap then
				espTap[key] = now
				espFire(ctrl, kind, aim, 0)
				return true
			end
			return false
		end
		local function espStep()
			if not espOn then
				return
			end
			local ctrl = espControl()
			if not ctrl then
				return
			end
			local S = espS
			if not S or not S.self or not espFresh(S) then
				if S then
					espCancel(ctrl)
				end
				espS = nil
				if os.clock() - espScan < 1 then
					return
				end
				espScan = os.clock()
				S = espFind()
				espS = S
				if not S then
					if os.clock() - (ESP.lastNone or 0) > 4 then
						ESP.lastNone = os.clock()
						ESP.note("sem estado do jogo (entre numa partida/treino)")
					end
					return
				end
			end
			local me = S.self
			if os.clock() - (ESP.lastInfo or 0) > 1.5 then
				ESP.lastInfo = os.clock()
				local b0 = S.balls and S.balls[1]
				ESP.note(string.format("estado mode=%s phase=%s status=%s team=%s hasBall=%s bola=%s", tostring(S.mode), tostring(S.phase), tostring(S.status), tostring(me.team), tostring(me.hasBall), b0 and b0.pos and string.format("(%.0f,%.0f,%.0f) dono=%s", b0.pos.X, b0.pos.Y, b0.pos.Z, tostring(b0.owner)) or "nenhuma"))
			end
			if S.phase ~= "Live" and S.phase ~= "Practice" then
				espCancel(ctrl)
				return
			end
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not root or not hum or hum.Health <= 0 or not S.court then
				return
			end
			local court, mode = S.court, S.mode
			local rp = root.Position
			local sgn = me.team == 1 and 1 or -1 -- time 1 joga do lado X menor (Courts.spawn/hold)
			local myId = LocalPlayer.UserId
			local now = os.clock()

			-- bola do jogo: o cliente usa balls[1]; senão a mais próxima
			local ball = S.balls[1]
			if not (type(ball) == "table" and ball.pos and not ball.dead) then
				ball = nil
				local bestD = math.huge
				for _, b in pairs(S.balls) do
					if type(b) == "table" and b.pos and not b.dead then
						local d = espFlat(b.pos, rp)
						if d < bestD then
							ball, bestD = b, d
						end
					end
				end
			end
			local bd = ball and espFlat(ball.pos, rp) or math.huge
			-- me.hasBall é atrasado/instável (log: ficava nil com a bola no pé e true com a bola longe):
			-- quem manda é o dono da bola
			local hasB = false
			if ball then
				if ball.owner == myId then
					hasB = true
				elseif (ball.owner == 0 or ball.owner == nil) and mode == "Volleyball" and S.serverId == myId and bd <= 4 then
					hasB = true -- saque: a bola ainda pode vir sem dono
				end
			end
			local bd = ball and espFlat(ball.pos, rp) or math.huge
			if now - (espTap.dbg or 0) > 1 then
				espTap.dbg = now
				ESP.note(string.format(
					"%s fase=%s status=%q time=%s bola=%s dist=%.1f rel=%.1f vy=%.1f dono=%s landing=%s eu(bola=%s goleiro=%s) tenho=%s",
					mode, tostring(S.phase), tostring(S.status), tostring(me.team), ball and "sim" or "nao",
					bd == math.huge and -1 or bd, ball and (ball.pos.Y - rp.Y) or 0, ball and ball.vel and ball.vel.Y or 0,
					ball and tostring(ball.owner) or "-", ball and tostring(ball.landing ~= nil) or "-", tostring(me.hasBall), tostring(me.keeper), tostring(hasB)
				))
			end
			local function goTo(pos)
				hum:MoveTo(Vector3.new(pos.X, rp.Y, pos.Z))
			end
			local function aimAt(pos, lift)
				local v = pos - rp
				if lift then
					v = Vector3.new(v.X, 0, v.Z)
					v = (v.Magnitude > 0.01 and v.Unit or Vector3.new(sgn, 0, 0)) + Vector3.new(0, lift, 0)
				end
				return v.Magnitude > 0.01 and v.Unit or Vector3.new(sgn, 0, 0)
			end
			local goalA = court.east
			local goalB = court.west
			local attackPos, ownGoal
			if goalA and goalB then
				attackPos = sgn == 1 and goalA or goalB
				ownGoal = sgn == 1 and goalB or goalA
			else
				attackPos = Vector3.new(court.center.X + sgn * court.halfX, court.center.Y + 1, court.center.Z)
				ownGoal = Vector3.new(court.center.X - sgn * court.halfX, court.center.Y + 1, court.center.Z)
			end
			local mates, foes = {}, {}
			local foeKeeperZ = nil
			for _, p in ipairs(S.players) do
				if p.id ~= myId then
					local r = espRoot(p.id)
					if r then
						local rec = { id = p.id, pos = r.Position, vel = r.AssemblyLinearVelocity, p = p }
						if p.team == me.team then
							mates[#mates + 1] = rec
						elseif p.team ~= 3 and (mode ~= "Dodgeball" or p.active) then
							foes[#foes + 1] = rec
							if p.keeper then
								foeKeeperZ = r.Position.Z
							end
						end
					end
				end
			end
			-- treino (time 3): os outros no treino não são companheiros, cada um joga por si
			if me.team == 3 or S.phase == "Practice" then
				mates = {}
			end
			-- bola parada no lugar por mais de 1.2 s: ninguém está jogando nela, então não cede a vez
			local stuck = false
			if ball then
				local st = ESP.still
				if not st or math.abs(st.x - ball.pos.X) > 0.6 or math.abs(st.z - ball.pos.Z) > 0.6 then
					ESP.still = { x = ball.pos.X, z = ball.pos.Z, at = now }
				elseif now - st.at > 1.2 then
					stuck = true
				end
			end
			local function nearestOf(list, from)
				local best, bdist = nil, math.huge
				for _, r in ipairs(list) do
					local d = espFlat(r.pos, from)
					if d < bdist then
						best, bdist = r, d
					end
				end
				return best, bdist
			end
			-- companheiro bem posicionado para passe: o mais perto do ataque, a 6-40 studs de você
			local function passTarget()
				local best, bestScore = nil, math.huge
				for _, r in ipairs(mates) do
					local d = espFlat(r.pos, rp)
					if d >= 6 and d <= 40 then
						local sc = espFlat(r.pos, attackPos)
						if sc < bestScore then
							best, bestScore = r, sc
						end
					end
				end
				return best
			end
			if espCharge and not hasB and (mode == "Football" or mode == "Basketball" or mode == "Dodgeball") then
				espCancel(ctrl)
			end

			-- ===== Queimada =====
			if mode == "Dodgeball" then
				if not (me.active or hasB) then
					espCancel(ctrl)
					return
				end
				if hasB then
					local target = nearestOf(foes, rp)
					if S.counter then
						-- contra-ataque depois de uma defesa perfeita ("Perfect! Throw now")
						if target then
							espFire(ctrl, "primary", aimAt(target.pos + target.vel * 0.15), 0.3)
						end
						return
					end
					if target then
						local dist = espFlat(target.pos, rp)
						local lead = target.pos + target.vel * math.clamp(dist / 70, 0, 0.5)
						espPrimary(ctrl, aimAt(lead), ESP.powerDodge)
					else
						-- treino sem adversário na lista (boneco): mira no meio do outro lado
						espPrimary(ctrl, aimAt(Vector3.new(court.center.X + sgn * court.halfX * 0.5, rp.Y, court.center.Z), 0.05), ESP.powerDodge)
					end
					return
				end
				espCancel(ctrl)
				-- bola vindo na sua direção: segurar (catch) quando estiver chegando
				if ball and ball.owner == 0 and ball.targetId == myId then
					local speed = math.max(ball.vel and ball.vel.Magnitude or 0, 1)
					local eta = (ball.pos - rp).Magnitude / speed
					if eta <= 0.32 or (ball.pos - rp).Magnitude < 7 then
						espTapAct(ctrl, "defend", "defend", aimAt(ball.pos))
					end
					return
				end
				-- pegar uma bola livre do seu lado; senão ficar no fundo da sua metade
				local freeBall, fd = nil, math.huge
				for _, b in pairs(S.balls) do
					if type(b) == "table" and b.pos and not b.dead and b.owner == 0 and (b.pos.X - court.center.X) * sgn < 0 then
						local d = espFlat(b.pos, rp)
						if d < fd then
							freeBall, fd = b, d
						end
					end
				end
				if freeBall then
					goTo(freeBall.pos)
					if ESP.tp and fd > 4 and now - (espTap.tp or 0) > 0.7 then
						espTap.tp = now
						ESP.snap(root, freeBall.pos, Vector3.new(court.center.X + sgn * 10, rp.Y, court.center.Z))
					end
				else
					goTo(Vector3.new(court.center.X - sgn * court.halfX * 0.7, rp.Y, rp.Z))
				end
				return
			end

			-- ===== Futebol: goleiro =====
			if mode == "Football" and me.keeper then
				local gx = ownGoal.X + sgn * 2.5
				local gz = court.center.Z
				if ball then
					gz = math.clamp(ball.pos.Z, court.center.Z - court.goalHalf + 1, court.center.Z + court.goalHalf - 1)
				end
				if hasB then
					espPrimary(ctrl, aimAt(Vector3.new(court.center.X, rp.Y, court.center.Z), 0.45), 0.7)
					return
				end
				espCancel(ctrl)
				goTo(Vector3.new(gx, rp.Y, gz))
				if ball and ball.vel and ball.vel.Magnitude > 12 and ball.vel.X * sgn < 0 and math.abs(ball.pos.X - ownGoal.X) < 20 then
					if now - (espTap.dive or 0) > 1.15 then
						espTap.dive = now
						espFire(ctrl, "defend", aimAt(ball.pos), 0)
					end
				end
				return
			end

			-- ===== Futebol e Basquete =====
			if mode == "Football" or mode == "Basketball" then
				-- bola parada no ar (na cesta depois do ponto): não persegue nem fica apertando botão
				if mode == "Basketball" and ball and ball.owner == 0 and (not ball.vel or ball.vel.Magnitude < 1) and ball.pos.Y - rp.Y > 4 then
					espCancel(ctrl)
					return
				end
				if hasB then
					local dgoal = espFlat(attackPos, rp)
					-- saída de bola / reposição: passe para um companheiro, ou chute para frente
					if S.restart then
						local mate = passTarget()
						if mate then
							espTapAct(ctrl, "pass", "secondary", aimAt(mate.pos))
						elseif mode == "Football" then
							espPrimary(ctrl, aimAt(attackPos, 0.15), 0.4)
						else
							espTapAct(ctrl, "pass", "secondary", aimAt(attackPos))
						end
						return
					end
					local foe, fdist = nearestOf(foes, rp)
					local range = mode == "Football" and ESP.shootFootball or ESP.shootBasket
					if dgoal <= range then
						local aim
						if mode == "Football" then
							-- cantos do gol, do lado oposto ao goleiro
							local side = court.center.Z
							if foeKeeperZ and foeKeeperZ > court.center.Z then
								side = court.center.Z - court.goalHalf * 0.6
							elseif foeKeeperZ then
								side = court.center.Z + court.goalHalf * 0.6
							end
							aim = aimAt(Vector3.new(attackPos.X, court.floor + 1.2, side))
						else
							aim = aimAt(attackPos + Vector3.new(0, 3, 0))
						end
						espPrimary(ctrl, aim, ESP.shotPower)
					elseif foe and fdist < 4 and passTarget() then
						espCancel(ctrl)
						espTapAct(ctrl, "pass", "secondary", aimAt(passTarget().pos))
					else
						espCancel(ctrl)
						goTo(attackPos)
						if ESP.tp and now - (espTap.tp or 0) > 0.9 then
							-- vai direto para a posição de arremesso / chute
							espTap.tp = now
							local dir = Vector3.new(rp.X - attackPos.X, 0, rp.Z - attackPos.Z)
							dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(-sgn, 0, 0)
							local spot = attackPos + dir * (range - 3)
							ESP.snap(root, spot, attackPos)
						end
					end
					return
				end
				espCancel(ctrl)
				if not ball then
					return
				end
				local holder = ball.owner ~= 0 and ball.owner or nil
				local holderIsMate = false
				if holder then
					for _, r in ipairs(mates) do
						if r.id == holder then
							holderIsMate = true
						end
					end
				end
				if holderIsMate then
					-- apoio: ficar à frente do companheiro que está com a bola, aberto pelo lado
					goTo(Vector3.new(ball.pos.X + sgn * 10, rp.Y, court.center.Z + (rp.Z >= ball.pos.Z and 8 or -8)))
					return
				end
				goTo(ball.pos)
				if ESP.tp and bd > 3 and not (holder and ball.owner == myId) and now - (espTap.tp or 0) > 0.7 then
					espTap.tp = now
					local back = Vector3.new(-sgn * 1.5, 0, 0)
					ESP.snap(root, ball.pos + back, ball.pos + Vector3.new(sgn * 5, 0, 0))
				end
				if mode == "Football" and bd < 9 and ball.pos.Y - rp.Y > 2.2 and ball.owner == 0 then
					-- bola alta: cabeceio
					hum.Jump = true
					espTapAct(ctrl, "skill", "skill", aimAt(attackPos, 0.2))
				elseif (ball.owner ~= 0 and bd <= ESP.reach) or (ball.owner == 0 and bd <= 2.5) then
					-- bola com adversário: desarme / roubo; bola livre: pegar quando já está em cima
					espTapAct(ctrl, "defend", "defend", aimAt(ball.pos))
				end
				return
			end

			-- ===== Vôlei =====
			if mode == "Volleyball" then
				if not ball then
					espCancel(ctrl)
					return
				end
				local st = tostring(S.status or "")
				local front = court.center.X - sgn * 3 -- perto da rede, do seu lado
				local oppCenter = Vector3.new(court.center.X + sgn * court.halfX * 0.5, rp.Y, court.center.Z)
				if hasB then
					-- saque (a posição atrás da linha é imposta pelo jogo)
					espPrimary(ctrl, aimAt(oppCenter, 0.55), ESP.powerServe)
					return
				end
				-- o status fica "Serve N" durante a jogada inteira (log), então só espera enquanto
				-- a bola está na mão de outro jogador (saque dele)
				if ball.owner ~= nil and ball.owner ~= 0 and ball.owner ~= myId then
					espCancel(ctrl)
					return
				end
				-- bola foi para o lado do adversário: zera a sequência toque -> levantada -> cortada
				if ball.owner == 0 and (ball.pos.X - court.center.X) * sgn > 0 and (not ball.landing or (ball.landing.X - court.center.X) * sgn > 0) then
					espTap.bump, espTap.set = nil, nil
				end
				local spikeSt = st == "Set" or st == "Saved!" or st == "Last touch!"
				local kind = "primary"
				local sinceB, sinceS = now - (espTap.bump or -9), now - (espTap.set or -9)
				if spikeSt or sinceS < 3 then
					kind = "skill"
					if sinceS < 0.45 then
						espCancel(ctrl) -- log: toque, levantada e cortada saíam no mesmo instante e matavam a bola
						return
					end
				elseif sinceB < 3 then
					kind = "secondary"
					if sinceB < 0.45 then
						espCancel(ctrl)
						return
					end
				end
				-- levantada e cortada só com a bola já descendo
				local falling = not ball.vel or ball.vel.Y <= 3
				-- TP imediato no sinal (marcador amarelo = ball.landing) assim que a bola é rebatida para o seu lado
				local lz = ball.landing
				local t0 = espPlan(mode, kind, ball, rp, court)
				if ESP.tp and lz and ball.owner == 0 and (not t0 or t0 > 0.7) and (lz.X - court.center.X) * sgn < 0 and espFlat(lz, rp) > 1.2 and now - (espTap.tp or 0) > 0.25 then
					local myl, mineL = espFlat(lz, rp), true
					for _, r in ipairs(mates) do
						if (r.pos.X - court.center.X) * sgn < 0 then
							local d = espFlat(lz, r.pos)
							if d < myl - 0.6 or (math.abs(d - myl) <= 0.6 and r.id < myId) then
								mineL = false
							end
						end
					end
					if mineL then
						espTap.tp = now
						ESP.snap(root, lz, oppCenter)
						rp = root.Position
					end
				end
				local t, cp = espPlan(mode, kind, ball, rp, court)
				if not t then
					-- a bola não vai passar na altura de contato: espere sob o ponto de queda, no seu lado
					espCancel(ctrl)
					local landing = ball.landing or ball.pos
					if (landing.X - court.center.X) * sgn < 0 then
						goTo(landing)
					else
						goTo(Vector3.new(court.center.X - sgn * court.halfX * 0.45, rp.Y, court.center.Z))
					end
					return
				end
				if (cp.X - court.center.X) * sgn >= 0 then
					-- vai cair do lado do adversário
					espCancel(ctrl)
					goTo(Vector3.new(court.center.X - sgn * court.halfX * 0.45, rp.Y, court.center.Z))
					return
				end
				-- quem está mais perto do ponto de contato joga a bola; os outros esperam
				local mine = true
				local myd = espFlat(cp, rp)
				for _, r in ipairs(mates) do
					if (r.pos.X - court.center.X) * sgn < 0 then
						local d = espFlat(cp, r.pos)
						if d < myd - 0.6 or (math.abs(d - myd) <= 0.6 and r.id < myId) then
							mine = false
						end
					end
				end
				if not mine then
					espCancel(ctrl)
					return
				end
				goTo(cp)
				if ESP.tp and t <= 0.7 and myd > 1 then
					ESP.snap(root, cp, oppCenter)
					rp = root.Position
					myd = espFlat(cp, rp)
				end
				local aim
				if kind == "skill" then
					aim = aimAt(oppCenter, -0.1)
				elseif kind == "secondary" then
					aim = aimAt(Vector3.new(front, rp.Y, court.center.Z), 0.9)
				else
					local setter = nil
					for _, r in ipairs(mates) do
						if (r.pos.X - court.center.X) * sgn < 0 and (not setter or math.abs(r.pos.X - court.center.X) < math.abs(setter.pos.X - court.center.X)) then
							setter = r
						end
					end
					aim = setter and aimAt(setter.pos, 0.85) or aimAt(Vector3.new(front, rp.Y, court.center.Z), 0.85)
				end
				if kind == "skill" then
					espCancel(ctrl)
					if myd <= ESP_HIT and t <= 0.45 then
						hum.Jump = true
					end
					local rel = ball.pos.Y - rp.Y
					if falling and espFlat(ball.pos, rp) <= ESP_HIT and rel >= 2.3 and rel <= 3.9 then
						if espTapAct(ctrl, "skill", "skill", aim) then
							espTap.bump, espTap.set = nil, nil
						end
					end
				elseif kind == "secondary" then
					espCancel(ctrl)
					local rel = ball.pos.Y - rp.Y
					if falling and myd <= ESP_HIT and (t <= 0.12 or (math.abs(rel - ESP_CONTACT.Volleyball.secondary) <= 0.9 and espFlat(ball.pos, rp) <= ESP_HIT)) then
						espTapAct(ctrl, "set", "secondary", aim)
					end
				else
					local need = ESP.powerVolley * ESP.chargeTime
					espCharged(ctrl, aim, ESP.powerVolley, t <= need + 0.14 and myd <= ESP_HIT + 2, (t <= 0.12 or math.abs(ball.pos.Y - rp.Y - ESP_CONTACT.Volleyball.primary) <= 0.9) and myd <= ESP_HIT)
				end
				return
			end

			-- ===== Altinha =====
			if mode == "Altinha" then
				if not ball then
					espCancel(ctrl)
					return
				end
				-- toque preferido: peito (defend); se a bola já passou da altura do peito, pé (primary) ou passe (secondary)
				local together = #mates > 0
				local kind = "defend"
				local lz = ball.landing
				local t0 = espPlan(mode, "defend", ball, rp, court) or espPlan(mode, together and "secondary" or "primary", ball, rp, court)
				if ESP.tp and lz and ball.owner == 0 and (not t0 or t0 > 0.7) and espFlat(lz, rp) > 1.2 and now - (espTap.tp or 0) > 0.25 then
					local myl, mineL = espFlat(lz, rp), true
					for _, r in ipairs(stuck and {} or mates) do
						local d = espFlat(lz, r.pos)
						if d < myl - 0.6 or (math.abs(d - myl) <= 0.6 and r.id < myId) then
							mineL = false
						end
					end
					if mineL then
						espTap.tp = now
						ESP.snap(root, lz, Vector3.new(court.center.X, rp.Y, court.center.Z))
						rp = root.Position
					end
				end
				local t, cp = espPlan(mode, "defend", ball, rp, court)
				if not t then
					kind = together and "secondary" or "primary"
					t, cp = espPlan(mode, kind, ball, rp, court)
				end
				if not t then
					espCancel(ctrl)
					local landing = ball.landing or ball.pos
					goTo(landing)
					return
				end
				-- quem está mais perto do ponto de contato joga; os outros ficam em círculo no meio da quadra
				local mine, order, count = true, 1, 1
				local myd = espFlat(cp, rp)
				for _, r in ipairs(stuck and {} or mates) do
					count = count + 1
					if r.id < myId then
						order = order + 1
					end
					local d = espFlat(cp, r.pos)
					if d < myd - 0.6 or (math.abs(d - myd) <= 0.6 and r.id < myId) then
						mine = false
					end
				end
				if not mine then
					espCancel(ctrl)
					local ang = (order / count) * math.pi * 2
					goTo(Vector3.new(court.center.X + math.cos(ang) * 4.5, rp.Y, court.center.Z + math.sin(ang) * 4.5))
					return
				end
				goTo(cp)
				if ESP.tp and t <= 0.7 and myd > 1 then
					ESP.snap(root, cp, Vector3.new(court.center.X, rp.Y, court.center.Z))
					rp = root.Position
					myd = espFlat(cp, rp)
				end
				-- direção: para um companheiro (parábola alta) ou reto para cima
				local aim
				if together then
					local mate = nil
					local bestD = -1
					for _, r in ipairs(mates) do
						local d = espFlat(r.pos, rp)
						if d > bestD and d <= 14 then
							mate, bestD = r, d
						end
					end
					aim = mate and aimAt(mate.pos, 1.1) or Vector3.new(0, 1, 0)
				else
					aim = (Vector3.new(court.center.X - rp.X, 0, court.center.Z - rp.Z) * 0.03 + Vector3.new(0, 1, 0)).Unit
				end
				if kind == "primary" then
					local need = ESP.powerAltinha * ESP.chargeTime
					espCharged(ctrl, aim, ESP.powerAltinha, t <= need + 0.14 and myd <= ESP_HIT + 2, (t <= 0.12 or math.abs(ball.pos.Y - rp.Y - ESP_CONTACT.Altinha.primary) <= 0.9) and myd <= ESP_HIT)
				else
					espCancel(ctrl)
					local rel = ball.pos.Y - rp.Y
					local h = ESP_CONTACT.Altinha[kind]
					if myd <= ESP_HIT and (t <= 0.12 or (math.abs(rel - h) <= 0.9 and espFlat(ball.pos, rp) <= ESP_HIT)) then
						espTapAct(ctrl, "alt", kind, aim)
					end
				end
				return
			end
		end
		local espErrAt = 0
		track(RunService.Heartbeat:Connect(function()
			local ok, err = pcall(espStep)
			if not ok and os.clock() - espErrAt > 2 then
				espErrAt = os.clock()
				ESP.note("ERRO " .. tostring(err))
			end
		end))
		surfaces.setEsportesTp = function(value)
			ESP.tp = value
		end
		surfaces.setEsportes = function(value)
			espOn = value
			if not value then
				local ctrl = espControl()
				if ctrl then
					espCancel(ctrl)
				end
				espS = nil
				pcall(function()
					local c = LocalPlayer.Character
					local h = c and c:FindFirstChildOfClass("Humanoid")
					local r = c and c:FindFirstChild("HumanoidRootPart")
					if h and r then
						h:MoveTo(r.Position)
					end
				end)
			end
		end
		
		end)()

		-- ---------- Auto Ping Pong (MinigameFramework: mesas PingPong_N em Workspace.MinigameStations) ----------
		-- Protocolo lido do código do jogo: remote MinigameFramework.Remotes.ClientInput:FireServer(mesa, {type=...}).
		-- serve {token}, swing {token, id, t = GetServerTimeNow()}, charge {token, n}. A bola vem no atributo PongBall (JSON, campo hit =
		-- instante da rebatida perfeita) e o estado em PongState (JSON: phase, players, server, token, score). Sentado na mesa, ele saca,
		-- rebate no instante exato e carrega a energia (smash) sozinho.
		;(function()
			local HttpService = game:GetService("HttpService")
			local PP = { on = false, served = nil, serveSeen = nil, cur = nil, stats = { sent = 0, ok = 0, retry = 0, miss = 0 }, log = {}, nextCharge = 0, rules = nil, rulesTried = false }
			local function ppRemote()
				local f = game:GetService("ReplicatedStorage"):FindFirstChild("MinigameFramework")
				local r = f and f:FindFirstChild("Remotes")
				return r and r:FindFirstChild("ClientInput")
			end
			local function ppRules()
				if not PP.rulesTried then
					PP.rulesTried = true
					pcall(function()
						local f = game:GetService("ReplicatedStorage").MinigameFramework.Shared.PongRules
						PP.rules = require(f)
					end)
				end
				return PP.rules
			end
			local ppCache = setmetatable({}, { __mode = "k" })
			local function ppDecode(station, name)
				local raw = station:GetAttribute(name)
				if type(raw) ~= "string" or raw == "" then
					return nil
				end
				local perStation = ppCache[station]
				if not perStation then
					perStation = {}
					ppCache[station] = perStation
				end
				local hit = perStation[name]
				if hit and hit.raw == raw then
					return hit.val
				end
				local ok, v = pcall(HttpService.JSONDecode, HttpService, raw)
				v = ok and v or nil
				perStation[name] = { raw = raw, val = v }
				return v
			end
			local function ppStations()
				local list = {}
				local root = workspace:FindFirstChild("MinigameStations")
				if root then
					for _, m in ipairs(root:GetChildren()) do
						if m:GetAttribute("MinigameId") == "PingPong" then
							list[#list + 1] = m
						end
					end
				end
				return list
			end
			local function ppStep()
				local remote = ppRemote()
				if not remote then
					return
				end
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if not root then
					return
				end
				local myId = tostring(LocalPlayer.UserId)
				local station, mine, state
				for _, m in ipairs(ppStations()) do
					local st = ppDecode(m, "PongState")
					if st and type(st.players) == "table" then
						if st.players[1] == myId then
							station, mine, state = m, 1, st
						elseif st.players[2] == myId then
							station, mine, state = m, 2, st
						end
					end
				end
				if not station then
					return
				end
				local now = os.clock()
				local sNow = workspace:GetServerTimeNow()
				if state.phase == "serve" then
					if state.server == mine and PP.served ~= state.token then
						if PP.serveSeen ~= state.token then
							PP.serveSeen, PP.serveAt = state.token, now
						end
						if now - PP.serveAt >= 0.5 then
							PP.served = state.token
							remote:FireServer(station, { type = "serve", token = state.token })
						end
					end
					return
				end
				if state.phase ~= "rally" then
					return
				end
				local ball = ppDecode(station, "PongBall")
				if not ball or type(ball.id) ~= "number" or type(ball.hit) ~= "number" then
					return
				end
				local rules = ppRules()
				local win = tonumber(ball.win) or 0.2
				local incoming = ball.by ~= mine
				local cur = PP.cur
				if cur and ball.id ~= cur.id then
					-- apareceu bola nova: se agora ela é minha, a rebatida anterior foi aceita pelo servidor
					if ball.by == mine and ball.id > cur.id then
						PP.stats.ok = PP.stats.ok + 1
					else
						PP.stats.miss = (PP.stats.miss or 0) + 1
						local lg = PP.log
						lg[#lg + 1] = string.format("miss id=%s n=%d sent_t=%.3f hit=%.3f dt=%+.3f win=%.3f kind=%s rally=%s ping=%.0fms viaTap=%s newBall(id=%s by=%s)",
							tostring(cur.id), cur.n, cur.t or 0, cur.hit or 0, (cur.t or 0) - (cur.hit or 0), cur.win or 0, tostring(cur.kind), tostring(cur.rally), (cur.ping or 0) * 1000, tostring(cur.tap), tostring(ball.id), tostring(ball.by))
						if #lg > 60 then table.remove(lg, 1) end
					end
					PP.cur, cur = nil, nil
				end
				-- ping suavizado (a média evita que um pico isolado desloque o toque)
				local okg, pingRaw = pcall(function() return game:GetService("Players").LocalPlayer:GetNetworkPing() end)
				pingRaw = okg and pingRaw or 0
				PP.ping = PP.ping and (PP.ping * 0.8 + pingRaw * 0.2) or pingRaw
				local pingNow = PP.ping
				-- o swing leva ~ping/2 até o servidor: o toque sai adiantado por esse tempo, mas sempre dentro da janela
				-- (nunca antes de hit - win + 0.04, senão o servidor devolve "early")
				local lead = math.max(0, math.min(pingNow * 0.5, win - 0.04))
				local fire = ball.hit - lead - 0.005
				if incoming and sNow >= fire and sNow <= ball.hit + win then
					if not cur then
						-- 1ª tentativa: toque real (Espaço) para o cliente do jogo prever e animar; só se a janela do Roblox estiver
						-- em foco e sem caixa de texto selecionada, senão o cliente ignora o toque. Sem isso vai direto pelo remote.
						PP.cur = { id = ball.id, n = 1, at = now, t = sNow, hit = ball.hit, win = win, kind = ball.kind, rally = ball.rally, ping = pingNow }
						PP.stats.sent = PP.stats.sent + 1
						local focusOk = true
						pcall(function()
							local uis = game:GetService("UserInputService")
							if uis:GetFocusedTextBox() then
								focusOk = false
							end
						end)
						if focusOk and type(PP.winActive) == "nil" then
							local okl, env = pcall(function() return typeof(getgenv) == "function" and getgenv() or nil end)
							local fn = okl and env and (rawget(env, "iswindowactive") or rawget(env, "isrbxactive"))
							PP.winActive = type(fn) == "function" and fn or false
						end
						if focusOk and PP.winActive then
							local oka, act = pcall(PP.winActive)
							focusOk = not (oka and act == false)
						end
						local vim = PP.vim
						if vim == nil then
							local okv, v = pcall(game.GetService, game, "VirtualInputManager")
							PP.vim = okv and v or false
							vim = PP.vim
						end
						local tapped = false
						if focusOk and vim then
							tapped = pcall(function()
								vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
								task.defer(function()
									pcall(vim.SendKeyEvent, vim, false, Enum.KeyCode.Space, false, game)
								end)
							end)
						end
						PP.cur.tap = tapped
						if not tapped then
							remote:FireServer(station, { type = "swing", token = state.token, id = ball.id, t = sNow })
						end
					elseif cur.n < 3 and now - cur.at >= math.max(0.06, pingNow * 1.2 + 0.03) then
						-- a bola ainda é a mesma: o servidor não confirmou. Reforça pelo remote (swing repetido é inofensivo,
						-- o próprio jogo aceita vários toques por segundo), ainda dentro da janela
						cur.n, cur.at = cur.n + 1, now
						PP.stats.retry = PP.stats.retry + 1
						remote:FireServer(station, { type = "swing", token = state.token, id = ball.id, t = sNow })
					end
				end
				-- energia para o smash: sem carga perto da rebatida, para o swing ser o único envio nessa hora
				local nearHit = incoming and sNow >= ball.hit - 0.3 and sNow <= ball.hit + win + 0.15
				local energy = ppDecode(station, "PongEnergy")
				local full = rules and rules.FULL or 100
				if not nearHit and now >= PP.nextCharge and (not energy or (energy[mine] or 0) < full) then
					local charging = ball.by == mine
					if not charging and rules then
						local ok, mode = pcall(rules.mode, ball, mine, sNow)
						charging = ok and mode == "charge"
					end
					if charging then
						PP.nextCharge = now + 0.26
						remote:FireServer(station, { type = "charge", token = state.token, n = 2 })
					end
				end
			end
			track(RunService.Heartbeat:Connect(function()
				if PP.on then
					pcall(ppStep)
				end
			end))
			surfaces.pongStats = function() return PP.stats end
			surfaces.pongLog = function()
				local s = string.format("Ping Pong: enviados=%d aceitos=%d perdidos=%d reforcos=%d\n", PP.stats.sent, PP.stats.ok, PP.stats.miss or 0, PP.stats.retry)
				return s .. table.concat(PP.log, "\n")
			end
			surfaces.setPong = function(value)
				PP.on = value and true or false
				PP.served, PP.serveSeen, PP.cur, PP.nextCharge = nil, nil, nil, 0
				PP.stats = { sent = 0, ok = 0, retry = 0, miss = 0 }
				PP.log = {}
			end
		end)()

		-- ---------- Interação instantânea (o que pede para segurar a tecla passa a valer com um toque) ----------
		-- No Park Voice banco, sinuca, loja etc. são ProximityPrompt com HoldDuration 0.3 a 0.5 s (lido dos dumps).
		;(function()
			local Prompts = game:GetService("ProximityPromptService")
			local instOn = false
			local original = setmetatable({}, { __mode = "k" }) -- [prompt] = HoldDuration do jogo
			local function zero(prompt)
				pcall(function()
					if prompt.HoldDuration > 0 then
						original[prompt] = prompt.HoldDuration
						prompt.HoldDuration = 0
					end
				end)
			end
			-- prompt novo, ou que o servidor devolveu ao tempo normal
			track(Prompts.PromptShown:Connect(function(prompt)
				if instOn then
					zero(prompt)
				end
			end))
			-- se ainda assim começou a pedir para segurar, dispara na hora
			track(Prompts.PromptButtonHoldBegan:Connect(function(prompt)
				if instOn and typeof(fireproximityprompt) == "function" then
					pcall(fireproximityprompt, prompt)
				end
			end))
			surfaces.setInstant = function(value)
				if instOn == value then
					return
				end
				instOn = value
				if value then
					task.spawn(function()
						for index, item in ipairs(workspace:GetDescendants()) do
							if not instOn then
								return
							end
							if item:IsA("ProximityPrompt") then
								zero(item)
							end
							if index % 4000 == 0 then
								task.wait()
							end
						end
					end)
				else
					for prompt, hold in pairs(original) do
						pcall(function()
							prompt.HoldDuration = hold
						end)
					end
					original = setmetatable({}, { __mode = "k" })
				end
			end
		end)()

		-- ---------- Anti force (você continua em pé e andando; só o seu teclado move você) ----------
		-- Durante um golpe o painel assume o deslocamento: soma à última posição apenas o passo que você está pedindo
		-- (MoveDirection), barra em parede, e descarta todo o resto. Também levanta quem foi sentado sem banco ou derrubado.
		-- No golpe forte quem move é o servidor: aí a posição certa fica guardada e vale assim que ele devolve o controle.
		;(function()
			local FORCE = { -- limites NÃO calibrados no jogo; aumente se agir sem motivo
				SpeedMul = 1.5, SpeedAdd = 14, -- studs/s na horizontal: WalkSpeed * Mul + Add
				KickMul = 1.2, KickAdd = 8, -- ganho num único quadro que já conta como empurrão
				PushMul = 0.4, PushAdd = 3, -- velocidade que o seu andar não explica...
				PushTime = 0.25, -- ...por este tempo já é empurrão
				UpMul = 1.25, UpAdd = 25, -- studs/s para cima, sobre a velocidade do pulo (cair nunca conta)
				Spin = 45, -- rad/s
				Hold = 0.5, -- segundos de proteção depois do último sinal do golpe
				GiveUp = 15, -- segundos esperando o servidor devolver o controle
				OwnTool = 1.2, -- segundos depois de usar um item seu em que a velocidade é dele, não golpe
				SitGrace = 0.08, -- espera o banco aparecer antes de achar que te sentaram à força
				PartSpeed = 45, -- objeto solto mais rápido que isso deixa de bater em você
				PartRadius = 18, PlayerRadius = 45,
			}
			-- atributos do próprio jogo (lidos dos dumps): nesses casos quem move você é uma função que você usou
			local PLAYER_FLAGS = { "Flying", "FlyingActive", "RidingPet", "ResurgenceActive" }
			local CHAR_FLAGS = { "CarriedBy", "CarryingTarget", "TimelessRewinding" }
			-- itens de locomoção na sua mão: a velocidade é sua (pedaços de nome, em minúsculas)
			local RIDES = { "scooter", "skate", "pogo", "odm", "flight", "homelander", "cannon", "saiyan", "train" }
			local MOVERS = {
				BodyVelocity = true, BodyForce = true, BodyThrust = true, BodyPosition = true, BodyGyro = true,
				BodyAngularVelocity = true, RocketPropulsion = true, LinearVelocity = true, VectorForce = true, LineForce = true,
				AngularVelocity = true, Torque = true, AlignPosition = true, AlignOrientation = true,
			}
			local State = Enum.HumanoidStateType
			local DOWN = { [State.Physics] = true, [State.Ragdoll] = true, [State.FallingDown] = true, [State.PlatformStanding] = true }
			local BLOCKED = { State.FallingDown, State.Ragdoll, State.Physics }
			local ZERO = Vector3.new(0, 0, 0)
			local forceOn = false
			local safe, lastFlat = nil, ZERO
			local event = nil -- golpe em andamento: { pos, yaw, start, last, standAt, jointsAt }
			local newMovers = {} -- [instância] = instante em que entrou no personagem
			local newJoints = {} -- juntas de boneco mole colocadas há pouco
			local softened = {} -- [peça] = instante para devolver a colisão
			local otherParts, otherAt = {}, 0
			local nextScan = 0
			local charConns, watched, stateHum = {}, nil, nil
			local toolAt, jointAt, batAt, promptAt = -100, -100, -100, -100
			local pushSince, sitSince, sitAllowed = nil, nil, false

			local function setState(hum, state, enabled)
				pcall(function()
					hum:SetStateEnabled(state, enabled)
				end)
			end
			local function finish()
				if event and stateHum then
					setState(stateHum, State.Seated, true)
				end
				event = nil
			end
			local function forget()
				finish()
				safe, lastFlat, pushSince, sitSince = nil, ZERO, nil, nil
			end
			local function unwatch()
				for _, conn in ipairs(charConns) do
					conn:Disconnect()
				end
				charConns = {}
				if stateHum and stateHum.Parent then
					for _, state in ipairs(BLOCKED) do
						setState(stateHum, state, true)
					end
				end
				watched, stateHum = nil, nil
				newMovers, newJoints = {}, {}
			end
			local function watch(character, hum)
				forget()
				unwatch()
				watched, stateHum = character, hum
				for _, state in ipairs(BLOCKED) do
					setState(hum, state, false)
				end
				local function tool(item)
					if item:IsA("Tool") then
						charConns[#charConns + 1] = item.Activated:Connect(function()
							toolAt = os.clock()
						end)
					end
				end
				for _, item in ipairs(character:GetChildren()) do
					tool(item)
				end
				charConns[#charConns + 1] = character.ChildAdded:Connect(tool)
				charConns[#charConns + 1] = character.DescendantAdded:Connect(function(item)
					local class = item.ClassName
					if class == "BallSocketConstraint" then
						jointAt = os.clock()
						newJoints[item] = jointAt
					elseif MOVERS[class] and string.sub(item.Name, 1, 2) ~= "PV" then
						newMovers[item] = os.clock()
					end
				end)
			end
			-- banco que pertence a outro jogador (item dele) não conta como sentar por vontade própria
			local function forcedSeat(seat)
				for _, player in ipairs(Players:GetPlayers()) do
					if player ~= LocalPlayer and player.Character and seat:IsDescendantOf(player.Character) then
						return true
					end
				end
				return false
			end
			local function exempt(character, hum)
				if on.fly or SP.on or tripOn or hum.Health <= 0 or (hum.SeatPart and not forcedSeat(hum.SeatPart)) then
					return true
				end
				for _, name in ipairs(PLAYER_FLAGS) do
					if LocalPlayer:GetAttribute(name) then
						return true
					end
				end
				for _, name in ipairs(CHAR_FLAGS) do
					if character:GetAttribute(name) then
						return true
					end
				end
				return false
			end
			local function riding(character)
				local tool = character:FindFirstChildOfClass("Tool")
				local name = tool and string.lower(tool.Name)
				for _, piece in ipairs(name and RIDES or {}) do
					if string.find(name, piece, 1, true) then
						return true
					end
				end
				return false
			end
			local function jumpSpeed(hum)
				if hum.UseJumpPower then
					return hum.JumpPower
				end
				return math.sqrt(math.max(0, 2 * workspace.Gravity * hum.JumpHeight))
			end
			-- ReceiveAge é 0 quando quem simula a peça é este cliente; maior que 0 = o servidor (ou outro) está movendo
			local function mine(root)
				return root.ReceiveAge == 0
			end
			local function rayParams()
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				local skip = {}
				for _, player in ipairs(Players:GetPlayers()) do
					if player.Character then
						skip[#skip + 1] = player.Character
					end
				end
				params.FilterDescendantsInstances = skip
				params.RespectCanCollide = true
				return params
			end
			local function footOf(root, hum)
				return root.Size.Y / 2 + (hum.HipHeight > 0 and hum.HipHeight or 2)
			end

			-- taco de beisebol: o servidor avisa quem levou a tacada, antes mesmo de a velocidade mudar
			task.spawn(function()
				local ok, remote = pcall(function()
					return game:GetService("ReplicatedStorage").Shared.Remotes.BaseballVFX
				end)
				if ok and remote then
					track(remote.OnClientEvent:Connect(function(kind, _, target)
						if kind == "Hit" and target ~= nil and target == LocalPlayer.Character then
							batAt = os.clock()
						end
					end))
				end
			end)
			track(game:GetService("ProximityPromptService").PromptTriggered:Connect(function(_, player)
				if player == nil or player == LocalPlayer then
					promptAt = os.clock()
				end
			end))

			-- sentado sem banco e sem ter pedido
			local function forcedSit(hum, now)
				if not hum.Sit then
					sitSince, sitAllowed = nil, false
					return false
				end
				if not sitSince then
					sitSince = now
					sitAllowed = now - promptAt < 1.5 or now - toolAt < FORCE.OwnTool
				end
				return not sitAllowed and (event ~= nil or now - sitSince >= FORCE.SitGrace)
			end

			local function readHit(character, root, hum, now, owned)
				local v = root.AssemblyLinearVelocity
				local flat = Vector3.new(v.X, 0, v.Z)
				local walk = math.max(hum.WalkSpeed, 16)
				local low = walk * 1.15 + 4
				if now - batAt < 0.4 or forcedSit(hum, now) then
					return true, flat
				end
				-- derrubado por alguém: o servidor assumiu o corpo ou colocou juntas de boneco mole
				if (hum.PlatformStand or DOWN[hum:GetState()]) and (not owned or now - jointAt < 3) then
					return true, flat
				end
				if not owned then
					return flat.Magnitude > low or v.Y > jumpSpeed(hum) * 1.1, flat
				end
				if now - toolAt < FORCE.OwnTool or riding(character) then
					pushSince = nil
					return false, flat
				end
				local move = hum.MoveDirection
				if move.Magnitude < 0.05 and not event and flat.Magnitude <= low then
					-- os bots do painel andam com MoveTo: indo para o destino deles, a velocidade é sua
					local way = hum.WalkToPoint - root.Position
					way = Vector3.new(way.X, 0, way.Z)
					if way.Magnitude > 0.5 and flat.Magnitude > 0.5 and flat.Unit:Dot(way.Unit) > 0.85 then
						move = flat.Unit
					end
				end
				local strange = flat - Vector3.new(move.X, 0, move.Z) * hum.WalkSpeed
				if strange.Magnitude > walk * FORCE.PushMul + FORCE.PushAdd then
					-- em cima de barco, esteira ou carrossel a velocidade do chão não é golpe
					local under = workspace:Raycast(root.Position, Vector3.new(0, -footOf(root, hum) - 3, 0), rayParams())
					local floor = under and under.Instance:GetVelocityAtPosition(under.Position)
					if floor then
						floor = Vector3.new(floor.X, 0, floor.Z)
						flat = flat - floor
						strange = strange - floor
					end
				end
				if on.speed then
					pushSince = nil -- o Correr do painel dá arranques por conta própria
				elseif strange.Magnitude > walk * FORCE.PushMul + FORCE.PushAdd then
					pushSince = pushSince or now
				else
					pushSince = nil
				end
				local limit = walk * FORCE.SpeedMul + FORCE.SpeedAdd
				if on.speed then
					limit = math.max(limit, 130) -- o super turbo do Correr dá um arranque de 95
				end
				local kicked = not on.speed
					and flat.Magnitude > low
					and (flat - lastFlat).Magnitude > walk * FORCE.KickMul + FORCE.KickAdd
				return flat.Magnitude > limit
					or kicked
					or (pushSince ~= nil and (event ~= nil or now - pushSince > FORCE.PushTime))
					or v.Y > jumpSpeed(hum) * FORCE.UpMul + FORCE.UpAdd
					or root.AssemblyAngularVelocity.Magnitude > FORCE.Spin, flat
			end

			-- o passo que o seu teclado pede neste quadro, sem atravessar parede
			local function ownStep(pos, move, speed, dt, params)
				local flat = Vector3.new(move.X, 0, move.Z)
				if flat.Magnitude < 0.05 then
					return pos
				end
				local step = flat * (speed * dt)
				for _, height in ipairs({ -1.5, 0.8 }) do
					local wall = workspace:Raycast(pos + Vector3.new(0, height, 0), step + flat.Unit * 1.2, params)
					if wall and wall.Normal.Y < 0.5 then
						return pos
					end
				end
				return pos + step
			end
			local function standUp(character, hum, now)
				if hum.Sit then
					hum.Sit = false
				end
				if now >= event.standAt and (hum.PlatformStand or DOWN[hum:GetState()] or hum:GetState() == State.Seated) then
					event.standAt = now + 0.15
					hum.PlatformStand = false
					pcall(function()
						hum:ChangeState(State.GettingUp)
					end)
				end
				-- boneco mole: religa as juntas do corpo e desliga as que o golpe colocou (só no seu cliente)
				if next(newJoints) and now >= event.jointsAt then
					event.jointsAt = now + 0.25
					for joint, at in pairs(newJoints) do
						if at > event.start - 1.5 then
							pcall(function()
								joint.Enabled = false
							end)
						end
					end
					for _, item in ipairs(character:GetDescendants()) do
						if item:IsA("Motor6D") and not item.Enabled then
							item.Enabled = true
						end
					end
				end
			end
			local function dropMovers()
				for item, at in pairs(newMovers) do
					if at > event.start - 1.5 then
						newMovers[item] = nil
						pcall(function()
							item:Destroy()
						end)
					end
				end
			end

			track(RunService.Heartbeat:Connect(function(dt)
				if not forceOn then
					return
				end
				local character = LocalPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local hum = character and character:FindFirstChildOfClass("Humanoid")
				if not root or not hum then
					forget()
					return
				end
				if watched ~= character then
					watch(character, hum)
				end
				if exempt(character, hum) then
					forget()
					return
				end
				local now = os.clock()
				dt = math.min(type(dt) == "number" and dt or 1 / 60, 0.1)
				local owned = mine(root)
				local hit, flat = readHit(character, root, hum, now, owned)

				if not event then
					if not hit then
						-- andando, ou mudou de lugar sem golpe (teleporte do painel ou do jogo): este é o novo ponto bom
						safe, lastFlat = root.CFrame, flat
						return
					end
					if not safe then
						-- acabou de nascer, teleportar ou ser solto: sem ponto para voltar, só corta a velocidade
						root.AssemblyLinearVelocity = ZERO
						root.AssemblyAngularVelocity = ZERO
						lastFlat = ZERO
						return
					end
					local look = safe.LookVector
					event = { pos = safe.Position, yaw = math.atan2(-look.X, -look.Z), start = now, last = now, standAt = 0, jointsAt = 0 }
					setState(hum, State.Seated, false)
				end
				if hit or not owned then
					event.last = now
				end
				if now - event.start > FORCE.GiveUp and not owned then
					forget()
					return
				end

				standUp(character, hum, now)
				dropMovers()

				local move = hum.MoveDirection
				local params = rayParams()
				local pos = ownStep(event.pos, move, hum.WalkSpeed, dt, params)
				local rise = 0
				if owned then
					-- altura continua da física (pular, cair, subir rampa), menos quando é o golpe que te levanta
					local v = root.AssemblyLinearVelocity
					local top = jumpSpeed(hum) * 1.1
					local climbed = root.Position.Y - event.pos.Y
					local fell = -climbed > math.max(0, -v.Y) * dt * 2 + 3
					-- no quadro em que o servidor solta, a altura ainda é a de lá: fica a guardada
					if event.owned ~= false and v.Y <= top and climbed <= top * dt + 1.5 and not fell then
						pos = Vector3.new(pos.X, root.Position.Y, pos.Z)
						rise = v.Y
					end
				else
					local ground = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), params)
					if ground then
						pos = Vector3.new(pos.X, ground.Position.Y + footOf(root, hum), pos.Z)
					end
				end
				if Vector3.new(move.X, 0, move.Z).Magnitude > 0.05 then
					event.yaw = math.atan2(-move.X, -move.Z)
				end
				event.pos = pos
				event.cframe = CFrame.new(pos) * CFrame.Angles(0, event.yaw, 0)
				event.root, event.owned = root, owned
				local wanted = Vector3.new(move.X * hum.WalkSpeed, rise, move.Z * hum.WalkSpeed)
				root.CFrame = event.cframe
				root.AssemblyLinearVelocity = wanted
				root.AssemblyAngularVelocity = ZERO
				lastFlat = Vector3.new(wanted.X, 0, wanted.Z)
				pushSince = nil
				if now - event.last > FORCE.Hold then
					safe = event.cframe
					finish()
				end
			end))
			-- com o servidor no comando, a posição dele chega entre um quadro e outro: desenha você no lugar certo
			track(RunService.RenderStepped:Connect(function()
				if forceOn and event and event.owned == false and event.root and event.root.Parent then
					event.root.CFrame = event.cframe
				end
			end))

			-- corpo dos outros e objeto solto em alta velocidade não batem em você (só no seu cliente)
			local function collectOthers(rootPos)
				otherParts = {}
				for _, player in ipairs(Players:GetPlayers()) do
					local character = player ~= LocalPlayer and player.Character
					local root = character and character:FindFirstChild("HumanoidRootPart")
					if root and (root.Position - rootPos).Magnitude < FORCE.PlayerRadius then
						for _, item in ipairs(character:GetDescendants()) do
							if item:IsA("BasePart") then
								otherParts[#otherParts + 1] = item
							end
						end
					end
				end
			end
			local function giveBack(all)
				local now = os.clock()
				for part, untilAt in pairs(softened) do
					if all or now >= untilAt then
						softened[part] = nil
						pcall(function()
							part.CanCollide = true
						end)
					end
				end
			end
			local function soften(part, seconds)
				if part.CanCollide then
					part.CanCollide = false
					softened[part] = os.clock() + seconds
				elseif softened[part] then
					softened[part] = os.clock() + seconds
				end
			end
			track(RunService.Stepped:Connect(function()
				if not forceOn then
					return
				end
				local character = LocalPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if not root then
					return
				end
				local now = os.clock()
				local pos = root.Position
				if now >= otherAt then
					otherAt = now + 1
					pcall(collectOthers, pos)
				end
				for _, part in ipairs(otherParts) do
					if part.Parent then
						soften(part, 1.5)
					end
				end
				if now >= nextScan then
					nextScan = now + 0.05
					pcall(function()
						local params = OverlapParams.new()
						params.FilterType = Enum.RaycastFilterType.Exclude
						params.FilterDescendantsInstances = { character }
						for _, part in ipairs(workspace:GetPartBoundsInRadius(pos, FORCE.PartRadius, params)) do
							-- embaixo dos pés fica de fora: pode ser um veículo que está te levando
							if not part.Anchored and part.Position.Y > pos.Y - 2
								and part.AssemblyLinearVelocity.Magnitude > FORCE.PartSpeed then
								soften(part, 1.5)
							end
						end
					end)
				end
				giveBack(false)
			end))

			surfaces.setForce = function(value)
				forceOn = value
				forget()
				if not value then
					unwatch()
					giveBack(true)
					otherParts, otherAt = {}, 0
				end
			end
		end)()

		surfaces.setAir = function(value)
			airOn = value
			if not value then
				airClean()
			end
		end
		surfaces.setWater = function(value)
			waterOn = value
			if not value then
				waterClean()
			end
		end
		surfaces.setCtp = function(value)
			ctpOn = value
		end
		surfaces.setZoom = function(value)
			if value and not zoomBase then
				zoomBase = { LocalPlayer.CameraMaxZoomDistance, LocalPlayer.CameraMinZoomDistance }
			end
			zoomOn = value
			if not value then
				zoomRestore()
			end
		end
		surfaces.isWall = function()
			return SP.on
		end
		surfaces.cleanup = function()
			noclipOn, airOn, waterOn, ctpOn, zoomOn = false, false, false, false, false
			spawnOn, spawnCf = false, nil
			tripOn = false
			tripRelease()
			orqOn = false
			orqLetGo(orqHw)
			orqHw = nil
			if surfaces.setEsportes then
				surfaces.setEsportes(false)
			end
			if surfaces.setPong then
				surfaces.setPong(false)
			end
			surfaces.setInstant(false)
			surfaces.setForce(false)
			pcall(zoomRestore)
			if SP.on then
				SP.on, SP.pending = false, false
				pcall(stopSpider)
			end
			pcall(noclipRestore)
			pcall(airClean)
			pcall(waterClean)
		end
	end
	featureApi.surfaces = surfaces

	-- atalhos de teclado (incluindo o F do voo) ficam na aba Configurações

	-- chamado ao destruir o painel: nada fica ligado sem painel
	featureCleanup = function()
		if on.fly then
			on.fly = false
			flyClean()
		end
		if on.speed then
			featureApi.setSpeed(false)
		end
		pcall(speedFxStop)
		surfaces.cleanup()
		powerDestroy()
		fxDestroy()
		audioStopAll()
		shiftBlock(false)
	end
end

-- ---------- componentes no estilo dos cards do menu ----------

local function toggleCard(parent, order, text, onChange)
	local card = Instance.new("TextButton")
	card.Name = "Toggle_" .. text
	card.LayoutOrder = order
	card.Size = UDim2.new(1, 0, 0, 48)
	card.BackgroundColor3 = THEME.Green
	card.BorderSizePixel = 0
	card.AutoButtonColor = false
	card.Text = ""
	round(card, 14)
	card.Parent = parent
	pressable(card, 0.97, 1.02)

	local name = label(card, "Name", text, 20, THEME.Ink)
	name.Position = UDim2.fromOffset(16, 0)
	name.Size = UDim2.new(1, -90, 1, 0)
	name.TextXAlignment = Enum.TextXAlignment.Left

	local switch = Instance.new("Frame")
	switch.Name = "Switch"
	switch.AnchorPoint = Vector2.new(1, 0.5)
	switch.Position = UDim2.new(1, -14, 0.5, 0)
	switch.Size = UDim2.fromOffset(52, 26)
	switch.BackgroundColor3 = Color3.fromRGB(214, 190, 150)
	border(switch, THEME.Brown, 2)
	switch.BorderSizePixel = 0
	pill(switch)
	switch.Parent = card

	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = UDim2.new(0, 3, 0.5, 0)
	knob.Size = UDim2.fromOffset(20, 20)
	knob.BackgroundColor3 = THEME.White
	knob.BorderSizePixel = 0
	pill(knob)
	border(knob, THEME.Brown, 1.5)
	knob.Parent = switch

	local isOn = false
	local persistKey = "t:" .. text
	local function set(value, silent)
		isOn = value
		tween(switch, FAST, { BackgroundColor3 = value and THEME.Lime or Color3.fromRGB(214, 190, 150) })
		tween(knob, FAST, {
			Position = value and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = THEME.White,
		})
		if not silent then
			featureApi.persist.set(persistKey, value)
			onChange(value)
		end
	end
	card.MouseButton1Click:Connect(function()
		set(not isOn)
	end)
	featureApi.persist.register(persistKey, set)
	return card, set, function()
		return isOn
	end
end

do
	local playerTab = tabs[PLAYER_TAB]
	if playerTab then
		local cards = {} -- [id] = { set, get }, usado pelos atalhos de teclado
		featureApi.cards = cards
		local function reg(id, _, set, get)
			cards[id] = { set = set, get = get }
			return set
		end
		local _, setFlyToggle, getFly = toggleCard(playerTab.List, 1, "Voar", featureApi.setFly)
		reg("fly", _, setFlyToggle, getFly)
		featureApi.flyToggle = setFlyToggle
		reg("speed", toggleCard(playerTab.List, 2, "Correr", featureApi.setSpeed))
		local sf = featureApi.surfaces
		reg("noclip", toggleCard(playerTab.List, 3, "Noclip", sf.setNoclip))
		local _, setWallToggle, getWall = toggleCard(playerTab.List, 4, "Andar em superfícies", sf.setWall)
		reg("wall", _, setWallToggle, getWall)
		sf.wallOff = function()
			setWallToggle(false)
		end
		reg("air", toggleCard(playerTab.List, 5, "Andar no ar", sf.setAir))
		reg("water", toggleCard(playerTab.List, 6, "Andar na água", sf.setWater))
		reg("ctp", toggleCard(playerTab.List, 7, "Teleporte no clique", sf.setCtp))
		toggleCard(playerTab.List, 8, "Câmera infinita", sf.setZoom)
		toggleCard(playerTab.List, 9, "Ponto de spawn", sf.setSpawn)
		reg("trip", toggleCard(playerTab.List, 10, "Tropeçar", sf.setTrip))
		reg("instant", toggleCard(playerTab.List, 11, "Interação instantânea", sf.setInstant))
		reg("force", toggleCard(playerTab.List, 12, "Anti force", sf.setForce))
	end
end

-- ===================== aba Configurações: atalhos de teclado =====================
-- Cada função pode ter uma tecla. Clique no botão da tecla, aperte a nova tecla (Esc cancela,
-- Backspace/Delete remove). Se a tecla já era de outra função, ela é trocada. Salva em arquivo se o executor permitir.
__PV_STAGE = "atalhos"

do
	local tab = tabs["Configurações"]
	if tab then
		local HttpService = game:GetService("HttpService")
		local SAVE_FILE = "ParkVoice_atalhos.json"
		local ACTIONS = {
			{ id = "panel", text = "Abrir e fechar painel" },
			{ id = "fly", text = "Voar" },
			{ id = "speed", text = "Correr" },
			{ id = "noclip", text = "Noclip" },
			{ id = "wall", text = "Andar em superfícies" },
			{ id = "air", text = "Andar no ar" },
			{ id = "water", text = "Andar na água" },
			{ id = "ctp", text = "Teleporte no clique" },
			{ id = "trip", text = "Tropeçar" },
			{ id = "instant", text = "Interação instantânea" },
			{ id = "force", text = "Anti force" },
			{ id = "orq", text = "Auto Orquestra" },
		}
		local binds = { panel = CONFIG.ToggleKey, fly = Enum.KeyCode.F } -- [id] = Enum.KeyCode
		local FORBIDDEN = {
			[Enum.KeyCode.Unknown] = true,
			[Enum.KeyCode.LeftShift] = true,
			[Enum.KeyCode.RightShift] = true,
			[Enum.KeyCode.W] = true,
			[Enum.KeyCode.A] = true,
			[Enum.KeyCode.S] = true,
			[Enum.KeyCode.D] = true,
			[Enum.KeyCode.Space] = true,
			[Enum.KeyCode.Return] = true,
		}

		-- carrega o que foi salvo antes (só teclas válidas)
		pcall(function()
			if isfile and readfile and isfile(SAVE_FILE) then
				local data = HttpService:JSONDecode(readfile(SAVE_FILE))
				if type(data) == "table" then
					for _, a in ipairs(ACTIONS) do
						local saved = data[a.id]
						if saved == false and a.id ~= "panel" then
							binds[a.id] = nil
						elseif type(saved) == "string" then
							local ok, code = pcall(function()
								return Enum.KeyCode[saved]
							end)
							if ok and code and not FORBIDDEN[code] then
								binds[a.id] = code
							end
						end
					end
				end
			end
		end)
		CONFIG.ToggleKey = binds.panel

		local function save()
			pcall(function()
				if writefile then
					local data = {}
					for _, a in ipairs(ACTIONS) do
						data[a.id] = binds[a.id] and binds[a.id].Name or false
					end
					writefile(SAVE_FILE, HttpService:JSONEncode(data))
				end
			end)
		end

		local sharedMode = featureApi.persist.get("s:Tecla com várias funções")
		if sharedMode ~= "cada" then
			sharedMode = "juntas"
		end
		local keyButtons = {} -- [id] = TextButton
		local capturingId = nil
		local function keyText(id)
			if capturingId == id then
				return "aperte uma tecla..."
			end
			local code = binds[id]
			return code and code.Name or "sem tecla"
		end
		local function repaint()
			for id, btn in pairs(keyButtons) do
				btn.Text = keyText(id)
				btn.BackgroundColor3 = (capturingId == id) and THEME.Lime or THEME.GreenDark
				btn.TextColor3 = (capturingId == id) and THEME.Ink or THEME.White
			end
		end

		local intro = label(tab.List, "Intro", "Atalhos de teclado", 22, THEME.Ink)
		intro.LayoutOrder = 0
		intro.Size = UDim2.new(1, 0, 0, 30)
		intro.TextXAlignment = Enum.TextXAlignment.Left
		local hint = label(tab.List, "Hint", "Clique na tecla para trocar. Esc cancela, Backspace remove. A mesma tecla pode ter várias funções.", 14, THEME.Muted)
		hint.LayoutOrder = 1
		hint.Size = UDim2.new(1, 0, 0, 38)
		hint.TextXAlignment = Enum.TextXAlignment.Left
		hint.TextWrapped = true

		for order, a in ipairs(ACTIONS) do
			local row = Instance.new("Frame")
			row.Name = "Atalho_" .. a.id
			row.LayoutOrder = order + 1
			row.Size = UDim2.new(1, 0, 0, 48)
			row.BackgroundColor3 = THEME.Green
			row.BorderSizePixel = 0
			round(row, 14)
			row.Parent = tab.List

			local name = label(row, "Name", a.text, 19, THEME.Ink)
			name.Position = UDim2.fromOffset(16, 0)
			name.Size = UDim2.new(1, -190, 1, 0)
			name.TextXAlignment = Enum.TextXAlignment.Left

			local btn = Instance.new("TextButton")
			btn.Name = "Tecla"
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -10, 0.5, 0)
			btn.Size = UDim2.fromOffset(165, 32)
			btn.BackgroundColor3 = THEME.GreenDark
			btn.BorderSizePixel = 0
			btn.AutoButtonColor = false
			btn.Font = THEME.Font
			btn.TextSize = 16
			btn.TextColor3 = THEME.White
			btn.Text = keyText(a.id)
			round(btn, 10)
			btn.Parent = row
			pressable(btn, 0.95, 1.04)
			keyButtons[a.id] = btn
			btn.MouseButton1Click:Connect(function()
				if capturingId == a.id then
					capturingId = nil
				else
					capturingId = a.id
				end
				featureApi.capturing = capturingId ~= nil
				repaint()
			end)
		end
		repaint()

		local function assign(id, code)
			if code then
				-- várias funções podem usar a mesma tecla; só o painel é exclusivo
				-- (a tecla do painel não vira de outra função e a de outra função não vira do painel)
				for _, other in ipairs(ACTIONS) do
					if other.id ~= id and binds[other.id] == code and (other.id == "panel" or id == "panel") then
						return false
					end
				end
			end
			binds[id] = code
			if id == "panel" then
				CONFIG.ToggleKey = code
			end
			save()
			return true
		end

		-- ---------- como funciona uma tecla com várias funções ----------
		local sharedLabels = { juntas = "ligam todas juntas", cada = "cada uma inverte" }
		local modeCard = Instance.new("TextButton")
		modeCard.Name = "Modo_Tecla_Repetida"
		modeCard.LayoutOrder = #ACTIONS + 2
		modeCard.Size = UDim2.new(1, 0, 0, 48)
		modeCard.BackgroundColor3 = THEME.Green
		modeCard.BorderSizePixel = 0
		modeCard.AutoButtonColor = false
		modeCard.Font = THEME.Font
		modeCard.TextSize = 17
		modeCard.TextColor3 = THEME.Ink
		modeCard.TextXAlignment = Enum.TextXAlignment.Left
		round(modeCard, 14)
		modeCard.Parent = tab.List
		local modePad = Instance.new("UIPadding")
		modePad.PaddingLeft = UDim.new(0, 16)
		modePad.Parent = modeCard
		local function paintMode()
			modeCard.Text = "Tecla com várias funções: " .. sharedLabels[sharedMode]
		end
		paintMode()
		pressable(modeCard, 0.98, 1.02)
		modeCard.MouseButton1Click:Connect(function()
			sharedMode = (sharedMode == "juntas") and "cada" or "juntas"
			featureApi.persist.set("s:Tecla com várias funções", sharedMode)
			paintMode()
		end)

		-- ---------- descarregar o painel ----------
		local sectionN = #ACTIONS + 3
		local panelHead = label(tab.List, "Section_Painel", "Painel", 22, THEME.Ink)
		panelHead.LayoutOrder = sectionN
		panelHead.Size = UDim2.new(1, 0, 0, 30)
		panelHead.TextXAlignment = Enum.TextXAlignment.Left
		local panelNote = label(tab.List, "Note_Salvar", "Suas opções são salvas sozinhas e voltam quando você executar de novo.", 14, THEME.Muted)
		panelNote.LayoutOrder = sectionN + 1
		panelNote.Size = UDim2.new(1, 0, 0, 36)
		panelNote.TextXAlignment = Enum.TextXAlignment.Left
		panelNote.TextWrapped = true
		local closeCard = Instance.new("TextButton")
		closeCard.Name = "Fechar_Painel"
		closeCard.LayoutOrder = sectionN + 2
		closeCard.Size = UDim2.new(1, 0, 0, 48)
		closeCard.BackgroundColor3 = Color3.fromRGB(214, 62, 62)
		closeCard.BorderSizePixel = 0
		closeCard.AutoButtonColor = false
		closeCard.Font = THEME.Font
		closeCard.TextSize = 19
		closeCard.TextColor3 = THEME.White
		closeCard.Text = "Fechar painel (descarregar tudo)"
		round(closeCard, 14)
		closeCard.Parent = tab.List
		pressable(closeCard, 0.97, 1.02)
		local armed = 0
		closeCard.MouseButton1Click:Connect(function()
			if armed == 0 then
				armed = 1
				closeCard.Text = "Clique de novo para descarregar"
				task.delay(3, function()
					if armed == 1 and closeCard.Parent then
						armed = 0
						closeCard.Text = "Fechar painel (descarregar tudo)"
					end
				end)
				return
			end
			armed = 2
			if featureApi.unload then
				featureApi.unload()
			end
		end)

		-- um único ouvinte: captura a nova tecla e dispara as funções
		track(UserInputService.InputBegan:Connect(function(input, processed)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			if capturingId then
				local id = capturingId
				local code = input.KeyCode
				capturingId = nil
				featureApi.capturing = false
				featureApi.skipInput = input
				if code == Enum.KeyCode.Escape then
					-- cancelado
				elseif code == Enum.KeyCode.Backspace or code == Enum.KeyCode.Delete then
					if id ~= "panel" then
						assign(id, nil)
					end
				elseif not FORBIDDEN[code] then
					assign(id, code)
				end
				repaint()
				return
			end
			if processed or UserInputService:GetFocusedTextBox() then
				return
			end
			local group = {}
			for _, a in ipairs(ACTIONS) do
				if a.id ~= "panel" and binds[a.id] == input.KeyCode then
					local card = featureApi.cards and featureApi.cards[a.id]
					if card then
						group[#group + 1] = card
					end
				end
			end
			if #group == 0 then
				return
			end
			if sharedMode == "cada" then
				-- cada função vira o contrário do que está
				for _, card in ipairs(group) do
					card.set(not card.get())
				end
			else
				-- juntas: se alguma estiver desligada liga todas; só desliga quando todas já estavam ligadas
				local anyOff = false
				for _, card in ipairs(group) do
					if not card.get() then
						anyOff = true
					end
				end
				for _, card in ipairs(group) do
					if card.get() ~= anyOff then
						card.set(anyOff)
					end
				end
			end
		end))
	end
end

-- ===================== aba Jogadores =====================
-- Lista dos jogadores do mapa (atualiza sozinha), busca por nome, e por jogador:
-- TP, VER (câmera), ESP (linha até o jogador), ANIM (copiar animação), NOME (copiar usuário).
__PV_STAGE = "jogadores"

do
	local tab = tabs["Jogadores"]
	if tab then
		local Workspace = workspace
		local ICON = Color3.fromRGB(84, 156, 128)
		local rows = {} -- [Player] = linha
		local viewing = nil
		local animCopy = nil -- { player, animator, tracks }
		local espCount = 0
		local espGui, espLayer = nil, nil
		local flashes = {}
		local lastAnim = 0

		-- ---------- barra de busca (lupa) ----------
		local page, list = tab.Page, tab.List
		list.Position = UDim2.fromOffset(0, 60)
		list.Size = UDim2.new(1, 0, 1, -60)

		local bar = Instance.new("Frame")
		bar.Name = "Search"
		bar.Position = UDim2.fromOffset(4, 4)
		bar.Size = UDim2.new(1, -14, 0, 48)
		bar.BackgroundColor3 = THEME.White
		bar.BorderSizePixel = 0
		pill(bar)
		border(bar, THEME.Brown, 3)
		bar.Parent = page

		local lens = Instance.new("Frame")
		lens.Name = "Lens"
		lens.Position = UDim2.fromOffset(18, 11)
		lens.Size = UDim2.fromOffset(18, 18)
		lens.BackgroundTransparency = 1
		lens.BorderSizePixel = 0
		pill(lens)
		border(lens, ICON, 3)
		lens.Parent = bar

		local handle = Instance.new("Frame")
		handle.Name = "Handle"
		handle.AnchorPoint = Vector2.new(0.5, 0.5)
		handle.Position = UDim2.fromOffset(38, 35)
		handle.Size = UDim2.fromOffset(5, 13)
		handle.Rotation = -45
		handle.BackgroundColor3 = ICON
		handle.BorderSizePixel = 0
		round(handle, 3)
		handle.Parent = bar

		local box = Instance.new("TextBox")
		box.Name = "Input"
		box.BackgroundTransparency = 1
		box.BorderSizePixel = 0
		box.Position = UDim2.fromOffset(56, 0)
		box.Size = UDim2.new(1, -72, 1, 0)
		box.Font = THEME.Font
		box.TextSize = 20
		box.Text = ""
		box.TextColor3 = THEME.Ink
		box.PlaceholderText = "Selecione um filtro"
		box.PlaceholderColor3 = THEME.Muted
		box.ClearTextOnFocus = false
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.Parent = bar

		local emptyLabel = page:FindFirstChild("Empty")

		-- ---------- utilidades ----------
		local function charParts(player)
			local character = player and player.Character
			if not character then
				return nil
			end
			return character,
				character:FindFirstChildOfClass("Humanoid"),
				character:FindFirstChild("HumanoidRootPart")
		end

		local function flash(button, text)
			flashes[button] = { os.clock() + 0.9, button.Text }
			button.Text = text
		end

		local function setOn(button, on)
			button.BackgroundColor3 = on and THEME.Lime or THEME.GreenDark
			button.TextColor3 = on and THEME.Ink or THEME.White
		end

		local function refreshList()
			local ordered = {}
			for player in pairs(rows) do
				ordered[#ordered + 1] = player
			end
			table.sort(ordered, function(a, b)
				local na, nb = a.DisplayName:lower(), b.DisplayName:lower()
				if na == nb then
					return a.UserId < b.UserId
				end
				return na < nb
			end)
			local query = box.Text:lower()
			local shown = 0
			for index, player in ipairs(ordered) do
				local row = rows[player]
				row.frame.LayoutOrder = index
				local match = query == ""
					or player.DisplayName:lower():find(query, 1, true) ~= nil
					or player.Name:lower():find(query, 1, true) ~= nil
				row.frame.Visible = match
				if match then
					shown = shown + 1
				end
			end
			if emptyLabel then
				emptyLabel.Text = (next(rows) == nil) and "Nenhum outro jogador" or "Ninguém encontrado"
				emptyLabel.Visible = shown == 0
			end
		end

		-- ---------- VER ----------
		local function restoreCamera()
			local camera = Workspace.CurrentCamera
			local _, humanoid = charParts(LocalPlayer)
			if camera and humanoid then
				camera.CameraSubject = humanoid
			end
		end
		local function setView(player, on)
			if on then
				if viewing and viewing ~= player and rows[viewing] then
					setOn(rows[viewing].view, false)
				end
				viewing = player
				local camera = Workspace.CurrentCamera
				local _, humanoid = charParts(player)
				if camera and humanoid then
					camera.CameraSubject = humanoid
				end
			elseif viewing == player then
				viewing = nil
				restoreCamera()
			end
			if rows[player] then
				setOn(rows[player].view, on)
			end
		end

		-- ---------- ESP (linha até o jogador) ----------
		local function espEnsureGui()
			if espGui and espGui.Parent then
				return
			end
			espGui = Instance.new("ScreenGui")
			espGui.Name = "ParkVoiceESP"
			espGui.ResetOnSpawn = false
			espGui.IgnoreGuiInset = true
			espGui.DisplayOrder = 5
			espGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			espGui.Parent = gui.Parent
			espLayer = espGui
		end
		local function espMake(row)
			espEnsureGui()
			local line = Instance.new("Frame")
			line.Name = "Line_" .. row.player.Name
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.BackgroundColor3 = THEME.EspGreen
			line.BorderSizePixel = 0
			line.Size = UDim2.fromOffset(0, 3)
			line.Visible = false
			round(line, 2)
			line.Parent = espLayer
			local tag = label(espLayer, "Tag_" .. row.player.Name, "", 16, THEME.White)
			tag.AnchorPoint = Vector2.new(0.5, 1)
			tag.Size = UDim2.fromOffset(160, 20)
			tag.Visible = false
			outline(tag, Color3.fromRGB(8, 40, 22), 2)
			row.espLine, row.espTag = line, tag
		end
		local function espDrop(row)
			if row.espLine then
				row.espLine:Destroy()
				row.espLine = nil
			end
			if row.espTag then
				row.espTag:Destroy()
				row.espTag = nil
			end
		end
		local function setEsp(player, on)
			local row = rows[player]
			if not row or row.esp == on then
				return
			end
			row.esp = on
			setOn(row.espBtn, on)
			if on then
				espCount = espCount + 1
				espMake(row)
			else
				espCount = espCount - 1
				espDrop(row)
			end
		end
		local function espStep()
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local viewport = camera.ViewportSize
			local _, _, myRoot = charParts(LocalPlayer)
			local origin = Vector2.new(viewport.X / 2, viewport.Y - 8)
			for player, row in pairs(rows) do
				if row.esp and row.espLine then
					local _, _, root = charParts(player)
					if root then
						local v = camera:WorldToViewportPoint(root.Position)
						local x, y = v.X, v.Y
						if v.Z < 0 then
							x, y = viewport.X - x, viewport.Y - y -- atrás da câmera: espelha
						end
						x = math.clamp(x, 24, math.max(24, viewport.X - 24))
						y = math.clamp(y, 24, math.max(24, viewport.Y - 24))
						local dx, dy = x - origin.X, y - origin.Y
						local length = math.sqrt(dx * dx + dy * dy)
						row.espLine.Size = UDim2.fromOffset(length, 3)
						row.espLine.Position = UDim2.fromOffset(origin.X + dx / 2, origin.Y + dy / 2)
						row.espLine.Rotation = math.deg(math.atan2 and math.atan2(dy, dx) or math.atan(dy, dx))
						row.espLine.Visible = true
						local meters = myRoot and math.floor((myRoot.Position - root.Position).Magnitude + 0.5) or 0
						row.espTag.Text = player.DisplayName .. "  " .. meters .. " m"
						row.espTag.Position = UDim2.fromOffset(x, y - 6)
						row.espTag.Visible = true
					else
						row.espLine.Visible = false
						row.espTag.Visible = false
					end
				end
			end
		end

		-- ---------- copiar animação ----------
		local function animStopAll()
			if not animCopy then
				return
			end
			for _, t in pairs(animCopy.tracks) do
				pcall(function()
					t:Stop(0.1)
				end)
			end
			local player = animCopy.player
			animCopy = nil
			if rows[player] then
				setOn(rows[player].anim, false)
			end
		end
		local function setAnim(player, on)
			if not on then
				if animCopy and animCopy.player == player then
					animStopAll()
				end
				return
			end
			animStopAll()
			animCopy = { player = player, animator = nil, tracks = {} }
			setOn(rows[player].anim, true)
		end
		local function animStep()
			local state = animCopy
			if not state then
				return
			end
			local _, theirHum = charParts(state.player)
			local _, myHum = charParts(LocalPlayer)
			local theirAnimator = theirHum and theirHum:FindFirstChildOfClass("Animator")
			local myAnimator = myHum and myHum:FindFirstChildOfClass("Animator")
			if not (theirAnimator and myAnimator) then
				return
			end
			if state.animator ~= myAnimator then
				-- corpo novo: as faixas antigas morreram junto
				state.animator, state.tracks = myAnimator, {}
			end
			local want = {}
			for _, source in ipairs(theirAnimator:GetPlayingAnimationTracks()) do
				local animation = source.Animation
				local id = animation and animation.AnimationId
				if id and id ~= "" then
					want[id] = source
				end
			end
			for id, source in pairs(want) do
				local mine = state.tracks[id]
				if not mine then
					local ok, made = pcall(function()
						local animation = Instance.new("Animation")
						animation.AnimationId = id
						local t = myAnimator:LoadAnimation(animation)
						t.Priority = Enum.AnimationPriority.Action4
						t.Looped = source.Looped
						t:Play(0.1, 1, source.Speed)
						return t
					end)
					if ok and made then
						state.tracks[id] = made
					end
				else
					if not mine.IsPlaying then
						mine:Play(0.1, 1, source.Speed)
					end
					if math.abs(mine.TimePosition - source.TimePosition) > 0.3 then
						mine.TimePosition = source.TimePosition
					end
					mine:AdjustSpeed(source.Speed)
				end
			end
			for id, mine in pairs(state.tracks) do
				if not want[id] then
					pcall(function()
						mine:Stop(0.1)
					end)
					state.tracks[id] = nil
				end
			end
		end

		-- ---------- copiar usuário ----------
		local function copyName(player, button)
			local clip = (typeof(setclipboard) == "function" and setclipboard)
				or (typeof(toclipboard) == "function" and toclipboard)
				or (typeof(Clipboard) == "table" and typeof(Clipboard.set) == "function" and Clipboard.set)
			if clip and pcall(clip, player.Name) then
				flash(button, "OK!")
			else
				flash(button, "N/D")
			end
		end

		-- ---------- linhas ----------
		local function actionButton(parent, order, text)
			local button = Instance.new("TextButton")
			button.Name = text
			button.LayoutOrder = order
			button.Size = UDim2.new(0.2, -5, 1, 0)
			button.BackgroundColor3 = THEME.GreenDark
			button.BorderSizePixel = 0
			button.AutoButtonColor = false
			button.Font = THEME.Font
			button.Text = text
			button.TextSize = 16
			button.TextColor3 = THEME.White
			round(button, 10)
			button.Parent = parent
			pressable(button, 0.92, 1.06)
			return button
		end

		local function removeRow(player)
			local row = rows[player]
			if not row then
				return
			end
			setView(player, false)
			setAnim(player, false)
			setEsp(player, false)
			rows[player] = nil
			row.frame:Destroy()
			refreshList()
		end

		local function addRow(player)
			if player == LocalPlayer or rows[player] then
				return
			end
			local frame = Instance.new("Frame")
			frame.Name = "Row_" .. player.Name
			frame.Size = UDim2.new(1, 0, 0, 92)
			frame.BackgroundColor3 = THEME.Green
			frame.BorderSizePixel = 0
			round(frame, 14)
			frame.Parent = list

			local avatar = Instance.new("ImageLabel")
			avatar.Name = "Avatar"
			avatar.Position = UDim2.fromOffset(12, 8)
			avatar.Size = UDim2.fromOffset(40, 40)
			avatar.BackgroundColor3 = THEME.GreenDark
			avatar.BorderSizePixel = 0
			avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
			pill(avatar)
			avatar.Parent = frame

			local nameLabel = label(frame, "Name", player.DisplayName, 20, THEME.Ink)
			nameLabel.Position = UDim2.fromOffset(62, 6)
			nameLabel.Size = UDim2.new(1, -74, 0, 24)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

			local userLabel = label(frame, "User", "@" .. player.Name, 14, Color3.fromRGB(134, 94, 56))
			userLabel.Position = UDim2.fromOffset(62, 29)
			userLabel.Size = UDim2.new(1, -74, 0, 18)
			userLabel.TextXAlignment = Enum.TextXAlignment.Left
			userLabel.TextTruncate = Enum.TextTruncate.AtEnd

			local buttons = Instance.new("Frame")
			buttons.Name = "Buttons"
			buttons.BackgroundTransparency = 1
			buttons.Position = UDim2.new(0, 10, 0, 54)
			buttons.Size = UDim2.new(1, -20, 0, 30)
			buttons.Parent = frame
			local layout = Instance.new("UIListLayout")
			layout.FillDirection = Enum.FillDirection.Horizontal
			layout.Padding = UDim.new(0, 6)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = buttons

			local row = { player = player, frame = frame, esp = false }
			row.tp = actionButton(buttons, 1, "TP")
			row.view = actionButton(buttons, 2, "VER")
			row.espBtn = actionButton(buttons, 3, "ESP")
			row.anim = actionButton(buttons, 4, "ANIM")
			row.copy = actionButton(buttons, 5, "NOME")
			rows[player] = row

			row.tp.MouseButton1Click:Connect(function()
				local _, _, theirRoot = charParts(player)
				local _, _, myRoot = charParts(LocalPlayer)
				if theirRoot and myRoot then
					myRoot.CFrame = CFrame.new(theirRoot.Position + Vector3.new(0, 3, 0))
					myRoot.AssemblyLinearVelocity = Vector3.new()
					flash(row.tp, "OK!")
				else
					flash(row.tp, "N/D")
				end
			end)
			row.view.MouseButton1Click:Connect(function()
				setView(player, viewing ~= player)
			end)
			row.espBtn.MouseButton1Click:Connect(function()
				setEsp(player, not row.esp)
			end)
			row.anim.MouseButton1Click:Connect(function()
				setAnim(player, not (animCopy and animCopy.player == player))
			end)
			row.copy.MouseButton1Click:Connect(function()
				copyName(player, row.copy)
			end)
			refreshList()
		end

		-- ---------- laços e eventos ----------
		track(RunService.RenderStepped:Connect(function()
			if espCount > 0 then
				pcall(espStep)
			end
			local now = os.clock()
			for button, info in pairs(flashes) do
				if now >= info[1] then
					if button.Parent then
						button.Text = info[2]
					end
					flashes[button] = nil
				end
			end
		end))
		track(RunService.Heartbeat:Connect(function()
			if viewing then
				local camera = Workspace.CurrentCamera
				local _, humanoid = charParts(viewing)
				if camera and humanoid and camera.CameraSubject ~= humanoid then
					camera.CameraSubject = humanoid
				end
			end
			local now = os.clock()
			if animCopy and now - lastAnim >= 0.1 then
				lastAnim = now
				pcall(animStep)
			end
		end))
		track(Players.PlayerAdded:Connect(addRow))
		track(Players.PlayerRemoving:Connect(removeRow))
		track(box:GetPropertyChangedSignal("Text"):Connect(refreshList))
		track(list.ChildAdded:Connect(refreshList))
		track(list.ChildRemoved:Connect(refreshList))
		-- depois de respawnar, o corpo novo não está mais olhando ninguém
		track(LocalPlayer.CharacterAdded:Connect(function()
			if viewing then
				local player = viewing
				setView(player, false)
			end
		end))

		for _, player in ipairs(Players:GetPlayers()) do
			addRow(player)
		end
		refreshList()

		featureApi.playersCleanup = function()
			for player in pairs(rows) do
				setView(player, false)
				setAnim(player, false)
			end
			animStopAll()
			for _, row in pairs(rows) do
				row.esp = false
				espDrop(row)
			end
			espCount = 0
			if espGui then
				pcall(function()
					espGui:Destroy()
				end)
				espGui = nil
			end
			restoreCamera()
		end
	end
end

-- ===================== aba Ilhas =====================
__PV_STAGE = "ilhas"
do
	local tab = tabs["Ilhas"]
	local HttpService = ref(game:GetService("HttpService"))
	local FILE = "ParkVoice_ilhas.json"
	local canFile = typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
	local placeKey = tostring(game.PlaceId)

	local alive = true
	local scanning = false
	local found = {} -- { name, pos, source = "placa" | "mapa" }
	local saved = {} -- { name, pos }
	-- Pontos fixos medidos pelo dono no Park Voice (dump de 2026-12-20, PlaceId 103727985432337)
	local PRESET_PLACE = "103727985432337"
	local PRESETS = {
		{ name = "ILHA DO CEMITERIO", pos = Vector3.new(-452.4, 84.7, 154.4) },
		{ name = "ILHA DE JOGOS", pos = Vector3.new(-537.2, 80.6, -178.8) },
		{ name = "ILHA DE ARTES", pos = Vector3.new(-386.0, 76.3, -376.4) },
		{ name = "ILHA DE FESTA", pos = Vector3.new(-31.4, 113.7, -443.8) },
		{ name = "ILHA DA IGREJA", pos = Vector3.new(301.5, 97.5, -69.1) },
		{ name = "OBSERVATORIO", pos = Vector3.new(-103.5, 118.5, 338.3) },
		{ name = "ILHA DA CAVERNA", pos = Vector3.new(-319.3, -59.2, 593.3) },
		{ name = "PALCO 1", pos = Vector3.new(-110.0, 64.1, 139.2) },
		{ name = "PALCO 2", pos = Vector3.new(58.6, 64.7, 474.7) },
		{ name = "PALCO 3", pos = Vector3.new(190.8, 68.2, -271.3) },
	}
	local rows = {} -- cards desenhados (para refazer a lista)
	local toastClear = 0

	-- ---------- salvos (um arquivo por executor, separado por PlaceId) ----------
	local function loadSaved()
		saved = {}
		if not canFile then
			return
		end
		pcall(function()
			if isfile(FILE) then
				local data = HttpService:JSONDecode(readfile(FILE))
				local mine = type(data) == "table" and data[placeKey]
				if type(mine) == "table" then
					for _, item in ipairs(mine) do
						if type(item) == "table" and type(item.name) == "string" and tonumber(item.x) and tonumber(item.y) and tonumber(item.z) then
							saved[#saved + 1] = { name = item.name, pos = Vector3.new(item.x, item.y, item.z) }
						end
					end
				end
			end
		end)
	end
	local function writeSaved()
		if not canFile then
			return false
		end
		return (pcall(function()
			local data = {}
			if isfile(FILE) then
				local ok, old = pcall(function()
					return HttpService:JSONDecode(readfile(FILE))
				end)
				if ok and type(old) == "table" then
					data = old
				end
			end
			local list = {}
			for _, item in ipairs(saved) do
				list[#list + 1] = { name = item.name, x = item.pos.X, y = item.pos.Y, z = item.pos.Z }
			end
			data[placeKey] = list
			writefile(FILE, HttpService:JSONEncode(data))
		end))
	end

	-- ---------- achar ilhas no mapa ----------
	-- Nome vem do que está escrito no jogo (placas "Ilha ..." ou modelos chamados "Ilha ..."/"Island ...").
	local function cleanName(text)
		text = tostring(text or "")
		text = text:gsub("<[^>]->", ""):gsub("%s+", " ")
		text = text:match("^%s*(.-)%s*$") or ""
		return text
	end
	local function looksLikeIsland(text)
		local lower = text:lower()
		if #lower < 6 or #lower > 40 then
			return false
		end
		return lower:match("^ilha%f[%A]") ~= nil or lower:match("^island%f[%A]") ~= nil
	end
	local function partPosition(part)
		local ok, position = pcall(function()
			return part.CFrame.Position
		end)
		return ok and position or nil
	end
	local function modelPosition(model)
		local ok, position = pcall(function()
			return model:GetPivot().Position
		end)
		if ok and position then
			return position
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				return partPosition(d)
			end
		end
		return nil
	end
	local function signPosition(label)
		local gui = label:FindFirstAncestorWhichIsA("SurfaceGui") or label:FindFirstAncestorWhichIsA("BillboardGui")
		if not gui then
			return nil
		end
		local adornee = gui.Adornee or gui.Parent
		if adornee and adornee:IsA("BasePart") then
			return partPosition(adornee)
		end
		return nil
	end

	local function scan()
		local result, seen = {}, {}
		local function add(name, position, source)
			local key = name:lower()
			if position and not seen[key] then
				seen[key] = true
				result[#result + 1] = { name = name, pos = position, source = source }
			end
		end
		local step = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			step = step + 1
			if step % 2000 == 0 then
				task.wait()
				if not alive then
					return result
				end
			end
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				local name = cleanName(d.Text)
				if looksLikeIsland(name) then
					add(name, signPosition(d), "placa")
				end
			elseif d:IsA("Model") or d:IsA("Folder") then
				local name = cleanName(d.Name)
				if looksLikeIsland(name) then
					add(name, d:IsA("Model") and modelPosition(d) or nil, "mapa")
				end
			end
		end
		table.sort(result, function(a, b)
			return a.name:lower() < b.name:lower()
		end)
		return result
	end

	-- ---------- teleporte ----------
	local function teleportTo(position)
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return false
		end
		root.CFrame = CFrame.new(position + Vector3.new(0, 6, 0))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		return true
	end

	-- ---------- interface ----------
	local list = tab.List
	local order = 0
	local function nextOrder()
		order = order + 1
		return order
	end

	local function header(text)
		local h = label(list, "Section_" .. text, text, 22, THEME.Ink)
		h.LayoutOrder = nextOrder()
		h.Size = UDim2.new(1, 0, 0, 30)
		h.TextXAlignment = Enum.TextXAlignment.Left
		return h
	end

	local function smallButton(parent, text, width, color)
		local b = Instance.new("TextButton")
		b.Name = "Btn_" .. text
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Size = UDim2.fromOffset(width, 34)
		b.BackgroundColor3 = color or THEME.GreenDark
		b.BorderSizePixel = 0
		b.AutoButtonColor = false
		b.Text = text
		b.Font = THEME.Font
		b.TextSize = 18
		b.TextColor3 = THEME.White
		round(b, 12)
		b.Parent = parent
		pressable(b, 0.92, 1.06)
		return b
	end

	local function flash(button, text)
		local original = button.Text
		button.Text = text
		task.delay(1.2, function()
			if button.Parent then
				button.Text = original
			end
		end)
	end

	local function row(name, subtitle, onTeleport, onDelete)
		local card = Instance.new("Frame")
		card.Name = "Ilha_" .. name
		card.LayoutOrder = nextOrder()
		card.Size = UDim2.new(1, 0, 0, 58)
		card.BackgroundColor3 = THEME.Green
		card.BorderSizePixel = 0
		round(card, 14)
		card.Parent = list
		local title = label(card, "Name", name, 20, THEME.Ink)
		title.Position = UDim2.fromOffset(16, 6)
		title.Size = UDim2.new(1, onDelete and -190 or -110, 0, 26)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		local sub = label(card, "Source", subtitle, 14, THEME.Ink)
		sub.Position = UDim2.fromOffset(16, 32)
		sub.Size = UDim2.new(1, onDelete and -190 or -110, 0, 18)
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextTransparency = 0.2
		local go = smallButton(card, "TP", 70)
		go.Position = UDim2.new(1, -14, 0.5, 0)
		go.MouseButton1Click:Connect(function()
			flash(go, onTeleport() and "OK!" or "N/D")
		end)
		if onDelete then
			local del = smallButton(card, "X", 44, Color3.fromRGB(190, 40, 52))
			del.Position = UDim2.new(1, -92, 0.5, 0)
			del.MouseButton1Click:Connect(onDelete)
		end
		rows[#rows + 1] = card
		return card
	end

	local emptyNote
	local function redraw()
		for _, card in ipairs(rows) do
			card:Destroy()
		end
		rows = {}
		if emptyNote then
			emptyNote:Destroy()
			emptyNote = nil
		end
		order = 4 -- depois do cabeçalho, do campo de nome e do botão de atualizar
		if placeKey == PRESET_PLACE then
			for _, item in ipairs(PRESETS) do
				row(item.name, "ponto fixo do Park Voice", function()
					return teleportTo(item.pos)
				end)
			end
		end
		for _, item in ipairs(saved) do
			row(item.name, "salva por você", function()
				return teleportTo(item.pos)
			end, function()
				for i, s in ipairs(saved) do
					if s == item then
						table.remove(saved, i)
						break
					end
				end
				writeSaved()
				redraw()
			end)
		end
		for _, item in ipairs(found) do
			row(item.name, item.source == "placa" and "achada pela placa do mapa" or "achada no mapa", function()
				return teleportTo(item.pos)
			end)
		end
		if #saved == 0 and #found == 0 and placeKey ~= PRESET_PLACE then
			emptyNote = label(list, "Note", scanning and "Procurando ilhas no mapa..." or "Nenhuma ilha achada ainda. Chegue perto de uma e aperte Atualizar, ou salve sua posição acima.", 16, THEME.Muted)
			emptyNote.LayoutOrder = nextOrder()
			emptyNote.Size = UDim2.new(1, 0, 0, 48)
			emptyNote.TextWrapped = true
		end
	end

	header("Ilhas")

	-- nome + salvar posição atual
	local saveCard = Instance.new("Frame")
	saveCard.Name = "SaveCard"
	saveCard.LayoutOrder = nextOrder()
	saveCard.Size = UDim2.new(1, 0, 0, 54)
	saveCard.BackgroundColor3 = THEME.Paper
	saveCard.BorderSizePixel = 0
	round(saveCard, 14)
	border(saveCard, THEME.Brown, 3)
	saveCard.Parent = list
	local nameBox = Instance.new("TextBox")
	nameBox.Name = "Input"
	nameBox.BackgroundTransparency = 1
	nameBox.Position = UDim2.fromOffset(14, 0)
	nameBox.Size = UDim2.new(1, -160, 1, 0)
	nameBox.Font = THEME.Font
	nameBox.TextSize = 19
	nameBox.TextColor3 = THEME.Ink
	nameBox.PlaceholderText = "Nome da ilha"
	nameBox.PlaceholderColor3 = THEME.Muted
	nameBox.Text = ""
	nameBox.ClearTextOnFocus = false
	nameBox.TextXAlignment = Enum.TextXAlignment.Left
	nameBox.Parent = saveCard
	local saveButton = smallButton(saveCard, "SALVAR", 120)
	saveButton.Position = UDim2.new(1, -10, 0.5, 0)

	local refreshButton = Instance.new("TextButton")
	refreshButton.Name = "Refresh"
	refreshButton.LayoutOrder = nextOrder()
	refreshButton.Size = UDim2.new(1, 0, 0, 44)
	refreshButton.BackgroundColor3 = THEME.GreenDark
	refreshButton.BorderSizePixel = 0
	refreshButton.AutoButtonColor = false
	refreshButton.Text = "Atualizar lista"
	refreshButton.Font = THEME.Font
	refreshButton.TextSize = 20
	refreshButton.TextColor3 = THEME.White
	round(refreshButton, 14)
	refreshButton.Parent = list
	pressable(refreshButton, 0.97, 1.02)

	local function refresh()
		if scanning then
			return
		end
		scanning = true
		refreshButton.Text = "Procurando..."
		redraw()
		task.spawn(function()
			local ok, result = pcall(scan)
			scanning = false
			if alive then
				found = ok and result or found
				refreshButton.Text = "Atualizar lista"
				redraw()
			end
		end)
	end

	saveButton.MouseButton1Click:Connect(function()
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			flash(saveButton, "N/D")
			return
		end
		local name = cleanName(nameBox.Text)
		if name == "" then
			name = "Ilha " .. tostring(#saved + 1)
		end
		saved[#saved + 1] = { name = name:sub(1, 40), pos = root.CFrame.Position }
		nameBox.Text = ""
		writeSaved()
		redraw()
		flash(saveButton, "OK!")
	end)
	refreshButton.MouseButton1Click:Connect(refresh)

	loadSaved()
	redraw()
	refresh()

	featureApi.ilhasCleanup = function()
		alive = false
	end
end

-- ===================== aba Auto (portada do Lua UI) =====================
__PV_STAGE = "auto"
do
	local tab = tabs["Auto"]
	local HttpService = ref(game:GetService("HttpService"))
	local Reg = { unloading = false }
	local orderCounter = 0
	local function nextOrder()
		orderCounter = orderCounter + 1
		return orderCounter
	end
	local offSetters = {}

	-- aviso curto (placa verde escura com borda amarela, igual às placas do mapa)
	local toast = Instance.new("Frame")
	toast.Name = "AutoToast"
	toast.AnchorPoint = Vector2.new(0.5, 1)
	toast.Position = UDim2.new(0.5, 0, 1, -24)
	toast.Size = UDim2.fromOffset(0, 40)
	toast.AutomaticSize = Enum.AutomaticSize.X
	toast.BackgroundColor3 = THEME.SignBoard
	toast.BorderSizePixel = 0
	toast.Visible = false
	toast.ZIndex = 100
	round(toast, 14)
	border(toast, THEME.SignBorder, 3)
	local toastPad = Instance.new("UIPadding")
	toastPad.PaddingLeft = UDim.new(0, 16)
	toastPad.PaddingRight = UDim.new(0, 16)
	toastPad.Parent = toast
	local toastText = label(toast, "Text", "", 18, THEME.SignText)
	toastText.AutomaticSize = Enum.AutomaticSize.X
	toastText.Size = UDim2.fromOffset(0, 40)
	toastText.ZIndex = 101
	toast.Parent = gui
	local toastToken = 0
	local function Toast(title, message)
		toastToken = toastToken + 1
		local mine = toastToken
		toastText.Text = tostring(title) .. ": " .. tostring(message)
		toast.Visible = true
		task.delay(3.2, function()
			if toastToken == mine and toast.Parent then
				toast.Visible = false
			end
		end)
	end

	local Lib = {}
	function Lib.Section(page, text)
		local header = label(page, "Section_" .. text, text, 22, THEME.Ink)
		header.LayoutOrder = nextOrder()
		header.Size = UDim2.new(1, 0, 0, 30)
		header.TextXAlignment = Enum.TextXAlignment.Left
		return header
	end
	function Lib.Toggle(page, text, desc, default, onChange)
		local card, set, getOn = toggleCard(page, nextOrder(), text, onChange)
		card.Name = "Toggle_" .. text
		local name = card:FindFirstChild("Name")
		name.TextTruncate = Enum.TextTruncate.AtEnd
		if desc and desc ~= "" then
			local tall = #desc > 36
			card.Size = UDim2.new(1, 0, 0, tall and 76 or 64)
			name.Position = UDim2.fromOffset(16, 6)
			name.Size = UDim2.new(1, -90, 0, 28)
			local d = label(card, "Desc", desc, 14, THEME.Ink)
			d.Position = UDim2.fromOffset(16, 34)
			d.Size = UDim2.new(1, -90, 0, tall and 36 or 22)
			d.TextXAlignment = Enum.TextXAlignment.Left
			d.TextYAlignment = Enum.TextYAlignment.Top
			d.TextWrapped = true
			d.TextTransparency = 0.12
		end
		if default then
			set(true, true)
			if featureApi.persist.get("t:" .. text) == false then
				set(false)
			end
		else
			offSetters[#offSetters + 1] = set
		end
		return set, getOn
	end
	function Lib.Select(page, text, options, default, onChange, labels)
		labels = labels or {}
		local card = Instance.new("TextButton")
		card.Name = "Select_" .. text
		card.LayoutOrder = nextOrder()
		card.Size = UDim2.new(1, 0, 0, 48)
		card.BackgroundColor3 = THEME.Green
		card.BorderSizePixel = 0
		card.AutoButtonColor = false
		card.Text = ""
		round(card, 14)
		card.Parent = page
		pressable(card, 0.97, 1.02)
		local name = label(card, "Name", text, 20, THEME.Ink)
		name.Position = UDim2.fromOffset(16, 0)
		name.Size = UDim2.new(1, -170, 1, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		local chip = Instance.new("Frame")
		chip.Name = "Chip"
		chip.AnchorPoint = Vector2.new(1, 0.5)
		chip.Position = UDim2.new(1, -14, 0.5, 0)
		chip.Size = UDim2.fromOffset(140, 30)
		chip.BackgroundColor3 = THEME.GreenDark
		chip.BorderSizePixel = 0
		pill(chip)
		chip.Parent = card
		local value = label(chip, "Value", "", 17, THEME.White)
		value.Size = UDim2.fromScale(1, 1)
		local index = 1
		for i, option in ipairs(options) do
			if option == default then
				index = i
			end
		end
		local function show()
			value.Text = labels[options[index]] or options[index]
		end
		local selectKey = "s:" .. text
		local savedOption = featureApi.persist.get(selectKey)
		if type(savedOption) == "string" and savedOption ~= options[index] then
			for i, option in ipairs(options) do
				if option == savedOption then
					index = i
					onChange(option)
				end
			end
		end
		show()
		card.MouseButton1Click:Connect(function()
			index = index % #options + 1
			show()
			featureApi.persist.set(selectKey, options[index])
			onChange(options[index])
		end)
		return card
	end
	function Lib.Note(page, text)
		local note = label(page, "Note", text, 15, THEME.Muted)
		note.LayoutOrder = nextOrder()
		note.Size = UDim2.new(1, 0, 0, 40)
		note.TextWrapped = true
		note.TextXAlignment = Enum.TextXAlignment.Left
		return note
	end
	function Lib.Button(page, text, onClick)
		local card = Instance.new("TextButton")
		card.Name = "Button_" .. text
		card.LayoutOrder = nextOrder()
		card.Size = UDim2.new(1, 0, 0, 44)
		card.BackgroundColor3 = THEME.GreenDark
		card.BorderSizePixel = 0
		card.AutoButtonColor = false
		card.Text = ""
		round(card, 14)
		card.Parent = page
		pressable(card, 0.97, 1.02)
		local name = label(card, "Name", text, 20, THEME.White)
		name.Size = UDim2.fromScale(1, 1)
		card.MouseButton1Click:Connect(onClick)
		return card
	end

local function buildAuto(pg, Lib, Toast, track, Reg, LP, Players, RunService, HttpService, TweenService, UserInputService)
local _G = {}
local GuiService = game:GetService("GuiService")
local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)
local A = {on = {}, running = {}, method = "Automatic", openApp = true, errAt = {}, cleanup = {}, tapped = setmetatable({}, {__mode = "k"})}


local function phone()
if A.phone and A.phone.Parent then return A.phone end
for _, d in ipairs(LP:WaitForChild("PlayerGui"):GetDescendants()) do
if d.Name == "ParkPhoneUI" and d:IsA("Frame") then A.phone = d return d end
end
end
local function shown(o)
local pgui = LP:FindFirstChild("PlayerGui")
while o and o ~= pgui do
if o:IsA("GuiObject") and not o.Visible then return false end
if o:IsA("ScreenGui") and not o.Enabled then return false end
o = o.Parent
end
return o ~= nil
end
local function conns(sig)
if not getconnections then return {} end
local ok, c = pcall(getconnections, sig)
return ok and c or {}
end
local function fire(cs) for _, c in ipairs(cs) do pcall(function() c:Fire() end) end end
local function center(o)
local p, sz = o.AbsolutePosition, o.AbsoluteSize
local x, y = p.X + sz.X / 2, p.Y + sz.Y / 2
local sg = o:FindFirstAncestorOfClass("ScreenGui")
if sg and not sg.IgnoreGuiInset then
local i = GuiService:GetGuiInset()
x, y = x + i.X, y + i.Y
end
return x, y
end
local function vimClick(o)
if not VIM then return false end
local x, y = center(o)
pcall(function()
VIM:SendMouseMoveEvent(x, y, game)
VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
end)
return true
end
local function press(o)
if not (o and o.Parent) then return false end
if A.method ~= "Virtual mouse" and o:IsA("GuiButton") then
for _, sig in ipairs({"MouseButton1Click", "Activated"}) do
local cs = conns(o[sig])
if #cs > 0 then fire(cs) return true end
end
if A.method == "Direct" then
fire(conns(o.MouseButton1Down)) fire(conns(o.MouseButton1Up))
return true
end
end
return vimClick(o)
end
local held
local function holdDown(o)
if held == o then return end
if held then
local h = held
held = nil
local cs = conns(h.MouseButton1Up)
if A.method ~= "Virtual mouse" and #cs > 0 then fire(cs)
elseif VIM then local x, y = center(h) pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, game, 1) end) end
end
held = o
if not o then return end
local cs = conns(o.MouseButton1Down)
if A.method ~= "Virtual mouse" and #cs > 0 then fire(cs)
elseif VIM then
local x, y = center(o)
pcall(function() VIM:SendMouseMoveEvent(x, y, game) VIM:SendMouseButtonEvent(x, y, 0, true, game, 1) end)
end
end
local function base(n)
local p = phone()
return p and p:FindFirstChild(n)
end
local function ensureOpen(app, baseName)
local b = base(baseName)
if b and shown(b) then return b end
if A.openApp and os.clock() > (A.openAt or 0) then
local bb = base("BaseButtons")
if bb and shown(bb) then
local btn = bb:FindFirstChild(app)
if btn then A.openAt = os.clock() + 1.2 press(btn) end
end
end
return nil
end
local function bright(c) return (c.R + c.G + c.B) / 3 end

A.autoRestart = true
function A.restartIfOver(b)
if not (A.autoRestart and b) then return end
local now = os.clock()
if now - (A.restartAt or 0) < 1.6 or now - (A.restartScan or 0) < 0.5 then return end
A.restartScan = now
for _, d in ipairs(b:GetDescendants()) do
if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 10 and shown(d) then
local t = string.lower((d:IsA("TextButton") and d.Text or "") .. " " .. d.Name)
if string.find(t, "again") or string.find(t, "retry") or string.find(t, "restart") or string.find(t, "play") or string.find(t, "novamente")
or string.find(t, "tentar") or string.find(t, "jogar") or string.find(t, "reiniciar") or string.find(t, "iniciar") or string.find(t, "start") or string.find(t, "recome") then
A.restartAt = now
press(d)
return
end
end
end
end

function A.badTarget(o)
local n = string.lower(o.Name)
if string.find(n, "bomb") or string.find(n, "skull") or string.find(n, "bad") or string.find(n, "trap") or string.find(n, "enemy")
or string.find(n, "mine") or string.find(n, "danger") or string.find(n, "poison") then return true end
local p = o.Parent
if p and p ~= o and string.find(string.lower(p.Name), "bomb") then return true end
return false
end

function A.liveTarget(o, area)
if o:IsA("ImageLabel") or o:IsA("ImageButton") then
if o.ImageTransparency > 0.85 and o.BackgroundTransparency > 0.85 then return false end
elseif o:IsA("GuiObject") then
if o.BackgroundTransparency > 0.95 and not o:IsA("TextLabel") and not o:IsA("TextButton") then return false end
end
local c = o.AbsolutePosition + o.AbsoluteSize / 2
local ap, asz = area.AbsolutePosition, area.AbsoluteSize
return c.X >= ap.X and c.Y >= ap.Y and c.X <= ap.X + asz.X and c.Y <= ap.Y + asz.Y
end


-- ===== Jogos do celular (ParkPhoneGames): o bot lê o estado do próprio jogo e manda a entrada pelo jogo =====
local PH = {openAt = 0, scanAt = 0, playAt = 0, whackAt = setmetatable({}, {__mode = "k"})}
A.PH = PH
local GAME = {snake = "Snake", pong = "Pong", stroop = "Stroop", sim = "Simon", slide = "Slide", memory = "Memory", flap = "Flappy", whack = "Whack", bubble = "Bubble"}
local KEYOF = {}
for k, n in pairs(GAME) do KEYOF[n] = k end
local getUp = getupvalues or (debug and debug.getupvalues)

local function ups(fn)
if type(fn) ~= "function" or not getUp then return {} end
local ok, t = pcall(getUp, fn)
return (ok and type(t) == "table") and t or {}
end
local function hasKeys(t, keys)
if type(t) ~= "table" then return false end
for _, k in ipairs(keys) do if rawget(t, k) == nil then return false end end
return true
end
local function upState(jogo, keys, names)
for _, nm in ipairs(names) do
for _, v in pairs(ups(jogo[nm])) do if hasKeys(v, keys) then return v end end
end
if getgc then
local ck = table.concat(keys, ",")
local c = PH.gcCache and PH.gcCache[ck]
if c and os.clock() < c.exp then return c.v end
local found
for _, t in ipairs(getgc(true)) do if hasKeys(t, keys) then found = t end end
PH.gcCache = PH.gcCache or {}
PH.gcCache[ck] = {v = found, exp = os.clock() + 1.5}
return found
end
end

local function sessionValid(x)
if type(x) ~= "table" then return false end
local r, j, e = rawget(x, "root"), rawget(x, "jogo"), rawget(x, "estado")
return typeof(r) == "Instance" and r.Parent ~= nil and r:IsDescendantOf(game) and type(j) == "table" and type(e) == "string" and type(rawget(x, "nome")) == "string" and KEYOF[x.nome] ~= nil and type(j.passo) == "function"
end
local function liveSession(nome)
local s = PH.sess
if sessionValid(s) and (not nome or s.nome == nome) then return s end
PH.sess = nil
if not getgc or os.clock() < PH.scanAt then return nil end
PH.scanAt = os.clock() + 0.4
for _, t in ipairs(getgc(true)) do
if type(t) == "table" and rawget(t, "nome") ~= nil and sessionValid(t) and (not nome or t.nome == nome) then
PH.sess = t
return t
end
end
end

local function hudButton()
if PH.hud and PH.hud.Parent then return PH.hud end
for _, d in ipairs(LP:WaitForChild("PlayerGui"):GetDescendants()) do
if d.Name == "ParkPhoneButton" and d:IsA("GuiButton") then PH.hud = d return d end
end
end
local function openApp(key)
if not A.openApp or os.clock() < PH.openAt then return end
PH.openAt = os.clock() + 1.3
local ui = phone()
if not (ui and shown(ui)) then
local h = hudButton()
if h then press(h) end
return
end
local bb = ui:FindFirstChild("BaseButtons")
local btn = bb and bb:FindFirstChild(GAME[key] .. "App")
if btn then press(btn) end
end
local function pressPlay(S)
if os.clock() < PH.playAt then return end
for _, d in ipairs(S.root:GetDescendants()) do
if d:IsA("TextLabel") and d.Text == "Play" and d.Visible and d.Parent and d.Parent:IsA("GuiButton") and shown(d.Parent) then
PH.playAt = os.clock() + 1.0
press(d.Parent)
return
end
end
end
local function phoneStep(key, tick)
return function()
local S = liveSession(GAME[key])
if not S then openApp(key) task.wait(0.25) return end
if S.estado == "jogando" then tick(S) return end
if S.estado == "inicio" or A.autoRestart then pressPlay(S) end
task.wait(0.15)
end
end
local function tecla(S, nome) pcall(S.jogo.tecla, nome, true) end
local function running(S, key) return A.on[key] and not Reg.unloading and sessionValid(S) and S.estado == "jogando" end

-- ---------- Snake (grade 12x14, estado: corpo/fruta/dx/dy/fila) ----------
local DNAME = {{-1, 0, "esq"}, {1, 0, "dir"}, {0, -1, "cima"}, {0, 1, "baixo"}}
function PH.snakeNext(corpo, fruta, C, L)
local n = #corpo
local function key(x, y) return (y - 1) * C + x end
-- o jogo confere a colisão contra o corpo inteiro (rabo incluso) antes de andar: no passo t a célula de índice i ainda está ocupada se t <= n - i + 1
local function bfs(sx, sy, tx, ty, body)
local m = #body
local idxAt = {}
for i = 1, m do idxAt[key(body[i][1], body[i][2])] = i end
local prev, q, qi, dist = {[key(sx, sy)] = false}, {{sx, sy}}, 1, {[key(sx, sy)] = 0}
while qi <= #q do
local c = q[qi] qi = qi + 1
local ck = key(c[1], c[2])
if c[1] == tx and c[2] == ty and ck ~= key(sx, sy) then
local path, cx, cy, k = {}, tx, ty, ck
while prev[k] do
table.insert(path, 1, {cx, cy})
local p = prev[k]
cx, cy = p[1], p[2]
k = key(cx, cy)
end
return path
end
local step = dist[ck] + 1
for _, d in ipairs(DNAME) do
local nx, ny = c[1] + d[1], c[2] + d[2]
if nx >= 1 and nx <= C and ny >= 1 and ny <= L then
local k2 = key(nx, ny)
local i = idxAt[k2]
if prev[k2] == nil and (not i or step > m - i + 1) then prev[k2] = c dist[k2] = step q[#q + 1] = {nx, ny} end
end
end
end
end
local body = {}
for i = 1, n do body[i] = {corpo[i].x, corpo[i].y} end
local head = corpo[1]
local function firstStep(path) return path[1][1] - head.x, path[1][2] - head.y end
if fruta then
local path = bfs(head.x, head.y, fruta.x, fruta.y, body)
if path and #path > 0 then
local cells = {}
for i = #path, 1, -1 do cells[#cells + 1] = path[i] end
for i = 1, n do cells[#cells + 1] = body[i] end
local nb = {}
for i = 1, math.min(#cells, n + 1) do nb[i] = cells[i] end
local nt = nb[#nb]
if #nb >= 2 and bfs(nb[1][1], nb[1][2], nt[1], nt[2], nb) then return firstStep(path) end
end
end
local tp = bfs(head.x, head.y, body[n][1], body[n][2], body)
if tp and #tp > 0 then return firstStep(tp) end
local idxAt = {}
for i = 1, n do idxAt[key(body[i][1], body[i][2])] = true end
local best, bd = -1, nil
for _, d in ipairs(DNAME) do
local nx, ny = head.x + d[1], head.y + d[2]
if nx >= 1 and nx <= C and ny >= 1 and ny <= L and not idxAt[key(nx, ny)] then
local seen, st, area = {[key(nx, ny)] = true}, {{nx, ny}}, 0
while #st > 0 do
local c = table.remove(st)
area = area + 1
for _, e in ipairs(DNAME) do
local ax, ay = c[1] + e[1], c[2] + e[2]
local k = key(ax, ay)
if ax >= 1 and ax <= C and ay >= 1 and ay <= L and not seen[k] and not idxAt[k] then seen[k] = true st[#st + 1] = {ax, ay} end
end
end
if area > best then best, bd = area, d end
end
end
if bd then return bd[1], bd[2] end
return nil
end
local function snakeTick(S)
local st = upState(S.jogo, {"corpo", "fruta", "dx", "dy", "fila"}, {"pontos", "passo"})
if not st or #st.fila > 0 or not st.corpo[1] then return end
if PH.snakeSt ~= st then PH.snakeSt, PH.snakeSig = st, nil end
local h = st.corpo[1]
local sig = h.x .. "," .. h.y .. "#" .. #st.corpo
if PH.snakeSig == sig then return end
local dx, dy = PH.snakeNext(st.corpo, st.fruta, 12, 14)
PH.snakeSig = sig
if not dx or (dx == st.dx and dy == st.dy) then return end
for _, d in ipairs(DNAME) do if d[1] == dx and d[2] == dy then tecla(S, d[3]) end end
end

-- ---------- Pong (estado: eu/rival/x/y/vx/vy; toque(x) define o alvo da raquete) ----------
function PH.pongTarget(st)
local lo, hi = 0.025, 0.975
local w = hi - lo
local function refl(x)
local k = math.floor((x - lo) / w)
local u = (x - lo) - k * w
if k % 2 == 1 then u = w - u end
return lo + u, k % 2 == 1
end
local x, vx, fl = st.x, st.vx, false
if st.vy <= 0 then
x, fl = refl(x + vx * math.max(0, (st.y - 0.06) / -st.vy))
if fl then vx = -vx end
x, fl = refl(x + vx * (0.88 / (-st.vy + 0.04)))
else
x, fl = refl(x + vx * ((0.94 - st.y) / st.vy))
end
local side = st.rival < 0.5 and 1 or -1
return math.clamp(x - side * 0.08, 0.12, 0.88)
end
local function pongTick(S)
local st = upState(S.jogo, {"eu", "rival", "x", "y", "vx", "vy"}, {"passo", "nova"})
if not st then return end
local tg = PH.pongTarget(st)
if not PH.pongLast or math.abs(tg - PH.pongLast) > 0.008 then
PH.pongLast = tg
pcall(S.jogo.toque, 12 + tg * 376)
end
end

-- ---------- Flappy (Voo: y/vy/troncos/voando; toque = bater asa) ----------
function PH.flapWant(st, now, last)
if not st.voando then return true end
if now - last < 0.05 then return false end
local PESO, PULO, VEL, LARGO, BICHO, X, VAO, CHAO = 1.05, -0.42, 0.22, 0.13, 0.1, 0.28, 0.32, 0.9
local sp = math.clamp(((st.pontos or 0) - 180) / 70, 0, 1) * 2.5 + 1
local mid, nearest = 0.45, nil
for _, tr in ipairs(st.troncos) do
if tr.x + LARGO / 2 > X - 0.03 and (not nearest or tr.x < nearest.x) then nearest = tr end
end
if nearest then mid = nearest.meio end
-- tenta manter um nível c: bate asa quando passaria dele; devolve em que passo bate em algo e se bateu asa no passo 0
local function sim(c)
local y, vy, dt = st.y, st.vy, 0.02
local first = false
for i = 0, 79 do
local flap = (y + vy * 0.12) > c and vy > -0.12
if i == 0 then first = flap end
if flap then vy = PULO end
vy = vy + PESO * dt
y = y + vy * dt
if y < 0 then y, vy = 0, 0 end
if y >= CHAO - 0.03 then return i, first end
local tt = (i + 1) * dt
for _, tr in ipairs(st.troncos) do
local tx = tr.x - VEL * sp * tt
if math.abs(tx - X) < BICHO * 0.45 + LARGO / 2 + 0.01 and math.abs(y - tr.meio) > VAO / 2 - 0.03 then return i, first end
end
end
return 80, first
end
local bestS, bestD, bestFlap = -1, 9, false
for k = 0, 14 do
local c = 0.12 + k * 0.05
local s, f = sim(c)
local d = math.abs(c - mid)
if s > bestS or (s == bestS and d < bestD) then bestS, bestD, bestFlap = s, d, f end
end
return bestFlap
end
local function flapTick(S)
local st = upState(S.jogo, {"y", "vy", "troncos", "voando", "falta"}, {"pontos", "tecla"})
if not st then return end
local now = os.clock()
if PH.flapWant(st, now, PH.flapAt or 0) then
PH.flapAt = now
pcall(S.jogo.toque)
end
end

-- ---------- Memória (cartas conhecidas no estado; toque(x,y) vira a carta) ----------
local function cardXY(i) return 16 + ((i - 1) % 4) * 92 + 40, 146 + math.floor((i - 1) / 4) * 106 + 50 end
local function memoryTick(S)
local st = upState(S.jogo, {"cartas", "aberta", "achada", "jogadas", "pares"}, {"passo", "nova"})
if not st or #st.cartas < 2 then task.wait(0.2) return end
local function tap(i)
local x, y = cardXY(i)
pcall(S.jogo.toque, x, y)
end
local function wait(cond, tmax)
local t0 = os.clock()
while os.clock() - t0 < tmax and running(S, "memory") do
if cond() then return true end
task.wait(0.03)
end
return cond()
end
if st.espera then wait(function() return not st.espera end, 2) end
if st.primeira then
for j, c in ipairs(st.cartas) do
if j ~= st.primeira and c == st.cartas[st.primeira] and not st.achada[j] then
tap(j)
wait(function() return st.achada[j] end, 1.5)
break
end
end
end
local seen = {}
for i, c in ipairs(st.cartas) do
if not st.achada[i] and not seen[i] then
local j
for k = i + 1, #st.cartas do if st.cartas[k] == c and not st.achada[k] then j = k break end end
if j then
seen[j] = true
if not running(S, "memory") then return end
tap(i)
wait(function() return st.aberta[i] end, 1)
task.wait(0.3)
tap(j)
if not wait(function() return st.achada[j] end, 1.5) then task.wait(0.4) end
task.wait(0.35)
end
end
end
task.wait(0.2)
end

-- ---------- Slide 15 (casas[1..16], 0 = vazio; resolve com IDA* ponderado e toca nas peças) ----------
function PH.slideSolve(casas)
local b = {}
for i = 1, 16 do b[i] = casas[i] or 0 end
local md, nb = {}, {}
for t = 1, 15 do
md[t] = {}
for p = 1, 16 do md[t][p] = math.abs(math.floor((p - 1) / 4) - math.floor((t - 1) / 4)) + math.abs((p - 1) % 4 - (t - 1) % 4) end
end
for p = 1, 16 do
local r, c, l = math.floor((p - 1) / 4), (p - 1) % 4, {}
if r > 0 then l[#l + 1] = p - 4 end
if r < 3 then l[#l + 1] = p + 4 end
if c > 0 then l[#l + 1] = p - 1 end
if c < 3 then l[#l + 1] = p + 1 end
nb[p] = l
end
local blank, h0 = 16, 0
for p = 1, 16 do
if b[p] == 0 then blank = p else h0 = h0 + md[b[p]][p] end
end
local path, nodes, limit, bound, w, solLen = {}, 0, 0, 0, 1, 0
local function dfs(g, h, bl, prev)
nodes = nodes + 1
if nodes > limit then return nil end
local f = g + w * h
if f > bound then return f end
if h == 0 then solLen = g return true end
local minf, l = math.huge, nb[bl]
for i = 1, #l do
local p = l[i]
if p ~= prev then
local t = b[p]
b[bl] = t b[p] = 0
path[g + 1] = p
local r = dfs(g + 1, h - md[t][p] + md[t][bl], p, bl)
b[p] = t b[bl] = 0
if r == true then return true end
if r == nil then return nil end
if r < minf then minf = r end
end
end
return minf
end
for _, cfg in ipairs({{1.6, 400000}, {2.5, 400000}, {4, 600000}, {9, 3000000}}) do
w, limit, nodes = cfg[1], cfg[2], 0
bound = w * h0
while true do
local r = dfs(0, h0, blank, 0)
if r == true then
local out = {}
for i = 1, solLen do out[i] = path[i] end
return out
end
if r == nil or r == math.huge then break end
bound = r
end
end
end
local function slideTick(S)
local st = upState(S.jogo, {"vazio", "casas", "jogadas"}, {"tecla", "nova"})
if not st then return end
local plan = PH.slideSolve(st.casas)
if not plan then Toast("Auto: Slide 15", "Não consegui resolver este tabuleiro") task.wait(3) return end
for _, p in ipairs(plan) do
if not running(S, "slide") then return end
local x, y = 65 + ((p - 1) % 4) * 90, 201 + math.floor((p - 1) / 4) * 90
pcall(S.jogo.toque, x, y)
pcall(S.jogo.solta)
local t0 = os.clock()
while st.vazio ~= p and os.clock() - t0 < 0.5 and running(S, "slide") do task.wait(0.02) end
if st.vazio ~= p then return end
task.wait(0.05)
end
task.wait(0.3)
end

-- ---------- Stroop (a cor da tinta da palavra manda; baldes 3x2) ----------
local STROOP = {e2382f = 1, ["3fae3a"] = 2, ["2f78e0"] = 3, f7c81e = 4, ["9a45d1"] = 5, f5851f = 6}
local function stroopTick(S)
local lbl = PH.stroopLbl
if not (lbl and lbl.Parent and lbl:IsDescendantOf(S.root)) then
lbl = nil
local bestA = -1
for _, d in ipairs(S.root:GetDescendants()) do
if d:IsA("TextLabel") and d.Visible then
local c = d:GetAttribute("CorTexto")
if type(c) == "string" and STROOP[string.lower(c)] then
local a = d.AbsoluteSize.X * d.AbsoluteSize.Y
if a > bestA then bestA, lbl = a, d end
end
end
end
PH.stroopLbl = lbl
end
if not lbl then return end
local hex = string.lower(tostring(lbl:GetAttribute("CorTexto")))
local idx = STROOP[hex]
if not idx then return end
local key, now = lbl.Text .. "|" .. hex, os.clock()
if key == PH.stroopKey and now - (PH.stroopAt or 0) < 0.7 then return end
if now - (PH.stroopAt or 0) < 0.16 then return end
PH.stroopKey, PH.stroopAt = key, now
pcall(S.jogo.toque, 76 + ((idx - 1) % 3) * 124, 500 + math.floor((idx - 1) / 3) * 140)
end

-- ---------- Simon Diz (sequência fica no estado do jogo; 4 notas em 2x2) ----------
local SIMON_XY = {{104, 324}, {296, 324}, {104, 508}, {296, 508}}
local function simonTick(S)
local seq, phase
for _, v in pairs(ups(S.jogo.passo)) do
if type(v) == "string" and (v == "toca" or v == "vez" or v == "entre" or v == "fim") then phase = v
elseif type(v) == "table" and #v >= 1 then
local ok, n = true, 0
for k, x in pairs(v) do n = n + 1 if type(k) ~= "number" or type(x) ~= "number" or x < 1 or x > 4 then ok = false break end end
if ok and n == #v then seq = v end
end
end
if not (seq and phase) then return end
if phase ~= "vez" then PH.simonIdx = 1 return end
PH.simonIdx = PH.simonIdx or 1
local now = os.clock()
if now < (PH.simonNext or 0) then return end
local i = PH.simonIdx
local note = seq[i]
if not note then return end
if #seq >= (A.simonCap or 50) and i == 1 then note = note % 4 + 1 end
PH.simonNext = now + 0.4
PH.simonIdx = i + 1
local p = SIMON_XY[note]
pcall(S.jogo.toque, p[1], p[2])
end

-- ---------- Whack (acha o buraco com bicho visível e toca nele) ----------
local function whackTick(S)
if not S.tela then return end
local sc = S.escala and S.escala.Scale or 1
local o = S.tela.AbsolutePosition
local now = os.clock()
for _, d in ipairs(S.root:GetDescendants()) do
if d:IsA("Frame") and d.ClipsDescendants and d.Visible then
local sz = d.AbsoluteSize
if math.abs(sz.X / sc - 120) < 3 and math.abs(sz.Y / sc - 108) < 3 then
local live = false
for _, c in ipairs(d:GetChildren()) do if c:IsA("GuiObject") and c.Visible then live = true break end end
if live and now > (PH.whackAt[d] or 0) then
PH.whackAt[d] = now + 0.45
local cx, cy = d.AbsolutePosition.X + sz.X / 2, d.AbsolutePosition.Y + sz.Y / 2
pcall(S.jogo.toque, (cx - o.X) / sc, (cy - o.Y) / sc + 40)
end
end
end
end
end

-- ---------- Bubble (lista de bolhas fica no estado; toque(x,y) estoura) ----------
local function bubbleTick(S)
local n = 0
for _, v in pairs(ups(S.jogo.toque)) do
if type(v) == "table" then
for _, e in ipairs(v) do
if type(e) == "table" and type(e.px) == "number" and type(e.py) == "number" and typeof(e.f) == "Instance" and e.f.Visible and e.py > 130 and e.py < 650 then
pcall(S.jogo.toque, e.px, e.py)
n = n + 1
if n >= 3 then return end
end
end
end
end
end


local RS = game:GetService("ReplicatedStorage")
local function fishMods()
if A.ffInfo and A.ffMod then return A.ffMod, A.ffInfo end
local ok, m = pcall(function() return require(RS.Shared.UI.HUD.FishFight) end)
local ok2, info = pcall(function() return require(RS.Shared.Modules.Information.fishFightInfo) end)
if ok and ok2 and type(m) == "table" and type(info) == "table" then A.ffMod, A.ffInfo = m, info end
return A.ffMod, A.ffInfo
end
local function fightSession()
local m = fishMods()
if not (m and m.init) then return nil end
local gu = getupvalues or (debug and debug.getupvalues)
if not gu then error("seu executor não tem getupvalues") end
local ok, ups = pcall(gu, m.init)
if not ok or type(ups) ~= "table" then return nil end
for _, v in pairs(ups) do
if type(v) == "table" and rawget(v, "phase") ~= nil and rawget(v, "progress") ~= nil then return v end
end
end
local function findRod()
local function pick(c)
if not c then return nil end
for _, t in ipairs(c:GetChildren()) do
if t:IsA("Tool") then
local n = string.lower(t.Name)
if string.find(n, "rod") or string.find(n, "vara") or string.find(n, "fish") then return t end
end
end
end
local ch = LP.Character
return pick(ch), pick(LP:FindFirstChild("Backpack"))
end
local function fishStep()
local F = A.fish or {castAt = 0, fightSeen = 0}
A.fish = F
local now = os.clock()
local s = fightSession()
local m, info = fishMods()
if not info then error("não achei o módulo de pesca") end
if s and s.phase ~= "done" then
F.fightSeen = now
F.castAt = 0
if s.phase == "fight" then
if F.sess ~= s then
F.sess = s
F.rate = info.FillRate(s.pattern, s.fish, s.skills or {}) or 5
F.t = now
Toast("Pesca", tostring(s.pattern) .. " · " .. tostring(s.fish))
end
local dt = math.min(now - (F.t or now), 0.1)
F.t = now
s.progress = math.min(100, (s.progress or 0) + F.rate * (A.fishMul or 1.5) * dt)
s.tension = 0
end
return
end
F.sess, F.t = nil, nil
if LP:GetAttribute("fishingState") == "battle" and now - (F.warn2 or 0) > 4 then
F.warn2 = now
Toast("Pesca", "Luta aberta, mas não achei a sessão (getupvalues)")
end
if not A.castFish then return end
if LP:GetAttribute("fishingState") == "battle" or LP:GetAttribute("autoFishing") then return end
if now - F.fightSeen < 3 then return end
local inHand, inBag = findRod()
local rod = inHand
if not rod and inBag then
local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
if hum then pcall(function() hum:EquipTool(inBag) end) end
F.castAt = 0
task.wait(0.6)
return
end
if not rod then return end
local function water()
local ch = LP.Character
local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
if not hrp then return false end
local p = RaycastParams.new()
p.FilterType = Enum.RaycastFilterType.Exclude
p.FilterDescendantsInstances = {ch}
local r = workspace:Raycast((hrp.CFrame * CFrame.new(0, 0, -20)).Position, Vector3.new(0, -30, 0), p)
return r ~= nil and r.Material == Enum.Material.Water
end
local function cast()
if not water() then
if now - (F.warn or 0) > 6 then F.warn = now Toast("Pesca", "Sem água 20 passos à frente") end
return false
end
pcall(function() rod:Activate() end)
return true
end
if F.castAt == 0 then
if cast() then F.castAt = now end
end
end
A.cleanup.fish = function() A.fish = nil end


local STEPS = {snake = {phoneStep("snake", snakeTick), 0}, pong = {phoneStep("pong", pongTick), 0}, stroop = {phoneStep("stroop", stroopTick), 0}, sim = {phoneStep("sim", simonTick), 0},
slide = {phoneStep("slide", slideTick), 0}, memory = {phoneStep("memory", memoryTick), 0}, flap = {phoneStep("flap", flapTick), 0}, fish = {fishStep, 0}, whack = {phoneStep("whack", whackTick), 0}, bubble = {phoneStep("bubble", bubbleTick), 0}}
local NAMES = {snake = "Snake", pong = "Pong", stroop = "Stroop", sim = "Simon Diz", slide = "Slide 15", memory = "Memória", flap = "Flappy", fish = "Pesca automática", whack = "Caça-toupeira", bubble = "Bubble Pop"}
local function start(key)
if A.running[key] then return end
A.running[key] = true
task.spawn(function()
while A.on[key] and not Reg.unloading do
local ok, err = pcall(STEPS[key][1])
if not ok and os.clock() - (A.errAt[key] or 0) > 8 then
A.errAt[key] = os.clock()
Toast("Auto: " .. NAMES[key], string.sub(tostring(err), 1, 90))
end
task.wait(STEPS[key][2])
end
A.running[key] = false
if A.cleanup[key] then pcall(A.cleanup[key]) end
pcall(holdDown, nil)
end)
end
local DESCS = {snake = "Come a comida sem bater em si mesma", pong = "Move a raquete até a bola", stroop = "Acerta a cor da palavra", sim = "Repete a sequência de cores",
slide = "Resolve o quebra-cabeça de 15 peças", memory = "Vira e combina os pares", flap = "Passa pelos canos sozinho", fish = "Lança a vara e vence a luta do peixe",
whack = "Acerta só as toupeiras, nunca as bombas", bubble = "Estoura as bolhas"}
local function bot(key)
Lib.Toggle(pg, NAMES[key], DESCS[key], false, function(v)
A.on[key] = v
if v then start(key) end
end)
end
Lib.Section(pg, "Jogos do celular")
do
local mine = {}
Lib.Toggle(pg, "Jogar o jogo aberto", "Liga sozinho o bot do jogo que estiver aberto no celular", false, function(v)
A.autoAll = v
if not v then
for k in pairs(mine) do A.on[k] = false mine[k] = nil end
return
end
task.spawn(function()
while A.autoAll and not Reg.unloading do
pcall(function()
local S = liveSession(nil)
local openKey = S and KEYOF[S.nome]
if openKey and not A.on[openKey] then A.on[openKey] = true mine[openKey] = true start(openKey) end
for k in pairs(mine) do
if k ~= openKey then A.on[k] = false mine[k] = nil end
end
end)
task.wait(0.3)
end
end)
end)
end
Lib.Toggle(pg, "Reiniciar ao perder", "Aperta jogar de novo quando a partida acaba", true, function(v) A.autoRestart = v end)
Lib.Select(pg, "Método de clique", {"Automatic", "Virtual mouse", "Direct"}, "Automatic", function(o) A.method = o end, {Automatic = "Automático", ["Virtual mouse"] = "Mouse virtual", Direct = "Direto"})
Lib.Section(pg, "Escolher o jogo")
for _, k in ipairs({"snake", "pong", "stroop", "sim", "slide", "memory", "flap", "whack", "bubble"}) do bot(k) end
A.castFish = true
A.fishMul = 1.5
Lib.Section(pg, "Pesca")
bot("fish")
Lib.Toggle(pg, "Lançar a vara sozinho", "Equipa a vara e lança na água à frente", true, function(v) A.castFish = v end)

-- venda de peixes sem ir ao NPC: chamada gravada pelo dump (FireServer "sellFish")
do
	local sellRemote = nil
	local function getSellRemote()
		if sellRemote and sellRemote.Parent then return sellRemote end
		local node = game:GetService("ReplicatedStorage")
		for _, name in ipairs({"Shared", "Modules", "events", "RemoteEvent"}) do
			node = node and node:FindFirstChild(name)
		end
		if node and node:IsA("RemoteEvent") then
			sellRemote = node
			return node
		end
		return nil
	end
	local function sellAll(silent)
		local remote = getSellRemote()
		if not remote then
			if not silent then Toast("Pesca", "Não achei o remote de venda (Shared.Modules.events.RemoteEvent)") end
			return false
		end
		local ok = pcall(function() remote:FireServer("sellFish") end)
		if not silent then Toast("Pesca", ok and "Venda enviada (todos os peixes)" or "Falha ao enviar a venda") end
		return ok
	end
	local sellEvery = 15
	local sellAuto = false
	Lib.Button(pg, "Vender todos os peixes", function() sellAll(false) end)
	Lib.Toggle(pg, "Vender peixes automático", "Manda a venda de todos os peixes de tempos em tempos, sem ir ao pescador", false, function(v)
		sellAuto = v
		if v then
			task.spawn(function()
				while sellAuto and not Reg.unloading do
					sellAll(true)
					local waited = 0
					while sellAuto and not Reg.unloading and waited < sellEvery do
						task.wait(0.5)
						waited = waited + 0.5
					end
				end
			end)
		end
	end)
	Lib.Select(pg, "Vender a cada", {"5", "15", "30", "60"}, "15", function(o) sellEvery = tonumber(o) or 15 end, {["5"] = "5 segundos", ["15"] = "15 segundos", ["30"] = "30 segundos", ["60"] = "1 minuto"})
end

Lib.Section(pg, "Minigame automático")
do
local installed = false
local function install()
if installed then return true end
local ok, SC = pcall(function()
return require(game:GetService("ReplicatedStorage").Shared.Modules.SkillCheck)
end)
if not (ok and type(SC) == "table" and SC.show and SC.Pure and SC.press and SC.current) then return false end
if not SC._luaPatched then
SC._luaPatched = true
local WS = game:GetService("Workspace")
local Pure = SC.Pure
local oldShow = SC.show
SC.show = function(spec, opts)
local handle = oldShow(spec, opts)
if _G.LuaUI2_AutoSC and type(spec) == "table" then
task.spawn(function()
local okE, tEnd = pcall(Pure.endT, spec)
if not okE then return end
local first, last
local t = WS:GetServerTimeNow()
while t < tEnd do
local okJ, r = pcall(Pure.judge, spec, t)
if okJ and r == "great" then first = first or t last = t end
t = t + 0.005
end
if not first then return end
local target = (first + last) / 2
while WS:GetServerTimeNow() < target do task.wait() end
local cur = SC.current()
if _G.LuaUI2_AutoSC and cur and cur.spec == spec then SC.press() end
end)
end
return handle
end
end
installed = true
return true
end
local scSet
scSet = Lib.Toggle(pg, "Skill Check", "Aperta no meio da zona perfeita", false, function(v)
if v and not install() then
Toast("Minigame automático", "Não consegui ligar")
task.defer(function() scSet(false) end)
return
end
_G.LuaUI2_AutoSC = v
end)
end



;(function()
local CFG = {
TIME_OFFSET = 0, 
TAP_HOLD = 0.09, 
HOLD_TAIL = 0.05, 
GROUP_EPS = 0.005, 
LATE_SKIP = 0.12, 
PRO_KEEP = 0.12, 
SUSTAIN_SLACK = 0.02, 
RESCAN = 1.0, 
}
local PH = {allowNormal = false, allowPro = false, sess = nil, list = {}, idx = 1, relAt = {}, holdUntil = {}, lastScan = 0, errAt = -99,
st = {press = 0, strum = 0, late = 0, stuck = 0, skipQ = 0}}

local function isSession(t)
if type(t) ~= "table" then return false end
local ok, res = pcall(function()
return type(rawget(t, "press")) == "function" and type(rawget(t, "release")) == "function"
and type(rawget(t, "chart")) == "table" and type(rawget(t, "frets")) == "table"
and type(rawget(t, "startAt")) == "number" and type(rawget(t, "laneCount")) == "number"
and rawget(t, "over") ~= true
end)
return ok and res == true
end
local function alive(t)
local ok, res = pcall(function()
if t.over == true then return false end
local c = t.conn
if c ~= nil and c.Connected == false then return false end
return true
end)
return ok and res == true
end
local function findSession()
if type(getconnections) == "function" and debug and type(debug.getupvalues) == "function" then
local ok, cs = pcall(getconnections, RunService.RenderStepped)
if ok and type(cs) == "table" then
for _, c in ipairs(cs) do
local okF, fn = pcall(function() return c.Function end)
if okF and type(fn) == "function" then
local okU, ups = pcall(debug.getupvalues, fn)
if okU and type(ups) == "table" then
for _, v in pairs(ups) do
if isSession(v) and alive(v) then return v end
end
end
end
end
end
end
if type(getgc) == "function" then
local ok, all = pcall(getgc, true)
if ok and type(all) == "table" then
for _, v in ipairs(all) do
if type(v) == "table" and isSession(v) and alive(v) then return v end
end
end
end
return nil
end

local function modeAllowed(s)
if s.pro then return PH.allowPro end
return PH.allowNormal
end

local function releasePressed()
local s = PH.sess
if s then
for l in pairs(PH.relAt) do
if s.frets[l] then pcall(s.release, l) end
end
end
PH.relAt, PH.holdUntil = {}, {}
end

local function adopt(s)
PH.sess, PH.idx, PH.relAt, PH.holdUntil = s, 1, {}, {}
PH.st = {press = 0, strum = 0, late = 0, stuck = 0, skipQ = 0}
local list, q = {}, 0
for _, n in ipairs(s.chart) do
if type(n) == "table" and type(n.t) == "number" then

if n.q then q = q + 1 else list[#list + 1] = n end
end
end
table.sort(list, function(a, b)
if a.t ~= b.t then return a.t < b.t end
return (a.l or 0) < (b.l or 0)
end)
PH.list, PH.st.skipQ = list, q
local mode = s.pro and "Pro" or (s.advanced and "Advanced" or "Normal")
Toast("Park Hero", ("%s | %s | %d notas"):format(tostring(s.inst), mode, #list))
end

local function pressLane(s, l)
if s.frets[l] then pcall(s.release, l) end
if s.frets[l] then PH.st.stuck = PH.st.stuck + 1 return false end
local ok = pcall(s.press, l)
if ok then PH.st.press = PH.st.press + 1 end
return ok
end

local function handleSimple(s, n, T)
if n.hit or n.dead then return end
if n.t + CFG.TIME_OFFSET < T - CFG.LATE_SKIP then PH.st.late = PH.st.late + 1 return end
local l = n.l
if type(l) ~= "number" or l < 1 or l > s.laneCount then return end
if pressLane(s, l) then
local d = type(n.d) == "number" and n.d or 0
PH.relAt[l] = d > 0 and (n.t + d + CFG.HOLD_TAIL) or (T + CFG.TAP_HOLD)
end
end

local function handleProGroup(s, T)
local list = PH.list
local first = list[PH.idx]
local group = {first}
PH.idx = PH.idx + 1
while list[PH.idx] and math.abs(list[PH.idx].t - first.t) < CFG.GROUP_EPS do
group[#group + 1] = list[PH.idx]
PH.idx = PH.idx + 1
end
local needed, hasOpen, live = {}, false, 0
for _, n in ipairs(group) do
if not (n.hit or n.dead) then
live = live + 1
if n.open then hasOpen = true
elseif type(n.l) == "number" and n.l >= 1 and n.l <= s.laneCount then needed[n.l] = n end
end
end
if live == 0 then return end
if first.t + CFG.TIME_OFFSET < T - CFG.LATE_SKIP then PH.st.late = PH.st.late + 1 return end
for l = 1, s.laneCount do
if s.frets[l] and (hasOpen or not needed[l]) then
local hu = PH.holdUntil[l]
if not (hu and T < hu - CFG.SUSTAIN_SLACK) then
pcall(s.release, l)
PH.relAt[l] = nil
PH.holdUntil[l] = nil
end
end
end
for l, n in pairs(needed) do
local okPress = true
if not s.frets[l] then okPress = pressLane(s, l) end
if okPress then
local d = type(n.d) == "number" and n.d or 0
PH.relAt[l] = math.max(PH.relAt[l] or 0, n.t + (d > 0 and (d + CFG.HOLD_TAIL) or 0), T + CFG.PRO_KEEP)
if d > 0 then PH.holdUntil[l] = n.t + d end
end
end
if pcall(s.strum) then PH.st.strum = PH.st.strum + 1 end
end

local function step(dt)
local s = PH.sess
if s and not (isSession(s) and alive(s)) then
Toast("Park Hero", ("Fim: %d toques, %d palhetadas"):format(PH.st.press, PH.st.strum))
PH.sess, PH.relAt, PH.holdUntil, s = nil, {}, {}, nil
end
if s and not modeAllowed(s) then
releasePressed()
PH.sess, s = nil, nil
end
if not s then
if os.clock() - PH.lastScan < CFG.RESCAN then return end
PH.lastScan = os.clock()
local f = findSession()
if f and modeAllowed(f) then adopt(f) end
return
end
if s.loading or s.lateJoinAt or s.startAt == math.huge then return end
local T = os.clock() - s.startAt + (s.clockOff or 0)
local lead = math.clamp(dt * 0.5, 0.004, 0.03)
for l = 1, s.laneCount do
local r = PH.relAt[l]
if r and T >= r then
PH.relAt[l] = nil
PH.holdUntil[l] = nil
if s.frets[l] then pcall(s.release, l) end
end
end
local list = PH.list
while list[PH.idx] and list[PH.idx].t + CFG.TIME_OFFSET <= T + lead do
if s.pro then
handleProGroup(s, T)
else
local n = list[PH.idx]
PH.idx = PH.idx + 1
handleSimple(s, n, T)
end
if s.over then break end
end
end

function PH.start()
if PH.conn then return end
PH.lastScan = 0
PH.conn = track(RunService.RenderStepped:Connect(function(dt)
if Reg.unloading then PH.stop() return end
local ok, err = pcall(step, dt)
if not ok and os.clock() - PH.errAt > 8 then
PH.errAt = os.clock()
Toast("Park Hero", string.sub(tostring(err), 1, 70))
end
end))
end
function PH.stop()
if PH.conn then PH.conn:Disconnect() PH.conn = nil end
releasePressed()
PH.sess = nil
end

local function refresh()
if PH.allowNormal or PH.allowPro then
if not (getconnections or getgc) then
Toast("Park Hero", "O executor não tem getconnections/getgc")
end
PH.start()
else
PH.stop()
end
end

Lib.Section(pg, "Park Hero")
Lib.Toggle(pg, "Park Hero automático - Normal", "Fácil, Original e Avançado (teclas)", false, function(v)
PH.allowNormal = v
refresh()
end)
Lib.Toggle(pg, "Park Hero automático - Pro", "Modo Pro (trastes + palheta)", false, function(v)
PH.allowPro = v
refresh()
end)
local orqSet, orqGet = Lib.Toggle(pg, "Auto Orquestra", "Toca sozinho a sua parte na orquestra, sem apertar nada", false, function(v)
local sf = featureApi and featureApi.surfaces
if sf and sf.setOrquestra then sf.setOrquestra(v) end
end)
if featureApi and featureApi.cards and orqGet then
featureApi.cards.orq = { set = orqSet, get = orqGet }
end
Lib.Section(pg, "Auto Esportes")
Lib.Toggle(pg, "Auto Esportes", "Joga sozinho na ilha de esportes (entre na partida ou no treino)", false, function(v)
local sf = featureApi and featureApi.surfaces
if sf and sf.setEsportes then sf.setEsportes(v) end
end)
Lib.Toggle(pg, "TP automático (todos os esportes)", "Teleporta até a bola e ao ponto de chute ou rebatida", true, function(v)
local sf = featureApi and featureApi.surfaces
if sf and sf.setEsportesTp then sf.setEsportesTp(v) end
end)
Lib.Section(pg, "Auto Ping Pong")
Lib.Toggle(pg, "Auto Ping Pong", "Saca, rebate no tempo certo e carrega o smash sozinho (você precisa estar sentado na mesa)", false, function(v)
local sf = featureApi and featureApi.surfaces
if sf and sf.setPong then sf.setPong(v) end
end)

local prevPH = _G.LuaUI2_Cleanup
_G.LuaUI2_Cleanup = function()
if prevPH then pcall(prevPH) end
PH.allowNormal, PH.allowPro = false, false
PH.stop()
end
end)()



;(function()
local RS = game:GetService("ReplicatedStorage")
local MF = RS:FindFirstChild("MinigameFramework") or (not A.noMesa and RS:WaitForChild("MinigameFramework", 4)) or nil
if not MF then A.noMesa = true end
local Remotes = MF and MF:FindFirstChild("Remotes")
local ClientInput = Remotes and Remotes:FindFirstChild("ClientInput")
local StateUpdate = Remotes and Remotes:FindFirstChild("StateUpdate")
if not (ClientInput and StateUpdate) then if not A.noMesaNote then A.noMesaNote = true Lib.Note(pg, "Mesas (tabuleiro, cartas e festa) indisponíveis: este servidor não tem o MinigameFramework") end return end
local ME = LP.UserId

local CFG = {
MOVE_DELAY = 0.7, 
RETRY = 4, 
SELECT_GAP = 0.12, 
SELECT_TIMEOUT = 2, 
C4_DEPTH = 6, 
CHESS_DEPTH = 3, 
}
local T = {on = {}, last = {}, acted = {}, busy = {}, pending = {}, told = {}, c4pending = nil,
c4own = setmetatable({}, {__mode = "k"}), conn = nil}

local function anyOn()
for _, v in pairs(T.on) do
if v then return true end
end
return false
end
local function send(station, input)
pcall(function() ClientInput:FireServer(station, input) end)
end
local function say(name, msg)
if not T.told[name] or os.clock() - T.told[name] > 20 then
T.told[name] = os.clock()
Toast("Mesa: " .. name, msg)
end
end
local function num(v)
if type(v) == "number" then return v end
if type(v) == "string" then
local n = tonumber(v)
if n then return n end
if #v == 1 then return string.byte(string.lower(v)) - 96 end
end
return nil
end
local function ids(list)
local out = {}
for _, v in ipairs(type(list) == "table" and list or {}) do out[#out + 1] = tostring(v) end
return table.concat(out, ",")
end
local function awaitMoves(station, pieceId)
T.pending[station] = T.pending[station] or {}
T.pending[station][pieceId] = nil
send(station, {kind = "select", pieceId = pieceId})
local t0 = os.clock()
while os.clock() - t0 < CFG.SELECT_TIMEOUT do
local r = T.pending[station][pieceId]
if r then
T.pending[station][pieceId] = nil
return r
end
task.wait(0.03)
end
return nil
end
local function collect(station, list)
local all, lastSel = {}, nil
for _, id in ipairs(list) do
local r = awaitMoves(station, id)
lastSel = id
if r and type(r.moves) == "table" then
for _, m in ipairs(r.moves) do all[#all + 1] = {id = id, m = m} end
end
task.wait(CFG.SELECT_GAP)
end
return all, lastSel
end


local LINES = {{1, 2, 3}, {4, 5, 6}, {7, 8, 9}, {1, 4, 7}, {2, 5, 8}, {3, 6, 9}, {1, 5, 9}, {3, 5, 7}}
local function tttWinner(b)
for _, l in ipairs(LINES) do
local a = b[l[1]]
if a ~= "" and a == b[l[2]] and a == b[l[3]] then return a end
end
return nil
end
local function tttScore(b, me, opp, turn, depth)
local w = tttWinner(b)
if w == me then return 10 - depth end
if w == opp then return depth - 10 end
local free = false
local best = turn == me and -99 or 99
for i = 1, 9 do
if b[i] == "" then
free = true
b[i] = turn
local s = tttScore(b, me, opp, turn == me and opp or me, depth + 1)
b[i] = ""
if turn == me then
if s > best then best = s end
elseif s < best then
best = s
end
end
end
if not free then return 0 end
return best
end
local function playTTT(station, p)
local sy = p.symbols
local mine = sy and (sy[ME] or sy[tostring(ME)])
if type(mine) ~= "string" or mine == "" then return false end
local opp = mine == "X" and "O" or "X"
for _, v in pairs(sy) do
if v ~= mine and type(v) == "string" and v ~= "" then opp = v end
end
local b = {}
for y = 1, 3 do
for x = 1, 3 do
b[(y - 1) * 3 + x] = (p.grid[y] and p.grid[y][x]) or ""
end
end
local bestI, bestS = nil, -99
for _, i in ipairs({5, 1, 3, 7, 9, 2, 4, 6, 8}) do
if b[i] == "" then
b[i] = mine
local s = tttScore(b, mine, opp, opp, 1)
b[i] = ""
if s > bestS then
bestS = s
bestI = i
end
end
end
if not bestI then return false end
send(station, {type = "placeMark", x = (bestI - 1) % 3 + 1, y = math.floor((bestI - 1) / 3) + 1, turnToken = p.turnToken})
return true
end


local function c4Read(station, p)
local ab = station:FindFirstChild("ActiveBoard")
if not ab then return nil end
local slots, colSet, rowSet = {}, {}, {}
for _, d in ipairs(ab:GetDescendants()) do
if d:IsA("BasePart") then
local c, r = d:GetAttribute("C4Column"), d:GetAttribute("C4Row")
if c ~= nil and r ~= nil then
slots[#slots + 1] = d
colSet[c] = true
rowSet[r] = true
end
end
end
local cols, rows = {}, {}
for c in pairs(colSet) do cols[#cols + 1] = c end
for r in pairs(rowSet) do rows[#rows + 1] = r end
table.sort(cols)
table.sort(rows)
local ci, ri = {}, {}
for i, c in ipairs(cols) do ci[c] = i end
for i, r in ipairs(rows) do ri[r] = i end
local W, H = #cols, #rows
if W < 4 or H < 4 then return nil end
local grid, slotAt = {}, {}
for c = 1, W do
grid[c], slotAt[c] = {}, {}
for r = 1, H do grid[c][r] = 0 end
end
local pend = T.c4pending
if pend and pend.slot and pend.slot:GetAttribute("C4Filled") then
T.c4own[pend.slot] = 1
T.c4pending = nil
end
local redIsMe = p.redUserId == ME
local filled = 0
for _, s in ipairs(slots) do
local c, r = ci[s:GetAttribute("C4Column")], ri[s:GetAttribute("C4Row")]
slotAt[c][r] = s
local f = s:GetAttribute("C4Filled")
if f then
filled = filled + 1
local own = T.c4own[s]
if not own then
own = 2
if type(f) == "string" then
local l = string.lower(f)
if string.find(l, "red") then
own = redIsMe and 1 or 2
elseif string.find(l, "blue") then
own = redIsMe and 2 or 1
end
elseif type(f) == "number" and f == ME then
own = 1
end
T.c4own[s] = own
end
grid[c][r] = own
end
end
if filled == 0 then
T.c4own = setmetatable({}, {__mode = "k"})
T.c4pending = nil
end
return {grid = grid, W = W, H = H, cols = cols, slotAt = slotAt, filled = filled}
end
local function c4Count(station)
local ab = station:FindFirstChild("ActiveBoard")
local n = 0
if ab then
for _, d in ipairs(ab:GetDescendants()) do
if d:IsA("BasePart") and d:GetAttribute("C4Filled") then n = n + 1 end
end
end
return n
end
local function c4Search(grid, W, H, depth)
local nodes = 0
local order = {}
do
local mid = math.ceil(W / 2)
order[1] = mid
for k = 1, W do
if mid - k >= 1 then order[#order + 1] = mid - k end
if mid + k <= W then order[#order + 1] = mid + k end
end
end
local function drop(c, who)
for r = 1, H do
if grid[c][r] == 0 then
grid[c][r] = who
return r
end
end
return nil
end
local function run(c, r, who, dc, dr)
local n = 1
local cc, rr = c + dc, r + dr
while cc >= 1 and cc <= W and rr >= 1 and rr <= H and grid[cc][rr] == who do
n = n + 1
cc = cc + dc
rr = rr + dr
end
cc, rr = c - dc, r - dr
while cc >= 1 and cc <= W and rr >= 1 and rr <= H and grid[cc][rr] == who do
n = n + 1
cc = cc - dc
rr = rr - dr
end
return n
end
local function wins(c, r, who)
return run(c, r, who, 1, 0) >= 4 or run(c, r, who, 0, 1) >= 4 or run(c, r, who, 1, 1) >= 4 or run(c, r, who, 1, -1) >= 4
end
local function window(c, r, dc, dr, who)
local m, o = 0, 0
for k = 0, 3 do
local v = grid[c + dc * k][r + dr * k]
if v == who then
m = m + 1
elseif v ~= 0 then
o = o + 1
end
end
if m > 0 and o > 0 then return 0 end
if m == 3 then return 6 end
if m == 2 then return 2 end
if o == 3 then return -5 end
if o == 2 then return -2 end
return 0
end
local function heur(who)
local s = 0
for c = 1, W do
for r = 1, H do
if c + 3 <= W then s = s + window(c, r, 1, 0, who) end
if r + 3 <= H then s = s + window(c, r, 0, 1, who) end
if c + 3 <= W and r + 3 <= H then s = s + window(c, r, 1, 1, who) end
if c + 3 <= W and r - 3 >= 1 then s = s + window(c, r, 1, -1, who) end
end
end
local mc = math.ceil(W / 2)
for r = 1, H do
local v = grid[mc][r]
if v == who then
s = s + 3
elseif v ~= 0 then
s = s - 3
end
end
return s
end
local function neg(d, alpha, beta, who)
nodes = nodes + 1
if nodes % 3000 == 0 then task.wait() end
local moved, best = false, -1e9
for _, c in ipairs(order) do
if grid[c][H] == 0 then
moved = true
local r = drop(c, who)
local s
if wins(c, r, who) then
s = 100000 + d
elseif d <= 1 then
s = heur(who)
else
s = -neg(d - 1, -beta, -alpha, 3 - who)
end
grid[c][r] = 0
if s > best then best = s end
if best > alpha then alpha = best end
if alpha >= beta then break end
end
end
if not moved then return 0 end
return best
end
local bestC, bestS = nil, -1e9
for _, c in ipairs(order) do
if grid[c][H] == 0 then
local r = drop(c, 1)
local s
if wins(c, r, 1) then
s = 1e6
else
s = -neg(depth - 1, -1e9, 1e9, 2)
end
grid[c][r] = 0
if s > bestS then
bestS = s
bestC = c
end
end
end
return bestC
end
local function playC4(station, p)
local st = c4Read(station, p)
if not st then return false end
local c = c4Search(st.grid, st.W, st.H, CFG.C4_DEPTH)
if not c then return false end
local landing
for r = 1, st.H do
if st.grid[c][r] == 0 then
landing = st.slotAt[c][r]
break
end
end
T.c4pending = landing and {slot = landing} or nil
send(station, {kind = "drop", column = st.cols[c]})
return true
end


local function playDamas(station, p)
local myColor = p.redUserId == ME and "Red" or "Black"
local oppColor = myColor == "Red" and "Black" or "Red"
local occ, byId = {}, {}
local sumM, nM, sumO, nO = 0, 0, 0, 0
local ab = station:FindFirstChild("ActiveBoard")
if ab then
for _, d in ipairs(ab:GetDescendants()) do
if d:IsA("BasePart") then
local id = d:GetAttribute("DamasId")
if id ~= nil and d:GetAttribute("DamasAlive") ~= false then
local f, r = num(d:GetAttribute("DamasFile")), num(d:GetAttribute("DamasRank"))
local col = d:GetAttribute("DamasColor")
if f and r then
occ[f .. "," .. r] = col
byId[id] = {f = f, r = r}
if col == myColor then
sumM, nM = sumM + r, nM + 1
elseif col == oppColor then
sumO, nO = sumO + r, nO + 1
end
end
end
end
end
end
local dir = 1
if nM > 0 and nO > 0 then dir = (sumO / nO) > (sumM / nM) and 1 or -1 end
local lastRank = dir > 0 and 8 or 1

local cands, lastSel = {}, nil
local forced = p.forcedPieceId ~= nil and type(p.forcedMoves) == "table"
if forced then
for _, m in ipairs(p.forcedMoves) do cands[#cands + 1] = {id = p.forcedPieceId, m = m} end
else
cands, lastSel = collect(station, type(p.movablePieceIds) == "table" and p.movablePieceIds or {})
end
if #cands == 0 then return false end

local best, bestS = nil, -1e9
for _, c in ipairs(cands) do
local cur = byId[c.id]
local nf, nr = num(c.m.file), num(c.m.rank)
local s = math.random()
if c.m.capture then s = s + 100 end
if cur and nf and nr then
s = s + dir * (nr - cur.r) * 6
if nr == lastRank then s = s + 40 end
for _, dd in ipairs({{-1, -1}, {-1, 1}, {1, -1}, {1, 1}}) do
local n = occ[(nf + dd[1]) .. "," .. (nr + dd[2])]
if n == oppColor then
local ofk, ork = nf - dd[1], nr - dd[2]
local behind = occ[ofk .. "," .. ork]
local inside = ofk >= 1 and ofk <= 8 and ork >= 1 and ork <= 8
if inside and (behind == nil or (ofk == cur.f and ork == cur.r)) then s = s - 60 end
end
end
end
if s > bestS then
bestS = s
best = c
end
end
if not best then return false end
if not forced and lastSel ~= best.id then awaitMoves(station, best.id) end
send(station, {kind = "move", pieceId = best.id, file = best.m.file, rank = best.m.rank})
return true
end


local CT = {pawn = 1, knight = 2, bishop = 3, rook = 4, queen = 5, king = 6}
local VAL = {100, 320, 330, 500, 900, 0}
local KN = {{1, 2}, {2, 1}, {-1, 2}, {-2, 1}, {1, -2}, {2, -1}, {-1, -2}, {-2, -1}}
local KG = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}
local DIAG = {{1, 1}, {1, -1}, {-1, 1}, {-1, -1}}
local ORTH = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}

local function gen(b, side, myDir)
local mv = {}
local pd = side * myDir
for i = 1, 64 do
local p = b[i]
if p ~= 0 and (p > 0) == (side > 0) then
local t = p > 0 and p or -p
local f, r = (i - 1) % 8 + 1, math.floor((i - 1) / 8) + 1
if t == 1 then
local r2 = r + pd
if r2 >= 1 and r2 <= 8 then
local j = (r2 - 1) * 8 + f
if b[j] == 0 then
mv[#mv + 1] = {i, j}
local sr = pd == 1 and 2 or 7
if r == sr then
local j3 = (r2 + pd - 1) * 8 + f
if b[j3] == 0 then mv[#mv + 1] = {i, j3} end
end
end
for _, df in ipairs({-1, 1}) do
local f2 = f + df
if f2 >= 1 and f2 <= 8 then
local j2 = (r2 - 1) * 8 + f2
local q = b[j2]
if q ~= 0 and (q > 0) ~= (side > 0) then mv[#mv + 1] = {i, j2} end
end
end
end
elseif t == 2 or t == 6 then
local steps = t == 2 and KN or KG
for _, d in ipairs(steps) do
local f2, r2 = f + d[1], r + d[2]
if f2 >= 1 and f2 <= 8 and r2 >= 1 and r2 <= 8 then
local j = (r2 - 1) * 8 + f2
local q = b[j]
if q == 0 or (q > 0) ~= (side > 0) then mv[#mv + 1] = {i, j} end
end
end
else
local dirs = t == 3 and DIAG or (t == 4 and ORTH or KG)
for _, d in ipairs(dirs) do
local f2, r2 = f + d[1], r + d[2]
while f2 >= 1 and f2 <= 8 and r2 >= 1 and r2 <= 8 do
local j = (r2 - 1) * 8 + f2
local q = b[j]
if q == 0 then
mv[#mv + 1] = {i, j}
else
if (q > 0) ~= (side > 0) then mv[#mv + 1] = {i, j} end
break
end
f2 = f2 + d[1]
r2 = r2 + d[2]
end
end
end
end
end
return mv
end
local function make(b, m, myDir)
local p, cap = b[m[1]], b[m[2]]
b[m[2]] = p
b[m[1]] = 0
if p == 1 or p == -1 then
local r = math.floor((m[2] - 1) / 8) + 1
local pd = (p > 0 and 1 or -1) * myDir
if r == (pd == 1 and 8 or 1) then b[m[2]] = p * 5 end
end
return p, cap
end
local function evalBoard(b, myDir)
local s = 0
for i = 1, 64 do
local p = b[i]
if p ~= 0 then
local sign = p > 0 and 1 or -1
local t = p > 0 and p or -p
local f, r = (i - 1) % 8 + 1, math.floor((i - 1) / 8) + 1
local v = VAL[t]
local center = 3.5 - math.max(math.abs(f - 4.5) - 0.5, math.abs(r - 4.5) - 0.5)
if t == 2 or t == 3 then
v = v + center * 6
elseif t == 1 then
local pd = sign * myDir
local adv = pd == 1 and (r - 2) or (7 - r)
v = v + adv * 6 + center * 2
end
s = s + sign * v
end
end
return s
end
local function search(b, depth, alpha, beta, side, myDir, ctr)
ctr.n = ctr.n + 1
if ctr.n % 2500 == 0 then task.wait() end
if depth == 0 then return side * evalBoard(b, myDir) end
local moves = gen(b, side, myDir)
if #moves == 0 then return 0 end
table.sort(moves, function(x, y)
local cx, cy = b[x[2]], b[y[2]]
return (cx < 0 and -cx or cx) > (cy < 0 and -cy or cy)
end)
local best = -1e9
for _, m in ipairs(moves) do
local cap = b[m[2]]
if cap == 6 or cap == -6 then return 100000 + depth end
local p, c0 = make(b, m, myDir)
local s = -search(b, depth - 1, -beta, -alpha, -side, myDir, ctr)
b[m[1]] = p
b[m[2]] = c0
if s > best then best = s end
if best > alpha then alpha = best end
if alpha >= beta then break end
end
return best
end
local function axis(set)
local list = {}
for v in pairs(set) do list[#list + 1] = v end
table.sort(list, function(a, b2)
if type(a) == type(b2) then return a < b2 end
return tostring(a) < tostring(b2)
end)
local idx = {}
for i, v in ipairs(list) do idx[v] = i end
return idx
end
local function playChess(station, p)
local myColor = p.whiteUserId == ME and "White" or "Black"
local ab = station:FindFirstChild("ActiveBoard")
if not ab then return false end
local fileSet, rankSet, parts = {}, {}, {}
for _, d in ipairs(ab:GetDescendants()) do
if d:IsA("BasePart") then
if d:GetAttribute("ChessSquare") then
fileSet[d:GetAttribute("ChessFile")] = true
rankSet[d:GetAttribute("ChessRank")] = true
elseif d:GetAttribute("ChessId") ~= nil and d:GetAttribute("ChessAlive") ~= false then
parts[#parts + 1] = d
end
end
end
local fIdx, rIdx = axis(fileSet), axis(rankSet)
local b = {}
for i = 1, 64 do b[i] = 0 end
local byId, pawnsM, pawnsO = {}, {}, {}
for _, d in ipairs(parts) do
local f, r = fIdx[d:GetAttribute("ChessFile")], rIdx[d:GetAttribute("ChessRank")]
local t = CT[string.lower(tostring(d:GetAttribute("ChessType")))]
if f and r and t then
local mine = d:GetAttribute("ChessColor") == myColor
local idx = (r - 1) * 8 + f
b[idx] = mine and t or -t
byId[d:GetAttribute("ChessId")] = idx
if t == 1 then
local tgt = mine and pawnsM or pawnsO
tgt[#tgt + 1] = r
end
end
end
local function avg(l)
local s = 0
for _, v in ipairs(l) do s = s + v end
return s / math.max(1, #l)
end
local myDir = 1
if #pawnsM > 0 and #pawnsO > 0 then myDir = avg(pawnsO) > avg(pawnsM) and 1 or -1 end

local cands, lastSel = collect(station, type(p.movablePieceIds) == "table" and p.movablePieceIds or {})
if #cands == 0 then return false end
local best, bestS = nil, -1e9
local ctr = {n = 0}
for _, c in ipairs(cands) do
local from = byId[c.id]
local f2, r2 = fIdx[c.m.file], rIdx[c.m.rank]
local s = math.random()
if from and f2 and r2 then
local to = (r2 - 1) * 8 + f2
local cap = b[to]
if cap == 6 or cap == -6 then
s = s + 90000
else
local pc, c0 = make(b, {from, to}, myDir)
s = s - search(b, CFG.CHESS_DEPTH - 1, -1e9, 1e9, -1, myDir, ctr)
b[from] = pc
b[to] = c0
end
elseif c.m.capture then
s = s + 50
end
if s > bestS then
bestS = s
best = c
end
end
if not best then return false end
if lastSel ~= best.id then awaitMoves(station, best.id) end
send(station, {kind = "move", pieceId = best.id, file = best.m.file, rank = best.m.rank})
return true
end


local function playLudo(station, p)
if p.phase == "roll" then
send(station, {kind = "roll"})
return true
end
if p.phase == "move" and type(p.movable) == "table" and #p.movable > 0 then
send(station, {kind = "move", pieceId = p.movable[1]})
return true
end
return false
end


local function classify(station, p)
if p.winnerUserId or p.draw then return nil end
local k = p.kind
if k == "board" and type(p.grid) == "table" then
return "TicTacToe", "tt:" .. tostring(p.turnToken), playTTT
elseif k == "connect4" then
return "Connect4", "c4:" .. tostring(p.turnUserId) .. ":" .. c4Count(station), playC4
elseif k == "damas" then
return "Damas", "dm:" .. ids(p.movablePieceIds) .. ":" .. tostring(p.forcedPieceId) .. ":" .. tostring(type(p.forcedMoves) == "table" and #p.forcedMoves or 0) .. ":" .. tostring(p.roundEndsAt), playDamas
elseif k == "chess" then
return "Chess", "ch:" .. ids(p.movablePieceIds) .. ":" .. tostring(p.clockStartedAt) .. ":" .. tostring(p.check), playChess
elseif k == "ludo" then
return "Ludo", "lu:" .. tostring(p.phase) .. ":" .. tostring(p.die) .. ":" .. ids(p.movable), playLudo
end
return nil
end
local function trigger(station, p)
local name, sig, play = classify(station, p)
if not name or not T.on[name] or p.turnUserId ~= ME then return end
local a = T.acted[station]
if T.busy[station] or (a and a.sig == sig and os.clock() - a.t < CFG.RETRY) then return end
T.busy[station] = true
task.spawn(function()
task.wait(CFG.MOVE_DELAY)
local ok, res = pcall(function()
local cur = T.last[station]
if not (cur and cur.p.turnUserId == ME and T.on[name]) then return false end
return play(station, cur.p)
end)
if ok and res then
T.acted[station] = {sig = sig, t = os.clock()}
say(name, "move sent")
elseif not ok then
say(name, "error: " .. string.sub(tostring(res), 1, 60))
end
T.busy[station] = nil
end)
end
local function onState(station, data)
if typeof(station) ~= "Instance" or type(data) ~= "table" then return end
local p = data.payload
if type(p) ~= "table" then return end
if p.kind == "chessMoves" or p.kind == "damasMoves" then
T.pending[station] = T.pending[station] or {}
T.pending[station][p.pieceId] = p
return
end
T.last[station] = {p = p, t = os.clock()}
trigger(station, p)
end

T.conn = track(StateUpdate.OnClientEvent:Connect(function(station, data) pcall(onState, station, data) end))
task.spawn(function()
while not Reg.unloading and T.conn do
task.wait(1)
if anyOn() then
for st, v in pairs(T.last) do
if st.Parent then pcall(trigger, st, v.p) else T.last[st] = nil end
end
end
end
end)

Lib.Section(pg, "Jogos de tabuleiro")
local function bot(name, label, desc)
Lib.Toggle(pg, label, desc, false, function(v) T.on[name] = v end)
end
bot("TicTacToe", "Jogo da Velha automático", "Joga a sua vez sem errar")
bot("Connect4", "Ligue 4 automático", "Calcula 6 jogadas à frente")
bot("Damas", "Damas automático", "Prefere capturar e avançar seguro")
bot("Chess", "Xadrez automático", "Calcula 3 jogadas à frente")
bot("Ludo", "Ludo automático", "Rola o dado e move a primeira peça livre")

local prevMesa = _G.LuaUI2_Cleanup
_G.LuaUI2_Cleanup = function()
if prevMesa then pcall(prevMesa) end
for k in pairs(T.on) do T.on[k] = false end
if T.conn then
T.conn:Disconnect()
T.conn = nil
end
end
end)()


;(function()
local RS = game:GetService("ReplicatedStorage")
local MF = RS:FindFirstChild("MinigameFramework") or (not A.noMesa and RS:WaitForChild("MinigameFramework", 4)) or nil
if not MF then A.noMesa = true end
local Remotes = MF and MF:FindFirstChild("Remotes")
local ClientInput = Remotes and Remotes:FindFirstChild("ClientInput")
local StateUpdate = Remotes and Remotes:FindFirstChild("StateUpdate")
if not (ClientInput and StateUpdate) then if not A.noMesaNote then A.noMesaNote = true Lib.Note(pg, "Mesas (tabuleiro, cartas e festa) indisponíveis: este servidor não tem o MinigameFramework") end return end
local ME = LP.UserId

local CFG = {
MOVE_DELAY = 1.0, 
RETRY = 4, 
TRUCO_ACCEPT = 8.0, 
MAO11_PLAY = 8.0, 
UNO_DENOUNCE = 3.2, 
}
local G = {on = {}, store = {}, acted = {}, busy = {}, told = {}, conn = nil}

local function send(station, input)
pcall(function() ClientInput:FireServer(station, input) end)
end
local function say(name, msg)
if not G.told[name] or os.clock() - G.told[name] > 20 then
G.told[name] = os.clock()
Toast("Mesa: " .. name, msg)
end
end
local function mapGet(m, uid)
if type(m) ~= "table" then return nil end
local v = m[uid]
if v == nil then v = m[tostring(uid)] end
return v
end


local function unoStack(c)
return c.value == "draw2" and 2 or (c.value == "wild4" and 4 or 0)
end
local function unoCanPlay(c, top, active)
if not top then return true end
return c.color == "wild" or c.color == active or c.value == top.value
end
local function unoPick(hand, top, active, stacked)
local count = {red = 0, blue = 0, green = 0, yellow = 0}
for _, c in ipairs(hand) do
if count[c.color] then count[c.color] = count[c.color] + 1 end
end
local bestColor, bc = "red", -1
for col, n in pairs(count) do
if n > bc then bc, bestColor = n, col end
end
local bestI, bestS = nil, -1e9
for i, c in ipairs(hand) do
local ok
if stacked and stacked > 0 then ok = unoStack(c) > 0 else ok = unoCanPlay(c, top, active) end
if ok then
local s
if c.color == "wild" then
s = c.value == "wild4" and -50 or -40 
elseif type(c.value) == "number" then
s = 10 + c.value + (count[c.color] or 0) * 2
else
s = 30 + (count[c.color] or 0) * 2 
end
if s > bestS then bestS, bestI = s, i end
end
end
return bestI, bestColor
end
local function unoAct(station, st)
local pub, hand = st.pub, st.hand
if not (pub and type(hand) == "table") then return false end
local pend = pub.unoCallPending
if pend == ME then
send(station, {type = "callUno"})
return true
end
if pend and pend ~= ME and pub.unoCallPendingAt
and workspace:GetServerTimeNow() - pub.unoCallPendingAt >= CFG.UNO_DENOUNCE then
send(station, {type = "denounceUno"})
return true
end
if pub.turnUserId ~= ME then return false end
local i, col = unoPick(hand, pub.topCard, pub.activeColor, pub.stackedDraw)
if i then
local c = hand[i]
send(station, {type = "playCard", cardIndex = i, wildColor = c.color == "wild" and col or nil})
elseif not pub.drewThisTurn or (pub.stackedDraw and pub.stackedDraw > 0) then
send(station, {type = "drawCard"})
else
send(station, {type = "pass"})
end
return true
end
local function unoSig(st)
local p = st.pub
local top = p.topCard
return table.concat({"uno", tostring(p.turnUserId), tostring(#(st.hand or {})), top and (tostring(top.color) .. tostring(top.value)) or "-",
tostring(p.activeColor), tostring(p.drewThisTurn), tostring(p.stackedDraw), tostring(p.unoCallPending)}, ":")
end


local RANK_POWER = {["3"] = 10, ["2"] = 9, A = 8, K = 7, J = 6, Q = 5, ["7"] = 4, ["6"] = 3, ["5"] = 2, ["4"] = 1}
local function manilha(c)
if c.rank == "4" and c.suit == "paus" then return 4 end
if c.rank == "7" and c.suit == "copas" then return 3 end
if c.rank == "A" and c.suit == "espadas" then return 2 end
if c.rank == "7" and c.suit == "ouros" then return 1 end
return 0
end
local function power(c) 
local m = manilha(c)
if m > 0 then return 10 + m end
return RANK_POWER[c.rank] or 0
end
local function trucoStrength(hand)
if #hand == 0 then return 0 end
local s = 0
for _, c in ipairs(hand) do s = s + power(c) end
return s / #hand
end
local function trucoPick(hand, plays, teamOf, myTeam)
if #hand == 0 then return nil end
local order = {}
for i = 1, #hand do order[i] = i end
table.sort(order, function(x, y) return power(hand[x]) < power(hand[y]) end) 
local bestOpp, bestMine = -1, -1
for _, pl in ipairs(plays or {}) do
local uid = tonumber(pl.userId or pl[1])
local card = pl.card or pl[2]
if uid and type(card) == "table" then
local tm = mapGet(teamOf, uid)
if tm ~= nil and tm == myTeam then
bestMine = math.max(bestMine, power(card))
else
bestOpp = math.max(bestOpp, power(card))
end
end
end
if bestOpp < 0 and bestMine < 0 then 
if #hand >= 3 then return order[2] end 
return order[#order] 
end
if bestMine > bestOpp then return order[1] end 
for _, i in ipairs(order) do 
if power(hand[i]) > math.max(bestOpp, bestMine) then return i end
end
return order[1]
end
local function trucoAct(station, st)
local pub, hand = st.pub, st.hand
if not (pub and type(hand) == "table") then return false end
local myTeam = mapGet(pub.teamOf, ME)
local bid = pub.bidding
if bid then
if bid.askerTeam ~= nil and bid.askerTeam ~= myTeam then
send(station, {type = trucoStrength(hand) >= CFG.TRUCO_ACCEPT and "acceptBid" or "runBid"})
return true
end
return false
end
if pub.handFrozen and pub.mao11Decision == "pending" then
if pub.handOf11Team == myTeam then
send(station, {type = "mao11Decide", choice = trucoStrength(hand) >= CFG.MAO11_PLAY and "play" or "run"})
return true
end
return false
end
if pub.turnUserId ~= ME or pub.mao11Decision == "pending" then return false end
local i = trucoPick(hand, pub.currentVazaPlays, pub.teamOf, myTeam)
if not i then return false end
send(station, {type = "playCard", cardIndex = i})
return true
end
local function trucoSig(st)
local p = st.pub
return table.concat({"tr", tostring(p.turnUserId), tostring(#(st.hand or {})), tostring(p.bidding and p.bidding.level),
tostring(p.handStakes), tostring(p.mao11Decision), tostring(#(p.currentVazaPlays or {}))}, ":")
end


local function fits(t, e) return t.a == e or t.b == e end
local function other(t, e) return t.a == e and t.b or t.a end
local function dominoPick(hand, pub)
if #hand == 0 then return nil end
local empty = (pub.chainCount or 0) == 0
local best, bestS = nil, -1e9
for _, t in ipairs(hand) do
local sum = (t.a or 0) + (t.b or 0)
local options = {}
if empty then
options[1] = {side = "right", open = nil}
else
if fits(t, pub.leftEnd) then options[#options + 1] = {side = "left", open = other(t, pub.leftEnd)} end
if fits(t, pub.rightEnd) then options[#options + 1] = {side = "right", open = other(t, pub.rightEnd)} end
end
for _, o in ipairs(options) do
local s = sum + (t.a == t.b and 2 or 0)
if o.open ~= nil then 
for _, u in ipairs(hand) do
if u ~= t and (u.a == o.open or u.b == o.open) then s = s + 1.5 end
end
end
if s > bestS then bestS, best = s, {id = t.id, side = o.side} end
end
end
return best
end
local function dominoAct(station, st)
local pub, hand = st.pub, st.hand
if not (pub and type(hand) == "table") then return false end
if pub.turnUserId ~= ME or pub.busy then return false end
local pick = dominoPick(hand, pub)
if pick then
send(station, {kind = "play", id = pick.id, side = pick.side})
else
send(station, {kind = (pub.stockCount or 0) > 0 and "draw" or "pass"})
end
return true
end
local function dominoSig(st)
local p = st.pub
return table.concat({"dm", tostring(p.turnUserId), tostring(#(st.hand or {})), tostring(p.leftEnd), tostring(p.rightEnd),
tostring(p.stockCount), tostring(p.chainCount)}, ":")
end


local function gameOf(st)
local p = st.pub
if not p then return nil end
if p.kind == "domino" then return "Domino" end
if p.topCard ~= nil or p.activeColor ~= nil or p.stackedDraw ~= nil or p.drewThisTurn ~= nil then return "Uno" end
if p.teamOf ~= nil or p.handStakes ~= nil or p.currentVazaPlays ~= nil then return "Truco" end
return nil
end
local ACT = {Uno = {unoAct, unoSig}, Truco = {trucoAct, trucoSig}, Domino = {dominoAct, dominoSig}}

local function trigger(station)
local st = G.store[station]
if not st then return end
local name = gameOf(st)
if not name or not G.on[name] then return end
local act, sigf = ACT[name][1], ACT[name][2]
local okS, sig = pcall(sigf, st)
if not okS then return end
local a = G.acted[station]
if G.busy[station] or (a and a.sig == sig and os.clock() - a.t < CFG.RETRY) then return end
G.busy[station] = true
task.spawn(function()
task.wait(CFG.MOVE_DELAY)
local ok, res = pcall(function()
if not G.on[name] then return false end
return act(station, G.store[station])
end)
if ok and res then
G.acted[station] = {sig = sig, t = os.clock()}
say(name, "action sent")
elseif not ok then
say(name, "error: " .. string.sub(tostring(res), 1, 60))
end
G.busy[station] = nil
end)
end
local function onState(station, data)
if typeof(station) ~= "Instance" or type(data) ~= "table" then return end
local p = data.payload
if type(p) ~= "table" then return end
local st = G.store[station]
if not st then
st = {}
G.store[station] = st
end
local k = p.kind
if k == "hand" then
st.hand = p.cards or {}
elseif k == "dominoPrivate" then
st.hand = p.hand or {}
if st.pub then
st.pub.leftEnd, st.pub.rightEnd = p.leftEnd, p.rightEnd
st.pub.stockCount, st.pub.turnUserId = p.stockCount, p.turnUserId
end
elseif k == "public" or k == "domino" then
st.pub = p
elseif k == "ended" or k == "aborted" then
G.store[station] = nil
G.acted[station] = nil
return
else
return
end
trigger(station)
end

G.conn = track(StateUpdate.OnClientEvent:Connect(function(station, data) pcall(onState, station, data) end))
task.spawn(function()
while not Reg.unloading and G.conn do
task.wait(1)
for st in pairs(G.store) do
if st.Parent then pcall(trigger, st) else G.store[st] = nil end
end
end
end)

Lib.Section(pg, "Jogos de cartas")
Lib.Toggle(pg, "Uno automático", "Joga, compra, passa, grita UNO e pega quem esquece", false, function(v) G.on.Uno = v end)
Lib.Toggle(pg, "Truco automático", "Joga as cartas e responde (nunca pede truco)", false, function(v) G.on.Truco = v end)
Lib.Toggle(pg, "Dominó automático", "Joga a maior peça, compra ou passa", false, function(v) G.on.Domino = v end)

local prevMesa2 = _G.LuaUI2_Cleanup
_G.LuaUI2_Cleanup = function()
if prevMesa2 then pcall(prevMesa2) end
for k in pairs(G.on) do G.on[k] = false end
if G.conn then
G.conn:Disconnect()
G.conn = nil
end
end
end)()


;(function()
local RS = game:GetService("ReplicatedStorage")
local MF = RS:FindFirstChild("MinigameFramework") or (not A.noMesa and RS:WaitForChild("MinigameFramework", 4)) or nil
if not MF then A.noMesa = true end
local Remotes = MF and MF:FindFirstChild("Remotes")
local ClientInput = Remotes and Remotes:FindFirstChild("ClientInput")
local StateUpdate = Remotes and Remotes:FindFirstChild("StateUpdate")
if not (ClientInput and StateUpdate) then if not A.noMesaNote then A.noMesaNote = true Lib.Note(pg, "Mesas (tabuleiro, cartas e festa) indisponíveis: este servidor não tem o MinigameFramework") end return end
local ME = LP.UserId

local CFG = {
MOVE_DELAY = 1.2, 
RETRY = 4, 
BUY_RESERVE = 0.3, 
JENGA_BAND = 0.6, 
}
local G = {on = {}, pub = {}, acted = {}, busy = {}, told = {}, conn = nil}

local function send(station, input)
pcall(function() ClientInput:FireServer(station, input) end)
end
local function say(name, msg)
if not G.told[name] or os.clock() - G.told[name] > 20 then
G.told[name] = os.clock()
Toast("Mesa: " .. name, msg)
end
end



local function jengaChoose(blocks, maxLayer)
local byLayer = {}
for _, b in ipairs(blocks) do
if b.layer <= maxLayer then
local l = byLayer[b.layer]
if not l then
l = {}
byLayer[b.layer] = l
end
l[#l + 1] = b
end
end
local best, bestS = nil, -1e9
for layer, list in pairs(byLayer) do
local ys = {}
for _, b in ipairs(list) do ys[#ys + 1] = b.y end
table.sort(ys)
local med = ys[math.floor((#ys + 1) / 2)]
local inTower = {}
for _, b in ipairs(list) do
if math.abs(b.y - med) <= b.h * CFG.JENGA_BAND then inTower[#inTower + 1] = b end
end
local n = #inTower
if n > 0 then
local cx, cz = 0, 0
for _, b in ipairs(inTower) do
cx, cz = cx + b.x, cz + b.z
end
cx, cz = cx / n, cz / n
local mid, md = inTower[1], 1e18
for _, b in ipairs(inTower) do
local d = (b.x - cx) ^ 2 + (b.z - cz) ^ 2
if d < md then md, mid = d, b end
end
local s = (n >= 3 and 100 or (n == 2 and 20 or 0)) + layer * 0.5
if s > bestS then bestS, best = s, mid end
end
end
return best
end
local function jengaAct(station, p)
if p.turnUserId ~= ME or p.busy or p.collapsedUserId then return false end
local ab = station:FindFirstChild("ActiveBoard")
if not ab then return false end
local blocks = {}
for _, d in ipairs(ab:GetDescendants()) do
if d:IsA("BasePart") then
local id, layer = d:GetAttribute("JengaId"), d:GetAttribute("JengaLayer")
if typeof(id) == "number" and typeof(layer) == "number" then
local s = d.Size
blocks[#blocks + 1] = {id = id, layer = layer, x = d.Position.X, y = d.Position.Y, z = d.Position.Z, h = math.min(s.X, s.Y, s.Z)}
end
end
end
local pick = jengaChoose(blocks, p.maxLayer or 0)
if not pick then return false end
send(station, {kind = "pull", id = pick.id})
return true
end
local function jengaSig(p)
return table.concat({"jg", tostring(p.turnUserId), tostring(p.moveCount), tostring(p.maxLayer), tostring(p.busy)}, ":")
end


local function me(p)
for _, v in ipairs(p.players or {}) do
if v.userId == ME then return v end
end
return nil
end
local function bankAct(station, p)
if p.turnUserId ~= ME then return false end
local ph = p.phase
if ph == "roll" then
send(station, {kind = "roll"})
elseif ph == "build" then
if type(p.buildable) == "table" and #p.buildable > 0 then
send(station, {kind = "build", index = p.buildable[1]})
else
send(station, {kind = "passBuild"})
end
elseif ph == "offer" and p.offer then
local mine = me(p)
local bal = mine and mine.balance or 0
local price = p.offer.price or 0
if bal - price >= price * CFG.BUY_RESERVE then
send(station, {kind = "buy"})
else
send(station, {kind = "pass"})
end
else
return false
end
return true
end
local function bankSig(p)
return table.concat({"bk", tostring(p.turnUserId), tostring(p.phase), tostring(p.eventId),
tostring(p.offer and p.offer.index), tostring(p.buildable and #p.buildable)}, ":")
end


local ACT = {Jenga = {jengaAct, jengaSig}, IslandBank = {bankAct, bankSig}}
local KIND = {jenga = "Jenga", realEstate = "IslandBank"}

local function trigger(station)
local p = G.pub[station]
if not p then return end
local name = KIND[p.kind]
if not name or not G.on[name] then return end
local act, sigf = ACT[name][1], ACT[name][2]
local sig = sigf(p)
local a = G.acted[station]
if G.busy[station] or (a and a.sig == sig and os.clock() - a.t < CFG.RETRY) then return end
G.busy[station] = true
task.spawn(function()
task.wait(CFG.MOVE_DELAY)
local ok, res = pcall(function()
if not G.on[name] then return false end
return act(station, G.pub[station])
end)
if ok and res then
G.acted[station] = {sig = sig, t = os.clock()}
say(name, "action sent")
elseif not ok then
say(name, "error: " .. string.sub(tostring(res), 1, 60))
end
G.busy[station] = nil
end)
end
local function onState(station, data)
if typeof(station) ~= "Instance" or type(data) ~= "table" then return end
local p = data.payload
if type(p) ~= "table" then return end
if p.kind == "ended" or p.kind == "aborted" then
G.pub[station] = nil
G.acted[station] = nil
return
end
if not KIND[p.kind] then return end
G.pub[station] = p
trigger(station)
end

G.conn = track(StateUpdate.OnClientEvent:Connect(function(station, data) pcall(onState, station, data) end))
task.spawn(function()
while not Reg.unloading and G.conn do
task.wait(1)
for st in pairs(G.pub) do
if st.Parent then pcall(trigger, st) else G.pub[st] = nil end
end
end
end)

Lib.Section(pg, "Jogos de festa")
Lib.Toggle(pg, "Jenga automático", "Puxa o bloco do meio das camadas cheias", false, function(v) G.on.Jenga = v end)
Lib.Toggle(pg, "Island Bank automático", "Rola, compra com dinheiro sobrando e constrói", false, function(v) G.on.IslandBank = v end)

local prevMesa3 = _G.LuaUI2_Cleanup
_G.LuaUI2_Cleanup = function()
if prevMesa3 then pcall(prevMesa3) end
for k in pairs(G.on) do G.on[k] = false end
if G.conn then
G.conn:Disconnect()
G.conn = nil
end
end
end)()

local prevAuto = _G.LuaUI2_Cleanup
_G.LuaUI2_Cleanup = function()
if prevAuto then pcall(prevAuto) end
A.autoAll = false
for k in pairs(A.on) do A.on[k] = false end
_G.LuaUI2_AutoSC = false
pcall(holdDown, nil)
end
return _G
end


	local privateG = nil
	Lib.Button(tab.List, "Desligar tudo", function()
		for _, set in ipairs(offSetters) do
			pcall(set, false)
		end
		Toast("Auto", "Tudo desligado")
	end)
	-- roda em outra thread: as mesas esperam alguns segundos pelos remotes do jogo
	task.spawn(function()
		local okAuto, errAuto = pcall(function()
			privateG = buildAuto(tab.List, Lib, Toast, track, Reg, LocalPlayer, Players, RunService, HttpService, TweenService, UserInputService)
		end)
		if not okAuto then
			Lib.Note(tab.List, "Falha ao carregar: " .. tostring(errAuto):sub(1, 120))
		end
	end)

	featureApi.autoCleanup = function()
		Reg.unloading = true
		for _, set in ipairs(offSetters) do
			pcall(set, false)
		end
		if privateG and type(privateG.LuaUI2_Cleanup) == "function" then
			pcall(privateG.LuaUI2_Cleanup)
		end
		toast.Visible = false
	end
end

-- ===================== animação de entrada e saída (com áudio) =====================
-- Entrada: aparece o título "Park Voice" com brilho, som de varredura + arpejo, e só depois o painel abre.
-- Saída (botão Fechar painel): o painel encolhe, o título volta com som descendente e então descarrega.
-- Sons temáticos da prancheta (base quente, batida de madeira, arpejo de madeira e sino da coroa, com eco), sintetizados para o Park Voice e gravados com writefile (precisa de getcustomasset); sem isso fica sem som.
-- CONFIG.LogoImage: se você colocar um "rbxassetid://NÚMERO" próprio, a imagem aparece no lugar do texto.
__PV_STAGE = "cinema"

featureApi.cine = (function()
	local SoundService = game:GetService("SoundService")
	local C = { sounds = {}, busy = false }
	local FILES = {
		entrada = { file = "ParkVoice_v5_entrada.ogg", b64 = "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" },
		saida = { file = "ParkVoice_v5_saida.ogg", b64 = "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" },
	}
	-- decodificador base64 em Lua puro: o som já vem dentro do script e não depende do executor ter crypt.base64decode
	function C.b64(data)
		local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local map = {}
		for i = 1, 64 do
			map[alphabet:byte(i)] = i - 1
		end
		local out, n = {}, 0
		local bits, acc = 0, 0
		for i = 1, #data do
			local v = map[data:byte(i)]
			if v then
				acc = acc * 64 + v
				bits = bits + 6
				if bits >= 8 then
					bits = bits - 8
					local div = 2 ^ bits
					local byte = math.floor(acc / div)
					acc = acc - byte * div
					n = n + 1
					out[n] = string.char(byte)
				end
			end
		end
		return table.concat(out)
	end
	local srcCache, failed = {}, false

	local function source(name)
		if srcCache[name] then
			return srcCache[name]
		end
		if failed then
			return nil
		end
		local src = nil
		pcall(function()
			if typeof(getcustomasset) ~= "function" or typeof(writefile) ~= "function" or typeof(isfile) ~= "function" then
				return
			end
			local entry = FILES[name]
			if not isfile(entry.file) then
				local raw = nil
				if typeof(crypt) == "table" and typeof(crypt.base64decode) == "function" then
					raw = crypt.base64decode(entry.b64)
				elseif typeof(base64_decode) == "function" then
					raw = base64_decode(entry.b64)
				elseif typeof(crypt) == "table" and crypt.base64 and typeof(crypt.base64.decode) == "function" then
					raw = crypt.base64.decode(entry.b64)
				end
				if type(raw) ~= "string" or #raw == 0 then
					raw = C.b64(entry.b64)
				end
				if type(raw) ~= "string" or #raw == 0 then
					return
				end
				writefile(entry.file, raw)
			end
			if isfile(entry.file) then
				src = getcustomasset(entry.file)
			end
		end)
		if src then
			srcCache[name] = src
		else
			failed = true
		end
		return src
	end

	local function play(name, volume)
		local src = source(name)
		if not src then
			return nil
		end
		local sound = Instance.new("Sound")
		sound.Name = "ParkVoiceCine_" .. name
		sound.SoundId = src
		sound.Volume = volume or 0.7
		sound.Parent = SoundService
		sound:Play()
		C.sounds[sound] = true
		sound.Ended:Connect(function()
			C.sounds[sound] = nil
			pcall(function()
				sound:Destroy()
			end)
		end)
		return sound
	end

	local overlay, group, logoScale, textPark, textVoice, bar, glow, shade, plate
	local function build()
		if overlay then
			return
		end
		overlay = Instance.new("Frame")
		overlay.Name = "Cine"
		overlay.ZIndex = 60
		overlay.Size = UDim2.fromScale(1, 1)
		overlay.BackgroundColor3 = Color3.fromRGB(46, 26, 10)
		overlay.BackgroundTransparency = 1
		overlay.BorderSizePixel = 0
		overlay.Active = true
		overlay.Visible = false
		overlay.Parent = gui

		group = Instance.new("Frame")
		group.Name = "Logo"
		group.ZIndex = 61
		group.AnchorPoint = Vector2.new(0.5, 0.5)
		group.Position = UDim2.fromScale(0.5, 0.5)
		group.Size = UDim2.fromOffset(340, 210)
		group.BackgroundTransparency = 1
		group.Parent = overlay
		logoScale = Instance.new("UIScale")
		logoScale.Scale = 0.5
		logoScale.Parent = group

		-- placa de madeira com chapéu, presilha de coroa e folhas (tudo num CanvasGroup: some e aparece junto)
		plate = Instance.new("CanvasGroup")
		plate.Name = "Placa"
		plate.ZIndex = 61
		plate.Position = UDim2.fromOffset(0, -55)
		plate.Size = UDim2.fromOffset(340, 270)
		plate.BackgroundTransparency = 1
		plate.BorderSizePixel = 0
		plate.GroupTransparency = 1
		plate.Parent = group
		local function part(name, cx, cy, w, h, color, radius, z, rot)
			local f = Instance.new("Frame")
			f.Name = name
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromOffset(cx, cy)
			f.Size = UDim2.fromOffset(w, h)
			f.BackgroundColor3 = color
			f.BorderSizePixel = 0
			f.ZIndex = z
			f.Rotation = rot or 0
			if radius == "pill" then
				pill(f)
			else
				round(f, radius)
			end
			border(f, THEME.Brown, 4)
			f.Parent = plate
			return f
		end
		local TAN = Color3.fromRGB(232, 196, 118)
		local board = part("Tabua", 170, 160, 310, 210, THEME.White, 28, 1)
		verticalGradient(board, Color3.fromRGB(246, 166, 62), Color3.fromRGB(214, 122, 34))
		part("Miolo", 170, 160, 276, 176, THEME.Paper, 20, 2):FindFirstChildOfClass("UIStroke").Thickness = 2.5
		part("ChapeuTopo", 170, 22, 66, 36, TAN, 18, 1)
		part("ChapeuFaixa", 170, 34, 66, 11, Color3.fromRGB(58, 136, 62), 3, 2)
		part("ChapeuAba", 170, 44, 128, 20, TAN, "pill", 3)
		part("FolhaE", 94, 42, 44, 20, THEME.Leaf, "pill", 1, -22)
		part("FolhaD", 246, 42, 44, 20, THEME.Leaf, "pill", 1, 22)
		part("Presilha", 170, 60, 150, 30, Color3.fromRGB(176, 182, 190), 10, 4)
		part("RebiteE", 118, 60, 12, 12, Color3.fromRGB(120, 126, 134), "pill", 5)
		part("RebiteD", 222, 60, 12, 12, Color3.fromRGB(120, 126, 134), "pill", 5)
		part("CoroaBase", 170, 62, 42, 20, Color3.fromRGB(250, 208, 52), 5, 5)
		part("CoroaE", 156, 48, 11, 11, Color3.fromRGB(250, 208, 52), "pill", 4)
		part("CoroaM", 170, 45, 12, 12, Color3.fromRGB(250, 208, 52), "pill", 4)
		part("CoroaD", 184, 48, 11, 11, Color3.fromRGB(250, 208, 52), "pill", 4)
		part("FolhaCantoE", 38, 246, 46, 20, THEME.Leaf, "pill", 3, -35)
		part("FolhaCantoE2", 66, 254, 40, 18, THEME.Leaf, "pill", 3, 10)

		glow = Instance.new("Frame")
		glow.Name = "Brilho"
		glow.ZIndex = 61
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromOffset(300, 180)
		glow.BackgroundColor3 = THEME.Lime
		glow.BackgroundTransparency = 1
		glow.BorderSizePixel = 0
		round(glow, 90)
		glow.Parent = group

		local useImage = type(CONFIG.LogoImage) == "string" and CONFIG.LogoImage ~= ""
		if useImage then
			local img = Instance.new("ImageLabel")
			img.Name = "Imagem"
			img.ZIndex = 62
			img.AnchorPoint = Vector2.new(0.5, 0.5)
			img.Position = UDim2.fromScale(0.5, 0.45)
			img.Size = UDim2.fromOffset(260, 150)
			img.BackgroundTransparency = 1
			img.Image = CONFIG.LogoImage
			img.ImageTransparency = 1
			img.ScaleType = Enum.ScaleType.Fit
			img.Parent = group
			textPark = img
		else
			textPark = label(group, "Park", "Park", 78, THEME.Ink)
			textPark.ZIndex = 62
			textPark.Position = UDim2.fromOffset(0, 8)
			textPark.Size = UDim2.new(1, 0, 0, 88)
			textPark.TextTransparency = 1
			local s1 = Instance.new("UIStroke")
			s1.Color = THEME.Wood
			s1.Thickness = 3
			s1.Transparency = 1
			s1.Parent = textPark
			textVoice = label(group, "Voice", "Voice", 78, THEME.Ink)
			textVoice.ZIndex = 62
			textVoice.Position = UDim2.fromOffset(0, 92)
			textVoice.Size = UDim2.new(1, 0, 0, 88)
			textVoice.TextTransparency = 1
			local s2 = Instance.new("UIStroke")
			s2.Color = THEME.Wood
			s2.Thickness = 3
			s2.Transparency = 1
			s2.Parent = textVoice
		end

		bar = Instance.new("Frame")
		bar.Name = "Barra"
		bar.ZIndex = 62
		bar.AnchorPoint = Vector2.new(0.5, 0)
		bar.Position = UDim2.new(0.5, 0, 0, 214)
		bar.Size = UDim2.fromOffset(0, 6)
		bar.BackgroundColor3 = THEME.Lime
		bar.BorderSizePixel = 0
		pill(bar)
		border(bar, THEME.Brown, 2)
		bar.Parent = group
	end

	local function strokes(alpha)
		for _, label_ in ipairs({ textPark, textVoice }) do
			if label_ then
				local stroke = label_:FindFirstChildOfClass("UIStroke")
				if stroke then
					tween(stroke, TweenInfo.new(0.35), { Transparency = alpha })
				end
			end
		end
	end
	local function textAlpha(alpha, time_)
		local info = TweenInfo.new(time_, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if textPark then
			if textPark:IsA("ImageLabel") then
				tween(textPark, info, { ImageTransparency = alpha })
			else
				tween(textPark, info, { TextTransparency = alpha })
			end
		end
		if textVoice then
			tween(textVoice, info, { TextTransparency = alpha })
		end
		strokes(alpha)
		if plate then
			tween(plate, info, { GroupTransparency = alpha })
		end
	end
	local function alive()
		return overlay ~= nil and overlay.Parent ~= nil
	end

	-- kind = "in" ou "out"; onDone roda quando termina (mesmo sem áudio)
	function C.play(kind, onDone)
		build()
		if C.busy then
			return
		end
		C.busy = true
		task.spawn(function()
			local ok = pcall(function()
				overlay.Visible = true
				logoScale.Scale = (kind == "in") and 0.5 or 0.85
				group.Rotation = (kind == "in") and -10 or 0
				bar.Size = UDim2.fromOffset(0, 6)
				glow.BackgroundTransparency = 1
				textAlpha(1, 0)
				if kind == "in" then
					play("entrada", 0.6)
					tween(overlay, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.25 })
					task.wait(0.55) -- a varredura de ar sobe
					if not alive() then
						return
					end
					tween(logoScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
					tween(group, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 })
					textAlpha(0, 0.35)
					tween(glow, TweenInfo.new(0.6), { BackgroundTransparency = 0.82 })
					task.wait(0.35)
					if not alive() then
						return
					end
					tween(bar, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(240, 6) })
					task.wait(1.25) -- acorde final soa com o título parado
					if not alive() then
						return
					end
					textAlpha(1, 0.45)
					tween(logoScale, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1.15 })
					tween(group, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Rotation = 8 })
					tween(glow, TweenInfo.new(0.45), { BackgroundTransparency = 1 })
					tween(bar, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
					tween(overlay, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
					task.wait(0.35)
				else
					play("saida", 0.6)
					tween(overlay, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.25 })
					tween(logoScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
					group.Rotation = 8
					tween(group, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 })
					textAlpha(0, 0.3)
					tween(glow, TweenInfo.new(0.4), { BackgroundTransparency = 0.82 })
					task.wait(0.45)
					if not alive() then
						return
					end
					tween(bar, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(240, 6) })
					task.wait(0.55)
					if not alive() then
						return
					end
					tween(bar, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, 6) })
					tween(logoScale, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.5 })
					tween(group, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Rotation = -10 })
					textAlpha(1, 0.5)
					tween(glow, TweenInfo.new(0.5), { BackgroundTransparency = 1 })
					tween(overlay, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
					task.wait(0.55)
				end
			end)
			C.busy = false
			if overlay and overlay.Parent then
				overlay.Visible = false
			end
			if onDone then
				pcall(onDone)
			end
			if not ok then
				(warn or print)("[ParkVoice] animação de entrada/saída falhou; seguindo sem ela")
			end
		end)
	end
	-- só corta a entrada; o som da saída termina de tocar depois que o painel some
	function C.stopSounds()
		for sound in pairs(C.sounds) do
			if sound.Name == "ParkVoiceCine_entrada" then
				C.sounds[sound] = nil
				pcall(function()
					sound:Destroy()
				end)
			end
		end
	end
	return C
end)()

-- ===================== abrir / fechar =====================
__PV_STAGE = "abrir_fechar"

local isOpen = false
local windowTween = nil
local baseScale = 1

-- Encolhe o painel inteiro em telas pequenas (mínimo 50%).
local function computeBaseScale()
	local camera = workspace.CurrentCamera
	if not camera then
		return 1
	end
	local viewport = camera.ViewportSize
	if viewport.X <= 0 or viewport.Y <= 0 then
		return 1
	end
	local fit = math.min(viewport.X / (CONFIG.Width + 60), viewport.Y / (CONFIG.Height + 60))
	return math.clamp(fit, 0.5, 1)
end

local function setOpen(open)
	if open == isOpen then
		return
	end
	isOpen = open
	if windowTween then
		windowTween:Cancel()
		windowTween = nil
	end
	if open then
		baseScale = computeBaseScale()
		window.Visible = true
		windowTween = tween(windowScale, POP_IN, { Scale = baseScale })
	else
		local closing = tween(windowScale, POP_OUT, { Scale = 0.01 })
		windowTween = closing
		closing.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not isOpen then
				window.Visible = false
			end
		end)
	end
end

-- Mantém o centro do painel dentro da tela.
local function clampWindow()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local halfX = camera.ViewportSize.X / 2
	local halfY = camera.ViewportSize.Y / 2
	if halfX <= 60 or halfY <= 40 then
		return
	end
	local position = window.Position
	window.Position = UDim2.new(
		0.5,
		math.clamp(position.X.Offset, -halfX + 60, halfX - 60),
		0.5,
		math.clamp(position.Y.Offset, -halfY + 40, halfY - 40)
	)
end

local viewportConnection = nil

local function onViewportChanged()
	baseScale = computeBaseScale()
	local animating = windowTween ~= nil and windowTween.PlaybackState == Enum.PlaybackState.Playing
	if isOpen and not animating then
		windowScale.Scale = baseScale
	end
	clampWindow()
end

local function bindCamera()
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(onViewportChanged)
	end
	onViewportChanged()
end

track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera))
bindCamera()

-- ===================== arrastar =====================

local dragging = false
local dragOrigin = nil
local windowOrigin = nil

dragArea.InputBegan:Connect(function(input)
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
		dragging = true
		dragOrigin = input.Position
		windowOrigin = window.Position
	end
end)

track(UserInputService.InputChanged:Connect(function(input)
	if not dragging then
		return
	end
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
		local delta = input.Position - dragOrigin
		window.Position = UDim2.new(
			windowOrigin.X.Scale,
			windowOrigin.X.Offset + delta.X,
			windowOrigin.Y.Scale,
			windowOrigin.Y.Offset + delta.Y
		)
	end
end))

track(UserInputService.InputEnded:Connect(function(input)
	if not dragging then
		return
	end
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
		dragging = false
		clampWindow()
	end
end))

-- ===================== tecla P e botões do header =====================

track(UserInputService.InputBegan:Connect(function(input, processed)
	-- processed = digitando no chat/caixa de texto ou clique consumido pela UI
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if featureApi.capturing or featureApi.skipInput == input then
		featureApi.skipInput = nil
		return
	end
	if CONFIG.ToggleKey and input.KeyCode == CONFIG.ToggleKey then
		setOpen(not isOpen)
	end
end))

close.MouseButton1Click:Connect(function()
	setOpen(false)
end)
close.MouseEnter:Connect(function()
	tween(close, FAST, { BackgroundColor3 = THEME.CloseHover })
end)
close.MouseLeave:Connect(function()
	tween(close, FAST, { BackgroundColor3 = THEME.White })
end)

local sidebarOpen = true
local function setSidebar(open)
	sidebarOpen = open
	local sideWidth = open and SIDEBAR_W or 0
	local contentX = open and (PAD * 2 + SIDEBAR_W) or PAD
	tween(side, SLIDE, { Size = UDim2.new(0, sideWidth, 1, -PAD * 2) })
	tween(content, SLIDE, {
		Position = UDim2.fromOffset(contentX, PAD),
		Size = UDim2.new(1, -(contentX + PAD), 1, -PAD * 2),
	})
end

burger.MouseButton1Click:Connect(function()
	setSidebar(not sidebarOpen)
end)

-- ===================== montagem e limpeza =====================

local handle = {}
local destroyed = false

local function teardown()
	if destroyed then
		return
	end
	destroyed = true
	pcall(featureApi.persist.freeze)
	if featureApi.cine then
		pcall(featureApi.cine.stopSounds)
	end
	if featureCleanup then
		pcall(featureCleanup)
	end
	if featureApi.playersCleanup then
		pcall(featureApi.playersCleanup)
	end
	if featureApi.autoCleanup then
		pcall(featureApi.autoCleanup)
	end
	if featureApi.tagStop then
		pcall(featureApi.tagStop)
	end
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	connections = {}
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	if windowTween then
		windowTween:Cancel()
		windowTween = nil
	end
	if ENV[ENV_KEY] == handle then
		ENV[ENV_KEY] = nil
	end
end

-- Se o jogo apagar a GUI, as conexões da tecla também morrem.
gui.Destroying:Connect(teardown)

__PV_STAGE = "montagem"
local function pickContainer()
	if typeof(gethui) == "function" then
		local ok, container = pcall(gethui)
		if ok and typeof(container) == "Instance" then
			return container
		end
	end
	local coreOk = pcall(function()
		return CoreGui:GetChildren()
	end)
	if coreOk then
		return CoreGui
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local container = pickContainer()
pcall(function()
	local leftover = container:FindFirstChild(GUI_NAME)
	if leftover then
		leftover:Destroy()
	end
end)
local mounted = pcall(function()
	gui.Parent = container
end)
if not mounted then
	gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

__PV_STAGE = "abrir_inicial"
-- contorno marrom nos cartões e botões (estilo desenho do jogo); vale também para itens criados depois
do
	local function skin(obj)
		pcall(function()
			if not (obj:IsA("Frame") or obj:IsA("TextButton")) or obj:FindFirstChildOfClass("UIStroke") or not obj:FindFirstChildOfClass("UICorner") then
				return
			end
			local c = obj.BackgroundColor3
			if obj.BackgroundTransparency < 1 and (c == THEME.Green or c == THEME.GreenDark or c == THEME.Paper) then
				border(obj, THEME.Brown, 2)
			end
		end)
	end
	for _, d in ipairs(window:GetDescendants()) do
		skin(d)
	end
	pcall(function()
		track(window.DescendantAdded:Connect(function(d)
			task.defer(skin, d)
		end))
	end)
end

selectTab(CONFIG.Tabs[1])
if CONFIG.StartOpen then
	if ENV.__PV_SemAnimacao == true then
		setOpen(true)
	else
		featureApi.cine.play("in", function()
			if not destroyed then
				setOpen(true)
			end
		end)
	end
end

handle.Gui = gui
handle.SetOpen = setOpen
handle.Toggle = function()
	setOpen(not isOpen)
end
handle.SelectTab = selectTab
-- Devolve a lista (ScrollingFrame) da aba, para colocar as funções depois.
handle.GetPage = function(name)
	local tab = tabs[name]
	return tab and tab.List or nil
end
handle.Destroy = function()
	teardown()
	gui:Destroy()
end
featureApi.unload = function()
	if destroyed then
		return
	end
	if ENV.__PV_SemAnimacao == true then
		handle.Destroy()
		return
	end
	setOpen(false)
	task.delay(0.15, function()
		featureApi.cine.play("out", function()
			handle.Destroy()
		end)
	end)
end
-- ===================== tags personalizadas + auras =====================
-- Uma tag é uma tabela pequena (texto, fonte, cores, efeito, aura) que vai junto no aviso de presença: cada
-- usuário do painel monta a tag e a aura dos outros no próprio cliente. Tudo que chega do canal é validado aqui.
__PV_STAGE = "tags"
featureApi.tags = (function()
	local T = {}
	local TEXT_MAX = 18
	local GLYPH = "[%z\1-\127\194-\244][\128-\191]*"

	T.FONTS = {
		"FredokaOne", "GrenzeGotisch", "Creepster", "Merriweather", "Fantasy", "Antique", "Fondamento",
		"GothamBold", "GothamBlack", "LuckiestGuy", "Bangers", "PermanentMarker", "SpecialElite", "Arcade", "SciFi",
		"Michroma", "Sarpanch", "Oswald", "TitilliumWeb", "DenkOne", "Cartoon", "IndieFlower", "AmaticSC", "Kalam",
		"Jura", "Bodoni", "Garamond",
	}
	T.PALETTE = {
		"FFFFFF", "C9CED6", "6B7280", "101014", "FF2A2A", "8A0A12", "FF7A1A", "FFC21A", "FFF27A", "8BE01A", "3FBF6A",
		"19E0B0", "4FD8FF", "2F7BFF", "1B2BB8", "9A4DFF", "D24BFF", "FF4FB0", "FFC0DC", "7A4A22",
	}
	T.EFFECTS = { "parado", "brilho", "pulsar", "arcoiris", "tremer" }
	T.EFFECT_NAMES = { parado = "Parado", brilho = "Brilho", pulsar = "Pulsar", arcoiris = "Arco-íris", tremer = "Tremer" }
	T.SIZES = { "1", "2", "3" }
	T.SIZE_NAMES = { ["1"] = "Pequeno", ["2"] = "Médio", ["3"] = "Grande" }
	local SIZE_STUDS = { ["1"] = 0.9, ["2"] = 1.3, ["3"] = 1.8 }

	T.AURAS = { "nenhuma", "pesadelo", "ceifador", "abissal", "fogoazul", "eterno", "fogobranco" }
	T.AURA_NAMES = {
		nenhuma = "Nenhuma", pesadelo = "Pesadelo", ceifador = "Ceifador", abissal = "Abissal", fogoazul = "Fogo azul",
		eterno = "Eterno", fogobranco = "Fogo branco",
	}

	local function setOf(list)
		local out = {}
		for _, item in ipairs(list) do
			out[item] = true
		end
		return out
	end
	local IS_FONT, IS_EFFECT, IS_SIZE, IS_AURA = setOf(T.FONTS), setOf(T.EFFECTS), setOf(T.SIZES), setOf(T.AURAS)

	function T.hex(text)
		local found = type(text) == "string" and string.match(text, "^%s*#?(%x%x%x%x%x%x)%s*$")
		return found and string.upper(found) or nil
	end
	local function color(hexText)
		return Color3.fromRGB(
			tonumber(string.sub(hexText, 1, 2), 16),
			tonumber(string.sub(hexText, 3, 4), 16),
			tonumber(string.sub(hexText, 5, 6), 16)
		)
	end
	T.color = color

	function T.cleanText(text)
		text = type(text) == "string" and text or ""
		text = string.gsub(text, "[%c%s]+", " ")
		text = string.match(text, "^%s*(.-)%s*$") or ""
		local out, count = {}, 0
		for glyph in string.gmatch(text, GLYPH) do
			count = count + 1
			if count > TEXT_MAX then
				break
			end
			out[count] = glyph
		end
		return table.concat(out), math.min(count, TEXT_MAX)
	end

	-- nil = tag original (USER verde)
	function T.sanitize(raw)
		if type(raw) ~= "table" then
			return nil
		end
		local text = T.cleanText(raw.x)
		return {
			x = text ~= "" and text or "USER",
			f = IS_FONT[raw.f] and raw.f or "FredokaOne",
			a = T.hex(raw.a) or "FFFFFF",
			b = T.hex(raw.b) or T.hex(raw.a) or "FFFFFF",
			o = T.hex(raw.o) or "101014",
			e = IS_EFFECT[raw.e] and raw.e or "parado",
			z = IS_SIZE[raw.z] and raw.z or "2",
			k = raw.k == "1" and "1" or "0", -- caixa atrás do texto
			r = IS_AURA[raw.r] and raw.r or "nenhuma",
			c = T.hex(raw.c) or "", -- cor da aura; vazio = cor própria dela
		}
	end

	function T.signature(cfg)
		if not cfg then
			return ""
		end
		return table.concat({ cfg.x, cfg.f, cfg.a, cfg.b, cfg.o, cfg.e, cfg.z, cfg.k, cfg.r, cfg.c }, "\1")
	end

	-- ---------- desenho da tag ----------
	-- Preenche `parent` com a tag e devolve a função que a anima (t em segundos, altura em pixels).
	function T.paint(parent, cfg)
		local holder = Instance.new("Frame")
		holder.Name = "Holder"
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.Size = UDim2.fromScale(1, 1)
		holder.BackgroundTransparency = 1
		holder.BorderSizePixel = 0
		holder.Parent = parent
		local scale = Instance.new("UIScale")
		scale.Parent = holder

		if cfg.k == "1" then
			holder.BackgroundTransparency = 0.25
			holder.BackgroundColor3 = color(cfg.o)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.28, 0)
			corner.Parent = holder
			local edge = Instance.new("UIStroke")
			edge.Name = "Edge"
			edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			edge.Color = color(cfg.a)
			edge.Thickness = 1.5
			edge.Parent = holder
		end

		local text = Instance.new("TextLabel")
		text.Name = "Title"
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.Position = UDim2.fromScale(0.5, 0.5)
		text.Size = UDim2.fromScale(0.92, 0.86)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font[cfg.f]
		text.Text = cfg.x
		text.TextScaled = true
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Parent = holder
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(color(cfg.a), color(cfg.b))
		gradient.Parent = text
		local outlineStroke = Instance.new("UIStroke")
		outlineStroke.Name = "Outline"
		outlineStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		outlineStroke.LineJoinMode = Enum.LineJoinMode.Round
		outlineStroke.Color = color(cfg.o)
		outlineStroke.Thickness = 1.5
		outlineStroke.Parent = text

		local effect = cfg.e
		if effect == "brilho" then
			local low, high = gradient.Color.Keypoints[1].Value, gradient.Color.Keypoints[#gradient.Color.Keypoints].Value
			gradient.Rotation = 20
			gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, low),
				ColorSequenceKeypoint.new(0.4, high),
				ColorSequenceKeypoint.new(0.5, low:Lerp(Color3.new(1, 1, 1), 0.8)),
				ColorSequenceKeypoint.new(0.6, high),
				ColorSequenceKeypoint.new(1, low),
			})
		end
		return function(t, height)
			if height and height > 0 then
				-- o contorno é em pixels; acompanha o tamanho da tag para não engolir o texto de longe
				outlineStroke.Thickness = math.max(0.5, math.min(4, height * 0.055))
			end
			if effect == "brilho" then
				gradient.Offset = Vector2.new((t * 0.6) % 2 - 1, 0)
			elseif effect == "arcoiris" then
				gradient.Rotation = 0
				gradient.Color = ColorSequence.new(
					Color3.fromHSV((t * 0.2) % 1, 0.75, 1),
					Color3.fromHSV((t * 0.2 + 0.35) % 1, 0.75, 1)
				)
			elseif effect == "pulsar" then
				scale.Scale = 0.95 + 0.07 * math.sin(t * 3.2)
			elseif effect == "tremer" then
				local strong = (t * 0.7) % 1 < 0.35 and 1 or 0.25
				holder.Rotation = math.noise(t * 11, 1) * 7 * strong
				holder.Position = UDim2.fromScale(0.5 + math.noise(t * 13, 2) * 0.03 * strong, 0.5 + math.noise(t * 13, 3) * 0.08 * strong)
			end
		end
	end

	-- tag em cima da cabeça; tamanho em studs
	function T.billboard(head, cfg, heightStuds)
		local h = SIZE_STUDS[cfg.z]
		local _, count = T.cleanText(cfg.x)
		local w = math.max(h * 1.8, h * (0.62 * count + 0.8))
		local gui = Instance.new("BillboardGui")
		gui.Adornee = head
		gui.Size = UDim2.fromScale(w, h)
		gui.SizeOffset = Vector2.new(0, 0.5)
		gui.StudsOffset = Vector3.new(0, heightStuds - 0.3, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.MaxDistance = 150
		gui.ResetOnSpawn = false
		local animate = T.paint(gui, cfg)
		return gui, function(t)
			animate(t, gui.AbsoluteSize.Y)
		end
	end

	-- ---------- auras (partículas que já vêm com o Roblox + círculo desenhado no chão) ----------
	local FIRE = "rbxasset://textures/particles/fire_main.dds"
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

	local function curve(points)
		local keys = {}
		for index, point in ipairs(points) do
			keys[index] = NumberSequenceKeypoint.new(point[1], point[2])
		end
		return NumberSequence.new(keys)
	end
	local function emitter(parent, spec)
		local e = Instance.new("ParticleEmitter")
		e.Name = "PV_Aura"
		e.Texture = spec.texture
		e.Color = ColorSequence.new(spec.c1, spec.c2 or spec.c1)
		e.LightEmission = spec.glow or 0
		e.LightInfluence = 0
		e.Rate = spec.rate
		e.Lifetime = NumberRange.new(spec.life[1], spec.life[2])
		e.Speed = NumberRange.new(spec.speed[1], spec.speed[2])
		e.SpreadAngle = spec.spread or Vector2.new(20, 20)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-70, 70)
		e.Acceleration = Vector3.new(0, spec.rise or 0, 0)
		e.Drag = spec.drag or 0
		e.Size = curve(spec.size)
		e.Transparency = curve(spec.fade)
		e.LockedToPart = spec.locked == true
		e.ZOffset = spec.z or 0
		e.Parent = parent
		return e
	end
	local FADE = { { 0, 1 }, { 0.15, 0.25 }, { 0.6, 0.55 }, { 1, 1 } }
	local SOLID = { { 0, 1 }, { 0.2, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }

	local function flames(at, c1, c2, strength)
		emitter(at, {
			texture = FIRE, c1 = c1, c2 = c2, glow = 1, rate = 34 * strength, life = { 0.7, 1.3 }, speed = { 2, 5 }, rise = 5,
			spread = Vector2.new(28, 28), size = { { 0, 1.6 }, { 0.35, 3.1 * strength }, { 1, 0.4 } }, fade = FADE, z = -0.6,
		})
	end
	local function smoke(at, c, rate, size)
		emitter(at, {
			texture = SMOKE, c1 = c, rate = rate, life = { 1.1, 2 }, speed = { 1, 3 }, rise = 3, drag = 1,
			spread = Vector2.new(60, 60), size = { { 0, size * 0.5 }, { 0.5, size }, { 1, size * 1.3 } }, fade = FADE, z = -1,
		})
	end
	local function sparks(at, c1, c2, rate, size)
		emitter(at, {
			texture = SPARK, c1 = c1, c2 = c2, glow = 1, rate = rate, life = { 0.9, 1.9 }, speed = { 1.5, 4.5 }, rise = 1.5,
			spread = Vector2.new(180, 180), size = { { 0, size }, { 0.5, size * 0.7 }, { 1, 0 } }, fade = SOLID, z = 0.4,
		})
	end

	-- círculo mágico: anéis, estrela e bolinhas feitos só com Frames num SurfaceGui
	local function circle(folder, c, studs, points)
		local part = Instance.new("Part")
		part.Name = "PV_AuraCircle"
		part.Size = Vector3.new(studs, 0.05, studs)
		part.Transparency = 1
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(600, 600)
		gui.LightInfluence = 0
		gui.Brightness = 2
		gui.Parent = part
		local disc = Instance.new("Frame")
		disc.Name = "Disc"
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromScale(0.5, 0.5)
		disc.Size = UDim2.fromOffset(600, 600)
		disc.BackgroundTransparency = 1
		disc.Parent = gui
		local function ring(x, y, diameter, thickness, fill)
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromOffset(300 + x, 300 + y)
			f.Size = UDim2.fromOffset(diameter, diameter)
			f.BackgroundColor3 = c
			f.BackgroundTransparency = fill or 1
			f.BorderSizePixel = 0
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = f
			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Color = c
			stroke.Thickness = thickness
			stroke.Parent = f
			f.Parent = disc
		end
		local function line(x1, y1, x2, y2, thickness)
			local f = Instance.new("Frame")
			local dx, dy = x2 - x1, y2 - y1
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromOffset(300 + (x1 + x2) / 2, 300 + (y1 + y2) / 2)
			f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), thickness)
			f.Rotation = math.deg(math.atan2(dy, dx))
			f.BackgroundColor3 = c
			f.BorderSizePixel = 0
			f.Parent = disc
		end
		ring(0, 0, 560, 7)
		ring(0, 0, 500, 3)
		ring(0, 0, 190, 5)
		ring(0, 0, 150, 2, 0.8)
		local radius, skip = 248, points == 5 and 2 or 1
		if points == 6 then
			skip = 2
		end
		for i = 0, points - 1 do
			local a = math.rad(i * 360 / points - 90)
			local b = math.rad((i + skip) * 360 / points - 90)
			line(math.cos(a) * radius, math.sin(a) * radius, math.cos(b) * radius, math.sin(b) * radius, 5)
			ring(math.cos(a) * 264, math.sin(a) * 264, 46, 5, 0.55)
		end
		for i = 0, 47 do
			local a = math.rad(i * 7.5)
			local inner = i % 4 == 0 and 255 or 264
			line(math.cos(a) * inner, math.sin(a) * inner, math.cos(a) * 275, math.sin(a) * 275, 4)
		end
		part.Parent = folder
		return part, disc
	end

	-- devolve { root, step(t), destroy() }
	local function makeAura(made, character, root, hum, cfg, folder)
		local function at(part, offset)
			local a = Instance.new("Attachment")
			a.Name = "PV_Aura"
			a.Position = offset
			a.Parent = part
			made[#made + 1] = a
			return a
		end
		local function pick(default)
			return cfg.c ~= "" and color(cfg.c) or color(default)
		end
		local BLACK = Color3.fromRGB(8, 4, 8)
		local WHITE = Color3.new(1, 1, 1)
		-- distância do centro do personagem até o chão (R6: HipHeight 0 e pernas de 2 studs)
		local foot = root.Size.Y / 2 + (hum.HipHeight > 0 and hum.HipHeight or 2)
		local disc, disc2, part, part2 = nil, nil, nil, nil
		local feet = Vector3.new(0, 0.6 - foot, 0)
		local middle = Vector3.new(0, 0, 0)

		if cfg.r == "pesadelo" then
			local c = pick("FF1A1A")
			flames(at(root, feet), c, c:Lerp(BLACK, 0.45), 1.15)
			flames(at(root, middle), c, c:Lerp(BLACK, 0.3), 0.8)
			smoke(at(root, middle), BLACK, 9, 3.2)
			sparks(at(root, middle), c:Lerp(WHITE, 0.5), c, 12, 0.35)
		elseif cfg.r == "ceifador" then
			local c = pick("D02BFF")
			part, disc = circle(folder, c, 11, 5)
			smoke(at(root, feet), c:Lerp(BLACK, 0.35), 12, 3.4)
			sparks(at(root, middle), c:Lerp(WHITE, 0.4), c, 16, 0.4)
			flames(at(root, Vector3.new(0, 1.5, 0)), c, c:Lerp(BLACK, 0.4), 0.6)
		elseif cfg.r == "abissal" then
			local c = pick("FF1F2E")
			smoke(at(root, Vector3.new(0, 2.5, 0)), BLACK, 22, 4.4)
			smoke(at(root, feet), BLACK, 14, 3.6)
			flames(at(root, feet), c, c:Lerp(BLACK, 0.5), 1.4)
			flames(at(root, Vector3.new(0, 2.5, 0)), c, c:Lerp(BLACK, 0.6), 0.9)
		elseif cfg.r == "fogoazul" then
			local c = pick("2F7BFF")
			flames(at(root, feet), c:Lerp(WHITE, 0.35), c, 1.2)
			flames(at(root, middle), c:Lerp(WHITE, 0.55), c, 0.7)
			sparks(at(root, middle), WHITE, c, 14, 0.4)
		elseif cfg.r == "eterno" then
			local c = pick("5CDCFF")
			part, disc = circle(folder, c, 9, 6)
			part2, disc2 = circle(folder, c:Lerp(WHITE, 0.4), 5, 12)
			sparks(at(root, middle), WHITE, c, 22, 0.45)
		elseif cfg.r == "fogobranco" then
			local c = pick("FFFFFF")
			local function small(partName, offset, strength)
				local p = character:FindFirstChild(partName)
				if p and p:IsA("BasePart") then
					flames(at(p, offset), c, c, strength)
					return true
				end
			end
			small("Head", Vector3.new(-0.2, 0.15, -0.55), 0.16)
			small("Head", Vector3.new(0.2, 0.15, -0.55), 0.16)
			for _, sideName in ipairs({ "Left", "Right" }) do
				if not small(sideName .. "Hand", middle, 0.4) then
					small(sideName .. " Arm", Vector3.new(0, -0.9, 0), 0.4)
				end
				if not small(sideName .. "Foot", middle, 0.4) then
					small(sideName .. " Leg", Vector3.new(0, -0.9, 0), 0.4)
				end
			end
		end
		if part then
			made[#made + 1] = part
		end
		if part2 then
			made[#made + 1] = part2
		end
		return {
			root = root,
			step = function(t)
				if not part or not root.Parent then
					return
				end
				local base = root.Position - Vector3.new(0, foot - 0.08, 0)
				part.CFrame = CFrame.new(base)
				disc.Rotation = (t * 24) % 360
				if part2 then
					part2.CFrame = CFrame.new(base + Vector3.new(0, 0.05, 0))
					disc2.Rotation = (-t * 50) % 360
				end
			end,
			destroy = function()
				for _, item in ipairs(made) do
					pcall(function()
						item:Destroy()
					end)
				end
			end,
		}
	end

	function T.aura(character, root, hum, cfg, folder)
		if cfg.r == "nenhuma" then
			return nil
		end
		local made = {}
		local ok, aura = pcall(makeAura, made, character, root, hum, cfg, folder)
		if not ok then
			for _, item in ipairs(made) do -- falhou no meio: não deixa pedaço de aura solto
				item:Destroy()
			end
			error(aura, 0)
		end
		return aura
	end

	-- ---------- minha tag (salva no arquivo de opções do painel) ----------
	local HttpService = game:GetService("HttpService")
	local SAVE_KEY = "tag:minha"
	T.mine = nil
	T.onChange = nil
	pcall(function()
		local saved = featureApi.persist.get(SAVE_KEY)
		if type(saved) == "string" and saved ~= "" then
			T.mine = T.sanitize(HttpService:JSONDecode(saved))
		end
	end)
	function T.setMine(cfg)
		T.mine = T.sanitize(cfg)
		pcall(function()
			featureApi.persist.set(SAVE_KEY, T.mine and HttpService:JSONEncode(T.mine) or "")
		end)
		if T.onChange then
			pcall(T.onChange)
		end
	end
	return T
end)()

-- Tag "USER" na cabeça de quem usa o painel (mesmo canal ntfy.sh e mesmo aviso do Lua UI).
-- Quem avisou com o mesmo JobId do servidor ganha a tag; a sua aparece sempre. Sai junto com o painel.
do
	local tagStopFn, tagInfoFn = (function()
	-- ===================== CONFIG =====================
	local NTFY_TOPIC = "psyes1h3ym3i8yqesog3fw" -- tópico do canal do Lua UI (SYNC_CHANNEL, decodificado do seu LuaUI.lua)
	local NTFY_URL = "https://ntfy.sh/"
	local TAG_TEXT = "USER"
	local POLL_SECONDS = 9
	local TAG_COLOR = Color3.fromRGB(63, 191, 106)
	local TAG_BACK = Color3.fromRGB(15, 42, 26)
	local TAG_HEIGHT_STUDS = 3.4 -- se ficar por cima de outra tag (ex. do dono), aumente
	-- ==================================================

	local Players = game:GetService("Players")
	local HttpService = game:GetService("HttpService")
	local localPlayer = Players.LocalPlayer
	if not localPlayer then
		return
	end

	local env = {}
	if typeof(getgenv) == "function" then
		local okEnv, got = pcall(getgenv)
		if okEnv and type(got) == "table" then
			env = got
		end
	end

	-- reexecutar troca a instância antiga em vez de duplicar
	if type(env.__PV_TAG_USER) == "table" and type(env.__PV_TAG_USER.stop) == "function" then
		pcall(env.__PV_TAG_USER.stop)
	end

	local TAG_NAME = "PV_UserTag"
	local alive = true
	local presence = {} -- [userId] = jobId do último aviso
	local presenceInfo = {} -- [userId] = {j, n, d} (para a aba Usuários)
	local tags = featureApi.tags
	local styles = {} -- [userId] = tag personalizada que a pessoa publicou

	local function httpRequest()
		local fn = env.request or env.http_request
		if type(fn) ~= "function" and type(env.syn) == "table" then
			fn = env.syn.request
		end
		if type(fn) == "function" then
			return fn
		end
		return nil
	end

	local HEADERS = {
		["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36",
		["Accept"] = "application/json",
	}

	local function headers(extra)
		local out = {}
		for key, value in pairs(HEADERS) do
			out[key] = value
		end
		for key, value in pairs(extra or {}) do
			out[key] = value
		end
		return out
	end

	local function request(options)
		local fn = httpRequest()
		if not fn then
			return nil
		end
		local ok, response = pcall(fn, options)
		if ok and type(response) == "table" then
			return response
		end
		return nil
	end

	-- aviso único de presença, no formato que o Lua UI já lê
	local function announce()
		local okEncode, body = pcall(function()
			return HttpService:JSONEncode({
				u = localPlayer.UserId,
				n = localPlayer.Name,
				d = localPlayer.DisplayName,
				j = game.JobId,
				t = tags.mine or "", -- "" = tag original
			})
		end)
		if not okEncode then
			return false
		end
		for attempt = 1, 3 do
			local response = request({
				Url = NTFY_URL .. NTFY_TOPIC,
				Method = "POST",
				Body = body,
				Headers = headers({ ["Content-Type"] = "text/plain" }),
			})
			if not response then
				return false
			end
			local code = response.StatusCode or response.Status
			if code == 200 then
				return true
			end
			if attempt < 3 then
				task.wait(3 * attempt)
			end
		end
		return false
	end

	local cursor = "12h" -- primeiro lê as últimas 12 h; depois só o que for novo
	local backoff = nil

	local function poll()
		local response = request({
			Url = NTFY_URL .. NTFY_TOPIC .. "/json?poll=1&since=" .. cursor,
			Method = "GET",
			Headers = headers(),
		})
		if not response then
			return false
		end
		local code = response.StatusCode or response.Status
		if code == 429 then
			backoff = math.min(120, (backoff or POLL_SECONDS) * 2)
			return false
		end
		if code ~= 200 then
			cursor = "12h"
			return false
		end
		backoff = nil
		for line in string.gmatch(tostring(response.Body or ""), "[^\r\n]+") do
			local okLine, item = pcall(function()
				return HttpService:JSONDecode(line)
			end)
			if okLine and type(item) == "table" and item.event == "message" then
				if type(item.id) == "string" then
					cursor = item.id
				end
				if type(item.message) == "string" then
					local okMsg, data = pcall(function()
						return HttpService:JSONDecode(item.message)
					end)
					if okMsg and type(data) == "table" and tonumber(data.u) and type(data.j) == "string" then
						presence[tonumber(data.u)] = data.j
						-- aviso sem o campo t vem do Lua UI ou de versão antiga: mantém a tag que já era conhecida
						if data.t ~= nil then
							styles[tonumber(data.u)] = tags.sanitize(data.t)
						end
						presenceInfo[tonumber(data.u)] = { j = data.j, n = tostring(data.n or ""), d = tostring(data.d or "") }
					end
				end
			end
		end
		return true
	end

	local function usesScript(player)
		if player == localPlayer then
			return true
		end
		return presence[player.UserId] ~= nil and presence[player.UserId] == game.JobId
	end

	local function makeTag(head)
		local gui = Instance.new("BillboardGui")
		gui.Name = TAG_NAME
		gui.Adornee = head
		gui.Size = UDim2.fromOffset(64, 22)
		gui.StudsOffset = Vector3.new(0, TAG_HEIGHT_STUDS, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 250
		gui.ResetOnSpawn = false

		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = TAG_BACK
		frame.BorderSizePixel = 0
		frame.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = TAG_COLOR
		stroke.Thickness = 1.5
		stroke.Parent = frame

		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.GothamBold
		text.Text = TAG_TEXT
		text.TextSize = 14
		text.TextColor3 = TAG_COLOR
		text.Parent = frame

		gui.Parent = head
		return gui
	end

	local live = {} -- [player] = { head, root, sig, tag, animate, aura }
	local auraFolder = nil

	local function styleOf(player)
		if player == localPlayer then
			return tags.mine
		end
		return styles[player.UserId]
	end

	local function drop(player)
		local item = live[player]
		if not item then
			return
		end
		live[player] = nil
		pcall(function()
			item.tag:Destroy()
		end)
		if item.aura then
			item.aura.destroy()
		end
	end

	local function build(player, character, head)
		local cfg = styleOf(player)
		local item = { head = head, sig = tags.signature(cfg) }
		if cfg then
			item.tag, item.animate = tags.billboard(head, cfg, TAG_HEIGHT_STUDS)
			item.tag.Name = TAG_NAME
			item.tag.Parent = head
			local root = character:FindFirstChild("HumanoidRootPart")
			local hum = character:FindFirstChildOfClass("Humanoid")
			if root and hum and cfg.r ~= "nenhuma" then
				if not auraFolder or not auraFolder.Parent then
					auraFolder = Instance.new("Folder")
					auraFolder.Name = "PV_Auras"
					auraFolder.Parent = workspace
				end
				local okAura, aura = pcall(tags.aura, character, root, hum, cfg, auraFolder)
				if okAura then
					item.aura = aura
				else
					pcall(warn, "[ParkVoice Tag] aura não montou: " .. tostring(aura))
				end
			elseif cfg.r ~= "nenhuma" then
				item.sig = nil -- personagem ainda carregando: monta de novo na próxima volta
			end
		else
			item.tag = makeTag(head)
		end
		live[player] = item
	end

	local function refreshTags()
		local here = {}
		for _, player in ipairs(Players:GetPlayers()) do
			here[player] = true
			local character = player.Character
			local head = character and character:FindFirstChild("Head")
			local item = live[player]
			if not head or not usesScript(player) then
				drop(player)
			elseif not item or item.head ~= head or not item.tag.Parent or item.sig ~= tags.signature(styleOf(player)) then
				drop(player)
				pcall(build, player, character, head)
			end
		end
		for player in pairs(live) do
			if not here[player] then
				drop(player)
			end
		end
	end

	local stepFailed = false
	local stepConn = game:GetService("RunService").RenderStepped:Connect(function()
		local now = os.clock() % 1000
		for _, item in pairs(live) do
			local okStep, err = pcall(function()
				if item.animate then
					item.animate(now)
				end
				if item.aura then
					item.aura.step(now)
				end
			end)
			if not okStep and not stepFailed then
				stepFailed = true
				pcall(warn, "[ParkVoice Tag] animação: " .. tostring(err))
			end
		end
	end)

	local function removeAllTags()
		local all = {}
		for player in pairs(live) do
			all[#all + 1] = player
		end
		for _, player in ipairs(all) do
			drop(player)
		end
		if auraFolder then
			auraFolder:Destroy()
			auraFolder = nil
		end
	end

	-- mudou na aba Tags: aparece na hora para você e vai para os outros quando você parar de mexer
	local announceAt = nil
	tags.onChange = function()
		announceAt = os.clock() + 2.5
		pcall(refreshTags)
	end

	local function stop()
		if not alive then
			return
		end
		alive = false
		tags.onChange = nil
		stepConn:Disconnect()
		removeAllTags()
		if env.__PV_TAG_USER and env.__PV_TAG_USER.stop == stop then
			env.__PV_TAG_USER = nil
		end
	end
	env.__PV_TAG_USER = { stop = stop }

	-- repõe as tags (respawn, jogador novo) sem depender de eventos
	task.spawn(function()
		while alive do
			pcall(refreshTags)
			task.wait(0.5)
		end
	end)

	-- publica ao abrir, quando a tag muda e a cada 3 h (o canal guarda os avisos por 12 h)
	task.spawn(function()
		task.wait(1 + math.random() * 2)
		pcall(announce)
		local last = os.clock()
		while alive do
			task.wait(0.5)
			local now = os.clock()
			if alive and ((announceAt and now >= announceAt and now - last >= 6) or now - last > 10800) then
				announceAt = nil
				last = now
				pcall(announce)
			end
		end
	end)

	task.spawn(function()
		task.wait(3.5)
		while alive do
			pcall(poll)
			task.wait(backoff or POLL_SECONDS)
		end
	end)

	if not httpRequest() then
		pcall(warn, "[ParkVoice Tag] o executor não tem request/http_request: só a sua tag aparece, e só para você.")
	end

	return stop, function()
		return presenceInfo
	end
	end)()
	featureApi.tagStop = function()
		if type(tagStopFn) == "function" then
			pcall(tagStopFn)
		end
	end
	featureApi.tagUsers = tagInfoFn
end

-- ===================== aba Tags (personalizar a própria tag e aura) =====================
__PV_STAGE = "aba_tags"
do
	local tab = tabs["Tags"]
	if tab then
		local T = featureApi.tags
		local page = tab.List
		local order = 0
		local painters = {} -- funções que atualizam o que está marcado
		local previewAnim, previewBox = nil, nil
		local function nextOrder()
			order = order + 1
			return order
		end
		-- o que está na tela; começa da tag salva
		local function base()
			return T.mine or T.sanitize({ x = "USER", f = "GothamBold", a = "3FBF6A", b = "3FBF6A", o = "0F2A1A", k = "1", z = "1" })
		end
		local function repaint()
			for _, fn in ipairs(painters) do
				pcall(fn)
			end
		end
		local function change(fields)
			local cfg = {}
			for key, value in pairs(base()) do
				cfg[key] = value
			end
			for key, value in pairs(fields) do
				cfg[key] = value
			end
			T.setMine(cfg)
			repaint()
		end

		local function section(text)
			local item = label(page, "Section_" .. text, text, 20, THEME.Ink)
			item.LayoutOrder = nextOrder()
			item.Size = UDim2.new(1, 0, 0, 26)
			item.TextXAlignment = Enum.TextXAlignment.Left
		end
		local function grid(name, parent, cell, gap)
			local frame = Instance.new("Frame")
			frame.Name = name
			frame.LayoutOrder = nextOrder()
			frame.Size = UDim2.new(1, 0, 0, 0)
			frame.AutomaticSize = Enum.AutomaticSize.Y
			frame.BackgroundTransparency = 1
			frame.BorderSizePixel = 0
			local layout = Instance.new("UIGridLayout")
			layout.CellSize = cell
			layout.CellPadding = UDim2.fromOffset(gap, gap)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = frame
			frame.Parent = parent
			return frame
		end
		local DARK = Color3.fromRGB(44, 40, 52)
		local function chip(parent, index, name, text, onClick)
			local button = Instance.new("TextButton")
			button.Name = name
			button.LayoutOrder = index
			button.BackgroundColor3 = DARK
			button.BorderSizePixel = 0
			button.AutoButtonColor = false
			button.Font = THEME.Font
			button.Text = text
			button.TextSize = 16
			button.TextColor3 = THEME.White
			button.TextTruncate = Enum.TextTruncate.AtEnd
			round(button, 10)
			local edge = border(button, THEME.Brown, 2)
			button.Parent = parent
			pressable(button, 0.96, 1.04)
			button.MouseButton1Click:Connect(onClick)
			return button, edge
		end
		local function mark(edge, active)
			edge.Color = active and THEME.Lime or THEME.Brown
			edge.Thickness = active and 3.5 or 2
		end
		local function field(name, text, placeholder, width)
			local box = Instance.new("TextBox")
			box.Name = name
			box.Size = width
			box.BackgroundColor3 = THEME.White
			box.BorderSizePixel = 0
			box.ClearTextOnFocus = false
			box.Font = THEME.Font
			box.PlaceholderText = placeholder
			box.PlaceholderColor3 = THEME.Muted
			box.Text = text
			box.TextColor3 = THEME.Ink
			box.TextSize = 18
			round(box, 10)
			border(box, THEME.Brown, 2)
			return box
		end

		-- ---------- prévia ----------
		do
			local stage = Instance.new("Frame")
			stage.Name = "Previa"
			stage.Position = UDim2.fromOffset(4, 4)
			stage.Size = UDim2.new(1, -14, 0, 72)
			stage.BackgroundColor3 = DARK
			stage.BorderSizePixel = 0
			stage.ClipsDescendants = true
			round(stage, 14)
			border(stage, THEME.Brown, 2.5)
			-- fica fixa em cima: a lista rola por baixo e você vê a tag mudando
			stage.Parent = page.Parent
			page.Position = UDim2.fromOffset(0, 82)
			page.Size = UDim2.new(1, 0, 1, -82)
			local function draw()
				if previewBox then
					previewBox:Destroy()
				end
				local cfg = base()
				local height = ({ ["1"] = 34, ["2"] = 48, ["3"] = 60 })[cfg.z]
				previewBox = Instance.new("Frame")
				previewBox.Name = "Tag"
				previewBox.AnchorPoint = Vector2.new(0.5, 0.5)
				previewBox.Position = UDim2.fromScale(0.5, 0.5)
				local _, count = T.cleanText(cfg.x)
				previewBox.Size = UDim2.new(0, math.max(80, math.min(380, height * (0.62 * count + 0.8))), 0, height)
				previewBox.BackgroundTransparency = 1
				previewBox.Parent = stage
				local animate = T.paint(previewBox, cfg)
				previewAnim = function(t)
					animate(t, height)
				end
				previewAnim(0)
			end
			painters[#painters + 1] = draw
			track(RunService.Heartbeat:Connect(function()
				if previewAnim and page.Parent.Visible and window.Visible then
					pcall(previewAnim, os.clock() % 1000)
				end
			end))
		end

		-- ---------- texto ----------
		section("Texto da tag")
		do
			local box = field("Texto", base().x, "até 18 letras", UDim2.new(1, 0, 0, 40))
			box.LayoutOrder = nextOrder()
			box.Parent = page
			box.FocusLost:Connect(function()
				local text = T.cleanText(box.Text)
				if text == "" then
					text = "USER"
				end
				box.Text = text
				if text ~= base().x then
					change({ x = text })
				end
			end)
			painters[#painters + 1] = function()
				box.Text = base().x
			end
		end

		-- ---------- fonte ----------
		section("Fonte")
		do
			local frame = grid("Fontes", page, UDim2.new(1 / 3, -6, 0, 38), 8)
			local edges = {}
			for index, fontName in ipairs(T.FONTS) do
				local button, edge = chip(frame, index, "Fonte_" .. fontName, fontName, function()
					change({ f = fontName })
				end)
				button.Font = Enum.Font[fontName]
				edges[fontName] = edge
			end
			painters[#painters + 1] = function()
				local cfg = base()
				for fontName, edge in pairs(edges) do
					mark(edge, cfg.f == fontName)
				end
			end
		end

		-- ---------- cores ----------
		local function colorRow(text, key, emptyText)
			section(text)
			local frame = grid("Cores_" .. key, page, UDim2.fromOffset(30, 30), 8)
			local edges = {}
			local function choose(value)
				change({ [key] = value })
			end
			if emptyText then
				local button, edge = chip(frame, 0, "Cor_original", "X", function()
					choose("")
				end)
				button.TextSize = 18
				edges[""] = edge
			end
			for index, hexText in ipairs(T.PALETTE) do
				local button, edge = chip(frame, index, "Cor_" .. hexText, "", function()
					choose(hexText)
				end)
				button.BackgroundColor3 = T.color(hexText)
				edges[hexText] = edge
			end
			local box = field("Hex_" .. key, "", "#RRGGBB" .. (emptyText and " (X = " .. emptyText .. ")" or ""), UDim2.new(1, 0, 0, 34))
			box.LayoutOrder = nextOrder()
			box.Parent = page
			box.FocusLost:Connect(function()
				local value = T.hex(box.Text)
				if value and value ~= base()[key] then
					choose(value)
				else
					repaint()
				end
			end)
			painters[#painters + 1] = function()
				local value = base()[key]
				for hexText, edge in pairs(edges) do
					mark(edge, hexText == value)
				end
				box.Text = value ~= "" and "#" .. value or ""
			end
		end
		colorRow("Cor de cima", "a")
		colorRow("Cor de baixo", "b")
		colorRow("Contorno", "o")

		-- ---------- efeito, tamanho, fundo ----------
		local function options(text, key, list, names, columns)
			section(text)
			local frame = grid("Opcoes_" .. key, page, UDim2.new(1 / columns, -7, 0, 38), 8)
			local edges = {}
			for index, value in ipairs(list) do
				local _, edge = chip(frame, index, "Opcao_" .. value, names[value], function()
					change({ [key] = value })
				end)
				edges[value] = edge
			end
			painters[#painters + 1] = function()
				local current = base()[key]
				for value, edge in pairs(edges) do
					mark(edge, value == current)
				end
			end
		end
		options("Efeito", "e", T.EFFECTS, T.EFFECT_NAMES, 3)
		options("Tamanho", "z", T.SIZES, T.SIZE_NAMES, 3)
		options("Fundo", "k", { "0", "1" }, { ["0"] = "Só o texto", ["1"] = "Com caixa" }, 2)
		options("Aura", "r", T.AURAS, T.AURA_NAMES, 3)
		colorRow("Cor da aura", "c", "cor da própria aura")

		repaint()
	end
end

-- ===================== aba Usuários (só dono e amigos) =====================
-- Mostra quem está usando o painel/Lua UI: neste servidor e, à parte, quem avisou em outros servidores.
__PV_STAGE = "usuarios"
do
	local tab = tabs["Usuários"]
	if tab then
		local page = tab.List
		local function header(order, text)
			local item = label(page, "Section_" .. text, text, 22, THEME.Ink)
			item.LayoutOrder = order
			item.Size = UDim2.new(1, 0, 0, 30)
			item.TextXAlignment = Enum.TextXAlignment.Left
			return item
		end
		local function note(order, text)
			local item = label(page, "Note_" .. order, text, 15, THEME.Muted)
			item.LayoutOrder = order
			item.Size = UDim2.new(1, 0, 0, 40)
			item.TextWrapped = true
			item.TextXAlignment = Enum.TextXAlignment.Left
			return item
		end
		local function box(order, name)
			local frame = Instance.new("Frame")
			frame.Name = name
			frame.LayoutOrder = order
			frame.Size = UDim2.new(1, 0, 0, 0)
			frame.AutomaticSize = Enum.AutomaticSize.Y
			frame.BackgroundTransparency = 1
			frame.BorderSizePixel = 0
			local layout = Instance.new("UIListLayout")
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Padding = UDim.new(0, 6)
			layout.Parent = frame
			frame.Parent = page
			return frame
		end
		local function addRow(parent, order, title, subtitle)
			local card = Instance.new("Frame")
			card.Name = "Usuario_" .. order
			card.LayoutOrder = order
			card.Size = UDim2.new(1, 0, 0, 40)
			card.BackgroundColor3 = THEME.Green
			card.BorderSizePixel = 0
			round(card, 12)
			card.Parent = parent
			local name = label(card, "Name", title, 18, THEME.Ink)
			name.Position = UDim2.fromOffset(12, 0)
			name.Size = UDim2.new(0.62, -12, 1, 0)
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local extra = label(card, "Extra", subtitle, 14, THEME.Ink)
			extra.Position = UDim2.new(0.62, 0, 0, 0)
			extra.Size = UDim2.new(0.38, -12, 1, 0)
			extra.TextXAlignment = Enum.TextXAlignment.Right
			extra.TextTruncate = Enum.TextTruncate.AtEnd
		end
		local function clear(frame)
			for _, child in ipairs(frame:GetChildren()) do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
		end
		local function shownName(entry)
			if entry.d ~= "" and entry.n ~= "" and entry.d ~= entry.n then
				return entry.d .. " (@" .. entry.n .. ")"
			end
			return (entry.n ~= "" and entry.n) or (entry.d ~= "" and entry.d) or "?"
		end

		header(1, "Neste servidor")
		local countLabel = note(2, "")
		local here = box(3, "Aqui")
		header(4, "Em outros servidores")
		note(5, "Avisaram nas últimas 12 h. Podem já ter saído do jogo.")
		local there = box(6, "Outros")

		local function refresh()
			local info = (featureApi.tagUsers and featureApi.tagUsers()) or {}
			clear(here)
			clear(there)
			local mine = {}
			local inServer = {}
			for _, player in ipairs(Players:GetPlayers()) do
				local entry = info[player.UserId]
				if player == LocalPlayer then
					mine = { d = player.DisplayName, n = player.Name }
				elseif entry and entry.j == game.JobId then
					inServer[#inServer + 1] = { id = player.UserId, entry = entry }
				end
			end
			table.sort(inServer, function(a, b)
				return shownName(a.entry):lower() < shownName(b.entry):lower()
			end)
			addRow(here, 1, shownName(mine), "você")
			for index, item in ipairs(inServer) do
				addRow(here, index + 1, shownName(item.entry), tostring(item.id))
			end
			countLabel.Text = tostring(#inServer + 1) .. " usando agora neste servidor"
			local others = {}
			for id, entry in pairs(info) do
				if entry.j ~= game.JobId and id ~= LocalPlayer.UserId then
					others[#others + 1] = { id = id, entry = entry }
				end
			end
			table.sort(others, function(a, b)
				return shownName(a.entry):lower() < shownName(b.entry):lower()
			end)
			for index = 1, math.min(#others, 25) do
				addRow(there, index, shownName(others[index].entry), tostring(others[index].id))
			end
		end

		task.spawn(function()
			while not destroyed do
				if page.Visible then
					pcall(refresh)
				end
				task.wait(2)
			end
		end)
	end
end

ENV[ENV_KEY] = handle
featureApi.persist.start()

return handle

end, function(err)
	return tostring(err) .. "\n" .. debug.traceback()
end)

if not __PV_ok then
	local msg = "[ParkVoice] ERRO na etapa '" .. __PV_STAGE .. "': " .. tostring(__PV_res)
	;(warn or print)(msg)
	pcall(function()
		local g = Instance.new("ScreenGui")
		g.Name = "ParkVoiceADM_Erro"
		g.ResetOnSpawn = false
		g.DisplayOrder = 1000
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -40, 0, 140)
		t.Position = UDim2.fromOffset(20, 20)
		t.BackgroundColor3 = Color3.fromRGB(120, 10, 10)
		t.TextColor3 = Color3.new(1, 1, 1)
		t.TextWrapped = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.Font = Enum.Font.Code
		t.TextSize = 14
		t.Text = msg
		t.Parent = g
		local ok, c = pcall(function() return gethui() end)
		g.Parent = (ok and typeof(c) == "Instance") and c or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end)
	return nil
end

if __PV_res == nil then
	return nil -- jogo errado: nada carregado
end
(warn or print)("[ParkVoice] painel carregado — tecla P abre/fecha")
return __PV_res
