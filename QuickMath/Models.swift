import SwiftUI
import SwiftData

// MARK: - SwiftData Models

@Model
final class Place {
    var id: String
    var name: String
    var kind: String          // "country" | "capital" | "wonder"
    var region: String
    var factBody: String
    var capital: String       // empty for non-countries
    var dateUnlocked: Date
    var learned: Bool

    init(id: String, name: String, kind: String, region: String,
         factBody: String, capital: String, dateUnlocked: Date, learned: Bool = false) {
        self.id = id
        self.name = name
        self.kind = kind
        self.region = region
        self.factBody = factBody
        self.capital = capital
        self.dateUnlocked = dateUnlocked
        self.learned = learned
    }
}

@Model
final class RegionProgress {
    var region: String
    var placesLearned: Int
    var totalPlaces: Int

    init(region: String, placesLearned: Int, totalPlaces: Int) {
        self.region = region
        self.placesLearned = placesLearned
        self.totalPlaces = totalPlaces
    }
}

// MARK: - Seed data

private struct PlaceSeed {
    let id, name, kind, region, factBody, capital: String
}

private let seedPlaces: [PlaceSeed] = [
    .init(id:"jp", name:"Japan", kind:"country", region:"Asia",
          factBody:"An archipelago of 6,852 islands with the world's third-largest economy. Mount Fuji, at 3,776 m, is its tallest peak and a UNESCO site.",
          capital:"Tokyo"),
    .init(id:"br", name:"Brazil", kind:"country", region:"South America",
          factBody:"Home to the Amazon rainforest, which produces 20% of the world's oxygen. Brazil is the largest country in both South America and the Southern Hemisphere.",
          capital:"Brasília"),
    .init(id:"no", name:"Norway", kind:"country", region:"Europe",
          factBody:"Norway has over 50,000 islands and 83 fjords. It consistently ranks as one of the happiest and most prosperous nations on Earth.",
          capital:"Oslo"),
    .init(id:"ke", name:"Kenya", kind:"country", region:"Africa",
          factBody:"Home to the Great Rift Valley and the Maasai Mara, Kenya hosts one of nature's greatest spectacles — the annual wildebeest migration.",
          capital:"Nairobi"),
    .init(id:"au", name:"Australia", kind:"country", region:"Oceania",
          factBody:"The only nation to occupy an entire continent. Australia is also a biodiversity hotspot — 80% of its species are found nowhere else on Earth.",
          capital:"Canberra"),
    .init(id:"ca", name:"Canada", kind:"country", region:"North America",
          factBody:"The world's second-largest country by area, Canada has the longest coastline of any nation and more lakes than the rest of the world combined.",
          capital:"Ottawa"),
    .init(id:"eg", name:"Egypt", kind:"country", region:"Africa",
          factBody:"One of the world's oldest civilisations, Egypt is home to the Great Pyramid of Giza — the only surviving wonder of the ancient world.",
          capital:"Cairo"),
    .init(id:"in", name:"India", kind:"country", region:"Asia",
          factBody:"The world's most populous country and largest democracy. India is extraordinarily diverse, with 22 official languages and hundreds of dialects.",
          capital:"New Delhi"),
    .init(id:"mx", name:"Mexico", kind:"country", region:"North America",
          factBody:"Mexico City is built on the ancient Aztec capital of Tenochtitlan, which was once an island in Lake Texcoco and one of the largest cities in the medieval world.",
          capital:"Mexico City"),
    .init(id:"nz", name:"New Zealand", kind:"country", region:"Oceania",
          factBody:"One of the last places on Earth to be settled by humans. New Zealand was the first self-governing country to grant women the right to vote, in 1893.",
          capital:"Wellington"),
    .init(id:"gr", name:"Greece", kind:"country", region:"Europe",
          factBody:"The birthplace of democracy, the Olympic Games, and Western philosophy. Greece has more archaeological museums than any other country in the world.",
          capital:"Athens"),
    .init(id:"pe", name:"Peru", kind:"country", region:"South America",
          factBody:"Peru contains the ruins of Machu Picchu high in the Andes, the remains of the Incan capital Cusco, and the world's largest desert alongside the Amazon.",
          capital:"Lima"),
    .init(id:"cn", name:"China", kind:"country", region:"Asia",
          factBody:"The world's most populous country for millennia (recently surpassed by India), China has the longest uninterrupted written history of any civilisation.",
          capital:"Beijing"),
    .init(id:"is", name:"Iceland", kind:"country", region:"Europe",
          factBody:"Iceland sits atop the Mid-Atlantic Ridge and generates nearly 100% of its electricity from geothermal and hydropower. It has no standing army.",
          capital:"Reykjavik"),
    .init(id:"za", name:"South Africa", kind:"country", region:"Africa",
          factBody:"South Africa is the only country to have voluntarily dismantled its nuclear weapons program. It has three capitals: Pretoria, Cape Town, and Bloemfontein.",
          capital:"Pretoria"),
    .init(id:"tz", name:"Tanzania", kind:"country", region:"Africa",
          factBody:"Tanzania is home to Africa's highest peak, Mount Kilimanjaro, and the vast Serengeti. The island of Zanzibar was once the world's leading clove producer.",
          capital:"Dodoma"),
    .init(id:"ar", name:"Argentina", kind:"country", region:"South America",
          factBody:"Argentina spans from subtropical jungle to sub-Antarctic landscapes. Its Patagonia region contains some of the most pristine wilderness on the planet.",
          capital:"Buenos Aires"),
    .init(id:"th", name:"Thailand", kind:"country", region:"Asia",
          factBody:"Thailand is the only country in Southeast Asia never to have been colonised by a European power. Its name means 'Land of the Free'.",
          capital:"Bangkok"),
    .init(id:"de", name:"Germany", kind:"country", region:"Europe",
          factBody:"Germany is the world's largest hop producer and home to the Reinheitsgebot, a 500-year-old beer purity law. It has 1,500 different types of beer.",
          capital:"Berlin"),
    .init(id:"ma", name:"Morocco", kind:"country", region:"Africa",
          factBody:"Morocco is the only African country with coastlines on both the Atlantic Ocean and the Mediterranean Sea. Its medinas are UNESCO World Heritage Sites.",
          capital:"Rabat"),
]

