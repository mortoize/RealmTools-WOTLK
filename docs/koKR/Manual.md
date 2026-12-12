# Mortoize's Realm Tools · koKR

## start

Interface/AddOns에서 ElvUI 옆에 Mortoizes_RealmTools를 설치하세요. WotLK 3.3.5a 빌드 12340이 필요합니다. /mrealm을 열고 서버 모듈을 직접 확인하세요. 창을 열기만 하면 요청을 보내지 않습니다. /mrealm stop은 아직 보내지 않은 요청만 취소합니다.

## gm

정확한 캐릭터 이름을 입력하세요. 선택 대상 작업은 게임에서도 같은 플레이어를 선택해야 합니다. Enter나 검색 버튼으로 Item을 검색하거나 ID/링크를 입력하세요. 지급과 제거는 별개입니다. Level 설정과 증감은 다릅니다. Talent points는 남은 점수를 설정합니다. 모든 등급과 조제법 학습은 Set Skill과 다릅니다. 변경 전에 내용을 검토하세요.

## bots

Playerbots는 목록, 이름/Class 추가, 제거와 수동 Follow/Stay/Attack을 제공합니다. 최근 확인된 현재 그룹 봇만 whisper 대상으로 사용할 수 있습니다. Party 5, Raid 10, Raid 25 미리보기는 자신의 역할을 포함합니다. alpha2은 그룹을 자동 구성하지 않습니다.

## ff

FastForward alpha2는 기존 캐릭터의 Preview와 Apply, 새 캐릭터 예약, Status 및 Cancel을 지원합니다. 먼저 Specs를 조회하고 서버의 역할/Spec 조합을 선택하세요. Apply에는 30초 이내의 일치하는 Preview가 필요합니다. 새 캐릭터는 계정 이름을 입력하고 목록에서 Class를 선택한 뒤 예약합니다(Administrator 권한). 캐릭터는 직접 생성하며 첫 로그인 때 준비가 시작됩니다. 그 전에는 전체 장비 Preview가 없습니다. 서버는 Apply 수락 시 계획을 다시 계산하며 해시 변경은 수락 후 표시됩니다. 요청 ID는 UI 재시작 후에도 유지됩니다. Status는 수동 조회이며 시간 초과 시 자동 재시도하지 않습니다. Cancel은 최근 확인된 queued/reserved 작업만 가능합니다. 로컬 기록 삭제는 서버 작업을 취소하지 않습니다. 계정 이름과 전체 응답은 저장하지 않습니다.

## dm

Dungeon Master in/out은 현재 원정에 적용됩니다. Out은 진행을 유지합니다. Leave는 전체 진행을 종료하며 loot을 기다릴 수 있습니다. GM travel에는 온라인 캐릭터 이름이 필요합니다. Inspect/end는 Session ID가 필요합니다. 권한은 서버가 판단합니다.

## limits

실제 게임, 전투, 글꼴 및 성능 검증 전인 로컬 alpha입니다. handler 완료는 게임 결과를 보증하지 않습니다. Timeout은 불확실한 상태이며 자동 재시도하지 않습니다. 돈 지급은 한도 미만의 선택된 자신의 캐릭터로 제한됩니다. 조작 UI는 HU/EN이며 다른 언어는 영어로 표시됩니다. 이 애드온의 캐릭터별 설정만 저장합니다.
