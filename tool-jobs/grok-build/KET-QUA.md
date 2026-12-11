GB-EOS1

scripts/app/eos_achievement_backend.gd (RefCounted): _init(sdk=null, list_path=res://data/achievements.json). unlock(game_id) maps id to eos_id. Returns false and does not call sdk.unlock when sdk is null, lacks is_logged_in / product_user_id / unlock, is not logged in, or the id is unknown. Otherwise returns bool(sdk.unlock([eos_id])).

scripts/app/main.gd boot(): only when AchievementTracker.enabled(), load that script and achievements.set_backend(new(null)) before achievements.boot. itch builds never load it. SDK is null; no plugin.

CHECK: no Godot 4 binary (PATH, /usr, /opt, /home, /agent). NOT RUN.
tests/ not edited. No plugin, addon, or download. No pull request.
Pushed to claude/eos-backend.
