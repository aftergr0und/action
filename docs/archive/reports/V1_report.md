# [코덱스 → 클로드] V1 그래픽·이펙트·애니메이션

## 구현 내용과 변경 파일

### 검수 후 수정

[원본과 수정본 비교](../../reports/media/V1/comparison.png)에서 왼쪽은 검수 전, 오른쪽은 검수 후다. 한 칸은 480×270이며 위부터 대기, J1, J2, J3, 완벽 패링, 완벽 회피 순이다. 두 화면을 같은 크기로 놓고 팔꿈치가 얼굴을 가리는 자세, 궤적의 광원 이음새, 반격 피해 숫자와 PARRY 겹침, 헛패링 소용돌이 대비를 수정했다.

1. 전투 카메라를 유지하고 리그의 좌표와 부위 도트를 확대했다. 플레이어는 대기 기준 약 60px, 머리 10px, 가론은 약 80px다. 1차 V1의 이동·공격 거리, 판정 상자와 패링·회피 시간은 바꾸지 않았다. `game/telegraph.gd`에서 경고 영역을 전투 화면과 교차시키고 화면 끝의 탄과 타이밍 신호가 HUD나 바깥으로 잘리지 않게 했다. 도약 중 검이 HUD를 침범하지 않도록 준비 각도도 조정했다.
2. 배경에 옅은 청회색 안개를 덧입히고 인물에는 어두운 1px 외곽선과 가장자리 빛을 넣었다. 팔꿈치와 무릎은 관절과 앞뒤 마디의 명도를 나눴다.
3. 대기 상태 카타나는 손잡이와 끝을 합해 약 47~48px다. 연격에서 팔을 뻗을 때 칼의 화면상 길이를 줄여 끝과 궤적이 기존 판정 거리에 맞도록 했다.
4. 가론은 회색 강철 투구, 흉갑, 어깨와 다리 판금에 국소적으로 녹을 넣었다. 붉은 망토는 유지했다.
5. J1은 5px 짧은 상승 호, J2는 6px 높은 역방향 호, J3는 4px 낮은 호와 직선 찌르기다. 판정 3·3·4틱 동안 유지하며 히트스톱 중에는 정지한다. 발도·일섬·올려베기·반격에는 흰 선과 10틱 잔광을 더했다. 명중에는 은색·금색 불꽃과 섬광이 생긴다.
6. PARRY·GUARD·DODGE·BREAK!는 10px에서 14px로 키우고 외곽선을 넣었다. 피해 숫자는 10px를 유지했다.

### 기본 구현

- `game/project.godot`, `game/data/*.json`, `fight.gd`, `patterns.gd`, `katana.gd`에서 480×270, 기본 창 1440×810, 정수 배율과 60 Hz를 적용했다. 기존 거리·속도·중력·판정 치수를 1.5배로 환산했다. 패링과 회피 시간은 유지했다.
- `art/parts.txt`, `art/parts.ps1`, `game/assets/parts.png`, `game/rig.gd`에서 머리와 방패 도트, 흉갑과 코트, 양쪽 위팔·아래팔·허벅지·정강이, 손과 검을 합성한다. 관절 사이를 정수 픽셀로 채우고 바뀐 자세만 다시 굽는다. 팔과 검은 손 좌표를 공유한다. 머리카락·코트·목도리·망토는 앞선 자세를 따라온다. 기존 단일 캐릭터 이미지는 전투에서 쓰지 않는다.
- `game/poses.gd`는 골반 높이, 상체 기울기, 양손·발, 검 각도를 공격 단계와 경고 시간으로 보간한다. `weapon.gd`, `katana.gd`, `patterns.gd`의 `create_rig()`, 자세 표와 `trail()`을 통해 장비와 보스별 그림과 궤적을 바꿀 수 있다. 다른 무기·보스·허브는 구현하지 않았다.
- `game/arena.gd`, `pixels.gd`, `mono.gdshader`, `warnings.gd`에 36px HUD, 시차 배경과 재, 가산광, 타격과 방어 연출, 페이즈 줌과 색조, 승리 직후 60틱 슬로모션과 패배 흑백 처리를 넣었다. 경고는 월드 효과보다 앞에 그린다. 공통 입자 함수는 먼지·불꽃·녹·피격 입자 외에 등불 불티와 번개 조각도 지원한다.
- `game/tests.gd`, `simulate.gd`, `capture.gd`에서 좌표 기준을 갱신하고 자세·이동·일섬 검사를 추가했다. 캡처는 실제 전투 장면에서 초기 위치, 패턴, 기, 체력과 입력 시점을 지정한 시뮬레이션이다.

