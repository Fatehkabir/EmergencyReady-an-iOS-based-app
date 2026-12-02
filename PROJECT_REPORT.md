# EmergencyReady Project Report

**Reviewed:** 1 December 2026  
**Review scope:** The Swift source, emergency data, image sets, Xcode and Swift package settings, Firebase rules, and the project notes.  
**Code changes:** None. This file is a report only.

This report describes the project as it is in the current workspace. `AdminDashboardView.swift` already has an uncommitted local change that removes the Users section from the admin screen. I left that change as it was and describe the current screen below.

## 1. What the app does

EmergencyReady is an iPhone app that helps people prepare for emergencies and find short safety instructions. It is written in Swift and uses SwiftUI to draw its screens. Firebase provides account sign-in and online data storage. Some information, such as the checklist and the original emergency guides, is saved on the phone so it can still be read without internet.

The bundled emergency data contains **7 categories, 7 guides, and 9 safety tips**:

- Flood
- Cyclone and storm
- Fire
- Earthquake
- Lightning and thunderstorm
- Road accident
- First aid

There are 38 default checklist tasks. The app’s image library contains 7 category picture groups and 7 guide picture groups.

## 2. What a user can reach in the current app

The start screen waits briefly while Firebase restores a saved sign-in. A signed-out person sees Log In and can open Create Account. A signed-in person reaches Home.

The bottom bar currently has two tabs:

1. **Home:** emergency announcements, the Offline SOS Mesh card, a safety tip, and category cards.
2. **Guides:** the seven emergency categories. Opening one shows its preparation progress, tasks and tips, then its guide.

Home also has an account menu. It offers Log Out to everyone and the Admin Command Center to accounts whose email matches one of the three admin addresses in the code. The current admin screen has four sections: Announcements, Disasters, Prep Tasks, and Things to Do.

The source also contains a checklist screen and a profile screen, but neither is connected to the current tab bar or another screen in the current navigation. There is no working Favorites screen or Search screen in the source. No Contacts feature was found. The emergency phone-call button is also defined as a reusable component but is not used by the current screens.

## 3. How information is stored

| Information | Where it comes from or goes | What that means |
|---|---|---|
| Starting categories, guides and tips | `Resources/EmergencyData.json`, included in the app | These are available on the phone without an online request. |
| Checklist tasks and checked states | `UserDefaults` on the phone | They stay on that phone. They are not tied to a signed-in account and are not sent to Firestore. |
| Admin-added categories and tips | Phone storage; categories are also sent to Firestore | Tips are kept on the phone. Category records can be sent to the cloud. |
| User account | Firebase Authentication | Sign-in and account creation use Firebase. |
| User profile | Firestore at `users/<user id>`; some fields are also cached on the phone | The profile belongs to the Firebase account. |
| Announcements | Firestore, with a local cache | The app listens for active announcements and can show cached ones when it cannot reach Firestore. |
| SOS beacons | Nearby-device connections, phone storage, and Firestore | Nearby devices can exchange beacons directly. Firestore also copies beacons between users when internet is available. |

The SOS screen says “100% Offline.” Direct nearby-device discovery can work without internet, but the Firestore part needs internet to reach other users through the cloud. The code also creates nearby sessions with encryption turned off. A user should avoid putting private details in a beacon note.

## 4. Data types: the shapes of the app’s information

These are small Swift types that describe one record each. `Codable` lets Swift read or write the record as JSON. `Identifiable` gives a record an ID so a list can keep track of it.

### `ChecklistItem` — `Models/ChecklistItem.swift`

One supply or preparation task. It stores an ID, title, checked state, category ID, and creation time.

- `init(...)` makes a task and supplies defaults for the checked state, category, and time.
- `init(from:)` reads a saved task. If an older saved task has no category or time, it supplies a safe default.
- `defaultItems` is the list of 38 starter tasks, covering a general survival kit and the seven emergency categories.
- `CodingKeys` lists the names used when saving and loading task fields.

### `DisasterAlert` — `Models/DisasterAlert.swift`

One announcement. It stores its title, message, linked category, severity, active state, start time, expiry time, and creator.

- `isExpired` checks whether the current time is later than the expiry time.

### `EmergencyCategory` — `Models/EmergencyCategory.swift`

