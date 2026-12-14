import AppKit
import CryptoKit
import ImageIO

struct PointerProblem: LocalizedError {
  let msg: String
  init(_ m: String) { msg = m }
  var errorDescription: String? { msg }
}
func ensure(_ good: Bool, _ info: String) throws { if !good { throw PointerProblem(info) } }
func decode(_ data: Data) throws -> CGImage {
  guard let source = CGImageSourceCreateWithData(data as CFData, nil),
    let image = CGImageSourceCreateImageAtIndex(
      source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
  else { throw PointerProblem(tr("无法读取指针图像。")) }
  return image
}
func png(_ image: CGImage) throws -> Data {
  let bytes = NSMutableData()
  guard let d = CGImageDestinationCreateWithData(bytes, "public.png" as CFString, 1, nil)
  else { throw PointerProblem(tr("无法保存原始指针。")) }
  CGImageDestinationAddImage(d, image, nil)
  try ensure(CGImageDestinationFinalize(d), tr("原始指针编码失败。"))
  return bytes as Data
}
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func bitmap(_ source: CGImage) throws -> CGContext {
  let w = source.width
  let h = source.height
  guard
    let b = CGContext(
      data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: rgb,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
  else { throw PointerProblem(tr("无法处理指针像素。")) }
  b.setBlendMode(.copy)
  b.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
  return b
}
// The light keyline is behind the original pixels. Never sample into an adjacent animation frame.
func edged(_ image: CGImage, _ frames: Int) throws -> CGImage {
  let ctx = try bitmap(image)
  let w = image.width
  let h = image.height
  let side = h / frames
  guard let bytes = ctx.data?.assumingMemoryBound(to: UInt8.self) else {
    throw PointerProblem(tr("无法读取指针像素。"))
  }
  let a = (0..<(w * h)).map { Int(bytes[4 * $0 + 3]) }
  let opacity = w > 32 ? 178 : 116
  for y in 0..<h {
    for x in 0..<w {
      let i = y * w + x
      if a[i] == 255 { continue }
      var neighbor = 0
      if x > 0 { neighbor = max(neighbor, a[i - 1]) }
      if x < w - 1 { neighbor = max(neighbor, a[i + 1]) }
      if y % side > 0 { neighbor = max(neighbor, a[i - w]) }
      if y % side < side - 1 { neighbor = max(neighbor, a[i + w]) }
      let extra = (neighbor * opacity * (255 - a[i]) + 32512) / 65025
      if extra > 0 {
        for k in 0...3 { bytes[4 * i + k] = UInt8(min(255, Int(bytes[4 * i + k]) + extra)) }
      }
    }
  }
  guard let result = ctx.makeImage() else { throw PointerProblem(tr("无法生成浅色描边。")) }
  return result
}
struct Icon: Codable {
  let w, h, x, y: Double
  let frames: Int
  let delay: Double
  let reps: [Data]
  var size: CGSize { CGSize(width: w, height: h) }
  var hot: CGPoint { CGPoint(x: x, y: y) }
  func cg() throws -> [CGImage] { try reps.map { try decode($0) } }
  func ready(edge: Bool, still: Bool) throws -> Icon {
    if !edge && !still { return self }
    let n = still ? 1 : frames
    let output = try cg().map { image -> Data in
      var im = image
      if still && frames > 1,
        let top = image.cropping(
          to: CGRect(x: 0, y: 0, width: image.width, height: image.height / frames))
      {
        im = top
      }
      if edge { im = try edged(im, n) }
      return try png(im)
    }
    return Icon(w: w, h: h, x: x, y: y, frames: n, delay: still ? 0 : delay, reps: output)
  }
  func validate() throws {
    try ensure(
      (1...24).contains(frames) && (1...6).contains(reps.count) && w > 0 && w <= 128 && h > 0
        && h <= 128 && x >= 0 && x < min(w, 32) && y >= 0 && y < min(h, 32) && delay >= 0
        && delay <= 5 && (frames == 1 || delay > 0), tr("无法安全写回这个指针的格式。"))
    for rep in try cg() {
      try ensure(
        rep.height % frames == 0 && rep.width <= 1024 && rep.height <= 16384
          && abs(Double(rep.width) * h - Double(rep.height / frames) * w) < 0.01, tr("指针比例不符。"))
    }
  }
  static func read(_ key: String, fallback: Bool = true) throws -> Icon {
    var size = CGSize.zero
    var point = CGPoint.zero
    var count: UInt = 0
    var delay = 0.0
    let num: Int32 =
      (fallback && key.hasPrefix("com.apple.cursor."))
      ? Int32(key.split(separator: ".").last ?? "") ?? -1 : -1
    guard let images = dcImages(key, num, &size, &point, &count, &delay) as? [CGImage],
      !images.isEmpty
    else { throw PointerProblem(tr("无法读取 {0}。", key)) }
    return Icon(
      w: size.width, h: size.height, x: point.x, y: point.y, frames: Int(count), delay: delay,
      reps: try images.map(png))
  }
  func write(_ key: String, global: Bool) throws {
    try validate()
    let code = dcSubmit(key, global, size, hot, UInt(frames), delay, try cg())
    try ensure(code == 0, tr("系统没有接受 {0}（错误 {1}）。", key, code))
  }
  func signature() throws -> String {
    var hash = SHA256()
    let meta = [w, h, x, y, Double(frames), delay].map { String(Int(($0 * 10000).rounded())) }
      .joined(separator: ",")
    hash.update(data: Data(meta.utf8))
    for image in try cg() {
      let ctx = try bitmap(image)
      guard let bytes = ctx.data else { throw PointerProblem(tr("无法验证图像。")) }
      hash.update(data: Data("\(image.width)x\(image.height)".utf8))
      hash.update(data: Data(bytes: bytes, count: ctx.bytesPerRow * ctx.height))
    }
    return Data(hash.finalize()).base64EncodedString()
  }
  func checkLocally() throws {
    let key = "local.dotcursor.preflight"
    try write(key, global: false)
    let back = try Icon.read(key, fallback: false)
    try ensure(try signature() == back.signature(), tr("本机无法完整保留指针像素或定位点。"))
  }
}
struct Choice: Codable, Identifiable {
  let id, title, group, note: String
  let poster: Int
}
struct Library: Codable {
  let choices: [Choice]
  let icons: [String: Icon]
  let roleNotes: [String: String]
  static func load() throws -> Library {
    guard let url = Bundle.main.url(forResource: "Library", withExtension: "plist") else {
      throw PointerProblem(tr("未找到内置指针。"))
    }
    return try PropertyListDecoder().decode(Library.self, from: Data(contentsOf: url))
  }
}
struct Options: Codable, Equatable {
  var choice = "sky-breeze"
  var scope = 2
  var edge = false
  var still = false
  var hasWindRoles: Bool {
    [
      "sky-breeze", "sky-sail", "sky-grin", "sky-read", "sky-nod", "sky-wink", "sky-snug",
      "sky-sprout", "sky-bloom", "sky-maple", "sky-frost",
    ].contains(choice)
  }
  func fileKey(for role: String) -> String {
    if role == "Arrow" { return choice }
    return (hasWindRoles ? "sky-wind-" : "sky-role-") + role
  }
}
let mappings: [(String, String, Int)] = [
  ("Arrow", "Arrow", 0), ("ArrowS", "Arrow", 0), ("13", "Hand", 1), ("3", "No", 1),
  ("4", "AppStarting", 1), ("40", "Help", 1),
  ("IBeam", "IBeam", 2), ("IBeamS", "IBeam", 2), ("20", "Crosshair", 2), ("39", "SizeAll", 2),
  ("19", "SizeWE", 2), ("28", "SizeWE", 2), ("23", "SizeNS", 2), ("32", "SizeNS", 2),
  ("30", "SizeNESW", 2), ("34", "SizeNWSE", 2),
]
func systemName(_ key: String) -> String {
  (Int(key) == nil ? "com.apple.coregraphics." : "com.apple.cursor.") + key
}
func brief(_ icon: Icon) -> String {
  "\(icon.w)×\(icon.h) (\(icon.x),\(icon.y)) \(icon.frames)f \(String(format:"%.4f",icon.delay)) \(icon.reps.count) reps"
}

struct ChangeSet: Codable {
  var session: String
  var originals: [String: Icon]
  var fingerprint: [String: [String]]
  var active: Options?
}
struct Engine {
  let library: Library
  var session: String { dcSession() ?? "" }
  var file: URL {
    FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("DotCursor", isDirectory: true)
      .appendingPathComponent("Before.plist")
  }
  var names: [String] { mappings.map { systemName($0.0) } }
  func saved() throws -> ChangeSet? {
    guard FileManager.default.fileExists(atPath: file.path) else { return nil }
    let log = try PropertyListDecoder().decode(ChangeSet.self, from: Data(contentsOf: file))
    guard !session.isEmpty, session == log.session else { return nil }
    try ensure(Set(log.originals.keys).isSubset(of: Set(names)), tr("备份内容与本版本不匹配。"))
    return log
  }
  func store(_ value: ChangeSet) throws {
    let fm = FileManager.default
    try fm.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o700])
    let serializer = PropertyListEncoder()
    serializer.outputFormat = .binary
    try serializer.encode(value).write(to: file, options: .atomic)
    try ensure(try saved()?.originals.count == value.originals.count, tr("未能核对恢复文件。"))
  }
  func readActive() -> Options? {
    guard let log = try? saved(), let o = log.active,
      let current = try? Icon.read(systemName("ArrowS")).signature(),
      log.fingerprint[systemName("ArrowS")]?.contains(current) == true
    else { return nil }
    return o
  }
  func targets(_ options: Options) throws -> [String: Icon] {
    var list = [String: Icon]()
    var cache = [String: Icon]()
    try ensure(
      (0...2).contains(options.scope)
        && library.choices.contains(where: { $0.id == options.choice }), tr("请重新选择指针。"))
    for (short, role, minScope) in mappings where options.scope >= minScope {
      let asset = options.fileKey(for: role)
      if cache[asset] == nil {
        guard let ic = library.icons[asset] else { throw PointerProblem(tr("缺少 {0} 素材。", role)) }
        let icon = try ic.ready(edge: options.edge, still: options.still)
        try icon.checkLocally()
        cache[asset] = icon
      }
      list[systemName(short)] = cache[asset]
    }
    return list
  }
  func apply(_ options: Options?) throws -> Int {
    try ensure(dcAvailable() && !session.isEmpty, tr("请在已登录的 Mac 桌面打开应用。当前系统的指针接口不可用。"))
    let prev = try saved()
    if options == nil && prev == nil { return 0 }
    let plan = try options.map(targets) ?? [:]
    var log = prev ?? ChangeSet(session: session, originals: [:], fingerprint: [:], active: nil)
    var before = [String: Icon]()
    var desired = [String: Icon]()
    var expecting = [String: String]()
    var next = ChangeSet(session: session, originals: [:], fingerprint: [:], active: options)
    for key in names where plan[key] != nil || log.originals[key] != nil {
      let live = try Icon.read(key)
      let known = try live.signature()
      let mine = log.fingerprint[key]?.contains(known) == true
      let original = (mine ? log.originals[key] : nil) ?? live
      if let now = plan[key] {
        try original.checkLocally()
        let result = try now.signature()
        next.originals[key] = original
        next.fingerprint[key] = [result]
        log.originals[key] = original
        log.fingerprint[key] = (mine ? log.fingerprint[key] ?? [] : []) + [result]
        if result != known {
          desired[key] = now
          expecting[key] = result
          before[key] = live
        }
      } else if mine {
        try original.checkLocally()
        desired[key] = original
        expecting[key] = try original.signature()
        before[key] = live
      }
    }
    // Save before the first global write. A crash can leave either the old or new value.
    try store(log)
    var pending = [String]()
    do {
      for key in names.reversed() where desired[key] != nil {
        guard let icon = desired[key] else { continue }
        try icon.write(key, global: true)
        pending.append(key)
      }
      if !pending.isEmpty { dcRefresh() }
      for key in pending {
        let verify = try Icon.read(key, fallback: false).signature()
        try ensure(verify == expecting[key], tr("未能验证 {0} 的图像和点击位置。", key))
      }
      try store(next)
    } catch {
      let problem = error.localizedDescription
      var failed = false
      for key in pending.reversed() {
        do {
          if let prior = before[key] {
            try prior.write(key, global: true)
            let result = try Icon.read(key, fallback: false).signature()
            if result != (try prior.signature()) { failed = true }
          }
        } catch { failed = true }
      }
      dcRefresh()
      if failed { throw PointerProblem(problem + tr(" 请点“恢复系统指针”，或在保存工作后注销并重新登录。")) }
      if let prev {
        try? store(prev)
      } else {
        try? store(ChangeSet(session: session, originals: [:], fingerprint: [:], active: nil))
      }
      throw PointerProblem(problem + tr(" 已撤回本次更改。"))
    }
    return options == nil ? pending.count : plan.count
  }
  func report() throws {
    let log = try saved()
    print("profile", readActive()?.choice ?? "system", "backups", log?.originals.count ?? 0)
    for k in names {
      let v = try Icon.read(k)
      let sig = try v.signature()
      print(
        k, brief(v), sig.prefix(12),
        (log?.fingerprint[k]?.contains(sig) == true ? "DotCursor" : "original / other"))
    }
    let c = NSCursor.currentSystem
    print("live pointer", c?.image.size as Any, c?.hotSpot as Any)
  }
}
