local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.RegisterColorTheme) then return end

-- Theme "Polestar": die Oberfläche des Addons Polestar (Leveling-Guide), nachgebaut aus dessen Fensterbau (Theme/House.lua, Theme/Widgets.lua dort) mit den Werten
-- seines Farbschemas "Dusk". Ein Fenster von Polestar besteht aus:
--   die Fläche (bg), ein 1-Pixel-Rand aus vier flachen Linien in einer Weißlasur von 10 % (kaum heller als die Fläche, kein heller Rand),
--   eine Lichtkante: 1 Pixel innen am oberen Rand, Weiß mit 7 %,
--   der Akzent-Rim: 1 Pixel am oberen Rand in Gold, in der Mitte hell (90 %), zu den Enden hin auf 18 % und außen auf 0 verlaufend, und darunter sein
--   Lichtwurf (die untere Hälfte eines runden Scheins, 60 % der Breite, 110 hoch, 10 %),
--   im Kopf der Nachthimmel mit Sternen und ein bläulicher Dunst (haze, 25 %).
-- Himmel, Sterne und Schein sind eigene, erzeugte Texturen (media/polestar-*.tga, tools/make_polestar_textures.py): das Theme braucht das Addon Polestar nicht und
-- enthält keine Dateien von ihm. Beispiel für ein Farb-Theme mit Schichten (siehe lib:RegisterColorTheme und "Die zweite Ebene" in Theme.lua).

local MEDIA = "Interface\\AddOns\\SexyEditMode\\media\\"
local SKY = { 0.156, 0.196, 0.329 }          -- sky von Dusk
local STAR = { 0.859, 0.898, 1.0 }         -- Farbe der Sterne (219, 229, 255)
local SHADE = { 0, 0, 0.02 }             -- shade und shadow von Dusk
local HAZE = { 0.29, 0.376, 0.667 }          -- haze: der bläuliche Dunst im Kopf
local GOLD = { 0.900, 0.730, 0.400 }         -- DEFAULT_ACCENT
local GOLD_HI = { GOLD[1] + (1 - GOLD[1]) * 0.4, GOLD[2] + (1 - GOLD[2]) * 0.4, GOLD[3] + (1 - GOLD[3]) * 0.4 }   -- AccentHi
local OUTER = 0.22                            -- Anteil der äußeren Rim-Stücke an der Breite

local WHITE = "Interface\\Buttons\\WHITE8x8"
local function Rgba(c, a) return { c[1], c[2], c[3], a } end

local LAYERS = {
	-- weicher Schlagschatten um das Fenster (16 Pixel nach außen, 4 nach unten verschoben, 60 %) und die dunkle Kontaktlinie (1 Pixel, 42 %) außen am Rand
	{ texture = MEDIA .. "polestar-shadow.tga", nine = { corner = 22, f = 20 / 64, out = 16, drop = 4, noMid = true }, color = SHADE, alpha = 0.6, sub = -8, below = true },
	{ texture = WHITE, point = "TOP", inset = -1, y = 1, height = 1, color = SHADE, alpha = 0.42, sub = -8, below = true },
	{ texture = WHITE, point = "BOTTOM", inset = -1, y = -1, height = 1, color = SHADE, alpha = 0.42, sub = -8, below = true },
	{ texture = WHITE, point = "LEFT", x = -1, width = 1, color = SHADE, alpha = 0.42, sub = -8, below = true },
	{ texture = WHITE, point = "RIGHT", x = 1, width = 1, color = SHADE, alpha = 0.42, sub = -8, below = true },
	-- Nachthimmel und Sterne im Titelband (512 x 128 Pixel, 1:1; breitere Bänder wiederholen die Textur), darüber der Dunst
	{ target = "band", texture = MEDIA .. "polestar-sky.tga", point = "FILL", pixel = { 512, 128 }, color = SKY, alpha = 1, sub = 2 },
	{ target = "band", texture = MEDIA .. "polestar-stars.tga", point = "FILL", pixel = { 512, 128 }, color = STAR, alpha = 1, sub = 3 },
	{ target = "band", texture = MEDIA .. "polestar-glow.tga", point = "TOP", widthPct = 0.8, height = 120, texCoords = { 0, 1, 0.5, 1 }, color = HAZE, alpha = 0.25, sub = 4 },
	-- Trennlinie unter dem Kopf (1 Pixel, Farbe der Weißlasur)
	{ target = "band", texture = WHITE, point = "BOTTOM", height = 1, color = { 0.19, 0.21, 0.28 }, alpha = 1, sub = 6 },
	-- Lichtwurf des Rims
	{ texture = MEDIA .. "polestar-glow.tga", point = "TOP", widthPct = 0.6, height = 110, texCoords = { 0, 1, 0.5, 1 }, color = GOLD_HI, alpha = 0.10, sub = -4 },
	-- Lichtkante: 1 Pixel innen unter dem oberen Rand
	{ texture = WHITE, point = "TOP", inset = 1, y = -1, height = 1, color = { 1, 1, 1 }, alpha = 0.07, sub = -3 },
	-- Akzent-Rim: vier Stücke von links nach rechts, Deckkraft 0 -> 18 % -> 90 % in der Mitte -> 18 % -> 0
	{ texture = WHITE, point = "TOPLEFT", xPct = 0, widthPct = OUTER, height = 1,
		gradient = { "HORIZONTAL", Rgba(GOLD, 0), Rgba(GOLD, 0.18) }, sub = 7 },
	{ texture = WHITE, point = "TOPLEFT", xPct = OUTER, widthPct = 0.5 - OUTER, height = 1,
		gradient = { "HORIZONTAL", Rgba(GOLD, 0.18), Rgba(GOLD_HI, 0.9) }, sub = 7 },
	{ texture = WHITE, point = "TOPLEFT", xPct = 0.5, widthPct = 0.5 - OUTER, height = 1,
		gradient = { "HORIZONTAL", Rgba(GOLD_HI, 0.9), Rgba(GOLD, 0.18) }, sub = 7 },
	{ texture = WHITE, point = "TOPLEFT", xPct = 1 - OUTER, widthPct = OUTER, height = 1,
		gradient = { "HORIZONTAL", Rgba(GOLD, 0.18), Rgba(GOLD, 0) }, sub = 7 },
}

