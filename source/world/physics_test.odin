package world

import "core:testing"

// 10x10 room, 16px cells: solid floor at row 9, walls at columns 0 and 9.
make_test_room :: proc(allocator := context.allocator) -> Room {
	room := Room {
		width     = 10,
		height    = 10,
		cell_size = 16,
		solids    = make([]bool, 100, allocator),
	}
	for x in 0 ..< room.width {
		room.solids[9 * room.width + x] = true
	}
	for y in 0 ..< room.height {
		room.solids[y * room.width + 0] = true
		room.solids[y * room.width + 9] = true
	}
	return room
}

make_test_player :: proc() -> Player {
	return {actor = {pos = {64, 32}, size = {12, 14}}}
}

DT :: f32(1.0) / 60.0
FLOOR_TOP :: f32(9 * 16)

step_n :: proc(room: Room, player: ^Player, input: Player_Input, n: int) {
	for _ in 0 ..< n {
		player_step(room, player, input, DT)
	}
}

@(test)
falling_actor_lands_on_floor :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	player := make_test_player()

	step_n(room, &player, {}, 120)

	testing.expect(t, player.on_ground, "should be grounded after falling")
	testing.expect_value(t, player.pos.y, FLOOR_TOP - player.size.y)
	testing.expect_value(t, player.vel.y, 0)
}

@(test)
wall_stops_horizontal_movement :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	player := make_test_player()

	step_n(room, &player, {move_x = -1}, 240)

	testing.expect_value(t, player.pos.x, f32(16)) // flush against left wall (col 0)
	testing.expect(t, player.on_ground, "should stay grounded while pushing a wall")
}

@(test)
full_jump_clears_four_cells :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	player := make_test_player()
	step_n(room, &player, {}, 120) // settle onto floor

	start_y := player.pos.y
	apex_y := start_y
	input := Player_Input {
		jump_pressed = true,
		jump_held    = true,
	}
	for _ in 0 ..< 120 {
		player_step(room, &player, input, DT)
		input.jump_pressed = false
		apex_y = min(apex_y, player.pos.y)
	}

	jump_height := start_y - apex_y
	testing.expect(t, jump_height >= 64, "full jump must clear a 4-cell rise")
	testing.expect(t, player.on_ground, "should land again after the jump")
	testing.expect_value(t, player.pos.y, start_y)
}

@(test)
releasing_jump_cuts_height :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	player := make_test_player()
	step_n(room, &player, {}, 120)

	start_y := player.pos.y
	apex_y := start_y
	player_step(room, &player, {jump_pressed = true, jump_held = true}, DT)
	for _ in 0 ..< 120 {
		player_step(room, &player, {}, DT) // released immediately
		apex_y = min(apex_y, player.pos.y)
	}

	cut_height := start_y - apex_y
	testing.expect(t, cut_height < 40, "cut jump should be much shorter than full jump")
	testing.expect(t, cut_height > 4, "cut jump should still leave the ground")
}

@(test)
jump_pressed_while_airborne_fires_on_landing :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	player := make_test_player()
	player.pos.y = FLOOR_TOP - player.size.y - 8 // just above the floor
	player.vel.y = 240 // already falling fast; lands within the buffer window

	player_step(room, &player, {jump_pressed = true, jump_held = true}, DT)
	testing.expect(t, !player.on_ground, "press should happen while still airborne")

	jumped := false
	for _ in 0 ..< 12 { 	// 0.2s: land, then the buffered press should fire
		player_step(room, &player, {jump_held = true}, DT)
		if player.vel.y < -100 {
			jumped = true
			break
		}
	}
	testing.expect(t, jumped, "a press just before landing must jump on touchdown")
}

@(test)
stale_jump_press_does_not_fire :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	player := make_test_player()
	player.pos.y = FLOOR_TOP - player.size.y - 100 // long fall, outlives the buffer

	player_step(room, &player, {jump_pressed = true, jump_held = true}, DT)
	jumped_after_landing := false
	for _ in 0 ..< 90 { 	// 1.5s: fall (~0.47s), land, settle
		player_step(room, &player, {jump_held = true}, DT)
		if player.vel.y < 0 {
			jumped_after_landing = true
		}
	}

	testing.expect(t, !jumped_after_landing, "a press long before landing must not jump")
	testing.expect(t, player.on_ground, "should end settled on the floor")
}

@(test)
step_snapshots_previous_position_for_interpolation :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	player := make_test_player() // airborne at {64, 32}
	start := player.pos

	player_step(room, &player, {}, DT)

	testing.expect_value(t, player.prev_pos, start)
	testing.expect(t, player.pos.y > start.y, "gravity should have moved the player this tick")
}

@(test)
teleport_leaves_no_interpolation_trail :: proc(t: ^testing.T) {
	actor := Actor {
		pos      = {64, 32},
		prev_pos = {60, 30},
		size     = {12, 14},
	}

	actor_teleport(&actor, {200, 100})

	testing.expect_value(t, actor.pos, [2]f32{200, 100})
	testing.expect_value(t, actor.prev_pos, [2]f32{200, 100})
}

@(test)
ceiling_stops_upward_movement :: proc(t: ^testing.T) {
	room := make_test_room()
	defer room_destroy(&room)
	for x in 0 ..< room.width { 	// low ceiling 3 cells above the floor
		room.solids[6 * room.width + x] = true
	}
	player := make_test_player()
	player.pos.y = FLOOR_TOP - player.size.y

	step_n(room, &player, {jump_pressed = true, jump_held = true}, 30)

	testing.expect(t, player.pos.y >= f32(7 * 16), "must not pass through the ceiling")
	testing.expect(t, !room_is_solid(room, 4, int(player.pos.y) / 16), "must rest below ceiling")
}
