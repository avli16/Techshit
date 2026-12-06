const sdl3 = @import("sdl3");
const std = @import("std");

const Game = @import("game.zig").Game;

pub fn main() !void {
    defer sdl3.shutdown();

    const init_flags = sdl3.InitFlags{ .video = true };
    try sdl3.init(init_flags);
    defer sdl3.quit(init_flags);

    var game = Game{};
    defer game.deinit();
    game.loop();
}
