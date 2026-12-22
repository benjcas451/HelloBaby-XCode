# HelloBaby! – iOS (nativ)

Natives iOS-Pendant der früheren Flutter-App **HelloBaby!** – ein
Schwangerschafts- und Entwicklungstagebuch mit Fotos/Videos, wahlweise
komplett lokal oder gegen eine eigene Server-API.

- **Sprache/UI:** Swift, SwiftUI mit dem Familien-Designsystem „Minze & Honig 2.0“ (Schrift Figtree, eigene Liniensymbole)
- **Bundle-ID:** `ch.tschir.HelloBaby` (identisch zur Flutter-App → Installation ist ein Update)
- **Version:** 3.5.2, `CURRENT_PROJECT_VERSION` lokal 109, in CI `100 + run_number`
- **Deployment-Target:** iOS 17

## Funktionsumfang

- Zwei Tagebücher (Schwangerschaft/Entwicklung) mit dynamischen Feldern
- Hauptansicht wie im Web: Reiter Start, Tag, Monat, Favoriten, Galerie,
  Verlauf; Start zeigt die letzten Einträge und „Stöbern“ (zufälliger Tag,
  alle Bilder, Favoriten, Papierkorb)
- Verlauf: Messwerte des Tagebuchs als Kurven über 6 Monate, 1 Jahr oder alles
- Eintrag erstellen mit Fotos/Videos (Fotomediathek, Kamera), Upload-Fortschritt
- Datenquellen: lokal (SQLite + Medienordner) oder Server-API
  (API-Key, mTLS-Client-Zertifikat oder Cloudflare Service Token;
  Zertifikats-Ordner wahlweise der App-Ordner in der Dateien-App oder ein
  frei gewählter Ordner per security-scoped Bookmark)
- ZIP-Backup/-Wiederherstellung (Format kompatibel zur Flutter-App;
  geschrieben als STORE, gelesen werden STORE und DEFLATE)
- Einmaliger Import lokaler Einträge zur Server-API (mit Duplikatschutz)

## Gestaltung

Die Oberfläche folgt dem Designsystem „Minze & Honig 2.0“ (eigenes Repo
`DesignGuide`) und fühlt sich an wie das HelloBaby im Web: Farbe als Signal
statt Fläche, genau eine Hauptaktion je Ansicht, Haarlinien statt Schatten,
Hell und Dunkel folgen dem System. iOS-Eigenheiten bleiben, wo sie der
Bedienung helfen: Navigation mit Zurück-Geste, große Titel auf Unterseiten,
Blätter für Datumswahl und Erklärungen, Ziehen zum Aktualisieren.

- `MhTheme.swift`: Rollen-Tokens hell/dunkel (aus `design-tokens.json`) als
  dynamische Farben, Typo-Skala mit Dynamic Type (`.mhText(.h1)` …), Radien,
  Abstände; `MhDarstellung.einrichten()` passt Navigationsleiste und
  Segmente beim Start an.
- `MhBausteine.swift`: gemeinsame Bausteine (Kopf, Button-Stile, Segmente,
  Reiter, Auswahl, Karte, Listenzeile, Marke, Hinweis, Leerzustand, Feld).
- `MhVerlauf.swift`, `MhDiagramm.swift`: Bausteine der Ansicht „Verlauf“
  (Modell des Verlauf-Vertrags, Leser, Maße, Speicher, Lader; Zeichnung mit
  Swift Charts), unverändert aus dem Guide-Bausatz – siehe „Ansicht ‚Verlauf‘“.
- `Bausteine.swift`: App-eigene Teile (Datumsformate, Toast „Eintrag
  gespeichert“, Blätterzeile, Feldrahmen, Zustands-Ansichten).
- `Fonts/Figtree-*.ttf`: Figtree 400/500/600, eingetragen unter `UIAppFonts`
  in `AppInfo.plist`; Lizenz in `licenses/Figtree-OFL.txt`.
