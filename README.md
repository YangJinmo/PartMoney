# PartMoney

[![CI](https://github.com/YangJinmo/PartMoney/actions/workflows/ci.yml/badge.svg)](https://github.com/YangJinmo/PartMoney/actions/workflows/ci.yml)

A SwiftUI app for part-time workers to log shifts, track pay, and stay on top of payday — built with Clean Architecture, MVVM, and zero third-party dependencies.

![PartMoney screenshots](docs/screenshot.png)

## Features

- **Calendar-based shift logging** — month/week/day views, color-coded shifts
- **Reusable work presets** — save a shift template once, apply it in one tap
- **Earnings breakdown** — daily/weekly/monthly/yearly totals, regular vs. overtime pay split
- **Payday tracking** — weekly/fortnightly/monthly pay cycles with a reminder notification
- **Shift reminders** — local notification before a shift starts
- **Multi-currency** — 11 currencies, each formatted with its own country's conventions (grouping, decimals, symbol placement)
- **Korean/English localization**
- **Data integrity reporting** — surfaces corrupted local data instead of silently discarding it

## Architecture

Clean Architecture with four layers, wired by a single constructor-injected DI container (no singletons):

```
Presentation  → SwiftUI Views + ViewModels, one feature per directory
     ↓
Domain        → Entities, UseCase protocols, PaydayCalculator (pure logic)
     ↓
Data          → Repository implementations, UserDefaults storage, notification scheduling
```

- `Domain` depends only on its own protocols (`WorksRepository`, `NotificationScheduling`, …) — `Data` implements them, keeping the dependency arrow pointing inward.
- `AppDIContainer` assembles Repository → UseCase → ViewModel and hands the container down through view initializers.
- Every repository/service has an in-memory fake (`PartMoneyTests/Fakes.swift`), so UseCases and ViewModels are tested without touching real UserDefaults or `UNUserNotificationCenter`.

## Testing

Unit tests (Swift Testing framework) cover all 6 ViewModels, all UseCases, and the payday/currency-formatting domain logic:

```bash
xcodebuild test -project PartMoney.xcodeproj -scheme PartMoney \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Requirements

- Xcode 26+
- iOS 26.2+
- No external dependencies — SwiftUI, Combine, Foundation, UserNotifications only

## Project Structure

```
PartMoney/
├── App/            DI container, app entry point
├── Domain/         Entities, UseCases, repository interfaces, PaydayCalculator
├── Data/           Repository implementations, UserDefaults storage, notifications
├── Presentation/   Home, Calendar, Presets, Earnings, Settings — View + ViewModel per feature
└── Support/        Formatting, localization, data-integrity reporting
```
