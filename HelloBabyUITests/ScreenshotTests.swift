import Foundation
import XCTest

/// Bildschirmfotos für Pull Requests (Minze & Honig 2.0).
///
/// Läuft nur im Workflow „Bildschirmfotos“; hell/dunkel und Schriftgröße
/// stellt der Workflow am Simulator ein und reicht den Namen der Variante als
/// MH_VARIANTE durch (TEST_RUNNER_MH_VARIANTE). Die App startet im lokalen
/// Modus; `-MhBildschirmfotos 1` legt dort erfundene Einträge an (Kind „Lina“,
/// Personen „Anna“ und „Ben“), solange die Datenbank leer ist.
///
/// Die Knöpfe werden über mehrere mögliche Beschriftungen gesucht, damit
/// derselbe Test auch die Ansichten vor der Umgestaltung fotografiert.
///
/// Der Reiter „Verlauf“ zeigt im lokalen Modus die mitgelieferten
/// Beispielantworten; weitere Zustände reicht `testVerlauf` als erfundene
/// Antworten über die Umgebung herein (`MH_VERLAUF_…`).
final class ScreenshotTests: XCTestCase {

  @MainActor
  func testAnsichten() throws {
    // Ein fehlender Knopf soll die übrigen Fotos nicht verhindern.
    continueAfterFailure = true
    let app = XCUIApplication()
    app.launchArguments += [
      "-MhBildschirmfotos", "1",
      "-data_source_mode", "local",
      "-app_display_name", "Lina",
      "-active_diary", "entwicklung",
      "-creator_users", "(Anna, Ben)",
      "-creator_default", "Anna",
      "-AppleLanguages", "(de)",
      "-AppleLocale", "de_DE",
    ]

    starte(app)
    foto(app, "01-start")
    app.swipeUp()
    foto(app, "02-start-unten")

    starte(app)
    if tippe(app, ["Tag", "Tagesansicht"]) { foto(app, "03-tag") }

    starte(app)
    if tippe(app, ["Monat", "Monatsansicht"]) { foto(app, "04-monat") }

    starte(app)
    if tippe(app, ["Favoriten"]) { foto(app, "05-favoriten") }

    starte(app)
    if tippe(app, ["Galerie"]) { foto(app, "06-galerie") }

    starte(app)
    if tippe(app, ["Neuer Eintrag", "Eintrag", "Eintrag erstellen"]) {
      foto(app, "07-erstellen")
      app.swipeUp()
      foto(app, "08-erstellen-unten")
    }

    starte(app)
    if tippe(app, ["Einstellungen"], ersatz: app.navigationBars.buttons) {
      foto(app, "09-einstellungen")
    }
  }

