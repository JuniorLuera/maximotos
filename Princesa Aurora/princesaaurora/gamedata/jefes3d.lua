-- Jefes con detalle "nivel 64 bits": esqueleto con articulaciones (patas, pinzas, brazos), texturas pintadas
-- con sombra integrada, partes que brillan (emisivas) con halo, metal con reflejo, movimiento secundario
-- (abdomen, capa, esquirlas), particulas propias, y al morir se deshacen en luz.
-- Diseños propios de MAXIMOTO GAMES. Reemplaza a Mo.dibujarJefe de modelos.lua (que queda como "(antes)").
return function(Mo, ayuda)
local G = require("g3d")
local D = require("dibujo3d")
local H = D.hex
local sin, cos, pi, abs, min, max, floor, atan2 = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor, math.atan2
local PE = G.puntoElip
local MT = G.matriz
local ojos, boca = ayuda.ojos, ayuda.boca
local EMI, MET, MECE = G.A_EMISIVO, G.A_METAL, G.A_MECE
local BLANCO, NEGRO = H("ffffff"), H("1c1626")

local function mul(a, b)
    return {
        a[1] * b[1] + a[2] * b[5] + a[3] * b[9], a[1] * b[2] + a[2] * b[6] + a[3] * b[10], a[1] * b[3] + a[2] * b[7] + a[3] * b[11], a[1] * b[4] + a[2] * b[8] + a[3] * b[12] + a[4],
        a[5] * b[1] + a[6] * b[5] + a[7] * b[9], a[5] * b[2] + a[6] * b[6] + a[7] * b[10], a[5] * b[3] + a[6] * b[7] + a[7] * b[11], a[5] * b[4] + a[6] * b[8] + a[7] * b[12] + a[8],
        a[9] * b[1] + a[10] * b[5] + a[11] * b[9], a[9] * b[2] + a[10] * b[6] + a[11] * b[10], a[9] * b[3] + a[10] * b[7] + a[11] * b[11], a[9] * b[4] + a[10] * b[8] + a[11] * b[12] + a[12]}
end
local function pos(m, x, y, z) return m[1] * x + m[2] * y + m[3] * z + m[4], m[5] * x + m[6] * y + m[7] * z + m[8], m[9] * x + m[10] * y + m[11] * z + m[12] end
local function ce(c, a) return {c[1], c[2], c[3], a} end
local function osc(c, k) return {c[1] * k, c[2] * k, c[3] * k, c[4] or 1} end
-- sombra pintada: lo de abajo mas oscuro, lo de arriba un poco mas claro
local function ao(c, k, extra)
    k = k or 0.5
    return function(nx, ny, nz, px, py, pz)
        local base = extra and extra(nx, ny, nz, px, py, pz) or c
        local f = 1 - k * 0.5 + ny * k * 0.5
        return {base[1] * f, base[2] * f, base[3] * f, base[4] or 1}
    end
end
local function brillo(x, y, z, r, c, a) PA.Historia.brillo(x, y, z, r, c, a) end

local J = {}
local function jm(n) return Mo.hacer("j3_" .. n, function(b) J[n](b) end) end
Mo.jm3 = jm

