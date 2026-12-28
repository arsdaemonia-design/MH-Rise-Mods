-- Heridas Progresivas (prueba)
-- Enciende la "piel herida" del cuerpo y las alas segun la vida del monstruo.
-- Solo cambia lo que ves tu: no toca la vida, el dano ni nada de la partida.
local FILE, DIAG = "heridas_rathian.json", "heridas_rathian_diagnostico.json"
local STEPS, SPAN = 16, 0.94
-- Monstruos con heridas: numero del juego -> archivos, piel y partes rotas.
local MONSTERS = {
    [1] = { name = "Rathian", file = "enemy/em001/00/mod/em001_00", skin = { "Body", "Wing" }, broken = { "Obj_EM_Damage" } },
    [513] = { name = "Rathian Dorada", file = "enemy/em001/02/mod/em001_02", skin = { "Body", "Wing" }, broken = { "Obj_EM_Damage" } },
    [2] = { name = "Rathalos", file = "enemy/em002/00/mod/em002_00", skin = { "body", "wing" }, broken = { "em_damage" } },
    [514] = { name = "Rathalos Plateado", file = "enemy/em002/02/mod/em002_02", skin = { "body", "wing" }, broken = { "em_damage" } },
    [3] = { name = "Khezu", file = "enemy/em003/00/mod/em003_00", skin = { "em003_00_body", "em003_00_alpha" }, broken = { "damage" } },
    [4] = { name = "Basarios", file = "enemy/em004/00/mod/em004_00", skin = { "em004_body", "em004_Alpha" }, broken = { "em004_damage_body", "em004_damage_rock" } },
    [7] = { name = "Diablos", file = "enemy/em007/00/mod/em007_00", skin = { "Body", "Body_Alpha" }, broken = { "Damage" } },
    [19] = { name = "Daimyo Hermitaur", file = "enemy/em019/00/mod/em019_00", skin = { "em019_01", "skull" }, broken = { "em019_damage", "skull_damage" } },
    [20] = { name = "Shogun Ceanataur", file = "enemy/em020/00/mod/em020_00", skin = { "em020_00_body" }, broken = { "Damage_em020_00_body", "Damage_em020_00_tail" } },
    [23] = { name = "Rajang", file = "enemy/em023/00/mod/em023_00", skin = { "Body" }, broken = { "Damage" } },
    [1303] = { name = "Rajang Furioso", file = "enemy/em023/05/mod/em023_05", skin = { "Hair", "Body" }, broken = { "Damage" } },
    [24] = { name = "Kushala Daora", file = "enemy/em024/00/mod/em024_00", skin = { "Body", "Body_Alpha" }, broken = { "damage" } },
    [2072] = { name = "Risen Kushala Daora", file = "enemy/em024/08/mod/em024_08", skin = { "Body", "Body_Alpha" }, broken = { "damage" } },
    [25] = { name = "Chameleos", file = "enemy/em025/00/mod/em025_00", skin = { "em025_00_Body" }, broken = { "Damage_body", "Damage_wing" } },
    [2073] = { name = "Risen Chameleos", file = "enemy/em025/08/mod/em025_08", skin = { "em025_00_Body" }, broken = { "Damage_body", "Damage_wing" } },
    [27] = { name = "Teostra", file = "enemy/em027/00/mod/em027_00", skin = { "Body", "Body_Alpha" }, broken = { "Damage" } },
    [2075] = { name = "Risen Teostra", file = "enemy/em027/08/mod/em027_08", skin = { "Body_Alpha", "Body" }, broken = { "Damage" } },
    [32] = { name = "Tigrex", file = "enemy/em032/00/mod/em032_00", skin = { "Body", "body_nuki" }, broken = { "Damage" } },
    [37] = { name = "Nargacuga", file = "enemy/em037/00/mod/em037_00", skin = { "Hair", "Body", "Body_alpha" }, broken = { "Damage" } },
    [549] = { name = "Lucent Nargacuga", file = "enemy/em037/02/mod/em037_02", skin = { "Hair", "Body", "Body_alpha" }, broken = { "Damage" } },
    [42] = { name = "Barioth", file = "enemy/em042/00/mod/em042_00", skin = { "Body", "body_alpha" }, broken = { "Damage" } },
    [44] = { name = "Barroth", file = "enemy/em044/00/mod/em044_00", skin = { "Body" }, broken = { "Damage" } },
    [47] = { name = "Royal Ludroth", file = "enemy/em047/00/mod/em047_00", skin = { "em047_body" }, broken = { "Damage", "sponge_b" } },
    [54] = { name = "Great Baggi", file = "enemy/em054/00/mod/em054_00", skin = { "em054_00_body" }, broken = { "em054_damage" } },
    [57] = { name = "Zinogre", file = "enemy/em057/00/mod/em057_00", skin = { "body_00" }, broken = { "damage_00" } },
    [58] = { name = "Amatsu", file = "enemy/em058/00/mod/em058_00", skin = { "em058_body" }, broken = { "damage_00" } },
    [59] = { name = "Great Wroggi", file = "enemy/em059/00/mod/em059_00", skin = { "em059_00_body", "em059_00_fukuro" }, broken = { "damage" } },
    [60] = { name = "Arzuros", file = "enemy/em060/00/mod/em060_00", skin = { "body_tex" }, broken = { "damage_tex" } },
    [61] = { name = "Lagombi", file = "enemy/em061/00/mod/em061_00", skin = { "em061_mt2" }, broken = { "em061_damage" } },
    [62] = { name = "Volvidon", file = "enemy/em062/00/mod/em062_00", skin = { "body3" }, broken = { "damage" } },
    [71] = { name = "Gore Magala", file = "enemy/em071/00/mod/em071_00", skin = { "em071_body", "em071_wing" }, broken = { "em071_damage" } },
    [1351] = { name = "Chaotic Gore Magala", file = "enemy/em071/05/mod/em071_05", skin = { "em071_body", "em071_wing" }, broken = {} },
    [72] = { name = "Shagaru Magala", file = "enemy/em072/00/mod/em072_00", skin = { "em072_00_body", "em072_00_wing" }, broken = { "em072_damage" } },
    [2120] = { name = "Risen Shagaru Magala", file = "enemy/em072/08/mod/em072_08", skin = { "em072_08_body", "em072_08_wing" }, broken = { "em072_08_damage" } },
    [77] = { name = "Seregios", file = "enemy/em077/00/mod/em077_00", skin = { "em077_00_body" }, broken = { "em077_damage" } },
    [81] = { name = "Astalos", file = "enemy/em081/00/mod/em081_00", skin = { "em081_00_body", "em081_00_wing" }, broken = { "em081_00_damage", "em081_00_damage_AlphaTwoside" } },
    [82] = { name = "Mizutsune", file = "enemy/em082/00/mod/em082_00", skin = { "body_00" }, broken = { "body_alpha_00", "damage_00" } },
    [594] = { name = "Violet Mizutsune", file = "enemy/em082/02/mod/em082_02", skin = { "body_00", "body_alpha_00" }, broken = { "damage_00", "damege_01" } },
    [1366] = { name = "Crimson Glow Valstrax", file = "enemy/em086/05/mod/em086_05", skin = { "body_00", "film_00", "jet_00" }, broken = { "damage_00", "damage_jet_00" } },
    [2134] = { name = "Risen Crimson Glow Valstrax", file = "enemy/em086/08/mod/em086_08", skin = { "body_00", "film_00", "jet_00" }, broken = { "damage_00", "damage_jet_00" } },
    [89] = { name = "Magnamalo", file = "enemy/em089/00/mod/em089_00", skin = { "body_00" }, broken = { "damage_blade", "damage_body" } },
    [1369] = { name = "Scorned Magnamalo", file = "enemy/em089/05/mod/em089_05", skin = { "body_00" }, broken = { "damage_body", "em089_05_add_damage" } },
    [90] = { name = "Bishaten", file = "enemy/em090/00/mod/em090_00", skin = { "hane_00", "body_00", "body_alpha" }, broken = { "damage_00" } },
    [346] = { name = "Blood Orange Bishaten", file = "enemy/em090/01/mod/em090_01", skin = { "hane_00", "body_00", "body_alpha" }, broken = { "damage_00" } },
    [91] = { name = "Aknosom", file = "enemy/em091/00/mod/em091_00", skin = { "body", "body_alpha", "wing_alpha" }, broken = { "damage" } },
    [92] = { name = "Tetranadon", file = "enemy/em092/00/mod/em092_00", skin = { "body" }, broken = { "damage" } },
    [93] = { name = "Somnacanth", file = "enemy/em093/00/mod/em093_00", skin = { "em093_00_body", "em093_00_fin" }, broken = { "em093_00_damage", "Damage_ALP" } },
    [349] = { name = "Aurora Somnacanth", file = "enemy/em093/01/mod/em093_01", skin = { "em093_00_body", "em093_00_fin" }, broken = { "em093_00_damage", "Damage_ALP" } },
    [94] = { name = "Rakna-Kadaki", file = "enemy/em094/00/mod/em094_00", skin = { "em094_00_body", "em094_00_body2" }, broken = { "damage", "damage_Net" } },
    [350] = { name = "Pyre Rakna-Kadaki", file = "enemy/em094/01/mod/em094_01", skin = { "em094_00_body", "em094_00_body2" }, broken = { "damage", "damage_Net" } },
    [95] = { name = "Almudron", file = "enemy/em095/00/mod/em095_00", skin = { "body_00" }, broken = { "damage_00" } },
    [351] = { name = "Magma Almudron", file = "enemy/em095/01/mod/em095_01", skin = { "body_00" }, broken = { "damage_00" } },
    [97] = { name = "Goss Harag", file = "enemy/em097/00/mod/em097_00", skin = { "em097_00_fur", "em097_00_lambert", "em097_00_fur_ege" }, broken = { "em097_00_damage", "em097_00_fur_damage" } },
    [98] = { name = "Great Izuchi", file = "enemy/em098/00/mod/em098_00", skin = { "Fur1", "Body1" }, broken = { "Damage", "Damage_fur" } },
    [100] = { name = "Anjanath", file = "enemy/em100/00/mod/em100_00", skin = { "fur_new", "body", "Body_Alpha" }, broken = { "damage1" } },
    [102] = { name = "Pukei-Pukei", file = "enemy/em102/00/mod/em102_00", skin = { "body", "Body_Alpha" }, broken = { "Damage" } },
    [107] = { name = "Kulu-Ya-Ku", file = "enemy/em107/00/mod/em107_00", skin = { "body", "feather", "nuki" }, broken = { "damage", "damage_hane" } },
    [108] = { name = "Jyuratodus", file = "enemy/em108/00/mod/em108_00", skin = { "Body", "Body_Alpha" }, broken = { "Body_d_Alpha", "Body_damage" } },
    [109] = { name = "Tobi-Kadachi", file = "enemy/em109/00/mod/em109_00", skin = { "Body", "Body_Alpha" }, broken = { "Damage" } },
    [118] = { name = "Bazelgeuse", file = "enemy/em118/00/mod/em118_00", skin = { "Body", "Body_Alpha" }, broken = { "Damage" } },
    [1398] = { name = "Seething Bazelgeuse", file = "enemy/em118/05/mod/em118_05", skin = { "Body", "Body_Alpha" }, broken = { "Damage" } },
    [124] = { name = "Velkhana", file = "enemy/em124/00/mod/em124_00", skin = { "em124_body", "em124_Alpha_TS" }, broken = { "em124_damage", "em124_damage_alpha" } },
    [132] = { name = "Malzeno", file = "enemy/em132/00/mod/em132_00", skin = { "em132_body_alpha", "em132_body_tex", "em132_wing_damage" }, broken = { "em132_damage", "em132_damage_alpha" } },
    [1412] = { name = "Primordial Malzeno", file = "enemy/em132/05/mod/em132_05", skin = { "em132_05_body_tex", "em132_05_wing_L_tex", "em132_05_wing_R_tex", "em132_05_body_alpha" }, broken = { "em132_05_damage" } },
    [133] = { name = "Lunagaron", file = "enemy/em133/00/mod/em133_00", skin = { "em133_body" }, broken = { "damage" } },
    [134] = { name = "Garangolm", file = "enemy/em134/00/mod/em134_00", skin = { "body_00" }, broken = { "damage_00" } },
    [135] = { name = "Gaismagorm", file = "enemy/em135/00/mod/em135_00", skin = { "em135_00_body" }, broken = { "em135_body_damage" } },
    [136] = { name = "Espinas", file = "enemy/em136/00/mod/em136_00", skin = { "em136_base", "em136_alpha" }, broken = { "damage" } },
    [392] = { name = "Flaming Espinas", file = "enemy/em136/01/mod/em136_01", skin = { "em136_base", "em136_alpha" }, broken = { "damage" } },
}
for _, k in pairs(MONSTERS) do
    k.kind, k.masks, k.loaded = {}, {}, 0
    for _, n in ipairs(k.skin) do k.kind[n] = "skin" end
    for _, n in ipairs(k.broken) do k.kind[n] = "broken" end
