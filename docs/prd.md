# PRD: PromptTrace

## 1. Problem

LLM 기반 개발 도구(Codex, Claude Code, Gemini 등)를 사용하는 개발 과정은 다음처럼 바뀌고 있다.

```text
기존:
개발자 -> 코드 작성 -> commit

현재:
개발자 -> 프롬프트 입력 -> LLM 코드 생성 -> 수정/검증 -> commit
```

하지만 현재 워크플로에서는 작업의 원인과 결과가 분리되어 있다.

1. 어떤 프롬프트가 어떤 코드 변경을 만들었는지 추적하기 어렵다.
2. LLM 결과가 요구사항을 얼마나 충족했는지 일관되게 평가하기 어렵다.
3. 반복 시도와 개선 과정을 세션 단위로 비교하기 어렵다.
4. 검증이 수동 리뷰에 의존해 비용이 높고 누락 위험이 있다.

## 2. Goal

PromptTrace는 LLM 기반 개발 작업을 "프롬프트 기반 작업 세션"으로 기록하고, 프롬프트, 결과 diff, 품질 리뷰를 한 화면에서 분석할 수 있게 하는 Flutter 기반 데스크탑 앱이다.

MVP의 목표는 다음과 같다.

1. Claude Code 작업 세션을 자동으로 기록한다.
2. 세션 시작 전후의 Git 상태와 diff를 수집한다.
3. diff 기반 AI 리뷰와 프롬프트 개선 제안을 생성한다.
4. 사용자가 Flutter 데스크탑 앱에서 세션별 prompt, result, review를 확인할 수 있게 한다.

## 3. Target User

### Primary User

v1의 주 사용자는 Claude Code를 사용해 개인 프로젝트나 포트폴리오 프로젝트를 개발하는 개발자다.

### Secondary User

v2 이후에는 Codex, Gemini CLI 등 다른 LLM 기반 개발 CLI 사용자까지 확장한다.

### User Jobs

1. "이 변경이 어떤 프롬프트에서 나왔는지 확인하고 싶다."
2. "LLM 결과가 요구사항을 빠뜨리지 않았는지 점검하고 싶다."
3. "좋은 프롬프트와 나쁜 프롬프트의 차이를 비교하고 싶다."
4. "포트폴리오에서 AI-assisted development workflow를 데스크탑 앱 형태로 보여주고 싶다."

## 4. Core Concept

PromptTrace는 코드 결과 자체가 아니라 "프롬프트 기반 작업 세션"을 관리한다.

MVP에서 세션은 다음 단위로 정의한다.

```text
하나의 사용자 프롬프트 입력
-> LLM 응답 및 도구 실행
-> 작업 종료 시점의 Git 상태 수집
-> 리뷰 생성
```

세션은 commit 단위가 아니다. 하나의 commit 안에 여러 세션이 들어갈 수 있고, 하나의 세션이 commit으로 이어지지 않을 수도 있다.

반복 시도는 별도 세션으로 저장한다. 후속 버전에서는 `parentSessionId`를 통해 이전 세션과 연결할 수 있다.

## 5. MVP Scope

### 5.1 Product Form

v1은 Flutter 기반 데스크탑 앱으로 제공한다.

구성은 다음 두 부분으로 나뉜다.

1. `PromptTrace Desktop App`
   - Flutter로 구현하는 로컬 데스크탑 앱
   - 세션 목록, 세션 상세, diff, review, settings를 제공한다.

2. `PromptTrace Hook CLI`
   - Claude Code hook에서 호출하는 Dart 기반 companion CLI
   - UI 앱이 실행 중이지 않아도 세션을 SQLite에 기록할 수 있어야 한다.

MVP는 웹 앱, 로컬 웹 서버, SaaS 대시보드를 제공하지 않는다.

### 5.2 Provider Support

v1은 Claude Code만 공식 지원한다.

Codex와 Gemini는 v2 로드맵으로 둔다. 다만 내부 구조는 provider adapter 방식으로 설계해 이후 확장을 막지 않는다.

```text
Claude Code Hook
-> PromptTrace Hook CLI
-> Provider Adapter
-> Local Collector
```

### 5.3 Session Collection

세션 시작 시 다음 정보를 수집한다.

1. `provider`: `claude-code`
2. `model`: hook 또는 metadata에서 확인 가능한 경우 저장
3. `prompt`: 사용자가 입력한 원문 프롬프트
4. `repoPath`: 작업 중인 저장소 경로
5. `branch`: 현재 Git 브랜치
6. `startedAt`: 세션 시작 시각
7. `baselineCommit`: 시작 시점의 `HEAD`
8. `baselineStatus`: 시작 시점의 `git status --short`
9. `baselineDirty`: 시작 시점에 변경사항이 있었는지 여부

