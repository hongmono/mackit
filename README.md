# MacKit

[![CI](https://github.com/hongmono/mackit/actions/workflows/ci.yml/badge.svg)](https://github.com/hongmono/mackit/actions/workflows/ci.yml)

키 매핑, 입력기 HUD, 앱별 입력기, 트랙패드 TipTap 탭 전환을 담은 macOS 메뉴바 앱입니다.

- 어떤 키든 다른 키로 바꿉니다(hidutil). 기본 규칙은 오른쪽 Command → F18이고 설정 창에서 규칙을 추가·수정·삭제합니다. 다른 UserKeyMapping 항목은 건드리지 않고 내 항목만 병합합니다. 깨어남과 키보드 연결 때 다시 적용하고, 규칙을 고치거나 종료하면 내 항목만 뺍니다.
- 입력 소스가 바뀌면 포커스 창이 있는 화면에 HUD를 띄웁니다. 색, 글자, 크기, 위치, 시간, 입력기별 문구를 설정에서 꾸밉니다.
- 앱이 활성화되면 규칙에 따라 입력 소스를 바꿉니다(기본: Ghostty → ABC).
- 메뉴바 > 설정…(⌘,)에서 시스템 설정 모양의 설정 창을 엽니다.
- TipTap: 한 손가락을 누른 채 다른 손가락으로 왼쪽/오른쪽을 탭하면 이전/다음 탭으로 이동합니다. 메뉴바 > TipTap 설정에서 감도 프리셋(원본/민감/둔감), 앱별 끄기, 터치 기록을 다룹니다.

## 설치 (Homebrew)

```sh
brew trust hongmono/tap   # Homebrew가 서드파티 tap 신뢰를 요구할 때 한 번
brew install --cask hongmono/tap/mackit
```

## 빌드

```sh
scripts/build.sh          # build/MacKit.app 생성 및 서명
swift run mackit-selftest # 단위 시험
swift scripts/make-icon.swift assets/AppIcon.png # 아이콘 다시 그리기
scripts/snapshots.sh <폴더> # 설정 창 페이지를 PNG로 저장(MacKit --snapshot <page> <out.png> [dark])
swift run mackit-selftest replay fixtures/synthetic-small.jsonl # 터치 기록 재생
```

서명 ID는 저장소에 없습니다. 환경 변수 `MACKIT_SIGN_IDENTITY`나 커밋하지 않는 `scripts/signing.local`에 적습니다.

```sh
security find-identity -v -p codesigning   # Developer ID 해시 확인
echo 'MACKIT_SIGN_IDENTITY=<해시>' > scripts/signing.local
```

같은 Developer ID로 서명하면 재빌드해도 손쉬운 사용 권한이 유지됩니다. 인증서가 없으면 `MACKIT_SIGN_IDENTITY=- scripts/build.sh`로 ad-hoc 빌드를 만들 수 있지만, 빌드할 때마다 권한을 다시 줘야 합니다.

## CI / 릴리스

- `main` 푸시와 PR마다 GitHub Actions가 self-test, 터치 기록 재생, ad-hoc 패키징을 돌립니다.
- `v*` 태그를 푸시하면 `MacKit-<버전>.zip`을 GitHub Release에 올립니다. 저장소 시크릿 `MACOS_CERT_P12`(base64 p12)와 `MACOS_CERT_PASSWORD`가 있으면 Developer ID로 서명하고, App Store Connect API 키 `NOTARY_KEY_P8_BASE64`·`NOTARY_KEY_ID`·`NOTARY_ISSUER_ID`까지 있으면 공증합니다. 없으면 ad-hoc 빌드를 올립니다. `TAP_PUSH_TOKEN`이 있으면 [hongmono/homebrew-tap](https://github.com/hongmono/homebrew-tap)의 `Casks/mackit.rb` 버전과 sha256을 갱신합니다.

## 소스에서 설치

1. `cp -R build/MacKit.app /Applications/`
2. `/Applications/MacKit.app`을 실행합니다.
3. 메뉴바 키보드 아이콘 > "손쉬운 사용 권한 열기"에서 MacKit을 허용합니다. TipTap과 메뉴 탭 전환에 필요합니다. 허용 후 2초 안에 자동으로 켜집니다.
4. 메뉴바에서 "로그인 시 실행"을 켭니다.

## 라이선스

MIT
