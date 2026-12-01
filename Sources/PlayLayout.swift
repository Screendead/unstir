// Copyright © 2026 Jack Lusher. All rights reserved.

import SwiftUI

/// Where the play screen puts the tank. A window taller than wide, every iPhone's, keeps the column: header, tank,
/// caption and controls stacked. One wider than tall, as the iPhone Duo's inner display gives when opened like a book
/// whatever the portrait lock, splits where the fold runs: the tank alone in the leading half, as wide as it holds, and
/// the header, title, caption and controls, and a result or lost card, in the trailing half (Jack's calls D-layout = 3
/// and DUOMENU = B, round 16: the tank on the left at stage 1's glass), so folding the phone never puts the fold through
/// the tank. The menu no longer stands in the trailing half: the list that did is gone (Jack, 2026-12-01), and the rings
/// are a whole screen of their own. A tall window folded across, the Duo upright on a table, is the tabletop:
/// everything else in the upright half, the tank in the half lying flat.
struct PlayLayout: Equatable {
    enum Kind: Equatable { case column, split, tabletop }

    let kind: Kind
    /// The glass's side in points; the rim adds `rim` round it.
    let side: CGFloat
    /// In the content's own points (inside the 16 pt side margins): the tank's pane and the chrome's. The column's are
    /// both the whole content; the split's are its leading and trailing halves, the tabletop's its lower and upper.
    let tankPane: CGRect
    let chromePane: CGRect
    /// What the level draws round its glass, which the split and the tabletop keep inside the tank's pane.
    var halo = Halo()

    /// How far a level draws past the rim, from its shape alone, never its state, so no lesson or spill resizes the
    /// glass. The column leaves all of it to the screen's edges, as every iPhone always has.
    struct Halo: Equatable {
        /// All the way round, as a share of the glass's radius: endless's brim, glow and drops out to `Brim.reach`.
        var ring: CGFloat = 0
        /// Above the rim only, in points: the tank's rim lesson, its arc and ghost finger over twelve o'clock.
        var above: CGFloat = 0
    }

    /// A plain level's chrome above and below the tank at a type size, in points, which the column's `reserve` grows
    /// by: above, the header's line of the button role and its 8 pt and the title's line of the headline and its 18;
    /// below, the caption's two lines of the label role and its 14, the column's 12, the controls and the 4 under, the
    /// controls a button's 44, or its line and 24 where that is taller.
    struct Chrome: Equatable {
        var above: CGFloat
        var below: CGFloat
    }

    /// The play screen's text grows no further: the tank needs its room.
    static let typeCap = DynamicTypeSize.xxxLarge

    /// The rim sits outside the glass, 0.045 of the radius on each side.
    static let rim: CGFloat = 1.045
    /// The column's room for everything above and below the tank, the result card's included: 290 pt at the default
    /// type size, and as much more as a plain level's chrome grows at `type`.
    static func reserve(_ type: DynamicTypeSize) -> CGFloat {
        let grown = Chrome(type: type), plain = Chrome()
        return 290 + grown.above + grown.below - plain.above - plain.below
    }
    /// How far "unstirred." stands over the glass's stage, top to top, where there is room for it.
    static let words: CGFloat = 62
    /// The side margin the play screen keeps, and the gap each half keeps from the fold.
    static let margin: CGFloat = 16
    /// The glass's side, in pixels, past which it stops growing, which only the open Duo upright reaches (Jack's call
    /// duocap2 = D). The stack's limits were tuned at about 1137 px (`Tank.tunedPixels`): here the four-tap limit is
    /// 17 (`Tank.fourTaps(pixels:)`), the stack as deep as on a phone, and a deep one on a live picture may run up to
    /// 32% over the frame budget measured, the Duo's GPU unmeasured.
    static let maxPixels: CGFloat = 1471
    /// Narrower or shorter than this, a half can't hold the chrome (the result card's buttons, Escapement's ticks), so
    /// the window keeps the column.
    static let minPane: CGFloat = 300