One emergency category. It holds the ID, display title, short description, symbol name, image name, and display color.

- `init(...)` creates a category and provides default symbol, image, and color values when they are not supplied.

### `EmergencyData` — `Models/EmergencyData.swift`

The top level of `EmergencyData.json`. It contains three lists: categories, guides, and tips. It has no extra methods.

### `EmergencyGuide` — `Models/EmergencyGuide.swift`

One detailed guide. It holds the category it belongs to, title, description, image and symbol names, numbered steps, things to do, things to avoid, and source name and link. It has no extra methods.

### `SafetyTip` — `Models/SafetyTip.swift`

One short tip, linked to a category, with its text and symbol name. It has no extra methods.

### `MeshSOSBeacon` — `Models/MeshSOSBeacon.swift`

One SOS message. It stores the sender’s name and account ID, emergency status, optional note, and time.

- `timeAgoString` turns the saved time into a short label such as “Just now,” “5m ago,” or “2h ago.”

## 5. Services: the code that handles data and actions

### `FirebaseAuthService` — `Services/FirebaseAuthService.swift`

Handles Firebase account actions and the signed-in person’s profile. Screens watch its published values so they can update when the account or status changes.

- `init()` loads cached profile details and starts a Firebase sign-in listener. On the simulator it also asks Firebase Auth to use its default Keychain group.
- `deinit` removes the listener when the service is removed.
- `isAuthenticated` says whether a Firebase user is loaded.
- `userId` returns that user’s Firebase ID, if there is one.
- `userEmail` returns the signed-in email.
- `displayName` uses the saved username, then the part of the email before `@`, then “User.”
- `isAdmin` checks whether the email matches one of three admin addresses in the source.
- `register(...)` creates a Firebase account and writes the user’s initial profile.
- `login(...)` signs in with email and password and asks for the user’s profile.
- `logout()` signs out and clears the service’s current error.
- `updateProfile(...)` saves a new username and, if supplied, a profile photo. It reports success or failure through its completion result and status values.
- `changePassword(...)` asks Firebase to replace the current user’s password and reports the result.
- `updateEmergencyNumber(...)` saves the number on the phone and to the user’s Firestore profile when signed in. No current screen calls this method.
- `saveUserProfile(...)` writes the username, emergency number, photo text, email, and creation time to Firestore and caches profile fields on the phone.
- `fetchUserProfile(...)` reads a Firestore profile, updates the local profile values, and can create a basic profile when one is missing.

### `EmergencyDataService` — `Services/EmergencyDataService.swift`

Loads the bundled JSON, keeps category, guide and tip lists for screens, and handles admin changes to categories and tips.

- `loadData()` reads and decodes `EmergencyData.json` (the text file of starting app data), applies saved category and tip changes, then starts watching Firestore categories. It sets an error message if the file is missing or cannot be read.
- `addCategory(...)` adds or replaces a category, removes its local “deleted” mark, saves it locally, and sends it to Firestore.
- `updateCategory(...)` updates a category already in the current list, saves it locally, and sends it to Firestore.
- `deleteCategory(withId:)` marks a category deleted on this phone, removes it and its related guides and tips from the current lists, saves the category and tip lists, and asks Firestore to delete the category record.
- `saveCustomCategories()` saves the current category list on the phone.
- `saveCustomTips()` saves the current tip list on the phone.
- `publishCategoryToFirestore(...)` sends a category’s fields to Firestore.
- `deleteCategoryFromFirestore(...)` asks Firestore to remove a category record.
- `startFirestoreSync()` watches Firestore category records and adds or replaces categories in the current list. Locally deleted category IDs are skipped.
- `category(withId:)` finds one category by ID.
- `guide(withId:)` finds one guide by ID.
- `color(forCategory:)` returns the category’s saved color, or the app’s orange if it cannot find the category.
- `guides(inCategory:)` returns guides linked to one category.
- `tips(inCategory:)` returns tips linked to one category.
- `addGuide(...)` adds a guide to the list held while the app is running. It is lost when the app closes.
- `updateGuide(...)` replaces a guide in that running-app list only. It is lost when the app closes.
- `deleteGuide(withId:)` removes a guide from that running-app list only. It is lost when the app closes.
- `addTip(...)` adds or replaces a tip and saves the tip list on the phone.
- `updateTip(...)` replaces a tip and saves the tip list on the phone.
- `deleteTip(withId:)` records the deleted tip ID on the phone, removes the tip, and saves the list.

