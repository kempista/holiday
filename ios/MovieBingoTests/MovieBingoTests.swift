import XCTest
@testable import MovieBingo

final class DeckTests: XCTestCase {
    // Expected values come from running the dealing code in docs/index.html under Node,
    // so these tests fail if the app and the web version ever deal different cards.

    func testRandomNumbersMatchWebVersion() {
        var rng = Mulberry32(seed: 1225 * 7919 + 1)
        let values = (0..<3).map { _ in rng.next() }
        XCTAssertEqual(values[0], 0.261398507049, accuracy: 1e-12)
        XCTAssertEqual(values[1], 0.472483068472, accuracy: 1e-12)
        XCTAssertEqual(values[2], 0.859707821393, accuracy: 1e-12)
    }

    func testClassicCardMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 1225, mode: .classic).map(\.id)
        XCTAssertEqual(ids, ["c81","c93","c75","c99","c14","c58","c76","c4","c21","c9","c67","c43","free","c65","c36","c50","c97","c22","c47","c44","c37","c102","c39","c13","c101"])
    }

    func testDeepCutCardMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 42, mode: .deep).map(\.id)
        XCTAssertEqual(ids, ["r15","c38","r83","c9","r60","r26","c14","r38","r63","r76","c40","c0","free","r37","c25","r27","c47","r2","r66","c45","r78","c61","r31","c26","r20"])
    }

    func testHighestCardNumberMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 9999, mode: .classic).map(\.id)
        XCTAssertEqual(ids, ["c44","c39","c92","c85","c63","c41","c28","c50","c87","c42","c7","c86","free","c32","c62","c71","c65","c34","c36","c6","c24","c68","c54","c74","c18"])
    }

    func testEveryCardHas24UniqueSquaresAndFreeCenter() {
        for mode in CardMode.allCases {
            for seed in [1, 2, 500, 1225, 9999] {
                let cells = BingoDeck.deal(seed: seed, mode: mode)
                XCTAssertEqual(cells.count, 25)
                XCTAssertTrue(cells[12].isFree)
                XCTAssertEqual(cells.filter(\.isFree).count, 1)
                XCTAssertEqual(Set(cells.map(\.id)).count, 25)
                XCTAssertEqual(cells.filter(\.isRare).count, mode.rareCount)
                XCTAssertEqual(cells.filter { !$0.isRare && !$0.isFree }.count, mode.commonCount)
            }
        }
    }

    func testSquareListsHaveNoDuplicates() {
        let all = Squares.common + Squares.movieNods + Squares.rare + Squares.movieDeepCuts
        XCTAssertEqual(Set(all).count, all.count)
        XCTAssertEqual(Squares.common.count, 80)
        XCTAssertEqual(Squares.movieNods.count, 24)
        XCTAssertEqual(Squares.rare.count, 66)
        XCTAssertEqual(Squares.movieDeepCuts.count, 24)
    }

    func testMovieNodsAreDealtAsCommonSquares() {
        var sawNod = false
        for seed in 1...200 {
            let cells = BingoDeck.deal(seed: seed, mode: .classic)
            XCTAssertFalse(cells.contains(where: \.isRare))
            for cell in cells where cell.isMovieNod {
                sawNod = true
                XCTAssertTrue(Squares.movieNods.contains(cell.text))
            }
        }
        XCTAssertTrue(sawNod)
    }

    func testMovieDeepCutsAreOnlyOnDeepCutsCards() {
        var sawDeepNod = false
        for seed in 1...200 {
            for cell in BingoDeck.deal(seed: seed, mode: .deep) where cell.isRare && cell.isMovieNod {
                sawDeepNod = true
                XCTAssertTrue(Squares.movieDeepCuts.contains(cell.text))
            }
            let classic = BingoDeck.deal(seed: seed, mode: .classic)
            XCTAssertFalse(classic.contains { Squares.movieDeepCuts.contains($0.text) })
        }
        XCTAssertTrue(sawDeepNod)
    }

    func testTwelveWinningLines() {
        XCTAssertEqual(BingoDeck.lines.count, 12)
        XCTAssertTrue(BingoDeck.lines.allSatisfy { $0.count == 5 })
        XCTAssertEqual(BingoDeck.lines.filter { $0.contains(12) }.count, 4)
    }
}

final class GameTests: XCTestCase {
    func testFreshGameHasOnlyFreeSquareMarked() {
        let game = BingoGame.fresh(seed: 10, mode: .classic)
        XCTAssertEqual(game.markedCount, 1)
        XCTAssertFalse(game.hasPlayerMarks)
        XCTAssertTrue(game.winningLines.isEmpty)
        XCTAssertEqual(game.cardNumberText, "0010")
    }

    func testFreeSquareCannotBeUnmarked() {
        var game = BingoGame.fresh(seed: 10, mode: .classic)
        XCTAssertFalse(game.toggle(12))
        XCTAssertTrue(game.marked[12])
    }

