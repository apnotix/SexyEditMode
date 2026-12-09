-- Neuigkeiten für das gemeinsame Fenster (/sem news). Neueste Version zuerst.
-- Eintrag: { deutscher Titel, deutscher Text, englischer Titel, englischer Text }
local lib = LibStub("SexyEditMode-1.0", true)
if not (lib and lib.RegisterNews) then return end

lib:RegisterNews("SexyEditMode", {
	color = { 0.71, 0.55, 1 },
	{ v = "1.0.3",
		{ "Daylight UI übernehmen", "Im gemeinsamen Stil gibt es den Haken „Daylight UI übernehmen“ (nur sichtbar, wenn Daylight UI geladen ist). Schrift, Fensterfarbe, Rand und Balkentextur kommen dann von Daylight UI und folgen dessen Einstellungen; alle Addons, die den Stil nutzen, ziehen mit. Ihre Fenster bekommen dabei die Fensterhülle von Daylight UI (Schatten, runder Rand, Hintergrund).",
		  "Adopt Daylight UI", "The shared style has a tick \"Adopt Daylight UI\" (only shown when Daylight UI is loaded). Font, window color, border and bar texture then come from Daylight UI and follow its settings; all addons that use the style follow along. Their windows get Daylight UI's window shell (shadow, rounded border, background)." },
		{ "Vorschau leuchtet mit", "Fährst du im Einstellungsfenster über eine Einstellung, leuchtet in der Vorschau rechts alles auf, was sie verändert.",
		  "Preview lights up", "When you hover a setting in the settings window, everything it changes lights up in the preview on the right." },
		{ "Balkentextur", "Der gemeinsame Stil hat jetzt auch eine Balkentextur. Sie gilt für alle Leisten der Addons, die den Stil nutzen: Würfe, freie Würfe und Entzaubern in SexyLoot, Fortschritt in SexyQuestHelper, Interrupter, Markierungen und Zauberbalken in SexyInterrupter.",
		  "Bar texture", "The shared style now has a bar texture too. It applies to all bars of the addons that use the style: rolls, free rolls and disenchanting in SexyLoot, progress in SexyQuestHelper, interrupters, marks and cast bars in SexyInterrupter." },
		{ "Überschriften in Morpheus", "Alle Sexy-Fenster und der gemeinsame Stil nutzen für Überschriften jetzt die Spielschrift Morpheus. Marcellus steht im gemeinsamen Stil weiter zur Wahl.",
		  "Headers in Morpheus", "All Sexy windows and the shared style now use the game font Morpheus for headers. Marcellus is still available in the shared style." },
		{ "Einstellungsfenster", "Das Fenster ist etwas höher, und die Leiste links rückt zusammen, wenn viele Addons geladen sind. Mit dem Haken „Einstellungsfenster“ auf der Seite „Gemeinsamer Stil“ bekommt es selbst Schrift, Rahmen und Hintergrund des Stils.",
		  "Settings window", "The window is a bit taller, and the bar on the left moves closer together when many addons are loaded. With the tick \"Settings window\" on the page \"Shared style\" it gets the style's font, border and background itself." },
		{ "Töne", "Die Ton-Auswahl ist in allen Sexy-Addons gleich: Spielsounds und alle Töne aus LibSharedMedia, dazu die Töne von SexyInterrupter. Deine gespeicherten Töne bleiben.",
		  "Sounds", "The sound choice is the same in all Sexy addons: game sounds and every sound from LibSharedMedia, plus the sounds of SexyInterrupter. Your saved sounds stay." },
		{ "Gemeinsamer Stil", "Neue Seite „Gemeinsamer Stil“ (/sem › SexyEditMode): Schrift und Schriftgröße getrennt für Überschriften und Inhalt, Rahmen, Icon-Rahmen und Hintergrund für alle Sexy-Addons auf einmal, mit allen Schriften, Rahmen und Hintergründen aus LibSharedMedia. Pro Addon ein Haken „Gemeinsamen Stil nutzen“; dann sind dessen eigene Optionen dafür ausgeblendet.",
		  "Shared style", "New page \"Shared style\" (/sem › SexyEditMode): font and font size separately for headers and content, border, icon border and background for all Sexy addons at once, with every font, border and background from LibSharedMedia. One tick \"Use the shared style\" per addon; its own options for these are hidden then." },
		{ "Diagnose", "„/sem errors“ listet die Fehler der Sexy-Addons für Fehlerberichte, „/sem cpu“ zeigt, welche Addons, Dateien und Funktionen Leistung brauchen (erst „/sem cpu on“ und /reload), „/sem mem“ den Speicher.",
		  "Diagnostics", "\"/sem errors\" lists the errors of the Sexy addons for bug reports, \"/sem cpu\" shows which addons, files and functions use performance (first \"/sem cpu on\" and /reload), \"/sem mem\" the memory." },
		{ "Profile", "Charaktere sind nur eine Anzeige; „Aktivieren“ weist den aktuellen Charakter zu und erscheint nur, wenn es etwas bewirkt. Umbenennen und Löschen oben im Kopf (nicht beim Standardprofil), Knöpfe unten im Fuß, Esc schließt die Profil-Fenster.",
		  "Profiles", "Characters are display only; \"Activate\" assigns the current character and only shows when it does something. Rename and Delete sit in the header (not for the default profile), the buttons at the bottom, Esc closes the profile windows." },
		{ "Fenster entsperren", "Der Knopf ist auffälliger und entsperrt die Fenster aller Sexy-Addons. Im Verschiebe-Modus lässt sich die Kamera mit der Maus drehen, die Leiste hat den Look der Fenster. Rechtsklick auf den Eintrag im Esc-Menü schaltet den Modus ein.",
		  "Unlock frames", "The button is more prominent and unlocks the windows of all Sexy addons. In move mode you can rotate the camera with the mouse, the bar has the look of the windows. A right-click on the Esc menu entry turns the mode on." },
		{ "Verschieben", "Eigener Verschiebe-Modus statt Blizzards Edit Mode: Raster, Hilfslinien, Einrasten, Ausrichten, Dunkel-Stufen, Filter nach Addon und Mehrfachauswahl. Start mit „Fenster entsperren“ oder /sem move.",
		  "Moving", "Own move mode instead of Blizzard's Edit Mode: grid, guides, snapping, aligning, dim levels, filter by addon and multi-select. Start with \"Unlock frames\" or /sem move." },
		{ "Profile", "Ein gemeinsames Profil für alle Addons, pro Charakter zuweisbar, mit Export und Import. Alte Einstellungen werden übernommen.",
		  "Profiles", "One shared profile for all addons, assignable per character, with export and import. Old settings are migrated." },
		{ "Spielmenü", "Ein Eintrag im Esc-Menü über „AddOns“ öffnet das Einstellungsfenster.",
		  "Game menu", "An entry in the Esc menu above \"AddOns\" opens the settings window." },
		{ "Neuigkeiten", "Dieses Fenster: alle Änderungen der Sexy-Addons an einem Ort, beim Start nur bei Neuem (/sem news).",
		  "News", "This window: all changes of the Sexy addons in one place, shown at start only when there is something new (/sem news)." },
	},
})
