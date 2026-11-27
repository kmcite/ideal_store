# Ideal Store (Flutter)

Inventory desk for **Android** and **Windows**, backed by the shared on-device SQLite package at `../../next_generation/shared_database`.

## Stack
- Flutter 3.44+, Material 3 (store green palette)
- [`shared_database`](C:\Users\Adn\Desktop\next_generation\shared_database) — collections: `products`, `customers`, `orders`, `bulks`, `payments`; preference `idealstore.store_profile`
- **material_ui** (replaces deprecated `flutter/material.dart`) + custom reactive stack (`Signal`/`Computed`/`SignalConsumer` in `lib/utils/core.dart`) + custom router (`StoreDelegate`/`StoreRoute` in `lib/utils/app_router.dart`, routes in `lib/navigation/`)

## Run
1. `flutter pub get`
2. First launch: accept Android storage / all-files access when prompted (handled by the plugin).
3. `flutter run -d windows` or `flutter run -d android`

## Features
Shop desk (stock, bulk intake, sales, people), counter sales, customer balances & payments, bulk receive → list to inventory, profile, settings, dark mode.

**v2.1.0** — desk UI on `shared_database`, PKR formatting, streamlined settings/data controls, floating snackbars. Targets **Android** and **Windows** only (iOS/web/desktop shells removed).