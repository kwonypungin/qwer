# AGENTS.md - RobloxKingdom/

## OVERVIEW
Kingdom-building sandbox game for Roblox. Uses **Knit** framework (Service/Controller), **ProfileService** for data persistence, **Rojo** for file sync.

## STRUCTURE
```
src/
├── ServerScriptService/
│   ├── KnitServer.server.lua    # Server entry point
│   ├── Services/                # Business logic (EconomyService)
│   └── KingdomDataService.server.lua
├── StarterPlayer/StarterPlayerScripts/
│   ├── KnitClient.client.lua    # Client entry point
│   ├── Controllers/             # UI/Input (InteractionController)
│   └── BuildSystem.client.lua
└── ReplicatedStorage/Common/
    └── Knit.lua                 # Shared framework
```

## WHERE TO LOOK

| Task | Location |
|------|----------|
| Server services | `src/ServerScriptService/Services/` |
| Client controllers | `src/StarterPlayer/StarterPlayerScripts/Controllers/` |
| Knit setup | `KnitServer.server.lua`, `KnitClient.client.lua` |
| Economy logic | `EconomyService.lua` |
| Game design | `GAME_DESIGN.md`, `EVOLUTION_STEP_*.md` |
| Tech plan | `IMPLEMENTATION_PLAN.md` |

## CONVENTIONS

- **Knit Pattern**: Services (server) / Controllers (client) singleton architecture
- **Naming**: `*Service.lua` (server), `*Controller.lua` (client)
- **Data**: ProfileService for persistence, ReplicaService for replication
- **File Sync**: Rojo (`default.project.json`, port 8000)

## ANTI-PATTERNS

- **Client Trust**: Never trust client for economy/placement validation
- **Direct Replication**: Use ReplicaService, not raw RemoteEvents for state
- **God Scripts**: Split large scripts into Services/Controllers
- **Hardcoded Values**: Use Config modules for tuning values
