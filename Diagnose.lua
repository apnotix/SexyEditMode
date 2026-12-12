-- Diagnose für alle Sexy-Addons: Fehlerliste (/sem errors), CPU-Profiler (/sem cpu) und Speicher (/sem mem).
-- Idee und Aufbau nach dem Profiler und der Fehlerliste von OneForAll, hier für jedes Addon, dessen Name mit "Sexy" beginnt.
local lib = LibStub("SexyEditMode-1.0", true)
if not lib then return end

local de = GetLocale() == "deDE"
local function T(d, e) return de and d or e end
local function Say(text) print("|cffe8c26aSexyEditMode|r: " .. text) end

local function Plain(v)
	if type(v) ~= "string" or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end

-- Fehlerliste ------------------------------------------------------------------------------------------------------------------
-- Alle Lua-Fehler, in deren Text ein Sexy-Addon steht, dazu "Aktion blockiert"-Meldungen und Fehler, die über lib:SafeCall abgefangen
-- wurden. Gespeichert in SexyEditModeDB.errors (die neuesten zuerst, gleiche Fehler werden gezählt), für Fehlerberichte.

local MAX_ERRORS = 30
local early = {}   -- Fehler vor dem Laden der gespeicherten Daten

local function List()
	if type(SexyEditModeDB) ~= "table" then return early end
	SexyEditModeDB.errors = SexyEditModeDB.errors or {}
	local list = SexyEditModeDB.errors
	if #early > 0 then
		for i = #early, 1, -1 do table.insert(list, 1, early[i]) end
		for i = #early, 1, -1 do early[i] = nil end
		while #list > MAX_ERRORS do table.remove(list) end
	end
	return list
end

local function Record(text, stack)
	text = Plain(text)
	if not text then return end
	text = text:sub(1, 400)
	local list = List()
	local stamp = date and date("%Y-%m-%d %H:%M:%S") or ""
	for i, e in ipairs(list) do
		if e.msg == text then
			e.n, e.t = (e.n or 1) + 1, stamp
			table.remove(list, i)
			table.insert(list, 1, e)
			return
		end
	end
	table.insert(list, 1, { t = stamp, n = 1, msg = text, st = stack and Plain(stack) and stack:sub(1, 500) or nil })
	while #list > MAX_ERRORS do table.remove(list) end
end

local function IsOurs(msg)
	return msg:find("AddOns[/\\]Sexy") ~= nil
end

local ours, previous
local busy = false
ours = function(msg)
	-- Wiedereintritt abfangen: ersetzt ein später geladenes Addon den Fehlerhandler und ruft seinerseits unseren auf (und wir seinen als
	-- "previous"), rufen sich beide endlos gegenseitig auf. Jeder Fehler trieb dann den Zähler in die Zehntausende und hängte das Spiel
	-- ("script ran too long"). Innerhalb eines Aufrufs wird deshalb nichts weitergereicht.
	if busy then return end
	busy = true
	pcall(function()
		local text = Plain(msg)
		if text and IsOurs(text) then
			local ok, stack = pcall(debugstack, 2, 6, 0)
			Record(text, ok and stack or nil)
		end
	end)
	local result
	if previous then
		local ok, res = pcall(previous, msg)
		if ok then result = res end
	end
	busy = false
	return result
end

local function InstallHandler()
	if not (geterrorhandler and seterrorhandler) then return end
	local current = geterrorhandler()
	if current == ours then return end
	previous = current
	pcall(seterrorhandler, ours)
end

