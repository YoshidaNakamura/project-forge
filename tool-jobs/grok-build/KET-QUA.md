GB-MS3

scripts/app/main.gd:720-723 _on_intro_finished still reads ended_by_skip() before _drop_intro(). note(INTRO_SKIPPED) only when that is true and from_title is false.

Title replay (_start_intro(true)) skip no longer sends m9. First-run skip still sends one. SITE unchanged. tests/ not edited.

Godot: NOT RUN. No godot binary (command -v godot, godot4, and a search under /opt /usr /home /agent).
