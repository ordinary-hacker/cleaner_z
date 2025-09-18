const std = @import("std");

pub const BANNER =
    "                                                             \x1b[1;36m___\x1b[0m\n" ++
    "                                                                \x1b[1;36m/ /\x1b[0m\n" ++
    "    \x1b[0;35m___     //  ___      ___       __      ___      __\x1b[0m         \x1b[0;36m/ /\x1b[0m\n" ++
    "  \x1b[0;35m//   ) ) // //___) ) //   ) ) //   ) ) //___) ) //  ) )\x1b[0m     \x1b[1;34m/ /\x1b[0m\n" ++
    " \x1b[1;35m//       // //       //   / / //   / / //       //\x1b[0m          \x1b[0;34m/ /\x1b[0m\n" ++
    " \x1b[1;35m((____   // ((____   ((___( (//   / / ((____   //\x1b[0m          \x1b[0;34m/ /___\x1b[0m";

pub const success = "\x1b[32m[SUCCESS]\x1b[0m";
pub const info = "\x1b[34m[INFO]\x1b[0m";
pub const verbose = "\x1b[35m[VERBOSE]\x1b[0m";
pub const question_answer = "\x1b[36m[Q/A]\x1b[0m";
pub const warn = "\x1b[33m[WARN]\x1b[0m";
pub const err = "\x1b[31m[ERROR]\x1b[0m";
