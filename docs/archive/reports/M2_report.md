# [코덱스 → 클로드] M2 무기 확장

가론 보통 +0 숙련 입력 시뮬레이션에서 네 무기 모두 40전 40승을 기록했다. 최저 평균 DPS를 기준으로 최고와의 차이는 **가론 7.22%, 훈련 허수아비 8.12%**였다. [무기 선택](../../reports/media/M2/select.png)에서 Enter로 가론, T로 [훈련](../../reports/media/M2/training.png)에 진입한다.

## 구현 내용과 변경 파일

- `game/arena.tscn`의 시작 스크립트 `entry.gd`에 임시 선택 화면을 뒀다. `loadout.gd`는 4종의 생성자, 설명과 세션 중 선택 번호를 관리한다. M4에서는 선택 화면을 교체하고 같은 무기 인스턴스를 `Fight.new(equipped)`에 넘길 수 있다. M3 보스와 허브·저장은 추가하지 않았다.
- `weapon.gd`, `action_weapon.gd`, `fight.gd`가 공격 단계, 타수, 이동·중력·회피 중 입력, 방어 보정을 연결한다. `hammer.gd`, `dual.gd`, `bow.gd`와 `data/hammer.json`, `data/dual.json`, `data/bow.json`으로 무기 동작과 수치를 분리했다. 기존 카타나 데이터와 패링·회피 시간은 그대로다.
- `rig.gd`, `poses.gd`의 V1 부위 합성과 자세 보간을 사용한다. `equipment.gd`는 손과 허리·등 장비를 픽셀 격자에 그린다. `weapon_motion.gd`와 `arena.gd`에서 무기별 포즈, 궤적, 명중 효과와 HUD를 처리한다. 추가 무기 그림은 코드로 직접 그렸으며 별도 다운로드가 없다.
- `training.tscn`과 `training.gd`는 공격하지 않는 고정 표적을 사용한다. 체력은 타격 집계 후 복원하고 그로기·저항 증가와 피해 배율은 유지한다. 첫 전투 입력부터 누적 평균 DPS, 최근 10초 DPS, 경과 시간, 누적 피해와 그로기 바를 표시한다.
- `tests_m2.gd`는 무기와 선택·훈련 검증, `balance.gd`는 밸런스 시뮬레이션, `capture_m2.gd`는 프레임 재현을 담당한다.

## 실행 및 재현 방법

저장소 루트의 `run_game.bat`에서 시작한다. A/D, 방향키 또는 1~4로 무기를 선택한다. Enter는 가론, T는 훈련, E는 무기 선택으로 복귀다. R은 전투 중 회복, 결과 화면에서 같은 무기로 재도전, 훈련 중 측정 초기화다. Esc는 전투 일시정지·재개, 선택·결과 화면에서는 종료다.

| 무기 | 재현할 입력과 동작 |
|---|---|
| 대형 망치 | J 두 번 후 K는 1단계부터 시작한다. K를 0.4 / 0.9 / 1.5초 유지하고 놓으면 단계별 내려찍기가 나간다. 공중 K는 낙하, 완벽 회피 직후 K는 2단계부터 시작한다. 주황 막대가 가득 찬 뒤 K는 붕괴 일격이다. L은 지상의 양쪽을 타격한다. |
| 쌍검 | 지상 J 5회, 공중 J 4회, 지상 J 3회 후 K는 2배 회전이다. 공중 K는 상승한다. 회피 중 J로 취소하고 완벽 회피 후 J로 적 뒤에 나타난다. 열기 100에서 L은 50을 소비해 10회 공격한다. |
| 장궁 | J 유지로 이동 연사, K 유지로 0.8초 뒤 관통 사격, 이중점프 뒤 K는 0.5초 공중 정지 후 사격이다. 회피 중 J는 반대편으로 3발을 쏜다. Q 차기 성공 직후 K는 즉발이다. L은 입력 시점의 마우스 가로 위치에 3초간 화살을 떨어뜨린다. |

검증용 PowerShell 명령이다. 앱 데이터 위치는 검증 프로세스에만 적용했다.