## 실행 및 재현 방법

저장소 루트에서 `run_game.bat`을 실행한다. A/D 이동, Space 점프, Shift 회피, Q 패링, J 연격, K 발도, L 일섬, R 회복이다. K를 0.5초 이상 유지한 뒤 놓으면 차지 발도, K를 누른 채 Q를 누르면 카운터 자세다. 완벽 패링 후 0.5초 안에 J로 반격한다.

검증에 사용한 PowerShell 명령이다. 앱 데이터 경로는 검증 프로세스에서만 쓰기 가능한 임시 위치로 바꿨다.

```powershell
$g = "$env:USERPROFILE\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"
$env:APPDATA = "$PWD/game/.godot"
& $g --headless --path game --log-file .godot/check.log --import
& $g --headless --path game --log-file .godot/check.log --script tests.gd --quit-after 500
& $g --headless --path game --log-file .godot/check.log res://arena.tscn --quit-after 360
& $g --headless --path game --log-file .godot/check.log res://warnings.tscn --quit-after 100
& $g --headless --path game --log-file .godot/check.log --script simulate.gd
$p = Start-Process -FilePath $g -WindowStyle Hidden -ArgumentList '--path game --log-file .godot/v1.log --position -6000,-6000 --resolution 480x270 --script capture.gd --quit-after 600' -PassThru
$p.WaitForExit(16000)
$p.ExitCode
git diff --check
```

## 완료 기준별 테스트 결과

1. 가져오기, 두 장면, 테스트, 시뮬레이션, Compatibility 렌더 캡처 모두 종료 코드 0. Godot 4.8에서 **422개 검사 통과, 실패 0**. 기존 372개와 V1 41개, 검수 후 9개다. 마지막 9개는 키와 무기 길이, 연격별 칼끝과 궤적 시간, 도약 경고 중 검 끝의 HUD 침범을 검사한다. 모든 실행에서 Windows 인증서 저장소 메시지가 있었으며 최종 실행에서 프로젝트 스크립트·셰이더 오류는 없었다.
2. 대기 6, 달리기 8, 상승·정점·낙하 각 2, 공중제비 6, 착지 3, 회피 6, 패링 4, 헛패링 4, 피격 3, 사망 8, 회복 8을 기준으로 자세를 구성했다. 자동 검사는 상태별 서로 다른 자세의 최소 수와 공격별 키 등록을 확인한다. 픽셀 결과는 아래 시퀀스에서 표본 검토했다.
3. J1 짧은 상향 호, J2 역방향 비틀기, J3 전진 찌르기, JJK 반달, K 납도와 섬광, L 단계별 관통선, 카운터 자세와 회전 반격을 분리했다. 발도 이동 경로 판정과 일섬 단계별 정지·반전을 검사했다.
4. 완벽 패링은 금색 원과 불꽃 16개, 8틱 정지, 6틱 증광과 24틱 PARRY를 쓴다. 일반 패링은 은색 원과 불꽃 5개, GUARD를 쓴다. 회피 잔상은 일반 2개, 완벽 4개다. 무적 윤곽, 피격 테두리 12틱, 명중 1틱 점멸, 강타 충격파, 그로기 별과 게이지 점멸을 확인했다. 실제 크기 검토 후 가론 방패와 어깨를 벌리고 검이 바닥 아래로 내려가는 문제, 떠 보이는 기둥, 패배 화면 그리기 오류를 수정했다.
5. 480×270 화면을 시간순으로 세로 연결한 PNG 28개를 모두 다시 캡처했다. 별도로 검수 전 보관본과 최종본의 같은 틱을 추출해 비교 이미지 1개를 만들었다. 한 칸이 한 시점이며 간격은 장면마다 다르다. 정확한 샘플 틱은 `capture.gd`의 cases에 있다.

