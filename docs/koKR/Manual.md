# Mortoize's Realm Tools · koKR

## 시작하기

Realm Tools 0.5.0-alpha1은 WotLK3.3.5a/12340용 소형 ElvUI 작업창입니다. /mrealm 또는 파란색/금색 미니맵 아이콘으로 열고 우클릭으로 설정을 엽니다. 로그인 시 연결과 모듈을 한 번 자동 확인합니다. GM mode는 .gm on/off를 바로 보내며 서버 응답으로 체크를 확정합니다. Apply/OK는 추가 확인 없이 실행합니다.  기존 이름은 입력하고 신규 Class는 목록에서 선택합니다.

## GM 작업

714개 검토된 네이티브 명령은 로컬 검색, 입력 양식, 즐겨찾기 및 도움말을 제공합니다. Item, Level/Talent, 보호된 금전 기능이 있습니다. 전문기술 설정은 등급, 현재/최대 Skill, 기본 활성화된 trainer 조합법을 함께 처리합니다. 검증된 서버 카탈로그를 선택하세요.1477개 Spell은 전문기술별로 필요할 때 로드됩니다. 알 수 없는 선행 조건은 건너뛰며 다른 플레이어의 Spellbook은 읽을 수 없습니다. 이는 GM 학습입니다. 모든 조합법 + 최대 Skill은 유효한 Quest/drop/vendor 조합법도 포함하는 별도 네이티브 작업입니다. Riding 최대300. SELF는 원래 보안 하드웨어 클릭과 guid 검증을 사용합니다. Stop, 대상/양식/페이지 변경, 전투, 오류 또는 timeout이면 남은 단계를 재전송 없이 중지하고 부분 결과를 보존합니다. 이전 대상은 별도 클릭으로 복원합니다. 자신에게 Summon/Appear는 차단됩니다. 결과 창은 내용에 맞춰 크기가 바뀌고 실제 서버 오류를 표시하며 작업 공간별로 분리됩니다. 권한은 서버가 판단합니다.

## Playerbots와 팀

Playerbots는 제어·목록·팀·고급·InspectData/GearLens·초대·세계 봇/account 보기로 나뉩니다. Party 5/Raid 10/Raid 25의 편집 가능한6개 역할 틀에 기존 인원이 포함됩니다. Class 수와 역할·예정 Spec을 확인합니다. addclass는 일치하는 GUID/Class와 새 네이티브 목록을 기다립니다. 계획은 실제 전투 준비 증명이 아닙니다. 선택적 FastForward는 새 봇만 준비하고 각각 완료를 기다립니다. Stop/timeout은 변경을 재전송하지 않으며 미확정 영입은 정상 reload 후 확인할 수 있습니다. InspectData가 inspect/캐시, GearLens가 별도 GS/GLS, 선택적 RaidCooldowns가 초대를 담당합니다. 누락 시 대신 처리하지 않습니다. 일부 결과는 서버 로그에만 표시됩니다.

## FastForward

FastForward 0.5.0-alpha1: 기존 이름 또는 내 캐릭터를 선택하고 Level/장비/Spec 후 Apply. 신규 캐릭터는 계정/Class/Spec과 Prepare를 사용하고 직접 생성합니다. 첫 조건 일치 로그인이 준비를 시작하며 예약은 만료되지 않습니다. 통합 목록은 열 때 모든 상태를 자동 조회합니다(신선도30초). 서버 전체에 캐릭터/상태/Class/계정/출처 필터를 적용하며 페이지당20행입니다. Cancel/Retry/Restore는 필요할 때 Status를 자동 갱신하고 고유 ID로 한 번 실행합니다. Timeout은 변경을 재전송하지 않습니다. 오래된 만료 기록은 명시적 Restore가 필요합니다. UTC, 리비전, 시도 및 이력을 보존합니다. 로컬 추적은 최대32개이며 미확인 요청은 정확한 ID로 대조합니다. Forget은 로컬 추적만 삭제합니다. 신규 봇의 Preview/GUID는 유지됩니다.

## Dungeon Master와 모듈

Dungeon Master는 원정, Roguelike, 현재 진행, NPC/기록, 관리 작업 공간으로 나뉩니다. 리더, Party5/Raid10/Raid25, Normal/Heroic/Mythic를 선택합니다. 검증된 정적 프로필에 이름 있는 난이도6개, 테마9개와 무작위0이 있으며 다른 서버는 별도 ID를 사용합니다. 진행 tier는 별도로 증가하며 Affix 기준은3/7/10입니다. Status는 전체 개수만 제공하며 세션 목록이나 설정 검증이 아닙니다. In/Out은 진행을 보존하고 Leave는 자신의 원정을 종료합니다. 다른 세션 Inspect/End에는 정확한 ID가 필요합니다. 마지막 관측은 실시간 상태가 아닙니다. NPC/기록은 열린 대화와 같은 GUID/메뉴가 필요합니다. Cooldown 초기화는 온라인 그룹원 전체, 솔로면 자신에게 적용됩니다. GM 자동 전환은 없습니다. Instance Tools는 NPC 가격을 따르며 Treasure는5개 명령입니다.

## 데이터와 복구

캐릭터 설정과 자체 account FF 기록(최대32개)은 분리됩니다. account 이름, 원시 명령/응답, 이력100개는 RAM에만 있습니다. 새 스키마와 충돌 자료는 보존합니다. Reload/logout이 저장하며 비정상 종료 시 미저장 자료를 잃을 수 있습니다. Stop은 이미 보낸 작업을 되돌리지 않습니다. 비공개 결과는60초 또는 닫을 때 지웁니다. 다른 SavedVariables는 수정하지 않습니다. 실제 클라이언트 표시, combat, 캐릭터 결과는 별도 검증이 필요합니다.
