import Charts
import SwiftUI

/// 温度と湿度。表は「この24時間」、タイルのどこをタップしてもめくれて裏が「過去の日」。
/// 温度／湿度は左右スワイプで切り替える（上の札は指が届かない。2026-12-12 本人）。
/// 温度にはちょうどいい幅（20〜26℃）を帯で敷く。湿度は部屋の値なので帯は敷かない（ケージごとの目安は未確認）
struct TempPanel: View {
    @Environment(Store.self) private var store
    @State private var flipped = false
    @State private var metric: Metric = .temp
    @State private var dayIndex: Int?
    @State private var day: DayPayload?
    @State private var loading = false

    var body: some View {
        ZStack {
            front.modifier(FlipFace(angle: flipped ? 180 : 0))
            back.modifier(FlipFace(angle: flipped ? 0 : -180))
        }
        .contentShape(Rectangle())
        .onTapGesture { flip(!flipped) }   // 中のボタン（前後の日・温度／湿度）はボタンが先に取る
        // 縦のスクロールを止めないよう、横に大きく払ったときだけ拾う
        .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { v in
            let dx = v.translation.width, dy = v.translation.height
            guard abs(dx) > 44, abs(dx) > abs(dy) * 1.6 else { return }
            withAnimation(.snappy) { metric = metric == .temp ? .humid : .temp }
        })
        .accessibilityAction(named: flipped ? "この24時間にもどる" : "過去の日を見る") { flip(!flipped) }
        .accessibilityAction(named: metric == .temp ? "湿度にする" : "温度にする") {
            metric = metric == .temp ? .humid : .temp
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: flipped)
        .sensoryFeedback(.impact(weight: .light), trigger: flipped)
        .task(id: flipped ? dayIndex ?? -1 : -2) { if flipped { await loadDay() } }
        #if DEBUG
        .task {   // 画面の確認用（-flip で裏、-humid で湿度）
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-humid") { metric = .humid }
            if args.contains("-flip") { try? await Task.sleep(for: .milliseconds(900)); flip(true) }
        }
        #endif
    }

    // MARK: 表 — この24時間

    private var front: some View {
        let env = store.env
        let pts = metric == .temp ? env?.points ?? [] : env?.humidPoints ?? []
        let span = pts.first.map { $0.at...(pts.last?.at ?? $0.at) }
        return Face {
            HStack(alignment: .center) {
                SectionTitle(text: "この24時間")
                Spacer()
                MetricToggle(metric: $metric)
            }
            plot(pts, events: span.map { s in env?.events?.filter { s.contains($0.at) } ?? [] } ?? [],
                 comfort: (env?.comfortLow ?? 20, env?.comfortHigh ?? 26), domain: nil, empty: "まだ線が引けるほど 届いていません")
            extremes(low: metric == .temp ? env?.low : env?.humidLow, high: metric == .temp ? env?.high : env?.humidHigh)
            TileHint(tap: "タップで過去の日")
        }
    }

    // MARK: 裏 — 過去の日

    private var back: some View {
        let days = store.days
        let i = dayIndex ?? defaultIndex(days)
        let pts = day.map { metric == .temp ? TempPoint.from($0.series) : TempPoint.from($0.humidSeries) } ?? []
        let start = days.indices.contains(i) ? Self.date(days[i]) : nil
        return Face {
            HStack(alignment: .center) {
                SectionTitle(text: "過去の日")
                Spacer()
                MetricToggle(metric: $metric)
            }
            HStack(spacing: 6) {
                pager("chevron.left", to: i - 1, days: days)
                VStack(spacing: 5) {
                    Text(start.map(Self.dayTitle) ?? "記録がまだ ありません")
                        .font(Fonts.maru(19)).foregroundStyle(Palette.ink)
                        .contentTransition(.numericText())
                    Text(start.map(Self.relative) ?? " ").font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                }
                .frame(maxWidth: .infinity)
                .animation(.snappy, value: i)
                pager("chevron.right", to: i + 1, days: days)
            }
            plot(pts, events: day?.events ?? [], comfort: (day?.comfort.first ?? 20, day?.comfort.last ?? 26),
                 domain: start.map { $0...$0.addingTimeInterval(86400) },
                 empty: loading ? "めくっています…" : "この日の線は ありません")
                .opacity(loading ? 0.4 : 1)
            extremes(low: metric == .temp ? day?.low : day?.humidLow, high: metric == .temp ? day?.high : day?.humidHigh)
            TileHint(tap: "タップで この24時間へ")
        }
    }

    private func pager(_ icon: String, to next: Int, days: [String]) -> some View {
        let ok = days.indices.contains(next)
        return Button { dayIndex = next } label: {
            Image(systemName: icon).font(.system(size: 15, weight: .heavy)).foregroundStyle(Palette.ink)
                .frame(width: 42, height: 42).glassCircle()
        }
        .buttonStyle(SquishStyle())
        .disabled(!ok).opacity(ok ? 1 : 0.3)
        .sensoryFeedback(.selection, trigger: dayIndex)
        .accessibilityLabel(icon == "chevron.left" ? "前の日" : "次の日")
    }

    private func flip(_ toBack: Bool) {
        if toBack, dayIndex == nil { dayIndex = defaultIndex(store.days) }
        flipped = toBack
    }

    /// 裏を最初に開いたときは「きのう」（無ければ、ある中でいちばん新しい日）
    private func defaultIndex(_ days: [String]) -> Int { max(days.count - 2, 0) }

    private func loadDay() async {
        let days = store.days
        let i = dayIndex ?? defaultIndex(days)
        guard days.indices.contains(i) else { day = nil; return }
        loading = true
        let d = await store.day(days[i])
        if (dayIndex ?? defaultIndex(store.days)) == i { day = d }
        loading = false
    }

    // MARK: 線

    /// 表は裏より日付の段が無いぶん、線を高くして両面の高さをそろえる
    @ViewBuilder
    private func plot(_ pts: [TempPoint], events: [AirconEvent], comfort: (Double, Double),
                      domain: ClosedRange<Date>?, empty: String) -> some View {
        let height: CGFloat = domain == nil ? 226 : 170
        if pts.count < 2 {
            Text(empty)
                .font(Fonts.maru(13)).foregroundStyle(Palette.inkSoft)
                .frame(maxWidth: .infinity, minHeight: height)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                chart(pts, events: events, comfort: comfort, domain: domain).frame(height: height)
                legend(hasEvents: !events.isEmpty)
            }
        }
    }

    private func chart(_ pts: [TempPoint], events: [AirconEvent], comfort: (Double, Double),
                       domain: ClosedRange<Date>?) -> some View {
        let (lo, hi) = comfort
        let values = pts.map(\.temp)
        let isTemp = metric == .temp
        let yMin = isTemp ? (min(values.min() ?? lo, lo) - 1).rounded(.down) : ((values.min() ?? 40) - 4).rounded(.down)
        let yMax = isTemp ? (max(values.max() ?? hi, hi) + 1).rounded(.up) : ((values.max() ?? 60) + 4).rounded(.up)
        let xs = domain ?? (pts.first!.at...pts.last!.at)
        let line = isTemp ? Palette.ink : Palette.mark
        return Chart {
            if isTemp {
                RectangleMark(xStart: .value("から", xs.lowerBound), xEnd: .value("まで", xs.upperBound),
                              yStart: .value("下", lo), yEnd: .value("上", hi))
                    .foregroundStyle(Palette.go.opacity(0.13))
            }
            ForEach(events) { e in
                RuleMark(x: .value("命令", e.at))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                    .foregroundStyle(e.isHeat ? Palette.woodDark.opacity(0.7) : Palette.inkSoft.opacity(0.5))
                    .annotation(position: .top, spacing: 2) {
                        Image(systemName: e.isHeat ? "flame.fill" : "power")   // 止めた印はエアコンのボタンと同じ
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(e.isHeat ? Palette.woodDark : Palette.inkSoft)
                    }
            }
            ForEach(pts) { p in
                LineMark(x: .value("時刻", p.at), y: .value(isTemp ? "温度" : "湿度", p.temp))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(line)
            }
            if domain == nil, let last = pts.last {
                PointMark(x: .value("時刻", last.at), y: .value(isTemp ? "温度" : "湿度", last.temp))
                    .symbolSize(110)
                    .foregroundStyle(isTemp ? Palette.woodDark : Palette.mark)
            }
        }
        .chartXScale(domain: xs)
        .chartYScale(domain: yMin...yMax)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 6)) { _ in
                AxisValueLabel(format: .dateTime.hour(.defaultDigits(amPM: .omitted)))
                    .font(Fonts.label(11, .semibold))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .chartYAxis {
            if isTemp {
                AxisMarks(position: .trailing, values: [lo, hi]) { v in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4])).foregroundStyle(Palette.go.opacity(0.6))
                    AxisValueLabel { Text("\(Int(v.as(Double.self) ?? 0))℃").font(Fonts.label(11, .semibold)) }
                        .foregroundStyle(Palette.inkSoft)
                }
            } else {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4])).foregroundStyle(Palette.mark.opacity(0.25))
                    AxisValueLabel { Text("\(Int(v.as(Double.self) ?? 0))%").font(Fonts.label(11, .semibold)) }
                        .foregroundStyle(Palette.inkSoft)
                }
            }
        }
        .animation(.snappy, value: metric)
        .accessibilityLabel(isTemp ? "温度の線" : "湿度の線")
    }

    private func legend(hasEvents: Bool) -> some View {
        HStack(spacing: 12) {
            if metric == .temp {
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 3).fill(Palette.go.opacity(0.25)).frame(width: 14, height: 10)
                    Text("ちょうどいい幅").font(Fonts.maru(11))
                }
            } else {
                Text("部屋の湿度（ケージの中とは違います）").font(Fonts.maru(11))
            }
            if hasEvents {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill").font(.system(size: 9, weight: .bold)).foregroundStyle(Palette.woodDark)
                    Text("暖房").font(Fonts.maru(11))
                    Image(systemName: "power").font(.system(size: 9, weight: .bold))
                    Text("止めた").font(Fonts.maru(11))
                }
            }
        }
        .foregroundStyle(Palette.inkSoft)
    }

    private func extremes(low: EnvPayload.Mark?, high: EnvPayload.Mark?) -> some View {
        HStack(spacing: 10) {
            extreme(metric == .temp ? "いちばん低い" : "いちばん乾いた", low, Palette.chill)
            extreme(metric == .temp ? "いちばん高い" : "いちばん湿った", high, metric == .temp ? Palette.dusk : Palette.mark)
        }
    }

    private func extreme(_ title: String, _ m: EnvPayload.Mark?, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Circle().fill(color).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Text(title).font(Fonts.maru(11))
                    Text(m?.at ?? "").font(Fonts.label(11, .semibold)).monospacedDigit()
                }
                .foregroundStyle(Palette.inkSoft)
                .lineLimit(1).minimumScaleFactor(0.8)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(m.map { String(format: metric == .temp ? "%.1f" : "%.0f", $0.temp) } ?? "--").font(Fonts.number(22))
                        .contentTransition(.numericText())
                    Text(metric == .temp ? "℃" : "%").font(Fonts.label(12, .heavy)).foregroundStyle(Palette.inkSoft)
                }
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(Palette.paper.opacity(0.7), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .animation(.snappy, value: m)
    }

    // MARK: 日付

    static func date(_ s: String) -> Date? {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: s)
    }

    static func dayTitle(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M/d（E）"
        return f.string(from: d)
    }

    static func relative(_ d: Date) -> String {
        let cal = Calendar.current
        let n = cal.dateComponents([.day], from: cal.startOfDay(for: d), to: cal.startOfDay(for: .now)).day ?? 0
        switch n {
        case 0: return "きょう（いまのところ）"
        case 1: return "きのう"
        default: return "\(n)日前"
        }
    }
}

