import SwiftUI
import UniformTypeIdentifiers

/// Beschreibung der REST-API (für den Dialog „Aufbau API“).
private let apiInfoText = """
  Kurz gesagt

  Mit dem Datenspeicher "Lokal auf diesem Gerät" bleibt alles auf diesem Gerät. Dann ist diese Seite nicht nötig.

  Mit dem Datenspeicher "Server" liegen Einträge, Fotos und Videos auf einem eigenen Server, damit mehrere Geräte dasselbe Tagebuch sehen. Dafür braucht der Server eine Schnittstelle (API), die die Aufrufe unten beantwortet. Diese Schnittstelle gehört nicht zur App, man richtet sie selbst ein.

  Eigenen Server einrichten

  Ein HelloBaby-Server ist deutlich aufwendiger als der Server eines einfachen Trackers: Er speichert Fotos und Videos, erzeugt Vorschaubilder und nimmt große Dateien in Stücken an.

  1. Man braucht einen Server oder Webspace mit HTTPS, PHP und einer MariaDB- oder MySQL-Datenbank. Dazu kommen genug Speicherplatz für Fotos und Videos und ein Programm, das Bilder verkleinert und aus Videos ein Standbild macht. Der Server der Entwickler nutzt dafür ffmpeg. Vorher prüfen, ob das eigene Hosting-Paket so ein Programm erlaubt.
  2. In der Datenbank zwei Tabellen anlegen, eine je Tagebuch. Die Spalten stehen unter "Aufbau der Datenbank".
  3. Einen Ordner anlegen, zum Beispiel https://example.org/hellobaby/, und darin den Unterordner api mit den Dateien stats.php, entries.php, favorite.php, gallery.php, media.php und thumb.php. Sie beantworten die Aufrufe unten. Diese Seite enthält alles, was ein Entwickler oder eine KI braucht, um die Dateien zu schreiben.
  4. Einen Ordner uploads für Fotos und Videos anlegen, in den der Server schreiben darf. Die App ruft Dateien nie direkt aus diesem Ordner ab, sondern immer über media.php und thumb.php.
  5. Einen langen, zufälligen API-Key festlegen. Der Server antwortet nur, wenn die Anfrage ihn im Header "X-API-Key" mitbringt, sonst mit dem Status 401.
  6. In der App den Datenspeicher "Server" und die Anmeldung "API-Key" wählen. Als Server-Adresse den Ordner ohne "/api" eintragen (https://example.org/hellobaby) und den Key hinterlegen. "/api/..." hängt die App selbst an.

  Für den Anfang genügen die Gruppen "Einträge" und "Medien". Upload in Stücken, Papierkorb und Verlauf kann ein eigener Server zunächst weglassen. Was die App dann tut, steht bei der jeweiligen Gruppe.

  Grundregeln

  • Alle Aufrufe liegen unter <Server-Adresse>/api/.
  • Antworten sind JSON. Ausnahme: media.php, thumb.php und die Papierkorb-Vorschau liefern Dateien.
  • Fehler kommen als {"error": "Text"} mit passendem HTTP-Status: 400 bei falscher Eingabe, 401 bei fehlendem oder falschem Key, 404, wenn es etwas nicht gibt. Den Text zeigt die App an.
  • Das Tagebuch steht im Parameter "diary": schwangerschaft oder entwicklung. Fehlt er, nimmt der Server der Entwickler schwangerschaft.
  • Ein Tag ist immer JJJJ-MM-TT, zum Beispiel 2026-06-10.

  Felder der Tagebücher

  • schwangerschaft: gewicht (kg), bauchumfang (cm), empfinden (Pflichtfeld), gelueste, sonstiges
  • entwicklung: gewicht (kg), groesse (cm), kopfumfang (cm), notiz (Pflichtfeld), sonstiges

  Alle Werte sind Text. Messwerte schickt die App so, wie sie eingetippt wurden, mit Komma oder Punkt (6,71 oder 6.71).

  So sieht ein Eintrag in den Antworten aus (hier Tagebuch entwicklung):

  {"id": 42, "kalender_datum": "2026-06-10", "bilder": "uploads/20260610_143000_ab12cd", "von_name": "Anna", "favorit": 0, "created_at": "2026-06-10 14:30:00", "gewicht": "6,71", "groesse": "62", "kopfumfang": "", "notiz": "Erstes Lachen", "sonstiges": ""}

  • "bilder" ist der Medienordner des Eintrags, leer ohne Medien. Er darf nicht mit "/" beginnen, sonst hält die App ihn für einen Ordner auf dem Gerät.
  • "von_name" ist die Person, die den Eintrag angelegt hat.
  • "favorit" ist 0 oder 1.
  • "created_at" ist der Zeitpunkt des Anlegens. Die App zeigt daraus die Uhrzeit.

  Diese Aufrufe braucht die App

  Einträge

  • GET <Server-Adresse>/api/stats.php?diary=entwicklung
    Füllt die Startseite.
    Antwort: {"first": "24.03.2026", "last": "10.06.2026", "random_date": "2026-05-02"}
    "first" und "last" sind der erste und der letzte Tag mit Eintrag. Die App versteht TT.MM.JJJJ und JJJJ-MM-TT. Aus "last" liest sie, welche Monate sie für die letzten Einträge abfragt. "random_date" ist ein zufälliger Tag mit Eintrag, für "Stöbern".
    Ohne Einträge liefert der Server der Entwickler in "first" und "last" den Text "Keine Einträge" und in "random_date" das heutige Datum.
    Die Android-App hängt beim Zufallstag "&exclude_date=2026-05-02" an. Diesen Tag soll der Server nicht noch einmal liefern, solange es mehrere Tage mit Einträgen gibt.

  • GET <Server-Adresse>/api/entries.php?date=2026-06-10&diary=entwicklung
    Einträge eines Tages, neueste zuerst.
    Antwort: eine Liste von Einträgen (Aufbau siehe oben). Gibt es keine, kommt [].

  • GET <Server-Adresse>/api/entries.php?year=2026&month=6&diary=entwicklung
    Einträge eines Monats, älteste zuerst.

  • GET <Server-Adresse>/api/entries.php?favorites=1&diary=entwicklung
    Alle Favoriten, neueste zuerst.

  • GET <Server-Adresse>/api/entries.php?images=1&diary=entwicklung
    Alle Einträge mit Medien, neueste zuerst. Jeder Eintrag hat hier zusätzlich "bilder_files", die Dateinamen im Medienordner: ["a1.jpg", "b2.mp4"].
    Bringt ein Eintrag "bilder_files" mit, zeigt die App Vorschaubilder direkt am Eintrag. Sonst zeigt sie "Fotos ansehen" und holt die Dateinamen über gallery.php.
    Fehlt jeder dieser Filter, antwortet der Server mit 400.

  • POST <Server-Adresse>/api/entries.php
    Legt einen Eintrag an. Die Angaben kommen als Formular: diary, kalender_datum, von_name und die Felder des Tagebuchs. Android sendet multipart/form-data, iOS application/x-www-form-urlencoded. Der Server muss beide Formen lesen.
    Pflicht sind kalender_datum und das Pflichtfeld des Tagebuchs. Fehlt etwas, kommt 400 mit {"error": "Required fields missing: notiz"}.
    Medien nennt die App im Feld "uploads[]" (siehe "Upload in Stücken") oder schickt sie als Dateien im Feld "images[]".
    Antwort: {"success": true, "id": 42}
    Uhrzeit und Nummer vergibt der Server.

  • DELETE <Server-Adresse>/api/entries.php?id=42&diary=entwicklung
    Löscht einen Eintrag samt Medien.
    Antwort: {"success": true}. Bei ungültiger Nummer kommt 400.
    Der Server der Entwickler löscht nicht sofort: Eintrag und Medien liegen 30 Tage im Papierkorb.

  • POST <Server-Adresse>/api/favorite.php
    Schaltet den Favoriten um.
    Body als JSON: {"id": 42, "diary": "entwicklung"}
    Antwort: {"success": true, "favorit": 1}. "favorit" ist der neue Wert. Gibt es den Eintrag nicht, kommt 404.

  Medien

  • GET <Server-Adresse>/api/gallery.php?folder=uploads/20260610_143000_ab12cd
    Dateien eines Medienordners.
    Antwort: {"files": ["a1.jpg", "b2.mp4"]}. Gibt es den Ordner nicht, kommt {"files": []}.
    Die App zeigt als Bild: jpg, jpeg, png, gif, webp. Als Video: mp4, mov, m4v, webm. Dateien, deren Name mit einem Punkt beginnt, blendet sie aus.

  • GET <Server-Adresse>/api/thumb.php?file=uploads/20260610_143000_ab12cd/a1.jpg&w=400
    Vorschaubild als JPEG, höchstens w Pixel breit. Bei Videos ein Standbild. Die App fragt immer w=400 an.

  • GET <Server-Adresse>/api/media.php?file=uploads/20260610_143000_ab12cd/b2.mp4
    Die Datei selbst, mit dem passenden Content-Type. Mit "&download=1" kommt sie als Download (Content-Disposition: attachment).
    Der Server der Entwickler beantwortet Teilabrufe (Header "Range", Antwort 206), damit Videos springen können, statt ganz zu laden.

  • Fehler von thumb.php und media.php kommen als kurzer Text, nicht als JSON: 400 bei ungültigem Pfad, 404, wenn es die Datei nicht gibt.

  Upload in Stücken

  Fotos und Videos schickt die App vor dem Eintrag, jede Datei einzeln und in Stücken. So kommen auch lange Videos an, wenn der Server oder ein Dienst davor die Größe oder die Dauer einer einzelnen Anfrage begrenzt.

  • POST <Server-Adresse>/api/entries.php?upload=init
    Meldet eine Datei an. Formularfelder: name (Dateiname) und size (Größe in Bytes).
    Antwort: {"upload_id": "0123456789abcdef0123456789abcdef", "chunk_size": 8388608, "received": 0, "size": 52428800}
    "chunk_size" ist die Stückgröße in Bytes, die die App verwenden soll. Sie hält sich daran, bleibt aber zwischen 256 KB und 64 MB.
    Der Server der Entwickler erlaubt die Endungen jpg, jpeg, png, gif, webp, heic, mov, mp4, m4v und webm, sonst kommt 415. Leere Datei: 422. Datei über 4 GB: 413. Zu wenig Speicherplatz: 507.

  • POST <Server-Adresse>/api/entries.php?upload=chunk&id=<upload_id>&offset=0
    Ein Stück der Datei als Inhalt der Anfrage (Content-Type application/octet-stream). "offset" ist die Stelle des ersten Bytes in der Datei.
    Antwort: {"received": 8388608, "size": 52428800, "complete": false, "bereit": false}
    Passt "offset" nicht zu dem, was der Server schon hat, antwortet er mit 409 und denselben Feldern. Die App macht dann bei "received" weiter.

  • GET <Server-Adresse>/api/entries.php?upload=status&id=<upload_id>
    Stand eines Uploads, dieselben Felder. "complete" heißt: Alle Bytes sind da. "bereit" heißt: Die Datei kann in einen Eintrag übernommen werden.
    Bei Videos (mov, mp4, m4v, webm) fragt die App alle zwei Sekunden nach, bis "bereit" wahr ist. Der Server der Entwickler wandelt Videos in dieser Zeit in MP4 (H.264) um. Ein Server, der nichts umwandelt, meldet "bereit" zusammen mit "complete".

  • Danach legt die App den Eintrag an (POST entries.php, siehe "Einträge") und nennt die Kennungen im Feld "uploads[]", einmal je Datei.
    Kommt dieselbe Anfrage ein zweites Mal, gibt der Server denselben Eintrag zurück und legt keinen zweiten an. Die App wiederholt die Anfrage nämlich, wenn die Verbindung abbricht.
    Der Server der Entwickler nimmt höchstens 50 Dateien je Eintrag an und räumt angemeldete Dateien weg, die 24 Stunden lang liegen bleiben.

  • Alle Fehler dieser Aufrufe tragen zusätzlich "upload_fehler": true. Beispiel: {"error": "Upload unbekannt oder abgelaufen.", "upload_fehler": true}

  • Weglassen: Antwortet der Server auf "upload=init" mit 400, 404 oder 405 und ohne "upload_fehler", schickt die App den Eintrag und alle Medien in einer einzigen Anfrage (POST entries.php als multipart/form-data, die Dateien im Feld "images[]"). Der Server muss dann so große Anfragen annehmen.

  Papierkorb

  Der Server der Entwickler hebt gelöschte Einträge samt Medien 30 Tage auf. Die App zeigt sie unter "Stöbern", für beide Tagebücher zusammen.

  • GET <Server-Adresse>/api/entries.php?papierkorb=liste
    Antwort: {"tage": 30, "eintraege": [...]}, zuletzt Gelöschtes zuerst. Ein Element der Liste:
    {"kennung": "20260610_143000_edata_42", "diary": "entwicklung", "diary_vorschlag": "entwicklung", "geloescht": "2026-06-10 14:30:00", "verfaellt": "2026-07-10", "tage_uebrig": 30, "wiederherstellbar": true, "medien": 2, "dateien": ["a1.jpg", "b2.mp4"], "bytes": 7340032, "eintrag": {...}}
    "kennung" gibt die App bei den folgenden Aufrufen zurück. "eintrag" ist der gelöschte Eintrag (Aufbau siehe oben). "dateien" sind die Namen der Fotos und Videos, "medien" ihre Anzahl, "bytes" der belegte Speicher.
    Steht in "diary" der Wert null, sind es Medien ohne Eintrag. Die App fragt dann nach dem Tagebuch und schlägt "diary_vorschlag" vor.

  • GET <Server-Adresse>/api/entries.php?papierkorb=vorschau&kennung=<kennung>&datei=a1.jpg&w=400
    Vorschaubild (JPEG) einer Datei im Papierkorb, bei Videos ein Standbild.

  • POST <Server-Adresse>/api/entries.php?papierkorb=wiederherstellen
    Holt Eintrag und Medien zurück. Formularfeld: kennung. Bei Medien ohne Eintrag schickt die App zusätzlich diary und von_name.
    Antwort: {"success": true, "id": 42, "diary": "entwicklung"}

  • POST <Server-Adresse>/api/entries.php?papierkorb=loeschen
    Entfernt Eintrag und Medien endgültig. Formularfeld: kennung.
    Antwort: {"success": true}

  • Alle Fehler dieser Aufrufe tragen zusätzlich "papierkorb_fehler": true. 404 heißt: Der Eintrag liegt nicht mehr im Papierkorb. 409 heißt: Das Wiederherstellen ist gescheitert.

  • Weglassen: Antwortet der Server auf "papierkorb=liste" mit einem Fehler ohne "papierkorb_fehler", meldet die App "Der Server kennt den Papierkorb noch nicht." Ein solcher Server löscht Einträge bei DELETE sofort.

  Verlauf

  • GET <Server-Adresse>/api/stats.php?verlauf=1j&diary=entwicklung
    Liefert die fertig gerechneten Diagramme für den Reiter "Verlauf". Zeiträume: 6m, 1j, alles. Bei einem anderen Wert kommt 400.
    Der Aufbau der Antwort steht im nächsten Abschnitt.

  • Weglassen: Kennt der Server diesen Aufruf nicht, zeigt nur der Reiter "Verlauf" einen Hinweis statt der Diagramme. Die anderen Reiter brauchen ihn nicht.

  Antwort des Verlauf-Abrufs

  Der Server rechnet alles aus, die App zeichnet nur. Beispiel, gekürzt:

  {"version": 1, "app": "hellobaby", "zeitraum": "1j", "zeitzone": "Europe/Berlin",
   "von": "2026-01-01", "bis": "2026-12-20", "buendel": "kein", "achse": [],
   "zusammenfassung": [{"name": "Gewicht zuletzt", "wert": 7.05, "einheit": "kg"}],
   "diagramme": [{"id": "gewicht", "art": "kurve", "achse": "zeit", "titel": "Gewicht", "einheit": "kg",
     "reihen": [{"id": "gewicht", "name": "Gewicht", "farbe": "data-1",
       "punkte": [{"t": "2026-06-24", "w": 6.71}, {"t": "2026-07-12", "w": 7.05}]}], "linie": null}]}

  • "version" ist immer 1. Bei einem anderen Wert zeichnet die App nichts und zeigt einen Hinweis.
  • "von" und "bis" sind der erste und der letzte Tag des Zeitraums. 6m sind 26 Kalenderwochen (Montag bis Sonntag) einschließlich der laufenden, 1j sind zwölf Kalendermonate einschließlich des laufenden. Beide enden heute. Bei alles reicht der Zeitraum vom ersten bis zum letzten Eintrag des Tagebuchs.
  • HelloBaby nutzt nur zeitgetreue Kurven. Deshalb ist "buendel" immer "kein" und "achse" leer.
  • "zusammenfassung" sind die Kennzahlen über den Diagrammen: je Messwert der letzte Wert im Zeitraum. Gibt es keinen, steht bei "wert" null.
  • Jedes Diagramm hat "id", "art", "titel" und "einheit". Bei einer zeitgetreuen Kurve steht "art": "kurve" und "achse": "zeit".
  • Jede Reihe hat "id", "name", "farbe" und "punkte". Ein Punkt ist ein Tag "t" (JJJJ-MM-TT) und ein Wert "w", die Punkte sind nach Tag aufsteigend sortiert. Die Abstände auf der Zeitachse entsprechen der echten Zeit zwischen "von" und "bis".
  • "farbe" ist ein Name von "data-1" bis "data-6", kein Farbwert.
  • Je Tag zählt der zuletzt eingetragene Wert. Leere Felder, 0 und Text, der keine Zahl ist, ergeben keinen Punkt.

  Der Server der Entwickler liefert je Messwert des Tagebuchs eine Kurve. Entwicklung: Gewicht (kg), Größe (cm), Kopfumfang (cm). Schwangerschaft: Gewicht (kg), Bauchumfang (cm). Die App zeichnet jedes Diagramm, das der Server schickt, in dessen Reihenfolge.

  Anmeldung

  • Die App sendet den Header "X-API-Key: <Key>" bei jedem Aufruf mit, sobald ein Key eingetragen ist. Das gilt auch für Bilder, Videos und Vorschaubilder. Ein eigener Server kann den Key also überall prüfen.
  • Anmeldung "API-Key": Der Key ist der einzige Schutz. Unbedingt HTTPS verwenden.
  • Anmeldung "Client-Zertifikat (mTLS)": Die App weist sich mit einem Client-Zertifikat aus (client.crt und client.key). Das Zertifikat prüft der Webserver, nicht die API. Der Key ist hier freiwillig. Der Server der Entwickler verlangt bei gültigem Zertifikat keinen.
  • Anmeldung "Cloudflare Access": zusätzlich die Header "CF-Access-Client-Id: <ID>" und "CF-Access-Client-Secret: <Secret>". Cloudflare prüft sie, bevor die Anfrage den Server erreicht. Die App sendet sie nur, wenn beide eingetragen sind. Ob dahinter noch ein Key nötig ist, bestimmt der eigene Server.
  • Fehlt die gültige Anmeldung, antwortet der Server mit 401 und {"error": "Unauthorized"}.
  """

