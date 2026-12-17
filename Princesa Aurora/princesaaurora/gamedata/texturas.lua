-- Texturas hechas en código (estilo consola de 64 bits: 64x64 como máximo, filtro bilineal, repetidas).
-- Todas viven en un solo atlas de 1024x768 (celdas de 128x128; cada textura de 64x64 va repetida 2x2
-- para que el filtro bilineal no "sangre" en los bordes). Son casi neutras: el color lo pone el vértice,
-- así las estaciones siguen funcionando. El suelo mezcla dos texturas (ver T.SEGUNDA) para que no se note la repetición.
-- El atlas se genera una vez y se guarda en la carpeta de guardado (atlas_v3.png) para arrancar rápido.
local T = {}
local floor, sin, cos, pi, abs, min, max, sqrt = math.floor, math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.sqrt
local noise = love.math.noise

local S = 64
T.ANCHO, T.ALTO, T.CELDA, T.TAM = 1024, 768, 128, S
local NOMBRES = {"blanco", "pasto", "tierra", "piedra", "ladrillo", "baldosa", "madera", "corteza",
    "hojas", "arena", "nieve", "hielo", "agua", "tejas", "yeso", "tela",
    "cuero", "pelo", "hierba", "metal", "flores", "roca", "musgo", "tablas",
    "manchas", "trebol", "piedrin", "duna", "rocamusgo", "helecho", "nieve2", "baldosa2",
    "cromo", "quitina", "caparazon", "escarcha", "escamas", "humo", "armadura", "venas",
    "follaje", "agujas", "carrizo", "enredadera", "cara"}
T.NOMBRES = NOMBRES
T.celda = {}
for i, n in ipairs(NOMBRES) do T.celda[n] = {(i - 1) % 8, floor((i - 1) / 8)} end
-- segunda textura que se mezcla en manchas grandes (solo superficies de suelo y roca)
T.SEGUNDA = {pasto = "trebol", tierra = "piedrin", arena = "duna", nieve = "nieve2", baldosa = "baldosa2", musgo = "trebol"}

-- ruido periódico (64x64 se repite sin costura): ruido 4D sobre un toro
local function rp(x, y, f, semilla)
    local a, b = x / S * 2 * pi, y / S * 2 * pi
    local r = f / (2 * pi)
    return noise(cos(a) * r + semilla, sin(a) * r, cos(b) * r, sin(b) * r + semilla * 0.7)
end
local function fbm(x, y, s)
    return rp(x, y, 4, s) * 0.45 + rp(x, y, 8, s + 3) * 0.28 + rp(x, y, 16, s + 7) * 0.17 + rp(x, y, 32, s + 11) * 0.1
end
local function clamp(v) return v < 0 and 0 or (v > 1 and 1 or v) end
local function hash(x, y, s) local v = sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return v - floor(v) end
local function m(a, b) return a % b end
-- celdas de Voronoi periódicas: distancia al centro más cercano y al segundo
local function voronoi(x, y, tam, s)
    local n = S / tam
    local cx, cy = floor(x / tam), floor(y / tam)
    local d1, d2, id = 99, 99, 0
    for i = -1, 1 do for j = -1, 1 do
        local gx, gy = cx + i, cy + j
        local hx, hy = m(gx, n), m(gy, n)
        local px = gx * tam + hash(hx, hy, s) * tam
        local py = gy * tam + hash(hx, hy, s + 1) * tam
        local d = sqrt((x - px) ^ 2 + (y - py) ^ 2)
        if d < d1 then d2 = d1; d1 = d; id = hash(hx, hy, s + 2) elseif d < d2 then d2 = d end
    end end
    return d1, d2, id
end

-- cada generador devuelve r,g,b,a (0..1) para el texel (x,y) de 0..63
local GEN = {}
GEN.blanco = function() return 0.87, 0.87, 0.87, 1 end
GEN.manchas = function(x, y)
    local v = clamp((rp(x, y, 3, 501) * 0.65 + rp(x, y, 6, 503) * 0.35 - 0.5) * 2.2 + 0.5)
    return v, v, v, 1
