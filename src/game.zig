const sdl3 = @import("sdl3");
const std = @import("std");

const title: [:0]const u8 = "Techshit";
const window_width: u32 = 1280;
const window_height: u32 = 720;

const target_fps: f32 = 60;

const tile_width: f32 = 32;
const tile_height: f32 = 32;

pub fn isometric_to_screen(x: f32, y: f32, z: f32) struct { x: i32, y: i32 } {
    _ = y;
    return .{
        @intFromFloat((x - z) * tile_width * 0.5),
        @intFromFloat((x + z) * tile_height * 0.25),
    };
}

pub const Game = struct {
    window: sdl3.video.Window,
    fps_capper: sdl3.extras.FramerateCapper(f32),

    running: bool = true,

    renderer: sdl3.render.Renderer,

    pub fn init() !Game {
        const window, const renderer = try sdl3.render.Renderer.initWithWindow(title, window_width, window_height, .{});
        return .{
            .window = window,
            .renderer = renderer,
            .fps_capper = .{
                .mode = .{ .limited = target_fps },
            },
        };
    }

    pub fn loop(self: *Game) !void {
        while (self.running) {
            const dt = self.fps_capper.delay();

            try self.tick(dt);
            try self.render();

            while (sdl3.events.poll()) |event| {
                switch (event) {
                    .quit, .terminating => self.running = false,
                    else => {},
                }
            }
        }
    }

    pub fn tick(self: *Game, dt: f32) !void {
        _ = self;
        _ = dt;
    }

    pub fn render(self: *Game) !void {
        try self.renderer.setDrawColor(.{
            .r = 255,
            .g = 176,
            .b = 15,
            .a = 255,
        });

        try self.renderer.clear();
        try self.renderer.present();
    }

    pub fn deinit(self: *Game) void {
        self.renderer.deinit();
        self.window.deinit();
    }
};