- `Assets.xcassets/Mh*.imageset`: Liniensymbole (24er-Raster, Strich 1,5) als
  Vektor-Vorlagen, eingefärbt über die Vordergrundfarbe.
- `AccentColor`: die Hauptaktion (Minze-700, im Dunkeln Minze-400). Das
  App-Icon bleibt unverändert.

**Bildschirmfotos:** Der Workflow `screenshots.yml` (bei jedem Push auf
`claude/**` und manuell) fotografiert die wichtigsten Ansichten im
iOS-Simulator, hell und dunkel, mit normaler und großer Schrift, und legt sie
als Artefakt `bildschirmfotos` ab. Die Daten dafür sind erfunden: Mit dem
Launch-Argument `-MhBildschirmfotos 1` legt `Bildschirmfotodaten.swift` im
lokalen Modus und nur bei leerer Datenbank ein paar Einträge mit erzeugten
Bildern an; Name im Titel und Personen kommen als Launch-Argumente und werden
nicht gespeichert. Der Reiter „Verlauf“ zeigt dabei die mitgelieferten
Beispielantworten; weitere Zustände (leer, anderes Format, Stand ohne
Verbindung, Fehler) reicht der UI-Test als erfundene Antworten über die
Umgebung herein (`MH_VERLAUF_…`, nur im Debug-Build).

## Datenübernahme von der Flutter-App

Beim ersten Start werden vorhandene Flutter-Daten übernommen:

- **SQLite:** dieselbe Datei `Documents/HelloBaby/hello_baby.sqlite`
  (Schema v2 inkl. `remote_imports`) wird direkt weiterverwendet, ebenso
  der Medienordner `Documents/HelloBaby/media/`.
- **Medienpfade heilen:** Die Spalte `bilder` enthält absolute Pfade.
  Der Data-Container bekommt bei App-Updates eine neue UUID, deshalb wird
  der Pfad beim Lesen anhand des Ordnernamens auf den aktuellen Container
  umgebogen (im Simulator-Update-Test nachgewiesen).
- **Einstellungen:** Flutters shared_preferences schreibt auf iOS in
  dieselben UserDefaults, nur mit Präfix `flutter.`. Die Werte werden
  einmalig kopiert (Marker `migriert_von_flutter`); String-Listen liegen
  auf iOS als natives Array. Auch das gespeicherte Zertifikats-Bookmark
  (`cert_folder_bookmark_ios`/`cert_folder_label_ios`) wird übernommen.

## REST-API & Datenmodell

Basis-URL konfiguriert der Nutzer in den Einstellungen; die Endpunkte liegen
darunter im Pfad `/api`.
Antworten sind JSON, Fehler kommen als `{"error": "…"}` mit passendem HTTP-Status. Ausnahme: `thumb.php`,
`media.php` und die Papierkorb-Vorschau liefern Dateien, ihre Fehler kommen als kurzer Text.

