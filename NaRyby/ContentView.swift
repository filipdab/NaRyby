import SwiftUI
import CoreLocation

@MainActor
final class ConditionsModel: ObservableObject {
    @Published var conditions: Conditions?
    @Published var error: String?
    @Published var loading = false

    func load(latitude: Double, longitude: Double) async {
        loading = true
        defer { loading = false }
        do {
            conditions = try await WeatherService.fetch(latitude: latitude, longitude: longitude)
            error = nil
        } catch is CancellationError {
        } catch {
            if (error as? URLError)?.code == .cancelled { return }
            self.error = "Nie udało się pobrać pogody. Sprawdź połączenie z internetem."
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var spots: SpotStore
    @StateObject private var locator = LocationManager()
    @StateObject private var model = ConditionsModel()
    @State private var showingSpots = false
    @State private var showingAbout = false

    private static let fallback = CLLocationCoordinate2D(latitude: 52.2297, longitude: 21.0122)

    private var coordinate: CLLocationCoordinate2D {
        if let s = spots.selected { return .init(latitude: s.latitude, longitude: s.longitude) }
        return locator.location?.coordinate ?? Self.fallback
    }

    private var placeTitle: String {
        if let s = spots.selected { return s.name }
        if locator.location != nil { return locator.placeName ?? "Moja lokalizacja" }
        return "Warszawa"
    }

    private var loadKey: String {
        String(format: "%.3f,%.3f", coordinate.latitude, coordinate.longitude)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let c = model.conditions {
                        CurrentHeader(conditions: c)
                        ScoreCard(score: c.currentScore)
                        ConditionsGrid(conditions: c)
                        PressureChartCard(conditions: c)
                        HourlyCard(conditions: c)
                        SunMoonCard(conditions: c)
                        DailyCard(conditions: c)
                        Text("Dane pogodowe: Open-Meteo.com · Ocena brań jest orientacyjna.")
                            .font(.caption2).foregroundStyle(.secondary)
                    } else if let e = model.error {
                        ContentUnavailableView {
                            Label("Brak danych", systemImage: "wifi.exclamationmark")
                        } description: { Text(e) } actions: {
                            Button("Spróbuj ponownie") { Task { await reload() } }.buttonStyle(.borderedProminent)
                        }
                        .padding(.top, 80)
                    } else {
                        ProgressView("Pobieram pogodę…").padding(.top, 120)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(LinearGradient(colors: [Color.teal.opacity(0.18), Color(.systemGroupedBackground)],
                                       startPoint: .top, endPoint: .center).ignoresSafeArea())
            .refreshable { await reload() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingAbout = true } label: { Image(systemName: "info.circle") }
                        .accessibilityLabel("O aplikacji")
                }
                ToolbarItem(placement: .principal) {
                    Button { showingSpots = true } label: {
                        HStack(spacing: 4) {
                            if spots.selected == nil { Image(systemName: "location.fill").font(.caption) }
                            Text(placeTitle).font(.headline)
                            Image(systemName: "chevron.down").font(.caption.bold())
                        }
                        .foregroundStyle(.primary)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingAbout) { AboutView() }
            .sheet(isPresented: $showingSpots) {
                SpotsView(locator: locator)
            }
            .task(id: loadKey) { await reload() }
            .onAppear { locator.request() }
        }
    }

    private func reload() async {
        await model.load(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }
}

// MARK: - Nagłówek

struct CurrentHeader: View {
    let conditions: Conditions

    var body: some View {
        let c = conditions.current
        VStack(spacing: 2) {
            Image(systemName: WMO.symbol(c.weather_code, night: !conditions.currentScore.isDaylight))
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 54))
            Text(c.temperature_2m.deg).font(.system(size: 64, weight: .thin))
            Text(WMO.describe(c.weather_code)).font(.title3)
            if let t = conditions.today {
                Text("Maks. \(t.tempMax.deg)  Min. \(t.tempMin.deg)").foregroundStyle(.secondary)
            }
        }
        .padding(.top, 8)
    }
}

// MARK: - Ocena

struct ScoreRing: View {
    let value: Int
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            Circle().stroke(.quaternary, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(value) / 100)
                .stroke(FishingScore.color(for: value).gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(value)").font(.system(.title, design: .rounded, weight: .bold))
        }
    }
}

struct ScoreCard: View {
    let score: FishingScore

    var body: some View {
        Card {
            HStack(spacing: 16) {
                ScoreRing(value: score.value).frame(width: 84, height: 84)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Warunki do łowienia").font(.subheadline).foregroundStyle(.secondary)
                    Text(score.label).font(.title2.bold()).foregroundStyle(score.color)
                    Text("teraz").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                ForEach(score.factors) { f in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: f.icon).frame(width: 22)
                            .foregroundStyle(f.impact > 0 ? .green : f.impact < 0 ? .orange : .secondary)
                        Text(f.text).font(.subheadline)
                        Spacer()
                        Image(systemName: f.impact > 0 ? "plus.circle.fill" : f.impact < 0 ? "minus.circle.fill" : "circle")
                            .font(.caption)
                            .foregroundStyle(f.impact > 0 ? .green : f.impact < 0 ? .orange : .secondary)
                    }
                }
            }
        }
    }
}

// MARK: - Kafelki

struct ConditionsGrid: View {
    let conditions: Conditions

    var body: some View {
        let c = conditions.current
        let trend = conditions.currentTrend3h
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            Tile(title: "Ciśnienie", icon: "gauge.with.dots.needle.50percent",
                 value: "\(Int(c.pressure_msl.rounded())) hPa",
                 detail: "\(trendArrow(trend)) \(trend.signedHPa) / 3 h")
            Tile(title: "Wiatr", icon: "wind",
                 value: "\(Int(c.wind_speed_10m.rounded())) km/h",
                 detail: "\(Wind.direction(c.wind_direction_10m)) · porywy \(Int(c.wind_gusts_10m.rounded()))",
                 accessory: AnyView(Image(systemName: "location.north.fill")
                    .rotationEffect(.degrees(c.wind_direction_10m + 180)).foregroundStyle(.teal)))
            Tile(title: "Odczuwalna", icon: "thermometer.medium",
                 value: c.apparent_temperature.deg, detail: "Wilgotność \(Int(c.relative_humidity_2m))%")
            Tile(title: "Opady", icon: "drop.fill",
                 value: "\(c.precipitation.formatted(.number.precision(.fractionLength(0...1)))) mm",
                 detail: "Zachmurzenie \(Int(c.cloud_cover))%")
        }
    }

    private func trendArrow(_ t: Double) -> String {
        t > 0.7 ? "↗︎" : t < -0.7 ? "↘︎" : "→"
    }
}

struct Tile: View {
    let title: String
    let icon: String
    let value: String
    let detail: String
    var accessory: AnyView? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.caption).foregroundStyle(.secondary)
            HStack {
                Text(value).font(.title3.bold()).minimumScaleFactor(0.7).lineLimit(1)
                Spacer()
                accessory
            }
            Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Card<Content: View>: View {
    var title: String? = nil
    var icon: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Label(title, systemImage: icon ?? "circle").font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary).textCase(.uppercase)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}
