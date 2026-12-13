local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.ui) then return end

-- Themes für alle Sexy-Addons: eine Schnittstelle (lib.Style), die die Addons aufrufen, und ein Register, in dem sich Themes anmelden.
-- Welches Theme gilt, wählt der Spieler auf der Seite "Gemeinsamer Stil" (SexyEditModeDB.style.theme); ohne Wahl gilt "sexy".
--
-- Ein Theme anmelden (aus beliebigem Addon, nach SexyEditMode geladen):
--   LibStub("SexyEditMode-1.0"):RegisterTheme("meinTheme", {
--       name = "Mein Theme",                       -- Anzeigename in der Auswahl
--       available = function() return true end,    -- optional: false = steht nicht in der Auswahl (z. B. fehlendes Addon)
--       palette = function()                       -- optional: Werte; liefert nil/leer = die Farben des Standard-Themes
--           return {
--               ui   = { BG = {r,g,b}, EDGE = {..}, BAND = {..}, ROWBG = {..}, GOLD = {..}, ACCENT = {..} },
--               tones = { ok = { bg = {..}, fg = {..} }, warn = .., grey = .., lack = .., they = .. },   -- Pillen
--               hub  = { bg, edge, band, side, line, gold, title, text, muted, sel },                 -- Einstellungsfenster
--           }
--       end,
--       style = function(st) ... end,              -- optional: ändert den Stil, den GetStyle() liefert (border, edgeFile, edgeSize, inset, backdrop,
--                                                  -- borderColor, bg, band, titleFont, textFont, barTexture, icon)
--       previewLine = true,                        -- optional: die Vorschau-Karte zeigt die Akzentlinie oben
--       painters = {                               -- optional: Zeichner; was fehlt, übernimmt die Standard-Optik des Addons
--           Window = function(frame, on) ... end,  -- Hülle/Rand/Hintergrund; gibt true zurück, wenn das Theme das Fenster zeichnet
--           Button = function(btn) ... end,        -- Knopf (btn.text, btn.bg, btn.hl, btn.rim)
--           Select = function(btn) ... end,        -- Auswahlfeld (zusätzlich btn.arrow)
--           Tab = function(parent, text) ... end,  -- gibt einen Reiter zurück (mit Pick(on), FitWidth(pad, min), SetOff(on)) oder nil
--           Menu = function(owner, spec) ... end,  -- Aufklappliste; true, wenn geöffnet
--           Close = function(old, onClick) ... end, -- Schließen-Kreuz; gibt den neuen Knopf oder nil zurück
--           Switch, SliderLook, Swatch, Input, InputLook, Hover, Accent, AccentColor, Pill
--       },
--   })
--
-- Die Addons rufen nur die Schnittstelle auf und kennen kein Theme:
--   lib.Style:Window(frame, on)  Button(btn)  Select(btn)  Tab(parent, text)  Menu(owner, spec)  Close(old, onClick)
--   lib.Style:Switch(parent)  SliderLook(slider)  Swatch(parent, get, set, hasAlpha)  Input(parent, opts)  InputLook(box)  Hover(btn)
--   lib.Style:Accent(tex, alpha)  AccentColor()  Pill(tex, tone)  Color(name) ("BG","EDGE","BAND","ROWBG","GOLD","ACCENT")  Tone(name)
--   lib.Style:Id()  -> id des gültigen Themes;  lib.Style:IsDefault()  -> true beim Standard-Theme "sexy"

local de = GetLocale() == "deDE"
local function T(d, e) return de and d or e end

lib.themes = lib.themes or {}
lib.themeOrder = lib.themeOrder or {}

local DEFAULT_THEME = "sexy"

-- gespeicherte Wahl; SexyEditModeDB wird nicht zwischengespeichert (beim Laden der Datei gibt es sie noch nicht)
local function StyleDB()
	if type(SexyEditModeDB) ~= "table" then SexyEditModeDB = {} end
	local s = SexyEditModeDB.style
	if type(s) ~= "table" then s = {}; SexyEditModeDB.style = s end
	return s
end

function lib:RegisterTheme(id, def)
	if type(id) ~= "string" or type(def) ~= "table" then return end
	if not self.themes[id] then table.insert(self.themeOrder, id) end
	def.id = id
	def.name = def.name or id
	self.themes[id] = def
	if self.OnThemeRegistered then self:OnThemeRegistered(id) end
end

local function Available(def)
	if not def then return false end
	if def.available == nil then return true end
	local ok, res = pcall(def.available)
	return ok and res and true or false
end

-- id des gültigen Themes: die Wahl des Spielers, solange es angemeldet und verfügbar ist, sonst "sexy".
-- Früher gab es nur den Haken "Daylight UI übernehmen" (style.daylight): er gilt als Wahl von "daylight", solange noch keine Wahl da ist.
function lib:GetThemeId()
	local s = StyleDB()
	if s.theme == nil and s.daylight == true then s.theme = "daylight" end   -- Wahl der alten Fassung übernehmen und merken
	s.daylight = nil
	local id = s.theme
	local def = id and self.themes[id]
	if def and Available(def) then return id end
	return DEFAULT_THEME
end

function lib:GetTheme()
	return self.themes[self:GetThemeId()] or self.themes[DEFAULT_THEME]
end

