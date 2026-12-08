local notes = require("config.notes")

local function pick_notes(folder, title, exclude)
    return Snacks.picker.files({
        title = title,
        cwd = vim.fs.joinpath(tostring(Obsidian.dir), folder),
        ft = "md",
        exclude = exclude,
    })
end

return {
    {
        "obsidian-nvim/obsidian.nvim",
        version = "*",
        ft = "markdown",
        dependencies = { "nvim-lua/plenary.nvim" },
        opts = {
            legacy_commands = false,
            workspaces = {
                {
                    name = "in obs",
                    path = notes.vault,
                },
            },
            picker = {
                name = "snacks.picker",
            },
            -- render-markdown.nvim handles rendering; obsidian's UI double-conceals
            ui = {
                enable = false,
            },
            templates = {
                folder = notes.templates,
            },
            daily_notes = {
                folder = "daily",
                date_format = "YYYY-MM-DD",
                template = "daily-note-nvim.md",
                workdays_only = false,
            },
            checkbox = {
                order = { " ", "x" },
            },
            note_id_func = function(title)
                return title
            end,
            callbacks = {
                -- obsidian maps <C-x> to date decrement; keep the global bufdelete
                enter_note = function(note)
                    pcall(vim.keymap.del, "n", "<C-x>", { buffer = note.bufnr })
                end,
            },
        },
        keys = {
            {
                "<leader>ni",
                function()
                    vim.cmd.edit(notes.inbox)
                end,
                desc = "Open notes inbox",
            },
            { "<leader>nb",   "<cmd>Obsidian backlinks<cr>",                                              desc = "Show note backlinks" },
            { "<leader>np",   function() return pick_notes("projects", "Projects", { "archive/**" }) end, desc = "Pick a project" },
            { "<leader>na",   function() return pick_notes("areas", "Areas") end,                         desc = "Pick an area" },
            { "<leader>nn",   function() return pick_notes("notes", "Notes") end,                         desc = "Pick a note" },
            { "<leader><cr>", "<cmd>Obsidian toggle_checkbox<cr>", mode = { "n", "x" }, desc = "Toggle checkbox" },
        },
    },
}
