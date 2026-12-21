<div align="center">

# Easy Hof
### Ein klarer Kopf. Ein ruhiger Atem. Dein Moment.

Atmung, Kälte und Fokus für **Android & Wear OS**.
Deutsch und Englisch. Ohne Konto. Ohne Abo. Ohne Tracking.

[![Build](https://github.com/andi-0309/easy-hof/actions/workflows/android.yml/badge.svg)](https://github.com/andi-0309/easy-hof/actions/workflows/android.yml)
[![Release](https://img.shields.io/github/v/release/andi-0309/easy-hof)](https://github.com/andi-0309/easy-hof/releases)
[![Flutter](https://img.shields.io/badge/Built_with-Flutter-075B68)](https://flutter.dev)

[**App herunterladen**](https://github.com/andi-0309/easy-hof/releases/latest) · [Installation](#installation) · [Wear OS](#deine-uhr-deine-routine) · [Datenschutz](PRIVACY.md) · [Mitmachen](#mitmachen)

<img src="docs/screenshots/heute.png" alt="Deine Routine und die drei Einstiege" width="30%">
<img src="docs/screenshots/atmen.png" alt="Geführter Atemzug im dunklen Design" width="30%">
<img src="docs/screenshots/kaelte.png" alt="Kältetimer mit optionalem Ziel" width="30%">

</div>

## Deine Routine

Auf **Heute** siehst du die abgeschlossenen Einheiten des Tages und deinen
Vorsatz. Die drei Bereiche orientieren sich an der [Wim-Hof-Methode](https://www.wimhofmethod.com/practice-the-method).
Der Leitfaden im Buchsymbol ist auch offline verfügbar. Die schneebedeckten
Gipfel, der Fjord und die warme Sonne prägen den Stil **Nordic Elements**.
Du kannst der Systemdarstellung folgen oder das helle bzw. dunkle Design wählen.
Der Kreis in der Atemübung gibt den Rhythmus vor. Wenn du auf deinem Gerät
Animationen reduzierst, bleiben die Phasen auch über Text und Ton erkennbar.

- **Atmen** startet mit drei Runden à 30 Atemzügen. Unter dem Stiftsymbol
  wählst du vier Runden oder passt Anzahl und Tempo selbst an. Für den
  Rhythmus gibt es Atemgeräusche, gesprochene Atemzüge oder nur Ansagen
  beim Phasenwechsel. Du kannst den Ton auch ganz ausschalten.
- **Kälte** bietet getrennte Timer für Dusche und Eisbad. Auf dem Telefon
  kannst du zehn Sekunden Vorlauf wählen, um es trocken abzulegen.
  Beende die Einheit jederzeit. Die Zielzeit ist optional.
- **Fokus für heute** ist eine einminütige Übung von Easy Hof zur mentalen
  Ausrichtung. Wähle einen Vorsatz, atme natürlich und bestätige ihn am Ende.
  Der Vorsatz bleibt auf deinem Telefon und erscheint nur am gewählten Tag.
  Unter **Einstellungen** kannst du eine tägliche lokale Erinnerung einschalten.
  Android kann sie etwas später zustellen.

Bei der [Atemübung](https://www.wimhofmethod.com/breathing-exercises) lässt du
nach dem letzten Ausatmen die Luft locker draußen. Beim ersten Atemimpuls
atmest du ein und tippst auf die große Taste oder in die Mitte. Du kannst die
Zeit ausblenden. Der Erholungsatem dauert höchstens 15 Sekunden und lässt sich
früher beenden. Verlässt du die App, pausiert die Übung. Nach einer unterbrochenen
Atempause beginnt die Runde beim Fortsetzen von vorn.

Du hast ohne Timer trainiert? Trage Duschen und Eisbäder mit Datum, Dauer und
optionaler Temperatur nach – direkt unter **Kälte** oder im **Verlauf**, auf dem
Smartphone. Die Einträge werden mit deinen Geräten abgeglichen.

Im **Verlauf** kannst du zwischen Kalender und Liste wechseln. Wische durch
die Monate und tippe auf eine Trainingsart, um die Ansicht zu filtern.
Ein Tag öffnet die einzelnen Einheiten mit Atemhaltezeiten und vorhandenen
Pulsmessungen. Unterbrochene Einheiten bleiben im Verlauf erkennbar.

Alle Ansagen, Atemgeräusche und Schriften sind in der App enthalten. Dein Training
funktioniert offline. Sitzungen bleiben lokal, lassen sich als JSON sichern und
zwischen gekoppeltem Smartphone und Uhr über die Wear OS Data Layer abgleichen.
Keine eigene Cloud, kein Benutzerkonto, keine Analyse-SDKs. Die Google-Play-Dienste
werden für die Kommunikation zwischen Uhr und Smartphone benötigt.

## Installation

### Mit Obtainium: Updates direkt von GitHub

1. Installiere [Obtainium](https://github.com/ImranR98/Obtainium/releases/latest) auf deinem Android-Smartphone.
2. Wähle **App hinzufügen** und füge diese URL ein:
   ```text
   https://github.com/andi-0309/easy-hof
   ```
3. Setze den **APK-Filter / regulären Ausdruck** auf:
   ```regex
   ^easy-hof-phone\.apk$
   ```
   Damit wählt Obtainium die Smartphone-App, nicht die separate Wear-APK.
4. Füge die App hinzu, installiere sie und erlaube Obtainium bei Bedarf das
   Installieren unbekannter Apps. Künftige veröffentlichte Releases werden über
   diese Quelle gefunden.

Obtainium verwendet **Releases**, keine temporären Actions-Artefakte. Falls noch kein
Release veröffentlicht wurde, gibt es dort noch keine installierbare Version.

### Direkt herunterladen

Öffne die [Releases](https://github.com/andi-0309/easy-hof/releases), lade
`easy-hof-phone.apk` und installiere sie auf dem Smartphone. `easy-hof-wear.apk`
ist ausschließlich für die Uhr. Für beide APKs liegen SHA-256-Prüfsummen bei.
Android 9+ für das Smartphone. Die Uhr-App wird über Google Play verteilt.

## Deine Uhr. Deine Routine.

Wähle auf der Uhr **Dusche** oder **Eisbad**. Du kannst Zielzeit und Temperatur
angeben oder beide überspringen. Die Bedienfläche passt sich runden und
eckigen Displays an. Verlauf und Einstellungen bleiben am Telefon.
Eine laufende Kälteaufzeichnung funktioniert auch bei vorübergehend getrennter
Verbindung und wird später synchronisiert.

**Puls beim Atmen:** Starte **Atmen** auf der Uhr und erteile beim Trainingsstart
den optionalen Sensorzugriff. Die Uhr ist bis zu drei Minuten für das Atemtraining
am Telefon bereit und verbindet sich dann automatisch mit der Einheit. Du kannst
auch zuerst am Telefon beginnen. Ein zusätzlicher Puls-Menüpunkt entfällt.
Ohne Freigabe oder Messwerte läuft die Atemübung am Telefon weiter. Die
Übertragung benötigt eine Geräteverbindung und Google Play-Dienste.

Bei der Dusche sind 30 Sekunden als optionale Orientierung für einen kühlen
Abschluss nach dem warmen Duschen eingestellt. Das Eisbad startet ohne Zeitvorgabe.
Eine Temperatur wird nur gespeichert, wenn du sie ausdrücklich angibst.

**Krone & Wassersperre:** Die Krone scrollt Listen und Dialoge. Beim Start einer
Dusche oder eines Eisbads sperrt Easy Hof seine Touch-Bedienung automatisch.
Drehe zum Entsperren die Krone, bis der Ring um das Schloss gefüllt ist.
Erkennt Android keine Drehkrone, halte das Schloss drei Sekunden lang gedrückt.
Über das Schloss kannst du die Sperre erneut aktivieren.
Die Sperre gilt nur innerhalb von Easy Hof. Der systemweite Wassermodus und
die Lautsprecherentleerung bleiben unverändert.

**Installation über Google Play:**

1. Installiere Easy Hof auf deinem Smartphone – über GitHub/Obtainium oder Google Play.
2. Öffne **Einstellungen → Uhr-App installieren**. Der Button öffnet den Play-Store-Eintrag.
3. Wähle deine Uhr unter **Auf weiteren Geräten installieren** aus oder öffne den
   Play Store direkt auf der Uhr und installiere Easy Hof dort.
4. Verwende dasselbe Google-Konto auf Smartphone und Uhr. Für den internen Test
   muss dieses Konto als Tester eingetragen sein und die Testeinladung annehmen.

Die Uhr-App steht im Play Store bereit, sobald der entsprechende Test oder Release
freigeschaltet ist. Der Store übernimmt auch ihre Updates. Die Smartphone-App
enthält keinen WLAN-/ADB-Installer und keine eingebettete Wear-APK. Beide
Installationsquellen öffnen denselben Store-Eintrag für die Uhr. Für die
Synchronisierung benötigen beide Apps denselben Paketnamen und dieselbe Signatur.

## Bewusst trainieren

Atemübungen nur sitzend oder liegend an einem sicheren, trockenen Ort durchführen.
**Nie im oder am Wasser, unter der Dusche oder beim Fahren.** Es kann zu einer
Ohnmacht kommen. Trenne Atemübungen und Kälte zeitlich. Atme im Wasser normal
weiter. Nimm ein Eisbad nur in Begleitung mit sicherem Ausstieg. Beende die
Übung bei Unwohlsein. Puls und Timer können deine Sicherheit nicht beurteilen.
Lies vor dem Einstieg die [Sicherheitshinweise](https://www.wimhofmethod.com/faq)
und die [Hinweise zum Kaltbaden](https://www.wimhofmethod.com/art-of-cold-dipping).
Easy Hof ist eine unabhängige, inoffizielle App und kein Medizinprodukt.

## Mitmachen

Fehler gefunden oder eine Idee? [Eröffne ein Issue](https://github.com/andi-0309/easy-hof/issues).
Bitte nenne Gerät, Android-/Wear-OS-Version und Schritte zum Nachstellen.
Beiträge zu Bedienbarkeit, Übersetzungen und Barrierefreiheit sind willkommen.

- [Builds, Signierung & Releases](docs/RELEASING.md)
- [Audio-Erzeugung und Herkunft](assets/audio/README.md)
- [Design und Drittanbieter](docs/ATTRIBUTIONS.md)

Der Quellcode ist einsehbar; eine Projektlizenz wird vom Maintainer festgelegt.
Die enthaltenen Schriften und Bibliotheken behalten ihre jeweiligen Lizenzen.

---

**English** · Easy Hof is an offline Android and Wear OS companion for guided
breathing, cold exposure and daily intention setting. Choose German or English
guidance and keep your training history on your devices. Practise breathing
seated or lying down, away from water. Keep cold exposure separate.
Install the phone APK
through Obtainium using the repository URL and the `^easy-hof-phone\.apk$` filter.
Use **Settings → Install watch app** to open Google Play and install Easy Hof
on your watch. Watch updates are delivered through Google Play. No Easy Hof account,
subscription or analytics.

### Live-Puls und Health Connect

Ab Version 1.4.0 nutzt die Uhr **Health Services** für den Live-Puls während
Atmung und Kältetraining (Wear OS 3 oder neuer). Telefon und Uhr tauschen aktuelle
Werte direkt aus; abgeschlossene Einheiten werden dauerhaft synchronisiert.
Ein bereits laufendes Training einer anderen App wird nicht übernommen.

Unter **Einstellungen → Health Connect** lässt sich am Telefon optional ein Archiv
für Trainingszeiten und gemessene Pulsverläufe aktivieren. Easy Hof liest keine
Daten anderer Apps. Die eigene Historie, Temperatur und Atemhaltezeiten bleiben
lokal verfügbar. Ältere Atemeinheiten ohne zuverlässige Endzeit bleiben ausschließlich
in Easy Hof. Ohne Freigabe funktionieren Timer, Übungen und lokale Historie weiter.
Health Connect muss auf dem Telefon verfügbar sein (ab Android 14 Teil des Systems).
Nach dem Trennen bleiben bereits archivierte Kopien in Health Connect erhalten.

Die Uhrenansicht verwendet einen schwarzen OLED-Hintergrund mit dezenten Bergen
und kontrastreichen 3D-Buttons.
