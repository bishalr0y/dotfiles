-- One "Import <Theme>" action per file in ~/.config/rex/themes (Ghostty format).
local themes = {
  { id = "tokyonight-night", title = "Tokyo Night", keywords = "tokyonight tokyo night" },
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
