-- Salas: generacion, tipo de cada baldosa y dibujo cacheado (canvas + mallas por fila)
local Sala = {}
local lg = love.graphics
local D = require("dibujo3d")
local Dt = require("datos")
local floor, min, max, sin, cos, pi = math.floor, math.min, math.max, math.sin, math.cos, math.pi
local H = D.hex
local COLS, FILAS, TS = 20, 14, 16

-- ===================================================== tipos de baldosa
local function est(s) return s.estacion end
local TIPO = {
    ["."] = "suelo", [","] = "suelo", ['"'] = "suelo", ["Y"] = "suelo", ["q"] = "cueva",
    ["#"] = "muro", ["T"] = "muro", ["r"] = "muro", ["b"] = "muro", ["H"] = "muro", ["k"] = "muro", ["c"] = "muro",
    ["g"] = "muro", ["S"] = "muro", ["t"] = "muro", ["x"] = "muro", ["F"] = "muro", ["U"] = "muro", ["B"] = "muro",
    ["Q"] = "muro", ["L"] = "muro", ["J"] = "muro", ["Z"] = "muro", ["W"] = "muro",
    ["p"] = "foso", ["@"] = "portal", ["E"] = "entrada", ["z"] = "salida",
    ["~"] = function(s) return est(s) == "invierno" and "hielo" or "agua" end,
    ["l"] = function(s) local e = est(s); if e == "verano" then return "suelo" elseif e == "invierno" then return "hielo" end return "agua" end,
    ["n"] = function(s) return est(s) == "invierno" and "muro" or "suelo" end,
    ["v"] = function(s) return est(s) == "verano" and "suelo" or "muro" end,
    ["m"] = function(s) return est(s) == "otono" and "suelo" or "muro" end,
    ["o"] = function(s) return est(s) == "otono" and "cueva" or "suelo" end,
    ["f"] = function(s) return est(s) == "primavera" and "resorte" or "suelo" end,
    ["A"] = function(s) return s.era == "pasado" and "suelo" or "muro" end,
    ["C"] = function(s) return s.era == "pasado" and "suelo" or "muro" end,
    ["D"] = function(s) return s.era == "pasado" and "agua" or "suelo" end,
    ["X"] = function(s) return (PA.save and PA.contarCristales() >= 5) and "suelo" or "muro" end,
    ["="] = function(s) return s.interruptor and "suelo" or "foso" end,
}
function Sala.tipo(s, x, y)
    if x < 1 or x > COLS or y < 1 or y > FILAS then return "fuera" end
    local c = s.g[y][x]
    local t = TIPO[c]
    if type(t) == "function" then return t(s) end
    return t or "suelo"
end
function Sala.solido(s, x, y, volador)
    local t = Sala.tipo(s, x, y)
    if volador then return t == "muro" and s.g[y][x] ~= "p" end
    return t == "muro" or t == "agua"
end
function Sala.char(s, x, y)
    if x < 1 or x > COLS or y < 1 or y > FILAS then return " " end
    return s.g[y][x]
end
function Sala.poner(s, x, y, ch)
    s.g[y][x] = ch
    s.sucia = true
end

-- ===================================================== utilidades de generacion
local function nueva(ch)
    local g = {}
    for y = 1, FILAS do g[y] = {}; for x = 1, COLS do g[y][x] = ch end end
    return g
end
local function celda(lado, d, v)
    if lado == "E" then return COLS + 1 - d, v
    elseif lado == "O" then return d, v
    elseif lado == "S" then return v, FILAS + 1 - d
    else return v, d end
end
local function laterales(lado) if lado == "E" or lado == "O" then return 2, 13, 6, 9 end return 2, 19, 9, 12 end
Sala.celda = celda

local function hashSemilla(...)
    local h = 7
    for _, v in ipairs({...}) do
        if type(v) == "string" then for i = 1, #v do h = (h * 31 + v:byte(i)) % 2147483647 end
        else h = (h * 31 + floor(v * 7 + 3)) % 2147483647 end
    end
    return h
end

