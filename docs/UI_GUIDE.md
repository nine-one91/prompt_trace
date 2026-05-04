# UI Design Guide: PromptTrace

## 1. Design Direction

PromptTrace는 개발자가 매일 확인하는 Flutter 데스크탑 앱이다. 따라서 마케팅 페이지처럼 보이면 안 되고, Git client, observability dashboard, code review tool의 중간 지점처럼 보여야 한다.

핵심 감각:

1. 조용하고 밀도 있는 개발자 도구
2. prompt, diff, review를 빠르게 비교할 수 있는 데스크탑 split view
3. 위험도와 신뢰도를 즉시 읽을 수 있는 정보 구조
4. 장식보다 스캔 가능성과 재방문 편의성 우선
5. Flutter 기본 위젯 느낌을 그대로 노출하지 않는 커스텀 테마

## 2. Design Principles

1. 도구처럼 보여야 한다. 첫 화면은 랜딩 페이지가 아니라 세션 목록이다.
2. 정보 위계를 명확히 둔다. prompt, changed files, riskLevel, reviewStatus가 먼저 보여야 한다.
3. 위험 신호는 과장하지 않고 정확하게 표시한다.
4. dirty worktree처럼 데이터 신뢰도가 낮은 상태는 숨기지 않는다.
5. 데스크탑 앱답게 keyboard, scroll, resize 상태를 자연스럽게 처리한다.
6. 화면은 좌측 정렬을 기본으로 하고, 넓은 여백보다 읽기 밀도를 우선한다.
7. AI 기능을 장식하지 않는다. 리뷰와 제안은 결과물로 증명한다.

## 3. AI Slop Anti-patterns

| 금지 사항 | 이유 |
|-----------|------|
| `BackdropFilter` 중심의 glass morphism | 개발 도구보다 템플릿형 AI SaaS처럼 보인다. |
| gradient text | 정보형 도구의 가독성과 신뢰감을 떨어뜨린다. |
| "Powered by AI" 배지 | 사용자에게 실질적인 작업 정보를 주지 않는다. |
| 네온 glow, pulse, 과한 shadow | 위험도/상태 표시와 혼동될 수 있다. |
| 보라/인디고 중심 팔레트 | AI 제품 클리셰가 강하다. |
| 모든 요소를 큰 카드로 감싸기 | 세션 목록과 diff 탐색의 밀도를 낮춘다. |
| 배경 gradient orb 또는 bokeh 장식 | 제품의 핵심 정보와 무관하다. |
| hero section | MVP 첫 화면은 세션 목록이어야 한다. |
| 기본 Material blue 테마 방치 | Flutter 샘플 앱처럼 보인다. |

## 4. Information Architecture

### Primary Navigation

MVP의 주요 탐색 단위:

1. `Sessions`
2. `Reviews`
3. `Settings`

`Sessions`가 기본 진입 화면이다.

데스크탑에서는 좌측 `NavigationRail` 또는 custom sidebar를 사용한다. 모바일 반응형은 MVP 필수 범위가 아니다.

### Window Layout

권장 최소 창 크기:

```text
min width: 1100px
min height: 720px
```

기본 구조:

```text
┌──────────────┬──────────────────────────────────────────────┐
│ Sidebar      │ Header / Toolbar                             │
│              ├──────────────────┬───────────────────────────┤
│ Sessions     │ Session List     │ Session Detail            │
│ Reviews      │                  │                           │
│ Settings     │                  │                           │
└──────────────┴──────────────────┴───────────────────────────┘
```

세션 목록과 상세 영역은 resizable split pane이 이상적이다. MVP에서는 고정 비율 split view로 시작해도 된다.

### Session List

세션 목록 row는 다음 정보를 포함한다.

1. 시작 시각
2. provider / model
3. prompt summary
4. changed file count
5. latency
6. riskLevel
7. reviewStatus
8. reliability

권장 row 구조:

```text
[time] [provider/model] [prompt summary                  ] [files] [latency] [risk] [review] [reliability]
```

세션 목록은 카드 그리드가 아니라 dense list 또는 table 형태를 기본으로 한다.

### Session Detail

세션 상세는 2-column 레이아웃을 기본으로 한다.

```text
┌──────────────────────────────┬──────────────────────────────┐
│ Prompt                       │ Result                       │
│ 원문 프롬프트                │ changed files / diff          │
├──────────────────────────────┴──────────────────────────────┤
│ Metadata: model, latency, branch, baseline, reliability       │
├───────────────────────────────────────────────────────────────┤
│ AI Review                                                     │
├───────────────────────────────────────────────────────────────┤
│ Prompt Suggestions                                            │
└───────────────────────────────────────────────────────────────┘
```

