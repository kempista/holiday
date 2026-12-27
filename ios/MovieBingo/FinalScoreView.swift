import SwiftUI

/// End-of-movie scores. With one player it shows the score and offers to share it, so friends on
/// their own phones can compare; with two players on this device it names the winner.
struct FinalScoreView: View {
    let results: FinalResults
    let names: [String]
    let isTwoPlayer: Bool
    let shareText: String
    let dismiss: () -> Void

    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        ZStack {
            Theme.background.opacity(0.7)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss)
                .accessibilityHidden(true)

            VStack(spacing: 10) {
                Text("FINAL SCORE")
                    .font(Theme.body(.caption, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(Theme.pine)
                Text(title)
                    .font(Theme.display(52))
                    .foregroundStyle(Theme.berry)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .accessibilityFocused($focused)
                    .accessibilityAddTraits(.isHeader)
                Text(message)
                    .font(Theme.body(.body))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if isTwoPlayer {
                    VStack(spacing: 6) {
                        ForEach(Array(results.entries.enumerated()), id: \.element.player) { index, entry in
                            HStack {
                                Text(names[entry.player])
                                Spacer()
                                Text("Score \(entry.score) · \(Self.count(entry.bingos, "bingo", "bingos"))")
                                    .monospacedDigit()
                            }
                            .font(Theme.body(.body))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10).fill(index == 0 && !results.isTie ? Theme.goldSoft : Theme.background))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(index == 0 && !results.isTie ? Theme.gold : .clear, lineWidth: 2))
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(.vertical, 4)
                    Button(action: dismiss) {
                        Text("Back to the movie").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(PillButtonStyle(filled: true))
                } else {
                    ShareLink(item: shareText) {
                        Label("Share my score", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(PillButtonStyle(filled: true, fill: Theme.pine))
                    .padding(.top, 6)
                    Button(action: dismiss) {
                        Text("Close").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(PillButtonStyle(filled: false))
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 22)
            .frame(maxWidth: 380)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.paper))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.gold, lineWidth: 2))
            .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
            .padding(24)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear { focused = true }
    }

    private var title: String {
        guard isTwoPlayer else { return "That's a wrap!" }
        return results.isTie ? "It's a tie!" : "\(names[results.leader.player]) wins!"
    }

    private var message: String {
        let top = results.leader
        guard isTwoPlayer else {
            return "You marked \(Self.count(top.score, "square", "squares")) and got \(Self.count(top.bingos, "bingo", "bingos")). Compare with your friends: a bingo wins, and if nobody has one, the most squares marked wins."
        }
        if results.isTie { return "Same bingos and same squares marked. Split the cookies." }
        if top.bingos > 0 {
            return "Most bingos wins: \(Self.count(top.bingos, "bingo", "bingos")) and \(Self.count(top.score, "square", "squares")) marked."
        }
        return "Nobody got a bingo, so the most squares marked wins: \(Self.count(top.score, "square", "squares"))."
    }

    static func count(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }
}
