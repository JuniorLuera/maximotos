-- Dibujo "estilo 64": poligonos facetados con luz desde arriba-izquierda
local D = {}
local lg = love.graphics
local cos, sin, pi, floor, max, min = math.cos, math.sin, math.pi, math.floor, math.max, math.min

local LX, LY = -0.6, -0.8

function D.col(c, k, a)
    k = k or 1
    lg.setColor(min(1, c[1] * k), min(1, c[2] * k), min(1, c[3] * k), a or c[4] or 1)
end
function D.mezcla(a, b, t)
    return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1}
end
function D.hex(h)
    return {tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, 1}
end
local H = D.hex

-- poligono facetado (bola, copa de arbol, cabeza, roca)
function D.facetas(cx, cy, rx, ry, n, c, rot, contraste)
    rot = rot or 0
    contraste = contraste or 0.32
    local pts = {}
    for i = 0, n - 1 do
        local a = rot + i / n * 2 * pi
        pts[i] = {cx + cos(a) * rx, cy + sin(a) * ry}
    end
    for i = 0, n - 1 do
        local p1, p2 = pts[i], pts[(i + 1) % n]
        local am = rot + (i + 0.5) / n * 2 * pi
        local d = cos(am) * LX + sin(am) * LY
        D.col(c, 0.88 + contraste * d)
        lg.polygon("fill", cx, cy - ry * 0.15, p1[1], p1[2], p2[1], p2[2])
    end
    -- brillo central
    D.col(c, 1.12)
    lg.polygon("fill", cx - rx * 0.45, cy - ry * 0.55, cx + rx * 0.05, cy - ry * 0.7, cx - rx * 0.1, cy - ry * 0.1)
end

function D.sombra(x, y, rx, ry, a)
    lg.setColor(0, 0, 0.08, a or 0.3)
    lg.ellipse("fill", x, y, rx, ry or rx * 0.45)
end

-- bloque 3/4: huella (x,y,w,h); la tapa sube 'alto'
function D.bloque(x, y, w, h, alto, top, frente, conFrente)
    if conFrente ~= false then
        D.col(frente)
        lg.rectangle("fill", x, y + h - alto, w, alto)
        D.col(frente, 0.8)
        lg.rectangle("fill", x, y + h - 2, w, 2)
    end
    D.col(top)
    lg.rectangle("fill", x, y - alto, w, h)
    D.col(top, 1.12)
    lg.rectangle("fill", x, y - alto, w, 2)
    D.col(top, 0.9)
    lg.rectangle("fill", x + w - 2, y - alto + 2, 2, h - 2)
end

-- ===================================================== paletas
D.ESTACION = {
    primavera = {suelo = H("6cc04a"), suelo2 = H("5fb043"), camino = H("c9a66b"), hoja = H("4fa83a"), hoja2 = H("f2a0c8"),
        flor = H("ff7fb6"), tronco = H("7a4e2d"), agua = H("3f8fd8"), cielo = H("9fd8ff"), part = H("ffc0dc")},
    verano = {suelo = H("4f9e34"), suelo2 = H("46902d"), camino = H("d8b56f"), hoja = H("2f7d28"), hoja2 = H("3d9431"),
        flor = H("ffd23a"), tronco = H("6b4426"), agua = H("2e86d1"), cielo = H("6cc4ff"), part = H("fff6a0")},
    otono = {suelo = H("b8893c"), suelo2 = H("a97b33"), camino = H("a8794a"), hoja = H("d9622b"), hoja2 = H("e8a23a"),
        flor = H("c4452a"), tronco = H("5e3a22"), agua = H("3a7fb8"), cielo = H("ffcf9a"), part = H("e8742e")},
    invierno = {suelo = H("e6eef7"), suelo2 = H("d4e0ee"), camino = H("c3cfdd"), hoja = H("5d8a7a"), hoja2 = H("f4f8ff"),
        flor = H("9fd0ff"), tronco = H("5a4236"), agua = H("9fd6f2"), cielo = H("cfe4ff"), part = H("ffffff")},
}
D.REGION = {
    aldea = {muro = H("8c8c7a"), muroLado = H("5c5a4c")},
    bosque = {muro = H("6f6248"), muroLado = H("4a3f2c")},
    lago = {muro = H("7f8890"), muroLado = H("525a63")},
    montana = {muro = H("9a8f86"), muroLado = H("625750")},
    desierto = {muro = H("d4a25e"), muroLado = H("a0703a"), suelo = H("e8c27a"), suelo2 = H("dcb46c")},
    costa = {muro = H("b8a07a"), muroLado = H("85704f"), arena = H("ecd8a0")},
    castillo = {muro = H("5e5470"), muroLado = H("3a3248"), suelo = H("6a6a62"), suelo2 = H("5e5e58")},
}
local SEPIA = H("c8a070")

