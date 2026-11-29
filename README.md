# Dream Escape — Unity 2D Point-and-Click Puzzle Game

Unity 6000.0.85f2 project. 6 chapters × 50 levels = 300 hand-generated puzzle rooms.

## Gameplay
- Tap objects to collect them; drag objects onto each other to combine them.
- Combine two inventory items by tapping one, then another.
- Use the crafted item on the door (drag it onto the door or press **USE**).
- Bottom-left analog stick pans the room camera (Unity 2D physics, real drag/drop).
- Puzzle types: craft, grow, clock, circuit, mirror, crystal, keypad, hidden object, rune sequence, memory lights.
- Hints, +60s, map, skip, gems, shop, daily challenge, saved progress.

## Assets
All artwork/audio in `Assets/Resources` is original. No proprietary assets are copied.
Arabic UI uses Noto Sans Arabic (SIL Open Font License, see `Assets/Resources/Fonts/OFL.txt`).

## Credits
All rights reserved by Nasser  
Designed & developed by Nasser

## iOS build
`.github/workflows/build-unity-ipa.yml` builds with GameCI Unity 6, then archives an unsigned IPA on macOS.

Required repository secrets for the Unity step:
- `UNITY_LICENSE` (contents of a Unity Personal/Pro license `.ulf`), or `UNITY_EMAIL` + `UNITY_PASSWORD` for automatic activation.

Optional secrets for signing and TestFlight upload:
- `IOS_CERT_P12` (base64), `IOS_CERT_PASSWORD`, `IOS_PROVISIONING_PROFILE` (base64)
- `IOS_TEAM_ID`, `IOS_CODE_SIGN_IDENTITY`
- `APPLE_ID`, `APPLE_APP_PASSWORD`

## In-app purchases
Product IDs:
- `com.nasser.shadowescape.gems80`, `...gems260`, `...gems700`, `...gems1500`
- `com.nasser.shadowescape.premium`, `...map`, `...skins`

Demo payments are ON by default so purchases can be tested before the products exist in App Store Connect.
Turn them OFF in **Shop / Top-Up** to use StoreKit (requires the products to be approved in App Store Connect).
