-- Niebla Real: controles para la niebla y los rayos de luz nativos del motor.
-- Menu: Insert > Script Generated UI > Niebla Real. Apagado por defecto.

local CONFIG = "niebla_real.json"
local REPORT = "niebla_real_diagnostico.json"
local TYPES = {
    "via.render.VolumetricFogControl",
    "via.render.Fog",
    "via.render.GodRay",
    "via.render.LightShaft",
}

local cfg = { enabled = false, english = false, interval = 1, overrides = {} }
local saved = json.load_file(CONFIG)
if type(saved) == "table" then
    cfg.enabled = saved.enabled == true
    cfg.english = saved.english == true
    cfg.interval = math.max(1, math.floor(tonumber(saved.interval) or 1))
    if type(saved.overrides) == "table" then cfg.overrides = saved.overrides end
end

local EN = {
    ["Aplicar mis cambios"] = "Apply my changes",
    ["Aplicar cada N cuadros"] = "Apply every N frames",
    ["Guardar diagnostico"] = "Save diagnostics",
    ["Guardado en reframework/data/"] = "Saved to reframework/data/",
    ["Borrar todos mis cambios"] = "Clear all my changes",
    ["Niebla:"] = "Fog:",
    ["Suave"] = "Soft",
    ["Bruma con luz"] = "Lit haze",
    ["Densa"] = "Dense",
    ["El juego no tiene este tipo."] = "The game does not have this type.",
    ["Encontrados en este mapa: "] = "Found on this map: ",
    ["Mostrando: "] = "Showing: ",
    ["Restaurar"] = "Restore",
    ["Guardar mis cambios"] = "Save my changes",
}
-- Traduce un texto si esta marcado "English". Lo que va tras ## es interno y no cambia.
local function T(s)
    if not cfg.english then return s end
    local label, id = s:match("^(.-)(##.*)$")
    label = label or s
    return (EN[label] or label) .. (id or "")
end

