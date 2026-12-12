# SexyEditMode

Gemeinsames Einstellungsfenster und Edit-Mode-Bibliothek für die Sexy-Addons: **SexyLoot**, **SexyQuestHelper**, **SexyInterrupter**, **SexyHarvester**. Läuft auf **WoW: Forever** und **Retail**.

([English version](README.en.md))

## Was es tut

- **Ein Fenster für alle Sexy-Addons:** Links stehen die Fenster der geladenen Addons (nach Addon gruppiert), rechts deren Einstellungen. Öffnen mit `/sem` oder dem Minimap-Knopf (Rechtsklick öffnet den Edit Mode).
- **Edit-Mode-Bibliothek:** Macht Addon-Fenster im Blizzard-Edit-Mode verschiebbar, mit Dialog für Position, Größe, Sichtbarkeit und eigene Einstellungen.
- Eigene Widgets (Checkbox, Regler, Auswahl, Farbe, Knopf, Eingabefeld), ohne die für Addons gesperrten Blizzard-Dropdown-Vorlagen.
- **Gemeinsame Töne:** Eine Ton-Auswahl für alle Sexy-Addons (Spielsounds und alle Töne aus LibSharedMedia) mit Tonkanal.
- **Gemeinsamer Stil:** Schrift (getrennt für Überschriften und Inhalt) und Größe der Überschriften, Balkentextur, Fensterrahmen, Icon-Rahmen und Hintergrund einmal für alle Sexy-Addons einstellen (/sem › SexyEditMode › Gemeinsamer Stil). Schriften, Rahmen und Hintergründe kommen aus LibSharedMedia. Jedes Addon nutzt den Stil nur mit dem Haken „Gemeinsamen Stil nutzen“; dann sind seine eigenen Optionen dafür ausgeblendet. Mit dem Haken „Einstellungsfenster“ gilt er auch für das Einstellungsfenster selbst. Im Feld „Theme“ wählst du die Optik für alle Sexy-Addons: „Sexy (Standard)“ oder, wenn Daylight UI geladen ist, „Daylight UI“. Eigene Themes melden sich mit `SexyEditMode:RegisterTheme` an (siehe Kopfkommentar von [Theme.lua](Theme.lua)).

## Für Addon-Autoren

```lua
local SEM = LibStub("SexyEditMode-1.0")
SEM:RegisterAddon("MeinAddon", { title = "MeinAddon", version = "1.0" })
SEM:Register(frame, {
    name = "MeinAddon: Fenster",
    addon = "MeinAddon",
    db = MeinAddonDB.frames.fenster,
    settings = {
        { type = "header", name = "Anzeige", id = "view" },
        { type = "check", name = "Titel ausblenden", get = function() return x end, set = function(v) x = v end },
    },
})
```

Alle Zeilenarten und Optionen stehen im Kopfkommentar von [SexyEditMode.lua](SexyEditMode.lua).

Gemeinsamer Stil (siehe Kopfkommentar von [Style.lua](Style.lua)):

```lua
SEM:RegisterStyleUser("MeinAddon", { title = "MeinAddon", apply = function() MeinAddon:Neuzeichnen() end })
-- in den Einstellungen: SEM:StyleSpecs("MeinAddon") (Haken und Knopf), eigene Optionen mit hidden = SEM:StyleHidden("MeinAddon")
local s = SEM:StyleOn("MeinAddon") and SEM:GetStyle()   -- s.titleFont, s.titleDelta, s.textFont, s.backdrop, s.borderColor, s.bg, s.opacity, s.icon
```

Töne (siehe [Sounds.lua](Sounds.lua)):

```lua
{ type = "select", name = "Ton", options = function() return SEM:SoundOptions() end,
  get = function() return SEM:SoundKey(db.sound) end, set = function(v) db.sound = v; SEM:PlaySound(v, db.channel) end }
SEM:PlaySound(db.sound, db.channel)   -- "kit:NAME" oder "lsm:NAME"; fehlt der Ton, spielt der Standardton
```

Ersteinrichtung (siehe Kopfkommentar von [Setup.lua](Setup.lua)): ein Fenster mit je einer Kachel pro Fenster samt Beispielfenster, kleinen Kacheln für Schalter und Auswahlgruppen mit eigenem Bild:

```lua
SEM:RegisterSetup("MeinAddon", { title = "Willkommen", intro = "...",
  toggles = { { name = "Fenster", hint = "...", get = function() return x end, set = function(v) x = v end, sample = MeineBeispiele.fenster } },
  choices = { { name = "Ansicht", options = { { name = "A", hint = "...", value = 1, scene = function(frame, value) end } }, get = ..., set = ... } } })
```

## Befehle

| Befehl | Beschreibung |
|---|---|
| `/sem` | Einstellungsfenster ein-/ausblenden |
| `/sem minimap` | Minimap-Knopf ein-/ausblenden |
| `/sem errors` | Fehler der Sexy-Addons in einem Fenster anzeigen und kopieren (`/sem errors chat` im Chat, `/sem errors clear` leert die Liste) |
| `/sem cpu` / `/sem mem` | CPU-Zeit (erst `/sem cpu on` und `/reload`) und Speicher der Sexy-Addons |
| `/sem check` | Prüft, ob Vorschau und Einstellungen jedes Fensters zusammenpassen (Teile ohne Einstellung, Einstellungen ohne Teil) |
| `/sem setup [Addon]` | Ersteinrichtung eines Addons öffnen (`/sem setup reset [Addon]` lässt sie beim nächsten Einloggen wieder von selbst erscheinen) |
| `/sem style` | Zustand des gemeinsamen Stils: welche Addons ihn nutzen, wie oft er angewendet wurde, Fehler und gespeicherte Werte |

## Hinweis

Die Sexy-Addons brauchen dieses Addon. CurseForge und die gängigen Addon-Manager installieren es automatisch mit.