function D.paleta(region, estacion, era)
    local e = D.ESTACION[estacion] or D.ESTACION.primavera
    local r = D.REGION[region] or D.REGION.aldea
    local p = {}
    for k, v in pairs(e) do p[k] = v end
    p.muro, p.muroLado = r.muro, r.muroLado
    if region == "desierto" then
        local t = (estacion == "invierno") and 0.5 or 0
        p.suelo = D.mezcla(r.suelo, e.suelo, t); p.suelo2 = D.mezcla(r.suelo2, e.suelo2, t)
        p.camino = H("c79a58")
        if estacion ~= "invierno" then p.hoja = H("4f9a3a") end
    elseif region == "castillo" then
        p.suelo = D.mezcla(r.suelo, e.suelo, 0.3); p.suelo2 = D.mezcla(r.suelo2, e.suelo2, 0.3)
        p.hoja = H("4a3a5a"); p.cielo = H("4a3a6a")
    elseif region == "montana" then
        p.muro = D.mezcla(r.muro, e.suelo, estacion == "invierno" and 0.5 or 0.1)
    end
    p.arena = H("ecd8a0")
    if era == "pasado" then
        for k, v in pairs(p) do p[k] = D.mezcla(v, SEPIA, 0.28) end
        p.pasado = true
    end
    return p
end

-- paletas de mazmorra
D.MAZMORRA = {
    d1 = {suelo = H("5a6b3c"), suelo2 = H("50603a"), muro = H("6e5a3a"), muroLado = H("46381f"), acento = H("8fd04a"), agua = H("3f8a6a")},
    d2 = {suelo = H("4a6f8a"), suelo2 = H("44667f"), muro = H("3e5f7a"), muroLado = H("273f55"), acento = H("6fe0ff"), agua = H("2f7fd0")},
    d3 = {suelo = H("b8d0e0"), suelo2 = H("a8c2d6"), muro = H("7f9ab4"), muroLado = H("4f6a86"), acento = H("e0f6ff"), agua = H("8fd0f0")},
    d4 = {suelo = H("d0a868"), suelo2 = H("c49c5e"), muro = H("a87a40"), muroLado = H("74501f"), acento = H("ffd84a"), agua = H("3f8fd8")},
    d5 = {suelo = H("4a4a5e"), suelo2 = H("424256"), muro = H("5a5070"), muroLado = H("362f48"), acento = H("ffb24a"), agua = H("2a4f7a")},
    d6 = {suelo = H("3e3450"), suelo2 = H("372e48"), muro = H("4f3f6a"), muroLado = H("2a2140"), acento = H("d04aff"), agua = H("4a2a6a")},
    cueva = {suelo = H("6a5a4a"), suelo2 = H("605244"), muro = H("7a6a58"), muroLado = H("4a3e32"), acento = H("ffd84a"), agua = H("3f6f9a")},
}

