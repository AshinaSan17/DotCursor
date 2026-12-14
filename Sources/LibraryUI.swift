import AppKit
import SwiftUI

let iris = Color(red: 0.275, green: 0.37, blue: 0.81)
let inkColor = Color(red: 0.126, green: 0.171, blue: 0.296)
let cloudTint = Color(red: 0.894, green: 0.924, blue: 1)
let scopes = ["仅箭头", "常用", "全套"]
let categories = ["灵动", "四季", "互动", "日常", "表情", "玩耍"]
let logo = Bundle.main.url(forResource: "Dot", withExtension: "png").flatMap {
  NSImage(contentsOf: $0)
}
let compactRoles = ["箭头", "链接", "禁止", "加载", "帮助", "文本", "十字", "四向", "水平", "垂直", "斜向 ↘", "斜向 ↗"]
let roleLabels = [
  ("Arrow", "箭头"), ("Hand", "链接"), ("No", "禁止"), ("AppStarting", "后台加载"), ("Help", "帮助"),
  ("IBeam", "文本"), ("Crosshair", "十字"), ("SizeAll", "移动"), ("SizeWE", "左右缩放"), ("SizeNS", "上下缩放"),
  ("SizeNWSE", "对角缩放 ↘"), ("SizeNESW", "对角缩放 ↗"),
]

func framesOf(_ sheet: CGImage, _ count: Int) -> [CGImage] {
  let h = sheet.height / count
  return (0..<count).compactMap {
    sheet.cropping(to: CGRect(x: 0, y: $0 * h, width: sheet.width, height: h))
  }
}
struct Film {
  var frames: [CGImage] = []
  var seconds: Double = 0.1
  var length: Double { seconds * Double(frames.count) }
  init() {}
  init(_ icon: Icon) throws {
    guard let data = icon.reps.last else { throw PointerProblem(tr("无法生成预览。")) }
    frames = framesOf(try decode(data), icon.frames)
    seconds = max(icon.delay, 1.0 / 60)
  }
}

@MainActor final class Controls: ObservableObject {
  let engine: Engine
  private let languageDefaults: UserDefaults?
  @Published var language = L10n.choice {
    didSet {
      L10n.choice = language
      if let languageDefaults { language.save(in: languageDefaults) }
    }
  }
  @Published var selected = Options(choice: "sky-breeze", scope: 2, edge: false)
  @Published var active: Options?
  @Published var tab = "灵动"
  @Published var role = "Arrow"
  @Published var preview = Film()
  @Published var update = ""
  @Published var issue = ""
  @Published var busy = false
  @Published var trueSize = false
  @Published var dark = false
  @Published var showGuide = false
  var thumbnails = [String: CGImage]()
  var movies = [String: Film]()
  var current: Choice {
    engine.library.choices.first(where: { $0.id == selected.choice }) ?? engine.library.choices[0]
  }
  var motionNote: String { engine.library.roleNotes[role] ?? current.note }
  var roleTitle: String { tr(roleLabels.first(where: { $0.0 == role })?.1 ?? "箭头") }
  func canvasSize(_ id: String) -> CGFloat { CGFloat(engine.library.icons[id]?.w ?? 38) }
  var previewSize: CGFloat { canvasSize(selected.fileKey(for: role)) * (trueSize ? 1 : 3.87) }
  var roleCount: Int { [1, 5, 12][selected.scope] }
  var list: [Choice] { engine.library.choices.filter { $0.group == tab } }
  func title(_ k: String) -> String {
    tr(engine.library.choices.first(where: { $0.id == k })?.title ?? "白云")
  }
  var activeDescription: String {
    guard let a = active else { return tr("系统指针") }
    return tr("已应用 · {0} / {1}", title(a.choice), tr(scopes[a.scope]))
  }
  init(_ db: Library, defaults: UserDefaults? = .standard, testing: Bool = false) {
    languageDefaults = defaults
    engine = Engine(library: db)
    let original = testing ? nil : engine.readActive()
    if let existing = original, (0...2).contains(existing.scope), db.icons[existing.choice] != nil {
      active = existing
      selected = existing
      tab = db.choices.first(where: { $0.id == existing.choice })?.group ?? "灵动"
    } else if !testing && NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
      selected.still = true
    }
    for record in db.choices {
      guard let data = db.icons[record.id], let sheet = try? Film(data), !sheet.frames.isEmpty
      else { continue }
      movies[record.id] = sheet
      thumbnails[record.id] = sheet.frames[min(record.poster, sheet.frames.count - 1)]
    }
    for id in db.icons.keys where id.hasPrefix("sky-wind-") || id.hasPrefix("sky-role-") {
      if let icon = db.icons[id], let frame = try? Film(icon).frames.first {
        thumbnails[id] = frame
      }
    }
    refresh()
  }
  func refresh() {
    if !roleLabels.prefix(roleCount).contains(where: { $0.0 == role }) { role = "Arrow" }
    let key = selected.fileKey(for: role)
    guard let icon = engine.library.icons[key] else { return }
    do {
      if !trueSize && !selected.edge,
        let url = Bundle.main.url(forResource: key, withExtension: "png")
      {
        let sheet = try decode(Data(contentsOf: url))
        var movie = Film()
        let frames = framesOf(sheet, icon.frames)
        movie.frames = selected.still ? Array(frames.prefix(1)) : frames
        movie.seconds = max(icon.delay, 1.0 / 60)
        preview = movie
      } else {
        preview = try Film(icon.ready(edge: selected.edge, still: selected.still))
      }
    } catch { issue = error.localizedDescription }
  }
  func change(_ choice: Choice) {
    role = "Arrow"
    selected.choice = choice.id
    update = ""
    refresh()
  }
  func setTheme(_ restore: Bool) {
    if busy { return }
    busy = true
    update = restore ? "正在恢复…" : "正在应用…"
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.045) { [self] in
      defer { busy = false }
      do {
        let count = try engine.apply(restore ? nil : selected)
        active = engine.readActive()
        update = restore ? (count > 0 ? "已恢复更换前的指针" : "当前没有需要恢复的指针") : "已应用，关闭窗口后仍然生效"
        if let window = NSApp.keyWindow { window.resetCursorRects() }
        NSCursor.arrow.set()
      } catch {
        issue = error.localizedDescription
        update = ""
      }
    }
  }
}

