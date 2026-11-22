# Store listing: Streakmap (Play Store + App Store)

> Working name "Streakmap". See NAME_CHECK.md: the name is crowded on iOS, and **Streakmap** is the recommended rename. Every title, subtitle and name slot below is written so that any 9-letter name (Streakmap, Daymosaic, Inkstreak) can replace "Streakmap" without breaking a character limit. Character counts were measured with a script (Python `len`) on the exact text in the code blocks.

---

## 1. Keyword research and reasoning

**Method and caveat.** We have no paid ASO tool (AppTweak / Appfigures / Sensor Tower), so the search volumes below are **not measured**. The keyword choices come from (a) the titles and subtitles of the top-ranking competitors seen during research (HabitKit, Habitify, Streaks, Streakly, "Habit Tracker Grid", HabitGrid and others, almost all of which lead with "Habit Tracker"), and (b) features we actually have that competitors under-serve. **After launch, check them**: use Apple Search Ads → Keyword Planner (shows a popularity score, free with an account) and Play Console → Grow → Store performance → Store listing acquisition → search terms.

| Tier | Terms | Why |
|---|---|---|
| Head (must have) | habit tracker, habit, tracker | This is the category's main search term. Every top competitor's title contains it. It goes in the title on both stores. |
| Core secondary | streak(s), goal(s), daily routine, habit calendar | These describe the core loop. "Streaks" is also a competitor brand, but the generic word is fine to use. |
| Differentiators (long-tail, lower competition) | offline habit tracker, private / no account habit tracker, habit heatmap, habit tracker no ads | This is our real point of difference. Privacy-minded users search for these, and the big VC-funded apps (cloud sync, accounts) can't credibly claim them. |
| Feature long-tail | water tracker / drink water reminder, habit reminder, daily checklist, counter (8 glasses), habit stats / chart, routine planner | Daily targets and reminders are features we really have. Water-intake searches are very common, and our "8 glasses" target covers that use case. |
| Avoid | "Atomic Habits", "GitHub", "#1", "best", "free" in the title, competitor names | Third-party trademarks and promotional terms in metadata are rejected under App Store guideline 2.3.7 and the Play metadata policy. We say "contribution-style heatmap" rather than "GitHub-style" in store copy (GitHub-style is fine on our own website). |

**How each store indexes**
- **App Store** indexes the app name (30), subtitle (30) and keyword field (100). Words are counted once, so **never repeat** a word from the name or subtitle in the keyword field. Separate keywords with commas and **no spaces**. Singular forms are generally enough. The description is **not** indexed for search.
- **Google Play** has no keyword field. It indexes the title, short description and **full description**. Use the main phrases naturally (we use "habit tracker" about 4 times in the full description) and avoid stuffing, which the metadata policy penalises.

---

## 2. Apple App Store

**App name (30 max)**: 24 characters
```
Streakmap: Habit Tracker
```

**Subtitle (30 max)**: 30 characters
```
Streaks, Goals & Daily Routine
```

**Keyword field (100 max)**: 99 characters. Has no spaces and repeats no word from the name or subtitle.
```
heatmap,offline,private,planner,reminder,checklist,water,counter,calendar,chart,progress,discipline
```

**Promotional text (170 max, can be changed without review)**: 129 characters
```
See your consistency at a glance. Build habits on a colourful heatmap: no account, no ads, and your data never leaves your phone.
```

**Description (4000 max)**: 2,207 characters. Not indexed for search, so it is written for conversion.
```
Streakmap turns every habit into a colourful grid of days, so you can see your consistency at a glance and keep the chain going.

No account. No ads. No tracking. Everything you log stays on your iPhone.

WHY HABITGRID
• Contribution-style heatmap for every habit: one square per day, deeper colour when you hit your goal
• Streaks: current and best streak for each habit
• Daily targets: track things you count, like 8 glasses of water, 10 pages or 3 sets
• Flexible schedules: every day, or only the weekdays you choose
• Reminders: local notifications at the times you pick
• Stats: completion rates and trends over time
• Private by design: your habits are saved in a file on your device, not on our servers. We have no servers for your data.
• Your data, your file: export a JSON backup any time and import it on a new phone

BUILT FOR
Drinking more water, reading daily, workouts, meditation, journaling, studying, waking up early, quitting a bad habit, or any daily routine you want to stick to.

HABITGRID PRO
The free version lets you track up to 3 habits with heatmaps, streaks, targets, schedules and reminders. Upgrade to Streakmap Pro to unlock:
• Unlimited habits
• Advanced stats
• Extra themes and colours
• Archive habits without losing their history

Pro is available as a yearly subscription (with a 7-day free trial), a monthly subscription, or a one-time lifetime purchase.

SUBSCRIPTION INFORMATION
• Payment is charged to your Apple Account when you confirm the purchase (or when the free trial ends).
• Subscriptions renew automatically unless cancelled at least 24 hours before the end of the current period. Your account is charged for renewal within 24 hours before the end of the current period.
• You can manage or cancel your subscription in your Apple Account settings at any time.
• Any unused portion of a free trial is forfeited when you purchase a subscription.
• Lifetime is a one-time purchase and does not renew.

Privacy Policy: https://swalih60.github.io/Habitgrid/privacy.html
Terms of Use: https://swalih60.github.io/Habitgrid/terms.html
Apple Standard EULA: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

Questions or ideas? support@EXAMPLE.com
```

