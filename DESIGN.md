# Design-System der Sexy-Addons

Gilt für alle Fenster von SexyEditMode, SexyQuestHelper, SexyLoot, SexyInterrupter und SexyHarvester. Die Werte stehen im Code
([SexyEditMode.lua](SexyEditMode.lua), [Hub.lua](Hub.lua), [Style.lua](Style.lua), [Setup.lua](Setup.lua)); dieses Dokument fasst sie zusammen und sagt, wofür sie gelten.
Mit einem Theme (z. B. Daylight UI, Polestar) überschreibt dessen Palette die Farben an Ort und Stelle, die Rollen bleiben gleich. Alle Farben unten sind RGB 0 bis 1.

## Grundsätze

1. **Eine Optik für alle Addons.** Fenster, Pillen, Knöpfe und Titelbänder kommen aus `lib.Style` und den gemeinsamen Farbtabellen, nie aus eigenen Werten im Addon.
2. **Zustand nie nur über die Farbe.** An/Aus, gewählt/nicht gewählt tragen immer auch Text oder Form (Beschriftung „An“/„Aus“, abgedunkelte Vorschau, Haken).
3. **Zeigen statt beschreiben.** Eine Kachel zeigt das echte Beispielfenster oder ein Bild der Wirkung; Text ergänzt nur.
4. **Ruhig und ausgerichtet.** Feste Spalten und Raster, gleiche Abstände, nichts springt, wenn sich Zahlen ändern.
5. **Gold ist die Auswahl.** Rahmen, Titel, Schalter und Namen in Gold heißen: aktiv oder gewählt. Sonst kein Gold für Schmuck.

## Farben (Rollen)

| Rolle | Wert | Verwendung |
|---|---|---|
| `BG` / `bg` | 0.08 0.065 0.05 | Fensterfläche |
| `BAND` / `band` | 0.15 0.12 0.07 | Titelband, Fußleiste |
| `side` | 0.114 0.078 0.05 | Kachel im Ruhezustand, Seitenleiste |
| `ROWBG` | 0.145 0.125 0.10 | Zeilen in Listen (Karten) |
| `sel` | 0.227 0.169 0.106 | gewählte Kachel, ausgewählter Eintrag |
| `line` | 0.24 0.185 0.122 | feine Linien und Rand einer nicht gewählten Kachel |
| `EDGE` / `edge` | 0.42 0.34 0.15 | Fensterrand (Tooltip-Rand, Goldbraun) |
| `GOLD` / `gold` | 0.91 0.76 0.42 | Auswahl, Überschriften, aktive Schalter |
| `title` | 0.96 0.89 0.69 | Titel im Band |
| `text` | 0.85 0.80 0.66 | normaler Text |
| `muted` | 0.71 0.65 0.53 | Hinweise, Beschriftungen |
| `ACCENT` | 0.94 0.75 0.29 | Zähler, Streifen, aktive Reiter |

**Töne** (Pillen und Zähler; `bg` = Fläche, `fg` = Schrift): `ok` grün (0.082 0.188 0.11 / 0.48 0.88 0.56), `warn` bernstein (0.227 0.173 0.063 / 0.94 0.75 0.29),
`grey` (0.16 0.145 0.12 / 0.66 0.61 0.54), `lack` rot (0.231 0.102 0.09 / 1 0.6 0.56), `they` blau (0.078 0.157 0.227 / 0.53 0.8 1).
Bedeutung: `ok` erledigt, `warn` offen oder Aufmerksamkeit, `grey` neutral, `lack` fehlt, `they` Mitspieler. Pillen tragen einen 1-px-Rand in Schwarz (55 %), gesetzt von `Style:Pill`.

**Klassenfarben** der Mitspieler: die des Spiels (`ClassColor`); Segmente, Namen und Etiketten benutzen sie, du selbst bist Gold.

### Kontrast (gemessen, WCAG)

| Paar | Verhältnis |
|---|---|
| Text auf Fenster / Kachel / gewählter Kachel | 11,8 / 11,4 / 8,5 |
| Gedämpft auf Fenster / Kachel / gewählter Kachel | 7,9 / 7,6 / 5,7 |
| Gold auf Fenster / Band / gewählter Kachel | 11,1 / 9,6 / 8,0 |
| Titel auf Band | 12,8 |
| Töne (Schrift auf Fläche): ok / warn / grey / lack / they | 8,8 / 7,9 / 5,6 / 7,6 / 8,7 |
| Gold-Rahmen zu Kachel | 10,7 |
| Fensterrand zu Fenster | 2,7 |
| Rand einer nicht gewählten Kachel zu Kachel | 1,4 |

Der gesamte Text liegt über 4,5:1. Die Grenze nicht gewählter Kacheln (1,4) ist bewusst leise; sie wird nicht allein getragen, weil Beschriftung, Schalter und Namensfarbe den Zustand zeigen.

## Schrift

| Zweck | Schrift | Größen |
|---|---|---|
| Titel, Überschriften, Titel im Band | Morpheus (Spiel), mit schwarzem Rand (`OUTLINE`); Titel des gemeinsamen Stils gilt, wenn gewählt | Fenstertitel 24, Gruppen 15, Band 14 plus Stildelta |
| Fließtext, Namen, Zahlen | Inter (mitgeliefert), sonst Spielschrift | Kachelname 14, Einleitung 12, Knöpfe 12, Hinweise 11, Zustand 11 |

