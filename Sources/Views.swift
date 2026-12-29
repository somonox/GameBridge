import SwiftUI

let mint = Color(red:0.43, green:0.93, blue:0.78)
let muted = Color(red:0.64, green:0.68, blue:0.75)
private let canvasColor = Color(red:0.066,green:0.076,blue:0.103)
let panel = Color(red:0.113,green:0.127,blue:0.161)

struct ActionStyle: ButtonStyle {
    var prominent = false
    var compact = false
    @State private var hover = false
    func makeBody(configuration:Configuration) -> some View {
        configuration.label
            .font(.system(size:13,weight:.semibold))
            .foregroundStyle(prominent ? Color(red:0.03,green:0.13,blue:0.13) : Color.white)
            .padding(.horizontal, compact ? 14 : 16)
            .frame(height:compact ? 32 : 36)
            .background(prominent ? mint : Color.white.opacity(0.08), in:RoundedRectangle(cornerRadius:10))
            .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(.white.opacity(prominent ? 0 : 0.09)))
            .brightness(hover ? 0.055 : 0)
            .opacity(configuration.isPressed ? 0.65 : 1)
            .onHover { hover = $0 }
            .contentShape(Rectangle())
    }
}
enum Artwork {
    static func resource(_ name: String) -> NSImage {
        guard let path = Bundle.main.url(forResource:name, withExtension:"png"),
              let image = NSImage(contentsOf:path) else { return NSImage(size:.zero) }
        return image
    }
    static let repo = resource("Repo")
    static let peak = resource("Peak")
    static let brand = resource("Brand")
}

