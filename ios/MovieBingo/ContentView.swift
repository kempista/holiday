import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(AppAppearance.storageKey) private var appearance: AppAppearance = .system

    @State private var pendingChange: PendingChange?
    @State private var showCardNumberPrompt = false
    @State private var cardNumberEntry = ""
    @State private var renamingPlayer: Int?
    @State private var nameEntry = ""
    @State private var keepScreenOn = false
    @State private var movieTitle = ""
    @State private var burstDate: Date?
    /// When the last bingo started its candy cane and cookie shower, while it is still falling.
    @State private var treatsDate: Date?
    @FocusState private var movieFieldFocused: Bool

    var body: some View {
        GeometryReader { proxy in
            let split = SplitColumns.make(in: proxy)
            ZStack {
                Theme.background.ignoresSafeArea()

                if !reduceMotion {
                    SnowfallView(burstDate: burstDate)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }

                if let split {
                    splitLayout(split)
                } else {
                    singleColumn
                }

                if let celebration = store.celebration {
                    CelebrationView(celebration: celebration) {
                        withAnimation(.easeOut(duration: 0.2)) { store.celebration = nil }
                    }
                    // On a split screen, keep the message on the card's half, clear of the fold.
                    .padding(.leading, split.map { $0.leading + $0.gap } ?? 0)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
                    .zIndex(2)
                }

                if let treatsDate, !reduceMotion {
                    TreatsFallView(start: treatsDate)
                        .ignoresSafeArea()
                        .zIndex(5)
                }

                if store.showingFinal {
                    FinalScoreView(
                        results: FinalResults(store.session),
                        names: store.session.players.indices.map { store.name(for: $0) },
                        isTwoPlayer: store.isTwoPlayer,
                        shareText: scoreShareText
                    ) {
                        withAnimation(.easeOut(duration: 0.2)) { store.showingFinal = false }
                    }
                    .padding(.leading, split.map { $0.leading + $0.gap } ?? 0)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
                    .zIndex(4)
                }

                if let player = store.miracleOffer, store.celebration == nil {
                    MiracleOfferView(
                        playerName: store.isTwoPlayer ? store.name(for: player) : nil,
                        onPick: { withAnimation(.easeOut(duration: 0.2)) { store.miracleOffer = nil } }
                    )
                    .padding(.leading, split.map { $0.leading + $0.gap } ?? 0)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.8).combined(with: .opacity))
                    .zIndex(3)
                }
            }
            .animation(reduceMotion ? nil : .smooth, value: split)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7), value: store.celebration)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: store.isTwoPlayer)
        .tint(Theme.berry)
        .onAppear {
            movieTitle = store.movie
            appearance.apply()
        }
        .onChange(of: appearance) { _, value in value.apply() }
        .onChange(of: store.celebration) { _, newValue in
            guard newValue != nil else { return }
            let now = Date.now
            burstDate = now
            treatsDate = now
            Task {
                try? await Task.sleep(for: .seconds(5))
                if treatsDate == now { treatsDate = nil }
            }
        }
        .onChange(of: store.miracleOffer) { _, newValue in
            if newValue != nil { burstDate = .now }
        }
        .sensoryFeedback(.success, trigger: store.miracleOffer) { _, new in new != nil }
        .onChange(of: keepScreenOn) { _, on in
            UIApplication.shared.isIdleTimerDisabled = on
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                UIApplication.shared.isIdleTimerDisabled = keepScreenOn
                appearance.apply()
            }
        }
        .sensoryFeedback(.success, trigger: store.celebration) { _, new in new != nil }
        .confirmationDialog(
            pendingChange?.question(store) ?? "",
            isPresented: Binding(get: { pendingChange != nil }, set: { if !$0 { pendingChange = nil } }),
            titleVisibility: .visible,
            presenting: pendingChange
        ) { change in
            Button(change.confirmLabel, role: .destructive) { apply(change) }
            Button("Keep playing", role: .cancel) {}
        } message: { change in
            Text(change.detail(store))
        }
        .alert(cardNumberPromptTitle, isPresented: $showCardNumberPrompt) {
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
            Text("Enter the number from a friend's card, from 1 to 9999. The same number and style give the same card, in the app or on the web.")
        }
        .alert("Rename player", isPresented: Binding(get: { renamingPlayer != nil }, set: { if !$0 { renamingPlayer = nil } })) {
            TextField("Name", text: $nameEntry)
                .textInputAutocapitalization(.words)
            Button("Save") {
                if let p = renamingPlayer { store.rename(player: p, to: nameEntry) }
                renamingPlayer = nil
            }
            Button("Cancel", role: .cancel) { renamingPlayer = nil }
        }
    }

    // MARK: Layouts

    /// iPhone, folded iPhone Duo, and other narrow screens: everything in one scrolling column.
    private var singleColumn: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                stylePicker
                styleHint
                moviePanel
                if store.isTwoPlayer {
                    VStack(spacing: 12) {
                        twoPlayerBar
                        Scoreboard()
                        CardView(player: store.activePlayer, onRename: startRename)
                            .id(store.activePlayer)
                            .transition(.opacity)
                    }
                } else {
                    CardView(player: 0, onRename: startRename)
                }
                actions
                friendsPanel
                KeyPanel()
                footer
            }
            .frame(maxWidth: 640)
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    /// Unfolded iPhone Duo, iPad and other wide screens: two panes, one on each side of the fold.
    /// One player: controls on the leading half, the card on the trailing half.
    /// Two players: one card on each half.
    private func splitLayout(_ split: SplitColumns) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                // Two panes, one on each side of the fold, both aligned to the top.
                HStack(alignment: .top, spacing: 0) {
                    pane {
                        header
                        stylePicker
                        styleHint
                        moviePanel
                        if store.isTwoPlayer {
                            CardView(player: 0, onRename: startRename)
                        }
                        actions
                    }
                    .frame(width: split.leading)

                    Color.clear
                        .frame(width: split.gap, height: 1)
                        .accessibilityHidden(true)

                    pane {
                        if store.isTwoPlayer {
                            twoPlayerBar
                            CardView(player: 1, onRename: startRename)
                        } else {
                            CardView(player: 0, onRename: startRename)
                        }
                    }
                    .frame(width: split.trailing)
                }

                // Below the card(s): friends, key and footer across the full width.
                VStack(spacing: 18) {
                    friendsPanel
                    KeyPanel()
                    footer
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func pane<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 18) {
            content()
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .frame(maxWidth: .infinity, alignment: .top)
    }

    // MARK: Sections

    private var header: some View {
        VStack(spacing: 6) {
            HStack {
                Spacer()
                appearanceMenu
            }
            Text("Mistletoe Movie Bingo")
                .font(Theme.display(48))
                .foregroundStyle(Theme.berry)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text(store.isTwoPlayer
                 ? "Two cards, one movie. Whoever spots it taps it on their own card."
                 : store.mode == .deep
                 ? "Elves, burglars, ghosts and one very long night at Nakatomi Plaza. Tap a square when it happens on screen."
                 : "Big-city baker, small-town tree farmer, one snowy week until Christmas Eve. Tap a square when it happens on screen.")
                .font(Theme.body(.subheadline))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
    }

    private var appearanceMenu: some View {
        Menu {
            Picker("Appearance", selection: $appearance) {
                ForEach(AppAppearance.allCases) { option in
                    Label(option.title, systemImage: option.symbol).tag(option)
                }
            }
        } label: {
            Image(systemName: appearance.symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Theme.paper))
                .overlay(Circle().stroke(Theme.line, lineWidth: 1))
        }
        .accessibilityLabel("Appearance: \(appearance.title)")
    }

    private var stylePicker: some View {
        Picker("Card style", selection: Binding(
            get: { store.mode },
            set: { mode in if mode != store.mode { request(.mode(mode)) } }
        )) {
            ForEach(CardMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 320)
    }

    private var styleHint: some View {
        Text(store.mode.hint)
            .font(Theme.body(.footnote))
            .foregroundStyle(Theme.muted)
            .multilineTextAlignment(.center)
            .padding(.top, -10)
    }

    private var moviePanel: some View {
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
        .padding(.horizontal, 4)
    }

    /// Shown only in two-player mode, with a quick way back to one card.
    private var twoPlayerBar: some View {
        HStack {
            Label("TWO PLAYERS ON THIS PHONE", systemImage: "person.2.fill")
                .font(Theme.body(.caption, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(Theme.muted)
            Spacer(minLength: 8)
            Button("One player") { setTwoPlayer(false) }
                .font(Theme.body(.subheadline, weight: .semibold))
                .frame(minHeight: 44)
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
            Label(store.isTwoPlayer ? "New cards" : "New card", systemImage: "rectangle.stack.badge.plus")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(PillButtonStyle(filled: true))

        Button { request(.clear) } label: {
            Label("Clear marks", systemImage: "eraser")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(PillButtonStyle(filled: false))
        .disabled(!store.anyPlayerMarks)

        Toggle(isOn: $keepScreenOn) {
            Label(keepScreenOn ? "Screen stays on" : "Keep screen on", systemImage: keepScreenOn ? "sun.max.fill" : "sun.max")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .toggleStyle(.button)
        .buttonStyle(PillButtonStyle(filled: keepScreenOn, fill: Theme.pine))

        Button { withAnimation(.easeOut(duration: 0.2)) { store.showingFinal = true } } label: {
            Label("Movie's over", systemImage: "flag.checkered")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(PillButtonStyle(filled: true, fill: Theme.pine))
    }

    /// The main way to play together: everyone on their own phone, sharing card numbers.
    /// Two players on one phone is an option at the bottom.
    private var friendsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Playing with friends")
                .font(Theme.body(.headline, weight: .bold))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text("Everyone plays on their own phone, or on the web. Send your card number so a friend can play the very same card, or let everyone deal their own and race to the first bingo.")
                .font(Theme.body(.subheadline))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { friendButtons }
                VStack(spacing: 8) { friendButtons }
            }

            Divider().overlay(Theme.line)

            Toggle(isOn: Binding(get: { store.isTwoPlayer }, set: { setTwoPlayer($0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Two players on this phone")
                        .font(Theme.body(.subheadline, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text("Only one phone between you? Each player gets their own card.")
                        .font(Theme.body(.caption))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(Theme.pine)
            .frame(minHeight: 44)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.paper))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
    }

    @ViewBuilder
    private var friendButtons: some View {
        ShareLink(item: shareText) {
            Label(store.isTwoPlayer ? "Share our cards" : "Share my card", systemImage: "square.and.arrow.up")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(PillButtonStyle(filled: true, fill: Theme.pine))

        Button { showCardNumberPrompt = true } label: {
            Label("Enter a card number", systemImage: "number")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(PillButtonStyle(filled: false))
    }

    private var footer: some View {
        Text("Marks are saved on this device, so you can leave the app during the commercials.")
            .font(Theme.body(.footnote))
            .foregroundStyle(Theme.muted)
            .multilineTextAlignment(.center)
    }

    private var cardNumberPromptTitle: String {
        store.isTwoPlayer ? "Card number for \(store.name(for: store.activePlayer))" : "Play a card number"
    }

    /// The solo end-of-movie message, to compare with friends on their own phones.
    private var scoreShareText: String {
        let movie = store.movie.trimmingCharacters(in: .whitespacesAndNewlines)
        let watching = movie.isEmpty ? "" : " during \(movie)"
        let game = store.game
        let bingos = game.winningLines.count
        return "My Mistletoe Movie Bingo score\(watching): \(game.score) \(game.score == 1 ? "square" : "squares") marked and \(bingos) \(bingos == 1 ? "bingo" : "bingos") on card \(game.cardNumberText) (\(store.mode.title)). What did you get?"
    }

    private var shareText: String {
        let movie = store.movie.trimmingCharacters(in: .whitespacesAndNewlines)
        let watching = movie.isEmpty ? "" : " during \(movie)"
        let cards = store.session.players.indices
            .map { store.isTwoPlayer ? "\(store.name(for: $0)) is on card \(store.game(for: $0).cardNumberText)" : "I'm on card \(store.game(for: $0).cardNumberText)" }
            .joined(separator: ", ")
        return "Play Mistletoe Movie Bingo with me\(watching)! \(cards) (\(store.mode.title)). Open the app, tap Enter a card number, and type it in."
    }

    private func startRename(_ player: Int) {
        nameEntry = store.name(for: player)
        renamingPlayer = player
    }

    private func setTwoPlayer(_ on: Bool) {
        if on {
            store.setTwoPlayer(true)
        } else if store.isTwoPlayer && store.game(for: 1).hasPlayerMarks {
            request(.solo)
        } else {
            store.setTwoPlayer(false)
        }
    }

    // MARK: Changes that clear cards

    private func request(_ change: PendingChange) {
        if change.needsConfirmation(store) {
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
        case .solo: store.setTwoPlayer(false)
        }
        pendingChange = nil
    }
}

/// How to divide a wide screen into two panes.
struct SplitColumns: Equatable {
    var leading: CGFloat
    var gap: CGFloat
    var trailing: CGFloat

    /// Narrowest pane that still fits a comfortable card.
    static let minimumPaneWidth: CGFloat = 320

    /// Splits at the fold on an unfolded iPhone Duo, or down the middle on any screen at least
    /// 700 points wide (iPad, iPhone in landscape). Returns nil for a single column.
    @MainActor
    static func make(in proxy: GeometryProxy) -> SplitColumns? {
        make(size: proxy.size, fold: verticalFold(in: proxy))
    }

    /// The layout decision on its own, so it can be tested without a device.
    static func make(size: CGSize, fold: CGRect?) -> SplitColumns? {
        if let fold, fold.height >= fold.width {
            let leading = max(fold.minX, 0)
            let trailing = max(size.width - fold.maxX, 0)
            if leading >= minimumPaneWidth && trailing >= minimumPaneWidth {
                return SplitColumns(leading: leading, gap: fold.width, trailing: trailing)
            }
        }
        guard size.width >= 700 else { return nil }
        let half = (size.width / 2).rounded(.down)
        return SplitColumns(leading: half, gap: 0, trailing: size.width - half)
    }

    /// The iPhone Duo fold in the proxy's coordinates, or nil on other devices and older iOS.
    /// `includeInactive` reports the fold even while the screen is flat, so nothing sits on the crease.
    @MainActor
    private static func verticalFold(in proxy: GeometryProxy) -> CGRect? {
        if #available(iOS 27.1, *) {
            return proxy.reservedRegions(kind: .division, options: [.includeInactive]).first?.frame
        }
        return nil
    }
}

enum PendingChange: Equatable {
    case newCard
    case clear
    case mode(CardMode)
    case cardNumber(Int)
    case solo

    @MainActor
    func needsConfirmation(_ store: GameStore) -> Bool {
        switch self {
        case .cardNumber: store.game.hasPlayerMarks
        case .solo: store.game(for: 1).hasPlayerMarks
        default: store.anyPlayerMarks
        }
    }

    @MainActor
    func question(_ store: GameStore) -> String {
        let twoPlayer = store.isTwoPlayer
        switch self {
        case .newCard: return twoPlayer ? "Deal new cards for both players?" : "Deal a new card?"
        case .clear: return twoPlayer ? "Clear both cards?" : "Clear every mark on this card?"
        case .mode: return "Switch card style? This deals new cards."
        case .cardNumber(let n):
            let who = twoPlayer ? "\(store.name(for: store.activePlayer)) " : ""
            return "Switch \(who)to card \(String(format: "%04ld", n))?"
        case .solo: return "Go back to one player?"
        }
    }

    @MainActor
    func detail(_ store: GameStore) -> String {
        switch self {
        case .solo: "\(store.name(for: 1))'s card and marks will be removed."
        case .cardNumber: "Marks on this card will be cleared. The movie title stays."
        default: store.isTwoPlayer
            ? "Marks on both cards will be cleared. Names and the movie title stay."
            : "Your marks on this card will be cleared. The movie title stays."
        }
    }

    var confirmLabel: String {
        switch self {
        case .newCard: "Deal"
        case .clear: "Clear marks"
        case .mode, .cardNumber: "Switch"
        case .solo: "Remove player 2"
        }
    }
}

// MARK: Cards

/// One player's card: name (in two-player mode), the grid, and the score line.
struct CardView: View {
    let player: Int
    let onRename: (Int) -> Void

    @Environment(GameStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The square shown enlarged over the card, if any.
    @State private var zoomed: Int?

    var body: some View {
        let game = store.game(for: player)
        VStack(spacing: 10) {
            if store.isTwoPlayer {
                HStack(spacing: 8) {
                    PlayerBadge(player: player)
                    Text(store.name(for: player))
                        .font(Theme.body(.headline, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Spacer()
                    Button { onRename(player) } label: {
                        Image(systemName: "pencil")
                            .frame(width: 44, height: 36)
                    }
                    .foregroundStyle(Theme.muted)
                    .accessibilityLabel("Rename \(store.name(for: player))")
                }
                .accessibilityElement(children: .contain)
            }

            if game.miraclePending {
                MiracleBar()
            } else if let action = store.action, action.player == player {
                SwapBar(action: action, swapsLeft: game.preSwapsLeft) {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { store.action = nil }
                }
            } else if game.preSwapOpen {
                SwapBar(action: nil, swapsLeft: game.preSwapsLeft) {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { store.action = .swap(player: player) }
                }
            }

            BingoGridView(player: player) { index in
                if game.miraclePending {
                    store.useMiracle(on: index, player: player)
                } else if store.action?.player == player {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8)) {
                        store.actionTap(index, player: player)
                    }
                } else {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { zoomed = index }
                }
            }

            HStack(spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Score")
                    Text("\(game.score)")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.berry)
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Score \(game.score)")
                Text("\(game.winningLines.count) \(game.winningLines.count == 1 ? "bingo" : "bingos")")
                    .monospacedDigit()
                Spacer(minLength: 4)
                if store.action?.player != player && game.tradeOpen {
                    Button("Trade 2 for 1") {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { store.action = .trade(player: player, give: []) }
                    }
                    .font(Theme.body(.footnote, weight: .semibold))
                    .foregroundStyle(Theme.pine)
                    .accessibilityLabel("Trade two marked squares for one new square")
                }
                Text("CARD \(game.cardNumberText)")
                    .font(.system(.footnote, design: .monospaced, weight: .medium))
                    .accessibilityLabel("Card number \(game.seed)")
            }
            .font(Theme.body(.footnote))
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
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
            CandyStripe(color: Theme.playerColor(store.isTwoPlayer ? player : 0))
                .frame(height: 5)
                .padding(.horizontal, 18)
                .accessibilityHidden(true)
        }
        .overlay {
            if let index = zoomed, store.cells(for: player).indices.contains(index) {
                ZoomedSquareView(
                    cell: store.cells(for: player)[index],
                    isMarked: game.marked[index],
                    isWinner: game.winningSquares.contains(index),
                    isMiracle: game.miracle == index,
                    foundMiracle: game.marked[index] && game.miracleTrigger == index,
                    onToggle: {
                        close()
                        store.toggle(index, player: player)
                    },
                    onClose: close
                )
                .transition(reduceMotion ? .opacity : .scale(scale: 0.85).combined(with: .opacity))
            }
        }
        .onChange(of: store.activePlayer) { _, _ in zoomed = nil }
        .onChange(of: game.seed) { _, _ in zoomed = nil }
    }

    private func close() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { zoomed = nil }
    }
}

/// A small colored circle with the player's number, so the two cards differ by more than color.
struct PlayerBadge: View {
    let player: Int

    var body: some View {
        Text("\(player + 1)")
            .font(.system(size: 13, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 24, height: 24)
            .background(Circle().fill(Theme.playerColor(player)))
            .accessibilityHidden(true)
    }
}

/// Two players on a narrow screen: whose card is showing, with each player's score. Tap to switch.
struct Scoreboard: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<2, id: \.self) { p in
                scoreButton(p)
            }
        }
    }

    private func scoreButton(_ p: Int) -> some View {
        let game = store.game(for: p)
        let selected = store.activePlayer == p
        let bingos = game.winningLines.count
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { store.selectPlayer(p) }
        } label: {
            HStack(spacing: 8) {
                PlayerBadge(player: p)
                VStack(alignment: .leading, spacing: 1) {
                    Text(store.name(for: p))
                        .font(Theme.body(.subheadline, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Text("Score \(game.score) · \(bingos) \(bingos == 1 ? "bingo" : "bingos")")
                        .font(Theme.body(.caption))
                        .foregroundStyle(Theme.muted)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? Theme.playerColor(p).opacity(0.16) : Theme.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Theme.playerColor(p) : Theme.line, lineWidth: selected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(store.name(for: p)), score \(game.score), \(bingos) bingos")
        .accessibilityHint(selected ? "Showing this card" : "Double-tap to show this card")
        .accessibilityAddTraits(selected ? .isSelected : [])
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

/// The candy-cane edge along the top of a card.
struct CandyStripe: View {
    var color: Color = Theme.berry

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
                context.fill(stripe, with: .color(color))
                x += 16
            }
        }
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 4, bottomTrailingRadius: 4))
    }
}

#Preview("Solo") {
    ContentView()
        .environment(GameStore(defaults: UserDefaults(suiteName: "preview-solo")!))
}

#Preview("Two players") {
    let store = GameStore(defaults: UserDefaults(suiteName: "preview-two")!)
    store.setTwoPlayer(true)
    return ContentView()
        .environment(store)
}
