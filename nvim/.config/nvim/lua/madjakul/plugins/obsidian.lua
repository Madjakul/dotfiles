-- lua/madjakul/plugins/obsidian.lua
-- Your Obsidian vault from Neovim (obsidian-nvim/obsidian.nvim, the maintained fork).
-- Installed only on machines where OBSIDIAN_VAULT points at a vault, e.g. in
-- ~/.local/bin/private_aliases:   export OBSIDIAN_VAULT="$HOME/Documents/postdoc"
-- Sync still runs through the Obsidian app (Self-hosted LiveSync): edits made here
-- reach your other devices once Obsidian is open on this computer.

local vault = vim.env.OBSIDIAN_VAULT
if not vault or vault == "" then
    return {}
end
-- vim.fs.normalize expands ~ and $VARS; vim.fn.expand would also apply 'wildignore'
vault = vim.fs.normalize(vault)
if vim.fn.isdirectory(vault) == 0 then
    return {}
end

return {
    "obsidian-nvim/obsidian.nvim",
    version = "*",
    cmd = "Obsidian",
    event = {
        "BufReadPre " .. vault .. "/*.md",
        "BufNewFile " .. vault .. "/*.md",
    },
    keys = {
        { "<leader>oo", "<cmd>Obsidian quick_switch<cr>", desc = "Obsidian: open note" },
        { "<leader>os", "<cmd>Obsidian search<cr>", desc = "Obsidian: search vault" },
        { "<leader>on", "<cmd>Obsidian new<cr>", desc = "Obsidian: new note" },
        { "<leader>ot", "<cmd>Obsidian today<cr>", desc = "Obsidian: today's note" },
        { "<leader>ob", "<cmd>Obsidian backlinks<cr>", desc = "Obsidian: backlinks" },
    },
    opts = {
        legacy_commands = false,
        workspaces = { { name = "vault", path = vault } },
        -- [[links]] and #tags complete through the plugin's built-in LSP (obsidian-ls)
        picker = { name = "telescope.nvim" },
        -- render-markdown.nvim already renders Markdown; two renderers fight
        ui = { enable = false },
    },
}
