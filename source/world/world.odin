// Room loading from LDtk. Sim package: no raylib (ADR-0002, ADR-0005).
//
// The LDtk project is parsed with a caller-provided (typically temporary)
// allocator; the returned Room deep-copies everything it keeps, so the parsed
// project can be freed immediately after.
package world

import "core:strings"
import "libs:ldtk"

COLLISION_LAYER :: "Collision"
ENTITY_LAYER :: "Entities"
PLAYER_SPAWN_ENTITY :: "Player_Spawn"

Room :: struct {
	identifier:   string,
	width:        int, // cells
	height:       int, // cells
	cell_size:    int, // px
	solids:       []bool, // width * height, row-major
	player_spawn: [2]f32, // px, top-left of the spawned actor
}

room_destroy :: proc(room: ^Room) {
	delete(room.identifier)
	delete(room.solids)
	room^ = {}
}

// Extracts one level into a Room. Fails if the level, its collision layer,
// or its player spawn is missing — a room without these is unplayable and
// should be caught at load, not mid-game.
room_load :: proc(
	project: ldtk.Project,
	level_identifier: string,
	allocator := context.allocator,
) -> (
	room: Room,
	ok: bool,
) {
	level: ldtk.Level
	found_level: bool
	for candidate in project.levels {
		if candidate.identifier == level_identifier {
			level = candidate
			found_level = true
			break
		}
	}
	if !found_level {
		return
	}

	found_collision, found_spawn: bool
	for layer in level.layer_instances {
		switch layer.identifier {
		case COLLISION_LAYER:
			if len(layer.int_grid_csv) != layer.c_width * layer.c_height {
				return
			}
			room.width = layer.c_width
			room.height = layer.c_height
			room.cell_size = layer.grid_size
			room.solids = make([]bool, len(layer.int_grid_csv), allocator)
			for value, i in layer.int_grid_csv {
				room.solids[i] = value != 0
			}
			found_collision = true
		case ENTITY_LAYER:
			for entity in layer.entity_instances {
				if entity.identifier == PLAYER_SPAWN_ENTITY {
					room.player_spawn = {f32(entity.px.x), f32(entity.px.y)}
					found_spawn = true
				}
			}
		}
	}

	if !found_collision || !found_spawn {
		delete(room.solids, allocator)
		room = {}
		return
	}

	room.identifier = strings.clone(level_identifier, allocator)
	return room, true
}

// Parses the project into temp memory and keeps only the extracted Room.
room_load_from_file :: proc(
	path: string,
	level_identifier: string,
	allocator := context.allocator,
) -> (
	room: Room,
	ok: bool,
) {
	project := ldtk.load_from_file(path, context.temp_allocator).? or_return
	return room_load(project, level_identifier, allocator)
}

// Cells outside the room count as solid so nothing can leave its bounds.
room_is_solid :: proc(room: Room, cx: int, cy: int) -> bool {
	if cx < 0 || cy < 0 || cx >= room.width || cy >= room.height {
		return true
	}
	return room.solids[cy * room.width + cx]
}
