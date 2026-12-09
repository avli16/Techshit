const math = @import("math.zig");
const sdl3 = @import("sdl3");

pub const Entity = struct {
    pub fn tick(self: *Entity, dt: f32) void {
        _ = self;
        _ = dt;
    }

    pub fn render(self: *Entity, renderer: sdl3.render.Renderer) !void {
        _ = self;
        _ = renderer;
    }
};