검수 후 입력 스크립트 시뮬레이션 240회를 다시 실행했다. 이전과 같은 결과로, 수준 0~5별 승리는 각각 0, 0, 1, 6, 27, 40회였다. 수준별 40회이며 수준 5의 승리 시간 중앙값은 88.08초였다. 사람의 플레이 난이도를 추정하는 자료로 쓰지 않았다.

## 애니메이션 확인 자료

| 검수 대상 | 연속 화면 |
|---|---|
| 카타나 기본기 | [J1·J2·J3 각 3장](../../reports/media/V1/combo.png) · [JJK](../../reports/media/V1/upper.png) · [짧은 발도](../../reports/media/V1/tap.png) · [차지 발도](../../reports/media/V1/draw.png) |
| 일섬 | [기 1](../../reports/media/V1/flash1.png) · [기 2](../../reports/media/V1/flash2.png) · [기 3과 반전](../../reports/media/V1/flash3.png) |
| 패링 | [완벽](../../reports/media/V1/parry.png) · [일반](../../reports/media/V1/guard.png) · [실패](../../reports/media/V1/miss.png) · [카운터 자세와 반격](../../reports/media/V1/counter.png) |
| 회피·피격 | [완벽 회피](../../reports/media/V1/dodge.png) · [일반 회피](../../reports/media/V1/roll.png) · [피격](../../reports/media/V1/hurt.png) · [그로기](../../reports/media/V1/break.png) |
| 가론 | [3연 베기](../../reports/media/V1/cut.png) · [방패 돌진](../../reports/media/V1/rush.png) · [도약 내려찍기](../../reports/media/V1/slam.png) · [결투의 예](../../reports/media/V1/duel.png) · [녹 파편](../../reports/media/V1/fan.png) · [분노 연격](../../reports/media/V1/fury.png) |
| 기본 동작 | [대기](../../reports/media/V1/idle.png) · [달리기](../../reports/media/V1/run.png) · [이중점프](../../reports/media/V1/jump.png) · [회복](../../reports/media/V1/drink.png) |
| 화면 연출 | [페이즈 변화](../../reports/media/V1/phase.png) · [승리](../../reports/media/V1/victory.png) · [패배](../../reports/media/V1/defeat.png) |

## 미확인 항목과 결정이 필요한 사항

- 발도는 첫 판정 틱에 이동 거리를 한 번에 적용하고 지나간 구간도 판정한다. 기존 4틱 분할 이동과 도착 시점이 달라졌다. 일섬 정지는 3·5·8틱, 3단 반전은 첫 3틱으로 정했다. 기존 M1 체력과 피해 배율을 유지했다. 캐릭터 외형과 피격 상자는 별도이며 기존 판정 크기를 1.5배로 유지했다.
- `art/palette.png`는 남색·청록과 함께 검수 후 강철·안개·광원 색을 반영했다. 32칸과 경고색은 유지했으며 새 색의 Resurrect 64 일치 여부는 미확인이다. 후속 무기·보스 연결과 등불·번개는 해당 스테이지 실장 전이라 미검증이다.
- Windows에서 `Failed to read the root certificate store`가 반복됐다. 초기 로그와 셰이더 캐시 쓰기 오류는 검증 경로 변경 뒤 재발하지 않았다. 아트 원본 변환은 로컬 스크립트 실행 정책 때문에 동일한 PowerShell 그리기 명령을 직접 실행했다. 외부 설치·다운로드는 없었다.
- `run_game.bat`은 변경하지 않았고 대상 실행 파일과 시작 장면을 확인했다. 사용 중인 데스크톱에 창을 띄우는 배치 직접 실행, 사람 플레이, 모든 화면 경계에서의 수동 확인, 실제 1440×810·1920×1080 디스플레이 검수와 60 FPS 성능 측정은 하지 않았다.
