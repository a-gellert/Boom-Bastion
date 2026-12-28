-- Pictures that come as JPEG sheets, ten times lighter than an atlas of the engine: portraits of the crew for the interface, the clouds of the sky.
local M = {}
local SHEETS = { crew = { file = "/art/photos/crew.jpg", map = require("src.data.gen.photos"), pre = "h_" } }

local function texture(name, file)
	local data = sys.load_resource(file)
	local img = data and image.load_buffer(data, { flip_vertically = true })
	if not img then print("ERROR: no picture " .. file) return end
	local f = img.type == image.TYPE_RGBA and graphics.TEXTURE_FORMAT_RGBA or img.type == image.TYPE_LUMINANCE and graphics.TEXTURE_FORMAT_LUMINANCE or graphics.TEXTURE_FORMAT_RGB
	return resource.create_texture("/" .. name .. ".texturec", { type = graphics.TEXTURE_TYPE_2D, width = img.width, height = img.height, format = f }, img.buffer), img
end

local clouds
--- The sheet of the clouds, for the texture0 of a model.
function M.clouds()
	if clouds == nil then clouds = texture("clouds", "/art/photos/clouds.jpg") or false end
	return clouds
end

--- Gives the pictures to the interface under the name "crew". Call it from a script of a game object.
function M.load(gui_url)
	for name, q in pairs(SHEETS) do
		local tex, img = texture(name, q.file)
		if not tex then return end
		local m = q.map
		local anims, geo = {}, {}
		for key, p in pairs(m) do
			if type(p) == "table" then
				local x, y, w, h = p[1], p[2], m.cw, m.ch
				local n = #geo + 1
				geo[n] = { id = q.pre .. key, vertices = { 0, 0, 0, h, w, h, w, 0 }, uvs = { x, y, x, y + h, x + w, y + h, x + w, y }, indices = { 0, 1, 2, 0, 2, 3 } }
				anims[n] = { id = q.pre .. key, width = w, height = h, frame_start = n, frame_end = n + 1, playback = go.PLAYBACK_NONE, fps = 1 }
			end
		end
		local set = resource.create_atlas("/" .. name .. ".texturesetc", { texture = tex, animations = anims, geometries = geo })
		go.set(gui_url, "textures", set, { key = name })
	end
end
return M