    /// From what the play screen's GeometryReader measures, outside the side margins: its size, the window's safe-area
    /// insets round it, and the fold, the system's division region in the reader's own space (nil while the phone lies
    /// flat, or where the system has none). One proxy in one pass, so no offset or earlier layout moves the middle.
    static func of(size: CGSize, insets i: EdgeInsets, fold: CGRect? = nil, halo: Halo = Halo(),
                   type: DynamicTypeSize = .large, scale: CGFloat) -> PlayLayout {
        let window = CGSize(width: size.width + i.leading + i.trailing, height: size.height + i.top + i.bottom)
        let middle = window.width / 2 - i.leading - margin
        return of(content: CGSize(width: max(size.width - 2 * margin, 0), height: size.height), window: window,
                  fold: fold?.offsetBy(dx: -margin, dy: 0) ?? CGRect(x: middle, y: 0, width: 0, height: size.height),
                  halo: halo, type: type, scale: scale)
    }

    /// `content` is the size inside the side margins; `fold` where the window divides, in the content's space: a band
    /// the system reports, or else a line down the window's middle (the content's own middle if nil); `window` the
    /// whole window's size, safe areas and all; `halo` what the level draws past the rim; `type` the play screen's type
    /// size, which the column keeps room for; `scale` the display's pixels per point.
    static func of(content: CGSize, window: CGSize, fold: CGRect? = nil, halo h: Halo = Halo(),
                   type: DynamicTypeSize = .large, scale: CGFloat) -> PlayLayout {
        let cap = maxPixels / max(scale, 1)
        let whole = CGRect(origin: .zero, size: content)
        let column = PlayLayout(kind: .column, side: min(min(content.width, content.height - reserve(type)) / rim, cap),
                                tankPane: whole, chromePane: whole)
        let f = fold ?? CGRect(x: content.width / 2, y: 0, width: 0, height: content.height)
        if f.width > f.height {
            let chrome = CGRect(x: 0, y: 0, width: content.width, height: f.minY - margin)
            let tank = CGRect(x: 0, y: f.maxY + margin, width: content.width, height: content.height - f.maxY - margin)
            guard min(chrome.height, tank.height) >= minPane else { return column }
            // The ring below the stage, and above it the ring or the lesson, whichever reaches further.
            let side = min(tank.width / (rim + h.ring), tank.height / (rim + h.ring), (tank.height - h.above) / (rim + h.ring / 2))
            return PlayLayout(kind: .tabletop, side: min(side, cap), tankPane: tank, chromePane: chrome, halo: h)
        }
        let tank = CGRect(x: 0, y: 0, width: f.minX - margin, height: content.height)
        let chrome = CGRect(x: f.maxX + margin, y: 0, width: content.width - f.maxX - margin, height: content.height)
        // A band the system reports is a fold whatever the window's shape; the window's middle splits only a wide one.
        guard window.width > window.height || f.width > 0, min(tank.width, chrome.width, content.height) >= minPane else {
            return column
        }
        // The tank's half holds the stage and what reaches past it alone: the ring all round, and above it the ring or
        // the lesson, whichever reaches further.
        let side = min(tank.width / (rim + h.ring), tank.height / (rim + h.ring), (tank.height - h.above) / (rim + h.ring / 2))
        return PlayLayout(kind: .split, side: min(side, cap), tankPane: tank, chromePane: chrome, halo: h)
    }

    /// Where the glass and its rim stand in the split and the tabletop, in the content's space. The split's is centred
    /// in its half, lowered only as far as the lesson over twelve needs; the tabletop's sits on its pane's foot less the
    /// ring, so what reaches above has the room left over.
    var stage: CGRect {
        let s = side * Self.rim, ring = halo.ring * side / 2
        let y: CGFloat
        switch kind {
        case .tabletop:
            y = tankPane.maxY - ring - s
        case .split:
            y = min(max(tankPane.midY - s / 2, tankPane.minY + max(halo.above, ring)), tankPane.maxY - ring - s)
        case .column:
            y = tankPane.midY - s / 2
        }
        return CGRect(x: tankPane.midX - s / 2, y: y, width: s, height: s)
    }

