# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

Hinweis: Kein Standardwert passt genau. Die Produkte sind Lua-Addons für World of Warcraft (Forever, Interface 16001, und Retail, Interface 120100), gezeichnet mit den Frames und Texturen des Spiels, nicht mit HTML. „web“ ist der nächste erlaubte Eintrag; Browser-Werkzeuge (Live-Modus, Screenshots) gelten hier nicht.

## Users

WoW-Spieler auf Forever (Classic-basiert) und Retail, meist beim Leveln, in Gruppen und in Dungeons. Sie lösen im Spiel Aufgaben (Quests verfolgen und vergleichen, Beute würfeln und verwalten, Unterbrechungen in der Gruppe abstimmen, Rohstoffe zählen) und wollen dafür möglichst wenig einstellen. Sprachen: Deutsch und Englisch (Clients in Russisch, Koreanisch und Chinesisch behalten die Spielschrift).

## Product Purpose

Eine Familie kleiner Addons, die im Spiel Fenster bereitstellen und zusammen einen Look, ein Einstellungsfenster und eine Ersteinrichtung nutzen:

- **SexyEditMode:** die gemeinsame Bibliothek und das Einstellungsfenster (`/sem`): Edit-Mode-Integration, Themes, gemeinsamer Stil, Töne, Profile, News, Ersteinrichtung.
- **SexyQuestHelper:** Quests in der Nähe, Questvergleich und „Mitspielern helfen“, Quest-Aktionen, Markierungen in der Welt (Strahl, Gebiete auf Karte und Minimap).
- **SexyLoot:** Würfelfenster, Gewinner-Anzeige, Beutefenster, Gruppen-Feed, „Zuletzt gelootet“, Loot-Einblendung, Geld, Taschen-Hinweis, Entzauber-Knopf.
- **SexyInterrupter:** Rotation und Hinweis „Jetzt unterbrechen“, Gegner-Markierungen mit Zauberbalken.
- **SexyHarvester:** Rohstoffzähler (Kräuter, Erz, Leder, Stoff, Kochen und Fisch, Verzauberkunst) mit Sitzungszähler.

Erfolg heißt: Ein Spieler richtet es in einer Minute ein, sieht danach im Spiel genau, was er braucht, und das Addon bleibt unauffällig.

## Positioning

Zwei Dinge, die ein einzelnes Addon eines anderen Autors nicht einfach nachbauen könnte:

1. **Ein Look und ein Fenster.** Alle Addons teilen Fenster (`/sem`), gemeinsamen Stil, Themes und eine Ersteinrichtung mit Vorschau; sie sehen aus und bedienen sich wie eines.
2. **Die Gruppe wird mitgedacht.** Die Addons tauschen Stand mit Mitspielern aus (Quest-Fortschritt, Kicks, Beute), statt nur den eigenen zu zeigen.

## Operating Context

- Das Spiel läuft in Echtzeit, oft im Kampf; Fenster dürfen nicht stören und müssen auf Anhieb lesbar sein. Bedienung mit Maus, keine Tastaturführung im Einstellungsfenster.
- Bildschirm meist Full HD; die Fenster skalieren auf die UI-Größe des Spielers.
- Einstellungen gelten account-weit; Positionen und Fenster-Sichtbarkeit liegen in den SavedVariables der jeweiligen Addons.
- Auslieferung über CurseForge (und GitHub-Releases) mit gepackten Versionen aus einem Release-Workflow; Texte für die Seiten liegen in `curseforge/` der Repos.
- Tests nur im Spiel; es gibt keinen Compiler, Linter oder Testlauf. Ein neuer `.toc`-Eintrag braucht einen vollen Neustart des Spiels, sonst genügt `/reload`.

## Capabilities and Constraints

- Reines Lua, kein Build-Schritt. Die Bibliothek `SexyEditMode-1.0` kommt über LibStub; Addons dürfen eine ältere eingebettete Kopie haben, der höchste MINOR gewinnt, die API bleibt abwärtskompatibel.
- Grenzen des Clients: höchstens 200 lokale Variablen je Funktion (auch `do`-Blöcke) und 60 Upvalues; keine `UIDropDownMenuTemplate`-Frames von Addons; keine Registrierung von `COMBAT_LOG_EVENT_UNFILTERED`; keine XML-`<Binding>`-Elemente.
- Gesicherte Frames lassen sich im Kampf weder erzeugen noch ändern.
- Texte immer zweisprachig (Deutsch ist Quellsprache); neue Einstellungen brauchen Standardwert, Spezifikation im Einstellungsfenster, Vorschau und Eintrag in den Dokumenten (CHANGELOG, News, README).
- Abhängigkeiten: SexyEditMode ist Pflicht für die anderen vier; QuestieDB, Auktions-Addons (Auctionator, TSM) und Daylight UI werden optional genutzt.

## Brand Commitments

- Name: „Sexy…“-Familie; Titel mit Farbverlauf von Violett nach Weiß in den `.toc`-Dateien.
- Look im Spiel: dunkelbraune Fläche, goldener Rand, Titelband, Titel in Morpheus mit schwarzem Rand, Text in Inter; Details siehe [DESIGN.md](DESIGN.md).
- Gold bedeutet Auswahl oder aktiv.

## Evidence on Hand

- Fünf Repos unter `E:\git` mit Quelltext, CHANGELOGs, News-Einträgen und READMEs (deutsch und englisch).
- Entwürfe als Artefakte (Ersteinrichtung SexyInterrupter und SexyLoot, vier Vorschläge für „Quests nearby“) und die Kachel-Ersteinrichtung im Spiel.
- Keine belegten Nutzer- oder Download-Zahlen, keine Testimonials, keine Messdaten. Nichts davon darf erfunden werden.

## Product Principles

1. **Zeigen statt beschreiben:** Jede Einstellung hat eine Vorschau; Kacheln zeigen das echte Fenster.
2. **Wenig einstellen müssen:** Eine Ersteinrichtung in einem Fenster, sinnvolle Standardwerte, alles Weitere später unter `/sem`.
3. **Ein Look für alle Addons:** Fenster, Pillen, Knöpfe und Titelbänder kommen aus der gemeinsamen Bibliothek, nie aus eigenen Werten.
4. **Zustand nie nur über Farbe:** An und Aus, gewählt und nicht gewählt tragen immer auch Text oder Form.
5. **Die Gruppe mitdenken, ohne zu stören:** Mitspieler-Stand ist da, wenn er hilft (normale Gruppen), und weicht, wenn er nur Lärm wäre (Raid).

## Accessibility & Inclusion

- Kontrast für Text mindestens 4,5:1 (gemessen im Standard-Look, siehe DESIGN.md); Zustände nie allein über Farbe.
- Deutsch und Englisch vollständig, korrekte Umlaute; Clients in Russisch, Koreanisch und Chinesisch behalten die Spielschrift.
- Bedienung mit der Maus; wichtige Aktionen haben immer einen sichtbaren Knopf. Escape schließt das Setup und zählt wie „Überspringen“.
