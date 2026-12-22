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
	Tabs = { "Início", "Jogador", "Jogadores", "Ilhas", "Auto", "Configurações" },
	Width = 640,
	Height = 440,
	StartOpen = true,
	LogoImage = "", -- opcional: "rbxassetid://NÚMERO" de uma imagem sua para o lugar do título animado
}

local THEME = {
	Font = Enum.Font.FredokaOne,

	White = Color3.fromRGB(255, 255, 255),
	Stroke = Color3.fromRGB(214, 222, 218),

	Green = Color3.fromRGB(32, 222, 108), -- cards e título "Menu" do jogo
	GreenHover = Color3.fromRGB(78, 233, 140),
	GreenDark = Color3.fromRGB(24, 160, 74), -- botão "VIP" do jogo
	Muted = Color3.fromRGB(140, 206, 166),
	TopoLine = Color3.fromRGB(208, 245, 223), -- linhas do fundo topográfico

	BurgerTop = Color3.fromRGB(38, 212, 106),
	BurgerBottom = Color3.fromRGB(14, 136, 62),

	RedTop = Color3.fromRGB(255, 124, 128),
	RedBottom = Color3.fromRGB(236, 66, 76),
	RedEdge = Color3.fromRGB(190, 40, 52),
	CloseHover = Color3.fromRGB(228, 228, 228),

	SignBoard = Color3.fromRGB(17, 76, 44), -- placa "Ilha da Música"
	SignBorder = Color3.fromRGB(246, 184, 38),
	SignText = Color3.fromRGB(250, 238, 208),
	SignTextEdge = Color3.fromRGB(8, 40, 22),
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
border(header, THEME.Stroke, 1.5)
header.Parent = window

-- título em duas linhas, "Park" em cima e "Voice" embaixo, centralizado
local title = label(header, "Title", (CONFIG.Title:gsub(" ", "\n")), 27, THEME.Green)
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
round(close, 11)
verticalGradient(close, THEME.RedTop, THEME.RedBottom)
border(close, THEME.RedEdge, 2, 0.1)
close.Parent = header

local closeGlyph = label(close, "Glyph", "X", 28, THEME.White)
closeGlyph.Size = UDim2.fromScale(1, 1)
outline(closeGlyph, THEME.RedEdge, 1, 0.45)
pressable(close, 0.88)

-- ===================== corpo =====================

local body = Instance.new("Frame")
body.Name = "Body"
body.ZIndex = 1
body.Position = UDim2.fromOffset(0, BODY_Y)
body.Size = UDim2.new(1, 0, 1, -BODY_Y)
body.BackgroundColor3 = THEME.White
body.BorderSizePixel = 0
round(body, BODY_RADIUS)
border(body, THEME.Stroke, 1.5)
body.Parent = window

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
tabLayout.Padding = UDim.new(0, 8)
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
border(plaque, THEME.SignBorder, 4)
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
	list.ScrollBarImageColor3 = THEME.GreenDark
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
		color = THEME.GreenDark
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
	button.Size = UDim2.new(1, 0, 0, 44)
	button.BackgroundColor3 = THEME.Green
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = THEME.Font
	button.Text = name
	button.TextColor3 = THEME.White
	button.TextSize = (#name > 11) and 17 or 20
	round(button, 14)
	button.Parent = tabList
	pressable(button, 0.96, 1.06)

	local indicator = Instance.new("Frame")
	indicator.Name = "Indicator"
	indicator.AnchorPoint = Vector2.new(0, 0.5)
	indicator.Position = UDim2.new(0, 8, 0.5, 0)
	indicator.Size = UDim2.fromOffset(4, 18)
	indicator.BackgroundColor3 = THEME.White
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
	card.BackgroundColor3 = Color3.fromRGB(238, 252, 243)
	card.BorderSizePixel = 0
	round(card, 14)
	border(card, THEME.TopoLine, 1.5)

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

	local heading = label(card, "Heading", titleText, 22, THEME.GreenDark)
	heading.LayoutOrder = 1
	heading.Size = UDim2.new(1, 0, 0, 26)
	heading.TextXAlignment = Enum.TextXAlignment.Left

	local body = label(card, "Body", bodyText, 16, Color3.fromRGB(70, 110, 86))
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
		azure = THEME.Green,
		deep = THEME.GreenDark,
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

	local name = label(card, "Name", text, 20, THEME.White)
	name.Position = UDim2.fromOffset(16, 0)
	name.Size = UDim2.new(1, -90, 1, 0)
	name.TextXAlignment = Enum.TextXAlignment.Left

	local switch = Instance.new("Frame")
	switch.Name = "Switch"
	switch.AnchorPoint = Vector2.new(1, 0.5)
	switch.Position = UDim2.new(1, -14, 0.5, 0)
	switch.Size = UDim2.fromOffset(52, 26)
	switch.BackgroundColor3 = THEME.GreenDark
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
	knob.Parent = switch

	local isOn = false
	local persistKey = "t:" .. text
	local function set(value, silent)
		isOn = value
		tween(switch, FAST, { BackgroundColor3 = value and THEME.White or THEME.GreenDark })
		tween(knob, FAST, {
			Position = value and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = value and THEME.Green or THEME.White,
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
				btn.BackgroundColor3 = (capturingId == id) and THEME.White or THEME.GreenDark
				btn.TextColor3 = (capturingId == id) and THEME.GreenDark or THEME.White
			end
		end

		local intro = label(tab.List, "Intro", "Atalhos de teclado", 22, THEME.GreenDark)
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

			local name = label(row, "Name", a.text, 19, THEME.White)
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
		modeCard.TextColor3 = THEME.White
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
		local panelHead = label(tab.List, "Section_Painel", "Painel", 22, THEME.GreenDark)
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
		border(bar, THEME.Green, 3)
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
		box.TextColor3 = THEME.Green
		box.PlaceholderText = "Selecione um filtro"
		box.PlaceholderColor3 = THEME.Green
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
			button.BackgroundColor3 = on and THEME.White or THEME.GreenDark
			button.TextColor3 = on and THEME.GreenDark or THEME.White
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
			line.BackgroundColor3 = THEME.Green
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

			local nameLabel = label(frame, "Name", player.DisplayName, 20, THEME.White)
			nameLabel.Position = UDim2.fromOffset(62, 6)
			nameLabel.Size = UDim2.new(1, -74, 0, 24)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

			local userLabel = label(frame, "User", "@" .. player.Name, 14, Color3.fromRGB(214, 255, 230))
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
		local h = label(list, "Section_" .. text, text, 22, THEME.GreenDark)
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
		local title = label(card, "Name", name, 20, THEME.White)
		title.Position = UDim2.fromOffset(16, 6)
		title.Size = UDim2.new(1, onDelete and -190 or -110, 0, 26)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextTruncate = Enum.TextTruncate.AtEnd
		local sub = label(card, "Source", subtitle, 14, THEME.White)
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
			emptyNote = label(list, "Note", scanning and "Procurando ilhas no mapa..." or "Nenhuma ilha achada ainda. Chegue perto de uma e aperte Atualizar, ou salve sua posição acima.", 16, THEME.GreenDark)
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
	saveCard.BackgroundColor3 = THEME.White
	saveCard.BorderSizePixel = 0
	round(saveCard, 14)
	border(saveCard, THEME.Green, 3)
	saveCard.Parent = list
	local nameBox = Instance.new("TextBox")
	nameBox.Name = "Input"
	nameBox.BackgroundTransparency = 1
	nameBox.Position = UDim2.fromOffset(14, 0)
	nameBox.Size = UDim2.new(1, -160, 1, 0)
	nameBox.Font = THEME.Font
	nameBox.TextSize = 19
	nameBox.TextColor3 = THEME.GreenDark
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
		local header = label(page, "Section_" .. text, text, 22, THEME.GreenDark)
		header.LayoutOrder = nextOrder()
		header.Size = UDim2.new(1, 0, 0, 30)
		header.TextXAlignment = Enum.TextXAlignment.Left
		return header
	end
	function Lib.Toggle(page, text, desc, default, onChange)
		local card, set = toggleCard(page, nextOrder(), text, onChange)
		card.Name = "Toggle_" .. text
		local name = card:FindFirstChild("Name")
		name.TextTruncate = Enum.TextTruncate.AtEnd
		if desc and desc ~= "" then
			local tall = #desc > 36
			card.Size = UDim2.new(1, 0, 0, tall and 76 or 64)
			name.Position = UDim2.fromOffset(16, 6)
			name.Size = UDim2.new(1, -90, 0, 28)
			local d = label(card, "Desc", desc, 14, THEME.White)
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
		return set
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
		local name = label(card, "Name", text, 20, THEME.White)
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
		local note = label(page, "Note", text, 15, THEME.GreenDark)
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


local DIRS = {Up = {0, -1}, Down = {0, 1}, Left = {-1, 0}, Right = {1, 0}}


local function snakeCycle(cols, rows)
if A.cyc and A.cyc.cols == cols and A.cyc.rows == rows then return A.cyc end
local cyc = {cols = cols, rows = rows, n = cols * rows, idx = {}, ok = false}
A.cyc = cyc
if cols < 2 or rows < 2 or (cols * rows) % 2 ~= 0 then return cyc end
local W2, H2, tr = cols, rows, false
if H2 % 2 ~= 0 then W2, H2, tr = rows, cols, true end 
local path = {}
local function add(x, y) if tr then x, y = y, x end path[#path + 1] = {x, y} end
for x = 0, W2 - 1 do add(x, 0) end
for y = 1, H2 - 1 do
if y % 2 == 1 then for x = W2 - 1, 1, -1 do add(x, y) end
else for x = 1, W2 - 1 do add(x, y) end end
end
for y = H2 - 1, 1, -1 do add(0, y) end
if #path ~= cyc.n then return cyc end
for i, c in ipairs(path) do cyc.idx[c[2] * cols + c[1]] = i - 1 end
cyc.ok = true
return cyc
end
local function snakeStep()
local b = ensureOpen("SnakeApp", "BaseSnake")
if not b then return end
A.restartIfOver(b)
local area = b:FindFirstChild("GameArea")
local root = area and area:FindFirstChild("RenderRoot")
local pad = b:FindFirstChild("DPad")
if not (root and pad) then return end
local segs, food, head = {}, nil, nil
for _, f in ipairs(root:GetChildren()) do
if f:IsA("Frame") and f.Visible then
if f:FindFirstChildOfClass("UIStroke") then food = f
else
segs[#segs + 1] = f
if not head and f:FindFirstChildWhichIsA("Frame") then head = f end
end
end
end
if not (head and food) then return end

if segs[1] ~= head then
for i, f in ipairs(segs) do if f == head then table.remove(segs, i) break end end
table.insert(segs, 1, head)
end
local function cen(f) return f.AbsolutePosition + f.AbsoluteSize / 2 end
local pitch = head.AbsoluteSize.X * 1.0868
if #segs >= 2 then
local d = (cen(segs[1]) - cen(segs[2]))
local m = math.max(math.abs(d.X), math.abs(d.Y))
if m > 4 then pitch = m end
end
local o = root.AbsolutePosition
local cols = math.max(2, math.floor(root.AbsoluteSize.X / pitch + 0.5))
local rows = math.max(2, math.floor(root.AbsoluteSize.Y / pitch + 0.5))
local function cell(f)
local c = cen(f)
return math.floor((c.X - o.X) / pitch), math.floor((c.Y - o.Y) / pitch)
end
local hx, hy = cell(head)
local fx, fy = cell(food)
local sig = hx .. "," .. hy .. ">" .. fx .. "," .. fy .. "#" .. #segs
local tnow = os.clock()
if A.snakeSig == sig and tnow - (A.snakeAt or 0) < 0.35 then return end 
A.snakeSig, A.snakeAt = sig, tnow
local order = {"Up", "Right", "Down", "Left"} 
if #segs >= 2 then
local nx0, ny0 = cell(segs[2])
local dx0, dy0 = hx - nx0, hy - ny0
for i, nm in ipairs(order) do
local d0 = DIRS[nm]
if d0[1] == dx0 and d0[2] == dy0 then table.remove(order, i) table.insert(order, 1, nm) break end
end
end
local blocked = {}
for i = 2, #segs - 1 do
local x, y = cell(segs[i])
blocked[x .. "," .. y] = true
end
local function free(x, y) return x >= 0 and y >= 0 and x < cols and y < rows and not blocked[x .. "," .. y] end

do
local cyc = snakeCycle(cols, rows)
if cyc.ok then
local N, idx = cyc.n, cyc.idx
local function try(sign)
local function ix(x, y)
local i = idx[y * cols + x]
if i == nil then return nil end
if sign < 0 then i = N - 1 - i end
return i
end
local hi, fi = ix(hx, hy), ix(fx, fy)
if not hi or not fi then return nil end

local tx, ty = cell(segs[#segs])
local ti = ix(tx, ty)
if not ti then return nil end
local prevI, span = ti, 0
for k = #segs - 1, 1, -1 do
local bx, by = cell(segs[k])
local bi = ix(bx, by)
if not bi then return nil end
local st = (bi - prevI) % N
if st == 0 then return nil end
span = span + st
prevI = bi
end
if span >= N then return nil end
local T = (ti - hi) % N 
if #segs == 1 then T = N end
local df = (fi - hi) % N 
local maxD = 1
if #segs * 2 < N then maxD = math.max(1, math.min(df, T - 3)) end 
local bestN, bestD = nil, 0
for _, n in ipairs(order) do
local d = DIRS[n]
local nx, ny = hx + d[1], hy + d[2]
if free(nx, ny) then
local ni = ix(nx, ny)
if ni then
local dd = (ni - hi) % N
if dd >= 1 and dd <= maxD and dd > bestD then bestN, bestD = n, dd end
end
end
end
return bestN
end
local first = A.cycSign or 1
local choice = try(first)
if not choice then choice = try(-first) if choice then A.cycSign = -first end end
if choice and pad:FindFirstChild(choice) then press(pad[choice]) return end
end
end

local prev, queue, qi = {}, {{hx, hy}}, 1
prev[hx .. "," .. hy] = false
local found = false
while qi <= #queue do
local cur = queue[qi] qi = qi + 1
if cur[1] == fx and cur[2] == fy then found = true break end
for _, dn in ipairs(order) do
local d = DIRS[dn]
local nx, ny = cur[1] + d[1], cur[2] + d[2]
local k = nx .. "," .. ny
if free(nx, ny) and prev[k] == nil then
prev[k] = cur[1] .. "," .. cur[2]
queue[#queue + 1] = {nx, ny}
end
end
end
local function area_from(x, y)
local seen, st, n = {[x .. "," .. y] = true}, {{x, y}}, 0
while #st > 0 do
local c = table.remove(st)
n = n + 1
for _, dn in ipairs(order) do
local d = DIRS[dn]
local nx, ny = c[1] + d[1], c[2] + d[2]
local k = nx .. "," .. ny
if free(nx, ny) and not seen[k] then seen[k] = true st[#st + 1] = {nx, ny} end
end
end
return n
end
local pick
if found then
local k = fx .. "," .. fy
local stepk = k
while prev[k] do stepk = k k = prev[k] end
local sx, sy = string.match(stepk, "(-?%d+),(-?%d+)")
sx, sy = tonumber(sx), tonumber(sy)
if area_from(sx, sy) >= #segs then
for _, n in ipairs(order) do local d = DIRS[n] if hx + d[1] == sx and hy + d[2] == sy then pick = n end end
end
end
if not pick then
local best = -1
for _, n in ipairs(order) do
local d = DIRS[n]
local nx, ny = hx + d[1], hy + d[2]
if free(nx, ny) then
local a = area_from(nx, ny)
if a > best then best = a pick = n end
end
end
end
if pick and pad:FindFirstChild(pick) then press(pad[pick]) end
end


local function reflect(x, lo, hi)
local w = hi - lo
if w <= 0 then return x end
local t = (x - lo) % (2 * w)
if t > w then t = 2 * w - t end
return lo + t
end
local function pongStep()
local b = ensureOpen("PongApp", "BasePong")
if not b then holdDown(nil) return end
local area, ctl = b:FindFirstChild("GameArea"), b:FindFirstChild("Controls")
if not (area and ctl) then return end
local objs = {}
for _, f in ipairs(area:GetChildren()) do
if f:IsA("GuiObject") and f.Visible and not f:IsA("GuiButton") and f.Name ~= "CenterLine" and f.AbsoluteSize.X > 1 then objs[#objs + 1] = f end
end
if #objs < 2 then A.restartIfOver(b) return end
table.sort(objs, function(a, c) return a.AbsoluteSize.X * a.AbsoluteSize.Y < c.AbsoluteSize.X * c.AbsoluteSize.Y end)
local ball = objs[1]
local pad
for _, f in ipairs(objs) do
if f ~= ball and (not pad or f.AbsolutePosition.Y > pad.AbsolutePosition.Y) then pad = f end
end
if not pad then return end
local ap, asz = area.AbsolutePosition, area.AbsoluteSize
local bc, pc = ball.AbsolutePosition + ball.AbsoluteSize / 2, pad.AbsolutePosition + pad.AbsoluteSize / 2
local now = os.clock()
local P = A.pong or {}
A.pong = P
local target = bc.X
if P.t and now - P.t > 0.004 then
local dt = now - P.t
local vx0, vy0 = (bc.X - P.x) / dt, (bc.Y - P.y) / dt
local vx, vy = (P.vx or vx0) * 0.5 + vx0 * 0.5, (P.vy or vy0) * 0.5 + vy0 * 0.5 
P.vx, P.vy = vx, vy
if vy > 20 and pc.Y > bc.Y then
local tt = (pc.Y - pad.AbsoluteSize.Y / 2 - bc.Y) / vy
target = reflect(bc.X + vx * tt, ap.X + ball.AbsoluteSize.X / 2, ap.X + asz.X - ball.AbsoluteSize.X / 2)
elseif vy < -20 then
target = ap.X + asz.X / 2 
end
end
P.t, P.x, P.y = now, bc.X, bc.Y
local dead = pad.AbsoluteSize.X * 0.12
local want
if target > pc.X + dead then want = ctl:FindFirstChild("Right")
elseif target < pc.X - dead then want = ctl:FindFirstChild("Left") end
holdDown(want)
end
A.cleanup.pong = function() holdDown(nil) A.pong = nil end


local function colorDist(a, c) return (a.R - c.R) ^ 2 + (a.G - c.G) ^ 2 + (a.B - c.B) ^ 2 end
local function numIn(t) return tonumber(string.match(t or "", "%d+")) end
local function stroopStep()
local b = ensureOpen("StroopApp", "BaseStroop")
if not b then return end
local word, box, score = b:FindFirstChild("Word"), b:FindFirstChild("Buttons"), b:FindFirstChild("Score")
if not (word and box and score) then return end
A.restartIfOver(b)
local S = A.stroop or {mode = "ink", fails = 0}
A.stroop = S
local sc = numIn(score.Text) or 0
local txt = word.Text
local wsig = txt .. "|" .. word.TextColor3:ToHex()
if S.pending then
local age = os.clock() - S.pending.t
if age < 0.1 then return end
local changed = wsig ~= S.pending.sig
if sc > S.pending.sc then S.fails = 0 S.pending = nil
elseif changed or age > 0.9 then

S.fails = S.fails + 1
if S.fails >= 2 then S.mode = S.mode == "ink" and "text" or "ink" S.fails = 0 end
S.pending = nil
else return end 
end
if txt == "" or txt == "—" then return end
local best, bd
for _, btn in ipairs(box:GetChildren()) do
if btn:IsA("GuiButton") and btn.Visible then
if S.mode == "text" then
if string.upper(btn.Text) == string.upper(txt) then best = btn break end
else
local d = colorDist(btn.BackgroundColor3, word.TextColor3)
if not bd or d < bd then bd, best = d, btn end
end
end
end
if best then
press(best)
S.pending = {t = os.clock(), sc = sc, sig = wsig}
end
end
A.cleanup.stroop = function() A.stroop = nil end


local function simonStep()
local b = ensureOpen("SimonApp", "BaseSimon")
if not b then return end
local grid, status = b:FindFirstChild("Grid"), b:FindFirstChild("Status")
if not (grid and status) then return end
local M = A.sim or {base = {}, flash = {}, seq = {}, turn = false}
A.sim = M
if #M.seq == 0 and not M.busy then A.restartIfOver(b) end
local st = string.lower(status.Text or "")
local myTurn = string.find(st, "vez") ~= nil or string.find(st, "turn") ~= nil
if M.busy then return end
if myTurn and not M.turn then
M.turn = true
if #M.seq > 0 then
M.busy = true
local seq = M.seq
task.spawn(function()
task.wait(0.15)
for _, nm in ipairs(seq) do
local btn = grid:FindFirstChild(nm)
if not A.on.sim then break end
if btn then press(btn) end
task.wait(0.2)
end
M.busy = false
M.seq = {}
M.base, M.flash = {}, {}
end)
end
return
end
if not myTurn then
if M.turn then M.turn = false M.seq = {} end
if #M.seq == 0 and next(M.flash) == nil and M.seqAt and os.clock() - M.seqAt > 8 then M.base = {} end
for _, btn in ipairs(grid:GetChildren()) do
if btn:IsA("GuiButton") then
local sc = btn:FindFirstChildOfClass("UIScale")
local sig = bright(btn.BackgroundColor3) + (1 - btn.BackgroundTransparency) * 0.5 + (sc and sc.Scale or 1) * 0.2
local base0 = M.base[btn.Name]
if not base0 then M.base[btn.Name] = sig
else
local diff = math.abs(sig - base0)
if diff > 0.05 then
if not M.flash[btn.Name] then
M.flash[btn.Name] = true
M.seqAt = os.clock()
M.seq[#M.seq + 1] = btn.Name
end
else
M.flash[btn.Name] = false
M.base[btn.Name] = base0 * 0.9 + sig * 0.1
end
end
end
end
end
end
A.cleanup.sim = function() A.sim = nil end


local function solvePuzzle(bd, N, W, limit)
local size = N * N
W = W or 1.8
limit = limit or 25
local tStart, tY = os.clock(), os.clock()
local gr, gc = {}, {}
for v = 1, size - 1 do gr[v] = math.floor((v - 1) / N) gc[v] = (v - 1) % N end
local h = 0
local blank
for i = 1, size do
local v = bd[i]
if v == 0 then blank = i
else h = h + math.abs(math.floor((i - 1) / N) - gr[v]) + math.abs((i - 1) % N - gc[v]) end
end
local path, nodes = {}, 0
local OPP = {[1] = 2, [2] = 1, [3] = 4, [4] = 3}
local DR, DC = {-1, 1, 0, 0}, {0, 0, -1, 1}
local function search(g, bound, last)
if g + W * h > bound then return g + W * h end
if h == 0 then return true end
nodes = nodes + 1
if nodes % 1024 == 0 then
if os.clock() - tY > 0.03 then task.wait() tY = os.clock() end
if os.clock() - tStart > limit then return false end
end
local br, bc = math.floor((blank - 1) / N), (blank - 1) % N
local mn = math.huge
for d = 1, 4 do
if d ~= OPP[last] then
local nr, nc = br + DR[d], bc + DC[d]
if nr >= 0 and nr < N and nc >= 0 and nc < N then
local ni = nr * N + nc + 1
local t = bd[ni]
local oldd = math.abs(nr - gr[t]) + math.abs(nc - gc[t])
local newd = math.abs(br - gr[t]) + math.abs(bc - gc[t])
bd[blank], bd[ni] = t, 0
local ob = blank
blank = ni
h = h + newd - oldd
path[g + 1] = t
local r = search(g + 1, bound, d)
h = h - (newd - oldd)
blank = ob
bd[ni], bd[ob] = t, 0
if r == true then return true end
if r == false then return false end
if r < mn then mn = r end
end
end
end
return mn
end
local bound = W * h
while true do
local r = search(0, bound, 0)
if r == true then
local out = {}
for i = 1, #path do
if path[i] == nil then break end
out[#out + 1] = path[i]
end
return out
end
if r == false or r == math.huge then return nil end
bound = r
end
end
local function readBoard(grid)
local tiles = {}
for _, t in ipairs(grid:GetChildren()) do
if t:IsA("GuiButton") and t.Visible then
local n = tonumber(string.match(t.Text or "", "%d+"))
if n then tiles[#tiles + 1] = {n = n, o = t} end
end
end
local N = math.floor(math.sqrt(#tiles + 1) + 0.5)
if N < 2 or N * N - 1 ~= #tiles then return end
local gp, gs = grid.AbsolutePosition, grid.AbsoluteSize
local cw = gs.X / N
local bd, byNum = {}, {}
for i = 1, N * N do bd[i] = 0 end
for _, t in ipairs(tiles) do
local c = t.o.AbsolutePosition + t.o.AbsoluteSize / 2
local col = math.clamp(math.floor((c.X - gp.X) / cw), 0, N - 1)
local row = math.clamp(math.floor((c.Y - gp.Y) / cw), 0, N - 1)
bd[row * N + col + 1] = t.n
byNum[t.n] = t.o
end
return bd, N, byNum
end
local function slideStep()
local b = ensureOpen("SlideApp", "BaseSlide")
if not b then return end
local grid = b:FindFirstChild("Grid")
if not grid then return end
local bd, N, byNum = readBoard(grid)
if not bd then return end
local solved = true
for i = 1, N * N - 1 do if bd[i] ~= i then solved = false break end end
if solved then return end
local moves
for _, cfg in ipairs({{1.8, 6}, {3, 8}, {6, 12}}) do 
if not A.on.slide or not shown(b) then return end
moves = solvePuzzle(table.clone(bd), N, cfg[1], cfg[2])
if moves then break end
end
if not moves then Toast("Auto: Slide 15", "Não consegui resolver este tabuleiro") task.wait(3) return end
for _, num in ipairs(moves) do
if not A.on.slide or not shown(b) then return end
local t = byNum[num]
if not (t and t.Parent) then return end
local p0 = t.AbsolutePosition
press(t)
local t0 = os.clock()
while (t.AbsolutePosition - p0).Magnitude < 1 and os.clock() - t0 < 0.7 do task.wait() end
local moved = (t.AbsolutePosition - p0).Magnitude >= 1
if not moved then return end 
end
end


local function greenish(c) return c.G > c.R * 1.15 and c.G > c.B * 1.15 end
local function flappyStep()
local b = ensureOpen("FlappyApp", "BaseFlappy")
if not b then return end
local area = b:FindFirstChild("GameArea")
local tapBtn = area and area:FindFirstChild("TapOverlay") or b:FindFirstChild("TapButton")
if not area then return end
local ap, asz = area.AbsolutePosition, area.AbsoluteSize
local bird, pipes = nil, {}
for _, d in ipairs(area:GetDescendants()) do
if d:IsA("GuiObject") and d.Visible and d.Name ~= "Ground" and d.Name ~= "Grass" and d.Name ~= "TapOverlay" and d.AbsoluteSize.X > 2 then
local sz = d.AbsoluteSize
if (d:IsA("Frame") and greenish(d.BackgroundColor3) and d.BackgroundTransparency < 0.5 and sz.X < asz.X * 0.35) then
pipes[#pipes + 1] = d
elseif not d:IsA("GuiButton") and not d:IsA("TextLabel") and sz.X < asz.X * 0.16 and sz.X > asz.X * 0.025
and not (d:IsA("Frame") and greenish(d.BackgroundColor3)) then
local cx = d.AbsolutePosition.X + sz.X / 2
if cx < ap.X + asz.X * 0.5 then
if not bird or math.abs(cx - (ap.X + asz.X * 0.25)) < math.abs(bird.AbsolutePosition.X + bird.AbsoluteSize.X / 2 - (ap.X + asz.X * 0.25)) then bird = d end
end
end
end
end
if not bird then return end
local F = A.flap or {last = 0, y = nil, t = 0, moved = os.clock()}
A.flap = F
local now = os.clock()
local by = bird.AbsolutePosition.Y + bird.AbsoluteSize.Y / 2
local bx = bird.AbsolutePosition.X + bird.AbsoluteSize.X
local vy = 0
if F.y and now > F.t then vy = (by - F.y) / (now - F.t) end
if F.y and math.abs(by - F.y) > 0.5 then F.moved = now end
F.y, F.t = by, now

local nearest = math.huge
for _, p in ipairs(pipes) do
local r = p.AbsolutePosition.X + p.AbsoluteSize.X
if r > bird.AbsolutePosition.X and p.AbsolutePosition.X < nearest then nearest = p.AbsolutePosition.X end
end
local gapTop, gapBot
local mid = ap.Y + asz.Y * 0.45
for _, p in ipairs(pipes) do
local r = p.AbsolutePosition.X + p.AbsoluteSize.X
if r > bird.AbsolutePosition.X and math.abs(p.AbsolutePosition.X - nearest) < asz.X * 0.12 then
local top, bot = p.AbsolutePosition.Y, p.AbsolutePosition.Y + p.AbsoluteSize.Y
if (top + bot) / 2 < mid then gapTop = math.max(gapTop or -math.huge, bot)
else gapBot = math.min(gapBot or math.huge, top) end
end
end
local target
if gapTop and gapBot then target = (gapTop + gapBot) / 2 + (gapBot - gapTop) * 0.18
else target = ap.Y + asz.Y * 0.5 end
local look = 0.11 
local need = (by + math.max(vy, 0) * look) > target and vy > -asz.Y * 0.15
if gapTop and gapBot and by > gapBot - asz.Y * 0.06 then need = true end 
if now - F.moved > 1.2 then need = true end
if need and now - F.last > 0.2 then
F.last = now
if now - F.moved > 1.2 then F.moved = now end
press(tapBtn)
elseif not gapTop and now - F.last > 1.5 then
F.last = now
press(tapBtn) 
end
A.restartIfOver(b)
end
A.cleanup.flap = function() A.flap = nil end


local function tapTargets(targets, perStep)
local n = 0
for _, o in ipairs(targets) do
local last = A.tapped[o]
if not last or os.clock() - last > 0.25 then
A.tapped[o] = os.clock()
if o:IsA("GuiButton") then press(o) else vimClick(o) end
n = n + 1
if n >= perStep then break end
end
end
end
local function isUiThing(o)
return o:IsA("UICorner") or o:IsA("UIStroke") or o:IsA("UIGradient") or o:IsA("UIScale") or o:IsA("UIAspectRatioConstraint") or o:IsA("UIListLayout") or o:IsA("UIPadding")
end
local function whackStep()
local b = ensureOpen("WhackApp", "BaseWhack")
if not b then return end
local area = b:FindFirstChild("GameArea")
if not area then return end
local targets = {}
for _, d in ipairs(area:GetDescendants()) do
if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 4 and not string.find(d.Name, "^Hole_") and not string.find(d.Name, "^Ring_") and not string.find(d.Name, "^Tuft_") then
local isMole = d:IsA("GuiButton") or (d.Parent and string.find(d.Parent.Name, "^Hole_"))
if isMole and d:IsDescendantOf(area) and A.liveTarget(d, area) and not A.badTarget(d) then targets[#targets + 1] = d end
end
end
tapTargets(targets, 10)
if #targets == 0 then A.restartIfOver(b) end
end


local function bubbleStep()
local b = ensureOpen("BubbleApp", "BaseBubble")
if not b then return end
local area = b:FindFirstChild("GameArea")
if not area then return end
local targets = {}
for _, d in ipairs(area:GetChildren()) do
if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 4 and not string.find(d.Name, "^DecoBubble") and A.liveTarget(d, area) and not A.badTarget(d) then targets[#targets + 1] = d end
end
table.sort(targets, function(x, y) return x.AbsolutePosition.Y < y.AbsolutePosition.Y end) 
tapTargets(targets, 16)
if #targets == 0 then A.restartIfOver(b) end
end


local function cardSig(c)
local parts = {}
local function add(o)
local t = ""
if o:IsA("TextLabel") or o:IsA("TextButton") then t = t .. "T" .. o.Text .. math.floor(o.TextTransparency * 10) end
if o:IsA("ImageLabel") or o:IsA("ImageButton") then t = t .. "I" .. o.Image .. math.floor(o.ImageTransparency * 10) end
if o:IsA("GuiObject") then
local bc = o.BackgroundColor3
t = t .. "B" .. math.floor(bc.R * 255) .. "," .. math.floor(bc.G * 255) .. "," .. math.floor(bc.B * 255) .. math.floor(o.BackgroundTransparency * 10) .. (o.Visible and "v" or "h")
end
parts[#parts + 1] = t
end
add(c)
for _, d in ipairs(c:GetDescendants()) do
if d:IsA("GuiObject") then add(d) end
end
return table.concat(parts, "|")
end
local function memoryStep()
local b = ensureOpen("MemoryApp", "BaseMemory")
if not b then return end
local area = b:FindFirstChild("GameArea")
if not area then return end
local function getCards()
local cards = {}
for _, c in ipairs(area:GetDescendants()) do
if c:IsA("GuiButton") and c.Visible and c.AbsoluteSize.X > 8 then cards[#cards + 1] = c end
end
table.sort(cards, function(x, y)
local dy = x.AbsolutePosition.Y - y.AbsolutePosition.Y
if math.abs(dy) > 4 then return dy < 0 end
return x.AbsolutePosition.X < y.AbsolutePosition.X
end)
return cards
end
local cards = getCards()
if #cards < 4 then return end

local M = A.mem
if not M or M.n ~= #cards then
M = {seen = {}, matched = {}, count = 0, n = #cards}
A.mem = M
end
local cnt, hidden, best = {}, nil, 0
for _, c in ipairs(cards) do
local sg = cardSig(c)
cnt[sg] = (cnt[sg] or 0) + 1
if cnt[sg] > best then best, hidden = cnt[sg], sg end
end
if best == #cards and M.count > 0 then
M.seen, M.matched, M.count = {}, {}, 0 
end
if not M.hidden or best == #cards then M.hidden = hidden end
local function cardAt(i) return getCards()[i] end
local function sigAt(i) local c = cardAt(i) return c and cardSig(c) end
local function isUp(i) local sg = sigAt(i) return sg ~= nil and sg ~= M.hidden end
local function click(i) local c = cardAt(i) if c then press(c) end end
local function flip(i)
click(i)
local t0 = os.clock()
task.wait(0.05)
while not isUp(i) and os.clock() - t0 < 1.5 do task.wait() end
if not isUp(i) then
if os.clock() - (A.errAt.memnote or 0) > 10 then
A.errAt.memnote = os.clock()
Toast("Auto: Memória", "Cliquei na carta mas ela não virou")
end
return nil
end
local last, stable = sigAt(i), 0
while stable < 2 and os.clock() - t0 < 2.5 do
task.wait(0.04)
local now = sigAt(i)
if now == last then stable = stable + 1 else last, stable = now, 0 end
end
if last and last ~= M.hidden then M.seen[i] = last return last end
return nil
end
local function pair(i, j) M.matched[i], M.matched[j] = true, true M.count = M.count + 1 end
local function waitHidden(i, j)
local t0 = os.clock()
while os.clock() - t0 < 3 and (isUp(i) or isUp(j)) do task.wait(0.04) end
task.wait(0.08)
end
local list = {}
for i = 1, #cards do if not M.matched[i] then list[#list + 1] = i end end
if #list < 2 then return end

for x = 1, #list do
for y = x + 1, #list do
local i, j = list[x], list[y]
if M.seen[i] and M.seen[i] == M.seen[j] then
click(i) task.wait(0.15) click(j)
pair(i, j)
task.wait(0.4)
return
end
end
end
local first
for _, i in ipairs(list) do if not M.seen[i] then first = i break end end
first = first or list[1]
local s1 = flip(first)
if not s1 then waitHidden(first, first) return end
for _, j in ipairs(list) do
if j ~= first and M.seen[j] == s1 then
click(j) task.wait(0.15)
pair(first, j)
task.wait(0.4)
return
end
end
local second
for _, j in ipairs(list) do if j ~= first and not M.seen[j] then second = j break end end
if not second then return end
local s2 = flip(second)
if s2 and s2 == s1 then
pair(first, second)
task.wait(0.4)
else
waitHidden(first, second)
end
end
A.cleanup.memory = function() A.mem = nil end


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


local STEPS = {snake = {snakeStep, 0}, pong = {pongStep, 0}, stroop = {stroopStep, 0}, sim = {simonStep, 0},
slide = {slideStep, 0.15}, memory = {memoryStep, 0}, flap = {flappyStep, 0}, fish = {fishStep, 0}, whack = {whackStep, 0}, bubble = {bubbleStep, 0}}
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
local BASES = {snake = "BaseSnake", pong = "BasePong", stroop = "BaseStroop", sim = "BaseSimon", slide = "BaseSlide", memory = "BaseMemory",
flap = "BaseFlappy", whack = "BaseWhack", bubble = "BaseBubble"}
local mine = {}
Lib.Toggle(pg, "Jogar o jogo aberto", "Liga sozinho o bot do jogo que estiver aberto no celular", false, function(v)
A.autoAll = v
if not v then
for k in pairs(mine) do A.on[k] = false mine[k] = nil end
return
end
task.spawn(function()
while A.autoAll and not Reg.unloading do
for key, bn in pairs(BASES) do
local ok = pcall(function()
local b = base(bn)
local isOpen = b ~= nil and shown(b)
if isOpen and not A.on[key] then A.on[key] = true mine[key] = true start(key)
elseif not isOpen and mine[key] then A.on[key] = false mine[key] = nil end
end)
end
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
-- Os sons foram sintetizados para o Park Voice e gravados com writefile (precisa de getcustomasset); sem isso fica sem som.
-- CONFIG.LogoImage: se você colocar um "rbxassetid://NÚMERO" próprio, a imagem aparece no lugar do texto.
__PV_STAGE = "cinema"

featureApi.cine = (function()
	local SoundService = game:GetService("SoundService")
	local C = { sounds = {}, busy = false }
	local FILES = {
		entrada = { file = "ParkVoice_v1_entrada.ogg", b64 = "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" },
		saida = { file = "ParkVoice_v1_saida.ogg", b64 = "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" },
	}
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

	local overlay, group, logoScale, textPark, textVoice, bar, glow, shade
	local function build()
		if overlay then
			return
		end
		overlay = Instance.new("Frame")
		overlay.Name = "Cine"
		overlay.ZIndex = 60
		overlay.Size = UDim2.fromScale(1, 1)
		overlay.BackgroundColor3 = Color3.fromRGB(8, 24, 14)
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

		glow = Instance.new("Frame")
		glow.Name = "Brilho"
		glow.ZIndex = 61
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromOffset(300, 180)
		glow.BackgroundColor3 = THEME.Green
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
			textPark = label(group, "Park", "Park", 78, THEME.White)
			textPark.ZIndex = 62
			textPark.Position = UDim2.fromOffset(0, 8)
			textPark.Size = UDim2.new(1, 0, 0, 88)
			textPark.TextTransparency = 1
			local s1 = Instance.new("UIStroke")
			s1.Color = THEME.GreenDark
			s1.Thickness = 4
			s1.Transparency = 1
			s1.Parent = textPark
			textVoice = label(group, "Voice", "Voice", 78, THEME.White)
			textVoice.ZIndex = 62
			textVoice.Position = UDim2.fromOffset(0, 92)
			textVoice.Size = UDim2.new(1, 0, 0, 88)
			textVoice.TextTransparency = 1
			local s2 = Instance.new("UIStroke")
			s2.Color = THEME.GreenDark
			s2.Thickness = 4
			s2.Transparency = 1
			s2.Parent = textVoice
		end

		bar = Instance.new("Frame")
		bar.Name = "Barra"
		bar.ZIndex = 62
		bar.AnchorPoint = Vector2.new(0.5, 0)
		bar.Position = UDim2.new(0.5, 0, 0, 190)
		bar.Size = UDim2.fromOffset(0, 6)
		bar.BackgroundColor3 = THEME.Green
		bar.BorderSizePixel = 0
		pill(bar)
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
				bar.Size = UDim2.fromOffset(0, 6)
				glow.BackgroundTransparency = 1
				textAlpha(1, 0)
				if kind == "in" then
					play("entrada", 0.75)
					tween(overlay, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.25 })
					task.wait(0.55) -- a varredura de ar sobe
					if not alive() then
						return
					end
					tween(logoScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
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
					tween(glow, TweenInfo.new(0.45), { BackgroundTransparency = 1 })
					tween(bar, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
					tween(overlay, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
					task.wait(0.35)
				else
					play("saida", 0.75)
					tween(overlay, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.25 })
					tween(logoScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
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

	local function refreshTags()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local head = character and character:FindFirstChild("Head")
			if head then
				local tag = head:FindFirstChild(TAG_NAME)
				if usesScript(player) then
					if not tag then
						pcall(makeTag, head)
					end
				elseif tag then
					tag:Destroy()
				end
			end
		end
	end

	local function removeAllTags()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local head = character and character:FindFirstChild("Head")
			local tag = head and head:FindFirstChild(TAG_NAME)
			if tag then
				tag:Destroy()
			end
		end
	end

	local function stop()
		if not alive then
			return
		end
		alive = false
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

	-- publica uma vez e depois lê o canal
	task.spawn(function()
		task.wait(1 + math.random() * 2)
		pcall(announce)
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

-- ===================== aba Usuários (só dono e amigos) =====================
-- Mostra quem está usando o painel/Lua UI: neste servidor e, à parte, quem avisou em outros servidores.
__PV_STAGE = "usuarios"
do
	local tab = tabs["Usuários"]
	if tab then
		local page = tab.List
		local function header(order, text)
			local item = label(page, "Section_" .. text, text, 22, THEME.GreenDark)
			item.LayoutOrder = order
			item.Size = UDim2.new(1, 0, 0, 30)
			item.TextXAlignment = Enum.TextXAlignment.Left
			return item
		end
		local function note(order, text)
			local item = label(page, "Note_" .. order, text, 15, THEME.GreenDark)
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
			local name = label(card, "Name", title, 18, THEME.White)
			name.Position = UDim2.fromOffset(12, 0)
			name.Size = UDim2.new(0.62, -12, 1, 0)
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.TextTruncate = Enum.TextTruncate.AtEnd
			local extra = label(card, "Extra", subtitle, 14, THEME.White)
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
