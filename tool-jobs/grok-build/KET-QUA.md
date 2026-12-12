# GB-MU2 (12/12/2026)

Changed `scripts/app/music_pack.gd` only.

- Added `versioned_url(href)`. `""` stays `""`. Any other href gets `?v=<pack_key()>`, or `&v=<pack_key()>` when it already contains `?`.
- `_resolve_url` returns `versioned_url(str(js_result))`. The harness override `url` is still returned as given.

A browser or CDN that kept the old body for `music.pck` cannot answer the new URL. `PACK_KEYS` still only name the local cache file.

Tests not edited. No other file. No plugins.

Godot 4.7.1: NOT RUN (no `godot` binary on this machine). No TESTS line.

Static check of the same source assertions as `tests/test_music_pack_url_version.gd`: the body of `_resolve_url` contains `versioned_url(` and does not contain `return str(js_result)`.
