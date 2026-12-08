pub const Tile = enum {
    grass,
    dirt,
    stone,
};

pub const world_width = 32;
pub const world_height = 32;

pub const World = struct {
    tiles: [world_width][world_height]Tile,

    pub fn init() World {
        return .{
            .tiles = @splat(@splat(.grass)),
        };
    }
};
