import SwiftUI

/// カメラの窓。開いたら映る（ボタンを押させない）。見えている1台だけを流し、裏に回ったら切る
struct CameraSection: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var current: Int?
    @State private var streams: [Int: MJPEGStream] = [:]
    @State private var full: CameraInfo?

    var body: some View {
        let cams = store.cameras
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: "のぞく")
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
                            CameraWindow(info: c, index: i, stream: streams[c.id], demo: store.demo)
                                .containerRelativeFrame(.horizontal)
                                .onTapGesture { full = c }
                                .id(c.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollPosition(id: $current)
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
            }
            Text(caption).font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
        }
        .onAppear(perform: sync)
        .onDisappear(perform: stopAll)
        .onChange(of: current) { sync() }
        .onChange(of: scenePhase) { sync() }
        .onChange(of: cams.map(\.id)) { sync() }
        .onChange(of: store.server) { stopAll(); sync() }
        .fullScreenCover(item: $full) { c in
            CameraFull(info: c, stream: streams[c.id], index: cams.firstIndex(of: c) ?? 0, demo: store.demo)
        }
    }

    private var active: Int? { current ?? store.cameras.first?.id }

    private var caption: String {
        let night = DayPart() == .night
        return night ? "夜は部屋が暗いので、うすくしか映りません。タップで大きく" : "タップで大きく。指で広げると寄れます"
    }

    /// 見えている1台だけ流す。アプリが裏に回ったら全部切る（母艦はカメラを数秒で止める）
    private func sync() {
        guard !store.demo else { return }
        for c in store.cameras where streams[c.id] == nil { streams[c.id] = MJPEGStream() }
        for (id, s) in streams {
            if scenePhase == .active, id == active, let url = store.camURL(id) {
                s.start(url)
            } else {
                s.stop()
            }
        }
    }

    private func stopAll() { streams.values.forEach { $0.stop() } }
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

    var body: some View {
        ZStack {
            if let img = stream?.image {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                CagePlaceholder(species: deco, line: line, busy: busy)
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(alignment: .topLeading) {
            HStack(spacing: 6) {
                if stream?.phase == .live {
                    Circle().fill(Palette.stop).frame(width: 7, height: 7)
                    Text("LIVE").font(Fonts.label(11, .heavy))
                }
                Text(info.label).font(Fonts.maru(12))
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .glass(radius: 14)
            .padding(10)
        }
        .contentShape(Rectangle())
        .accessibilityLabel("\(info.label)の映像")
    }

    /// 映像が無いときの絵に出す子（飾り。どのケージを映すカメラかは決めていない）
    private var deco: Species { [.leopard, .crested, .bearded][index % 3] }

    private var busy: Bool { stream?.phase == .connecting }

    private var line: String {
        if demo { return "見本です。ここに映像が出ます" }
        switch stream?.phase {
        case .connecting: return "つないでいます…"
        case .failed(let why): return why
        case .live: return ""
        default: return "止めています"
        }
    }
}

/// 大きく見る。指で広げて寄る
private struct CameraFull: View {
    var info: CameraInfo
    var stream: MJPEGStream?
    var index: Int
    var demo: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        ZStack(alignment: .topTrailing) {
            DayPart().wall.ignoresSafeArea()
            VStack {
                Spacer()
                CameraWindow(info: info, index: index, stream: stream, demo: demo, corner: 18)
                    .scaleEffect(max(1, min(4, zoom * pinch)))
                    .gesture(MagnifyGesture()
                        .updating($pinch) { v, s, _ in s = v.magnification }
                        .onEnded { v in zoom = max(1, min(4, zoom * v.magnification)) })
                    .onTapGesture(count: 2) { withAnimation(.snappy) { zoom = zoom > 1 ? 1 : 2.2 } }
                    .padding(.horizontal, 8)
                Spacer()
                Text("2回タップで寄る・戻る").font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft).padding(.bottom, 8)
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundStyle(Palette.ink)
                    .frame(width: 44, height: 44).glassCircle()
            }
            .buttonStyle(SquishStyle())
            .padding(18)
            .accessibilityLabel("閉じる")
        }
    }
}