local BORDE = {bosque = "T", aldea = "T", lago = "T", montana = "#", desierto = "#", costa = "T", castillo = "#"}
local DECO = {
    bosque = {{"T", 0.17}, {"b", 0.05}, {"r", 0.02}, {'"', 0.07}},
    aldea = {{"T", 0.04}, {"b", 0.04}, {'"', 0.12}},
    lago = {{"T", 0.07}, {"b", 0.04}, {"r", 0.02}, {'"', 0.06}},
    montana = {{"r", 0.09}, {"T", 0.08}, {"#", 0.03}},
    desierto = {{"r", 0.05}, {"T", 0.05}},
    costa = {{"T", 0.06}, {"r", 0.03}, {'"', 0.03}, {"b", 0.02}},
    castillo = {{"r", 0.05}, {"T", 0.06}},
}
local DECO_PASADO = {
    bosque = {{"T", 0.06}, {"Y", 0.12}, {'"', 0.1}, {"b", 0.03}},
    castillo = {{'"', 0.12}, {"T", 0.03}, {"b", 0.04}},
    desierto = {{"T", 0.03}, {'"', 0.05}, {"r", 0.03}},
}

local PROTEGIDO = {["@"] = true, E = true, F = true, k = true, c = true, H = true, U = true, S = true, Q = true, q = true, o = true}
local function limpiar(g, x, y)
    if x >= 2 and x <= COLS - 1 and y >= 2 and y <= FILAS - 1 then
        local c = g[y][x]
        if c ~= "." and c ~= "," and not PROTEGIDO[c] then g[y][x] = "." end
    end
end
local function carvar(g, x1, y1, x2, y2)
    local x, y = x1, y1
    while x ~= x2 do limpiar(g, x, y); x = x + (x2 > x and 1 or -1) end
    while y ~= y2 do limpiar(g, x, y); y = y + (y2 > y and 1 or -1) end
    limpiar(g, x, y)
end

