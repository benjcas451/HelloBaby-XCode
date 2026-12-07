import Foundation
import XCTest

@testable import HelloBaby

/// Der Reiter „Verlauf“ in HelloBaby: Zeiträume, Schlüssel des
/// Zwischenspeichers, die mitgelieferten Beispielantworten und der Abruf über
/// den `ApiClient` gegen den nachgestellten Server (`ci/upload_attrappe.py`,
/// Voraussetzungen: siehe `AttrappeTestCase`). Alle Antworten sind erfunden.
@MainActor
final class HelloBabyVerlaufTests: AttrappeTestCase {

  private static let titel = [
    "entwicklung": ["Gewicht", "Größe", "Kopfumfang"],
    "schwangerschaft": ["Gewicht", "Bauchumfang"],
  ]

  private func neuerSpeicher() -> VerlaufSpeicher {
    VerlaufSpeicher(
      ordner: FileManager.default.temporaryDirectory
        .appendingPathComponent("verlauf-test-\(UUID().uuidString)", isDirectory: true))
  }

  /// Die Beispielantwort, wie sie im App-Bundle liegt und wie die Attrappe
  /// sie ausliefert.
  private func beispielDaten(_ diary: String, _ zeitraum: String) throws -> Data {
    let url = try XCTUnwrap(
      Bundle.main.url(forResource: "hellobaby-\(diary)-\(zeitraum)", withExtension: "json"),
      "Beispiel für \(diary)/\(zeitraum) fehlt im App-Bundle")
    return try Data(contentsOf: url)
  }

  private func verlaufAnfragen(_ szenario: String) async throws -> [[String: Any]] {
    let bericht = try await zustand(szenario)
    return try XCTUnwrap(bericht["verlauf"] as? [[String: Any]])
  }

  // MARK: - Zeiträume, Schlüssel, Beispiele

  func testZeitraeumeWieDerServerSieKennt() {
    XCTAssertEqual(VerlaufModell.zeitraeume, ["6m", "1j", "alles"])
    XCTAssertEqual(VerlaufModell.standard, "1j")
    let namen = VerlaufModell.zeitraeume.map { VerlaufMass.zeitraumName($0).kurz }
    XCTAssertEqual(namen, ["6 M", "1 J", "Alles"])
  }

  func testSchluesselTrenntZugangTagebuchUndZeitraum() {
    let server = "https://a.example/hellobaby"
    let schluessel = [
      VerlaufModell.schluessel(
        modus: .apiKey, serverBase: server, diary: "entwicklung", zeitraum: "1j"),
      VerlaufModell.schluessel(
        modus: .cloudflare, serverBase: server, diary: "entwicklung", zeitraum: "1j"),
      VerlaufModell.schluessel(
        modus: .apiKey, serverBase: "https://b.example/hellobaby", diary: "entwicklung",
        zeitraum: "1j"),
      VerlaufModell.schluessel(
        modus: .apiKey, serverBase: server, diary: "schwangerschaft", zeitraum: "1j"),
      VerlaufModell.schluessel(
        modus: .apiKey, serverBase: server, diary: "entwicklung", zeitraum: "6m"),
    ]
    XCTAssertEqual(Set(schluessel).count, schluessel.count)
    let dateien = schluessel.map { VerlaufSpeicher.dateiname($0) }
    XCTAssertEqual(Set(dateien).count, schluessel.count, "je Schlüssel eine eigene Datei")
  }

  func testBeispielantwortenLiegenImAppBundle() {
    for (diary, titel) in Self.titel {
      for zeitraum in VerlaufModell.zeitraeume {
        guard
          case .daten(let antwort, let stand, let beispiel) =
            VerlaufModell.beispiel(diary: diary, zeitraum: zeitraum)
        else {
          XCTFail("Beispiel für \(diary)/\(zeitraum) fehlt oder ist unlesbar")
          continue
        }
        XCTAssertTrue(beispiel, "als Beispiel gekennzeichnet")
        XCTAssertNil(stand)
        XCTAssertTrue(antwort.unterstuetzt)
        XCTAssertEqual(antwort.app, "hellobaby")
        XCTAssertEqual(antwort.zeitraum, zeitraum)
        // Nur zeitgetreue Kurven: kein Bündel, keine Achse vom Server.
        XCTAssertEqual(antwort.buendel, "kein")
        XCTAssertTrue(antwort.achse.isEmpty)
        let diagramme = antwort.sichtbareDiagramme
        XCTAssertEqual(diagramme.map { $0.titel }, titel)
        XCTAssertTrue(diagramme.allSatisfy { $0.art == "kurve" && $0.zeitachse })
        XCTAssertFalse(diagramme.contains { VerlaufMass.istLeer($0) })
        XCTAssertEqual(antwort.zusammenfassung.map { $0.name }, titel.map { "\($0) zuletzt" })
      }
    }
  }

