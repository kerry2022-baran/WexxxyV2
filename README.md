# Wexxxy
A monochrome AI chat app for iOS 12+ (iPhone 6). UIKit only, no dependencies.

## Build the IPA
1. Push this folder's contents to the root of a GitHub repo with git (web upload can skip the hidden `.github` folder).
2. Actions → build ipa → download the `Wexxxy-ipa` artifact.
3. The IPA is unsigned. Sign and install it with a tool such as Sideloadly and your Apple ID
   (a free ID expires after 7 days).

On a Mac: open `Wexxxy.xcodeproj`, choose your team under Signing, and run.
If the bundle id `com.wexxxy.app` is taken, change it.

## Using the app
Swipe right (or tap the top-left button) for chats and **ai settings**: base url, api key, model, persona.
Any OpenAI-compatible chat completions server works. Plain http is allowed for local network hosts only.
Speech recognition usually needs an internet connection on iOS 12.
