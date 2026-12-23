# Rules specification (source-derived)

This is the initial rules baseline extracted from the separately held original game's `blackmonday.pas` and `help.txt`. Those source files are not included in this repository. The source implementation is authoritative. Where code paths disagree, the discrepancy is recorded for a deliberate decision rather than silently copied.

## Match setup

- Player count: 2–8 in the registered path; the registration flag restricts the unregistered path to 2 players.
- Starting cash: $25,000 per player.
- All six prices start at $1.00.
- Assets, in source roll order: Gold, Commodities, Industry, Real Estate, Transportation, Petroleum.
- The setup asks for market rolls per player in each market batch and a buy/sell count. Source defaults are 5 rolls per player per batch and a value of 7 for buy/sell cycles; unregistered limits are lower. The source increments the buy/sell setting by one, so the default produces 8 total trading windows.

## Market event

Each player takes a turn to initiate one event. The event independently selects:

1. A fixed change amount: $0.05, $0.10, $0.15, $0.20, or $0.25.
2. Up, down, or dividend.
3. One of the six assets.

For an up or down event, add or subtract the selected dollar amount from the asset's price. The amount is a fixed number of cents per share, not a percentage of the current price.

For a dividend event, if the asset price is at least $1.00, each player holding that asset receives `shares × selected amount` in cash. No dividend is paid below $1.00.

After a market event, the source checks for a split or crash:

- If price is greater than $1.95 (including a move to or past $2.00), double every player's shares in that asset and reset its price to $1.00.
- If price is below $0.05 (including a move to $0.00), clear every player's shares in that asset and reset its price to $1.00.

## Trading phase

The match opens with a trading window. Each player gets an individual buy/sell turn at current prices. Purchases and sales use whole shares. The source allows a player to enter a quantity and checks affordability or shares held. Price changes do not occur during this trading phase. After all players finish trading, each player takes the configured number of market rolls in turn. Another trading window follows unless all configured windows are complete. The final trading window is also followed by a market batch before the match ends, as in the source flow.

## Match end

After the final market batch, calculate each player's net worth as cash plus current share value across the six assets, then rank by net worth descending. The source swaps players only when the earlier player's value is strictly lower; equal values retain their existing player order and are displayed at sequential places. There is no additional tie-break rule or shared-rank label.

## Presentation identity to preserve

- Shared, unpredictable market events that affect all players.
- Clear separation between market activity and trading turns.
- The strong reversals created by dividends, splits, and crashes.
- Hot-seat player handoff and visible leader / standings information.
- An energetic stock-market tone, updated with a more legible, less interruptive interface.

## Source inconsistencies and questions

These are not canonical rules decisions yet; they are implementation issues to resolve against the source's repeated pattern and any recovered design notes:

- Split checks are repeated across six blocks and use a `> 1.95` threshold. A central rule should use integer cents and define the threshold as a split at $2.00 or greater.
- Crash checks use `< 0.05`, meaning a down move to $0.00 triggers the crash. Define zero-price behavior explicitly.
- Several crash display paths load the Gold zero-price image for other assets. This appears visual-only.
- Save records include some round/cycle fields, but load does not restore the current roll/round position and resets turn state. Save/resume needs a new complete, versioned format.
- The code has duplicated dividend/split/crash implementations. At least one asset valuation expression appears to use the wrong price. Centralize calculations and audit each asset against one shared rule.
- A source expression uses random 5–25 cent amounts for dividends as well as price movement. Preserve this unless evidence indicates otherwise.
- Exact registered and unregistered limits and the meaning of the “round” prompts should be confirmed from full source and recovered documentation before production lock.

## Engineering representation

Represent prices as integer cents (for example, 100 = $1.00), cash in integer cents, and shares as non-negative integers. This avoids floating-point drift and makes the source's fixed-cent rules explicit. Persist a schema version, full match configuration, phase, active player, roll progress, asset prices, player cash, and portfolios.