/// Beschreibung der Ablage auf dem Gerät und auf einem eigenen Server (Dialog „Aufbau der Datenbank“).
private let dbInfoText = """
  Es gibt zwei Ablagen, je nach Datenspeicher: eine auf diesem Gerät und eine auf dem eigenen Server.

  Auf diesem Gerät (Datenspeicher "Lokal auf diesem Gerät")

  Die App speichert die Einträge in der Datenbank Documents/HelloBaby/hello_baby.sqlite, die Fotos und Videos daneben in Documents/HelloBaby/media/. Es findet keine Synchronisation statt. Die App legt Datenbank und Ordner selbst an, man muss nichts einrichten.

  Tabelle "entries":

  • id
    INTEGER, Primärschlüssel (Auto-Increment)

  • diary
    TEXT, welches Tagebuch: schwangerschaft oder entwicklung

  • kalender_datum
    TEXT, Tag des Eintrags als JJJJ-MM-TT

  • bilder
    TEXT, absoluter Pfad zum Medienordner des Eintrags (…/media/<tagebuch>_<id>). Leer, wenn der Eintrag keine Medien hat. Liegt der Ordner nach einer Wiederherstellung oder einem Update woanders, findet die App ihn anhand des Ordnernamens im aktuellen Ordner media.

  • von_name
    TEXT, wer den Eintrag angelegt hat

  • favorit
    INTEGER (0/1)

  • created_at
    TEXT, Zeitpunkt der Erfassung als ISO 8601 in der Ortszeit des Geräts

  • fields_json
    TEXT, die Felder des Tagebuchs als JSON-Objekt. So kommen neue Felder ohne Änderung der Tabelle dazu.

  Tabelle "remote_imports" (seit Schema-Version 2): Sie merkt sich je Server, welcher lokale Eintrag schon mit "Lokale Daten importieren" übertragen wurde (local_id, diary, server_base, remote_id, imported_at). Deshalb legt ein zweiter Import keine doppelten Einträge an.

  Beim lokalen Datenspeicher gibt es keinen Papierkorb: Ein gelöschter Eintrag ist sofort weg. Der Reiter "Verlauf" zeigt dort nur Beispieldaten.

  Auf dem eigenen Server (Datenspeicher "Server")

  Der Server legt die Einträge anders ab als das Gerät: eine Tabelle je Tagebuch, und jedes Feld des Tagebuchs ist eine eigene Spalte. Der Server der Entwickler nutzt MariaDB und nennt die Tabellen bdata (Schwangerschaft) und edata (Entwicklung). Die Namen sind frei wählbar, die App sieht nur die Antworten der API.

  Spalten beider Tabellen:

  • id
    ganze Zahl, Primärschlüssel, zählt automatisch hoch

  • kalender_datum
    Tag des Eintrags (JJJJ-MM-TT)

  • bilder
    Text, der Medienordner des Eintrags, zum Beispiel uploads/20260610_143000_ab12cd. Leer, wenn der Eintrag keine Medien hat.

  • von_name
    Text, wer den Eintrag angelegt hat

  • favorit
    0 oder 1, Vorgabe 0

  • created_at
    Zeitpunkt des Anlegens. Die Datenbank setzt ihn selbst (Vorgabe: aktuelle Zeit).

  Dazu kommen je Tagebuch die eigenen Felder, alle als Text:

  • Schwangerschaft: gewicht, bauchumfang, empfinden, gelueste, sonstiges
  • Entwicklung: gewicht, groesse, kopfumfang, notiz, sonstiges

  Auch die Messwerte sind Text, so wie sie eingetippt wurden (6,71 oder 6.71).

  Für MariaDB oder MySQL legen diese Befehle die beiden Tabellen an:

  CREATE TABLE bdata (
    id INT AUTO_INCREMENT PRIMARY KEY,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    kalender_datum DATE NOT NULL,
    von_name TEXT NOT NULL,
    bilder TEXT NOT NULL,
    favorit TINYINT(1) NOT NULL DEFAULT 0,
    gewicht TEXT NOT NULL,
    bauchumfang TEXT NOT NULL,
    empfinden TEXT NOT NULL,
    gelueste TEXT NOT NULL,
    sonstiges TEXT NULL
  ) CHARACTER SET utf8mb4;

  CREATE TABLE edata (
    id INT AUTO_INCREMENT PRIMARY KEY,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    kalender_datum DATE NOT NULL,
    von_name TEXT NOT NULL,
    bilder TEXT NOT NULL,
    favorit TINYINT(1) NOT NULL DEFAULT 0,
    gewicht TEXT NOT NULL,
    groesse TEXT NOT NULL,
    kopfumfang TEXT NOT NULL,
    notiz TEXT NOT NULL,
    sonstiges TEXT NULL
  ) CHARACTER SET utf8mb4;

  Felder ohne Angabe speichert der Server als leeren Text, nicht als NULL.

  Ordner auf dem Server:

  • uploads/<ordner>/
    Ein Ordner je Eintrag mit Medien. Sein Pfad steht in der Spalte bilder. Darin liegen die Fotos und Videos.
    Der Server der Entwickler legt dort zusätzlich ab: .thumbs (fertige Vorschaubilder), .orig (Originale umgewandelter Videos) und meta.json (Tag des Eintrags). Die App bekommt davon nichts zu sehen.

  • .chunks/<upload_id>/
    Dateien, die gerade in Stücken hochgeladen werden. Erst mit dem Eintrag wandern sie nach uploads.

  • .papierkorb/<kennung>/
    Gelöschte Einträge: die Zeile aus der Tabelle als Datei und der Medienordner. Nach 30 Tagen entfernt der Server sie endgültig.

  Welche Aufrufe der Server beantworten muss, steht unter "Aufbau der API".

  Sicherung & Gerätewechsel

  Datenbank und Medienordner liegen in Documents und werden vom iCloud-Backup \
  mitgesichert. Das ist Absicht: Fotos und Videos existieren nur hier, ein \
  Ausschluss würde sie beim Gerätewechsel verlieren.

  Der API-Key liegt dagegen nicht in den Einstellungen, sondern in der Keychain. \
  Er wandert beim Direkttransfer auf ein neues Gerät (Schnellstart) und im \
  verschlüsselten Backup über den Computer mit, lässt sich aus einem \
  iCloud-Backup aber nicht wiederherstellen. Nach einer Wiederherstellung aus \
  iCloud ist er einmal neu einzutragen.

  Ein selbst gewählter Zertifikats-Ordner wird als Lesezeichen gespeichert. Die \
  Leseberechtigung überlebt einen Gerätewechsel nicht – die App meldet das und \
  bittet darum, den Ordner erneut auszuwählen.

  Unabhängig davon lässt sich im Modus „Lokal“ jederzeit ein vollständiges \
  ZIP-Backup inklusive Medien sichern und wieder einspielen.
  """

