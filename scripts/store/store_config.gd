extends RefCounted
## Everything you need to edit before release lives here.
##
## 1. Create the products in Google Play Console (Monetize > In-app products)
##    with exactly these product IDs.
## 2. Create an AdMob app + ad units and paste the IDs below. Until you do,
##    Google's official TEST ad units are used, which are safe to click.
## See MONETIZATION.md in the project root for the full checklist.

# ------------------------------------------------------------------ AdMob
# Google's public test ad units. Replace with your own for release.
const ADMOB_INTERSTITIAL_ANDROID := "ca-app-pub-3940256099942544/1033173712"
const ADMOB_REWARDED_ANDROID := "ca-app-pub-3940256099942544/5224354917"
const ADMOB_INTERSTITIAL_IOS := "ca-app-pub-3940256099942544/4411468910"
const ADMOB_REWARDED_IOS := "ca-app-pub-3940256099942544/1712485313"

# ------------------------------------------------------------- ad pacing
const INTERSTITIAL_EVERY_RUNS := 3        # show at most once per N finished runs
const INTERSTITIAL_MIN_GAP_SEC := 150.0   # and never more often than this
const INTERSTITIAL_GRACE_RUNS := 2        # no interstitials in a player's first runs
const FREE_GEM_ADS_PER_DAY := 5           # "free shards" rewarded ads per day
const FREE_GEMS_PER_AD := 15              # shards per free ad

# --------------------------------------------------------------- economy
# The soft currency is called "Shards" in the game UI (variables say "gems").
const CURRENCY := "Shards"
const REVIVE_GEM_COST := 30               # revive once per run for this many shards
const REVIVE_SHIELD_SEC := 3.0            # invulnerability after a revive
const SECONDS_PER_GEM := 5.0              # 1 shard per 5 s survived
const GEMS_PER_BOSS := 20                 # bonus for surviving the 30 s boss onslaught

# ------------------------------------------------ real-money products
# kind: "consumable" (can buy again) or "non_consumable" (bought once, restorable).
# test_price is only shown in test mode; on Google Play the store's localized
# price is shown instead.
const PRODUCTS := [
	{
		"id": "starter_pack", "kind": "non_consumable", "title": "Starter Pack",
		"desc": "No forced ads + 1200 shards + Prism trail", "gems": 1200,
		"grants": ["remove_ads", "trail_prism"], "test_price": "$3.99", "featured": true,
	},
	{
		"id": "remove_ads", "kind": "non_consumable", "title": "Remove Ads",
		"desc": "No more ads between runs", "gems": 0,
		"grants": ["remove_ads"], "test_price": "$2.99",
	},
	{
		"id": "shards_small", "kind": "consumable", "title": "Shard Cell",
		"desc": "250 shards", "gems": 250, "grants": [], "test_price": "$0.99",
	},
	{
		"id": "shards_medium", "kind": "consumable", "title": "Shard Core",
		"desc": "850 shards  (+13% bonus)", "gems": 850, "grants": [], "test_price": "$2.99",
	},
	{
		"id": "shards_large", "kind": "consumable", "title": "Shard Reactor",
		"desc": "2000 shards  (+33% bonus)", "gems": 2000, "grants": [], "test_price": "$5.99",
	},
]

# ------------------------------------------------- cosmetic trails (shards)
# cost -1 means it can't be bought with shards (comes from a real-money pack).
const TRAILS := [
	{"id": "none", "name": "Classic", "cost": 0},
	{"id": "sparkle", "name": "Sparkle", "cost": 150},
	{"id": "comet", "name": "Comet", "cost": 300},
	{"id": "hearts", "name": "Hearts", "cost": 450},
	{"id": "rainbow", "name": "Rainbow", "cost": 800},
	{"id": "prism", "name": "Prism", "cost": -1},
]
