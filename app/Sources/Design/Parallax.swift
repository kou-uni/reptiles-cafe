import AVFoundation
import MetalKit
import SwiftUI

/// 傾けると奥行きが出る舞台（2026-12-12 本人「3匹だけが同時に動くので立体感も何もない。背景も含めて立体的に」）。
///
/// 板の深さ（Resources/Depth/stage-<時>-depth.png。1 = 壁、0 = カウンターの手前の縁。tools/stage-depth.py が書く）
/// を使い、壁ほど大きく、手前は逆向きに少しずらす。ずれ 0 の面（z0）は3匹の足もとのあたり。
/// 3匹（SwiftUI）は、足もとの深さ（StageDepth）で同じ式からずらすので、立っている面から浮かない。
/// 向きは「目の位置が動いた側へ、奥ほど大きく」（窓から箱庭をのぞく見え方）
enum Parallax {
    static let z0: CGFloat = 0.3
    /// 1度・深さ1あたりのずれ（pt）。傾きは ±11度で頭打ち（Tilt）なので、壁は最大で ±15pt ほど
    static let k = CGSize(width: 1.9, height: 1.3)

    static func shift(_ tilt: CGSize, depth: CGFloat) -> CGSize {
        let f = depth - z0
        return CGSize(width: -tilt.width * k.width * f, height: -tilt.height * k.height * f)
    }
}

/// 傾きに合わせて中身をずらす箱。傾きを読むのはこの箱だけ（毎コマ描き直すのを、ここで止める）
struct ParallaxBox<Content: View>: View {
    var depth: CGFloat
    @ViewBuilder var content: Content
    @Environment(Tilt.self) private var tilt

    var body: some View {
        let s = Parallax.shift(tilt.angle, depth: depth)
        content.offset(x: s.width, y: s.height)
    }
}

// MARK: 板（Metal）

/// 舞台の板を描く。止め絵（昼）も、動く板（夜の stage-night.mp4）も、同じ深さで1コマずつずらす。
/// 動画は AVPlayerItemVideoOutput からいまのコマを受け取り、Metal で描く（AVPlayerLayer はずらせないため）
struct ParallaxPlate: UIViewRepresentable {
    var part: DayPart
    var scenery: Scenery
    var moving: Bool
    @Environment(Tilt.self) private var tilt
    @Environment(Watch.self) private var watch

    func makeUIView(context: Context) -> PlateView { PlateView(tilt: tilt, watch: watch) }

    func updateUIView(_ v: PlateView, context: Context) { v.show(part, scenery, moving: moving) }

    static func dismantleUIView(_ v: PlateView, coordinator: ()) { v.stopVideo() }
}

final class PlateView: MTKView, MTKViewDelegate {
    private let tilt: Tilt
    private let watch: Watch
    private var queue: MTLCommandQueue?
    private var pipeline: MTLRenderPipelineState?
    private var loader: MTKTextureLoader?
    private var cache: CVMetalTextureCache?
    private var backTex: MTLTexture?        // 奥の板：部屋と接地の影（部品なし）。stage-<時>-back.jpg
    private var backDepthTex: MTLTexture?   // その深さ。stage-<時>-backdepth.png
    private var atlasTex: MTLTexture?       // 部品の層を縦に詰めた1枚（乗算済みアルファ）。stage-<時>-layers.png
    private var layers: [PlateLayer] = []   // 描く順（tools/compose-parts.py が書く stage-<時>-layers.json）
    private var frameTex: MTLTexture?
    private var frameCV: CVMetalTexture?
    private var part: DayPart?
    private var scenery: Scenery?
    private var moving = false
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var outputs: [ObjectIdentifier: AVPlayerItemVideoOutput] = [:]
    private var blur: Float = 0
    private var focus: Float = 0.5
    private var drawn: (CGSize, Float, Float, CGSize)?
    private var newFrame = false
    private var observers: [NSObjectProtocol] = []

