class_name Pal
extends RefCounted
## Maze Mice palette: a storybook garden. The four blueprint tokens are MINT,
## CHEESE, BLUE and PAPER; everything else is derived. Text is dark ink on
## light, or white on a deep colour - checked for contrast.

const MINT := Color("8BC7A2")
const CHEESE := Color("EFC36C")
const BLUE := Color("6E8FA8")
const PAPER := Color("FFF4E3")

const MINT_DEEP := Color("3E7D57")
const CHEESE_DEEP := Color("B9822A")
const BLUE_DEEP := Color("3D5D75")
const PAPER_DEEP := Color("F1E2C6")
const INK := Color("2E3440")
const INK_SOFT := Color("525B68")
const BERRY := Color("E2556A")
const LINE := Color("E9874F")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": PAPER,
		"surface": WHITE,
		"surface_alt": PAPER_DEEP,
		"primary": CHEESE,
		"on_primary": INK,
		"accent": BLUE_DEEP,
		"on_accent": WHITE,
		"text": INK,
		"text_dim": INK_SOFT,
		"danger": Color("B5473D"),
		"success": MINT_DEEP,
		"outline": Color(0, 0, 0, 0.14),
	}