-- Propiedades editables (solo decimales y si/no) de cada tipo.
local props = {}
for _, tname in ipairs(TYPES) do
    local td = sdk.find_type_definition(tname)
    if td then
        local list, seen = {}, {}
        local function add(name)
            if seen[name] then return end
            local getter = td:get_method("get_" .. name)
            local setter = td:get_method("set_" .. name)
            if not getter or not setter then return end
            if getter:get_num_params() ~= 0 or setter:get_num_params() ~= 1 then return end
            local rt = getter:get_return_type()
            local kind = rt and rt:get_full_name()
            if kind ~= "System.Single" and kind ~= "System.Boolean" then return end
            seen[name] = true
            list[#list + 1] = { name = name, get = getter, set = setter, is_float = kind == "System.Single" }
        end
        add("Enabled")
        for _, m in ipairs(td:get_methods()) do
            local name = m:get_name():match("^get_(.+)$")
            if name then add(name) end
        end
        table.sort(list, function(a, b) return a.name < b.name end)
        props[tname] = list
    end
end

-- Los componentes se buscan de nuevo cada vez: guardarlos entre
-- cambios de mapa podria dejar referencias invalidas.
local function find_components(tname)
    if not props[tname] then return {} end
    local ok, result = pcall(function()
        local sm = sdk.get_native_singleton("via.SceneManager")
        if not sm then return {} end
        local scene = sdk.call_native_func(sm, sdk.find_type_definition("via.SceneManager"), "get_CurrentScene")
        if not scene then return {} end
        local arr = scene:call("findComponents(System.Type)", sdk.typeof(tname))
        return arr and arr:get_elements() or {}
    end)
    return ok and result or {}
end

local function object_name(comp)
    local ok, name = pcall(function() return comp:call("get_GameObject"):call("get_Name") end)
    return ok and name or "?"
end

-- La camara de juego es SnowCamera; las demas (dron, libre) no se tocan.
local MAIN_CAMERA = "SnowCamera"
local function find_targets(tname)
    local all, main = find_components(tname), {}
    for _, comp in ipairs(all) do
        if object_name(comp) == MAIN_CAMERA then main[#main + 1] = comp end
    end
    return #main > 0 and main or all, #all
end

local FOG = "via.render.Fog"
local PRESETS = {
    { name = "Suave", values = { Density = 0.25, StartDistance = 5.0 } },
    { name = "Bruma con luz", values = { Density = 0.25, StartDistance = 5.0, FSBlendRate = 0.442, Intensity = 0.565 } },
    { name = "Densa", values = { Density = 0.45, StartDistance = 0.0, MaxOpacity = 0.95 } },
}

local originals = {}
local last_error = ""

local function apply(tname, comps)
    local ov = cfg.overrides[tname]
    if not ov then return end
    for _, comp in ipairs(comps) do
        local key = tname .. tostring(comp:get_address())
        for _, p in ipairs(props[tname]) do
            local v = ov[p.name]
            if v ~= nil then
                local ok, err = pcall(function()
                    originals[key] = originals[key] or {}
                    if originals[key][p.name] == nil then originals[key][p.name] = p.get:call(comp) end
                    if p.is_float then v = v + 0.0 end
                    p.set:call(comp, v)
                end)
                if not ok then last_error = p.name .. ": " .. tostring(err) end
            end
        end
    end
end

local function restore(tname, prop)
    for _, comp in ipairs(find_components(tname)) do
        local old = originals[tname .. tostring(comp:get_address())]
        if old then
            for _, p in ipairs(props[tname]) do
                if (prop == nil or prop == p.name) and old[p.name] ~= nil then
                    pcall(function() p.set:call(comp, old[p.name]) end)
                    old[p.name] = nil
                end
            end
        end
    end
end

local function restore_all()
    for _, tname in ipairs(TYPES) do
        if props[tname] then restore(tname) end
    end
    originals = {}
end

local frame = 0
re.on_pre_application_entry("BeginRendering", function()
    if not cfg.enabled then return end
    frame = frame + 1
    if frame % cfg.interval ~= 0 then return end
    for _, tname in ipairs(TYPES) do
        if cfg.overrides[tname] and next(cfg.overrides[tname]) then
            apply(tname, (find_targets(tname)))
        end
    end
end)

local function save() json.dump_file(CONFIG, cfg) end
re.on_config_save(save)
re.on_script_reset(restore_all)

local function write_report()
    local report = {}
    for _, tname in ipairs(TYPES) do
        local entry = { existe = props[tname] ~= nil, componentes = {} }
        for _, comp in ipairs(find_components(tname)) do
            local values = {}
            for _, p in ipairs(props[tname]) do
                local ok, v = pcall(function() return p.get:call(comp) end)
                values[p.name] = ok and v or "error"
                if ok and v == false then values[p.name] = false end
            end
            entry.componentes[#entry.componentes + 1] = { objeto = object_name(comp), valores = values }
        end
        report[tname] = entry
    end
    json.dump_file(REPORT, report)
end

local report_done = false

re.on_draw_ui(function()
    if not imgui.collapsing_header("Niebla Real / Real Fog") then return end

    local changed, value = imgui.checkbox("English##nr", cfg.english)
    if changed then cfg.english = value save() end
    changed, value = imgui.checkbox(T("Aplicar mis cambios##nr"), cfg.enabled)
    if changed then
        cfg.enabled = value
        if not value then restore_all() end
        save()
    end
    changed, value = imgui.slider_int(T("Aplicar cada N cuadros##nr"), cfg.interval, 1, 30)
    if changed then cfg.interval = math.max(1, value) end

    if imgui.button(T("Guardar diagnostico##nr")) then
        write_report()
        report_done = true
    end
    if report_done then imgui.text(T("Guardado en reframework/data/") .. REPORT) end
    if imgui.button(T("Borrar todos mis cambios##nr")) then
        restore_all()
        cfg.overrides = {}
        save()
    end

    if props[FOG] then
        imgui.text(T("Niebla:"))
        for _, preset in ipairs(PRESETS) do
            imgui.same_line()
            if imgui.button(T(preset.name) .. "##nr") then
                restore(FOG)
                local values = {}
                for k, v in pairs(preset.values) do values[k] = v end
                cfg.overrides[FOG] = values
                cfg.enabled = true
                save()
            end
        end
        imgui.same_line()
        if imgui.button(T("Original##nr")) then
            restore(FOG)
            cfg.overrides[FOG] = nil
            save()
        end
    end
    if last_error ~= "" then imgui.text("Error: " .. last_error) end

    for _, tname in ipairs(TYPES) do
        if imgui.tree_node(tname) then
            if not props[tname] then
                imgui.text(T("El juego no tiene este tipo."))
            else
                local comps, total = find_targets(tname)
                imgui.text(T("Encontrados en este mapa: ") .. total)
                local first = comps[1]
                if first then
                    imgui.text(T("Mostrando: ") .. object_name(first) )
                    for _, p in ipairs(props[tname]) do
                        local ov = cfg.overrides[tname]
                        local current = ov and ov[p.name]
                        local overridden = current ~= nil
                        local ok = true
                        if not overridden then
                            ok, current = pcall(function() return p.get:call(first) end)
                        end
                        if ok and current ~= nil then
                            local id = p.name .. "##" .. tname
                            if p.is_float then
                                local speed = math.max(0.001, math.abs(current) * 0.01)
                                changed, value = imgui.drag_float(id, current, speed, -100000.0, 100000.0)
                            else
                                changed, value = imgui.checkbox(id, current)
                            end
                            if changed then
                                cfg.overrides[tname] = cfg.overrides[tname] or {}
                                cfg.overrides[tname][p.name] = value
                            end
                            if overridden then
                                imgui.same_line()
                                if imgui.button(T("Restaurar##") .. id) then
                                    cfg.overrides[tname][p.name] = nil
                                    restore(tname, p.name)
                                end
                            end
                        end
                    end
                end
            end
            imgui.tree_pop()
        end
    end

    if imgui.button(T("Guardar mis cambios##nr")) then save() end
end)