struct SettingsView: View {

  @State private var mode = AppSettings.mode
  @State private var serverUrl = AppSettings.serverBase
  @State private var apiKey = AppSettings.apiKey
  @State private var cfClientId = AppSettings.cfAccessClientId
  @State private var cfClientSecret = AppSettings.cfAccessClientSecret
  @State private var appName = AppSettings.appName
  @State private var nutzer = AppSettings.users
  @State private var standardNutzer = AppSettings.defaultUser
  @State private var certsOk = false
  @State private var certLabel = ""

  @State private var personDialog = false
  @State private var neuerName = ""
  @State private var infoDialog = false
  @State private var dbDialog = false
  @State private var meldung: String?

  @State private var exportiert = false
  @State private var backupURL: URL?
  @State private var restoreNachfrage = false
  @State private var zeigeRestoreImporter = false
  @State private var restauriert = false

  @State private var zeigeOrdnerwahl = false
  @State private var importNachfrage = false
  @State private var importiert = false
  @State private var importStand = (0, 0)

  private let api = ApiClient.shared
  private let certSource = CertSource()

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        personenSektion
        titelSektion
        datenquelleSektion
        if mode == .local {
          backupSektion
        } else {
          serverSektion
          importSektion
        }
        erklaerungSektion
      }
      .padding(.horizontal, Mh.rand)
      .padding(.bottom, Mh.abstand8)
      .hbBreite()
    }
    .scrollDismissesKeyboard(.interactively)
    .background(Mh.bg.ignoresSafeArea())
    .navigationTitle("Einstellungen")
    .navigationBarTitleDisplayMode(.large)
    .task { pruefeZertifikate() }
    .alert("Person hinzufügen", isPresented: $personDialog) {
      TextField("Name", text: $neuerName)
      Button("Hinzufügen") { personHinzufuegen() }
      Button("Abbrechen", role: .cancel) { neuerName = "" }
    }
    .alert(
      "Hinweis",
      isPresented: .init(get: { meldung != nil }, set: { if !$0 { meldung = nil } })
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(meldung ?? "")
    }
    .alert("Backup wiederherstellen?", isPresented: $restoreNachfrage) {
      Button("Backup auswählen", role: .destructive) { zeigeRestoreImporter = true }
      Button("Abbrechen", role: .cancel) {}
    } message: {
      Text(
        "Alle derzeit lokal gespeicherten Einträge und Medien werden durch den "
          + "Inhalt des Backups ersetzt. Dieser Vorgang kann nicht rückgängig "
          + "gemacht werden.")
    }
    .alert("Lokale Daten importieren?", isPresented: $importNachfrage) {
      Button("Import starten") { lokalImportieren() }
      Button("Abbrechen", role: .cancel) {}
    } message: {
      Text(
        "Noch nicht übertragene lokale Einträge werden inklusive Medien und "
          + "Favoriten an die aktuell eingestellte API gesendet. Bereits für "
          + "diesen Server importierte Einträge werden übersprungen.")
    }
    .sheet(isPresented: $infoDialog) {
      HbTextBlatt(titel: "Aufbau der API", text: apiInfoText)
    }
    .sheet(isPresented: $dbDialog) {
      HbTextBlatt(titel: "Aufbau der Datenbank", text: dbInfoText)
    }
    .sheet(
      isPresented: .init(
        get: { backupURL != nil },
        set: {
          if !$0 {
            // Das ZIP hat das Teilen-Blatt hinter sich; es liegt sonst bis
            // zum nächsten Systemputz in tmp/ herum.
            if let backupURL { try? FileManager.default.removeItem(at: backupURL) }
            backupURL = nil
          }
        })
    ) {
      if let backupURL {
        TeilenBlatt(url: backupURL)
      }
    }
    .fileImporter(
      isPresented: $zeigeRestoreImporter,
      allowedContentTypes: [.zip]
    ) { ergebnis in
      if case .success(let url) = ergebnis {
        backupEinspielen(url)
      }
    }
    .fileImporter(
      isPresented: $zeigeOrdnerwahl,
      allowedContentTypes: [.folder]
    ) { ergebnis in
      if case .success(let url) = ergebnis {
        do {
          try certSource.uebernehmeOrdner(url: url)
        } catch {
          meldung = "Ordner konnte nicht übernommen werden: \(error.localizedDescription)"
        }
        pruefeZertifikate()
      }
    }
  }

  // MARK: - Sektionen

  private var personenSektion: some View {
    VStack(alignment: .leading, spacing: 0) {
      MhGruppenLabel("Personen")
      if nutzer.isEmpty {
        Text(
          "Noch keine Person angelegt. Lege mindestens eine an, dann kannst du "
            + "sie beim Eintrag auswählen."
        )
        .mhText(.small)
        .foregroundStyle(Mh.textSecondary)
        .padding(.bottom, Mh.abstand2)
      }
      ForEach(Array(nutzer.enumerated()), id: \.element) { index, name in
        if index > 0 { MhTrennlinie() }
        MhListenZeile(
          name,
          untertitel: name == standardNutzer ? "Wird beim Eintrag vorgewählt" : nil,
          symbol: "MhUser"
        ) {
          MhAuswahl("Standard", gewaehlt: name == standardNutzer) {
            standardNutzer = standardNutzer == name ? "" : name
            AppSettings.defaultUser = standardNutzer
          }
          MhSymbolButton("MhTrash", beschreibung: "\(name) entfernen") {
            entferne(name)
          }
          .padding(.trailing, -Mh.abstand3)
        }
      }
      Button {
        personDialog = true
      } label: {
        MhButtonInhalt("Person hinzufügen", symbol: "MhUserPlus", symbolGroesse: 18)
      }
      .buttonStyle(.mhZweit)
      .padding(.top, Mh.abstand2)
    }
  }

  private var titelSektion: some View {
    VStack(alignment: .leading, spacing: 0) {
      MhGruppenLabel("Name im Titel")
      MhFeld("Name", hinweis: "Die App heißt dann „Hello \(AppSettings.appName)!“.") {
        TextField(AppSettings.defaultAppName, text: $appName)
          .onChange(of: appName) { _, neu in AppSettings.appName = neu }
          .hbFeldRahmen()
      }
    }
  }

  private var datenquelleSektion: some View {
    VStack(alignment: .leading, spacing: 0) {
      MhGruppenLabel("Datenspeicher")
      auswahl(
        gewaehlt: mode == .local,
        titel: "Lokal auf diesem Gerät",
        untertitel: "SQLite-Datenbank und lokaler Medienordner"
      ) {
        mode = .local
        AppSettings.mode = .local
        api.reset()
      }
      MhTrennlinie()
      auswahl(
        gewaehlt: mode != .local,
        titel: "Server",
        untertitel: "API mit API-Key, Client-Zertifikat oder Cloudflare Service Token"
      ) {
        if mode == .local {
          mode = .apiKey
          AppSettings.mode = .apiKey
          api.reset()
        }
      }
    }
  }

  private var backupSektion: some View {
    VStack(alignment: .leading, spacing: Mh.abstand2) {
      MhGruppenLabel("Sicherung")
      Button {
        backupErstellen()
      } label: {
        HStack(spacing: Mh.abstand2) {
          if exportiert {
            ProgressView().controlSize(.small).tint(Mh.primary)
          } else {
            MhSymbol("MhSave", groesse: 18)
          }
          Text(exportiert ? "Backup wird erstellt …" : "Backup erstellen und teilen")
        }
      }
      .buttonStyle(MhZweitButtonStil(breit: true))
      .disabled(exportiert || restauriert)

      Button {
        restoreNachfrage = true
      } label: {
        HStack(spacing: Mh.abstand2) {
          if restauriert {
            ProgressView().controlSize(.small).tint(Mh.primary)
          } else {
            MhSymbol("MhUndo", groesse: 18)
          }
          Text(restauriert ? "Backup wird wiederhergestellt …" : "Backup wiederherstellen")
        }
      }
      .buttonStyle(MhZweitButtonStil(breit: true))
      .disabled(exportiert || restauriert)

      Text("Das Backup lässt sich zum Beispiel in iCloud Drive oder Google Drive ablegen.")
        .mhText(.small)
        .foregroundStyle(Mh.textSecondary)
    }
  }

  private var serverSektion: some View {
    VStack(alignment: .leading, spacing: 0) {
      MhGruppenLabel("Anmeldung")
      auswahl(
        gewaehlt: mode == .apiKey,
        titel: "API-Key",
        untertitel: "Empfohlen, Key als X-API-Key-Header"
      ) {
        mode = .apiKey
        AppSettings.mode = .apiKey
        api.reset()
      }
      MhTrennlinie()
      auswahl(
        gewaehlt: mode == .mtls,
        titel: "Client-Zertifikat (mTLS)",
        untertitel: "Anmeldung per client.crt und client.key"
      ) {
        mode = .mtls
        AppSettings.mode = .mtls
        api.reset()
        pruefeZertifikate()
      }
      MhTrennlinie()
      auswahl(
        gewaehlt: mode == .cloudflare,
        titel: "Cloudflare Access",
        untertitel: "Service Token, API-Key optional zusätzlich"
      ) {
        mode = .cloudflare
        AppSettings.mode = .cloudflare
        api.reset()
      }

      MhGruppenLabel("Server")
      VStack(alignment: .leading, spacing: Mh.abstand4) {
        MhFeld("Server-Adresse", hinweis: "Basis-URL ohne /api, z. B. https://baby.example.org") {
          TextField("https://baby.example.org", text: $serverUrl)
            .keyboardType(.URL)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .onChange(of: serverUrl) { _, neu in
              AppSettings.serverBase = neu
              api.reset()
            }
            .hbFeldRahmen()
        }

        if mode == .mtls {
          VStack(alignment: .leading, spacing: Mh.abstand2) {
            MhHinweis(
              certLabel,
              titel: certsOk ? "Zertifikate gefunden" : "Keine Zertifikate gefunden",
              art: certsOk ? .erfolg : .fehler)
            HbReihe(abstand: Mh.abstand2) {
              Button {
                zeigeOrdnerwahl = true
              } label: {
                MhButtonInhalt("Ordner wählen", symbol: "MhFolder", symbolGroesse: 18)
              }
              .buttonStyle(.mhZweit)
              Button {
                pruefeZertifikate()
                meldung = certsOk ? "Zertifikate gefunden." : "Keine Zertifikate gefunden."
              } label: {
                MhButtonInhalt("Erneut prüfen", symbol: "MhRefresh", symbolGroesse: 18)
              }
              .buttonStyle(.mhText)
            }
            Button("App-Ordner in der Dateien-App verwenden") {
              certSource.nutzeStandardOrdner()
              pruefeZertifikate()
            }
            .buttonStyle(.mhText)
          }
        }

        // Cloudflare Access prüft das Service Token am Rand und reicht die
        // Anfrage erst danach an den Server weiter. Beide Hälften sind nötig:
        // mit einer weist Cloudflare genauso ab wie ganz ohne.
        if mode == .cloudflare {
          MhFeld("Client-ID", hinweis: "Endet üblicherweise auf „.access“.") {
            SecureField("", text: $cfClientId)
              .textInputAutocapitalization(.never)
              .autocorrectionDisabled()
              .onChange(of: cfClientId) { _, neu in
                AppSettings.cfAccessClientId = neu
                api.reset()
              }
              .hbFeldRahmen()
              .accessibilityLabel("Client-ID")
          }
          MhFeld(
            "Client-Secret",
            hinweis: "Beide Teile des Service Tokens. Sie laufen ab, standardmäßig nach einem Jahr."
          ) {
            SecureField("", text: $cfClientSecret)
              .textInputAutocapitalization(.never)
              .autocorrectionDisabled()
              .onChange(of: cfClientSecret) { _, neu in
                AppSettings.cfAccessClientSecret = neu
                api.reset()
              }
              .hbFeldRahmen()
              .accessibilityLabel("Client-Secret")
          }
        }

        MhFeld("API-Key", zusatz: mode == .apiKey ? nil : "optional") {
          SecureField("", text: $apiKey)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .onChange(of: apiKey) { _, neu in
              AppSettings.apiKey = neu
              api.reset()
            }
            .hbFeldRahmen()
            .accessibilityLabel("API-Key")
        }
      }
    }
  }

  private var importSektion: some View {
    VStack(alignment: .leading, spacing: Mh.abstand2) {
      MhGruppenLabel("Übernahme")
      Button {
        importNachfrage = true
      } label: {
        HStack(spacing: Mh.abstand2) {
          if importiert {
            ProgressView().controlSize(.small).tint(Mh.primary)
          } else {
            MhSymbol("MhUpload", groesse: 18)
          }
          Text(
            importiert
              ? "Import \(importStand.0) / \(importStand.1) …"
              : "Lokale Daten importieren")
        }
      }
      .buttonStyle(MhZweitButtonStil(breit: true))
      .disabled(importiert)
      Text("Überträgt lokale Einträge einmalig zum eingestellten Server.")
        .mhText(.small)
        .foregroundStyle(Mh.textSecondary)
    }
  }

  private var erklaerungSektion: some View {
    VStack(alignment: .leading, spacing: 0) {
      MhGruppenLabel("Erklärung")
      if mode != .local {
        Button {
          infoDialog = true
        } label: {
          MhListenZeile("Aufbau der API", symbol: "MhCloud", pfeil: true)
        }
        .buttonStyle(.plain)
        MhTrennlinie()
      }
      Button {
        dbDialog = true
      } label: {
        MhListenZeile("Aufbau der Datenbank", symbol: "MhInfo", pfeil: true)
      }
      .buttonStyle(.plain)
    }
  }

  /// Auswahlzeile mit Optionsfeld: Titel, Nebentext, ganze Zeile tippbar.
  private func auswahl(
    gewaehlt: Bool, titel: String, untertitel: String, wirkung: @escaping () -> Void
  ) -> some View {
    Button(action: wirkung) {
      HStack(spacing: Mh.abstand3) {
        ZStack {
          Circle()
            .strokeBorder(gewaehlt ? Mh.primary : Mh.borderStrong, lineWidth: 1.5)
            .frame(width: 20, height: 20)
          if gewaehlt {
            Circle().fill(Mh.primary).frame(width: 10, height: 10)
          }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 2) {
          Text(titel)
            .font(.custom(MhSchrift.medium, size: 16, relativeTo: .body))
            .foregroundStyle(Mh.textStrong)
          Text(untertitel).mhText(.small).foregroundStyle(Mh.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .padding(.vertical, Mh.abstand3)
      .frame(minHeight: 56)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(gewaehlt ? [.isSelected] : [])
  }

  // MARK: - Aktionen

  private func personHinzufuegen() {
    let name = neuerName.trimmingCharacters(in: .whitespaces)
    neuerName = ""
    guard !name.isEmpty else { return }
    guard !nutzer.contains(where: { $0.lowercased() == name.lowercased() }) else {
      meldung = "„\(name)“ ist bereits angelegt."
      return
    }
    nutzer.append(name)
    AppSettings.users = nutzer
  }

  private func entferne(_ name: String) {
    nutzer.removeAll { $0 == name }
    AppSettings.users = nutzer
    if AppSettings.selectedUser == name { AppSettings.selectedUser = "" }
    if standardNutzer == name {
      standardNutzer = ""
      AppSettings.defaultUser = ""
    }
  }

  private func pruefeZertifikate() {
    // Nebenbei: legt die Hinweisdatei an, falls sie fehlt. Damit laesst sich
    // der App-Ordner in der Dateien-App auch ohne Neustart hervorholen.
    AppOrdner.sichtbarMachen()
    certsOk = certSource.sindVorhanden
    certLabel = certSource.locationLabel
  }

  private func backupErstellen() {
    exportiert = true
    Task {
      do {
        backupURL = try await BackupService().export()
      } catch {
        meldung = "Backup fehlgeschlagen: \(error.localizedDescription)"
      }
      exportiert = false
    }
  }

  private func backupEinspielen(_ url: URL) {
    restauriert = true
    Task {
      do {
        let anzahl = try await BackupService().restore(from: url)
        meldung = "\(anzahl) Einträge wurden wiederhergestellt."
      } catch {
        meldung = "Wiederherstellung fehlgeschlagen: \(error.localizedDescription)"
      }
      restauriert = false
    }
  }

  private func lokalImportieren() {
    importiert = true
    importStand = (0, 0)
    Task {
      do {
        AppSettings.serverBase = serverUrl
        AppSettings.apiKey = apiKey
        api.reset()
        let ergebnis = try await ImportService().importieren(
          api: api, server: AppSettings.serverBase
        ) { aktuell, gesamt in
          Task { @MainActor in importStand = (aktuell, gesamt) }
        }
        meldung =
          "\(ergebnis.imported) Einträge importiert, \(ergebnis.skipped) bereits vorhanden."
      } catch {
        meldung = "Import fehlgeschlagen: \(error.localizedDescription)"
      }
      importiert = false
    }
  }
}

/// Systemweites Teilen-Blatt für die Backup-Datei.
private struct TeilenBlatt: UIViewControllerRepresentable {
  let url: URL

  func makeUIViewController(context: Context) -> UIActivityViewController {
    UIActivityViewController(activityItems: [url], applicationActivities: nil)
  }

  func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
