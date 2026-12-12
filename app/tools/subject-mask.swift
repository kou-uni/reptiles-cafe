// 絵の「主役」の形を Mac の Vision で取り出し、白黒の型（PNG）に書く。
// 使い方: swift tools/subject-mask.swift <入力画像> <出力PNG>
// 主役が複数いるときは、1体ずつの型も <出力>-1.png, -2.png … に書く（番号は Vision の順）
// 切り抜き本体は tools/cut-critters.py（この型と、背景より暗い所を合わせて使う）
import AppKit
import CoreImage
import Vision

let args = CommandLine.arguments
guard args.count == 3, let src = NSImage(contentsOfFile: args[1]),
      let cg = src.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    FileHandle.standardError.write("使い方: swift subject-mask.swift <入力画像> <出力PNG>\n".data(using: .utf8)!)
    exit(2)
}
let handler = VNImageRequestHandler(cgImage: cg)
let req = VNGenerateForegroundInstanceMaskRequest()
try handler.perform([req])
guard let obs = req.results?.first else {
    FileHandle.standardError.write("主役が見つからない: \(args[1])\n".data(using: .utf8)!)
    exit(1)
}
let ctx = CIContext()
func write(_ instances: IndexSet, _ path: String) throws -> CGImage {
    let buf = try obs.generateScaledMaskForImage(forInstances: instances, from: handler)
    let ci = CIImage(cvPixelBuffer: buf)
    guard let out = ctx.createCGImage(ci, from: ci.extent) else { exit(1) }
    try NSBitmapImageRep(cgImage: out).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    return out
}
let all = try write(obs.allInstances, args[2])
if obs.allInstances.count > 1 {
    let base = (args[2] as NSString).deletingPathExtension
    for i in obs.allInstances { _ = try write(IndexSet(integer: i), "\(base)-\(i).png") }
}
print("型: \(args[2]) \(all.width)x\(all.height) 主役 \(obs.allInstances.count)")
