# 급여 리포트 내보내기 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** "시간 및 급여" 화면에서 선택한 기간과 업장 하나로 PDF 급여 리포트를 만들고 공유한다(공유는 구매 사용자만).

**Architecture:** 순수 로직 `EarningsReportBuilder`가 `[Work]`를 업장·기간으로 걸러 `EarningsReport`를 만든다. SwiftUI 페이지 뷰를 `ImageRenderer`로 PDF 파일에 쓰는 렌더러가 이를 소비한다. `ReportExportViewModel`이 업장 선택·PDF 생성·구매 게이트를 맡고, 뷰는 시트 두 개(업장 선택, 미리보기+공유)로 구성한다.

**Tech Stack:** Swift, SwiftUI(`ImageRenderer`), PDFKit(미리보기), Swift Testing. 외부 라이브러리 없음.

**Spec:** `docs/superpowers/specs/2026-12-10-earnings-report-export-design.md`

## Global Constraints

- 외부 라이브러리 없음. Clean Architecture(Domain → Data → Presentation), `AppDIContainer` 생성자 주입, 테스트용 가짜는 `PartMoneyTests/Fakes.swift`.
- 모든 사용자 노출 문구는 `ls("English", "한국어")`.
- 금액 서식은 `WorkCurrency.formatted(_:)`. 통화가 다른 금액은 절대 합산하지 않는다.
- 업장은 `Work.name` 문자열 일치로 묶는다(공백 앞뒤 제거 후 비교, 대소문자는 구분).
- 문서 제목: "근무 기록 및 급여 산출 내역" / "Work Record & Pay Statement". 하단: "앱에서 기록한 값 기준" / "Based on values recorded in the app".
- 공유·저장은 `EntitlementRepository.hasUnlimitedPresets()`가 true일 때만. 업장 선택과 미리보기는 무료.
- 새 파일은 Xcode 파일 시스템 동기화 그룹에 자동 포함된다(프로젝트 파일 수정 불필요).
- 테스트: `bash $SCRATCH/runtests.sh` (끝나면 `** TEST SUCCEEDED **`).

## Review Focus

- 같은 이름 앞뒤 공백만 다른 근무(`"카페 "` vs `"카페"`)는 한 업장으로 묶는다 → Task 1 테스트.
- 기간 끝 경계(다음 달 1일 00:00)에 있는 근무는 포함하지 않는다 → Task 1 테스트.
- 한 업장에 USD와 KRW 근무가 섞이면 통화별 합계를 따로 낸다 → Task 1 테스트.
- 기록이 없는 기간에서는 업장 목록이 비고 공유 버튼이 비활성화된다 → Task 2 테스트.
- 근무가 페이지당 행 수를 정확히 채우거나 1행 넘칠 때 빈 페이지가 생기지 않는다 → Task 3 테스트.

---

### Task 1: EarningsReport 모델과 빌더

**Files:**
- Create: `PartMoney/Domain/Entities/EarningsReport.swift`
- Create: `PartMoney/Domain/UseCases/EarningsReportBuilder.swift`
- Test: `PartMoneyTests/EarningsReportBuilderTests.swift`

**Interfaces:**
- Produces:
  - `struct EarningsReport { let workplace: String; let start: Date; let end: Date; let rows: [Row]; let totals: [CurrencyTotal] }`
  - `EarningsReport.Row { date: Date; startTime: Date; endTime: Date; breakHours: Double; workHours: Double; otHours: Double; pay: Double; currency: WorkCurrency }`
  - `EarningsReport.CurrencyTotal { currency: WorkCurrency; workHours: Double; otHours: Double; pay: Double; rate: Double?; otMultiplier: Double? }` (rate/otMultiplier는 그 통화 근무가 모두 같을 때만 값, 다르면 nil)
  - `enum EarningsReportBuilder { static func workplaces(in works: [Work], from start: Date, to end: Date) -> [String]; static func build(workplace: String, works: [Work], from start: Date, to end: Date) -> EarningsReport }`. 기간은 `[start, end)`. 행은 날짜·출근시간 오름차순.

