const sdl3 = @import("sdl3");

const title: [:0]const u8 = "Techshit";
const window_width: u32 = 1280;
const window_height: u32 = 720;

const target_fps: f32 = 60;

const tile_width: f32 = 32;
const tile_height: f32 = 32;

const Sprite = struct {
    x: f32,
    y: f32,
    w: f32,
    h: f32,
};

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

    pub fn init() !Game {
        return .{
            .window = try sdl3.video.Window.init(title, window_width, window_height, .{}),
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
        const surface = try self.window.getSurface();
        try surface.fillRect(null, surface.mapRgb(18, 18, 18));
        try self.window.updateSurface();
    }

    pub fn deinit(self: *Game) void {
        self.window.deinit();
    }
};
