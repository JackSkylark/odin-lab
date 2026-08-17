package world

import "core:testing"
import "libs:ldtk"

// Loads the real shipped level: the contract between the LDtk file and the
// game. Runs from the repo root (scripts/test.sh and mise tasks guarantee it).
@(test)
shipped_level_loads :: proc(t: ^testing.T) {
	project, project_ok := ldtk.load_from_file(
		"assets/levels/world.ldtk",
		context.temp_allocator,
	).?
	defer free_all(context.temp_allocator)
	if !testing.expect(t, project_ok, "failed to parse assets/levels/world.ldtk") {
		return
	}

	room, room_ok := room_load(project, "Room_0001")
	defer room_destroy(&room)
	if !testing.expect(t, room_ok, "Room_0001 missing collision layer or player spawn") {
		return
	}
	second_room, second_room_ok := room_load(project, "Room_0002")
	defer room_destroy(&second_room)
	if !testing.expect(t, second_room_ok, "Room_0002 missing collision layer or player spawn") {
		return
	}

	testing.expect_value(t, room.width, 25)
	testing.expect_value(t, room.height, 15)
	testing.expect_value(t, room.cell_size, 16)
	testing.expect_value(t, room.player_spawn, [2]f32{48, 192})
	testing.expect_value(t, room.world_pos, [2]int{0, 0})
	testing.expect_value(t, second_room.width, 25)
	testing.expect_value(t, second_room.height, 15)
	testing.expect_value(t, second_room.cell_size, 16)
	testing.expect_value(t, second_room.player_spawn, [2]f32{336, 192})
	testing.expect_value(t, second_room.world_pos, [2]int{400, 0})

	testing.expect(t, room_is_solid(room, 0, 5), "left wall should be solid")
	testing.expect(t, room_is_solid(room, 24, 5), "right wall should be solid")
	testing.expect(t, room_is_solid(room, 12, 14), "floor should be solid")
	testing.expect(t, !room_is_solid(room, 12, 12), "open air should not be solid")
	testing.expect(t, room_is_solid(room, -1, 5), "out of bounds should read as solid")
	testing.expect(t, !room_is_solid(room, 24, 12), "first room should have an east opening")
	testing.expect(
		t,
		!room_is_solid(room, 25, 12),
		"east neighbor should make its outside passable",
	)
	testing.expect(t, !room_is_solid(second_room, 0, 12), "second room should have a west opening")
	testing.expect(
		t,
		!room_is_solid(second_room, -1, 12),
		"west neighbor should make its outside passable",
	)
}

@(test)
shipped_neighbors_resolve_level_iids :: proc(t: ^testing.T) {
	project, project_ok := ldtk.load_from_file(
		"assets/levels/world.ldtk",
		context.temp_allocator,
	).?
	defer free_all(context.temp_allocator)
	if !testing.expect(t, project_ok, "failed to parse assets/levels/world.ldtk") {
		return
	}

	first_room, first_ok := room_load(project, "Room_0001")
	defer room_destroy(&first_room)
	second_room, second_ok := room_load(project, "Room_0002")
	defer room_destroy(&second_room)
	if !testing.expect(t, first_ok && second_ok, "failed to load shipped rooms") {
		return
	}

	testing.expect_value(t, first_room.neighbors[.East].level_iid, second_room.iid)
	testing.expect_value(t, first_room.neighbors[.East].room_identifier, second_room.identifier)
	testing.expect_value(t, second_room.neighbors[.West].level_iid, first_room.iid)
	testing.expect_value(t, second_room.neighbors[.West].room_identifier, first_room.identifier)
	testing.expect(
		t,
		!room_has_neighbor(first_room, .West),
		"Room_0001 should have no west neighbor",
	)
}

