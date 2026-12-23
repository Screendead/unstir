// Copyright © 2026 Jack Lusher. All rights reserved.

import Foundation

/// The daily's share line.
enum Share {
    // The line links to the App Store page itself, with no hosted share page (Jack's call, 2026-12-07).
    /// The app's numeric App Store id, as App Store Connect's App Information shows it.
    static let appID: String? = "6836107086"
    /// App Store Connect's provider token, the `pt=` of any campaign link it generates: Apple counts a campaign's
    /// installs only with it, and generates no link until the app has been on sale, so the first build ships without.
    static let providerToken: String? = nil
    /// Daily #1, as `Level.daily`'s yyyymmdd: Monday 18 January 2027, whatever day the game launches (Jack's call,
    /// 2026-12-23). Before it the line names the date. Shared lines rest on it, so it never changes once out.
    static let firstDay: Int? = 2027_01_18

    /// The campaign App Store Connect files installs from shared lines under.
    static let campaign = "daily-share"

    /// The line's link: the App Store page, tagged so App Store Connect counts the installs it brings once the
    /// provider token is set.
    static let url = link(appID: appID, providerToken: providerToken)

    static func link(appID: String?, providerToken: String?) -> String {
        guard let appID else { return "" }
        let page = "https://apps.apple.com/app/id\(appID)"
        guard let providerToken else { return page }
        return "\(page)?pt=\(providerToken)&ct=\(campaign)"
    }

    /// The result as the game's three dots, filled then empty (Jack, 2026-11-11: the move-by-move squares read as
    /// nothing to a player who had finished every level): one solved, two at par, three clean.
    static func dots(clean: Bool, over: Int) -> String {
        let filled = clean ? 3 : over == 0 ? 2 : 1
        return String(repeating: "\u{25CF}", count: filled) + String(repeating: "\u{25CB}", count: 3 - filled)
    }

    /// The daily's number, counted in whole calendar days from `firstDay`, so a clock change never skips or repeats
    /// one; nil before it or while it is unset.
    static func number(_ ymd: Int, from firstDay: Int? = firstDay) -> Int? {
        guard let firstDay else { return nil }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        func date(_ v: Int) -> Date? { utc.date(from: DateComponents(year: v / 10000, month: v / 100 % 100, day: v % 100)) }
        guard let from = date(firstDay), let to = date(ymd), let days = utc.dateComponents([.day], from: from, to: to).day,
              days >= 0 else { return nil }
        return days + 1
    }

    /// The day of a daily's id, `daily-yyyymmdd`.
    static func day(of id: String) -> Int? {
        id.hasPrefix("daily-") ? Int(id.dropFirst(6)) : nil
    }

    /// The supporter mark's glyph, after the daily's name, as the menu draws it after the title.
    static let supporter = "\u{2726}"

    static func text(day: Int, moves: Int, par: Int, firstTry: Bool, clean: Bool, undos: Int, resets: Int,
                     supporter: Bool = false, firstDay: Int? = firstDay, url: String = url) -> String {
        let name = (number(day, from: firstDay).map { "Unstir #\($0)" }
            ?? String(format: "Unstir %04d-%02d-%02d", day / 10000, day / 100 % 100, day % 100))
            + (supporter ? " \(Self.supporter)" : "")
        // The words follow the device (Jack's call CAT5 = A); the name and the dots never change.
        var head = [name, dots(clean: clean, over: max(moves - par, 0))]
        if !firstTry { head.append(String(localized: "practice",
                                          comment: "Share line: a daily played after its first try")) }
        let moved = String(localized: "\(moves) moves", comment: "Moves played")
        head.append(String(localized: "\(moved) (par \(par))",
                           comment: "Share line: moves played, then the daily's par"))
        if clean { head.append(String(localized: "clean", comment: "Share line: solved with nothing wasted")) }
        if undos > 0 { head.append(String(localized: "\(undos) undos", comment: "Share line: undos taken")) }
        if resets > 0 { head.append(String(localized: "\(resets) resets", comment: "Share line: resets taken")) }
        var lines = [head.joined(separator: " \u{00B7} ")]
        if !url.isEmpty { lines.append(url) }
        return lines.joined(separator: "\n")
    }
}
