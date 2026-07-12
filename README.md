# 터치바 메모 (TouchBarBubble)

**한국어** · [English](README.en.md)

> **TouchBarBubble** — Sticky notes that float on your MacBook's Touch Bar.
> The bubble changes color as the deadline approaches.

할 일을 구름 버블로 터치바에 띄워놓는 메모 앱.
기한이 다가올수록 버블 색이 변해서, 눈 돌릴 필요 없이 키보드 위에서 마감이 느껴진다.

- 가장 임박한 메모 하나가 420pt 터치바 전체 폭에 둥둥 떠다님
- 잔여 시간에 따라 색이 변함:
  **민트**(1시간+ 여유) → **노랑**(1시간 이내) → **주황 펄스**(10분 이내) → **회색+빨강 테두리**(기한 지남, `+경과` 표시)
- 기한 없는 메모는 라벤더색으로 느긋하게 부유
- 임박할수록 버블이 더 빠르게 출렁이고 글로우가 강해짐
- 메모는 JSON으로 영속화 (`~/Library/Application Support/TouchBarBubble/memos.json`)

## 설치 (다운로드)

1. [d2rmm.com](https://d2rmm.com)에서 최신 `TouchBarBubble-x.x.x.zip` 다운로드 후 압축 해제
2. `TouchBarBubble.app`을 응용 프로그램 폴더로 이동
3. **첫 실행**: 앱을 우클릭 → 열기 → "열기" 확인
   (무료 배포 앱이라 Apple 공증이 없어 첫 1회만 필요합니다)

## 빌드 & 실행

```sh
./build.sh          # TouchBarBubble.app 생성
open TouchBarBubble.app
```

실행하면 터치바에 버블이 바로 나타납니다.
터치바 오른쪽 컨트롤 스트립의 💬 버튼으로 열고 닫을 수 있습니다.

## 사용법

| 위치 | 동작 |
|------|------|
| 터치바 버블 탭 | 새 메모 입력창 열기 |
| 터치바 ✓ 버튼 | 현재 표시 중인 메모 완료 |
| 터치바 ˅ 버튼 | 터치바에서 숨기기 |
| 메뉴바 🫧 목록에서 메모 클릭 | 해당 메모 완료 |

입력창은 글라스(블러) 스타일 — 제목만 쓰면 기한 없는 메모,
날짜/시간 체크를 켜면 마감 있는 메모가 된다. Enter로 추가, Esc로 취소.

## 메뉴바 (🫧 아이콘)

- 활성 메모 목록 (최대 5개, 클릭 = 완료)
- 새 메모 (N), 클립보드 내용으로 바로 추가 (⇧⌘V)
- 완료 항목 지우기 / 전체 지우기
- 터치바 표시/숨기기 (B), 언어 선택, 로그 열기, 종료 (Q)

## 동작 원리

TouchBarDino와 같은 구조:

- Pock 등에서 쓰는 비공개 API(DFRFoundation)로 앱이 포커스되지 않아도
  터치바에 시스템 모달로 표시
- 매 프레임(30fps)을 2x 비트맵으로 구워 테두리 없는 NSButton 이미지로 표시
- 버블 아이템 폭은 420pt — 이보다 넓으면 NSTouchBar가 조용히
  레이아웃에서 탈락시킴 (시리즈에서 얻은 교훈)

## 한계

- 비공개 API를 사용하므로 macOS 업데이트에서 깨질 수 있음 (Pock과 같은 리스크)
- 터치바가 있는 MacBook Pro (2016–2020)에서만 의미가 있음

## 라이선스

MIT — [LICENSE](LICENSE)