  /// Reiter „Verlauf“: beide Tagebücher mit den mitgelieferten Beispieldaten,
  /// alle drei Zeiträume, dazu Hinweis beim Antippen, Tabelle und die Zustände
  /// leer, anderes Format, ohne Verbindung und Fehler.
  @MainActor
  func testVerlauf() throws {
    continueAfterFailure = true
    let grosseSchrift =
      (ProcessInfo.processInfo.environment["MH_VARIANTE"] ?? "").contains("accessibility")

    let zeitraeume = [("1j", "1 Jahr"), ("6m", "6 Monate"), ("alles", "Gesamter Zeitraum")]
    for (nummer, (name, taste)) in zeitraeume.enumerated() {
      let app = verlaufApp(diary: "entwicklung")
      starte(app)
      guard oeffneVerlauf(app) else { continue }
      if name != "1j" { app.buttons[taste].firstMatch.tap() }
      foto(app, "1\(nummer)-verlauf-entwicklung-\(name)-1")
      // Den Standard-Zeitraum ganz durchblättern; große Schrift macht die
      // Seite länger.
      let weitere = name == "1j" ? (grosseSchrift ? 3 : 2) : (grosseSchrift ? 2 : 1)
      for seite in 2...(weitere + 1) {
        blaettere(app)
        foto(app, "1\(nummer)-verlauf-entwicklung-\(name)-\(seite)")
      }
      app.terminate()
    }

    let schwangerschaft = verlaufApp(diary: "schwangerschaft")
    starte(schwangerschaft)
    if oeffneVerlauf(schwangerschaft) {
      foto(schwangerschaft, "13-verlauf-schwangerschaft-1j-1")
      for seite in 2...(grosseSchrift ? 4 : 2) {
        blaettere(schwangerschaft)
        foto(schwangerschaft, "13-verlauf-schwangerschaft-1j-\(seite)")
      }
    }
    schwangerschaft.terminate()

    // Antippen eines Messpunkts zeigt Datum und Wert neben der Stelle; die
    // Tabelle nennt alle Werte.
    let app = verlaufApp(diary: "entwicklung")
    starte(app)
    if oeffneVerlauf(app) {
      let kurve = app.descendants(matching: .any)["diagramm-gewicht"]
      if kurve.waitForExistence(timeout: 5) {
        holeInsBild(kurve, in: app)
        // Letzter Messpunkt (oben rechts), danach der erste (unten, Mitte).
        kurve.coordinate(withNormalizedOffset: CGVector(dx: 0.933, dy: 0.07)).tap()
        foto(app, "20-verlauf-hinweis-letzter-wert")
        kurve.coordinate(withNormalizedOffset: CGVector(dx: 0.564, dy: 0.758)).tap()
        foto(app, "21-verlauf-hinweis-erster-wert")
      }
      let tabelle = app.buttons["tabelle-gewicht"]
      if tabelle.waitForExistence(timeout: 5) {
        holeInsBild(tabelle, in: app)
        tabelle.tap()
        blaettere(app)
        foto(app, "22-verlauf-tabelle")
      }
    }
    app.terminate()

    // Zustände, die es im lokalen Modus sonst nicht gibt (nur Debug-Build,
    // siehe HelloBaby/Bildschirmfotodaten.swift). Die Antworten sind erfunden.
    let leer = try ohneMesswerte("hellobaby-entwicklung-1j")
    let version2 = try beispiel("test-version-2")
    let zustaende: [(String, [String: String])] = [
      ("30-verlauf-leer", ["MH_VERLAUF_ANTWORT": leer]),
      ("31-verlauf-anderes-format", ["MH_VERLAUF_ANTWORT": version2]),
      ("32-verlauf-ohne-verbindung", ["MH_VERLAUF_OHNE_VERBINDUNG": "1"]),
      ("33-verlauf-fehler", ["MH_VERLAUF_FEHLER": "1"]),
    ]
    for (name, umgebung) in zustaende {
      let zustandsApp = verlaufApp(diary: "entwicklung", umgebung: umgebung)
      starte(zustandsApp)
      if oeffneVerlauf(zustandsApp) { foto(zustandsApp, name) }
      zustandsApp.terminate()
    }
  }

