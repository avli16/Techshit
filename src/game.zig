const sdl3 = @import("sdl3");
const std = @import("std");

const title: [:0]const u8 = "Techshit";
const window_width: u32 = 1280;
const window_height: u32 = 720;

const target_fps: f32 = 60;

const scale_factor: f32 = 2;
const tile_width: f32 = 32 * scale_factor;
const tile_height: f32 = 32 * scale_factor;

const camera_speed: f32 = 300.0;

pub fn isometric_to_screen(x: f32, y: f32, z: f32) struct { x: f32, y: f32 } {
    return .{
        .x = (x - z) * tile_width / 2,
        .y = (x + z) * tile_height / 4 - y * tile_height / 2,
    };
}

inline fn pressed(keys: anytype, scancode: sdl3.Scancode) bool {
    return keys[@backingInt(scancode)];
}

pub const Game = struct {
    window: sdl3.video.Window,
    fps_capper: sdl3.extras.FramerateCapper(f32),

    running: bool = true,

    renderer: sdl3.render.Renderer,
    grass: sdl3.render.Texture,
    camera_x: f32 = window_width / 2,
    camera_y: f32 = window_height / 2,

    pub fn init() !Game {
        const window, const renderer = try sdl3.render.Renderer.initWithWindow(title, window_width, window_height, .{});

        errdefer {
            renderer.deinit();
            window.deinit();
        }

        const allocator = std.heap.smp_allocator;
        const base_path = try sdl3.filesystem.getBasePath();
        defer allocator.free(base_path); // not sure
        const texture_path = try std.fs.path.joinZ(allocator, &[_][]const u8{ base_path, "assets", "tiles", "grass.png" });
        defer allocator.free(texture_path);

        const surface = try sdl3.image.loadFile(texture_path);
        defer surface.deinit();

        const grass = try renderer.createTextureFromSurface(surface);
        try grass.setScaleMode(sdl3.surface.ScaleMode.pixel_art);

        return .{
            .window = window,
            .fps_capper = .{
                .mode = .{ .limited = target_fps },
            },

            .renderer = renderer,
            .grass = grass,
        };
    }

    pub fn loop(self: *Game) !void {
        while (self.running) {
            const dt = self.fps_capper.delay();

            self.tick(dt);
            try self.render();

            while (sdl3.events.poll()) |event| {
                switch (event) {
                    .quit, .terminating => self.running = false,
                    else => {},
                }
            }
        }
    }

    pub fn tick(self: *Game, dt: f32) void {
        const keys = sdl3.keyboard.getState();
        if (pressed(keys, .w)) self.camera_y += camera_speed * dt;
        if (pressed(keys, .s)) self.camera_y -= camera_speed * dt;
        if (pressed(keys, .a)) self.camera_x += camera_speed * dt;
        if (pressed(keys, .d)) self.camera_x -= camera_speed * dt;
        // idk if i should bother with normalizing the movement speed
    }

    pub fn render(self: *Game) !void {
        try self.renderer.setDrawColor(.{ .r = 135, .g = 206, .b = 235, .a = 255 });
        try self.renderer.clear();

        for (0..3) |x| {
            for (0..4) |y| {
                for (0..7) |z| {
                    const xy = isometric_to_screen(@floatFromInt(x), @floatFromInt(y), @floatFromInt(z));
                    try self.renderer.renderTexture(self.grass, null, .{ .x = xy.x + self.camera_x, .y = xy.y + self.camera_y, .w = tile_width, .h = tile_height });
                }
            }
        }

        try self.renderer.present();
    }

    pub fn deinit(self: *Game) void {
        self.grass.deinit();
        self.renderer.deinit();
        self.window.deinit();
    }
};
