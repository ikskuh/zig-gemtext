//! This example implements a streaming converter for gemini text to HTML.
//! It reads data indefinitly from stdin and will output each recognized
//! text fragment as soon as possible.

const std = @import("std");
const gemtext = @import("gemtext");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    var stdin = std.Io.File.stdin().reader(init.io, &.{});
    const stream = &stdin.interface;
    var stdout = std.Io.File.stdout().writer(init.io, &.{});

    var buffer: [16384]u8 = undefined;

    var parser = gemtext.Parser.init(allocator);
    defer parser.deinit();

    while (true) {
        const length = try stream.readSliceShort(&buffer);
        if (length == 0)
            break;

        var arena = std.heap.ArenaAllocator.init(allocator);
        defer arena.deinit();
        const arena_allocator = arena.allocator();

        var offset: usize = 0;
        while (offset < length) {
            var result = try parser.feed(arena_allocator, buffer[offset..length]);
            if (result.fragment) |*frag| {
                defer frag.free(arena_allocator);

                try gemtext.renderer.html(&[_]gemtext.Fragment{frag.*}, &stdout.interface);
            }
            offset += result.consumed;
        }
    }
    var frag = try parser.finalize(allocator);
    if (frag) |*frg| {
        defer frg.free(allocator);

        try gemtext.renderer.html(&[_]gemtext.Fragment{frg.*}, &stdout.interface);
    }
}
