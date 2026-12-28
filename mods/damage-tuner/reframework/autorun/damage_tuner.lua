-- Damage Tuner: barras para ajustar el dano de tus armas. Apagado por defecto.
-- No actua en misiones ni entrenamientos en linea, para no afectar a otros jugadores.
-- Menu: Insert > Script Generated UI > Damage Tuner

local CONFIG = "damage_tuner.json"

local cfg = {
    enabled = false, english = false,
    total = 1.0, flat = 0,
    physical = 1.0, element = 1.0, parts = 1.0, status = 1.0, stun = 1.0,
    weapons = {},
}
do
    local saved = json.load_file(CONFIG)
    if type(saved) == "table" then
        for k, v in pairs(cfg) do
            if type(saved[k]) == type(v) then cfg[k] = saved[k] end
        end
    end
end
local function save() json.dump_file(CONFIG, cfg) end
re.on_config_save(save)

local EN = {
    ["Activado (solo sin conexion)"] = "Enabled (offline only)",
    ["Permitir en salas online"] = "Allow in online lobbies",
    ["Sin golpes todavia"] = "No hits yet",
    ["En linea: sin cambios"] = "Online: no changes",
    ["Ultimo golpe: %.0f -> %.0f"] = "Last hit: %.0f -> %.0f",
    ["Esta version del juego no es compatible"] = "This game version is not supported",
    ["Dano total"] = "Total damage",
    ["Dano extra por golpe"] = "Extra damage per hit",
    ["Dano fisico"] = "Physical damage",
    ["Dano elemental"] = "Elemental damage",
    ["Romper partes"] = "Part breaking",
    ["Estados (veneno, sueno...)"] = "Status (poison, sleep...)",
    ["Aturdir y cansar"] = "Stun and exhaust",
    ["Por arma"] = "Per weapon",
    ["Volver a x1"] = "Reset to x1",
    ["Gran espada"] = "Great Sword",
    ["Hacha espada"] = "Switch Axe",
    ["Espada larga"] = "Long Sword",
    ["Ballesta ligera"] = "Light Bowgun",
    ["Ballesta pesada"] = "Heavy Bowgun",
    ["Martillo"] = "Hammer",
    ["Lanza pistola"] = "Gunlance",
    ["Lanza"] = "Lance",
    ["Espada y escudo"] = "Sword & Shield",
    ["Espadas dobles"] = "Dual Blades",
    ["Cornamusa"] = "Hunting Horn",
    ["Hacha cargada"] = "Charge Blade",
    ["Glaive insecto"] = "Insect Glaive",
    ["Arco"] = "Bow",
}
-- Traduce un texto si esta marcado "English". Lo que va tras ## es interno y no cambia.
local function T(s)
    if not cfg.english then return s end
    local label, id = s:match("^(.-)(##.*)$")
    label = label or s
    return (EN[label] or label) .. (id or "")
end

local WEAPON_ES = {
    GreatSword = "Gran espada", SlashAxe = "Hacha espada", LongSword = "Espada larga",
    LightBowgun = "Ballesta ligera", HeavyBowgun = "Ballesta pesada", Hammer = "Martillo",
    GunLance = "Lanza pistola", Lance = "Lanza", ShortSword = "Espada y escudo",
    DualBlades = "Espadas dobles", Horn = "Cornamusa", ChargeAxe = "Hacha cargada",
    InsectGlaive = "Glaive insecto", Bow = "Arco",
}

