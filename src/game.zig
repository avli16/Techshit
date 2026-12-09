const sdl3 = @import("sdl3");
const std = @import("std");

const math = @import("math.zig");
const world = @import("world.zig");

const title: [:0]const u8 = "Techshit";
const window_width: u32 = 1280;
const window_height: u32 = 720;

const target_fps: f32 = 60;

const scale_factor: f32 = 3; // base size
const tile_width: f32 = 32 * scale_factor;
const tile_height: f32 = 32 * scale_factor;

const camera_speed: f32 = 300.0;
const zoom_speed: f32 = 1.0;
const min_zoom: f32 = 0.25;
const max_zoom: f32 = 4.0;

const ticks_per_second: u64 = 60;
const day_length_seconds: u64 = 120;
const day_length: u64 = ticks_per_second * day_length_seconds;

fn isometric_to_screen(x: f32, y: f32, z: f32) math.Vec2f {
    return .{
        .x = (x - z) * tile_width / 2.0,
        .y = (x + z) * tile_height / 4.0 - y * tile_height / 2.0,
    };
}

pub fn screen_to_isometric(pos: math.Vec2f) math.Vec2f {
    return .{
        .x = pos.x / tile_width + 2.0 * pos.y / tile_height,
        .y = -pos.x / tile_width + 2.0 * pos.y / tile_height,
    };
}

inline fn pressed(keys: anytype, scancode: sdl3.Scancode) bool {
    return keys[@backingInt(scancode)];
}

const Tiles = struct {
    grass: sdl3.render.Texture,
    dirt: sdl3.render.Texture,
    stone: sdl3.render.Texture,

    fn deinit(self: *Tiles) void {
        self.grass.deinit();
        self.dirt.deinit();
        self.stone.deinit();
    }
};

