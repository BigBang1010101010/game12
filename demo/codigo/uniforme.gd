extends RefCounted
class_name Uniforme
## Color del uniforme de cada escuela (solo el color; sin escudos ni logotipos).

const COLORES := {"Harvard": "8b1e2d", "Yale": "1b3a78", "Princeton": "e2781e", "Penn": "0b2a66", "Columbia": "8fbfe3", "Cornell": "b31b1b", "Brown": "4e3629", "Dartmouth": "00693e",
	"MIT": "8a8b8c", "Northeastern": "1a1a1a", "Navy": "0b2341", "Wisconsin": "c5050c", "Boston University": "cc0000", "Georgia": "ba0c2f", "Texas": "bf5700", "Minnesota": "7a0019",
	"Denver": "8b2332", "Syracuse": "f76900", "Washington": "4b2e83", "Sin afiliación": "555555"}

static func color(esc: String) -> String:
	return COLORES.get(esc, "3d4a5c")
