import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor final class Model: ObservableObject {
    @Published var library = Library()
    @Published var useMac = UserDefaults.standard.object(forKey: "useMacSteam") as? Bool ?? MacSteam.enabled {
        didSet { UserDefaults.standard.set(useMac,forKey:"useMacSteam"); history = TransferHistory(); refresh(force:true) }
    }
    @Published private(set) var macReady = false
    @Published private(set) var connected = false
    @Published private(set) var highball: HighballSettings.Store?
    private var manifestIndex = ManifestIndex()
    private var history = TransferHistory()
    let profiles = GameProfiles()
    @Published var profileGame: Game?
    @Published private(set) var canProfile = false
    @Published private(set) var transfers = [String:SteamTransfer]()
    @Published private(set) var sizes = [String:Int64]()
    @Published private(set) var favorites = Set(UserDefaults.standard.stringArray(forKey:"GameBridge.favorites") ?? [])
    func favorite(_ game:Game) {
        if !favorites.insert(game.id).inserted { favorites.remove(game.id) }
        UserDefaults.standard.set(favorites.sorted(),forKey:"GameBridge.favorites")
    }
    @discardableResult
    func applyProfile(_ p:GameProfile, to game:Game) -> Bool {
        guard let id = game.steam, useMac, let highball, profiles.supported, !installingMetal else { return false }
        do {
            try profiles.apply(p,id:id,global:highball.settings.limit.rawValue,experimental:customMetal)
            return true
        } catch {
            failure = "\(game.title) 프로필을 적용하지 못했어요. Highball 설치와 기존 플러그인 설정을 확인해 주세요."
            return false
        }
    }
    var clientTitle: String { useMac ? "Mac용 Steam" : "Windows용 Steam" }
    @Published var states: [String:GameState] = [:]
    @Published var notice = ""
    @Published var failure: String?
    @Published var free = ""
    @Published var checking = false
    @Published var showAdd = false
    @Published var showSetup = false
    @Published var showProton = false
    let engine = MetalEngine()
    @Published private(set) var customMetal = false
    @Published private(set) var installingMetal = false
    @Published var toRemove: Game?
    @Published var toUninstall: SteamUninstall?
    @Published var filter = ""
    @Published private(set) var startStatus = ""
    private var startingID: UInt32?
    private var startWatch: Task<Void,Never>?
    func isStarting(_ game:Game) -> Bool { useMac && startingID != nil && game.steam == startingID }
    private var writeAllowed = true
    private var ticket = UUID()
    private var lastLaunch = Date.distantPast

    init() {
        if FileManager.default.fileExists(atPath: Runtime.store.path) {
            do { library = try JSONDecoder().decode(Library.self, from: Data(contentsOf: Runtime.store)) }
            catch {
                writeAllowed = false
                failure = "저장된 게임 목록을 읽지 못했습니다. 원본을 보호하기 위해 이번에는 변경 사항을 저장하지 않습니다."
            }
        }
        refresh()
        showSetup = !macReady && !Runtime.installed
    }
    func changeMetal(_ enabled:Bool) {
        guard !installingMetal else { return }
        installingMetal = true
        let engine = engine
        Task {
            do {
                try await Task.detached(priority:.userInitiated) { try engine.setEnabled(enabled) }.value
                message(enabled ? "다음에 R.E.P.O.를 열면 전용 Metal 모듈을 사용합니다." : "R.E.P.O.를 다시 열면 기존 그래픽 모듈을 사용합니다.")
            } catch {
                failure = "Metal 모듈을 변경하지 못했습니다. Highball r29 설치와 Proton-ish 플러그인 설정을 확인하세요."
            }
            installingMetal = false
            customMetal = engine.enabled
            if let game = library.games.first(where:{$0.steam == 3241660}), profiles.value(3241660).meter {
                applyProfile(profiles.value(3241660),to:game)
            }
        }
    }
    func refresh(force: Bool = false) {
        if force { manifestIndex = ManifestIndex(); profiles.reload() }
        var next = library
        let enabled = MacSteam.enabled
        if connected != enabled { connected = enabled }
        let ready = enabled && MacSteam.engineInstalled
        if ready != macReady { macReady = ready }
        let store = useMac && ready ? HighballSettings.Store() : nil
        if highball != store { highball = store }
        let supported = store != nil && profiles.supported
        if canProfile != supported { canProfile = supported }
        if !installingMetal {
            let active = ready && useMac && engine.enabled
            if active != customMetal { customMetal = active }
        }
        let installed = useMac ? MacSteam.scan(games:next.games,index:&manifestIndex) : manifestIndex.scan(in: Runtime.apps)
        let rates = history.update(installed)
        if transfers != rates { transfers = rates }
        var bytes = [String:Int64]()
        for item in installed where item.state == .ready { bytes[item.game.id] = item.sizeOnDisk }
        if sizes != bytes { sizes = bytes }
        let current = next.update(from: installed)
        if current != states { states = current }
        if next != library { library = next; save() }
        if let capacity = try? Runtime.root.resourceValues(forKeys: [.volumeAvailableCapacityKey]).volumeAvailableCapacity {
            let label = ByteCountFormatter.string(fromByteCount: Int64(capacity), countStyle: .file)
            if free != label { free = label }
        }
    }
    func setPerformance(_ settings: HighballSettings) {
        guard let store = highball else { return }
        do {
            try store.save(settings)
            message("다음 실행부터 이 Highball 버전을 쓰는 모든 게임에 적용됩니다.")
        } catch {
            failure = "Highball 설정을 저장하지 못했습니다. 기존 사용자 설정을 확인하세요."
        }
        highball = HighballSettings.Store()
    }
    func save() {
        guard writeAllowed else { return }
        do {
            try FileManager.default.createDirectory(at: Runtime.root, withIntermediateDirectories: true)
            try JSONEncoder().encode(library).write(to: Runtime.store, options: .atomic)
        } catch { failure = "목록을 저장할 수 없습니다. " + error.localizedDescription }
    }
    func message(_ s: String) {
        let id = UUID()
        ticket = id
        notice = s
        DispatchQueue.main.asyncAfter(deadline: .now()+7) { if self.ticket == id { self.notice = "" } }
    }
    func addSteam(_ id: UInt32, _ name: String) {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let previous = (library.games + Game.featuredGames).first { $0.steam == id }
        let game = Game(title:title.isEmpty ? previous?.title ?? "Steam \(id)" : title, steam: id)
        library.insert(game)
        filter = ""
        save()
        refresh()
        message("\(game.title) 바로가기를 저장했습니다.")
    }
    func remove(_ game: Game) {
        if favorites.contains(game.id) { favorite(game) }
        if let id = game.steam, profiles.entries[String(id)] != nil, !installingMetal {
            do { try profiles.remove(id) }
            catch { failure = "기존 플러그인 설정이 변경되어 프로필을 유지했습니다." }
        }
        library.remove(game)
        save()
        filter = ""
        message("목록에서만 삭제했습니다. 게임 파일은 그대로 남아 있습니다.")
    }
    private func uninstallTarget(_ game:Game) -> SteamUninstall? {
        guard !isStarting(game), game.steam != GameStart.repo || !installingMetal else { return nil }
        return SteamUninstall(game,useMac:useMac,in:useMac ? MacSteam.library : Runtime.apps)
    }
    func askToUninstall(_ game: Game) {
        guard let target = uninstallTarget(game) else {
            refresh(force:true)
            failure = "설치 상태를 확인할 수 없거나 게임을 준비 중입니다. Steam에서 확인하고 다시 시도하세요."
            return
        }
        toUninstall = target
    }
    func uninstall(_ target:SteamUninstall) {
        guard let game = library.games.first(where:{ $0.steam == target.id }),
              uninstallTarget(game) == target else {
            refresh(force:true)
            failure = "게임 설치 상태나 Steam 실행 방식이 바뀌어 삭제 요청을 취소했습니다."
            return
        }
        guard Date().timeIntervalSince(lastLaunch) > 1.2 else {
            message("Steam이 이전 요청을 처리 중입니다. 잠시 후 다시 시도하세요.")
            return
        }
        let label = "\(target.title) 삭제를 요청했습니다. Steam에서 확인하세요."
        if target.useMac { native(target.request,label:label) }
        else { run(target.windowsCommand,label:label) }
    }
    func pickFile(replacing old: Game? = nil) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["exe","msi"].compactMap { UTType(filenameExtension: $0) }
        panel.allowsMultipleSelection = old == nil
        panel.prompt = "추가"
        panel.message = "신뢰할 수 있는 Windows 게임이나 설치 파일을 선택하세요. 원본 위치에서 실행됩니다."
        guard panel.runModal() == .OK else { return }
        if let old { library.remove(old) }
        addFiles(panel.urls)
    }
    func addFiles(_ urls: [URL]) {
        var count = 0
        for url in urls where url.isFileURL && ["exe","msi"].contains(url.pathExtension.lowercased()) {
            guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
            library.insert(Game(title: url.deletingPathExtension().lastPathComponent, file: url.standardizedFileURL))
            count += 1
        }
        guard count > 0 else { failure = "확장자가 .exe 또는 .msi인 파일을 선택하세요."; return }
        filter = ""
        save()
        refresh()
        message("Windows 파일 \(count)개를 추가했습니다. 원본 파일을 옮기면 다시 지정해 주세요.")
    }

    func run(_ command: Runtime.Command, label: String, steam: Bool = true, test: Bool = false) {
        guard Runtime.installed else { failure = "Wine을 찾지 못했습니다. GameBridge 폴더의 설치 안내를 확인하세요."; return }
        if steam && !Runtime.steamInstalled { failure = "Windows용 Steam을 찾지 못했습니다. GameBridge 폴더의 설치 안내를 확인하세요."; return }
        guard Date().timeIntervalSince(lastLaunch) > 1.2 else { return }
        lastLaunch = Date()
        if test { checking = true }
        do {
            try command.start { [weak self] status in
                DispatchQueue.main.async {
                    guard let self else { return }
                    if test {
                        self.checking = false
                        if status == 0 { self.message("그래픽 테스트 통과 · 64비트 DirectX 11 장치를 만들었습니다.") }
                        else { self.failure = "DirectX 11 테스트를 완료하지 못했습니다. 로그 폴더에서 GameBridge.log를 확인하세요." }
                    } else if status != 0 && !(steam && status == 42) && status != 3010 {
                        self.failure = "프로그램이 종료 코드 \(status)로 끝났습니다. 로그 폴더에서 GameBridge.log를 확인하세요."
                    }
                }
            }
            message(label)
            if steam && !command.args.contains("-shutdown") { SteamWindow.bringForward() }
        } catch {
            checking = false
            failure = "실행할 수 없습니다. " + error.localizedDescription
        }
    }
    private func stopWatching() {
        startWatch?.cancel()
        startWatch = nil
        startingID = nil
        startStatus = ""
    }
    private func watchStart(_ id:UInt32) {
        stopWatching()
        var progress = GameStart(id:id)
        startingID = id
        startStatus = "Steam 연결 중 · 0초"
        startWatch = Task { [weak self] in
            // A cancelled watch must not clear the status of the game that replaced it.
            defer { if !Task.isCancelled { self?.stopWatching() } }
            let clock = ContinuousClock()
            let start = clock.now
            while !Task.isCancelled {
                let interval = NSApp.isActive ? 1 : 3
                do { try await Task.sleep(for:.seconds(interval),tolerance:.milliseconds(150)) } catch { return }
                let second = start.duration(to:clock.now).components.seconds
                guard second < 180 else { return }
                guard self != nil, let phase = progress.phase() else { return }
                self?.startStatus = "\(phase) · \(second)초"
            }
        }
    }
    func native(_ request: MacSteam.Request, label: String) {
        guard MacSteam.enabled, MacSteam.engineInstalled else {
            failure = "설정 → Proton-ish 관리에서 Steam과 Highball 연결을 확인하세요."
            return
        }
        guard Date().timeIntervalSince(lastLaunch) > 1.2 else { return }
        lastLaunch = Date()
        let config = NSWorkspace.OpenConfiguration()
        let track: Bool
        if case .play(let id) = request, MacSteam.isWindows(id) {
            track = true
            watchStart(id)
        } else { track = false }
        let watch = startWatch
        config.activates = !track || NSRunningApplication.runningApplications(withBundleIdentifier:"com.valvesoftware.steam").isEmpty
        NSWorkspace.shared.open([request.address], withApplicationAt:MacSteam.launcher, configuration:config) { [weak self] _, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error {
                    if track, self.startWatch == watch { self.stopWatching() }
                    self.failure = "Steam을 열 수 없습니다. " + error.localizedDescription
                }
                else { self.message(label) }
            }
        }
    }
    func play(_ game: Game) {
        if useMac, let id = game.steam {
            if isStarting(game) || (id == GameStart.repo && installingMetal) { return }
            let state = MacSteam.state(for:id)
            if state != states[game.id] { states[game.id] = state }
            let label: String
            switch state {
            case .available, .missing: label = "Mac용 Steam에 \(game.title) 설치를 요청했어요. Steam에서 설치를 확인하세요."
            case .installing: label = "Steam 다운로드 목록을 여는 중입니다."
            case .ready:
                if canProfile && !installingMetal { applyProfile(profiles.value(id),to:game) }
                label = "Mac용 Steam에 \(game.title) 실행을 요청했습니다."
            }
            native(.action(for:id,state:state), label:label)
            return
        }
        refresh()
        let state = states[game.id] ?? .available
        if state == .missing { pickFile(replacing: game); return }
        guard let cmd = Runtime.Command.launch(game, state) else { failure = "이 바로가기를 실행할 수 없습니다."; return }
        if game.steam != nil {
            let text: String
            switch state {
            case .available: text = "Steam에 \(game.title) 설치를 요청했습니다. 로그인 후 설치 위치를 확인하세요."
            case .installing: text = "Steam 다운로드 목록을 여는 중입니다."
            default: text = "Steam에서 \(game.title) 실행을 요청했습니다."
            }
            run(cmd, label:text)
        } else { run(cmd, label:"\(game.title) 실행을 요청했습니다.", steam:false) }
    }
    func openDownloads() {
        if useMac { native(.downloads,label:"Steam 다운로드 목록을 열었어요.") }
        else { run(.client(["--","steam://open/downloads"]),label:"Steam 다운로드 목록을 열었어요.") }
    }
    func openSteam() {
        if useMac { native(.library, label:"Mac용 Steam 라이브러리를 여는 중입니다.") }
        else { run(.client(), label:"Windows용 Steam을 여는 중입니다. 처음에는 로그인이 필요해요.") }
    }
    func details(_ id:UInt32) {
        if useMac { native(.details(id), label:"Mac용 Steam 라이브러리를 여는 중입니다.") }
        else { run(.client(["--","steam://nav/games/details/\(id)"]),label:"Steam 라이브러리를 여는 중입니다.") }
    }
    func test() { run(.init([Runtime.probe.path], at:Runtime.probe.deletingLastPathComponent()), label:"DirectX 11을 확인하고 있습니다.", steam:false, test:true) }
    func storePage(_ id: UInt32) {
        if useMac { native(.store(id), label:"Mac용 Steam 상점을 여는 중입니다.") }
        else { run(.client(["--","steam://store/\(id)"]), label:"Steam 상점 페이지를 여는 중입니다.") }
    }
    var items: [Game] { library.games.filter { filter.isEmpty || $0.title.localizedCaseInsensitiveContains(filter) } }
    var prompt: String {
        if checking { return "DirectX 11을 확인하고 있습니다." }
        if !notice.isEmpty { return notice }
        if useMac {
            if !connected || !macReady { return "설정에서 게임 실행 환경 설치를 눌러 Steam과 Highball을 연결하세요." }
            return "Mac용 Steam 계정을 사용합니다. 설치 버튼을 누른 뒤 Steam에서 다운로드를 확인하세요."
        }
        if library.games.contains(where: { $0.steam != nil && states[$0.id] == .ready }) {
            return "Windows용 Steam에 설치한 게임은 자동으로 목록에 추가돼요."
        }
        return "처음이라면 Windows용 Steam에 로그인한 뒤, 보유한 게임의 설치 버튼을 누르세요."
    }
}
