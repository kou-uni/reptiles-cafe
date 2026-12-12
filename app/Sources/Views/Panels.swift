import Charts
import SwiftUI

/// 24時間の温度。ちょうどいい幅（20〜26℃）を帯で敷く
struct TempPanel: View {
    @Environment(Store.self) private var store

    var body: some View {
        let env = store.env
        let pts = env?.points ?? []
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(text: "この24時間")
                Spacer()
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 3).fill(Palette.go.opacity(0.25)).frame(width: 14, height: 10)
                    Text("ちょうどいい幅").font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                }
            }
            if pts.count < 2 {
                Text("まだ線が引けるほど 届いていません")
                    .font(Fonts.maru(13)).foregroundStyle(Palette.inkSoft)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                chart(pts, lo: env?.comfortLow ?? 20, hi: env?.comfortHigh ?? 26)
                    .frame(height: 170)
            }
            HStack(spacing: 10) {
                extreme("いちばん低い", env?.low, Palette.chill)
                extreme("いちばん高い", env?.high, Palette.dusk)
            }
        }
        .padding(18)
        .glass()
    }

    private func chart(_ pts: [TempPoint], lo: Double, hi: Double) -> some View {
        let temps = pts.map(\.temp)
        let yMin = (min(temps.min() ?? lo, lo) - 1).rounded(.down)
        let yMax = (max(temps.max() ?? hi, hi) + 1).rounded(.up)
        return Chart {
            RectangleMark(xStart: .value("から", pts.first!.at), xEnd: .value("まで", pts.last!.at),
                          yStart: .value("下", lo), yEnd: .value("上", hi))
                .foregroundStyle(Palette.go.opacity(0.13))
            ForEach(pts) { p in
                LineMark(x: .value("時刻", p.at), y: .value("温度", p.temp))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(Palette.ink)
            }
            if let last = pts.last {
                PointMark(x: .value("時刻", last.at), y: .value("温度", last.temp))
                    .symbolSize(110)
                    .foregroundStyle(Palette.woodDark)
            }
        }
        .chartYScale(domain: yMin...yMax)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 6)) { _ in
                AxisValueLabel(format: .dateTime.hour(.defaultDigits(amPM: .omitted)))
                    .font(Fonts.label(11, .semibold))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: [lo, hi]) { v in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 4])).foregroundStyle(Palette.go.opacity(0.6))
                AxisValueLabel { Text("\(Int(v.as(Double.self) ?? 0))℃").font(Fonts.label(11, .semibold)) }
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .accessibilityLabel("この24時間の温度の線")
    }

    private func extreme(_ title: String, _ m: EnvPayload.Mark?, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Circle().fill(color).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(m.map { String(format: "%.1f", $0.temp) } ?? "--").font(Fonts.number(22))
                    Text(m?.at ?? "").font(Fonts.label(11, .semibold)).foregroundStyle(Palette.inkSoft)
                }
                .foregroundStyle(Palette.ink)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(Palette.paper.opacity(0.7), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// エアコン。出せるのは「最後に送った命令」だけ（赤外線は届いたか分からない）。
/// 設定温度は選べる（2026-12-12 本人）。選んだ温度は母艦が自動でつけるときにも使う
struct AirconPanel: View {
    @Environment(Store.self) private var store
    @State private var ask: String?
    @State private var target: Int?

    var body: some View {
        let bounds = store.env?.setpointBounds ?? 20...26
        let sent = store.env?.setpoint
        let value = min(max(target ?? sent ?? 22, bounds.lowerBound), bounds.upperBound)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "air.conditioner.horizontal.fill").font(.system(size: 16, weight: .bold))
                SectionTitle(text: "エアコン")
                Spacer()
                if store.sending { ProgressView().tint(Palette.ink) }
            }
            .foregroundStyle(Palette.ink)
            Text(store.env?.aircon ?? "—")
                .font(Fonts.maru(14)).foregroundStyle(Palette.ink)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(value == sent ? "暖房の設定" : "暖房の設定（まだ送っていない）")
                        .font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(value)").font(Fonts.number(46)).foregroundStyle(Palette.ink)
                            .contentTransition(.numericText(value: Double(value)))
                        Text("℃").font(Fonts.label(18, .heavy)).foregroundStyle(Palette.inkSoft)
                    }
                    .animation(.snappy, value: value)
                }
                Spacer()
                step("minus", to: value - 1, in: bounds)
                step("plus", to: value + 1, in: bounds)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Palette.paper.opacity(0.7), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .sensoryFeedback(.selection, trigger: value)

            HStack(spacing: 10) {
                big("\(value)℃ で暖房", "flame.fill", Palette.dusk, "heat")
                big("止める", "stop.fill", Palette.paper, "off")
            }
            .disabled(store.sending || (store.failing && !store.demo))
            Text("\(bounds.lowerBound)〜\(bounds.upperBound)℃ から選べます。母艦が自動でつけるときも この温度。赤外線で送るので、ついたかどうかは 温度の上がり方で見ます")
                .font(Fonts.maru(11)).foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .glass()
        .confirmationDialog(ask == "heat" ? "\(value)℃ で暖房を送りますか？" : "エアコンを止めますか？",
                            isPresented: Binding(get: { ask != nil }, set: { if !$0 { ask = nil } }),
                            titleVisibility: .visible) {
            Button(ask == "heat" ? "\(value)℃ で送る" : "止める") {
                let cmd = ask ?? ""
                Task {
                    await store.aircon(cmd, setpoint: cmd == "heat" ? value : nil)
                    if cmd == "heat", store.env?.setpoint == value { target = nil }
                }
            }
            Button("やめる", role: .cancel) {}
        } message: {
            Text(ask == "heat" ? "この温度は、母艦が自動でつけるときにも使います。部屋が\(bounds.upperBound)℃を超えているときは送りません" : "母艦がつけた暖房も、ここで止まります")
        }
        .sensoryFeedback(.success, trigger: store.sending) { old, new in old && !new }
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

    private func big(_ title: String, _ icon: String, _ fill: Color, _ cmd: String) -> some View {
        Button { ask = cmd } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .bold))
                Text(title).font(Fonts.maru(15))
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(SquishStyle())
    }
}