end
-- pasto: matas de hojitas con base oscura y punta clara, puntitos de tierra
local function pastoBase(x, y, s)
    local n = fbm(x, y, s)
    local col = floor(x / 2)
    local sh = hash(m(col, 32), 0, s + 1) * 7
    local fila = floor((y + sh) / 6)
    local k = ((y + sh) % 6) / 6
    local h = hash(m(col, 32), m(fila, 11), s + 2)
    local v = 0.66 + n * 0.3
    if h > 0.45 then v = v + (0.5 - k) * 0.26 end
    -- matas (sombra entre matas)
    local d1 = voronoi(x, y, 16, s + 5)
    v = v - clamp((d1 - 6) / 8) * 0.1
    local am = rp(x, y, 4, s + 9)
    local r, g, b = v * (0.9 + am * 0.16), v, v * 0.78
    if hash(x, y, s + 3) > 0.985 then r, g, b = 0.62, 0.5, 0.36 end
    return clamp(r), clamp(g), clamp(b), 1
end
GEN.pasto = function(x, y) return pastoBase(x, y, 1) end
GEN.trebol = function(x, y)
    local r, g, b = pastoBase(x, y, 13)
    local d1 = voronoi(x, y, 8, 17)
    if d1 < 2.2 then r, g, b = r * 0.82 + 0.04, g * 0.95 + 0.06, b * 0.8 end
    if hash(x, y, 19) > 0.992 then r, g, b = 1, 0.95, 0.6 end
    return clamp(r * 0.94), clamp(g * 0.96), clamp(b * 0.9), 1
end
-- tierra: grumos, piedritas y grietas
local function tierraBase(x, y, s, piedras)
    local n = fbm(x, y, s)
    local v = 0.64 + n * 0.32
    local d1 = voronoi(x, y, 8, s + 2)
    if d1 < 2.0 * piedras and hash(floor(x / 8), floor(y / 8), s) > 0.4 then
        v = 0.86 - d1 * 0.06
        if d1 > 1.2 * piedras then v = v - 0.12 end
    end
    if abs(rp(x, y, 6, s + 4) - 0.5) < 0.018 then v = v - 0.2 end
    local h = rp(x, y, 3, s + 6)
    return clamp(v * (1.0 + h * 0.06)), clamp(v * 0.93), clamp(v * 0.82), 1
end
GEN.tierra = function(x, y) return tierraBase(x, y, 11, 1) end
GEN.piedrin = function(x, y)
    local r, g, b = tierraBase(x, y, 211, 1.5)
    local hum = clamp((rp(x, y, 4, 215) - 0.55) * 4)
    return r * (1 - hum * 0.2), g * (1 - hum * 0.18), b * (1 - hum * 0.12), 1
end
-- piedra: muro de piedras irregulares con mortero oscuro
GEN.piedra = function(x, y)
    local fila = floor(y / 16)
    local off = (fila % 2) * 12
    local xx = (x + off) % S
    local bx = xx % 16
    local by = y % 16
    local id = hash(floor(xx / 16), fila, 23)
    local ex = min(bx, 15 - bx)
    local ey = min(by, 15 - by)
    local e = min(ex, ey) + (rp(x, y, 16, 24) - 0.5) * 2.5
    local n = fbm(x, y, 21)
    local v
    if e < 1.0 then v = 0.3 + n * 0.12
    else
        v = 0.62 + n * 0.28 + id * 0.12
        if by < 3 and e < 3 then v = v + 0.08 end
        if by > 12 and e < 3 then v = v - 0.1 end
    end
    return clamp(v), clamp(v * 0.99), clamp(v * 0.95), 1
end
-- roca: estratos ondulados, grietas oscuras
local function rocaBase(x, y, s)
    local n = fbm(x, y, s)
    local onda = rp(x, y, 4, s + 2) * 10
    local banda = (y + onda) % 16
    local v = 0.6 + n * 0.3 + sin((y + onda) * 0.39) * 0.06
    if banda < 1.3 then v = v - 0.22 end
    if banda > 1.3 and banda < 3 then v = v + 0.08 end
    if abs(rp(x, y, 8, s + 4) - 0.5) < 0.022 then v = v - 0.25 end
    v = v + (hash(x, y, s) - 0.5) * 0.06
    return v, banda
