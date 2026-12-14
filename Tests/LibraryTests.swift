import AppKit
import Foundation

/// Integration tests for the packaged artwork. No preference reads or global cursor writes.
@main struct LibraryTests {
  static func main() throws {
    guard CommandLine.arguments.count == 2 else {
      throw PointerProblem("Pass the Resources folder of a newly built app")
    }
    let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    let raw = try Data(contentsOf: root.appendingPathComponent("Library.plist"))
    let library = try PropertyListDecoder().decode(Library.self, from: raw)
    try L10n.load(root)
    try ensure(UILanguage.system.resolved(for: "zh-Hans-CA") == .chinese, "Chinese locale")
    try ensure(UILanguage.system.resolved(for: "en-US") == .english, "English locale")
    try ensure(UILanguage.system.resolved(for: "fr-CA") == .english, "Fallback locale")
    try ensure(UILanguage.chinese.resolved(for: "en-GB") == .chinese, "Manual override")
    L10n.choice = .english
    try ensure(Set(library.roleNotes.keys) == Set(mappings.map { $0.1 }).subtracting(["Arrow"]),
               "Missing role descriptions")
    for note in library.roleNotes.values {
      try ensure(!note.isEmpty && tr(note) != note, "Untranslated role description")
    }
    for item in library.choices {
      for text in [item.title, item.note, item.group] {
        try ensure(tr(text) != text && !tr(text).isEmpty, "Missing translation for " + item.id)
      }
    }
    try ensure(tr("已应用 · {0} / {1}", "A", "B") == "Active · A / B", "Translated format")
    L10n.choice = .chinese
    try ensure(tr("已应用 · {0} / {1}", "A", "B") == "已应用 · A / B", "Chinese format")
    L10n.choice = .system
    print("Passed macOS language resolution, catalog and message format checks.")
    let groups = Dictionary(grouping: library.choices, by: { $0.group })
    try ensure(groups.count == 6 && groups.values.allSatisfy { $0.count == 4 }, "Group sizes")
    try ensure(Set(library.choices.map { $0.id }).count == 24, "Duplicate choices")
    try ensure(Set(mappings.map { $0.0 }).count == 16, "Unexpected cursor aliases")
    var used = Set<String>()
    var motions = Set<[Data]>()
    for choice in library.choices {
      let options = Options(choice: choice.id)
      for scope in 0...2 {
        let roles = Set(mappings.filter { $0.2 <= scope }.map { $0.1 })
        try ensure(roles.count == [1, 5, 12][scope], "Scope mismatch")
      }
      for (_, role, _) in mappings {
        let id = options.fileKey(for: role)
        guard let icon = library.icons[id] else { throw PointerProblem("Missing " + id) }
        if role == "Arrow" {
          try ensure(id == choice.id && (0..<icon.frames).contains(choice.poster), id)
        }
        if !used.insert(id).inserted { continue }
        try ensure(icon.w == 38 && icon.h == 38, "Unexpected canvas " + id)
        try ensure(icon.frames == (id == "sky-still" ? 1 : 24), "Frame count " + id)
        let point: CGPoint
        switch role {
        case "Arrow", "Help", "AppStarting": point = CGPoint(x: 2, y: 2)
        case "Hand": point = CGPoint(x: 8, y: 2.5)
        default: point = CGPoint(x: 9, y: 9)
        }
        try ensure(icon.hot == point && icon.reps.count == 2, "Hotspot or representation " + id)
        for (i, image) in try icon.cg().enumerated() {
          try ensure(
            image.width == Int(icon.w) * (i + 1)
              && image.height == Int(icon.h) * icon.frames * (i + 1), "Strip size " + id)
          if role == "Arrow" { try checkArrow(image, frames: icon.frames, scale: i + 1) }
          if i == 1 {
            let motion = try checkCloud(image, frames: icon.frames, id: id)
            if role != "Arrow" {
              try ensure(motions.insert(motion).inserted, "Reused role animation " + id)
            }
          }
        }
        let url = root.appendingPathComponent(id + ".png")
        let image = try decode(Data(contentsOf: url))
        try ensure(image.width == 228 && image.height == image.width * icon.frames, "Preview " + id)
        for still in [false, true] {
          for edge in [false, true] {
            let prepared = try icon.ready(edge: edge, still: still)
            try prepared.validate()
            try ensure(
              prepared.hot == point && prepared.frames == (still ? 1 : icon.frames), "Variant " + id
            )
          }
        }
      }
    }
    try ensure(used == Set(library.icons.keys) && used.count == 46, "Unused or missing resources")
    try ensure(motions.count == 22, "Missing role animations")
    print("Passed visible cloud size and motion checks on all 1,081 frames.")
    print("Passed 24 designs, 12 roles, 46 sprites, 184 rendering variants and fixed arrow tips.")
  }
  // Follow the opaque connected component at the cloud center. Checking canvas
  // dimensions alone misses a small cloud rendered into a full-size canvas.
  static func checkCloud(_ image: CGImage, frames: Int, id: String) throws -> [Data] {
    let context = try bitmap(image)
    guard let bytes = context.data?.assumingMemoryBound(to: UInt8.self) else {
      throw PointerProblem("Bitmap access")
    }
    defer { withExtendedLifetime(context) {} }
    let w = image.width
    let seasonal = ["sky-sprout", "sky-bloom", "sky-maple", "sky-frost"].contains(id)
    var motion = [Data]()
    for frame in 0..<frames {
      let pixels = bytes.advanced(by: frame * w * context.bytesPerRow)
      let center = (w * 2 / 3) * (w + 1)
      var seen = [Bool](repeating: false, count: w * w)
      var pending = [center]
      seen[center] = true
      var area = 0
      while let p = pending.popLast() {
        let x = p % w, y = p / w
        try ensure(x > 0 && x < w - 1 && y > 0 && y < w - 1, "Clipped cloud " + id)
        area += 1
        for q in [p - 1, p + 1, p - w, p + w] where !seen[q] && pixels[4 * q + 3] >= 192 {
          seen[q] = true
          pending.append(q)
        }
      }
      // At 2× the Breeze silhouette covers about 1,258 pixels. Seasonal
      // ornaments may be connected to the body and contribute up to 110 more.
      let limit = seasonal ? 1390 : 1290
      try ensure((1225...limit).contains(area), "Cloud size \(id) frame \(frame): \(area)")
      // Exclude the upper-left glyph, including the animated progress dial.
      var body = Data()
      for y in (w / 3)..<w {
        body.append(pixels.advanced(by: 4 * (w * y + w / 2)), count: 2 * w)
      }
      motion.append(body)
    }
    try ensure(frames == 1 || Set(motion).count >= 12, "Missing cloud motion " + id)
    return motion
  }
  static func checkArrow(_ image: CGImage, frames: Int, scale: Int) throws {
    let context = try bitmap(image)
    guard let bytes = context.data?.assumingMemoryBound(to: UInt8.self) else {
      throw PointerProblem("Bitmap access")
    }
    defer { withExtendedLifetime(context) {} }
    let stride = context.bytesPerRow
    let offset = image.width * stride
    try ensure(bytes[2 * scale * stride + 2 * scale * 4 + 3] > 64, "Transparent arrow tip")
    for frame in 1..<frames {
      for y in 0..<(12 * scale) {
        let first = bytes.advanced(by: y * stride)
        try ensure(
          memcmp(first, first.advanced(by: frame * offset), 10 * scale * 4) == 0, "Arrow tip moved")
      }
    }
  }
}
