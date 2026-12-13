import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main struct DotCursorApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
  @StateObject private var model: Controls
  init() {
    do {
      L10n.choice = UILanguage.preference(in: .standard)
      if let resources = Bundle.main.resourceURL { try L10n.load(resources) }
      if commandLine(CommandLine.arguments.dropFirst().first ?? "") { exit(0) }
      let db = try Library.load()
      _model = StateObject(wrappedValue: Controls(db))
    } catch {
      let a = NSAlert(error: error)
      a.runModal()
      exit(1)
    }
  }
  var body: some Scene {
    Window("DotCursor", id: "main") {
      MainView(model: model).preferredColorScheme(.light)
    }
    .windowResizability(.contentSize)
    .defaultPosition(.center)
    .commands { CommandGroup(replacing: .newItem) {} }
  }
}