    /// The tank's pane in the glass's own frame, its origin at the glass's top left: what is drawn round the glass,
    /// counts and a lens's track among it, keeps inside it. Nil in the column, whose limits are the screen's.
    var bounds: CGRect? {
        guard kind != .column else { return nil }
        let inset = (stage.width - side) / 2
        return tankPane.offsetBy(dx: -(stage.minX + inset), dy: -(stage.minY + inset))
    }

    /// Where the night forwards' lines end, down from the glass's top: nil under the glass, where the column and the
    /// split have room; in the tabletop, whose glass fills its half, at the foot of the upright half, as "unstirred.".
    var filmFoot: CGFloat? {
        kind == .tabletop ? chromePane.maxY - (stage.minY + (stage.width - side) / 2) : nil
    }

    /// How far "unstirred." stands above the stage's top, top to top. The tabletop's tank fills its half, so the word
    /// stands at the foot of the upright half instead, as far from the fold as the panes are; the split's word heads its
    /// card in the trailing half instead (nil), beside the tank.
    var words: CGFloat? {
        switch kind {
        case .column: Self.words
        case .tabletop: stage.minY - chromePane.maxY + Self.wordsHeight
        case .split: nil
        }
    }

    /// The lines the caption keeps room for: two, as the column's `reserve` and `Chrome` count them, but three in the
    /// split, whose chrome half (359.5 pt on the open Duo, 350 folded like a book) holds about 28 characters a line at
    /// the type cap, where the longest notes (plughole 01's, 65 characters) take three. The split's pane is tall and
    /// gives the line freely, and a caption that keeps three lines' room keeps the stack still as a notice replaces the
    /// note.
    var captionLines: Int { kind == .split ? 3 : 2 }

    /// The height "unstirred." takes, 22 pt mono, give or take its line's leading.
    static let wordsHeight: CGFloat = 28

    /// In the column, where "unstirred." stands over a glass `side` across whose top lies `over` under the title line's
    /// foot: `words` over it, top to top, where that clears the title, else centred between the title and the rim. The
    /// word never shrinks: where that room is less than its line, it stands under the title and the finished tank
    /// comes down by `drop` to clear it (Jack, 2026-11-11: "If necessary, the tank scales"). `over` is measured, as the
    /// note under the tank may run to more lines than the chrome budgets.
    static func columnWords(over: CGFloat, side: CGFloat, type: DynamicTypeSize) -> (words: CGFloat, drop: CGFloat) {
        guard over < words else { return (words, 0) }
        let room = max(over - side * (rim - 1) / 2, 0), line = TypeRole.stamp.line(at: min(type, typeCap)).height
        guard room < line else { return (over - (room - line) / 2, 0) }
        return (over, (line - room).rounded(.up))
    }

    /// The least a finished column's tank shrinks to for its card, as a share of the size it was played at: the play
    /// screen never scrolls (Jack, 2026-11-13: "everything should fit in one screen"), so the glass gives way as far as
    /// the card needs, down to where it is still a picture, about 100 pt across on the shortest phone. A card that lacks room
    /// even then runs past the foot, which the layout tests fail; no card a player reaches comes near it.
    static let leastFinished: CGFloat = 0.3
    /// What a card keeps clear over the safe area's foot, as the controls it covers do.
    static let cardFoot: CGFloat = 4

    /// The column once a level is finished and its card is up. The text never shrinks, so where the card at the
    /// player's Text Size is taller than the room under the tank, the tank does (Jack, 2026-11-11), about its top: the
    /// header, the title and "unstirred." stay where they were played, and the caption's place, which the card hangs
    /// from, rises by what the tank gives up. Where the word has no room over the rim, the tank's top comes down too.
    struct Finished: Equatable {
        /// The tank's scale, rim and all, about the stage's top.
        let scale: CGFloat
        /// How far the tank's top comes down for "unstirred." (`columnWords`).
        let drop: CGFloat
        /// How far the card rises with the tank's foot.
        let lift: CGFloat
        /// The card stands whole over the foot: false only past the tank's least.
        let fits: Bool
    }

