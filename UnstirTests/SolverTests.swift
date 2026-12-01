// Copyright © 2026 Jack Lusher. All rights reserved.

import XCTest
@testable import Unstir

final class SolverTests: XCTestCase {
    /// Plays `play` on a real `Game`, or nil when a knob is off the slot the play names or the tank off its position.
    @MainActor private func game(_ play: Play, _ layout: Layout, _ scramble: [Twist], seized: Set<Int> = []) -> Game? {
        let level = Level(id: "test-solver", label: "", title: "", layout: layout, scramble: scramble, seized: seized,
                          motion: seized.isEmpty ? .none : .tank)
        // Flags set, so a play that turns the tank or stirs the swirl stores neither.
        let game = Game(level: level, tankTurned: true, swirled: true)
        for move in play.moves {
            switch move {
            case let .stir(knob, slot, steps):
                guard game.slot(of: knob) == slot else { return nil }
                game.commit(rod: knob, steps: steps)
            case let .turn(steps, to):
                game.turnTank(steps)
                guard (game.position % layout.order + layout.order) % layout.order == to else { return nil }
            case .wait: return nil
            }
        }
        return game
    }

    /// Whether `play` empties the stack on a real `Game` in the moves it counts, not by looking solved.
    @MainActor private func assertEmpties(_ play: Play?, _ layout: Layout, _ scramble: [Twist], seized: Set<Int> = [],
                                          _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
        guard let play, let game = game(play, layout, scramble, seized: seized) else {
            return XCTFail("no play, or one the game cannot follow \(message)", file: file, line: line)
        }
        XCTAssertEqual(game.stack, [], message, file: file, line: line)
        XCTAssertEqual(game.moves, play.count, message, file: file, line: line)
    }

