pub const Tile = enum {
    grass,
    dirt,
    stone,
};

pub const world_width = 32;
pub const world_height = 32;

pub const World = struct {
    tiles: [world_width][world_height]Tile,
    heights: [world_width][world_height]f32,

    ticks: u64 = 0,

    pub fn init() World {
        var heights: [world_width][world_height]f32 = @splat(@splat(0.0));
        for (0..world_width) |x| {
            for (0..world_height) |y| {
                const fx: f32 = @floatFromInt(x);
                const fy: f32 = @floatFromInt(y);

                heights[x][y] = @sin(fx * 0.1) * @cos(fy * 0.1) * 8.0;
            }
        }

        return .{
            .tiles = @splat(@splat(.grass)),
            .heights = heights,
        };
    }
};