The guide add, edit, and delete methods do not save changes to the phone or Firestore. The current admin screen does not provide a guide editor, so the guides people see come from the bundled JSON.

### `ChecklistService` — `Services/ChecklistService.swift`

Owns the checklist and stores it in `UserDefaults`, which is simple storage on this phone.

- `init()` immediately calls `loadItems()`.
- `loadItems()` loads saved tasks, or saves the 38 starter tasks the first time it runs.
- `toggleItem(...)` checks or unchecks a task and saves the list.
- `addItem(...)` trims the title, ignores a blank title, creates a new task, and saves it.
- `updateItem(...)` trims and changes an existing task’s title and category, then saves it.
- `deleteItem(at:)` removes tasks at the given list positions and saves the list.
- `deleteItem(withId:)` removes one task by ID and saves the list.
- `resetToDefaults()` restores the starter tasks.
- `completedCount` counts checked tasks across the whole list.
- `progressFraction` returns the share of all tasks that are checked, from 0 to 1.
- `items(forCategory:)` returns tasks for a category, or all tasks when the category is `all`.
- `completedCount(forCategory:)` counts checked tasks in one category.
- `totalCount(forCategory:)` counts all tasks in one category.
- `progressFraction(forCategory:)` returns the checked share for one category; an empty category returns 0.
- `preparationPercentage(forCategory:)` changes that share to a whole-number percentage.
- `saveItems()` encodes and saves the current task list on the phone.

The checklist is shared by accounts using the same app installation. It is not stored separately for each signed-in person.

### `DisasterAlertService` — `Services/DisasterAlertService.swift`

Reads and writes announcements in Firestore, while keeping a phone copy for offline display.

- `init()` loads cached announcements and starts listening to Firestore.
- `startListening()` listens for records marked active, converts them into `DisasterAlert` values, removes expired ones, and updates the local cache.
- `stopListening()` removes the live listener.
- `createAlert(...)` immediately adds an alert to the local list and cache, then sends it to Firestore. If that write fails, it also tries to place a copy in `mesh_beacons`.
- `updateAlert(...)` updates the local list and sends the edited fields to Firestore.
- `toggleAlertStatus(...)` changes an alert between active and paused, then updates Firestore.
- `deleteAlert(id:)` removes an alert from the local list and Firestore, and asks Firestore to remove its announcement copy from `mesh_beacons`.
- `saveToCache(...)` saves alert data and the last-sync time on the phone.
- `loadCachedAlerts()` restores unexpired cached alerts and the last-sync time.

### `MeshSOSService` — `Services/MeshSOSService.swift`

Creates, finds, stores and sends SOS beacons. It uses Apple’s nearby-device connection system and also reads and writes the Firestore `mesh_beacons` list.

- `init()` gives this phone a nearby-device name and prepares the service.
- `isMyBeacon(...)` checks whether a beacon belongs to the signed-in person, using account ID or name.
- `loadState(userId:userName:)` reads saved beacons and separates the current person’s beacon from other people’s beacons.
- `startBroadcasting(...)` creates a beacon, saves it locally, starts advertising it to nearby devices, sends it to connected peers, and publishes it to Firestore.
- `stopBroadcasting()` removes the current beacon from local storage and Firestore, and stops advertising it.
- `startScanning(...)` reads current saved beacons, starts looking for nearby devices, and starts the Firestore listener.
- `stopScanning()` stops nearby searching and the Firestore listener.
- `clearDetections()` empties the beacon list shown to the screen.
- `reset()` stops advertising and scanning and clears the current screen state. It leaves saved beacon records in storage.
- `loadPersistedBeacons()` reads the phone’s saved beacon list.
- `savePersistedBeacons(...)` writes the phone’s saved beacon list.
- `broadcastBeaconPayload(...)` sends the full beacon to connected nearby devices.
- `publishBeaconToFirestore(...)` sends a beacon record to Firestore.
- `removeBeaconFromFirestore(...)` deletes a beacon record from Firestore.
- `startFirestoreListener()` watches Firestore beacons, combines them with the phone’s saved list, then updates the screen list.
- `stopFirestoreListener()` removes that listener.

