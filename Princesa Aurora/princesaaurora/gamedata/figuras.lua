-- Figuras articuladas (Maximo, Aurora, gente, Rey Eclipse, esqueletos, caballeros, yeti)
-- Cada parte del cuerpo es UNA malla hecha una sola vez (sombreado suave por vertice);
-- en cada cuadro solo se calculan matrices: caderas, rodillas, hombros, codos, cabeza.
local F = {}
local G = require("g3d")
local D = require("dibujo3d")
local H = D.hex
local sin, cos, pi, abs, min, max, floor, sqrt = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.floor, math.sqrt
local lg = love.graphics

local function osc(c, k) return D.mezcla(c, {0, 0, 0}, k) end
local function cla(c, k) return D.mezcla(c, {1, 1, 1}, k) end
local BLANCO, NEGRO = H("ffffff"), H("1c1626")
local PE = G.puntoElip

-- ===================================================== matrices 3x4 (filas)
local function mul(a, b)
    return {
        a[1] * b[1] + a[2] * b[5] + a[3] * b[9], a[1] * b[2] + a[2] * b[6] + a[3] * b[10], a[1] * b[3] + a[2] * b[7] + a[3] * b[11], a[1] * b[4] + a[2] * b[8] + a[3] * b[12] + a[4],
        a[5] * b[1] + a[6] * b[5] + a[7] * b[9], a[5] * b[2] + a[6] * b[6] + a[7] * b[10], a[5] * b[3] + a[6] * b[7] + a[7] * b[11], a[5] * b[4] + a[6] * b[8] + a[7] * b[12] + a[8],
        a[9] * b[1] + a[10] * b[5] + a[11] * b[9], a[9] * b[2] + a[10] * b[6] + a[11] * b[10], a[9] * b[3] + a[10] * b[7] + a[11] * b[11], a[9] * b[4] + a[10] * b[8] + a[11] * b[12] + a[12]}
