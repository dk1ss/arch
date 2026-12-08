-- Color scheme matching the system theme (theme-switch writes ~/.local/state/current-theme).
-- Opaque background in the theme color: kitty stays glass, Neovim itself is easy to read.
-- Open Neovim windows switch live as soon as theme-switch runs.

local SCHEME = {
  ["midnight"]         = "tokyonight-night",
  ["catppuccin-mocha"] = "catppuccin-mocha",
  ["tokyo-night"]      = "tokyonight-night",
  ["gruvbox"]          = "gruvbox",
  ["nord"]             = "nord",
  ["kanagawa"]         = "kanagawa-wave",
  ["everforest"]       = "everforest",
}
local STATE_DIR = vim.fn.expand("~/.local/state")
local STATE = STATE_DIR .. "/current-theme"

local function current()
  local f = io.open(STATE, "r")
  if not f then return nil end
  local t = (f:read("*l") or ""):gsub("%s+", "")
  f:close()
  return t
end

local function apply()
  local name = SCHEME[current() or ""] or "tokyonight-night"
  if vim.g.colors_name ~= name then
    pcall(vim.cmd.colorscheme, name)
  end
end

-- Watch the folder (more robust than the file itself); wait briefly in case it's written several times
local function watch()
  if vim.g.theme_watch then return end
  vim.g.theme_watch = true
  local pending = false
  local w = (vim.uv or vim.loop).new_fs_event()
  if not w then return end
  w:start(STATE_DIR, {}, function(_, fname)
    if fname ~= "current-theme" or pending then return end
    pending = true
    vim.defer_fn(function() pending = false; apply() end, 150)
  end)
end

return {
  { "ellisonleao/gruvbox.nvim", lazy = true },   -- default contrast: "hard" would match kitty's glass color exactly, which kitty makes transparent
  { "gbprod/nord.nvim", lazy = true },
  { "rebelot/kanagawa.nvim", lazy = true },
  { "neanias/everforest-nvim", lazy = true, main = "everforest", opts = { background = "medium" } },
  -- LazyVim already ships catppuccin and tokyonight
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        apply()
        watch()
      end,
    },
  },
}
