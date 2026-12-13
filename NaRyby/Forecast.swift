import Foundation

/// Odpowiedź Open-Meteo (timeformat=unixtime).
struct ForecastResponse: Decodable {
    let timezone: String
    let current: Current
    let hourly: Hourly
    let daily: Daily

    struct Current: Decodable {
        let time: TimeInterval
        let temperature_2m: Double
        let apparent_temperature: Double
        let relative_humidity_2m: Double
        let precipitation: Double
        let weather_code: Int
        let cloud_cover: Double
        let pressure_msl: Double
        let wind_speed_10m: Double
        let wind_direction_10m: Double
        let wind_gusts_10m: Double
    }

    struct Hourly: Decodable {
        let time: [TimeInterval]
        let temperature_2m: [Double?]
        let pressure_msl: [Double?]
        let precipitation: [Double?]
        let precipitation_probability: [Double?]
        let weather_code: [Int?]
        let cloud_cover: [Double?]
        let wind_speed_10m: [Double?]
        let wind_gusts_10m: [Double?]
        let wind_direction_10m: [Double?]
    }

    struct Daily: Decodable {
        let time: [TimeInterval]
        let weather_code: [Int?]
        let temperature_2m_max: [Double?]
        let temperature_2m_min: [Double?]
        let sunrise: [TimeInterval]
        let sunset: [TimeInterval]
        let precipitation_sum: [Double?]
        let precipitation_probability_max: [Double?]
        let wind_speed_10m_max: [Double?]
        let wind_direction_10m_dominant: [Double?]
    }
}

struct HourPoint: Identifiable {
    var id: Date { date }
    let date: Date
    let temperature: Double
    let pressure: Double
    let pressureTrend3h: Double
    let precipitation: Double
    let precipitationProbability: Double
    let weatherCode: Int
    let cloudCover: Double
    let windSpeed: Double
    let windGusts: Double
    let windDirection: Double
    var score: FishingScore
}

struct DayPoint: Identifiable {
    var id: Date { date }
    let date: Date
    let weatherCode: Int
    let tempMax: Double
    let tempMin: Double
    let sunrise: Date
    let sunset: Date
    let precipitationSum: Double
    let precipitationProbability: Double
    let windMax: Double
    let windDirection: Double
    let score: Int
    let bestHours: [HourPoint]
}

struct Conditions {
    let timeZone: TimeZone
    let current: ForecastResponse.Current
    let currentTrend3h: Double
    let currentScore: FishingScore
    let hours: [HourPoint]
    let days: [DayPoint]

    var today: DayPoint? { days.first }

    /// Godziny od teraz do +24h.
    var upcoming: [HourPoint] {
        let now = Date()
        return hours.filter { $0.date >= now.addingTimeInterval(-3600) && $0.date <= now.addingTimeInterval(24 * 3600) }
    }

    /// Ciśnienie od -24h do +24h.
    var pressureWindow: [HourPoint] {
        let now = Date()
        return hours.filter { abs($0.date.timeIntervalSince(now)) <= 24 * 3600 }
    }
}

