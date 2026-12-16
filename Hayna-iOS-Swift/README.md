# Hayna iOS — Native SwiftUI App

This directory is the isolated home for the new native iPhone application.

## Non-negotiable isolation rules

- Do not modify, move, rename, or delete existing legacy application files, designs, or projects.
- Keep all new iOS application source, assets, tests, and Xcode project files under this directory.
- Reuse the existing Supabase project as a backend only; do not reset, replace, or migrate production data as part of client development.
- Never commit Supabase service-role keys, Apple signing credentials, provisioning profiles, or other secrets.

## Target stack

- Swift 6
- SwiftUI
- iOS native navigation and platform conventions
- Supabase Auth and data access through a dedicated service/repository layer
- XCTest / Swift Testing for unit and integration coverage

## Planned structure

```text
Hayna-iOS-Swift/
├── README.md
├── Hayna.xcodeproj/
├── App/
│   ├── HaynaApp.swift
│   └── AppEnvironment.swift
├── Core/
│   ├── Networking/
│   ├── Supabase/
│   ├── DesignSystem/
│   └── Utilities/
├── Features/
│   ├── Authentication/
│   ├── Home/
│   ├── Community/
│   ├── Market/
│   ├── Map/
│   ├── Messaging/
│   ├── Notifications/
│   ├── Profile/
│   └── Administration/
├── Resources/
│   ├── Assets.xcassets/
│   └── Localizable.xcstrings
└── Tests/
    ├── UnitTests/
    └── IntegrationTests/
```

## Backend safety

The existing Supabase project is the source of truth. First inspect the current schema, RLS policies, RPCs, and storage usage. Implement the iOS client against the existing contracts. Any backend change must be separately reviewed and explicitly approved; no destructive schema or data operation is permitted by this project setup.

## Build and release

The release target is a signed iOS IPA produced from an Xcode project and an appropriate Apple distribution profile. Do not submit automatically to App Store Connect.