enum Metric: Hashable { case temp, humid }

/// 温度／湿度の切り替え
private struct MetricToggle: View {
    @Binding var metric: Metric

    var body: some View {
        HStack(spacing: 2) {
            seg("温度", .temp)
            seg("湿度", .humid)
        }
        .padding(3)
        .background(Palette.paper.opacity(0.8), in: Capsule())
        .sensoryFeedback(.selection, trigger: metric)
    }

    private func seg(_ title: String, _ m: Metric) -> some View {
        Button { withAnimation(.snappy) { metric = m } } label: {
            Text(title).font(Fonts.maru(12))
                .foregroundStyle(metric == m ? Palette.paper : Palette.inkSoft)
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background { if metric == m { Capsule().fill(m == .temp ? Palette.ink : Palette.mark) } }
        }
        .buttonStyle(.plain)
    }
}

/// タイルの下に出す操作の案内（親指の届く位置）
private struct TileHint: View {
    let tap: String

    var body: some View {
        HStack(spacing: 14) {
            Label(tap, systemImage: "hand.tap")
            Label("左右で 温度／湿度", systemImage: "arrow.left.and.right")
        }
        .font(Fonts.maru(11))
        .foregroundStyle(Palette.inkSoft)
        .labelStyle(TightLabel())
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}

private struct TightLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.font(.system(size: 11, weight: .bold))
            configuration.title
        }
    }
}

