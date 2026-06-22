import SwiftUI

/// PlaceDetailView — the primary entry/exploration screen for today's place.
/// Shows the full fact card, a quiz question about the capital, and the "Mark Learned" action.
struct PlaceDetailView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var quizAnswer: String = ""
    @State private var quizSubmitted = false
    @State private var quizCorrect: Bool? = nil
    @State private var showCelebration = false

    private var place: Place? { appModel.todaysPlace }

    var body: some View {
        ZStack {
            QMBackground()

            if let place {
                ScrollView {
                    VStack(spacing: 24) {
                        // Header
                        headerSection(place)

                        // Facts section
                        factsSection(place)

                        // Capital Quiz (country only)
                        if place.kind == "country" && !place.capital.isEmpty {
                            capitalQuizSection(place)
                        }

                        // Mark learned
                        if !place.learned {
                            markLearnedButton(place)
                        } else {
                            learnedBanner
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 48)
                }
            } else {
                ProgressView()
                    .scaleEffect(1.2)
            }

            if showCelebration {
                celebrationOverlay
            }
        }
        .navigationTitle("Today's Place")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
                    .foregroundStyle(Color.qmAccent)
            }
        }
    }

    // MARK: Sub-views

    private func headerSection(_ place: Place) -> some View {
        VStack(spacing: 10) {
            Text(place.name)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)

            HStack(spacing: 8) {
                kindBadge(place.kind)
                regionBadge(place.region)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func factsSection(_ place: Place) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("About")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text(place.factBody)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            if !place.capital.isEmpty {
                Divider()
                HStack(spacing: 10) {
                    Image(systemName: "building.columns.fill")
                        .foregroundStyle(Color.qmAccent)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Capital City")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                            .tracking(0.8)
                        Text(quizSubmitted ? place.capital : "???")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(quizSubmitted ? Color.qmAccent : .primary)
                            .animation(.easeInOut(duration: 0.3), value: quizSubmitted)
                    }
                }
            }
        }
        .qmCard()
    }

    private func capitalQuizSection(_ place: Place) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Quick Quiz")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text("What is the capital of \(place.name)?")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)

            if !quizSubmitted {
                HStack(spacing: 10) {
                    TextField("Your answer…", text: $quizAnswer)
                        .textFieldStyle(.plain)
                        .font(.body)
                        .padding(12)
                        .background(Color.qmField, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.words)

                    Button {
                        submitQuiz(place)
                    } label: {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.title2)
                            .foregroundStyle(quizAnswer.isEmpty ? Color.secondary : Color.qmAccent)
                    }
                    .disabled(quizAnswer.isEmpty)
                }
            } else {
                // Result
                HStack(spacing: 10) {
                    Image(systemName: quizCorrect == true ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(quizCorrect == true ? Color.qmCorrect : Color.qmWrong)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(quizCorrect == true ? "Correct!" : "Not quite")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(quizCorrect == true ? Color.qmCorrect : Color.qmWrong)
                        if quizCorrect == false {
                            Text("The answer is \(place.capital)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button("Try again") {
                        quizAnswer = ""
                        quizSubmitted = false
                        quizCorrect = nil
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.qmAccent)
                }
                .padding(12)
                .background(
                    (quizCorrect == true ? Color.qmCorrect : Color.qmWrong).opacity(0.1),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            }
        }
        .qmCard()
    }

    private func markLearnedButton(_ place: Place) -> some View {
        Button {
            appModel.markLearned(place)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                showCelebration = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                showCelebration = false
                dismiss()
            }
        } label: {
            HStack {
                Spacer()
                Text("Mark as Learned")
                Spacer()
            }
        }
        .prominentButton()
    }

    private var learnedBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .font(.title2)
                .foregroundStyle(Color.qmCorrect)
            Text("You've learned this place!")
                .font(.headline)
                .foregroundStyle(Color.qmCorrect)
        }
        .frame(maxWidth: .infinity)
        .qmCard()
    }

    private var celebrationOverlay: some View {
        VStack(spacing: 20) {
            Image(systemName: "globe.americas.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color.qmAccent)
            Text("Place Learned!")
                .font(.title.weight(.bold))
                .foregroundStyle(.primary)
            Text("Keep exploring the world.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.qmCard)
                .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 8)
        )
        .padding(32)
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: Helpers

    private func submitQuiz(_ place: Place) {
        let normalised = quizAnswer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let expected = place.capital.lowercased()
        quizCorrect = normalised == expected || expected.hasPrefix(normalised) || normalised.hasPrefix(expected)
        quizSubmitted = true
        if quizCorrect == true { Haptics.success() } else { Haptics.warning() }
    }

    private func kindBadge(_ kind: String) -> some View {
        Text(kind.capitalized)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.qmAccent)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.qmAccent.opacity(0.1), in: Capsule())
    }

    private func regionBadge(_ region: String) -> some View {
        Text(region)
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.qmCard2, in: Capsule())
    }
}
