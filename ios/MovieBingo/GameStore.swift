import Foundation
import Observation

/// Holds the cards in play, applies changes, and saves after each one.
@MainActor
@Observable
final class GameStore {
    private(set) var session: BingoSession
    /// The dealt squares for each player, cached because dealing shuffles every square.
    private(set) var cells: [[BingoCell]]
    /// Set when a move completes a new line; the view shows it and then clears it.
    var celebration: Celebration?
    /// Set to a player's index when they find their card's hidden Christmas Miracle square.
    var miracleOffer: Int?
    /// True while the end-of-movie scores are showing.
    var showingFinal = false
    /// Swapping squares before the movie, or trading two marked squares for a new one.
    var action: CardAction?
    /// Bingo count just before each player marked their hidden square, so a line it made is
    /// celebrated once the free pick is chosen.
    @ObservationIgnored private var linesBeforeMiracle: [Int: Int] = [:]

    @ObservationIgnored private let defaults: UserDefaults
    static let storageKey = "mistletoe-bingo-v12"
    /// Version 1.0 saved a single card under this key; it is read once and moved over.
    static let legacyStorageKey = "mistletoe-bingo-v2"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loaded = Self.load(from: defaults)
        session = loaded
        cells = loaded.players.map(\.game.cells)
    }

    // MARK: Reading

    var isTwoPlayer: Bool { session.isTwoPlayer }
    var activePlayer: Int { session.activePlayer }
    /// The card of the player whose turn it is on screen.
    var game: BingoGame { session.players[session.activePlayer].game }
    var mode: CardMode { session.mode }
    var movie: String { session.movie }

    // These clamp the index: a card animating out after two-player mode is turned off can still ask for player 2.
    func game(for player: Int) -> BingoGame { session.players[clamped(player)].game }
    func cells(for player: Int) -> [BingoCell] { cells[min(max(player, 0), cells.count - 1)] }
    func name(for player: Int) -> String { session.displayName(clamped(player)) }

    private func clamped(_ player: Int) -> Int { min(max(player, 0), session.players.count - 1) }

    var anyPlayerMarks: Bool { session.players.contains { $0.game.hasPlayerMarks } }

    // MARK: Moves

    /// Marks or unmarks a square on a player's card (the on-screen player by default).
    func toggle(_ index: Int, player: Int? = nil) {
        let p = player ?? session.activePlayer
        guard session.players.indices.contains(p) else { return }
        let linesBefore = session.players[p].game.winningLines.count
        let pendingBefore = session.players[p].game.miraclePending
        guard session.players[p].game.toggle(index) else { return }
        let game = session.players[p].game
        save()
        if !pendingBefore && game.miraclePending && index == game.miracleTrigger {
            // The player picks right away; any line this made is celebrated after the pick.
            linesBeforeMiracle[p] = linesBefore
            if isTwoPlayer { session.activePlayer = p; save() }
            miracleOffer = p
        } else if game.winningLines.count > linesBefore {
            celebration = Celebration.forPlayer(p, in: session)
        }
    }

    /// Marks an open square for free with the player's Christmas Miracle.
    func useMiracle(on index: Int, player: Int) {
        guard session.players.indices.contains(player) else { return }
        let linesBefore = linesBeforeMiracle.removeValue(forKey: player) ?? session.players[player].game.winningLines.count
        guard session.players[player].game.useMiracle(on: index) else { return }
        miracleOffer = nil
        save()
        if session.players[player].game.winningLines.count > linesBefore {
            celebration = Celebration.forPlayer(player, in: session)
        }
    }

    func selectPlayer(_ player: Int) {
        guard session.players.indices.contains(player), player != session.activePlayer else { return }
        session.activePlayer = player
        save()
    }

    func setMovie(_ title: String) {
        let trimmed = String(title.prefix(80))
        guard trimmed != session.movie else { return }
        for i in session.players.indices { session.players[i].game.movie = trimmed }
        save()
    }

    func rename(player: Int, to name: String) {
        guard session.players.indices.contains(player) else { return }
        session.players[player].name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(20))
        save()
    }

    /// Turns two-player mode on (dealing player 2 a different card) or off (removing player 2).
    func setTwoPlayer(_ on: Bool) {
        guard on != session.isTwoPlayer else { return }
        if on {
            let game = BingoGame.fresh(seed: session.unusedCardNumber(), mode: session.mode, movie: session.movie)
            session.players.append(Player(name: BingoSession.defaultNames[1], game: game))
            session.activePlayer = 0
        } else {
            session.players.removeLast(session.players.count - 1)
            session.activePlayer = 0
        }
        refreshCells()
        celebration = nil
        miracleOffer = nil
        linesBeforeMiracle = [:]
        action = nil
        save()
    }

    /// Deals every player a new random card in the current style. Keeps names and the movie.
    func newCard() {
        var used = Set<Int>()
        for i in session.players.indices {
            var n: Int
            repeat { n = Int.random(in: BingoDeck.cardNumbers) } while used.contains(n)
            used.insert(n)
            session.players[i].game = .fresh(seed: n, mode: session.mode, movie: session.movie)
        }
        finishSwitch()
    }

    /// Clears every player's marks and keeps their cards.
    func clearMarks() {
        for i in session.players.indices {
            let g = session.players[i].game
            session.players[i].game = .fresh(seed: g.seed, mode: g.mode, movie: g.movie)
        }
        finishSwitch()
    }

    /// Re-deals every player's card number in the other style.
    func setMode(_ mode: CardMode) {
        guard mode != session.mode else { return }
        for i in session.players.indices {
            let g = session.players[i].game
            session.players[i].game = .fresh(seed: g.seed, mode: mode, movie: g.movie)
        }
        finishSwitch()
    }

    /// Gives the on-screen player a specific card number. Returns false if it is out of range.
    @discardableResult
    func play(cardNumber: Int) -> Bool {
        guard BingoDeck.cardNumbers.contains(cardNumber) else { return false }
        let p = session.activePlayer
        session.players[p].game = .fresh(seed: cardNumber, mode: session.mode, movie: session.movie)
        finishSwitch()
        return true
    }

    private func finishSwitch() {
        refreshCells()
        celebration = nil
        miracleOffer = nil
        linesBeforeMiracle = [:]
        action = nil
        save()
    }

    // MARK: Swaps and trades

    /// Routes a tap on a square while swapping or trading.
    func actionTap(_ index: Int, player: Int) {
        guard let action, action.player == player, session.players.indices.contains(player) else { return }
        var rng = SystemRandomNumberGenerator()
        switch action {
        case .swap:
            if session.players[player].game.preSwap(index, using: &rng) {
                cells[player] = session.players[player].game.cells
                if !session.players[player].game.preSwapOpen { self.action = nil }
                save()
            }
        case .trade(_, let give):
            if give.contains(index) {
                self.action = .trade(player: player, give: give.filter { $0 != index })
            } else if give.count < 2 {
                if session.players[player].game.isTradeable(index) {
                    self.action = .trade(player: player, give: give + [index])
                }
            } else if session.players[player].game.trade(give: give, replace: index, using: &rng) {
                cells[player] = session.players[player].game.cells
                self.action = nil
                save()
            }
        }
    }

    private func refreshCells() {
        cells = session.players.map(\.game.cells)
    }

    // MARK: Saving

    private func save() {
        guard let data = try? JSONEncoder().encode(session) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func load(from defaults: UserDefaults) -> BingoSession {
        if let data = defaults.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(BingoSession.self, from: data),
           saved.isValid {
            return saved
        }
        if let data = defaults.data(forKey: legacyStorageKey),
           let old = try? JSONDecoder().decode(BingoGame.self, from: data),
           old.isValid {
            return .solo(old)
        }
        return .solo(.random())
    }
}


/// What a player is doing to their card besides marking squares.
enum CardAction: Equatable, Sendable {
    /// Swapping squares before the movie starts.
    case swap(player: Int)
    /// Trading in two marked squares (`give`) to replace one open square.
    case trade(player: Int, give: [Int])

    var player: Int {
        switch self {
        case .swap(let p), .trade(let p, _): p
        }
    }
}
