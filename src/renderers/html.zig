const std = @import("std");
const gemtext = @import("../gemtext.zig");
const Fragment = gemtext.Fragment;
const Formatter = @import("Formatter.zig");

fn fmtHtmlText(
    data: []const u8,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    const illegal = "<>&\"\'";

    const replacement = [_][]const u8{
        "&lt;",
        "&gt;",
        "&amp;",
        "&quot;",
        "&apos;",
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

pub fn fmtHtml(slice: []const u8, w: *std.Io.Writer) Formatter {
    return .{ .data = slice, .w = w, .fmt = &fmtHtmlText };
}

/// Renders a sequence of fragments into a html document.
/// `fragments` is a slice of fragments which describe the document,
/// `writer` is a `std.io.Writer` structure that will be the target of the document rendering.
/// The document will be rendered with CR LF line endings.
pub fn render(fragments: []const Fragment, writer: *std.Io.Writer) !void {
    const line_ending = "\r\n";
    for (fragments) |fragment| {
        switch (fragment) {
            .empty => try writer.writeAll("<p>&nbsp;</p>\r\n"),
            .paragraph => |paragraph| try writer.print("<p>{f}</p>" ++ line_ending, .{fmtHtml(paragraph, writer)}),
            .preformatted => |preformatted| {
                if (preformatted.alt_text) |alt| {
                    try writer.print("<pre alt=\"{f}\">", .{fmtHtml(alt, writer)});
                } else {
                    try writer.writeAll("<pre>");
                }
                for (preformatted.text.lines, 0..) |line, i| {
                    if (i > 0)
                        try writer.writeAll(line_ending);
                    try writer.print("{f}", .{fmtHtml(line, writer)});
                }
                try writer.writeAll("</pre>" ++ line_ending);
            },
            .quote => |quote| {
                try writer.writeAll("<blockquote>");
                for (quote.lines, 0..) |line, i| {
                    if (i > 0)
                        try writer.writeAll("<br>" ++ line_ending);
                    try writer.print("{f}", .{fmtHtml(line, writer)});
                }
                try writer.writeAll("</blockquote>" ++ line_ending);
            },
            .link => |link| {
                if (link.title) |title| {
                    try writer.print("<p><a href=\"{s}\">{f}</a></p>" ++ line_ending, .{ link.href, fmtHtml(title, writer) });
                } else {
                    try writer.print("<p><a href=\"{s}\">{f}</a></p>" ++ line_ending, .{ link.href, fmtHtml(link.href, writer) });
                }
            },
            .list => |list| {
                try writer.writeAll("<ul>" ++ line_ending);
                for (list.lines) |line| {
                    try writer.print("<li>{f}</li>" ++ line_ending, .{fmtHtml(line, writer)});
                }
                try writer.writeAll("</ul>" ++ line_ending);
            },
            .heading => |heading| {
                switch (heading.level) {
                    .h1 => try writer.print("<h1>{f}</h1>" ++ line_ending, .{fmtHtml(heading.text, writer)}),
                    .h2 => try writer.print("<h2>{f}</h1>" ++ line_ending, .{fmtHtml(heading.text, writer)}),
                    .h3 => try writer.print("<h3>{f}</h1>" ++ line_ending, .{fmtHtml(heading.text, writer)}),
                }
            },
        }
    }
}