    init(tilt: Tilt, watch: Watch) {
        self.tilt = tilt
        self.watch = watch
        let dev = MTLCreateSystemDefaultDevice()
        super.init(frame: .zero, device: dev)
        isUserInteractionEnabled = false
        colorPixelFormat = .bgra8Unorm
        framebufferOnly = true
        preferredFramesPerSecond = 60
        backgroundColor = UIColor(Palette.night)
        clearColor = MTLClearColor(red: 0.14, green: 0.09, blue: 0.06, alpha: 1)
        delegate = self
        guard let dev, let lib = PlateView.library(dev) else { return }
        queue = dev.makeCommandQueue()
        loader = MTKTextureLoader(device: dev)
        CVMetalTextureCacheCreate(nil, nil, dev, nil, &cache)
        let d = MTLRenderPipelineDescriptor()
        d.vertexFunction = lib.makeFunction(name: "plate_vertex")
        d.fragmentFunction = lib.makeFunction(name: "plate_fragment")
        d.colorAttachments[0].pixelFormat = colorPixelFormat
        pipeline = try? dev.makeRenderPipelineState(descriptor: d)
        // 裏に回ったら止め、戻ったら続きから
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isPaused = true
            self?.player?.pause()
        })
        observers.append(nc.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isPaused = false
            self?.player?.play()
        })
    }

    required init(coder: NSCoder) { fatalError() }

    /// 描き方（Metal の小さな関数）。ビルドに Metal の道具を要らないよう、起動後に1回だけ組む
    private static var built: MTLLibrary?
    static func library(_ dev: MTLDevice) -> MTLLibrary? {
        if let built { return built }
        built = try? dev.makeLibrary(source: plateShader, options: nil)
        return built
    }

    deinit { for o in observers { NotificationCenter.default.removeObserver(o) } }

    /// 部品の層の絵を、乗算済みアルファで読む（ぼかし・縮小で縁が黒くにじまないように）。ミップマップも作る
    private func premultiplied(_ name: String) -> MTLTexture? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"),
              let cg = UIImage(contentsOfFile: url.path)?.cgImage, let device, let queue else { return nil }
        let w = cg.width, h = cg.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: w, height: h, mipmapped: true)
        d.usage = .shaderRead
        guard let t = device.makeTexture(descriptor: d) else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: px, bytesPerRow: w * 4)
        if let cb = queue.makeCommandBuffer(), let blit = cb.makeBlitCommandEncoder() {
            blit.generateMipmaps(for: t)
            blit.endEncoding()
            cb.commit()
        }
        return t
    }

    func show(_ p: DayPart, _ s: Scenery, moving m: Bool) {
        guard p != part || s != scenery || m != moving else { return }
        part = p
        scenery = s
        moving = m
        let name = p == .night ? "stage-night" : "stage-day"
        if let url = Bundle.main.url(forResource: "\(s.plate(p))-back", withExtension: "jpg") {
            backTex = try? loader?.newTexture(URL: url, options: [.SRGB: false, .textureStorageMode: MTLStorageMode.private.rawValue,
                                                                 .allocateMipmaps: true, .generateMipmaps: true])
        }
        atlasTex = premultiplied("\(name)-layers")
        layers = (Bundle.main.url(forResource: "\(name)-layers", withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode([LayerRow].self, from: $0) } ?? []).map(\.gpu)
        if let url = Bundle.main.url(forResource: "\(name)-backdepth", withExtension: "png") {
            backDepthTex = try? loader?.newTexture(URL: url, options: [.SRGB: false])
        }
        stopVideo()
        if m, let video = Stage.video(p), let url = Bundle.main.url(forResource: video, withExtension: "mp4") {
            let q = AVQueuePlayer()
            q.isMuted = true
            q.preventsDisplaySleepDuringVideoPlayback = false
            looper = AVPlayerLooper(player: q, templateItem: AVPlayerItem(url: url))
            player = q
            q.play()
        }
        drawn = nil
    }

    func stopVideo() {
        player?.pause()
        player = nil
        looper = nil
        outputs = [:]
        frameTex = nil
        frameCV = nil
    }

    /// 次に流れるコマにも出口をつける（ループは同じ動画の写しを順に並べるので、写しごとに要る）
    private func attachOutputs() {
        guard let player else { return }
        for item in player.items() where outputs[ObjectIdentifier(item)] == nil {
            let out = AVPlayerItemVideoOutput(pixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferMetalCompatibilityKey as String: true])
            item.add(out)
            outputs[ObjectIdentifier(item)] = out
        }
        if outputs.count > 6 {
            let live = Set(player.items().map(ObjectIdentifier.init))
            outputs = outputs.filter { live.contains($0.key) }
        }
    }

    private func pullFrame() {
        guard let player, let item = player.currentItem, let cache else { return }
        attachOutputs()
        guard let out = outputs[ObjectIdentifier(item)] else { return }
        let t = out.itemTime(forHostTime: CACurrentMediaTime())
        guard out.hasNewPixelBuffer(forItemTime: t),
              let pb = out.copyPixelBuffer(forItemTime: t, itemTimeForDisplay: nil) else { return }
        var cv: CVMetalTexture?
        CVMetalTextureCacheCreateTextureFromImage(nil, cache, pb, nil, .bgra8Unorm,
                                                  CVPixelBufferGetWidth(pb), CVPixelBufferGetHeight(pb), 0, &cv)
        if let cv, let tex = CVMetalTextureGetTexture(cv) {
            frameCV = cv
            frameTex = tex
            newFrame = true
            frameNo &+= 1
        }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { drawn = nil }

    /// ぼかすときだけ、動画のコマを段（ミップマップ）つきの板へ写す。ぼけは粗い段から拾う
    private var mipTex: MTLTexture?
    private var frameNo = 0, mipNo = -1
    private func mipped(_ src: MTLTexture, _ cb: MTLCommandBuffer) -> MTLTexture {
        if mipTex?.width != src.width || mipTex?.height != src.height {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: src.pixelFormat, width: src.width, height: src.height, mipmapped: true)
            d.usage = .shaderRead
            d.storageMode = .private
            mipTex = device?.makeTexture(descriptor: d)
            mipNo = -1
        }
        guard let m = mipTex else { return src }
        if mipNo != frameNo, let blit = cb.makeBlitCommandEncoder() {
            blit.copy(from: src, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(),
                      sourceSize: MTLSize(width: src.width, height: src.height, depth: 1),
                      to: m, destinationSlice: 0, destinationLevel: 0, destinationOrigin: MTLOrigin())
            blit.generateMipmaps(for: m)
            blit.endEncoding()
            mipNo = frameNo
        }
        return m
    }

    func draw(in view: MTKView) {
        pullFrame()
        // みまもりのぼけは、ここでなめらかに追う（SwiftUI の動きの外にいるため）
        blur += (watch.blur - blur) * 0.06
        focus += (watch.focusDepth - focus) * 0.08
        let t = tilt.angle
        let state = (t, blur, focus, bounds.size)
        if !newFrame, let d = drawn, d.0 == state.0, abs(d.1 - state.1) < 0.002, abs(d.2 - state.2) < 0.002, d.3 == state.3 { return }
        guard var src = frameTex ?? backTex, let backDepthTex, let atlasTex, let pipeline, let queue,
              let rpd = currentRenderPassDescriptor, let drawable = currentDrawable,
              let cb = queue.makeCommandBuffer(), bounds.width > 0 else { return }
        if blur > 0.001, frameTex != nil { src = mipped(src, cb) }
        guard let enc = cb.makeRenderCommandEncoder(descriptor: rpd) else { return }
        let plate = Stage.plate(in: bounds.size)
        var u = PlateUniforms(
            origin: SIMD2(Float(plate.minX / bounds.width), Float(plate.minY / bounds.height)),
            size: SIMD2(Float(plate.width / bounds.width), Float(plate.height / bounds.height)),
            shift: SIMD2(Float(-t.width * Parallax.k.width / plate.width), Float(-t.height * Parallax.k.height / plate.height)),
            z0: Float(Parallax.z0), blur: blur, focus: focus, aspect: Float(plate.width / plate.height))
        enc.setRenderPipelineState(pipeline)
        enc.setFragmentTexture(src, index: 0)
        enc.setFragmentTexture(backDepthTex, index: 1)
        enc.setFragmentTexture(atlasTex, index: 2)
        var rows = layers.isEmpty ? [PlateLayer(plate: .zero, atlas: .zero, info: .zero)] : layers
        var n = UInt32(layers.count)
        enc.setFragmentBytes(&rows, length: MemoryLayout<PlateLayer>.stride * rows.count, index: 1)
        enc.setFragmentBytes(&n, length: MemoryLayout<UInt32>.stride, index: 2)
        enc.setFragmentBytes(&u, length: MemoryLayout<PlateUniforms>.stride, index: 0)
        enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        enc.endEncoding()
        let keep = frameCV
        cb.addCompletedHandler { _ in _ = keep }   // 描き終わるまでコマを手放さない
        cb.present(drawable)
        cb.commit()
        drawn = state
        newFrame = false
    }
}

