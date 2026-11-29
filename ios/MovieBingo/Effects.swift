import SwiftUI

/// A light snowfall behind the card, with a heavier flurry for a few seconds after a bingo.
/// The caller leaves it out entirely when Reduce Motion is on.
struct SnowfallView: View {
    var burstDate: Date?

    private static let driftFlakes = Flake.make(count: 45, seed: 7)
    private static let burstFlakes = Flake.make(count: 160, seed: 11)
    private static let burstDuration: TimeInterval = 4

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for flake in Self.driftFlakes {
                    draw(flake, at: t, speed: 28, in: size, context: &context)
                }
                if let burstDate {
                    let elapsed = timeline.date.timeIntervalSince(burstDate)
                    if elapsed >= 0 && elapsed < Self.burstDuration {
                        for flake in Self.burstFlakes {
                            let y = -20 + elapsed * (140 + flake.speed * 220) - flake.startY * size.height * 0.5
                            guard y > -10 && y < size.height + 10 else { continue }
                            let x = flake.x * size.width + sin(elapsed * 2 + flake.phase) * 12
                            let r = flake.radius * 1.3
                            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Theme.snow.opacity(0.95)))
                        }
                    }
                }
            }
        }
    }

    private func draw(_ flake: Flake, at t: TimeInterval, speed: Double, in size: CGSize, context: inout GraphicsContext) {
        let travel = size.height + 20
        let y = (flake.startY * travel + t * speed * (0.5 + flake.speed)).truncatingRemainder(dividingBy: travel) - 10
        let x = flake.x * size.width + sin(t * 0.6 + flake.phase) * 10
        let r = flake.radius
        context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Theme.snow.opacity(0.8)))
    }
}

private struct Flake {
    let x: Double
    let startY: Double
    let radius: Double
    let speed: Double
    let phase: Double

    static func make(count: Int, seed: UInt32) -> [Flake] {
        var rng = Mulberry32(seed: seed)
        return (0..<count).map { _ in
            Flake(x: rng.next(), startY: rng.next(), radius: 1 + rng.next() * 2.4, speed: rng.next(), phase: rng.next() * 6.28)
        }
    }
}

/// The "Bingo!" card that appears over the board.
struct CelebrationView: View {
    let celebration: Celebration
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
                if let eyebrow = celebration.eyebrow {
                    Text(eyebrow.uppercased())
                        .font(Theme.body(.caption, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.pine)
                        .multilineTextAlignment(.center)
                }
                Text(celebration.title)
                    .font(Theme.display(60))
                    .foregroundStyle(Theme.berry)
                    .accessibilityFocused($focused)
                    .accessibilityAddTraits(.isHeader)
                Text(celebration.message)
                    .font(Theme.body(.body))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: dismiss) {
                    Text("Back to the movie")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(PillButtonStyle(filled: true))
                .padding(.top, 6)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 22)
            .frame(maxWidth: 360)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.paper))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.gold, lineWidth: 2))
            .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
            .padding(24)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear { focused = true }
    }
}