The nearby-device callbacks are methods required by Apple’s connection system:

- `advertiser(_:didReceiveInvitationFromPeer:withContext:invitationHandler:)` accepts an invitation from another nearby device.
- `advertiser(_:didNotStartAdvertisingPeer:)` reports an advertising error and turns off the advertising status.
- `browser(_:foundPeer:withDiscoveryInfo:)` turns the nearby device’s short message into a beacon, adds it to the list, and invites that device to connect.
- `browser(_:lostPeer:)` is empty; it does not remove the device’s beacon when the device goes away.
- `browser(_:didNotStartBrowsingForPeers:)` reports an error and turns off the scanning status.
- `session(_:peer:didChange:)` updates the number of connected devices and sends this phone’s current beacon when a connection is made.
- `session(_:didReceive:fromPeer:)` reads a received beacon and updates the list.
- `session(_:didReceive:withName:fromPeer:)`, `session(_:didStartReceivingResourceWithName:fromPeer:with:)`, and `session(_:didFinishReceivingResourceWithName:fromPeer:at:withError:)` are empty because the app does not send streams or files.

### `Validation` — `Services/Validation.swift`

Small checks used before sending form values to Firebase.

- `isValidEmail(...)` checks for a common email shape such as `name@example.com`.
- `isValidPhone(...)` accepts digits, spaces, dashes, brackets and `+`, and requires 3 to 15 digits.
- `cleanedPhone(...)` removes spaces and punctuation while keeping digits and `+` for a phone link.

## 6. Screens and navigation

### `EmergencyReadyApp` — `EmergencyReadyApp.swift`

- `init()` starts Firebase and turns on Firestore’s on-phone cache.
- `body` creates the shared data services, gives them to the screens, and resets the mesh service when the signed-in email changes.

### `RootView` and `AuthFlowView` — `Views/RootView.swift`

- `RootView.body` chooses the splash, sign-in flow, or main app based on splash state and the current Firebase user.
- The `onAppear` action loads the JSON and removes the splash after about 1.4 seconds.
- `AuthFlowView.body` puts `LoginView` in a navigation stack so Register can open above it.

### `MainTabView` — `Views/MainTabView.swift`

- `body` builds the Home and Guides tabs. It remembers which tab is selected so Home can take the user to Guides.

### `SplashView` — `Views/SplashView.swift`

- `body` draws the shield and app title.
- Its `onAppear` action animates the shield and text into view.

### `HomeView` — `Views/Home/HomeView.swift`

- Its private `ActiveSheet` enum names the two sheets it can open: the admin screen and the mesh screen. Its `id` gives the selected sheet a stable identity.
- `body` lays out the header, announcements, mesh card, daily tip, and category cards. It presents either the admin screen or mesh screen.
- `currentAnnouncement` chooses the newest active, unexpired announcement.
- `activeAlerts` filters out paused or expired announcements.
- `eligibleTips` uses tips for the newest announcement’s category; without an announcement, it uses all tips.
- `dailyTip` chooses a repeatable tip based on the day of the year.
- `shownTip` uses the user’s random choice if it still belongs to the allowed list; otherwise it uses the daily tip.
- `headerView` shows the greeting and account menu. Admin accounts get a link to the Admin Command Center; everyone gets Log Out.
- `regionalAlertsSection` shows active announcements or a “no active advisories” message. Selecting an alert takes the user to Guides.
- `meshBroadcastButton` opens the Offline SOS Mesh screen. The full card is tappable.
- `tipSection` displays the current tip, links to all tips, and offers a random choice.
- `categorySection` shows category cards and can switch to Guides.
- `showRandomTip()` chooses a random eligible tip and animates the change.
- `syncStatusSection` can display the last alert sync time, but it is not included in `body`, so users do not currently see it.
- A sign-out change closes any open Home sheet and the logout prompt.

### `CategoryView` — `Views/Emergency/CategoryView.swift`

- `body` shows a two-column set of category cards, or a loading, error, or empty message.
- Each card opens `GuideListView` for that category.
- Its appearance state starts a short fade-and-rise animation.

### `GuideListView` — `Views/Emergency/GuideListView.swift`

