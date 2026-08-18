# X Credit Union

iOS SwiftUI prototype of a first-responder credit union app. **Not a real financial institution. Not NCUA insured. Fake data only.**

Branding is original (X Credit Union). It follows the information architecture of a typical Access Softek–style CU app without copying logos or vendor marks.

## Web preview (Windows)

There is no iOS Simulator on Windows. Open a browser preview of the same flows:

```
cd web
npm install
npm run dev
```

Then open the URL Vite prints (usually http://localhost:5173). Demo login: `arivera` / `Demo-2026`.

The real iPhone app remains `XCreditUnion.xcodeproj` on a Mac.

## Android (Windows / Samsung)

Native Jetpack Compose clone in `android/`. Same demo member and flows as iOS/web. Not a Play Store app.

1. Install [Android Studio](https://developer.android.com/studio).
2. **File → Open** → select the `android` folder (not the repo root).
3. Wait for Gradle sync. If asked, use the included Gradle wrapper (8.9).
4. **Device Manager → Create Device** — a Pixel phone is fine. Samsung skins are optional.
5. Run the `app` configuration.
6. Sign in `arivera` / `Demo-2026`. MFA code is shown on screen. Then set a 6-digit PIN.

USB Samsung: enable **Developer options** and **USB debugging**, connect the phone, accept the RSA prompt, then Run. Fingerprint/face uses Android `BiometricPrompt`. On the emulator, enroll a fingerprint under **Extended controls → Fingerprint**.

Unit tests (money parsing + transfer validation):

```
cd android
.\gradlew.bat test
```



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

Android (same money and transfer rules): from `android/`, run `.\gradlew.bat test`.