세션 종료 시 다음 정보를 수집한다.

1. `endedAt`
2. `latencyMs`
3. `status`: `completed`, `failed`, `cancelled`
4. `errorMessage`: 실패 또는 취소 사유가 있는 경우

### 5.4 Result Collection

세션 종료 시 Git 기반 결과를 수집한다.

1. `finalStatus`: 종료 시점의 `git status --short`
2. `gitDiff`: 종료 시점의 tracked file diff
3. `changedFiles`: 변경 파일 목록
4. `untrackedFiles`: 새로 생성된 untracked 파일 목록
5. `fileStats`: 추가, 수정, 삭제 파일 수

Diff 정확도 정책은 다음과 같다.

1. 세션 시작 시 `baselineDirty = false`이면 해당 세션의 diff는 신뢰 가능한 결과로 표시한다.
2. 세션 시작 시 `baselineDirty = true`이면 기존 변경사항과 LLM 변경사항이 섞일 수 있으므로 `reliability = low`로 표시한다.
3. MVP는 dirty worktree에서 변경분을 완벽히 분리하지 않는다. 대신 baseline 상태를 저장하고 데스크탑 앱에서 경고한다.

### 5.5 Command Collection

실행 명령어 수집은 MVP 필수 기능이 아니다.

가능한 경우에만 `capturedCommands`에 저장한다. 이 데이터는 누락될 수 있으므로 리뷰의 필수 입력으로 사용하지 않는다.

### 5.6 AI Review

AI 리뷰는 전체 코드베이스 분석이 아니라 세션 diff 기반 리뷰로 제한한다.

리뷰 입력은 다음과 같다.

1. 사용자 프롬프트
2. 변경 파일 목록
3. git diff
4. baseline dirty 여부
5. 실행 명령어 로그, 있는 경우만

리뷰 출력은 다음 구조를 따른다.

```text
requirementScore: 0-100
riskLevel: low | medium | high
summary: string
findings: ReviewFinding[]
missingTests: string[]
promptSuggestions: string[]
```

`ReviewFinding`은 다음 필드를 가진다.

```text
title
severity: low | medium | high
filePath
lineNumber
description
recommendation
```

리뷰 기준은 다음 네 가지다.

1. 요구사항 충족 여부
2. 위험도 및 회귀 가능성
3. 테스트 부족 여부
4. 코드 품질 및 유지보수성

### 5.7 Prompt Suggestions

프롬프트 개선 제안은 코드 결과와 분리해 제공한다.

MVP에서 탐지할 항목은 다음과 같다.

1. 모호한 요구사항
2. 너무 넓은 작업 범위
3. 검증 조건 누락
4. 파일, 모듈, 테스트 대상 미지정
5. 완료 기준 부재

예시는 다음과 같다.

```text
원문:
"로그인 고쳐줘"

제안:
"로그인 실패 시 에러 메시지가 표시되지 않는 문제를 수정해줘.
수정 범위는 auth 관련 컴포넌트와 테스트로 제한하고,
기존 로그인 성공 플로우가 깨지지 않는지 검증해줘."
```

### 5.8 Desktop App UI

MVP 데스크탑 앱은 세션 목록과 세션 상세 화면을 제공한다.

세션 목록에는 다음 정보를 표시한다.

1. 시작 시각
2. provider / model
3. 프롬프트 요약
4. 변경 파일 수
5. latency
6. riskLevel
7. review 상태
8. reliability

세션 상세 화면은 다음 구조를 따른다.

```text
[Prompt]        [Result]
사용자 요청     변경 파일 / diff

[Metadata]
응답 시간 / 모델 / 브랜치 / baseline 상태 / 파일 수

[AI Review]
요구사항 점수 / 위험도 / findings / 테스트 부족

[Prompt Suggestions]
다음 시도에서 더 명확하게 요청하는 방법
```

데스크탑 앱은 넓은 화면에서 split view를 기본으로 하고, 좁은 창에서는 tabbed view로 전환한다.

## 6. User Flow

```text
1. 사용자가 PromptTrace 데스크탑 앱을 설치한다.
2. 앱의 onboarding 또는 settings에서 Claude Code hook을 설치한다.
3. 사용자가 Claude Code에서 프롬프트를 입력한다.
4. Claude Code hook이 PromptTrace Hook CLI를 호출한다.
5. Hook CLI가 prompt, repo, baseline Git 상태를 SQLite에 저장한다.
6. LLM이 코드 생성 또는 수정 작업을 수행한다.
7. 작업 종료 시 hook이 Hook CLI에 종료 이벤트를 전달한다.
8. Hook CLI가 final Git 상태와 diff를 수집하고 Result를 저장한다.
9. Review Engine이 diff 기반 리뷰를 생성하고 저장한다.
10. 사용자가 Flutter 데스크탑 앱에서 세션, diff, 리뷰, 프롬프트 개선 제안을 확인한다.
```