private struct PlateLayer {
    var plate: SIMD4<Float>
    var atlas: SIMD4<Float>
    var info: SIMD4<Float>
}

/// stage-<時>-layers.json の1行
private struct LayerRow: Decodable {
    var depth: Float
    var plate: [Float]
    var atlas: [Float]
    var gpu: PlateLayer {
        PlateLayer(plate: SIMD4(plate[0], plate[1], plate[2], plate[3]), atlas: SIMD4(atlas[0], atlas[1], atlas[2], atlas[3]),
                   info: SIMD4(depth, 0, 0, 0))
    }
}

private struct PlateUniforms {
    var origin: SIMD2<Float>
    var size: SIMD2<Float>
    var shift: SIMD2<Float>
    var z0: Float
    var blur: Float
    var focus: Float
    var aspect: Float
}

// MARK: みまもり

/// しばらく触らないと、3匹のうち1匹にゆっくり寄っていく（2026-12-12 本人「スクリーンセーバみたいに」）。
/// 寄りきったら一瞬暗転して、その子の観察動画（watch-<種>-<awake|sleep>.mp4）へ。動画がまだ無い子・
/// 寒い／暑いとき（いまの様子を隠さない）は、舞台に寄ったまま見せる。タップで引いて、いつもの なかま に戻る
@Observable final class Watch {
    enum Phase { case off, zoom, film }

