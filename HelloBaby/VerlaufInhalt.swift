import SwiftUI

// MARK: - Reiter „Verlauf“

/// Die Messwerte des gewählten Tagebuchs als Kurven über 6 Monate, 1 Jahr
/// oder alles, darüber die Kennzahlen „… zuletzt“. Gezeichnet wird, was der
/// Server schickt (`MhVerlaufAnsicht`); woher die Antwort kommt, steht in
/// `VerlaufModell`.
///
/// Lädt neu, wenn Tagebuch, Zeitraum oder `schluessel` wechseln – also auch
/// beim Öffnen des Reiters, nach der Rückkehr aus „Eintrag“, aus dem
/// Hintergrund und sobald die Verbindung zurückkommt.
struct VerlaufInhalt: View {

  let diary: String
  let schluessel: String
  /// Liegt in der Hauptansicht, damit die Wahl einen Reiterwechsel übersteht.
  @Binding var zeitraum: String
  let onNeuLaden: () async -> Void

  @State private var zustand: VerlaufZustand = .laedt
  /// Tagebuch und Zeitraum der Antwort, die gerade zu sehen ist.
  @State private var gezeigt: String?
  @State private var intern = 0

  var body: some View {
    ScrollView {
      MhVerlaufAnsicht(
        zustand: zustand, zeitraeume: VerlaufModell.zeitraeume, zeitraum: $zeitraum,
        onErneut: { intern += 1 }
      )
      .padding(.horizontal, Mh.rand)
      .padding(.top, Mh.abstand4)
      .padding(.bottom, Mh.abstand8)
      .hbBreite()
    }
    .refreshable { await onNeuLaden() }
    .task(id: "\(schluessel)/\(zeitraum)/\(intern)") { await laden() }
  }

  private func laden() async {
    let ziel = "\(diary)/\(zeitraum)"
    // Beim Auffrischen derselben Auswahl bleibt der Inhalt stehen, bis die
    // neue Antwort da ist; sonst die Ladeanzeige.
    if gezeigt != ziel { zustand = .laedt }
    let neu = await VerlaufModell.lade(diary: diary, zeitraum: zeitraum)
    // Eine überholte Antwort (anderes Tagebuch, anderer Zeitraum) verwerfen.
    guard !Task.isCancelled else { return }
    zustand = neu
    if case .daten = neu { gezeigt = ziel } else { gezeigt = nil }
  }
}
