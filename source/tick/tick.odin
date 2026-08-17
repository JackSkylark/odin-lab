// Fixed-timestep accumulator. Sim package: no raylib, no I/O (ADR-0002).
//
// Usage per frame:
//   steps := ticker_advance(&g.ticker, frame_dt)
//   for _ in 0 ..< steps { simulate(TICK_DT) }
//   render(ticker_alpha(g.ticker)) // interpolation factor in [0, 1)
package tick

TICKS_PER_SECOND :: 60
TICK_DT :: f32(1.0) / TICKS_PER_SECOND

// Cap on ticks consumed in one frame so a long hitch (debugger pause, window
// drag) doesn't trigger a catch-up spiral; excess time is dropped.
MAX_TICKS_PER_FRAME :: 8

Ticker :: struct {
	accumulator: f32,
}

// Adds frame time and returns how many fixed ticks the sim should run.
ticker_advance :: proc(t: ^Ticker, frame_dt: f32) -> int {
	t.accumulator += frame_dt

	steps := int(t.accumulator / TICK_DT)
	if steps > MAX_TICKS_PER_FRAME {
		steps = MAX_TICKS_PER_FRAME
		t.accumulator = 0
	} else {
		t.accumulator -= f32(steps) * TICK_DT
	}

	return steps
}

// Fraction of the next tick already elapsed, for render interpolation.
ticker_alpha :: proc(t: Ticker) -> f32 {
	return t.accumulator / TICK_DT
}