end
local cfg = { version = 2, enabled = true, english = false, auto = true, damage = 100, brightness = 0.5, max_wounds = 100, broken = 100, where = 1 }
local WHERE = { "Cuerpo y partes rotas", "Solo partes rotas", "Solo el cuerpo" }
local saved = json.load_file(FILE)
if type(saved) == "table" and saved.version == 2 then
    for k, x in pairs(saved) do if cfg[k] ~= nil and type(x) == type(cfg[k]) then cfg[k] = x end end
end
if not WHERE[cfg.where] then cfg.where = 1 end
local EN = {
    ["Encender piel herida"] = "Enable wounds",
    ["Donde se ve la sangre"] = "Where blood shows",
    ["Cuerpo y partes rotas"] = "Body and broken parts",
    ["Solo partes rotas"] = "Broken parts only",
    ["Solo el cuerpo"] = "Body only",
    ["Automatico segun la vida"] = "Automatic, based on health",
    ["Cuanto dano se ve (%)"] = "Damage shown (%)",
    ["Cantidad maxima de heridas (%)"] = "Maximum amount of wounds (%)",
    ["Sangre en las partes rotas (%)"] = "Blood on broken parts (%)",
    ["Brillo de la herida (0.50 = como la pintaste)"] = "Wound brightness (0.50 = as painted)",
    ["faltan sus archivos"] = "files missing",
    ["por orden"] = "in order",
    ["todas a la vez (plan B)"] = "all at once (fallback)",
    ["preparando..."] = "preparing...",
    ["%s: vida %s, paso %d de %d%s"] = "%s: health %s, step %d of %d%s",
    ["Ningun monstruo con heridas cerca. Monstruos (id): "] = "No monster with wounds nearby. Monsters (id): ",
    ["ninguno"] = "none",
    ["Rathian Dorada"] = "Gold Rathian",
    ["Rathalos Plateado"] = "Silver Rathalos",
    ["Rajang Furioso"] = "Furious Rajang",
}
-- Traduce un texto si esta marcado "English". Lo que va tras ## es interno y no cambia.
local function T(s)
    if not cfg.english then return s end
    local label, id = s:match("^(.-)(##.*)$")
    label = label or s
    return (EN[label] or label) .. (id or "")
