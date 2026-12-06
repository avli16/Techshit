pub const Vec2f = @Vector(2, f32);
pub const Vec3f = @Vector(3, f32);
pub const Vec4f = @Vector(4, f32);

pub const Mat4f = [4]Vec4f;

pub fn vecLength(v: anytype) @TypeOf(v[0]) {
    return @sqrt(@reduce(.Add, v * v));
}

pub fn vecNormalize(v: anytype) @TypeOf(v) {
    return v / @as(@TypeOf(v), @splat(vecLength(v)));
}