    func testRowColumnAndDiagonalWins() {
        var game = BingoGame.fresh(seed: 10, mode: .classic)
        for i in [0, 1, 2, 3] { game.toggle(i) }
        XCTAssertTrue(game.winningLines.isEmpty)
        game.toggle(4)
        XCTAssertEqual(game.winningLines, [[0, 1, 2, 3, 4]])

        // The middle column uses the free square.
        for i in [2, 7, 17, 22] where !game.marked[i] { game.toggle(i) }
        XCTAssertTrue(game.winningLines.contains([2, 7, 12, 17, 22]))

        for i in [6, 18, 24] { game.toggle(i) }
        XCTAssertTrue(game.winningLines.contains([0, 6, 12, 18, 24]))
        XCTAssertEqual(game.winningLines.count, 3)
    }

    func testBlackout() {
        var game = BingoGame.fresh(seed: 10, mode: .deep)
        for i in 0..<25 where i != 12 { game.toggle(i) }
        XCTAssertTrue(game.isBlackout)
        XCTAssertEqual(game.winningLines.count, 12)
        XCTAssertEqual(Celebration.forGame(game).title, "Blackout!")
    }

    func testCelebrationMentionsMovie() {
        var game = BingoGame.fresh(seed: 10, mode: .classic, movie: "Christmas on Cranberry Lane")
        for i in 0..<5 { game.toggle(i) }
        let c = Celebration.forGame(game)
        XCTAssertEqual(c.title, "Bingo!")
        XCTAssertTrue(c.message.hasSuffix("(Christmas on Cranberry Lane)"))
    }

    func testSaveFormatRoundTrips() throws {
        var game = BingoGame.fresh(seed: 77, mode: .deep, movie: "Snow Way Home")
        game.toggle(3)
        let decoded = try JSONDecoder().decode(BingoGame.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(decoded, game)
    }
}

@MainActor
final class StoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "MovieBingoTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    func testCompletingALineCelebrates() {
        let store = GameStore(defaults: defaults)
        store.play(cardNumber: 1225)
        for i in 0..<4 { store.toggle(i) }
        XCTAssertNil(store.celebration)
        store.toggle(4)
        XCTAssertEqual(store.celebration?.title, "Bingo!")
    }

    func testUnmarkingDoesNotCelebrate() {
        let store = GameStore(defaults: defaults)
        for i in 0..<5 { store.toggle(i) }
        store.celebration = nil
        store.toggle(4)
        XCTAssertNil(store.celebration)
    }

    func testGameIsRestoredAfterRelaunch() {
        let store = GameStore(defaults: defaults)
        store.play(cardNumber: 321)
        store.setMode(.deep)
        store.setMovie("A Very Maple Christmas")
        store.toggle(7)

        let relaunched = GameStore(defaults: defaults)
        XCTAssertEqual(relaunched.game, store.game)
        XCTAssertEqual(relaunched.cells, BingoDeck.deal(seed: 321, mode: .deep))
    }

    func testNewCardKeepsMovieAndClearsMarks() {
        let store = GameStore(defaults: defaults)
        store.setMovie("Mistletoe Mix-Up")
        store.toggle(0)
        store.newCard()
        XCTAssertEqual(store.game.movie, "Mistletoe Mix-Up")
        XCTAssertFalse(store.game.hasPlayerMarks)
    }

    func testOutOfRangeCardNumberIsRejected() {
        let store = GameStore(defaults: defaults)
        let before = store.game
        XCTAssertFalse(store.play(cardNumber: 0))
        XCTAssertFalse(store.play(cardNumber: 10_000))
        XCTAssertEqual(store.game, before)
    }

    func testDamagedSaveStartsFresh() {
        defaults.set(Data("not json".utf8), forKey: GameStore.storageKey)
        let store = GameStore(defaults: defaults)
        XCTAssertTrue(store.game.isValid)
        XCTAssertEqual(store.game.markedCount, 1)
    }

    func testVersionOneSaveIsMovedOver() throws {
        var old = BingoGame.fresh(seed: 404, mode: .deep, movie: "The Christmas Inn")
        old.toggle(2)
        defaults.set(try JSONEncoder().encode(old), forKey: GameStore.legacyStorageKey)
        let store = GameStore(defaults: defaults)
        XCTAssertFalse(store.isTwoPlayer)
        XCTAssertEqual(store.game, old)
    }
}

