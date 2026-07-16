# Hairpin - Drive Tracker

Strava for driving. Record any drive (road trip, commute, grocery run), get a route map,
stats, poster-quality share cards, attach photos, organize drives into albums.

STATUS: building v1

## Research notes (2026-07-15)
- Niche is real: Open Road, PACE (EUR 3.99/mo Pro), Drivio all position as "Strava for driving".
- Winning patterns: battery-efficient recording, privacy-first on-device storage,
  poster/stat-card sharing, journeys/albums with photos, ghost mode.
- Differentiator for v1: best-in-class share cards (5 themes, 3 formats) + photo albums,
  zero account, zero backend, everything on device.

## Decisions
- Name: Hairpin (App Store: "Hairpin - Drive Tracker"). Bundle: com.deitel.hairpin.
- Palette: Strava orange #FC5200 on clean light/dark neutrals.
- Stack: SwiftUI + SwiftData + MapKit + StoreKit 2. No backend, no API keys. iPhone only, portrait.
- Tabs: Feed, Record, Albums, You. Settings via gear (sheet).
- Recording: manual start/stop, When-In-Use location + background updates while recording,
  auto-pause at standstill, activityType automotive.
- Share cards: themes Blaze / Paper (free), Asphalt / Snapshot / Photo (Pro);
  formats 1:1, 4:5, 9:16. Rendered with ImageRenderer at 1080px+.
- Pro: monthly subscription com.deitel.hairpin.pro.monthly ($2.99/mo), StoreKit 2.
  Free: unlimited recording + 2 themes + 1 album. Pro: all themes, unlimited albums, GPX export.
- Keyboard: tap anywhere dismisses (UI-tested).
- No emojis anywhere; SF Symbols only.

## Pipeline
1. Build app, unit + UI tests green locally (simulator).
2. Simulated drive on simulator (simctl location) as end-to-end proof + screenshots.
3. Owner reviews on his iPhone.
4. On approval: cloud archive (GitHub Actions public -ci repo), animated website + legal pages,
   ASC listing + IAP via web UI, submit.
