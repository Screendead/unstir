// Copyright © 2026 Jack Lusher. All rights reserved.

import Foundation

struct Run: Hashable, Sendable, Codable {
    var seed: UInt64
    var tank = 0
    /// Notches on the brim as this tank opens, as the tank before left them.
    var brim = 0
    /// The most tanks a run had cleared as this one began, carried from tank to tank, so a spill can say it beat them.
    var best = Best.tanks

    /// Notches the brim holds: the one that fills it spills the run.
    static let room = 8
    /// The deepest tank a run deals, frozen as every run's deals are.
    static let deepest = 28
}

/// The difficulty ladder, easiest first: declaration order is the ladder, so a new tier goes in where it belongs. The
/// raw value is stored as the menu's choice, so it never changes.
enum Tier: String, CaseIterable {
    case plughole, whirlpool, vortex, maelstrom, charybdis

    /// The tier's name, translated (Jack's call CAT2 = A); `rawValue` is its stored key.
    var name: String {
        switch self {
        case .plughole: String(localized: "Plughole", comment: "Tier name: the easiest, water draining")
        case .whirlpool: String(localized: "Whirlpool", comment: "Tier name: the second")
        case .vortex: String(localized: "Vortex", comment: "Tier name: the third, the wind's swirl")
        case .maelstrom: String(localized: "Maelstrom", comment: "Tier name: the fourth, a sea whirlpool")
        case .charybdis: String(localized: "Charybdis", comment: "Tier name: the hardest, the whirlpool of Greek myth")
        }
    }

    /// The tier's name in lower case, as the menu's chips and lines show it.
    var word: String {
        switch self {
        case .plughole: String(localized: "plughole", comment: "Tier name in lower case, on the menu: the easiest")
        case .whirlpool: String(localized: "whirlpool", comment: "Tier name in lower case, on the menu: the second")
        case .vortex: String(localized: "vortex", comment: "Tier name in lower case, on the menu: the third")
        case .maelstrom: String(localized: "maelstrom", comment: "Tier name in lower case, on the menu: the fourth")
        case .charybdis: String(localized: "charybdis", comment: "Tier name in lower case, on the menu: the hardest, the whirlpool of Greek myth")
        }
    }

    /// Starts each of the tier's level ids. Progress is stored by id, so a prefix never changes.
    var prefix: String {
        switch self {
        case .plughole: "L"
        case .whirlpool: "N"
        case .vortex: "V"
        case .maelstrom: "M"
        case .charybdis: "C"
        }
    }

    /// Nil for plughole.
    var below: Tier? {
        let i = Self.allCases.firstIndex(of: self)!
        return i == 0 ? nil : Self.allCases[i - 1]
    }

    var levels: [Level] {
        switch self {
        case .plughole: Level.plughole
        case .whirlpool: Level.whirlpool
        case .vortex: Level.vortex
        case .maelstrom: Level.maelstrom
        case .charybdis: Level.charybdis
        }
    }

    /// Per level, whether its best is at or under par.
    func atPar(_ best: (String) -> Best? = Best.load) -> [Bool] {
        levels.map { best($0.id).map { $0.over == 0 } ?? false }
    }

    /// Per level, whether it has a best, at any score.
    func solved(_ best: (String) -> Best? = Best.load) -> [Bool] {
        levels.map { best($0.id) != nil }
    }

    /// Plughole always; any other tier once every level of the tier below is solved (Jack, 2026-11-13).
    func isOpen(unlocked: Bool = Best.unlocked, _ best: (String) -> Best? = Best.load) -> Bool {
        unlocked || below.map { $0.solved(best).allSatisfy { $0 } } ?? true
    }

    /// The tier the menu opens on: the last one stored, or the highest open one below it if that has closed since.
    static func stored(open: (Tier) -> Bool = { $0.isOpen() }) -> Tier {
        let tier = UserDefaults.standard.string(forKey: "tier").flatMap(Tier.init(rawValue:)) ?? .plughole
        return allCases.prefix(through: allCases.firstIndex(of: tier)!).last(where: open) ?? .plughole
    }

    /// A locked tier can be opened to look at, but only an open one is stored, so a look never comes back on launch.
    static func store(_ tier: Tier, open: (Tier) -> Bool = { $0.isOpen() }) {
        if open(tier) { UserDefaults.standard.set(tier.rawValue, forKey: "tier") }
    }
}

struct Level: Hashable, Sendable {
    var id: String
    /// Daily, endless and the sandbox are plughole's.
    var tier = Tier.plughole
    /// A pack's level belongs to no tier: its `tier` is plughole's default and never gates it.
    var pack: Pack?
    var label: String
    var title: String
    /// One line under the tank, for levels that teach something the title cannot.
    var note = ""
    var picture = Picture.grid
    var layout: Layout
    /// Plays the scramble forward on open and on reset. Past the first three levels nothing shows the order.
    var replay = false
    /// Applied bottom first; the player unwinds from the top.
    var scramble: [Twist]
    var run: Run?
    /// Knobs that refuse touch, with a thud.
    var seized: Set<Int> = []
    /// Slots with no knob over them, which refuse touch as a seized knob does.
    var sockets: Set<Int> = []
    /// Escapement's clocks: a knob that can't be turned, and waits on a tap.
    var ratchets: Set<Int> = []
    /// Escapement's clocks wound back: stirred clockwise, each ticks -1. The rest of `ratchets` tick +1.
    var woundBack: Set<Int> = []
    /// A pack's chapter, which the card's list heads where it changes.
    var chapter: String?
    /// Escapement: a stack of the demonstration's own, played on the clock before the first stir.
    var demo: [Twist] = []
    /// Lens's slots whose steps magnify (`Tank.lens`) rather than turn. Their knobs work as any other: only the map
    /// differs, so every merge, commutation and solve on the level takes this set.
    var lenses: Set<Int> = []
    /// Prism's channels by slot, white where a slot has none (`Channels`): every merge, commutation and solve on the
    /// level takes them, as it takes `lenses`.
    var masks: [Int: Channels] = [:]
    /// What carries the knobs round without a stir, held by the rim. Maelstrom's turns the tank, to bring a seized
    /// knob's fluid to a working one.
    var motion = Motion.none
    /// Nil is one move per entry. A level whose tank turns also counts its turns.
    var fixedPar: Int?
    /// Charybdis's keys by slot (`Ward`): a warded knob turns only while its key's pointer stands on the mark.
    var wards: [Int: Ward] = [:]
    #if FIRST_STIR
    /// First Stir's scene, drawn in place of `picture`; each of its vignettes plays once no entry holds it back.
    var story: Story?
    var isStory: Bool { story != nil }
    #else
    var isStory: Bool { false }
    var endsFirstStir: Bool { false }
    #endif
    /// A past daily, opened from the archive: its best is its own, and never counts toward `Daily.run`.
    var archived = false
    var par: Int { fixedPar ?? scramble.count }

    var sandbox: Bool { id == "sandbox" }

    enum Motion: Hashable, Sendable {
        case none, tank
        /// Orrery's planets, reserved for a later chapter, not built.
        case crank
    }

    enum Knob: Hashable, Sendable { case working, seized, socket, ratchet }

    /// Escapement's clocks in the order they tick after every move, clockwise from twelve (Jack's call D1, round 9), each
    /// with the step it ticks while it holds an entry. None is ever hex's hub, which has no angle.
    var clocks: [(rod: Int, dir: Int)] {
        ratchets.map { (rod: $0, dir: woundBack.contains($0) ? -1 : 1) }
            .sorted { layout.clockwise($0.rod) < layout.clockwise($1.rod) }
    }

    /// Escapement: the ticks clock `clock` owes on `stack` before it stops, its own steps the way it ticks back to none.
    func owed(_ clock: Int, on stack: [Twist]) -> Int {
        let dir = woundBack.contains(clock) ? -1 : 1
        return max(0, -dir * stack.filter { $0.rod == clock }.reduce(0) { $0 + $1.steps })
    }

    /// Escapement's tick budget on `stack`: every clock's owed ticks together. Every tick of every clock spends one.
    func budget(on stack: [Twist]) -> Int { ratchets.reduce(0) { $0 + owed($1, on: stack) } }
    /// The budget as dealt, which the stipulation states.
    var budget: Int { budget(on: scramble) }

    func kind(of knob: Int) -> Knob {
        seized.contains(knob) ? .seized : sockets.contains(knob) ? .socket : ratchets.contains(knob) ? .ratchet : .working
    }

