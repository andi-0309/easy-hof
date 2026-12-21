# Datenschutzerklärung – Easy Hof

Stand: 2026-12-21

## 1. Geltungsbereich und Kontakt

Diese Erklärung beschreibt Easy Hof für Android und Wear OS mit dem Paketnamen io.github.andi_0309.easyhof. Entwickler und Datenschutzkontakt ist der Projektbetreuer andi-0309.

Kontakt für Datenschutzfragen: https://github.com/andi-0309/easy-hof/issues
GitHub-Anfragen sind öffentlich und benötigen ein GitHub-Konto. Für eine Anfrage sind keine Gesundheitsdaten erforderlich; für vertrauliche Anliegen kann dort zunächst ein privater Kontaktweg vereinbart werden.

## 2. Trainingsdaten auf deinen Geräten

Easy Hof verarbeitet die von dir gestarteten Atem- und Kältesitzungen sowie manuell nachgetragene Duschen und Eisbäder. Manuelle Einträge enthalten keine Pulsmessungen. Dazu gehören Art, Startzeit, Dauer, optionale Zielzeit und manuell eingegebene Wassertemperatur. Bei Atemübungen werden außerdem Runden, Atemzüge, Tempo und Atemhaltezeiten gespeichert. Technische Sitzungskennungen, Änderungszeitpunkte und die Herkunft Smartphone/Uhr dienen dem Abgleich der Einträge. Sprache, Ton ein oder aus, Vibration und Übungsparameter werden als Einstellungen gespeichert und vom Telefon an die gekoppelte Uhr übertragen.

Das Erscheinungsbild, die Art der akustischen Atembegleitung sowie der zuletzt bestätigte Vorsatz und sein Datum bleiben auf dem Telefon. Easy Hof zeigt den Vorsatz nur für den gewählten Tag an. Eine neue Auswahl ersetzt die vorherige. Die Fokusminute erzeugt keinen Trainingseintrag. Diese Einstellungen gelangen weder in die JSON-Sicherung noch auf die Uhr oder in Health Connect.

Die tägliche Erinnerung ist standardmäßig aus. Wenn du sie aktivierst, speichert das Telefon die gewählte Ortszeit und den nächsten Termin. Android kann die lokale Benachrichtigung mit deiner Freigabe anzeigen. Sie enthält keine Trainingswerte. Nach einem Neustart kann Easy Hof über RECEIVE_BOOT_COMPLETED die Erinnerung neu planen. Beim Ausschalten der Erinnerung löscht die App die gespeicherten Zeiten.

Es gibt kein Easy-Hof-Benutzerkonto. Die Trainingsfunktionen und eingebundenen Audiodateien und Schriften funktionieren offline. Der Entwickler betreibt keinen Server, der deine Trainings- oder Herzfrequenzdaten empfängt.

## 3. Optionale Herzfrequenz auf der Uhr

Nach deiner Freigabe liest die Wear-OS-App während eines von dir aktiv gestarteten Kältetrainings oder nach deiner Bestätigung auf der Uhr für ein Atemtraining am gekoppelten Telefon den Herzfrequenzsensor der Uhr aus. Der aktuelle Puls wird während der Sitzung angezeigt. Ein Vordergrunddienst hält das laufende Training aufrecht, auch wenn du die App-Ansicht verlässt. Die Sensorabfrage endet mit der Sitzung oder dem Ende des Trainingsdienstes. Es findet keine fortlaufende Pulserfassung außerhalb eines gestarteten Trainings statt.

Ab Version 1.3.1 wird die optionale Sensorfreigabe beim Trainingsstart auf der Uhr angefragt. Startest du dort Atmen vor der Telefonübung, bleibt die Uhr höchstens drei Minuten bereit; in dieser Wartezeit wird der Pulssensor nicht abgefragt. Die Messung beginnt erst mit der Atemeinheit am Telefon.

Gespeichert werden statistische Sitzungswerte: Minimum, Maximum sowie Anzahl und Summe der berücksichtigten Messwerte zur Berechnung des Durchschnitts. Ab Version 1.2.0 wird bei neuen Aufzeichnungen zusätzlich ein Pulsverlauf mit höchstens einem Messpunkt je fünf Sekunden gespeichert. Jeder Messpunkt enthält die seit Sitzungsbeginn verstrichene Zeit und den Pulswert. Maximal 1.441 Punkte pro Sitzung halten Speicherung und Geräteabgleich begrenzt. Fehlende Messungen werden nicht ergänzt. Ältere Sitzungen und manuelle Einträge haben keinen nachträglich rekonstruierten Pulsverlauf. Die Werte dienen deiner persönlichen Trainingsübersicht, nicht der medizinischen Diagnose, Behandlung oder Alarmierung.