- [ ] **Step 1: 실패하는 테스트 작성** — `workplaces`: 이름 앞뒤 공백 제거, 중복 제거, 가나다/알파벳 정렬, 기간 밖 근무 제외. `build`: 다른 업장 제외, 기간 끝 경계 제외(`end` 정각 근무 미포함), 행 정렬, 합계가 `Work.totalWorkHours`/`otHours`/`estimatedEarnings` 합과 일치, USD+KRW 혼합 시 `totals.count == 2`이고 통화별 값이 각자 합이며, 한 통화 안에서 시급이 둘이면 `rate == nil`. 기록 없으면 `rows.isEmpty && totals.isEmpty`.
- [ ] **Step 2: 실패 확인** — `bash $SCRATCH/runtests.sh` → 컴파일 에러(타입 없음).
- [ ] **Step 3: 위 시그니처대로 구현.** 합계 통화 순서는 첫 등장 순.
- [ ] **Step 4: 통과 확인** — `** TEST SUCCEEDED **`.
- [ ] **Step 5: 커밋** — `git add PartMoney/Domain PartMoneyTests && git commit -m "Build per-workplace earnings reports"` (끝에 `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`).

---

### Task 2: 기간 연동 ViewModel (업장 목록·리포트 생성·구매 게이트)

**Files:**
- Create: `PartMoney/Presentation/Earnings/ReportExportViewModel.swift`
- Modify: `PartMoney/App/AppDIContainer.swift` (팩토리 추가)
- Test: `PartMoneyTests/ReportExportViewModelTests.swift`

**Interfaces:**
- Consumes: `EarningsReportBuilder`(Task 1), `EntitlementRepository.hasUnlimitedPresets()`.
- Produces: `@MainActor final class ReportExportViewModel: ObservableObject` — `init(works: [Work], start: Date, end: Date, entitlementRepository: EntitlementRepository)`; `var workplaces: [String]`; `var canExport: Bool` (= `!workplaces.isEmpty`); `var isUnlocked: Bool` (구매 상태, `refreshStatus()` 호출 시 갱신); `func report(for workplace: String) -> EarningsReport`. `AppDIContainer.makeReportExportViewModel(works:start:end:) -> ReportExportViewModel`.

- [ ] **Step 1: 실패하는 테스트** — 업장 둘인 기록에서 `workplaces`가 각 이름 하나씩; 기록 없으면 `canExport == false`; `FakeEntitlementRepository.unlimitedPresetsUnlocked`를 바꾼 뒤 `refreshStatus()`하면 `isUnlocked`가 따라 바뀜; `report(for:)`가 선택 업장만 담음.
- [ ] **Step 2: 실패 확인.**
- [ ] **Step 3: 구현.** `isUnlocked`는 초기값을 `entitlementRepository.hasUnlimitedPresets()`로 둔다.
- [ ] **Step 4: 통과 확인.**
- [ ] **Step 5: 커밋.**

---

### Task 3: PDF 페이지 분할과 렌더러

**Files:**
- Create: `PartMoney/Presentation/Earnings/EarningsReportPageView.swift` (SwiftUI 한 페이지: 머리글·표 행·마지막 페이지 합계/계산 기준·하단 문구)
- Create: `PartMoney/Presentation/Earnings/EarningsReportPDFRenderer.swift`
- Test: `PartMoneyTests/EarningsReportPDFRendererTests.swift`