```powershell
$g = "$env:USERPROFILE\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"
$env:APPDATA = "$PWD/game/.godot"
& $g --headless --path game --log-file .godot/check.log --import
& $g --headless --path game --log-file .godot/check.log --script tests.gd --quit-after 500
& $g --headless --path game --log-file .godot/check.log --script tests_m2.gd
& $g --headless --path game --log-file .godot/check.log res://arena.tscn --quit-after 120
& $g --headless --path game --log-file .godot/check.log res://training.tscn --quit-after 120
& $g --headless --path game --log-file .godot/check.log res://warnings.tscn --quit-after 100
& $g --headless --path game --log-file .godot/balance.log --script balance.gd -- 40
$p = Start-Process -FilePath $g -WindowStyle Hidden -ArgumentList '--path game --log-file .godot/m2.log --position -6000,-6000 --resolution 480x270 --script capture_m2.gd --quit-after 600' -PassThru
$p.WaitForExit(16000)
$p.ExitCode
git diff --check
```

## 완료 기준별 테스트 결과

Godot 4.8에서 가져오기, 기존 검사 **422개**, M2 검사 **102개**, 위 3개 장면, 밸런스 시뮬레이션, 렌더 캡처가 모두 종료 코드 0이었다. 검사 실패 0개. `git diff --check`도 통과했다. 모든 Godot 실행에 Windows의 `Failed to read the root certificate store`가 기록됐다. 최종 실행에서 프로젝트 코드·렌더링 오류는 없었다.

| 무기 | 허수아비 DPS | 가론 평균 DPS | 평균 전투 시간 | 승리 |
|---|---:|---:|---:|---:|
| 카타나 | 30.960 | 33.286 | 79.66초 | 40/40 |
| 대형 망치 | 33.475 | 33.237 | 79.83초 | 40/40 |
| 쌍검 | 33.197 | 31.044 | 85.14초 | 40/40 |
| 장궁 | 32.308 | 31.559 | 83.91초 | 40/40 |

- 허수아비는 무기별 60초 1회, 가론은 무기별 동일한 패턴 난수 시드 8000~8039와 입력 시드 4000~4039를 사용했다. 가론은 기존 보통 수치와 기본 장비로 측정했다. 승패와 무관하게 각 전투의 실제 감소 체력을 경과 초로 나눈 뒤 산술평균한다. 시작 인사 시간은 제외하고 히트스톱·감속·그로기·회복·페이즈 전환 시간을 포함한다.
- 허수아비는 가능해지는 즉시 공격한다. 가론은 6~10틱 간격으로 공격을 결정하고, 경고를 읽어 패링·회피·점프에 ±2틱 오차를 둔다. 무기별로 반격·차지·열기·집중과 쿨타임을 사용한다. 표는 스크립트 시뮬레이션 결과다. 두 표본 모두 최고 DPS ÷ 최저 DPS − 1이 10%를 넘으면 스크립트가 실패한다.
- 망치의 완벽 패링 0.09초, 그로기 2배, 슈퍼아머 피해 30% 감소, 그로기 중 1.69배, 전후방·지상 판정과 차지 경계를 검사했다. 쌍검은 회피 후딜 6틱, 열기 증감과 50/100 보정, 연격·다단 횟수, 무적, 근거리 순간이동을 검사했다. 장궁은 초당 4발과 70% 이동, 차기·집중, 관통 중복 방지, 공중 정지, 후퇴 사격, 근거리 피해와 화살비 총 피해를 검사했다. 네 무기의 선택과 훈련 타격 누적도 확인했다.

## 애니메이션 확인 자료

480×270 프레임 113장을 PNG 34개에 저장했다. 세로로 위에서 아래 순서다. 준비·판정·마무리의 차이가 드러나도록 프레임 간격을 달리했고, 일부 동작은 표적과 거리를 벌려 궤적을 보여 준다. 재현용 스크립트는 거리·기본 자원·회피 성공 상황을 지정한다.

