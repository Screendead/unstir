// Copyright © 2026 Jack Lusher. All rights reserved.

import SwiftUI

/// The rings as the root's menu: `RingsView` under what covers it, a pack's card, the settings sheet and the consent
/// question.
struct RingsMenu: View {
    /// A closed tier a result card looked at, or the harness's.
    let start: Tier?
    /// The level just left, or on a launch the stored tier's landing: its ring opens in front.
    let focus: Level?
    @Binding var settings: Bool
    @Binding var card: Offer?
    var clock: Double?
    var day: Date?
    var placeholders = 0
    var cardScroll = false
    var arrived: Pack?
    var revision = 0
    /// Endless's saved run, as the root reads it for the menu.
    var endless: Resume?
    let onPick: (Level) -> Void

    @State private var today = Date.now
    /// The settings' supporter mark switch, mirrored here as the sheet moves it, so the title gains or drops the mark
    /// behind the sheet.
    @State private var supporter = Settings.supporter
    /// The editors' switch as settings last left it.
    @State private var unlocked = Best.unlocked
    @State private var window: CGFloat = 800
    @State private var cameFrom: CameFrom?
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// What of the store the covers show, and the editors' switch, as one number, read here so a purchase, the launch's
    /// read or the switch draws the rings again.
    private var stored: Int {
        let store = Store.shared
        var hasher = Hasher()
        hasher.combine(store.ready)
        hasher.combine(store.shelved)
        hasher.combine(unlocked)
        for pack in Pack.allCases { hasher.combine(store.state(pack)) }
        return hasher.finalize()
    }

    private var tier: Tier {
        start ?? focus.flatMap { level in Tier.allCases.first { $0.levels.contains { $0.id == level.id } } } ?? Tier.stored()
    }

    /// The ring in front as the menu opens: the one of the level just left (endless's; the archive's for a daily, today's
    /// or past, while the archive is open), else the tier's.
    private var opening: RingsHue {
        guard start == nil, let focus else { return .tier(tier) }
        if focus.run != nil { return .endless }
        if focus.id.hasPrefix("daily-"), focus.archived || Store.shared.ready && Archive.open { return .today }
        return .tier(tier)
    }

    var body: some View {
        let analytics = Analytics.shared
        let asking = analytics.asks && analytics.consent == .undecided
        RingsHost(state: RingsView.State(revision: revision &+ (Sync.built ? Sync.revision.count : 0), day: day ?? today, store: stored,
                                         endless: endless, type: UIContentSizeCategory(typeSize),
                                         supporter: Settings.supporterShown(bought: Store.shared.bought, on: supporter)),
                  opening: opening, onPick: onPick, onOffer: { show($0) }, onSettings: { settings = true })
            .ignoresSafeArea()
            .allowsHitTesting(card == nil && !asking)
            .accessibilityHidden(card != nil || asking)
            .overlay { cardView }
            .overlay { if asking { ConsentCard(tier: tier).transition(.opacity) } }
            .animation(.easeOut(duration: 0.25), value: asking)
            .onChange(of: card) { cameFrom = cameFrom?.kept(as: card) }
            .onChange(of: phase) { if phase == .active { today = .now } }
            .onChange(of: settings) { if !settings { unlocked = Best.unlocked } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in today = .now }
            .onGeometryChange(for: CGFloat.self) { $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom } action: {
                window = $0
            }
            .sheet(isPresented: $settings) {
                SettingsSheet(window: window, supporter: $supporter).dynamicTypeSize(typeSize)
            }
    }

    /// The pack's card over the rings, as the old menu lays it over its list.
    @ViewBuilder private var cardView: some View {
        if let card {
            let returns = cameFrom?.returns(card: card, offersComplete: Store.shared.offersComplete)
            PackCard(offer: card, clock: clock, levels: card.levels(placeholders: placeholders), scrolled: cardScroll,
                     focus: focus?.pack != nil && focus?.pack == card.pack ? focus : nil,
                     arrived: card.pack != nil && card.pack == arrived,
                     backTo: returns?.name ?? PackCard.menu,
                     onBack: { show(returns) }, onPlay: { onPick($0) }, onOffer: { next in
                         show(next)
                         cameFrom = CameFrom(back: card, card: next)
                     })
                .id(card)
                .transition(.opacity)
                .zIndex(1)
        }
    }

    private func show(_ offer: Offer?) {
        cameFrom = nil
        if offer == nil { Log.write("card closed") }
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { card = offer }
    }
}

private struct RingsHost: UIViewRepresentable {
    let state: RingsView.State
    let opening: RingsHue
    let onPick: (Level) -> Void
    let onOffer: (Offer) -> Void
    let onSettings: () -> Void

    func makeUIView(context: Context) -> RingsView {
        let view = RingsView(state: state, opening: opening)
        wire(view)
        return view
    }

    func updateUIView(_ view: RingsView, context: Context) {
        RingsCount.updates += 1
        wire(view)
        view.update(state)
    }

    private func wire(_ view: RingsView) {
        view.onPick = onPick
        view.onOffer = onOffer
        view.onSettings = onSettings
    }
}