  /// Die App im lokalen Modus mit dem gewählten Tagebuch; `umgebung` reicht
  /// dem Reiter „Verlauf“ erfundene Antworten und Zustände herein.
  @MainActor
  private func verlaufApp(diary: String, umgebung: [String: String] = [:]) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments += [
      "-MhBildschirmfotos", "1",
      "-data_source_mode", "local",
      "-app_display_name", "Lina",
      "-active_diary", diary,
      "-creator_users", "(Anna, Ben)",
      "-creator_default", "Anna",
      "-AppleLanguages", "(de)",
      "-AppleLocale", "de_DE",
    ]
    for (name, wert) in umgebung { app.launchEnvironment[name] = wert }
    return app
  }

  /// Wechselt in den Reiter „Verlauf“. Die Reiterleiste scrollt waagerecht;
  /// bei großer Schrift liegt der sechste Reiter erst außerhalb des Bilds.
  @MainActor
  private func oeffneVerlauf(_ app: XCUIApplication) -> Bool {
    let reiter = app.buttons["Verlauf"].firstMatch
    guard reiter.waitForExistence(timeout: 15) else {
      XCTFail("Reiter „Verlauf“ nicht gefunden")
      return false
    }
    for _ in 0..<4 where !reiter.isHittable {
      let sichtbar = ["Galerie", "Favoriten", "Monat", "Tag"]
        .map { app.buttons[$0].firstMatch }
        .first { $0.exists && $0.isHittable }
      guard let sichtbar else { break }
      sichtbar.swipeLeft()
    }
    reiter.tap()
    let schalter = app.buttons["1 Jahr"].firstMatch
    XCTAssertTrue(schalter.waitForExistence(timeout: 10), "Zeitraum-Schalter fehlt")
    return schalter.exists
  }

  /// Schiebt den Inhalt ohne Schwung um gut ein Drittel der Bildhöhe weiter.
  @MainActor
  private func blaettere(_ app: XCUIApplication) {
    let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
    let ziel = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
    start.press(forDuration: 0.05, thenDragTo: ziel)
  }

  /// Schiebt den Inhalt in kleinen Zügen (ohne Schwung), bis das Element ganz
  /// unter Kopf und Reiterleiste zu sehen ist – `coordinate.tap()` scrollt
  /// nicht selbst.
  @MainActor
  private func holeInsBild(_ element: XCUIElement, in app: XCUIApplication) {
    let fenster = app.windows.firstMatch.frame
    // Etwas Luft unter der Reiterleiste, damit auch der Titel des Diagramms
    // und der Hinweis an dessen oberem Rand zu sehen sind.
    let kopfEnde = app.buttons["Verlauf"].firstMatch.frame.maxY + 44
    for _ in 0..<10 {
      let rahmen = element.frame
      let zuTief = rahmen.maxY > fenster.maxY - 60
      let zuHoch = rahmen.minY < kopfEnde
      if !zuTief && !zuHoch { return }
      let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
      let ziel = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: zuTief ? 0.55 : 0.85))
      start.press(forDuration: 0.05, thenDragTo: ziel)
    }
  }

  /// Erfundene Antwort aus dem Test-Bundle (Ordner `Beispiele`).
  private func beispiel(_ name: String) throws -> String {
    let url = try XCTUnwrap(
      Bundle(for: ScreenshotTests.self).url(forResource: name, withExtension: "json"),
      "Beispiel \(name).json fehlt im Test-Bundle")
    return try String(contentsOf: url, encoding: .utf8)
  }

  /// Dieselbe erfundene Antwort ohne Kennzahlen und ohne Messpunkte – so sieht
  /// der Reiter aus, solange im Tagebuch noch keine Messwerte stehen.
  private func ohneMesswerte(_ name: String) throws -> String {
    let daten = Data(try beispiel(name).utf8)
    var antwort = try XCTUnwrap(JSONSerialization.jsonObject(with: daten) as? [String: Any])
    antwort["zusammenfassung"] = [[String: Any]]()
    let diagramme = antwort["diagramme"] as? [[String: Any]] ?? []
    antwort["diagramme"] = diagramme.map { diagramm -> [String: Any] in
      var leer = diagramm
      let reihen = diagramm["reihen"] as? [[String: Any]] ?? []
      leer["reihen"] = reihen.map { reihe -> [String: Any] in
        var ohne = reihe
        ohne["punkte"] = [[String: Any]]()
        return ohne
      }
      return leer
    }
    let roh = try JSONSerialization.data(withJSONObject: antwort)
    return try XCTUnwrap(String(data: roh, encoding: .utf8))
  }

  /// Startet die App (neu); beim ersten Start entstehen die Testdaten.
  @MainActor
  private func starte(_ app: XCUIApplication) {
    app.launch()
    sleep(3)
  }

  /// Tippt den ersten vorhandenen Knopf aus `namen` an. Ohne Treffer und mit
  /// `ersatz` den letzten Knopf daraus (z. B. das Zahnrad der Leiste).
  @MainActor
  @discardableResult
  private func tippe(
    _ app: XCUIApplication, _ namen: [String], ersatz: XCUIElementQuery? = nil
  ) -> Bool {
    // Erst die genaue Beschriftung, dann enthaltene Wörter: Knöpfe mit
    // Systemsymbol tragen dessen Beschreibung mit im Namen.
    for name in namen {
      let knopf = app.buttons[name].firstMatch
      if knopf.waitForExistence(timeout: 2), knopf.isHittable {
        knopf.tap()
        return true
      }
    }
    for name in namen where name.count >= 5 {
      let knopf = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
      if knopf.exists, knopf.isHittable {
        knopf.tap()
        return true
      }
    }
    if let ersatz, ersatz.count > 0 {
      ersatz.element(boundBy: ersatz.count - 1).tap()
      return true
    }
    print("Kein Knopf gefunden: \(namen)")
    return false
  }

  @MainActor
  private func foto(_ app: XCUIApplication, _ name: String) {
    sleep(2)
    let variante = ProcessInfo.processInfo.environment["MH_VARIANTE"] ?? "standard"
    let anhang = XCTAttachment(screenshot: app.screenshot())
    anhang.name = "\(variante)-\(name)"
    anhang.lifetime = .keepAlways
    add(anhang)
  }
}