end
GEN.roca = function(x, y)
    local v = rocaBase(x, y, 31)
    return clamp(v * 1.02), clamp(v), clamp(v * 0.94), 1
end
GEN.rocamusgo = function(x, y)
    local v, banda = rocaBase(x, y, 331)
    local r, g, b = v * 1.02, v, v * 0.94
    -- musgo sobre cada estrato y en manchas
    local mus = clamp((rp(x, y, 6, 335) - 0.42) * 4)
    if banda > 1.3 and banda < 4.5 then mus = max(mus, clamp(1 - (banda - 1.3) / 3.2) * (0.5 + rp(x, y, 16, 337))) end
    mus = clamp(mus)
    local mv = 0.55 + fbm(x, y, 339) * 0.35
    r = r * (1 - mus) + mv * 0.62 * mus
    g = g * (1 - mus) + mv * 0.95 * mus
    b = b * (1 - mus) + mv * 0.45 * mus
    return clamp(r), clamp(g), clamp(b), 1
end
GEN.ladrillo = function(x, y)
    local fila = floor(y / 16)
    local off = (fila % 2) * 16
    local bx = (x + off) % 32
    local by = y % 16
    local junta = (by >= 14) or (bx >= 30)
    local n = fbm(x, y, 41)
    local v = junta and (0.38 + n * 0.1) or (0.68 + n * 0.24 + hash(floor((x + off) / 32), fila, 4) * 0.12)
    if not junta and (by < 2 or bx < 2) then v = v + 0.08 end
    if not junta and abs(rp(x, y, 8, 43) - 0.5) < 0.015 then v = v - 0.18 end
    local suc = clamp((rp(x, y, 4, 45) - 0.5) * 3)
    v = v - suc * 0.1
    return clamp(v), clamp(v * 0.98), clamp(v * 0.95), 1
end
local function baldosaBase(x, y, s, sucio)
    local bx, by = x % 32, y % 32
    local junta = bx >= 30 or by >= 30
    local n = fbm(x, y, s)
    local v = junta and (0.4 + n * 0.1) or (0.7 + n * 0.2 + hash(floor(x / 32), floor(y / 32), s + 6) * 0.1)
    if not junta and (bx < 2 or by < 2) then v = v + 0.08 end
    if abs(rp(x, y, 8, s + 2) - 0.5) < 0.012 then v = v - 0.2 end
    local suc = clamp((rp(x, y, 4, s + 4) - 0.45) * 3) * sucio
    return clamp(v - suc * 0.15), clamp(v - suc * 0.1), clamp(v - suc * 0.16), 1
end
GEN.baldosa = function(x, y) return baldosaBase(x, y, 51, 0.6) end
GEN.baldosa2 = function(x, y)
    local r, g, b = baldosaBase(x, y, 551, 1.2)
    local mus = clamp((rp(x, y, 8, 555) - 0.6) * 5)
    return clamp(r * (1 - mus * 0.3)), clamp(g * (1 - mus * 0.1)), clamp(b * (1 - mus * 0.35)), 1
end
local function vetas(x, y, s, a, tabla)
    return sin((a * 0.18 + rp(x, y, 4, s + tabla) * 7 + tabla * 2.3) * 2.2) * 0.07 + (rp(x, y, 32, s + 5) - 0.5) * 0.06
end
GEN.madera = function(x, y)
    local tabla = floor(x / 16)
    local veta = vetas(x, y, 61, y, tabla)
    local tx = x % 16
    local junta = tx >= 15
    local v = 0.72 + veta + hash(tabla, 0, 7) * 0.12 - (junta and 0.32 or 0)
    if not junta and tx == 0 then v = v + 0.06 end
    local kx, ky = tabla * 16 + 8, (hash(tabla, 3, 9) * S)
    local d = sqrt((x - kx) ^ 2 + ((y - ky) * 0.6) ^ 2)
    if d < 2.5 then v = v - 0.18 + d * 0.04 end
    return clamp(v * 1.05), clamp(v * 0.9), clamp(v * 0.75), 1
