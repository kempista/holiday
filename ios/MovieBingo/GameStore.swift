import Foundation
import Observation

/// Holds the card in play, applies changes, and saves after each one.
@MainActor
@Observable
final class GameStore {
    private(set) var game: BingoGame
    private(set) var cells: [BingoCell]
    /// Set when a move completes a new line; the view shows it and then clears it.
    var celebration: Celebration?

    @ObservationIgnored private let defaults: UserDefaults
    static let storageKey = "mistletoe-bingo-v2"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loaded = Self.load(from: defaults)
        game = loaded
        cells = loaded.cells
    }

    // MARK: Moves

    func toggle(_ index: Int) {
        let linesBefore = game.winningLines.count
        guard game.toggle(index) else { return }
        save()
        if game.winningLines.count > linesBefore {
            celebration = Celebration.forGame(game)
        }
    }

    func setMovie(_ title: String) {
        let trimmed = String(title.prefix(80))
        guard trimmed != game.movie else { return }
        game.movie = trimmed
        save()
    }

    /// Deals a random new card in the current style. Keeps the movie title.
    func newCard() {
        switchTo(seed: Int.random(in: BingoDeck.cardNumbers), mode: game.mode)
    }

    func clearMarks() {
        switchTo(seed: game.seed, mode: game.mode)
    }

    func setMode(_ mode: CardMode) {
        guard mode != game.mode else { return }
        switchTo(seed: game.seed, mode: mode)
    }

    /// Plays a specific card number. Returns false if the number is out of range.
    @discardableResult
    func play(cardNumber: Int) -> Bool {
        guard BingoDeck.cardNumbers.contains(cardNumber) else { return false }
        switchTo(seed: cardNumber, mode: game.mode)
        return true
    }

    private func switchTo(seed: Int, mode: CardMode) {
        game = .fresh(seed: seed, mode: mode, movie: game.movie)
        cells = game.cells
        celebration = nil
        save()
    }

    // MARK: Saving

    private func save() {
        guard let data = try? JSONEncoder().encode(game) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func load(from defaults: UserDefaults) -> BingoGame {
        if let data = defaults.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode(BingoGame.self, from: data),
           saved.isValid {
            return saved
        }
        return .random()
    }
}
