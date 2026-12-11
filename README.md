# Culture Route

Culture Route is a bilingual guide to fictional local events in Istanbul. Visitors can find an upcoming workshop, film, concert, or exhibition by date, venue, step-free access, or captions. Organizers can review and publish their own drafts through an editor session.

[![Culture Route CI](https://github.com/yunusemrekayadev/culture-route/actions/workflows/ci.yml/badge.svg)](https://github.com/yunusemrekayadev/culture-route/actions/workflows/ci.yml)

## Screenshots

### Light theme

| Discover | Event details | Saved |
| --- | --- | --- |
| <img src="docs/screenshots/discover.png" width="200" alt="Discovery with the Bosphorus hero, filter chips, and a photo event card with a date badge"> | <img src="docs/screenshots/details.png" width="200" alt="Event details with the category pill, Istanbul schedule, and about, venue, and access cards"> | <img src="docs/screenshots/saved.png" width="200" alt="Saved events with the film category card"> |

| Settings | Editor sign-in | Event drafts |
| --- | --- | --- |
| <img src="docs/screenshots/settings.png" width="200" alt="Settings with preference and organizer section cards"> | <img src="docs/screenshots/editor.png" width="200" alt="Editor sign-in with the app mark and demo button"> | <img src="docs/screenshots/drafts.png" width="200" alt="Editor drafts list"> |

### Dark theme

| Discover | Event details | Saved |
| --- | --- | --- |
| <img src="docs/screenshots/discover-dark.png" width="200" alt="Discovery with the Bosphorus hero, filter chips, and a photo event card with a date badge in the dark theme"> | <img src="docs/screenshots/details-dark.png" width="200" alt="Event details with the category pill, Istanbul schedule, and about, venue, and access cards in the dark theme"> | <img src="docs/screenshots/saved-dark.png" width="200" alt="Saved events with the film category card in the dark theme"> |

| Settings | Editor sign-in | Event drafts |
| --- | --- | --- |
| <img src="docs/screenshots/settings-dark.png" width="200" alt="Settings with preference and organizer section cards in the dark theme"> | <img src="docs/screenshots/editor-dark.png" width="200" alt="Editor sign-in with the app mark and demo button in the dark theme"> | <img src="docs/screenshots/drafts-dark.png" width="200" alt="Editor drafts list in the dark theme"> |

### Turkish

| Keşfet | Etkinlik ayrıntıları | Kaydedilenler (koyu) | Ayarlar (koyu) |
| --- | --- | --- | --- |
| <img src="docs/screenshots/discover-tr.png" width="200" alt="Turkish discovery screen"> | <img src="docs/screenshots/details-tr.png" width="200" alt="Turkish event details"> | <img src="docs/screenshots/saved-tr-dark.png" width="200" alt="Turkish saved events in the dark theme"> | <img src="docs/screenshots/settings-tr-dark.png" width="200" alt="Turkish settings in the dark theme"> |

Every screen is also captured as `*-tr.png` and `*-tr-dark.png` in [`docs/screenshots`](docs/screenshots).

## Features

- Filter upcoming events by an Istanbul calendar date, venue, step-free access, and captions.
- See event, venue, and organizer information in one request. Dates and times use the event city’s time zone.
- Load more events with a stable cursor ordered by start time and ID.
- Save public events for offline reference. The app also keeps the last downloaded public catalogue and identifies when it is showing saved data.
- Review private drafts with a signed organizer token. Only the owning editor can publish an event, and a repeated or competing publish changes the row once.
- Choose English or Turkish and light, dark, or system appearance. Navigation and the Material 3 layout adapt to narrow screens and text scaling.

## Design and theming

The interface uses Material 3 with a deep Bosphorus teal palette, a warm coral accent, and a distinct color for each event category. All tokens live in [`lib/core/theme.dart`](lib/core/theme.dart).

- `buildCultureTheme(Brightness)` derives the color scheme from a teal seed (`#1F6F78`) with tuned warm surfaces and styles cards, chips, filled inputs, buttons, dropdown menus, the navigation bar, dialogs, and snack bars in one place.
- The `CulturePalette` theme extension holds the hero gradient, the coral accent, the step-free and captions color, and the workshop, film, music, and exhibition colors. Each token has a light and a dark value, and widgets read them through `context.culture`.
- Event cards show the photo with a date badge and a category pill, then the time, venue, and access features. The detail page groups the summary, venue and organizer, and access notes into section cards.
- The app follows the system light or dark mode by default, and Settings can force either one. Every screen is designed for both English and Turkish.

## Stack and architecture

Flutter and Dart provide the mobile interface. Riverpod supplies the clock, repository, and local storage, and keeps public discovery and the editor session independent. Stale responses cannot replace a newer filter selection. go_router handles navigation, including public event detail routes. Repository calls return a typed result for errors, empty data, and offline recovery.

Hasura GraphQL Engine exposes relationships and applies row and field permissions beside PostgreSQL. The app uses named GraphQL operations and typed variables over HTTP. SharedPreferences holds public snapshots and display preferences. Flutter Secure Storage holds a scoped editor token. Drafts live in memory during the editor session. [Hasura permissions](https://hasura.io/docs/2.0/auth/authorization/permissions/) · [Hasura JWT authentication](https://hasura.io/docs/2.0/auth/authentication/jwt/)

```mermaid
flowchart LR
    UI["Flutter / Material 3 / go_router"] --> Feed["Riverpod public feed"]
    UI --> Editor["Riverpod editor session"]
    Feed --> Domain["Event models and filters"]
    Feed --> Public["Public cache and saved events"]
    Editor --> Vault["Secure editor token"]
    Feed --> Repo["Demo or GraphQL repository"]
    Editor --> Repo
    Repo --> Hasura["Hasura role policies"]
    Hasura --> Database["PostgreSQL"]
```

```text
culture-route/
├── .github/workflows/ci.yml
├── android/ and ios/
├── assets/event-photos.png
├── backend/
│   ├── compose.yml             Local PostgreSQL and Hasura stack
│   ├── configure.mjs          Apply the Hasura metadata
│   ├── editor-token.mjs       Issue a short-lived local fixture token
│   ├── metadata.mjs           Tracked relationships and role permissions
│   ├── permissions.test.mjs   GraphQL integration tests
│   └── sql/                   Schema and fictional events
├── docs/screenshots/
├── integration_test/         Android discovery and editor flow
├── lib/
│   ├── core/                  Configuration and preferences
│   ├── features/events/
│   │   ├── data/              Demo, GraphQL, and local storage
│   │   ├── domain/            Event models, filters, and repository contracts
│   │   └── presentation/      Pages and Riverpod controllers
│   ├── l10n/                  English and Turkish resources
│   └── main.dart
├── test/                      Unit and widget tests
├── tool/                      Coverage and hosted Gradle configuration
└── pubspec.yaml
```

## PostgreSQL schema and permissions

| Table | Fields and keys |
| --- | --- |
| `venues` | Primary key `id`, localized name and address, and `step_free`. |
| `organizers` | Primary key `id` and localized name. |
| `events` | Primary key `id`; foreign keys `venue_id` and `organizer_id`; localized title, summary, and access notes; start/end timestamps, category, captions, and publication status. |

```mermaid
erDiagram
    VENUES ||--o{ EVENTS : hosts
    ORGANIZERS ||--o{ EVENTS : manages
```

The catalogue uses a strict `(starts_at, id)` cursor and requests one extra row to detect a next page. The selected Istanbul date becomes a half-open UTC range. PostgreSQL indexes the published schedule and venue schedule separately from organizer drafts.

The anonymous `visitor` role selects published entries. The `editor` role can also select drafts matching its signed organizer claim. For updates, Hasura checks ownership and current draft status, permits changes only to the status column, and requires a published result. A mutation with zero affected rows reports that the draft is no longer available.

## Run the app

Install Flutter **3.47.7** and an Android SDK or macOS with Xcode for iOS 15 or later. The standalone demo uses sample events and lets you try the editor from Settings.

```bash
flutter pub get --enforce-lockfile
flutter run
```

### Run PostgreSQL and Hasura locally

Install Docker Compose v2 and Node.js 24 or later. Copy `backend/.env.example` to `backend/.env`. Set each of `CULTURE_PG_PASSWORD`, `CULTURE_ADMIN_SECRET`, and `CULTURE_JWT_KEY` to an independently generated hexadecimal value. For example, use `openssl rand -hex 32` separately for each value.

```bash
docker compose --env-file backend/.env -p culture-route -f backend/compose.yml up -d
node --env-file=backend/.env backend/configure.mjs
flutter run --dart-define=CULTURE_BACKEND=hasura --dart-define=CULTURE_GRAPHQL_URL=http://10.0.2.2:8788/v1/graphql
```

The SQL scripts initialize a fresh Docker volume. The fixture dates are relative to when it is initialized. The metadata script applies the tracked objects and permissions to the Culture Route Hasura instance. The database stays on the Docker network, and Hasura binds to the host’s loopback interface. The debug Android emulator maps the host to `10.0.2.2`.

To open the private editor locally, run the following and paste the resulting one-hour token into **Settings → Editor**. Use `street-screen` to verify a different organizer’s access.

```bash
node --env-file=backend/.env backend/editor-token.mjs civic-arts
```

For a hosted setup, configure Hasura with your authentication provider’s JWT issuer and organizer claim, an authenticated private database connection, and HTTPS. Store administrative and signing secrets in the deployment environment. The Flutter endpoint configuration is public. Use the fixture token script only on the local stack.

## Tests and GitHub Actions

```bash
flutter analyze
flutter test --coverage
dart run tool/check_coverage.dart
flutter test integration_test -d emulator-5554
node --test backend/permissions.test.mjs
# Run after starting and configuring the disposable Hasura stack.
CULTURE_LIVE_TEST=1 node --env-file=backend/.env --test backend/permissions.test.mjs
```

Tests cover Istanbul date boundaries, cursor paging, filter changes, cached data, editor isolation and publication conflicts. CI enforces at least 60% Flutter coverage, builds the Android debug APK, and runs Android flows with the local demo and a disposable Hasura and PostgreSQL stack. The `main`, `dev`, and `test` branches have matching GitHub Actions environments for preview records.

## Future work

- Organizer event creation and scheduling with an editorial audit trail.
- Search across neighborhoods and calendar export for saved events.
- Venue accessibility updates with an organizer confirmation date.

## License and photos

Source code is MIT licensed. See [LICENSE](LICENSE). Event imagery in [assets/event-photos.png](assets/event-photos.png) was created with the built-in ImageGen tool and illustrates the fictional fixture.

<details>
<summary>Image generation prompt</summary>

Create one photographic contact sheet for the fictional Istanbul event guide Culture Route. Four independent, edge-to-edge wide photos in an exact 2×2 grid, no borders or gutters, with each tile equally sized. Top left, hands glazing blue ceramics in a sunny independent workshop. Top right, an outdoor cinema courtyard at blue hour, warm string lights, chairs and a blank screen. Bottom left, a jazz trio on a small amber-lit stage framed from the audience. Bottom right, a light-filled community gallery with colorful abstract sculptures and visitors seen from behind. Realistic documentary photography, no legible text, logos, or watermark.

</details>
