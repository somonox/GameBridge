import Foundation
@main
struct Checks {
    private static func checkHighball(in root:URL) throws {
        let fm = FileManager.default
        let build = "x64-example"
        let name = "protonish-highball-" + build
        let tools = root.appendingPathComponent("tools")
        let runner = tools.appendingPathComponent(name)
        let wine = root.appendingPathComponent("runners/highball-\(build)/root/bin/wine")
        let current = root.appendingPathComponent("default-tool")
        let file = root.appendingPathComponent("defaults-override-\(build)-rosetta")
        let shared = root.appendingPathComponent("defaults-rosetta")
        let performance = HighballSettings(limit:.fps120)
        func load() -> HighballSettings.Store? { HighballSettings.Store(root:root,tools:tools) }
        func put(_ s:String, _ path:URL) throws {
            try s.write(to:path,atomically:true,encoding:.utf8)
        }
        try fm.createDirectory(at:runner,withIntermediateDirectories:true)
        try fm.createDirectory(at:wine.deletingLastPathComponent(),withIntermediateDirectories:true)
        try put(name,current)
        try put(build,runner.appendingPathComponent("build"))
        try put("highball",runner.appendingPathComponent("runtime"))
        try put("rosetta",runner.appendingPathComponent("flavor"))
        precondition(load() == nil)
        let run = runner.appendingPathComponent("run")
        try put("defaults-override- d3d11.preferredMaxFrameRate WINEMSYNC= MTL_HUD_ENABLED=",run)
        try put("",wine)
        for path in [run,wine] { try fm.setAttributes([.posixPermissions:0o700],ofItemAtPath:path.path) }
        let original = load()!
        precondition(original.settings == HighballSettings())
        try original.save(performance)
        precondition(load()?.settings == performance)
        let config = try String(contentsOf:file,encoding:.utf8)
        precondition(config.contains("DXMT_CONFIG=d3d11.preferredMaxFrameRate=120\n") && !config.contains("WINEMSYNC"))
        precondition((try? original.save(HighballSettings())) == nil)
        try load()!.save(HighballSettings(limit:.fps60,msync:true,hud:true))
        let modified = load()!
        precondition(modified.settings == HighballSettings(limit:.fps60,msync:true,hud:true))
        try modified.save(HighballSettings())
        precondition(!fm.fileExists(atPath:file.path))
        try put("WINEMSYNC=0",shared)
        precondition(load() == nil && (try? original.save(performance)) == nil)
        try fm.removeItem(at:shared)
        try original.save(performance)
        let active = load()!
        try put(config + "FOO=1\n",file)
        precondition(load() == nil && (try? active.save(HighballSettings())) == nil)
        precondition((try? String(contentsOf:file,encoding:.utf8)) == config + "FOO=1\n")
        try fm.removeItem(at:file)
        let target = root.appendingPathComponent("external")
        try put(config,target)
        try fm.createSymbolicLink(at:file,withDestinationURL:target)
        precondition(load() == nil)
        try fm.removeItem(at:file)
        try put(name + "/../../",current)
        precondition(load() == nil)
    }

