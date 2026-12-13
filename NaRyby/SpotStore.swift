import Foundation
import CoreLocation

struct Spot: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var subtitle: String
    var latitude: Double
    var longitude: Double
}

@MainActor
final class SpotStore: ObservableObject {
    @Published var saved: [Spot] { didSet { persist() } }
    /// nil = bieżąca lokalizacja z GPS
    @Published var selectedID: UUID? { didSet { UserDefaults.standard.set(selectedID?.uuidString, forKey: "selectedSpot") } }

    init() {
        if let data = UserDefaults.standard.data(forKey: "spots"),
           let spots = try? JSONDecoder().decode([Spot].self, from: data) {
            saved = spots
        } else {
            saved = [Spot(name: "Zalew Zegrzyński", subtitle: "mazowieckie", latitude: 52.4629, longitude: 21.0362)]
        }
        selectedID = UserDefaults.standard.string(forKey: "selectedSpot").flatMap(UUID.init)
    }

    var selected: Spot? { saved.first { $0.id == selectedID } }

    func add(_ spot: Spot) {
        if let existing = saved.first(where: { abs($0.latitude - spot.latitude) < 0.001 && abs($0.longitude - spot.longitude) < 0.001 }) {
            selectedID = existing.id
            return
        }
        saved.append(spot)
        selectedID = spot.id
    }

    func remove(at offsets: IndexSet) {
        let removed = offsets.map { saved[$0].id }
        saved.remove(atOffsets: offsets)
        if let s = selectedID, removed.contains(s) { selectedID = nil }
    }

    private func persist() {
        UserDefaults.standard.set(try? JSONEncoder().encode(saved), forKey: "spots")
    }
}

struct GeocodingResult: Decodable {
    struct Place: Decodable, Identifiable {
        let id: Int
        let name: String
        let latitude: Double
        let longitude: Double
        let country: String?
        let admin1: String?
        let admin2: String?

        var subtitle: String {
            [admin2, admin1, country].compactMap { $0 }.joined(separator: ", ")
        }
    }
    let results: [Place]?

    static func search(_ query: String) async throws -> [Place] {
        var c = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        c.queryItems = [.init(name: "name", value: query), .init(name: "count", value: "15"), .init(name: "language", value: "pl")]
        let (data, _) = try await URLSession.shared.data(from: c.url!)
        return try JSONDecoder().decode(GeocodingResult.self, from: data).results ?? []
    }
}
