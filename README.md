# AI Usage Menu Bar

A minimal macOS menu bar app that tracks your AI API spending across OpenAI and Anthropic.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange)
![License: MIT](https://img.shields.io/badge/License-MIT-green)

## Features

- Lives in the macOS menu bar (brain icon)
- Shows total monthly spend across all providers
- Per-provider breakdown with expandable detail rows
- Settings screen to manage API keys
- Keys stored securely in the macOS Keychain
- Auto-refreshes every 30 minutes
- Dark mode friendly
- No third-party dependencies

## Supported Providers

| Provider  | API Endpoint                                     | Key Format    |
|-----------|--------------------------------------------------|---------------|
| OpenAI    | `GET /v1/organization/costs`                     | `sk-...`      |
| Anthropic | `GET /v1/usage/monthly`                          | `sk-ant-...`  |

## Build & Run

### Using Swift Package Manager (command line)

```bash
cd AIUsage
swift build
swift run
```

### Using Xcode

1. Open `AIUsage/Package.swift` in Xcode (double-click or `xed AIUsage/`)
2. Select the `AIUsage` scheme and **My Mac** as the destination
3. Press **Cmd+R** to build and run

The app will appear as a brain icon in your menu bar. It won't show in the Dock (`LSUIElement = true`).

## Adding API Keys

1. Click the brain icon in the menu bar
2. Click the gear icon (top-right)
3. Enter your API keys:
   - **OpenAI**: An admin API key from [platform.openai.com/api-keys](https://platform.openai.com/api-keys)
   - **Anthropic**: An API key from [console.anthropic.com/settings/keys](https://console.anthropic.com/settings/keys)
4. Click **Save**

Keys are stored in the macOS Keychain under the service `com.aiusage.menubar` and never leave your machine.

## Project Structure

```
AIUsage/
├── Package.swift                    # SPM manifest (macOS 13+, no deps)
└── Sources/AIUsage/
    ├── AIUsageApp.swift             # @main entry point
    ├── AppDelegate.swift            # NSStatusItem + popover setup
    ├── ContentView.swift            # Main UI (usage list + settings)
    ├── UsageViewModel.swift         # Data fetching & state management
    ├── Models.swift                 # API response models
    ├── KeychainHelper.swift         # Keychain read/write/delete
    ├── Info.plist                   # LSUIElement = true
    └── AIUsage.entitlements         # Network + Keychain entitlements
```

## Notes

- **OpenAI** requires an **admin-level** API key for the `/v1/organization/costs` endpoint. Standard user keys won't have access.
- The Anthropic usage API may have limited availability. The app gracefully handles errors and shows them inline.
- The app refreshes automatically every 30 minutes. Click the refresh button for an immediate update.

## License

MIT — see [LICENSE](LICENSE).
