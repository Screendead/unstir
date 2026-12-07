// Copyright © 2026 Jack Lusher. All rights reserved.

import Foundation

/// A paid set of levels, outside the tier ladder: no pack best ever opens a tier. The raw value is the pack's level-id
/// prefix and `productID` is what StoreKit sells it as; bests and purchases are kept under both, so neither ever
/// changes (UnstirTests pins them).
enum Pack: String, CaseIterable, Sendable {
    case firstStir = "first-stir", lens, escapement, prism

    /// Never translated, as the App Store's names for the products aren't (Jack's call CAT1 = A).
    var name: String {
        switch self {
        case .firstStir: "First Stir"
        case .lens: "Lens"
        case .escapement: "Escapement"
        case .prism: "Prism"
        }
    }

    var prefix: String { rawValue }

    var productID: String {
        switch self {
        case .firstStir: "com.screendead.Unstir.pack.firststir"
        case .lens: "com.screendead.Unstir.pack.lens"
        case .escapement: "com.screendead.Unstir.pack.escapement"
        case .prism: "com.screendead.Unstir.pack.prism"
        }
    }

    /// The bundle's product, Triptych I, which grants `bundled`. Its id never changes once registered with Apple.
    static let triptychID = "com.screendead.Unstir.triptych1"

    /// What the bundle grants, fixed: a later pack never joins it, and a bundle after it holds three packs of its own
    /// under a new product (Jack's call M1 = B2, round 14).
    static let bundled: [Pack] = [.lens, .escapement, .prism]

    /// The every-pack pass (Jack, 2026-11-30 and 2026-12-01), which grants every pack by rule, never by a list: a pack
    /// added to `Pack` after the purchase is granted too. Its id never changes once registered with Apple.
    static let everyPackID = "com.screendead.Unstir.everypack"

    static var productIDs: [String] { [everyPackID] + sold().map(\.productID) + [triptychID] }

    /// Whether a Release build sells it. First Stir is out of v1, to be reworked (Jack, FS17), and Prism takes its place
    /// (PK1); a build outside Release keeps First Stir, so its levels, tests and films still run. Release also compiles
    /// its levels out (`FIRST_STIR`), leaving the case for its stored values.
    var ships: Bool { self != .firstStir }

    /// The packs a build sells.
    static func sold(release: Bool = Build.release) -> [Pack] { allCases.filter { !release || $0.ships } }

    /// "Lens and Escapement".
    static func named(_ packs: [Pack]) -> String {
        let names = packs.map(\.name)
        guard names.count > 1 else { return names.joined() }
        return String(localized: "\(names.dropLast().joined(separator: ", ")) and \(names.last!)",
                      comment: "Packs named in a list. Every name but the last, then the last")
    }

    /// Its levels counted by what they are, as its card and a completion say them.
    func counted(_ n: Int) -> String {
        switch self {
        case .firstStir: String(localized: "\(n) scenes", comment: "First Stir's levels, counted")
        case .lens: String(localized: "\(n) panels", comment: "Lens's levels, counted")
        case .escapement: String(localized: "\(n) problems", comment: "Escapement's levels, counted")
        case .prism: String(localized: "\(n) specimens", comment: "Prism's levels, counted")
        }
    }

    /// Levels 1 to `taste` play without the pack.
    var taste: Int { 3 }

    /// The player's progress has reached what the pack assumes, so its cover marks it new (Jack's call C6, round 13):
    /// Lens and Prism once every plughole level has a best, Escapement once maelstrom is open. First Stir, out of v1,
    /// never marks.
    func fits(best: (String) -> Best? = Best.load) -> Bool {
        switch self {
        case .lens, .prism: Tier.plughole.levels.allSatisfy { best($0.id) != nil }
        case .escapement: Tier.maelstrom.isOpen(unlocked: false, best)
        case .firstStir: false
        }
    }

    /// How many of the free levels have a best, once any of them is started or has one; nil before.
    func tastePlayed(best: (String) -> Best? = Best.load, started: (String) -> Bool = Best.started) -> Int? {
        let free = levels.prefix(taste)
        guard free.contains(where: { started($0.id) || best($0.id) != nil }) else { return nil }
        return free.filter { best($0.id) != nil }.count
    }

    /// How many levels its design plans; until it has them all, its card says more arrive in an update.
    var planned: Int {
        switch self {
        case .firstStir: 25
        case .lens: 90
        case .escapement: 90
        case .prism: 90
        }
    }

    /// Numbered from 1 by place, each the pack's own `id`; empty until the pack's content lands.
    var levels: [Level] {
        switch self {
        #if FIRST_STIR
        case .firstStir: Level.firstStir
        #else
        case .firstStir: []
        #endif
        case .lens: Level.lens
        case .escapement: Level.escapement
        case .prism: Level.prism
        }
    }

    func id(_ number: Int) -> String { "\(prefix)-\(number)" }

    /// The 1-based number in an id of this pack, or nil for any other id.
    func number(of id: String) -> Int? {
        guard id.hasPrefix(prefix + "-") else { return nil }
        return Int(id.dropFirst(prefix.count + 1)).flatMap { $0 > 0 ? $0 : nil }
    }

    /// `withheld`: a pack this build doesn't sell, which opens neither its levels nor its card.
    enum Access: Equatable { case taste, owned, needsCard, withheld }

    /// Whether `number` plays. `owned` is what StoreKit grants; the developer unlock counts only outside Release, in a
    /// playtest build or in the editors' build, and the harness's packs only outside Release, so a shipped build opens a
    /// pack past its taste for nothing but a purchase.
    func access(_ number: Int, owned: Set<Pack>, unlocked: Bool = Best.unlocked, harness: Set<Pack> = [],
                release: Bool = Build.release, playtest: Bool = Build.playtest, editors: Bool = Build.editors) -> Access {
        if release && !ships { return .withheld }
        if number <= taste { return .taste }
        if owned.contains(self) || ((!release || playtest || editors) && unlocked) || (!release && harness.contains(self)) {
            return .owned
        }
        return .needsCard
    }

    #if DEBUG
    /// A stand-in for level `number`, for the harness to open before the pack has levels.
    func placeholder(_ number: Int) -> Level {
        if self == .prism {
            // Red and cyan rods over a white bottom entry, on the engraving.
            let masks: [Int: Channels] = [0: .red, 1: .cyan]
            return Level(id: id(number), pack: self, label: String(format: "%02d", number), title: "\(name) placeholder",
                         picture: .fern, layout: .tri, scramble: .parse("2:+3,0:+4,1:-3", in: .tri, masks: masks), masks: masks)
        }
        return Level(id: id(number), pack: self, label: String(format: "%02d", number), title: "\(name) placeholder",
                     layout: .tri, scramble: .parse("0:+4", in: .tri))
    }
    #endif
}

extension Level {
    /// Each Lens level's layout, lens slots, deal and title, in order, in five typed lists, so each type-checks quickly.
    private static let lensRows: [(Layout, [Int], String, String)] =
        lensRowsFirst + lensRowsCloser + lensRowsDeeper + lensRowsDeepest + lensRowsLast