    /// `card`: the card's height from the stage's foot, where the caption starts; `room`: from there to the safe area's
    /// foot, with the tank at the size it was played at; `stage`: the tank's height there, rim and all; `drop`: what
    /// "unstirred." needs of the tank's top, which comes first. The tank gives up exactly what the card lacks, to the
    /// next whole point, so the card's text stays on the pixels it was laid out on.
    static func finished(card: CGFloat, room: CGFloat, stage: CGFloat, drop: CGFloat = 0) -> Finished {
        let room = room - cardFoot, most = (stage * (1 - leastFinished)).rounded(.down)
        let drop = min(drop, most), lift = min(max(card - room, 0).rounded(.up), most - drop)
        return Finished(scale: stage > 0 ? (stage - lift - drop) / stage : 1, drop: drop, lift: lift, fits: card <= room + lift)
    }
}

extension PlayLayout {
    /// The fold while the phone is folded, in `geo`'s own space: the harness's (in window points), else the system's
    /// division region.
    static func fold(_ geo: GeometryProxy, harness: CGRect?) -> CGRect? {
        if let f = harness { return f.offsetBy(dx: -geo.safeAreaInsets.leading, dy: -geo.safeAreaInsets.top) }
        // The iOS 27.1 SDK's SwiftUI (8.1) brought the regions; CI's Xcode has an older one.
        #if canImport(SwiftUI, _version: 8.1)
        guard #available(iOS 27.1, *) else { return nil }
        return geo.reservedRegions(kind: .division).first { $0.isActive }?.frame
        #else
        return nil
        #endif
    }
}

/// What each part of the play screen is to `PlayStack`; a spacer is untagged.
enum PlayPart: LayoutValueKey {
    case spacer, stage, chrome
    static let defaultValue = PlayPart.spacer

    /// A part tagged for `PlayStack`, read by VoiceOver as one group at `read`: the higher, the sooner.
    struct Tagged: ViewModifier {
        let part: PlayPart
        let read: Double

        func body(content: Content) -> some View {
            content.accessibilityElement(children: .contain).accessibilitySortPriority(read)
                .layoutValue(key: PlayPart.self, value: part)
        }
    }

    static func chrome(read: Double) -> Tagged { Tagged(part: .chrome, read: read) }
    static func stage(read: Double) -> Tagged { Tagged(part: .stage, read: read) }
}

/// The split's and the tabletop's arrangement of the play screen's parts: the stage alone in the tank's pane, the rest
/// stacked in the chrome's pane as the column stacks them, its spacers sharing what is left. The column is a plain
/// `VStackLayout`, and all go through one `AnyLayout`, so every part keeps its identity, and so its state and
/// animations, as the window changes between them.
struct PlayStack: SwiftUI.Layout {
    let layout: PlayLayout

    func sizeThatFits(proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) {
        let pane = layout.chromePane.offsetBy(dx: bounds.minX, dy: bounds.minY)
        let across = ProposedViewSize(width: pane.width, height: nil)
        var used: CGFloat = 0, spacers = 0
        for s in subviews {
            switch s[PlayPart.self] {
            case .chrome: used += s.sizeThatFits(across).height
            case .spacer: spacers += 1
            case .stage: break
            }
        }
        let gap = Self.share(pane.height, used: used, spacers: spacers)
        var y = pane.minY
        for s in subviews {
            switch s[PlayPart.self] {
            case .stage:
                let r = layout.stage.offsetBy(dx: bounds.minX, dy: bounds.minY)
                s.place(at: CGPoint(x: r.midX, y: r.midY), anchor: .center, proposal: ProposedViewSize(r.size))
            case .spacer:
                s.place(at: CGPoint(x: pane.midX, y: y), anchor: .top, proposal: ProposedViewSize(width: pane.width, height: gap))
                y += gap
            case .chrome:
                let h = s.sizeThatFits(across).height
                s.place(at: CGPoint(x: pane.midX, y: y), anchor: .top, proposal: ProposedViewSize(width: pane.width, height: h))
                y += h
            }
        }
    }

    /// The column's 12 pt between parts.
    nonisolated static let gap: CGFloat = 12