end

local function save() json.dump_file(FILE, cfg) end

local ENEMY = sdk.find_type_definition("snow.enemy.EnemyCharacterBase")
local MESH = sdk.typeof("via.render.Mesh")
local cache, hp, err, info = {}, {}, nil, { bosses = {} }
local function guard(name, fn, ...)
    local ok, r = pcall(fn, ...)
    if ok then return r end
    err = name .. ": " .. tostring(r)
end

-- vida -> limite de la mascara (1 = nada, 0 = todo)
local CURVE = { { 1, 1 }, { .90, .97 }, { .75, .80 }, { .50, .52 }, { .25, .27 }, { .10, .06 }, { 0, .05 } }
local function threshold(r)
    for i = 2, #CURVE do
        local a, b = CURVE[i - 1], CURVE[i]
        if r >= b[1] then return b[2] + (a[2] - b[2]) * (r - b[1]) / (a[1] - b[1]) end
    end
    return CURVE[#CURVE][2]
end

-- 16 copias del material de cada monstruo, cada una con la mascara de un paso: de los primeros
-- rasgunos a todas las heridas. Solo se cargan las de los monstruos presentes, de una en una.
local tick = 0
local function load_mask(k)
    if k.missing or k.loaded >= STEPS then return end
    k.loaded = k.loaded + 1
    local res = sdk.create_resource("via.render.MeshMaterialResource", string.format("%s_herida_%02d.mdf2", k.file, k.loaded))
    if not res then k.missing = true; return end
    res = res:add_ref()
    local holder = res:create_holder("via.render.MeshMaterialResourceHolder")
    if not holder then k.missing = true; return end
    k.masks[k.loaded] = { res = res, holder = holder:add_ref(), at = tick }
end

-- Cambiar de material devuelve sus valores a los de serie, asi que se guarda lo que el juego
-- tenia puesto (partes visibles y controles) y se vuelve a poner despues.
local function snapshot(mesh)
    local out = {}
    for m = 0, (mesh:call("get_MaterialNum") or 0) - 1 do
        local s = { name = mesh:call("getMaterialName", m), on = mesh:call("getMaterialsEnable", m), vars = {} }
        for j = 0, (mesh:call("getMaterialVariableNum", m) or 0) - 1 do
            local kind = mesh:call("getMaterialVariableType", m, j)
            local v = { name = mesh:call("getMaterialVariableName", m, j), kind = kind }
            if kind == 1 then v.value = mesh:call("getMaterialFloat", m, j)
            elseif kind == 4 then
                local c = mesh:call("getMaterialFloat4", m, j)
                v.value = Vector4f.new(c.x, c.y, c.z, c.w)
            end
            s.vars[j] = v
        end
        out[m] = s
    end
    return out
end

local function put_back(mesh, snap)
    for m, s in pairs(snap) do
        if s.on ~= nil then mesh:call("setMaterialsEnable", m, s.on) end
        for j, v in pairs(s.vars) do
            if v.kind == 1 then mesh:call("setMaterialFloat", m, j, v.value)
            elseif v.kind == 4 then mesh:call("setMaterialFloat4", m, j, v.value) end
        end
    end
end

local function same(mesh, snap)
    for m, s in pairs(snap) do
        if mesh:call("getMaterialName", m) ~= s.name then return false end
        for j, v in pairs(s.vars) do if mesh:call("getMaterialVariableName", m, j) ~= v.name then return false end end
    end
    return mesh:call("get_MaterialNum") == #snap + 1
end

local function swap(c, holder)
    local snap = snapshot(c.mesh)
    c.mesh:call("set_Material", holder)
    if not same(c.mesh, snap) then
        c.mesh:call("set_Material", c.first)
        put_back(c.mesh, snap)
        return false
    end
    put_back(c.mesh, snap)
    return true
end

-- Elige como ensenar las heridas: por orden si el juego acepta el cambio de material;
-- si no, todas a la vez subiendo la opacidad.
local function use_step(c)
    if c.mode == "opacidad" then return end
    local masks = c.kind.masks
    local ready = masks[STEPS] and tick - masks[STEPS].at > 120
    if not ready or c.step == 0 or c.shown == c.step then return end
    if not c.first then
        local h = c.mesh:call("get_Material")
        if not h then c.mode = "opacidad"; return end
        c.first = h:add_ref()
    end
    local snap = snapshot(c.mesh)
    local ok, r = pcall(swap, c, masks[c.step].holder)
    if ok and r then
        c.mode, c.shown = "orden", c.step
    else
        c.mode, c.shown = "opacidad", nil
        pcall(function() c.mesh:call("set_Material", c.first); put_back(c.mesh, snap) end)
        err = "orden: " .. (ok and "el material no coincide" or tostring(r))
    end
    json.dump_file("heridas_rathian_orden.json", { modo = c.mode, paso = c.step, error = err, material = tostring(c.mesh:call("get_Material"):call("ToString()")) })
end

local function scan(mesh, kind)
    local out, diag = {}, {}
    for m = 0, (mesh:call("get_MaterialNum") or 0) - 1 do
        local mat = mesh:call("getMaterialName", m)
        local d = { nombre = mat, texturas = {} }
        if kind.kind[mat] then
            local x = { m = m, name = mat, body = kind.kind[mat] == "skin", vars = {} }
            for j = 0, (mesh:call("getMaterialVariableNum", m) or 0) - 1 do
                local name = mesh:call("getMaterialVariableName", m, j)
                if name == "UseDamage" or name == "MUL_Add" then
                    x.vars[name] = { j = j, original = mesh:call("getMaterialFloat", m, j) }
                elseif name == "damage_color" then
                    local v = mesh:call("getMaterialFloat4", m, j)
                    x.vars[name] = { j = j, original = Vector4f.new(v.x, v.y, v.z, v.w) }
                end
            end
            out[#out + 1] = x
        end
        diag[#diag + 1] = d
    end
    return out, diag
end

local function set(mesh, x, name, value)
    local v = x.vars[name]
    if not v then return end
    mesh:call(type(value) == "number" and "setMaterialFloat" or "setMaterialFloat4", x.m, v.j, value)
end

local function apply(c)
    local amount = cfg.damage / 100
    if cfg.auto then amount = c.ratio and (1 - threshold(c.ratio)) / SPAN or 0 end
    -- La cantidad maxima reparte las heridas en toda la pelea y deja fuera las ultimas, que son las mas grandes.
    amount = amount * cfg.max_wounds / 100
    if cfg.where == 2 then amount = 0 end
    c.step = math.max(0, math.min(STEPS, math.floor(amount * STEPS + 0.5)))
    local g = cfg.brightness + 0.0
    local color = Vector4f.new(g, g, g, 1.0)
    use_step(c)
    for _, x in ipairs(c.mats) do
        set(c.mesh, x, "damage_color", color)
        set(c.mesh, x, "MUL_Add", 0.0)
        if x.body then
            local use = 0.0
            if c.step > 0 then use = c.mode == "orden" and 1.0 or c.mode == "opacidad" and c.step / STEPS or 0.0 end
            set(c.mesh, x, "UseDamage", use)
        elseif x.vars.UseDamage then
            -- Partes rotas: con menos sangre se va viendo la piel que tienen debajo.
            set(c.mesh, x, "UseDamage", cfg.where == 3 and 0.0 or x.vars.UseDamage.original * cfg.broken / 100)
        end
    end
    c.on = true
end

local function restore(c)
    if not c.on then return end
    for _, x in ipairs(c.mats) do
        for name, v in pairs(x.vars) do if v.original ~= nil then set(c.mesh, x, name, v.original) end end
    end
    if c.shown then swap(c, c.first); c.shown = nil end
    c.on = false
end

local function step()
    tick = tick + 1
    local em = sdk.get_managed_singleton("snow.enemy.EnemyManager")
    info.bosses = {}
    if not em then cache, hp = {}, {}; return end
    local alive = {}
    for i = 0, (em:call("getBossEnemyCount") or 0) - 1 do
        local enemy = em:call("getBossEnemy", i)
        if enemy then
            local id = ENEMY:get_field("<EnemyType>k__BackingField"):get_data(enemy)
            local address = enemy:get_address()
            info.bosses[#info.bosses + 1] = id
            local kind = MONSTERS[id]
            if kind then
                alive[address] = true
                local c = cache[address]
                if not c then
                    local object = enemy:call("get_GameObject")
                    local mesh = object and object:call("getComponent(System.Type)", MESH)
                    if mesh and (mesh:call("get_MaterialNum") or 0) > 0 then
                        local mats, diag = scan(mesh, kind)
                        c = { mesh = mesh, mats = mats, kind = kind, on = false }
                        cache[address] = c
                        json.dump_file(DIAG, { id = id, materiales = diag })
                    end
                end
                if c then
                    c.ratio = hp[address]
                    if cfg.enabled and tick ~= kind.at then kind.at = tick; guard("mascaras", load_mask, kind) end
                    -- Sin sus archivos no se toca: su piel no tiene herida que ensenar.
                    if cfg.enabled and not kind.missing then apply(c) else restore(c) end
                end
            end
        end
    end
    for a in pairs(cache) do if not alive[a] then cache[a] = nil; hp[a] = nil end end
end

-- La vida solo se lee mientras el juego actualiza a ese monstruo.
sdk.hook(ENEMY:get_method("update"), function(args)
    local address = sdk.to_int64(args[2])
    if not cache[address] then return end
    guard("vida", function()
        local lists = sdk.to_managed_object(args[2]):call("get_PhysicalParam"):get_field("_VitalList")
        local v = lists:call("get_Item", 0):call("get_Item", 0)
        local max = v:call("get_Max") or 0
        if max > 0 then hp[address] = math.max(0, math.min(1, (v:call("get_Current") or 0) / max)) end
    end)
end, function(r) return r end)

re.on_pre_application_entry("PrepareRendering", function() guard("heridas", step) end)

re.on_script_reset(function() for _, c in pairs(cache) do pcall(restore, c) end end)

re.on_draw_ui(function()
    if not imgui.tree_node("Heridas progresivas / Progressive Wounds") then return end
    local ch, any = false, false
    ch, cfg.english = imgui.checkbox("English##hp", cfg.english); any = any or ch
    ch, cfg.enabled = imgui.checkbox(T("Encender piel herida"), cfg.enabled); any = any or ch
    ch, cfg.where = imgui.combo(T("Donde se ve la sangre"), cfg.where, { T(WHERE[1]), T(WHERE[2]), T(WHERE[3]) }); any = any or ch
    ch, cfg.auto = imgui.checkbox(T("Automatico segun la vida"), cfg.auto); any = any or ch
    if not cfg.auto then ch, cfg.damage = imgui.slider_int(T("Cuanto dano se ve (%)"), cfg.damage, 0, 100); any = any or ch end
    ch, cfg.max_wounds = imgui.slider_int(T("Cantidad maxima de heridas (%)"), cfg.max_wounds, 0, 100); any = any or ch
    ch, cfg.broken = imgui.slider_int(T("Sangre en las partes rotas (%)"), cfg.broken, 0, 100); any = any or ch
    ch, cfg.brightness = imgui.slider_float(T("Brillo de la herida (0.50 = como la pintaste)"), cfg.brightness, 0.1, 1.0, "%.2f"); any = any or ch
    imgui.separator()
    local n = 0
    for _, c in pairs(cache) do
        n = n + 1
        local how = c.kind.missing and "faltan sus archivos" or c.mode == "orden" and "por orden" or c.mode == "opacidad" and "todas a la vez (plan B)" or "preparando..."
        imgui.text(string.format(T("%s: vida %s, paso %d de %d%s"), T(c.kind.name), c.ratio and string.format("%d%%", math.floor(c.ratio * 100 + .5)) or "?", c.on and c.step or 0, STEPS, cfg.enabled and (", " .. T(how)) or ""))
    end
    if n == 0 then imgui.text(T("Ningun monstruo con heridas cerca. Monstruos (id): ") .. (next(info.bosses) and table.concat(info.bosses, ", ") or T("ninguno"))) end
    if err then imgui.text("Error: " .. err) end
    if any then save() end
    imgui.tree_pop()
end)
