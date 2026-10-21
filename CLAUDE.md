# NotchBox (fork of Boring Notch)

Notch dashboard + file shelf + converter for macOS. Fork of TheBoredTeam/boring.notch (remote `upstream`),
licensed GPL-3.0: keep the LICENSE and upstream copyright notices, and ship source to anyone who gets a build.
Feature roadmap: ../Dragly/SPEC.md.

## Layout
- `boringNotch/` — upstream app code (Swift 5 mode, macOS 15+, sandboxed); app target `NotchBox`.
- `DraglyKit/` — our local Swift package (Swift 6, `swift test` from that folder). Put new NotchBox code here.
  (Named after the earlier working title; renaming it means changing the package reference in the project.)

## Gotchas
- `boringNotch/` is NOT a synchronized folder: every new file there needs a project-file entry. Never edit
  `project.pbxproj` by hand; add new code to DraglyKit instead and only edit existing upstream files.
- The app is sandboxed: conversions save beside the originals only inside a folder the user granted once
  (`FolderAccess`, security-scoped bookmark); otherwise results go to temp folders and become temporary shelf items.
- Drop targets in the shelf row: SwiftUI `onDrop` and in-place AppKit views can end up beneath SwiftUI's drawing
  layers (`_NSGraphicsView`) and never receive the drag (the shelf only accepted drops at its right edge). Use
  DraglyKit's `.windowDropTarget(...)`, which puts an AppKit catcher on top of the window's content view; the
  Convert card and the shelf panel both do.
- The shelf's horizontal ScrollView content extends far past its visible bounds and covers views to its right
  for drags, which is why Convert sits left of the shelf.
- Shelf context-menu submenu items get target/action assigned automatically in `presentContextMenu`; the
  handler dispatches on `representedObject` (`OutputFormat` for conversions) before falling back to titles.
- Based on the upstream release tag v2.7.3, not `upstream/main` (main carries unreleased UI rework). Merge
  new release tags (`git merge v2.x.y`), not main. Keep diffs to upstream files small so merges stay easy.
- After switching upstream versions, clean the build (stale Sparkle precompiled modules break the build).
- The Sparkle updater is deliberately not started (`startingUpdater: false`) and the appcast keys are removed from
  Info.plist: the upstream feed would replace NotchBox with Boring Notch. Add our own feed before re-enabling it.
- App icon source: `Design/AppIcon.svg`. Render it to the sizes in `boringNotch/Assets.xcassets/AppIcon.appiconset`
  (16–1024 px); the onboarding mascot (`DraglyKit/Sources/DraglyKit/Resources/Mascot.png`) is the 512 px render.
- `mediaremote-adapter/MediaRemoteAdapterTestClient` is copied as a plain resource, so Xcode doesn't sign it. It is
  re-signed in the repo with the hardened runtime (`codesign --force --options runtime --sign - <file>`), which
  Developer ID notarization requires. Redo this whenever an upstream merge replaces the binary.
