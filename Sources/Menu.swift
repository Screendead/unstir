// Copyright © 2026 Jack Lusher. All rights reserved.

import SwiftUI

extension Level {
    /// Where leaving goes: a past daily to the archive, a pack's level back to its card, whose name stands over the
    /// level's title, so the way out reads as the free game's does.
    var back: String {
        "\u{2039} " + (archived ? String(localized: "archive", comment: "The play screen's back button, to the archive")
            : String(localized: "levels", comment: "The play screen's back button, to the menu"))
    }

    /// A pack's level takes the pack's glow. Every twelve levels walk the grid's whole hue sweep, so the first screen shows all of it; whirlpool walks blood
    /// red through magenta to violet, vortex on from violet through blue to teal, maelstrom crimson down to bile, charybdis
    /// on from chartreuse through jade to sea green. The daily is amber, endless cyan, the sandbox magenta.
    var colour: Color {
        if let pack { return Offer.pack(pack).glow }
        guard let n = Int(label) else { return sandbox ? .magenta : run == nil ? .amber : .neonCyan }
        let t = Double((n - 1) % 12) / 11
        return switch tier {
        case .plughole: oklch(0.639, 0.34, 190 + 240 * t)
        case .whirlpool: oklch(0.62, 0.3, 23 - 82 * t)
        case .vortex: oklch(0.66, 0.24, 300 - 110 * t)
        case .maelstrom: oklch(0.64, 0.3, 24 + 76 * t)
        case .charybdis: oklch(0.72, 0.24, 118 + 72 * t)
        }
    }
}

extension Tier {
    var colours: [Color] {
        switch self {
        case .plughole: [.neonCyan, .magenta, .amber]
        case .whirlpool: [.blood, .magenta, .violet]
        case .vortex: [.violet, Color(0x2F6BFF), Color(0x00D2C0)]
        case .maelstrom: [Color(0xFF1A2A), Color(0xD4200C), Color(0xB89A00)]
        case .charybdis: [Color(0xA8E600), Color(0x1FD67A), Color(0x00B0A0)]
        }
    }

    var sweep: LinearGradient { LinearGradient(colors: colours, startPoint: .leading, endPoint: .trailing) }

    var glow: Color {
        switch self {
        case .plughole: .magenta
        case .whirlpool: .blood
        case .vortex: Color(0x3D5BFF)
        case .maelstrom: Color(0xE0101C)
        case .charybdis: Color(0x14C060)
        }
    }

    /// The tier `n` rungs up the ladder, or down for negative `n`, if there is one.
    func step(_ n: Int) -> Tier? {
        let i = Self.allCases.firstIndex(of: self)! + n
        return Self.allCases.indices.contains(i) ? Self.allCases[i] : nil
    }

    /// For VoiceOver: the tier, and if it is locked, what opens it.
    var spoken: String {
        guard let below, !isOpen() else { return word }
        let solved = below.solved(), lit = solved.filter { $0 }.count
        return String(localized: "\(word), locked, opens with every \(below.word) level solved, \(lit) of \(solved.count)",
                      comment: "VoiceOver: a shut tier. The tier, the tier below, then its levels solved, of all")
    }

    /// The first level with no best, on an open tier: where the player is. Every level before it has a best, so it is
    /// open.
    func frontier(unlocked: Bool = Best.unlocked, _ best: (String) -> Best? = Best.load) -> Level? {
        isOpen(unlocked: unlocked, best) ? levels.first { best($0.id) == nil } : nil
    }

    /// The levels not yet solved, as runs of neighbours by index. The first of each run is open: the level before it has
    /// a best, or it is the first.
    func short(_ best: (String) -> Best? = Best.load) -> [ClosedRange<Int>] {
        solved(best).enumerated().reduce(into: []) { runs, level in
            guard !level.element else { return }
            if let last = runs.last, last.upperBound == level.offset - 1 {
                runs[runs.count - 1] = last.lowerBound ... level.offset
            } else {
                runs.append(level.offset ... level.offset)
            }
        }
    }

    /// The row a launch centres on: the frontier, else the first level short of par. Nil, the top, once every level is
    /// at par or while the tier is locked.
    func landing(_ best: (String) -> Best? = Best.load) -> Level? {
        frontier(best) ?? (isOpen(best) ? levels.first { (best($0.id)?.over ?? 0) > 0 } : nil)
    }
}

