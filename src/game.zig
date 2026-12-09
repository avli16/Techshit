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
const prop_width: f32 = 32 * scale_factor;
const prop_height: f32 = 64 * scale_factor;

const camera_speed: f32 = 300.0;
const zoom_speed: f32 = 1.0;
const min_zoom: f32 = 0.25;
const max_zoom: f32 = 4.0;

const ticks_per_second: u64 = 60;
const day_length_seconds: u64 = 600; // 10 minutes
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

fn get_tile_source_rect(tile: world.Tile) ?sdl3.rect.FRect {
    return switch (tile) {
        .air => null,
        .grass_solid => .{
            .x = 0,
            .y = 0 * 32,
            .w = 32,
            .h = 32,
        },
        .water_slab => .{
            .x = 32,
            .y = 2 * 32,
            .w = 32,
            .h = 32,
        },
        .stone_solid => .{
            .x = 0,
            .y = 3 * 32,
            .w = 32,
            .h = 32,
        },
        .dirt_solid => .{
            .x = 0,
            .y = 6 * 32,
            .w = 32,
            .h = 32,
        },
        .sand_solid => .{
            .x = 0,
            .y = 9 * 32,
            .w = 32,
            .h = 32,
        },
    };
}

fn get_prop_source_rect(prop: world.Prop) ?sdl3.rect.FRect {
    return switch (prop) {
        .air => null,
        .tree => .{
            .x = 0,
            .y = 0,
            .w = 32,
            .h = 64,
        },
    };
}

pub const Game = struct {
    window: sdl3.video.Window,
    fps_capper: sdl3.extras.FramerateCapper(f32),
    running: bool = true,

    renderer: sdl3.render.Renderer,
    tiles_atlas: sdl3.render.Texture,
    props_atlas: sdl3.render.Texture,
    entities_atlas: sdl3.render.Texture,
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
        const path = try std.fs.path.joinZ(allocator, &.{ base_path, "assets", filename });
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

        var tiles_atlas = try loadTexture(renderer, allocator, base_path, "terrain.png");
        errdefer tiles_atlas.deinit();

        var props_atlas = try loadTexture(renderer, allocator, base_path, "props.png");
        errdefer props_atlas.deinit();

        var entities_atlas = try loadTexture(renderer, allocator, base_path, "entities.png");
        errdefer entities_atlas.deinit();

        const map = world.World.init();

        return .{
            .window = window,
            .fps_capper = .{
                .mode = .{ .limited = target_fps },
            },

            .renderer = renderer,
            .tiles_atlas = tiles_atlas,
            .props_atlas = props_atlas,
            .entities_atlas = entities_atlas,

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

        self.map.tick(dt);
    }

    fn get_sky_color(self: *Game) sdl3.pixels.Color {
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

    fn is_rect_visible(position: math.Vec2f, size: math.Vec2f) bool {
        return position.x + size.x > 0.0 and
            position.y + size.y > 0.0 and
            position.x < @as(f32, @floatFromInt(window_width)) and
            position.y < @as(f32, @floatFromInt(window_height));
    }

    pub fn render(self: *Game) !void {
        try self.renderer.setDrawColor(self.get_sky_color());
        try self.renderer.clear();

        const tile_size = math.Vec2f.scale(.{ .x = tile_width, .y = tile_height }, self.zoom);

        // TODO: add proper height sorting

        for (0..world.world_width + world.world_depth - 1) |diagonal| {
            for (0..world.world_width) |x| {
                if (diagonal < x)
                    continue;

                const z = diagonal - x;
                if (z >= world.world_depth)
                    continue;

                for (0..world.world_height) |y| {
                    const tile = self.map.tiles[x][y][z];
                    if (tile == .air)
                        continue;

                    const xy = isometric_to_screen(@floatFromInt(x), @floatFromInt(y), @floatFromInt(z));
                    const screen = math.Vec2f.add(math.Vec2f.scale(xy, self.zoom), self.camera);
                    if (!is_rect_visible(screen, tile_size))
                        continue;

                    const source = get_tile_source_rect(tile).?;

                    try self.renderer.renderTexture(
                        self.tiles_atlas,
                        source,
                        .{
                            .x = screen.x,
                            .y = screen.y,
                            .w = tile_width * self.zoom,
                            .h = tile_height * self.zoom,
                        },
                    );
                }
            }
        }

        for (0..world.world_width + world.world_depth - 1) |diagonal| {
            for (0..world.world_width) |x| {
                if (diagonal < x)
                    continue;

                const z = diagonal - x;
                if (z >= world.world_depth)
                    continue;

                for (0..world.world_height) |y| {
                    const tile = self.map.props[x][y][z];
                    if (tile == .air)
                        continue;

                    const xy = isometric_to_screen(@floatFromInt(x), @floatFromInt(y), @floatFromInt(z));
                    const screen = math.Vec2f.add(math.Vec2f.scale(xy, self.zoom), self.camera);
                    if (!is_rect_visible(screen, tile_size))
                        continue;

                    const source = get_prop_source_rect(tile).?;

                    try self.renderer.renderTexture(
                        self.props_atlas,
                        source,
                        .{
                            .x = screen.x,
                            .y = screen.y,
                            .w = prop_width * self.zoom,
                            .h = prop_height * self.zoom,
                        },
                    );
                }
            }
        }

        try self.renderer.present();
    }

    pub fn deinit(self: *Game) void {
        self.tiles_atlas.deinit();
        self.props_atlas.deinit();
        self.entities_atlas.deinit();
        self.renderer.deinit();
        self.window.deinit();
    }
};
