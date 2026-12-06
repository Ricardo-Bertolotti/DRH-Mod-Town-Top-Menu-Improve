# Town Top Menu Improve

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe), made from [DRH-Mods-Template](https://github.com/Tutez64/DRH-Mods-Template).

<!-- drh:show -->
Makes the town's top bar (the wooden scroll with the title, coins and gems) wider on both sides, with bigger coin and gem boxes, so even the largest coin amounts (up to 4,294,967,295) show in full, centered, instead of shrinking.

- **Coins** and **Gems**: Full (2,345,789) or Short (23.6k, 2.34m, 4.29b). Short keeps three digits and never rounds up.
- **Thousands**, for Full numbers: Comma (2,456,789, the default), Dot (2.456.789) or Space (2 456 789).
- **Decimal**, for Short numbers: Dot (45.6k, the default), Comma (45,6k) or Space (45 6k).
- **Unit space**, for Short numbers: a space before k, m or b. Off (the default), Round (only numbers with no decimals: 100 k, 10,5k), Decimals (only the others: 100k, 10,5 k) or Both (100 k, 10,5 k).
- **Daily button**: on every town screen, a small daily box with a gem, left of the coins, opens the game's daily reward window (where you can also reroll it with gems), the same window as the game's own Home key on the town screen. Hover it for a tooltip, like the Crew Bonus one. Long titles such as WORLD MAP get a little smaller to make room for it.
- The Coliseum screen shows COLISEUM as its title (the game leaves the last screen's title there).

Display only: no reward, price or server exchange changes. The bar changes only while it is on screen, the numbers update only when your coins or gems change, and everything is given back when you leave town or turn the mod off.
<!-- /drh:show -->

## Changelog

### 2.1.0

- The Separator setting is now two: Thousands for Full numbers and Decimal for Short ones, so each can be set on its own (Space with a comma decimal: 2 456 789 and 45,6k). Defaults: Comma and Dot.
- New Unit space setting: a space before k, m or b in Short numbers, for round numbers (100 k), numbers with decimals (10,5 k), both or none. Off by default.
- Built for DRH 20 and API 1.7.

### 2.0.0

- Fixed the gap in the middle of the top bar on some graphics cards (the stretched middle is now a small picture).
- New Separator setting: Comma (default), Dot or Space.
- Screen keys moved to their own mod, Town and Map Quick Navigation.

### 1.0.1

- Fixed a thin gap that could split the top bar and the coin and gem boxes on screens where the game is scaled.

### 1.0.0

- First release: wider top bar, big centered coins and gems (Full or Short), a daily button and screen keys.

## License

GPL-3.0, see [LICENSE](LICENSE).
