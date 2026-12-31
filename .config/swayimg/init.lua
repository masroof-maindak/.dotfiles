-- swamp theme
local active = os.getenv("HOME") .. "/.config/swayimg/active.lua"
os.execute('[ -f "' .. active .. '" ] || ~/.local/share/darkman/swayimg.sh "$(darkman get)"')
local ok, err = pcall(dofile, active)
if not ok then swayimg.text.status = "theme: " .. err end

-- browse whole dir
swayimg.imagelist.adjacent = true

-- info: always in gallery, toggle in viewer
swayimg.text.timeout = 0
swayimg.text.size = 18
local viewer_info = false
swayimg.gallery.on_image_change(function() swayimg.text.visible = true end)
swayimg.viewer.on_image_change(function() swayimg.text.visible = viewer_info end)

-- info layout
swayimg.viewer.text = {
    topleft = { "{name}", "{frame.width}×{frame.height} · {sizehr} · {format}" },
    topright = { "{list.index}/{list.total}" },
    bottomleft = { "{scale}" },
    bottomright = { "{meta.Exif.Image.Model}", "{meta.Exif.Photo.DateTimeOriginal}" },
}
swayimg.gallery.text = {
    topleft = { "{name}" },
    topright = { "{list.index}/{list.total}" },
}

local pan = 50

local function move(dx, dy)
    local pos = swayimg.viewer.get_position()
    -- floor: touchpad deltas are fractional, API wants ints
    swayimg.viewer.set_abs_position(math.floor(pos.x + dx), math.floor(pos.y + dy))
end

local function zoom(factor)
    swayimg.viewer.set_abs_scale(swayimg.viewer.scale * factor)
end

-- run cmd on current image (%s = quoted path)
local function run(mode, cmd, msg)
    local image = mode.get_image()
    if not image then return end
    os.execute(cmd:format("'" .. image.path:gsub("'", "'\\''") .. "'"))
    swayimg.text.status = msg
end

local confirm = [=[[ "$(printf 'No\nYes' | fuzzel -d -l 2 --placeholder 'Delete image?')" = Yes ]]=]

-- both modes
for _, mode in ipairs({ swayimg.viewer, swayimg.gallery }) do
    mode.on_key("q", function() swayimg.exit() end)
    mode.on_key("Ctrl-d", function() run(mode, "set-wall dark %s", "dark wallpaper set") end)
    mode.on_key("Ctrl-l", function() run(mode, "set-wall light %s", "light wallpaper set") end)
    mode.on_key("Shift-y", function() run(mode, "magick %s png:- | wl-copy -t image/png", "image copied") end)
    mode.on_key("Ctrl-c", function() run(mode, "printf '%%s' %s | wl-copy", "path copied") end)
    mode.on_key("Shift-d", function() run(mode, confirm .. " && rm -- %s", "") end)
end

-- viewer
swayimg.viewer.on_key("i", function()
    viewer_info = not viewer_info
    swayimg.text.visible = viewer_info
end)
swayimg.viewer.on_key("h", function() move(pan, 0) end)
swayimg.viewer.on_key("j", function() move(0, -pan) end)
swayimg.viewer.on_key("k", function() move(0, pan) end)
swayimg.viewer.on_key("l", function() move(-pan, 0) end)
swayimg.viewer.on_key("[", function() zoom(1.1) end)
swayimg.viewer.on_key("]", function() zoom(1 / 1.1) end)
-- natural touchpad pan; ctrl+scroll zoom redone since this replaces the default
swayimg.viewer.on_scroll(function(mods, dx, dy)
    if mods == "Ctrl" then
        local m, s = swayimg.get_mouse_pos(), swayimg.viewer.scale
        swayimg.viewer.set_abs_scale(s - s * dy / 10, m.x, m.y)
    else
        move(-dx * pan, -dy * pan)
    end
end)
swayimg.viewer.on_key("n", function() swayimg.viewer.open("next") end)
swayimg.viewer.on_key("p", function() swayimg.viewer.open("prev") end)

-- gallery
swayimg.gallery.thumb_size = 240
swayimg.gallery.selected_scale = 1.05
swayimg.gallery.on_key("h", function() swayimg.gallery.select("left") end)
swayimg.gallery.on_key("j", function() swayimg.gallery.select("down") end)
swayimg.gallery.on_key("k", function() swayimg.gallery.select("up") end)
swayimg.gallery.on_key("l", function() swayimg.gallery.select("right") end)
