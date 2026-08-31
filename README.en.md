# goods-project

An e-commerce shopping application built on **HarmonyOS NEXT** (demo project).

## Introduction

`goods-project` is an e-commerce mobile application running on HarmonyOS NEXT (API 24), covering the complete shopping journey: home recommendations, category browsing, a microblog-style community feed (Discover), shopping cart, and the full order lifecycle (place order / pay / confirm receipt), plus user center. The app talks to a remote demo backend and accesses all business APIs with JWT authentication.

> Backend API docs: [doc/api.md](doc/api.md) (client API) and [doc/api-mgmt.md](doc/api-mgmt.md) (merchant admin API).

## Features

### Home
- Banner carousel (the server randomly picks 5 banners per request; banners can link to custom landing pages)
- Product recommendation waterfall: deterministic shuffle based on a `seed` — paging with the same seed never repeats items, while a new seed reshuffles the whole feed on pull-to-refresh
- Pull-to-refresh / infinite scroll pagination

### Category
- Product category browsing (phones & digital, computers & office, etc.)
- Multi-dimensional sorting (newest / sales / price asc / price desc)
- Browsing history

### Discover (Community Feed)
- Publish text + image posts, image upload
- Like / unlike, comments and comment deletion
- Post detail page with paginated comments

### Cart
- Server-driven cart; same product + same spec automatically merged
- Half-screen cart sheet on the product detail page, live item-count badge on the bottom tab
- Checkbox selection with totals, quantity editing, unavailable-item hints

### Product Detail
- Cover / gallery switching, tags and specs display
- Spec selection (half-screen sheet), add to cart / buy now
- Rich-text description rendering, view-count statistics

### Orders
- Address book: province / city / district cascading picker, default address management
- Full state machine: checkout → simulated payment → merchant shipping → confirm receipt
- Order list (filter by status) and order detail (product snapshots and tracking info)

### User Center
- Register / login, profile editing (nickname, avatar upload)
- Settings, about, logout

## Tech Stack

| Category | Choice |
|---|---|
| Platform | HarmonyOS NEXT (API 24, SDK 6.1.1) |
| Language | ArkTS (declarative UI, `.ets`) |
| State Management | V2 (`@ObservedV2` / `@Trace` / `@Local` / `@ComponentV2`) |
| Networking | `@kit.NetworkKit` (http) + custom HttpClient wrapper |
| Persistence | `@kit.ArkUI` PersistenceV2 (tokens and user info) |
| Build | hvigor |
| Testing | hypium + hamock |

## Architecture

The app follows an **MVVM + Repository** layered architecture. Views never make network requests directly; all data flows through ViewModel → Repository → HttpClient:

```
View (view/) ──► ViewModel (viewmodel/) ──► Repository (repository/) ──► HttpClient (common/)
    ▲                 │                                                        │
    └──── @Trace-driven UI updates ◄──── data written back to ViewModel ◄───────┘
                         │
                         ▼
                  Model (model/) data models
```

### Key Mechanisms

- **JWT sliding renewal**: every response header `X-New-Access-Token` is checked and replaces the local token; on `1002`, the client automatically refreshes with `refresh_token` and replays the original request.
- **Global refresh lock**: only one `/auth/refresh` in flight at a time; concurrent 401 requests share the same refresh result (Promise deduplication).
- **Session expiry handling**: when even `refresh_token` renewal fails, a registered global handler clears in-memory data of all modules, prompts the user and navigates to the login page (`SessionExpiredError` lets callers distinguish expiry from ordinary network errors).
- **Shared data sources**: home goods, cart, address, and order ViewModels are held once by the entry page (`Index.ets`) and shared across tabs/pages (e.g., the detail page's half-screen cart and the cart tab share one instance).
- **Login guard on tabs**: tapping an auth-required tab while logged out rolls back and opens the login page, with route re-entry protection.

## Project Structure

```
shopping/
├── AppScope/                       # App-level configuration
│   ├── app.json5                   # App info (bundleName, version, etc.)
│   └── resources/                  # Global resources (icon, name)
├── entry/                          # Main module (entry)
│   ├── src/main/
│   │   ├── ets/
│   │   │   ├── entryability/       # EntryAbility (app entry)
│   │   │   ├── entrybackupability/ # Backup ability
│   │   │   ├── common/             # HttpClient wrapper, API config (server / token management)
│   │   │   ├── model/              # Data models (AuthModel, GoodsModel, CartItemModel, ...)
│   │   │   ├── repository/         # Repository layer (Auth/Cart/Order/Feed, ...)
│   │   │   ├── view/               # Page views (HomePage, GoodsDetailPage, CartPage, ... 19 pages)
│   │   │   ├── viewmodel/          # View models (HomeViewModel, CartViewModel, ... 14)
│   │   │   ├── components/         # Shared components (PostCard, RefreshContainer)
│   │   │   └── pages/              # Entry page Index.ets (tab container + route table)
│   │   └── resources/              # Module resources (strings, colors, images, rawfile)
│   │   └── mock/                   # Mock config
│   ├── src/test/                   # Unit tests (hypium)
│   └── src/ohosTest/               # Integration tests (hypium + hamock)
├── doc/                            # Backend API docs
│   ├── api.md                      # Client API doc
│   └── api-mgmt.md                 # Merchant admin API doc
├── build-profile.json5             # Project build config (SDK version, signing)
├── hvigor/                         # Build script config
├── oh-package.json5                # Project dependency config
└── code-linter.json5               # Code lint config
```

## Getting Started

### Prerequisites

- DevEco Studio 6.0+ (6.x recommended)
- HarmonyOS SDK 6.1.1(24)
- A HarmonyOS NEXT device or an emulator

### Build & Run

1. Open the project root in DevEco Studio (dependencies under `oh_modules` sync automatically on first open).
2. Configure signing in `build-profile.json5`, or use DevEco Studio's "Auto Sign".
3. Connect a device / start an emulator and click **Run** (or run `hvigorw assembleHap` to build the HAP).
4. Once launched, the app guides you to log in on first entry (auto-navigates to the login page when not logged in).

> The backend points to `https://mall-demo.api.66ccff.love` by default. To change it, edit `SERVER_ROOT` in `entry/src/main/ets/common/ApiConfig.ets`.

### Running Tests

```bash
# Unit tests
hvigorw test

# On-device tests
hvigorw onDeviceTest
```

## API Docs

| Doc | Description |
|---|---|
| [doc/api.md](doc/api.md) | Client API: auth, feed, upload, shop browsing, cart / address / order, WebSocket chat |
| [doc/api-mgmt.md](doc/api-mgmt.md) | Merchant admin API: products, banners, landing pages, resource management |

All APIs use the unified response format `{code, message, data}`; `code = 0` means success. Protected endpoints require the `Authorization: Bearer <access_token>` header.

## License

This project is distributed under an open-source license.