| Endpunkt | Zweck |
|---|---|
| `GET /api/stats.php?diary=<id>` | erster/letzter Eintrag und zufälliges Datum: `{"first": "24.03.2026", "last": "10.06.2026", "random_date": "2026-05-02"}`; optional `&exclude_date=YYYY-MM-DD` (sendet nur die Android-App) |
| `GET /api/stats.php?verlauf=6m\|1j\|alles&diary=<id>` | fertig gerechnete Antwort für den Reiter „Verlauf“ (Verlauf-Vertrag Version 1): Kennzahlen und je Messfeld eine zeitgetreue Kurve |
| `GET /api/entries.php?date=YYYY-MM-DD&diary=<id>` | Einträge eines Tages (ebenso `?year=&month=`, `?favorites=1`, `?images=1`) |
| `POST /api/entries.php?upload=init` | Medium anmelden (`name`, `size`) → `upload_id`, `chunk_size` |
| `POST /api/entries.php?upload=chunk&id=…&offset=…` | ein Stück als Roh-Body (`application/octet-stream`) |
| `GET /api/entries.php?upload=status&id=…` | Stand eines Uploads: `received`, `complete`, `bereit` |
| `POST /api/entries.php` | Eintrag anlegen: Felder je Tagebuch + `kalender_datum`, `von_name`, `diary`, Medien als `uploads[]` (Kennungen der fertigen Uploads); Antwort `{"success": true, "id": 42}` |
| `DELETE /api/entries.php?id=<id>&diary=<id>` | Eintrag löschen – der Server legt ihn samt Medien 30 Tage in den Papierkorb |
| `GET /api/entries.php?papierkorb=liste` | Papierkorb: gelöschte Einträge beider Tagebücher |
| `POST /api/entries.php?papierkorb=wiederherstellen` | Eintrag samt Medien zurückholen (`kennung`) |
| `POST /api/entries.php?papierkorb=loeschen` | Eintrag endgültig entfernen (`kennung`) |
| `POST /api/favorite.php` | Favorit umschalten, Body `{"id":…, "diary":"…"}` |
| `GET /api/gallery.php?folder=uploads/<ordner>` | Dateien einer Galerie |
| `GET /api/entries.php?papierkorb=vorschau&kennung=…&datei=…&w=400` | Vorschaubild (JPEG) einer Datei im Papierkorb |
| `GET /api/thumb.php?file=uploads/<ordner>/<datei>&w=400` | Vorschaubild bzw. Video-Standbild als JPEG |
| `GET /api/media.php?file=uploads/<ordner>/<datei>` | die Datei selbst; `&download=1` liefert sie als Download |

Vorschaubilder und Video-Poster liefert `/api/thumb.php`, die Medien selbst
`/api/media.php?file=…` (`&download=1` erzwingt den Download).

### Medien in Stücken (seit 3.2.0)

Vor dem Server steht Cloudflare, das im Free-Tarif jede Anfrage auf 100 MB
begrenzt und nach 100 Sekunden ohne Antwort abbricht. Ein längeres Video
passt damit weder in eine einzelne Anfrage, noch darf seine Umwandlung
(ffmpeg) in der Anfrage laufen, die den Eintrag anlegt. `ApiClient` lädt
deshalb jede Datei einzeln hoch, bevor der Eintrag entsteht
(`ladeInStuecken`):

1. **Anmelden** — `?upload=init` mit Name und Größe. Der Server antwortet mit
   der Kennung und der Stückgröße (derzeit 8 MiB); die App richtet sich nach
   dem Server, nicht nach einem eigenen Wert.
2. **Stücke senden** — der Reihe nach, jeweils mit dem Offset des ersten
   Bytes. Passt der Offset nicht zum Stand des Servers, kommt `409` samt
   `received` zurück. So setzt die App nach einem Abbruch dort fort, wo der
   Server wirklich steht, statt von vorn zu beginnen; ob ein Stück noch
   ankam, fragt sie über `?upload=status` ab.
3. **Auf Videos warten** — nach dem letzten Stück wandelt der Server ein
   Video im Hintergrund um. Die App fragt den Stand alle zwei Sekunden ab,
   bis `bereit` wahr ist; die Oberfläche zeigt so lange „Medien werden
   verarbeitet…“.
4. **Eintrag anlegen** — eine kleine Anfrage mit den Feldern und `uploads[]`.

Schritt 4 ist wiederholbar: Der Server merkt sich, in welchen Eintrag ein
Upload eingegangen ist, und liefert bei derselben Anfrage denselben Eintrag
zurück. Die App wiederholt sie deshalb bei einem Verbindungsfehler selbst.

Kennt der Server das Verfahren nicht (älterer Stand), fällt die App auf die
eine multipart-Anfrage mit `images[]` zurück (`ladeHochKlassisch`). Erkennbar
ist das an der Antwort auf die erste Anmeldung: `400`, `404` oder `405` ohne
das Feld `upload_fehler`, das der neue Server jeder Ablehnung mitgibt.

### Papierkorb (seit 3.3.0)

