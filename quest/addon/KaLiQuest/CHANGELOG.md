# Changelog

## 0.9.8 (2026-12-28)

- A click on a quest opens its details on Blizzard's map again, as before 0.9.7.

## 0.9.7 (2026-12-28)

- Fixed: putting a quest in a group, or no longer tracking a quest, a recipe or an achievement from KaLi Quest, could make Blizzard's own tracker fail later in a fight and stop updating until a reload.
- Changed: a click on a quest opens Blizzard's map on the quest's zone, no longer on the quest's details. Opened on the details, the map ran as part of KaLi Quest until a reload, which can make it fail. The details are one click further, in the map's list, or in the quest's right-click menu.
- Updated for the game's build 71619.

## 0.9.6 (2026-12-21)

- A timed quest's time now shows in Blizzard's « Quest Timers » panel above the quests. Until now it showed only while something was tracked, such as a quest in one of your groups.
- While the game restricts addons (an encounter, a PvP match, or the restrictions forced for testing), clicking a quest opens it in Blizzard's quest details rather than the map, unless the map is already open, and the quest's menu leaves out « Open Quest Map ». Opening the map from an addon then made Blizzard's chat say that an addon's action had failed.
- Fixed: one error while drawing switched KaLi Quest's tracker off for the rest of the session. It is drawn again; after three errors in a row Blizzard's tracker comes back and a line says how to return (`/kq tracker on`).
- Fixed: a quest abandoned could be taken for turned in, and kept in its group, when a turn-in of it had come late earlier in the session.
- Fixed: just after accepting a quest, or at login, a row could glow as if it had progressed and take where you stood as the quest's place: the game names an objective a moment after giving it.
- Fixed: a quest item's button did nothing when the game gave the item's data late; a quest that had left the log while its menu was open could still be shared or abandoned from it.
- Fixed: after KaLi Quest's tracker was switched off, Blizzard's could stay off screen until the next quest event.
- Fixed: the game's « auto-track quests » setting could be lost after a session that ended without a logout (a crash): another character's first run took KaLi Quest's own value for the game's. It is kept for the account now.
- A popup the game offers while your quest log is empty now shows.
- **Questie:** its entries in a quest's menu take the right click, and are drawn as Questie draws them.
- Safer in a fight: a row's map button no longer asks Blizzard's own cache for its quest's kind. Asked from an addon, what the cache then made could later refuse Blizzard's tracker and map their protected actions.
- Fixed: a damaged saved file whose debug records aren't a table stopped KaLi Quest at every event.

## 0.9.5 (2026-12-20)

- Three instances new to the game (build 71427) are filed with the dungeons and raids: Hyjal Summit, The Barrow Deeps and Archimonde's Fall. Their quests went under the world's zones.

## 0.9.4 (2026-12-07)

- Safer while the game hides values from addons (in a fight, an encounter, a Mythic+ key, a PvP match): the events that carry hidden values reach the addon without them, where one could raise an error, as one did for a player as a fight started (KaLi's shared core).
- The bug report says what the game hides from addons: which of its restrictions are on, and which events came with hidden values since login. Each error it keeps says under which restriction it came.

## 0.9.3 (2026-12-02)

- A new character starts with a smaller tracker: 300 wide, 500 high, zoomed at 85 % (310, 530 and 100 % before). A character that has already run KaLi Quest keeps its own sizes; the options page's reset gives the new ones.
- **Questie:** right-clicking a quest also shows Questie's own entries for it, in a section of their own: focus, TomTom waypoint, show on map, hide icons, objectives, WoWHead link. They come from Questie at each click, so what Questie adds shows by itself. The **Questie** box, in the options page's new **Addon integration** section, turns them off. If Questie answers in an unexpected way, they're removed for the session with a line in chat, and the box says why.
- **Questie's tracker:** when it would show over KaLi Quest's, a popup asks which to keep: turn off Questie's (through Questie, which reloads the interface), turn off KaLi Quest's, or keep both, never asked again.

## 0.9.2 (2026-11-28)

- Lighter: the addon's events and its guarded calls no longer make anything each time (KaLi's shared core).
- Lighter: the tracker draws itself again at each of the game's quest, money and zone events, and that no longer makes anything when nothing changed (it made some 200 KB each time for a full log); what the game says of a quest is read once, as its own tracker does.

## 0.9.1 (2026-11-24)

- **No GitHub account?** The bug report's window gives KaLi's mail address under the GitHub link; a click selects it, to copy. A mail with the report becomes an issue, published without your address: you get its link, and the answers come back by mail, in your language. Once the report is copied, the window says to paste it into the issue or into your mail.
- The options page no longer has a diagnostics button: **Report a bug** is what you need there.
- The description: « Bugs and ideas » gives both ways to report, « Compatibility » names Spoken and Forever Quest Tint, and « Credits » honors the modders KaLi Quest owes, Questie's team and Kaliel.

## 0.9.0 (2026-11-23)

First public beta: every feature is in.

### Your groups

- A rewritten objective tracker: **Track** holds your own groups, the **Journal** the rest of your log, by category.
- Groups: create, rename, delete with undo, reorder, open one and close the others.
- Drag and drop for quests, groups and the Journal's bars; Ctrl+click acts on several quests at once.
- Shift+click tracks or untracks a quest; the game's tracking and your groups follow each other. Holding Shift or Ctrl over a quest says what a click will do.
- The Journal sorts your log's headers by their IDs, so the same way in any client language, and remembers which are open the same way.

### Find what you need

- Search and filters; markers; the quests of the area you're in; a glow on progress.

### Out of your way

- A padlock, locked by combat; four key bindings.
- Quest items, popups, timers, tracked recipes and achievements, as in Blizzard's tracker.
- Options in **Options > AddOns > KaLi Quest**, on a page of the addon's own: the tracker's switch, automatic tracking and its reset, and a **Tips** page under it. Also in the addon compartment, and with `/kq`.
- In **Edit Mode** the tracker is a frame of its own, as Blizzard's frames are: picked, dragged with snapping or moved with the arrow keys, with a place for each layout. One dialog holds all of its size and look, in folding sections, with **Revert Changes**, **Reset To Default Position** and **Defaults**. Its zoom alone sizes it, and its background's opacity is its own. Its size and look are set there only; the options page keeps the rest, with an **Edit Mode** button that opens Edit Mode with the tracker picked, as the gear's menu does.

### Safe with the game

- Blizzard's tracker comes back on an error, or when a section the addon doesn't draw fills.
- Blizzard's tracker keeps its own size, so its updates never run tainted by the addon, in a fight or out of one. KaLi Quest's tracker grows from the corner Blizzard's is held by.

### Bug reports

- **Report a bug** in the gear's menu, or `/kq report`: a link that opens a new issue, then the report to copy and paste into it, with a check that the game still has everything the addon uses and still answers as the addon expects. When it doesn't, a line in chat says so, once per game version, and the report keeps what it found.

### Languages

- French, English, German and Spanish (Spain's, and Mexico's with the game's own Mexican words); other clients get English.
- Each language reviewed:
  - The game's own words where the game has them: German calls the tracker « Questverfolgung » and Blizzard's « Questzielverfolgung », as the game does; French says « Recettes » for tracked recipes in the diagnostics; Spanish says « Recuadro » for the quest boxes' opacity.
  - The tips quote the menus they name.
  - Each language's own typography: French's no-break spaces before : ; ? !, its ’ and « »; English “ ”; German „ “; Spanish « » and ¿ ¡. The chat lines' colon follows your language.
  - The mouse buttons are drawn as the house editor's icons in the hints and the tips.
  - One language to a file, under `Locale/`.
