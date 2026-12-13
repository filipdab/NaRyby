import SwiftUI

struct SpotsView: View {
    @EnvironmentObject private var spots: SpotStore
    @ObservedObject var locator: LocationManager
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [GeocodingResult.Place] = []

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty {
                    Section {
                        Button {
                            spots.selectedID = nil
                            locator.request()
                            dismiss()
                        } label: {
                            row(icon: "location.fill", title: "Moja lokalizacja",
                                subtitle: locator.denied ? "Brak zgody na lokalizację" : (locator.placeName ?? "GPS"),
                                selected: spots.selectedID == nil)
                        }
                    }
                    Section("Zapisane łowiska") {
                        ForEach(spots.saved) { s in
                            Button {
                                spots.selectedID = s.id
                                dismiss()
                            } label: {
                                row(icon: "mappin.circle.fill", title: s.name, subtitle: s.subtitle, selected: spots.selectedID == s.id)
                            }
                        }
                        .onDelete { spots.remove(at: $0) }
                    }
                } else {
                    Section("Wyniki") {
                        ForEach(results) { p in
                            Button {
                                spots.add(Spot(name: p.name, subtitle: p.subtitle, latitude: p.latitude, longitude: p.longitude))
                                dismiss()
                            } label: {
                                row(icon: "plus.circle.fill", title: p.name, subtitle: p.subtitle, selected: false)
                            }
                        }
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Szukaj jeziora, rzeki, miejscowości")
            .task(id: query) {
                guard query.count >= 2 else { results = []; return }
                try? await Task.sleep(for: .milliseconds(300))
                results = (try? await GeocodingResult.search(query)) ?? []
            }
            .navigationTitle("Łowiska")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Gotowe") { dismiss() } }
            }
        }
    }

    private func row(icon: String, title: String, subtitle: String, selected: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title2).foregroundStyle(.teal)
            VStack(alignment: .leading) {
                Text(title).foregroundStyle(.primary)
                if !subtitle.isEmpty { Text(subtitle).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer()
            if selected { Image(systemName: "checkmark").foregroundStyle(.teal) }
        }
    }
}
