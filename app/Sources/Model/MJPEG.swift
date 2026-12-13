import Foundation
import Observation
import UIKit

/// 母艦の /cam/<n>.mjpg を見る。最新の1枚だけを持ち、どこにも保存しない。
/// 画面から外れたら stop() で切る（切れると母艦は数秒でカメラを止める）
@Observable @MainActor
final class MJPEGStream {
    enum Phase: Equatable { case idle, connecting, live, failed(String) }

    var image: UIImage?
    /// いまの1枚を送ってきた URL（寄った所の切り出しは、URL でどこの1枚かが分かる）
    private(set) var source: URL?
    var phase: Phase = .idle
    private(set) var frames = 0

    @ObservationIgnored private var reader: Reader?
    @ObservationIgnored private var url: URL?
    @ObservationIgnored private var retry: Task<Void, Never>?
    @ObservationIgnored private var token = 0   // 何本目の流れか（前の流れの、遅れて届いた1枚を捨てる）

    func start(_ url: URL) {
        if self.url == url, reader != nil { return }
        stop()
        self.url = url
        phase = .connecting
        token += 1
        let t = token
        let r = Reader { [weak self] img in
            Task { @MainActor in self?.got(img, t) }
        } done: { [weak self] err in
            Task { @MainActor in self?.ended(err, t) }
        }
        reader = r
        r.open(url)
    }

    func stop() {
        retry?.cancel()
        retry = nil
        reader?.close()
        reader = nil
        url = nil
        if phase != .idle { phase = .idle }
    }

    private func got(_ img: UIImage, _ t: Int) {
        guard reader != nil, t == token else { return }
        image = img
        source = url
        frames += 1
        if phase != .live { phase = .live }
        #if DEBUG
        if frames == 1 || frames % 25 == 0 { print("[mjpeg] frames=\(frames) size=\(Int(img.size.width))x\(Int(img.size.height))") }
        #endif
    }

    /// 流れが切れた。母艦が再起動したときなどは、少し待って1回つなぎ直す
    private func ended(_ error: String?, _ t: Int) {
        guard let url, reader != nil, t == token else { return }
        reader = nil
        if frames == 0 || error != nil {
            phase = .failed(error ?? "映像が届いていない")
            image = nil
            source = nil
            return
        }
        retry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.frames = 0
            self?.start(url)
        }
    }

    /// 受け取りは裏のキューで。JPEG の始まり（FFD8）と終わり（FFD9）で切り出す
    private final class Reader: NSObject, URLSessionDataDelegate, @unchecked Sendable {
        private let onFrame: (UIImage) -> Void
        private let onDone: (String?) -> Void
        private var buffer = Data()
        private var session: URLSession?
        private var closed = false

        init(frame: @escaping (UIImage) -> Void, done: @escaping (String?) -> Void) {
            onFrame = frame
            onDone = done
        }

        func open(_ url: URL) {
            let cfg = URLSessionConfiguration.ephemeral
            cfg.timeoutIntervalForRequest = 15   // 次の1枚が15秒来なければ切る
            cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
            let q = OperationQueue()
            q.maxConcurrentOperationCount = 1
            session = URLSession(configuration: cfg, delegate: self, delegateQueue: q)
            session?.dataTask(with: url).resume()
        }

        func close() {
            closed = true
            session?.invalidateAndCancel()
            session = nil
        }

        func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
            guard !closed else { return }
            buffer.append(data)
            var latest: Data?
            while let soi = buffer.range(of: Data([0xFF, 0xD8])) {
                guard let eoi = buffer.range(of: Data([0xFF, 0xD9]), in: soi.upperBound..<buffer.endIndex) else {
                    buffer.removeSubrange(buffer.startIndex..<soi.lowerBound)   // 途中の1枚だけ残す
                    break
                }
                latest = buffer.subdata(in: soi.lowerBound..<eoi.upperBound)
                buffer.removeSubrange(buffer.startIndex..<eoi.upperBound)
            }
            if buffer.count > 4_000_000 { buffer.removeAll() }   // 壊れた流れで膨らませない
            if let latest, let img = UIImage(data: latest) { onFrame(img) }
        }

        func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            guard !closed else { return }
            let code = (task.response as? HTTPURLResponse)?.statusCode
            if let code, code != 200 { onDone("カメラが見つからない（\(code)）"); return }
            if let e = error as? URLError {
                onDone(e.code == .timedOut ? "映像が届いていない" : "Mac に とどかない")
            } else {
                onDone(nil)
            }
        }
    }
}