enum WeatherService {
    static func fetch(latitude: Double, longitude: Double) async throws -> Conditions {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            .init(name: "latitude", value: String(latitude)),
            .init(name: "longitude", value: String(longitude)),
            .init(name: "current", value: "temperature_2m,apparent_temperature,relative_humidity_2m,precipitation,weather_code,cloud_cover,pressure_msl,wind_speed_10m,wind_direction_10m,wind_gusts_10m"),
            .init(name: "hourly", value: "temperature_2m,pressure_msl,precipitation,precipitation_probability,weather_code,cloud_cover,wind_speed_10m,wind_gusts_10m,wind_direction_10m"),
            .init(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_sum,precipitation_probability_max,wind_speed_10m_max,wind_direction_10m_dominant"),
            .init(name: "timezone", value: "auto"),
            .init(name: "timeformat", value: "unixtime"),
            .init(name: "past_days", value: "1"),
            .init(name: "forecast_days", value: "7"),
        ]
        let (data, response) = try await URLSession.shared.data(from: c.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return build(try JSONDecoder().decode(ForecastResponse.self, from: data))
    }

    static func build(_ r: ForecastResponse) -> Conditions {
        let tz = TimeZone(identifier: r.timezone) ?? .current
        let h = r.hourly
        let sunEvents = zip(r.daily.sunrise, r.daily.sunset).flatMap { [Date(timeIntervalSince1970: $0), Date(timeIntervalSince1970: $1)] }
        let sunrises = r.daily.sunrise.map { Date(timeIntervalSince1970: $0) }
        let sunsets = r.daily.sunset.map { Date(timeIntervalSince1970: $0) }

        var hours: [HourPoint] = []
        for i in h.time.indices {
            guard let p = h.pressure_msl[i] else { continue }
            let date = Date(timeIntervalSince1970: h.time[i])
            let past = i >= 3 ? (h.pressure_msl[i - 3] ?? p) : p
            let point = HourPoint(
                date: date,
                temperature: h.temperature_2m[i] ?? 0,
                pressure: p,
                pressureTrend3h: p - past,
                precipitation: h.precipitation[i] ?? 0,
                precipitationProbability: h.precipitation_probability[i] ?? 0,
                weatherCode: h.weather_code[i] ?? 0,
                cloudCover: h.cloud_cover[i] ?? 0,
                windSpeed: h.wind_speed_10m[i] ?? 0,
                windGusts: h.wind_gusts_10m[i] ?? 0,
                windDirection: h.wind_direction_10m[i] ?? 0,
                score: .zero
            )
            hours.append(point)
        }
        for i in hours.indices {
            let d = hours[i].date
            let isDay = zip(sunrises, sunsets).contains { d >= $0.addingTimeInterval(-3600) && d <= $1.addingTimeInterval(3600) }
            let nearSun = sunEvents.contains { abs($0.timeIntervalSince(d)) <= 90 * 60 }
            hours[i].score = FishingScore.evaluate(
                pressure: hours[i].pressure, trend3h: hours[i].pressureTrend3h,
                wind: hours[i].windSpeed, gusts: hours[i].windGusts,
                temperature: hours[i].temperature, precipitation: hours[i].precipitation,
                weatherCode: hours[i].weatherCode, cloudCover: hours[i].cloudCover,
                moon: MoonPhase(date: d), nearSunEvent: nearSun, isDaylight: isDay)
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let todayStart = cal.startOfDay(for: Date())
        var days: [DayPoint] = []
        let dl = r.daily
        for i in dl.time.indices {
            let date = Date(timeIntervalSince1970: dl.time[i])
            guard date >= todayStart else { continue }
            let dayHours = hours.filter { cal.isDate($0.date, inSameDayAs: date) && $0.score.isDaylight }
            let best = dayHours.sorted { $0.score.value > $1.score.value }
            let top = best.prefix(6)
            let score = top.isEmpty ? 0 : top.map(\.score.value).reduce(0, +) / top.count
            days.append(DayPoint(
                date: date, weatherCode: dl.weather_code[i] ?? 0,
                tempMax: dl.temperature_2m_max[i] ?? 0, tempMin: dl.temperature_2m_min[i] ?? 0,
                sunrise: Date(timeIntervalSince1970: dl.sunrise[i]), sunset: Date(timeIntervalSince1970: dl.sunset[i]),
                precipitationSum: dl.precipitation_sum[i] ?? 0,
                precipitationProbability: dl.precipitation_probability_max[i] ?? 0,
                windMax: dl.wind_speed_10m_max[i] ?? 0, windDirection: dl.wind_direction_10m_dominant[i] ?? 0,
                score: score,
                bestHours: Array(best.prefix(3)).sorted { $0.date < $1.date }))
        }

        let cur = r.current
        let curDate = Date(timeIntervalSince1970: cur.time)
        let threeAgo = hours.last { $0.date <= curDate.addingTimeInterval(-3 * 3600) }
        let trend = threeAgo.map { cur.pressure_msl - $0.pressure } ?? 0
        let nearSun = sunEvents.contains { abs($0.timeIntervalSince(curDate)) <= 90 * 60 }
        let isDay = zip(sunrises, sunsets).contains { curDate >= $0.addingTimeInterval(-3600) && curDate <= $1.addingTimeInterval(3600) }
        let curScore = FishingScore.evaluate(
            pressure: cur.pressure_msl, trend3h: trend, wind: cur.wind_speed_10m, gusts: cur.wind_gusts_10m,
            temperature: cur.temperature_2m, precipitation: cur.precipitation, weatherCode: cur.weather_code,
            cloudCover: cur.cloud_cover, moon: MoonPhase(date: curDate), nearSunEvent: nearSun, isDaylight: isDay)

        return Conditions(timeZone: tz, current: cur, currentTrend3h: trend, currentScore: curScore, hours: hours, days: days)
    }
}
