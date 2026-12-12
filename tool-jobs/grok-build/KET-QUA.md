# GB-PCK1 (12/12/2026)

A Windows build sold today can be unpacked in about a minute. Windows Full and Windows Epic set `binary_format/embed_pck=true` and do not set `encrypt_pck`, so the pack sits inside `ProjectForge.exe` in the clear. Official export templates cannot decrypt an encrypted PCK. The script below builds the custom `template_release` that encryption requires. An empty include filter still encrypts nothing, and the key is compiled into the exe, so this blocks a casual unpack rather than a determined search of the binary.

`export_presets.cfg` was not edited. The key file and the exe were not committed.

## Script

`tools/build_windows_template.sh` installs build-essential, scons, pkg-config and mingw-w64, switches MinGW gcc/g++ to posix with `update-alternatives --set`, reads `$HOME/.forge-keys/pck.key` (64 hex characters, never printed), clones Godot `4.7.1-stable` into `$HOME/projects/godot-4.7.1`, installs the Direct3D 12 dependencies that target turns on, and runs `scons platform=windows arch=x86_64 target=template_release -j${JOBS:-3}`. It copies `$HOME/projects/forge-templates/forge-win-4.7.1-encrypted-release.exe` and prints sha256 and size. Steps are in `tools/BUILD-WINDOWS-TEMPLATE.md` (25 lines).

## Test

Ubuntu 24.04.5, 4 CPUs. About 5 GB was available, so the run used `JOBS=2` (the script default remains 3, for the 8 GB laptop). An 8 GB swap file was added; swap used stayed 0 B. No OOM.

Refuse checks, before the compile: missing key file exits 1; a short key exits 1. Neither case prints the file contents.

Throwaway key: 64 hex characters, mode 600, outside the repo. Deleted after the test. It does not appear in the scons log or in the files committed here.

Versions the script printed:

```
build-essential 12.10ubuntu1
gcc gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
g++ g++ (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0
scons v4.5.2.120fd4f633e9ef3cafbc0fec35306d7555ffd1db, Tue, 21 Mar 2023 12:11:27 -0400, by bdbaddog on M1DOG2021
pkg-config 1.8.1
mingw-w64 11.0.1-3build1
mingw x86_64-w64-mingw32-gcc (GCC) 13-posix
thread model posix
```

SCons also printed `*** IMPORTANT: Compiling Godot with custom SCRIPT_AES256_ENCRYPTION_KEY set as environment variable.` and did not print the key.

The compile finished. SCons time `00:35:27.56`. That invocation's wall time was 2169 seconds, including apt, the clone, and the Direct3D 12 download. Bash then stopped with `syntax error near unexpected token fi` because the script file was saved while that process was still reading it, after the link and before the copy. The exe was already at `~/projects/godot-4.7.1/bin/godot.windows.template_release.x86_64.exe`.

The script on disk was run again with the same key and `JOBS=2`. Exit 0 in 11 seconds. SCons reported `` `.' is up to date `` (`INFO: Time elapsed: 00:00:06.91` on that pass) and the script copied the exe.

```
output /home/ubuntu/projects/forge-templates/forge-win-4.7.1-encrypted-release.exe
79d5bec259a3762dd71375739f0caea2449ef09db91e12f255dfb5b385c9accd  forge-win-4.7.1-encrypted-release.exe
size_bytes 96728576
```

`file` reports `PE32+ executable (GUI) x86-64, for MS Windows`. The path is outside the git repo. A second run after the version line was corrected also exited 0 and printed the same sha256 and size. The console wrapper was linked too (`godot.windows.template_release.x86_64.console.exe`, 184832 bytes) and was not copied; the task names one output file.

Last 15 lines of the compile log:

```
Generating servers/rendering/renderer_rd/shaders/environment/voxel_gi_sdf.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/giprobe_write.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/half_inc.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/oct_inc.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/samplers_inc.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/scene_forward_aa_inc.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/scene_forward_gi_inc.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/scene_forward_lights_inc.glsl.gen.h ...
Generating servers/rendering/renderer_rd/shaders/scene_forward_vertex_lights_inc.glsl.gen.h ...
Linking Static Library bin/obj/modules/msdfgen/libmsdfgen_builtin.windows.template_release.x86_64.a ...
Ranlib Library bin/obj/modules/msdfgen/libmsdfgen_builtin.windows.template_release.x86_64.a ...
Linking Program bin/godot.windows.template_release.x86_64.exe ...
Linking Program bin/godot.windows.template_release.x86_64.console.exe ...
scons: done building targets.
INFO: Time elapsed: 00:35:27.56
```

Non-blocking warnings: `gendef`/`dlltool` were not on `PATH`, so the Direct3D install skipped MinGW PIX import libraries (`use_pix` stays off). WinRT, AccessKit and ANGLE were not installed; Godot disables those drivers and continues. The link succeeded with D3D12 enabled.

The editor export was not run. There is no Windows Godot editor in this environment, and the presets were left unchanged.