end
GEN.tablas = function(x, y)
    local tabla = floor(y / 16)
    local veta = vetas(x, y, 69, x, tabla)
    local junta = y % 16 >= 15
    local v = 0.72 + veta + hash(tabla, 1, 7) * 0.12 - (junta and 0.32 or 0)
    if not junta and ((x + tabla * 22) % S == 0) then v = v - 0.25 end
    if not junta and (x + tabla * 22) % 32 == 4 and y % 16 == 7 then v = 0.35 end
    return clamp(v * 1.05), clamp(v * 0.9), clamp(v * 0.75), 1
end
-- corteza: veta vertical con surcos profundos y placas
GEN.corteza = function(x, y)
    local n = rp(x, y * 0.3, 8, 61)
    local surco = sin(x * 0.59 + n * 5 + rp(x, y, 4, 63) * 3)
    local v = 0.5 + (surco * 0.5 + 0.5) * 0.32 + fbm(x, y, 62) * 0.16
    if surco < -0.75 then v = v - 0.2 end
    if abs(rp(x, y, 4, 65) - 0.5) < 0.015 then v = v - 0.12 end
    return clamp(v * 1.04), clamp(v * 0.92), clamp(v * 0.8), 1
end
GEN.hojas = function(x, y)
    local d1, d2, id = voronoi(x, y, 8, 8)
    local borde = d2 - d1
    local v = 0.5 + clamp(1 - d1 / 6) * 0.32 + (borde < 1.2 and -0.2 or 0) + fbm(x, y, 71) * 0.14 + id * 0.08
    return clamp(v * (0.92 + id * 0.08)), clamp(v), clamp(v * 0.78), 1
end
GEN.musgo = function(x, y)
    local n = fbm(x, y, 75)
    local d1 = voronoi(x, y, 8, 77)
    local v = 0.55 + n * 0.32 + clamp(1 - d1 / 4) * 0.12
    return clamp(v * 0.9), clamp(v), clamp(v * 0.78), 1
end
local function arenaBase(x, y, s, k)
    local ola = sin((y + rp(x, y, 4, s) * 9) * 0.39 * k) * 0.06
    local v = 0.8 + ola + (hash(x, y, s + 1) - 0.5) * 0.12 + fbm(x, y, s + 2) * 0.08
    return clamp(v), clamp(v * 0.96), clamp(v * 0.88), 1
end
GEN.arena = function(x, y) return arenaBase(x, y, 81, 1) end
GEN.duna = function(x, y)
    local r, g, b = arenaBase(x, y, 581, 2)
    if hash(x, y, 583) > 0.99 then r, g, b = 0.6, 0.55, 0.5 end
    return r * 0.96, g * 0.95, b * 0.94, 1
end
GEN.nieve = function(x, y)
    local v = 0.84 + fbm(x, y, 91) * 0.14 + ((hash(x, y, 11) > 0.97) and 0.1 or 0)
    return clamp(v * 0.97), clamp(v * 0.98), clamp(v), 1
end
GEN.nieve2 = function(x, y)
    local v = 0.8 + fbm(x, y, 591) * 0.16
    local d1 = voronoi(x, y, 16, 593)
    v = v - clamp(1 - d1 / 3) * 0.06
    return clamp(v * 0.95), clamp(v * 0.97), clamp(v), 1
end
GEN.hielo = function(x, y)
    local g = abs(rp(x, y, 4, 101) - 0.5) < 0.02 or abs(rp(x, y, 8, 103) - 0.5) < 0.014
    local v = 0.78 + fbm(x, y, 102) * 0.14 + (g and 0.15 or 0)
    return clamp(v * 0.95), clamp(v), clamp(v * 1.05), 1
end
GEN.agua = function(x, y)
    local o = sin((x + rp(x, y, 4, 111) * 12) * 0.196 + y * 0.098) * 0.5 + 0.5
    local v = 0.7 + o * 0.2 + fbm(x, y, 112) * 0.1
    return clamp(v), clamp(v), clamp(v), 1
