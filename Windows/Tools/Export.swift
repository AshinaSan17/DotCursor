// Generate a portable intermediate for Windows from the same rendered sprites as macOS.
import CoreGraphics
import Foundation
import ImageIO

struct Sprite: Decodable {
  let w, x, y, delay: Double
  let frames: Int
  let reps: [Data]
}
struct Library: Decodable { let icons: [String: Sprite] }
let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let out = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let lib = try PropertyListDecoder().decode(
  Library.self, from: Data(contentsOf: root.appendingPathComponent("Library.plist")))
let size = 128
let colors = CGColorSpace(name: CGColorSpace.sRGB)!
let flags = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
var specs = [[String: Any]]()
for name in lib.icons.keys.sorted() {
  let s = lib.icons[name]!
  let path = root.appendingPathComponent(name + ".png")
  let bytes =
    FileManager.default.fileExists(atPath: path.path) ? try Data(contentsOf: path) : s.reps.last!
  let sheet = CGImageSourceCreateImageAtIndex(
    CGImageSourceCreateWithData(bytes as CFData, nil)!, 0, nil)!
  precondition(sheet.height == s.frames * sheet.width)
  let scale = s.w / max(38, s.w)
  let width = CGFloat(size) * scale
  let canvas = CGContext(
    data: nil, width: size, height: size * s.frames, bitsPerComponent: 8, bytesPerRow: size * 4,
    space: colors, bitmapInfo: flags)!
  canvas.interpolationQuality = .high
  for i in 0..<s.frames {
    let im = sheet.cropping(
      to: CGRect(x: 0, y: i * sheet.width, width: sheet.width, height: sheet.width))!
    canvas.draw(
      im, in: CGRect(x: 0, y: CGFloat((s.frames - i) * size) - width, width: width, height: width))
  }
  let data = Data(bytes: canvas.data!, count: size * size * 4 * s.frames)
  try data.write(to: out.appendingPathComponent(name + ".bgra"))
  specs.append([
    "id": name, "x": s.x / max(38, s.w), "y": s.y / max(38, s.w), "count": s.frames,
    "ticks": Int((s.delay * Double(s.frames) * 60).rounded()),
  ])
}
try JSONSerialization.data(withJSONObject: specs, options: [.sortedKeys]).write(
  to: out.appendingPathComponent("specs.json"))