Der Server löscht einen Eintrag nicht sofort: Zeile und Medien liegen 30 Tage
in einem Papierkorb und verschwinden erst danach endgültig. Die App zeigt ihn
auf dem Startbildschirm unter „Stöbern“ (nur in den Server-Modi – die lokale Ablage hebt
nichts auf) für beide Tagebücher zugleich, mit „Wiederherstellen“ und
„Endgültig löschen“.

- Wiederhergestellt wird mit der alten Kennung und am alten Medienpfad, sofern
  beide noch frei sind.
- **Medien ohne Eintrag** (`"diary": null`) sind Ordner, deren Text schon
  verloren war, bevor es den Papierkorb gab. Sie lassen sich seit 3.3.1 als
  Eintrag ohne Text wiederherstellen: Die App fragt nach dem Tagebuch
  (`diary_vorschlag` des Servers steht zuerst) und schickt `diary` und
  `von_name` mit. Nur ein leerer Ordner ist nicht wiederherstellbar.
- **Vorschaubilder:** Jede Karte zeigt die Fotos und Videos des Eintrags
  (`dateien` der Liste, bei Videos ein Standbild), geladen über
  `GET entries.php?papierkorb=vorschau&kennung=…&datei=…&w=…`. Der Server
  gibt aus dem Papierkorb nur diese verkleinerten Bilder heraus.
- Bewusst ohne Zwischenspeicher und Warteschlange: Der Papierkorb zeigt den
  Stand des Servers, und beide Aktionen werden nicht später still nachgeholt.
- Ein Server ohne Papierkorb antwortet auf `?papierkorb=liste` mit `400` ohne
  das Feld `papierkorb_fehler`; die App meldet dann „Der Server kennt den
  Papierkorb noch nicht.“

`HelloBabyTests/StueckUploadTests.swift` prüft das Verfahren über den
`ApiClient` gegen einen nachgestellten Server (`ci/upload_attrappe.py`):
Inhalt und Reihenfolge der Stücke, Fortsetzen nach verlorener Antwort,
Rückfall bei einem Server ohne das Verfahren und der Weg in die
Warteschlange. `PapierkorbTests.swift` prüft auf demselben Weg Auflisten,
Wiederherstellen und endgültiges Löschen. `HelloBabyVerlaufTests.swift` prüft
den Abruf für den Reiter „Verlauf“ (Adresse, Kopfzeilen, Absage des Servers,
fehlende Verbindung mit eigenem letzten Stand, Server ohne Verlauf) sowie
Schlüssel und Beispielantworten; `MhVerlaufTests.swift` sind die Tests des
Guide-Bausteins (Einlesen des Vertrags, Maße, Speicher, Lader). Der Workflow
`tests.yml` lässt das bei jedem Push auf `main`
und `claude/**` im iOS-Simulator laufen. Lokal vorher
`python3 ci/upload_attrappe.py 18765` starten — ohne ihn werden die Tests
übersprungen — und für den Testlauf `NSAllowsLocalNetworking` in
`AppInfo.plist` eintragen (der Workflow tut das nur in seinem Checkout).

**Authentifizierung** je nach Modus: Header `X-API-Key`, Client-Zertifikat
auf Transport-Ebene, oder die Cloudflare-Header `CF-Access-Client-Id` und
`CF-Access-Client-Secret` (seit 3.1.0; beide Hälften liegen in eigenen
Keychain-Accounts und gehen nur gemeinsam raus). Der API-Key ist in den
Modi mTLS und Cloudflare optional.

**Medien laufen seit 3.1.0 über dieselben Kopfzeilen.** Vorher liefen
Vorschaubilder, Vollbilder und Videos über `AsyncImage` bzw. `AVPlayer` und
damit an `ApiClient` vorbei — ohne Key, ohne Zertifikat. Solange der Server
diese Endpunkte offen auslieferte, fiel das nicht auf; hinter Cloudflare
Access blockiert der Rand jede dieser Anfragen. Bilder holt jetzt
`MedienBild`/`MedienLader` über eine Session mit denselben Kopfzeilen und
demselben Client-Zertifikat, Videos bekommen sie per
`AVURLAssetHTTPHeaderFieldsKey` mit.

