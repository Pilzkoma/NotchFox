# NotchFox (fork of Boring Notch)

Notch dashboard + file shelf + converter for macOS. Fork of TheBoredTeam/boring.notch (remote `upstream`),
licensed GPL-3.0: keep the LICENSE and upstream copyright notices, and ship source to anyone who gets a build.
Feature roadmap: ../Dragly/SPEC.md.

## Layout
- `boringNotch/` — upstream app code (Swift 5 mode, macOS 15+, sandboxed); app target `NotchFox` (renamed from NotchBox in Xcode).
- `DraglyKit/` — our local Swift package (Swift 6, `swift test` from that folder). Put new NotchFox code here.
  (Named after the earlier working title; renaming it means changing the package reference in the project.)

## Gotchas
- `boringNotch/` is NOT a synchronized folder: every new file there needs a project-file entry. Never edit
  `project.pbxproj` by hand; add new code to DraglyKit instead and only edit existing upstream files.
- The app is sandboxed: conversions save beside the originals only inside a folder the user granted once
  (`FolderAccess`, security-scoped bookmark); otherwise results go to temp folders and become temporary shelf items.
- Drop targets in the notch window: SwiftUI `onDrop` and in-place AppKit views can end up beneath SwiftUI's drawing
  layers and never receive the drag. Use DraglyKit's `.windowDropTarget(...)`: one `WindowDropRouter` per window sits
  in the window frame above the hosting view (SwiftUI doesn't support foreign subviews inside it; doing that broke
  drops after display changes) and picks the target under the pointer at drag time. Logs: category `WindowDropRouter`.
- `onUpdate` of a drop target runs for every mouse move: publish to the view model only on change, or the whole notch
  redraws. Take `types: .shelfDrop` for targets that accept anything; it includes file promises (Mail, Photos), which
  are written to our temporary folder and become temporary shelf items.
- Shelf items whose disk isn't mounted stay (`OfflineVolume`); only files that are really gone are dropped.
- The Now Playing adapter (perl) runs through DraglyKit's `LineProcess`. It ends when `NowPlayingController` is released,
  so never capture the controller strongly in its callbacks. Updates are diffs: a missing key means "unchanged",
  an explicit null means "gone".
- The shelf's horizontal ScrollView content extends far past its visible bounds and covers views to its right
  for drags, which is why Convert sits left of the shelf.
- Shelf context-menu submenu items get target/action assigned automatically in `presentContextMenu`; the
  handler dispatches on `representedObject` (`OutputFormat` for conversions) before falling back to titles.
- Based on the upstream release tag v2.7.3, not `upstream/main` (main carries unreleased UI rework). Merge
  new release tags (`git merge v2.x.y`), not main. Keep diffs to upstream files small so merges stay easy.
- After switching upstream versions, clean the build (stale Sparkle precompiled modules break the build).
- The Sparkle updater stays off (`startingUpdater: false`) until our own EdDSA key exists: then set `SUFeedURL`
  (our `updater/appcast.xml` on main) and `SUPublicEDKey` in Info.plist and start it. Never point it at the upstream
  feed, which would replace NotchFox with Boring Notch. Release steps: docs/DISTRIBUTION.md.
- The XPC helper's bundle id is `com.lasse.notchfox.XPCHelper` (set on the BoringNotchXPCHelper target in Xcode) and
  must equal the service name in `XPCHelperClient.swift`. Upstream's `theboringteam…` id belongs to their team:
  automatic signing fails with "Communication with Apple failed" if it is used.
- App icon source: `Design/AppIcon.svg`. Render it to the sizes in `boringNotch/Assets.xcassets/AppIcon.appiconset`
  (16–1024 px); the onboarding mascot (`DraglyKit/Sources/DraglyKit/Resources/Mascot.png`) is the 512 px render.
- `mediaremote-adapter/MediaRemoteAdapterTestClient` is copied as a plain resource, so Xcode doesn't sign it. It is
  re-signed in the repo with the hardened runtime (`codesign --force --options runtime --sign - <file>`), which
  Developer ID notarization requires. Redo this whenever an upstream merge replaces the binary.