-- Auswahl für die Seite "Gemeinsamer Stil": nur verfügbare Themes
function lib:ThemeOptions()
	local list = {}
	for _, id in ipairs(self.themeOrder) do
		local def = self.themes[id]
		if Available(def) then list[#list + 1] = { value = id, label = def.name } end
	end
	return list
end

function lib:SetTheme(id)
	local s = StyleDB()
	if not self.themes[id] then id = DEFAULT_THEME end
	s.theme = id
	if self.OnThemeChanged then self:OnThemeChanged(id) end
end

-- Die Schnittstelle ---------------------------------------------------------------------------------------------------------------

local S = {}
lib.Style = S
lib.ui.Style = S   -- für die Addons, die nur die Tabellen von SexyEditModeUI kennen (SexyEditModeUI.Style:Pill(tex, tone))

-- Der Zeichner des gültigen Themes für name, sonst nil (dann gilt die Standard-Optik des Addons)
local function Painter(name)
	local def = lib:GetTheme()
	local p = def and def.painters
	local f = p and p[name]
	if type(f) == "function" then return f end
end

-- Ein Zeichner läuft geschützt: ein Fehler in einem Theme bricht nie die Auffrischung eines Addons ab. Gemeldet wird er je Zeichner und Theme
-- nur einmal (sonst füllt er bei jeder Auffrischung die Fehlerliste), das Ergebnis ist dann leer (die eigene Optik des Addons gilt).
local reported = {}
local function Safe(name, f, ...)
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	local key = lib:GetThemeId() .. ":" .. name
	if not reported[key] then
		reported[key] = true
		if geterrorhandler then geterrorhandler()("SexyEditMode Theme " .. key .. ": " .. tostring(a)) end
	end
end

local function Call(name, ...)
	local f = Painter(name)
	if f then return Safe(name, f, ...) end
end

-- Schon gebaute Elemente (schwache Tabellen): jeder Aufruf der Schnittstelle merkt sich sein Element, damit ein Themewechsel sie
-- zurück- oder neu bauen kann. Ein Zeichner, der etwas an einem Element ändert, legt in elem.semUndress eine Funktion ab, die es wieder
-- zurückbaut (Knopf, Auswahlfeld, Hover, Kreuz); zeichnet ein Theme es später wieder, soll der Zeichner Vorhandenes wiederverwenden.
local reg = {
	Window = setmetatable({}, { __mode = "k" }),
	Button = setmetatable({}, { __mode = "k" }),
	Select = setmetatable({}, { __mode = "k" }),
	Hover = setmetatable({}, { __mode = "k" }),
	Close = setmetatable({}, { __mode = "k" }),
	Surface = setmetatable({}, { __mode = "k" }),
	Badge = setmetatable({}, { __mode = "k" }),
}
local restyleCallbacks = {}

-- Teile, die sich nicht zurückbauen lassen (Reiter-Gruppen, ersetzte Felder): sie melden eine Funktion an, die sich beim Themewechsel
-- neu aufbaut
function S:OnRestyle(fn)
	if type(fn) == "function" then restyleCallbacks[#restyleCallbacks + 1] = fn end
end

-- Hat das gültige Theme einen Zeichner für name?
function S:Has(name) return Painter(name) ~= nil end

function S:Id() return lib:GetThemeId() end
function S:IsDefault() return lib:GetThemeId() == DEFAULT_THEME end

function S:Window(frame, on)
	if frame then reg.Window[frame] = on and true or false end
	-- Hat ein anderes Theme das Fenster verändert (Glass: Fläche, Bandränder), erst dessen Rückbau (frame.semWindowUndo); nur beim Wechsel
	local id = lib:GetThemeId()
	if frame and frame.semWindowTheme and frame.semWindowTheme ~= id then
		-- anderes Theme: dessen Schichten, Linie und Verlauf weg (das neue Theme zeichnet seine selbst)
		if lib.RemoveAllLayers then lib.RemoveAllLayers(frame) end
		if frame.semThemeLine then frame.semThemeLine:Hide() end
		if frame.semThemeGrad then frame.semThemeGrad:Hide() end
	end
	if frame and frame.semWindowUndo and frame.semWindowTheme ~= id then
		local undo = frame.semWindowUndo
		frame.semWindowUndo = nil
		pcall(undo)
	end
	if frame then frame.semWindowTheme = id end
	local f = Painter("Window")
	if f then return Safe("Window", f, frame, on) or false end
	-- kein Zeichner (Standard-Theme): eine früher gezeichnete Hülle wieder wegnehmen, die eigene Optik des Fensters gilt
	if frame and frame.semSkinned and lib.SkinFrame then lib:SkinFrame(frame, false) end
	if frame and frame.semThemeLine then frame.semThemeLine:Hide() end   -- Linie eines Themes (z. B. Polestar), die es hier nicht mehr gibt
	if frame and frame.semThemeGrad then frame.semThemeGrad:Hide() end   -- und sein Farbverlauf
	return false
end
function S:Button(btn)
	if btn then reg.Button[btn] = true end
	return Call("Button", btn)
end
function S:Select(btn)
	if btn then reg.Select[btn] = true end
	return Call("Select", btn)
end
function S:Tab(parent, text) return Call("Tab", parent, text) end
function S:Menu(owner, spec) return Call("Menu", owner, spec) or false end
function S:Close(old, onClick)
	if old then reg.Close[old] = onClick or true end
	return Call("Close", old, onClick)
end
function S:Switch(parent) return Call("Switch", parent) end
function S:SliderLook(slider) return Call("SliderLook", slider) end
function S:Swatch(parent, get, set, hasAlpha) return Call("Swatch", parent, get, set, hasAlpha) end
function S:Input(parent, opts) return Call("Input", parent, opts) end
function S:InputLook(box) return Call("InputLook", box) or false end
function S:Hover(btn)
	if btn then reg.Hover[btn] = true end
	return Call("Hover", btn)
end
function S:Accent(tex, alpha) return Call("Accent", tex, alpha) or false end
function S:AccentColor() return Call("AccentColor") end

-- Leichter schwarzer Rahmen (1 Pixel, außen) um die Fläche einer Pille; er folgt Sichtbarkeit und Deckkraft der Fläche
local function PillOutline(tex)
	if tex.semOutline or not (tex.GetParent and tex.GetDrawLayer) then return end
	local parent = tex:GetParent()
	if not (parent and parent.CreateTexture) then return end
	local layer, sub = tex:GetDrawLayer()
	local edges = {}
	for i = 1, 4 do
		local t = parent:CreateTexture(nil, layer, nil, sub)
		t:SetColorTexture(0, 0, 0, 0.55)
		edges[i] = t
	end
	edges[1]:SetPoint("BOTTOMLEFT", tex, "TOPLEFT", -1, 0); edges[1]:SetPoint("BOTTOMRIGHT", tex, "TOPRIGHT", 1, 0); edges[1]:SetHeight(1)
	edges[2]:SetPoint("TOPLEFT", tex, "BOTTOMLEFT", -1, 0); edges[2]:SetPoint("TOPRIGHT", tex, "BOTTOMRIGHT", 1, 0); edges[2]:SetHeight(1)
	edges[3]:SetPoint("TOPRIGHT", tex, "TOPLEFT", 0, 0); edges[3]:SetPoint("BOTTOMRIGHT", tex, "BOTTOMLEFT", 0, 0); edges[3]:SetWidth(1)
	edges[4]:SetPoint("TOPLEFT", tex, "TOPRIGHT", 0, 0); edges[4]:SetPoint("BOTTOMLEFT", tex, "BOTTOMRIGHT", 0, 0); edges[4]:SetWidth(1)
	local function Sync()
		local shown, alpha = tex:IsShown(), tex:GetAlpha()
		for _, t in ipairs(edges) do
			t:SetShown(shown)
			t:SetAlpha(alpha)
		end
	end
	for _, name in ipairs({ "Show", "Hide", "SetShown", "SetAlpha" }) do
		if tex[name] then pcall(hooksecurefunc, tex, name, Sync) end
	end
	tex.semOutline = true
	tex.semOutlineEdges = edges   -- ein Theme darf den Rand färben (Zeichner "Pill"); S:Pill setzt ihn vorher wieder auf Schwarz
	Sync()
end

-- Mehr Buchstabenabstand für Titel im Kopf (die Schriften kennen keinen): zwischen die Zeichen kommt ein Haarleerzeichen (U+200A). Der Text eines
-- Titels wird dazu bei jedem SetText umgeschrieben; Texte mit Farbcodes oder Texturen bleiben unverändert. Kennt die Schrift das Zeichen nicht,
-- gibt es Kästchen (so bei Morpheus und Marcellus); darum aus, bis lib.titleSpacing = true gesetzt wird.
local HAIR = "\226\128\138"
local function Spaced(text)
	if type(text) ~= "string" or text == "" or text:find("|", 1, true) then return text end
	local out, n = {}, 0
	for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		n = n + 1
		out[n] = ch
	end
	return table.concat(out, HAIR)
end
function S:SpaceTitle(fs)
	if not (fs and fs.SetText) or fs.semSpaced or lib.titleSpacing ~= true then return fs end   -- nur auf Wunsch: die Schriften Morpheus und Marcellus kennen U+200A nicht (Kästchen)
	fs.semSpaced = true
	local raw = fs.SetText
	local cur = fs:GetText()
	fs.SetText = function(self, text, ...) return raw(self, Spaced(text), ...) end
	if cur and cur ~= "" then raw(fs, Spaced(cur)) end
	return fs
end

-- Badge im Titelband (Gebiet, Uhrzeit, Zähler): ein Look für alle Addons, der des Etiketts "N Unterschiede" in SexyQuestHelper: eine Pille im
-- Ton "warn" (Fläche mit einem Hauch Bernstein, Schrift in der Tonfarbe) mit dünnem schwarzem Rand; bei einem Themewechsel malt lib:Restyle sie neu.
-- toneName ("ok", "warn", "grey" ...) färbt das Badge nach seinem Zustand (z. B. "N bereit" grün); ohne Angabe gilt "warn".
function S:Badge(bg, fs, toneName)
	if not (bg and fs) then return end
	reg.Badge[bg] = fs
	if toneName then bg.semBadgeTone = toneName end   -- beim Themewechsel (lib:Restyle) bleibt der Ton erhalten
	local tones = lib.ui.TONES
	local tone = tones and (tones[bg.semBadgeTone or "warn"] or tones.warn)
	if not tone then return end
	S:Pill(bg, tone)
	fs:SetTextColor(tone.fg[1], tone.fg[2], tone.fg[3])
end

-- Den leichten schwarzen Rahmen auch um andere Badges legen (Gebiet, Uhrzeit, Zähler im Titelband)
function S:Outline(tex) if tex then pcall(PillOutline, tex) end end

-- Pille (Etikett) malen: das Theme kann sie ersetzen, sonst die gefüllte Fläche des Tons (die Töne selbst kommen aus der Palette)
function S:Pill(tex, tone)
	if tex then pcall(PillOutline, tex) end
	if tex and tex.semOutlineEdges then
		for _, t in ipairs(tex.semOutlineEdges) do t:SetColorTexture(0, 0, 0, 0.55) end   -- schwarzer Standardrand; der Zeichner des Themes färbt ihn ggf. neu
	end
	S:Surface(tex, "pill")   -- das Theme kann die Fläche der Pille formen (z. B. abgerundet)
	local f = Painter("Pill")
	if f then return Safe("Pill", f, tex, tone) end
	return lib.ui.PaintTone(tex, tone)
end

-- Eine Fläche (Textur) des Fensters: Zeile, Pille, Band. Das Theme kann ihre Form ändern (Glass: abgerundet); eine solche Änderung legt
-- in tex.semUndress den Rückbau ab. kind: "row", "pill" oder "band". Die Farbe setzt das Addon weiter selbst mit tex:SetColorTexture.
function S:Surface(tex, kind)
	if tex then reg.Surface[tex] = kind or "row" end
	return Call("Surface", tex, kind or "row")
end

-- Farben und Töne des gültigen Themes (die gemeinsamen Tabellen, die beim Themewechsel an Ort und Stelle überschrieben werden)
function S:Color(name) return lib.ui[name] end
function S:Tone(name) return lib.ui.TONES and lib.ui.TONES[name] end

-- Die zweite Ebene: Texturen-Schichten eines Fensters, rein deklarativ. Ein Theme liefert eine Liste von Schichten (layers = { ... } oder eine
-- Funktion, die sie liefert, z. B. nur wenn ein anderes Addon mit den Dateien geladen ist); die Schnittstelle zeichnet sie hinter den Inhalt des
-- Fensters. Eine Schicht:
--   texture   Pfad der Textur
--   target    "frame" (Standard) oder "band" (das Titelband des Fensters, frame.band)
--   point     "FILL" (Standard, füllt das Ziel; inset = Abstand), "TOP", "BOTTOM", "LEFT", "RIGHT" (Streifen mit height bzw. width) oder
--             "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" (Ecke mit width und height); x, y verschieben
--   width, height, inset, x, y
--   tile      Kantenlänge in Pixel, mit der sich die Textur waagerecht wiederholt (vtile: senkrecht)
--   pixel     { Breite, Höhe } der Textur: sie wird 1:1 gezeichnet, ein Fenster zeigt den passenden Ausschnitt oben links (nichts wird gedehnt)
--   texCoords { links, rechts, oben, unten }, flipX / flipY drehen sie um
--   color     { r, g, b }, alpha 0..1, blend "ADD" (leuchtend); gradient = { "HORIZONTAL"|"VERTICAL", Farbe links/unten, Farbe rechts/oben } (je { r, g, b, a })
--   widthPct, xPct  Breite und Abstand als Bruchteil der Breite des Ziels (Streifen und Ecken, z. B. eine Lichtlinie, die zur Mitte hin heller wird)
--   below     true: hinter dem ganzen Fenster samt Hintergrund (Schatten), nicht nur hinter dem Inhalt
--   layer, sub  Zeichenebene ("BACKGROUND") und Unterebene (-5; die Zeilen des Fensters liegen darüber)
--   nine      { corner = Pixel, f = Anteil der Ecke an der Textur, out = Pixel über das Ziel hinaus, drop = Pixel nach unten, noMid = true (ohne Mitte) }:
--             Neun-Teile-Fläche statt einer gedehnten Textur (mit out, drop und noMid ein weicher Schatten um das Fenster)
--   pulse     { low = 0..1, period = Sekunden }: atmet zwischen voller und der niedrigen Deckkraft
-- lib.ApplyLayers(frame, key, list) baut sie einmal und zeigt sie; lib.RemoveLayers(frame, key) und lib.RemoveAllLayers(frame) verstecken sie.

local FILL_POINTS = {
	TOP = { { "TOPLEFT", "TOPLEFT" }, { "TOPRIGHT", "TOPRIGHT" } },
	BOTTOM = { { "BOTTOMLEFT", "BOTTOMLEFT" }, { "BOTTOMRIGHT", "BOTTOMRIGHT" } },
	LEFT = { { "TOPLEFT", "TOPLEFT" }, { "BOTTOMLEFT", "BOTTOMLEFT" } },
	RIGHT = { { "TOPRIGHT", "TOPRIGHT" }, { "BOTTOMRIGHT", "BOTTOMRIGHT" } },
}

-- Neun Teile: vier feste Ecken, vier gedehnte Kanten, gedehnte Mitte. anchor ist ein Fenster oder eine Textur (die Teile hängen an deren
-- Ecken), corner die Eckgröße auf dem Bildschirm, f der Anteil der Ecke an der Textur.
function lib.NineSlice(parent, anchor, file, corner, f, layer, sub, out, drop, noMid)
	out, drop = out or 0, drop or 0   -- out: wie weit die Ecken über das Ziel hinausragen, drop: um wie viel sie nach unten verschoben sind (Schatten)
	local pieces = {}
	local function tex(l, r, t, b)
		local x = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -8)
		x:SetTexture(file)
		x:SetTexCoord(l, r, t, b)
		pieces[#pieces + 1] = x
		return x
	end
	local tl = tex(0, f, 0, f);         tl:SetSize(corner, corner); tl:SetPoint("TOPLEFT", anchor, "TOPLEFT", -out, out - drop)
	local tr = tex(1 - f, 1, 0, f);     tr:SetSize(corner, corner); tr:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", out, out - drop)
	local bl = tex(0, f, 1 - f, 1);     bl:SetSize(corner, corner); bl:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", -out, -out - drop)
	local br = tex(1 - f, 1, 1 - f, 1); br:SetSize(corner, corner); br:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", out, -out - drop)
	local top = tex(f, 1 - f, 0, f);     top:SetPoint("TOPLEFT", tl, "TOPRIGHT");     top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
	local bot = tex(f, 1 - f, 1 - f, 1); bot:SetPoint("TOPLEFT", bl, "TOPRIGHT");     bot:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
	local lef = tex(0, f, f, 1 - f);     lef:SetPoint("TOPLEFT", tl, "BOTTOMLEFT");   lef:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
	local rig = tex(1 - f, 1, f, 1 - f); rig:SetPoint("TOPLEFT", tr, "BOTTOMLEFT");   rig:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
	if not noMid then
		local mid = tex(f, 1 - f, f, 1 - f); mid:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT");  mid:SetPoint("BOTTOMRIGHT", br, "TOPLEFT")
	end
	return pieces
end

-- Atmen: Deckkraft pendelt zwischen 1 und low (Alpha-Animation, die Spielmethoden heißen je nach Client anders)
local function Pulse(region, pulse)
	local group = region:CreateAnimationGroup()
	local alpha = group:CreateAnimation("Alpha")
	if alpha.SetFromAlpha then
		alpha:SetFromAlpha(1)
		alpha:SetToAlpha(pulse.low or 0.4)
	else
		alpha:SetChange(-(1 - (pulse.low or 0.4)))
	end
	alpha:SetDuration((pulse.period or 4) / 2)
	alpha:SetSmoothing("IN_OUT")
	group:SetLooping("BOUNCE")
	return group
end

-- Ein Rahmen unter dem Fenster (eine Ebene tiefer, an dessen Rändern): Schichten mit below = true (Schatten) liegen hinter dem ganzen Fenster samt
-- dessen Hintergrund, nicht nur hinter seinem Inhalt
local function BelowFrame(frame)
	local b = frame.semBelow
	if not b then
		b = CreateFrame("Frame", nil, frame)
		b:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
		b:SetAllPoints(frame)
		frame.semBelow = b
	end
	return b
end

-- Eine Schicht bauen; liefert { show = function(on), fit = function() }
local function BuildLayer(frame, spec)
	local anchor = frame
	local holder = spec.below and BelowFrame(frame) or frame
	if spec.target == "band" then
		anchor = frame.band
		if not anchor then return nil end
	end
	local layer, sub = spec.layer or "BACKGROUND", spec.sub or -5
	local c, a = spec.color or { 1, 1, 1 }, spec.alpha or 1
	local item = { regions = {} }

	if spec.nine then
		item.regions = lib.NineSlice(holder, anchor, spec.texture, spec.nine.corner or 16, spec.nine.f or 0.25, layer, sub, spec.nine.out, spec.nine.drop, spec.nine.noMid)
		for _, x in ipairs(item.regions) do
			x:SetVertexColor(c[1], c[2], c[3], a)
			if spec.blend then x:SetBlendMode(spec.blend) end
		end
	else
		local t = holder:CreateTexture(nil, layer, nil, sub)
		-- nur mit Wiederholung die Wrap-Werte übergeben (ein nil als zweites Argument mit einem Text als drittem lehnt der Client ab)
		if spec.tile or spec.vtile or spec.pixel then
			t:SetTexture(spec.texture, (spec.tile or spec.pixel) and "REPEAT" or "CLAMP", spec.vtile and "REPEAT" or "CLAMP")
		else
			t:SetTexture(spec.texture)
		end
		t:SetVertexColor(c[1], c[2], c[3], a)
		if spec.blend then t:SetBlendMode(spec.blend) end
		local point, inset, x, y = spec.point or "FILL", spec.inset or 0, spec.x or 0, spec.y or 0
		if point == "FILL" then
			t:SetPoint("TOPLEFT", anchor, "TOPLEFT", inset + x, -inset + y)
			t:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", -inset + x, inset + y)
		elseif FILL_POINTS[point] and not (spec.widthPct or spec.xPct) then
			for _, p in ipairs(FILL_POINTS[point]) do
				t:SetPoint(p[1], anchor, p[2], (p[1]:find("LEFT") and inset or -inset) + x, y)
			end
			if spec.height then t:SetHeight(spec.height) end
			if spec.width then t:SetWidth(spec.width) end
		else
			-- Ecke oder Streifen von Bruchteilen der Breite (widthPct, xPct): bei jeder Größenänderung neu gelegt
			local function Place()
				local w = anchor:GetWidth()
				if type(w) ~= "number" then w = 0 end
				t:ClearAllPoints()
				t:SetPoint(point, anchor, point, (spec.xPct or 0) * w + x, y)
				t:SetSize((spec.widthPct and w * spec.widthPct) or spec.width or 32, spec.height or 32)
			end
			Place()
			if spec.widthPct or spec.xPct then item.place = Place end
		end
		if spec.gradient then   -- Farbverlauf statt einer einfarbigen Textur: { "HORIZONTAL" | "VERTICAL", Farbe links/unten, Farbe rechts/oben }
			t:SetVertexColor(1, 1, 1, 1)
			lib.SetGradient(t, spec.gradient[1], spec.gradient[2], spec.gradient[3])
		end
		local tc = spec.texCoords
		local flipX, flipY = spec.flipX, spec.flipY
		local function Coords()
			local l, r, tp, bt = 0, 1, 0, 1
			if tc then l, r, tp, bt = tc[1], tc[2], tc[3], tc[4] end
			local w, h = t:GetWidth(), t:GetHeight()
			if type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
				if spec.pixel then
					r = math.min(1, w / spec.pixel[1])
					bt = math.min(1, h / spec.pixel[2])
				else
					if spec.tile then r = w / spec.tile end
					if spec.vtile then bt = h / spec.vtile end
				end
			end
			if flipX then l, r = r, l end
			if flipY then tp, bt = bt, tp end
			t:SetTexCoord(l, r, tp, bt)
		end
		Coords()
		if spec.tile or spec.vtile or spec.pixel then item.fit = Coords end
		if item.place then
			local coords = item.fit
			item.fit = function() item.place(); if coords then coords() end end
		end
		item.regions[1] = t
	end

	if spec.pulse and item.regions[1] then
		item.pulse = Pulse(item.regions[1], spec.pulse)
		if #item.regions > 1 then item.pulse = nil end   -- eine Neun-Teile-Fläche atmet nicht
	end

	function item.show(on)
		for _, r in ipairs(item.regions) do r:SetShown(on and true or false) end
		if item.pulse then
			if on then item.pulse:Play() else item.pulse:Stop() end
		end
	end
	return item
end

function lib.ApplyLayers(frame, key, list)
	local sets = frame.semLayerSets
	if not sets then sets = {}; frame.semLayerSets = sets end
	local set = sets[key]
	-- jede Schicht für sich geschützt: eine fehlerhafte Angabe lässt die übrigen stehen (und ein Fehler lässt kein halb gebautes Fenster zurück)
	local function Build(specs)
		local pending
		for _, spec in ipairs(specs) do
			local ok, item = pcall(BuildLayer, frame, spec)
			if ok and item then
				set.items[#set.items + 1] = item
				if set.on then
					if item.fit then item.fit() end
					item.show(true)
				end
			elseif ok then
				-- Ziel (z. B. das Titelband) gibt es noch nicht: beim nächsten Malen erneut versuchen
				pending = pending or {}
				pending[#pending + 1] = spec
			elseif geterrorhandler then
				geterrorhandler()("SexyEditMode Schicht " .. tostring(spec.texture) .. ": " .. tostring(item))
			end
		end
		set.pending = pending
	end
	if not set then
		set = { items = {} }
		sets[key] = set
		Build(list)
		-- Kacheln und Ausschnitte folgen der Größe des Fensters
		frame:HookScript("OnSizeChanged", function()
			if not set.on then return end
			for _, item in ipairs(set.items) do if item.fit then item.fit() end end
		end)
	elseif set.pending then
		Build(set.pending)
	end
	if not set.on then
		set.on = true
		for _, item in ipairs(set.items) do
			if item.fit then item.fit() end
			item.show(true)
		end
	end
	return set
end

function lib.RemoveLayers(frame, key)
	local set = frame.semLayerSets and frame.semLayerSets[key]
	if set and set.on then
		set.on = false
		for _, item in ipairs(set.items) do item.show(false) end
	end
end

function lib.RemoveAllLayers(frame)
	for key in pairs(frame.semLayerSets or {}) do lib.RemoveLayers(frame, key) end
end

-- Senkrechter Farbverlauf einer Textur (oben -> unten, je { r, g, b, a }); die Aufrufe heißen je nach Client anders
-- Farbverlauf einer Textur: c1 links bzw. unten, c2 rechts bzw. oben (je { r, g, b, a }); ohne Verlauf-Aufruf des Clients gilt c2
function lib.SetGradient(tex, orientation, c1, c2)
	if tex.SetGradient and CreateColor then
		if pcall(tex.SetGradient, tex, orientation, CreateColor(c1[1], c1[2], c1[3], c1[4] or 1), CreateColor(c2[1], c2[2], c2[3], c2[4] or 1)) then return end
	end
	if tex.SetGradientAlpha then
		if pcall(tex.SetGradientAlpha, tex, orientation, c1[1], c1[2], c1[3], c1[4] or 1, c2[1], c2[2], c2[3], c2[4] or 1) then return end
	end
	tex:SetVertexColor(c2[1], c2[2], c2[3], c2[4] or 1)
end

function lib.SetVerticalGradient(tex, top, bottom)
	lib.SetGradient(tex, "VERTICAL", bottom, top)
end

-- Ein Farb-Theme in wenigen Zeilen: lib:RegisterColorTheme(id, { name, BG, EDGE, BAND, ROWBG, TITLE, ACCENT, ... }). Alle Farben { r, g, b }.
--   Pflicht: name, BG (Fensterfläche), EDGE (Rand/Haarlinie), BAND (Titelband), ROWBG (Zeilen), TITLE (Titel und Beschriftungen), ACCENT
--   Optional: ok, warn, lack, grey, they (Schriftfarben der Pillen; Fläche wird neutral dunkel getönt), pillBase (Grundton der Pillenfläche),
--     side, line, sel, text, muted (Einstellungsfenster); border = false (der Rand des Addons bleibt), rounded = true (weicher, abgerundeter
--     Rand wie ein Tooltip statt der Haarlinie), borderColor = Farbe des Fensterrands (sonst EDGE), edgeAlpha = 0..1 (Deckkraft des Rands),
--     gradient = { top = { r, g, b, a }, bottom = { r, g, b, a } } (Farbverlauf über der Fensterfläche), flatBars = true (flache Balken),
--     font = Pfad oder Funktion, die einen Pfad oder nil liefert (Schrift für Titel und Inhalt), opacity = 0..1 (Deckkraft der Fenster), accentLine = true (dünne Akzentlinie oben am Fenster),
--     flatButtons = false (die Knöpfe behalten ihren Rand statt flacher Fläche mit 1 Pixel Rand), coverBackground = true (eine Schicht ersetzt die Fensterfläche), layers = { ... } oder Funktion (Texturen-Schichten hinter dem Fenster, siehe "Die zweite Ebene" oben; nil = keine),
--     painters = { Window = ..., Button = ... } (eigene Zeichner, siehe oben)
local FLAT_TEX = "Interface\\Buttons\\WHITE8x8"

-- Flache Knöpfe und Auswahlfelder für ein Farb-Theme: Fläche in der Steuerfarbe, 1 Pixel Rand in EDGE statt des abgerundeten Tooltip-Rands, die
-- Hervorhebung des Addons bleibt. Rückbau über btn.semUndress; die Teile werden wiederverwendet.
local function FlatButtonPainter(o)
	local fill = o.sel or o.ROWBG
	return function(btn)
		if not btn or btn.semFlat then return btn and btn.semFlat end
		local hidden = {}
		for _, k in ipairs({ "rim", "edge", "boxEdge" }) do
			local r = btn[k]
			if r and r.Hide then
				if r:IsShown() then hidden[#hidden + 1] = r end
				r:Hide()
			end
		end
		for _, t in ipairs(btn.boxEdges or {}) do
			if t:IsShown() then hidden[#hidden + 1] = t end
			t:Hide()
		end
		local edges = btn.semFlatEdges
		if not edges then
			edges = {}
			for i = 1, 4 do
				local t = btn:CreateTexture(nil, "BORDER", nil, 6)
				t:SetTexture(FLAT_TEX)
				edges[i] = t
			end
			edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(1)
			edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(1)
			edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(1)
			edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(1)
			btn.semFlatEdges = edges
		end
		local e = lib.ui.EDGE
		for _, t in ipairs(edges) do t:SetVertexColor(e[1], e[2], e[3], 1); t:Show() end
		if btn.bg and btn.bg.SetColorTexture then btn.bg:SetColorTexture(fill[1], fill[2], fill[3], 1); btn.bg:Show() end
		btn.semFlat = true
		btn.semUndress = function()
			btn.semFlat = nil
			for _, t in ipairs(edges) do t:Hide() end
			for _, r in ipairs(hidden) do r:Show() end
			local b = lib.ui.BAND
			if btn.bg and btn.bg.SetColorTexture then btn.bg:SetColorTexture(b[1], b[2], b[3], 1) end
			btn.semUndress = nil
		end
		return true
	end
end

local function FlatClosePainter(o)
	local fill = o.sel or o.ROWBG
	return function(old, onClick)
		if not old then return nil end
		local parent = old:GetParent()
		local c = old.semClose2
		if not c then
			c = CreateFrame("Button", nil, parent)
			c:SetSize(20, 20)
			c:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -6)
			c:SetFrameLevel(old:GetFrameLevel() + 2)
			c.bg = c:CreateTexture(nil, "BACKGROUND")
			c.bg:SetAllPoints()
			c.bg:SetTexture(FLAT_TEX)
			c.edges = {}
			for i = 1, 4 do
				local t = c:CreateTexture(nil, "BORDER")
				t:SetTexture(FLAT_TEX)
				c.edges[i] = t
			end
			c.edges[1]:SetPoint("TOPLEFT"); c.edges[1]:SetPoint("TOPRIGHT"); c.edges[1]:SetHeight(1)
			c.edges[2]:SetPoint("BOTTOMLEFT"); c.edges[2]:SetPoint("BOTTOMRIGHT"); c.edges[2]:SetHeight(1)
			c.edges[3]:SetPoint("TOPLEFT"); c.edges[3]:SetPoint("BOTTOMLEFT"); c.edges[3]:SetWidth(1)
			c.edges[4]:SetPoint("TOPRIGHT"); c.edges[4]:SetPoint("BOTTOMRIGHT"); c.edges[4]:SetWidth(1)
			c.bars = {}
			for i, rot in ipairs({ math.pi / 4, -math.pi / 4 }) do
				local t = c:CreateTexture(nil, "ARTWORK")
				t:SetTexture(FLAT_TEX)
				t:SetSize(12, 2)
				t:SetPoint("CENTER")
				t:SetRotation(rot)
				c.bars[i] = t
			end
			function c:Paint(hot)
				local e, t, a = lib.ui.EDGE, o.text or o.TITLE, o.ACCENT
				self.bg:SetVertexColor(fill[1], fill[2], fill[3], 1)
				for _, x in ipairs(self.edges) do
					if hot then x:SetVertexColor(a[1], a[2], a[3], 1) else x:SetVertexColor(e[1], e[2], e[3], 1) end
				end
				for _, x in ipairs(self.bars) do
					if hot then x:SetVertexColor(a[1], a[2], a[3], 1) else x:SetVertexColor(t[1], t[2], t[3], 1) end
				end
			end
			c:SetScript("OnEnter", function(self) self:Paint(true) end)
			c:SetScript("OnLeave", function(self) self:Paint(false) end)
			old.semClose2 = c
		end
		c:SetScript("OnClick", function() if onClick then onClick() else old:Click() end end)
		c:Paint(false)
		c:Show()
		old:SetAlpha(0)
		old:EnableMouse(false)
		old.semUndress = function()
			c:Hide()
			old:SetAlpha(1)
			old:EnableMouse(true)
			old.semUndress = nil
		end
		return c
	end
end

function lib:RegisterColorTheme(id, o)
	local function rgb(c) return { c[1], c[2], c[3] } end
	local base = o.pillBase or { 0.115, 0.115, 0.125 }
	local function tone(fg)
		return { fg = rgb(fg), bg = { base[1] + fg[1] * 0.10, base[2] + fg[2] * 0.10, base[3] + fg[3] * 0.10 } }
	end
	local pal = {
		ui = { BG = o.BG, EDGE = o.EDGE, BAND = o.BAND, ROWBG = o.ROWBG, GOLD = o.TITLE, ACCENT = o.ACCENT },
		tones = {
			ok = tone(o.ok or { 0.55, 0.82, 0.62 }), warn = tone(o.warn or { 0.92, 0.75, 0.35 }), lack = tone(o.lack or { 0.90, 0.45, 0.42 }),
			grey = tone(o.grey or { 0.64, 0.64, 0.68 }), they = tone(o.they or o.TITLE),
		},
		hub = {
			bg = o.BG, edge = o.EDGE, band = o.BAND, side = o.side or o.BAND, line = o.line or o.EDGE, sel = o.sel or o.ROWBG,
			text = o.text or o.TITLE, muted = o.muted or o.grey or { 0.60, 0.60, 0.64 }, title = { 1, 1, 1 }, gold = o.ACCENT,
				head = o.head, mark = o.mark, button = o.button, buttonText = o.buttonText,
		},
	}
	local def = {
		name = o.name or id,
		previewLine = o.accentLine and true or nil,
		previewBorder = o.borderColor,       -- für die Vorschau-Karte auf der Seite "Gemeinsamer Stil"
		previewGradient = o.gradient,
		preview = o.preview,                 -- optional: function(card, window, band) zeichnet Himmel, Rim usw. in die Vorschau-Karte
		palette = function() return pal end,
		style = function(st)
			if o.border ~= false then
				if o.rounded then
					st.border, st.edgeFile, st.edgeSize, st.inset, st.bgFile = "tooltip", "Interface\\Tooltips\\UI-Tooltip-Border", 12, 3, FLAT_TEX
					st.backdrop = { bgFile = FLAT_TEX, edgeFile = st.edgeFile, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
				else
					st.border, st.edgeFile, st.edgeSize, st.inset, st.bgFile = "line", FLAT_TEX, 1, 1, FLAT_TEX
					st.backdrop = { bgFile = FLAT_TEX, edgeFile = FLAT_TEX, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
				end
				local bc = o.borderColor or o.EDGE   -- Rand des Fensters; EDGE bleibt für Badges, Linien und Knopfränder
				st.borderColor = { bc[1], bc[2], bc[3], o.edgeAlpha or 1 }
				st.icon = { size = 1, r = o.EDGE[1], g = o.EDGE[2], b = o.EDGE[3], a = 1 }
			end
			st.bg = rgb(o.BG)
			st.band = rgb(o.BAND)
			if o.flatBars then st.barTexture = FLAT_TEX end
			if o.opacity then st.opacity = o.opacity end
			local loc = GetLocale()
			-- o.font darf eine Funktion sein (Schrift nur, wenn sie da ist); nicht "a and f() or b": liefert f() nil, käme die Funktion selbst heraus
			local font
			if type(o.font) == "function" then font = o.font() else font = o.font end
			if type(font) ~= "string" then font = nil end
			if font and loc ~= "ruRU" and loc ~= "koKR" and loc ~= "zhCN" and loc ~= "zhTW" then st.titleFont, st.textFont = font, font end
		end,
	}
	if o.accentLine or o.gradient or o.layers then
		-- Zierde des Fensters: eine dünne Linie in der Akzentfarbe oben und/oder ein Farbverlauf über der Fläche; das Fenster selbst
		-- zeichnet das Addon (gibt false zurück)
		def.painters = { Window = function(frame, on)
			local line, grad = frame.semThemeLine, frame.semThemeGrad
			if not on then
				if line then line:Hide() end
				if grad then grad:Hide() end
				lib.RemoveAllLayers(frame)
				return false
			end
			if o.layers then
				-- Schichten (zweite Ebene): die Liste darf eine Funktion sein (z. B. nur mit geladenem Addon, dessen Dateien sie nutzt)
				local list
				if type(o.layers) == "function" then list = o.layers() else list = o.layers end   -- (nicht "a and f() or b": liefert f() nil, käme die Funktion selbst heraus)
				local set = list and lib.ApplyLayers(frame, id, list)
				if not list then lib.RemoveLayers(frame, id) end
				-- coverBackground: eine Schicht ersetzt die Fensterfläche, der Hintergrund des Addons wird durchsichtig (sein Rand bleibt) - nur wenn die
				-- Schichten wirklich da sind, sonst bliebe das Fenster leer
				if set and #set.items > 0 and o.coverBackground and frame.SetBackdropColor then frame:SetBackdropColor(0, 0, 0, 0) end
			end
			if o.accentLine then
				if not line then
					line = frame:CreateTexture(nil, "OVERLAY", nil, 6)
					line:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
					line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
					line:SetHeight(2)
					line:SetColorTexture(o.ACCENT[1], o.ACCENT[2], o.ACCENT[3], 1)
					frame.semThemeLine = line
				end
				if not line:IsShown() then line:Show() end   -- der Painter läuft bei jeder Auffrischung des Fensters: nichts unnötig neu setzen
			end
			if o.gradient then
				if not grad then
					grad = frame:CreateTexture(nil, "BACKGROUND", nil, -5)
					grad:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
					grad:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
					grad:SetTexture(FLAT_TEX)
					lib.SetVerticalGradient(grad, o.gradient.top, o.gradient.bottom)
					frame.semThemeGrad = grad
				end
				if not grad:IsShown() then grad:Show() end
			end
			return false
		end }
	end
	if o.flatButtons ~= false then
		def.painters = def.painters or {}
		local flat = FlatButtonPainter(o)
		def.painters.Button, def.painters.Select = flat, flat
		def.painters.Close = FlatClosePainter(o)
	end
	if o.painters then   -- eigene Zeichner ergänzen oder ersetzen (z. B. Glass: abgerundete, durchscheinende Fläche)
		def.painters = def.painters or {}
		for name, fn in pairs(o.painters) do def.painters[name] = fn end
	end
	self:RegisterTheme(id, def)
end

-- Das Standard-Theme: die Optik der Addons selbst (keine Palette, keine Zeichner)
lib:RegisterTheme(DEFAULT_THEME, { name = T("Sexy (Standard)", "Sexy (default)") })

-- Themewechsel: Fenster neu zeichnen, Knöpfe, Auswahlfelder, Hover und Kreuze zurückbauen und mit dem Zeichner des neuen Themes wieder
-- aufbauen, dann die Teile, die sich selbst neu bauen (OnRestyle), und die Zeilen des Einstellungsfensters (neu erzeugt)
local function Undo(set)
	for elem in pairs(set) do
		local undo = elem.semUndress
		if undo then pcall(undo) end
	end
end

function lib:Restyle()
	Undo(reg.Button); Undo(reg.Select); Undo(reg.Hover); Undo(reg.Close); Undo(reg.Surface)

	-- mit dem Zeichner des neuen Themes wieder aufbauen (ohne Zeichner bleibt es bei der eigenen Optik)
	for btn in pairs(reg.Button) do S:Button(btn) end
	for btn in pairs(reg.Select) do S:Select(btn) end
	for btn in pairs(reg.Hover) do S:Hover(btn) end
	for old, onClick in pairs(reg.Close) do S:Close(old, onClick ~= true and onClick or nil) end
	for tex, kind in pairs(reg.Surface) do S:Surface(tex, kind) end
	for bg, fs in pairs(reg.Badge) do S:Badge(bg, fs) end
	for frame, on in pairs(reg.Window) do S:Window(frame, on) end

	for _, fn in ipairs(restyleCallbacks) do
		local ok, err = pcall(fn)
		if not ok and geterrorhandler then geterrorhandler()(err) end
	end

	-- Zeilen des Einstellungsfensters und des Dialogs: ihre Felder sind je nach Theme andere Teile, darum neu erzeugen
	for _, cache in ipairs({ self.rowCache, self.hubRowCache }) do
		if cache then
			for key, value in pairs(cache) do
				local frame = type(value) == "table" and (value.frame or value) or nil
				if frame and frame.Hide then frame:Hide() end
				cache[key] = nil
			end
		end
	end
	self:RebuildDialog()
end
