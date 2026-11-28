vim.pack.add({ Github('folke/snacks.nvim'), })
local snacks = require('snacks')


local picker_actions = require('trouble.sources.snacks').actions
picker_actions['flash'] = function(picker)
	require("flash").jump({
		pattern = "^",
		label = { after = { 0, 0 } },
		search = {
			mode = "search",
			exclude = {
				function(win)
					return vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= "snacks_picker_list"
				end,
			},
		},
		action = function(match)
			local idx = picker.list:row2idx(match.pos[1])
			picker.list:_move(idx, true, true)
		end,
	})
end


snacks.setup({
	lazygit = {
		enabled = vim.fn.executable('lazygit') == 1,
		win = {
			border = "rounded",
			wo = {
				winhighlight = "NormalFloat:NormalFloatAlt,FloatBorder:FloatBorderAlt"
			}
		}
	},
	input = {
		enabled = true,
		win = {
			relative = "editor",
			row = -3,
			border = true,
			width = 45,
		}
	},
	image = { enabled = true },
	terminal = {
		enabled = true,
		win = {
			style = "minimal",
			border = "rounded",
			wo = {
				winhighlight = "Normal:NormalFloatAlt"
			},
		}
	},
	notifier = {
		enabled = true,
		style = "minimal",
		top_down = false,
		margin = { bottom = 1, right = 0 }
	},
	picker = {
		layout = "select",
		enabled = true,
		ui_select = true,
		actions = picker_actions,
		win = {
			input = {
				keys = {
					["<Esc>"] = { "close", mode = { "n", "i" } },
					-- ["<A-q>"] = { "close", mode = { "i", "n" } },
					["<Tab>"] = { "list_down", mode = { "i", "n" } },
					["<S-Tab>"] = { "list_up", mode = { "i", "n" } },
					["<C-Down>"] = { "select_and_next", mode = { "i", "n" } },
					["<C-Up>"] = { "select_and_prev", mode = { "i", "n" } },
					["<C-q>"] = { "qflist", mode = { "i", "n" } },
					["<C-t>"] = { "trouble_open", mode = { "i", "n" } },
					["<C-a>"] = { "select_all", mode = { "i", "n" } },
					["<C-s>"] = { "flash", mode = { "i", "n" } },
					["<C-u>"] = { "preview_scroll_up", mode = { "i", "n" } },
					["<C-d>"] = { "preview_scroll_down", mode = { "i", "n" } },
				},
			},
		},
		previewers = {
			git = { native = true },
		},
	},
})

local function picker(fn, opts)
	return function()
		snacks.picker[fn](opts)
	end
end


-- Pickers
vim.keymap.set('n', '<leader>ff', function() snacks.picker() end, { desc = "Smart" })

-- Generic
vim.keymap.set('n', '<leader>fb', picker('buffers', { layout = 'default' }), { desc = "Buffers" })
vim.keymap.set('n', '<leader>fn', picker('notifications'), { desc = "Notifications" })

-- Files and Folders
vim.keymap.set('n', '<leader>fp', picker('projects', { layout = "default" }), { desc = "Projects" })
vim.keymap.set('n', '<leader>fe', picker('explorer'), { desc = "Explorer" })
vim.keymap.set('n', '<leader>fj', picker('smart', { layout = "select" }), { desc = "Smart" })
vim.keymap.set('n', '<leader>fd', picker('files', { layout = 'default' }), { desc = "Files" })

-- Searching
vim.keymap.set('n', '<leader>fk', picker('grep', { layout = 'default' }), { desc = "Grep" })
vim.keymap.set('n', '<leader>fw', picker('grep_word', { layout = 'default' }), { desc = "Grep Word" })
vim.keymap.set('n', '<leader>fl', picker('lines', { layout = 'dropdown' }), { desc = "Lines" })

vim.keymap.set('n', '<leader>fm', picker('marks', { layout = 'dropdown' }), { desc = "Marks" })

-- LSP
vim.keymap.set('n', '<leader>fs', picker('lsp_symbols', { layout = 'dropdown' }), { desc = "Lsp Symbols" })
vim.keymap.set('n', '<leader>fa', picker('lsp_workspace_symbols', { layout = 'default' }), { desc = "Workspace Symbols" })
vim.keymap.set('n', '<leader>fr', picker('lsp_references', { layout = "default" }), { desc = "LSP References" })