- `body` shows the category description, preparation card, combined tips, and guide list.
- `guides` returns the guides for this category.
- `prepPct` returns the category’s preparation percentage.
- `categoryItems` returns the checklist tasks for this category.
- `disasterTips` combines “things to do” from the guides and the category’s tips, removing duplicate text.
- `disasterPrepCard` shows the progress bar and lets the user check or uncheck tasks.
- `disasterTipsSection` shows the combined tips.
- `responseGuidesSection` shows guide cards or a message if no guide exists. A card opens `GuideDetailView`.

### `GuideDetailView` — `Views/Emergency/GuideDetailView.swift`

- `body` arranges the guide image, title, steps, do list, avoid list, and source.
- `accentColor` gets the guide category’s color.
- `illustration` shows the guide image, or a colored background if the image is missing.
- `stepsSection` numbers and displays each guide step.
- `bulletSection(...)` draws either a “Things to Do” or “Things to Avoid” list.
- `sourceSection` opens the source link when it is a valid web address and shows the general emergency note.

### `ChecklistView` — `Views/Checklist/ChecklistView.swift`

This screen exists in source but is not opened by the current tab bar.

- `body` shows category filters, progress, and task rows. It lets the user add a task and remove tasks with a swipe.
- `filteredItems` returns all tasks or only the selected category’s tasks.
- `currentProgressFraction`, `currentPercentage`, `currentCompletedCount`, and `currentTotalCount` calculate the values shown for the chosen filter.
- `selectedCategoryTitle` finds the label for the filter.
- Screen button actions change the category, toggle a task, or add/delete tasks through `ChecklistService`.

### `SafetyTipsView` — `Views/Tips/SafetyTipsView.swift`

- `body` shows a random tip, category filters, and tips grouped under category names.
- `visibleCategories` returns all categories or just the selected one.
- `randomTipSection` shows a chosen tip and the random-tip button.
- `filterChips` builds the “All” and per-category buttons.
- `chip(...)` draws one filter button and runs the action it receives.

### `MeshSOSView` — `Views/Components/MeshSOSView.swift`

- `body` shows how mesh works, the user’s beacon controls, and nearby beacons. On opening, it loads the user’s saved beacon and starts scanning if scanning is not already on.
- `meshExplanationCard` describes nearby-device discovery.
- `broadcastSection` lets the user select an emergency state, add a note, start a beacon, or stop an active beacon.
- `nearbyBeaconsSection` shows found beacons and their age, sender and note, or a waiting message.
- The emergency state choices are trapped, injured, stranded, needing food or water, and looking for family.

### `ProfileView` — `Views/Authentication/ProfileView.swift`

This screen exists in source but is not opened from the current screens.

- `body` displays email and username, lets the user select a profile image, and contains the password change section.
- The photo selection action loads the selected image and reduces its size before it is stored.
- `saveProfile()` sends the username and optional photo to `FirebaseAuthService.updateProfile(...)`.
- `updatePassword()` checks that the new password has at least six characters and that both entries match, then calls the auth service.

### `LoginView` and `RegisterView` — `Views/Authentication/`

- `LoginView.body` draws the login form and link to account creation. `login()` checks the email and password are present in the expected form, then calls `auth.login(...)`.
- `RegisterView.body` draws the account form and a link back to login. `register()` checks the name, email, password length and password match, then calls `auth.register(...)` with the default emergency number `999`.

## 7. Admin screen and its forms

### `AdminTab` — `Views/Components/AdminDashboardView.swift`

The four tab values are Announcements, Disasters, Prep Tasks, and Things to Do. `id` gives each tab its list identity; `iconName` chooses its symbol.

### `AdminDashboardView`

- `body` shows the admin header, four-section picker, chosen section, and forms as sheets.
- `adminHeader` shows the active email.
- `trailingActionButton` shows the matching add button for the selected section.
- `broadcastsSection` lists alerts, shows their state and expiry, and allows editing, pausing, or deleting them.
- `disastersSection` lists categories and lets the admin add, edit, or delete them.
- `prepListsSection` filters tasks by category and lets the admin add, edit or delete tasks.
- `thingsToDoSection` filters tips by category and lets the admin add, edit or delete tips.

The current working copy does not have a Users tab or users list. The Firestore rules still include an admin permission to read user profiles, but the screen that used it has been removed in the uncommitted local edit.

### `AdminTipFormView`

