// Copyright © 2026 Jack Lusher. All rights reserved.

import SwiftUI

/// The daily archive: every past daily, opened by any purchase. Its days play as the daily they were, from
/// the frozen generator, and keep their bests under their own `daily-yyyymmdd` ids.
enum Archive {
    /// Days back-filled before daily #1, so the archive isn't empty on launch day (Jack's call, round 6).
    static let backFill = 30

    /// The archive's days, oldest first: from `backFill` days before daily #1 (`Share.firstDay`), or before today while
    /// that is unset, to yesterday. Today's daily stays on the menu. Local days on the Gregorian calendar, as the ids are.
    static func days(today: Date = .now, firstDay: Int? = Share.firstDay,
                     calendar: Calendar = Calendar(identifier: .gregorian)) -> [Date] {
        let now = calendar.startOfDay(for: today)
        let launch = firstDay.flatMap { calendar.date(from: DateComponents(year: $0 / 10000, month: $0 / 100 % 100, day: $0 % 100)) }
        // A first day still ahead, as on a build made before launch, back-fills from today.
        guard let first = calendar.date(byAdding: .day, value: -backFill, to: min(launch ?? now, now)) else { return [] }
        var days: [Date] = [], day = first
        while day < now, let next = calendar.date(byAdding: .day, value: 1, to: day) {
            days.append(day)
            day = next
        }
        return days
    }

    /// Any purchase opens it; so does the developer unlock, where it opens a pack's levels (`Pack.access`).
    static func opens(bought: Bool, unlocked: Bool = Best.unlocked, release: Bool = Build.release,
                      playtest: Bool = Build.playtest) -> Bool {
        bought || ((!release || playtest) && unlocked)
    }

    @MainActor static var open: Bool { opens(bought: Store.shared.bought) }

    /// A level's result: the archive's word for it, and how many marks it fills on a row (`ResultMarks.filled`).
    enum Mark: Equatable {
        case clean, par, over(Int), tried, unplayed

        init(_ best: Best?, started: Bool) {
            self = if let best { best.clean == true ? .clean : best.over == 0 ? .par : .over(best.over) }
                else { started ? .tried : .unplayed }
        }

        init(_ id: String) { self.init(Best.load(id), started: Best.started(id)) }

        var word: String {
            switch self {
            case .clean: String(localized: "clean", comment: "The archive's mark for a day solved with nothing wasted")
            case .par: String(localized: "par", comment: "The archive's mark for a day solved at par")
            case let .over(n): "+\(n)"
            case .tried: String(localized: "tried", comment: "The archive's mark for a day started, with no best")
            case .unplayed: ""
            }
        }

        var spoken: String {
            switch self {
            case .clean: String(localized: "clean", comment: "VoiceOver: a row's best, solved with nothing wasted")
            case .par: String(localized: "at par", comment: "VoiceOver: a row's best")
            case let .over(n): String(localized: "\(n) over par", comment: "VoiceOver: an archive day's best. Moves over par")
            case .tried: String(localized: "tried", comment: "VoiceOver: a row started, with no best")
            case .unplayed: String(localized: "not played", comment: "VoiceOver: a menu row with no best")
            }
        }

        var solved: Bool { ![.tried, .unplayed].contains(self) }

        @ViewBuilder var text: some View {
            switch self {
            case .clean: Text(word).fontWeight(.semibold).foregroundStyle(Color.lime).shadow(color: .lime, radius: 3) // loc: verbatim localized by word
            case .par: Text(word).foregroundStyle(Color.amber) // loc: verbatim localized by word
            case .over: Text(verbatim: word).foregroundStyle(Color.magenta)
            case .tried: Text(word).foregroundStyle(Color.text3) // loc: verbatim localized by word
            case .unplayed: Text(verbatim: " ")
            }
        }
    }
}