end
GEN.tejas = function(x, y)
    local fila = floor(y / 16)
    local off = (fila % 2) * 8
    local lx = ((x + off) % 16) - 7.5
    local ly = y % 16
    local curva = ly - (lx * lx) * 0.09
    local v = 0.6 + clamp(curva / 16) * 0.32 + hash(floor((x + off) / 16), fila, 12) * 0.1 + fbm(x, y, 125) * 0.08
    if curva < 1 then v = 0.38 end
    return clamp(v), clamp(v * 0.97), clamp(v * 0.95), 1
end
GEN.yeso = function(x, y)
    local v = 0.82 + fbm(x, y, 121) * 0.14 - ((hash(x, y, 13) > 0.98) and 0.08 or 0)
    if abs(rp(x, y, 8, 123) - 0.5) < 0.01 then v = v - 0.1 end
    return clamp(v), clamp(v * 0.98), clamp(v * 0.94), 1
end
GEN.tela = function(x, y)
    local t = ((x + y) % 2 == 0) and 0.05 or -0.03
    local v = 0.8 + t + fbm(x, y, 131) * 0.1 + ((x % 8 == 0) and -0.03 or 0)
    return clamp(v), clamp(v), clamp(v), 1
end
GEN.cuero = function(x, y)
    local v = 0.72 + fbm(x, y, 141) * 0.24 + ((hash(x, y, 14) > 0.9) and -0.08 or 0)
    return clamp(v), clamp(v * 0.97), clamp(v * 0.93), 1
end
GEN.pelo = function(x, y)
    local mm = sin(x * 0.687 + rp(x, y, 4, 151) * 7) * 0.5 + 0.5
    local v = 0.58 + mm * 0.36 + fbm(x, y, 152) * 0.08
    return clamp(v), clamp(v), clamp(v), 1
end
GEN.metal = function(x, y)
    local v = 0.74 + rp(x, y, 16, 161) * 0.18 + ((y % 32 == 0) and 0.15 or 0) + (hash(x, y, 163) - 0.5) * 0.04
    return clamp(v), clamp(v), clamp(v * 1.03), 1
end
-- sprites con transparencia (no se repiten): matas de hierba, florecitas, helecho
GEN.hierba = function(x, y)
    local yy = S - 1 - y
    local a, v = 0, 0
    for k = 0, 10 do
        local bx = 4 + k * 5.6 + sin(k * 3.1) * 2
        local alto = 26 + hash(k, 0, 15) * 34
        local inc = (k - 5) * 0.1 + (hash(k, 2, 15) - 0.5) * 0.3
        local cx = bx + inc * yy + (yy / alto) ^ 2 * inc * 8
        local w = 2.2 * (1 - yy / alto)
        if yy < alto and abs(x - cx) < w + 0.4 then a = 1; v = 0.5 + yy / alto * 0.5 - (x < cx and 0.08 or 0) end
    end
    return clamp(v * 0.95), clamp(v), clamp(v * 0.72), a
end
GEN.flores = function(x, y)
    local yy = S - 1 - y
    local a, r, g, b = 0, 0.6, 0.85, 0.45
    for k = 0, 4 do
        local bx = 7 + k * 12
        local top = 24 + hash(k, 1, 16) * 28
        if yy < top and abs(x - bx - (yy - top) * 0.05) < 1.3 then a = 1; r, g, b = 0.42, 0.72, 0.32 end
        if yy < top * 0.5 and yy > top * 0.2 and abs(x - bx - 3 - (yy - top * 0.3) * 0.4) < 1.5 then a = 1; r, g, b = 0.5, 0.8, 0.38 end
        local dx, dy = x - bx, yy - top
        local d = dx * dx + dy * dy
        if d < 26 then
            a = 1
            local cc = ({{1, 0.5, 0.7}, {1, 0.95, 0.4}, {1, 1, 1}, {0.7, 0.7, 1}, {1, 0.55, 0.3}})[k + 1]
            local p = 0.85 + 0.15 * cos(math.atan2(dy, dx) * 5)
            r, g, b = cc[1] * p, cc[2] * p, cc[3] * p
            if d < 6 then r, g, b = 1, 0.88, 0.3 end
        end
    end
    return r, g, b, a
