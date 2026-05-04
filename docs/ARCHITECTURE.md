# Architecture: PromptTrace

## 1. Overview

PromptTrace는 LLM 기반 개발 작업을 프롬프트 기반 세션으로 기록하는 Flutter 기반 데스크탑 앱이다.

v1은 Claude Code hook에서 호출되는 Dart companion CLI가 세션 시작/종료 이벤트를 수집하고, Git 상태와 diff를 SQLite에 저장한 뒤, Flutter 데스크탑 앱이 그 데이터를 읽어 diff 기반 AI 리뷰와 프롬프트 개선 제안을 보여준다.

```text
Claude Code
  -> Provider Hook
  -> PromptTrace Hook CLI
  -> Provider Adapter
  -> Local Collector
  -> SQLite DB
  -> Review Engine

Flutter Desktop App
  -> SQLite DB
  -> Session / Result / Review UI
```

핵심 결정은 UI 프로세스와 hook 수집 프로세스를 분리하는 것이다. 데스크탑 앱이 실행 중이지 않아도 hook은 CLI를 통해 세션을 기록할 수 있어야 한다.

## 2. Architecture Goals

1. v1은 Claude Code만 안정적으로 지원한다.
2. 제품 UI는 Flutter 데스크탑 앱으로 구현한다.
3. hook 수집은 Flutter UI 프로세스에 의존하지 않는다.
4. 세션 기록은 리뷰 실패 여부와 무관하게 반드시 남긴다.
5. 사용자의 프롬프트와 diff는 기본적으로 로컬 SQLite에 저장한다.
6. 리뷰는 전체 코드베이스 분석이 아니라 세션 diff 기반으로 제한한다.
7. Codex, Gemini 등 후속 provider 확장을 위해 adapter 경계를 둔다.
8. dirty worktree에서는 diff 신뢰도를 낮게 표시하고, 변경분을 완벽히 분리하려고 하지 않는다.

## 3. Repository Structure

구현 시 기본 구조는 Flutter app과 Dart packages를 분리한다.

```text
apps/
└── desktop/
    ├── lib/
    │   ├── main.dart
    │   ├── app.dart
    │   ├── theme/
    │   ├── shell/
    │   └── features/
    │       ├── sessions/
    │       ├── review/
    │       └── settings/
    ├── macos/
    ├── windows/
    ├── linux/
    └── test/

packages/
├── core/
│   └── lib/
│       ├── domain/
│       ├── use_cases/
│       └── repositories/
├── storage/
│   └── lib/
│       ├── database/
│       ├── dao/
│       └── migrations/
├── git/
│   └── lib/
│       ├── git_client.dart
│       └── diff_parser.dart
├── providers/
│   └── lib/
│       ├── provider_adapter.dart
│       └── claude_code_adapter.dart
├── review/
│   └── lib/
│       ├── review_engine.dart
│       ├── rule_checks.dart
│       └── prompt_suggestions.dart
└── hook_cli/
    ├── bin/
    │   └── prompttrace.dart
    └── lib/
        ├── commands/
        └── hook_event_reader.dart

docs/
├── prd.md
├── ARCHITECTURE.md
├── UI_GUIDE.md
└── ADR.md
```

## 4. Core Components

### 4.1 Flutter Desktop App

Flutter Desktop App은 사용자가 직접 보는 제품이다.

책임:

1. 세션 목록 표시
2. 세션 상세 표시
3. diff viewer 제공
4. AI review panel 제공
5. prompt suggestions panel 제공
6. hook 설치 상태와 review 설정 관리
7. review 실패 시 재시도 액션 제공

앱은 SQLite를 직접 읽는다. MVP에서는 별도 로컬 HTTP 서버를 두지 않는다.

### 4.2 PromptTrace Hook CLI

Hook CLI는 Claude Code hook에서 호출되는 Dart executable이다.

책임:

1. hook payload 읽기
2. provider raw metadata 보존
3. provider adapter 호출
4. 세션 시작/종료 이벤트를 collector에 전달
5. Git baseline과 final diff 수집 트리거
6. SQLite 저장
7. review job 실행 또는 enqueue

Hook CLI는 Flutter 앱이 실행 중이지 않아도 동작해야 한다.

### 4.3 Provider Hook

Provider Hook은 Claude Code와 PromptTrace Hook CLI 사이의 연결점이다.

책임:

1. 사용자 프롬프트 수신
2. 세션 시작 이벤트 생성
3. 작업 종료 이벤트 생성
4. repo path와 provider metadata 전달

