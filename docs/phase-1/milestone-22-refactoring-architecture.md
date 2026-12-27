# P1-M22 architecture: Refactoring

Status: Done

Keep the changes in the app layer. Reuse existing models and leave persisted data and package APIs intact.

## Parts

- A deck package picker modifier owns the allowed extensions, multiselection and result handling. Each view still decides when to present it.
- The common Sync status text has one implementation. Today still shows one line and Sync still shows its full set.
- Study keeps one cached startup task. A separate method initializes the page and attaches weak page callbacks.