end
GEN.helecho = function(x, y)
    local yy = S - 1 - y
    local a, v = 0, 0
    for k = 0, 2 do
        local bx = 14 + k * 18
        local inc = (k - 1) * 0.35
        local cx = bx + inc * yy
        local alto = 50 + k % 2 * 10
        if yy < alto then
            if abs(x - cx) < 1 then a = 1; v = 0.5 end
            -- hojitas a los lados del tallo
            local f = yy % 5
            local largo = 9 * (1 - yy / alto) + 1
            local dx = x - cx
            if abs(dx) < largo and abs(f - 2 - abs(dx) * 0.35) < 1.1 then a = 1; v = 0.6 + (1 - abs(dx) / largo) * 0.35 end
        end
    end
    return clamp(v * 0.85), clamp(v), clamp(v * 0.7), a
end

-- ---------------- texturas de jefes: sombreado pintado en la textura (bordes oscuros, centros claros)
-- cromo: "cielo" que se refleja en el metal (mapa de esfera)
GEN.cromo = function(x, y)
    local u, v = x / (S - 1) * 2 - 1, y / (S - 1) * 2 - 1
    local r2 = u * u + v * v
    local k = -v
    local r, g, b
    if k > 0.05 then r, g, b = 0.75 + k * 0.25, 0.85 + k * 0.15, 1
    elseif k > -0.08 then r, g, b = 1, 1, 0.95
    else r, g, b = 0.35 + k * 0.2, 0.32 + k * 0.2, 0.3 + k * 0.15 end
    local brillo = max(0, 1 - sqrt((u + 0.35) ^ 2 + (v + 0.4) ^ 2) / 0.25)
    r, g, b = r + brillo, g + brillo, b + brillo
    if r2 > 0.95 then r, g, b = r * 0.6, g * 0.6, b * 0.6 end
    return clamp(r), clamp(g), clamp(b), 1
end
-- placas de quitina con borde claro y centro moteado
GEN.quitina = function(x, y)
    local d1, d2, id = voronoi(x, y, 16, 601)
    local borde = d2 - d1
    local v = 0.55 + clamp(1 - d1 / 10) * 0.25 + fbm(x, y, 603) * 0.15
    if borde < 1.5 then v = 0.3 elseif borde < 3 then v = v + 0.22 end
    if hash(x, y, 605) > 0.97 then v = v - 0.12 end
    return clamp(v * (0.95 + id * 0.1)), clamp(v * 0.95), clamp(v), 1
end
-- caparazon de cangrejo: moteado organico y poros
GEN.caparazon = function(x, y)
    local n = fbm(x, y, 611)
    local d1 = voronoi(x, y, 8, 613)
    local v = 0.62 + n * 0.3
    if d1 < 1.4 then v = v - 0.22 elseif d1 < 2.4 then v = v + 0.1 end
    local mot = clamp((rp(x, y, 8, 615) - 0.55) * 4)
    return clamp(v + mot * 0.12), clamp(v - mot * 0.05), clamp(v * 0.92 - mot * 0.08), 1
end
-- hielo con grietas profundas para el golem
GEN.escarcha = function(x, y)
    local d1, d2 = voronoi(x, y, 16, 621)
    local v = 0.7 + fbm(x, y, 623) * 0.2 + clamp(1 - d1 / 12) * 0.12
    if d2 - d1 < 1.2 then v = v - 0.3 end
    if abs(rp(x, y, 8, 625) - 0.5) < 0.012 then v = v + 0.2 end
    return clamp(v * 0.92), clamp(v * 0.98), clamp(v * 1.08), 1
end
-- escamas: medias lunas con brillo arriba y sombra abajo
GEN.escamas = function(x, y)
    local fila = floor(y / 8)
    local off = (fila % 2) * 4
    local lx = ((x + off) % 8) - 4
    local ly = y % 8
    local d = sqrt(lx * lx + (ly - 1) * (ly - 1))
    local v = 0.5 + clamp(1 - d / 6) * 0.35 + fbm(x, y, 631) * 0.1
    if d > 5.2 then v = 0.32 end
    if ly < 2 and d < 4 then v = v + 0.1 end
    return clamp(v), clamp(v * 0.96), clamp(v * 0.88), 1
