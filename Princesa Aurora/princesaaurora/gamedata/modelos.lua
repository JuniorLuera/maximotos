-- Modelos 3D low-poly: personajes, enemigos, jefes, objetos (todo hecho en codigo)
local Mo = {}
local G = require("g3d")
local D = require("dibujo3d")
local H = D.hex
local sin, cos, pi, abs, min, max, floor = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor

local cache = {}
local function hacer(nombre, fn)
    if cache[nombre] == nil then
        local b = G.nuevo()
        fn(b)
        cache[nombre] = b:malla() or false
    end
    return cache[nombre] or nil
end
Mo.hacer = hacer

-- direccion (texto) a giro
local YAW = {abajo = 0, arriba = pi, der = pi / 2, izq = -pi / 2}
function Mo.yaw(e) return e.ang or YAW[e.dir or "abajo"] or 0 end

-- posicion de un pivote local girado
local function pivote(x, y, z, yaw, ox, oy, oz)
    local c, s = cos(yaw), sin(yaw)
    return x + c * ox + s * oz, y + oy, z - s * ox + c * oz
end
Mo.pivote = pivote

-- ===================================================== humanoides (ver figuras.lua)
local Fg = require("figuras")
Mo.Fg = Fg
function Mo.humanoide(clave) return Fg.figura(clave) end
Mo.espadaMalla = Fg.espada
function Mo.dibujarHumanoide(m, o) return Fg.dibujar(m, o) end
function Mo.persona(id) return Fg.figura(id) end

-- ===================================================== sombra
local sombraM
function Mo.sombra(x, z, r, y)
    sombraM = sombraM or hacer("sombra", function(b) b:disco(0, 0, 0, 1, 1, {0, 0, 0.08, 0.16}, 10, 0.16) end)
    G.dibujar(sombraM, x, (y or 0) + 0.025, z, 0, r, 1, r)
end

-- ===================================================== enemigos (sombreado suave, texturas, caras)
local M = {}
local PE = G.puntoElip
local BLANCO, NEGRO = H("ffffff"), H("1c1626")
local function osc(c, k) return D.mezcla(c, {0, 0, 0}, k) end
local function cla(c, k) return D.mezcla(c, {1, 1, 1}, k) end
-- par de ojos sobre un elipsoide: blanco, pupila y brillito; enojado = cejas en V
local function ojos(b, x, y, z, rx, ry, rz, sep, lat, w, h, pupila, enojado, ceja)
    for lado = -1, 1, 2 do
        local lon = pi / 2 + lado * sep
        local px, py, pz, nx, ny, nz = PE(x, y, z, rx, ry, rz, lon, lat, 0.006)
        b:calco(px, py, pz, nx, ny, nz, G.elipse(w, h, 8), BLANCO)
        px, py, pz = PE(x, y, z, rx, ry, rz, lon - lado * 0.05, lat - 0.03, 0.01)
        b:calco(px, py, pz, nx, ny, nz, G.elipse(w * 0.55, h * 0.6, 6), pupila or NEGRO)
        px, py, pz = PE(x, y, z, rx, ry, rz, lon - lado * 0.02, lat + 0.04, 0.013)
        b:calco(px, py, pz, nx, ny, nz, G.elipse(w * 0.2, h * 0.2, 4), BLANCO)
        if enojado then
            px, py, pz, nx, ny, nz = PE(x, y, z, rx, ry, rz, lon, lat + h / ry * 1.25, 0.012)
            b:calco(px, py, pz, nx, ny, nz, {-w * 1.2, -h * 0.18, w * 1.2, -h * 0.18, w * 1.2, h * 0.18, -w * 1.2, h * 0.18}, ceja or NEGRO, -lado * 0.45)
        end
    end