-- ======================================================================== TEJEDORA (araña)
local TC, TC2, ROSA = H("3a2a5a"), H("4e3a72"), H("e05aa8")
J.tejCefalo = function(b)
    b:textura("quitina", 0.32)
    b:elipsoide(0, 0.95, 0.45, 0.56, 0.42, 0.56, TC2, 16, 9, {ku = 3, pinta = ao(TC2, 0.6, function(nx, ny, nz)
        if ny > 0.55 and abs(nx) < 0.12 then return ROSA end
        return TC2 end)})
    -- pedicelo hacia el abdomen
    b:tubo(0, 0.98, 0.05, 0.2, 0, 1.0, -0.12, 0.17, TC, 7)
    b:textura(nil)
    -- mancha de media luna rosa en la cabeza (dibujo propio)
    local luna = {}
    for i = 0, 8 do local a = -1.2 + i / 8 * 2.4; luna[#luna + 1] = sin(a) * 0.2; luna[#luna + 1] = cos(a) * 0.2 - 0.03 end
    for i = 8, 0, -1 do local a = -1.0 + i / 8 * 2.0; luna[#luna + 1] = sin(a) * 0.13; luna[#luna + 1] = cos(a) * 0.13 + 0.02 end
    b:calco(0, 1.375, 0.36, 0, 1, 0.15, luna, H("ff8ad0"))
    -- ocho ojitos rojos que brillan (2 grandes, 2 medianos, 4 chicos)
    local OJOS = {{0.28, 0.3, 0.085}, {0.62, 0.5, 0.06}, {0.12, 0.62, 0.045}, {0.85, 0.24, 0.045}}
    for _, o in ipairs(OJOS) do
        for lado = -1, 1, 2 do
            local px, py, pz, nx, ny, nz = PE(0, 0.95, 0.45, 0.56, 0.42, 0.56, pi / 2 + lado * o[1], o[2], 0)
            b:calco(px + nx * 0.004, py + ny * 0.004, pz + nz * 0.004, nx, ny, nz, G.elipse(o[3] * 1.35, o[3] * 1.35, 8), H("120818"))
            b:elipsoide(px + nx * o[3] * 0.3, py + ny * o[3] * 0.3, pz + nz * o[3] * 0.3, o[3], o[3], o[3], ce(H("ff2a4a"), EMI), 7, 4)
            b:calco(px + nx * o[3] * 1.28 - lado * 0.012, py + ny * o[3] * 1.28 + 0.02, pz + nz * o[3] * 1.28, nx, ny, nz, G.elipse(o[3] * 0.3, o[3] * 0.3, 4), ce(BLANCO, EMI))
        end
    end
    -- quelíceros con colmillos y palpos
    for lado = -1, 1, 2 do
        b:textura("quitina", 0.2)
        b:tubo(lado * 0.13, 0.78, 0.92, 0.1, lado * 0.12, 0.6, 1.02, 0.08, TC, 7)
        b:textura(nil)
        b:tubo(lado * 0.12, 0.6, 1.02, 0.06, lado * 0.06, 0.38, 1.08, 0.0, H("f0e8f8"), 6)
        b:tubo(lado * 0.3, 0.78, 0.86, 0.055, lado * 0.42, 0.62, 1.08, 0.045, TC2, 6)
        b:elipsoide(lado * 0.42, 0.62, 1.08, 0.06, 0.06, 0.06, ROSA, 6, 3)
        b:tubo(lado * 0.42, 0.62, 1.08, 0.045, lado * 0.38, 0.42, 1.22, 0.02, TC2, 6)
    end
end
J.tejAbdomen = function(b)
    -- centro en (0, 0.1, -0.78) respecto a la union con la cabeza
    b:textura("quitina", 0.35)
    b:elipsoide(0, 0.1, -0.8, 0.86, 0.7, 0.98, TC, 18, 10, {ku = 4, pinta = ao(TC, 0.7, function(nx, ny, nz)
        -- chevrones rosas en el lomo (alrededor del hueco del saco)
        if ny > 0.25 and abs(nx) > 0.35 and abs(nx) < 0.55 and (floor((nz + 1) * 5) % 2 == 0) then return osc(ROSA, 0.8) end
        if ny < -0.4 then return H("2a1838") end
        return TC end)})
    b:textura(nil)
    -- borde del hueco donde vive el saco de cristal
    b:calco(0, 0.79, -0.8, 0, 1, 0, G.elipse(0.33, 0.5, 12), H("1a0a24"))
    -- pelitos/púas de los costados
    for i = 0, 9 do
        local lon = (i % 2 == 0) and (0.2 + i * 0.25) or (pi - 0.2 - i * 0.25)
        local px, py, pz, nx, ny, nz = PE(0, 0.1, -0.8, 0.86, 0.7, 0.98, lon, -0.1 + (i % 3) * 0.25, 0)
        b:tubo(px, py, pz, 0.035, px + nx * 0.18, py + ny * 0.18 + 0.06, pz + nz * 0.18, 0, H("6a4a8a"), 4)
    end
    -- hileras (de donde sale la tela)
    for lado = -1, 1, 2 do b:tubo(lado * 0.07, 0.0, -1.72, 0.07, lado * 0.1, -0.05, -1.9, 0.02, ROSA, 6) end
end
J.tejValva = function(b)
    -- media concha que tapa el saco; la bisagra esta en x = 0
    b:textura("quitina", 0.25)
    b:elipsoide(0.17, 0, 0, 0.19, 0.1, 0.5, TC2, 10, 6, {lat0 = -0.3, tapa = true, pinta = ao(TC2, 0.6, function(nx, ny, nz)
        if abs(nz) > 0.7 or nx > 0.75 then return ROSA end
        return TC2 end)})
    b:textura(nil)
end
J.tejSaco = function(b)
    b:textura("venas", 0.15)
    b:elipsoide(0, 0, 0, 0.27, 0.2, 0.42, ce(H("ff7ad8"), EMI), 10, 6)
    b:textura(nil)
    local CR = {{0, 0.18, 0, 0.12, 0.22}, {0.12, 0.12, 0.2, 0.08, 0.15}, {-0.13, 0.12, -0.18, 0.08, 0.16}, {-0.1, 0.14, 0.2, 0.06, 0.12}, {0.1, 0.13, -0.22, 0.07, 0.13}}
    for _, c in ipairs(CR) do b:octaedro(c[1], c[2], c[3], c[4], c[5], ce(H("ffd8ff"), EMI)) end
end
J.tejFemur = function(b)
    b:textura("quitina", 0.22)
    b:tubo(0, 0, 0, 0.11, 0.8, 0, 0, 0.085, TC, 7, {c1 = TC2})
    b:elipsoide(0.8, 0, 0, 0.105, 0.1, 0.1, TC2, 7, 4)
    b:textura(nil)
    b:tubo(0.34, 0, 0, 0.112, 0.42, 0, 0, 0.11, ROSA, 7)
    for i = 0, 2 do b:tubo(0.2 + i * 0.22, 0.08, 0, 0.025, 0.24 + i * 0.22, 0.2, 0, 0, H("6a4a8a"), 4) end
end
J.tejTibia = function(b)
    b:textura("quitina", 0.22)
    b:tubo(0, 0, 0, 0.085, 0.9, 0, 0, 0.06, TC, 7)
    b:tubo(0.9, 0, 0, 0.06, 1.45, 0, 0, 0.015, TC, 6)
    b:textura(nil)
    b:tubo(1.0, 0, 0, 0.062, 1.08, 0, 0, 0.058, ROSA, 6)
    for i = 0, 2 do b:tubo(0.25 + i * 0.25, 0.06, 0, 0.02, 0.3 + i * 0.25, 0.16, 0, 0, H("6a4a8a"), 4) end
end

-- ======================================================================== CORALÓN (cangrejo)
local CC, CREMA = H("e8603a"), H("f4c8a0")
J.corCuerpo = function(b)
    b:textura("caparazon", 0.42)
    b:elipsoide(0, 0.75, 0, 1.5, 0.66, 1.1, CREMA, 20, 8, {lat0 = -0.5, tapa = true, ku = 3, pinta = ao(CC, 0.7, function(nx, ny, nz, px, py, pz)
        if ny < -0.15 then return CREMA end
        if ny > 0.35 and abs(nx) < 0.1 then return H("ff8a5a") end
        if sin(px * 9) * sin(pz * 8) > 0.55 and ny > 0.1 then return H("c8402a") end
        return CC end)})
    b:textura(nil)
    -- pinchos del borde de enfrente
    for i = -4, 4 do
        local px, py, pz, nx, ny, nz = PE(0, 0.75, 0, 1.5, 0.66, 1.1, pi / 2 + i * 0.19, 0.05, 0)
        b:tubo(px, py, pz, 0.07, px + nx * 0.22, py + 0.06, pz + nz * 0.22, 0, H("ffd0b0"), 5)
    end
    -- corales que crecen en la espalda
    local function rama(x, z, h, col)
        b:tubo(x, 1.2, z, 0.1, x, 1.2 + h, z, 0.06, col, 6, {tapa1 = true})
        b:tubo(x, 1.2 + h * 0.5, z, 0.06, x + 0.25, 1.2 + h * 0.85, z + 0.05, 0.03, col, 5, {tapa1 = true})
        b:tubo(x, 1.2 + h * 0.6, z, 0.05, x - 0.2, 1.2 + h * 0.95, z - 0.05, 0.03, col, 5, {tapa1 = true})
        b:elipsoide(x, 1.2 + h, z, 0.07, 0.07, 0.07, ce(D.mezcla(col, BLANCO, 0.4), EMI), 5, 3)
    end
    rama(-0.5, -0.25, 0.75, H("ff8ad0")); rama(0.35, -0.35, 0.6, H("ffb03a")); rama(0.0, 0.05, 0.5, H("c06aff")); rama(0.65, 0.2, 0.4, H("ff8ad0"))
    -- algas colgando
    for i = 0, 5 do
        local a = -2.6 + i * 0.4
        local px, py, pz = cos(a) * 1.3, 0.85, sin(a) * 0.95
        b:tubo(px, py, pz, 0.035, px * 1.05, py - 0.35, pz * 1.05, 0.01, H("3a8a4a"), 4)
    end
    for i = 0, 6 do
        local a = i * 0.95
        b:torno({{0, 0.1}, {0.09, 0.07}, {0.1, 0.035}}, H("e8e0d0"), 6, {x = cos(a) * 0.95, z = sin(a) * 0.62 - 0.1})
    end
    -- ojos en antenas: negros y brillantes (reflejo)
    for i = -1, 1, 2 do
        b:tubo(i * 0.35, 1.05, 0.7, 0.07, i * 0.42, 1.62, 0.78, 0.06, CC, 6)
        b:elipsoide(i * 0.42, 1.72, 0.78, 0.15, 0.16, 0.15, CREMA, 8, 5)
        b:elipsoide(i * 0.42, 1.74, 0.86, 0.11, 0.12, 0.09, ce(H("201828"), MET), 8, 4)
        b:calco(i * 0.42, 1.92, 0.8, 0, 0.6, 0.8, {-0.16, -0.03, 0.16, -0.03, 0.16, 0.03, -0.16, 0.03}, H("4a1a0a"), -i * 0.4)
    end
    boca(b, 0, 0.75, 0, 1.5, 0.66, 1.1, 0.05, 0.25, 0.08, H("5a1a1a"), true)
    -- barriga con su cristal (se ve cuando queda volteado)
    for k = -2, 2 do b:calco(0, 0.255 + abs(k) * 0.02, k * 0.3, 0, -1, 0, {-0.9 + abs(k) * 0.2, -0.02, 0.9 - abs(k) * 0.2, -0.02, 0.9 - abs(k) * 0.2, 0.02, -0.9 + abs(k) * 0.2, 0.02}, H("c89a70")) end
    b:textura("hielo", 0.2)
    b:octaedro(0, 0.12, 0, 0.3, 0.3, ce(H("4ae0ff"), EMI))
    b:textura(nil)
end
J.corFemur = function(b)
    b:textura("caparazon", 0.3)
    b:tubo(0, 0, 0, 0.09, 0.7, 0, 0, 0.075, CC, 6)
    b:elipsoide(0.7, 0, 0, 0.085, 0.085, 0.085, H("c8502a"), 6, 3)
    b:textura(nil)
end
J.corTibia = function(b)
    b:textura("caparazon", 0.3)
    b:tubo(0, 0, 0, 0.075, 0.9, 0, 0, 0.02, CC, 6, {c1 = CREMA})
    b:textura(nil)
end
J.corBrazo = function(b)
    b:textura("caparazon", 0.3)
    b:tubo(0, 0, 0, 0.14, 0, 0.05, 0.55, 0.17, CC, 7)
    b:elipsoide(0, 0.05, 0.58, 0.17, 0.17, 0.17, H("c8502a"), 7, 4)
    b:textura(nil)
end
J.corPinza = function(b)
    b:textura("caparazon", 0.35)
    b:elipsoide(0, 0, 0.35, 0.38, 0.32, 0.42, CC, 12, 7, {pinta = ao(CC, 0.6)})
    for i = -1, 1 do b:tubo(i * 0.15, 0.25, 0.3, 0.04, i * 0.17, 0.36, 0.34, 0, H("ffd0b0"), 4) end
    -- dedo fijo con punta brillante
    b:tubo(0.12, 0.02, 0.65, 0.17, 0.2, 0.02, 1.2, 0.03, CC, 7, {c1 = ce(H("fff0e0"), MET)})
    b:textura(nil)
end
J.corDedo = function(b)
    b:textura("caparazon", 0.35)
    b:tubo(0, 0, 0, 0.13, -0.08, 0, 0.55, 0.02, CC, 7, {c1 = ce(H("fff0e0"), MET)})
    b:textura(nil)
end

-- ======================================================================== GÓLEM DE ESCARCHA
local HIELO, ROCA, NIEVE = H("a8d0ec"), H("8a9cb4"), H("f4f8ff")
J.golTorso = function(b)
    b:textura("escarcha", 0.5)
    b:elipsoide(0, 1.6, 0, 1.0, 0.85, 0.68, HIELO, 18, 10, {ku = 3, pinta = ao(HIELO, 0.6, function(nx, ny) return (ny > 0.6) and NIEVE or HIELO end)})
    -- pelvis de roca
    b:textura("roca", 0.5)
    b:elipsoide(0, 0.9, 0, 0.72, 0.38, 0.52, ROCA, 12, 6, {pinta = ao(ROCA, 0.6)})
    -- cabeza
    b:elipsoide(0, 2.62, 0.08, 0.48, 0.4, 0.42, H("b8d4ea"), 12, 8, {pinta = ao(H("b8d4ea"), 0.6, function(nx, ny) return (ny > 0.45) and NIEVE or H("b8d4ea") end)})
    b:textura(nil)
    -- ceja de roca, ojos que brillan, boca de grieta
    b:tubo(-0.38, 2.75, 0.4, 0.07, 0.38, 2.75, 0.4, 0.07, ROCA, 6)
    for i = -1, 1, 2 do
        local px, py, pz, nx, ny, nz = PE(0, 2.62, 0.08, 0.48, 0.4, 0.42, pi / 2 + i * 0.35, 0.08, 0.005)
        b:calco(px, py, pz, nx, ny, nz, {-0.12, -0.05, 0.12, -0.05, 0.1, 0.06, -0.1, 0.07}, ce(H("4ae0ff"), EMI), -i * 0.2)
    end
    local px, py, pz, nx, ny, nz = PE(0, 2.62, 0.08, 0.48, 0.4, 0.42, pi / 2, -0.45, 0.005)
    b:calco(px, py, pz, nx, ny, nz, {-0.17, 0, -0.06, 0.03, 0.06, -0.02, 0.17, 0, 0.12, -0.06, -0.12, -0.06}, H("1a2a4a"))
    -- corona de carámbanos brillantes
    for i = -3, 3 do b:tubo(i * 0.13, 2.92 - abs(i) * 0.05, -0.05, 0.07, i * 0.18, 3.35 - abs(i) * 0.1, -0.05, 0, ce(H("e0f6ff"), MET), 5) end
    -- cristales de hielo en la espalda y hombros (brillan como vidrio)
    local CR = {{-0.5, 2.1, -0.45, 0.6}, {0.45, 2.2, -0.5, 0.75}, {0, 2.3, -0.62, 0.9}, {-0.2, 1.7, -0.62, 0.5}, {0.3, 1.5, -0.6, 0.45}}
    for _, c in ipairs(CR) do b:tubo(c[1], c[2], c[3], 0.13, c[1] * 1.3, c[2] + c[4] * 0.6, c[3] - c[4] * 0.6, 0, ce(H("c8ecff"), MET), 5) end
    -- hueco del núcleo
    b:calco(0, 1.5, 0.66, 0, 0, 1, G.elipse(0.32, 0.4, 10), H("10202e"))
end
J.golHombro = function(b)
    b:textura("nieve", 0.4)
    b:elipsoide(0, 0, 0, 0.44, 0.34, 0.44, NIEVE, 10, 5, {lat0 = -0.2, tapa = true})
    b:textura("escarcha", 0.5)
    b:tubo(0, -0.1, 0, 0.27, 0, -0.75, 0.02, 0.26, HIELO, 8)
    b:elipsoide(0, -0.78, 0.02, 0.27, 0.22, 0.27, H("98c0e0"), 8, 4)
    b:textura(nil)
    b:tubo(0.15, 0.2, -0.1, 0.1, 0.3, 0.6, -0.25, 0, ce(H("c8ecff"), MET), 5)
end
J.golPuno = function(b)
    b:textura("escarcha", 0.5)
    b:tubo(0, 0, 0, 0.26, 0, -0.6, 0.04, 0.3, H("98c0e0"), 8)
    b:textura("roca", 0.4)
    b:elipsoide(0, -0.92, 0.05, 0.46, 0.4, 0.46, ROCA, 11, 6, {pinta = ao(ROCA, 0.7)})
    b:textura(nil)
    for i = -1, 1 do b:tubo(i * 0.2, -0.85, 0.42, 0.08, i * 0.24, -1.05, 0.52, 0, ce(H("c8ecff"), MET), 5) end
end
J.golPierna = function(b)
    b:textura("roca", 0.5)
    b:elipsoide(0, -0.15, 0, 0.32, 0.38, 0.32, ROCA, 9, 5, {pinta = ao(ROCA, 0.7)})
    b:elipsoide(0, -0.55, 0.06, 0.38, 0.22, 0.44, osc(ROCA, 0.85), 9, 4, {lat0 = -0.2, tapa = true})
    b:textura(nil)
end
J.golPlaca = function(b)
    b:textura("armadura", 0.4)
    b:torno({{-0.38, 0.0}, {-0.35, 0.3}, {0.35, 0.3}, {0.38, 0.0}}, ce(H("5a6a80"), MET), 8, {kz = 0.3})
    b:textura(nil)
    for i = -1, 1, 2 do for k = -1, 1, 2 do b:elipsoide(i * 0.18, k * 0.22, 0.09, 0.035, 0.035, 0.02, ce(H("e8eef8"), MET), 4, 2) end end
end
J.golNucleo = function(b)
    b:octaedro(0, 0, 0, 0.32, 0.42, ce(H("4ae0ff"), EMI))
    b:octaedro(0, 0, 0, 0.16, 0.52, ce(H("e0ffff"), EMI))
end
J.golEsquirla = function(b) b:octaedro(0, 0, 0, 0.12, 0.26, ce(H("d8f4ff"), MET)) end

-- ======================================================================== SERPIENTE DE ARENA
local SA, SA2, VIENTRE = H("d8a050"), H("b07a30"), H("f0d8a0")
local function anillo(b, c)
    b:textura("escamas", 0.28)
    b:elipsoide(0, 0, 0, 1, 0.85, 1, c, 14, 8, {pinta = ao(c, 0.6, function(nx, ny, nz) return (nz > 0.6) and VIENTRE or c end)})
    b:textura(nil)
    b:tubo(0, 0.75, -0.55, 0.16, 0, 1.18, -0.78, 0, H("8a4a2a"), 5)
    for i = -1, 1, 2 do b:calco(i * 0.72, 0.15, 0.6, i * 0.7, 0.1, 0.7, G.elipse(0.12, 0.09, 6), H("6a3a1a")) end
end
J.serpAnillo = function(b) anillo(b, SA) end
J.serpAnillo2 = function(b) anillo(b, SA2) end
J.serpCabeza = function(b)
    b:textura("escamas", 0.22)
    b:elipsoide(0, 0.05, 0, 0.62, 0.42, 0.78, SA, 14, 8, {pinta = ao(SA, 0.6)})
    b:elipsoide(0, 0.0, 0.55, 0.42, 0.22, 0.4, H("e8b860"), 10, 5)
    b:textura(nil)
    -- cresta en abanico
    for i = -3, 3 do
        local a = i * 0.32
        b:triS({0, 0.2, -0.3, 0, 0.3, -1, H("c84a2a")}, {sin(a - 0.13) * 0.95, 0.3 + cos(a - 0.13) * 0.7, -0.55, 0, 0.3, -1, H("ff8a3a")},
            {sin(a + 0.13) * 0.95, 0.3 + cos(a + 0.13) * 0.7, -0.55, 0, 0.3, -1, H("ff8a3a")})
        b:triS({0, 0.2, -0.3, 0, 0.3, 1, H("c84a2a")}, {sin(a + 0.13) * 0.95, 0.3 + cos(a + 0.13) * 0.7, -0.55, 0, 0.3, 1, H("ffb03a")},
            {sin(a - 0.13) * 0.95, 0.3 + cos(a - 0.13) * 0.7, -0.55, 0, 0.3, 1, H("ffb03a")})
        b:tubo(0, 0.2, -0.32, 0.02, sin(a) * 0.92, 0.3 + cos(a) * 0.66, -0.56, 0.01, H("8a2a1a"), 3)
    end
    -- cuernos
    for i = -1, 1, 2 do b:tubo(i * 0.32, 0.32, -0.1, 0.08, i * 0.5, 0.62, -0.45, 0, H("f0e8d0"), 6) end
    -- ojos amarillos que brillan
    for i = -1, 1, 2 do
        local px, py, pz, nx, ny, nz = PE(0, 0.05, 0, 0.62, 0.42, 0.78, pi / 2 + i * 0.62, 0.32, 0.005)
        b:calco(px, py, pz, nx, ny, nz, G.elipse(0.14, 0.1, 8), H("2a1408"))
        b:calco(px + nx * 0.01, py + ny * 0.01, pz + nz * 0.01, nx, ny, nz, G.elipse(0.11, 0.075, 8), ce(H("ffd02a"), EMI))
        b:calco(px + nx * 0.02, py + ny * 0.02, pz + nz * 0.02, nx, ny, nz, {-0.012, -0.07, 0.012, -0.07, 0.012, 0.07, -0.012, 0.07}, H("1a0a04"))
        b:calco(px + nx * 0.015, py + ny * 0.015 + 0.03, pz + nz * 0.015, nx, ny, nz, {-0.12, -0.02, 0.12, -0.04, 0.12, 0.02, -0.12, 0.03}, H("6a3a10"), -i * 0.4)
    end
    -- colmillos de arriba
    for i = -1, 1, 2 do b:tubo(i * 0.2, -0.12, 0.82, 0.06, i * 0.18, -0.42, 0.86, 0, BLANCO, 5) end
    -- gema de la frente (punto débil)
    b:octaedro(0, 0.52, 0.12, 0.17, 0.24, ce(H("ff4a3a"), EMI))
end
J.serpMandibula = function(b)
    b:textura("escamas", 0.22)
    b:elipsoide(0, 0, 0.35, 0.45, 0.14, 0.55, H("e8b860"), 11, 5, {pinta = ao(H("e8b860"), 0.5)})
    b:textura(nil)
    b:calco(0, 0.141, 0.4, 0, 1, 0, G.elipse(0.32, 0.42, 10), H("6a1a1a"))
    for i = -1, 1, 2 do b:tubo(i * 0.2, 0.12, 0.75, 0.04, i * 0.19, 0.3, 0.78, 0, BLANCO, 4) end
end
J.serpLengua = function(b)
    b:tubo(0, 0, 0, 0.035, 0, 0, 0.35, 0.03, H("e83a5a"), 4)
    for i = -1, 1, 2 do b:tubo(0, 0, 0.35, 0.03, i * 0.08, 0, 0.5, 0, H("e83a5a"), 3) end
end
J.serpMonticulo = function(b)
    b:textura("duna", 0.5)
    b:elipsoide(0, 0, 0, 1, 0.35, 1, H("d8b070"), 14, 5, {lat0 = 0, tapa = true, pinta = ao(H("d8b070"), 0.5)})
    b:textura("roca", 0.4)
    for i = 0, 6 do b:elipsoide(cos(i * 0.9) * 0.85, 0.06, sin(i * 0.9) * 0.85, 0.14, 0.1, 0.12, H("a08060"), 6, 3) end
    b:textura(nil)
end

-- ======================================================================== SOMBRA DEL FARO (hechicero)
local SC, SC2 = H("2a1840"), H("4a2a6a")
J.somTunica = function(b)
    b:textura("humo", 0.35)
    b:torno({{0.0, 0.8, nil, 0, 1}, {0.06, 0.76, nil, 0, 1}, {0.14, 0.7, nil, 0, 0.9}, {0.3, 0.62, nil, 0, 0.7}, {0.45, 0.55}, {0.65, 0.48},
        {0.85, 0.42}, {1.05, 0.37}, {1.25, 0.33}, {1.55, 0.3}, {1.72, 0.0}}, SC, 24, {ondas = 0.14, k = 9})
    -- capucha
    b:elipsoide(0, 1.97, -0.02, 0.42, 0.47, 0.42, SC2, 16, 10, {pinta = ao(SC2, 0.6, function(nx, ny, nz) return (nz > 0.55 and ny < 0.5) and H("06020c") or SC2 end)})
    b:tubo(0, 2.33, -0.2, 0.16, 0, 2.7, -0.62, 0, SC2, 6)
    -- manto de hombros con picos
    b:torno({{1.38, 0.6}, {1.5, 0.55}, {1.6, 0.48}, {1.72, 0.3}}, SC2, 21, {ondas = 0.2, k = 7})
    -- cinturon con cadenas
    b:torno({{0.95, 0.41}, {1.05, 0.4}}, ce(H("6a6a80"), MET), 16)
    b:textura(nil)
    -- ojos dentro de la capucha
    for i = -1, 1, 2 do
        b:calco(i * 0.13, 1.95, 0.42, 0, 0, 1, {-0.09, -0.02, 0.09, -0.045, 0.08, 0.045, -0.08, 0.035}, ce(H("ffd84a"), EMI), -i * 0.25)
    end
    -- broche y runas que brillan
    b:octaedro(0, 1.55, 0.4, 0.09, 0.12, ce(H("c04aff"), EMI))
    for i = 0, 5 do
        local a = pi / 2 + (i - 2.5) * 0.35
        b:calco(cos(a) * 0.73, 0.2, sin(a) * 0.73, cos(a), 0, sin(a), {-0.04, -0.06, 0.04, -0.06, 0.0, 0.07}, ce(H("a86aff"), EMI))
    end
end
J.somFarol = function(b)
    -- faroles flotantes (el hechicero se robo la luz del faro)
    b:torno({{-0.12, 0}, {-0.1, 0.08}, {0.1, 0.08}, {0.14, 0.0}}, ce(H("8a7aa0"), MET), 8)
    b:elipsoide(0, 0.0, 0, 0.11, 0.13, 0.11, ce(H("d8a0ff"), EMI), 10, 6)
    b:tubo(0, 0.14, 0, 0.03, 0, 0.3, 0, 0, ce(H("8a7aa0"), MET), 5)
end
J.somMano = function(b)
    b:textura("tela", 0.3)
    b:tubo(0, 0.25, -0.1, 0.14, 0, 0, 0, 0.17, SC, 7)
    b:textura(nil)
    b:elipsoide(0, -0.08, 0.02, 0.09, 0.1, 0.09, H("c8c0d8"), 6, 4)
    for i = -1, 1 do b:tubo(i * 0.04, -0.12, 0.05, 0.02, i * 0.06, -0.26, 0.08, 0.008, H("c8c0d8"), 3) end
end
J.somBaston = function(b)
    b:textura("corteza", 0.3)
    b:tubo(0, -1.1, 0, 0.045, 0, 0.75, 0, 0.055, H("3a2a2a"), 6)
    b:textura(nil)
    for i = 0, 3 do local a = i * pi / 2; b:tubo(0, 0.7, 0, 0.03, cos(a) * 0.14, 1.0, sin(a) * 0.14, 0.01, ce(H("8a7aa0"), MET), 4) end
    b:elipsoide(0, 0.95, 0, 0.12, 0.12, 0.12, ce(H("c04aff"), EMI), 8, 5)
end

-- ======================================================================== REY ECLIPSE
J.reyCapa = function(b)
    -- capa: lamina curva, de los hombros (y=0) hasta el suelo (y=-1); el borde de abajo ondula
    b:textura("tela", 0.25)
    local filas, cols = 6, 8
    local P = {}
    for j = 0, filas do
        local v = j / filas
        P[j] = {}
        for i = 0, cols do
            local u = i / cols - 0.5
            local w = 0.38 + v * 0.3
            local x = u * 2 * w
            local z = -0.1 - cos(u * pi) * (0.06 + v * 0.12) - v * 0.12 + sin(u * 9) * 0.03 * v
            local col = (abs(u) > 0.44 or j == filas) and H("e8b83a") or ((i % 2 == 0) and H("4a1a3a") or H("5a1e48"))
            P[j][i] = {x, -v, z, -sin(u * pi) * 0.4, 0, -1, col}
        end
    end
    for j = 0, filas - 1 do for i = 0, cols - 1 do
        local a, bb, c, d = P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]
        b:triS(a, bb, c); b:triS(a, c, d)
        local a2, b2, c2, d2 = {a[1], a[2], a[3] + 0.01, -a[4], 0, 1, H("2a0a30")}, {bb[1], bb[2], bb[3] + 0.01, -bb[4], 0, 1, H("2a0a30")}, {c[1], c[2], c[3] + 0.01, -c[4], 0, 1, H("2a0a30")}, {d[1], d[2], d[3] + 0.01, -d[4], 0, 1, H("2a0a30")}
        b:triS(a2, c2, b2); b:triS(a2, d2, c2)
    end end
    b:textura(nil)
    -- hombreras de metal
    for i = -1, 1, 2 do b:elipsoide(i * 0.3, 0.02, 0.0, 0.16, 0.1, 0.14, ce(H("6a5a8a"), MET), 8, 4, {lat0 = -0.3, tapa = true}) end
end
J.eclipse = function(b)
    b:textura("armadura", 0.5)
    b:elipsoide(0, 0, 0, 1.6, 1.6, 1.6, ce(H("3a2a5a"), MET), 24, 14)
    b:textura(nil)
    for i = 0, 15 do
        local a = i / 16 * 2 * pi
        local l = (i % 2 == 0) and 2.6 or 2.15
        local c1, c2 = ce(H("ff8a1a"), EMI), ce(H("fff04a"), EMI)
        b:triS({cos(a - 0.12) * 1.45, sin(a - 0.12) * 1.45, 0.2, 0, 0, 1, c1}, {cos(a + 0.12) * 1.45, sin(a + 0.12) * 1.45, 0.2, 0, 0, 1, c1}, {cos(a) * l, sin(a) * l, 0, 0, 0, 1, c2})
        b:triS({cos(a + 0.12) * 1.45, sin(a + 0.12) * 1.45, -0.2, 0, 0, -1, c1}, {cos(a - 0.12) * 1.45, sin(a - 0.12) * 1.45, -0.2, 0, 0, -1, c1}, {cos(a) * l, sin(a) * l, 0, 0, 0, -1, c2})
    end
    for i = 0, 23 do
        local a0, a1 = i / 24 * 2 * pi, (i + 1) / 24 * 2 * pi
        local r0, r1 = 1.62, 1.82
        local c, c2 = ce(H("ffd23a"), EMI), ce(H("fff4c0"), EMI)
        b:triS({cos(a0) * r0, sin(a0) * r0, 0.05, 0, 0, 1, c}, {cos(a1) * r0, sin(a1) * r0, 0.05, 0, 0, 1, c}, {cos(a1) * r1, sin(a1) * r1, 0.05, 0, 0, 1, c2})
        b:triS({cos(a0) * r0, sin(a0) * r0, 0.05, 0, 0, 1, c}, {cos(a1) * r1, sin(a1) * r1, 0.05, 0, 0, 1, c2}, {cos(a0) * r1, sin(a0) * r1, 0.05, 0, 0, 1, c2})
    end
    -- párpado (cerrado)
    b:calco(0, 0, 1.61, 0, 0, 1, {-0.6, 0.0, 0.6, 0.0, 0.4, -0.08, -0.4, -0.08}, H("6a3a9a"))
end
J.eclipseOjo = function(b)
    b:elipsoide(0, 0, 0, 0.32, 0.27, 0.16, BLANCO, 12, 7)
    b:elipsoide(0, 0, 0.1, 0.15, 0.15, 0.08, ce(H("ff2a4a"), EMI), 10, 5)
    b:elipsoide(0, 0, 0.15, 0.06, 0.11, 0.04, NEGRO, 6, 3)
    b:calco(0.05, 0.06, 0.195, 0, 0, 1, G.elipse(0.03, 0.03, 5), BLANCO)
end
J.fragmento = function(b)
    b:textura("hielo", 0.3)
    b:octaedro(0, 0, 0, 0.3, 0.35, ce(H("8a5ac0"), MET))
    b:textura(nil)
    b:octaedro(0, 0, 0, 0.12, 0.42, ce(H("e0a0ff"), EMI))
end

-- ======================================================================== dibujar
local DIB = {}

DIB.tejedora = function(e, x, z, t, haciaJ, SM)
    local S = 1.25 * SM
    Mo.sombra(x, z, 2.0)
    local est = e.estado
    local anda, atur, abre = est == "anda", est == "aturdida", est == "ojo"
    local y0 = atur and -0.18 or (anda and abs(sin(t * 10)) * 0.04 or sin(t * 2) * 0.02)
    local base = MT(x, y0 * S, z, haciaJ, abre and 0.12 or 0, atur and sin(t * 8) * 0.06 or 0, S)
    G.dibujarM(jm("tejCefalo"), base)
    -- abdomen: se mece con retraso (movimiento secundario); al abrirse se levanta
    local sw = sin(t * 2.2) * 0.07 + (anda and sin(t * 10 - 0.8) * 0.05 or 0)
    local ab = mul(base, MT(0, 1.0, -0.05, sw, (abre and 0.35 or 0) + sin(t * 1.7) * 0.04, 0))
    G.dibujarM(jm("tejAbdomen"), ab)
    local apertura = abre and min(1, (2.2 - (e.tt or 0)) * 3) or (atur and 0.4 or 0)
    for lado = -1, 1, 2 do
        G.dibujarM(jm("tejValva"), mul(ab, MT(lado * 0.02, 0.73, -0.8, lado < 0 and pi or 0, 0, 0.1 + apertura * 1.15)))
    end
    G.brillo(1 + apertura * 1.0 + sin(t * 12) * 0.25 * apertura)
    G.dibujarM(jm("tejSaco"), mul(ab, MT(0, 0.64 + apertura * 0.12, -0.8, t * 0.6, 0, 0, 0.75 + apertura * 0.3)))
    G.brillo(1)
    local sx, sy, sz = pos(ab, 0, 0.8, -0.8)
    brillo(sx, sy, sz, 0.45 + apertura * 1.3, {1, 0.45, 0.9}, 0.25 + apertura * 0.75)
    local hx, hy, hz = pos(base, 0, 1.08, 0.95)
    brillo(hx, hy, hz, 0.4, {1, 0.15, 0.25}, 0.45)
    -- ocho patas con cadera (fémur) y rodilla (tibia)
    local fem, tib = jm("tejFemur"), jm("tejTibia")
    for i = 1, 4 do
        for lado = -1, 1, 2 do
            local a = (2.5 - i) * 0.42
            local yawL = atan2(-sin(a), lado * cos(a))
            local fase = t * 10 + i * 1.6 + (lado > 0 and pi or 0)
            local w = anda and sin(fase) * 0.25 or 0.03 * sin(t * 2 + i)
            local lev = anda and max(0, cos(fase)) * 0.3 or 0
            if atur then lev = 0.7 + sin(t * 14 + i) * 0.2 end
            if abre and i == 1 then lev = 0.95 + sin(t * 6) * 0.1 end
            local hip = mul(base, MT(lado * 0.36, 0.92, 0.72 - i * 0.3, yawL + w * lado, 0, 0.72 + lev))
            G.dibujarM(fem, hip)
            G.dibujarM(tib, mul(hip, MT(0.8, 0, 0, 0, 0, -1.95 - lev * 0.5 + (atur and 0.6 or 0))))
        end
    end
end

DIB.coralon = function(e, x, z, t, haciaJ, SM)
    local S = 1.2 * SM
    local est = e.estado
    Mo.sombra(x, z, 2.3)
    local volt = est == "volteado"
    local emb = est == "embiste"
    local base
    if volt then
        base = MT(x, 1.55 * S, z, 0, 0, pi + sin(t * 12) * 0.05, S)
    else
        base = MT(x, abs(sin(t * 6)) * 0.05 * S, z, 0, emb and 0.12 or 0, (est == "anda") and sin(t * 6) * 0.05 or 0, S)
    end
    G.dibujarM(jm("corCuerpo"), base)
    if volt then
        local nx, ny, nz = pos(base, 0, 0.12, 0)
        brillo(nx, ny, nz, 1.2 + sin(t * 10) * 0.2, {0.3, 0.85, 1}, 0.9)
    end
    -- seis patas articuladas
    local fem, tib = jm("corFemur"), jm("corTibia")
    for lado = -1, 1, 2 do
        for k = -1, 1 do
            local fase = t * 12 + k * 2 + (lado > 0 and pi or 0)
            local mov = (est == "anda" or emb) and sin(fase) * 0.22 or 0
            local lev = (est == "anda" or emb) and max(0, cos(fase)) * 0.25 or 0
            if volt then mov = sin(t * 20 + k) * 0.4; lev = 0.4 end
            local yawL = (lado > 0 and 0 or pi) - lado * k * 0.38 + mov
            local hip = mul(base, MT(lado * 1.05, 0.55, k * 0.4, yawL, 0, 0.5 + lev))
            G.dibujarM(fem, hip)
            G.dibujarM(tib, mul(hip, MT(0.7, 0, 0, 0, 0, -1.7 - lev * 0.4)))
        end
    end
    -- pinzas: hombro, brazo y dedo que se abre
    local abre = emb and (0.45 + sin(t * 18) * 0.25) or (0.25 + sin(t * 4) * 0.2)
    if volt then abre = 0.6 + sin(t * 16) * 0.3 end
    for lado = -1, 1, 2 do
        local yb = -lado * 0.35 + (emb and -lado * 0.25 or 0)
        local hombro = mul(base, MT(lado * 1.15, 0.6, 0.65, yb, emb and -0.2 or sin(t * 3 + lado) * 0.1, 0))
        G.dibujarM(jm("corBrazo"), hombro)
        local mano = mul(hombro, MT(0, 0.05, 0.6, lado * 0.3, -0.1, 0))
        G.dibujarM(jm("corPinza"), mano)
        G.dibujarM(jm("corDedo"), mul(mano, MT(-0.12, -0.02, 0.65, -abre, 0, 0)))
    end
end

DIB.golem = function(e, x, z, t, haciaJ, SM)
    local S = 1.15 * SM
    local est = e.estado
    Mo.sombra(x, z, 1.7)
    local golpe = est == "golpe"
    local p = golpe and (1 - max(0, e.tt) / 0.7) or 0
    local anda = est == "anda"
    local paso = anda and t * 4 or 0
    local inclina = golpe and (p < 0.6 and -0.15 or 0.25) or 0
    local base = MT(x, abs(sin(paso)) * 0.06 * S, z, haciaJ, 0, 0, S)
    -- piernas
    for lado = -1, 1, 2 do
        G.dibujarM(jm("golPierna"), mul(base, MT(lado * 0.45, 0.72, 0, 0, anda and sin(paso + (lado > 0 and pi or 0)) * 0.35 or 0, lado * 0.05)))
    end
    local torso = mul(base, MT(0, 0, 0, 0, inclina, anda and sin(paso) * 0.04 or 0))
    G.dibujarM(jm("golTorso"), torso)
    local ox, oy, oz = pos(torso, 0, 2.66, 0.5)
    brillo(ox, oy, oz, 0.45, {0.3, 0.9, 1}, 0.5)
    -- brazos: hombro + antebrazo con codo
    for lado = -1, 1, 2 do
        local br, codo
        if golpe then br = (p < 0.6) and (-2.7 * p / 0.6) or (-2.7 + (p - 0.6) / 0.4 * 3.3); codo = (p < 0.6) and -0.4 or 0
        else br = anda and -sin(paso + (lado > 0 and pi or 0)) * 0.3 or sin(t * 2 + lado) * 0.08; codo = -0.25 end
        local hom = mul(torso, MT(lado * 1.2, 2.1, 0, 0, br, lado * 0.15))
        G.dibujarM(jm("golHombro"), hom)
        G.dibujarM(jm("golPuno"), mul(hom, MT(0, -0.8, 0.02, 0, codo, 0)))
    end
    -- placas de metal o núcleo brillante
    if e.placas and e.placas > 0 then
        for i = 1, e.placas do G.dibujarM(jm("golPlaca"), mul(torso, MT((i - 2) * 0.55, 1.5, 0.64, 0, 0, (i - 2) * 0.12))) end
    else
        G.brillo(1.4 + sin(t * 10) * 0.4)
        G.dibujarM(jm("golNucleo"), mul(torso, MT(0, 1.5, 0.66, t * 2, 0, 0)))
        G.brillo(1)
        local nx, ny, nz = pos(torso, 0, 1.5, 0.8)
        brillo(nx, ny, nz, 1.3 + sin(t * 10) * 0.25, {0.3, 0.9, 1}, 0.9)
    end
    -- esquirlas de hielo que giran alrededor de la cabeza (movimiento secundario)
    for i = 0, 3 do
        local a = t * 1.3 + i * pi / 2
        G.dibujarM(jm("golEsquirla"), mul(torso, MT(cos(a) * 0.95, 2.95 + sin(t * 3 + i) * 0.12, sin(a) * 0.7, t * 2 + i, 0.3, 0)))
    end
end

DIB.serpiente = function(e, x, z, t, haciaJ, SM)
    local S = 1.2 * SM
    local est = e.estado
    local ij = PA.Juego and PA.Juego.introJefe
    if ij then est = "sale" end
    if est == "bajo" then
        G.dibujar(jm("serpMonticulo"), x, 0, z, t, (0.9 + sin(t * 8) * 0.1) * S, S, 0.9 * S)
        return
    end
    local sale = ij and min(1, (ij.max - ij.t) * 1.5) or min(1, (2.6 - (e.tt or 0)) * 4)
    Mo.sombra(x, z, 1.3)
    G.dibujar(jm("serpMonticulo"), x, 0, z, 0, 1.35 * S, S, 1.35 * S)
    local n = 7
    local hx, hz = 0, 0
    for i = 0, n - 1 do
        hx = sin(t * 3 + i * 0.8) * 0.2 * i / 3
        hz = cos(t * 2.5 + i * 0.8) * 0.12 * i / 3
        local r = (0.62 - i * 0.035) * S
        G.dibujar(jm((i % 2 == 0) and "serpAnillo" or "serpAnillo2"), x + hx, (0.15 + i * 0.5 * sale) * S, z + hz, haciaJ, r)
    end
    local cx, cy, cz = x + hx * 1.1, (0.15 + n * 0.5 * sale) * S, z + hz * 1.1
    local cab = sin(t * 4) * 0.12
    local base = MT(cx, cy, cz, haciaJ, cab, 0, S)
    G.dibujarM(jm("serpCabeza"), base)
    local abreB = 0.15 + max(0, sin(t * 3)) * 0.4
    G.dibujarM(jm("serpMandibula"), mul(base, MT(0, -0.22, 0.0, 0, abreB, 0)))
    local l = max(0, sin(t * 7))
    if l > 0.1 then
        local lm = mul(base, MT(0, -0.2, 0.8, 0, abreB * 0.5, 0))
        lm = mul(lm, {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, l, 0})
        G.dibujarM(jm("serpLengua"), lm)
    end
    local gx, gy, gz = pos(base, 0, 0.55, 0.15)
    brillo(gx, gy, gz, 0.7 + sin(t * 12) * 0.12, {1, 0.35, 0.2}, 0.8)
    local ex, ey, ez = pos(base, 0, 0.2, 0.6)
    brillo(ex, ey, ez, 0.55, {1, 0.85, 0.2}, 0.35)
end

DIB.sombra = function(e, x, z, t, haciaJ, SM)
    local S = 1.3 * SM
    local a = e.alfa or 1
    if a <= 0.1 then return end
    love.graphics.setColor(1, 1, 1, min(1, a) * 0.49)
    if a > 0.9 then love.graphics.setColor(1, 1, 1, 1) end
    local y = (0.3 + sin(t * 2) * 0.15) * S
    local base = MT(x, y, z, haciaJ, 0, sin(t * 1.5) * 0.04, S)
    G.dibujarM(jm("somTunica"), base)
    local lanza = (e.tt or 1) < 0.6
    for lado = -1, 1, 2 do
        local mano = mul(base, MT(lado * 0.62, 1.0 + sin(t * 2.5 + lado) * 0.08 + ((lado > 0 and lanza) and 0.35 or 0), 0.3, 0, (lado > 0 and lanza) and -0.6 or 0.2, lado * 0.15))
        G.dibujarM(jm("somMano"), mano)
        if lado > 0 then
            G.dibujarM(jm("somBaston"), mul(mano, MT(0.02, 0.0, 0.08, 0, lanza and 0.4 or 0.05, -0.1)))
            local bx, by, bz = pos(mano, 0.02, 0.95, 0.08 + (lanza and 0.35 or 0))
            brillo(bx, by, bz, (lanza and 1.1 or 0.6) * a, {0.75, 0.3, 1}, 0.8 * a)
        end
    end
    for i = 0, 2 do
        local an = t * 0.9 + i * 2.1
        local fx, fy, fz = x + cos(an) * 1.3 * S, y + (1.6 + sin(t * 2 + i) * 0.2) * S, z + sin(an) * 1.3 * S
        G.dibujar(jm("somFarol"), fx, fy, fz, t, S)
        brillo(fx, fy, fz, 0.6, {0.8, 0.5, 1}, 0.6 * min(1, a))
    end
    love.graphics.setColor(1, 1, 1, 1)
    local ox, oy, oz = pos(base, 0, 1.95, 0.45)
    brillo(ox, oy, oz, 0.5 * a, {1, 0.8, 0.2}, 0.45 * a)
end

DIB.rey = function(e, x, z, t, haciaJ, SM)
    local est = e.estado
    if e.fase == 3 then
        local y = 3.2 - ((e.y or 76) - 76) / 16 * 0.9
        Mo.sombra(x, z, 2.0)
        local base = MT(x, y, z, 0, 0, t * 0.3, SM)
        G.dibujarM(jm("eclipse"), base)
        brillo(x, y, z, 4.4 + sin(t * 3) * 0.3, {0.6, 0.25, 0.9}, 0.35)
        brillo(x, y - 2.2, z, 1.6, {1, 0.7, 0.2}, 0.3)
        if est == "abierto" then
            G.brillo(1.05 + sin(t * 12) * 0.15)
            G.dibujar(jm("eclipseOjo"), x, y, z + 1.55 * SM, 0, 2 * SM)
            G.brillo(1)
            brillo(x, y, z + 1.7, 0.8, {1, 0.15, 0.25}, 0.45)
        elseif est == "cae" then
            G.brillo(1.8); G.dibujar(jm("golNucleo"), x, y, z + 1.6 * SM, t * 3, 1.5 * SM); G.brillo(1)
            brillo(x, y, z + 1.8, 1.4, {0.8, 0.4, 1}, 0.9)
        end
        for i = 0, 3 do
            local a = t * 1.6 + i * pi / 2
            local fx, fz = x + cos(a) * 46 / 16, z + (sin(a) * 30 + 10) / 16
            local fy = 0.8 + sin(t * 4 + i) * 0.15
            G.dibujar(jm("fragmento"), fx, fy, fz, t * 3, SM)
            brillo(fx, fy, fz, 0.5, {0.75, 0.45, 1}, 0.5)
        end
        return
    end
    local alto = (e.fase == 2) and (1.5 + sin(t * 3) * 0.25) or 0
    if est == "cae" then alto = 0.2 end
    Mo.sombra(x, z, 0.8)
    local m = Mo.persona("rey")
    local yawR = (e.fase == 2) and haciaJ or Mo.yaw(e)
    local esc = 2.2 * SM
    local atq = nil
    if est == "tajo" then atq = 1 - max(0, min(1, (e.tt or 0) / 0.25)) end
    -- capa detrás, se mece y ondea más al volar (movimiento secundario)
    local hy = (m.p and m.p.hombroY or 0.62) * esc * ((m.s and m.s.escala) or 1)
    local ond = (e.fase == 2) and (0.35 + sin(t * 5) * 0.12) or ((est == "anda") and 0.18 + sin(t * 9) * 0.05 or 0.05 + sin(t * 2) * 0.03)
    local L = hy * 0.98
    G.dibujarM(jm("reyCapa"), mul(MT(x, alto + hy, z, yawR, ond, 0), {L * 0.8, 0, 0, 0, 0, L, 0, 0, 0, 0, L * 0.8, 0}))
    Mo.dibujarHumanoide(m, {x = x, y = alto, z = z, yaw = yawR, t = t, anda = (est == "anda"), escala = esc, mira = haciaJ,
        espada = (e.fase == 1) and 4 or nil, ataque = atq, carga = (est == "carga"), escudo = false, flota = e.fase == 2,
        brazoArriba = (e.fase == 2 and est ~= "cae")})
    brillo(x, alto + hy * 0.6, z, 1.6, {0.55, 0.2, 0.8}, 0.3)
    brillo(x, alto + hy * 1.45, z, 0.35, {1, 0.4, 1}, 0.6)
    if est == "carga" then brillo(x + sin(yawR) * 0.3, alto + hy * 1.6, z + cos(yawR) * 0.3, 0.9, {1, 0.6, 0.9}, 0.7) end
end

-- reemplazo de Mo.dibujarJefe: al morir el jefe brilla cada vez mas, se encoge y sube en columnas de luz
-- (antes) Mo.dibujarJefe estaba en modelos.lua
function Mo.dibujarJefe(e)
    local x, z = e.x / 16, e.y / 16
    local t = e.t
    local j = PA.jug
    local haciaJ = atan2(j.x / 16 - x, j.y / 16 - z)
    local par = (e.inv or 0) > 0 and floor(e.inv * 30) % 2 == 0
    local SM = 1
    local bri = 1
    if e.muriendo then
        local k = 1 - max(0, e.muriendo) / 1.6
        bri = 1 + k * 3.2
        SM = 1 - k * k * 0.45
        for i = 0, 3 do brillo(x + sin(i * 1.7) * 0.6, 0.6 + k * 2.5 + i * 0.7, z + cos(i * 1.7) * 0.6, 1.4 - i * 0.2, {1, 0.95, 0.7}, k) end
        brillo(x, 1.2, z, 2.5 + k * 3, {1, 1, 0.85}, k * 0.8)
    elseif par then bri = 2.2 end
    if bri ~= 1 then G.brillo(bri) end
    local f = DIB[e.tipo]
    if f then f(e, x, z, t, haciaJ, SM) end
    if bri ~= 1 then G.brillo(1) end
end

-- triangulos de cada jefe (para medir)
function Mo.trisJefe(tipo)
    local n = 0
    local function c(nm, k) local m = jm(nm); if m then n = n + m:getVertexCount() / 3 * (k or 1) end end
    if tipo == "tejedora" then c("tejCefalo"); c("tejAbdomen"); c("tejValva", 2); c("tejSaco"); c("tejFemur", 8); c("tejTibia", 8)
    elseif tipo == "coralon" then c("corCuerpo"); c("corFemur", 6); c("corTibia", 6); c("corBrazo", 2); c("corPinza", 2); c("corDedo", 4)
    elseif tipo == "golem" then c("golTorso"); c("golPierna", 2); c("golHombro", 2); c("golPuno", 2); c("golPlaca", 3); c("golEsquirla", 4)
    elseif tipo == "serpiente" then c("serpAnillo", 4); c("serpAnillo2", 3); c("serpCabeza"); c("serpMandibula"); c("serpMonticulo")
    elseif tipo == "sombra" then c("somTunica"); c("somMano", 2); c("somBaston"); c("somFarol", 3)
    elseif tipo == "rey" then c("reyCapa"); n = n + Mo.Fg.triangulos(Mo.persona("rey"), true)
    elseif tipo == "eclipse" then c("eclipse"); c("eclipseOjo"); c("fragmento", 4) end
    return floor(n)
end
end
