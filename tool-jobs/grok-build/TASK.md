# GB-PCK1 (12/12/2026)

REAL-PERSON QUESTION: when we sell the Windows build, can a buyer unpack index.pck and copy our story and art in one minute? Encryption needs a custom Godot export template built with a key.

GOAL: a tested script that builds the Godot 4.7.1-stable Windows x86_64 template_release with PCK encryption, on Ubuntu (WSL on the developer's laptop: i5-12500H, 8 GB RAM).

DO:
1. Write tools/build_windows_template.sh (bash, set -euo pipefail). It must:
   - install deps with apt: build-essential scons pkg-config mingw-w64 (print versions); switch x86_64-w64-mingw32-gcc/g++ to the posix variant via update-alternatives (non-interactive --set);
   - git clone --depth 1 --branch 4.7.1-stable https://github.com/godotengine/godot.git into $HOME/projects/godot-4.7.1 (skip if present);
   - read the key from $HOME/.forge-keys/pck.key (64 hex chars), refuse to run if missing or malformed, never echo it, export SCRIPT_AES256_ENCRYPTION_KEY from it;
   - run scons platform=windows arch=x86_64 target=template_release -j${JOBS:-3};
   - copy the result to $HOME/projects/forge-templates/forge-win-4.7.1-encrypted-release.exe and print its sha256 and size.
   - Never write the key or the binary inside the repo.
2. Write tools/BUILD-WINDOWS-TEMPLATE.md (max 40 lines): exact steps from zero on the laptop: wsl --install (admin, reboot), key generation (openssl rand -hex 32 > ~/.forge-keys/pck.key; chmod 600), running the script, setting the Windows Full and Windows Epic presets (encrypt_pck=true, custom_template/release path seen from Windows as \\wsl$\Ubuntu\home\<user>\projects\forge-templates\...), and that the same key must be given to the editor at export (Project > Export > Encryption key, or env GODOT_SCRIPT_ENCRYPTION_KEY). Say where the key must be backed up (outside the repo and outside OneDrive) and what happens if it is lost (old builds still run; new builds need the same key only for consistency, not compatibility).
3. TEST in your own environment: generate a THROWAWAY key, run the script end to end. Report: did it finish, wall time, -j used, binary size and sha256, and the last 15 lines of the scons log. If it cannot finish (time limit, RAM), report how far it got. Delete the throwaway key after.

CONSTRAINTS: do not edit export_presets.cfg or any game file. Commit only the two tools/ files and KET-QUA.md. No binaries, no keys in git. No plugins.
REPORT: tool-jobs/grok-build/KET-QUA.md with the TEST results above. Push to this branch. Then stop.
