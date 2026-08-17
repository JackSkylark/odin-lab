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

	testing.expect_value(t, room.width, 25)
	testing.expect_value(t, room.height, 15)
	testing.expect_value(t, room.cell_size, 16)
	testing.expect_value(t, room.player_spawn, [2]f32{48, 192})

	testing.expect(t, room_is_solid(room, 0, 5), "left wall should be solid")
	testing.expect(t, room_is_solid(room, 24, 5), "right wall should be solid")
	testing.expect(t, room_is_solid(room, 12, 14), "floor should be solid")
	testing.expect(t, !room_is_solid(room, 12, 12), "open air should not be solid")
	testing.expect(t, room_is_solid(room, -1, 5), "out of bounds should read as solid")
}
