import SwiftUI

struct PaywallView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    private let benefits = [
        ("globe.americas.fill", "World Coverage by Region", "Track how much of each region you've explored."),
        ("questionmark.circle.fill", "Quiz Mode", "Test yourself on every capital and place you've learned."),
        ("bell.badge.fill", "Daily Reminder & Streak", "Get notified each day and build your learning streak."),
    ]

    var body: some View {
        ZStack {
            QMBackground()
            ScrollView {
                VStack(spacing: 28) {
                    // Hero
                    VStack(spacing: 12) {
                        Image(systemName: "globe.europe.africa.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(Color.qmAccent)
                        Text("Atlas Daily Pro")
                            .font(.title.weight(.bold))
                            .foregroundStyle(.primary)
                        Text("$0.99 / month. Auto-renews until you cancel.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 24)

                    // Benefits
                    VStack(spacing: 0) {
                        ForEach(Array(benefits.enumerated()), id: \.offset) { idx, benefit in
                            benefitRow(icon: benefit.0, title: benefit.1, subtitle: benefit.2)
                            if idx < benefits.count - 1 {
                                Divider().padding(.leading, 54)
                            }
                        }
                    }
                    .qmCard()

                    // CTA
                    VStack(spacing: 14) {
                        Button {
                            Task {
                                Haptics.tap()
                                await store.purchase()
                            }
                        } label: {
                            HStack {
                                Spacer()
                                if store.purchaseInFlight {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Unlock Pro — \(store.displayPrice)/mo")
                                }
                                Spacer()
                            }
                        }
                        .prominentButton()
                        .disabled(store.purchaseInFlight)

                        Button {
                            Task {
                                Haptics.tap()
                                await store.restore()
                            }
                        } label: {
                            Text("Restore Purchase")
                        }
                        .softButton()
                    }

                    // Disclosure
                    VStack(spacing: 8) {
                        Text("Subscription auto-renews monthly at \(store.displayPrice) unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in your Apple ID subscription settings.")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .multilineTextAlignment(.center)
                        HStack(spacing: 16) {
                            Link("Terms of Use",
                                 destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                            Link("Privacy Policy",
                                 destination: URL(string: "https://shimondeitel.github.io/atlasdaily-site/privacy.html")!)
                        }
                        .font(.caption2)
                        .foregroundStyle(Color.qmAccent)
                    }
                    .padding(.bottom, 32)
                }
                .padding(.horizontal, 24)
            }
        }
        .onChange(of: store.isPro) { _, newValue in
            if newValue { dismiss() }
        }
    }

    private func benefitRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Color.qmAccent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 14)
    }
}
