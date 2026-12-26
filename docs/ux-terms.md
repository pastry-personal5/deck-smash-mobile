# UX terms

Status: Done

The one name for each thing in Deck Smash. Used in the app, the [UX design](ux-design.md) and the [messages](ux/messages.md). Written 2026-12-25.

## Rules

- **One thing, one name.** If a word is missing here, add it before using it.
- **A menu item, a row that opens a screen, and that screen's title are the same.** Only Home differs: its title is the app's name.
- **Title Case** for screens, menu items and buttons: Manage Decks, Study Now. **Sentence case** for everything else: New cards a day.
- **"Avoid" is for the app's text and the UX pages.** Code and architecture keep [their own names](#names-in-the-code).

## Screens

| Term | Meaning | Avoid |
|---|---|---|
| **Home** | The list of decks, with their numbers | Library |
| **Ready** | The step between choosing a deck and studying it | Overview, start screen |
| **Study** | One card at a time: question, answer, grade | Review screen, session |
| **Done screen** | What Study shows when the deck has nothing left today | Summary, results |
| **Deleted screen** | What Study or Ready shows when the deck was deleted on another device | Error screen |
| **Today** | Totals for all decks together, and the state of sync | Info, statistics |
| **Manage Decks** | Where decks are looked up and deleted | Decks, library |
| **Deck Details** | One deck: its cards, file and Delete Deck | Deck info |
| **Import** | Where deck files are chosen | Add, load |
| **Import preview** | The second step of Import: what the files hold, before anything is saved | Import summary |
| **Problems** | What in the decks cannot be shown or played, and that the app is about to stop opening | Errors, warnings, issues |
| **Appearance** | Light or dark mode, and the text size of answers | Display, theme |
| **Settings** | The list of New Cards, Appearance, Sound, Reminder, Sync and About | Preferences, options |

## Parts of a screen