pub const Game = struct {
    window: sdl3.video.Window,
    fps_capper: sdl3.extras.FramerateCapper(f32),
    running: bool = true,

    renderer: sdl3.render.Renderer,
    tiles: Tiles,
    dawn_sky_color: sdl3.pixels.Color = .{ .r = 240, .g = 150, .b = 100, .a = 255 },
    noon_sky_color: sdl3.pixels.Color = .{ .r = 135, .g = 206, .b = 235, .a = 255 },
    midnight_sky_color: sdl3.pixels.Color = .{ .r = 15, .g = 20, .b = 45, .a = 255 },

    mouse_position: math.Vec2f = .{ .x = 0, .y = 0 },

    camera: math.Vec2f = .{
        .x = window_width / 2,
        .y = window_height / 2,
    },
    zoom: f32 = 1.0,
    map: world.World,

    fn loadTexture(renderer: sdl3.render.Renderer, allocator: std.mem.Allocator, base_path: []const u8, filename: []const u8) !sdl3.render.Texture {
        const path = try std.fs.path.joinZ(allocator, &.{ base_path, "assets", "tiles", filename });
        defer allocator.free(path);

        const surface = try sdl3.image.loadFile(path);
        defer surface.deinit();

        const texture = try renderer.createTextureFromSurface(surface);
        try texture.setScaleMode(sdl3.surface.ScaleMode.pixel_art);

        return texture;
    }

    pub fn init() !Game {
        const window, const renderer = try sdl3.render.Renderer.initWithWindow(title, window_width, window_height, .{});

        errdefer {
            renderer.deinit();
            window.deinit();
        }

        const allocator = std.heap.smp_allocator;
        const base_path = try sdl3.filesystem.getBasePath();
        defer allocator.free(base_path);

        var tiles = Tiles{
            .grass = try loadTexture(renderer, allocator, base_path, "grass.png"),
            .dirt = try loadTexture(renderer, allocator, base_path, "dirt.png"),
            .stone = try loadTexture(renderer, allocator, base_path, "stone.png"),
        };
        errdefer tiles.deinit();

        const map = world.World.init();

        return .{
            .window = window,
            .fps_capper = .{
                .mode = .{ .limited = target_fps },
            },

            .renderer = renderer,
            .tiles = tiles,

            .map = map,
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
                    .mouse_motion => {
                        self.mouse_position = .{ .x = event.mouse_motion.x, .y = event.mouse_motion.y };
                    },
                    .mouse_wheel => {
                        self.zoom = @max(min_zoom, @min(self.zoom * @exp(zoom_speed * event.mouse_wheel.scroll_y), max_zoom));
                    },
                    else => {},
                }
            }
        }
    }

    pub fn tick(self: *Game, dt: f32) void {
        const keys = sdl3.keyboard.getState();

        var direction = math.Vec2f{ .x = 0.0, .y = 0.0 };
        if (pressed(keys, .w)) direction.y += 1.0;
        if (pressed(keys, .s)) direction.y -= 1.0;
        if (pressed(keys, .a)) direction.x += 1.0;
        if (pressed(keys, .d)) direction.x -= 1.0;
        direction = math.Vec2f.normalize(direction);
        self.camera = math.Vec2f.add(
            self.camera,
            math.Vec2f.scale(direction, camera_speed * dt),
        );

        if (pressed(keys, .q)) self.zoom = @min(self.zoom + zoom_speed * dt, max_zoom);
        if (pressed(keys, .e)) self.zoom = @max(self.zoom - zoom_speed * dt, min_zoom);

        self.map.ticks += 1;
    }

    fn getTileTexture(self: *Game, tile: world.Tile) *sdl3.render.Texture {
        return switch (tile) {
            .grass => &self.tiles.grass,
            .dirt => &self.tiles.dirt,
            .stone => &self.tiles.stone,
        };
    }

    fn getSkyColor(self: *Game) sdl3.pixels.Color {
        const time = self.map.ticks % day_length;
        const day_progress = @as(f32, @floatFromInt(time)) / @as(f32, @floatFromInt(day_length));
        if (day_progress < 0.25) { // midnight > dawn
            return math.lerp_color(self.midnight_sky_color, self.dawn_sky_color, day_progress / 0.25);
        } else if (day_progress < 0.5) { // dawn > noon
            return math.lerp_color(self.dawn_sky_color, self.noon_sky_color, (day_progress - 0.25) / 0.25);
        } else if (day_progress < 0.75) { // noon > dawn
            return math.lerp_color(self.noon_sky_color, self.dawn_sky_color, (day_progress - 0.5) / 0.25);
        } else { // dawn > midnight
            return math.lerp_color(self.dawn_sky_color, self.midnight_sky_color, (day_progress - 0.75) / 0.25);
        }
    }

    fn isRectVisible(position: math.Vec2f, size: math.Vec2f) bool {
        return position.x + size.x > 0.0 and
            position.y + size.y > 0.0 and
            position.x < @as(f32, @floatFromInt(window_width)) and
            position.y < @as(f32, @floatFromInt(window_height));
    }

    pub fn render(self: *Game) !void {
        try self.renderer.setDrawColor(self.getSkyColor());
        try self.renderer.clear();

        const tile_size = math.Vec2f.scale(.{ .x = tile_width, .y = tile_height }, self.zoom);

        // TODO: add proper height sorting
        for (0..world.world_width + world.world_height - 1) |diagonal| {
            for (0..world.world_width) |x| {
                if (diagonal < x)
                    continue;

                const z = diagonal - x;
                if (z >= world.world_height)
                    continue;

                const height = self.map.heights[x][z];
                const xy = isometric_to_screen(@floatFromInt(x), height, @floatFromInt(z));
                const screen = math.Vec2f.add(math.Vec2f.scale(xy, self.zoom), self.camera);

                if (!isRectVisible(screen, tile_size)) // optimizacjon!
                    continue;

                const tile = self.map.tiles[x][z];
                const texture = self.getTileTexture(tile).*;
                try self.renderer.renderTexture(texture, null, .{
                    .x = xy.x * self.zoom + self.camera.x,
                    .y = xy.y * self.zoom + self.camera.y,
                    .w = tile_width * self.zoom,
                    .h = tile_height * self.zoom,
                });
            }
        }

        try self.renderer.present();
    }

    pub fn deinit(self: *Game) void {
        self.tiles.deinit();
        self.renderer.deinit();
        self.window.deinit();
    }
};
