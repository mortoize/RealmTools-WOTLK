# Mortoize's Realm Tools · koKR

## 시작하기

Mortoize's Realm Tools 0.3.0-alpha4: 원본 WotLK 3.3.5a/12340용 900 x 560 ElvUI 작업창입니다. /mrealm 또는 미니맵 아이콘 왼쪽 클릭은 요청 없이 마지막 페이지를 열고, 오른쪽 클릭은 ElvUI 설정을 엽니다. GM mode 체크박스는 .gm on/off를 보내고 서버가 성공을 확인한 뒤에만 표시를 바꿉니다. 계정 권한을 부여하지 않습니다. /mrealm gm은 도구를 별도로 엽니다. 연결 버튼으로 서버와 모듈을 확인한 뒤 차단된 작업을 다시 시작하세요. Result에서 응답과 오류를 확인합니다. 위에서 모듈, 왼쪽에서 작업을 선택합니다. 필요한 경우에만 대상 입력이 표시됩니다. 기존 이름은 입력하고 새 Class는 목록에서 선택합니다. More -> Modules에서 수동 검색합니다. /mrealm botbar는 명시적으로 체크한 그룹 봇만 제어합니다. /mrealm help: 설명서; history/stop도 사용할 수 있습니다. 실제 화면, 커서, 전투와 성능 검증은 별도입니다.

## GM 작업

카탈로그는 Core 665개와 모듈44개, 총709개 검토된 네이티브 경로를 제공합니다. 분류·검색·즐겨찾기·형식이 정해진 입력을 사용합니다. Item 검색은 수동이며 캐시가 없어도 ID/링크를 입력할 수 있습니다. 선택 대상은 전송 전에 확인합니다. 전문 기술은 검증된88개 Spell에서 등급을 선택해 배우고 current/max를 별도로 설정합니다. 조리법, all-crafts, unlearn은 별개이며 Riding은300까지입니다. 돈은 Gold/Silver/Copper 증감입니다. 서버의 한도 버그 때문에 다른 캐릭터 직접 지급과 위험한 자기 지급은 차단되며 우편을 대신 사용합니다. 서버가 권한을 결정합니다.

## Playerbots와 팀

Playerbots는 제어·목록·팀·고급·InspectData/GearLens·초대·세계 봇/account 보기로 나뉩니다. Party 5/Raid 10/Raid 25의 편집 가능한6개 역할 틀에 기존 인원이 포함됩니다. Class 수와 역할·예정 Spec을 확인합니다. addclass는 일치하는 GUID/Class와 새 네이티브 목록을 기다립니다. 계획은 실제 전투 준비 증명이 아닙니다. 선택적 FastForward는 새 봇만 준비하고 각각 완료를 기다립니다. Stop/timeout은 변경을 재전송하지 않으며 미확정 영입은 정상 reload 후 확인할 수 있습니다. InspectData가 inspect/캐시, GearLens가 별도 GS/GLS, 선택적 RaidCooldowns가 초대를 담당합니다. 누락 시 대신 처리하지 않습니다. 일부 결과는 서버 로그에만 표시됩니다.

## FastForward

FastForward 0.3.0-alpha4는 기존 캐릭터의 Preview와 Apply, 새 캐릭터 예약, Status 및 Cancel을 지원합니다. 먼저 Specs를 조회하고 서버의 역할/Spec 조합을 선택하세요. Apply에는 30초 이내의 일치하는 Preview가 필요합니다. 새 캐릭터는 계정 이름을 입력하고 목록에서 Class를 선택한 뒤 예약합니다(Administrator 권한). 캐릭터는 직접 생성하며 첫 로그인 때 준비가 시작됩니다. 그 전에는 전체 장비 Preview가 없습니다. 서버는 Apply 수락 시 계획을 다시 계산하며 해시 변경은 수락 후 표시됩니다. 요청 ID는 UI 재시작 후에도 유지됩니다. Status는 수동 조회이며 시간 초과 시 자동 재시도하지 않습니다. Cancel은 최근 확인된 queued/reserved 작업만 가능합니다. 로컬 기록 삭제는 서버 작업을 취소하지 않습니다. 계정 이름과 전체 응답은 저장하지 않습니다. 구조화된 미리보기는 장비·Talents·강화·서버 cap 목표를 표시합니다. 보이는 시계가30초 유효기간을 따르며 필드 변경 시 일치하는 새 미리보기가 필요합니다. Cap은 AI 준비 증명이 아닙니다.

## Dungeon Master와 모듈

Dungeon Master는 플레이어 이동/NPC 대화와 GM 관리를 구분합니다. In/Out은 원정을 보존하고 Leave는 서버 규칙에 따라 종료를 요청합니다. 새 원정·통계는 먼저 NPC와 대화합니다. 같은 NPC GUID와 바뀌지 않은 메뉴에 대해 검토한 선택을 한 번 보냅니다. 전체 Status는 개인 진행 상태가 아닙니다. Inspect에는 sessionID, Gear에는 접속한 캐릭터 이름이 필요합니다. 관측된 활성 원정은 잠시 나간 뒤에도 팀 구성을 막습니다. 종료 후 NPC와 다시 대화합니다. Instance Tools는 열린 Reset/VoA 대화의 실제 가격·제한을 따릅니다. Treasure는 실제5개 명령을 제공합니다.

## 데이터와 복구

제한된 네이티브 요청 하나만 활성화됩니다. 처리기 성공은 실제 효과 증명이 아니며 timeout은 자동 재시도하지 않습니다. Stop은 승인된 서버 작업을 취소하지 않습니다. 캐릭터 설정에는 즐겨찾기·창·최대32개 FF 기록·팀 복구 하나가 저장됩니다. 입력·응답·100개 기록은 RAM에만 있습니다. 비밀 입력은 가려지고 개인 응답은60초 또는 닫을 때 삭제되며 일반 내보내기에서 제외됩니다. WoW 저장 전 충돌하면 복구 정보가 사라질 수 있습니다. 오래된 inspect, 부분 응답, stat cap은 encounter 준비 증명이 아닙니다. 다른 SavedVariables와 네이티브 소유권을 보존합니다.