    var phase: Phase = .off
    /// 寄る先。引いている間も同じ子を指したまま（引く動きの中心がずれないように）
    var who: Species = .bearded
    /// 寄り具合 0〜1（SwiftUI の動きで変える）
    var progress: CGFloat = 0
    /// 板のぼけ 0〜1 と、ぼかさない深さ（PlateView がなめらかに追う）
    var blur: Float = 0
    var focusDepth: Float = 0.5
    var film: String?
    var dark = false
    var lastTouch = Date()
    var cycle = 0

    static let idle: TimeInterval = 60   // 12/14 本人「近づくのは60秒放置していたら」（20→60）
    static let stay: TimeInterval = 40
    static let zoom: CGFloat = 2.3

    var on: Bool { phase != .off }

    static func filmName(_ sp: Species, sleeping: Bool) -> String? {
        let n = "watch-\(sp.rawValue)-\(sleeping ? "sleep" : "awake")"
        #if DEBUG
        if let f = UserDefaults.standard.string(forKey: "watchfilm") { return f }   // 試し：-watchfilm stage-night
        #endif
        return Bundle.main.url(forResource: n, withExtension: "mp4") == nil ? nil : n
    }

    /// 寄る。動画があれば、寄りきったところで暗転して動画へ
    @MainActor func begin(_ sp: Species, film name: String?, night: Bool) async {
        who = sp
        focusDepth = Float(StageDepth.foot(sp, night: night))
        phase = .zoom
        blur = 1
        withAnimation(.easeInOut(duration: 2.2)) { progress = 1 }
        try? await Task.sleep(for: .seconds(1.9))
        guard phase == .zoom, let name else { return }
        withAnimation(.easeIn(duration: 0.35)) { dark = true }
        try? await Task.sleep(for: .seconds(0.4))
        guard phase == .zoom else { return }
        film = name
        phase = .film
        withAnimation(.easeOut(duration: 0.8)) { dark = false }
    }