end
-- humo / tela de sombra: jirones que se repiten
GEN.humo = function(x, y)
    local n = rp(x, y * 0.5, 4, 641) * 0.6 + rp(x, y, 16, 643) * 0.4
    local v = 0.45 + sin((x + n * 30) * 0.196) * 0.18 + n * 0.3
    return clamp(v), clamp(v * 0.95), clamp(v * 1.05), 1
end
-- armadura gastada: placas, remaches y rayones
GEN.armadura = function(x, y)
    local by = y % 32
    local bx = x % 32
    local v = 0.66 + fbm(x, y, 651) * 0.16
    if by < 2 or bx < 2 then v = 0.36 elseif by < 4 or bx < 4 then v = v + 0.16 end
    if by > 28 then v = v - 0.12 end
    local rx, ry = (bx - 6), (by - 6)
    if rx * rx + ry * ry < 4 then v = 0.92 - (rx + ry) * 0.05 end
    if abs(rp(x, y, 16, 653) - 0.5) < 0.008 then v = v + 0.2 end
    return clamp(v), clamp(v), clamp(v * 1.04), 1
end
-- venas organicas (saco de cristal)
GEN.venas = function(x, y)
    local a = abs(rp(x, y, 4, 661) - 0.5)
    local b = abs(rp(x, y, 8, 663) - 0.5)
    local v = 0.75 + fbm(x, y, 665) * 0.15
    if a < 0.03 then v = v - 0.35 elseif b < 0.02 then v = v - 0.2 end
    return clamp(v), clamp(v * 0.92), clamp(v), 1
end

-- tarjetas de hojas con huecos (se recortan en el shader): copas de arbol con silueta de hojas
GEN.follaje = function(x, y)
    local dx, dy = (x - 31.5) / 31.5, (y - 31.5) / 31.5
    local r = sqrt(dx * dx + dy * dy)
    local d1, d2, id = voronoi(x, y, 6, 701)
    local hoja = (d2 - d1) > 0.9 and d1 < 3.2
    local borde = 0.78 + (rp(x, y, 6, 703) - 0.5) * 0.5
    local a = (hoja and r < borde) and 1 or 0
    if r < borde * 0.55 then a = 1 end
    local v = 0.48 + clamp(1 - d1 / 3.2) * 0.32 + id * 0.12 - r * 0.18
    return clamp(v * (0.9 + id * 0.12)), clamp(v), clamp(v * 0.72), a
end
GEN.agujas = function(x, y)
    local yy = y
    local a, v = 0, 0
    local mitad = abs(x - 31.5)
    local ancho = 30 * (yy / 63)
    if mitad < ancho then
        local f = (x + yy * 0.6) % 4
        local g = (x - yy * 0.6) % 4
        if f < 1.4 or g < 1.4 or mitad < 1.5 then a = 1; v = 0.5 + (1 - mitad / max(1, ancho)) * 0.35 + hash(x, y, 711) * 0.1 end
    end
    return clamp(v * 0.85), clamp(v), clamp(v * 0.8), a
end
GEN.carrizo = function(x, y)
    local yy = S - 1 - y
    local a, r, g, b = 0, 0, 0, 0
    for k = 0, 6 do
        local bx = 5 + k * 9 + sin(k * 2.3) * 3
        local alto = 40 + hash(k, 0, 721) * 22
        local cx = bx + (yy / alto) ^ 2 * (k - 3) * 2
        if yy < alto and abs(x - cx) < 1.1 then a = 1; local v = 0.55 + yy / alto * 0.35; r, g, b = v * 0.8, v, v * 0.6 end
        if yy > alto - 12 and yy < alto - 2 and abs(x - cx) < 2.2 and k % 2 == 0 then a = 1; r, g, b = 0.5, 0.36, 0.22 end
    end
    return clamp(r), clamp(g), clamp(b), a
