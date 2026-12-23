# Lumen roadmap

## Step 1: Core tracking and sending
- [ x ] App-level `.lumen(destination)` modifier
- [ x ] `.trackScreen("Name")` modifier
- [ x ] Automatic app-open events (launch + return to foreground)
- [ x ] Anonymous random install ID
- [ x ] Persistent on-device queue with batching
- [ x ] Flush on threshold and when the app goes to background
- [ x ] Destination protocol + Supabase (default) + generic HTTP
- [ x ] Consent gate: nothing recorded until consent is granted
- [ x ] Supabase schema: insert-only RLS + delete-by-ID function

## Step 2: Consent
- [ x ] Default consent view (localizable, light text overrides)
- [ x ] Observable consent state for custom toggles
- [ x ] Decide when to ask (after first meaningful use, not first launch)

## Step 3: Transparency
- [ x ] "Recently sent" local log (time- and size-limited)
- [ x ] Drop-in event list component (pending + sent, plain language, expandable)
- [ x ] Respect standard SwiftUI styling

## Step 4: User controls
- [ x ] `deleteMyData()` (calls destination delete for current ID)
- [ x ] `resetID()` with optional delete-before-reset
- [ x ] `clearPending()`
- [ x ] Optional ready-made buttons for each action
- [ ] (Later) keep previous IDs on device so "delete all" covers them

## Step 4.5: Custom events
- [ ] Public `track(_ name:)` API
- [ ] `.trackTap("name")` convenience modifier (document its limits)
- [ ] Optional properties (strings/numbers/bools, capped count + length)
- [ ] `properties` JSONB column + schemaVersion 2
- [ ] Show custom events + properties in the transparency list

## Step 4.6: Unclean exit detection
- [ ] Flag in UserDefaults: true when active, false on didEnterBackground
- [ ] On launch, if flag still true, record `unclean_exit` with last screen
- [ ] Ignore in DEBUG builds (Xcode stop-button false positives)
- [ ] Update consent text + docs for Diagnostics (Crash Data) label
- [ ] (Later) MetricKit for stack traces

## Step 5: Hardening
- [ ] Retry/backoff on network failures
- [ ] Rate limiting / validation (edge function or App Attest)
- [ ] Payload schema versioning + migration story
- [ ] Unit tests (queue, consent gate, batching)
- [ ] Privacy manifest (PrivacyInfo.xcprivacy)
- [ ] Supabase validation: CHECK constraints (name pattern/length, field lengths, UUID-shaped install_id, sane timestamps)
- [ ] App ID allowlist table + insert policy that requires app_id in it
- [ ] (Later, if public) Edge function with rate limits, or App Attest
- [ ] Scheduled cleanup of old/invalid raw events

## Step 6: Backend scaling
- [ ] Nightly rollups (daily actives, cohorts, screen counts)
- [ ] Delete raw events after rollup
- [ ] Retention SQL views/functions

## Step 7: Dashboard app (multiplatform: macOS + iOS)
- [ ] Connection screen: project URL + public key (Keychain), sign in via Supabase Auth
- [ ] SQL read functions (retention, daily actives, top screens) + read-only RLS for allowed accounts
- [ ] `LumenSource` protocol; Supabase implementation first
- [ ] v0: plain numbers/list to verify retention math
- [ ] Charts (Swift Charts), app picker, date range
- [ ] LumenKit macOS support (AppKit lifecycle) for dogfooding
- [ ] Later: other sources (D1/HTTP), widget, multi-app overview
- [ ] Sign-in (Supabase Auth) + read policy for allowed accounts   ← decided
- [ ] AI insights (Foundation Models, on-device):
  - [ ] Availability check + graceful fallback (feature hidden if unavailable)
  - [ ] Compact aggregate summary (~1.5K tokens), token-count before sending
  - [ ] Guided generation → struct (headline, observations, suggested check)
  - [ ] "This week" summary card
  - [ ] (Later) tool calling over fixed read functions, validating arguments
  - [ ] Saved sample inputs to catch regressions across OS updates

## Step 8: Release
- [ ] README with spec for payload + delete request
- [ ] Docs: App Store label + Play Data safety guidance
- [ ] Publish to Swift Package Index

## Step 9 (later): Experiments / A/B testing
- [ ] Private local seed (never sent), separate from install ID; survives ID reset
- [ ] Deterministic assignment: hash(seed + experiment) → variant
- [ ] `variant(for:options:)` API (+ optional view helper)
- [ ] Log exposure when the screen is shown; attach active variants to events
- [ ] Event schema: variants column/properties (depends on custom events)
- [ ] Show variants in the transparency list
- [ ] Dashboard: metrics by variant, with confidence + "not enough data" state
- [ ] Docs: opt-in bias, sample size, ending an experiment
- [ ] (Later) optional remote config table for split changes