    static func checkStart(in library:URL) throws {
        let fm = FileManager.default, repo = GameStart.repo, other:UInt32 = 1049590
        func phase(_ id:UInt32,_ player:String,_ runner:String) -> String? { GameStart.phase(id:id,player:player,runner:runner) }
        let game = "=== launching (waitforexitandrun): wine Game.exe"
        for id in [repo,other] {
            precondition(phase(id,"","") == "Steam 연결 중")
            precondition(phase(id,"","=== building the prefix") == "첫 실행 환경 준비 중")
            precondition(phase(id,"","=== launching (run): wine iscriptevaluator.exe\n=== helper exited status=0") == "Windows 환경 준비 중")
            precondition(phase(id,"",game) == "게임 시작 중")
            precondition(phase(id,"Direct3D:",game) == "그래픽 준비 중")
            precondition(phase(id,"",game + "\n=== game exited status=0") == nil)
        }
        // R.E.P.O. waits for its menu. Other Unity games stop at the first scene.
        precondition(phase(repo,"Direct3D:\nUnloadTime: 4 ms","") == "그래픽 준비 중")
        precondition(phase(repo,"Steam - App ID","") == "메뉴 불러오는 중")
        precondition(phase(repo,"Switch to UI Inputs","") == nil)
        precondition(phase(other,"Direct3D:\nUnloadTime: 4 ms",game) == nil)

        let base = library.appendingPathComponent("compatdata/\(other)")
        let logs = base.appendingPathComponent("pfx/drive_c/users/steamuser/AppData/LocalLow/Studio/Game")
        try fm.createDirectory(at:logs,withIntermediateDirectories:true)
        let runner = base.appendingPathComponent("protonish-run.log"), player = logs.appendingPathComponent("Player.log")
        func write(_ text:String,to url:URL,at time:Date) throws {
            try text.write(to:url,atomically:true,encoding:.utf8)
            try fm.setAttributes([.modificationDate:time],ofItemAtPath:url.path)
        }
        let now = Date(), earlier = now.addingTimeInterval(-60), later = now.addingTimeInterval(5)
        let finished = "=== notproton run old\n\(game)\n=== game exited status=0\n"
        var start = GameStart(id:other,library:library,started:now)
        // Logs from an earlier session must not affect this launch.
        try write(finished,to:runner,at:earlier)
        try write("Direct3D:\nUnloadTime: 4 ms",to:player,at:earlier)
        precondition(start.phase(now:later) == "Steam 연결 중")
        try write(finished + "=== notproton run new\n" + game,to:runner,at:later)
        precondition(start.phase(now:later) == "게임 시작 중")
        precondition(start.phase(now:later.addingTimeInterval(19)) == "게임 시작 중")
        precondition(start.phase(now:later.addingTimeInterval(20)) == nil)
        try write("Direct3D:",to:player,at:later)
        precondition(start.phase(now:later.addingTimeInterval(20)) == "그래픽 준비 중")
        precondition(start.phase(now:later.addingTimeInterval(60)) == nil)
        try write("Direct3D:\nUnloadTime: 4 ms\n" + String(repeating:"log line\n",count:20000),to:player,at:later)
        precondition(start.phase(now:later) == nil)

        for (id,item) in [(UInt32(10),"Game.exe"),(11,"Game.app"),(12,"Contents")] {
            try fm.createDirectory(at:library.appendingPathComponent("common/\(id)/\(item)"),withIntermediateDirectories:true)
            try "\"appid\" \"\(id)\"\n\"StateFlags\" \"4\"\n\"installdir\" \"\(id)\"".write(
                to:library.appendingPathComponent("appmanifest_\(id).acf"),atomically:true,encoding:.utf8)
            precondition(MacSteam.isWindows(id,in:library) == (item == "Game.exe"))
        }
        precondition(!MacSteam.isWindows(13,in:library))
        print("Launch phases for R.E.P.O., other Unity games, unknown engines and native Mac games passed")
    }

