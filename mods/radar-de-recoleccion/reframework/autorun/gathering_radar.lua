-- Radar de Recoleccion: marca menas y huesos en el escenario y en un radar junto al mapa.
-- Solo lee datos del juego. Requiere REFramework y REFramework-D2D.
-- Menu: Insert > Script Generated UI > Radar de Recoleccion

local CONFIG = "gathering_radar.json"
local POINT = "snow.access.ItemPopBehavior"
local SCAN_SECONDS = 5

local cfg = {
    layout = 2, enabled = true, english = false, filter = 1, key = 0x76, hint = true, style = 1, world = true, radar = true, distance = 150, shrink = 20,
    x = 0.205, y = 0.9, size = 0.055, scale = 1.0,
    groups = {}, -- nombre del grupo -> "ore", "bone" u "off"
}
do
    local saved = json.load_file(CONFIG)
    if type(saved) == "table" then
        for k, v in pairs(cfg) do
            if type(saved[k]) == type(v) then cfg[k] = saved[k] end
        end
        -- Versiones anteriores: el radar tapaba el borde de algunos mapas y la tecla solo afectaba al mapa.
        if saved.layout == nil then
            if saved.map == nil then cfg.y, cfg.size = 0.9, 0.055 end
            if saved.map == nil or math.abs(cfg.x - 0.18) < 0.001 then cfg.x = 0.205 end
            cfg.filter = 1
        end
    end
end
local function save() json.dump_file(CONFIG, cfg) end
re.on_config_save(save)

local EN = {
    ["Falta REFramework-D2D: no se puede dibujar."] = "REFramework-D2D is missing: nothing can be drawn.",
    ["Activado"] = "Enabled",
    ["Estilo de iconos"] = "Icon style",
    ["Brillante"] = "Bright",
    ["Grabado"] = "Engraved",
    ["Tecla para mostrar u ocultar: %s (ahora: %s)"] = "Show or hide key: %s (now: %s)",
    ["Pulsa una tecla..."] = "Press a key...",
    ["Cambiar tecla"] = "Change key",
    ["Indicador junto al mapa"] = "Indicator next to the map",
    ["Marcas en el escenario"] = "Markers in the world",
    ["Distancia de marcas y radar (m)"] = "Marker and radar distance (m)",
    ["Encoger al acercarse desde (m, 0 = nunca)"] = "Shrink when closer than (m, 0 = never)",
    ["Tamano de iconos"] = "Icon size",
    ["Radar: posicion X"] = "Radar: position X",
    ["Radar: posicion Y"] = "Radar: position Y",
    ["Radar: tamano"] = "Radar: size",
    ["%d puntos de recoleccion, %d cerca"] = "%d gathering points, %d nearby",
    ["Que marcar"] = "What to mark",
    ["Mena"] = "Ore",
    ["Hueso"] = "Bone",
    ["%s (%d, el mas cercano a %.0f m)"] = "%s (%d, nearest at %.0f m)",
    ["Menas y huesos"] = "Ore and bones",
    ["Solo menas"] = "Ore only",
    ["Solo huesos"] = "Bones only",
    ["Oculto"] = "Hidden",
    ["Tecla "] = "Key ",
    ["Menas"] = "Ore",
    ["Huesos"] = "Bones",
    ["Plantas"] = "Plants",
    ["Setas"] = "Mushrooms",
    ["Insectos"] = "Insects",
    ["Frutos"] = "Nuts",
    ["Colmenas"] = "Beehives",
    ["Telaranas"] = "Spiderwebs",
    ["Reliquias"] = "Relics",
    ["Objetos caidos"] = "Dropped items",
}
-- Traduce un texto si esta marcado "English". Lo que va tras ## es interno y no cambia.
local function T(s)
    if not cfg.english then return s end
    local label, id = s:match("^(.-)(##.*)$")
    label = label or s
    return (EN[label] or label) .. (id or "")
end

local errors = {}
local function guard(where, fn, ...)
    local ok, a, b = pcall(fn, ...)
    if ok then errors[where] = nil return a, b end
    errors[where] = tostring(a)
    return nil