@(test)
shipped_open_edge_detects_room_exit :: proc(t: ^testing.T) {
	room, room_ok := room_load_from_file("assets/levels/world.ldtk", "Room_0001")
	defer free_all(context.temp_allocator)
	defer room_destroy(&room)
	if !testing.expect(t, room_ok, "failed to load Room_0001") {
		return
	}

	actor := Actor {
		pos  = {393, 192},
		size = {12, 14},
	}
	_, before_exit := room_exit(room, actor)
	testing.expect(t, !before_exit, "actor should remain until its center reaches the edge")

	actor.pos.x = 394
	edge, exited := room_exit(room, actor)
	testing.expect(t, exited, "actor center should cross the connected east edge")
	testing.expect_value(t, edge, Room_Edge.East)

	actor.pos = {64, -14}
	_, closed_exit := room_exit(room, actor)
	testing.expect(t, !closed_exit, "an unconnected edge must not report an exit")

	player := Player {
		actor = {pos = {388, 210}, prev_pos = {388, 210}, size = {12, 14}, on_ground = true},
	}
	walked_out := false
	for _ in 0 ..< 12 {
		player_step(room, &player, {move_x = 1}, f32(1.0 / 60.0))
		_, walked_out = room_exit(room, player.actor)
		if walked_out {
			break
		}
	}
	testing.expect(t, walked_out, "player movement should cross the authored east opening")
}

@(test)
shipped_rooms_map_positions_through_world_space :: proc(t: ^testing.T) {
	project, project_ok := ldtk.load_from_file(
		"assets/levels/world.ldtk",
		context.temp_allocator,
	).?
	defer free_all(context.temp_allocator)
	if !testing.expect(t, project_ok, "failed to parse assets/levels/world.ldtk") {
		return
	}

	first_room, first_ok := room_load(project, "Room_0001")
	defer room_destroy(&first_room)
	second_room, second_ok := room_load(project, "Room_0002")
	defer room_destroy(&second_room)
	if !testing.expect(t, first_ok && second_ok, "failed to load shipped rooms") {
		return
	}

	testing.expect_value(
		t,
		room_map_position(first_room, second_room, {400.5, 210}),
		[2]f32{0.5, 210},
	)
	testing.expect_value(
		t,
		room_map_position(second_room, first_room, {-12, 210}),
		[2]f32{388, 210},
	)
}

@(test)
shipped_grounded_room_transition_does_not_bounce :: proc(t: ^testing.T) {
	project, project_ok := ldtk.load_from_file(
		"assets/levels/world.ldtk",
		context.temp_allocator,
	).?
	defer free_all(context.temp_allocator)
	if !testing.expect(t, project_ok, "failed to parse assets/levels/world.ldtk") {
		return
	}

	first_room, first_ok := room_load(project, "Room_0001")
	defer room_destroy(&first_room)
	second_room, second_ok := room_load(project, "Room_0002")
	defer room_destroy(&second_room)
	if !testing.expect(t, first_ok && second_ok, "failed to load shipped rooms") {
		return
	}

	current_room := &first_room
	player := Player {
		actor = {pos = {388, 210}, prev_pos = {388, 210}, size = {12, 14}, on_ground = true},
	}
	transition_count := 0
	for _ in 0 ..< 20 {
		player_step(current_room^, &player, {move_x = 1}, f32(1.0 / 60.0))
		if edge, exited := room_exit(current_room^, player.actor); exited {
			next_room := &second_room
			if edge == .West {
				next_room = &first_room
			}
			mapped_pos := room_map_position(current_room^, next_room^, player.pos)
			current_room = next_room
			actor_teleport(&player.actor, mapped_pos)
			transition_count += 1
		}
	}
	if !testing.expect_value(t, current_room.identifier, second_room.identifier) {
		return
	}
	testing.expect_value(t, transition_count, 1)
	testing.expect(t, player.on_ground, "eastward transition should preserve grounded movement")

	for _ in 0 ..< 40 {
		player_step(current_room^, &player, {move_x = -1}, f32(1.0 / 60.0))
		if edge, exited := room_exit(current_room^, player.actor); exited {
			next_room := &first_room
			if edge == .East {
				next_room = &second_room
			}
			mapped_pos := room_map_position(current_room^, next_room^, player.pos)
			current_room = next_room
			actor_teleport(&player.actor, mapped_pos)
			transition_count += 1
		}
	}
	testing.expect_value(t, current_room.identifier, first_room.identifier)
	testing.expect_value(t, transition_count, 2)
	testing.expect(t, player.on_ground, "westward transition should preserve grounded movement")
}