좁은 창에서는 `Prompt`, `Result`, `Review`, `Suggestions`를 탭으로 전환한다.

## 5. Flutter UI Implementation Notes

권장 위젯 방향:

1. 앱 shell: `Scaffold` + custom sidebar
2. 목록: `ListView.builder` 또는 custom table row
3. 상세: `CustomScrollView`
4. split pane: 직접 구현한 `Row` + draggable divider 또는 package 사용
5. diff viewer: monospace `SelectableText.rich` 또는 custom text painter
6. settings: form section 단위 구성
7. dialogs: destructive action이 없는 confirmation 중심

Flutter 기본값을 그대로 쓰지 말아야 하는 부분:

1. 기본 `AppBar` 높이와 색상
2. 기본 `DataTable`의 큰 row padding
3. 기본 blue focus/selection color
4. 모바일 중심의 큰 touch target

데스크탑 앱이므로 mouse hover, right click, text selection, keyboard focus 상태를 명시한다.

## 6. Color System

색상은 neutral 기반에 semantic accent만 더한다.

### Background

| Token | Value | Usage |
|-------|-------|-------|
| `bgPage` | `#0f1115` | 전체 배경 |
| `bgSurface` | `#151922` | 패널, table header |
| `bgElevated` | `#1b202b` | 선택 row, modal |
| `bgSubtle` | `#11151d` | code/diff 영역 |

### Border

| Token | Value | Usage |
|-------|-------|-------|
| `borderDefault` | `#2a3140` | 기본 경계 |
| `borderMuted` | `#202633` | 낮은 강조 경계 |
| `borderFocus` | `#7aa2f7` | focus ring |

### Text

| Token | Value | Usage |
|-------|-------|-------|
| `textPrimary` | `#f3f4f6` | 주요 텍스트 |
| `textSecondary` | `#b7bfcc` | 본문, 메타 정보 |
| `textMuted` | `#7f8794` | 보조 정보 |
| `textDisabled` | `#555e6d` | 비활성 |

### Semantic

| Token | Value | Usage |
|-------|-------|-------|
| `riskLow` | `#4ade80` | 낮은 위험 |
| `riskMedium` | `#facc15` | 중간 위험 |
| `riskHigh` | `#fb7185` | 높은 위험 |
| `info` | `#60a5fa` | 정보 |
| `warning` | `#f59e0b` | dirty baseline, 낮은 신뢰도 |
| `error` | `#ef4444` | 실패 |

Diff 색상:

| Token | Value | Usage |
|-------|-------|-------|
| `diffAddedBg` | `#12351f` | 추가 라인 배경 |
| `diffAddedText` | `#86efac` | 추가 라인 텍스트 |
| `diffRemovedBg` | `#3a171d` | 삭제 라인 배경 |
| `diffRemovedText` | `#fda4af` | 삭제 라인 텍스트 |

## 7. Typography

기본 폰트는 시스템 sans-serif를 사용한다. 코드와 diff는 monospace를 사용한다.

| Usage | Style |
|-------|-------|
| Window title | `20px / 28px`, `FontWeight.w600` |
| Section title | `14px / 20px`, `FontWeight.w600` |
| Table header | `12px / 16px`, `FontWeight.w500` |
| Body | `14px / 20px`, `FontWeight.w400` |
| Metadata | `12px / 16px`, `FontWeight.w400` |
| Diff code | `13px / 20px`, monospace |

letter spacing은 기본값을 사용한다.

## 8. Layout

### Shell

```text
window min size: 1100 x 720
sidebar width: 220px
session list width: 420px
detail min width: 480px
main padding: 20px
```

### Spacing

| Usage | Value |
|-------|-------|
| Panel padding | `16px` |
| Dense row height | `44px` |
| Section gap | `16px` |
| Field gap | `8px` |
| Page gap | `24px` |

### Responsive Window Behavior

1. `>= 1200px`: sidebar + session list + detail split view
2. `900px - 1199px`: sidebar + detail 영역에서 list/detail 전환
3. `< 900px`: compact sidebar + tabbed detail view

## 9. Components

### Session Row

목적:
세션을 빠르게 스캔하고 위험한 세션을 찾는다.

필수 상태:

1. default
2. hover
3. selected
4. review pending
5. review failed
6. low reliability
7. focused