-- Aufruf mit Fangnetz: bei einem Fehler wird er eingetragen, der Aufrufer läuft weiter. Gibt zurück, ob es geklappt hat.
function lib:SafeCall(tag, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then Record("[" .. tostring(tag) .. "] " .. tostring(err)) end
	return ok
end

InstallHandler()

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_ACTION_BLOCKED")
ev:RegisterEvent("ADDON_ACTION_FORBIDDEN")
ev:SetScript("OnEvent", function(_, event, addon, func)
	if event == "PLAYER_LOGIN" then
		InstallHandler()   -- ein Addon, das nach uns geladen wurde, kann den Handler ersetzt haben
		return
	end
	addon = Plain(addon)
	if addon and addon:find("^Sexy") then
		Record(string.format("%s: %s -> %s", event, addon, tostring(Plain(func) or "?")))
	end
end)

local function PrintErrors(arg)
	if arg == "clear" or arg == "leeren" then
		if type(SexyEditModeDB) == "table" then SexyEditModeDB.errors = {} end
		for i = #early, 1, -1 do early[i] = nil end
		Say(T("Fehlerliste geleert.", "Error list cleared."))
		return
	end
	local list = List()
	if #list == 0 then
		Say(T("Keine Fehler der Sexy-Addons aufgezeichnet.", "No errors of the Sexy addons recorded."))
		return
	end
	Say(string.format(T("%d Fehler (neueste zuerst), für Fehlerberichte:", "%d errors (newest first), for bug reports:"), #list))
	for i = 1, math.min(8, #list) do
		local e = list[i]
		print(string.format("|cffffd100%s|r%s %s", e.t or "", (e.n or 1) > 1 and (" x" .. e.n) or "", e.msg or ""))
	end
	if #list > 8 then print(string.format(T("... und %d weitere. \"/sem errors clear\" leert die Liste.", "... and %d more. \"/sem errors clear\" empties the list."), #list - 8)) end
end

-- Speicher ---------------------------------------------------------------------------------------------------------------------

local function SexyAddons()
	local names = {}
	local num = (C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetNumAddOns()) or (GetNumAddOns and GetNumAddOns()) or 0
	for i = 1, num do
		local name
		if C_AddOns and C_AddOns.GetAddOnInfo then
			name = C_AddOns.GetAddOnInfo(i)
		elseif GetAddOnInfo then
			name = GetAddOnInfo(i)
		end
		local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name)) or (IsAddOnLoaded and IsAddOnLoaded(name))
		if type(name) == "string" and name:find("^Sexy") and loaded then names[#names + 1] = name end
	end
	return names
end

local function PrintMemory()
	if UpdateAddOnMemoryUsage then UpdateAddOnMemoryUsage() end
	local get = (C_AddOns and C_AddOns.GetAddOnMemoryUsage) or GetAddOnMemoryUsage
	if not get then Say(T("Dieser Client liefert keine Speicherwerte.", "This client does not provide memory values.")) return end
	local rows, total = {}, 0
	for _, name in ipairs(SexyAddons()) do
		local kb = get(name) or 0
		rows[#rows + 1] = { name = name, kb = kb }
		total = total + kb
	end
	table.sort(rows, function(a, b) return a.kb > b.kb end)
	Say(string.format(T("Speicher der Sexy-Addons: %.1f MB", "Memory of the Sexy addons: %.1f MB"), total / 1024))
	for _, r in ipairs(rows) do print(string.format("  %7.1f KB  %s", r.kb, r.name)) end
end

-- CPU-Profiler -----------------------------------------------------------------------------------------------------------------
-- Funktioniert nur, solange das Profiling des Spiels läuft ("/sem cpu on" und /reload, dann "/sem cpu"). Sonst kostet diese Datei
-- nichts. Jede Funktion, die ein Sexy-Addon dem Spiel übergibt (Frame-Skripte, Timer, Tooltip-Aufrufe), wird mit Datei und Zeile
-- gemerkt; das Spiel liefert dann die Zeit je Funktion.

local profiling = GetCVar and GetCVar("scriptProfile") == "1" and true or false
local canFunction = profiling and GetFunctionCPUUsage and debugstack and hooksecurefunc and true or false
local fns, noted = {}, 0   -- Funktion -> "Addon/Datei.lua:123"

if canFunction then
	local function Where()
		-- Der Stapeltext kann für Frames des Spiels im Kampf ein geheimer Wert sein: dann ist die Funktion nicht unsere
		local st = debugstack(3, 8, 0)
		if type(st) ~= "string" or (issecretvalue and issecretvalue(st)) then return end
		for addon, path, line in st:gmatch("AddOns[/\\](Sexy[%w_]*)[/\\]([%w_/\\%-%.]+%.lua)[^:\n]*:(%d+)") do
			if not path:find("Diagnose.lua", 1, true) then return addon .. "/" .. path:gsub("\\", "/") .. ":" .. line end
		end
	end
	local function Add(fn)
		if type(fn) ~= "function" or fns[fn] or noted >= 20000 then return end
		local where = Where()
		if where then fns[fn] = where; noted = noted + 1 end
	end
	local done = {}
	local function HookType(obj)
		local mt = obj and getmetatable(obj)
		local idx = mt and mt.__index
		if type(idx) ~= "table" or done[idx] then return end
		done[idx] = true
		if idx.SetScript then pcall(hooksecurefunc, idx, "SetScript", function(_, _, fn) Add(fn) end) end
		if idx.HookScript then pcall(hooksecurefunc, idx, "HookScript", function(_, _, fn) Add(fn) end) end
	end
	-- (kein EditBox: ein neues Eingabefeld nimmt den Tastaturfokus; die Hilfsframes werden sofort versteckt)
	for _, t in ipairs({ "Frame", "Button", "CheckButton", "ScrollFrame", "Slider", "StatusBar", "Cooldown", "GameTooltip", "Model", "PlayerModel", "MessageFrame", "SimpleHTML" }) do
		pcall(function() local f = CreateFrame(t); f:Hide(); HookType(f) end)
	end
	pcall(HookType, GameTooltip)
	if C_Timer then
		for _, k in ipairs({ "After", "NewTicker", "NewTimer" }) do
			if C_Timer[k] then pcall(hooksecurefunc, C_Timer, k, function(_, fn) Add(fn) end) end
		end
	end
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
		pcall(hooksecurefunc, TooltipDataProcessor, "AddTooltipPostCall", function(_, fn) Add(fn) end)
	end
end

local function PrintCpu(arg)
	if arg == "on" or arg == "off" then
		local ok = pcall(SetCVar, "scriptProfile", arg == "on" and "1" or "0")
		Say(ok and T("Profiling " .. (arg == "on" and "eingeschaltet" or "ausgeschaltet") .. ". Mit /reload wirksam (danach /sem cpu).",
			"Profiling switched " .. arg .. ". Takes effect after /reload (then /sem cpu).")
			or T("Der Client lehnt die Einstellung ab: \"/console scriptProfile 1\" und /reload.", "The client refuses the setting: use \"/console scriptProfile 1\" and /reload."))
		return
	end
	if not profiling then
		Say(T("Das Profiling des Spiels ist aus. \"/sem cpu on\", dann /reload; danach zeigt \"/sem cpu\" die Zeiten (\"/sem cpu off\" schaltet es wieder aus, es kostet selbst Leistung).",
			"The game's profiling is off. \"/sem cpu on\", then /reload; afterwards \"/sem cpu\" shows the times (\"/sem cpu off\" switches it off again, it costs performance itself)."))
		return
	end
	if arg == "reset" then
		if ResetCPUUsage then ResetCPUUsage() end
		Say(T("CPU-Zähler zurückgesetzt.", "CPU counters reset."))
		return
	end
	if UpdateAddOnCPUUsage then UpdateAddOnCPUUsage() end
	local getAddon = (C_AddOns and C_AddOns.GetAddOnCPUUsage) or GetAddOnCPUUsage
	local addons = {}
	for _, name in ipairs(SexyAddons()) do addons[#addons + 1] = { name = name, ms = getAddon and getAddon(name) or 0 } end
	table.sort(addons, function(a, b) return a.ms > b.ms end)
	Say(T("CPU der Sexy-Addons seit /reload (oder /sem cpu reset):", "CPU of the Sexy addons since /reload (or /sem cpu reset):"))
	for _, a in ipairs(addons) do print(string.format("  %7.0f ms  %s", a.ms, a.name)) end
	if not canFunction then return end
	local byFile, byFn = {}, {}
	for fn, where in pairs(fns) do
		local ms, calls = GetFunctionCPUUsage(fn, true)
		if ms and ms > 0 then
			local file = where:match("^(.-):%d+$") or where
			byFile[file] = (byFile[file] or 0) + ms
			local e = byFn[where] or { w = where, ms = 0, calls = 0 }
			byFn[where] = e
			e.ms, e.calls = e.ms + ms, e.calls + (tonumber(calls) or 0)
		end
	end
	local files, list = {}, {}
	for f, ms in pairs(byFile) do files[#files + 1] = { f = f, ms = ms } end
	for _, e in pairs(byFn) do list[#list + 1] = e end
	table.sort(files, function(a, b) return a.ms > b.ms end)
	table.sort(list, function(a, b) return a.ms > b.ms end)
	print("|cffffd100" .. T("Dateien", "Files") .. "|r (" .. string.format(T("%d Funktionen erfasst", "%d functions noted"), noted) .. ")")
	for i = 1, math.min(10, #files) do print(string.format("  %7.0f ms  %s", files[i].ms, files[i].f)) end
	print("|cffffd100" .. T("Funktionen", "Functions") .. "|r")
	for i = 1, math.min(10, #list) do print(string.format("  %7.0f ms  %5d x  %s", list[i].ms, list[i].calls, list[i].w)) end
end

-- Fehlerfenster ----------------------------------------------------------------------------------------------------------------
-- /sem errors öffnet ein Fenster mit dem ganzen Bericht (Spielstand, Sexy-Addons, alle Fehler mit Aufrufliste) in einem Textfeld:
-- "Alles kopieren" markiert den Text, dann Strg+C (ein Addon kann die Zwischenablage nicht selbst beschreiben).

local errorsFrame

local function ReportText()
	local lines = {}
	local ok, version, build = pcall(GetBuildInfo)
	lines[#lines + 1] = "Spiel: " .. (ok and (tostring(version) .. " (" .. tostring(build) .. ")") or "?")
	local names = {}
	for _, name in ipairs(SexyAddons()) do
		local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
		local okv, v = pcall(function() return meta and meta(name, "Version") end)
		names[#names + 1] = name .. (okv and v and (" " .. v) or "")
	end
	lines[#lines + 1] = "Addons: " .. table.concat(names, ", ")
	lines[#lines + 1] = ""
	local list = List()
	if #list == 0 then
		lines[#lines + 1] = T("Keine Fehler der Sexy-Addons aufgezeichnet.", "No errors of the Sexy addons recorded.")
	end
	for i, e in ipairs(list) do
		lines[#lines + 1] = string.format("%s%s  %s", e.t or "", (e.n or 1) > 1 and (" x" .. e.n) or "", e.msg or "")
		if e.st and e.st ~= "" then lines[#lines + 1] = e.st end
		lines[#lines + 1] = ""
	end
	return table.concat(lines, "\n")
end

local function ShowErrors()
	local ui = lib.ui
	if not errorsFrame then
		local f = CreateFrame("Frame", "SexyEditModeErrors", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		f:SetSize(640, 440)
		f:SetPoint("CENTER")
		f:SetFrameStrata("DIALOG")
		f:SetFrameLevel(60)
		f:SetClampedToScreen(true)
		f:SetMovable(true)
		f:EnableMouse(true)
		f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		tinsert(UISpecialFrames, "SexyEditModeErrors")

		f.band = f:CreateTexture(nil, "BACKGROUND")
		f.band:SetPoint("TOPLEFT", 3, -3)
		f.band:SetPoint("TOPRIGHT", -3, -3)
		f.band:SetHeight(32)
		f.title = ui.Text(f, "GameFontNormalLarge", 16)
		f.title:SetPoint("LEFT", f.band, "LEFT", 14, 0)
		f.title:SetText(T("Fehler der Sexy-Addons", "Errors of the Sexy addons"))
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 1, 1)
		close:SetScale(0.85)
		close:SetFrameLevel(f:GetFrameLevel() + 20)
		close:SetScript("OnClick", function() f:Hide() end)
		if lib.Style and lib.Style.Close then lib.Style:Close(close, function() f:Hide() end) end

		-- Textfeld mit Bildlauf
		f.box = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
		f.box:SetPoint("TOPLEFT", 12, -44)
		f.box:SetPoint("BOTTOMRIGHT", -12, 50)
		f.sf = CreateFrame("ScrollFrame", nil, f.box)
		f.sf:SetPoint("TOPLEFT", 6, -6)
		f.sf:SetPoint("BOTTOMRIGHT", -6, 6)
		f.edit = CreateFrame("EditBox", nil, f.sf)
		f.edit:SetMultiLine(true)
		f.edit:SetAutoFocus(false)
		f.edit:SetMaxLetters(0)
		ui.Face(f.edit, "GameFontHighlightSmall")
		f.edit:SetWidth(600)
		f.sf:SetScrollChild(f.edit)
		f.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
		-- das Feld ist zum Markieren und Kopieren da: Eingaben stellen den Bericht zurück
		f.edit:SetScript("OnTextChanged", function(self, user) if user and f.report then self:SetText(f.report) end end)
		f.edit:SetScript("OnCursorChanged", function(self, _, y, _, h)
			local sf = f.sf
			local top, bottom = sf:GetVerticalScroll(), sf:GetVerticalScroll() + sf:GetHeight()
			y = -y
			if y < top then sf:SetVerticalScroll(y) elseif y + h > bottom then sf:SetVerticalScroll(y + h - sf:GetHeight()) end
		end)
		f.sf:EnableMouseWheel(true)
		f.sf:SetScript("OnMouseWheel", function(self, delta)
			local max = math.max(0, f.edit:GetHeight() - self:GetHeight())
			self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * 40)))
		end)

		-- Knöpfe
		f.hint = ui.Text(f, "GameFontHighlightSmall", 12)
		f.hint:SetPoint("BOTTOMLEFT", 14, 20)
		f.hint:SetTextColor(0.66, 0.61, 0.54)
		f.copy = ui.HeaderButton(f, T("Alles kopieren", "Copy all"), 130, 26)
		f.copy:SetPoint("BOTTOMRIGHT", -12, 12)
		f.copy:SetScript("OnClick", function()
			-- ältere Clients: nur markieren; wo das Spiel eine Zwischenablage anbietet, geht es mit einem Klick
			local copied = false
			if type(CopyToClipboard) == "function" then copied = pcall(CopyToClipboard, f.report) end
			f.edit:SetFocus()
			f.edit:HighlightText()
			f.hint:SetText(copied and T("In die Zwischenablage kopiert.", "Copied to the clipboard.") or T("Markiert: jetzt Strg+C drücken.", "Selected: now press Ctrl+C."))
		end)
		f.clear = ui.HeaderButton(f, T("Liste leeren", "Clear list"), 130, 26)
		f.clear:SetPoint("RIGHT", f.copy, "LEFT", -8, 0)
		f.clear:SetScript("OnClick", function()
			if type(SexyEditModeDB) == "table" then SexyEditModeDB.errors = {} end
			for i = #early, 1, -1 do early[i] = nil end
			f.Refresh()
		end)

		function f.Refresh()
			f.report = ReportText()
			f.edit:SetText(f.report)
			f.edit:SetCursorPosition(0)
			f.sf:SetVerticalScroll(0)
			f.hint:SetText(T("Mit „Alles kopieren“ markieren, dann Strg+C.", "\"Copy all\" selects the text, then press Ctrl+C."))
		end
		errorsFrame = f
	end
	local f = errorsFrame
	local bg, edge, band = ui.BG, ui.EDGE, ui.BAND
	if f.SetBackdrop then ui.Backdrop(f, bg, edge) end
	f.band:SetColorTexture(band[1], band[2], band[3], 1)
	if f.box.SetBackdrop then ui.Backdrop(f.box, { 0.04, 0.03, 0.02, 1 }, edge) end
	f.Refresh()
	f:Show()
end

-- /sem errors | cpu | mem (von Hub.lua aufgerufen); gibt true zurück, wenn der Befehl behandelt wurde
function lib:Diagnose(msg)
	local cmd, arg = (msg or ""):match("^(%S+)%s*(.-)%s*$")
	if cmd == "errors" or cmd == "fehler" then
		if arg == "" then ShowErrors() else PrintErrors(arg) end   -- "chat": wie bisher im Chat; "clear": leeren
		return true
	end
	if cmd == "cpu" then PrintCpu(arg) return true end
	if cmd == "mem" or cmd == "memory" or cmd == "speicher" then PrintMemory() return true end
	return false
end