end
F.mul = mul
local MT = G.matriz
local function escalaM(sx, sy, sz) return {sx, 0, 0, 0, 0, sy, 0, 0, 0, 0, sz, 0} end
F.escalaM = escalaM
local function suave(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end

-- calidad de la malla: 1 = protagonistas, menos para la gente del pueblo y enemigos
local Q = 1
local function S(n) return max(3, floor(n * Q + 0.5)) end
local cache = {}
local function hacer(n, fn)
    if cache[n] == nil then
        local b = G.nuevo()
        fn(b)
        cache[n] = b:malla() or false
    end
    return cache[n] or nil
end
F.hacer = hacer

-- ===================================================== fichas de cada personaje
local PIEL = H("f4c49a")
F.SPEC = {
    maximo = {piel = PIEL, ojo = H("5a3418"), pelo = H("5a3018"), ropa = H("2f7fd8"), cinto = H("6a3a1a"), hebilla = H("ffd23a"),
        pantalon = H("2a3a5a"), bota = H("7a4622"), guante = H("8a5a2a"), cuerpo = "tunica", tocado = "gorra", gorra = H("e02a2a"),
        peinado = "corto", rc = 0.138, mejillas = true, cejaRot = -0.14, cuello = H("f4f0e0")},
    aurora = {piel = PIEL, ojo = H("2a9a8a"), pelo = H("d8743a"), ropa = H("ff8478"), ropa3 = H("a87ee8"), ropa2 = H("fff0c8"),
        cinto = H("7ac8ff"), capa = H("a8dcff"), capaCorta = true, sol = true, cuerpo = "vestido", tocado = "tiaraSol",
        peinado = "largo", trenza = true, labios = H("d8506a"), sonrisa = true, flequilloCorto = true, manga = "abullonada", adulto = true, rc = 0.132,
        pestanas = true, mejillas = true, cejaArco = true},
    abuelo = {piel = H("e8b48a"), ojo = H("3a2a1a"), pelo = H("eeeeee"), ropa = H("7a5a3a"), ropa2 = H("a88a5a"), cinto = H("4a3018"),
        cuerpo = "tunicaLarga", peinado = "calvo", barba = "larga", escala = 1.05, rc = 0.13, adulto = true, baston = true,
        encorvado = 0.16, pantalon = H("4a3a2a"), bota = H("4a3020"), cejaRot = 0.1, cejaGruesa = true},
    joven = {piel = H("e8b48a"), ojo = H("3a2a1a"), pelo = H("6a4a2a"), ropa = H("4a8a4a"), cinto = H("5a3a1a"), hebilla = H("c0c0c8"),
        pantalon = H("4a3a2a"), bota = H("6a4022"), cuerpo = "tunica", tocado = "gorra", gorra = H("5a9a4a"), peinado = "corto",
        escala = 1.04, rc = 0.13, adulto = true},
    nina = {piel = PIEL, ojo = H("5a3a1a"), pelo = H("8a4a22"), ropa = H("ffb84a"), ropa2 = H("fff0c0"), cinto = H("e8604a"),
        pantalon = H("ffffff"), bota = H("6a3a8a"), cuerpo = "falda", peinado = "coletas", escala = 0.86, rc = 0.148, mejillas = true},
    tendera = {piel = H("d8a07a"), ojo = H("3a2a1a"), pelo = H("3a2a1a"), ropa = H("4ab88a"), ropa2 = H("f4efe0"), cinto = H("2a6a5a"),
        cuerpo = "faldaLarga", delantal = H("f4efe0"), tocado = "panuelo", gorra = H("e85a8a"), peinado = "mono", escala = 1.04,
        rc = 0.13, adulto = true, labios = H("c0505a"), gordo = 1.08},
    pescador = {piel = H("e0aa80"), ojo = H("2a2a3a"), pelo = H("5a3a22"), ropa = H("e8c84a"), cinto = H("3a3a3a"), hebilla = H("c0c0c8"),
        pantalon = H("3a4a6a"), bota = H("2a2a30"), cuerpo = "tunica", tocado = "sombrero", gorra = H("c8a050"), peinado = "corto",
        barba = "corta", escala = 1.08, rc = 0.13, adulto = true, gordo = 1.14},
    herrero = {piel = H("c88a60"), ojo = H("2a1a10"), pelo = H("2a1a10"), ropa = H("6a6a72"), cinto = H("3a2a1a"), hebilla = H("c0c0c8"),
        pantalon = H("3a2a1a"), bota = H("2a1a10"), cuerpo = "tunica", delantal = H("7a4a2a"), peinado = "corto", barba = "larga",
        escala = 1.12, rc = 0.128, adulto = true, gordo = 1.22, mangaCorta = true, cejaRot = -0.2, cejaGruesa = true},
    nomada = {piel = H("c88a60"), ojo = H("2a1a10"), pelo = H("2a1a10"), ropa = H("f0e0c0"), ropa2 = H("c0a070"), cinto = H("a04a2a"),
        pantalon = H("c0a070"), bota = H("8a6040"), cuerpo = "tunicaLarga", tocado = "turbante", gorra = H("f0e0c0"), peinado = "corto",
        barba = "corta", escala = 1.06, rc = 0.13, adulto = true},
    marinera = {piel = PIEL, ojo = H("2a4a8a"), pelo = H("2a2a3a"), ropa = H("ffffff"), rayas = H("2a4a8a"), cinto = H("2a4a8a"),
        hebilla = H("ffd23a"), pantalon = H("2a4a8a"), bota = H("2a2a30"), cuerpo = "tunica", tocado = "boina", gorra = H("2a4a8a"),
        peinado = "largo", escala = 1.02, rc = 0.132, adulto = true, labios = H("d05a6a"), pestanas = true},
    espiritu = {piel = H("bff0c0"), ojo = H("2a8a6a"), pelo = H("ffffff"), ropa = H("6ad08a"), ropa2 = H("c8ffe0"), cinto = H("ffffff"),
        cuerpo = "vestido", tocado = "tiara", peinado = "largo", manga = "abullonada", adulto = true, rc = 0.132, pestanas = true},
    rey = {piel = H("b8a8d8"), ojo = H("ff3a5a"), brillaOjos = true, pelo = H("1a1028"), ropa = H("3a2458"), ropa2 = H("6a1a3a"),
        cinto = H("ffcf3a"), hebilla = H("d04aff"), pantalon = H("2a1a40"), bota = H("1a1028"), guante = H("1a1028"),
        cuerpo = "tunicaLarga", capa = H("7a1a3a"), tocado = "corona", peinado = "largo", barba = "perilla", rc = 0.128, adulto = true,
        hombreras = H("2a2040"), cejaRot = -0.38, cejaGruesa = true, labios = H("4a2040"), serio = true},
    esqueleto = {cuerpo = "huesos", piel = H("eeeadc"), ojo = H("ff6a3a"), brillaOjos = true, rc = 0.13, adulto = true},
    caballero = {cuerpo = "armadura", piel = H("3a3050"), ropa = H("5a5070"), metal = H("9a98b8"), pantalon = H("3a3050"),
        bota = H("5a5478"), guante = H("5a5478"), cinto = H("2a2040"), hebilla = H("d04aff"), tocado = "casco", ojo = H("ff6aff"),
        brillaOjos = true, rc = 0.13, adulto = true, gordo = 1.12},
    yeti = {cuerpo = "yeti", piel = H("8ab4e0"), ropa = H("f4f8ff"), ojo = H("1a2a4a"), rc = 0.17},
}
F.SPEC.ninapasado = F.SPEC.nina
F.SPEC.tenderapasado = F.SPEC.tendera

local function proporciones(s)
    if s.pr then return s.pr end
    local p = {cad = 0.40, hombroY = 0.625, hombroX = 0.162, cuello = 0.69, muslo = 0.17, pierna = 0.23, brazo = 0.15, antebrazo = 0.12, cadX = 0.066}
    if s.adulto then
        p.cad, p.hombroY, p.hombroX, p.cuello = 0.46, 0.725, 0.168, 0.79
        p.muslo, p.pierna, p.brazo, p.antebrazo = 0.21, 0.25, 0.18, 0.15
    end
    if s.cuerpo == "yeti" then
        p.cad, p.hombroY, p.hombroX, p.cuello = 0.34, 0.82, 0.34, 0.9
        p.muslo, p.pierna, p.brazo, p.antebrazo, p.cadX = 0.14, 0.2, 0.24, 0.22, 0.16
    end
    p.rc = s.rc or 0.14
    p.g = s.gordo or 1
    s.pr = p
    return p
end

-- ===================================================== cabeza
local cuentaMechon = 0
local function mechon(b, hx, hy, hz, rx, ry, rz, lon, lat, largo, r, baja, col)
    cuentaMechon = cuentaMechon + 1
    if Q < 1 and cuentaMechon % 2 == 0 then return end
    local x, y, z, nx, ny, nz = PE(hx, hy, hz, rx, ry, rz, lon, lat, -0.012)
    local dx, dy, dz = G.norm(nx * 0.8, ny * 0.5 - baja, nz * 0.8)
    b:tubo(x, y, z, r, x + dx * largo, y + dy * largo, z + dz * largo, 0, col, 3)
end

local function cara(b, s, hx, hy, hz, rx, ry, rz, rc)
    local latO = -0.06
    local sep = 0.37
    local ow, oh = rc * 0.21, rc * 0.29
    if s.cuerpo == "huesos" then
        for lado = -1, 1, 2 do
            local x, y, z, nx, ny, nz = PE(hx, hy, hz, rx, ry, rz, pi / 2 + lado * 0.4, latO, 0.003)
            b:calco(x, y, z, nx, ny, nz, G.elipse(ow * 1.25, oh * 1.05, 7), H("1a1016"))
            x, y, z = PE(hx, hy, hz, rx, ry, rz, pi / 2 + lado * 0.4, latO, 0.007)
            b:calco(x, y, z, nx, ny, nz, G.elipse(ow * 0.42, oh * 0.4, 5), s.ojo)
        end
        local x, y, z, nx, ny, nz = PE(hx, hy, hz, rx, ry, rz, pi / 2, -0.32, 0.004)
        b:calco(x, y, z, nx, ny, nz, {-rc * 0.07, -rc * 0.06, rc * 0.07, -rc * 0.06, 0, rc * 0.07}, H("1a1016"))
        return
    end
    if s.cuerpo == "yeti" then
        local x, y, z, nx, ny, nz = PE(hx, hy, hz, rx, ry, rz, pi / 2, -0.12, 0.003)
        b:calco(x, y, z, nx, ny, nz, G.elipse(rc * 0.62, rc * 0.55, 10), s.piel)
        sep = 0.3; latO = -0.02
    end
    for lado = -1, 1, 2 do
        local lon = pi / 2 + lado * sep
        local x, y, z, nx, ny, nz = PE(hx, hy, hz, rx, ry, rz, lon, latO, 0.006)
        if s.brillaOjos then
            b:calco(x, y, z, nx, ny, nz, G.elipse(ow, oh * 0.6, 7), H("2a1020"), lado * 0.25)
            x, y, z = PE(hx, hy, hz, rx, ry, rz, lon, latO, 0.009)
            b:calco(x, y, z, nx, ny, nz, G.elipse(ow * 0.6, oh * 0.32, 6), s.ojo, lado * 0.25)
        else
            b:calco(x, y, z, nx, ny, nz, G.elipse(ow, oh, 8), BLANCO)
            local x2, y2, z2 = PE(hx, hy, hz, rx, ry, rz, lon - lado * 0.06, latO - 0.025, 0.009)
            b:calco(x2, y2, z2, nx, ny, nz, G.elipse(ow * 0.66, oh * 0.7, 7), s.ojo)
            x2, y2, z2 = PE(hx, hy, hz, rx, ry, rz, lon - lado * 0.06, latO - 0.03, 0.012)
            b:calco(x2, y2, z2, nx, ny, nz, G.elipse(ow * 0.33, oh * 0.38, 5), NEGRO)
            x2, y2, z2 = PE(hx, hy, hz, rx, ry, rz, lon - lado * 0.025, latO + 0.035, 0.014)
            b:calco(x2, y2, z2, nx, ny, nz, G.elipse(ow * 0.17, oh * 0.17, 4), BLANCO)
            if s.pestanas then
                x2, y2, z2 = PE(hx, hy, hz, rx, ry, rz, lon, latO + 0.2, 0.01)
                local t = rc * 0.012
                for k = 0, 2 do
                    local u0, u1 = -ow * 1.05 + k * ow * 0.7, -ow * 1.05 + (k + 1) * ow * 0.7
                    local y0, y1 = -rc * 0.03 * (u0 / ow) ^ 2, -rc * 0.03 * (u1 / ow) ^ 2
                    b:calco(x2, y2, z2, nx, ny, nz, {u0, y0 - t, u1, y1 - t, u1, y1 + t, u0, y0 + t}, NEGRO)
                end
            end
        end
        -- ceja
        if s.cejaArco then
            local x3, y3, z3, n3x, n3y, n3z = PE(hx, hy, hz, rx, ry, rz, lon, latO + 0.4, 0.016)
            local t, w = rc * 0.017, ow * 1.05
            for k = 0, 2 do
                local u0, u1 = -w + k * w * 2 / 3, -w + (k + 1) * w * 2 / 3
                local y0 = rc * 0.05 * (1 - (u0 / w) ^ 2) + lado * u0 / w * rc * 0.028
                local y1 = rc * 0.05 * (1 - (u1 / w) ^ 2) + lado * u1 / w * rc * 0.028
                b:calco(x3, y3, z3, n3x, n3y, n3z, {u0, y0 - t, u1, y1 - t, u1, y1 + t, u0, y0 + t}, osc(s.pelo, 0.25))
            end
        elseif s.cuerpo ~= "yeti" then
            local x3, y3, z3, n3x, n3y, n3z = PE(hx, hy, hz, rx, ry, rz, lon, latO + 0.42, 0.007)
            local g = s.cejaGruesa and 0.035 or 0.022
            b:calco(x3, y3, z3, n3x, n3y, n3z, {-ow * 1.05, -rc * g, ow * 1.05, -rc * g, ow * 1.0, rc * g, -ow * 1.0, rc * g},
                (s.peinado == "calvo") and s.pelo or osc(s.pelo, 0.15), lado * (s.cejaRot or 0))
        end
    end
    -- nariz
    local x, y, z = PE(hx, hy, hz, rx, ry, rz, pi / 2, -0.24, -0.012)
    b:elipsoide(x, y, z, rc * 0.13, rc * 0.14, rc * 0.2, (s.cuerpo == "yeti") and H("2a3a5a") or osc(s.piel, 0.07), 5, 3)
    -- boca
    if s.barba ~= "larga" then
        local nx, ny, nz
        x, y, z, nx, ny, nz = PE(hx, hy, hz, rx, ry, rz, pi / 2, -0.5, 0.006)
        local w, hh = rc * 0.2, rc * 0.1
        if s.sonrisa then
            local t = rc * 0.016
            for k = 0, 3 do
                local u0, u1 = -w * 0.8 + k * w * 0.4, -w * 0.8 + (k + 1) * w * 0.4
                local y0, y1 = rc * 0.05 * (u0 / w) ^ 2, rc * 0.05 * (u1 / w) ^ 2
                b:calco(x, y, z, nx, ny, nz, {u0, y0 - t, u1, y1 - t, u1, y1 + t, u0, y0 + t}, s.labios)
            end
        elseif s.serio then
            b:calco(x, y, z, nx, ny, nz, {-w, -rc * 0.015, w, -rc * 0.04, w, -rc * 0.01, -w, rc * 0.015}, s.labios or H("6a2a2a"))
        else
            local pts = {}
            for i = 0, 6 do local a = pi + i / 6 * pi; pts[#pts + 1] = cos(a) * w; pts[#pts + 1] = sin(a) * hh end
            b:calco(x, y, z, nx, ny, nz, pts, s.labios or H("8a2a2a"))
            if not s.labios then
                local p2 = {}
                for i = 0, 6 do local a = pi + i / 6 * pi; p2[#p2 + 1] = cos(a) * w * 0.55; p2[#p2 + 1] = sin(a) * hh * 0.5 - hh * 0.42 end
                local x2, y2, z2 = PE(hx, hy, hz, rx, ry, rz, pi / 2, -0.5, 0.009)
                b:calco(x2, y2, z2, nx, ny, nz, p2, H("e05a5a"))
            end
        end
    end
    if s.mejillas then
        for lado = -1, 1, 2 do
            local x4, y4, z4, n4x, n4y, n4z = PE(hx, hy, hz, rx, ry, rz, pi / 2 + lado * 0.68, -0.3, 0.005)
            b:calco(x4, y4, z4, n4x, n4y, n4z, G.elipse(rc * 0.13, rc * 0.08, 6), D.mezcla(s.piel, H("ff6a7a"), 0.35))
        end
    end
end

local function cabeza(b, s, p)
    local rc = p.rc
    local hx, hy, hz = 0, rc * 0.95, 0.004
    local rx, ry, rz = rc, rc * 1.05, rc * 0.98
    local piel, pelo = s.piel, s.pelo or s.piel
    local esq, yeti = s.cuerpo == "huesos", s.cuerpo == "yeti"
    -- cuello
    if not yeti then b:tubo(0, -0.07, 0, rc * 0.3, 0, rc * 0.45, 0, rc * 0.28, esq and piel or osc(piel, 0.05), 6) end
    -- craneo (la nuca y la parte de arriba se pintan de pelo)
    local calvo = s.peinado == "calvo"
    local pinta = function(nx, ny, nz)
        if esq then return piel end
        if yeti then return s.ropa end
        if calvo then
            if ny < 0.35 and ny > -0.45 and (nz < -0.2 or abs(nx) > 0.82) then return pelo end
            return piel
        end
        if ny > 0.52 or (nz < -0.12 and ny > -0.6) or (abs(nx) > 0.72 and ny > 0.08 and nz < 0.3) then return pelo end
        return piel
    end
    b:textura(yeti and "pelo" or nil, 0.3)
    b:elipsoide(hx, hy, hz, rx, ry, rz, piel, S(9), S(6), {pinta = pinta, ku = 3})
    b:textura(nil)
    -- orejas
    if not esq and s.tocado ~= "casco" then
        for lado = -1, 1, 2 do
            local x, y, z = PE(hx, hy, hz, rx, ry, rz, (lado < 0) and pi or 0, -0.08, -0.008)
            if yeti then
                b:tubo(x, y + rc * 0.5, z, rc * 0.12, x + lado * rc * 0.35, y + rc * 1.0, z, 0, H("c8b080"), 5)
            else
                b:elipsoide(x, y, z, rc * 0.13, rc * 0.26, rc * 0.18, osc(piel, 0.04), 5, 3)
            end
        end
    end
    -- mandibula de calavera
    if esq then
        b:elipsoide(hx, hy - ry * 0.62, hz + rz * 0.2, rx * 0.72, ry * 0.32, rz * 0.72, osc(piel, 0.06), S(7), S(3))
        local x, y, z, nx, ny, nz = PE(hx, hy - ry * 0.62, hz + rz * 0.2, rx * 0.72, ry * 0.32, rz * 0.72, pi / 2, 0.25, 0.004)
        b:calco(x, y, z, nx, ny, nz, {-rc * 0.3, -rc * 0.05, rc * 0.3, -rc * 0.05, rc * 0.3, rc * 0.05, -rc * 0.3, rc * 0.05}, H("1a1016"))
        for i = -2, 2 do
            local x2, y2, z2 = PE(hx, hy - ry * 0.62, hz + rz * 0.2, rx * 0.72, ry * 0.32, rz * 0.72, pi / 2 + i * 0.22, 0.25, 0.008)
            b:calco(x2, y2, z2, nx, ny, nz, {-rc * 0.035, -rc * 0.04, rc * 0.035, -rc * 0.04, rc * 0.035, rc * 0.045, -rc * 0.035, rc * 0.045}, BLANCO)
        end
    end
    if s.tocado ~= "casco" then cara(b, s, hx, hy, hz, rx, ry, rz, rc) end
    -- ---------- pelo
    local pz = s.peinado
    local cubre = (s.tocado == "gorra" or s.tocado == "panuelo" or s.tocado == "turbante" or s.tocado == "casco")
    b:textura("pelo", 0.12)
    if pz == "corto" then
        if not cubre then
            b:elipsoide(hx, hy + ry * 0.02, hz - rz * 0.04, rx * 1.07, ry * 1.06, rz * 1.06, pelo, S(9), S(3), {lat0 = 0.42, ku = 4})
            for i = -2, 2 do mechon(b, hx, hy, hz, rx * 1.05, ry * 1.05, rz * 1.05, pi / 2 + i * 0.28, 0.62, rc * 0.42, rc * 0.14, 0.6, pelo) end
        end
        -- patillas, flequillo y nuca
        for i = -1, 1, 2 do
            mechon(b, hx, hy, hz, rx, ry, rz, pi / 2 + i * 0.25, 0.42, rc * 0.38, rc * 0.13, 1.2, pelo)
            mechon(b, hx, hy, hz, rx, ry, rz, pi / 2 + i * 0.6, 0.38, rc * 0.36, rc * 0.12, 1.3, pelo)
            mechon(b, hx, hy, hz, rx, ry, rz, pi / 2 + i * 1.15, 0.12, rc * 0.4, rc * 0.13, 1.4, pelo)
            mechon(b, hx, hy, hz, rx, ry, rz, -pi / 2 + i * 0.45, -0.15, rc * 0.42, rc * 0.15, 1.2, pelo)
        end
        mechon(b, hx, hy, hz, rx, ry, rz, -pi / 2, -0.25, rc * 0.45, rc * 0.16, 1.2, pelo)
    elseif pz == "largo" then
        b:elipsoide(hx, hy + ry * 0.02, hz - rz * 0.05, rx * 1.08, ry * 1.07, rz * 1.08, pelo, S(10), S(4), {lat0 = 0.18, ku = 4})
        b:elipsoide(hx, hy - ry * 0.85, hz - rz * 0.42, rx * 1.02, ry * 1.55, rz * 0.6, pelo, S(8), S(5), {ku = 4})
        for i = -1, 1, 2 do
            b:tubo(hx + i * rx * 0.92, hy + ry * 0.1, hz + rz * 0.05, rc * 0.26, hx + i * rx * 0.98, hy - ry * 1.7, hz + rz * 0.12, rc * 0.08, pelo, 5)
            mechon(b, hx, hy, hz, rx * 1.05, ry * 1.05, rz * 1.05, pi / 2 + i * 0.3, 0.6, rc * (s.flequilloCorto and 0.26 or 0.4), rc * 0.17, 1.1, pelo)
            mechon(b, hx, hy, hz, rx * 1.05, ry * 1.05, rz * 1.05, pi / 2 + i * 0.75, 0.42, rc * 0.42, rc * 0.17, 1.2, pelo)
        end
        if not s.flequilloCorto then mechon(b, hx, hy, hz, rx * 1.05, ry * 1.05, rz * 1.05, pi / 2, 0.62, rc * 0.36, rc * 0.15, 1.0, pelo) end
        if s.trenza then
            for k = 0, 4 do
                b:elipsoide(hx, hy - ry * (1.0 + k * 0.42), hz - rz * (0.95 - k * 0.04), rc * (0.2 - k * 0.02), rc * 0.24, rc * (0.18 - k * 0.015), osc(pelo, (k % 2) * 0.1), 5, 3)
            end
            b:textura(nil)
            b:elipsoide(hx, hy - ry * 3.0, hz - rz * 0.78, rc * 0.1, rc * 0.08, rc * 0.1, s.cinto or BLANCO, 5, 2)
            b:textura("pelo", 0.12)
        end
    elseif pz == "coletas" then
        b:elipsoide(hx, hy + ry * 0.02, hz - rz * 0.05, rx * 1.07, ry * 1.06, rz * 1.07, pelo, S(10), S(4), {lat0 = 0.25, ku = 4})
        for i = -1, 1, 2 do
            b:elipsoide(hx + i * rx * 1.22, hy + ry * 0.1, hz - rz * 0.25, rc * 0.32, rc * 0.48, rc * 0.32, pelo, S(6), S(4))
            b:textura(nil)
            b:elipsoide(hx + i * rx * 1.02, hy + ry * 0.32, hz - rz * 0.25, rc * 0.12, rc * 0.12, rc * 0.12, s.cinto or H("e8604a"), 5, 3)
            b:textura("pelo", 0.12)
            mechon(b, hx, hy, hz, rx * 1.05, ry * 1.05, rz * 1.05, pi / 2 + i * 0.35, 0.5, rc * 0.4, rc * 0.17, 1.1, pelo)
        end
    elseif pz == "mono" then
        b:elipsoide(hx, hy + ry * 0.02, hz - rz * 0.05, rx * 1.06, ry * 1.05, rz * 1.06, pelo, S(9), S(4), {lat0 = 0.2, ku = 4})
        b:elipsoide(hx, hy + ry * 0.8, hz - rz * 0.55, rc * 0.42, rc * 0.38, rc * 0.42, pelo, S(6), S(4))
    end
    b:textura(nil)
    -- ---------- barba
    if s.barba == "larga" then
        b:textura("pelo", 0.1)
        b:elipsoide(hx, hy - ry * 0.55, hz + rz * 0.52, rx * 0.68, ry * 0.5, rz * 0.45, pelo, S(7), S(4))
        b:tubo(hx, hy - ry * 0.75, hz + rz * 0.62, rc * 0.5, hx, hy - ry * 1.75, hz + rz * 0.55, 0, pelo, 6)
        for i = -1, 1, 2 do
            local x, y, z = PE(hx, hy, hz, rx, ry, rz, pi / 2 + i * 0.12, -0.38, -0.005)
            b:tubo(x, y, z, rc * 0.08, x + i * rc * 0.5, y - rc * 0.22, z - rc * 0.08, 0.01, pelo, 4)
        end
        b:textura(nil)
    elseif s.barba == "corta" then
        b:textura("pelo", 0.1)
        b:elipsoide(hx, hy - ry * 0.25, hz + rz * 0.12, rx * 0.98, ry * 0.78, rz * 0.93, pelo, S(8), S(3), {lat1 = -0.35})
        b:textura(nil)
    elseif s.barba == "perilla" then
        local x, y, z = PE(hx, hy, hz, rx, ry, rz, pi / 2, -0.85, -0.01)
        b:tubo(x, y + 0.01, z, rc * 0.2, x, y - rc * 0.55, z + rc * 0.15, 0, pelo, 5)
        for i = -1, 1, 2 do
            local x2, y2, z2 = PE(hx, hy, hz, rx, ry, rz, pi / 2 + i * 0.1, -0.38, -0.005)
            b:tubo(x2, y2, z2, rc * 0.05, x2 + i * rc * 0.45, y2 - rc * 0.12, z2 - rc * 0.1, 0, pelo, 4)
        end
    end
    -- ---------- tocados
    local t = s.tocado
    if t == "gorra" then
        local g = s.gorra
        b:textura("tela", 0.15)
        b.m = G.matriz(hx, hy + ry * 0.02, hz - 0.004, 0, -0.26, 0)
        local grx, gry, grz = rx * 1.1, ry * 1.05, rz * 1.11
        b:elipsoide(0, 0, 0, grx, gry, grz, g, 10, 4, {lat0 = 0.1, ku = 4})
        b:textura(nil)
        -- boton amarillo arriba
        b:elipsoide(0, gry, 0, rc * 0.13, rc * 0.08, rc * 0.13, s.boton or H("ffd23a"), 5, 2)
        -- visera
        b.m = G.matriz(hx, hy + ry * 0.35, hz + rz * 0.72, 0, -0.12, 0)
        b:elipsoide(0, 0, 0, rx * 0.88, rc * 0.07, rz * 0.72, osc(g, 0.12), 7, 2, {lat0 = -0.5})
        b.m = nil
    elseif t == "tiara" then
        local y = hy + ry * 0.5
        local r = rx * 1.08 * cos(0.5) + 0.006
        local oro = s.metalTiara or H("ffd84a")
        b:textura("metal", 0.1)
        b:torno({{y - rc * 0.07, r}, {y + rc * 0.07, r * 0.97}}, oro, S(10), {kz = rz / rx})
        for i = -1, 1 do
            local a = pi / 2 + i * 0.45
            local px, pz2 = cos(a) * r, sin(a) * r * rz / rx
            b:tubo(px, y, pz2, rc * 0.07, px * 1.02, y + rc * ((i == 0) and 0.42 or 0.28), pz2 * 1.02, 0, oro, 4)
        end
        b:textura(nil)
        b:octaedro(0, y + rc * 0.02, r * rz / rx + 0.008, rc * 0.09, rc * 0.12, s.gema or H("ff4a8a"))
    elseif t == "tiaraSol" then
        local y = hy + ry * 0.48
        local r = rx * 1.08 * cos(0.48) + 0.006
        local oro = H("ffd84a")
        b:textura("metal", 0.1)
        b:torno({{y - rc * 0.06, r}, {y + rc * 0.06, r * 0.97}}, oro, 10, {kz = rz / rx})
        b:textura(nil)
        -- medio sol con rayos sobre la frente
        local fz = r * rz / rx + 0.012
        local sol = {}
        for i = 0, 8 do local a = i / 8 * pi; sol[#sol + 1] = cos(a) * rc * 0.24; sol[#sol + 1] = sin(a) * rc * 0.24 end
        b:calco(0, y + rc * 0.04, fz, 0, 0.25, 1, sol, oro)
        for i = 0, 6 do
            local a = 0.15 + i / 6 * (pi - 0.3)
            local ca, sa = cos(a), sin(a)
            b:calco(0, y + rc * 0.04, fz - 0.002, 0, 0.25, 1, {ca * rc * 0.2 - sa * rc * 0.05, sa * rc * 0.2 + ca * rc * 0.05, ca * rc * 0.5, sa * rc * 0.5,
                ca * rc * 0.2 + sa * rc * 0.05, sa * rc * 0.2 - ca * rc * 0.05}, H("ffb43a"))
        end
        b:octaedro(0, y + rc * 0.1, fz + 0.006, rc * 0.07, rc * 0.08, H("ff7a5a"))
    elseif t == "corona" then
        local y = hy + ry * 0.45
        local r = rx * 1.02
        local oro = H("ffcf3a")
        b:textura("metal", 0.1)
        b:torno({{y, r * 0.98}, {y + rc * 0.35, r * 1.04}, {y + rc * 0.35, r * 0.96}}, oro, S(10))
        for i = 0, 6 do
            local a = i / 7 * 2 * pi + pi / 2
            b:tubo(cos(a) * r, y + rc * 0.3, sin(a) * r, rc * 0.13, cos(a) * r * 1.1, y + rc * 0.95, sin(a) * r * 1.1, 0, oro, 4)
        end
        b:textura(nil)
        b:octaedro(0, y + rc * 0.17, r + 0.01, rc * 0.12, rc * 0.15, H("d04aff"))
    elseif t == "panuelo" or t == "turbante" then
        local g = s.gorra
        b:textura("tela", 0.12)
        local k = (t == "turbante") and 1.16 or 1.09
        b:elipsoide(hx, hy + ry * 0.05, hz - rz * 0.03, rx * k, ry * k, rz * k, g, S(10), S(4), {lat0 = (t == "turbante") and 0.05 or 0.2, ku = 4})
        if t == "turbante" then
            b:torno({{hy + ry * 0.05, rx * 1.2}, {hy + ry * 0.35, rx * 1.16}}, osc(g, 0.08), S(10), {kz = 1.0})
            b:textura(nil)
            b:octaedro(0, hy + ry * 0.4, rz * 1.18, rc * 0.1, rc * 0.14, H("e83a4a"))
        else
            b:elipsoide(hx, hy + ry * 0.2, hz - rz * 1.08, rc * 0.2, rc * 0.18, rc * 0.18, g, 5, 3)
            b:tubo(hx, hy + ry * 0.15, hz - rz * 1.1, rc * 0.12, hx - rc * 0.2, hy - ry * 0.6, hz - rz * 1.2, rc * 0.04, g, 4, {kz = 0.4})
        end
        b:textura(nil)
    elseif t == "sombrero" then
        local g = s.gorra
        local y = hy + ry * 0.55
        b:textura("tela", 0.2)
        b:torno({{y - 0.01, rx * 1.9, osc(g, 0.08)}, {y + 0.012, rx * 1.92}, {y + 0.02, rx * 1.0}}, g, S(10))
        b:torno({{y, rx * 1.0}, {y + rc * 0.6, rx * 0.88}, {y + rc * 0.68, 0}}, g, S(9))
        b:textura(nil)
        b:torno({{y + 0.02, rx * 1.01}, {y + rc * 0.18, rx * 0.98}}, H("5a3a1a"), S(9))
    elseif t == "boina" then
        local g = s.gorra
        b:textura("tela", 0.15)
        b:elipsoide(hx, hy + ry * 0.62, hz - rz * 0.05, rx * 1.18, ry * 0.42, rz * 1.15, g, S(10), S(4), {ku = 4})
        b:textura(nil)
        b:elipsoide(hx, hy + ry * 1.0, hz, rc * 0.1, rc * 0.08, rc * 0.1, H("e83a4a"), 5, 2)
        b:torno({{hy + ry * 0.45, rx * 1.02}, {hy + ry * 0.62, rx * 1.05}}, BLANCO, S(10))
    elseif t == "casco" then
        local m = s.metal
        b:textura("metal", 0.15)
        b:elipsoide(hx, hy + ry * 0.05, hz, rx * 1.15, ry * 1.12, rz * 1.15, m, S(10), S(6), {lat0 = -0.75, ku = 4})
        b:textura(nil)
        local x, y, z, nx, ny, nz = PE(hx, hy + ry * 0.05, hz, rx * 1.15, ry * 1.12, rz * 1.15, pi / 2, -0.02, 0.004)
        b:calco(x, y, z, nx, ny, nz, {-rc * 0.7, -rc * 0.1, rc * 0.7, -rc * 0.1, rc * 0.7, rc * 0.1, -rc * 0.7, rc * 0.1}, H("140c20"))
        for lado = -1, 1, 2 do
            local x2, y2, z2 = PE(hx, hy + ry * 0.05, hz, rx * 1.15, ry * 1.12, rz * 1.15, pi / 2 + lado * 0.3, -0.02, 0.008)
            b:calco(x2, y2, z2, nx, ny, nz, G.elipse(rc * 0.12, rc * 0.06, 5), s.ojo)
        end
        -- cresta
        b:textura("pelo", 0.1)
        for i = 0, 4 do
            local a = 0.3 + i * 0.32
            local px, py = 0, hy + ry * 1.05 * sin(a) + 0.02
            local pz2 = rz * 1.1 * cos(a) - 0.01
            b:tubo(px, py, pz2, rc * 0.12, px, py + rc * 0.45, pz2 - rc * 0.2, 0, H("d04aff"), 4)
        end
        b:textura(nil)
    end
end

-- ===================================================== cuerpo (torso, falda, capa...)
local function cuerpo(b, s, p)
    local ropa = s.ropa or H("888888")
    local cad, hy, g = p.cad, p.hombroY, p.g
    local kz = 0.76
    local tc = s.cuerpo
    if tc == "huesos" then
        local hueso = s.piel
        b:tubo(0, cad - 0.02, 0, 0.026, 0, hy + 0.07, -0.01, 0.022, hueso, 5)
        b:elipsoide(0, cad, 0, 0.11, 0.055, 0.075, hueso, S(7), S(3))
        for i = 0, 2 do
            local y = hy - 0.05 - i * 0.065
            local r = 0.115 - i * 0.012
            b:torno({{y, r}, {y + 0.022, r * 1.02}}, osc(hueso, i * 0.04), S(9), {kz = 0.72, z = 0.01})
        end
        b:tubo(-p.hombroX, hy + 0.01, 0, 0.02, p.hombroX, hy + 0.01, 0, 0.02, hueso, 4)
        return
    end
    if tc == "yeti" then
        b:textura("pelo", 0.25)
        b:elipsoide(0, 0.6, 0, 0.42 * g, 0.42, 0.36, ropa, S(10), S(6), {ku = 5})
        for i = 0, 9 do
            local a = i / 10 * 2 * pi
            local x, y, z = cos(a) * 0.36, 0.42 + (i % 3) * 0.16, sin(a) * 0.3
            b:tubo(x, y, z, 0.07, x * 1.3, y - 0.12, z * 1.3, 0, osc(ropa, 0.04), 4)
        end
        b:textura(nil)
        local x, y, z, nx, ny, nz = PE(0, 0.6, 0, 0.42 * g, 0.42, 0.36, pi / 2, -0.1, 0.004)
        b:calco(x, y, z, nx, ny, nz, G.elipse(0.2, 0.24, 9), D.mezcla(ropa, s.piel, 0.35))
        return
    end
    local w, pecho = 0.122 * g, 0.148 * g
    local metal = tc == "armadura"
    local cinto, hebilla = s.cinto or osc(ropa, 0.4), s.hebilla or H("ffd23a")
    local tex = metal and "metal" or "tela"
    b:textura(tex, metal and 0.3 or 0.18)
    -- parte de arriba (comun)
    local arriba = {
        {cad + 0.05, w * 1.01, ropa, 0, 0}, {cad + (hy - cad) * 0.45, pecho * 0.94, nil, 0, 0}, {hy - 0.025, pecho, nil, 0, 0},
        {hy + 0.022, pecho * 0.86, nil, 0, 0}, {hy + 0.05, 0.08 * g, nil, 0, 0}, {hy + 0.068, 0.046, nil, 0, 0}}
    local perfil, ondas = {}, 0.06
    if tc == "tunica" or metal then
        perfil = {{cad - 0.1, w * 1.22, osc(ropa, 0.14), 0, 1}, {cad - 0.075, w * 1.18, nil, 0, 1}, {cad - 0.01, w, nil, 0, 0.2},
            {cad, w, cinto, 0, 0}, {cad + 0.05, w * 1.01, cinto, 0, 0}}
        if metal then perfil[1][3] = osc(s.metal, 0.2); perfil[2][3] = s.metal; ropa = s.metal; arriba[1][3] = s.metal end
    elseif tc == "tunicaLarga" then
        local orla = s.ropa2 or osc(ropa, 0.2)
        perfil = {{0.03, w * 1.6, orla, 0, 1}, {0.07, w * 1.58, orla, 0, 1}, {0.075, w * 1.56, ropa, 0, 1}, {0.22, w * 1.38, nil, 0, 0.8},
            {cad - 0.02, w * 1.05, nil, 0, 0.2}, {cad, w, cinto, 0, 0}, {cad + 0.05, w * 1.01, cinto, 0, 0}}
        ondas = 0.07
    elseif tc == "vestido" then
        local orla = s.ropa2 or BLANCO
        local abajo = s.ropa3 or ropa
        perfil = {{0.0, 0.3, orla, 0, 1}, {0.045, 0.3, orla, 0, 1}, {0.05, 0.29, abajo, 0, 1}, {0.17, 0.255, D.mezcla(abajo, ropa, 0.3), 0, 1},
            {0.3, 0.19, D.mezcla(abajo, ropa, 0.65), 0, 0.7}, {cad - 0.03, 0.118, ropa, 0, 0.25}, {cad, 0.105, cinto, 0, 0}, {cad + 0.04, 0.104, cinto, 0, 0}}
        arriba[1] = {cad + 0.04, 0.104, ropa, 0, 0}
        ondas = 0.09
    elseif tc == "falda" then
        local orla = s.ropa2 or BLANCO
        perfil = {{0.17, 0.2, orla, 0, 1}, {0.2, 0.2, orla, 0, 1}, {0.205, 0.195, ropa, 0, 1}, {cad - 0.03, 0.125, nil, 0, 0.3},
            {cad, 0.112, cinto, 0, 0}, {cad + 0.035, 0.112, cinto, 0, 0}}
        arriba[1] = {cad + 0.035, 0.112, ropa, 0, 0}
        ondas = 0.08
    elseif tc == "faldaLarga" then
        perfil = {{0.04, 0.24 * g, osc(ropa, 0.15), 0, 1}, {0.07, 0.235 * g, ropa, 0, 1}, {0.25, 0.19 * g, nil, 0, 0.6},
            {cad - 0.02, 0.13 * g, nil, 0, 0.2}, {cad, 0.125 * g, cinto, 0, 0}, {cad + 0.04, 0.125 * g, cinto, 0, 0}}
        arriba[1] = {cad + 0.04, 0.125 * g, ropa, 0, 0}
        ondas = 0.06
    end
    for _, q in ipairs(arriba) do perfil[#perfil + 1] = q end
    b:torno(perfil, ropa, S((tc == "vestido") and 10 or 8), {kz = kz, ondas = ondas, k = (tc == "vestido") and 5 or 4, ku = 3})
    b:textura(nil)
    local frente = function(y, r) return r * kz + 0.004 end
    -- hebilla
    local wy = perfil[#perfil - #arriba][2]
    local by = cad + ((tc == "vestido" or tc == "falda" or tc == "faldaLarga") and 0.02 or 0.025)
    if tc ~= "vestido" then
        b:calco(0, by, frente(by, wy), 0, 0, 1, {-0.026, -0.022, 0.026, -0.022, 0.026, 0.022, -0.026, 0.022}, hebilla)
        b:calco(0, by, frente(by, wy) + 0.003, 0, 0, 1, {-0.013, -0.01, 0.013, -0.01, 0.013, 0.01, -0.013, 0.01}, osc(cinto, 0.3))
    else
        b:octaedro(0, by, frente(by, wy) + 0.006, 0.024, 0.03, H("ff4a8a"))
        local cy = cad + (hy - cad) * 0.55
        if s.sol then
            -- emblema de sol naciente en el pecho
            local z = frente(cy, 0.135) + 0.006
            b:calco(0, cy, z, 0, 0.1, 1, G.elipse(0.03, 0.03, 8), H("ffd23a"))
            for i = 0, 7 do
                local a = i / 8 * 2 * pi
                local ca, sa = cos(a), sin(a)
                b:calco(0, cy, z - 0.002, 0, 0.1, 1, {ca * 0.028 - sa * 0.01, sa * 0.028 + ca * 0.01, ca * 0.052, sa * 0.052, ca * 0.028 + sa * 0.01, sa * 0.028 - ca * 0.01}, H("ffaa3a"))
            end
        else
            -- corpino
            b:calco(0, cy, frente(cy, 0.13) + 0.004, 0, 0.15, 1, {-0.06, 0.07, 0.06, 0.07, 0, -0.08}, s.ropa2 or BLANCO)
        end
    end
    -- cuello de la camisa
    if tc == "tunica" and not metal then
        b:calco(0, hy + 0.02, frente(hy, pecho * 0.88) + 0.004, 0, 0.4, 1, {-0.055, 0.025, 0.055, 0.025, 0, -0.05}, s.cuello or cla(ropa, 0.6))
        b:calco(0, hy + 0.01, frente(hy, pecho * 0.88) + 0.007, 0, 0.4, 1, {-0.03, 0.03, 0.03, 0.03, 0, -0.03}, osc(s.piel, 0.05))
    end
    -- rayas de marinera
    if s.rayas then
        for i = 0, 2 do
            local y = cad + 0.08 + i * 0.065
            local f = (y - (cad + 0.05)) / ((cad + (hy - cad) * 0.45) - (cad + 0.05))
            local r = (w * 1.01 + (pecho * 0.94 - w * 1.01) * min(1, f)) * 1.03
            b:torno({{y, r}, {y + 0.024, r * 1.01}}, s.rayas, S(10), {kz = kz})
        end
    end
    -- delantal (plano delante del cuerpo)
    if s.delantal then
        b:textura("cuero", 0.2)
        local y0, y1 = (tc == "faldaLarga") and 0.08 or cad - 0.09, (tc == "faldaLarga") and cad + 0.03 or hy - 0.04
        local r0 = (tc == "faldaLarga") and 0.235 * g or w * 1.2
        local r1 = (tc == "faldaLarga") and 0.13 * g or pecho
        local z0, z1 = r0 * kz + 0.012, r1 * kz + 0.01
        local c = s.delantal
        b:triS({-0.1, y1, z1, 0, 0.2, 1, c}, {0.1, y1, z1, 0, 0.2, 1, c}, {0.13, y0, z0, 0, 0.2, 1, c})
        b:triS({-0.1, y1, z1, 0, 0.2, 1, c}, {0.13, y0, z0, 0, 0.2, 1, c}, {-0.13, y0, z0, 0, 0.2, 1, c})
        b:textura(nil)
    end
    -- hombreras
    if s.hombreras or metal then
        local c = s.hombreras or s.metal
        b:textura("metal", 0.2)
        for lado = -1, 1, 2 do
            b:elipsoide(lado * (p.hombroX + 0.01), hy + 0.01, 0, 0.075, 0.06, 0.075, c, S(7), S(4), {lat0 = -0.4})
            if s.hombreras then b:tubo(lado * (p.hombroX + 0.02), hy + 0.05, 0, 0.03, lado * (p.hombroX + 0.08), hy + 0.15, 0, 0, H("ffcf3a"), 4) end
        end
        b:textura(nil)
    end
    -- capa
    if s.capa then
        local c = s.capa
        b:textura("tela", 0.25)
        local filas = {{hy + 0.05, 0.15, 0}, {hy - 0.15, 0.2, 0.3}, {0.3, 0.3, 0.8}, {0.04, 0.36, 1}}
        if s.capaCorta then filas = {{hy + 0.05, 0.15, 0}, {hy - 0.12, 0.2, 0.3}, {cad - 0.12, 0.27, 1}} end
        local nA = 7
        local P = {}
        for j, f in ipairs(filas) do
            P[j] = {}
            for i = 0, nA do
                local a = pi * 1.12 + i / nA * pi * 0.76
                local r = f[2] * (1 + f[3] * 0.08 * cos(i * 2.6))
                local nx, ny, nz = G.norm(cos(a), 0.15, sin(a))
                P[j][i] = {cos(a) * r, f[1], sin(a) * r * 0.85 - 0.02, nx, ny, nz, (j == #filas) and osc(c, 0.2) or c}
            end
        end
        for j = 1, #filas - 1 do
            for i = 0, nA - 1 do
                b:triS(P[j][i], P[j][i + 1], P[j + 1][i + 1]); b:triS(P[j][i], P[j + 1][i + 1], P[j + 1][i])
            end
        end
        b:textura(nil)
    end
end

-- ===================================================== brazos y piernas
local function brazoSup(b, s, p)
    local tc = s.cuerpo
    if tc == "huesos" then
        b:elipsoide(0, 0, 0, 0.035, 0.035, 0.035, s.piel, 5, 3)
        b:tubo(0, 0, 0, 0.018, 0, -p.brazo, 0, 0.016, s.piel, 4)
        return
    end
    if tc == "yeti" then
        b:textura("pelo", 0.2)
        b:elipsoide(0, -p.brazo * 0.45, 0, 0.1, p.brazo * 0.65, 0.095, s.ropa, S(7), S(4), {ku = 3})
        b:textura(nil)
        return
    end
    local metal = tc == "armadura"
    local manga = metal and s.metal or (s.manga2 or s.ropa)
    b:textura(metal and "metal" or "tela", 0.15)
    if s.manga == "abullonada" then
        b:elipsoide(0, -0.025, 0, 0.068, 0.062, 0.066, s.ropa2 or manga, S(7), S(4))
        b:textura(nil)
        b:tubo(0, -0.04, 0, 0.034, 0, -p.brazo, 0, 0.03, s.piel, 6)
        b:elipsoide(0, -p.brazo, 0, 0.03, 0.03, 0.03, s.piel, 5, 3)
        return
    end
    b:elipsoide(0, -0.01, 0, 0.056 * p.g, 0.056, 0.056 * p.g, manga, S(6), S(3))
    if s.mangaCorta then
        b:tubo(0, -0.01, 0, 0.055 * p.g, 0, -p.brazo * 0.45, 0, 0.052 * p.g, manga, 6)
        b:textura(nil)
        b:tubo(0, -p.brazo * 0.45, 0, 0.046 * p.g, 0, -p.brazo, 0, 0.042 * p.g, s.piel, 6)
        b:elipsoide(0, -p.brazo, 0, 0.042 * p.g, 0.042, 0.042 * p.g, s.piel, 5, 3)
    else
        b:tubo(0, -0.01, 0, 0.047 * p.g, 0, -p.brazo, 0, 0.042 * p.g, manga, 6)
        b:elipsoide(0, -p.brazo, 0, 0.042 * p.g, 0.042, 0.042 * p.g, manga, 5, 2)
    end
    b:textura(nil)
end

local function antebrazo(b, s, p)
    local tc = s.cuerpo
    local L = p.antebrazo
    if tc == "huesos" then
        b:tubo(0, 0, 0, 0.016, 0, -L, 0, 0.014, s.piel, 4)
        b:elipsoide(0, -L - 0.03, 0.005, 0.028, 0.038, 0.02, s.piel, 5, 3)
        return
    end
    if tc == "yeti" then
        b:textura("pelo", 0.2)
        b:tubo(0, 0, 0, 0.085, 0, -L, 0, 0.075, s.ropa, 7)
        b:textura(nil)
        b:elipsoide(0, -L - 0.05, 0.01, 0.08, 0.075, 0.065, s.piel, S(7), S(4))
        for i = -1, 1 do b:tubo(i * 0.04, -L - 0.1, 0.04, 0.014, i * 0.045, -L - 0.14, 0.07, 0, H("e8e0d0"), 4) end
        return
    end
    local metal = tc == "armadura"
    local col = s.piel
    if metal then col = s.metal elseif not s.mangaCorta and s.manga ~= "abullonada" and s.mangaLarga then col = s.ropa end
    local guante = s.guante
    b:textura(metal and "metal" or nil, 0.15)
    b:tubo(0, 0, 0, 0.039 * p.g, 0, -L, 0, 0.033 * p.g, col, 6)
    local mano = guante or s.piel
    if guante then
        b:textura("cuero", 0.1)
        b:torno({{-L + 0.04, 0.045 * p.g}, {-L - 0.005, 0.042 * p.g}}, guante, S(6))
    end
    -- mano tipo manopla con pulgar
    b:elipsoide(0, -L - 0.035, 0.006, 0.036 * p.g, 0.045, 0.03 * p.g, mano, S(6), S(3))
    b:elipsoide(0, -L - 0.022, 0.032, 0.014, 0.022, 0.014, mano, 4, 2)
    b:textura(nil)
end

local function muslo(b, s, p)
    local tc = s.cuerpo
    if tc == "huesos" then
        b:elipsoide(0, 0, 0, 0.03, 0.03, 0.03, s.piel, 5, 3)
        b:tubo(0, 0, 0, 0.02, 0, -p.muslo, 0, 0.018, s.piel, 4)
        b:elipsoide(0, -p.muslo, 0, 0.026, 0.026, 0.026, s.piel, 5, 3)
        return
    end
    if tc == "yeti" then
        b:textura("pelo", 0.2)
        b:elipsoide(0, -p.muslo * 0.5, 0, 0.11, p.muslo * 0.75, 0.1, s.ropa, S(7), S(4))
        b:textura(nil)
        return
    end
    local metal = tc == "armadura"
    local c = metal and s.metal or (s.pantalon or H("3a3a4a"))
    b:textura(metal and "metal" or "tela", 0.15)
    b:tubo(0, 0.02, 0, 0.058 * p.g, 0, -p.muslo, 0, 0.049 * p.g, c, 6)
    b:elipsoide(0, -p.muslo, 0, 0.048 * p.g, 0.045, 0.048 * p.g, c, 5, 2)
    b:textura(nil)
end

local function pierna(b, s, p)
    local tc = s.cuerpo
    local L = p.pierna
    if tc == "huesos" then
        b:tubo(0, 0, 0, 0.017, 0, -L + 0.03, 0, 0.015, s.piel, 4)
        b:elipsoide(0, -L + 0.02, 0.03, 0.035, 0.022, 0.06, s.piel, 5, 3)
        return
    end
    if tc == "yeti" then
        b:textura("pelo", 0.2)
        b:tubo(0, 0, 0, 0.09, 0, -L + 0.05, 0, 0.085, s.ropa, 7)
        b:textura(nil)
        b:elipsoide(0, -L + 0.04, 0.04, 0.1, 0.05, 0.14, s.piel, S(7), S(4))
        return
    end
    local metal = tc == "armadura"
    local c = metal and s.metal or (s.pantalon or H("3a3a4a"))
    local bota = s.bota or H("5a3a22")
    b:textura(metal and "metal" or "tela", 0.15)
    b:tubo(0, 0, 0, 0.047 * p.g, 0, -L * 0.42, 0, 0.044 * p.g, c, 6)
    b:textura("cuero", 0.12)
    b:torno({{-L, 0.0, osc(bota, 0.45)}, {-L, 0.048, osc(bota, 0.45)}, {-L + 0.03, 0.052}, {-L * 0.45, 0.056}, {-L * 0.36, 0.06}, {-L * 0.36, 0.044}}, bota, S(6))
    b:elipsoide(0, -L + 0.028, 0.042, 0.048, 0.032, 0.075, bota, S(6), S(3))
    b:textura(nil)
end

-- ===================================================== armas
function F.espada(n)
    return hacer("espada" .. n, function(b)
        local hoja = ({H("c8a070"), H("dfe8f2"), H("ffe080"), H("5a3a8a")})[n] or H("dfe8f2")
        local guarda = ({H("8a6a3a"), H("4a6ad0"), H("ff6a3a"), H("1a1028")})[n] or H("8a6a3a")
        b:textura((n == 1) and "madera" or "metal", 0.15)
        b:tubo(0, 0.07, 0, 0.032, 0, 0.5, 0, 0.027, hoja, 4, {kz = 0.25})
        b:tubo(0, 0.5, 0, 0.027, 0, 0.6, 0, 0, hoja, 4, {kz = 0.25})
        if n > 1 then b:calco(0, 0.3, 0.0085, 0, 0, 1, {-0.006, -0.2, 0.006, -0.2, 0.006, 0.18, -0.006, 0.18}, osc(hoja, 0.25)) end
        b:textura("metal", 0.1)
        b:tubo(-0.085, 0.065, 0, 0.02, 0.085, 0.065, 0, 0.02, guarda, 4)
        b:elipsoide(-0.09, 0.065, 0, 0.026, 0.026, 0.026, H("ffd23a"), 4, 2)
        b:elipsoide(0.09, 0.065, 0, 0.026, 0.026, 0.026, H("ffd23a"), 4, 2)
        b:textura("cuero", 0.08)
        b:tubo(0, -0.07, 0, 0.02, 0, 0.06, 0, 0.02, H("6a4024"), 5)
        b:textura(nil)
        b:elipsoide(0, -0.085, 0, 0.028, 0.028, 0.028, H("ffd23a"), 4, 2)
        if n == 3 or n == 4 then b:octaedro(0, 0.065, 0.024, 0.02, 0.025, (n == 4) and H("d04aff") or H("4ad0ff")) end
    end)
end
function F.escudo()
    return hacer("escudo", function(b)
        local borde = {{-0.14, 0.17}, {-0.07, 0.185}, {0, 0.19}, {0.07, 0.185}, {0.14, 0.17}, {0.145, 0.06}, {0.13, -0.05},
            {0.09, -0.13}, {0.045, -0.18}, {0, -0.215}, {-0.045, -0.18}, {-0.09, -0.13}, {-0.13, -0.05}, {-0.145, 0.06}}
        local azul, plata = H("2f5fc8"), H("d8dce8")
        local n = #borde
        b:textura("metal", 0.2)
        for i = 1, n do
            local a, c = borde[i], borde[i % n + 1]
            -- cara delantera abombada
            local na = {G.norm(a[1] * 2.5, a[2] * 2.5, 1)}
            local nc = {G.norm(c[1] * 2.5, c[2] * 2.5, 1)}
            b:triS({0, 0, 0.035, 0, 0, 1, azul}, {a[1], a[2], 0, na[1], na[2], na[3], azul}, {c[1], c[2], 0, nc[1], nc[2], nc[3], azul})
            -- reverso de madera
            b:triS({0, 0, -0.012, 0, 0, -1, H("7a5030")}, {a[1], a[2], -0.012, 0, 0, -1, H("7a5030")}, {c[1], c[2], -0.012, 0, 0, -1, H("7a5030")})
            -- reborde
            b:tubo(a[1], a[2], 0, 0.014, c[1], c[2], 0, 0.014, plata, 3)
        end
        b:textura(nil)
        -- emblema: sol dorado (propio)
        b:calco(0, 0.0, 0.039, 0, 0, 1, G.elipse(0.045, 0.045, 8), H("ffd23a"))
        for i = 0, 7 do
            local a = i / 8 * 2 * pi
            local ca, sa = cos(a), sin(a)
            b:calco(0, 0, 0.037, 0, 0, 1, {ca * 0.05 - sa * 0.014, sa * 0.05 + ca * 0.014, ca * 0.085, sa * 0.085, ca * 0.05 + sa * 0.014, sa * 0.05 - ca * 0.014}, H("ffb83a"))
        end
        b:calco(0, 0.0, 0.041, 0, 0, 1, G.elipse(0.022, 0.022, 6), H("fff0a0"))
    end)
end
local function baston()
    return hacer("baston", function(b)
        b:textura("madera", 0.1)
        b:tubo(0, 0.05, 0, 0.018, 0, -0.62, 0, 0.016, H("8a6040"), 5)
        b:tubo(0, 0.05, 0, 0.018, 0.02, 0.12, 0.06, 0.016, H("8a6040"), 5)
        b:textura(nil)
    end)
end

-- ===================================================== figura completa
local figuras = {}
function F.figura(id)
    if figuras[id] then return figuras[id] end
    local s = F.SPEC[id] or F.SPEC.abuelo
    local p = proporciones(s)
    local clave = (s == F.SPEC.nina) and "nina" or ((s == F.SPEC.tendera) and "tendera" or id)
    local fig = {s = s, p = p, id = id}
    Q = ({maximo = 0.86, aurora = 0.8, rey = 0.9})[id] or ((s.cuerpo == "huesos" or s.cuerpo == "armadura" or s.cuerpo == "yeti") and 0.75 or 0.62)
    fig.cuerpo = hacer("fc_" .. clave, function(b) cuerpo(b, s, p) end)
    fig.cabeza = hacer("fh_" .. clave, function(b) cabeza(b, s, p) end)
    fig.brazo = hacer("fb_" .. clave, function(b) brazoSup(b, s, p) end)
    fig.ante = hacer("fa_" .. clave, function(b) antebrazo(b, s, p) end)
    if s.cuerpo ~= "vestido" then
        fig.muslo = hacer("fm_" .. clave, function(b) muslo(b, s, p) end)
        fig.pierna = hacer("fp_" .. clave, function(b) pierna(b, s, p) end)
    end
    fig.alto = (s.cuerpo == "yeti") and 1.3 or 1
    Q = 1
    figuras[id] = fig
    return fig
end

-- triangulos de una figura (para medir)
function F.triangulos(fig, conArmas)
    local function t(m) return m and m:getVertexCount() / 3 or 0 end
    local n = t(fig.cuerpo) + t(fig.cabeza) + 2 * (t(fig.brazo) + t(fig.ante) + t(fig.muslo) + t(fig.pierna))
    if conArmas then n = n + t(F.espada(2)) + t(F.escudo()) end
    return n
end

local function angDif(a, b)
    local d = (a - b) % (2 * pi)
    if d > pi then d = d - 2 * pi end
    return d
end

-- o: {x,y,z,yaw,t,anda,escala, ataque(0..1), espada(n), escudo, brazoArriba, herido(seg), mira(angulo mundo), carga}
function F.dibujar(fig, o)
    local s, p = fig.s, fig.p
    local esc = (o.escala or 1) * (s.escala or 1)
    local t = o.t or 0
    local tg = G.tiempo or 0
    local yaw = o.yaw or 0
    local fase = (o.x or 0) * 1.7 + (o.z or 0) * 0.9
    local base = MT(o.x, o.y or 0, o.z, yaw, 0, 0, esc)
    local anda = o.anda
    local ph = t * 11
    local sw = anda and sin(ph) * 0.62 or 0
    local bob = anda and abs(sin(ph)) * 0.022 or 0
    local resp = sin(tg * 2.4 + fase) * 0.012
    local atq = o.ataque
    local a = atq and suave(atq / 0.85) or 0
    local tw = atq and (-0.45 + a * 0.9) * 0.6 or 0
    local enc = s.encorvado or 0
    local salto = (o.y or 0) > 0.06 and not o.flota
    -- accion propia de la gente del pueblo (martillar, pescar, barrer, saltar, saludar, catalejo, farol, estirar)
    local ac = o.accion
    if ac == "barrer" then tw = sin(tg * 3 + fase) * 0.22 end
    if ac == "martillar" then enc = enc + 0.12 end
    if ac == "saltar" then salto = false end
    -- destello al recibir dano
    local flash = o.herido and o.herido > 0 and floor(o.herido * 16) % 2 == 0
    if flash then lg.setColor(1, 0.5, 0.5, 1); G.brillo(1.7) end
    -- torso
    local torso = mul(mul(base, MT(0, bob, 0, tw, enc * 0.5, 0)), escalaM(1, 1 + resp, 1))
    G.dibujarM(fig.cuerpo, torso)
    -- cabeza: mira hacia o.mira si se pide, cabecea un poco
    local giroC = 0
    if o.mira then giroC = max(-0.9, min(0.9, angDif(o.mira, yaw))) end
    if atq then giroC = -tw * 0.5 end
    local cabM = mul(torso, MT(0, p.cuello, 0, giroC, sin(tg * 1.3 + fase) * 0.035 + enc * 0.4 - (anda and 0.05 or 0), 0))
    G.dibujarM(fig.cabeza, cabM)
    -- piernas
    if fig.muslo then
        for lado = -1, 1, 2 do
            local pp = lado * sw
            local rod = anda and (0.08 + max(0, -lado * cos(ph)) * 0.95) or 0.04
            if salto then pp = -0.55 + lado * 0.15; rod = 1.0 end
            local m1 = mul(base, MT(lado * p.cadX, p.cad + bob, 0, 0, pp, lado * 0.03))
            G.dibujarM(fig.muslo, m1)
            G.dibujarM(fig.pierna, mul(m1, MT(0, -p.muslo, 0, 0, rod, 0)))
        end
    end
    -- brazos (lado -1 = derecho, el de la espada)
    local manoDer, manoIzq
    for lado = -1, 1, 2 do
        local pitch, yawA, roll, codo = sin(tg * 1.6 + lado + fase) * 0.035, 0, lado * 0.14, -0.28
        if anda then
            pitch = -lado * sw * 0.9
            codo = -0.35 - max(0, lado * sin(ph)) * 0.45
        end
        if s.cuerpo == "yeti" then roll = lado * 0.3 end
        if ac == "martillar" then
            local c = (tg * 1.3 + fase) % 1
            local k = c < 0.65 and suave(c / 0.65) or 1 - suave((c - 0.65) / 0.1)
            if lado == -1 then pitch, yawA, roll, codo = -0.75 - k * 1.85, 0.1, -0.12, -0.55 - k * 0.55
            else pitch, yawA, roll, codo = -0.8, -0.25, 0.1, -0.95 end
        elseif ac == "pescar" then
            local mece = sin(tg * 1.1 + fase) * 0.05
            if lado == -1 then pitch, yawA, roll, codo = -0.95 + mece, 0.3, -0.1, -0.75
            else pitch, yawA, roll, codo = -0.85 + mece, -0.4, 0.12, -0.95 end
        elseif ac == "barrer" then
            pitch, yawA, roll, codo = -0.6, -lado * 0.2 + sin(tg * 3 + fase) * 0.3, lado * 0.1, -0.5
        elseif ac == "saltar" then
            local c = sin(tg * 7 + fase)
            pitch, roll, codo = -lado * c * 0.7, lado * 0.45, -0.5
        elseif ac == "saludar" and lado == -1 then
            pitch, yawA, roll, codo = -pi + 0.45, 0, -0.35 + sin(tg * 10) * 0.35, -0.35
        elseif ac == "catalejo" and lado == -1 then
            pitch, yawA, roll, codo = -1.55, 0.75, 0, -1.75
        elseif ac == "catalejo" and lado == 1 then
            pitch, yawA, roll, codo = -1.2, -0.55, 0.1, -1.2
        elseif ac == "farol" and lado == 1 then
            pitch, yawA, roll, codo = -0.45, 0, 0.18, -1.15
        elseif ac == "estirar" then
            local k = suave((sin(tg * 0.9 + fase) + 0.2) * 1.2)
            pitch, roll, codo = -0.2 - k * 2.6, lado * (0.3 + k * 0.25), -0.25 + k * 0.1
        end
        if o.brazoArriba then
            pitch, roll, codo = -pi + 0.28, lado * 0.32, -0.12
        elseif lado == -1 and atq then
            -- tajo horizontal de derecha a izquierda
            pitch, yawA, roll, codo = -1.45, -1.35 + a * 2.7, 0, -0.05
        elseif lado == -1 and o.carga then
            pitch, yawA, roll, codo = -2.6, -0.5, -0.2, -0.6
        elseif lado == 1 and o.escudo then
            pitch, yawA, roll, codo = -0.5, 0.0, 0.18, -1.25
        elseif lado == -1 and s.baston then
            pitch, roll, codo = -0.35, -0.1, -0.6
        end
        local m1 = mul(torso, MT(lado * p.hombroX, p.hombroY, 0, yawA, pitch, roll))
        G.dibujarM(fig.brazo, m1)
        local m2 = mul(m1, MT(0, -p.brazo, 0, 0, codo, 0))
        G.dibujarM(fig.ante, m2)
        if lado == -1 then manoDer = m2 else manoIzq = m2 end
    end
    -- espada en la mano derecha
    if o.espada and o.espada > 0 then
        local ap = atq and (pi * 0.97) or (o.carga and pi * 0.85 or 2.35)
        local em = F.espada(o.espada)
        G.dibujarM(em, mul(manoDer, MT(0, -p.antebrazo - 0.035, 0.012, 0, ap, 0, 1.05)))
    elseif s.baston then
        G.dibujarM(baston(), mul(manoDer, MT(0, -p.antebrazo - 0.035, 0.01, 0, 0.6, 0)))
    end
    -- escudo delante, a la izquierda
    if o.escudo then
        G.dibujarM(F.escudo(), mul(torso, MT(0.17, p.hombroY - 0.24, 0.15, 0.32, 0.05, 0)))
    end
    if flash then lg.setColor(1, 1, 1, 1); G.brillo(1) end
    -- las manos (para poner objetos: martillo, cana, escoba...)
    local L = p.antebrazo + 0.035
    return manoDer and mul(manoDer, MT(0, -L, 0)), manoIzq and mul(manoIzq, MT(0, -L, 0)), torso
end

return F