**Other App Store fields**
- Primary category: **Health & Fitness**. Secondary: **Productivity**. Most top habit trackers sit in Health & Fitness, which has less competition than Productivity for "habit" terms. (Reasoning only, not measured.)
- Age rating: answer "None" to every content question, which should give 4+.
- Support URL: `https://swalih60.github.io/Habitgrid/` (docs/index.html). Marketing URL: same.
- Privacy Policy URL: `https://swalih60.github.io/Habitgrid/privacy.html`
- License Agreement: keep Apple's **Standard EULA** (the default). Terms are linked in the description, as App Review expects for subscription apps (guideline 3.1.2).

---

## 3. Google Play

**App name (30 max)**: 24 characters
```
Streakmap: Habit Tracker
```

**Short description (80 max)**: 79 characters
```
Habit tracker with streaks & a heatmap. Offline and private: no account, no ads
```

**Full description (4000 max)**: 2,384 characters
```
Streakmap is a simple, private habit tracker that turns every habit into a colourful heatmap of days. One glance tells you how consistent you've been, and the streak counter keeps you motivated to not break the chain.

No sign-up, no ads, no tracking. Your habits are stored on your phone and never uploaded to us.

★ HEATMAP FOR EVERY HABIT
A contribution-style grid shows each day as a square. The more you complete, the deeper the colour. It's the most satisfying way to see progress over weeks and months.

★ STREAKS THAT MOTIVATE
See your current streak and your best streak for every habit. Build momentum one day at a time.

★ DAILY TARGETS
Not every habit is yes or no. Set a daily target and tap to count up: 8 glasses of water, 20 push-ups, 10 pages read, 2 hours of study.

★ YOUR SCHEDULE
Some habits are daily, some are only Monday, Wednesday and Friday. Pick the weekdays for each habit and your streaks respect your schedule.

★ REMINDERS
Gentle local reminders at the times you choose, so you never forget to log.

★ STATS
Completion rates and trends for each habit help you understand what's working.

★ PRIVATE AND OFFLINE BY DESIGN
• Works fully offline
• No account, no email, no login
• No ads and no analytics SDKs
• Your data stays in a file on your device
• Export a JSON backup any time and import it on a new phone

GREAT FOR
Drink water, read every day, workout, walk 10,000 steps, meditate, journal, study, sleep early, no sugar, quit smoking, learn a language, or any routine you want to make stick. A habit tracker, streak tracker, routine planner and daily checklist in one.

HABITGRID PRO
The free version includes up to 3 habits with all the core features: heatmaps, streaks, targets, schedules and reminders. Streakmap Pro unlocks:
• Unlimited habits
• Advanced stats
• Themes and extra colours
• Archive for finished habits, with their history kept

Choose a yearly plan with a 7-day free trial, a monthly plan, or a one-time lifetime purchase. Subscriptions renew automatically until cancelled. You can cancel any time in Google Play → Payments & subscriptions. Cancel before the trial ends and you won't be charged.

Privacy Policy: https://swalih60.github.io/Habitgrid/privacy.html
Terms of Use: https://swalih60.github.io/Habitgrid/terms.html

Feedback and support: support@EXAMPLE.com

Start your first habit today, and watch your grid fill up.
```

