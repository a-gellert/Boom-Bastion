-- Syntax of every Lua file of the new game, plus globals written by accident:   luajit tools/sky/check_lua.lua
local bad, n = 0, 0
for _, dir in ipairs({ "app", "src" }) do
	local p = io.popen('dir /b /s /a-d "' .. dir .. '\\*.lua" "' .. dir .. '\\*.script" "' .. dir .. '\\*.gui_script" "' .. dir .. '\\*.render_script" 2>nul')
	for f in p:lines() do
		n = n + 1
		local fn, err = loadfile(f)
		if not fn then bad = bad + 1 print(err)
		else
			-- names of globals are in the constants of the bytecode listing
			local out = {}
			local ok, bc = pcall(require, "jit.bc")
			if ok then bc.dump(fn, { write = function(_, s) out[#out + 1] = s end, close = function() end, flush = function() end }, true) end
			for name in table.concat(out):gmatch('GSET[^\n]-; "([%w_]+)"') do
				if not ({ init = 1, update = 1, final = 1, on_input = 1, on_message = 1, on_reload = 1 })[name] then bad = bad + 1 print(f .. ": global " .. name) end
			end
		end
	end
	p:close()
end
print(n .. " files, " .. bad .. " with errors")
os.exit(bad == 0 and 0 or 1)