**Access-Abweisung:** Ohne gültiges Token antwortet Cloudflare nicht mit
einem Fehler, sondern leitet auf die Login-Seite des Teams um. `URLSession`
folgt dem, sodass eine HTML-Seite mit Status 200 ankommt. `ApiClient` und
`MedienLader` erkennen das am Host der finalen Antwort (Subdomain von
`cloudflareaccess.com`) bzw. an einem 403 mit `cf-ray`-Header und melden es
als Token-Problem.

### Eigenen Server einrichten

Die Server-Seite gehört nicht zu diesem Repo. Ein HelloBaby-Server ist deutlich aufwendiger als der eines
einfachen Trackers: Er speichert Fotos und Videos, erzeugt Vorschaubilder und nimmt große Dateien in Stücken
an. Gebraucht werden HTTPS, PHP, MariaDB/MySQL, Speicherplatz für die Medien und ein Programm für
Vorschaubilder (der Server der Entwickler nutzt ffmpeg).

- **Tabellen:** eine je Tagebuch mit den Spalten `id` (zählt automatisch hoch), `kalender_datum`, `bilder`
  (Medienordner, z. B. `uploads/20260610_143000_ab12cd`, leer ohne Medien), `von_name`, `favorit` (0/1,
  Vorgabe 0) und `created_at` (setzt die Datenbank). Dazu die Felder des Tagebuchs als Text –
  Schwangerschaft: `gewicht`, `bauchumfang`, `empfinden`, `gelueste`, `sonstiges`; Entwicklung: `gewicht`,
  `groesse`, `kopfumfang`, `notiz`, `sonstiges`.

  Für MariaDB oder MySQL legen diese Befehle die beiden Tabellen an (`bdata` = Schwangerschaft,
  `edata` = Entwicklung; die Namen sind frei wählbar):

  ```sql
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
  ```

- **Ordner:** `uploads/<ordner>/` je Eintrag mit Medien. Die App ruft Dateien nur über `media.php` und
  `thumb.php` ab.
- **Mindestumfang:** `stats.php`, `entries.php` (lesen, anlegen, löschen), `favorite.php`, `gallery.php`,
  `media.php`, `thumb.php` und die Prüfung des Headers `X-API-Key` (sonst `401`). Upload in Stücken,
  Papierkorb und Verlauf können zunächst fehlen: Die App fällt auf `images[]` zurück, meldet „Der Server
  kennt den Papierkorb noch nicht.“ und zeigt im Reiter „Verlauf“ einen Hinweis statt der Diagramme.

Alle Aufrufe mit ihren Antworten stehen in der App unter Einstellungen → „Aufbau der API“ und „Aufbau der
Datenbank“ (beim Datenspeicher „Server“).

## Ansicht „Verlauf“ (Diagramme)

Der sechste Reiter zeigt die Messwerte des gewählten Tagebuchs als Kurven
(Entwicklung: Gewicht, Größe, Kopfumfang; Schwangerschaft: Gewicht,
Bauchumfang) über 6 Monate, 1 Jahr (Standard) oder alles, darüber die
Kennzahlen „… zuletzt“. Antippen eines Messpunkts zeigt Datum und Wert, „Werte
als Tabelle“ nennt alle.

**Der Server rechnet, die App zeichnet nur.** Sie holt
`GET <Basis>/api/stats.php?verlauf=6m|1j|alles&diary=<id>` (Schutz wie bei
allen anderen Aufrufen) und zeichnet, was im JSON steht – in der Reihenfolge
des Servers, mit dessen Titeln, Namen, Einheiten und Farbrollen (`data-1` …
`data-6`). Format: „Verlauf-Vertrag“, Version 1
([`docs/verlauf-vertrag.md`](docs/verlauf-vertrag.md)). In der App gibt es keine Bündelung, keine
Durchschnitte und keine Zeitzonenlogik; nur die Achsenskala entsteht in der
Oberfläche. Kommt später ein Diagramm dazu, ändert sich nur der Server. Eine
unbekannte Diagrammart wird übersprungen; bei einer anderen Vertragsversion
steht ein Hinweis, dass die App ein Update braucht.

