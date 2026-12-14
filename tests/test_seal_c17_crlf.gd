extends RefCounted

## T39 (Game Lab, 14/12/2026): on Windows, test_seal_c17_from_above.gd failed
## 10 times on 65a6f18 (Asus 12:21) while every walk line it printed did read
## "... E asked for seal_c17". The probe's stdout comes back from OS.execute
## with Windows line ends ("\r\n"), so after a split on "\n" each line keeps a
## trailing "\r" and no ends_with check can match. Exactly the 10 ends_with
## assertions failed (5 real walks + 3 + 2 falsify walks); the contains checks
## passed.
##
## This suite feeds the suite's own line reader a Windows-style probe output
## and asks for the same line a Linux run gives.

const C17 := preload("res://tests/test_seal_c17_from_above.gd")


func run(a) -> void:
	var reader = C17.new()
	var walks: Array = C17.FROM_ABOVE + C17.ALSO
	var lines: Array[String] = []
	for walk in walks:
		lines.append("T34 %s: E asked for seal_c17" % walk)
	lines.append("T34 PASSED")
	var unix := "\n".join(lines) + "\n"
	var windows := "\r\n".join(lines) + "\r\n"
	for walk in walks:
		var want := "T34 %s: E asked for seal_c17" % walk
		a.equals(reader._walk_line(unix, walk), want, "Linux probe output, %s" % walk)
		a.equals(reader._walk_line(windows, walk), want, "Windows probe output (CRLF), %s" % walk)
	# A lone "\r" (old Mac line end) never appears from Godot; only CRLF is checked.
