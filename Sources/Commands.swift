import AppKit

func commandLine(_ key: String) -> Bool {
  guard
    [
      "--apply", "--cloud", "--breeze", "--hop", "--restore", "--status", "--preflight", "--static",
      "--simple",
    ].contains(key)
  else { return false }
  do {
    let lib = try Library.load()
    let engine = Engine(library: lib)
    switch key {
    case "--hop", "--breeze":
      var setting = engine.readActive() ?? Options(scope: 2, edge: false)
      setting.choice = key == "--hop" ? "sky-hop" : "sky-breeze"
      setting.still = false
      print("Applied", setting.choice, try engine.apply(setting))
    case "--cloud":
      print("Applied cloud", try engine.apply(Options(choice: "sky-idle", scope: 2, edge: false)))
    case "--apply": print("Applied", try engine.apply(Options()))
    case "--restore": print("Restored", try engine.apply(nil))
    case "--simple":
      print("Applied", try engine.apply(Options(choice: "sky-breeze", scope: 1, edge: false)))
    case "--static":
      print(
        "Applied",
        try engine.apply(Options(choice: "sky-still", scope: 0, edge: false, still: true)))
    case "--preflight":
      for (k, icon) in try engine.targets(Options()) {
        let base = try Icon.read(k)
        try base.checkLocally()
        print(k, brief(base), "→", brief(icon))
      }
    default: break
    }
    try engine.report()
    return true
  } catch {
    fputs((error.localizedDescription + "\n").cString(using: .utf8)!, stderr)
    exit(2)
  }
}
