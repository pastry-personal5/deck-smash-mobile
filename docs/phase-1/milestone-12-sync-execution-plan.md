# P1-M12 execution plan: Sync

Status: Done

The order of work for sync, and how each step is checked. The goal and the checklist are in the [overview](milestone-12-sync-overview.md), the parts in the [architecture](milestone-12-sync-architecture.md).

## Approach

The package comes first and is finished without the app, because two libraries and a temporary folder can test all of it on a Mac. Tests come before code in steps 1 to 6. Each step is one commit and leaves the app working.

## Order of work

1. **Database**, in `InfrastructureTests`, `StoreTests`: the migration, `install`, `log_file`, `published`, and version 3. Test a database made by the present app: every entry is still there and unpublished. Test that a rebuild keeps the install ID and the bookmark.
2. **`PickedFolder`**, in a new suite `PickedFolderTests`: list, read, replace, add and delete; `log 2`; unrelated files; a renamed, trashed and deleted folder.
3. **Entries**, in a new suite `SyncEntriesTests` in `ApplicationTests`: steps 1 to 4 of a sync, picking a folder, and the install ID. Give `TestLibrary` a way to share a folder with another one.
4. **Deck files**, in a new suite `SyncPackagesTests`: steps 5 to 7, with files that are waiting, damaged or too large for the space left.
5. **"Two devices agree"**, in a new suite `TwoDevicesTests`: both study offline, import, rename, replace a deck and change a setting, then sync in turns until nothing changes. Compare their `snapshot()`. Repeat with several seeds, as in `AnyOrderTests`, and with a sync that is stopped after each step.
6. **`SyncModel`, `StudySession` and `Words`**, in `AppTests` and `ApplicationTests`: when sync starts, a request during a sync, the repeat while waiting, each status line and notice, and a deck that is gone.
7. **The screens:** Settings, Sync, the explaining sheet with the folder picker, and Home. Review them in the simulator in light mode, dark mode and at the largest text size.
8. **The owner's iPhone**, after `make install`. [Exempt](phase-1.md#exempt) since 2026-12-26 and not done. If sync misbehaves on the iPhone, start here:
   - Pick a new folder in iCloud Drive. The Mac shows the log and the deck files.
   - Grade some cards and leave the app at once. The grades reach the folder.
   - Restart the iPhone and sync again.
   - In Files, choose Remove Download for this install's log file, then grade a card and sync. The file on the Mac still has the earlier lines, and the new one.
   - Choose Remove Download for a deck file too, turn on airplane mode, then sync. The sync must end and not hang: listing the folder may wait for downloads. If it hangs, look at `.immediatelyAvailableMetadataOnly` in `PickedFolder.files`, and check that the listing is still complete with it.
   - Move the folder to Recently Deleted, then put it back. See whether iOS lets the app notice.
   - Pick a folder under "On My iPhone". See whether the app can tell that it is not in iCloud Drive.
9. **Finish:** the docs below, the README, and `make check`.

Before the first `make install` with this version, copy the owner's iPhone data to the Mac. The migration changes the only database with real progress.

## Docs to change

- [Data and sync](../architecture/data-and-sync.md): the tables, how folders are searched, the trash, and the known limit.
- [Software architecture](../software-architecture.md): what exists now, sync after an import, and new parts.
- [UX design](../ux-design.md) and [Messages](../ux/messages.md): the accepted proposals, and check 5 of the UX design with its result.
- [iCloud research](../research/icloud-sync.md): the results from the iPhone.
- [Research items](../research/research-items.md#decided-by-the-owner): what the owner decided.
- [Phase 1](phase-1.md), the README, and the [changelog](changelog.md) if the work departs from this plan.

## Easy to get wrong

- **A last line without a line break,** left by a half-written file. Adding to it would break two entries.
- **Lines of a newer app** in this install's own file. They are copied as text, never written again from parsed values.
- **The month of a log file** is the UTC month of the entry, not of the sync or of local time.
- **Another device's entries** are published already. Writing them to this install's file would double the folder.
- **An `import` entry that arrives before its deck file,** or after it. Neither may delete the file.
- **A file removed here and imported again on the other device** at the same time. The later import wins, and a device that still has the file must copy it out again.
- **Two packages that wait for each other's replacement** must not keep a sync running forever.
- **Leaving the app during an import preview** must not close the preview when sync ends.
