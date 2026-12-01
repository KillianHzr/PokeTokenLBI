import XCTest
@testable import PokeTokenBar

/// The Advent calendar (issue #225): a box a day from December 1 to 24, each opened once; the boxes missed wait until
/// January 15 for a player whose app ran before Christmas; box 24 holds the Christmas Egg.
@MainActor
final class AdventCalendarTests: XCTestCase {
    private let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func at(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12, calendar: Calendar? = nil) -> Date {
        (calendar ?? utc).date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func store(now: Date, lastDate: String = "2026-12-01", _ edit: (inout CompanionState) -> Void = { _ in }) throws
        -> CompanionStore {
        var st = CompanionState()
        st.installBaselineSet = true
        st.lastDate = lastDate
        edit(&st)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("advent-\(UUID().uuidString).json")
        try JSONEncoder().encode(st).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return CompanionStore(provider: StubProvider(value: EvoLine(baseID: 1, tree: EvoNode(speciesID: 1, children: []),
                                                                     rarity: .common, names: [:])),
                              clock: { now }, fileURL: url)
    }

    /// Up to today's box in December; every box until January 15 for a player who came before Christmas; none after.
    func testTheBoxesOpenFromTheirDay() {
        func open(_ date: Date, came: Bool) -> ClosedRange<Int>? {
            AdventCalendar.openable(at: date, cameBeforeChristmas: came, calendar: utc)
        }
        XCTAssertNil(open(at(2026, 11, 30), came: true))
        XCTAssertEqual(open(at(2026, 12, 1, hour: 0), came: false), 1...1)
        XCTAssertEqual(open(at(2026, 12, 5), came: false), 1...5)
        XCTAssertEqual(open(at(2026, 12, 24, hour: 23), came: false), 1...24)
        XCTAssertNil(open(at(2026, 12, 25, hour: 0), came: false), "after Christmas, only for a player who came before")
        XCTAssertEqual(open(at(2026, 12, 25, hour: 0), came: true), 1...24)
        XCTAssertEqual(open(at(2027, 1, 15, hour: 23), came: true), 1...24, "January 15 included")
        XCTAssertNil(open(at(2027, 1, 16, hour: 0), came: true))
        XCTAssertEqual(AdventCalendar.season(of: at(2027, 1, 10), calendar: utc), 2026)
        XCTAssertNil(AdventCalendar.season(of: at(2027, 1, 16), calendar: utc))
        XCTAssertTrue(AdventCalendar.isBeforeChristmas(day: "2026-12-24", year: 2026))
        XCTAssertFalse(AdventCalendar.isBeforeChristmas(day: "2026-12-25", year: 2026))
        XCTAssertFalse(AdventCalendar.isBeforeChristmas(day: "2026-11-30", year: 2026))
        XCTAssertEqual(AdventCalendar.gifts.count, AdventCalendar.boxes)
        XCTAssertEqual(AdventCalendar.gifts(24), [.christmasEgg])
        XCTAssertFalse(AdventCalendar.gifts.joined().contains(.item(.masterBall, 1)), "the owner: too strong")
        XCTAssertFalse(AdventCalendar.gifts.joined().contains { if case .item(.treasureMap, _) = $0 { true } else { false } })
    }

    /// A box opens once, its gifts in the Bag; one to come stays shut; one missed opens later.
    func testABoxGivesItsGiftsOnce() throws {
        let s = try store(now: at(2026, 12, 5, calendar: .current))
        XCTAssertEqual(s.adventToday, 5)
        XCTAssertEqual(s.adventWaiting, [1, 2, 3, 4, 5])
        XCTAssertNil(s.openAdventBox(6), "box 6 opens tomorrow")
        XCTAssertEqual(s.openAdventBox(5), [.item(.sitrusBerry, 2), .item(.revive, 1)])
        XCTAssertEqual(s.itemCount(.sitrusBerry), 2)
        XCTAssertEqual(s.itemCount(.revive), 1)
        XCTAssertNil(s.openAdventBox(5), "once")
        XCTAssertEqual(s.itemCount(.sitrusBerry), 2)
        XCTAssertEqual(s.openAdventBox(1), [.item(.rareCandy, 2)], "a box missed opens later")
        XCTAssertEqual(s.adventWaiting, [2, 3, 4])
        let kept = try JSONDecoder().decode(CompanionState.self, from: JSONEncoder().encode(s.state))
        XCTAssertEqual(kept.advent?.opened, [1, 5])
        XCTAssertEqual(kept.advent?.year, 2026)
        XCTAssertEqual(kept.advent?.cameBeforeChristmas, true, "the app ran before Christmas")
    }

    /// Box 24 gives the Christmas Egg, counted as the year's: it no longer waits on its own.
    func testBoxTwentyFourGivesTheChristmasEgg() throws {
        let s = try store(now: at(2026, 12, 24, calendar: .current))
        XCTAssertFalse(s.eventEggs.contains { $0.egg == .christmas })
        XCTAssertEqual(s.openAdventBox(24), [.christmasEgg])
        XCTAssertEqual(s.itemCount(.christmasEgg), 1)
        XCTAssertTrue(s.state.claimedEventEggs.contains("christmas@2026"))
        XCTAssertNil(s.openAdventBox(24))
        XCTAssertEqual(s.itemCount(.christmasEgg), 1)
    }

    /// From December 25 to January 15 the boxes wait for a player whose app ran from December 1 to 24, the save's last
    /// day too (a previous version); not for one who came after.
    func testTheBoxesWaitUntilJanuaryForAPlayerWhoCameBefore() throws {
        let january = at(2027, 1, 10, calendar: .current)
        let came = try store(now: january, lastDate: "2026-12-20")
        XCTAssertEqual(came.adventWaiting.count, 24)
        XCTAssertNil(came.adventToday)
        XCTAssertEqual(came.openAdventBox(24), [.christmasEgg])
        let late = try store(now: january, lastDate: "2026-12-26")
        XCTAssertTrue(late.adventWaiting.isEmpty)
        XCTAssertNil(late.openAdventBox(3))
        let after = try store(now: at(2027, 1, 16, calendar: .current), lastDate: "2026-12-20")
        XCTAssertNil(after.adventProgress)
        XCTAssertTrue(after.adventWaiting.isEmpty)
    }

    /// Each season starts afresh: last year's boxes opened do not close this year's.
    func testANewSeasonStartsAfresh() throws {
        let s = try store(now: at(2027, 12, 3, calendar: .current)) {
            $0.advent = AdventProgress(year: 2026, opened: Set(1...24), cameBeforeChristmas: true)
        }
        XCTAssertEqual(s.adventWaiting, [1, 2, 3])
        XCTAssertNotNil(s.openAdventBox(1))
    }

    /// The Costume Egg boxes give one; an Uncommon Egg when every costume is collected.
    func testTheCostumeEggBox() throws {
        let s = try store(now: at(2026, 12, 6, calendar: .current))
        XCTAssertNotNil(s.costumeEggLot(month: 12), "a fresh save misses every costume")
        XCTAssertEqual(s.openAdventBox(6), [.costumeEgg])
        XCTAssertEqual(s.state.costumeEggs.count, 1)
        XCTAssertEqual(s.adventGifts(6), [.costumeEgg])
    }
}
