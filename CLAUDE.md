# CLAUDE.md

**Knight's Tour of SPLORR!!**: the knight's tour on an 8 by 8 board, from all 64 starting squares. Odin compiled to `js_wasm32`, a DOM page (no canvas).

`DESIGN.md` says what the user decided and what the agent filled in. The vault at `/home/yermom/git/bok-of-splorr/splorr/` holds the standing rules for all SPLORR!! games; read its `Home.md` first. The game note is `Games/Knight's Tour of SPLORR!!.md`.

## Commands

```bash
tools/test.sh            # rules and screens natively, then the wasm build
tools/build.sh [--size]  # wasm build into build/web
tools/serve.sh           # build and serve on http://localhost:${PORT:-8000}/
tools/pages.sh           # tests, size build, copy into docs/ for GitHub Pages; never commits or pushes
```

## Architecture (package `knights_tour` in `odin/`)

- `rules.odin`: the pure game. `screens.odin`: the view model (`make_view`, `cell`, `click`) and all wording.
- `web.odin` (`#+build js`): hands the view to the page and saves the game after every click as raw bytes. **Raise `VERSION` whenever `Game` changes.**
- `web/index.html`: `KIND`, `FLAG`, `KEYS` and `SQUARE` must match `screens.odin`; `the_page_tables_match` pins them.

## Rules

- On GitHub Pages since December 25, 2026: https://playdeezgames.github.io/knights-tour-of-splorr/ (public repo, `main` `/docs`). To update it run `tools/pages.sh`, commit `docs/` and push, on the user's word. No itch.io page or booking.
- Never `git push` or ship unless the user says so.
- In page copy it is a "Metaphor", never a "Game".
