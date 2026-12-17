-- Convierte la rejilla de una sala en una malla 3D con texturas (estilo consola de 64 bits):
-- terreno con lomas suaves (normales por vertice), caminos de tierra, arboles, cercas, casas
-- y un anillo de cerros lejanos perdiendose en la neblina.
local W3 = {}
local G = require("g3d")
local D = require("dibujo3d")
local Sala = require("sala")
local Mo = require("modelos")
local H = D.hex
local sin, cos, pi, floor, min, max, abs, sqrt = math.sin, math.cos, math.pi, math.floor, math.min, math.max, math.abs, math.sqrt
local noise = love.math.noise
local COLS, FILAS = 20, 14

local function mez(a, b, t) return D.mezcla(a, b, t) end
local function osc(c, k) return {c[1] * k, c[2] * k, c[3] * k, c[4] or 1} end
local function suave(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end

-- altura de la superficie de cada baldosa (para el juego)
local function nivel(s, x, y)
    if x < 1 or x > COLS or y < 1 or y > FILAS then return 0 end
    local t = Sala.tipo(s, x, y)
    local c = s.g[y][x]
    if t == "agua" then return -0.32 end
    if t == "hielo" then return -0.06 end
    if t == "foso" then return -2.5 end
    if c == "l" then return -0.12 end
    return 0
end
W3.nivel = nivel

-- textura del suelo segun region y estacion
local function texSuelo(s)
    if s.tipo ~= "mundo" then return "baldosa", 2 end
    if s.estacion == "invierno" then return "nieve", 2 end
    if s.region == "desierto" then return "arena", 2 end
    if s.region == "castillo" then return "piedra", 2 end
    return "pasto", 1.2
end

-- ===================================================== cerros fuera de la sala
local function crearAltura(s)
    local lados = s.lados or {}
    local semilla = (s.sx or 0) * 3.7 + (s.sy or 0) * 5.3
    local montes = (s.region == "montana" or s.region == "castillo") and 1.5 or 1
    return function(x, z)
        local dx = max(0, -x, x - COLS)
        local dz = max(0, -z, z - FILAS)
        local d = sqrt(dx * dx + dz * dz)
        if d <= 0 then return 0 end
        -- los caminos de salida quedan llanos
        local f = 1
        if z < 0 and lados.N then f = min(f, suave((abs(x - 10) - 1.6) / 3)) end
        if z > FILAS and lados.S then f = min(f, suave((abs(x - 10) - 1.6) / 3)) end
        if x < 0 and lados.O then f = min(f, suave((abs(z - 7) - 1.6) / 3)) end
        if x > COLS and lados.E then f = min(f, suave((abs(z - 7) - 1.6) / 3)) end
        local n = noise(x * 0.13 + semilla, z * 0.13)
        local h = (d * 0.2 + d * d * 0.022) * (0.5 + n * 1.0) * montes
        return h * max(f, suave(d / 9 - 0.4) * 0.6)
    end
end
W3.crearAltura = crearAltura

-- ===================================================== piezas con textura
local function matas(b, x, y, z, col, tam, tex)
    -- dos planos cruzados con hierba (textura con transparencia)
    b:textura(tex or "hierba")
    local w, h = 0.32 * tam, 0.34 * tam
    for k = 0, 1 do
        local a = k * pi / 2 + x * 1.3
        local cx, cz = cos(a) * w, sin(a) * w
        local p1 = {x - cx, y, z - cz, 0, 1, 0, col, 0.01, 0.99}
        local p2 = {x + cx, y, z + cz, 0, 1, 0, col, 0.99, 0.99}
        local p3 = {x + cx, y + h, z + cz, 0, 1, 0, col, 0.99, 0.01}
        local p4 = {x - cx, y + h, z - cz, 0, 1, 0, col, 0.01, 0.01}
        b:triS(p1, p2, p3); b:triS(p1, p3, p4)
    end
    b:textura(nil)
end

local function cerca(b, x0, z0, x1, z1, y0fn)
    -- cerca de madera: postes y dos travesanos
    b:textura("madera", 0.6)
    local col = H("b08458")
    local dx, dz = x1 - x0, z1 - z0
    local L = sqrt(dx * dx + dz * dz)
    local n = max(1, floor(L / 1.2 + 0.5))
    local ux, uz = dx / L, dz / L
    for i = 0, n do
        local px, pz = x0 + dx * i / n, z0 + dz * i / n
        local y = y0fn(px, pz)
        b:tubo(px, y - 0.1, pz, 0.07, px, y + 0.72, pz, 0.06, col, 4, {tapa1 = true, giro = pi / 4})
    end
    for i = 0, n - 1 do
        local ax, az = x0 + dx * i / n, z0 + dz * i / n
        local bx, bz = x0 + dx * (i + 1) / n, z0 + dz * (i + 1) / n
        local ya, yb = y0fn(ax, az), y0fn(bx, bz)
        for _, hh in ipairs({0.3, 0.58}) do
            b:tubo(ax, ya + hh, az, 0.04, bx, yb + hh, bz, 0.04, osc(col, 0.95), 4, {kz = 0.6})
        end
    end
    b:textura(nil)
end

-- tarjeta con textura recortada (doble cara); alfa 0.76 = se mece con el viento
local function tarjeta(b, x, y, z, w, h, yaw, incl, col, tex, alfa, abajo)
    b:textura(tex)
    local cx, cz = cos(yaw) * w / 2, sin(yaw) * w / 2
    local hx, hz = -sin(yaw) * incl * h, cos(yaw) * incl * h
    local a = alfa or 1
    local c1 = {col[1], col[2], col[3], a}
    local c0 = abajo and {col[1] * abajo, col[2] * abajo, col[3] * abajo, a} or c1
    local nx, nz = -sin(yaw) * 0.4, cos(yaw) * 0.4
    local p1 = {x - cx, y, z - cz, nx, 0.9, nz, c0, 0.01, 0.99}
    local p2 = {x + cx, y, z + cz, nx, 0.9, nz, c0, 0.99, 0.99}
    local p3 = {x + cx + hx, y + h, z + cz + hz, nx, 0.9, nz, c1, 0.99, 0.01}
    local p4 = {x - cx + hx, y + h, z - cz + hz, nx, 0.9, nz, c1, 0.01, 0.01}
    b:triS(p1, p2, p3); b:triS(p1, p3, p4)
    b:textura(nil)
end
W3.tarjeta = tarjeta

-- planta farolillo (diseño propio): tallo curvo con un bulbo que brilla de noche y de día
local function farolillo(b, s, x, y0, z, r)
    local alto = 0.9 + r * 0.7
    local tal = H("3a7a4a")
    b:textura("musgo", 0.3)
    b:tubo(x, y0, z, 0.035, x + 0.08, y0 + alto * 0.6, z, 0.028, tal, 4)
    b:tubo(x + 0.08, y0 + alto * 0.6, z, 0.028, x + 0.2, y0 + alto, z + 0.05, 0.02, tal, 4)
    b:tubo(x + 0.2, y0 + alto, z + 0.05, 0.02, x + 0.3, y0 + alto - 0.12, z + 0.08, 0.015, tal, 4)
    b:textura(nil)
    for k = -1, 1, 2 do
        b:triS({x, y0 + 0.25, z, 0, 1, 0, tal}, {x + k * 0.35, y0 + 0.42, z + 0.1, 0, 1, 0, H("5aa05a")}, {x + k * 0.2, y0 + 0.15, z + 0.2, 0, 1, 0, tal})
    end
    local col = ({H("9ae8ff"), H("d8a8ff"), H("ffe08a")})[floor(r * 3) + 1] or H("9ae8ff")
    b:elipsoide(x + 0.3, y0 + alto - 0.24, z + 0.08, 0.1, 0.14, 0.1, {col[1], col[2], col[3], G.A_EMISIVO}, 6, 4)
    s.brillos = s.brillos or {}
    s.brillos[#s.brillos + 1] = {x + 0.3, y0 + alto - 0.24, z + 0.08, 0.55, col}
end
local function helechos(b, x, y, z, col, tam)
    for k = 0, 2 do tarjeta(b, x, y, z, 0.7 * tam, 0.55 * tam, k * 2.1 + x, 0.35, col, "helecho", G.A_MECE, 0.7) end
end
local function tronco(b, x, y, z, ang, col)
    b:textura("corteza", 0.4)
    local dx, dz = cos(ang) * 0.8, sin(ang) * 0.8
    b:tubo(x - dx, y + 0.16, z - dz, 0.17, x + dx, y + 0.15, z + dz, 0.15, col, 7, {tapa0 = true, tapa1 = true})
    b:textura("musgo", 0.4)
    b:elipsoide(x, y + 0.27, z, 0.4, 0.06, 0.2, H("4a8a3a"), 5, 2, {lat0 = 0})
    b:textura(nil)
end
local function hongoGrande(b, x, y, z, r)
    local c = (r > 0.5) and H("e87a3a") or H("c8a0e0")
    b:textura("tela", 0.2)
    b:tubo(x, y, z, 0.06, x, y + 0.3, z, 0.05, H("f0e8d0"), 5)
    b:textura(nil)
    b:elipsoide(x, y + 0.3, z, 0.18, 0.11, 0.18, c, 7, 3, {lat0 = 0, tapa = true})
end

local function arbol(b, s, x, z, r, tipo, est, simple, y0)
    local p = s.pal
    y0 = y0 or 0
    if tipo == "pino" then
        b:textura("corteza", 0.5)
        b:tubo(x, y0 - 0.1, z, 0.12, x, y0 + 0.5, z, 0.09, p.tronco, 5)
        local v = (est == "invierno") and H("3f6f60") or H("2f6a3a")
        if p.pasado then v = mez(v, H("c8a070"), 0.25) end
        b:textura("hojas", 0.7)
        local pisos = simple and 2 or 3
        for i = 0, pisos - 1 do
            local yb = y0 + 0.35 + i * 0.55
            local rr = 0.62 - i * 0.15
            b:torno({{yb, 0.05}, {yb + 0.02, rr}, {yb + 0.85 - i * 0.1, 0}}, osc(v, 1 - i * 0.04), simple and 6 or 7, {x = x, z = z, giro = r * 3, ondas = 0.12, k = 5, ku = 3})
            if est == "invierno" and not simple then
                b:textura("nieve", 1)
                b:torno({{yb + 0.4, rr * 0.55}, {yb + 0.85 - i * 0.1, 0}}, H("f4f8ff"), 6, {x = x, z = z, giro = r * 3})
                b:textura("hojas", 0.7)
            end
        end
    elseif tipo == "palmera" then
        b:textura("corteza", 0.4)
        local tx, tz = x + 0.25, z + 0.1
        b:tubo(x, y0 - 0.1, z, 0.1, x + 0.12, y0 + 0.8, z + 0.05, 0.08, p.tronco, 5)
        b:tubo(x + 0.12, y0 + 0.8, z + 0.05, 0.08, tx, y0 + 1.45, tz, 0.06, p.tronco, 5)
        local h = p.pasado and mez(H("3f9a3a"), H("c8a070"), 0.25) or H("3f9a3a")
        b:textura("hojas", 0.5)
        for i = 0, 5 do
            local a = i / 6 * 2 * pi + r
            local mx, mz = tx + cos(a) * 0.5, tz + sin(a) * 0.5
            local ex, ez = tx + cos(a) * 1.0, tz + sin(a) * 1.0
            local px, pz = -sin(a) * 0.17, cos(a) * 0.17
            b:triS({tx, y0 + 1.5, tz, 0, 1, 0, h}, {mx + px, y0 + 1.42, mz + pz, 0, 1, 0, h}, {mx - px, y0 + 1.42, mz - pz, 0, 1, 0, h})
            b:triS({mx + px, y0 + 1.42, mz + pz, 0, 1, 0, h}, {ex, y0 + 1.0, ez, 0.3, 0.8, 0, osc(h, 0.85)}, {mx - px, y0 + 1.42, mz - pz, 0, 1, 0, h})
        end
        b:textura(nil)
        b:elipsoide(tx, y0 + 1.4, tz, 0.11, 0.1, 0.11, H("6a4a2a"), 5, 3)
    elseif tipo == "cactus" then
        local c = p.pasado and mez(H("4f9a46"), H("c8a070"), 0.25) or H("4f9a46")
        b:textura("musgo", 0.6)
        b:tubo(x, y0 - 0.1, z, 0.16, x, y0 + 1.05, z, 0.15, c, 7, {tapa1 = true})
        b:elipsoide(x, y0 + 1.05, z, 0.15, 0.1, 0.15, c, 7, 3, {lat0 = 0})
        b:tubo(x - 0.1, y0 + 0.5, z, 0.09, x - 0.38, y0 + 0.55, z, 0.09, c, 6)
        b:tubo(x - 0.38, y0 + 0.5, z, 0.09, x - 0.38, y0 + 0.88, z, 0.08, c, 6, {tapa1 = true})
        b:tubo(x + 0.1, y0 + 0.36, z, 0.08, x + 0.34, y0 + 0.4, z, 0.08, c, 6)
        b:tubo(x + 0.34, y0 + 0.36, z, 0.08, x + 0.34, y0 + 0.72, z, 0.07, c, 6, {tapa1 = true})
    elseif tipo == "muerto" then
        local c = H("4a3a4a")
        b:textura("corteza", 0.4)
        b:tubo(x, y0 - 0.1, z, 0.12, x, y0 + 1.1, z, 0.05, c, 5)
        b:tubo(x, y0 + 0.65, z, 0.05, x - 0.45, y0 + 0.95, z, 0.02, c, 4)
        b:tubo(x, y0 + 0.8, z, 0.04, x + 0.4, y0 + 1.05, z + 0.1, 0.02, c, 4)
        b:tubo(x, y0 + 0.75, z, 0.04, x + 0.05, y0 + 1.0, z + 0.38, 0.02, c, 4)
    elseif tipo == "brote" then
        b:textura("corteza", 0.3)
        b:tubo(x, y0, z, 0.04, x, y0 + 0.3, z, 0.03, p.tronco, 4)
        b:textura("hojas", 0.4)
        b:elipsoide(x, y0 + 0.4, z, 0.18, 0.14, 0.18, p.hoja, 6, 4)
    else
        -- tronco con corteza y una copa hecha de tarjetas de hojas sobre un nucleo oscuro
        b:textura("corteza", 0.5)
        b:tubo(x, y0 - 0.1, z, 0.17, x, y0 + 0.8, z, 0.11, osc(p.tronco, 0.75), 6)
        b:tubo(x, y0 + 0.55, z, 0.07, x + 0.3, y0 + 0.95, z + 0.06, 0.035, p.tronco, 4)
        if not simple then b:tubo(x, y0 + 0.65, z, 0.06, x - 0.22, y0 + 1.0, z - 0.1, 0.03, p.tronco, 4) end
        -- variacion de color por arbol
        local v = 0.88 + r * 0.24
        local hoja = {p.hoja[1] * v, p.hoja[2] * (0.94 + r * 0.12), p.hoja[3] * v}
        if est == "invierno" then hoja = D.mezcla(hoja, {0.95, 0.97, 1}, 0.55) end
        if est == "otono" then hoja = D.mezcla(hoja, H("e8902a"), 0.5 + r * 0.3) end
        b:textura("hojas", 0.5)
        local cy = y0 + 1.18
        b:elipsoide(x, cy, z, 0.46, 0.4, 0.46, osc(hoja, 0.72), 5, 3)
        local n = simple and 6 or 10
        for i = 0, n - 1 do
            local a = i / n * 2 * pi + r * 4
            local alto = ((i % 3) - 1) * 0.28
            local rr = 0.3 + ((i * 7) % 3) * 0.06
            local px, pz = x + cos(a) * rr, z + sin(a) * rr
            tarjeta(b, px, cy - 0.45 + alto, pz, 0.95, 0.95, a + pi / 2 + (i % 2) * 0.5, 0.25, osc(hoja, 0.95 + (i % 3) * 0.06), "follaje", G.A_MECE, 0.62)
        end
        tarjeta(b, x, cy + 0.05, z, 1.0, 0.7, r * 6, 0.05, osc(hoja, 1.1), "follaje", G.A_MECE, 0.8)
        if est == "primavera" and not simple then
            for i = 0, 4 do local a = i * 1.7 + r * 5; b:octaedro(x + cos(a) * 0.52, y0 + 1.05 + (i % 2) * 0.3, z + sin(a) * 0.52, 0.07, 0.07, p.hoja2) end
        end
    end
    b:textura(nil)
end

-- bloque de roca con la tapa irregular (acantilado)
local function bloqueRoca(b, x0, z0, x1, z1, h, r, colLado, colTapa, texTapa)
    local h1, h2, h3, h4 = h + (r - 0.5) * 0.3, h + (0.5 - r) * 0.25, h + sin(r * 9) * 0.15, h + cos(r * 7) * 0.18
    b:textura("roca", 1.2)
    local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    b:quad(x0, -0.05, z1, x1, -0.05, z1, x1, h3, z1, x0, h4, z1, colLado, cx, h / 2, cz)
    b:quad(x0, -0.05, z0, x1, -0.05, z0, x1, h2, z0, x0, h1, z0, osc(colLado, 0.95), cx, h / 2, cz)
    b:quad(x0, -0.05, z0, x0, -0.05, z1, x0, h4, z1, x0, h1, z0, colLado, cx, h / 2, cz)
    b:quad(x1, -0.05, z0, x1, -0.05, z1, x1, h3, z1, x1, h2, z0, osc(colLado, 0.97), cx, h / 2, cz)
    b:textura(texTapa or "pasto", 1.5)
    b:quad(x0, h1, z0, x1, h2, z0, x1, h3, z1, x0, h4, z1, colTapa, cx, -5, cz)
    b:textura(nil)
end

local CASA = {roja = {H("f0e0c0"), H("c84a3a")}, azul = {H("e8e0d0"), H("3a6ac0")}, verde = {H("f0e8d0"), H("4a9a4a")}, gris = {H("b0a090"), H("5a5a6a")}}

local function fachada(b, d, cx, cz)
    -- cx,cz = centro de la baldosa de entrada; la fachada ocupa 3x2 baldosas detras (norte)
    local fz = cz + 0.5
    if d == "d1" then
        b:textura("corteza", 0.6)
        b:caja(cx - 1.5, 0, fz - 2, cx + 1.5, 2.2, fz - 0.6, H("8e7a5a"))
        b:textura(nil)
        b:caja(cx - 0.55, 0, fz - 0.62, cx + 0.55, 1.4, fz - 0.55, H("1a120a"))
        b:textura("hojas", 0.6)
        b:elipsoide(cx - 1.0, 2.5, fz - 1.3, 0.95, 0.7, 0.85, H("4fa83a"), 8, 4, {ku = 4})
        b:elipsoide(cx + 0.9, 2.6, fz - 1.4, 0.95, 0.7, 0.85, H("3f9a3a"), 8, 4, {ku = 4})
        b:elipsoide(cx, 2.95, fz - 1.5, 0.85, 0.6, 0.75, H("5fb04a"), 8, 4, {ku = 4})
        b:textura("corteza", 0.5)
        for i = -1, 1, 2 do b:tubo(cx + i * 1.3, 0, fz - 0.55, 0.2, cx + i * 1.3, 1.8, fz - 0.55, 0.12, H("6a4a2a"), 6) end
    elseif d == "d2" then
        b:textura("piedra", 1)
        b:caja(cx - 1.4, 0, fz - 2, cx + 1.4, 1.9, fz - 0.6, H("a8c8e0"))
        for i = -1, 1, 2 do b:tubo(cx + i * 0.95, 0, fz - 0.5, 0.17, cx + i * 0.95, 1.9, fz - 0.5, 0.17, H("dfe8f0"), 7) end
        b:textura("tejas", 0.8)
        b:techo(cx - 1.6, fz - 2.1, cx + 1.6, fz - 0.3, 1.9, 2.7, H("6fa0c8"))
        b:textura(nil)
        b:caja(cx - 0.5, 0, fz - 0.62, cx + 0.5, 1.2, fz - 0.55, H("1a2a3a"))
        b:octaedro(cx, 2.3, fz - 0.25, 0.18, 0.22, H("6fe0ff"))
    elseif d == "d3" then
        b:textura("hielo", 1.2)
        b:elipsoide(cx, 0, fz - 1.3, 1.7, 1.8, 1.3, H("b8d2e6"), 9, 4, {lat0 = 0, ku = 4})
        b:textura(nil)
        b:caja(cx - 0.5, 0, fz - 0.5, cx + 0.5, 1.1, fz - 0.15, H("10182a"))
        b:textura("hielo", 0.5)
        for i = -1, 1, 2 do b:tubo(cx + i * 0.3, 1.1, fz - 0.15, 0.1, cx + i * 0.3, 0.75, fz - 0.15, 0, H("e0f6ff"), 5) end
    elseif d == "d4" then
        b:textura("ladrillo", 0.8)
        b:cilindro(cx, 0, fz - 1.4, 2.1, 3.0, 0, 4, H("e0b060"), false, pi / 4)
        b:textura(nil)
        b:caja(cx - 0.45, 0, fz - 0.42, cx + 0.45, 1.1, fz - 0.3, H("2a1a0a"))
        b:octaedro(cx, 1.6, fz - 0.55, 0.15, 0.2, H("ffd84a"))
    elseif d == "d5" then
        b:textura("ladrillo", 0.8)
        b:tubo(cx, 0, fz - 1.2, 0.9, cx, 4.0, fz - 1.2, 0.6, H("e8e8f0"), 10)
        b:tubo(cx, 1.2, fz - 1.2, 0.86, cx, 1.7, fz - 1.2, 0.82, H("d04a4a"), 10)
        b:tubo(cx, 2.8, fz - 1.2, 0.72, cx, 3.3, fz - 1.2, 0.68, H("d04a4a"), 10)
        b:textura(nil)
        b:tubo(cx, 4.0, fz - 1.2, 0.75, cx, 4.5, fz - 1.2, 0.75, H("ffe080"), 10)
        b:textura("tejas", 0.6)
        b:tubo(cx, 4.5, fz - 1.2, 0.85, cx, 5.1, fz - 1.2, 0, H("3a3a4a"), 10)
        b:textura(nil)
        b:caja(cx - 0.35, 0, fz - 0.36, cx + 0.35, 1.0, fz - 0.28, H("1a1a20"))
    elseif d == "d6" then
        b:textura("ladrillo", 1)
        b:caja(cx - 1.6, 0, fz - 2.1, cx + 1.6, 2.4, fz - 0.6, H("6e6480"))
        for i = -1, 1, 2 do
            b:tubo(cx + i * 1.4, 0, fz - 0.8, 0.5, cx + i * 1.4, 3.4, fz - 0.8, 0.5, H("7e7490"), 8)
            b:tubo(cx + i * 1.4, 3.4, fz - 0.8, 0.6, cx + i * 1.4, 4.4, fz - 0.8, 0, H("3a3050"), 8)
        end
        b:textura(nil)
        b:caja(cx - 0.55, 0, fz - 0.62, cx + 0.55, 1.5, fz - 0.55, H("10081a"))
        b:octaedro(cx, 2.0, fz - 0.55, 0.2, 0.25, H("d04aff"))
    end
    b:textura(nil)
end

local function objeto(b, s, x, y, cx, cz, r)
    local c = s.g[y][x]
    local p = s.pal
    local e = s.estacion
    local reg = s.region
    local mundo = (s.tipo == "mundo")
    if c == "#" then
        if mundo then
            local h = 1.2 + r * 0.9
            if x == 1 or x == COLS or y == 1 or y == FILAS then h = h + 0.5 end
            local tapa = (e == "invierno") and H("f4f8ff") or ((reg == "desierto") and H("e8c27a") or p.suelo)
            local tt = (e == "invierno") and "nieve" or ((reg == "desierto") and "arena" or ((reg == "castillo") and "piedra" or "pasto"))
            bloqueRoca(b, cx - 0.5, cz - 0.5, cx + 0.5, cz + 0.5, h, r, p.muroLado, tapa, tt)
        else
            local h = 2.0
            b:textura("ladrillo", 1)
            b:caja(cx - 0.5, 0, cz - 0.5, cx + 0.5, h, cz + 0.5, osc(p.muroLado, 1.25), true)
            b:textura("piedra", 1)
            b:caja(cx - 0.52, h, cz - 0.52, cx + 0.52, h + 0.14, cz + 0.52, p.muro, true)
            b:textura(nil)
            if (x + y) % 3 == 0 then b:caja(cx - 0.3, 0.9, cz - 0.52, cx + 0.3, 1.0, cz + 0.52, p.acento or p.muro, true) end
        end
    elseif c == "T" or c == "A" then
        if c == "A" and s.era == "pasado" then arbol(b, s, cx, cz, r, "brote", e); return end
        local tipo = "redondo"
        if reg == "montana" then tipo = "pino" elseif reg == "costa" then tipo = "palmera"
        elseif reg == "desierto" then tipo = "cactus" elseif reg == "castillo" and s.era ~= "pasado" then tipo = "muerto"
        elseif reg == "maz" then tipo = "pino" end
        if c == "A" and reg == "costa" then tipo = "redondo" end
        local borde = (x == 1 or x == COLS or y == 1 or y == FILAS)
        arbol(b, s, cx + (r - 0.5) * 0.2, cz + (r - 0.5) * 0.2, r, tipo, e, borde)
    elseif c == "Y" then arbol(b, s, cx, cz, r, "brote", e)
    elseif c == "r" then
        if mundo then
            local col = (reg == "desierto") and H("c08a5a") or H("9a9a98")
            b:textura("roca", 0.6)
            b:elipsoide(cx, 0.12, cz, 0.44, 0.42, 0.4, col, 7, 4, {giro = r * 6, ku = 3})
            b:textura(nil)
            if e == "invierno" then b:textura("nieve", 1); b:elipsoide(cx, 0.32, cz, 0.32, 0.2, 0.3, H("f4f8ff"), 6, 2, {lat0 = 0}); b:textura(nil) end
        else
            b:textura("tierra", 0.5)
            b:torno({{0, 0.22}, {0.2, 0.3}, {0.45, 0.3}, {0.5, 0.2}, {0.6, 0.15}, {0.68, 0.17}}, H("c0805a"), 8, {x = cx, z = cz, tapa1 = true})
            b:textura(nil)
        end
    elseif c == "b" then
        local col = (e == "otono") and H("b8803a") or ((e == "invierno") and H("7aa090") or H("3f9a3a"))
        b:textura("hojas", 0.4)
        b:elipsoide(cx, 0.22, cz, 0.45, 0.34, 0.45, col, 7, 4, {ku = 3})
        b:elipsoide(cx + 0.12, 0.45, cz - 0.1, 0.27, 0.22, 0.27, osc(col, 1.08), 6, 3, {ku = 2})
        b:textura(nil)
    elseif c == "B" then
        b:textura("roca", 0.6)
        b:elipsoide(cx, 0.15, cz, 0.48, 0.5, 0.45, H("9a8a7a"), 8, 5, {ku = 3})
        b:textura(nil)
        b:caja(cx - 0.3, 0.25, cz + 0.4, cx + 0.2, 0.32, cz + 0.48, H("2a2020"))
        b:caja(cx - 0.05, 0.2, cz + 0.4, cx + 0.02, 0.55, cz + 0.48, H("2a2020"))
    elseif c == "Q" then
        b:textura("roca", 1)
        b:caja(cx - 0.5, 0, cz - 0.5, cx + 0.5, 1.6, cz + 0.5, p.muroLado, true)
        b:textura(nil)
        b:caja(cx - 0.3, 0.3, cz + 0.5, cx + 0.3, 0.38, cz + 0.53, H("2a2020"))
        b:caja(cx - 0.04, 0.2, cz + 0.5, cx + 0.04, 1.1, cz + 0.53, H("2a2020"))
    elseif c == "q" then
        b:textura("roca", 1)
        b:caja(cx - 0.5, 0, cz - 0.5, cx + 0.5, 1.6, cz - 0.1, p.muroLado, true)
        b:textura(nil)
        b:caja(cx - 0.35, 0, cz - 0.12, cx + 0.35, 0.9, cz - 0.08, H("100808"))
    elseif c == "n" then
        if e == "invierno" then
            b:textura("nieve", 1)
            b:elipsoide(cx, 0, cz, 0.55, 0.55, 0.55, H("f4f8ff"), 8, 3, {lat0 = 0})
            b:elipsoide(cx + 0.15, 0.3, cz - 0.1, 0.3, 0.3, 0.3, H("ffffff"), 6, 3, {lat0 = 0})
            b:textura(nil)
        end
    elseif c == "v" then
        if e == "verano" then
            b:textura("hojas", 0.5)
            b:caja(cx - 0.5, 0, cz - 0.5, cx + 0.5, 0.04, cz + 0.5, H("3f9a3a"), true)
            for i = 0, 2 do b:caja(cx - 0.45 + i * 0.35, 0.04, cz - 0.5, cx - 0.35 + i * 0.35, 0.08, cz + 0.5, H("6ad04a"), true) end
        else
            b:textura("roca", 1)
            b:caja(cx - 0.5, 0, cz - 0.5, cx + 0.5, 1.5, cz + 0.5, p.muroLado, true)
            b:textura("musgo", 1)
            b:caja(cx - 0.5, 1.5, cz - 0.5, cx + 0.5, 1.62, cz + 0.5, p.muro, true)
            b:textura("hojas", 0.4)
            b:caja(cx - 0.25, 0.2, cz + 0.5, cx - 0.2, 1.4, cz + 0.53, H("6a7a3a"))
            b:caja(cx + 0.15, 0.3, cz + 0.5, cx + 0.2, 1.3, cz + 0.53, H("6a7a3a"))
        end
        b:textura(nil)
    elseif c == "m" then
        if e == "otono" then
            b:elipsoide(cx, 0, cz, 0.3, 0.12, 0.3, H("8a5a3a"), 7, 2, {lat0 = 0})
        else
            b:textura("tela", 0.3)
            b:torno({{0, 0.2}, {0.3, 0.15}, {0.72, 0.14}}, H("f0e0c0"), 7, {x = cx, z = cz})
            local gc = (e == "invierno") and H("8a6aa0") or H("d04a4a")
            b:textura(nil)
            b:elipsoide(cx, 0.65, cz, 0.62, 0.42, 0.62, gc, 9, 4, {lat0 = 0, tapa = true})
            b:elipsoide(cx - 0.22, 0.95, cz + 0.18, 0.1, 0.05, 0.1, H("ffffff"), 5, 2)
            b:elipsoide(cx + 0.24, 0.9, cz - 0.2, 0.09, 0.05, 0.09, H("ffffff"), 5, 2)
            b:elipsoide(cx + 0.1, 1.02, cz + 0.05, 0.08, 0.04, 0.08, H("ffffff"), 5, 2)
        end
    elseif c == "o" then
        if e == "otono" then
            b:caja(cx - 0.42, -0.6, cz - 0.42, cx + 0.42, 0.005, cz + 0.42, H("1a1008"), true)
            b:textura("madera", 0.5)
            for i = 0, 3 do b:caja(cx - 0.35, -0.1 - i * 0.12, cz - 0.35 + i * 0.18, cx + 0.35, -0.06 - i * 0.12, cz - 0.2 + i * 0.18, H("8a7060")) end
            b:textura(nil)
        else
            b:textura("hojas", 0.4)
            b:elipsoide(cx, 0, cz, 0.45, 0.14, 0.4, p.hoja2 or p.hoja, 7, 2, {lat0 = 0})
            b:textura(nil)
        end
    elseif c == "f" then
        if e == "primavera" then
            for i = 0, 5 do
                local a = i / 6 * 2 * pi
                b:tri(cx, 0.08, cz, cx + cos(a) * 0.48, 0.12, cz + sin(a) * 0.48, cx + cos(a + 1.05) * 0.48, 0.12, cz + sin(a + 1.05) * 0.48, H("ff7fb6"), cx, -1, cz)
            end
            b:elipsoide(cx, 0.12, cz, 0.15, 0.05, 0.15, H("ffe04a"), 6, 2)
        else
            b:tubo(cx, 0, cz, 0.04, cx, 0.25, cz, 0.04, H("3f8a3a"), 4)
            b:elipsoide(cx, 0.3, cz, 0.1, 0.14, 0.1, H("5fb04a"), 5, 3)
        end
    elseif c == "C" then
        if s.era ~= "pasado" then
            b:textura("roca", 0.6)
            b:elipsoide(cx - 0.2, 0, cz, 0.4, 0.5, 0.4, H("8a8078"), 6, 3, {lat0 = 0})
            b:elipsoide(cx + 0.25, 0, cz - 0.1, 0.35, 0.7, 0.35, H("9a9088"), 6, 3, {lat0 = 0})
            b:elipsoide(cx, 0.1, cz + 0.2, 0.3, 0.3, 0.3, H("7a7068"), 6, 3)
            b:textura(nil)
        end
    elseif c == "D" then
        if s.era ~= "pasado" then
            b:textura("tablas", 1)
            for i = 0, 3 do b:caja(cx - 0.5, -0.08, cz - 0.5 + i * 0.25 + 0.02, cx + 0.5, 0.02, cz - 0.5 + i * 0.25 + 0.22, (i % 2 == 0) and H("c0905a") or H("aa7a4a")) end
            b:textura("madera", 0.5)
            b:caja(cx - 0.5, 0.02, cz - 0.5, cx - 0.42, 0.35, cz + 0.5, H("7a5a3a")); b:caja(cx + 0.42, 0.02, cz - 0.5, cx + 0.5, 0.35, cz + 0.5, H("7a5a3a"))
            b:textura(nil)
        end
    elseif c == "=" then
        if s.interruptor then
            b:textura("tablas", 1)
            for i = 0, 3 do b:caja(cx - 0.5, -0.08, cz - 0.5 + i * 0.25 + 0.02, cx + 0.5, 0.02, cz - 0.5 + i * 0.25 + 0.22, H("c0905a")) end
            b:textura(nil)
        end
    elseif c == "g" then
        b:textura("madera", 0.5)
        b:tubo(cx, 0, cz, 0.13, cx, 1.0, cz, 0.12, H("9a6a3a"), 6)
        b:textura("metal", 0.5)
        b:tubo(cx, 0.75, cz, 0.18, cx, 0.85, cz, 0.18, H("dfe8f0"), 7, {tapa0 = true, tapa1 = true})
        b:textura(nil)
        b:octaedro(cx, 1.12, cz, 0.12, 0.14, H("ffd23a"))
    elseif c == "S" then
        b:textura("corteza", 0.4)
        b:tubo(cx, 0, cz, 0.42, cx, 0.45, cz, 0.38, H("8a5e3d"), 8)
        b:textura("madera", 0.4)
        b:torno({{0.45, 0.38}, {0.47, 0.38}, {0.47, 0}}, H("d8b080"), 8, {x = cx, z = cz})
        b:textura(nil)
        local cs = {H("ff7fb6"), H("4ad04a"), H("ff8a2a"), H("9adfff")}
        for i = 1, 4 do local a = i * pi / 2; b:octaedro(cx + cos(a) * 0.4, 0.25, cz + sin(a) * 0.4, 0.08, 0.1, cs[i]) end
    elseif c == "@" then
        b:textura("piedra", 0.5)
        for i = 0, 5 do
            local a = i / 6 * 2 * pi
            b:caja(cx + cos(a) * 0.55 - 0.1, 0, cz + sin(a) * 0.55 - 0.1, cx + cos(a) * 0.55 + 0.1, 0.25 + (i % 2) * 0.15, cz + sin(a) * 0.55 + 0.1, H("9a9ab0"))
        end
        b:textura(nil)
        b:disco(cx, 0.03, cz, 0.45, 0.45, H("3a2a70"), 8)
    elseif c == "E" then
        fachada(b, s.entrada and s.entrada[3], cx, cz)
    elseif c == "X" then
        if not (PA.contarCristales and PA.contarCristales() >= 5) then
            b:textura("ladrillo", 1)
            b:caja(cx - 0.5, 0, cz - 0.15, cx + 0.5, 2.4, cz + 0.15, H("5a4a7a"))
            b:textura(nil)
            b:octaedro(cx, 1.6, cz + 0.2, 0.13, 0.17, H("d04aff"))
        end
    elseif c == "c" then
        local cf = s.cofres[x .. "," .. y]
        local abierto = cf and PA.save.cofres[cf.id]
        local Dt = PA.Datos
        local grande = cf and (Dt.ITEMS[cf.contenido] or cf.contenido == "llavejefe" or cf.contenido == "pieza")
        local madera = grande and H("d0603a") or H("b07a40")
        b:textura("tablas", 0.5)
        b:caja(cx - 0.38, 0, cz - 0.26, cx + 0.38, 0.42, cz + 0.26, madera)
        b:textura("metal", 0.5)
        b:caja(cx - 0.4, 0.05, cz + 0.26, cx + 0.4, 0.1, cz + 0.28, H("ffd23a"))
        b:textura("tablas", 0.5)
        if abierto then
            b:caja(cx - 0.38, 0.42, cz - 0.32, cx + 0.38, 0.75, cz - 0.24, madera)
        else
            b:caja(cx - 0.4, 0.42, cz - 0.28, cx + 0.4, 0.6, cz + 0.28, osc(madera, 1.12))
            b:textura("metal", 0.5)
            b:caja(cx - 0.07, 0.3, cz + 0.27, cx + 0.07, 0.48, cz + 0.31, H("ffd23a"))
        end
        b:textura(nil)
    elseif c == "k" then
        b:textura("madera", 0.4)
        b:tubo(cx, 0, cz, 0.06, cx, 0.7, cz, 0.05, H("8a6040"), 5)
        b:textura("tablas", 0.5)
        b:caja(cx - 0.42, 0.48, cz - 0.05, cx + 0.42, 0.92, cz + 0.05, H("c89a64"))
        b:textura(nil)
    elseif c == "t" then
        b:textura("piedra", 0.5)
        b:tubo(cx, 0, cz, 0.13, cx, 0.6, cz, 0.1, H("6a6070"), 6)
        b:torno({{0.6, 0.18}, {0.75, 0.28}, {0.78, 0.28}, {0.78, 0}}, H("6a6070"), 7, {x = cx, z = cz})
        b:textura(nil)
    elseif c == "x" then
        b:textura("piedra", 0.5)
        b:tubo(cx, 0, cz, 0.25, cx, 0.4, cz, 0.2, H("7a7080"), 7, {tapa1 = true})
        b:textura(nil)
        b:octaedro(cx, 0.75, cz, 0.25, 0.32, s.interruptor and H("4ad0ff") or H("ff6a3a"))
    elseif c == "L" or c == "J" or c == "Z" or c == "W" then
        local col = ({L = H("a06a3a"), J = H("b03a3a"), Z = H("4a4a58"), W = p.muroLado})[c]
        b:textura((c == "L" or c == "J") and "tablas" or ((c == "Z") and "metal" or "ladrillo"), 1)
        b:caja(cx - 0.5, 0, cz - 0.5, cx + 0.5, 2.0, cz + 0.5, col)
        b:textura("metal", 0.5)
        if c == "L" then b:caja(cx - 0.15, 0.7, cz - 0.55, cx + 0.15, 1.05, cz + 0.55, H("ffd23a"))
        elseif c == "J" then b:caja(cx - 0.5, 1.7, cz - 0.55, cx + 0.5, 1.85, cz + 0.55, H("ffd23a")); b:octaedro(cx, 1.0, cz, 0.3, 0.3, H("ffd23a"))
        elseif c == "Z" then for i = -1, 1 do b:caja(cx + i * 0.3 - 0.05, 0, cz - 0.55, cx + i * 0.3 + 0.05, 2.0, cz + 0.55, H("9a9ab0")) end
        else b:textura(nil); b:caja(cx - 0.3, 0.6, cz - 0.55, cx + 0.3, 0.68, cz + 0.55, H("2a2020")); b:caja(cx - 0.04, 0.2, cz - 0.55, cx + 0.04, 1.4, cz + 0.55, H("2a2020")) end
        b:textura(nil)
    elseif c == "z" then
        b:caja(cx - 0.45, -0.8, cz - 0.45, cx + 0.45, 0.005, cz + 0.45, H("140c1a"), true)
        b:textura("piedra", 0.5)
        for i = 0, 3 do b:caja(cx - 0.38, -0.12 - i * 0.15, cz - 0.38 + i * 0.2, cx + 0.38, -0.08 - i * 0.15, cz - 0.2 + i * 0.2, H("c0b0a0")) end
        b:textura(nil)
    end
end

-- flores y matas de hierba
local function detalleSuelo(b, s, x, y, cx, cz, r, h)
    local c = s.g[y][x]
    local p = s.pal
    if c == '"' then
        matas(b, cx - 0.15, h, cz + 0.1, {1, 1, 1}, 1.1, "flores")
        matas(b, cx + 0.2, h, cz - 0.15, {1, 1, 1}, 0.9, "flores")
    elseif s.tipo == "mundo" and c == "." and r > 0.72 and s.estacion ~= "invierno" and s.region ~= "desierto" and s.region ~= "castillo" then
        matas(b, cx + (r - 0.86) * 2, h, cz - (r - 0.86) * 1.5, osc(p.suelo, 1.15), 0.8 + r * 0.4)
    end
end

-- ===================================================== construir sala
-- ===================================================== escenarios con vida: molino, bote y muelle, cascadas, ruinas
-- (solo adorno: quedan fuera del camino o sobre el agua, no cambian por donde se camina)
local ESCENA = {
    ["2,2"] = {molino = {3.4, -3.2}},
    ["3,3"] = {molino = {17.2, -3.6}},
    ["4,2"] = {bote = {13.8, 3.6}, muelle = {12.5, 5.0, 3.4}},
    ["0,2"] = {cascada = {4.2}},
    ["1,3"] = {cascada = {15.5}},
    ["3,1"] = {cascada = {4.5}},
    ["6,2"] = {ruinas = true}, ["7,3"] = {ruinas = true}, ["6,4"] = {ruinas = true},
    ["6,0"] = {ruinas = true}, ["7,1"] = {ruinas = true},
}
W3.ESCENA = ESCENA
local function aspasMalla()
    return Mo.hacer("aspas_molino", function(b)
        b:textura("madera", 0.4)
        b:cilindro(0, 0, -0.1, 0.16, 0, 0.16, 8, H("6a4424"))
        b:tubo(0, 0, -0.15, 0.2, 0, 0, 0.12, 0.12, H("6a4424"), 8, {tapa1 = true})
        for i = 0, 3 do
            local a = i * pi / 2
            local ca, sa = cos(a), sin(a)
            local px, py = -sa, ca
            b:tubo(0, 0, 0.05, 0.05, ca * 2.3, sa * 2.3, 0.05, 0.035, H("7a5030"), 4)
            -- vela de tela sobre un marco de varillas
            local r0, r1, w = 0.45, 2.2, 0.48
            b:textura("tela", 0.6)
            local col = (i % 2 == 0) and H("f4ecd8") or H("e8dcc0")
            b:quad(ca * r0, sa * r0, 0.08, ca * r1, sa * r1, 0.08, ca * r1 + px * w, sa * r1 + py * w, 0.08, ca * r0 + px * w, sa * r0 + py * w, 0.08, col)
            b:quad(ca * r0 + px * w, sa * r0 + py * w, 0.07, ca * r1 + px * w, sa * r1 + py * w, 0.07, ca * r1, sa * r1, 0.07, ca * r0, sa * r0, 0.07, col)
            b:textura("madera", 0.4)
            for k = 1, 3 do
                local rr = r0 + (r1 - r0) * k / 3
                b:tubo(ca * rr, sa * rr, 0.1, 0.015, ca * rr + px * w, sa * rr + py * w, 0.1, 0.015, H("7a5030"), 3)
            end
            b:tubo(ca * r0 + px * w, sa * r0 + py * w, 0.1, 0.015, ca * r1 + px * w, sa * r1 + py * w, 0.1, 0.015, H("7a5030"), 3)
        end
        b:textura(nil)
    end)
end
local function boteMalla()
    return Mo.hacer("bote_lago", function(b)
        b:textura("tablas", 0.5)
        b:elipsoide(0, 0.16, 0, 0.32, 0.22, 0.7, H("a0683a"), 10, 4, {lat0 = -pi / 2, lat1 = 0})
        b:textura("madera", 0.5)
        b:elipsoide(0, 0.165, 0, 0.27, 0.17, 0.62, H("6a4424"), 10, 3, {lat0 = -pi / 2, lat1 = 0})
        b:torno({{0.15, 0.33}, {0.19, 0.33}}, H("c08a50"), 10, {kz = 2.15})
        b:caja(-0.28, 0.1, -0.06, 0.28, 0.14, 0.06, H("b07a44"))
        for l = -1, 1, 2 do
            b:tubo(l * 0.3, 0.17, 0.05, 0.015, l * 0.75, -0.02, 0.25, 0.015, H("c09060"), 4)
            b:elipsoide(l * 0.78, -0.03, 0.27, 0.05, 0.012, 0.1, H("c09060"), 5, 2)
        end
        b:textura(nil)
        b:tubo(0, 0.16, 0.66, 0.02, 0, 0.32, 0.72, 0.015, H("6a4424"), 4)
    end)
end
local function chorroMalla()
    return Mo.hacer("chorro_cascada", function(b)
        b:quad(-0.06, 0, 0, 0.06, 0, 0, 0.06, 0.9, 0, -0.06, 0.9, 0, {0.92, 0.97, 1, 0.38})
    end)
end
local function escena(b, L, s, altExt, rT)
    local e = ESCENA[(s.sx or -1) .. "," .. (s.sy or -1)]
    if not e then return end
    s.anim = {}
    local inv = s.estacion == "invierno"
    if e.molino then
        local mx, mz = e.molino[1], e.molino[2]
        local y0 = altExt(mx, mz) - 0.1
        local bl = L.N
        bl:textura("yeso", 0.8)
        bl:torno({{y0, 1.15}, {y0 + 0.3, 1.1}, {y0 + 3.3, 0.78}}, H("f0e6d0"), 12, {x = mx, z = mz})
        bl:textura("piedra", 0.6)
        bl:torno({{y0, 1.22}, {y0 + 0.45, 1.18}}, H("a8a49a"), 12, {x = mx, z = mz})
        bl:textura("tejas", 0.8)
        bl:torno({{y0 + 3.2, 0.98}, {y0 + 3.4, 0.96}, {y0 + 4.5, 0}}, inv and H("f4f8ff") or H("b0483a"), 12, {x = mx, z = mz})
        bl:textura("tablas", 0.5)
        bl:caja(mx - 0.28, y0, mz + 1.02, mx + 0.28, y0 + 0.95, mz + 1.14, H("7a4a2a"))
        bl:textura(nil)
        bl:caja(mx - 0.18, y0 + 2.0, mz + 0.84, mx + 0.18, y0 + 2.4, mz + 0.92, H("ffe08a"))
        bl:caja(mx - 0.22, y0 + 1.96, mz + 0.86, mx + 0.22, y0 + 2.0, mz + 0.95, H("7a5030"))
        s.brillos[#s.brillos + 1] = {mx, y0 + 2.2, mz + 1.0, 0.45, {1, 0.85, 0.5}}
        s.anim[#s.anim + 1] = {"aspas", mx, y0 + 3.0, mz + 0.95}
    end
    if e.bote then
        s.anim[#s.anim + 1] = {"bote", e.bote[1], 0, e.bote[2]}
    end
    if e.muelle then
        local x, z0, z1 = e.muelle[1], e.muelle[2], e.muelle[3]
        b:textura("tablas", 0.6)
        b:caja(x - 0.42, 0.1, z1, x + 0.42, 0.16, z0 + 0.3, H("a8784a"))
        b:textura("madera", 0.4)
        for _, zz in ipairs({z1 + 0.1, (z0 + z1) / 2, z0 + 0.2}) do
            for l = -1, 1, 2 do b:tubo(x + l * 0.4, -0.3, zz, 0.06, x + l * 0.4, 0.32, zz, 0.055, H("6a4424"), 5, {tapa1 = true}) end
        end
        b:textura(nil)
        b:tubo(x + 0.4, 0.32, z1 + 0.1, 0.03, x + 0.4, 1.0, z1 + 0.1, 0.03, H("5a3a20"), 4)
        b:caja(x + 0.32, 1.0, z1 + 0.02, x + 0.48, 1.2, z1 + 0.18, {1, 0.8, 0.4, G.A_EMISIVO})
        b:caja(x + 0.3, 1.2, z1, x + 0.5, 1.25, z1 + 0.2, H("3a3a3a"))
        s.brillos[#s.brillos + 1] = {x + 0.4, 1.1, z1 + 0.1, 0.5, {1, 0.8, 0.4}}
    end
    if e.cascada then
        local cx = e.cascada[1]
        local z = -1.32
        local alto = 3.4
        b:textura(inv and "hielo" or "agua", 1)
        local cAg = inv and {0.8, 0.92, 1, G.A_METAL} or {0.55, 0.78, 0.95, 0.99}
        for k = 0, 3 do
            local y0, y1 = alto * k / 4, alto * (k + 1) / 4
            local w0, w1 = 0.75 + k * 0.03, 0.75 + (k + 1) * 0.03
            local z0, z1 = z + (4 - k) * 0.06, z + (3 - k) * 0.06
            b:quad(cx - w0, y0, z0, cx + w0, y0, z0, cx + w1, y1, z1, cx - w1, y1, z1, cAg)
        end
        -- poza con orilla de piedras
        b:textura(inv and "hielo" or "agua", 1)
        b:disco(cx, 0.03, z + 0.55, 1.15, 0.55, cAg, 12)
        b:textura("roca", 0.6)
        for i = 0, 9 do
            local a = i / 9 * pi
            b:elipsoide(cx + cos(a) * 1.25, 0.06, z + 0.5 + sin(a) * 0.62, 0.2, 0.13, 0.16, H("8a8a80"), 5, 3, {lat0 = 0})
        end
        b:elipsoide(cx - 0.95, alto, z + 0.1, 0.4, 0.22, 0.3, H("7a7a70"), 6, 3)
        b:elipsoide(cx + 0.95, alto - 0.1, z + 0.1, 0.35, 0.25, 0.3, H("7a7a70"), 6, 3)
        b:textura(nil)
        if inv then
            for i = 0, 6 do
                local xx = cx - 0.7 + i * 0.23
                b:tubo(xx, alto - 0.05, z + 0.02, 0.06, xx, alto - 0.45 - (i % 3) * 0.25, z + 0.05, 0, {0.85, 0.95, 1, G.A_METAL}, 4)
            end
        else
            s.anim[#s.anim + 1] = {"cascada", cx, alto, z + 0.03}
        end
    end
    if e.ruinas then
        local cast = s.region == "castillo"
        local col = cast and H("6a5a78") or H("d8b884")
        local tex = cast and "roca" or "piedra"
        -- columnas rotas encima de la pared de roca del norte (se ven contra el cielo)
        local function topeY(x) return 1.2 + (rT[1] and rT[1][x] or 0.5) * 0.9 end
        local function esRoca(x) return s.g[1] and s.g[1][x] == "#" end
        local function columna(x, y0, h, caida)
            local cxx, z = x - 0.5, 0.5
            b:textura(tex, 0.6)
            b:caja(cxx - 0.4, y0 - 0.05, z - 0.4, cxx + 0.4, y0 + 0.2, z + 0.4, osc(col, 0.9))
            b:torno({{y0 + 0.2, 0.28}, {y0 + h, 0.25}}, col, 8, {x = cxx, z = z, ondas = 0.05, k = 8})
            if not caida then
                b:caja(cxx - 0.38, y0 + h, z - 0.38, cxx + 0.38, y0 + h + 0.2, z + 0.38, osc(col, 0.95))
            else
                b:tubo(cxx + 0.25, y0 + 0.26, z - 0.1, 0.24, cxx + 0.95, y0 + 0.24, z + 0.15, 0.24, col, 8, {tapa0 = true, tapa1 = true})
            end
            b:textura(nil)
        end
        local hechas = 0
        for _, par in ipairs({{3, 5}, {16, 18}, {6, 8}, {13, 15}}) do
            local a, c2 = par[1], par[2]
            if hechas < 2 and esRoca(a) and esRoca(c2) then
                hechas = hechas + 1
                local ya, yc = topeY(a), topeY(c2)
                local techo = max(ya, yc) + 1.9
                if hechas == 1 then
                    columna(a, ya, techo - ya, false); columna(c2, yc, techo - yc, false)
                    b:textura(tex, 0.6)
                    b:caja(a - 0.95, techo + 0.2, 0.15, c2 - 0.05, techo + 0.5, 0.85, osc(col, 0.92))
                    b:textura(nil)
                else
                    columna(a, ya, 1.6, false); columna(c2, yc, 0.8, true)
                end
            end
        end
        local zR = 0.5
        if cast and hechas > 0 then
            s.brillos[#s.brillos + 1] = {3.5, 3.4, zR, 0.6, {0.75, 0.4, 1}}
        end
    end
end

function W3.construir(s)
    s.brillos = {}
    s.anim = nil
    local b = G.nuevo()
    -- los bordes van aparte: se ocultan cuando la camara queda detras de ellos
    local L = {N = G.nuevo(), S = G.nuevo(), E = G.nuevo(), O = G.nuevo()}
    local p = s.pal
    local mundo = (s.tipo == "mundo")
    local rng = love.math.newRandomGenerator(7 + #(s.id or "x") * 131 + (s.sx or 0) * 17 + (s.sy or 0) * 29)
    local r = {}
    for y = 0, FILAS + 1 do r[y] = {}; for x = 0, COLS + 1 do r[y][x] = rng:random() end end
    local altExt = crearAltura(s)
    s.altura = altExt
    local function esPlano(x, y)
        local t = Sala.tipo(s, x, y)
        local c = s.g[y] and s.g[y][x]
        return (t == "suelo" or t == "resorte" or t == "portal" or t == "entrada" or t == "muro" or t == "cueva" or t == "salida") and c ~= "l" and c ~= "D" and c ~= "="
    end
    local texS, escS = texSuelo(s)
    -- ---------------- terreno: rejilla con lomas (fuera) y suelo casi llano (dentro)
    local xs, zs = {}, {}
    local ext = mundo and 10 or 6
    for v = -ext, -2, 2 do xs[#xs + 1] = v end
    for v = 0, COLS do xs[#xs + 1] = v end
    for v = COLS + 2, COLS + ext, 2 do xs[#xs + 1] = v end
    for v = -ext, -2, 2 do zs[#zs + 1] = v end
    for v = 0, FILAS do zs[#zs + 1] = v end
    for v = FILAS + 2, FILAS + ext, 2 do zs[#zs + 1] = v end
    local semilla = (s.sx or 0) * 1.3 + (s.sy or 0) * 2.1
    local function hTerreno(x, z)
        if not mundo then return 0 end
        if x > 0 and x < COLS and z > 0 and z < FILAS then
            -- dentro: solo si las 4 baldosas vecinas son llanas
            for dy = 0, 1 do for dx = 0, 1 do
                local tx, ty = x + dx, z + dy
                if not esPlano(tx, ty) or nivel(s, tx, ty) ~= 0 then return 0 end
            end end
            return (noise(x * 0.31 + semilla, z * 0.31) - 0.5) * 0.1
        end
        return altExt(x, z)
    end
    local HV = {}
    for j, z in ipairs(zs) do HV[j] = {}; for i, x in ipairs(xs) do HV[j][i] = hTerreno(x, z) end end
    local function normalEn(i, j)
        local i0, i1 = max(1, i - 1), min(#xs, i + 1)
        local j0, j1 = max(1, j - 1), min(#zs, j + 1)
        local dhx = (HV[j][i1] - HV[j][i0]) / max(0.001, xs[i1] - xs[i0])
        local dhz = (HV[j1][i] - HV[j0][i]) / max(0.001, zs[j1] - zs[j0])
        return G.norm(-dhx, 1, -dhz)
    end
    local NV = {}
    for j = 1, #zs do NV[j] = {}; for i = 1, #xs do NV[j][i] = {normalEn(i, j)} end end
    local function tipoCelda(x, z)
        -- textura y color de la celda (x,z = esquina menor)
        if x >= 0 and x < COLS and z >= 0 and z < FILAS then
            local tx, ty = x + 1, z + 1
            local c = s.g[ty][tx]
            if c == "," or (c == "C" and s.era == "pasado") then
                return (s.estacion == "invierno") and "nieve" or "tierra", p.camino, 1.2
            end
            if not mundo then
                return texS, ((tx + ty) % 2 == 0) and p.suelo or osc(p.suelo2, 0.96), escS
            end
            return texS, p.suelo, escS
        end
        -- fuera: caminos de salida
        local lados = s.lados or {}
        local mx, mz = x + 1, z + 1
        if (z < 0 and lados.N or z >= FILAS and lados.S) and mx > 8.5 and mx < 12.5 and mundo then return "tierra", osc(p.camino or p.suelo, 0.97), 1.2 end
        if (x < 0 and lados.O or x >= COLS and lados.E) and mz > 5.5 and mz < 9.5 and mundo then return "tierra", osc(p.camino or p.suelo, 0.97), 1.2 end
        if not mundo then return nil end
        return texS, osc(p.suelo2, 0.97), escS
    end
    for j = 1, #zs - 1 do
        for i = 1, #xs - 1 do
            local x0, x1, z0, z1 = xs[i], xs[i + 1], zs[j], zs[j + 1]
            local dentro = x0 >= 0 and x1 <= COLS and z0 >= 0 and z1 <= FILAS
            local tx, ty = x0 + 1, z0 + 1
            local saltar = dentro and not (esPlano(tx, ty) and nivel(s, tx, ty) == 0)
            if not saltar then
                local tex, col, esc = tipoCelda(x0, z0)
                if tex then
                    b:textura(tex, esc)
                    local function pt(ii, jj)
                        local x, z = xs[ii], zs[jj]
                        local n = NV[jj][ii]
                        local k = 0.9 + noise(x * 0.37 + 7, z * 0.37) * 0.2
                        -- las lomas altas se ven un poco mas oscuras y secas
                        local hh = HV[jj][ii]
                        local cc = osc(col, k * (1 - min(0.18, hh * 0.02)))
                        return {x, hh, z, n[1], n[2], n[3], cc, x / esc, z / esc}
                    end
                    local a, bq, c2, d = pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)
                    if (i + j) % 2 == 0 then b:triS(a, bq, c2); b:triS(a, c2, d) else b:triS(a, bq, d); b:triS(bq, c2, d) end
                end
            end
        end
    end
    b:textura(nil)
    -- ---------------- baldosas especiales (agua, hielo, fosos, arena baja) y paredes de desnivel
    for y = 1, FILAS do
        for x = 1, COLS do
            local h = nivel(s, x, y)
            local x0, z0, x1, z1 = x - 1, y - 1, x, y
            local c = s.g[y][x]
            local t = Sala.tipo(s, x, y)
            if not (esPlano(x, y) and h == 0) then
                local col
                if t == "agua" then col = {p.agua[1], p.agua[2], p.agua[3], 0.99}; b:textura("agua", 2)
                elseif t == "hielo" then col = H("cfeaff"); b:textura("hielo", 2)
                elseif t == "foso" then col = H("0c0a12")
                elseif c == "l" then col = p.arena; b:textura("arena", 2)
                elseif c == "D" or c == "=" then col = osc(p.suelo2, 0.6)
                else col = mundo and p.suelo or osc(p.suelo, 0.95); b:textura(texS, escS) end
                b:quad(x0, h, z0, x1, h, z0, x1, h, z1, x0, h, z1, col)
                b:textura(nil)
                if t == "hielo" then
                    b:caja(x0 + 0.2, h, z0 + 0.5, x0 + 0.7, h + 0.005, z0 + 0.53, H("ffffff"), true)
                end
            end
            -- paredes laterales hacia vecinos mas altos
            local lado = (t == "foso") and H("3a3040") or ((t == "agua") and D.mezcla(p.muroLado or p.suelo2, p.agua, 0.3) or p.suelo2)
            if s.tipo ~= "mundo" and t == "foso" then lado = osc(p.muroLado, 0.7) end
            b:textura((t == "foso" or t == "agua") and "roca" or "tierra", 1)
            for _, v in ipairs({{0, -1}, {0, 1}, {-1, 0}, {1, 0}}) do
                local nx, ny = x + v[1], y + v[2]
                local hn = nivel(s, nx, ny)
                if hn > h + 0.01 then
                    local ax, az, bx, bz
                    if v[2] == -1 then ax, az, bx, bz = x0, z0, x1, z0
                    elseif v[2] == 1 then ax, az, bx, bz = x0, z1, x1, z1
                    elseif v[1] == -1 then ax, az, bx, bz = x0, z0, x0, z1
                    else ax, az, bx, bz = x1, z0, x1, z1 end
                    b:quad(ax, h, az, bx, h, bz, bx, hn + 0.06, bz, ax, hn + 0.06, az, lado, x0 + 0.5, h + 5, z0 + 0.5)
                end
            end
            b:textura(nil)
            detalleSuelo(b, s, x, y, x0 + 0.5, z0 + 0.5, r[y][x], h)
        end
    end
    -- ---------------- objetos
    for y = 1, FILAS do
        for x = 1, COLS do
            local bb = b
            if y == 1 then bb = L.N elseif y == FILAS then bb = L.S elseif x == 1 then bb = L.O elseif x == COLS then bb = L.E end
            objeto(bb, s, x, y, x - 0.5, y - 0.5, r[y][x])
        end
    end
    -- ---------------- casas
    for _, c in ipairs(s.casas) do
        local col = CASA[c[5]] or CASA.roja
        local pared, techo = col[1], col[2]
        local x0, z0, x1, z1 = c[1] - 1 + 0.05, c[2] - 1 + 0.05, c[1] - 1 + c[3] - 0.05, c[2] - 1 + c[4] - 0.05
        b:textura("piedra", 1)
        b:caja(x0 - 0.05, 0, z0 - 0.05, x1 + 0.05, 0.25, z1 + 0.05, H("a09a90"), true)
        b:textura("yeso", 1.5)
        b:caja(x0, 0.25, z0, x1, 1.35, z1, pared, true)
        b:textura("madera", 0.6)
        -- vigas de las esquinas
        for _, q in ipairs({{x0, z1}, {x1, z1}}) do b:caja(q[1] - 0.06, 0.2, q[2] - 0.06, q[1] + 0.06, 1.38, q[2] + 0.04, H("7a5030"), true) end
        b:caja(x0 - 0.02, 1.25, z1 - 0.02, x1 + 0.02, 1.36, z1 + 0.04, H("7a5030"), true)
        b:textura("tejas", 0.7)
        b:techo(x0 - 0.25, z0 - 0.25, x1 + 0.25, z1 + 0.25, 1.3, 2.35, techo)
        local mx = (x0 + x1) / 2
        b:textura("tablas", 0.5)
        b:caja(mx - 0.26, 0, z1, mx + 0.26, 0.9, z1 + 0.05, H("8a5a30"))
        b:textura(nil)
        b:elipsoide(mx + 0.16, 0.45, z1 + 0.06, 0.03, 0.03, 0.02, H("ffd23a"), 4, 2)
        for _, wx in ipairs({x0 + 0.52, x1 - 0.52}) do
            b:caja(wx - 0.24, 0.55, z1, wx + 0.24, 0.98, z1 + 0.04, H("ffe28a"))
            b:textura("madera", 0.3)
            b:caja(wx - 0.28, 0.5, z1 + 0.02, wx + 0.28, 0.55, z1 + 0.09, H("7a5030"))
            b:caja(wx - 0.02, 0.55, z1 + 0.03, wx + 0.02, 0.98, z1 + 0.07, H("7a5030"))
            b:caja(wx - 0.24, 0.75, z1 + 0.03, wx + 0.24, 0.78, z1 + 0.07, H("7a5030"))
            b:textura(nil)
        end
        b:textura("ladrillo", 0.5)
        b:caja(x1 - 0.6, 1.6, (z0 + z1) / 2 - 0.15, x1 - 0.3, 2.6, (z0 + z1) / 2 + 0.15, H("a07a6a"))
        b:textura(nil)
    end
    for _, ex in ipairs(s.extras) do
        local x0, z0 = ex[2] - 1, ex[3] - 1
        if ex[1] == "fuente" then
            local fx, fz = x0 + 1, z0 + 0.5
            b:textura("piedra", 0.6)
            b:torno({{0, 0.98}, {0.42, 0.95}, {0.45, 0.85}, {0.3, 0.8}}, H("c0c0c8"), 12, {x = fx, z = fz})
            b:textura("agua", 1)
            b:torno({{0.36, 0.82}, {0.36, 0}}, {0.3, 0.6, 0.9, 0.99}, 12, {x = fx, z = fz})
            b:textura("piedra", 0.6)
            b:tubo(fx, 0.35, fz, 0.13, fx, 1.2, fz, 0.1, H("c0c0c8"), 7)
            b:torno({{1.15, 0.1}, {1.2, 0.36}, {1.3, 0.3}, {1.3, 0}}, H("d0d0e0"), 9, {x = fx, z = fz})
            b:textura(nil)
        elseif ex[1] == "puesto" then
            b:textura("tablas", 0.6)
            b:caja(x0 + 0.1, 0, z0 + 0.2, x0 + 2.9, 0.75, z0 + 0.8, H("b07a40"))
            b:textura("madera", 0.5)
            for i = 0, 1 do b:tubo(x0 + 0.2 + i * 2.6, 0, z0 + 0.2, 0.06, x0 + 0.2 + i * 2.6, 1.8, z0 + 0.2, 0.05, H("7a5030"), 5) end
            b:textura("tela", 0.5)
            for i = 0, 5 do
                b:quad(x0 + i * 0.5, 1.8, z0 - 0.1, x0 + i * 0.5 + 0.5, 1.8, z0 - 0.1, x0 + i * 0.5 + 0.5, 1.5, z0 + 1.0, x0 + i * 0.5, 1.5, z0 + 1.0,
                    (i % 2 == 0) and H("e84a4a") or H("ffffff"), x0 + 1.5, 0, z0 + 0.5)
            end
            b:textura(nil)
            b:octaedro(x0 + 0.7, 0.9, z0 + 0.5, 0.1, 0.15, H("4ad0ff"))
            b:elipsoide(x0 + 1.5, 0.9, z0 + 0.5, 0.12, 0.12, 0.12, H("f0283a"), 6, 4)
            b:elipsoide(x0 + 2.3, 0.9, z0 + 0.5, 0.14, 0.14, 0.14, H("3a3a5a"), 6, 4)
        end
    end
    -- ---------------- exterior: arboles en las lomas, cercas en los caminos y cerros lejanos
    if mundo then
        local tipoB = ({montana = "pino", costa = "palmera", desierto = "cactus", castillo = "muerto"})[s.region] or "redondo"
        local lados = s.lados or {}
        local function abierto(px, pz)
            if pz < 0 and lados.N and px > 7.5 and px < 12.5 then return true end
            if pz > FILAS and lados.S and px > 7.5 and px < 12.5 then return true end
            if px < 0 and lados.O and pz > 4.5 and pz < 9.5 then return true end
            if px > COLS and lados.E and pz > 4.5 and pz < 9.5 then return true end
            return false
        end
        -- paredes de roca altas con borde irregular que encierran el camino (bosque, montaña, desierto, castillo)
        local conMuro = ({bosque = "rocamusgo", montana = "roca", desierto = "roca", castillo = "roca"})[s.region]
        local muroH = function() return 0 end
        if conMuro then
            local inv = s.estacion == "invierno"
            local colM = (s.region == "bosque") and H("8a8a78") or ((s.region == "desierto") and H("c89a6a") or ((s.region == "castillo") and H("5a4a6a") or H("9aa0ac")))
            if s.pal.pasado then colM = mez(colM, H("c8a070"), 0.2) end
            local colT = inv and H("f4f8ff") or ((s.region == "desierto") and H("e8c27a") or ((s.region == "castillo") and H("4a3a4a") or p.suelo))
            local texT = inv and "nieve" or ((s.region == "desierto") and "arena" or ((s.region == "castillo") and "roca" or "pasto"))
            local function alt(u) return 2.6 + noise(u * 0.35 + semilla, 3.3) * 2.4 + noise(u * 1.3, semilla) * 0.5 end
            local function dist(u) return 1.5 + noise(u * 0.4, semilla + 9) * 1.2 end
            muroH = alt
            -- recorre un rectángulo alrededor de la sala; u = posición a lo largo del borde
            local tramos = {}
            local function lado(x0, z0, x1, z1, nx, nz, u0, pasillo)
                local Ln = sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
                local n = floor(Ln / 0.9)
                for i = 0, n - 1 do
                    local ka, kb = i / n, (i + 1) / n
                    local ua, ub = u0 + ka * Ln, u0 + kb * Ln
                    local ax, az = x0 + (x1 - x0) * ka, z0 + (z1 - z0) * ka
                    local bx, bz = x0 + (x1 - x0) * kb, z0 + (z1 - z0) * kb
                    tramos[#tramos + 1] = {ax, az, bx, bz, nx, nz, ua, ub, pasillo}
                end
                return u0 + Ln
            end
            local u = 0
            u = lado(-3, -3, COLS + 3, -3, 0, 1, u)
            u = lado(COLS + 3, -3, COLS + 3, FILAS + 3, -1, 0, u)
            u = lado(COLS + 3, FILAS + 3, -3, FILAS + 3, 0, -1, u)
            u = lado(-3, FILAS + 3, -3, -3, 1, 0, u)
            -- en las salidas: paredes a los lados del pasillo
            local pas = {}
            if lados.N then pas[#pas + 1] = {7.6, -0.6, 7.6, -7, 1, 0}; pas[#pas + 1] = {12.4, -0.6, 12.4, -7, -1, 0} end
            if lados.S then pas[#pas + 1] = {7.6, FILAS + 0.6, 7.6, FILAS + 7, 1, 0}; pas[#pas + 1] = {12.4, FILAS + 0.6, 12.4, FILAS + 7, -1, 0} end
            if lados.O then pas[#pas + 1] = {-0.6, 4.6, -7, 4.6, 0, 1}; pas[#pas + 1] = {-0.6, 9.4, -7, 9.4, 0, -1} end
            if lados.E then pas[#pas + 1] = {COLS + 0.6, 4.6, COLS + 7, 4.6, 0, 1}; pas[#pas + 1] = {COLS + 0.6, 9.4, COLS + 7, 9.4, 0, -1} end
            for k, q in ipairs(pas) do u = lado(q[1], q[2], q[3], q[4], q[5], q[6], u + 50 + k * 10, true) end
            for _, t in ipairs(tramos) do
                local ax, az, bx, bz, nx, nz, ua, ub = t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8]
                -- el muro se mete hacia afuera segun el ruido (borde irregular)
                local da, db = dist(ua) - 1.5, dist(ub) - 1.5
                ax, az, bx, bz = ax - nx * da, az - nz * da, bx - nx * db, bz - nz * db
                local mx, mz = (ax + bx) / 2, (az + bz) / 2
                if t[9] or not abierto(mx, mz) then
                    local bl = (mz < 0 and L.N) or (mz > FILAS and L.S) or (mx < 0 and L.O) or L.E
                    local ha, hb = alt(ua), alt(ub)
                    local ya, yb = altExt(ax, az) - 0.3, altExt(bx, bz) - 0.3
                    local ta, tb = ya + ha, yb + hb
                    -- cara con normales suaves que miran a la sala; la base se oscurece (sombra de contacto)
                    local wa, wb = noise(ua * 0.7, 1) - 0.5, noise(ub * 0.7, 1) - 0.5
                    local n1x, n1z = nx + nz * wa * 0.8, nz - nx * wa * 0.8
                    local n2x, n2z = nx + nz * wb * 0.8, nz - nx * wb * 0.8
                    bl:textura(conMuro, 1.6)
                    local cB, cA = osc(colM, 0.55), colM
                    local mida = (ya + ta) / 2 + noise(ua, 5) * 0.4
                    local midb = (yb + tb) / 2 + noise(ub, 5) * 0.4
                    local ox, oz = -nx * 0.35, -nz * 0.35
                    local p1 = {ax, ya, az, n1x, 0.1, n1z, cB}
                    local p2 = {bx, yb, bz, n2x, 0.1, n2z, cB}
                    local p3 = {bx + ox * (0.5 + wb), midb, bz + oz * (0.5 + wb), n2x, 0.25, n2z, osc(colM, 0.85)}
                    local p4 = {ax + ox * (0.5 + wa), mida, az + oz * (0.5 + wa), n1x, 0.25, n1z, osc(colM, 0.85)}
                    bl:triS(p1, p2, p3); bl:triS(p1, p3, p4)
                    local p5 = {bx + ox * 0.6, tb, bz + oz * 0.6, n2x, 0.5, n2z, cA}
                    local p6 = {ax + ox * 0.6, ta, az + oz * 0.6, n1x, 0.5, n1z, cA}
                    bl:triS(p4, p3, p5); bl:triS(p4, p5, p6)
                    -- tapa de pasto / nieve / arena hacia afuera
                    bl:textura(texT, 1.5)
                    local q1 = {bx + ox * 0.6, tb, bz + oz * 0.6, 0, 1, 0, colT}
                    local q2 = {ax + ox * 0.6, ta, az + oz * 0.6, 0, 1, 0, colT}
                    local q3 = {ax - nx * 3, ta + 0.6, az - nz * 3, 0, 1, 0, osc(colT, 0.9)}
                    local q4 = {bx - nx * 3, tb + 0.6, bz - nz * 3, 0, 1, 0, osc(colT, 0.9)}
                    bl:triS(q2, q1, q4); bl:triS(q2, q4, q3)
                    bl:textura(nil)
                    -- borde de pasto colgando y matas arriba
                    if texT == "pasto" and noise(ua * 0.5, 7) > 0.45 then
                        tarjeta(bl, (ax + bx) / 2 + ox, (ta + tb) / 2 - 0.25, (az + bz) / 2 + oz, 0.9, 0.45, math.atan2(nx, -nz) + pi / 2, 0, osc(p.suelo, 1.05), "hierba", G.A_MECE)
                    end
                    if s.region == "bosque" and noise(ua * 0.9, 11) > 0.62 then
                        tarjeta(bl, (ax + bx) / 2 + ox * 1.2, ta - 1.4, (az + bz) / 2 + oz * 1.2, 0.6, 1.3, math.atan2(nx, -nz) + pi / 2, -0.1, H("4a8a3a"), "enredadera", G.A_MECE, 0.7)
                    end
                end
            end
        end
        -- pie del muro: plantas farolillo, helechos, troncos, hongos y piedras (solo decorado, fuera de la sala)
        if s.region == "bosque" or (s.region == "lago" and s.estacion ~= "invierno") or s.region == "costa" then
            for i = 1, (s.region == "bosque") and 18 or 8 do
                local lado = rng:random(1, 4)
                local px, pz
                if lado <= 2 then px, pz = rng:random() * (COLS + 2) - 1, (lado == 1) and (-0.4 - rng:random() * 0.9) or (FILAS + 0.4 + rng:random() * 0.9)
                else px, pz = (lado == 3) and (-0.4 - rng:random() * 0.9) or (COLS + 0.4 + rng:random() * 0.9), rng:random() * FILAS end
                if not abierto(px, pz) then
                    local bl = (pz < 0 and L.N) or (pz > FILAS and L.S) or (px < 0 and L.O) or L.E
                    local y = altExt(px, pz)
                    local q = rng:random()
                    if s.region ~= "bosque" then
                        tarjeta(bl, px, y, pz, 0.9, 0.9, q * 6, 0, osc(p.suelo, 0.9), "carrizo", G.A_MECE, 0.7)
                        tarjeta(bl, px, y, pz, 0.9, 0.9, q * 6 + 1.6, 0, osc(p.suelo, 0.9), "carrizo", G.A_MECE, 0.7)
                    elseif q < 0.3 and s.estacion ~= "invierno" then farolillo(bl, s, px, y, pz, rng:random())
                    elseif q < 0.6 then helechos(bl, px, y, pz, osc(p.suelo, 0.95), 1 + rng:random() * 0.4)
                    elseif q < 0.72 then tronco(bl, px, y, pz, rng:random() * 3, p.tronco)
                    elseif q < 0.86 then hongoGrande(bl, px, y, pz, rng:random())
                    else bl:textura("roca", 0.6); bl:elipsoide(px, y, pz, 0.3, 0.22, 0.26, H("8a8a80"), 6, 3, {lat0 = 0}); bl:textura(nil) end
                end
            end
        end
        for i = 1, conMuro and 14 or 32 do
            local lado = rng:random(1, 4)
            local px, pz
            if lado == 1 then px, pz = rng:random() * (COLS + 12) - 6, -0.8 - rng:random() * 6
            elseif lado == 2 then px, pz = rng:random() * (COLS + 12) - 6, FILAS + 0.8 + rng:random() * 6
            elseif lado == 3 then px, pz = -0.8 - rng:random() * 6, rng:random() * FILAS
            else px, pz = COLS + 0.8 + rng:random() * 6, rng:random() * FILAS end
            if conMuro then
                -- arboles encima del muro, mas afuera
                if lado == 1 then pz = pz - 3 elseif lado == 2 then pz = pz + 3 elseif lado == 3 then px = px - 3 else px = px + 3 end
            end
            if not abierto(px, pz) then
                local bl = (pz < 0 and L.N) or (pz > FILAS and L.S) or (px < 0 and L.O) or L.E
                local y0 = altExt(px, pz) + (conMuro and 3.2 or 0)
                if (s.region == "montana" or s.region == "castillo") and rng:random() < 0.5 then
                    bl:textura("roca", 1.2)
                    local rr = 0.7 + rng:random() * 0.8
                    bl:elipsoide(px, y0, pz, rr, 0.8 + rng:random() * 1.6, rr, p.muroLado, 6, 3, {lat0 = 0, ku = 3, giro = rng:random() * 3})
                    bl:textura(nil)
                else
                    arbol(bl, s, px, pz, rng:random(), tipoB, s.estacion, true, y0)
                end
            end
        end
        -- matas de hierba sobre las lomas
        if s.estacion ~= "invierno" and s.region ~= "desierto" and s.region ~= "castillo" then
            for i = 1, 24 do
                local lado = rng:random(1, 4)
                local px, pz
                if lado <= 2 then px, pz = rng:random() * COLS, (lado == 1) and (-0.3 - rng:random() * 3) or (FILAS + 0.3 + rng:random() * 3)
                else px, pz = (lado == 3) and (-0.3 - rng:random() * 3) or (COLS + 0.3 + rng:random() * 3), rng:random() * FILAS end
                local bl = (pz < 0 and L.N) or (pz > FILAS and L.S) or (px < 0 and L.O) or L.E
                matas(bl, px, altExt(px, pz), pz, osc(p.suelo, 1.1), 1 + rng:random() * 0.5)
            end
        end
        -- cercas de madera a los lados de los caminos que salen
        if s.region ~= "castillo" and s.region ~= "desierto" then
            for lado in pairs(lados) do
                if lado == "N" then
                    cerca(L.N, 8.2, -0.4, 8.2, -6, altExt); cerca(L.N, 11.8, -0.4, 11.8, -6, altExt)
                elseif lado == "S" then
                    cerca(L.S, 8.2, FILAS + 0.4, 8.2, FILAS + 6, altExt); cerca(L.S, 11.8, FILAS + 0.4, 11.8, FILAS + 6, altExt)
                elseif lado == "O" then
                    cerca(L.O, -0.4, 5.2, -6, 5.2, altExt); cerca(L.O, -0.4, 8.8, -6, 8.8, altExt)
                else
                    cerca(L.E, COLS + 0.4, 5.2, COLS + 6, 5.2, altExt); cerca(L.E, COLS + 0.4, 8.8, COLS + 6, 8.8, altExt)
                end
            end
        end
        if s.region == "costa" then
            b:textura("agua", 2)
            b:quad(-ext, -0.3, FILAS, COLS + ext, -0.3, FILAS, COLS + ext, -0.3, FILAS + ext, -ext, -0.3, FILAS + ext, {p.agua[1], p.agua[2], p.agua[3], 0.99})
            b:textura(nil)
        end
        escena(b, L, s, altExt, r)
        -- cerros lejanos: un anillo grande que se pierde en la neblina
        local cx, cz = COLS / 2, FILAS / 2
        local n = 22
        local anillos = {{25, 1.5}, {33, 6.5}, {44, 4}}
        local colC = (s.estacion == "invierno") and H("e0e8f4") or ((s.region == "desierto") and H("d8b070") or osc(p.suelo2, 0.85))
        b:textura((s.estacion == "invierno") and "nieve" or ((s.region == "desierto") and "arena" or "pasto"), 4)
        local P = {}
        for k, a in ipairs(anillos) do
            P[k] = {}
            for i = 0, n do
                local ang = (i % n) / n * 2 * pi
                local hh = a[2] * (0.5 + noise(cos(ang) * 1.7 + semilla, sin(ang) * 1.7, k) * 0.9)
                P[k][i] = {cx + cos(ang) * a[1], hh, cz + sin(ang) * a[1] * 0.85}
            end
        end
        for k = 1, #anillos - 1 do
            for i = 0, n - 1 do
                local q = {P[k][i], P[k][i + 1], P[k + 1][i + 1], P[k + 1][i]}
                local pts = {}
                for m, v in ipairs(q) do
                    local dx, dz = v[1] - cx, v[3] - cz
                    local nx, ny, nz = G.norm(dx * 0.02 * (k == 1 and -1 or 1), 1, dz * 0.02 * (k == 1 and -1 or 1))
                    pts[m] = {v[1], v[2], v[3], nx, ny, nz, colC}
                end
                b:triS(pts[1], pts[2], pts[3]); b:triS(pts[1], pts[3], pts[4])
            end
        end
        b:textura(nil)
    else
        -- techo oscuro de mazmorra: nada; solo un suelo negro alrededor
        b:quad(-6, -0.02, -6, COLS + 6, -0.02, -6, COLS + 6, -0.02, FILAS + 6, -6, -0.02, FILAS + 6, H("08060c"))
    end
    s.malla = b:malla()
    s.tris = b:cuenta()
    s.mallaLados = {}
    for k, bl in pairs(L) do
        s.mallaLados[k] = bl:malla()
        s.tris = s.tris + bl:cuenta()
    end
    s.sucia = false
    return s.malla
end

-- cielo con degradado (arriba azul hondo, en el horizonte la misma neblina)
function W3.cielo(s, w, h)
    if not s or s.tipo ~= "mundo" then return end
    local c = G.cam
    local dx, dz = c.tx - c.x, c.tz - c.z
    local l = sqrt(dx * dx + dz * dz)
    if l < 0.001 then return end
    local hx, hy = G.proyectar(c.x + dx / l * 200, c.y, c.z + dz / l * 200)
    local yh = hy or 0
    local n = G.niebla
    local arriba = D.mezcla(s.pal.cielo, {0.18, 0.38, 0.86}, 0.45)
    if s.region == "castillo" then arriba = {n[1] * 0.5, n[2] * 0.4, n[3] * 0.7} end
    if s.era == "pasado" then arriba = D.mezcla(arriba, {0.78, 0.63, 0.44}, 0.35) end
    local lg = love.graphics
    local pasos = 12
    for i = 0, pasos - 1 do
        local y0 = yh * i / pasos
        local t = 1 - i / pasos
        t = t * t
        lg.setColor(n[1] + (arriba[1] - n[1]) * t, n[2] + (arriba[2] - n[2]) * t, n[3] + (arriba[3] - n[3]) * t, 1)
        lg.rectangle("fill", 0, y0, w, yh / pasos + 1)
    end
    lg.setColor(n[1], n[2], n[3], 1)
    lg.rectangle("fill", 0, yh, w, h - yh)
    -- sol (o luna morada sobre el castillo): un disco con halo que siempre esta en el mismo lugar del cielo
    local SOL = {desierto = {1, 0.85, 0.5, 1.3}, castillo = {0.75, 0.55, 1, 0.8}, montana = {1, 1, 0.95, 0.9}}
    local sc = SOL[s.region] or {1, 0.95, 0.8, 1}
    if s.estacion == "otono" then sc = {1, 0.72, 0.4, 1.1} elseif s.estacion == "invierno" then sc = {0.95, 0.97, 1, 0.75} end
    local sx, sy = G.proyectar(c.x - 120, c.y + 70, c.z - 160)
    if sx and sx > -80 and sx < w + 80 and sy > -80 and sy < yh + 20 then
        local img = PA.Historia.imgBrillo()
        lg.setBlendMode("add")
        lg.setColor(sc[1] * 0.35 * sc[4], sc[2] * 0.3 * sc[4], sc[3] * 0.25 * sc[4], 1)
        lg.draw(img, sx, sy, 0, 5, 5, 16, 16)
        lg.setColor(sc[1] * 0.7 * sc[4], sc[2] * 0.65 * sc[4], sc[3] * 0.55 * sc[4], 1)
        lg.draw(img, sx, sy, 0, 1.6, 1.6, 16, 16)
        lg.setBlendMode("alpha")
        lg.setColor(min(1, sc[1] * 1.1), min(1, sc[2] * 1.1), min(1, sc[3] * 1.05), 1)
        lg.circle("fill", sx, sy, 7)
        if s.region == "castillo" then lg.setColor(arriba[1], arriba[2], arriba[3], 1); lg.circle("fill", sx + 3, sy - 2, 6) end
    end
    -- nubes suaves (en el castillo son nubarrones oscuros)
    if s.region == "castillo" then lg.setColor(0.2, 0.12, 0.3, 0.55) else lg.setColor(1, 1, 1, 0.35) end
    local yaw = math.atan2(dx, dz)
    for i = 0, 5 do
        local ang = i / 6 * 2 * pi
        local sx = ((ang - yaw) / (2 * pi) % 1) * w * 3 - w
        if sx > -60 and sx < w + 60 then
            local cy = yh * (0.25 + (i % 3) * 0.18)
            lg.ellipse("fill", sx, cy, 34 + (i % 2) * 14, 7)
            lg.ellipse("fill", sx + 18, cy - 4, 20, 6)
        end
    end
    lg.setColor(1, 1, 1, 1)
end

-- elementos animados de la sala (llamas, portal, interruptores)
local llama, chispa
function W3.dibujarAnimado(s, t)
    llama = llama or Mo.hacer("llama", function(b)
        b:tubo(0, 0, 0, 0.16, 0, 0.45, 0, 0, H("ff7a1a"), 6)
        b:tubo(0, 0, 0, 0.09, 0, 0.3, 0, 0, H("ffe04a"), 5)
    end)
    chispa = chispa or Mo.hacer("chispaP", function(b) b:octaedro(0, 0, 0, 0.06, 0.08, H("c8a0ff")) end)
    if s.antorchas then
        G.brillo(1.8)
        for k, enc in pairs(s.antorchas) do
            if enc then
                local x, y = k:match("(%d+),(%d+)")
                local cx, cz = tonumber(x) - 0.5, tonumber(y) - 0.5
                G.dibujar(llama, cx, 0.72, cz, t * 3, 1 + sin(t * 17 + cx) * 0.15, 1 + sin(t * 23 + cz) * 0.2, 1)
                PA.Historia.brillo(cx, 0.95, cz, 0.9 + sin(t * 13 + cx) * 0.1, {1, 0.6, 0.25}, 0.8)
            end
        end
        G.brillo(1)
    end
    for _, q in ipairs(s.brillos or {}) do
        PA.Historia.brillo(q[1], q[2], q[3], q[4] * (0.9 + sin(t * 2 + q[1]) * 0.1), q[5], 0.6)
    end
    PA.Historia.motas(s, t)
    -- partes que se mueven: aspas del molino, bote que se mece, chorros de la cascada
    for _, a in ipairs(s.anim or {}) do
        if a[1] == "aspas" then
            G.dibujar(aspasMalla(), a[2], a[3], a[4], 0, 1, 1, 1, 0, t * 0.7)
        elseif a[1] == "bote" then
            G.dibujar(boteMalla(), a[2], sin(t * 1.6) * 0.03 - 0.05, a[4], 0.5, 1, 1, 1, sin(t * 1.3) * 0.04, sin(t * 1.1) * 0.05)
        elseif a[1] == "cascada" then
            local m = chorroMalla()
            for i = 0, 9 do
                local k = (t * 0.9 + i * 0.37) % 1
                local xx = a[2] - 0.6 + i * 0.13
                G.dibujar(m, xx, (1 - k) * (a[3] - 0.9), a[4] + 0.05 + k * 0.2, 0, 1, 1 + (i % 3) * 0.2, 1)
            end
            for i = 0, 2 do
                PA.Historia.brillo(a[2] - 0.5 + i * 0.5, 0.25 + sin(t * 3 + i) * 0.05, a[4] + 0.45, 0.45, {0.9, 0.95, 1}, 0.35)
            end
        end
    end
    -- arena del jefe: oscura, con luces de color del templo en las esquinas
    if s.jefe and s.pal and s.pal.acento then
        local c = s.pal.acento
        for i = 0, 3 do
            local qx, qz = (i % 2 == 0) and 2.5 or 17.5, (i < 2) and 2.5 or 11.5
            PA.Historia.brillo(qx, 1.4, qz, 2.6 + sin(t * 1.5 + i) * 0.2, c, 0.32)
        end
        PA.Historia.brillo(10, 0.2, 7, 5, c, 0.12)
    end
    if s.portal then
        local cx, cz = s.portal[1] - 0.5, s.portal[2] - 0.5
        PA.Historia.brillo(cx, 0.6, cz, 1.2, {0.6, 0.4, 1}, 0.5)
        G.brillo(1.6)
        for i = 0, 7 do
            local a = t * 2 + i / 8 * 2 * pi
            G.dibujar(chispa, cx + cos(a) * 0.4, 0.3 + sin(t * 3 + i) * 0.25 + i * 0.05, cz + sin(a) * 0.4, t, 1)
        end
        G.brillo(1)
    end
end

-- dibujar la sala: el borde que queda entre la camara y Maximo no se dibuja
function W3.dibujar(s, cortar)
    G.dibujar(s.malla, 0, 0, 0, 0, 1)
    local c = G.cam
    for lado, m in pairs(s.mallaLados or {}) do
        local ocultar = cortar and ((lado == "S" and c.z > 13.3) or (lado == "N" and c.z < 0.7) or (lado == "E" and c.x > 19.3) or (lado == "O" and c.x < 0.7))
        if not ocultar then G.dibujar(m, 0, 0, 0, 0, 1) end
    end
end

return W3
