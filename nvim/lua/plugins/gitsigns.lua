vim.pack.add({ Github('lewis6991/gitsigns.nvim') })
local gitsigns = require('gitsigns')

gitsigns.setup({
	on_attach = function(bufnr)
		local function map(mode, l, r, opts)
			opts = opts or {}
			opts.buffer = bufnr
			vim.keymap.set(mode, l, r, opts)
		end

		-- Navigation
		map('n', ']h', function()
			if vim.wo.diff then
				vim.cmd.normal({ ']c', bang = true })
			else
				gitsigns.nav_hunk('next')
			end
		end, { desc = "Next Hunk" })

		map('n', '[h', function()
			if vim.wo.diff then
				vim.cmd.normal({ '[c', bang = true })
			else
				gitsigns.nav_hunk('prev')
			end
		end, { desc = "Prev Hunk" })

		-- Preview & Diff
		map('n', '<leader>gd', gitsigns.diffthis, { desc = "Diff File" })
		map('n', '<leader>gx', gitsigns.preview_hunk_inline, { desc = "Preview Hunk Inline" })
		map('n', '<leader>gk', function() gitsigns.blame_line({ full = true }) end, { desc = "Blame Line" })

		-- Stage & Reset
		map('n', '<leader>ga', gitsigns.stage_hunk, { desc = "Stage Hunk" })
		map('v', '<leader>ga', function()
			gitsigns.stage_hunk({ vim.fn.line('.'), vim.fn.line('v') })
		end, { desc = "Stage Hunk" })
		map('n', '<leader>gA', function()
			local hunks = gitsigns.get_hunks(bufnr)
			if hunks and #hunks > 0 then
				gitsigns.stage_buffer()
			else
				gitsigns.reset_buffer_index()
			end
		end, { desc = "Toggle Stage Buffer" })
		map('n', '<leader>gr', gitsigns.reset_hunk, { desc = "Reset Hunk" })
		map('v', '<leader>gr', function()
			gitsigns.reset_hunk({ vim.fn.line('.'), vim.fn.line('v') })
		end, { desc = "Reset Hunk" })
		map('n', '<leader>gR', gitsigns.reset_buffer, { desc = "Reset Buffer" })

		-- Text Object
		map({ 'o', 'x' }, 'ih', gitsigns.select_hunk, { desc = "Select Hunk" })
	end,
})

local function close_gitsigns_diff()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local buf = vim.api.nvim_win_get_buf(win)
		if vim.startswith(vim.api.nvim_buf_get_name(buf), 'gitsigns://') then
			vim.api.nvim_win_close(win, false)
		end
	end
end

vim.api.nvim_create_autocmd('BufWinEnter', {
	group = vim.api.nvim_create_augroup('GitsignsDiffClose', { clear = true }),
	pattern = 'gitsigns://*',
	callback = function(args)
		local dbuf = args.buf
		local dwin = vim.api.nvim_get_current_win()
		vim.schedule(function()
			if not vim.api.nvim_buf_is_valid(dbuf) or not vim.api.nvim_win_is_valid(dwin) then
				return
			end

			local diff_bufs = {}
			for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
				if vim.wo[win].diff then
					local buf = vim.api.nvim_win_get_buf(win)
					vim.keymap.set('n', 'q', close_gitsigns_diff, { buffer = buf, desc = "Close Diff" })
					if buf ~= dbuf then
						table.insert(diff_bufs, buf)
					end
				end
			end

			vim.api.nvim_create_autocmd('WinClosed', {
				pattern = tostring(dwin),
				once = true,
				callback = function()
					vim.schedule(function()
						for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
							local buf = vim.api.nvim_win_get_buf(win)
							if vim.startswith(vim.api.nvim_buf_get_name(buf), 'gitsigns://') then
								return
							end
						end
						for _, buf in ipairs(diff_bufs) do
							if vim.api.nvim_buf_is_valid(buf) then
								pcall(vim.keymap.del, 'n', 'q', { buffer = buf })
							end
						end
					end)
				end,
			})
		end)
	end,
})
