import SwiftUI
import SwiftData

struct HomeView: View {
    var forceScreen: String? = nil

    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store

    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showInsights = false
    @State private var showGrid = false

    var body: some View {
        ZStack {
            QMBackground()
            NavigationStack {
                ScrollView {
                    VStack(spacing: 24) {
                        // Hero: today's place card
                        todayCard
                        // Stats row
                        statsRow
                        // Pro tile
                        proTile
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 40)
                }
                .navigationTitle("Atlas Daily")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                                .foregroundStyle(Color.qmAccent)
                        }
                    }
                }
                .sheet(isPresented: $showSettings) {
                    SettingsView()
                        .environmentObject(store)
                        .environmentObject(appModel)
                }
                .sheet(isPresented: $showPaywall) {
                    PaywallView()
                        .environmentObject(store)
                }
                .sheet(isPresented: $showInsights) {
                    InsightsView()
                        .environmentObject(store)
                        .environmentObject(appModel)
                }
                .sheet(isPresented: $showGrid) {
                    PlaceDetailView()
                        .environmentObject(appModel)
                        .environmentObject(store)
                }
            }
        }
        .onAppear { handleForceScreen() }
    }

    // MARK: Sub-views

    private var todayCard: some View {
        Group {
            if let place = appModel.todaysPlace {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(kindLabel(place.kind))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.qmAccent)
                                .textCase(.uppercase)
                                .tracking(1)
                            Text(place.name)
                                .font(.title.weight(.bold))
                                .foregroundStyle(.primary)
                        }
                        Spacer()
                        regionBadge(place.region)
                    }

                    if !place.capital.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "building.columns")
                                .font(.caption)
                                .foregroundStyle(Color.qmAccent)
                            Text("Capital: \(place.capital)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Text(place.factBody)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    Divider()

                    if place.learned {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.qmCorrect)
                            Text("Learned today")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color.qmCorrect)
                            Spacer()
                        }
                    } else {
                        Button {
                            Haptics.tap()
                            showGrid = true
                        } label: {
                            HStack {
                                Spacer()
                                Text("Explore & Learn")
                                Spacer()
                            }
                        }
                        .prominentButton()
                    }
                }
                .qmCard()
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "globe.europe.africa")
                        .font(.system(size: 48))
                        .foregroundStyle(Color.qmAccent)
                    Text("Loading today's place…")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .qmCard()
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            MetricTile(
                value: "\(appModel.learnedPlaces.count)",
                label: "Places Learned"
            )
            MetricTile(
                value: "\(appModel.currentStreak)",
                label: "Day Streak"
            )
            MetricTile(
                value: "\(appModel.allPlaces.count)",
                label: "Total Places"
            )
        }
    }

    private var proTile: some View {
        Button {
            Haptics.tap()
            if store.isPro {
                showInsights = true
            } else {
                showPaywall = true
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: store.isPro ? "globe.americas.fill" : "lock.fill")
                    .font(.title2)
                    .foregroundStyle(store.isPro ? Color.qmAccent : .secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.isPro ? "World Progress" : "Atlas Daily Pro")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(store.isPro ? "Track your global coverage" : "Quiz, streaks & world coverage")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .qmCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: Helpers

    private func kindLabel(_ kind: String) -> String {
        switch kind {
        case "country": return "Country of the Day"
        case "capital": return "Capital of the Day"
        case "wonder": return "Wonder of the Day"
        default: return "Place of the Day"
        }
    }

    private func regionBadge(_ region: String) -> some View {
        Text(region)
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.qmCard2, in: Capsule())
    }

    private func handleForceScreen() {
        guard let screen = forceScreen else { return }
        switch screen {
        case "paywall": showPaywall = true
        case "insights": showInsights = true
        case "settings": showSettings = true
        case "grid": showGrid = true
        default: break
        }
    }
}