-- ===================================================== objetos del mundo
function D.arbol(x, y, p, tipo, estacion)
    -- (x,y) = pie del arbol (centro abajo)
    D.sombra(x + 2, y - 1, 10, 4, 0.28)
    if tipo == "pino" then
        D.col(p.tronco); lg.rectangle("fill", x - 2, y - 6, 4, 6)
        local verde = (estacion == "invierno") and H("3f6f60") or H("2f6a3a")
        if p.pasado then verde = D.mezcla(verde, SEPIA, 0.28) end
        for i = 0, 2 do
            local yy = y - 6 - i * 7
            local w = 11 - i * 3
            D.col(verde, 1.15); lg.polygon("fill", x, yy - 12, x - w, yy, x, yy)
            D.col(verde, 0.75); lg.polygon("fill", x, yy - 12, x, yy, x + w, yy)
            if estacion == "invierno" then
                D.col(H("f4f8ff")); lg.polygon("fill", x, yy - 12, x - w * 0.45, yy - 6, x + w * 0.45, yy - 6)
            end
        end
    elseif tipo == "palmera" then
        D.col(p.tronco, 1.1); lg.polygon("fill", x - 2, y, x + 1, y, x + 4, y - 20, x + 2, y - 20)
        local h = H("3f9a3a"); if p.pasado then h = D.mezcla(h, SEPIA, 0.28) end
        for i = 0, 4 do
            local a = -pi / 2 + (i - 2) * 0.7
            local ex, ey = x + 3 + cos(a) * 12, y - 20 + sin(a) * 6 + 5
            D.col(h, 0.8 + i * 0.1)
            lg.polygon("fill", x + 3, y - 22, ex, ey, x + 3 + cos(a) * 6, y - 18)
        end
        D.col(H("6a4a2a")); lg.circle("fill", x + 3, y - 19, 2)
    elseif tipo == "cactus" then
        local c = H("4f9a46"); if p.pasado then c = D.mezcla(c, SEPIA, 0.28) end
        D.col(c, 1.1); lg.rectangle("fill", x - 3, y - 18, 3, 18)
        D.col(c, 0.8); lg.rectangle("fill", x, y - 18, 3, 18)
        D.col(c, 1.0); lg.rectangle("fill", x - 8, y - 12, 5, 3); lg.rectangle("fill", x - 8, y - 16, 3, 6)
        D.col(c, 0.8); lg.rectangle("fill", x + 3, y - 9, 5, 3); lg.rectangle("fill", x + 5, y - 14, 3, 7)
        D.col(c, 1.3); lg.rectangle("fill", x - 2, y - 18, 1, 16)
    elseif tipo == "muerto" then
        D.col(H("4a3a4a")); lg.polygon("fill", x - 2, y, x + 2, y, x + 1, y - 16, x - 1, y - 16)
        lg.setLineWidth(2)
        lg.line(x, y - 10, x - 7, y - 17); lg.line(x, y - 13, x + 6, y - 20); lg.line(x - 4, y - 14, x - 5, y - 20)
        lg.setLineWidth(1)
    elseif tipo == "brote" then
        D.col(p.tronco); lg.rectangle("fill", x - 1, y - 6, 2, 6)
        D.facetas(x, y - 8, 4, 3, 6, p.hoja)
    else
        D.col(p.tronco, 0.85); lg.polygon("fill", x - 3, y, x + 3, y, x + 2, y - 10, x - 2, y - 10)
        D.col(p.tronco, 1.1); lg.polygon("fill", x - 3, y, x, y, x, y - 10, x - 2, y - 10)
        local hoja = p.hoja
        D.facetas(x, y - 17, 11, 9, 7, hoja, 0.3)
        D.facetas(x - 5, y - 21, 6, 5, 5, hoja, 0.9, 0.2)
        if estacion == "primavera" then
            D.col(p.hoja2)
            lg.rectangle("fill", x - 6, y - 20, 2, 2); lg.rectangle("fill", x + 4, y - 16, 2, 2); lg.rectangle("fill", x - 1, y - 24, 2, 2)
            lg.rectangle("fill", x + 1, y - 13, 2, 2)
        elseif estacion == "invierno" then
            D.col(H("ffffff"))
            lg.polygon("fill", x - 9, y - 20, x - 2, y - 27, x + 6, y - 23, x + 2, y - 20)
        elseif estacion == "otono" then
            D.col(p.hoja2)
            lg.rectangle("fill", x - 7, y - 14, 3, 2); lg.rectangle("fill", x + 5, y - 19, 3, 2)
        end
    end