-- ===================================================== mundo
function Sala.mundo(sx, sy)
    local key = sx .. "," .. sy
    local region = Dt.region(sx, sy)
    local sv = PA.save
    local era = sv.era
    local s = {tipo = "mundo", key = key, sx = sx, sy = sy, region = region, era = era,
        estacion = sv.estaciones[region] or Dt.ESTACION_INICIAL[region], cofres = {}, cuevas = {}, spawns = {}, casas = {}, extras = {}}
    s.id = "m:" .. key
    s.pal = D.paleta(region, s.estacion, era)
    local g = nueva(".")
    s.g = g
    local rng = love.math.newRandomGenerator(hashSemilla(key, era == "pasado" and 77 or 11))
    local borde = BORDE[region]
    for x = 1, COLS do g[1][x] = borde; g[FILAS][x] = borde end
    for y = 1, FILAS do g[y][1] = borde; g[y][COLS] = borde end
    if region == "costa" then for x = 1, COLS do g[FILAS][x] = "~"; g[FILAS - 1][x] = (rng:random() < 0.5) and "~" or "." end end
    local lados = Dt.lados[key] or {}
    s.lados = lados
    -- reservado: caminos
    local res = {}
    for y = 1, FILAS do res[y] = {} end
    local function reservar(x1, y1, x2, y2)
        for y = min(y1, y2), max(y1, y2) do for x = min(x1, x2), max(x1, x2) do res[y][x] = true end end
    end
    reservar(8, 6, 13, 9)
    for lado, _ in pairs(lados) do
        local a, b, o1, o2 = laterales(lado)
        for d = 1, 2 do for v = o1, o2 do local x, y = celda(lado, d, v); g[y][x] = "."; res[y][x] = true end end
        if lado == "N" then reservar(10, 1, 11, 8) elseif lado == "S" then reservar(10, 7, 11, FILAS)
        elseif lado == "E" then reservar(10, 7, COLS, 8) else reservar(1, 7, 11, 8) end
    end
    -- decoracion
    local deco = (era == "pasado" and DECO_PASADO[region]) or DECO[region]
    for y = 2, FILAS - 1 do
        for x = 2, COLS - 1 do
            if not res[y][x] and g[y][x] == "." then
                local borde2 = (x == 2 or x == COLS - 1 or y == 2 or y == FILAS - 1)
                if borde2 and rng:random() < 0.45 and borde ~= "~" then g[y][x] = borde
                else
                    local r = rng:random()
                    for _, dd in ipairs(deco) do
                        if r < dd[2] then g[y][x] = dd[1]; break end
                        r = r - dd[2]
                    end
                end
            end
        end
    end
    -- caminos visibles
    if region == "aldea" or region == "desierto" or region == "costa" or region == "castillo" then
        for y = 1, FILAS do for x = 1, COLS do
            if res[y][x] and g[y][x] == "." and not (region == "castillo" and era == "pasado") then g[y][x] = "," end
        end end
    end
    -- especiales
    local esp = Dt.PANTALLA[key] or {}
    s.nombre = esp.nombre
    local function puntoLibre(x, y, r)
        r = r or 1
        for yy = y - r, y + r do for xx = x - r, x + r do limpiar(g, xx, yy) end end
        carvar(g, x, y, 10, 7)
    end
    if esp.casas then
        for _, c in ipairs(esp.casas) do
            for yy = c[2] - 1, c[2] + c[4] do for xx = c[1] - 1, c[1] + c[3] do limpiar(g, xx, yy) end end
            carvar(g, c[1] + 1, c[2] + c[4], 10, 7)
            for yy = c[2], c[2] + c[4] - 1 do for xx = c[1], c[1] + c[3] - 1 do g[yy][xx] = "H" end end
            s.casas[#s.casas + 1] = c
        end
    end
    if esp.fuente then
        local fx, fy = esp.fuente[1], esp.fuente[2]
        puntoLibre(fx, fy, 2)
        g[fy][fx] = "U"; g[fy][fx + 1] = "U"
        s.extras[#s.extras + 1] = {"fuente", fx, fy}
    end
    if esp.puesto then
        local px, py = esp.puesto[1], esp.puesto[2]
        puntoLibre(px + 1, py, 1)
        for i = 0, 2 do g[py][px + i] = "U" end
        s.extras[#s.extras + 1] = {"puesto", px, py}
    end
    if esp.estanque then
        local e = esp.estanque
        for yy = e[2], e[2] + e[4] - 1 do for xx = e[1], e[1] + e[3] - 1 do g[yy][xx] = "~" end end
    end
    if esp.portal then puntoLibre(esp.portal[1], esp.portal[2], 1); g[esp.portal[2]][esp.portal[1]] = "@"; s.portal = esp.portal end
    if esp.cartel then puntoLibre(esp.cartel[1], esp.cartel[2] + 1, 0); limpiar(g, esp.cartel[1], esp.cartel[2]); g[esp.cartel[2]][esp.cartel[1]] = "k"; s.cartel = esp.cartel end
    if esp.entrada then
        local ex, ey = esp.entrada[1], esp.entrada[2]
        for yy = ey - 2, ey + 1 do for xx = ex - 2, ex + 2 do limpiar(g, xx, yy) end end
        carvar(g, ex, ey + 1, 10, 8)
        for xx = ex - 1, ex + 1 do g[ey - 1][xx] = "F" end
        g[ey][ex - 1] = "F"; g[ey][ex + 1] = "F"; g[ey][ex] = "E"
        s.entrada = {ex, ey, esp.entrada[3]}
    end
    if esp.cofre then
        local cx, cy = esp.cofre[1], esp.cofre[2]
        puntoLibre(cx, cy + 1, 0); limpiar(g, cx, cy)
        g[cy][cx] = "c"; s.cofres[cx .. "," .. cy] = {contenido = esp.cofre[3], id = esp.cofre[4]}
    end
    if esp.anillo then
        local a = esp.anillo
        for yy = a[2] - 2, a[2] + 2 do for xx = a[1] - 2, a[1] + 2 do limpiar(g, xx, yy) end end
        carvar(g, a[1], a[2] + 2, 10, 7)
        for yy = a[2] - 1, a[2] + 1 do for xx = a[1] - 1, a[1] + 1 do g[yy][xx] = a[3] end end
        g[a[2]][a[1]] = "c"; s.cofres[a[1] .. "," .. a[2]] = {contenido = a[4], id = a[5]}
    end
    if esp.laguna then
        local a = esp.laguna
        for yy = a[2] - 3, a[2] + 3 do for xx = a[1] - 3, a[1] + 3 do limpiar(g, xx, yy) end end
        carvar(g, a[1], a[2] + 3, 10, 7)
        for yy = a[2] - 2, a[2] + 2 do for xx = a[1] - 2, a[1] + 2 do g[yy][xx] = "l" end end
        g[a[2]][a[1] - 1] = "."; g[a[2]][a[1] + 1] = "."
        g[a[2]][a[1]] = "c"; s.cofres[a[1] .. "," .. a[2]] = {contenido = a[3], id = a[4]}
    end
    if esp.isla then
        -- lago alrededor de la entrada del templo
        for yy = 3, 12 do for xx = 8, 17 do
            if g[yy][xx] ~= "F" and g[yy][xx] ~= "E" and not (yy >= 4 and yy <= 9 and xx >= 10 and xx <= 14) then g[yy][xx] = "~" end
        end end
        for yy = 6, 9 do for xx = 7, 9 do g[yy][xx] = "~" end end
    end
    if esp.hoyo then
        local hx, hy = esp.hoyo[1], esp.hoyo[2]
        puntoLibre(hx, hy, 1); g[hy][hx] = "o"; s.cuevas[hx .. "," .. hy] = esp.hoyo[3]
    end
    if esp.cuevaBomba then
        local hx, hy = esp.cuevaBomba[1], esp.cuevaBomba[2]
        for xx = hx - 2, hx + 2 do g[hy - 1][xx] = "#"; g[hy][xx] = "#" end
        puntoLibre(hx, hy + 1, 1)
        local roto = sv.rotos[s.id .. ":" .. hx .. "," .. hy]
        g[hy][hx] = roto and "q" or "Q"
        s.cuevas[hx .. "," .. hy] = esp.cuevaBomba[3]
    end
    if esp.npcs then
        for _, n in ipairs(esp.npcs) do
            if not n[4] or n[4] == era then
                puntoLibre(n[2], n[3], 0)
                s.spawns[#s.spawns + 1] = {clase = "npc", id = n[1], x = n[2], y = n[3]}
            end
        end
    end
    -- barreras de puzzle
    local hayTocon = false
    for lado, l in pairs(lados) do
        if l.gate and l.aqui then
            local a, b = laterales(lado)
            for d = 2, 3 do for v = a, b do local x, y = celda(lado, d, v); limpiar(g, x, y) end end
            for d = 7, 9 do for v = a, b do local x, y = celda(lado, d, v); limpiar(g, x, y) end end
        end
    end
    for lado, l in pairs(lados) do
        if l.gate and l.aqui then
            local gt = l.gate
            local a, b, o1, o2 = laterales(lado)
            local function banda(d1, d2, ch)
                for d = d1, d2 do for v = a, b do local x, y = celda(lado, d, v); g[y][x] = ch end end
            end
            local function abertura(d1, d2, ch)
                for d = d1, d2 do for v = o1, o2 do local x, y = celda(lado, d, v); g[y][x] = ch end end
            end
            local estacional = false
            if gt == "hielo" then banda(4, 6, "~"); estacional = true
            elseif gt == "nieve" then banda(4, 5, "n"); estacional = true
            elseif gt == "enredadera" then banda(4, 5, "#"); abertura(4, 5, "v"); estacional = true
            elseif gt == "hongo" then banda(4, 5, "m"); estacional = true
            elseif gt == "flor" then
                banda(4, 5, "p"); estacional = true
                for _, d in ipairs({3, 6}) do for v = o1 + 1, o2 - 1 do local x, y = celda(lado, d, v); g[y][x] = "f" end end
            elseif gt == "pasado" then banda(4, 5, "A")
            elseif gt == "presente" then banda(4, 6, "~"); abertura(4, 6, "D")
            elseif gt == "derrumbe" then banda(4, 5, "C")
            elseif gt == "gancho" then
                banda(4, 6, "p")
                local l1, l2 = (lado == "E" or lado == "O") and 4 or 6, (lado == "E" or lado == "O") and 11 or 15
                local x, y = celda(lado, 2, l1); g[y][x] = "g"
                x, y = celda(lado, 8, l2); g[y][x] = "g"
            elseif gt == "botas" then banda(4, 5, "p")
            elseif gt == "cristales" then banda(4, 5, "#"); abertura(4, 5, "X")
            elseif gt == "espada" then banda(4, 5, "b")
            end
            if estacional and not esp.tocones then
                hayTocon = true
                local l1, l2 = (lado == "E" or lado == "O") and 3 or 4, (lado == "E" or lado == "O") and 12 or 15
                local x, y = celda(lado, 2, l1); g[y][x] = "S"
                x, y = celda(lado, 8, l2); g[y][x] = "S"
            end
        end
    end
    if esp.tocones then
        for _, t in ipairs(esp.tocones) do puntoLibre(t[1], t[2] + 1, 0); g[t[2]][t[1]] = "S" end
    end
    -- rocas rotas guardadas
    for y = 1, FILAS do for x = 1, COLS do
        if g[y][x] == "B" and sv.rotos[s.id .. ":" .. x .. "," .. y] then g[y][x] = "." end
    end end
    -- enemigos
    local lista = Dt.ENEMIGOS[region]
    if lista and not s.entrada and region ~= "aldea" then
        local n = (era == "pasado") and rng:random(1, 2) or rng:random(2, 4)
        local intentos = 0
        while n > 0 and intentos < 200 do
            intentos = intentos + 1
            local x, y = rng:random(3, COLS - 2), rng:random(3, FILAS - 2)
            if g[y][x] == "." and (x < 7 or x > 14 or y < 5 or y > 10) then
                s.spawns[#s.spawns + 1] = {clase = "enemigo", id = lista[rng:random(1, #lista)], x = x, y = y}
                n = n - 1
            end
        end
    end
    s.musica = (era == "pasado") and "pasado" or Dt.MUSICA[region]
    return s
end

-- ===================================================== mazmorras
local PUERTA_CH = {llave = "L", jefe = "J", cerrojo = "Z", bomba = "W"}
local function celdasPuerta(lado)
    if lado == "N" then return {{10, 1}, {11, 1}} elseif lado == "S" then return {{10, FILAS}, {11, FILAS}}
    elseif lado == "E" then return {{COLS, 7}, {COLS, 8}} else return {{1, 7}, {1, 8}} end
end
Sala.celdasPuerta = celdasPuerta

function Sala.mazmorra(did, key)
    local m = Dt.MAZMORRAS[did]
    local spec = m.salas[key]
    local sv = PA.save
    local s = {tipo = "maz", key = key, maz = did, region = "maz", era = sv.era, cofres = {}, cuevas = {}, spawns = {}, casas = {}, extras = {},
        oscuro = spec.oscuro, cond = spec.cond, jefe = spec.jefe, plantilla = spec[1]}
    s.id = did .. ":" .. key
    s.pal = D.MAZMORRA[did]
    s.estacion = nil
    local g = nueva(".")
    s.g = g
    for x = 1, COLS do g[1][x] = "#"; g[FILAS][x] = "#" end
    for y = 1, FILAS do g[y][1] = "#"; g[y][COLS] = "#" end
    s.puertas = {}
    for lado, p in pairs(m.lados[key] or {}) do
        local abierta = (p.tipo == nil or p.tipo == "salida") or sv.puertas[p.id]
        local ch = abierta and "." or PUERTA_CH[p.tipo]
        for _, c in ipairs(celdasPuerta(lado)) do g[c[2]][c[1]] = ch end
        s.puertas[lado] = {tipo = p.tipo, id = p.id, abierta = abierta and true or false, condAqui = (p.a == key)}
    end
    s.lados = s.puertas
    s.interruptor = sv.interruptores[s.id] or false
    local t = spec[1]
    local cofrePos = {10, 5}
    if t == "entrada" then
        g[4][5] = "r"; g[4][16] = "r"; g[11][5] = "t"; g[11][16] = "t"
        cofrePos = {10, 5}
    elseif t == "pilares" then
        for _, p in ipairs({{5, 5}, {6, 5}, {5, 10}, {6, 10}, {15, 5}, {16, 5}, {15, 10}, {16, 10}}) do g[p[2]][p[1]] = "#" end
        cofrePos = {10, 4}
    elseif t == "vacia" then
        g[3][3] = "r"; g[3][18] = "r"; g[12][3] = "r"; g[12][18] = "r"
        cofrePos = {10, 5}
    elseif t == "ojo" then
        for x = 2, COLS - 1 do g[4][x] = "p"; g[5][x] = "p" end
        g[3][10] = "x"
        cofrePos = {15, 10}
    elseif t == "agua" then
        for y = 5, 10 do for x = 6, 15 do g[y][x] = "~" end end
        g[7][10] = "x"
    elseif t == "foso_gancho" then
        for y = 6, 9 do for x = 2, COLS - 1 do g[y][x] = "p" end end
        g[4][8] = "g"; g[11][13] = "g"
    elseif t == "foso_salto" then
        for y = 7, 8 do for x = 2, COLS - 1 do g[y][x] = "p" end end
    elseif t == "foso_salto_v" then
        for y = 2, FILAS - 1 do g[y][11] = "p"; g[y][12] = "p" end
        cofrePos = {16, 7}
    elseif t == "oscuro" then
        g[3][5] = "t"; g[3][16] = "t"
        cofrePos = {10, 4}
    elseif t == "puente" then
        for y = 6, 8 do for x = 2, COLS - 1 do g[y][x] = (x == 10 or x == 11) and "=" or "p" end end
        g[4][14] = "x"
    elseif t == "jefe" then
        local ch = (spec.jefe == "sombra") and "t" or "#"
        for _, p in ipairs({{4, 4}, {17, 4}, {4, 11}, {17, 11}}) do g[p[2]][p[1]] = ch end
    end
    -- antorchas: encendidas salvo en cuartos con condicion
    s.antorchas = {}
    for y = 1, FILAS do for x = 1, COLS do
        if g[y][x] == "t" then
            local enc = true
            if spec.cond == "antorchas" or spec.jefe == "sombra" then enc = false end
            if spec.cond == "antorchas" and s.puertas then
                for _, p in pairs(s.puertas) do if p.tipo == "cerrojo" and p.condAqui and p.abierta then enc = true end end
            end
            s.antorchas[x .. "," .. y] = enc
        end
    end end
    if spec.cofre then
        local id = s.id
        g[cofrePos[2]][cofrePos[1]] = "c"
        s.cofres[cofrePos[1] .. "," .. cofrePos[2]] = {contenido = spec.cofre, id = id}
    end
    if spec.jefe and sv.jefes[did] then g[10][10] = "z"; s.salidaJefe = true end
    -- enemigos
    local rng = love.math.newRandomGenerator(hashSemilla(s.id, love.timer.getTime() * 1000 % 997))
    if not (spec.jefe) then
        for _, e in ipairs(spec[2]) do
            for _ = 1, 60 do
                local x, y = rng:random(3, COLS - 2), rng:random(3, FILAS - 3)
                if g[y][x] == "." and (math.abs(x - 10.5) > 2 or y < 10) then
                    s.spawns[#s.spawns + 1] = {clase = "enemigo", id = e, x = x, y = y}
                    break
                end
            end
        end
    elseif not sv.jefes[did] then
        s.spawns[#s.spawns + 1] = {clase = "jefe", id = spec.jefe, x = 10.5, y = 6}
    end
    s.musica = spec.jefe and (sv.jefes[did] and m.musica or (spec.jefe == "rey" and "jefefinal" or "jefe")) or m.musica
    return s
end

function Sala.cueva(cid, origen)
    local c = Dt.CUEVAS[cid]
    local s = {tipo = "cueva", key = cid, region = "maz", cofres = {}, cuevas = {}, spawns = {}, casas = {}, extras = {}, origen = origen}
    s.id = "c:" .. cid
    s.era = PA.save.era
    s.pal = D.MAZMORRA.cueva
    local g = nueva(".")
    s.g = g
    for x = 1, COLS do g[1][x] = "#"; g[2][x] = "#"; g[FILAS][x] = "#" end
    for y = 1, FILAS do g[y][1] = "#"; g[y][2] = "#"; g[y][COLS] = "#"; g[y][COLS - 1] = "#" end
    for _, p in ipairs({{4, 4}, {17, 4}, {4, 11}, {17, 11}}) do g[p[2]][p[1]] = "r" end
    g[6][10] = "c"; s.cofres["10,6"] = {contenido = c[1], id = c[2]}
    g[12][10] = "z"
    g[3][8] = "t"; g[3][13] = "t"
    s.antorchas = {["8,3"] = true, ["13,3"] = true}
    s.musica = "cueva"
    return s
end

return Sala
