# Dragly (fork of Boring Notch)

Notch dashboard + file shelf + converter for macOS. Fork of TheBoredTeam/boring.notch (remote `upstream`),
licensed GPL-3.0: keep the LICENSE and upstream copyright notices, and ship source to anyone who gets a build.
Feature roadmap: ../Dragly/SPEC.md.

## Layout
- `boringNotch/` — upstream app code (Swift 5 mode, macOS 14+, sandboxed).
- `DraglyKit/` — our local Swift package (Swift 6, `swift test` from that folder). Put new Dragly code here.

## Gotchas
- `boringNotch/` is NOT a synchronized folder: every new file there needs a project-file entry. Never edit
  `project.pbxproj` by hand; add new code to DraglyKit instead and only edit existing upstream files.
- The app is sandboxed, so conversions write to temp folders (`ShelfConversion.convertToTemporaryFolders`) and
  results come back as temporary shelf items, never beside the originals.
- Shelf context-menu submenu items get target/action assigned automatically in `presentContextMenu`; the
  handler dispatches on `representedObject` (`OutputFormat` for conversions) before falling back to titles.
- Based on the upstream release tag v2.7.3, not `upstream/main` (main carries unreleased UI rework). Merge
  new release tags (`git merge v2.x.y`), not main. Keep diffs to upstream files small so merges stay easy.
- After switching upstream versions, clean the build (stale Sparkle precompiled modules break the build).
