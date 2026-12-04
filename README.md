# Town Top Menu Improve

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe), made from [DRH-Mods-Template](https://github.com/Tutez64/DRH-Mods-Template).

<!-- drh:show -->
Makes the town's top bar (the wooden scroll with the title, coins and gems) wider on both sides, with bigger coin and gem boxes, so even the largest coin amounts (up to 4.294.967.295) show in full, centered, instead of shrinking.

- **Coins** and **Gems**: Full (2.345.789) or Short (23.6k, 2.34m, 4.29b). Short keeps three digits and never rounds up.
- **Daily button**: on every town screen, a small daily box with a gem, left of the coins, opens the game's daily reward window (where you can also reroll it with gems), the same window as the game's own Home key on the town screen. Hover it for a tooltip, like the Crew Bonus one. Long titles such as WORLD MAP get a little smaller to make room for it.
- **Screen keys**: in town, your Move keys (the arrows and WASD by default) switch screens in the order of the buildings: Tavern, Training, Shop, Coliseum (once it is open), Storage. Right or up goes to the next one, left or down to the previous one. On the World Map they turn the map's pages instead. They do nothing while you type in the chat or a window is open, and nothing changes in dungeons. Turn them off in MODS.
- The Coliseum screen shows COLISEUM as its title (the game leaves the last screen's title there).

Display and shortcuts only: no reward, price or server exchange changes. The bar changes only while it is on screen, the numbers update only when your coins or gems change, and everything is given back when you leave town or turn the mod off.
<!-- /drh:show -->

## Changelog

### 1.0.1

- Fixed a thin gap that could split the top bar and the coin and gem boxes on screens where the game is scaled.

### 1.0.0

- First release: wider top bar, big centered coins and gems (Full or Short), a daily button and screen keys.

## License

GPL-3.0, see [LICENSE](LICENSE).