| Betrieb | Was zu sehen ist |
|---|---|
| Server erreichbar | die frische Antwort; sie wird je Zugang, Tagebuch und Zeitraum im Caches-Ordner abgelegt |
| ohne Verbindung | die zuletzt geladene Antwort mit „Stand: … · ohne Verbindung“; wurde die Auswahl nie geladen, ein Satz und „Erneut versuchen“ |
| Server lehnt ab (400, 401 …) | die Fehlermeldung, kein alter Stand |
| lokaler Modus (SQLite) | eine fest mitgelieferte, erfundene Beispielantwort des Tagebuchs (`Beispiele/hellobaby-<tagebuch>-<zeitraum>.json`), als „Beispieldaten“ gekennzeichnet – bewusst keine zweite Rechenlogik in der App; die eigenen lokalen Einträge erscheinen im Verlauf nicht |

- `ApiClient.getVerlauf` liefert die Rohantwort und geht **am allgemeinen
  Zwischenspeicher für lesende Anfragen vorbei** (siehe „Offline-Betrieb“):
  Sonst käme ohne Verbindung eine alte Antwort als frisch zurück, und
  „Stand: …“ erschiene nie.
- `VerlaufModell.swift`: woher die Antwort kommt (Server, eigener letzter
  Stand oder Beispiel) und der Schlüssel des Stands – Tagebuch, Zeitraum und
  Zugang (Modus + Server-URL), damit nach einem Serverwechsel nie ein fremder
  Stand erscheint.
- `VerlaufInhalt.swift`: der Reiter. Er lädt neu, wenn Tagebuch oder Zeitraum
  wechseln, beim Öffnen, nach der Rückkehr aus „Eintrag“, aus dem Hintergrund
  und sobald die Verbindung zurückkommt.
- `MhVerlauf.swift` und `MhDiagramm.swift` kommen unverändert aus dem
  Guide-Bausatz (`native/ios`) und enthalten nichts HelloBaby-Spezifisches.

## Offline-Betrieb

Bricht die Verbindung weg, bleibt die App benutzbar. Die Logik sitzt im
`ApiClient` selbst (er ist die einzige Datenquelle, es gibt kein Protokoll zum
Umhüllen) und greift nur in den Server-Modi.

**Lesen:** Jede erfolgreiche GET-Antwort landet roh als JSON in
`Application Support/Offline/antworten_<zugang>/`, benannt nach Pfad und
sortierten Parametern. Scheitert eine Abfrage an einem Netzwerkfehler, kommt
die Antwort von dort. Damit funktionieren Tagesansicht, Monatsansicht,
Favoriten, Galerie und Statistik gleichermassen, ohne je eine eigene
Zwischenspeicher-Logik zu brauchen. Einzige Ausnahme ist der Reiter „Verlauf“:
Er hält seinen letzten Stand selbst und zeigt ihn mit Zeitpunkt (siehe oben).

**Schreiben:** Anlegen, Löschen und das Umschalten eines Favoriten gehen in
eine Warteschlange, wenn sie den Server nachweislich nie erreicht haben (kein
Netz, DNS, Verbindungsaufbau, TLS). Eine Zeitüberschreitung oder ein Abbruch
mitten in der Übertragung ist mehrdeutig — der Server könnte den Eintrag
längst haben, ein zweiter Versuch legte dann einen zweiten an; dort bleibt es
bei der Fehlermeldung.

Eine Ausnahme ist das Hochladen der Medien (seit 3.2.0 in Stücken, siehe
oben): Solange nur Stücke unterwegs sind, existiert der Eintrag nachweislich
noch nicht. Reißt die Verbindung dabei endgültig ab (`UploadUnterbrochen`,
nach fünf Anläufen je Anfrage), wandert der Eintrag deshalb ebenfalls in die
Warteschlange und wird später komplett neu hochgeladen.

