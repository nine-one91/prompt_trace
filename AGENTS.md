# 프로젝트: PromptTrace

## 기술 스택

- Flutter desktop app: macOS, Windows, Linux 대상
- Dart: sound null safety, strict analysis 기준
- Local storage: SQLite
- CLI: Dart 기반 PromptTrace Hook CLI
- Architecture: Flutter desktop app + Dart packages monorepo
- Primary provider: Claude Code hook
- Review scope: diff 기반 AI review + rule checks

## 아키텍처 규칙

- CRITICAL: 제품 UI는 Flutter 데스크탑 앱으로 구현한다. 웹 앱, 로컬 웹 서버, SaaS 대시보드를 MVP에 추가하지 말 것.
- CRITICAL: Claude Code hook은 Flutter UI 프로세스를 직접 호출하지 말 것. 반드시 PromptTrace Hook CLI를 통해 세션을 기록할 것.
- CRITICAL: 앱이 종료된 상태에서도 Hook CLI는 SQLite에 세션을 기록할 수 있어야 한다.
- CRITICAL: 세션 기록은 리뷰 실패 여부와 무관하게 보존할 것. Review Engine 실패가 Session/Result 저장 실패로 이어지면 안 된다.
- CRITICAL: MVP 리뷰는 전체 코드베이스 분석이 아니라 prompt, changed files, git diff, baseline dirty 여부 기반으로만 수행할 것.
- CRITICAL: dirty worktree에서 생성된 결과는 `reliability = low`로 표시하고, LLM 변경분을 완벽히 분리했다고 주장하지 말 것.
- CRITICAL: 사용자의 prompt와 git diff는 기본적으로 로컬 SQLite에 저장한다. 외부 전송 기능은 명시적 설정 없이 추가하지 말 것.
- `apps/desktop/`에는 Flutter 데스크탑 앱 UI와 앱 shell만 둔다.
- `packages/core/`에는 domain model, use case, repository interface를 둔다.
- `packages/storage/`에는 SQLite schema, DAO, migration을 둔다.
- `packages/git/`에는 Git status/diff 수집과 diff parsing 로직을 둔다.
- `packages/providers/`에는 provider adapter를 둔다. v1에서는 `ClaudeCodeAdapter`만 공식 지원한다.
- `packages/review/`에는 rule checks, review engine, prompt suggestion 로직을 둔다.
- `packages/hook_cli/`에는 Claude Code hook에서 호출되는 Dart executable과 hook payload parsing 로직을 둔다.
- 앱과 Hook CLI가 공유해야 하는 모델, storage, git, provider, review 로직을 중복 구현하지 말 것.
- provider별 raw metadata는 가능한 한 보존하되, collector는 표준 `SessionStarted`, `SessionEnded` 이벤트만 다루게 할 것.
- UI는 마케팅 페이지가 아니라 세션 목록 중심의 개발자 도구로 설계할 것.

## 개발 프로세스

- CRITICAL: 새 기능 구현 시 반드시 테스트를 먼저 작성하고, 테스트가 통과하는 구현을 작성할 것 (TDD).
- CRITICAL: 구현 전 [docs/prd.md](docs/prd.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/UI_GUIDE.md](docs/UI_GUIDE.md), [docs/ADR.md](docs/ADR.md)를 확인할 것.
- CRITICAL: 아키텍처 결정을 바꾸는 변경은 먼저 [docs/ADR.md](docs/ADR.md)에 ADR을 추가하거나 수정할 것.
- 세션 수집, Git diff, SQLite 저장, Review Engine은 unit test와 integration test를 함께 작성할 것.
- Flutter UI 변경은 widget test를 작성하고, 긴 diff와 좁은 창에서 레이아웃이 무너지지 않는지 확인할 것.
- Hook CLI 변경은 앱이 실행 중이지 않은 상태에서도 SQLite에 기록되는지 테스트할 것.
- 커밋 메시지는 conventional commits 형식을 따를 것: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`.
- 불필요한 추상화보다 PRD의 MVP 범위를 우선할 것.
- 기존 문서와 충돌하는 구현을 발견하면 코드만 맞추지 말고 문서도 함께 갱신할 것.

## 명령어

```bash
# Flutter 데스크탑 앱 의존성 설치
cd apps/desktop
flutter pub get

# Flutter 데스크탑 앱 실행
cd apps/desktop
flutter run -d macos

# Flutter 데스크탑 앱 빌드
cd apps/desktop
flutter build macos

# Flutter widget/unit test
cd apps/desktop
flutter test

# Dart package test
cd packages/core
dart test

# Hook CLI 실행 확인
cd packages/hook_cli
dart run bin/prompttrace.dart --help

# Dart 정적 분석
dart analyze

# Dart formatting
dart format .
```

## 참고 문서

- [PRD](docs/prd.md)
- [Architecture](docs/ARCHITECTURE.md)
- [UI Guide](docs/UI_GUIDE.md)
- [ADR](docs/ADR.md)