    /// Dealt by the frozen generator as layout-depth-inversions #seed: pent-5-0 #1,
    /// pent-6-0 #3, pent-6-1 #36, pent-7-1 #8, hex-6-0 #249, hex-7-0 #374, hex-8-1 #4, hex-9-1 #12, hex-9-2 #46, and the
    /// finales hex-10-2 #26, hex-10-3 #33, hex-11-3 #178, picked by scripts/plughole-levels/pick.py so each layout's curve
    /// rises.
    static let plughole: [Level] = ([
        (.tri, "0:+4",
         String(localized: "level.L1.title", defaultValue: "Drop",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L1.note", defaultValue: "Turn a rod to look. Let go where you started and nothing happens.",
                           comment: "A level's lesson, one line under the tank")),
        (.tri, "1:-7",
         String(localized: "level.L2.title", defaultValue: "Drip",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.tri, "2:+3,0:-5",
         String(localized: "level.L3.title", defaultValue: "Trickle",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L3.note", defaultValue: "The last rod you saw turn is on top.",
                           comment: "A level's lesson, one line under the tank")),
        (.tri, "0:+3,1:+5",
         String(localized: "level.L4.title", defaultValue: "Ripple",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L4.note", defaultValue: "Where two rings cross, the later one runs unbroken.",
                           comment: "A level's lesson, one line under the tank")),
        (.tri, "1:-2,2:+4,0:-6",
         String(localized: "level.L5.title", defaultValue: "Bubble",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L5.note", defaultValue: "Where two discs overlap, the order they come off matters.",
                           comment: "A level's lesson, one line under the tank")),
        (.tri, "0:+2,1:-4,0:+5",
         String(localized: "level.L6.title", defaultValue: "Fizz",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L6.note", defaultValue: "One rod was stirred twice. Its newer stir comes off first.",
                           comment: "A level's lesson, one line under the tank")),
        (.tri, "2:+2,0:-3,1:+5,2:-6",
         String(localized: "level.L7.title", defaultValue: "Sprinkle",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.tri, "1:-6,2:+4,0:+2",
         String(localized: "level.L8.title", defaultValue: "Mist",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L8.note", defaultValue: "A new hard ring means that rod isn't next.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "0:+3,2:-4",
         String(localized: "level.L9.title", defaultValue: "Spray",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L9.note", defaultValue: "Rings that never meet come off in any order.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "2:-4,0:-3,3:-5,1:-4",
         String(localized: "level.L10.title", defaultValue: "Splash",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.quad, "0:+4,2:-4,3:-5,1:-4,2:+6",
         String(localized: "level.L11.title", defaultValue: "Puddle",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L11.note", defaultValue: "Any whole ring can come off.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "2:-3,0:+4,3:+7,0:-2,1:-3,2:-5",
         String(localized: "level.L12.title", defaultValue: "Froth",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L12.note", defaultValue: "A small stir is not an old one.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "1:+2,2:-2,3:+4,0:+6,1:-7,3:+3,2:+4",
         String(localized: "level.L13.title", defaultValue: "Suds",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.eye, "0:-3,2:+5,1:-6,3:-7",
         String(localized: "level.L14.title", defaultValue: "Lather",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L14.note", defaultValue: "The small rods count as much as the big ones.",
                           comment: "A level's lesson, one line under the tank")),
        (.eye, "1:-2,0:-5,3:+6,2:+3,0:-4",
         String(localized: "level.L15.title", defaultValue: "Steam",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L15.note", defaultValue: "The small stir is on top.",
                           comment: "A level's lesson, one line under the tank")),
        (.eye, "0:+4,2:+5,0:-4",
         String(localized: "level.L16.title", defaultValue: "Gurgle",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L16.note", defaultValue: "Turned, stirred past, turned back: all it leaves is a tail.",
                           comment: "A level's lesson, one line under the tank")),
        (.eye, "3:+3,2:-3,0:-6,2:-3,0:-6,1:-3,3:+4",
         String(localized: "level.L17.title", defaultValue: "Rinse",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.eye, "3:+4,2:-2,1:+6,0:-5,3:+6,1:-2,2:+5,3:-4",
         String(localized: "level.L18.title", defaultValue: "Drizzle",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.pent, "2:+4,3:-5,0:-4,1:-7,4:+7",
         String(localized: "level.L19.title", defaultValue: "Shower",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.pent, "0:-2,2:+3,1:+6,4:-4,3:-5,4:+7",
         String(localized: "level.L20.title", defaultValue: "Downpour",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L20.note", defaultValue: "Read where the rings cross, not their colours.",
                           comment: "A level's lesson, one line under the tank")),
        (.pent, "4:+3,2:-3,0:-3,1:+4,4:-2,0:-6",
         String(localized: "level.L21.title", defaultValue: "Overflow",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L21.note", defaultValue: "One ring is whole. Find it.",
                           comment: "A level's lesson, one line under the tank")),
        (.pent, "0:-2,2:+2,4:-4,0:+6,4:+2,1:-5,0:+7",
         String(localized: "level.L22.title", defaultValue: "Bathwater",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.hex, "1:-2,4:-4,2:+5,3:-6,5:+4,1:-3",
         String(localized: "level.L23.title", defaultValue: "Spin",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.hex, "0:+3,4:-4,1:-2,3:+6,6:-4,1:+6,5:-3",
         String(localized: "level.L24.title", defaultValue: "Whirl",
                           comment: "Plughole level title, a word for draining water"),
         String(localized: "level.L24.note", defaultValue: "The hub's disc crosses every other.",
                           comment: "A level's lesson, one line under the tank")),
        (.hex, "4:-2,1:+2,2:-4,0:-2,1:+5,2:+6,4:-4,6:-2",
         String(localized: "level.L25.title", defaultValue: "Spiral",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.hex, "1:-3,2:-2,3:-3,4:-4,6:+2,2:-3,0:+5,2:+7,6:+2",
         String(localized: "level.L26.title", defaultValue: "Last drop",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.hex, "2:+2,3:-5,1:+3,0:+6,3:+7,1:-3,4:-7,2:-5,5:+3",
         String(localized: "level.L27.title", defaultValue: "Drain",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.hex, "5:+3,4:+4,0:-2,4:+4,6:+3,2:-4,3:+7,1:-4,0:-3,6:-6",
         String(localized: "level.L28.title", defaultValue: "Glug",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.hex, "6:+3,1:-2,2:+3,0:+5,3:+7,4:+6,2:-4,6:-4,5:-7,0:-7",
         String(localized: "level.L29.title", defaultValue: "Sluice",
                           comment: "Plughole level title, a word for draining water"), ""),
        (.hex, "4:-2,3:+3,0:+6,1:-7,0:+5,4:-4,1:+4,5:+6,6:+2,4:-2,1:-4",
         String(localized: "level.L30.title", defaultValue: "Sinkhole",
                           comment: "Plughole level title, a word for draining water"), ""),
    ] as [(Layout, String, String, String)]).enumerated().map { i, l in
        // The city only where par is 4 or less: deeper, it goes murky.
        Level(id: Tier.plughole.prefix + "\(i + 1)", label: String(format: "%02d", i + 1), title: l.2, note: l.3,
              picture: ([5: .sunset, 11: .sunset, 15: .sunset, 6: .city, 10: .city, 14: .city, 16: .city]
                        as [Int: Picture])[i + 1] ?? .grid,
              layout: l.0, replay: i < 3, scramble: .parse(l.1, in: l.0))
    }

    /// Twice the stirs of the same-numbered plughole level, more of them hidden under louder ones, live pictures,
    /// nothing replayed. The finales go past twice: dealt by the frozen generator as hex-depth-hidden #seed, hex-30-13
    /// #218, hex-31-14 #42, hex-32-15 #299 (`scripts/plughole-levels.sh search`), each with fewer right moves a step.
    static let whirlpool: [Level] = ([
        (.tri, "0:-5,1:+3",
         String(localized: "level.N1.title", defaultValue: "Spring",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"),
         String(localized: "level.N1.note", defaultValue: "Same rules, twice the stirs.",
                           comment: "A level's lesson, one line under the tank")),
        (.tri, "2:+7,0:-7",
         String(localized: "level.N2.title", defaultValue: "Headwaters",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.tri, "1:-6,2:+3,0:-4,1:+4",
         String(localized: "level.N3.title", defaultValue: "Creek",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.tri, "2:-5,1:+4,2:+2,0:-5",
         String(localized: "level.N4.title", defaultValue: "Brook",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"),
         String(localized: "level.N4.note", defaultValue: "The newest ring is never broken.",
                           comment: "A level's lesson, one line under the tank")),
        (.tri, "1:-2,0:+7,2:+3,0:-2,1:+6,2:-3",
         String(localized: "level.N5.title", defaultValue: "Stream",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.tri, "0:+7,2:-7,0:+3,1:+6,2:-7,1:-3",
         String(localized: "level.N6.title", defaultValue: "Shallows",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.tri, "0:-2,1:-2,0:+7,1:+4,0:+2,2:-6,1:+5,2:-7",
         String(localized: "level.N7.title", defaultValue: "Stepping stone",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.tri, "0:+4,2:+4,1:-6,0:-6,2:-6,1:+3",
         String(localized: "level.N8.title", defaultValue: "Riverbend",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.quad, "2:+3,3:+2,0:-5,1:-2",
         String(localized: "level.N9.title", defaultValue: "Millpond",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.quad, "2:-2,3:-3,2:-3,3:-2,0:+3,1:+5,0:+4,1:+7",
         String(localized: "level.N10.title", defaultValue: "Dam",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.quad, "0:+4,1:-4,3:+2,0:-6,3:+7,0:-5,2:+2,1:+4,2:-6,1:-6",
         String(localized: "level.N11.title", defaultValue: "Floodgate",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"),
         String(localized: "level.N11.note", defaultValue: "There is always a whole ring.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "2:+4,1:+2,2:-2,3:-2,0:+3,3:-4,0:+4,1:+5,2:-6,0:-2,1:+5,3:-4",
         String(localized: "level.N12.title", defaultValue: "Water wheel",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.quad, "2:-4,1:+5,2:-5,3:-3,2:-6,1:-2,3:-3,2:+5,1:+7,0:-5,3:+5,1:+4,0:+6,3:+5",
         String(localized: "level.N13.title", defaultValue: "Rapids",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.eye, "1:-2,2:-2,0:+2,3:-4,1:-5,0:+7,2:+2,3:+3",
         String(localized: "level.N14.title", defaultValue: "Cascade",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.eye, "0:-3,2:-2,3:+4,0:-6,3:+7,1:-5,3:+6,1:-6,2:+5,0:+7",
         String(localized: "level.N15.title", defaultValue: "Waterfall",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.eye, "0:-2,3:-2,2:+3,1:+4,0:-4,1:+3",
         String(localized: "level.N16.title", defaultValue: "Plunge pool",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.eye, "3:-2,2:+2,1:-3,2:-6,1:-2,0:-2,1:+4,3:+2,0:+2,2:-2,3:+2,0:+4,2:-7,1:+5",
         String(localized: "level.N17.title", defaultValue: "Ravine",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.eye, "1:+4,0:+2,2:+4,3:-4,0:+5,2:+6,1:-4,3:+2,1:-3,2:+3,3:-4,0:-3,1:-6,3:+6,0:-7,2:+6",
         String(localized: "level.N18.title", defaultValue: "Canyon",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.pent, "2:+2,0:+2,3:+2,1:-4,2:+5,1:-7,0:-7,3:+2,2:-3,3:+6,4:-4,0:-4",
         String(localized: "level.N19.title", defaultValue: "Meander",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.pent, "4:+3,2:-2,3:+5,1:+2,0:-5,2:-7,3:+3,4:-7,3:+4,2:-6,1:-4,0:+3,1:-3,0:+6",
         String(localized: "level.N20.title", defaultValue: "Sandbank",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.pent, "4:-4,3:+7,4:-5,1:-3,2:+3,3:-6,0:-2,4:+7,1:+3,2:-2,0:+5,3:+4,2:+4,1:-4,2:+7,4:-4",
         String(localized: "level.N21.title", defaultValue: "Wetland",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.pent, "0:-2,3:+4,1:+2,2:-2,1:+4,0:-3,4:+3,2:+4,1:+7,0:-4,2:-2,1:+2,4:+3,3:+4,2:-2,3:-2,0:-3,4:-5",
         String(localized: "level.N22.title", defaultValue: "Eddy",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "5:-4,0:+3,1:-4,0:+4,4:-3,2:-3,3:+4,6:+2,0:+4,1:+5,3:+4,4:-3,5:-5,4:-6",
         String(localized: "level.N23.title", defaultValue: "Tributary",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "3:+3,0:+5,4:+2,2:-2,1:-2,5:-3,0:+3,6:-3,5:+4,4:+4,3:+5,1:+4,0:-4,5:-5,1:-2,4:-7",
         String(localized: "level.N24.title", defaultValue: "Watershed",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "1:+2,3:-4,4:+4,2:+2,5:-2,3:-3,1:+3,0:-5,6:-4,4:+3,5:+5,2:-3,3:+4,2:-5,0:-5,6:+5,1:+4,5:-2,6:-6,0:-6",
         String(localized: "level.N25.title", defaultValue: "Floodplain",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "1:+2,6:-2,3:+2,2:-4,1:+4,0:+5,6:+5,0:+6,4:-7,6:-2,2:-3,1:-3,6:+6,0:+3,5:-2,4:-2,3:+2,5:-4,0:+2,5:-5,4:-7,5:+3,4:-6,1:-2",
         String(localized: "level.N26.title", defaultValue: "Salt marsh",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "3:+3,4:-2,5:-2,6:-2,2:-2,4:-2,1:-4,3:+4,6:-4,1:-5,0:-7,2:+3,5:-4,1:+3,0:+5,1:+6,6:-3,5:+4,0:-6,6:+5,0:+4,2:-6,3:+7,1:+4,4:-4,2:+6,3:-5,2:+2",
         String(localized: "level.N27.title", defaultValue: "Estuary",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "6:+2,2:+4,0:-5,6:-7,4:-4,5:+2,3:-3,0:-6,6:-3,0:+3,4:+2,3:-2,2:-2,0:+2,5:-3,3:+3,4:+5,5:+6,4:+6,5:+5,4:+3,5:+6,6:+7,1:+4,6:-5,1:+5,5:+2,3:+3,2:-3,1:+5",
         String(localized: "level.N28.title", defaultValue: "Mudflats",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "3:-2,2:+2,0:+5,2:+3,1:+5,3:-3,2:+3,3:+6,2:+4,0:-4,6:-2,0:-3,4:+5,6:+2,1:-2,5:-2,0:+4,4:+5,6:-4,2:+2,5:-6,4:+4,3:-5,0:+4,1:-7,6:+6,5:+3,4:-2,5:+3,4:-2,0:-4",
         String(localized: "level.N29.title", defaultValue: "Delta",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
        (.hex, "0:+4,1:-5,6:-4,5:+4,0:+6,4:-7,5:-4,0:+3,2:+5,6:-2,1:-4,0:+7,2:-3,4:+3,5:-3,4:+4,5:-4,3:+2,4:+5,6:-4,0:-6,5:-2,0:-3,3:+4,4:+3,3:+4,4:+3,5:+5,0:+5,3:-7,2:+4,3:+4",
         String(localized: "level.N30.title", defaultValue: "River mouth",
                           comment: "Whirlpool level title, a word for a river from its source to the sea"), ""),
    ] as [(Layout, String, String, String)]).enumerated().map { i, l in
        // The glass opens each layout and takes the deepest levels, chainmail and marbling the finales before the last.
        // Coral reads only to 6 stirs, and neurons, the dearest to draw, to 14.
        Level(id: Tier.whirlpool.prefix + "\(i + 1)", tier: .whirlpool, label: String(format: "%02d", i + 1),
              title: l.2, note: l.3,
              picture: ([3: .chainmail, 10: .chainmail, 13: .chainmail, 18: .chainmail, 21: .chainmail, 24: .chainmail,
                        2: .coral, 5: .coral, 8: .coral, 16: .coral, 4: .neurons, 7: .neurons, 11: .neurons, 17: .neurons,
                        20: .neurons, 6: .marbling, 12: .marbling, 15: .marbling, 22: .marbling, 25: .marbling,
                        28: .chainmail, 29: .marbling] as [Int: Picture])[i + 1] ?? .glass,
              layout: l.0, scramble: .parse(l.1, in: l.0))
    }

    /// The swirl: a rod the size of the tank, held from the rim. Quad teaches it, then tri, eye, pent and hex, each
    /// opening easier than the last one's showpiece. No knob seizes, so
    /// par is the entry count, the solver's optimum (SolverTests). Picked by scripts/vortex-levels/pick.py; the finales,
    /// 28 to 30, never leave more than two rods free to come off at once and hide three to five swirls under louder
    /// stirs, the ephemeris's short as it reads only to 14.
    static let vortex: [Level] = ([
        (.quadSwirl, "0:+3,4:+4", Picture.isobars,
         String(localized: "level.V1.title", defaultValue: "Calm",
                           comment: "Vortex level title, a word for wind, gentle to wild"),
         String(localized: "level.V1.note", defaultValue: "Turn the glass's edge. Everything inside it stirs.",
                           comment: "A level's lesson, one line under the tank")),
        (.quadSwirl, "0:+4,4:-7,3:-8", .ephemeris,
         String(localized: "level.V2.title", defaultValue: "Light air",
                           comment: "Vortex level title, a word for wind, gentle to wild"),
         String(localized: "level.V2.note", defaultValue: "A rod was stirred after the rim.",
                           comment: "A level's lesson, one line under the tank")),
        (.quadSwirl, "4:+4,3:-5,2:-8,0:+2", .cords,
         String(localized: "level.V3.title", defaultValue: "Breeze",
                           comment: "Vortex level title, a word for wind, gentle to wild"),
         String(localized: "level.V3.note", defaultValue: "The rim was stirred first.",
                           comment: "A level's lesson, one line under the tank")),
        (.quadSwirl, "3:-2,4:+3,1:-5,0:+6,4:+7", .ephemeris,
         String(localized: "level.V4.title", defaultValue: "Gust",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.quadSwirl, "0:-4,4:-7,1:+8,3:+3,4:-4,0:+5", .cords,
         String(localized: "level.V5.title", defaultValue: "Flurry",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.quadSwirl, "4:-4,3:+6,4:-7,3:+8,1:+4,2:-8,0:-3,4:-2", .ephemeris,
         String(localized: "level.V6.title", defaultValue: "Trade wind",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.triSwirl, "1:+4,3:-5,0:-8,1:-4,3:+6", .isobars,
         String(localized: "level.V7.title", defaultValue: "Headwind",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.triSwirl, "2:-4,3:-5,2:-6,0:+8,2:+8,3:-5", .ephemeris,
         String(localized: "level.V8.title", defaultValue: "Tailwind",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.triSwirl, "3:+2,2:+3,1:-6,0:+7,2:-8,3:-6,1:-8,3:-6", .cords,
         String(localized: "level.V9.title", defaultValue: "Crosswind",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.eyeSwirl, "0:-2,4:+4,2:+6,0:-4,4:+7,0:-8,2:-6", .isobars,
         String(localized: "level.V10.title", defaultValue: "Slipstream",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.eyeSwirl, "0:-2,4:+4,2:+7,4:+6,0:+7,3:-8,2:-2,4:-3", .ephemeris,
         String(localized: "level.V11.title", defaultValue: "Fresh breeze",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.eyeSwirl, "3:-4,4:-4,1:+7,3:-8,2:-3,4:+7,0:+8,3:+4,4:+5,0:+6", .cords,
         String(localized: "level.V12.title", defaultValue: "Westerly",
                           comment: "Vortex level title, a word for wind, gentle to wild"),
         String(localized: "level.V12.note", defaultValue: "Read the edge before the middle.",
                           comment: "A level's lesson, one line under the tank")),
        (.eyeSwirl, "4:+4,1:+6,3:-7,4:+8,0:+5,2:-8,3:-2,1:-8,4:-6,1:-8,4:-5,2:+6", .ephemeris,
         String(localized: "level.V13.title", defaultValue: "High wind",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.pentSwirl, "2:-3,5:+4,4:-5,3:-7,5:+4,4:-5,3:+4,4:-6", .isobars,
         String(localized: "level.V14.title", defaultValue: "Monsoon",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.pentSwirl, "3:+4,2:-7,1:+2,5:-3,4:+5,5:-5,4:+7,5:+8,3:-8,1:-2", .ephemeris,
         String(localized: "level.V15.title", defaultValue: "Jet stream",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.pentSwirl, "4:+2,0:-2,5:-2,4:+3,3:+5,0:-3,5:-6,0:+7,5:-8,4:-2,1:-2,3:+5", .cords,
         String(localized: "level.V16.title", defaultValue: "Near gale",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.pentSwirl, "2:+3,5:-3,3:-2,0:-2,5:+4,1:-7,0:+3,5:-4,3:+6,2:-7,5:+8,3:-5,2:+7", .ephemeris,
         String(localized: "level.V17.title", defaultValue: "Squall",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.pentSwirl, "2:+4,5:-6,3:+8,2:-8,0:-4,4:-5,5:+8,4:-4,5:-5,4:+8,2:-4,1:+7,2:-8,5:-4", .cords,
         String(localized: "level.V18.title", defaultValue: "Gale",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.pentSwirl, "5:-4,3:-3,4:-3,2:+2,1:-2,5:-4,1:+6,2:-7,5:+6,4:+7,1:-2,5:-8,4:+8,2:+3,1:+4,2:+6", .isobars,
         String(localized: "level.V19.title", defaultValue: "Whirlwind",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.pentSwirl, "4:+2,0:-2,2:+2,4:+4,5:+2,2:-5,0:+2,5:-3,1:-6,5:+7,3:-8,1:-2,5:-8,4:-8,2:+4,1:-6,2:+8,5:+7", .cords,
         String(localized: "level.V20.title", defaultValue: "Dust devil",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "7:+4,1:-7,7:+4,3:+5,5:+2,0:+2,6:+4,4:-2,7:-4,0:-6,3:-8,6:-3", .isobars,
         String(localized: "level.V21.title", defaultValue: "Storm's eye",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "3:-3,2:+6,4:+2,7:-5,1:-8,7:-2,3:-5,1:-4,4:+7,0:+8,6:+7,7:-8,3:-2,1:-3", .ephemeris,
         String(localized: "level.V22.title", defaultValue: "Waterspout",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "1:+4,0:-5,7:-7,5:-8,2:-4,4:+3,3:+3,0:+6,7:-7,5:+8,4:-5,7:-6,3:+8,5:+2,7:+4,6:-5", .isobars,
         String(localized: "level.V23.title", defaultValue: "Cyclone",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "2:-4,6:+2,7:-6,5:+2,7:+2,2:+5,7:+3,6:-6,3:-3,4:+5,1:+7,3:-8,5:+2,6:-8,2:+8,4:-2,7:-4,2:+6", .cords,
         String(localized: "level.V24.title", defaultValue: "Typhoon",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "1:+4,6:-2,7:-4,3:-7,7:-8,5:+3,6:+5,0:+8,7:-6,5:+3,3:+3,7:-5,5:-8,2:+3,1:+5,2:+8,3:-7,1:+4,2:-8,7:+6", .isobars,
         String(localized: "level.V25.title", defaultValue: "Hurricane",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "6:-4,3:-4,5:+5,0:+6,7:+7,5:+8,3:-2,6:-4,7:-3,1:-3,7:-6,6:+8,3:+2,7:+7,6:-8,4:+4,2:+3,3:+6,7:-8,0:-8,2:-3,5:-3", .cords,
         String(localized: "level.V26.title", defaultValue: "Funnel cloud",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "4:+3,1:-2,7:-6,1:-3,7:-2,0:-4,2:+6,1:+4,6:+5,1:+7,0:-8,6:+4,7:-3,0:+6,5:-7,3:+3,7:-8,0:+6,1:+3,7:-4,1:-7,3:-3,7:+8,5:-8", .isobars,
         String(localized: "level.V27.title", defaultValue: "Tornado",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "4:-2,5:-3,7:-4,2:+6,7:-5,1:+7,7:-5,5:-5,7:-4,1:+6,6:+7,2:-4,7:+6,1:+3", .ephemeris,
         String(localized: "level.V28.title", defaultValue: "Downburst",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "3:-3,4:-4,5:-6,6:+7,0:-8,4:+4,7:-5,0:-6,5:+7,7:+8,4:+2,5:+4,3:+3,7:+2,6:+4,7:+2,2:-5,0:-4,2:+7,3:+7,2:+8,7:-3,2:-3,3:-5,2:-5,7:-6", .cords,
         String(localized: "level.V29.title", defaultValue: "Supercell",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
        (.hexSwirl, "1:+4,7:+2,4:-4,7:+3,0:-2,1:-5,6:+8,7:-3,2:+6,1:+8,4:-3,7:-3,6:-2,7:-3,0:-6,2:-8,3:+5,6:+2,2:+6,5:-5,7:-7,3:+8,6:+2,1:-4,7:+6,1:-8,0:-8,3:+4", .isobars,
         String(localized: "level.V30.title", defaultValue: "Polar vortex",
                           comment: "Vortex level title, a word for wind, gentle to wild"), ""),
    ] as [(Layout, String, Picture, String, String)]).enumerated().map { i, l in
        // Vortex's own family. Isobars open each layout and take the deepest; the ephemeris dims with depth, so it
        // reads only to 14 stirs.
        Level(id: Tier.vortex.prefix + "\(i + 1)", tier: .vortex, label: String(format: "%02d", i + 1), title: l.3,
              note: l.4, picture: l.2, layout: l.0, scramble: .parse(l.1, in: l.0))
    }

    /// Seized knobs and a turning tank. Par counts the tank's turns: it is the solver's optimum (UnstirTests). From M6
    /// on, the last of each layout's teaching, several levels need a plan: every rule of thumb misses par however its ties
    /// go (Jack, 2026-11-12). Each shows the twin of the picture its row names. The finales, 28 to 30, each need a plan
    /// and leave more decoys on the way than 27: seeds 2698 and 1171 of the hex 27-28 neighbours and two-apart bands
    /// and 983 of the 31-32 neighbours band (`scripts/maelstrom-levels.sh search`).
    static let maelstrom: [Level] = ([
        (.quad, "3:-4,2:+7,1:-8", [1], 4, .coral,
         String(localized: "level.M1.title", defaultValue: "Swell",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"),
         String(localized: "level.M1.note", defaultValue: "One knob has seized. Turn the tank. Turns count as moves.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "0:-3,2:+4,1:+5,2:+8", [2], 5, .neurons,
         String(localized: "level.M2.title", defaultValue: "Crest",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"),
         String(localized: "level.M2.note", defaultValue: "The tank turns the other way too.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "1:+2,2:-5,1:-5,0:-6,1:+8", [1], 6, .coral,
         String(localized: "level.M3.title", defaultValue: "Whitecap",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"),
         String(localized: "level.M3.note", defaultValue: "Turn the tank so the seized knob is out of the way.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "3:+2,0:+4,3:-5,0:+6,1:-8", [0,3], 6, .chainmail,
         String(localized: "level.M4.title", defaultValue: "Surf",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.quad, "1:+3,2:+3,1:-5,2:-7,3:-8,0:+2", [0,1], 8, .coral,
         String(localized: "level.M5.title", defaultValue: "Breaker",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.quad, "0:-2,1:-5,2:-7,0:+4,1:-8,3:+3,0:-5,1:+7,2:-8,0:-2,3:-8", [2,3], 15, .glass,
         String(localized: "level.M6.title", defaultValue: "Sandbar",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.pent, "0:+4,2:-2,4:+2,3:+4,2:-7,3:-8,1:+4,0:-6", [0,4], 11, .chainmail,
         String(localized: "level.M7.title", defaultValue: "Undertow",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.pent, "0:+4,2:-3,3:-3,1:-5,2:-7,3:-8,0:-4,4:+4", [0,4], 10, .neurons,
         String(localized: "level.M8.title", defaultValue: "Riptide",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"),
         String(localized: "level.M8.note", defaultValue: "Plan two turns of the tank ahead.",
                           comment: "A level's lesson, one line under the tank")),
        (.pent, "4:-2,0:-2,1:-4,0:-3,4:+4,2:+2,3:-6,2:+7,1:+8,3:-2", [0,1], 12, .marbling,
         String(localized: "level.M9.title", defaultValue: "Low tide",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.pent, "0:-4,4:-7,0:+8,4:-4,3:+7,2:+8,1:+7,0:-8,4:+3", [3,4], 12, .glass,
         String(localized: "level.M10.title", defaultValue: "High tide",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"),
         String(localized: "level.M10.note", defaultValue: "The nearer turn is not the shorter way.",
                           comment: "A level's lesson, one line under the tank")),
        (.pent, "0:+2,2:-2,1:+4,4:-3,3:-4,0:-2,4:-3,3:+3,4:-6,3:+7,0:-3,4:+8", [1,4], 16, .chainmail,
         String(localized: "level.M11.title", defaultValue: "Turning tide",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.pent, "1:+4,0:+6,3:-4,4:-8,2:+3,1:-6,2:+7,1:-8,0:+4,1:-5,3:+2,2:-7,0:+4,1:+8", [1,3], 18, .glass,
         String(localized: "level.M12.title", defaultValue: "Spring tide",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.pent, "4:-2,2:-2,0:-5,3:-2,4:-6,1:-2,0:-5,3:-2,2:+4,3:-6,1:-8,2:+2,3:+2,4:+2,3:-5,1:+2", [0,3], 21, .marbling,
         String(localized: "level.M13.title", defaultValue: "Crosscurrent",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.pent, "0:-4,4:-5,2:-2,3:-7,2:-8,4:+2,1:+2,2:-3,3:+4,4:+3,3:+3,1:-2,4:-5,2:-3,1:-5,0:-4,4:-7,2:+3", [2,4], 23, .glass,
         String(localized: "level.M14.title", defaultValue: "Open sea",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "2:-2,3:+3,4:+5,1:+3,6:+2,3:-8,1:+2,5:-2,0:-7", [4,5], 11, .chainmail,
         String(localized: "level.M15.title", defaultValue: "Tidal race",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "1:-4,0:-6,4:+8,3:+4,2:+7,4:+2,1:-8,3:-3,2:-6,6:+3,0:-4", [1,6], 13, .neurons,
         String(localized: "level.M16.title", defaultValue: "Offshore",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "1:-4,6:-6,5:-7,4:+8,3:+5,2:+8,0:+8,6:+6,5:-8,3:-2", [4,5], 13, .marbling,
         String(localized: "level.M17.title", defaultValue: "Deep water",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "5:+4,0:-2,1:+4,2:+7,0:+8,6:+8,5:+4,3:-4,0:-7,1:-3,0:-6,5:+7", [5,6], 15, .neurons,
         String(localized: "level.M18.title", defaultValue: "Groundswell",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"),
         String(localized: "level.M18.note", defaultValue: "The right stop is past the obvious one.",
                           comment: "A level's lesson, one line under the tank")),
        (.hex, "6:-2,4:-4,5:+7,0:+4,3:+5,2:-8,1:+4,6:+7,4:-4,1:+8,3:+7,4:-8,0:+2,3:+4,1:-2,5:-4", [1,5], 19, .chainmail,
         String(localized: "level.M19.title", defaultValue: "High seas",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "4:+4,3:+5,0:+7,2:-8,5:+2,4:+5,5:-6,6:+7,5:-8,1:+2,3:+3,2:-5,3:+8,1:-2,0:-4,6:+7,3:+3", [4,6], 20, .glass,
         String(localized: "level.M20.title", defaultValue: "Surge",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "1:-3,2:+5,6:-3,1:+5,6:+8,2:-2,3:+4,4:-5,5:-2,6:+2,4:+4,1:+5,2:-7,1:+8,3:+6,5:+2,4:+3", [2,4], 21, .marbling,
         String(localized: "level.M21.title", defaultValue: "Rogue wave",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "6:-4,1:-4,0:-3,3:-4,2:-7,1:-3,0:-2,4:-4,5:+5,2:-4,4:-7,6:+4,1:-3,3:+8,4:-2,2:+6,6:+2,3:-8", [1,3], 22, .chainmail,
         String(localized: "level.M22.title", defaultValue: "Tempest",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "3:-3,4:-3,0:+6,2:+7,3:-8,2:+8,1:+6,0:-7,1:+8,0:-7,3:-8,0:-8,4:+8,0:+4,5:-5,0:+6,2:-7,3:+8,2:+4,1:+6,6:+8,1:+5", [5,6], 25, .glass,
         String(localized: "level.M23.title", defaultValue: "Fathom",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "2:-4,0:+2,5:-4,4:+6,6:+4,0:+6,6:-8,3:-4,0:+4,1:-7,6:+4,5:-2,3:+3,4:-2,1:+4,6:-4,3:+4,5:-7,2:-6,3:-7,0:+8,5:-8,2:-2", [3,4], 26, .marbling,
         String(localized: "level.M24.title", defaultValue: "Seabed",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "0:+2,6:+5,0:+6,6:-7,5:-8,3:-2,0:-2,1:-4,4:-3,3:-6,5:-3,0:-4,4:-5,3:-7,2:-6,0:+8,3:+6,5:-4,1:+2,6:+7,2:-2,0:-8,6:-3,1:+6", [1,6], 27, .chainmail,
         String(localized: "level.M25.title", defaultValue: "Shipwreck",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "2:+4,5:-2,0:-6,5:-8,1:+2,2:-4,1:-7,3:+4,2:-8,6:-2,5:+3,4:+4,5:+5,4:+6,5:+7,4:+8,6:+4,3:+3,1:-6,6:-8,4:+5,3:-7,4:-8,2:-3,5:+7", [4,5], 28, .glass,
         String(localized: "level.M26.title", defaultValue: "Trench",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "1:+4,6:-3,1:+4,2:+4,0:+7,3:+8,1:+4,0:-6,1:-7,6:+8,0:-4,2:-7,3:+8,0:-5,4:+6,5:-8,6:-3,0:-5,5:-7,6:-3,0:-5,2:-7,0:+8,6:+3,0:+4,6:+6", [2,3], 29, .marbling,
         String(localized: "level.M27.title", defaultValue: "Abyss",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "2:+2,1:+5,6:-2,0:+3,5:-6,4:+8,5:-6,0:-2,6:+5,0:-2,5:+5,2:-3,6:-6,1:-7,2:+8,3:+8,0:+5,5:+6,4:-8,0:-2,2:-4,3:-5,1:-2,4:+7,3:-4,0:+5,6:-2", [5,6], 32, .chainmail,
         String(localized: "level.M28.title", defaultValue: "Hadal zone",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "5:+4,6:+7,1:-8,2:+2,0:-2,3:-3,6:+3,0:-5,4:+6,3:-6,4:+6,5:+8,3:-3,1:+4,2:+6,1:+7,0:-5,6:-2,0:-2,1:-3,5:-4,4:-6,6:+2,1:-5,2:+6,0:+8,5:-3,6:-4", [1,5], 33, .glass,
         String(localized: "level.M29.title", defaultValue: "Black smoker",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
        (.hex, "5:-2,4:-2,3:-5,0:-8,5:+6,1:-4,0:-7,4:+8,3:+5,2:-6,3:-7,5:+3,4:+8,0:+5,5:-2,6:-4,5:-7,4:+8,6:-4,2:-3,3:+4,5:-6,0:-7,1:-2,0:-2,3:+4,0:-7,3:+8,0:-4,2:+5,0:-8,4:+6", [2,3], 36, .marbling,
         String(localized: "level.M30.title", defaultValue: "Challenger Deep",
                           comment: "Maelstrom level title, a word for the sea, rising to its depths"), ""),
    ] as [(Layout, String, Set<Int>, Int, Picture, String, String)]).enumerated().map { i, l in
        Level(id: Tier.maelstrom.prefix + "\(i + 1)", tier: .maelstrom, label: String(format: "%02d", i + 1),
              title: l.5, note: l.6, picture: l.4.twin, layout: l.0, scramble: .parse(l.1, in: l.0), seized: l.2,
              motion: .tank, fixedPar: l.3)
    }

    /// Charybdis's keys on Mineral's pictures (Jack, 2026-11-28): a warded knob turns only while its key stands on the
    /// mark, so par counts what the keys cost, the bounded optimum `scripts/solve.sh ... keys=` proves
    /// (`testCharybdisParIsTheOptimum`, slow; `testCharybdisLinesPlayAtPar` replays a line at par). Dealt by scripts/charybdis-levels.py on its own seeds, never the frozen
    /// generator's. Level 1 teaches without words: the only stirred rod is the ward.
    static let charybdis: [Level] = ([
        (.quad, "2:+4", "2:0@3", 3, .strata,
         String(localized: "level.C1.title", defaultValue: "Strait",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.quad, "0:+5,2:+4", "2:0@-2", 3, .agate,
         String(localized: "level.C2.title", defaultValue: "Narrows",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"),
         String(localized: "level.C2.note", defaultValue: "A key can stop on its notch on its way home.",
                           comment: "A level's lesson, one line under the tank")),
        (.quad, "2:+2,3:+4", "2:0@6,3:1@3", 6, .lamellae,
         String(localized: "level.C3.title", defaultValue: "Siren",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "3:+4,2:+3,1:+5", "1:3@2", 5, .columns,
         String(localized: "level.C4.title", defaultValue: "Sea cliff",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "0:+2,2:+3", "0:2@-1,2:4@-4", 7, .agate,
         String(localized: "level.C5.title", defaultValue: "Fig tree",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"),
         String(localized: "level.C5.note", defaultValue: "A key can be a ward too.",
                           comment: "A level's lesson, one line under the tank")),
        (.pent, "0:-7,4:-7,3:-7,0:-3,2:-6,4:+4,1:-2,3:-6", "0:2@3,1:3@2", 11, .strata,
         String(localized: "level.C6.title", defaultValue: "Black water",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "4:-3,2:+4,5:+6,0:+5,4:+5,1:+3,0:+7,2:+3,4:+7,5:-2,4:+5,1:-5,3:-5", "3:1@-5,4:2@-5", 18, .columns,
         String(localized: "level.C7.title", defaultValue: "Swallow",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "4:+3,6:-4,3:-3,5:+2,0:-7,4:+2,5:+4,0:-2,5:+7,1:-7,3:+6,2:+6,0:+3,6:+6,3:-3,1:+7,5:-6,0:-2", "1:5@2,3:1@-5", 25, .lamellae,
         String(localized: "level.C8.title", defaultValue: "Gulp",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "1:-6,4:-2,3:+3,0:-6,4:+7,6:-6,0:-2,1:-3,5:-5,2:+6,1:-7,3:+2,6:-5,5:+5,4:-7,2:+3,5:+2,0:-5,1:+5,0:-7,1:-3,0:+5", "4:6@3,5:3@5", 30, .agate,
         String(localized: "level.C9.title", defaultValue: "Gullet",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "2:+2,0:+3,3:+3,2:+3,3:+7,1:+5,0:-3,2:-5,3:-5,1:+6,2:+6,4:-3,1:-7,2:-3,1:-7,0:+2,1:+5,4:+4,3:+6,0:+4,4:-3,3:+7", "1:4@-4,2:0@-1", 32, .strata,
         String(localized: "level.C10.title", defaultValue: "Throat",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "4:-4,1:+3,6:+2,5:-3,4:-5,2:+2,3:+2,6:+7,1:-2,2:-2,1:-4,2:-6,0:+7,1:+4,5:+4,0:+5,5:+5,4:+2,1:+2,0:+3,2:-7,0:-4,2:+7,3:-5", "3:6@1,4:6@2", 31, .columns,
         String(localized: "level.C11.title", defaultValue: "Maw",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "2:-2,1:+2,0:-6,3:+5,2:+8,4:-5,0:+6,4:+4,3:-7,0:-4,1:+3,2:+5,3:+3,1:-8,2:-6,4:-3,3:+5,4:-6,2:-6", "2:4@4,4:1@3", 34, .agate,
         String(localized: "level.C12.title", defaultValue: "Pothole",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "6:-4,5:-2,3:-7,0:-7,2:+2,6:+5,1:-7,4:-7,3:-2,5:+2,2:-5,6:+3,4:-4,0:+2,1:-6,3:+5,5:-3,4:+5,3:+4", "2:5@6,3:1@1,4:6@5", 25, .lamellae,
         String(localized: "level.C13.title", defaultValue: "Hadal",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "4:-7,1:-5,0:-7,1:+2,4:-6,0:-7,1:+3,4:+5,3:-8,0:-4,2:+6,4:-3,3:+5,2:-4,1:-2,0:+2,2:-2,4:+5,0:-4,4:-2,3:-6", "3:1@-5,4:1@-1", 31, .strata,
         String(localized: "level.C14.title", defaultValue: "Cold seep",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "0:+2,2:+4,3:-3,0:+4,6:+5,4:+5,3:-7,2:-5,1:+2,6:-2,5:+4,1:+3,3:+3,6:-6,5:-4,4:-4,3:+2,2:-7,0:+2,5:+6,2:+2,6:+7,1:-3,6:-6", "2:6@4,6:3@-5", 39, .agate,
         String(localized: "level.C15.title", defaultValue: "Brine pool",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.eye, "1:+5,0:+5,1:-5,0:+5,3:+2,1:+4,2:-7,3:-6,0:+4,1:-5,0:+4,1:-3,2:-7,3:-4,1:-3,0:-3,2:-7,0:-2,2:+6,3:+4", "3:2@-5", 25, .columns,
         String(localized: "level.C16.title", defaultValue: "Vent field",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "3:-5,4:+7,3:+2,0:-6,2:-6,1:+2,3:-3,4:+4,3:-2,2:-6,1:+7,0:-6,2:-2,4:+2,3:-2,4:-7,0:+2,4:-4,0:-2,4:-6,2:-7", "2:0@2,4:1@-2", 34, .lamellae,
         String(localized: "level.C17.title", defaultValue: "Ooze",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "2:+3,4:+3,0:-3,2:-5,5:+5,6:-3,4:-5,5:-6,4:-2,1:-6,0:-5,6:-3,0:-7,2:-3,4:+7,1:+4,0:-7,1:+3,2:-3,4:+5", "4:2@2,5:1@4,6:4@-3", 33, .strata,
         String(localized: "level.C18.title", defaultValue: "Bedrock",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "0:-4,3:+3,2:+6,1:+5,4:+7,2:+2,1:-2,0:+5,3:+7,2:+4,4:-7,0:-7,1:+7,3:-4,2:-7,3:-3,1:+7,0:+5,4:-2,1:+5,3:+4,4:+4", "1:3@-3,3:0@-2", 40, .columns,
         String(localized: "level.C19.title", defaultValue: "Aquifer",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "3:+3,2:+6,1:+8,4:+7,6:+4,5:-6,3:+2,2:+4,4:-7,5:+4,0:-7,6:+4,4:-3,0:-4,1:-6,0:-6,5:-5,2:-3,3:+2,6:-4,4:-2,0:+4,6:+5,4:-4,1:+2", "2:5@-2,4:1@-2", 33, .agate,
         String(localized: "level.C20.title", defaultValue: "Cavern",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "0:-6,3:+5,2:+3,1:-5,4:-7,0:-4,3:-6,4:+2,2:-6,0:+6,1:+2,0:+4,2:-5,4:-4,3:+7,0:+7,2:-4,1:+7,4:+6,3:-2,2:-7,4:+6,0:-6,3:+5,4:-5,2:+5,1:-6", "0:2@4,4:2@-2", 39, .lamellae,
         String(localized: "level.C21.title", defaultValue: "Hidden river",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "3:-3,5:-3,2:-6,1:-4,0:-3,5:-2,3:+7,0:+5,4:+2,0:+5,5:+6,6:-5,3:+3,4:-4,0:-7,3:-4,5:-4,6:+7,0:-2,4:-5,3:+6,6:+2,4:+2,2:+6,1:-2,2:-4", "2:4@5,5:2@1", 41, .columns,
         String(localized: "level.C22.title", defaultValue: "Lethe",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "0:+4,4:-7,1:+5,0:+5,1:+6,2:+5,3:-3,4:-5,2:-2,1:-4,0:-3,2:+3,1:-3,2:+6,4:-4,1:+2,2:-3,1:-3,0:-2,3:+6,2:-7,4:-2", "2:0@-3,4:1@5", 35, .strata,
         String(localized: "level.C23.title", defaultValue: "Cocytus",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "1:+7,3:+7,6:-3,2:-6,1:-5,2:-3,3:+4,0:-7,1:+2,4:+3,5:+3,6:-3,1:-3,4:+4,5:-5,0:+4,1:-7,6:+2,5:-6,0:-4,2:-6,3:-3,2:-3,3:-4,0:-5,4:+2", "1:5@2,3:5@-4", 36, .agate,
         String(localized: "level.C24.title", defaultValue: "Acheron",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.pent, "1:-7,4:-3,2:-5,3:-3,2:-4,0:+6,1:+3,2:-3,0:+5,4:-6,1:-2,0:+7,3:+6,2:+4,1:+5,4:+5,0:+6,4:-6,3:+2,2:+3", "2:4@1,4:1@-3", 35, .lamellae,
         String(localized: "level.C25.title", defaultValue: "Ferryman",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "4:-4,2:-5,0:+5,3:+6,2:-3,3:+2,0:-4,4:+6,1:-3,0:-7,6:+2,4:-7,1:+7,2:+6,5:-7,1:+3,6:-4,5:+7,0:+2,4:+7,3:-7,5:+3,4:-3,6:-5,1:+2", "2:6@6,4:1@-5", 36, .strata,
         String(localized: "level.C26.title", defaultValue: "Phlegethon",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "1:+6,4:-3,6:-6,3:+6,0:+6,5:-3,0:-6,2:+7,1:-4,2:+6,3:+7,2:+4,0:+4,2:+5,1:-3,6:-7,4:+7,2:-2,0:+7,5:-6", "3:1@2,4:2@1,5:3@6", 34, .columns,
         String(localized: "level.C27.title", defaultValue: "Styx",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "5:-5,0:-4,5:+5,2:+5,1:-7,3:+7,2:+5,0:-5,5:+7,6:-2,1:+5,5:-4,0:-3,5:+4,3:-2,0:-2,6:-6,3:+7,1:-2,5:+6,4:+2,2:-2,1:-6,3:-5,6:+7,5:-7,1:-6,0:+4", "2:5@4,3:6@2", 36, .agate,
         String(localized: "level.C28.title", defaultValue: "Upwelling",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "1:+5,2:-6,6:+7,4:+3,5:+2,6:-7,4:-9,1:-3,0:-3,3:+5,5:+5,2:-3,0:+2,2:+7,5:+4,0:+7,1:+6", "1:5@-4,2:6@6,6:4@3", 34, .lamellae,
         String(localized: "level.C29.title", defaultValue: "Driftwood",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
        (.hex, "2:-4,0:+5,6:-7,0:+6,5:+4,4:-4,3:+5,0:-2,5:+2,6:-5,1:+7,2:-6,5:-6,0:+2,5:-7,1:+3,6:-2,5:-2,1:-6,6:-6,4:-3,0:-7,3:+2,0:+5,5:+6,2:-6,4:-2,0:-4,6:+2", "2:6@4,3:1@-3", 39, .strata,
         String(localized: "level.C30.title", defaultValue: "Oceanus",
                           comment: "Charybdis level title: the whirlpool of myth, down under the sea and back up"), ""),
    ] as [(Layout, String, String, Int, Picture, String, String)]).enumerated().map { i, l in
        Level(id: Tier.charybdis.prefix + "\(i + 1)", tier: .charybdis, label: String(format: "%02d", i + 1),
              title: l.5, note: l.6, picture: l.4, layout: l.0, scramble: .parse(l.1, in: l.0), fixedPar: l.3,
              wards: Ward.wards(l.2)!)
    }

    /// The day's yyyymmdd on the Gregorian calendar in the current zone: the daily's seed and, in its id, its best's key.
    static func dailyDay(_ date: Date) -> Int {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return c.year! * 10000 + c.month! * 100 + c.day!
    }

    static func dailyID(_ date: Date) -> String { "daily-\(dailyDay(date))" }

    /// Everyone gets the same tank that day: seeded from yyyymmdd, then frosted on a frost day (`Frost`), after every
    /// draw. `archived`: dealt from the archive, after its day.
    static func daily(_ date: Date = .now, archived: Bool = false) -> Level {
        let ymd = dailyDay(date)
        let (layout, scramble) = Layout.daily(ymd)
        // The id keys the day's stored best, so it stays yyyymmdd; only the title follows the locale.
        let day = date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        var level = Level(id: dailyID(date), label: String(localized: "day", comment: "The daily's row, in a level number's place"),
                          title: String(localized: "Daily \u{00B7} \(day)", comment: "The daily's title. Its date, short"),
                          layout: layout, scramble: scramble, archived: archived)
        if let frost = Frost.days[ymd] {
            level.seized = Set(frost.knobs)
            level.motion = .tank
            level.fixedPar = frost.par
            level.note = String(localized: "Two knobs are frozen. Turn the tank. Turns count as moves.",
                                comment: "A frost day's daily: two knobs seized. One line under the tank")
        }
        return level
    }

    /// Tank n of a run: 5 + 5n/4 stirs, n/2 of them hidden under louder ones (more where no rod can go louder), up to half
    /// the stirs: asked to hide many more, the generator makes nearly every stir 60°. No par: the run goes on until the
    /// brim spills.
    static func endless(_ run: Run) -> Level {
        var level = Level(id: "endless", label: "\u{221E}", title: String(localized: "Endless",
                                                                          comment: "The endless run's title"), layout: Layout.generated[run.tank % 4], scramble: [],
                          run: run)
        // No deeper than keeps the tank four taps as dealt, or than `Run.deepest`, which leaves room under the stack's
        // limit for every push the brim takes before it spills: the stack holds at most the scramble plus the brim's
        // notches, and the push that spills must never be refused.
        let depth = min(5 + 5 * run.tank / 4, Tank.fourTaps - level.picture.fillEntries, Run.deepest)
        // Wrapping, as a random seed overflows.
        var rng = SplitMix64(state: run.seed &* 1000 &+ UInt64(run.tank))
        level.scramble = level.layout.scramble(depth: depth, inversions: min(run.tank / 2, depth / 2), rng: &rng)
        // The brim's rule, said once, as the run starts.
        // The number in words, as Run.room (8) is: a word the translator writes, not a count.
        if run.tank == 0 {
            level.note = String(localized: "A wrong stir fills the brim, even turned back. Eight and it spills.",
                                comment: "Endless's first tank: the brim's rule. Eight is the brim's room, in words")
        }
        return level
    }

    static let sandbox = Level(id: "sandbox", label: String(localized: "box", comment: "The sandbox's row, in a level number's place"), title: String(localized: "Sandbox",
                                                                          comment: "The sandbox's title"),
                               note: String(localized: "Stir anything. Undo is free here.",
                                            comment: "The sandbox's line under the tank"),
                               layout: .tri, scramble: [])

    /// Out of v1 until it offers what the packs a player owns add (Jack's call snd2-sandbox, round 16): a Release build
    /// neither lists nor opens it, while Debug and the harness outside Release keep it.
    static func playsSandbox(release: Bool = Build.release) -> Bool { !release }
}

extension Layout {
    /// The triangle is hand-written: every rod overlaps, so the generator's ordered sizes overshoot there.
    static let generated: [Layout] = [.quad, .eye, .pent, .hex]

    /// The daily's tank on day `ymd` (yyyymmdd), its seed: frozen with the generator, as every past daily is its output.
    static func daily(_ ymd: Int) -> (layout: Layout, scramble: [Twist]) {
        var rng = SplitMix64(state: UInt64(ymd))
        let layout = generated[rng.below(4)]
        let depth = 10 + rng.below(5)
        return (layout, layout.scramble(depth: depth, inversions: 3, rng: &rng))
    }

    /// Push-only scramble of `depth` entries, `inversions` of them no louder than an undo-able twist they cover.
    /// Ported draw for draw from the prototype, so the dailies match it. Every past daily is this function's output, so
    /// it never changes: endless changes only what it asks for, and a new generator goes beside this one.
    func scramble(depth: Int, inversions: Int, rng: inout SplitMix64) -> [Twist] {
        var stack: [Twist] = [], inv = inversions
        for i in 0..<depth {
            let top = removable(stack)
            let eligible = rods.indices.filter { k in !top.contains { stack[$0].rod == k } }
            let want = inv > 0 && rng.below(depth - i) < inv
            let louder = eligible.filter { (covered(stack, $0) ?? 1) < 8 }
            let under = eligible.filter { covered(stack, $0) != nil }
            let inverting = (want && !under.isEmpty) || louder.isEmpty
            let pool = inverting ? under : louder
            let k = pool[rng.below(pool.count)]
            let c = covered(stack, k) ?? 1
            let m: Int
            if inverting {
                m = 2 + rng.below(max(c - 1, 1))
                inv -= 1
            } else {
                m = c + 1 + rng.below(min(3, 8 - c))
            }
            var s = rng.below(2) == 0 ? m : -m
            // Never near-cancel the same rod's stir two below: that pattern is level 16's lesson, not noise.
            if let prev = stack.suffix(2).last(where: { $0.rod == k }), abs(s + prev.steps) <= 1 { s = -s }
            stack.commit(rod: k, steps: s, in: self)
        }
        return stack
    }

    /// The largest undo-able twist a new twist on rod k would cover, if any.
    func covered(_ stack: [Twist], _ k: Int) -> Int? {
        removable(stack).filter { overlaps(stack[$0].rod, k) }.map { abs(stack[$0].steps) }.max()
    }

    /// Entries no louder than the loudest undo-able twist they covered when they went on: the still frame hides these.
    func inversions(_ word: [Twist]) -> Int {
        var stack: [Twist] = [], n = 0
        for t in word {
            if let c = covered(stack, t.rod), abs(t.steps) <= c { n += 1 }
            stack.commit(rod: t.rod, steps: t.steps, in: self)
        }
        return n
    }
}

struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476C_E5E4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func below(_ n: Int) -> Int { Int(next() % UInt64(n)) }
}

enum Daily {
    /// Until the local midnight that ends `day` (a daily's yyyymmdd), when the id and so the tank change: "next daily in
    /// 7 h", hours to the nearest; under an hour, minutes; past it, "next daily is out", since the menu has dealt it. The
    /// next day's start, so a day the clocks change on is 23 or 25 hours long. `spoken` names the units for VoiceOver.
    static func untilNext(day: Int, now: Date = .now, calendar: Calendar = Calendar(identifier: .gregorian),
                          spoken: Bool = false) -> String {
        let start = calendar.date(from: DateComponents(year: day / 10000, month: day / 100 % 100, day: day % 100))!
        let midnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: start)!)
        let s = midnight.timeIntervalSince(now)
        guard s > 0 else { return String(localized: "next daily is out", comment: "The daily's card, past midnight") }
        let minutes = max(1, Int((s / 60).rounded())), hours = max(1, Int((s / 3600).rounded()))
        if minutes < 60 {
            return spoken ? String(localized: "next daily in \(minutes) minutes",
                                   comment: "VoiceOver: the daily's card. Minutes to the next")
                : String(localized: "next daily in \(minutes) min",
                         comment: "The daily's card. Minutes to the next, short")
        }
        return spoken ? String(localized: "next daily in \(hours) hours",
                               comment: "VoiceOver: the daily's card. Hours to the next")
            : String(localized: "next daily in \(hours) h", comment: "The daily's card. Hours to the next, short")
    }

    /// Once today's daily has a best, the days in a row ending today that have one: only a first try saves a daily's
    /// best, so practice never counts, and nor does a best the archive saved after its day.
    static func run(today: Date, best: (String) -> Best? = Best.load) -> Int {
        let calendar = Calendar(identifier: .gregorian)
        var day = today, n = 0
        while let b = best(Level.dailyID(day)), b.archived != true, let before = calendar.date(byAdding: .day, value: -1, to: day) {
            n += 1
            day = before
        }
        return n
    }
}

struct Best: Codable {
    var over: Int, seconds: Int
    /// Stored, because a daily's later try can match a clean first try's numbers.
    var clean: Bool?
    /// A daily's best saved from the archive, after its day; nil for every other, so older saves count as on the day.
    var archived: Bool?

    static func load(_ id: String) -> Best? {
        // Read so a view that shows a best draws again when iCloud brings one (`Sync.revision`).
        if Sync.built { _ = Sync.revision.count }
        return UserDefaults.standard.data(forKey: "best.\(id)").flatMap(decode)
    }

    /// Whether clean on `id`'s level needs the first try: only a daily's, past ones from the archive too, which comes
    /// fresh each day. Any other level can be solved clean on any try (Jack, 2026-11-13), so a replay can still earn it.
    static func cleanNeedsFirstTry(_ id: String) -> Bool { id.hasPrefix("daily-") }

    static func decode(_ data: Data) -> Best? { try? JSONDecoder().decode(Best.self, from: data) }

    /// The harness's: this launch sees it as the id's best, and it is never written to disk.
    func fake(_ id: String) {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.register(defaults: ["best.\(id)": data]) }
    }

    /// The one rank of bests, which saving, iCloud's merge (`Sync.beats`) and the result card all read, lower first: a
    /// daily's best kept on its day before one the archive saved after it, which `Daily.run` never counts; then clean,
    /// then fewer over par, never time (Jack's call C10, round 13).
    var standing: (Int, Int, Int) { (archived == true ? 1 : 0, clean == true ? 0 : 1, over) }

    /// Keeps the better of this and the stored result by `standing`, so a tie keeps the older. Unstored, the harness's,
    /// it lasts only this launch, as `fake`'s does.
    func save(_ id: String, store: Bool = true) {
        if let old = Best.load(id), old.standing <= standing { return }
        if store { UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: "best.\(id)") } else { fake(id) }
    }

    /// Set by the first committed move: a look, a touch or a turn let go where it began, is free (Jack's call C3, round
    /// 13). Unstored, the harness's, it lasts only this launch.
    static func started(_ id: String) -> Bool {
        // Read so a row that shows tried draws again when iCloud brings the flag (`Sync.revision`).
        if Sync.built { _ = Sync.revision.count }
        return UserDefaults.standard.bool(forKey: startedPrefix + id)
    }
    /// Whether this call set the flag.
    @discardableResult
    static func start(_ id: String, store: Bool = true) -> Bool {
        guard !started(id) else { return false }
        if store { UserDefaults.standard.set(true, forKey: startedPrefix + id) } else {
            UserDefaults.standard.register(defaults: [startedPrefix + id: true])
        }
        return true
    }
    static let startedPrefix = "started."

    /// Banked undos, shared by every level and mode: 10 to start, and `refill` adds 2 a day played, up to 10. Stored as
    /// the number spent, so a fresh install reads 10.
    static var undos: Int {
        get { 10 - UserDefaults.standard.integer(forKey: "undos.spent") }
        set { UserDefaults.standard.set(10 - newValue, forKey: "undos.spent") }
    }

    /// The day of the bank's last refill, as `day` writes it; nil until a level that counts has opened.
    static var refilled: String? {
        get { UserDefaults.standard.string(forKey: "undos.day") }
        set { UserDefaults.standard.set(newValue, forKey: "undos.day") }
    }

    /// The day's refill until its badge has shown: a level left during its opening hands it to the next one that day.
    static var unseenRefill: Int {
        get { UserDefaults.standard.integer(forKey: "undos.unseen") }
        set { UserDefaults.standard.set(newValue, forKey: "undos.unseen") }
    }

    /// Set once a refill's badge has shown: the first one says what it adds.
    static var refillShown: Bool {
        get { UserDefaults.standard.bool(forKey: "undos.shown") }
        set { UserDefaults.standard.set(newValue, forKey: "undos.shown") }
    }

    /// The one rating request has been made (`Review`); Apple's own cap is three a year.
    static var reviewAsked: Bool {
        get { UserDefaults.standard.bool(forKey: "review.asked") }
        set { UserDefaults.standard.set(newValue, forKey: "review.asked") }
    }

    /// A calendar day in `zone` as yyyy-MM-dd, so days compare as strings. Gregorian whatever the phone's calendar, so a
    /// change of that setting can't put today before a stored day.
    static func day(_ date: Date = .now, in zone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let d = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", d.year!, d.month!, d.day!)
    }

    /// The last instant the refill vouched for, with the uptime and boot session read then: a wall time it believed,
    /// or its reckoning plus the most drift could explain.
    struct Anchor: Codable, Equatable {
        var wall: Date
        var uptime: TimeInterval
        var boot: String?
    }

    /// `trustedNow`'s anchor; nil until a level that counts has opened.
    static var anchor: Anchor? {
        get {
            UserDefaults.standard.data(forKey: "undos.anchor").flatMap { try? JSONDecoder().decode(Anchor.self, from: $0) }
        }
        set { UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "undos.anchor") }
    }

    /// Seconds since boot, asleep or not. CLOCK_MONOTONIC_RAW is mach_continuous_time, which setting the date or time
    /// never moves; CLOCK_MONOTONIC is the wall clock less kern.boottime, and CLOCK_UPTIME_RAW stops during sleep.
    static func uptime() -> TimeInterval { Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1e9 }

    /// This boot's id, or nil where the sandbox refuses it: an app in macOS's App Sandbox reads it, but container.sb
    /// leaves it off its sysctl allow list, and iOS's profile is unpublished. kern.boottime would be readable, but
    /// setting the clock moves it by the same step.
    static let bootSession: String? = {
        var size = 0
        guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0, size > 1 else { return nil }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctlbyname("kern.bootsessionuuid", &bytes, &size, nil, 0) == 0 else { return nil }
        let id = String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        return id.isEmpty ? nil : id
    }()

    /// How far the wall clock may run ahead of the anchor's reckoning before it counts as set ahead: the uptime clock
    /// drifts from true time by parts per million, and the wall clock takes small corrections.
    static let slack: TimeInterval = 5 * 60

    /// How far past the anchor's reckoning the anchor may move, per second of uptime since, on top of a second for a
    /// leap second or a small correction: a generous bound on the uptime clock's drift, and small enough that stepping
    /// the clock ahead at each opening gains next to nothing.
    static let drift = 1e-4

    /// The instant the refill's day comes from, given the wall clock, `uptime()` and `bootSession` read now; `ahead` is
    /// how far the wall clock ran past it, where it gave way. Within one boot, the anchor's wall time plus the uptime
    /// since is a clock the player can't set: a wall clock more than `slack` ahead of it gives way to it, and the
    /// anchor stays put. Otherwise the wall clock is believed, and the anchor moves to it, but never further past the
    /// reckoning than a second plus `drift`: so a clock crept ahead a few minutes at a time gains about a second an
    /// opening past `slack`, and an honest correction ahead is taken in slowly. A new boot has nothing to check
    /// against, so the wall clock is believed, and anchors afresh unless it reads more than `slack` before the anchor's
    /// wall time, as a clock reset at boot would: then the anchor stays, so setting the clock right later in that boot
    /// still reads as a new boot. With the session unread, the uptime going back shows a new boot, and a jump of at
    /// least the anchor's uptime might be one, as a restart since the anchor would explain it, so it is believed too.
    static func trustedNow(wall: Date, uptime: TimeInterval, boot: String?, anchor: inout Anchor?)
        -> (now: Date, ahead: TimeInterval?) {
        let here = Anchor(wall: wall, uptime: uptime, boot: boot)
        guard let a = anchor else { anchor = here; return (wall, nil) }
        let known = boot != nil && a.boot != nil
        let since = uptime - a.uptime
        let reckoned = a.wall.addingTimeInterval(since)
        let ahead = wall.timeIntervalSince(reckoned)
        let rebooted = since < 0 || (known ? boot != a.boot : ahead >= a.uptime)
        if rebooted {
            if wall.timeIntervalSince(a.wall) >= -slack { anchor = here }
            return (wall, nil)
        }
        if ahead > slack { return (reckoned, ahead) }
        if ahead >= -slack {
            anchor = Anchor(wall: min(wall, reckoned.addingTimeInterval(1 + drift * since)), uptime: uptime, boot: boot)
        }
        return (wall, nil)
    }

    /// The undo bank's refill, as a level that counts (any but the sandbox) opens on the local calendar day `today`:
    /// the first such opening on a day later than `last`, the day of the last refill, adds 2 to `bank`, up to 10, and
    /// makes today `last`, even when a full bank takes nothing. So each day played refills once, and a long absence
    /// refills once. With no `last`, as on a fresh install, whose bank starts full, today becomes `last` and nothing is
    /// added. Moving the clock back never refills. `today` comes from `trustedNow`, so within a boot a clock set ahead
    /// refills nothing until real time reaches the next day, give or take `slack`; after a restart the clock set ahead
    /// refills once, and set back again, nothing refills until real time passes the day it reached. Returns what was
    /// added, or nil when none was due.
    static func refill(_ bank: inout Int, last: inout String?, today: String) -> Int? {
        guard let from = last else { last = today; return nil }
        guard today > from else { return nil }
        let added = max(min(bank + 2, 10) - bank, 0)
        bank += added
        last = today
        return added
    }

    /// The developer unlock, set by a launch with UNSTIR_UNLOCK=1 and cleared by one with UNSTIR_UNLOCK=0: every tier
    /// and every level open.
    static var unlocked: Bool {
        get { UserDefaults.standard.bool(forKey: unlockKey) }
        set { UserDefaults.standard.set(newValue, forKey: unlockKey) }
    }
    static let unlockKey = "unlock"

    /// Set once a turn of the tank commits, on any level: the rim then stops showing how.
    static var tankTurned: Bool {
        get { UserDefaults.standard.bool(forKey: "tank.turned") }
        set { UserDefaults.standard.set(newValue, forKey: "tank.turned") }
    }

    /// Set once a stir of the swirl commits, on any level: the rim then stops showing how.
    static var swirled: Bool {
        get { UserDefaults.standard.bool(forKey: "swirled") }
        set { UserDefaults.standard.set(newValue, forKey: "swirled") }
    }

    /// Endless: most tanks cleared in one run.
    static var tanks: Int {
        get {
            // Read so the endless row draws again when iCloud brings a higher one (`Sync.revision`).
            if Sync.built { _ = Sync.revision.count }
            return UserDefaults.standard.integer(forKey: tanksKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: tanksKey) }
    }
    static let tanksKey = "endless.tanks"

    /// Set once an endless run spills: Over the Lip's, which nothing else records.
    static var spilled: Bool {
        get { UserDefaults.standard.bool(forKey: "endless.spilled") }
        set { UserDefaults.standard.set(newValue, forKey: "endless.spilled") }
    }

    /// Set as a fresh install's first launch opens straight into plughole 01, so it does so once (Jack's call C4, round 13).
    static var welcomed: Bool {
        get { UserDefaults.standard.bool(forKey: "welcomed") }
        set { UserDefaults.standard.set(newValue, forKey: "welcomed") }
    }

    /// Set once the free ladder's last card has said "more puzzles in the packs ›", which it says once.
    static var packsPointed: Bool {
        get { UserDefaults.standard.bool(forKey: "packs.pointed") }
        set { UserDefaults.standard.set(newValue, forKey: "packs.pointed") }
    }


    /// Set the first time the daily or endless opens: until then, once open, their rows are marked new. Unstored, the
    /// harness's, it lasts only this launch.
    static var modesSeen: Bool { UserDefaults.standard.bool(forKey: "modes.seen") }
    static func seeModes(store: Bool = true) {
        if store { UserDefaults.standard.set(true, forKey: "modes.seen") } else {
            UserDefaults.standard.register(defaults: ["modes.seen": true])
        }
    }
}
