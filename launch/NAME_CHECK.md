# Name check: Habitgrid and alternatives

Checked 21 Nov 2026 by web search (App Store and Google Play pages that search engines index).

Limits of this check:
- Web search does not cover every store listing. Before you commit, search each name inside the App Store app and the Play Store app yourself, in India and the US.
- This is **not** a trademark search. Before printing anything, search the name in the Indian Trade Marks registry (ipindiaservices.gov.in), USPTO, and EUIPO, class 9 (software).
- Domain names and social handles were **not** checked.

---

## 1. "Habitgrid": crowded, not recommended

The name and close variants are already taken by several live habit-tracker apps, all doing the same thing (grid or heatmap habit tracking):

| Existing app | Store | Notes |
|---|---|---|
| **HabitGrid - Daily Goal planner** / "Goal tracker: HabitGrid" (LEAP STUDIO) | App Store (id6471393755) | Same name, same category. Widgets, reminders, streaks, iCloud sync. Free with IAP. |
| **HabitGrids: Habit Tracker** | App Store (id6447490130) | Name differs by one letter. |
| **Habit Grid: Streak Tracker** | App Store (id6792360710) | Free tier has 1 habit; IAP. |
| **Habit Tracker Grid** | App Store (id6661028276) | Was listed in "Best new apps" by App Store editors. |
| **Grid - Habit Tracker** | App Store (id6759090035) | Free, offline, no sign-up, which is almost our exact pitch. |
| **GridHabits: Habit Tracker** | App Store (id6765897829) | |
| **HabitGrid** web app (habitgrid.io) | Product Hunt | The .io domain is taken. |
| teooliver/habit-grid, nagaoo0/habitgrid | GitHub | Open-source GitHub-style habit grids. |

No Google Play listing named exactly "Habitgrid" turned up in search. **Not verified:** search the Play Store app directly. Even if Play is clear, iOS users searching "habitgrid" would land on a competitor first. The name also gives us no trademark protection, and the store may reject it as confusingly similar.

## 2. Alternatives checked

All four are 9 characters or fewer, so the title templates in STORE_LISTING.md fit without changes ("<Name>: Habit Tracker" is 24 characters or fewer).

| Name | Idea | Search result | Verdict |
|---|---|---|---|
| **Streakmap** | Streak + heatmap, which describes the core feature exactly | No app named "Streakmap" found on the App Store or Play. Nearby: "Streakly" (iOS and Play), "Streaks" (Crunchy Bagel), "StreakSphere" (Play, a social app). | **Recommended.** Clear in search; the name itself contains the keyword "streak"; easy to say. Main risk: "Streaks"-family names are a crowded space. |
| **Daymosaic** | Every day becomes a tile in a mosaic | No app found. Nearby: "Mood Mosaic" (Google Sites mood tracker), "Mosaic Journal", "Mini Mosaics" (puzzle game). | **Strong backup.** Most distinctive and the easiest to protect as a trademark. Weaker for keywords. |
| **Inkstreak** | Like inking a box on a paper habit tracker | No app found on either store. | Good. Clear, but "ink" suggests journaling or tattoos more than habits. |
| **Tessly** | From *tessera* (a mosaic tile) | No app found (searched "Tessly" with habit). | OK. Short and brandable, but the meaning is not obvious. Check for similar names such as "Tesla" and "Tessl". |

Rejected during the search:
- **Habitile**: "Habitiles" already exists on iOS, a habit tracker with tiles and a calendar.
- **Tallyday**: "Tallyday • Milestone Tracker" already exists on iOS.
- **Dotwise**: a "Dotwise" puzzle game exists on Google Play.

## 3. Recommendation

1. **Rename before launch, while it is still cheap.** Use **Streakmap** as the brand, with store title **"Streakmap: Habit Tracker"** (24 characters). Use **Daymosaic** if Streakmap fails the trademark or in-store check.
2. Keep "Habitgrid" only as an internal or code name if you like. The Android `applicationId` / iOS bundle ID (`com.swalih60.habitgrid`) never appears to users, so it does not need to change. **Lock the bundle ID before the first upload**, though, because it can never change after that.
3. If you rename: change `AppConfig.appName` in `lib/config.dart` and the display names (left to the Flutter developer; this kit did not touch them), then find/replace "Habitgrid" in `launch/` and `docs/`. All store copy was written so that a 9-letter name drops in without breaking any character limit.
4. Before deciding, do the checks this search could not: in-store search on both stores, a trademark search, a `.app` or `.in` domain, and an Instagram/X handle.

Sources: apps.apple.com listings id6471393755, id6447490130, id6792360710, id6661028276, id6759090035, id6765897829, id1670423941 (Habitiles), id6767770871 (Tallyday); play.google.com com.echochain (Dotwise), com.streaksphere, com.streaklyapp.streakly; producthunt.com/products/habitgrid; github.com/teooliver/habit-grid.
