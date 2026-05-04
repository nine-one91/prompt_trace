# PromptTrace Desktop

기록된 PromptTrace 세션을 검토하는 Flutter 데스크톱 shell입니다.

앱은 `prompt_trace_storage`를 통해 SQLite에서 세션을 읽습니다. Hook CLI는 Flutter 앱이 닫혀 있어도 같은 데이터베이스에 세션을 기록할 수 있습니다.

## 실행

로컬 데이터베이스 경로를 지정해 앱을 실행합니다.

```bash
flutter run -d macos --dart-define=PROMPTTRACE_DB=/tmp/prompttrace.sqlite
```

Windows 또는 Linux에서는 해당 데스크톱 target을 사용합니다.

```bash
flutter run -d windows --dart-define=PROMPTTRACE_DB=C:\tmp\prompttrace.sqlite
flutter run -d linux --dart-define=PROMPTTRACE_DB=/tmp/prompttrace.sqlite
```

`PROMPTTRACE_DB`를 생략해도 shell은 열립니다. 이 경우 세션 목록은 empty state를 표시합니다.

## 테스트

```bash
flutter test
flutter test test/e2e_session_render_test.dart
```

E2E 스타일 widget test는 임시 SQLite 데이터베이스를 seed한 뒤, 세션 목록과 상세 pane이 저장된 프롬프트, diff, 리뷰, 신뢰도 값을 렌더링하는지 확인합니다.

## 개인정보와 로컬 데이터

데스크톱 앱은 로컬 SQLite 데이터만 읽습니다. 프롬프트, Git diff 데이터, 리뷰 결과, 신뢰도 메타데이터는 기본적으로 로컬에 남습니다.
