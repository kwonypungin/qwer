# Implementation Plan: Kingdom Systems (Technical V2)

## Phase 1: Core Framework (Knit + ProfileService)
1. **Framework**: Install **Knit** (Sleitnick) for singleton Service/Controller architecture.
   - `KnitServer.server.lua`: Entry point for server services.
   - `KnitClient.client.lua`: Entry point for client controllers.
2. **Data**: **ProfileService** for backend storage + **ReplicaService** for state replication.
   - `DataService`: Manages Profiles.
   - `ReplicaService`: Replicates `Resources` and `Buildings` to client automatically.

## Phase 2: Building System (Secure & Robust)
1. **PlacementService**: Server-side validation.
   - `ValidatePlacement(player, buildingID, cframe)`: Checks collision and cost.
2. **PlacementController**: Client-side preview.
   - `GhostModel`: Handles transparency and grid snapping visually.
   - `Input`: Tap-to-place (Mobile friendly).

## Phase 3: Economy (Reactive)
1. **EconomyService**: Manages currency transactions.
   - `AddGold(player, amount)`: Secure method.
   - Signals: `GoldChanged` (Knit Signal) for UI updates.
2. **MonetizationService**: MarketplaceService wrapper.
   - `PromptPurchase(productId)`: Unified call.
   - `ProcessReceipt`: Robust handling of failing transactions.

## Phase 4: UI Architecture (Roact/Fusion or Component-Based)
1. **Component Pattern**: Reusable UI elements (Button, Panel, CoinDisplay).
2. **HUDController**: Manages visibility of main interface.
3. **Animations**: TweenService for all UI interactions (Bounce on click).

## Phase 5: World & Interaction
1. **ZoneService**: Region3/ZonePlus monitoring for entering biomes.
2. **InteractionController**: ProximityPrompt custom styling.
   - "Harvest" prompt with circular progress bar.
