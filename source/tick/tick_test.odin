package tick

import "core:testing"

@(test)
exact_tick_yields_one_step :: proc(t: ^testing.T) {
	ticker: Ticker
	testing.expect_value(t, ticker_advance(&ticker, TICK_DT), 1)
	testing.expect_value(t, ticker.accumulator, 0)
}

@(test)
sub_tick_frames_accumulate :: proc(t: ^testing.T) {
	ticker: Ticker
	half := TICK_DT / 2
	testing.expect_value(t, ticker_advance(&ticker, half), 0)
	testing.expect_value(t, ticker_advance(&ticker, half), 1)
}

@(test)
long_frame_yields_multiple_steps :: proc(t: ^testing.T) {
	ticker: Ticker
	testing.expect_value(t, ticker_advance(&ticker, 3 * TICK_DT), 3)
}

@(test)
hitch_is_clamped_and_drops_excess :: proc(t: ^testing.T) {
	ticker: Ticker
	steps := ticker_advance(&ticker, 5) // 5 seconds = 300 ticks worth
	testing.expect_value(t, steps, MAX_TICKS_PER_FRAME)
	testing.expect_value(t, ticker.accumulator, 0)
}

@(test)
alpha_stays_in_unit_range :: proc(t: ^testing.T) {
	ticker: Ticker
	_ = ticker_advance(&ticker, TICK_DT * 1.25)
	alpha := ticker_alpha(ticker)
	testing.expect(t, alpha >= 0 && alpha < 1, "alpha out of [0, 1)")
}