| 대상 | 프레임 시퀀스 |
|---|---|
| 선택·훈련 | [시작 화면](../../reports/media/M2/select.png) · [무기별 설명](../../reports/media/M2/choices.png) · [훈련 DPS](../../reports/media/M2/training.png) |
| 망치 연격·차지 | [J1·J2](../../reports/media/M2/hammer_j.png) · [짧은 K](../../reports/media/M2/hammer_k0.png) · [1단](../../reports/media/M2/hammer_k1.png) · [2단](../../reports/media/M2/hammer_k2.png) · [3단](../../reports/media/M2/hammer_k3.png) |
| 망치 연계·기술 | [회피 후 K](../../reports/media/M2/evade_k.png) · [낙하](../../reports/media/M2/drop.png) · [붕괴 일격](../../reports/media/M2/collapse.png) · [지진 강타](../../reports/media/M2/quake.png) |
| 쌍검 지상 | [찌르기](../../reports/media/M2/dual_j1.png) · [왼손](../../reports/media/M2/dual_j2.png) · [교차](../../reports/media/M2/dual_j3.png) · [회전 2타](../../reports/media/M2/dual_j4.png) · [도약 내려베기](../../reports/media/M2/dual_j5.png) |
| 쌍검 공중 | [J1](../../reports/media/M2/air_j1.png) · [J2](../../reports/media/M2/air_j2.png) · [J3](../../reports/media/M2/air_j3.png) · [J4](../../reports/media/M2/air_j4.png) |
| 쌍검 연계·기술 | [회전](../../reports/media/M2/spin.png) · [연장 회전](../../reports/media/M2/spin_chain.png) · [공중 회전](../../reports/media/M2/spin_air.png) · [잔상 반격](../../reports/media/M2/shadow.png) · [난무 6타](../../reports/media/M2/flurry6.png) · [난무 10타](../../reports/media/M2/flurry10.png) |
| 장궁 | [연사 두 자세](../../reports/media/M2/rapid.png) · [관통](../../reports/media/M2/pierce.png) · [공중 차지](../../reports/media/M2/sky.png) · [집중 즉발](../../reports/media/M2/focus.png) · [후퇴 사격](../../reports/media/M2/retreat.png) · [화살비](../../reports/media/M2/rain.png) · [근접 차기와 즉발](../../reports/media/M2/kick.png) |

원본 크기에서 망치 머리가 얼굴을 가리는 대기 자세, 타격 때 내려찍기가 공중에서 멈추던 문제, 중첩 피해 숫자와 기술명·쿨타임 겹침을 수정했다. 화살비에 낙하 궤적을 추가하고 연속 명중 숫자는 12틱 이내에 모아 표시했다.

## 미확인 항목과 결정이 필요한 사항

- GDD 6.5의 기준 피해를 유지하고 공격 후딜, 충격 증가량, 거리와 보정 시점을 조율했다. 망치 충격 최대치는 100, 짧은 K·1·2·3단 충전량은 12·20·22·25다. 붕괴 일격은 피해 60과 그로기 54다. 결투의 예의 50% 그로기에도 망치의 2배를 적용했다. 프레임 단위 공속은 60 Hz 정수로 반올림한다.
- V1의 1.5배 좌표 환산에 맞춰 장궁 근거리 40px는 60px로 적용했다. 일반 차기 성공 후 36틱 내 K는 무료 즉발이다. 완벽 차기도 같은 혜택을 받고 획득한 집중 화살은 다음 사격에 남는다. 화살비는 마우스의 가로 위치를 중심으로 위에서 지면까지 통과하며 12틱마다 1회, 총 15회 판정한다. 시각용 잔여 화살에는 별도 판정이 없다.
- 사용 중인 PC를 방해하지 않도록 배치 파일을 직접 실행해 전면 창을 띄우지 않았다. 배치 경로와 대상 실행 파일, 선택 장면 진입·무기 교체는 확인했다. 사람 플레이 체감, 초보·숙련자 간 실제 편차, 물리 키보드·마우스 및 실기 60 FPS 유지 여부는 미검증이다. 외부 설치·다운로드 없이 진행했다.
