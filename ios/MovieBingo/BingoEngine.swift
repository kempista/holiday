import Foundation

/// The two card styles, shown as Small Town and Big Screen. The raw values ("classic", "deep")
/// match the web version and are kept so saved games and shared links keep working.
enum CardMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case classic
    case deep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .classic: "Small Town"
        case .deep: "Big Screen"
        }
    }

    /// What the style is for, shown under the style picker.
    var hint: String {
        switch self {
        case .classic: "Small Town is for a cozy made-for-TV Christmas romance."
        case .deep: "Big Screen is for any holiday movie, from Elf to Die Hard."
        }
    }

    /// The center square, always marked.
    var freeText: String { self == .classic ? Squares.smallTownFree : Squares.bigScreenFree }

    /// The groups a card is dealt from, in dealing order. Each gives `count` squares (24 in total).
    /// Must match MODES in docs/index.html exactly.
    var tiers: [DealTier] {
        switch self {
        case .classic:
            [
                DealTier(idPrefix: "t", count: 18, cells: Squares.smallTown.map { ($0, false) }),
                DealTier(idPrefix: "u", count: 6, cells: Squares.smallTownMore.map { ($0, false) }),
            ]
        case .deep:
            [
                DealTier(idPrefix: "b", count: 12,
                         cells: Squares.bigScreen.map { ($0, false) } + Squares.movieNods.map { ($0, false) }),
                DealTier(idPrefix: "r", count: 12, cells: Squares.bigScreenRare.map { ($0, true) }),
            ]
        }
    }

    /// Mixed into the seed so the same card number gives a different card in each style.
    var salt: UInt32 { self == .classic ? 1 : 2 }
}

/// One group of squares a card is dealt from: (text, isRare) for each.
struct DealTier: Sendable {
    let idPrefix: String
    let count: Int
    let cells: [(String, Bool)]
}

/// One square on a card.
struct BingoCell: Equatable, Identifiable, Sendable {
    /// The tier's prefix and position, such as "h12" or "s3", or "free" for the center.
    let id: String
    let text: String
    let isRare: Bool
    let isFree: Bool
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
    /// The hidden Christmas Miracle square: one of the 24 non-free squares, picked from the card
    /// number and style with its own random numbers so dealing is unaffected. Matches
    /// miracleTrigger in docs/index.html.
    static func miracleTrigger(seed: Int, mode: CardMode) -> Int {
        var rng = Mulberry32(seed: UInt32(truncatingIfNeeded: seed &* 7919) &+ mode.salt &+ 977)
        let k = Int((rng.next() * 24).rounded(.down))
        return k < freeIndex ? k : k + 1
    }

    /// How many squares a player may swap before the movie starts.
    static let maxPreSwaps = 10

    /// The square with this id ("t12", "r3"...) in a style's lists, or nil.
    static func cell(id: String, mode: CardMode) -> BingoCell? {
        guard let prefix = id.first, let index = Int(id.dropFirst()),
              let tier = mode.tiers.first(where: { $0.idPrefix == String(prefix) }),
              tier.cells.indices.contains(index) else { return nil }
        let (text, isRare) = tier.cells[index]
        return BingoCell(id: id, text: text, isRare: isRare, isFree: false)
    }

    static func deal(seed: Int, mode: CardMode) -> [BingoCell] {
        var rng = Mulberry32(seed: UInt32(truncatingIfNeeded: seed &* 7919) &+ mode.salt)
        var picked: [BingoCell] = []
        for tier in mode.tiers {
            let cells = tier.cells.enumerated().map { offset, cell in
                BingoCell(id: "\(tier.idPrefix)\(offset)", text: cell.0, isRare: cell.1, isFree: false)
            }
            picked += shuffled(cells, using: &rng).prefix(tier.count)
        }
        var cells = shuffled(picked, using: &rng)
        cells.insert(BingoCell(id: "free", text: mode.freeText, isRare: false, isFree: true), at: freeIndex)
        return cells
    }
}

