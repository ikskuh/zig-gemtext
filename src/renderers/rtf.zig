const std = @import("std");
const gemtext = @import("../gemtext.zig");
const Fragment = gemtext.Fragment;
const Formatter = @import("Formatter.zig");

const line_ending = "\r\n";

fn fmtRtfText(
    data: []const u8,
    writer: *std.Io.Writer,
) !void {
    const illegal = "\\{}";

    const replacement = [_][]const u8{
        "\\\\",
        "\\{",
        "\\}",
    };

    var last_offset: usize = 0;
    for (data, 0..) |c, index| {
        if (std.mem.indexOf(u8, illegal, &[1]u8{c})) |i| {
            if (index > last_offset) {
                try writer.writeAll(data[last_offset..index]);
            }
            last_offset = index + 1;
            try writer.writeAll(replacement[i]);
        }
    }
    if (data.len > last_offset) {
        try writer.writeAll(data[last_offset..]);
    }
}

pub fn fmtRtf(slice: []const u8, w: *std.Io.Writer) Formatter {
    return .{ .data = slice, .w = w, .fmt = &fmtRtfText };
}

pub const header = "{\\rtf1\\ansi{\\fonttbl{\\f0\\fswiss}{\\f1\\fmodern Courier New{\\*\\falt Monospace};}}" ++ line_ending;
pub const footer = "}" ++ line_ending;

/// Renders a sequence of fragments into a rich text document.
/// `fragments` is a slice of fragments which describe the document,
/// `writer` is a `std.io.Writer` structure that will be the target of the document rendering.
/// The document will be rendered with CR LF line endings.
pub fn render(fragments: []const Fragment, writer: *std.Io.Writer) !void {
    for (fragments) |fragment| {
        switch (fragment) {
            .empty => try writer.writeAll("{\\pard \\ql \\f0 \\sa180 \\li0 \\fi0 \\par}" ++ line_ending),
            .paragraph => |paragraph| try writer.print("{{\\pard \\ql \\f0 \\sa180 \\li0 \\fi0 {f}\\par}}" ++ line_ending, .{fmtRtf(paragraph, writer)}),
            .preformatted => |preformatted| {
                try writer.writeAll("{\\pard \\ql \\f0 \\sa180 \\li0 \\fi0 \\f1 ");
                for (preformatted.text.lines, 0..) |line, i| {
                    if (i > 0)
                        try writer.writeAll("\\line " ++ line_ending);
                    try writer.print("{f}", .{fmtRtf(line, writer)});
                }
                try writer.writeAll("\\par}" ++ line_ending);
            },
            .quote => |quote| {
                try writer.writeAll("{\\pard \\ql \\f0 \\sa180 \\li720 \\fi0 ");
                for (quote.lines, 0..) |line, i| {
                    if (i > 0)
                        try writer.writeAll("\\line " ++ line_ending);
                    try writer.print("{f}", .{fmtRtf(line, writer)});
                }
                try writer.writeAll("\\par}" ++ line_ending);
            },
            .link => |link| {
                try writer.writeAll("{\\pard \\ql \\f0 \\sa180 \\li0 \\fi0 {\\field{\\*\\fldinst{HYPERLINK \"");
                try writer.print("{f}", .{fmtRtf(link.href, writer)});
                try writer.writeAll("\"}}{\\fldrslt{\\ul ");
                if (link.title) |title| {
                    try writer.print("{f}", .{fmtRtf(title, writer)});
                } else {
                    try writer.print("{f}", .{fmtRtf(link.href, writer)});
                }
                try writer.writeAll("}}}\\par}" ++ line_ending);
            },
            .list => |list| for (list.lines, 0..) |line, i| {
                try writer.writeAll("{\\pard \\ql \\f0 \\sa0 \\li360 \\fi-360 \\bullet \\tx360\\tab ");
                try writer.print("{f}", .{fmtRtf(line, writer)});
                if (i == list.lines.len - 1) {
                    try writer.writeAll("\\sa180\\par}" ++ line_ending);
                } else {
                    try writer.writeAll("\\par}" ++ line_ending);
                }
            },
            .heading => |heading| {
                switch (heading.level) {
                    .h1 => try writer.print("{{\\pard \\ql \\f0 \\sa180 \\li0 \\fi0 \\b \\fs36 {f}\\par}}" ++ line_ending, .{fmtRtf(heading.text, writer)}),
                    .h2 => try writer.print("{{\\pard \\ql \\f0 \\sa180 \\li0 \\fi0 \\b \\fs32 {f}\\par}}" ++ line_ending, .{fmtRtf(heading.text, writer)}),
                    .h3 => try writer.print("{{\\pard \\ql \\f0 \\sa180 \\li0 \\fi0 \\b \\fs28 {f}\\par}}" ++ line_ending, .{fmtRtf(heading.text, writer)}),
                }
            },
        }
    }
}
