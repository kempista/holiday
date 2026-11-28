import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var pendingChange: PendingChange?
    @State private var showCardNumberPrompt = false
    @State private var cardNumberEntry = ""
    @State private var keepScreenOn = false
    @State private var movieTitle = ""
    @State private var burstDate: Date?
    @FocusState private var movieFieldFocused: Bool

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if !reduceMotion {
                SnowfallView(burstDate: burstDate)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            ScrollView {
                VStack(spacing: 18) {
                    header
                    controlsBar
                    card
                    actions
                    partyHelp
                    Text("Marks are saved on this device, so you can leave the app during the commercials.")
                        .font(Theme.body(.footnote))
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)

            if let celebration = store.celebration {
                CelebrationView(celebration: celebration) {
                    withAnimation(.easeOut(duration: 0.2)) { store.celebration = nil }
                }
                .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
                .zIndex(2)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7), value: store.celebration)
        .tint(Theme.berry)
        .onAppear { movieTitle = store.game.movie }
        .onChange(of: store.celebration) { _, newValue in
            if newValue != nil { burstDate = .now }
        }
        .onChange(of: keepScreenOn) { _, on in
            UIApplication.shared.isIdleTimerDisabled = on
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { UIApplication.shared.isIdleTimerDisabled = keepScreenOn }
        }
        .sensoryFeedback(.success, trigger: store.celebration) { _, new in new != nil }
        .confirmationDialog(
            pendingChange?.question ?? "",
            isPresented: Binding(get: { pendingChange != nil }, set: { if !$0 { pendingChange = nil } }),
            titleVisibility: .visible,
            presenting: pendingChange
        ) { change in
            Button(change.confirmLabel, role: .destructive) { apply(change) }
            Button("Keep this card", role: .cancel) {}
        } message: { _ in
            Text("Your marks on this card will be cleared. The movie title stays.")
        }
        .alert("Play a card number", isPresented: $showCardNumberPrompt) {
            TextField("1225", text: $cardNumberEntry)
                .keyboardType(.numberPad)
            Button("Play") {
                if let n = Int(cardNumberEntry), BingoDeck.cardNumbers.contains(n) {
                    request(.cardNumber(n))
                }
                cardNumberEntry = ""
            }
            Button("Cancel", role: .cancel) { cardNumberEntry = "" }
        } message: {
            Text("Enter a number from 1 to 9999. Friends on the same number and style get the same card, in the app or on the web.")
        }
    }

    // MARK: Sections

    private var header: some View {
        VStack(spacing: 6) {
            Text("Mistletoe Movie Bingo")
                .font(Theme.display(48))
                .foregroundStyle(Theme.berry)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text("Big-city baker, small-town tree farmer, one snowy week until Christmas Eve. Tap a square when it happens on screen.")
                .font(Theme.body(.subheadline))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
    }

    private var controlsBar: some View {
        HStack(spacing: 12) {
            Picker("Card style", selection: Binding(
                get: { store.game.mode },
                set: { mode in if mode != store.game.mode { request(.mode(mode)) } }
            )) {
                ForEach(CardMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 240)

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                Text("CARD")
                    .foregroundStyle(Theme.muted)
                Text(store.game.cardNumberText)
                    .foregroundStyle(Theme.ink)
            }
            .font(.system(.subheadline, design: .monospaced, weight: .medium))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Card number \(store.game.seed)")
        }
    }

    private var card: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("NOW WATCHING")
                    .font(Theme.body(.caption2, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(Theme.muted)
                    .accessibilityHidden(true)
                TextField("Type the movie's name", text: $movieTitle)
                    .font(Theme.body(.title3, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .focused($movieFieldFocused)
                    .submitLabel(.done)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .frame(minHeight: 44)
                    .onChange(of: movieTitle) { _, value in
                        if value.count > 80 { movieTitle = String(value.prefix(80)) }
                        store.setMovie(movieTitle)
                    }
                    .accessibilityLabel("Movie you're watching")
                DashedRule()
                    .stroke(movieFieldFocused ? Theme.berry : Theme.line, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    .frame(height: 2)
            }

            BingoGridView()

            HStack {
                Text("\(store.game.markedCount) of 25 marked · \(store.game.winningLines.count) \(store.game.winningLines.count == 1 ? "bingo" : "bingos")")
                    .monospacedDigit()
                Spacer()
                HStack(spacing: 3) {
                    Image(systemName: "star.fill").foregroundStyle(Theme.gold)
                    Text("deep cut")
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Star means deep cut")
            }
            .font(Theme.body(.footnote))
            .foregroundStyle(Theme.muted)
        }
        .padding(.horizontal, 12)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.paper)
                .shadow(color: .black.opacity(0.12), radius: 14, y: 8)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
        .overlay(alignment: .top) {
            CandyStripe()
                .frame(height: 5)
                .padding(.horizontal, 18)
                .accessibilityHidden(true)
        }
    }

    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { actionButtons }
            VStack(spacing: 8) { actionButtons }
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        Button { request(.newCard) } label: {
            Label("New card", systemImage: "rectangle.stack.badge.plus")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(PillButtonStyle(filled: true))

        Button { request(.clear) } label: {
            Label("Clear marks", systemImage: "eraser")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(PillButtonStyle(filled: false))
        .disabled(!store.game.hasPlayerMarks)

        Toggle(isOn: $keepScreenOn) {
            Label(keepScreenOn ? "Screen stays on" : "Keep screen on", systemImage: keepScreenOn ? "sun.max.fill" : "sun.max")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .toggleStyle(.button)
        .buttonStyle(PillButtonStyle(filled: keepScreenOn, fill: Theme.pine))
    }

    private var partyHelp: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 12) {
                Text("Everyone deals their own card. To replay a card, or to give a friend the same card for a head-to-head, use its number. Classic and Deep cuts give different cards for the same number.")
                    .font(Theme.body(.subheadline))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button { showCardNumberPrompt = true } label: {
                        Label("Play a card number", systemImage: "number")
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(PillButtonStyle(filled: false))

                    ShareLink(item: shareText) {
                        Label("Share card", systemImage: "square.and.arrow.up")
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(PillButtonStyle(filled: false))
                }
            }
            .padding(.top, 8)
        } label: {
            Text("Watching with friends?")
                .font(Theme.body(.body, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.paper))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
    }

    private var shareText: String {
        let movie = store.game.movie.trimmingCharacters(in: .whitespacesAndNewlines)
        let watching = movie.isEmpty ? "" : " during \(movie)"
        return "Play Mistletoe Movie Bingo with me\(watching)! I'm on card \(store.game.cardNumberText) (\(store.game.mode.title))."
    }

    // MARK: Changes that clear the card

    private func request(_ change: PendingChange) {
        if store.game.hasPlayerMarks {
            pendingChange = change
        } else {
            apply(change)
        }
    }

    private func apply(_ change: PendingChange) {
        switch change {
        case .newCard: store.newCard()
        case .clear: store.clearMarks()
        case .mode(let mode): store.setMode(mode)
        case .cardNumber(let n): store.play(cardNumber: n)
        }
        pendingChange = nil
    }
}

enum PendingChange: Equatable {
    case newCard
    case clear
    case mode(CardMode)
    case cardNumber(Int)

    var question: String {
        switch self {
        case .newCard: "Deal a new card?"
        case .clear: "Clear every mark on this card?"
        case .mode: "Switch card style? This deals a new card."
        case .cardNumber(let n): "Switch to card \(String(format: "%04ld", n))?"
        }
    }

    var confirmLabel: String {
        switch self {
        case .newCard: "Deal it"
        case .clear: "Clear marks"
        case .mode, .cardNumber: "Switch"
        }
    }
}

// MARK: Small pieces

struct PillButtonStyle: ButtonStyle {
    var filled: Bool
    var fill: Color = Theme.berry
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.body(.subheadline, weight: .semibold))
            .padding(.horizontal, 14)
            .foregroundStyle(filled ? Color.white : Theme.ink)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(filled ? fill : Theme.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(filled ? fill : Theme.line, lineWidth: 1)
            )
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct DashedRule: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

/// The candy-cane edge along the top of the card.
struct CandyStripe: View {
    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.paper))
            var x: CGFloat = -size.height
            while x < size.width + size.height {
                var stripe = Path()
                stripe.move(to: CGPoint(x: x, y: size.height))
                stripe.addLine(to: CGPoint(x: x + 8, y: size.height))
                stripe.addLine(to: CGPoint(x: x + 8 + size.height, y: 0))
                stripe.addLine(to: CGPoint(x: x + size.height, y: 0))
                stripe.closeSubpath()
                context.fill(stripe, with: .color(Theme.berry))
                x += 16
            }
        }
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 4, bottomTrailingRadius: 4))
    }
}

#Preview {
    ContentView()
        .environment(GameStore(defaults: UserDefaults(suiteName: "preview")!))
}