end

function D.roca(x, y, c, s)
    s = s or 1
    D.sombra(x + 1, y + 5 * s, 7 * s, 3 * s, 0.25)
    D.facetas(x, y, 7 * s, 5 * s, 6, c, 0.4, 0.45)
end

function D.arbusto(x, y, c)
    D.sombra(x, y + 5, 7, 3, 0.25)
    D.facetas(x - 3, y, 5, 4, 5, c, 0)
    D.facetas(x + 3, y + 1, 5, 4, 5, c, 1)
    D.facetas(x, y - 3, 5, 4, 5, c, 2)
end

function D.casa(x, y, w, h, pared, techo, puerta)
    -- (x,y,w,h) huella en pixeles
    D.sombra(x + w / 2 + 3, y + h, w / 2 + 4, 5, 0.25)
    local alto = 16
    D.col(pared, 0.85); lg.rectangle("fill", x, y + h - alto, w, alto)
    D.col(pared, 0.7); lg.rectangle("fill", x, y + h - 2, w, 2)
    -- ventana
    D.col(H("ffe28a")); lg.rectangle("fill", x + 6, y + h - 12, 6, 6)
    D.col(H("5a3a22")); lg.rectangle("fill", x + 8, y + h - 12, 1, 6); lg.rectangle("fill", x + 6, y + h - 10, 6, 1)
    if puerta ~= false then
        D.col(H("6a4024")); lg.rectangle("fill", x + w / 2 - 4, y + h - 13, 8, 13)
        D.col(H("ffd23a")); lg.rectangle("fill", x + w / 2 + 2, y + h - 7, 1, 1)
    end
    -- techo: dos aguas
    local ty = y - 10
    local mid = ty + (h + 10 - alto) * 0.45
    D.col(techo, 1.15); lg.polygon("fill", x - 3, mid, x + w + 3, mid, x + w - 3, ty, x + 3, ty)
    D.col(techo, 0.8); lg.polygon("fill", x - 3, mid, x + w + 3, mid, x + w + 3, y + h - alto, x - 3, y + h - alto)
    D.col(techo, 0.6); lg.rectangle("fill", x - 3, y + h - alto - 1, w + 6, 2)
    D.col(techo, 1.3); lg.rectangle("fill", x + 3, ty, w - 6, 1)
end

function D.gema(x, y, c, s)
    s = s or 1
    D.col(c, 1.25); lg.polygon("fill", x, y - 5 * s, x - 3 * s, y - 1 * s, x, y)
    D.col(c, 0.95); lg.polygon("fill", x, y - 5 * s, x + 3 * s, y - 1 * s, x, y)
    D.col(c, 0.75); lg.polygon("fill", x - 3 * s, y - 1 * s, x, y + 4 * s, x, y)
    D.col(c, 0.55); lg.polygon("fill", x + 3 * s, y - 1 * s, x, y + 4 * s, x, y)
end

local CORAZON = {0, -2, 2, -4, 4, -3, 5, -1, 4, 2, 0, 5, -4, 2, -5, -1, -4, -3, -2, -4}
function D.corazon(x, y, frac, s)
    s = s or 1
    local pts = {}
    for i = 1, #CORAZON, 2 do pts[#pts + 1] = x + CORAZON[i] * s; pts[#pts + 1] = y + CORAZON[i + 1] * s end
    lg.setColor(0.15, 0.05, 0.1, 1)
    local tri = love.math.triangulate(pts)
    for _, t in ipairs(tri) do lg.polygon("fill", t) end
    if frac > 0 then
        if frac < 1 then lg.setScissor() end
        local sx, sy, sw, sh
        if frac < 1 then
            local tx, ty = lg.transformPoint(x - 6 * s, y - 6 * s)
            local bx, by = lg.transformPoint(x, y + 6 * s)
            sx, sy, sw, sh = tx, ty, bx - tx, by - ty
            lg.setScissor(sx, sy, sw, sh)
        end
        lg.setColor(0.95, 0.15, 0.25, 1)
        for _, t in ipairs(tri) do lg.polygon("fill", t) end
        lg.setColor(1, 0.6, 0.65, 1)
        lg.rectangle("fill", x - 3 * s, y - 3 * s, 2 * s, 1 * s)
        if frac < 1 then lg.setScissor() end
    end
    lg.setColor(0.3, 0.02, 0.08, 1)
    lg.setLineWidth(1)
    lg.polygon("line", pts)