-- Help
vim.keymap.set('n', '<leader>fc', snacks.picker.commands, { desc = "Commands" })
vim.keymap.set('n', '<leader>fh', picker('help', { layout = 'default' }), { desc = "Help" })

-- Git
if vim.fn.executable('lazygit') == 1 then
	vim.keymap.set("n", "<leader>gl", function() snacks.lazygit() end, { desc = "Lazy Git" })
end
vim.keymap.set("n", "<leader>gs", picker('git_status', { layout = 'default', }), { desc = "Git Status" })
vim.keymap.set('n', '<leader>gb', picker('git_branches', { layout = 'dropdown' }), { desc = "Git Branch" })

vim.keymap.set('n', '<leader>gh', picker('git_log', { layout = 'ivy' }), { desc = "Git Log" })
vim.keymap.set('n', '<leader>gy', picker('git_log_file', { layout = 'ivy' }), { desc = "Git Log File" })
vim.keymap.set('n', '<leader>gt', picker('git_log_line', { layout = 'ivy' }), { desc = "Git Log Line" })

local function git_cmd(args, title, on_success)
	vim.notify("Running git " .. args[1] .. "...", vim.log.levels.INFO, { title = title })
	vim.system(vim.list_extend({ "git" }, args), { text = true }, vim.schedule_wrap(function(obj)
		local out = vim.trim(obj.stdout ~= "" and obj.stdout or obj.stderr)
		if obj.code == 0 then
			vim.notify(out ~= "" and out or "Done", vim.log.levels.INFO, { title = title })
			if on_success then
				on_success()
			end
		else
			local err = vim.trim(obj.stderr ~= "" and obj.stderr or obj.stdout)
			vim.notify(err ~= "" and err or "Failed", vim.log.levels.ERROR, { title = title })
		end
	end))
end

vim.keymap.set('n', '<leader>gc', function()
	vim.ui.input({ prompt = "Commit Message", scope = "project" }, function(msg)
		if not msg or vim.trim(msg) == "" then
			return
		end
		git_cmd({ "commit", "-m", msg }, "Git Commit")
	end)
end, { desc = "Git Commit" })

vim.keymap.set('n', '<leader>gp', function()
	git_cmd({ "pull" }, "Git Pull", function()
		vim.cmd('checktime')
	end)
end, { desc = "Git Pull" })

vim.keymap.set('n', '<leader>gP', function()
	git_cmd({ "push" }, "Git Push")
end, { desc = "Git Push" })

-- Github
vim.keymap.set('n', '<leader>gop', picker('gh_pr', { layout = 'ivy' }), { desc = "Github PRs" })
vim.keymap.set('n', '<leader>goi', picker('gh_issue', { layout = 'ivy' }), { desc = "Github Issues" })
vim.keymap.set('n', '<leader>goP', function()
	snacks.picker.git_branches({
		title = "PR Base Branch",
		layout = "dropdown",
		all = true,
		confirm = function(current_picker, item)
			current_picker:close()
			if not item or not item.branch then
				return
			end
			local base = item.branch:gsub("^remotes/[^/]+/", "")
			snacks.terminal.open({ "gh", "pr", "create", "--base", base }, {
				cwd = item.cwd,
				interactive = true,
				auto_close = true,
				win = {
					position = "float",
					border = "rounded",
					width = 0.8,
					height = 0.8,
					title = " Create PR -> " .. base .. " ",
					title_pos = "center",
				},
			})
		end,
	})
end, { desc = "Create Github PR" })

-- Terminal
vim.keymap.set({ "n", "t" }, "<C-\\>", function() snacks.terminal.toggle() end, { desc = "Toggle Terminal" })



-- Oil.nvim integration using Snacks.picker

local function oil_prompt()
	Snacks.picker.pick({
		title = "Open Directory",
		finder = "proc",
		cmd = "fd",
		args = { "--type", "d", "--hidden", "--exclude", ".git" },
		layout = "select",
		transform = function(item)
			item.file = item.text
			item.dir = true
		end,
		actions = {
			confirm = function(current_picker, item)
				current_picker:close()
				if item and item.file then
					require('oil').open_float(item.file, { preview = { horizontal = true } })
				end
			end,
		},
	})
end

vim.keymap.set('n', '<leader>eg', oil_prompt, { desc = "Open Directory" })

vim.api.nvim_create_user_command('Highlights', function()
	snacks.picker.highlights()
end, { desc = 'Open Snacks highlights picker' })