@MainActor
final class TwoPlayerTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "MovieBingoTwoPlayerTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    func testTurningOnTwoPlayerDealsADifferentCardWithSameStyleAndMovie() {
        let store = GameStore(defaults: defaults)
        store.setMode(.deep)
        store.setMovie("Holiday Hearts")
        store.setTwoPlayer(true)
        XCTAssertTrue(store.isTwoPlayer)
        XCTAssertNotEqual(store.game(for: 0).seed, store.game(for: 1).seed)
        XCTAssertEqual(store.game(for: 1).mode, .deep)
        XCTAssertEqual(store.game(for: 1).movie, "Holiday Hearts")
        XCTAssertEqual(store.cells.count, 2)
        XCTAssertEqual(store.name(for: 1), "Player 2")
    }

    func testEachPlayerMarksTheirOwnCard() {
        let store = GameStore(defaults: defaults)
        store.setTwoPlayer(true)
        store.toggle(0, player: 1)
        XCTAssertFalse(store.game(for: 0).marked[0])
        XCTAssertTrue(store.game(for: 1).marked[0])

        store.selectPlayer(1)
        store.toggle(3)
        XCTAssertTrue(store.game(for: 1).marked[3])
        XCTAssertFalse(store.game(for: 0).marked[3])
    }

    func testFirstBingoInTwoPlayerNamesTheWinner() {
        let store = GameStore(defaults: defaults)
        store.setTwoPlayer(true)
        store.rename(player: 1, to: "Sam")
        for i in 0..<5 { store.toggle(i, player: 1) }
        XCTAssertEqual(store.celebration?.eyebrow, "Sam is first to bingo!")

        store.celebration = nil
        for i in 0..<5 { store.toggle(i, player: 0) }
        XCTAssertEqual(store.celebration?.eyebrow, "Player 1")
    }

    func testMovieAndStyleStaySharedAcrossPlayers() {
        let store = GameStore(defaults: defaults)
        store.setTwoPlayer(true)
        store.setMovie("Snowed Inn")
        store.setMode(.deep)
        XCTAssertEqual(store.game(for: 0).movie, "Snowed Inn")
        XCTAssertEqual(store.game(for: 1).movie, "Snowed Inn")
        XCTAssertEqual(store.game(for: 0).mode, .deep)
        XCTAssertEqual(store.game(for: 1).mode, .deep)
    }

    func testNewCardsAreDifferentForEachPlayer() {
        let store = GameStore(defaults: defaults)
        store.setTwoPlayer(true)
        for _ in 0..<20 {
            store.newCard()
            XCTAssertNotEqual(store.game(for: 0).seed, store.game(for: 1).seed)
        }
    }

    func testCardNumberOnlyChangesTheShownPlayer() {
        let store = GameStore(defaults: defaults)
        store.setTwoPlayer(true)
        let first = store.game(for: 0).seed
        store.selectPlayer(1)
        store.play(cardNumber: 1225)
        XCTAssertEqual(store.game(for: 1).seed, 1225)
        XCTAssertEqual(store.game(for: 0).seed, first)
    }

    func testBlankNameFallsBackToDefault() {
        let store = GameStore(defaults: defaults)
        store.setTwoPlayer(true)
        store.rename(player: 0, to: "   ")
        XCTAssertEqual(store.name(for: 0), "Player 1")
    }

    func testTwoPlayerIsRestoredAfterRelaunch() {
        let store = GameStore(defaults: defaults)
        store.setTwoPlayer(true)
        store.rename(player: 0, to: "Alex")
        store.toggle(6, player: 1)
        store.selectPlayer(1)

        let relaunched = GameStore(defaults: defaults)
        XCTAssertEqual(relaunched.session, store.session)
        XCTAssertEqual(relaunched.activePlayer, 1)
        XCTAssertEqual(relaunched.cells[1], BingoDeck.deal(seed: store.game(for: 1).seed, mode: store.mode))
    }

    func testTurningTwoPlayerOffKeepsPlayerOne() {
        let store = GameStore(defaults: defaults)
        store.toggle(0)
        let mine = store.game
        store.setTwoPlayer(true)
        store.selectPlayer(1)
        store.setTwoPlayer(false)
        XCTAssertFalse(store.isTwoPlayer)
        XCTAssertEqual(store.activePlayer, 0)
        XCTAssertEqual(store.game, mine)
    }
}

final class SplitLayoutTests: XCTestCase {
    func testUnfoldedScreenSplitsAtTheFold() {
        // A vertical fold down the middle of an unfolded screen.
        let split = SplitColumns.make(size: CGSize(width: 820, height: 760), fold: CGRect(x: 405, y: 0, width: 10, height: 760))
        XCTAssertEqual(split, SplitColumns(leading: 405, gap: 10, trailing: 405))
    }

    func testFoldIsUsedEvenBelowTheWideScreenWidth() {
        let split = SplitColumns.make(size: CGSize(width: 680, height: 700), fold: CGRect(x: 340, y: 0, width: 0, height: 700))
        XCTAssertEqual(split, SplitColumns(leading: 340, gap: 0, trailing: 340))
    }

    func testHorizontalFoldFallsBackToHalves() {
        let split = SplitColumns.make(size: CGSize(width: 900, height: 700), fold: CGRect(x: 0, y: 345, width: 900, height: 10))
        XCTAssertEqual(split, SplitColumns(leading: 450, gap: 0, trailing: 450))
    }

    func testPhoneGetsOneColumn() {
        XCTAssertNil(SplitColumns.make(size: CGSize(width: 393, height: 852), fold: nil))
    }

    func testWideScreenWithoutFoldSplitsInHalf() {
        let split = SplitColumns.make(size: CGSize(width: 1024, height: 768), fold: nil)
        XCTAssertEqual(split, SplitColumns(leading: 512, gap: 0, trailing: 512))
    }
}
