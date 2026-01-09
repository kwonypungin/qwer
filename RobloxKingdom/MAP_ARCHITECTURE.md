# Kingdom Map Architecture (v2.0 - Biome & Lighting)

## 1. Grid System (Refined)
- **Cell Size**: 4x4 studs (Standard Roblox character scale).
- **Plot Buffer**: 20 studs between player plots (Roads/Rivers).

## 2. Biome Assets (Low Poly Pack)

### A. Grasslands (Starter)
- **Trees**: Oak (Round top), Birch (White trunk).
- **Rocks**: Grey rounded boulders, Mossy stones.
- **Ground**: Vibrant Green (Color: 88, 172, 88).
- **Particles**: Butterflies, Falling leaves.

### B. Snowy Peaks
- **Trees**: Pine (Cone shape), Dead trees.
- **Rocks**: Icy blue crystals, Snow-covered rocks.
- **Ground**: White/Pale Blue.
- **Particles**: Snowfall (Screen UI overlay + 3D particles).

### C. Desert Dunes
- **Trees**: Cactus, Palm trees.
- **Rocks**: Sandstone formations, Bones.
- **Ground**: Orange/Yellow sand.
- **Particles**: Heat haze (Distortion effect), Sandstorm.

### D. Mystic Forest (Premium)
- **Trees**: Giant Mushrooms, Glowing willows.
- **Rocks**: Floating islands.
- **Ground**: Purple grass.
- **Particles**: Fireflies, Magic sparkles.

## 3. Lighting Architecture (Atmosphere)
- **Technology**: Future Lighting (ShadowMap for mobile perfs).
- **Day/Night Cycle**: 24 minutes real-time.
  - **Day**: Bright, saturated colors (Saturation: 0.4).
  - **Night**: Deep blue ambient, bright stars (Ambient: 20, 20, 60).
- **Post-Processing**:
  - **ColorCorrection**: Slightly boosted contrast (+0.1).
  - **Bloom**: Subtle glow on windows and magic items (Threshold: 2.5).
  - **Blur**: Used only during UI menu opening (DepthOfField).

## 4. Optimization Strategy (Mobile First)
- **Instancing**: Use `CollectionService` to tag trees/rocks and manage logic centrally.
- **Mesh LOD**:
  - **LOD 0 (Close)**: Full detail (500 tris).
  - **LOD 1 (Medium)**: Simplified shape (150 tris).
  - **LOD 2 (Far)**: BillboardGui or simple block.
- **Memory Budget**: Max 800MB texture memory (for iPad support).