Auf Uhren bis Android 15 (API 35) wird BODY_SENSORS verwendet; ab Android 16 (API 36) READ_HEART_RATE. Die Berechtigung ist optional. Du kannst sie verweigern oder in den Systemeinstellungen widerrufen und das Training ohne Pulswerte fortsetzen. Auf dem Smartphone fordert Easy Hof diese Sensorberechtigungen nicht an.

## 4. Synchronisierung zwischen Smartphone und Uhr

Beim Atemtraining überträgt das Telefon Sitzungskennung, Startzeit, aktive Übungszeit, Pause-/Endestatus, Sprache und Übertragungszeitpunkt an die Uhr. Nach deiner Bestätigung sendet die Uhr aktuelle Pulswerte, Pulsverlauf und Zusammenfassung an das Telefon. Messpunkte werden auf die aktive Übungszeit bezogen; Pausen und Verbindungslücken werden nicht mit erfundenen Werten gefüllt. Nach 90 Sekunden ohne Aktualisierung vom Telefon endet die Sensoraufnahme. Diese Informationen werden nur zwischen deinen gekoppelten Geräten verarbeitet.

Gespeicherte Sitzungen einschließlich vorhandener Herzfrequenz-Zusammenfassungen, Pulsverläufe und Löschmarkierungen werden über die Wear OS Data Layer der Google Play-Dienste mit der Easy-Hof-App auf deinen gekoppelten Geräten abgeglichen. Eine Übertragung kann später erfolgen, sobald wieder eine Verbindung besteht. Die Sitzungs-Synchronisierung ist Bestandteil der App und wird bei verfügbarer Verbindung automatisch angestoßen; es gibt derzeit keinen separaten Sync-Ausschalter.

Für den Geräteabgleich werden Google Play-Dienste verwendet. Transport und technische Verarbeitung durch diese Plattformdienste richten sich auch nach deren Bedingungen und deinen Geräteeinstellungen. Die App sendet diese Daten nicht an einen vom Easy-Hof-Entwickler betriebenen Dienst. Informationen zu Google: https://policies.google.com/privacy

## 5. Speicherung, Export und Löschen

Sitzungen und Einstellungen liegen im privaten App-Speicher des jeweiligen Geräts. Sie bleiben dort, bis du sie löschst oder die App-Daten entfernst; eine automatische zeitliche Löschung ist nicht eingerichtet. Die App deaktiviert die Android-Cloud-Sicherung und den automatischen App-Datentransfer in ihrer Sicherungskonfiguration.

Auf dem Smartphone kannst du den Verlauf auf eigenen Wunsch als JSON-Datei exportieren oder eine solche Sicherung importieren. Die Exportdatei kann Trainings- und Herzfrequenzwerte enthalten und erhält von Easy Hof keine zusätzliche Dateiverschlüsselung. Du wählst den Speicherort über Android; ein ausgewählter Cloud-Dateianbieter kann die Datei nach seinen eigenen Regeln übertragen und speichern. Der Entwickler erhält die Exportdatei nicht automatisch.

Beim Löschen einer Sitzung werden deren Trainings- und Pulswerte im App-Verlauf durch eine technische Löschmarkierung ersetzt. Kennung und Löschzeitpunkt können verbleiben, damit ein älterer Eintrag auf einem anderen Gerät nicht erneut importiert wird. Für das Löschen synchronisierter Einheiten lass deine Geräte nach der Löschung wieder synchronisieren. Kopien auf noch nicht verbundenen Geräten oder in exportierten Dateien bleiben bis zu ihrer jeweiligen Löschung bestehen. Das Entfernen lokaler App-Daten löscht nicht automatisch separat gespeicherte Sicherungen oder die Kopie auf einem anderen Gerät.

## 6. Werbung, Analysen und externe Dienste

Easy Hof enthält keine Werbung und keine eigenen Analyse- oder Crash-Tracking-SDKs. Trainings- und Herzfrequenzdaten werden vom Entwickler nicht zu Werbezwecken verwendet oder verkauft.

Google Play, Google Play-Dienste und Android/Wear OS können unabhängig davon technische Betriebs- und Diagnosedaten nach ihren eigenen Einstellungen und Datenschutzhinweisen verarbeiten und etwa Fehlerberichte über Google Play bereitstellen. Wenn du den Store-Link in Easy Hof öffnest, wird der Google Play Store beziehungsweise dein Browser aufgerufen. Es werden dabei keine Sitzungsdaten als URL-Parameter übergeben.

Diese öffentliche Erklärung und der Quellcode werden auf GitHub gehostet. Beim Aufruf der GitHub-Seite verarbeitet GitHub technische Zugriffsdaten nach seinen eigenen Datenschutzhinweisen: https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement . Die in der App enthaltene Kopie dieser Erklärung kann offline gelesen werden.

