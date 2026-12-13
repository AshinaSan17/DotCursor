import Foundation

enum UILanguage: String, CaseIterable {
  case system, chinese = "zh-Hans", english = "en"

  static let preferenceKey = "DotCursorLanguage"
  static func preference(in defaults: UserDefaults) -> Self {
    UILanguage(rawValue: defaults.string(forKey: preferenceKey) ?? "") ?? .system
  }
  func save(in defaults: UserDefaults) {
    if self == .system { defaults.removeObject(forKey: Self.preferenceKey) }
    else { defaults.set(rawValue, forKey: Self.preferenceKey) }
  }
  func resolved(for preferred: String) -> Self {
    guard self == .system else { return self }
    let code = preferred.lowercased().prefix { $0 != "-" && $0 != "_" }
    return code == "zh" ? .chinese : .english
  }
  var name: String {
    switch self {
    case .system: return tr("跟随系统")
    case .chinese: return "简体中文"
    case .english: return "English"
    }
  }
}

// Translate display text only. Keep the artwork IDs, group keys and backups language independent.
enum L10n {
  static var choice = UILanguage.system
  static let systemLanguage = Locale.preferredLanguages.first ?? "en"
  static var effective: UILanguage { choice.resolved(for: systemLanguage) }
  static var english = [String: String]()

  static func load(_ resources: URL) throws {
    let data = try Data(contentsOf: resources.appendingPathComponent("en.json"))
    english = try JSONDecoder().decode([String: String].self, from: data)
  }
}

func tr(_ chinese: String, _ values: CustomStringConvertible...) -> String {
  var text = L10n.effective == .english ? L10n.english[chinese] ?? chinese : chinese
  for (index, value) in values.enumerated() {
    text = text.replacingOccurrences(of: "{\(index)}", with: value.description)
  }
  return text
}
