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
        }
        if !id.hasPrefix("sky-role-") {
          let url = root.appendingPathComponent(id + ".png")
          let image = try decode(Data(contentsOf: url))
          try ensure(image.height == image.width * icon.frames, "Preview " + id)
        }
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
    print("Passed 24 designs, 12 roles, 46 sprites, 184 rendering variants and fixed arrow tips.")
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
