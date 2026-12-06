const sdl3 = @import("sdl3");

const math = @import("math.zig");

pub const Game = struct {
    window_title: [:0]const u8 = "Techshit",
    window_width: u32 = 640,
    window_height: u32 = 480,
    target_fps: u32 = 60,

    window: ?*sdl3.video.Window,
    fps_capper: sdl3.extras.FramerateCapper(f32),

    running: bool = true,

    pub fn init(self: *Game) !void {
        self.window = try sdl3.video.Window.init(self.window_title, self.window_width, self.window_height, .{});
        self.fps_capper = sdl3.extras.FramerateCapper(f32){ .mode = .{ .limited = self.target_fps } };
    }

    pub fn loop(self: *Game) !void {
        while (self.running) {
            const dt = self.fps_capper.delay();
            self.tick(dt);
            self.render();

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
        _ = self;
    }

    pub fn deinit(self: *Game) !void {
        if (self.window) |window| {
            window.deinit();
        }
    }
};
