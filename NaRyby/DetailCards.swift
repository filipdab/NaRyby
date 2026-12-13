import SwiftUI
import Charts

struct PressureChartCard: View {
    let conditions: Conditions

    var body: some View {
        let points = conditions.pressureWindow
        let values = points.map(\.pressure)
        let lo = (values.min() ?? 1000) - 2
        let hi = (values.max() ?? 1020) + 2
        Card(title: "Ciśnienie: wczoraj i jutro", icon: "chart.xyaxis.line") {
            Chart {
                ForEach(points) { p in
                    AreaMark(x: .value("Godzina", p.date), yStart: .value("min", lo), yEnd: .value("hPa", p.pressure))
                        .foregroundStyle(.linearGradient(colors: [.teal.opacity(0.35), .teal.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                        .interpolationMethod(.catmullRom)
                    LineMark(x: .value("Godzina", p.date), y: .value("hPa", p.pressure))
                        .foregroundStyle(.teal)
                        .interpolationMethod(.catmullRom)
                }
                RuleMark(x: .value("Teraz", Date()))
                    .foregroundStyle(.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                    .annotation(position: .top, alignment: .center) { Text("teraz").font(.caption2).foregroundStyle(.secondary) }
            }
            .chartYScale(domain: lo...hi)
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 12)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour().weekday(.abbreviated))
                }
            }
            .frame(height: 160)
            Text(summary).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var summary: String {
        let now = Date()
        guard let cur = conditions.hours.min(by: { abs($0.date.timeIntervalSince(now)) < abs($1.date.timeIntervalSince(now)) }),
              let next = conditions.hours.first(where: { $0.date >= now.addingTimeInterval(12 * 3600) }) else { return "" }
        let d = next.pressure - cur.pressure
        let dir = d > 2 ? "wzrośnie" : d < -2 ? "spadnie" : "pozostanie stabilne"
        return "W ciągu 12 h ciśnienie \(dir) (\(d.signedHPa))."
    }
}

struct HourlyCard: View {
    let conditions: Conditions

    var body: some View {
        Card(title: "Najbliższe 24 godziny", icon: "clock") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(conditions.upcoming) { h in
                        VStack(spacing: 6) {
                            Text(h.date.formatted(.dateTime.hour(), in: conditions.timeZone))
                                .font(.caption).foregroundStyle(.secondary)
                            Image(systemName: WMO.symbol(h.weatherCode, night: !h.score.isDaylight))
                                .symbolRenderingMode(.multicolor).frame(height: 22)
                            Text(h.temperature.deg).font(.subheadline.bold())
                            Text("\(Int(h.windSpeed.rounded()))").font(.caption2).foregroundStyle(.secondary)
                            Capsule().fill(h.score.color.gradient)
                                .frame(width: 8, height: CGFloat(max(h.score.value, 8)) * 0.5)
                                .frame(height: 50, alignment: .bottom)
                            Text("\(h.score.value)").font(.caption2.bold()).foregroundStyle(h.score.color)
                        }
                    }
                }
            }
            HStack(spacing: 12) {
                Label("wiatr km/h", systemImage: "wind")
                Label("ocena brań", systemImage: "chart.bar.fill")
            }
            .font(.caption2).foregroundStyle(.secondary)
        }
    }
}

struct SunMoonCard: View {
    let conditions: Conditions

    var body: some View {
        let moon = MoonPhase(date: Date())
        let tz = conditions.timeZone
        Card(title: "Słońce i księżyc", icon: "sun.horizon") {
            HStack {
                if let t = conditions.today {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(t.sunrise.formatted(.dateTime.hour().minute(), in: tz), systemImage: "sunrise.fill")
                        Label(t.sunset.formatted(.dateTime.hour().minute(), in: tz), systemImage: "sunset.fill")
                    }
                    .symbolRenderingMode(.multicolor)
                    .font(.headline)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Image(systemName: moon.symbol).font(.largeTitle).foregroundStyle(.yellow)
                    Text(moon.name).font(.subheadline.bold())
                    Text("Oświetlenie \(Int((moon.illumination * 100).rounded()))%").font(.caption).foregroundStyle(.secondary)
                    let next = moon.daysToNextMajor
                    Text(next.days == 0 ? "Dziś \(next.name == "pełni" ? "pełnia" : "nów")" : "Do \(next.name): \(next.days) dni")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Text("Najlepsze pory to ok. 1,5 h wokół wschodu i zachodu słońca.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct DailyCard: View {
    let conditions: Conditions

    var body: some View {
        let tz = conditions.timeZone
        Card(title: "Prognoza na 7 dni", icon: "calendar") {
            VStack(spacing: 0) {
                ForEach(Array(conditions.days.enumerated()), id: \.element.id) { i, d in
                    if i > 0 { Divider().padding(.vertical, 8) }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(i == 0 ? "Dziś" : d.date.formatted(.dateTime.weekday(.wide), in: tz).capitalized)
                                .font(.subheadline.bold()).frame(width: 96, alignment: .leading)
                            Image(systemName: WMO.symbol(d.weatherCode)).symbolRenderingMode(.multicolor).frame(width: 28)
                            Text("\(d.tempMin.deg) / \(d.tempMax.deg)").font(.subheadline).monospacedDigit()
                            Spacer()
                            Text("\(d.score)")
                                .font(.subheadline.bold()).foregroundStyle(.white)
                                .frame(width: 38, height: 26)
                                .background(FishingScore.color(for: d.score).gradient, in: Capsule())
                        }
                        HStack(spacing: 12) {
                            Label("\(Int(d.windMax.rounded())) km/h \(Wind.direction(d.windDirection))", systemImage: "wind")
                            Label("\(Int(d.precipitationProbability))%", systemImage: "umbrella")
                            if !d.bestHours.isEmpty {
                                Label(d.bestHours.map { $0.date.formatted(.dateTime.hour(), in: tz) }.joined(separator: ", "),
                                      systemImage: "star.fill")
                            }
                        }
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
            }
            Label("najlepsze godziny", systemImage: "star.fill").font(.caption2).foregroundStyle(.secondary)
        }
    }
}
