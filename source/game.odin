// Package game holds all gameplay code. Built as a dylib for hot reload
// (source/main_hot_reload) and imported statically for release
// (source/main_release). All persistent state lives in Game_Memory; the
// exported game_* procs are the contract with the launcher (ADR-0002).
package game

import "tick"
import rl "vendor:raylib"

WINDOW_TITLE :: "odin-vn"

Game_Memory :: struct {
	ticker:     tick.Ticker,
	player_pos: [2]f32,
	player_vel: [2]f32,
	tick_count: u64,
}

g: ^Game_Memory

@(export)
game_init_window :: proc() {
	rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
	rl.InitWindow(1280, 720, WINDOW_TITLE)
	rl.SetTargetFPS(500)
	rl.SetExitKey(.KEY_NULL)
}

@(export)
game_init :: proc() {
	g = new(Game_Memory)
	g^ = Game_Memory {
		player_pos = {640, 360},
	}
}

@(export)
game_update :: proc() {
	frame_dt := rl.GetFrameTime()
	steps := tick.ticker_advance(&g.ticker, frame_dt)
	for _ in 0 ..< steps {
		simulate(tick.TICK_DT)
	}

	draw()
	free_all(context.temp_allocator)
}

// One fixed simulation step. Placeholder movement until real gameplay lands.
simulate :: proc(dt: f32) {
	SPEED :: 300.0

	g.player_vel = {}
	if rl.IsKeyDown(.LEFT) || rl.IsKeyDown(.A) {
		g.player_vel.x = -SPEED
	}
	if rl.IsKeyDown(.RIGHT) || rl.IsKeyDown(.D) {
		g.player_vel.x = SPEED
	}
	if rl.IsKeyDown(.UP) || rl.IsKeyDown(.W) {
		g.player_vel.y = -SPEED
	}
	if rl.IsKeyDown(.DOWN) || rl.IsKeyDown(.S) {
		g.player_vel.y = SPEED
	}

	g.player_pos += g.player_vel * dt
	g.tick_count += 1
}

draw :: proc() {
	rl.BeginDrawing()
	rl.ClearBackground({24, 24, 32, 255})
	rl.DrawRectangleV({g.player_pos.x - 16, g.player_pos.y - 16}, {32, 32}, rl.RAYWHITE)
	rl.DrawText(
		"odin-vn — walking skeleton (WASD/arrows to move, F5 reload, F6 restart)",
		16,
		16,
		20,
		rl.GRAY,
	)
	rl.DrawFPS(16, 44)
	rl.EndDrawing()
}

@(export)
game_should_run :: proc() -> bool {
	return !rl.WindowShouldClose()
}

@(export)
game_shutdown :: proc() {
	free(g)
}

@(export)
game_shutdown_window :: proc() {
	rl.CloseWindow()
}

@(export)
game_memory :: proc() -> rawptr {
	return g
}

@(export)
game_memory_size :: proc() -> int {
	return size_of(Game_Memory)
}

// Called after a hot reload with the previous dylib's memory: re-point our
// global at state that outlived us.
@(export)
game_hot_reloaded :: proc(mem: rawptr) {
	g = (^Game_Memory)(mem)
}

@(export)
game_force_reload :: proc() -> bool {
	return rl.IsKeyPressed(.F5)
}

@(export)
game_force_restart :: proc() -> bool {
	return rl.IsKeyPressed(.F6)
}
