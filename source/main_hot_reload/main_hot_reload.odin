// Hot-reload launcher: loads package game as a dylib, watches its mtime, and
// swaps in rebuilt versions while Game_Memory survives in this process
// (ADR-0002). Each load copies the dylib to a versioned path because dlopen
// caches by path — reloading the same path would return the old library.
package main_hot_reload

import "core:c/libc"
import "core:dynlib"
import "core:fmt"
import "core:os"
import "core:time"

GAME_DLL_PATH :: "build/hot_reload/game.dylib"
GAME_DLL_VERSIONED_FMT :: "build/hot_reload/game_%d.dylib"

Game_API :: struct {
	lib:               dynlib.Library,
	init_window:       proc(),
	init:              proc(),
	update:            proc(),
	should_run:        proc() -> bool,
	shutdown:          proc(),
	shutdown_window:   proc(),
	memory:            proc() -> rawptr,
	memory_size:       proc() -> int,
	hot_reloaded:      proc(mem: rawptr),
	force_reload:      proc() -> bool,
	force_restart:     proc() -> bool,
	modification_time: time.Time,
	version:           int,
}

copy_dll :: proc(to: string) -> bool {
	exit_code := libc.system(fmt.ctprintf("cp %s %s", GAME_DLL_PATH, to))
	if exit_code != 0 {
		fmt.eprintfln("failed to copy %s to %s", GAME_DLL_PATH, to)
		return false
	}
	return true
}

load_game_api :: proc(version: int) -> (api: Game_API, ok: bool) {
	mod_time, mod_time_error := os.last_write_time_by_name(GAME_DLL_PATH)
	if mod_time_error != nil {
		fmt.eprintfln("could not stat %s: %v", GAME_DLL_PATH, mod_time_error)
		return
	}

	versioned_path := fmt.tprintf(GAME_DLL_VERSIONED_FMT, version)
	copy_dll(versioned_path) or_return

	_, ok = dynlib.initialize_symbols(&api, versioned_path, "game_", "lib")
	if !ok {
		fmt.eprintfln(
			"failed to initialize symbols from %s: %s",
			versioned_path,
			dynlib.last_error(),
		)
		return
	}

	api.version = version
	api.modification_time = mod_time
	return
}

unload_game_api :: proc(api: ^Game_API) {
	if api.lib != nil && !dynlib.unload_library(api.lib) {
		fmt.eprintfln("failed to unload library: %s", dynlib.last_error())
	}
	versioned_path := fmt.tprintf(GAME_DLL_VERSIONED_FMT, api.version)
	if os.remove(versioned_path) != nil {
		fmt.eprintfln("failed to remove %s", versioned_path)
	}
}

main :: proc() {
	api, api_ok := load_game_api(0)
	if !api_ok {
		fmt.eprintln("failed to load game API — run `mise run build-hot` first")
		return
	}
	version := 1

	api.init_window()
	api.init()

	// Old libraries stay loaded until a full restart: live Game_Memory may
	// still reference data segments (string literals etc.) inside them.
	old_apis := make([dynamic]Game_API)

	for api.should_run() {
		api.update()

		mod_time, mod_time_error := os.last_write_time_by_name(GAME_DLL_PATH)
		rebuilt := mod_time_error == nil && mod_time != api.modification_time
		restart := api.force_restart()

		if rebuilt || api.force_reload() || restart {
			new_api, new_ok := load_game_api(version)
			if new_ok {
				version += 1
				// A changed Game_Memory layout can't be reinterpreted — restart.
				restart ||= api.memory_size() != new_api.memory_size()

				if restart {
					api.shutdown()
					for &old in old_apis {
						unload_game_api(&old)
					}
					clear(&old_apis)
					unload_game_api(&api)
					api = new_api
					api.init()
				} else {
					append(&old_apis, api)
					memory := api.memory()
					api = new_api
					api.hot_reloaded(memory)
				}
			}
		}

		free_all(context.temp_allocator)
	}

	api.shutdown()
	for &old in old_apis {
		unload_game_api(&old)
	}
	delete(old_apis)
	api.shutdown_window()
	unload_game_api(&api)
}
