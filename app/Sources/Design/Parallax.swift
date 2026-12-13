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
    var moving: Bool
    @Environment(Tilt.self) private var tilt
    @Environment(Watch.self) private var watch

    func makeUIView(context: Context) -> PlateView { PlateView(tilt: tilt, watch: watch) }

    func updateUIView(_ v: PlateView, context: Context) { v.show(part, moving: moving) }

    static func dismantleUIView(_ v: PlateView, coordinator: ()) { v.stopVideo() }
}

final class PlateView: MTKView, MTKViewDelegate {
    private let tilt: Tilt
    private let watch: Watch
    private var queue: MTLCommandQueue?
    private var pipeline: MTLRenderPipelineState?
    private var loader: MTKTextureLoader?
    private var cache: CVMetalTextureCache?
    private var still: MTLTexture?
    private var depthTex: MTLTexture?
    private var backTex: MTLTexture?        // 奥の板（部品なし）。部品がずれて後ろが見えた所を、これで埋める
    private var backDepthTex: MTLTexture?
    private var frameTex: MTLTexture?
    private var frameCV: CVMetalTexture?
    private var part: DayPart?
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

    func show(_ p: DayPart, moving m: Bool) {
        guard p != part || m != moving else { return }
        part = p
        moving = m
        let name = p == .night ? "stage-night" : "stage-day"
        if let ui = Stage.image(p), let cg = ui.cgImage {
            still = try? loader?.newTexture(cgImage: cg, options: [.SRGB: false, .textureStorageMode: MTLStorageMode.private.rawValue,
                                                                  .allocateMipmaps: true, .generateMipmaps: true])
        }
        if let url = Bundle.main.url(forResource: "\(name)-depth", withExtension: "png") {
            depthTex = try? loader?.newTexture(URL: url, options: [.SRGB: false])
        }
        if let url = Bundle.main.url(forResource: "\(name)-back", withExtension: "jpg") {
            backTex = try? loader?.newTexture(URL: url, options: [.SRGB: false])
        }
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
        guard var src = frameTex ?? still, let depthTex, let pipeline, let queue,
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
        enc.setFragmentTexture(depthTex, index: 1)
        enc.setFragmentTexture(backTex ?? src, index: 2)
        enc.setFragmentTexture(backDepthTex ?? depthTex, index: 3)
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

    static let idle: TimeInterval = 20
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
// 板の各点 q は、傾きに合わせて shift × (深さ − z0) だけずれて見える。画面の点 p に来る板の点 q を、
// q = p − shift × (深さ(q) − z0) の繰り返しで探す（ずれは小さいので数回で落ち着く）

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

vertex PlateIn plate_vertex(uint vid [[vertex_id]]) {
    float2 p = float2((vid << 1) & 2, vid & 2);
    PlateIn o;
    o.pos = float4(p.x * 2 - 1, 1 - p.y * 2, 0, 1);
    o.uv = p;
    return o;
}

fragment half4 plate_fragment(PlateIn in [[stage_in]],
                              texture2d<half> color [[texture(0)]],
                              texture2d<half> depth [[texture(1)]],
                              texture2d<half> back [[texture(2)]],
                              texture2d<half> backDepth [[texture(3)]],
                              constant PlateU &u [[buffer(0)]]) {
    constexpr sampler lin(filter::linear, address::clamp_to_edge);
    float2 p = (in.uv - u.origin) / u.size;
    float2 q = p;
    for (int i = 0; i < 6; i++) {
        float d = depth.sample(lin, q).r;
        q = p - u.shift * (d - u.z0);
    }
    // 部品（ランプ・コード・枝・台…）の上に着地し、繰り返しが落ち着いたときだけ、その色を使う。
    // それ以外は、部品の無い奥の板を、奥の深さで同じように引く（細いものの二重写りと、直線の曲がりを出さない）
    float dq = depth.sample(lin, q).r;
    float gap = length(q - (p - u.shift * (dq - u.z0))) / max(length(u.shift), 1e-5);
    // 深さの絵は1画素太らせてあるので、物の脇の窓枠まで物と一緒に動いてしまう。奥の板と色が同じ所は部品ではない
    half4 c = color.sample(lin, q);
    half3 dc = abs(c.rgb - back.sample(lin, q).rgb);
    bool prop = (float(backDepth.sample(lin, q).r) - dq) > 0.02 && gap < 0.02 && max(dc.r, max(dc.g, dc.b)) > 0.035h;
    if (!prop) {
        float2 b = p;
        for (int i = 0; i < 4; i++) {
            float d = backDepth.sample(lin, b).r;
            b = p - u.shift * (d - u.z0);
        }
        c = back.sample(lin, b);
        q = b;
    }
    if (u.blur > 0.001) {
        // ピントの外ほど大きくぼかす。足もとの深さの近くはぼかさない（その子の乗っている岩・枝まで見える）。
        // 粗い段（ミップマップ）から2つの輪で拾うので、点を増やさずに二重写りにならない
        float d = depth.sample(lin, q).r;
        float amt = u.blur * smoothstep(0.06, 0.45, abs(d - u.focus));
        if (amt > 0.001) {
            constexpr sampler mip(filter::linear, mip_filter::linear, address::clamp_to_edge);
            float r = amt * 0.02;                                  // 板の幅に対する半径
            float lod = max(log2(r * float(color.get_width()) * 0.5), 0.0);
            half4 acc = color.sample(mip, q, level(lod));
            for (int i = 0; i < 12; i++) {
                float a = float(i) * 0.5236 + 0.26;
                float k = (i % 2 == 0 ? 0.5 : 1.0) * r;
                acc += color.sample(mip, q + float2(cos(a), sin(a) * u.aspect) * k, level(lod));
            }
            c = acc / 13.0h;
        }
    }
    return half4(c.rgb, 1.0h);
}
"""#
