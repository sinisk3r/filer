import SwiftUI

/// The tabs. To add one: add a case, its title and symbol, and its view in
/// `RootView.page`.
enum Screen: String, CaseIterable, Identifiable {
    case home, next, find, rules
    var id: String { rawValue }
    var title: String {
        switch self { case .home: "Home"; case .next: "Up next"; case .find: "Find"; case .rules: "Rules" }
    }
    var symbol: String {
        switch self { case .home: "house"; case .next: "sparkles"; case .find: "magnifyingglass"; case .rules: "slider.horizontal.3" }
    }
}

struct RootView: View {
    @ObservedObject var model: Model
    @State var screen: Screen = .home
    /// Search text to open with; used for the pictures in the README.
    var words = ""
    @AppStorage("appearance") private var appearance = "system"
    @Namespace private var tabs
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        VStack(spacing: 0) {
            header
            if let problem = model.problem {
                Label(problem, systemImage: "exclamationmark.triangle").font(.system(size: 12)).foregroundStyle(Theme.warning)
                    .card().padding(.horizontal, Theme.edge).padding(.bottom, Theme.gap)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            page.id(screen).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .transition(.opacity)
        }
        .frame(width: Theme.size.width, height: Theme.size.height)
        .background(Theme.background)
        .animation(reduce ? Motion.still : Motion.settle, value: model.problem)
        .animation(reduce ? Motion.still : Motion.settle, value: model.paused)
        .preferredColorScheme(appearance == "light" ? .light : appearance == "dark" ? .dark : nil)
    }

    @ViewBuilder private var page: some View {
        switch screen {
        case .home: HomeScreen(model: model)
        case .next: NextScreen(model: model)
        case .find: FindScreen(model: model, words: words)
        case .rules: RulesScreen(model: model)
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            ForEach(Screen.allCases) { s in
                Button { withAnimation(reduce ? Motion.still : Motion.settle) { screen = s } } label: {
                    HStack(spacing: 6) {
                        Image(systemName: s.symbol)
                        if s == screen { Text(s.title).fixedSize() }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(s == screen ? Theme.violet : Theme.quiet)
                    .padding(.horizontal, 12).frame(height: 30)
                    .background { if s == screen { Capsule().fill(Theme.wash).matchedGeometryEffect(id: "tab", in: tabs) } }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain).accessibilityLabel(s.title).help(s.title)
            }
            Spacer()
            Menu {
                Picker("Appearance", selection: $appearance) {
                    Text("Match system").tag("system"); Text("Light").tag("light"); Text("Dark").tag("dark")
                }
                Divider()
                Button("Quit Filer") { NSApp.terminate(nil) }
            } label: { Image(systemName: "ellipsis.circle").font(.system(size: 15)) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().tint(Theme.quiet).accessibilityLabel("More")
        }
        .padding(.horizontal, Theme.edge).padding(.vertical, 14)
    }
}

struct HomeScreen: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack(spacing: Theme.gap) {
            VStack(spacing: 6) {
                Orb(awake: !model.paused)
                Text(model.paused ? "Paused" : "Watching quietly").font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(Theme.text)
                    .contentTransition(.opacity)
                Text(model.paused ? "Nothing moves until you start" : model.folders.map { ($0 as NSString).lastPathComponent }.joined(separator: " and "))
                    .font(.system(size: 12)).foregroundStyle(Theme.quiet)
                Button(model.paused ? "Start filing" : "Pause") { model.toggle() }
                    .buttonStyle(SoftButton(filled: model.paused)).padding(.top, 8)
            }
            .frame(maxWidth: .infinity).padding(.bottom, 8).arrive()

            if model.recent.isEmpty {
                Empty(symbol: "leaf", title: "Nothing filed yet", detail: "New files will show here as they are sorted.")
            } else {
                Text("Recently filed").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.quiet)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Theme.edge).arrive(1)
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(Array(model.recent.prefix(30).enumerated()), id: \.element.id) { i, m in
                            FileRow(path: m.to, detail: "\(m.rule), \(m.date.formatted(.relative(presentation: .named)))") {
                                Button { model.undo(m) } label: { Image(systemName: "arrow.uturn.backward") }.help("Put back").accessibilityLabel("Put back")
                                Button { model.reveal(m.to) } label: { Image(systemName: "folder") }.help("Show in Finder").accessibilityLabel("Show in Finder")
                            }.arrive(i + 2)
                        }
                    }.padding(.horizontal, 10).padding(.bottom, 14)
                }
            }
        }
    }
}