-- Vorschau-Karte: Himmel, Sterne und Dunst im Band, Trennlinie, Akzent-Rim oben (vereinfacht aus LAYERS)
local function Preview(card, win, band)
	local function Tex(sub, file)
		local t = card:CreateTexture(nil, "ARTWORK", nil, sub)
		t:SetTexture(file)
		return t
	end
	local w = win:GetWidth()
	if type(w) ~= "number" or w <= 1 then w = 158 end
	local u = math.min(1, w / 512)
	local sky = Tex(2, MEDIA .. "polestar-sky.tga")
	sky:SetAllPoints(band); sky:SetTexCoord(0, u, 0, 16 / 128); sky:SetVertexColor(SKY[1], SKY[2], SKY[3], 1)
	local stars = Tex(3, MEDIA .. "polestar-stars.tga")
	stars:SetAllPoints(band); stars:SetTexCoord(0, u, 0, 16 / 128); stars:SetVertexColor(STAR[1], STAR[2], STAR[3], 1)
	local line = Tex(4, WHITE)
	line:SetPoint("BOTTOMLEFT", band, "BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT", band, "BOTTOMRIGHT"); line:SetHeight(1)
	line:SetVertexColor(0.19, 0.21, 0.28, 1)
	local segs = {
		{ 0, OUTER, Rgba(GOLD, 0), Rgba(GOLD, 0.18) }, { OUTER, 0.5 - OUTER, Rgba(GOLD, 0.18), Rgba(GOLD_HI, 0.9) },
		{ 0.5, 0.5 - OUTER, Rgba(GOLD_HI, 0.9), Rgba(GOLD, 0.18) }, { 1 - OUTER, OUTER, Rgba(GOLD, 0.18), Rgba(GOLD, 0) },
	}
	for _, sg in ipairs(segs) do
		local t = Tex(7, WHITE)
		t:SetPoint("TOPLEFT", win, "TOPLEFT", sg[1] * w, 0)
		t:SetSize(sg[2] * w, 1)
		lib.SetGradient(t, "HORIZONTAL", sg[3], sg[4])
	end
end

local FONT = MEDIA .. "fonts\\Inter.ttf"
local EDGE = { 0.190, 0.210, 0.280 }   -- wie EDGE des Themes unten
local TEXT_ON, TEXT_OFF, TEXT_HOVER = { 0.967, 0.974, 0.991 }, { 0.606, 0.637, 0.726 }, { 0.80, 0.83, 0.90 }

