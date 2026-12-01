import Foundation

/// The Advent calendar (issue #225, the owner, 2026-12-01): a box a day from December 1 to 24, each opened once for its
/// gifts. A box opens from its day and waits; from December 25 to January 15 every box not opened still waits for a
/// player whose app ran on a day from December 1 to 24 ("si le mec s'est connecté au moins un jour avant le 25
/// décembre"). Box 24 holds the Christmas Egg, which no longer comes on its own (`EventEgg.claimable`).
enum AdventCalendar {
    static let boxes = 24
    /// The last day of January the boxes still wait, included.
    static let catchUpDay = 15

    enum Gift: Equatable, Sendable {
        case item(ItemKind, Int)
        /// A Costume Egg (`CompanionStore.costumeEggLot`): December's costumes while some are missing.
        case costumeEgg
        /// The Christmas Egg (`EventEgg.christmas`).
        case christmasEgg
    }

    /// Each box's gifts, from box 1 (the owner, 2026-12-01: no Treasure Map and no Master Ball, "trop cheat"; the
    /// Christmas Egg in box 24). The Sundays of 2026 (the 6th, 13th and 20th) give a little more.
    static let gifts: [[Gift]] = [
        [.item(.rareCandy, 2)],
        [.item(.mint, 1), .item(.oranBerry, 3)],
        [.item(.greatBall, 2)],
        [.item(.pokemonEgg, 1)],
        [.item(.sitrusBerry, 2), .item(.revive, 1)],
        [.costumeEgg],
        [.item(.rareCandy, 3)],
        [.item(.mint, 2)],
        [.item(.ultraBall, 1)],
        [.item(.uncommonEgg, 1)],
        [.item(.maxRevive, 1), .item(.sitrusBerry, 2)],
        [.item(.rareCandy, 3)],
        [.item(.silverCapsule, 1)],
        [.item(.wishingPiece, 1)],
        [.item(.ultraBall, 2)],
        [.item(.uncommonEgg, 1)],
        [.item(.rareCandy, 4)],
        [.item(.uncommonEgg, 1), .item(.mint, 1)],
        [.item(.rareEgg, 1)],
        [.costumeEgg, .item(.maxRevive, 2)],
        [.item(.rareCandy, 5)],
        [.item(.goldCapsule, 1)],
        [.item(.legendaryKey, 1)],
        [.christmasEgg],
    ]

    static func gifts(_ day: Int) -> [Gift] { (1...boxes).contains(day) ? gifts[day - 1] : [] }

    /// The calendar a date belongs to: December's year, or the year before from January 1 to 15. Nil the rest of the
    /// year.
    static func season(of date: Date, calendar: Calendar) -> Int? {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        if month == 12 { return year }
        if month == 1, day <= catchUpDay { return year - 1 }
        return nil
    }

    /// Whether `date` is from December 1 to 24: the app running then lets the boxes wait until January 15.
    static func isBeforeChristmas(_ date: Date, calendar: Calendar) -> Bool {
        let parts = calendar.dateComponents([.month, .day], from: date)
        return parts.month == 12 && (parts.day ?? 32) <= boxes
    }

    /// Whether a save's last day (`CompanionState.lastDate`, "2026-12-03") is from December 1 to 24 of `year`: a player
    /// whose previous version ran then came before Christmas too.
    static func isBeforeChristmas(day: String, year: Int) -> Bool {
        day >= "\(year)-12-01" && day <= "\(year)-12-24"
    }

    /// The boxes the player may open at `date`: up to today's from December 1 to 24, every box from December 25 to
    /// January 15 for a player who came before Christmas. Nil when none.
    static func openable(at date: Date, cameBeforeChristmas: Bool, calendar: Calendar) -> ClosedRange<Int>? {
        guard season(of: date, calendar: calendar) != nil else { return nil }
        let parts = calendar.dateComponents([.month, .day], from: date)
        if parts.month == 12, let day = parts.day, day <= boxes { return 1...day }
        return cameBeforeChristmas ? 1...boxes : nil
    }

    /// The day a box opens, at its start.
    static func date(of day: Int, year: Int, calendar: Calendar) -> Date? {
        calendar.date(from: DateComponents(year: year, month: 12, day: day))
    }
}

/// A season of the Advent calendar in the save: the boxes opened, and whether the app ran before Christmas.
struct AdventProgress: Codable, Sendable, Equatable {
    var year: Int
    var opened: Set<Int> = []
    var cameBeforeChristmas = false
    /// Boxes whose Costume Egg became an Uncommon Egg: every costume was collected already.
    var costumeEggSwapped: Set<Int> = []
}