end

-- Clasificacion -------------------------------------------------------------

-- El juego etiqueta cada punto con una categoria (snow.access.ItemPopMarker.ItemPopCategory).
local DEFAULT_KIND = { Ore = "ore", Bone = "bone" }
local LABELS = {
    Ore = "Menas", Bone = "Huesos", Grass = "Plantas", Mushroom = "Setas", Insect = "Insectos", Nut = "Frutos",
    BeeHive = "Colmenas", SpiderWeb = "Telaranas", Relic = "Reliquias", Drop = "Objetos caidos",
}
local function kind_of(group) return cfg.groups[group] or DEFAULT_KIND[group] or "off" end

local enum_names = {}
local function enum_name(td, value)
    local key = td:get_full_name()
    if not enum_names[key] then
        local names = {}
        for _, f in ipairs(td:get_fields()) do
            if f:is_static() then
                local v = f:get_data(nil)
                if type(v) == "number" and not names[v] then names[v] = f:get_name() end
            end
        end
        enum_names[key] = names
    end
    return enum_names[key][value]
end

-- Busqueda de puntos --------------------------------------------------------

local CATEGORY = sdk.find_type_definition("snow.access.ItemPopMarker.ItemPopCategory")
local points, groups, last_scan, player_pos = {}, {}, -100, nil

local function components()
    local sm = sdk.get_native_singleton("via.SceneManager")
    if not sm then return {} end
    local scene = sdk.call_native_func(sm, sdk.find_type_definition("via.SceneManager"), "get_CurrentScene")
    if not scene then return {} end
    local found = scene:call("findComponents(System.Type)", sdk.typeof(POINT))
    return found and found:get_elements() or {}
end

