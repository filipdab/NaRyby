import Foundation

enum WMO {
    static func describe(_ code: Int) -> String {
        switch code {
        case 0: "Bezchmurnie"
        case 1: "Przeważnie słonecznie"
        case 2: "Częściowe zachmurzenie"
        case 3: "Pochmurno"
        case 45, 48: "Mgła"
        case 51, 53, 55: "Mżawka"
        case 56, 57: "Marznąca mżawka"
        case 61: "Słaby deszcz"
        case 63: "Deszcz"
        case 65: "Ulewny deszcz"
        case 66, 67: "Marznący deszcz"
        case 71: "Słaby śnieg"
        case 73: "Śnieg"
        case 75: "Intensywny śnieg"
        case 77: "Ziarnisty śnieg"
        case 80, 81: "Przelotne opady"
        case 82: "Gwałtowne ulewy"
        case 85, 86: "Przelotny śnieg"
        case 95: "Burza"
        case 96, 99: "Burza z gradem"
        default: "–"
        }
    }

    static func symbol(_ code: Int, night: Bool = false) -> String {
        switch code {
        case 0: night ? "moon.stars.fill" : "sun.max.fill"
        case 1, 2: night ? "cloud.moon.fill" : "cloud.sun.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51, 53, 55, 56, 57: "cloud.drizzle.fill"
        case 61, 63, 66: "cloud.rain.fill"
        case 65, 67, 82: "cloud.heavyrain.fill"
        case 80, 81: night ? "cloud.moon.rain.fill" : "cloud.sun.rain.fill"
        case 71, 73, 75, 77, 85, 86: "cloud.snow.fill"
        case 95, 96, 99: "cloud.bolt.rain.fill"
        default: "cloud.fill"
        }
    }
}

enum Wind {
    static func direction(_ degrees: Double) -> String {
        let names = ["Pn", "Pn-Wsch", "Wsch", "Pd-Wsch", "Pd", "Pd-Zach", "Zach", "Pn-Zach"]
        return names[Int((degrees / 45).rounded()) % 8]
    }
}

extension Double {
    var deg: String { "\(Int(self.rounded()))°" }
    var signedHPa: String {
        let v = (self * 10).rounded() / 10
        return (v > 0 ? "+" : "") + v.formatted(.number.precision(.fractionLength(1))) + " hPa"
    }
}

extension Date {
    func formatted(_ style: Date.FormatStyle, in tz: TimeZone) -> String {
        var s = style
        s.timeZone = tz
        return formatted(s)
    }
}
