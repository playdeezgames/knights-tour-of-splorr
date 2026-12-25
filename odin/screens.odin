package knights_tour

import "core:fmt"

// The screens as a view model: `make_view` lists what the page shows, `cell` what is on a square,
// and `click` runs an action. All wording is here, a first draft for the user to approve.

TITLE :: "Knight's Tour of SPLORR!!"

HOW_TO_PLAY := [?]string {
	"The knight has to visit every square on the board, and never the same one twice. Don't ask what happens if it does.",
	"It moves the way knights do: two squares in one direction and one to the side. It can jump over squares it's been to. Click a marked square to go there.",
	"Been somewhere stupid? Click any square ye've already visited to go back to it. \"Take one back\" goes back a single move. If ye change yer mind about that, \"Put them back\" does.",
	"There are 64 tours, one for each square to start from, and ye get them in no particular order. Every one of them can be finished.",
}

Screen :: enum u8 {
	Title,
	How_To_Play,
	Play,
}

// web/index.html has these in the same order.
Elem_Kind :: enum u8 {
	Title,
	Text,
	Stat,
	Bad,
	Good,
	Button,
}

// web/index.html names some of these by number for its keys; a test pins them.
Action :: enum u8 {
	None,
	Play,
	How_To_Play,
	Menu,
	Next_Tour,
	Square, // go to a marked square, or back to a visited one
	Take_Back,
	Put_Back,
	Start_Again,
	Start_Over, // forget all 64
}

Elem :: struct {
	kind:   Elem_Kind,
	action: Action,
	text:   string,
}

View :: struct {
	elems: [16]Elem,
	count: int,
}

App :: struct {
	game:   Game,
	screen: Screen,
	seed:   u64,
}

@(private = "file")
add :: proc(v: ^View, kind: Elem_Kind, text: string, action := Action.None) {
	v.elems[v.count] = {kind, action, text}
	v.count += 1
}

@(private = "file")
plural :: proc(n: int, one, many: string) -> string {
	return fmt.tprintf("%d %s", n, n == 1 ? one : many)
}

square_name :: proc(s: int) -> string {
	return fmt.tprintf("%c%d", rune('a' + s % SIDE), SIDE - s / SIDE)
}

make_view :: proc(a: ^App) -> (v: View) {
	g := &a.game
	done := tours_done(g)
	add(&v, .Title, TITLE)
	switch a.screen {
	case .Title:
		if done == SQUARES {
			add(&v, .Good, "All 64 tours are done. There's nowhere left to start from. Put the horse away.")
			add(&v, .Button, "Forget it all and start over", .Start_Over)
		} else {
			add(&v, .Text, "The knight has 64 places to be, and has to be in each of them once. It's very particular about it.")
			if done > 0 {add(&v, .Stat, fmt.tprintf("Tours done: %d of 64. They're marked where they started.", done))}
			under_way := g.count > 0 && !finished(g)
			add(&v, .Button, under_way ? "Carry on" : "Start a tour", .Play)
		}
		add(&v, .Button, "How to Play", .How_To_Play)
	case .How_To_Play:
		for line in HOW_TO_PLAY {add(&v, .Text, line)}
		add(&v, .Button, "Back", .Menu)
	case .Play:
		add(&v, .Stat, fmt.tprintf("Tours done: %d of 64", done))
		add(&v, .Stat, fmt.tprintf("Started at %s · %d of 64 squares visited", square_name(int(g.path[0])), g.count))
		if finished(g) {
			add(&v, .Good, "Every square, once each. The knight would like to sit down now.")
			if done < SQUARES {
				add(&v, .Button, "Next tour (N)", .Next_Tour)
			} else {
				add(&v, .Good, "That was the last of the 64. There's nowhere left to start from.")
			}
		} else {
			if n := ways(g); n == 0 {
				add(&v, .Bad, fmt.tprintf("Stuck, with %s still to visit. Take some moves back.", plural(SQUARES - int(g.count), "square", "squares")))
			} else {
				add(&v, .Text, fmt.tprintf("%s to go from here.", plural(n, "way", "ways")))
			}
			if g.count > 1 {add(&v, .Button, "Take one back (T)", .Take_Back)}
			if g.count < g.made {add(&v, .Button, fmt.tprintf("Put %d back (P)", g.made - g.count), .Put_Back)}
			if g.count > 1 {
				add(&v, .Button, "Back to the start (S)", .Start_Again)
			} else if done < SQUARES - 1 {
				add(&v, .Button, "Start somewhere else (N)", .Next_Tour)
			}
		}
		add(&v, .Button, "Menu", .Menu)
	}
	return
}

// --- The board

Cell_Flag :: enum u8 {
	Visited,
	Here,
	Open, // the knight can go there now
	Done, // on the menu: the tour from here is finished
}

Cell :: struct {
	number: int, // which visit it was; 0 for none
	flags:  bit_set[Cell_Flag;i32],
}

cell :: proc(a: ^App, s: int) -> (c: Cell) {
	g := &a.game
	if a.screen != .Play {
		if g.done[s] {c.flags += {.Done}}
		return
	}
	c.number = visit(g, s)
	if c.number > 0 {c.flags += {.Visited}}
	if s == here(g) {c.flags += {.Here}}
	if can_move(g, s) {c.flags += {.Open}}
	return
}

// --- Clicks

@(private = "file")
random :: proc(a: ^App) -> u64 {
	a.seed += 0x9E3779B97F4A7C15
	z := a.seed
	z = (z ~ (z >> 30)) * 0xBF58476D1CE4E5B9
	z = (z ~ (z >> 27)) * 0x94D049BB133111EB
	return z ~ (z >> 31)
}

click :: proc(a: ^App, action: Action, arg := 0) {
	g := &a.game
	#partial switch action {
	case .How_To_Play:
		a.screen = .How_To_Play
	case .Menu:
		a.screen = .Title
	case .Play:
		if a.screen != .Title {return}
		if g.count > 0 && !finished(g) || start_tour(g, random(a)) {a.screen = .Play}
	case .Start_Over:
		if a.screen == .Title && tours_done(g) == SQUARES {g^ = {}}
	}
	if a.screen != .Play {return}
	#partial switch action {
	case .Next_Tour:
		// Never throws away a tour with moves in it.
		if finished(g) || g.count == 1 {start_tour(g, random(a))}
	case .Square:
		if !move(g, arg) {take_back_to(g, arg)}
	case .Take_Back:
		if g.count > 1 {take_back_to(g, int(g.path[g.count - 2]))}
	case .Put_Back:
		put_back(g)
	case .Start_Again:
		take_back_to(g, int(g.path[0]))
	}
}