- `isEditing` says whether the form received an existing tip.
- `body` draws the tip text, category and symbol choices. Save adds or updates the tip; Delete removes it. When the form opens, it fills fields from the existing tip or starts with the selected category.
- Saving calls `EmergencyDataService.addTip(...)` or `updateTip(...)`.

### `AdminDisasterFormView`

- `isEditing` says whether the form is editing an existing category.
- `body` draws fields for the category ID, title and description, plus symbol and color choices. It fills the form when editing and makes an ID when adding.
- `saveDisaster()` cleans the ID and title, makes an `EmergencyCategory`, then adds or updates it. New categories are given an empty image name, so they use the image fallback unless an image is supplied elsewhere.

### `AdminPrepItemFormView`

- `isEditing` says whether a task is being edited.
- `body` draws the task title and category picker. The Save action calls `ChecklistService.updateItem(...)` or `addItem(...)`. When the form opens, it fills from the existing task or selected category.

### `AdminCreateAlertView`

- `isEditing` says whether an alert is being edited.
- `body` draws the alert title, message, category, severity, active switch, and expiry choice. Expiry can be 6 to 168 hours, in 6-hour steps. When editing, it copies the existing alert values into the form.
- `saveAlert()` creates a new alert or updates the existing one, sets the expiry time, then closes the form.

## 8. Reusable screen pieces and style helpers

### `CategoryCard` — `Views/Components/CategoryCard.swift`

- `prepPct` gets the category’s preparation percentage.
- `body` shows the category photo, title, description and progress bar.

### `GuideCard` — `Views/Components/GuideCard.swift`

- `body` shows the guide image, title and short description. It can show a heart and arrow when asked. The current guide list does not turn on the heart or save favorite state.

### `TipCard` — `Views/Components/TipCard.swift`

- `body` shows the category picture, category name and tip text.

### `IconBadge`, `DisasterCardImage`, and `TopRoundedRectangle` — `Views/Components/IconBadge.swift`

- `IconBadge.body` shows a circular asset image when it exists, otherwise a colored circle.
- `DisasterCardImage.body` shows a disaster photo or color fallback, clipped to a card shape with rounded top corners.
- `TopRoundedRectangle.path(in:)` draws that shape, rounding only the two top corners.

### `LoadingView`, `EmptyStateView`, `ErrorStateView`, and `ErrorBanner` — `Views/Components/StateViews.swift`

- `LoadingView.body` shows a spinner and message.
- `EmptyStateView.body` shows an icon, title, message, and optional action button.
- `ErrorStateView.body` reuses the empty layout to show an error and optional retry button.
- `ErrorBanner.body` draws a small red error box for forms.

### `ValidatedField` and `PasswordField` — `Views/Components/FormFields.swift`

- `ValidatedField.body` draws a titled text field, sets its keyboard style, and can show a field-level error.
- `PasswordField.body` hides the text by default and has an eye button to show or hide it. Both fields use a binding, so the parent screen owns the text value.

### `RegionalAlertBanner` — `Views/Components/RegionalAlertBanner.swift`

- `severityColor` chooses a color based on the alert level.
- `body` shows the severity, title, message, expiry time, and a button that asks its parent to open Guides.

The name contains the word “Regional,” but the alert data has no region field and the source does not read the device’s location. These are general announcements linked to an emergency category.

### `SOSButton` — `Views/Components/SOSButton.swift`

- `body` draws an emergency phone button and can optionally draw a mesh link.
- `triggerCall()` removes formatting from the phone number and tries to open the phone-call link. The current app screens do not use this component.

### `Theme`, `PrimaryButtonStyle`, and `View.cardStyle()` — `Theme.swift`

- `Theme` holds shared colors and the common card corner size.
- `Color.init(hex:)` changes a web-style color such as `#F26B21` into a screen color.
- `PrimaryButtonStyle.makeBody(...)` draws a large orange button and slightly changes its size and opacity while pressed.
- `View.cardStyle()` gives a view a white background, rounded corners and a light shadow.

## 9. Project setup files

