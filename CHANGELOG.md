# Iemon Crew

## 1.11.1

- **Windows stay open through loading screens.** Zoning or entering an instance no longer closes the Iemon Crew window or an open mini-game. Escape still closes them as before.

## 1.11.0

- **Professions: where to get each recipe.** A recipe's details now have a **Where to get the recipe** section, between the materials and who can craft it. It covers:
  - the recipe item (hover it for the item tooltip);
  - vendors, with their zone or dungeon, faction (Alliance/Horde) and whether the recipe is limited stock;
  - trainers;
  - drops, with the creature, its dungeon or zone, and the drop chance;
  - chests and containers, quest rewards, and world drops.

  Hover a vendor or trainer line for the full details. The data comes from ForeverDB.

  Some recipes, such as the newest Forever-only recipes and the Argent Dawn plans, aren't in ForeverDB yet. Those show the recipe item, so you can look for it on the Auction House.
- **Movable window:** drag the window by its title bar or any empty spot. It reopens where you left it, also after a reload. Escape still closes it. `/iemon reset` puts it back on the left side. The window no longer pushes the game's other panels aside, and it opens the same way in combat.

## 1.10.1

- The **Gambling** tab is now called **Games** (German: "Spiele"). It holds the death rolls and the Mini-games menu.

## 1.10.0

- **Battleships:** a new game for two players. Each side has a 10x10 grid and five ships (5, 4, 3, 3 and 2 squares). Press **Shuffle** until you like where your fleet is, then **Ready**. Players take turns firing one shot each and see a hit, miss or sunk ship. The first to sink the whole enemy fleet wins.
  - Play the computer, which hunts around its hits, or challenge a guild member who has the addon.
  - **Fair play:** your fleet stays hidden until the game ends. At the start, each side sends a sealed code of its layout. At the end, both fleets are revealed and every hit-or-miss answer is checked against that code. If an answer was false, the result doesn't count.
  - Open it with `/iemon ships`.
- **Rock paper scissors:** best of three, and a round where both pick the same is replayed. Play the computer or a guild member. Each pick stays sealed until both players have chosen, so nobody can wait to see the other's pick. Open it with `/iemon rps`.
- **Mini-games menu:** the Gambling tab's tic-tac-toe button is now a **Mini-games** menu with all three games. Each game keeps its own won/lost/drawn record against each opponent.
- **Flight hint:** the hint on long flights now names all three games (`/iemon ttt`, `/iemon ships`, `/iemon rps`).
- German texts for everything new ("Schiffe versenken", "Schere, Stein, Papier").

## 1.9.2

- **Spell checks:** known recipes and spells are now checked with the current spellbook API. The old call is only used as a fallback on clients that lack the new one.
- **Calendar:** values the game may hide from addons (for example during combat) are checked before they are read. Reading them no longer risks a Lua error.
- **Tooltips:** titles, item lists and the second-role setup use the documented call forms. The text and colours stay the same.
- **Code check:** the addon was checked with the WoW API and WoW Lua language servers, and it passes both with no warnings.

## 1.9.1

- **Combat:** opening the window in combat no longer goes through the game's panel manager, which can block addon actions in combat. The window just shows where it is.
- **Robustness:** a broken or unreadable message from another member's addon (for example an old or modified version) is dropped instead of raising a Lua error. `/iemon sync` says how many there were and from whom.
- **Performance:** gambling rolls are only read from system chat while a game exists, instead of every system message all the time.
- **Saved data** now carries a layout version, so future updates can convert old data safely.
- **Tic-tac-toe:** Escape closes its window, like other windows.
- **AddOns list:** the addon shows under the "Guild" category, with a link to its website.

## 1.9.0

