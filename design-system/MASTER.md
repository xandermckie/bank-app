# X Credit Union — Design System Master

Prototype brand for a first-responder credit union pitch. Not Public Safety CU artwork.

## Product

- Name: X Credit Union
- Platform: iOS 17+, iPhone, SwiftUI
- Mode: Light and dark
- Type: Credit-union digital banking (trust, clarity, speed)

## Color tokens

Use `XCUTheme` in code. Do not put raw hex in views.

| Token | Light | Dark | Use |
| Primary navy | `#001A41` | `#7EA2D6` (on dark surfaces for text/icons that need contrast) / surfaces stay `#0B1526` | Headers, primary buttons, selected tab |
| On primary | `#FFFFFF` | `#FFFFFF` | Text on navy buttons |
| Brand red | `#B42318` | `#F97066` | Badges, DEMO strip, destructive |
| On red | `#FFFFFF` | `#1A0504` | Badge text |
| Background | `#F4F6F9` | `#070B14` | Screen canvas |
| Surface | `#FFFFFF` | `#121A2B` | Cards |
| Foreground | `#0B1524` | `#F8FAFC` | Body text (4.5:1+) |
| Muted | `#5C6B80` | `#94A3B8` | Section labels (3:1+) |
| Border | `#D7DEE8` | `#2A3548` | Dividers |
| Success | `#0E7A4A` | `#3DDC97` | Posted / paid (always with icon + text) |

## Typography

- SF Pro / system
- Body 17pt, line height ~1.5
- Section headers: 12pt semibold, tracking, uppercase
- Tabular figures for money (`monospacedDigit`)
- Dynamic Type: all text styles from `.largeTitle` through `.caption`

## Layout

- 8pt spacing scale
- Card corner radius 12
- Primary button height 52 (44pt minimum)
- Tab bar 4 items: Accounts, Transfer, Deposit, Menu
- Safe area respected; DEMO banner below status / inside login sheet

## Motion

- 180–250ms ease-out
- Honor Reduce Motion (no springs, instant opacity)

## Accessibility

- VoiceOver label on every control
- Color never the only status signal
- Focus rings / system highlight kept
- Hide-balance control must announce state

## Anti-patterns

- No emoji icons
- No NCUA / Equal Housing / EasyVest / Public Safety CU marks
- No gold/purple fintech defaults
- No hover-only actions
