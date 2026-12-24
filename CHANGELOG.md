# Changelog

## [0.13.0](https://github.com/descope/descope-flutter/compare/v0.12.0...v0.13.0) (2026-12-24)


### Features

* send authenticatorAttachment and add isExternalPasskey to AuthenticationResponse ([#244](https://github.com/descope/descope-flutter/issues/244)) ([3b6990d](https://github.com/descope/descope-flutter/commit/3b6990d6359663372c9ca3fac456aa2a5d5f5842))


### Bug Fixes

* bump native SDKs to only exchange flow bridge messages with the flow page ([#252](https://github.com/descope/descope-flutter/issues/252)) ([d79664c](https://github.com/descope/descope-flutter/commit/d79664c5255f290308d92121daec3233b6380700))

## [0.12.0](https://github.com/descope/descope-flutter/compare/v0.11.0...v0.12.0) (2026-12-06)


### Features

* expose CF-Ray as traceId on errors ([#236](https://github.com/descope/descope-flutter/issues/236)) ([b3eab66](https://github.com/descope/descope-flutter/commit/b3eab668d57520f3a4969c8423ede179b7849655))
* send x-descope-protocol-version 2 for ML-DSA session tokens ([#247](https://github.com/descope/descope-flutter/issues/247)) ([30dfed6](https://github.com/descope/descope-flutter/commit/30dfed6a478e08a46fe69c02e80bc3a6d1123c21))
* support Flutter web compiled to WASM ([#240](https://github.com/descope/descope-flutter/issues/240)) ([ca14392](https://github.com/descope/descope-flutter/commit/ca143920622e54b94e14e5360af6bd3992e07190))

## [0.11.0](https://github.com/descope/descope-flutter/compare/v0.10.1...v0.11.0) (2026-08-16)


### Features

* Add `clientInputs` to allow passing parameters into a flow ([#211](https://github.com/descope/descope-flutter/issues/211)) ([f3f8779](https://github.com/descope/descope-flutter/commit/f3f87790cb54c6e63d913f9bf22b277093b3b467))
* add Swift Package Manager support for iOS and macOS ([#224](https://github.com/descope/descope-flutter/issues/224)) ([54ee59b](https://github.com/descope/descope-flutter/commit/54ee59b44b6ffe110b00c42b087149fce2a0fbf4))
* bump native SDKs and surface externalToken from flows ([#225](https://github.com/descope/descope-flutter/issues/225)) ([006567e](https://github.com/descope/descope-flutter/commit/006567ea2680a896e25c10c6c4a6b90dbd382730))
* support authenticated flows in DescopeFlowView ([#215](https://github.com/descope/descope-flutter/issues/215)) ([320860f](https://github.com/descope/descope-flutter/commit/320860fa465f695afabbf60209eda54dfed489b1))
* surface flowOutput from flows ([#229](https://github.com/descope/descope-flutter/issues/229)) ([d77d482](https://github.com/descope/descope-flutter/commit/d77d482213b44e93b42f0b0f63b9c40a3c757084))

## [0.10.1](https://github.com/descope/descope-flutter/compare/v0.10.0...v0.10.1) (2026-04-06)


### Bug Fixes

* Web passkey compilation ([#205](https://github.com/descope/descope-flutter/issues/205)) ([28d17cc](https://github.com/descope/descope-flutter/commit/28d17cc3a46e30dfec8f396e7e9ba229cfc07a3d))

## [0.10.0](https://github.com/descope/descope-flutter/compare/v0.9.18...v0.10.0) (2026-03-24)


### Features

* Add a hosted factory to descope flow config ([#193](https://github.com/descope/descope-flutter/issues/193)) ([1f4e726](https://github.com/descope/descope-flutter/commit/1f4e726f35695599d11edd43679d99125328aec9))
* Add automatic periodic session refresh ([#197](https://github.com/descope/descope-flutter/issues/197)) ([3b12b7b](https://github.com/descope/descope-flutter/commit/3b12b7b4c2d73bb7f8e5478ed0495a63ecf89fae))


### Bug Fixes

* store web session tokens in sessionStorage instead of localStorage ([#198](https://github.com/descope/descope-flutter/issues/198)) ([b284fb7](https://github.com/descope/descope-flutter/commit/b284fb7ac994f71d66994cbb7e077c7e1375f554))

## [0.9.18](https://github.com/descope/descope-flutter/compare/v0.9.17...v0.9.18) (2026-03-01)


### Bug Fixes

* add app-token ([#185](https://github.com/descope/descope-flutter/issues/185)) ([8b94392](https://github.com/descope/descope-flutter/commit/8b94392b8892314bc92dace9667712c1f2759791))
* Document correct minimum version ([#181](https://github.com/descope/descope-flutter/issues/181)) ([39f3be3](https://github.com/descope/descope-flutter/commit/39f3be3b3893ffa8e64c566c9448b5b1bbe5ba5d))
* release-please to update in-code version ([2d29417](https://github.com/descope/descope-flutter/commit/2d29417da972073d94569fc85996f045d5bbefd0))

## [0.9.17](https://github.com/descope/descope-flutter/compare/descope-v0.9.16...descope-v0.9.17) (2026-03-01)


### Bug Fixes

* add app-token ([#185](https://github.com/descope/descope-flutter/issues/185)) ([8b94392](https://github.com/descope/descope-flutter/commit/8b94392b8892314bc92dace9667712c1f2759791))
* Document correct minimum version ([#181](https://github.com/descope/descope-flutter/issues/181)) ([39f3be3](https://github.com/descope/descope-flutter/commit/39f3be3b3893ffa8e64c566c9448b5b1bbe5ba5d))
* release-please to update in-code version ([2d29417](https://github.com/descope/descope-flutter/commit/2d29417da972073d94569fc85996f045d5bbefd0))

## [0.9.16](https://github.com/descope/descope-flutter/compare/descope-v0.9.15...descope-v0.9.16) (2026-03-01)


### Bug Fixes

* add app-token ([#185](https://github.com/descope/descope-flutter/issues/185)) ([8b94392](https://github.com/descope/descope-flutter/commit/8b94392b8892314bc92dace9667712c1f2759791))
* Document correct minimum version ([#181](https://github.com/descope/descope-flutter/issues/181)) ([39f3be3](https://github.com/descope/descope-flutter/commit/39f3be3b3893ffa8e64c566c9448b5b1bbe5ba5d))
* release-please to update in-code version ([2d29417](https://github.com/descope/descope-flutter/commit/2d29417da972073d94569fc85996f045d5bbefd0))

## 0.9.15

- Fix web component CDN URL to load browser-compatible bundle for versions >= 3.9.0
- Migrate from deprecated `package:js` to `dart:js_interop`
- Minimum Dart and Flutter versions raised to 3.3.0 and 3.19.0 respectively

## 0.9.14

- Bump Component version to 3.56.0 for Flutter web flows

## 0.9.13

- Update Descope iOS native SDK

## 0.9.12

- Stream native (iOS/Android) logs to the Flutter `DescopeLogger`
- **Breaking Change**: Renamed `DescopeLogger` properties to `level` and `unsafe`

## 0.9.11
- Support links in iOS native flows
- Support `mailto:` links everywhere

## 0.9.10
- Update Descope native SDKs

## 0.9.9

- Introducing the `DescopeFlowView` widget for seamless integration of Descope Flows in Flutter applications. Available for both Android and iOS platforms.
- `DescopeFlow` is now deprecated in favor of `DescopeFlowView`, however, it is still available for backward compatibility, and for non-mobile platforms like web.

## 0.9.8

- Support external token in `AuthenticationResponse`

## 0.9.7

- Fix user deserialization

## 0.9.6

- Add more fields to the `DescopeUser`

## 0.9.5

- Migrate Android passkey implementation to use `CredentialManager` instead of `Fido2`

## 0.9.4

- Add the ability to explicitly check if passkeys are supported on the device

## 0.9.3

- Fix issue with passkey userId encoding/decoding

## 0.9.2

- Add exception parsing from server response

## 0.9.1

- Support passkeys in Flutter Web

## 0.9.0

- New setup function for initializing the Descope SDK
- Replace password now returns a `AuthenticationResponse`
- Flutter Web support for both Session Management and Flows

## 0.8.1

- Remove OAuth `clientId` validation in iOS plugin

## 0.8.0

- Add custom attributes and multiple names to DescopeUser objects
- Add support for native Sign in with Apple/Google authentication
- Add support for authentication with Passkeys

## 0.7.2

- Fix issue with parsing cookie headers

## 0.7.1

- Add support for custom OAuth providers

## 0.7.0

- Added Magic Link support to Flows
- New `DescopeException` now thrown from all operations
- Fixed `redirectUrl` parameter
- Added Logger & Network client for easier debugging

## 0.6.0

- Beta release. 
- `README.md` updated to convey all changes.

## New Features

- The new `Descope` convenience class wraps around the `DescopeSdk` and provides easier access for most cases. Alternatively `DescopeSdk` instances can still be created. 
- Manage your session using the new `DescopeSessionManager`. Sessions are saved securely on Android and iOS.
- Authenticate using [Flows](https://app.descope.com/flows).
- Added `http.Request` authorization extensions.
- Added `createdTime` to `UserResponse`.

## Breaking Changes

- Authentication methods no longer return a session directly, but rather the new `AuthenticationResponse`. It can be converted into a `DescopeSession` by calling `DescopeSession.fromAuthenticationResponse(authResponse)`.
- `DescopeSDK` renamed to `DescopeSdk`.
- `refreshSession()`  now returns `RefreshResponse` instead of `DescopeSession`.
- `DescopeConfig` constructor changed.
- `User` renamed to `SignUpDetials`.
- `me` request now returns a `DescopeUser` instead of `MeResponse` which has been deleted.

## 0.5.1

- Fixed publish workflow

## 0.5.0

- Initial alpha release
