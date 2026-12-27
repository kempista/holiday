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
        XCTAssertEqual(ids, ["t67","t87","u32","t85","u26","t62","t44","t12","u1","t13","t28","t95","free","t77","t7","u2","t33","t20","t82","u34","u12","t76","t61","t79","t66"])
    }

    func testBigScreenCardMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 42, mode: .deep).map(\.id)
        XCTAssertEqual(ids, ["r16","b29","r27","r32","b4","b49","b7","r1","b76","r45","r18","r22","free","b55","r48","r7","b28","b65","b80","b48","r4","r30","b26","r39","b56"])
    }

    func testHighestCardNumberMatchesWebVersion() {
        let ids = BingoDeck.deal(seed: 9999, mode: .classic).map(\.id)
        XCTAssertEqual(ids, ["t91","t77","t32","t70","t29","t58","t34","u26","t75","u30","u22","u16","free","t61","t63","u28","t33","t47","t80","t73","t50","t6","u34","t1","t98"])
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
        XCTAssertEqual(Squares.smallTown.count, 99)
        XCTAssertEqual(Squares.smallTownMore.count, 39)
        XCTAssertEqual(Squares.bigScreen.count, 61)
        XCTAssertEqual(Squares.movieNods.count, 24)
        XCTAssertEqual(Squares.bigScreenRare.count, 49)
    }

    func testSmallTownCardsAreTVRomanceOnly() {
        let pool = Set(Squares.smallTown + Squares.smallTownMore + [Squares.smallTownFree])
        for seed in 1...200 {
            let cells = BingoDeck.deal(seed: seed, mode: .classic)
            XCTAssertFalse(cells.contains(where: \.isRare))
            XCTAssertTrue(cells.allSatisfy { pool.contains($0.text) })
            XCTAssertEqual(cells.filter { Squares.smallTown.contains($0.text) }.count, 18)
        }
    }

    func testBigScreenCardsAreForAnyHolidayMovie() {
        let pool = Set(Squares.bigScreen + Squares.movieNods + Squares.bigScreenRare + [Squares.bigScreenFree])
        var sawClassic = false
        for seed in 1...200 {
            let cells = BingoDeck.deal(seed: seed, mode: .deep)
            XCTAssertTrue(cells.allSatisfy { pool.contains($0.text) })
            XCTAssertEqual(cells.filter(\.isRare).count, 12)
            XCTAssertFalse(cells.contains { $0.isRare && Squares.movieNods.contains($0.text) })
            if cells.contains(where: { Squares.movieNods.contains($0.text) }) { sawClassic = true }
        }
        XCTAssertTrue(sawClassic)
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

    func testExtraBingosCountUp() {
        XCTAssertEqual(Celebration.lineMessage(1), "That's five in a row. Somewhere a small-town mayor is beaming.")
        XCTAssertEqual(Celebration.lineMessage(2), "That's a second one. The inn has one room left, and you're sharing it.")
        XCTAssertEqual(Celebration.lineMessage(3), "That's a third one. The festival is saved and the developer leaves town.")
        XCTAssertEqual(Celebration.lineMessage(4), "That's a fourth one. At this point you could write these movies.")
        XCTAssertEqual(Celebration.lineMessage(7), "That's a seventh one. At this point you could write these movies.")
    }

    func testEveryBingoEarnsAChristmasCookie() {
        var game = BingoGame.fresh(seed: 10, mode: .classic)
        for i in 0..<5 { game.toggle(i) }
        XCTAssertEqual(Celebration.forGame(game).prize, "You've earned a Christmas cookie!")
        for i in [5, 6, 7, 8, 9] { game.toggle(i) }
        XCTAssertEqual(Celebration.forGame(game).prize, "That's 2 Christmas cookies earned!")
        for i in 0..<25 where !game.marked[i] { game.toggle(i) }
        XCTAssertEqual(Celebration.forGame(game).prize, "You've earned the whole plate of Christmas cookies!")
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


final class MiracleTests: XCTestCase {
    // Expected positions come from miracleTrigger in docs/index.html.
    func testHiddenSquareMatchesWebVersion() {
        XCTAssertEqual(BingoDeck.miracleTrigger(seed: 1225, mode: .classic), 19)
        XCTAssertEqual(BingoDeck.miracleTrigger(seed: 42, mode: .deep), 10)
        XCTAssertEqual(BingoDeck.miracleTrigger(seed: 9999, mode: .classic), 7)
        XCTAssertEqual(BingoDeck.miracleTrigger(seed: 1, mode: .deep), 14)
    }

    func testHiddenSquareIsNeverTheFreeSquare() {
        for mode in CardMode.allCases {
            for seed in 1...2000 {
                let t = BingoDeck.miracleTrigger(seed: seed, mode: mode)
                XCTAssertTrue((0..<25).contains(t))
                XCTAssertNotEqual(t, BingoDeck.freeIndex)
            }
        }
    }

    func testMarkingTheHiddenSquareUnlocksOneFreePick() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)
        let trigger = game.miracleTrigger
        XCTAssertFalse(game.miraclePending)
        game.toggle(trigger)
        XCTAssertTrue(game.miraclePending)

        let pick = trigger == 0 ? 1 : 0
        XCTAssertFalse(game.useMiracle(on: trigger))   // already marked
        XCTAssertTrue(game.useMiracle(on: pick))
        XCTAssertEqual(game.miracle, pick)
        XCTAssertTrue(game.marked[pick])
        XCTAssertFalse(game.miraclePending)
        XCTAssertFalse(game.useMiracle(on: 24))        // only one free pick
    }

    func testThePickIsPermanent() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)
        let trigger = game.miracleTrigger
        let pick = trigger == 0 ? 1 : 0
        game.toggle(trigger)
        game.useMiracle(on: pick)

        XCTAssertFalse(game.toggle(pick))          // the blue square can't be unmarked
        XCTAssertTrue(game.marked[pick])

        game.toggle(trigger)                         // unmarking the hidden square keeps the pick
        XCTAssertEqual(game.miracle, pick)
        XCTAssertTrue(game.marked[pick])
        game.toggle(trigger)                         // and marking it again doesn't give another
        XCTAssertFalse(game.miraclePending)
    }

    func testNoPickWhenEverySquareIsMarked() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)
        for i in 0..<25 where i != BingoDeck.freeIndex { game.toggle(i) }
        XCTAssertTrue(game.isBlackout)
        XCTAssertFalse(game.miraclePending)
    }

    func testBlueSquareCountsTowardBingo() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)   // hidden square is 19 (row 4)
        let trigger = game.miracleTrigger
        let row = BingoDeck.lines.first { $0.contains(trigger) && $0 == $0.sorted() && $0.last! - $0.first! == 4 }!
        game.toggle(trigger)
        let others = row.filter { $0 != trigger && $0 != BingoDeck.freeIndex }
        game.useMiracle(on: others[0])
        for i in others.dropFirst() { game.toggle(i) }
        XCTAssertTrue(game.winningLines.contains(row))
    }

    func testOldSavesWithoutAMiracleStillLoad() throws {
        let json = #"{"seed":77,"mode":"deep","marked":[false,false,false,false,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,false,false,false],"movie":""}"#
        let game = try JSONDecoder().decode(BingoGame.self, from: Data(json.utf8))
        XCTAssertNil(game.miracle)
        XCTAssertTrue(game.isValid)
    }
}