private struct FallbackCover: View {
    let game:Game
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment:.bottomLeading) {
                if game.featured {
                    Image(nsImage: game.steam == 3241660 ? Artwork.repo : Artwork.peak)
                        .resizable().scaledToFill()
                        .frame(width:geo.size.width, height:geo.size.height).clipped()
                } else {
                    let colors = game.file == nil ? [Color.indigo,Color(red:0.12,green:0.25,blue:0.39)] :
                        [Color(red:0.04,green:0.38,blue:0.4),Color(red:0.09,green:0.21,blue:0.31)]
                    LinearGradient(colors:colors,startPoint:.topTrailing,endPoint:.bottomLeading)
                    Image(systemName:game.isMSI ? "shippingbox.fill" : "gamecontroller.fill")
                        .resizable().scaledToFit().frame(height:geo.size.height*0.83)
                        .rotationEffect(.degrees(-14)).foregroundStyle(.white.opacity(0.14))
                        .frame(width:geo.size.width,height:geo.size.height,alignment:.trailing).offset(x:12,y:-12)
                }
                LinearGradient(stops:[.init(color:.clear,location:0.42),.init(color:.black.opacity(0.68),location:1)], startPoint:.top,endPoint:.bottom)
                Text(game.title).font(.system(size:game.featured ? 34 : 27,weight:.heavy,design:.rounded))
                    .tracking(game.featured ? 0.7 : 0).lineLimit(2).minimumScaleFactor(0.62)
                    .shadow(color:.black.opacity(0.36),radius:5,y:2)
                    .padding(.horizontal,20).padding(.bottom,15)
            }.clipped()
        }
    }
}
struct Cover: View {
    let game: Game
    @State private var banner: NSImage?
    var body: some View {
        ZStack {
            if let banner {
                Image(nsImage:banner).resizable().scaledToFit().accessibilityLabel(game.title)
            } else {
                FallbackCover(game:game)
            }
        }
        .task(id:game.steam) {
            banner = nil
            guard let id = game.steam, let data = await SteamBanner.shared.load(id),
                  !Task.isCancelled else { return }
            banner = NSImage(data:data)
        }
    }
}
struct GameCard: View {
    @ObservedObject var model:Model
    let game:Game
    @State private var hover = false
    private var state:GameState { model.states[game.id] ?? .available }
    private var starting:Bool { model.isStarting(game) }
    private var source:String {
        guard game.steam != nil else { return state == .missing ? "파일 없음" : (game.isMSI ? "Windows 설치 파일" : "Windows 실행 파일") }
        switch state {
        case .ready: return "Steam  ·  설치됨"
        case .installing: return "Steam  ·  설치 중"
        default: return "Steam  ·  설치 전"
        }
    }
    private var options: some View {
        Menu {
            if game.steam != nil && model.canProfile {
                Button("게임별 성능 설정…") { model.profileGame = game }.disabled(model.installingMetal)
                Divider()
            }
            if let id = game.steam {
                Button("Steam 상점에서 보기") { model.storePage(id) }
                Button("Steam 라이브러리 열기") { model.details(id) }
            }
            if let file = game.file {
                Button("Finder에서 보기") { NSWorkspace.shared.activateFileViewerSelecting([file]) }
                Button("파일 다시 지정…") { model.pickFile(replacing:game) }
            }
            Divider()
            Button("목록에서만 삭제…") { model.toRemove = game }
            if game.canUninstall(state) {
                Button("게임 삭제…", role:.destructive) { model.askToUninstall(game) }
                    .disabled(starting || (game.steam == 3241660 && model.installingMetal))
            }
        } label: {
            Image(systemName:"ellipsis").font(.system(size:15,weight:.bold)).frame(width:30,height:30)
                .background(.black.opacity(0.42),in:Circle()).contentShape(Circle())
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().padding(12)
        .accessibilityLabel("\(game.title) 메뉴")
    }
    var body: some View {
        VStack(spacing:0) {
            Cover(game:game).aspectRatio(460.0/215,contentMode:.fit)
                .overlay(alignment:.topLeading) {
                    let saved = model.favorites.contains(game.id)
                    Button { model.favorite(game) } label: {
                        Image(systemName:saved ? "heart.fill" : "heart").font(.system(size:14,weight:.semibold))
                            .foregroundStyle(saved ? mint : .white).frame(width:30,height:30)
                            .background(.black.opacity(0.50),in:Circle())
                    }.buttonStyle(.plain).padding(10).accessibilityLabel(game.title + (saved ? " 즐겨찾기 해제" : " 즐겨찾기 추가"))
                }
                .overlay(alignment:.topTrailing) { options }
            HStack(spacing:8) {
                if starting {
                    ProgressView().controlSize(.small).tint(mint)
                    Text(model.startStatus).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(mint)
                    Spacer()
                    Button("Steam 보기") { if let id = game.steam { model.details(id) } }.buttonStyle(ActionStyle(compact:true))
                } else {
                    if let transfer = model.transfers[game.id] {
                        TransferBar(value:transfer,compact:true)
                    } else {
                        VStack(alignment:.leading,spacing:4) {
                            Text(game.title).foregroundStyle(.white).font(.headline).lineLimit(1)
                            Text(source).font(.caption).lineLimit(1)
                        }
                    }
                    Spacer(minLength:0)
                    Button { model.play(game) } label: {
                        Label(game.isMSI && state == .ready ? "설치" : (state == .installing ? "보기" : state.action), systemImage:state.symbol)
                            .labelStyle(.titleAndIcon)
                    }.buttonStyle(ActionStyle(prominent:state == .ready,compact:true)).accessibilityLabel(game.title + " " + state.action)
                }
            }.foregroundStyle(muted).padding(.horizontal,12).frame(height:63)
        }
        .background(panel).clipShape(RoundedRectangle(cornerRadius:17))
        .overlay(RoundedRectangle(cornerRadius:17).strokeBorder(.white.opacity(hover ? 0.23 : 0.09)))
        .onHover { hover = $0 }
    }
}

struct AddSteam: View {
    @ObservedObject var model:Model
    @State private var address = ""
    @State private var name = ""
    @FocusState private var focus:Bool
    var body: some View {
        VStack(alignment:.leading, spacing:17) {
            Text("Steam 게임 추가").font(.title2.bold())
            VStack(alignment:.leading,spacing:7) {
                Text("상점 주소 또는 앱 ID").fontWeight(.medium)
                TextField("https://store.steampowered.com/app/…",text:$address).focused($focus)
                if !address.isEmpty && Game.appID(address) == nil {
                    Text("Steam 상점에서 복사한 링크나 숫자로 된 앱 ID를 넣으세요.").font(.caption).foregroundStyle(.orange)
                }
            }
            VStack(alignment:.leading,spacing:7) {
                Text("표시할 이름 (선택)").fontWeight(.medium)
                TextField("게임 이름",text:$name)
            }
            Text("바로가기만 추가합니다. 게임을 구매하거나 다운로드하지 않습니다.").font(.callout).foregroundStyle(muted)
            HStack {
                Spacer()
                Button("취소") { model.showAdd = false }.keyboardShortcut(.cancelAction)
                Button("추가") {
                    guard let id = Game.appID(address) else { return }
                    model.addSteam(id, name)
                    model.showAdd = false
                }.keyboardShortcut(.defaultAction).disabled(Game.appID(address) == nil)
            }
        }.textFieldStyle(.roundedBorder).controlSize(.large).padding(26).frame(width:440)
        .onAppear { focus = true }
    }
}

struct LibraryView: View {
    @ObservedObject var model:Model
    @State private var dragging = false
    @Environment(\.scenePhase) private var phase
    private var watchingLibrary: Bool { phase == .active && model.startStatus.isEmpty && !model.showSetup }
    private func performance(_ settings: HighballSettings) -> some View {
        let selection = Binding(get:{ settings },set:model.setPerformance)
        return Menu {
            Text("이 Highball 버전의 모든 게임에 적용")
            Divider()
            Picker("DXMT 프레임 상한",selection:selection.limit) {
                Text("게임 기본값").tag(HighballSettings.Limit.automatic)
                Text("최대 120 FPS").tag(HighballSettings.Limit.fps120)
                Text("최대 60 FPS").tag(HighballSettings.Limit.fps60)
            }.pickerStyle(.inline)
            Divider()
            Toggle("MSync 사용",isOn:selection.msync)
            Toggle("Metal 성능 표시",isOn:selection.hud)
            Divider()
            if model.engine.supported || model.customMetal {
                Toggle("R.E.P.O. 전용 Metal 모듈 · 실험",isOn:Binding(get:{model.customMetal},set:model.changeMetal))
                    .disabled(model.installingMetal)
                Divider()
            }
            Button("기본 설정으로 복원") {
                model.setPerformance(HighballSettings())
                if model.customMetal { model.changeMetal(false) }
            }.disabled(model.installingMetal || (settings == HighballSettings() && !model.customMetal))
        } label: {
            HStack(spacing:6) {
                Image(systemName:"speedometer")
                Text("전역 설정")
                Image(systemName:"chevron.down").font(.system(size:9,weight:.bold))
            }
            .font(.system(size:13,weight:.semibold)).padding(.horizontal,12).frame(height:36)
            .foregroundStyle(settings == HighballSettings() ? Color.white : mint)
            .background(.white.opacity(0.075),in:RoundedRectangle(cornerRadius:10))
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .disabled(!model.startStatus.isEmpty)
        .help("다음에 실행하는 Highball 게임부터 적용됩니다.")
    }
    private var tools: some View {
        Menu {
            Picker("Steam 실행 방식", selection:$model.useMac) {
                Text("Mac용 Steam · Proton-ish").tag(true)
                Text("Windows용 Steam · Wine").tag(false)
            }
            Button("게임 실행 환경 설치…") { model.showSetup = true }
            Button("Proton-ish 관리…") { model.showProton = true }
            Button("업데이트 설정…") { showUpdates = true }
            if model.useMac {
                Button("Mac용 Steam 게임 폴더 열기") { NSWorkspace.shared.open(MacSteam.library.appendingPathComponent("common")) }
            }
            Divider()
            Button("일반 EXE용 DirectX 11 테스트") { model.test() }.disabled(model.checking)
            Button("게임 목록 새로고침") { model.refresh(force:true); model.message("설치된 게임을 확인했습니다.") }
            Divider()
            Button("Windows C 드라이브 열기") { NSWorkspace.shared.open(Runtime.drive) }
            Button("로그 폴더 열기") { NSWorkspace.shared.open(Runtime.logs) }
            Button("Wine 설정…") { model.run(.init(["winecfg"]),label:"Wine 설정을 여는 중입니다.",steam:false) }
            Divider()
            if !model.useMac {
                Button("Windows용 Steam 종료") { model.run(.client(["-shutdown"]),label:"Windows용 Steam에 종료를 요청했습니다.") }
            }
        } label: {
            Image(systemName:"gearshape").font(.system(size:17,weight:.medium)).frame(width:36,height:36)
                .background(.white.opacity(0.065),in:RoundedRectangle(cornerRadius:10))
        }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().accessibilityLabel("실행 환경 설정")
    }
    @State private var shelf = Shelf.all
    @State private var selected = ""
    @State private var showUpdates = false
    @StateObject private var updates = UpdateCenter()
    @FocusState private var searching:Bool

    private func games(_ tab:Shelf) -> [Game] {
        model.library.games.filter { game in
            switch tab {
            case .all: return true
            case .favorites: return model.favorites.contains(game.id)
            case .installed: return model.states[game.id] == .ready
            case .downloads: return model.states[game.id] == .installing
            case .monitor: return false
            }
        }
    }
    private func tab(_ item:Shelf) -> some View {
        Button {
            model.filter = ""
            shelf = item
            model.refresh()
        } label: {
            HStack(spacing:10) {
                Image(systemName:item.symbol).frame(width:18)
                Text(item.rawValue).font(.system(size:13,weight:.semibold))
                Spacer(minLength:0)
                if item != .monitor {
                    Text(String(games(item).count)).font(.system(size:12,weight:.medium,design:.rounded)).monospacedDigit()
                }
            }.padding(.horizontal,12).frame(height:38)
            .foregroundStyle(shelf == item ? mint : Color.white.opacity(0.76))
            .background(mint.opacity(shelf == item ? 0.12 : 0),in:RoundedRectangle(cornerRadius:10))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    private var sidebar:some View {
        VStack(alignment:.leading,spacing:5) {
            HStack(spacing:6) {
                Image(nsImage:Artwork.brand).resizable().frame(width:37,height:37)
                Text("GameBridge").font(.system(size:19,weight:.bold,design:.rounded)).tracking(-0.5)
            }.padding(.bottom,23).padding(.leading,3)
            ForEach(Shelf.allCases,id:\.self) { item in
                if item == .downloads { Divider().padding(.vertical,11).padding(.horizontal,9) }
                tab(item)
            }
            Spacer(minLength:16)
            Button { showUpdates = true } label: {
                HStack(spacing:9) {
                    Image(systemName:"arrow.triangle.2.circlepath")
                    Text("업데이트")
                    Spacer()
                    Text(UpdateCenter.version).font(.caption.monospacedDigit())
                }.padding(11).contentShape(Rectangle())
            }.buttonStyle(.plain).foregroundStyle(muted)
            Button { model.showProton = true } label: {
                VStack(alignment:.leading,spacing:7) {
                    HStack(spacing:7) {
                        Circle().fill((model.useMac ? model.macReady : Runtime.installed) ? mint : .orange).frame(width:7,height:7)
                        Text(model.useMac ? (model.macReady ? "Proton-ish 내장" : "연결 확인 필요") : "Wine").fontWeight(.semibold)
                        Spacer()
                        Image(systemName:"chevron.right").font(.caption2)
                    }
                    Text(model.clientTitle).font(.caption).foregroundStyle(muted)
                }.padding(13).background(.white.opacity(0.055),in:RoundedRectangle(cornerRadius:12))
            }.buttonStyle(.plain).help("Proton-ish 관리")
        }.padding(.horizontal,13).padding(.top,12).padding(.bottom,16).frame(width:192)
        .background(Color(red:0.048,green:0.056,blue:0.077).ignoresSafeArea())
    }
    private var header:some View {
        HStack(spacing:9) {
            Text(shelf.rawValue).font(.system(size:23,weight:.bold)).lineLimit(1)
            Spacer(minLength:4)
            if shelf != .downloads && shelf != .monitor {
                HStack(spacing:7) {
                    Image(systemName:"magnifyingglass").foregroundStyle(muted)
                    TextField("게임 검색",text:$model.filter).textFieldStyle(.plain).focused($searching)
                    if !model.filter.isEmpty {
                        Button { model.filter = "" } label: { Image(systemName:"xmark.circle.fill") }.buttonStyle(.plain)
                    }
                }.padding(.horizontal,10).frame(minWidth:98,idealWidth:152,maxWidth:186).frame(height:36)
                    .background(panel,in:RoundedRectangle(cornerRadius:10))
            }
            if let store = model.highball { performance(store.settings) }
            Button { model.openSteam() } label: {
                Label("Steam 열기",systemImage:"arrow.up.forward.app").labelStyle(.titleAndIcon)
            }.buttonStyle(ActionStyle()).keyboardShortcut("s",modifiers:[.command,.shift])
            tools
        }.padding(.top,9).padding(.bottom,19).padding(.horizontal,24)
    }
    private var heading:some View {
        HStack(spacing:8) {
            Text(model.filter.isEmpty ? "내 게임" : "검색 결과").font(.system(size:18,weight:.bold))
            Text("\(filtered.count)").foregroundStyle(mint).font(.system(size:15,weight:.semibold,design:.rounded))
            Spacer()
            Menu {
                Button("Steam 게임 추가…") { model.showAdd = true }
                Button("Windows 파일 추가…") { model.pickFile() }
                Divider()
                Button("기본 게임 복원") {
                    for game in Game.featuredGames where !model.library.games.contains(where: { $0.id == game.id }) {
                        model.library.insert(game)
                    }
                    model.save()
                    model.filter = ""
                    model.refresh()
                }
            } label: {
                HStack(spacing:6) {
                    Image(systemName:"plus").fontWeight(.semibold)
                    Text("게임 추가").font(.system(size:13,weight:.semibold))
                    Image(systemName:"chevron.down").font(.system(size:9,weight:.bold))
                }.padding(.horizontal,12).frame(height:32)
                    .background(.white.opacity(0.075),in:RoundedRectangle(cornerRadius:9))
            }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        }
    }
    private var filtered:[Game] {
        games(shelf).filter { model.filter.isEmpty || $0.title.localizedCaseInsensitiveContains(model.filter) }
    }
    private var library: some View {
        let items = filtered
        let banners = items.filter { $0.steam != nil }
        let hero = banners.first { $0.id == selected } ?? banners.first { model.states[$0.id] == .ready } ?? banners.first
        return VStack(alignment:.leading,spacing:15) {
            if shelf == .all && model.filter.isEmpty, let hero {
                Spotlight(model:model,profiles:model.profiles,game:hero,options:banners,selected:$selected).padding(.bottom,4)
            }
            heading
            if items.isEmpty {
                VStack(spacing:13) {
                    Image(systemName:shelf.symbol).foregroundStyle(mint).font(.system(size:32))
                    Text(!model.filter.isEmpty ? "검색 결과가 없어요." : (shelf == .favorites ? "게임 카드에서 하트를 누르면 여기에 모여요." : "라이브러리에서 게임을 추가하거나 설치하세요."))
                }.foregroundStyle(muted).frame(maxWidth:.infinity,minHeight:215)
            } else {
                LazyVGrid(columns:[GridItem(.adaptive(minimum:224,maximum:365),spacing:15)],spacing:16) {
                    ForEach(items) { game in GameCard(model:model,game:game) }
                }
            }
        }
    }
    private var footer:some View {
        HStack(spacing:8) {
            if !model.notice.isEmpty || model.checking || (model.useMac && !model.macReady) {
                Image(systemName:"info.circle").foregroundStyle(mint)
                Text(model.prompt).lineLimit(2).help(model.prompt)
            } else {
                Button { NSWorkspace.shared.open(model.useMac ? MacSteam.library.appendingPathComponent("common") : Runtime.drive) } label: {
                    Label(model.useMac ? "게임 폴더" : "C 드라이브",systemImage:"folder").labelStyle(.titleAndIcon)
                }.buttonStyle(.plain)
            }
            Spacer()
            if !model.free.isEmpty { Image(systemName:"internaldrive"); Text("\(model.free) 여유").fixedSize() }
        }.font(.system(size:12)).foregroundStyle(muted).padding(.horizontal,24).frame(height:43)
    }
    var body:some View {
        HStack(spacing:0) {
            sidebar
            Divider()
            VStack(spacing:0) {
                header
                ScrollView {
                    Group {
                        switch shelf {
                        case .monitor: PerformanceView(model:model,profiles:model.profiles)
                        case .downloads: DownloadList(model:model,games:games(.downloads))
                        default: library
                        }
                    }.padding(.horizontal,24).padding(.bottom,18)
                }.id(shelf).scrollBounceBehavior(.basedOnSize)
                Divider().opacity(0.65)
                footer
            }
        }
        .frame(minWidth:904,minHeight:602)
        .background(canvasColor.ignoresSafeArea()).foregroundStyle(.white)
        .task(id:model.showSetup) { if !model.showSetup { await updates.start() } }
        .sheet(isPresented:$showUpdates) { UpdatePanel(updates:updates) }
        .sheet(item:$model.profileGame) { game in
            if let id = game.steam {
                ProfilePanel(model:model,profiles:model.profiles,game:game,id:id,profile:model.profiles.value(id))
            }
        }
        .onChange(of:model.library.games.count) { old,new in if new > old && shelf != .downloads { shelf = .all } }
        .overlay { if dragging { RoundedRectangle(cornerRadius:19).strokeBorder(mint,lineWidth:3).allowsHitTesting(false) } }
        .dropDestination(for: URL.self) { files,_ in model.addFiles(files); shelf = .all; return true } isTargeted: { dragging = $0 }
        .task(id:watchingLibrary) {
            guard watchingLibrary else { return }
            while !Task.isCancelled {
                let transferring = model.states.values.contains(.installing)
                do { try await Task.sleep(for:.seconds(transferring || shelf == .downloads ? 1 : 8),tolerance:.milliseconds(200)) }
                catch { return }
                guard !Task.isCancelled else { return }
                model.refresh()
            }
        }
        .onChange(of:phase) { _,value in if value == .active { model.refresh() } }
        .sheet(isPresented:$model.showSetup) { SetupView(model:model) }
        .sheet(isPresented:$model.showProton, onDismiss:{ model.refresh(force:true) }) { ProtonManager(model:model) }
        .sheet(isPresented:$model.showAdd) { AddSteam(model:model) }
        .alert("실행기 알림", isPresented:Binding(get:{model.failure != nil},set:{ if !$0 {model.failure = nil} })) {
            Button("확인") { model.failure = nil }
            Button("로그 보기") { NSWorkspace.shared.open(Runtime.logs) }
        } message: { Text(model.failure ?? "") }
        .alert("게임을 삭제할까요?",isPresented:Binding(get:{model.toUninstall != nil},set:{if !$0 {model.toUninstall = nil}}),presenting:model.toUninstall) { target in
            Button("취소",role:.cancel) {}
            Button("Steam에서 삭제…",role:.destructive) { model.uninstall(target) }
        } message: { target in Text("\(target.title)\n\(target.description)") }
        .alert("목록에서만 삭제할까요?",isPresented:Binding(get:{model.toRemove != nil},set:{if !$0 {model.toRemove = nil}}),presenting:model.toRemove) { game in
            Button("취소",role:.cancel) {}
            Button("목록에서 삭제",role:.destructive) { model.remove(game) }
        } message: { game in Text("\(game.title) 바로가기만 삭제합니다. 설치 파일과 저장 데이터는 유지됩니다.") }
        .preferredColorScheme(.dark)
    }
}