Schriftobjekte (`CreateFont` und `SetFontObject`) statt `SetFont` mit Dateipfad am Text; der Pfad allein ließ Knöpfe nach einem frischen Login leer. Russisch, Koreanisch und Chinesisch behalten die Spielschrift.
Hinweise mit 11 px sind die untere Grenze; kleiner nicht.

## Abstände und Raster

- Fenster: Innenrand 24, Kopf 86, Fußleiste 56 (Knöpfe 120 × 30, 13 vom Rand).
- Große Kacheln: Standardhöhe 312 (je Addon einstellbar), Abstand 18, Spalten 3 (SexyQuestHelper 4, SexyLoot 4).
- Optionskacheln: Höhe 200 (je Addon einstellbar), Abstand 18, Titel 28 darüber.
- Kleine Kacheln: Höhe 60, Abstand 12, Spalten 4 (SexyLoot 5, SexyHarvester 3).
- Kachelkopf: Name oben links (16, 12), Hinweis darunter (16, 32), Schalter oben rechts (14, 12) bzw. bei kleinen Kacheln vertikal mittig. Vorschaufläche beginnt bei 62.
- Setup-Fenster: 1180 breit, Höhe ergibt sich aus den Kacheln; Maßstab auf dem Bildschirm 70 % des passenden Werts, zwischen 0,5 und 1.
- Listenfenster („Quests in der Nähe“ niedrig): Zeilenhöhe 30, Segmentleiste 6 hoch, Symbol so hoch wie Zeile minus Rand.

## Bausteine

**Fenster (Quest-Look).** Dunkelbraune Fläche, Goldrand (Tooltip-Rand 12), Titelband mit Titel links in Gold (Morpheus, schwarzer Rand), Badge rechts; Fußleiste in `band`.

**Badge im Band.** Pille im Ton `warn` mit 1-px-schwarzem Rand, Text in Tonfarbe; für Zähler, Uhrzeit, Gebiet. Ein Look für alle Addons (`Style:Badge`).

**Kachel (Fenster).** Kopf mit Name, Hinweis, Zustandswort („An“/„Aus“, Gold bzw. gedämpft) und Schalter (40 × 20, Knopf 16); darunter das Beispielfenster, passend verkleinert (nie größer als echt, mindestens halb, höhere Fenster unten abgeschnitten). Ein Klick irgendwo auf die Kachel schaltet um.
- *An:* goldener Rahmen, `sel`-Fläche, goldener Schalter, Zustandswort „An“.
- *Aus:* Rahmen `line`, abgedunkelte Vorschau (Schicht 0.05 0.06 0.1 bei 72 %) mit „Aus“ in der Mitte.

**Kachel (Option).** Name, Hinweis, eigenes Bild der Wirkung; gewählt = goldener Rahmen und Name in Gold; kein Haken.

**Kleine Kachel.** Name und Hinweis links, Schalter rechts mittig; für Einstellungen ohne eigenes Fenster.

**Zahl und Fortschritt (Listen).** Zahl ohne Pillenhintergrund, nur in Tonfarbe (erledigt grün, offen bernstein). Fortschritt als Segmentleiste: ein Segment je Spieler, du in deiner Klassenfarbe, Mitspieler in ihrer Klassenfarbe (etwas dunkler und satter, Potenz 1,4), gefüllt nach Stand; unbekannt = leer und blass. Im Raid nur dein Segment.

**Markierungen in der Welt.** Strahl und Fläche in einer Farbe (`worldColor`, mit Daylight UI dessen Akzent); Fläche mit abgerundeten Ecken, Rand nach innen.

## Zustände und Rückmeldung

| Zustand | Darstellung |
|---|---|
| Hover | helle Schicht 6 % über der Fläche (`HIGHLIGHT`) |
| Gewählt / an | Gold (Rahmen, Schalter, Name) und `sel` |
| Aus | gedämpft, Vorschau abgedunkelt, „Aus“ |
| Unbekannt (Mitspieler ohne Addon) | `grey`, „?“, leeres Segment |
| Fehler in einem Beispiel | einmal über den Fehlerhandler melden, nie still |

## Barrierefreiheit und Bedienung

- Kontrast für Text mindestens 4,5:1 (siehe Tabelle); Rahmen und Zustandsflächen tragen nie allein die Bedeutung.
- Zielgröße: Kacheln mindestens 60 hoch, Knöpfe 30 hoch; im Spiel gilt Maus, kein Tastatur-Fokusring vorhanden. Wichtige Aktionen haben deshalb immer einen sichtbaren Knopf („Fertig“, „Überspringen“).
- Escape schließt das Setup und zählt wie „Überspringen“.
- Animationen (laufende Zähler, wippender Pfeil) sind Schmuck; nichts hängt davon ab, dass man sie sieht.

## Offen / Empfehlungen (nicht umgesetzt)

1. Rand nicht gewählter Kacheln (1,4:1) etwas heller (Ziel ≥ 2:1), damit die Kachelgrenzen auch ohne Gold lesbar bleiben.
2. Hinweise von 11 auf 12 px, wo Platz ist (Kachelhöhe 60 reicht dafür).
3. Ein Theme (Polestar, Daylight UI) prüfen, ob `muted` auf `sel` dort noch 4,5:1 hält; die Tabelle gilt nur für die Standardpalette.
4. Beschriftung „An“/„Aus“ auch für Auswahlkacheln als sichtbares Wort („Gewählt“), nicht nur über Rahmen und Namensfarbe.
