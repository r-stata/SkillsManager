import Foundation
import AppKit
import CryptoKit

// MARK: - 设置

struct MonitoredPath: Identifiable, Codable, Hashable {
    let id: UUID
    var path: String
    var enabled: Bool

    init(id: UUID = UUID(), path: String, enabled: Bool = true) {
        self.id = id
        self.path = path
        self.enabled = enabled
    }
}

final class SettingsStore: ObservableObject {
    @Published var backupDir: String {
        didSet { save() }
    }
    @Published var monitoredPaths: [MonitoredPath] {
        didSet { save() }
    }
    @Published var checkOnLaunch: Bool {
        didSet { save() }
    }
    @Published var periodicCheck: Bool {
        didSet { save() }
    }
    @Published var needsSetup: Bool {
        didSet { save() }
    }

    private let defaults = UserDefaults.standard

    init() {
        let d = UserDefaults.standard
        self.backupDir = d.string(forKey: "backupDir") ?? "/Users/ac/Documents/DesktopOrganizer/其他文件/skills 备份"
        if let data = d.data(forKey: "monitoredPaths"),
           let paths = try? JSONDecoder().decode([MonitoredPath].self, from: data) {
            self.monitoredPaths = paths
        } else {
            self.monitoredPaths = [
                MonitoredPath(path: NSHomeDirectory() + "/.workbuddy/skills", enabled: true),
                MonitoredPath(path: NSHomeDirectory() + "/.workbuddy/skills-marketplace", enabled: false)
            ]
        }
        self.checkOnLaunch = d.bool(forKey: "checkOnLaunch")
        self.periodicCheck = d.bool(forKey: "periodicCheck")
        self.needsSetup = !d.bool(forKey: "setupDone")
    }

    private func save() {
        defaults.set(backupDir, forKey: "backupDir")
        if let data = try? JSONEncoder().encode(monitoredPaths) {
            defaults.set(data, forKey: "monitoredPaths")
        }
        defaults.set(checkOnLaunch, forKey: "checkOnLaunch")
        defaults.set(periodicCheck, forKey: "periodicCheck")
        defaults.set(!needsSetup, forKey: "setupDone")
    }

    func resetDefaults() {
        backupDir = "/Users/ac/Documents/DesktopOrganizer/其他文件/skills 备份"
        monitoredPaths = [
            MonitoredPath(path: NSHomeDirectory() + "/.workbuddy/skills", enabled: true),
            MonitoredPath(path: NSHomeDirectory() + "/.workbuddy/skills-marketplace", enabled: false)
        ]
    }
}

// MARK: - 技能信息

struct SkillFile: Identifiable, Hashable {
    let id: String
    let name: String
    let path: String
    let isDirectory: Bool
    let size: Int64
}

struct SkillInfo: Identifiable, Hashable {
    let id: String
    let name: String
    let path: String
    let description: String
    let sourcePath: String?
    let modified: Date
    let files: [SkillFile]

    var fileCount: Int { files.filter { !$0.isDirectory }.count }
}

enum ChangeKind: String {
    case added = "新增"
    case updated = "更新"
    case failed = "失败"
}

struct SyncChange: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let kind: ChangeKind
    let detail: String
}

struct SyncReport: Identifiable {
    let id = UUID()
    let changes: [SyncChange]
    let date: Date

    var addedCount: Int { changes.filter { $0.kind == .added }.count }
    var updatedCount: Int { changes.filter { $0.kind == .updated }.count }
    var failedCount: Int { changes.filter { $0.kind == .failed }.count }
}

private struct DirSignature {
    let hash: String
    let latest: Date
}

// MARK: - 技能库

final class SkillLibrary: ObservableObject {
    @Published var skills: [SkillInfo] = []
    @Published var isBusy = false
    @Published var report: SyncReport?
    @Published var toast: String?

    private let queue = DispatchQueue(label: "com.ac.skillsmanager.library", qos: .userInitiated)
    private let fm = FileManager.default

    // MARK: 扫描

    func reload(backupDir: String) {
        let root = URL(fileURLWithPath: expanded(backupDir))
        queue.async { [weak self] in
            let found = self?.scanSkills(in: root) ?? []
            DispatchQueue.main.async { self?.skills = found }
        }
    }

