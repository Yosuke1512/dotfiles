vim.lsp.config.clangd = {
    cmd = {
        "clangd",
        "--background-index",
    },
    filetypes = {
        "c",
        "cpp",
        "objcpp",
        "cuda",
    },
    root_markers = {
        ".clangd",
        ".clang-tidy",
        ".clang-format",
        "compile_commands.json",
        "compile_flags.txt",
        "configure.ac",
        ".git",
    },
}
