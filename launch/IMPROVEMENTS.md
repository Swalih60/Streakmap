# Streakmap: Improvements Report (Nov 2026)

What the code already covers: 3 free habits / 6 free colours (`config.dart`). Per-card heatmap (`widgets/heatmap.dart`). Check-in button with a progress ring and light haptic (`habit_card.dart`). Streak and best streak, and a 30-day rate in stats (`models/habit.dart`). Weekday schedules, reminders, archive, JSON backup. The RevenueCat paywall runs at the end of onboarding and at the habit, colour and stats gates.

Main gaps: no widgets, no skip/freeze, no notes, no "X times per week" goals, no quit habits, no celebrations or sharing, and a hard reset of the streak count.

---

## 1. Features to add (ranked by value ÷ effort)

| # | Feature | Value | Effort | Pro? | Notes |
|---|---|---|---|---|---|
| 1 | **Skip / rest day** (dash cell, neutral) | High | S | Free | Loop: a skip "doesn't break the streak". Add `Map<String,int>` sentinel `-1` or a `skips` set. Biggest review complaint across apps is streak guilt. |
| 2 | **Streak freeze** (auto-applies to 1 missed day, earn 1 per 7-day streak, cap 2) | High | S | Free 1 / Pro 2 | Duolingo's own blog says freezes keep learners going after a missed day, and it now allows 2 to be equipped at once. A 7-day streak makes users 2.4x likelier to return the next day. |
| 3 | **Home-screen widgets** (today checklist + single-habit heatmap; interactive on iOS 17+) | Very high | M–L | Pro (keep 1 small widget free) | `home_widget` package + App Group; interactive via AppIntent. HabitKit sells widgets hard, and Finch credits widgets for retention. |
| 4 | **Weekly/monthly frequency goals** ("3× per week") | High | M | Free | Loop's model. Streak counted in weeks met; heatmap still daily. |
| 5 | **Notes per check-in** (long-press cell / calendar day) | Med-High | S | Free | HabitKit includes notes free. Store `notes: Map<dayKey,String>`. |
| 6 | **Milestones** (3, 7, 14, 30, 50, 100, 365 days) with celebration + badge shelf | High | S–M | Free (retention) | Cheap dopamine at the exact moment of check-in. |
| 7 | **Shareable streak card** (heatmap + streak PNG) | Med-High (growth) | S | Free with watermark / Pro themes | `RepaintBoundary.toImage` → `share_plus` (already a dep). |
| 8 | **Habit strength score** (exponential smoothing, 0–100%) | Med | S | Pro (stats) | Loop: a miss lowers the score a little; a long run isn't wiped. Softens the streak reset. |
| 9 | **Quit / negative habits** ("days since"; cell green unless relapse logged) | Med | M | Pro | Streaks offers negative tasks, and reviewers call it unusual. |
| 10 | **Categories / time-of-day sections** (Morning / Day / Evening) | Med | S | Free | Groups the home list; also drives reminder copy. |
| 11 | **Apple Health / Health Connect auto-complete** (steps, workouts, mindful minutes) | Med | L | Pro | Streaks, Habitify. Leave until after launch. |
| 12 | **Identity statement + short daily journal** | Low-Med | M | Pro | Atoms builds habits around the kind of person you want to become. |

Skip for now: social/friends, AI coaching, a pet-style mascot like Finch (big scope, needs to be in the core loop from day one).

## 2. Visual style (specific values)

**Palette (dark).** Keep the `#0E0F11` background and add proper elevation steps:
- surface-1 `#15171A` (cards), surface-2 `#1C1F23` (sheets), surface-3 `#24272B` (current border/empty cell).
- Brand green ramp for the heatmap. Replace the single `lerp` in `heatmap.dart` with 4 discrete GitHub-style levels: `#0E4429`, `#006D32`, `#26A641`, `#39D353`. Do the same per habit colour by sampling HSL lightness at 22/35/48/60%.
- Text: primary `#F2F4F5`, secondary `#9BA1A6`, tertiary `#5F666D`. Streak flame accent `#FF8A3D` → `#FFC24B` gradient.
- Avoid pure-saturated tailwind 500s on near-black for big fills. Drop saturation ~10% for cards and keep full saturation for completed cells only.

**Typography.** Add one display face with tabular numbers:
- Inter or **Manrope** for UI; **JetBrains Mono / Geist Mono**, or `FontFeature.tabularFigures()`, for streak counts and stats.
- Scale: 34/800 (stat hero), 22/800 −0.4 (titles, already set), 17/600 (card title), 13/500 (meta), 11/600 +0.4 uppercase (section labels).