struct MotionView: View {
  let film: Film
  let scale: CGFloat
  @State private var start = Date()
  var body: some View {
    if film.frames.count > 1 {
      TimelineView(.periodic(from: start, by: film.seconds)) { t in
        let idx = Int(max(0, t.date.timeIntervalSince(start)) / film.seconds) % film.frames.count
        sprite(film.frames[idx])
      }
    } else if let first = film.frames.first {
      sprite(first)
    }
  }
  private func sprite(_ i: CGImage) -> some View {
    Image(decorative: i, scale: 1).resizable().interpolation(.high).frame(
      width: scale, height: scale)
  }
}

struct Dots: View {
  let dark: Bool
  var body: some View {
    ZStack {
      LinearGradient(
        colors: dark
          ? [
            Color(red: 0.22, green: 0.28, blue: 0.42), Color(red: 0.099, green: 0.117, blue: 0.213),
          ]
          : [
            Color(red: 0.863, green: 0.948, blue: 1), Color(red: 0.797, green: 0.868, blue: 1),
            Color(red: 0.902, green: 0.858, blue: 1),
          ], startPoint: .topLeading, endPoint: .bottomTrailing)
      Canvas { context, size in
        var p = Path()
        for i in stride(from: 11.0, to: size.width, by: 16.0) {
          for j in stride(from: 11.0, to: size.height, by: 16.0) {
            p.addEllipse(in: CGRect(x: i, y: j, width: 1.45, height: 1.45))
          }
        }
        context.fill(p, with: .color((dark ? Color.white : iris).opacity(0.16)))
      }
    }
  }
}

