-- One "Import <Theme>" action per file in ~/.config/rex/themes (Ghostty format).
local themes = {
  { id = "tokyonight-moon", title = "Tokyo Night Moon", keywords = "tokyonight tokyo night moon" },
  { id = "catppuccin-macchiato", title = "Catppuccin Macchiato", keywords = "catppuccin macchiato" },
}

for _, theme in ipairs(themes) do
  rex.action({
    name = "import_" .. theme.id:gsub("-", "_"),
    title = "Import " .. theme.title .. " Theme",
    category = "Appearance",
    keywords = "theme ghostty dotfiles " .. theme.keywords,
    run = function()
      rex.client.queue("client.theme.import", {
        path = os.getenv("HOME") .. "/.config/rex/themes/" .. theme.id,
      })
    end,
  })
end
