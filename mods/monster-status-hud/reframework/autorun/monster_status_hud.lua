-- Monster Status HUD: partes rotas, furia, cansancio, captura, estados y numeros de dano.
-- Solo lee datos del juego. Requiere REFramework y REFramework-D2D.
-- Menu: Insert > Script Generated UI > Monster Status HUD

local CONFIG = "monster_status_hud.json"

local cfg = {
    enabled = true, english = false,
    x = 0.69, y = 0.03, width = 0.27, scale = 1.0,
    style = 1, bar_x = 0.5, bar_y = 0.85, bar_width = 0.46, bar_height = 1.0,
    show_percent = true, show_states = true,
    meter = true, meter_x = 0.83, meter_y = 0.40, meter_scale = 1.0, meter_dps = true, meter_pets = true, meter_hide_names = false,
    near = 40, show_others = true, show_numbers = true, show_icons = true, show_names = true,
    show_hp = true, show_parts = true, show_unbroken = true, show_unnamed = false, hit_flash = true, show_buildup = true,
    damage = true, damage_pets = true, damage_scale = 1.0, damage_time = 1.2, damage_big = 150,
    part_names = {},
}
do
    local saved = json.load_file(CONFIG)
    if type(saved) == "table" then
        for k, v in pairs(cfg) do
            if type(saved[k]) == type(v) then cfg[k] = saved[k] end
        end
        -- La posicion inicial antigua tapaba la barra de resistencia.
        if saved.near == nil and saved.x == 0.5 and math.abs((saved.y or 0) - 0.04) < 0.001 then
            cfg.x, cfg.y, cfg.width = 0.69, 0.03, 0.27
        end
    end
end
local function save()
    local move = cfg.move
    cfg.move = nil
    json.dump_file(CONFIG, cfg)
    cfg.move = move
end
re.on_config_save(save)

local TEXT = {
    es = { rage = "FURIA", tired = "CANSADO", capture = "CAPTURABLE", part = "Parte", broken = "ROTA", severed = "CORTADA",
        [0] = "Parálisis", "Sueño", "Aturdido", "Cegado", "Veneno", "Nitro", "Agotamiento", nil, "Agua", "Fuego", "Hielo", "Rayo",
        "Trampa de foso", "Trampa eléctrica",
        team = "Daño del equipo", player = "Jugador", me = "Tú", other = "Otros" },
    en = { rage = "ENRAGED", tired = "EXHAUSTED", capture = "CAPTURABLE", part = "Part", broken = "BROKEN", severed = "SEVERED",
        [0] = "Paralysis", "Sleep", "Stun", "Flash", "Poison", "Blast", "Exhaust", nil, "Water", "Fire", "Ice", "Thunder",
        "Pitfall trap", "Shock trap",
        team = "Team damage", player = "Player", me = "You", other = "Others" },
}
local EN = {
    ["Estilo"] = "Style",
    ["Medallon"] = "Medallion",
    ["Barra de jefe"] = "Boss bar",
    ["Solo la barra, sin numeros (tipo Dark Souls)"] = "Bar only, no numbers (Dark Souls style)",
    ["Mostrar todo otra vez"] = "Show everything again",
    ["Mover con el raton (arrastra los recuadros)"] = "Move with the mouse (drag the boxes)",
    ["Que se ve"] = "What is shown",
    ["Vida y nombre"] = "Health and name",
    ["Porcentaje de vida"] = "Health percentage",
    ["Vida en numeros"] = "Health in numbers",
    ["Estados (furia, veneno, captura...)"] = "Status (rage, poison, capture...)",
    ["Acumulacion de estados"] = "Status buildup",
    ["Partes"] = "Parts",
    ["Mostrar tambien partes sin romper"] = "Also show unbroken parts",
    ["Destello en la vida al golpear"] = "Flash health on hit",
    ["Mostrar partes sin nombre"] = "Show unnamed parts",
    ["Usar iconos"] = "Use icons",
    ["Nombre bajo cada icono"] = "Name under each icon",
    ["Otros monstruos cercanos"] = "Other nearby monsters",
    ["Distancia para mostrar monstruos"] = "Distance to show monsters",
    ["Posicion y tamano"] = "Position and size",
    ["Tamano"] = "Size",
    ["Barra: posicion X"] = "Bar: position X",
    ["Barra: posicion Y"] = "Bar: position Y",
    ["Barra: largo"] = "Bar: length",
    ["Barra: grosor"] = "Bar: thickness",
    ["Posicion X"] = "Position X",
    ["Posicion Y"] = "Position Y",
    ["Ancho"] = "Width",
    ["Dano del equipo (DPS)"] = "Team damage (DPS)",
    ["Mostrar la tabla"] = "Show the table",
    ["Mostrar DPS"] = "Show DPS",
    ["Sumar el dano de Palico y Canyne"] = "Include Palico and Palamute damage",
    ["Ocultar nombres (para videos)"] = "Hide names (for videos)",
    ["Tabla: posicion X"] = "Table: position X",
    ["Tabla: posicion Y"] = "Table: position Y",
    ["Tabla: tamano"] = "Table: size",
    ["Reiniciar la cuenta"] = "Reset the count",
    ["Numeros al golpear"] = "Damage numbers",
    ["Numeros de dano"] = "Show damage numbers",
    ["Dano de Palico y Canyne"] = "Palico and Palamute damage",
    ["Tamano del dano"] = "Number size",
    ["Duracion del dano"] = "Number duration",
    ["Golpe grande desde"] = "Big hit from",
    ["Nombres de partes: "] = "Part names: ",
    ["La parte con borde blanco es la ultima golpeada."] = "The part with a white border is the last one hit.",
    ["Nombres de partes no disponibles: "] = "Part names not available: ",
    ["Falta REFramework-D2D"] = "REFramework-D2D is missing",
}
-- Traduce un texto si esta marcado "English". Lo que va tras ## es interno y no cambia.
local function T(s)
    if not cfg.english then return s end
    local label, id = s:match("^(.-)(##.*)$")
    label = label or s
    return (EN[label] or label) .. (id or "")
end

local AILMENT_COLORS = {
    [0] = 0xFFE8D44D, 0xFF7ADB5A, 0xFFFFE680, 0xFFFFFFFF, 0xFFB070E0, 0xFFFF8A3D, 0xFF8FB8C8, nil,
    0xFF4DA3FF, 0xFFFF5A36, 0xFF9FE8FF, 0xFFFFF04D, 0xFFC9A26B, 0xFFFFF04D,
}
local BUILDUP_IDS = { [0] = true, [1] = true, [2] = true, [4] = true, [5] = true, [6] = true }
local function L() return cfg.english and TEXT.en or TEXT.es end

local ENEMY = sdk.find_type_definition("snow.enemy.EnemyCharacterBase")
local errors = {}
local function guard(where, fn, ...)
    local ok, a, b = pcall(fn, ...)
    if ok then errors[where] = nil return a, b end
    errors[where] = tostring(a)
    return nil
end

