//! This example implements AST construction based
//! on a streaming parser.

const std = @import("std");
const gemtext = @import("gemtext");

pub fn main(init: std.process.Init) !void {
    var stdin = std.Io.File.stdin().reader(init.io, &.{});
    var stdout = std.Io.File.stdout().writer(init.io, &.{});
    const allocator = init.gpa;

    var document = gemtext.Document.init(allocator);
    defer document.deinit(allocator);

    {
        var parser = gemtext.Parser.init(allocator);
        defer parser.deinit();

        const stream = &stdin.interface;

        while (true) {
            var buffer: [1024]u8 = undefined;
            const len = try stream.readSliceShort(&buffer);
            if (len == 0)
                break;

            var offset: usize = 0;
            while (offset < len) {
                var result = try parser.feed(document.arena.allocator(), buffer[offset..len]);
                offset += result.consumed;
                if (result.fragment) |*frag| {
                    try document.fragments.append(allocator, frag.*);
                }
            }

            if (try parser.finalize(document.arena.allocator())) |*frag| {
                try document.fragments.append(allocator, frag.*);
            }
        }
    }

    try gemtext.renderer.gemtext(
        document.fragments.items,
        &stdout.interface,
    );
}