**Interfaces:**
- Consumes: `EarningsReport`(Task 1).
- Produces: `enum EarningsReportPDFRenderer { static let rowsPerPage = 25; static func pageRows(for report: EarningsReport) -> [[EarningsReport.Row]]; @MainActor static func writePDF(for report: EarningsReport, language: String) throws -> URL }`. `pageRows`는 행이 0개여도 빈 페이지 1개(`[[]]`)를 돌려준다. `writePDF`는 `FileManager.default.temporaryDirectory`에 `<업장명>_<yyyy-MM-dd>~<yyyy-MM-dd>.pdf`로 쓰고 URL을 반환한다. 파일명에서 `/ : \` 등은 `_`로 바꾼다.

- [ ] **Step 1: 실패하는 테스트** — `pageRows`: 0행→`[[]]`; 25행→페이지 1개; 26행→2개(25+1); 51행→3개. `writePDF`: 반환 URL이 `.pdf`로 끝나고 `PDFDocument(url:)`의 `pageCount`가 `pageRows(...).count`와 같음; 업장명 `"A/B"`가 파일명에 `/`를 남기지 않음.
- [ ] **Step 2: 실패 확인.**
- [ ] **Step 3: 구현.** 페이지 뷰는 A4 비율 고정 크기(595×842pt)로 그린다. PDF는 `ImageRenderer.render { size, draw in … }`로 페이지마다 `CGContext`에 쓴다(공식 문서로 시그니처 확인 후 사용). 통화가 둘 이상이면 합계 구역에 통화별로 줄을 나눠 표시하고, `rate`/`otMultiplier`가 있을 때만 "시급 · 초과 배율" 줄을 쓴다.
- [ ] **Step 4: 통과 확인.**
- [ ] **Step 5: 커밋.**

---

### Task 4: 화면 연결 (업장 선택 → 미리보기 → 공유, 구매 게이트)

**Files:**
- Create: `PartMoney/Presentation/Earnings/ReportWorkplacePickerSheet.swift`
- Create: `PartMoney/Presentation/Earnings/ReportPreviewSheet.swift` (PDFKit `PDFView` 래핑 + 하단 공유 버튼)
- Modify: `PartMoney/Presentation/Earnings/WorkEarningsView.swift` (빈 `Button {}` 교체, 기록 없으면 비활성화)
- Modify: `PartMoney/Presentation/Presets/PaywallView.swift` (Reason enum 추가), `WorkPresetsView.swift`, `WorkSettingsView.swift` (호출부 갱신)
- Modify: `PartMoney/Presentation/Earnings/WorkEarningsViewModel.swift` (`hasRecordsInPeriod` 추가)
- Test: `PartMoneyTests/WorkEarningsViewModelTests.swift` (없으면 생성)

**Interfaces:**
- Consumes: `ReportExportViewModel`(Task 2), `EarningsReportPDFRenderer.writePDF`(Task 3), `PaywallView`.
- Produces: `PaywallView.Reason { case presets(limit: Int); case report }` 및 `PaywallView.init(reason:viewModel:)`. 기존 호출부(`WorkPresetsView`, `WorkSettingsView`)는 `.presets(limit: …)`로 갱신. `.report`일 때 제목/설명은 "리포트 PDF 공유·저장 잠금 해제" 계열 문구.

- [ ] **Step 1: 실패하는 테스트** — `PaywallView.Reason`은 UI 타입이라 테스트 대신, `WorkEarningsViewModel`에 `var hasRecordsInPeriod: Bool`(= `!periodShifts.isEmpty`)를 추가하는 테스트를 `WorkEarningsViewModelTests`에 넣는다(기록 있음/없음).
- [ ] **Step 2: 실패 확인.**
- [ ] **Step 3: 구현.** 흐름: 공유 아이콘 → 업장이 한 곳이면 바로 미리보기, 여러 곳이면 선택 시트 → 미리보기에서 PDF를 `PDFView`로 표시. 공유 버튼: `isUnlocked`면 `ShareLink(item: url)`, 아니면 `PaywallView(reason: .report, …)` 시트. 시트가 닫히면 `refreshStatus()`.
- [ ] **Step 4: 전체 테스트 통과 확인 + 빌드 경고 확인.**
- [ ] **Step 5: 커밋.**

---

### Task 5: 검증 요청

- [ ] **Step 1:** 전체 테스트 통과 확인, 앱을 빌드해 시뮬레이터에 올려 사용자에게 확인 요청(셀프 검증 금지). 확인 항목: 업장 선택 시트(2곳 이상), 미리보기 모양, 구매 전 공유 시 페이월, 구매 후 공유 시트, 기록 없는 기간의 비활성 아이콘, 한 달 30행 이상일 때 페이지 분할.
- [ ] **Step 2:** 새 브랜치 `feature/earnings-report-export`(main 기준)에서 작업했는지 확인, PR 생성 후 Auto-fix 켜기(사용자 요청 시).

## 셀프 리뷰 메모

- 스펙 커버리지: 업장별 분리(T1·T2), 통화 분리(T1·T3), 계산 기준 문구(T3), 공유 시트·구매 게이트(T4), 빈 기간 비활성(T2·T4), 페이지 분할(T3), 다국어(전 구간 `ls`). 비목표(이름 자동 병합 등)는 포함하지 않음.
- 타입 일관성: `EarningsReport`/`Row`/`CurrencyTotal` 이름은 T1에서 정의해 T2·T3이 그대로 사용.
- 미해결로 남긴 것: 페이지당 행 수 25는 초기값이며 실제 PDF를 보고 Task 5에서 조정한다.