    /// 次の子へ。動画どうしは暗転でつなぎ、舞台に寄っているときは、店の中をゆっくり横切って次の子へ
    @MainActor func next(_ sp: Species, film name: String?, night: Bool) async {
        if film != nil || name != nil {
            withAnimation(.easeIn(duration: 0.5)) { dark = true }
            try? await Task.sleep(for: .seconds(0.55))
            guard on else { return }
            who = sp
            focusDepth = Float(StageDepth.foot(sp, night: night))
            film = name
            phase = name == nil ? .zoom : .film
            withAnimation(.easeOut(duration: 0.8)) { dark = false }
        } else {
            focusDepth = Float(StageDepth.foot(sp, night: night))
            withAnimation(.easeInOut(duration: 2.6)) { who = sp }
        }
    }

    /// 起こす。動画なら暗転して舞台へ戻し、寄った所から引いていく
    @MainActor func wake() async {
        lastTouch = .now
        guard on else { return }
        let hadFilm = film != nil
        phase = .off
        if hadFilm {
            withAnimation(.easeIn(duration: 0.18)) { dark = true }
            try? await Task.sleep(for: .seconds(0.2))
            film = nil
            withAnimation(.easeOut(duration: 0.45)) { dark = false }
        }
        blur = 0
        withAnimation(.spring(duration: 0.95, bounce: 0)) { progress = 0 }
    }
}

/// 寄る先の点（画面の座標）：その子の体のまんなか
extension Stage {
    static func center(_ sp: Species, in screen: CGSize) -> CGPoint {
        let r = plate(in: screen)
        let s = spot(sp)
        return CGPoint(x: r.minX + r.width * s.x, y: r.minY + r.height * (s.foot - s.height * 0.45))
    }
}

/// みまもりのカメラ。寄る先を中心に拡大しながら、その点を画面のまんなかへ運ぶ。
/// 板（GameGround）と3匹（CafeStage）の両方に同じものを掛けるので、寄っても足もとがずれない。
/// frame はこの面の画面上の矩形（寄る先を、この面の中の点へ直すため）
/// 寄る先と寄り具合。Watch から読むのは HomeView の body だけにして、ここから環境で板と3匹へ配る。
/// 板と3匹がそれぞれ Watch を見張ると、寄るときは両方動くのに、引くときは後から読んだ側が t=1 のまま
/// 呼び直されず、寄ったまま止まった（2026-12-12 実測：ログで片方だけ t=0 が来ない。どちらが止まるかは読む順で入れ替わった）
struct WatchCam: Equatable {
    var who: Species = .bearded
    var t: CGFloat = 0
}

extension EnvironmentValues {
    @Entry var watchCam = WatchCam()
}

struct WatchCamera: ViewModifier {
    var frame: CGRect
    @Environment(\.watchCam) private var cam

    func body(content: Content) -> some View {
        let screen = UIScreen.main.bounds.size
        let p = Stage.center(cam.who, in: screen)
        let c = Watch.aim(p, in: screen)
        let t = cam.t
        let z = 1 + (Watch.zoom - 1) * t
        let anchor = UnitPoint(x: (p.x - frame.minX) / max(frame.width, 1), y: (p.y - frame.minY) / max(frame.height, 1))
        content
            .scaleEffect(z, anchor: anchor)
            .offset(x: (c.x - p.x) * t, y: (c.y - p.y) * t)
    }
}

