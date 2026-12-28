return {
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    -- stylua: ignore
    keys = {
      { "<leader>gR", function() require("gitsigns").reset_buffer() end,   desc = "Reset Buffer", },
      { "<leader>gj", function() require("gitsigns").nav_hunk("next") end, desc = "Next Hunk", },
      { "<leader>gk", function() require("gitsigns").nav_hunk("prev") end, desc = "Prev Hunk", },
      { "<leader>gl", function() require("gitsigns").blame_line() end,     desc = "Blame", },
      { "<leader>gp", function() require("gitsigns").preview_hunk() end,   desc = "Preview Hunk", },
      { "<leader>gr", function() require("gitsigns").reset_hunk() end,     desc = "Reset Hunk", },
      { "<leader>gS", function() require("gitsigns").stage_hunk() end,     desc = "Toggle Stage Hunk", },
    },
    opts = {
      signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "󰐊" },
        topdelete = { text = "󰐊" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
    },
  },
  {
    "esmuellert/codediff.nvim",
    dependencies = { "MunifTanjim/nui.nvim" },
    init = function()
      -- Hosts without GitHub access (plugins under <data>/offline-plugins): don't try to download
      -- codediff-watcher on every diff; codediff falls back to polling. An installed watcher
      -- ($CODEDIFF_WATCHER_PATH, plugin root or $PATH) is still used.
      if vim.fn.isdirectory(vim.fn.stdpath("data") .. "/offline-plugins") == 1 then
        vim.env.CODEDIFF_WATCHER_NO_AUTO_INSTALL = "1"
      end
    end,
    cmd = "CodeDiff",
    keys = { { "<leader>gd", "<cmd>CodeDiff main HEAD<cr>", desc = "Diff" } },
  },
  {
    "emrearmagan/atlas.nvim",
    dependencies = {
      "nvim-mini/mini.icons",
      "esmuellert/codediff.nvim",
      "folke/snacks.nvim",
    },
    -- Load on first :Atlas so the token lookup below does not run at every startup.
    cmd = "Atlas",
    opts = function()
      ---@type AtlasConfig
      local opts = {}
      if vim.env.PC_TYPE ~= "work" then
        return opts
      end

      local base_url = vim.env.GITLAB_INSTANCE_URL
      local host = base_url and base_url:match("^https://([^/]+)/?$")
      if not host then
        vim.notify("atlas: set GITLAB_INSTANCE_URL to an https:// GitLab URL", vim.log.levels.WARN)
        return opts
      end

      -- Use $GITLAB_TOKEN if set, otherwise reuse glab's login so no token lives in dotfiles.
      local token = vim.env.GITLAB_TOKEN
      if (token == nil or token == "") and vim.fn.executable("glab") == 1 then
        local res = vim.system({ "glab", "config", "get", "token", "--host", host }, { text = true }):wait()
        token = res.code == 0 and vim.trim(res.stdout or "") or nil
      end
      if token == nil or token == "" then
        local hint = "set GITLAB_TOKEN or run `glab auth login --hostname " .. host .. "`"
        vim.notify("atlas: no GitLab token (" .. hint .. ")", vim.log.levels.WARN)
      end

      opts.providers = {
        gitlab = { base_url = base_url:gsub("/+$", ""), token = token, cache_ttl = 300 },
      }

      local repo_paths = {}
      local repo_paths_json = vim.env.ATLAS_REPO_PATHS
      if repo_paths_json and repo_paths_json ~= "" then
        local ok, decoded = pcall(vim.json.decode, repo_paths_json)
        local valid = repo_paths_json:match("^%s*{") ~= nil and ok and type(decoded) == "table"
        if valid then
          for project, path in pairs(decoded) do
            if type(project) ~= "string" or type(path) ~= "string" then
              valid = false
              break
            end
          end
        end
        if valid then
          repo_paths = decoded
        else
          vim.notify("atlas: ATLAS_REPO_PATHS must be a JSON object of string paths", vim.log.levels.WARN)
        end
      end

      opts.pulls = {
        -- Local clones for checkout and diffs (GitLab project path -> local folder; each * is one
        -- path segment, the most specific key wins). Anything unmapped uses a cached clone.
        repo_config = { paths = repo_paths },
        gitlab = {
          views = {
            {
              name = "Waiting for review",
              key = "1",
              scope = "reviews_for_me",
              state = "opened",
              review_states = { "UNREVIEWED", "REVIEW_STARTED" },
            },
            { name = "Assigned to me", key = "2", scope = "assigned_to_me", state = "opened" },
            { name = "Created by me", key = "3", scope = "created_by_me", state = "opened" },
            { name = "This repo", key = "4", scope = "all", state = "opened", current_repo = true },
          },
        },
      }
      opts.issues = {
        gitlab = {
          views = {
            { name = "Assigned", key = "1", scope = "assigned_to_me", state = "opened" },
            { name = "Created", key = "2", scope = "created_by_me", state = "opened" },
          },
        },
      }
      return opts
    end,
  },
}
