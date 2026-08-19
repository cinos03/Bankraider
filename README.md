# Bankraider

Bankraider is a WoW 1.12 / TurtleWoW addon built for two-account farming setups.

Its main job is to keep your farming group ready on a bank alt or parked helper character:

- invites your main character when they are not in the group
- converts the party to a raid
- promotes your main to assistant
- sets loot to Free For All
- optionally performs a light anti-AFK movement every 5 minutes

## Intended use case

This addon was made for runs like Zul'Farrak crocolisk farming on a second account.

Example workflow:

1. Log onto the alt that will hold group leadership.
2. Set your main character's name in Bankraider.
3. Start Bankraider monitoring.
4. Bankraider invites your main, converts to raid, promotes the main, and sets loot to FFA.
5. Your main enters ZF and farms crocs.
6. When the main leaves the instance and/or group, the alt automatically invites the main back and rebuilds the setup.

This makes it easy to repeatedly reset and reform the group without manual invites every run.

## Features

- Automatic reinvites for your configured main character
- Automatic party-to-raid conversion
- Automatic assistant promotion for the main character
- Automatic Free For All loot setup
- Simple GUI for configuring the character name and toggling the addon
- Slash commands for start/stop/setup
- Optional anti-AFK behavior using a tiny turn input
- Saved settings between sessions

## Installation

1. Copy the `Bankraider` folder into `Interface\AddOns\`
2. Make sure the final path is:
   `Interface\AddOns\Bankraider\`
3. Start the game or reload the UI with `/reload`

## Quick start

1. Log onto the alt/account that will control the group.
2. Type `/br` to open the Bankraider window.
3. Enter your main character name.
4. Click `Start`.
5. Invite flow will be handled automatically from there.

## Slash commands

- `/br` or `/bankraider` - toggle the GUI
- `/br start` - start monitoring
- `/br stop` - stop monitoring
- `/br char <name>` - set the main character name
- `/br debug` - print debug information

## Notes

- The addon is designed around the alt being the character running Bankraider.
- Your main must be spelled exactly as it appears in game.
- Promotion and loot setup happen after the main is present in the raid.
- Anti-AFK does a very brief turn, despite the UI label mentioning a jump.

## Files

- `Bankraider.lua` - addon logic
- `Bankraider.xml` - GUI definition
- `Bankraider.toc` - addon metadata
