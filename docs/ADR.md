# Architecture Decision Records: PromptTrace

## Philosophy

PromptTrace는 LLM 기반 개발에서 "생성"보다 "추적과 검증"이 더 중요해지고 있다는 문제의식에서 출발한다.

MVP의 판단 기준은 다음과 같다.

1. 넓은 provider 지원보다 Claude Code 한 경로를 안정적으로 만든다.
2. 웹 대시보드보다 Flutter 데스크탑 앱 경험을 먼저 완성한다.
3. 완벽한 자동 분석보다 신뢰도와 한계를 명확히 보여준다.
4. 팀 협업보다 개인 로컬 워크플로를 먼저 완성한다.
5. 세션 기록은 리뷰보다 중요하다. 리뷰가 실패해도 기록은 남아야 한다.
6. 확장은 adapter 경계로 준비하되, v1 구현을 복잡하게 만들지 않는다.

---

## ADR-001: v1은 Claude Code만 공식 지원한다

**Status**: Accepted

**Decision**:
MVP provider는 Claude Code로 제한한다. Codex와 Gemini는 v2에서 provider adapter를 추가하는 방식으로 지원한다.

**Context**:
PRD의 target user는 여러 LLM CLI 사용자를 포함하지만, hook 안정성과 이벤트 포맷 차이를 고려하면 v1에서 모든 provider를 동시에 지원하는 것은 범위가 크다.

**Reasoning**:

1. 한 provider의 세션 시작/종료 흐름을 정확히 잡는 것이 MVP의 핵심이다.
2. provider별 hook과 metadata 차이는 구현 리스크가 크다.
3. Claude Code 흐름을 먼저 검증하면 adapter 인터페이스를 현실적으로 설계할 수 있다.

**Trade-offs**:

1. v1 사용자는 Claude Code 사용자로 제한된다.
2. Codex/Gemini 사용 사례 검증은 v2로 밀린다.
3. adapter 추상화는 필요하지만, 과도한 일반화는 피해야 한다.

---

## ADR-002: Flutter 데스크탑 앱을 primary client로 선택한다

**Status**: Accepted

**Decision**:
PromptTrace의 primary UI는 Flutter 기반 데스크탑 앱으로 구현한다. MVP에서는 웹 앱, 로컬 웹 서버, SaaS 대시보드를 만들지 않는다.

**Context**:
PromptTrace는 개발자의 로컬 Git repository, Claude Code hook, SQLite DB와 밀접하게 동작한다. 사용자는 세션과 diff를 매번 브라우저에서 여는 것보다 로컬 데스크탑 앱에서 확인하는 경험을 기대한다.

**Reasoning**:

1. Flutter는 macOS, Windows, Linux 데스크탑 앱을 하나의 코드베이스로 제공할 수 있다.
2. 로컬 파일, SQLite, settings, installer UX를 데스크탑 앱 모델로 다루기 쉽다.
3. PromptTrace의 정보 밀도 높은 split view는 데스크탑 화면에 잘 맞는다.
4. 포트폴리오 관점에서도 웹 템플릿보다 제품성이 뚜렷하다.

**Trade-offs**:

1. 웹 배포의 접근성은 포기한다.
2. platform별 packaging, code signing, 업데이트 정책은 별도 과제가 된다.
3. Flutter desktop 특유의 table, diff viewer, window resize 품질을 직접 다듬어야 한다.

---

## ADR-003: Hook 수집은 Flutter UI 프로세스와 분리한다

**Status**: Accepted

**Decision**:
Claude Code hook은 Flutter 앱을 직접 호출하지 않는다. 대신 Dart 기반 `PromptTrace Hook CLI`를 호출하고, CLI가 SQLite에 세션을 기록한다.

**Context**:
LLM CLI 작업은 데스크탑 앱이 실행 중이지 않은 상태에서도 발생할 수 있다. hook이 UI 프로세스에 의존하면 세션 누락이 생긴다.

**Reasoning**:

1. 수집 안정성은 UI 실행 여부보다 중요하다.
2. CLI는 hook 환경에서 실행하기 쉽고, exit code와 로그를 명확히 남길 수 있다.
3. Flutter 앱은 SQLite를 source of truth로 읽으면 된다.
4. 로컬 HTTP 서버 없이도 앱과 hook이 데이터를 공유할 수 있다.

**Trade-offs**:

1. 앱과 CLI가 같은 schema와 core logic을 공유해야 한다.
2. DB migration과 locking 정책을 신경 써야 한다.
3. Hook CLI 배포 경로와 앱 settings UX가 필요하다.

---

## ADR-004: Local-first 저장소로 SQLite를 사용한다

**Status**: Accepted

**Decision**:
세션, 결과, 리뷰 데이터는 기본적으로 로컬 SQLite DB에 저장한다.

**Context**:
PromptTrace는 프롬프트와 git diff를 저장한다. 이 데이터에는 민감한 코드, 비밀 정보, 아직 공개되지 않은 제품 요구사항이 포함될 수 있다.

**Reasoning**:

1. 로컬 저장은 개인 개발 도구의 privacy 기대치에 맞다.
2. SQLite는 설치와 운영 부담이 작다.
3. Flutter 앱과 Dart Hook CLI가 같은 저장소를 사용할 수 있다.
4. 세션 조회, 필터링, 상세 보기에는 관계형 모델이 충분하다.
5. 원격 동기화 없이도 MVP의 핵심 가치인 prompt-result-review 연결을 제공할 수 있다.

**Trade-offs**:

