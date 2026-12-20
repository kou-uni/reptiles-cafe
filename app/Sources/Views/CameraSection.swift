import SwiftUI

/// カメラの窓。開いたら映る（ボタンを押させない）。見えている1台だけを流し、裏に回ったら切る
struct CameraSection: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var current: Int?
    @State private var streams: [Int: MJPEGStream] = [:]
    @State private var full: CameraInfo?
    @State private var wide: CameraInfo?
    @AppStorage(CamView.key) private var mode = CamView.virtual.rawValue

    var body: some View {
        let cams = store.cameras
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                // 見出しはページの「みまもる」が言う。左は見え方（背景を差し替えられるカメラだけ）
                if activeInfo?.scene == true { ViewSwitch(mode: $mode) }
                Spacer()
                if cams.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(cams) { c in
                            Button {
                                withAnimation(.snappy) { current = c.id }
                            } label: {
                                Text(c.label)
                                    .font(Fonts.maru(12))
                                    .foregroundStyle(active == c.id ? Palette.paper : Palette.ink)
                                    .padding(.horizontal, 11).padding(.vertical, 6)
                                    .background(active == c.id ? Palette.ink : .clear, in: Capsule())
                            }
                            .buttonStyle(SquishStyle())
                        }
                    }
                    .padding(3)
                    .glass(radius: 18)
                }
            }
            if cams.isEmpty {
                CagePlaceholder(species: .leopard, line: store.failing ? "Mac に とどかない" : "カメラが まだ ない")
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            } else {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 12) {
                        ForEach(Array(cams.enumerated()), id: \.element.id) { i, c in
                            CameraWindow(info: c, index: i, stream: streams[c.id], demo: store.demo, web: web(c))
                                .overlay(alignment: .topTrailing) {
                                    Button { wide = c } label: {
                                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                                            .font(.system(size: 14, weight: .bold)).foregroundStyle(Palette.ink)
                                            .frame(width: 36, height: 36).glassCircle()
                                    }
                                    .buttonStyle(SquishStyle())
                                    .padding(10)
                                    .accessibilityLabel("横の全画面で見る")
                                }
                                .containerRelativeFrame(.horizontal)
                                .onTapGesture { if virtual(c) { wide = c } else { full = c } }   // バーチャルは寄れないので横の全画面へ
                                .id(c.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollPosition(id: $current)
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
                .noSwipeZone(cams.count > 1)   // カメラをめくる横はらいと、部屋を移る横はらいがぶつからないように
                .fullScreenCover(item: $wide) { c in
                    CageWide(info: c, stream: streams[c.id], index: cams.firstIndex(of: c) ?? 0, demo: store.demo,
                             web: { lite in store.liveURL(c.id, lite: lite, whole: true) })
                }
            }
            Text(caption).font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
        }
        .onAppear {
            sync()
            UIDevice.current.beginGeneratingDeviceOrientationNotifications()
            Metered.warm()
        }
        // 横に倒したら、いま見ているカメラを横の全画面で（ケージの代わりに眺める）
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            guard UIDevice.current.orientation.isLandscape, scenePhase == .active, full == nil, wide == nil,
                  let c = activeInfo else { return }
            wide = c
        }
        #if DEBUG
        .task {
            if ProcessInfo.processInfo.arguments.contains("-camzoom") {
                try? await Task.sleep(for: .milliseconds(500))
                full = store.cameras.first
            }
            if ProcessInfo.processInfo.arguments.contains("-wide") {   // 横の全画面を開いた所（カメラの一覧が届くのを待つ）
                for _ in 0..<20 where store.cameras.isEmpty { try? await Task.sleep(for: .milliseconds(250)) }
                try? await Task.sleep(for: .milliseconds(800))
                wide = store.cameras.first { $0.scene == true } ?? store.cameras.first
            }
        }
        #endif
        .onDisappear {
            stopAll()
            UIDevice.current.endGeneratingDeviceOrientationNotifications()
        }
        .onChange(of: current) { sync() }
        .onChange(of: mode) { sync() }
        .onChange(of: wide) { sync() }
        .onChange(of: scenePhase) { sync() }
        .onChange(of: cams.map(\.id)) { sync() }
        .onChange(of: store.server) { stopAll(); sync() }
        .fullScreenCover(item: $full) { c in
            CameraFull(info: c, stream: streams[c.id], index: cams.firstIndex(of: c) ?? 0, demo: store.demo,
                       url: store.camURL(c.id))
        }
    }

    private var active: Int? { current ?? store.cameras.first?.id }
    private var activeInfo: CameraInfo? { store.cameras.first { $0.id == active } ?? store.cameras.first }

    /// バーチャル（背景を差し替えたケージ）で見るカメラか
    private func virtual(_ c: CameraInfo) -> Bool { c.scene == true && mode == CamView.virtual.rawValue }

    /// 窓に映すバーチャルケージ。見えている1台だけ、表に出ている間だけ。横の全画面や大きく見ている間は、そちらが流す
    private func web(_ c: CameraInfo) -> URL? {
        guard virtual(c), !store.demo, c.id == active, scenePhase == .active, full == nil, wide == nil else { return nil }
        return store.liveURL(c.id, lite: true)
    }

    private var caption: String {
        let night = DayPart() == .night
        if let c = activeInfo, virtual(c) {
            return night ? "暗くて色が消えると、そのままの映像に戻ります。タップか横に倒すと全画面"
                         : "まわりを写真の景色に替えています。タップか横に倒すと全画面"
        }
        return night ? "夜は部屋が暗いので、うすくしか映りません。タップで大きく" : "タップで大きく。指で広げると寄れます"
    }

    /// 見えている1台だけ流す。アプリが裏に回ったら全部切る（母艦はカメラを数秒で止める）
    private func sync() {
        #if DEBUG
        // 見た目の確認用：実際の映像を使わず、縦横比だけ同じ無地の絵を入れる（-frames / -frames43）
        let args = ProcessInfo.processInfo.arguments
        if store.demo, args.contains("-frames") || args.contains("-frames43") {
            for (i, c) in store.cameras.enumerated() where streams[c.id] == nil {
                let s = MJPEGStream()
                let wide = i == 0 && !args.contains("-frames43")   // -frames43 は全部 4:3（スタックチャンと同じ）
                s.image = Self.testCard(wide ? CGSize(width: 960, height: 540) : CGSize(width: 320, height: 240))
                s.phase = .live
                streams[c.id] = s
            }
            return
        }
        #endif
        guard !store.demo else { return }
        for c in store.cameras where streams[c.id] == nil { streams[c.id] = MJPEGStream() }
        for (id, s) in streams {
            // バーチャルで見ているカメラは、ページ（/live）が自分で流す。二重に流さない
            let page = store.cameras.first { $0.id == id }.map(virtual) ?? false
            if scenePhase == .active, id == active, !page, let url = store.camURL(id) {
                s.start(url)
            } else {
                s.stop()
            }
        }
    }

    private func stopAll() { streams.values.forEach { $0.stop() } }

    #if DEBUG
    /// 縦横比を見るための無地＋枠線の絵
    static func testCard(_ size: CGSize) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor(red: 0.55, green: 0.62, blue: 0.5, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor.white.setStroke()
            ctx.cgContext.setLineWidth(max(2, size.width / 80))
            ctx.cgContext.stroke(CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2))
            ctx.cgContext.move(to: .zero); ctx.cgContext.addLine(to: CGPoint(x: size.width, y: size.height))
            ctx.cgContext.move(to: CGPoint(x: size.width, y: 0)); ctx.cgContext.addLine(to: CGPoint(x: 0, y: size.height))
            ctx.cgContext.strokePath()
        }
    }
    #endif
}