-- Los numeros de cada arma se leen del propio juego.
local weapons, weapon_by_value = {}, {}
do
    local td = sdk.find_type_definition("snow.player.PlayerWeaponType")
    for _, f in ipairs(td and td:get_fields() or {}) do
        if f:is_static() and WEAPON_ES[f:get_name()] then
            local value = f:get_data(nil)
            weapons[#weapons + 1] = { key = f:get_name(), name = WEAPON_ES[f:get_name()] }
            weapon_by_value[value] = f:get_name()
        end
    end
end

local INFO = sdk.find_type_definition("snow.hit.EnemyCalcDamageInfo.AfterCalcInfo_DamageSide")
local function property(name)
    local getter = INFO and INFO:get_method("get_" .. name)
    local setter = INFO and INFO:get_method("set_" .. name)
    if not getter then return nil end
    local kind = getter:get_return_type():get_full_name()
    return { get = getter, set = setter, is_float = kind == "System.Single" }
end

local TOTAL, PHYSICAL, ELEMENT = property("TotalDamage"), property("PhysicalDamage"), property("ElementDamage")
local PHYSICAL_PARTS, ELEMENT_PARTS = {}, {}
for _, suffix in ipairs({ "PartsVitalDamage", "PartsBreakVitalDamage", "PartsLossVitalDamage", "MultiPartsVitalDamage" }) do
    PHYSICAL_PARTS[#PHYSICAL_PARTS + 1] = property("Physical" .. suffix)
    ELEMENT_PARTS[#ELEMENT_PARTS + 1] = property("Element" .. suffix)
end
local STATUS = {}
for _, name in ipairs({ "ConditionDamage", "ConditionDamage2", "ConditionDamage3" }) do STATUS[#STATUS + 1] = property(name) end
local STUN = {}
for _, name in ipairs({ "StunDamage", "StaminaDamage" }) do STUN[#STUN + 1] = property(name) end

local status_text, last_error = "Sin golpes todavia", ""

local function read(p, info) return p and p.get:call(info) or 0 end
local function write(p, info, value)
    if not p or not p.set then return end
    if p.is_float then p.set:call(info, value + 0.0) else p.set:call(info, math.floor(value + 0.5)) end
end
local function scale(list, info, factor)
    if factor == 1 then return end
    for _, p in ipairs(list) do write(p, info, read(p, info) * factor) end
end

-- Si no se puede confirmar que la partida es local, se considera en linea.
local function is_online()
    local ok, online = pcall(function()
        local lobby = sdk.get_managed_singleton("snow.LobbyManager")
        return lobby:call("IsQuestOnline") or lobby:call("IsTrainingAreaOnline") or lobby:call("isInInternetQuestSession")
    end)
    return not ok or online ~= false
end

local function on_damage(args)
    if not cfg.enabled then return end
    local info = sdk.to_managed_object(args[3])
    if not info or info:get_type_definition():get_full_name() ~= INFO:get_full_name() then return end
    if info:call("get_DamageAttackerType") ~= 0 or info:call("get_IsMarionetteAttack") then return end
    local pm = sdk.get_managed_singleton("snow.player.PlayerManager")
    if not pm or info:call("get_AttackerID") ~= pm:call("getMasterPlayerID") then return end
    if is_online() then status_text = "En linea: sin cambios" return end

    local before = read(TOTAL, info)
    if before <= 0 then return end
    local key = weapon_by_value[info:call("get_WeaponType")]
    local base = cfg.total * (key and cfg.weapons[key] or 1.0)
    local physical, element = read(PHYSICAL, info), read(ELEMENT, info)
    local new_physical = physical * base * cfg.physical + cfg.flat
    local new_element = element * base * cfg.element
    -- Se conserva cualquier parte del total que no sea fisica ni elemental.
    local other = math.max(0, before - physical - element) * base
    if physical + element <= 0 then new_physical = cfg.flat end

    write(PHYSICAL, info, new_physical)
    write(ELEMENT, info, new_element)
    write(TOTAL, info, new_physical + new_element + other)
    scale(PHYSICAL_PARTS, info, base * cfg.physical * cfg.parts)
    scale(ELEMENT_PARTS, info, base * cfg.element * cfg.parts)
    scale(STATUS, info, cfg.status)
    scale(STUN, info, cfg.stun)
    status_text = string.format(T("Ultimo golpe: %.0f -> %.0f"), before, read(TOTAL, info))
end

local method = sdk.find_type_definition("snow.enemy.EnemyCharacterBase"):get_method("afterCalcDamage_DamageSide")
if method and INFO and TOTAL then
    sdk.hook(method, function(args)
        local ok, err = pcall(on_damage, args)
        if not ok then last_error = tostring(err) end
    end, function(retval) return retval end)
else
    last_error = "Esta version del juego no es compatible"
end

re.on_draw_ui(function()
    if not imgui.collapsing_header("Damage Tuner") then return end
    local dirty = false
    local function slide(text, key, hi)
        local c, v = imgui.slider_float(T(text) .. "##dt", cfg[key], 0.0, hi, "x%.2f")
        if c then cfg[key] = v dirty = true end
    end
    local c, v = imgui.checkbox("English##dt", cfg.english)
    if c then cfg.english = v dirty = true end
    c, v = imgui.checkbox(T("Activado (solo sin conexion)##dt"), cfg.enabled)
    if c then cfg.enabled = v dirty = true end
    imgui.text(T(status_text))
    slide("Dano total", "total", 10)
    c, v = imgui.slider_int(T("Dano extra por golpe##dt"), cfg.flat, 0, 1000)
    if c then cfg.flat = v dirty = true end
    slide("Dano fisico", "physical", 10)
    slide("Dano elemental", "element", 10)
    slide("Romper partes", "parts", 10)
    slide("Estados (veneno, sueno...)", "status", 10)
    slide("Aturdir y cansar", "stun", 10)
    if imgui.tree_node(T("Por arma##dt")) then
        for _, w in ipairs(weapons) do
            local wc, wv = imgui.slider_float(T(w.name) .. "##dt_" .. w.key, cfg.weapons[w.key] or 1.0, 0.0, 10.0, "x%.2f")
            if wc then cfg.weapons[w.key] = wv dirty = true end
        end
        imgui.tree_pop()
    end
    if imgui.button(T("Volver a x1##dt")) then
        for _, k in ipairs({ "total", "physical", "element", "parts", "status", "stun" }) do cfg[k] = 1.0 end
        cfg.flat, cfg.weapons, dirty = 0, {}, true
    end
    if last_error ~= "" then imgui.text("Error: " .. T(last_error)) end
    if dirty then save() end
end)