struct Stage: View {
  @ObservedObject var model: Controls
  var body: some View {
    ZStack {
      Dots(dark: model.dark)
      MotionView(film: model.preview, scale: model.previewSize)
        .id(model.selected.choice + model.role + "\(model.selected.still)")
        .offset(x: model.trueSize ? 0 : 5, y: model.trueSize ? 0 : 4)
      VStack {
        HStack {
          Text(model.role == "Arrow" ? model.title(model.selected.choice) : model.roleTitle)
            .font(.system(size: 16, weight: .semibold))
          Spacer()
          Button {
            model.trueSize.toggle()
            model.refresh()
          } label: {
            Text(tr(model.trueSize ? "放大预览" : "原尺寸")).font(.system(size: 11, weight: .medium))
              .padding(.horizontal, 10).frame(height: 28)
              .background(.white.opacity(model.dark ? 0.14 : 0.66), in: Capsule())
          }.buttonStyle(.plain).help(tr("按系统默认比例查看指针，或放大观察细节"))
          Button {
            model.dark.toggle()
          } label: {
            Image(systemName: model.dark ? "sun.max.fill" : "moon.fill")
              .font(.system(size: 14)).frame(width: 30, height: 30)
              .background(.white.opacity(model.dark ? 0.14 : 0.66), in: Circle())
          }.buttonStyle(.plain).help(tr(model.dark ? "切换到浅色背景" : "切换到深色背景")).accessibilityLabel(
            tr("切换预览背景"))
        }
        Spacer()
        HStack(spacing: 8) {
          Menu {
            ForEach(Array(roleLabels.prefix(model.roleCount)), id: \.0) { pair in
              Button(tr(pair.1)) {
                model.role = pair.0
                model.refresh()
              }
            }
          } label: {
            HStack(spacing: 5) {
              Text(model.roleTitle)
              if model.roleCount > 1 {
                Image(systemName: "chevron.up.chevron.down").font(
                  .system(size: 9, weight: .semibold))
              }
            }.font(.system(size: 12, weight: .medium)).padding(.horizontal, 11).frame(height: 27)
              .background(.white.opacity(model.dark ? 0.14 : 0.7), in: Capsule())
          }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().tint(
            model.dark ? Color(white: 0.94) : iris
          ).disabled(model.roleCount == 1).id(model.language)
          Spacer()
          Text(
            model.preview.frames.count == 1
              ? tr("静态") : tr("{0} 秒循环", String(format: "%.2f", model.preview.length))
          )
          .font(.system(size: 11, weight: .medium)).monospacedDigit().opacity(0.73)
        }
      }.padding(14)
    }.foregroundStyle(model.dark ? Color.white : inkColor)
      .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
  }
}