extension Watch {
    /// 寄りきったとき、その子を置く画面の点。まんなかに近いほどよいが、板の外（画面の外の黒・白）が
    /// 見えない範囲に限る。両端で満たせば途中（拡大と移動を同じ曲線で動かす）でも満たす
    static func aim(_ p: CGPoint, in s: CGSize) -> CGPoint {
        let want = CGPoint(x: s.width / 2, y: s.height * 0.46)
        return CGPoint(x: min(max(want.x, s.width - (s.width - p.x) * zoom), p.x * zoom),
                       y: min(max(want.y, s.height - (s.height - p.y) * zoom), p.y * zoom))
    }
}

/// どこを触っても「触った」と分かる見張り。窓に1つだけ付ける（ボタンやスクロールの邪魔はしない）
struct TouchSpy: UIViewRepresentable {
    var touched: () -> Void

    func makeUIView(context: Context) -> SpyView { SpyView(touched: touched) }
    func updateUIView(_ v: SpyView, context: Context) { v.touched = touched }

    final class SpyView: UIView {
        var touched: () -> Void
        private weak var attached: UIWindow?
        private let spy = Spy()

        init(touched: @escaping () -> Void) {
            self.touched = touched
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            spy.onTouch = { [weak self] in self?.touched() }
        }
        required init?(coder: NSCoder) { fatalError() }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let w = window, w !== attached else { return }
            attached?.removeGestureRecognizer(spy)
            w.addGestureRecognizer(spy)
            attached = w
        }
    }

    final class Spy: UIGestureRecognizer, UIGestureRecognizerDelegate {
        var onTouch: () -> Void = {}
        init() {
            super.init(target: nil, action: nil)
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            delegate = self
        }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            onTouch()
            state = .failed
        }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }
    }
}

/// 観察動画。画面いっぱいに流し、傾きで少しだけ揺らす。下に名前と様子、最初の数秒だけ「タップでもどる」
struct WatchFilm: View {
    var name: String
    var animal: Animal
    var sleeping: Bool
    @Environment(Tilt.self) private var tilt
    @State private var hint = true

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.black
            LoopVideo(name: name)
                .scaleEffect(1.05)
                .offset(x: -tilt.angle.width * 0.6, y: -tilt.angle.height * 0.4)
            LinearGradient(colors: [.black.opacity(0), .black.opacity(0.45)], startPoint: .center, endPoint: .bottom)
                .allowsHitTesting(false)
            VStack(alignment: .leading, spacing: 4) {
                Text(sleeping ? "おやすみ中" : "おきてる")
                    .font(Fonts.label(12, .medium)).tracking(2)
                    .foregroundStyle(.white.opacity(0.75))
                Text(animal.name)
                    .font(Fonts.mincho(30))
                    .foregroundStyle(.white)
                if hint {
                    Text("タップで もどる")
                        .font(Fonts.label(11, .medium))
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.top, 6)
                        .transition(.opacity)
                }
            }
            .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
            .padding(.horizontal, 28)
            .padding(.bottom, 56)
        }
        .ignoresSafeArea()
        .task {
            try? await Task.sleep(for: .seconds(4))
            withAnimation(.easeOut(duration: 0.8)) { hint = false }
        }
    }
}

/// 板をずらして描く関数（Metal Shading Language）
private let plateShader = #"""
#include <metal_stdlib>
using namespace metal;

// 舞台の板を、深さに合わせてずらして描く（Parallax.swift の PlateView）。
// 深さ d の物は、傾きに合わせて shift × (d − z0) だけずれて見える。部屋（奥の板）は深さが場所で変わるので、
// 画面の点 p に来る板の点 q を q = p − shift × (深さ(q) − z0) の繰り返しで探す。部品は1枚ずつ平らな深さなので、丸ごとずらす

struct PlateIn { float4 pos [[position]]; float2 uv; };

struct PlateU {
    float2 origin;   // 板の左上（画面の 0〜1）
    float2 size;     // 板の幅・高さ（画面の 0〜1）
    float2 shift;    // 深さ1あたりのずれ（板の 0〜1）
    float z0;        // ずれ 0 の深さ（3匹の足もとあたり）
    float blur;      // みまもりのぼけ（0〜1）
    float focus;     // ぼかさない深さ
    float aspect;    // 板の幅 ÷ 高さ
};

