# PromptTrace

PromptTrace는 Claude Code hook 세션을 로컬 SQLite 데이터베이스에 기록하고, 프롬프트, Git diff, 리뷰, 신뢰도 상태를 Flutter 데스크톱 앱에서 보여주는 도구입니다.

MVP 범위는 로컬 우선입니다.

- 개발자 UI는 Flutter 데스크톱 앱으로 제공합니다.
- Claude Code hook 이벤트 기록은 Dart Hook CLI가 담당합니다.
- 세션 저장소는 로컬 SQLite를 사용합니다.
- 리뷰는 diff 기반 rule review로 프롬프트와 결과 피드백을 제공합니다.
- 웹 앱, 로컬 웹 서버, SaaS 대시보드, 외부 업로드 경로는 포함하지 않습니다.

## 로컬 실행 흐름

Hook CLI와 데스크톱 앱이 같은 SQLite 경로를 사용하도록 설정합니다.

```bash
export PROMPTTRACE_DB=/tmp/prompttrace.sqlite
export PROMPTTRACE_REPO=/path/to/your/git/repo
```

Hook CLI 도움말을 확인합니다.

```bash
cd packages/hook_cli
dart run bin/prompttrace.dart --help
```

세션 시작 이벤트를 기록합니다.

```bash
cd packages/hook_cli
printf '%s\n' '{
  "session_id": "session-001",
  "prompt": "Update the session list and add focused tests.",
  "model": "sonnet",
  "occurred_at": "2026-05-04T09:00:00.000Z"
}' | dart run bin/prompttrace.dart record --event start --db "$PROMPTTRACE_DB" --repo "$PROMPTTRACE_REPO"
```

저장소에서 변경 작업을 수행한 뒤 세션 종료 이벤트를 기록합니다.

```bash
cd packages/hook_cli
printf '%s\n' '{
  "session_id": "session-001",
  "status": "completed",
  "occurred_at": "2026-05-04T09:05:00.000Z"
}' | dart run bin/prompttrace.dart record --event end --db "$PROMPTTRACE_DB" --repo "$PROMPTTRACE_REPO"
```

CLI는 `session_id`를 provider 대화 id로 취급하고 내부 PromptTrace turn id를 생성합니다. 따라서 Claude Code의 한 대화 안에서 여러 번 프롬프트를 입력해도 각각 별도 세션으로 저장됩니다.

데스크톱 앱을 실행합니다. 기본 DB는 PromptTrace 프로젝트 폴더의
`.prompttrace/prompttrace.sqlite`입니다.

```bash
cd apps/desktop
flutter run -d macos
```

Windows 또는 Linux에서는 해당 데스크톱 target에 맞게 `-d windows` 또는 `-d linux`를 사용합니다. DB 경로를 직접 지정하고 싶으면 `--dart-define=PROMPTTRACE_DB=/path/to/prompttrace.sqlite`를 사용할 수 있습니다.

Claude Code와 연결하려면 앱의 Settings 화면에서 `Choose Claude Project or Settings` 버튼을 눌러 Claude settings 파일, `.claude` 폴더, 또는 프로젝트 폴더를 선택한 뒤 `Install Claude Code Hook` 버튼을 누릅니다. 선택한 경로는 `.prompttrace/settings.json`에 저장되어 앱을 다시 실행해도 유지됩니다. 생성된 hook은 `$CLAUDE_PROJECT_DIR`의 Git 정보를 수집하고, 세션 데이터는 PromptTrace 프로젝트 DB에 저장합니다.

## 검증

MVP E2E 검증을 실행합니다.

```bash
cd packages/hook_cli
dart test test/e2e_prompttrace_flow_test.dart
```

```bash
cd apps/desktop
flutter test test/e2e_session_render_test.dart
```

저장소 루트에서 더 넓은 검증을 실행합니다.

```bash
dart analyze
(cd packages/core && dart test)
(cd packages/storage && dart test)
(cd packages/git && dart test)
(cd packages/providers && dart test)
(cd packages/review && dart test)
(cd packages/hook_cli && dart test)
(cd apps/desktop && flutter test)
```

## 개인정보와 로컬 데이터

PromptTrace는 기본적으로 프롬프트, Git 상태, tracked diff, untracked 파일 이름, 리뷰 결과를 로컬 SQLite 데이터베이스에 저장합니다. MVP는 명시적인 별도 설정 없이 프롬프트나 diff 데이터를 외부 서비스로 전송하지 않습니다.