/// Everything about the card in play. Saved after every change.
struct BingoGame: Codable, Equatable, Sendable {
    var seed: Int
    var mode: CardMode
    var marked: [Bool]
    var movie: String
    /// The square picked with this card's Christmas Miracle, shown in blue. Nil until it is used.
    var miracle: Int? = nil
    /// Squares the player swapped out: card position -> square id. Optional so older saves load.
    var swaps: [Int: String]? = nil
    /// Swaps used before the movie started.
    var preSwaps: Int? = nil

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
            && (miracle.map { (0..<25).contains($0) && $0 != BingoDeck.freeIndex } ?? true)
    }

    /// The hidden square that unlocks this card's Christmas Miracle.
    var miracleTrigger: Int { BingoDeck.miracleTrigger(seed: seed, mode: mode) }

    /// True when the hidden square is marked but the free pick hasn't been made yet. The player
    /// must pick before anything else on the card. False if no open square is left to pick.
    var miraclePending: Bool { miracle == nil && marked[miracleTrigger] && marked.contains(false) }

    /// The dealt card with the player's swaps applied.
    var cells: [BingoCell] {
        var cells = BingoDeck.deal(seed: seed, mode: mode)
        for (index, id) in swaps ?? [:] where cells.indices.contains(index) && index != BingoDeck.freeIndex {
            if let cell = BingoDeck.cell(id: id, mode: mode) { cells[index] = cell }
        }
        return cells
    }

    // MARK: Swaps and trades

    /// Before the movie (nothing marked yet), up to `BingoDeck.maxPreSwaps` squares can be swapped.
    var preSwapOpen: Bool { !hasPlayerMarks && (preSwaps ?? 0) < BingoDeck.maxPreSwaps }
    var preSwapsLeft: Int { BingoDeck.maxPreSwaps - (preSwaps ?? 0) }

    /// A square that can be given up in a trade: marked, not free, not the miracle pick, not in a bingo.
    func isTradeable(_ index: Int) -> Bool {
        marked.indices.contains(index) && marked[index] && index != BingoDeck.freeIndex
            && index != miracle && !winningSquares.contains(index)
    }

    /// True when two squares can be given up and an open square is left to replace.
    var tradeOpen: Bool {
        !miraclePending && marked.indices.filter(isTradeable).count >= 2 && marked.contains(false)
    }

    /// Replaces the square at `index` with a random one from the same list that isn't on the card.
    @discardableResult
    mutating func swapOut(_ index: Int, using rng: inout some RandomNumberGenerator) -> Bool {
        let current = cells
        guard current.indices.contains(index), index != BingoDeck.freeIndex,
              let prefix = current[index].id.first,
              let tier = mode.tiers.first(where: { $0.idPrefix == String(prefix) }) else { return false }
        let onCard = Set(current.map(\.id))
        let options = tier.cells.indices.map { "\(tier.idPrefix)\($0)" }.filter { !onCard.contains($0) }
        guard let pick = options.randomElement(using: &rng) else { return false }
        var updated = swaps ?? [:]
        updated[index] = pick
        swaps = updated
        return true
    }

    /// Swaps an open square before the movie starts. Returns false once swapping is closed.
    @discardableResult
    mutating func preSwap(_ index: Int, using rng: inout some RandomNumberGenerator) -> Bool {
        guard preSwapOpen, marked.indices.contains(index), !marked[index] else { return false }
        guard swapOut(index, using: &rng) else { return false }
        preSwaps = (preSwaps ?? 0) + 1
        return true
    }

    /// Gives up two marked squares (they are unmarked) to replace one open square with a new one.
    @discardableResult
    mutating func trade(give: [Int], replace: Int, using rng: inout some RandomNumberGenerator) -> Bool {
        guard give.count == 2, give[0] != give[1], give.allSatisfy(isTradeable),
              marked.indices.contains(replace), !marked[replace], replace != BingoDeck.freeIndex else { return false }
        for g in give { marked[g] = false }
        swapOut(replace, using: &rng)
        return true
    }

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

    /// One point per marked square, not counting the free center. The blue miracle square counts.
    var score: Int { marked.indices.filter { $0 != BingoDeck.freeIndex && marked[$0] }.count }

    /// Marks or unmarks a square. The free square and the Christmas Miracle square are locked;
    /// returns false for them.
    @discardableResult
    mutating func toggle(_ index: Int) -> Bool {
        guard marked.indices.contains(index), index != BingoDeck.freeIndex, index != miracle else { return false }
        marked[index].toggle()
        return true
    }

    /// Uses the Christmas Miracle to mark an open square for free. The pick is permanent.
    /// Returns false if the miracle isn't available or the square is already marked.
    @discardableResult
    mutating func useMiracle(on index: Int) -> Bool {
        guard miraclePending, marked.indices.contains(index), !marked[index] else { return false }
        marked[index] = true
        miracle = index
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
    /// The Christmas cookie reward line shown under the message.
    var prize: String = ""

    /// First bingo, then "That's a second one", "That's a third one" and so on. Matches docs/index.html.
    private static let lineMessages = [
        "That's five in a row. Somewhere a small-town mayor is beaming.",
        "The inn has one room left, and you're sharing it.",
        "The festival is saved and the developer leaves town.",
        "At this point you could write these movies.",
    ]
    private static let ordinals = ["", "first", "second", "third", "fourth", "fifth", "sixth",
                                   "seventh", "eighth", "ninth", "tenth", "eleventh", "twelfth"]

    static func lineMessage(_ lines: Int) -> String {
        guard lines > 1 else { return lineMessages[0] }
        return "That's a \(ordinals[min(lines, 12)]) one. " + lineMessages[min(lines, lineMessages.count) - 1]
    }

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
            return Celebration(eyebrow: eyebrow, title: "Blackout!", message: "Every single square. Go ahead and propose by the gazebo." + suffix,
                               prize: "You've earned the whole plate of Christmas cookies!")
        }
        let title = lines <= 1 ? "Bingo!" : "Bingo ×\(lines)"
        let message = lineMessage(lines)
        let prize = lines <= 1 ? "You've earned a Christmas cookie!" : "That's \(lines) Christmas cookies earned!"
        return Celebration(eyebrow: eyebrow, title: title, message: message + suffix, prize: prize)
    }
}


/// The end-of-movie standings. A bingo beats no bingo, more bingos beat fewer, then the most
/// squares marked wins. Matches ranking() in docs/index.html.
struct FinalResults: Equatable, Sendable {
    struct Entry: Equatable, Sendable {
        let player: Int
        let bingos: Int
        let score: Int
    }

    /// Best first.
    let entries: [Entry]

    init(_ session: BingoSession) {
        entries = session.players.indices
            .map { Entry(player: $0, bingos: session.players[$0].game.winningLines.count, score: session.players[$0].game.score) }
            .sorted { ($0.bingos, $0.score) > ($1.bingos, $1.score) }
    }

    var leader: Entry { entries[0] }

    /// True when the top two have the same bingos and the same score.
    var isTie: Bool {
        entries.count > 1 && entries[1].bingos == leader.bingos && entries[1].score == leader.score
    }
}
