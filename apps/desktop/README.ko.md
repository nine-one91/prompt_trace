# PromptTrace Desktop

기록된 PromptTrace 세션을 검토하는 Flutter 데스크톱 shell입니다.

앱은 `prompt_trace_storage`를 통해 SQLite에서 세션을 읽습니다. Hook CLI는 Flutter 앱이 닫혀 있어도 같은 데이터베이스에 세션을 기록할 수 있습니다.

## 실행

앱을 실행합니다.

```bash
flutter run -d macos
```

기본 SQLite 경로는 `<prompt_trace>/.prompttrace/prompttrace.sqlite`입니다.
직접 지정하려면 `--dart-define=PROMPTTRACE_DB=/path/to/prompttrace.sqlite`를 사용할 수 있습니다.

Windows 또는 Linux에서는 해당 데스크톱 target을 사용합니다.

```bash
flutter run -d windows
flutter run -d linux
```

Claude Code capture를 설치하려면 Settings 화면에서 `Choose Claude Project or Settings` 버튼을 눌러 Claude settings 파일, `.claude` 폴더, 또는 프로젝트 폴더를 선택한 뒤 `Install Claude Code Hook` 버튼을 누릅니다. 선택한 경로는 `.prompttrace/settings.json`에 저장됩니다.

## 테스트

```bash
flutter test
flutter test test/e2e_session_render_test.dart
```

E2E 스타일 widget test는 임시 SQLite 데이터베이스를 seed한 뒤, 세션 목록과 상세 pane이 저장된 프롬프트, diff, 리뷰, 신뢰도 값을 렌더링하는지 확인합니다.

## 개인정보와 로컬 데이터

데스크톱 앱은 로컬 SQLite 데이터만 읽습니다. 프롬프트, Git diff 데이터, 리뷰 결과, 신뢰도 메타데이터는 기본적으로 로컬에 남습니다.