    private func scanSkills(in root: URL) -> [SkillInfo] {
        guard let entries = try? fm.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        var result: [SkillInfo] = []
        for url in entries {
            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey])
            guard values?.isDirectory == true else { continue }
            let files = collectFiles(in: url)
            guard !files.isEmpty else { continue }
            let mdURL = url.appendingPathComponent("SKILL.md")
            let text = (try? String(contentsOf: mdURL, encoding: .utf8)) ?? ""
            result.append(SkillInfo(
                id: url.path,
                name: url.lastPathComponent,
                path: url.path,
                description: parseDescription(text),
                sourcePath: originHint(for: url.lastPathComponent),
                modified: values?.contentModificationDate ?? .distantPast,
                files: files
            ))
        }
        return result.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func originHint(for name: String) -> String? {
        nil
    }

    private func collectFiles(in dir: URL) -> [SkillFile] {
        var output: [SkillFile] = []
        guard let enumerator = fm.enumerator(
            at: dir,
            includingPropertiesForKeys: [.isRegularFileKey, .isDirectoryKey, .fileSizeKey],
            options: [.skipsHiddenFiles],
            errorHandler: nil
        ) else { return [] }
        for case let url as URL in enumerator {
            let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isDirectoryKey, .fileSizeKey])
            let isDir = values?.isDirectory == true
            let isFile = values?.isRegularFile == true
            guard isDir || isFile else { continue }
            let relative = url.path.replacingOccurrences(of: dir.path + "/", with: "")
            output.append(SkillFile(
                id: url.path,
                name: relative,
                path: url.path,
                isDirectory: isDir,
                size: isFile ? Int64(values?.fileSize ?? 0) : 0
            ))
        }
        return output.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func parseDescription(_ text: String) -> String {
        var inFrontMatter = false
        var description = ""
        var collecting = false
        for rawLine in text.split(separator: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line == "---" {
                if inFrontMatter { break }
                inFrontMatter = true
                continue
            }
            guard inFrontMatter else { continue }
            if line.hasPrefix("description:") {
                description = String(line.dropFirst("description:".count)).trimmingCharacters(in: .whitespaces)
                collecting = true
                continue
            }
            if collecting {
                if line.isEmpty { break }
                // 新的 frontmatter 键出现时停止
                if line.range(of: #"^[A-Za-z_][A-Za-z0-9_-]*:"#, options: .regularExpression) != nil { break }
                description += (description.isEmpty ? "" : " ") + line
            }
        }
        if description.count > 180 {
            description = String(description.prefix(180)) + "…"
        }
        return description
    }

    // MARK: 检查更新

    func checkForUpdates(settings: SettingsStore) {
        guard !isBusy else { return }
        isBusy = true
        let backup = expanded(settings.backupDir)
        let targets = settings.monitoredPaths.filter { $0.enabled }.map { expanded($0.path) }

        queue.async { [weak self] in
            guard let self = self else {
                DispatchQueue.main.async { self?.isBusy = false }
                return
            }
            var changes: [SyncChange] = []

            for target in targets {
                let root = URL(fileURLWithPath: target)
                guard let entries = try? self.fm.contentsOfDirectory(
                    at: root,
                    includingPropertiesForKeys: [.isDirectoryKey],
                    options: [.skipsHiddenFiles]
                ) else {
                    changes.append(SyncChange(name: (root.lastPathComponent), kind: .failed, detail: "无法读取监测目录：\(target)"))
                    continue
                }

                for source in entries {
                    let isDir = (try? source.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                    guard isDir else { continue }
                    let name = source.lastPathComponent
                    let destination = URL(fileURLWithPath: backup).appendingPathComponent(name)

                    if !self.fm.fileExists(atPath: destination.path) {
                        do {
                            try self.copyReplace(from: source, to: destination)
                            changes.append(SyncChange(name: name, kind: .added, detail: "来自 \(target)"))
                        } catch {
                            changes.append(SyncChange(name: name, kind: .failed, detail: "复制失败：\(error.localizedDescription)"))
                        }
                        continue
                    }

                    let sourceSig = self.signature(of: source)
                    let destSig = self.signature(of: destination)
                    if sourceSig.hash != destSig.hash && sourceSig.latest > destSig.latest {
                        do {
                            try self.copyReplace(from: source, to: destination)
                            changes.append(SyncChange(name: name, kind: .updated, detail: "来自 \(target)"))
                        } catch {
                            changes.append(SyncChange(name: name, kind: .failed, detail: "替换失败：\(error.localizedDescription)"))
                        }
                    }
                }
            }

            let refreshed = self.scanSkills(in: URL(fileURLWithPath: backup))
            let result = SyncReport(changes: changes, date: Date())
            DispatchQueue.main.async {
                self.skills = refreshed
                self.report = result
                self.isBusy = false
                if changes.isEmpty {
                    self.showToast("检查完成：全部已是最新")
                } else {
                    self.showToast("检查完成：新增 \(result.addedCount) · 更新 \(result.updatedCount) · 失败 \(result.failedCount)")
                }
            }
        }
    }

    private func signature(of dir: URL) -> DirSignature {
        var parts: [String] = []
        var latest = Date.distantPast
        guard let enumerator = fm.enumerator(
            at: dir,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles],
            errorHandler: nil
        ) else { return DirSignature(hash: "", latest: latest) }

        for case let url as URL in enumerator {
            guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]),
                  values.isRegularFile == true else { continue }
            let relative = url.path.replacingOccurrences(of: dir.path + "/", with: "")
            let date = values.contentModificationDate ?? .distantPast
            parts.append("\(relative)|\(values.fileSize ?? 0)|\(date.timeIntervalSince1970)")
            if date > latest { latest = date }
        }
        parts.sort()
        let digest = SHA256.hash(data: Data(parts.joined(separator: "\n").utf8))
            .map { String(format: "%02x", $0) }.joined()
        return DirSignature(hash: digest, latest: latest)
    }

    private func copyReplace(from source: URL, to destination: URL) throws {
        let temp = fm.temporaryDirectory.appendingPathComponent("skills-manager-\(UUID().uuidString)")
        try fm.copyItem(at: source, to: temp)
        do {
            try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fm.fileExists(atPath: destination.path) {
                _ = try fm.replaceItemAt(destination, withItemAt: temp)
            } else {
                try fm.moveItem(at: temp, to: destination)
            }
        } catch {
            try? fm.removeItem(at: temp)
            throw error
        }
    }

    // MARK: 工具

    private func expanded(_ path: String) -> String {
        (path as NSString).expandingTildeInPath
    }

    func copyPath(_ path: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(path, forType: .string)
        showToast("已复制路径：\(path)")
    }

    func reveal(_ path: String) {
        NSWorkspace.shared.selectFile(path, inFileViewerRootedAtPath: "")
    }

    func showToast(_ message: String) {
        DispatchQueue.main.async { self.toast = message }
    }
}