// 部品の層 1枚：板の中の位置（x, y, 幅, 高さ。板の 0〜1）、atlas の中の位置、深さ（info.x）
struct PlateLayer { float4 plate; float4 atlas; float4 info; };

// ぼけ。ピントの外ほど大きく、粗い段（ミップマップ）から2つの輪で拾う（点を増やさずに二重写りにならない）。
// rad は半径（その絵の 0〜1）、pxr は横の半径を画素で数えたもの。box の外は拾わない（隣の部品を拾わない）
static half4 soft(texture2d<half> t, float2 c, float2 rad, float pxr, float4 box) {
    constexpr sampler lin(filter::linear, address::clamp_to_edge);
    constexpr sampler mip(filter::linear, mip_filter::linear, address::clamp_to_edge);
    if (rad.x < 0.00002) return t.sample(lin, c);
    float lod = max(log2(pxr * 0.5), 0.0);
    half4 acc = t.sample(mip, clamp(c, box.xy, box.zw), level(lod));
    for (int i = 0; i < 12; i++) {
        float a = float(i) * 0.5236 + 0.26;
        float k = (i % 2 == 0 ? 0.5 : 1.0);
        acc += t.sample(mip, clamp(c + float2(cos(a), sin(a)) * rad * k, box.xy, box.zw), level(lod));
    }
    return acc / 13.0h;
}

vertex PlateIn plate_vertex(uint vid [[vertex_id]]) {
    float2 p = float2((vid << 1) & 2, vid & 2);
    PlateIn o;
    o.pos = float4(p.x * 2 - 1, 1 - p.y * 2, 0, 1);
    o.uv = p;
    return o;
}

fragment half4 plate_fragment(PlateIn in [[stage_in]],
                              texture2d<half> back [[texture(0)]],
                              texture2d<half> backDepth [[texture(1)]],
                              texture2d<half> atlas [[texture(2)]],
                              constant PlateU &u [[buffer(0)]],
                              constant PlateLayer *L [[buffer(1)]],
                              constant uint &n [[buffer(2)]]) {
    constexpr sampler lin(filter::linear, address::clamp_to_edge);
    float2 p = (in.uv - u.origin) / u.size;
    // 部屋（窓の外・壁・カウンター）：部品の無い奥の板を、その深さで引く
    float2 q = p;
    for (int i = 0; i < 4; i++) {
        float d = backDepth.sample(lin, q).r;
        q = p - u.shift * (d - u.z0);
    }
    float r0 = 0.02 * u.blur * smoothstep(0.06, 0.45, abs(float(backDepth.sample(lin, q).r) - u.focus));
    half4 c = soft(back, q, float2(r0, r0 * u.aspect), r0 * float(back.get_width()), float4(0, 0, 1, 1));
    // 部品：1枚ずつ平らな深さなので、そのぶん丸ごとずらして、描いた順に重ねる（後ろの部品が、前の部品の陰からそのまま出てくる）
    for (uint i = 0; i < n; i++) {
        float2 t = (p - u.shift * (L[i].info.x - u.z0) - L[i].plate.xy) / L[i].plate.zw;
        if (any(t < 0.0) || any(t > 1.0)) continue;
        float2 a = L[i].atlas.xy + t * L[i].atlas.zw;
        float r = 0.02 * u.blur * smoothstep(0.06, 0.45, abs(L[i].info.x - u.focus));
        float2 sc = L[i].atlas.zw / L[i].plate.zw;
        half4 s = soft(atlas, a, float2(r, r * u.aspect) * sc, r * float(atlas.get_width()) * L[i].atlas.z / L[i].plate.z,
                       float4(L[i].atlas.xy, L[i].atlas.xy + L[i].atlas.zw));
        c.rgb = s.rgb + c.rgb * (1.0h - s.a);   // atlas は乗算済みのアルファ
    }
    return half4(c.rgb, 1.0h);
}
"""#

