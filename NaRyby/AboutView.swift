import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "Wersja \(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22)
                                .fill(LinearGradient(colors: [.teal, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                            Image(systemName: "fish.fill").font(.system(size: 44)).foregroundStyle(.white)
                        }
                        .frame(width: 96, height: 96)
                        Text("NaRyby").font(.title.bold())
                        Text(version).font(.subheadline).foregroundStyle(.secondary)
                        Text("Kiedy jechać na ryby? Pogoda, ciśnienie, wiatr, księżyc i ocena warunków do łowienia na 7 dni.")
                            .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }

                Section("Autor") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            Text("FD")
                                .font(.headline).foregroundStyle(.white)
                                .frame(width: 48, height: 48)
                                .background(Color.teal.gradient, in: Circle())
                            VStack(alignment: .leading) {
                                Text("Filip Dąbrowski").font(.headline)
                                Text("dabrowski.in · formatyka").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Text("Inżynier informatyk, w IT od 2017 roku. Zajmuje się radiokomunikacją i sieciami mesh, wcześniej administrował sieciami i serwerami. Prowadzi kanał techniczny na YouTube, na którym testuje elektronikę użytkową i sprzęt sieciowy na podstawie własnych pomiarów. Pisze też własne oprogramowanie w Pythonie i C#.")
                            .font(.subheadline)
                        Text("Zainteresowania: wędkarstwo, sieci, Raspberry Pi, Python, C#.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)

                    LinkRow(title: "Strona dabrowski.in", icon: "globe", url: "https://dabrowski.in")
                    LinkRow(title: "NaRyby w przeglądarce", icon: "fish", url: "https://dabrowski.in/fish/")
                    LinkRow(title: "YouTube @dabrowski_in", icon: "play.rectangle.fill", url: "https://www.youtube.com/@dabrowski_in")
                    LinkRow(title: "GitHub filipdab", icon: "chevron.left.forwardslash.chevron.right", url: "https://github.com/filipdab")
                    LinkRow(title: "Instagram @dabrowski.in", icon: "camera", url: "https://www.instagram.com/dabrowski.in/")
                    LinkRow(title: "filip@dabrowski.in", icon: "envelope", url: "mailto:filip@dabrowski.in")
                }

                Section("Dane") {
                    LinkRow(title: "Pogoda: Open-Meteo.com (CC BY 4.0)", icon: "cloud.sun", url: "https://open-meteo.com")
                    Label("Faza księżyca liczona w aplikacji", systemImage: "moonphase.first.quarter")
                }

                Section {
                    Text("Ocena warunków to szacunek oparty na pogodzie i popularnej wiedzy wędkarskiej, a nie gwarancja brań. Pamiętaj o karcie wędkarską, okresach ochronnych i bezpieczeństwie nad wodą.")
                        .font(.footnote).foregroundStyle(.secondary)
                } footer: {
                    Text("© 2026 Filip Dąbrowski").frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("O aplikacji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Gotowe") { dismiss() } }
            }
        }
    }
}

private struct LinkRow: View {
    let title: String
    let icon: String
    let url: String

    var body: some View {
        Link(destination: URL(string: url)!) {
            HStack {
                Label(title, systemImage: icon)
                Spacer()
                Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

#Preview { AboutView() }
