const std = @import("std");

pub fn hash_file(path: []const u8) !u64 {
    const file = try std.fs.cwd().openFile(path, .{});
    defer file.close();

    var reader_buf: [65536]u8 = undefined;
    var reader = file.reader(&reader_buf);
    var hasher = std.hash.Wyhash.init(std.math.maxInt(u64));

    var buffer: [65536]u8 = undefined;
    while (true) {
        const bytes = reader.read(&buffer) catch |err| switch (err) {
            error.EndOfStream => break,
            else => return err,
        };
        if (bytes == 0) break;
        hasher.update(buffer[0..bytes]);
    }

    return hasher.final();
}
