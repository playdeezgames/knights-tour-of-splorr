#+build !js
package knights_tour

import "core:strings"
import "core:testing"

PAGE :: #load("../web/index.html", string)

expect :: testing.expect
expect_value :: testing.expect_value

// Finishes a tour from where it stands: the square with the fewest ways on first, and back out
// of anything that doesn't work.
@(private = "file")
solve :: proc(g: ^Game, tries: ^int) -> bool {
	if finished(g) {return true}
	tries^ -= 1
	if tries^ < 0 {return false}
	tried: [SQUARES]bool
	for {
		best, fewest := -1, 9
		for s in 0 ..< SQUARES {
			if tried[s] || !can_move(g, s) {continue}
			onward := 0
			for n in 0 ..< SQUARES {onward += int(n != s && knights_move(s, n) && visit(g, n) == 0)}
			if onward < fewest {best, fewest = s, onward}
		}
		if best < 0 {return false}
		tried[best] = true
		at := here(g)
		move(g, best)
		if solve(g, tries) {return true}
		take_back_to(g, at)
	}
}

@(private = "file")
shows :: proc(a: ^App, text: string) -> bool {
	v := make_view(a)
	for e in v.elems[:v.count] {
		if strings.contains(e.text, text) {return true}
	}
	return false
}

@(private = "file")
offers :: proc(a: ^App, action: Action) -> bool {
	v := make_view(a)
	for e in v.elems[:v.count] {
		if e.action == action {return true}
	}
	return false
}

@(test)
knights_move_like_knights :: proc(t: ^testing.T) {
	total := 0
	for a in 0 ..< SQUARES {
		for b in 0 ..< SQUARES {total += int(knights_move(a, b))}
	}
	expect_value(t, total, 336) // every knight's move there is on a chessboard
	expect(t, knights_move(0, 17) && knights_move(0, 10) && !knights_move(0, 15) && !knights_move(7, 8))
}

@(test)
all_64_tours_can_be_finished_and_then_it_ends :: proc(t: ^testing.T) {
	a := App{seed = 4}
	starts: [SQUARES]bool
	click(&a, .Play)
	for n in 1 ..= SQUARES {
		g := &a.game
		first := g.path[0]
		testing.expectf(t, !starts[first], "%d came up twice", first)
		starts[first] = true
		tries := 200_000
		testing.expectf(t, solve(g, &tries), "no tour from %s", square_name(int(first)))
		expect(t, sound(g))
		expect_value(t, tours_done(g), n)
		expect(t, offers(&a, .Next_Tour) == (n < SQUARES))
		click(&a, .Next_Tour)
	}
	expect(t, shows(&a, "the last of the 64"))
	click(&a, .Menu)
	expect(t, shows(&a, "All 64 tours are done") && !offers(&a, .Play))
	click(&a, .Play)
	expect_value(t, a.screen, Screen.Title)
	click(&a, .Start_Over)
	expect_value(t, tours_done(&a.game), 0)
	expect(t, offers(&a, .Play))
}

@(test)
taking_back_and_putting_back :: proc(t: ^testing.T) {
	a: App
	a.screen = .Play
	g := &a.game
	g.count, g.made = 1, 1 // a8
	for s in ([]int{17, 34, 51}) {click(&a, .Square, s)}
	expect_value(t, g.count, 4)
	click(&a, .Square, 0) // back to the start by clicking it
	expect_value(t, g.count, 1)
	click(&a, .Put_Back)
	expect_value(t, g.count, 4)
	click(&a, .Take_Back)
	click(&a, .Take_Back)
	expect_value(t, here(g), 17)
	click(&a, .Square, 34) // the same way again: the rest is still there
	expect_value(t, g.made, 4)
	click(&a, .Take_Back)
	click(&a, .Square, 32) // another way: it isn't
	expect_value(t, g.made, 3)
	expect(t, !offers(&a, .Put_Back))
	click(&a, .Square, 63) // nowhere near
	click(&a, .Square, -1)
	click(&a, .Square, SQUARES)
	expect_value(t, g.count, 3)
	click(&a, .Next_Tour) // not with moves made
	expect_value(t, g.path[0], 0)
	click(&a, .Start_Again)
	expect(t, offers(&a, .Next_Tour))
	click(&a, .Next_Tour)
	expect(t, g.path[0] != 0)
	expect(t, !g.done[0])
}

@(test)
stuck_says_so :: proc(t: ^testing.T) {
	a: App
	a.screen = .Play
	g := &a.game
	// Both ways out of the corner a8 are used up, and then the knight goes there.
	g.path[0] = 10
	g.count, g.made = 1, 1
	for s in ([]int{27, 17, 0}) {
		click(&a, .Square, s)
	}
	expect_value(t, here(g), 0)
	expect_value(t, ways(g), 0)
	expect(t, shows(&a, "Stuck, with 60 squares"))
	expect(t, offers(&a, .Take_Back))
}

@(test)
the_board_shows_the_tour :: proc(t: ^testing.T) {
	a: App
	a.screen = .Play
	a.game.count, a.game.made = 1, 1
	click(&a, .Square, 17)
	expect_value(t, cell(&a, 0), Cell{1, {.Visited}})
	expect_value(t, cell(&a, 17), Cell{2, {.Visited, .Here}})
	expect_value(t, cell(&a, 34), Cell{0, {.Open}})
	expect_value(t, square_name(0), "a8")
	expect_value(t, square_name(63), "h1")
	a.game.done[5] = true
	click(&a, .Menu)
	expect_value(t, cell(&a, 5), Cell{0, {.Done}})
	expect_value(t, cell(&a, 17), Cell{})
}

@(test)
broken_saves_are_refused :: proc(t: ^testing.T) {
	g: Game
	expect(t, sound(&g))
	g.count, g.made = 2, 2
	expect(t, !sound(&g)) // the same square twice
	g.path[1] = 17
	expect(t, sound(&g))
	g.path[1] = 200
	expect(t, !sound(&g))
	g.made = 90
	expect(t, !sound(&g))
}

@(test)
the_page_tables_match :: proc(t: ^testing.T) {
	expect(t, strings.contains(PAGE, `const KIND = ["h1", "text", "stat", "bad", "good", "button"];`))
	expect(t, strings.contains(PAGE, `const FLAG = ["visited", "here", "open", "done"];`))
	expect_value(t, [?]int{int(Action.Take_Back), int(Action.Put_Back), int(Action.Start_Again), int(Action.Next_Tour), int(Action.Square)}, [?]int{6, 7, 8, 4, 5})
	expect(t, strings.contains(PAGE, `const KEYS = { t: 6, p: 7, s: 8, n: 4 }, SQUARE = 5;`))
}
