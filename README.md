# GameBridge

Apple Silicon 맥에서 Windows 게임을 실행하는 한국어 런처입니다. Mac용 Steam에서 게임을 설치하고, **Proton-ish와 Highball**을 통해 실행합니다. R.E.P.O.와 PEAK 바로가기가 기본으로 보이며, 게임은 직접 선택한 것만 다운로드합니다.

**[GameBridge 2.2.3 다운로드 · Apple Silicon DMG](https://github.com/somonox/GameBridge/releases/download/v2.2.3/GameBridge-2.2.3-arm64.dmg)** · [릴리스 및 체크섬](https://github.com/somonox/GameBridge/releases/latest)

> **2.2.2에서 ‘응용 프로그램 폴더의 GameBridge를 열어 주세요’가 뜨면** **나중에**를 누르고 ⌘Q로 GameBridge를 종료하세요. 이전 설치 창도 닫고 위의 **2.2.3 DMG**에서 **업데이트하고 열기**를 누르세요. 게임 실행 환경 설치 창에서 **설치 시작**을 누르면 됩니다. 예전에 받은 DMG는 자동으로 바뀌지 않습니다. ZIP은 자동 업데이트용입니다.

## 처음 설치하기

Apple 메뉴에서 **이 Mac에 관하여**를 열고 Apple M 시리즈 칩과 macOS 15 이상인지 확인하세요. 인터넷 연결과 본인 Steam 계정이 필요합니다. 게임은 Steam에서 직접 구매하거나 보유한 게임을 선택하세요.

설치할 앱은 **GameBridge 하나**입니다. Proton-ish 1.0.87의 관리 화면과 설치 기능이 앱에 들어 있습니다. Steam과 Highball Wine 11, 게임 실행에 필요한 구성 요소는 첫 설정에서 빠진 항목만 내려받습니다. 별도의 Proton-ish 앱은 설치하지 않습니다. DMG 용량과 설치 후 실행 환경이 차지하는 디스크 공간은 다릅니다.

이 빌드는 Apple 공증을 받지 않았습니다. 다운로드 출처를 확인하고 아래 [문제 해결](#문제-해결)을 참고하세요.

1. **GameBridge-2.2.3-arm64.dmg**를 두 번 클릭하세요. 새로 뜨는 Finder 창에서 **GameBridge Installer**를 두 번 클릭합니다.
2. 처음에는 **설치하고 열기**를 누르세요. 구버전이 있으면 **업데이트하고 열기** 또는 **GameBridge 종료 후 업데이트**가 표시됩니다. 이미 최신 버전이라면 **설치된 앱 열기**를 누르세요. 라이브러리 창이 나타나면 설치 프로그램이 자동으로 닫힙니다.
3. 처음 연결할 때는 게임을 저장하고 Steam을 ⌘Q로 종료하세요. **게임 실행 환경 설치** 창에서 안내를 읽고 **설치 시작**을 누릅니다. Steam 사본에 연결하면 마이크, 화면 녹화, 손쉬운 사용, 입력 권한이 초기화될 수 있습니다.
4. Rosetta 설치 창이 뜨면 Apple 안내를 확인하세요. Steam이 열리면 업데이트와 로그인을 마치고 ⌘Q로 종료한 뒤 **계속**을 누릅니다. macOS가 앱 관리 권한을 요청할 수 있습니다. GameBridge가 전용 Steam 사본에 Proton-ish를 연결하고 Highball을 등록합니다.
5. **내 게임 열기**를 누르고 원하는 게임의 **설치** 또는 **플레이**를 누르세요. 기존 연결을 인식하면 바로 라이브러리가 열립니다. Finder의 사이드바에서 GameBridge 디스크를 추출해도 됩니다. 다음부터는 Spotlight에서 GameBridge를 검색하거나 Finder에서 ⇧⌘G를 누르고 `~/Applications/GameBridge.app`을 입력하세요.

### 게임을 고르고 실행하기

- **라이브러리** 상단의 화살표로 게임을 바꾸고 **플레이**를 누르세요. 게임 카드의 하트를 누르면 왼쪽 **즐겨찾기**에서 바로 찾을 수 있습니다. **설치됨**에는 지금 실행할 수 있는 게임과 파일이 보입니다.
- **다운로드**에서 Steam이 보고한 진행률과 용량을 확인할 수 있습니다. 다운로드가 끝나면 설치 단계의 진행률이 따로 표시됩니다. 전송량이 바뀔 때마다 처리 속도와 해당 단계의 남은 시간을 추정합니다. Steam이 기록을 갱신하지 않으면 추정치를 숨깁니다. 일시 정지와 재개는 **Steam 다운로드 열기**에서 하세요.
- **게임 설정** 또는 카드의 **⋯ → 게임별 성능 설정…**을 여세요. Highball x64 r29에서 **자동**은 GameBridge로 실행할 때 화면 주사율, 저전력 모드, 게임의 그래픽 엔진과 전역 상한에 따라 60 또는 120 FPS를 선택합니다. **절전**은 30, **균형**은 60, **고성능**은 120 FPS로 제한합니다. 게임 내 그래픽 품질은 바뀌지 않습니다.
- 같은 창에서 **실시간 성능 측정**을 켜고 저장한 다음 게임을 다시 실행하세요. **성능** 탭 위쪽에는 Mac 전체 GPU·CPU 사용률과 메모리 사용량 추정치가 보입니다. 아래쪽에는 기본 DXMT에서 표시한 FPS와 프레임 간격의 평균 및 95백분위수(P95)가 표시됩니다. P95가 25ms라면 표본의 약 95%에서 화면 갱신 간격이 25ms 이내였다는 뜻입니다. 측정값이 4초 이상 갱신되지 않으면 숫자를 숨깁니다.
- 기본 DXMT를 쓰는 R.E.P.O.에서는 앱 안에서 프레임을 확인할 수 있습니다. PEAK의 DXVK나 R.E.P.O. 실험 모듈에서는 게임 내 Metal 성능 표시를 요청합니다. 표시는 게임과 실행 환경에 따라 달라집니다. 측정은 기본으로 꺼져 있습니다.
- 저장한 프로필은 같은 Proton-ish에서 Steam으로 직접 실행해도 적용됩니다. 게임별 설정을 해제하려면 **전역 설정** 모드를 선택하고 **실시간 성능 측정**을 끈 뒤 저장하세요.

### 앱 업데이트

왼쪽 아래 **업데이트 → 지금 확인**에서 공개 버전과 설치 버전을 비교할 수 있습니다. 2.2.1부터 앱이 실행 중일 때 하루에 한 번 GitHub Releases를 확인합니다. 새 버전의 서명을 검증한 후 백그라운드에서 다운로드하고 앱을 종료할 때 설치할 수 있습니다. macOS가 승인을 요청하는 경우 직접 확인하세요. **업데이트 자동 다운로드 및 설치**를 끄면 새 버전이 있을 때 알림만 받습니다. 이전에 선택한 업데이트 환경설정은 유지됩니다.

1.x에는 자동 업데이트 기능이 없습니다. 처음 한 번은 이 페이지 맨 위에서 DMG를 받아 **업데이트하고 열기**를 선택하세요. 기존 Steam 계정, 라이브러리와 설치한 게임은 유지됩니다.

### Proton-ish 관리

**톱니바퀴 → Proton-ish 관리…** 또는 왼쪽 아래 **Proton-ish 내장**을 누르세요. Steam 연결과 Highball 등록 상태를 확인하고, 기본 실행 도구와 컨트롤러 설정을 바꿀 수 있습니다. 게임별 Windows 환경, 백업, 플러그인 탭은 Proton-ish의 관리 화면을 사용하며 일부 항목은 영어로 표시됩니다.

- Mac용 Steam 로그인은 Steam에서 진행합니다. Proton-ish를 별도로 설치하거나 열 필요가 없습니다. 연결 점검은 **실행 환경 점검 및 설치**를 누르세요.
- 업데이트할 때 이전 GameBridge와 이 앱의 Steam 사본에 연결된 동일 버전의 사용자용 Proton-ish는 `~/Library/Application Support/GameBridge/Backups`에 보관됩니다. 다른 위치나 버전의 Proton-ish는 자동 이동하지 않습니다.
- Highball과 게임별 설정은 응용 프로그램 폴더 밖에 저장됩니다. 기존 Steam 및 게임 데이터는 유지됩니다. **게임별 Windows 환경**에서 삭제나 복구를 선택하기 전에는 저장 파일을 백업하세요.

게임 카드에는 Mac용 Steam에 저장된 배너가 먼저 표시됩니다. 배너가 없으면 게임 ID로 Steam 상점에 이미지를 요청합니다. 받은 이미지는 7일간 재사용하고, 인터넷이 끊기면 저장된 이미지나 기본 그림을 표시합니다. GameBridge는 이 요청에 Steam 로그인 정보나 쿠키를 사용하지 않습니다.

**전역 설정 → R.E.P.O. 전용 Metal 모듈 · 실험**은 기본적으로 꺼져 있습니다. Highball `x64-crossover26.3-r29`의 DXMT에서 중복 그래픽 호출을 줄입니다. 이 설정은 같은 환경의 Steam에서 직접 실행할 때도 R.E.P.O.에만 적용됩니다. 메인 메뉴에서 호출 횟수는 줄었지만 실제 플레이의 FPS 향상은 확인하지 못했습니다. 화면에 문제가 생기면 같은 항목을 끄고 게임을 다시 여세요.

[첫 게임 실행하기](#첫-게임-실행하기) · [문제 해결](#문제-해결)

## 첫 게임 실행하기

1. 왼쪽 아래에 **Mac용 Steam**이 보이는지 확인하세요. Windows용으로 표시되면 오른쪽 톱니바퀴에서 **Mac용 Steam · Proton-ish**를 선택합니다.
2. **Steam 열기**를 누릅니다. Steam이 본인 확인을 요청하면 Steam에서 직접 로그인합니다. GameBridge는 비밀번호나 인증 코드를 요구하지 않습니다.
3. 원하는 게임의 **설치**를 누르고 Steam에서 기본 저장 위치를 선택해 설치를 확정하세요. R.E.P.O.만 하려면 PEAK은 누를 필요가 없습니다.
4. 다운로드가 끝나면 **플레이**를 한 번 누릅니다. Windows 게임은 준비 단계와 경과 시간을 표시합니다. 첫 실행에는 전용 Windows 환경을 만들기 때문에 시간이 더 걸립니다.
5. 다른 게임은 **게임 추가 → Steam 게임 추가**에서 Steam 상점 주소나 앱 ID를 입력합니다.

다음에 열 때는 Finder에서 **⇧⌘G**를 누르고 `~/Applications`를 입력한 다음 **GameBridge**를 여세요. Dock에 끌어 놓아도 됩니다.

### 게임 삭제와 바로가기 정리

게임 카드 오른쪽 위 **⋯** 메뉴에서 두 가지 작업을 선택할 수 있습니다.

- **게임 삭제…**를 누르면 Steam에 등록된 게임 이름과 설치 용량을 확인할 수 있습니다. 게임을 종료하고 로컬 저장 파일을 백업한 뒤 **Steam에서 삭제…**를 누르세요. Steam에서 제거를 마치고 돌아오면 카드에 **설치** 버튼이 다시 나타납니다. 표시가 그대로라면 **⌘R**로 갱신하세요.
- **목록에서만 삭제…**는 GameBridge 바로가기만 지웁니다. 게임 파일은 그대로 남습니다.

게임 삭제는 현재 선택한 Steam에서 설치가 확인된 게임에만 표시됩니다. 별도로 추가한 EXE·MSI 원본은 GameBridge에서 삭제하지 않습니다. Steam 확인창이 뜨지 않으면 **⋯ → Steam 라이브러리 열기**에서 해당 게임의 **관리 → 설치 제거**를 사용하세요.

### 프레임 간격 조절하기

앱 상단에서 **전역 설정** 메뉴를 여세요. 게임별 프로필에 지정한 값이 우선합니다. Mac용 Steam에서 같은 버전의 Highball을 쓰는 모든 게임에 다음 실행부터 적용됩니다. Steam에서 직접 실행해도 적용됩니다. 이미 실행 중이라면 게임만 종료하고 다시 여세요.

- **최대 120 FPS**는 120Hz 화면에서, **최대 60 FPS**는 60Hz 화면이나 발열을 줄이고 싶을 때 시도해 보세요. DXMT의 프레임 상한이며 실제 FPS는 게임과 장면에 따라 달라집니다. 해상도와 게임 내 그래픽 설정은 그대로 유지됩니다.
- **MSync 사용**은 Wine의 동기화 방식을 바꿉니다. 게임에 따라 끊김이 늘 수 있습니다. **Metal 성능 표시**로 같은 장면을 비교해 보세요.
- **기본 설정으로 복원**을 누르면 GameBridge가 추가한 전역 설정과 R.E.P.O. 실험 모듈을 해제합니다. 게임별 설정은 유지됩니다. **게임 기본값**은 프레임 상한만 해제합니다.

이 메뉴는 Rosetta용 Highball이 기본 엔진이고 GameBridge가 관리할 수 있는 경우에만 보입니다. Proton-ish에 이미 별도 설정이 있다면 기존 설정을 유지합니다. 엔진 버전을 바꾸면 성능 설정도 다시 확인하세요.

## 문제 해결

| 보이는 증상 | 확인할 사항 |
| --- | --- |
| 실행 환경 설치를 눌러도 Rosetta 단계가 시작되지 않아요 | 왼쪽 아래 버전을 확인하세요. 2.2.3부터 임시 경로에서 실행돼도 응용 프로그램 폴더에서 서명이 일치하는 GameBridge를 찾아 설정합니다. 설치본이 없으면 **설치 시작**을 누를 때 사용자 응용 프로그램 폴더에 복사합니다. 기존 버전과 충돌하면 앱을 종료하고 최신 DMG에서 업데이트하세요. |
| 버튼을 눌러도 라이브러리가 안 보여요 | **Finder에서 보기**를 누르고 선택된 GameBridge를 여세요. Finder에서 ⇧⌘G를 누르고 `~/Applications/GameBridge.app`을 입력해도 됩니다. 시스템 응용 프로그램 폴더에 설치한 경우 `/Applications/GameBridge.app`을 열어 주세요. |
| 설치가 중간에 멈췄어요 | Rosetta 또는 Steam 창이 뒤에 있는지 확인하세요. Steam 로그인과 업데이트를 마치고 ⌘Q로 종료한 뒤 GameBridge에서 **계속**을 누르세요. |
| macOS에서 앱을 확인할 수 없대요 | GameBridge는 Apple 공증을 받지 않았습니다. 출처와 파일을 신뢰하는 경우에만 [Apple의 앱 열기 안내](https://support.apple.com/ko-kr/guide/mac-help/mh40616/mac)를 확인하세요. 파일 검증 실패나 악성 코드 경고가 뜨면 중단하세요. |
| 이미 다른 Steam에 연결돼 있어요 | 기존 연결은 자동 변경하지 않습니다. Proton-ish에서 현재 **Location**을 확인하고, 기존 설정을 유지하려면 설치를 중단하세요. |
| Steam에서 설치나 플레이가 안 돼요 | 일반 Steam이 열려 있다면 ⌘Q로 종료하세요. **톱니바퀴 → Proton-ish 관리…**에서 연결 상태를 확인한 뒤 GameBridge에서 Steam을 다시 엽니다. |
| 다운로드가 끝났는데 아직 설치 버튼이 보여요 | GameBridge에서 ⌘R을 누릅니다. 외장 드라이브에 설치한 게임은 Steam 라이브러리에서 바로 실행하세요. |
| R.E.P.O. 창이 안 떠요 | **Steam 보기**로 로그인, 클라우드 동기화, 업데이트 창을 확인하세요. 첫 실행 때는 Windows 환경을 준비하므로 메뉴가 나타나기까지 1분 이상 걸릴 수 있습니다. 환경에 따라 달라집니다. |
| 소리가 안 들어가요 | macOS **시스템 설정 → 개인정보 보호 및 보안 → 마이크**에서 실제 사용하는 앱의 권한을 확인하세요. |
| Steam 업데이트 후 실행되지 않아요 | [Proton-ish 릴리스](https://github.com/MagnusPladsen/Proton-ish/releases)에서 해당 Steam 버전 지원 여부를 확인하세요. 호환 도구와 게임에 따라 실행이나 멀티플레이가 제한됩니다. [VAC 관련 제한](https://github.com/MagnusPladsen/Proton-ish/blob/main/docs/using-proton-ish.md#good-to-know)도 확인하세요. |

설치 상태만 확인하려면 소스 폴더에서 `/bin/zsh -f Setup/prepare.zsh --check`를 실행합니다. R.E.P.O.의 호환 환경 기록은 아래 폴더의 `protonish-run.log`입니다. 공개 이슈에는 계정 정보, 컴퓨터 사용자 이름, 전체 로그를 올리지 마세요.

```text
~/Library/Application Support/Steam/steamapps/compatdata/3241660
```

## 업데이트와 복구

- [최신 릴리스](https://github.com/somonox/GameBridge/releases/latest)에서 DMG를 받아 수동으로 설치할 수도 있습니다. 앱을 완전히 종료하고 설치 화면에서 **업데이트하고 열기**를 누르세요. 수동 설치기는 기존 버전을 `~/Library/Application Support/GameBridge/Backups`에 보관합니다.
- 기존 Steam으로 돌아가려면 게임과 Steam을 종료하고, 처음 설치한 원본 Steam을 여세요. 원본은 보통 `/Applications/Steam.app`에 있고 통합 설치로 새로 받은 경우 `~/Applications/Steam.app`에 있습니다.
- 성능 설정도 지우려면 먼저 각 게임의 **게임 설정**에서 **전역 설정** 모드를 저장하고 측정을 끄세요. 이어서 **전역 설정 → 기본 설정으로 복원**을 누르세요. GameBridge 앱만 지우려면 `~/Applications/GameBridge.app`을 휴지통으로 옮기세요. Proton-ish 연결을 해제하려면 게임 저장 파일을 먼저 백업하고 전용 사본 경로를 확인한 뒤 Proton-ish의 복구 기능을 사용하세요. **Steam의 steamapps와 GameBridge의 Windows 폴더에는 게임과 저장 파일이 있을 수 있습니다.**

<details>
<summary>선택 사항 · Windows용 Steam 및 일반 EXE/MSI</summary>

Mac용 Steam으로 레포를 플레이하는 데 이 단계는 필요 없습니다. Windows용 Steam은 별도 로그인과 Steam Guard 인증이 필요할 수 있습니다. 소스 폴더에서 아래 스크립트를 실행하면 [Sikarugir Wine](https://github.com/Sikarugir-App/Engines/releases/tag/v1.0)과 [그래픽 라이브러리](https://github.com/Sikarugir-App/Template/releases/tag/v1.0), Windows용 Steam을 설치하고 DirectX 11을 테스트합니다.

```sh
/bin/zsh -f Setup/prepare-windows.zsh
```

톱니바퀴 메뉴에서 **Windows용 Steam · Wine**을 선택하세요. 일반 파일은 **게임 추가 → Windows 파일 추가**로 등록합니다. Wine에서 실행한 프로그램이 Mac 파일에 접근할 수 있으므로 신뢰하는 설치 파일만 사용하세요.

</details>

<details>
<summary>개발자용 · 직접 빌드와 테스트</summary>

이 저장소의 소스 폴더에서 실행합니다. 빌드에는 Swift 컴파일러, macOS SDK, `iconutil`과 [librsvg](https://formulae.brew.sh/formula/librsvg)의 `rsvg-convert`가 필요합니다. 공개 배포용 DMG는 아래의 `./Setup/dmg.zsh`로 만드세요. 이 명령은 `./build.zsh --public`으로 컴파일하고 임시 폴더에서 필수 파일을 내려받아 검증합니다. `--full`은 개인용 오프라인 빌드로만 사용하세요. Highball r29가 있으면 Python 3으로 실험 모듈도 빌드합니다.

```sh
./build.zsh
swiftc Sources/Runtime.swift Sources/Library.swift Sources/MacSteam.swift Tests/Checks.swift -o build/checks
./build/checks
/bin/zsh -f Setup/prepare.zsh --verify-downloads
```

마지막 명령은 1.2.0 배포 파일을 임시 폴더에 받아 검사한 뒤 정리합니다.

**공개 DMG 빌드**에는 Python 3.11 이상과 Highball `x64-crossover26.3-r29` 원본 설치가 필요합니다. 기본 설치 경로가 다르면 `HIGHBALL_ENGINE`에 해당 버전의 폴더를 지정하세요. DMG 제작에는 dmgbuild 1.6.7 또는 uvx가 필요합니다. 빌드 스크립트가 서명, 디스크 이미지, 임시 경로에서 설치본 찾기와 충돌 처리를 검사합니다. Features 테스트는 임시 홈에서 Steam과 실행 엔진을 모의 구성해 첫 설정과 재시도를 검사합니다.

```sh
./Setup/dmg.zsh
swiftc Sources/{Runtime,Library,MacSteam,SteamBanner,MetalEngine}.swift Tests/IntegrationChecks.swift -o build/integration-checks
./build/integration-checks
./Tests/Features.zsh
ls build/Release/v2.2.3/
```

R.E.P.O., PEAK, Puyo Puyo Tetris 2의 배너가 Mac용 Steam에 저장돼 있다면 `./build/integration-checks --live`로 세 게임의 로컬 이미지, 오프라인 캐시와 PEAK 상점 요청도 검사할 수 있습니다.

앱 업데이트에는 [Sparkle](https://sparkle-project.org/) 2.10.0을 사용합니다. 릴리스용 Mac에서 버전과 빌드 번호를 올리고 DMG를 검사한 후 `./Setup/appcast.zsh`를 실행합니다. 이 명령은 키체인의 `local.gamebridge.launcher.updates` 키로 자동 업데이트용 ZIP과 `appcast.xml`을 서명하고 검증합니다. DMG와 ZIP의 SHA-256은 `SHA256SUMS`에 있습니다. 명령 자체는 업로드하지 않습니다. 배포할 때는 해당 버전 태그에 DMG, ZIP, `SHA256SUMS`와 서명된 `appcast.xml`을 함께 첨부하세요. 별도 프로젝트로 배포할 때는 공개 키와 GitHub 주소를 프로젝트에 맞게 변경하세요.

실험 모듈은 [Highball용 DXMT 소스](https://github.com/gauthierpiarrette/dxmt/tree/5c50790b488334dc4ba300c2500ba4680315fa1c)를 사용합니다. 수정한 소스, 빌드 방법과 라이선스는 앱 내부의 `Contents/Resources/Metal/GameBridgeMetal-source.zip`에 있습니다. [Proton-ish 1.0.87](https://github.com/MagnusPladsen/Proton-ish/tree/v1.0.87)의 앱 소스와 라이선스, 통합 코드는 앱의 `Contents/Resources/ProtonSource`에 있습니다. 결합된 앱의 배포 조건 및 원본 프로젝트 정보는 [NOTICE](NOTICE.md)에서 확인하세요.

</details>
