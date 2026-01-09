# Evolution 4: Technical Core (AI & Security)

## 1. Smart NPC System (Behavior Trees)
- **Tech**: Simple AI using modular behavior nodes (Selector, Sequence).
- **Roles**:
  - **Citizens**: Wander roads, sit on benches, wave at players.
  - **Guards**: Patrol castle walls, chase "War" intruders.
  - **Pets**: Follow player with pathfinding, play "fetch" animation when idle.

## 2. Anti-Cheat Architecture (Sanity Checks)
- **Speed Check**: Server validates player movement vector magnitude.
- **Reach Check**: Building/Gathering interactions validated for distance (< 15 studs).
- **Resource Injection**: Rate limit "AddGold" remote events (Leaky Bucket algorithm).

## 3. Performance Managers
- **Part Cache**: Recycle debris/projectiles to prevent GC spikes.
- **Replication Graph**: Only replicate updates to nearby players (Grid-based culling).