## 7. System Architecture

```text
LLM CLI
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

### Components

1. `Flutter Desktop App`
   - 세션 목록과 상세 화면을 제공한다.
   - SQLite를 읽어 세션, 결과, 리뷰를 표시한다.
   - settings에서 hook 설치 상태와 리뷰 설정을 관리한다.

2. `PromptTrace Hook CLI`
   - Claude Code hook에서 호출된다.
   - UI 앱 실행 여부와 무관하게 동작한다.
   - 세션 시작/종료 이벤트를 Local Collector로 전달한다.

3. `Provider Hook`
   - Claude Code 이벤트를 수신한다.
   - prompt 시작과 작업 종료를 Hook CLI에 전달한다.

4. `Provider Adapter`
   - provider별 metadata 차이를 표준 세션 이벤트로 변환한다.
   - v2에서 Codex/Gemini 확장 지점이 된다.

5. `Local Collector`
   - 세션 시작/종료 이벤트를 저장한다.
   - Git 상태와 diff를 수집한다.
   - 실패해도 원본 세션 기록은 유지한다.

6. `SQLite DB`
   - 세션, 결과, 리뷰 데이터를 로컬에 저장한다.
   - 민감한 코드와 프롬프트가 외부 서버로 자동 전송되지 않게 한다.

7. `Review Engine`
   - rule 기반 체크와 LLM 리뷰를 조합한다.
   - 리뷰 실패 시에도 세션과 diff 조회는 가능해야 한다.

## 8. Data Model

### Session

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

### Result

```text
id
sessionId
finalStatus
gitDiff
changedFilesJson
untrackedFilesJson
fileStatsJson
capturedCommandsJson
reliability: high | low
createdAt
```

### Review

```text
id
sessionId
requirementScore
riskLevel: low | medium | high
summary
findingsJson
missingTestsJson
promptSuggestionsJson
reviewer
reviewStatus: pending | completed | failed
errorMessage
createdAt
```

### Future Relationship

```text
parentSessionId
comparisonGroupId
commitAfter
```

위 필드는 MVP 필수는 아니지만 반복 시도 비교와 commit 연결을 위해 v2에서 추가한다.

## 9. Review Policy

MVP 리뷰는 다음 원칙을 따른다.

1. 리뷰는 diff 기반으로 수행한다.
2. 전체 코드베이스를 읽거나 장기 의존성 분석을 수행하지 않는다.
3. baseline이 dirty인 경우 리뷰 신뢰도를 낮게 표시한다.
4. LLM 리뷰가 실패해도 세션 저장은 실패하지 않는다.
5. rule 기반 체크를 먼저 수행하고, LLM 리뷰는 보조 판단으로 사용한다.
6. 데스크탑 앱은 리뷰 결과를 "권장 검토 항목"으로 표시하고 자동 수정으로 표현하지 않는다.

기본 rule 체크 예시는 다음과 같다.

1. 변경 파일은 있는데 테스트 파일 변경이 없는지 확인
2. 설정 파일, 인증, 결제, 데이터 삭제 로직 변경 여부 확인
3. 대형 diff 여부 확인
4. package lock 또는 의존성 변경 여부 확인
5. 에러 처리, migration, env 변경이 포함되었는지 확인

## 10. Success Metrics

MVP에서 직접 측정 가능한 지표는 다음과 같다.

1. 생성된 세션 수
2. 리뷰 생성 성공률
3. 세션당 평균 latency
4. 세션당 평균 변경 파일 수
5. baseline dirty 비율
6. high risk 리뷰 비율
7. 데스크탑 앱에서 세션 상세를 열어본 비율

v2 이후 측정할 지표는 다음과 같다.

1. 프롬프트 개선 제안 적용률
2. 반복 시도 감소율
3. 동일 작업에서 riskLevel 감소율
4. 리뷰 finding 해결률

## 11. Non-goals

MVP에서 하지 않는 일은 다음과 같다.

1. 전체 코드베이스 분석
2. 완전 자동 리플레이
3. IDE 완전 통합
4. 팀 협업 기능
5. 원격 동기화 또는 SaaS 대시보드
6. 웹 앱 또는 로컬 웹 서버 제공
7. dirty worktree 변경분의 완전한 자동 분리
8. 실행 명령어의 완전한 수집 보장
9. 앱스토어 배포 또는 자동 업데이트

## 12. Risks and Mitigations

### Hook 의존성

위험:
Claude Code hook 또는 이벤트 포맷에 의존한다.

대응:
provider adapter 계층을 두고, raw metadata를 함께 저장해 포맷 변경 시 마이그레이션할 수 있게 한다.

### Desktop App / Hook CLI 경계

위험:
데스크탑 앱이 종료된 상태에서 세션 기록이 누락될 수 있다.

대응:
hook은 Flutter UI 프로세스가 아니라 PromptTrace Hook CLI를 호출한다. CLI가 직접 SQLite에 기록하므로 앱 실행 여부와 무관하게 수집이 가능해야 한다.

### Diff 정확도

위험:
세션 시작 전 변경사항이 있으면 LLM 변경분과 기존 변경분이 섞인다.

대응:
baseline Git 상태를 저장하고, dirty worktree에서는 `reliability = low`와 앱 내 경고를 표시한다.

### 리뷰 신뢰도

위험:
AI 리뷰가 과신되거나 잘못된 지적을 할 수 있다.

대응:
리뷰를 "권장 검토 항목"으로 표현하고, rule 기반 위험 신호와 LLM 판단을 분리해 보여준다.

### Privacy

위험:
프롬프트와 diff에는 민감한 코드나 비밀 정보가 포함될 수 있다.

대응:
MVP는 local-first로 동작하고, 외부 API 사용 여부를 settings에서 명시한다. 민감 정보 마스킹은 v2 보완 과제로 둔다.

### Large Diff Performance

위험:
큰 diff 저장과 리뷰 생성이 느려질 수 있고, Flutter diff viewer 렌더링이 무거워질 수 있다.

대응:
diff 크기 제한을 두고, 초과 시 요약 정보와 파일 목록만 리뷰한다. 앱에서는 파일별 lazy rendering과 접기/펼치기를 기본으로 한다.

## 13. Roadmap

### v1

1. Flutter 데스크탑 앱 shell
2. Claude Code hook 지원
3. PromptTrace Hook CLI
4. 세션 시작/종료 기록
5. baseline Git 상태 저장
6. diff와 변경 파일 목록 수집
7. SQLite 저장
8. 기본 AI 리뷰
9. 세션 목록/상세 UI

### v1.1

1. dirty worktree 표시 개선
2. 대형 diff 처리 개선
3. 리뷰 rule 추가
4. 프롬프트 개선 제안 품질 개선
5. 앱 settings와 hook 설치 UX 개선

### v2

1. Codex / Gemini provider adapter
2. 반복 세션 비교
3. 프롬프트 개선 적용 추적
4. 민감 정보 마스킹
5. commit과 세션 연결
6. desktop packaging 개선

### v3

1. 팀 기능
2. 통계 대시보드
3. IDE extension
4. 원격 백업 또는 동기화 옵션
5. 자동 업데이트

## 14. Acceptance Criteria

MVP는 다음 조건을 만족해야 한다.

1. Flutter 데스크탑 앱이 실행되고 세션 목록 화면을 표시한다.
2. 앱 settings에서 Claude Code hook 설치 상태를 확인할 수 있다.
3. 깨끗한 Git worktree에서 Claude Code 프롬프트를 실행하면 Hook CLI를 통해 세션이 하나 생성된다.
4. 생성된 세션에는 prompt, provider, model 또는 unknown, startedAt, endedAt, latencyMs가 저장된다.
5. 코드 변경이 있으면 changedFiles와 gitDiff가 저장된다.
6. 세션 시작 시 worktree가 dirty이면 앱에서 신뢰도 낮음 경고를 표시한다.
7. 리뷰가 성공하면 requirementScore, riskLevel, findings, promptSuggestions를 볼 수 있다.
8. 리뷰가 실패해도 앱에서 prompt와 diff는 조회 가능하다.
9. 전체 코드베이스 분석 없이 diff 기반 리뷰만 수행한다.
10. 데이터는 기본적으로 로컬 SQLite에 저장된다.
11. 앱이 종료된 상태에서도 Hook CLI는 세션을 기록할 수 있다.

## 15. Portfolio Point

PromptTrace는 LLM 기반 개발에서 중요한 문제가 "생성"보다 "검증과 추적"으로 이동하고 있다는 판단에서 출발한다.

이 프로젝트는 프롬프트, 코드 변경, 품질 리뷰를 하나의 세션으로 묶어 AI-assisted development workflow를 관찰 가능하게 만드는 Flutter 데스크탑 앱이다.
