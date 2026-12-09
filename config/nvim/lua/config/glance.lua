local glance = require("glance")

glance.setup {
  height = 25,
  border = {
    enable = true,
  },
}

vim.keymap.set("n", "<leader>ld", "<cmd>Glance definitions<cr>", { desc = "Glance: definitions" })
vim.keymap.set("n", "<leader>lu", "<cmd>Glance references<cr>", { desc = "Glance: references (uses)" })
vim.keymap.set("n", "<leader>li", "<cmd>Glance implementations<cr>", { desc = "Glance: implementations" })
