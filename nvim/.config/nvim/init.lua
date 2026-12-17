vim.loader.enable()

-- Options
vim.g.mapleader = " "
vim.g.maplocalleader = ","
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0

vim.o.showmode = false
vim.o.number = true
vim.o.mouse = "a"
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.signcolumn = "yes"
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true

vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.softtabstop = 2
vim.o.expandtab = true
vim.o.smarttab = true
vim.o.shiftround = true

vim.o.list = true
vim.o.listchars = "tab:» ,trail:·,nbsp:␣"

vim.o.inccommand = "split"
vim.o.cursorline = true
vim.o.scrolloff = 10
-- Silence every bell except ones rung by terminal apps (Claude/agy waiting for input)
vim.o.belloff = "backspace,cursor,complete,copy,ctrlg,error,esc,ex,hangul,lang,mess,showmatch,operator,register,shell,spell,wildmode"
vim.o.confirm = true

vim.o.linebreak = true
vim.o.showbreak = "↪ "
vim.o.laststatus = 3
vim.o.winbar = "%=%m %f"
vim.opt.sessionoptions:remove({ "terminal" })

vim.o.foldlevel = 99
vim.o.termguicolors = true
vim.o.winborder = "rounded"

vim.schedule(function()
    vim.opt.clipboard = "unnamedplus"
end)

vim.diagnostic.config({
    float = { source = "if_many" },
    severity_sort = true,
    jump = {
        on_jump = function(_, bufnr)
            vim.diagnostic.open_float({
                bufnr = bufnr,
                scope = "cursor",
                focus = false,
            })
        end,
    },
})

vim.cmd.packadd("nvim.undotree")

-- Experimental new UI
require("vim._core.ui2").enable({
    enable = true,
})

require("keymaps")
require("autocmds")
require("lsp_setup").setup()
require("statusline")
require("plugins")

-- Remove inactive plugins
vim.api.nvim_create_user_command("Packsync", function()
    local inactive = vim.iter(vim.pack.get())
        :filter(function(x)
            return not x.active
        end)
        :map(function(x)
            return x.spec.name
        end)
        :totable()
    if #inactive == 0 then
        vim.notify("PackSync: nothing to remove")
        return
    end
    vim.notify("PackSync: removing " .. table.concat(inactive, ", "))
    vim.pack.del(inactive)
end, { desc = "Remove inactive pack plugins" })
-- Transparent so kitty's glass shows through; floats stay solid so popup text over code stays readable.
require("tokyonight").setup({
    transparent = true,
    styles = { sidebars = "transparent", floats = "dark" },
})
vim.cmd("colorscheme tokyonight-night")