    /// What each of the split's and the tabletop's spacers takes of a pane `height` tall whose chrome needs `used`: the
    /// rest shared, so the chrome is centred round it; where there is no rest (a tall card, large type), they give way
    /// before the chrome runs past its pane.
    nonisolated static func share(_ height: CGFloat, used: CGFloat, spacers: Int) -> CGFloat {
        max(0, height - used) / CGFloat(max(spacers, 1))
    }
}

/// The tank, laid out at its new side at once (its picture, rings and knobs all drawn for it), scaled from the side it
/// had: animated, it glides from one pose's size to the other's.
struct Glide: ViewModifier, Animatable {
    var shown: CGFloat
    let side: CGFloat

    init(side: CGFloat) {
        shown = side
        self.side = side
    }

    nonisolated var animatableData: CGFloat {
        get { shown }
        set { shown = newValue }
    }

    func body(content: Content) -> some View {
        content.scaleEffect(side > 0 && shown > 0 ? shown / side : 1)
    }
}

/// The caption and the card hung from it, drawn `by` higher as a finished tank shrinks. Stepped frame by frame, so a
/// card that came into the tree a frame before the shrink began rides it with the tank's foot rather than standing at
/// its end from the start.
struct Lift: ViewModifier, Animatable {
    var by: CGFloat

    nonisolated var animatableData: CGFloat {
        get { by }
        set { by = newValue }
    }

    func body(content: Content) -> some View {
        content.offset(y: -by)
    }
}

extension PlayLayout {
    /// The least the play row keeps between two of its controls.
    static let controlGap: CGFloat = 12

    /// Whether a row `width` wide holds buttons of these labels on one line each, `controlGap` apart, at `type`.
    static func rowHolds(_ labels: [String], width: CGFloat, type: DynamicTypeSize) -> Bool {
        let t = min(type, typeCap)
        let row = labels.reduce(0) { $0 + TypeRole.button.width(of: $1, at: t) + 2 * ButtonFace.side }
        return row + controlGap * CGFloat(labels.count - 1) <= width
    }

    /// Escapement's wait takes a row of its own over undo and reset where a row `width` wide can't hold all three on
    /// one line each at `type`, so no label wraps or shrinks, as on an SE at the largest play type. Measured on a
    /// two-digit bank's undo, so the row doesn't move as the bank is spent.
    static func waitTakesARow(_ level: Level?, width: CGFloat, type: DynamicTypeSize) -> Bool {
        guard let level, !level.ratchets.isEmpty else { return false }
        return !rowHolds([String(localized: "undo \u{00B7} \(10)"), String(localized: "wait"), String(localized: "reset")],
                         width: width, type: type)
    }
}

extension PlayLayout.Chrome {
    /// A plain level's chrome at `type`, capped at `typeCap`.
    init(type: DynamicTypeSize = .large) {
        let t = min(type, PlayLayout.typeCap), back = TypeRole.button.line(at: t)
        // Each part laid out on whole pixels, the Duo's three a point.
        func px(_ v: CGFloat) -> CGFloat { (v * 3).rounded(.up) / 3 }
        above = 8 + px(back.height) + 18 + px(TypeRole.headline.line(at: t, .medium).height)
        let button = max(ButtonFace.height, 24 + px(back.height))
        below = 14 + px(LevelView.captionLines(paper: false, type: t)) + PlayStack.gap + button + 4
    }
}

extension PlayLayout.Halo {
    /// What `level` draws past the rim: endless's brim all round, and over twelve the rim lesson of a level whose rim
    /// turns the tank.
    init(_ level: Level) {
        ring = level.run == nil ? 0 : CGFloat((Brim.rOut + Brim.reach) / Brim.unit) - PlayLayout.rim
        above = level.motion == .none ? 0 : RimLesson.overRim
    }
}

extension EnvironmentValues {
    /// Handed the card's height, the room it measured under the tank and how the column gives it room, each time they
    /// change while a card is up.
    @Entry var finishedMeasured: (@Sendable (_ card: CGFloat, _ room: CGFloat, PlayLayout.Finished) -> Void)? = nil
    /// Handed the card's frame in the window, in every pose, each time it changes while a card is up.
    @Entry var cardPlaced: (@Sendable (CGRect) -> Void)? = nil
}
