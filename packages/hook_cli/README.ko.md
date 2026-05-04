# PromptTrace Hook CLI

Claude Code hook에서 호출되어 PromptTrace 세션을 SQLite에 기록하는 Dart 실행 파일입니다. Flutter UI 프로세스와 의도적으로 분리되어 있어, 데스크톱 앱이 닫혀 있어도 계속 기록할 수 있습니다.

## 도움말

```bash
dart run bin/prompttrace.dart --help
```

예상 사용법은 다음과 같습니다.

```text
prompttrace record --event <start|end> --db <path> --repo <path>
```

CLI는 stdin에서 JSON payload 하나를 읽습니다. `--event`는 표준 PromptTrace 이벤트 타입을 지정하고, `--repo`는 Git 저장소 경로를 지정합니다.

Claude Code hook에서는 `session_id`가 Claude 대화 id입니다. PromptTrace는 사용자 프롬프트 턴마다 내부 turn id를 생성해 별도 세션으로 저장하고, 원래 Claude id는 세션 metadata에 보존합니다. 턴 연결 상태는 SQLite 파일 옆의 `claude_turns.json`에 저장됩니다.

## 시작 이벤트 기록

```bash
printf '%s\n' '{
  "session_id": "session-001",
  "prompt": "Update the session list and add focused tests.",
  "model": "sonnet",
  "occurred_at": "2026-05-04T09:00:00.000Z"
}' | dart run bin/prompttrace.dart record \
  --event start \
  --db /tmp/prompttrace.sqlite \
  --repo /path/to/git/repo
```

시작 이벤트 필수 필드:

- `session_id`
- `prompt`

시작 이벤트 선택 필드:

- `model`
- `occurred_at`

## 종료 이벤트 기록

```bash
printf '%s\n' '{
  "session_id": "session-001",
  "status": "completed",
  "occurred_at": "2026-05-04T09:05:00.000Z"
}' | dart run bin/prompttrace.dart record \
  --event end \
  --db /tmp/prompttrace.sqlite \
  --repo /path/to/git/repo
```

종료 이벤트 필수 필드:

- `session_id`

종료 이벤트 선택 필드:

- `status`: `completed`, `failed`, `cancelled`
- `occurred_at`
- `error_message`

종료 시 CLI는 최종 Git 상태, tracked diff 텍스트, 변경 파일 목록, untracked 파일 이름, 리뷰 결과, 신뢰도를 저장합니다. dirty worktree에서 시작한 세션은 낮은 신뢰도로 저장됩니다.

## 테스트

```bash
dart test
dart test test/e2e_prompttrace_flow_test.dart
```

## 개인정보와 로컬 데이터

프롬프트와 Git diff 데이터는 `--db`로 지정한 SQLite 데이터베이스 경로에 기록됩니다. MVP Hook CLI는 이 데이터를 외부 서비스로 전송하지 않습니다.
