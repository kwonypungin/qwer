# Evolution 5: Live Ops Pipeline (Automation)

## 1. Automated Event System (The Director)
- **Schedule**: JSON config defines events (e.g., "Friday: 2x Gold").
- **Server Logic**:
  - `EventManager`: Checks `os.time()` every minute.
  - **Triggers**:
    - `GoldRush`: Spawns 3x gold nodes.
    - `MerchantVisit`: Spawns NPC at Spawn.
    - `NightMarket`: Opens special GUI at in-game midnight.

## 2. Analytics Hooks (Data-Driven Design)
- **Tracked Metrics**:
  - `FirstBuildingTime`: Time from Join -> First House (Target: < 2 min).
  - `RetentionD1`: Did they return next day?
  - `SinkRatio`: Gold Earned vs. Gold Spent.
- **Tools**: Roblox Analytics Service + Custom GameAnalytics Adapter.

## 3. A/B Testing Framework
- **Experiment**: "Starter Pack Price: 80 vs 99 Robux".
- **Assignment**: `math.random()` assigns Cohort A or B on first join.
- **Validation**: Compare Conversion Rate after 1 week.
