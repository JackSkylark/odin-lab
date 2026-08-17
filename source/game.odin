// Package game holds all gameplay code. Built as a dylib for hot reload
// (source/main_hot_reload) and imported statically for release
// (source/main_release). All persistent state lives in Game_Memory; the
// exported game_* procs are the contract with the launcher (ADR-0002).
package game

import "core:math"
import "tick"
import rl "vendor:raylib"
import "world"

WINDOW_TITLE :: "odin-vn"
LEVEL_PATH :: "assets/levels/world.ldtk"
START_ROOM :: "Room_0001"
PLAYER_SIZE :: [2]f32{12, 14}

Game_Memory :: struct {
	ticker:      tick.Ticker,
	room:        world.Room,
	player:      world.Player,
	// Latches a jump press until a sim tick consumes it: frames and ticks are
	// not 1:1, and a press on a zero-tick frame would otherwise be dropped.
	queued_jump: bool,
	tick_count:  u64,
}

g: ^Game_Memory

@(export)
game_init_window :: proc() {
	rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
	rl.InitWindow(1280, 720, WINDOW_TITLE)
	// Backstop, not the pacing mechanism: VSYNC_HINT is advisory, and without
	// a cap the loop busy-spins wherever the driver ignores it. raylib waits
	// for the later of vsync and this cap, so it costs nothing when vsync works.
	rl.SetTargetFPS(500)
	rl.SetExitKey(.KEY_NULL)
}

@(export)
game_init :: proc() {
	g = new(Game_Memory)

	room, room_ok := world.room_load_from_file(LEVEL_PATH, START_ROOM)
	assert(room_ok, "failed to load " + LEVEL_PATH + " — run from the repo root")
	g.room = room
	spawn_player()
}

spawn_player :: proc() {
	// The spawn entity is a 16x16 marker; align the player's feet to its bottom.
	spawn_offset := [2]f32{(16 - PLAYER_SIZE.x) / 2, 16 - PLAYER_SIZE.y}
	g.player = world.Player {
		actor = {size = PLAYER_SIZE},
	}
	world.actor_teleport(&g.player.actor, g.room.player_spawn + spawn_offset)
}

@(export)
game_update :: proc() {
	input := read_input()
	g.queued_jump ||= input.jump_pressed

	steps := tick.ticker_advance(&g.ticker, rl.GetFrameTime())
	for _ in 0 ..< steps {
		input.jump_pressed = g.queued_jump
		g.queued_jump = false // the first tick consumes the latched press
		world.player_step(g.room, &g.player, input, tick.TICK_DT)
		if edge, exited := world.room_exit(g.room, g.player.actor); exited {
			transition_room(edge)
		}
		g.tick_count += 1
	}

	draw()
	free_all(context.temp_allocator)
}

transition_room :: proc(edge: world.Room_Edge) {
	neighbor := g.room.neighbors[edge]
	next_room, room_ok := world.room_load_from_file(LEVEL_PATH, neighbor.room_identifier)
	assert(room_ok, "failed to load connected room")

	mapped_pos := world.room_map_position(g.room, next_room, g.player.pos)
	world.room_destroy(&g.room)
	g.room = next_room
	world.actor_teleport(&g.player.actor, mapped_pos)
}

read_input :: proc() -> world.Player_Input {
	input: world.Player_Input
	if rl.IsKeyDown(.LEFT) || rl.IsKeyDown(.A) {
		input.move_x -= 1
	}
	if rl.IsKeyDown(.RIGHT) || rl.IsKeyDown(.D) {
		input.move_x += 1
	}
	input.jump_pressed = rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.UP) || rl.IsKeyPressed(.W)
	input.jump_held = rl.IsKeyDown(.SPACE) || rl.IsKeyDown(.UP) || rl.IsKeyDown(.W)
	return input
}

draw :: proc() {
	rl.BeginDrawing()
	rl.ClearBackground({24, 24, 32, 255})

	room_size := [2]f32 {
		f32(g.room.width * g.room.cell_size),
		f32(g.room.height * g.room.cell_size),
	}
	screen_size := [2]f32{f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())}

	// Static per-room camera: scale the whole room to fit the window.
	camera := rl.Camera2D {
		zoom   = min(screen_size.x / room_size.x, screen_size.y / room_size.y),
		target = room_size / 2,
		offset = screen_size / 2,
	}
	rl.BeginMode2D(camera)

	cs := g.room.cell_size
	for y in 0 ..< g.room.height {
		for x in 0 ..< g.room.width {
			if world.room_is_solid(g.room, x, y) {
				rl.DrawRectangle(i32(x * cs), i32(y * cs), i32(cs), i32(cs), {58, 68, 102, 255})
			}
		}
	}
	player_pos := math.lerp(g.player.prev_pos, g.player.pos, tick.ticker_alpha(g.ticker))
	rl.DrawRectangleV(player_pos, g.player.size, rl.RAYWHITE)

	rl.EndMode2D()

	rl.DrawText(
		"move: A/D or arrows, jump: space/W/up — F5 reload, F6 restart",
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
	world.room_destroy(&g.room)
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
