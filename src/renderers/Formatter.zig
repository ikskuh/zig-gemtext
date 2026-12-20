const std = @import("std");
const Self = @This();

data: []const u8,
fmt: *const fn (data: []const u8, writer: *std.Io.Writer) std.Io.Writer.Error!void,
pub fn format(self: *const Self, writer: *std.Io.Writer) std.Io.Writer.Error!void {
    try self.fmt(self.data, writer);
}
