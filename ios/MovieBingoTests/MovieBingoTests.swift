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

    func testSmallTownCardMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 1225, mode: .classic).map(\.id)
        XCTAssertEqual(ids, ["t76","t35","t77","u0","u16","t69","t49","t15","t38","t59","u37","u19","free","t58","t54","t10","u22","t32","t70","t78","t68","t72","t19","t30","u13"])
    }

    func testBigScreenCardMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 42, mode: .deep).map(\.id)
        XCTAssertEqual(ids, ["b24","r0","b39","r32","r31","r30","b4","r35","b44","b51","r16","r10","free","b5","b72","b17","r5","r11","r41","r33","b21","b35","b32","b6","r37"])
    }

    func testHighestCardNumberMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 9999, mode: .classic).map(\.id)
        XCTAssertEqual(ids, ["t51","u33","t21","t66","t8","t15","u18","t23","t57","t3","t19","u21","free","t49","u17","t46","t54","t42","u27","t76","t72","t60","u23","t32","t67"])
    }

    func testEveryCardHas24UniqueSquaresAndFreeCenter() {
        for mode in CardMode.allCases {
            XCTAssertEqual(mode.tiers.map(\.count).reduce(0, +), 24)
            for seed in [1, 2, 500, 1225, 9999] {
                let cells = BingoDeck.deal(seed: seed, mode: mode)
                XCTAssertEqual(cells.count, 25)
                XCTAssertTrue(cells[12].isFree)
                XCTAssertEqual(cells[12].text, mode.freeText)
                XCTAssertEqual(cells.filter(\.isFree).count, 1)
                XCTAssertEqual(Set(cells.map(\.id)).count, 25)
                XCTAssertEqual(Set(cells.map(\.text)).count, 25)
            }
        }
    }

    func testSquareListsHaveNoDuplicatesWithinAStyle() {
        let classic = Squares.smallTown + Squares.smallTownMore
        let deep = Squares.bigScreen + Squares.movieNods + Squares.bigScreenRare
        XCTAssertEqual(Set(classic).count, classic.count)
        XCTAssertEqual(Set(deep).count, deep.count)
        XCTAssertEqual(Squares.smallTown.count, 81)
        XCTAssertEqual(Squares.smallTownMore.count, 39)
        XCTAssertEqual(Squares.bigScreen.count, 49)
        XCTAssertEqual(Squares.movieNods.count, 24)
        XCTAssertEqual(Squares.bigScreenRare.count, 49)
    }

    func testSmallTownCardsAreTVRomanceOnly() {
        let pool = Set(Squares.smallTown + Squares.smallTownMore + [Squares.smallTownFree])
        for seed in 1...200 {
            let cells = BingoDeck.deal(seed: seed, mode: .classic)
            XCTAssertFalse(cells.contains { $0.isRare || $0.isMovieNod })
            XCTAssertTrue(cells.allSatisfy { pool.contains($0.text) })
            XCTAssertEqual(cells.filter { Squares.smallTown.contains($0.text) }.count, 18)
        }
    }

    func testBigScreenCardsAreForAnyHolidayMovie() {
        let pool = Set(Squares.bigScreen + Squares.movieNods + Squares.bigScreenRare + [Squares.bigScreenFree])
        var sawNod = false
        for seed in 1...200 {
            let cells = BingoDeck.deal(seed: seed, mode: .deep)
            XCTAssertTrue(cells.allSatisfy { pool.contains($0.text) })
            XCTAssertEqual(cells.filter(\.isRare).count, 12)
            XCTAssertFalse(cells.contains { $0.isRare && $0.isMovieNod })
            for cell in cells where cell.isMovieNod {
                sawNod = true
                XCTAssertTrue(Squares.movieNods.contains(cell.text))
            }
        }
        XCTAssertTrue(sawNod)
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
