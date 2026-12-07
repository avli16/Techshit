const sdl3 = @import("sdl3");

const Game = @import("game.zig").Game;

pub fn main() !void {
    const init_flags = sdl3.InitFlags{ .audio = true, .video = true };

    try sdl3.init(init_flags);
    defer sdl3.quit(init_flags);

    var game = try Game.init();
    defer game.deinit();

    try game.loop();
}
