import Foundation

/// The two card styles. The raw values match the web version's mode names.
enum CardMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case classic
    case deep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: "Classic"
        case .deep: "Deep cuts"
        }
    }

    /// How many common and rare squares a card of this style gets (24 in total).
    /// Classic uses only common moments; the rare ones appear only in Deep cuts.
    var commonCount: Int { self == .classic ? 24 : 10 }
    var rareCount: Int { self == .classic ? 0 : 14 }

    /// Mixed into the seed so the same card number gives a different card in each style.
    var salt: UInt32 { self == .classic ? 1 : 2 }
}

/// One square on a card.
struct BingoCell: Equatable, Identifiable, Sendable {
    /// "c12" for common square 12, "r3" for rare square 3, "free" for the center.
    /// Common numbering runs through `Squares.common` then `Squares.movieNods`;
    /// rare numbering runs through `Squares.rare` then `Squares.movieDeepCuts`.
    let id: String
    let text: String
    let isRare: Bool
    let isFree: Bool
    /// A nod to a famous holiday movie, shown with a small TV icon.
    var isMovieNod = false
}

/// The Mulberry32 generator, written to give exactly the same numbers as the
/// JavaScript in docs/index.html, so a card number deals the same card everywhere.
struct Mulberry32: Sendable {
    private var state: UInt32

    init(seed: UInt32) { state = seed }

    mutating func next() -> Double {
        state = state &+ 0x6D2B_79F5
        var t = state
        t = (t ^ (t >> 15)) &* (t | 1)
        t ^= t &+ ((t ^ (t >> 7)) &* (t | 61))
        return Double(t ^ (t >> 14)) / 4_294_967_296.0
    }
}

enum BingoDeck {
    static let cardNumbers = 1...9999
    static let freeIndex = 12

    /// The 12 ways to win: 5 rows, 5 columns, 2 diagonals. Same order as the web version.
    static let lines: [[Int]] = {
        var lines: [[Int]] = []
        for i in 0..<5 {
            lines.append((0..<5).map { i * 5 + $0 })
            lines.append((0..<5).map { $0 * 5 + i })
        }
        lines.append([0, 6, 12, 18, 24])
        lines.append([4, 8, 12, 16, 20])
        return lines
    }()

    static func shuffled<T>(_ items: [T], using rng: inout Mulberry32) -> [T] {
        var a = items
        guard a.count > 1 else { return a }
        for i in stride(from: a.count - 1, to: 0, by: -1) {
            let j = Int((rng.next() * Double(i + 1)).rounded(.down))
            a.swapAt(i, j)
        }
        return a
    }

    /// Deals the 25 squares for a card number and style. The free square is always in the center.
    static func deal(seed: Int, mode: CardMode) -> [BingoCell] {
        var rng = Mulberry32(seed: UInt32(truncatingIfNeeded: seed &* 7919) &+ mode.salt)
        let commons = shuffled(
            (Squares.common + Squares.movieNods).enumerated().map {
                BingoCell(id: "c\($0.offset)", text: $0.element, isRare: false, isFree: false,
                          isMovieNod: $0.offset >= Squares.common.count)
            },
            using: &rng
        ).prefix(mode.commonCount)
        let rares = shuffled(
            (Squares.rare + Squares.movieDeepCuts).enumerated().map {
                BingoCell(id: "r\($0.offset)", text: $0.element, isRare: true, isFree: false,
                          isMovieNod: $0.offset >= Squares.rare.count)
            },
            using: &rng
        ).prefix(mode.rareCount)
        var cells = shuffled(Array(commons) + Array(rares), using: &rng)
        cells.insert(BingoCell(id: "free", text: Squares.free, isRare: false, isFree: true), at: freeIndex)
        return cells
    }
}

/// Everything about the card in play. Saved after every change.
struct BingoGame: Codable, Equatable, Sendable {
    var seed: Int
    var mode: CardMode
    var marked: [Bool]
    var movie: String

    static func fresh(seed: Int, mode: CardMode, movie: String = "") -> BingoGame {
        var marked = Array(repeating: false, count: 25)
        marked[BingoDeck.freeIndex] = true
        return BingoGame(seed: seed, mode: mode, marked: marked, movie: movie)
    }

    static func random(mode: CardMode = .classic, movie: String = "") -> BingoGame {
        fresh(seed: Int.random(in: BingoDeck.cardNumbers), mode: mode, movie: movie)
    }