**Medien wandern mit.** Ein offline erstellter Eintrag behält seine Fotos und
Videos: Die Dateien werden nach
`Application Support/Offline/medien_<zugang>/<uuid>/` kopiert und von dort
hochgeladen. Kopiert wird bewusst — die Originale aus der Fotomediathek liegen
in einem temporären Ordner, den das System jederzeit räumen darf. Nach
erfolgreichem Upload (oder wenn der Eintrag verworfen wird) verschwindet der
Ordner; verwaiste Ordner ohne zugehörige Aktion räumt das Nachholen auf.

**Ordnung.** Neue Einträge bekommen eine negative lokale Kennung. Eine
Löschung, die einen noch wartenden Eintrag trifft, entfernt dessen Aktion
samt Favoriten-Umschaltungen und Medien. Solange etwas ansteht, geht auch ein
neuer Schreibzugriff hinten dran statt am Stau vorbei.

**Abgearbeitet** wird vor jedem Laden des Startbildschirms, beim Zurückkehren
aus dem Hintergrund und sobald `NWPathMonitor` wieder einen Pfad meldet. Das
Nachholen benutzt die rohen Aufrufe (`ladeHoch`, `loescheDirekt`,
`favoritDirekt`) statt der öffentlichen Methoden — sonst würde es dieselbe
Aktion in einer Schleife erneut vormerken. Beim ersten Verbindungsfehler
bricht der Durchlauf ab, der Rest bleibt in der Reihenfolge stehen. Vom Server
inhaltlich zurückgewiesene Aktionen fliegen raus und werden einmal gemeldet.

Die Ablage hängt am Zugang (Modus + Server-URL).

**Datenmodell.** Die lokale Tabelle `entries` (Spaltenordnung wie in der Flutter-App). Der Server legt
dieselben Angaben anders ab: eine Tabelle je Tagebuch, jedes Feld als eigene Spalte, siehe „Eigenen Server
einrichten“.

| Spalte | Typ | Bedeutung |
|---|---|---|
| `id` | INTEGER | Primärschlüssel (Auto-Increment) |
| `diary` | TEXT | `schwangerschaft` oder `entwicklung` |
| `kalender_datum` | TEXT | Tag des Eintrags, `YYYY-MM-DD` |
| `bilder` | TEXT | Medienordner des Eintrags (`media/<diary>_<id>`), leer wenn keine |
| `von_name` | TEXT | ausgewählter Ersteller |
| `favorit` | INTEGER | 0/1 |
| `created_at` | TEXT | Zeitpunkt der Erfassung, ISO 8601 |
| `fields_json` | TEXT | die tagebuchspezifischen Felder als JSON-Objekt |

`bilder` führt einen absoluten Pfad (Erbe der Flutter-App). Der Container
bekommt bei jeder Neuinstallation eine neue UUID, deshalb biegt
`LocalStore.heileMedienPfad` den Pfad beim Lesen anhand des Ordnernamens auf
den aktuellen Container um.

Schema-Version 2 (`PRAGMA user_version`) ergänzt die Tabelle `remote_imports`
(`local_id`, `diary`, `server_base`, `remote_id`, `imported_at`): sie merkt
sich je Server, welcher lokale Eintrag schon übertragen wurde, damit ein
erneuter Import keine Duplikate anlegt.

## Sicherung & Gerätewechsel

Auf iOS gibt es kein Gegenstück zu Androids `backup_rules.xml` /
`data_extraction_rules.xml`. Gesteuert wird über die Dateiablage
(`Documents` wird gesichert, `Library/Caches` und `tmp` nicht),
`isExcludedFromBackup` und die Keychain-Attribute.

| | iCloud-Backup | Direkttransfer (Schnellstart) |
|---|---|---|
| Einträge (SQLite) | ✅ | ✅ |
| Medien (Fotos/Videos) | ✅ | ✅ |
| API-Key & Service Token (Keychain) | ❌ | ✅ |
| Client-Zertifikat | ❌ | ❌ |