struct SectionTitle: View {
    var text: String
    var body: some View {
        Text(text).font(Fonts.maru(17)).foregroundStyle(Palette.ink)
    }
}

/// 1台分の窓
struct CameraWindow: View {
    var info: CameraInfo
    var index: Int
    var stream: MJPEGStream?
    var demo: Bool
    var corner: CGFloat = 24
    var badge = true
    /// バーチャルケージ（母艦の /live）を映すときの URL。nil ならカメラの映像そのまま
    var web: URL? = nil
    @State private var page: LiveWeb.Status = .connecting
    @State private var pageSeen = false   // 一度映ったら、つなぎ直しの間も最後の絵を残す（ページが残している）

    var body: some View {
        // 枠は 16:9 で固定し、映像は中に収める。カメラごとに縦横比が違う
        // （Mac は 16:9、スタックチャンは 4:3）ので、枠を映像に合わせると切り替えで高さが跳ねる
        Color.clear
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                if let web {
                    ZStack(alignment: .bottomLeading) {
                        CagePlaceholder(species: deco, line: pageLine, busy: page == .connecting)
                        LiveWeb(url: web) { s in
                            page = s
                            if s == .live { pageSeen = true }
                        }
                        .opacity(pageSeen ? 1 : 0)
                        if pageSeen, case .trouble(let why) = page {
                            Text(why).font(Fonts.maru(11)).foregroundStyle(Palette.ink)
                                .padding(.horizontal, 10).padding(.vertical, 5).glass(radius: 12).padding(10)
                        }
                    }
                    .onChange(of: web) { page = .connecting; pageSeen = false }
                } else if let img = stream?.image {
                    ZStack {
                        Image(uiImage: img).resizable().scaledToFill().blur(radius: 22).opacity(0.55)
                        Image(uiImage: img).resizable().scaledToFit()
                    }
                } else {
                    CagePlaceholder(species: deco, line: line, busy: busy)
                }
            }
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(alignment: .topLeading) {
            if badge { LiveBadge(info: info, live: web != nil ? page == .live : stream?.phase == .live).padding(10) }
        }
        .contentShape(Rectangle())
        .accessibilityLabel(web != nil ? "\(info.label)の映像（バーチャルケージ）" : "\(info.label)の映像")
    }

    private var pageLine: String {
        if case .trouble(let why) = page { return why }
        return "つないでいます…"
    }

    /// 映像が無いときの絵に出す子（飾り。どのケージを映すカメラかは決めていない）
    private var deco: Species { [.leopard, .crested, .bearded][index % 3] }

    private var busy: Bool { stream?.phase == .connecting && info.error.isEmpty }

    private var line: String {
        if demo { return "見本です。ここに映像が出ます" }
        // Mac 側が言う理由を先に出す（例：Tapo の住所とアカウントがまだ無い）。黒いままだと、待てばよいのか分からない
        if stream?.phase != .live, !info.error.isEmpty { return info.error }
        switch stream?.phase {
        case .connecting: return "つないでいます…"
        case .failed(let why): return why
        case .live: return ""
        default: return "止めています"
        }
    }
}

