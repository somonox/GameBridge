import Foundation

/// Ask the Mac client to handle library operations. Steam owns sign-in and installation.
enum MacSteam {
    static let support = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
    static let applications = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")
    static let launcher = Runtime.root.appendingPathComponent("Client/Steam.app")
    static let library = support.appendingPathComponent("Steam/steamapps")
    static let environment = support.appendingPathComponent("protonish")
    static var enabled: Bool {
        let plist = launcher.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: plist),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String:Any],
              info["CFBundleIdentifier"] as? String == "com.valvesoftware.steam",
              let options = info["LSEnvironment"] as? [String:String],
              options.values.contains(where: { $0 == launcher.appendingPathComponent("Contents/MacOS/protonish.dylib").path && FileManager.default.fileExists(atPath:$0) })
        else { return false }
        return true
    }
    static func hasRunner(at root: URL) -> Bool {
        let fm = FileManager.default
        let runners = root.appendingPathComponent("runners")
        let builds = (try? fm.contentsOfDirectory(atPath:runners.path)) ?? []
        return fm.fileExists(atPath:root.appendingPathComponent("bridge/steamclient64.dll").path) &&
            builds.contains { $0.hasPrefix("highball-") && fm.isExecutableFile(atPath:runners.appendingPathComponent($0 + "/root/bin/wine").path) }
    }
    static var engineInstalled: Bool { hasRunner(at:environment) }

    // Recheck just the requested manifest on Play. Full discovery runs on refresh.
    static func state(for id:UInt32, in folder: URL = library) -> GameState {
        manifest(for:id, in:folder)?.state ?? .available
    }
    static func manifest(for id:UInt32, in folder: URL) -> Manifest? {
        let url = folder.appendingPathComponent("appmanifest_\(id).acf")
        guard let info = try? url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey]),
              info.isRegularFile == true, info.isSymbolicLink != true,
              let text = try? String(contentsOf:url, encoding:.utf8),
              let match = Manifest(text, in:folder), match.game.steam == id else { return nil }
        return match
    }

    enum Request: Equatable {
        case library, details(UInt32), store(UInt32), install(UInt32), uninstall(UInt32), downloads, play(UInt32)
        var address: URL {
            let route: String
            switch self {
            case .library: route = "open/games"
            case .details(let id): route = "nav/games/details/\(id)"
            case .store(let id): route = "store/\(id)"
            case .install(let id): route = "install/\(id)"
            case .uninstall(let id): route = "uninstall/\(id)"
            case .downloads: route = "open/downloads"
            case .play(let id): route = "run/\(id)"
            }
            return URL(string:"steam://" + route)!
        }
        static func action(for id:UInt32, state:GameState) -> Request {
            switch state {
            case .available, .missing: return .install(id)
            case .installing: return .downloads
            case .ready: return .play(id)
            }
        }
    }
    // Native Mac games never write a Proton-ish run log.
    static func isWindows(_ id:UInt32, in folder:URL = library) -> Bool {
        guard let game = manifest(for:id,in:folder),
              let files = try? FileManager.default.contentsOfDirectory(atPath:game.location(in:folder).path) else { return false }
        return !files.contains { $0 == "Contents" || $0.hasSuffix(".app") }
    }
    static func scan(games: [Game], index: inout ManifestIndex) -> [Manifest] {
        let ids = Set(games.compactMap { $0.steam })
        return index.scan(in: library).filter { record in
            guard let id = record.game.steam else { return false }
            if ids.contains(id) { return true }
            // Include added Windows titles without bringing unrelated native Mac games into the list.
            let folder = library.appendingPathComponent("compatdata/\(id)")
            return FileManager.default.fileExists(atPath:folder.path)
        }
    }
}