**Shape and depth.**
- Cards 20 radius (keep).
- Check button: 16 radius squircle, or a circle 52px.
- Heatmap cells radius = 0.28×cell (keep). Use a 12px cell / 3px gap on the detail page and 9/2.5 on cards so ~20 weeks fit.
- Depth on dark: no shadows. Use a 1px top-inner highlight (`#FFFFFF0D`) plus border `#24272B`. Completed check button gets a glow: `BoxShadow(color: habitColor.withValues(alpha:.35), blurRadius:18, spreadRadius:-4)`.
- (Not Boring) Habits shows the ceiling: monochrome base + one bright accent + tactile 3D. Borrow the restraint rather than the 3D.

## 3. Animations & micro-interactions

Add `flutter_animate` and `animations` (Google's package). Respect `MediaQuery.disableAnimations`.

| Moment | Spec | Flutter hint |
|---|---|---|
| **Check-in press** | Scale 1→0.92 on down (80 ms), spring back to 1.0 on up (stiffness ~400, damping ~22). | `AnimatedScale` or `.animate().scaleXY()` with `Curves.easeOutBack`. |
| **Check-in complete** | Ring sweeps to 360° (300 ms easeOutCubic). Check icon pops 0→1.15→1 (250 ms). 8–12 particle burst in habit colour (450 ms, fade + radial 24px). `HapticFeedback.mediumImpact()`, and on the final count of a multi-target `heavyImpact`. | Already uses `TweenAnimationBuilder`. Add a `CustomPainter` burst driven by one `AnimationController`. |
| **Grid cell fill** | Today's cell fills with a scale 0.6→1 + colour tween (220 ms). On the detail screen first open, cells reveal as a diagonal wave: delay = (week+weekday)×8 ms, capped at 400 ms total. | `heatmap.dart`: wrap the cell in `.animate(delay: …).fadeIn().scale()`. The `_HeroGrid` in onboarding already does a version of this; reuse it. |
| **Streak counter** | Number rolls up (odometer) 350 ms. Flame icon does a 1.0→1.25→1.0 pulse + small rotation wobble ±6°. | `AnimatedSwitcher` with a `SlideTransition` per digit; flame via `.animate().shake(hz:3, rotation:.1)`. |
| **Milestone (7/30/100…)** | Full-screen overlay: confetti 1.2 s, big number scale-in with `Curves.elasticOut` (700 ms), then a "Share" button. Use `HapticFeedback.heavyImpact` + `selectionClick` ×3 at 80 ms intervals. | `confetti` package or a custom painter; route with `PageRouteBuilder(opaque:false)`. |
| **Undo / un-check** | Reverse ring 200 ms easeIn, `selectionClick` haptic. No celebration. | |
| **Card → detail** | Container transform (card morphs into detail page) 300 ms. | `OpenContainer` from `animations`, or `Hero` on emoji + heatmap. |
| **List reorder / add** | New card slides up 16px + fade, 250 ms easeOutCubic. Staggered home list on cold start (40 ms stagger, max 6). | `.animate(interval: 40.ms).fadeIn().slideY(begin:.08)`. |
| **Paywall** | Plan-card selection: border colour + scale 1.02 (180 ms). CTA shimmer every 4 s. | `.animate(onPlay: (c)=>c.repeat()).shimmer(delay:4.s)`. |

Rules: under 300 ms for feedback, 300–700 ms for celebrations; never block the next tap.

## 4. Retention & paywall patterns

**Retention**
- **Forgiveness beats punishment:** skips + freezes + a strength score. Streak-free competitors (SoftHabits, Polar Habits) market "no guilt" outright.
- **Day-1 to Day-7 loop:** make the first check-in happen inside onboarding (pre-fill 1 suggested habit and tick it). Push a "7-day streak" milestone; Duolingo's 2.4x data says 7 days is the hinge.
- **Smart reminders:** a second "streak at risk" notification at 8–9 pm only if the habit is unfinished. Streak wagers lifted D7 retention +14% at Duolingo, which shows how strong loss aversion is.
- **Widgets** keep the app visible without opening it. Finch analysis attributes much of its D1/D7 (~54%/37%) to the widget/pet loop.

**Paywall**
- RevenueCat data: **82% of trial starts happen on install day**, so the end-of-onboarding paywall (already there) is correct. Keep it, but show it after the user has created their first habit, so they have something to lose.
- **Trial timeline paywall** (Blinkist-style): "Today: full access → Day 5: reminder → Day 7: billed". Add a "Remind me before trial ends" toggle. Adapty cites Productive (a habit app) using a trial toggle.
- **Mixed model fits the category:** RevenueCat says Health & Fitness skews toward mixed trials. Keep the free tier but make Pro gates contextual. Trigger at: 4th habit, 7th colour, opening a locked stat, adding a widget, the second freeze.
- **Plans:** Annual (default, "Save 60%", monthly-equivalent shown — already coded) + Monthly + **Lifetime** as an anchor. One-time-purchase apps (Streaks $5.99) set price expectations, and some buyers want a lifetime option. Atoms Pro lists $39.99/yr. The current plan (`STORE_LISTING.md`: $9.99/yr, $1.99/mo, $24.99 lifetime) is at the cheap end. RevenueCat reports a median conversion of 9.8% for high-priced apps versus 4.3% for low-priced ones. Launch as planned, then A/B test $14.99–19.99/yr with RevenueCat Experiments.
- Show a **personalised preview** on the paywall: the user's own heatmap with Pro colours applied, plus a locked stats chart, blurred.
- **Win-back:** on paywall dismiss after onboarding, show a one-time discounted annual offer once (RevenueCat offerings + experiments).

## 5. Top 10 "do these next" (mapped to the code)

1. **Skip + freeze in `models/habit.dart`.** Add `skips:Set<String>` and `freezesAvailable`. Update `currentStreak()` / `bestStreak()` to treat skip/frozen days as neutral. Render a dashed/hatched cell in `heatmap.dart`. Add a long-press menu on the calendar in `habit_detail_screen.dart`.
2. **Discrete 4-level heatmap colours** in `heatmap.dart` instead of `Color.lerp(empty,color,0.25+0.5p)`, plus a subtle completed-cell glow. Instant visual upgrade.
3. **Check-in celebration** in `habit_card.dart` `_CheckButton`. Add a press-scale spring, particle burst `CustomPainter`, and medium/heavy haptics (only `lightImpact` today).
4. **Milestone overlay** at 3/7/14/30/50/100/365 days, with a Share button that renders a streak card via `RepaintBoundary` + `share_plus`.
5. **Home-screen widgets** via `home_widget`: a "Today" list (free, small) and a heatmap widget (Pro). Write the JSON snapshot from `habit_store.dart` on every save.
6. **Frequency goals** (`timesPerPeriod`, `period`) in `Habit` and `edit_habit_screen.dart`, alongside the existing weekday set.
7. **Notes per day** (`notes` map) editable from the detail calendar. Show a dot on cells with notes.
8. **Streak-at-risk reminder** in `services/reminders.dart`: schedule an evening nudge that is cancelled when the day completes.
9. **Paywall upgrades** in `paywall_screen.dart`: trial timeline, reminder toggle, preview of the user's own grid in Pro colours, and lifetime anchor copy. Move the onboarding paywall after first-habit creation (`onboarding_screen.dart:61`).
10. **Motion + type pass**: add `flutter_animate` and `animations`, an `OpenContainer` card→detail transition, a staggered home list, a tabular-figure streak odometer, and a custom font (Manrope/Inter) in `theme.dart`.

---

### Sources
- HabitKit App Store: https://apps.apple.com/us/app/-/id6443918070 · Product Hunt reviews: https://www.producthunt.com/products/habitkit-habit-tracker/reviews
- Loop Habit Tracker README/FAQ: https://github.com/iSoron/uhabits · score discussion: https://github.com/iSoron/uhabits/discussions/689 · review: https://techpoint.africa/guide/top-5-free-habit-tracker-apps/
- Streaks App Store: https://apps.apple.com/us/app/streaks/id963034692 · iMore: https://imore.com/apps/hate-losing-a-daily-streak-this-iphone-app-is-perfect-for-your-habit-tracking
- Zapier best habit trackers (2025): https://zapier.com/blog/best-habit-tracker-app · ClickUp 2026 list: https://clickup.com/blog/best-habit-tracker-app/
- Atoms: https://apps.apple.com/us/app/-/id6474421906 · https://fortune.com/well/2024/02/14/atomic-habits-james-clear-app-goals-atoms/
- (Not Boring) Habits: https://www.tapsmart.com/apps/review-not-boring-habits/ · https://screensdesign.com/showcase/not-boring-habits
- Finch retention analysis: https://www.deconstructoroffun.com/blog/x0hd2ssr80y5n7gv0w967pg7hwd7tl
- Streak guilt / grace days: https://dev.to/22gstudios/streak-apps-taught-me-one-missed-day-undoes-six-weeks-the-science-says-it-doesnt-so-i-rebuilt-my-53ol · https://apps.apple.com/app/id6763462911
- Duolingo streaks: https://blog.duolingo.com/how-duolingo-streak-builds-habit · https://blog.duolingo.com/improving-the-streak · https://making.duolingo.com/how-streaks-keep-duolingo-learners-committed-to-their-language-goals
- RevenueCat SOSA 2025: https://www.revenuecat.com/state-of-subscription-apps-2025 · 2026 benchmarks: https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026
- Adapty paywalls: https://adapty.io/blog/paywall-newsletter-14 · https://adapty.io/blog/markdown/the-10-types-of-mobile-app-paywalls.md · https://adapty.io/mobile-paywall-library
- home_widget: https://pub.dev/documentation/home_widget · https://medium.com/@ABausG/interactive-homescreen-widgets-with-flutter-using-home-widget-83cb0706a417 · Codelab: https://codelabs.developers.google.com/flutter-home-screen-widgets