1. 여러 기기 동기화와 팀 공유는 제공하지 않는다.
2. DB 백업과 마이그레이션 정책은 별도로 설계해야 한다.
3. 대형 diff가 많아지면 DB 파일 크기 관리가 필요하다.

---

## ADR-005: 리뷰는 diff 기반으로 제한한다

**Status**: Accepted

**Decision**:
MVP AI 리뷰는 전체 코드베이스 분석이 아니라 세션의 prompt, changed files, git diff, baseline dirty 여부를 입력으로 사용한다.

**Context**:
PRD의 non-goals에는 전체 코드베이스 분석 제외가 포함되어 있다. 동시에 AI 리뷰 기능은 요구사항 충족, 위험도, 테스트 부족, 코드 품질을 다뤄야 한다.

**Reasoning**:

1. diff 기반 리뷰는 수집 가능한 데이터와 MVP 범위에 맞다.
2. 전체 코드베이스 분석은 성능, 비용, privacy 리스크가 크다.
3. 리뷰 한계를 명확히 표시하면 사용자가 결과를 과신하지 않는다.
4. 세션 단위 추적이라는 제품 콘셉트와 잘 맞는다.

**Trade-offs**:

1. diff 밖의 문맥을 놓칠 수 있다.
2. architecture-level regression은 탐지하기 어렵다.
3. 일부 finding은 "검토 필요" 수준으로 표현해야 한다.

---

## ADR-006: dirty worktree 변경분은 완벽히 분리하지 않는다

**Status**: Accepted

**Decision**:
세션 시작 시 worktree가 dirty이면 baseline 상태를 저장하고, 결과의 `reliability`를 `low`로 표시한다. MVP에서는 기존 변경분과 LLM 변경분을 자동으로 완벽히 분리하지 않는다.

**Context**:
개발자는 이미 수정 중인 상태에서 LLM CLI를 사용할 수 있다. 이 경우 세션 종료 시점의 diff에는 세션 이전 변경사항과 세션 중 변경사항이 섞일 수 있다.

**Reasoning**:

1. 변경분 자동 분리는 Git 상태, untracked file, partial edit 등에서 복잡도가 높다.
2. 잘못 분리한 결과를 신뢰도 높게 보여주는 것이 더 위험하다.
3. baseline status를 저장하면 사용자가 왜 신뢰도가 낮은지 판단할 수 있다.

**Trade-offs**:

1. dirty worktree 세션의 분석 정확도는 낮아진다.
2. 사용자가 세션 시작 전에 worktree를 정리하는 습관을 가져야 한다.
3. v1.1에서 표시 개선은 가능하지만, 완전 자동 분리는 계속 non-goal로 둔다.

---

## ADR-007: provider adapter 경계를 둔다

**Status**: Accepted

**Decision**:
Claude Code hook 이벤트를 직접 collector에 결합하지 않고, provider adapter를 통해 표준 `SessionStarted`, `SessionEnded` 이벤트로 변환한다.

**Context**:
v1은 Claude Code만 지원하지만, PRD의 v2 로드맵에는 Codex와 Gemini 지원이 포함되어 있다.

**Reasoning**:

1. provider마다 prompt, model, timing, tool metadata 형식이 다를 수 있다.
2. collector는 provider 차이가 아니라 표준 세션 이벤트만 다뤄야 한다.
3. raw metadata를 함께 저장하면 provider 포맷 변경에 대응하기 쉽다.

**Trade-offs**:

1. v1만 보면 adapter 계층이 약간의 추가 복잡도를 만든다.
2. 너무 넓은 공통 인터페이스를 만들면 실제 provider 추가 시 맞지 않을 수 있다.
3. 따라서 v1에서는 `ClaudeCodeAdapter`에 필요한 최소 표준 이벤트만 정의한다.

---

## ADR-008: 리뷰 실패는 세션 실패로 처리하지 않는다

**Status**: Accepted

**Decision**:
Review Engine이 실패해도 Session과 Result는 유지한다. Review row는 `reviewStatus = failed`와 `errorMessage`를 저장한다.

**Context**:
PromptTrace의 핵심 가치는 prompt와 result의 연결이다. AI 리뷰는 중요한 보조 기능이지만, 외부 API 실패, rate limit, parsing 오류 등으로 실패할 수 있다.

**Reasoning**:

1. 세션 기록 손실이 리뷰 실패보다 더 큰 문제다.
2. 사용자는 리뷰 없이도 prompt와 diff를 확인할 수 있어야 한다.
3. review retry 기능을 나중에 추가하기 쉽다.

**Trade-offs**:

1. UI는 partial state를 명확히 처리해야 한다.
2. 리뷰 없는 세션이 목록에 나타날 수 있다.
3. success metric에서 리뷰 생성 성공률을 별도로 추적해야 한다.

---

## ADR-009: 첫 화면은 세션 목록이다

**Status**: Accepted

**Decision**:
PromptTrace의 기본 진입 화면은 랜딩 페이지가 아니라 세션 목록이다.

**Context**:
PromptTrace는 포트폴리오 성격을 가질 수 있지만, 제품 자체는 개발자가 반복적으로 사용하는 로컬 데스크탑 도구다.

**Reasoning**:

1. 사용자의 핵심 작업은 최근 LLM 세션을 확인하는 것이다.
2. 세션 목록은 prompt-result-review 연결이라는 제품 가치를 즉시 보여준다.
3. 마케팅형 hero section은 도구 사용 흐름을 늦춘다.

**Trade-offs**:

1. 제품 설명은 onboarding 또는 empty state로 제한된다.
2. 첫인상은 화려함보다 실용성에 가깝다.
3. 포트폴리오 설명은 별도 문서나 프로젝트 README에서 보완한다.