## 7. Deine Kontrolle und Änderungen

Du entscheidest, wann du ein Training startest und ob du die Herzfrequenzberechtigung erteilst. Du kannst Berechtigungen in den Systemeinstellungen verwalten sowie Einheiten in der App löschen und den Verlauf exportieren. Fragen zu dieser Erklärung oder zur Datenverarbeitung kannst du über den oben angegebenen Kontaktweg stellen.

Bei Änderungen der Datenverarbeitung wird diese Erklärung aktualisiert. Die veröffentlichte Onlinefassung gilt für den dort beschriebenen Versionsstand; die App enthält die zu ihrem Build gehörende Offlinefassung.

## 8. Optionales Health-Connect-Archiv ab Version 1.4.0

Die Uhr verwendet Health Services zur Pulsmessung während aktiver Trainings. Laufende Kälteeinheiten können ebenfalls Live-Pulswerte mit dem Telefon austauschen. Bei verfügbarer Verbindung und geöffneter Uhren-App kann die Messung für eine laufende Telefon-Einheit automatisch fortgesetzt werden, sofern du die Sensorberechtigung bereits erteilt hast. Für neue Pulsverläufe werden zusätzlich die tatsächlichen Messzeitpunkte gespeichert.

Health Connect am Telefon ist standardmäßig ausgeschaltet. Erst nach deiner Aktivierung in den Einstellungen und Freigabe von WRITE_EXERCISE und WRITE_HEART_RATE schreibt Easy Hof Trainingszeiträume und vorhandene Pulsmessungen in Health Connect. Es werden keine Daten anderer Apps gelesen. Wassertemperatur und Atemhaltezeiten verbleiben in der lokalen Historie. Ältere Atemeinheiten ohne zuverlässigen Endzeitpunkt werden nicht exportiert; fehlende Pulswerte werden nicht rekonstruiert. Die lokale Historie bleibt auch ohne Health Connect verfügbar.

Neue und geänderte Einheiten werden bei geöffneter App beziehungsweise nach dem Geräteabgleich übertragen. Das Löschen einer Einheit entfernt bei aktiver Verbindung zum Archiv auch ihre von Easy Hof geschriebenen Health-Connect-Daten; fehlgeschlagene Übertragungen werden beim nächsten Abgleich erneut versucht. Nach dem Trennen bleiben bestehende Kopien in Health Connect erhalten. Du kannst sie dort löschen oder die Verbindung erneut aktivieren, um ausstehende Löschungen abzugleichen. Andere Apps mit deiner Health-Connect-Freigabe können auf die dort gespeicherten Daten zugreifen. Easy Hof benötigt dafür kein Cloud-Konto und überträgt keine Daten an einen Entwickler-Server.


---

# Privacy policy – Easy Hof

Last updated: 2026-12-21

## 1. Scope and contact

This policy describes Easy Hof for Android and Wear OS, package io.github.andi_0309.easyhof. The developer and privacy contact is project maintainer andi-0309.

Contact for privacy enquiries: https://github.com/andi-0309/easy-hof/issues
GitHub issues are public and require a GitHub account. Health information is not required for an enquiry; a private contact channel can first be arranged there for confidential matters.

## 2. Training data on your devices

Easy Hof processes the breathing and cold sessions you start, as well as showers and ice baths you add manually. Manual entries do not contain heart-rate readings. This includes session type, start time, duration, optional target time and manually entered water temperature. Breathing sessions also store rounds, breaths, pace and breath-hold durations. Technical session identifiers, update timestamps and phone/watch origin support synchronization. Language, the audio on/off switch, haptics and exercise parameters are saved as settings and transferred from your phone to your paired watch.

The appearance setting, the choice of rhythm audio, the last confirmed focus intention and its date stay on your phone. Easy Hof shows the intention only on the chosen day. A new selection replaces the previous one. The focus minute does not create a training record. These settings are excluded from JSON backups, watch sync and Health Connect.

Daily reminders are off by default. If enabled, your phone stores the chosen local time and the next scheduled reminder. With your permission, Android can display a local notification without any training values. Easy Hof can use RECEIVE_BOOT_COMPLETED to reschedule it after a reboot. Turning off reminders removes the stored times.

There is no Easy Hof user account. Training functions, bundled audio and fonts work offline. The developer does not operate a server that receives your training or heart-rate data.

## 3. Optional heart rate on the watch

From version 1.3.1 optional sensor access is requested when starting training on the watch. It can wait up to three minutes for the phone breathing exercise without reading the heart-rate sensor. Measurement begins only with the phone exercise.

