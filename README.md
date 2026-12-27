# SwiftUI Smoke Lab

An independent, entirely synthetic SwiftUI example. It has no network client, server configuration, account, secret, external dependency, product code or business data. Only use this repository for its own sample code.

The standard `xcode-27` runner is free for public repositories. The workflow refuses to run unless the repository is public and the ref is main. It uses the stable Xcode 27.2 toolchain with SDK verification and an installed iPhone simulator. No paid runner, cache or Actions artifact storage is used. Generic outputs are published in a prerelease.

The two XCTest UI cases verify launch/increment and reset. A separate generic arm64 iphoneos build is packaged as an **unsigned** device IPA. It cannot be installed on an iPhone until properly development-signed. The simulator app is incompatible with physical iOS hardware.

Check the workflow run and prerelease for the real environment, result summary, screenshot, architecture/platform checks, and hashes. A missing or failed run is not proof of a successful build.
