# PantryPilot

AI‑assisted weekly meal planning that matches what you already have in your pantry with local grocery deals. Built with SwiftUI and SwiftData. This repo contains a working demo app with mock data and stubs for future integrations (email flyer parsing, Flipp/Kroger providers, and a remote AI ranker).

## Features

- Inventory: Track items across pantry, fridge, and freezer with low‑stock flags.
- Deals: Browse weekly flyer deals (mock data) with normalization and preferred‑store filters.
- Weekly Plan: Generate a 7‑day plan (3 meals/day) balancing preferences, pantry items, and deals.
- Grocery List: Aggregate ingredients from the plan into a deduplicated shopping list.
- Recipes: Sample recipe browser with details and quick rating + “cook now” inventory decrement.
- Onboarding: Capture allergens, dislikes, cuisines, macros, household size, and preferred stores.
- Account: Edit preferences, switch providers, manage subscription, and reset sample data.
- Subscriptions (stub): Simple paywall gating unlimited plan generations via StoreKit 2 scaffolding.
- Background refresh (stub): Kicks off a deals refresh on launch; BGTask placeholder for future.
- App Shortcuts (stub): Intents defined for generating a plan and adding pantry items.

## Requirements

- Xcode 15 or later
- iOS 17 SDK (uses SwiftData, AppIntents, BackgroundTasks, StoreKit 2)
- Swift 5.9+

## Getting Started

1. Open `PantryPilot.xcodeproj` in Xcode.
2. Select the `PantryPilot` target and an iOS 17+ simulator or device.
3. Run. On first launch, sample data is available and onboarding can be completed or revisited later.

### Running Tests

- Select the `PantryPilot` scheme and press `Cmd+U`.
- Test targets include basic coverage for allergen filtering, grocery list merging, and plan size:
  - `PantryPilotTests/AllergenGuardTests.swift`
  - `PantryPilotTests/GroceryListServiceTests.swift`
  - `PantryPilotTests/PlanServiceTests.swift`

## Project Structure

- `PantryPilot/` — App sources
  - `PantryPilotApp.swift` — App entry; seeds sample data; sets up SwiftData container.
  - `ContentView.swift` — Tab navigation for Plan, Inventory, Deals, Recipes, Account.
  - `Models/Models.swift` — SwiftData models: `UserProfile`, `InventoryItem`, `Recipe`, `Meal`, `Rating`, `FlyerDeal`, `GroceryListItem`.
  - `Services/Services.swift` — App services: deals, inventory, recipes, ratings, plans, grocery list, subscription.
  - `Services/DealsProviders.swift` — Provider selection + deal normalization and stub providers.
  - `Recommender/Recommender.swift` — Allergen guard, AI scoring protocol, and meal planning.
  - `Recommender/RemoteAIScoringService.swift` — Stubbed remote ranker with local fallback.
  - `Views/` — SwiftUI screens: Plan, Inventory, Deals, Recipes, Account, Onboarding, Paywall, etc.
  - `Background/BackgroundTasksManager.swift` — BGTask placeholder and launch refresh.
  - `StoreKit/IAPManager.swift` — StoreKit 2 scaffolding for subscriptions (stub entitlement toggle).
  - `Intents/AppShortcuts.swift` — App Intents stubs for Shortcuts.
  - `Utils/Utils.swift` — Helpers, sample data loader, date extensions.
  - `Data/` — Sample JSON: recipes, deals, stores, synonyms.
- `PantryPilotTests/` — Unit tests.
- `PantryPilotUITests/` — UI tests scaffold.

## Data & Mock Providers

- Sample JSONs live under `PantryPilot/Data/`:
  - `sample_recipes.json`, `sample_deals.json`, `stores.json`, `synonyms.json`.
- Deals normalization maps synonyms and broad categories via `DealNormalizer`.
- Providers are switchable at runtime (see Account → Deals Provider):
  - `Mock` (default), `Email` (stub), `Flipp` (stub), `Kroger` (stub).

## Weekly Plan & AI Ranking

- Planning pipeline:
  1) Filter recipes by allergens and dislikes.
  2) Prefer ingredients found in pantry/deals and macro balance.
  3) Rank via `AIScoringService` (mock by default; optional remote stub).
- Remote ranker (stub):
  - Set `UserDefaults` key `aiRankerEndpoint` (UI: Account → Subscription → AI Ranker).
  - Sends `{ context, candidates }` JSON and expects `[ { id, score } ]`.
  - Falls back to deterministic mock if no/invalid endpoint or timeout.

## Subscriptions & Limits (Demo)

- Free tier: up to 3 generated weekly plans (persisted via `UserDefaults`).
- “PantryPilot Plus” paywall screen toggles entitlement via StoreKit 2 stubs.
- No real purchase flow or receipt validation is implemented.

## In‑App Configuration

- Account → Deals Provider: Choose Mock/Email/Flipp/Kroger.
- Account → Subscription → AI Ranker: Choose Mock/Remote and optionally set endpoint URL.
- Account → Data: Reset sample meals/grocery list or re‑run onboarding.

## Roadmap / TODOs

- Email flyer parsing: OAuth + provider connectors (Gmail/IMAP).
- Flipp partner API integration and store geofencing.
- Kroger OAuth 2.0 + promotions endpoint; real categorization.
- Remote AI ranker service with auth, telemetry, and better features.
- Real background tasks for periodic refresh and notifications.
- Expanded recipe corpus and nutrition calculations.
- True StoreKit entitlements and paywall polishing.

## Notes

- This is a demo app; many integrations are intentionally stubbed to keep the project runnable without secrets or external services.