    static func main() throws {
        let fm = FileManager.default
        let temp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: temp.appendingPathComponent("common/PEAK"), withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: temp) }
        try checkHighball(in:temp.appendingPathComponent("protonish"))
        let fixture = """
        "AppState"
        {
            "appid"  "3527290"
            "name"   "PEAK"
            "StateFlags"  "4"
            "installdir"  "PEAK"
            "SizeOnDisk"  "2234876521"
        }
        """
        try fixture.write(to: temp.appendingPathComponent("appmanifest_3527290.acf"), atomically: true, encoding: .utf8)
        precondition(MacSteam.state(for:3527290, in:temp) == .ready)
        precondition(MacSteam.state(for:3241660, in:temp) == .available)
        precondition(!MacSteam.hasRunner(at:temp))
        try checkStart(in:temp.appendingPathComponent("starts"))
        let scan = Manifest.scan(in: temp)
        precondition(scan.count == 1 && scan[0].state == .ready && scan[0].game.title == "PEAK")
        let alias = Game(title:"my shortcut",steam:3527290)
        let removal = SteamUninstall(alias,useMac:true,in:temp)!
        precondition(removal.title == "PEAK" && removal.bytes == 2234876521)
        precondition(removal.request.address.absoluteString == "steam://uninstall/3527290")
        let windows = SteamUninstall(alias,useMac:false,in:temp)!
        precondition(windows != removal && windows.windowsCommand.args.suffix(2) == ["--","steam://uninstall/3527290"])
        precondition(!alias.canUninstall(.available) && !alias.canUninstall(.installing) && !alias.canUninstall(.missing))
        precondition(!Game(title:"Shared",steam:228980).canUninstall(.ready))
        precondition(!Game(title:"Example",file:temp).canUninstall(.ready))
        precondition(SteamUninstall(Game.featuredGames[0],useMac:true,in:temp) == nil)
        var index = ManifestIndex()
        let file = temp.appendingPathComponent("appmanifest_3527290.acf")
        let folder = temp.appendingPathComponent("common/PEAK")
        let downloading = temp.appendingPathComponent("downloading/3527290")
        precondition(index.scan(in:temp).count == 1 && index.reads == 1)
        precondition(index.scan(in:temp).first?.state == .ready && index.reads == 0)
        try fm.createDirectory(at:downloading,withIntermediateDirectories:true)
        precondition(SteamUninstall(alias,useMac:true,in:temp) == nil)
        try fm.removeItem(at:downloading)
        try fm.removeItem(at:folder)
        precondition(SteamUninstall(alias,useMac:true,in:temp) == nil)
        precondition(index.scan(in:temp).first?.state == .available && index.reads == 0)
        try fm.createDirectory(at:downloading,withIntermediateDirectories:true)
        precondition(index.scan(in:temp).first?.state == .installing && index.reads == 0)
        try fm.createDirectory(at:folder,withIntermediateDirectories:true)
        try fm.removeItem(at:downloading)
        let renamed = fixture.replacingOccurrences(of:"PEAK",with:"Peak")
        try renamed.write(to:file,atomically:false,encoding:.utf8)
        precondition(SteamUninstall(alias,useMac:true,in:temp) != removal)
        precondition(index.scan(in:temp).first?.game.title == "Peak" && index.reads == 1)
        try "incomplete".write(to:file,atomically:true,encoding:.utf8)
        precondition(SteamUninstall(alias,useMac:true,in:temp) == nil)
        try fixture.replacingOccurrences(of:"3527290",with:"3241660").write(to:file,atomically:true,encoding:.utf8)
        precondition(SteamUninstall(alias,useMac:true,in:temp) == nil)
        precondition(index.scan(in:temp).isEmpty)
        try fixture.write(to:file,atomically:true,encoding:.utf8)
        precondition(index.scan(in:temp).first?.state == .ready)
        precondition(index.scan(in:folder).isEmpty)
        precondition(index.scan(in:temp).count == 1 && index.reads == 1)
        try fm.removeItem(at:file)
        precondition(index.scan(in:temp).isEmpty)
        precondition(SteamUninstall(alias,useMac:true,in:temp) == nil)
        var retained = Library(games:[])
        _ = retained.update(from:scan)
        let statusAfter = retained.update(from:index.scan(in:temp))
        precondition(retained.games == [scan[0].game])
        precondition((statusAfter[alias.id] ?? .available).action == "설치" && !retained.hidden.contains(alias.id))
        print("Steam uninstall routing, identity, size, download guards and reinstall card passed")
        precondition(Manifest(fixture.replacingOccurrences(of: "\"4\"", with: "\"1026\""), in: temp)?.state == .installing)
        precondition(Manifest(fixture.replacingOccurrences(of: "\"4\"", with: "\"2\""), in: temp)?.state == .available)
        precondition(Game.appID("https://store.steampowered.com/app/3527290/PEAK/?l=koreana") == 3527290)
        precondition(Game.appID("steam://install/3241660") == 3241660)
        precondition(Game.appID("123 -bad") == nil && Game.appID("0") == nil)
        var lib = Library()
        for item in lib.games {
            let id = item.steam!
            precondition(MacSteam.Request.action(for:id, state:.ready).address.absoluteString == "steam://run/\(id)")
            precondition(MacSteam.Request.action(for:id, state:.available).address.absoluteString == "steam://install/\(id)")
            precondition(MacSteam.Request.action(for:id, state:.installing) == .downloads)
            precondition(Runtime.Command.launch(item, .available)?.args.last == "steam://install/\(id)")
            precondition(Runtime.Command.launch(item, .ready)!.args.suffix(3) == ["-applaunch", String(id), "-force-d3d11"])
            precondition(Runtime.Command.launch(item, .installing)?.args.last == "steam://open/downloads")
        }
        lib.remove(scan[0].game)
        _ = lib.update(from:scan)
        precondition(lib.games.count == 1)
        lib.insert(scan[0].game)
        precondition(lib.update(from:scan)[scan[0].game.id] == .ready)
        let data = try JSONEncoder().encode(lib)
        let copy = try JSONDecoder().decode(Library.self, from:data)
        precondition(copy == lib)
        let msi = Game(title: "한글", file:URL(fileURLWithPath:"/tmp/한 글/setup.msi"))
        precondition(Runtime.Command.launch(msi,.ready)!.args == ["msiexec","/i","Z:\\tmp\\한 글\\setup.msi"])
        guard fm.fileExists(atPath:Runtime.probe.path) else {
            print("Launch states, library, Steam and MSI passed. Optional Wine test not installed.")
            return
        }
        let exe = Game(title: "Graphics", file: Runtime.probe)
        let proc = try Runtime.Command.launch(exe, .ready)!.start { _ in }
        proc.waitUntilExit()
        precondition(proc.terminationStatus == 0)
        print("Library, Steam routing, MSI and live Direct3D EXE passed")
    }
}