// MARK: - AppModel

@MainActor
final class AppModel: ObservableObject {
    let container: ModelContainer
    weak var store: Store?

    @Published private(set) var todaysPlace: Place?
    @Published private(set) var learnedPlaces: [Place] = []
    @Published private(set) var allPlaces: [Place] = []

    // MARK: init

    init(container: ModelContainer) {
        self.container = container
        reload()
    }

    static func makeContainer() -> ModelContainer {
        let schema = Schema([Place.self, RegionProgress.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return (try? ModelContainer(for: schema, configurations: [fallback])) ??
                   { fatalError("Cannot create ModelContainer: \(error)") }()
        }
    }

    // MARK: reload

    func reload() {
        let ctx = container.mainContext
        seedIfNeeded(ctx: ctx)

        let descriptor = FetchDescriptor<Place>(sortBy: [SortDescriptor(\.dateUnlocked)])
        allPlaces = (try? ctx.fetch(descriptor)) ?? []
        learnedPlaces = allPlaces.filter(\.learned)
        todaysPlace = todayPlace(from: allPlaces)
        updateRegionProgress(ctx: ctx)
    }

    func refresh() { reload() }

    // MARK: Mark learned

    func markLearned(_ place: Place) {
        place.learned = true
        try? container.mainContext.save()
        Haptics.success()
        reload()
    }

    // MARK: Region progress

    func regionProgress() -> [RegionProgress] {
        let descriptor = FetchDescriptor<RegionProgress>(sortBy: [SortDescriptor(\.region)])
        return (try? container.mainContext.fetch(descriptor)) ?? []
    }

    // MARK: Quiz support

    func quizPlaces() -> [Place] {
        learnedPlaces.shuffled()
    }

    // MARK: Streak

    var currentStreak: Int {
        guard !learnedPlaces.isEmpty else { return 0 }
        let sorted = learnedPlaces.sorted { $0.dateUnlocked < $1.dateUnlocked }
        let cal = Calendar.current
        var streak = 0
        var checking = Date()
        for place in sorted.reversed() {
            if cal.isDate(place.dateUnlocked, inSameDayAs: checking) ||
               cal.isDate(place.dateUnlocked, inSameDayAs: cal.date(byAdding: .day, value: -streak, to: Date()) ?? Date()) {
                streak += 1
                checking = cal.date(byAdding: .day, value: -1, to: checking) ?? checking
            } else {
                break
            }
        }
        return streak
    }

    // MARK: deleteAllData

    func deleteAllData() {
        let ctx = container.mainContext
        let places = (try? ctx.fetch(FetchDescriptor<Place>())) ?? []
        for p in places { ctx.delete(p) }
        let rps = (try? ctx.fetch(FetchDescriptor<RegionProgress>())) ?? []
        for r in rps { ctx.delete(r) }
        try? ctx.save()
        reload()
    }

    // MARK: Private helpers

    private func todayPlace(from places: [Place]) -> Place? {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        // Day-index cycling: pick seed index based on days since epoch
        let epochDay = Int(today.timeIntervalSince1970 / 86400)
        let idx = epochDay % max(1, places.count)
        return places[safe: idx]
    }

    private func seedIfNeeded(ctx: ModelContext) {
        let existing = (try? ctx.fetch(FetchDescriptor<Place>())) ?? []
        guard existing.isEmpty else { return }

        // Assign unlock dates going back in time so we can show history
        let cal = Calendar.current
        for (i, seed) in seedPlaces.enumerated() {
            let unlockDate = cal.date(byAdding: .day, value: -i, to: Date()) ?? Date()
            let place = Place(
                id: seed.id,
                name: seed.name,
                kind: seed.kind,
                region: seed.region,
                factBody: seed.factBody,
                capital: seed.capital,
                dateUnlocked: unlockDate
            )
            ctx.insert(place)
        }
        try? ctx.save()
    }

    private func updateRegionProgress(ctx: ModelContext) {
        let allRegions = Dictionary(grouping: allPlaces, by: \.region)
        // Fetch all existing RegionProgress records and update or insert
        let existingAll = (try? ctx.fetch(FetchDescriptor<RegionProgress>())) ?? []
        for (region, places) in allRegions {
            let existing = existingAll.first { $0.region == region }
            if let rp = existing {
                rp.placesLearned = places.filter(\.learned).count
                rp.totalPlaces = places.count
            } else {
                let rp = RegionProgress(
                    region: region,
                    placesLearned: places.filter(\.learned).count,
                    totalPlaces: places.count
                )
                ctx.insert(rp)
            }
        }
        try? ctx.save()
    }
}

// MARK: - Array safe subscript

private extension Array {
    subscript(safe index: Int) -> Element? {
        guard index >= 0, index < count else { return nil }
        return self[index]
    }
}
