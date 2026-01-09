# Kingdom Builder: Game Design Document (v2.0 - Deep Dive)

## 1. Core Philosophy: The "Flow State" Kingdom 2.0
A kingdom-building sandbox designed to keep children in a "Flow State" by balancing challenge and skill.
**Key Metric**: "Time to First Joy" < 30 seconds.

### The "Just Right" Loop (Expanded)
1. **Gather (The Rhythm)**: 
   - **Tactile**: Trees wobble when hit. Rocks spark.
   - **Audio**: Satisfying "Pop" sound on resource collection. Pitch increases with combo.
   - **Visual**: Resources fly into the UI inventory with a trail effect.
2. **Build (The Puzzle)**:
   - **Snap System**: Buildings rotate 90 degrees and snap to grid with a "Thud" sound and dust particle.
   - **Validation**: "Invalid Placement" shows a red ghost with a shake animation, not just text.
3. **Expand (The Conqueror)**:
   - **Fog of War**: Unlocked areas clear fog with a magical swirl effect.
   - **Landmark**: Each plot has a unique landmark (Ruined Tower, Ancient Tree) to restore.
4. **Socialize (The Flex)**:
   - **Visiting**: "Tourist Mode" where visitors can leave "Likes" (Hearts) floating in the air.
   - **Leaderboards**: "Most Beautiful Kingdom", "Richest King" (Weekly reset).

## 2. Monetization Strategy (The "Immersion" Model 2.0)
- **ARPDAU Target**: $0.15 (Aggressive but fair).
- **The "Starter Pack" Strategy**: $0.99 (80 Robux) pack offered at level 5. (Conversion King).
- **Gacha System**: "Royal Chests" (Furniture).
  - **Pity Timer**: Legendary guaranteed every 50 pulls.
  - **Visuals**: Chest shaking, light beams, dramatic open animation.

## 3. Game Mechanics (Deep Dive)

### A. The Builder Loop (Primary)
- **Combo System**: Gather 5 trees in a row -> "Speed Up!" buff (Blue trail).
- **Auto-Gather**: Pets can be assigned to resource nodes for AFK farming.

### B. The Social Loop (Secondary)
- **Trading Plaza**: Dedicated server area for lag-free trading.
- **Party System**: "Throw a Feast".
  - Cost: 100 Food.
  - Reward: +10% Resource gain for all guests for 10 mins.

### C. The Progression Loop (Long-term)
- **Rebirth System (Ascension)**:
  - Reset Kingdom -> Keep Pets/Prestige -> Gain permanent multiplier.
  - **Title**: "Baron" -> "Viscount" -> "Duke" -> "King" -> "Emperor".

## 4. Engagement Hooks (Micro-Interactions)
- **Login**: "Welcome back, your highness!" with a bowing NPC.
- **Level Up**: Confetti explosion, camera zoom, freeze frame for screenshot.
- **Daily Streak**: Day 7 gives a "Golden Pet Egg".

## 5. Technical Pillars (Roblox/Luau)
- **Knit Framework**: Service/Controller architecture for scalability.
- **ReplicaService**: State replication (Server -> Client) for inventories.
- **ProfileService**: Data safety (Session locking).
- **Cmdr**: Admin console for debugging live servers.