- **Tic-tac-toe** for waiting time on flights and in dungeon or raid breaks: a small window you can move anywhere and keep open. Open it with `/iemon ttt` or the button in the Gambling tab.
  - **Multiplayer:** challenge any guild member who is online with the addon. They get a sound and a chat line, and the window opens for them (except in combat). Whoever challenges plays X and starts.
  - **Against the computer** when nobody's around. It takes turns starting and makes a mistake now and then.
  - Your record against each opponent is kept (won, lost, drawn). Giving up counts as a loss. A game ends without a result if the other player goes offline.
  - Both sides check every move, so nobody can play out of turn or for someone else.
  - On the first flight of a session, a chat line suggests a round. You can turn this off in the settings.

## 1.8.0

- **Raid Prep:** updated with datamined information about the Forever raids.
  - **Bosses** come from the game's own encounter list, in its order. Barrow Deeps: **Chillhowl** replaces Deepscar Matriarch from the BlizzCon demo. The likely final bosses (Sonya Darkhallow, The Wild King) are marked.
  - **Boss abilities:** hover a boss marked (?) to see its datamined abilities, for example Anara Chillwind's Starfall or The Wild King's area fear.
  - **About this raid:** entrances and routes (Barrow Deeps: Mount Hyjal, Winterspring, Blackmaw Hold), final boss, and the Onyxia attunement.
  - **Every row has a "Why":** each flask, elixir and potion says what it gives and who it's for, for example "+40 fire damage (fire mages, warlocks)".
  - **Protection potions point to the boss that needs them**, for example arcane for Anara Chillwind's Starfall, shadow for Kathris, nature for Gharalis' Rotting Spit. Greater Firepower is marked for Elder Minderel, who takes extra fire damage.
  - **New rows:** the four Forever "Natural" flasks (bonus in Hyjal and Barrow Deeps) and the Brooch of the Wardens (opens Vord'anaar Prison).
  - Plain Anti-Venom is gone: it only cures poisons up to level 35.
  - Abilities are datamined and untested, and creature types are still unconfirmed (marked "?"). Both may change when the raids open.

## 1.7.0

- **Setup check:** if something the addon needs is missing, a window says what and how to fix it, instead of Lua errors.
  - **Missing libraries** (for example after installing the GitHub "Source code" zip instead of the CurseForge download) or the **wrong game client**: the addon stays off until it's fixed, and opening it shows the check again.
  - **ForeverDB missing or disabled:** a warning, since only the attunement quest chains need it. When it's disabled, one click enables it and reloads.
  - A game feature the client lacks (calendar, professions, settings page) is named with the part that won't work.
  - Warnings can be hidden with "Don't show again". `/iemon check` runs the check at any time.
  - Opening the window outside the guild shows the same window instead of a chat line.

## 1.6.1

- **Polls:** the Invite button no longer covers the Delete button, and a long "... voted" line wraps instead of running off the panel.
- **Characters:** the name column is wider, so long names show in full.
- **Classes & Roles:** the second-role marker is shorter ("(2nd role)") and no longer runs into the level and GearScore.

## 1.6.0

- **Demo mode:** `/iemon demo` fills the window with an invented guild (members, characters, professions, raid sign-ups, polls, calendar events and gambling results), for screenshots without real players in them.
  - While it runs nothing is sent or saved: no sync, no guild chat, no invites, no rolls, and your guild's real data is left as it was.
  - `/iemon demo` again reloads the UI and everything is back.

## 1.5.0

- **Polls:** raid sign-ups have an **Invite** button. It invites everyone who answered "Coming" and is online, tanks first, then healers, then damage.
  - Shift-click also invites "Late / maybe".
  - A party only holds five, so the first invites go out at once. As soon as someone joins, the party becomes a raid and the rest are invited.
  - Members who are offline or already in your group are skipped; the offline ones are listed in chat.
  - The button shows how many it will invite. Hover it to see the counts.
  - Only the group leader, or a raid assistant, can invite.

## 1.4.1

- **Characters:** the attunement column now shows one light per tracked attunement: green = done, yellow = in progress, red = not started.
  - Hover a row to see which light is which, with the step count.

## 1.4.0

- **Characters:** Tier 0.5 (Dungeon Set 2) quest chain, shown like the attunements.
  - The list shows "T0.5" in green when finished, "T0.5 12/29" while in progress, grey when not started.
  - The character panel shows the step each character is on right now and its objectives, read from their quest log, or "ready to turn in".
  - Hover it for your own 29 steps, done and not done.
  - New filter: Tier 0.5 finished, in progress or not started.

## 1.3.1

- **Roster:** the role and second-role dropdowns line up with the text above them and no longer touch the panel edge.

## 1.3.0

- **Roster:** each member can have a second role (for example a healer who also plays damage). Pick it in the second dropdown next to the role. The roster shows both role icons, the main one larger.
- **Classes & Roles:** members with a second role are also listed under that role, marked "(second role)", and the header counts them separately ("Damage (8 + 2 second role)"). Class counts, raid sign-ups and the calendar keep using the main role.
- Works together with older versions of the addon: they keep the main role and ignore the second.

## 1.2.2

- **Raid Prep:** every useful consumable and item has its own row (each flask, elixir, protection potion and cleansing potion), each with how many members have it and can craft it. The "Why" column only says what it helps against.
- **Raid Prep:** names always come from the game by item ID, in your client's language.

## 1.2.1

- **Professions:** material names show right away. Before, the first time a recipe was opened its materials could show as "item:12345" until the tab was opened again. The window now redraws as soon as the game has loaded the names (Raid Prep item names and attunement quest names too).

## 1.2.0

- **Key binding:** open Iemon Crew with a key of your choice.
  - At login or reload, if no key is set, a small window offers to set one: click "Set key" and press the key (Shift, Ctrl and Alt combinations work). If the key already does something else, it tells you what, and you press it again to use it anyway.
  - "Don't ask again" stops the question. The setting "Ask for a key at login" turns it back on.
  - Set or change the key any time in the settings, under Esc > Options > Key Bindings > AddOns, or with `/iemon key`.
- **Settings:** everything is in the game's own options window (Esc > Options > AddOns > Iemon Crew), like other addons.
- **Character details:** a new page in the settings shows values the game knows about your character but the character pane doesn't: hit and spell hit bonus, weapon skill, defense, dodge, parry and block, armor reduction against a raid boss, resistances, mana regeneration while casting, run speed, durability and more. It updates live while open.
- **Professions:** the learned/missing filter can now show the recipes of any guild character ("Learned by ...").

## 1.1.0

- **Minimap button:** left-click opens the window, right-click opens the settings. The tooltip shows who's online, open polls and running games.
  - It's a standard LibDBIcon button, so Leatrix Plus, MinimapButtonButton, SexyMap, ElvUI and similar addons can collect, hide or move it.
  - Turn it off in the settings or with `/iemon minimap`.
  - The button shows the guild tabard.
- **Deutsch:** the addon now speaks German on German clients.
  - Names of items, quests, recipes, professions, classes and raids come from the game itself, in your client's language.
  - Common words (Close, Tank, Healer, Status and so on) use the game's own translation, so they match the rest of the UI in any language.
- **Professions:**
  - Each recipe shows the materials it needs and how many of each you have in your bags and bank.
  - New filter: learned by me, missing for me (in your own professions), or nobody in the guild has it.
  - Click a category header to open or close it; shift-click opens or closes them all. Which ones are closed is remembered.

## 1.0.0

First release, for WoW Forever.

- Guild & Communities style window: guild tabard, guild panel and icon tabs.
- **Roster:** roles, mains and alts, notes and officer notes.
- **Characters:** level, item level, GearScore, both specs and attunement progress.
- **Professions:** who can craft raid recipes: the legendary, epics, consumables and enchants.
- **Raid Prep:** boss types, useful gear and consumables per raid, and who has them.
- **Classes & Roles:** the guild's class and role spread.
- **Raids & Events:** calendar events, raid resets and lockouts.
- **Polls:** raid sign-ups by role and guild polls.
- **Gambling:** death rolls and cross rolls, who owes whom, and a leaderboard.
- Syncs with every guild member online, and tells you when a newer version is out.
