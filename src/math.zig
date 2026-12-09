const sdl3 = @import("sdl3");

pub const Vec2f = struct {
    x: f32,
    y: f32,

    pub fn add(a: Vec2f, b: Vec2f) Vec2f { // (un)fortunately no operator overloading
        return .{
            .x = a.x + b.x,
            .y = a.y + b.y,
        };
    }

    pub fn scale(v: Vec2f, scalar: f32) Vec2f {
        return .{
            .x = v.x * scalar,
            .y = v.y * scalar,
        };
    }

    pub fn length(v: Vec2f) f32 {
        return @sqrt(v.x * v.x + v.y * v.y);
    }

    pub fn normalize(v: Vec2f) Vec2f {
        const len = v.length();
        if (len == 0) return .{ .x = 0, .y = 0 };

        return scale(v, 1.0 / len); // i hope this gets optimalized lol
    }
};

pub fn lerp(a: f32, b: f32, f: f32) f32 {
    return a + (b - a) * f;
}

pub fn lerp_color(a: sdl3.pixels.Color, b: sdl3.pixels.Color, f: f32) sdl3.pixels.Color {
    return .{
        .r = @intFromFloat(lerp(@floatFromInt(a.r), @floatFromInt(b.r), f)),
        .g = @intFromFloat(lerp(@floatFromInt(a.g), @floatFromInt(b.g), f)),
        .b = @intFromFloat(lerp(@floatFromInt(a.b), @floatFromInt(b.b), f)),
        .a = 255,
    };
}