end

-- ===================================================== personajes
-- spec: piel, ropa, gorra, pelo, pantalon, tipo
local PIEL = H("f4c49a")
D.SPEC = {
    maximo = {piel = PIEL, ropa = H("2f7fd8"), gorra = H("e02a2a"), pelo = H("4a2a18"), pantalon = H("2a3a5a"), tipo = "gorra"},
    aurora = {piel = PIEL, ropa = H("ffb08a"), pelo = H("d8743a"), tipo = "princesa"},
    abuelo = {piel = H("e8b48a"), ropa = H("7a5a3a"), pelo = H("e8e8e8"), pantalon = H("4a3a2a"), tipo = "barba"},
    nina = {piel = PIEL, ropa = H("ffb84a"), pelo = H("8a4a22"), pantalon = H("6a3a8a"), tipo = "coletas"},
    tendera = {piel = H("d8a07a"), ropa = H("4ab88a"), pelo = H("3a2a1a"), pantalon = H("2a6a5a"), tipo = "panuelo", gorra = H("e85a8a")},
    pescador = {piel = H("e0aa80"), ropa = H("e8c84a"), pelo = H("5a3a22"), pantalon = H("3a4a6a"), tipo = "sombrero", gorra = H("c8a050")},
    herrero = {piel = H("c88a60"), ropa = H("6a6a72"), pelo = H("2a1a10"), pantalon = H("3a2a1a"), tipo = "barba"},
    nomada = {piel = H("c88a60"), ropa = H("f0e0c0"), pelo = H("2a1a10"), pantalon = H("c0a070"), tipo = "panuelo", gorra = H("f0e0c0")},
    marinera = {piel = PIEL, ropa = H("ffffff"), pelo = H("2a2a3a"), pantalon = H("2a4a8a"), tipo = "sombrero", gorra = H("2a4a8a")},
    espiritu = {piel = H("bff0c0"), ropa = H("6ad08a"), pelo = H("ffffff"), tipo = "princesa", flota = true},
    yeti = {piel = H("cfe6ff"), ropa = H("f4f8ff"), pelo = H("f4f8ff"), pantalon = H("dde8f4"), tipo = "yeti"},
    joven = {piel = H("e8b48a"), ropa = H("4a8a4a"), pelo = H("6a4a2a"), pantalon = H("4a3a2a"), tipo = "gorra", gorra = H("4a8a4a")},
    rey = {piel = H("b8a8d8"), ropa = H("3a2458"), pelo = H("1a1028"), pantalon = H("2a1a40"), tipo = "rey"},
}