Der API-Key und beide Hälften des Cloudflare Service Tokens liegen in der
Keychain, mit `kSecAttrAccessibleAfterFirstUnlock`
und **ohne** `kSecAttrSynchronizable`. Damit sind sie beim Direkttransfer und
im verschlüsselten Finder-Backup dabei, aus einem iCloud-Backup dagegen nicht
wiederherstellbar — die iOS-Entsprechung der Android-Entscheidung
„`<device-transfer>` ja, `<cloud-backup>` nein“. Nach einer Wiederherstellung
aus iCloud sind sie einmal neu einzutragen.

Client-Zertifikate (`client.crt` / `client.key`) liegen im App-Ordner der
Dateien-App und sind nach einem Gerätewechsel gegebenenfalls neu abzulegen.
Dafür müssen zwei Dinge zusammenkommen:

1. **`UIFileSharingEnabled` und `LSSupportsOpeningDocumentsInPlace` im
   Bundle.** `UIFileSharingEnabled` steht in `AppInfo.plist` und **nicht**
   als `INFOPLIST_KEY_UIFileSharingEnabled` im Projekt: diesen Schlüssel
   kennt Xcode als Build-Setting nicht und verwirft ihn kommentarlos. Genau
   daran lag es – der Schlüssel stand im Projekt und kam nie im Binary an.
   `GENERATE_INFOPLIST_FILE` bleibt `YES`; Xcode nimmt `AppInfo.plist` als
   Basis und mergt die `INFOPLIST_KEY_*`-Werte hinein.
2. **Mindestens eine sichtbare Datei in `Documents/`.** iOS blendet den
   Ordner sonst aus. `AppOrdner` hält dafür beim Start eine `README.txt`
   vor und legt sie an, sobald sie fehlt – bewusst ohne Leer-Prüfung:
   `contentsOfDirectory` zählt auch unsichtbare Punkt-Dateien mit, für iOS
   gilt der Ordner damit trotzdem als leer.

Der Build-Check liest beide Schlüssel mit `PlistBuddy` aus dem gebauten
Bundle und schlägt fehl, wenn einer nicht `true` ist. Dass beide ankommen –
einer aus der Datei, einer aus den Build-Settings – belegt zugleich, dass
der Merge greift; `CFBundleShortVersionString` wird als zweiter Beleg
mitgeprüft.

Ein selbst gewählter Zertifikats-Ordner wird als security-scoped Bookmark
gespeichert. Die Leseberechtigung überlebt einen Gerätewechsel nicht;
`CertSource` erkennt das über `bookmarkDataIsStale` und bittet darum, den
Ordner erneut auszuwählen.

Unabhängig davon gibt es im Modus „Lokal“ das vollständige ZIP-Backup
inklusive Medien unter *Einstellungen → Backup*.

## Build

```bash
xcodebuild -project HelloBaby.xcodeproj -scheme HelloBaby \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Der Code ist unter `SWIFT_STRICT_CONCURRENCY=complete` warnungsfrei.

## CI

- `.github/workflows/ci.yml` (Pull Requests, `main`): Release-Build ohne
  Signierung, prüft die Info.plist-Schlüssel im gebauten Bundle.
- `.github/workflows/tests.yml` (Push auf `main` und `claude/**`): Unit-Tests
  im Simulator gegen `ci/upload_attrappe.py`.
- `.github/workflows/screenshots.yml` (Push auf `claude/**`, manuell):
  Bildschirmfotos, siehe „Gestaltung“.
- `.github/workflows/build-ipa.yml` (manuell): unsignierte IPA als
  GitHub-Release (`v3.5.2-<run>`), zum Sideloading.
- `.github/workflows/upload-app-store.yml` (manuell): signierte IPA nach
  App Store Connect / TestFlight. Benötigt das GitHub Environment
  `app-store` mit denselben sechs Secrets wie im früheren Flutter-Repo:
  `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_ISSUER_ID`,
  `APP_STORE_CONNECT_API_KEY_BASE64`, `IOS_DISTRIBUTION_CERTIFICATE_BASE64`,
  `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64`.
