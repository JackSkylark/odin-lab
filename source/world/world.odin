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

Room_Edge :: enum {
	West,
	East,
	North,
	South,
}

Room_Neighbor :: struct {
	level_iid:       string,
	room_identifier: string,
}

Room :: struct {
	identifier:   string,
	iid:          string,
	world_pos:    [2]int, // px, GridVania world space
	width:        int, // cells
	height:       int, // cells
	cell_size:    int, // px
	solids:       []bool, // width * height, row-major
	player_spawn: [2]f32, // px, top-left of the spawned actor
	neighbors:    [Room_Edge]Room_Neighbor,
}

room_destroy :: proc(room: ^Room) {
	delete(room.identifier)
	delete(room.iid)
	for edge in Room_Edge {
		delete(room.neighbors[edge].level_iid)
		delete(room.neighbors[edge].room_identifier)
	}
	delete(room.solids)
	room^ = {}
}

level_identifier_from_iid :: proc(project: ldtk.Project, iid: string) -> (string, bool) {
	for level in project.levels {
		if level.iid == iid {
			return level.identifier, true
		}
	}
	return "", false
}

room_edge_from_ldtk_dir :: proc(dir: string) -> (Room_Edge, bool) {
	switch dir {
	case "w":
		return .West, true
	case "e":
		return .East, true
	case "n":
		return .North, true
	case "s":
		return .South, true
	}
	return {}, false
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
	room.iid = strings.clone(level.iid, allocator)
	room.world_pos = {level.world_x, level.world_y}
	for neighbor in level.neighbours {
		edge, cardinal := room_edge_from_ldtk_dir(neighbor.dir)
		if !cardinal {
			continue
		}
		neighbor_identifier, neighbor_found := level_identifier_from_iid(
			project,
			neighbor.level_iid,
		)
		if !neighbor_found || len(room.neighbors[edge].room_identifier) > 0 {
			room_destroy(&room)
			return {}, false
		}
		room.neighbors[edge] = {
			level_iid       = strings.clone(neighbor.level_iid, allocator),
			room_identifier = strings.clone(neighbor_identifier, allocator),
		}
	}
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

room_has_neighbor :: proc(room: Room, edge: Room_Edge) -> bool {
	return len(room.neighbors[edge].room_identifier) > 0
}

// Cells outside the room count as solid except beyond an edge connected to a
// neighbor. The authored border remains responsible for limiting passage to
// its opening before the actor crosses the room bounds.
room_is_solid :: proc(room: Room, cx: int, cy: int) -> bool {
	if cx < 0 {
		return cy < 0 || cy >= room.height || !room_has_neighbor(room, .West)
	}
	if cx >= room.width {
		return cy < 0 || cy >= room.height || !room_has_neighbor(room, .East)
	}
	if cy < 0 {
		return !room_has_neighbor(room, .North)
	}
	if cy >= room.height {
		return !room_has_neighbor(room, .South)
	}
	return room.solids[cy * room.width + cx]
}