function D.personaje(x, y, dir, t, spec, extra)
    extra = extra or {}
    local sp = spec
    local bob = (extra.anda and floor(t * 8) % 2 == 1) and -1 or 0
    local fl = 0
    if sp.flota then fl = -4 + sin(t * 3) * 2 end
    local alto = extra.alto or 0
    D.sombra(x, y, 6, 2.5, 0.32)
    y = y + fl - alto
    local s = extra.escala or 1
    -- piernas
    if sp.tipo ~= "princesa" then
        local pa = sp.pantalon or H("333344")
        local l1, l2 = 0, 0
        if extra.anda then
            local f = floor(t * 8) % 2
            l1, l2 = (f == 0) and -1 or 0, (f == 1) and -1 or 0
        end
        D.col(pa, 0.8); lg.rectangle("fill", x - 3, y - 4 + l1, 2, 4 - l1 * 0)
        D.col(pa, 1.0); lg.rectangle("fill", x + 1, y - 4 + l2, 2, 4)
        D.col(H("4a2a1a")); lg.rectangle("fill", x - 4, y - 1 + l1, 3, 1); lg.rectangle("fill", x + 1, y - 1 + l2, 3, 1)
    end
    y = y + bob
    -- cuerpo
    local ropa = sp.ropa
    if sp.tipo == "princesa" then
        D.col(ropa, 1.15); lg.polygon("fill", x, y - 13, x - 7, y, x, y)
        D.col(ropa, 0.8); lg.polygon("fill", x, y - 13, x, y, x + 7, y)
        D.col(ropa, 1.3); lg.rectangle("fill", x - 6, y - 2, 12, 2)
    elseif sp.tipo == "yeti" then
        D.facetas(x, y - 7, 7, 6, 7, ropa)
    else
        D.col(ropa, 1.12); lg.polygon("fill", x - 4, y - 12, x, y - 12, x, y - 4, x - 5, y - 4)
        D.col(ropa, 0.8); lg.polygon("fill", x, y - 12, x + 4, y - 12, x + 5, y - 4, x, y - 4)
        D.col(H("5a3a1a")); lg.rectangle("fill", x - 5, y - 6, 10, 1)
        if sp.tipo == "rey" then
            D.col(H("6a1a3a"), 1); lg.polygon("fill", x - 5, y - 12, x + 5, y - 12, x + 8, y, x - 8, y)
            D.col(ropa, 1.2); lg.polygon("fill", x - 3, y - 12, x + 3, y - 12, x + 2, y - 3, x - 2, y - 3)
        end
    end
    -- brazos
    local piel = sp.piel
    if dir ~= "arriba" then
        D.col(ropa, 0.95)
        lg.rectangle("fill", x - 6, y - 11, 2, 5); lg.rectangle("fill", x + 4, y - 11, 2, 5)
        D.col(piel); lg.rectangle("fill", x - 6, y - 6, 2, 2); lg.rectangle("fill", x + 4, y - 6, 2, 2)
    end
    -- cabeza
    local hy = y - 17
    D.facetas(x, hy, 5.5, 5, 8, piel, 0.2, 0.25)
    -- pelo / gorra
    local pelo = sp.pelo
    if dir == "arriba" then
        D.col(pelo); lg.polygon("fill", x - 5, hy - 2, x + 5, hy - 2, x + 5, hy + 3, x - 5, hy + 3)
    else
        D.col(pelo, 0.9)
        lg.rectangle("fill", x - 5, hy - 3, 10, 3)
        if dir == "izq" then lg.rectangle("fill", x + 2, hy - 2, 3, 5) elseif dir == "der" then lg.rectangle("fill", x - 5, hy - 2, 3, 5) end
    end
    if sp.tipo == "gorra" then
        local g = sp.gorra or H("e02a2a")
        D.col(g, 1.2); lg.polygon("fill", x - 6, hy - 2, x - 4, hy - 6, x + 4, hy - 6, x + 6, hy - 2)
        D.col(g, 0.85); lg.rectangle("fill", x - 6, hy - 3, 12, 2)
        D.col(H("ffffff")); lg.rectangle("fill", x - 1, hy - 5, 2, 2)
        D.col(g, 0.7)
        if dir == "abajo" then lg.polygon("fill", x - 5, hy - 2, x + 5, hy - 2, x + 4, hy, x - 4, hy)
        elseif dir == "izq" then lg.polygon("fill", x - 6, hy - 3, x - 10, hy - 1, x - 5, hy - 1)
        elseif dir == "der" then lg.polygon("fill", x + 6, hy - 3, x + 10, hy - 1, x + 5, hy - 1) end
    elseif sp.tipo == "princesa" then
        D.col(pelo); lg.polygon("fill", x - 6, hy - 2, x - 7, hy + 7, x - 4, hy + 3)
        lg.polygon("fill", x + 6, hy - 2, x + 7, hy + 7, x + 4, hy + 3)
        D.col(H("ffe060")); lg.polygon("fill", x - 4, hy - 4, x - 3, hy - 8, x - 1, hy - 5, x, hy - 9, x + 1, hy - 5, x + 3, hy - 8, x + 4, hy - 4)
        D.col(H("ff4a8a")); lg.rectangle("fill", x, hy - 6, 1, 1)
    elseif sp.tipo == "barba" then
        if dir ~= "arriba" then D.col(pelo); lg.polygon("fill", x - 4, hy + 1, x + 4, hy + 1, x, hy + 7) end
    elseif sp.tipo == "coletas" then
        D.col(pelo); lg.rectangle("fill", x - 8, hy - 2, 3, 5); lg.rectangle("fill", x + 5, hy - 2, 3, 5)
    elseif sp.tipo == "panuelo" then
        D.col(sp.gorra); lg.polygon("fill", x - 6, hy - 1, x, hy - 7, x + 6, hy - 1)
    elseif sp.tipo == "sombrero" then
        D.col(sp.gorra, 0.8); lg.ellipse("fill", x, hy - 3, 9, 3)
        D.col(sp.gorra, 1.15); lg.rectangle("fill", x - 4, hy - 8, 8, 5)
    elseif sp.tipo == "rey" then
        D.col(H("ffcf3a")); lg.polygon("fill", x - 5, hy - 3, x - 5, hy - 9, x - 2, hy - 6, x, hy - 10, x + 2, hy - 6, x + 5, hy - 9, x + 5, hy - 3)
        D.col(H("d04aff")); lg.rectangle("fill", x - 1, hy - 6, 2, 2)
    elseif sp.tipo == "yeti" then
        D.col(H("6a8aaa")); lg.rectangle("fill", x - 2, hy + 2, 4, 1)
    end
    -- ojos
    D.col(sp.tipo == "rey" and H("ff3a5a") or H("1a1a2a"))
    if dir == "abajo" then
        lg.rectangle("fill", x - 3, hy, 1, 2); lg.rectangle("fill", x + 2, hy, 1, 2)
    elseif dir == "izq" then lg.rectangle("fill", x - 4, hy, 1, 2)
    elseif dir == "der" then lg.rectangle("fill", x + 3, hy, 1, 2) end