/// カードの片面。両面の高さをそろえる
private struct Face<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .glass()
    }
}

/// カードをY軸で回す。90度を越えたら裏の面に入れ替える
private struct FlipFace: ViewModifier, Animatable {
    var angle: Double
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
            .opacity(abs(angle) < 90 ? 1 : 0)
            .allowsHitTesting(abs(angle) < 90)
    }
}

/// エアコン。送るのはタップ1回（確認は出さない。2026-12-12 本人）。
/// 説明の文は置かない。見ればわかる形で伝える（2026-12-12 本人「見たらわかるようにUIUXでカヴァーするのが基本」）。
/// 選べる幅は −／＋ が端で止まることと目盛りで、まだ送っていない温度は 数字と暖房のボタンが とろ火の色になることで。
/// ボタンは絵だけ（温度は上の数字が言う）。「いま」は母艦が最後に送った命令と、誰が送ったか（自動／アプリ／Slack・端末）。
/// それより前の記録は時計の札の下に畳む。リモコンで直接いじった分は母艦に見えない（赤外線は一方通行）ので「はず」と言う
struct AirconPanel: View {
    @Environment(Store.self) private var store
    @State private var target: Int?
    @State private var showLog = false
    @State private var sendingCmd: String?   // 押したボタンの中で回す