end
GEN.enredadera = function(x, y)
    local a, v = 0, 0
    for k = 0, 3 do
        local cx = 8 + k * 16 + sin(y * 0.2 + k) * 3
        if abs(x - cx) < 1 then a = 1; v = 0.5 end
        local f = (y + k * 5) % 10
        if f < 5 and abs(x - cx - ((k % 2) * 2 - 1) * 3) < 2.6 - f * 0.4 then a = 1; v = 0.65 + hash(x, y, 731) * 0.2 end
    end
    return clamp(v * 0.85), clamp(v), clamp(v * 0.7), a
end
-- cara pintada (64x64): ojos grandes con brillo, cejas, nariz y boca (se usa en Maximo, Aurora y la gente)
GEN.cara = function(x, y)
    local r, g, b = 0.87, 0.87, 0.87
    for lado = -1, 1, 2 do
        local ex, ey = 32 + lado * 12, 30
        local dx, dy = (x - ex) / 6.5, (y - ey) / 8.5
        local d = dx * dx + dy * dy
        if d < 1 then
            r, g, b = 1, 1, 1
            local ix, iy = (x - ex - lado * 0.5) / 4.8, (y - ey - 1) / 6.2
            local di = ix * ix + iy * iy
            if di < 1 then r, g, b = 0.25, 0.45, 0.75; if di > 0.6 then r, g, b = 0.12, 0.24, 0.45 end end
            local px, py = (x - ex - lado * 0.5) / 2.4, (y - ey - 1) / 3.4
            if px * px + py * py < 1 then r, g, b = 0.05, 0.05, 0.1 end
            if (x - ex + 1.5) ^ 2 + (y - ey + 3) ^ 2 < 3.2 then r, g, b = 1, 1, 1 end
            if dy < -0.62 then r, g, b = 0.1, 0.08, 0.1 end
        end
        -- ceja
        local by = 17 - (x - ex) * lado * 0.12
        if abs(y - by) < 1.4 and abs(x - ex) < 7 then r, g, b = 0.35, 0.2, 0.12 end
    end
    -- nariz
    if (x - 32) ^ 2 / 9 + (y - 42) ^ 2 / 4 < 1 then r, g, b = 0.78, 0.7, 0.68 end
    -- boca sonriente
    local my = 50 + ((x - 32) / 9) ^ 2 * -3
    if abs(x - 32) < 8 and abs(y - my) < 1.3 then r, g, b = 0.55, 0.2, 0.2 end
    -- mejillas
    for lado = -1, 1, 2 do if (x - 32 - lado * 18) ^ 2 + (y - 45) ^ 2 < 14 then r, g, b = r * 1.0, g * 0.82, b * 0.82 end end
    return r, g, b, 1
end

local ARCHIVO = "atlas_v5.png"
local function generar()
    local id = love.image.newImageData(T.ANCHO, T.ALTO)
    local C = T.CELDA
    local H = S / 2
    for i, n in ipairs(NOMBRES) do
        local cx, cy = (i - 1) % 8 * C, floor((i - 1) / 8) * C
        local f = GEN[n] or GEN.blanco
        for y = 0, S - 1 do
            for x = 0, S - 1 do
                local r, g, b, a = f((x + H) % S, (y + H) % S)
                for oy = 0, 1 do for ox = 0, 1 do
                    -- el texel (x,y) de la celda muestra el (x-32, y-32) de la textura: el centro de la celda empieza en 0
                    id:setPixel(cx + ox * S + x, cy + oy * S + y, r, g, b, a)
                end end
            end
        end
    end
    return id
end
T.generar = generar

function T.crear()
    local id
    pcall(function()
        if love.filesystem.getInfo(ARCHIVO) then
            local d = love.image.newImageData(ARCHIVO)
            if d:getWidth() == T.ANCHO and d:getHeight() == T.ALTO then id = d end
        end
    end)
    if not id then
        id = generar()
        pcall(function() id:encode("png", ARCHIVO) end)
    end
    local img = love.graphics.newImage(id)
    img:setFilter("linear", "linear")
    T.imagen, T.datos = img, id
    return img
end

return T
