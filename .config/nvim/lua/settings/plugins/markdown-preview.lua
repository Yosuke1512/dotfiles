return {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    ft = { "markdown" },
    -- ビルド済みのバイナリをダウンロードする（Node.js 不要）
    build = "cd app && ./install.sh",
}