    private static let lensRowsFirst: [(Layout, [Int], String, String)] = [
        (.tri, [0], "0:+2",
         String(localized: "level.lens-1.title", defaultValue: "Keyhole",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [0], "0:+1,1:+3",
         String(localized: "level.lens-2.title", defaultValue: "Peephole",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [0], "1:-2,2:+4,0:+3",
         String(localized: "level.lens-3.title", defaultValue: "Magnifying glass",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [1], "0:+3,1:+2,2:-4,1:+1",
         String(localized: "level.lens-4.title", defaultValue: "Monocle",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [2], "0:-4,2:+2,1:+5,3:-3",
         String(localized: "level.lens-5.title", defaultValue: "Goggles",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [0], "2:+3,0:+2,1:-4,3:+5,0:+1",
         String(localized: "level.lens-6.title", defaultValue: "Spyglass",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [0, 1], "2:+4,0:+2,1:+1",
         String(localized: "level.lens-7.title", defaultValue: "Binoculars",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [0, 2], "1:+4,0:+2,1:-3,2:+3,1:-5,0:+1",
         String(localized: "level.lens-8.title", defaultValue: "Spectacles",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [2, 3], "0:+3,2:+2,1:-4,3:+3,0:+2,2:+1",
         String(localized: "level.lens-9.title", defaultValue: "Sunglasses",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [2], "0:+3,2:+2,1:-5,0:-2,2:+1,1:+4",
         String(localized: "level.lens-10.title", defaultValue: "Pinhole",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [1, 2], "0:+3,1:+2,2:+1,0:-4,2:+2,1:+1,0:+5",
         String(localized: "level.lens-11.title", defaultValue: "Bifocals",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [0, 1], "2:+3,0:+2,3:-4,1:+3,2:-2,0:+1,3:+5",
         String(localized: "level.lens-12.title", defaultValue: "3D glasses",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 4], "0:+3,1:+2,2:-4,4:+3,6:+2,0:-2,5:+4",
         String(localized: "level.lens-13.title", defaultValue: "Porthole",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 5], "3:-3,2:+2,0:+4,5:+1,6:-3,2:+1,4:+5,5:+2",
         String(localized: "level.lens-14.title", defaultValue: "Periscope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [2], "1:+4,2:+1,0:-5,3:+3,2:+2,1:-3,0:+4,3:-2",
         String(localized: "level.lens-15.title", defaultValue: "Telescope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [0], "1:+3,0:+1,2:-4,1:-2,0:+1,2:+5,1:+4,0:+1",
         String(localized: "level.lens-16.title", defaultValue: "Eyepiece",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 5], "0:+2,1:+3,2:-4,3:+2,4:+3,5:+1,6:-5,0:+4,5:+2",
         String(localized: "level.lens-17.title", defaultValue: "Microscope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.tri, [0, 2], "1:+3,0:+2,2:+1,1:-4,2:+1,1:+2,0:+1,1:-5,2:+1",
         String(localized: "level.lens-18.title", defaultValue: "Night vision",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0], "1:+3,0:+2,4:-3,2:+4,0:+1,5:-3,3:+2,6:+4",
         String(localized: "level.lens-19.title", defaultValue: "Camera",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 4], "2:+3,0:+2,1:+3,5:-4,4:+2,3:+4,0:+1,6:-3,2:-2",
         String(localized: "level.lens-20.title", defaultValue: "Shutter",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [0, 3], "2:+4,0:+2,1:-5,3:+2,2:-3,0:+1,1:+4,3:+1,2:+3",
         String(localized: "level.lens-21.title", defaultValue: "Viewfinder",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 2, 5], "1:+3,0:+1,2:+2,3:-4,6:+5,5:+3,4:-3,0:+2,1:-3,2:+1",
         String(localized: "level.lens-22.title", defaultValue: "Wide angle",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0], "3:+4,0:+1,6:-3,1:+5,0:+1,2:-4,4:+3,0:+1,5:-5,3:+2",
         String(localized: "level.lens-23.title", defaultValue: "Fisheye",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [2, 3], "0:+4,2:+2,1:-3,3:+1,0:-4,3:+2,1:+5,2:+1,0:+3,1:-2",
         String(localized: "level.lens-24.title", defaultValue: "Telephoto",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 3, 5], "2:+3,0:+1,1:+2,4:-4,3:+3,6:+3,0:+1,5:+2,2:-5,1:+1,4:+4,0:+1",
         String(localized: "level.lens-25.title", defaultValue: "Kaleidoscope",
                comment: "Lens level title, a lens or a way of seeing")),
    ]

    private static let lensRowsCloser: [(Layout, [Int], String, String)] = [
        (.tri, [0, 2], "1:+3,2:+1,1:+4,2:+1,1:-3,2:+1,1:-2,0:+1,1:-5,0:+1,1:+1,0:+1,1:-5",
         String(localized: "level.lens-26.title", defaultValue: "Dewdrop",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [2, 3], "0:-4,2:+1,0:-5,1:+2,3:+2,1:+4,0:+4,2:+2,1:+3,3:+1,0:-3,1:+2,0:+3,1:-4",
         String(localized: "level.lens-27.title", defaultValue: "Fishbowl",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 4], "0:-5,4:+1,3:+3,2:-4,0:+3,3:+2,0:+4,1:+1,6:-5,5:+2,4:+2,3:-4,2:+5,1:+2,0:-2",
         String(localized: "level.lens-28.title", defaultValue: "Glass marble",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [0, 2], "3:-3,1:-5,2:+1,3:-2,0:+1,1:+5,3:+5,1:+4,2:+2,1:-3,3:+3,1:+5,3:+2,1:+3,0:+2,3:+2",
         String(localized: "level.lens-29.title", defaultValue: "Crystal ball",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 3], "2:+5,1:-2,0:+1,1:+3,0:+1,1:-4,6:-1,5:-5,4:+5,3:+1,4:+5,3:+2,2:+5,1:-5,0:+1,6:-5,5:-5",
         String(localized: "level.lens-30.title", defaultValue: "Snow globe",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [1, 3], "3:+1,0:-4,2:-3,0:-3,1:+1,2:+5,0:-2,3:+2,0:-1,2:+5,1:+1,2:+3,0:-3,2:-4,0:+2,2:-4,1:+1,0:+3",
         String(localized: "level.lens-31.title", defaultValue: "Burning glass",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [1, 2, 3], "0:-5,1:+1,0:-4,2:+1,0:+5,2:+1,0:+4,1:+1,0:+5,3:+1,0:+1,3:+1,0:-4,3:+1,0:+5,2:+1,0:+1,1:+1,0:+1",
         String(localized: "level.lens-32.title", defaultValue: "Opera glasses",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 6], "2:+2,0:-2,2:+1,0:-4,1:-5,0:-3,5:+5,6:+1,1:-3,0:+2,5:+3,4:-1,5:-2,0:+2,6:+1,1:+3,6:+1,5:+5,0:-5,5:+4",
         String(localized: "level.lens-33.title", defaultValue: "Pince-nez",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [0, 3], "2:-5,1:-3,3:+1,1:+1,2:-3,1:-2,3:+2,1:-2,2:+4,0:+1,2:-4,0:+1,1:-2,0:+1,1:-5,2:+2,1:+2,2:+2,1:+1,2:+5,1:+2",
         String(localized: "level.lens-34.title", defaultValue: "Lorgnette",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [3, 5], "3:+1,2:+1,1:-2,2:+3,0:+1,2:-3,1:-5,4:-5,5:+1,4:+5,3:+1,2:+4,3:+1,4:+2,0:-1,4:-4,5:+2,6:-2,0:-3,1:+2,2:-2,0:-4",
         String(localized: "level.lens-35.title", defaultValue: "Reading glasses",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [2, 3], "0:-3,1:+4,0:-5,2:+1,1:-3,0:-2,1:+5,0:-4,2:+2,0:+3,1:+1,3:+1,1:+2,0:-1,3:+1,0:+1,1:+3,0:-4,1:-1,3:+1,1:+2,0:+4,1:+1",
         String(localized: "level.lens-36.title", defaultValue: "Diving mask",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 5], "1:+1,0:-4,6:+2,4:+3,0:-3,2:-4,1:+2,2:-5,3:+1,0:-1,6:-3,5:+2,4:-3,0:-1,4:+3,0:+5,2:+4,0:+5,6:-1,5:+1,0:-2,2:+1,3:+2,4:+3",
         String(localized: "level.lens-37.title", defaultValue: "Contact lens",
                comment: "Lens level title, a lens or a way of seeing")),
        (.eye, [1, 2], "3:-4,1:+1,0:+2,3:+5,1:+1,3:+5,0:-4,3:+5,0:+1,1:+1,3:-4,0:-1,3:-4,0:+3,2:+2,0:+1,3:+4,0:+2,3:-4,0:+1,2:+1,0:-3,3:+2,0:-4",
         String(localized: "level.lens-38.title", defaultValue: "Camera obscura",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 2, 5], "5:+1,4:-5,5:+2,4:+2,3:+4,4:-5,3:-4,4:-4,3:+1,4:+2,3:-2,4:+4,3:+1,4:+1,3:+5,2:+1,1:-5,0:+2,3:-4,0:+1,1:+5,6:-5,1:-1,2:+1,1:+3,2:+1",
         String(localized: "level.lens-39.title", defaultValue: "Magic lantern",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 4], "0:+1,3:+3,2:+3,3:+1,2:-1,3:+4,2:-2,3:-4,0:+2,5:+4,6:-2,5:+4,4:+1,3:+5,2:+5,1:+1,2:+3,3:+3,4:+1,5:-2,4:+1,5:+5,6:-2,5:+3,6:+1,1:+2,6:+2",
         String(localized: "level.lens-40.title", defaultValue: "Zoetrope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 4, 6], "4:+2,3:+1,0:-3,1:-3,0:-1,2:+1,3:+3,2:+1,3:+5,0:-1,2:+1,3:+3,0:-4,1:+5,6:+1,1:-5,0:+3,3:+4,0:-3,4:+1,3:-4,0:-2,3:-2,0:-1,6:+2,1:-3,0:-1,5:+3",
         String(localized: "level.lens-41.title", defaultValue: "Projector",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 6], "5:+1,0:+4,3:+1,0:+5,2:-1,1:+1,2:+3,0:+1,5:-2,6:+1,5:+2,4:-1,0:-4,5:-4,0:+3,2:+3,0:+5,5:+3,6:+2,0:-1,5:-5,4:-4,3:+2,0:+3,1:+1,2:+4,1:+1,2:+4",
         String(localized: "level.lens-42.title", defaultValue: "Instant camera",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 3, 6], "5:+5,4:-5,5:+3,4:+2,5:-3,4:-5,5:+4,4:-5,5:-4,4:-1,3:+1,4:-1,3:+2,4:-1,0:+2,5:+1,6:+1,5:+3,0:+1,5:-4,4:+3,5:+4,6:+1,1:-3,2:-2,1:+4,2:-5,1:-2,6:+1",
         String(localized: "level.lens-43.title", defaultValue: "Zoom lens",
                comment: "Lens level title, a lens or a way of seeing")),
    ]

    private static let lensRowsDeeper: [(Layout, [Int], String, String)] = [
        (.hex, [1, 2, 4], "2:+1,3:+4,4:+1,3:+3,2:+1,0:+5,6:+4,5:+5,6:+2,5:-5,0:-2,1:+1,6:-1,0:+4,3:-5,0:-1,3:-3,2:+1,3:+4,0:+3,4:+2,0:-1,3:-4,0:-2,3:+3,0:-1,1:+1,6:-5,0:-4,1:+1",
         String(localized: "level.lens-44.title", defaultValue: "Hand mirror",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 3], "6:+2,5:-3,0:+1,5:+5,4:-2,3:+1,4:+1,3:+1,4:+5,5:-1,4:+3,0:+1,5:-1,6:+2,5:-1,4:-5,5:-4,6:-1,5:-4,4:+3,5:+3,6:-4,5:+4,0:+1,2:-4,1:+1,2:-3,1:+1,6:+3,1:+1,6:+5",
         String(localized: "level.lens-45.title", defaultValue: "Rear-view mirror",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 4, 5], "3:-1,0:-3,6:-1,0:+5,4:+2,3:+1,0:+1,5:+1,6:+1,5:+1,6:-4,5:+1,6:-4,1:+2,2:+1,1:+4,6:-4,0:+1,3:-5,2:+1,0:-2,2:+1,0:-5,6:-2,1:-4,0:+2,3:+3,0:+1,3:+2,0:+4,4:+1,0:+4",
         String(localized: "level.lens-46.title", defaultValue: "Convex mirror",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 3, 6], "4:+5,3:+1,0:-4,2:+1,1:-2,0:-1,5:+3,4:-1,5:+2,4:-5,5:-3,0:+1,4:-1,5:-4,6:+1,0:+1,1:+1,0:-2,1:-4,2:+1,1:+5,0:-1,3:+1,0:-3,6:+1,1:-1,0:+4,2:+1,1:+2,6:+1,1:+4,0:-2,5:-1",
         String(localized: "level.lens-47.title", defaultValue: "Dental mirror",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 2, 4, 5], "6:-4,1:+1,6:+1,1:-3,6:+4,0:+1,3:+4,4:+2,3:-3,4:+1,3:+5,2:+1,3:-1,2:+1,3:+4,0:+1,6:+5,1:+2,6:+5,1:-5,6:+4,5:+1,6:-2,1:+1,0:+1,1:-5,6:+4,5:+2,6:-1",
         String(localized: "level.lens-48.title", defaultValue: "Mirror ball",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 4, 5], "5:+1,6:+1,0:-2,6:-3,1:+1,6:+3,5:+1,0:+2,6:-3,0:-1,4:+1,3:+5,0:-1,5:+1,0:+5,3:-1,4:+1,3:-1,2:+1,3:+4,0:+5,6:+2,0:+3,3:+5,0:+1,1:+1,0:-2,2:+1,3:-5,0:-2,3:-2,0:-1,6:-5,0:+2",
         String(localized: "level.lens-49.title", defaultValue: "Mirror maze",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 3, 5, 6], "1:-3,0:-2,6:+1,1:+1,6:+1,0:-2,4:+5,0:-3,5:+2,4:-2,5:+1,0:+5,4:-3,0:-1,2:+1,1:+3,2:+1,0:-5,4:-3,3:+1,0:+3,1:-3,0:-1,1:-1,0:+1,1:+4,0:+1,3:+1,0:+5,4:+2,0:-4,2:+1,1:-1,0:+2",
         String(localized: "level.lens-50.title", defaultValue: "Owl",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 5, 6], "0:+5,5:+1,0:-4,5:+2,0:+2,1:+1,0:+1,6:+1,0:+4,1:+1,0:+4,1:+1,0:+1,3:+1,0:-5,2:+1,0:-5,4:+1,0:+1,3:+1,0:+3,2:+1,0:-5,6:+1,0:-5,3:+1,0:-5,6:+1,0:-2,2:+1,0:-1,4:+1,0:-2,4:+1,0:+4",
         String(localized: "level.lens-51.title", defaultValue: "Fly's eye",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 3, 4], "5:-1,6:+1,5:+2,6:+2,5:-4,4:+2,5:+5,0:+1,6:+1,0:+1,6:-1,5:+4,4:+1,5:-1,6:-4,5:-3,6:+1,5:-1,6:+4,5:-1,6:-3,1:+1,2:-4,1:+1,6:-1,1:+1,2:-1,3:+1,2:-3,3:+1,2:-3",
         String(localized: "level.lens-52.title", defaultValue: "Chameleon",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 4, 6], "5:-4,6:+1,5:-1,0:-3,2:+5,0:-3,1:+1,0:+3,1:+1,2:-1,1:+1,0:+4,2:-4,0:+1,5:-3,6:+1,0:+2,2:+4,0:-4,4:+1,5:+3,0:-3,2:+1,0:-1,5:+5,0:-1,2:+4,0:+3,4:+1,0:-1,3:+1,2:+5,0:+4,2:-4,3:+1,2:-3",
         String(localized: "level.lens-53.title", defaultValue: "Cat's eye",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 2, 4], "5:+3,0:+1,6:-1,5:-1,0:+1,5:-2,6:+3,1:+2,6:-1,5:+3,4:+1,5:+4,6:+2,5:-3,6:+3,5:+5,6:+1,1:+1,6:+4,5:+4,6:-5,5:+3,4:+1,3:+1,2:+1,3:-4,2:+1,3:-1,2:+1,3:-1",
         String(localized: "level.lens-54.title", defaultValue: "Eagle eye",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 5, 6], "1:+1,0:+3,4:+4,3:+1,0:-2,4:-5,0:-2,2:+2,0:-4,6:+2,0:+3,4:-4,0:-4,6:+1,0:-1,4:+3,0:+3,3:+2,0:+2,1:+2,0:+3,4:+1,0:+4,4:-2,0:+1,5:+1,0:-5,2:+1,0:-1,5:+1,0:-1,4:+3,0:+1,5:+1,0:+2,4:+4",
         String(localized: "level.lens-55.title", defaultValue: "Peacock",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 3, 4, 6], "1:-2,2:-2,3:+2,2:-4,1:+2,2:+3,1:+1,0:+1,5:+4,4:+1,5:+5,0:+1,1:-5,2:-1,1:-1,2:-1,3:+1,2:+2,1:+1,6:+2,5:+4,0:+1,2:-4,1:-3,2:-1,1:-5,6:+1,5:+1,4:+1,5:+3",
         String(localized: "level.lens-56.title", defaultValue: "Rose window",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 4, 5, 6], "3:-1,0:-1,6:+1,0:+5,6:+2,0:-2,2:+1,3:-1,0:-4,3:-5,0:-2,3:+1,0:-3,1:+1,0:-2,3:+5,0:+3,5:+1,0:-2,3:-5,4:+1,0:-5,3:+1,4:+2,3:-5,2:+1,0:+2,5:+2,0:-1,1:+1,0:-5,3:-2,0:+4,1:+1",
         String(localized: "level.lens-57.title", defaultValue: "Oculus",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4], "6:-4,5:+4,6:+2,0:-3,5:+1,6:+1,0:+5,5:+2,4:+1,0:-3,3:+1,0:-5,5:-5,0:-4,5:-5,4:+1,5:+1,6:+5,5:+1,6:+5,0:+1,2:+1,0:+5,5:-1,4:+1,0:+3,6:+5,1:+1,0:+3,2:+1,0:+3,3:+1,0:+1,1:+1,6:-3",
         String(localized: "level.lens-58.title", defaultValue: "Stained glass",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 4, 5, 6], "0:+2,3:+1,2:-1,1:+1,0:+5,2:+1,1:+1,0:-5,2:-1,0:+4,3:+1,2:+5,3:+1,2:-2,0:-1,4:+1,0:+4,2:+1,0:-1,6:+1,0:+3,4:+1,0:+1,2:+3,0:-5,6:+1,0:-1,5:+1,0:+3,2:-1,0:-1,2:+3,0:+1,2:+1,0:+1,5:+1",
         String(localized: "level.lens-59.title", defaultValue: "Skylight",
                comment: "Lens level title, a lens or a way of seeing")),
    ]

    private static let lensRowsDeepest: [(Layout, [Int], String, String)] = [
        (.hex, [0, 1, 2, 4], "6:-1,1:+1,6:+2,5:-1,0:+1,6:-2,5:+1,6:-1,5:+1,6:+1,5:+1,4:+1,5:+5,6:+5,5:+4,0:+1,5:+2,6:-3,1:+1,6:-1,5:-1,6:-5,1:+1,6:-3,5:-5,4:+1,3:-1,2:+1,3:-1,2:+1,3:-3",
         String(localized: "level.lens-60.title", defaultValue: "Frosted glass",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 3, 5, 6], "4:+1,0:-3,3:+1,4:-3,0:+5,1:-1,2:+1,0:-5,1:-1,0:-5,1:+5,0:-1,3:+1,0:-1,2:+2,0:+5,1:+5,6:+2,1:-1,0:-1,4:+4,0:+5,1:-2,0:+2,4:-4,3:+1,0:-1,5:+1,0:-5,1:+5,0:-1,1:-5,6:+1,1:-4,0:-3,5:+2",
         String(localized: "level.lens-61.title", defaultValue: "Bullseye pane",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 5], "6:+1,0:-1,4:-2,3:-2,0:-4,2:-1,0:-4,4:+4,0:-5,4:-5,0:-3,1:-1,0:+5,4:+3,0:-4,4:-1,0:-1,6:-4,0:-1,6:-2,0:+1,6:-1,0:+2,5:-2,4:-5,5:-1,6:-5,0:+1,3:-1,0:+5,2:-2,0:+4,6:+4,1:-2",
         String(localized: "level.lens-62.title", defaultValue: "Loupe",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 6], "5:-2,4:+2,0:+1,3:-2,0:+1,4:-3,0:+4,1:+1,0:+1,6:+2,0:+3,5:+3,0:+1,5:-4,4:-1,0:+2,1:-2,0:+4,2:-2,0:-2,1:-2,0:-5,5:-4,6:-1,0:-3,6:-2,5:+5,0:-5,2:+3,0:-1,2:-3,0:-3,3:-1,0:-2,3:+2",
         String(localized: "level.lens-63.title", defaultValue: "Stereoscope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 3, 6], "5:+1,6:+3,5:-2,4:+1,5:+5,4:+5,5:-1,0:-3,5:-5,6:-2,5:-1,6:+2,5:+5,0:+2,4:+2,5:+1,0:-1,2:-1,3:-2,4:-4,5:+1,4:+4,3:+3,2:+4,1:+2,2:-1,1:-3,2:-5,1:-2,2:+5,3:+1,4:+5",
         String(localized: "level.lens-64.title", defaultValue: "Ophthalmoscope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 3, 4, 5, 6], "4:-3,0:-4,1:+3,2:+2,0:-3,5:+3,0:+5,4:+2,0:+1,6:-3,1:+3,6:+2,0:+4,1:-3,2:+1,0:+4,6:+2,1:-2,2:-2,1:-1,0:-2,3:+1,0:-2,1:-1,0:+3,3:-2,0:-4,4:-2,0:-2,3:+2,0:-5,5:-2,0:-3,5:+2",
         String(localized: "level.lens-65.title", defaultValue: "Sextant",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 2, 4, 5], "4:-2,3:+2,4:+1,3:+5,2:-2,1:+4,6:+1,5:+2,6:-2,1:-2,2:+1,1:-4,6:+1,5:-3,6:-5,1:-2,6:-4,1:+1,6:-5,5:+2,6:-2,0:+2,1:+3,2:+2,1:+1,0:-3,3:+1,0:-2,3:-3,4:+2,3:-2",
         String(localized: "level.lens-66.title", defaultValue: "Theodolite",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 4, 5], "3:+4,0:-1,2:+3,1:-2,2:+4,1:+1,2:-3,0:-2,6:+5,0:+1,3:-1,2:-3,3:-2,4:-2,3:+1,4:+1,3:+4,2:+1,3:+3,4:-2,3:-5,2:-1,3:-2,2:+5,3:+3,2:+2,1:+3,6:+2,5:-3,6:-3,5:+2,6:+3",
         String(localized: "level.lens-67.title", defaultValue: "Spectroscope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 5], "3:-3,0:-2,2:-2,0:-1,3:+2,0:-4,2:+1,0:+1,2:-2,0:+1,4:+1,0:-4,1:-2,0:-1,6:+1,1:+3,6:-5,0:-2,5:+2,0:+1,6:-1,1:-3,0:-5,5:-3,6:-3,5:-2,0:-5,6:-4,0:-1,3:+2,0:-1,4:-2,0:-5,4:+2",
         String(localized: "level.lens-68.title", defaultValue: "Lighthouse",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 2, 5], "2:+3,3:+4,2:-2,3:-1,4:+1,3:+5,2:-2,3:+3,4:+2,3:-1,0:-2,4:+1,3:+4,4:-1,5:-1,6:+3,5:-2,6:-2,0:+1,6:-4,0:+2,3:-4,4:+5,5:+2,6:-2,1:-2,6:+1,1:+3,6:+3,1:+1,6:-1",
         String(localized: "level.lens-69.title", defaultValue: "Eclipse glasses",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 3, 5, 6], "5:+1,4:+4,3:-1,2:-3,0:-3,2:+1,3:-2,2:-4,3:+1,4:-4,5:+1,4:+5,0:+2,1:+3,2:-1,1:-1,6:+2,1:-4,2:-1,1:+1,2:+5,1:+1,2:+5,1:+5,6:-3,1:-1,6:-1,1:+4,0:+2,1:+4,2:+1,1:-1",
         String(localized: "level.lens-70.title", defaultValue: "Searchlight",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 5, 6], "2:-3,0:-1,4:-1,5:+2,0:-4,2:+1,0:-5,2:+3,0:-1,3:-3,0:-1,4:+5,3:+1,0:-3,1:-2,0:-1,4:+1,3:+3,4:-5,5:-3,0:-1,6:-3,0:-1,4:-4,5:-2,0:-4,6:+2,0:+2,5:+2,0:+1,1:+3,0:-5,6:+2,0:-1,1:+2",
         String(localized: "level.lens-71.title", defaultValue: "Planetarium",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 4, 5, 6], "1:+3,0:+5,4:+2,0:+4,5:-2,0:-1,4:-3,0:+3,4:-2,3:-1,0:+2,1:-2,0:+4,5:+3,0:+4,2:-1,3:-1,0:+1,6:+2,0:+4,5:+2,0:-1,6:-1,0:-1,6:+2,0:+4,3:+1,2:+3,0:+3,1:+2,0:+2,6:-1,0:-1,3:-1,2:+1,0:-2",
         String(localized: "level.lens-72.title", defaultValue: "Observatory",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 4, 5, 6], "5:+3,0:+1,5:-2,0:-2,2:+3,1:-1,2:-1,0:-4,5:-3,0:-2,3:-2,2:-4,3:+3,2:-5,1:-1,2:+1,1:+3,0:-2,4:+1,0:-2,3:+1,2:-5,0:+3,6:-1,0:+3,6:+3,0:+2,4:-2,0:-1,6:-3,0:+5,2:-1,0:-2,4:+2,0:-1,6:-1",
         String(localized: "level.lens-73.title", defaultValue: "Radio telescope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 2, 4], "6:-3,5:+2,6:+1,5:-1,6:+1,0:-2,5:-1,6:+4,5:-4,4:+3,5:+1,4:-2,3:+5,2:+1,3:-3,2:+1,3:-3,4:-2,3:-5,0:+3,5:+2,6:-3,1:+2,6:-1,1:-3,6:+1,1:+3,6:-1,5:+2,0:+2,3:+2",
         String(localized: "level.lens-74.title", defaultValue: "Space telescope",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 6], "0:-5,2:+1,0:+3,3:+2,0:+1,3:+1,0:+4,1:+2,0:+4,5:-1,4:+3,5:+5,4:-2,5:+3,6:+2,5:-2,6:-3,0:-2,6:-2,0:-4,5:+2,4:-3,0:+1,1:-3,0:-5,5:+1,0:-1,1:+3,0:-1,2:+2,0:+3,2:-2,0:+1,1:-3,0:-5,3:-2",
         String(localized: "level.lens-75.title", defaultValue: "Mind's eye",
                comment: "Lens level title, a lens or a way of seeing")),
    ]

    private static let lensRowsLast: [(Layout, [Int], String, String)] = [
        (.hex, [1, 2, 4, 5], "1:+2,0:-1,2:+2,0:-1,6:-4,0:-2,2:-3,0:+5,1:-3,0:+1,6:+3,0:+4,4:+3,0:-1,1:+3,6:-2,5:-1,0:-5,4:-2,0:-3,2:+2,3:+5,4:-2,0:-3,2:+2,3:+1,4:-1,3:-1,0:+2,5:+3,6:+5,1:-3,0:+4,5:+1",
         String(localized: "level.lens-76.title", defaultValue: "Rangefinder",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 2, 3, 5], "2:+2,1:-1,6:+1,1:-1,0:+3,1:-5,2:-3,1:+1,6:-1,0:-2,6:+1,1:+5,6:-2,0:-3,4:+2,3:+2,4:+1,3:-1,4:-5,3:-3,4:-4,5:-2,6:+4,1:-1,6:+1,5:+1,6:-2,1:-3,2:+3,1:-1,6:+4",
         String(localized: "level.lens-77.title", defaultValue: "Lens flare",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 6], "2:-3,0:-1,6:+2,5:-5,6:-3,0:-3,1:-3,0:-2,2:+2,0:-4,2:+3,0:-5,5:-4,0:-1,3:-3,0:-3,4:+3,5:+3,6:+2,0:-5,3:+2,0:+4,1:+2,0:+3,1:-2,0:-1,5:+1,4:-2,5:+4,0:+4,4:-2,5:-1,4:+2,0:+4,3:+2",
         String(localized: "level.lens-78.title", defaultValue: "Slide viewer",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 3, 5, 6], "6:+2,1:+5,6:-1,1:-2,0:+1,4:-1,3:+3,4:+1,3:-2,0:-3,5:+2,0:-2,3:-2,4:+4,3:-1,4:+1,5:-3,0:-5,6:-2,1:+1,0:-3,2:-2,0:+1,5:+2,4:+1,5:-2,0:+3,2:+3,1:-5,2:-2,1:-1,0:+1,2:-1,1:-3",
         String(localized: "level.lens-79.title", defaultValue: "Photo booth",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 4, 5, 6], "0:-5,4:+3,0:+2,4:-2,0:+2,1:-3,2:-5,1:+1,2:-4,1:+3,0:+1,6:-2,0:+4,6:+3,0:-1,2:+3,1:+1,0:-2,5:+3,0:+4,2:-1,3:+2,2:-5,3:+1,0:+1,2:-5,3:-2,0:+3,6:-2,0:+1,5:-2,0:-5,4:+2,0:-1,5:+2",
         String(localized: "level.lens-80.title", defaultValue: "Darkroom",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 5, 6], "0:+1,3:+1,0:+2,4:-2,0:-1,3:-2,0:-1,3:+2,0:-1,2:-1,0:-1,5:+2,0:+5,6:-3,0:+1,4:+3,0:+4,6:+1,0:+1,4:-2,0:+1,2:+2,0:+1,1:-1,0:+2,1:-1,0:+5,1:+3,0:+1,6:+3,0:+5,5:-3,0:-1,5:-2,0:+1",
         String(localized: "level.lens-81.title", defaultValue: "Contact sheet",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 2, 3, 6], "5:+5,4:-3,5:+4,4:-1,5:+2,6:-2,5:+4,4:-3,5:+1,4:+1,5:+3,6:+3,5:+2,6:-2,5:-4,0:+3,4:-2,3:+3,4:-1,3:-1,4:+5,5:+1,0:-2,5:-5,4:+1,3:+1,4:+3,0:+2,1:-2,2:+2,1:-2,2:+1",
         String(localized: "level.lens-82.title", defaultValue: "Widescreen",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 4, 6], "5:+1,4:-2,3:-1,2:+3,0:+2,1:-3,0:-5,4:+3,5:-4,6:-2,5:-1,0:-3,3:-1,4:+2,3:-2,2:-2,3:-2,0:-5,1:+2,0:+5,1:+2,0:-1,2:-3,3:-1,2:+3,3:-4,4:-2,3:-5,0:+3,6:+1,0:+1,6:+3,0:-2,6:-1",
         String(localized: "level.lens-83.title", defaultValue: "Train window",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 4, 6], "3:-1,2:-5,3:-1,2:+5,0:-3,3:-1,2:+1,3:+1,2:+1,3:-1,2:-3,0:+1,2:-1,1:+1,2:-1,1:-3,2:-1,1:+1,2:+1,3:+1,4:+3,5:+4,4:-1,5:-5,4:-3,5:-3,6:-3,5:-1,6:+1,5:-1,6:-1",
         String(localized: "level.lens-84.title", defaultValue: "Windscreen",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 5], "3:+1,0:+4,4:-2,0:+5,6:-1,5:+2,6:+2,0:-4,1:+3,6:+2,1:-2,6:-5,1:-3,0:+1,4:+3,0:+5,4:+1,0:-1,2:+2,0:-1,6:+4,5:-3,6:+1,1:+3,0:-2,6:-1,5:-2,0:-1,3:+2,0:+4,2:+1,0:+1,3:-2,0:-3,2:-2",
         String(localized: "level.lens-85.title", defaultValue: "Firefly jar",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 2, 4, 6], "5:+4,0:-2,1:+1,0:+1,1:-1,2:+1,3:+1,0:+3,1:+4,6:-1,1:+2,2:-3,1:+3,6:+2,5:-4,4:+3,3:-5,2:+1,1:-5,2:-2,3:-1,4:-2,5:-5,6:-3,5:+5,4:+2,5:+1,4:-2,5:-1",
         String(localized: "level.lens-86.title", defaultValue: "Reading stone",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 3, 4, 6], "5:-5,4:-1,0:+1,3:-3,2:-2,0:+1,6:-3,5:+4,4:+2,0:+2,4:-2,5:-1,4:-2,5:-1,0:-1,5:+3,6:+2,0:+2,1:+2,0:+2,3:+2,0:+1,1:-3,2:-2,1:+2,0:+1,6:-2,5:+2,0:-3,1:-2,2:+1,3:+2,0:+5,3:-2",
         String(localized: "level.lens-87.title", defaultValue: "Rear window",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [2, 3, 4, 5, 6], "5:-3,0:-3,3:+3,0:-1,3:-2,0:-1,2:+3,1:+1,2:-2,0:-5,1:+4,6:-3,0:-2,1:+1,6:+1,0:+4,3:-3,0:-1,6:+1,0:+4,1:-1,6:+2,1:+4,0:-4,5:+1,0:+5,5:+3,0:+1,2:+2,0:+3,4:-3,0:+4,4:+2,0:+1,4:-2",
         String(localized: "level.lens-88.title", defaultValue: "Lantern",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [0, 1, 3, 5], "4:-1,5:+2,6:+1,0:+3,4:+2,5:+1,4:+5,5:-1,6:-3,0:-2,4:-4,0:-2,2:+4,1:-2,6:+2,1:-1,2:+5,1:+2,6:-4,1:+2,2:-1,3:-1,2:-4,3:-2,2:-1,3:+1,2:-3,3:+3,4:-1",
         String(localized: "level.lens-89.title", defaultValue: "Dreamcatcher",
                comment: "Lens level title, a lens or a way of seeing")),
        (.hex, [1, 2, 3, 4, 5, 6], "0:+3,2:-1,0:+4,4:-3,0:+5,6:-2,0:+1,4:+1,0:+5,5:+2,0:-2,3:+2,0:-1,1:-3,0:-4,4:+3,0:-4,6:+1,0:-3,6:-2,0:-1,1:+2,0:-1,3:-1,0:-1,3:-3,0:-2,5:-3,0:+5,5:-2,0:+4,1:-2,0:-1,2:+2,0:-1,2:+2",
         String(localized: "level.lens-90.title", defaultValue: "Iris out",
                comment: "Lens level title, a lens or a way of seeing")),
    ]

    /// Lens's 90 panels, each on its own halftone panel (`panel`, `LensArt.levels`). A rod is a lens or a twist for the
    /// whole level; every dealt lens entry magnifies by 1 to 3 steps and each lens nets at most +3, until the last two
    /// chapters, from 62, whose entries zoom out as well (Jack's call, 2026-11-28), each lens's running sum within ±3
    /// and never 0. No entry merges as it is dealt, and par is the depth (`testLensLevels`), the solver's optimum (`testLensParIsTheOptimum`).
    static let lens: [Level] = lensRows.enumerated().map { (i: Int, row: (Layout, [Int], String, String)) -> Level in
        let (layout, slots, scramble, title) = row
        let lenses = Set(slots)
        return Level(id: Pack.lens.id(i + 1), pack: .lens, label: String(format: "%02d", i + 1), title: title,
                     picture: .halftone, layout: layout, scramble: .parse(scramble, in: layout, lenses: lenses),
                     chapter: lensChapters[lensChapterSizes.indices.first { lensChapterSizes[...$0].reduce(0, +) > i }!],
                     lenses: lenses)
    }

    /// Lens's face (Jack, 2026-11-11): Kaleidoscope, which the pack's dock cover, its card's clip, its promoted-purchase
    /// image and the bundle's wedge all draw, so its bake stays in Caches (`PanelCache`). The taste stays levels 1 to 3.
    static var lensFace: Level { lens[24] }

    /// The halftone panel the level draws (`Halftone.panel`): a Lens level's number, and 0, the test panel, anywhere else.
    var panel: Int { pack == .lens ? Int(label) ?? 0 : 0 }

    /// The numbered picture the play screen bakes: `panel`, or an Escapement problem's number, for its own plate
    /// (`EscapementArt.plate`). Only the play screen asks: a dock cover, a card's clip and the promoted-purchase image
    /// draw `panel`, so for now they keep Escapement's shared plate.
    var plate: Int { pack == .escapement ? Int(label) ?? 0 : panel }

    /// How many levels each of Lens's chapters holds: the first 25's six, six, six and seven (Jack's call N1b, round
    /// 13), then six each to 67 and eight in Final cut; the pack's last fifteen (Jack, 2026-11-28: every paid pack 90)
    /// in two more, seven and eight, the sizes the chapters already have.
    static let lensChapterSizes = [6, 6, 6, 7, 6, 6, 6, 6, 6, 6, 6, 8, 7, 8]

    /// Lens's chapters, each a film-making word.
    static let lensChapters = [
        String(localized: "chapter.lens.1", defaultValue: "Close-up",
               comment: "Lens chapter, a film-making word: the first six panels"),
        String(localized: "chapter.lens.2", defaultValue: "Cut-in",
               comment: "Lens chapter, a film-making word: panels 7 to 12"),
        String(localized: "chapter.lens.3", defaultValue: "Double-take",
               comment: "Lens chapter, a film-making word: panels 13 to 18"),
        String(localized: "chapter.lens.4", defaultValue: "Big Picture",
               comment: "Lens chapter, a film-making word: panels 19 to 25"),
        String(localized: "chapter.lens.5", defaultValue: "Wide shot",
               comment: "Lens chapter, a film-making word: panels 26 to 31"),
        String(localized: "chapter.lens.6", defaultValue: "Long take",
               comment: "Lens chapter, a film-making word: panels 32 to 37"),
        String(localized: "chapter.lens.7", defaultValue: "Jump cut",
               comment: "Lens chapter, a film-making word: panels 38 to 43"),
        String(localized: "chapter.lens.8", defaultValue: "Freeze frame",
               comment: "Lens chapter, a film-making word: panels 44 to 49"),
        String(localized: "chapter.lens.9", defaultValue: "Split screen",
               comment: "Lens chapter, a film-making word: panels 50 to 55"),
        String(localized: "chapter.lens.10", defaultValue: "Slow motion",
               comment: "Lens chapter, a film-making word: panels 56 to 61"),
        String(localized: "chapter.lens.11", defaultValue: "Dolly zoom",
               comment: "Lens chapter, a film-making word: panels 62 to 67"),
        String(localized: "chapter.lens.12", defaultValue: "Final cut",
               comment: "Lens chapter, a film-making word: panels 68 to 75"),
        String(localized: "chapter.lens.13", defaultValue: "Director's cut",
               comment: "Lens chapter, a film-making word: panels 76 to 82, after Final cut as a film's longer release follows it"),
        String(localized: "chapter.lens.14", defaultValue: "Fade out",
               comment: "Lens chapter, a film-making word: the last eight panels, the pack's end"),
    ]

    /// The problem book (docs/escapement-problems.md, scripts/escapement/problems.tsv) in its order: fifteen chapters
    /// of six, each opening on a problem that teaches without words; from 31 on dealt by the prover and picked for what
    /// makes them hard to crack (scripts/escapement/plan-31-90.txt). Each problem's `par`, never shown, is the moves its
    /// slowest clock owes, which the prover (`Solver.escapement`) shows a line reaches; its note, the stipulation, states
    /// the tick budget instead (Jack's call EL1, round 11). The titles are a clock taken apart, not the book's (Jack's
    /// call N1, round 13); problem 1, D1's "The clock" (round 9), is "Mainspring" (N1a).
    static let escapement: [Level] = [
        // The Clock.
        problem(1, String(localized: "level.escapement-1.title", defaultValue: "Mainspring",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .tri, "0:-1,1:+3,0:-1,2:-4", clocks: [0], par: 2),
        problem(2, String(localized: "level.escapement-2.title", defaultValue: "Pendulum",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .tri, "0:-1,1:+3,0:-2,2:-4", clocks: [0], par: 3),
        problem(3, String(localized: "level.escapement-3.title", defaultValue: "Clock face",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .quad, "0:-1,1:+3,0:-1,2:-4", clocks: [0], par: 2),
        problem(4, String(localized: "level.escapement-4.title", defaultValue: "Cogwheel",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .quad, "0:-1,3:+2,0:-2,2:-4,1:-3,0:-1,2:-2", clocks: [0], par: 4),
        problem(5, String(localized: "level.escapement-5.title", defaultValue: "Winding key",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .eye, "2:-2,3:-2,1:-4,2:-2,3:-3,1:+3,2:-1,3:-5", clocks: [2], par: 5),
        problem(6, String(localized: "level.escapement-6.title", defaultValue: "Clockwork",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-3,4:-2,3:-4,6:+3,1:-2,5:+3,2:-3,1:-1,3:+2", clocks: [1], par: 6),
        // Tempo.
        problem(7, String(localized: "level.escapement-7.title", defaultValue: "Counterweight",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .quad, "0:-2,2:+3,1:-2,0:-1", clocks: [0], par: 3),
        problem(8, String(localized: "level.escapement-8.title", defaultValue: "Snooze",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-1,1:+4,0:-3,2:-4,3:-3,4:-5,0:-1", clocks: [0], par: 5),
        problem(9, String(localized: "level.escapement-9.title", defaultValue: "Hourglass",
                          comment: "Escapement level title, a part of a clock or a word for time"),
                .eye, "2:-3,0:+3,2:-2,3:+4,0:-3,2:-1,3:+3", clocks: [2], par: 6),
        problem(10, String(localized: "level.escapement-10.title", defaultValue: "Egg timer",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-3,3:+3,2:-3,1:-2,0:-2,1:-4,0:-1,2:+3", clocks: [0], par: 6),
        problem(11, String(localized: "level.escapement-11.title", defaultValue: "Stopwatch",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-3,1:+2,0:-2,2:+3,4:+5,0:-2,3:+2,4:-3,0:-1,3:-2", clocks: [0], par: 8),
        problem(12, String(localized: "level.escapement-12.title", defaultValue: "Standstill",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,5:+4,2:+5,1:-2,3:+3,2:-3,1:-2,3:-4,0:-5,1:-1", clocks: [1], par: 7),
        // Two Clocks.
        problem(13, String(localized: "level.escapement-13.title", defaultValue: "Twin dials",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .quad, "0:-1,2:-2,1:+3,0:-1,2:-1,3:+2", clocks: [0, 2], par: 3),
        problem(14, String(localized: "level.escapement-14.title", defaultValue: "Hour hand",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .quad, "0:-1,1:+3,0:-1,3:+3,2:-2,0:-2,3:-3", clocks: [0, 2], par: 4),
        problem(15, String(localized: "level.escapement-15.title", defaultValue: "Minute hand",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "2:-1,3:-4,2:-4,4:-5,0:-2,4:+2,0:-1,4:-5", clocks: [0, 2], par: 5),
        problem(16, String(localized: "level.escapement-16.title", defaultValue: "Metronome",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "4:-2,2:+5,5:-3,4:-3,6:+4,1:-3,5:+2,4:-1,3:+2", clocks: [1, 4], par: 6),
        problem(17, String(localized: "level.escapement-17.title", defaultValue: "Chime",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "1:-3,3:+4,4:-3,0:-1,3:-5,1:-1,0:-1,4:+2,1:-1,0:-1,3:+5", clocks: [0, 1], par: 5),
        problem(18, String(localized: "level.escapement-18.title", defaultValue: "Cuckoo clock",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "2:-2,6:+2,3:-4,2:-2,4:-2,1:-1,5:+2,2:-1,1:-1,4:+4,2:-1,1:-1,5:-4", clocks: [1, 2], par: 6),
        // Wound Back.
        problem(19, String(localized: "level.escapement-19.title", defaultValue: "Rewind",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .tri, "0:+1,1:-3,0:+2,2:+4", clocks: [0], back: [0], par: 3),
        problem(20, String(localized: "level.escapement-20.title", defaultValue: "Fall back",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .quad, "2:+1,1:+3,2:+1,1:-3,2:+1,0:-1,1:-4,2:+2,0:-2,1:+5", clocks: [0, 2], back: [2], par: 5),
        problem(21, String(localized: "level.escapement-21.title", defaultValue: "Mirror dial",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:+2,3:+2,4:+5,0:+2,3:+3,2:-2,4:-3,0:+2,3:-4,2:-1", clocks: [0, 2], back: [0], par: 6),
        problem(22, String(localized: "level.escapement-22.title", defaultValue: "Anticlockwise",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "4:+2,2:-2,5:+3,4:+2,6:-5,1:-2,3:-2,4:+3,6:-5,1:-2,5:+3", clocks: [1, 4], back: [4], par: 7),
        problem(23, String(localized: "level.escapement-23.title", defaultValue: "Overwound",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:+2,3:-5,4:-5,0:+3,2:-2,3:+4,4:-3,0:+1,3:-4", clocks: [0], back: [0], par: 6),
        problem(24, String(localized: "level.escapement-24.title", defaultValue: "Reverse",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+3,4:-2,5:+4,2:+2,1:+2,3:+3,2:-5,1:+2,3:+2,6:-2", clocks: [1], back: [1], par: 7),
        // Grand Complication.
        problem(25, String(localized: "level.escapement-25.title", defaultValue: "Moon phase",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,3:-1,5:-3,0:+3", clocks: [1, 3, 5], par: 3),
        problem(26, String(localized: "level.escapement-26.title", defaultValue: "Calendar",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "2:-2,4:-3,3:+2,2:-2,4:+3,3:+5,2:-3,0:-2,4:+2,0:-2,3:+3,2:-1,1:+2", clocks: [0, 2], par: 8),
        problem(27, String(localized: "level.escapement-27.title", defaultValue: "Time zones",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-3,3:-4,2:-5,1:-5,0:-2,1:+2,0:-1,1:+2,0:-2,2:+5,1:-2,0:-1,2:+2", clocks: [0], par: 9),
        problem(28, String(localized: "level.escapement-28.title", defaultValue: "Leap year",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,0:+5,1:-3,4:-5,3:+3,6:+4,1:-2,5:-4,2:+3,1:-2,4:+5,2:+4", clocks: [1], par: 9),
        problem(29, String(localized: "level.escapement-29.title", defaultValue: "Eleventh hour",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "5:-1,4:+3,5:-2,2:+3,0:-5,5:-5,2:+4,3:-2,1:-2,2:+2,3:-2,1:-2,4:+3", clocks: [1, 3, 5], par: 8),
        problem(30, String(localized: "level.escapement-30.title", defaultValue: "Midnight",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-4,5:+2,4:+2,5:+3,6:-4,3:-2,1:-4,5:-4,4:+5,3:-2,5:-3,0:+2", clocks: [1, 3], par: 8),
        // Long Count.
        problem(31, String(localized: "level.escapement-31.title", defaultValue: "Hairspring",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-1,1:-4,0:-1,1:-2,0:-1,4:+5,0:-2,3:+2,1:+5,0:-1,1:+2", clocks: [0], par: 6),
        problem(32, String(localized: "level.escapement-32.title", defaultValue: "Balance wheel",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-1,0:-4,1:-3,3:+2,4:+4,6:+5,1:-3,3:-2,4:+4,3:-5", clocks: [1], par: 7),
        problem(33, String(localized: "level.escapement-33.title", defaultValue: "Escape wheel",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-5,2:+5,3:+5,2:-5,3:+2,4:+2,0:-2,2:+5,3:+4", clocks: [0], par: 7),
        problem(34, String(localized: "level.escapement-34.title", defaultValue: "Pallet fork",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,3:-3,6:+3,1:-2,5:-2,2:-2,1:-4,4:-5,3:+5,4:+2,3:+5", clocks: [1], par: 8),
        problem(35, String(localized: "level.escapement-35.title", defaultValue: "Click spring",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-3,3:+3,2:-4,1:-3,0:-5,3:-4,2:-5,3:+3,2:-3,3:-4", clocks: [0], par: 8),
        problem(36, String(localized: "level.escapement-36.title", defaultValue: "Crown wheel",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-5,4:-4,3:+5,4:+5,3:-3,6:+4,1:-4,4:+5,3:+4,4:+3,3:+5", clocks: [1], par: 9),
        // Chronograph.
        problem(37, String(localized: "level.escapement-37.title", defaultValue: "Second hand",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "2:-1,3:+3,2:-2,0:-3,3:+2,2:-3,4:-2,0:-2,3:+2,2:-1,1:-2,2:-1,0:-1,1:-3", clocks: [0, 2], par: 8),
        problem(38, String(localized: "level.escapement-38.title", defaultValue: "Pushpiece",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:-5,6:-3,5:-2,6:+5,5:-3,1:-1,0:-3,3:-3,1:-2,5:+4,6:+5,1:-1,2:+2,3:-1,1:-1,5:-5", clocks: [1, 3], par: 9),
        problem(39, String(localized: "level.escapement-39.title", defaultValue: "Lap time",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "2:-1,1:-1,5:+3,2:-1,1:-1,4:-5,2:-1,1:-1,5:-5,2:-1,1:-1,4:+5,2:-1,1:-1,5:-2,2:-1,1:-1,4:+3,2:-1,1:-1,5:+2,2:-1,1:-1,4:-2,2:-1,1:-1,5:-5", clocks: [1, 2], par: 9),
        problem(40, String(localized: "level.escapement-40.title", defaultValue: "Split second",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:-1,4:-2,3:-1,2:+3,3:-1,4:-4,3:-3,6:+4,5:+4,1:-3,4:-2,3:-3,5:+4,6:+3,1:-1,0:+4,3:-1,1:-1,5:+3", clocks: [1, 3], par: 10),
        problem(41, String(localized: "level.escapement-41.title", defaultValue: "Flyback",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-4,4:-2,3:-3,4:+2,5:+5,2:-1,1:-1,4:-5,2:-1,1:-1,3:+2,2:-1,1:-1,5:-5,2:-1,1:-1,4:-4,2:-1,1:-1,5:+3,2:-1,1:-1,4:+3,2:-1,1:-1,5:-2", clocks: [1, 2], par: 11),
        problem(42, String(localized: "level.escapement-42.title", defaultValue: "Tachymeter",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,5:-4,2:-5,1:-2,4:-3,6:+2,3:-2,1:-3,5:+5,4:-4,3:-5,6:-2,1:-2,5:-2,6:-3,1:-1,6:-5,1:-1,5:-3", clocks: [1, 3], par: 11),
        // Retrograde.
        problem(43, String(localized: "level.escapement-43.title", defaultValue: "Spring forward",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "1:+2,3:+4,2:+4,1:+1,2:-5,1:+1,0:-1,2:+3,1:+1,0:-1,2:-2,1:+1,0:-1,1:+1,0:-1,2:+4,1:+1,0:-1,4:+3,1:+1,0:-1,2:+5", clocks: [0, 1], back: [1], par: 9),
        problem(44, String(localized: "level.escapement-44.title", defaultValue: "Recoil",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:+1,4:-3,3:+1,4:-4,3:+4,6:-2,5:-3,6:-5,1:-2,4:-3,3:+3,6:+2,1:-1,6:-2,1:-2,4:+5,3:+1,5:+5", clocks: [1, 3], back: [3], par: 10),
        problem(45, String(localized: "level.escapement-45.title", defaultValue: "Backlash",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "2:+1,0:+2,2:+5,4:-2,5:-5,6:+3,5:-4,1:-1,4:-5,2:+1,1:-1,5:+5,2:+1,1:-1,6:-4,2:+1,1:-1,4:+5,2:+1,1:-1,5:+4,2:+1,1:-1,4:+5", clocks: [1, 2], back: [2], par: 11),
        problem(46, String(localized: "level.escapement-46.title", defaultValue: "Ebb tide",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "1:+3,4:-4,3:+2,2:-5,1:+4,3:-3,4:+4,3:+4,0:-1,4:+4,1:+1,0:-1,3:+4,1:+1,0:-1,4:+2,1:+1,0:-1,3:-3,1:+1,0:-1,2:-2,1:+1,0:-1", clocks: [0, 1], back: [1], par: 12),
        problem(47, String(localized: "level.escapement-47.title", defaultValue: "Turnback",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:+2,5:+2,0:+5,3:+2,5:-4,1:-1,0:-4,3:+3,1:-1,6:-3,1:-2,5:+4,0:-2,3:+4,1:-2,5:-3,6:-5,1:-2,5:-5,0:+2,3:+1,1:-1,5:+2", clocks: [1, 3], back: [3], par: 12),
        problem(48, String(localized: "level.escapement-48.title", defaultValue: "Tide clock",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-5,5:+3,4:+3,5:-4,4:+3,0:-3,1:-1,3:-3,2:+1,1:-1,5:-2,2:+1,1:-1,4:-5,2:+1,1:-1,5:-4,2:+1,1:-1,4:+5,2:+1,1:-1,5:-2,2:+1,1:-1,0:+3", clocks: [1, 2], back: [2], par: 12),
        // Triple Calendar.
        problem(49, String(localized: "level.escapement-49.title", defaultValue: "Weekday",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:-1,1:-3,4:-2,3:-1,4:+5,5:-2,3:-1,2:+2,3:-1,1:-3,4:-5,5:-5,3:-2,2:-3,3:-1,1:-1,2:+4,3:-1,1:-1,2:+2,3:-1,1:-1,2:+4", clocks: [1, 3, 5], par: 9),
        problem(50, String(localized: "level.escapement-50.title", defaultValue: "Fortnight",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:-1,0:-3,3:-5,5:-2,6:-5,5:+5,6:+5,2:-1,1:-1,5:-3,3:-1,2:-1,1:-1,6:+4,3:-1,2:-1,1:-1,5:+3,3:-1,2:-1,1:-1,6:+3,3:-1,2:-1,1:-1,0:-2", clocks: [1, 2, 3], par: 10),
        problem(51, String(localized: "level.escapement-51.title", defaultValue: "Lunar month",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "2:+5,4:-3,5:-4,6:-5,5:+4,4:+4,3:-1,2:+1,1:-1,5:-3,3:-1,2:+1,1:-1,4:-3,3:-1,2:+1,1:-1,0:-2,3:-1,2:+1,1:-1,3:-1,2:+1,1:-1", clocks: [1, 2, 3], back: [2], par: 10),
        problem(52, String(localized: "level.escapement-52.title", defaultValue: "Almanac",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:-1,4:-4,3:-1,2:-5,3:-2,6:+5,0:+3,3:-2,6:-3,5:-1,1:-1,0:-5,5:-3,3:-3,1:-3,0:+2,5:-1,3:-2,1:-1,6:-2,5:-1,1:-1,6:+2", clocks: [1, 3, 5], par: 11),
        problem(53, String(localized: "level.escapement-53.title", defaultValue: "Solstice",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-5,5:+4,4:-5,5:-5,4:-4,5:+3,3:-1,2:-1,1:-1,0:+4,3:-1,2:-1,1:-1,5:-3,3:-1,2:-1,1:-1,4:+4,3:-1,2:-1,1:-1,0:+4,3:-1,2:-1,1:-1,5:+4", clocks: [1, 2, 3], par: 10),
        problem(54, String(localized: "level.escapement-54.title", defaultValue: "Equinox",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:-1,0:-5,3:-1,4:-2,3:-1,2:+5,3:-2,6:-2,0:-5,3:-3,6:-2,5:-1,1:-1,6:-2,5:-4,1:-1,2:-2,3:-2,1:-2,2:+2,3:-1,1:-2,4:-3,5:-1,3:-1,2:-2", clocks: [1, 3, 5], par: 12),
        // Countdown.
        problem(55, String(localized: "level.escapement-55.title", defaultValue: "Curfew",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+2,4:+3,2:+4,1:+1,6:+5,1:+1,6:+4,1:+1,2:+4,1:+1,0:+4,1:+1,2:+3,1:+1,6:+5,1:+1,6:+4,1:+1,6:-2,1:+1", clocks: [1], back: [1], par: 11),
        problem(56, String(localized: "level.escapement-56.title", defaultValue: "Last orders",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+1,6:+5,1:+5,4:-5,5:+4,4:-2,5:+2,0:-3,2:+1,1:+1,4:-3,2:+1,1:+1,5:+2,2:+1,1:+1,4:-2,2:+1,1:+1,3:+3,2:+1,1:+1,5:-4,2:+1,1:+1,4:+3", clocks: [1, 2], back: [1, 2], par: 12),
        problem(57, String(localized: "level.escapement-57.title", defaultValue: "Deadline",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "3:+3,4:+5,3:+4,5:+2,6:-5,5:-5,1:+1,0:+5,3:+2,1:+3,5:+5,4:-3,3:+1,0:+4,3:+1,1:+1,2:+5,3:+1,1:+2,4:-2,3:+1,5:+2", clocks: [1, 3], back: [1, 3], par: 13),
        problem(58, String(localized: "level.escapement-58.title", defaultValue: "Final hour",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+2,3:+2,0:-2,1:+4,3:-3,4:-5,5:-4,6:-4,1:+1,6:+4,1:+5,4:+5,3:+2,4:-3,5:-4,2:-4,1:+2,4:-5,5:+3", clocks: [1], back: [1], par: 14),
        problem(59, String(localized: "level.escapement-59.title", defaultValue: "Time's up",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "2:+3,0:+3,2:+2,6:+5,3:-4,2:+2,4:+3,1:+1,5:+3,2:+1,1:+1,4:-2,2:+1,1:+1,5:-5,2:+1,1:+1,4:+4,2:+1,1:+1,5:+2,2:+1,1:+1,4:+5", clocks: [1, 2], back: [1, 2], par: 12),
        problem(60, String(localized: "level.escapement-60.title", defaultValue: "Zero hour",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+1,0:+5,1:+4,5:-4,4:+2,3:+2,2:-3,1:+1,2:+4,1:+5,5:+4,4:-4,5:+3,4:+3,6:+2,1:+4,5:+2,4:+4,3:-2,2:-5", clocks: [1], back: [1], par: 15),
        // Gear Train.
        problem(61, String(localized: "level.escapement-61.title", defaultValue: "Pinion",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-1,0:-4,1:-1,3:+2,2:-1,1:-1,6:-3,2:-1,1:-1,3:+3,2:-1,1:-1,3:+5,2:-1,1:-1,0:-5,2:-1,1:-1,0:+5,2:-1,1:-1,6:+4,2:-1,1:-1,6:-2,2:-1,1:-1,2:-1,1:-1,2:-1,1:-1,0:-3", clocks: [1, 2], par: 12),
        problem(62, String(localized: "level.escapement-62.title", defaultValue: "Arbor",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-2,3:-2,4:+4,0:-3,3:-3,2:-2,4:-4,0:-1,3:-5,1:+1,0:-1,2:-5,1:+1,0:-1,2:+4,1:+1,0:-1,3:-5,1:+1,0:-1,4:+5,1:+1,0:-1,3:+5,1:+1,0:-1,4:+2,1:+1,0:-1,4:+2", clocks: [0, 1], back: [1], par: 13),
        problem(63, String(localized: "level.escapement-63.title", defaultValue: "Third wheel",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "2:+4,4:-2,5:+5,4:+5,0:-2,2:+1,0:+5,2:+2,5:+4,1:+1,4:+5,2:+1,1:+1,5:+4,2:+1,1:+1,4:+4,2:+1,1:+1,5:-3,2:+1,1:+1,4:-3,2:+1,1:+1,5:+3", clocks: [1, 2], back: [1, 2], par: 12),
        problem(64, String(localized: "level.escapement-64.title", defaultValue: "Barrel",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-1,0:+3,1:-5,5:-4,4:-5,5:+3,4:-4,5:-3,2:+1,1:-1,4:+2,2:+1,1:-1,3:+4,2:+1,1:-1,5:-4,2:+1,1:-1,0:+3,2:+1,1:-1,5:-3,2:+1,1:-1,4:+3", clocks: [1, 2], back: [2], par: 12),
        problem(65, String(localized: "level.escapement-65.title", defaultValue: "Motion work",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "2:+2,4:-2,3:+4,2:+5,4:-2,5:-3,6:-3,5:+3,1:+1,6:+5,2:+1,1:+1,4:+4,2:+1,1:+1,5:-4,2:+1,1:+1,4:-3,2:+1,1:+1,5:-5,2:+1,1:+1,4:+3", clocks: [1, 2], back: [1, 2], par: 12),
        problem(66, String(localized: "level.escapement-66.title", defaultValue: "Centre wheel",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,4:+4,6:+2,1:-4,5:+3,4:-5,5:+4,4:+3,2:-1,1:-1,5:-2,2:-1,1:-1,4:+3,2:-1,1:-1,5:+5,2:-1,1:-1,4:-5,2:-1,1:-1,5:+3,2:-1,1:-1,4:+3", clocks: [1, 2], par: 12),
        // Dead Beat.
        problem(67, String(localized: "level.escapement-67.title", defaultValue: "Lull",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-1,0:-4,1:-1,2:+2,1:-1,6:-3,1:-2,2:+3,1:-1,2:+5,1:-1,0:-5,1:-1,0:+5,1:-1,6:+4,1:-1,6:-2,1:-3,0:-3", clocks: [1], par: 13),
        problem(68, String(localized: "level.escapement-68.title", defaultValue: "Interlude",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-5,4:-5,0:-5,3:-3,2:-4,3:-2,2:-3,1:+3,0:-4,2:+2,3:+3,2:-3,4:-2", clocks: [0], par: 14),
        problem(69, String(localized: "level.escapement-69.title", defaultValue: "Siesta",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-3,2:-2,1:-1,2:+4,1:-1,0:+3,1:-2,5:-5,6:-3,1:-1,2:-2,1:-3,4:-5,3:+2,2:+4,1:-4,5:+2,4:-4,3:-3,4:+5", clocks: [1], par: 15),
        problem(70, String(localized: "level.escapement-70.title", defaultValue: "Respite",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-3,1:-5,0:-2,2:-3,4:+5,0:-2,3:-5,4:+5,0:-2,3:-4,1:-5,0:-1,4:-5,0:-2,3:-2,4:-4,0:-4,2:+2,3:-3,2:+2,3:-2", clocks: [0], par: 16),
        problem(71, String(localized: "level.escapement-71.title", defaultValue: "Intermission",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,0:-2,1:-2,0:+2,1:-4,3:+2,4:+2,5:-2,0:+3,1:-2,5:-3,2:+3,1:-1,6:-3,1:-2,2:-3,1:-1,0:+3,1:-3,4:+5,3:-5,4:+4", clocks: [1], par: 17),
        problem(72, String(localized: "level.escapement-72.title", defaultValue: "Hiatus",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,4:-4,0:-4,1:-2,4:-3,2:+2,1:-2,5:-4,2:+2,1:-5,4:-2,5:-5,4:-5,3:-4,2:+3,1:-2,5:+4,0:-4,1:-2,5:+5,6:+2,1:-3,0:+4", clocks: [1], par: 18),
        // Fusee.
        problem(73, String(localized: "level.escapement-73.title", defaultValue: "Sundial",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-2,2:-3,1:+3,0:-1,4:+5,0:-1,4:+3,0:-1,4:+2,0:-1,1:-3,0:-3,1:-4,0:-1,1:+4,0:-1,4:-3,0:-1,4:+2,0:-1,1:-2,0:-3,3:+4,2:+3,1:-2,0:-1,1:-4", clocks: [0], par: 17),
        problem(74, String(localized: "level.escapement-74.title", defaultValue: "Gnomon",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-1,2:-5,1:-3,4:+2,3:+3,0:+3,1:-4,3:-5,4:+2,5:+5,6:-3,1:-5,4:+5,5:-3,4:+2,3:+2,0:-3,1:-3,0:+3,1:-2,4:-2,6:-5", clocks: [1], par: 18),
        problem(75, String(localized: "level.escapement-75.title", defaultValue: "Noon mark",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-4,3:+5,2:+4,3:-4,1:-2,0:-2,2:+3,1:+4,0:-1,1:-3,0:-3,2:+4,3:-5,4:+5,0:-1,1:-4,0:-5,3:-4,2:-5,3:-5,2:-3,1:-3,0:-3,3:+2,2:+5,1:-4", clocks: [0], par: 19),
        problem(76, String(localized: "level.escapement-76.title", defaultValue: "Meridian",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,5:+4,2:+2,1:-4,3:+4,4:-2,5:-3,6:+4,1:-5,3:+5,4:-5,5:-3,4:+2,6:+3,1:-4,3:+5,4:-5,3:+3,0:+3,1:-1,0:+4,1:-2,3:-5,2:-4,1:-1,6:-4", clocks: [1], par: 19),
        problem(77, String(localized: "level.escapement-77.title", defaultValue: "Solar time",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .pent, "0:-4,2:-4,3:-3,2:+2,4:-3,0:-1,4:+2,0:-4,3:-4,2:-4,3:+2,4:+2,0:-3,2:+2,3:-4,1:+2,0:-1,4:-3,0:-4,2:-5,3:-5,2:+2,4:+3,0:-2,3:+5,1:-4,0:-2,2:-3,3:-5", clocks: [0], par: 21),
        problem(78, String(localized: "level.escapement-78.title", defaultValue: "Analemma",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-5,4:+3,5:-4,4:+2,3:+4,2:-5,1:-5,5:-2,4:-4,5:-4,4:+4,2:+5,1:-4,5:+3,4:+2,3:-5,0:-3,1:-2,3:-2,6:-5,1:-1,2:-2,1:-1,6:-4,1:-1,4:+5", clocks: [1], par: 19),
        // Tourbillon.
        problem(79, String(localized: "level.escapement-79.title", defaultValue: "Water clock",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+2,5:-2,0:-3,1:+1,0:-2,1:+1,6:+5,1:+1,0:-4,1:+3,6:+2,1:+1,0:+3,1:+2,4:+3,2:-3,1:+1,0:+4,1:+2,3:-5,2:+2,1:+1,0:+3,1:+2,3:+4,2:+3", clocks: [1], back: [1], par: 17),
        problem(80, String(localized: "level.escapement-80.title", defaultValue: "Candle clock",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+2,5:+3,0:-4,1:+5,4:+3,5:+3,4:+4,3:+2,0:-3,1:+1,6:+5,1:+4,4:+4,5:-3,4:+2,0:+3,1:+2,4:-3,0:+4,1:+5,3:-4,4:+2,3:-3,4:+3,5:+3", clocks: [1], back: [1], par: 19),
        problem(81, String(localized: "level.escapement-81.title", defaultValue: "Nocturnal",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+2,4:+5,0:-3,1:+1,6:-4,1:+4,3:-4,4:+2,5:+5,2:+2,1:+1,6:+4,1:+3,4:-2,5:-4,6:-4,1:+2,3:+3,2:-3,1:+5,5:+3,4:+3,5:+2,4:-4,3:+3", clocks: [1], back: [1], par: 18),
        problem(82, String(localized: "level.escapement-82.title", defaultValue: "Astrolabe",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+2,5:+3,6:-3,1:+2,5:+5,6:-5,1:+3,4:+4,5:-2,2:+5,1:+1,2:+3,1:+5,4:+4,3:+5,4:-2,5:-3,6:-5,1:+3,3:-5,4:+3,6:+4,1:+3,3:+4,4:-4,0:-5", clocks: [1], back: [1], par: 19),
        problem(83, String(localized: "level.escapement-83.title", defaultValue: "Night watch",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+3,4:+5,5:+5,6:+2,1:+2,5:+4,6:-5,1:+2,3:-3,6:-3,1:+3,4:-4,3:-3,2:+2,1:+5,5:-4,4:-3,5:-2,4:-3,6:+5,1:+4,5:+5,4:+3,3:-4,0:+5", clocks: [1], back: [1], par: 19),
        problem(84, String(localized: "level.escapement-84.title", defaultValue: "Small hours",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:+3,5:-3,4:-4,0:+3,1:+2,5:+2,0:+5,1:+5,5:-2,4:+3,5:-3,4:-3,0:-5,1:+3,5:+3,4:+4,0:+3,1:+4,3:-3,4:-3,5:+5,0:-5,1:+3,5:-4,4:+4,6:+5", clocks: [1], back: [1], par: 20),
        // Perpetual.
        problem(85, String(localized: "level.escapement-85.title", defaultValue: "Regulator",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,4:-2,2:+5,1:-3,5:+4,4:+2,0:+2,1:-3,3:-5,4:-3,0:+3,1:-1,6:-2,1:-2,5:+4,6:-4,1:-1,0:+2,1:-1,2:-4,1:-2,6:-4,1:-1,2:-3,1:-2,6:-4", clocks: [1], par: 18),
        problem(86, String(localized: "level.escapement-86.title", defaultValue: "Chronometer",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-1,0:+5,1:-2,3:+4,0:+3,1:-3,4:+2,5:-5,2:+3,1:-3,4:+5,5:+3,6:-2,1:-5,4:+3,5:+4,4:-3,3:-5,0:+4,1:-2,3:-5,2:-2,1:-3,3:+2,4:+5,3:+5", clocks: [1], par: 19),
        problem(87, String(localized: "level.escapement-87.title", defaultValue: "Longcase clock",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,5:-4,2:+4,1:-2,3:-5,6:+5,1:-3,5:+2,4:+2,2:-4,1:-2,5:+5,2:-5,1:-3,3:-2,4:-3,2:+4,1:-2,3:-2,6:-4,1:-5,4:+4,3:-3,4:+5,3:+5,4:+2", clocks: [1], par: 19),
        problem(88, String(localized: "level.escapement-88.title", defaultValue: "Atomic clock",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-2,3:-2,6:+3,1:-2,4:-4,2:-5,1:-4,5:-3,4:+3,3:-3,6:+2,1:-3,4:+4,3:-5,2:-3,1:-5,4:+2,3:+5,4:+3,5:+4,0:-5,1:-2,4:-5,6:+5,1:-1,3:+3", clocks: [1], par: 19),
        problem(89, String(localized: "level.escapement-89.title", defaultValue: "Millennium",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-5,4:+2,3:-3,4:-5,3:-2,0:-3,1:-3,4:+2,3:+2,6:+4,1:-3,4:+3,5:-4,6:+2,1:-5,4:+4,3:+4,4:-2,3:-5,0:+2,1:-1,6:+2,1:-3,3:-3,4:-5,2:+2", clocks: [1], par: 20),
        problem(90, String(localized: "level.escapement-90.title", defaultValue: "Eternity",
                           comment: "Escapement level title, a part of a clock or a word for time"),
                .hex, "1:-3,4:-3,3:-2,2:+2,1:-2,5:+4,6:+3,1:-5,4:-5,3:+3,4:+5,3:-4,6:+4,1:-3,4:+5,3:+5,2:-3,1:-2,5:+3,6:-4,1:-3,4:-2,3:-3,0:-4,1:-1,4:-3", clocks: [1], par: 19),
    ]

    /// The book's chapters, six problems each.
    static let escapementChapters = [
        String(localized: "chapter.escapement.1", defaultValue: "The Clock", comment: "Escapement chapter: one clock"),
        String(localized: "chapter.escapement.2", defaultValue: "Tempo",
               comment: "Escapement chapter: a chess player's word for a move as a unit of time"),
        String(localized: "chapter.escapement.3", defaultValue: "Two Clocks", comment: "Escapement chapter"),
        String(localized: "chapter.escapement.4", defaultValue: "Wound Back",
               comment: "Escapement chapter: a clock that ticks the other way"),
        String(localized: "chapter.escapement.5", defaultValue: "Grand Complication",
               comment: "Escapement chapter: a watchmaking word for a watch of many functions"),
        String(localized: "chapter.escapement.6", defaultValue: "Long Count",
               comment: "Escapement chapter: a calendar that counts days in the thousands; one forward clock owing many ticks"),
        String(localized: "chapter.escapement.7", defaultValue: "Chronograph",
               comment: "Escapement chapter: a watch that times with hands of its own; two forward clocks"),
        String(localized: "chapter.escapement.8", defaultValue: "Retrograde",
               comment: "Escapement chapter: a watch hand that runs back; a forward and a wound-back clock"),
        String(localized: "chapter.escapement.9", defaultValue: "Triple Calendar",
               comment: "Escapement chapter: a watch showing day, date and month; three clocks"),
        String(localized: "chapter.escapement.10", defaultValue: "Countdown",
               comment: "Escapement chapter: every clock wound back"),
        String(localized: "chapter.escapement.11", defaultValue: "Gear Train",
               comment: "Escapement chapter: a clock's wheels, each driving the next; neighbouring clocks"),
        String(localized: "chapter.escapement.12", defaultValue: "Dead Beat",
               comment: "Escapement chapter: an escapement whose hand stands still between beats; waits"),
        String(localized: "chapter.escapement.13", defaultValue: "Fusee",
               comment: "Escapement chapter: a cone that evens a mainspring's pull; one forward clock owing more"),
        String(localized: "chapter.escapement.14", defaultValue: "Tourbillon",
               comment: "Escapement chapter: a cage that turns a watch's escapement; one wound-back clock owing many ticks"),
        String(localized: "chapter.escapement.15", defaultValue: "Perpetual",
               comment: "Escapement chapter: a calendar watch that never needs setting; the book's deepest problems"),
    ]
    /// Each chapter's opener adds its rule to the stipulation, as its old title taught it (Jack's call N1, round 13),
    /// one whole key each so a translator sees both sentences together.
    private static func escapementOpener(_ chapter: Int, budget: Int) -> String {
        switch chapter {
        case 0: String(localized: "rule.escapement.1", defaultValue: "Unstir in \(budget) ticks. A clock ticks after every move. Each let-go is a move.",
                       comment: "Escapement's note under the tank opening its first chapter: the tick budget, then the chapter's rule")
        case 1: String(localized: "rule.escapement.2", defaultValue: "Unstir in \(budget) ticks. Sometimes the first move is to wait.",
                       comment: "Escapement's note under the tank opening its second chapter: the tick budget, then the chapter's rule")
        case 2: String(localized: "rule.escapement.3", defaultValue: "Unstir in \(budget) ticks. Two clocks tick in turn.",
                       comment: "Escapement's note under the tank opening its third chapter: the tick budget, then the chapter's rule")
        case 3: String(localized: "rule.escapement.4", defaultValue: "Unstir in \(budget) ticks. A wound-back clock ticks the other way.",
                       comment: "Escapement's note under the tank opening its fourth chapter: the tick budget, then the chapter's rule")
        case 4: String(localized: "rule.escapement.5", defaultValue: "Unstir in \(budget) ticks. Three clocks.",
                       comment: "Escapement's note under the tank opening its fifth chapter: the tick budget, then the chapter's rule")
        case 5: String(localized: "rule.escapement.6", defaultValue: "Unstir in \(budget) ticks. Not every loose seam is due.",
                       comment: "Escapement's note under the tank opening its sixth chapter: the tick budget, then the chapter's rule")
        case 6: String(localized: "rule.escapement.7", defaultValue: "Unstir in \(budget) ticks. Read both dials before every move.",
                       comment: "Escapement's note under the tank opening its seventh chapter: the tick budget, then the chapter's rule")
        case 7: String(localized: "rule.escapement.8", defaultValue: "Unstir in \(budget) ticks. One clock forward, one wound back.",
                       comment: "Escapement's note under the tank opening its eighth chapter: the tick budget, then the chapter's rule")
        case 8: String(localized: "rule.escapement.9", defaultValue: "Unstir in \(budget) ticks. One move, three ticks.",
                       comment: "Escapement's note under the tank opening its ninth chapter: the tick budget, then the chapter's rule")
        case 9: String(localized: "rule.escapement.10", defaultValue: "Unstir in \(budget) ticks. Every clock wound back.",
                       comment: "Escapement's note under the tank opening its tenth chapter: the tick budget, then the chapter's rule")
        case 10: String(localized: "rule.escapement.11", defaultValue: "Unstir in \(budget) ticks. One clock's tick can free the next.",
                        comment: "Escapement's note under the tank opening its eleventh chapter: the tick budget, then the chapter's rule")
        case 11: String(localized: "rule.escapement.12", defaultValue: "Unstir in \(budget) ticks. A wait can fall anywhere.",
                        comment: "Escapement's note under the tank opening its twelfth chapter: the tick budget, then the chapter's rule")
        case 12: String(localized: "rule.escapement.13", defaultValue: "Unstir in \(budget) ticks. Count the moves each seam can wait.",
                        comment: "Escapement's note under the tank opening its thirteenth chapter: the tick budget, then the chapter's rule")
        case 13: String(localized: "rule.escapement.14", defaultValue: "Unstir in \(budget) ticks. Every seam has its move.",
                        comment: "Escapement's note under the tank opening its fourteenth chapter: the tick budget, then the chapter's rule")
        default: String(localized: "rule.escapement.15", defaultValue: "Unstir in \(budget) ticks. No move is spare.",
                        comment: "Escapement's note under the tank opening its last chapter: the tick budget, then the chapter's rule")
        }
    }

    private static func problem(_ n: Int, _ title: String, _ layout: Layout, _ scramble: String, clocks: [Int],
                                back: [Int] = [], par: Int) -> Level {
        var level = Level(id: Pack.escapement.id(n), pack: .escapement, label: String(format: "%02d", n), title: title,
                          picture: .engineTurned, layout: layout, scramble: .parse(scramble, in: layout), ratchets: Set(clocks), woundBack: Set(back),
                          chapter: escapementChapters[(n - 1) / 6],
                          // A heal hands the clock its seam and it ticks; a wait, and it ticks again.
                          demo: n == 1 ? .parse("0:-3,1:+2", in: .tri) : [], fixedPar: par)
        // Problem 2 is the first whose par needs a wait, so its stipulation names the control.
        level.note = (n - 1) % 6 == 0 ? escapementOpener((n - 1) / 6, budget: level.budget)
            : n == 2 ? String(localized: "rule.escapement.wait", defaultValue: "Unstir in \(level.budget) ticks. Tap wait: the clock ticks, nothing turns.",
                              comment: "Escapement's note under the tank on problem 2, the first that needs a wait: the tick budget, then what the wait control does")
            : ""
        return level
    }

    /// Prism's 90 specimens, `docs/prism-design.md`'s table: fifteen trays of six, each on its own plate. One white rod
    /// holds the bottom entry, so no channel is ever clean alone, and in six specimens of trays 13 to 15 a second
    /// stir buried mid-stack (Jack, 2026-11-28), and nothing else; no entry merges as it is dealt; the first five
    /// trays' stacks are at most 8 deep, as deeper ones read too busy (Jack's call PK1), and the ten the treble added
    /// (Jack, 2026-11-27) climb to 16, no rod stirred more than three times; par is the depth (`testPrismLevels`), the
    /// solver's optimum (`testPrismParIsTheOptimum`). `scripts/prism-levels.sh table` measures them.
    static let prism: [Level] = [
        // Two Colours, on the fern: red and cyan, which share no channel, so they always pass each other.
        (Layout.tri, "0:r,1:c,2:w", "2:+3,0:+4,1:-3",
         String(localized: "level.prism-1.title", defaultValue: "Frond",
                comment: "Prism level title, the plate's specimen")),
        (.quad, "0:r,1:c,2:r,3:w", "3:+3,2:-4,1:+3,0:+5",
         String(localized: "level.prism-2.title", defaultValue: "Bracken",
                comment: "Prism level title, the plate's specimen")),
        (.eye, "0:r,1:c,2:r,3:w", "3:+4,0:-3,2:+2,1:+5,0:+3",
         String(localized: "level.prism-3.title", defaultValue: "Fiddlehead",
                comment: "Prism level title, the plate's specimen")),
        (.quad, "0:r,1:r,2:c,3:w", "3:-3,0:+3,1:+4,2:-5,0:-2,1:+3",
         String(localized: "level.prism-4.title", defaultValue: "Maidenhair",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:r,1:r,2:c,3:c,4:w", "4:+3,0:+4,2:-3,1:+2,3:+4,0:-3,2:+5",
         String(localized: "level.prism-5.title", defaultValue: "Spore",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:c,1:c,2:c,3:r,4:r,5:w,6:c", "5:-2,1:+5,6:+3,1:-5,4:-5,0:+3,2:-3,3:-4",
         String(localized: "level.prism-6.title", defaultValue: "Tree fern",
                comment: "Prism level title, the plate's specimen")),
        // Three Colours, on the seed heads: red, green and blue, three words that never meet.
        (.quad, "0:b,1:g,2:r,3:w", "3:-4,2:-5,1:-4,0:-3",
         String(localized: "level.prism-7.title", defaultValue: "Dandelion",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:b,1:g,2:r,3:w,4:r", "3:+3,1:-5,0:+4,4:-4,2:-2",
         String(localized: "level.prism-8.title", defaultValue: "Thistle",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:r,1:g,2:b,3:w,4:r", "3:-3,2:+2,1:-2,0:+3,4:+2,0:-2",
         String(localized: "level.prism-9.title", defaultValue: "Sunflower",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:g,1:g,2:r,3:b,4:w", "4:+4,2:+4,1:+2,0:+2,3:+5,1:+3",
         String(localized: "level.prism-10.title", defaultValue: "Poppy",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:g,1:w,2:b,3:b,4:r", "1:-5,2:-4,3:-5,0:+3,2:-5,4:-5,3:+5",
         String(localized: "level.prism-11.title", defaultValue: "Sycamore",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:b,1:w,2:r,3:r,4:g", "1:+5,2:-2,4:+3,0:+4,3:-2,2:-3,3:-3,2:+4",
         String(localized: "level.prism-12.title", defaultValue: "Acorn",
                comment: "Prism level title, the plate's specimen")),
        // Colour Order, on the medusae: cyan, magenta and yellow, each pair sharing a channel, so overlapping inks block.
        (.tri, "0:m,1:c,2:w", "2:-5,1:+5,0:-4,1:-5",
         String(localized: "level.prism-13.title", defaultValue: "Jellyfish",
                comment: "Prism level title, the plate's specimen")),
        (.quad, "0:w,1:m,2:c,3:y", "0:-5,1:+4,3:-4,2:-2",
         String(localized: "level.prism-14.title", defaultValue: "Moon jelly",
                comment: "Prism level title, the plate's specimen")),
        (.quad, "0:y,1:w,2:m,3:c", "1:-3,2:-3,0:+5,3:+3,2:+5",
         String(localized: "level.prism-15.title", defaultValue: "Sea nettle",
                comment: "Prism level title, the plate's specimen")),
        (.eye, "0:c,1:w,2:y,3:m", "1:+5,0:+5,2:-2,0:-5,3:+5",
         String(localized: "level.prism-16.title", defaultValue: "Tentacles",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:c,1:c,2:m,3:w,4:y", "3:+3,0:+5,4:+3,0:+3,2:-2,1:+2",
         String(localized: "level.prism-17.title", defaultValue: "Lion's mane",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:m,1:y,2:c,3:w,4:y", "3:+3,2:+5,4:+5,1:+4,0:-3,1:-5,2:-3",
         String(localized: "level.prism-18.title", defaultValue: "Compass jelly",
                comment: "Prism level title, the plate's specimen")),
        // Overprint, on the radiolarians: primaries and inks together; red passes cyan, and blocks yellow and magenta.
        (.quad, "0:c,1:b,2:y,3:w", "3:-5,2:-2,1:-4,0:+3,1:-3,0:-3",
         String(localized: "level.prism-19.title", defaultValue: "Plankton",
                comment: "Prism level title, the plate's specimen")),
        (.eye, "0:w,1:m,2:g,3:b", "0:-2,2:+3,3:+4,1:+3,3:-2,1:-4",
         String(localized: "level.prism-20.title", defaultValue: "Lattice",
                comment: "Prism level title, the plate's specimen")),
        (.eye, "0:w,1:b,2:y,3:m", "0:-4,3:+5,1:-2,2:-3,3:+5,1:+3,3:-4",
         String(localized: "level.prism-21.title", defaultValue: "Pollen",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:c,1:w,2:b,3:m,4:g", "1:+3,4:-2,0:+2,2:-2,3:+5,4:-5,2:+5",
         String(localized: "level.prism-22.title", defaultValue: "Sunburst",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:m,1:r,2:c,3:b,4:w", "4:+5,3:+2,0:-5,2:-3,1:+3,0:-5,1:-2,0:+2",
         String(localized: "level.prism-23.title", defaultValue: "Sea urchin",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:y,1:w,2:g,3:c,4:m", "1:-2,4:-5,3:-5,0:+3,2:+3,3:+3,4:+2,3:+2",
         String(localized: "level.prism-24.title", defaultValue: "Honeycomb",
                comment: "Prism level title, the plate's specimen")),
        // Spectrum, on the nautilus: every mask on one tank.
        (.tri, "0:w,1:m,2:r", "0:+2,1:+5,2:+3,1:-2,2:-2,1:-3",
         String(localized: "level.prism-25.title", defaultValue: "Ammonite",
                comment: "Prism level title, the plate's specimen")),
        (.quad, "0:y,1:c,2:r,3:w", "3:+5,2:+4,1:-4,0:-4,1:-4,0:+2,1:-4",
         String(localized: "level.prism-26.title", defaultValue: "Oyster",
                comment: "Prism level title, the plate's specimen")),
        (.eye, "0:b,1:w,2:m,3:y", "1:-4,0:+3,2:-2,3:-3,0:+5,2:+3,0:+3",
         String(localized: "level.prism-27.title", defaultValue: "Conch",
                comment: "Prism level title, the plate's specimen")),
        (.eye, "0:w,1:r,2:m,3:b", "0:-3,2:-2,3:-3,1:-5,2:+4,1:+5,2:-2,1:-2",
         String(localized: "level.prism-28.title", defaultValue: "Pearl",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:c,1:m,2:b,3:y,4:w", "4:-4,3:+5,0:-3,2:+2,1:+4,2:-3,1:+3,0:-4",
         String(localized: "level.prism-29.title", defaultValue: "Scallop",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:y,1:m,2:r,3:w,4:g", "3:-3,2:+2,1:-2,2:-2,0:+3,4:+2,1:+2,0:-2",
         String(localized: "level.prism-30.title", defaultValue: "Nautilus",
                comment: "Prism level title, the plate's specimen")),
        // Complements, on the leaves: green with magenta and blue with yellow, each pair passing.
        (.quad, "0:m,1:w,2:g,3:m", "1:-4,2:+4,0:-5,3:-5,0:-3,3:-4,0:+2,3:-2",
         String(localized: "level.prism-31.title", defaultValue: "Oak",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:y,1:y,2:y,3:b,4:w", "4:+4,1:+3,2:+4,3:+2,0:-5,1:-2,0:+5,1:-5,2:-2",
         String(localized: "level.prism-32.title", defaultValue: "Maple",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:w,1:g,2:m,3:m,4:m", "0:-5,1:+5,3:-4,2:+2,4:+4,3:-2,2:+2,3:-2,4:-3",
         String(localized: "level.prism-33.title", defaultValue: "Ginkgo",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:y,1:b,2:b,3:b,4:w", "4:+2,0:-5,3:+3,2:+5,1:-5,3:+2,2:+4,1:+4,2:+4,3:-3",
         String(localized: "level.prism-34.title", defaultValue: "Holly",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:m,1:g,2:g,3:m,4:w,5:m,6:m", "4:-3,6:+2,1:-5,2:+3,0:-4,5:-3,6:+3,0:+4,1:-5,3:-5",
         String(localized: "level.prism-35.title", defaultValue: "Ivy",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:b,2:b,3:b,4:b,5:y,6:w", "6:+4,3:+2,2:+2,5:-3,0:-3,1:+2,4:-5,0:+3,3:-2,0:+4,4:-3",
         String(localized: "level.prism-36.title", defaultValue: "Skeleton leaf",
                comment: "Prism level title, the plate's specimen")),
        // Second Pass, on the moths: rods stirred more than once, read by the sum of their stirs.
        (.pent, "0:w,1:r,2:g,3:b,4:b", "0:+5,4:+5,3:+2,1:+3,4:+4,3:+4,4:-4,3:+3,2:+5",
         String(localized: "level.prism-37.title", defaultValue: "Luna moth",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:m,1:w,2:m,3:m,4:g,5:m,6:m", "1:+3,4:+5,6:+3,0:-5,5:-4,6:-4,2:+2,5:+5,3:-4,6:-3",
         String(localized: "level.prism-38.title", defaultValue: "Hawkmoth",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:w,1:r,2:r,3:r,4:c,5:c,6:r", "0:-4,1:-3,3:+4,6:-2,5:-4,4:-5,1:-2,2:+4,5:-5,1:-3",
         String(localized: "level.prism-39.title", defaultValue: "Swallowtail",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:c,1:y,2:w,3:m,4:m", "2:+2,1:-3,4:+5,3:+2,4:-3,0:+2,4:+4,3:-5,0:+4,1:+3,0:+2",
         String(localized: "level.prism-40.title", defaultValue: "Silk moth",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:g,2:g,3:g,4:w,5:b,6:r", "4:-5,3:-4,6:+4,2:-2,0:-3,3:+5,1:-2,5:+5,2:+2,3:+2,1:+4",
         String(localized: "level.prism-41.title", defaultValue: "Emperor",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:c,1:r,2:w,3:c,4:r,5:c,6:c", "2:-2,5:-2,1:+2,6:+2,0:+3,3:-3,4:+2,5:+3,0:-4,5:+2,0:+3,3:-4",
         String(localized: "level.prism-42.title", defaultValue: "Atlas moth",
                comment: "Prism level title, the plate's specimen")),
        // One Ink, on the reef: a primary and its ink, rods of one colour blocking where they meet.
        (.pent, "0:w,1:r,2:c,3:c,4:c", "0:+2,1:-2,3:-3,4:+4,2:+2,3:+2,4:+4,2:-4,3:-3,2:+2",
         String(localized: "level.prism-43.title", defaultValue: "Brain coral",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:y,1:w,2:b,3:b,4:b", "1:-4,0:+2,4:-3,2:-4,3:-5,4:-2,3:+3,2:-4,3:+5,4:-3,2:+3",
         String(localized: "level.prism-44.title", defaultValue: "Sea fan",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:m,1:g,2:g,3:w,4:m,5:m,6:g", "3:+5,2:-3,5:-4,4:+4,1:+5,2:+3,0:+2,6:+5,4:+3,1:-2,0:-5",
         String(localized: "level.prism-45.title", defaultValue: "Staghorn",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:y,2:y,3:y,4:b,5:w,6:y", "5:+2,1:+5,0:-5,6:-4,1:-4,6:-4,1:-4,6:-2,2:-2,3:+4,4:-3,0:-4",
         String(localized: "level.prism-46.title", defaultValue: "Anemone",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:g,1:w,2:g,3:g,4:g,5:g,6:m", "1:+4,0:-4,2:-3,4:+2,5:+2,6:+5,4:+4,5:+5,0:+4,3:-4,5:-4,2:+2",
         String(localized: "level.prism-47.title", defaultValue: "Sea pen",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:r,1:r,2:r,3:c,4:r,5:r,6:w", "6:-2,2:-5,5:+5,4:+5,5:+3,4:+5,0:-2,3:-4,1:-2,2:+2,5:+5,4:+3",
         String(localized: "level.prism-48.title", defaultValue: "Organ pipe",
                comment: "Prism level title, the plate's specimen")),
        // Trapping, on the diatoms: inks over their primaries, which they block.
        (.pent, "0:m,1:y,2:c,3:w,4:y", "3:-2,1:+3,0:+4,1:-2,4:-5,0:+5,4:+4,0:+5,1:-4,2:-3,4:-2",
         String(localized: "level.prism-49.title", defaultValue: "Diatom",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:g,1:c,2:r,3:w,4:y", "3:+3,1:-5,0:+5,4:-2,1:+2,0:+2,2:+5,1:+3,4:+3,0:+3,4:-5",
         String(localized: "level.prism-50.title", defaultValue: "Frustule",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:y,1:g,2:m,3:r,4:w", "4:-2,2:-4,0:-5,3:-2,1:-5,2:-3,0:-4,1:+4,0:+5,3:-2,1:+5,2:-4",
         String(localized: "level.prism-51.title", defaultValue: "Pillbox",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:m,1:w,2:y,3:c,4:m", "1:+2,4:-2,3:+4,2:+4,4:+4,0:+4,4:+5,0:-2,3:+4,2:+5,3:+5,2:-2",
         String(localized: "level.prism-52.title", defaultValue: "Shuttle",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:y,1:y,2:c,3:m,4:w", "4:-5,1:+2,3:-2,0:-4,2:-3,1:-5,3:-3,2:-2,0:-2,1:+3,2:-4,3:+2",
         String(localized: "level.prism-53.title", defaultValue: "Sieve",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:m,1:m,2:m,3:y,4:c,5:w,6:m", "5:-4,0:+5,4:-3,3:+4,4:+2,0:-4,2:+4,1:+3,3:-4,2:+2,1:+5,6:+3,4:-3",
         String(localized: "level.prism-54.title", defaultValue: "Necklace",
                comment: "Prism level title, the plate's specimen")),
        // Registration, on the fungi: any colours, deeper.
        (.hex, "0:w,1:r,2:r,3:c,4:c,5:c,6:c", "0:+4,1:+2,4:+2,3:+2,6:-4,2:-2,4:+4,3:-5,4:+5,3:-4,5:+3,6:-5",
         String(localized: "level.prism-55.title", defaultValue: "Mushroom",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:y,2:y,3:y,4:b,5:w,6:b", "5:-2,2:-5,0:-3,3:+2,4:-3,1:-5,6:+2,2:-3,1:+3,0:+2,2:+2,4:-4",
         String(localized: "level.prism-56.title", defaultValue: "Toadstool",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:y,2:w,3:b,4:y,5:b,6:y", "2:+3,3:+2,5:+5,4:-3,0:-4,1:-5,5:+3,0:+3,5:-5,6:+2,1:+5,3:+5,0:+2",
         String(localized: "level.prism-57.title", defaultValue: "Morel",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:r,1:r,2:c,3:c,4:r,5:w,6:r", "5:+2,0:-4,3:+2,2:-2,1:+3,6:+5,1:-4,3:+3,6:-4,2:-3,0:+3,1:+5,4:-5",
         String(localized: "level.prism-58.title", defaultValue: "Puffball",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:g,1:g,2:g,3:g,4:m,5:m,6:w", "6:+5,3:+5,5:+2,2:-3,3:-4,0:-4,3:-2,1:-3,4:-2,5:-4,4:+3,5:+3,0:+4",
         String(localized: "level.prism-59.title", defaultValue: "Earthstar",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:c,1:r,2:c,3:c,4:w,5:c,6:r", "4:-5,5:+4,1:+2,0:-3,2:-5,3:-2,5:+2,2:+2,0:+5,5:-5,2:-3,0:+5,6:+4",
         String(localized: "level.prism-60.title", defaultValue: "Inkcap",
                comment: "Prism level title, the plate's specimen")),
        // Misregister, on the feathers.
        (.pent, "0:m,1:m,2:g,3:g,4:w", "4:+2,1:-4,0:+3,3:+5,2:+4,1:+4,0:+2,1:-5,0:+4,3:-5,2:-2,3:+4,2:+5",
         String(localized: "level.prism-61.title", defaultValue: "Quill",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:c,1:c,2:c,3:r,4:r,5:w,6:r", "5:-3,4:+4,3:+4,4:+3,3:-2,0:+2,1:+3,0:-4,1:+3,2:-4,1:-3,2:+5,6:+2",
         String(localized: "level.prism-62.title", defaultValue: "Plume",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:y,2:y,3:y,4:y,5:w,6:b", "5:+4,4:+5,0:+4,6:-2,1:-4,0:-2,2:-3,1:-2,3:-3,6:-5,0:+5,6:+4,4:+3,2:-4",
         String(localized: "level.prism-63.title", defaultValue: "Down",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:w,1:g,2:g,3:m,4:g,5:g,6:g", "0:+2,3:-4,6:+4,1:-2,2:+4,6:+3,4:+4,5:+3,1:+3,4:+3,2:-5,5:+5,4:+2",
         String(localized: "level.prism-64.title", defaultValue: "Barbs",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:b,2:g,3:g,4:w,5:r,6:b", "4:+3,1:-4,3:+2,0:-2,1:+2,6:-2,1:-5,5:-3,2:+5,6:+5,0:-2,3:-2,6:+4,0:-5",
         String(localized: "level.prism-65.title", defaultValue: "Flight feather",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:m,1:w,2:g,3:g,4:g,5:g,6:m", "1:+2,0:+3,2:-3,3:+4,6:+2,0:+5,6:+4,0:-3,4:+4,2:-3,3:-4,2:+5,3:+4,5:-2",
         String(localized: "level.prism-66.title", defaultValue: "Eyespot",
                comment: "Prism level title, the plate's specimen")),
        // Chromatic, on the starfish.
        (.hex, "0:m,1:m,2:g,3:w,4:g,5:g,6:g", "3:+3,6:-2,5:-5,2:+4,0:+3,6:+5,5:-2,4:-3,6:+5,5:+2,4:+4,1:+2,0:-4",
         String(localized: "level.prism-67.title", defaultValue: "Starfish",
                comment: "Prism level title, the plate's specimen")),
        (.pent, "0:b,1:y,2:y,3:w,4:b", "3:-3,1:+3,4:-2,0:-3,2:+2,4:-2,0:-5,1:-3,2:-5,4:-3,0:-3,1:-5,2:-5",
         String(localized: "level.prism-68.title", defaultValue: "Brittle star",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:c,1:r,2:w,3:r,4:r,5:c,6:c", "2:-2,3:-2,5:-5,0:+5,6:+3,4:+5,1:-4,5:-3,0:-4,6:+4,5:+2,3:-3,4:-3,0:+3",
         String(localized: "level.prism-69.title", defaultValue: "Sand dollar",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:w,1:y,2:y,3:y,4:b,5:b,6:b", "0:-3,1:+3,4:+4,5:+5,2:-2,4:-5,1:-4,5:-4,2:+2,1:-2,2:-2,4:+3,6:-5,3:-2",
         String(localized: "level.prism-70.title", defaultValue: "Feather star",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:w,1:r,2:r,3:c,4:r,5:r,6:r", "0:+2,2:-2,1:+5,4:+3,5:+3,2:-2,6:+5,5:-2,6:+3,1:-3,4:-3,5:-4,4:-3,2:+4,3:-4",
         String(localized: "level.prism-71.title", defaultValue: "Sea cucumber",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:g,1:m,2:g,3:m,4:m,5:w,6:g", "5:+2,1:-2,2:+3,3:-3,0:-5,6:+4,2:-2,4:-4,0:+3,2:-4,3:+2,4:-5,6:+2,0:-2,3:-4",
         String(localized: "level.prism-72.title", defaultValue: "Cushion star",
                comment: "Prism level title, the plate's specimen")),
        // Separations, on the beetles.
        (.pent, "0:w,1:r,2:r,3:c,4:c", "0:+2,1:+4,3:-5,2:+4,4:-4,3:-3,4:-4,1:-3,3:+3,2:+5,4:-5,1:+3,2:+3",
         String(localized: "level.prism-73.title", defaultValue: "Scarab",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:r,1:c,2:r,3:w,4:r,5:c,6:c", "3:-5,5:-4,6:-3,5:-2,0:-3,2:-2,0:+2,4:+2,2:+3,6:-5,0:-3,5:+5,1:-5,2:+2",
         String(localized: "level.prism-74.title", defaultValue: "Stag beetle",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:y,2:y,3:b,4:y,5:y,6:w", "6:-3,2:+5,3:-2,1:+4,0:+2,5:+2,4:-4,3:+4,5:+5,4:-4,5:-5,2:-4,0:+5,1:+3,4:+3",
         String(localized: "level.prism-75.title", defaultValue: "Weevil",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:m,1:w,2:g,3:g,4:m,5:g,6:m", "1:+5,0:-2,5:+4,6:+5,4:+3,0:-5,2:-2,6:-4,4:+2,0:-5,1:+3,6:+3,3:+2,2:+5,3:+2",
         String(localized: "level.prism-76.title", defaultValue: "Ladybird",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:c,1:c,2:c,3:r,4:r,5:r,6:w", "6:+5,3:-5,0:-3,4:+3,3:-4,4:-2,3:-2,4:+4,5:-3,6:+3,0:+4,2:-4,0:+2,2:-2,1:+2",
         String(localized: "level.prism-77.title", defaultValue: "Longhorn",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:y,2:w,3:y,4:b,5:y,6:y", "2:+2,4:-3,5:-5,3:+5,0:+5,6:+2,5:-3,6:+3,1:+3,4:-5,6:+3,5:-2,1:-2,0:+4,4:+2,0:-3",
         String(localized: "level.prism-78.title", defaultValue: "Jewel beetle",
                comment: "Prism level title, the plate's specimen")),
        // Interference, on the seahorses.
        (.hex, "0:w,1:g,2:g,3:m,4:g,5:m,6:m", "0:-4,5:+5,3:-5,2:-2,6:+5,4:+3,0:-3,1:+3,2:+5,1:+2,5:-4,2:-3,1:+5,6:+2,5:+3",
         String(localized: "level.prism-79.title", defaultValue: "Seahorse",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:r,1:r,2:r,3:w,4:r,5:c,6:c", "3:-4,2:-3,0:+2,2:-4,0:-3,6:+3,2:-4,0:+2,4:+2,1:+4,5:-2,6:+2,5:-5,6:+4,5:-3",
         String(localized: "level.prism-80.title", defaultValue: "Sea dragon",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:r,1:c,2:r,3:c,4:c,5:w,6:c", "5:+2,0:-5,4:+5,3:-5,4:-4,3:-4,4:-4,3:+3,2:-2,6:-2,1:+4,6:-2,0:+3,2:-4,1:-3",
         String(localized: "level.prism-81.title", defaultValue: "Pipefish",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:w,1:g,2:g,3:m,4:g,5:g,6:g", "0:+2,3:-4,6:+4,1:-2,2:+4,0:+4,4:+4,5:+3,1:+3,4:+3,2:-5,5:+5,4:+2,5:+5,1:+4,6:+4",
         String(localized: "level.prism-82.title", defaultValue: "Kelp",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:r,1:r,2:r,3:c,4:r,5:r,6:w", "6:-2,2:-5,5:+5,4:+5,5:+3,4:+5,0:-2,3:-4,1:-2,2:+2,5:+5,4:+3,1:+4,2:-5,0:+4,1:-4",
         String(localized: "level.prism-83.title", defaultValue: "Wrack",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:b,1:b,2:b,3:b,4:b,5:y,6:w", "6:+4,3:+2,2:+2,5:-3,0:-3,1:+2,4:-5,0:+3,3:-2,0:+4,4:-3,2:+5,1:+5,3:+2,2:-4,1:-4",
         String(localized: "level.prism-84.title", defaultValue: "Sea grass",
                comment: "Prism level title, the plate's specimen")),
        // Full Spectrum, on the octopus: the deepest.
        (.hex, "0:r,1:c,2:r,3:c,4:c,5:c,6:w", "6:-5,4:+3,5:-4,2:-5,0:+3,1:+4,2:-4,4:+3,3:+5,0:+3,4:+5,5:+2,2:-4,3:+3,0:-4",
         String(localized: "level.prism-85.title", defaultValue: "Octopus",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:w,1:r,2:r,3:c,4:r,5:r,6:r", "0:+2,2:-2,1:+5,4:+3,5:+3,2:-2,6:+5,5:-2,6:+3,1:-3,4:-3,5:-4,4:-3,2:+4,3:-4,1:+2",
         String(localized: "level.prism-86.title", defaultValue: "Argonaut",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:g,1:g,2:g,3:g,4:m,5:m,6:w", "6:+5,3:+5,5:+2,2:-3,3:-4,0:-4,3:-2,1:-3,6:+4,5:-4,4:+3,5:+3,0:+4,1:-2,4:-5,2:-3",
         String(localized: "level.prism-87.title", defaultValue: "Squid",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:w,1:y,2:y,3:y,4:b,5:b,6:b", "0:-3,1:+3,4:+4,5:+5,2:-2,4:-5,1:-4,5:-4,2:+2,1:-2,2:-2,0:-4,6:-5,3:-2,5:-3,6:-5",
         String(localized: "level.prism-88.title", defaultValue: "Cuttlefish",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:r,1:r,2:c,3:c,4:r,5:w,6:r", "5:+2,0:-4,3:+2,2:-2,1:+3,6:+5,1:-4,3:+3,6:-4,2:-3,0:+3,1:+5,4:-5,3:+3,0:-2,2:-4",
         String(localized: "level.prism-89.title", defaultValue: "Vampire squid",
                comment: "Prism level title, the plate's specimen")),
        (.hex, "0:g,1:w,2:g,3:g,4:g,5:g,6:m", "1:+4,0:-4,2:-3,4:+2,5:+2,6:+5,4:+4,5:+5,0:+4,3:-4,5:-4,2:+2,3:+2,4:-3,3:+5,2:-2",
         String(localized: "level.prism-90.title", defaultValue: "Kraken",
                comment: "Prism level title, the plate's specimen")),
    ].enumerated().map { i, row in
        let (layout, mask, scramble, title): (Layout, String, String, String) = row
        let masks = Channels.masks(mask)!, tray = i / 6
        return Level(id: Pack.prism.id(i + 1), pack: .prism, label: String(format: "%02d", i + 1), title: title,
                     note: i % 6 == 0 ? prismNotes[tray] : i == 75 ? prismBuriedNote : "", picture: prismPlates[tray], layout: layout,
                     scramble: .parse(scramble, in: layout, masks: masks), chapter: prismTrays[tray], masks: masks)
    }

    /// Prism's trays, six specimens each, and the plate each is engraved on.
    static let prismTrays = [
        String(localized: "chapter.prism.1", defaultValue: "Two Colours", comment: "Prism tray: red and cyan"),
        String(localized: "chapter.prism.2", defaultValue: "Three Colours", comment: "Prism tray: red, green and blue"),
        String(localized: "chapter.prism.3", defaultValue: "Colour Order",
               comment: "Prism tray: inks that block each other"),
        String(localized: "chapter.prism.4", defaultValue: "Overprint",
               comment: "Prism tray: a printing word, primaries and inks together"),
        String(localized: "chapter.prism.5", defaultValue: "Spectrum", comment: "Prism tray: every colour"),
        String(localized: "chapter.prism.6", defaultValue: "Complements", comment: "Prism tray: each primary with the ink that passes it"),
        String(localized: "chapter.prism.7", defaultValue: "Second Pass", comment: "Prism tray: rods stirred more than once"),
        String(localized: "chapter.prism.8", defaultValue: "One Ink", comment: "Prism tray: rods of one colour that block each other"),
        String(localized: "chapter.prism.9", defaultValue: "Trapping", comment: "Prism tray: a printing word, inks that block their primaries"),
        String(localized: "chapter.prism.10", defaultValue: "Registration", comment: "Prism tray: a printing word, the colours brought back into line"),
        String(localized: "chapter.prism.11", defaultValue: "Misregister", comment: "Prism tray: a printing word, colours out of line"),
        String(localized: "chapter.prism.12", defaultValue: "Chromatic", comment: "Prism tray: colours stirred under one another"),
        String(localized: "chapter.prism.13", defaultValue: "Separations", comment: "Prism tray: a printing word, each ink split into its primaries"),
        String(localized: "chapter.prism.14", defaultValue: "Interference", comment: "Prism tray: stirs that cancel"),
        String(localized: "chapter.prism.15", defaultValue: "Full Spectrum", comment: "Prism tray: the last, every colour deepest"),
    ]
    static let prismPlates: [Picture] = [.fern, .seeds, .medusae, .radiolaria, .nautilus, .leaves, .moths, .reef, .diatoms,
                                         .fungi, .feathers, .starfish, .beetles, .seahorses, .octopus]
    /// Each tray's opener says the rule it adds, as the first tray's says the pack's.
    static let prismNotes = [
        String(localized: "rule.prism.1", defaultValue: "Each rod stirs only its knob's colours.",
               comment: "Prism's first tray's rule, under the tank"),
        String(localized: "rule.prism.2", defaultValue: "Red, green and blue pass through each other.",
               comment: "Prism's second tray's rule, under the tank"),
        String(localized: "rule.prism.3", defaultValue: "Inks that share a colour block each other.",
               comment: "Prism's third tray's rule, under the tank"),
        String(localized: "rule.prism.4", defaultValue: "Red passes cyan, and blocks yellow and magenta.",
               comment: "Prism's fourth tray's rule, under the tank"),
        String(localized: "rule.prism.5", defaultValue: "White stirs every colour.",
               comment: "Prism's fifth tray's rule, under the tank"),
        String(localized: "rule.prism.6", defaultValue: "Green passes magenta, and blue passes yellow.",
               comment: "Prism's sixth tray's rule, under the tank"),
        String(localized: "rule.prism.7", defaultValue: "A rod stirred twice shows the sum of its stirs.",
               comment: "Prism's seventh tray's rule, under the tank"),
        String(localized: "rule.prism.8", defaultValue: "Rods of one colour block each other where they meet.",
               comment: "Prism's eighth tray's rule, under the tank"),
        String(localized: "rule.prism.9", defaultValue: "An ink blocks both of its primaries.",
               comment: "Prism's ninth tray's rule, under the tank"),
        String(localized: "rule.prism.10", defaultValue: "Hold a rod to see its colours alone.",
               comment: "Prism's tenth tray's rule, under the tank"),
        String(localized: "rule.prism.11", defaultValue: "Where discs miss, every colour passes.",
               comment: "Prism's eleventh tray's rule, under the tank"),
        String(localized: "rule.prism.12", defaultValue: "A stir is not buried under its opposite colour.",
               comment: "Prism's twelfth tray's rule, under the tank"),
        String(localized: "rule.prism.13", defaultValue: "An ink is two primaries: cyan is green and blue.",
               comment: "Prism's thirteenth tray's rule, under the tank"),
        String(localized: "rule.prism.14", defaultValue: "Two stirs of one rod can cancel out.",
               comment: "Prism's fourteenth tray's rule, under the tank"),
        String(localized: "rule.prism.15", defaultValue: "Where every colour agrees, the line is white.",
               comment: "Prism's fifteenth tray's rule, under the tank"),
    ]

    /// Specimen 76's note, the first whose white rod holds a second stir, buried mid-stack (Jack, 2026-11-28).
    static let prismBuriedNote = String(localized: "rule.prism.buried", defaultValue: "White blocks every colour stirred over it.",
                                        comment: "Prism's note on the first specimen with a white stir buried mid-stack, under the tank")

    /// A pack's level keeps a best and its started flag only once it is one of the pack's own, so a harness placeholder
    /// never leaves progress under an id a real level will take.
    var keepsProgress: Bool { pack.map { p in p.levels.contains { $0.id == id } } ?? true }
}

enum Build {
    static let release: Bool = {
        #if DEBUG
        false
        #else
        true
        #endif
    }()
    /// A build `scripts/run-ios.sh` installs on the reference phone (Info.plist's `AnalyticsPlaytest`), never an archive.
    static let playtest = Bundle.main.infoDictionary?["AnalyticsPlaytest"] as? String == "YES"
    /// The editors' build (`EDITORS = YES`, Config/Unstir.xcconfig), for App Store editors on its own TestFlight group:
    /// settings shows a switch that opens every tier. Any other Release build compiles the switch out (guideline 2.5.19
    /// bars a hidden one, so it is in no build but this).
    static let editors: Bool = {
        #if EDITORS
        true
        #else
        false
        #endif
    }()
    #if EDITORS || DEBUG
    /// Whether settings shows the editors' switch: the editors' build, or a Debug launch with UNSTIR_EDITORS=1.
    @MainActor static var editorsSwitch = editors
    #endif
}
