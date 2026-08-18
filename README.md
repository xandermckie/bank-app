# X Credit Union

iOS SwiftUI prototype of a first-responder credit union app. **Not a real financial institution. Not NCUA insured. Fake data only.**

Branding is original (X Credit Union). It follows the information architecture of a typical Access Softek–style CU app without copying logos or vendor marks.

## Open on a Mac

This project must be built with Xcode on macOS (iOS Simulator or a physical iPhone). Windows cannot compile an iOS app.

1. Copy this folder to a Mac if needed.
2. Open `XCreditUnion.xcodeproj` in Xcode 15 or newer.
3. Choose an iPhone simulator (iOS 17+).
4. Set your Team under Signing if you want to run on a device.
5. Run.

## Demo sign-in

Tap the **i** on the login screen, or use:

- Username: `arivera`
- Password: `Demo-2026`
- MFA: the 6-digit code shown on the verify screen (demo SMS)

Then set a 6-digit PIN. Face ID can be enabled on a device or via Simulator **Features → Face ID**.

## What is mocked

`MockURLProtocol` intercepts `https://api.xcu.test`. See [API.md](API.md). No money moves. To point at a real credit-union vendor later, remove the protocol from the session and change the base URL.

## Tests

In Xcode: **Product → Test**. Coverage is money parsing, transfer validation, PIN hashing, and session timeout rules.