struct Presets: View {
  @ObservedObject var model: Controls
  @State private var hover = ""
  @Environment(\.accessibilityReduceMotion) private var reducedMotion
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .firstTextBaseline) {
        Text(tr("白云动效")).font(.system(size: 16, weight: .semibold))
        Spacer()
        Text(tr("{0} 个系列  ·  {1} 款", categories.count, model.engine.library.choices.count))
          .font(.system(size: 12)).foregroundStyle(.secondary)
      }
      HStack(spacing: 4) {
        ForEach(categories, id: \.self) { x in
          let on = x == model.tab
          Button {
            model.tab = x
            if let first = model.list.first,
              !model.list.contains(where: { $0.id == model.selected.choice })
            {
              model.change(first)
            }
          } label: {
            Text(tr(x)).lineLimit(1).minimumScaleFactor(0.88).font(.system(size: 13, weight: on ? .semibold : .regular))
              .foregroundStyle(on ? iris : inkColor)
              .frame(maxWidth: .infinity).frame(height: 29)
              .background(on ? Color.white : Color.clear, in: RoundedRectangle(cornerRadius: 8))
              .contentShape(Rectangle())
          }
          .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
          .accessibilityLabel(tr("{0}系列", tr(x)))
        }
      }.padding(3).background(
        Color(red: 0.898, green: 0.918, blue: 0.968), in: RoundedRectangle(cornerRadius: 11))
      HStack(spacing: 9) { ForEach(model.list) { c in cell(c) } }
      Text(tr(model.selected.still ? "已关闭动画，应用时保留每款的第一帧。" : model.motionNote))
        .font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
      Divider().padding(.vertical, 1)
      HStack {
        Text(tr("指针预览")).font(.system(size: 14, weight: .semibold))
        Spacer()
        Text(tr(model.roleCount == 12 ? "点选图标查看动作" : "灰色图标保留系统指针"))
          .font(.system(size: 11)).foregroundStyle(.secondary)
      }
      LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 6), spacing: 7)
      {
        ForEach(roleLabels.indices, id: \.self) { i in roleButton(i) }
      }
    }
  }
  func roleButton(_ i: Int) -> some View {
    let (role, label) = roleLabels[i]
    let id = model.selected.fileKey(for: role)
    let on = model.role == role
    let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
    let size = model.canvasSize(id) * 0.93
    return Button {
      model.role = role
      model.refresh()
    } label: {
      VStack(spacing: 1) {
        if let img = model.thumbnails[id] {
          Image(decorative: img, scale: 1).resizable().interpolation(.high)
            .frame(width: size, height: size).frame(height: 36)
        }
        Text(tr(compactRoles[i])).lineLimit(1).minimumScaleFactor(0.85).font(.system(size: 11, weight: on ? .semibold : .regular))
          .foregroundStyle(on ? iris : inkColor)
      }
      .frame(maxWidth: .infinity).frame(height: 64)
      .background(on ? cloudTint : .white, in: shape)
      .overlay(
        shape.strokeBorder(
          on ? iris : (hover == id + "-role" ? iris.opacity(0.55) : .black.opacity(0.06)),
          lineWidth: on ? 1.5 : 1)
      )
      .contentShape(shape)
    }.buttonStyle(.plain)
      .onHover { hover = $0 ? id + "-role" : "" }
      .disabled(i >= model.roleCount).opacity(i >= model.roleCount ? 0.36 : 1)
      .accessibilityLabel(tr("预览{0}", tr(label))).accessibilityAddTraits(on ? .isSelected : [])
      .help(tr(i >= model.roleCount ? "切换应用范围即可预览{0}" : "预览{0}", tr(label)))
  }
  func cell(_ c: Choice) -> some View {
    let on = model.selected.choice == c.id
    let iconSize = model.canvasSize(c.id) * 1.53
    let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
    return Button {
      model.change(c)
    } label: {
      VStack(spacing: 3) {
        Group {
          if hover == c.id, !model.selected.still, !reducedMotion, let movie = model.movies[c.id] {
            MotionView(film: movie, scale: iconSize)
          } else if let img = model.thumbnails[c.id] {
            Image(decorative: img, scale: 1).resizable().interpolation(.high).frame(
              width: iconSize, height: iconSize)
          }
        }.frame(height: 60).offset(x: 1, y: 1)
        Text(tr(c.title)).font(.system(size: 13, weight: on ? .semibold : .regular))
          .foregroundStyle(on ? iris : inkColor)
      }
      .frame(maxWidth: .infinity).frame(height: 97)
      .background(on ? cloudTint : Color.white, in: shape)
      .overlay(
        shape.strokeBorder(
          on ? iris : (hover == c.id ? iris.opacity(0.5) : inkColor.opacity(0.08)),
          lineWidth: on ? 1.7 : 1)
      )
      .overlay(alignment: .topTrailing) {
        if on {
          Image(systemName: "checkmark.circle.fill").foregroundStyle(iris).font(.system(size: 13))
            .padding(6)
        }
      }
      .contentShape(shape)
    }.buttonStyle(.plain).onHover { hover = $0 ? c.id : "" }
      .accessibilityLabel(tr(c.title)).accessibilityAddTraits(on ? .isSelected : []).help(tr(c.note))
  }
}
struct Details: View {
  @ObservedObject var model: Controls
  let copy = [
    "只替换普通箭头，其余位置沿用系统指针。", "替换箭头、链接、禁止、加载和帮助。文本与绘图时保留系统指针。", "含文本、十字、四向移动和四种缩放指针。系统彩虹球保持原样。",
  ]
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(tr("应用范围")).font(.system(size: 14, weight: .semibold))
        Spacer()
        Text(tr(model.roleCount == 1 ? "1 种指针" : "{0} 种指针", model.roleCount)).foregroundStyle(.secondary).font(.system(size: 12))
      }
      Picker(tr("应用范围"), selection: $model.selected.scope) {
        ForEach(scopes.indices, id: \.self) { i in Text(tr(scopes[i])).tag(i) }
      }.pickerStyle(.segmented).labelsHidden()
        // AppKit caches the segmented control's labels until its identity changes.
        .id(model.language)
      Text(tr(copy[model.selected.scope])).font(.system(size: 12)).foregroundStyle(.secondary)
        .lineSpacing(2).frame(maxWidth: .infinity, minHeight: 37, alignment: .topLeading).fixedSize(
          horizontal: false, vertical: true)
      HStack(spacing: 15) {
        Toggle(tr("浅色描边"), isOn: $model.selected.edge).help(tr("提高深色背景上的可见度"))
        Spacer()
        Toggle(tr("关闭动画"), isOn: $model.selected.still).help(tr("全部指针仅显示第一帧"))
      }.toggleStyle(.switch).controlSize(.small).font(.system(size: 13))
    }
  }
}
struct MainView: View {
  @ObservedObject var model: Controls
  @Environment(\.colorScheme) var scheme
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 13) {
        if let logo { Image(nsImage: logo).resizable().frame(width: 36, height: 36) }
        Text("DotCursor").font(.system(size: 25, weight: .bold, design: .rounded)).kerning(-0.5)

        Spacer()
        Circle().fill(
          model.active == nil ? Color.secondary : Color(red: 0.10, green: 0.66, blue: 0.40)
        ).frame(width: 7, height: 7)
        Text(model.activeDescription).font(.system(size: 12, weight: .medium)).foregroundStyle(
          .secondary
        ).padding(.leading, -6)
        Menu {
          Picker(tr("语言"), selection: $model.language) {
            ForEach(UILanguage.allCases, id: \.self) { language in
              Text(language.name).tag(language)
            }
          }.pickerStyle(.inline).labelsHidden()
        } label: {
          HStack(spacing: 5) {
            Image(systemName: "globe")
            Text(L10n.effective.name)
            Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold))
          }.font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 11).frame(height: 28)
            .background(.white.opacity(0.84), in: Capsule())
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
          .id(model.language)
          .accessibilityLabel(tr("语言")).accessibilityValue(L10n.effective.name)
          .help("Language · 简体中文 / English")
        Button {
          model.showGuide = true
        } label: {
          Image(systemName: "questionmark.circle").font(.system(size: 17))
        }.buttonStyle(.plain).help(tr("关于 DotCursor 与使用说明"))
      }.padding(.bottom, 20)
      HStack(alignment: .top, spacing: 24) {
        VStack(spacing: 19) {
          Stage(model: model).frame(height: 228)
          Details(model: model)
        }.frame(width: 298)
        Divider()
        Presets(model: model)
      }.frame(height: 398)
      Divider().padding(.top, 18).padding(.bottom, 16)
      HStack(spacing: 12) {
        if model.busy { ProgressView().controlSize(.small) }
        Text(tr(model.update.isEmpty ? "重启或注销后，打开 DotCursor 重新应用。" : model.update))
          .font(.system(size: 12)).foregroundStyle(.secondary)
        Spacer()
        Button(tr("恢复系统指针")) { model.setTheme(true) }
          .keyboardShortcut("r", modifiers: .command).controlSize(.large)
        Button {
          model.setTheme(false)
        } label: {
          Text(tr("应用指针")).frame(minWidth: 80)
        }.buttonStyle(.borderedProminent).tint(iris).controlSize(.large).keyboardShortcut(
          .defaultAction)
      }
    }.padding(.horizontal, 26).padding(.bottom, 23).padding(.top, 14)
      .frame(width: 834)
      .background(
        LinearGradient(
          colors: [
            Color(red: 0.966, green: 0.981, blue: 1), Color(red: 0.957, green: 0.96, blue: 0.992),
          ], startPoint: .topLeading, endPoint: .bottomTrailing)
      )
      .foregroundStyle(inkColor)
      .disabled(model.busy)
      .onChange(of: model.selected) { _, _ in
        model.update = ""
        model.refresh()
      }
      .tint(iris)
      .sheet(isPresented: $model.showGuide) { Guide(model: model) }
      .alert(
        tr("指针更改未完成"),
        isPresented: Binding(get: { !model.issue.isEmpty }, set: { _ in model.issue = "" })
      ) {
        Button(tr("好")) { model.issue = "" }
      } message: {
        Text(model.issue)
      }
  }
}

