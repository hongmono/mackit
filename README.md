# MacKit

Hammerspoon 설정을 대체하는 macOS 메뉴바 앱입니다.

- 오른쪽 Command를 F18로 바꿉니다(hidutil). 깨어남과 키보드 연결 때 다시 적용하고, 종료하면 해제합니다.
- 입력 소스가 바뀌면 화면 가운데에 HUD를 띄웁니다.
- Ghostty가 활성화되면 입력 소스를 ABC로 바꿉니다.
- TipTap: 한 손가락을 누른 채 다른 손가락으로 왼쪽/오른쪽을 탭하면 이전/다음 탭으로 이동합니다.

## 빌드

```sh
scripts/build.sh          # build/MacKit.app 생성 및 서명
swift run mackit-selftest # TipTap 인식기 테스트
```

## 설치

1. `cp -R build/MacKit.app /Applications/`
2. `/Applications/MacKit.app`을 실행합니다.
3. 메뉴바 키보드 아이콘 > "Accessibility 권한 열기"에서 MacKit을 허용합니다. TipTap과 메뉴 탭 전환에 필요합니다. 허용 후 2초 안에 자동으로 켜집니다.
4. Hammerspoon을 종료합니다. 같은 hidutil 매핑과 TipTap을 동시에 쓰면 탭이 두 번 넘어가고, Hammerspoon이 종료되면서 MacKit 매핑을 지울 수도 있습니다.
5. 메뉴바에서 "로그인 시 실행"을 켭니다.