    /// Tests that take seconds run only when UNSTIR_SLOW_TESTS=1 reaches the runner, which CI never sets.
    private func skipUnlessSlow() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["UNSTIR_SLOW_TESTS"] == "1",
                          "slow: run with TEST_RUNNER_UNSTIR_SLOW_TESTS=1")
    }

    private func assertOneMovePerEntry(_ levels: [Level]) {
        for level in levels {
            let solver = Solver(level.layout)
            XCTAssertEqual(solver.optimum(level.scramble), level.scramble.count, level.id)
            XCTAssertEqual(solver.park(level.scramble)?.count, level.scramble.count, level.id)
            XCTAssertEqual(solver.noLookahead(level.scramble)?.count, level.scramble.count, level.id)
        }
    }

    func testNothingSeizedTakesOneMovePerEntryOnEachLayout() {
        assertOneMovePerEntry(Layout.allCases.compactMap { layout in Level.plughole.first { $0.layout == layout } })
    }

    func testNothingSeizedTakesOneMovePerEntry() throws {
        try skipUnlessSlow()
        assertOneMovePerEntry(Level.plughole + Level.whirlpool)
    }

    /// Knob 0 is dead over slot 0, so its seam comes off under knob 1 a turn later.
    @MainActor func testADeadKnobCostsATurn() {
        let solver = Solver(.quad), stack = [Twist].parse("0:+3,2:-4", in: .quad)
        XCTAssertEqual(solver.optimum(stack, seized: [0]), 3)
        XCTAssertEqual(solver.park(stack, seized: [0])?.moves,
                       [.stir(knob: 2, slot: 2, steps: 4), .turn(steps: 1, to: 1), .stir(knob: 1, slot: 0, steps: -3)])
        XCTAssertEqual(solver.noLookahead(stack, seized: [0])?.count, 3)
        assertEmpties(solver.optimalPlay(stack, seized: [0]), .quad, stack, seized: [0])
    }

    /// Slot 0's seam is the only whole one. A turn of 2 parks dead knob 0 over clean slot 2 and brings every slot with
    /// a seam under a working knob; the nearest turn parks it over slot 3's seam, which then needs a second turn.
    func testParkRuleParksTheDeadKnobOverAFinishedRing() {
        let solver = Solver(.quad), stack = [Twist].parse("3:+2,1:+3,0:+4", in: .quad)
        XCTAssertEqual(solver.optimum(stack, seized: [0]), 4)
        XCTAssertEqual(solver.park(stack, seized: [0])?.moves, [.turn(steps: 2, to: 2), .stir(knob: 2, slot: 0, steps: -4),
                                                                .stir(knob: 3, slot: 1, steps: -3), .stir(knob: 1, slot: 3, steps: -2)])
        XCTAssertEqual(solver.noLookahead(stack, seized: [0])?.moves, [.turn(steps: 1, to: 1), .stir(knob: 1, slot: 0, steps: -4),
                                                                       .stir(knob: 2, slot: 1, steps: -3), .turn(steps: 1, to: 2),
                                                                       .stir(knob: 1, slot: 3, steps: -2)])
    }

    /// Two seized knobs on quad: the first turn's near way, +3, clears as many seams as the far way, +2, but leaves the
    /// tail needing a third turn. Every rule of thumb takes the near way however its ties go, so the level needs a plan,
    /// and the near way scores no worse than the far way until a lookahead of six moves.
    @MainActor func testTheFarFirstTurnNeedsAPlan() {
        let solver = Solver(.quad), stack = [Twist].parse("0:+3,2:+2,3:-4,0:+6,3:+7,1:-4,0:+7", in: .quad)
        let seized: Set<Int> = [0, 1]
        let optimal = solver.optimalPlay(stack, seized: seized)
        XCTAssertEqual(optimal?.count, 10)
        for rule in Solver.rules { XCTAssertEqual(solver.ties(stack, seized: seized, rule: rule)?.best.count, 11, "\(rule)") }
        XCTAssertEqual(solver.needsPlan(stack, seized: seized), true)
        let decoys = solver.decoys(stack, seized: seized, line: optimal!)
        XCTAssertEqual(decoys?.filter { $0.at == 0 }.map(\.survives), [6])
        XCTAssertEqual(decoys?.filter { $0.at == 0 }.map(\.move), [.turn(steps: -1, to: 3)])
        assertEmpties(optimal, .quad, stack, seized: seized)
    }

    /// No lookahead turns to the nearest and pays a second turn, but the park rule reaches the optimum, so no plan is
    /// needed. Both nearest turns are decoys, each refuted by a lookahead of three moves.
    func testARuleOfThumbAtTheOptimumNeedsNoPlan() {
        let solver = Solver(.quad), stack = [Twist].parse("3:+2,1:+3,0:+4", in: .quad)
        XCTAssertEqual(solver.ties(stack, seized: [0], rule: .nearest)?.best.count, 5)
        XCTAssertEqual(solver.ties(stack, seized: [0], rule: .oneVisit)?.best.count, 4)
        XCTAssertEqual(solver.needsPlan(stack, seized: [0]), false)
        let decoys = solver.decoys(stack, seized: [0], line: solver.optimalPlay(stack, seized: [0])!)
        XCTAssertEqual(decoys?.map(\.at), [0, 0])
        XCTAssertEqual(decoys?.map(\.survives), [3, 3])
    }

    /// The eye's big knobs only swap with each other.
    func testSeizingBothBigKnobsStrandsTheirSeams() {
        let solver = Solver(.eye), stack = [Twist].parse("0:+3", in: .eye)
        XCTAssertNil(solver.optimum(stack, seized: [0, 1]))
        XCTAssertNil(solver.park(stack, seized: [0, 1]))
        XCTAssertNil(solver.noLookahead(stack, seized: [0, 1]))
    }

    func testStirsOfOneSlotInARowAreOneMove() {
        let play = Play(moves: [.stir(knob: 0, slot: 0, steps: 1), .stir(knob: 0, slot: 0, steps: 2), .turn(steps: 1, to: 1),
                                .stir(knob: 3, slot: 0, steps: 1)])
        XCTAssertEqual(play.count, 3)
    }

    /// Slot 1's stir turned straight back drops out of the count, and shuts slot 0's stir before it, so slot 0's next
    /// turn is a move of its own.
    @MainActor func testAStirTurnedStraightBackIsNoMove() {
        let stack = [Twist].parse("0:+4", in: .tri)
        let play = Play(moves: [.stir(knob: 0, slot: 0, steps: -3), .stir(knob: 1, slot: 1, steps: 2),
                                .stir(knob: 1, slot: 1, steps: -2), .stir(knob: 0, slot: 0, steps: -1)])
        XCTAssertEqual(play.count, 2)
        assertEmpties(play, .tri, stack)
    }

    /// [2:-2, 1:-7, 2:+2] holds rod 3's disc still, so 3:+2 is whole under it, and untwisting it lets 2:-2 merge into
    /// 2:-8. One move takes two entries: rods-only overlap would say 5.
    @MainActor func testAWordThatHoldsADiscStillSavesAMove() {
        let solver = Solver(.quad), stack = [Twist].parse("2:-8,3:+2,2:-2,1:-7,2:+2", in: .quad)
        XCTAssertEqual(stack.count, 5)
        XCTAssertEqual(solver.optimum(stack), 4)
        assertEmpties(solver.optimalPlay(stack), .quad, stack)
    }

    /// A push can build such a word. Pushing 0:+3 in the first makes [0:-3, 3:-7, 0:+3], which holds rod 1's disc
    /// still, and pushing 0:-3 in the second makes [0:+3, 1:-5, 0:-3], which holds rod 3's. Each time the seam under it
    /// comes off and one of the entries above it merges away as it goes back on.
    @MainActor func testAPushThatHoldsADiscStillSavesAMove() {
        let cases: [(String, Set<Int>, Int)] = [
            ("3:-1,0:-7,1:+1,0:-3,3:-7", [2, 3], 7), ("0:-3,2:+2,3:-3,0:+3,1:-5,2:+2", [0, 1], 8),
        ]
        for (scramble, seized, optimum) in cases {
            let solver = Solver(.quad), stack = [Twist].parse(scramble, in: .quad)
            XCTAssertEqual(solver.untwistingPlay(stack, seized: seized)?.count, optimum + 1, scramble)
            XCTAssertEqual(solver.optimum(stack, seized: seized), optimum, scramble)
            assertEmpties(solver.optimalPlay(stack, seized: seized), .quad, stack, seized: seized, scramble)
        }
    }

    /// Any commit counts as a move here, pushes and partial merges too, and in some cases two joined commits to one
    /// slot: nothing clears these faster than the optimum. That holds only for these cases, as the push above shows.
    /// (layout, scramble, seized knobs, step counts a commit may take, commits joined into one move)
    private func assertNothingBeatsTheOptimum(_ cases: [(Layout, String, Set<Int>, [Int], Int)]) {
        for (layout, scramble, seized, steps, commits) in cases {
            let solver = Solver(layout), stack = [Twist].parse(scramble, in: layout)
            let optimum = solver.optimum(stack, seized: seized)!
            XCTAssertEqual(solver.exhaustive(stack, seized: seized, limit: optimum, steps: steps, commits: commits), optimum,
                           "\(layout) \(scramble) \(seized)")
        }
    }

    private static let anySteps = Array(-11...11).filter { $0 != 0 }

    func testTheOptimumMatchesAnExhaustiveSearchOnTheSmallestCase() {
        assertNothingBeatsTheOptimum([(.tri, "2:+3,0:-5", [1], Self.anySteps, 2)])
    }

    func testTheOptimumMatchesAnExhaustiveSearchOnTheSmallestSwirlCases() {
        assertNothingBeatsTheOptimum([
            (.triSwirl, "3:+2,0:-3", [1], Self.anySteps, 2), (.eyeSwirl, "4:+3,2:-2", [0], Self.anySteps, 2),
            (.quadSwirl, "1:+4,4:+3", [1], Self.anySteps, 1),
        ])
    }

    /// Hex's hub and its swirl, alone and with a ring rod, and swirl levels with a knob seized. The three-entry cases
    /// commit at most 5 steps either way, which keeps them to seconds.
    func testTheOptimumMatchesAnExhaustiveSearchOnSmallSwirlCases() throws {
        try skipUnlessSlow()
        let few = Array(-5...5).filter { $0 != 0 }
        assertNothingBeatsTheOptimum([
            (.quadSwirl, "0:+3,4:+4", [], Self.anySteps, 2), (.quadSwirl, "1:+4,4:+3", [1], Self.anySteps, 2),
            (.hexSwirl, "0:+3,7:-4", [], Self.anySteps, 1), (.hexSwirl, "7:+2,0:-5,2:+3", [], few, 1),
            (.hexSwirl, "0:+3,7:-4,2:+2", [3], few, 1), (.pentSwirl, "5:-3,2:+4,5:+5", [1], few, 1),
        ])
    }

    /// The swirl's maps fail to commute with every rod's but a hub on its own centre: hex's hub and its swirl turn each
    /// radius about one point, so they commute though their discs overlap. Between the other rods it is the overlap.
    func testTheSwirlInteractsWithEveryRodButTheHub() {
        for layout in Layout.swirls {
            let solver = Solver(layout), rods = layout.rods
            for i in rods.indices {
                for j in rods.indices {
                    let concentric = i != j && rods[i].x == rods[j].x && rods[i].y == rods[j].y
                    XCTAssertEqual(solver.interacts[i][j], layout.overlaps(i, j) && !concentric, "\(layout) \(i) \(j)")
                }
            }
        }
        XCTAssertFalse(Solver(.hexSwirl).interacts[0][Layout.hexSwirl.swirl!])
    }

    /// Each players' plays on a swirl layout empty the stack on a real `Game` in the moves they count: the optimum, the
    /// park rule under either parking and either tie, and no lookahead.
    @MainActor private func assertEveryPlayEmpties(_ solver: Solver, _ stack: [Twist], seized: Set<Int>, optimum: Int,
                                                   _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        let layout = solver.layout
        XCTAssertEqual(solver.optimum(stack, seized: seized), optimum, message, file: file, line: line)
        var plays = [solver.optimalPlay(stack, seized: seized), solver.noLookahead(stack, seized: seized)]
        for parking in [Solver.Parking.fewest, .all] {
            plays += [Solver.Tie.clockwise, .lowest].map { solver.park(stack, seized: seized, parking: parking, tie: $0) }
            let ties = solver.parkTies(stack, seized: seized, parking: parking)
            plays += [ties?.best, ties?.worst]
        }
        for play in plays { assertEmpties(play, layout, stack, seized: seized, message, file: file, line: line) }
    }

    /// With knobs seized as well, the swirl comes off at every position of the tank. On quad the seized knob's seam
    /// needs a turn; on hex the hub and the swirl merge through each other while a ring knob is seized.
    @MainActor func testSwirlPlaysWithSeizedKnobsEmptyTheStack() {
        let cases: [(Layout, String, Set<Int>, Int)] = [
            (.quadSwirl, "1:+4,4:+3", [1], 3), (.hexSwirl, "0:+3,7:-4,2:+2", [3], 3), (.hexSwirl, "7:+2,0:-5,2:+3", [2], 4),
            (.eyeSwirl, "4:+3,2:-2", [0], 2), (.triSwirl, "3:+2,0:-3,1:+4", [0], 4),
        ]
        let solvers = Dictionary(uniqueKeysWithValues: Set(cases.map(\.0)).map { ($0, Solver($0)) })
        for (layout, scramble, seized, optimum) in cases {
            assertEveryPlayEmpties(solvers[layout]!, .parse(scramble, in: layout), seized: seized, optimum: optimum,
                                   "\(layout) \(scramble)")
        }
    }

    /// Each vortex level's par, its entry count, is the optimum: no detour beats plain untwisting, which reaches it. Every
    /// player's play empties the stack on a real `Game` in the moves it counts, as dealt (the tank never turns, so the
    /// park rule and no lookahead untwist too) and with knob 1 seized, as a harnessed launch can seize it. Slow, as
    /// maelstrom's is: about 15 s in a Debug build, most of it the optimum's detour search on hex.
    @MainActor func testVortexParIsTheOptimum() throws {
        try skipUnlessSlow()
        let solvers = Dictionary(uniqueKeysWithValues: Layout.swirls.map { ($0, Solver($0)) })
        for level in Level.vortex {
            let solver = solvers[level.layout]!, stack = level.scramble
            XCTAssertEqual(level.par, stack.count, level.id)
            XCTAssertEqual(solver.untwistingPlay(stack)?.count, level.par, level.id)
            assertEveryPlayEmpties(solver, stack, seized: [], optimum: level.par, level.id)
            assertEveryPlayEmpties(solver, stack, seized: [1], optimum: solver.optimum(stack, seized: [1]) ?? -1,
                                   "\(level.id) seized [1]")
        }
    }

    /// First Stir's par is each scene's entry count: the solver's optimum, which plain untwisting reaches.
    @MainActor func testFirstStirParIsTheOptimum() {
        for level in Level.firstStir {
            let solver = Solver(level.layout), stack = level.scramble
            XCTAssertEqual(level.par, stack.count, level.id)
            XCTAssertEqual(solver.untwistingPlay(stack)?.count, level.par, level.id)
            assertEveryPlayEmpties(solver, stack, seized: [], optimum: level.par, level.id)
        }
    }

    func testTheOptimumMatchesAnExhaustiveSearchOnSmallCases() throws {
        try skipUnlessSlow()
        assertNothingBeatsTheOptimum([
            (.quad, "0:+3,2:-4", [0], Self.anySteps, 2),
            (.quad, "3:+2,1:+3,0:+4", [0], Self.anySteps, 1),
            (.tri, "2:+3,0:-5", [1], Self.anySteps, 2),
            (.quad, "2:-8,3:+2,2:-2,1:-7,2:+2", [], [-1, 1], 1),
            (.quad, "2:-8,3:+2,2:-2,1:-7,2:+2", [0], [-1, 1], 1),
        ])
    }

    /// The table in the Nightmare+ proposal, a level set since scrapped where N+k was whirlpool level k's scramble with
    /// some knobs seized, worked out on a port of the model where the tank had to end at home. Its optimum comes back
    /// exactly under that rule. Without it, the optimum drops by the final turn home, which N+9, N+10 and N+22 never
    /// needed, and no detour beats untwisting on any row. Which of two equally near positions the park rule turns to is
    /// Jack's call: clockwise leaves it over the optimum on N+12, N+21, N+22, N+23 and N+27, and the lower position,
    /// which the port took, only on N+22. That tie, not the port ranking first the turn that freed the most seams, is
    /// where the table's fairness came from.
    @MainActor func testTheOldTableAfterTheTurnHome() throws {
        try skipUnlessSlow()
        // (level, seized, old optimum, turn home, park rule clockwise, park rule to the lower position, no lookahead)
        let rows: [(Int, Set<Int>, Int, Int, Int, Int, Int)] = [
            (9, [1], 6, 0, 6, 6, 8), (10, [0], 10, 0, 10, 10, 11), (11, [0], 12, 1, 11, 11, 12),
            (12, [2], 16, 1, 17, 15, 18), (13, [3], 17, 1, 16, 16, 17), (19, [3], 14, 1, 13, 13, 16),
            (20, [2], 17, 1, 16, 16, 16), (21, [1, 4], 22, 1, 22, 21, 24), (22, [4], 21, 0, 25, 22, 25),
            (23, [2, 5], 18, 1, 18, 17, 19), (24, [3, 4], 20, 1, 19, 19, 21), (25, [3, 5], 25, 1, 24, 24, 27),
            (26, [1, 6], 28, 1, 27, 27, 30), (27, [4], 32, 1, 34, 31, 36),
        ]
        for (n, seized, old, turnHome, park, lower, noLookahead) in rows {
            let level = Level.whirlpool[n - 1], solver = Solver(level.layout), stack = level.scramble, id = "N+\(n)"
            XCTAssertEqual(solver.optimum(stack, seized: seized, home: true), old, id)
            XCTAssertEqual(solver.untwistingPlay(stack, seized: seized)?.count, old - turnHome, id)
            let plays = [solver.optimalPlay(stack, seized: seized), solver.park(stack, seized: seized),
                         solver.park(stack, seized: seized, tie: .lowest), solver.noLookahead(stack, seized: seized)]
            XCTAssertEqual(plays.map { $0?.count }, [old - turnHome, park, lower, noLookahead], id)
            for play in plays { assertEmpties(play, level.layout, stack, seized: seized, id) }
        }
    }

    /// Every way the park rule's ties go spans the two tie-breaks: on N+12 clockwise takes 17 and the lower position
    /// 15, and each play the spread names empties the stack in the moves it counts.
    @MainActor func testParkTiesSpanTheTieBreaks() {
        let level = Level.whirlpool[11], solver = Solver(level.layout), seized: Set<Int> = [2]
        for parking in [Solver.Parking.fewest, .all] {
            let ties = solver.parkTies(level.scramble, seized: seized, parking: parking)
            let breaks = [Solver.Tie.clockwise, .lowest].compactMap {
                solver.park(level.scramble, seized: seized, parking: parking, tie: $0)?.count
            }
            XCTAssertLessThanOrEqual(ties!.best.count, breaks.min()!, "\(parking)")
            XCTAssertGreaterThanOrEqual(ties!.worst.count, breaks.max()!, "\(parking)")
            assertEmpties(ties?.best, level.layout, level.scramble, seized: seized, "\(parking)")
            assertEmpties(ties?.worst, level.layout, level.scramble, seized: seized, "\(parking)")
        }
        XCTAssertEqual(solver.park(level.scramble, seized: seized)?.count, 17)
        XCTAssertEqual(solver.park(level.scramble, seized: seized, tie: .lowest)?.count, 15)
    }

    /// No tie to break: one position is nearest, so best and worst are the one play the rule makes.
    func testParkTiesWithoutATieAreThePark() {
        let solver = Solver(.quad), stack = [Twist].parse("3:+2,1:+3,0:+4", in: .quad)
        let ties = solver.parkTies(stack, seized: [0])
        XCTAssertEqual(ties?.best.moves, solver.park(stack, seized: [0])?.moves)
        XCTAssertEqual(ties?.worst.moves, ties?.best.moves)
    }

    /// Each maelstrom level's par is the optimum, and the optimal play empties the stack on a real `Game`. The levels
    /// that need a plan miss it by every rule of thumb, however its ties go (Jack, 2026-11-12: maelstrom is the last
    /// free tier and no longer promises that one does).
    @MainActor func testMaelstromParIsTheOptimum() throws {
        try skipUnlessSlow()
        let planned: Set<String> = ["M6", "M11", "M12", "M13", "M14", "M19", "M20", "M21", "M22",
                                       "M24", "M25", "M26", "M28", "M29", "M30"]
        for level in Level.maelstrom {
            let solver = Solver(level.layout), stack = level.scramble, seized = level.seized
            let optimal = try XCTUnwrap(solver.optimalPlay(stack, seized: seized), level.id)
            XCTAssertEqual(optimal.count, level.par, level.id)
            XCTAssertEqual(solver.needsPlan(stack, seized: seized, optimum: optimal.count), planned.contains(level.id),
                           level.id)
            assertEmpties(optimal, level.layout, stack, seized: seized, level.id)
        }
    }

    /// A line at par for each Charybdis level, by number, as `scripts/charybdis-levels.py line` prints it.
    static let charybdisLines = [
        "0:+3,2:-4,0:-3",
        "0:-2,2:-4,0:-3",
        "1:+3,3:-4,1:-3,0:+6,2:-2,0:-6",
        "3:+2,1:-5,3:-2,2:-3,3:-4",
        "4:-4,2:-1,4:+4,0:-2,4:+8,2:-2,4:-8",
        "3:+2,1:+2,3:+4,4:-4,2:+6,3:+7,2:+9,0:+3,4:+7,0:+7,2:-9",
        "1:+7,3:+5,1:-2,2:+7,4:-5,5:+2,4:-7,2:-10,0:-7,1:-3,2:+10,4:-5,2:-10,0:-5,5:-6,2:-2,4:+3,2:-2",
        "0:+2,5:+2,1:-5,3:+3,1:-2,5:+4,6:-6,0:-3,2:-6,5:-4,1:+2,3:-6,1:+5,5:-3,0:+2,5:-4,4:-2,0:+7,5:+7,1:+7,3:+3,1:-7,5:-9,6:+4,4:-3",
        "0:-5,1:+3,0:+7,1:-5,0:+5,3:-7,5:-2,6:-9,3:+7,4:+7,2:-3,3:+5,6:+9,5:-5,6:+5,5:+5,3:-7,1:+7,2:-6,1:+3,0:+2,6:+10,4:-7,6:-4,0:+6,6:+4,3:-3,4:+2,6:-4,1:+6",
        "3:-7,4:+3,3:-6,0:-4,4:+5,1:-5,4:-9,0:-2,4:+9,1:+7,0:+5,2:+3,0:-5,1:+7,0:+5,2:-6,0:-5,1:-6,4:-6,3:+5,0:+5,2:+5,0:-2,4:+6,1:-5,4:-6,0:+2,3:-7,2:-3,3:-3,2:-2,0:-5",
        "6:+1,3:+5,6:-1,2:-7,0:+4,2:+7,0:-3,1:-2,6:+2,4:-2,6:-2,5:-5,0:-5,5:-4,1:-4,0:-7,2:+6,1:+4,2:+2,1:+2,6:+1,3:-2,6:+1,4:+5,6:-9,5:+3,6:+9,4:+4,6:-11,2:-2,1:-3",
        "1:-9,4:+4,1:+9,2:+6,1:-9,4:+2,3:-5,4:-2,1:+9,2:+6,1:+3,4:+5,3:-3,4:-5,1:+5,2:-5,1:+7,4:+5,1:-10,0:+4,1:-2,3:+7,4:+7,1:+2,2:-8,1:-2,4:-11,0:-6,4:+5,3:-5,4:+6,2:+2,4:-6,0:+6",
        "1:+1,3:-4,6:+5,4:-5,6:-5,5:+3,3:-5,1:+5,0:-2,6:+5,4:+4,6:-8,5:+3,2:+5,1:+7,3:+2,2:-2,5:-5,6:-4,4:+7,6:-1,0:+7,5:+2,6:+4,3:+7",
        "1:+7,3:+6,1:+4,4:+2,1:-11,0:+4,1:+11,4:-5,1:-11,2:+2,0:-2,1:+2,2:+4,1:+5,3:-5,1:+4,4:+3,1:-9,2:-6,0:+4,1:+5,3:+8,1:-8,4:-5,0:+7,4:+6,1:-2,0:+7,1:+2,4:+7,1:+3",
        "3:-5,6:+6,1:+3,6:-2,3:+5,2:-2,3:+7,6:-5,5:-6,3:-7,0:-2,3:-5,6:+5,3:+5,2:+7,3:-2,4:+4,3:-3,6:-5,5:+4,6:+6,5:-4,1:-3,6:+2,1:-2,6:-3,2:+5,6:-2,3:+7,4:-5,0:-4,3:+5,6:-10,3:-2,2:-4,3:+2,6:+10,3:-2,0:-2",
        "2:-5,3:-4,2:-1,0:+2,2:+7,0:+3,1:+3,2:+6,3:+4,2:+1,1:+3,0:-4,1:+5,0:-4,2:-1,3:+6,2:+8,1:-4,2:-8,3:-2,2:+8,0:-5,1:+5,0:-5,1:-5",
        "1:+10,4:+6,1:-10,0:+2,2:+7,1:+10,4:+4,1:-10,0:-2,1:+10,4:+7,3:+2,4:-2,1:-10,0:+2,2:+2,0:+4,1:-7,0:+8,2:+6,0:-8,1:+5,3:+2,4:-4,1:-7,0:+8,3:+3,2:+6,3:-2,0:-2,1:+7,4:-7,3:+5,1:-7",
        "2:+2,4:-5,2:+1,1:-3,0:+7,1:-4,2:+11,4:-7,2:-8,0:+7,2:-4,4:+9,6:+3,4:-9,2:+4,0:+5,1:+6,2:+8,4:+2,1:+5,5:+6,1:-5,4:+7,6:+3,4:-2,2:-3,1:+5,5:-5,1:-5,0:+3,2:+3,4:-3,2:-6",
        "4:-4,0:+10,3:-4,0:-10,4:+2,0:-2,3:+1,0:+2,1:-5,0:-5,1:-7,0:-9,3:+2,2:+7,3:-2,0:+9,1:-7,0:+3,3:+6,0:+4,4:+7,0:-4,2:-4,3:-6,0:-1,1:+2,0:-11,3:-1,2:-2,3:-11,0:+11,1:-5,0:+1,3:+11,0:-1,4:-7,0:+1,2:-6,3:-3,0:+3",
        "1:-2,6:-5,4:+4,0:-4,6:+4,4:+2,3:-2,5:+10,2:+3,5:-5,0:+6,1:+6,0:+4,6:-4,1:+6,4:+3,1:-6,0:+7,5:-7,2:-4,1:-6,5:+3,4:+7,3:-2,5:+6,4:-7,1:+6,6:-4,5:+3,1:-8,2:-6,5:-3,3:-3",
        "1:+6,2:-2,4:+5,2:-3,3:-5,2:+9,0:+6,2:+6,4:-6,2:-8,3:+2,1:-7,2:+8,4:-6,2:-4,3:-7,2:+10,0:-7,2:-6,4:+4,2:+6,0:-4,2:-5,1:-2,2:+5,0:-6,2:-6,4:-2,2:+6,0:+4,2:+1,3:+6,1:+5,2:-7,4:+7,2:+6,0:+6,2:-2,3:-5",
        "4:+5,2:+4,1:+2,6:-2,2:-6,4:-7,3:-6,4:+5,0:+2,3:+4,4:-10,6:-7,2:-9,4:+10,5:+4,4:+2,2:+9,4:-2,0:+7,4:+2,2:-9,6:+5,4:+2,5:-6,4:+10,2:+9,4:-10,3:-3,0:-5,4:-2,0:-5,3:-7,2:+3,5:+2,2:-3,0:+3,1:+4,2:+3,5:+3,2:+3,3:+3",
        "1:+5,4:+2,1:-5,0:+9,2:+7,0:-7,1:+3,0:+7,3:-6,2:+3,0:-7,1:-2,0:+7,2:-6,0:-7,1:+4,4:+4,1:-1,0:+7,2:-3,0:-4,1:+1,4:+5,1:+3,0:+4,2:+2,3:+3,2:-5,0:-4,1:-6,0:-5,1:+3,4:+7,1:-8,0:-4",
        "4:-2,0:+5,5:+8,3:+4,2:+3,3:+3,5:-8,2:+6,0:+4,5:+6,6:-2,5:+8,1:+7,5:-8,0:-4,5:+8,1:+3,5:-3,6:+3,4:-4,5:+3,1:-2,5:-6,4:-3,0:+7,3:-4,5:+6,2:+3,1:+5,2:+6,5:-6,6:+3,5:+6,1:-7,5:-6,3:-7",
        "1:-3,4:-11,1:+3,2:-3,1:+9,4:+11,3:-2,4:+6,1:-9,0:-6,1:-3,4:-5,1:-2,2:-4,3:-6,0:-7,1:+2,2:+3,4:+6,0:-5,1:-3,0:-6,1:-9,4:-6,1:+9,2:+4,1:-9,4:+6,3:+3,4:-6,1:+9,2:+5,1:+3,4:+9,1:+4",
        "1:-2,6:+5,1:+9,4:+3,5:-3,3:+7,4:-7,1:-9,0:-2,5:-7,6:+4,1:-3,6:+9,2:-6,6:-9,5:+7,4:+7,1:-7,6:-2,0:+7,1:+7,4:-6,1:-4,0:+4,6:+11,3:-2,2:+3,3:-6,6:-11,0:-5,6:+11,2:+5,6:-11,1:+4,4:+4,1:-4",
        "1:-10,3:+6,5:+6,3:-6,1:+10,0:-7,6:+7,2:+2,1:+3,2:-1,4:-7,2:-4,0:-4,2:-4,1:+11,3:-7,1:-11,2:-6,1:+4,2:-7,0:+6,1:-5,3:+1,5:+3,3:-1,1:+5,0:-6,6:+6,1:-5,3:-6,2:+9,4:+3,2:-9,1:-1",
        "0:-4,5:+7,1:+6,6:+2,3:+5,6:-9,4:-2,1:+6,5:-3,2:+2,5:-3,1:+2,6:+9,3:-7,6:-3,0:+2,5:-4,6:+3,3:+2,6:-3,0:+3,5:+4,1:-5,6:+2,5:-7,0:+5,5:-2,6:+1,2:-5,3:-7,6:-1,1:+7,2:-5,5:-3,0:+4,5:+5",
        "5:+8,1:-6,5:-8,0:-7,4:-9,6:+6,2:-7,6:-6,4:+9,5:-4,0:-2,4:-9,6:+6,2:+3,6:-6,4:+9,5:-5,3:-5,0:+3,5:+5,1:+3,5:-5,4:+3,6:+6,2:+6,6:+1,4:+6,5:-2,4:+6,6:-7,5:+7,1:-5,5:-7,4:-9",
        "6:-2,0:+4,4:+2,5:-6,6:+6,2:+6,6:-6,0:-5,1:+9,3:-2,1:-9,0:+7,6:+6,4:+3,5:+2,1:+6,6:+2,5:+7,1:-3,0:-2,6:+10,2:+6,6:-10,1:-7,5:+6,6:+5,5:-2,0:+2,1:+1,3:-5,4:+4,5:-4,1:-1,0:-6,6:+7,0:-5,6:-2,2:+4,6:+2",
    ]

    /// Each Charybdis level opens with a ward locked, so its keys are never decoration, and its line at par plays on a
    /// real `Game` with the wards enforced, never refused, emptying the stack in par moves with the stack within the
    /// glass's limit all the way. That the line is the fewest is `testCharybdisParIsTheOptimum`'s, slow.
    @MainActor func testCharybdisLinesPlayAtPar() throws {
        XCTAssertEqual(Self.charybdisLines.count, Level.charybdis.count)
        for (level, text) in zip(Level.charybdis, Self.charybdisLines) {
            XCTAssertTrue(level.wards.contains { !$0.value.open(stack: level.scramble, dealt: level.scramble) }, level.id)
            let line = try text.split(separator: ",").map { move in
                let f = move.split(separator: ":")
                return Twist(rod: try XCTUnwrap(Int(f[0])), steps: try XCTUnwrap(Int(f[1])))
            }
            XCTAssertEqual(line.count, level.par, level.id)
            let game = Game(level: level, tankTurned: true, swirled: true, bank: (5, nil), storesProgress: false)
            var deepest = game.stack.count
            for t in line {
                let refused = game.wardRefusals
                game.commit(rod: t.rod, steps: t.steps)
                XCTAssertEqual(game.wardRefusals, refused, "\(level.id) refused \(t)")
                deepest = max(deepest, game.stack.count)
            }
            XCTAssertLessThanOrEqual(deepest, Tank.maxStack, level.id)
            XCTAssertTrue(game.solved, level.id)
            XCTAssertEqual(game.moves, level.par, level.id)
        }
    }

    /// Each Charybdis level's par is its optimum (`KeySolver`): its default counts, which every count from -12 to +12
    /// agrees with, where the deal has three entries or fewer, and otherwise the bounded optimum maelstrom's par is,
    /// whole entries off and keys to their marks. 75 s on the simulator in a Debug build (an optimised
    /// `scripts/charybdis-levels.py line` over all 30 takes about a minute), so slow.
    @MainActor func testCharybdisParIsTheOptimum() throws {
        try skipUnlessSlow()
        for level in Level.charybdis {
            let solver = KeySolver(level.layout, wards: level.wards, dealt: level.scramble)
            solver.deep = level.scramble.count > 3
            XCTAssertEqual(solver.solve(limit: level.par)?.count, level.par, level.id)
        }
    }

    /// A locked ward refuses a turn and costs nothing; its key on the mark opens it, a whole turn round being the same
    /// mark; and a turn turned straight back is always allowed.
    @MainActor func testAWardTurnsOnlyWhileItsKeyStandsOnTheMark() throws {
        let level = try XCTUnwrap(Level.charybdis.first)
        let ward = try XCTUnwrap(level.wards.first), game = Game(level: level, tankTurned: true, swirled: true, bank: (5, nil),
                                                                  storesProgress: false)
        XCTAssertEqual(game.kind(of: ward.key), .seized)
        game.commit(rod: ward.key, steps: -1)
        XCTAssertEqual(game.wardRefusals, 1)
        XCTAssertEqual(game.moves, 0)
        game.commit(rod: ward.value.key, steps: ward.value.mark + 12)
        XCTAssertEqual(game.kind(of: ward.key), .working, "a whole turn past the mark is the mark")
        game.commit(rod: ward.value.key, steps: -12)
        game.commit(rod: ward.key, steps: 2)
        game.commit(rod: ward.key, steps: -2)
        XCTAssertEqual(game.wardRefusals, 1, "turned straight back")
        game.commit(rod: ward.value.key, steps: 1)
        XCTAssertEqual(game.kind(of: ward.key), .seized)
        XCTAssertTrue(game.tankSpoken.contains("locked"), game.tankSpoken)
    }

    /// Past quad, playing by the park rule never goes more than a third of par, plus one, without a turn of the tank,
    /// so the seized knobs stay in the way to the end (Jack's playtest, 2026-10-24).
    func testMaelstromKeepsTheTankTurning() throws {
        for level in Level.maelstrom where level.layout != .quad {
            let play = try XCTUnwrap(Solver(level.layout).park(level.scramble, seized: level.seized), level.id)
            var runs = [0], last: Int?
            for move in play.moves {
                switch move {
                case .turn: runs.append(0); last = nil
                case .wait: last = nil
                case let .stir(_, slot, _):
                    if slot != last { runs[runs.count - 1] += 1 }
                    last = slot
                }
            }
            XCTAssertLessThanOrEqual(runs.max()!, (level.par + 2) / 3 + 1, level.id)
        }
    }

    /// At N+25's second blocked turn no position parks both seized knobs over finished rings, so the rule as worded
    /// turns to the nearest. Counting them instead parks one, two steps away, and reaches the optimum, 24, which the
    /// old table checks. Which reading is the rule is Jack's call.
    func testTwoSeizedKnobsParkAsFewAsTheyCan() {
        let level = Level.whirlpool[24], solver = Solver(level.layout), seized: Set<Int> = [3, 5]
        XCTAssertEqual(solver.park(level.scramble, seized: seized, parking: .fewest)?.count, 24)
        XCTAssertEqual(solver.park(level.scramble, seized: seized, parking: .all)?.count, 26)
        XCTAssertEqual(solver.park(level.scramble, seized: seized, parking: .fewest, tie: .lowest)?.count, 24)
        XCTAssertEqual(solver.park(level.scramble, seized: seized, parking: .all, tie: .lowest)?.count, 27)
    }

    private func noon(_ ymd: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: ymd / 10000, month: ymd / 100 % 100,
                                                                   day: ymd % 100, hour: 12))!
    }

    /// A frost day is dealt as any daily, draw for draw, then seizes the first pair in order that needs a plan, its par
    /// the optimum with the tank's turns; the optimal line empties it on a real `Game`.
    @MainActor func testAFrostDaySeizesItsPairAfterTheDraws() {
        let level = Level.daily(noon(20261015))
        XCTAssertEqual(level.layout, .quad)
        XCTAssertEqual(level.scramble, [Twist].parse("3:-3,1:+3,0:-4,1:+6,2:-6,1:+7,2:-8,0:+4,1:-8,3:-2,2:+5,0:+2,1:-6,0:+7",
                                                     in: .quad))
        XCTAssertEqual(level.seized, [0, 1])
        XCTAssertEqual(level.motion, .tank)
        XCTAssertEqual(level.par, 20)
        XCTAssertFalse(level.note.isEmpty)
        let solver = Solver(.quad)
        XCTAssertEqual(solver.frost(level.scramble)?.knobs, [0, 1])
        for pair in Solver.frostPairs(.quad).prefix { $0 != [0, 1] } {
            XCTAssertNotEqual(solver.untwistingPlay(level.scramble, seized: Set(pair)).flatMap {
                solver.needsPlan(level.scramble, seized: Set(pair), optimum: $0.count) }, true, "\(pair)")
        }
        assertEmpties(solver.optimalPlay(level.scramble, seized: level.seized), .quad, level.scramble, seized: level.seized)
    }

    /// A day no pair frosts is the daily as it always was.
    func testAPlainDayIsUnchanged() {
        let level = Level.daily(noon(20261001))
        XCTAssertNil(Solver(level.layout).frost(level.scramble))
        XCTAssertEqual(level.seized, [])
        XCTAssertEqual(level.motion, .none)
        XCTAssertNil(level.fixedPar)
        XCTAssertEqual(level.par, level.scramble.count)
        XCTAssertEqual(level.note, "")
    }

    /// `Frost.days` is the solver's verdict on every day it spans, and frosts no day outside it: about 3 min in a Debug
    /// simulator build, the slowest day (2028-03-23) 5 s of it.
    func testTheFrostTableIsTheSolversVerdict() throws {
        try skipUnlessSlow()
        let calendar = Calendar(identifier: .gregorian), clock = ContinuousClock()
        var date = noon(Frost.first), slowest = (ymd: 0, took: Duration.zero)
        while true {
            let ymd = Level.dailyDay(date)
            if ymd > Frost.last { break }
            let (layout, stack) = Layout.daily(ymd)
            var frost: (knobs: [Int], par: Int)?
            let took = clock.measure { frost = Solver(layout).frost(stack) }
            if took > slowest.took { slowest = (ymd, took) }
            XCTAssertEqual(frost?.knobs, Frost.days[ymd]?.knobs, "\(ymd)")
            XCTAssertEqual(frost?.par, Frost.days[ymd]?.par, "\(ymd)")
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
        XCTAssertTrue(Frost.days.keys.allSatisfy { (Frost.first...Frost.last).contains($0) })
        print("frost: slowest verdict \(slowest.ymd), \(slowest.took)")
    }
}
