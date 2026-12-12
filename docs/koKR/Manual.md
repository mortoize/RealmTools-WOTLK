# Mortoize's Realm Tools · koKR

## 시작하기

Realm Tools 0.4.0-alpha2은 WotLK3.3.5a/12340용 소형 ElvUI 작업창입니다. /mrealm 또는 파란색/금색 미니맵 아이콘으로 열고 우클릭으로 설정을 엽니다. 로그인 시 연결과 모듈을 한 번 자동 확인합니다. GM mode는 .gm on/off를 바로 보내며 서버 응답으로 체크를 확정합니다. Apply/OK는 추가 확인 없이 실행합니다.  기존 이름은 입력하고 신규 Class는 목록에서 선택합니다.

## GM 작업

카탈로그는 Core 665개와 모듈44개, 총709개 검토된 네이티브 경로를 제공합니다. 분류·검색·즐겨찾기·형식이 정해진 입력을 사용합니다. Item 검색은 수동이며 캐시가 없어도 ID/링크를 입력할 수 있습니다. 선택 대상은 전송 전에 확인합니다. 전문 기술은 검증된88개 Spell에서 등급을 선택해 배우고 current/max를 별도로 설정합니다. 조리법, all-crafts, unlearn은 별개이며 Riding은300까지입니다. 돈은 Gold/Silver/Copper 증감입니다. 서버의 한도 버그 때문에 다른 캐릭터 직접 지급과 위험한 자기 지급은 차단되며 우편을 대신 사용합니다. 서버가 권한을 결정합니다.

## Playerbots와 팀

Playerbots는 제어·목록·팀·고급·InspectData/GearLens·초대·세계 봇/account 보기로 나뉩니다. Party 5/Raid 10/Raid 25의 편집 가능한6개 역할 틀에 기존 인원이 포함됩니다. Class 수와 역할·예정 Spec을 확인합니다. addclass는 일치하는 GUID/Class와 새 네이티브 목록을 기다립니다. 계획은 실제 전투 준비 증명이 아닙니다. 선택적 FastForward는 새 봇만 준비하고 각각 완료를 기다립니다. Stop/timeout은 변경을 재전송하지 않으며 미확정 영입은 정상 reload 후 확인할 수 있습니다. InspectData가 inspect/캐시, GearLens가 별도 GS/GLS, 선택적 RaidCooldowns가 초대를 담당합니다. 누락 시 대신 처리하지 않습니다. 일부 결과는 서버 로그에만 표시됩니다.

## FastForward

FastForward 0.4.0-alpha2: FastForward: 이름, Level, 장비, Spec을 정하고 Apply를 한 번 누릅니다. 자신의 Class는 로컬에서 알고 다른 이름은 입력을 잠시 멈추면 자동 조회합니다. Spec이 역할을 정합니다. Read Specs와 Preview는 필수가 아니며 View plan은 선택입니다. 신규 캐릭터는 account, Class/Spec, Prepare를 사용합니다. 캐릭터는 직접 만들며 첫 일치 로그인에서 준비가 시작됩니다. 예약, 대기, 이동, 완료, 실패는 구분됩니다. 기한은 서버가 제공하며 로컬 0은 만료 증명이 아닙니다. account 기록은 캐릭터 변경 후에도 유지됩니다. 상태 조회는 제한되며 Apply를 재전송하지 않습니다. Cancel은 최신 queued/reserved가 필요하고 Forget은 로컬 기록만 지웁니다. 봇 준비의 내부 GUID/Preview 검사는 유지됩니다.

## Dungeon Master와 모듈

Dungeon Master는 플레이어 이동/NPC 대화와 GM 관리를 구분합니다. In/Out은 원정을 보존하고 Leave는 서버 규칙에 따라 종료를 요청합니다. 새 원정·통계는 먼저 NPC와 대화합니다. 같은 NPC GUID와 바뀌지 않은 메뉴에 대해 검토한 선택을 한 번 보냅니다. 전체 Status는 개인 진행 상태가 아닙니다. Inspect에는 sessionID, Gear에는 접속한 캐릭터 이름이 필요합니다. 관측된 활성 원정은 잠시 나간 뒤에도 팀 구성을 막습니다. 종료 후 NPC와 다시 대화합니다. Instance Tools는 열린 Reset/VoA 대화의 실제 가격·제한을 따릅니다. Treasure는 실제5개 명령을 제공합니다.

## 데이터와 복구

캐릭터 설정과 자체 account FF 기록(최대32개)은 분리됩니다. account 이름, 원시 명령/응답, 이력100개는 RAM에만 있습니다. 새 스키마와 충돌 자료는 보존합니다. Reload/logout이 저장하며 비정상 종료 시 미저장 자료를 잃을 수 있습니다. Stop은 이미 보낸 작업을 되돌리지 않습니다. 비공개 결과는60초 또는 닫을 때 지웁니다. 다른 SavedVariables는 수정하지 않습니다. 실제 클라이언트 표시, combat, 캐릭터 결과는 별도 검증이 필요합니다.
