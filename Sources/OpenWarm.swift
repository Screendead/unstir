// Copyright © 2026 Jack Lusher. All rights reserved.

import SwiftUI

/// What a launch's first level open would otherwise pay for on the tap, done once as the menu's art first lands:
/// the level screen's first SwiftUI build (the runtime resolving its view types, SwiftUI reading their fields), which
/// only the main thread can do, and, off it, the glass's shaders compiled and the stored map's Metal device and
/// pipeline made. The level screen is drawn once by an `ImageRenderer` at a point a pixel, on a game that stores
/// nothing, its appear handler held off (`drawing`), then let go: a hosting controller never put in a window stops at
/// the level's GeometryReader and left most of the cost on the tap. Once a process: the root builds the menu
/// again on each return from a level.
/// UNSTIR_OPENWARM=0 leaves it out, for `OpenProbe`'s before and after.
@MainActor enum OpenWarm {
    private static var done = false
    /// The level screen is being drawn off screen: its appear handler does nothing.
    private(set) static var drawing = false

    static func run() {
        guard !done else { return }
        done = true
        #if PROBES || DEBUG
        guard ProcessInfo.processInfo.environment["UNSTIR_OPENWARM"] != "0" else { return }
        #endif
        Task.detached(priority: .utility) { StirMap.warm() }
        if #available(iOS 18, *) { Task { await compile() } }
        let start = CACurrentMediaTime()
        let level = Level.plughole[0]
        let game = Game(level: level, storesProgress: false, storesResume: false)
        let view = LevelView(level: level, harness: nil, resumed: game, onExit: { _ in }, onNext: { _ in }, onLook: { _ in },
                             onOffer: { _ in })
            .buttonStyle(Sounding())
        let size = UIScreen.main.bounds.size
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 1
        drawing = true
        _ = renderer.cgImage
        drawing = false
        Log.write("open warm: level screen built in \(Int(((CACurrentMediaTime() - start) * 1000).rounded())) ms on the main thread")
    }

    /// Each stitchable the glass and its pictures draw with, compiled for its use. A compile that fails costs only
    /// what the first open paid before.
    @available(iOS 18, *)
    private static func compile() async {
        let start = CACurrentMediaTime()
        let tank = TankShader(centre: CGPoint(x: 100, y: 100), radius: 100, twists: [0, 0, 0, 0], fourTaps: 30, scale: 3)
        var shaders: [(Shader, Shader.UsageType)] = [(tank.shader, .layerEffect)]
        if let mode = StirMap.mode {
            var mapped = tank
            let pixel = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }
            mapped.mapped = .init(image: Image(uiImage: pixel), kept: 0, rest: 0, quant: 1, mode: mode)
            shaders.append((mapped.shader, .layerEffect))
        }
        shaders.append((ShaderLibrary.murk(.float2(100, 100), .float(100), .floatArray([0, 0, 0, 0]), .float(3)), .layerEffect))
        for picture in Picture.allCases where picture.isLive {
            guard let data = picture.data(seed: 3, clock: 0) else { continue }
            let shader = ShaderFunction(library: .default, name: "\(picture)")(.float(100), .float(0.01), .floatArray(data), .float(0))
            shaders.append((shader, .shapeStyle))
        }
        var failed = 0
        for (shader, use) in shaders {
            do { try await shader.compile(as: use) } catch { failed += 1 }
        }
        Log.write("open warm: \(shaders.count - failed) of \(shaders.count) shaders compiled in "
                  + "\(Int(((CACurrentMediaTime() - start) * 1000).rounded())) ms")
    }
}