@MainActor
final class MiracleStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "MovieBingoMiracleTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    func testFindingTheHiddenSquareOffersTheMiracle() {
        let store = GameStore(defaults: defaults)
        store.play(cardNumber: 1225)
        let trigger = store.game.miracleTrigger
        store.toggle(trigger)
        XCTAssertEqual(store.miracleOffer, 0)

        XCTAssertTrue(store.game.miraclePending)
        let pick = trigger == 0 ? 1 : 0
        store.useMiracle(on: pick, player: 0)
        XCTAssertNil(store.miracleOffer)
        XCTAssertEqual(store.game.miracle, pick)
        XCTAssertFalse(store.game.miraclePending)

        let relaunched = GameStore(defaults: defaults)
        XCTAssertEqual(relaunched.game.miracle, pick)
    }

    func testALineMadeByTheHiddenSquareIsCelebratedAfterThePick() {
        let store = GameStore(defaults: defaults)
        store.play(cardNumber: 1225)                 // hidden square is 19, at the end of row 15...19
        for i in [15, 16, 17, 18] { store.toggle(i) }
        store.celebration = nil
        store.toggle(19)
        XCTAssertEqual(store.miracleOffer, 0)        // the pick comes first
        XCTAssertNil(store.celebration)
        store.useMiracle(on: 0, player: 0)
        XCTAssertEqual(store.celebration?.title, "Bingo!")
    }

    func testNewCardClearsTheMiracle() {
        let store = GameStore(defaults: defaults)
        store.toggle(store.game.miracleTrigger)
        store.newCard()
        XCTAssertNil(store.miracleOffer)
        XCTAssertNil(store.game.miracle)
        XCTAssertFalse(store.game.miraclePending)
    }
}

final class ScoreTests: XCTestCase {
    private func session(_ marks: [[Int]]) -> BingoSession {
        var players: [Player] = []
        for (i, squares) in marks.enumerated() {
            var game = BingoGame.fresh(seed: 100 + i, mode: .classic)
            for s in squares { game.toggle(s) }
            players.append(Player(name: "P\(i + 1)", game: game))
        }
        return BingoSession(players: players, activePlayer: 0)
    }

    func testScoreCountsMarkedSquaresButNotTheFreeSquare() {
        var game = BingoGame.fresh(seed: 5, mode: .classic)
        XCTAssertEqual(game.score, 0)
        game.toggle(0); game.toggle(24)
        XCTAssertEqual(game.score, 2)
    }

