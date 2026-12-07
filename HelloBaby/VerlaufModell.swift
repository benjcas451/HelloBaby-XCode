import Foundation

/// Woher die Antwort für den Reiter „Verlauf“ kommt.
///
/// Der Server rechnet (`stats.php?verlauf=…&diary=…`), die App zeichnet nur:
/// gezeichnet wird über die Bausteine in MhVerlauf.swift und MhDiagramm.swift,
/// hier steht allein, woher die Antwort kommt.
///
///  - Server-Modi: Abruf mit demselben Schutz wie alle anderen Aufrufe. Die
///    Rohantwort wird je Zugang, Tagebuch und Zeitraum zwischengespeichert;
///    fehlt die Verbindung, erscheint sie mit „Stand: …“.
///  - Lokaler Modus: Es gibt keinen Server, der rechnet. Die App zeigt die
///    mitgelieferte Beispielantwort (`hellobaby-<tagebuch>-<zeitraum>.json`),
///    deutlich als Beispiel gekennzeichnet – bewusst keine zweite Rechenlogik
///    in der App. Die eigenen lokalen Einträge erscheinen im Verlauf nicht.
enum VerlaufModell {

  /// Zeiträume in der Reihenfolge des Schalters („6 M · 1 J · Alles“).
  static let zeitraeume = ["6m", "1j", "alles"]

  /// Zeitraum beim ersten Öffnen.
  static let standard = "1j"

  /// Schlüssel für den letzten Stand im Zwischenspeicher: Tagebuch, Zeitraum
  /// und Zugang (Modus + Server-Adresse). So erscheint nach einem Wechsel des
  /// Servers nie ein fremder Stand.
  static func schluessel(
    modus: DataSourceMode, serverBase: String, diary: String, zeitraum: String
  ) -> String {
    "hellobaby/\(diary)/\(zeitraum)/\(modus.rawValue)|\(serverBase)"
  }

  /// Lädt den Verlauf des Tagebuchs für den Zeitraum. `speicher` geben nur
  /// die Tests vor; sonst liegt der letzte Stand im Caches-Ordner.
  static func lade(
    diary: String, zeitraum: String, speicher: VerlaufSpeicher? = nil
  ) async -> VerlaufZustand {
    #if DEBUG
      // Nur im Bildschirmfoto-Lauf (Launch-Argument), sonst ohne Wirkung.
      if let fest = Bildschirmfotodaten.verlaufZustand(diary: diary, zeitraum: zeitraum) {
        return fest
      }
    #endif
    let modus = AppSettings.mode
    guard modus != .local else { return beispiel(diary: diary, zeitraum: zeitraum) }
    return await VerlaufLader.lade(
      schluessel: schluessel(
        modus: modus, serverBase: AppSettings.serverBase, diary: diary, zeitraum: zeitraum),
      speicher: speicher ?? VerlaufSpeicher(),
      istNetzfehler: { Netzfehler.aus($0) != nil },
      abruf: { try await ApiClient.shared.getVerlauf(zeitraum: zeitraum, diary: diary) })
  }

  /// Die fest mitgelieferte Beispielantwort für den lokalen Modus.
  static func beispiel(diary: String, zeitraum: String) -> VerlaufZustand {
    guard
      let url = Bundle.main.url(
        forResource: "hellobaby-\(diary)-\(zeitraum)", withExtension: "json"),
      let daten = try? Data(contentsOf: url),
      let antwort = try? VerlaufLeser.lesen(daten)
    else {
      return .fehler("Für diesen Zeitraum liegen keine Beispieldaten vor.")
    }
    return .daten(antwort, stand: nil, beispiel: true)
  }
}