Hook script 자체는 가능한 한 얇게 유지한다. provider별 차이는 adapter에서 처리한다.

### 4.4 Provider Adapter

provider별 이벤트 포맷을 PromptTrace의 표준 세션 이벤트로 변환한다.

표준 이벤트는 다음 두 종류다.

```text
SessionStarted
SessionEnded
```

`SessionStarted`는 prompt, model, repoPath, branch, baseline 정보를 포함한다.
`SessionEnded`는 status, endedAt, errorMessage를 포함한다.

v1에서는 `ClaudeCodeAdapter`만 구현한다. Codex/Gemini는 같은 인터페이스를 따르는 adapter로 v2에서 추가한다.

### 4.5 Local Collector

Local Collector는 세션의 수집과 저장을 담당하는 use case 계층이다.

세션 시작 시:

1. `git rev-parse HEAD`로 baseline commit을 확인한다.
2. `git status --short`로 baseline status를 저장한다.
3. baseline이 비어 있지 않으면 `baselineDirty = true`로 표시한다.
4. `Session` row를 생성한다.

세션 종료 시:

1. 종료 시각과 status를 갱신한다.
2. `git status --short`와 tracked diff를 수집한다.
3. changed files, untracked files, file stats를 계산한다.
4. `Result` row를 생성한다.
5. review job을 생성하거나 즉시 실행한다.

Collector는 Git 수집이나 리뷰 생성이 실패해도 이미 생성된 세션을 삭제하지 않는다.

### 4.6 Git Collector

Git Collector는 세션 결과의 핵심 입력을 만든다.

수집 항목:

1. `baselineCommit`
2. `baselineStatus`
3. `finalStatus`
4. `gitDiff`
5. `changedFiles`
6. `untrackedFiles`
7. `fileStats`

Diff 신뢰도:

```text
baselineDirty = false -> reliability = high
baselineDirty = true  -> reliability = low
```

MVP에서는 dirty worktree에서 LLM 변경분만 완벽히 분리하지 않는다. 대신 baseline 상태와 경고를 앱에 노출한다.

### 4.7 SQLite Storage

SQLite는 PromptTrace의 기본 저장소다.

저장 대상:

1. Session
2. Result
3. Review
4. provider raw metadata

구현은 Dart/Flutter에서 접근 가능한 SQLite wrapper를 사용한다. schema와 migration은 `packages/storage`에서 관리한다.

로컬 파일 기반 DB를 사용해 설치와 개발을 단순하게 유지한다. 원격 동기화, 팀 공유, SaaS 대시보드는 MVP 범위에서 제외한다.

### 4.8 Review Engine

Review Engine은 rule 기반 체크와 LLM 리뷰를 조합한다.

입력:

1. prompt
2. changed files
3. git diff
4. baseline dirty 여부
5. captured commands, 있는 경우만

출력:

```text
requirementScore
riskLevel
summary
findings
missingTests
promptSuggestions
```

실패 정책:

1. 리뷰 실패는 세션 실패가 아니다.
2. 리뷰 실패 시 `reviewStatus = failed`와 `errorMessage`를 저장한다.
3. 사용자는 prompt와 diff를 계속 볼 수 있어야 한다.

## 5. Runtime Flow

### 5.1 Session Start

```text
사용자 프롬프트 입력
-> Claude Code Hook
-> PromptTrace Hook CLI
-> ClaudeCodeAdapter
-> Local Collector
-> Git baseline 수집
-> SQLite Session 저장
```

### 5.2 Session End

```text
LLM 작업 종료
-> Claude Code Hook
-> PromptTrace Hook CLI
-> ClaudeCodeAdapter
-> Local Collector
-> final Git 상태와 diff 수집
-> SQLite Result 저장
-> Review Engine 실행
-> SQLite Review 저장
```

### 5.3 App Read Flow

```text
사용자 앱 실행
-> SQLite에서 Session + Result + Review 조회
-> 세션 목록 렌더링
-> 세션 선택
-> prompt, metadata, diff, review 상세 렌더링
```

### 5.4 Review Retry Flow

```text
사용자 review retry 클릭
-> Flutter App이 Review use case 호출
-> Review Engine 실행
-> SQLite Review 갱신
-> App 상태 갱신
```

## 6. Data Model

### 6.1 Session

```text
id
provider
model
prompt
repoPath
branch
startedAt
endedAt
latencyMs
status
errorMessage
baselineCommit
baselineStatus
baselineDirty
metadataJson
createdAt
updatedAt
```

