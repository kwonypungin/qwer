# Monetization Specification (v1.0)

## 1. Developer Products (Consumables)
| Product Name | Price (Robux) | Description | Immersion Flow |
| :--- | :--- | :--- | :--- |
| **Pouch of Gold** | 25 | 500 Gold | "Visit the Royal Treasury" UI |
| **Chest of Gold** | 100 | 2,500 Gold | Opening animation with light beams |
| **Instant Finish** | 10-50 | Finish building now | Clock hands spin rapidly and complete |

## 2. Gamepasses (Permanent)
| ID | Name | Price | Effect |
| :--- | :--- | :--- | :--- |
| **GP_VIP** | **Royal Decree** | 499 | +25% Gold, Custom "Lord" Title, Gold Chat |
| **GP_2X_RES** | **Golden Tools** | 299 | 2x Resource gathering (Visual: Golden Axe) |
| **GP_AUTO** | **Pet Manager** | 199 | Pets auto-collect nearby resources |

## 3. The "Starter Pack" (Conversion Driver)
- **Trigger**: Reaching Level 5 (approx. 15 mins gameplay).
- **Offer**: 1,000 Gold + Exclusive "Knight Statue" + 3 Gems.
- **Price**: 80 Robux (Calculated as 90% OFF value).
- **UI**: Full screen popup with "One Time Offer" banner.

## 4. UI Purchase Flow
1. **Trigger**: Player clicks "Unlock" on a premium item.
2. **Context**: "Are you sure you want to buy [Item Name]?" (Prevent accidental clicks).
3. **MarketplacePrompt**: Roblox native overlay.
4. **Success**:
   - Sound: Cash register "Cha-ching!" + Trumpet fanfare.
   - Visual: Confetti explosion over the item.
   - Message: "Thank you for supporting the Kingdom!"
5. **Fail**: Gentle message "Transaction cancelled. No Robux charged."
