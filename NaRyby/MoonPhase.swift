import Foundation

struct MoonPhase {
    static let synodicMonth = 29.530588853
    /// Nów 6 stycznia 2000, 18:14 UTC.
    static let referenceNewMoon = Date(timeIntervalSince1970: 947182440)

    let age: Double          // dni od nowiu
    let illumination: Double // 0...1

    init(date: Date) {
        let days = date.timeIntervalSince(Self.referenceNewMoon) / 86400
        var a = days.truncatingRemainder(dividingBy: Self.synodicMonth)
        if a < 0 { a += Self.synodicMonth }
        age = a
        illumination = (1 - cos(2 * .pi * a / Self.synodicMonth)) / 2
    }

    private var index: Int { Int((age / Self.synodicMonth * 8).rounded()) % 8 }

    var name: String {
        ["Nów", "Przybywający sierp", "Pierwsza kwadra", "Przybywający garb",
         "Pełnia", "Ubywający garb", "Ostatnia kwadra", "Ubywający sierp"][index]
    }

    var symbol: String {
        ["moonphase.new.moon", "moonphase.waxing.crescent", "moonphase.first.quarter", "moonphase.waxing.gibbous",
         "moonphase.full.moon", "moonphase.waning.gibbous", "moonphase.last.quarter", "moonphase.waning.crescent"][index]
    }

    /// Okres ±2 dni od nowiu lub pełni.
    var isMajor: Bool {
        let half = Self.synodicMonth / 2
        return age < 2 || age > Self.synodicMonth - 2 || abs(age - half) < 2
    }

    var daysToNextMajor: (name: String, days: Int) {
        let half = Self.synodicMonth / 2
        if age < half { return ("pełni", Int((half - age).rounded())) }
        return ("nowiu", Int((Self.synodicMonth - age).rounded()))
    }
}