    /// False when a saved game is damaged and should be replaced.
    var isValid: Bool {
        marked.count == 25 && BingoDeck.cardNumbers.contains(seed)
    }

    var cells: [BingoCell] { BingoDeck.deal(seed: seed, mode: mode) }

    var cardNumberText: String { String(format: "%04ld", seed) }

    var markedCount: Int { marked.filter { $0 }.count }

    /// Squares marked by the player, not counting the free square.
    var hasPlayerMarks: Bool {
        marked.indices.contains { $0 != BingoDeck.freeIndex && marked[$0] }
    }

    var winningLines: [[Int]] {
        BingoDeck.lines.filter { line in line.allSatisfy { marked[$0] } }
    }

    var winningSquares: Set<Int> { Set(winningLines.joined()) }

    var isBlackout: Bool { marked.allSatisfy { $0 } }

    /// Marks or unmarks a square. The free square can't be changed; returns false for it.
    @discardableResult
    mutating func toggle(_ index: Int) -> Bool {
        guard marked.indices.contains(index), index != BingoDeck.freeIndex else { return false }
        marked[index].toggle()
        return true
    }
}

/// One person's card. In two-player mode there are two.
struct Player: Codable, Equatable, Sendable {
    var name: String
    var game: BingoGame
}

/// Everything saved between launches: one player, or two sharing one device.
/// Both players always share the card style and the movie title.
struct BingoSession: Codable, Equatable, Sendable {
    var players: [Player]
    var activePlayer: Int

    static let defaultNames = ["Player 1", "Player 2"]

    static func solo(_ game: BingoGame, name: String = defaultNames[0]) -> BingoSession {
        BingoSession(players: [Player(name: name, game: game)], activePlayer: 0)
    }

    var isTwoPlayer: Bool { players.count == 2 }
    var mode: CardMode { players[0].game.mode }
    var movie: String { players[0].game.movie }

    var isValid: Bool {
        (1...2).contains(players.count)
            && players.indices.contains(activePlayer)
            && players.allSatisfy { $0.game.isValid }
    }

    func displayName(_ index: Int) -> String {
        let name = players[index].name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? Self.defaultNames[index] : name
    }

    /// A random card number different from every card already in play.
    func unusedCardNumber() -> Int {
        let used = Set(players.map(\.game.seed))
        var n: Int
        repeat { n = Int.random(in: BingoDeck.cardNumbers) } while used.contains(n)
        return n
    }
}

/// The message shown when a new line is completed.
struct Celebration: Equatable, Identifiable, Sendable {
    let id = UUID()
    /// Small line above the title, used in two-player mode for whose bingo it is.
    let eyebrow: String?
    let title: String
    let message: String

    private static let lineMessages = [
        "That's a line. Somewhere a small-town mayor is beaming.",
        "Two lines. The inn has one room left, and you're sharing it.",
        "Three lines. The festival is saved and the developer leaves town.",
        "Another one. At this point you could write these movies.",
    ]

    static func forGame(_ game: BingoGame) -> Celebration {
        make(game: game, eyebrow: nil)
    }

    /// The celebration for the player at `index` in a session.
    static func forPlayer(_ index: Int, in session: BingoSession) -> Celebration {
        let game = session.players[index].game
        guard session.isTwoPlayer else { return forGame(game) }
        let name = session.displayName(index)
        let rival = session.players[1 - index].game
        let first = game.winningLines.count == 1 && rival.winningLines.isEmpty
        return make(game: game, eyebrow: first ? "\(name) is first to bingo!" : name)
    }

    private static func make(game: BingoGame, eyebrow: String?) -> Celebration {
        let lines = game.winningLines.count
        let movie = game.movie.trimmingCharacters(in: .whitespacesAndNewlines)
        let suffix = movie.isEmpty ? "" : " (\(movie))"
        if game.isBlackout {
            return Celebration(eyebrow: eyebrow, title: "Blackout!", message: "Every single square. Go ahead and propose by the gazebo." + suffix)
        }
        let title = lines <= 1 ? "Bingo!" : "Bingo ×\(lines)"
        let message = lineMessages[min(max(lines, 1), lineMessages.count) - 1]
        return Celebration(eyebrow: eyebrow, title: title, message: message + suffix)
    }
}