struct NextScreen: View {
    @ObservedObject var model: Model
    private var ready: Int { model.next.filter(\.moves).count }

    var body: some View {
        VStack(spacing: Theme.gap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ready == 0 ? "All sorted" : "\(ready) ready to file").font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(Theme.text)
                    Text("Nothing here has moved yet").font(.system(size: 12)).foregroundStyle(Theme.quiet)
                }
                Spacer()
                if model.busy { ProgressView().controlSize(.small) }
                Button("File now") { model.fileNow() }.buttonStyle(SoftButton()).disabled(ready == 0 || model.busy)
            }.padding(.horizontal, Theme.edge).arrive()
            ScrollView {
                if model.next.isEmpty && !model.busy {
                    Empty(symbol: "checkmark.circle", title: "Folders are clear", detail: "There are no files waiting in the folders Filer watches.")
                }
                LazyVStack(spacing: 2) {
                    ForEach(Array(model.next.enumerated()), id: \.element.id) { i, n in
                        FileRow(path: n.id, detail: n.detail) {
                            Button { model.reveal(n.id) } label: { Image(systemName: "folder") }.help("Show in Finder").accessibilityLabel("Show in Finder")
                        }.opacity(n.moves ? 1 : 0.7).arrive(i + 1)
                    }
                }.padding(.horizontal, 10).padding(.bottom, 14)
            }
        }.onAppear { model.look() }
    }
}

struct FindScreen: View {
    @ObservedObject var model: Model
    @State var words = ""
    @FocusState private var typing: Bool

    var body: some View {
        VStack(spacing: Theme.gap) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.violet)
                TextField("Words in the name or inside the file", text: $words).textFieldStyle(.plain).font(.system(size: 14))
                    .foregroundStyle(Theme.text).focused($typing)
                if model.busy { ProgressView().controlSize(.small) }
            }.card().padding(.horizontal, Theme.edge).arrive()
            ScrollView {
                if let found = model.found {
                    if found.isEmpty { Empty(symbol: "moon.stars", title: "Nothing found", detail: "Try fewer words, or part of a word.") }
                    LazyVStack(spacing: 2) {
                        ForEach(Array(found.enumerated()), id: \.element) { i, path in
                            FileRow(path: path, detail: short((path as NSString).deletingLastPathComponent)) {
                                Button { model.reveal(path) } label: { Image(systemName: "folder") }.help("Show in Finder").accessibilityLabel("Show in Finder")
                            }.onTapGesture(count: 2) { NSWorkspace.shared.open(URL(fileURLWithPath: path)) }.arrive(i + 1)
                        }
                    }.padding(.horizontal, 10).padding(.bottom, 14)
                } else {
                    Empty(symbol: "text.magnifyingglass", title: "Find any filed document", detail: "Filer also reads the text in scans and photos.")
                }
            }
        }
        .onAppear { typing = true; if !words.isEmpty { model.find(words) } }
        // Waits for a pause in typing before searching.
        .task(id: words) {
            try? await Task.sleep(for: .milliseconds(300))
            if !Task.isCancelled { model.find(words) }
        }
    }
}

struct RulesScreen: View {
    @ObservedObject var model: Model

    private func summary(_ r: Rule) -> String {
        var parts: [String] = []
        if let e = r.ext { parts.append(e.sorted().joined(separator: ", ")) }
        if r.nameOrText { parts.append("by name or text") } else {
            if r.nameRegex != nil { parts.append("by name") }
            if r.textRegex != nil { parts.append("by text") }
        }
        if let d = r.olderThanDays { parts.append("after \(d.formatted()) days") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(spacing: Theme.gap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(model.rules.count) rules").font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(Theme.text)
                    Text("The first match wins").font(.system(size: 12)).foregroundStyle(Theme.quiet)
                }
                Spacer()
                Button("Edit rules") { model.editRules() }.buttonStyle(SoftButton(filled: false))
            }.padding(.horizontal, Theme.edge).arrive()
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(model.rules.enumerated()), id: \.offset) { i, r in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.name).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.text)
                            Text(summary(r)).font(.system(size: 11)).foregroundStyle(Theme.quiet)
                            Label(short(r.moveTo), systemImage: "arrow.right").font(.system(size: 11)).foregroundStyle(Theme.violet).lineLimit(1).truncationMode(.middle)
                        }.card().arrive(i + 1)
                    }
                }.padding(.horizontal, Theme.edge).padding(.bottom, 14)
            }
        }.onAppear { model.refresh() }
    }
}
