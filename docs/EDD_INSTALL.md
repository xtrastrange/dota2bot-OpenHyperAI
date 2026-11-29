# edd's AI v0.0.4 — Windows setup

1. Download and extract the full release ZIP outside your Steam installation.
2. Close Dota 2. Right-click Install-edd-AI.cmd and Run as administrator. Press Enter to accept the confirmed default E:\SteamLibrary\steamapps\common\dota 2 beta (or enter a different installation folder), then choose 1. Selecting an option starts that operation; option 3 exits.
3. The installer moves the original local bots directory and game/Customize to game/dota/edd-ai-backups. It preserves a workshop symlink as a directory entry rather than changing its target. It copies the fork into the original local bot path and creates separate edd Customize settings.
4. To update, extract the newer release to a new directory and run its installer, option 1. Existing edd Customize settings are retained. To return to the original, use option 2. Removed edd files are archived for safety, not permanently deleted. The original Workshop subscription is untouched. Do not run the original quick-install script while edd is active.
5. Only one local FretBots installation is active at once. For edd, use All Pick, Local Host, Local Dev Script on both teams, enable cheats, then during hero selection enter:

    sv_cheats 1; script_reload_code bots/fretbots

   Verify .edd default names and the edd's AI welcome message. For original play, restore first and use the original lobby settings.
6. Follow DIAGNOSTICS.md for logging. Start with a short console check before the full 5v5 match.

## Notes
The original upstream version is intentionally retained in its version module for FretBots compatibility. The fork version is in EDD_VERSION.txt and its welcome message. Diagnostics retain schema version 0.0.1.
The installer does not modify game binaries or Workshop files. It requires write access to the Steam folder. It stops on unexpected folder states and attempts to roll back directory moves on errors. Keep backups until restoration is confirmed. Previous versions were installed on Windows; v0.0.4 still requires local runtime verification.
