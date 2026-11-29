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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wobble = false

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
                ChristmasCookie()
                    .frame(width: 64, height: 64)
                    .rotationEffect(.degrees(wobble ? 8 : -8))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: wobble)
                    .accessibilityHidden(true)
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
                if !celebration.prize.isEmpty {
                    Text(celebration.prize)
                        .font(Theme.body(.body, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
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
        .onAppear { focused = true; wobble = true }
    }
}


/// A chocolate chip Christmas cookie, drawn so the app needs no image files.
struct ChristmasCookie: View {
    var body: some View {
        Canvas { context, size in
            let r = min(size.width, size.height) / 2
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            func circle(_ dx: CGFloat, _ dy: CGFloat, _ cr: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: center.x + dx * r - cr * r, y: center.y + dy * r - cr * r, width: cr * r * 2, height: cr * r * 2))
            }
            context.fill(circle(0, 0, 0.92), with: .color(Color(light: 0xD9A25E, dark: 0xD9A25E)))
            context.stroke(circle(0, 0, 0.92), with: .color(Color(light: 0xB9813F, dark: 0xB9813F)), lineWidth: r * 0.1)
            for (dx, dy, cr) in [(-0.35, -0.3, 0.15), (0.3, -0.38, 0.12), (0.38, 0.25, 0.16), (-0.2, 0.4, 0.13), (0.02, 0.0, 0.09)] as [(CGFloat, CGFloat, CGFloat)] {
                context.fill(circle(dx, dy, cr), with: .color(Color(light: 0x5B3A1E, dark: 0x5B3A1E)))
            }
        }
    }
}

/// Candy canes and Christmas cookies tumbling down the screen for a few seconds after a bingo.
/// Drawn above everything and ignores touches. Left out when Reduce Motion is on.
struct TreatsFallView: View {
    let start: Date

    private static let duration: TimeInterval = 4.5
    private static let treats = Treat.make(count: 36, seed: 23)

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(start)
                guard elapsed >= 0 && elapsed < Self.duration else { return }
                for treat in Self.treats {
                    let y = -40 - treat.startY * size.height * 0.8 + elapsed * (110 + treat.speed * 140)
                    guard y > -50 && y < size.height + 50 else { continue }
                    let x = treat.x * size.width + sin(elapsed * 1.5 + treat.phase) * 14
                    let angle = Angle.radians(treat.phase + elapsed * treat.spin)
                    var c = context
                    c.translateBy(x: x, y: y)
                    c.rotate(by: angle)
                    if treat.isCane { Self.drawCane(in: &c, size: treat.size) } else { Self.drawCookie(in: &c, size: treat.size) }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func drawCane(in c: inout GraphicsContext, size s: CGFloat) {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: s * 0.7))
        path.addLine(to: CGPoint(x: 0, y: -s * 0.2))
        path.addArc(center: CGPoint(x: -s * 0.28, y: -s * 0.2), radius: s * 0.28, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
        let w = s * 0.26
        c.stroke(path, with: .color(Color(red: 0.47, green: 0.12, blue: 0.18).opacity(0.35)), style: StrokeStyle(lineWidth: w + 3, lineCap: .round))
        c.stroke(path, with: .color(.white), style: StrokeStyle(lineWidth: w, lineCap: .round))
        c.stroke(path, with: .color(Color(red: 0.84, green: 0.15, blue: 0.24)), style: StrokeStyle(lineWidth: w, lineCap: .butt, dash: [s * 0.14, s * 0.14]))
    }

    private static func drawCookie(in c: inout GraphicsContext, size s: CGFloat) {
        let r = s / 2
        func circle(_ dx: CGFloat, _ dy: CGFloat, _ cr: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: dx * r - cr * r, y: dy * r - cr * r, width: cr * r * 2, height: cr * r * 2))
        }
        c.fill(circle(0, 0, 1), with: .color(Color(red: 0.85, green: 0.64, blue: 0.37)))
        c.stroke(circle(0, 0, 1), with: .color(Color(red: 0.73, green: 0.51, blue: 0.25)), lineWidth: r * 0.12)
        for (dx, dy, cr) in [(-0.35, -0.3, 0.16), (0.3, -0.38, 0.13), (0.38, 0.25, 0.17), (-0.2, 0.4, 0.14), (0.02, 0.0, 0.1)] as [(CGFloat, CGFloat, CGFloat)] {
            c.fill(circle(dx, dy, cr), with: .color(Color(red: 0.36, green: 0.23, blue: 0.12)))
        }
    }
}

private struct Treat {
    let isCane: Bool
    let x: Double
    let startY: Double
    let size: CGFloat
    let speed: Double
    let spin: Double
    let phase: Double

    static func make(count: Int, seed: UInt32) -> [Treat] {
        var rng = Mulberry32(seed: seed)
        return (0..<count).map { i in
            Treat(isCane: i % 2 == 1, x: rng.next(), startY: rng.next(), size: 18 + CGFloat(rng.next()) * 14,
                  speed: rng.next(), spin: (rng.next() - 0.5) * 4, phase: rng.next() * 6.28)
        }
    }
}