| Term | Meaning | Avoid |
|---|---|---|
| **Side menu** | The menu that slides in from the left, over the whole screen | Sidebar, drawer. On iPad, "sidebar" could also mean the list |
| **Menu button** | The picture of three lines, the top one tilted, that opens the side menu | Hamburger |
| **Close button** | The X that closes the side menu, in the place of the Menu button | Back |
| **Back** | The arrow at the top left that returns to the screen before | Close |
| **Problems button** | The warning triangle to the left of the Settings button. A red dot marks it when Problems lists something | |
| **Settings button** | The gear at the bottom right of the side menu | Corner strip |
| **Wide window** | A window with room for the list beside the card. [How wide](phase-1/milestone-13-ipad-layout-architecture.md#sizes) | Landscape, full screen |
| **Narrow window** | Any other window: always on iPhone, and on iPad when the window is made small | Compact, portrait |
| **List** | In a wide window, Home beside the card | Sidebar |
| **List button** | The picture of a window with a column, at the top left of the right side. Hides the list and shows it again | Sidebar button |
| **Notice** | A message at the top of Home. It goes away when its cause does | Banner, warning |
| **Alert** | An iOS alert. Only for deleting and for a failure to save | Popup, dialog |
| **Card warning** | The line above a card that says what is missing or not shown | Notice, error |

## Decks and cards

| Term | Meaning | Avoid |
|---|---|---|
| **Deck** | A named set of cards. The name identifies it | Collection |
| **Deck file** | An `.apkg` or `.colpkg` file. It can hold several decks | Package |
| **Card** | One question and its answer | |
| **Note** | Anki's word for the content that one or more cards are made from. Shown only in the question about a renamed deck | Entry, record |
| **Question**, **answer** | The two sides of a card | Front, back |
| **Direction** | English to Korean, or Korean to English. Each is a deck of its own | Side |
| **Other direction** | The same word in the opposite deck. Both are kept on different days | Sibling, reverse |
| **Sound** | What a card plays | Audio |
| **Clip** | One recording. A card's sound can have several | Track, file |
| **Other apps' sound** | Music, podcasts and anything else another app plays | Background sound, which is close to the name of an iOS feature |
| **Background Sounds** | Only the iOS feature with that name, such as rain | |
| **Talk** | Podcasts, audiobooks and other speech from another app | Spoken audio |
| **Lower** | Make other apps' sound quieter | Duck, mute |
| **Play button** | The button inside a card that plays one clip | Replay button |

## The three numbers

Always these names, in this order.

| Term | Meaning | Avoid |
|---|---|---|
| **New** | Cards never graded, up to what is left of the daily limit | Unseen |
| **Learning** | Cards in short steps of minutes, after a first grade other than Easy, or after Again. Anki's relearning cards count here too | Learn, relearning |
| **Due** | Learned cards whose due date is today or earlier | Review, reviews, To Review |

## Studying

| Term | Meaning | Avoid |
|---|---|---|
| **Study** (verb) | Go through the cards of one deck | Review, practise |
| **Grade** | Again, Hard, Good or Easy; also the act of choosing one | Rating, answer, score |
| **Studied** | Graded at least once in the time named. "62 cards studied" means 62 different cards | Reviewed |
| **Started** | Graded at least once ever. The opposite of new | Seen, learned |
| **Progress** | All grades, and everything calculated from them | History, statistics |
| **Due date** | The day a card comes back | Interval, next review |
| **Today** | The study day, from 04:00 to 04:00. Also the name of a screen | |
| **Done for today** | A deck whose three numbers are all 0 | Finished, complete |
| **Daily limit** | How many new cards may start in a day, per deck or for all decks together. The number is called "New cards a day" | Quota |
| **Open card** | The card on screen, or the one the Study item returns to | Current card |

## Importing and deleting

| Term | Meaning | Avoid |
|---|---|---|
| **Import** (verb) | Add the decks of a deck file, or update them | Add, load, install |
| **Refused** | A deck file that cannot be imported, with a reason | Failed, invalid |
| **Renamed deck** | A deck that came back under a new name. The user confirms it with Same Deck | Moved, duplicate |
| **Select** | Mark decks in Manage Decks to delete them together | Mark, tick |
| **Delete** | Take a deck off all devices. Progress is kept | Remove, archive |

## Sync

| Term | Meaning | Avoid |
|---|---|---|
| **Sync folder** | The folder in iCloud Drive that the user picks on each device | Folder alone on a button, iCloud folder |
| **Sync** | Exchange decks and progress through the sync folder | Backup, upload |
| **Waiting** | iCloud has not delivered a file yet | On the way, pending, missing |
| **Files not ready** | Deck files that are waiting, damaged in the sync folder, missing on this device or too large for its free space | Failed files |
| **Stopped** | The app can no longer open the sync folder | Error, disconnected |
| **Not set up** | No sync folder has been picked | Off |
| **This iPhone**, **this iPad** | The device in the user's hand. In the app's text, never "this device" | Phone |
| **Another device** | Any other iPhone or iPad with the same sync folder | Other phone |

## The rest

| Term | Meaning | Avoid |
|---|---|---|
| **Reminder** | The daily notification to study. The switch is called "Daily reminder" | Alarm |
| **Stops opening** | What happens when the weekly install ends. About shows the day and time as "Works until" | Expires, in the app's text |
| **Start Fresh** | Begin again with an empty app after its data was damaged. The damaged data is kept | Reset, erase |
| **Ask AI** | The menu of templates on the answer and the Settings screen for word fields | AI button, prompt buttons |
| **Kind of note** | The group of notes that share a set of fields | Note type in the app |
| **Template** | One AI app and one prompt text. Not Anki's card template, which the app's text never mentions | Prompt alone |
| **User** | Anyone who uses the app. Only in documents; the app says "you" | |
| **Owner** | The person who decides about Deck Smash, and whose 20 decks were measured. Only in documents | |

## Names in the code

These differ on purpose. Do not rename them to match.

| In the app | In the [architecture](software-architecture.md) |
|---|---|
| Deck file | Package, `PackageLibrary` |
| Delete | `RemoveDeck`, and the log entry `remove` |
| Grade | A `review` entry, with a `rating` from 1 to 4 |
| Other direction | One kind of sibling. Cards of the same note are siblings too |
| Learning | Learning; in FSRS, also relearning |
| Due | In review, and due |
| Daily limit | `newCardsPerDay`, and `newCardsLimit` for what it counts |
| Other apps' sound | `otherSound` |
| Template | `PromptTemplate` |
| Home, Manage Decks and Today | `BrowseLibrary` |
