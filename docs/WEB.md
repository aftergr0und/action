# 브라우저판 (itch.io)

## 만들기
Godot 4.8과 내보내기 템플릿(편집기 → 내보내기 템플릿 관리)이 있어야 한다.

    python tools/build_web.py        # → build/the-boss-web.zip (약 15.5 MB)

소리 굽기(`game/web/bake.gd`) → 웹 내보내기(`game/export_presets.cfg`) → zip 순서. 구운 소리와 zip은 커밋하지 않는다.

## itch.io 설정
| 항목 | 값 |
|---|---|
| Kind of project | HTML |
| 업로드한 zip | "This file will be played in the browser" 체크 |
| Embed 크기 | 960 × 540 (화면 480×270의 2배. 480×270의 정수배여야 여백이 없다) |
| Fullscreen button | 켜기 |
| Mobile friendly | 끄기 (키보드·마우스 전용) |
| SharedArrayBuffer support | 끄기 (스레드를 쓰지 않는다) |

## PC판과 다른 점 (`settings.gd`의 `S.web`일 때만)
- 소리·음악: 브라우저는 스레드가 하나라 게임 중에 합성하면 멈춘다. 미리 구운 파일을 읽는다. 첫 클릭·키 입력 전에는 브라우저가 소리를 막는다.
- P가 Esc 역할도 한다. 전체 화면에서는 브라우저가 Esc를 가져가기 때문. 전체 화면이 풀리거나 다른 곳을 클릭하면 전투가 멈춘다.
- 설정의 창 크기 대신 전체 화면 켬/끔, 타이틀의 종료 없음.
- 저장은 브라우저 안(IndexedDB). 사이트 데이터를 지우거나 기기를 바꾸면 사라지고, PC판과 이어지지 않는다. 저장이 막힌 브라우저면 타이틀에 알린다. 저장 폴더 이름(`custom_user_dir_name.web`)을 바꾸면 기존 플레이어의 기록이 사라지니 바꾸지 않는다.

## 확인한 것 (2026-12-22, 리눅스 Chromium, 그래픽 카드 없음)
- itch.io처럼 다른 주소의 틀 안에서: 새 게임 → 캠프 → 가론전, 음악과 효과음, 새로고침·브라우저 재시작 뒤 이어하기, 전체 화면, 자동 일시정지.
- 보스 10명 후반전의 계산 시간 중앙값 4.9~7.7ms (한도 16.7ms), 95퍼센타일 최대 12.8ms.
- 미확인: 실제 itch.io 페이지, 그래픽 카드가 있는 PC에서의 체감 속도, 파이어폭스·사파리.
