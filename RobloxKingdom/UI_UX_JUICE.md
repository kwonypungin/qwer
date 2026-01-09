# UI/UX & Micro-interactions: The "Juice"

## 1. Core Philosophy: "Everything Must React"
Every click, hover, and event must provide immediate sensory feedback to maintain the Flow State.

## 2. Feedback Loops

### A. Resource Gathering
- **Action**: Clicking a tree.
- **Visual**: Tree wobbles (TweenService: Scale 1.1 -> 1.0). "Wood" icon flies from tree to HUD inventory.
- **Audio**: "Chop" sound with random pitch variation (0.9 - 1.1) to prevent ear fatigue.
- **Haptic**: Light vibration on mobile.

### B. Building Placement
- **Action**: Placing a house.
- **Visual**: Dust cloud particles at base. House scales up from 0 (Bounce easing).
- **Audio**: Solid "Thud" + "Construction Hammer" sound.
- **UI**: "+10 Prestige" floating text (Gold color, bold font).

### C. Level Up
- **Action**: Reaching Level 2.
- **Visual**: Screen freeze (0.1s), color saturation boost, confetti rain.
- **Audio**: "Fanfare" trumpet sound.
- **UI**: Full-screen modal "LEVEL UP!" with rotating rays background.

## 3. UI Design Standards
- **Font**: Fredoka One (Round, friendly, readable).
- **Colors**:
  - **Primary Action**: Green (rgb(88, 204, 2)) + Drop shadow.
  - **Close/Cancel**: Red (rgb(231, 76, 60)).
  - **Gold**: Yellow/Orange Gradient.
- **Buttons**:
  - **Idle**: Scale 1.0.
  - **Hover**: Scale 1.05 + Rotate 2deg.
  - **Click**: Scale 0.95.

## 4. Sound Architecture
- **BGM**: Adaptive Dynamic Music.
  - **Idle**: Calm acoustic guitar.
  - **Building**: Upbeat flute melody adds on top.
  - **Event**: High-energy percussion.
- **SFX Priority**: Coin collect > Building > Footsteps.