With your permission, the Wear OS app reads the watch heart-rate sensor during a cold session you actively start, or after you confirm on the watch for a breathing session on your paired phone. The current heart rate is displayed during the session. A foreground service keeps the active training running when you leave the app view. Sensor access ends with the session or training service. There is no ongoing heart-rate collection outside an actively started training session.

Stored session statistics comprise minimum, maximum, and the count and sum of accepted measurements used to calculate the average. From version 1.2.0, new recordings also store a heart-rate trace with at most one sample every five seconds. Each sample contains elapsed time from session start and the heart-rate value. Storage is limited to 1,441 samples per session. Missing readings are not filled in. Older sessions and manual entries do not have reconstructed heart-rate traces. Values support your personal training overview, not medical diagnosis, treatment or alerts.

Watches through Android 15 (API 35) use BODY_SENSORS; Android 16 (API 36) and later use READ_HEART_RATE. Permission is optional. You can decline or revoke it in system settings and continue training without heart-rate values. The phone app does not request these sensor permissions.

## 4. Phone and watch synchronization

For breathing, your phone sends the session identifier, start time, active exercise time, pause/end status, language and transmission timestamp to your watch. After your confirmation, the watch sends current heart rate, trace and summary to your phone. Samples follow the active exercise timeline; pauses and connection gaps are not filled with invented readings. Sensor recording ends after 90 seconds without phone updates. These details are processed only between your paired devices.

Stored sessions, including available heart-rate summaries, heart-rate traces and deletion markers, are synchronized with Easy Hof on your paired devices through the Google Play services Wear OS Data Layer. Transfer may occur later when connectivity returns. Session synchronization is part of the app and is triggered automatically when a connection is available; there is currently no separate switch to disable sync.

Device synchronization uses Google Play services. Transport and technical processing by platform services are also governed by their terms and your device settings. The app does not send these records to a service operated by the Easy Hof developer. Google privacy information: https://policies.google.com/privacy

## 5. Storage, export and deletion

Sessions and settings are stored in each device’s private app storage until you delete them or remove app data. There is no automatic age-based deletion. The app disables Android cloud backup and automatic app-data transfer in its backup configuration.

On the phone, you can explicitly export history to a JSON file or import such a backup. The exported file can contain training and heart-rate data and is not additionally encrypted by Easy Hof. You choose its location through Android; a cloud document provider you select may transfer and retain it under its own rules. The developer does not automatically receive the export.

Deleting a session replaces its training and heart-rate contents in the app history with a technical deletion marker. Its identifier and deletion timestamp may remain to prevent reimporting an older copy from another device. Let your devices synchronize after deleting synchronized sessions. Copies on disconnected devices or in exported files remain until individually deleted. Removing local app data does not automatically delete separate backup files or copies on another device.

## 6. Advertising, analytics and external services

Easy Hof has no advertising or dedicated analytics/crash-tracking SDKs. The developer does not use training or heart-rate data for advertising or sell it.

Google Play, Google Play services and Android/Wear OS may independently process technical operational and diagnostic data under their own settings and privacy notices, and may provide diagnostics through Google Play. Opening the store link launches Google Play or your browser without adding session data to the URL.

This public policy and source code are hosted on GitHub. Visiting the GitHub page allows GitHub to process technical access data under its own privacy statement: https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement . The copy bundled with the app can be read offline.

## 7. Your controls and policy updates

You choose when to start training and whether to grant heart-rate permission. Manage permissions in system settings, delete sessions in the app and export history. Use the contact above for privacy questions.

This policy is updated when data processing changes. The online policy describes the version indicated there; each app build includes its corresponding offline copy.

## 8. Optional Health Connect archive from version 1.4.0

The watch uses Health Services to measure heart rate during active training. Live cold sessions can also exchange heart-rate data with the phone. With connectivity and the watch app open, recording for an active phone session can resume automatically if sensor permission is already granted. New traces additionally store actual measurement timestamps.

Health Connect on the phone is off by default. Only after you enable it in settings and grant WRITE_EXERCISE and WRITE_HEART_RATE does Easy Hof write training intervals and available pulse samples to Health Connect. It does not read other apps’ records. Water temperature and breath-hold times remain in local history. Older breathing sessions without a reliable end timestamp are not exported; missing pulse data is not reconstructed. Local history remains available without Health Connect.

New and updated sessions are transferred while the app is open or following device synchronization. Deleting a session also deletes its Easy Hof records in Health Connect while archive integration is enabled; failed transfers are retried at the next sync. Disconnecting leaves existing Health Connect copies in place. Delete them there, or reconnect to process pending deletions. Other apps you authorize in Health Connect can access the archived data. Easy Hof requires no cloud account and sends no data to a developer server.


---