**Other Play fields**
- Category: **Health & Fitness** (alternative: Productivity). Tags: Habit tracker, Productivity, Self-improvement (choose from Play's tag list).
- Contains ads: **No**. In-app purchases: **Yes**.
- Contact email: support@EXAMPLE.com (placeholder; Play shows it publicly). Website: `https://swalih60.github.io/Habitgrid/`.
- Feature graphic 1024×500: the heatmap grid with the app name; no device frame needed.
- Play policy: no "best / #1 / free" or emoji-heavy text in the title; no ranking or price claims in the icon or feature graphic.

---

## 4. Screenshot captions plan (6 screens, same order on both stores)

Captions use a big first line (5 words or fewer) and a small second line. Show real-looking sample habits with no personal names. Required sizes: iOS 6.9" (1320×2868 or 1290×2796); add 13" iPad only if the app supports iPad. Play: phone screenshots 1080×1920 or larger, 9:16. *(Verify the current required iOS sizes in App Store Connect when uploading.)*

| # | Screen shown | Headline | Sub-line | Keyword it reinforces |
|---|---|---|---|---|
| 1 | Home: list of habits, each with a mini heatmap | **See every habit at a glance** | One square per day. Watch your grid fill up. | habit tracker, heatmap |
| 2 | Habit detail: full-year heatmap + current/best streak | **Don't break the streak** | Current and best streaks for every habit | streaks |
| 3 | Counter habit: "Water 5/8 glasses" with tap-to-add | **Count what matters** | Daily targets: 8 glasses, 10 pages, 20 push-ups | water, counter, goals |
| 4 | Edit habit: weekday picker + reminder time | **Your schedule, your reminders** | Pick the days. Get a nudge at the right time. | reminder, routine, planner |
| 5 | Stats screen (Pro): completion %, trends | **Know what's working** | Completion rates and trends over time | stats, progress, chart |
| 6 | Settings/backup screen or a lock graphic | **100% private. No account.** | No ads. No tracking. Data stays on your phone. Export a backup any time. | offline, private |

Tip: test screenshot 6 (privacy) as screenshot 2 using Play "Store listing experiments" after launch. For privacy-minded users it may be the deciding feature.

---

## 5. Pricing

### Competitor prices found (21 Nov 2026)

| App | Monthly | Yearly | Lifetime | Source / confidence |
|---|---|---|---|---|
| **HabitKit** (Sebastian Röhl), US | $1.99 | $11.99 | $29.99 | US App Store IAP list. It also shows $0.99/$4.99 monthly, $5.99/$24.99 yearly, $14.99 lifetime and $59.99 tiers, which are probably legacy, intro or experiment prices. **The main tier is inferred, not certain.** |
| **HabitKit**, India | ₹199 | ₹1,199 | ₹2,999 | IN App Store IAP list (it also shows ₹89/₹499 monthly, ₹519/₹2,499 yearly, ₹1,499 lifetime). Same caveat. |
| **Habitify** (Pro), US | $7.49 | $39.99 | $89.99 | US App Store listing; Habitify help centre confirms Lifetime ≈ $90 since Aug 2025. Moved to Plus/Pro tiers in Apr 2026; a cheaper "Plus" plan exists (around $2.49/mo per Toolradar; unverified). |
| **Habitify**, India | | | | **Not found.** Habitify says to check the in-app Upgrade tab for regional prices. |
| **Streaks** (Crunchy Bagel), iOS only | | | $5.99 paid app (one-time) | US App Store listing. |

### Suggested launch prices

Positioning: a new, independent, privacy-first app with no reviews yet. Price **slightly below HabitKit** (the closest like-for-like competitor) and far below Habitify. Make the trial-backed yearly plan the clear "best value" default on the paywall.

| Product (RevenueCat package) | USD (US) | INR (India) | Notes |
|---|---|---|---|
| Yearly, 7-day free trial (`$rc_annual`) | **$9.99** | **₹599** | Default and highlighted on the paywall ("Save 58%" vs monthly in the US, 61% in India) |
| Monthly (`$rc_monthly`) | **$1.99** | **₹129** | Mainly an anchor that makes yearly look good |
| Lifetime (`$rc_lifetime`) | **$24.99** | **₹1,499** | About 2.5× yearly, the same ratio HabitKit uses. A cheaper ratio would cannibalise yearly. |

Notes:
- Store prices in India **include GST**. Apple and Google withhold or remit the tax, so you receive less than the sticker price after tax and the 15% commission. Google Play charges 15% on subscriptions and on the first $1M/year of other purchases. Apple charges 15% only if you enrol in the Small Business Program (it is not automatic); otherwise first-year subscriptions and the lifetime IAP are charged 30%. *(Check the current commission terms in each console.)*
- **Apple** only allows its fixed price points per storefront. Pick the nearest point to ₹599 / ₹129 / ₹1,499 in App Store Connect's price table. ₹599 and ₹1,499 have typically existed as Apple price points, but **this was not checked against the current table**. Set the US price as the base and **manually override India**, because Apple's automatic equalisation would land roughly at HabitKit-level INR prices.
- **Google Play** lets you set any price per country. Set USD as the default and override India manually. Play's automatic conversion from USD would give a much higher INR price than ₹599 (exact figure not checked).
- Re-evaluate after about 1,000 paywall views. RevenueCat Experiments (paid tiers) or a simple A/B test can compare ₹499 and ₹799 yearly.
