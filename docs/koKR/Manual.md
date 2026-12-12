# Mortoize's Realm Tools · koKR

## 시작하기

Realm Tools 0.4.0-alpha4은 WotLK3.3.5a/12340용 소형 ElvUI 작업창입니다. /mrealm 또는 파란색/금색 미니맵 아이콘으로 열고 우클릭으로 설정을 엽니다. 로그인 시 연결과 모듈을 한 번 자동 확인합니다. GM mode는 .gm on/off를 바로 보내며 서버 응답으로 체크를 확정합니다. Apply/OK는 추가 확인 없이 실행합니다.  기존 이름은 입력하고 신규 Class는 목록에서 선택합니다.

## GM 작업

카탈로그는 Core 665개와 모듈44개, 총714개 검토된 네이티브 경로를 제공합니다. 분류·검색·즐겨찾기·형식이 정해진 입력을 사용합니다. Item 검색은 수동이며 캐시가 없어도 ID/링크를 입력할 수 있습니다. 선택 대상은 전송 전에 확인합니다. 전문 기술은 검증된88개 Spell에서 등급을 선택해 배우고 current/max를 별도로 설정합니다. 조리법, all-crafts, unlearn은 별개이며 Riding은300까지입니다. 돈은 Gold/Silver/Copper 증감입니다. 서버의 한도 버그 때문에 다른 캐릭터 직접 지급과 위험한 자기 지급은 차단되며 우편을 대신 사용합니다. 서버가 권한을 결정합니다. SELF는 원본 클라이언트의 보안 버튼으로 자신을 선택하고 guid로 서버 대상을 확인한 뒤 기존 명령을 한 번 보냅니다. 처리 중 대상을 바꾸지 마세요. 이전 대상 복원은 별도 버튼입니다. 서버 수정 없이 전투 밖에서 사용합니다.

## Playerbots와 팀

Playerbots는 제어·목록·팀·고급·InspectData/GearLens·초대·세계 봇/account 보기로 나뉩니다. Party 5/Raid 10/Raid 25의 편집 가능한6개 역할 틀에 기존 인원이 포함됩니다. Class 수와 역할·예정 Spec을 확인합니다. addclass는 일치하는 GUID/Class와 새 네이티브 목록을 기다립니다. 계획은 실제 전투 준비 증명이 아닙니다. 선택적 FastForward는 새 봇만 준비하고 각각 완료를 기다립니다. Stop/timeout은 변경을 재전송하지 않으며 미확정 영입은 정상 reload 후 확인할 수 있습니다. InspectData가 inspect/캐시, GearLens가 별도 GS/GLS, 선택적 RaidCooldowns가 초대를 담당합니다. 누락 시 대신 처리하지 않습니다. 일부 결과는 서버 로그에만 표시됩니다.

## FastForward

FastForward 0.4.0-alpha4: FastForward: 기존 이름 또는 내 캐릭터를 선택하고 Level/장비/Spec을 지정한 뒤 Apply를 누릅니다. Class는 로컬 또는 자동 조회하며 Spec이 역할을 정합니다. Preview는 선택 사항입니다. 새 캐릭터는 계정, Class/Spec, Prepare를 지정한 후 직접 생성합니다. 첫 조건 일치 로그인에 준비가 시작되며 예약은 만료되지 않습니다. 서버 목록은 계정/캐릭터/Class/상태/출처 필터, 페이지당20건, 수동 새로 고침과 별도 상세 화면을 제공합니다. Status는 리비전, 시도 횟수, 사용 여부, 사라진 대상과 UTC 시간을 표시합니다. 이력도 페이지로 조회하며 불완전한 과거 기록을 표시합니다. 최신 서버 플래그가 허용한 Cancel/Retry/Restore만 가능하고 권한은 서버가 확인합니다. 작업마다 고유 operationID를 사용하며 timeout 후에는 Status만 조회하고 변경을 재전송하지 않습니다. 오래된 만료 예약은 명시적 Restore가 필요합니다. 로컬 추적은 별도이며 최대32건, Forget은 로컬 기록만 삭제합니다. 신규 봇의 내부 Preview/GUID 검사는 유지됩니다.

## Dungeon Master와 모듈

Dungeon Master는 플레이어 이동/NPC 대화와 GM 관리를 구분합니다. In/Out은 원정을 보존하고 Leave는 서버 규칙에 따라 종료를 요청합니다. 새 원정·통계는 먼저 NPC와 대화합니다. 같은 NPC GUID와 바뀌지 않은 메뉴에 대해 검토한 선택을 한 번 보냅니다. 전체 Status는 개인 진행 상태가 아닙니다. Inspect에는 sessionID, Gear에는 접속한 캐릭터 이름이 필요합니다. 관측된 활성 원정은 잠시 나간 뒤에도 팀 구성을 막습니다. 종료 후 NPC와 다시 대화합니다. Instance Tools는 열린 Reset/VoA 대화의 실제 가격·제한을 따릅니다. Treasure는 실제5개 명령을 제공합니다.

## 데이터와 복구

캐릭터 설정과 자체 account FF 기록(최대32개)은 분리됩니다. account 이름, 원시 명령/응답, 이력100개는 RAM에만 있습니다. 새 스키마와 충돌 자료는 보존합니다. Reload/logout이 저장하며 비정상 종료 시 미저장 자료를 잃을 수 있습니다. Stop은 이미 보낸 작업을 되돌리지 않습니다. 비공개 결과는60초 또는 닫을 때 지웁니다. 다른 SavedVariables는 수정하지 않습니다. 실제 클라이언트 표시, combat, 캐릭터 결과는 별도 검증이 필요합니다.