-- Reiter (Button-Gruppe: Aktiv / Ausgeblendet, Reiter im Hub und in den Listen): nur Text, gewählt in Weiß mit dem Gold-Rim als Linie darunter
-- (derselbe Verlauf wie oben am Fenster), sonst gedämpft; unter jedem Reiter eine feine Grundlinie in der Farbe der Trennlinien.
-- Vertrag wie bei lib:DaylightTab: Pick(an), FitWidth(Rand, Mindestbreite), SetOff(aus), .text; Klick per SetScript("OnClick").
local function Tab(parent, text)
	local b = CreateFrame("Button", nil, parent)
	b:SetHeight(24)
	b:RegisterForClicks("LeftButtonUp")
	b.text = b:CreateFontString(nil, "OVERLAY")
	b.text:SetFont(FONT, 12, "")
	b.text:SetPoint("CENTER", 0, 1)
	b.text:SetText(text or "")
	local base = b:CreateTexture(nil, "ARTWORK", nil, 1)
	base:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", -1, 0)
	base:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, 0)
	base:SetHeight(1)
	base:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], 1)
	local left, right = b:CreateTexture(nil, "ARTWORK", nil, 2), b:CreateTexture(nil, "ARTWORK", nil, 2)
	left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0); left:SetPoint("BOTTOMRIGHT", b, "BOTTOM", 0, 0); left:SetHeight(2)
	right:SetPoint("BOTTOMLEFT", b, "BOTTOM", 0, 0); right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0); right:SetHeight(2)
	left:SetTexture(WHITE); right:SetTexture(WHITE)
	lib.SetGradient(left, "HORIZONTAL", Rgba(GOLD, 0), Rgba(GOLD_HI, 0.95))
	lib.SetGradient(right, "HORIZONTAL", Rgba(GOLD_HI, 0.95), Rgba(GOLD, 0))
	local state = { on = false, off = false }
	local function Paint()
		local c = state.off and { 0.38, 0.40, 0.48 } or (state.on and TEXT_ON) or (state.hover and TEXT_HOVER) or TEXT_OFF
		b.text:SetTextColor(c[1], c[2], c[3])
		left:SetShown(state.on and not state.off)
		right:SetShown(state.on and not state.off)
	end
	b.Pick = function(on) state.on = on and true or false; Paint() end
	b.SetOff = function(off) state.off = off and true or false; Paint() end
	b.FitWidth = function(pad, min) b:SetWidth(math.max(min or 0, math.ceil(b.text:GetStringWidth()) + (pad or 24))) end
	b:SetScript("OnEnter", function() state.hover = true; Paint() end)
	b:SetScript("OnLeave", function() state.hover = false; Paint() end)
	Paint()
	b.FitWidth(24, 60)
	return b
end

lib:RegisterColorTheme("polestar", {
	preview = Preview,
	painters = {
		Tab = Tab,
		-- Etikett (Pille): Fläche im Ton, dazu ein feiner Rand in der Tonfarbe (45 %) statt des schwarzen
		Pill = function(tex, tone)
			lib.ui.PaintTone(tex, tone)
			if tex.semOutlineEdges then
				for _, t in ipairs(tex.semOutlineEdges) do t:SetColorTexture(tone.fg[1], tone.fg[2], tone.fg[3], 0.45) end
			end
		end,
	},
	name = "Stars",
	BG = { 0.095, 0.115, 0.178 },       -- bg: die Fensterfläche
	EDGE = { 0.190, 0.210, 0.280 },     -- Badges, Linien, Knopfränder: die Weißlasur (10 %) über der Fläche
	borderColor = { 0.186, 0.204, 0.260 },   -- Rand des Fensters: dieselbe Weißlasur (10 %) über der Fläche, ein flacher Pixel
	BAND = { 0.080, 0.097, 0.151 },     -- footer: Kopfleiste (der Himmel liegt darüber)
	ROWBG = { 0.110, 0.133, 0.203 },    -- panel: Karten und Zeilen
	TITLE = { 0.967, 0.974, 0.991 },    -- text
	ACCENT = GOLD,                      -- Gold, DEFAULT_ACCENT
	ok = { 0.42, 0.85, 0.60 }, warn = { 0.98, 0.75, 0.30 }, lack = { 0.96, 0.45, 0.45 }, grey = { 0.765, 0.793, 0.868 },   -- success, warning, danger, textDim
	they = { 0.58, 0.79, 1.00 }, pillBase = { 0.115, 0.140, 0.215 },                                                   -- npc
	side = { 0.072, 0.088, 0.140 }, line = { 0.140, 0.165, 0.250 }, sel = { 0.139, 0.166, 0.249 },                      -- sidebar, panelAlt
	text = { 0.967, 0.974, 0.991 }, muted = { 0.606, 0.637, 0.726 },                                                    -- text, textMuted
	layers = LAYERS,
	-- Einstellungsfenster: Titel und Namen in der Textfarbe, Häkchen und der auffällige Knopf in Blau (der Dunst des Himmels) statt Gold
	head = { 0.967, 0.974, 0.991 },
	mark = { 0.50, 0.63, 0.98 },
	button = { 0.29, 0.376, 0.667 },
	buttonText = { 0.967, 0.974, 0.991 },
	flatBars = true,
	font = "Interface\\AddOns\\SexyEditMode\\media\\fonts\\Inter.ttf",
})
