# Easy Hof 1.5.0 · Freigabe in Google Play

Paket `io.github.andi_0309.easyhof` · [Play Console](https://play.google.com/console/) · [Signierte Bundles und Prüfungen](https://github.com/andi-0309/easy-hof/actions/runs/50771957069)

Die folgenden Angaben sind Vorschläge für den Kontoinhaber. Vor der Bestätigung den tatsächlich ausgelieferten Build und die offenen Aufgaben im Dashboard abgleichen.

## 1 · Store-Eintrag

- [ ] Unter „Nutzer gewinnen“ den Haupt-Store-Eintrag öffnen. Deutsch (Deutschland) und Englisch (USA) prüfen. Texte für Titel, Kurz- und Langbeschreibung liegen je Sprache im Ordner `listing`. Die Kurzbeschreibungen haben 72 und 75 Zeichen.
- [ ] Gemeinsames Symbol `icon.png` (512 × 512) und `feature.png` (1024 × 500) zuordnen. In jeder Sprache die sechs Telefonbilder unter `phone` und vier Uhrenbilder unter `wear` in Dateireihenfolge prüfen. Die Aufnahmen stammen aus der Flutter-Oberfläche mit Beispieldaten. [Google-Vorgaben für Bilder](https://support.google.com/googleplay/android-developer/answer/9866151?hl=de)
- [ ] Als Kategorie „Gesundheit & Fitness“ prüfen. Eine erreichbare Support-E-Mail des Herausgebers hinterlegen. Optional die [Projektseite](https://github.com/andi-0309/easy-hof) als Website verwenden. App-Preis und Länder bewusst festlegen. Bei der unabhängigen App keine offizielle Partnerschaft behaupten.
- [ ] Im Abschnitt „App-Inhalte“ den öffentlichen [Datenschutzhinweis](https://github.com/andi-0309/easy-hof/blob/main/PRIVACY.md) verlinken. Vorher Entwickler- und Kontaktangaben sowie öffentliche Erreichbarkeit ohne Anmeldung prüfen. Keine echten Trainingsdaten in öffentliche Supportanfragen aufnehmen.

## 2 · Erklärungen und Nachweise

- [ ] App-Zugriff ohne Konto. Hinweise für die Prüfung stehen unten. Werbung, Zielgruppe, Altersfreigabe, Länder, Händlerstatus und sonstige Kontofragen nach den tatsächlichen Gegebenheiten beantworten. Die vorgeschlagene Testgruppe besteht aus Erwachsenen.
- [ ] Unter [Gesundheits-Apps](https://support.google.com/googleplay/android-developer/answer/14738291?hl=de) Trainingsaufzeichnung, Atem- und Fokusfunktion sowie optionale Herzfrequenz berücksichtigen. Keine medizinischen Diagnosen oder Wirkversprechen. Der [Hinweis zur medizinischen Verwendung](https://support.google.com/googleplay/android-developer/answer/16679511?hl=en) steht in beiden Langbeschreibungen.
- [ ] Berechtigungen anhand der [Berechtigungsübersicht](https://github.com/andi-0309/easy-hof/blob/main/docs/play-health-permissions.md) erklären. Auf der Uhr je nach Android-Version BODY_SENSORS oder READ_HEART_RATE. Auf dem Telefon freiwilliger Export über WRITE_EXERCISE und WRITE_HEART_RATE. [Vorgaben für Gesundheitsdaten](https://support.google.com/googleplay/android-developer/answer/16558241?hl=de)
- [ ] Für [Datensicherheit](https://support.google.com/googleplay/android-developer/answer/10787469?hl=de) die folgenden Datenflüsse samt eingebundenen Diensten gegen den Release-Build prüfen. Die freiwillige Übertragung zwischen Geräten und den vom Nutzer ausgelösten Export gesondert bewerten. Eine pauschale Antwort allein wegen des fehlenden Entwickler-Servers wäre unzureichend.

| Funktion | Daten und Ziel |
| --- | --- |
| Lokaler Verlauf | Trainingsart, Dauer, Zeitpunkt, Einstellungen, optionale Temperatur, Haltezeiten und Pulswerte auf den Geräten |
| Wear OS | Abgleich mit der gekoppelten Uhr über den Wear OS Data Layer, optionaler Puls während einer aktiven Sitzung |
| Health Connect | Standardmäßig aus. Nach Freigabe Trainingszeiträume und vorhandene Pulswerte schreiben. Kein Lesen von Daten anderer Apps |
| Sicherung | Vom Nutzer ausgelöster JSON-Export an das selbst gewählte Ziel. Keine Testdateien mit persönlichen Daten teilen |
| Erinnerung | Lokale Benachrichtigung ohne Trainingswerte. Ausschalten und Verhalten nach Neustart prüfen |

### Vordergrunddienste und Ablauf für die geforderten Videos

Für die [Erklärung der Vordergrunddienste](https://support.google.com/googleplay/android-developer/answer/13392821?hl=de) die tatsächlichen Abläufe am Gerät aufzeichnen und für Prüfer erreichbare Videolinks angeben. Ohne private Benachrichtigungen oder persönliche Messwerte aufnehmen. Nur die Bedienung im Trockenen zeigen.

**specialUse · Kältetimer.** Der Nutzer startet und beendet eine zeitlich begrenzte Sitzung. Der Timer soll bei gesperrtem Display oder beim Wechsel in eine andere App weiterlaufen. Eine Unterbrechung kann die laufende Zeiterfassung und den Hinweis zum gewählten Ziel beeinträchtigen. Im Video „Kälte“ öffnen, Dusche wählen, Ziel setzen, starten, App verlassen, laufenden Dienst zeigen, zurückkehren und beenden. Den entsprechenden Ablauf auf der Uhr einschließlich Entsperren zeigen.

**health · Wear OS.** Die optionale Herzfrequenzmessung begleitet eine ausdrücklich gestartete Sitzung. Eine Unterbrechung erzeugt Lücken. Auf der Uhr eine Trainingseinheit mit Sensorfreigabe und das Beenden demonstrieren. Zusätzlich die Pulsübertragung über „Atmen“ auf der Uhr und den Sitzungsstart am gekoppelten Smartphone zeigen. Ohne aktive Atem- oder Kältesitzung findet keine kontinuierliche Messung statt.

### Review notes in English

Easy Hof requires no login. On the phone, open Today to configure breathing or Daily focus. Use Cold to set a shower timer and stop it without exposure to water. Open History to inspect the saved session. The user can decline optional notifications, heart rate access and Health Connect. On a paired Wear OS watch, open Shower or Ice bath to test the timer. To check breathing heart rate sharing, select Breathe on the watch and start a session on the phone. Testing navigation requires no breath holds or cold exposure.

## 3 · Vom Entwurf zum Test

1. Beide internen Entwürfe im jeweiligen Gerätetyp öffnen. Die Dateien in `notes` enthalten die sprachabhängigen Versionshinweise. Die Version 1.5.0, Länderverfügbarkeit und die ausgewählten Tester vor einer Testfreigabe prüfen. Vorhandene Bundles aus der Mediathek verwenden, identische Versionscodes nicht erneut hochladen.
2. Installation über Play auf Smartphone und Uhr, Update mit vorhandenen Daten, große Schrift, Offlinebetrieb, Sperren, Abbruch, Sync, abgelehnte Freigaben und Löschen prüfen. Bei einer Vorschauinstallation vorher Signatur, Paketname und Sicherung prüfen.
3. Für die geschlossene Runde [Testerplan](Tester.md) nutzen. Nur die in der Console bestätigten Testteilnahmen und echte Rückmeldungen zugrunde legen. Release-Hinweise und Formulare prüfen, bevor eine Änderung zur Prüfung gesendet wird.
4. Vor der Produktion in der [Veröffentlichungsübersicht](https://support.google.com/googleplay/android-developer/answer/9859751?hl=de) alle vorgemerkten Änderungen kontrollieren. Produktionszugriff, Freigabe des jeweiligen Gerätetyps, Testresultate, Blocker und letzte Rückmeldungen durchgehen. Die Produktionsfreigabe bleibt eine gesonderte Entscheidung.

## Technische Wiederholung

Der manuelle GitHub-Workflow „Prepare Easy Hof 1.5.0 listing“ verwendet die bestehende kurzlebige Google-Anmeldung. Ohne die Option zum Speichern verwirft er den temporären Edit nach der Prüfung. Er lässt Entwürfe und bereits vollständig ausgerollte interne Tests für Smartphone und Uhr zu. Andere Rollouts, fremde Bilder oder eine nicht unterstützte Standardsprache stoppen den Vorgang. Der Workflow ändert keine Test- oder Produktionsspur. Für das Speichern setzt er [changesNotSentForReview und ERROR_IF_IN_REVIEW](https://developers.google.com/android-publisher/api-ref/rest/v3/edits/commit). Bei fehlendem Recht zur Store-Pflege direkt die Console verwenden. Keine parallelen Änderungen am gleichen Eintrag durchführen.
