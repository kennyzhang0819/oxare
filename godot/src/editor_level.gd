class_name EditorLevel
# Small helpers for making and naming levels, shared by the admin panel and the editor.


static func blank() -> Dictionary:
	var out := {"id": free_id("new-level"), "name": "New Level", "hidden": true, "pieces": []}
	for q: Array in [["start", 0.0], ["slab", 0.0], ["goal", -12.0], ["slab", -12.0]]:
		var p := Level.new_piece(q[0], 0, 0, q[1])
		if q[0] == "slab":
			p.d = 8.0
		out.pieces.append(p)
	return out


# The next free id after `id`: a number's next one along, else a "-copy" of it.
static func free_id(id: String) -> String:
	var taken := {}
	var highest := 0
	for l in Levels.list:
		taken[l.id] = true
		if l.id.is_valid_int():
			highest = maxi(highest, l.id.to_int())
	if not taken.has(id):
		return id
	if id.is_valid_int():
		return str(highest + 1).pad_zeros(id.length())
	var out := id + "-copy"
	var k := 2
	while taken.has(out):
		out = "%s-copy-%d" % [id, k]
		k += 1
	return out
