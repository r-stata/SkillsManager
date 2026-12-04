import SwiftUI
import AppKit
import Combine
import WebKit

// MARK: - 磨砂玻璃背景

struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .popover

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        view.state = .active
        view.isEmphasized = false
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
    }
}

struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.isOpaque = false
            window.backgroundColor = .clear
            window.titlebarAppearsTransparent = true
            window.styleMask.insert(.fullSizeContentView)
            window.minSize = NSSize(width: 960, height: 620)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}

// MARK: - 主界面

struct ContentView: View {
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var library: SkillLibrary
    @State private var query = ""
    @State private var selectedID: String?
    @State private var showingSettings = false
    @State private var showingReport = false
    @State private var showingFirstRun = false
    @State private var visibility: NavigationSplitViewVisibility = .all
    @State private var previewDocPath: String?
    @State private var mdMode = 0

    private let timer = Timer.publish(every: 600, on: .main, in: .common).autoconnect()

    private var filtered: [SkillInfo] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return library.skills }
        return library.skills.filter { skill in
            skill.name.lowercased().contains(q)
                || skill.path.lowercased().contains(q)
                || skill.description.lowercased().contains(q)
                || skill.files.contains { $0.name.lowercased().contains(q) }
        }
    }

    var body: some View {
        ZStack {
            VisualEffectBackground().ignoresSafeArea()
            WindowConfigurator().frame(width: 0, height: 0)

            NavigationSplitView(columnVisibility: $visibility) {
                sidebar
            } detail: {
                detailView
            }
            .navigationSplitViewStyle(.balanced)
            .toolbar { toolbar }
            .sheet(isPresented: $showingFirstRun) {
                FirstRunView { path in
                    settings.backupDir = path
                    settings.needsSetup = false
                    showingFirstRun = false
                    library.reload(backupDir: path)
                }
                .environmentObject(settings)
                .interactiveDismissDisabled(true)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView().environmentObject(settings)
            }
            .sheet(isPresented: $showingReport) {
                ReportView().environmentObject(library)
            }
            .overlay(alignment: .bottom) { toastOverlay }
            .animation(.easeInOut(duration: 0.2), value: library.toast)
            .onAppear {
                configureWindows()
                if settings.needsSetup {
                    showingFirstRun = true
                } else if settings.checkOnLaunch {
                    library.checkForUpdates(settings: settings)
                } else {
                    library.reload(backupDir: settings.backupDir)
                }
            }
            .onReceive(timer) { _ in
                if settings.periodicCheck {
                    library.checkForUpdates(settings: settings)
                }
            }
        }
    }

    // MARK: 工具栏

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            HStack(spacing: 10) {
                HStack(spacing: 5) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("搜索名称、描述或路径…", text: $query)
                        .frame(width: 210)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))

                Button {
                    library.checkForUpdates(settings: settings)
                } label: {
                    if library.isBusy {
                        ProgressView().controlSize(.small).frame(width: 16, height: 16)
                    } else {
                        Label("检查更新", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .disabled(library.isBusy)
                .labelStyle(.titleAndIcon)
                .help("检查监测路径中的 skill 是否有更新，并自动复制替换")

                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .help("设置")

                if library.report != nil {
                    Button {
                        showingReport = true
                    } label: {
                        Image(systemName: "checkmark.circle")
                    }
                    .help("查看上次检查结果")
                }
            }
        }
    }

    // MARK: 侧栏

    private var sidebar: some View {
        Group {
            if library.skills.isEmpty && !library.isBusy {
                VStack(spacing: 12) {
                    Image(systemName: "folder.badge.questionmark")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("未找到 skill").foregroundStyle(.secondary)
                    Text(settings.backupDir).font(.caption).foregroundStyle(.tertiary)
                    Text("若目录位于「文稿」或「桌面」，请在系统弹窗中允许访问后重新打开应用。")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filtered, id: \.id, selection: $selectedID) { skill in
                    skillRow(skill)
                        .tag(skill.id)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .frame(minWidth: 330)
        .safeAreaInset(edge: .top) {
            HStack(spacing: 8) {
                Image(systemName: "folder.badge.gearshape")
                    .foregroundStyle(.blue)
                Text("Skills Manager")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 6)
            .background(.ultraThinMaterial)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 2) {
                HStack {
                    Text("\(filtered.count) / \(library.skills.count) 个 skill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if let date = library.report?.date {
                        Text("上次检查 \(date.formatted(date: .omitted, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                HStack {
                    Text("开发者：微信公众号 RStata")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
        }
    }

    private func configureWindows() {
        for window in NSApp.windows {
            window.title = "Skills Manager"
            window.isOpaque = false
            window.backgroundColor = .clear
            window.titlebarAppearsTransparent = true
            window.styleMask.insert(.fullSizeContentView)
            window.minSize = NSSize(width: 1000, height: 680)
            if window.frame.width < 1000 {
                window.setContentSize(NSSize(width: 1180, height: 780))
                window.center()
            }
        }
    }

    private func skillRow(_ skill: SkillInfo) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(Color.accentColor.opacity(0.14))
                Image(systemName: "folder.fill").foregroundStyle(Color.accentColor)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 3) {
                Text(skill.name)
                    .font(.system(size: 13, weight: .semibold))
                Text(skill.description.isEmpty ? "暂无描述" : skill.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text(skill.path)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 2)
            Button {
                library.copyPath(skill.path)
            } label: {
                Image(systemName: "doc.on.clipboard")
            }
            .buttonStyle(.borderless)
            .help("复制该 skill 的完整路径")
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .background(
            selectedID == skill.id
                ? Color.accentColor.opacity(0.16)
                : Color.clear,
            in: RoundedRectangle(cornerRadius: 10)
        )
    }

    // MARK: 详情

    @ViewBuilder
    private var detailView: some View {
        if let skill = filtered.first(where: { $0.id == selectedID }) ?? filtered.first {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(skill.name)
                            .font(.system(size: 24, weight: .bold))
                        Spacer()
                        Button {
                            library.reveal(skill.path)
                        } label: {
                            Label("在 Finder 中显示", systemImage: "folder")
                        }
                        Button {
                            library.copyPath(skill.path)
                        } label: {
                            Label("复制路径", systemImage: "doc.on.clipboard")
                        }
                    }

                    pathCard(skill.path)

                    HStack(spacing: 18) {
                        Label("\(skill.fileCount) 个文件", systemImage: "doc.on.doc")
                        Label(
                            skill.modified.formatted(date: .abbreviated, time: .shortened),
                            systemImage: "clock"
                        )
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Divider()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("文件列表")
                            .font(.headline)
                        ForEach(skill.files) { file in
                            HStack(spacing: 8) {
                                Image(systemName: file.isDirectory ? "folder" : "doc.text")
                                    .foregroundStyle(.secondary)
                                if isMarkdown(file.name) && !file.isDirectory {
                                    Button {
                                        previewDocPath = file.path
                                        mdMode = 0
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text(file.name)
                                                .font(.system(size: 12, design: .monospaced))
                                            Image(systemName: "eye")
                                                .font(.caption2)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .help("预览此 Markdown 文档")
                                } else {
                                    Text(file.name)
                                        .font(.system(size: 12, design: .monospaced))
                                }
                                Spacer()
                                if !file.isDirectory {
                                    Text(formatSize(file.size))
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                                Button {
                                    library.copyPath(file.path)
                                } label: {
                                    Image(systemName: "doc.on.clipboard")
                                }
                                .buttonStyle(.borderless)
                                .help("复制此文件的完整路径")
                            }
                            .padding(.vertical, 3)
                        }
                    }

                    Divider()

                    let docs = skill.files.filter { !$0.isDirectory && isMarkdown($0.name) }
                    let currentDoc = docs.first(where: { $0.path == previewDocPath })
                        ?? docs.first(where: { $0.name.uppercased() == "SKILL.MD" })
                        ?? docs.first
                    if let doc = currentDoc,
                       let text = try? String(contentsOfFile: doc.path, encoding: .utf8) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Markdown 预览")
                                    .font(.headline)
                                Text(doc.name)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Picker("", selection: $mdMode) {
                                    Text("预览").tag(0)
                                    Text("源码").tag(1)
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 130)
                                Button {
                                    library.copyPath(doc.path)
                                } label: {
                                    Image(systemName: "doc.on.clipboard")
                                }
                                .buttonStyle(.borderless)
                                .help("复制此文档完整路径")
                            }
                            if mdMode == 0 {
                                MarkdownWebView(html: MarkdownRenderer.render(text))
                                    .frame(height: 480)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .strokeBorder(.quaternary)
                                    )
                            } else {
                                ScrollView {
                                    Text(text)
                                        .font(.system(size: 12, design: .monospaced))
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .frame(height: 480)
                                .padding(10)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                }
                .padding(24)
            }
        } else {
            VStack(spacing: 10) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("选择一个 skill 查看详情")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func pathCard(_ path: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "folder").foregroundStyle(.secondary)
            Text(path)
                .font(.system(size: 12, design: .monospaced))
                .textSelection(.enabled)
                .lineLimit(2)
            Spacer()
            Button {
                library.copyPath(path)
            } label: {
                Label("复制", systemImage: "doc.on.clipboard")
            }
            .buttonStyle(.borderless)
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    private func isMarkdown(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.hasSuffix(".md") || lower.hasSuffix(".markdown")
    }

    private func formatSize(_ bytes: Int64) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        if bytes < 1024 * 1024 { return String(format: "%.1f KB", Double(bytes) / 1024) }
        return String(format: "%.1f MB", Double(bytes) / 1024 / 1024)
    }

    // MARK: 提示

    @ViewBuilder
    private var toastOverlay: some View {
        if let message = library.toast {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                Text(message)
                    .font(.callout)
                    .lineLimit(2)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.regularMaterial, in: Capsule())
            .padding(.bottom, 24)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    withAnimation { library.toast = nil }
                }
            }
        }
    }
}

// MARK: - 首次启动引导

struct FirstRunView: View {
    @EnvironmentObject var settings: SettingsStore
    @State private var pathDraft = ""
    let onDone: (String) -> Void

    private var pathExists: Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: pathDraft, isDirectory: &isDirectory)
            && isDirectory.boolValue
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "folder.badge.gearshape")
                    .font(.title)
                    .foregroundStyle(.blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Welcome to Skills Manager")
                        .font(.title2.bold())
                    Text("首次使用，请确认 Skill 文件夹路径（备份目录）。之后无需再设置。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Text("Skill 文件夹路径")
                .font(.subheadline.weight(.semibold))

            HStack {
                TextField("请输入或选择文件夹路径", text: $pathDraft)
                    .textFieldStyle(.roundedBorder)
                Button("选择…") {
                    chooseFolder { if let path = $0 { pathDraft = path } }
                }
            }

            if !pathDraft.isEmpty && !pathExists {
                Label("目录不存在，请检查路径或重新选择。", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            HStack {
                Text("路径保存在本机，之后仍可在设置中修改。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
                Button("完成") { onDone(pathDraft) }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!pathExists)
            }
        }
        .padding(24)
        .frame(width: 560, height: 260)
        .background(VisualEffectBackground().ignoresSafeArea())
        .onAppear { pathDraft = settings.backupDir }
    }

    private func chooseFolder(completion: @escaping (String?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "选择"
        panel.begin { response in
            completion(response == .OK ? panel.url?.path : nil)
        }
    }
}

// MARK: - 设置面板

struct SettingsView: View {
    @EnvironmentObject var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    @State private var backupDraft = ""
    @State private var pathsDraft: [MonitoredPath] = []
    @State private var launchDraft = false
    @State private var periodicDraft = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("设置").font(.title2.bold())
                Spacer()
                Button("完成") {
                    commit()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }

            GroupBox("Skill 备份目录") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TextField("备份目录路径", text: $backupDraft)
                            .textFieldStyle(.roundedBorder)
                        Button("选择…") {
                            chooseFolder { if let path = $0 { backupDraft = path } }
                        }
                    }
                    Text("界面展示此目录中的 skill；检查更新时会把监测路径里的 skill 复制进来替换。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
            }

            GroupBox("监测路径") {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach($pathsDraft) { $item in
                        HStack {
                            Toggle("", isOn: $item.enabled).labelsHidden()
                            TextField("路径", text: $item.path)
                                .textFieldStyle(.roundedBorder)
                            Button {
                                chooseFolder { if let path = $0 { item.path = path } }
                            } label: {
                                Image(systemName: "folder")
                            }
                            .buttonStyle(.borderless)
                            Button {
                                pathsDraft.removeAll { $0.id == item.id }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    HStack {
                        Button {
                            chooseFolder { if let path = $0 { pathsDraft.append(MonitoredPath(path: path)) } }
                        } label: {
                            Label("添加路径", systemImage: "plus")
                        }
                        Spacer()
                        Button("恢复默认") { restoreDefaults() }
                    }
                }
                .padding(8)
            }

            Toggle("启动时自动检查更新", isOn: $launchDraft)
            Toggle("应用运行时每 10 分钟自动检查", isOn: $periodicDraft)

            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(width: 660, height: 530)
        .background(VisualEffectBackground().ignoresSafeArea())
        .onAppear {
            backupDraft = settings.backupDir
            pathsDraft = settings.monitoredPaths
            launchDraft = settings.checkOnLaunch
            periodicDraft = settings.periodicCheck
        }
        .onDisappear { commit() }
    }

    private func commit() {
        settings.backupDir = backupDraft
        settings.monitoredPaths = pathsDraft
        settings.checkOnLaunch = launchDraft
        settings.periodicCheck = periodicDraft
    }

    private func restoreDefaults() {
        backupDraft = "/Users/ac/Documents/DesktopOrganizer/其他文件/skills 备份"
        pathsDraft = [
            MonitoredPath(path: NSHomeDirectory() + "/.workbuddy/skills", enabled: true),
            MonitoredPath(path: NSHomeDirectory() + "/.workbuddy/skills-marketplace", enabled: false)
        ]
        launchDraft = false
        periodicDraft = false
    }

    private func chooseFolder(completion: @escaping (String?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "选择"
        panel.begin { response in
            completion(response == .OK ? panel.url?.path : nil)
        }
    }
}

// MARK: - 检查结果

struct ReportView: View {
    @EnvironmentObject var library: SkillLibrary
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("检查结果").font(.title2.bold())
                Spacer()
                Button("完成") { dismiss() }.keyboardShortcut(.defaultAction)
            }

            if let report = library.report {
                Text(report.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 24) {
                    stat("新增", report.addedCount, color: .green)
                    stat("更新", report.updatedCount, color: .blue)
                    stat("失败", report.failedCount, color: .red)
                }

                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(report.changes) { change in
                            HStack(spacing: 8) {
                                Image(systemName: change.kind == .failed ? "xmark.circle.fill" : "checkmark.circle.fill")
                                    .foregroundStyle(change.kind == .failed ? .red : .green)
                                Text(change.name)
                                    .font(.system(size: 13, weight: .medium))
                                Spacer()
                                Text(change.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            } else {
                Text("暂无检查结果").foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(24)
        .frame(width: 600, height: 460)
        .background(VisualEffectBackground().ignoresSafeArea())
    }

    private func stat(_ label: String, _ value: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)")
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Markdown 渲染

enum MarkdownRenderer {
    static func render(_ markdown: String) -> String {
        var lines = markdown.replacingOccurrences(of: "\r\n", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)

        // 跳过 YAML frontmatter
        if lines.first?.trimmingCharacters(in: .whitespaces) == "---" {
            var end = 1
            while end < lines.count && lines[end].trimmingCharacters(in: .whitespaces) != "---" {
                end += 1
            }
            if end < lines.count {
                lines = Array(lines[(end + 1)...])
            }
        }

        var out: [String] = []
        var paragraph: [String] = []
        var inCode = false
        var codeLines: [String] = []
        var i = 0

        func flushParagraph() {
            if !paragraph.isEmpty {
                out.append("<p>" + paragraph.joined(separator: " ") + "</p>")
                paragraph.removeAll()
            }
        }

        while i < lines.count {
            let line = lines[i]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                flushParagraph()
                if inCode {
                    out.append("<pre><code>" + escape(codeLines.joined(separator: "\n")) + "</code></pre>")
                    codeLines.removeAll()
                    inCode = false
                } else {
                    inCode = true
                }
                i += 1
                continue
            }
            if inCode {
                codeLines.append(line)
                i += 1
                continue
            }
            if trimmed.isEmpty {
                flushParagraph()
                i += 1
                continue
            }

            // 表格
            if trimmed.hasPrefix("|"), i + 1 < lines.count,
               isTableSeparator(lines[i + 1].trimmingCharacters(in: .whitespaces)) {
                flushParagraph()
                let header = cells(trimmed)
                i += 2
                var rows: [[String]] = []
                while i < lines.count && lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("|") {
                    rows.append(cells(lines[i].trimmingCharacters(in: .whitespaces)))
                    i += 1
                }
                var table = "<table><thead><tr>"
                table += header.map { "<th>" + inline($0) + "</th>" }.joined()
                table += "</tr></thead><tbody>"
                for row in rows {
                    table += "<tr>" + row.map { "<td>" + inline($0) + "</td>" }.joined() + "</tr>"
                }
                out.append(table + "</tbody></table>")
                continue
            }

            // 标题
            let chars = Array(trimmed)
            var hashes = 0
            while hashes < chars.count && chars[hashes] == "#" { hashes += 1 }
            if hashes >= 1 && hashes <= 6 && hashes < chars.count && chars[hashes] == " " {
                flushParagraph()
                let content = String(chars.dropFirst(hashes + 1))
                out.append("<h\(hashes)>" + inline(content) + "</h\(hashes)>")
                i += 1
                continue
            }

            // 列表
            if isBullet(trimmed) || isOrdered(trimmed) {
                flushParagraph()
                let ordered = isOrdered(trimmed)
                var items: [String] = []
                while i < lines.count {
                    let t = lines[i].trimmingCharacters(in: .whitespaces)
                    if ordered && isOrdered(t) {
                        items.append(stripOrdered(t))
                    } else if !ordered && isBullet(t) {
                        items.append(String(t.dropFirst(2)))
                    } else if !t.isEmpty && (t.hasPrefix("  ") || t.hasPrefix("\t")) && !items.isEmpty {
                        items[items.count - 1] += " " + inline(t.trimmingCharacters(in: .whitespaces))
                        i += 1
                        continue
                    } else {
                        break
                    }
                    i += 1
                }
                let tag = ordered ? "ol" : "ul"
                out.append("<\(tag)>" + items.map { "<li>" + inline($0) + "</li>" }.joined() + "</\(tag)>")
                continue
            }

            // 引用
            if trimmed.hasPrefix(">") {
                flushParagraph()
                var quote: [String] = []
                while i < lines.count && lines[i].trimmingCharacters(in: .whitespaces).hasPrefix(">") {
                    let t = lines[i].trimmingCharacters(in: .whitespaces)
                    quote.append(String(t.dropFirst(1)).trimmingCharacters(in: .whitespaces))
                    i += 1
                }
                out.append("<blockquote>" + inline(quote.joined(separator: " ")) + "</blockquote>")
                continue
            }

            if trimmed == "---" || trimmed == "***" || trimmed == "___" {
                flushParagraph()
                out.append("<hr>")
                i += 1
                continue
            }

            paragraph.append(inline(trimmed))
            i += 1
        }
        flushParagraph()
        if inCode && !codeLines.isEmpty {
            out.append("<pre><code>" + escape(codeLines.joined(separator: "\n")) + "</code></pre>")
        }

        return css + "<article>" + out.joined(separator: "\n") + "</article>"
    }

    private static let css = """
    <meta charset="utf-8">
    <style>
    :root { color-scheme: light; }
    body { margin:0; padding:14px 18px 28px; font-family:-apple-system,BlinkMacSystemFont,"PingFang SC","Helvetica Neue",sans-serif; font-size:13px; line-height:1.7; color:#1d1d1f; }
    article { max-width:100%; }
    h1,h2,h3,h4,h5,h6 { line-height:1.35; margin:18px 0 8px; color:#111318; font-weight:650; }
    h1 { font-size:22px; border-bottom:1px solid #e3e4e8; padding-bottom:8px; }
    h2 { font-size:18px; }
    h3 { font-size:15px; }
    p { margin:8px 0; }
    ul,ol { padding-left:22px; margin:8px 0; }
    li { margin:3px 0; }
    code { font-family:"SF Mono",Menlo,Consolas,monospace; font-size:12px; background:rgba(255,255,255,0.38); border:1px solid rgba(0,0,0,0.05); padding:1px 5px; border-radius:4px; }
    pre { background:rgba(255,255,255,0.30); border:1px solid rgba(0,0,0,0.06); border-radius:8px; padding:12px 14px; overflow-x:auto; margin:12px 0; }
    pre code { background:transparent; border:none; padding:0; font-size:12px; }
    table { border-collapse:separate; border-spacing:0; width:100%; margin:12px 0; font-size:12px; border:1px solid rgba(0,0,0,0.07); border-radius:8px; overflow:hidden; }
    th,td { border-bottom:1px solid rgba(0,0,0,0.06); border-right:1px solid rgba(0,0,0,0.05); padding:6px 9px; text-align:left; vertical-align:top; background:rgba(255,255,255,0.22); }
    th:last-child,td:last-child { border-right:none; }
    tr:last-child td { border-bottom:none; }
    th { background:rgba(255,255,255,0.34); font-weight:600; }
    tr:nth-child(even) td { background:rgba(255,255,255,0.14); }
    blockquote { margin:12px 0; padding:6px 14px; border-left:3px solid #0a84ff; background:#f5f8fc; color:#3a3c42; border-radius:0 6px 6px 0; }
    a { color:#0a6cd6; text-decoration:none; }
    a:hover { text-decoration:underline; }
    hr { border:none; border-top:1px solid #e0e2e7; margin:16px 0; }
    </style>
    """

    private static func isTableSeparator(_ line: String) -> Bool {
        guard line.hasPrefix("|"), line.hasSuffix("|") else { return false }
        let body = String(line.dropFirst().dropLast())
        let parts = body.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        return !parts.isEmpty && parts.allSatisfy {
            $0.range(of: #"^:?-{1,}:?$"#, options: .regularExpression) != nil
        }
    }

    private static func cells(_ line: String) -> [String] {
        var text = line.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("|") { text.removeFirst() }
        if text.hasSuffix("|") { text.removeLast() }
        return text.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private static func isBullet(_ s: String) -> Bool {
        s.hasPrefix("- ") || s.hasPrefix("* ") || s.hasPrefix("+ ")
    }

    private static func isOrdered(_ s: String) -> Bool {
        s.range(of: #"^\d+\.\s+"#, options: .regularExpression) != nil
    }

    private static func stripOrdered(_ s: String) -> String {
        if let range = s.range(of: #"^\d+\.\s+"#, options: .regularExpression) {
            return String(s[range.upperBound...])
        }
        return s
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private static func inline(_ raw: String) -> String {
        var text = escape(raw)
        text = substitute(text, pattern: "`([^`]+)`") { "<code>" + $0[1] + "</code>" }
        text = substitute(text, pattern: #"\*\*([^*]+)\*\*"#) { "<strong>" + $0[1] + "</strong>" }
        text = substitute(text, pattern: #"(?<!\*)\*([^*]+)\*(?!\*)"#) { "<em>" + $0[1] + "</em>" }
        text = substitute(text, pattern: #"\[([^\]]+)\]\(([^)]+)\)"#) {
            "<a href=\"" + $0[2] + "\">" + $0[1] + "</a>"
        }
        return text
    }

    private static func substitute(
        _ text: String,
        pattern: String,
        transform: ([String]) -> String
    ) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let ns = text as NSString
        var result = ""
        var last = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            let range = match.range
            if range.location < last { continue }
            result += ns.substring(with: NSRange(location: last, length: range.location - last))
            var groups: [String] = []
            for j in 0..<match.numberOfRanges {
                let groupRange = match.range(at: j)
                groups.append(groupRange.location == NSNotFound ? "" : ns.substring(with: groupRange))
            }
            result += transform(groups)
            last = range.location + range.length
        }
        result += ns.substring(from: last)
        return result
    }
}

struct MarkdownWebView: NSViewRepresentable {
    let html: String

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = context.coordinator
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        guard context.coordinator.lastHTML != html else { return }
        context.coordinator.lastHTML = html
        webView.loadHTMLString(html, baseURL: nil)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var lastHTML: String?

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }
    }
}
