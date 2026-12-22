extends SceneTree
# Writes every synthesized sound and tune to a file for the web build, which has no spare thread to make them.
# Run by tools/build_web.py before exporting; the files are not committed.

func _init():
	var sfx = load("res://sfx.gd")
	var music = load("res://music.gd")
	var failed = 0
	for cue in sfx.CUES: failed += keep("sfx_"+cue,sfx.build(sfx.CUES[cue]))
	for id in music.TUNES: failed += keep("music_"+id,music.build(id))
	print("baked %d sounds, %d tunes, %d failed" % [sfx.CUES.size(),music.TUNES.size(),failed])
	quit(1 if failed else 0)

func keep(id,stream):
	return int(ResourceSaver.save(stream,"res://web/%s.res" % id,ResourceSaver.FLAG_COMPRESS)!=OK)