end

-- espada en mano (para el ataque)
function D.espada(x, y, ang, largo, nivel)
    local c = ({H("c8a070"), H("dfe8f0"), H("ffe080")})[nivel or 1]
    local ex, ey = x + cos(ang) * largo, y + sin(ang) * largo
    local px, py = -sin(ang) * 2, cos(ang) * 2
    D.col(c, 1.2); lg.polygon("fill", x + px, y + py, ex, ey, x, y)
    D.col(c, 0.8); lg.polygon("fill", x - px, y - py, ex, ey, x, y)
    D.col(H("6a4024")); lg.circle("fill", x, y, 2)
end

-- ===================================================== iconos de objetos (centro x,y)
function D.icono(id, x, y, s)
    s = s or 1
    lg.push(); lg.translate(x, y); lg.scale(s, s)
    if id == "espada" or id == "espada1" or id == "espada2" or id == "espada3" then
        local n = tonumber(id:sub(-1)) or 1
        D.espada(-4, 5, -pi / 4, 12, n)
    elseif id == "escudo" then
        D.col(H("3a6ad0"), 1.1); lg.polygon("fill", -5, -5, 0, -6, 0, 6, -5, 2)
        D.col(H("3a6ad0"), 0.8); lg.polygon("fill", 0, -6, 5, -5, 5, 2, 0, 6)
        D.col(H("ffd23a")); lg.rectangle("fill", -1, -4, 2, 7); lg.rectangle("fill", -3, -2, 6, 2)
    elseif id == "honda" then
        D.col(H("8a5a2a")); lg.setLineWidth(2); lg.line(0, 6, 0, 0, -4, -5); lg.line(0, 0, 4, -5); lg.setLineWidth(1)
        D.col(H("e0d0b0")); lg.line(-4, -5, 0, -1, 4, -5)
    elseif id == "bumeran" then
        D.col(H("e8a23a"), 1.2); lg.polygon("fill", -6, -2, 0, -6, 1, -3, -4, 0)
        D.col(H("e8a23a"), 0.8); lg.polygon("fill", 0, -6, 6, 2, 3, 3, 1, -3)
        D.col(H("d04a2a")); lg.rectangle("fill", -1, -5, 2, 2)
    elseif id == "gancho" then
        D.col(H("9aa0b0")); lg.setLineWidth(2); lg.line(-5, 5, 2, -2); lg.setLineWidth(1)
        D.col(H("dfe8f0")); lg.polygon("fill", 2, -6, 6, -2, 2, -2); lg.polygon("fill", 6, -6, 2, -2, 6, -2)
    elseif id == "botas" then
        D.col(H("8a4a2a"), 1.1); lg.polygon("fill", -4, -6, 1, -6, 1, 3, -4, 3)
        D.col(H("8a4a2a"), 0.8); lg.polygon("fill", -4, 3, 6, 3, 6, 6, -4, 6)
        D.col(H("ffffff")); lg.polygon("fill", -5, -2, -8, -5, -5, -4); lg.polygon("fill", -5, 1, -9, 0, -5, -1)
    elseif id == "bombas" then
        D.facetas(0, 1, 5, 5, 6, H("3a3a5a"), 0, 0.5)
        D.col(H("c8a070")); lg.rectangle("fill", 1, -6, 2, 3)
        D.col(H("ffd23a")); lg.rectangle("fill", 2, -7, 2, 2)
    elseif id == "lampara" then
        D.col(H("b08a3a")); lg.rectangle("fill", -4, 3, 8, 3); lg.rectangle("fill", -3, -6, 6, 2)
        D.col(H("ffd23a"), 1); lg.polygon("fill", -4, -4, 4, -4, 3, 3, -3, 3)
        D.col(H("ff8a2a")); lg.polygon("fill", 0, -3, 2, 1, -2, 1)
    elseif id == "cetro" then
        D.col(H("8a6a3a")); lg.setLineWidth(2); lg.line(-4, 6, 2, -2); lg.setLineWidth(1)
        local cs = {H("ff9ad0"), H("4ad04a"), H("ff8a2a"), H("9adfff")}
        for i = 1, 4 do
            local a = i * pi / 2 + love.timer.getTime() * 2
            D.col(cs[i]); lg.rectangle("fill", 3 + cos(a) * 3 - 1, -4 + sin(a) * 3 - 1, 3, 3)
        end
    elseif id == "reloj" then
        D.facetas(0, 0, 6, 6, 8, H("ffcf3a"), 0, 0.3)
        D.col(H("fff8e0")); lg.circle("fill", 0, 0, 4)
        D.col(H("2a2a3a")); lg.line(0, 0, 0, -3); lg.line(0, 0, 2, 1)
    elseif id == "llave" then
        D.col(H("ffd23a")); lg.circle("line", -2, -3, 2.5); lg.rectangle("fill", -1, -1, 2, 7); lg.rectangle("fill", 1, 3, 2, 1); lg.rectangle("fill", 1, 5, 2, 1)
    elseif id == "llavejefe" then
        D.col(H("ff5a3a")); lg.circle("fill", -1, -3, 4)
        D.col(H("ffd23a")); lg.circle("fill", -1, -3, 2); lg.rectangle("fill", 0, 0, 2, 7); lg.rectangle("fill", 2, 4, 3, 2)
    elseif id == "mapa" then
        D.col(H("f0e0b0")); lg.polygon("fill", -6, -5, 6, -5, 6, 5, -6, 5)
        D.col(H("c04a2a")); lg.line(-4, 2, -1, -1, 2, 1, 4, -3)
        D.col(H("a08a5a")); lg.rectangle("line", -6, -5, 12, 10)
    elseif id == "cristal" then
        D.gema(0, 0, H("c88aff"), 1.4)
    elseif id == "pieza" then
        D.corazon(0, 0, 0.5, 1)
    elseif id == "corazon" or id == "contenedor" then
        D.corazon(0, 0, 1, 1.1)
    elseif id:sub(1, 5) == "gemas" then
        D.gema(0, 0, H("4ad0ff"), 1.3)
    end
    lg.pop()
end

return D