### 6.2 Result

```text
id
sessionId
finalStatus
gitDiff
changedFilesJson
untrackedFilesJson
fileStatsJson
capturedCommandsJson
reliability
createdAt
```

### 6.3 Review

```text
id
sessionId
requirementScore
riskLevel
summary
findingsJson
missingTestsJson
promptSuggestionsJson
reviewer
reviewStatus
errorMessage
createdAt
```

## 7. State Management

Flutter 앱의 상태는 다음 기준을 따른다.

1. 영속 상태는 SQLite를 source of truth로 둔다.
2. 세션 목록과 상세 데이터는 repository를 통해 조회한다.
3. 필터, 정렬, 선택된 세션, 선택된 탭 같은 일시적 UI 상태만 앱 상태로 둔다.
4. 리뷰 생성 상태는 `reviewStatus`를 기준으로 표시한다.
5. optimistic update는 MVP에서 사용하지 않는다.
6. DB 변경 감지는 polling 또는 watch query 중 구현이 단순한 쪽을 선택한다.

권장 계층:

```text
Widget
-> Controller / Notifier
-> UseCase
-> Repository
-> SQLite DAO
```

## 8. Error Handling

### Git 수집 실패

1. 세션은 `completed` 또는 원래 종료 상태로 남긴다.
2. Result는 생성하지 않거나 `reliability = low`로 저장한다.
3. 앱에 Git 수집 실패 메시지를 표시한다.

### Review 실패

1. Review row를 `failed` 상태로 저장한다.
2. 세션 상세에서 prompt와 diff는 정상 표시한다.
3. review panel에 실패 사유와 재시도 액션을 표시한다.

### Provider metadata 누락

1. model은 `unknown`으로 저장한다.
2. raw metadata는 가능한 만큼 저장한다.
3. 필수 필드가 아니면 세션 생성을 막지 않는다.

### App이 종료된 상태

1. Hook CLI는 직접 SQLite에 기록한다.
2. 다음 앱 실행 시 저장된 세션이 목록에 나타난다.
3. 리뷰가 pending이면 앱에서 재시도하거나 Hook CLI가 후속 실행에서 처리한다.

## 9. Testing Strategy

### Unit Tests

1. provider adapter가 raw event를 표준 event로 변환하는지 검증
2. dirty baseline에서 `reliability = low`가 되는지 검증
3. Review Engine rule check가 위험 파일과 테스트 누락을 감지하는지 검증
4. file stats 계산이 추가/수정/삭제를 올바르게 구분하는지 검증
5. repository가 SQLite row를 domain model로 매핑하는지 검증

### CLI Tests

1. hook payload를 읽어 `SessionStarted`를 생성하는지 검증
2. hook payload를 읽어 `SessionEnded`를 생성하는지 검증
3. 앱이 실행 중이지 않아도 SQLite에 세션을 저장하는지 검증
4. 잘못된 payload에서 명확한 error code를 반환하는지 검증

### Integration Tests

1. 세션 시작 이벤트가 Session row를 생성하는지 검증
2. 세션 종료 이벤트가 Result와 Review row를 생성하는지 검증
3. 리뷰 실패 시에도 Session과 Result 조회가 가능한지 검증
4. untracked file이 결과에 포함되는지 검증

### Flutter Widget Tests

1. 세션 목록에 provider, prompt summary, changed file count, riskLevel이 표시되는지 검증
2. dirty baseline 경고가 표시되는지 검증
3. 리뷰 실패 상태가 상세 화면에서 깨지지 않는지 검증
4. diff가 긴 경우에도 레이아웃이 무너지지 않는지 검증
5. 좁은 창에서 tabbed detail view로 전환되는지 검증

## 10. Packaging and Distribution

MVP는 앱스토어 배포를 목표로 하지 않는다.

v1 배포 기준:

1. Flutter desktop debug/profile 실행 가능
2. 로컬 release build 생성 가능
3. Hook CLI executable 생성 가능
4. settings에서 hook 설치 경로를 확인 가능

v2 이후:

1. platform별 installer
2. code signing
3. 자동 업데이트
4. crash report opt-in

## 11. Out of Scope

MVP에서 제외하는 항목:

1. 전체 코드베이스 분석
2. 팀 협업
3. 원격 동기화
4. IDE extension
5. 웹 앱 또는 로컬 웹 서버
6. dirty worktree 변경분의 완전한 자동 분리
7. 실행 명령어의 완전한 수집 보장
8. 앱스토어 배포
