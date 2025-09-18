const std = @import("std");
const file_finder = @import("file_finder.zig");
const file_hasher = @import("file_hasher.zig");
const cli = @import("cli.zig");
const utils = @import("utils.zig");

fn collectDuplicates(hashes: *std.ArrayList(u64), files: []const []const u8, allocator: std.mem.Allocator) ![]const []const u8 {
    var hash_map = std.AutoHashMap(u64, std.ArrayList(usize)).init(allocator);
    defer {
        var iterator = hash_map.iterator();
        while (iterator.next()) |entry| {
            entry.value_ptr.deinit(allocator);
        }
        hash_map.deinit();
    }

    var i: usize = 0;
    while (i < hashes.items.len) : (i += 1) {
        const hash = hashes.items[i];

        if (hash_map.getPtr(hash)) |list| {
            try list.append(allocator, i);
        } else {
            var list = try std.ArrayList(usize).initCapacity(allocator, 0);
            try list.append(allocator, i);
            try hash_map.put(hash, list);
        }
    }

    var total: usize = 0;
    var iterator = hash_map.iterator();
    while (iterator.next()) |entry| {
        if (entry.value_ptr.items.len > 1) total += entry.value_ptr.items.len - 1;
    }

    var result = try allocator.alloc([]const u8, total);
    var pos: usize = 0;

    iterator = hash_map.iterator();
    while (iterator.next()) |entry| {
        if (entry.value_ptr.items.len > 1) {
            for (entry.value_ptr.items[1..]) |idx| {
                result[pos] = files[idx];
                pos += 1;
            }
        }
    }

    return result;
}

pub fn main() !void {
    var stdout_buf: [8192]u8 = undefined;
    var stderr_buf: [8192]u8 = undefined;

    var stdout_writer = std.fs.File.stdout().writer(&stdout_buf);
    var stderr_writer = std.fs.File.stderr().writer(&stderr_buf);

    const stdout = &stdout_writer.interface;
    const stderr = &stderr_writer.interface;

    const args = try cli.parse_cli();

    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    var allocator = gpa.allocator();

    if (!args.quiet) {
        try std.fs.File.stdout().writeAll(utils.BANNER);
        try std.fs.File.stdout().writeAll("\n");
    }

    if (!args.quiet) {
        try stdout.print("{s} Searching for all files in {s}\n", .{ utils.info, args.path });
        try stdout.flush();
    }

    const files = try file_finder.list_files(args.path, allocator);
    defer {
        for (files) |file| allocator.free(file);
        allocator.free(files);
    }

    var hashes = try std.ArrayList(u64).initCapacity(allocator, 0);
    defer hashes.deinit(allocator);

    for (files) |file| {
        const hash = try file_hasher.hash_file(file);
        try hashes.append(allocator, hash);

        if (args.verbose) {
            try stderr.print("{s} Found file: {s}, with hash: {d}\n", .{ utils.verbose, file, hash });
            try stderr.flush();
        }
    }

    try stdout.print("{s} {d} files found!\n", .{ utils.success, files.len });
    try stdout.flush();
    if (!args.quiet) {
        try stdout.print("{s} Comparing their hashes in the search of any duplicates...\n", .{utils.info});
        try stdout.flush();
    }

    const duplicates = try collectDuplicates(&hashes, files, allocator);
    defer allocator.free(duplicates);

    if (duplicates.len == 0) {
        if (!args.quiet) try stdout.print("{s} No duplicates found!\n", .{utils.info});
        if (!args.quiet) try stdout.flush();
        return;
    }

    if (!args.quiet) try stdout.print("{s} {d} duplicates found! Listing duplicate files...\n", .{ utils.info, duplicates.len });
    if (!args.quiet) try stdout.flush();

    for (duplicates) |duplicate| {
        try stdout.print("- {s}\n", .{duplicate});
        try stdout.flush();
    }

    if (args.remove == false) {
        try stdout.print("{s} Duplicate files listed!", .{utils.success});
        try stdout.flush();
        if (!args.quiet) {
            try stdout.print(" Re-run this command but with -r/--remove to also remove these files automatically or get rid of them yourself.\n", .{});
            try stdout.flush();
        }
        return;
    }

    var remove_file_consent: bool = false;

    if (args.force == true) {
        remove_file_consent = true;
    } else {
        var answer: u8 = 0;

        while (true) {
            if (args.quiet) {
                try stdout.print("{s} Delete duplicate files? [y/n] ", .{utils.question_answer});
                try stdout.flush();
            } else {
                try stdout.print("{s} Next, the duplicate files listed above will be deleted. Continue? [y/n] ", .{utils.question_answer});
                try stdout.flush();
            }

            var buffer: [10]u8 = undefined;
            const bytes_read = try std.fs.File.stdin().read(&buffer);
            if (bytes_read > 0) {
                answer = buffer[0];
                if (answer == 'y' or answer == 'Y') {
                    remove_file_consent = true;
                    break;
                } else if (answer == 'n' or answer == 'N') {
                    break;
                } else if (answer != '\n' and answer != '\r') {
                    try stdout.print("{s} Please type 'Y' or 'N'!\n", .{utils.warn});
                    try stdout.flush();
                }
            }
        }
    }

    if (!remove_file_consent) {
        if (!args.quiet) try stdout.print("{s} Action cancelled! Duplicates won't be erased\n", .{utils.info});
        if (!args.quiet) try stdout.flush();
        return;
    }

    if (!args.quiet) try stdout.print("{s} Removing files...\n", .{utils.info});
    if (!args.quiet) try stdout.flush();

    for (duplicates) |duplicate| {
        std.fs.cwd().deleteFile(duplicate) catch |err| switch (err) {
            error.ReadOnlyFileSystem => {
                try stderr.print("{s} Cannot delete {s}: Read-only filesystem\n", .{ utils.warn, duplicate });
                try stderr.flush();
                continue;
            },
            else => return err,
        };

        if (args.verbose) {
            try stderr.print("{s} Deleted duplicate: {s}\n", .{ utils.verbose, duplicate });
            try stderr.flush();
        }
    }

    try stdout.print("{s} Duplicates deleted!\n", .{utils.success});
    try stdout.flush();
}
