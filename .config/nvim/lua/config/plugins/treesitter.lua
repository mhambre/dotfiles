local ensure_installed = {
  "lua",
  "vim",
  "vimdoc",
  "python",
  "javascript",
  "typescript",
  "tsx",
  "svelte",
  "html",
  "css",
  "graphql",
  "http",
  "prisma",
  "rust",
  "go",
  "c",
  "cpp",
  "bash",
  "json",
  "yaml",
  "toml",
  "markdown",
  "markdown_inline",
}

return {
  "nvim-treesitter/nvim-treesitter",
  -- main branch requires nvim 0.12
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local ts = require("nvim-treesitter")
    ts.install(ensure_installed)

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("treesitter_start", {}),
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(args.match)
        if not lang then
          return
        end

        local function start()
          if not vim.api.nvim_buf_is_loaded(args.buf)
            or vim.bo[args.buf].filetype ~= args.match
            or not vim.treesitter.get_parser(args.buf, lang)
          then
            return false
          end

          vim.treesitter.start(args.buf, lang)
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          return true
        end

        if not start() and vim.tbl_contains(ts.get_available(), lang) then
          -- queries alone can make an unusable parser count as installed
          local force = vim.tbl_contains(ts.get_installed(), lang)
          ts.install(lang, { force = force }):await(function(err, installed)
            if not err and installed then
              start()
            end
          end)
        end
      end,
    })
  end,
}
