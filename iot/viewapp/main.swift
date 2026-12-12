// Reptiles View：見る口（iot/view.py）を、カメラの許可を持つ専用アプリとして動かす殻。
//
// macOS のカメラの許可は「どのアプリから動いたか」に付く。view.py をターミナルや VS Code から動かすと、
// 許可がそのアプリ全体に付いてしまう。この殻だけが許可を持ち、子の python と ffmpeg はそれを引き継ぐ。
// 起動するとまず許可を確かめ（初回だけ「カメラへのアクセス」を聞かれる）、それから view.py を子として動かす。
// 映像は view.py が見ている人がいる間だけ撮る。保存しない。音は取らない。
import AVFoundation
import Foundation

let python = CommandLine.arguments.count > 2 ? CommandLine.arguments[1] : ""
let script = CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : ""
guard !python.isEmpty, !script.isEmpty else {
    FileHandle.standardError.write("使い方: ReptilesView <python> <view.py>\n".data(using: .utf8)!)
    exit(2)
}

func log(_ s: String) {
    FileHandle.standardError.write("[ReptilesView] \(s)\n".data(using: .utf8)!)
}

switch AVCaptureDevice.authorizationStatus(for: .video) {
case .authorized:
    log("カメラ: 許可あり")
case .notDetermined:
    let done = DispatchSemaphore(value: 0)
    AVCaptureDevice.requestAccess(for: .video) { ok in
        log("カメラ: \(ok ? "許可された" : "断られた")")
        done.signal()
    }
    done.wait()
default:
    log("カメラ: 許可なし（システム設定 > プライバシーとセキュリティ > カメラ で Reptiles View をオン）。温度だけ出す")
}

let child = Process()
child.executableURL = URL(fileURLWithPath: python)
child.arguments = ["-I", script]
child.environment = ProcessInfo.processInfo.environment
for sig in [SIGTERM, SIGINT] {
    signal(sig, SIG_IGN)
    let src = DispatchSource.makeSignalSource(signal: sig)
    src.setEventHandler { child.terminate() }
    src.resume()
    _ = Unmanaged.passRetained(src)
}
do {
    try child.run()
} catch {
    log("view.py を動かせない: \(error)")
    exit(1)
}
child.waitUntilExit()
exit(child.terminationStatus)