end
local function boca(b, x, y, z, rx, ry, rz, lat, w, h, c, dientes)
    local px, py, pz, nx, ny, nz = PE(x, y, z, rx, ry, rz, pi / 2, lat, 0.007)
    local pts = {}
    for i = 0, 6 do local a = pi + i / 6 * pi; pts[#pts + 1] = cos(a) * w; pts[#pts + 1] = sin(a) * h end
    b:calco(px, py, pz, nx, ny, nz, pts, c or H("5a1a2a"))
    if dientes then
        for i = -1, 1, 2 do
            local qx, qy, qz = PE(x, y, z, rx, ry, rz, pi / 2 + i * w / rx * 0.5, lat, 0.01)
            b:calco(qx, qy, qz, nx, ny, nz, {-w * 0.14, 0, w * 0.14, 0, 0, -h * 0.6}, BLANCO)
        end
    end
end
-- pata de dos tramos (cadera -> rodilla -> punta)
local function pata(b, x0, y0, z0, x1, y1, z1, x2, y2, z2, r, c)
    b:tubo(x0, y0, z0, r, x1, y1, z1, r * 0.8, c, 4)
    b:tubo(x1, y1, z1, r * 0.8, x2, y2, z2, r * 0.25, c, 4)
end

M.babosa = function(b, c)
    c = c or H("b8d84a")
    -- charco ancho y plano, con rastro de baba detras
    b:calco(0, 0.012, -0.5, 0, 1, 0, G.elipse(0.22, 0.32, 8), cla(c, 0.35))
    b:torno({{0, 0.0}, {0.0, 0.46, nil, 0, 1}, {0.06, 0.47, nil, 0, 1}, {0.14, 0.38, nil, 0, 0.4}, {0.22, 0.22}, {0.26, 0.0}}, c, 14, {kz = 0.85, ondas = 0.04, k = 5})
    -- caparazon en espiral sobre la espalda
    b:textura("madera", 0.2)
    b:elipsoide(0, 0.27, -0.1, 0.17, 0.15, 0.17, H("c87a3a"), 8, 5, {pinta = function(nx, ny, nz) return (math.sin(math.atan2(nz, nx) * 2 + ny * 5) > 0.3) and H("8a4a1a") or H("d8904a") end})
    b:textura(nil)
    for k = 0, 2 do b:elipsoide(-0.25 + k * 0.24, 0.17, -0.25 + (k % 2) * 0.12, 0.04, 0.04, 0.04, cla(c, 0.6), 5, 3) end
    -- ojos en antenas
    for i = -1, 1, 2 do
        b:tubo(i * 0.1, 0.12, 0.22, 0.035, i * 0.17, 0.42, 0.28, 0.025, c, 5)
        b:elipsoide(i * 0.17, 0.46, 0.28, 0.065, 0.07, 0.065, BLANCO, 6, 4)
        b:elipsoide(i * 0.16, 0.47, 0.335, 0.032, 0.038, 0.016, NEGRO, 5, 2)
        b:calco(i * 0.15, 0.49, 0.352, 0, 0, 1, G.elipse(0.01, 0.01, 4), BLANCO)
    end
    b:calco(0, 0.1, 0.35, 0, 0.3, 1, {-0.07, 0, 0.07, 0, 0.05, -0.025, -0.05, -0.025}, osc(c, 0.55))
end
M.aranita = function(b)
    local c, p = H("4a3a5a"), H("2a1a3a")
    b:textura("pelo", 0.15)
    b:elipsoide(0, 0.24, -0.18, 0.24, 0.2, 0.26, c, 8, 5, {ku = 3})
    b:elipsoide(0, 0.2, 0.12, 0.16, 0.13, 0.15, osc(c, 0.1), 7, 4)
    b:textura(nil)
    b:calco(0, 0.42, -0.18, 0, 1, -0.3, {-0.06, 0.05, 0.06, 0.05, 0.0, -0.09}, H("e84a4a"))
    for i = -1, 1, 2 do
        for k = 0, 3 do
            local zz = 0.17 - k * 0.12
            pata(b, i * 0.1, 0.22, zz, i * 0.32, 0.36, zz + (k - 1.5) * 0.08, i * 0.46, 0.0, zz + (k - 1.5) * 0.16, 0.028, p)
        end
    end
    for i = -1, 1, 2 do
        for k = 0, 1 do
            b:elipsoide(i * (0.05 + k * 0.05), 0.25 + k * 0.035, 0.25, 0.03, 0.03, 0.02, H("ff3a3a"), 4, 2)
        end
        b:tubo(i * 0.04, 0.15, 0.25, 0.02, i * 0.03, 0.08, 0.3, 0, H("e8e0d0"), 3)
    end
end
M.murcielago = function(b)
    local c = H("4a2a6a")
    b:textura("pelo", 0.12)
    b:elipsoide(0, 0, 0, 0.17, 0.18, 0.16, c, 8, 5, {ku = 3})
    b:textura(nil)
    ojos(b, 0, 0, 0, 0.17, 0.18, 0.16, 0.38, 0.15, 0.045, 0.05, H("c02a2a"), true, c)
    boca(b, 0, 0, 0, 0.17, 0.18, 0.16, -0.3, 0.06, 0.03, H("3a0a1a"), true)
    for i = -1, 1, 2 do
        b:tubo(i * 0.09, 0.12, 0, 0.055, i * 0.15, 0.32, -0.02, 0, c, 4)
        b:calco(i * 0.11, 0.2, 0.025, 0, 0, 1, {-0.02, -0.05, 0.02, -0.05, 0, 0.07}, H("e88aa8"))
    end
    for i = -1, 1, 2 do b:tubo(i * 0.06, -0.15, 0, 0.02, i * 0.07, -0.24, 0.03, 0, H("2a1a3a"), 3) end
end
M.ala = function(b)
    local c, h = H("6a4a8a"), H("3a2a4a")
    -- membrana con tres dedos
    local P = {{0, 0, 0}, {0.22, 0.12, -0.05}, {0.48, 0.05, -0.08}, {0.42, -0.12, 0.05}, {0.28, -0.08, 0.1}, {0.14, -0.1, 0.12}}
    for i = 2, #P - 1 do
        b:triS({P[1][1], P[1][2], P[1][3], 0, 1, 0.2, c}, {P[i][1], P[i][2], P[i][3], 0, 1, 0.2, c}, {P[i + 1][1], P[i + 1][2], P[i + 1][3], 0, 1, 0.2, osc(c, 0.1)})
    end
    b:tubo(0, 0, 0, 0.018, 0.22, 0.12, -0.05, 0.012, h, 3)
    b:tubo(0.22, 0.12, -0.05, 0.012, 0.48, 0.05, -0.08, 0, h, 3)
    b:tubo(0.22, 0.12, -0.05, 0.01, 0.42, -0.12, 0.05, 0, h, 3)
    b:tubo(0.22, 0.12, -0.05, 0.01, 0.28, -0.08, 0.1, 0, h, 3)
end
M.hongo = function(b)
    local tallo = H("f4e6c8")
    b:textura("tela", 0.2)
    b:torno({{0, 0.13}, {0.06, 0.15}, {0.22, 0.13}, {0.32, 0.11}}, tallo, 8)
    b:textura(nil)
    ojos(b, 0, 0.17, 0, 0.14, 0.17, 0.14, 0.42, 0.05, 0.035, 0.045, NEGRO, true, H("8a5a3a"))
    boca(b, 0, 0.17, 0, 0.14, 0.17, 0.14, -0.4, 0.04, 0.025)
    for i = -1, 1, 2 do b:elipsoide(i * 0.08, 0.02, 0.05, 0.06, 0.035, 0.08, osc(tallo, 0.1), 5, 3) end
    local gc = H("d84a3a")
    b:elipsoide(0, 0.3, 0, 0.36, 0.26, 0.36, gc, 10, 4, {lat0 = -0.25, tapa = true})
    for i = 0, 5 do
        local a = i / 6 * 2 * pi + 0.3
        local lat = (i % 2 == 0) and 0.55 or 0.25
        local x, y, z, nx, ny, nz = PE(0, 0.3, 0, 0.36, 0.26, 0.36, a, lat, 0.005)
        b:calco(x, y, z, nx, ny, nz, G.elipse(0.06, 0.06, 6), BLANCO)
    end
    local x, y, z, nx, ny, nz = PE(0, 0.3, 0, 0.36, 0.26, 0.36, 0, pi / 2, 0.005)
    b:calco(x, y, z, 0, 1, 0, G.elipse(0.07, 0.07, 6), BLANCO)
end
M.escarabajo = function(b)
    local c, p = H("2a7a8a"), H("1a2a30")
    b:textura("metal", 0.3)
    b:elipsoide(0, 0.14, -0.04, 0.36, 0.3, 0.42, c, 10, 4, {lat0 = 0, tapa = true, ku = 3})
    b:textura(nil)
    b:calco(0, 0.45, -0.04, 0, 1, 0, {-0.012, -0.4, 0.012, -0.4, 0.012, 0.38, -0.012, 0.38}, osc(c, 0.5))
    b:calco(-0.14, 0.38, 0.05, -0.3, 1, 0.2, G.elipse(0.06, 0.12, 6), cla(c, 0.5))
    b:elipsoide(0, 0.17, 0.38, 0.18, 0.14, 0.13, H("1a3a4a"), 7, 4)
    ojos(b, 0, 0.17, 0.38, 0.18, 0.14, 0.13, 0.55, 0.15, 0.035, 0.04, H("ffd23a"), true, H("0a1a20"))
    b:tubo(0, 0.24, 0.48, 0.05, 0, 0.36, 0.58, 0.035, H("ffd23a"), 5)
    b:tubo(0, 0.36, 0.58, 0.035, 0, 0.5, 0.52, 0, H("ffd23a"), 5)
    for i = -1, 1, 2 do
        for k = -1, 1 do
            local zz = k * 0.2
            pata(b, i * 0.25, 0.12, zz, i * 0.42, 0.2, zz + 0.04, i * 0.5, 0, zz + 0.08, 0.03, p)
        end
    end
end
M.pico = function(b)
    -- capullo de cardo espinoso (los petalos van aparte y se abren para disparar)
    local c, v = H("6a9a3a"), H("4a7a2a")
    b:textura("hojas", 0.25)
    b:torno({{0, 0.08}, {0.05, 0.2}, {0.2, 0.28}, {0.38, 0.25}, {0.5, 0.14}, {0.56, 0.0}}, c, 10, {ondas = 0.05, k = 8})
    b:textura(nil)
    -- espinas
    for r = 0, 2 do
        for i = 0, 6 do
            local a = i / 7 * 2 * pi + r * 0.45
            local y = 0.13 + r * 0.14
            local rr = (r == 1) and 0.28 or 0.24
            b:tubo(cos(a) * rr, y, sin(a) * rr, 0.025, cos(a) * (rr + 0.13), y + 0.05, sin(a) * (rr + 0.13), 0, H("f0e6b0"), 3)
        end
    end
    ojos(b, 0, 0.3, 0, 0.27, 0.25, 0.27, 0.42, 0.05, 0.05, 0.06, NEGRO, true, osc(v, 0.4))
    -- corona morada de cardo arriba (centro de la flor)
    b:textura("pelo", 0.1)
    b:elipsoide(0, 0.56, 0, 0.13, 0.07, 0.13, H("b04ad0"), 8, 3)
    b:textura(nil)
    b:elipsoide(0, 0.0, 0, 0.3, 0.05, 0.3, v, 8, 2)
end
M.petalo = function(b)
    local c, f = H("9ac85a"), H("e08af0")
    for lado = 1, -1, -2 do
        b:triS({-0.14 * lado, 0, 0, 0, 0.4, lado, c}, {0.14 * lado, 0, 0, 0, 0.4, lado, c}, {0.1 * lado, 0.2, 0.03, 0, 0.4, lado, f})
        b:triS({-0.14 * lado, 0, 0, 0, 0.4, lado, c}, {0.1 * lado, 0.2, 0.03, 0, 0.4, lado, f}, {-0.1 * lado, 0.2, 0.03, 0, 0.4, lado, f})
        b:triS({-0.1 * lado, 0.2, 0.03, 0, 0.4, lado, f}, {0.1 * lado, 0.2, 0.03, 0, 0.4, lado, f}, {0, 0.32, 0.04, 0, 0.4, lado, f})
    end
    b:tubo(0, 0.3, 0.04, 0.012, 0, 0.42, 0.06, 0, H("f0e6b0"), 3)
end
M.fantasma = function(b)
    local c = H("eef2ff")
    b:torno({{0, 0.3, nil, 0, 1}, {0.1, 0.29, nil, 0, 1}, {0.3, 0.26, nil, 0, 0.3}, {0.5, 0.25, nil, 0, 0}, {0.65, 0.2}, {0.75, 0.1}, {0.79, 0}}, c, 10, {ondas = 0.15, k = 5})
    local x, y, z = 0, 0.5, 0
    ojos(b, x, y, z, 0.25, 0.28, 0.25, 0.35, 0.15, 0.05, 0.08, H("2a2a5a"))
    local px, py, pz, nx, ny, nz = PE(x, y, z, 0.25, 0.28, 0.25, pi / 2, -0.3, 0.008)
    b:calco(px, py, pz, nx, ny, nz, G.elipse(0.05, 0.06, 7), H("2a2a5a"))
    for i = -1, 1, 2 do b:elipsoide(i * 0.28, 0.4, 0.06, 0.09, 0.06, 0.06, c, 6, 3) end
end
M.cangrejo = function(b)
    local c = H("e8603a")
    b:textura("roca", 0.4)
    b:elipsoide(0, 0.2, 0, 0.36, 0.2, 0.28, c, 10, 5, {ku = 3})
    b:textura(nil)
    for i = -1, 1, 2 do
        b:tubo(i * 0.28, 0.2, 0.12, 0.05, i * 0.42, 0.24, 0.26, 0.05, c, 5)
        b:elipsoide(i * 0.45, 0.26, 0.32, 0.13, 0.1, 0.12, c, 7, 4)
        b:tubo(i * 0.45, 0.28, 0.4, 0.05, i * 0.5, 0.34, 0.55, 0, cla(c, 0.2), 4)
        b:tubo(i * 0.45, 0.22, 0.4, 0.04, i * 0.42, 0.2, 0.52, 0, cla(c, 0.2), 4)
        for k = -1, 1 do pata(b, i * 0.25, 0.14, k * 0.12, i * 0.42, 0.2, k * 0.14, i * 0.52, 0, k * 0.16, 0.025, osc(c, 0.3)) end
        b:tubo(i * 0.1, 0.32, 0.14, 0.025, i * 0.12, 0.48, 0.16, 0.025, c, 4)
        b:elipsoide(i * 0.12, 0.52, 0.16, 0.055, 0.06, 0.055, BLANCO, 6, 3)
        b:elipsoide(i * 0.12, 0.53, 0.205, 0.028, 0.035, 0.018, NEGRO, 4, 2)
    end
    boca(b, 0, 0.2, 0, 0.36, 0.2, 0.28, -0.1, 0.07, 0.03)
end
M.bolanieve = function(b)
    b:textura("nieve", 0.5)
    b:elipsoide(0, 0, 0, 1, 1, 1, H("f4f8ff"), 10, 7, {ku = 4, kv = 2})
    b:textura(nil)
    ojos(b, 0, 0, 0, 1, 1, 1, 0.33, 0.2, 0.17, 0.22, H("2a3a5a"), true, H("6a8aaa"))
    boca(b, 0, 0, 0, 1, 1, 1, -0.3, 0.25, 0.12, H("4a6a9a"), true)
end
M.salamandra = function(b)
    local c, v = H("f08a2a"), H("ffd23a")
    b:textura("cuero", 0.2)
    b:elipsoide(0, 0.16, -0.02, 0.17, 0.13, 0.34, c, 9, 5, {pinta = function(nx, ny) return (ny < -0.4) and v or c end})
    b:elipsoide(0, 0.22, 0.36, 0.15, 0.12, 0.17, c, 8, 5)
    b:tubo(0, 0.14, -0.3, 0.1, 0, 0.12, -0.55, 0.06, c, 6)
    b:tubo(0, 0.12, -0.55, 0.06, 0.08, 0.1, -0.82, 0, c, 5)
    b:textura(nil)
    ojos(b, 0, 0.22, 0.36, 0.15, 0.12, 0.17, 0.6, 0.35, 0.04, 0.045, H("1a1a1a"), true, osc(c, 0.4))
    boca(b, 0, 0.22, 0.36, 0.15, 0.12, 0.17, -0.25, 0.07, 0.025, H("6a1a0a"))
    for i = 0, 3 do b:tubo(0, 0.27, 0.15 - i * 0.12, 0.035, 0, 0.36, 0.13 - i * 0.12, 0, H("ff4a1a"), 4) end
    for i = -1, 1, 2 do for k = -1, 1, 2 do
        pata(b, i * 0.14, 0.12, k * 0.17, i * 0.26, 0.12, k * 0.2, i * 0.3, 0, k * 0.24, 0.035, c)
    end end
end
M.ojopiedra = function(b)
    b:textura("ladrillo", 0.8)
    b:caja(-0.42, 0, -0.42, 0.42, 0.8, 0.42, H("9a90a0"))
    b:textura("piedra", 0.5)
    b:caja(-0.46, 0.76, -0.46, 0.46, 0.9, 0.46, H("7a7080"))
    b:caja(-0.46, 0, -0.46, 0.46, 0.08, 0.46, H("6a6070"))
    b:textura(nil)
end
M.ojoAbierto = function(b)
    b:elipsoide(0, 0, 0, 0.22, 0.17, 0.08, BLANCO, 8, 5)
    b:elipsoide(0, 0, 0.06, 0.1, 0.1, 0.05, H("d02a4a"), 7, 3)
    b:elipsoide(0, 0, 0.1, 0.045, 0.06, 0.02, NEGRO, 5, 2)
    b:calco(0.03, 0.04, 0.122, 0, 0, 1, G.elipse(0.018, 0.018, 4), BLANCO)
end
M.ojoCerrado = function(b)
    b:elipsoide(0, 0, 0, 0.22, 0.04, 0.07, H("5a5060"), 8, 3)
    for i = -2, 2 do b:tubo(i * 0.07, -0.02, 0.06, 0.01, i * 0.08, -0.08, 0.08, 0, H("2a2030"), 3) end
end
M.escudoCab = function(b)
    b:textura("metal", 0.3)
    b:torno({{-0.26, 0}, {-0.22, 0.12}, {0.0, 0.2}, {0.2, 0.2}, {0.24, 0}}, H("7a7a98"), 8, {kz = 0.25, x = 0, z = 0})
    b:textura(nil)
    b:octaedro(0, 0.0, 0.06, 0.07, 0.09, H("d04aff"))
end

function Mo.malla(nombre, extra)
    local k = nombre .. (extra and tostring(extra) or "")
    return hacer("e_" .. k, function(b) M[nombre](b, extra) end)
end

local COLB = {}
local function colorBabosa()
    local verde = (PA.sala and PA.sala.region == "bosque")
    return verde and H("b8d84a") or H("8ad09a")
end

function Mo.dibujarEnemigo(e)
    local x, z = e.x / 16, e.y / 16
    local yaw = Mo.yaw(e)
    local t = e.t or 0
    local tp = e.tipo
    local parpadeo = e.inv and e.inv > 0 and floor(e.inv * 30) % 2 == 0
    if parpadeo then G.brillo(2.2) end
    if tp == "babosa" then
        Mo.sombra(x, z, 0.38)
        local sq = 1 + sin(t * 8) * 0.1
        G.dibujar(Mo.malla("babosa", colorBabosa()), x, 0, z, yaw, 1 / sq, sq, 1 / sq)
    elseif tp == "aranita" then
        Mo.sombra(x, z, 0.35)
        G.dibujar(Mo.malla("aranita"), x, abs(sin(t * 16)) * 0.03, z, yaw + sin(t * 20) * 0.1, 1)
    elseif tp == "murcielago" then
        local y = 0.45 + (e.despierto and (0.4 + sin(t * 6) * 0.1) or 0.2)
        Mo.sombra(x, z, 0.25)
        G.dibujar(Mo.malla("murcielago"), x, y, z, yaw, 1)
        local al = e.despierto and sin(t * 25) * 0.8 or 0.9
        local w = Mo.malla("ala")
        local c, s = cos(yaw), sin(yaw)
        G.dibujar(w, x + c * 0.12, y + 0.02, z - s * 0.12, yaw, 1, 1, 1, 0, al)
        G.dibujar(w, x - c * 0.12, y + 0.02, z + s * 0.12, yaw + pi, 1, 1, 1, 0, al)
    elseif tp == "hongo" then
        Mo.sombra(x, z, 0.38 - (e.alto or 0) * 0.01)
        local sq = ((e.alto or 0) > 0) and 1.1 or (1 - abs(sin(t * 3)) * 0.06)
        G.dibujar(Mo.malla("hongo"), x, (e.alto or 0) / 16, z, yaw, 1 / sq, sq, 1 / sq)
    elseif tp == "escarabajo" then
        Mo.sombra(x, z, 0.5)
        local corre = e.modo == "carga"
        G.dibujar(Mo.malla("escarabajo"), x, abs(sin(t * (corre and 30 or 12))) * 0.03, z, yaw, 1, 1, 1, corre and 0.08 or 0)
    elseif tp == "pico" then
        Mo.sombra(x, z, 0.4)
        -- abre los petalos justo antes de disparar espinas
        local ab = (e.tiro and e.tiro < 0.45) and min(1, (0.45 - e.tiro) * 4) or ((e.tiro and e.tiro > 1.9) and 0.6 or 0)
        local inf = 1 + ab * 0.08
        G.dibujar(Mo.malla("pico"), x, 0, z, yaw, inf, 1 / inf, inf)
        local pm = Mo.malla("petalo")
        for i = 0, 4 do
            local a = yaw + i / 5 * 2 * pi
            local px, py, pz = pivote(x, 0, z, a, 0, 0.48, 0.12)
            G.dibujar(pm, px, py, pz, a, 1, 1, 1, -0.4 + ab * 1.4)
        end
    elseif tp == "fantasma" then
        local a = e.alfa or 1
        if a > 0.15 then
            love.graphics.setColor(1, 1, 1, a * 0.49)
            G.dibujar(Mo.malla("fantasma"), x, 0.2 + sin(t * 3) * 0.1, z, yaw, 1, 1, 1, 0, sin(t * 2) * 0.08)
            love.graphics.setColor(1, 1, 1, 1)
        end
    elseif tp == "esqueleto" then
        Mo.sombra(x, z, 0.3)
        Mo.dibujarHumanoide(Mo.persona("esqueleto"), {x = x, y = (e.alto or 0) / 16, z = z, yaw = yaw, t = t, anda = true, escala = 0.95})
    elseif tp == "cangrejo" then
        Mo.sombra(x, z, 0.5)
        G.dibujar(Mo.malla("cangrejo"), x, abs(sin(t * 18)) * 0.02, z, yaw + ((e.ciclo or 0) > 0 and sin(t * 20) * 0.1 or 0), 1)
    elseif tp == "bolanieve" then
        local r = (e.tam or 4) / 16 * 1.3
        Mo.sombra(x, z, r)
        G.dibujar(Mo.malla("bolanieve"), x, r, z, yaw, r, r, r, sin(t * 5) * 0.25)
    elseif tp == "salamandra" then
        Mo.sombra(x, z, 0.45)
        G.dibujar(Mo.malla("salamandra"), x, 0, z, yaw + sin(t * 8) * 0.08, 1)
    elseif tp == "ojopiedra" then
        G.dibujar(Mo.malla("ojopiedra"), x, 0, z, 0, 1)
        local j = PA.jug
        local yo = math.atan2(j.x / 16 - x, j.y / 16 - z)
        local ex, ey, ez = pivote(x, 0.45, z, yo, 0, 0, 0.43)
        if e.abierto then G.brillo(1.25) end
        G.dibujar(Mo.malla(e.abierto and "ojoAbierto" or "ojoCerrado"), ex, ey, ez, yo, 1)
        if e.abierto then G.brillo(1) end
    elseif tp == "caballero" then
        Mo.sombra(x, z, 0.38)
        Mo.dibujarHumanoide(Mo.persona("caballero"), {x = x, z = z, yaw = yaw, t = t, anda = true, escala = 1.05, espada = 4})
        local hx, hy, hz = pivote(x, 0, z, yaw, 0.2, 0.55, 0.28)
        G.dibujar(Mo.malla("escudoCab"), hx, hy, hz, yaw, 1.1)
    end
    if parpadeo then G.brillo(1) end
end

-- ===================================================== NPCs
-- ===================================================== gente del pueblo: oficios y objetos
local ACCION = {herrero = "martillar", pescador = "pescar", tendera = "barrer", tenderapasado = "barrer",
    marinera = "catalejo", nomada = "farol", yeti = "estirar", joven = "practica"}
local METAL = {0.55, 0.56, 0.62, G.A_METAL}
local function enMano(mano, malla, pitch, yaw, roll)
    if mano then G.dibujarM(malla, Fg.mul(mano, G.matriz(0, 0, 0, yaw or 0, pitch or 0, roll or 0))) end
end
local function posMano(mano) return mano[4], mano[8], mano[12] end
local P = {}
function P.martillo()
    return hacer("np_martillo", function(b)
        b:textura("madera", 0.1)
        b:tubo(0, 0.05, 0, 0.016, 0, -0.26, 0, 0.018, H("8a5a30"), 5)
        b:textura(nil)
        b:caja(-0.035, -0.3, -0.07, 0.035, -0.24, 0.07, METAL)
    end)
end
function P.yunque()
    return hacer("np_yunque", function(b)
        b:textura("madera", 0.2)
        b:cilindro(0, 0, 0, 0.16, 0.22, 0.14, 8, H("6a4424"), true)
        b:textura(nil)
        b:caja(-0.08, 0.22, -0.06, 0.08, 0.3, 0.06, H("3a3a42"))
        b:caja(-0.13, 0.3, -0.1, 0.13, 0.37, 0.1, METAL)
        b:tubo(0.13, 0.335, 0, 0.035, 0.24, 0.345, 0, 0.004, METAL, 5)
        -- pieza al rojo vivo
        b:caja(-0.07, 0.37, -0.025, 0.07, 0.395, 0.025, {1, 0.45, 0.15, G.A_EMISIVO})
    end)
end
function P.cana()
    return hacer("np_cana", function(b)
        b:textura("madera", 0.1)
        b:tubo(0, 0.08, 0, 0.016, 0, -1.25, 0, 0.006, H("b08850"), 4)
        b:textura(nil)
        b:elipsoide(0, -0.1, 0.025, 0.03, 0.03, 0.03, H("5a5a62"), 5, 3)
    end)
end
function P.hilo()
    return hacer("np_hilo", function(b) b:tubo(0, 0, 0, 0.004, 0, 1, 0, 0.004, H("f0f0f0"), 3) end)
end
function P.corcho()
    return hacer("np_corcho", function(b)
        b:elipsoide(0, 0.03, 0, 0.035, 0.03, 0.035, H("ff3a3a"), 6, 3, {pinta = function(nx, ny) return ny > 0.2 and H("ffffff") or H("ff3a3a") end})
        b:disco(0, 0.004, 0, 0.09, 0.09, {0.8, 0.9, 1, 0.45}, 10)
    end)
end
function P.cubeta()
    return hacer("np_cubeta", function(b)
        b:textura("madera", 0.2)
        b:cilindro(0, 0, 0, 0.1, 0.17, 0.12, 8, H("8a6034"), false)
        b:textura(nil)
        b:disco(0, 0.15, 0, 0.11, 0.11, {0.3, 0.55, 0.8, G.A_AGUA}, 8)
        b:elipsoide(0.02, 0.17, 0, 0.06, 0.025, 0.02, H("a8c0d8"), 5, 3)
        b:tubo(-0.12, 0.17, 0, 0.006, 0.12, 0.17, 0, 0.006, H("5a5a62"), 3)
    end)
end
function P.escoba()
    return hacer("np_escoba", function(b)
        b:textura("madera", 0.1)
        b:tubo(0, 0.1, 0, 0.014, 0, -0.62, 0, 0.014, H("a87a48"), 4)
        b:textura("carrizo", 0.3)
        b:tubo(0, -0.6, 0, 0.03, 0, -0.8, 0, 0.09, H("e0c060"), 7, {tapa1 = true})
        b:textura(nil)
        b:tubo(0, -0.64, 0, 0.034, 0, -0.66, 0, 0.04, H("c0403a"), 7)
    end)
end
function P.catalejo()
    return hacer("np_catalejo", function(b)
        b:tubo(0, 0, -0.02, 0.022, 0, 0, 0.12, 0.022, H("6a4020"), 7)
        b:tubo(0, 0, 0.12, 0.018, 0, 0, 0.24, 0.017, {0.85, 0.7, 0.3, G.A_METAL}, 7)
        b:disco(0, 0, 0.241, 0.016, 0.016, {0.7, 0.9, 1, G.A_EMISIVO}, 6)
    end)
end
function P.farol()
    return hacer("np_farol", function(b)
        b:tubo(0, 0, 0, 0.005, 0, -0.06, 0, 0.005, H("3a3a3a"), 3)
        b:cilindro(0, -0.08, 0, 0.05, -0.06, 0.02, 6, {0.75, 0.6, 0.3, G.A_METAL}, true)
        b:cilindro(0, -0.2, 0, 0.045, -0.08, 0.045, 6, {1, 0.8, 0.35, G.A_EMISIVO}, false)
        b:cilindro(0, -0.22, 0, 0.055, -0.2, 0.055, 6, {0.75, 0.6, 0.3, G.A_METAL}, true)
    end)
end
function P.monigote()
    return hacer("np_monigote", function(b)
        b:textura("madera", 0.15)
        b:tubo(0, 0, 0, 0.03, 0, 0.95, 0, 0.025, H("8a6034"), 5)
        b:tubo(-0.28, 0.7, 0, 0.022, 0.28, 0.7, 0, 0.022, H("8a6034"), 4)
        b:textura("tela", 0.4)
        b:elipsoide(0, 0.62, 0, 0.15, 0.2, 0.12, H("c8a860"), 7, 5)
        b:elipsoide(0, 0.92, 0, 0.11, 0.11, 0.1, H("d8c080"), 7, 4)
        b:textura(nil)
        for i = -1, 1 do b:tubo(i * 0.05, 1.0, 0, 0.012, i * 0.09, 1.08, 0.02, 0.004, H("e8d080"), 3) end
        b:tubo(-0.13, 0.62, 0.1, 0.01, 0.13, 0.62, 0.1, 0.01, H("c0403a"), 3)
        b:calco(0, 0.94, 0.1, 0, 0, 1, G.elipse(0.05, 0.05, 6), H("c0403a"))
    end)
end
local EXTRAS = {}
EXTRAS.herrero = function(x, z, yaw, md, mi, ac)
    local ax, ay, az = pivote(x, 0, z, yaw, -0.12, 0, 0.45)
    G.dibujar(P.yunque(), ax, 0, az, yaw, 1)
    PA.Historia.brillo(ax, 0.4, az, 0.25, {1, 0.5, 0.2}, 0.5)
    enMano(md, P.martillo(), -1.5)
    if ac == "martillar" then
        local c = (G.tiempo * 1.3 + x * 1.7 + z * 0.9) % 1
        if c > 0.64 and c < 0.76 then
            local k = 1 - abs(c - 0.7) / 0.06
            PA.Historia.brillo(ax, 0.42, az, 0.22 * k, {1, 0.75, 0.35}, k * 0.55)
            for i = 1, 3 do
                local a = (G.tiempo * 37 + i * 2.1) % (2 * pi)
                PA.Historia.brillo(ax + cos(a) * 0.18 * k, 0.45 + i * 0.05 * k, az + sin(a) * 0.18 * k, 0.04, {1, 0.7, 0.2}, 1)
            end
        end
    end
end
EXTRAS.pescador = function(x, z, yaw, md, mi, ac)
    local bx, _, bz = pivote(x, 0, z, yaw, 0.3, 0, 0.05)
    G.dibujar(P.cubeta(), bx, 0, bz, yaw, 1)
    if not md then return end
    if ac == "pescar" then
        enMano(md, P.cana(), -0.3)
        local m = Fg.mul(md, G.matriz(0, 0, 0, 0, -0.3, 0))
        local tx, ty, tz = m[2] * -1.25 + m[4], m[6] * -1.25 + m[8], m[10] * -1.25 + m[12]
        local fl = sin(G.tiempo * 2.3 + x) * 0.015
        G.dibujar(P.hilo(), tx, fl, tz, 0, 1, max(0.05, ty - fl), 1)
        G.dibujar(P.corcho(), tx, fl, tz, 0, 1)
    else
        enMano(md, P.cana(), 0.3)
    end
end
EXTRAS.tendera = function(x, z, yaw, md, mi, ac) enMano(md, P.escoba(), ac == "barrer" and 0.15 or 0.15) end
EXTRAS.tenderapasado = EXTRAS.tendera
EXTRAS.marinera = function(x, z, yaw, md, mi, ac, fig)
    if ac == "catalejo" then
        local p = fig.p
        local esc = fig.s.escala or 1
        local hx, hy, hz = pivote(x, 0, z, yaw, -0.045 * esc, (p.cuello + 0.13) * esc, 0.13 * esc)
        G.dibujar(P.catalejo(), hx, hy, hz, yaw + 0.05, 1)
    elseif mi then
        enMano(mi, P.catalejo(), pi / 2)
    end
end
EXTRAS.nomada = function(x, z, yaw, md, mi)
    if not mi then return end
    local hx, hy, hz = posMano(mi)
    G.dibujar(P.farol(), hx, hy, hz, G.tiempo, 1, 1, 1, sin(G.tiempo * 2 + x) * 0.15, 0)
    PA.Historia.brillo(hx, hy - 0.14, hz, 0.4, {1, 0.75, 0.35}, 0.55 + sin(G.tiempo * 9) * 0.08)
end
EXTRAS.joven = function(x, z, yaw)
    local mx, _, mz = pivote(x, 0, z, yaw, 0, 0, 0.75)
    G.dibujar(P.monigote(), mx, 0, mz, yaw + pi, 1)
end
EXTRAS.espiritu = function(x, z, yaw)
    local t = G.tiempo
    PA.Historia.brillo(x, 0.9, z, 0.7, {0.6, 1, 0.75}, 0.35)
    for i = 1, 4 do
        local a = t * 1.3 + i * pi / 2
        PA.Historia.brillo(x + cos(a) * 0.45, 0.6 + sin(t * 2 + i) * 0.25, z + sin(a) * 0.45, 0.06, {0.8, 1, 0.85}, 0.9)
    end
end

function Mo.dibujarNPC(e)
    local x, z = e.x / 16, e.y / 16
    local yaw = Mo.yaw(e)
    if e.perro then
        Mo.sombra(x, z, 0.38)
        G.dibujar(hacer("perro", function(b)
            local c, o2 = H("c08a4a"), H("f0e0c8")
            b:textura("pelo", 0.15)
            b:elipsoide(0, 0.3, -0.02, 0.17, 0.16, 0.3, c, 8, 5, {pinta = function(nx, ny) return (ny < -0.3) and o2 or c end})
            b:elipsoide(0, 0.48, 0.3, 0.15, 0.14, 0.15, c, 8, 5)
            b:elipsoide(0, 0.43, 0.44, 0.08, 0.065, 0.08, o2, 6, 3)
            for i = -1, 1, 2 do
                b:elipsoide(i * 0.13, 0.5, 0.26, 0.05, 0.11, 0.07, H("6a4024"), 5, 3)
                for k = -1, 1, 2 do
                    b:tubo(i * 0.1, 0.24, k * 0.18, 0.045, i * 0.1, 0.03, k * 0.18 + 0.02, 0.04, c, 5)
                    b:elipsoide(i * 0.1, 0.025, k * 0.18 + 0.04, 0.045, 0.025, 0.06, o2, 5, 2)
                end
            end
            b:tubo(0, 0.36, -0.3, 0.045, 0, 0.55, -0.42, 0.015, c, 5)
            b:textura(nil)
            b:elipsoide(0, 0.47, 0.515, 0.03, 0.025, 0.02, H("1a1a1a"), 4, 2)
            for i = -1, 1, 2 do
                local x2, y2, z2, nx, ny, nz = G.puntoElip(0, 0.48, 0.3, 0.15, 0.14, 0.15, pi / 2 + i * 0.4, 0.2, 0.006)
                b:calco(x2, y2, z2, nx, ny, nz, G.elipse(0.03, 0.035, 6), H("1a1a1a"))
                b:calco(x2, y2 + 0.01, z2 + 0.004, nx, ny, nz, G.elipse(0.01, 0.01, 4), H("ffffff"))
            end
            b:calco(0, 0.38, 0.47, 0, -0.4, 1, {-0.02, 0, 0.02, 0, 0, -0.05}, H("e86a7a"))
        end), x, abs(sin(e.t * 6)) * 0.05, z, yaw, 1)
        return
    end
    local m = Mo.persona(e.tipo)
    local flota = (e.tipo == "espiritu") and (0.25 + sin(e.t * 3) * 0.1) or 0
    Mo.sombra(x, z, 0.32)
    -- la gente mira a Maximo cuando esta cerca
    local j = PA.jug
    local mira
    if j then
        local dx, dz = j.x / 16 - x, j.y / 16 - z
        if dx * dx + dz * dz < 16 then mira = math.atan2(dx, dz) end
    end
    -- (antes) Mo.dibujarHumanoide(m, {x = x, y = flota, z = z, yaw = yaw, t = e.t, anda = false, mira = mira, flota = flota > 0})
    -- ahora cada quien hace lo suyo (y cuando Maximo se acerca, para y lo mira)
    local o = {x = x, y = flota, z = z, yaw = yaw, t = e.t, anda = false, mira = mira, flota = flota > 0}
    local ac = ACCION[e.tipo]
    if mira and ac ~= "saltar" then ac = nil end
    if e.tipo == "nina" or e.tipo == "ninapasado" then
        if mira then ac = "saludar" else o.y = abs(sin(G.tiempo * 7 + x)) * 0.1; o.flota = true end
    end
    if ac == "practica" then
        local c = (G.tiempo * 0.9 + x) % 1.5
        if c < 0.85 then o.ataque = c end
        o.espada = 1
        ac = nil
    end
    o.accion = ac
    local md, mi = Mo.dibujarHumanoide(m, o)
    local extra = EXTRAS[e.tipo]
    if extra then extra(x, z, yaw, md, mi, ac, m) end
end

-- ===================================================== proyectiles y objetos
local function malla(n, fn) return hacer(n, fn) end
function Mo.dibujarProy(e)
    local x, z = e.x / 16, e.y / 16
    local y = 0.5 + (e.alto or 0) / 16
    local t = e.tipo
    if t == "piedra" then
        Mo.sombra(x, z, 0.08)
        G.dibujar(malla("piedra", function(b) b:esfera(0, 0, 0, 0.07, 0.07, 0.07, H("a0a0a8"), 5, 3) end), x, y, z, 0, 1)
    elseif t == "semilla" then
        Mo.sombra(x, z, 0.08)
        G.dibujar(malla("semilla", function(b) b:esfera(0, 0, 0, 0.09, 0.07, 0.09, H("8a5a2a"), 5, 3) end), x, y, z, 0, 1)
    elseif t == "hueso" then
        G.dibujar(malla("hueso", function(b) b:caja(-0.15, -0.03, -0.03, 0.15, 0.03, 0.03, H("f0f0e0")); b:esfera(-0.16, 0, 0, 0.05, 0.05, 0.05, H("f0f0e0"), 4, 2); b:esfera(0.16, 0, 0, 0.05, 0.05, 0.05, H("f0f0e0"), 4, 2) end), x, y, z, e.t * 12, 1)
    elseif t == "fuego" then
        G.brillo(1.6)
        G.dibujar(malla("fuego", function(b) b:esfera(0, 0, 0, 0.15, 0.15, 0.15, H("ff8a2a"), 6, 3); b:esfera(0, 0, 0.05, 0.09, 0.09, 0.09, H("ffe04a"), 5, 3) end), x, y, z, e.t * 8, 1)
        G.brillo(1)
    elseif t == "burbuja" then
        love.graphics.setColor(1, 1, 1, 0.35)
        G.dibujar(malla("burbuja", function(b) b:esfera(0, 0, 0, 0.15, 0.15, 0.15, H("bfe8ff"), 6, 3) end), x, y, z, 0, 1)
        love.graphics.setColor(1, 1, 1, 1)
    elseif t == "orbe" or t == "reflejo" then
        local r = e.chico and 0.13 or 0.22
        G.brillo(1.5)
        local n = (t == "reflejo") and "orbeR" or "orbe"
        G.dibujar(malla(n, function(b) b:esfera(0, 0, 0, 1, 1, 1, (t == "reflejo") and H("ffe04a") or H("c04aff"), 6, 4) end), x, y + 0.2, z, e.t * 5, r)
        G.brillo(1)
    elseif t == "tela" then
        G.dibujar(malla("tela", function(b) b:octaedro(0, 0, 0, 0.18, 0.12, H("f0f0ff")) end), x, y, z, e.t * 4, 1)
    elseif t == "hielo" then
        local sz = (e.sy or e.y) / 16
        Mo.sombra(x, sz, 0.3)
        if e.cae then
            G.dibujar(malla("carambano", function(b) b:cilindro(0, 0, 0, 0, 0.6, 0.18, 5, H("cfeaff")) end), x, max(0, (e.objY - e.y) / 16 * 0.8), sz, 0, 1)
        end
    elseif t == "bumeran" then
        G.dibujar(malla("bumeran3d", function(b)
            b:caja(0, -0.02, -0.04, 0.28, 0.02, 0.04, H("e8a23a")); b:caja(-0.04, -0.02, 0, 0.04, 0.02, 0.28, H("d88a2a"))
        end), x, y, z, e.t * 18, 1)
    elseif t == "gancho" then
        local j = PA.jug
        local jx, jz = j.x / 16, j.y / 16
        local c = malla("eslabon", function(b) b:caja(-0.03, -0.03, -0.03, 0.03, 0.03, 0.03, H("9aa0b0")) end)
        for i = 1, 6 do
            local f = i / 7
            G.dibujar(c, jx + (x - jx) * f, 0.5, jz + (z - jz) * f, 0, 1)
        end
        G.dibujar(malla("punta", function(b) b:octaedro(0, 0, 0, 0.1, 0.12, H("dfe8f0")) end), x, 0.5, z, e.t * 10, 1)
    end
end

function Mo.gema(c)
    return hacer("gema" .. c[1] .. c[2], function(b) b:octaedro(0, 0, 0, 0.12, 0.2, c) end)
end
function Mo.corazonM()
    return hacer("corazon3d", function(b)
        local c = H("f0283a")
        b:esfera(-0.08, 0.05, 0, 0.1, 0.1, 0.07, c, 6, 3); b:esfera(0.08, 0.05, 0, 0.1, 0.1, 0.07, c, 6, 3)
        b:cilindro(0, 0.04, 0, 0.17, -0.16, 0, 6, c, false, 0, 0.07, 0)
    end)
end
function Mo.icono3d(id)
    if id == "honda" then return hacer("i_honda", function(b) b:caja(-0.03, -0.2, -0.03, 0.03, 0.05, 0.03, H("8a5a2a")); b:caja(-0.15, 0.05, -0.03, 0.15, 0.1, 0.03, H("8a5a2a")); b:caja(-0.15, 0.1, -0.03, -0.1, 0.25, 0.03, H("8a5a2a")); b:caja(0.1, 0.1, -0.03, 0.15, 0.25, 0.03, H("8a5a2a")) end)
    elseif id == "bumeran" then return hacer("i_bum", function(b) b:caja(0, -0.03, -0.04, 0.3, 0.03, 0.04, H("e8a23a")); b:caja(-0.04, -0.03, 0, 0.04, 0.03, 0.3, H("d88a2a")) end)
    elseif id == "gancho" then return hacer("i_gan", function(b) b:caja(-0.04, -0.2, -0.04, 0.04, 0.15, 0.04, H("9aa0b0")); b:octaedro(0, 0.22, 0, 0.1, 0.1, H("dfe8f0")) end)
    elseif id == "botas" then return hacer("i_bot", function(b) b:caja(-0.08, -0.2, -0.08, 0.08, 0.1, 0.08, H("8a4a2a")); b:caja(-0.08, -0.2, 0.08, 0.08, -0.1, 0.22, H("8a4a2a")); b:caja(-0.12, 0, -0.04, -0.08, 0.08, 0.06, H("ffffff")) end)
    elseif id == "bombas" then return hacer("i_bom", function(b) b:esfera(0, 0, 0, 0.18, 0.18, 0.18, H("3a3a5a"), 6, 4); b:caja(-0.03, 0.15, -0.03, 0.03, 0.26, 0.03, H("c8a070")) end)
    elseif id == "lampara" then return hacer("i_lam", function(b) b:cilindro(0, -0.15, 0, 0.12, 0.1, 0.1, 6, H("ffd23a")); b:caja(-0.13, -0.2, -0.13, 0.13, -0.15, 0.13, H("b08a3a")); b:caja(-0.1, 0.1, -0.1, 0.1, 0.15, 0.1, H("b08a3a")) end)
    elseif id == "cetro" then return hacer("i_cet", function(b) b:cilindro(0, -0.3, 0, 0.03, 0.2, 0.03, 4, H("8a6a3a")); b:octaedro(0, 0.3, 0, 0.1, 0.12, H("9adfff")); b:octaedro(0.1, 0.22, 0, 0.05, 0.06, H("ff7fb6")); b:octaedro(-0.1, 0.22, 0, 0.05, 0.06, H("ff8a2a")) end)
    elseif id == "reloj" then return hacer("i_rel", function(b) b:cilindro(0, -0.05, 0, 0.2, 0.05, 0.2, 8, H("ffcf3a")); b:cilindro(0, 0.05, 0, 0.16, 0.07, 0.16, 8, H("fff8e0")) end)
    elseif id == "llave" or id == "llavejefe" then
        local c = (id == "llave") and H("ffd23a") or H("ff5a3a")
        return hacer("i_" .. id, function(b) b:cilindro(0, 0.1, 0, 0.08, 0.16, 0.08, 6, c); b:caja(-0.025, -0.2, -0.025, 0.025, 0.1, 0.025, c); b:caja(0.025, -0.18, -0.02, 0.08, -0.14, 0.02, c) end)
    elseif id == "mapa" then return hacer("i_map", function(b) b:caja(-0.18, -0.12, -0.02, 0.18, 0.12, 0.02, H("f0e0b0")) end)
    elseif id == "espada" then return Fg.espada(1)
    end
    return Mo.gema(H("c88aff"))
end

function Mo.dibujarItem(e)
    if e.vida and e.vida < 2.5 and floor(e.vida * 10) % 2 == 0 then return end
    local x, z = e.x / 16, e.y / 16
    local t = e.t or 0
    local y = 0.25 + sin(t * 4) * 0.05
    local tp = e.tipo
    Mo.sombra(x, z, 0.15)
    if tp == "gema1" then G.dibujar(Mo.gema(H("4ad04a")), x, y, z, t * 3, 1)
    elseif tp == "gema5" then G.dibujar(Mo.gema(H("4a8aff")), x, y, z, t * 3, 1)
    elseif tp == "gema20" then G.dibujar(Mo.gema(H("ff4a6a")), x, y, z, t * 3, 1.4)
    elseif tp == "corazon" then G.dibujar(Mo.corazonM(), x, y + 0.1, z, t * 2, 1)
    elseif tp == "bomba" then G.dibujar(Mo.icono3d("bombas"), x, y, z, 0, 0.8)
    elseif tp == "contenedor" then G.brillo(1.3); G.dibujar(Mo.corazonM(), x, y + 0.4, z, t * 2, 2.2); G.brillo(1)
    elseif tp == "cristal" then G.brillo(1.4); G.dibujar(Mo.gema(H("c88aff")), x, y + 0.5, z, t * 2, 2.5); G.brillo(1)
    elseif tp == "premio" then G.brillo(1.3); G.dibujar(Mo.icono3d(e.id), x, y + 0.5, z, t * 2, 2); G.brillo(1)
    elseif tp == "llave" or tp == "llavejefe" then G.dibujar(Mo.icono3d(tp), x, y + 0.2, z, t * 2, 1.5)
    end
end

function Mo.dibujarBomba(e)
    local x, z = e.x / 16, e.y / 16
    local s = 1 + ((e.mecha < 0.6) and sin(e.t * 40) * 0.12 or 0)
    Mo.sombra(x, z, 0.25)
    if e.mecha < 0.6 and floor(e.t * 20) % 2 == 0 then G.brillo(2) end
    G.dibujar(Mo.icono3d("bombas"), x, 0.2, z, 0, s * 1.2)
    G.brillo(1)
end

-- ===================================================== jefes (sombreado suave, texturas, caras, animaciones)
local J = {}
-- Tejedora Sombria: arana tejedora gigante
J.tejedoraCuerpo = function(b)
    local c, c2, rosa = H("3a2a5a"), H("4a3a6a"), H("e05aa8")
    b:textura("pelo", 0.25)
    b:elipsoide(0, 1.0, -0.5, 0.85, 0.72, 0.95, c, 12, 7, {ku = 3, pinta = function(nx, ny, nz)
        if ny > 0.35 and math.abs(nx) < 0.18 then return rosa end
        if ny > 0.2 and (math.floor((nz + 1) * 4) % 2 == 0) and math.abs(nx) < 0.6 then return H("5a3a7a") end
        return c end})
    b:elipsoide(0, 0.95, 0.5, 0.52, 0.44, 0.5, c2, 10, 6, {ku = 2})
    b:textura(nil)
    -- media luna rosa en el lomo (dibujo propio)
    local luna = {}
    for i = 0, 8 do local a = -1.2 + i / 8 * 2.4; luna[#luna + 1] = math.sin(a) * 0.3; luna[#luna + 1] = math.cos(a) * 0.3 - 0.05 end
    for i = 8, 0, -1 do local a = -1.0 + i / 8 * 2.0; luna[#luna + 1] = math.sin(a) * 0.2; luna[#luna + 1] = math.cos(a) * 0.2 + 0.02 end
    b:calco(0, 1.71, -0.55, 0, 1, 0, luna, H("ff8ad0"))
    -- cara: dos ojos grandes + cuatro chicos
    ojos(b, 0, 0.95, 0.5, 0.52, 0.44, 0.5, 0.32, 0.3, 0.1, 0.11, H("e02a4a"), true, H("1a0a2a"))
    for i = -1, 1, 2 do
        for k = 0, 1 do
            local px, py, pz, nx, ny, nz = PE(0, 0.95, 0.5, 0.52, 0.44, 0.5, pi / 2 + i * (0.6 + k * 0.28), 0.55 - k * 0.12, 0.01)
            b:calco(px, py, pz, nx, ny, nz, G.elipse(0.045, 0.045, 6), H("ff4a6a"))
        end
        -- colmillos y palpos
        b:tubo(i * 0.14, 0.72, 0.9, 0.07, i * 0.1, 0.42, 1.02, 0.0, H("e8e0f0"), 5)
        b:tubo(i * 0.28, 0.75, 0.88, 0.06, i * 0.36, 0.45, 1.15, 0.04, c2, 5)
    end
    -- hilera (de donde sale la tela)
    b:elipsoide(0, 0.75, -1.38, 0.12, 0.1, 0.12, rosa, 6, 3)
end
J.pata = function(b)
    local c, k = H("2a1a3a"), H("5a3a7a")
    b:textura("pelo", 0.2)
    b:tubo(0, 0, 0, 0.1, 0.75, 0.55, 0, 0.08, c, 6)
    b:elipsoide(0.75, 0.55, 0, 0.1, 0.1, 0.1, k, 6, 3)
    b:tubo(0.75, 0.55, 0, 0.08, 1.15, -0.92, 0, 0.02, c, 6)
    b:textura(nil)
    b:tubo(1.0, 0.0, 0, 0.065, 1.06, -0.25, 0, 0.055, H("e05aa8"), 5)
end
J.ojoGrande = function(b)
    b:elipsoide(0, 0, 0, 0.32, 0.27, 0.16, BLANCO, 10, 6)
    b:elipsoide(0, 0, 0.1, 0.15, 0.15, 0.08, H("e02a2a"), 8, 4)
    b:elipsoide(0, 0, 0.15, 0.07, 0.1, 0.04, NEGRO, 6, 3)
    b:calco(0.05, 0.06, 0.195, 0, 0, 1, G.elipse(0.03, 0.03, 5), BLANCO)
end
-- Coralon: cangrejo de coral gigante
J.coralon = function(b)
    local c = H("e8603a")
    b:textura("roca", 0.5)
    b:elipsoide(0, 0.7, 0, 1.45, 0.62, 1.05, c, 14, 6, {lat0 = -0.6, tapa = true, ku = 3, pinta = function(nx, ny) return (ny < -0.1) and H("f4c8a0") or c end})
    b:textura(nil)
    -- corales y percebes sobre el caparazon
    local function rama(x, z, h, col)
        b:tubo(x, 1.0, z, 0.1, x, 1.0 + h, z, 0.06, col, 5, {tapa1 = true})
        b:tubo(x, 1.0 + h * 0.5, z, 0.06, x + 0.25, 1.0 + h * 0.85, z + 0.05, 0.03, col, 4, {tapa1 = true})
        b:tubo(x, 1.0 + h * 0.6, z, 0.05, x - 0.2, 1.0 + h * 0.9, z - 0.05, 0.03, col, 4, {tapa1 = true})
    end
    rama(-0.5, -0.2, 0.75, H("ff8ad0")); rama(0.35, -0.35, 0.6, H("ffb03a")); rama(0.0, 0.1, 0.5, H("c06aff"))
    for i = 0, 5 do
        local a = i * 1.1
        b:torno({{0, 0.09}, {0.08, 0.06}, {0.09, 0.03}}, H("e8e0d0"), 6, {x = math.cos(a) * 0.95, z = math.sin(a) * 0.6 - 0.1, tapa1 = false})
    end
    -- ojos en antenas
    for i = -1, 1, 2 do
        b:tubo(i * 0.35, 1.0, 0.65, 0.07, i * 0.42, 1.6, 0.72, 0.06, c, 5)
        b:elipsoide(i * 0.42, 1.7, 0.72, 0.16, 0.17, 0.16, BLANCO, 8, 5)
        b:elipsoide(i * 0.4, 1.72, 0.85, 0.08, 0.09, 0.04, NEGRO, 6, 3)
        b:calco(i * 0.38, 1.76, 0.895, 0, 0, 1, G.elipse(0.025, 0.025, 4), BLANCO)
        b:calco(i * 0.42, 1.86, 0.84, 0, 0.6, 0.8, {-0.16, -0.03, 0.16, -0.03, 0.16, 0.03, -0.16, 0.03}, H("4a1a0a"), -i * 0.4)
        for k = -1, 1 do pata(b, i * 1.1, 0.55, k * 0.4, i * 1.7, 0.75, k * 0.5, i * 1.95, 0, k * 0.55, 0.08, osc(c, 0.25)) end
    end
    boca(b, 0, 0.7, 0, 1.45, 0.62, 1.05, 0.05, 0.25, 0.08, H("5a1a1a"), true)
end
J.pinza = function(b)
    local c = H("e8603a")
    b:textura("roca", 0.5)
    b:tubo(0, 0, 0, 0.16, 0, 0.1, 0.55, 0.18, c, 6)
    b:elipsoide(0, 0.12, 0.8, 0.36, 0.32, 0.38, c, 9, 5)
    b:tubo(0.12, 0.12, 1.05, 0.16, 0.22, 0.12, 1.6, 0.0, cla(c, 0.2), 6)
    b:textura(nil)
end
J.dedo = function(b)
    local c = cla(H("e8603a"), 0.2)
    b:textura("roca", 0.5)
    b:tubo(0, 0, 0, 0.13, -0.1, 0, 0.55, 0.0, c, 6)
    b:textura(nil)
end
J.coralonPanza = function(b)
    local c = H("f4c8a0")
    b:textura("arena", 0.4)
    b:elipsoide(0, 0.5, 0, 1.45, 0.55, 1.05, c, 14, 6, {lat0 = -0.5, tapa = true})
    b:textura(nil)
    for k = -2, 2 do b:calco(0, 1.05 - math.abs(k) * 0.08, k * 0.32, 0, 1, 0.2 * k, {-0.9 + math.abs(k) * 0.2, -0.02, 0.9 - math.abs(k) * 0.2, -0.02, 0.9 - math.abs(k) * 0.2, 0.02, -0.9 + math.abs(k) * 0.2, 0.02}, H("c89a70")) end
    for i = -1, 1, 2 do for k = -1, 1 do
        pata(b, i * 0.9, 0.9, k * 0.4, i * 1.3, 1.5, k * 0.45, i * 1.1, 1.9, k * 0.5, 0.08, H("c8502a"))
    end end
end
-- Golem de Escarcha: rocas de hielo con corona de carambanos
J.golem = function(b)
    local hielo, roca, nieve = H("a8d0ec"), H("7a90a8"), H("f4f8ff")
    b:textura("roca", 0.6)
    for i = -1, 1, 2 do b:elipsoide(i * 0.48, 0.42, 0, 0.36, 0.45, 0.36, roca, 8, 5) end
    b:textura("hielo", 0.6)
    b:elipsoide(0, 1.55, 0, 1.0, 0.85, 0.66, hielo, 12, 7, {pinta = function(nx, ny) return (ny > 0.55) and nieve or hielo end})
    b:textura("roca", 0.5)
    b:elipsoide(0, 2.55, 0.05, 0.48, 0.4, 0.42, H("b8d4ea"), 10, 6, {pinta = function(nx, ny) return (ny > 0.45) and nieve or H("b8d4ea") end})
    b:textura("nieve", 0.4)
    for i = -1, 1, 2 do b:elipsoide(i * 0.95, 2.1, 0, 0.42, 0.32, 0.42, nieve, 8, 4, {lat0 = -0.2, tapa = true}) end
    b:textura(nil)
    -- carambanos (corona)
    for i = -2, 2 do b:tubo(i * 0.18, 2.82 - math.abs(i) * 0.06, -0.05, 0.08, i * 0.24, 3.25 - math.abs(i) * 0.12, -0.05, 0, H("e0f6ff"), 4) end
    -- cara: ceja de roca y ojos que brillan
    b:tubo(-0.38, 2.68, 0.36, 0.06, 0.38, 2.68, 0.36, 0.06, roca, 5)
    for i = -1, 1, 2 do
        local px, py, pz, nx, ny, nz = PE(0, 2.55, 0.05, 0.48, 0.4, 0.42, pi / 2 + i * 0.35, 0.08, 0.01)
        b:calco(px, py, pz, nx, ny, nz, {-0.1, -0.04, 0.1, -0.04, 0.08, 0.05, -0.08, 0.06}, H("4ae0ff"), -i * 0.2)
    end
    local px, py, pz, nx, ny, nz = PE(0, 2.55, 0.05, 0.48, 0.4, 0.42, pi / 2, -0.45, 0.01)
    b:calco(px, py, pz, nx, ny, nz, {-0.16, 0, 0.16, 0, 0.12, -0.05, -0.12, -0.05}, H("2a3a5a"))
end
J.golemBrazo = function(b)
    b:textura("hielo", 0.6)
    b:elipsoide(0, -0.2, 0, 0.32, 0.4, 0.32, H("a8d0ec"), 8, 4)
    b:tubo(0, -0.45, 0, 0.26, 0, -1.15, 0.05, 0.3, H("98c0e0"), 7)
    b:textura("roca", 0.4)
    b:elipsoide(0, -1.45, 0.05, 0.45, 0.38, 0.45, H("8aa0b8"), 9, 5)
    b:textura(nil)
    for i = -1, 1 do b:tubo(i * 0.18, -1.3, 0.42, 0.06, i * 0.2, -1.55, 0.48, 0.05, H("6a8098"), 4) end
end
J.placa = function(b)
    b:textura("piedra", 0.4)
    b:torno({{-0.38, 0.0}, {-0.35, 0.3}, {0.35, 0.3}, {0.38, 0.0}}, H("6a7a90"), 6, {kz = 0.3})
    b:textura(nil)
    for i = -1, 1, 2 do for k = -1, 1, 2 do b:elipsoide(i * 0.18, k * 0.22, 0.09, 0.035, 0.035, 0.02, H("c8d0d8"), 4, 2) end end
end
J.nucleo = function(b)
    b:textura("hielo", 0.3)
    b:octaedro(0, 0, 0, 0.35, 0.45, H("4ae0ff"))
    b:textura(nil)
    b:octaedro(0, 0, 0, 0.18, 0.55, H("e0ffff"))
end
-- Serpiente de Arena
J.anillo = function(b)
    local c, v = H("d8a050"), H("f0d8a0")
    b:textura("cuero", 0.35)
    b:elipsoide(0, 0, 0, 1, 0.85, 1, c, 10, 6, {pinta = function(nx, ny, nz) return (nz > 0.6) and v or c end})
    b:textura(nil)
    b:tubo(0, 0.75, -0.55, 0.16, 0, 1.15, -0.75, 0, H("8a4a2a"), 4)
end
J.anillo2 = function(b)
    local c, v = H("b07a30"), H("e8c888")
    b:textura("cuero", 0.35)
    b:elipsoide(0, 0, 0, 1, 0.85, 1, c, 10, 6, {pinta = function(nx, ny, nz) return (nz > 0.6) and v or c end})
    b:textura(nil)
    b:tubo(0, 0.75, -0.55, 0.16, 0, 1.15, -0.75, 0, H("8a4a2a"), 4)
end
J.cabezaSerp = function(b)
    local c = H("d8a050")
    b:textura("cuero", 0.3)
    b:elipsoide(0, 0, 0, 0.62, 0.45, 0.75, c, 11, 6)
    b:elipsoide(0, -0.12, 0.55, 0.42, 0.25, 0.4, H("e8b860"), 9, 4)
    b:textura(nil)
    -- abanico de cresta detras de la cabeza
    for i = -3, 3 do
        local a = i * 0.32
        b:triS({0, 0.2, -0.3, 0, 0.3, -1, H("c84a2a")}, {math.sin(a - 0.13) * 0.95, 0.3 + math.cos(a - 0.13) * 0.7, -0.55, 0, 0.3, -1, H("ff8a3a")},
            {math.sin(a + 0.13) * 0.95, 0.3 + math.cos(a + 0.13) * 0.7, -0.55, 0, 0.3, -1, H("ff8a3a")})
        b:triS({0, 0.2, -0.3, 0, 0.3, 1, H("c84a2a")}, {math.sin(a + 0.13) * 0.95, 0.3 + math.cos(a + 0.13) * 0.7, -0.55, 0, 0.3, 1, H("ffb03a")},
            {math.sin(a - 0.13) * 0.95, 0.3 + math.cos(a - 0.13) * 0.7, -0.55, 0, 0.3, 1, H("ffb03a")})
    end
    ojos(b, 0, 0, 0, 0.62, 0.45, 0.75, 0.62, 0.32, 0.12, 0.1, H("ff4a1a"), true, H("6a3a10"))
    for i = -1, 1, 2 do b:tubo(i * 0.18, -0.25, 0.8, 0.06, i * 0.16, -0.55, 0.85, 0, BLANCO, 4) end
    b:calco(0, -0.22, 0.93, 0, -0.3, 1, {-0.3, 0, 0.3, 0, 0.25, -0.05, -0.25, -0.05}, H("3a0a0a"))
    b:octaedro(0, 0.5, 0.1, 0.18, 0.25, H("ff4a3a"))
end
J.lengua = function(b)
    b:tubo(0, 0, 0, 0.035, 0, 0, 0.35, 0.03, H("e83a5a"), 4)
    for i = -1, 1, 2 do b:tubo(0, 0, 0.35, 0.03, i * 0.08, 0, 0.5, 0, H("e83a5a"), 3) end
end
J.monticulo = function(b)
    b:textura("arena", 0.5)
    b:elipsoide(0, 0, 0, 1, 0.35, 1, H("d8b070"), 10, 4, {lat0 = 0, tapa = true})
    b:textura("roca", 0.4)
    for i = 0, 4 do b:elipsoide(math.cos(i * 1.3) * 0.8, 0.08, math.sin(i * 1.3) * 0.8, 0.14, 0.1, 0.12, H("a08060"), 5, 3) end
    b:textura(nil)
end
-- Sombra (hechicero de los pasillos)
J.sombra = function(b)
    local c, c2 = H("2a1840"), H("4a2a6a")
    b:textura("tela", 0.4)
    b:torno({{0.0, 0.72, nil, 0, 1}, {0.15, 0.62, nil, 0, 0.8}, {0.7, 0.42}, {1.3, 0.3}, {1.6, 0.25}, {1.7, 0.0}}, c, 12, {ondas = 0.12, k = 7})
    -- capucha
    b:elipsoide(0, 1.95, -0.02, 0.4, 0.45, 0.4, c2, 10, 6, {pinta = function(nx, ny, nz) return (nz > 0.55 and ny < 0.5) and H("0a0412") or c2 end})
    b:tubo(0, 2.3, -0.2, 0.15, 0, 2.6, -0.55, 0, c2, 5)
    b:textura(nil)
    -- ojos amarillos dentro de la capucha
    for i = -1, 1, 2 do
        b:calco(i * 0.13, 1.93, 0.4, 0, 0, 1, {-0.08, -0.02, 0.08, -0.04, 0.07, 0.04, -0.07, 0.03}, H("ffd84a"), -i * 0.25)
    end
    -- cuello de piel y broche
    b:torno({{1.55, 0.35}, {1.68, 0.3}}, H("6a4a8a"), 10)
    b:octaedro(0, 1.52, 0.36, 0.08, 0.1, H("c04aff"))
    -- mangas con manos huesudas
    for i = -1, 1, 2 do
        b:textura("tela", 0.4)
        b:tubo(i * 0.32, 1.45, 0, 0.14, i * 0.62, 0.95, 0.22, 0.2, c, 6)
        b:textura(nil)
        b:elipsoide(i * 0.64, 0.85, 0.26, 0.09, 0.1, 0.09, H("c8c0d8"), 6, 3)
    end
end
J.baston = function(b)
    b:textura("corteza", 0.3)
    b:tubo(0, -0.95, 0, 0.04, 0, 0.75, 0, 0.05, H("4a3a2a"), 5)
    b:textura(nil)
    for i = 0, 2 do local a = i * 2.1; b:tubo(0, 0.7, 0, 0.03, math.cos(a) * 0.12, 0.95, math.sin(a) * 0.12, 0.01, H("6a4a9a"), 3) end
    b:octaedro(0, 0.92, 0, 0.12, 0.18, H("c04aff"))
end
-- Eclipse (fase 3 del Rey)
J.eclipse = function(b)
    b:textura("metal", 0.6)
    b:elipsoide(0, 0, 0, 1.6, 1.6, 1.6, H("2a1a3a"), 14, 9)
    b:textura(nil)
    -- corona de rayos con degradado
    for i = 0, 15 do
        local a = i / 16 * 2 * pi
        local l = (i % 2 == 0) and 2.5 or 2.1
        b:triS({math.cos(a - 0.12) * 1.45, math.sin(a - 0.12) * 1.45, 0.2, 0, 0, 1, H("ff8a1a")}, {math.cos(a + 0.12) * 1.45, math.sin(a + 0.12) * 1.45, 0.2, 0, 0, 1, H("ff8a1a")},
            {math.cos(a) * l, math.sin(a) * l, 0, 0, 0, 1, H("fff04a")})
        b:triS({math.cos(a + 0.12) * 1.45, math.sin(a + 0.12) * 1.45, -0.2, 0, 0, -1, H("ff8a1a")}, {math.cos(a - 0.12) * 1.45, math.sin(a - 0.12) * 1.45, -0.2, 0, 0, -1, H("ff8a1a")},
            {math.cos(a) * l, math.sin(a) * l, 0, 0, 0, -1, H("fff04a")})
    end
    -- anillo de luz
    for i = 0, 23 do
        local a0, a1 = i / 24 * 2 * pi, (i + 1) / 24 * 2 * pi
        local r0, r1 = 1.62, 1.8
        local c = H("ffd23a")
        b:triS({math.cos(a0) * r0, math.sin(a0) * r0, 0.05, 0, 0, 1, c}, {math.cos(a1) * r0, math.sin(a1) * r0, 0.05, 0, 0, 1, c}, {math.cos(a1) * r1, math.sin(a1) * r1, 0.05, 0, 0, 1, cla(c, 0.4)})
        b:triS({math.cos(a0) * r0, math.sin(a0) * r0, 0.05, 0, 0, 1, c}, {math.cos(a1) * r1, math.sin(a1) * r1, 0.05, 0, 0, 1, cla(c, 0.4)}, {math.cos(a0) * r1, math.sin(a0) * r1, 0.05, 0, 0, 1, cla(c, 0.4)})
    end
    -- parpado cerrado
    b:calco(0, 0, 1.61, 0, 0, 1, {-0.6, 0.0, 0.6, 0.0, 0.4, -0.08, -0.4, -0.08}, H("6a3a9a"))
end
J.fragmento = function(b)
    b:textura("hielo", 0.3)
    b:octaedro(0, 0, 0, 0.3, 0.35, H("8a5ac0"))
    b:textura(nil)
end

local function jm(n) return hacer("j_" .. n, function(b) J[n](b) end) end
Mo.jm = jm

-- (antes) dibujo de jefes sencillo; ahora lo reemplaza jefes3d.lua (ver el final de este archivo)
function Mo.dibujarJefe(e)
    local x, z = e.x / 16, e.y / 16
    local t = e.t
    local yaw = Mo.yaw(e)
    local j = PA.jug
    local haciaJ = math.atan2(j.x / 16 - x, j.y / 16 - z)
    local par = e.inv > 0 and floor(e.inv * 30) % 2 == 0
    if par then G.brillo(2) end
    local tp, est = e.tipo, e.estado
    if tp == "tejedora" then
        Mo.sombra(x, z, 1.6)
        local yawB = haciaJ
        local anda = est == "anda"
        local atur = est == "aturdida"
        -- se para en las patas traseras cuando abre el ojo
        local alza = (est == "ojo") and -0.22 or 0
        local y0 = atur and -0.25 or (anda and abs(sin(t * 10)) * 0.05 or sin(t * 2) * 0.03)
        G.dibujar(jm("tejedoraCuerpo"), x, y0, z, yawB, 1, 1, 1, alza, atur and sin(t * 8) * 0.06 or 0)
        local pm = jm("pata")
        for i = 1, 4 do
            for lado = -1, 1, 2 do
                local fase = t * 10 + i * 1.6 + (lado > 0 and pi or 0)
                local w = anda and sin(fase) * 0.22 or 0.03 * sin(t * 2 + i)
                local lev = anda and max(0, cos(fase)) * 0.25 or 0
                if atur then lev = 0.6 + sin(t * 14 + i) * 0.2 end
                if est == "ojo" and i == 1 then lev = 0.9 end
                local px, py, pz = pivote(x, y0, z, yawB, lado * 0.45, 0.95, 0.6 - i * 0.38)
                G.dibujar(pm, px, py, pz, yawB + (lado < 0 and pi or 0) + (i - 2.5) * 0.38 * lado + w, 1, 1, 1, 0, lev)
            end
        end
        if est == "ojo" then
            G.brillo(1.6 + sin(t * 12) * 0.4)
            local px, py, pz = pivote(x, 0, z, yawB, 0, 1.35, 1.02)
            G.dibujar(jm("ojoGrande"), px, py, pz, yawB, 1.1)
            G.brillo(1)
        end
    elseif tp == "coralon" then
        Mo.sombra(x, z, 2.0)
        if est == "volteado" then
            G.dibujar(jm("coralonPanza"), x, 0, z, 0, 1, 1, 1, 0, sin(t * 12) * 0.05)
            G.brillo(1.4 + sin(t * 10) * 0.4); G.dibujar(jm("nucleo"), x, 1.35, z, t * 2, 1); G.brillo(1)
        else
            local emb = est == "embiste"
            local roll = (est == "anda") and sin(t * 6) * 0.05 or 0
            G.dibujar(jm("coralon"), x, abs(sin(t * 6)) * 0.05, z, 0, 1, 1, 1, emb and 0.12 or 0, roll)
            -- pinzas que se abren y cierran
            local abre = emb and (0.45 + sin(t * 18) * 0.25) or (0.25 + sin(t * 4) * 0.2)
            for lado = -1, 1, 2 do
                local px, py, pz = lado * 1.25, 0.6, 0.75
                local yp = -lado * 0.25 + (emb and -lado * 0.25 or 0)
                G.dibujar(jm("pinza"), x + px, py, z + pz, yp, 1, 1, 1, emb and -0.15 or sin(t * 3 + lado) * 0.08)
                local dx, dy, dz = pivote(0, 0, 0, yp, -0.12, 0.12, 1.0)
                G.dibujar(jm("dedo"), x + px + dx, py + dy, z + pz + dz, yp - lado * abre, 1)
            end
        end
    elseif tp == "golem" then
        Mo.sombra(x, z, 1.4)
        local golpe = est == "golpe"
        local p = golpe and (1 - max(0, e.tt) / 0.7) or 0
        local sq = golpe and (1 + sin(p * pi) * 0.05) or (1 + sin(t * 2) * 0.015)
        local inclina = golpe and (p < 0.6 and -0.15 or 0.25) or 0
        G.dibujar(jm("golem"), x, 0, z, haciaJ, 1, sq, 1, inclina)
        -- brazos: levanta los dos puños y los deja caer (golpe), o balancea al andar
        for lado = -1, 1, 2 do
            local br
            if golpe then br = (p < 0.6) and (-2.6 * p / 0.6) or (-2.6 + (p - 0.6) / 0.4 * 3.2)
            else br = sin(t * 3 + lado * 1.5) * 0.25 end
            local px, py, pz = pivote(x, 0, z, haciaJ, lado * 1.2, 2.05, 0)
            G.dibujar(jm("golemBrazo"), px, py, pz, haciaJ, 1, 1, 1, br, lado * 0.12)
        end
        if e.placas > 0 then
            for i = 1, e.placas do
                local px, py, pz = pivote(x, 0, z, haciaJ, (i - 2) * 0.55, 1.5, 0.62)
                G.dibujar(jm("placa"), px, py, pz, haciaJ, 1, 1, 1, 0, (i - 2) * 0.12)
            end
        else
            G.brillo(1.5 + sin(t * 10) * 0.5)
            local px, py, pz = pivote(x, 0, z, haciaJ, 0, 1.5, 0.62)
            G.dibujar(jm("nucleo"), px, py, pz, t * 2, 1)
            G.brillo(1)
        end
    elseif tp == "serpiente" then
        if est == "bajo" then
            G.dibujar(jm("monticulo"), x, 0, z, t, 0.9 + sin(t * 8) * 0.1, 1, 0.9)
        else
            local sale = min(1, (2.6 - e.tt) * 4)
            Mo.sombra(x, z, 1.0)
            G.dibujar(jm("monticulo"), x, 0, z, 0, 1.2)
            local hx, hz = 0, 0
            for i = 0, 4 do
                hx = sin(t * 3 + i * 0.8) * 0.18 * i / 2
                hz = cos(t * 2.5 + i * 0.8) * 0.1 * i / 2
                G.dibujar(jm((i % 2 == 0) and "anillo" or "anillo2"), x + hx, i * 0.55 * sale, z + hz, haciaJ, 0.6 - i * 0.04)
            end
            local cx, cy, cz = x + sin(t * 3 + 4.0) * 0.36, 3.0 * sale, z + cos(t * 2.5 + 4.0) * 0.2
            G.brillo(1.15 + sin(t * 12) * 0.2)
            local cab = sin(t * 4) * 0.12
            G.dibujar(jm("cabezaSerp"), cx, cy, cz, haciaJ, 1, 1, 1, cab)
            G.brillo(1)
            -- lengua bifida que entra y sale
            local lx, ly, lz = pivote(cx, cy, cz, haciaJ, 0, -0.25, 0.85)
            local l = max(0, sin(t * 7))
            if l > 0.1 then G.dibujar(jm("lengua"), lx, ly, lz, haciaJ, 1, 1, l, cab) end
        end
    elseif tp == "sombra" then
        local a = e.alfa or 1
        if a > 0.1 then
            love.graphics.setColor(1, 1, 1, min(1, a) * 0.49)
            if a > 0.9 then love.graphics.setColor(1, 1, 1, 1) end
            local y = 0.3 + sin(t * 2) * 0.15
            G.dibujar(jm("sombra"), x, y, z, haciaJ, 1, 1, 1, 0, sin(t * 1.5) * 0.04)
            -- baston: lo levanta para lanzar
            local lanza = (e.tt or 1) < 0.6
            local bx, by, bz = pivote(x, y, z, haciaJ, 0.66, lanza and 1.35 or 0.95, 0.3)
            G.dibujar(jm("baston"), bx, by, bz, haciaJ, 1, 1, 1, lanza and 0.5 or 0.1, -0.1)
            love.graphics.setColor(1, 1, 1, 1)
        end
    elseif tp == "rey" then
        if e.fase == 3 then
            local y = 3.2 - (e.y - 76) / 16 * 0.9
            Mo.sombra(x, z, 1.8)
            G.dibujar(jm("eclipse"), x, y, z, 0, 1, 1, 1, 0, t * 0.3)
            if est == "abierto" then
                G.brillo(1.6 + sin(t * 12) * 0.4)
                G.dibujar(jm("ojoGrande"), x, y, z + 1.55, 0, 2)
                G.brillo(1)
            elseif est == "cae" then
                G.brillo(1.8); G.dibujar(jm("nucleo"), x, y, z + 1.6, t * 3, 1.5); G.brillo(1)
            end
            for i = 0, 3 do
                local a = t * 1.6 + i * pi / 2
                G.dibujar(jm("fragmento"), x + cos(a) * 46 / 16, 0.8 + sin(t * 4 + i) * 0.15, z + (sin(a) * 30 + 10) / 16, t * 3, 1)
            end
        else
            local alto = (e.fase == 2) and (1.5 + sin(t * 3) * 0.25) or 0
            if est == "cae" then alto = 0.2 end
            Mo.sombra(x, z, 0.6)
            local m = Mo.persona("rey")
            local yawR = (e.fase == 2) and haciaJ or yaw
            local atq = nil
            if est == "tajo" then atq = 1 - max(0, min(1, (e.tt or 0) / 0.25)) end
            Mo.dibujarHumanoide(m, {x = x, y = alto, z = z, yaw = yawR, t = t, anda = (est == "anda"), escala = 1.7, mira = haciaJ,
                espada = (e.fase == 1) and 4 or nil, ataque = atq, carga = (est == "carga"), escudo = false, flota = e.fase == 2,
                brazoArriba = (e.fase == 2 and est ~= "cae")})
        end
    end
    if par then G.brillo(1) end
end

-- jefes con detalle (esqueleto, texturas pintadas, brillos): reemplaza a Mo.dibujarJefe
require("jefes3d")(Mo, {ojos = ojos, boca = boca, pata = pata})

return Mo