### Risk Badge

`low`, `medium`, `high` 세 값만 사용한다.

```text
low    -> green text on subtle green background
medium -> amber text on subtle amber background
high   -> rose text on subtle rose background
```

Badge는 작고 읽기 쉬워야 한다. glow나 animation을 사용하지 않는다.

### Reliability Indicator

세션 시작 시 dirty worktree였는지 표시한다.

```text
High confidence
Low confidence: started with dirty worktree
```

낮은 신뢰도는 warning 색상을 쓰되, 리뷰 실패처럼 보이지 않게 한다.

### Diff Viewer

필수 기능:

1. 파일별 접기/펼치기
2. 추가/삭제 라인 색상 구분
3. 긴 diff 스크롤
4. untracked file 표시
5. 대형 diff 생략 상태 표시
6. text selection

라인 번호 영역은 고정 폭으로 둔다. 대형 diff는 전체를 한 번에 렌더링하지 않고 파일 단위 lazy rendering을 고려한다.

### Review Panel

구성:

1. requirementScore
2. riskLevel
3. summary
4. findings
5. missingTests

Finding item은 다음 정보를 포함한다.

1. severity
2. title
3. filePath
4. lineNumber, 있는 경우
5. description
6. recommendation

### Prompt Suggestions Panel

원문 프롬프트와 개선 제안을 비교한다.

권장 구조:

```text
Original Prompt
Improved Prompt
Why this is better
```

MVP에서는 복사 버튼을 제공할 수 있다. 자동 재실행은 제공하지 않는다.

### Settings

MVP settings는 다음 항목을 포함한다.

1. Claude Code hook 설치 상태
2. Hook CLI path
3. SQLite DB path
4. Review Engine 설정
5. 외부 LLM API 사용 여부

settings 화면은 form-heavy 화면이므로 card 남용 없이 section과 divider 중심으로 구성한다.

## 10. Interaction Rules

1. 세션 row 클릭 시 상세 화면을 연다.
2. `Cmd/Ctrl + R`은 review retry 후보 shortcut으로 둔다.
3. `Cmd/Ctrl + C`는 선택된 prompt/diff 텍스트 복사를 방해하지 않는다.
4. review failed 상태에는 retry 버튼을 제공할 수 있다.
5. dirty baseline 경고는 닫을 수 없게 한다.
6. 긴 prompt는 목록에서 한 줄로 줄이고 상세에서 전체를 보여준다.
7. 사용자가 diff를 읽는 중 레이아웃이 움직이면 안 된다.
8. 창 resize 중에도 sidebar, list, detail의 최소 폭을 지킨다.

## 11. Empty and Error States

### Empty Session List

표시 내용:

```text
No sessions yet.
Install the Claude Code hook, then run a prompt.
```

설치 가이드는 settings로 연결하되 랜딩 페이지처럼 만들지 않는다.

### Hook Not Installed

```text
Claude Code hook is not installed.
Install it from Settings to start capturing sessions.
```

### Review Pending

```text
Review is being generated.
Prompt and diff are already available.
```

### Review Failed

```text
Review failed.
Prompt and diff are still available.
```

실패 사유가 있으면 technical detail로 접어서 보여준다.

### Low Reliability

```text
This session started with existing Git changes.
The diff may include work that was not produced by this prompt.
```

## 12. Motion

허용:

1. hover background transition: `120ms`
2. panel fade-in: `120ms`
3. tab content switch: `120ms`
4. split pane resize feedback

금지:

1. glow animation
2. floating animation
3. loading shimmer 남용
4. background animation

## 13. Icons

아이콘은 보조 정보로만 사용한다.

권장:

1. provider: terminal 또는 code icon
2. risk: alert icon
3. success: check icon
4. review failed: warning icon
5. copy: copy icon
6. settings: gear icon

아이콘은 텍스트를 대체하지 않는다. 특히 risk와 reliability는 텍스트 label을 함께 제공한다.

## 14. Accessibility

1. riskLevel은 색상만으로 구분하지 않는다.
2. 모든 interactive element는 keyboard focus를 가진다.
3. diff viewer는 monospace와 충분한 contrast를 유지한다.
4. badge와 button 텍스트는 좁은 창에서도 줄바꿈이나 축약이 깨지지 않아야 한다.
5. review finding은 screen reader가 severity와 title을 함께 읽을 수 있어야 한다.
6. macOS/Windows/Linux의 기본 text scaling을 크게 방해하지 않는다.
