const entities = @import("entities.zig");

pub const Tile = enum {
    air,
    grass_solid,
    water_slab,
    stone_solid,
    dirt_solid,
    sand_solid,
};

pub const Prop = enum { // like tiles, but from different spritesheet and overlayed on top of tiles
    air,
    tree,
};

pub const world_width = 32;
pub const world_height = 16;
pub const world_depth = 32;

pub const entities_cap = 128;

pub const World = struct {
    tiles: [world_width][world_height][world_depth]Tile,
    props: [world_width][world_height][world_depth]Prop,
    entities: [0]entities.Entity = .{}, // entities_cap size

    ticks: u64 = 0,

    pub fn init() World {
        var result = World{
            .tiles = @splat(@splat(@splat(.air))),
            .props = @splat(@splat(@splat(.air))),
        };

        result.generate();
        return result;
    }

    pub fn tick(self: *World, dt: f32) void {
        for (&self.entities) |*entity| {
            entity.tick(dt);
        }

        self.ticks += 1;
    }

    pub fn generate(self: *World) void {
        const size = 10;
        const start = (world_width - size) / 2;

        for (0..world_width) |x| {
            for (0..world_depth) |z| {
                const inside =
                    x >= start and
                    x < start + size and
                    z >= start and
                    z < start + size;

                if (inside) {
                    self.tiles[x][3][z] = .grass_solid;
                    self.tiles[x][2][z] = .dirt_solid;
                    self.tiles[x][1][z] = .dirt_solid;
                    self.tiles[x][0][z] = .stone_solid;
                } else {
                    self.tiles[x][3][z] = .water_slab;
                }
            }
        }

        self.props[world_width / 2][3][world_depth / 2] = .tree;
    }
};