extension Level {
    /// The row the menu, or a pack's card, centres on once this level is left: after a solve the one after it, which
    /// "next ›" opens, or itself as its list's last; a past daily itself, in the archive. Nil for today's daily, endless
    /// and the sandbox, which sit outside the tier's rows.
    func focus(solved: Bool) -> Level? {
        if archived { return self }
        let list = pack?.levels ?? tier.levels
        guard let i = list.firstIndex(where: { $0.id == id }) else { return nil }
        return list[solved ? min(i + 1, list.count - 1) : i]
    }
}

/// The tank's own twist as one rod about `centre`: the menu stirs a tier's list away and unstirs the next into place.
struct Stirred: ViewModifier, Animatable {
    var angle: Double
    /// 0 to 1: the list dims and greys as it goes.
    var fade: Double
    var centre: CGPoint
    var radius: CGFloat
    @Environment(\.displayScale) private var scale

    nonisolated var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(angle, fade) }
        set { (angle, fade) = (newValue.first, newValue.second) }
    }

    func body(content: Content) -> some View {
        content
            .layerEffect(
                // A low plateau: the whole disc shears, where the tank's 0.6 would spin the middle rows as a block. The
                // disc's radius stays under 1, which the shader would take for the swirl, turned inside out.
                TankShader(centre: centre, radius: radius, twists: [0, 0, 0.9999, Float(angle)], fourTaps: 30, plateau: 0.1,
                           swirlPlateau: 0.1, scale: scale, haze: 0.3 * fade).shader,
                // Samples stay in the disc, which reaches past the view's edges by no more than this. The effect draws
                // its margin too, so a wider one is wasted work.
                maxSampleOffset: CGSize(width: max(radius - centre.x, 0), height: max(radius - centre.y, 0)),
                isEnabled: angle != 0 || fade != 0)
            .opacity(1 - 0.8 * fade)
    }
}

/// The menu's rules, which the rings read (`RingsModel`).
enum MenuRules {
    /// What the menu leads with (Jack's call C4, round 13). `modes`: the daily and endless, which draw on every layout, so
    /// they open, and show, after the first hex level. `sandbox`: the build has it (`Level.playsSandbox`).
    typealias Lead = (modes: Bool, sandbox: Bool)
    static func lead(unlocked: Bool = Best.unlocked, release: Bool = Build.release,
                     best: (String) -> Best? = Best.load) -> Lead {
        (unlocked || best(Level.plughole[22].id) != nil, Level.playsSandbox(release: release))
    }

    /// The daily row's line under its title, a frost day's (the only daily that seizes knobs) and a run of days from
    /// two, and the row's detail for VoiceOver, its shape and that line. Nil on a plain day before a run.
    static func dailyLines(_ day: Level, run: Int) -> (under: String?, detail: String?) {
        let frost = !day.seized.isEmpty, running = run >= 2
        let under: String? = switch (frost, running) {
        case (true, true): String(localized: "frost day \u{00B7} \(run) days running",
                                  comment: "The daily's row on a frost day, two knobs frozen: then the days in a row solved, from two")
        case (true, false): String(localized: "frost day", comment: "The daily's row on a frost day, two knobs frozen")
        case (false, true): String(localized: "\(run) days running", comment: "The daily's row: the days in a row solved, from two")
        case (false, false): nil
        }
        return (under, under.map {
            String(localized: "\(day.layout.rods.count) rods \u{00B7} par \(day.par) \u{00B7} \($0)",
                   comment: "VoiceOver: the daily's row. Its rods, its par, then a frost day or the days in a row solved")
        })
    }
}

extension View {
    /// A row's hairline, in its list's left margin, clear of the number.
    func rowHairline(_ colour: Color, _ opacity: Double, inset: CGFloat = 13) -> some View {
        overlay(alignment: .leading) {
            Capsule().fill(colour).frame(width: 2).padding(.vertical, inset).shadow(color: colour, radius: 4)
                .offset(x: -11).opacity(opacity).allowsHitTesting(false)
        }
    }
}

/// A pack's card opened from another card's link, Triptych I's: back returns there while that pack's card is still the
/// one up, never once the card has changed, closed or been put away under a level, then opened again.
struct CameFrom: Equatable {
    let back: Offer
    let card: Offer

    /// Kept across a change of card only while the card is still the one it opened.
    func kept(as now: Offer?) -> CameFrom? { now == card ? self : nil }

    /// Where back goes, while Triptych I still saves anything.
    func returns(card now: Offer?, offersComplete: Bool) -> Offer? {
        guard now == card, back != .complete || offersComplete else { return nil }
        return back
    }
}