local function scan()
    local fresh, by_group = {}, {}
    for _, comp in ipairs(components()) do
        pcall(function()
            if comp:call("isDryUp") then return end -- ya recogido
            local category = comp:call("getPopCategory")
            local group = CATEGORY and enum_name(CATEGORY, category) or tostring(category)
            local p = comp:call("get_GameObject"):call("get_Transform"):call("get_Position")
            fresh[#fresh + 1] = { x = p.x, y = p.y, z = p.z, group = group }
            by_group[group] = (by_group[group] or 0) + 1
        end)
    end
    points, groups = fresh, {}
    for name, count in pairs(by_group) do groups[#groups + 1] = { name = name, count = count } end
    table.sort(groups, function(a, b) return a.name < b.name end)
end

local function get_player()
    local pm = sdk.get_managed_singleton("snow.player.PlayerManager")
    return pm and pm:call("findMasterPlayer")
end

-- Tecla ----------------------------------------------------------------------

local map_open = false

-- La tecla recorre estos estados.
local FILTERS = {
    { name = "Menas y huesos", ore = true, bone = true },
    { name = "Solo menas", ore = true },
    { name = "Solo huesos", bone = true },
    { name = "Oculto" },
}
local function filter() return FILTERS[cfg.filter] or FILTERS[1] end
local function key_name(code)
    if code >= 0x70 and code <= 0x87 then return "F" .. (code - 0x6F) end
    if (code >= 0x30 and code <= 0x39) or (code >= 0x41 and code <= 0x5A) then return string.char(code) end
    if code >= 0x60 and code <= 0x69 then return "Num " .. (code - 0x60) end
    return T("Tecla ") .. code
end

-- El indicador solo sale con el mapa pequeno a la vista.
local function read_map()
    map_open = false
    local ui = sdk.get_managed_singleton("snow.gui.QuestUIManager")
    local window = ui and ui:get_field("refMapBehavior")
    if not window or not ui:call("isOpenQuestMapUI") or ui:call("isOpenQuestMapDetailUI") then return end
    map_open = not window:get_field("invisibleFlag")
end

local heading = nil
re.on_pre_application_entry("UpdateBehavior", function()
    if not cfg.enabled then return end
    player_pos = guard("jugador", function()
        local player = get_player()
        local p = player and player:call("get_Pos")
        return p and { x = p.x, y = p.y, z = p.z }
    end)
    if not player_pos then points, groups, map_open = {}, {}, false return end
    heading = guard("camara", function()
        local camera = sdk.get_primary_camera()
        local z = camera and camera:call("get_GameObject"):call("get_Transform"):call("get_AxisZ")
        if not z then return nil end
        local len = math.sqrt(z.x * z.x + z.z * z.z)
        if len < 0.001 then return nil end
        return { x = -z.x / len, z = -z.z / len }
    end)
    if os.clock() - last_scan >= SCAN_SECONDS then
        last_scan = os.clock()
        guard("busqueda", scan)
    end
    guard("mapa", read_map)
end)

-- Dibujo --------------------------------------------------------------------

local COLORS = { ore = 0xFF6FC3FF, bone = 0xFFF3E3B8 }
local visible = {}
local held, rebinding, changed_at = false, false, -100

local function read_key()
    if rebinding then
        for code = 0x30, 0x87 do
            -- Se saltan las teclas de Windows y de menu.
            if (code < 0x5B or code > 0x5F) and reframework:is_key_down(code) then
                cfg.key, rebinding, held = code, false, true
                save()
                return
            end
        end
        return
    end
    local down = reframework:is_key_down(cfg.key)
    if down and not held and player_pos and #points > 0 then
        cfg.filter = cfg.filter % #FILTERS + 1
        changed_at = os.clock()
        save()
    end
    held = down
end

re.on_frame(function()
    visible = {}
    if cfg.enabled then guard("tecla", read_key) end
    if not cfg.enabled or not player_pos then return end
    for _, p in ipairs(points) do
        local kind = kind_of(p.group)
        if COLORS[kind] and filter()[kind] then
            local dx, dy, dz = p.x - player_pos.x, p.y - player_pos.y, p.z - player_pos.z
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
            if dist <= cfg.distance then
                visible[#visible + 1] = { kind = kind, dist = dist, dx = dx, dy = dy, dz = dz,
                    screen = cfg.world and guard("pantalla", draw.world_to_screen, Vector3f.new(p.x, p.y + 1.2, p.z)) or nil }
            end
        end
    end
    table.sort(visible, function(a, b) return a.dist > b.dist end)
end)

local function fade(color, alpha)
    return (math.floor(255 * math.max(0, math.min(1, alpha))) << 24) | (color & 0xFFFFFF)
end

-- Cerca del punto la marca se encoge: completa a cfg.shrink metros, invisible a 3.
local GONE = 3
local function closeness(dist)
    if cfg.shrink <= GONE then return 1 end
    local f = math.max(0, math.min(1, (dist - GONE) / (cfg.shrink - GONE)))
    return f * f * (3 - 2 * f)
end

local STYLES = { "Brillante", "Grabado" }
local STYLE_FILES = { "brillante", "grabado" }
local images = {}
local function icon(kind, x, y, size)
    local image = images[kind .. cfg.style] or images[kind .. 1]
    if not image then return false end
    d2d.image(image, x - size / 2, y - size / 2, size, size)
    return true
end

-- r es el radio de la insignia. Si falta la imagen se dibuja un pico o un hueso.
local function badge(kind, x, y, r, alpha)
    local color = fade(COLORS[kind], alpha)
    d2d.fill_circle(x, y, r, fade(0x080C0A, 0.7 * alpha))
    d2d.circle(x, y, r, math.max(1, r * 0.12), color)
    if icon(kind, x, y, r * 1.5) then return end
    local s, t = r * 0.5, math.max(1.5, r * 0.18)
    if kind == "ore" then
        d2d.line(x - s, y + s, x + s * 0.6, y - s * 0.6, t, color)
        d2d.line(x - s * 0.5, y - s * 0.95, x + s * 0.6, y - s * 0.6, t, color)
        d2d.line(x + s * 0.6, y - s * 0.6, x + s * 0.95, y + s * 0.5, t, color)
    else
        d2d.line(x - s * 0.7, y + s * 0.7, x + s * 0.7, y - s * 0.7, t * 1.2, color)
        for _, e in ipairs({ { -1, 0.55 }, { -0.55, 1 }, { 1, -0.55 }, { 0.55, -1 } }) do
            d2d.fill_circle(x + s * e[1], y + s * e[2], r * 0.17, color)
        end
    end
end

local function label(font, text, x, y, alpha)
    local w = d2d.measure_text(font, text)
    d2d.text(font, text, x - w / 2 + 1, y + 1, fade(0, alpha))
    d2d.text(font, text, x - w / 2, y, fade(0xFFFFFF, alpha))
end

local function draw_radar(sw, sh)
    if not cfg.radar or not heading then return end
    local cx, cy, radius = cfg.x * sw, cfg.y * sh, cfg.size * sh
    d2d.fill_circle(cx, cy, radius, 0x90080C0A)
    d2d.circle(cx, cy, radius * 0.5, 1, 0x40FFFFFF)
    d2d.circle(cx, cy, radius, 2, 0xB0C9A24B)
    for _, p in ipairs(visible) do
        local ahead = p.dx * heading.x + p.dz * heading.z
        local right = -p.dx * heading.z + p.dz * heading.x
        local k = radius / cfg.distance
        local px, py, size = cx + right * k, cy - ahead * k, sh * 0.013 * cfg.scale
        if not icon(p.kind, px, py, size) then badge(p.kind, px, py, size / 2, 1) end
    end
    local a = radius * 0.07
    d2d.line(cx - a, cy + a, cx, cy - a, 2.5, 0xFFFFFFFF)
    d2d.line(cx + a, cy + a, cx, cy - a, 2.5, 0xFFFFFFFF)
end

-- Indicador junto al mapa: tecla e iconos, apagados si estan ocultos.
local function draw_hint(font, sw, sh)
    local k = sh / 1080
    local key, size, pad = key_name(cfg.key), 20 * k, 6 * k
    local tw, th = d2d.measure_text(font, key)
    local recent = os.clock() - changed_at < 2
    local name = T(filter().name)
    local nw = recent and d2d.measure_text(font, name) + pad or 0
    local w, h = pad * 5 + tw + size * 2 + nw, size + pad
    local x = cfg.x * sw - (pad * 5 + tw + size * 2) / 2
    local y = math.min((cfg.y + (cfg.radar and cfg.size or 0)) * sh + pad, sh - h - 2 * k)
    d2d.fill_rounded_rect(x, y, w, h, 5 * k, 5 * k, 0xA0080C0A)
    d2d.fill_rounded_rect(x + pad / 2, y + pad / 2, tw + pad, size, 3 * k, 3 * k, 0xE0F0F0F0)
    d2d.text(font, key, x + pad, y + (h - th) / 2, 0xFF101010)
    local ix = x + pad * 3 + tw + size / 2
    for i, kind in ipairs({ "ore", "bone" }) do
        local cx, cy = ix + (i - 1) * (size + pad), y + h / 2
        if not icon(kind, cx, cy, size) then badge(kind, cx, cy, size / 2, 1) end
        if not filter()[kind] then
            d2d.fill_circle(cx, cy, size * 0.62, 0xB0080C0A)
            d2d.line(cx - size * 0.4, cy + size * 0.4, cx + size * 0.4, cy - size * 0.4, 2 * k, 0xFFE05040)
        end
    end
    if recent then d2d.text(font, name, x + w - nw, y + (h - th) / 2, 0xFFFFFFFF) end
end

local font, hint_font = nil, nil
if d2d then
    d2d.register(function()
        font = d2d.create_font("Segoe UI", 18, true)
        hint_font = d2d.create_font("Segoe UI", 16, true)
        for kind, file in pairs({ ore = "mena", bone = "hueso" }) do
            for i, style in ipairs(STYLE_FILES) do
                local ok, image = pcall(d2d.Image.new, "gathering_radar/" .. file .. "_" .. style .. ".png")
                if ok then images[kind .. i] = image end
            end
        end
    end, function()
        if not cfg.enabled or not font then return end
        local sw, sh = d2d.surface_size()
        if map_open and cfg.hint then draw_hint(hint_font, sw, sh) end
        local f = filter()
        if #visible == 0 and not (map_open and (f.ore or f.bone)) then return end
        for _, p in ipairs(visible) do
            local shrink = closeness(p.dist)
            if p.screen and shrink > 0.05 then
                local near = 1 - p.dist / cfg.distance
                local r, alpha = sh * (0.008 + 0.008 * near) * cfg.scale * shrink, 0.45 + 0.55 * near
                badge(p.kind, p.screen.x, p.screen.y, r, alpha)
                label(font, string.format("%d m", math.floor(p.dist + 0.5)), p.screen.x, p.screen.y + r + 2, alpha * math.max(0, shrink * 2 - 1))
            end
        end
        draw_radar(sw, sh)
    end)
end

-- Menu ----------------------------------------------------------------------

re.on_draw_ui(function()
    if not imgui.collapsing_header("Radar de Recoleccion / Gathering Radar") then return end
    local changed = false
    local function check(text, key)
        local c, v = imgui.checkbox(T(text) .. "##gr", cfg[key])
        if c then cfg[key] = v changed = true end
    end
    local function slider(text, key, lo, hi)
        local c, v = imgui.slider_float(T(text) .. "##gr", cfg[key], lo, hi)
        if c then cfg[key] = v changed = true end
    end
    if not d2d then imgui.text(T("Falta REFramework-D2D: no se puede dibujar.")) end
    check("English", "english")
    check("Activado", "enabled")
    local restyled, style = imgui.combo(T("Estilo de iconos##gr"), cfg.style, { T(STYLES[1]), T(STYLES[2]) })
    if restyled then cfg.style = style changed = true end
    imgui.text(string.format(T("Tecla para mostrar u ocultar: %s (ahora: %s)"), key_name(cfg.key), T(filter().name)))
    if imgui.button(T(rebinding and "Pulsa una tecla..." or "Cambiar tecla") .. "##gr_key") then rebinding = not rebinding end
    check("Indicador junto al mapa", "hint")
    check("Marcas en el escenario", "world")
    check("Radar", "radar")
    slider("Distancia de marcas y radar (m)", "distance", 20, 500)
    slider("Encoger al acercarse desde (m, 0 = nunca)", "shrink", 0, 60)
    slider("Tamano de iconos", "scale", 0.5, 2)
    slider("Radar: posicion X", "x", 0, 1)
    slider("Radar: posicion Y", "y", 0, 1)
    slider("Radar: tamano", "size", 0.03, 0.2)
    imgui.text(string.format(T("%d puntos de recoleccion, %d cerca"), #points, #visible))

    if imgui.tree_node(T("Que marcar##gr_groups")) then
        local nearest = {}
        if player_pos then
            for _, p in ipairs(points) do
                local d = math.sqrt((p.x - player_pos.x) ^ 2 + (p.y - player_pos.y) ^ 2 + (p.z - player_pos.z) ^ 2)
                if d < (nearest[p.group] or math.huge) then nearest[p.group] = d end
            end
        end
        for _, g in ipairs(groups) do
            local kind = kind_of(g.name)
            local c, v = imgui.checkbox(T("Mena##gr_o") .. g.name, kind == "ore")
            if c then cfg.groups[g.name] = v and "ore" or "off" changed = true end
            imgui.same_line()
            c, v = imgui.checkbox(T("Hueso##gr_b") .. g.name, kind == "bone")
            if c then cfg.groups[g.name] = v and "bone" or "off" changed = true end
            imgui.same_line()
            imgui.text(string.format(T("%s (%d, el mas cercano a %.0f m)"), T(LABELS[g.name] or g.name), g.count, nearest[g.name] or 0))
        end
        imgui.tree_pop()
    end
    for where, message in pairs(errors) do imgui.text("Error (" .. where .. "): " .. message) end
    if changed then save() end
end)
