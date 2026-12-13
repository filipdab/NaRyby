import SwiftUI

struct FishingScore {
    struct Factor: Identifiable {
        let id = UUID()
        let icon: String
        let text: String
        let impact: Int   // dodatni = sprzyja, ujemny = przeszkadza
    }

    let value: Int
    let factors: [Factor]
    let isDaylight: Bool

    static let zero = FishingScore(value: 0, factors: [], isDaylight: false)

    var label: String {
        switch value {
        case 80...: "Doskonałe"
        case 65..<80: "Dobre"
        case 45..<65: "Przeciętne"
        case 30..<45: "Słabe"
        default: "Złe"
        }
    }

    var color: Color { Self.color(for: value) }

    static func color(for value: Int) -> Color {
        switch value {
        case 80...: .green
        case 65..<80: .mint
        case 45..<65: .yellow
        case 30..<45: .orange
        default: .red
        }
    }

    /// Heurystyka oparta na popularnej wiedzy wędkarskiej: stabilne lub lekko spadające ciśnienie,
    /// umiarkowany wiatr, zachmurzenie, świt/zmierzch oraz nów i pełnia sprzyjają braniom.
    static func evaluate(pressure: Double, trend3h: Double, wind: Double, gusts: Double,
                         temperature: Double, precipitation: Double, weatherCode: Int,
                         cloudCover: Double, moon: MoonPhase, nearSunEvent: Bool, isDaylight: Bool) -> FishingScore {
        var score = 42.0
        var f: [Factor] = []

        // Trend ciśnienia (hPa / 3 h)
        switch trend3h {
        case ..<(-3):
            score -= 4; f.append(.init(icon: "arrow.down.to.line", text: "Ciśnienie gwałtownie spada", impact: -1))
        case -3 ..< -0.7:
            score += 14; f.append(.init(icon: "arrow.down.right", text: "Ciśnienie powoli spada – ryby żerują przed frontem", impact: 2))
        case -0.7 ... 0.7:
            score += 10; f.append(.init(icon: "equal", text: "Ciśnienie stabilne", impact: 1))
        case 0.7 ... 2:
            score -= 4; f.append(.init(icon: "arrow.up.right", text: "Ciśnienie rośnie", impact: -1))
        default:
            score -= 14; f.append(.init(icon: "arrow.up.to.line", text: "Ciśnienie gwałtownie rośnie – ryby ospałe", impact: -2))
        }

        // Poziom ciśnienia
        if pressure < 1000 {
            score -= 5; f.append(.init(icon: "gauge.with.dots.needle.0percent", text: "Bardzo niskie ciśnienie", impact: -1))
        } else if pressure > 1028 {
            score -= 6; f.append(.init(icon: "gauge.with.dots.needle.100percent", text: "Wysokie ciśnienie", impact: -1))
        }

        // Wiatr
        switch wind {
        case ..<4:
            score += 0; f.append(.init(icon: "wind", text: "Bezwietrznie – woda gładka", impact: 0))
        case 4 ..< 20:
            score += 10; f.append(.init(icon: "wind", text: "Umiarkowany wiatr natlenia wodę", impact: 1))
        case 20 ..< 32:
            score -= 3; f.append(.init(icon: "wind", text: "Silny wiatr", impact: -1))
        default:
            score -= 18; f.append(.init(icon: "tornado", text: "Bardzo silny wiatr – trudne łowienie", impact: -2))
        }
        if gusts > 55 { score -= 8; f.append(.init(icon: "exclamationmark.triangle", text: "Niebezpieczne porywy", impact: -2)) }

        // Opady i burze
        if weatherCode >= 95 {
            score -= 25; f.append(.init(icon: "cloud.bolt", text: "Burza – zejdź znad wody!", impact: -2))
        } else if precipitation >= 4 {
            score -= 10; f.append(.init(icon: "cloud.heavyrain", text: "Ulewa", impact: -1))
        } else if precipitation > 0.1 {
            score += 4; f.append(.init(icon: "cloud.drizzle", text: "Lekki deszcz bywa korzystny", impact: 1))
        }

        // Zachmurzenie
        if cloudCover >= 50 && cloudCover <= 95 {
            score += 5; f.append(.init(icon: "cloud.sun", text: "Pochmurno – ryby mniej płochliwe", impact: 1))
        } else if cloudCover < 20 && isDaylight && !nearSunEvent {
            score -= 4; f.append(.init(icon: "sun.max", text: "Pełne słońce – ryby schodzą głębiej", impact: -1))
        }

        // Temperatura
        if temperature < -10 {
            score -= 8; f.append(.init(icon: "thermometer.snowflake", text: "Silny mróz", impact: -1))
        } else if temperature > 30 {
            score -= 8; f.append(.init(icon: "thermometer.sun", text: "Upał – łów rano lub wieczorem", impact: -1))
        }

        // Pora dnia
        if nearSunEvent {
            score += 12; f.append(.init(icon: "sunrise", text: "Okolice świtu/zmierzchu – szczyt żerowania", impact: 2))
        } else if !isDaylight {
            score -= 8
        }

        // Księżyc
        if moon.isMajor {
            score += 6; f.append(.init(icon: moon.symbol, text: "\(moon.name) sprzyja braniom", impact: 1))
        }

        return FishingScore(value: Int(min(100, max(0, score)).rounded()), factors: f, isDaylight: isDaylight)
    }
}
