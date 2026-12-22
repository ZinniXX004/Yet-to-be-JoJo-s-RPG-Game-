extends RefCounted
## The colours of docs/DESIGN.md, in one place so every screen agrees.

const INK := Color("15120f")
const PAPER := Color("f3ecdd")
const REGULAR_FOE := Color("ff8a4c")
const ACCENTS := {
	"pc.jotaro": Color("6f9bff"),
	"pc.josuke": Color("ff8fb8"),
	"pc.kakyoin": Color("56c98a"),
	"pc.polnareff": Color("a9bccb"),
	"npc.dio": Color("f2c230"),
	"npc.diavolo": Color("f2616b"),
}


static func accent(combatant_id: String) -> Color:
	return ACCENTS.get(combatant_id, REGULAR_FOE)
