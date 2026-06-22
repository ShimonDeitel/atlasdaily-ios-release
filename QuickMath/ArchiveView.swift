import SwiftUI

/// InsightsView — Pro feature: history, streaks, region progress, quiz mode.
struct InsightsView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab = 0
    @State private var showQuiz = false

    var body: some View {
        ZStack {
            QMBackground()
            NavigationStack {
                VStack(spacing: 0) {
                    // Tab picker
                    Picker("Section", selection: $selectedTab) {
                        Text("Progress").tag(0)
                        Text("History").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)

                    if selectedTab == 0 {
                        progressTab
                    } else {
                        historyTab
                    }
                }
                .navigationTitle("World Progress")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Done") { dismiss() }
                            .foregroundStyle(Color.qmAccent)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Haptics.tap()
                            showQuiz = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "questionmark.circle")
                                Text("Quiz")
                                    .font(.subheadline.weight(.medium))
                            }
                            .foregroundStyle(Color.qmAccent)
                        }
                        .disabled(appModel.learnedPlaces.isEmpty)
                    }
                }
                .sheet(isPresented: $showQuiz) {
                    QuizView()
                        .environmentObject(appModel)
                }
            }
        }
    }

    // MARK: Progress tab

    private var progressTab: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Streak + totals
                HStack(spacing: 12) {
                    MetricTile(
                        value: "\(appModel.currentStreak)",
                        label: "Day Streak"
                    )
                    MetricTile(
                        value: "\(appModel.learnedPlaces.count)/\(appModel.allPlaces.count)",
                        label: "Places Learned"
                    )
                }

                // Region breakdown
                regionBreakdownSection
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .padding(.bottom, 40)
        }
    }

    private var regionBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("By Region")
                .font(.headline)
                .foregroundStyle(.secondary)

            let regions = appModel.regionProgress().sorted { $0.region < $1.region }

            if regions.isEmpty {
                Text("No region data yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else {
                ForEach(regions, id: \.region) { rp in
                    regionRow(rp)
                }
            }
        }
        .qmCard()
    }

    private func regionRow(_ rp: RegionProgress) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(rp.region)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(rp.placesLearned)/\(rp.totalPlaces)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.qmAccent)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.qmField)
                        .frame(height: 6)
                    Capsule()
                        .fill(Color.qmAccent)
                        .frame(
                            width: rp.totalPlaces > 0
                                ? geo.size.width * CGFloat(rp.placesLearned) / CGFloat(rp.totalPlaces)
                                : 0,
                            height: 6
                        )
                        .animation(.easeInOut(duration: 0.4), value: rp.placesLearned)
                }
            }
            .frame(height: 6)
        }
    }

    // MARK: History tab

    private var historyTab: some View {
        ScrollView {
            VStack(spacing: 12) {
                if appModel.learnedPlaces.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "globe")
                            .font(.system(size: 40))
                            .foregroundStyle(Color.qmAccent.opacity(0.4))
                        Text("No places learned yet.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Mark today's place as learned to start your journey.")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    ForEach(appModel.learnedPlaces.sorted { $0.dateUnlocked > $1.dateUnlocked },
                            id: \.id) { place in
                        historyRow(place)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .padding(.bottom, 40)
        }
    }

    private func historyRow(_ place: Place) -> some View {
        HStack(spacing: 14) {
            Image(systemName: iconForKind(place.kind))
                .font(.title2)
                .foregroundStyle(Color.qmAccent)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 3) {
                Text(place.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                HStack(spacing: 6) {
                    Text(place.region)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !place.capital.isEmpty {
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(place.capital)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
            Text(place.dateUnlocked, style: .date)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .qmCard(cornerRadius: 14)
    }

    private func iconForKind(_ kind: String) -> String {
        switch kind {
        case "country": return "flag"
        case "capital": return "building.columns"
        case "wonder": return "star"
        default: return "mappin"
        }
    }
}

// MARK: - Quiz View

struct QuizView: View {
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var quizPlaces: [Place] = []
    @State private var currentIndex = 0
    @State private var answer = ""
    @State private var submitted = false
    @State private var correct: Bool? = nil
    @State private var score = 0

    private var current: Place? {
        guard currentIndex < quizPlaces.count else { return nil }
        return quizPlaces[currentIndex]
    }

    var body: some View {
        ZStack {
            QMBackground()
            NavigationStack {
                Group {
                    if quizPlaces.isEmpty {
                        VStack(spacing: 12) {
                            Text("No places to quiz on yet.")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }
                    } else if currentIndex >= quizPlaces.count {
                        quizComplete
                    } else if let place = current {
                        quizCard(place)
                    }
                }
                .navigationTitle("Quiz")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("End") { dismiss() }
                            .foregroundStyle(Color.qmAccent)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Text("\(currentIndex + 1)/\(quizPlaces.count)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onAppear {
            quizPlaces = appModel.quizPlaces().filter { !$0.capital.isEmpty }
        }
    }

    private func quizCard(_ place: Place) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Text("What is the capital of")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(place.name)
                        .font(.title.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(place.region)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity)
                .qmCard()

                if !submitted {
                    VStack(spacing: 14) {
                        TextField("Capital city…", text: $answer)
                            .textFieldStyle(.plain)
                            .font(.body)
                            .padding(14)
                            .background(Color.qmField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.words)

                        Button {
                            submitAnswer(place)
                        } label: {
                            HStack {
                                Spacer()
                                Text("Submit")
                                Spacer()
                            }
                        }
                        .prominentButton()
                        .disabled(answer.isEmpty)
                        .opacity(answer.isEmpty ? 0.5 : 1)
                    }
                    .padding(.horizontal, 4)
                } else {
                    resultCard(place)

                    Button {
                        nextQuestion()
                    } label: {
                        HStack {
                            Spacer()
                            Text(currentIndex + 1 < quizPlaces.count ? "Next Place" : "See Results")
                            Spacer()
                        }
                    }
                    .prominentButton()
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .padding(.bottom, 40)
        }
    }

    private func resultCard(_ place: Place) -> some View {
        HStack(spacing: 12) {
            Image(systemName: correct == true ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.title)
                .foregroundStyle(correct == true ? Color.qmCorrect : Color.qmWrong)
            VStack(alignment: .leading, spacing: 4) {
                Text(correct == true ? "Correct!" : "Not quite")
                    .font(.headline)
                    .foregroundStyle(correct == true ? Color.qmCorrect : Color.qmWrong)
                Text("Capital: \(place.capital)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .qmCard()
    }

    private var quizComplete: some View {
        VStack(spacing: 24) {
            Image(systemName: "globe.americas.fill")
                .font(.system(size: 56))
                .foregroundStyle(Color.qmAccent)
            Text("Quiz Complete!")
                .font(.title.weight(.bold))
            Text("You scored \(score) out of \(quizPlaces.count)")
                .font(.title3)
                .foregroundStyle(.secondary)

            MetricTile(
                value: "\(Int(Double(score) / Double(max(1, quizPlaces.count)) * 100))%",
                label: "Accuracy"
            )
            .frame(maxWidth: 200)

            Button("Close") { dismiss() }
                .prominentButton()
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func submitAnswer(_ place: Place) {
        let norm = answer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let expected = place.capital.lowercased()
        let isCorrect = norm == expected || expected.hasPrefix(norm) || norm.hasPrefix(expected)
        correct = isCorrect
        submitted = true
        if isCorrect {
            score += 1
            Haptics.success()
        } else {
            Haptics.warning()
        }
    }

    private func nextQuestion() {
        currentIndex += 1
        answer = ""
        submitted = false
        correct = nil
    }
}
