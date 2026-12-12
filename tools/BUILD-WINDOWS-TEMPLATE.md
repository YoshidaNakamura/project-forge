# Windows template with PCK encryption (Godot 4.7.1-stable)

Admin PowerShell, then reboot if Windows asks:

    wsl --install

In Ubuntu, back the key up outside this repo and outside OneDrive (password manager, or a USB that stays offline):

    mkdir -p ~/.forge-keys
    openssl rand -hex 32 > ~/.forge-keys/pck.key
    chmod 600 ~/.forge-keys/pck.key

From the project-forge checkout, as your user (the script calls sudo for apt only):

    bash tools/build_windows_template.sh

Default `-j3` matches this laptop (8 GB). Override with `JOBS=2 bash tools/build_windows_template.sh`. The script installs build-essential, scons, pkg-config and mingw-w64, switches x86_64-w64-mingw32-gcc and g++ to the posix variant with `update-alternatives --set`, reads the key without printing it, clones Godot 4.7.1-stable into ~/projects/godot-4.7.1, installs the Direct3D 12 dependencies that target turns on, and runs `scons platform=windows arch=x86_64 target=template_release`. It copies ~/projects/forge-templates/forge-win-4.7.1-encrypted-release.exe and prints sha256 and size. The key and the exe stay out of the repo.

Windows Full and Windows Epic: set encrypt_pck=true and custom_template/release to:

    \\wsl$\Ubuntu\home\<user>\projects\forge-templates\forge-win-4.7.1-encrypted-release.exe

Set an include filter (for example *.gd,*.json,*.tscn,*.png,*.webp,*.ogg) or Godot encrypts nothing. Official templates cannot decrypt a locked PCK. Give the editor the same key at export: Project > Export > Encryption key, or env GODOT_SCRIPT_ENCRYPTION_KEY.

If the key file is lost, old builds still run. New builds need the same key only for consistency with a template already compiled with it, not for compatibility: compile a new template with a new key and those new exports run; games already shipped keep running without the file.
