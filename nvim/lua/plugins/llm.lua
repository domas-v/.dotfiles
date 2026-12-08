-- Agent chats, like Emacs agent-shell: Claude Code over ACP (claude-agent-acp,
-- installed with `npm install -g @agentclientprotocol/claude-agent-acp`).
-- Chats are plain markdown buffers, so motions, / search and yanking just work.
--   <leader>an  new chat           <leader>aa  show/hide last chat
--   <leader>al  pick an open chat  <leader>as  grep past chats (Claude Code transcripts)
--   <leader>ar  add selection/buffer to the last chat
-- In a chat: { } cycle chats, /resume restores an earlier Claude Code session.

local function chat_label(bufnr)
    local chat = require("codecompanion").buf_get_chat(bufnr)
    local title = chat and chat.title
    if not title or title == "" then
        -- first line you typed
        for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, 40, false)) do
            if line ~= "" and not line:match("^#") then
                title = line
                break
            end
        end
    end
    return title or ("chat " .. bufnr)
end

local function pick_chat()
    local chats = vim.tbl_filter(function(b)
        return vim.api.nvim_buf_is_valid(b) and vim.bo[b].filetype == "codecompanion"
    end, vim.api.nvim_list_bufs())
    if #chats == 0 then
        return vim.notify("No agent chats open")
    end
    vim.ui.select(chats, { prompt = "Agent chats", format_item = chat_label }, function(bufnr)
        if bufnr then
            require("codecompanion").restore(bufnr)
        end
    end)
end

local function grep_transcripts()
    Snacks.picker.grep({
        title = "Past agent chats",
        cwd = vim.fn.expand("~/.claude/projects"),
        glob = "*.jsonl",
    })
end

return {
    {
        "olimorris/codecompanion.nvim",
        dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
        cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions" },
        opts = {
            interactions = {
                chat = { adapter = "claude_code" },
                inline = { adapter = "claude_code" },
            },
            display = {
                chat = {
                    window = { layout = "vertical", position = "right", width = 0.4 },
                },
            },
        },
        keys = {
            { "<leader>an", "<cmd>CodeCompanionChat<cr>",        desc = "Agent: new chat" },
            { "<leader>aa", "<cmd>CodeCompanionChat Toggle<cr>", desc = "Agent: show/hide chat" },
            { "<leader>al", pick_chat,                           desc = "Agent: pick a chat" },
            { "<leader>as", grep_transcripts,                    desc = "Agent: search past chats" },
            { "<leader>ar", "<cmd>CodeCompanionChat Add<cr>",    mode = { "n", "x" },         desc = "Agent: add to chat" },
        },
    },
    {
        "Cannon07/code-preview.nvim",
        config = function()
            require("code-preview").setup()
        end,
    },
}
