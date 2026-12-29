import SwiftUI

enum Shelf:String, CaseIterable {
    case all = "라이브러리", installed = "설치됨", favorites = "즐겨찾기", downloads = "다운로드", monitor = "성능"
    var symbol:String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .installed: return "internaldrive.fill"
        case .favorites: return "heart.fill"
        case .downloads: return "arrow.down.circle.fill"
        case .monitor: return "waveform.path.ecg"
        }
    }
}

func byteLabel(_ bytes:Int64) -> String {
    ByteCountFormatter.string(fromByteCount:bytes,countStyle:.file)
}
struct TransferBar:View {
    let value:SteamTransfer
    var compact = false
    private var detail:String {
        guard let speed = value.speed, let seconds = value.remaining else { return "" }
        let time = seconds > 3600 ? "\(seconds/3600)시간 \(seconds/60%60)분" :
            (seconds >= 60 ? "\(seconds/60)분 \(seconds%60)초" : "\(seconds)초")
        return "\(byteLabel(Int64(min(speed,1e15))))/s  ·  약 \(time) 남음"
    }
    var body:some View {
        VStack(alignment:.leading,spacing:7) {
            HStack {
                Text(value.phase.rawValue).foregroundStyle(mint)
                Spacer()
                if let progress = value.fraction {
                    Text(progress,format:.percent.precision(.fractionLength(0...1))).monospacedDigit()
                }
            }
            if let progress = value.fraction {
                ProgressView(value:progress).tint(mint).progressViewStyle(.linear)
            } else {
                ProgressView().progressViewStyle(.linear).controlSize(.small)
            }
            if !compact {
                HStack {
                    if value.total > 0 { Text("\(byteLabel(value.done)) / \(byteLabel(value.total))") }
                    Spacer()
                    Text(detail)
                }.foregroundStyle(muted).monospacedDigit().font(.caption)
            }
        }.font(.callout.weight(.medium))
    }
}

struct DownloadList:View {
    @ObservedObject var model:Model
    let games:[Game]
    var body:some View {
        VStack(alignment:.leading,spacing:14) {
            if games.isEmpty {
                VStack(spacing:12) {
                    Image(systemName:"arrow.down.to.line.circle").font(.system(size:35)).foregroundStyle(mint)
                    Text("진행 중인 다운로드가 없어요").font(.title3.bold())
                    Text("게임에서 설치를 누르고 Steam에서 확인하면 여기에 표시돼요.").foregroundStyle(muted)
                }.frame(maxWidth:.infinity,minHeight:230)
            }
            ForEach(games) { game in
                HStack(spacing:16) {
                    Cover(game:game).frame(width:164,height:77).clipShape(RoundedRectangle(cornerRadius:10))
                    VStack(alignment:.leading,spacing:8) {
                        Text(game.title).font(.headline)
                        if let value = model.transfers[game.id] { TransferBar(value:value) }
                    }
                }.padding(16).background(panel,in:RoundedRectangle(cornerRadius:15))
            }
            HStack {
                if !games.isEmpty { Text("Steam 기록이 갱신되면 속도와 남은 시간을 계산해요.").foregroundStyle(muted) }
                Spacer()
                Button("Steam 다운로드 열기") { model.openDownloads() }.buttonStyle(ActionStyle(compact:true))
                Spacer().frame(width:0)
            }
        }
    }
}

struct Spotlight:View {
    @ObservedObject var model:Model
    @ObservedObject var profiles:GameProfiles
    let game:Game
    let options:[Game]
    @Binding var selected:String
    @State private var image:NSImage?
    private var index:Int { options.firstIndex(of:game) ?? 0 }
    private var state:GameState { model.states[game.id] ?? .available }
    private var starting:Bool { model.isStarting(game) }
    private var summary:String {
        var parts = [state == .ready ? "설치됨" : (state == .installing ? "설치 중" : "설치 전")]
        if let bytes = model.sizes[game.id] { parts.append(byteLabel(bytes)) }
        if model.canProfile, let id = game.steam {
            parts.append((profiles.renderers[id]?.uppercased() ?? "Highball") + "  ·  " + profiles.value(id).mode.rawValue)
        }
        return parts.joined(separator:"    /    ")
    }
    private func arrow(_ step:Int) -> some View {
        Button { selected = options[(index+step+options.count)%options.count].id } label: {
            Image(systemName:step > 0 ? "chevron.right" : "chevron.left")
                .font(.system(size:12,weight:.bold)).frame(width:30,height:30).background(.black.opacity(0.45),in:Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.22)))
        }.buttonStyle(.plain).accessibilityLabel(step > 0 ? "다음 게임" : "이전 게임")
    }
    var body:some View {
        ZStack(alignment:.leading) {
            GeometryReader { proxy in
                if let image {
                    Image(nsImage:image).resizable().scaledToFill().frame(width:proxy.size.width,height:proxy.size.height).clipped()
                } else {
                    LinearGradient(colors:[panel,mint.opacity(0.23)],startPoint:.leading,endPoint:.trailing)
                }
            }
            LinearGradient(stops:[.init(color:Color.black.opacity(0.87),location:0),
                                  .init(color:Color.black.opacity(0.58),location:0.33),
                                  .init(color:Color.black.opacity(0.04),location:0.82)],startPoint:.leading,endPoint:.trailing)
            VStack(alignment:.leading,spacing:9) {
                HStack(spacing:7) {
                    Circle().fill(state == .ready ? mint : .white).frame(width:6,height:6)
                    Text(summary).font(.system(size:12,weight:.medium)).foregroundStyle(.white.opacity(0.88))
                }
                Text(game.title).font(.system(size:36,weight:.heavy,design:.rounded)).lineLimit(1).minimumScaleFactor(0.63)
                    .shadow(color:.black.opacity(0.45),radius:8).padding(.trailing,80)
                HStack(spacing:9) {
                    if starting {
                        ProgressView().controlSize(.small)
                        Text(model.startStatus).foregroundStyle(mint)
                    } else {
                        Button { model.play(game) } label: {
                            Label(state.action,systemImage:state.symbol).labelStyle(.titleAndIcon).frame(minWidth:70)
                        }.buttonStyle(ActionStyle(prominent:true)).accessibilityLabel(game.title+" "+state.action)
                    }
                    if model.canProfile {
                        Button { model.profileGame = game } label: {
                            Label("게임 설정",systemImage:"slider.horizontal.3").labelStyle(.titleAndIcon)
                        }.buttonStyle(ActionStyle()).disabled(model.installingMetal)
                    }
                }.padding(.top,10)
            }.padding(.leading,27)
        }.frame(height:190)
        .overlay(alignment:.bottomTrailing) {
            if options.count > 1 {
                HStack(spacing:7) {
                    Text("\(index+1) / \(options.count)").monospacedDigit().font(.caption.bold())
                        .padding(.horizontal,8).padding(.vertical,5).background(.black.opacity(0.45),in:Capsule())
                    arrow(-1); arrow(1)
                }.padding(17)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius:17))
        .overlay(RoundedRectangle(cornerRadius:17).strokeBorder(.white.opacity(0.1)))
        .task(id:game.steam) {
            image = nil
            guard let id = game.steam, let bytes = await SteamBanner.shared.hero(id), !Task.isCancelled else { return }
            image = NSImage(data:bytes)
        }
    }
}