struct Guide: View {
  @ObservedObject var model: Controls
  @Environment(\.dismiss) var dismiss
  var body: some View {
    VStack(alignment: .leading, spacing: 17) {
      HStack(spacing: 10) {
        if let logo { Image(nsImage: logo).resizable().frame(width: 33, height: 33) }
        Text("DotCursor").font(.system(size: 22, weight: .bold, design: .rounded))
        Spacer()
        Text(tr("白云指针  ·  2.2")).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
      }
      ZStack {
        Dots(dark: false)
        HStack {
          ForEach(model.list) { c in
            VStack(spacing: 7) {
              if let film = model.movies[c.id] {
                if model.selected.still || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
                {
                  if let first = film.frames.first {
                    Image(decorative: first, scale: 1).resizable().frame(width: 58, height: 58)
                  }
                } else {
                  MotionView(film: film, scale: 58)
                }
              }
              Text(tr(c.title)).font(.system(size: 12, weight: .medium))
            }.frame(maxWidth: .infinity)
          }
        }.padding(.horizontal, 12)
      }.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)).frame(height: 120)
      Group {
        Text(tr("先选一朵云，再点下方的指针图标看动作。点“原尺寸”可以按默认大小预览。确认喜欢后，点“应用指针”。"))
        Text(tr("写字或画图时想保留系统指针，可以选“常用”。选“全套”还能看到文本、四向移动和缩放时的动作。"))
        Text(tr("按 ⌘R 可恢复更换前的指针。关闭窗口后效果仍在，注销或重启后需要重新应用。"))
        Text(tr("DotCursor 通过 macOS 非公开接口更换当前会话的指针，系统更新后可能失效。部分应用会显示自己的指针。"))
      }.font(.system(size: 13)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
      HStack {
        Text(tr("无需常驻后台")).font(.system(size: 12)).foregroundStyle(.secondary)
        Spacer()
        Button(tr("完成")) { dismiss() }.keyboardShortcut(.defaultAction).controlSize(.large)
      }
    }.frame(width: 448).padding(24).tint(iris).preferredColorScheme(.light)
  }
}
