-- Animated dashboard logo: n / p to cycle, r to replay, d to disable, a to animate again
-- The last effect and the on/off choice are remembered between launches
-- Effects inspired by the lettering pieces in github.com/kailashsr38/ascii-magic-art (MIT)
local dashboard = require("alpha.themes.dashboard")
local floor, sin, cos, min, max, abs = math.floor, math.sin, math.cos, math.min, math.max, math.abs

-- Split the static header into cells, keyed by position
local logo, LW, LH = {}, 0, 0
for _, line in ipairs(dashboard.section.header.val) do
    if line:find("█", 1, true) then
        local row = {}
        for x, ch in ipairs(vim.fn.split(line, "\\zs")) do
            if ch ~= " " then row[x - 1] = ch; LW = max(LW, x) end
        end
        logo[LH] = row
        LH = LH + 1
    end
end
local X0, Y0 = 7, 7 -- room around the logo for flames, snow and rain
local W, H = LW + X0 * 2, Y0 + LH + 4

-- Too small for the animation: keep the static header
if vim.o.columns < W or vim.o.lines < H + 25 then return end

local cells = {}
for y = 0, LH - 1 do for x = 0, LW - 1 do
    if logo[y][x] then cells[#cells + 1] = { x = x, y = y, ch = logo[y][x] } end
end end

-- Helpers
local function clamp(v) return max(0, min(1, v)) end
local function smooth(v) v = clamp(v); return v * v * (3 - 2 * v) end
local function hash(x, y, s)
    local v = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
    return v - floor(v)
end
local function noise(x, y, s)
    local xi, yi = floor(x), floor(y)
    local u, v = smooth(x - xi), smooth(y - yi)
    local a = hash(xi, yi, s) * (1 - u) + hash(xi + 1, yi, s) * u
    local b = hash(xi, yi + 1, s) * (1 - u) + hash(xi + 1, yi + 1, s) * u
    return a * (1 - v) + b * v
end
local colors = {}
local function hl(fg, bg)
    local name = "Logo_" .. fg .. (bg and "_" .. bg or "")
    if not colors[name] then
        colors[name] = { fg = "#" .. fg, bg = bg and "#" .. bg }
        vim.api.nvim_set_hl(0, name, colors[name])
    end
    return name
end
-- A colour ramp: 0..1 to a highlight (32 steps), plus the same as hex for pixels (16 steps)
local function ramp(...)
    local stops, out, hexes = { ... }, {}, {}
    for i = 0, 31 do
        local p = i / 31 * (#stops - 1)
        local j = min(#stops - 2, floor(p))
        local rgb = ""
        for k = 1, 5, 2 do
            local a, b = tonumber(stops[j + 1]:sub(k, k + 1), 16), tonumber(stops[j + 2]:sub(k, k + 1), 16)
            rgb = rgb .. ("%02x"):format(floor(a + (b - a) * (p - j) + 0.5))
        end
        out[i], hexes[i] = hl(rgb), rgb
    end
    return function(v) return out[floor(clamp(v) * 31 + 0.5)] end,
        function(v) return hexes[floor(clamp(v) * 15 + 0.5) * 2] end
end
local function at(x, y) return logo[y] and logo[y][x] end

-- Pixels: each cell is two, drawn with half blocks
local function half_blocks(set, x, y, upper, lower)
    if upper and upper == lower then set(x, y, "█", hl(upper))
    elseif upper then set(x, y, "▀", hl(upper, lower))
    elseif lower then set(x, y, "▄", hl(lower)) end
end
-- Draw w x h pixels with the top left corner at a cell; pixel(x, y) returns a colour or nil
local function sprite(set, left, top, w, h, pixel)
    for y = 0, h / 2 - 1 do for x = 0, w - 1 do
        half_blocks(set, left + x, top + y, pixel(x, y * 2), pixel(x, y * 2 + 1))
    end end
end
local function bitmap(rows, paint)
    return function(x, y) return paint[rows[y + 1]:sub(x + 1, x + 1)] end
end
-- Free-form pixels behind the logo: plot(x, y) with y in half rows, then flush
local function canvas(set)
    local px = {}
    local function plot(x, y, color)
        x, y = floor(x), floor(y)
        local row = floor(y / 2)
        if x < -X0 or x >= LW + X0 or row < -Y0 or row >= H - Y0 then return end
        local key = (row + Y0) * W + x + X0
        px[key] = px[key] or {}
        px[key][y % 2 + 1] = color
    end
    local function flush()
        for key, cell in pairs(px) do
            local x, y = key % W - X0, floor(key / W) - Y0
            if not at(x, y) then half_blocks(set, x, y, cell[1], cell[2]) end
        end
    end
    return plot, flush
end
-- Fade a colour into the dark, in 8 steps
local function fade(hex, v)
    v = floor(clamp(v) * 8 + 0.5) / 8
    local out = ""
    for k, base in ipairs({ 16, 19, 26 }) do
        out = out .. ("%02x"):format(floor(base + (tonumber(hex:sub(k * 2 - 1, k * 2), 16) - base) * v))
    end
    return out
end
local function pick(list, r) return list[1 + floor(r * #list) % #list] end

local BLUE = ramp("345ca0", "5c8fdd", "a9c4eb")
local GLOW, GLOW_HEX = ramp("1b2233", "345ca0", "5c8fdd", "a9c4eb", "ffffff")
local FIRE, FIRE_HEX = ramp("2a0a06", "6b1408", "b8300c", "ee6a12", "ffb03a", "ffe7a0", "fffbe8")
local HEAT = ramp("5c8fdd", "8a5a6a", "d8501a", "ffb03a", "ffffff")
local GREEN = ramp("04140a", "0b4a22", "17a34a", "86efac", "f0fff4")
local RAINBOW, RAINBOW_HEX = ramp("ff5f6d", "ffc371", "f9f871", "5ee7a0", "4fc3f7", "a78bfa", "ff5f9e", "ff5f6d")
local PLASMA = ramp("1a2a6c", "5c8fdd", "a9c4eb", "f2c46d", "e0607e", "1a2a6c")
local AURORA = ramp("123a5a", "1fae8b", "7cf5c4", "6aa8ff", "8a6bff", "123a5a")
local SNOW = ramp("3a4660", "8fa6c8", "ffffff")
local DIM, RED, CYAN, WHITE = hl("2c3344"), hl("ff2e54"), hl("22b8ff"), hl("f4f7ff")
local PINK = ramp("2b1526", "7a2a5c", "ff5fa8", "ffd6ea")
local JUNK = vim.split("01<>/\\|=+*#%&$@?!{}[]", "")

-- The topmost logo cell of each column
local surface = {}
for _, p in ipairs(cells) do surface[p.x] = min(surface[p.x] or LH, p.y) end
local EIGHTHS = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }

local names, fx = {}, {}
local function effect(name, fn) names[#names + 1] = name; fx[name] = fn end

-- Flames lick up from the letters: heat fades with the distance to the letter below, torn by noise
effect("fire", function(set, t)
    t = floor(t * 10) / 10 * 0.35 -- slow burn: lower is calmer. 10 steps a second is enough at this pace
    local function flame(x, py)
        local y = py / 2
        local sx = floor(x + (noise(y * 0.3 - t * 2, t * 0.5, 3) - 0.5) * 3 + 0.5)
        local from = max(0, floor(y))
        while from < LH and not at(sx, from) do from = from + 1 end
        if from == LH then return end
        local reach = 3 + 4.5 * noise(x * 0.12, t * 1.2, 4)
        local v = 1 - (from - y) / reach + (noise(x * 0.3, y * 0.5 + t * 5, 1) - 0.5) * 0.75
        if v <= 0.12 then return end
        -- Dimmer between the letters, so they stay readable
        return FIRE_HEX(min(1, v) * (floor(y) > (surface[x] or LH) and 0.4 or 0.72))
    end
    for y = -Y0, LH - 1 do for x = -4, LW + 3 do
        if not at(x, y) then half_blocks(set, x, y, flame(x, y * 2), flame(x, y * 2 + 1)) end
    end end
    for _, p in ipairs(cells) do
        local v = 0.72 + 0.1 * p.y / LH + 0.1 * noise(p.x * 0.09, p.y * 0.3 + t * 0.9, 7)
        -- Slanted edge glyphs leave part of their cell open: let the flames show through
        local open = p.ch ~= "█" and (not at(p.x - 1, p.y) and flame(p.x - 1, p.y * 2) or not at(p.x + 1, p.y) and flame(p.x + 1, p.y * 2))
        set(p.x, p.y, p.ch, open and hl(FIRE_HEX(v), open) or FIRE(v))
    end
end)

-- Always solid white; bursts tear rows sideways and pull red and blue copies out from behind
effect("glitch", function(set, t)
    local slot, age, tick = floor(t / 1.3), t % 1.3, floor(t * 18)
    local burst = hash(slot, 1) > 0.2 and age < 0.5 and hash(tick, 2) > 0.2
    local split = burst and 1 + floor(hash(tick, 3) * 4) or hash(tick, 4) > 0.9 and 1 or 0
    local tear, ghost = {}, {}
    if burst then
        for band = 1, 3 do
            local first = floor(hash(tick, band, 5) * LH)
            for y = first, first + floor(hash(tick, band, 6) * 2) do
                tear[y] = floor((hash(tick, band, 7) - 0.5) * 16)
                ghost[y] = hash(tick, band, 8) > 0.7 and (band % 2 == 0 and RED or CYAN) or nil
            end
        end
    end
    if split > 0 then
        for _, p in ipairs(cells) do set(p.x + (tear[p.y] or 0) - split, p.y, p.ch, RED) end
        for _, p in ipairs(cells) do set(p.x + (tear[p.y] or 0) + split, p.y, p.ch, CYAN) end
    end
    for _, p in ipairs(cells) do set(p.x + (tear[p.y] or 0), p.y, p.ch, ghost[p.y] or WHITE) end
end)

effect("decode", function(set, t)
    local c, tick = t % 6, floor(t * 16)
    for _, p in ipairs(cells) do
        local done = p.x / LW * 2 + hash(p.x, p.y, 1) * 0.9
        if c > done then set(p.x, p.y, p.ch, GLOW(0.55 + 0.45 * clamp(1 - (c - done) * 2)))
        elseif c > done - 1.4 then set(p.x, p.y, pick(JUNK, hash(p.x, p.y, tick)), GREEN(0.3 + 0.5 * hash(p.x, p.y, tick + 9))) end
    end
end)

effect("shine", function(set, t)
    local head = (t % 3.2) / 2 * (LW + 30) - 10
    for _, p in ipairs(cells) do
        set(p.x, p.y, p.ch, GLOW(0.5 + 0.5 * clamp(1 - abs(p.x + p.y * 1.5 - head) / 8)))
    end
end)

effect("rainbow", function(set, t)
    for _, p in ipairs(cells) do set(p.x, p.y, p.ch, RAINBOW((p.x / LW + p.y * 0.04 - t * 0.25) % 1)) end
end)

effect("aurora", function(set, t)
    for _, p in ipairs(cells) do
        local v = noise(p.x * 0.07 + t * 0.35, p.y * 0.18 - t * 0.25, 2) * 0.75 + noise(p.x * 0.2 - t * 0.5, t * 0.3, 6) * 0.25
        set(p.x, p.y, p.ch, AURORA(v * 1.3 - 0.1))
    end
end)

effect("plasma", function(set, t)
    for _, p in ipairs(cells) do
        local v = sin(p.x * 0.12 + t) + sin(p.y * 0.7 - t * 1.4) + sin((p.x * 0.5 + p.y * 2) * 0.16 + t * 0.8)
        v = v + sin(((p.x - LW / 2) ^ 2 * 0.1 + p.y ^ 2 * 4) ^ 0.5 * 0.5 - t * 2)
        set(p.x, p.y, p.ch, PLASMA(v / 8 + 0.5))
    end
end)

effect("wave", function(set, t)
    for _, p in ipairs(cells) do
        local lift = sin(p.x * 0.11 - t * 3) * 1.6
        set(p.x, p.y + floor(lift + 0.5), p.ch, GLOW(0.6 - lift * 0.18))
    end
end)

effect("rainfall", function(set, t)
    local c = t % 8
    for _, p in ipairs(cells) do
        local land = (LH - p.y) * 0.22 + hash(p.x, p.y, 4) * 1.2 + 0.4
        if c > 6.3 then
            local y = p.y + ((c - 6.3 - hash(p.x, 1, 8) * 0.5) > 0 and (c - 6.3 - hash(p.x, 1, 8) * 0.5) ^ 2 * 18 or 0)
            set(p.x, floor(y), p.ch, BLUE(0.5))
        elseif c >= land then set(p.x, p.y, p.ch, GLOW(0.5 + 0.4 * clamp(1 - (c - land) * 3)))
        else set(p.x, floor(p.y - (land - c) * 22), "│", GLOW(0.4)) end
    end
end)

effect("laser", function(set, t)
    local c = t % 7
    local total = c / 4.2 * LH
    local row, along = floor(total), total % 1
    local beam = floor((row % 2 == 0 and along or 1 - along) * LW)
    for _, p in ipairs(cells) do
        local progress = row % 2 == 0 and along or 1 - along
        local cut = p.y < row or (p.y == row and (row % 2 == 0 and p.x / LW <= progress or row % 2 == 1 and p.x / LW >= progress))
        if cut then
            local when = (p.y + (p.y % 2 == 0 and p.x / LW or 1 - p.x / LW)) * 4.2 / LH
            set(p.x, p.y, p.ch, HEAT(1 - (c - when) / 1.3))
        else set(p.x, p.y, "·", DIM) end
    end
    if row < LH then
        for y = -Y0, row - 1 do set(beam, y, "│", RED) end
        for s = 1, 9 do
            local a, r = hash(s, floor(t * 12), 1) * 6.28, 1 + hash(s, floor(t * 12), 2) * 4
            set(beam + floor(cos(a) * r * 1.6), row + floor(sin(a) * r * 0.6), pick({ "*", "·", "'" }, hash(s, 1)), FIRE(0.9))
        end
        set(beam, row, "█", HEAT(1))
    end
end)

effect("neon", function(set, t)
    local c = t % 8
    for _, p in ipairs(cells) do
        local letter = floor(p.x / LW * 6)
        local start = 0.3 + hash(letter, 3) * 1.6
        local buzz = hash(letter, floor(t * 18), 6)
        local lit = c > start and ((c - start) > 0.9 or buzz > 0.5)
        if letter == 3 and c > 5 and c < 5.7 then lit = buzz > 0.55 end
        set(p.x, p.y, p.ch, lit and PINK(0.72 + 0.1 * sin(t * 9) + (p.y == 3 and 0.2 or 0)) or PINK(0.08))
    end
end)

effect("matrix", function(set, t)
    t = floor(t * 10) / 10 -- it moves in steps anyway, and redrawing all of it is costly
    for x = -X0, LW + X0 - 1 do
        local speed, off = 6 + hash(x, 1) * 9, hash(x, 2) * 40
        local head = (t * speed + off) % (H + 14) - Y0
        for y = -Y0, LH + 2 do
            local d = head - y
            local on = logo[y] and logo[y][x]
            local ch = pick(JUNK, hash(x, y, floor(t * 5 + hash(x, y) * 5)))
            if on then set(x, y, on, GREEN(0.5 + 0.5 * clamp(1 - abs(d) / 5)))
            elseif d >= 0 and d < 9 and hash(x, 7) > 0.35 then set(x, y, ch, GREEN(0.42 * (1 - d / 9))) end
        end
    end
end)

effect("snow", function(set, t)
    for i = 1, 70 do
        local x = floor(hash(i, 3) * W - X0 + sin(t * 0.8 + i) * 2)
        local y = floor((t * (2 + hash(i, 1) * 3) + hash(i, 2) * H) % H - Y0)
        if y < (surface[x] or H) then set(x, y, pick({ "·", "*", "•" }, hash(i, 4)), SNOW(0.3 + hash(i, 5) * 0.6)) end
    end
    for _, p in ipairs(cells) do set(p.x, p.y, p.ch, BLUE(0.45)) end
    -- Drifts build up for 20s, rest, then melt away
    local c = t % 32
    local depth = c < 26 and min(1, c / 20) or 1 - smooth((c - 26) / 6)
    for x, y in pairs(surface) do
        local edge = (surface[x - 1] or LH) <= y and (surface[x + 1] or LH) <= y
        local eighths = floor(depth * (5 + 9 * noise(x * 0.22, 0, 5)) * (edge and 1 or 0.5) + 0.5)
        for i = 1, math.ceil(eighths / 8) do
            set(x, y - i, EIGHTHS[min(8, eighths - (i - 1) * 8)], SNOW(0.95))
        end
    end
end)

effect("explode", function(set, t)
    local c = t % 6
    local k = c < 2 and 1 - smooth(c / 2) or c > 5 and (c - 5) ^ 0.6 or 0
    for _, p in ipairs(cells) do
        local a = hash(p.x, p.y, 1) * 6.28
        local r = k * (12 + hash(p.x, p.y, 2) * 40)
        local x, y = p.x + cos(a + k * 2) * r, p.y + sin(a + k * 2) * r * 0.45
        set(floor(x + 0.5), floor(y + 0.5), k > 0.02 and pick({ "▪", "•", "·" }, k * 0.99) or p.ch, GLOW(0.55 + k * 0.45))
    end
end)

effect("reflection", function(set, t)
    local plot, flush = canvas(set)
    for _, p in ipairs(cells) do
        set(p.x, p.y, p.ch, GLOW(0.8 - p.y / LH * 0.3))
        -- One pixel per logo row, mirrored below the waterline
        local depth = LH - p.y
        local sway = sin(depth * 1.3 + t * 2.6) * depth * 0.22 + sin(depth * 0.7 - t * 1.7) * 0.6
        local glint = hash(floor(p.x / 5), depth, floor(t * 3)) > 0.93 and 0.3 or 0
        plot(p.x + sway + 0.5, LH * 2 + depth, fade("6f9be8", 0.62 - depth * 0.065 + glint))
    end
    flush()
end)

effect("spotlight", function(set, t)
    local lx, ly = LW / 2 + cos(t * 0.9) * LW * 0.48, LH / 2 + sin(t * 1.8) * 2.5
    for _, p in ipairs(cells) do
        local d = ((p.x - lx) ^ 2 * 0.25 + (p.y - ly) ^ 2) ^ 0.5
        set(p.x, p.y, p.ch, GLOW(0.1 + 0.85 * clamp(1.25 - d / 6)))
    end
end)

local WARM = hl("f2c46d")
local function text(set, x, y, str, group)
    for i = 1, #str do set(x + i - 1, y, str:sub(i, i), group) end
end

effect("lightning", function(set, t)
    local slot, age = floor(t / 1.4), t % 1.4
    local target = 6 + floor(hash(slot, 1) * (LW - 12))
    local flash = math.exp(-age * 4) * (hash(floor(t * 20), 2) > 0.2 and 1 or 0.4)
    for i = 1, 60 do
        local y = (t * 22 + hash(i, 2) * H) % H
        local x = floor(hash(i, 3) * W - y * 0.4)
        if not at(x, floor(y) - Y0) then set(x, floor(y) - Y0, "╱", GLOW(0.16 + flash * 0.15)) end
    end
    for _, p in ipairs(cells) do
        set(p.x, p.y, p.ch, GLOW(0.14 + flash * (0.3 + 0.7 * clamp(1 - abs(p.x - target) / 30))))
    end
    if age < 0.4 then
        local plot, flush = canvas(set)
        local ground, bright = (surface[target] or 0) * 2, 1 - age * 1.3
        local function bolt(x, y, goal, stop, seed, strength)
            while y < stop do
                local step = (hash(slot + seed, y, 4) - 0.5) * 5 + (goal - x) / max(2, stop - y)
                for side = min(0, floor(step)), max(0, floor(step)) do
                    plot(x + side - 1, y, GLOW_HEX(0.4 * strength * bright))
                    plot(x + side + 1, y, GLOW_HEX(0.4 * strength * bright))
                end
                for side = min(0, floor(step)), max(0, floor(step)) do plot(x + side, y, GLOW_HEX(strength * bright)) end
                x, y = x + step, y + 1
                if seed == 0 and y == -8 then bolt(x, y, x + (hash(slot, 9) > 0.5 and 14 or -14), -2, 50, 0.65) end
            end
        end
        bolt(target + (hash(slot, 5) - 0.5) * 24, -Y0 * 2, target, ground, 0, 1)
        flush()
    end
end)

effect("warp", function(set, t)
    for i = 1, 110 do
        local z = (hash(i, 1) + t * 0.55) % 1
        local a = hash(i, 2) * 6.28
        for tail = 0, 2 do
            local r = max(0, z - tail * 0.025) ^ 2.2 * 62
            set(floor(LW / 2 + cos(a) * r), floor(3 + sin(a) * r * 0.45), z > 0.75 and "━" or z > 0.4 and "•" or "·", GLOW(z - tail * 0.2))
        end
    end
    for _, p in ipairs(cells) do set(p.x, p.y, p.ch, GLOW(0.7 + 0.12 * sin(t * 4 - abs(p.x - LW / 2) * 0.2))) end
end)

effect("fireworks", function(set, t)
    local plot, flush = canvas(set)
    local light = 0
    for i = 1, 5 do
        local clock = t / 2.6 + i * 0.2
        local slot, age = floor(clock), clock % 1 * 2.6
        local bx, by = hash(i, slot, 1) * LW, -10 + hash(i, slot, 2) * 6
        local color = RAINBOW_HEX((i * 0.23 + slot * 0.31) % 1)
        if age < 0.6 then
            for tail = 0, 4 do plot(bx, 20 - (20 - by) * age / 0.6 + tail, fade("ffd98a", 1 - tail * 0.2)) end
        else
            local since = age - 0.6
            light = max(light, 1 - since * 1.4)
            for s = 1, 30 do
                local a, speed, life = s * 0.2094, 7 + hash(s, i, slot) * 10, 0.9 + hash(s, i) * 0.9
                for tail = 3, 0, -1 do
                    local b = since - tail * 0.05
                    if b > 0 and since < life then
                        local r = speed * (1 - math.exp(-b * 3))
                        plot(bx + cos(a) * r, by + sin(a) * r * 0.95 + b * b * 3, since < 0.12 and "ffffff" or fade(color, (1 - since / life) ^ 0.5 * (1.1 - tail * 0.22)))
                    end
                end
            end
        end
    end
    flush()
    for _, p in ipairs(cells) do set(p.x, p.y, p.ch, GLOW(0.35 + 0.5 * light)) end
end)

-- Pixel art: two pixels per cell, using half blocks. Pac-Man and the ghost are 14x14
local PAC, RED_GHOST, BLUE_GHOST, EYE, PUPIL, SCARED = "ffe135", "ff3b30", "2f4bff", "ffffff", "1f2fd0", "ffc9a8"
local GHOST = {
    ".....####.....",
    "...########...",
    "..##########..",
    ".##WW####WW##.",
    ".#WWWW##WWWW#.",
    ".#WWPP##WWPP#.",
    "##WWPP##WWPP##",
    "###WW####WW###",
    "##############",
    "##############",
    "##############",
    "##############",
}
local GHOST_SCARED = {
    ".....####.....",
    "...########...",
    "..##########..",
    ".############.",
    ".############.",
    ".###SS##SS###.",
    "####SS##SS####",
    "##############",
    "##############",
    "##SS##SS##SS##",
    "#S##SS##SS##S#",
    "##############",
}
local FEET = { { "##.###..###.##", "#...##..##...#" }, { "####.####.####", ".##...##...##." } }

-- Chased in from the right, Pac-Man eats the last two letters, then chases the ghost back out
effect("pacman", function(set, t)
    local c, speed = t % 10, 15
    local from, stop = LW + 8, 46 -- left edge of the sprite
    local turn = 0.8 + (from - stop) / speed
    local fleeing = c > turn + 0.5
    local left = fleeing and stop + (c - turn - 0.5) * speed or max(stop, from - max(0, c - 0.8) * speed)
    local reached, healed = fleeing and stop or left, turn + 3.2
    for _, p in ipairs(cells) do
        local dy = (p.y - 3) * 2
        local eaten = c > 0.8 and p.x > reached + 6.5 - max(0, 45 - dy * dy) ^ 0.5
        local since = c - healed - (p.x - stop) * 0.02
        if not eaten then set(p.x, p.y, p.ch, BLUE(0.6))
        elseif since > 0 then set(p.x, p.y, p.ch, GLOW(1 - min(0.4, since * 0.6))) end
    end

    local ghost, body = fleeing and GHOST_SCARED or GHOST, fleeing and BLUE_GHOST or RED_GHOST
    local paint = { ["#"] = body, W = EYE, P = PUPIL, S = SCARED }
    sprite(set, floor(left) + 17, 0, 14, 14, function(x, y)
        local row = ghost[y + 1] or FEET[1 + floor(t * 7) % 2][y - 11]
        -- The sprite looks right; mirror it while it chases to the left
        local col = fleeing and x + 1 or 14 - x
        return paint[row:sub(col, col)]
    end)

    local facing = fleeing and 1 or -1
    local mouth = ({ 0, 0.45, 1, 0.45 })[1 + floor(t * 14) % 4]
    sprite(set, floor(left), 0, 14, 14, function(x, y)
        local dx, dy = x - 6.5, y - 6.5
        local ahead = dx * facing + 2
        if dx * dx + dy * dy <= 46 and abs(dy) >= ahead * mouth then return PAC end
    end)
end)

effect("visual", function(set, t)
    local c = t % 7.5
    local edge = c < 0.8 and 0 or min(LW, (c - 0.8) / 1.6 * LW)
    local selecting, gone = c >= 0.8 and c < 3.2, c >= 3.2 and c < 4.6
    if not gone then
        for y = 0, LH - 1 do for x = 0, LW - 1 do
            local picked = selecting and x <= edge
            if at(x, y) then set(x, y, at(x, y), picked and WARM or BLUE(0.6))
            elseif picked then set(x, y, "░", DIM) end
        end end
    end
    if selecting then
        text(set, 0, LH + 1, "-- VISUAL BLOCK --", WARM)
    elseif gone then
        set(0, 0, "█", GLOW(0.9))
        text(set, 0, LH + 1, "7 fewer lines", BLUE(1))
        text(set, LW - 1, LH + 1, "d", WARM)
    elseif c >= 4.6 then
        text(set, 0, LH + 1, "7 more lines; before #1  1 second ago", BLUE(1))
        text(set, LW - 1, LH + 1, "u", WARM)
    end
end)

effect("comet", function(set, t)
    local function spot(s) return LW / 2 + cos(s) * (LW / 2 + 3), LH + sin(s) * 12 end
    local plot, flush = canvas(set)
    local hx, hy = spot(t * 1.5)
    for _, p in ipairs(cells) do
        local d = ((p.x - hx) ^ 2 + (p.y * 2 - hy) ^ 2) ^ 0.5
        set(p.x, p.y, p.ch, GLOW(0.25 + 0.75 * clamp(1 - d / 26)))
    end
    for i = 90, 1, -1 do
        local x, y = spot(t * 1.5 - i * 0.012)
        local v = 1 - i / 90
        plot(x, y, FIRE_HEX(v * 0.9))
        if i < 40 then plot(x, y + 1, FIRE_HEX(v * 0.6)) end
        if hash(i, floor(t * 12)) > 0.93 then plot(x + (hash(i, 3) - 0.5) * 5, y + (hash(i, 4) - 0.5) * 6, FIRE_HEX(v * 0.7)) end
    end
    for dy = -1, 1 do for dx = -1, 1 do
        plot(hx + dx, hy + dy, (dx == 0 or dy == 0) and "ffffff" or "ffd98a")
    end end
    flush()
end)

effect("dust", function(set, t)
    local c = t % 8
    for _, p in ipairs(cells) do
        local age = c - 1.2 - p.x / LW * 2.2 - hash(p.x, p.y, 1) * 0.7
        if c > 6.5 then set(p.x, p.y, p.ch, GLOW((c - 6.5) * 0.45))
        elseif age < 0 then set(p.x, p.y, p.ch, age > -0.25 and WARM or GLOW(0.6))
        elseif age < 1.5 then
            set(floor(p.x + age * age * 14 + age * 4), floor(p.y - age * (1 + hash(p.x, p.y, 2) * 4) + sin(age * 6 + p.y) * 0.6),
                age < 0.4 and "▪" or age < 0.9 and "•" or "·", FIRE(0.85 - age * 0.45))
        end
    end
end)

local AQUA = ramp("0b3d5c", "1c86a8", "58d0dd", "d8fbff")
local CHROME = ramp("3b2a8c", "2fb7ff", "c8f4ff", "ffffff")
local SPECTRUM = ramp("3be8ff", "5b8cff", "a56bff", "ff5fc0")
local SUN = { "ffe66b", "ffd25e", "ffb85a", "ff985c", "ff7768", "ff5a7c", "ff4593", "f03aa8" }

-- Space invaders march above the logo while a cannon picks them off from below
local SQUID = { "...##...", "..####..", ".######.", "##.##.##", "########", "..#..#..", ".#.##.#.", "#.#..#.#" }
local CRAB = { "..#.....#..", "...#...#...", "..#######..", ".##.###.##.", "###########", "#.#######.#", "#.#.....#.#", "...##.##..." }
local OCTOPUS = { "....####....", ".##########.", "############", "###..##..###", "############", "...##..##...", "..##.##.##..", "##........##" }
local SQUID_2 = { "...##...", "..####..", ".######.", "##.##.##", "########", ".#.##.#.", "#......#", ".#....#." }
local CRAB_2 = { "..#.....#..", "#..#...#..#", "#.#######.#", "###.###.###", "###########", ".#########.", "..#.....#..", ".#.......#." }
local OCTOPUS_2 = { "....####....", ".##########.", "############", "###..##..###", "############", "..###..###..", ".##..##..##.", "..##....##.." }
local CANNON = { "......#......", ".....###.....", ".....###.....", ".###########.", "#############", "#############" }
local INVADERS = {
    { SQUID, SQUID_2, "ff5f9e" }, { CRAB, CRAB_2, "4fc3f7" }, { OCTOPUS, OCTOPUS_2, "f2c46d" },
    { CRAB, CRAB_2, "4fc3f7" }, { SQUID, SQUID_2, "ff5f9e" },
}
effect("invaders", function(set, t)
    local c, targets = t % 11, { 3, 1, 5, 2, 4 }
    local function march(when) return floor(abs((when * 0.9) % 4 - 2) * 6) - 6 end
    local function center(i, when) return floor(LW / 2 + (i - 3) * 15 + march(when)) end
    local function hit(k) return k * 1.7 end
    local aim, flash = LW / 2, 0
    for k = 1, #targets do
        local fire, last = hit(k) - 0.45, k > 1 and hit(k - 1) - 0.2 or 0
        local from, to = k > 1 and center(targets[k - 1], hit(k - 1)) or LW / 2, center(targets[k], hit(k))
        if c >= last then aim = from + (to - from) * smooth((c - last) / (fire - last - 0.2)) end
        if c >= fire and c < hit(k) then
            local y = floor(LH - (c - fire) / 0.45 * (LH + 3))
            set(to, y, "┃", GLOW(1))
            set(to, y + 1, "┃", GLOW(0.8))
        end
        if c >= hit(k) then flash = max(flash, 1 - (c - hit(k)) * 2.5) end
    end
    for k, i in ipairs(targets) do
        local art = INVADERS[i]
        local since = c - hit(k)
        if since < 0 then
            local rows = art[1 + floor(t * 2) % 2]
            sprite(set, center(i, c) - floor(#rows[1] / 2), -6, #rows[1], 8, bitmap(rows, { ["#"] = art[3] }))
        elseif since < 0.5 then
            for s = 0, 11 do
                local a = s * 0.524
                set(center(i, hit(k)) + floor(cos(a) * (2 + since * 14)), floor(-4 + sin(a) * (1 + since * 5)), since < 0.25 and "*" or "·", FIRE(1 - since))
            end
        end
    end
    sprite(set, floor(aim) - 6, LH + 1, 13, 6, bitmap(CANNON, { ["#"] = "5ee75a" }))
    for _, p in ipairs(cells) do set(p.x, p.y, p.ch, GLOW(0.55 + 0.35 * flash)) end
end)

-- A cat flies over trailing a rainbow, and the logo picks up the colours behind it
local CAT = {
    "...........G....G.", "...........GG..GG.", "GG.........GGGGGG.", ".GG..GGGGGGGGGGGGG", "..GGGGGGGGGGKGGKGG",
    "..GGGGGGGGGPGGGGPG", "...GGGGGGGGGGKKGGG", "...GGGGGGGGGGGGGG.", "...GGGGGGGGGGGG...",
}
local CAT_LEGS = { { "...GG.GG..GG.GG...", "...GG.GG..GG.GG..." }, { "..GG.GG..GG.GG....", ".GG.GG..GG.GG....." } }
local STRIPES = { "ff4d4d", "ffa53b", "ffe94a", "4be36b", "3fa9ff", "a56bff" }
effect("cat", function(set, t)
    local c = t % 7
    local left = -26 + c * 22
    for i = 1, 22 do
        local x = (hash(i, 1) * W - t * (5 + hash(i, 2) * 9)) % W - X0
        set(floor(x), floor(hash(i, 3) * H) - Y0, pick({ "·", "+", "*" }, hash(i, floor(t * 4))), GLOW(0.35 + 0.4 * hash(i, 5)))
    end
    for _, p in ipairs(cells) do
        local behind = left + 6 - p.x
        local glow = behind > 0 and clamp(1.4 - behind / 45) or 0
        set(p.x, p.y, p.ch, glow > 0.15 and RAINBOW((p.x / LW * 1.5 - t * 0.6 + p.y * 0.04) % 1) or BLUE(0.6))
    end
    local bob = floor(t * 5) % 2
    for x = -X0, floor(left) + 3 do
        if left - x < 60 then
            local wave = (floor(x / 4) + floor(t * 5)) % 2
            sprite(set, x, -6, 1, 8, function(_, y) return STRIPES[y - wave + 1] end)
        end
    end
    local legs = CAT_LEGS[1 + floor(t * 8) % 2]
    local paint = { G = "b9c2d0", K = "20242e", P = "ff9ab8" }
    sprite(set, floor(left), -7, 18, 12, function(x, y)
        y = y - bob
        local row = CAT[y + 1] or legs[y - 8]
        return row and paint[row:sub(x + 1, x + 1)]
    end)
end)

-- A flying saucer beams up the "i", thinks about it, and puts it back
local SAUCER = {
    "........CCCCCC........", "......CCCWWCCCCC......", ".....CCCWCCCCCCCC.....", "...MMMMMMMMMMMMMMMM...",
    ".MMMMMMMMMMMMMMMMMMMM.", "MMLMMMLMMMLMMMLMMMLMMM", "..DDDDDDDDDDDDDDDDDD..", ".....DDDDDDDDDDDD.....",
}
effect("ufo", function(set, t)
    local c, spot = t % 11, 48
    local x = c < 2 and -22 + (spot + 22) * smooth(c / 2) or c > 8.2 and spot + (c - 8.2) ^ 2 * 22 or spot + sin(t * 2) * 0.6
    local beam = c > 2.3 and c < 7.8
    local lift = c < 3 and 0 or c < 5 and smooth((c - 3) / 2) or c < 5.8 and 1 or 1 - smooth((c - 5.8) / 1.7)
    for i = 1, 26 do
        set(floor(hash(i, 1) * W) - X0, floor(hash(i, 2) * H) - Y0, "·", GLOW(0.25 + 0.3 * abs(sin(t * 1.3 + i))))
    end
    if beam then
        for y = -3, LH - 1 do
            local half = 3 + (y + 3) * 0.45
            for dx = -floor(half), floor(half) do
                set(spot + dx, y, (y + floor(t * 10)) % 3 == 0 and "▒" or "░", GREEN(0.45 - abs(dx) / half * 0.15))
            end
        end
    end
    for _, p in ipairs(cells) do
        local taken = p.x >= 45 and p.x <= 51
        local y = taken and floor(p.y - lift * 10 + 0.5) or p.y
        if y > -4 or not taken then
            set(p.x, y, p.ch, taken and beam and GREEN(0.85) or beam and GLOW(0.6 - 0.25 * clamp(abs(p.x - spot) / 40)) or BLUE(0.6))
        end
    end
    local blink = floor(t * 6)
    sprite(set, floor(x) - 10, -7, 22, 8, function(px, py)
        local k = SAUCER[py + 1]:sub(px + 1, px + 1)
        if k == "L" then return (floor(px / 4) + blink) % 3 == 0 and "ffe94a" or "7a5560" end
        return ({ C = "6fe3d6", W = "e8fffb", M = "aab4c4", D = "6b7587" })[k]
    end)
end)

effect("aquarium", function(set, t)
    for i = 1, 26 do
        local y = (hash(i, 1) * H - t * (1.5 + hash(i, 2) * 2)) % H
        set(floor(hash(i, 3) * W + sin(t * 2 + i) * 1.3) - X0, floor(y) - Y0, pick({ "o", "°", "·" }, hash(i, 4)), AQUA(0.75))
    end
    for i = 0, 13 do
        local x, tall = floor(hash(i, 21) * W) - X0, 2 + floor(hash(i, 22) * 3)
        for h = 0, tall do
            set(x + floor(sin(t * 1.5 + h * 0.8 + i) * 0.9 + 0.5), LH + 3 - h, (h + floor(t * 2)) % 2 == 0 and ")" or "(", GREEN(0.4 + h * 0.07))
        end
    end
    for i = 1, 9 do
        local right = hash(i, 11) > 0.5
        local art = pick(right and { "><(((°>", "><>", "><))°>" } or { "<°)))><", "<><", "<°((><" }, hash(i, 12))
        -- Lanes above and below the logo, so no fish hides behind it for long
        local lane = ({ -6, -4, -2, -5, 8, -3, 9, -6, -1 })[i]
        local x = (hash(i, 13) * (W + 20) + t * (4 + hash(i, 14) * 7) * (right and 1 or -1)) % (W + 20) - 10 - X0
        local color = RAINBOW(hash(i, 15))
        for k, ch in ipairs(vim.fn.split(art, "\\zs")) do set(floor(x) + k, lane, ch, color) end
    end
    for _, p in ipairs(cells) do
        local light = abs(noise(p.x * 0.16 + t * 0.7, p.y * 0.5 - t * 0.4, 8) - noise(p.x * 0.13 - t * 0.5, p.y * 0.4 + t * 0.5, 9))
        set(p.x, p.y, p.ch, AQUA(0.92 - light * 0.9))
    end
end)

-- A striped sun behind the logo and a neon grid rolling towards you
effect("synthwave", function(set, t)
    for i = 1, 34 do
        set(floor(hash(i, 1) * W) - X0, floor(hash(i, 2) * 10) - Y0, "·", GLOW(0.3 + 0.5 * abs(sin(t + i * 2))))
    end
    sprite(set, floor(LW / 2) - 20, -Y0, 40, 24, function(x, y)
        local dx, dy = x - 19.5, y - 19.5
        if dx * dx + dy * dy > 380 then return end
        local band = (y + t * 1.5) % 4
        if y > 7 and band < (y - 5) / 7 then return end
        return SUN[1 + floor(y / 24 * #SUN)]
    end)
    sprite(set, -X0, LH, W, 8, function(x, y)
        if y == 0 then return "ff5fc8" end
        -- A pixel is on a line when the line crosses between this row and the next
        local dx = x + 0.5 - W / 2
        local across = floor(dx / (3 + y * 2.2) + 0.5) ~= floor(dx / (5.2 + y * 2.2) + 0.5)
        local rolling = floor(12 / (y + 1.5) + t * 1.6) ~= floor(12 / (y + 2.5) + t * 1.6)
        if across or rolling then return y < 3 and "8a2f8f" or "d63fb0" end
    end)
    for _, p in ipairs(cells) do
        local gleam = clamp(1 - abs(p.x + p.y * 1.5 - (t % 4) * 40) / 5)
        set(p.x, p.y, p.ch, gleam > 0.2 and CHROME(1) or CHROME(0.72 - p.y / LH * 0.5))
    end
end)

-- A mirrored spectrum on a level line above the logo, bass in the middle
effect("equalizer", function(set, t)
    local bars = floor(LW / 3)
    local function kick(when) return math.exp(-(when % 0.5) * 5) end
    local function level(far, when)
        local shape = 0.95 - far * 0.6
        local dance = 0.2 + 0.8 * smooth(noise(far * 13, when * 6, 3) * 1.3 - 0.1)
        return clamp(shape * dance * (0.65 + 0.35 * kick(when)) + (1 - far) * 0.12 * kick(when))
    end
    for bar = 0, bars - 1 do
        local far = abs(bar - (bars - 1) / 2) / (bars / 2)
        local eighths = max(1, floor(level(far, t) * 40 + 0.5))
        local peak = 0
        for back = 0, 10 do peak = max(peak, level(far, t - back * 0.07) - (back * 0.07) ^ 2 * 0.8) end
        for x = bar * 3, bar * 3 + 1 do
            for i = 1, math.ceil(eighths / 8) do
                set(x, -1 - i, EIGHTHS[min(8, eighths - (i - 1) * 8)], SPECTRUM(far))
            end
            set(x, -2 - max(math.ceil(eighths / 8), min(5, floor(peak * 5 + 0.5))), "▁", WHITE)
        end
    end
    for _, p in ipairs(cells) do
        set(p.x, p.y, p.ch, SPECTRUM(clamp(abs(p.x / LW - 0.5) * 2 - 0.15 * kick(t))))
    end
end)

-- Changing colorscheme clears highlights, so define them again
vim.api.nvim_create_autocmd("ColorScheme", {
    callback = function()
        for name, color in pairs(colors) do vim.api.nvim_set_hl(0, name, color) end
    end,
})

local state_file = vim.fn.stdpath("state") .. "/dashboard_logo"
local saved = vim.fn.filereadable(state_file) == 1 and vim.fn.readfile(state_file) or {}
local index, enabled = 1, saved[2] ~= "off"
for i, name in ipairs(names) do
    if name == saved[1] then index = i end
end
local function save() vim.fn.writefile({ names[index], enabled and "on" or "off" }, state_file) end

-- The static logo, in the place the animated one is drawn. Frames cover it; disabling uncovers it
local header, lines, line_hl = dashboard.section.header, {}, {}
for y = -Y0, LH + 3 do
    local line = (" "):rep(X0)
    for x = 0, LW - 1 do line = line .. (logo[y] and logo[y][x] or " ") end
    lines[#lines + 1] = line .. (" "):rep(X0)
end
local function centered(str)
    local left = floor((W - #str) / 2)
    return (" "):rep(left) .. str .. (" "):rep(W - #str - left)
end
lines[H + 1] = centered("a animate")
for i, line in ipairs(lines) do line_hl[i] = { { i > H and "Comment" or header.opts.hl, 0, #line } } end
header.val, header.opts.hl = lines, line_hl

local ns, top = vim.api.nvim_create_namespace("dashboard_logo"), dashboard.config.layout[1].val

local function same(a, b)
    if not a or #a ~= #b then return false end
    for i = 1, #a do
        if a[i][1] ~= b[i][1] or a[i][2] ~= b[i][2] then return false end
    end
    return true
end

-- `shown` holds the rows on screen, so a frame only touches the rows that changed
local shown = {}
local function paint(buf, win, t)
    local grid = {}
    for y = 0, H - 1 do grid[y] = {} end
    fx[names[index]](function(x, y, ch, group)
        x, y = x + X0, y + Y0
        if grid[y] and x >= 0 and x < W then grid[y][x] = { ch, group } end
    end, t)

    local left = max(0, floor((vim.api.nvim_win_get_width(win) - W) / 2))
    -- Alpha clears everything when it redraws, for example after a resize
    local cleared = #vim.api.nvim_buf_get_extmark_by_id(buf, ns, 1, {}) == 0
    if cleared or shown.left ~= left then shown = { left = left } end
    local function row(y, chunks)
        if same(shown[y], chunks) then return end
        shown[y] = chunks
        vim.api.nvim_buf_set_extmark(buf, ns, top + y, 0, { id = y + 1, virt_text = chunks, virt_text_win_col = left })
    end
    for y = 0, H - 1 do
        local chunks = {}
        for x = 0, W - 1 do
            local cell = grid[y][x] or { " ", "Normal" }
            local last = chunks[#chunks]
            if last and last[2] == cell[2] then last[1] = last[1] .. cell[1] else chunks[#chunks + 1] = cell end
        end
        row(y, chunks)
    end
    local label = ("%d/%d  %s    n next  p prev  r replay  d disable"):format(index, #names, names[index])
    row(H, { { centered(label), "Comment" } })
end

local focused = true
vim.api.nvim_create_autocmd("FocusLost", { callback = function() focused = false end })
vim.api.nvim_create_autocmd("FocusGained", { callback = function() focused = true end })

vim.api.nvim_create_autocmd("User", {
    pattern = "AlphaReady",
    callback = function()
        local buf = vim.api.nvim_get_current_buf()
        local timer, began

        local function start()
            began = vim.uv.hrtime()
            local this = assert(vim.uv.new_timer())
            timer = this
            local function tick()
                if this:is_closing() or not focused then return end
                local win = vim.fn.win_findbuf(buf)[1]
                if not win then return this:close() end
                local ok, err = pcall(paint, buf, win, (vim.uv.hrtime() - began) / 1e9)
                if not ok then
                    this:close()
                    vim.notify("Dashboard logo: " .. err, vim.log.levels.ERROR)
                end
            end
            tick() -- right away, so the static logo doesn't flash first
            this:start(50, 50, vim.schedule_wrap(tick))
        end

        local function cycle(step)
            if not enabled then return end
            index, began = (index - 1 + step) % #names + 1, vim.uv.hrtime()
            save()
        end

        local function toggle(on)
            if enabled == on then return end
            enabled = on
            save()
            if on then return start() end
            if not timer:is_closing() then timer:close() end
            vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
        end

        for key, fn in pairs({
            n = function() cycle(1) end,
            p = function() cycle(-1) end,
            r = function() cycle(0) end,
            d = function() toggle(false) end,
            a = function() toggle(true) end,
        }) do vim.keymap.set("n", key, fn, { buffer = buf, nowait = true }) end

        if enabled then start() end
    end,
})
