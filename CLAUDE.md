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
- Keep diffs to upstream files small so `git merge upstream/main` stays easy.