-- Los elementos de los arreglos numericos pueden venir como objeto con mValue.
local function first_number(array)
    if not array then return 0 end
    local v = array:get_elements()[1]
    if type(v) == "number" then return v end
    return v and v:get_field("mValue") or 0
end

local function player_and_id()
    local pm = sdk.get_managed_singleton("snow.player.PlayerManager")
    if not pm then return nil, nil end
    return pm:call("findMasterPlayer"), pm:call("getMasterPlayerID")
end

-- Cada monstruo tiene una cantidad distinta de vidas por categoria; pedir una
-- que no existe provoca una excepcion del juego, asi que se respeta la lista real.
-- Categorias: 0 vida total, 1 parte, 2 rotura, 3 corte.
local bad_vitals = {}
local function vital(physical, category, index)
    local lists = physical:get_field("_VitalList")
    if not lists or category >= lists:call("get_Count") then return nil end
    local list = lists:call("get_Item", category)
    if not list or index >= list:call("get_Count") then return nil end
    local v = list:call("get_Item", index)
    if not v then return nil end
    local key = v:get_address()
    if (bad_vitals[key] or 0) > os.clock() then return nil end
    local ok, current, max = pcall(function() return v:call("get_Current"), v:call("get_Max") end)
    if not ok then
        bad_vitals[key] = os.clock() + (category == 0 and 2 or 60)
        return nil
    end
    return current or 0, max or 0
end

-- Lectura del monstruo ------------------------------------------------------

local last_hit = { address = nil, time = 0 }
local part_memory = {}
local view = nil

-- Devuelve hasta 3 monstruos: primero el ultimo golpeado, luego los que estan en
-- combate y despues los que solo estan cerca. Los lejanos no se muestran.
local COMBAT_RANGE = 80
local function choose_targets()
    local em = sdk.get_managed_singleton("snow.enemy.EnemyManager")
    local player = player_and_id()
    if not em or not player then return {} end
    local origin, now, found = player:call("get_Pos"), os.clock(), {}
    for i = 0, (em:call("getBossEnemyCount") or 0) - 1 do
        local enemy = em:call("getBossEnemy", i)
        if enemy and not enemy:call("checkDie") then
            local address = enemy:get_address()
            local dist = (enemy:call("get_Pos") - origin):length()
            local hit = address == last_hit.address and now - last_hit.time < 30
            local fighting = hit or (dist <= COMBAT_RANGE and enemy:call("get_IsCombatMode") == true)
            if fighting or dist <= cfg.near then
                found[#found + 1] = { address = address, dist = dist, fighting = fighting,
                    rank = hit and 0 or (fighting and 1 or 2) }
            end
        end
    end
    table.sort(found, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        return a.dist < b.dist
    end)
    while #found > 3 do table.remove(found) end
    return found
end

local function read_parts(enemy, physical, damage_param, out)
    local info = damage_param:get_field("_EnemyPartsDamageInfo")
    local array = info and info:call("get_PartsInfo")
    if not array then return end
    local address = enemy:get_address()
    if part_memory.address ~= address then part_memory = { address = address, hp = {}, last = nil } end
    for i, part in ipairs(array:get_elements()) do
        local index = i - 1
        local level = part:call("get_PartsBreakDamageLevel") or 0
        local max_level = part:call("get_PartsBreakDamageMaxLevel") or 0
        local severed = part:call("get_PartsLossState") == true
        local flinch, flinch_max = vital(physical, 1, index)
        local brk, brk_max = vital(physical, 2, index)
        local loss, loss_max = vital(physical, 3, index)
        if flinch then
            if part_memory.hp[index] and part_memory.hp[index] ~= flinch then part_memory.last = index end
            part_memory.hp[index] = flinch
        end
        local breakable = max_level > 0 and (brk_max or 0) > 0
        local severable = (loss_max or 0) > 0
        if breakable or severable or severed then
            out.parts[#out.parts + 1] = {
                index = index, severed = severed,
                broken = breakable and level >= max_level,
                level = level, max_level = max_level,
                ratio = breakable and brk / brk_max or (severable and loss / loss_max or 0),
            }
        end
    end
    out.last_part = part_memory.last
end

