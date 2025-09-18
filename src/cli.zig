const std = @import("std");
const clap = @import("clap");

pub const Args = struct { remove: bool, path: []const u8, verbose: bool, force: bool, quiet: bool, help: bool };

pub const CliError = error{
    MissingPath,
};

pub fn parse_cli() !Args {
    var gpa = std.heap.DebugAllocator(.{}){};
    defer _ = gpa.deinit();

    const params = comptime clap.parseParamsComptime(
        \\-h, --help          Show this help message
        \\-r, --remove        Not only find duplicate files, also remove them
        \\-v, --verbose       Show verbose messages
        \\-f, --force         Forces file removal without asking for confirmation
        \\-q, --quiet         Supresses tool banner and most output except confirmation prompts, duplicate files, and other essential messages
        \\<path>              Where to search for duplicates, REQUIRED
        \\
    );

    const parsers = comptime .{
        .path = clap.parsers.string,
    };

    var diag = clap.Diagnostic{};
    var res = clap.parse(clap.Help, &params, parsers, .{
        .diagnostic = &diag,
        .allocator = gpa.allocator(),
    }) catch |err| {
        try diag.reportToFile(.stderr(), err);
        return err;
    };
    defer res.deinit();

    if (res.args.help != 0) {
        try clap.helpToFile(.stderr(), clap.Help, &params, .{});
        std.process.exit(0);
    }

    if (res.positionals.len == 0) {
        return CliError.MissingPath;
    }

    const path = res.positionals[0] orelse return CliError.MissingPath;
    if (path.len == 0) {
        return CliError.MissingPath;
    }

    return Args{
        .remove = res.args.remove != 0,
        .verbose = res.args.verbose != 0,
        .force = res.args.force != 0,
        .quiet = res.args.quiet != 0,
        .help = res.args.help != 0,
        .path = path,
    };
}
