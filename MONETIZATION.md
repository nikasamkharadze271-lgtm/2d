# Color Chase (2d): Ads & In-App Purchases

The game had no currency or shop before, so this adds one soft currency, **Shards**. Gameplay rules are unchanged. Shards only buy cosmetic trails and the one revive per run.

## What's in the game

| Where | What | Paid with |
|---|---|---|
| Main menu → Shop → Starter Pack | No forced ads, 1200 shards, Prism trail (one-time) | Real money, $3.99 |
| Shop → Remove Ads | Turns off ads between runs (one-time) | Real money, $2.99 |
| Shop → Shard Cell / Core / Reactor | 250 / 850 / 2000 shards (can be bought again) | Real money, $0.99 / $2.99 / $5.99 |
| Shop → Trails | Cosmetic trails drawn behind the runner: Sparkle, Comet, Hearts, Rainbow | Shards: 150 / 300 / 450 / 800 |
| Shop → Free Shards | +15 shards per ad, 5 per day | Rewarded ad |
| Run Ended screen → Revive | Continue the same run with a 3-second shield. Enemies near you are cleared. Once per run. | Rewarded ad, or 30 shards |
| Run Ended screen → x2 Shards | Doubles the shards from that run (once) | Rewarded ad |
| Leaving the Run Ended screen (Restart / Main Menu) | Interstitial ad: at most once every 3 finished runs and 150 s, and never in the first 2 runs | Turned off by Remove Ads / Starter Pack |

Players earn shards by playing: 1 for every 5 seconds survived, plus 20 for surviving the boss onslaught. The menu's Shop button shows your balance.
Prices, product IDs, ad unit IDs, ad pacing and shard amounts are all in `scripts/store/store_config.gd`.

**Test mode.** On PC, or on a phone without the plugins installed, ads and purchases are simulated with "TEST AD" and "TEST PURCHASE" screens. No money moves. The shop shows a TEST MODE line whenever this is active. The AdMob IDs in the config are Google's public test units.

## Going live on Google Play (checklist)

1. **Install the plugins** (from the Godot AssetLib or GitHub, into `addons/`), then enable both under Project → Project Settings → Plugins:
   - **AdMob** by Poing Studios: https://github.com/poingstudios/godot-admob-plugin (needs Godot 4.5+ and Android minSdk 24+)
   - **GodotGooglePlayBilling**: https://github.com/godot-sdk-integrations/godot-google-play-billing
   The code finds their classes at runtime (`ProjectSettings.get_global_class_list()`), so nothing else needs editing.
2. **Android export:** run Project → Install Android Build Template, and tick **Use Gradle Build** in the Android export preset.
3. **AdMob:**
   - Create the app and two ad units (Interstitial and Rewarded) at https://admob.google.com.
   - Enter the **App ID** (it contains `~`) under Project Settings → Admob → General → Android.
   - Paste the two **ad unit IDs** (they contain `/`) into `store_config.gd`.
   - Keep Google's test IDs while developing. Clicking your own live ads can get the account banned.
4. **Play Console:** under Monetize → Products → In-app products, create these exact IDs:
   `starter_pack`, `remove_ads`, `shards_small`, `shards_medium`, `shards_large`. Set their prices, then activate them.
   Billing only works in a build that was uploaded to a test track (internal testing is enough) and installed from Play by a tester account.
5. **Required by Google and by law:**
   - A privacy policy URL, plus the Data safety form (declare that you use the advertising ID).
   - Ads consent (GDPR/UK/EEA): show Google's UMP consent form before loading ads. The AdMob plugin includes `UserMessagingPlatform`. **This isn't wired up yet.**
   - Families policy: if the game targets children, ads and purchases have much stricter rules.
6. **Test on a device:** buy each product with a license-tester account (no real charge). Then reinstall the app and confirm that Remove Ads and the Starter Pack come back on their own (purchases are restored at startup).

## How it's built

- `scripts/store/shop.gd` is the `Shop` autoload. It holds the shard wallet, owned items, ad pacing, and the shop's own save file `user://shop.cfg`, which is separate from `run_stats.cfg` and `settings.cfg`.
- `scripts/store/store_ui.gd` is the `StoreUI` autoload: a CanvasLayer above every scene with `store_view.gd`, which draws the shop, the test dialogs and the toasts.
- `billing_play.gd` / `ads_admob.gd` are the real backends. They're used automatically when the plugin is installed and the game runs on Android (billing) or Android/iOS (ads).
- `billing_test.gd` / `ads_test.gd` are the simulated backends.
- `trails.gd` draws the cosmetic trails. `Player.gd` draws the equipped trail and has `revive()`.
- `ColorChaseGame.gd` pays out shards on death and has the revive, x2, and interstitial-on-leave logic. `MainMenu.gd` adds the Shop button.
- `tests/shop_test.tscn` automatically checks every flow (39 checks): buying, cancelling, duplicate tokens, an early-closed rewarded ad, revive, x2, and interstitial pacing. Run it with:
  `Godot_v4.6.3-stable_win64.exe --headless --path . res://tests/shop_test.tscn -- --bot`
- `tests/shop_shots.tscn` saves screenshots of the shop and dialogs (run it windowed with `-- --bot --out=<folder>`).
- `--bot` makes the shop, best-time and settings code skip reading and writing the player's real save files.

**Security note:** purchases are only checked on the device. That's normal for a small offline game. If you add online features later (for example leaderboards), verify purchase tokens on a server.