  func testOhneBeispielStehtEinSatz() {
    guard case .fehler = VerlaufModell.beispiel(diary: "entwicklung", zeitraum: "30t") else {
      return XCTFail("für einen Zeitraum ohne Beispiel steht ein Satz, kein Diagramm")
    }
  }

  func testLokalerModusZeigtDasBeispielDesTagebuchs() async {
    AppSettings.mode = .local
    let speicher = neuerSpeicher()
    defer { speicher.leeren() }
    for diary in ["entwicklung", "schwangerschaft"] {
      let zustand = await VerlaufModell.lade(diary: diary, zeitraum: "6m", speicher: speicher)
      XCTAssertEqual(zustand, VerlaufModell.beispiel(diary: diary, zeitraum: "6m"))
      guard case .daten(let antwort, _, let beispiel) = zustand else {
        XCTFail("Beispiel erwartet")
        continue
      }
      XCTAssertTrue(beispiel)
      XCTAssertEqual(antwort.sichtbareDiagramme.map { $0.titel }, Self.titel[diary])
    }
    // Der lokale Modus legt nichts im Zwischenspeicher ab.
    let schluessel = VerlaufModell.schluessel(
      modus: .local, serverBase: "", diary: "entwicklung", zeitraum: "6m")
    XCTAssertNil(speicher.laden(schluessel: schluessel))
  }

  // MARK: - Abruf über den ApiClient

  func testAbrufLiefertDieRohantwortMitDemSchutzDerUebrigenAufrufe() async throws {
    try await richteEin("neu")
    let alt = (AppSettings.apiKey, AppSettings.cfAccessClientId, AppSettings.cfAccessClientSecret)
    AppSettings.apiKey = "test-schluessel"
    AppSettings.cfAccessClientId = "test-kennung.access"
    AppSettings.cfAccessClientSecret = "test-geheimnis"
    defer {
      AppSettings.apiKey = alt.0
      AppSettings.cfAccessClientId = alt.1
      AppSettings.cfAccessClientSecret = alt.2
      raeumeAuf()
    }

    // Rohdaten, unverändert durchgereicht.
    let roh = try await ApiClient.shared.getVerlauf(zeitraum: "1j", diary: "entwicklung")
    XCTAssertEqual(roh, try beispielDaten("entwicklung", "1j"))
    let gelesen = try VerlaufLeser.lesen(roh)
    XCTAssertEqual(gelesen.sichtbareDiagramme.map { $0.titel }, Self.titel["entwicklung"])

    // Im Cloudflare-Modus geht zusätzlich das Service Token mit.
    AppSettings.mode = .cloudflare
    ApiClient.shared.reset()
    let anderes = try await ApiClient.shared.getVerlauf(zeitraum: "alles", diary: "schwangerschaft")
    XCTAssertEqual(anderes, try beispielDaten("schwangerschaft", "alles"))

    let anfragen = try await verlaufAnfragen("neu")
    XCTAssertEqual(anfragen.count, 2)
    XCTAssertEqual(anfragen[0]["zeitraum"] as? String, "1j")
    XCTAssertEqual(anfragen[0]["diary"] as? String, "entwicklung")
    XCTAssertEqual(anfragen[0]["api_key"] as? String, "test-schluessel")
    XCTAssertNil(anfragen[0]["service_token"] as? String, "ohne Cloudflare-Modus kein Service Token")
    XCTAssertEqual(anfragen[1]["zeitraum"] as? String, "alles")
    XCTAssertEqual(anfragen[1]["diary"] as? String, "schwangerschaft")
    XCTAssertEqual(anfragen[1]["api_key"] as? String, "test-schluessel")
    XCTAssertEqual(anfragen[1]["service_token"] as? String, "test-kennung.access")
  }

  func testAbsageDesServersIstKeinNetzfehler() async throws {
    try await richteEin("neu")
    defer { raeumeAuf() }
    do {
      _ = try await ApiClient.shared.getVerlauf(zeitraum: "9x", diary: "entwicklung")
      XCTFail("Fehler erwartet")
    } catch let fehler as ServiceError {
      XCTAssertEqual(fehler.statusCode, 400)
      XCTAssertTrue(fehler.message.contains("Unbekannter Zeitraum"), fehler.message)
      XCTAssertNil(Netzfehler.aus(fehler))
    }

    // Die Ansicht meldet die Absage und überdeckt sie nicht mit einem alten Stand.
    let speicher = neuerSpeicher()
    defer { speicher.leeren() }
    let schluessel = VerlaufModell.schluessel(
      modus: .apiKey, serverBase: AppSettings.serverBase, diary: "entwicklung", zeitraum: "9x")
    speicher.speichern(schluessel: schluessel, daten: try beispielDaten("entwicklung", "1j"))
    let zustand = await VerlaufModell.lade(diary: "entwicklung", zeitraum: "9x", speicher: speicher)
    guard case .fehler(let text) = zustand else {
      return XCTFail("Fehlermeldung erwartet, kein alter Stand")
    }
    XCTAssertTrue(text.contains("400"), text)
  }

