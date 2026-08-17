// Fixed-tick platformer movement against a Room's collision grid.
// Axis-separated AABB resolution: at 60 Hz ticks and our speed range, per-tick
// displacement stays well under one cell, so no swept/tunneling handling needed.
package world

import "core:math"

GRAVITY :: 900.0 // px/s²
JUMP_SPEED :: 360.0 // px/s — clears a 4-cell (64 px) rise with margin
JUMP_CUT_FACTOR :: 0.45 // upward velocity kept when jump is released early
JUMP_BUFFER_TIME :: 0.1 // seconds a jump press stays queued before landing
MOVE_SPEED :: 140.0 // px/s
MAX_FALL_SPEED :: 480.0 // px/s

Actor :: struct {
	pos:       [2]f32, // top-left, px
	// Position at the start of the current tick; rendering interpolates
	// prev_pos → pos by the accumulator alpha (ADR-0006). Owned by the sim
	// step so callers can't forget to maintain it.
	prev_pos:  [2]f32,
	size:      [2]f32, // px
	vel:       [2]f32, // px/s
	on_ground: bool,
}

// Reports the connected edge when the actor's center crosses the room boundary.
// The half-size overlap keeps destination collision under a grounded actor and
// separates this handoff plane from the destination's reverse handoff.
room_exit :: proc(room: Room, actor: Actor) -> (Room_Edge, bool) {
	room_size := [2]f32{f32(room.width * room.cell_size), f32(room.height * room.cell_size)}
	center := actor.pos + actor.size / 2
	if center.x <= 0 && room_has_neighbor(room, .West) {
		return .West, true
	}
	if center.x >= room_size.x && room_has_neighbor(room, .East) {
		return .East, true
	}
	if center.y <= 0 && room_has_neighbor(room, .North) {
		return .North, true
	}
	if center.y >= room_size.y && room_has_neighbor(room, .South) {
		return .South, true
	}
	return {}, false
}

// Converts a room-local position through GridVania world space into another
// room's local coordinates. It works for differently sized or offset rooms.
room_map_position :: proc(from, to: Room, pos: [2]f32) -> [2]f32 {
	world_offset := [2]f32 {
		f32(from.world_pos.x - to.world_pos.x),
		f32(from.world_pos.y - to.world_pos.y),
	}
	return pos + world_offset
}

// Moves an actor instantly without leaving an interpolation trail. Any
// non-simulated position change (spawn, room transition, respawn) MUST go
// through here, or the actor visibly streaks across one rendered frame.
actor_teleport :: proc(actor: ^Actor, pos: [2]f32) {
	actor.pos = pos
	actor.prev_pos = pos
}

Player :: struct {
	using actor: Actor,
	// Seconds remaining in which a queued jump press still fires on landing.
	jump_buffer: f32,
}

Player_Input :: struct {
	move_x:       f32, // -1..1
	jump_pressed: bool, // edge: pressed this tick
	jump_held:    bool,
}

player_step :: proc(room: Room, player: ^Player, input: Player_Input, dt: f32) {
	player.prev_pos = player.pos

	player.vel.x = input.move_x * MOVE_SPEED

	// A press is queued rather than required to coincide with grounding, so
	// jumping slightly before touchdown still fires (standard jump buffering).
	player.jump_buffer = max(player.jump_buffer - dt, 0)
	if input.jump_pressed {
		player.jump_buffer = JUMP_BUFFER_TIME
	}
	if player.jump_buffer > 0 && player.on_ground {
		player.vel.y = -JUMP_SPEED
		player.jump_buffer = 0
	}
	// Early release cuts the jump short for height control.
	if !input.jump_held && player.vel.y < -JUMP_SPEED * JUMP_CUT_FACTOR {
		player.vel.y = -JUMP_SPEED * JUMP_CUT_FACTOR
	}

	player.vel.y = min(player.vel.y + GRAVITY * dt, MAX_FALL_SPEED)

	actor_move(room, &player.actor, player.vel * dt)
}

// Moves by delta, resolving collisions one axis at a time. Zeroes velocity on
// the blocked axis; sets on_ground only when landing on (or resting against)
// a floor this step.
actor_move :: proc(room: Room, actor: ^Actor, delta: [2]f32) {
	cs := f32(room.cell_size)

	actor.pos.x += delta.x
	if cx, hit := first_solid_overlap(room, actor^); hit {
		if delta.x > 0 {
			actor.pos.x = f32(cx) * cs - actor.size.x
		} else {
			actor.pos.x = f32(cx + 1) * cs
		}
		actor.vel.x = 0
	}

	actor.on_ground = false
	actor.pos.y += delta.y
	if cy, hit := first_solid_overlap_y(room, actor^); hit {
		if delta.y >= 0 {
			actor.pos.y = f32(cy) * cs - actor.size.y
			actor.on_ground = true
		} else {
			actor.pos.y = f32(cy + 1) * cs
		}
		actor.vel.y = 0
	}
}

// Cell range currently overlapped by the actor's AABB. The epsilon keeps an
// actor whose edge sits exactly on a cell boundary out of the next cell.
OVERLAP_EPSILON :: 0.001

overlap_cells :: proc(room: Room, actor: Actor) -> (min_c: [2]int, max_c: [2]int) {
	cs := f32(room.cell_size)
	min_c.x = int(math.floor(actor.pos.x / cs))
	min_c.y = int(math.floor(actor.pos.y / cs))
	max_c.x = int(math.floor((actor.pos.x + actor.size.x - OVERLAP_EPSILON) / cs))
	max_c.y = int(math.floor((actor.pos.y + actor.size.y - OVERLAP_EPSILON) / cs))
	return
}

// Returns the column of a solid cell the actor overlaps, if any.
first_solid_overlap :: proc(room: Room, actor: Actor) -> (cx: int, hit: bool) {
	min_c, max_c := overlap_cells(room, actor)
	for y in min_c.y ..= max_c.y {
		for x in min_c.x ..= max_c.x {
			if room_is_solid(room, x, y) {
				return x, true
			}
		}
	}
	return
}

// Returns the row of a solid cell the actor overlaps, if any.
first_solid_overlap_y :: proc(room: Room, actor: Actor) -> (cy: int, hit: bool) {
	min_c, max_c := overlap_cells(room, actor)
	for y in min_c.y ..= max_c.y {
		for x in min_c.x ..= max_c.x {
			if room_is_solid(room, x, y) {
				return y, true
			}
		}
	}
	return
}