struct LiveBadge: View {
    var info: CameraInfo
    var live: Bool

    var body: some View {
            HStack(spacing: 6) {
                if live {
                    Circle().fill(Palette.stop).frame(width: 7, height: 7)
                    Text("LIVE").font(Fonts.label(11, .heavy))
                }
                Text(info.label).font(Fonts.maru(12))
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .glass(radius: 14)
    }
}

/// 大きく見る。タップした所に寄り、なぞって動かし、つまんで大きさを変える（デジタルズーム。映像は1つのまま）
private struct CameraFull: View {
    var info: CameraInfo
    var stream: MJPEGStream?
    var index: Int
    var demo: Bool
    var url: URL?
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var size: CGSize = .zero
    @State private var dragBase: CGSize?
    @State private var pinchBase: (scale: CGFloat, offset: CGSize)?
    @State private var bump = 0
    /// 寄った所だけを、母艦から元の細かさで（Tapo）。粗い拡大の上に、同じ場所へ重ねる
    @State private var closeup = MJPEGStream()

    private let tapZoom: CGFloat = 2.5
    private let maxZoom: CGFloat = 5

    var body: some View {
        ZStack(alignment: .topTrailing) {
            DayPart().wall.ignoresSafeArea()
            VStack(spacing: 12) {
                Spacer()
                HStack {
                    LiveBadge(info: info, live: stream?.phase == .live)
                    Spacer()
                    if scale > 1.01 {
                        HStack(spacing: 6) {
                            Text(String(format: "%.1f×", scale)).font(Fonts.label(13, .heavy))
                                .monospacedDigit().contentTransition(.numericText())
                            if sharpNow { Text("くっきり").font(Fonts.maru(12)).transition(.opacity) }
                        }
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 10).padding(.vertical, 6).glass(radius: 14)
                        .animation(.easeOut(duration: 0.25), value: sharpNow)
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 12)
                CameraWindow(info: info, index: index, stream: stream, demo: demo, corner: 0, badge: false)
                    .overlay(alignment: .topLeading) { patch }
                    .scaleEffect(scale)
                    .offset(offset)
                    .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(alignment: .bottomTrailing) {
                        if scale > 1.01 { Minimap(scale: scale, offset: offset, size: size).padding(10).transition(.opacity) }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(coordinateSpace: .local) { p in tap(p) }
                    .gesture(drag, including: scale > 1.01 ? .all : .subviews)
                    .simultaneousGesture(pinch)
                    .padding(.horizontal, 8)
                    .sensoryFeedback(.impact(weight: .light), trigger: bump)
                HStack {
                    Text(scale > 1.01 ? "なぞって動かす・タップした所を まんなかへ" : "タップした所に寄る・つまんで大きさ")
                        .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                    Spacer()
                    if scale > 1.01 {
                        Button { reset() } label: {
                            Label("全体", systemImage: "arrow.down.right.and.arrow.up.left")
                                .font(Fonts.maru(13)).foregroundStyle(Palette.ink)
                                .padding(.horizontal, 14).frame(height: 40).glass(radius: 20)
                        }
                        .buttonStyle(SquishStyle())
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                Spacer()
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundStyle(Palette.ink)
                    .frame(width: 44, height: 44).glassCircle()
            }
            .buttonStyle(SquishStyle())
            .padding(18)
            .accessibilityLabel("閉じる")
        }
        .animation(.spring(duration: 0.35, bounce: 0.15), value: scale > 1.01)
        .task(id: wanted) { await follow(wanted) }
        .onDisappear { closeup.stop() }
        #if DEBUG
        .task {   // 画面の確認用（-camzoom で左下へ寄せた所を出す）
            if ProcessInfo.processInfo.arguments.contains("-camzoom") {
                try? await Task.sleep(for: .milliseconds(600))
                tap(CGPoint(x: size.width * 0.2, y: size.height * 0.8))
            }
        }
        #endif
    }

    /// 寄った所の、元の細かさの1枚。映像と同じ座標に置くので、なぞると一緒に動く
    @ViewBuilder private var patch: some View {
        if let img = closeup.image, let b = closeup.source.flatMap(Self.box(of:)), let fit = fitRect {
            Image(uiImage: img).resizable()
                .frame(width: b.width * fit.width, height: b.height * fit.height)
                .offset(x: fit.minX + b.minX * fit.width, y: fit.minY + b.minY * fit.height)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .transition(.opacity.animation(.easeOut(duration: 0.2)))
        }
    }

    /// 枠の中で、映像が占める所（映像は縦横比を保って収める）
    private var fitRect: CGRect? {
        guard let s = stream?.image?.size, s.width > 0, s.height > 0, size.width > 0, size.height > 0 else { return nil }
        let k = min(size.width / s.width, size.height / s.height)
        return CGRect(x: (size.width - s.width * k) / 2, y: (size.height - s.height * k) / 2,
                      width: s.width * k, height: s.height * k)
    }

    /// いま枠に見えている所（元の映像の中、0〜1）
    private var visible: CGRect? {
        guard let fit = fitRect else { return nil }
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let r = CGRect(x: (c.x - (c.x + offset.width) / scale - fit.minX) / fit.width,
                       y: (c.y - (c.y + offset.height) / scale - fit.minY) / fit.height,
                       width: size.width / scale / fit.width, height: size.height / scale / fit.height)
        let v = r.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        return v.isNull || v.isEmpty ? nil : v
    }

    /// 取り寄せる所：見えている所を少し広げ（少しなぞっても くっきりのまま）、1/64 の目にそろえる。
    /// 1/64 の目は母艦の目（1/128）にそのまま乗るので、送った所と切り出される所がずれない。
    /// 寄っていない・なぞっている最中・切り出せないカメラでは nil
    private var wanted: CGRect? {
        guard info.sharp == true, !demo, url != nil, scale > 1.15, dragBase == nil, pinchBase == nil,
              let v = visible else { return nil }
        let g: CGFloat = 64, mx = v.width * 0.15, my = v.height * 0.15
        let x0 = (max(0, v.minX - mx) * g).rounded(.down) / g, y0 = (max(0, v.minY - my) * g).rounded(.down) / g
        let x1 = (min(1, v.maxX + mx) * g).rounded(.up) / g, y1 = (min(1, v.maxY + my) * g).rounded(.up) / g
        return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    /// 見えている所が、元の細かさの1枚で覆われているか
    private var sharpNow: Bool {
        guard closeup.image != nil, let b = closeup.source.flatMap(Self.box(of:)), let v = visible else { return false }
        return b.insetBy(dx: -0.002, dy: -0.002).contains(v)
    }

    /// 寄って止まったら（0.3秒）、その所を取り寄せる。なぞっている間は前の1枚を一緒に動かしておく。
    /// 取り寄せに失敗したら重ねないだけ（いつもの拡大のまま）
    private func follow(_ want: CGRect?) async {
        guard let want else {
            if scale <= 1.15 { closeup.stop(); closeup.image = nil }
            return
        }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled, let url, var c = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        // 1/64 の目の数は、小数6桁でちょうど書ける（丸めると母艦の目とずれる）
        c.queryItems = [URLQueryItem(name: "crop", value: [want.minX, want.minY, want.width, want.height]
            .map { String(format: "%.6f", $0) }.joined(separator: ","))]
        if let u = c.url { closeup.start(u) }
    }

    static func box(of url: URL) -> CGRect? {
        guard let v = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?
            .first(where: { $0.name == "crop" })?.value else { return nil }
        let n = v.split(separator: ",").compactMap { Double($0) }
        return n.count == 4 ? CGRect(x: n[0], y: n[1], width: n[2], height: n[3]) : nil
    }

    /// 1倍のときは、その点に寄る。寄っているときは、その点をまんなかへ
    private func tap(_ q: CGPoint) {
        guard size.width > 0 else { return }
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        bump += 1
        withAnimation(.spring(duration: 0.45, bounce: 0.12)) {
            if scale <= 1.01 {
                scale = tapZoom
                offset = clamp(CGSize(width: (c.x - q.x) * tapZoom, height: (c.y - q.y) * tapZoom), scale)
            } else {
                offset = clamp(CGSize(width: offset.width + c.x - q.x, height: offset.height + c.y - q.y), scale)
            }
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { v in
                let base = dragBase ?? offset
                if dragBase == nil { dragBase = offset }
                offset = clamp(CGSize(width: base.width + v.translation.width, height: base.height + v.translation.height), scale)
            }
            .onEnded { v in
                let base = dragBase ?? offset
                dragBase = nil
                // 指を離した勢いで少しすべる
                let fling = CGSize(width: v.predictedEndTranslation.width - v.translation.width,
                                   height: v.predictedEndTranslation.height - v.translation.height)
                withAnimation(.spring(duration: 0.5, bounce: 0)) {
                    offset = clamp(CGSize(width: base.width + v.translation.width + fling.width * 0.5,
                                          height: base.height + v.translation.height + fling.height * 0.5), scale)
                }
            }
    }

    /// つまんだ所を動かさずに大きさを変える
    private var pinch: some Gesture {
        MagnifyGesture()
            .onChanged { v in
                let base = pinchBase ?? (scale, offset)
                if pinchBase == nil { pinchBase = (scale, offset) }
                let k = max(1, min(maxZoom, base.scale * v.magnification))
                let q = v.startLocation
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let r = k / base.scale
                offset = clamp(CGSize(width: q.x - c.x - (q.x - c.x - base.offset.width) * r,
                                      height: q.y - c.y - (q.y - c.y - base.offset.height) * r), k)
                scale = k
            }
            .onEnded { _ in
                pinchBase = nil
                if scale < 1.05 { reset() }
            }
    }

    private func reset() {
        withAnimation(.spring(duration: 0.4, bounce: 0.1)) {
            scale = 1
            offset = .zero
        }
    }

    /// 枠の外に映像の端が来ないように
    private func clamp(_ o: CGSize, _ k: CGFloat) -> CGSize {
        let mx = (k - 1) * size.width / 2, my = (k - 1) * size.height / 2
        return CGSize(width: min(mx, max(-mx, o.width)), height: min(my, max(-my, o.height)))
    }
}

/// 寄っているとき、全体のどこを見ているかの小窓
private struct Minimap: View {
    var scale: CGFloat
    var offset: CGSize
    var size: CGSize

    var body: some View {
        let w: CGFloat = 72, h = size.width > 0 ? w * size.height / size.width : w * 9 / 16
        let vw = w / scale, vh = h / scale
        let cx = w / 2 - offset.width / scale * (w / max(size.width, 1))
        let cy = h / 2 - offset.height / scale * (h / max(size.height, 1))
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 4).fill(.black.opacity(0.25))
            RoundedRectangle(cornerRadius: 2).stroke(.white, lineWidth: 1.5)
                .frame(width: vw, height: vh)
                .offset(x: cx - vw / 2, y: cy - vh / 2)
        }
        .frame(width: w, height: h)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// カメラの見え方。バーチャル＝まわりを写真の景色に替えたケージ（母艦の /live）。そのまま＝カメラの映像
enum CamView: String, CaseIterable {
    case raw, virtual
    static let key = "camView"
    var label: String { self == .virtual ? "バーチャル" : "そのまま" }
}

/// そのまま／バーチャル の切り替え（背景を差し替えられるカメラだけ）。選んだ見え方は覚えておく
struct ViewSwitch: View {
    @Binding var mode: String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(CamView.allCases, id: \.self) { v in
                let on = mode == v.rawValue
                Button {
                    withAnimation(.snappy) { mode = v.rawValue }
                } label: {
                    Text(v.label)
                        .font(Fonts.maru(12))
                        .foregroundStyle(on ? Palette.paper : Palette.ink)
                        .padding(.horizontal, 11).padding(.vertical, 6)
                        .background(on ? Palette.ink : .clear, in: Capsule())
                }
                .buttonStyle(SquishStyle())
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .glass(radius: 18)
    }
}

/// 横の全画面。ケージの代わりに眺める。タップで操作が出て、3 秒で消える。縦に戻すと閉じる。
/// 見ている間は画面を消さない。Wi-Fi なら滑らかな映像、モバイル回線なら軽い映像
private struct CageWide: View {
    var info: CameraInfo
    var stream: MJPEGStream?
    var index: Int
    var demo: Bool
    var web: (_ lite: Bool) -> URL?
    @AppStorage(CamView.key) private var mode = CamView.virtual.rawValue
    @Environment(\.dismiss) private var dismiss
    @State private var chrome = true
    @State private var hide: Task<Void, Never>?
    @State private var page: LiveWeb.Status = .connecting
    @State private var pageSeen = false
    @State private var sawLandscape = UIDevice.current.orientation.isLandscape
    @State private var lite = Metered.now

    private var virtual: Bool { info.scene == true && mode == CamView.virtual.rawValue && !demo }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if virtual, let url = web(lite) {
                LiveWeb(url: url) { s in
                    page = s
                    if s == .live { pageSeen = true }
                }
                .opacity(pageSeen ? 1 : 0)
                .ignoresSafeArea()
                if !pageSeen { status(pageLine) }
            } else if let img = stream?.image {
                Image(uiImage: img).resizable().scaledToFit().ignoresSafeArea()
            } else {
                status(demo ? "見本です。ここに映像が出ます" : "つないでいます…")
            }
            if chrome { controls.transition(.opacity) }
        }
        .contentShape(Rectangle())
        .onTapGesture { chrome ? conceal() : show() }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onChange(of: mode) { page = .connecting; pageSeen = false; show() }
        .onAppear {
            Orientation.lock(.landscape)
            UIApplication.shared.isIdleTimerDisabled = true   // ケージの代わりに置いておけるように
            show()
        }
        .onDisappear {
            hide?.cancel()
            UIApplication.shared.isIdleTimerDisabled = false
            Orientation.lock(.portrait)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            let o = UIDevice.current.orientation
            if o.isLandscape { sawLandscape = true }
            // 一度横に倒してから縦に戻したら閉じる（置いたまま・寝かせたままでは閉じない）
            if o == .portrait, sawLandscape { dismiss() }
        }
    }

    private var controls: some View {
        VStack {
            HStack(alignment: .top) {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundStyle(Palette.ink)
                        .frame(width: 44, height: 44).glassCircle()
                }
                .buttonStyle(SquishStyle())
                .accessibilityLabel("閉じる")
                Spacer()
                if info.scene == true { ViewSwitch(mode: $mode) }
            }
            Spacer()
            HStack {
                LiveBadge(info: info, live: virtual ? page == .live : stream?.phase == .live)
                if virtual, pageSeen, case .trouble(let why) = page {
                    Text(why).font(Fonts.maru(12)).foregroundStyle(Palette.ink)
                        .padding(.horizontal, 10).padding(.vertical, 6).glass(radius: 14)
                }
                Spacer()
            }
        }
        .padding(16)
    }

    private func status(_ line: String) -> some View {
        Text(line).font(Fonts.maru(14)).foregroundStyle(.white.opacity(0.8))
    }

    private var pageLine: String {
        if case .trouble(let why) = page { return why }
        return "つないでいます…"
    }

    private func show() {
        withAnimation(.easeOut(duration: 0.2)) { chrome = true }
        hide?.cancel()
        hide = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.4)) { chrome = false }
        }
    }

    private func conceal() {
        hide?.cancel()
        withAnimation(.easeIn(duration: 0.25)) { chrome = false }
    }
}