// Steam owns the removal. Pin the prompt to the client and the on-disk game
// identity, even when a user has given the shortcut a different title.
struct SteamUninstall: Equatable {
    let id: UInt32
    let title: String
    let bytes: Int64?
    let useMac: Bool
    var request: MacSteam.Request { .uninstall(id) }
    var windowsCommand: Runtime.Command { .client(["--",request.address.absoluteString]) }
    var description: String {
        let client = useMac ? "Mac용 Steam" : "Windows용 Steam"
        let size = bytes.map { " · " + ByteCountFormatter.string(fromByteCount:$0,countStyle:.file) } ?? ""
        return "\(client)\(size)\n\nSteam에서 이 기기의 게임 파일을 삭제합니다. GameBridge에는 다시 설치할 수 있도록 카드가 남습니다. 로컬 저장 파일은 먼저 백업하세요."
    }
    init?(_ game:Game, useMac:Bool, in folder:URL) {
        guard let id = game.steam, let item = MacSteam.manifest(for:id,in:folder),
              game.canUninstall(item.state),
              !FileManager.default.fileExists(atPath:folder.appendingPathComponent("downloading/\(id)").path) else { return nil }
        self.id = id
        self.useMac = useMac
        title = item.game.title.isEmpty ? "Steam \(id)" : item.game.title
        bytes = item.sizeOnDisk
    }
}

// Highball reads a build-specific override instead of the shared Rosetta
// defaults. Never shadow an existing user configuration or edit Steam files.
struct HighballSettings: Equatable {
    enum Limit: Int, CaseIterable {
        case automatic = 0, fps60 = 60, fps120 = 120
    }
    var limit = Limit.automatic
    var msync = false
    var hud = false

    private var contents: Data {
        var lines = ["# GameBridge Highball v1"]
        if limit != .automatic { lines.append("DXMT_CONFIG=d3d11.preferredMaxFrameRate=\(limit.rawValue)") }
        if msync { lines.append("WINEMSYNC=1") }
        if hud { lines.append("MTL_HUD_ENABLED=1") }
        return Data((lines.joined(separator:"\n") + "\n").utf8)
    }

    struct Store: Equatable {
        private let file: URL
        private let shared: URL
        private let tool: URL
        private let root: URL
        private let tools: URL
        let settings: HighballSettings

        init?(root: URL = MacSteam.environment,
              tools: URL = MacSteam.library.deletingLastPathComponent().appendingPathComponent("compatibilitytools.d")) {
            func line(_ url: URL) -> String? {
                (try? String(contentsOf:url,encoding:.utf8))?.trimmingCharacters(in:.whitespacesAndNewlines)
            }
            let prefix = "protonish-highball-"
            guard let name = line(root.appendingPathComponent("default-tool")),
                  name.hasPrefix(prefix) else { return nil }
            let build = String(name.dropFirst(prefix.count))
            guard build.hasPrefix("x64-"), build.utf8.count < 100,
                  build.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "._+-".contains($0)) })
            else { return nil }
            let tool = tools.appendingPathComponent(name)
            let fm = FileManager.default
            guard line(tool.appendingPathComponent("build")) == build,
                  line(tool.appendingPathComponent("flavor")) == "rosetta",
                  line(tool.appendingPathComponent("runtime")) == "highball",
                  fm.isExecutableFile(atPath:tool.appendingPathComponent("run").path),
                  fm.isExecutableFile(atPath:root.appendingPathComponent("runners/highball-\(build)/root/bin/wine").path)
            else { return nil }
            let file = root.appendingPathComponent("defaults-override-\(build)-rosetta")
            let shared = root.appendingPathComponent("defaults-rosetta")
            guard let names = try? fm.contentsOfDirectory(atPath:root.path) else { return nil }
            if names.contains(file.lastPathComponent) {
                guard let attributes = try? fm.attributesOfItem(atPath:file.path),
                      attributes[.type] as? FileAttributeType == .typeRegular,
                      (attributes[.size] as? NSNumber)?.intValue ?? Int.max < 512,
                      let data = try? Data(contentsOf:file),
                      let match = HighballSettings.owned.first(where:{ $0.contents == data }) else { return nil }
                settings = match
            } else {
                guard !names.contains(shared.lastPathComponent) else { return nil }
                settings = HighballSettings()
            }
            self.file = file
            self.shared = shared
            self.tool = tool
            self.root = root
            self.tools = tools
        }

        func save(_ next: HighballSettings) throws {
            guard self == Store(root:root,tools:tools) else { throw CocoaError(.fileWriteFileExists) }
            if next == settings { return }
            if next == HighballSettings() {
                try FileManager.default.removeItem(at:file)
                return
            }
            let script = try String(contentsOf:tool.appendingPathComponent("run"),encoding:.utf8)
            guard script.contains("defaults-override-"), script.contains("d3d11.preferredMaxFrameRate"),
                  script.contains("WINEMSYNC="), script.contains("MTL_HUD_ENABLED="),
                  !(try FileManager.default.contentsOfDirectory(atPath:root.path)).contains(shared.lastPathComponent)
            else { throw CocoaError(.fileWriteNoPermission) }
            try next.contents.write(to:file,options:settings == HighballSettings() ? .withoutOverwriting : .atomic)
        }
    }

    // Match exact bytes, including the marker. Even an extra line transfers
    // ownership to the user and disables writes, including the reset action.
    private static let owned = Limit.allCases.flatMap { limit in
        [false,true].flatMap { sync in
            [false,true].map { HighballSettings(limit:limit,msync:sync,hud:$0) }
        }
    }.filter { $0 != HighballSettings() }
}