local function read_ailment(id, param, out)
    if not param or not param:call("get_IsEnable") then return end
    if param:call("get_IsActive") then
        out.active[#out.active + 1] = { id = id, timer = param:call("get_ActiveTimer") or 0 }
    elseif BUILDUP_IDS[id] then
        local limit = first_number(param:call("get_Limit"))
        local ratio = limit > 0 and first_number(param:call("get_Stock")) / limit or 0
        if ratio > 0.01 then out.buildup[#out.buildup + 1] = { id = id, ratio = math.min(ratio, 1) } end
    end
end

local function read_monster(enemy)
    local physical = enemy:call("get_PhysicalParam")
    local damage_param = enemy:call("get_DamageParam")
    if not physical or not damage_param then return nil end
    local hp, max_hp = vital(physical, 0, 0)
    if not hp or max_hp <= 0 then return nil end

    local em_type = ENEMY:get_field("<EnemyType>k__BackingField"):get_data(enemy)
    local messages = sdk.get_managed_singleton("snow.gui.MessageManager")
    local out = {
        id = em_type, hp = hp, max_hp = max_hp, parts = {}, active = {}, buildup = {},
        name = messages and messages:call("getEnemyNameMessage", em_type) or "?",
    }

    guard("captura", function()
        local capture = damage_param:get_field("_CaptureParam")
        if capture and capture:call("get_IsEnable") then
            out.capture_hp = physical:call("get_CaptureHpVital") or 0
            out.capturable = out.capture_hp > 0 and hp <= out.capture_hp
        end
    end)
    guard("furia", function()
        local anger = enemy:call("get_AngerParam")
        if not anger then return end
        out.rage = anger:call("isAnger") == true
        out.rage_time = out.rage and anger:call("getAngerRemainingTime") or 0
    end)
    guard("cansancio", function()
        local stamina = enemy:call("get_StaminaParam")
        if not stamina then return end
        out.tired = stamina:call("isTired", false) == true
        out.tired_time = out.tired and stamina:call("getStaminaRemainingTime") or 0
        local max = stamina:call("getMaxStamina") or 0
        out.stamina = max > 0 and (stamina:call("getStamina") or 0) / max or nil
    end)
    guard("partes", read_parts, enemy, physical, damage_param, out)
    guard("estados", function()
        local conditions = damage_param:call("get_ConditionParam")
        if conditions then
            for i, param in ipairs(conditions:get_elements()) do
                local id = i - 1
                if id ~= 2 and TEXT.es[id] then read_ailment(id, param, out) end
            end
        end
        read_ailment(2, damage_param:get_field("_StunParam"), out)
    end)
    return out
end

-- Numeros de dano -----------------------------------------------------------

local hits = {}

local function spawn_position(enemy, player)
    local e, p = enemy:call("get_Pos"), player:call("get_Pos")
    local dx, dz = e.x - p.x, e.z - p.z
    local dist = math.sqrt(dx * dx + dz * dz)
    local jx, jy, jz = math.random() - 0.5, math.random() * 0.6, math.random() - 0.5
    if dist > 0.01 and dist < 10 then
        local reach = math.min(dist, 2.0) / dist
        return Vector3f.new(p.x + dx * reach + jx, p.y + 1.4 + jy, p.z + dz * reach + jz)
    end
    return Vector3f.new(e.x + jx * 2, e.y + 2 + jy, e.z + jz * 2)
end

local critical_value
do
    local td = sdk.find_type_definition("snow.hit.CriticalType")
    for _, f in ipairs(td and td:get_fields() or {}) do
        if f:is_static() and f:get_name() == "Critical" then critical_value = f:get_data(nil) end
    end
end

-- Posicion real del golpe; si el juego no la da, una aproximada.
local function hit_position(info, enemy, player)
    local pos = info:call("get_HitPos")
    if pos and pos:length() > 0.01 then
        return Vector3f.new(pos.x + (math.random() - 0.5) * 0.5, pos.y + math.random() * 0.4, pos.z + (math.random() - 0.5) * 0.5)
    end
    return spawn_position(enemy, player)
end

-- Dano por jugador ----------------------------------------------------------
-- El tiempo solo corre mientras alguien del equipo esta golpeando, para que
-- caminar entre zonas no baje el DPS de nadie.
local meter = { players = {}, total = 0, time = 0, last = nil, hide_at = nil }
local PAUSE = 8
local in_quest, left_at = nil, -100   -- nil: aun no se sabe (scripts recargados)
local function meter_reset() meter = { players = {}, total = 0, time = 0, last = nil, hide_at = nil } end

local player_names, names_time = {}, -100
local function read_player_names(my_id)
    if os.clock() - names_time < 5 then return end
    names_time = os.clock()
    local lobby = sdk.get_managed_singleton("snow.LobbyManager")
    if not lobby then return end
    local found = {}
    local list = lobby:get_field("_questHunterInfo")
    for _, h in ipairs(list and list:get_elements() or {}) do
        local index, name = h and h:get_field("_memberIndex"), h and h:get_field("_name")
        if index and name and name ~= "" then found[index] = name end
    end
    local mine = lobby:get_field("_myHunterInfo")
    if mine and not found[my_id] then found[my_id] = mine:get_field("_name") end
    player_names = found
end

local function meter_hit(info, my_id, kind, pet)
    local total = info:call("get_TotalDamage") or 0
    if total <= 0 then return end
    -- Golpes que llegan tarde, ya fuera de la mision.
    if in_quest == false and os.clock() - left_at < 10 then return end
    local id = info:call("get_AttackerID")
    if info:call("get_IsMarionetteAttack") then id = -1
    elseif pet and not cfg.meter_pets then return
    elseif pet and id == 4 then id = my_id           -- segundo companero en solitario
    elseif id < 0 or id > 3 then id = -1 end
    guard("nombres", read_player_names, my_id)
    local now = os.clock()
    if meter.last then meter.time = meter.time + math.min(now - meter.last, PAUSE) end
    -- Fuera de mision (entrenamiento) se oculta sola al dejar de pegar.
    meter.last, meter.hide_at = now, in_quest == false and now + 10 or nil
    local p = meter.players[id]
    if not p then p = { id = id, damage = 0, from = meter.time } meter.players[id] = p end
    p.damage, p.me = p.damage + total, id == my_id
    meter.total = meter.total + total
end

-- 2 = en mision. Se borra al empezar otra y tambien al salir.
local quest = sdk.find_type_definition("snow.QuestManager")
local on_status = quest and quest:get_method("onChangedGameStatus")
if on_status then
    sdk.hook(on_status, function(args)
        guard("mision", function()
            local status = sdk.to_int64(args[3]) & 0xFFFFFFFF
            meter_reset()
            in_quest = status == 2
            if in_quest then names_time = -100 else left_at = os.clock() end
        end)
    end, function(retval) return retval end)
end

local function on_damage(args)
    if not cfg.enabled then return end
    local enemy, info = sdk.to_managed_object(args[2]), sdk.to_managed_object(args[3])
    if not enemy or not info or not enemy:call("get_isBossEnemy") then return end
    local player, my_id = player_and_id()
    if not player then return end
    local kind = info:call("get_DamageAttackerType")
    local pet = kind == 21 or kind == 22 or kind == 23
    if cfg.meter then guard("medidor", meter_hit, info, my_id, kind, pet) end
    if info:call("get_AttackerID") ~= my_id then return end
    if not pet then last_hit.address, last_hit.time = enemy:get_address(), os.clock() end
    if not cfg.damage or (pet and not cfg.damage_pets) then return end
    local total = info:call("get_TotalDamage") or 0
    if total <= 0 then return end
    if #hits >= 40 then table.remove(hits, 1) end
    hits[#hits + 1] = {
        amount = math.floor(total + 0.5), element = math.floor((info:call("get_ElementDamage") or 0) + 0.5),
        pet = pet, born = os.clock(), pos = hit_position(info, enemy, player),
        critical = critical_value ~= nil and info:call("get_CriticalResult") == critical_value,
    }
end

local damage_method = ENEMY and ENEMY:get_method("afterCalcDamage_DamageSide")
if damage_method then
    sdk.hook(damage_method, function(args) guard("dano", on_damage, args) end, function(retval) return retval end)
else
    errors.dano = "No se encontro afterCalcDamage_DamageSide"
end

local tick, targets, pending, readings = 0, {}, {}, {}
local load_part_names, names_note
re.on_pre_application_entry("UpdateBehavior", function()
    if not cfg.enabled then view, targets, pending, readings = nil, {}, {}, {} return end
    tick = tick + 1
    if tick % 6 ~= 0 then return end
    targets = guard("objetivo", choose_targets) or {}
    pending = {}
    local kept, now = {}, os.clock()
    for _, target in ipairs(targets) do
        pending[target.address] = true
        local reading = readings[target.address]
        if reading and now - reading.time < 2 then kept[target.address] = reading end
    end
    readings = kept
    view = targets[1] and readings[targets[1].address] and readings[targets[1].address].data or nil
    if view then
        local ok, err = pcall(load_part_names, view.id)
        if not ok then names_note = tostring(err) end
    end
end)

-- La vida solo se puede leer con seguridad mientras el juego actualiza a ese
-- monstruo; hacerlo desde otro momento provoca una excepcion.
sdk.hook(ENEMY:get_method("update"), function(args)
    if next(pending) == nil then return end
    local address = sdk.to_int64(args[2])
    if not pending[address] then return end
    pending[address] = nil
    local result = guard("monstruo", function() return read_monster(sdk.to_managed_object(args[2])) end)
    if result then readings[address] = { data = result, time = os.clock() } end
end, function(retval) return retval end)

re.on_frame(function()
    local now, alive = os.clock(), {}
    for _, hit in ipairs(hits) do
        local age = now - hit.born
        if age < cfg.damage_time then
            hit.age = age / cfg.damage_time
            hit.screen = guard("pantalla", draw.world_to_screen, Vector3f.new(hit.pos.x, hit.pos.y + hit.age * 0.8, hit.pos.z))
            alive[#alive + 1] = hit
        end
    end
    hits = alive
end)

-- Dibujo --------------------------------------------------------------------

local fonts = {}
local function font_for(size)
    local best
    for s, f in pairs(fonts) do
        if not best or math.abs(s - size) < math.abs(best - size) then best = s end
    end
    return fonts[best]
end

local function label(font, text, x, y, color)
    local shadow = (color & 0xFF000000)
    d2d.text(font, text, x + 1, y + 1, shadow)
    d2d.text(font, text, x, y, color)
end

-- Nombres de partes segun las notas del cazador del juego. Se intenta una vez por
-- monstruo; si no estan disponibles se usa "Parte N".
local game_names, names_retry = {}, 0
function load_part_names(monster_id)
    if game_names[monster_id] or os.clock() < names_retry then return end
    names_retry = os.clock() + 10
    local gui = sdk.get_managed_singleton("snow.gui.GuiManager")
    local list = gui and gui:call("get_refMonsterList")
    local boss = list and list:get_field("_MonsterBossData")
    local rows = boss and boss:get_field("_DataList")
    if not rows then return end
    game_names[monster_id] = {}
    names_retry = 0
    local get_text = sdk.find_type_definition("via.gui.message"):get_method("get(System.Guid)")
    for i = 0, rows:call("get_Count") - 1 do
        local row = rows:call("get_Item", i)
        if row and row:get_field("_EmType") == monster_id then
            local parts = row:get_field("_PartTableData")
            for j = 0, parts:call("get_Count") - 1 do
                local part = parts:call("get_Item", j)
                local index = part:get_field("_EmPart")
                if not game_names[monster_id][index] then
                    local text = get_text:call(nil, list:call("getMonsterPartName", part:get_field("_Part")))
                    if text and text ~= "" then game_names[monster_id][index] = text end
                end
            end
            return
        end
    end
end

local function part_name(monster_id, index)
    local names = cfg.part_names[tostring(monster_id)]
    local name = names and names[tostring(index)]
    if name and name ~= "" then return name end
    local from_game = game_names[monster_id]
    return from_game and from_game[index] or (L().part .. " " .. (index + 1))
end

local function with_alpha(color, alpha)
    return (math.floor(math.max(0, math.min(1, alpha)) * 255) << 24) | (color & 0xFFFFFF)
end
local function darker(color, factor)
    local r, g, b = (color >> 16) & 255, (color >> 8) & 255, color & 255
    return (math.floor(r * factor) << 16) | (math.floor(g * factor) << 8) | math.floor(b * factor)
end
local function pulse(speed) return 0.5 + 0.5 * math.sin(os.clock() * speed) end

local images, icon_cache = {}, {}
local STATE_ICONS = { [0] = "paralisis", [1] = "sueno", [2] = "aturdido", [3] = "cegado", [4] = "veneno", [5] = "nitro", [6] = "cansado", [8] = "agua", [9] = "fuego", [10] = "hielo", [11] = "rayo",
    [13] = "trampa_electrica", rage = "furia", tired = "cansado" }
local function state_icon(id) return cfg.show_icons and images[STATE_ICONS[id]] or nil end

-- Etiquetas redondeadas en fila, con salto de linea al llegar al ancho.
local function draw_badges(font, badges, x, y, width, unit)
    local cx, height = x, 0
    local pad = 8 * unit
    for _, b in ipairs(badges) do
        local tw, th = d2d.measure_text(font, b.text)
        local h = th + 4 * unit
        local icon = b.icon and h * 1.15 or 0
        local w = tw + pad * 2 + icon * 0.9
        if cx > x and cx + w > x + width then cx, y = x, y + h + 5 * unit end
        local r = h / 2
        d2d.fill_rounded_rect(cx, y, w, h, r, r, with_alpha(darker(b.color, 0.22), 0.8))
        if b.ratio and b.ratio > 0.01 then
            d2d.fill_rounded_rect(cx, y, math.max(h, w * math.min(1, b.ratio)), h, r, r, with_alpha(darker(b.color, 0.5), 0.8))
        end
        if b.mark then d2d.rounded_rect(cx, y, w, h, r, r, math.max(1, 1.5 * unit), with_alpha(b.color, b.pulse and 0.3 + 0.7 * pulse(5) or 0.9)) end
        if b.icon then d2d.image(b.icon, cx + 2 * unit, y + (h - icon) / 2, icon, icon) end
        label(font, b.text, cx + pad + icon * 0.9, y + 2 * unit, b.color)
        cx, height = cx + w + 6 * unit, h
    end
    return #badges > 0 and y + height + 6 * unit or y
end

-- Iconos de partes. El icono se elige por el nombre de la parte (espanol o ingles),
-- asi que al renombrar una parte en el menu tambien cambia su icono.
local ICONS = {
    { "cuerno", "cuerno", "horn" }, { "cresta", "cresta", "corona", "crest", "crown", "frill" },
    { "pico", "pico", "beak" }, { "colmillo", "colmillo", "fang", "tusk" },
    { "mandibula", "mandibula", "boca", "menton", "jaw", "mouth", "chin" },
    { "cola", "cola", "tail" }, { "aleta", "aleta", "fin" }, { "ala", "ala", "wing" },
    { "caparazon", "caparazon", "concha", "coraza", "shell", "carapace" },
    { "espinas", "espina", "pua", "spine", "spike" }, { "escamas", "escama", "cuello", "scale", "neck" },
    { "espalda", "espalda", "lomo", "back", "dorsal" },
    { "garra", "garra", "brazo", "zarpa", "claw", "arm", "foreleg" },
    { "pata", "pata", "pierna", "pie", "leg", "hind", "foot" },
    { "pecho", "pecho", "torso", "cuerpo", "abdomen", "vientre", "chest", "body", "belly" },
    { "cabeza", "cabeza", "head", "face" },
}
local ACCENTS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u" }
local function icon_for(name)
    if icon_cache[name] == nil then
        local plain, found = name:lower(), false
        for accent, letter in pairs(ACCENTS) do plain = plain:gsub(accent, letter) end
        for _, entry in ipairs(ICONS) do
            for i = 2, #entry do
                if not found and plain:find("%f[%a]" .. entry[i]) then found = entry[1] end
            end
        end
        icon_cache[name] = found
    end
    return images[icon_cache[name]], images[(icon_cache[name] or "") .. "_off"]
end

local break_times = {}
local function draw_icons(font, parts, x, y, width, unit)
    local size, gap, cx, row = 42 * unit, 8 * unit, x, 0
    for _, p in ipairs(parts) do
        local tw, th = 0, 0
        if cfg.show_names then tw, th = d2d.measure_text(font, p.name) end
        local w = math.max(size, tw)
        if cx > x and cx + w > x + width then cx, y = x, y + row + 6 * unit end
        local ix = cx + (w - size) / 2
        d2d.image(p.done and p.image or p.image_off, ix, y, size, size)
        if p.done then
            -- Destello breve al romperse.
            local since = os.clock() - p.broke_at
            if since < 2 then
                d2d.circle(cx + w / 2, y + size / 2, size * (0.5 + 0.2 * since), 3 * unit, with_alpha(p.color, 1 - since / 2))
            end
        elseif p.progress > 0.01 then
            -- Sin romper: icono apagado con su progreso.
            d2d.fill_rect(ix, y + size - 4 * unit, size, 4 * unit, 0xC0000000)
            d2d.fill_rect(ix, y + size - 4 * unit, size * p.progress, 4 * unit, 0xFFFFC83D)
        end
        if p.levels then label(font, p.levels, ix + 4 * unit, y + 1 * unit, 0xFFFFFFFF) end
        if cfg.show_names then label(font, p.name, cx + (w - tw) / 2, y + size + 1 * unit, p.mark and not p.done and 0xFFFFFFFF or p.color) end
        cx, row = cx + w + gap, size + (cfg.show_names and th + 1 * unit or 0)
    end
    return #parts > 0 and y + row + 6 * unit or y
end

local function timer_text(name, seconds)
    return seconds and seconds > 0 and string.format("%s %ds", name, math.ceil(seconds)) or name
end

-- Vida perdida: se queda un momento tras el golpe y luego baja hasta la actual.
local trails = {}
local function trail_ratio(address, ratio)
    local now = os.clock()
    local t = trails[address]
    if not t or now - t.seen > 3 or ratio > t.value then
        t = { value = ratio, target = ratio, hold = 0, seen = now }
        trails[address] = t
    end
    if ratio < t.target then
        -- Con golpes seguidos la franja no espera mas de 1.5 s para empezar a bajar.
        if t.value <= t.target then t.first = now end
        t.hold = math.min(now + 0.5, (t.first or now) + 1.5)
    end
    if now > t.hold then t.value = math.max(ratio, t.value - (now - t.seen) * 0.25) end
    t.target, t.seen = ratio, now
    return t.value
end

-- Destello de un golpe propio: 1 al pegar y 0 poco despues.
local FLASH = 0.45
local function hit_glow(address)
    if not cfg.hit_flash or last_hit.address ~= address then return 0 end
    local left = 1 - (os.clock() - last_hit.time) / FLASH
    return left > 0 and left < 1.01 and left * left or 0
end
local function mix(a, b, k)
    local function c(shift) local p, q = (a >> shift) & 255, (b >> shift) & 255 return math.floor(p + (q - p) * k) << shift end
    return 0xFF000000 | c(16) | c(8) | c(0)
end

-- Un arco de 360 grados exactos no se dibuja, por eso el limite.
local function arc(cx, cy, outer, inner, from, to, color)
    local sweep = math.min(359.9, (to - from) * 360)
    if sweep > 0.2 then d2d.ring(cx, cy, outer, inner, -90 + from * 360, sweep, color) end
end

local function medallion(cx, cy, radius, address, m)
    local ratio = math.max(0, math.min(1, m.hp / m.max_hp))
    local thick = radius * 0.2
    local inner = radius - thick
    d2d.fill_circle(cx, cy, radius + thick * 0.35, 0xB0080C0A)
    arc(cx, cy, radius, inner, 0, 1, 0xFF33413B)
    local trail, glow = trail_ratio(address, ratio), hit_glow(address)
    arc(cx, cy, radius, inner, ratio, trail, mix(0xFFD9B45A, 0xFFFFFFFF, glow))
    local color = m.capturable and with_alpha(0xFFC83D, 0.6 + 0.4 * pulse(5)) or 0xFFE2574A
    arc(cx, cy, radius, inner, 0, ratio, color)
    if glow > 0 then
        -- Halo sobre la vida perdida y filo brillante donde quedo la vida.
        local to = math.min(1, math.max(trail, ratio + 0.012))
        for i = 3, 1, -1 do
            local grow = thick * 0.28 * i
            arc(cx, cy, radius + grow, inner - grow, math.max(0, ratio - 0.004 * i), math.min(1, to + 0.004 * i), with_alpha(0xFFD27A, 0.22 * glow))
        end
        arc(cx, cy, radius, inner, 0, ratio, with_alpha(0xFFFFFF, 0.28 * glow))
        arc(cx, cy, radius + thick * 0.3, inner - thick * 0.3, math.max(0, ratio - 0.005), math.min(1, ratio + 0.005), with_alpha(0xFFFFFF, glow))
    end
    if m.capture_hp and m.capture_hp > 0 and not m.capturable then
        local mark = m.capture_hp / m.max_hp
        arc(cx, cy, radius + thick * 0.3, inner - thick * 0.3, mark - 0.006, mark + 0.006, 0xFFFFC83D)
    end
    if m.rage then d2d.circle(cx, cy, radius + thick * 0.6, thick * 0.25, with_alpha(0xFF5A4D, 0.35 + 0.65 * pulse(6)))
    elseif m.tired then d2d.circle(cx, cy, radius + thick * 0.6, thick * 0.25, 0xFF7FD0FF) end
    return ratio
end

local boxes = {}   -- zonas dibujadas, para poder moverlas con el raton

local function draw_states(font, x, y, width, unit)
    local m, t = view, L()
    local states = {}
    if m.capturable then states[#states + 1] = { text = t.capture, color = 0xFFFFC83D, mark = true, pulse = true } end
    if m.rage then states[#states + 1] = { text = timer_text(t.rage, m.rage_time), icon = state_icon("rage"), color = 0xFFFF8A6B } end
    if m.tired then states[#states + 1] = { text = timer_text(t.tired, m.tired_time), icon = state_icon("tired"), color = 0xFF7FD0FF } end
    for _, a in ipairs(m.active) do
        states[#states + 1] = { text = timer_text(t[a.id], a.timer), icon = state_icon(a.id), color = AILMENT_COLORS[a.id] or 0xFFFFFFFF }
    end
    if cfg.show_buildup then
        for _, a in ipairs(m.buildup) do
            states[#states + 1] = { text = string.format("%s %d%%", t[a.id], math.floor(a.ratio * 100)), icon = state_icon(a.id),
                color = AILMENT_COLORS[a.id] or 0xFFFFFFFF, ratio = a.ratio }
        end
    end
    return draw_badges(font, states, x, y, width, unit)
end

-- El juego divide algunas partes en varios trozos internos. Los que comparten nombre
-- se juntan en uno solo con su cuenta, y los que no tienen nombre se omiten.
local function grouped_parts(m, target)
    local list, by_name = {}, {}
    local named = game_names[m.id] and next(game_names[m.id]) ~= nil
    local custom = cfg.part_names[tostring(m.id)] or {}
    for _, p in ipairs(m.parts) do
        local done, key = p.severed or p.broken, target.address .. "_" .. p.index
        if not done then break_times[key] = false
        elseif break_times[key] == false then break_times[key] = os.clock() end
        local own = custom[tostring(p.index)]
        if cfg.show_unnamed or not named or game_names[m.id][p.index] or (own and own ~= "") then
            local name = part_name(m.id, p.index)
            local g = by_name[name]
            if not g then
                g = { name = name, count = 0, done = 0, ratio = 1, broke_at = -math.huge }
                by_name[name], list[#list + 1] = g, g
            end
            g.count, g.level, g.max_level = g.count + 1, p.level, p.max_level
            if done then g.done = g.done + 1 else g.ratio = math.min(g.ratio, p.ratio) end
            g.severed, g.mark = g.severed or p.severed, g.mark or p.index == m.last_part
            g.broke_at = math.max(g.broke_at, break_times[key] or -math.huge)
        end
    end
    return list
end

local function draw_parts(font, x, y, width, unit)
    local t = L()
    local parts, icons = {}, {}
    for _, g in ipairs(grouped_parts(view, targets[1])) do
        local name, done = g.name, g.done > 0
        local image, image_off
        if cfg.show_icons then image, image_off = icon_for(name) end
        local levels
        if g.count > 1 then levels = done and not g.severed and g.done < g.count and string.format("%d/%d", g.done, g.count) or nil
        elseif not done and g.max_level > 1 then levels = string.format("%d/%d", g.level, g.max_level) end
        local color = g.severed and 0xFFFF7A5C or (done and 0xFFFFA94D or 0xFFB4BDB8)
        if image and image_off then
            if done or cfg.show_unbroken then
                icons[#icons + 1] = { name = name, image = image, image_off = image_off, done = done, color = color, mark = g.mark,
                    levels = levels, progress = math.max(0, math.min(1, 1 - g.ratio)), broke_at = g.broke_at }
            end
        elseif done then
            parts[#parts + 1] = { text = name .. " " .. (g.severed and t.severed or t.broken) .. (levels and " " .. levels or ""), color = color, mark = g.mark }
        elseif cfg.show_unbroken then
            -- La etiqueta se va llenando hasta que la parte se rompe.
            parts[#parts + 1] = { text = levels and name .. " " .. levels or name, color = color, ratio = 1 - g.ratio, mark = g.mark }
        end
    end
    y = draw_icons(font_for(12 * unit), icons, x, y, width, unit)
    return draw_badges(font, parts, x, y, width, unit)
end

-- Los demas monstruos cercanos o en combate, con un medallon pequeno cada uno.
local function draw_others(font, x, y, unit)
    local ox, height = x + 4 * unit, 0
    for i = 2, #targets do
        local reading = readings[targets[i].address]
        if reading then
            local o, radius = reading.data, 13 * unit
            local ratio = medallion(ox + radius, y + radius, radius, targets[i].address, o)
            local text = cfg.show_percent and string.format("%s  %d%%", o.name, math.ceil(ratio * 100)) or o.name
            local tw, th = d2d.measure_text(font, text)
            label(font, text, ox + radius * 2 + 8 * unit, y + radius - th / 2, targets[i].fighting and 0xFFFFFFFF or 0xFFB8B8B8)
            ox, height = ox + radius * 2 + tw + 24 * unit, radius * 2 + 8 * unit
        end
    end
    return y + height
end

local function draw_medallion_style(sw, sh)
    local m, target = view, targets[1]
    local unit = sh / 1080 * cfg.scale
    local width = sw * cfg.width
    local x, y = sw * cfg.x - width / 2, sh * cfg.y
    local title, small = font_for(20 * unit), font_for(14 * unit)
    local tx, ty, bottom = x, y, y
    if cfg.show_hp then
        local radius = 42 * unit
        local margin = radius * 1.2
        local ratio = medallion(x + margin, y + margin, radius, target.address, m)
        if cfg.show_percent then
            local percent, big = math.ceil(ratio * 100) .. "%", font_for(20 * unit)
            local pw, ph = d2d.measure_text(big, percent)
            label(big, percent, x + margin - pw / 2, y + margin - ph / 2, 0xFFFFFFFF)
        end
        tx, bottom = x + margin * 2 + 12 * unit, y + margin * 2

        label(title, m.name, tx, ty, 0xFFFFFFFF)
        local tw, th = d2d.measure_text(title, m.name)
        if cfg.show_numbers then
            local text = string.format("%d / %d", math.floor(m.hp), math.floor(m.max_hp))
            local _, nh = d2d.measure_text(small, text)
            label(small, text, tx + tw + 10 * unit, ty + th - nh - 2 * unit, 0xFFC9D2CD)
        end
        ty = ty + th + 5 * unit
    end
    local inner_width = x + width - tx
    if cfg.show_states then ty = draw_states(small, tx, ty, inner_width, unit) end
    if cfg.show_parts then ty = draw_parts(small, tx, ty, inner_width, unit) end
    bottom = math.max(ty, bottom)
    if cfg.show_others then bottom = draw_others(small, x, bottom + 6 * unit, unit) end
    boxes.monster = { x = x, y = y, w = width, h = math.max(bottom - y, 40 * unit), kx = "x", ky = "y" }
end

-- Barra larga de jefe: el nombre encima y lo demas creciendo hacia arriba.
local above = 0
local function draw_boss_style(sw, sh)
    local m, target = view, targets[1]
    local unit = sh / 1080 * cfg.scale
    local width, height = sw * cfg.bar_width, 13 * unit * cfg.bar_height
    local x, y = sw * cfg.bar_x - width / 2, sh * cfg.bar_y
    local title, small = font_for(22 * unit), font_for(14 * unit)
    local ratio = math.max(0, math.min(1, m.hp / m.max_hp))

    local top = y - above
    local ty = top
    if cfg.show_others then ty = draw_others(small, x, ty, unit) end
    if cfg.show_parts then ty = draw_parts(small, x, ty, width, unit) end
    if cfg.show_states then ty = draw_states(small, x, ty, width, unit) end
    if cfg.show_hp then
        local _, th = d2d.measure_text(title, m.name)
        label(title, m.name, x + 2 * unit, ty, 0xFFF1EAD8)
        local text = {}
        if cfg.show_numbers then text[#text + 1] = string.format("%d / %d", math.floor(m.hp), math.floor(m.max_hp)) end
        if cfg.show_percent then text[#text + 1] = math.ceil(ratio * 100) .. "%" end
        text = table.concat(text, "   ")
        if text ~= "" then
            local nw, nh = d2d.measure_text(small, text)
            label(small, text, x + width - nw - 2 * unit, ty + th - nh - 1 * unit, 0xFFD8D2C2)
        end
        ty = ty + th + 4 * unit
    end
    above = ty - top

    if cfg.show_hp then
        local edge = math.max(1, 1.5 * unit)
        local frame = m.rage and with_alpha(0xFF5A4D, 0.45 + 0.55 * pulse(6)) or (m.tired and 0xFF7FD0FF or 0xFF8C7B55)
        d2d.fill_rect(x - edge * 2, y - edge * 2, width + edge * 4, height + edge * 4, 0xC0000000)
        d2d.fill_rect(x, y, width, height, 0xFF1E1210)
        local trail = math.max(ratio, math.min(1, trail_ratio(target.address, ratio)))
        local glow = hit_glow(target.address)
        d2d.fill_rect(x + width * ratio, y, width * (trail - ratio), height, mix(0xFFD9B45A, 0xFFFFFFFF, glow))
        d2d.fill_rect(x, y, width * ratio, height, m.capturable and with_alpha(0xE0A030, 0.65 + 0.35 * pulse(5)) or 0xFF9E1B1B)
        d2d.fill_rect(x, y, width * ratio, height * 0.35, 0x30FFFFFF)
        if glow > 0 then
            local from, size = x + width * ratio, math.max(width * (trail - ratio), 4 * unit)
            for i = 4, 1, -1 do
                local grow = 2.2 * unit * i
                d2d.fill_rounded_rect(from - grow, y - grow, size + grow * 2, height + grow * 2, grow, grow, with_alpha(0xFFD27A, 0.17 * glow))
            end
            d2d.fill_rect(x, y, width * ratio, height, with_alpha(0xFFFFFF, 0.22 * glow))
            d2d.fill_rect(from - 1.5 * unit, y - 3 * unit, 3 * unit, height + 6 * unit, with_alpha(0xFFFFFF, glow))
        end
        if m.capture_hp and m.capture_hp > 0 and not m.capturable then
            d2d.fill_rect(x + width * m.capture_hp / m.max_hp - edge, y - edge * 2, edge * 2, height + edge * 4, 0xFFFFC83D)
        end
        d2d.outline_rect(x - edge * 2, y - edge * 2, width + edge * 4, height + edge * 4, edge, frame)
    end
    boxes.monster = { x = x, y = y - above, w = width, h = above + height, kx = "bar_x", ky = "bar_y" }
end

local function draw_monster(sw, sh)
    if not view or not targets[1] then return end
    if cfg.style == 2 then draw_boss_style(sw, sh) else draw_medallion_style(sw, sh) end
end

-- Tabla de dano del equipo --------------------------------------------------

local PLAYER_COLORS = { [0] = 0xFFE2574A, 0xFF4DA3FF, 0xFFE8D44D, 0xFF62C46B, [-1] = 0xFF9AA39F }
local function player_label(p)
    if p.id < 0 then return L().other end
    if cfg.meter_hide_names or not player_names[p.id] then return p.me and L().me or (L().player .. " " .. (p.id + 1)) end
    return player_names[p.id]
end
local function short(font, text, width)
    if d2d.measure_text(font, text) <= width then return text end
    while utf8.len(text) and utf8.len(text) > 1 and d2d.measure_text(font, text .. "...") > width do
        text = text:sub(1, utf8.offset(text, -1) - 1)
    end
    return text .. "..."
end

local function draw_meter(sw, sh)
    if not cfg.meter then return end
    if meter.hide_at and os.clock() > meter.hide_at then return end
    local rows, total, sample = {}, meter.total, false
    for _, p in pairs(meter.players) do rows[#rows + 1] = p end
    if #rows == 0 then
        if not cfg.move then return end
        rows, total, sample = { { id = 0, damage = 60, me = true, from = 0 }, { id = 1, damage = 40, from = 0 } }, 100, true
    end
    table.sort(rows, function(a, b) if (a.id < 0) ~= (b.id < 0) then return b.id < 0 end return a.damage > b.damage end)
    local unit = sh / 1080 * cfg.meter_scale
    local x, y, width, pad = sw * cfg.meter_x, sh * cfg.meter_y, 290 * unit, 8 * unit
    local font, small = font_for(15 * unit), font_for(12 * unit)
    local _, fh = d2d.measure_text(font, "A")
    local _, sh2 = d2d.measure_text(small, "A")
    local row_h = fh + 9 * unit
    local height = pad * 2 + sh2 + 4 * unit + row_h * #rows
    d2d.fill_rounded_rect(x, y, width, height, 8 * unit, 8 * unit, 0xA0080C0A)
    local clock = string.format("%d:%02d", math.floor(meter.time / 60), math.floor(meter.time) % 60)
    label(small, L().team, x + pad, y + pad, 0xFFC9D2CD)
    local cw = d2d.measure_text(small, clock)
    label(small, clock, x + width - pad - cw, y + pad, 0xFFC9D2CD)
    local ry = y + pad + sh2 + 4 * unit
    local best = 1
    for _, p in ipairs(rows) do best = math.max(best, p.damage) end
    for _, p in ipairs(rows) do
        local color = PLAYER_COLORS[p.id] or 0xFFFFFFFF
        local span = meter.time - p.from
        local text = string.format("%d   %d%%", math.floor(p.damage + 0.5), math.floor(p.damage / total * 100 + 0.5))
        if cfg.meter_dps and p.id >= 0 then
            text = string.format("%s DPS   %s", (span >= 3 or sample) and string.format("%.1f", p.damage / math.max(span, 3)) or "-", text)
        end
        local vw, vh = d2d.measure_text(small, text)
        label(font, short(font, player_label(p), width - pad * 2 - vw - 10 * unit), x + pad, ry, p.me and 0xFFFFE7A0 or 0xFFFFFFFF)
        label(small, text, x + width - pad - vw, ry + fh - vh - 1 * unit, 0xFFE4E9E6)
        d2d.fill_rect(x + pad, ry + fh + 1 * unit, width - pad * 2, 3 * unit, 0x60FFFFFF)
        d2d.fill_rect(x + pad, ry + fh + 1 * unit, (width - pad * 2) * p.damage / best, 3 * unit, color)
        ry = ry + row_h
    end
    boxes.meter = { x = x, y = y, w = width, h = height, kx = "meter_x", ky = "meter_y" }
end

-- Mover con el raton: solo con el menu de REFramework abierto.
local drag, draw_handles_down
local function draw_handles(sw, sh)
    if not cfg.move or not reframework:is_drawing_ui() then drag = nil return end
    local mouse, screen = imgui.get_mouse(), imgui.get_display_size()
    local mx, my = mouse.x * sw / screen.x, mouse.y * sh / screen.y
    local down = reframework:is_key_down(0x01)
    if not down then
        if drag then save() end
        drag = nil
    end
    for name, b in pairs(boxes) do
        local over = mx >= b.x and mx <= b.x + b.w and my >= b.y and my <= b.y + b.h
        if down and not drag and over and not draw_handles_down then
            drag = { name = name, mx = mx, my = my, x = cfg[b.kx], y = cfg[b.ky], kx = b.kx, ky = b.ky }
        end
        d2d.outline_rect(b.x - 4, b.y - 4, b.w + 8, b.h + 8, 2, (drag and drag.name == name or over) and 0xFFFFC83D or 0xA0FFFFFF)
    end
    draw_handles_down = down
    if drag then
        cfg[drag.kx] = math.max(0, math.min(1, drag.x + (mx - drag.mx) / sw))
        cfg[drag.ky] = math.max(0, math.min(0.98, drag.y + (my - drag.my) / sh))
    end
end

local function draw_hits(sh)
    for _, hit in ipairs(hits) do
        if hit.screen then
            local size = (hit.pet and 16 or (hit.amount >= cfg.damage_big and 34 or 24)) * sh / 1080 * cfg.damage_scale
            local alpha = math.floor(255 * math.min(1, (1 - hit.age) * 2))
            local rgb = hit.pet and 0x9FD8A0 or (hit.critical and 0xFF5A4D or (hit.amount >= cfg.damage_big and 0xFFB03D or 0xFFFFFF))
            local font, text = font_for(size), tostring(hit.amount)
            local w = d2d.measure_text(font, text)
            label(font, text, hit.screen.x - w / 2, hit.screen.y, (alpha << 24) | rgb)
            if hit.element > 0 and not hit.pet then
                label(font_for(size * 0.6), "+" .. hit.element, hit.screen.x + w / 2 + 3, hit.screen.y, (alpha << 24) | 0x7FD0FF)
            end
        end
    end
end

if d2d then
    d2d.register(function()
        for _, size in ipairs({ 10, 12, 14, 16, 18, 20, 24, 28, 32, 38, 46, 56, 70 }) do
            fonts[size] = d2d.create_font("Segoe UI", size, true)
        end
        local function load_image(name)
            local ok, image = pcall(d2d.Image.new, "monster_status_hud/iconos/" .. name .. ".png")
            if ok then images[name] = image else errors.iconos = tostring(image) end
        end
        for _, entry in ipairs(ICONS) do load_image(entry[1]) load_image(entry[1] .. "_off") end
        for _, name in pairs(STATE_ICONS) do load_image(name) end
    end, function()
        if not cfg.enabled then return end
        local sw, sh = d2d.surface_size()
        boxes = {}
        guard("dibujo", draw_monster, sw, sh)
        guard("dibujo_dano", draw_hits, sh)
        guard("medidor_dibujo", draw_meter, sw, sh)
        guard("mover", draw_handles, sw, sh)
    end)
else
    errors.d2d = "Falta REFramework-D2D"
end

-- Menu ----------------------------------------------------------------------

re.on_draw_ui(function()
    if not imgui.collapsing_header("Monster Status HUD") then return end
    local dirty = false
    local function check(text, key)
        local c, v = imgui.checkbox(T(text) .. "##msh", cfg[key])
        if c then cfg[key] = v dirty = true end
    end
    local function slide(text, key, lo, hi)
        local c, v = imgui.slider_float(T(text) .. "##msh", cfg[key], lo, hi)
        if c then cfg[key] = v dirty = true end
    end
    check("Activado / Enabled", "enabled")
    check("English", "english")
    local function int(text, key, lo, hi)
        local c, v = imgui.slider_int(T(text) .. "##msh", cfg[key], lo, hi)
        if c then cfg[key] = v dirty = true end
    end
    local changed, style = imgui.combo(T("Estilo##msh"), cfg.style, { T("Medallon"), T("Barra de jefe") })
    if changed then cfg.style = style dirty = true end
    if imgui.button(T("Solo la barra, sin numeros (tipo Dark Souls)##msh")) then
        cfg.style, cfg.show_hp, cfg.show_percent, cfg.show_numbers, cfg.show_parts, cfg.show_buildup, dirty = 2, true, false, false, false, false, true
    end
    if imgui.button(T("Mostrar todo otra vez##msh")) then
        for _, k in ipairs({ "show_hp", "show_percent", "show_numbers", "show_parts", "show_states", "show_buildup", "show_others" }) do cfg[k] = true end
        dirty = true
    end
    local _, move = imgui.checkbox(T("Mover con el raton (arrastra los recuadros)##msh"), cfg.move == true)
    cfg.move = move or nil

    if imgui.tree_node(T("Que se ve##msh")) then
        check("Vida y nombre", "show_hp")
        check("Porcentaje de vida", "show_percent")
        check("Vida en numeros", "show_numbers")
        check("Estados (furia, veneno, captura...)", "show_states")
        check("Acumulacion de estados", "show_buildup")
        check("Partes", "show_parts")
        check("Mostrar tambien partes sin romper", "show_unbroken")
        check("Mostrar partes sin nombre", "show_unnamed")
        check("Destello en la vida al golpear", "hit_flash")
        check("Usar iconos", "show_icons")
        check("Nombre bajo cada icono", "show_names")
        check("Otros monstruos cercanos", "show_others")
        slide("Distancia para mostrar monstruos", "near", 10, 200)
        imgui.tree_pop()
    end
    if imgui.tree_node(T("Posicion y tamano##msh")) then
        slide("Tamano", "scale", 0.5, 2.5)
        if cfg.style == 2 then
            slide("Barra: posicion X", "bar_x", 0, 1)
            slide("Barra: posicion Y", "bar_y", 0, 0.98)
            slide("Barra: largo", "bar_width", 0.1, 0.9)
            slide("Barra: grosor", "bar_height", 0.4, 4)
        else
            slide("Posicion X", "x", 0, 1)
            slide("Posicion Y", "y", 0, 0.98)
            slide("Ancho", "width", 0.1, 0.8)
        end
        imgui.tree_pop()
    end
    if imgui.tree_node(T("Dano del equipo (DPS)##msh")) then
        check("Mostrar la tabla", "meter")
        check("Mostrar DPS", "meter_dps")
        check("Sumar el dano de Palico y Canyne", "meter_pets")
        check("Ocultar nombres (para videos)", "meter_hide_names")
        slide("Tabla: posicion X", "meter_x", 0, 1)
        slide("Tabla: posicion Y", "meter_y", 0, 0.98)
        slide("Tabla: tamano", "meter_scale", 0.5, 2.5)
        if imgui.button(T("Reiniciar la cuenta##msh")) then meter_reset() end
        imgui.tree_pop()
    end
    if imgui.tree_node(T("Numeros al golpear##msh")) then
        check("Numeros de dano", "damage")
        check("Dano de Palico y Canyne", "damage_pets")
        slide("Tamano del dano", "damage_scale", 0.5, 2.5)
        slide("Duracion del dano", "damage_time", 0.4, 4)
        int("Golpe grande desde", "damage_big", 10, 2000)
        imgui.tree_pop()
    end

    if view and imgui.tree_node(T("Nombres de partes: ") .. view.name .. "##msh_parts") then
        imgui.text(T("La parte con borde blanco es la ultima golpeada."))
        local id = tostring(view.id)
        for _, p in ipairs(view.parts) do
            local names = cfg.part_names[id] or {}
            local changed, text = imgui.input_text((L().part .. " " .. (p.index + 1)) .. "##msh" .. p.index, names[tostring(p.index)] or "")
            if changed then
                cfg.part_names[id] = names
                names[tostring(p.index)] = text
                dirty = true
            end
        end
        imgui.tree_pop()
    end
    if names_note then imgui.text(T("Nombres de partes no disponibles: ") .. names_note) end
    for where, message in pairs(errors) do imgui.text("Error (" .. where .. "): " .. T(message)) end
    if dirty then save() end
end)
