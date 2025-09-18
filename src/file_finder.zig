const std = @import("std");

pub fn list_files(path: []const u8, allocator: std.mem.Allocator) ![]const []const u8 {
    var dir = try std.fs.cwd().openDir(path, .{ .iterate = true });
    defer dir.close();

    var walker = try dir.walk(allocator);
    defer walker.deinit();

    var files = try std.ArrayList([]const u8).initCapacity(allocator, 0);
    defer files.deinit(allocator);

    while (try walker.next()) |entry| {
        if (entry.kind == .file) {
            const full_path = try std.fs.path.join(allocator, &[_][]const u8{ path, entry.path });
            try files.append(allocator, full_path);
        }
    }

    return try files.toOwnedSlice(allocator);
}