// Track this launch only. Sample a few KB and never persist log content.
struct GameStart {
    static let repo: UInt32 = 3241660
    let id: UInt32
    let started: Date
    let base: URL
    private var launched: Date?
    init(id:UInt32, library:URL = MacSteam.library, started:Date = Date()) {
        self.id = id
        self.started = started
        base = library.appendingPathComponent("compatdata/\(id)")
    }
    // Steam runs setup helpers with the "run" verb before the game itself.
    static func launching(_ runner:String) -> Bool { runner.contains("=== launching (waitforexitandrun)") }
    static func phase(id:UInt32, player:String, runner:String) -> String? {
        if player.contains("ApplicationQuit") || runner.contains("=== game exited status=") { return nil }
        if id == repo {
            if player.contains("Switch to UI Inputs") || player.contains("Switch to Player Inputs") { return nil }
            if player.contains("Steam - App ID") { return "메뉴 불러오는 중" }
        } else if player.contains("UnloadTime:") { return nil } // Unity finished loading its first scene.
        if player.contains("Direct3D:") { return "그래픽 준비 중" }
        if !player.isEmpty || launching(runner) { return "게임 시작 중" }
        if runner.contains("=== building the prefix") { return "첫 실행 환경 준비 중" }
        return runner.isEmpty ? "Steam 연결 중" : "Windows 환경 준비 중"
    }
    private func recent(_ url:URL, tail:Bool) -> String {
        guard let attrs = try? url.resourceValues(forKeys:[.isRegularFileKey,.contentModificationDateKey]),
              attrs.isRegularFile == true, let time = attrs.contentModificationDate, time >= started,
              let file = try? FileHandle(forReadingFrom:url) else { return "" }
        defer { try? file.close() }
        let limit:UInt64 = 16384
        do {
            let size = try file.seekToEnd()
            try file.seek(toOffset:tail && size > limit ? size-limit : 0)
            return String(decoding:try file.read(upToCount:Int(limit)) ?? Data(), as:UTF8.self)
        } catch { return "" }
    }
    // Unity writes LocalLow/<company>/<product>/Player.log. Its startup lines are
    // at the top, so a chatty game cannot push them out of the sample.
    private func player() -> String {
        let fm = FileManager.default
        let root = base.appendingPathComponent("pfx/drive_c/users/steamuser/AppData/LocalLow")
        for company in (try? fm.contentsOfDirectory(atPath:root.path)) ?? [] {
            let folder = root.appendingPathComponent(company)
            for product in (try? fm.contentsOfDirectory(atPath:folder.path)) ?? [] {
                let text = recent(folder.appendingPathComponent(product + "/Player.log"),tail:false)
                if !text.isEmpty { return text }
            }
        }
        return ""
    }
    mutating func phase(now:Date = Date()) -> String? {
        let log = recent(base.appendingPathComponent("protonish-run.log"),tail:true)
            .components(separatedBy:"=== notproton run").last ?? ""
        let text = player()
        if id != Self.repo && Self.launching(log) {
            // Other engines leave no startup log. Stop instead of guessing.
            let start = launched ?? now
            launched = start
            if now.timeIntervalSince(start) >= (text.isEmpty ? 20 : 60) { return nil }
        }
        return Self.phase(id:id,player:text,runner:log)
    }
}