    var body: some View {
        let bounds = store.env?.setpointBounds ?? 20...26
        let sent = store.env?.setpoint
        let value = min(max(target ?? sent ?? 22, bounds.lowerBound), bounds.upperBound)
        let pending = value != sent
        let events = store.env?.events ?? []
        let past = Array(events.dropFirst().prefix(4))
        let offline = store.failing && !store.demo
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 8) {
                Image(systemName: "air.conditioner.horizontal.fill").font(.system(size: 16, weight: .bold))
                SectionTitle(text: "エアコン")
                Spacer()
                if !past.isEmpty { logToggle(past.count) }
            }
            .foregroundStyle(Palette.ink)

            now(events.first)

            dial(value, in: bounds, pending: pending)

            HStack(spacing: 10) {
                heat(value, pending: pending)
                off(value)
            }
            .disabled(store.sending || offline)
            .opacity(offline ? 0.4 : 1)

            if showLog, !past.isEmpty { log(past) }
        }
        .padding(18)
        .glass()
        .sensoryFeedback(.success, trigger: store.sending) { old, new in old && !new }
        #if DEBUG
        .task {   // 画面の確認用（-airlog で記録を開く、-airpick で まだ送っていない温度を選んだ形）
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-airlog") { showLog = true }
            if args.contains("-airpick") { target = (store.env?.setpoint ?? 22) + 2 }
        }
        #endif
    }

    private func send(_ cmd: String, _ value: Int) {
        Task {
            sendingCmd = cmd
            await store.aircon(cmd, setpoint: cmd == "heat" ? value : nil)
            sendingCmd = nil
            if cmd == "heat", store.env?.setpoint == value { target = nil }
        }
    }

    /// いま（最後に送った命令）。自動でついたときは札の色で目立たせる
    @ViewBuilder
    private func now(_ e: AirconEvent?) -> some View {
        if let e {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(e.isHeat ? Palette.ember.opacity(0.16) : Palette.inkSoft.opacity(0.12))
                    Image(systemName: e.isHeat ? "flame.fill" : "power")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(e.isHeat ? Palette.ember : Palette.inkSoft)
                        .symbolEffect(.pulse, isActive: e.isHeat)
                }
                .frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 4) {
                    Text(e.isHeat ? "暖房中のはず" : "止めてある")
                        .font(Fonts.maru(17)).foregroundStyle(Palette.ink)
                    HStack(spacing: 6) {
                        WhoChip(event: e, large: true)
                        Text("\(Self.when(e.at)) に\(e.what)")
                            .font(Fonts.maru(12)).foregroundStyle(Palette.inkSoft)
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
        } else {
            Text(store.env?.aircon ?? "—")
                .font(Fonts.maru(14)).foregroundStyle(Palette.ink)
        }
    }

    /// 設定温度。−／＋ は幅の端で止まり、下の目盛りが幅のどこにいるかを見せる。
    /// まだ送っていない温度は とろ火の色（暖房のボタンと同じ色）
    private func dial(_ value: Int, in bounds: ClosedRange<Int>, pending: Bool) -> some View {
        HStack(spacing: 0) {
            step("minus", to: value - 1, in: bounds)
            Spacer(minLength: 8)
            VStack(spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(value)").font(Fonts.display(68)).tracking(-2)
                        .foregroundStyle(pending ? Palette.ember : Palette.ink)
                        .contentTransition(.numericText(value: Double(value)))
                    Text("℃").font(Fonts.display(22)).foregroundStyle(Palette.inkSoft)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("暖房の設定")
                .accessibilityValue(pending ? "\(value)℃、まだ送っていない" : "\(value)℃")
                HStack(spacing: 4) {   // 目盛り：選べる温度の数だけ並べ、いまの温度までを塗る
                    ForEach(Array(bounds), id: \.self) { t in
                        Capsule()
                            .fill(t <= value ? (pending ? Palette.ember : Palette.ink) : Palette.inkSoft.opacity(0.22))
                            .frame(width: 14, height: 4)
                    }
                }
                .accessibilityHidden(true)
            }
            Spacer(minLength: 8)
            step("plus", to: value + 1, in: bounds)
        }
        .animation(.snappy, value: value)
        .animation(.snappy, value: pending)
        .sensoryFeedback(.selection, trigger: value)
    }

    /// 暖房。温度は上の数字が言うので、火の絵だけ。まだ送っていない温度があるときは塗って、押す先を示す
    private func heat(_ value: Int, pending: Bool) -> some View {
        Button { send("heat", value) } label: {
            ZStack {
                if sendingCmd == "heat" {
                    ProgressView().tint(pending ? Color.white : Palette.ember)
                } else {
                    Image(systemName: "flame.fill").font(.system(size: 22, weight: .semibold))
                        .symbolEffect(.bounce, value: pending)
                }
            }
            .foregroundStyle(pending ? Color.white : Palette.ember)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(pending ? Palette.ember : Palette.ember.opacity(0.15),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .animation(.snappy, value: pending)
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel("\(value)℃ で暖房")
    }

    /// 止める。電源の印だけ
    private func off(_ value: Int) -> some View {
        Button { send("off", value) } label: {
            ZStack {
                if sendingCmd == "off" {
                    ProgressView().tint(Palette.ink)
                } else {
                    Image(systemName: "power").font(.system(size: 20, weight: .semibold))
                }
            }
            .foregroundStyle(Palette.ink)
            .frame(width: 96, height: 58)
            .background(Palette.inkSoft.opacity(0.12), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(SquishStyle())
        .accessibilityLabel("止める")
    }

    /// 送った記録を開く／畳む。時計と件数だけ
    private func logToggle(_ count: Int) -> some View {
        Button { withAnimation(.snappy) { showLog.toggle() } } label: {
            HStack(spacing: 5) {
                Image(systemName: "clock.arrow.circlepath").font(.system(size: 12, weight: .bold))
                Text("\(count)").font(Fonts.label(13, .bold)).monospacedDigit()
            }
            .foregroundStyle(showLog ? Palette.paper : Palette.inkSoft)
            .padding(.horizontal, 11).frame(height: 30)
            .background(showLog ? Palette.ink : Palette.inkSoft.opacity(0.12), in: Capsule())
        }
        .buttonStyle(SquishStyle())
        .sensoryFeedback(.selection, trigger: showLog)
        .accessibilityLabel(showLog ? "送った記録を畳む" : "送った記録を開く")
        .accessibilityValue("\(count)件")
    }

    /// 畳んである記録（いまの1つ前から4件）。絵と時刻と温度だけ
    private func log(_ events: [AirconEvent]) -> some View {
        VStack(spacing: 0) {
            ForEach(events) { e in
                HStack(spacing: 12) {
                    Image(systemName: e.isHeat ? "flame.fill" : "power")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(e.isHeat ? Palette.ember : Palette.inkSoft)
                        .frame(width: 18)
                    Text(Self.when(e.at)).font(Fonts.label(13, .semibold)).monospacedDigit()
                        .foregroundStyle(Palette.inkSoft)
                    if e.isHeat, let sp = e.setpoint {
                        Text("\(sp)℃").font(Fonts.label(14, .bold)).foregroundStyle(Palette.ink)
                    }
                    if e.resend == true {
                        Image(systemName: "arrow.clockwise").font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.inkSoft)
                    }
                    Spacer(minLength: 4)
                    WhoChip(event: e, large: false)
                }
                .frame(minHeight: 38)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(Self.when(e.at))、\(e.who)。\(e.what)")
            }
        }
        .padding(.top, 10)
        .overlay(alignment: .top) { Rectangle().fill(Palette.inkSoft.opacity(0.18)).frame(height: 1) }
        .transition(.opacity)
    }

    /// 「13:03」「きのう 21:10」「12/9 08:00」
    static func when(_ d: Date) -> String {
        let cal = Calendar.current
        let hm = d.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        if cal.isDateInToday(d) { return hm }
        if cal.isDateInYesterday(d) { return "きのう \(hm)" }
        return "\(d.formatted(.dateTime.month(.defaultDigits).day())) \(hm)"
    }

    private func step(_ icon: String, to next: Int, in bounds: ClosedRange<Int>) -> some View {
        Button { target = next } label: {
            Image(systemName: icon).font(.system(size: 17, weight: .heavy)).foregroundStyle(Palette.ink)
                .frame(width: 48, height: 48).glassCircle()
        }
        .buttonStyle(SquishStyle())
        .disabled(!bounds.contains(next))
        .opacity(bounds.contains(next) ? 1 : 0.35)
        .accessibilityLabel(icon == "plus" ? "設定温度を上げる" : "設定温度を下げる")
    }
}

/// 誰が送ったか。自動は色をつけて目立たせる
private struct WhoChip: View {
    let event: AirconEvent
    let large: Bool

    var body: some View {
        HStack(spacing: 3) {
            if event.isAuto { Image(systemName: "sparkles").font(.system(size: large ? 10 : 9, weight: .heavy)) }
            Text(event.who).font(Fonts.maru(large ? 11 : 10))
        }
        .foregroundStyle(event.isAuto ? Palette.ink : Palette.inkSoft)
        .padding(.horizontal, 7).padding(.vertical, 3)
        .background(event.isAuto ? Palette.ember.opacity(0.22) : Palette.inkSoft.opacity(0.1), in: Capsule())
    }
}