    func testMostSquaresWinsWhenNobodyHasABingo() {
        let r = FinalResults(session([[0, 6], [0, 6, 8]]))
        XCTAssertEqual(r.leader.player, 1)
        XCTAssertFalse(r.isTie)
    }

    func testABingoBeatsMoreSquares() {
        let r = FinalResults(session([[0, 1, 2, 3, 4], [5, 7, 9, 15, 17, 19, 21]]))
        XCTAssertEqual(r.leader.player, 0)
        XCTAssertEqual(r.leader.bingos, 1)
    }

    func testSameBingosAndSquaresIsATie() {
        let r = FinalResults(session([[0, 6], [1, 7]]))
        XCTAssertTrue(r.isTie)
    }
}


/// A repeatable random number generator for swap tests.
private struct TestRNG: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

final class SwapTests: XCTestCase {
    func testUpToTenSwapsBeforeTheMovie() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)
        var rng = TestRNG(state: 1)
        let before = game.cells
        for i in 0..<10 { XCTAssertTrue(game.preSwap(i, using: &rng)) }
        XCTAssertFalse(game.preSwapOpen)
        XCTAssertFalse(game.preSwap(10, using: &rng))
        let after = game.cells
        XCTAssertEqual(Set(after.map(\.id)).count, 25)              // still no duplicates
        for i in 0..<10 {
            XCTAssertNotEqual(after[i].id, before[i].id)
            XCTAssertEqual(after[i].id.first, before[i].id.first)    // same list as the square it replaced
        }
        XCTAssertEqual(Array(after[10...]).map(\.id), Array(before[10...]).map(\.id))
    }

    func testMarkingASquareEndsPreMovieSwaps() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)
        var rng = TestRNG(state: 2)
        XCTAssertTrue(game.preSwapOpen)
        game.toggle(3)
        XCTAssertFalse(game.preSwapOpen)
        XCTAssertFalse(game.preSwap(5, using: &rng))
    }

    func testTradeGivesUpTwoMarkedSquaresForOneNewSquare() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)
        var rng = TestRNG(state: 3)
        for i in [0, 6, 13] { game.toggle(i) }
        XCTAssertTrue(game.tradeOpen)
        let old24 = game.cells[24].id
        XCTAssertTrue(game.trade(give: [0, 6], replace: 24, using: &rng))
        XCTAssertFalse(game.marked[0])
        XCTAssertFalse(game.marked[6])
        XCTAssertTrue(game.marked[13])
        XCTAssertNotEqual(game.cells[24].id, old24)
        XCTAssertEqual(game.score, 1)
    }

    func testBingoSquaresCantBeTraded() {
        var game = BingoGame.fresh(seed: 1225, mode: .classic)
        var rng = TestRNG(state: 4)
        for i in [0, 1, 2, 3, 4, 6, 8] { game.toggle(i) }
        XCTAssertFalse(game.isTradeable(0))
        XCTAssertFalse(game.trade(give: [0, 6], replace: 24, using: &rng))
        XCTAssertTrue(game.trade(give: [6, 8], replace: 24, using: &rng))
        XCTAssertEqual(game.winningLines.count, 1)
    }

    func testSwapsAreSavedAndOldSavesStillLoad() throws {
        var game = BingoGame.fresh(seed: 77, mode: .deep)
        var rng = TestRNG(state: 5)
        game.preSwap(4, using: &rng)
        let decoded = try JSONDecoder().decode(BingoGame.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(decoded.cells, game.cells)
        XCTAssertEqual(decoded.preSwapsLeft, BingoDeck.maxPreSwaps - 1)

        let old = #"{"seed":77,"mode":"deep","marked":[false,false,false,false,false,false,false,false,false,false,false,false,true,false,false,false,false,false,false,false,false,false,false,false,false],"movie":""}"#
        let legacy = try JSONDecoder().decode(BingoGame.self, from: Data(old.utf8))
        XCTAssertNil(legacy.swaps)
        XCTAssertEqual(legacy.preSwapsLeft, BingoDeck.maxPreSwaps)
    }
}

@MainActor
final class SwapStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "MovieBingoSwapTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    func testSwappingAndTradingThroughTheStore() {
        let store = GameStore(defaults: defaults)
        store.play(cardNumber: 1225)
        store.action = .swap(player: 0)
        let old = store.cells(for: 0)[2].id
        store.actionTap(2, player: 0)
        XCTAssertNotEqual(store.cells(for: 0)[2].id, old)

        store.action = nil
        for i in [0, 6, 13] { store.toggle(i) }
        store.action = .trade(player: 0, give: [])
        store.actionTap(0, player: 0)
        store.actionTap(6, player: 0)
        XCTAssertEqual(store.action, .trade(player: 0, give: [0, 6]))
        store.actionTap(24, player: 0)
        XCTAssertNil(store.action)
        XCTAssertEqual(store.game.score, 1)

        let relaunched = GameStore(defaults: defaults)
        XCTAssertEqual(relaunched.cells(for: 0), store.cells(for: 0))
    }
}
