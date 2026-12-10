# Changelog

## 0.1.4

- Match BetterBags’ search appearance with a dark overlay instead of fading the entire item cell.
- Keep confirmed matches bright; dim unresolved cached results while preserving their uncertainty state and incomplete-search warning.
- Reset search decoration correctly when clearing the query or reusing item cells.

Search matching rules, saved settings, category layout and read-only inventory behavior are unchanged.

## 0.1.3

- Updated BetterBags 0.9.7 compatibility and offline bank layout handling.
- Improved category-selector layout and scrolling.
- Added an unboxed cyan `$` shortcut beside BetterBags’ native bag-header controls, matching their spacing and hover appearance.
- Kept the shortcut highlighted while hovered through bag redraws.

This remains a read-only, current-character viewer of Syndicator’s cached bank data. Syndicator is required; BetterBags is optional. No remote deposits, withdrawals or other inventory actions are provided. Existing settings and internal addon identifiers are preserved.
