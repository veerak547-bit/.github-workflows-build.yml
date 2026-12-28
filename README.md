# VK AI — Android starter

A Flutter starter for the VK AI hybrid assistant concept.

## Included
- Premium dark VK-inspired home/chat interface
- Connectivity-aware Online/Offline mode indicator
- Chat input and attachment action placeholders
- Provider interfaces for online and offline AI
- Safe fallback behavior when no provider is configured

## Important status
This is a starter source project, not a finished production AI app or installable APK.
The online provider needs your own backend endpoint and authentication.
The offline provider is an integration seam: a compatible on-device model runtime and
model file must be selected, packaged/downloaded, and tested on target Android devices.
No API keys or model weights are included.

## Run
1. Install Flutter SDK and Android Studio.
2. Extract this folder.
3. Run `flutter create .` in this directory if platform scaffolding is missing.
4. Run `flutter pub get`.
5. Run `flutter run`.

For production, put provider credentials on a secure backend; never embed secret API keys
in the Android application. Add privacy disclosures, file-size limits, malware scanning,
and permission handling before release.
