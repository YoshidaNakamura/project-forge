GB-PG1. Only scripts/app/milestone_ping.gd changed, plus this report. Godot is not installed in this cloud image, so the file was not parsed and the suite was NOT RUN.

Line 8: header says never from a page served by the developer's own machine.
Line 37: host_for_test, null asks the browser.
Lines 56-57: enabled() is also false when local_host(page_host()). An empty host stays on.
Lines 63-71: page_host() lower-cases host_for_test when it is not null. Otherwise it reads location.hostname with JavaScriptBridge.eval(..., true) only when OS.has_feature("web"). A null answer is "". A desktop engine, even with web_forced = 1, does not call the bridge.
Lines 76-93: local_host() is case-insensitive. True for localhost, a name ending in .localhost, 0.0.0.0, ::1, [::1], and an IPv4 of four octets 0-255 that starts with 127.

test_milestone_ping_local.gd, from the source:
- Local: localhost, LOCALHOST, 127.0.0.1, 127.0.0.53, [::1], ::1, forge.localhost, 0.0.0.0.
- Not local: html-classic.itch.zone, gsmstudio.itch.io, itch.io, notlocalhost.com, localhost.evil.com (it ends in .com), example.com, 1270.0.0.1 (the prefix is 1270. not 127.), and "".
- For localhost, 127.0.0.1 and [::1], site is set, web_forced is 1 and the demo is on, so enabled() is false only because the host is local. note(BEGAN) returns false before the sender (BEGAN is 1). _sent stays 0.
- html-classic.itch.zone is not local, so enabled() is true, note(BEGAN) is true, and one URL is sent.
- Host "" is not null, so page_host() is "" and local_host is false, so enabled() stays true.
- Html-Classic.Itch.Zone: page_host() is html-classic.itch.zone.

test_milestone_ping.gd never sets host_for_test, so on a desktop engine page_host() is "" and local_host is false. enabled() is the previous condition. SITE is still gsmstudio (line 13). An empty site still fails before page_host(). url_for, note, reset_for_test and main.gd were not edited, so the URL shape, one ping per milestone, desktop / non-demo / store, and the main wiring assertions still hold.

Unsure: 127.1 is not local (four octets are required). An octet with a leading plus passes is_valid_int. Only ::1 and [::1] count, not the long IPv6 form.
