# AGENTS.md

2D 픽셀 보스 러시 액션 「THE BOSS」. Godot 4.8, GDScript, PC 전용.
역할: **클로드** = 기획·디자인·검수 / **당신(코덱스)** = 구현·애니메이션·픽셀 아트·테스트. 세부 구현은 당신이 결정한다.

## 읽는 순서 (이것만 읽는다)

1. `docs/tasks/CURRENT.md` — 지금 할 일. "없음"이면 멈추고 보고한다.
2. `docs/CONTEXT.md` — 게임 상태·고정 규칙 (짧음).
3. 화면에 보이는 것을 바꾸면 `docs/ART_RULES.md`.
4. 명세가 지정한 절만 추가로. `docs/archive/`는 지정될 때만 연다.

## 명령 (Windows, `game/`에서 실행)

```powershell
$g = "$env:USERPROFILE\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"
& $g --headless --path . --import
foreach ($t in "tests","tests_m2","tests_v2","tests_m3","tests_m4","tests_growth","tests_g1","tests_t1","tests_x1","tests_x2","tests_x3","tests_u1","tests_fx","tests_d1","tests_trace","tests_links") { & $g --headless --path . --script "$t.gd" }  # 검사 16종, 실패 시 종료 코드 1. tests_m3은 뒤에 `-- <보스 0~9>`를 붙여 나눠 돌릴 수 있다
& $g --headless --path . --script sweep.gd -- 20     # 무기×보스×난이도 밸런스 (전 무기·실수 모델: -- 10 -1 -1 0.3 -1)
& $g --headless --path . --script sweep_tower.gd -- 2 1 30  # 탑 층별 밸런스 (판 수, 첫 층, 끝 층)
& $g --headless --path . --script journey.gd        # 새 저장에서 전투력 650까지 필요한 승수
& $g --headless --path . --script growth.gd          # 성장 속도
& $g --path . --script perf.gd -- -1 900             # 보스별 프레임 비용 (보스, 틱 수, 무기, 그림 폴더). 속도만 고쳤다면 fight·bodies 지문이 같아야 한다
& $g --path . --script capture_v3.gd                 # 캡처 (환경변수 BOSS=0~6, BRANCH=1) / capture_boss.gd (BOSS=3~6: 문·페이즈·쓰러짐)
& $g --headless --path . --script sheet.gd -- <폴더>  # 캐릭터 확대 시트
```
실행: 저장소 루트 `run_game.bat`.

## 코드 지도

| 영역 | 파일 |
|---|---|
| 장면 흐름 | `title.gd` / `hub.gd`(캠프) / `menus.gd`(시설 메뉴)·`glyphs.gd`(아이콘) / `entry.gd`(전투 시작·보상) / `arena.gd`(전투 장면·HUD) / `trace.gd`(입력 키와 나간 공격 표시) / `training.gd`(허수아비)·`ground.gd`(훈련장) |
| 전투 핵심 | `fight.gd`(한 틱: 이동·회피·패링·피격·장비 효과), `telegraph.gd`(경고) |
| 무기 | `weapon.gd` → `action_weapon.gd` → `katana/hammer/dual/bow/great/sickle/knuckle/staff/charge.gd`, `weapon_motion.gd`, `loadout.gd` |
| 스킬·속성 | `build.gd`(트리·장착 상태), `cast.gd`(발동), `skill_fx.gd`(스킬 그림), `data/skills.json`·`elements.json` |
| 보스 | `boss.gd`(공통 흐름) → `patterns.gd`(가론) / `iella.gd` / `volkar.gd` / `orgon.gd` / `karsha.gd` / `marionetta.gd` / `serin.gd` / `nidgran.gd` / `astra.gd` / `shade.gd`(셋은 `tactics.gd`의 데이터형 박자를 쓴다) (보스 추가 시 훅은 `boss.gd` 상단, 등록은 `loadout.gd`·`growth.json`) |
| 그림·연출 | `rig.gd`·`poses.gd`·`iella_rig.gd`·`volkar_rig.gd`·`orgon_rig.gd`·`karsha_rig.gd`·`marionetta_rig.gd`·`serin_rig.gd`·`nidgran_rig.gd`·`astra_rig.gd`·`shade_rig.gd`(리그), `orgon_fx.gd`·`karsha_fx.gd`·`marionetta_fx.gd`·`serin_fx.gd`·`nidgran_fx.gd`·`astra_fx.gd`·`shade_fx.gd`(보스 전용 이펙트), `equipment.gd`, `fx.gd`(이펙트), `scenery.gd`·`desert.gd`·`theatre.gd`·`heights.gd`(배경), `pixels.gd`, `mono.gdshader` |
| 성장·저장 | `profile.gd`(소지품·저장), `settings.gd` |
| 저주·탑·의뢰 | `curses.gd`+`data/affixes.json`, `tower.gd`+`data/tower.json`, `board.gd`+`data/bounties.json`, 유물 `data/relics.json`, 단련 `temper.json`, 룬 조합 `words.json`, 사냥꾼·보스 연구 `hunter.json`, 무기별 유파 `schools.json`(규칙은 `schools.gd`), 기본·유파 연계기 `links.json`(규칙은 `links.gd`, 이펙트는 `links_fx.gd`)(나머지 규칙은 `profile.gd`, 전투 효과는 `fight.gd`) |
| 소리 | `sfx.gd`, `music.gd` (합성) |
| 수치 | `data/*.json` — player·무기 9·보스 10·difficulty·feel(히트스톱)·growth |
| 검증 도구 | `tests*.gd`, `pilot.gd`(숙련 봇)·`pilot_human.gd`(사람 모델, 밸런스 기준), `sweep.gd`, `sweep_tower.gd`, `journey.gd`, `growth.gd`, `perf.gd`, `juice.gd`(정지·반전·흔들림 측정), `film.gd`(실전 순간 연속 캡처), `capture_*.gd`, `sheet.gd` |

## 규칙

- 수치는 `data/*.json`에 둔다. 코드에 박지 않는다.
- `docs/CONTEXT.md`의 "고정 규칙"은 바꾸지 않는다. 바꿔야 하면 보고서 "결정 필요"에 적고 다른 일을 계속한다.
- 새 판정·성장 로직에는 헤드리스 검사를 추가한다.
- 질문이 생겨도 멈추지 않는다: 가장 그럴듯한 해석으로 진행하고 보고서에 적는다.
- 탐색을 아낀다: 코드 지도로 파일을 바로 연다. 저장소 전체 검색·문서 전체 읽기를 피한다.

## 완료 시

1. 검사 16종 + 새 검사 통과, 밸런스에 영향이 있으면 `sweep.gd`.
2. `docs/reports/_TEMPLATE.md` 형식으로 `docs/reports/<작업>.md` (40줄 이내), 캡처는 `docs/reports/media/<작업>/`.
3. `docs/CONTEXT.md`의 "현재 구현"·"미확인"을 갱신.
4. 커밋·푸시 (작업 브랜치에만, `main` 금지).
