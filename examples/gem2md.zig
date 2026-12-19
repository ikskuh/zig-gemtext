//! This example implements a AST based parsing which
//! first reads in the whole file into a document, then
//! renders the parsed document again.

const std = @import("std");
const gemtext = @import("gemtext");

pub fn main(init: std.process.Init) !void {
    var stdin = std.Io.File.stdin().reader(init.io, &.{});
    var stdout = std.Io.File.stdout().writer(init.io, &.{});
    var document = try gemtext.Document.parse(std.heap.page_allocator, &stdin.interface);
    defer document.deinit(init.gpa);

    try gemtext.renderer.markdown(document.fragments.items, &stdout.interface);
}