- `EmergencyReady.xcodeproj/project.pbxproj` defines one iOS app target, uses iOS 16 as the minimum, and sets the bundle ID to `com.emergencyready.app`. The project uses Swift language mode 5.0.
- `Package.swift` lists Firebase Auth and Firestore from the Firebase iOS SDK 11.x package. It also includes the emergency JSON and asset catalog for Swift Package builds.
- `Info.plist` names the app, lists supported orientations, and gives the system text for local network and location access. The source does not contain location-reading code.
- `EmergencyReady.entitlements` and `EmergencyReadySimulator.entitlements` declare the Keychain group for phone and simulator builds.
- `GoogleService-Info.plist` in this workspace contains a Firebase app configuration. The README still calls it a stub, so that line in the README does not describe the current file.
- `Assets.xcassets` contains 14 category and guide image sets plus the app icon. `ASSET_CREDITS.md` lists sources for several category pictures and marks the cyclone and first-aid pictures as user-provided.
- `codemagic.yaml` defines a manual Mac session and a simulator build. The simulator workflow sets `CODE_SIGNING_ALLOWED=NO`. That is fine for a compile-only artifact, but it removes the simulator Keychain access setup needed for a sign-in run. The recent Keychain recurrence followed a simulator install built that way; the later manual build used signing and restored the simulator access group.
- There is no test target or test folder in the project files reviewed.

## 10. Findings and limits shown by the code

These notes describe the current files; they do not change them.

1. **Open Firestore collections:** `firestore.rules` lets anyone read and write `mesh_beacons`, `disaster_categories`, and `disaster_alerts`, even without signing in. That means another app user could change or remove those records. The `/users` records have tighter rules: a person can read and write their own record, and an admin can read the directory.
2. **Checklist is not per account:** checklist tasks are saved in shared phone storage, not under a Firebase user. Different people signing in on the same installation see the same checklist.
3. **Some screens are unreachable:** `ChecklistView` and `ProfileView` are in the source but have no link from the current app screens. The current tab bar has only Home and Guides.
4. **Favorites are not built as a user feature:** there is a Firestore rule for a favorites path and `GuideCard` can draw a heart, but there is no Favorites screen, save action or favorites service in the current Swift source.
5. **Some admin changes do not last:** guide add, update and delete methods only change the list while the app is open. The changes are lost when the app closes. There is no guide editing section in the admin screen. Categories and tips have different save behavior, described above.
6. **Paused announcements can disappear from admin list:** the service listens only for alerts whose active value is true. When one is paused, Firestore no longer returns it to that listener, so the admin list may no longer offer a way to turn that alert back on.
7. **Mesh beacons can look active after reset:** `reset()` stops nearby advertising but leaves the saved beacon record. `loadState(...)` can later mark that saved record as active even though it does not restart advertising. The Firestore listener also adds cloud beacons to local storage without removing old local records that are no longer in the cloud, so stale beacons may remain on the phone.
8. **No location-based alert selection:** the current announcement records use a disaster category but no region or user location. The “Regional” banner name and the location text in `Info.plist` do not add location filtering.
9. **Project notes are out of date:** the README says there are Checklist and Favorites tabs and claims 6 categories and 14 guides. The actual tab bar has Home and Guides, and the bundled JSON has 7 categories and 7 guides. `SETUP.md` and `VIVA_NOTES.md` also refer to favorite controls and Firestore checklist behavior that are not present in the current Swift source.

## 11. Simple glossary

- **SwiftUI:** Apple’s tools for building app screens in Swift.
- **Firebase Authentication:** The online service that creates accounts and signs people in.
- **Firestore:** Firebase’s online store for app records.
- **JSON:** A plain-text format used here to store the starting categories, guides and tips.
- **UserDefaults:** A small store on one phone for simple saved values.
- **Cached copy:** A saved recent copy that the app can show when it cannot reach the online store.
- **Image set:** One named group in the app’s image library, usually holding a category or guide picture.
- **Published value:** A value that tells SwiftUI screens to redraw when it changes.
- **Binding:** A field’s link to a value owned by its parent screen.
- **Listener:** A live connection that tells the app when online data changes.
- **Entitlement:** A permission attached to the signed app, such as access to its Keychain group.
- **Keychain:** Apple’s protected place for sign-in tokens and other private values.
- **Multipeer Connectivity:** Apple’s nearby-device feature used here to discover devices and pass SOS beacons.

## Review boundary

This was a source and project-file review. I did not edit application code, run the app, or run tests. The report is saved as `PROJECT_REPORT.md` in the project root.
