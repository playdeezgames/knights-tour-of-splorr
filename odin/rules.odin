package knights_tour

// The pure game: a knight visits all 64 squares of a chessboard, once each. There are 64 tours,
// one for each square to start from. No text, no drawing.

SIDE :: 8
SQUARES :: SIDE * SIDE

// Saved as plain bytes, so every size is spelled out.
Game :: struct {
	path:  [SQUARES]u8, // the squares visited, the start first
	count: i32, // how many of them stand; 0 before the first tour
	made:  i32, // how many there were before moves were taken back
	done:  [SQUARES]b8, // tours finished, by the square they started on
}

here :: proc(g: ^Game) -> int {return int(g.path[g.count - 1])}
finished :: proc(g: ^Game) -> bool {return g.count == SQUARES}

knights_move :: proc(a, b: int) -> bool {
	dx, dy := abs(a % SIDE - b % SIDE), abs(a / SIDE - b / SIDE)
	return dx * dy == 2
}

// Which visit a square was, from 1; 0 if the knight hasn't been.
visit :: proc(g: ^Game, square: int) -> int {
	for s, i in g.path[:g.count] {
		if int(s) == square {return i + 1}
	}
	return 0
}

can_move :: proc(g: ^Game, to: int) -> bool {
	return g.count > 0 && to >= 0 && to < SQUARES && knights_move(here(g), to) && visit(g, to) == 0
}

ways :: proc(g: ^Game) -> (n: int) {
	for s in 0 ..< SQUARES {n += int(can_move(g, s))}
	return
}

tours_done :: proc(g: ^Game) -> (n: int) {
	for d in g.done {n += int(d)}
	return
}

// Starts a tour nobody has finished, picked by a random number. Not the one under way, unless it
// is the only one left. False when all of them are done.
start_tour :: proc(g: ^Game, random: u64) -> bool {
	left := SQUARES - tours_done(g)
	if left == 0 {return false}
	now := g.count > 0 && !g.done[g.path[0]] && left > 1 ? int(g.path[0]) : -1
	if now >= 0 {left -= 1}
	skip := int(random % u64(left))
	for d, s in g.done {
		if d || s == now {continue}
		if skip == 0 {
			g.path[0] = u8(s)
			g.count, g.made = 1, 1
			return true
		}
		skip -= 1
	}
	return false
}

move :: proc(g: ^Game, to: int) -> bool {
	if !can_move(g, to) {return false}
	// Going the same way again keeps the moves after it; any other way drops them.
	if g.count >= g.made || int(g.path[g.count]) != to {
		g.path[g.count] = u8(to)
		g.made = g.count + 1
	}
	g.count += 1
	if finished(g) {g.done[g.path[0]] = true}
	return true
}

// Back to a square the knight has been on. A finished tour stays finished.
take_back_to :: proc(g: ^Game, square: int) -> bool {
	v := visit(g, square)
	if v == 0 || v == int(g.count) || finished(g) {return false}
	g.count = i32(v)
	return true
}

put_back :: proc(g: ^Game) -> bool {
	if g.count >= g.made {return false}
	g.count = g.made
	return true
}

// Whether kept bytes make a real game.
sound :: proc(g: ^Game) -> bool {
	if g.count < 0 || g.count > g.made || g.made > SQUARES {return false}
	seen: [SQUARES]bool
	for s, i in g.path[:g.made] {
		if s >= SQUARES || seen[s] || (i > 0 && !knights_move(int(g.path[i - 1]), int(s))) {return false}
		seen[s] = true
	}
	return true
}