  func testLokaleAblageLiefertKeinenVerlauf() async {
    AppSettings.mode = .local
    do {
      _ = try await ApiClient.shared.getVerlauf(zeitraum: "1j", diary: "entwicklung")
      XCTFail("Fehler erwartet")
    } catch {
      XCTAssertNil(Netzfehler.aus(error))
    }
  }

  func testServerOhneVerlaufWirdGemeldetUndNichtGespeichert() async throws {
    try await richteEin("alt")
    defer { raeumeAuf() }
    let speicher = neuerSpeicher()
    defer { speicher.leeren() }
    // Ein älterer Server übergeht den Parameter und schickt die gewohnte
    // Statistik: Das ist kein Verlauf und darf nicht als Stand liegen bleiben.
    let zustand = await VerlaufModell.lade(diary: "entwicklung", zeitraum: "1j", speicher: speicher)
    XCTAssertEqual(zustand, .fehler(VerlaufLader.unlesbar))
    let schluessel = VerlaufModell.schluessel(
      modus: .apiKey, serverBase: AppSettings.serverBase, diary: "entwicklung", zeitraum: "1j")
    XCTAssertNil(speicher.laden(schluessel: schluessel))
  }

  // MARK: - Ohne Verbindung

  func testOhneVerbindungErscheintDerEigeneStandStattEinerAltenAntwortAlsFrisch() async throws {
    try await richteEin("funkloch")
    defer { raeumeAuf() }
    let speicher = neuerSpeicher()
    defer { speicher.leeren() }
    let erwartet = try VerlaufLeser.lesen(try beispielDaten("entwicklung", "1j"))

    // Mit Verbindung: frische Antwort, ohne „Stand“.
    let frisch = await VerlaufModell.lade(diary: "entwicklung", zeitraum: "1j", speicher: speicher)
    XCTAssertEqual(frisch, .daten(erwartet, stand: nil, beispiel: false))

    // Die Attrappe beantwortet nur die erste Abfrage. Der allgemeine
    // Zwischenspeicher für lesende Anfragen darf hier nicht einspringen:
    // der Abruf selbst muss den Netzwerkfehler melden.
    do {
      _ = try await ApiClient.shared.getVerlauf(zeitraum: "1j", diary: "entwicklung")
      XCTFail("Netzwerkfehler erwartet")
    } catch {
      XCTAssertNotNil(Netzfehler.aus(error), "\(error)")
    }

    // Die Ansicht zeigt dann ihren eigenen letzten Stand – mit Zeitpunkt.
    let vorher = Date().addingTimeInterval(-60)
    let alt = await VerlaufModell.lade(diary: "entwicklung", zeitraum: "1j", speicher: speicher)
    guard case .daten(let antwort, let stand, let beispiel) = alt else {
      return XCTFail("gespeicherter Stand erwartet, bekommen: \(alt)")
    }
    XCTAssertEqual(antwort, erwartet)
    XCTAssertFalse(beispiel)
    let zeitpunkt = try XCTUnwrap(stand, "ohne Verbindung steht „Stand: …“ dabei")
    XCTAssertGreaterThan(zeitpunkt, vorher)

    // Anderes Tagebuch, anderer Zeitraum: nie geladen, also ein Satz statt
    // eines fremden Stands.
    let fremd = await VerlaufModell.lade(diary: "schwangerschaft", zeitraum: "1j", speicher: speicher)
    XCTAssertEqual(fremd, .fehler(VerlaufLader.ohneVerbindung))
    let kurz = await VerlaufModell.lade(diary: "entwicklung", zeitraum: "6m", speicher: speicher)
    XCTAssertEqual(kurz, .fehler(VerlaufLader.ohneVerbindung))

    // Jeder der fünf Abrufe ging an den Server. Mehr dürfen es sein: Reißt
    // eine wiederverwendete Verbindung ab, versucht URLSession es von selbst
    // noch einmal.
    let anfragen = try await verlaufAnfragen("funkloch")
    XCTAssertGreaterThanOrEqual(anfragen.count, 5)
  }
}
