-- =====================================================================  KARTS MAXIMOT
-- Carreras de karts para maximotOS (consola P50 Pro, pantalla 800x800) y para la PC.
-- Juego original: pistas, pilotos, objetos, graficos, musica y sonidos salen de este codigo.
-- Motor: LOVE 11.5
--
--   GRAN PREMIO    2 copas de 4 pistas, puntos y trofeos (oro, plata, bronce)
--   CARRERA LIBRE  cualquier pista abierta contra 7 rivales
--   CONTRARRELOJ   solo tu, 3 turbos y tu mejor tiempo guardado
--
-- Consola: cruceta/stick girar, A acelerar, B frenar, R1 o Y derrapar, L1 o X objeto, Start pausa
-- PC: W acelerar, S frenar, A/D girar, ESPACIO o SHIFT derrapar, E objeto, ENTER pausa
-- (4.0) ACTUALIZACION 4.0 DOOMSDAY, CHOQUE DE PLANETAS: FORJA, cofres, PEDRUSCO y COPA DOOMSDAY
--       (bloque "ACTUALIZACION 4.0" al final, tabla MX.V4). Con cosas de la FORJA: X las usa (PC: E),
--       ARRIBA cambia cual (PC: R) y L1 usa el objeto de las cajas (PC: Q).

local W, H = 200, 200
local HOR = 84                           -- altura del horizonte en la pantalla
local SEG, ANCHO, CAM_ALTO = 200, 1800, 1100
local PROF = 1 / math.tan(math.rad(50))  -- camara con 100 grados de vision
local PZ = CAM_ALTO * PROF               -- distancia de la camara al kart
local VISTA = 110                        -- tramos de pista que se dibujan
local U = 17                             -- unidades del mundo por cada pixel de sprite
local VMAX = 11000
local VUELTAS = 3
local GIRO, CENTRIF = 2.6, 0.22

local lg = love.graphics
local rnd = love.math.random
local G = {estado = "titulo", reloj = 0, sel = 1, temblor = 0, rayo = 0, msgT = 0}
local save = {}
local RES, escala, offX, offY = 1, 1, 0, 0
local canvas
local usaTeclado = love.system.getOS() ~= "Linux"

local function clamp(v, a, b) return v < a and a or (v > b and b or v) end
local function lerp(a, b, t) return a + (b - a) * t end

local C = {
    negro = {0.04, 0.04, 0.07}, blanco = {1, 1, 1}, gris = {0.6, 0.62, 0.7}, oscuro = {0.18, 0.19, 0.28},
    fondo = {0.07, 0.07, 0.12}, rojo = {0.96, 0.27, 0.3}, naranja = {1, 0.6, 0.18}, amarillo = {1, 0.86, 0.22},
    verde = {0.3, 0.88, 0.45}, cian = {0.35, 0.9, 1}, azul = {0.3, 0.52, 1}, morado = {0.68, 0.42, 1},
    rosa = {1, 0.5, 0.78}, oro = {1, 0.82, 0.2}, plata = {0.82, 0.86, 0.94}, bronce = {0.9, 0.52, 0.25},
}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end

local function arcoiris(h)
    h = (h % 1) * 6
    local i = math.floor(h)
    local f = h - i
    local r, g, b
    if i == 0 then r, g, b = 1, f, 0 elseif i == 1 then r, g, b = 1 - f, 1, 0
    elseif i == 2 then r, g, b = 0, 1, f elseif i == 3 then r, g, b = 0, 1 - f, 1
    elseif i == 4 then r, g, b = f, 0, 1 else r, g, b = 1, 0, 1 - f end
    return 0.3 + 0.7 * r, 0.3 + 0.7 * g, 0.3 + 0.7 * b
end

-- ------------------------------------------------------------------ MaximotOS (optimizado): ATLAS
-- Todos los dibujos (karts, arboles, letras, iconos, cielo...) viven en UNA sola imagen grande.
-- Asi LOVE junta muchos dibujos en una sola llamada a la tarjeta de video (la consola va mucho mas rapido).
local ATLAS, QPX                  -- la imagen del atlas y el cuadrito blanco (para rectangulos)
local AT = {ancho = 1024, alto = 1024, x = 1, y = 1, fila = 0, dinY = 664, slots = {}, n = 0}
local SPR_MT = {__index = {getWidth = function(s) return s.w end, getHeight = function(s) return s.h end}}
function AT.sprite(x, y, w, h)
    return setmetatable({q = lg.newQuad(x, y, w, h, AT.ancho, AT.alto), w = w, h = h, x = x, y = y}, SPR_MT)
end
-- pega un dibujo (ImageData) en el atlas y devuelve su sprite
function AT.poner(d)
    if not AT.datos then AT.datos = love.image.newImageData(AT.ancho, AT.alto) end
    local w, h = d:getWidth(), d:getHeight()
    if AT.x + w + 1 > AT.ancho then AT.x = 1; AT.y = AT.y + AT.fila + 1; AT.fila = 0 end
    if AT.y + h > AT.dinY then AT.lleno = true end
    AT.datos:paste(d, AT.x, AT.y, 0, 0, w, h)
    local sp = AT.sprite(AT.x, AT.y, w, h)
    AT.x = AT.x + w + 1
    if h > AT.fila then AT.fila = h end
    AT.n = AT.n + 1
    if ATLAS then ATLAS:replacePixels(AT.datos) end
    return sp
end
-- pega un dibujo en un lugar fijo (para los karts con pintura, que se hacen cuando se necesitan)
function AT.pegarEn(d, x, y)
    AT.datos:paste(d, x, y, 0, 0, d:getWidth(), d:getHeight())
    if ATLAS and not pcall(ATLAS.replacePixels, ATLAS, d, 1, 1, x, y, false) then ATLAS:replacePixels(AT.datos) end
end
function AT.cerrar()
    ATLAS = lg.newImage(AT.datos)
    ATLAS:setFilter("nearest", "nearest")
end
local function dspr(sp, x, y, r, sx, sy, ox, oy) lg.draw(ATLAS, sp.q, x, y, r, sx, sy, ox, oy) end
-- rectangulo relleno usando el cuadrito blanco del atlas (no corta el lote de dibujos)
local function rect(x, y, w, h) lg.draw(ATLAS, QPX, x, y, 0, w, h) end
AT.dspr, AT.rect = dspr, rect

-- ------------------------------------------------------------------ fuente arcade propia (7 puntos)
local GLIFOS7 = {
    A = {".##.", "#..#", "#..#", "####", "#..#", "#..#", "#..#"},
    B = {"###.", "#..#", "#..#", "###.", "#..#", "#..#", "###."},
    C = {".##.", "#..#", "#...", "#...", "#...", "#..#", ".##."},
    D = {"###.", "#..#", "#..#", "#..#", "#..#", "#..#", "###."},
    E = {"####", "#...", "#...", "###.", "#...", "#...", "####"},
    F = {"####", "#...", "#...", "###.", "#...", "#...", "#..."},
    G = {".##.", "#..#", "#...", "#.##", "#..#", "#..#", ".###"},
    H = {"#..#", "#..#", "#..#", "####", "#..#", "#..#", "#..#"},
    I = {"###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"},
    J = {"...#", "...#", "...#", "...#", "...#", "#..#", ".##."},
    K = {"#..#", "#..#", "#.#.", "##..", "#.#.", "#..#", "#..#"},
    L = {"#...", "#...", "#...", "#...", "#...", "#...", "####"},
    M = {"#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"},
    N = {"#..#", "##.#", "##.#", "#.##", "#.##", "#..#", "#..#"},
    O = {".##.", "#..#", "#..#", "#..#", "#..#", "#..#", ".##."},
    P = {"###.", "#..#", "#..#", "###.", "#...", "#...", "#..."},
    Q = {".##.", "#..#", "#..#", "#..#", "#..#", "#.#.", ".#.#"},
    R = {"###.", "#..#", "#..#", "###.", "#.#.", "#..#", "#..#"},
    S = {".###", "#...", "#...", ".##.", "...#", "...#", "###."},
    T = {"#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."},
    U = {"#..#", "#..#", "#..#", "#..#", "#..#", "#..#", ".##."},
    V = {"#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."},
    W = {"#...#", "#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"},
    X = {"#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"},
    Y = {"#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."},
    Z = {"####", "...#", "..#.", ".#..", "#...", "#...", "####"},
    ["0"] = {".##.", "#..#", "#.##", "#..#", "##.#", "#..#", ".##."},
    ["1"] = {".#.", "##.", ".#.", ".#.", ".#.", ".#.", "###"},
    ["2"] = {".##.", "#..#", "...#", "..#.", ".#..", "#...", "####"},
    ["3"] = {"###.", "...#", "...#", ".##.", "...#", "...#", "###."},
    ["4"] = {"..#.", ".##.", "#.#.", "#.#.", "####", "..#.", "..#."},
    ["5"] = {"####", "#...", "###.", "...#", "...#", "#..#", ".##."},
    ["6"] = {".##.", "#...", "#...", "###.", "#..#", "#..#", ".##."},
    ["7"] = {"####", "...#", "..#.", "..#.", ".#..", ".#..", ".#.."},
    ["8"] = {".##.", "#..#", "#..#", ".##.", "#..#", "#..#", ".##."},
    ["9"] = {".##.", "#..#", "#..#", ".###", "...#", "...#", ".##."},
    ["."] = {".", ".", ".", ".", ".", ".", "#"},
    ["!"] = {"#", "#", "#", "#", "#", ".", "#"},
    ["-"] = {"...", "...", "...", "###", "...", "...", "..."},
    [":"] = {".", "#", ".", ".", ".", "#", "."},
    ["x"] = {"...", "...", "#.#", ".#.", "#.#", "...", "..."},
    ["+"] = {"...", ".#.", ".#.", "###", ".#.", ".#.", "..."},
    ["/"] = {"..#", "..#", ".#.", ".#.", ".#.", "#..", "#.."},
    ["%"] = {"##.#", "##.#", "..#.", ".#..", ".#..", "#.##", "#.##"},
    [","] = {"..", "..", "..", "..", "..", ".#", "#."},
    ["?"] = {".##.", "#..#", "...#", "..#.", ".#..", "....", ".#.."},
    [">"] = {"...", "#..", ".#.", "..#", ".#.", "#..", "..."},
    ["<"] = {"...", "..#", ".#.", "#..", ".#.", "..#", "..."},
    [" "] = {"...", "...", "...", "...", "...", "...", "..."},
}

local FUENTE
local cacheTxt, nCacheTxt = {}, 0
local function normalizar(s)
    s = tostring(s)
    local r = cacheTxt[s]
    if r then return r end
    r = (s:gsub(".", function(ch)
        if GLIFOS7[ch] then return ch end
        local u = ch:upper()
        return GLIFOS7[u] and u or " "
    end))
    if nCacheTxt > 2000 then cacheTxt, nCacheTxt = {}, 0 end
    cacheTxt[s] = r; nCacheTxt = nCacheTxt + 1
    return r
end

local function crearFuente()
    local orden = {}
    for ch in pairs(GLIFOS7) do orden[#orden + 1] = ch end
    table.sort(orden)
    local ancho = 1
    for _, ch in ipairs(orden) do ancho = ancho + #GLIFOS7[ch][1] + 1 end
    local img = love.image.newImageData(ancho, 7)
    local x = 0
    local function separador() for yy = 0, 6 do img:setPixel(x, yy, 1, 0, 1, 1) end; x = x + 1 end
    separador()
    for _, ch in ipairs(orden) do
        local g = GLIFOS7[ch]
        for f = 1, 7 do
            for c = 1, #g[f] do
                if g[f]:sub(c, c) == "#" then img:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
            end
        end
        x = x + #g[1]
        separador()
    end
    FUENTE = love.graphics.newImageFont(img, table.concat(orden), 1)
    FUENTE:setFilter("nearest", "nearest")
    lg.setFont(FUENTE)
    -- MaximotOS (optimizado): cada letra tambien va al atlas; el texto se dibuja letra por letra
    -- junto con los demas dibujos (antes cada texto era una llamada aparte a la tarjeta de video)
    for _, ch in ipairs(orden) do
        local g = GLIFOS7[ch]
        local d = love.image.newImageData(#g[1], 7)
        for f = 1, 7 do
            for c = 1, #g[f] do
                if g[f]:sub(c, c) == "#" then d:setPixel(c - 1, f - 1, 1, 1, 1, 1) end
            end
        end
        local sp = AT.poner(d)
        AT.gly[ch:byte()] = sp
        AT.glyOk[ch:byte()] = true
    end
    -- las minusculas se ven como mayusculas (menos la x, que es el signo "por")
    for b = 97, 122 do if not AT.gly[b] then AT.gly[b] = AT.gly[b - 32] end end
end
AT.gly, AT.glyOk, AT.malos = {}, {}, {}

-- en la pantalla de 800x800 cada punto de la letra mide 3x3 pixeles
local function punto(t) return (t or 1) * math.max(1, math.floor(0.75 * RES + 0.5)) / RES end
--[[ antes: con la fuente de LOVE (una llamada de dibujo por cada texto y textos nuevos en memoria cada cuadro)
local function anchoTxt(s, t) return math.max(0, FUENTE:getWidth(normalizar(s)) - 1) * punto(t) end
local function texto(s, x, y, t, c, a)
    local p = punto(t)
    if c then lg.setColor(c[1], c[2], c[3], a or 1) end
    lg.print(normalizar(s), math.floor(x * RES + 0.5) / RES, math.floor(y * RES + 0.5) / RES, 0, p, p)
end
]]
local byte = string.byte
AT.anchos, AT.nAnchos = {}, 0   -- (4.0) el ancho de cada texto se mide una sola vez
local function anchoTxt(s, t)
    local w0 = AT.anchos[s]
    if w0 then return w0 * punto(t) end   -- (antes) se contaba letra por letra en cada cuadro
    local original = s
    s = tostring(s)
    local gly, n = AT.gly, 0
    for i = 1, #s do
        local g = gly[byte(s, i)]
        n = n + (g and g.w or 3) + 1
    end
    if original ~= nil and original == original then
        if AT.nAnchos > 1500 then AT.anchos, AT.nAnchos = {}, 0 end
        AT.anchos[original] = math.max(0, n - 1); AT.nAnchos = AT.nAnchos + 1
    end
    return math.max(0, n - 1) * punto(t)
end
local function texto(s, x, y, t, c, a)
    s = tostring(s)
    local p = punto(t)
    if c then lg.setColor(c[1], c[2], c[3], a or 1) end
    local gly, ok = AT.gly, AT.glyOk
    local px, py = x * RES, math.floor(y * RES + 0.5) / RES
    local paso = p * RES
    for i = 1, #s do
        local b = byte(s, i)
        local g = gly[b]
        if g then
            lg.draw(ATLAS, g.q, math.floor(px + 0.5) / RES, py, 0, p, p)
            px = px + (g.w + 1) * paso
        else px = px + 4 * paso end
        if not ok[b] and b ~= 32 then AT.malos[s] = true end   -- para la prueba: letras que la fuente no tiene
    end
    if AT.bordes and (x < -0.5 or px / RES - p > W + 0.5 or y < -0.5 or y + 7 * p > H + 0.5) then AT.bordes[s] = true end   -- para la prueba: texto fuera de la pantalla
end
local function textoS(s, x, y, t, c, a)
    local p = math.min(punto(t), punto(1) * 1.5)
    texto(s, x + p, y + p, t, C.negro, (a or 1) * 0.85)
    texto(s, x, y, t, c or C.blanco, a)
end
local function centro(s, y, t, c, a, cx) textoS(s, (cx or W / 2) - anchoTxt(s, t) / 2, y, t, c, a) end
local function derecha(s, x, y, t, c, a) textoS(s, x - anchoTxt(s, t), y, t, c, a) end
--[[ antes: una tabla nueva de color por cada letra en cada cuadro
local function textoArco(s, y, t, fase)
    s = normalizar(s)
    local x = W / 2 - anchoTxt(s, t) / 2
    for i = 1, #s do
        local ch = s:sub(i, i)
        local r, g, b = arcoiris(fase + i * 0.08)
        textoS(ch, x, y, t, {r, g, b})
        x = x + anchoTxt(ch, t) + punto(t)
    end
end
]]
local colArco = {1, 1, 1}
local function textoArco(s, y, t, fase)
    s = normalizar(s)
    local x = W / 2 - anchoTxt(s, t) / 2
    for i = 1, #s do
        local ch = s:sub(i, i)
        colArco[1], colArco[2], colArco[3] = arcoiris(fase + i * 0.08)
        textoS(ch, x, y, t, colArco)
        x = x + anchoTxt(ch, t) + punto(t)
    end
end

local function formatoT(t)
    if not t then return "-:--.--" end
    local m = math.floor(t / 60)
    local s = t - m * 60
    return string.format("%d:%05.2f", m, s)
end

-- ------------------------------------------------------------------ sprites (pixel art hecho con texto)
local PAL = {
    k = {0.07, 0.07, 0.1}, K = {0.27, 0.27, 0.33}, g = {0.56, 0.57, 0.63}, G = {0.84, 0.85, 0.9}, w = {1, 1, 1},
    r = {0.93, 0.2, 0.22}, R = {0.55, 0.08, 0.12}, o = {1, 0.56, 0.12}, O = {0.7, 0.3, 0.05}, y = {1, 0.88, 0.25},
    Y = {0.72, 0.55, 0.1}, v = {0.22, 0.7, 0.3}, V = {0.09, 0.4, 0.18}, l = {0.58, 0.92, 0.36}, b = {0.3, 0.5, 1},
    B = {0.12, 0.2, 0.55}, c = {0.38, 0.9, 1}, C = {0.1, 0.5, 0.72}, m = {1, 0.47, 0.76}, p = {0.64, 0.38, 1},
    P = {0.32, 0.16, 0.6}, n = {0.56, 0.36, 0.18}, N = {0.33, 0.2, 0.1}, s = {0.96, 0.86, 0.62}, S = {0.76, 0.62, 0.38},
}

-- MaximotOS: colores extra para los dibujos nuevos (contornos y brillos)
PAL.a = {0.04, 0.2, 0.09}; PAL.d = {0.22, 0.11, 0.05}; PAL.e = {0.78, 1, 0.55}; PAL.f = {1, 1, 0.82}
PAL.h = {0.06, 0.1, 0.3}; PAL.i = {0.82, 0.96, 1}; PAL.j = {1, 0.82, 0.92}; PAL.q = {0.14, 0.14, 0.2}
local function datosImagen(mapa, extra)
    local ancho = 0
    for _, f in ipairs(mapa) do ancho = math.max(ancho, #f) end
    local d = love.image.newImageData(ancho, #mapa)
    for y, f in ipairs(mapa) do
        for x = 1, #f do
            local ch = f:sub(x, x)
            local c = (extra and extra[ch]) or PAL[ch]
            if ch ~= "." and c then d:setPixel(x - 1, y - 1, c[1], c[2], c[3], c[4] or 1) end
        end
    end
    if AT.tex then AT.tex(d) end   -- (texturas) luz arriba y sombra abajo/derecha (una sola vez)
    return d
end
--[[ antes: cada dibujo era una imagen aparte (cada una cortaba el lote de dibujos)
local function crearImagen(mapa, extra)
    ...
    local img = lg.newImage(d)
    img:setFilter("nearest", "nearest")
    return img
end
]]
local function crearImagen(mapa, extra) return AT.poner(datosImagen(mapa, extra)) end

local function espejo(mapa)
    local r = {}
    for i, f in ipairs(mapa) do r[i] = f:reverse() end
    return r
end

-- mueve las primeras filas (casco y hombros) hacia un lado: asi el kart "gira"
local function inclinar(mapa, d, filas)
    local r = {}
    for i, f in ipairs(mapa) do
        if i <= filas then
            if d < 0 then r[i] = f:sub(2) .. "." else r[i] = "." .. f:sub(1, -2) end
        else r[i] = f end
    end
    return r
end

local MAPA_KART = {
    ".........zzzz.........",
    "........zwwwwz........",
    "........zZZZZz........",
    "......XxxxxxxxxX......",
    "..kkk.XxxxxxxxxX.kkk..",
    ".kKKKkXXXXXXXXXXkKKKk.",
    ".kKKKkxxxxxxxxxxkKKKk.",
    ".kKKKkxrrxxxxrrxkKKKk.",
    ".kKKKkXXXXXXXXXXkKKKk.",
    ".kkkkkKggggggggKkkkkk.",
    "......gg......gg......",
}

local MAPAS = {
    arbol = {
        ".....VVVVVV.....", "...VVvvvvvvVV...", "..VvvvlvvvvvvV..", ".VvvlvvvvvvlvvV.",
        ".VvvvvvvvvvvvvV.", "VvvvvvvlvvvvvvvV", "VvlvvvvvvvvvvvvV", "VvvvvvvvvvvlvvvV",
        ".VvvvvvvvvvvvvV.", ".VVvvvlvvvvvvVV.", "..VVvvvvvvvvVV..", "....VVVVVVVV....",
        ".......nN.......", ".......nN.......", ".......nN.......", "......nnNN......",
    },
    pino = {
        "......V......", ".....VvV.....", "....VvvvV....", "...VvlvvvV...", ".....VvV.....",
        "....VvvvV....", "...VvvvlvV...", "..VvvvvvvvV..", "....VvvvV....", "...VvvvvvV...",
        "..VvlvvvvvV..", ".VvvvvvvlvvV.", "VVVVVVVVVVVVV", ".....nNn.....", ".....nNn.....",
    },
    palma = {
        "...vv.....vv...", "..vVvv...vvVv..", ".v...vv.vv...v.", "......vvv......", "....vvVnVvv....",
        "...v..nN..v....", "......nN.......", ".......nN......", ".......nN......", "......nN.......",
        "......nN.......", ".......nN......", ".......nN......", "......nNn......",
    },
    cactus = {
        ".....vv.....", "....vlvV....", "..v.vvvV.v..", ".vV.vlvV.vV.", ".vV.vvvV.vV.",
        ".vvvvlvVvvV.", "..VVvvvVVV..", "....vlvV....", "....vvvV....", "....vlvV....", "...SvvvVS...",
    },
    roca = {
        "....gggg....", "..gGGggggK..", ".gGggggggKK.", "gGgggggKgKKK", "gggggKggKKKk", ".KKKKKKKKKk.",
    },
    arbusto = {
        "...vvv.vvv...", "..vlvvvvlvv..", ".vvvvlvvvvvV.", "vvlvvvvvvlvvV", "VvvvvvvlvvvVV", ".VVVVVVVVVVV.",
    },
    flecha = {
        "KKKKKKKKKKKKKK", "KwwwwwwwwwwwwK", "KwrrwwwrrwwwwK", "KwwrrwwwrrwwwK", "KwwwrrwwwrrwwK",
        "KwwrrwwwrrwwwK", "KwrrwwwrrwwwwK", "KwwwwwwwwwwwwK", "KKKKKKKKKKKKKK",
        "......gg......", "......gg......", "......gg......", "......gg......",
    },
    farol = {
        ".cccccc.", "cwwwwwwc", ".cccccc.", "...gg...", "...gg...", "...gg...", "...gg...", "...gg...",
        "...gg...", "...gg...", "...gg...", "...gg...", "...gg...", "...gg...", "..gggg..",
    },
    cristal = {
        "....c....", "...cwc...", "..cwccc..", "..cwccC..", ".cwcccCC.", ".cwccCCC.", "..cccCC..", "...cCC...", "....C....",
    },
    nieve = {
        "...kkk...", "..kkkkk..", "..wwwww..", ".wwkwkww.", ".wwwowww.", "..wwwww..", ".wwwwwww.",
        "wwwwkwwww", "wwwwwwwww", ".wwwkwww.", "wwwwwwwww", "wwwwwwwww", ".wwwwwww.",
    },
    caja = {
        ".wwwwwwwww.", "wGGGGGGGGGw", "wGGGkkkGGGw", "wGGkGGGkGGw", "wGGGGGGkGGw", "wGGGGGkGGGw",
        "wGGGGkGGGGw", "wGGGGGGGGGw", "wGGGGkGGGGw", "wGGGGGGGGGw", ".wwwwwwwww.",
    },
    -- MaximotOS: cono para los obstaculos de la ciudad y los dulces
    cono = {"....oo....", "....oo....", "...owwo...", "...oooo...", "..oooooo..", "..wwwwww..", ".oooooooo.", "kkkkkkkkkk"},
    aceite = {"...kkkkkk...", ".kkPkkkkPkk.", "kkkkkPkkkkkk", ".kkkkkkkPkk.", "...kkkkk...."},
    plasma = {"..ccc..", ".cwwwc.", "cwwwwwc", "cwwwwwc", "cwwwwwc", ".cwwwc.", "..ccc.."},
}

-- iconos de los objetos (para el cuadro de arriba)
local MAPAS_ICONO = {
    turbo = {
        "yy....yy....", ".yo....yo...", "..oo....oo..", "...oo....oo.", "....oo....oo",
        "...oo....oo.", "..oo....oo..", ".yo....yo...", "yy....yy....",
    },
    aceite = {
        ".....k.....", "....kPk....", "...kPPPk...", "..kPPwPPk..", ".kPPPwPPPk.",
        ".kPPPPPPPk.", ".kPPPPPPPk.", "..kPPPPPk..", "...kkkkk...",
    },
    plasma = {"...ccc...", "..cwwwc..", ".cwwwwwc.", "cwwwwwwwc", "cwwwwwwwc", "cwwwwwwwc", ".cwwwwwc.", "..cwwwc..", "...ccc..."},
    escudo = {
        ".bbbbbbbbb.", "bcccccccccb", "bcwwcccccCb", "bcwccccccCb", "bcccccccCCb",
        ".bcccccCCb.", "..bcccCCb..", "...bccCb...", "....bCb....", ".....b.....",
    },
    cohete = {
        ".....r.....", "....rwr....", "...rwwwr...", "...rwcwr...", "...rwwwr...",
        "...rwwwr...", "..rrwwwrr..", ".rr.rwr.rr.", "....oyo....", ".....o.....",
    },
    -- MaximotOS: SUPER ESTRELLA (no te pueden pegar y vas rapidisimo)
    estrella = {
        ".....y.....", "....yyy....", "....yyy....", "yyyyywyyyyy", ".yyywwwyyy.", "..yyywyyy..",
        "..yyyyyyy..", ".yyyy.yyyy.", ".yyy...yyy.", "yy.......yy",
    },
    tormenta = {
        "......yy", ".....yy.", "....yy..", "...yyyyy", "....yyy.", "...yy...", "..yy....", ".yy.....", "yy......",
    },
}
-- local ORDEN_ICONOS = {"turbo", "plasma", "aceite", "escudo", "cohete", "tormenta"}
-- local NOMBRE_OBJ = {turbo = "TURBO", aceite = "ACEITE", plasma = "PLASMA", escudo = "ESCUDO", cohete = "COHETE", tormenta = "TORMENTA"}
-- local ORDEN_ICONOS = {"turbo", "plasma", "aceite", "escudo", "cohete", "estrella", "tormenta"}   -- antes: 7 objetos
-- local NOMBRE_OBJ = {turbo = "TURBO", aceite = "ACEITE", plasma = "PLASMA", escudo = "ESCUDO", cohete = "COHETE", tormenta = "TORMENTA", estrella = "SUPER ESTRELLA"}
-- MaximotOS: 4 objetos nuevos (IMAN, CHICLE, RESORTE, GLOBO DE PINTURA)
-- (antes) local ORDEN_ICONOS = {"turbo", "plasma", "aceite", "escudo", "cohete", "estrella", "tormenta", "iman", "chicle", "resorte", "globo"}
-- (antes) local NOMBRE_OBJ = {turbo = "TURBO", aceite = "ACEITE", plasma = "PLASMA", escudo = "ESCUDO", cohete = "COHETE", tormenta = "TORMENTA", estrella = "SUPER ESTRELLA",
-- (antes)     iman = "IMAN", chicle = "CHICLE", resorte = "RESORTE", globo = "GLOBO DE PINTURA"}
-- MaximotOS (contenido nuevo): 4 objetos mas: BOLA DE HIELO, TORNADO, BOMBA y PORTAL
local ORDEN_ICONOS = {"turbo", "plasma", "aceite", "escudo", "cohete", "estrella", "tormenta", "iman", "chicle", "resorte", "globo",
    "hielo", "tornado", "bomba", "portal"}
local NOMBRE_OBJ = {turbo = "TURBO", aceite = "ACEITE", plasma = "PLASMA", escudo = "ESCUDO", cohete = "COHETE", tormenta = "TORMENTA", estrella = "SUPER ESTRELLA",
    iman = "IMAN", chicle = "CHICLE", resorte = "RESORTE", globo = "GLOBO DE PINTURA",
    hielo = "BOLA DE HIELO", tornado = "TORNADO", bomba = "BOMBA", portal = "PORTAL"}

-- MaximotOS: todo lo nuevo vive en esta tabla (asi no se pasa del limite de variables locales de Lua)
local MX = {}
MAPAS_ICONO.iman = {
    "GG.....GG", "rr.....rr", "rr.....rr", "rr.....rr", "rr.....rr", "rrr...rrr", ".rrrrrrr.", "..rrrrr..",
}
MAPAS_ICONO.chicle = {
    "...mmm....", ".mmmwmmm..", "mmmwwmmmm.", "mmmmmmmmmm", "mmmmmmmpmm", ".mmmmmppm.", "..mmmmmm..", "....mm....",
}
MAPAS_ICONO.resorte = {
    ".yyyyyyy.", "....g....", ".ggggggg.", "..g...g..", ".ggggggg.", "..g...g..", ".ggggggg.", "..g...g..", ".KKKKKKK.",
}
MAPAS_ICONO.globo = {
    "..bbbb..", ".bwbbbb.", "bwbbbbbb", "bbbbbbbb", "bbbbbbbb", ".bbbbbb.", "..bbbb..", "...bb...", "....k...", "...k....",
}
MAPAS.chicle = {"..mmmmmm..", ".mmwmmmmm.", "mmmmmmmmmm", ".mmmmmpmm.", "..mmmmm..."}
MAPAS.globo = {"..bbb..", ".bwbbb.", "bwbbbbb", "bbbbbbb", ".bbbbb.", "..bbb..", "...k...", "..k...."}
MAPAS.pelota = {"..rrrrr..", ".rwrrrrr.", "wwwwwwwww", "yyyyyyyyy", "wwwwwwwww", "bbbbbbbbb", ".bbbbbbb.", "..bbbbb.."}
MAPAS.fantasma = {
    "...wwww...", "..wwwwww..", ".wwkwwkww.", ".wwkwwkww.", ".wwwwwwww.", ".wwwkkwww.", ".wwwwwwww.", ".wwwwwwww.", ".ww.ww.ww.", ".w..w...w.",
}
MAPAS.robot = {
    "....r....", "....g....", ".GGGGGGG.", ".GcGGGcG.", ".GGGGGGG.", ".GkkkkkG.", "..ggggg..", ".gGGGGGg.", ".gGyGyGg.", ".gGGGGGg.", "..k...k..",
}
MAPAS.tronco = {".nnnnnnnnnS.", "nNnnnnnnnnSs", "nnnnNnnnnnSs", "nnNnnnnnNnSs", ".nnnnnnnnnS."}
MAPAS.medusa = {"..mmmmm..", ".mmwmmmm.", "mmmmmmmmm", "mmmmmmmmm", ".m.m.m.m.", ".m.m.m.m.", "m.m.m.m..", ".m...m..."}
MAPAS.barrera = {"rrwwrrww", "rrwwrrww", "wwrrwwrr", "wwrrwwrr", "KKKKKKKK", "K......K"}
MAPAS.maquina = {
    ".KKKKKKKKKK.", ".KggggggggK.", ".KgrgygcggK.", ".KggggggggK.", ".KGGGGGGGGK.", ".KGkkkkkkGK.", ".KGkoooykGK.",
    ".KGkkkkkkGK.", ".KGGGGGGGGK.", ".KgggggggggK", ".KggKKKKggK.", ".KggK..KggK.", ".KKKK..KKKK.",
}
MAPAS.nubecita = {"....wwww......", "..wwwwwwww.ww.", ".wwwwwwwwwwwww", "wwwwwwwwwwwwww", "GwwwwwwwwwwwwG", ".GGGGGGGGGGGG."}
MAPAS.grada = {
    "rrrrrrrrrrrrrrrr", "KyKmKcKyKlKmKcKK", "KKKKKKKKKKKKKKKK", "KcKyKlKmKyKcKmKK", "KKKKKKKKKKKKKKKK",
    "KmKcKyKcKlKyKyKK", "KKKKKKKKKKKKKKKK", "gggggggggggggggg", "g..............g", "g..............g",
}
MAPAS.alga = {"..v.....", ".vl..v..", ".v..vl..", "..v.v...", "..vl.v..", ".v..vl..", ".vl.v...", "..v.v...", "...vv...", "...VV..."}

-- MaximotOS (contenido nuevo): iconos de los 4 objetos nuevos
MAPAS_ICONO.hielo = {
    ".....c.....", "..c..c..c..", "...c.c.c...", "....ici....", "ccciiwiiccc", "....ici....", "...c.c.c...", "..c..c..c..", ".....c.....",
}
MAPAS_ICONO.tornado = {
    "iwwwwwwwwwi", ".iiiiiiiii.", "..wwwwwwww.", "...iiiiiii.", "....wwwww..", "....iiii...", ".....www...", "......ii...", ".....i.....",
}
MAPAS_ICONO.bomba = {
    "......y.o.", ".....o.y..", "...gggn...", "..gkkkkng.", ".gkkkkkkkg", "gkkwkkkkkg", "gkwGkkkkkg", "gkkkkkkKkg", ".gkkkkKkg.", "..ggggggg.",
}
MAPAS_ICONO.portal = {
    "...pppp...", ".ppPPPPpp.", ".pPmmmmPp.", "pPmjjjjmPp", "pPmj..jmPp", "pPmj..jmPp", "pPmjjjjmPp", ".pPmmmmPp.", ".ppPPPPpp.", "...pppp...",
}
-- objetos nuevos en la pista
MAPAS.bolaHielo = {"..iii..", ".iwwwi.", "iwwcwwi", "iwcccwi", "iwwcwwi", ".iwwwi.", "..iii.."}
MAPAS.bombaPista = MAPAS_ICONO.bomba
MAPAS.tornadoPista = {
    "iwwwwwwwwwwi", ".iwiiwwiiwi.", "..wwwiiwww..", "..iiwwwwii..", "...wwiiww...", "...iwwwwi...", "....wiiw....", "....iwwi....", ".....ww.....", "....ii......",
}
-- peligros nuevos de las pistas: roca que rueda, geiser, murcielago y trompo
MAPAS.rodante = {
    "...qqqqqq...", "..qgGGggggq.", ".qgGGgggggKq", "qgGgggggKgKq", "qggggKgggKKq", "qgggggggKKKq", "qgKggggKKKKq", ".qggKKKKKKq.", "..qqqqqqqq..",
}
MAPAS.geiserBase = {"...c..c.c...", ".cicciiccic.", "CccCcccCccCC"}
MAPAS.geiserChorro = {
    "..i.ii.i..", ".iwiwwiwi.", "iwwwwwwwwi", ".iwwwwwwi.", "..iwwwwi..", "..iwwwci..", "..icwwwi..", "..iwwcwi..",
    "..iwwwwi..", "..icwwwi..", "..iwwwci..", "..iwwwwi..", "..iwcwwi..", "..iwwwwi..", ".iiwwwwii.", "ccCCccCCcc",
}
MAPAS.murcielago = {
    "P.............P", "PP....P.P....PP", "PPP..PPPPP..PPP", "PPPPPPyPyPPPPPP", ".PPPPPPPPPPPPP.", "..P..PPPPP..P..", "......P.P......",
}
MAPAS.trompo = {"....kk....", "....kk....", ".mmmmmmmm.", "mwmmyymmmm", "mmyymmyymm", ".mmmmmmmm.", "..mmmmmm..", "...mmmm...", "....mm....", ".....k...."}
-- decoracion nueva de los paisajes de la COPA LEYENDA
MAPAS.pilar = {
    "qqqqqqqqqqqq", "qssssssssssq", "qqqqqqqqqqqq", ".qsSssSssSq.", ".qsSvsSssSq.", ".qsSvvSssSq.", ".qsSssvssSq.",
    ".qsSssSvsSq.", ".qsSssSssSq.", ".qsSssSssSq.", ".qsSssSsvSq.", ".qsSssSvvSq.", ".qsSssSssSq.", ".qsSssSssSq.",
    "qqqqqqqqqqqq", "qssssssssssq", "qqqqqqqqqqqq",
}
MAPAS.antorcha = {".oyo.", "oywyo", "oyyyo", ".oyo.", ".nnn.", "..N..", "..n..", "..N..", "..n..", "..N..", "..n..", "..N..", ".nNn.", "nnNnn"}
MAPAS.torre = {
    "KK..KK..KK..KK", "KgKKgKKgKKgKKK", "KggggggggggggK", "KgGgggggggGggK", "KgggggyyggggGK", "KgggggyyggggGK",
    "KgGgggkkgggggK", "KgggggggggGggK", "KggGgggggggggK", "KgggggggGggggK", "KgggGggggggggK", "KggggggyyggggK",
    "KggggggyyggGgK", "KgGgggggggggGK", "KggggggggggggK", "KgggGgggGggggK", "KggggggggggggK", "KgggggkkkggggK",
    "KggggkkkkkgggK", "KggggkkkkkgggK", "KKKKKKKKKKKKKK",
}
MAPAS.antena = {
    "..gggggg....", ".gGGGGGGg...", "gGwGGGGGGg..", "gGGGGGGGGg.r", ".gGGGGGGg.g.", "..gggggg.g..",
    ".....Kg.g...", ".....Kgg....", ".....Kg.....", ".....Kg.....", "....KKgg....", "...KKKggg...",
}
MAPAS.bloques = {
    "....rrrrrr....", "....rwrrrr....", "....rrrrrr....", "....rrrrrr....", "....RRRRRR....",
    "bbbbbbyyyyyyy.", "bwbbbbywyyyyy.", "bbbbbbyyyyyyy.", "bbbbbbyyyyyyy.", "BBBBBBYYYYYYY.",
    "vvvvvvvmmmmmmm", "vlvvvvvmwmmmmm", "vvvvvvvmmmmmmm", "vvvvvvvmmmmmmm", "VVVVVVVppppppp",
}
MAPAS.osito = {
    ".nn......nn.", "nNNn....nNNn", ".nnnnnnnnnn.", "..nknnnnkn..", "..nnnssnnn..", "..nnnkknnn..", "...nnnnnn...",
    ".nnnrrrrnnn.", "nnnnnnnnnnnn", "nn.nnsnnn.nn", "...nnssnn...", "...nnnnnn...", "..nnn..nnn..", "..NNN..NNN..",
}

local S = {kart = {}, icono = {}}
local DECO = {}

-- ------------------------------------------------------------------ pilotos (todos originales)
local PILOTOS = {
    {nombre = "MAXI", txt = "EQUILIBRADO", vel = 3, acel = 3, man = 3, obj = 3, peso = 3,
        x = {0.93, 0.2, 0.22}, X = {0.55, 0.08, 0.12}, z = {1, 0.88, 0.25}, Z = {0.72, 0.55, 0.1}},
    {nombre = "CHISPA", txt = "ARRANCA RAPIDISIMO", vel = 2, acel = 5, man = 3, obj = 2, peso = 1,
        x = {1, 0.85, 0.2}, X = {0.75, 0.5, 0.05}, z = {1, 1, 1}, Z = {0.6, 0.6, 0.7}},
    {nombre = "ROCO", txt = "PESADO Y VELOZ", vel = 5, acel = 1, man = 2, obj = 2, peso = 5,
        x = {0.62, 0.42, 0.26}, X = {0.36, 0.22, 0.12}, z = {1, 0.56, 0.12}, Z = {0.7, 0.3, 0.05}},
    {nombre = "NUBE", txt = "GIRA MUY BIEN", vel = 3, acel = 3, man = 5, obj = 1, peso = 2,
        x = {0.62, 0.86, 1}, X = {0.25, 0.5, 0.8}, z = {1, 1, 1}, Z = {0.7, 0.75, 0.85}},
    {nombre = "TURBINA", txt = "VELOZ", vel = 4, acel = 3, man = 2, obj = 3, peso = 3,
        x = {0.45, 0.9, 0.3}, X = {0.15, 0.5, 0.15}, z = {0.25, 0.25, 0.3}, Z = {0.08, 0.08, 0.1}},
    {nombre = "PIXEL", txt = "SUERTE CON OBJETOS", vel = 2, acel = 3, man = 3, obj = 4, peso = 2,
        x = {0.64, 0.38, 1}, X = {0.32, 0.16, 0.6}, z = {0.38, 0.9, 1}, Z = {0.1, 0.5, 0.72}},
    {nombre = "BRASA", txt = "FUEGO PURO", vel = 5, acel = 3, man = 4, obj = 2, peso = 3, req = 1,
        x = {1, 0.45, 0.1}, X = {0.25, 0.1, 0.1}, z = {0.15, 0.15, 0.18}, Z = {0.9, 0.2, 0.1}},
    {nombre = "ASTRO", txt = "EL MAS COMPLETO", vel = 5, acel = 5, man = 4, obj = 3, peso = 3, req = 2,
        x = {1, 0.47, 0.76}, X = {0.55, 0.15, 0.45}, z = {0.38, 0.9, 1}, Z = {0.1, 0.5, 0.72}},
}
-- MaximotOS: pilotos nuevos. "cond" dice como se abre; "jefe" = es un jefe del DUELO DE JEFES
PILOTOS[9] = {nombre = "TROMBA", txt = "UN TANQUE", vel = 4, acel = 2, man = 2, obj = 3, peso = 5,
    cond = {tipo = "trofeo", copa = 4}, x = {0.35, 0.55, 0.3}, X = {0.18, 0.3, 0.15}, z = {0.9, 0.8, 0.3}, Z = {0.6, 0.5, 0.15}}
PILOTOS[10] = {nombre = "BRISA", txt = "LIGERA Y AGIL", vel = 3, acel = 4, man = 5, obj = 2, peso = 1,
    cond = {tipo = "carreras", n = 15}, x = {0.4, 1, 0.85}, X = {0.1, 0.55, 0.5}, z = {1, 1, 1}, Z = {0.7, 0.75, 0.85}}
PILOTOS[11] = {nombre = "ZUMBIDO", txt = "IMAN DE OBJETOS", vel = 3, acel = 3, man = 3, obj = 5, peso = 2,
    cond = {tipo = "monedas", n = 300}, x = {1, 0.85, 0.1}, X = {0.15, 0.12, 0.1}, z = {0.15, 0.15, 0.18}, Z = {0.9, 0.75, 0.1}}
PILOTOS[12] = {nombre = "COLOSO", txt = "JEFE DE LAS DUNAS", vel = 4, acel = 3, man = 3, obj = 4, peso = 5, jefe = 1,
    cond = {tipo = "jefe", k = 1}, x = {0.75, 0.55, 0.2}, X = {0.4, 0.25, 0.08}, z = {0.95, 0.2, 0.2}, Z = {0.5, 0.08, 0.08}}
PILOTOS[13] = {nombre = "MAGNA", txt = "JEFA DE LA CIUDAD", vel = 5, acel = 4, man = 3, obj = 4, peso = 3, jefe = 2,
    cond = {tipo = "jefe", k = 2}, x = {0.95, 0.2, 0.6}, X = {0.45, 0.05, 0.3}, z = {0.2, 1, 0.9}, Z = {0.05, 0.5, 0.45}}
PILOTOS[14] = {nombre = "ECLIPSE", txt = "JEFE DE LAS NUBES", vel = 5, acel = 5, man = 5, obj = 4, peso = 4, jefe = 3,
    cond = {tipo = "jefe", k = 3}, x = {0.2, 0.15, 0.3}, X = {0.08, 0.05, 0.12}, z = {1, 0.85, 0.2}, Z = {0.8, 0.4, 0.05}}
-- MaximotOS (contenido nuevo): 4 rivales nuevos con su propia manera de correr y un JEFE nuevo
PILOTOS[15] = {nombre = "SOMBRA", txt = "TE TAPA EL PASO", vel = 4, acel = 3, man = 4, obj = 2, peso = 3,
    cond = {tipo = "trofeo", copa = 7}, x = {0.22, 0.2, 0.3}, X = {0.08, 0.07, 0.12}, z = {0.4, 0.25, 0.6}, Z = {0.15, 0.08, 0.25}}
PILOTOS[16] = {nombre = "CHATARRA", txt = "LLENO DE OBJETOS", vel = 3, acel = 3, man = 2, obj = 5, peso = 4,
    cond = {tipo = "carreras", n = 30}, x = {0.7, 0.45, 0.25}, X = {0.38, 0.2, 0.1}, z = {0.72, 0.74, 0.78}, Z = {0.4, 0.42, 0.48}}
PILOTOS[17] = {nombre = "RELAMPAGO", txt = "REY DE LAS RECTAS", vel = 5, acel = 4, man = 1, obj = 2, peso = 2,
    cond = {tipo = "stat", k = "miniturbos", n = 150, txt = "HAZ 150 MINITURBOS"},
    x = {0.15, 0.35, 0.95}, X = {0.05, 0.12, 0.45}, z = {1, 0.92, 0.25}, Z = {0.75, 0.58, 0.1}}
PILOTOS[18] = {nombre = "GOMITA", txt = "SALTA TODO", vel = 3, acel = 4, man = 4, obj = 3, peso = 1,
    cond = {tipo = "stat", k = "saltos", n = 60, txt = "SALTA 60 VECES"},
    x = {1, 0.5, 0.8}, X = {0.6, 0.2, 0.45}, z = {0.45, 1, 0.55}, Z = {0.15, 0.6, 0.25}}
PILOTOS[19] = {nombre = "TITANIO", txt = "JEFE DEL CASTILLO", vel = 5, acel = 5, man = 4, obj = 5, peso = 5, jefe = 4,
    cond = {tipo = "jefe", k = 4}, x = {0.6, 0.1, 0.15}, X = {0.28, 0.04, 0.08}, z = {0.78, 0.8, 0.88}, Z = {0.42, 0.44, 0.52}}
-- MaximotOS: cada rival maneja con su propia forma de ser
-- (antes) local ESTILO_PILOTO = {"equilibrado", "agresivo", "empujon", "cauto", "derrape", "travieso", "agresivo", "listo",
-- (antes)     "empujon", "listo", "travieso", "agresivo", "derrape", "listo"}
local ESTILO_PILOTO = {"equilibrado", "agresivo", "empujon", "cauto", "derrape", "travieso", "agresivo", "listo",
    "empujon", "listo", "travieso", "agresivo", "derrape", "listo", "bloqueador", "tirador", "cohete", "saltarin", "agresivo"}
for i, pil in ipairs(PILOTOS) do pil.estilo = ESTILO_PILOTO[i] or "equilibrado" end
MX.ESTILOS = {
    equilibrado = {uso = 0.5, derrape = 1, esquiva = 1, choca = false, atajo = 0.5, pads = 0.5, error = 1, frase = "A DARLO TODO!"},
    agresivo = {uso = 0.85, derrape = 1.1, esquiva = 0.7, choca = false, atajo = 0.3, pads = 0.6, error = 1.2, frase = "ABRAN PASO!"},
    cauto = {uso = 0.35, derrape = 0.8, esquiva = 1.6, choca = false, atajo = 0.1, pads = 0.3, error = 0.5, frase = "CON CALMA SE GANA", frena = true},
    derrape = {uso = 0.5, derrape = 1.6, esquiva = 1, choca = false, atajo = 0.4, pads = 0.5, error = 1.4, frase = "MIRA MIS CHISPAS!"},
    travieso = {uso = 0.6, derrape = 1, esquiva = 1, choca = false, atajo = 0.6, pads = 0.4, error = 1, frase = "TENGO SORPRESAS!", guarda = true},
    listo = {uso = 0.55, derrape = 1.2, esquiva = 1.2, choca = false, atajo = 1, pads = 1, error = 0.7, frase = "CONOZCO UN ATAJO..."},
    empujon = {uso = 0.5, derrape = 0.9, esquiva = 0.8, choca = true, atajo = 0.3, pads = 0.4, error = 1, frase = "TE VOY A EMPUJAR!"},
    -- MaximotOS (contenido nuevo): SOMBRA se pone delante de ti, CHATARRA saca objetos solo, RELAMPAGO vuela en las rectas
    -- (pero frena en las curvas) y GOMITA salta por encima de las trampas
    bloqueador = {uso = 0.5, derrape = 1, esquiva = 1, choca = false, atajo = 0.4, pads = 0.5, error = 0.8, frase = "NO VAS A PASAR!", bloquea = true},
    tirador = {uso = 0.95, derrape = 1, esquiva = 1, choca = false, atajo = 0.3, pads = 0.4, error = 1, frase = "TENGO MUCHAS COSAS!", tira = true},
    cohete = {uso = 0.6, derrape = 0.6, esquiva = 0.9, choca = false, atajo = 0.2, pads = 1, error = 1.2, frase = "EN LA RECTA NADIE ME ALCANZA!", recta = true},
    saltarin = {uso = 0.5, derrape = 1, esquiva = 0.5, choca = false, atajo = 0.5, pads = 0.5, error = 1, frase = "BOING BOING!", salta = true},
}
-- MaximotOS: pinturas para tu kart (se compran con monedas en el GARAJE)
MX.PINTURAS = {
    {nombre = "ORIGINAL", precio = 0},
    {nombre = "LIMA", precio = 30, x = {0.6, 1, 0.2}, X = {0.3, 0.6, 0.1}},
    {nombre = "OCEANO", precio = 30, x = {0.2, 0.6, 1}, X = {0.08, 0.25, 0.6}},
    {nombre = "CHICLE", precio = 50, x = {1, 0.55, 0.8}, X = {0.7, 0.25, 0.5}},
    {nombre = "NOCHE", precio = 60, x = {0.25, 0.25, 0.35}, X = {0.1, 0.1, 0.15}},
    {nombre = "FUEGO", precio = 80, x = {1, 0.35, 0.05}, X = {0.6, 0.1, 0.02}},
    {nombre = "HIELO", precio = 80, x = {0.85, 0.95, 1}, X = {0.5, 0.7, 0.9}},
    {nombre = "GALAXIA", precio = 120, x = {0.5, 0.2, 0.9}, X = {0.2, 0.05, 0.4}},
    {nombre = "ORO", precio = 150, x = {1, 0.82, 0.2}, X = {0.7, 0.5, 0.05}},
    {nombre = "PLATINO", precio = 200, x = {0.92, 0.94, 1}, X = {0.6, 0.62, 0.7}},
}

-- ------------------------------------------------------------------ MaximotOS (sprites nuevos): karts y pilotos
-- El kart se ve desde atras: alerón, luces, escapes y llantas grandes. Arriba va el piloto con SU casco
-- (cada piloto se ve distinto). Hay 5 inclinaciones (derecho, poco y mucho a cada lado) y 2 fases de las
-- llantas (asi parece que ruedan). En total 10 cuadros por kart.
MX.KART_CUERPO = {
    "..gxxxxxxxxxxxxxxxxxxxxg..",
    "..gXXXXXXXXXXXXXXXXXXXXg..",
    ".kkkkk..g..XXXX..g..kkkkk.",
    ".ktttkXxxxxxxxxxxxxXktttk.",
    ".ktttkXrrxxwzzwxxrrXktttk.",
    ".ktttkXrrxxwzzwxxrrXktttk.",
    ".ktttkXXXXXXXXXXXXXXktttk.",
    ".ktttk.gGg.KKKK.gGg.ktttk.",
    ".kkkkk..k..kkkk..k..kkkkk.",
    "..kkk................kkk..",
}
MX.KART_HOMBROS = "........uuUuuuuUuu........"
MX.CASCO_BASE = {"............", "............", "............", "....zzzz....", "...zzzzzz...",
    "..zzwzzzzz..", "..zwzzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."}
MX.CASCOS = {
    -- MAXI: raya roja
    {"............", "............", "............", "....zrrz....", "...zzrrzz...", "..zzzrrzzz..", "..zzzrrzzz..", "..zzzrrzzz..", "..ZzzrrzzZ..", "...ZZrrZZ..."},
    -- CHISPA: pelos de rayo que salen del casco
    {"....y..y....", "...yy.yy.y..", "..yyyyyyyy..", "...yzzzzy...", "...zzzzzz...", "..zzozzzzz..", "..zozzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
    -- ROCO: casco ancho con cuernos
    {"............", "G..........G", "gG........Gg", ".gGzzzzzzGg.", "..zzzzzzzz..", ".zwzzzzzzzz.", ".zzzzzzzzzz.", ".zzzzzzzzzz.", ".ZzzzzzzzzZ.", "..ZZZZZZZZ.."},
    -- NUBE: gorro de nube
    {"............", "....ww......", "..wwwwwww...", ".wwiwwwwwww.", "..cccccccc..", "..zzzzzzzz..", "..zzzzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
    -- TURBINA: helice
    {"..lll..lll..", ".....gg.....", ".....gg.....", "....zzzz....", "...zzzzzz...", "..zzlzzzzz..", "..zlzzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
    -- PIXEL: casco de cuadritos
    {"............", "............", "............", "....zZzZ....", "...ZzZzZz...", "..zZzZzZzZ..", "..ZzZzZzZz..", "..zZzZzZzZ..", "..ZzZzZzZz..", "...ZZZZZZ..."},
    -- BRASA: llamas
    {"....o..o....", "...oyo.oyo..", "..ooyyoyyoo.", "...oyzzyoo..", "...zzzzzz...", "..zzZzzzzz..", "..zZzzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
    -- ASTRO: antena y estrella
    {".....m......", "....mwm.....", ".....g......", "....zzzz....", "...zzzzzz...", "..zzzzyzzz..", "..zzzyyyzz..", "..zzzzyzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
    -- TROMBA: casco cuadrado de tanque
    {"............", "............", "..KKKKKKKK..", ".KzzzzzzzzK.", ".KzgzzzzgzK.", ".KzzzzzzzzK.", ".KzzZzzZzzK.", ".KzzzzzzzzK.", ".KZZZZZZZZK.", "..KKKKKKKK.."},
    -- BRISA: cola de caballo al viento
    {"............", "............", "............", "....zzzz....", "...zzzzzz...", "..zzczzzzzo.", "..zczzzzzzoo", "..zzzzzzzz.o", "..ZzzzzzzZ.o", "...ZZZZZZ..o"},
    -- ZUMBIDO: rayas de abeja y antenas
    {"..y......y..", "...k....k...", "....k..k....", "....zzzz....", "...ZZZZZZ...", "..zzzzzzzz..", "..ZZZZZZZZ..", "..zzzzzzzz..", "..ZZZZZZZZ..", "...zzzzzz..."},
    -- COLOSO: corona y cuernos
    {"...y.yy.y...", "...yyyyyy...", "G..YyyyyY..G", "gG.zzzzzz.Gg", ".gzzzzzzzzg.", "..zzzzzzzz..", "..zzzzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
    -- MAGNA: cresta neon
    {".....mm.....", "....mjjm....", ".....mm.....", "....zmmz....", "...zzmmzz...", "..zzzmmzzz..", "..zzzmmzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
    -- ECLIPSE: aro dorado
    {"...yyyyyy...", "..y......y..", "...yyyyyy...", "....zzzz....", "...zzzzzz...", "..zzyzzzzz..", "..zyzzzzzz..", "..zzyzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."},
}
-- MaximotOS (contenido nuevo): cascos de los pilotos nuevos
-- SOMBRA: capucha con ojos que brillan
MX.CASCOS[15] = {"............", "....kkkk....", "...kzzzzk...", "..kzzzzzzk..", "..kzzzzzzk..", "..zccZZccz..", "..zzzzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."}
-- CHATARRA: cubeta con tornillos y una llave
MX.CASCOS[16] = {"..........g.", ".........gg.", "...KKKKKKg..", "...zzzzzz...", "..zgzzzzgz..", "..zzzzzzzz..", "..zwzzzzzz..", "..zzzzzzzz..", "..ZgzzzzgZ..", "...ZZZZZZ..."}
-- RELAMPAGO: un rayo pintado
MX.CASCOS[17] = {"......y.....", ".....yy.....", "....yyyy....", "....zzbz....", "...zzbzzz...", "..zzbbbzzz..", "..zzzbzzzz..", "..zzbzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."}
-- GOMITA: gelatina con antena de resorte
MX.CASCOS[18] = {".....gg.....", "....g..g....", ".....gg.....", "....g..g....", "...mzzzzm...", "..zzwzzzzz..", "..zwwzzzzz..", "..zzzzzzzz..", "..ZzzzzzzZ..", "...ZZZZZZ..."}
-- TITANIO: corona de picos y visera roja
MX.CASCOS[19] = {"y..y.yy.y..y", "yy.yyyyyy.yy", ".yyYYYYYYyy.", ".KzzzzzzzzK.", ".KzrrrrrrzK.", ".KzzzzzzzzK.", ".KzzzzzzzzK.", ".KzzzzzzzzK.", ".KZZZZZZZZK.", "..KKKKKKKK.."}
MX.LEANS = {0, -1, -2, 1, 2}
MX.LEAN_IDX = {[-2] = 3, [-1] = 2, [0] = 1, [1] = 4, [2] = 5}
MX.KW, MX.KH = 30, 21     -- tamano de cada cuadro del kart
-- cuadro del kart segun inclinacion (-2..2) y fase de las llantas (0 o 1)
function MX.kf(lean, fase) return (MX.LEAN_IDX[lean] - 1) * 2 + fase + 1 end
-- en los menus el kart se mece de lado a lado (parece que gira)
MX.CICLO = {0, -1, -2, -1, 0, 1, 2, 1}
function MX.kartMenu(t) return MX.kf(MX.CICLO[math.floor(t * 5) % 8 + 1], math.floor(t * 10) % 2) end

-- arma los 10 cuadros (ImageData) del kart de un piloto, con la pintura del garaje si tiene
function MX.kartDatos(pi, pin)
    local pil = PILOTOS[pi]
    local x, X = pil.x, pil.X
    if pin and pin.x then x, X = pin.x, pin.X end
    local Z = pil.Z
    local pal = {x = x, X = X, z = pil.z, Z = Z,
        u = {Z[1] * 0.85 + 0.05, Z[2] * 0.85 + 0.05, Z[3] * 0.85 + 0.08}, U = {Z[1] * 0.5, Z[2] * 0.5, Z[3] * 0.55}}
    local mapa = {}
    local casco = MX.CASCOS[pi] or MX.CASCO_BASE
    for i = 1, 10 do mapa[i] = "......." .. casco[i] .. "......." end
    mapa[11] = MX.KART_HOMBROS
    for i, f in ipairs(MX.KART_CUERPO) do mapa[11 + i] = f end
    local K, k = PAL.K, PAL.k
    local res = {}
    for li, lean in ipairs(MX.LEANS) do
        local medio = lean >= 0 and math.floor(lean / 2) or -math.floor(-lean / 2)
        for fase = 0, 1 do
            local d = love.image.newImageData(MX.KW, MX.KH)
            for y = 1, #mapa do
                local f = mapa[y]
                local off = 2 + (y <= 11 and lean or (y <= 13 and medio or 0))
                for xx = 1, #f do
                    local ch = f:sub(xx, xx)
                    if ch ~= "." then
                        local c
                        if ch == "t" then c = ((y + fase) % 2 == 0) and K or k else c = pal[ch] or PAL[ch] end
                        if c then d:setPixel(xx - 1 + off, y - 1, c[1], c[2], c[3], 1) end
                    end
                end
            end
            res[(li - 1) * 2 + fase + 1] = d
        end
    end
    return res
end

-- MaximotOS: dibujos nuevos (con contorno y brillo). Reemplazan a los de MAPAS de arriba (antes eran planos).
MX.MAPAS_NUEVOS = {
    arbol = {
        ".....aaaaaa.....", "...aaelllvvaa...", "..aelllvvvvvVa..", ".aellvvvvvvvVVa.", ".alvvvvlvvvvvVa.",
        "aellvvvvvvvvvVVa", "alvvvvvvlvvvvVVa", "avvvvlvvvvvvVVVa", "avvvvvvvvvvVVVVa", ".aVvvvvvvvVVVVa.",
        "..aaVVVVVVVVaa..", "....aaaNnaaa....", "......dnNd......", "......dnNd......", "......dnNd......", ".....ddnNNd.....",
    },
    pino = {
        "......a......", ".....ava.....", "....aelva....", "...aevvvVa...", ".....avVa....",
        "....aevvVa...", "...aelvvvVa..", "..aevvvvvVVa.", "....aevvVa...", "...aelvvvVa..",
        "..aevvvvvvVa.", ".aevvlvvvvVVa", "aVVVVVVVVVVVa", ".aaaaaaaaaaa.", ".....dnNd....", ".....dnNd....", "....ddnNdd...",
    },
    palma = {
        "...aaa...aaa...", ".aavvla.alvvaa.", "av...avlva...va", "a...avvVvva...a", "...avvOnOvva...",
        "..av..dnd..va..", "......dnNd.....", "......dnNd.....", ".......dnNd....", ".......dnNd....",
        "......dnNd.....", "......dnNd.....", ".....dnNd......", ".....dnNd......", ".....dnNd......", "....ddnNNd.....",
    },
    cactus = {
        "......aa.....", ".....alva....", ".....alva....", ".aa..alva....", "alva.alva.aa.",
        "alva.alvaalva", "alvaaalvaalva", ".aavvalvvvaa.", "...aaalvva...", ".....alva....",
        ".....alva....", "....aalvaa...", "...SSSSSSS...",
    },
    roca = {"....qqqq....", "..qqGGggqq..", ".qGGggggKKq.", "qGgggggKgKKq", "qggggKggKKKq", "qgKgggKKKKKq", ".qqqqqqqqqq."},
    arbusto = {"...aaa.aaa...", "..aelvaavlva.", ".aelvvvvvvvVa", "aelvvvvlvvvVa", "avvvvvvvvvVVa", "aVvvvvvvvVVVa", ".aaaaaaaaaaa."},
    flecha = {
        ".qqqqqqqqqqqq.", "qwwwwwwwwwwwwq", "qwrrwwwrrwwwwq", "qwwrrwwwrrwwwq", "qwwwrrwwwrrwwq",
        "qwwrrwwwrrwwwq", "qwrrwwwrrwwwwq", "qwwwwwwwwwwwwq", ".qqqqqqqqqqqq.",
        "......gK......", "......gK......", "......gK......", ".....qgKq.....",
    },
    farol = {
        "..qqqq..", ".qffffq.", "qfwwwwfq", "qfwwwwfq", ".qffffq.", "..qGgq..", "...Gg...", "...Gg...",
        "...Gg...", "...Gg...", "...Gg...", "...Gg...", "...Gg...", "...Gg...", "..qGgq..", ".qqqqqq.",
    },
    cristal = {"....h....", "...hih...", "..hiich..", "..hicCh..", ".hiccCCh.", ".hicccCh.", ".hiccCCh.", "..hcCCh..", "..hcCh...", "...hh...."},
    nieve = {
        "...qqqqq...", "...qkkkq...", "...qkkkq...", ".qqqqqqqqq.", "...iwwwi...", "..iwkwkwi..", "..iwwowwi..",
        "...iwwwi...", "..rrrrrrr..", ".iwwwkwwwi.", "iwwwwwwwwwi", "iwwwwkwwwwi", "iwwwwwwwwwi", ".iiwwwwwii.", "...iiiii...",
    },
    caja = {
        ".qqqqqqqqqqq.", "qwwwwwwwwwGGq", "qwGGGGGGGGGgq", "qwGGGGGGGGGgq", "qwGGGGGGGGGgq", "qwGGGGGGGGGgq",
        "qwGGGGGGGGGgq", "qwGGGGGGGGGgq", "qwGGGGGGGGGgq", "qwGGGGGGGGGgq", "qwGGGGGGGGGgq", "qGggggggggggq", ".qqqqqqqqqqq.",
    },
    sombrilla = {
        "......qqq......", "....qrwwrrq....", "..qrrwwrrwwrq..", ".qrrwwrrwwrrwq.", "qrrwwrrwwrrwwrq",
        "qqqqqqqgqqqqqqq", ".......g.......", ".......g.......", ".......g.......", ".......g.......",
        ".......g.......", ".......g.......", ".......g.......", "......SgS......", ".....SSSSS.....",
    },
    hongo = {
        "....qqqqq....", "..qqrrwrrqq..", ".qrwwrrrrwrq.", "qrrwwrrrrrwrq", "qrrrrrwwrrrrq", "qRRRRRRRRRRRq",
        ".qqqfffffqqq.", "....qfffq....", "....qfffq....", "....qfffq....", "...qffffq....", "...qqqqqq....",
    },
    baston = {
        "..qqqq...", ".qrwwrq..", "qrq..qwq.", "qwq..qrq.", ".....qwq.", ".....qrq.", ".....qwq.", ".....qrq.",
        ".....qwq.", ".....qrq.", ".....qwq.", ".....qrq.", ".....qwq.", ".....qrq.", ".....qwq.", "....qqqqq",
    },
}
-- pedacitos generados (sombra, disco, aro, monedas, fuego)
function MX.crearPiezas()
    local function forma(w, h, fn)
        local d = love.image.newImageData(w, h)
        for y = 0, h - 1 do for x = 0, w - 1 do
            local a = fn(x + 0.5 - w / 2, y + 0.5 - h / 2, w / 2, h / 2)
            if a and a > 0 then d:setPixel(x, y, 1, 1, 1, math.min(1, a)) end
        end end
        return AT.poner(d)
    end
    S.sombra = forma(24, 6, function(x, y, rx, ry) return (x * x) / (rx * rx) + (y * y) / (ry * ry) <= 1 and 1 end)
    S.disco = forma(16, 16, function(x, y, rx) return x * x + y * y <= rx * rx and 1 end)
    S.aro = forma(9, 9, function(x, y, rx) local d = math.sqrt(x * x + y * y); return d <= rx and d >= rx - 1.3 and 1 end)
    S.brillo = forma(16, 16, function(x, y, rx) local d = math.sqrt(x * x + y * y) / rx; return d < 1 and (1 - d) * 0.9 end)
    -- monedas que giran: 4 cuadros
    S.moneda = {}
    for f, an in ipairs({7, 5, 3, 1.4}) do
        local d = love.image.newImageData(8, 8)
        for y = 0, 7 do for x = 0, 7 do
            local dx, dy = (x + 0.5 - 4) / (an / 2), (y + 0.5 - 4) / 3.6
            local r = dx * dx + dy * dy
            if r <= 1 then
                local c = r > 0.55 and {0.75, 0.45, 0.05} or ((dx < -0.1 and dy < 0) and {1, 1, 0.7} or {1, 0.82, 0.18})
                d:setPixel(x, y, c[1], c[2], c[3], 1)
            end
        end end
        S.moneda[f] = AT.poner(d)
    end
    S.fuego = {crearImagen({"oyyyo", ".ywy.", ".yyy.", ".oyo.", "..o..", "..o.."}),
        crearImagen({".oyo.", "oywyo", ".yyy.", ".oyo.", ".oo..", "..o.."})}
    -- cuadrito blanco de 3x3 (se usa el pixel del centro para dibujar rectangulos)
    local d = love.image.newImageData(3, 3)
    d:mapPixel(function() return 1, 1, 1, 1 end)
    local sp = AT.poner(d)
    QPX = lg.newQuad(sp.x + 1, sp.y + 1, 1, 1, AT.ancho, AT.alto)
    AT.qTmp = lg.newQuad(0, 0, 1, 1, AT.ancho, AT.alto)
end

local function cargarSprites()
    --[[ antes: kart chiquito de 3 cuadros, igual para todos
    for i, pil in ipairs(PILOTOS) do
        local ex = {x = pil.x, X = pil.X, z = pil.z, Z = pil.Z}
        S.kart[i] = {
            crearImagen(MAPA_KART, ex),
            crearImagen(inclinar(MAPA_KART, -1, 4), ex),
            crearImagen(inclinar(MAPA_KART, 1, 4), ex),
        }
    end
    ]]
    MX.crearPiezas()
    for i = 1, #PILOTOS do
        local t = {}
        for f, d in ipairs(MX.kartDatos(i)) do t[f] = AT.poner(d) end
        S.kart[i] = t
    end
    for k, v in pairs(MX.MAPAS_NUEVOS) do MAPAS[k] = v end
    local function deco(nombre, mapa, esc, extra)
        local img = crearImagen(mapa, extra)
        DECO[nombre] = {img = img, esc = esc, ancho = img:getWidth() * U * esc / 2 / ANCHO * 0.6}
    end
    deco("arbol", MAPAS.arbol, 5)
    -- MaximotOS: obstaculos chicos que salen en medio de la pista
    deco("cono", MAPAS.cono, 2.2)
    deco("cactusChico", MAPAS.cactus, 2.4)
    deco("rocaChica", MAPAS.roca, 2.4)
    deco("rocaLavaChica", MAPAS.roca, 2.4, {g = {0.35, 0.15, 0.12}, G = {1, 0.5, 0.15}, K = {0.2, 0.08, 0.06}})
    deco("munecoChico", MAPAS.nieve, 1.9)
    deco("cristalChico", MAPAS.cristal, 2.4)
    deco("pino", MAPAS.pino, 6)
    -- deco("pinoNieve", MAPAS.pino, 6, {v = PAL.w, l = PAL.G})
    -- deco("pinoNoche", MAPAS.pino, 6, {v = {0.1, 0.32, 0.25}, l = {0.2, 0.45, 0.35}, V = {0.04, 0.18, 0.14}})
    deco("pinoNieve", MAPAS.pino, 6, {v = PAL.w, l = PAL.G, e = PAL.w, V = PAL.i, a = {0.35, 0.45, 0.6}})
    deco("pinoNoche", MAPAS.pino, 6, {v = {0.1, 0.32, 0.25}, l = {0.2, 0.45, 0.35}, V = {0.04, 0.18, 0.14}, e = {0.3, 0.55, 0.45}, a = {0.02, 0.1, 0.08}})
    deco("palma", MAPAS.palma, 6)
    deco("cactus", MAPAS.cactus, 5)
    deco("roca", MAPAS.roca, 5)
    deco("rocaLava", MAPAS.roca, 5, {g = {0.25, 0.1, 0.1}, G = {1, 0.5, 0.1}, K = {0.12, 0.05, 0.05}, k = {0.06, 0.02, 0.02}})
    deco("arbusto", MAPAS.arbusto, 4)
    deco("flechaD", MAPAS.flecha, 3.5)
    deco("flechaI", espejo(MAPAS.flecha), 3.5)
    deco("farol", MAPAS.farol, 5)
    deco("cristal", MAPAS.cristal, 6)
    -- deco("cristalRosa", MAPAS.cristal, 6, {c = PAL.m, C = PAL.p})
    deco("cristalRosa", MAPAS.cristal, 6, {c = PAL.m, C = PAL.p, i = PAL.j, h = {0.3, 0.06, 0.3}})
    deco("nieve", MAPAS.nieve, 4)
    -- MaximotOS: decoracion nueva de algunos paisajes
    deco("sombrilla", MAPAS.sombrilla, 5)
    deco("hongo", MAPAS.hongo, 3.5, {r = {0.85, 0.2, 0.75}, R = {0.5, 0.1, 0.45}, f = {0.9, 1, 0.8}})
    deco("baston", MAPAS.baston, 5)
    -- edificios de la ciudad: ventanas al azar
    local r = love.math.newRandomGenerator(7)
    for v = 1, 3 do
        local an, al = 12 + v * 2, 26 + v * 8
        local m = {}
        for y = 1, al do
            local f = {}
            for x = 1, an do
                local borde = x == 1 or x == an or y == 1
                if borde then f[x] = "P"
                elseif y % 3 == 0 and x % 3 ~= 1 and r:random() < 0.6 then f[x] = (r:random() < 0.5) and "y" or "c"
                else f[x] = "k" end
            end
            m[y] = table.concat(f)
        end
        deco("edificio" .. v, m, 7)
    end
    S.caja = crearImagen(MAPAS.caja)
    S.aceite = crearImagen(MAPAS.aceite)
    S.plasma = crearImagen(MAPAS.plasma)
    for nombre, mapa in pairs(MAPAS_ICONO) do S.icono[nombre] = crearImagen(mapa) end
    -- MaximotOS: cosas nuevas de las pistas (obstaculos que se mueven, vallas, decoracion de los temas nuevos)
    S.chicle = crearImagen(MAPAS.chicle)
    S.globo = crearImagen(MAPAS.globo)
    deco("pelota", MAPAS.pelota, 2.6)
    deco("fantasma", MAPAS.fantasma, 2.6, {w = {0.8, 1, 0.95}})
    deco("robot", MAPAS.robot, 2.6)
    deco("tronco", MAPAS.tronco, 2.8)
    deco("medusa", MAPAS.medusa, 2.6)
    deco("barrera", MAPAS.barrera, 2.2)
    DECO.barrera.rebote = true
    deco("maquina", MAPAS.maquina, 6)
    deco("nubecita", MAPAS.nubecita, 6)
    deco("grada", MAPAS.grada, 7)
    deco("alga", MAPAS.alga, 6)
    -- deco("coral", MAPAS.arbusto, 4, {v = PAL.m, l = PAL.y, V = PAL.p})
    -- deco("arbolSelva", MAPAS.arbol, 6, {v = {0.1, 0.5, 0.15}, l = {0.3, 0.75, 0.2}, V = {0.04, 0.28, 0.08}})
    deco("coral", MAPAS.arbusto, 4, {v = PAL.m, l = PAL.y, V = PAL.p, e = PAL.j, a = PAL.P})
    deco("arbolSelva", MAPAS.arbol, 6, {v = {0.1, 0.5, 0.15}, l = {0.3, 0.75, 0.2}, V = {0.04, 0.28, 0.08}, e = {0.55, 0.9, 0.35}})
    -- MaximotOS (contenido nuevo): objetos nuevos, peligros y decoracion de la COPA LEYENDA
    S.bolaHielo = crearImagen(MAPAS.bolaHielo)
    S.bombaPista = crearImagen(MAPAS.bombaPista)
    S.bombaRoja = crearImagen(MAPAS.bombaPista, {k = {0.85, 0.15, 0.12}, w = {1, 0.8, 0.6}})
    S.tornadoPista = crearImagen(MAPAS.tornadoPista)
    S.geiserChorro = crearImagen(MAPAS.geiserChorro)
    deco("rodante", MAPAS.rodante, 3.4, {g = {0.62, 0.5, 0.35}, G = {0.82, 0.7, 0.5}, K = {0.4, 0.3, 0.2}})
    deco("geiser", MAPAS.geiserBase, 2.6)
    deco("murcielago", MAPAS.murcielago, 2.4)
    deco("trompo", MAPAS.trompo, 2.8)
    deco("pilar", MAPAS.pilar, 6, {s = {0.9, 0.82, 0.55}, S = {0.7, 0.6, 0.38}})
    deco("antorcha", MAPAS.antorcha, 4.5)
    deco("torre", MAPAS.torre, 7, {g = {0.38, 0.35, 0.45}, G = {0.5, 0.47, 0.58}, K = {0.16, 0.14, 0.2}})
    deco("antena", MAPAS.antena, 5)
    deco("bloques", MAPAS.bloques, 5)
    deco("osito", MAPAS.osito, 4.5)
    deco("rocaLuna", MAPAS.roca, 5, {g = {0.6, 0.6, 0.66}, G = {0.82, 0.82, 0.88}, K = {0.36, 0.36, 0.42}, k = {0.2, 0.2, 0.25}})
    deco("rocaLunaChica", MAPAS.roca, 2.4, {g = {0.6, 0.6, 0.66}, G = {0.82, 0.82, 0.88}, K = {0.36, 0.36, 0.42}, k = {0.2, 0.2, 0.25}})
end

--[[ antes: cada pintura creaba 3 imagenes nuevas y se guardaban para siempre
MX.cacheKart = {}
function MX.spritesKart(pi, k)
    local pin = MX.PINTURAS[k or 1]
    if not pin or not pin.x then return S.kart[pi] end
    local clave = pi .. ":" .. k
    if MX.cacheKart[clave] then return MX.cacheKart[clave] end
    local pil = PILOTOS[pi]
    local ex = {x = pin.x, X = pin.X, z = pil.z, Z = pil.Z}
    local t = {crearImagen(MAPA_KART, ex), crearImagen(inclinar(MAPA_KART, -1, 4), ex), crearImagen(inclinar(MAPA_KART, 1, 4), ex)}
    MX.cacheKart[clave] = t
    return t
end
]]
-- MaximotOS: sprites del kart con otra pintura (se hacen solo cuando se necesitan). Van en "lugares" fijos
-- de la parte de abajo del atlas; si se llenan se reusa el que hace mas tiempo no se ve.
MX.cacheKart, MX.usoKart = {}, 0
function MX.spritesKart(pi, k)
    local pin = MX.PINTURAS[k or 1]
    if not pin or not pin.x then return S.kart[pi] end
    local clave = pi * 100 + k
    MX.usoKart = MX.usoKart + 1
    local e = MX.cacheKart[clave]
    if e then e.uso = MX.usoKart; return e.spr end
    -- buscar un lugar libre (o el que menos se ha usado, pero nunca el de tu kart en la carrera)
    local bw, bh = (MX.KW + 1) * 5, (MX.KH + 1) * 2
    local porFila = math.floor((AT.ancho - 1) / bw)
    local total = porFila * math.floor((AT.alto - AT.dinY) / bh)
    local slot
    if #AT.slots < total then slot = #AT.slots + 1
    else
        local peor
        for s, c in ipairs(AT.slots) do
            local en = MX.cacheKart[c]
            local protegido = en and G.jugador and G.jugador.spr == en.spr
            if not protegido and (not peor or (en and en.uso or 0) < peor) then peor, slot = (en and en.uso or 0), s end
        end
        MX.cacheKart[AT.slots[slot]] = nil
    end
    AT.slots[slot] = clave
    local sx = 1 + ((slot - 1) % porFila) * bw
    local sy = AT.dinY + math.floor((slot - 1) / porFila) * bh
    local spr = {}
    for f, d in ipairs(MX.kartDatos(pi, pin)) do
        local fx, fy = sx + ((f - 1) % 5) * (MX.KW + 1), sy + math.floor((f - 1) / 5) * (MX.KH + 1)
        AT.pegarEn(d, fx, fy)
        spr[f] = AT.sprite(fx, fy, MX.KW, MX.KH)
    end
    MX.cacheKart[clave] = {spr = spr, uso = MX.usoKart}
    return spr
end

-- ------------------------------------------------------------------ temas y pistas
local TEMAS = {
    pradera = {cielo = {{0.3, 0.55, 1}, {0.68, 0.86, 1}}, pasto = {{0.32, 0.7, 0.28}, {0.27, 0.62, 0.24}},
        borde = {{0.95, 0.95, 0.95}, {0.88, 0.18, 0.18}}, ruta = {{0.42, 0.42, 0.47}, {0.4, 0.4, 0.45}},
        linea = {1, 1, 1}, niebla = {0.68, 0.86, 1}, monte1 = {0.3, 0.55, 0.36}, monte2 = {0.5, 0.68, 0.62},
        sol = {1, 0.96, 0.7}, deco = {"arbol", "arbol", "arbusto", "roca", "pino"}, dens = 0.45, lineas = true},
    desierto = {cielo = {{0.95, 0.55, 0.3}, {1, 0.86, 0.55}}, pasto = {{0.92, 0.76, 0.45}, {0.86, 0.69, 0.4}},
        borde = {{0.95, 0.95, 0.95}, {0.85, 0.45, 0.15}}, ruta = {{0.5, 0.44, 0.4}, {0.47, 0.41, 0.37}},
        linea = {1, 0.9, 0.6}, niebla = {1, 0.86, 0.6}, monte1 = {0.75, 0.42, 0.25}, monte2 = {0.88, 0.6, 0.4},
        sol = {1, 1, 0.8}, deco = {"cactus", "cactus", "roca", "roca"}, dens = 0.3, lineas = true},
    playa = {cielo = {{0.98, 0.45, 0.55}, {1, 0.8, 0.55}}, pasto = {{0.96, 0.88, 0.62}, {0.92, 0.83, 0.57}},
        borde = {{1, 1, 1}, {0.2, 0.72, 0.85}}, ruta = {{0.5, 0.5, 0.56}, {0.47, 0.47, 0.53}},
        linea = {1, 1, 1}, niebla = {1, 0.8, 0.62}, monte1 = {0.15, 0.6, 0.75}, monte2 = {0.45, 0.75, 0.85},
        sol = {1, 0.9, 0.5}, solY = 62, solR = 16, deco = {"palma", "palma", "arbusto"}, dens = 0.35, lineas = true},
    bosque = {cielo = {{0.03, 0.04, 0.12}, {0.12, 0.15, 0.32}}, pasto = {{0.08, 0.28, 0.18}, {0.06, 0.24, 0.15}},
        borde = {{0.8, 0.85, 1}, {0.35, 0.3, 0.7}}, ruta = {{0.22, 0.22, 0.3}, {0.2, 0.2, 0.28}},
        linea = {0.85, 0.9, 1}, niebla = {0.1, 0.13, 0.28}, monte1 = {0.05, 0.15, 0.14}, monte2 = {0.1, 0.18, 0.3},
        sol = {0.95, 0.95, 1}, solY = 22, solR = 9, estrellas = true, deco = {"pinoNoche", "pinoNoche", "pinoNoche", "roca"},
        dens = 0.6, lineas = true, clima = "luciernagas"},
    volcan = {cielo = {{0.25, 0.05, 0.08}, {0.85, 0.3, 0.15}}, pasto = {{0.22, 0.1, 0.1}, {0.3, 0.12, 0.1}},
        borde = {{1, 0.75, 0.2}, {0.15, 0.1, 0.1}}, ruta = {{0.32, 0.28, 0.3}, {0.29, 0.25, 0.27}},
        linea = {1, 0.6, 0.2}, niebla = {0.6, 0.2, 0.12}, monte1 = {0.18, 0.06, 0.06}, monte2 = {0.4, 0.12, 0.1},
        deco = {"rocaLava", "rocaLava", "roca"}, dens = 0.35, lineas = false, lava = true, clima = "brasas"},
    nieve = {cielo = {{0.55, 0.75, 1}, {0.88, 0.95, 1}}, pasto = {{0.95, 0.97, 1}, {0.86, 0.9, 0.97}},
        borde = {{0.95, 0.2, 0.25}, {1, 1, 1}}, ruta = {{0.45, 0.5, 0.6}, {0.42, 0.47, 0.57}},
        linea = {1, 1, 1}, niebla = {0.88, 0.94, 1}, monte1 = {0.7, 0.8, 0.95}, monte2 = {0.82, 0.88, 1},
        sol = {1, 1, 0.9}, deco = {"pinoNieve", "pinoNieve", "pinoNieve", "nieve", "roca"}, dens = 0.45, lineas = true, clima = "nieve"},
    ciudad = {cielo = {{0.08, 0.02, 0.18}, {0.42, 0.1, 0.45}}, pasto = {{0.12, 0.08, 0.2}, {0.15, 0.1, 0.25}},
        borde = {{0.2, 1, 0.9}, {1, 0.3, 0.8}}, ruta = {{0.16, 0.16, 0.22}, {0.14, 0.14, 0.2}},
        linea = {1, 0.9, 0.3}, niebla = {0.3, 0.1, 0.35}, monte1 = {0.1, 0.05, 0.18}, monte2 = {0.22, 0.08, 0.32},
        estrellas = true, deco = {"edificio1", "edificio2", "edificio3"}, dens = 0.5, postes = "farol", lineas = true, lejos = true},
    orbita = {cielo = {{0, 0, 0.04}, {0.12, 0.04, 0.25}}, pasto = {{0.05, 0.03, 0.12}, {0.07, 0.04, 0.16}},
        borde = {{0.35, 0.9, 1}, {1, 0.47, 0.76}}, ruta = {{0.3, 0.16, 0.5}, {0.26, 0.13, 0.45}},
        linea = {0.6, 1, 1}, niebla = {0.08, 0.04, 0.2}, monte2 = {0.2, 0.1, 0.4},
        sol = {0.6, 0.4, 1}, solY = 30, solR = 20, estrellas = true, deco = {"cristal", "cristalRosa"}, dens = 0.3, lineas = true},
    -- MaximotOS: temas nuevos para la COPA ESTELAR
    atardecer = {cielo = {{0.45, 0.2, 0.55}, {1, 0.55, 0.3}}, pasto = {{0.45, 0.55, 0.2}, {0.4, 0.5, 0.18}},
        borde = {{1, 0.9, 0.3}, {0.6, 0.25, 0.5}}, ruta = {{0.4, 0.36, 0.42}, {0.37, 0.33, 0.39}},
        linea = {1, 0.85, 0.5}, niebla = {1, 0.6, 0.4}, monte1 = {0.35, 0.2, 0.35}, monte2 = {0.6, 0.35, 0.45},
        sol = {1, 0.7, 0.3}, solY = 70, solR = 22, deco = {"palma", "arbol", "arbusto", "palma"}, dens = 0.4, lineas = true, clima = "hojas"},
    tormenta = {cielo = {{0.12, 0.13, 0.2}, {0.3, 0.32, 0.42}}, pasto = {{0.18, 0.35, 0.22}, {0.15, 0.3, 0.19}},
        borde = {{1, 0.85, 0.2}, {0.15, 0.15, 0.2}}, ruta = {{0.26, 0.27, 0.32}, {0.24, 0.25, 0.3}},
        linea = {1, 0.9, 0.4}, niebla = {0.3, 0.32, 0.4}, monte1 = {0.12, 0.2, 0.16}, monte2 = {0.22, 0.25, 0.32},
        deco = {"pino", "pino", "roca", "arbol"}, dens = 0.5, lineas = true, clima = "lluvia", rayos = true},
    caramelo = {cielo = {{1, 0.6, 0.85}, {1, 0.9, 0.95}}, pasto = {{0.6, 0.95, 0.8}, {0.52, 0.9, 0.74}},
        borde = {{1, 1, 1}, {1, 0.35, 0.6}}, ruta = {{0.75, 0.5, 0.75}, {0.7, 0.46, 0.7}},
        linea = {1, 1, 1}, niebla = {1, 0.85, 0.95}, monte1 = {0.95, 0.55, 0.75}, monte2 = {0.75, 0.6, 1},
        sol = {1, 1, 0.85}, deco = {"cristalRosa", "arbusto", "cristal", "cristalRosa"}, dens = 0.45, lineas = true, clima = "confeti"},
    arcoiris = {cielo = {{0, 0, 0.03}, {0.05, 0.02, 0.15}}, pasto = {{0.02, 0.02, 0.08}, {0.03, 0.02, 0.1}},
        borde = {{1, 0.3, 0.3}, {0.3, 0.6, 1}}, ruta = {{0.85, 0.85, 0.95}, {0.75, 0.75, 0.9}},
        linea = {1, 0.4, 0.8}, niebla = {0.05, 0.02, 0.15}, monte2 = {0.15, 0.05, 0.3},
        sol = {1, 0.8, 0.4}, solY = 26, solR = 14, estrellas = true, deco = {"cristal", "cristalRosa"}, dens = 0.25, lineas = true,
        clima = "cometas", bordeArcoiris = true},
}

-- MaximotOS (idea de Maximo): obstaculo de cada paisaje (cactus en el desierto, conos en la ciudad...)
local OBST_TEMA = {pradera = "rocaChica", desierto = "cactusChico", playa = "rocaChica", bosque = "rocaChica",
    volcan = "rocaLavaChica", nieve = "munecoChico", ciudad = "cono", orbita = "cristalChico",
    atardecer = "cactusChico", tormenta = "rocaChica", caramelo = "cono", arcoiris = "cristalChico"}
for k, v in pairs(OBST_TEMA) do if TEMAS[k] then TEMAS[k].obst = v end end

-- MaximotOS: temas nuevos (COPA AVENTURA y COPA MISTERIO). movil = obstaculo que se mueve de lado a lado,
-- noche = solo ves lo que alumbran tus faros, nieblaK = niebla mas espesa.
TEMAS.selva = {cielo = {{0.2, 0.45, 0.35}, {0.55, 0.8, 0.6}}, pasto = {{0.15, 0.45, 0.15}, {0.12, 0.4, 0.13}},
    borde = {{0.95, 0.85, 0.3}, {0.4, 0.25, 0.1}}, ruta = {{0.45, 0.36, 0.26}, {0.42, 0.33, 0.24}},
    linea = {0.95, 0.9, 0.6}, niebla = {0.5, 0.7, 0.55}, monte1 = {0.1, 0.35, 0.15}, monte2 = {0.25, 0.5, 0.35},
    sol = {1, 1, 0.8}, deco = {"arbolSelva", "palma", "arbusto", "arbolSelva"}, dens = 0.7, lineas = false, clima = "hojas",
    obst = "rocaChica", movil = "tronco"}
TEMAS.barranco = {cielo = {{0.9, 0.5, 0.3}, {1, 0.8, 0.55}}, pasto = {{0.7, 0.32, 0.18}, {0.64, 0.28, 0.15}},
    borde = {{1, 1, 1}, {0.7, 0.2, 0.1}}, ruta = {{0.48, 0.38, 0.34}, {0.45, 0.35, 0.31}},
    linea = {1, 0.9, 0.7}, niebla = {1, 0.75, 0.55}, monte1 = {0.55, 0.2, 0.1}, monte2 = {0.75, 0.4, 0.25},
    sol = {1, 1, 0.8}, deco = {"roca", "cactus", "roca"}, dens = 0.35, lineas = true, obst = "cactusChico", movil = "pelota"}
TEMAS.cueva = {cielo = {{0.05, 0.1, 0.2}, {0.15, 0.3, 0.45}}, pasto = {{0.6, 0.75, 0.9}, {0.55, 0.7, 0.86}},
    borde = {{0.3, 0.9, 1}, {1, 1, 1}}, ruta = {{0.5, 0.6, 0.72}, {0.47, 0.57, 0.69}},
    linea = {1, 1, 1}, niebla = {0.2, 0.35, 0.5}, nieblaK = 1.7, monte1 = {0.12, 0.22, 0.35}, monte2 = {0.2, 0.32, 0.48},
    estrellas = true, deco = {"cristal", "cristal", "pinoNieve", "nieve"}, dens = 0.45, lineas = true, clima = "nieve",
    obst = "munecoChico", movil = "pelota"}
TEMAS.fabrica = {cielo = {{0.25, 0.22, 0.22}, {0.55, 0.45, 0.35}}, pasto = {{0.3, 0.3, 0.32}, {0.27, 0.27, 0.29}},
    borde = {{1, 0.8, 0.1}, {0.1, 0.1, 0.1}}, ruta = {{0.36, 0.36, 0.4}, {0.33, 0.33, 0.37}},
    linea = {1, 0.8, 0.1}, niebla = {0.45, 0.4, 0.35}, monte1 = {0.2, 0.18, 0.18}, monte2 = {0.35, 0.3, 0.28},
    deco = {"maquina", "maquina", "edificio1"}, dens = 0.45, postes = "farol", lineas = true, clima = "brasas", lejos = true,
    obst = "cono", movil = "robot"}
TEMAS.pantano = {cielo = {{0.02, 0.05, 0.05}, {0.1, 0.2, 0.15}}, pasto = {{0.1, 0.2, 0.12}, {0.08, 0.17, 0.1}},
    borde = {{0.6, 1, 0.6}, {0.2, 0.3, 0.2}}, ruta = {{0.27, 0.27, 0.22}, {0.25, 0.25, 0.2}},
    linea = {0.7, 1, 0.7}, niebla = {0.12, 0.22, 0.16}, nieblaK = 1.4, monte1 = {0.05, 0.12, 0.08}, monte2 = {0.08, 0.16, 0.14},
    sol = {0.9, 1, 0.85}, solY = 20, solR = 8, estrellas = true, deco = {"pinoNoche", "arbusto", "pinoNoche", "roca"}, dens = 0.55,
    lineas = true, clima = "luciernagas", noche = true, obst = "rocaChica", movil = "fantasma"}
TEMAS.nubes = {cielo = {{0.4, 0.6, 1}, {0.9, 0.95, 1}}, pasto = {{0.95, 0.95, 1}, {0.88, 0.9, 0.98}},
    borde = {{1, 0.85, 0.3}, {1, 0.55, 0.75}}, ruta = {{0.65, 0.6, 0.85}, {0.6, 0.55, 0.8}},
    linea = {1, 1, 1}, niebla = {0.85, 0.92, 1}, monte1 = {0.85, 0.9, 1}, monte2 = {0.95, 0.97, 1},
    sol = {1, 1, 0.85}, deco = {"nubecita", "nubecita", "cristal"}, dens = 0.5, lineas = true, obst = "cristalChico", movil = "pelota"}
TEMAS.mar = {cielo = {{0.0, 0.15, 0.35}, {0.1, 0.45, 0.65}}, pasto = {{0.85, 0.78, 0.55}, {0.8, 0.72, 0.5}},
    borde = {{0.2, 0.9, 0.9}, {1, 1, 1}}, ruta = {{0.3, 0.4, 0.55}, {0.28, 0.38, 0.52}},
    linea = {0.8, 1, 1}, niebla = {0.08, 0.35, 0.55}, nieblaK = 1.4, monte1 = {0.05, 0.3, 0.4}, monte2 = {0.1, 0.4, 0.55},
    deco = {"alga", "alga", "coral", "roca"}, dens = 0.55, lineas = true, clima = "burbujas", obst = "rocaChica", movil = "medusa"}
TEMAS.estadio = {cielo = {{0.05, 0.05, 0.2}, {0.2, 0.15, 0.4}}, pasto = {{0.2, 0.6, 0.25}, {0.17, 0.55, 0.22}},
    borde = {{1, 1, 1}, {0.2, 0.4, 1}}, ruta = {{0.4, 0.38, 0.42}, {0.37, 0.35, 0.39}},
    linea = {1, 1, 1}, niebla = {0.15, 0.12, 0.3}, monte2 = {0.12, 0.1, 0.25}, estrellas = true,
    deco = {"grada", "grada", "grada"}, dens = 0.6, lejos = true, postes = "farol", lineas = true, clima = "confeti",
    obst = "cono", movil = "pelota"}
-- MaximotOS: algunos temas viejos tambien tienen obstaculos que se mueven y noche
TEMAS.playa.movil = "pelota"; TEMAS.caramelo.movil = "pelota"; TEMAS.volcan.movil = "rocaLavaChica"
TEMAS.bosque.noche = true
-- MaximotOS (sprites nuevos): sombrillas en la playa, hongos en el bosque y bastones en el pais de dulce
-- (antes: {"palma", "palma", "arbusto"}, {"pinoNoche" x3, "roca"} y {"cristalRosa", "arbusto", "cristal", "cristalRosa"})
TEMAS.playa.deco = {"palma", "palma", "arbusto", "sombrilla"}
TEMAS.bosque.deco = {"pinoNoche", "pinoNoche", "pinoNoche", "roca", "hongo"}
TEMAS.caramelo.deco = {"cristalRosa", "baston", "cristal", "cristalRosa", "baston"}
-- MaximotOS (contenido nuevo): paisajes de la COPA LEYENDA. lunar = saltas mucho mas alto (poca gravedad)
TEMAS.templo = {cielo = {{0.95, 0.6, 0.25}, {1, 0.88, 0.55}}, pasto = {{0.3, 0.55, 0.2}, {0.26, 0.5, 0.17}},
    borde = {{1, 0.85, 0.2}, {0.55, 0.35, 0.1}}, ruta = {{0.62, 0.55, 0.4}, {0.58, 0.51, 0.37}},
    linea = {1, 0.95, 0.6}, niebla = {0.95, 0.8, 0.5}, monte1 = {0.35, 0.45, 0.2}, monte2 = {0.55, 0.5, 0.3},
    sol = {1, 1, 0.8}, deco = {"pilar", "arbolSelva", "pilar", "arbusto", "antorcha"}, dens = 0.55, lineas = false, clima = "hojas",
    obst = "rocaChica", movil = "rodante"}
TEMAS.luna = {cielo = {{0, 0, 0.02}, {0.06, 0.05, 0.14}}, pasto = {{0.55, 0.55, 0.6}, {0.5, 0.5, 0.55}},
    borde = {{1, 1, 1}, {0.3, 0.6, 1}}, ruta = {{0.32, 0.32, 0.38}, {0.3, 0.3, 0.36}},
    linea = {0.6, 0.9, 1}, niebla = {0.1, 0.1, 0.18}, monte1 = {0.42, 0.42, 0.5}, monte2 = {0.28, 0.28, 0.36},
    sol = {0.35, 0.65, 1}, solY = 30, solR = 18, estrellas = true, deco = {"rocaLuna", "rocaLuna", "antena", "cristal"}, dens = 0.3,
    lineas = true, clima = "cometas", obst = "rocaLunaChica", movil = "geiser", lunar = true}
TEMAS.castillo = {cielo = {{0.05, 0.02, 0.1}, {0.28, 0.1, 0.32}}, pasto = {{0.16, 0.13, 0.2}, {0.13, 0.11, 0.17}},
    borde = {{0.7, 0.3, 1}, {0.2, 0.2, 0.25}}, ruta = {{0.34, 0.32, 0.37}, {0.31, 0.29, 0.34}},
    linea = {0.8, 0.6, 1}, niebla = {0.16, 0.08, 0.22}, nieblaK = 1.3, monte1 = {0.08, 0.05, 0.12}, monte2 = {0.16, 0.08, 0.24},
    sol = {1, 1, 0.85}, solY = 22, solR = 10, estrellas = true, deco = {"torre", "pinoNoche", "antorcha", "torre"}, dens = 0.5,
    lineas = true, clima = "brasas", noche = true, obst = "rocaChica", movil = "murcielago"}
TEMAS.juguetes = {cielo = {{0.35, 0.7, 1}, {0.78, 0.93, 1}}, pasto = {{0.45, 0.82, 0.95}, {0.4, 0.75, 0.9}},
    borde = {{1, 0.3, 0.3}, {1, 0.95, 0.3}}, ruta = {{0.5, 0.42, 0.65}, {0.47, 0.39, 0.62}},
    linea = {1, 1, 0.4}, niebla = {0.82, 0.93, 1}, monte1 = {1, 0.55, 0.65}, monte2 = {0.62, 0.72, 1},
    sol = {1, 1, 0.75}, deco = {"bloques", "bloques", "osito", "baston"}, dens = 0.5, lineas = true, clima = "confeti",
    obst = "cono", movil = "trompo"}
-- (4.0) paisajes de la COPA DOOMSDAY (planetas = se ven los dos planetas a punto de chocar en el cielo)
TEMAS.planetaRoto = {cielo = {{0.08, 0.01, 0.12}, {0.6, 0.16, 0.22}}, pasto = {{0.34, 0.16, 0.2}, {0.3, 0.13, 0.17}},
    borde = {{1, 0.55, 0.15}, {0.3, 0.08, 0.3}}, ruta = {{0.36, 0.28, 0.36}, {0.33, 0.25, 0.33}},
    linea = {1, 0.75, 0.3}, niebla = {0.42, 0.12, 0.2}, monte1 = {0.2, 0.06, 0.12}, monte2 = {0.38, 0.12, 0.2},
    estrellas = true, deco = {"rocaLava", "cristalRosa", "roca", "rocaLava"}, dens = 0.4, lineas = true, clima = "brasas",
    obst = "rocaLavaChica", movil = "rodante", planetas = true}
TEMAS.minaDoomsita = {cielo = {{0.05, 0, 0.1}, {0.32, 0.08, 0.4}}, pasto = {{0.24, 0.12, 0.32}, {0.2, 0.1, 0.28}},
    borde = {{1, 0.3, 0.6}, {0.55, 0.2, 0.9}}, ruta = {{0.3, 0.26, 0.38}, {0.27, 0.23, 0.35}},
    linea = {1, 0.5, 0.8}, niebla = {0.2, 0.06, 0.28}, nieblaK = 1.3, monte1 = {0.14, 0.05, 0.2}, monte2 = {0.28, 0.1, 0.36},
    estrellas = true, deco = {"cristalRosa", "cristal", "cristalRosa", "antorcha"}, dens = 0.6, lineas = false, clima = "cometas",
    obst = "cristalChico", movil = "murcielago", planetas = true}
TEMAS.ciudadRota = {cielo = {{0.14, 0.05, 0.06}, {0.95, 0.42, 0.16}}, pasto = {{0.26, 0.22, 0.24}, {0.23, 0.19, 0.21}},
    borde = {{1, 0.85, 0.2}, {0.12, 0.1, 0.12}}, ruta = {{0.28, 0.27, 0.3}, {0.25, 0.24, 0.27}},
    linea = {1, 0.85, 0.3}, niebla = {0.6, 0.28, 0.16}, monte1 = {0.18, 0.08, 0.08}, monte2 = {0.42, 0.16, 0.1},
    deco = {"edificio1", "edificio2", "rocaLava", "edificio3"}, dens = 0.5, lineas = true, lejos = true, clima = "brasas",
    obst = "cono", movil = "robot", planetas = true}
TEMAS.trono = {cielo = {{0.01, 0.02, 0.12}, {0.14, 0.2, 0.55}}, pasto = {{0.1, 0.13, 0.28}, {0.08, 0.11, 0.24}},
    borde = {{0.8, 0.85, 1}, {0.12, 0.28, 0.9}}, ruta = {{0.3, 0.32, 0.42}, {0.27, 0.29, 0.39}},
    linea = {1, 0.3, 0.2}, niebla = {0.08, 0.1, 0.32}, monte1 = {0.05, 0.07, 0.2}, monte2 = {0.1, 0.14, 0.36},
    estrellas = true, deco = {"torre", "antorcha", "cristal", "torre"}, dens = 0.5, lineas = true, clima = "cometas",
    obst = "rocaLunaChica", movil = "geiser", planetas = true}

local PISTAS_DEF = {
    {nombre = "VALLE VERDE", tema = "pradera", musica = 1, tramos = {
        {80, 0, 0}, {100, 2, 10}, {60, 0, 0}, {120, 3, -10}, {80, 0, 20}, {100, 2, -20}, {60, 0, 0}, {120, -2, 0},
        {80, 0, 10}, {140, 3, -10}, {80, 0, 0}, {100, 4, 0}, {60, 0, 15}, {100, -3, -15}, {80, 0, 0}, {120, 2, 0}}},
    {nombre = "DUNAS DORADAS", tema = "desierto", musica = 2, tramos = {
        {140, 0, 25}, {100, 0, -25}, {120, 3, 0}, {100, 0, 30}, {80, 0, -30}, {140, -2, 0}, {100, 4, 10},
        {120, 0, -10}, {100, 3, 0}, {80, 0, 20}, {80, 0, -20}, {140, 2, 0}, {100, -3, 0}, {100, 5, 0}}},
    {nombre = "PLAYA COCOTERA", tema = "playa", musica = 3, tramos = {
        {60, 0, 0}, {100, 3, 0}, {100, -3, 0}, {80, 0, 5}, {120, 4, -5}, {60, 0, 0}, {100, -2, 0}, {100, 3, 0},
        {80, 0, 0}, {100, 5, 0}, {60, 0, 0}, {120, -4, 0}, {100, 3, 0}, {80, 0, 10}, {80, 0, -10}, {120, 2, 0}}},
    {nombre = "BOSQUE DE LA LUNA", tema = "bosque", musica = 4, tramos = {
        {80, 0, 20}, {100, 4, 0}, {80, 0, -30}, {100, -4, 10}, {80, 0, 0}, {120, 5, 20}, {60, 0, -20}, {100, -3, 0},
        {100, 4, -10}, {80, 0, 30}, {80, 0, -30}, {120, 5, 0}, {80, -2, 0}, {100, 3, 10}, {100, 0, -10}}},
    {nombre = "MONTE FUEGO", tema = "volcan", musica = 2, tramos = {
        {100, 0, 40}, {80, 5, 0}, {80, 0, -40}, {100, -5, 0}, {60, 0, 0}, {120, 6, 20}, {80, 0, -20}, {100, -4, 0},
        {100, 5, 30}, {80, 0, -30}, {100, -3, 0}, {120, 6, 0}, {80, 0, 0}, {120, 4, 0}}},
    {nombre = "CUMBRE HELADA", tema = "nieve", musica = 3, tramos = {
        {100, 0, 30}, {120, 3, 0}, {100, 0, -30}, {80, -4, 0}, {100, 4, 10}, {80, 0, -10}, {120, -3, 20},
        {100, 5, -20}, {80, 0, 0}, {120, 3, 0}, {100, -5, 0}, {80, 0, 0}, {140, 4, 0}, {100, 2, 0}}},
    {nombre = "AVENIDA NEON", tema = "ciudad", musica = 4, tramos = {
        {120, 0, 0}, {60, 7, 0}, {120, 0, 0}, {60, 7, 0}, {80, 0, 10}, {60, -6, 0}, {80, 0, -10}, {60, 7, 0},
        {140, 0, 0}, {60, 7, 0}, {100, 0, 0}, {60, -6, 0}, {60, 0, 0}, {60, 6, 0}, {120, 0, 0}, {60, 7, 0}}},
    {nombre = "ANILLO ORBITAL", tema = "orbita", musica = 1, tramos = {
        {100, 0, 50}, {100, 4, -50}, {80, -4, 0}, {120, 5, 40}, {80, 0, -40}, {100, -5, 20}, {100, 5, -20},
        {80, 0, 0}, {140, 6, 30}, {100, 0, -30}, {80, -3, 0}, {120, 5, 0}, {100, -4, 10}, {100, 4, -10}}},
    -- MaximotOS: COPA ESTELAR, 4 pistas nuevas
    {nombre = "BAHIA DEL SOL", tema = "atardecer", musica = 5, tramos = {
        {100, 0, 10}, {120, 3, 0}, {80, -2, -10}, {100, 0, 20}, {60, 5, 0}, {60, -3, 0}, {120, 0, -20}, {100, 4, 15},
        {80, 0, -15}, {100, -2, 0}, {80, 2, 10}, {120, -1, -10}, {100, 0, 0}, {100, 3, 0}}},
    {nombre = "RUTA DEL TRUENO", tema = "tormenta", musica = 6, tramos = {
        {80, 0, 30}, {80, -3, 0}, {80, 5, -30}, {100, 0, 0}, {60, -3, 20}, {60, 6, -20}, {120, 0, 0}, {80, 4, 25},
        {80, -2, -25}, {100, 0, 0}, {60, 6, 0}, {60, -3, 0}, {120, 3, 15}, {100, 0, -15}}},
    {nombre = "PAIS DE DULCE", tema = "caramelo", musica = 3, tramos = {
        {60, 0, 0}, {80, 4, 20}, {80, -2, -20}, {80, 4, 20}, {80, -2, -20}, {100, 0, 0}, {120, 6, 0}, {60, 0, 30},
        {60, 0, -30}, {120, -3, 0}, {80, 3, 10}, {80, -2, -10}, {100, 0, 0}, {80, 5, 0}}},
    {nombre = "PISTA ARCOIRIS", tema = "arcoiris", musica = 5, tramos = {
        {100, 0, 40}, {80, 6, -20}, {80, -3, -20}, {100, 0, 50}, {120, 7, 0}, {60, 0, -50}, {80, -3, 30},
        {80, 5, -30}, {120, -4, 0}, {80, 0, 40}, {80, 6, -40}, {100, -2, 0}, {140, 5, 20}, {100, 0, -20}}},
}
-- MaximotOS: cada pista tiene sus propias sorpresas (rasgos):
--   pads = flechas turbo en el piso, rampas = saltos, hielo = resbala, barro = frena, estrecho = el camino se hace angosto,
--   atajo = camino de tierra a un lado que es mas corto, moviles = cosas que cruzan la pista, viento = rafagas que te empujan
local RASGOS_VIEJOS = {
    {"pads"}, {"rampas", "viento"}, {"moviles"}, {"atajo"}, {"rampas", "moviles"}, {"hielo"},
    {"pads", "estrecho"}, {"pads", "rampas"}, {"atajo", "pads"}, {"barro", "viento"}, {"moviles", "pads"}, {"rampas", "pads", "estrecho"},
}
for i, r in ipairs(RASGOS_VIEJOS) do PISTAS_DEF[i].rasgos = r end
local COPAS = {
    {nombre = "COPA TURBO", pistas = {1, 2, 3, 4}, col = C.naranja},
    {nombre = "COPA GALAXIA", pistas = {5, 6, 7, 8}, col = C.morado},
    {nombre = "COPA ESTELAR", pistas = {9, 10, 11, 12}, col = C.cian},   -- MaximotOS
}
-- MaximotOS (idea de Maximo): VIAJES = las 4 pistas de una copa unidas en una sola carrera sin parar,
-- y EXPLORAR = las 12 pistas unidas en un camino que nunca se acaba.
local function unirPistas(lista)
    local partes = {}
    for _, i in ipairs(lista) do
        local d = PISTAS_DEF[i]
        -- partes[#partes + 1] = {nombre = d.nombre, tema = d.tema, tramos = d.tramos}
        partes[#partes + 1] = {nombre = d.nombre, tema = d.tema, tramos = d.tramos, rasgos = d.rasgos}   -- MaximotOS: con sus trampas
    end
    return partes
end
for c, cp in ipairs(COPAS) do
    PISTAS_DEF[#PISTAS_DEF + 1] = {nombre = "VIAJE " .. cp.nombre:gsub("COPA ", ""), tema = PISTAS_DEF[cp.pistas[1]].tema,
        musica = 1, partes = unirPistas(cp.pistas), viaje = true, copa = c}
end
-- MaximotOS (idea de Maximo): GRAN VIAJE = las 3 copas (12 pistas) en una sola carrera contra los rivales.
-- Se abre cuando ganas un trofeo en las 3 copas.
PISTAS_DEF[#PISTAS_DEF + 1] = {nombre = "GRAN VIAJE", tema = "pradera", musica = 1,
    partes = unirPistas({1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12}), viaje = true, todas = true}
local N_LISTA = #PISTAS_DEF   -- las que salen en CARRERA LIBRE (12 pistas + 3 viajes + gran viaje)
PISTAS_DEF[#PISTAS_DEF + 1] = {nombre = "TODAS LAS PISTAS", tema = "pradera", musica = 1,
    partes = unirPistas({1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12}), explorar = true, copa = 1}
local PISTA_EXPLORAR = #PISTAS_DEF
-- MaximotOS: 8 pistas nuevas en 2 copas nuevas. Van DESPUES de las de antes para que los records guardados
-- sigan en su pista (el guardado usa el numero de pista).
MX.PISTAS_NUEVAS = {
    {nombre = "SELVA ESCONDIDA", tema = "selva", musica = 2, copa = 4, rasgos = {"barro", "rampas", "atajo", "moviles"}, tramos = {
        {60, 0, 0}, {80, 3, 5}, {80, -3, -5}, {60, 0, 10}, {100, 5, 0}, {60, -5, -10}, {80, 0, 0}, {100, -2, 15},
        {80, 4, -15}, {60, 0, 0}, {120, 3, 5}, {80, 3, -5}, {100, 0, 0}, {80, 4, 0}}},
    {nombre = "BARRANCO ROJO", tema = "barranco", musica = 6, copa = 4, rasgos = {"rampas", "estrecho", "viento"}, tramos = {
        {140, 0, 0}, {60, 6, 0}, {120, 0, 30}, {120, 0, -30}, {60, 5, 0}, {140, 0, 20}, {80, 0, -20}, {60, 7, 0},
        {100, 0, 0}, {60, -3, 0}, {120, 0, 25}, {100, 0, -25}}},
    {nombre = "CUEVA DE HIELO", tema = "cueva", musica = 3, copa = 4, rasgos = {"hielo", "estrecho", "moviles"}, tramos = {
        {80, 0, 0}, {60, 4, -10}, {60, -2, 0}, {60, 4, 10}, {60, -2, 0}, {100, 0, -10}, {80, 6, 0}, {80, -3, 10},
        {100, 0, 0}, {60, 3, 0}, {60, -1, 0}, {120, 2, -5}}},
    {nombre = "FABRICA LOCA", tema = "fabrica", musica = 4, copa = 4, rasgos = {"pads", "moviles", "estrecho"}, tramos = {
        {100, 0, 0}, {40, 8, 0}, {100, 0, 0}, {40, 8, 0}, {80, 0, 0}, {40, -8, 0}, {80, 0, 0}, {40, 8, 0},
        {120, 0, 0}, {40, 8, 0}, {60, 0, 0}, {40, -8, 0}, {60, 0, 0}, {40, 8, 0}}},
    {nombre = "PANTANO FANTASMA", tema = "pantano", musica = 5, copa = 5, rasgos = {"barro", "moviles", "atajo"}, tramos = {
        {80, 0, 0}, {100, 3, -5}, {100, -1, 5}, {80, 0, 0}, {120, 4, 0}, {60, 0, -10}, {120, -2, 10}, {80, 0, 0},
        {100, 3, 0}, {100, -1, 0}, {80, 2, 0}}},
    {nombre = "CAMINO DE NUBES", tema = "nubes", musica = 1, copa = 5, rasgos = {"pads", "rampas", "viento", "estrecho"}, tramos = {
        {80, 0, 0}, {100, 0, 40}, {80, 3, -40}, {100, 0, 50}, {80, -2, -50}, {60, 0, 0}, {120, 5, 30}, {100, 0, -30},
        {80, -3, 40}, {100, 0, -40}, {100, 4, 0}}},
    {nombre = "TUNEL SUBMARINO", tema = "mar", musica = 3, copa = 5, rasgos = {"pads", "moviles", "atajo"}, tramos = {
        {100, 2, -10}, {100, -1, 10}, {100, 3, -10}, {100, -1, 10}, {80, 0, 0}, {140, 5, 0}, {80, 0, -15}, {140, -2, 15},
        {100, 2, 0}, {100, -1, 0}}},
    {nombre = "MEGA ESTADIO", tema = "estadio", musica = 6, copa = 5, rasgos = {"rampas", "pads", "moviles", "hielo"}, tramos = {
        {160, 0, 0}, {120, 6, 0}, {160, 0, 0}, {120, 6, 0}, {80, 0, 0}, {60, -4, 0}, {60, 4, 0}, {100, 0, 0},
        {120, 6, 0}, {60, 0, 0}}},
}
MX.primeraNueva = #PISTAS_DEF + 1   -- 18
for _, d in ipairs(MX.PISTAS_NUEVAS) do PISTAS_DEF[#PISTAS_DEF + 1] = d end
COPAS[4] = {nombre = "COPA AVENTURA", pistas = {18, 19, 20, 21}, col = C.verde}
COPAS[5] = {nombre = "COPA MISTERIO", pistas = {22, 23, 24, 25}, col = C.rosa}
for c = 4, 5 do
    PISTAS_DEF[#PISTAS_DEF + 1] = {nombre = "VIAJE " .. COPAS[c].nombre:gsub("COPA ", ""), tema = PISTAS_DEF[COPAS[c].pistas[1]].tema,
        musica = 1, partes = unirPistas(COPAS[c].pistas), viaje = true, copa = c}
end
-- COPA SORPRESA: 4 pistas al azar (de las que tengas abiertas) y cada carrera con una sorpresa
COPAS[6] = {nombre = "COPA SORPRESA", pistas = {}, col = C.amarillo, sorpresa = true}
-- EXPLORAR ahora pasa por las 20 pistas
-- (antes) PISTAS_DEF[PISTA_EXPLORAR].partes = unirPistas({1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25})
-- lista de CARRERA LIBRE y CONTRARRELOJ: pistas, luego viajes, al final el gran viaje
-- (antes) MX.LISTA_LIBRE = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25, 13, 14, 15, 26, 27, 16}
-- (antes) MX.LISTA_SOLO = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25}   -- para ELIMINACION y MONEDAS
-- MaximotOS (contenido nuevo): COPA LEYENDA, 4 pistas nuevas (van al final para no mover los records guardados)
--   rodantes = rocas que ruedan hacia ti, geiseres = chorros que salen del piso cada ratito,
--   murcielagos = te persiguen de lado a lado, gravedad = poca gravedad (saltos altisimos)
MX.PISTAS_LEYENDA = {
    {nombre = "TEMPLO DORADO", tema = "templo", musica = 2, copa = 7, rasgos = {"rodantes", "atajo", "pads"}, tramos = {
        {80, 0, 0}, {100, 3, 5}, {80, -3, 0}, {60, 0, -5}, {120, 4, 10}, {80, 0, -10}, {100, -4, 0}, {60, 2, 0},
        {120, 0, 15}, {80, 3, -15}, {100, -2, 0}, {80, 0, 5}, {100, 4, -5}}},
    {nombre = "CRATER LUNAR", tema = "luna", musica = 5, copa = 7, rasgos = {"rampas", "geiseres", "pads", "gravedad"}, tramos = {
        {100, 0, 0}, {120, 2, 20}, {100, -2, -20}, {80, 0, 30}, {120, 4, -30}, {80, 0, 0}, {100, -3, 25},
        {100, 3, -25}, {120, 0, 0}, {80, 5, 10}, {100, -2, -10}}},
    {nombre = "CASTILLO SOMBRIO", tema = "castillo", musica = 6, copa = 7, rasgos = {"murcielagos", "estrecho", "barro"}, tramos = {
        {60, 0, 0}, {80, 5, 0}, {60, -5, 10}, {80, 0, -10}, {60, 6, 0}, {100, 0, 20}, {60, -6, -20}, {80, 3, 0},
        {100, 0, 0}, {60, -4, 15}, {80, 5, -15}, {80, 0, 0}, {60, -3, 0}}},
    {nombre = "JUGUETELANDIA", tema = "juguetes", musica = 1, copa = 7, rasgos = {"rampas", "moviles", "pads", "hielo"}, tramos = {
        {80, 0, 0}, {60, 4, 10}, {60, -4, -10}, {80, 4, 10}, {60, -4, -10}, {100, 0, 0}, {80, 5, 20}, {80, -5, -20},
        {120, 0, 0}, {60, 6, 0}, {60, -3, 0}, {100, 3, 15}, {80, -2, -15}}},
}
MX.primeraLeyenda = #PISTAS_DEF + 1   -- 28
for _, d in ipairs(MX.PISTAS_LEYENDA) do PISTAS_DEF[#PISTAS_DEF + 1] = d end
COPAS[7] = {nombre = "COPA LEYENDA", pistas = {28, 29, 30, 31}, col = {1, 0.72, 0.28}}
PISTAS_DEF[#PISTAS_DEF + 1] = {nombre = "VIAJE LEYENDA", tema = "templo", musica = 1, partes = unirPistas(COPAS[7].pistas), viaje = true, copa = 7}   -- 32
-- EXPLORAR ahora pasa por las 24 pistas
PISTAS_DEF[PISTA_EXPLORAR].partes = unirPistas({1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29, 30, 31})
-- (antes) MX.LISTA_LIBRE = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29, 30, 31, 13, 14, 15, 26, 27, 32, 16}
-- (antes) MX.LISTA_SOLO = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29, 30, 31}
-- (4.0) COPA DOOMSDAY: 4 pistas nuevas (al final para no mover los records guardados). Se abre con un trofeo en la COPA TURBO.
--       En sus pistas salen mas COFRES DOOMSITA.
PISTAS_DEF[33] = {nombre = "PLANETA ROTO", tema = "planetaRoto", musica = 6, copa = 8, rasgos = {"rodantes", "rampas", "pads"}, tramos = {
    {100, 0, 0}, {100, 3, 25}, {80, 0, -25}, {100, -4, 10}, {80, 5, -10}, {120, 0, 35}, {80, 0, -35}, {100, 4, 0},
    {80, -5, 15}, {100, 0, -15}, {120, 3, 0}}}
PISTAS_DEF[34] = {nombre = "MINA DE DOOMSITA", tema = "minaDoomsita", musica = 5, copa = 8, rasgos = {"murcielagos", "atajo", "estrecho", "pads"}, tramos = {
    {80, 0, 0}, {60, 4, -10}, {80, -4, -5}, {100, 0, 15}, {60, 6, 0}, {80, -3, 10}, {100, 0, -10}, {60, -6, 0},
    {120, 3, 5}, {80, 0, -5}, {60, 5, 0}, {100, -2, 0}}}
PISTAS_DEF[35] = {nombre = "CIUDAD QUEBRADA", tema = "ciudadRota", musica = 4, copa = 8, rasgos = {"rampas", "moviles", "barro"}, tramos = {
    {120, 0, 0}, {50, 7, 0}, {100, 0, 20}, {100, 0, -20}, {50, -7, 0}, {120, 0, 0}, {50, 7, 0}, {80, 0, 30},
    {80, 0, -30}, {50, 7, 0}, {120, 0, 0}, {50, -6, 0}}}
PISTAS_DEF[36] = {nombre = "TRONO DEL REY", tema = "trono", musica = 2, copa = 8, rasgos = {"geiseres", "rampas", "pads", "viento"}, tramos = {
    {100, 0, 20}, {80, 5, 0}, {80, -5, 20}, {100, 0, -40}, {120, 6, 10}, {60, 0, 30}, {80, -4, -30}, {100, 0, 0},
    {80, 6, 15}, {80, -6, -15}, {120, 0, 0}, {100, 4, -10}}}
COPAS[8] = {nombre = "COPA DOOMSDAY", pistas = {33, 34, 35, 36}, col = C.rojo}
PISTAS_DEF[PISTA_EXPLORAR].partes = unirPistas({1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29, 30, 31, 33, 34, 35, 36})   -- (4.0) EXPLORAR: 28 pistas
MX.LISTA_LIBRE = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29, 30, 31, 33, 34, 35, 36, 13, 14, 15, 26, 27, 32, 16}
MX.LISTA_SOLO = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 18, 19, 20, 21, 22, 23, 24, 25, 28, 29, 30, 31, 33, 34, 35, 36}
local PISTAS = {}

local function suave(a, b, p) return a + (b - a) * ((-math.cos(p * math.pi) / 2) + 0.5) end

-- MaximotOS: pone las sorpresas de cada pista en sus tramos. Nunca encima de las cajas, la salida ni la meta.
function MX.ponerRasgos(P, rangos, num)
    local segs = P.segs
    P.moviles = {}
    local rz = love.math.newRandomGenerator(num * 131 + 7)
    local ocupado = {}
    local np = #rangos
    for k = 1, np do
        for _, f in ipairs({0.17, 0.41, 0.64, 0.87}) do
            local i = math.floor(P.n * (k - 1 + f) / np)
            for d = -12, 12 do ocupado[i + d] = true end
        end
    end
    for i = 1, 60 do ocupado[i] = true end
    for i = P.n - 80, P.n do ocupado[i] = true end
    local function libre(a, b)
        for i = a, b do if ocupado[i] or not segs[i] then return false end end
        return true
    end
    local function buscar(desde, hasta, largo, recta)
        for _ = 1, 25 do
            local a = rz:random(desde, math.max(desde, hasta - largo))
            if libre(a - 4, a + largo + 4) then
                local ok = true
                if recta then for i = a, a + largo do if math.abs(segs[i].curva) > 2.5 then ok = false; break end end end
                if ok then
                    for i = a - 4, a + largo + 4 do ocupado[i] = true end
                    return a
                end
            end
        end
    end
    for _, rg in ipairs(rangos) do
        local desde, hasta, lista = rg[1] + 30, rg[2] - 40, rg[3]
        if lista and hasta - desde > 200 then
            for _, ras in ipairs(lista) do
                if ras == "pads" then
                    for _ = 1, 5 do
                        local a = buscar(desde, hasta, 3)
                        if a then
                            local x = ({-0.5, 0, 0.5})[rz:random(3)]
                            for i = a, a + 2 do segs[i].pad = x; segs[i].sinObst = true end
                        end
                    end
                elseif ras == "rampas" then
                    for _ = 1, 3 do
                        local a = buscar(desde, hasta, 2, true)
                        if a then
                            for i = a - 3, a + 5 do segs[i].sinObst = true end
                            segs[a].rampa, segs[a + 1].rampa = 1, 2
                        end
                    end
                elseif ras == "hielo" or ras == "barro" then
                    for _ = 1, 2 do
                        local largo = 30 + rz:random(20)
                        local a = buscar(desde, hasta, largo)
                        if a then for i = a, a + largo do segs[i].zona = ras end end
                    end
                elseif ras == "estrecho" then
                    for _ = 1, 2 do
                        local largo = 60
                        local a = buscar(desde, hasta, largo)
                        if a then
                            local function an(k)
                                if k < 10 then return 1 - 0.4 * k / 10 elseif k > largo - 10 then return 0.6 + 0.4 * (k - (largo - 10)) / 10 end
                                return 0.6
                            end
                            for k = 0, largo - 1 do
                                local s = segs[a + k]
                                s.a1, s.a2 = an(k), an(k + 1)
                                s.sinObst = true
                                if k % 3 == 0 and s.a1 < 0.95 then
                                    s.sprites[#s.sprites + 1] = {d = DECO.barrera, x = -(s.a1 + 0.12)}
                                    s.sprites[#s.sprites + 1] = {d = DECO.barrera, x = s.a1 + 0.12}
                                end
                            end
                        end
                    end
                elseif ras == "atajo" then
                    local largo = 50
                    local a = buscar(desde, hasta, largo)
                    if a then
                        local lado = rz:random() < 0.5 and -1 or 1
                        for i = a, a + largo do segs[i].atajo = lado end
                        local s0 = segs[a - 3]
                        s0.sprites[#s0.sprites + 1] = {d = lado > 0 and DECO.flechaD or DECO.flechaI, x = lado * 2.25}
                    end
                elseif ras == "moviles" then
                    for _ = 1, 4 do
                        local a = buscar(desde, hasta, 1)
                        if a then
                            local tm = segs[a].tema or P.tema
                            local d = DECO[tm.movil or "pelota"]
                            P.moviles[#P.moviles + 1] = {tipo = "movil", z = (a - 0.5) * SEG, x = 0, amp = 0.55 + rz:random() * 0.2,
                                vel = 1.2 + rz:random() * 1.3, fase = rz:random() * 6.28, d = d, esc = d.esc}
                            for i = a - 2, a + 2 do segs[i].sinObst = true end
                        end
                    end
                elseif ras == "viento" then
                    for _ = 1, 2 do
                        local largo = 40 + rz:random(20)
                        local a = buscar(desde, hasta, largo)
                        if a then
                            local dir = rz:random() < 0.5 and -1 or 1
                            for i = a, a + largo do segs[i].viento = dir end
                        end
                    end
                elseif MX.RASGOS_NUEVOS[ras] then   -- MaximotOS (contenido nuevo): rocas rodantes, geiseres y murcielagos
                    MX.RASGOS_NUEVOS[ras](P, segs, buscar, desde, hasta, rz)
                end
            end
        end
    end
end

-- MaximotOS (contenido nuevo): peligros nuevos. Cada uno es un "movil" con su propio modo de moverse:
--   rueda = la roca rueda hacia ti por un carril, geiser = sale un chorro cada ratito (solo pega cuando sale),
--   persigue = el murcielago se va a tu lado cuando estas cerca
function MX.nuevoPeligro(P, segs, a, d, modo, rz, extra)
    local m = {tipo = "movil", modo = modo, z = (a - 0.5) * SEG, z0 = (a - 0.5) * SEG, x = 0, amp = 0.55, vel = 1.5,
        fase = rz:random() * 6.28, d = d, esc = d.esc}
    if extra then for k, v in pairs(extra) do m[k] = v end end
    P.moviles[#P.moviles + 1] = m
    for i = a - 2, a + 2 do if segs[i] then segs[i].sinObst = true end end
end
MX.RASGOS_NUEVOS = {
    rodantes = function(P, segs, buscar, desde, hasta, rz)
        for _ = 1, 3 do
            local a = buscar(desde, hasta, 30, true)
            if a then MX.nuevoPeligro(P, segs, a + 30, DECO.rodante, "rueda", rz, {x = ({-0.45, 0, 0.45})[rz:random(3)], largoR = 30 * SEG}) end
        end
    end,
    geiseres = function(P, segs, buscar, desde, hasta, rz)
        for _ = 1, 5 do
            local a = buscar(desde, hasta, 1)
            if a then MX.nuevoPeligro(P, segs, a, DECO.geiser, "geiser", rz, {x = ({-0.5, -0.15, 0.15, 0.5})[rz:random(4)], activo = false}) end
        end
    end,
    murcielagos = function(P, segs, buscar, desde, hasta, rz)
        for _ = 1, 4 do
            local a = buscar(desde, hasta, 1)
            if a then MX.nuevoPeligro(P, segs, a, DECO.murcielago, "persigue", rz, {x = (rz:random() - 0.5) * 1.2}) end
        end
    end,
    gravedad = function() end,   -- (no pone nada: el paisaje "luna" hace los saltos mas altos)
}

-- MaximotOS: que tan ancho es el camino en este punto (1 = normal, 0.6 = angosto)
function MX.ancho(s, z)
    if not s.a1 then return 1 end
    return lerp(s.a1, s.a2, (z % SEG) / SEG)
end

local function construirPista(def, num)
    local segs = {}
    local function ultimaY() return #segs == 0 and 0 or segs[#segs].y2 end
    local function agregar(curva, y)
        local i = #segs + 1
        segs[i] = {i = i, curva = curva, y1 = ultimaY(), y2 = y, z1 = (i - 1) * SEG, z2 = i * SEG, sprites = {}, cosas = {}, nc = 0}
    end
    local function tramo(n, curva, colina)
        curva = curva * 1.15   -- MaximotOS: curvas un poco mas cerradas
        local e = math.floor(n / 4)
        local m = n - 2 * e
        local y0 = ultimaY()
        local yf = y0 + (colina or 0) * SEG
        for k = 1, e do agregar(curva * (k / e) ^ 2, suave(y0, yf, k / n)) end
        for k = 1, m do agregar(curva, suave(y0, yf, (e + k) / n)) end
        for k = 1, e do agregar(curva * (1 - (1 - (1 - k / e)) ^ 2), suave(y0, yf, (e + m + k) / n)) end
    end
    tramo(40, 0, 0)
    local rangos = {}   -- MaximotOS: de que tramo a que tramo va cada pista (para poner sus trampas)
    -- for _, t in ipairs(def.tramos) do tramo(t[1], t[2], t[3]) end
    if def.partes then
        -- MaximotOS: pistas unidas; cada tramo recuerda de que pista viene (su paisaje y su nombre)
        for k, parte in ipairs(def.partes) do
            local desde = #segs + 1
            tramo(20, 0, 0)
            for _, t in ipairs(parte.tramos) do tramo(t[1], t[2], t[3]) end
            tramo(50, 4, 0); tramo(50, -4, 0); tramo(50, 4, 0); tramo(50, -4, 0)   -- MaximotOS: zona de eses
            for i = desde, #segs do segs[i].tema = TEMAS[parte.tema]; segs[i].parte = k end
            rangos[#rangos + 1] = {desde, #segs, parte.rasgos}
        end
    else
        for _, t in ipairs(def.tramos) do tramo(t[1], t[2], t[3]) end
        tramo(50, 4, 0); tramo(50, -4, 0); tramo(50, 4, 0); tramo(50, -4, 0)   -- MaximotOS: zona de eses
        rangos[1] = {1, #segs, def.rasgos}
    end
    tramo(60, 0, -ultimaY() / SEG)
    tramo(40, 0, 0)
    segs[#segs].y2 = 0
    local P = {segs = segs, n = #segs, largo = #segs * SEG, tema = TEMAS[def.tema], nombre = def.nombre, musica = def.musica, num = num,
        partes = def.partes, viaje = def.viaje, explorar = def.explorar}
    -- meta (cuadros blancos y negros)
    segs[1].meta, segs[2].meta = 1, 2
    -- MaximotOS: trampas y sorpresas de cada pista (con su propio dado, asi la decoracion de antes no cambia)
    MX.ponerRasgos(P, rangos, num)
    -- decoracion
    local r = love.math.newRandomGenerator(num * 97 + 13)
    local tema = P.tema
    for i = 8, P.n - 4 do
        local s = segs[i]
        local tema = s.tema or P.tema   -- MaximotOS: en pistas unidas cada tramo tiene su paisaje
        if r:random() < tema.dens then
            local nombre = tema.deco[r:random(#tema.deco)]
            local lado = r:random() < 0.5 and -1 or 1
            local lejos = tema.lejos and 1.6 or 1.25
            -- s.sprites[#s.sprites + 1] = {d = DECO[nombre], x = lado * (lejos + r:random() * 1.8)}
            local xx = lado * (lejos + r:random() * 1.8)
            if s.atajo ~= lado then s.sprites[#s.sprites + 1] = {d = DECO[nombre], x = xx} end   -- MaximotOS: el atajo queda libre
        end
        if tema.postes and i % 8 == 0 then
            -- s.sprites[#s.sprites + 1] = {d = DECO[tema.postes], x = -1.2}
            -- s.sprites[#s.sprites + 1] = {d = DECO[tema.postes], x = 1.2}
            if s.atajo ~= -1 then s.sprites[#s.sprites + 1] = {d = DECO[tema.postes], x = -1.2} end
            if s.atajo ~= 1 then s.sprites[#s.sprites + 1] = {d = DECO[tema.postes], x = 1.2} end
        end
        -- if math.abs(s.curva) >= 3 and i % 9 == 0 then
        if math.abs(s.curva) >= 3 and i % 9 == 0 and s.atajo ~= (s.curva > 0 and -1 or 1) then
            local lado = s.curva > 0 and -1 or 1
            s.sprites[#s.sprites + 1] = {d = s.curva > 0 and DECO.flechaD or DECO.flechaI, x = lado * 1.18}
        end
    end
    segs[3].sprites[#segs[3].sprites + 1] = {d = DECO.farol, x = -1.15}
    segs[3].sprites[#segs[3].sprites + 1] = {d = DECO.farol, x = 1.15}
    -- cajas de objetos: 4 filas
    P.cajas = {}
    -- for _, f in ipairs({0.17, 0.41, 0.64, 0.87}) do
    local fr = {}
    local np = def.partes and #def.partes or 1
    for k = 1, np do for _, f in ipairs({0.17, 0.41, 0.64, 0.87}) do fr[#fr + 1] = (k - 1 + f) / np end end
    for _, f in ipairs(fr) do
        local i = math.floor(P.n * f)
        for _, x in ipairs({-0.6, -0.2, 0.2, 0.6}) do
            P.cajas[#P.cajas + 1] = {tipo = "caja", z = (i - 0.5) * SEG, x = x, t = 0, esc = 1.1}
        end
    end
    -- MaximotOS: obstaculos en medio de la pista (lejos de la salida y de las cajas)
    P.obst = {}
    local cerca = {}
    for _, c in ipairs(P.cajas) do cerca[math.floor(c.z / SEG)] = true end
    local i = 70
    while i < P.n - 40 do
        local s = segs[i]
        local tm = s.tema or P.tema
        local libre = true
        for k = -8, 8 do if cerca[i + k] then libre = false end end
        if libre and tm.obst and r:random() < 0.7 then
            local ox = ({-0.55, -0.2, 0.2, 0.55})[r:random(4)]
            -- s.sprites[#s.sprites + 1] = {d = DECO[tm.obst], x = ox}
            -- P.obst[#P.obst + 1] = {z = (i - 0.5) * SEG, x = ox}
            if not s.sinObst then   -- MaximotOS: no encima de rampas, flechas turbo ni camino angosto
                s.sprites[#s.sprites + 1] = {d = DECO[tm.obst], x = ox}
                P.obst[#P.obst + 1] = {z = (i - 0.5) * SEG, x = ox}
            end
        end
        i = i + 35 + r:random(25)
    end
    -- mapa chiquito: se suman las curvas y se cierra la vuelta
    local tot = 0
    for _, s in ipairs(segs) do tot = tot + s.curva end
    local k = (math.abs(tot) > 1) and (2 * math.pi / tot) or 0.003
    local ang, x, y = 0, 0, 0
    local mx, my = {}, {}
    for i, s in ipairs(segs) do
        ang = ang + s.curva * k
        x = x + math.cos(ang); y = y + math.sin(ang)
        mx[i], my[i] = x, y
    end
    local ex, ey = mx[#mx], my[#my]
    local minx, maxx, miny, maxy = 1e9, -1e9, 1e9, -1e9
    for i = 1, #mx do
        mx[i] = mx[i] - ex * i / #mx; my[i] = my[i] - ey * i / #my
        minx, maxx = math.min(minx, mx[i]), math.max(maxx, mx[i])
        miny, maxy = math.min(miny, my[i]), math.max(maxy, my[i])
    end
    local tam = math.max(maxx - minx, maxy - miny, 1)
    P.mapa = {}
    for i = 1, #mx do mx[i] = (mx[i] - minx) / tam; my[i] = (my[i] - miny) / tam end
    for i = 1, #mx, 6 do P.mapa[#P.mapa + 1] = mx[i]; P.mapa[#P.mapa + 1] = my[i] end
    P.mapa[#P.mapa + 1] = mx[1]; P.mapa[#P.mapa + 1] = my[1]
    P.mx, P.my, P.mapaW, P.mapaH = mx, my, (maxx - minx) / tam, (maxy - miny) / tam
    return P
end

local function segIdx(P, z) return math.floor(z / SEG) % P.n + 1 end

-- montes del fondo y estrellas
local MONTES, ESTRELLAS = {}, {}
local function crearFondo()
    local r = love.math.newRandomGenerator(5)
    for capa = 1, 2 do
        local h = {}
        local base = capa == 1 and 10 or 22
        for i = 1, 40 do h[i] = base * (0.4 + r:random() * 0.8) end
        for _ = 1, 2 do
            local c = {}
            for i = 1, 40 do c[i] = (h[(i - 2) % 40 + 1] + h[i] * 2 + h[i % 40 + 1]) / 4 end
            h = c
        end
        MONTES[capa] = h
    end
    for i = 1, 60 do ESTRELLAS[i] = {r:random() * W, r:random() * (HOR - 6), 0.3 + r:random() * 0.7, r:random() < 0.2 and 1 or 0.6} end
    -- MaximotOS (optimizado): el cielo de cada paisaje, los montes y las estrellas se dibujan una sola vez
    -- en el atlas; en cada cuadro solo se pegan (antes eran ~120 figuras por cuadro)
    for _, t in pairs(TEMAS) do
        if t.cielo then
            local a, b = t.cielo[1], t.cielo[2]
            local n = 24
            local d = love.image.newImageData(3, n)
            for y = 0, n - 1 do
                local k = y / (n - 1)
                for x = 0, 2 do d:setPixel(x, y, lerp(a[1], b[1], k), lerp(a[2], b[2], k), lerp(a[3], b[3], k), 1) end
            end
            local sp = AT.poner(d)
            t.cieloQ, t.cieloN = lg.newQuad(sp.x + 1, sp.y, 1, n, AT.ancho, AT.alto), n
        end
    end
    MX.montes = {}
    for capa = 1, 2 do
        local h = MONTES[capa]
        local n = #h
        local paso = (2 * W) / n
        local alto = 0
        for i = 1, n do alto = math.max(alto, h[i]) end
        alto = math.ceil(alto) + 1
        local d = love.image.newImageData(2 * W, alto)
        for x = 0, 2 * W - 1 do
            local i = math.floor(x / paso)
            local f = (x - i * paso) / paso
            local hh = lerp(h[i + 1], h[(i + 1) % n + 1], f)
            for y = math.max(0, math.floor(alto - hh + 0.5)), alto - 1 do d:setPixel(x, y, 1, 1, 1, 1) end
        end
        if MX.TEX then MX.TEX.monte(d, capa) end   -- (texturas) cresta con luz, rocas y sombra abajo
        MX.montes[capa] = AT.poner(d)
    end
    MX.estrellas = {}
    for k = 1, 2 do
        local d = love.image.newImageData(W, HOR - 5)
        for i, e in ipairs(ESTRELLAS) do
            if i % 2 == k - 1 then
                local a = e[3] * (e[4] == 1 and 1 or 0.7)
                d:setPixel(math.floor(e[1]) % W, math.floor(e[2]), 1, 1, 1, a)
                if e[4] == 1 and e[3] > 0.8 then d:setPixel((math.floor(e[1]) + 1) % W, math.floor(e[2]), 1, 1, 1, a * 0.6) end
            end
        end
        MX.estrellas[k] = AT.poner(d)
    end
end

-- ------------------------------------------------------------------ sonidos y musica (generados)
local SFX = {}
local function generar(dur, fn, vol)
    local sr = 22050
    local n = math.floor(dur * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    for i = 0, n - 1 do
        local t = i / sr
        local v = fn(t, i / n) * (1 - i / n) * (vol or 0.3)
        sd:setSample(i, clamp(v, -1, 1))
    end
    return love.audio.newSource(sd, "static")
end
local function cuadrada(f, t) return (math.sin(2 * math.pi * f * t) >= 0) and 1 or -1 end
local function ruido() return rnd() * 2 - 1 end

local function cargarSonidos()
    SFX.beep = generar(0.15, function(t) return cuadrada(660, t) end, 0.2)
    SFX.ya = generar(0.45, function(t) return cuadrada(990, t) end, 0.2)
    SFX.caja = generar(0.12, function(t, p) return cuadrada(500 + 900 * p, t) end, 0.12)
    SFX.listo = generar(0.2, function(t, p) return cuadrada(p < 0.5 and 880 or 1320, t) end, 0.12)
    SFX.turbo = generar(0.5, function(t, p) return ruido() * 0.6 + cuadrada(200 + 400 * p, t) * 0.4 end, 0.2)
    SFX.miniturbo = generar(0.3, function(t, p) return ruido() * 0.5 + cuadrada(300 + 500 * p, t) * 0.5 end, 0.16)
    SFX.chispa = generar(0.06, function(t) return cuadrada(1400, t) end, 0.08)
    SFX.salto = generar(0.08, function(t, p) return cuadrada(300 + 300 * p, t) end, 0.08)
    SFX.golpe = generar(0.45, function(t, p) return ruido() * (1 - p) + cuadrada(120 - 60 * p, t) * 0.4 end, 0.3)
    SFX.choque = generar(0.2, ruido, 0.25)
    SFX.tope = generar(0.08, function(t) return cuadrada(140, t) end, 0.15)
    SFX.plasma = generar(0.3, function(t, p) return math.sin(2 * math.pi * (1200 - 900 * p) * t) end, 0.18)
    SFX.soltar = generar(0.15, function(t, p) return cuadrada(220 - 100 * p, t) end, 0.12)
    SFX.escudo = generar(0.35, function(t, p) return math.sin(2 * math.pi * (500 + 300 * math.sin(p * 20)) * t) end, 0.15)
    SFX.cohete = generar(0.8, function(t, p) return ruido() * 0.7 + cuadrada(80 + 40 * p, t) * 0.3 end, 0.22)
    SFX.rayo = generar(0.6, function(t, p) return ruido() * (p < 0.1 and 1 or 0.5) end, 0.3)
    SFX.vuelta = generar(0.35, function(t, p) return cuadrada(p < 0.33 and 784 or (p < 0.66 and 988 or 1175), t) end, 0.14)
    SFX.meta = generar(1.0, function(t, p)
        local n = p < 0.25 and 523 or (p < 0.5 and 659 or (p < 0.75 and 784 or 1047))
        return cuadrada(n, t)
    end, 0.15)
    SFX.mover = generar(0.04, function(t) return cuadrada(700, t) end, 0.08)
    SFX.ok = generar(0.12, function(t, p) return cuadrada(600 + 600 * p, t) end, 0.12)
    SFX.no = generar(0.15, function(t) return cuadrada(150, t) end, 0.15)
    SFX.moneda = generar(0.12, function(t, p) return cuadrada(p < 0.35 and 1320 or 1760, t) end, 0.09)   -- MaximotOS
    -- motor: un ciclo exacto que se repite sin cortes
    local sr = 22050
    local per = 400
    local sd = love.sound.newSoundData(per * 8, sr, 16, 1)
    for i = 0, per * 8 - 1 do
        local ph = (i % per) / per
        local ph2 = (i % (per / 2)) / (per / 2)
        sd:setSample(i, ((ph * 2 - 1) * 0.5 + (ph2 < 0.5 and 0.25 or -0.25)) * 0.5)
    end
    SFX.motor = love.audio.newSource(sd, "static")
    SFX.motor:setLooping(true)
end

local function sonar(n, r)
    if not save.sonido then return end
    local s = SFX[n]
    if not s then return end
    if r and not r.humano then
        local j = G.jugador
        if not j or math.abs(r.dist - j.dist) > 2500 then return end
    end
    s:stop(); s:play()
end

-- canciones originales: notas por paso ("." sigue la nota, "-" silencio)
local CANCIONES = {
    {bpm = 152,
        mel = "C5 . E5 G5 . E5 C5 . D5 . F5 A5 . F5 D5 . E5 . G5 C6 . G5 E5 . D5 . B4 G4 . B4 D5 . " ..
              "C5 . E5 G5 . E5 C5 . F5 . A5 C6 . A5 F5 . G5 . F5 E5 . D5 C5 . G4 . B4 D5 . . C5 .",
        bajo = "C3 C3 G3 C3 D3 D3 A3 D3 E3 E3 B2 E3 G2 G2 D3 G2 C3 C3 G3 C3 F3 F3 C3 F3 G2 G2 D3 G2 C3 G2 C3 C3"},
    {bpm = 160,
        mel = "A4 . C5 E5 A5 . G5 E5 F5 . E5 D5 C5 . D5 E5 A4 . C5 E5 A5 . B5 C6 B5 . A5 G5 E5 . . . " ..
              "F5 . A5 C6 F5 . E5 D5 E5 . G5 B5 E5 . D5 C5 D5 . C5 B4 A4 . E4 A4 C5 . B4 . A4 . . .",
        bajo = "A2 A2 A2 G2 F2 F2 G2 G2 A2 A2 A2 G2 F2 F2 E2 E2 F2 F2 F2 G2 E2 E2 A2 A2 D3 D3 E3 E3 A2 E2 A2 A2"},
    {bpm = 144,
        mel = "G5 . D5 . B4 . D5 G5 . A5 B5 . A5 G5 E5 . D5 . G5 . B5 . A5 G5 . E5 D5 . E5 . . . " ..
              "C5 . E5 . G5 . E5 C5 . D5 E5 . F#5 . . . D5 . . . A4 . B4 C5 . B4 A4 . G4 . . .",
        bajo = "G2 G2 D3 G2 C3 C3 G2 C3 D3 D3 A2 D3 G2 G2 D3 D3 C3 C3 G2 C3 A2 A2 E3 A2 D3 D3 A2 D3 G2 D3 G2 G2"},
    -- MaximotOS: dos canciones nuevas para que no se repita tanto
    {bpm = 168,
        mel = "D5 . F#5 A5 . F#5 D5 . E5 . G5 B5 . G5 E5 . F#5 . A5 D6 . A5 F#5 . E5 . C#5 A4 . C#5 E5 . " ..
              "B4 . D5 F#5 B5 . A5 F#5 G5 . B5 D6 G5 . F#5 E5 A4 . C#5 E5 A5 . G5 E5 D5 . . . A4 . D5 .",
        bajo = "D3 D3 A2 D3 A2 A2 E3 A2 B2 B2 F#3 B2 A2 A2 E3 A2 B2 B2 F#2 B2 G2 G2 D3 G2 A2 A2 E3 A2 D3 A2 D3 D3"},
    {bpm = 138,
        mel = "E5 - E5 G5 - B5 - A5 G5 - E5 - D5 . . - E5 - E5 G5 - B5 - D6 C6 . B5 . A5 . . - " ..
              "C5 - C5 E5 - G5 - F#5 E5 - C5 - B4 . . - A4 - C5 E5 - A5 - G5 F#5 . E5 . D#5 . E5 .",
        bajo = "E2 E2 E3 E2 E2 E2 B2 E2 C2 C2 G2 C2 B1 B1 F#2 B1 A1 A1 E2 A1 C2 C2 G2 C2 B1 B1 F#2 B1 E2 B1 E2 E2"},
    {bpm = 156,
        mel = "E5 . B4 E5 G5 . F#5 E5 D5 . B4 D5 E5 . . . E5 . B4 E5 G5 . A5 B5 A5 . G5 F#5 E5 . . . " ..
              "C5 . E5 G5 C6 . B5 A5 G5 . E5 G5 F#5 . . . B4 . D5 F#5 B5 . A5 G5 F#5 . E5 D#5 E5 . . .",
        bajo = "E2 E2 E3 E2 D2 D2 D3 D2 E2 E2 E3 E2 D2 D2 B1 B1 C2 C2 C3 C2 G2 G2 G3 G2 A2 A2 A3 A2 B1 B1 B2 B1"},
}
local NOTAS = {C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11}
local function midi(tok)
    local alt, resto = 0, tok:sub(2)
    if resto:sub(1, 1) == "#" then alt = 1; resto = resto:sub(2) end
    return 12 * (tonumber(resto) + 1) + NOTAS[tok:sub(1, 1)] + alt
end
local function frecuencia(m) return 440 * 2 ^ ((m - 69) / 12) end

local cacheMusica = {}
local function crearCancion(num, transp)
    local clave = num .. ":" .. transp
    if cacheMusica[clave] then return cacheMusica[clave] end
    local c = CANCIONES[num]
    local mel, baj = {}, {}
    for w in c.mel:gmatch("%S+") do mel[#mel + 1] = w end
    for w in c.bajo:gmatch("%S+") do baj[#baj + 1] = w end
    local sr = 16000
    local porPaso = math.floor(60 / c.bpm / 4 * sr)
    local n = porPaso * #mel
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local fm, ini = {}, {}
    local f, inicio = 0, 1
    for k, tok in ipairs(mel) do
        if tok == "-" then f = 0; inicio = k
        elseif tok ~= "." then f = frecuencia(midi(tok) + transp); inicio = k end
        fm[k], ini[k] = f, inicio
    end
    local fb = {}
    for k, tok in ipairs(baj) do fb[k] = (tok == "." or tok == "-") and (fb[k - 1] or 0) or frecuencia(midi(tok) + transp) end
    local f1, f2 = 0, 0
    local exp, sin = math.exp, math.sin
    for i = 0, n - 1 do
        local k = math.floor(i / porPaso) + 1
        local dentro = i - (k - 1) * porPaso
        local tp = dentro / sr
        local v = 0
        if fm[k] > 0 then
            f1 = (f1 + fm[k] / sr) % 1
            local tn = ((k - ini[k]) * porPaso + dentro) / sr
            v = v + (f1 < 0.3 and 0.15 or -0.15) * math.max(0.35, 1 - tn * 2.5)
        end
        local fbk = fb[math.floor((k - 1) / 2) % #fb + 1]
        if fbk > 0 then f2 = (f2 + fbk / sr) % 1; v = v + (math.abs(f2 * 4 - 2) - 1) * 0.2 end
        local pk = (k - 1) % 16
        if pk % 4 == 0 then v = v + sin(2 * math.pi * (50 + 120 * exp(-tp * 40)) * tp) * exp(-tp * 14) * 0.35 end
        if pk == 4 or pk == 12 then v = v + ruido() * exp(-tp * 22) * 0.14 end
        if pk % 2 == 1 then v = v + ruido() * exp(-tp * 80) * 0.05 end
        sd:setSample(i, clamp(v, -1, 1))
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    cacheMusica[clave] = src
    return src
end

local function tocarMusica(num, transp)
    local src = crearCancion(num, transp or 0)
    if G.musica == src then
        if save.musica and not src:isPlaying() then src:play() end
        return
    end
    if G.musica then G.musica:stop() end
    G.musica = src
    src:setVolume(0.45)
    if save.musica then src:play() end
end

-- ------------------------------------------------------------------ guardado
local function serializar(v)
    if type(v) == "table" then
        local p = {}
        for k, x in pairs(v) do
            local kk = type(k) == "number" and ("[" .. k .. "]") or ("[" .. string.format("%q", k) .. "]")
            p[#p + 1] = kk .. "=" .. serializar(x)
        end
        return "{" .. table.concat(p, ",") .. "}"
    elseif type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end
local function guardar() love.filesystem.write("guardado.lua", "return " .. serializar(save)) end
local function cargarGuardado()
    local ok, d = pcall(function()
        local ch = love.filesystem.load("guardado.lua")
        return ch and ch()
    end)
    save = (ok and type(d) == "table") and d or {}
    if save.sonido == nil then save.sonido = true end
    if save.musica == nil then save.musica = true end
    if save.auto == nil then save.auto = false end
    -- antes (se trababa si el guardado traia algo raro; ahora lo arregla MX.validarGuardado):
    -- save.copas = save.copas or {{0, 0, 0}, {0, 0, 0}}
    -- save.copas[3] = save.copas[3] or {0, 0, 0}   -- MaximotOS: COPA ESTELAR
    -- save.rec = save.rec or {}
    -- save.piloto = save.piloto or 1
    MX.validarGuardado()   -- MaximotOS: campos nuevos con valores por defecto y todo revisado
end

-- MaximotOS: revisa el guardado (los viejos no traen monedas, logros, etc.) y arregla valores raros
local function entero(v, def, mn, mx)
    v = tonumber(v)
    if not v or v ~= v then return def end
    v = math.floor(v)
    if mn and v < mn then v = mn end
    if mx and v > mx then v = mx end
    return v
end
function MX.validarGuardado()
    if type(save.sonido) ~= "boolean" then save.sonido = true end
    if type(save.musica) ~= "boolean" then save.musica = true end
    if type(save.auto) ~= "boolean" then save.auto = false end
    if type(save.copas) ~= "table" then save.copas = {} end
    -- (antes) for c = 1, 6 do
    -- (antes) for c = 1, 7 do   -- MaximotOS (contenido nuevo): COPA LEYENDA
    for c = 1, 8 do   -- (4.0) COPA DOOMSDAY
        if type(save.copas[c]) ~= "table" then save.copas[c] = {0, 0, 0} end
        for d = 1, 3 do save.copas[c][d] = entero(save.copas[c][d], 0, 0, 3) end
    end
    if type(save.rec) ~= "table" then save.rec = {} end
    for k, r in pairs(save.rec) do
        if type(r) ~= "table" then save.rec[k] = nil
        else
            if type(r.total) ~= "number" or r.total <= 0 then r.total = nil end
            if type(r.vuelta) ~= "number" or r.vuelta <= 0 then r.vuelta = nil end
        end
    end
    save.piloto = entero(save.piloto, 1, 1, #PILOTOS)
    save.monedas = entero(save.monedas, 0, 0, 999999)
    if type(save.stats) ~= "table" then save.stats = {} end
    -- (antes) for _, k in ipairs({"carreras", "victorias", "miniturbos", "saltos", "atajos", "monedasTot", "elimGanadas", "maxMonedas", "fantasmas", "limpio"}) do
    for _, k in ipairs({"carreras", "victorias", "miniturbos", "saltos", "atajos", "monedasTot", "elimGanadas", "maxMonedas", "fantasmas", "limpio",
        "congelados", "bombazos"}) do   -- MaximotOS (contenido nuevo)
        save.stats[k] = entero(save.stats[k], 0, 0, 99999999)
    end
    if type(save.jefes) ~= "table" then save.jefes = {} end
    -- (antes) for k = 1, 3 do save.jefes[k] = save.jefes[k] == true end
    for k = 1, 4 do save.jefes[k] = save.jefes[k] == true end   -- MaximotOS (contenido nuevo): jefe 4 (TITANIO)
    -- MaximotOS (contenido nuevo): que objetos nuevos ya usaste (para el logro PROBADOR)
    if type(save.objUsados) ~= "table" then save.objUsados = {} end
    for k, v in pairs(save.objUsados) do if type(k) ~= "string" or v ~= true then save.objUsados[k] = nil end end
    if type(save.logros) ~= "table" then save.logros = {} end
    for k, v in pairs(save.logros) do if type(k) ~= "string" or v ~= true then save.logros[k] = nil end end
    if type(save.pinturas) ~= "table" then save.pinturas = {} end
    save.pinturas[1] = true
    for k, v in pairs(save.pinturas) do
        if type(k) ~= "number" or not MX.PINTURAS[k] or v ~= true then save.pinturas[k] = nil end
    end
    if type(save.pintura) ~= "table" then save.pintura = {} end
    for k, v in pairs(save.pintura) do
        if type(k) ~= "number" or not PILOTOS[k] or type(v) ~= "number" or not save.pinturas[v] then save.pintura[k] = nil end
    end
    if type(save.fantasmas) ~= "table" then save.fantasmas = {} end
    for k, f in pairs(save.fantasmas) do
        if type(k) ~= "number" or type(f) ~= "table" or type(f.s) ~= "string" or not PILOTOS[tonumber(f.pi) or 0] then save.fantasmas[k] = nil
        elseif type(f.t) ~= "number" then f.t = nil end
    end
end

local function mejorTrofeo(copa) local m = 0; for d = 1, 3 do m = math.max(m, save.copas[copa][d] or 0) end; return m end
-- local function copaAbierta(c) return c == 1 or mejorTrofeo(1) >= 1 end
-- local function pistaAbierta(i) return i <= 4 or copaAbierta(2) end
-- MaximotOS: cada copa se abre con un trofeo en la copa anterior
-- local function copaAbierta(c) return c == 1 or mejorTrofeo(c - 1) >= 1 end
-- MaximotOS (contenido nuevo): que copa hay que ganar para abrir cada copa
function MX.copaReq(c)
    if c == 6 then return 1 end   -- la COPA SORPRESA se abre con un trofeo en la COPA TURBO
    if c == 7 then return 5 end   -- la COPA LEYENDA se abre con un trofeo en la COPA MISTERIO
    if c == 8 then return 1 end   -- (4.0) la COPA DOOMSDAY se abre con un trofeo en la COPA TURBO
    return c - 1
end
local function copaAbierta(c)
    -- (antes) if c == 6 then return mejorTrofeo(1) >= 1 end   -- MaximotOS: la COPA SORPRESA se abre con un trofeo en la COPA TURBO
    -- (antes) return c == 1 or mejorTrofeo(c - 1) >= 1
    return c == 1 or mejorTrofeo(MX.copaReq(c)) >= 1
end
local function pistaAbierta(i)
    if PISTAS_DEF[i] and PISTAS_DEF[i].todas then
        -- for c = 1, #COPAS do if mejorTrofeo(c) < 1 then return false end end
        for c = 1, 3 do if mejorTrofeo(c) < 1 then return false end end   -- MaximotOS: el GRAN VIAJE sigue siendo de las 3 copas
        return true
    end
    if PISTAS_DEF[i] and PISTAS_DEF[i].partes then return copaAbierta(PISTAS_DEF[i].copa or 1) end
    -- return copaAbierta(math.ceil(i / 4))
    return copaAbierta(PISTAS_DEF[i] and PISTAS_DEF[i].copa or math.ceil(i / 4))   -- MaximotOS: las pistas nuevas dicen su copa
end
local function pilotoAbierto(i)
    local req = PILOTOS[i].req
    -- return not req or mejorTrofeo(req) >= 3
    if req then return mejorTrofeo(req) >= 3 end
    -- MaximotOS: pilotos nuevos con otras formas de abrirse
    local cd = PILOTOS[i].cond
    if not cd then return true end
    if cd.tipo == "trofeo" then return mejorTrofeo(cd.copa) >= 1
    elseif cd.tipo == "carreras" then return save.stats.carreras >= cd.n
    elseif cd.tipo == "monedas" then return save.stats.monedasTot >= cd.n
    elseif cd.tipo == "jefe" then return save.jefes[cd.k] == true
    elseif cd.tipo == "stat" then return (save.stats[cd.k] or 0) >= cd.n end   -- MaximotOS (contenido nuevo)
    return false
end
-- MaximotOS: texto de como abrir un piloto
function MX.comoAbrir(i)
    local pil = PILOTOS[i]
    if pil.req then return "GANA EL ORO EN " .. COPAS[pil.req].nombre end
    local cd = pil.cond
    if not cd then return "" end
    if cd.tipo == "trofeo" then return "GANA UN TROFEO EN " .. COPAS[cd.copa].nombre
    elseif cd.tipo == "carreras" then return "TERMINA " .. cd.n .. " CARRERAS: " .. math.min(cd.n, save.stats.carreras) .. "/" .. cd.n
    elseif cd.tipo == "monedas" then return "JUNTA " .. cd.n .. " MONEDAS: " .. math.min(cd.n, save.stats.monedasTot) .. "/" .. cd.n
    elseif cd.tipo == "jefe" then return "DERROTALO EN DUELO DE JEFES"
    elseif cd.tipo == "stat" then return cd.txt .. ": " .. math.min(cd.n, save.stats[cd.k] or 0) .. "/" .. cd.n end   -- MaximotOS (contenido nuevo)
    return ""
end

-- ------------------------------------------------------------------ dibujo de la pista en 3D
local function mezclar(c, n, f) return c[1] + (n[1] - c[1]) * f, c[2] + (n[2] - c[2]) * f, c[3] + (n[3] - c[3]) * f end

local function dibujarMontes(c, alturas, desp, base)
    color(c)
    local n = #alturas
    local paso = (2 * W) / n
    local off = desp % (2 * W)
    for i = 1, n do
        local h1, h2 = alturas[i], alturas[i % n + 1]
        for rep = 0, 1 do
            local xx = (i - 1) * paso - off + rep * 2 * W
            if xx + paso >= 0 and xx <= W then
                lg.polygon("fill", xx, base, xx, base - h1, xx + paso, base - h2, xx + paso, base)
            end
        end
    end
end

-- MaximotOS (optimizado): el cielo sale del atlas (degradado, estrellas, sol y montes ya dibujados)
local function dibujarCieloAtlas(tema, cx)
    lg.setColor(1, 1, 1)
    lg.draw(ATLAS, tema.cieloQ, 0, 0, 0, W, (HOR + 12) / tema.cieloN)
    if tema.estrellas then
        local off = (cx * 0.15) % W
        local tw = math.sin(G.reloj * 3)
        for k = 1, 2 do
            lg.setColor(1, 1, 1, 0.75 + (k == 1 and 0.25 or -0.25) * tw)
            dspr(MX.estrellas[k], -off, 0); dspr(MX.estrellas[k], W - off, 0)
        end
    end
    if tema.sol then
        local x = (150 - cx * 0.25) % (W + 80) - 40
        local y, r = tema.solY or 34, tema.solR or 11
        local s = tema.sol
        lg.setColor(s[1], s[2], s[3], 0.3); dspr(S.disco, x, y, 0, (r + 4) / 8, (r + 4) / 8, 8, 8)
        lg.setColor(s[1], s[2], s[3], 1); dspr(S.disco, x, y, 0, r / 8, r / 8, 8, 8)
    end
    if tema.planetas or (MX.V3.doom and G.pista and G.estado == "carrera") then MX.V4.planetas(cx) end   -- (4.0)
    for capa = 2, 1, -1 do
        local c = capa == 2 and tema.monte2 or tema.monte1
        if c then
            local sp = MX.montes[capa]
            local off = ((capa == 2 and cx * 0.45 or cx)) % (2 * W)
            lg.setColor(c[1], c[2], c[3], 1)
            dspr(sp, -off, HOR + 1 - sp.h); dspr(sp, 2 * W - off, HOR + 1 - sp.h)
        end
    end
    lg.setColor(mezclar(tema.pasto[1], tema.niebla, 0.8))
    rect(0, HOR, W, H - HOR)
end

local function dibujarCielo(tema, cx)
    if tema.cieloQ and ATLAS then return dibujarCieloAtlas(tema, cx) end   -- MaximotOS (optimizado)
    local a, b = tema.cielo[1], tema.cielo[2]
    local bandas = 12
    local alto = (HOR + 12) / bandas
    for i = 0, bandas - 1 do
        local t = i / (bandas - 1)
        lg.setColor(lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t))
        -- antes (optimizado): lg.rectangle("fill", 0, i * alto, W, alto + 0.5)
        rect(0, i * alto, W, alto + 0.5)
    end
    if tema.estrellas then
        for _, e in ipairs(ESTRELLAS) do
            lg.setColor(1, 1, 1, e[3] * (0.7 + 0.3 * math.sin(G.reloj * 3 + e[1])))
            -- antes (optimizado): lg.rectangle("fill", (e[1] - cx * 0.15) % W, e[2], e[4], e[4])
            rect((e[1] - cx * 0.15) % W, e[2], e[4], e[4])
        end
    end
    if tema.sol then
        local x = (150 - cx * 0.25) % (W + 80) - 40
        color(tema.sol, 0.35); lg.circle("fill", x, tema.solY or 34, (tema.solR or 11) + 3)
        color(tema.sol); lg.circle("fill", x, tema.solY or 34, tema.solR or 11)
    end
    if tema.monte2 then dibujarMontes(tema.monte2, MONTES[2], cx * 0.45, HOR + 1) end
    if tema.monte1 then dibujarMontes(tema.monte1, MONTES[1], cx, HOR + 1) end
    -- el piso de fondo (por si la pista no tapa todo)
    lg.setColor(mezclar(tema.pasto[1], tema.niebla, 0.8))
    -- antes (optimizado): lg.rectangle("fill", 0, HOR, W, H - HOR)
    rect(0, HOR, W, H - HOR)
end

-- MaximotOS (optimizado): colores fijos de los tramos (antes se creaban tablas nuevas en cada cuadro)
MX.CT = {lava = {0.9, 0.35, 0.1}, tierra = {{0.62, 0.45, 0.25}, {0.56, 0.4, 0.22}}, arco = {1, 1, 1},
    hielo = {{0.72, 0.88, 1}, {0.64, 0.82, 0.97}}, barro = {{0.42, 0.28, 0.14}, {0.37, 0.24, 0.12}}}
local function dibujarTramo(s, idx, x1, y1, w1, x2, y2, w2, f, tema)
    local alt = math.floor((idx - 1) / 3) % 2 + 1
    local nb = tema.niebla
    lg.setColor(mezclar(tema.pasto[alt], nb, f))
    lg.rectangle("fill", 0, y2, W, y1 - y2)   -- (se queda como figura: va en el mismo lote que los poligonos de la pista)
    if tema.lava and alt == 1 then
        -- lg.setColor(mezclar({0.9, 0.35, 0.1}, nb, f))   -- antes: tabla nueva en cada tramo y cuadro
        lg.setColor(mezclar(MX.CT.lava, nb, f))
        local r1, r2 = w1 * 1.7, w2 * 1.7
        lg.polygon("fill", x1 - r1 * 1.25, y1, x1 - r1, y1, x2 - r2, y2, x2 - r2 * 1.25, y2)
        lg.polygon("fill", x1 + r1, y1, x1 + r1 * 1.25, y1, x2 + r2 * 1.25, y2, x2 + r2, y2)
    end
    -- MaximotOS: camino de tierra del atajo (a un lado de la pista)
    if s.atajo then
        local d, wa1, wa2 = s.atajo, (s.aW1 or w1), (s.aW2 or w2)
        -- lg.setColor(mezclar(alt == 1 and {0.62, 0.45, 0.25} or {0.56, 0.4, 0.22}, nb, f))
        lg.setColor(mezclar(MX.CT.tierra[alt], nb, f))
        lg.polygon("fill", x1 + d * wa1 * 1.15, y1, x1 + d * wa1 * 1.95, y1, x2 + d * wa2 * 1.95, y2, x2 + d * wa2 * 1.15, y2)
    end
    local r1, r2 = w1 * 1.14, w2 * 1.14
    lg.setColor(mezclar(tema.borde[alt], nb, f))
    -- if tema.bordeArcoiris then lg.setColor(mezclar({arcoiris(idx * 0.08)}, nb, f)) end
    if tema.bordeArcoiris then local c = MX.CT.arco; c[1], c[2], c[3] = arcoiris(idx * 0.08); lg.setColor(mezclar(c, nb, f)) end
    lg.polygon("fill", x1 - r1, y1, x1 + r1, y1, x2 + r2, y2, x2 - r2, y2)
    lg.setColor(mezclar(tema.ruta[alt], nb, f))
    -- MaximotOS: hielo (celeste) y barro (cafe) se ven distinto
    -- if s.zona == "hielo" then lg.setColor(mezclar(alt == 1 and {0.72, 0.88, 1} or {0.64, 0.82, 0.97}, nb, f))
    -- elseif s.zona == "barro" then lg.setColor(mezclar(alt == 1 and {0.42, 0.28, 0.14} or {0.37, 0.24, 0.12}, nb, f)) end
    if s.zona == "hielo" then lg.setColor(mezclar(MX.CT.hielo[alt], nb, f))
    elseif s.zona == "barro" then lg.setColor(mezclar(MX.CT.barro[alt], nb, f)) end
    lg.polygon("fill", x1 - w1, y1, x1 + w1, y1, x2 + w2, y2, x2 - w2, y2)
    -- MaximotOS: rampa (rayas amarillas y negras) y flecha turbo
    if s.rampa then
        local cols = 8
        for k = 0, cols - 1 do
            if (k + s.rampa) % 2 == 0 then lg.setColor(mezclar(C.amarillo, nb, f)) else lg.setColor(mezclar(C.negro, nb, f)) end
            local a1, b1 = x1 - w1 + 2 * w1 * k / cols, x1 - w1 + 2 * w1 * (k + 1) / cols
            local a2, b2 = x2 - w2 + 2 * w2 * k / cols, x2 - w2 + 2 * w2 * (k + 1) / cols
            lg.polygon("fill", a1, y1, b1, y1, b2, y2, a2, y2)
        end
    end
    if s.pad then
        local c1, c2 = x1 + w1 * s.pad, x2 + w2 * s.pad
        local h1, h2 = w1 * 0.2, w2 * 0.2
        if math.floor(G.reloj * 10 + idx) % 2 == 0 then lg.setColor(mezclar(C.naranja, nb, f)) else lg.setColor(mezclar(C.rojo, nb, f)) end
        lg.polygon("fill", c1 - h1, y1, c1 + h1, y1, c2 + h2, y2, c2 - h2, y2)
        lg.setColor(mezclar(C.amarillo, nb, f))
        lg.polygon("fill", c1 - h1 * 0.75, y1, c1 + h1 * 0.75, y1, c2, y2)
    end
    if s.meta then
        local cols = 10
        for k = 0, cols - 1 do
            if (k + s.meta) % 2 == 0 then lg.setColor(mezclar(C.blanco, nb, f)) else lg.setColor(mezclar(C.negro, nb, f)) end
            local a1, b1 = x1 - w1 + 2 * w1 * k / cols, x1 - w1 + 2 * w1 * (k + 1) / cols
            local a2, b2 = x2 - w2 + 2 * w2 * k / cols, x2 - w2 + 2 * w2 * (k + 1) / cols
            lg.polygon("fill", a1, y1, b1, y1, b2, y2, a2, y2)
        end
    elseif alt == 1 and tema.lineas then
        lg.setColor(mezclar(tema.linea, nb, f))
        local l1, l2 = w1 / 45, w2 / 45
        for k = 1, 2 do
            local c1 = x1 - w1 + 2 * w1 * k / 3
            local c2 = x2 - w2 + 2 * w2 * k / 3
            lg.polygon("fill", c1 - l1, y1, c1 + l1, y1, c2 + l2, y2, c2 - l2, y2)
        end
    end
end

--[[ antes: cada sprite era una imagen y para taparlo detras de una loma se usaba setScissor (cortaba el lote)
local function dibujarSprite(img, sx, sy, ss, clip, alfa, rot, flip)
    local w, h = img:getWidth() * ss, img:getHeight() * ss
    if sy - h > clip or sx + w < 0 or sx - w > W or ss <= 0 then return end
    local corta = sy > clip
    if corta then lg.setScissor(0, 0, math.floor(W * RES + 0.5), math.max(0, math.floor(clip * RES))) end
    lg.setColor(1, 1, 1, alfa or 1)
    lg.draw(img, sx, sy, rot or 0, ss * (flip or 1), ss, img:getWidth() / 2, img:getHeight())
    if corta then lg.setScissor() end
end
]]
-- MaximotOS (optimizado): sprite del atlas; si queda medio tapado por una loma se recorta su parte de abajo
-- con un quad (asi todo sigue en el mismo lote de dibujos)
local function dibujarSprite(img, sx, sy, ss, clip, alfa, rot, flip)
    local iw, ih = img.w, img.h
    local w, h = iw * ss, ih * ss
    if sy - h > clip or sx + w < 0 or sx - w > W or ss <= 0 then return end
    lg.setColor(1, 1, 1, alfa or 1)
    if sy > clip then
        if (rot or 0) ~= 0 then
            -- lg.setScissor(0, 0, math.floor(W * RES + 0.5), math.max(0, math.floor(clip * RES)))   (antes)
            lg.setScissor(MX.tijX or 0, MX.tijY or 0, math.floor(W * RES + 0.5), math.max(0, math.floor(clip * RES)))   -- (2.0) dibujo directo
            lg.draw(ATLAS, img.q, sx, sy, rot, ss * (flip or 1), ss, iw / 2, ih)
            -- lg.setScissor()   (antes)
            if MX.tijW then lg.setScissor(MX.tijX, MX.tijY, MX.tijW, MX.tijH) else lg.setScissor() end   -- (2.0)
            return
        end
        local vis = (clip - (sy - h)) / ss
        if vis <= 0 then return end
        AT.qTmp:setViewport(img.x, img.y, iw, vis)
        lg.draw(ATLAS, AT.qTmp, sx, sy - h, 0, ss * (flip or 1), ss, iw / 2, 0)
    else
        lg.draw(ATLAS, img.q, sx, sy, rot or 0, ss * (flip or 1), ss, iw / 2, ih)
    end
end

MX.VACIO, MX.DIF_ERR, MX.DIF_CARGA, MX.TURBO_NV = {}, {1.6, 1, 0.5}, {3.2, 2.0, 1.3}, {0.5, 0.95, 1.5}   -- MaximotOS (optimizado): antes eran tablas nuevas en cada cuadro
local function nivelCarga(c) return c >= 2.6 and 3 or (c >= 1.5 and 2 or (c >= 0.7 and 1 or 0)) end
local COL_CARGA = {C.cian, C.naranja, C.morado}

-- MaximotOS (sprites nuevos): kart con 5 inclinaciones, llantas que ruedan, sombra, fuego y chispas del atlas
MX.ESC_KART = 0.8
local function dibujarKartNuevo(r, sx, sy, ss, clip, alfa)
    local g = r.ctrl.giro or 0
    local lean = 0
    if r.derrape ~= 0 then lean = r.derrape < 0 and -2 or 2
    elseif g < -0.6 then lean = -2 elseif g < -0.2 then lean = -1
    elseif g > 0.6 then lean = 2 elseif g > 0.2 then lean = 1 end
    local rot = 0
    if r.giroGolpe > 0 then
        rot = r.giroGolpe * 14
        lean = (math.floor(r.giroGolpe * 12) % 2 == 0) and -2 or 2
    elseif r.derrape ~= 0 then rot = r.derrape * 0.07 end
    local fase = (r.v or 0) > 50 and math.floor((r.dist or 0) / 90) % 2 or 0
    local img = (r.spr or S.kart[r.pi])[MX.kf(lean, fase)]
    ss = ss * MX.ESC_KART
    local salto = r.salto > 0 and math.sin(r.salto / 0.2 * math.pi) * ss * 4 or 0
    if (r.aire or 0) > 0 and (r.aireMax or 0) > 0 then
        salto = salto + math.sin(math.pi * (1 - r.aire / r.aireMax)) * ss * (8 + 10 * r.aireMax)
    end
    if r.humano and math.abs(r.x) > 1 and r.v > 1500 then salto = salto + rnd() * ss * 0.8 end
    if r.humano then MX.jx, MX.jy, MX.jss = sx, sy, ss end   -- para las particulas de tu kart
    if sy - img.h * ss > clip then return end
    local a = alfa or 1
    -- sombra (se achica cuando vuelas)
    local sh = salto > 0 and math.max(0.4, 1 - salto / (ss * 30)) or 1
    lg.setColor(0, 0, 0, 0.32 * a * sh)
    if sy <= clip then dspr(S.sombra, sx, sy, 0, 1.1 * ss * sh, 0.9 * ss * sh, 12, 3) end
    if r.mareo > 0 and math.floor(G.reloj * 20) % 2 == 0 then a = a * 0.4 end
    -- brillo de la SUPER ESTRELLA detras del kart
    if (r.estrella or 0) > 0 then
        local cr, cg, cb = arcoiris(G.reloj * 4)
        lg.setColor(cr, cg, cb, 0.55 * a)
        dspr(S.brillo, sx, sy - 9 * ss - salto, 0, ss * 2.4, ss * 2.4, 8, 8)
    end
    dibujarSprite(img, sx, sy - salto, ss, clip, a, rot)
    -- fuego del turbo saliendo de los 2 escapes
    if (r.turbo > 0 or r.cohete > 0) and sy - salto <= clip + 4 * ss then
        local largo = (r.cohete > 0 and 1.7 or 1.05) * (0.8 + rnd() * 0.4)
        local fr = S.fuego[math.floor(G.reloj * 20) % 2 + 1]
        local yy = sy - 2.6 * ss - salto
        local col = r.cohete > 0 and 0.75 or 1
        lg.setColor(1, col, col, a)
        dspr(fr, sx - 4.5 * ss, yy, 0, ss * 0.9, ss * largo, 2.5, 0)
        dspr(fr, sx + 4.5 * ss, yy, 0, ss * 0.9, ss * largo, 2.5, 0)
    end
    -- chispas del derrape (azules, naranjas y moradas segun la carga)
    if r.derrape ~= 0 and sy <= clip then
        local nv = nivelCarga(r.carga)
        local c = nv > 0 and COL_CARGA[nv] or C.blanco
        local tam = ss * (nv > 0 and 1.3 or 0.8)
        lg.setColor(c[1], c[2], c[3], a)
        for _ = 1, (nv > 0 and 4 or 2) do
            rect(sx + (-11 + rnd() * 4) * ss, sy - rnd() * 4 * ss, tam, tam)
            rect(sx + (7 + rnd() * 4) * ss, sy - rnd() * 4 * ss, tam, tam)
        end
    end
    -- IMAN (ondas moradas)
    if (r.iman or 0) > 0 then
        local k = (G.reloj * 3) % 1
        lg.setColor(0.8, 0.4, 1, 0.8 * a * (1 - k))
        local rr = (12 + 10 * k) * ss / 4.5
        dspr(S.aro, sx, sy - 9 * ss - salto, 0, rr, rr * 0.7, 4.5, 4.5)
    end
    -- CHICLE pegado (manchas rosas en las llantas)
    if (r.pegado or 0) > 0 then
        lg.setColor(1, 0.5, 0.8, 0.95 * a)
        dspr(S.sombra, sx - 9 * ss, sy - ss, 0, ss * 0.3, ss * 0.6, 12, 3)
        dspr(S.sombra, sx + 9 * ss, sy - ss, 0, ss * 0.3, ss * 0.6, 12, 3)
    end
    -- PINTURA (gotas de colores)
    if (r.pintado or 0) > 0 and not r.humano then
        lg.setColor(0.3, 0.5, 1, 0.9 * a); dspr(S.disco, sx - 3 * ss, sy - 12 * ss - salto, 0, ss * 0.35, ss * 0.35, 8, 8)
        lg.setColor(1, 0.85, 0.2, 0.9 * a); dspr(S.disco, sx + 4 * ss, sy - 8 * ss - salto, 0, ss * 0.28, ss * 0.28, 8, 8)
    end
    -- MaximotOS (contenido nuevo): congelado (BOLA DE HIELO) y destello del PORTAL
    if r.congelado or r.portalT or r.armado then MX.efectosKart(r, sx, sy, ss, salto, a) end
    -- ESCUDO (burbuja) y aro de la SUPER ESTRELLA
    if r.escudo > 0 then
        local pul = 0.6 + 0.4 * math.sin(G.reloj * 10)
        lg.setColor(0.4, 0.9, 1, 0.18 * a); dspr(S.disco, sx, sy - 9 * ss - salto, 0, ss * 1.9, ss * 1.7, 8, 8)
        lg.setColor(0.5, 0.95, 1, 0.85 * pul * a); dspr(S.aro, sx, sy - 9 * ss - salto, 0, ss * 3.4, ss * 3, 4.5, 4.5)
    end
    if (r.estrella or 0) > 0 then
        local cr, cg, cb = arcoiris(G.reloj * 4 + 0.5)
        lg.setColor(cr, cg, cb, 0.9 * a); dspr(S.aro, sx, sy - 9 * ss - salto, 0, ss * 3.6, ss * 3.2, 4.5, 4.5)
    end
end

local function dibujarKart(r, sx, sy, ss, clip, alfa)
    if ATLAS and S.sombra then return dibujarKartNuevo(r, sx, sy, ss, clip, alfa) end   -- MaximotOS (sprites nuevos)
    local frame = 1
    local g = r.ctrl.giro or 0
    if r.derrape ~= 0 then frame = r.derrape < 0 and 2 or 3
    elseif g < -0.3 then frame = 2 elseif g > 0.3 then frame = 3 end
    local rot = 0
    if r.giroGolpe > 0 then
        rot = r.giroGolpe * 14
        frame = (math.floor(r.giroGolpe * 12) % 2) + 2
    elseif r.derrape ~= 0 then rot = r.derrape * 0.1 end
    -- local img = S.kart[r.pi][frame]
    local img = (r.spr or S.kart[r.pi])[frame]   -- MaximotOS: tu kart con la pintura del garaje
    local salto = r.salto > 0 and math.sin(r.salto / 0.2 * math.pi) * ss * 4 or 0
    -- MaximotOS: vuela por la rampa o el resorte
    if (r.aire or 0) > 0 and (r.aireMax or 0) > 0 then
        salto = salto + math.sin(math.pi * (1 - r.aire / r.aireMax)) * ss * (8 + 10 * r.aireMax)
    end
    if r.humano and math.abs(r.x) > 1 and r.v > 1500 then salto = salto + rnd() * ss * 0.8 end
    if sy - 14 * ss > clip then return end
    lg.setColor(0, 0, 0, 0.3 * (alfa or 1))
    lg.ellipse("fill", sx, sy, 11 * ss, 2.2 * ss)
    local a = alfa or 1
    if r.mareo > 0 and math.floor(G.reloj * 20) % 2 == 0 then a = a * 0.4 end
    -- fuego del turbo
    if r.turbo > 0 or r.cohete > 0 then
        local largo = (r.cohete > 0 and 8 or 5) * ss * (0.8 + rnd() * 0.4)
        for _, dx in ipairs({-4, 4}) do
            lg.setColor(1, 0.55, 0.1, 0.9 * a)
            lg.polygon("fill", sx + (dx - 2) * ss, sy - 2 * ss - salto, sx + (dx + 2) * ss, sy - 2 * ss - salto, sx + dx * ss, sy - 2 * ss + largo - salto)
            lg.setColor(1, 0.95, 0.4, a)
            lg.polygon("fill", sx + (dx - 1) * ss, sy - 2 * ss - salto, sx + (dx + 1) * ss, sy - 2 * ss - salto, sx + dx * ss, sy - 2 * ss + largo * 0.55 - salto)
        end
    end
    dibujarSprite(img, sx, sy - salto, ss, clip, a, rot)
    -- chispas del derrape
    if r.derrape ~= 0 then
        local nv = nivelCarga(r.carga)
        local c = nv > 0 and COL_CARGA[nv] or C.blanco
        for _ = 1, (nv > 0 and 5 or 2) do
            for _, dx in ipairs({-9, 9}) do
                lg.setColor(c[1], c[2], c[3], a)
                local px = sx + (dx + rnd(-2, 2)) * ss
                local py = sy - rnd() * 3 * ss
                -- antes (optimizado): lg.rectangle("fill", px, py, ss * (nv > 0 and 1.2 or 0.7), ss * (nv > 0 and 1.2 or 0.7))
                rect(px, py, ss * (nv > 0 and 1.2 or 0.7), ss * (nv > 0 and 1.2 or 0.7))
            end
        end
    end
    -- MaximotOS: brillo arcoiris de la SUPER ESTRELLA
    if (r.estrella or 0) > 0 then
        lg.setColor(arcoiris(G.reloj * 4)); local cr = {lg.getColor()}
        lg.setColor(cr[1], cr[2], cr[3], 0.35 * a)
        lg.circle("fill", sx, sy - 6 * ss - salto, 15 * ss)
        lg.setColor(cr[1], cr[2], cr[3], 0.9 * a)
        lg.setLineWidth(math.max(0.5, ss * 0.8)); lg.circle("line", sx, sy - 6 * ss - salto, 15 * ss); lg.setLineWidth(1)
    end
    -- MaximotOS: IMAN (ondas moradas), CHICLE pegado (manchas rosas) y PINTURA (gotas de colores)
    if (r.iman or 0) > 0 then
        lg.setColor(0.8, 0.4, 1, 0.8 * a)
        lg.setLineWidth(math.max(0.5, ss * 0.6))
        local k = (G.reloj * 3) % 1
        lg.arc("line", "open", sx, sy - 8 * ss - salto, (10 + 8 * k) * ss, -2.4, -0.7)
        lg.setLineWidth(1)
    end
    if (r.pegado or 0) > 0 then
        lg.setColor(1, 0.5, 0.8, 0.9 * a)
        lg.ellipse("fill", sx - 7 * ss, sy - ss, 3 * ss, 1.5 * ss); lg.ellipse("fill", sx + 7 * ss, sy - ss, 3 * ss, 1.5 * ss)
    end
    if (r.pintado or 0) > 0 and not r.humano then
        lg.setColor(0.3, 0.5, 1, 0.85 * a); lg.circle("fill", sx - 3 * ss, sy - 7 * ss - salto, 2.5 * ss)
        lg.setColor(1, 0.85, 0.2, 0.85 * a); lg.circle("fill", sx + 4 * ss, sy - 5 * ss - salto, 2 * ss)
    end
    if r.escudo > 0 then
        local pul = 0.6 + 0.4 * math.sin(G.reloj * 10)
        lg.setColor(0.4, 0.9, 1, 0.8 * pul * a)
        lg.setLineWidth(math.max(0.5, ss * 0.8))
        lg.circle("line", sx, sy - 6 * ss - salto, 14 * ss)
        lg.setColor(0.4, 0.9, 1, 0.15 * a)
        lg.circle("fill", sx, sy - 6 * ss - salto, 14 * ss)
        lg.setLineWidth(1)
    end
end

local function dibujarCosa(o, s, alfa)
    local mW = W / 2
    local pz = (o.z % SEG) / SEG
    local sc = lerp(s.sc1, s.sc2, pz)
    local sx = lerp(s.x1, s.x2, pz) + sc * o.x * ANCHO * mW
    local sy = lerp(s.yp1, s.yp2, pz)
    local ss = sc * mW * U * (o.esc or 1)
    if o.tipo == "kart" then
        dibujarKart(o, sx, sy, ss, o.humano and H or s.clip, o.humano and 1 or alfa)
    --[[ antes: sombras con elipses y la caja/moneda dibujadas aparte (cada cosa cortaba el lote de dibujos)
    elseif o.tipo == "caja" then ... lg.ellipse(...) ... lg.draw(img, ...)
    elseif o.tipo == "plasma" then ... lg.circle("fill", sx, sy - 5 * ss, 6 * ss * p)
    elseif o.tipo == "globo" / "movil" then ... lg.ellipse("fill", sx, sy, ...)
    elseif o.tipo == "moneda" then ... 2 elipses
    ]]
    -- MaximotOS (sprites nuevos): todo sale del atlas
    elseif o.tipo == "caja" then
        if o.t <= 0 then
            local r, g, b = arcoiris(G.reloj * 0.6 + o.x)
            local bote = (2 + math.sin(G.reloj * 4 + o.x * 3)) * ss
            local img = S.caja
            if sy - bote - img.h * ss <= s.clip then
                lg.setColor(0, 0, 0, 0.25 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.5, ss * 0.6, 12, 3)
                local rot = math.sin(G.reloj * 2 + o.x) * 0.2
                lg.setColor(r, g, b, alfa)
                dspr(img, sx, sy - bote, rot, ss, ss, img.w / 2, img.h)
                -- signo de pregunta blanco en medio de la caja
                local q = AT.gly[63]
                lg.setColor(1, 1, 1, alfa)
                dspr(q, sx, sy - bote - img.h * ss / 2, rot, ss * 1.2, ss * 1.2, q.w / 2, 3.5)
            end
        end
    elseif o.tipo == "aceite" then
        dibujarSprite(S.aceite, sx, sy, ss, s.clip, alfa)
    elseif o.tipo == "plasma" then
        local p = 1 + 0.2 * math.sin(G.reloj * 30)
        if sy <= s.clip then lg.setColor(0.4, 0.9, 1, 0.55 * alfa); dspr(S.brillo, sx, sy - 5 * ss, 0, ss * p, ss * p, 8, 8) end
        dibujarSprite(S.plasma, sx, sy - 1.5 * ss, ss * p, s.clip, alfa)
    -- MaximotOS: cosas nuevas
    elseif o.tipo == "chicle" then
        dibujarSprite(S.chicle, sx, sy, ss, s.clip, alfa)
    elseif o.tipo == "globo" then
        local alto = math.sin(math.min(1, (o.t or 0) / 0.8) * math.pi) * 10 * ss + 6 * ss
        if sy <= s.clip then lg.setColor(0, 0, 0, 0.25 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.25, ss * 0.35, 12, 3) end
        dibujarSprite(S.globo, sx, sy - alto, ss, s.clip, alfa)
    elseif o.tipo == "movil" and o.modo then   -- MaximotOS (contenido nuevo): roca rodante, geiser y murcielago
        MX.dibujarPeligro(o, sx, sy, ss, s, alfa)
    elseif o.tipo == "movil" then
        local bote = math.abs(math.sin(G.reloj * 5 + o.fase)) * 3 * ss
        if sy <= s.clip then lg.setColor(0, 0, 0, 0.25 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.45, ss * 0.5, 12, 3) end
        dibujarSprite(o.d.img, sx, sy - bote, ss, s.clip, alfa)
    elseif o.tipo == "moneda" then
        if o.t <= 0 and sy - 9 * ss <= s.clip then
            local f = math.floor(G.reloj * 8 + o.x * 5) % 6
            local img = S.moneda[f < 4 and f + 1 or 7 - f]
            lg.setColor(1, 1, 1, alfa)
            dspr(img, sx, sy - 2 * ss, 0, ss * 0.75, ss * 0.75, 4, 8)
        end
    elseif MX.DIBUJO_OBJ[o.tipo] then   -- MaximotOS (contenido nuevo): BOLA DE HIELO, TORNADO, BOMBA y la explosion
        MX.DIBUJO_OBJ[o.tipo](o, sx, sy, ss, s, alfa)
    elseif o.tipo == "fantasma" then
        dibujarKart(o, sx, sy, ss, s.clip, alfa * 0.45)
    end
end

local cuadro = 0
local function dibujarRuta(P, camZ, camX, camY, cosas)
    cuadro = cuadro + 1
    local segs, N, tema = P.segs, P.n, P.tema
    local base = segIdx(P, camZ)
    local pct = (camZ % SEG) / SEG
    local dx = -(segs[base].curva * pct)
    local x = 0
    local maxy = H
    local cX = camX * ANCHO
    local mW, mH = W / 2, H / 2
    for n = 0, VISTA - 1 do
        local idx = (base - 1 + n) % N + 1
        local s = segs[idx]
        local cz = camZ - ((idx < base) and P.largo or 0)
        local tz1, tz2 = s.z1 - cz, s.z2 - cz
        local sc1, sc2 = PROF / math.max(tz1, 1), PROF / math.max(tz2, 1)
        local x1 = mW + sc1 * (x - cX) * mW
        local x2 = mW + sc2 * (x + dx - cX) * mW
        local y1 = HOR - sc1 * (s.y1 - camY) * mH
        local y2 = HOR - sc2 * (s.y2 - camY) * mH
        -- local w1, w2 = sc1 * ANCHO * mW, sc2 * ANCHO * mW
        local w1, w2 = sc1 * ANCHO * mW * (s.a1 or 1), sc2 * ANCHO * mW * (s.a2 or 1)   -- MaximotOS: camino angosto
        s.x1, s.yp1, s.w1, s.sc1 = x1, y1, w1, sc1
        s.x2, s.yp2, s.w2, s.sc2 = x2, y2, w2, sc2
        s.clip, s.vis, s.nc = maxy, cuadro, 0
        x = x + dx
        dx = dx + s.curva
        if tz1 > 1 and y2 < y1 and y2 < maxy then
            -- local f = math.min(1, (n / VISTA) ^ 1.6 * 0.95)
            local tm = s.tema or tema
            local f = math.min(1, (n / VISTA * (tm.nieblaK or 1)) ^ 1.6 * 0.95)   -- MaximotOS: niebla espesa en cuevas y pantanos
            -- dibujarTramo(s, idx, x1, y1, w1, x2, y2, w2, f, tm)   (antes)
            -- (3.0) optimizado: los tramos lejanos miden menos de un pixel; si el tramo no tapa el centro de
            -- ningun pixel de la pantalla no pinta nada, asi que ni se manda a la tarjeta (se ve EXACTAMENTE igual)
            local py = MX.tijY or 0
            if math.ceil(y1 * RES + py - 0.5) > math.ceil(y2 * RES + py - 0.5) then
                dibujarTramo(s, idx, x1, y1, w1, x2, y2, w2, f, tm)
            end
            maxy = y2
        end
    end
    -- karts, cajas y objetos a su tramo
    for _, o in ipairs(cosas) do
        local s = segs[segIdx(P, o.z)]
        if s.vis == cuadro then
            s.nc = s.nc + 1
            s.cosas[s.nc] = o
        end
    end
    for n = VISTA - 1, 1, -1 do
        local s = segs[(base - 1 + n) % N + 1]
        local alfa = clamp((VISTA - n) / 14, 0, 1)
        for _, sp in ipairs(s.sprites) do
            local ss = s.sc1 * mW * U * sp.d.esc
            dibujarSprite(sp.d.img, s.x1 + s.sc1 * sp.x * ANCHO * mW, s.yp1, ss, s.clip, alfa)
        end
        local c = s.cosas
        for i = 2, s.nc do  -- los mas lejanos primero
            local v = c[i]
            local j = i - 1
            while j >= 1 and c[j].z < v.z do c[j + 1] = c[j]; j = j - 1 end
            c[j + 1] = v
        end
        for k = 1, s.nc do dibujarCosa(c[k], s, alfa) end
    end
    lg.setColor(1, 1, 1)
end

-- ------------------------------------------------------------------ fisica, objetos y rivales
local DIF = {
    -- antes (Maximo dijo que estaba muy facil):
    -- {nombre = "FACIL", ia = 0.86, goma = 0.04, col = C.verde},
    -- {nombre = "NORMAL", ia = 0.935, goma = 0.06, col = C.amarillo},
    -- {nombre = "DIFICIL", ia = 0.99, goma = 0.08, col = C.rojo},
    {nombre = "FACIL", ia = 0.91, goma = 0.06, col = C.verde},
    {nombre = "NORMAL", ia = 0.97, goma = 0.09, col = C.amarillo},
    {nombre = "DIFICIL", ia = 1.02, goma = 0.12, col = C.rojo},
}
--[==[ antes: sin los objetos nuevos
local PESOS = {
    {{"turbo", 3}, {"aceite", 5}, {"plasma", 3}, {"escudo", 3}},
    {{"turbo", 4}, {"aceite", 3}, {"plasma", 4}, {"escudo", 2}, {"turbo3", 1}},
    {{"turbo", 4}, {"aceite", 1}, {"plasma", 3}, {"escudo", 2}, {"turbo3", 3}, {"cohete", 1}},
    -- {{"turbo", 3}, {"plasma", 2}, {"escudo", 1}, {"turbo3", 4}, {"cohete", 3}, {"tormenta", 1}},
    -- {{"turbo", 2}, {"plasma", 1}, {"turbo3", 4}, {"cohete", 5}, {"tormenta", 2}},
    {{"turbo", 3}, {"plasma", 2}, {"escudo", 1}, {"turbo3", 4}, {"cohete", 3}, {"tormenta", 1}, {"estrella", 2}},
    {{"turbo", 2}, {"plasma", 1}, {"turbo3", 4}, {"cohete", 4}, {"tormenta", 2}, {"estrella", 3}},
}
]==]
-- MaximotOS: IMAN y GLOBO ayudan a los de atras, CHICLE es trampa para el de adelante, RESORTE salta todo
-- (antes) local PESOS = {
-- (antes)     {{"turbo", 3}, {"aceite", 4}, {"plasma", 3}, {"escudo", 3}, {"chicle", 3}},
-- (antes)     {{"turbo", 4}, {"aceite", 2}, {"plasma", 4}, {"escudo", 2}, {"turbo3", 1}, {"chicle", 2}, {"resorte", 2}, {"globo", 1}},
-- (antes)     {{"turbo", 4}, {"aceite", 1}, {"plasma", 3}, {"escudo", 2}, {"turbo3", 3}, {"cohete", 1}, {"resorte", 2}, {"globo", 2}, {"iman", 2}},
-- (antes)     {{"turbo", 3}, {"plasma", 2}, {"escudo", 1}, {"turbo3", 4}, {"cohete", 3}, {"tormenta", 1}, {"estrella", 2}, {"iman", 3}, {"globo", 2}},
-- (antes)     {{"turbo", 2}, {"plasma", 1}, {"turbo3", 4}, {"cohete", 4}, {"tormenta", 2}, {"estrella", 3}, {"iman", 3}},
-- (antes) }
-- MaximotOS (contenido nuevo): BOLA DE HIELO y BOMBA salen en todos lados, TORNADO y PORTAL ayudan a los de atras
local PESOS = {
    {{"turbo", 3}, {"aceite", 4}, {"plasma", 3}, {"escudo", 3}, {"chicle", 3}, {"bomba", 2}, {"hielo", 1}},
    {{"turbo", 4}, {"aceite", 2}, {"plasma", 4}, {"escudo", 2}, {"turbo3", 1}, {"chicle", 2}, {"resorte", 2}, {"globo", 1}, {"hielo", 2}, {"bomba", 2}},
    {{"turbo", 4}, {"aceite", 1}, {"plasma", 3}, {"escudo", 2}, {"turbo3", 3}, {"cohete", 1}, {"resorte", 2}, {"globo", 2}, {"iman", 2},
        {"hielo", 2}, {"tornado", 2}, {"portal", 1}},
    {{"turbo", 3}, {"plasma", 2}, {"escudo", 1}, {"turbo3", 4}, {"cohete", 3}, {"tormenta", 1}, {"estrella", 2}, {"iman", 3}, {"globo", 2},
        {"tornado", 2}, {"portal", 2}},
    {{"turbo", 2}, {"plasma", 1}, {"turbo3", 4}, {"cohete", 4}, {"tormenta", 2}, {"estrella", 3}, {"iman", 3}, {"portal", 3}, {"tornado", 1}},
}
-- los objetos nuevos se abren terminando carreras (asi van saliendo poco a poco)
MX.OBJ_NUEVOS = {{id = "hielo", n = 1}, {id = "bomba", n = 3}, {id = "tornado", n = 6}, {id = "portal", n = 10}}
MX.OBJ_REQ = {}
for _, o in ipairs(MX.OBJ_NUEVOS) do MX.OBJ_REQ[o.id] = o.n end
function MX.objAbierto(id)
    local n = MX.OBJ_REQ[id]
    return not n or ((save.stats and save.stats.carreras) or 0) >= n
end
local PUNTOS = {15, 12, 10, 8, 6, 4, 2, 1}
local SUFIJO = {"RO", "DO", "RO", "TO", "TO", "TO", "MO", "VO"}

local function aviso(msg, col, t) G.msg, G.msgCol, G.msgT = msg, col or C.amarillo, t or 1.6 end

local function golpear(r, tipo)
    if r.cohete > 0 or r.fin then return false end
    if (r.estrella or 0) > 0 then return false end   -- MaximotOS: con la SUPER ESTRELLA no te pegan
    if (r.aire or 0) > 0 or r.fueraPos then return false end   -- MaximotOS: volando (o eliminado) nada te pega
    if (r.portalT or 0) > 0 then return false end   -- MaximotOS (contenido nuevo): saliendo del PORTAL nada te pega
    if r.escudo > 0 then
        r.escudo = 0
        sonar("escudo", r)
        return false
    end
    -- MaximotOS: la pintura solo ensucia (no te hace girar)
    if tipo == "pintura" then
        r.pintado = 3
        if r.humano then sonar("soltar"); MX.manchas = nil end
        r.golpes = (r.golpes or 0) + 1
        return true
    end
    if tipo == "mareo" then r.mareo = 1.6
    -- else r.giroGolpe = 1.1; r.v = r.v * 0.45 end
    elseif tipo == "pegado" then r.pegado = 1.8   -- MaximotOS: CHICLE: te quedas pegado un ratito
    elseif tipo == "congelado" then   -- MaximotOS (contenido nuevo): BOLA DE HIELO: lento y casi no puedes girar
        r.congelado = 1.8; r.v = r.v * 0.6
        if r.humano then aviso("CONGELADO!", C.cian, 1) end
    else r.giroGolpe = 1.1; r.v = r.v * 0.45 end
    r.derrape, r.carga, r.turbo = 0, 0, 0
    if r.humano then G.temblor = 0.3; sonar("golpe") end
    r.golpes = (r.golpes or 0) + 1
    -- MaximotOS: en CAZA MONEDAS se te caen 2 monedas
    if G.modo == "monedas" and (r.monedas or 0) > 0 then r.monedas = math.max(0, r.monedas - 2) end
    return true
end

-- (antes) local function tirarObjeto(r)
-- (antes)     local pos = r.pos or 8
-- (antes)     local tier = pos == 1 and 1 or (pos <= 3 and 2 or (pos <= 5 and 3 or (pos <= 7 and 4 or 5)))
-- (antes)     local suerte = r.pil.obj
-- (antes)     if suerte >= 4 and rnd() < 0.3 * (suerte - 3) then tier = math.min(5, tier + 1)
-- (antes)     elseif suerte <= 1 and rnd() < 0.25 then tier = math.max(1, tier - 1) end
-- (antes)     local lista = PESOS[tier]
-- (antes)     local total = 0
-- (antes)     for _, e in ipairs(lista) do total = total + e[2] end
-- (antes)     local x = rnd() * total
-- (antes)     for _, e in ipairs(lista) do
-- (antes)         x = x - e[2]
-- (antes)         if x <= 0 then return e[1] end
-- (antes)     end
-- (antes)     return lista[1][1]
-- (antes) end
-- MaximotOS (contenido nuevo): igual que antes, pero los objetos nuevos solo salen cuando ya se abrieron
local function tirarObjeto(r)
    local pos = r.pos or 8
    local tier = pos == 1 and 1 or (pos <= 3 and 2 or (pos <= 5 and 3 or (pos <= 7 and 4 or 5)))
    local suerte = r.pil.obj
    if suerte >= 4 and rnd() < 0.3 * (suerte - 3) then tier = math.min(5, tier + 1)
    elseif suerte <= 1 and rnd() < 0.25 then tier = math.max(1, tier - 1) end
    local lista = PESOS[tier]
    local total = 0
    for _, e in ipairs(lista) do if MX.objAbierto(e[1]) then total = total + e[2] end end
    local x = rnd() * total
    for _, e in ipairs(lista) do
        if MX.objAbierto(e[1]) then
            x = x - e[2]
            if x <= 0 then return e[1] end
        end
    end
    return lista[1][1]
end

local function usarObjeto(r)
    local o = r.obj
    if not o or r.ruleta > 0 or r.giroGolpe > 0 then return end
    if o == "turbo" then r.turbo = math.max(r.turbo, 1.2); sonar("turbo", r)
    elseif o == "aceite" then
        G.objs[#G.objs + 1] = {tipo = "aceite", dist = r.dist - 350, x = r.x, vida = 30, esc = 1.5, z = 0}
        sonar("soltar", r)
    elseif o == "plasma" then
        G.objs[#G.objs + 1] = {tipo = "plasma", dist = r.dist + 380, x = r.x, v = math.max(r.v, VMAX * 0.5) + VMAX * 0.7,
            vida = 3.2, dueno = r, esc = 1.2, z = 0}
        sonar("plasma", r)
    elseif o == "escudo" then r.escudo = 9; sonar("escudo", r)
    elseif o == "cohete" then r.cohete = 3.2; r.derrape = 0; sonar("cohete", r)
    elseif o == "estrella" then r.estrella = 6; r.turbo = math.max(r.turbo, 6); sonar("turbo", r); sonar("escudo", r)
    elseif o == "tormenta" then
        for _, q in ipairs(G.corredores) do
            if q ~= r and q.dist > r.dist then golpear(q, "mareo") end
        end
        G.rayo = 0.35
        sonar("rayo")
    -- MaximotOS: objetos nuevos
    elseif o == "chicle" then
        G.objs[#G.objs + 1] = {tipo = "chicle", dist = r.dist - 350, x = r.x, vida = 30, esc = 1.5, z = 0}
        sonar("soltar", r)
    elseif o == "resorte" then
        r.aire, r.aireMax, r.derrape, r.carga = 1.3, 1.3, 0, 0
        r.saltos = (r.saltos or 0) + 1
        sonar("salto", r)
    elseif o == "iman" then
        r.iman = 3.5
        sonar("escudo", r)
    elseif o == "globo" then
        local meta, md = nil, 7000
        for _, q in ipairs(G.corredores) do
            local d = q.dist - r.dist
            if q ~= r and not q.fueraPos and d > 0 and d < md then meta, md = q, d end
        end
        G.objs[#G.objs + 1] = {tipo = "globo", dist = r.dist + 250, x = r.x, v = math.max(r.v, VMAX * 0.5) + VMAX * 0.6,
            vida = 2.6, dueno = r, meta = meta, esc = 1.4, z = 0, t = 0}
        sonar("plasma", r)
    elseif MX.USAR_NUEVO[o] then MX.USAR_NUEVO[o](r)   -- MaximotOS (contenido nuevo)
    end
    if r.humano and MX.OBJ_REQ[o] then save.objUsados[o] = true end
    r.usados = (r.usados or 0) + 1
    r.cant = r.cant - 1
    if r.cant <= 0 then r.obj = nil; r.cant = 0 end
    r.tObj = 0
end

local function cerebroIA(r, dt, P)
    local c = r.ctrl
    local i0 = segIdx(P, r.z)
    local cur, curMax = 0, 0
    for k = 2, 20, 3 do
        local cv = P.segs[(i0 - 1 + k) % P.n + 1].curva
        cur = cur + cv
        if math.abs(cv) > math.abs(curMax) then curMax = cv end
    end
    cur = cur / 7
    r.lineaT = (r.lineaT or 0) - dt
    if r.lineaT <= 0 then r.lineaT = 1.5 + rnd() * 2.5; r.linea = (rnd() - 0.5) * 0.7 end
    local obj = clamp(cur * 0.13, -0.6, 0.6) + r.linea
    for _, q in ipairs(G.corredores) do
        if q ~= r then
            local d = q.dist - r.dist
            if d > 0 and d < 900 and math.abs(q.x - obj) < 0.3 then obj = obj + (obj >= q.x and 0.35 or -0.35) end
        end
    end
    for _, o in ipairs(G.objs) do
        -- if o.tipo == "aceite" then
        -- (antes) if o.tipo == "aceite" or o.tipo == "chicle" then   -- MaximotOS: el chicle tambien se esquiva
        if o.tipo == "aceite" or o.tipo == "chicle" or o.tipo == "bomba" then   -- MaximotOS (contenido nuevo): la bomba tambien
            local d = o.dist - r.dist
            if d > 0 and d < 1600 and math.abs(o.x - obj) < 0.3 then obj = obj + (obj >= o.x and 0.4 or -0.4) end
        end
    end
    -- MaximotOS: los rivales esquivan los obstaculos (casi siempre)
    for _, o in ipairs(P.obst or MX.VACIO) do   -- antes: P.obst or {} (tabla nueva cada vez)
        local d = o.z - r.z
        if d < -P.largo / 2 then d = d + P.largo end
        if d > 0 and d < 1800 and math.abs(o.x - obj) < 0.3 then obj = obj + (obj >= o.x and 0.4 or -0.4) end
    end
    -- MaximotOS: cada rival tiene su forma de ser (ESTILOS): esquiva, empuja, busca flechas turbo y atajos, y a veces se equivoca
    local es = r.estilo or MX.ESTILOS.equilibrado
    for _, o in ipairs(P.moviles or MX.VACIO) do   -- antes: P.moviles or {}
        local d = o.z - r.z
        if d < -P.largo / 2 then d = d + P.largo end
        if d > 0 and d < 1500 * es.esquiva and math.abs(o.x - obj) < 0.35 then obj = obj + (obj >= o.x and 0.45 or -0.45) end
    end
    if es.choca then
        for _, q in ipairs(G.corredores) do
            if q ~= r and not q.fueraPos and math.abs(q.dist - r.dist) < 500 and math.abs(q.x - r.x) < 0.7 then obj = q.x; break end
        end
    end
    if es.bloquea then obj = MX.iaLinea(r, obj, dt) end   -- MaximotOS (contenido nuevo): SOMBRA se pone delante de ti
    local sAde = P.segs[(i0 - 1 + 6) % P.n + 1]
    if sAde.pad and r.decidePad ~= sAde.i then r.decidePad = sAde.i; r.vaPad = rnd() < es.pads end
    if sAde.pad and r.vaPad then obj = sAde.pad end
    local lim = 0.85
    local sAt = P.segs[(i0 - 1 + 4) % P.n + 1]
    if sAt.atajo or P.segs[i0].atajo then
        if r.vaAtajo == nil then r.vaAtajo = rnd() < es.atajo end
        if r.vaAtajo then obj = (sAt.atajo or P.segs[i0].atajo) * 1.55; lim = 1.7 end
    else
        r.vaAtajo = nil
    end
    local anA = math.min(P.segs[i0].a2 or 1, P.segs[(i0 - 1 + 5) % P.n + 1].a1 or 1)
    if anA < 1 then lim = math.min(lim, anA - 0.18) end
    -- obj = clamp(obj, -0.85, 0.85)
    obj = clamp(obj, -lim, lim)
    local pct = r.v / VMAX
    local s = P.segs[i0]
    local man = 0.85 + 0.08 * r.pil.man
    local ff = (2 * pct * pct * s.curva * CENTRIF) / (GIRO * man * math.max(0.2, math.min(1, pct * 1.6)))
    c.giro = clamp((obj - r.x) * 3 + ff, -1, 1)
    -- MaximotOS: errores de vez en cuando (menos en DIFICIL, nunca los jefes) y la pintura no los deja ver
    r.errorT = (r.errorT or 0) - dt
    if r.errorT <= 0 and not r.jefe and rnd() < dt * 0.035 * es.error * MX.DIF_ERR[G.dif or 2] then   -- antes: ({1.6, 1, 0.5})[G.dif or 2]
        r.errorT, r.errorDir = 0.8, (rnd() < 0.5 and -1 or 1)
    end
    if r.errorT > 0 then c.giro = clamp(c.giro + r.errorDir * 0.7, -1, 1) end
    if (r.pintado or 0) > 0 then c.giro = clamp(c.giro + math.sin(G.t * 9 + r.pi) * 0.6, -1, 1) end
    c.acel, c.freno, c.derrape = true, false, false
    if math.abs(curMax) >= 6 and pct > 0.88 then c.acel = false end
    if es.frena and math.abs(curMax) >= 4.5 and pct > 0.8 then c.acel = false end
    if es.recta or es.tira or es.salta then MX.iaExtra(r, c, dt, P, curMax, pct) end   -- MaximotOS (contenido nuevo)
    -- en las curvas los rivales ganan turbos (como si derraparan)
    -- if math.abs(s.curva) >= 3 and (G.dif or 2) >= 2 then
    if math.abs(s.curva) >= 3 then  -- MaximotOS: en FACIL tambien derrapan, y mas seguido en los otros
        r.iaCarga = (r.iaCarga or 0) + dt
        -- if r.iaCarga > ((G.dif == 3) and 1.8 or 2.8) then r.iaCarga = 0; r.turbo = math.max(r.turbo, 0.6) end
        -- if r.iaCarga > (({3.2, 2.0, 1.3})[G.dif or 2]) then r.iaCarga = 0; r.turbo = math.max(r.turbo, 0.7) end
        if r.iaCarga > MX.DIF_CARGA[G.dif or 2] / es.derrape then r.iaCarga = 0; r.turbo = math.max(r.turbo, 0.7) end   -- MaximotOS
    end
    if r.obj and r.ruleta <= 0 then
        r.tObj = (r.tObj or 0) + dt
        r.tUso = (r.tUso or 1) - dt
        if r.tUso <= 0 then
            r.tUso = 0.4 + rnd() * 1.2
            local o = r.obj
            local usar = false
            -- if o == "turbo" or o == "escudo" or o == "cohete" or o == "tormenta" then usar = rnd() < 0.5
            -- MaximotOS: cada estilo usa los objetos a su manera (antes la ESTRELLA nunca la usaban)
            -- if o == "turbo" or o == "escudo" or o == "cohete" or o == "tormenta" or o == "estrella" then usar = rnd() < es.uso   (antes)
            if o == "turbo" or o == "escudo" or o == "cohete" or o == "tormenta" or o == "estrella" or o == "dorado" then usar = rnd() < es.uso   -- (2.0) TURBO DORADO
            elseif o == "resorte" then usar = rnd() < es.uso * 0.6 or r.tObj > 10
            elseif o == "iman" or o == "globo" then
                usar = r.tObj > 12
                for _, q in ipairs(G.corredores) do
                    local d = q.dist - r.dist
                    if q ~= r and not q.fueraPos and d > 300 and d < 5000 and rnd() < es.uso + 0.2 then usar = true end
                end
            elseif o == "chicle" then
                usar = r.tObj > (es.guarda and 20 or 10)
                for _, q in ipairs(G.corredores) do
                    local d = r.dist - q.dist
                    if q ~= r and d > 0 and d < 1500 then usar = true end
                end
            elseif o == "plasma" then
                usar = r.tObj > 8
                for _, q in ipairs(G.corredores) do
                    local d = q.dist - r.dist
                    if q ~= r and d > 0 and d < 3500 and math.abs(q.x - r.x) < 0.4 then usar = true end
                end
            elseif o == "aceite" then
                usar = r.tObj > 10
                for _, q in ipairs(G.corredores) do
                    local d = r.dist - q.dist
                    if q ~= r and d > 0 and d < 2000 then usar = true end
                end
            -- MaximotOS (contenido nuevo): los objetos nuevos se usan cuando hay alguien adelante
            elseif o == "hielo" or o == "tornado" or o == "bomba" then
                usar = r.tObj > (r.jefe and 3 or 8)   -- el jefe no se los guarda
                local cerca = o == "bomba" and 1500 or 200
                for _, q in ipairs(G.corredores) do
                    local d = q.dist - r.dist
                    if q ~= r and not q.fueraPos and d > cerca and d < 5000 and rnd() < es.uso + 0.2 then usar = true end
                end
            elseif o == "portal" then usar = r.tObj > 2 and rnd() < es.uso + 0.3
            end
            if usar then usarObjeto(r) end
        end
    end
    return c
end

-- MaximotOS (optimizado): la lista de mandos se pide solo cuando se conecta o desconecta uno
function MX.mandos()
    if not MX.listaMandos then MX.listaMandos = love.joystick.getJoysticks() end
    return MX.listaMandos
end
function love.joystickadded() MX.listaMandos = nil end
function love.joystickremoved() MX.listaMandos = nil end
local function leerControles(r, dt)
    local c = r.ctrl
    local kb = love.keyboard.isDown
    local gx, a, b, dz = 0, false, false, false
    -- for _, js in ipairs(love.joystick.getJoysticks()) do   -- antes: lista nueva en cada cuadro
    for _, js in ipairs(MX.mandos()) do
        if js:isGamepad() then
            local ax = js:getGamepadAxis("leftx")
            if math.abs(ax) > 0.25 then gx = ax end
            if js:isGamepadDown("dpleft") then gx = -1 elseif js:isGamepadDown("dpright") then gx = 1 end
            a = a or js:isGamepadDown("a")
            b = b or js:isGamepadDown("b")
            dz = dz or js:isGamepadDown("rightshoulder", "y") or js:getGamepadAxis("triggerright") > 0.5
        end
    end
    if kb("left", "a") then gx = -1 elseif kb("right", "d") then gx = 1 end
    c.giro = c.giro + (gx - c.giro) * math.min(1, dt * 12)
    if math.abs(gx) < 0.01 and math.abs(c.giro) < 0.05 then c.giro = 0 end
    c.freno = b or kb("s", "down", "x")
    c.acel = (a or kb("w", "up", "z", "j") or save.auto) and not c.freno
    c.derrape = dz or kb("space", "lshift", "rshift", "k")
    return c
end

local function fisica(r, c, dt, P)
    local pil = r.pil
    local s = P.segs[segIdx(P, r.z)]
    local vtop = VMAX * (0.94 + 0.03 * pil.vel) * r.skill
    if r.turbo > 0 then vtop = vtop * 1.28; r.turbo = r.turbo - dt end
    if r.cohete > 0 then vtop = VMAX * 1.45; r.cohete = r.cohete - dt end
    if r.mareo > 0 then vtop = vtop * 0.55; r.mareo = r.mareo - dt end
    if r.escudo > 0 then r.escudo = r.escudo - dt end
    if (r.estrella or 0) > 0 then r.estrella = r.estrella - dt; vtop = vtop * 1.08 end
    if r.salto > 0 then r.salto = r.salto - dt end
    -- MaximotOS: efectos de los objetos nuevos y de las trampas de la pista
    if (r.pegado or 0) > 0 then r.pegado = r.pegado - dt; vtop = vtop * 0.5 end
    if (r.pintado or 0) > 0 then r.pintado = r.pintado - dt; vtop = vtop * 0.9 end
    if (r.congelado or 0) > 0 then r.congelado = r.congelado - dt; vtop = vtop * 0.45 end   -- MaximotOS (contenido nuevo): BOLA DE HIELO
    if (r.portalT or 0) > 0 then r.portalT = r.portalT - dt end
    if (r.iman or 0) > 0 then
        r.iman = r.iman - dt
        local meta, md = nil, 6000
        for _, q in ipairs(G.corredores) do
            local d = q.dist - r.dist
            if q ~= r and not q.fueraPos and d > 0 and d < md then meta, md = q, d end
        end
        if meta then
            vtop = vtop * 1.22
            if r.v < vtop then r.v = math.min(vtop, r.v + VMAX * 0.8 * dt) end
            r.x = r.x + clamp(meta.x - r.x, -1, 1) * dt * 1.3
        end
    end
    r.padT = math.max(0, (r.padT or 0) - dt)
    r.rampaCD = math.max(0, (r.rampaCD or 0) - dt)
    r.reboteT = math.max(0, (r.reboteT or 0) - dt)
    local enAire = (r.aire or 0) > 0
    if enAire then
        r.aire = r.aire - dt
        if r.aire <= 0 then
            -- aterriza: si fue un salto grande sale con turbo
            r.aire = 0
            if r.aireMax > 0.9 then
                r.turbo = math.max(r.turbo, 0.7)
                if r.humano then sonar("miniturbo"); aviso("GRAN SALTO!", C.cian, 0.9) end
            elseif r.humano then sonar("tope") end
        end
    end
    local ancho = MX.ancho(s, r.z)
    local enAtajo = s.atajo and r.x * s.atajo > 1.08 and r.x * s.atajo < 2.0
    if s.zona == "barro" and not enAire and r.turbo <= 0 and r.cohete <= 0 then vtop = vtop * 0.72 end
    if not enAire then
        if s.pad and r.padT <= 0 and math.abs(r.x - s.pad) < 0.24 then
            r.turbo = math.max(r.turbo, 1.1); r.padT = 0.6
            if r.humano then sonar("miniturbo") end
        end
        if s.rampa and r.rampaCD <= 0 and r.v > VMAX * 0.3 then
            -- (antes) r.aire = 0.4 + 0.7 * r.v / VMAX; r.aireMax = r.aire; r.rampaCD = 1
            r.aire = (0.4 + 0.7 * r.v / VMAX) * ((s.tema or P.tema).lunar and 1.6 or 1); r.aireMax = r.aire; r.rampaCD = 1   -- MaximotOS: en la luna vuelas mas
            r.saltos = (r.saltos or 0) + 1
            r.derrape, r.carga = 0, 0
            if r.humano then sonar("salto") end
        end
        if s.viento then r.x = r.x + s.viento * dt * 0.5 * (0.6 + 0.4 * math.sin(G.t * 2.5)) end
        if G.mod == "viento" then r.x = r.x + math.sin(G.t * 0.7) * dt * 0.35 end
    end
    if enAtajo and r.humano and not r.atajoZona then
        r.atajoZona = true
        aviso("ATAJO!", C.verde, 1)
        MX.stat("atajos", 1)
    end
    if not s.atajo then r.atajoZona = nil end
    local acc = VMAX * (0.28 + 0.07 * pil.acel)
    local pct = r.v / VMAX
    -- local fuera = math.abs(r.x) > 1
    local fuera = math.abs(r.x) > ancho and not enAire and not enAtajo   -- MaximotOS: camino angosto, saltos y atajos
    if r.giroGolpe > 0 then
        r.giroGolpe = r.giroGolpe - dt
        r.v = math.max(0, r.v - r.v * 2.2 * dt)
    else
        if r.cohete > 0 then
            -- el cohete maneja solo por el centro
            c.giro = clamp(-r.x * 2 + (2 * pct * pct * s.curva * CENTRIF) / GIRO, -1, 1)
            c.acel = true
        end
        if r.derrape == 0 then
            -- if c.derrape and math.abs(c.giro) > 0.35 and pct > 0.45 and not fuera and r.cohete <= 0 then
            if c.derrape and math.abs(c.giro) > 0.35 and pct > 0.45 and not fuera and r.cohete <= 0 and not enAire then
                r.derrape = c.giro > 0 and 1 or -1
                r.carga, r.salto = 0, 0.2
                if r.humano then sonar("salto") end
            end
        else
            if not c.derrape or pct < 0.35 or fuera then
                local nv = nivelCarga(r.carga)
                if nv > 0 then
                    r.turbo = math.max(r.turbo, MX.TURBO_NV[nv])   -- antes: ({0.5, 0.95, 1.5})[nv]
                    r.miniturbos = (r.miniturbos or 0) + 1
                    if r.humano then sonar("miniturbo") end
                    if nv >= 4 and MX.V2 then MX.V2.ultra(r) end   -- (2.0) ULTRA TURBO
                end
                r.derrape, r.carga = 0, 0
            else
                local antes = nivelCarga(r.carga)
                r.carga = r.carga + dt * ((c.giro * r.derrape > 0.3) and 1.5 or 1)
                if r.humano and nivelCarga(r.carga) > antes then sonar("chispa") end
            end
        end
        local g = c.giro
        if r.derrape ~= 0 then g = r.derrape * 0.7 + c.giro * 0.5 end
        if (r.congelado or 0) > 0 then g = g * 0.25 end   -- MaximotOS (contenido nuevo): congelado casi no giras
        local man = 0.85 + 0.08 * pil.man
        -- r.x = r.x + g * dt * GIRO * man * math.min(1, pct * 1.6)
        -- MaximotOS: en el aire casi no giras; en el hielo resbalas (el kart tarda en hacer caso)
        local vel = g * GIRO * man * math.min(1, pct * 1.6) * (enAire and 0.35 or 1)
        if s.zona == "hielo" and not enAire then
            r.vx = (r.vx or 0) + (vel - (r.vx or 0)) * math.min(1, dt * 2.2)
        elseif G.mod == "lluvia" then
            r.vx = (r.vx or 0) + (vel - (r.vx or 0)) * math.min(1, dt * 6)
        else
            r.vx = vel
        end
        r.x = r.x + r.vx * dt
        if c.acel then r.v = r.v + acc * dt * (1.15 - 0.6 * clamp(r.v / vtop, 0, 1))
        elseif c.freno then r.v = r.v - VMAX * 1.3 * dt
        else r.v = r.v - VMAX * 0.3 * dt end
        if (r.turbo > 0 or r.cohete > 0) and r.v < vtop then r.v = math.min(vtop, r.v + VMAX * 1.5 * dt) end
    end
    -- r.x = r.x - dt * 2 * pct * pct * s.curva * CENTRIF * (r.derrape ~= 0 and 0.75 or 1)
    local resb = (s.zona == "hielo" and not enAire) and 1.35 or 1   -- MaximotOS: en el hielo la curva te avienta mas
    r.x = r.x - dt * 2 * pct * pct * s.curva * CENTRIF * (r.derrape ~= 0 and 0.75 or 1) * resb
    if fuera and r.turbo <= 0 and r.cohete <= 0 and r.v > VMAX * 0.42 then r.v = r.v - VMAX * 1.4 * dt end
    if r.v > vtop then r.v = math.max(vtop, r.v - VMAX * 1.2 * dt) end
    r.v = math.max(0, r.v)
    -- choque con arboles, rocas y postes
    -- if math.abs(r.x) > 1.05 then
    if not enAire and math.abs(r.x) > ancho + 0.05 then   -- MaximotOS: en el camino angosto chocas con las vallas
        for paso = 0, 1 do
            local sp = P.segs[segIdx(P, r.z - paso * SEG)]
            for _, d in ipairs(sp.sprites) do
                if math.abs(r.x - d.x) < d.d.ancho + 0.1 then
                    if d.d.rebote then
                        -- valla: rebotas hacia adentro y pierdes un poco de velocidad
                        if r.reboteT <= 0 then
                            r.v = r.v * 0.8; r.reboteT = 0.3
                            if r.humano then sonar("tope"); G.temblor = 0.1 end
                        end
                        r.x = (r.x > 0 and 1 or -1) * math.max(0.1, ancho - 0.04)
                        r.vx = 0
                        break
                    end
                    if r.v > VMAX * 0.15 and r.humano then sonar("choque"); G.temblor = 0.2 end
                    r.v = math.min(r.v, VMAX * 0.12)
                    r.x = r.x - (r.x > 0 and 0.15 or -0.15)
                    break
                end
            end
        end
    end
    r.x = clamp(r.x, -2.6, 2.6)
    r.dist = r.dist + r.v * dt
    if enAtajo then r.dist = r.dist + r.v * dt * 0.6 end   -- MaximotOS: el atajo es mas corto
    r.z = r.dist % P.largo
end

local function choques(lista)
    for i = 1, #lista do
        local a = lista[i]
        for j = i + 1, #lista do
            local b = lista[j]
            local d = b.dist - a.dist
            -- if math.abs(d) < 320 and math.abs(a.x - b.x) < 0.26 then
            if math.abs(d) < 320 and math.abs(a.x - b.x) < 0.26 and not a.fueraPos and not b.fueraPos
                and (a.aire or 0) <= 0 and (b.aire or 0) <= 0 then   -- MaximotOS: los eliminados y los que vuelan no chocan
                local atras, adelante = a, b
                if d < 0 then atras, adelante = b, a end
                if atras.cohete > 0 and adelante.cohete <= 0 then golpear(adelante, "giro")
                elseif adelante.cohete <= 0 and atras.v > adelante.v then atras.v = adelante.v * 0.95 end
                local pa, pb = a.pil.peso, b.pil.peso
                local dir = (a.x < b.x) and -1 or 1
                a.x = a.x + dir * 0.12 * pb / (pa + pb)
                b.x = b.x - dir * 0.12 * pa / (pa + pb)
                if (a.humano or b.humano) and (G.topeT or 0) <= 0 then sonar("tope"); G.topeT = 0.3 end
            end
        end
    end
end

--[[ antes: se creaba una funcion nueva en cada cuadro
local function ordenar()
    table.sort(G.orden, function(a, b)
        -- MaximotOS: en ELIMINACION los que salieron van al final (el ultimo eliminado mas arriba)
        if a.fueraPos and b.fueraPos then return a.fueraPos < b.fueraPos end
        if a.fueraPos then return false end
        if b.fueraPos then return true end
        -- MaximotOS: en CAZA MONEDAS gana el que tiene mas monedas
        if G.modo == "monedas" and (a.monedas or 0) ~= (b.monedas or 0) then return (a.monedas or 0) > (b.monedas or 0) end
        if a.fin and b.fin then return a.fin < b.fin end
        if a.fin then return true end
        if b.fin then return false end
        return a.dist > b.dist
    end)
]]
-- MaximotOS (optimizado): la misma funcion de comparar siempre
local function compararOrden(a, b)
    if a.fueraPos and b.fueraPos then return a.fueraPos < b.fueraPos end
    if a.fueraPos then return false end
    if b.fueraPos then return true end
    if G.modo == "monedas" and (a.monedas or 0) ~= (b.monedas or 0) then return (a.monedas or 0) > (b.monedas or 0) end
    if a.fin and b.fin then return a.fin < b.fin end
    if a.fin then return true end
    if b.fin then return false end
    return a.dist > b.dist
end
local function ordenar()
    table.sort(G.orden, compararOrden)
    for i, r in ipairs(G.orden) do r.pos = i end
end

-- ------------------------------------------------------------------ MaximotOS: modos nuevos, monedas, logros y fantasma
function MX.stat(k, n) save.stats[k] = math.min(99999999, (save.stats[k] or 0) + (n or 0)) end

-- DUELO DE JEFES: uno contra uno. Cada jefe se abre al ganarle al anterior y al ganarle se vuelve piloto.
MX.JEFES = {
    {pi = 12, pista = 2, skill = 0.99, cada = 9, frase = "NADIE ME GANA EN LAS DUNAS!"},
    {pi = 13, pista = 7, skill = 1.02, cada = 7, frase = "LA CIUDAD ES MIA!"},
    {pi = 14, pista = 23, skill = 1.05, cada = 6, frase = "SOY EL REY DE LAS NUBES!"},
}
function MX.jefeAbierto(k) return k == 1 or save.jefes[k - 1] == true end
-- MaximotOS (contenido nuevo): JEFE 4, TITANIO, en el CASTILLO SOMBRIO. Es mas grande y tira objetos nuevos
MX.JEFES[4] = {pi = 19, pista = 30, skill = 1.06, cada = 5, esc = 1.5, frase = "MI CASTILLO, MIS REGLAS!",
    objs = {"bomba", "hielo", "tornado", "plasma", "chicle"}}
MX.OBJS_JEFE = {"plasma", "aceite", "chicle", "globo", "turbo"}

-- sorpresas que pueden tocar en CARRERA LIBRE y en la COPA SORPRESA
MX.MODS = {
    {id = "noche", nombre = "NOCHE"}, {id = "lluvia", nombre = "LLUVIA RESBALOSA"},
    {id = "viento", nombre = "VIENTO LOCO"}, {id = "cajas", nombre = "OBJETOS DOBLES"},
}

function MX.armarParrilla()
    if G.modo == "crono" or G.modo == "explorar" then return {G.piloto} end
    if G.modo == "jefe" then return {MX.JEFES[G.jefe].pi, G.piloto} end
    local orden = {}
    if G.gp and G.gp.carrera > 1 and G.gp.roster then
        for i, pi in ipairs(G.gp.roster) do orden[i] = pi end
        table.sort(orden, function(a, b)
            local pa, pb = G.gp.puntos[a] or 0, G.gp.puntos[b] or 0
            if pa ~= pb then return pa < pb end
            return a > b
        end)
        return orden
    end
    local pool = {}
    for i, pil in ipairs(PILOTOS) do if i ~= G.piloto and not pil.jefe then pool[#pool + 1] = i end end
    for i = #pool, 2, -1 do local k = rnd(i); pool[i], pool[k] = pool[k], pool[i] end
    local n = G.modo == "monedas" and 3 or 7
    for i = 1, math.min(n, #pool) do orden[i] = pool[i] end
    orden[#orden + 1] = G.piloto
    if G.gp then
        G.gp.roster = {}
        for i, pi in ipairs(orden) do G.gp.roster[i] = pi end
    end
    return orden
end

function MX.prepararCarrera(P)
    G.autopiloto = MX.autopilotoPrueba
    G.elim, G.limite, G.jefeT, G.fant, G.grab = nil, nil, nil, nil, nil
    G.premio, G.novedades, G.jefeGanado = nil, nil, nil
    MX.manchas = nil
    -- sorpresa del dia
    G.mod, G.modNombre = nil, nil
    if (G.modo == "libre" and rnd() < 0.35) or (G.gp and COPAS[G.gp.copa].sorpresa) then
        local m = MX.MODS[rnd(#MX.MODS)]
        G.mod, G.modNombre = m.id, m.nombre
    end
    -- monedas en la pista (en CAZA MONEDAS hay muchisimas)
    G.monedasPista = {}
    if G.modo ~= "crono" then
        local cada = G.modo == "monedas" and 22 or 70
        local i = 40
        while i < P.n - 30 do
            local x = ({-0.5, 0, 0.5})[rnd(3)]
            for k = 0, 4 do
                local s = P.segs[i + k * 2]
                G.monedasPista[#G.monedasPista + 1] = {tipo = "moneda", z = (i + k * 2 - 0.5) * SEG, x = x * (s.a1 or 1), t = 0, esc = 1.6}
            end
            i = i + cada + rnd(cada)
        end
    end
    if G.modo == "elim" then
        G.vueltasCarrera = math.huge
        local int = ({22, 18, 15})[G.dif or 2]
        G.elim = {int = int, t = int + 4}
    elseif G.modo == "monedas" then
        G.vueltasCarrera = math.huge
        G.limite = 75
    elseif G.modo == "jefe" then
        G.jefeT = MX.JEFES[G.jefe].cada
    elseif G.modo == "crono" then
        -- grabamos tu carrera; si hay un fantasma guardado, corre contigo
        G.grab, G.grabT = {}, 0
        local f = save.fantasmas[G.pistaIdx]
        if f then
            local d, x = {}, {}
            for a, b in f.s:gmatch("(-?%d+)/(-?%d+)") do d[#d + 1] = tonumber(a); x[#x + 1] = tonumber(b) / 100 end
            if #d > 2 then
                local pi = tonumber(f.pi) or 1
                G.fant = {d = d, x = x, obj = {tipo = "fantasma", pi = pi, pil = PILOTOS[pi], ctrl = {giro = 0}, derrape = 0,
                    giroGolpe = 0, salto = 0, turbo = 0, cohete = 0, mareo = 0, escudo = 0, carga = 0, aire = 0,
                    x = x[1], dist = d[1], z = d[1] % P.largo, esc = 1, v = 0}}
            end
        end
    end
end

function MX.actualizarModo(dt, P)
    local j = G.jugador
    -- cosas que cruzan la pista de lado a lado
    -- (antes) for _, m in ipairs(P.moviles) do m.x = math.sin(G.t * m.vel + m.fase) * m.amp end
    for _, m in ipairs(P.moviles) do
        if m.modo then MX.moverPeligro(m, dt, P)   -- MaximotOS (contenido nuevo): roca rodante, geiser y murcielago
        else m.x = math.sin(G.t * m.vel + m.fase) * m.amp end
    end
    for _, q in ipairs(G.corredores) do
        if (q.movT or 0) > 0 then q.movT = q.movT - dt
        elseif (q.aire or 0) <= 0 then
            for _, m in ipairs(P.moviles) do
                local dz = q.z - m.z
                if dz > P.largo / 2 then dz = dz - P.largo elseif dz < -P.largo / 2 then dz = dz + P.largo end
                -- (antes) if math.abs(dz) < 170 and math.abs(q.x - m.x) < 0.18 then
                if m.activo ~= false and math.abs(dz) < 170 and math.abs(q.x - m.x) < (m.ancho or 0.18) then   -- MaximotOS: el geiser solo pega cuando sale
                    q.movT = 1.2
                    if golpear(q, "giro") and q.humano then aviso("CUIDADO!", C.rojo, 0.8) end
                    break
                end
            end
        end
    end
    -- monedas (en CAZA MONEDAS ya no se juntan cuando se acaba el tiempo)
    local juntar = not (G.modo == "monedas" and G.finT)
    for _, c in ipairs(G.monedasPista) do
        if c.t > 0 then c.t = c.t - dt
        elseif juntar then
            for _, q in ipairs(G.corredores) do
                local dz = q.z - c.z
                if dz > P.largo / 2 then dz = dz - P.largo elseif dz < -P.largo / 2 then dz = dz + P.largo end
                if math.abs(dz) < 220 and math.abs(q.x - c.x) < 0.2 and not q.fueraPos then
                    c.t = G.modo == "monedas" and 6 or 25
                    q.monedas = (q.monedas or 0) + 1
                    if q.humano then sonar("moneda") end
                    break
                end
            end
        end
    end
    -- ELIMINACION: cada ratito sale el ultimo lugar
    if G.elim and not G.finT then
        local e = G.elim
        e.t = e.t - dt
        if e.t <= 0 then
            e.t = e.int
            local ultimo, vivos = nil, 0
            for k = #G.orden, 1, -1 do
                local r = G.orden[k]
                if not r.fueraPos then
                    vivos = vivos + 1
                    if not ultimo then ultimo = r end
                end
            end
            if ultimo then
                ultimo.fueraPos = vivos
                if ultimo.humano then
                    aviso("ELIMINADO!", C.rojo, 3); G.finT = 0; sonar("golpe")
                else
                    aviso(ultimo.pil.nombre .. " FUERA!", C.naranja, 1.6); sonar("rayo")
                    for k, r in ipairs(G.corredores) do if r == ultimo then table.remove(G.corredores, k); break end end
                    if vivos - 1 <= 1 then aviso("GANASTE!", C.oro, 3); G.finT = 0; sonar("meta") end
                end
            end
        end
    end
    -- CAZA MONEDAS: se acaba el tiempo
    if G.limite and not G.finT then
        G.limite = G.limite - dt
        if G.limite <= 0 then G.limite = 0; G.finT = 0; sonar("meta"); aviso("SE ACABO EL TIEMPO!", C.amarillo, 3) end
    end
    -- DUELO DE JEFES: el jefe recibe un objeto cada tantos segundos
    if G.jefeT then
        G.jefeT = G.jefeT - dt
        if G.jefeT <= 0 then
            G.jefeT = MX.JEFES[G.jefe].cada
            for _, r in ipairs(G.corredores) do
                if r.jefe and not r.obj and r.ruleta <= 0 then
                    -- (antes) local lista = {"plasma", "aceite", "chicle", "globo", "turbo"}
                    local lista = MX.JEFES[G.jefe].objs or MX.OBJS_JEFE   -- MaximotOS (contenido nuevo): TITANIO tira bombas y hielo
                    r.obj, r.cant = lista[rnd(#lista)], 1
                end
            end
        end
    end
    -- fantasma: grabar tu carrera y mover el fantasma guardado
    if G.grab and not j.fin then
        while G.t >= G.grabT do
            G.grab[#G.grab + 1] = math.floor(j.dist) .. "/" .. math.floor(j.x * 100 + 0.5)
            G.grabT = G.grabT + 0.2
        end
    end
    if G.fant then
        local f = G.fant
        local k = G.t / 0.2 + 1
        local i = math.floor(k)
        if i >= #f.d then f.obj.oculto = true
        else
            local t = k - i
            f.obj.dist = lerp(f.d[i], f.d[i + 1], t)
            f.obj.x = lerp(f.x[i], f.x[i + 1], t)
            f.obj.z = f.obj.dist % P.largo
            f.obj.oculto = nil
        end
    end
end

function MX.foto()
    local f = {pil = {}, copa = {}}
    for i = 1, #PILOTOS do f.pil[i] = pilotoAbierto(i) end
    for c = 1, #COPAS do f.copa[c] = copaAbierta(c) end
    f.obj = {}   -- MaximotOS (contenido nuevo): objetos nuevos
    for _, o in ipairs(MX.OBJ_NUEVOS) do f.obj[o.id] = MX.objAbierto(o.id) end
    return f
end
function MX.novedades(antes, lista)
    lista = lista or {}
    for c = 1, #COPAS do if not antes.copa[c] and copaAbierta(c) then lista[#lista + 1] = "NUEVA COPA: " .. COPAS[c].nombre .. "!" end end
    for i = 1, #PILOTOS do if not antes.pil[i] and pilotoAbierto(i) then lista[#lista + 1] = "NUEVO PILOTO: " .. PILOTOS[i].nombre .. "!" end end
    for _, o in ipairs(MX.OBJ_NUEVOS) do   -- MaximotOS (contenido nuevo)
        if antes.obj and not antes.obj[o.id] and MX.objAbierto(o.id) then lista[#lista + 1] = "NUEVO OBJETO: " .. NOMBRE_OBJ[o.id] .. "!" end
    end
    return lista
end

local function cuantasPinturas() local n = 0; for _ in pairs(save.pinturas) do n = n + 1 end; return n end
local function algunOro() for c = 1, #COPAS do if mejorTrofeo(c) >= 3 then return true end end; return false end
MX.LOGROS = {
    {id = "victoria", nombre = "PRIMERA VICTORIA", txt = "GANA UNA CARRERA", premio = 20, ok = function() return save.stats.victorias >= 1 end},
    {id = "carreras10", nombre = "PILOTO DE VERDAD", txt = "TERMINA 10 CARRERAS", premio = 30, ok = function() return save.stats.carreras >= 10 end},
    {id = "carreras50", nombre = "VETERANO", txt = "TERMINA 50 CARRERAS", premio = 80, ok = function() return save.stats.carreras >= 50 end},
    {id = "derrape", nombre = "REY DEL DERRAPE", txt = "HAZ 100 MINITURBOS", premio = 40, ok = function() return save.stats.miniturbos >= 100 end},
    {id = "saltos", nombre = "VOLADOR", txt = "SALTA 30 VECES", premio = 30, ok = function() return save.stats.saltos >= 30 end},
    {id = "atajo", nombre = "EXPLORADOR", txt = "USA UN ATAJO", premio = 20, ok = function() return save.stats.atajos >= 1 end},
    {id = "oro", nombre = "CAMPEON", txt = "GANA UN TROFEO DE ORO", premio = 50, ok = algunOro},
    {id = "elim", nombre = "SOBREVIVIENTE", txt = "GANA UNA ELIMINACION", premio = 40, ok = function() return save.stats.elimGanadas >= 1 end},
    {id = "monedas30", nombre = "BOLSILLO LLENO", txt = "30 MONEDAS EN CAZA MONEDAS", premio = 30, ok = function() return save.stats.maxMonedas >= 30 end},
    {id = "jefe1", nombre = "CAZA JEFES", txt = "DERROTA A UN JEFE", premio = 50, ok = function() return save.jefes[1] end},
    {id = "jefes", nombre = "LEYENDA", txt = "DERROTA A LOS 3 JEFES", premio = 100, ok = function() return save.jefes[1] and save.jefes[2] and save.jefes[3] end},
    {id = "fantasma", nombre = "MAS RAPIDO QUE TU", txt = "GANALE A TU FANTASMA", premio = 30, ok = function() return save.stats.fantasmas >= 1 end},
    {id = "limpio", nombre = "SIN GOLPES", txt = "GANA SIN QUE TE PEGUEN", premio = 40, ok = function() return save.stats.limpio >= 1 end},
    {id = "pinturas", nombre = "COLECCIONISTA", txt = "TEN 5 PINTURAS", premio = 50, ok = function() return cuantasPinturas() >= 5 end},
    {id = "rico", nombre = "TESORO", txt = "JUNTA 500 MONEDAS EN TOTAL", premio = 50, ok = function() return save.stats.monedasTot >= 500 end},
    {id = "sorpresa", nombre = "SORPRENDENTE", txt = "TROFEO EN COPA SORPRESA", premio = 40, ok = function() return mejorTrofeo(6) >= 1 end},
}
-- MaximotOS (contenido nuevo): logros nuevos
MX.LOGROS[#MX.LOGROS + 1] = {id = "copaLeyenda", nombre = "LEYENDA DORADA", txt = "TROFEO EN COPA LEYENDA", premio = 60, ok = function() return mejorTrofeo(7) >= 1 end}
MX.LOGROS[#MX.LOGROS + 1] = {id = "jefe4", nombre = "REY DEL CASTILLO", txt = "DERROTA A TITANIO", premio = 80, ok = function() return save.jefes[4] == true end}
MX.LOGROS[#MX.LOGROS + 1] = {id = "probador", nombre = "PROBADOR", txt = "USA LOS 4 OBJETOS NUEVOS", premio = 40, ok = function()
    local o = save.objUsados
    return (o.hielo and o.tornado and o.bomba and o.portal) == true
end}
MX.LOGROS[#MX.LOGROS + 1] = {id = "congelador", nombre = "CONGELADOR", txt = "CONGELA A 10 RIVALES", premio = 30, ok = function() return save.stats.congelados >= 10 end}
MX.LOGROS[#MX.LOGROS + 1] = {id = "bombazo", nombre = "BOMBAZO", txt = "PEGALE A 10 CON BOMBAS", premio = 30, ok = function() return save.stats.bombazos >= 10 end}
function MX.revisarLogros(lista)
    for _ = 1, 3 do   -- un logro puede dar monedas que abren otro
        local otro = false
        for _, l in ipairs(MX.LOGROS) do
            if not save.logros[l.id] and l.ok() then
                save.logros[l.id] = true
                save.monedas = math.min(999999, save.monedas + l.premio)
                MX.stat("monedasTot", l.premio)
                -- if lista then lista[#lista + 1] = "LOGRO: " .. l.nombre .. " +" .. l.premio end   (antes)
                -- (logros) ahora sale el cartel del logro nuevo (con sus PM): sin aviso doble. Las monedas se dan igual.
                if lista and not MX.LG then lista[#lista + 1] = "LOGRO: " .. l.nombre .. " +" .. l.premio end
                otro = true
            end
        end
        if not otro then break end
    end
end

function MX.finCarrera(res)
    local j = G.jugador
    local antes = MX.foto()
    local lugar = 1
    for i, e in ipairs(res) do if e.r == j then lugar = i end end
    G.lugarJugador = lugar
    local premio = j.monedas or 0
    if G.modo == "libre" or G.modo == "gp" or G.modo == "elim" then premio = premio + (({10, 7, 5, 4, 3, 2, 1, 1})[lugar] or 0)
    elseif G.modo == "monedas" then if lugar == 1 then premio = premio + 15 end
    elseif G.modo == "jefe" then if lugar == 1 then premio = premio + 40 end
    elseif G.modo == "crono" then if G.nuevoRecord then premio = premio + 5 end end
    G.premio = premio
    save.monedas = math.min(999999, save.monedas + premio)
    MX.stat("monedasTot", premio)
    MX.stat("carreras", 1)
    MX.stat("miniturbos", j.miniturbos or 0)
    MX.stat("saltos", j.saltos or 0)
    if lugar == 1 and #res > 1 then
        MX.stat("victorias", 1)
        if (j.golpes or 0) == 0 then MX.stat("limpio", 1) end
        if G.modo == "elim" then MX.stat("elimGanadas", 1) end
    end
    if G.modo == "monedas" then save.stats.maxMonedas = math.max(save.stats.maxMonedas, j.monedas or 0) end
    if G.modo == "jefe" and lugar == 1 then
        G.jefeGanado = true
        save.jefes[G.jefe] = true
    end
    -- if G.modo == "crono" and G.nuevoRecord and G.grab and #G.grab > 2 then
    --     if G.fant then MX.stat("fantasmas", 1); G.fantasmaVencido = true else G.fantasmaVencido = nil end
    --     save.fantasmas[G.pistaIdx] = {pi = G.piloto, s = table.concat(G.grab, ",")}
    -- end
    -- MaximotOS: el fantasma se guarda si no habia o si le ganaste (aunque el record sea de otra carrera)
    G.fantasmaVencido, G.fantasmaNuevo = nil, nil
    local jt = G.jugador.fin
    if G.modo == "crono" and jt and G.grab and #G.grab > 2 then
        local f = save.fantasmas[G.pistaIdx]
        local ft = f and tonumber(f.t)
        if not f or not ft or jt < ft then
            if G.fant then MX.stat("fantasmas", 1); G.fantasmaVencido = true end
            save.fantasmas[G.pistaIdx] = {pi = G.piloto, s = table.concat(G.grab, ","), t = math.floor(jt * 100 + 0.5) / 100}
            G.fantasmaNuevo = true
        end
    end
    G.novedades = MX.novedades(antes)
    MX.revisarLogros(G.novedades)
end

-- EXPLORAR no tiene meta: las monedas se guardan al salir
function MX.salirExplorar()
    if G.modo == "explorar" and G.jugador and (G.jugador.monedas or 0) > 0 then
        save.monedas = math.min(999999, save.monedas + G.jugador.monedas)
        MX.stat("monedasTot", G.jugador.monedas)
        G.jugador.monedas = 0
        MX.revisarLogros()
        guardar()
    end
end

local function nuevaCarrera(pistaIdx)
    local P = PISTAS[pistaIdx]
    G.pista, G.pistaIdx = P, pistaIdx
    G.objs = {}
    for _, c in ipairs(P.cajas) do c.t = 0 end
    --[==[ antes: corrian siempre los 8 pilotos
    local orden = {}
    -- if G.modo == "crono" then orden = {G.piloto}
    if G.modo == "crono" or G.modo == "explorar" then orden = {G.piloto}   -- MaximotOS: explorar es solito
    elseif G.gp and G.gp.carrera > 1 then
        for i = 1, #PILOTOS do orden[i] = i end
        table.sort(orden, function(a, b)
            local pa, pb = G.gp.puntos[a], G.gp.puntos[b]
            if pa ~= pb then return pa < pb end
            return a > b
        end)
    else
        for i = 1, #PILOTOS do if i ~= G.piloto then orden[#orden + 1] = i end end
        for i = #orden, 2, -1 do local j = rnd(i); orden[i], orden[j] = orden[j], orden[i] end
        orden[#orden + 1] = G.piloto
    end
    ]==]
    -- MaximotOS: ahora hay 14 pilotos; en cada carrera salen 7 rivales al azar (o el jefe en el DUELO)
    local orden = MX.armarParrilla()
    G.corredores = {}
    local d = DIF[G.dif or 2]
    for k, pi in ipairs(orden) do
        local r = {tipo = "kart", pil = PILOTOS[pi], pi = pi, humano = (pi == G.piloto),
            x = (k % 2 == 1) and -0.4 or 0.4, dist = -150 - (k - 1) * 260, v = 0, derrape = 0, carga = 0,
            turbo = 0, cohete = 0, mareo = 0, escudo = 0, giroGolpe = 0, salto = 0, ruleta = 0, cant = 0,
            vueltas = -1, inicioVuelta = 0, ctrl = {giro = 0}, skill = 1, linea = 0, esc = 1}
        -- MaximotOS: campos nuevos
        r.aire, r.aireMax, r.monedas, r.saltos, r.vx = 0, 0, 0, 0, 0
        r.estilo = MX.ESTILOS[PILOTOS[pi].estilo] or MX.ESTILOS.equilibrado
        r.z = r.dist % P.largo
        if r.humano then
            G.jugador = r
            r.spr = MX.spritesKart(pi, save.pintura[pi] or 1)
        else r.base = d.ia * (0.96 + 0.04 * rnd()); r.skill = r.base end
        if G.modo == "jefe" and not r.humano then
            local jf = MX.JEFES[G.jefe]
            r.jefe, r.esc, r.base, r.skill = true, 1.3, jf.skill, jf.skill
            if jf.esc then r.esc = jf.esc end   -- MaximotOS (contenido nuevo): TITANIO es mas grande
            r.estilo = MX.ESTILOS.agresivo
        end
        G.corredores[k] = r
    end
    G.rival = nil
    -- if #G.corredores > 1 then
    if #G.corredores > 1 and G.modo ~= "jefe" then
        local rival = G.corredores[rnd(#G.corredores - 1)]
        -- if not rival.humano then rival.base = rival.base + 0.02 end
        if not rival.humano then rival.base = rival.base + 0.02; G.rival = rival end   -- MaximotOS: el rival del dia te habla
    end
    if G.modo == "crono" then G.jugador.obj, G.jugador.cant = "turbo", 3 end
    -- MaximotOS: un viaje es 1 vuelta (son 4 pistas); explorar nunca se acaba
    G.vueltasCarrera = P.explorar and math.huge or (P.viaje and 1 or VUELTAS)
    G.parteActual = 1
    MX.prepararCarrera(P)
    G.orden = {}
    for i, r in ipairs(G.corredores) do G.orden[i] = r end
    ordenar()
    G.cuenta, G.t, G.finT, G.goT = 3.99, 0, nil, 0
    G.cieloX, G.temblor, G.rayo, G.msgT = 0, 0, 0, 0
    G.acelAntes = nil
    G.lugarFin = 0
    G.estado = "carrera"
    -- tocarMusica(P.musica, 0)
    -- MaximotOS: cada carrera toca una cancion distinta a la anterior, y en otro tono
    local cand = {}
    for i = 1, #CANCIONES do if i ~= G.ultCancion then cand[#cand + 1] = i end end
    G.ultCancion = cand[rnd(#cand)]
    local TONOS = {0, 2, -2, 3, -3, 5}
    tocarMusica(G.ultCancion, TONOS[rnd(#TONOS)])
    sonar("beep")
end

local function terminarCarrera()
    local P = G.pista
    local res = {}
    for _, r in ipairs(G.orden) do
        local t = r.fin
        -- if not t then t = G.t + ((G.vueltasCarrera or VUELTAS) * P.largo - r.dist) / math.max(r.v, VMAX * 0.6) end
        if not t and G.vueltasCarrera ~= math.huge then t = G.t + ((G.vueltasCarrera or VUELTAS) * P.largo - r.dist) / math.max(r.v, VMAX * 0.6) end
        res[#res + 1] = {r = r, t = t or (G.t + #res)}
    end
    -- table.sort(res, function(a, b) return a.t < b.t end)
    -- MaximotOS: en ELIMINACION y CAZA MONEDAS el orden ya viene listo (quien sobrevive / quien tiene mas monedas)
    if G.modo ~= "elim" and G.modo ~= "monedas" then table.sort(res, function(a, b) return a.t < b.t end) end
    G.res = res
    G.nuevoRecord, G.nuevaVuelta = false, false
    local j = G.jugador
    local rec = save.rec[G.pistaIdx] or {}
    if j.fin and (not rec.total or j.fin < rec.total) then rec.total = j.fin; G.nuevoRecord = true end
    if j.mejorVuelta and (not rec.vuelta or j.mejorVuelta < rec.vuelta) then rec.vuelta = j.mejorVuelta; G.nuevaVuelta = true end
    save.rec[G.pistaIdx] = rec
    if G.gp then
        for i, e in ipairs(res) do
            G.gp.puntos[e.r.pi] = G.gp.puntos[e.r.pi] + PUNTOS[i]
            e.pts = PUNTOS[i]
        end
    end
    MX.finCarrera(res)   -- MaximotOS: monedas, logros, fantasma, jefes y pilotos nuevos
    guardar()
    G.estado = "resultado"
    if SFX.motor then SFX.motor:stop() end   -- MaximotOS (arreglo): el motor seguia sonando en la pantalla de resultados
    MX.resultadoT = G.reloj                  -- MaximotOS (arreglo): un ratito sin aceptar (si venias apretando A no te saltas la pantalla)
    G.sel = 1
end

local function actualizarCarrera(dt)
    local P = G.pista
    local j = G.jugador
    G.topeT = (G.topeT or 0) - dt
    if G.cuenta > 0 then
        local antes = math.ceil(G.cuenta)
        G.cuenta = G.cuenta - dt
        local acel = leerControles(j, dt).acel
        if acel and not G.acelAntes then G.acelAntes = G.cuenta end
        if not acel then G.acelAntes = nil end
        if G.cuenta <= 0 then
            sonar("ya")
            G.goT = 0.9
            -- arranque perfecto: acelerar justo cuando sale el "1"
            if G.acelAntes and G.acelAntes < 1.6 and G.acelAntes > 0.4 then j.turbo = 1.0; sonar("turbo"); aviso("ARRANQUE TURBO!", C.cian) end
            for _, r in ipairs(G.corredores) do if not r.humano and rnd() < 0.4 then r.turbo = 0.6 end end
        elseif math.ceil(G.cuenta) < antes then sonar("beep") end
    else
        G.t = G.t + dt
        G.goT = math.max(0, G.goT - dt)
        for _, r in ipairs(G.corredores) do
            if not r.humano then
                local m = r.base
                local gap = r.dist - j.dist
                local goma = DIF[G.dif or 2].goma
                if gap > 3000 then m = m * (1 - goma * 0.6) elseif gap < -2500 then m = m * (1 + goma) end
                r.skill = r.skill + (m - r.skill) * math.min(1, dt)
            end
            local ctrl
            -- if r.humano and not r.fin and not G.autopiloto then ctrl = leerControles(r, dt)
            if r.humano and not r.fin and not G.autopiloto and not r.fueraPos then ctrl = leerControles(r, dt)   -- MaximotOS
            else ctrl = cerebroIA(r, dt, P) end
            if r.humano and G.usar then usarObjeto(r) end
            fisica(r, ctrl, dt, P)
            if r.ruleta > 0 then
                r.ruleta = r.ruleta - dt
                if r.ruleta <= 0 then
                    local o = tirarObjeto(r)
                    if o == "turbo3" then r.obj, r.cant = "turbo", 3 else r.obj, r.cant = o, 1 end
                    if G.mod == "cajas" and r.cant == 1 then r.cant = 2 end   -- MaximotOS: sorpresa CAJAS DOBLES
                    if r.humano then sonar("listo") end
                end
            end
            -- vueltas
            local v = math.floor(r.dist / P.largo)
            if v > r.vueltas then
                r.vueltas = v
                if v >= 1 and not r.fin then
                    local tv = G.t - r.inicioVuelta
                    r.inicioVuelta = G.t
                    if not r.mejorVuelta or tv < r.mejorVuelta then r.mejorVuelta = tv end
                    if v >= (G.vueltasCarrera or VUELTAS) then
                        r.fin = G.t
                        G.lugarFin = G.lugarFin + 1
                        if r.humano then
                            G.finT = 0
                            sonar("meta")
                        end
                    elseif r.humano and not P.explorar then
                        sonar("vuelta")
                        -- aviso(v == VUELTAS - 1 and "ULTIMA VUELTA!" or ("VUELTA " .. (v + 1)), v == VUELTAS - 1 and C.rojo or C.amarillo)
                        local ult = v == VUELTAS - 1 and G.vueltasCarrera == VUELTAS   -- MaximotOS: en ELIMINACION no hay ultima vuelta
                        aviso(ult and "ULTIMA VUELTA!" or ("VUELTA " .. (v + 1)), ult and C.rojo or C.amarillo)
                    end
                elseif v == 0 then r.inicioVuelta = G.t end
            end
        end
        G.usar = false
        choques(G.corredores)
        -- MaximotOS: si chocas con un obstaculo das un giro (el cohete y la estrella te protegen)
        for _, q in ipairs(G.corredores) do
            q.obstT = math.max(0, (q.obstT or 0) - dt)
            -- if q.obstT <= 0 and q.salto <= 0 then
            if q.obstT <= 0 and q.salto <= 0 and (q.aire or 0) <= 0 then   -- MaximotOS: saltando pasas por encima
                for _, o in ipairs(P.obst) do
                    local dz = q.z - o.z
                    if dz > P.largo / 2 then dz = dz - P.largo elseif dz < -P.largo / 2 then dz = dz + P.largo end
                    if math.abs(dz) < 160 and math.abs(q.x - o.x) < 0.15 then
                        q.obstT = 1.2
                        if golpear(q, "giro") and q.humano then aviso("CUIDADO!", C.rojo, 0.8) end
                        break
                    end
                end
            end
        end
        -- cajas
        if G.modo ~= "crono" then
            for _, c in ipairs(P.cajas) do
                if c.t > 0 then c.t = c.t - dt
                else
                    for _, q in ipairs(G.corredores) do
                        local dz = q.z - c.z
                        if dz > P.largo / 2 then dz = dz - P.largo elseif dz < -P.largo / 2 then dz = dz + P.largo end
                        if math.abs(dz) < 300 and math.abs(q.x - c.x) < 0.2 then
                            c.t = 3
                            if not q.obj and q.ruleta <= 0 then
                                q.ruleta = q.humano and 1.2 or 0.5
                                if q.humano then sonar("caja") end
                            end
                            break
                        end
                    end
                end
            end
        end
        -- aceite y plasma
        for i = #G.objs, 1, -1 do
            local o = G.objs[i]
            o.vida = o.vida - dt
            if o.tipo == "plasma" then
                o.dist = o.dist + o.v * dt
                local mejor, md = nil, 2600
                for _, q in ipairs(G.corredores) do
                    local d = q.dist - o.dist
                    if q ~= o.dueno and d > -100 and d < md then mejor, md = q, d end
                end
                if mejor then o.x = o.x + clamp(mejor.x - o.x, -1, 1) * dt * 1.6 end
            end
            -- MaximotOS: el globo vuela hacia el de adelante
            if o.tipo == "globo" then
                o.t = o.t + dt
                o.dist = o.dist + o.v * dt
                if o.meta and not o.meta.fueraPos then o.x = o.x + clamp(o.meta.x - o.x, -1, 1) * dt * 3 end
            end
            if MX.MOVER_OBJ[o.tipo] then MX.MOVER_OBJ[o.tipo](o, dt) end   -- MaximotOS (contenido nuevo): hielo, tornado y bomba
            o.z = o.dist % P.largo
            if MX.CHOQUE_OBJ[o.tipo] then MX.CHOQUE_OBJ[o.tipo](o)   -- MaximotOS (contenido nuevo): el tornado y la bomba chocan a su manera
            else
            for _, q in ipairs(G.corredores) do
                -- if (o.tipo ~= "plasma" or q ~= o.dueno or o.vida < 2.6) and math.abs(q.dist - o.dist) < 260 and math.abs(q.x - o.x) < 0.24 then
                --     golpear(q, "giro")
                local ancho = o.tipo == "globo" and 0.4 or 0.24
                -- (antes) if (o.tipo ~= "plasma" or q ~= o.dueno or o.vida < 2.6) and not (o.tipo == "globo" and q == o.dueno)
                if ((o.tipo ~= "plasma" and o.tipo ~= "hielo") or q ~= o.dueno or o.vida < 2.6) and not (o.tipo == "globo" and q == o.dueno)
                    and math.abs(q.dist - o.dist) < 260 and math.abs(q.x - o.x) < ancho then
                    -- (antes) golpear(q, o.tipo == "chicle" and "pegado" or (o.tipo == "globo" and "pintura" or "giro"))
                    local pego = golpear(q, o.tipo == "chicle" and "pegado" or (o.tipo == "globo" and "pintura" or (o.tipo == "hielo" and "congelado" or "giro")))
                    if pego and o.tipo == "hielo" and o.dueno and o.dueno.humano and q ~= o.dueno then MX.stat("congelados", 1) end
                    o.vida = 0
                    break
                end
            end
            end
            if math.abs(o.x) > 1.4 then o.vida = 0 end
            if o.vida <= 0 then table.remove(G.objs, i) end
        end
        MX.actualizarModo(dt, P)   -- MaximotOS: monedas, cosas que se mueven, ELIMINACION, CAZA MONEDAS, jefe y fantasma
        ordenar()
        -- MaximotOS: al pasar de una pista a la siguiente sale su nombre y cambia la cancion
        local sp = P.segs[segIdx(P, j.z)]
        if P.partes and sp.parte and sp.parte ~= G.parteActual then
            G.parteActual = sp.parte
            aviso(P.partes[sp.parte].nombre, C.cian, 2.2)
            sonar("vuelta")
            local cand = {}
            for i = 1, #CANCIONES do if i ~= G.ultCancion then cand[#cand + 1] = i end end
            G.ultCancion = cand[rnd(#cand)]
            tocarMusica(G.ultCancion, 0)
        end
        if G.finT then
            G.finT = G.finT + dt
            if G.finT > 4 then terminarCarrera() end
        end
    end
    -- camara y efectos
    local s = P.segs[segIdx(P, j.z)]
    G.cieloX = G.cieloX + s.curva * (j.v / VMAX) * dt * 14
    G.temblor = math.max(0, G.temblor - dt)
    G.rayo = math.max(0, G.rayo - dt)
    G.msgT = math.max(0, G.msgT - dt)
    if save.sonido and G.estado == "carrera" then
        if not SFX.motor:isPlaying() then SFX.motor:play() end
        SFX.motor:setPitch(0.55 + (j.v / VMAX) * 1.5 + (j.turbo > 0 and 0.2 or 0))
        SFX.motor:setVolume(0.13)
    end
end

-- ------------------------------------------------------------------ interfaz
local TECLA = {A = "ESPACIO", B = "ESC", START = "ENTER", X = "E", R1 = "SHIFT", ["+"] = "WASD"}
local COLBOTON = {A = C.verde, B = C.rojo, START = C.amarillo, X = C.azul, R1 = C.morado, ["+"] = C.gris}

--[[ antes: rectangulo y linea de LOVE (cortaban el lote de dibujos del texto)
local function panel(x, y, w, h, borde, a)
    lg.setColor(C.fondo[1], C.fondo[2], C.fondo[3], a or 0.88)
    lg.rectangle("fill", x, y, w, h)
    color(borde or C.oscuro)
    lg.setLineWidth(1)
    lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end
]]
-- MaximotOS (sprites nuevos): panel con borde, brillo arriba y sombra abajo (todo del atlas)
local function panel(x, y, w, h, borde, a)
    a = a or 0.88
    lg.setColor(C.fondo[1], C.fondo[2], C.fondo[3], a)
    rect(x, y, w, h)
    lg.setColor(1, 1, 1, 0.06 * a)
    rect(x + 1, y + 1, w - 2, math.min(3, h / 3))
    lg.setColor(0, 0, 0, 0.35 * a)
    rect(x + 1, y + h, w, 1)
    local b = borde or C.oscuro
    lg.setColor(b[1], b[2], b[3], 1)
    rect(x, y, w, 1); rect(x, y + h - 1, w, 1); rect(x, y + 1, 1, h - 2); rect(x + w - 1, y + 1, 1, h - 2)
end

local function botones(lista, y)
    local partes, total = {}, 0
    for i, b in ipairs(lista) do
        local nom = usaTeclado and (TECLA[b[1]] or b[1]) or b[1]
        local wb = anchoTxt(nom, 1) + 4
        local wl = anchoTxt(b[2], 1)
        partes[i] = {nom, wb, b[2], wl, COLBOTON[b[1]] or C.gris}
        total = total + wb + 3 + wl + (i < #lista and 9 or 0)
    end
    local x = W / 2 - total / 2
    for _, p in ipairs(partes) do
        -- color(p[5]); lg.rectangle("fill", x, y, p[2], 9)
        color(p[5]); rect(x, y, p[2], 9)   -- MaximotOS (optimizado)
        lg.setColor(0, 0, 0, 0.3); rect(x, y + 8, p[2], 1)
        texto(p[1], x + 2, y + (9 - 7 * punto(1)) / 2, 1, C.negro)
        x = x + p[2] + 3
        textoS(p[3], x, y + (9 - 7 * punto(1)) / 2, 1, C.blanco)
        x = x + p[4] + 9
    end
end

local function dibujarMapaLineas(P, ox, oy, tam)
    lg.push()
    lg.translate(ox, oy)
    lg.scale(tam)
    lg.setLineWidth(3.2 / tam); color(C.negro, 0.7); lg.line(P.mapa)
    lg.setLineWidth(1.6 / tam); color(C.blanco, 0.95); lg.line(P.mapa)
    lg.pop()
    lg.setLineWidth(1)
end
-- MaximotOS (optimizado): en la carrera la linea del mapa se dibuja una sola vez en un canvas chiquito
-- (antes se calculaban ~600 puntos de linea en cada cuadro)
-- (en los menus tambien: lg.line con la tabla del mapa hacia ~20 KB de basura en cada cuadro)
MX.mapaC = {}
function MX.mapaCanvas(P, tam)
    local m = MX.mapaC[tam]   -- uno por tamano (carrera y menus)
    if m and m.P == P and m.res == RES then return m.c end
    local px = math.ceil(tam * RES) + 4
    if not m or m.px ~= px then m = {c = lg.newCanvas(px, px), px = px}; m.c:setFilter("nearest", "nearest"); MX.mapaC[tam] = m end
    m.P, m.tam, m.res = P, tam, RES
    local cv = lg.getCanvas()
    lg.push("all")
    lg.setCanvas(m.c)
    lg.setScissor()   -- (2.0) con el dibujo directo hay tijera puesta; el mapa chiquito no la usa
    lg.clear(0, 0, 0, 0)
    lg.origin()
    lg.scale(RES, RES)
    lg.setLineStyle("rough")
    local ox = 2 / RES + (tam - P.mapaW * tam) / 2
    local oy = 2 / RES + (tam - P.mapaH * tam) / 2
    dibujarMapaLineas(P, ox, oy, tam)
    lg.pop()
    lg.setCanvas(cv)
    return m.c
end
local function dibujarMapa(P, x, y, tam, corredores)
    local ox = x + (tam - P.mapaW * tam) / 2
    local oy = y + (tam - P.mapaH * tam) / 2
    --[[ antes: la linea se dibujaba siempre
    lg.push() ... lg.line(P.mapa) ... lg.pop()
    ]]
    lg.setColor(1, 1, 1)
    lg.draw(MX.mapaCanvas(P, tam), x - 2 / RES, y - 2 / RES, 0, 1 / RES, 1 / RES)
    -- color(C.amarillo); lg.rectangle("fill", ox + P.mx[1] * tam - 1.5, oy + P.my[1] * tam - 0.5, 3, 1)
    color(C.amarillo); rect(ox + P.mx[1] * tam - 1.5, oy + P.my[1] * tam - 0.5, 3, 1)
    if corredores then
        for k = #corredores, 1, -1 do
            local r = corredores[k]
            local i = segIdx(P, r.z)
            local px, py = ox + P.mx[i] * tam, oy + P.my[i] * tam
            if r.humano then
                -- color(C.negro); lg.circle("fill", px, py, 2.6)
                -- color(r.pil.x); lg.circle("fill", px, py, 2)
                color(C.negro); dspr(S.disco, px, py, 0, 2.8 / 8, 2.8 / 8, 8, 8)
                color(C.blanco); dspr(S.disco, px, py, 0, 2.3 / 8, 2.3 / 8, 8, 8)
                color(r.pil.x); dspr(S.disco, px, py, 0, 1.7 / 8, 1.7 / 8, 8, 8)
            else
                -- color(r.pil.x); lg.circle("fill", px, py, 1.4)
                color(C.negro); dspr(S.disco, px, py, 0, 1.9 / 8, 1.9 / 8, 8, 8)
                color(r.pil.x); dspr(S.disco, px, py, 0, 1.4 / 8, 1.4 / 8, 8, 8)
            end
        end
    end
end

local function dibujarIcono(nombre, cx, cy, tam)
    local img = S.icono[nombre]
    if not img then return end
    local s = tam / math.max(img:getWidth(), img:getHeight())
    lg.setColor(1, 1, 1)
    -- lg.draw(img, cx, cy, 0, s, s, img:getWidth() / 2, img:getHeight() / 2)
    dspr(img, cx, cy, 0, s, s, img.w / 2, img.h / 2)
end

local function camaraJugador()
    local P, j = G.pista, G.jugador
    local s = P.segs[segIdx(P, j.z)]
    local jy = lerp(s.y1, s.y2, (j.z % SEG) / SEG)
    return (j.dist - PZ) % P.largo, j.x, jy + CAM_ALTO
end

-- MaximotOS: clima de cada pista (lluvia, nieve, brasas, hojas, confeti, luciernagas, cometas)
-- Las gotas no se guardan: la posicion sale del reloj, asi no gasta memoria. Se mueven mas rapido si vas rapido.
--[[ antes: con rectangulos, lineas y circulos de LOVE (ahora todo sale del atlas, mas abajo)
local function dibujarClimaViejo(tema, j)
    local cl = tema.clima
    if not cl then return end
    local t = G.reloj
    local vel = j and (j.v / VMAX) or 0.5
    for k = 1, 60 do
        local bx, by = (k * 37.3) % W, (k * 53.7) % H
        if cl == "lluvia" then
            local x, y = (bx - t * 40) % W, (by + t * (220 + vel * 120) + k * 9) % H
            lg.setColor(0.7, 0.8, 1, 0.45); lg.rectangle("fill", x, y, 1, 5 + vel * 3)
        elseif cl == "nieve" and k <= 45 then
            local x, y = (bx + math.sin(t * 1.5 + k) * 8) % W, (by + t * (25 + vel * 60)) % H
            lg.setColor(1, 1, 1, 0.8); lg.rectangle("fill", x, y, 1 + k % 2, 1 + k % 2)
        elseif cl == "brasas" and k <= 35 then
            local x, y = (bx + math.sin(t * 2 + k) * 5) % W, (by - t * (30 + vel * 40)) % H
            if k % 2 == 0 then lg.setColor(1, 0.6, 0.15, 0.8) else lg.setColor(1, 0.9, 0.3, 0.8) end
            lg.rectangle("fill", x, y, 1, 1)
        elseif cl == "hojas" and k <= 18 then
            local x, y = (bx - t * (35 + vel * 50)) % W, (by + t * 20 + math.sin(t * 3 + k) * 6) % H
            if k % 2 == 0 then lg.setColor(1, 0.55, 0.2, 0.85) else lg.setColor(1, 0.85, 0.3, 0.85) end
            lg.rectangle("fill", x, y, 2, 1)
        elseif cl == "confeti" and k <= 40 then
            local x, y = (bx + math.sin(t + k) * 10) % W, (by + t * (30 + vel * 40)) % H
            lg.setColor(arcoiris(k * 0.13 + t * 0.2)); lg.rectangle("fill", x, y, 1 + k % 2, 1)
        elseif cl == "luciernagas" and k <= 16 then
            local x, y = (bx + math.sin(t * 0.8 + k) * 12) % W, HOR + 4 + (by + math.cos(t * 0.6 + k) * 6) % (H - HOR - 10)
            lg.setColor(0.8, 1, 0.4, 0.4 + 0.4 * math.sin(t * 4 + k)); lg.rectangle("fill", x, y, 1, 1)
        elseif cl == "cometas" and k <= 4 then
            local x, y = (bx * 3 + t * 60 * (1 + k % 2)) % (W + 60) - 30, (by % HOR) * 0.8 + 4
            lg.setColor(1, 1, 1, 0.9); lg.rectangle("fill", x, y, 2, 1)
            lg.setColor(arcoiris(k * 0.25)); lg.line(x, y + 0.5, x - 12, y + 0.5)
        -- MaximotOS: burbujas (bajo el mar) y rafagas de viento
        elseif cl == "burbujas" and k <= 24 then
            local x, y = (bx + math.sin(t * 2 + k) * 4) % W, (by - t * (20 + k % 5 * 6)) % H
            lg.setColor(0.8, 1, 1, 0.6); lg.circle("line", x, y, 1 + k % 2)
        elseif cl == "viento" and k <= 14 then
            local dir = tema.dir or 1
            local x, y = (bx + dir * t * (160 + k * 7)) % (W + 40) - 20, HOR - 20 + (by % (H - HOR + 10))
            lg.setColor(1, 1, 1, 0.45); lg.rectangle("fill", x, y, 10 + k % 3 * 4, 1)
        end
    end
    -- tormenta: rayo y relampago cada tanto
    if tema.rayos and (t % 5) < 0.15 then
        lg.setColor(1, 1, 1, 0.35); lg.rectangle("fill", 0, 0, W, H)
        lg.setColor(1, 1, 0.8, 0.95)
        local x, y = (math.floor(t / 5) * 67) % W, 0
        for _ = 1, 5 do
            local nx, ny = x + rnd(-8, 8), y + HOR / 5
            lg.line(x, y, nx, ny); x, y = nx, ny
        end
    end
end
]]
local function dibujarClima(tema, j)
    local cl = tema.clima
    if not cl then return end
    local t = G.reloj
    local vel = j and (j.v / VMAX) or 0.5
    local sin = math.sin
    for k = 1, 60 do
        local bx, by = (k * 37.3) % W, (k * 53.7) % H
        if cl == "lluvia" then
            local x, y = (bx - t * 40) % W, (by + t * (220 + vel * 120) + k * 9) % H
            lg.setColor(0.7, 0.8, 1, 0.45); rect(x, y, 1, 5 + vel * 3)
        elseif cl == "nieve" then
            if k <= 45 then
                local x, y = (bx + sin(t * 1.5 + k) * 8) % W, (by + t * (25 + vel * 60)) % H
                lg.setColor(1, 1, 1, 0.8); rect(x, y, 1 + k % 2, 1 + k % 2)
            end
        elseif cl == "brasas" then
            if k <= 35 then
                local x, y = (bx + sin(t * 2 + k) * 5) % W, (by - t * (30 + vel * 40)) % H
                if k % 2 == 0 then lg.setColor(1, 0.6, 0.15, 0.8) else lg.setColor(1, 0.9, 0.3, 0.8) end
                rect(x, y, 1, 1)
            end
        elseif cl == "hojas" then
            if k <= 18 then
                local x, y = (bx - t * (35 + vel * 50)) % W, (by + t * 20 + sin(t * 3 + k) * 6) % H
                if k % 2 == 0 then lg.setColor(1, 0.55, 0.2, 0.85) else lg.setColor(1, 0.85, 0.3, 0.85) end
                rect(x, y, 2, 1)
            end
        elseif cl == "confeti" then
            if k <= 40 then
                local x, y = (bx + sin(t + k) * 10) % W, (by + t * (30 + vel * 40)) % H
                lg.setColor(arcoiris(k * 0.13 + t * 0.2)); rect(x, y, 1 + k % 2, 1)
            end
        elseif cl == "luciernagas" then
            if k <= 16 then
                local x, y = (bx + sin(t * 0.8 + k) * 12) % W, HOR + 4 + (by + math.cos(t * 0.6 + k) * 6) % (H - HOR - 10)
                local a = 0.4 + 0.4 * sin(t * 4 + k)
                lg.setColor(0.8, 1, 0.4, a * 0.5); dspr(S.brillo, x, y, 0, 0.35, 0.35, 8, 8)
                lg.setColor(0.8, 1, 0.4, a); rect(x - 0.5, y - 0.5, 1, 1)
            end
        elseif cl == "cometas" then
            if k <= 4 then
                local x, y = (bx * 3 + t * 60 * (1 + k % 2)) % (W + 60) - 30, (by % HOR) * 0.8 + 4
                lg.setColor(1, 1, 1, 0.9); rect(x, y, 2, 1)
                local r, g, b = arcoiris(k * 0.25)
                lg.setColor(r, g, b, 0.8); rect(x - 12, y, 12, 1)
            end
        -- MaximotOS: burbujas (bajo el mar) y rafagas de viento
        elseif cl == "burbujas" then
            if k <= 24 then
                local x, y = (bx + sin(t * 2 + k) * 4) % W, (by - t * (20 + k % 5 * 6)) % H
                local s = (1 + k % 2) / 4.5
                lg.setColor(0.8, 1, 1, 0.6); dspr(S.aro, x, y, 0, s, s, 4.5, 4.5)
            end
        elseif cl == "viento" then
            if k <= 14 then
                local dir = tema.dir or 1
                local x, y = (bx + dir * t * (160 + k * 7)) % (W + 40) - 20, HOR - 20 + (by % (H - HOR + 10))
                lg.setColor(1, 1, 1, 0.45); rect(x, y, 10 + k % 3 * 4, 1)
            end
        end
    end
    -- tormenta: rayo y relampago cada tanto
    if tema.rayos and (t % 5) < 0.15 then
        lg.setColor(1, 1, 1, 0.35); rect(0, 0, W, H)
        lg.setColor(1, 1, 0.8, 0.95)
        local x, y = (math.floor(t / 5) * 67) % W, 0
        for _ = 1, 5 do
            local nx, ny = x + rnd(-8, 8), y + HOR / 5
            lg.line(x, y, nx, ny); x, y = nx, ny
        end
    end
end

-- ------------------------------------------------------------------ MaximotOS (sprites nuevos): particulas
-- Chispas del derrape, polvo al salirte, lodo, hielo, brasas del turbo y polvo al aterrizar.
-- Son pocas (maximo 90) y se reusan siempre los mismos lugares (no se crean tablas nuevas).
MX.PT = {cap = 90, i = 0, x = {}, y = {}, vx = {}, vy = {}, t = {}, tm = {}, r = {}, g = {}, b = {}, s = {}, gr = {}}
for i = 1, MX.PT.cap do MX.PT.t[i] = 0 end
function MX.particula(x, y, vx, vy, vida, r, g, b, tam, grav)
    local P = MX.PT
    P.i = P.i % P.cap + 1
    local i = P.i
    P.x[i], P.y[i], P.vx[i], P.vy[i], P.t[i], P.tm[i] = x, y, vx, vy, vida, vida
    P.r[i], P.g[i], P.b[i], P.s[i], P.gr[i] = r, g, b, tam, grav or 0
end
function MX.limpiarParticulas() for i = 1, MX.PT.cap do MX.PT.t[i] = 0 end; MX.jx = nil end
function MX.actualizarParticulas(dt)
    local P = MX.PT
    for i = 1, P.cap do
        if P.t[i] > 0 then
            P.t[i] = P.t[i] - dt
            P.vy[i] = P.vy[i] + P.gr[i] * dt
            P.x[i] = P.x[i] + P.vx[i] * dt
            P.y[i] = P.y[i] + P.vy[i] * dt
        end
    end
    -- nuevas particulas segun lo que hace tu kart (solo el tuyo: los demas estan lejos)
    local j = G.jugador
    if not j or not MX.jx or G.cuenta > 0 then return end
    local sx, sy, ss = MX.jx, MX.jy, MX.jss
    local s = G.pista.segs[segIdx(G.pista, j.z)]
    local tema = s.tema or G.pista.tema
    local aire = (j.aire or 0) > 0
    if MX.enAire and not aire then   -- aterrizo: nube de polvo
        local c = tema.pasto[1]
        for _ = 1, 10 do MX.particula(sx + (rnd() - 0.5) * 22 * ss, sy, (rnd() - 0.5) * 80, -rnd() * 20, 0.45, c[1] * 0.6 + 0.4, c[2] * 0.6 + 0.4, c[3] * 0.6 + 0.4, 2.2, 30) end
    end
    MX.enAire = aire
    if j.giroGolpe > 0.9 and not MX.golpeVisto then
        MX.golpeVisto = true
        for k = 1, 10 do
            local an = k / 10 * 6.28
            MX.particula(sx, sy - 10 * ss, math.cos(an) * 70, math.sin(an) * 50 - 30, 0.5, 1, 0.9, 0.3, 1.6, 120)
        end
    elseif j.giroGolpe <= 0 then MX.golpeVisto = nil end
    MX.emiT = (MX.emiT or 0) + G.dtUlt
    local veces = 0
    while MX.emiT > 0.03 and veces < 3 do
        MX.emiT, veces = MX.emiT - 0.03, veces + 1
        local rapido = j.v > VMAX * 0.3
        if j.derrape ~= 0 then
            local nv = nivelCarga(j.carga)
            local c = nv > 0 and COL_CARGA[nv] or C.blanco
            for lado = -1, 1, 2 do
                MX.particula(sx + lado * 10 * ss, sy - ss, lado * (20 + rnd() * 40), -(30 + rnd() * 50), 0.3, c[1], c[2], c[3], nv > 0 and 1.4 or 1, 260)
            end
        end
        if not aire and rapido and math.abs(j.x) > MX.ancho(s, j.z) and not (s.atajo and j.x * s.atajo > 1) then
            local c = tema.pasto[1]
            for lado = -1, 1, 2 do
                MX.particula(sx + lado * 9 * ss, sy, lado * (10 + rnd() * 30), 10 + rnd() * 25, 0.45, c[1] * 0.7 + 0.3, c[2] * 0.7 + 0.3, c[3] * 0.7 + 0.3, 2.4, 0)
            end
        elseif not aire and rapido and s.zona == "barro" then
            MX.particula(sx + (rnd() - 0.5) * 20 * ss, sy - ss, (rnd() - 0.5) * 60, -(40 + rnd() * 40), 0.4, 0.35, 0.22, 0.1, 1.6, 300)
        elseif not aire and rapido and s.zona == "hielo" then
            MX.particula(sx + (rnd() - 0.5) * 20 * ss, sy - ss, (rnd() - 0.5) * 40, -(10 + rnd() * 20), 0.35, 0.85, 0.95, 1, 1, 60)
        elseif not aire and rapido and s.atajo and j.x * s.atajo > 1 then
            MX.particula(sx + (rnd() - 0.5) * 20 * ss, sy, (rnd() - 0.5) * 50, 10 + rnd() * 20, 0.4, 0.7, 0.55, 0.35, 2.2, 0)
        end
        if j.turbo > 0 or j.cohete > 0 then
            for lado = -1, 1, 2 do
                MX.particula(sx + lado * 4.5 * ss, sy - 1.5 * ss, (rnd() - 0.5) * 20, 40 + rnd() * 40, 0.22, 1, 0.5 + rnd() * 0.4, 0.1, 1.2, 0)
            end
        end
    end
end
function MX.dibujarParticulas()
    local P = MX.PT
    for i = 1, P.cap do
        local t = P.t[i]
        if t > 0 then
            local a = t / P.tm[i]
            local s = P.s[i] * (0.4 + 0.6 * a)
            lg.setColor(P.r[i], P.g[i], P.b[i], a)
            rect(P.x[i] - s / 2, P.y[i] - s / 2, s, s)
        end
    end
end

local cosasTmp = {}
local function dibujarCarrera()
    local P = G.pista
    local j = G.jugador
    local camZ, camX, camY = camaraJugador()
    lg.push()
    if G.temblor > 0 then lg.translate(rnd(-1.5, 1.5), rnd(-1.5, 1.5)) end
    -- dibujarCielo(P.tema, G.cieloX)
    local temaAqui = P.segs[segIdx(P, G.jugador.z)].tema or P.tema
    dibujarCielo(temaAqui, G.cieloX)
    local n = 0
    for _, r in ipairs(G.corredores) do n = n + 1; cosasTmp[n] = r end
    if G.modo ~= "crono" then for _, c in ipairs(P.cajas) do n = n + 1; cosasTmp[n] = c end end
    for _, o in ipairs(G.objs) do n = n + 1; cosasTmp[n] = o end
    -- MaximotOS: cosas que se mueven, monedas y el fantasma
    -- for _, o in ipairs(P.moviles or {}) do n = n + 1; cosasTmp[n] = o end
    -- for _, o in ipairs(G.monedasPista or {}) do if o.t <= 0 then n = n + 1; cosasTmp[n] = o end end
    if P.moviles then for _, o in ipairs(P.moviles) do n = n + 1; cosasTmp[n] = o end end   -- MaximotOS (optimizado): sin tablas vacias nuevas
    -- if G.monedasPista then for _, o in ipairs(G.monedasPista) do if o.t <= 0 then n = n + 1; cosasTmp[n] = o end end end   (antes)
    if G.monedasPista then   -- (4.0) optimizado: solo las monedas que quedan dentro de la vista (se ve igual)
        local lejos, largo = (VISTA + 1) * SEG, P.largo
        for _, o in ipairs(G.monedasPista) do
            if o.t <= 0 then
                local dz = o.z - camZ
                if dz < 0 then dz = dz + largo end
                if dz < lejos then n = n + 1; cosasTmp[n] = o end
            end
        end
    end
    if G.fant and not G.fant.obj.oculto then n = n + 1; cosasTmp[n] = G.fant.obj end
    for i = n + 1, #cosasTmp do cosasTmp[i] = nil end
    dibujarRuta(P, camZ, camX, camY, cosasTmp)
    MX.dibujarParticulas()   -- MaximotOS (sprites nuevos)
    dibujarClima(temaAqui, G.jugador)
    MX.dibujarEfectos(P, temaAqui, j)
    lg.pop()
    -- if G.rayo > 0 then lg.setColor(1, 1, 0.8, G.rayo * 1.6); lg.rectangle("fill", 0, 0, W, H) end
    if G.rayo > 0 then lg.setColor(1, 1, 0.8, G.rayo * 1.6); rect(0, 0, W, H) end
    if MX.hud then MX.hud(P, j) else MX.hudViejo(P, j) end   -- MaximotOS (sprites nuevos): HUD nuevo
end
function MX.hudViejo(P, j)
    -- objeto
    panel(4, 4, 26, 26, (j.obj or j.ruleta > 0) and C.amarillo or C.gris, 0.75)
    if j.ruleta > 0 then
        dibujarIcono(ORDEN_ICONOS[math.floor(G.reloj * 14) % #ORDEN_ICONOS + 1], 17, 17, 16)
    elseif j.obj then
        dibujarIcono(j.obj, 17, 17, 16)
        if j.cant > 1 then textoS("x" .. j.cant, 24, 24, 1, C.amarillo) end
    end
    -- MaximotOS: tus monedas (abajo del objeto)
    if G.modo ~= "crono" then
        -- antes (optimizado): color(C.bronce); lg.circle("fill", 8, 37, 3); color(C.oro); lg.circle("fill", 8, 37, 2)
        lg.setColor(1, 1, 1); dspr(S.moneda[1], 8 - 4, 37 - 4, 0, 1, 1)
        textoS(tostring(j.monedas or 0), 13, 34, 1, C.oro)
    end
    MX.hudModo(P, j)
    -- vuelta y tiempo
    -- local v = clamp(j.vueltas + 1, 1, VUELTAS)
    -- derecha("VUELTA " .. v .. "/" .. VUELTAS, W - 4, 4, 1, C.blanco)
    if G.vueltasCarrera == math.huge and not P.explorar then
        -- MaximotOS: ELIMINACION y CAZA MONEDAS no tienen vueltas fijas
        derecha("VUELTA " .. math.max(1, j.vueltas + 1), W - 4, 4, 1, C.blanco)
    elseif P.partes then
        local np = #P.partes
        derecha(P.explorar and "EXPLORANDO" or ("PISTA " .. (G.parteActual or 1) .. "/" .. np), W - 4, 4, 1, C.blanco)
    else
        local v = clamp(j.vueltas + 1, 1, VUELTAS)
        derecha("VUELTA " .. v .. "/" .. VUELTAS, W - 4, 4, 1, C.blanco)
    end
    derecha(formatoT(G.t), W - 4, 13, 1, C.amarillo)
    -- mapa
    -- antes (optimizado): lg.setColor(0, 0, 0, 0.3); lg.rectangle("fill", W - 46, 23, 42, 42)
    lg.setColor(0, 0, 0, 0.3); rect(W - 46, 23, 42, 42)
    dibujarMapa(P, W - 45, 24, 40, G.corredores)
    -- puesto
    if G.modo ~= "crono" and G.modo ~= "explorar" then
        local pc = j.pos == 1 and C.oro or (j.pos == 2 and C.plata or (j.pos == 3 and C.bronce or C.blanco))
        textoS(tostring(j.pos), 5, H - 28, 4, pc)
        textoS(SUFIJO[j.pos], 5 + anchoTxt(tostring(j.pos), 4) + 2, H - 13, 1, pc)
    elseif G.modo == "crono" then   -- MaximotOS: en EXPLORAR no hay record
        local rec = save.rec[G.pistaIdx]
        textoS("RECORD " .. formatoT(rec and rec.total), 5, H - 10, 1, C.cian)
    end
    -- velocidad y carga del derrape
    derecha(math.floor(j.v / VMAX * 150) .. " KM/H", W - 4, H - 10, 1, j.turbo > 0 and C.naranja or C.blanco)
    if j.derrape ~= 0 then
        local nv = nivelCarga(j.carga)
        -- antes (optimizado): lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", W - 46, H - 18, 42, 4)
        lg.setColor(0, 0, 0, 0.5); rect(W - 46, H - 18, 42, 4)
        color(nv > 0 and COL_CARGA[nv] or C.gris)
        -- antes (optimizado): lg.rectangle("fill", W - 46, H - 18, 42 * math.min(1, j.carga / 2.6), 4)
        rect(W - 46, H - 18, 42 * math.min(1, j.carga / 2.6), 4)
    end
    -- cuenta atras y mensajes
    if G.cuenta > 0 then
        local n2 = math.ceil(G.cuenta)
        if n2 <= 3 then
            local cs = {C.rojo, C.amarillo, C.verde}
            centro(tostring(n2), 44, 6, cs[4 - n2] or C.blanco)
        end
    elseif G.goT > 0 then
        textoArco("YA!", 44, 6, G.reloj * 2)
    end
    -- MaximotOS: en la cuenta atras sale la sorpresa y lo que dice tu rival
    if G.cuenta > 0 then
        local y = 100
        if G.modNombre then centro("SORPRESA: " .. G.modNombre, y, 1.3, C.rosa); y = y + 14 end
        if G.modo == "jefe" then
            local jf = MX.JEFES[G.jefe]
            centro(PILOTOS[jf.pi].nombre .. ": " .. jf.frase, y, 1, C.rojo)
        elseif G.rival then
            centro(G.rival.pil.nombre .. ": " .. G.rival.estilo.frase, y, 1, G.rival.pil.x)
        elseif G.fant then
            centro("CORRES CONTRA TU FANTASMA", y, 1, C.cian)
        end
    end
    -- if G.msgT > 0 and not G.finT then centro(G.msg, 70, 2, G.msgCol, math.min(1, G.msgT * 3)) end
    if G.msgT > 0 and (not G.finT or G.vueltasCarrera == math.huge) then centro(G.msg, 70, 2, G.msgCol, math.min(1, G.msgT * 3)) end
    -- if G.finT then
    if G.finT and G.vueltasCarrera ~= math.huge then   -- MaximotOS: en ELIMINACION y MONEDAS el aviso ya lo dice
        local a = math.min(1, G.finT * 3)
        -- antes (optimizado): lg.setColor(0, 0, 0, 0.35 * a); lg.rectangle("fill", 0, 50, W, 40)
        lg.setColor(0, 0, 0, 0.35 * a); rect(0, 50, W, 40)
        if G.modo == "crono" then textoArco("META!", 56, 4, G.reloj)
        elseif G.modo == "jefe" then textoArco(j.pos == 1 and "LE GANASTE AL JEFE!" or "EL JEFE GANO...", 56, 2, G.reloj)
        else
            textoArco(j.pos .. SUFIJO[j.pos] .. " LUGAR!", 56, 3, G.reloj)
        end
        centro(formatoT(j.fin), 78, 1, C.blanco, a)
    end
end

-- MaximotOS (sprites nuevos): HUD nuevo, mas facil de leer en la pantalla de 720x720.
-- Los textos que cambian (tiempo, vuelta, velocidad) se guardan y solo se rehacen cuando cambia el numero.
MX.hs, MX.hsT = {}, {}
local function hudTxt(slot, v, f)
    if MX.hs[slot] ~= v then MX.hs[slot] = v; MX.hsT[slot] = f(v) end
    return MX.hsT[slot]
end
local function fVuelta(v) return "VUELTA " .. v .. "/" .. VUELTAS end
local function fVueltaSola(v) return "VUELTA " .. v end
local function fParte(v) return "PISTA " .. v .. "/" .. #G.pista.partes end
local function fTiempo(v) return formatoT(v / 100) end
local function fKmh(v) return v .. " KM/H" end
local function fRecord(v) return "RECORD " .. formatoT(v >= 0 and v / 100 or nil) end
-- texto con borde negro alrededor (se lee sobre cualquier fondo)
local function textoBorde(s, x, y, t, c)
    local p = punto(1)   -- borde de 1 punto de la letra chica, igual en todos los tamanos
    texto(s, x - p, y, t, C.negro, 0.9); texto(s, x + p, y, t, C.negro, 0.9)
    texto(s, x, y - p, t, C.negro, 0.9); texto(s, x, y + p, t, C.negro, 0.9)
    texto(s, x + p, y + p * 2, t, C.negro, 0.6)
    texto(s, x, y, t, c)
end
function MX.hud(P, j)
    -- casilla del objeto: doble borde que brilla cuando tienes algo
    local tiene = j.obj or j.ruleta > 0
    panel(3, 3, 28, 28, C.negro, 0.8)
    local bc = tiene and C.amarillo or C.gris
    if tiene and j.ruleta <= 0 then
        local k = 0.75 + 0.25 * math.sin(G.reloj * 6)
        lg.setColor(bc[1] * k, bc[2] * k, bc[3] * k, 1)
    else color(bc) end
    rect(4, 4, 26, 1); rect(4, 29, 26, 1); rect(4, 5, 1, 24); rect(29, 5, 1, 24)
    lg.setColor(1, 1, 1, 0.08); rect(5, 5, 24, 8)
    if j.ruleta > 0 then
        dibujarIcono(ORDEN_ICONOS[math.floor(G.reloj * 14) % #ORDEN_ICONOS + 1], 17, 17, 18)
    elseif j.obj then
        dibujarIcono(j.obj, 17, 17, 18)
        if j.cant > 1 then textoBorde("x" .. j.cant, 22, 23, 1, C.amarillo) end
    end
    -- tus monedas (abajo del objeto)
    if G.modo ~= "crono" then
        lg.setColor(1, 1, 1)
        dspr(S.moneda[1], 4, 34, 0, 1, 1)
        textoBorde(hudTxt("mon", j.monedas or 0, tostring), 14, 35, 1, C.oro)
    end
    MX.hudModo(P, j)
    -- vuelta y tiempo (arriba a la derecha, sobre un panel)
    local tv
    if G.vueltasCarrera == math.huge and not P.explorar then
        tv = hudTxt("vuelta", math.max(1, j.vueltas + 1), fVueltaSola)
    elseif P.partes then
        tv = P.explorar and "EXPLORANDO" or hudTxt("parte", G.parteActual or 1, fParte)
    else
        tv = hudTxt("vuelta", clamp(j.vueltas + 1, 1, VUELTAS), fVuelta)
    end
    local tt = hudTxt("t", math.floor(G.t * 100), fTiempo)
    local an = math.max(anchoTxt(tv, 1), anchoTxt(tt, 1)) + 6
    lg.setColor(0, 0, 0, 0.45); rect(W - 3 - an, 2, an, 20)
    lg.setColor(1, 1, 1, 0.12); rect(W - 3 - an, 2, an, 1)
    derecha(tv, W - 5, 4, 1, C.blanco)
    derecha(tt, W - 5, 13, 1, C.amarillo)
    -- mapa con fondo y borde
    lg.setColor(0, 0, 0, 0.4); rect(W - 47, 24, 44, 43)
    lg.setColor(1, 1, 1, 0.18)
    rect(W - 47, 24, 44, 1); rect(W - 47, 66, 44, 1); rect(W - 47, 25, 1, 41); rect(W - 4, 25, 1, 41)
    dibujarMapa(P, W - 45, 25, 40, G.corredores)
    -- puesto (grande, con borde y color de medalla)
    if G.modo ~= "crono" and G.modo ~= "explorar" then
        local pc = j.pos == 1 and C.oro or (j.pos == 2 and C.plata or (j.pos == 3 and C.bronce or C.blanco))
        local np = hudTxt("pos", j.pos, tostring)
        -- cuando cambias de puesto el numero da un brinquito
        if MX.posAntes ~= j.pos then MX.posAntes, MX.posT = j.pos, 0.25 end
        if G.estado == "carrera" then MX.posT = math.max(0, (MX.posT or 0) - (G.dtUlt or 0)) end
        local yy = H - 30 - (MX.posT or 0) * 12
        textoBorde(np, 6, yy, 4, pc)
        textoBorde(SUFIJO[j.pos], 6 + anchoTxt(np, 4) + 2, H - 14, 1, pc)
    elseif G.modo == "crono" then   -- en EXPLORAR no hay record
        local rec = save.rec[G.pistaIdx]
        textoBorde(hudTxt("rec", rec and rec.total and math.floor(rec.total * 100 + 0.5) or -1, fRecord), 5, H - 11, 1, C.cian)
    end
    -- velocidad y carga del derrape
    derecha(hudTxt("kmh", math.floor(j.v / VMAX * 150), fKmh), W - 4, H - 10, 1, j.turbo > 0 and C.naranja or C.blanco)
    if j.derrape ~= 0 then
        local nv = nivelCarga(j.carga)
        lg.setColor(0, 0, 0, 0.6); rect(W - 47, H - 19, 44, 6)
        lg.setColor(1, 1, 1, 0.25); rect(W - 47, H - 19, 44, 1)
        color(nv > 0 and COL_CARGA[nv] or C.gris)
        rect(W - 46, H - 18, 42 * math.min(1, j.carga / 2.6), 4)
        -- marcas de los 3 niveles
        lg.setColor(0, 0, 0, 0.7)
        rect(W - 46 + 42 * 0.7 / 2.6, H - 18, 1, 4); rect(W - 46 + 42 * 1.5 / 2.6, H - 18, 1, 4)
    end
    -- cuenta atras y mensajes
    if G.cuenta > 0 then
        local n2 = math.ceil(G.cuenta)
        if n2 <= 3 then
            local cs = n2 == 3 and C.rojo or (n2 == 2 and C.amarillo or C.verde)   -- antes: tabla {C.rojo, C.amarillo, C.verde} en cada cuadro
            local k = G.cuenta - math.floor(G.cuenta)   -- el numero late
            local t = 6 + k * 1.5
            local s = MX.NUM[n2]
            textoBorde(s, W / 2 - anchoTxt(s, t) / 2, 44 - k * 4, t, cs)
        end
    elseif G.goT > 0 then
        textoArco("YA!", 44, 6, G.reloj * 2)
    end
    -- en la cuenta atras sale la sorpresa y lo que dice tu rival
    if G.cuenta > 0 then
        local y = 100
        if G.modNombre then centro("SORPRESA: " .. G.modNombre, y, 1.3, C.rosa); y = y + 14 end
        if G.modo == "jefe" then
            local jf = MX.JEFES[G.jefe]
            centro(PILOTOS[jf.pi].nombre .. ": " .. jf.frase, y, 1, C.rojo)
        elseif G.rival then
            centro(G.rival.pil.nombre .. ": " .. G.rival.estilo.frase, y, 1, G.rival.pil.x)
        elseif G.fant then
            centro("CORRES CONTRA TU FANTASMA", y, 1, C.cian)
        end
    end
    if G.msgT > 0 and (not G.finT or G.vueltasCarrera == math.huge) then centro(G.msg, 70, 2, G.msgCol, math.min(1, G.msgT * 3)) end
    if G.finT and G.vueltasCarrera ~= math.huge then
        local a = math.min(1, G.finT * 3)
        lg.setColor(0, 0, 0, 0.35 * a); rect(0, 50, W, 40)
        lg.setColor(1, 1, 1, 0.3 * a); rect(0, 50, W, 1); rect(0, 89, W, 1)
        if G.modo == "crono" then textoArco("META!", 56, 4, G.reloj)
        elseif G.modo == "jefe" then textoArco(j.pos == 1 and "LE GANASTE AL JEFE!" or "EL JEFE GANO...", 56, 2, G.reloj)
        else
            textoArco(j.pos .. SUFIJO[j.pos] .. " LUGAR!", 56, 3, G.reloj)
        end
        centro(formatoT(j.fin), 78, 1, C.blanco, a)
    end
end
MX.NUM = {"1", "2", "3"}

-- MaximotOS: noche (solo ves lo que alumbran tus faros), viento, lluvia y pintura en la pantalla
function MX.dibujarEfectos(P, tema, j)
    local s = P.segs[segIdx(P, j.z)]
    if G.mod == "lluvia" then dibujarClima(MX.TEMA_LLUVIA, j) end
    if s.viento or G.mod == "viento" then
        MX.TEMA_VIENTO.dir = s.viento or (math.sin(G.t * 0.7) > 0 and 1 or -1)
        dibujarClima(MX.TEMA_VIENTO, j)
    end
    if tema.noche or G.mod == "noche" then
        local y0, y1 = HOR + 6, 188
        local a = 0.62
        -- antes (optimizado): lg.setColor(0, 0.02, 0.08, a * 0.55); lg.rectangle("fill", 0, 0, W, y0)
        lg.setColor(0, 0.02, 0.08, a * 0.55); rect(0, 0, W, y0)
        lg.setColor(0, 0.02, 0.08, a)
        lg.polygon("fill", 0, y0, 70, y0, 88, y1, 0, y1)
        lg.polygon("fill", 130, y0, W, y0, W, y1, 112, y1)
        -- antes (optimizado): lg.rectangle("fill", 0, y1, W, H - y1)
        rect(0, y1, W, H - y1)
        lg.setColor(0, 0.02, 0.08, a * 0.45)
        lg.polygon("fill", 70, y0, 130, y0, 112, y1, 88, y1)
        lg.setColor(1, 1, 0.8, 0.06)
        lg.polygon("fill", 80, y0, 120, y0, 106, y1, 94, y1)
    end
    if (j.pintado or 0) > 0 then
        if not MX.manchas then
            MX.manchas = {}
            for k = 1, 7 do MX.manchas[k] = {rnd(20, 180), rnd(40, 170), rnd(8, 18), rnd(1, 4)} end
        end
        local a = math.min(1, j.pintado)
        -- local cols = {C.azul, C.amarillo, C.rosa, C.verde}   -- antes: tabla nueva y circulos en cada cuadro
        MX.colsManchas = MX.colsManchas or {C.azul, C.amarillo, C.rosa, C.verde}
        local cols = MX.colsManchas
        for _, m in ipairs(MX.manchas) do
            local c = cols[m[4]]
            lg.setColor(c[1], c[2], c[3], 0.85 * a)
            dspr(S.disco, m[1], m[2], 0, m[3] / 8, m[3] / 8, 8, 8)
            dspr(S.disco, m[1] + m[3] * 0.8, m[2] + m[3] * 0.5, 0, m[3] * 0.45 / 8, m[3] * 0.45 / 8, 8, 8)
        end
    end
    if (j.congelado or 0) > 0 or (j.portalT or 0) > 0 then MX.efectosPantalla(j) end   -- MaximotOS (contenido nuevo)
end
MX.TEMA_LLUVIA = {clima = "lluvia"}
MX.TEMA_VIENTO = {clima = "viento", dir = 1}

-- MaximotOS: lo que se ve arriba en cada modo
function MX.hudModo(P, j)
    if G.elim and not G.finT then
        local t = math.ceil(G.elim.t)
        local ultimo
        for k = #G.orden, 1, -1 do if not G.orden[k].fueraPos then ultimo = G.orden[k]; break end end
        centro("FUERA EN " .. t, 22, 1.3, t <= 5 and C.rojo or C.blanco)
        if ultimo and t <= 5 then centro(ultimo.humano and "ERES EL ULTIMO!" or ("ULTIMO: " .. ultimo.pil.nombre), 34, 1, C.naranja) end
    elseif G.limite then
        centro("TIEMPO " .. math.ceil(G.limite), 22, 1.3, G.limite <= 10 and C.rojo or C.blanco)
        for k, r in ipairs(G.orden) do
            textoS(k .. " " .. r.pil.nombre .. " " .. (r.monedas or 0), 4, 46 + (k - 1) * 9, 0.85, r.humano and C.amarillo or C.blanco)
        end
    elseif G.modo == "jefe" then
        local jefe
        for _, r in ipairs(G.corredores) do if r.jefe then jefe = r end end
        if jefe then
            local m = math.floor((jefe.dist - j.dist) / 100)
            centro("JEFE " .. jefe.pil.nombre, 22, 1, C.rojo)
            -- centro(m > 0 and ("TE GANA POR " .. m .. " M") or ("LE GANAS POR " .. -m .. " M"), 32, 0.85, m > 0 and C.naranja or C.verde)
            -- antes: con m = 0 decia "LE GANAS POR -0 M"
            centro(m > 0 and ("TE GANA POR " .. m .. " M") or ("LE GANAS POR " .. (0 - m + 0) .. " M"), 32, 0.85, m > 0 and C.naranja or C.verde)
        end
    elseif G.fant and not G.fant.obj.oculto and G.cuenta <= 0 then
        local m = math.floor((G.fant.obj.dist - j.dist) / 100)
        -- centro(m > 0 and ("FANTASMA +" .. m .. " M") or ("FANTASMA -" .. -m .. " M"), 22, 0.85, m > 0 and C.naranja or C.verde)
        -- MaximotOS (arreglo): con m = 0 decia "FANTASMA --0 M"
        centro(m > 0 and ("FANTASMA +" .. m .. " M") or (m == 0 and "FANTASMA 0 M" or ("FANTASMA -" .. (0 - m) .. " M")), 22, 0.85, m > 0 and C.naranja or C.verde)
    end
end

-- ------------------------------------------------------------------ menus
local fondo = {z = 0, pista = 1}
local function dibujarFondoMenu(oscuro)
    local P = PISTAS[fondo.pista]
    local s = P.segs[segIdx(P, fondo.z + PZ)]
    local camY = lerp(s.y1, s.y2, ((fondo.z + PZ) % SEG) / SEG) + CAM_ALTO
    dibujarCielo(P.tema, fondo.cx or 0)
    dibujarRuta(P, fondo.z, math.sin(G.reloj * 0.4) * 0.3, camY, P.cajas)
    lg.setColor(C.fondo[1], C.fondo[2], C.fondo[3], oscuro or 0.55)
    -- antes (optimizado): lg.rectangle("fill", 0, 0, W, H)
    rect(0, 0, W, H)
end

local function titulo(s, y) centro(s, y or 8, 2, C.amarillo) end

-- local MENU = {"GRAN PREMIO", "CARRERA LIBRE", "CONTRARRELOJ", "AJUSTES", "SALIR"}
-- local MENU_TXT = {"4 CARRERAS, PUNTOS Y TROFEO", "UNA CARRERA CONTRA 7 RIVALES", "TU SOLO CONTRA EL RELOJ", "SONIDO, MUSICA Y CONTROLES", "CERRAR EL JUEGO"}
-- local MENU = {"GRAN PREMIO", "CARRERA LIBRE", "CONTRARRELOJ", "EXPLORAR", "AJUSTES", "SALIR"}
-- MaximotOS: menu con RETOS (modos nuevos), GARAJE (pinturas) y LOGROS
-- (antes) local MENU = {"GRAN PREMIO", "CARRERA LIBRE", "RETOS", "CONTRARRELOJ", "EXPLORAR", "GARAJE", "LOGROS", "AJUSTES", "SALIR"}
-- (antes) MX.MENU_TXT = {"4 CARRERAS, PUNTOS Y TROFEO", "UNA CARRERA O UN VIAJE DE PISTAS", "ELIMINACION, MONEDAS Y JEFES",
-- (antes)     "TU CONTRA EL RELOJ Y TU FANTASMA", "MANEJA LIBRE POR LAS 20 PISTAS", "PINTA TU KART CON TUS MONEDAS", "TUS PREMIOS Y RETOS",
-- (antes)     "SONIDO, MUSICA Y CONTROLES", "CERRAR EL JUEGO"}
-- MaximotOS (contenido nuevo): opcion OBJETOS (para ver todos los objetos y cuales faltan)
local MENU = {"GRAN PREMIO", "CARRERA LIBRE", "RETOS", "CONTRARRELOJ", "EXPLORAR", "GARAJE", "LOGROS", "OBJETOS", "AJUSTES", "SALIR"}
MX.MENU_TXT = {"4 CARRERAS, PUNTOS Y TROFEO", "UNA CARRERA O UN VIAJE DE PISTAS", "ELIMINACION, MONEDAS Y JEFES",
    "TU CONTRA EL RELOJ Y TU FANTASMA", "MANEJA LIBRE POR LAS 28 PISTAS", "PINTA TU KART CON TUS MONEDAS", "TUS PREMIOS Y RETOS",   -- (4.0) antes 24
    "MIRA TODOS LOS OBJETOS", "SONIDO, MUSICA Y CONTROLES", "CERRAR EL JUEGO"}
table.insert(MENU, 7, "FORJA"); table.insert(MX.MENU_TXT, 7, "FABRICA CON TUERCAS Y DOOMSITA")   -- (4.0) despues del GARAJE
MX.RETOS = {
    {id = "elim", nombre = "ELIMINACION", txt = {"CADA RATO SALE EL ULTIMO LUGAR", "AGUANTA HASTA EL FINAL!"}},
    {id = "monedas", nombre = "CAZA MONEDAS", txt = {"75 SEGUNDOS PARA JUNTAR MONEDAS", "SI TE PEGAN SE TE CAEN 2"}},
    {id = "jefe", nombre = "DUELO DE JEFES", txt = {"UNO CONTRA UNO CONTRA UN JEFE", "GANALE Y SERA TU PILOTO!"}},
}
local MENU_TXT = {"4 CARRERAS, PUNTOS Y TROFEO", "UNA CARRERA O UN VIAJE DE 4 PISTAS", "TU SOLO CONTRA EL RELOJ",
    "MANEJA LIBRE POR LAS 12 PISTAS", "SONIDO, MUSICA Y CONTROLES", "CERRAR EL JUEGO"}
local AJUSTES = {"SONIDO", "MUSICA", "ACELERAR SOLO", "CONTROLES", "VOLVER"}

local function trofeoCol(n) return n == 3 and C.oro or (n == 2 and C.plata or (n == 1 and C.bronce or C.oscuro)) end
local function dibujarTrofeo(x, y, n, tam)
    tam = tam or 1
    local c = trofeoCol(n)
    color(c, n > 0 and 1 or 0.6)
    lg.setLineWidth(math.max(0.6, 0.9 * tam))
    lg.circle("line", x - 3.6 * tam, y + 2 * tam, 1.4 * tam)
    lg.circle("line", x + 3.6 * tam, y + 2 * tam, 1.4 * tam)
    lg.setLineWidth(1)
    lg.polygon("fill", x - 3.5 * tam, y, x + 3.5 * tam, y, x + 2.6 * tam, y + 3.5 * tam, x - 2.6 * tam, y + 3.5 * tam)
    lg.circle("fill", x, y + 3.4 * tam, 2.6 * tam)
    -- antes (optimizado): lg.rectangle("fill", x - 0.7 * tam, y + 5.5 * tam, 1.4 * tam, 1.6 * tam)
    rect(x - 0.7 * tam, y + 5.5 * tam, 1.4 * tam, 1.6 * tam)
    -- antes (optimizado): lg.rectangle("fill", x - 2.6 * tam, y + 7 * tam, 5.2 * tam, 1.5 * tam)
    rect(x - 2.6 * tam, y + 7 * tam, 5.2 * tam, 1.5 * tam)
    if n > 0 then
        lg.setColor(1, 1, 1, 0.55)
        -- antes (optimizado): lg.rectangle("fill", x - 2.4 * tam, y + 0.6 * tam, 0.8 * tam, 2.4 * tam)
        rect(x - 2.4 * tam, y + 0.6 * tam, 0.8 * tam, 2.4 * tam)
    end
end

local function barras(x, y, nombre, v, c)
    textoS(nombre, x, y, 1, C.gris)
    for k = 1, 5 do
        if k <= v then color(c) else color(C.oscuro) end
        -- antes (optimizado): lg.rectangle("fill", x + 52 + (k - 1) * 9, y, 8, 5)
        rect(x + 52 + (k - 1) * 9, y, 8, 5)
    end
end

-- ------------------------------------------------------------------ MaximotOS: pantallas de menu nuevas
local function moneditas(x, y, n)
    -- antes (optimizado): color(C.bronce); lg.circle("fill", x, y + 3, 3); color(C.oro); lg.circle("fill", x, y + 3, 2)
    lg.setColor(1, 1, 1); dspr(S.moneda[1], x - 4, y + 3 - 4, 0, 1, 1)
    textoS(tostring(n), x + 5, y, 1, C.oro)
end
MX.moneditas = moneditas

function MX.menuPiloto()
    dibujarFondoMenu()
    titulo("ELIGE PILOTO")
    for i, pil in ipairs(PILOTOS) do
        local col, fila = (i - 1) % 7, math.floor((i - 1) / 7)
        -- (antes) local x, y = 3 + col * 28, 26 + fila * 44
        local x, y = 3 + col * 28, 24 + fila * 30   -- MaximotOS (contenido nuevo): 19 pilotos en 3 filas
        local sel = i == G.sel
        local abierto = pilotoAbierto(i)
        -- (antes) panel(x, y, 27, 41, sel and C.amarillo or (pil.jefe and C.rojo or C.oscuro))
        panel(x, y, 27, 29, sel and C.amarillo or (pil.jefe and C.rojo or C.oscuro))
        if abierto then
            -- antes (kart viejo): local img = MX.spritesKart(i, save.pintura[i] or 1)[sel and (1 + math.floor(G.reloj * 3) % 3) or 1]
            local img = MX.spritesKart(i, save.pintura[i] or 1)[sel and MX.kartMenu(G.reloj) or 1]
            lg.setColor(1, 1, 1)
            -- antes (kart viejo): lg.draw(img, x + 13.5, y + 29, 0, 1.1, 1.1, img:getWidth() / 2, img:getHeight())
            -- (antes) dspr(img, x + 13.5, y + 29, 0, 0.94, 0.94, img.w / 2, img.h)
            -- (antes) centro(pil.nombre, y + 32, 0.75, sel and C.amarillo or C.blanco, 1, x + 13.5)
            dspr(img, x + 13.5, y + 20, 0, 0.82, 0.82, img.w / 2, img.h)
            centro(pil.nombre, y + 22, 0.7, sel and C.amarillo or C.blanco, 1, x + 13.5)
        else
            -- (antes) centro("?", y + 10, 2, C.gris, 1, x + 13.5)
            -- (antes) centro(pil.jefe and "JEFE" or "???", y + 32, 0.75, pil.jefe and C.rojo or C.gris, 1, x + 13.5)
            centro("?", y + 5, 1.6, C.gris, 1, x + 13.5)
            centro(pil.jefe and "JEFE" or "???", y + 22, 0.7, pil.jefe and C.rojo or C.gris, 1, x + 13.5)
        end
    end
    local pil = PILOTOS[G.sel]
    panel(8, 116, 184, 64, C.oscuro)
    if pilotoAbierto(G.sel) then
        textoS(pil.nombre, 14, 120, 1.3, pil.x)
        derecha(pil.txt, 186, 121, 0.85, C.gris)
        barras(14, 134, "VELOCIDAD", pil.vel, C.rojo)
        barras(14, 144, "ACELERAR", pil.acel, C.amarillo)
        barras(14, 154, "MANEJO", pil.man, C.verde)
        barras(14, 164, "OBJETOS", pil.obj, C.cian)
        textoS("PESO", 120, 134, 1, C.gris)
        for k = 1, 5 do
            if k <= pil.peso then color(C.morado) else color(C.oscuro) end
            -- antes (optimizado): lg.rectangle("fill", 120 + (k - 1) * 9, 144, 8, 5)
            rect(120 + (k - 1) * 9, 144, 8, 5)
        end
    else
        centro(pil.jefe and "JEFE SECRETO" or "PILOTO SECRETO", 126, 1.3, C.gris)
        centro(MX.comoAbrir(G.sel), 146, 0.85, C.amarillo)
        centro("PARA DESBLOQUEARLO", 160, 1, C.gris)
    end
    botones({{"+", "ELEGIR"}, {"A", "ACEPTAR"}, {"B", "ATRAS"}}, 186)
end

function MX.menuCopa()
    dibujarFondoMenu()
    titulo("ELIGE COPA")
    centro(DIF[G.dif].nombre, 22, 1, DIF[G.dif].col)
    for i, cp in ipairs(COPAS) do
        local sel = i == G.sel
        -- (antes) local x, y = 5 + ((i - 1) % 3) * 64, 31 + math.floor((i - 1) / 3) * 48
        -- (antes) local cx = x + 31
        local x, y = 4 + ((i - 1) % 4) * 48, 31 + math.floor((i - 1) / 4) * 48   -- MaximotOS (contenido nuevo): 7 copas, 4 por fila
        local cx = x + 23
        local abierta = copaAbierta(i)
        -- (antes) panel(x, y, 62, 46, sel and cp.col or C.oscuro)
        panel(x, y, 46, 46, sel and cp.col or C.oscuro)
        centro((cp.nombre:gsub("COPA ", "")), y + 4, 0.85, abierta and cp.col or C.gris, 1, cx)
        if abierta then
            local tr = save.copas[i][G.dif] or 0
            dibujarTrofeo(cx, y + 14, tr, 1.3)
            centro(tr == 3 and "ORO" or (tr == 2 and "PLATA" or (tr == 1 and "BRONCE" or "SIN TROFEO")), y + 36, 0.75, tr > 0 and trofeoCol(tr) or C.gris, 1, cx)
        else
            centro("?", y + 15, 2, C.gris, 1, cx)
            centro("BLOQUEADA", y + 36, 0.75, C.gris, 1, cx)
        end
    end
    local cp = COPAS[G.sel]
    panel(5, 129, 190, 51, C.oscuro)
    if copaAbierta(G.sel) then
        if cp.sorpresa then
            centro("4 PISTAS AL AZAR", 136, 1, C.amarillo)
            centro("CON UNA SORPRESA EN CADA UNA!", 150, 0.85, C.rosa)
            centro("NOCHE, LLUVIA, VIENTO U OBJETOS DOBLES", 162, 0.75, C.gris)
        else
            for k, pi in ipairs(cp.pistas) do
                texto(k .. ". " .. PISTAS_DEF[pi].nombre, 12 + ((k - 1) % 2) * 92, 137 + math.floor((k - 1) / 2) * 14, 0.75, C.blanco)
            end
        end
    else
        -- (antes) local req = G.sel == 6 and 1 or G.sel - 1
        local req = MX.copaReq(G.sel)   -- MaximotOS (contenido nuevo)
        centro("GANA UN TROFEO EN", 140, 0.85, C.amarillo)
        centro(COPAS[req].nombre, 154, 1, COPAS[req].col)
    end
    botones({{"+", "ELEGIR"}, {"A", "EMPEZAR"}, {"B", "ATRAS"}}, 186)
end

MX.NOMBRE_RASGO = {pads = "FLECHAS TURBO", rampas = "RAMPAS", hielo = "HIELO", barro = "BARRO", estrecho = "CAMINO ANGOSTO",
    atajo = "ATAJO", moviles = "COSAS QUE CRUZAN", viento = "VIENTO"}
-- MaximotOS (contenido nuevo): peligros de la COPA LEYENDA
MX.NOMBRE_RASGO.rodantes, MX.NOMBRE_RASGO.geiseres = "ROCAS RODANTES", "GEISERES"
MX.NOMBRE_RASGO.murcielagos, MX.NOMBRE_RASGO.gravedad = "MURCIELAGOS", "POCA GRAVEDAD"
function MX.listaPistas() return (G.modo == "elim" or G.modo == "monedas") and MX.LISTA_SOLO or MX.LISTA_LIBRE end
function MX.menuPista()
    dibujarFondoMenu()
    titulo(({crono = "CONTRARRELOJ", elim = "ELIMINACION", monedas = "CAZA MONEDAS"})[G.modo] or "CARRERA LIBRE")
    local lista = MX.listaPistas()
    local vis = 13   -- (eran 14, pero la flechita de arriba tapaba el titulo)
    local ini = clamp(G.sel - 6, 1, math.max(1, #lista - vis + 1))
    for row = 0, vis - 1 do
        local n = ini + row
        local i = lista[n]
        if i then
            local def = PISTAS_DEF[i]
            local sel = n == G.sel
            local y = 28 + row * 10.4
            local abierta = pistaAbierta(i)
            local colV = def.todas and C.oro or (def.viaje and C.cian or C.blanco)
            panel(6, y, 96, 9.5, sel and C.amarillo or (def.viaje and colV or C.oscuro))
            texto(abierta and def.nombre or "BLOQUEADA", 10, y + 2, 0.75, sel and C.amarillo or (abierta and colV or C.gris))
        end
    end
    -- flechitas si hay mas arriba o abajo
    color(C.amarillo)
    if ini > 1 then lg.polygon("fill", 50, 26.5, 58, 26.5, 54, 23) end
    if ini + vis - 1 < #lista then lg.polygon("fill", 50, 165, 58, 165, 54, 169) end
    local i = lista[G.sel]
    local def = PISTAS_DEF[i]
    panel(106, 24, 88, 150, C.oscuro)
    if pistaAbierta(i) then
        local P = PISTAS[i]
        dibujarMapa(P, 120, 28, 60)
        local rec = save.rec[i]
        textoS("RECORD", 112, 92, 1, C.gris)
        textoS(formatoT(rec and rec.total), 112, 101, 1, C.amarillo)
        textoS("MEJOR VUELTA", 112, 113, 1, C.gris)
        textoS(formatoT(rec and rec.vuelta), 112, 122, 1, C.cian)
        textoS(P.viaje and (#P.partes .. " PISTAS SIN PARAR") or (math.floor(P.largo / 1000) .. " PISTA x" .. VUELTAS), 112, 134, 0.75, P.viaje and C.cian or C.gris)
        -- sorpresas de la pista
        local palabras = {}
        for _, r in ipairs(def.rasgos or {}) do palabras[#palabras + 1] = MX.NOMBRE_RASGO[r] end
        if TEMAS[def.tema] and TEMAS[def.tema].noche and not def.partes then palabras[#palabras + 1] = "NOCHE" end
        local y, linea = 144, ""
        for k, w in ipairs(palabras) do
            local prueba = linea == "" and w or (linea .. ", " .. w)
            if anchoTxt(prueba, 0.75) > 80 then
                textoS(linea .. ",", 112, y, 0.75, C.rosa); y = y + 8; linea = w
            else linea = prueba end
        end
        if linea ~= "" then textoS(linea, 112, y, 0.75, C.rosa) end
        if G.modo == "crono" and save.fantasmas[i] then textoS("CON FANTASMA", 112, 166, 0.75, C.verde) end
    else
        centro("GANA UN TROFEO", 80, 0.85, C.amarillo, 1, 150)
        local c = def.copa or math.ceil(i / 4)
        -- (antes) local cp = COPAS[c - 1]
        local cp = COPAS[MX.copaReq(c)]   -- MaximotOS (contenido nuevo): la COPA LEYENDA pide la COPA MISTERIO
        if def.todas then centro("EN LAS 3 COPAS", 92, 0.75, C.amarillo, 1, 150)
        else centro("EN " .. (cp and cp.nombre or "COPA TURBO"), 92, 0.75, C.amarillo, 1, 150) end
    end
    botones({{"+", "ELEGIR"}, {"A", "CORRER"}, {"B", "ATRAS"}}, 186)
end

function MX.menuRetos()
    dibujarFondoMenu()
    titulo("RETOS")
    for i, rt in ipairs(MX.RETOS) do
        local sel = i == G.sel
        local y = 28 + (i - 1) * 49
        panel(18, y, 164, 45, sel and C.amarillo or C.oscuro)
        centro(rt.nombre, y + 5, 1.5, sel and C.amarillo or C.blanco)
        centro(rt.txt[1], y + 22, 0.85, C.gris)
        centro(rt.txt[2], y + 32, 0.85, C.cian)
    end
    botones({{"+", "ELEGIR"}, {"A", "ACEPTAR"}, {"B", "ATRAS"}}, 186)
end

function MX.menuJefes()
    dibujarFondoMenu(0.7)
    titulo("DUELO DE JEFES")
    for k, jf in ipairs(MX.JEFES) do
        local sel = k == G.sel
        -- (antes) local x = 5 + (k - 1) * 64
        -- (antes) local cx = x + 31
        local x = 4 + (k - 1) * 48   -- MaximotOS (contenido nuevo): 4 jefes
        local cx = x + 23
        local pil = PILOTOS[jf.pi]
        -- (antes) panel(x, 26, 62, 102, sel and C.rojo or C.oscuro)
        panel(x, 26, 46, 102, sel and C.rojo or C.oscuro)
        if MX.jefeAbierto(k) then
            centro(pil.nombre, 31, 1, pil.x, 1, cx)
            -- antes (kart viejo): local img = S.kart[jf.pi][sel and (1 + math.floor(G.reloj * 3) % 3) or 1]
            local img = S.kart[jf.pi][sel and MX.kartMenu(G.reloj) or 1]
            lg.setColor(1, 1, 1)
            -- antes (kart viejo): lg.draw(img, cx, 70, 0, 2.2, 2.2, img:getWidth() / 2, img:getHeight())
            -- (antes) dspr(img, cx, 70, 0, 1.4, 1.4, img.w / 2, img.h)   -- (mas chico: el kart nuevo es mas alto y tapaba el nombre)
            dspr(img, cx, 70, 0, 1.25, 1.25, img.w / 2, img.h)
            centro("NIVEL " .. k, 78, 0.85, C.amarillo, 1, cx)
            -- (antes) centro(PISTAS_DEF[jf.pista].nombre, 92, 0.75, C.gris, 1, cx)   (ahora sale abajo: no cabia)
            centro(save.jefes[k] and "VENCIDO!" or "SIN VENCER", 112, 0.85, save.jefes[k] and C.verde or C.naranja, 1, cx)
        else
            centro("?", 52, 3, C.gris, 1, cx)
            centro("GANALE AL", 96, 0.75, C.gris, 1, cx)
            centro("JEFE ANTERIOR", 106, 0.75, C.gris, 1, cx)
        end
    end
    local jf = MX.JEFES[G.sel]
    panel(5, 133, 190, 47, C.oscuro)
    if MX.jefeAbierto(G.sel) then
        centro(PILOTOS[jf.pi].nombre .. ": " .. jf.frase, 138, 0.85, C.rojo)
        -- (antes) centro("SI GANAS: 40 MONEDAS", 152, 0.85, C.amarillo)
        -- (antes) centro(save.jefes[G.sel] and "YA ES TU PILOTO" or "Y SE VUELVE TU PILOTO!", 164, 0.85, C.verde)
        centro("PISTA: " .. PISTAS_DEF[jf.pista].nombre, 149, 0.85, C.gris)   -- MaximotOS (contenido nuevo)
        centro("SI GANAS: 40 MONEDAS", 160, 0.85, C.amarillo)
        centro(save.jefes[G.sel] and "YA ES TU PILOTO" or "Y SE VUELVE TU PILOTO!", 171, 0.85, C.verde)
    else
        centro("PRIMERO VENCE AL JEFE " .. (G.sel - 1), 152, 1, C.gris)
    end
    botones({{"+", "ELEGIR"}, {"A", "RETAR"}, {"B", "ATRAS"}}, 186)
end

function MX.menuGaraje()
    dibujarFondoMenu(0.7)
    titulo("GARAJE")
    moneditas(166, 6, save.monedas)
    local pi = G.garajePil or save.piloto
    local pin = MX.PINTURAS[G.sel]
    -- antes (kart viejo): local img = MX.spritesKart(pi, G.sel)[1 + math.floor(G.reloj * 2) % 3]
    local img = MX.spritesKart(pi, G.sel)[MX.kartMenu(G.reloj * 0.7)]
    lg.setColor(1, 1, 1)
    -- antes (kart viejo): lg.draw(img, W / 2, 76 + math.sin(G.reloj * 5), 0, 3, 3, img:getWidth() / 2, img:getHeight())
    dspr(img, W / 2, 76 + math.sin(G.reloj * 5), 0, 2.2, 2.2, img.w / 2, img.h)
    centro("< " .. PILOTOS[pi].nombre .. " >", 82, 1, PILOTOS[pi].x)
    for k, p in ipairs(MX.PINTURAS) do
        local x = 10 + (k - 1) * 18.2
        local sel = k == G.sel
        panel(x, 96, 16, 16, sel and C.amarillo or C.oscuro)
        -- antes (optimizado): color(p.x or PILOTOS[pi].x); lg.rectangle("fill", x + 3, 99, 10, 10)
        color(p.x or PILOTOS[pi].x); rect(x + 3, 99, 10, 10)
        if not save.pinturas[k] then
            -- antes (optimizado): lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", x + 3, 99, 10, 10)
            lg.setColor(0, 0, 0, 0.6); rect(x + 3, 99, 10, 10)
            centro("?", 101, 0.85, C.gris, 1, x + 8)
        end
        -- antes (optimizado): if (save.pintura[pi] or 1) == k then color(C.verde); lg.rectangle("fill", x + 3, 113, 10, 2) end
        if (save.pintura[pi] or 1) == k then color(C.verde); rect(x + 3, 113, 10, 2) end
    end
    centro(pin.nombre, 120, 1.3, C.blanco)
    if save.pinturas[G.sel] then
        centro((save.pintura[pi] or 1) == G.sel and "LA ESTAS USANDO" or "A: USAR ESTA PINTURA", 136, 1, C.verde)
    else
        centro("CUESTA " .. pin.precio .. " MONEDAS", 136, 1, save.monedas >= pin.precio and C.amarillo or C.rojo)
        if save.monedas < pin.precio then centro("TE FALTAN " .. (pin.precio - save.monedas) .. ". GANALAS CORRIENDO!", 148, 0.75, C.gris)
        else centro("A: COMPRAR", 148, 0.85, C.verde) end
    end
    if MX.msgGaraje and (MX.msgGarajeT or 0) > G.reloj then centro(MX.msgGaraje, 160, 1, C.cian) end
    centro("ARRIBA Y ABAJO: CAMBIA DE PILOTO", 172, 0.75, C.gris)
    botones({{"+", "ELEGIR"}, {"A", "OK"}, {"B", "ATRAS"}}, 186)
end

function MX.menuLogros()
    dibujarFondoMenu(0.8)
    titulo("LOGROS")
    local n = 0
    for _, l in ipairs(MX.LOGROS) do if save.logros[l.id] then n = n + 1 end end
    centro(n .. " DE " .. #MX.LOGROS, 22, 1, C.cian)
    moneditas(166, 6, save.monedas)
    local vis = 11
    local ini = clamp(G.sel - 5, 1, math.max(1, #MX.LOGROS - vis + 1))
    for row = 0, vis - 1 do
        local k = ini + row
        local l = MX.LOGROS[k]
        if l then
            local y = 32 + row * 11
            local ok = save.logros[l.id]
            local sel = k == G.sel
            panel(10, y, 180, 10, sel and C.amarillo or C.oscuro)
            -- color(ok and C.oro or C.oscuro); lg.circle("fill", 16, y + 5, 3)
            if ok then lg.setColor(1, 1, 1); dspr(S.moneda[1], 12, y + 1, 0, 1, 1) else color(C.oscuro); dspr(S.disco, 16, y + 5, 0, 3 / 8, 3 / 8, 8, 8) end
            textoS(l.nombre, 23, y + 2, 0.85, ok and (sel and C.amarillo or C.blanco) or C.gris)
            derecha("+" .. l.premio, 186, y + 2, 0.85, ok and C.verde or C.gris)
        end
    end
    local l = MX.LOGROS[G.sel]
    panel(10, 155, 180, 26, C.oscuro)
    centro(l.txt, 159, 1, C.cian)
    centro(save.logros[l.id] and "LO TIENES!" or ("PREMIO: " .. l.premio .. " MONEDAS"), 170, 0.85, save.logros[l.id] and C.verde or C.amarillo)
    botones({{"+", "ELEGIR"}, {"B", "ATRAS"}}, 186)
end

-- ===================================================================== MaximotOS (contenido nuevo)
-- 4 objetos nuevos (BOLA DE HIELO, TORNADO, BOMBA y PORTAL), 4 rivales con su propia manera de correr
-- (SOMBRA, CHATARRA, RELAMPAGO y GOMITA), peligros nuevos en las pistas (roca rodante, geiser y murcielago)
-- y el jefe TITANIO. Todo se dibuja con los mismos pedacitos del atlas (no hay imagenes nuevas).

-- sonidos nuevos (hechos con matematicas, como los demas)
function MX.sonidosNuevos()
    local sin, pi2 = math.sin, 2 * math.pi
    SFX.hielo = generar(0.35, function(t, p) return sin(pi2 * (1800 - 1200 * p) * t) * (0.6 + 0.4 * cuadrada(30, t)) end, 0.14)
    SFX.boom = generar(0.7, function(t, p) return ruido() * (1 - p) + sin(pi2 * (70 - 40 * p) * t) * 0.6 end, 0.35)
    SFX.portal = generar(0.45, function(t, p) return sin(pi2 * (300 + 900 * p) * t) end, 0.16)
    SFX.tornado = generar(0.5, function(t, p) return ruido() * (0.5 + 0.5 * sin(p * 30)) end, 0.16)
    SFX.boing = generar(0.18, function(t, p) return cuadrada(250 + 500 * p, t) end, 0.1)
end

-- ------------------------------------------------ usar los objetos nuevos
MX.USAR_NUEVO = {
    -- BOLA DE HIELO: persigue al de adelante y lo congela (lento y casi no gira)
    hielo = function(r)
        G.objs[#G.objs + 1] = {tipo = "hielo", dist = r.dist + 380, x = r.x, v = math.max(r.v, VMAX * 0.5) + VMAX * 0.6,
            vida = 3.2, dueno = r, esc = 1.3, z = 0}
        sonar("hielo", r)
    end,
    -- TORNADO: corre por la pista de lado a lado y hace girar a todos los que toca
    tornado = function(r)
        G.objs[#G.objs + 1] = {tipo = "tornado", dist = r.dist + 400, x = r.x, v = math.max(r.v, VMAX * 0.6) + VMAX * 0.35,
            vida = 5, dueno = r, esc = 1.7, z = 0, t = 0, golpeados = {}}
        sonar("tornado", r)
    end,
    -- BOMBA: vuela por arriba hacia adelante, cae, parpadea un ratito y explota (tumba a todos los que esten cerca)
    bomba = function(r)
        G.objs[#G.objs + 1] = {tipo = "bomba", dist = r.dist + 300, x = r.x, v = r.v + VMAX * 0.7,
            vuelo = 0.8, mecha = 0.35, vida = 8, dueno = r, esc = 1.4, z = 0, t = 0}
        sonar("soltar", r)
    end,
    -- PORTAL: te teletransporta mas adelante (y un ratito nada te pega)
    portal = function(r)
        r.dist = r.dist + 1600
        r.z = r.dist % G.pista.largo
        r.x = clamp(r.x, -0.5, 0.5)
        r.portalT = 0.9
        r.derrape, r.carga = 0, 0
        sonar("portal", r)
        if r.humano then aviso("PORTAL!", C.morado, 0.9) end
    end,
}

MX.MOVER_OBJ = {
    hielo = function(o, dt)
        o.dist = o.dist + o.v * dt
        local mejor, md = nil, 2600
        for _, q in ipairs(G.corredores) do
            local d = q.dist - o.dist
            if q ~= o.dueno and not q.fueraPos and d > -100 and d < md then mejor, md = q, d end
        end
        if mejor then o.x = o.x + clamp(mejor.x - o.x, -1, 1) * dt * 1.4 end
    end,
    tornado = function(o, dt)
        o.t = o.t + dt
        o.dist = o.dist + o.v * dt
        o.x = math.sin(o.t * 2.6) * 0.75
    end,
    bomba = function(o, dt)
        o.t = o.t + dt
        if o.vuelo > 0 then
            o.vuelo = o.vuelo - dt
            o.dist = o.dist + o.v * dt
        else
            o.mecha = o.mecha - dt
            if o.mecha <= 0 then MX.explotar(o) end
        end
    end,
    boom = function(o, dt) o.t = o.t + dt end,
}
function MX.explotar(o)
    o.tipo, o.t, o.vida = "boom", 0, 0.45
    for _, q in ipairs(G.corredores) do
        if not q.fueraPos and math.abs(q.dist - o.dist) < 650 and math.abs(q.x - o.x) < 0.9 then
            if golpear(q, "giro") and o.dueno and o.dueno.humano and q ~= o.dueno then MX.stat("bombazos", 1) end
        end
    end
    local j = G.jugador
    if j and math.abs(j.dist - o.dist) < 3000 then G.temblor = math.max(G.temblor, 0.35) end
    sonar("boom", o)
end
MX.CHOQUE_OBJ = {
    bomba = function() end,   -- la bomba no choca: explota sola
    boom = function() end,
    tornado = function(o)
        for _, q in ipairs(G.corredores) do
            if q ~= o.dueno and not o.golpeados[q] and math.abs(q.dist - o.dist) < 300 and math.abs(q.x - o.x) < 0.3 then
                o.golpeados[q] = true
                if golpear(q, "giro") and q.humano then aviso("TORNADO!", C.cian, 0.8) end
            end
        end
    end,
}

-- ------------------------------------------------ dibujos de los objetos nuevos en la pista
MX.DIBUJO_OBJ = {
    hielo = function(o, sx, sy, ss, s, alfa)
        local p = 1 + 0.15 * math.sin(G.reloj * 25)
        if sy <= s.clip then lg.setColor(0.6, 0.95, 1, 0.5 * alfa); dspr(S.brillo, sx, sy - 5 * ss, 0, ss * 1.1 * p, ss * 1.1 * p, 8, 8) end
        dibujarSprite(S.bolaHielo, sx, sy - 1.5 * ss, ss * p, s.clip, alfa)
    end,
    tornado = function(o, sx, sy, ss, s, alfa)
        if sy <= s.clip then lg.setColor(0, 0, 0, 0.2 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.6, ss * 0.5, 12, 3) end
        local flip = math.floor(G.reloj * 12) % 2 == 0 and 1 or -1
        dibujarSprite(S.tornadoPista, sx + math.sin(G.reloj * 20) * ss, sy, ss, s.clip, alfa * 0.9, 0, flip)
    end,
    bomba = function(o, sx, sy, ss, s, alfa)
        local alto = 0
        if o.vuelo > 0 then alto = math.sin(math.min(1, o.t / 0.8) * math.pi) * 14 * ss end
        if sy <= s.clip then lg.setColor(0, 0, 0, 0.3 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.4, ss * 0.45, 12, 3) end
        local roja = o.vuelo <= 0 and math.floor(o.t * 16) % 2 == 0
        dibujarSprite(roja and S.bombaRoja or S.bombaPista, sx, sy - alto, ss, s.clip, alfa)
    end,
    boom = function(o, sx, sy, ss, s, alfa)
        if sy - 20 * ss > s.clip then return end
        local k = math.min(1, o.t / 0.45)
        local rr = ss * (1 + 2.5 * k)
        lg.setColor(1, 0.55, 0.1, (1 - k) * alfa); dspr(S.brillo, sx, sy - 8 * ss, 0, rr, rr * 0.8, 8, 8)
        lg.setColor(1, 0.95, 0.5, (1 - k) * alfa); dspr(S.brillo, sx, sy - 8 * ss, 0, rr * 0.55, rr * 0.45, 8, 8)
        lg.setColor(1, 0.8, 0.3, (1 - k) * alfa); dspr(S.aro, sx, sy - 8 * ss, 0, rr * 1.7, rr * 1.3, 4.5, 4.5)
    end,
}

-- ------------------------------------------------ peligros nuevos de las pistas
function MX.moverPeligro(m, dt, P)
    if m.modo == "rueda" then
        -- la roca rueda hacia atras (hacia ti) y vuelve a salir de su lugar
        m.z = (m.z0 - ((G.t * 1300 + m.fase * 700) % m.largoR)) % P.largo
        m.ancho = 0.24
    elseif m.modo == "geiser" then
        -- el chorro sale 0.9 segundos de cada 3.2; antes burbujea para avisar
        local c = (G.t + m.fase) % 3.2
        m.activo = c > 2.3
        m.aviso = c > 1.6 and c <= 2.3
        m.tA = c - 2.3
        m.ancho = 0.22
    elseif m.modo == "persigue" then
        -- el murcielago se va a tu lado cuando estas cerca (pero no muy rapido: lo puedes esquivar)
        local j = G.jugador
        local d = j and (m.z - j.z) or 99999
        if d < -P.largo / 2 then d = d + P.largo elseif d > P.largo / 2 then d = d - P.largo end
        if d > 0 and d < 4000 then m.x = m.x + clamp(j.x - m.x, -1, 1) * dt * 0.9
        else m.x = m.x + (math.sin(G.t * 1.3 + m.fase) * 0.6 - m.x) * dt end
        m.x = clamp(m.x, -0.85, 0.85)
    end
end
function MX.dibujarPeligro(o, sx, sy, ss, s, alfa)
    local m = o.modo
    if m == "geiser" then
        local a = alfa
        if o.aviso and math.floor(G.reloj * 10) % 2 == 0 then a = alfa * 0.5 end
        dibujarSprite(o.d.img, sx, sy, ss, s.clip, a)
        if o.activo then
            local k = math.min(1, (o.tA or 0) / 0.15)
            dibujarSprite(S.geiserChorro, sx, sy - ss, ss * (0.7 + 0.8 * k), s.clip, alfa)
        end
    elseif m == "persigue" then
        local alto = (9 + math.sin(G.reloj * 4 + o.fase) * 2) * ss
        if sy <= s.clip then lg.setColor(0, 0, 0, 0.25 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.4, ss * 0.4, 12, 3) end
        local aleteo = math.floor(G.reloj * 8 + o.fase) % 2 == 0 and 1 or 0.8
        dibujarSprite(o.d.img, sx, sy - alto, ss * aleteo, s.clip, alfa)
    else   -- rueda
        if sy <= s.clip then lg.setColor(0, 0, 0, 0.3 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.55, ss * 0.5, 12, 3) end
        local bote = math.abs(math.sin(G.reloj * 9 + o.fase)) * 1.5 * ss
        dibujarSprite(o.d.img, sx, sy - bote, ss, s.clip, alfa, math.sin(G.reloj * 10 + o.fase) * 0.12)
    end
end

-- ------------------------------------------------ efectos en el kart y en la pantalla
function MX.efectosKart(r, sx, sy, ss, salto, a)
    if (r.congelado or 0) > 0 then
        lg.setColor(0.6, 0.9, 1, 0.45 * a); dspr(S.disco, sx, sy - 8 * ss - salto, 0, ss * 1.7, ss * 1.3, 8, 8)
        lg.setColor(1, 1, 1, 0.9 * a)
        for k = 0, 2 do dspr(S.bolaHielo, sx + (k - 1) * 8 * ss, sy - (4 + (k % 2) * 8) * ss - salto, 0, ss * 0.8, ss * 0.8, 3.5, 3.5) end
    end
    if (r.portalT or 0) > 0 then
        local k = r.portalT / 0.9
        lg.setColor(0.75, 0.35, 1, k * a)
        dspr(S.aro, sx, sy - 9 * ss - salto, 0, ss * (5 - 3 * k), ss * (4 - 2.4 * k), 4.5, 4.5)
        lg.setColor(1, 0.6, 0.95, 0.5 * k * a)
        dspr(S.brillo, sx, sy - 9 * ss - salto, 0, ss * 2.5, ss * 2.5, 8, 8)
    end
end
function MX.efectosPantalla(j)
    if (j.congelado or 0) > 0 then
        -- escarcha en las orillas de la pantalla
        local a = math.min(1, j.congelado) * 0.55
        lg.setColor(0.75, 0.95, 1, a)
        rect(0, 0, W, 4); rect(0, H - 4, W, 4); rect(0, 4, 4, H - 8); rect(W - 4, 4, 4, H - 8)
        lg.setColor(0.9, 1, 1, a * 0.7)
        rect(4, 4, 12, 3); rect(W - 16, 4, 12, 3); rect(4, 7, 3, 9); rect(W - 7, 7, 3, 9)
        rect(4, H - 7, 12, 3); rect(W - 16, H - 7, 12, 3)
    end
    if (j.portalT or 0) > 0 then lg.setColor(0.8, 0.4, 1, j.portalT * 0.45); rect(0, 0, W, H) end
end

-- ------------------------------------------------ como corren los rivales nuevos
-- SOMBRA: si vas justo detras de ella, se pone en tu carril (un ratito si y otro no, para que la puedas pasar)
function MX.iaLinea(r, obj, dt)
    local j = G.jugador
    if not j or j == r or j.fueraPos then return obj end
    r.bloqT = ((r.bloqT or 0) + dt) % 4
    local d = r.dist - j.dist
    if d > 0 and d < 1300 and r.bloqT < 2.6 then return j.x end
    return obj
end
MX.OBJS_CHATARRA = {"plasma", "bomba", "hielo", "aceite", "chicle"}
function MX.iaExtra(r, c, dt, P, curMax, pct)
    local es = r.estilo
    -- RELAMPAGO: en las rectas se da turbo, en las curvas frena mucho
    if es.recta then
        if math.abs(curMax) < 1.5 then
            r.rectaT = (r.rectaT or 0) + dt
            if r.rectaT > 1.2 then r.rectaT = 0; r.turbo = math.max(r.turbo, 0.9) end
        else
            r.rectaT = 0
            if math.abs(curMax) >= 3.5 and pct > 0.7 then c.acel = false end
        end
    end
    -- CHATARRA: cada 7 segundos saca un objeto de su cajuela (aunque no pase por una caja)
    if es.tira then
        r.tiraT = (r.tiraT or 0) + dt
        if r.tiraT > 7 and not r.obj and r.ruleta <= 0 then
            r.tiraT = 0
            local o = MX.OBJS_CHATARRA[rnd(#MX.OBJS_CHATARRA)]
            if not MX.objAbierto(o) then o = "plasma" end
            r.obj, r.cant, r.tObj = o, 1, 0
        end
    end
    -- GOMITA: salta por encima de lo que tenga enfrente (y a veces salta de gusto)
    if es.salta then
        r.hopT = (r.hopT or 0) - dt
        if r.hopT <= 0 and (r.aire or 0) <= 0 and r.giroGolpe <= 0 and (MX.hayAlgoEnfrente(r, P) or rnd() < dt * 0.25) then
            r.aire, r.aireMax, r.hopT = 0.55, 0.55, 1.3
            r.derrape, r.carga = 0, 0
            r.brincos = (r.brincos or 0) + 1
            sonar("boing", r)
        end
    end
end
function MX.hayAlgoEnfrente(r, P)
    local mitad = P.largo / 2
    for _, o in ipairs(P.obst) do
        local d = o.z - r.z
        if d < -mitad then d = d + P.largo end
        if d > 150 and d < 700 and math.abs(o.x - r.x) < 0.3 then return true end
    end
    for _, o in ipairs(P.moviles) do
        local d = o.z - r.z
        if d < -mitad then d = d + P.largo end
        if d > 150 and d < 700 and math.abs(o.x - r.x) < 0.35 then return true end
    end
    for _, o in ipairs(G.objs) do
        local d = o.dist - r.dist
        if o.dueno ~= r and d > 100 and d < 700 and math.abs(o.x - r.x) < 0.35 then return true end
    end
    for _, q in ipairs(G.corredores) do
        local d = q.dist - r.dist
        if q ~= r and d > 100 and d < 500 and math.abs(q.x - r.x) < 0.3 then return true end
    end
    return false
end

-- ------------------------------------------------ pantalla OBJETOS (todos los objetos y como se abren)
MX.DESC_OBJ = {
    turbo = {"TE DA VELOCIDAD", "UN RATITO"}, plasma = {"BOLA QUE PERSIGUE", "AL DE ADELANTE"},
    aceite = {"MANCHA RESBALOSA", "PARA LOS DE ATRAS"}, escudo = {"TE PROTEGE DE", "UN GOLPE"},
    cohete = {"VUELAS SOLO Y", "TUMBAS A LOS QUE TOCAS"}, estrella = {"NADIE TE PEGA", "Y VAS RAPIDISIMO"},
    tormenta = {"MAREA A TODOS LOS", "QUE VAN ADELANTE"}, iman = {"TE JALA HACIA", "EL DE ADELANTE"},
    chicle = {"TRAMPA PEGAJOSA", "PARA LOS DE ATRAS"}, resorte = {"SALTAS POR ENCIMA", "DE TODO"},
    globo = {"PINTA LA PANTALLA", "DEL DE ADELANTE"}, hielo = {"PERSIGUE AL DE ADELANTE", "Y LO CONGELA"},
    tornado = {"VA DE LADO A LADO", "Y HACE GIRAR A TODOS"}, bomba = {"CAE ADELANTE Y EXPLOTA", "CUIDADO, A TI TAMBIEN!"},
    portal = {"TE TELETRANSPORTA", "MAS ADELANTE"},
}
function MX.menuObjetos()
    dibujarFondoMenu(0.75)
    titulo("OBJETOS")
    for i, id in ipairs(ORDEN_ICONOS) do
        -- local col, fila = (i - 1) % 5, math.floor((i - 1) / 5)   (antes)
        -- local x, y = 8 + col * 37, 24 + fila * 33   (antes)
        -- local cx = x + 17.5   (antes)
        local col, fila = (i - 1) % 6, math.floor((i - 1) / 6)   -- (2.0) 16 objetos: 6 por fila
        local x, y = 8 + col * 31, 24 + fila * 33
        local cx = x + 14.5
        local sel = i == G.sel
        local ab = MX.objAbierto(id)
        -- local nuevo = MX.OBJ_REQ[id] ~= nil   (antes)
        local nuevo = MX.OBJ_REQ[id] ~= nil or id == "dorado"   -- (2.0)
        -- panel(x, y, 35, 31, sel and C.amarillo or (nuevo and C.cian or C.oscuro))   (antes)
        panel(x, y, 29, 31, sel and C.amarillo or (nuevo and C.cian or C.oscuro))   -- (2.0)
        if ab then dibujarIcono(id, cx, y + 13, 17)
        else centro("?", y + 7, 2, C.gris, 1, cx) end
        if nuevo then centro(ab and "NUEVO" or "???", y + 24, 0.7, ab and C.cian or C.gris, 1, cx) end
    end
    local id = ORDEN_ICONOS[G.sel]
    panel(8, 126, 184, 54, C.oscuro)
    if MX.objAbierto(id) then
        centro(NOMBRE_OBJ[id], 131, 1.3, C.amarillo)
        local d = MX.DESC_OBJ[id] or {"", ""}
        centro(d[1], 147, 0.9, C.blanco)
        centro(d[2], 158, 0.9, C.blanco)
        if MX.OBJ_REQ[id] then centro("OBJETO NUEVO!", 170, 0.75, C.cian) end
        if id == "dorado" then centro("NUEVO EN LA VERSION 2.0!", 170, 0.75, C.oro) end   -- (2.0)
    else
        local n = MX.OBJ_REQ[id]
        centro("OBJETO SECRETO", 132, 1.3, C.gris)
        centro("TERMINA " .. n .. " CARRERAS PARA ABRIRLO", 150, 0.85, C.amarillo)
        centro(math.min(n, save.stats.carreras) .. "/" .. n, 163, 1, C.cian)
    end
    botones({{"+", "ELEGIR"}, {"B", "ATRAS"}}, 186)
end

local function dibujarMenus()
    local e = G.estado
    if e == "titulo" then
        MX.M3.titulo()   -- (menu) titulo nuevo como el de Excavabot
    elseif e == "titulo-antes" then   -- (antes) asi era el titulo (ya no se usa)
        dibujarFondoMenu(0.3)
        -- textoArco("KARTS", 26, 5, G.reloj * 0.5)
        -- centro("MAXIMOT", 66, 3, C.blanco)
        textoArco("TURBO", 26, 5, G.reloj * 0.5)   -- MaximotOS: nombre nuevo (Maximo lo pidio)
        centro("KARTS", 66, 3, C.blanco)
        -- local img = S.kart[save.piloto or 1][1 + math.floor(G.reloj * 2) % 3]
        -- antes (kart viejo): local img = MX.spritesKart(save.piloto or 1, save.pintura[save.piloto or 1] or 1)[1 + math.floor(G.reloj * 2) % 3]   -- MaximotOS
        local img = MX.spritesKart(save.piloto or 1, save.pintura[save.piloto or 1] or 1)[MX.kartMenu(G.reloj * 0.7)]   -- MaximotOS
        lg.setColor(1, 1, 1)
        -- antes (kart viejo): lg.draw(img, W / 2, 140 + math.sin(G.reloj * 6), 0, 3, 3, img:getWidth() / 2, img:getHeight())
        dspr(img, W / 2, 140 + math.sin(G.reloj * 6), 0, 2.2, 2.2, img.w / 2, img.h)
        if math.floor(G.reloj * 2) % 2 == 0 then centro(usaTeclado and "PRESIONA ESPACIO" or "PRESIONA A", 158, 1, C.amarillo) end
        centro("JUEGO ORIGINAL PARA MAXIMOTOS", 186, 1, C.gris)
        -- derecha("V2.0", W - 3, 3, 1, C.cian)   -- (2.0) (antes)
        derecha("V3.0", W - 3, 3, 1, C.cian)   -- (3.0)
        if (save.doomsday or 0) > 0 then derecha("DOOMSDAY X" .. save.doomsday, W - 3, 12, 0.75, C.rojo) end   -- (3.0)
        if (save.racha or 0) >= 2 then derecha("RACHA X" .. save.racha, W - 3, 20, 0.75, C.oro) end   -- (3.0) racha de victorias
    elseif e == "menu" then
        MX.M3.menu()   -- (menu) menu principal con flechas y logo que se mueve
    elseif e == "menu-antes" then   -- (antes) asi era el menu principal (ya no se usa)
        dibujarFondoMenu()
        -- textoArco("KARTS MAXIMOT", 10, 2, G.reloj * 0.3)
        textoArco("TURBO KARTS", 10, 2, G.reloj * 0.3)
        --[==[ antes: 6 opciones
        for i, op in ipairs(MENU) do
            local sel = i == G.sel
            local y = 36 + (i - 1) * 24
            panel(40, y, 120, 20, sel and C.amarillo or C.oscuro)
            centro(op, y + 3, 1.3, sel and C.amarillo or C.blanco)
            if sel then centro(MENU_TXT[i], y + 13, 0.85, C.gris) end
        end
        ]==]
        -- MaximotOS: 9 opciones; la explicacion sale abajo
        for i, op in ipairs(MENU) do
            local sel = i == G.sel
            -- (antes) local y = 24 + (i - 1) * 16.5
            -- (antes) panel(40, y, 120, 15, sel and C.amarillo or C.oscuro)
            -- (antes) centro(op, y + 3, 1.2, sel and C.amarillo or C.blanco)
            local y = 23 + (i - 1) * 14.8   -- MaximotOS (contenido nuevo): 10 opciones
            panel(40, y, 120, 13.5, sel and C.amarillo or C.oscuro)
            centro(op, y + 3, 1.1, sel and C.amarillo or C.blanco)
        end
        centro(MX.MENU_TXT[G.sel] or "", 174, 0.85, C.cian)
        -- antes (optimizado): color(C.bronce); lg.circle("fill", 166, 15, 3); color(C.oro); lg.circle("fill", 166, 15, 2)
        lg.setColor(1, 1, 1); dspr(S.moneda[1], 166 - 4, 15 - 4, 0, 1, 1)
        textoS(tostring(save.monedas), 171, 12, 1, C.oro)
        botones({{"+", "ELEGIR"}, {"A", "ACEPTAR"}}, 186)
    elseif e == "dificultad" then
        dibujarFondoMenu()
        titulo("DIFICULTAD")
        for i, d in ipairs(DIF) do
            local sel = i == G.sel
            local x = 8 + (i - 1) * 63
            panel(x, 40, 58, 110, sel and d.col or C.oscuro)
            centro(d.nombre, 50, 1, sel and d.col or C.blanco, 1, x + 29)
            -- local img = S.kart[G.piloto or 1][1]
            local img = MX.spritesKart(G.piloto or 1, save.pintura[G.piloto or 1] or 1)[1]   -- MaximotOS: con tu pintura
            lg.setColor(1, 1, 1, sel and 1 or 0.5)
            -- antes (kart viejo): lg.draw(img, x + 29, 95, 0, 2, 2, img:getWidth() / 2, img:getHeight())
            dspr(img, x + 29, 95, 0, 1.7, 1.7, img.w / 2, img.h)
            if G.modo == "gp" then
                -- for c = 1, 2 do
                -- for c = 1, #COPAS do
                --     dibujarTrofeo(x + 11 + (c - 1) * 18, 108, save.copas[c][i] or 0, 1.1)
                -- end
                for c = 1, #COPAS do   -- MaximotOS: 6 copas, trofeos mas chiquitos
                    -- (antes) dibujarTrofeo(x + 6 + (c - 1) * 9.2, 110, save.copas[c][i] or 0, 0.7)
                    dibujarTrofeo(x + 6 + (c - 1) * 7.6, 110, save.copas[c][i] or 0, 0.6)   -- MaximotOS (contenido nuevo): 7 copas
                end
                centro("COPAS", 126, 0.85, C.gris, 1, x + 29)
            end
            local txt = ({"RIVALES LENTOS", "UN BUEN RETO", "SIN PIEDAD"})[i]
            centro(txt, 138, 0.75, C.gris, 1, x + 29)
        end
        botones({{"+", "ELEGIR"}, {"A", "ACEPTAR"}, {"B", "ATRAS"}}, 186)
    elseif e == "piloto" then
        MX.menuPiloto()   -- MaximotOS: 14 pilotos en 2 filas de 7
        --[==[ antes: 8 pilotos en 2 filas de 4
        dibujarFondoMenu()
        titulo("ELIGE PILOTO")
        for i, pil in ipairs(PILOTOS) do
            local col = (i - 1) % 4
            local fila = math.floor((i - 1) / 4)
            local x, y = 8 + col * 47, 28 + fila * 42
            local sel = i == G.sel
            local abierto = pilotoAbierto(i)
            panel(x, y, 43, 38, sel and C.amarillo or C.oscuro)
            if abierto then
                -- antes (kart viejo): local img = S.kart[i][sel and (1 + math.floor(G.reloj * 3) % 3) or 1]
                local img = S.kart[i][sel and MX.kartMenu(G.reloj) or 1]
                lg.setColor(1, 1, 1)
                -- antes (kart viejo): lg.draw(img, x + 21.5, y + 27, 0, 1.6, 1.6, img:getWidth() / 2, img:getHeight())
                dspr(img, x + 21.5, y + 27, 0, 1.36, 1.36, img.w / 2, img.h)
                centro(pil.nombre, y + 29, 0.85, sel and C.amarillo or C.blanco, 1, x + 21.5)
            else
                centro("?", y + 10, 2, C.gris, 1, x + 21.5)
                centro("BLOQUEADO", y + 29, 0.75, C.gris, 1, x + 21.5)
            end
        end
        local pil = PILOTOS[G.sel]
        panel(8, 116, 184, 64, C.oscuro)
        if pilotoAbierto(G.sel) then
            textoS(pil.nombre, 14, 120, 1.3, pil.x)
            derecha(pil.txt, 186, 121, 0.85, C.gris)
            barras(14, 134, "VELOCIDAD", pil.vel, C.rojo)
            barras(14, 144, "ACELERAR", pil.acel, C.amarillo)
            barras(14, 154, "MANEJO", pil.man, C.verde)
            barras(14, 164, "OBJETOS", pil.obj, C.cian)
            textoS("PESO", 120, 134, 1, C.gris)
            for k = 1, 5 do
                if k <= pil.peso then color(C.morado) else color(C.oscuro) end
                lg.rectangle("fill", 120 + (k - 1) * 9, 144, 8, 5)
            end
        else
            centro("PILOTO SECRETO", 126, 1.3, C.gris)
            centro("GANA EL ORO EN " .. COPAS[pil.req].nombre, 146, 1, C.amarillo)
            centro("PARA DESBLOQUEARLO", 158, 1, C.gris)
        end
        botones({{"+", "ELEGIR"}, {"A", "ACEPTAR"}, {"B", "ATRAS"}}, 186)
        ]==]
    elseif e == "copa" then
        MX.menuCopa()   -- MaximotOS: 6 copas en 2 filas
        --[==[ antes: 3 copas
        dibujarFondoMenu()
        titulo("ELIGE COPA")
        centro(DIF[G.dif].nombre, 22, 1, DIF[G.dif].col)
        for i, cp in ipairs(COPAS) do
            local sel = i == G.sel
            -- MaximotOS: ahora son 3 copas; abajo salen las pistas de la copa elegida
            local x = 5 + (i - 1) * 64
            local abierta = copaAbierta(i)
            local cx = x + 30
            panel(x, 32, 62, 92, sel and cp.col or C.oscuro)
            centro(cp.nombre:gsub("COPA ", ""), 38, 1, abierta and cp.col or C.gris, 1, cx)
            dibujarTrofeo(cx, 50, save.copas[i][G.dif] or 0, 2)
            if abierta then
                local tr = save.copas[i][G.dif] or 0
                centro(tr == 3 and "ORO" or (tr == 2 and "PLATA" or (tr == 1 and "BRONCE" or "SIN TROFEO")), 108, 0.75, tr > 0 and trofeoCol(tr) or C.gris, 1, cx)
            else
                centro("BLOQUEADA", 100, 0.85, C.gris, 1, cx)
            end
        end
        local cp = COPAS[G.sel]
        panel(5, 128, 190, 52, C.oscuro)
        if copaAbierta(G.sel) then
            for k, pi in ipairs(cp.pistas) do
                texto(k .. ". " .. PISTAS[pi].nombre, 12 + ((k - 1) % 2) * 92, 136 + math.floor((k - 1) / 2) * 14, 0.75, C.blanco)
            end
        else
            centro("GANA UN TROFEO EN", 140, 0.85, C.amarillo)
            centro(COPAS[G.sel - 1].nombre, 154, 1, COPAS[G.sel - 1].col)
        end
        botones({{"+", "ELEGIR"}, {"A", "EMPEZAR"}, {"B", "ATRAS"}}, 186)
        ]==]
    elseif e == "pista" then
        MX.menuPista()   -- MaximotOS: lista larga que se recorre
        --[==[ antes: 16 renglones fijos
        dibujarFondoMenu()
        titulo(G.modo == "crono" and "CONTRARRELOJ" or "CARRERA LIBRE")
        for i = 1, N_LISTA do
            local P = PISTAS[i]
            local sel = i == G.sel
            -- local y = 26 + (i - 1) * 18
            local y = 23 + (i - 1) * 9.9   -- MaximotOS: 12 pistas, 3 viajes y el gran viaje
            local abierta = pistaAbierta(i)
            local colV = P.explorar and C.blanco or (PISTAS_DEF[i].todas and C.oro or (P.viaje and C.cian or C.blanco))
            panel(6, y, 96, 9, sel and C.amarillo or (P.viaje and colV or C.oscuro))
            texto(abierta and P.nombre or "BLOQUEADA", 10, y + 2, 0.75, sel and C.amarillo or (abierta and colV or C.gris))
        end
        local P = PISTAS[G.sel]
        panel(106, 26, 88, 142, C.oscuro)
        if pistaAbierta(G.sel) then
            dibujarMapa(P, 116, 32, 68)
            textoS("RECORD", 112, 108, 1, C.gris)
            local rec = save.rec[G.sel]
            textoS(formatoT(rec and rec.total), 112, 118, 1, C.amarillo)
            textoS("MEJOR VUELTA", 112, 132, 1, C.gris)
            textoS(formatoT(rec and rec.vuelta), 112, 142, 1, C.cian)
            -- textoS(math.floor(P.largo / 1000) .. " PISTA x" .. VUELTAS, 112, 156, 0.75, C.gris)
            textoS(P.viaje and (#P.partes .. " PISTAS SIN PARAR") or (math.floor(P.largo / 1000) .. " PISTA x" .. VUELTAS), 112, 156, 0.75, P.viaje and C.cian or C.gris)
        else
            centro("GANA UN TROFEO", 80, 0.85, C.amarillo, 1, 150)
            -- centro("EN COPA TURBO", 92, 0.85, C.amarillo, 1, 150)
            local cp = COPAS[(PISTAS_DEF[G.sel].copa or math.ceil(G.sel / 4)) - 1]
            if PISTAS_DEF[G.sel].todas then centro("EN LAS 3 COPAS", 92, 0.75, C.amarillo, 1, 150)
            else centro("EN " .. (cp and cp.nombre or "COPA TURBO"), 92, 0.75, C.amarillo, 1, 150) end
        end
        botones({{"+", "ELEGIR"}, {"A", "CORRER"}, {"B", "ATRAS"}}, 186)
        ]==]
    -- MaximotOS: pantallas nuevas
    elseif e == "retos" then MX.menuRetos()
    elseif e == "jefes" then MX.menuJefes()
    elseif e == "garaje" then MX.menuGaraje()
    elseif e == "logros" then MX.menuLogros()
    elseif e == "objetos" then MX.menuObjetos()   -- MaximotOS (contenido nuevo)
    elseif e == "ajustes" then
        dibujarFondoMenu()
        titulo("AJUSTES")
        local val = {save.sonido, save.musica, save.auto}
        for i, op in ipairs(AJUSTES) do
            local sel = i == G.sel
            local y = 32 + (i - 1) * 24
            panel(30, y, 140, 20, sel and C.amarillo or C.oscuro)
            if sel then MX.M3.brillo(30, y, 140, 20) end   -- (menu) la elegida brilla y tiene flechas
            textoS(op, 38, y + 6, 1, sel and C.amarillo or C.blanco)
            if val[i] ~= nil then derecha(val[i] and "SI" or "NO", 162, y + 6, 1, val[i] and C.verde or C.rojo) end
        end
        botones({{"+", "ELEGIR"}, {"A", "CAMBIAR"}, {"B", "ATRAS"}}, 186)
    elseif e == "controles" then
        dibujarFondoMenu(0.8)
        titulo("CONTROLES")
        local lista = usaTeclado and {
            {"W / FLECHA ARRIBA", "ACELERAR"}, {"S / FLECHA ABAJO", "FRENAR"}, {"A D / FLECHAS", "GIRAR"},
            {"ESPACIO / SHIFT", "DERRAPAR"}, {"E / Q", "USAR OBJETO"}, {"ENTER / ESC", "PAUSA"}, {"F11", "PANTALLA COMPLETA"},
        } or {
            {"A", "ACELERAR"}, {"B", "FRENAR"}, {"CRUCETA / STICK", "GIRAR"}, {"R1 / Y", "DERRAPAR"},
            {"L1 / X", "USAR OBJETO"}, {"START", "PAUSA"}, {"SELECT + START", "SALIR"},
        }
        for i, l in ipairs(lista) do
            textoS(l[1], 12, 28 + (i - 1) * 12, 1, C.amarillo)
            textoS(l[2], 112, 28 + (i - 1) * 12, 1, C.blanco)
        end
        centro("DERRAPE: MANTEN DERRAPAR MIENTRAS GIRAS", 120, 0.85, C.cian)
        centro("CHISPAS AZULES, NARANJAS Y MORADAS", 131, 0.85, C.cian)
        centro("AL SOLTAR SALES CON TURBO", 142, 0.85, C.cian)
        centro("ARRANQUE TURBO: ACELERA CUANDO SALE EL 1", 156, 0.85, C.verde)
        botones({{"B", "VOLVER"}}, 186)
    end
end

local function dibujarResultado()
    lg.setColor(C.fondo[1], C.fondo[2], C.fondo[3], 0.9)
    -- antes (optimizado): lg.rectangle("fill", 0, 0, W, H)
    rect(0, 0, W, H)
    titulo(G.modo == "crono" and "TIEMPO FINAL" or "RESULTADOS", 6)
    centro(G.pista.nombre, 22, 1, C.gris)
    if G.modo == "crono" then
        local j = G.jugador
        centro(formatoT(j.fin), 50, 3, C.amarillo)
        if G.nuevoRecord then textoArco("NUEVO RECORD!", 76, 1.5, G.reloj) end
        centro("MEJOR VUELTA " .. formatoT(j.mejorVuelta), 98, 1, G.nuevaVuelta and C.cian or C.blanco)
        local rec = save.rec[G.pistaIdx]
        centro("RECORD " .. formatoT(rec and rec.total), 112, 1, C.gris)
        -- MaximotOS: fantasma
        if G.fantasmaVencido then centro("LE GANASTE A TU FANTASMA!", 128, 1, C.verde)
        elseif G.fantasmaNuevo then centro("TU FANTASMA QUEDO GUARDADO", 128, 1, C.cian)
        elseif G.fant then centro("TU FANTASMA FUE MAS RAPIDO", 128, 1, C.naranja) end
    else
        --[==[ antes: renglones de 17 de alto
        for i, e in ipairs(G.res) do
            local y = 34 + (i - 1) * 17
            local jug = e.r.humano
            panel(14, y, 172, 15, jug and C.amarillo or C.oscuro, 0.8)
            local pc = i == 1 and C.oro or (i == 2 and C.plata or (i == 3 and C.bronce or C.blanco))
            textoS(i .. SUFIJO[i], 18, y + 4, 1, pc)
            local img = S.kart[e.r.pi][1]
            -- antes (kart viejo): lg.setColor(1, 1, 1); lg.draw(img, 52, y + 14, 0, 0.6, 0.6, img:getWidth() / 2, img:getHeight())
            lg.setColor(1, 1, 1); dspr(img, 52, y + 14, 0, 0.51, 0.51, img.w / 2, img.h)
            textoS(e.r.pil.nombre, 62, y + 4, 1, jug and C.amarillo or C.blanco)
            derecha(formatoT(e.t), e.pts and 152 or 182, y + 4, 1, C.gris)
            if e.pts then derecha("+" .. e.pts, 182, y + 4, 1, C.verde) end
        end
        ]==]
        -- MaximotOS: renglones mas chicos para que quepan premios; en cada modo sale otra cosa a la derecha
        if G.modo == "jefe" then
            if G.jefeGanado then textoArco("LE GANASTE AL JEFE!", 34, 1.5, G.reloj) else centro("EL JEFE GANO ESTA VEZ", 36, 1.3, C.naranja) end
        end
        local y0 = G.modo == "jefe" and 56 or 34
        for i, e in ipairs(G.res) do
            local y = y0 + (i - 1) * 15
            local jug = e.r.humano
            panel(14, y, 172, 13, jug and C.amarillo or C.oscuro, 0.8)
            local pc = i == 1 and C.oro or (i == 2 and C.plata or (i == 3 and C.bronce or C.blanco))
            textoS(i .. SUFIJO[i], 18, y + 3, 1, pc)
            local img = (e.r.spr or S.kart[e.r.pi])[1]
            -- antes (kart viejo): lg.setColor(1, 1, 1); lg.draw(img, 52, y + 12, 0, 0.55, 0.55, img:getWidth() / 2, img:getHeight())
            lg.setColor(1, 1, 1); dspr(img, 52, y + 12, 0, 0.47, 0.47, img.w / 2, img.h)
            textoS(e.r.pil.nombre, 62, y + 3, 1, jug and C.amarillo or C.blanco)
            local dato = formatoT(e.t)
            if G.modo == "elim" then
                local vivos = 0
                for _, q in ipairs(G.res) do if not q.r.fueraPos then vivos = vivos + 1 end end
                dato = e.r.fueraPos and "FUERA" or (vivos == 1 and "GANADOR!" or "SIGUE")
            elseif G.modo == "monedas" then dato = (e.r.monedas or 0) .. " MONEDAS" end
            derecha(dato, e.pts and 152 or 182, y + 3, 1, C.gris)
            if e.pts then derecha("+" .. e.pts, 182, y + 3, 1, C.verde) end
        end
    end
    MX.premiosResultado()
    botones({{"A", "SEGUIR"}}, 186)
end

-- MaximotOS: monedas ganadas y novedades (pilotos, copas, logros) abajo de los resultados
function MX.premiosResultado()
    if G.premio then MX.moneditas(78, 156, "+" .. G.premio .. " MONEDAS") end
    local nov = G.novedades
    if nov and #nov > 0 then
        local k = math.floor(G.reloj / 2) % #nov + 1
        -- antes (optimizado): lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 166, W, 11)
        lg.setColor(0, 0, 0, 0.6); rect(0, 166, W, 11)
        centro(nov[k], 168, 0.85, C.cian)
    end
end

local function standings()
    local lista = {}
    -- for i = 1, #PILOTOS do lista[i] = i end
    -- MaximotOS: solo los 8 que corren esta copa
    if G.gp.roster then for i, pi in ipairs(G.gp.roster) do lista[i] = pi end
    else for i = 1, #PILOTOS do lista[i] = i end end
    table.sort(lista, function(a, b)
        local pa, pb = G.gp.puntos[a] or 0, G.gp.puntos[b] or 0
        if pa ~= pb then return pa > pb end
        -- return a == G.piloto
        if (a == G.piloto) ~= (b == G.piloto) then return a == G.piloto end   -- MaximotOS: orden valido para table.sort
        return a < b
    end)
    return lista
end

local function dibujarTabla()
    dibujarFondoMenu(0.7)
    local cp = COPAS[G.gp.copa]
    titulo(cp.nombre, 6)
    centro("CARRERA " .. G.gp.carrera .. " DE 4", 22, 1, C.gris)
    for i, pi in ipairs(standings()) do
        local y = 34 + (i - 1) * 17
        local jug = pi == G.piloto
        panel(24, y, 152, 15, jug and C.amarillo or C.oscuro, 0.85)
        textoS(i .. SUFIJO[i], 28, y + 4, 1, C.blanco)
        -- local img = S.kart[pi][1]
        local img = (jug and MX.spritesKart(pi, save.pintura[pi] or 1) or S.kart[pi])[1]   -- MaximotOS
        -- antes (kart viejo): lg.setColor(1, 1, 1); lg.draw(img, 62, y + 14, 0, 0.6, 0.6, img:getWidth() / 2, img:getHeight())
        lg.setColor(1, 1, 1); dspr(img, 62, y + 14, 0, 0.51, 0.51, img.w / 2, img.h)
        textoS(PILOTOS[pi].nombre, 72, y + 4, 1, jug and C.amarillo or C.blanco)
        derecha(G.gp.puntos[pi] .. " PTS", 172, y + 4, 1, C.verde)
    end
    botones({{"A", G.gp.carrera < 4 and "SIGUIENTE CARRERA" or "VER TROFEO"}}, 186)
end

local function dibujarTrofeoFinal()
    dibujarFondoMenu(0.6)
    local cp = COPAS[G.gp.copa]
    titulo(cp.nombre, 10)
    local lugar = G.gp.lugar
    if lugar <= 3 then
        textoArco(({"ORO!", "PLATA!", "BRONCE!"})[lugar], 32, 3, G.reloj)
        dibujarTrofeo(W / 2, 62 + math.sin(G.reloj * 3) * 2, 4 - lugar, 6)
        centro("QUEDASTE EN " .. lugar .. SUFIJO[lugar] .. " LUGAR", 130, 1, C.blanco)
    else
        centro("QUEDASTE EN " .. lugar .. SUFIJO[lugar] .. " LUGAR", 60, 1.5, C.blanco)
        centro("SIN TROFEO ESTA VEZ", 84, 1, C.gris)
        centro("INTENTALO OTRA VEZ!", 100, 1, C.amarillo)
    end
    -- local y = 146
    -- for _, m in ipairs(G.gp.avisos or {}) do centro(m, y, 1, C.cian); y = y + 11 end
    -- MaximotOS: caben 3 avisos; si hay mas van pasando
    local av = G.gp.avisos or {}
    local y = 142
    local ini = #av > 3 and (math.floor(G.reloj / 2.5) % (#av - 2)) or 0
    for k = 1, math.min(3, #av) do centro(av[ini + k], y, 0.85, C.cian); y = y + 11 end
    if G.gp.premio then MX.moneditas(70, 175, "+" .. G.gp.premio .. " MONEDAS") end
    botones({{"A", "MENU"}}, 186)
end

-- ------------------------------------------------------------------ acciones (teclado y mando)
local ultimaAccion, ultimaT = nil, 0
local pausaSel = 1

local function empezarGP(copa)
    G.gp = {copa = copa, carrera = 1, puntos = {}}
    for i = 1, #PILOTOS do G.gp.puntos[i] = 0 end
    -- nuevaCarrera(COPAS[copa].pistas[1])
    -- MaximotOS: la COPA SORPRESA escoge 4 pistas al azar de las que tienes abiertas
    G.gp.pistas = {}
    if COPAS[copa].sorpresa then
        local bolsa = {}
        for _, i in ipairs(MX.LISTA_SOLO) do if pistaAbierta(i) then bolsa[#bolsa + 1] = i end end
        for i = #bolsa, 2, -1 do local k = rnd(i); bolsa[i], bolsa[k] = bolsa[k], bolsa[i] end
        for k = 1, 4 do G.gp.pistas[k] = bolsa[(k - 1) % #bolsa + 1] end
    else
        for k, pi in ipairs(COPAS[copa].pistas) do G.gp.pistas[k] = pi end
    end
    nuevaCarrera(G.gp.pistas[1])
end

local function irMenu()
    if SFX.motor then SFX.motor:stop() end
    G.estado = "menu"
    G.sel = 1
    G.gp = nil
    tocarMusica(3, -2)
end

local function mover(d, n, cols)
    cols = cols or 1
    local s = G.sel
    if d == "izq" then s = s - 1 elseif d == "der" then s = s + 1
    elseif d == "arriba" then s = s - cols elseif d == "abajo" then s = s + cols end
    if s >= 1 and s <= n then G.sel = s; sonar("mover") end
end

-- MaximotOS: todas las acciones de los menus (con RETOS, JEFES, GARAJE y LOGROS)
local function volverMenu(op)
    G.estado = "menu"
    G.sel = 1
    for i, o in ipairs(MENU) do if o == op then G.sel = i end end
end
function MX.posEnLista(idx)
    for n, i in ipairs(MX.listaPistas()) do if i == idx then return n end end
    return 1
end
function MX.ultimoJefe()
    for k = 1, #MX.JEFES do if MX.jefeAbierto(k) and not save.jefes[k] then return k end end
    return 1
end
function MX.accion(a)
    local e = G.estado
    local ok = a == "aceptar" or a == "start"
    if e == "titulo" then
        if ok then sonar("ok"); irMenu() end
    elseif e == "menu" then
        if a == "arriba" or a == "abajo" then mover(a, #MENU)
        elseif ok then
            sonar("ok")
            local op = MENU[G.sel]
            if op == "GRAN PREMIO" then G.modo = "gp"; G.estado = "dificultad"; G.sel = G.dif or 2
            elseif op == "CARRERA LIBRE" then G.modo = "libre"; G.estado = "dificultad"; G.sel = G.dif or 2
            elseif op == "RETOS" then G.estado = "retos"; G.sel = G.retoSel or 1
            elseif op == "CONTRARRELOJ" then G.modo = "crono"; G.estado = "piloto"; G.sel = save.piloto
            elseif op == "EXPLORAR" then G.modo = "explorar"; G.estado = "piloto"; G.sel = save.piloto
            elseif op == "GARAJE" then G.estado = "garaje"; G.garajePil = save.piloto; G.sel = save.pintura[save.piloto] or 1
            -- elseif op == "LOGROS" then G.estado = "logros"; G.sel = 1   (antes: la lista vieja)
            elseif op == "LOGROS" then if MX.LG then MX.LG.pantalla() else G.estado = "logros"; G.sel = 1 end   -- (logros)
            elseif op == "FORJA" then MX.V4.FJ.pantalla()   -- (4.0)
            elseif op == "OBJETOS" then G.estado = "objetos"; G.sel = 1   -- MaximotOS (contenido nuevo)
            elseif op == "AJUSTES" then G.estado = "ajustes"; G.sel = 1
            else love.event.quit() end
        elseif a == "atras" then G.estado = "titulo" end
    elseif e == "retos" then
        if a == "arriba" or a == "abajo" then mover(a, #MX.RETOS)
        elseif ok then
            sonar("ok")
            G.retoSel = G.sel
            G.modo = MX.RETOS[G.sel].id
            G.gp = nil
            if G.modo == "jefe" then G.estado = "piloto"; G.sel = save.piloto
            else G.estado = "dificultad"; G.sel = G.dif or 2 end
        elseif a == "atras" then volverMenu("RETOS") end
    elseif e == "dificultad" then
        if a == "izq" or a == "der" then mover(a, 3)
        elseif ok then sonar("ok"); G.dif = G.sel; G.estado = "piloto"; G.sel = save.piloto
        elseif a == "atras" then
            if G.modo == "elim" or G.modo == "monedas" then G.estado = "retos"; G.sel = G.retoSel or 1
            else volverMenu(G.modo == "gp" and "GRAN PREMIO" or "CARRERA LIBRE") end
        end
    elseif e == "piloto" then
        if a == "izq" or a == "der" or a == "arriba" or a == "abajo" then mover(a, #PILOTOS, 7)
        elseif ok then
            if not pilotoAbierto(G.sel) then sonar("no"); return end
            sonar("ok")
            G.piloto = G.sel
            save.piloto = G.sel
            guardar()
            if G.modo == "gp" then G.estado = "copa"; G.sel = G.copaSel or 1
            elseif G.modo == "explorar" then G.gp = nil; nuevaCarrera(PISTA_EXPLORAR)
            elseif G.modo == "jefe" then G.estado = "jefes"; G.sel = MX.ultimoJefe()
            else
                G.estado = "pista"
                G.sel = MX.posEnLista(G.pistaIdx or 1)
                fondo.pista = MX.listaPistas()[G.sel]; fondo.z = 0
            end
        elseif a == "atras" then
            if G.modo == "crono" then volverMenu("CONTRARRELOJ")
            elseif G.modo == "explorar" then volverMenu("EXPLORAR")
            elseif G.modo == "jefe" then G.estado = "retos"; G.sel = G.retoSel or 3
            else G.estado = "dificultad"; G.sel = G.dif end
        end
    elseif e == "copa" then
        if a == "izq" or a == "der" then mover(a, #COPAS)
        -- (antes) elseif a == "arriba" or a == "abajo" then mover(a, #COPAS, 3)
        elseif a == "arriba" or a == "abajo" then mover(a, #COPAS, 4)   -- MaximotOS (contenido nuevo): 4 copas por fila
        elseif ok then
            if not copaAbierta(G.sel) then sonar("no"); return end
            sonar("ok"); G.copaSel = G.sel; empezarGP(G.sel)
        elseif a == "atras" then G.estado = "piloto"; G.sel = G.piloto end
    elseif e == "pista" then
        local lista = MX.listaPistas()
        if a == "arriba" or a == "abajo" then mover(a, #lista); fondo.pista = lista[G.sel]; fondo.z = 0
        elseif ok then
            local i = lista[G.sel]
            if not pistaAbierta(i) then sonar("no"); return end
            sonar("ok"); G.gp = nil; nuevaCarrera(i)
        elseif a == "atras" then G.estado = "piloto"; G.sel = G.piloto; fondo.pista = 1 end
    elseif e == "jefes" then
        if a == "izq" or a == "der" then mover(a, #MX.JEFES)
        elseif ok then
            if not MX.jefeAbierto(G.sel) then sonar("no"); return end
            sonar("ok"); G.jefe = G.sel; G.gp = nil; nuevaCarrera(MX.JEFES[G.sel].pista)
        elseif a == "atras" then G.estado = "piloto"; G.sel = G.piloto end
    elseif e == "garaje" then
        if a == "izq" or a == "der" then mover(a, #MX.PINTURAS)
        elseif a == "arriba" or a == "abajo" then
            local d = a == "arriba" and -1 or 1
            local pi = G.garajePil or save.piloto
            for _ = 1, #PILOTOS do
                pi = (pi - 1 + d) % #PILOTOS + 1
                if pilotoAbierto(pi) then break end
            end
            G.garajePil = pi; G.sel = save.pintura[pi] or 1; sonar("mover")
        elseif ok then
            local pi = G.garajePil or save.piloto
            local k = G.sel
            local pin = MX.PINTURAS[k]
            if save.pinturas[k] then
                save.pintura[pi] = k; sonar("ok"); MX.msgGaraje = "LISTO!"
            elseif save.monedas >= pin.precio then
                save.monedas = save.monedas - pin.precio
                save.pinturas[k] = true
                save.pintura[pi] = k
                sonar("listo")
                local nov = {}
                MX.revisarLogros(nov)
                MX.msgGaraje = nov[1] or "COMPRADA!"
            else
                sonar("no"); MX.msgGaraje = "NO TE ALCANZA"
            end
            MX.msgGarajeT = G.reloj + 2.5
            guardar()
        elseif a == "atras" then volverMenu("GARAJE") end
    elseif e == "logros" then
        if a == "arriba" or a == "abajo" then mover(a, #MX.LOGROS)
        elseif a == "atras" then volverMenu("LOGROS") end
    elseif e == "objetos" then   -- MaximotOS (contenido nuevo)
        -- if a == "izq" or a == "der" or a == "arriba" or a == "abajo" then mover(a, #ORDEN_ICONOS, 5)   (antes)
        if a == "izq" or a == "der" or a == "arriba" or a == "abajo" then mover(a, #ORDEN_ICONOS, 6)   -- (2.0) 6 por fila
        elseif a == "atras" then volverMenu("OBJETOS") end
    elseif e == "ajustes" then
        if a == "arriba" or a == "abajo" then mover(a, #AJUSTES)
        elseif ok or ((a == "izq" or a == "der") and G.sel <= 3) then
            sonar("ok")
            if G.sel == 1 then save.sonido = not save.sonido
            elseif G.sel == 2 then
                save.musica = not save.musica
                if G.musica then if save.musica then G.musica:play() else G.musica:pause() end end
            elseif G.sel == 3 then save.auto = not save.auto
            elseif G.sel == 4 then G.estado = "controles"
            else volverMenu("AJUSTES") end
            guardar()
        elseif a == "atras" then volverMenu("AJUSTES") end
    elseif e == "controles" then
        if a == "atras" or ok then G.estado = "ajustes"; G.sel = 4 end
    elseif e == "carrera" then
        if a == "start" and not G.finT then
            G.estado = "pausa"; pausaSel = 1
            SFX.motor:stop()
            if G.musica then G.musica:pause() end
        elseif a == "objeto" then G.usar = true end
    elseif e == "pausa" then
        if a == "arriba" then pausaSel = math.max(1, pausaSel - 1); sonar("mover")
        -- elseif a == "abajo" then pausaSel = math.min(3, pausaSel + 1); sonar("mover")   (antes: 3 opciones)
        elseif a == "abajo" then pausaSel = math.min(#MX.M3.PAUSA_OPS, pausaSel + 1); sonar("mover")   -- (logros) 4 con LOGROS
        elseif a == "start" or a == "atras" or (a == "aceptar" and pausaSel == 1) then
            G.estado = "carrera"
            if G.musica and save.musica then G.musica:play() end
        elseif a == "aceptar" and MX.M3.PAUSA_OPS[pausaSel] == "LOGROS" then MX.LG.pantalla()   -- (logros)
        elseif a == "aceptar" and MX.M3.PAUSA_OPS[pausaSel] == "FORJA" then MX.V4.FJ.pantalla()   -- (4.0)
        elseif a == "aceptar" then
            sonar("ok")
            MX.salirExplorar()   -- en EXPLORAR tus monedas se guardan
            if pausaSel == 2 then nuevaCarrera(G.pistaIdx) else irMenu() end
        end
    elseif e == "resultado" then
        if ok then
            sonar("ok")
            SFX.motor:stop()
            if G.gp then G.estado = "tabla"
            elseif G.modo == "jefe" then G.estado = "jefes"; G.sel = G.jefe or 1
            else
                G.estado = "pista"
                G.sel = MX.posEnLista(G.pistaIdx)
                fondo.pista = G.pistaIdx
            end
        end
    elseif e == "tabla" then
        if ok then
            sonar("ok")
            if G.gp.carrera < 4 then
                G.gp.carrera = G.gp.carrera + 1
                nuevaCarrera(G.gp.pistas[G.gp.carrera])
            else
                local lugar = 1
                for i, pi in ipairs(standings()) do if pi == G.piloto then lugar = i end end
                G.gp.lugar = lugar
                G.gp.avisos = {}
                local trofeo = lugar <= 3 and (4 - lugar) or 0
                local c = G.gp.copa
                local antes = MX.foto()
                if trofeo > (save.copas[c][G.dif] or 0) then save.copas[c][G.dif] = trofeo end
                local premio = ({50, 30, 20})[lugar] or 5
                G.gp.premio = premio
                save.monedas = math.min(999999, save.monedas + premio)
                MX.stat("monedasTot", premio)
                MX.novedades(antes, G.gp.avisos)
                MX.revisarLogros(G.gp.avisos)
                guardar()
                G.estado = "trofeo"
                tocarMusica(1, 2)
            end
        end
    elseif e == "trofeo" then
        if ok then sonar("ok"); volverMenu("GRAN PREMIO"); G.gp = nil; tocarMusica(3, -2) end
    end
end

local function accion(a)
    --[[ antes: solo se ignoraba la MISMA accion repetida en 0.09 s (pero el eco del teclado a veces es OTRA accion:
         SELECT llega como ESCAPE = atras/pausa, Y llega como ESPACIO = aceptar, y a veces llega mas tarde que 0.09 s)
    local ahora = love.timer.getTime()
    if a == ultimaAccion and ahora - ultimaT < 0.09 then return end  -- la consola manda tecla y boton a la vez
    ultimaAccion, ultimaT = a, ahora
    ]]
    -- MaximotOS (arreglo): el eco se quita antes, por boton fisico (ver love.keypressed y love.gamepadpressed)
    -- MaximotOS (arreglo): al llegar a los resultados hay un ratito sin aceptar (si venias apretando A no te los saltas)
    if G.estado == "resultado" and (a == "aceptar" or a == "start") and G.reloj - (MX.resultadoT or -1) <= 0.6 then return end
    MX.accion(a)   -- MaximotOS: los menus nuevos (lo de abajo es como era antes)
    --[==[ antes:
    local e = G.estado
    if e == "titulo" then
        if a == "aceptar" or a == "start" then sonar("ok"); irMenu() end
    elseif e == "menu" then
        if a == "arriba" or a == "abajo" then mover(a, #MENU)
        elseif a == "aceptar" or a == "start" then
            sonar("ok")
            if G.sel == 1 then G.modo = "gp"; G.estado = "dificultad"; G.sel = G.dif or 2
            elseif G.sel == 2 then G.modo = "libre"; G.estado = "dificultad"; G.sel = G.dif or 2
            elseif G.sel == 3 then G.modo = "crono"; G.estado = "piloto"; G.sel = save.piloto
            elseif G.sel == 4 then G.modo = "explorar"; G.estado = "piloto"; G.sel = save.piloto
            elseif G.sel == 5 then G.estado = "ajustes"; G.sel = 1
            else love.event.quit() end
        elseif a == "atras" then G.estado = "titulo" end
    elseif e == "dificultad" then
        if a == "izq" or a == "der" then mover(a, 3)
        elseif a == "aceptar" or a == "start" then sonar("ok"); G.dif = G.sel; G.estado = "piloto"; G.sel = save.piloto
        elseif a == "atras" then G.estado = "menu"; G.sel = G.modo == "gp" and 1 or 2 end
    elseif e == "piloto" then
        if a == "izq" or a == "der" or a == "arriba" or a == "abajo" then mover(a, #PILOTOS, 4)
        elseif a == "aceptar" or a == "start" then
            if not pilotoAbierto(G.sel) then sonar("no"); return end
            sonar("ok")
            G.piloto = G.sel
            save.piloto = G.sel
            guardar()
            if G.modo == "gp" then G.estado = "copa"; G.sel = 1
            elseif G.modo == "explorar" then G.gp = nil; nuevaCarrera(PISTA_EXPLORAR)
            else G.estado = "pista"; G.sel = math.min(G.pistaIdx or 1, N_LISTA) end
        elseif a == "atras" then
            if G.modo == "crono" then G.estado = "menu"; G.sel = 3
            elseif G.modo == "explorar" then G.estado = "menu"; G.sel = 4
            else G.estado = "dificultad"; G.sel = G.dif end
        end
    elseif e == "copa" then
        if a == "izq" or a == "der" then mover(a, #COPAS)
        elseif a == "aceptar" or a == "start" then
            if not copaAbierta(G.sel) then sonar("no"); return end
            sonar("ok"); empezarGP(G.sel)
        elseif a == "atras" then G.estado = "piloto"; G.sel = G.piloto end
    elseif e == "pista" then
        if a == "arriba" or a == "abajo" then mover(a, N_LISTA); fondo.pista = G.sel; fondo.z = 0
        elseif a == "aceptar" or a == "start" then
            if not pistaAbierta(G.sel) then sonar("no"); return end
            sonar("ok"); G.gp = nil; nuevaCarrera(G.sel)
        elseif a == "atras" then G.estado = "piloto"; G.sel = G.piloto; fondo.pista = 1 end
    elseif e == "ajustes" then
        if a == "arriba" or a == "abajo" then mover(a, #AJUSTES)
        elseif a == "aceptar" or a == "start" or ((a == "izq" or a == "der") and G.sel <= 3) then
            sonar("ok")
            if G.sel == 1 then save.sonido = not save.sonido
            elseif G.sel == 2 then
                save.musica = not save.musica
                if G.musica then if save.musica then G.musica:play() else G.musica:pause() end end
            elseif G.sel == 3 then save.auto = not save.auto
            elseif G.sel == 4 then G.estado = "controles"
            else G.estado = "menu"; G.sel = 5 end
            guardar()
        elseif a == "atras" then G.estado = "menu"; G.sel = 5 end
    elseif e == "controles" then
        if a == "atras" or a == "aceptar" or a == "start" then G.estado = "ajustes"; G.sel = 4 end
    elseif e == "carrera" then
        if a == "start" and not G.finT then
            G.estado = "pausa"; pausaSel = 1
            SFX.motor:stop()
            if G.musica then G.musica:pause() end
        elseif a == "objeto" then G.usar = true end
    elseif e == "pausa" then
        if a == "arriba" then pausaSel = math.max(1, pausaSel - 1); sonar("mover")
        elseif a == "abajo" then pausaSel = math.min(3, pausaSel + 1); sonar("mover")
        elseif a == "start" or a == "atras" or ((a == "aceptar") and pausaSel == 1) then
            G.estado = "carrera"
            if G.musica and save.musica then G.musica:play() end
        elseif a == "aceptar" then
            sonar("ok")
            if pausaSel == 2 then nuevaCarrera(G.pistaIdx) else irMenu() end
        end
    elseif e == "resultado" then
        if a == "aceptar" or a == "start" then
            sonar("ok")
            SFX.motor:stop()
            if G.gp then G.estado = "tabla"
            else G.estado = "pista"; G.sel = G.pistaIdx; fondo.pista = G.pistaIdx end
        end
    elseif e == "tabla" then
        if a == "aceptar" or a == "start" then
            sonar("ok")
            if G.gp.carrera < 4 then
                G.gp.carrera = G.gp.carrera + 1
                nuevaCarrera(COPAS[G.gp.copa].pistas[G.gp.carrera])
            else
                local tabla = standings()
                local lugar = 1
                for i, pi in ipairs(tabla) do if pi == G.piloto then lugar = i end end
                G.gp.lugar = lugar
                G.gp.avisos = {}
                local trofeo = lugar <= 3 and (4 - lugar) or 0
                local c = G.gp.copa
                local antes2, antesP7, antesP8 = copaAbierta(2), pilotoAbierto(7), pilotoAbierto(8)
                local antes3 = copaAbierta(3)
                if trofeo > (save.copas[c][G.dif] or 0) then save.copas[c][G.dif] = trofeo end
                if not antes2 and copaAbierta(2) then G.gp.avisos[#G.gp.avisos + 1] = "NUEVA COPA: COPA GALAXIA!" end
                if not antes3 and copaAbierta(3) then G.gp.avisos[#G.gp.avisos + 1] = "NUEVA COPA: COPA ESTELAR!" end
                if not antesP7 and pilotoAbierto(7) then G.gp.avisos[#G.gp.avisos + 1] = "NUEVO PILOTO: BRASA!" end
                if not antesP8 and pilotoAbierto(8) then G.gp.avisos[#G.gp.avisos + 1] = "NUEVO PILOTO: ASTRO!" end
                guardar()
                G.estado = "trofeo"
                tocarMusica(1, 2)
            end
        end
    elseif e == "trofeo" then
        if a == "aceptar" or a == "start" then sonar("ok"); irMenu() end
    end
    ]==]
end

local TECLAS_PC = {w = 1, a = 1, s = 1, d = 1, space = 1, j = 1, k = 1, e = 1, q = 1, lshift = 1, rshift = 1, f11 = 1, p = 1, backspace = 1, l = 1}

-- MaximotOS (arreglo): en la consola cada boton llega DOS veces: como boton del mando y como tecla (el .gptk).
-- Cada boton del mando dice que tecla manda como eco; si la otra copia del mismo boton fisico ya llego
-- hace menos de 0.12 s, se ignora. Con mando conectado las teclas esperan un poquito (0.05 s) para ver si
-- llega el boton; sin mando (PC) las teclas funcionan al instante como siempre.
MX.GP_ECO = {back = "escape", start = "return", a = "z", b = "x", x = "e", leftshoulder = "e", y = "space", rightshoulder = "space",
    dpup = "up", dpdown = "down", dpleft = "left", dpright = "right"}
MX.ECO_T, MX.ESPERA_T = 0.12, 0.05
MX.ultGP, MX.ultTecla, MX.colaTeclas = {}, {}, {}
function MX.ahora() return love.timer.getTime() end
function MX.usaTecladoAhora() return usaTeclado end
function MX.hayMando()
    for _, js in ipairs(MX.mandos()) do if js:isGamepad() then return true end end
    return false
end
local teclaReal
function love.keypressed(k)
    if MX.hayMando() then
        local c = MX.colaTeclas
        c[#c + 1] = {k = k, t = MX.ahora()}
        return
    end
    teclaReal(k)
end
-- se llama en love.update: las teclas que esperaban
function MX.revisarCola()
    local c = MX.colaTeclas
    if #c == 0 then return end
    local ahora = MX.ahora()
    while c[1] and ahora - c[1].t >= MX.ESPERA_T do
        local e = table.remove(c, 1)
        local g = MX.ultGP[e.k]
        if not (g and g >= e.t - MX.ECO_T) then   -- si el mando no mando el mismo boton, es una tecla de verdad
            MX.ultTecla[e.k] = ahora
            teclaReal(e.k)
        end
    end
end
-- el stick del mando tambien manda flechas como eco
function MX.ecoStick(a)
    local k = a == "arriba" and "up" or (a == "abajo" and "down" or (a == "izq" and "left" or "right"))
    MX.ultGP[k] = MX.ahora()
end
teclaReal = function(k)
    if TECLAS_PC[k] then usaTeclado = true end
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()); love.resize(lg.getDimensions()); return end
    local enCarrera = G.estado == "carrera"
    if k == "up" or k == "w" then accion("arriba")
    elseif k == "down" or k == "s" then accion("abajo")
    elseif k == "left" or k == "a" then accion("izq")
    elseif k == "right" or k == "d" then accion("der")
    elseif k == "space" or k == "z" or k == "j" then if not enCarrera then accion("aceptar") end
    elseif k == "r" then MX.V4.cambiar()   -- (4.0) PC: cambia lo de la FORJA
    elseif k == "e" and (G.estado == "garaje" or MX.V4.boton()) then if G.estado == "garaje" then accion("objeto") end   -- (4.0)
    elseif k == "e" or k == "q" or k == "l" then if enCarrera then accion("objeto") end
    elseif k == "return" or k == "kpenter" or k == "p" then accion("start")
    elseif k == "escape" then accion(enCarrera and "start" or "atras")
    elseif k == "x" or k == "backspace" then if not enCarrera then accion("atras") end
    end
end

function love.gamepadpressed(js, b)
    local eco = MX.GP_ECO[b]
    if eco then
        local ahora = MX.ahora()
        local t = MX.ultTecla[eco]
        MX.ultGP[eco] = ahora
        if t and ahora - t < MX.ECO_T then return end   -- la tecla de este mismo boton ya hizo la accion
    end
    usaTeclado = false
    local enCarrera = G.estado == "carrera"
    if b == "dpup" and enCarrera then MX.V4.cambiar()   -- (4.0) ARRIBA en la carrera: cambia lo de la FORJA
    elseif b == "x" and G.estado == "garaje" then accion("objeto")   -- (4.0) X en el GARAJE: FORJA
    elseif b == "x" and enCarrera and MX.V4.boton() then return   -- (4.0) X usa lo de la FORJA (L1 usa el objeto)
    elseif b == "dpup" then accion("arriba")
    elseif b == "dpdown" then accion("abajo")
    elseif b == "dpleft" then accion("izq")
    elseif b == "dpright" then accion("der")
    elseif b == "a" then if not enCarrera then accion("aceptar") end
    elseif b == "b" then if not enCarrera then accion("atras") end
    elseif b == "x" or b == "leftshoulder" then if enCarrera then accion("objeto") end
    elseif b == "start" then
        if js:isGamepadDown("back") then love.event.quit() else accion("start") end
    end
end

local stickListo = true
local function stickMenus()
    if G.estado == "carrera" then return end
    -- for _, js in ipairs(love.joystick.getJoysticks()) do   -- antes: lista nueva en cada cuadro
    for _, js in ipairs(MX.mandos()) do
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if math.abs(ax) < 0.3 and math.abs(ay) < 0.3 then stickListo = true
            elseif stickListo then
                stickListo = false
                -- if math.abs(ay) > math.abs(ax) then accion(ay < 0 and "arriba" or "abajo")
                -- else accion(ax < 0 and "izq" or "der") end
                local a = math.abs(ay) > math.abs(ax) and (ay < 0 and "arriba" or "abajo") or (ax < 0 and "izq" or "der")
                MX.ecoStick(a)   -- MaximotOS (arreglo): el stick tambien llega como flecha del teclado
                accion(a)
            end
        end
    end
end

-- ===================================================================== (2.0) ACTUALIZACION 2.0
-- ULTRA TURBO (derrapa mucho rato: chispas arcoiris), REBUFO (ve pegadito detras de otro kart y te da turbo),
-- objeto nuevo TURBO DORADO (turbos sin fin por 6 segundos) y 3 logros nuevos.
-- Todo vive en MX.V2 (asi no se pasa del limite de variables locales de Lua).
MX.V2 = {}
do
    local V = MX.V2
    -- ULTRA TURBO: nivel 4 del derrape
    -- (antes) nivelCarga: 0.7 / 1.5 / 2.6 = niveles 1, 2 y 3
    nivelCarga = function(c) return c >= 3.6 and 4 or (c >= 2.6 and 3 or (c >= 1.5 and 2 or (c >= 0.7 and 1 or 0))) end
    COL_CARGA[4] = {1, 1, 1}   -- arcoiris (cambia de color en cada cuadro)
    MX.TURBO_NV[4] = 2.0
    function V.ultra(r)
        r.turbo = math.max(r.turbo, MX.TURBO_NV[4])
        if r.humano then
            aviso("ULTRA TURBO!", C.rosa, 1.2)
            MX.stat("ultra", 1)
            sonar("turbo")
            V.ultraT = 0.7
        end
    end

    -- TURBO DORADO: objeto nuevo
    MAPAS_ICONO.dorado = {
        "Yy....Yy..w.", ".Yy....Yywww", "..Yy....Yyw.", "...Yf....Yf.", "....Yf....Yf",
        "...Yf....Yf.", "..Yy....Yy..", ".Yy....Yy...", "Yy....Yy....",
    }
    ORDEN_ICONOS[#ORDEN_ICONOS + 1] = "dorado"
    NOMBRE_OBJ.dorado = "TURBO DORADO"
    MX.DESC_OBJ.dorado = {"TURBOS SIN FIN", "POR 6 SEGUNDOS"}
    PESOS[3][#PESOS[3] + 1] = {"dorado", 1}
    PESOS[4][#PESOS[4] + 1] = {"dorado", 2}
    PESOS[5][#PESOS[5] + 1] = {"dorado", 3}
    V.DORADO_T = 6
    MX.USAR_NUEVO.dorado = function(r)
        if (r.doradoT or 0) <= 0 then
            r.doradoT = V.DORADO_T
            if r.humano then aviso("TURBO DORADO!", C.oro, 1); MX.stat("dorados", 1) end
        end
        r.turbo = math.max(r.turbo, 1.0)
        sonar("turbo", r)
    end
    V.usarBase = usarObjeto
    usarObjeto = function(r)
        local o = r.obj
        V.usarBase(r)
        -- mientras dure el TURBO DORADO lo puedes seguir usando
        if o == "dorado" and (r.doradoT or 0) > 0 then r.obj, r.cant = "dorado", 1 end
    end

    -- cada cuadro de la carrera: tiempo del dorado y el REBUFO
    V.actBase = actualizarCarrera
    actualizarCarrera = function(dt)
        V.actBase(dt)
        if G.estado ~= "carrera" or G.cuenta > 0 then return end
        V.ultraT = math.max(0, (V.ultraT or 0) - dt)
        for _, r in ipairs(G.corredores) do
            if (r.doradoT or 0) > 0 then
                r.doradoT = r.doradoT - dt
                if r.doradoT <= 0 then
                    r.doradoT = 0
                    if r.obj == "dorado" then r.obj, r.cant = nil, 0 end
                end
            end
        end
        -- REBUFO: si vas rapido y pegadito detras de otro kart un ratito, te da un turbo
        local j = G.jugador
        if not j or j.fin or j.fueraPos then return end
        local cerca = false
        if j.v > VMAX * 0.55 and (j.aire or 0) <= 0 and j.giroGolpe <= 0 then
            for _, q in ipairs(G.corredores) do
                if q ~= j and not q.fueraPos and not q.fin then
                    local d = q.dist - j.dist
                    if d > 200 and d < 1400 and math.abs(q.x - j.x) < 0.22 then cerca = true; break end
                end
            end
        end
        if cerca then j.rebufo = (j.rebufo or 0) + dt
        else j.rebufo = math.max(0, (j.rebufo or 0) - dt * 2) end
        if j.rebufo >= 1.3 then
            j.rebufo = 0
            j.turbo = math.max(j.turbo, 0.9)
            sonar("miniturbo")
            aviso("REBUFO!", C.cian, 0.9)
            MX.stat("rebufos", 1)
        end
    end

    -- dibujos: rayas de viento del REBUFO y orillas arcoiris del ULTRA TURBO
    V.efBase = MX.dibujarEfectos
    MX.dibujarEfectos = function(P, tema, j)
        V.efBase(P, tema, j)
        local c4 = COL_CARGA[4]
        c4[1], c4[2], c4[3] = arcoiris(G.reloj * 3)
        local rb = j.rebufo or 0
        if rb > 0.15 then
            local a = math.min(1, rb / 1.3)
            lg.setColor(1, 1, 1, 0.8 * a)
            for k = 1, 16 do
                local x = 2 + (k * 41.7) % 58
                if k % 2 == 0 then x = W - x end
                local y = HOR - 10 + (k * 23.3 + G.reloj * 420) % (H - HOR + 10)
                rect(x, y, 1, 10 + a * 10)
            end
        end
        if (V.ultraT or 0) > 0 then
            local a = V.ultraT / 0.7
            lg.setColor(c4[1], c4[2], c4[3], 0.7 * a)
            rect(0, 0, W, 3); rect(0, H - 3, W, 3); rect(0, 3, 3, H - 6); rect(W - 3, 3, 3, H - 6)
        end
    end
    V.hudBase = MX.hud
    MX.hud = function(P, j)
        V.hudBase(P, j)
        -- tiempo que le queda al TURBO DORADO (barrita dorada en la casilla del objeto)
        if (j.doradoT or 0) > 0 then
            lg.setColor(0, 0, 0, 0.6); rect(5, 25, 24, 3)
            color(C.oro); rect(5, 26, 24 * j.doradoT / V.DORADO_T, 1)
        end
        -- la barra del derrape se llena de arcoiris hasta el ULTRA TURBO
        if j.derrape ~= 0 and j.carga > 2.6 then
            local c4 = COL_CARGA[4]
            lg.setColor(c4[1], c4[2], c4[3], 1)
            rect(W - 46, H - 18, 42 * math.min(1, (j.carga - 2.6) / 1.0), 4)
            if j.carga >= 3.6 then textoBorde("ULTRA!", W - 47, H - 28, 1, c4) end
        end
    end

    -- logros nuevos
    MX.LOGROS[#MX.LOGROS + 1] = {id = "ultra", nombre = "ULTRA TURBO", txt = "DERRAPA HASTA EL ARCOIRIS", premio = 30, ok = function() return save.stats.ultra >= 1 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "rebufos", nombre = "CAZA REBUFOS", txt = "HAZ 10 REBUFOS", premio = 30, ok = function() return save.stats.rebufos >= 10 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "dorado", nombre = "TODO DE ORO", txt = "USA EL TURBO DORADO", premio = 20, ok = function() return save.stats.dorados >= 1 end}
    -- guardado viejo: los contadores nuevos empiezan en 0
    V.validarBase = MX.validarGuardado
    MX.validarGuardado = function()
        V.validarBase()
        for _, k in ipairs({"ultra", "rebufos", "dorados"}) do save.stats[k] = entero(save.stats[k], 0, 0, 99999999) end
    end
end

-- ===================================================================== (3.0) ACTUALIZACION 3.0 DOOMSDAY
-- DOOMSDAY "CARRERA DEL FIN DEL MUNDO": a veces, en plena carrera, el cielo se pone rojo, suena la sirena y
-- empiezan a caer METEORITOS que dejan CRATERES en la pista. Si aguantas la cuenta (o llegas a la meta)
-- SOBREVIVES: muchisimas monedas y la pintura exclusiva DOOMSDAY.
-- Tambien: objeto nuevo METEORITO, HORA DORADA (monedas x2), 3 pinturas nuevas, 5 logros nuevos y menos basura en los menus.
-- Todo vive en MX.V3 (asi no se pasa del limite de variables locales de Lua).
MX.V3 = {}
do
    local V = MX.V3
    V.DUR = 50                 -- segundos que dura el DOOMSDAY
    V.MAX_MET = 16             -- meteoritos + crateres a la vez (tope)
    V.PREMIO = 300             -- monedas por sobrevivir (+200 si vas primero)

    -- ------------------------------------------------ pinturas nuevas (3 en la tienda y 1 que solo se gana)
    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "MENTA", precio = 90, x = {0.45, 1, 0.75}, X = {0.15, 0.55, 0.4}}
    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "CEREZA", precio = 100, x = {0.95, 0.12, 0.35}, X = {0.5, 0.03, 0.15}}
    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "VOLCAN", precio = 130, x = {0.3, 0.27, 0.27}, X = {1, 0.4, 0.05}}
    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "DOOMSDAY", precio = 0, doom = true, x = {0.45, 0.05, 0.06}, X = {1, 0.55, 0.05}}
    V.PIN_DOOM = #MX.PINTURAS
    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "REY AZUL", precio = 0, doomsita = 6, x = {0.14, 0.3, 0.8}, X = {1, 0.8, 0.2}}
    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "CRISTAL DOOMSITA", precio = 0, doomsita = 4, x = {0.85, 0.1, 0.3}, X = {0.55, 0.12, 0.75}}

    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "LADRILLO", precio = 140, x = {0.8, 0.34, 0.24}, X = {0.42, 0.14, 0.1}}   -- (4.0)
    MX.PINTURAS[#MX.PINTURAS + 1] = {nombre = "PLANETARIA", precio = 0, forja = true, x = {0.45, 0.2, 0.85}, X = {1, 0.45, 0.1}}   -- (4.0)

    -- ------------------------------------------------ objeto nuevo: METEORITO (cae sobre el de adelante)
    MAPAS_ICONO.meteorito = {
        "o..........", ".yo........", "..oyo......", "...oyNNN...", "....NnnnN..",
        "...NnnSnnN.", "...NnSnnnN.", "...NnnnnnN.", "....NnnnN..", ".....NNN...",
    }
    ORDEN_ICONOS[#ORDEN_ICONOS + 1] = "meteorito"
    NOMBRE_OBJ.meteorito = "METEORITO"
    MX.DESC_OBJ.meteorito = {"CAE DEL CIELO SOBRE", "EL DE ADELANTE"}
    PESOS[3][#PESOS[3] + 1] = {"meteorito", 2}
    PESOS[4][#PESOS[4] + 1] = {"meteorito", 2}
    PESOS[5][#PESOS[5] + 1] = {"meteorito", 2}
    -- un meteorito en el mundo: cae en "caida" segundos y deja un crater
    function V.meteoro(dist, x, caida, dueno)
        G.objs[#G.objs + 1] = {tipo = "meteoro", dist = dist, x = clamp(x, -0.85, 0.85), z = 0, vida = 99, t = caida, caida = caida, dueno = dueno, esc = 1.5}
    end
    MX.USAR_NUEVO.meteorito = function(r)
        local meta, md = nil, 9000
        for _, q in ipairs(G.corredores) do
            local d = q.dist - r.dist
            if q ~= r and not q.fueraPos and d > 200 and d < md then meta, md = q, d end
        end
        if meta then V.meteoro(meta.dist + math.max(meta.v, 2000) * 1.0 + 150, meta.x, 1.0, r)
        else V.meteoro(r.dist + 4000, r.x, 1.0, r) end
        sonar("plasma", r)
        if r.humano then aviso("METEORITO!", C.naranja, 0.9) end
    end
    -- los rivales lo usan cuando lo traen un ratito
    V.iaBase = cerebroIA
    cerebroIA = function(r, dt, P)
        if r.obj == "meteorito" and r.ruleta <= 0 and (r.tObj or 0) > 4 and rnd() < dt * 0.6 then usarObjeto(r) end
        return V.iaBase(r, dt, P)
    end

    -- ------------------------------------------------ meteoritos y crateres en la pista
    MX.MOVER_OBJ.meteoro = function(o, dt)
        o.t = o.t - dt
        if o.t > 0 then return end
        -- IMPACTO: tumba a los que esten justo ahi y deja un crater
        o.tipo, o.t, o.vida, o.chispa = "crater", 0, 11, true
        o.golpeados = {}
        for _, q in ipairs(G.corredores) do
            if not q.fueraPos and math.abs(q.dist - o.dist) < 420 and math.abs(q.x - o.x) < 0.32 then
                o.golpeados[q] = true
                if golpear(q, "giro") then
                    if q.humano then aviso("METEORITO!", C.rojo, 0.8) end
                    if o.dueno and o.dueno.humano and q ~= o.dueno then MX.stat("meteoritos", 1) end
                end
            end
        end
        local j = G.jugador
        if j and math.abs(j.dist - o.dist) < 3500 then G.temblor = math.max(G.temblor, 0.3); sonar("boom") end
    end
    MX.MOVER_OBJ.crater = function(o, dt) o.t = o.t + dt end
    MX.CHOQUE_OBJ.meteoro = function() end   -- en el aire no choca
    MX.CHOQUE_OBJ.crater = function(o)
        for _, q in ipairs(G.corredores) do
            if not o.golpeados[q] and not q.fueraPos and math.abs(q.dist - o.dist) < 230 and math.abs(q.x - o.x) < 0.2 then
                o.golpeados[q] = true
                if golpear(q, "giro") and q.humano then aviso("CRATER!", C.naranja, 0.8) end
            end
        end
    end
    MX.DIBUJO_OBJ.meteoro = function(o, sx, sy, ss, s, alfa)
        local k = clamp(o.t / o.caida, 0, 1)   -- 1 = muy alto, 0 = ya llego
        if sy <= s.clip then
            -- aviso en el piso: sombra que crece y aro rojo que parpadea
            lg.setColor(0, 0, 0, (0.15 + 0.35 * (1 - k)) * alfa); dspr(S.sombra, sx, sy, 0, ss * (0.4 + 0.6 * (1 - k)), ss * 0.7, 12, 3)
            if math.floor(G.reloj * 10) % 2 == 0 then
                lg.setColor(1, 0.2, 0.1, 0.9 * alfa); dspr(S.aro, sx, sy - ss, 0, ss * 2.6, ss * 0.9, 4.5, 4.5)
            end
        end
        local alto = k * 95 * ss
        local mx, my = sx + k * 40 * ss, sy - alto - 4 * ss
        if my > s.clip then return end
        -- cola de fuego y la roca
        for c = 3, 1, -1 do
            lg.setColor(1, 0.35 + c * 0.12, 0.05, 0.35 * alfa)
            dspr(S.brillo, mx + c * 5 * ss, my - c * 9 * ss, 0, ss * (1.3 - c * 0.25), ss * (1.3 - c * 0.25), 8, 8)
        end
        lg.setColor(1, 0.55, 0.15, 0.9 * alfa); dspr(S.brillo, mx, my, 0, ss * 1.5, ss * 1.5, 8, 8)
        lg.setColor(0.35, 0.18, 0.12, alfa); dspr(S.disco, mx, my, 0, ss * 0.5, ss * 0.5, 8, 8)
        lg.setColor(1, 0.85, 0.4, alfa); dspr(S.disco, mx - ss, my - ss, 0, ss * 0.18, ss * 0.18, 8, 8)
    end
    MX.DIBUJO_OBJ.crater = function(o, sx, sy, ss, s, alfa)
        if sy > s.clip then return end
        local fin = math.min(1, o.vida / 2)   -- se borra al final
        local a = alfa * fin
        lg.setColor(0.12, 0.07, 0.05, 0.9 * a); dspr(S.disco, sx, sy, 0, ss * 2.2, ss * 0.62, 8, 8)
        lg.setColor(0.03, 0.02, 0.02, 0.9 * a); dspr(S.disco, sx, sy, 0, ss * 1.4, ss * 0.36, 8, 8)
        local brasa = 0.5 + 0.3 * math.sin(G.reloj * 6 + o.x * 9)
        lg.setColor(1, 0.4, 0.05, brasa * a); dspr(S.aro, sx, sy, 0, ss * 3.6, ss * 1.0, 4.5, 4.5)
        if o.t < 0.35 then   -- destello del impacto
            local e = o.t / 0.35
            lg.setColor(1, 0.7, 0.2, (1 - e) * alfa); dspr(S.brillo, sx, sy - 6 * ss, 0, ss * (2 + 4 * e), ss * (1.5 + 3 * e), 8, 8)
        end
        if o.chispa then   -- piedritas (particulas con tope: se reusan siempre los mismos 90 lugares)
            o.chispa = nil
            for c = 1, 12 do
                local an = c / 12 * 6.28
                MX.particula(sx, sy - 3 * ss, math.cos(an) * 70, math.sin(an) * 35 - 45, 0.6, 1, 0.45 + (c % 3) * 0.15, 0.1, 1.8, 140)
            end
        end
    end

    -- ------------------------------------------------ sonido nuevo: la SIRENA
    V.sonBase = MX.sonidosNuevos
    MX.sonidosNuevos = function()
        V.sonBase()
        local sin, pi2 = math.sin, 2 * math.pi
        SFX.sirena = generar(1.6, function(t, p)
            local f = (math.floor(p * 4) % 2 == 0) and 660 or 880
            return sin(pi2 * f * t) * 0.7 + cuadrada(f, t) * 0.3
        end, 0.2)
    end

    -- ------------------------------------------------ cada carrera: se decide si habra DOOMSDAY u HORA DORADA
    V.sinDoom = 0
    V.prepBase = MX.prepararCarrera
    MX.prepararCarrera = function(P)
        V.prepBase(P)
        V.doom, V.doomEn, V.dorada, V.doradaAviso, V.banner = nil, nil, nil, nil, nil
        V.ganado, V.pinNueva, V.premioDoom = nil, nil, nil
        V.reyGanado, V.premioRey = nil, nil
        V.cine, V.bannerRey, V.doomsitasCarrera = nil, nil, nil
        V.rumor = 0
        local m = G.modo
        local puede = m == "libre" or m == "gp" or m == "elim" or m == "monedas"
        if not puede then V.forzar = nil; return end
        local prob = math.min(0.35, 0.07 + 0.03 * V.sinDoom)
        if (save.doomsday or 0) == 0 and V.sinDoom >= 3 then prob = 1 end   -- el primero llega pronto
        if V.forzar or rnd() < prob then
            V.forzar = nil
            V.sinDoom = 0
            V.doomEn = V.forzarEn or (8 + rnd() * 10)   -- segundos de carrera antes de que empiece
        else
            V.sinDoom = V.sinDoom + 1
            if rnd() < 0.15 then V.dorada = true end   -- HORA DORADA: las monedas valen doble
        end
    end

    function V.empezar()
        V.doom = {t = V.DUR, cada = 0.6, sirena = false}
        V.doomEn = nil
        V.banner = nil
        V.empezarCine("inicio", 5)   -- (4.0) antes 4.6
        G.temblor = math.max(G.temblor, 0.6)
        sonar("sirena")
    end
    -- seguir = true: sobreviviste a la cuenta, pero el DOOMSDAY sigue porque baja EL REY DEL FIN
    function V.ganar(seguir)
        local j = G.jugador
        if not seguir then V.doom = nil end
        V.ganado = true
        local premio = V.PREMIO + ((j and j.pos == 1) and 200 or 0)
        V.premioDoom = premio
        save.doomsday = math.min(9999, (save.doomsday or 0) + 1)
        save.monedas = math.min(999999, save.monedas + premio)
        MX.stat("monedasTot", premio)
        if not save.pinturas[V.PIN_DOOM] then save.pinturas[V.PIN_DOOM] = true; V.pinNueva = true end
        V.darDoomsitas(2)
        V.banner = {tipo = "ganaste", t = 4}
        sonar("meta")
        MX.revisarLogros()
        guardar()
    end

    V.actBase = actualizarCarrera
    actualizarCarrera = function(dt)
        local c = V.cine
        if c then
            c.t = c.t - dt
            G.temblor = math.max(G.temblor, 0.15)
            if c.t <= 0 then
                V.cine = nil
                if c.tipo == "fin" then V.banner = V.bannerRey; V.bannerRey = nil; sonar("meta") end
            end
            return   -- la carrera espera a que termine la escena
        end
        V.actBase(dt)
        if G.cuenta > 0 then return end
        local j = G.jugador
        if V.banner then V.banner.t = V.banner.t - dt; if V.banner.t <= 0 then V.banner = nil end end
        if V.dorada and not V.doradaAviso then V.doradaAviso = true; aviso("HORA DORADA! MONEDAS X2", C.oro, 2.2) end
        if V.doomEn and not V.doom and G.t >= V.doomEn and not j.fin and not j.fueraPos then V.empezar() end
        local d = V.doom
        if not d then return end
        -- se acabo la carrera mientras habia DOOMSDAY
        if j.fueraPos then V.doom = nil; return end   -- te eliminaron: se pierde como siempre
        -- llegaste a la meta (o se acabo la carrera y sigues vivo): si ya estaba EL REY DEL FIN, lo derrotaste
        if j.fin or G.finT then if d.rey then V.ganarRey() else V.ganar() end; return end
        if G.estado ~= "carrera" then return end
        local r = d.rey
        if r then
            r.t = r.t + dt
            r.y = math.min(52, r.y + 30 * dt)
            r.tiro = math.max(0, r.tiro - dt)
            if r.total then r.vida = math.max(0, math.min(1, (r.total - j.dist) / math.max(1, r.total - r.dist0)))
            else
                r.vida = math.max(0, 1 - r.t / V.REY_SIN_VUELTAS)
                if r.vida <= 0 then V.ganarRey(); return end
            end
        else
            d.t = d.t - dt
            local ultima = G.vueltasCarrera ~= math.huge and j.vueltas >= G.vueltasCarrera - 1 and d.t < V.DUR - 4
            if d.t <= 0 or ultima then V.llegaRey(d.t > 0); return end
        end
        if d.t <= 10 and not d.sirena then d.sirena = true; sonar("sirena") end
        -- la tierra tiembla un poquito cada ratito
        V.rumor = V.rumor - dt
        if V.rumor <= 0 then V.rumor = 3 + rnd() * 2; G.temblor = math.max(G.temblor, 0.25) end
        -- lluvia de meteoritos (cada vez mas seguido)
        d.cada = d.cada - dt
        if d.cada <= 0 then
            local avance = 1 - d.t / V.DUR
            d.cada = 1.15 - 0.6 * avance + rnd() * 0.3
            local n = 0
            for _, o in ipairs(G.objs) do if o.tipo == "meteoro" or o.tipo == "crater" then n = n + 1 end end
            if n < V.MAX_MET then
                local caida = 1.5
                local adelante = math.max(j.v, 1500) * caida * (0.8 + rnd() * 0.4) + 400 + rnd() * 900
                local x = rnd() < 0.5 and (j.x + (rnd() - 0.5) * 0.5) or ((rnd() - 0.5) * 1.6)
                V.meteoro(j.dist + adelante, x, caida)
                -- a veces cae otro sobre algun rival
                if rnd() < 0.35 then
                    local q = G.corredores[rnd(#G.corredores)]
                    if q and q ~= j and not q.fueraPos then V.meteoro(q.dist + math.max(q.v, 1500) * caida, q.x, caida) end
                end
            end
        end
    end

    -- ------------------------------------------------ EL REY DEL FIN (villano original): robot rey gigante, JEFE FINAL
    -- Baja al acabarse la cuenta (o al empezar la ultima vuelta, si llega antes). Vuela sobre la pista lanzando
    -- meteoritos; queda DERROTADO si llegas a la meta (en modos sin vueltas: si aguantas hasta vaciar su barra).
    V.PREMIO_REY = 500
    V.REY_SIN_VUELTAS = 25      -- segundos que aguanta su barra en ELIMINACION / CAZA MONEDAS
    function V.llegaRey(adelanto)
        local j, P = G.jugador, G.pista
        V.ganar(true)
        local d = V.doom
        d.t = 0; d.sirena = true
        local total = (G.vueltasCarrera ~= math.huge) and (G.vueltasCarrera * P.largo) or nil
        d.rey = {y = -40, vida = 1, total = total, dist0 = j.dist, t = 0, tiro = 0}
        V.banner.t = 3
        V.empezarCine("llega", 2.8)
        if adelanto then aviso("EL REY DEL FIN SE ADELANTO!", C.rojo, 2.2) end
        G.temblor = math.max(G.temblor, 0.8)
        sonar("sirena")
    end
    function V.ganarRey()
        V.doom = nil
        V.reyGanado = true
        local premio = V.PREMIO_REY
        V.premioRey = premio
        save.reyes = math.min(9999, (save.reyes or 0) + 1)
        save.monedas = math.min(999999, save.monedas + premio)
        MX.stat("monedasTot", premio)
        V.darDoomsitas(5)
        V.bannerRey = {tipo = "rey", t = 4.5}   -- sale despues de la escena final
        V.empezarCine("fin", 4.2)
        sonar("meta")
        MX.revisarLogros()
        guardar()
    end
    V.meteoroBase = V.meteoro
    V.meteoro = function(...)
        if V.doom and V.doom.rey then V.doom.rey.tiro = 0.35 end   -- el rey levanta los brazos al lanzar
        return V.meteoroBase(...)
    end
    -- dibujo del REY DEL FIN con figuras simples: armadura AZUL con detalles de metal, corona dorada de picos y ojos rojos
    V.R_METAL, V.R_METALC, V.R_NEGRO = {0.14, 0.3, 0.8}, {0.42, 0.64, 1}, {0.04, 0.07, 0.18}
    V.R_GRIS = {0.72, 0.75, 0.82}
    V.R_ORO, V.R_OJO = {1, 0.8, 0.2}, {1, 0.12, 0.08}
    V.R_PICOS = {4, 5, 7, 5, 4}
    function V.rcol(c, a) lg.setColor(c[1], c[2], c[3], a) end
    function V.rdisco(x, y, r) dspr(S.disco, x, y, 0, r / 8, r / 8, 8, 8) end
    function V.dibRey(cx, cy, u, a, brazos)
        local col, disco = V.rcol, V.rdisco
        local fl = 2 + math.sin(G.reloj * 30) * 0.6
        -- fuego de los propulsores
        lg.setColor(1, 0.5, 0.1, 0.9 * a); disco(cx - 5 * u, cy + 17 * u, fl * u); disco(cx + 5 * u, cy + 17 * u, fl * u)
        lg.setColor(1, 0.95, 0.4, a); disco(cx - 5 * u, cy + 16 * u, fl * 0.5 * u); disco(cx + 5 * u, cy + 16 * u, fl * 0.5 * u)
        -- sombra (borde)
        col(V.R_NEGRO, a)
        rect(cx - 13 * u, cy - 1 * u, 26 * u, 16 * u); rect(cx - 10 * u, cy - 15 * u, 20 * u, 14 * u)
        rect(cx - 7 * u, cy + 14 * u, 4 * u, 3 * u); rect(cx + 3 * u, cy + 14 * u, 4 * u, 3 * u)
        -- cuerpo y hombros
        col(V.R_METAL, a); rect(cx - 12 * u, cy, 24 * u, 14 * u)
        col(V.R_GRIS, a); rect(cx - 15 * u, cy - 2 * u, 30 * u, 4 * u); rect(cx - 12 * u, cy + 10 * u, 24 * u, 2 * u)   -- hombreras y cinturon de metal
        -- brazos (arriba cuando lanza un meteorito)
        local by = brazos and -9 or 2
        local bo = brazos and by or (by + 7)
        col(V.R_METAL, a); rect(cx - 17 * u, cy + by * u, 4 * u, 9 * u); rect(cx + 13 * u, cy + by * u, 4 * u, 9 * u)
        col(V.R_ORO, a); rect(cx - 17 * u, cy + bo * u, 4 * u, 2 * u); rect(cx + 13 * u, cy + bo * u, 4 * u, 2 * u)
        -- emblema del pecho
        col(V.R_ORO, a); disco(cx, cy + 6 * u, 3.5 * u)
        col(V.R_OJO, a); disco(cx, cy + 6 * u, 1.6 * u)
        -- cabeza
        col(V.R_METAL, a); rect(cx - 9 * u, cy - 14 * u, 18 * u, 12 * u)
        col(V.R_METALC, a); rect(cx - 8 * u, cy - 13 * u, 16 * u, 2 * u)
        col(V.R_NEGRO, a); rect(cx - 7 * u, cy - 10 * u, 5 * u, 3 * u); rect(cx + 2 * u, cy - 10 * u, 5 * u, 3 * u); rect(cx - 4 * u, cy - 5 * u, 8 * u, 1 * u)
        -- ojos rojos que brillan
        local br = 0.35 + 0.2 * math.sin(G.reloj * 7)
        lg.setColor(1, 0.1, 0.05, br * a); disco(cx - 4.5 * u, cy - 8.5 * u, 3.2 * u); disco(cx + 4.5 * u, cy - 8.5 * u, 3.2 * u)
        col(V.R_OJO, a); rect(cx - 6 * u, cy - 9 * u, 3 * u, 1.5 * u); rect(cx + 3 * u, cy - 9 * u, 3 * u, 1.5 * u)
        -- corona dorada de picos
        col(V.R_ORO, a); rect(cx - 10 * u, cy - 18 * u, 20 * u, 4 * u)
        for k = 0, 4 do local h = V.R_PICOS[k + 1]; rect(cx - 10 * u + k * 4.25 * u, cy - (18 + h) * u, 3 * u, h * u) end
        lg.setColor(1, 1, 1, a)
        for k = 0, 4 do rect(cx - 9.5 * u + k * 4.25 * u, cy - (18 + V.R_PICOS[k + 1]) * u, u, u) end
        col(V.R_OJO, a); disco(cx, cy - 16 * u, 1.3 * u)
    end

    -- ------------------------------------------------ DOOMSITA: cristal rojo y morado (dinero exclusivo del DOOMSDAY)
    function V.darDoomsitas(n)
        save.doomsitas = math.min(999, (save.doomsitas or 0) + n)
        V.doomsitasCarrera = (V.doomsitasCarrera or 0) + n
    end
    -- algunos meteoritos dejan un cristal junto al crater: pasa encima para recogerlo
    V.metMover = MX.MOVER_OBJ.meteoro
    MX.MOVER_OBJ.meteoro = function(o, dt)
        V.metMover(o, dt)
        if o.tipo == "crater" and V.doom and rnd() < 0.4 then
            local x = o.x + ((o.x > 0) and -0.32 or 0.32)
            G.objs[#G.objs + 1] = {tipo = "doomsita", dist = o.dist + 200, x = clamp(x, -0.8, 0.8), z = 0, vida = 14, t = 0}
        end
    end
    MX.MOVER_OBJ.doomsita = function(o, dt) o.t = o.t + dt end
    MX.CHOQUE_OBJ.doomsita = function(o)
        local j = G.jugador
        if j and not j.fueraPos and math.abs(j.dist - o.dist) < 200 and math.abs(j.x - o.x) < 0.2 then
            o.vida = 0
            V.darDoomsitas(1)
            sonar("moneda")
            V.msgDoomsitaT = G.reloj + 1.2   -- letrero chiquito (no tapa los avisos grandes)
        end
    end
    MX.DIBUJO_OBJ.doomsita = function(o, sx, sy, ss, s, alfa)
        if sy > s.clip then return end
        local y = sy - (7 + math.sin(o.t * 4) * 1.5) * ss
        lg.setColor(1, 0.2, 0.5, (0.35 + 0.2 * math.sin(o.t * 8)) * alfa); dspr(S.brillo, sx, y, 0, ss * 1.2, ss * 1.2, 8, 8)
        lg.setColor(0, 0, 0, 0.3 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.35, ss * 0.5, 12, 3)
        lg.setColor(0.55, 0.12, 0.75, alfa); rect(sx - 3 * ss, y - 2 * ss, 6 * ss, 4 * ss)
        lg.setColor(0.85, 0.1, 0.25, alfa); rect(sx - 2 * ss, y - 4 * ss, 4 * ss, 8 * ss)
        lg.setColor(0.6, 0.1, 0.55, alfa); rect(sx - 1 * ss, y - 6 * ss, 2 * ss, 12 * ss)
        lg.setColor(1, 0.75, 0.85, alfa); rect(sx - 1 * ss, y - 4 * ss, 1 * ss, 3 * ss)
    end

    -- ------------------------------------------------ ESCENAS DE CINE: barras negras, el REY DEL FIN habla y la camara tiembla
    -- (mientras dura la escena la carrera se queda quieta, como en una pelicula)
    function V.empezarCine(tipo, dur)
        V.cine = {tipo = tipo, t = dur, dur = dur}
    end
    function V.dibCine(c)
        local paso = c.dur - c.t
        local entra = math.min(1, paso * 3, c.t * 3)
        local bh = math.floor(28 * entra)
        if c.tipo == "inicio" then
            -- lg.setColor(0.08, 0, 0.03, 0.55 * entra); rect(0, 0, W, H)   (antes)
            -- V.dibRey(W / 2 + ((math.floor(G.reloj * 20) % 3) - 1), 78, 1.6, entra, math.floor(G.reloj * 2) % 2 == 0)   (antes)
            MX.V4.EV.dibujarChoque(paso, 0, 0, W, H, 1); lg.setColor(1, 1, 1)   -- (4.0) DOOMSDAY 2: chocan dos planetas
            if paso > 2.3 then
                if MX.LG then MX.LG.ganar("choque") end
                V.dibRey(W / 2 + ((math.floor(G.reloj * 20) % 3) - 1), 78, 1.6, math.min(1, (paso - 2.2) * 3), true)
            end
            if paso > 2.2 then
                if math.floor(G.reloj * 6) % 2 == 0 then centro("DOOMSDAY", 120, 2.2, C.rojo, entra) else centro("DOOMSDAY", 120, 2.2, C.amarillo, entra) end
            end
        elseif c.tipo == "llega" then
            local r = V.doom and V.doom.rey
            V.dibRey(W / 2, 40 + paso * 12, 1.1, entra, true)
        elseif c.tipo == "fin" then
            local y = 50 + paso * paso * 14
            if math.floor(G.reloj * 12) % 2 == 0 then V.dibRey(W / 2 + ((math.floor(G.reloj * 24) % 3) - 1) * 2, y, 1, math.min(1, c.t), false) end
            for k = 1, 3 do
                local a = G.reloj * 9 + k * 2.1
                lg.setColor(1, 0.6, 0.15, 0.7 * math.min(1, c.t)); dspr(S.brillo, W / 2 + math.cos(a) * 14, y + math.sin(a * 1.3) * 10, 0, 1.2, 1.2, 8, 8)
            end
        end
        lg.setColor(0, 0, 0, 1); rect(0, 0, W, bh); rect(0, H - bh, W, bh)
        if entra < 1 then return end
        textoS("EL REY DEL FIN:", 6, H - 25, 0.75, C.oro)
        local habla
        if c.tipo == "inicio" then
            habla = (paso < 2.2) and "SOY EL REY DEL FIN!" or "HA LLEGADO EL DOOMSDAY!"
            centro("CHOCAN DOS PLANETAS", 9, 1, C.rosa)   -- (4.0) antes LLUEVEN METEORITOS
        elseif c.tipo == "llega" then
            habla = "NO LLEGARAS A LA META!"
            centro("JEFE FINAL", 9, 1, C.oro)
        else
            habla = (paso < 2) and "NOOO! VOLVERE..." or "EN OTRO DOOMSDAY!"
            centro("EL REY DEL FIN CAE...", 9, 1, C.verde)
        end
        centro(habla, H - 15, 1.25, C.rojo)
    end

    -- ------------------------------------------------ dibujos: pantalla roja, cuenta y letreros
    V.efBase = MX.dibujarEfectos
    MX.dibujarEfectos = function(P, tema, j)
        V.efBase(P, tema, j)
        if V.doom then
            local a = 0.1 + 0.07 * math.sin(G.reloj * 6)
            if V.doom.t <= 10 then a = a + 0.06 end
            lg.setColor(1, 0.05, 0.02, a); rect(0, 0, W, H)
            lg.setColor(0.9, 0.05, 0.02, 0.45 + 0.25 * math.sin(G.reloj * 8))
            rect(0, 0, W, 3); rect(0, H - 3, W, 3); rect(0, 3, 3, H - 6); rect(W - 3, 3, 3, H - 6)
        elseif V.dorada and not (G.finT and G.finT > 3.5) then
            lg.setColor(1, 0.82, 0.2, 0.3 + 0.15 * math.sin(G.reloj * 3))
            rect(0, 0, W, 2); rect(0, H - 2, W, 2); rect(0, 2, 2, H - 4); rect(W - 2, 2, 2, H - 4)
        end
    end
    V.txtCuenta = {}
    V.hudBase = MX.hud
    MX.hud = function(P, j)
        V.hudBase(P, j)
        if V.cine then V.dibCine(V.cine); return end
        if (V.msgDoomsitaT or 0) > G.reloj then centro("+1 DOOMSITA  TIENES " .. (save.doomsitas or 0), 150, 0.8, C.rosa) end
        local d = V.doom
        if d then
            local parpadeo = math.floor(G.reloj * 4) % 2 == 0
            centro("!! DOOMSDAY !!", 3, 1.2, parpadeo and C.rojo or C.amarillo)
            local r = d.rey
            if r then
                V.dibRey(W / 2 + math.sin(G.reloj * 0.8) * 50, r.y + math.sin(G.reloj * 2.5) * 3, 0.9, 1, r.tiro > 0)
                centro("!! JEFE FINAL !!", 13, 1, parpadeo and C.oro or C.rojo)
                centro("REY DEL FIN", 22, 0.75, C.oro)
                lg.setColor(0, 0, 0, 0.7); rect(W / 2 - 41, 29, 82, 5)
                lg.setColor(1, 0.15, 0.1, 1); rect(W / 2 - 40, 30, math.floor(80 * r.vida + 0.5), 3)
            else
                local n = math.max(0, math.ceil(d.t))
                local s = V.txtCuenta[n]
                if not s then s = "QUEDAN " .. n; V.txtCuenta[n] = s end
                centro(s, 13, 1, n <= 10 and C.rojo or C.blanco)
            end
        elseif V.dorada then
            centro("HORA DORADA X2", 4, 1, C.oro)
        end
        local b = V.banner
        if b and b.tipo == "inicio" then
            -- EL REY DEL FIN aparece grande: HA LLEGADO EL DOOMSDAY
            local a = math.min(1, b.t * 2)
            lg.setColor(0.05, 0, 0.04, 0.65 * a); rect(0, 22, W, 116)
            V.dibRey(W / 2 + ((math.floor(G.reloj * 10) % 5 == 0) and 1 or 0), 60, 1.6, a, math.floor(G.reloj * 2) % 2 == 0)
            centro("HA LLEGADO EL", 96, 1.3, C.blanco, a)
            if math.floor(G.reloj * 6) % 2 == 0 then centro("DOOMSDAY", 107, 2.2, C.rojo, a) else centro("DOOMSDAY", 107, 2.2, C.amarillo, a) end
            centro("EL REY DEL FIN LANZA METEORITOS!", 127, 0.75, C.oro, a)
            -- (antes) if math.floor(G.reloj * 6) % 2 == 0 then centro("!! DOOMSDAY !!", 34, 2.2, C.rojo, a) else centro("!! DOOMSDAY !!", 34, 2.2, C.amarillo, a) end
            -- (antes) centro("LLUEVEN METEORITOS!", 54, 1, C.blanco, a)
            -- (antes) centro("AGUANTA O LLEGA A LA META", 63, 0.85, C.naranja, a)
        elseif b and b.tipo == "rey" then
            local a = math.min(1, b.t * 2)
            lg.setColor(0, 0, 0, 0.6 * a); rect(0, 34, W, 40)
            textoArco("DERROTASTE AL REY DEL FIN", 38, 1.05, G.reloj)
            centro("+" .. (V.premioRey or 0) .. " MONEDAS EXTRA!", 52, 1, C.oro, a)
            centro("REYES DERROTADOS: " .. (save.reyes or 0), 63, 0.75, C.naranja, a)
        elseif b and b.tipo == "ganaste" then
            local a = math.min(1, b.t * 2)
            lg.setColor(0, 0, 0, 0.55 * a); rect(0, 34, W, 38)
            textoArco("SOBREVIVISTE AL DOOMSDAY", 38, 1.1, G.reloj)
            centro("+" .. (V.premioDoom or 0) .. " MONEDAS", 51, 1, C.oro, a)
            -- (antes) centro(V.pinNueva and "PINTURA DOOMSDAY: MIRALA EN EL GARAJE" or ("DOOMSDAY SOBREVIVIDOS: " .. (save.doomsday or 0)), 61, 0.75, C.naranja, a)
            centro(V.pinNueva and "PINTURA DOOMSDAY: MIRALA EN EL GARAJE" or (V.doom and V.doom.rey and "CUIDADO: BAJA EL REY DEL FIN!" or ("DOOMSDAY SOBREVIVIDOS: " .. (save.doomsday or 0))), 61, 0.75, C.naranja, a)
        end
    end

    -- ------------------------------------------------ fin de la carrera: HORA DORADA y avisos del DOOMSDAY
    V.finBase = MX.finCarrera
    MX.finCarrera = function(res)
        V.finBase(res)
        local nov = G.novedades or {}
        G.novedades = nov
        if V.dorada and G.premio and G.premio > 0 then
            local x = G.premio
            save.monedas = math.min(999999, save.monedas + x)
            MX.stat("monedasTot", x)
            G.premio = G.premio + x
            MX.stat("doradas", 1)
            table.insert(nov, 1, "HORA DORADA: MONEDAS X2!")
        end
        if V.ganado then
            if V.pinNueva then table.insert(nov, 1, "NUEVA PINTURA: DOOMSDAY!") end
            table.insert(nov, 1, "SOBREVIVISTE AL DOOMSDAY! +" .. (V.premioDoom or 0))
        end
        if V.reyGanado then table.insert(nov, 1, "DERROTASTE AL REY DEL FIN! +" .. (V.premioRey or 0)) end
        if (V.doomsitasCarrera or 0) > 0 then table.insert(nov, 1, "DOOMSITAS: +" .. V.doomsitasCarrera .. ". GASTALAS EN EL GARAJE") end
        MX.revisarLogros(nov)
    end

    -- ------------------------------------------------ GARAJE: 14 pinturas en 2 filas; la DOOMSDAY no se compra
    -- (antes) MX.menuGaraje: una sola fila de 10 pinturas (ya no cabian)
    function MX.menuGaraje()
        dibujarFondoMenu(0.7)
        titulo("GARAJE")
        moneditas(166, 6, save.monedas)
        local pi = G.garajePil or save.piloto
        local pin = MX.PINTURAS[G.sel]
        local img = MX.spritesKart(pi, G.sel)[MX.kartMenu(G.reloj * 0.7)]
        lg.setColor(1, 1, 1)
        dspr(img, W / 2, 76 + math.sin(G.reloj * 5), 0, 2.2, 2.2, img.w / 2, img.h)
        centro("< " .. PILOTOS[pi].nombre .. " >", 82, 1, PILOTOS[pi].x)
        for k, p in ipairs(MX.PINTURAS) do
            -- local col, fila = (k - 1) % 7, math.floor((k - 1) / 7)   (antes)
            -- local x, y = 14 + col * 26, 92 + fila * 20   (antes)
            -- local col, fila = (k - 1) % 8, math.floor((k - 1) / 8)   -- (3.0) 16 pinturas: 2 filas de 8   (antes)
            -- local x, y = 7 + col * 24, 92 + fila * 20   (antes)
            local col, fila = (k - 1) % 9, math.floor((k - 1) / 9)   -- (4.0) 18 pinturas: 2 filas de 9
            local x, y = 8 + col * 21, 92 + fila * 20
            local sel = k == G.sel
            panel(x, y, 16, 16, sel and C.amarillo or ((p.doom or p.doomsita) and C.rojo or C.oscuro))
            color(p.x or PILOTOS[pi].x); rect(x + 3, y + 3, 10, 10)
            if p.X and (p.doom or p.doomsita) then color(p.X); rect(x + 5, y + 7, 6, 2) end
            if not save.pinturas[k] then
                lg.setColor(0, 0, 0, 0.6); rect(x + 3, y + 3, 10, 10)
                centro("?", y + 5, 0.85, C.gris, 1, x + 8)
            end
            if (save.pintura[pi] or 1) == k then color(C.verde); rect(x + 3, y + 17, 10, 2) end
        end
        centro(pin.nombre, 133, 1.3, pin.doom and C.rojo or C.blanco)
        if save.pinturas[G.sel] then
            centro((save.pintura[pi] or 1) == G.sel and "LA ESTAS USANDO" or "A: USAR ESTA PINTURA", 145, 1, C.verde)
        elseif pin.doomsita then
            centro("EXCLUSIVO: CUESTA " .. pin.doomsita .. " DOOMSITAS", 145, 0.9, (save.doomsitas or 0) >= pin.doomsita and C.rosa or C.rojo)
            centro((save.doomsitas or 0) >= pin.doomsita and "A: COMPRAR" or "JUNTALAS EN EL DOOMSDAY", 155, 0.8, (save.doomsitas or 0) >= pin.doomsita and C.verde or C.gris)
        elseif pin.forja then   -- (4.0)
            centro("SOLO SE FABRICA EN LA FORJA", 145, 0.85, C.naranja)
        elseif pin.doom then
            centro("SOLO SE GANA SOBREVIVIENDO", 145, 0.85, C.naranja)
            centro("AL DOOMSDAY EN UNA CARRERA", 154, 0.85, C.naranja)
        else
            centro("CUESTA " .. pin.precio .. " MONEDAS", 145, 1, save.monedas >= pin.precio and C.amarillo or C.rojo)
            if save.monedas < pin.precio then centro("TE FALTAN " .. (pin.precio - save.monedas) .. ". GANALAS CORRIENDO!", 155, 0.75, C.gris)
            else centro("A: COMPRAR", 155, 0.85, C.verde) end
        end
        if MX.msgGaraje and (MX.msgGarajeT or 0) > G.reloj then centro(MX.msgGaraje, 164, 1, C.cian)
        -- else centro("DOOMSDAY SOBREVIVIDOS: " .. (save.doomsday or 0), 165, 0.75, C.rojo) end   (antes)
        else centro("DOOMSDAY: " .. (save.doomsday or 0) .. "   DOOMSITAS: " .. (save.doomsitas or 0), 165, 0.75, C.rosa) end   -- (3.0)
        centro("ARRIBA Y ABAJO: CAMBIA DE PILOTO", 175, 0.75, C.gris)
        -- botones({{"+", "ELEGIR"}, {"A", "OK"}, {"B", "ATRAS"}}, 186)   (antes)
        MX.V4.BOT_GARAJE = MX.V4.BOT_GARAJE or {{"A", "OK"}, {"X", "FORJA"}, {"B", "ATRAS"}}   -- (4.0)
        botones(MX.V4.BOT_GARAJE, 186)
    end
    V.accionBase = MX.accion
    MX.accion = function(a)
        if G.estado == "garaje" and (a == "aceptar" or a == "start") then
            local pin = MX.PINTURAS[G.sel]
            if pin and pin.doom and not save.pinturas[G.sel] then
                sonar("no"); MX.msgGaraje = "GANALA EN EL DOOMSDAY!"; MX.msgGarajeT = G.reloj + 2.5
                return
            end
            if pin and pin.doomsita and not save.pinturas[G.sel] then   -- se paga con DOOMSITA
                if (save.doomsitas or 0) >= pin.doomsita then
                    save.doomsitas = save.doomsitas - pin.doomsita
                    save.pinturas[G.sel] = true
                    save.pintura[G.garajePil or save.piloto] = G.sel
                    sonar("listo"); MX.msgGaraje = "EXCLUSIVO DOOMSDAY: " .. pin.nombre .. "!"; MX.msgGarajeT = G.reloj + 2.5
                    guardar()
                else
                    sonar("no"); MX.msgGaraje = "TE FALTAN " .. (pin.doomsita - (save.doomsitas or 0)) .. " DOOMSITAS"; MX.msgGarajeT = G.reloj + 2.5
                end
                return
            end
        end
        return V.accionBase(a)
    end

    -- ------------------------------------------------ OBJETOS: el METEORITO dice que es nuevo
    V.objBase = MX.menuObjetos
    MX.menuObjetos = function()
        V.objBase()
        for i, id in ipairs(ORDEN_ICONOS) do
            if id == "meteorito" then
                local col, fila = (i - 1) % 6, math.floor((i - 1) / 6)
                centro("3.0", 24 + fila * 33 + 24, 0.7, C.rojo, 1, 8 + col * 31 + 14.5)
                if G.sel == i then centro("NUEVO EN LA VERSION 3.0!", 170, 0.75, C.rojo) end
            end
        end
    end

    -- ------------------------------------------------ logros nuevos
    MX.LOGROS[#MX.LOGROS + 1] = {id = "doom1", nombre = "FIN DEL MUNDO", txt = "SOBREVIVE AL DOOMSDAY", premio = 100, ok = function() return (save.doomsday or 0) >= 1 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "doom3", nombre = "INDESTRUCTIBLE", txt = "SOBREVIVE 3 DOOMSDAY", premio = 200, ok = function() return (save.doomsday or 0) >= 3 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "meteoros", nombre = "LLUVIA DE ROCAS", txt = "PEGALE A 5 CON METEORITOS", premio = 40, ok = function() return save.stats.meteoritos >= 5 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "dorada", nombre = "HORA DORADA", txt = "TERMINA UNA CARRERA DORADA", premio = 30, ok = function() return save.stats.doradas >= 1 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "reyfin", nombre = "ADIOS AL REY", txt = "DERROTA AL REY DEL FIN", premio = 150, ok = function() return (save.reyes or 0) >= 1 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "pinturas12", nombre = "ARCOIRIS TOTAL", txt = "TEN 12 PINTURAS", premio = 80, ok = function() return cuantasPinturas() >= 12 end}

    -- ------------------------------------------------ guardado viejo: lo nuevo empieza en 0
    V.validarBase = MX.validarGuardado
    MX.validarGuardado = function()
        V.validarBase()
        save.doomsday = entero(save.doomsday, 0, 0, 9999)
        save.reyes = entero(save.reyes, 0, 0, 9999)
        save.doomsitas = entero(save.doomsitas, 0, 0, 999)
        for _, k in ipairs({"meteoritos", "doradas"}) do save.stats[k] = entero(save.stats[k], 0, 0, 99999999) end
    end

    -- ------------------------------------------------ (3.0) optimizado: los botones de abajo ya no hacen tablas nuevas en cada cuadro
    -- (antes) botones(): creaba una tabla "partes" y una tabla por boton en cada cuadro de cada menu
    V.bot = {}
    botones = function(lista, y)
        local partes, total, n = V.bot, 0, #lista
        for i = 1, n do
            local b = lista[i]
            local p = partes[i]
            if not p then p = {}; partes[i] = p end
            local nom = usaTeclado and (TECLA[b[1]] or b[1]) or b[1]
            p[1], p[2], p[3], p[4], p[5] = nom, anchoTxt(nom, 1) + 4, b[2], anchoTxt(b[2], 1), COLBOTON[b[1]] or C.gris
            total = total + p[2] + 3 + p[4] + (i < n and 9 or 0)
        end
        local x = W / 2 - total / 2
        local yy = y + (9 - 7 * punto(1)) / 2
        for i = 1, n do
            local p = partes[i]
            color(p[5]); rect(x, y, p[2], 9)
            lg.setColor(0, 0, 0, 0.3); rect(x, y + 8, p[2], 1)
            texto(p[1], x + 2, yy, 1, C.negro)
            x = x + p[2] + 3
            textoS(p[3], x, yy, 1, C.blanco)
            x = x + p[4] + 9
        end
    end
end

-- ===================================================================== (3.0) MAS COSAS DE LA 3.0
-- RACHA DE VICTORIAS, FOTO FINISH, CONFETI DE CAMPEON, ALERTA DE RIVAL y 3 logros nuevos.
MX.V3B = {}
do
    local B = MX.V3B
    B.CONF = {{1, 0.25, 0.3}, {1, 0.85, 0.2}, {0.3, 0.8, 1}, {0.5, 1, 0.4}, {1, 0.5, 0.9}}

    -- ------------------------------------------------ RACHA DE VICTORIAS y FOTO FINISH (al terminar la carrera)
    B.finBase = MX.finCarrera
    MX.finCarrera = function(res)
        B.finBase(res)
        local nov = G.novedades or {}
        G.novedades = nov
        local j = G.jugador
        local m = G.modo
        if (m == "libre" or m == "gp" or m == "elim" or m == "monedas") and #res > 1 then
            if G.lugarJugador == 1 then
                save.racha = (save.racha or 0) + 1
                save.rachaMax = math.max(save.rachaMax or 0, save.racha)
                if save.racha >= 2 then
                    local extra = math.min(50, 10 * (save.racha - 1))
                    save.monedas = math.min(999999, save.monedas + extra)
                    MX.stat("monedasTot", extra)
                    G.premio = (G.premio or 0) + extra
                    table.insert(nov, 1, "RACHA DE " .. save.racha .. " VICTORIAS! +" .. extra)
                end
            else
                if (save.racha or 0) >= 2 then table.insert(nov, "SE ACABO TU RACHA DE " .. save.racha) end
                save.racha = 0
            end
        end
        -- FOTO FINISH: llegaste casi pegado a otro kart
        if j and j.fin and G.modo ~= "elim" and G.modo ~= "monedas" then
            local tj
            for _, e in ipairs(res) do if e.r == j then tj = e.t end end
            if tj then
                for _, e in ipairs(res) do
                    if e.r ~= j and e.r.fin and math.abs(e.t - tj) < 0.25 then
                        save.monedas = math.min(999999, save.monedas + 15)
                        G.premio = (G.premio or 0) + 15
                        save.stats.fotofinish = (save.stats.fotofinish or 0) + 1
                        table.insert(nov, 1, "FOTO FINISH! +15")
                        break
                    end
                end
            end
        end
        MX.revisarLogros(nov)
    end

    -- ------------------------------------------------ CONFETI DE CAMPEON (llegar primero a la meta)
    B.actBase = actualizarCarrera
    actualizarCarrera = function(dt)
        B.actBase(dt)
        local j = G.jugador
        if not j then return end
        if MX.V3.cine then return end   -- en la escena de cine todo espera
        if j.fin and j.pos == 1 and not B.confetiHecho and G.estado == "carrera" then
            B.confetiHecho = true; B.confetiT = 2.5
        end
        if (B.confetiT or 0) > 0 then
            B.confetiT = B.confetiT - dt
            B.cada = (B.cada or 0) - dt
            if B.cada <= 0 then
                B.cada = 0.03   -- unos 3 papelitos cada 3 centesimas (las particulas tienen tope de 90)
                for k = 1, 3 do
                    local c = B.CONF[rnd(#B.CONF)]
                    MX.particula(rnd() * W, -3, (rnd() - 0.5) * 40, 25 + rnd() * 35, 2.2, c[1], c[2], c[3], 1.6, 18)
                end
            end
        end
    end
    B.prepBase = MX.prepararCarrera
    MX.prepararCarrera = function(P)
        B.prepBase(P)
        B.confetiHecho, B.confetiT = nil, 0
    end

    -- ------------------------------------------------ ALERTA DE RIVAL: un "!" te avisa si alguien viene pegadito atras
    B.hudBase = MX.hud
    MX.hud = function(P, j)
        B.hudBase(P, j)
        if not j or j.fin or G.cuenta > 0 or (MX.V3.cine) then return end
        local cerca, gap = nil, 650
        for _, q in ipairs(G.corredores) do
            if q ~= j and not q.fueraPos and not q.fin then
                local d = j.dist - q.dist
                if d > 0 and d < gap then cerca, gap = q, d end
            end
        end
        if cerca then
            local x = clamp(W / 2 + (cerca.x - j.x) * 70, 30, W - 30)
            local y = H - 12
            lg.setColor(0, 0, 0, 0.6); rect(x - 5, y - 9, 10, 10)
            if math.floor(G.reloj * 6) % 2 == 0 then lg.setColor(1, 0.25, 0.15, 1) else lg.setColor(1, 0.75, 0.1, 1) end
            rect(x - 4, y - 8, 8, 8)
            centro("!", y - 7, 1, C.blanco, 1, x + 0.5)
        end
    end

    -- ------------------------------------------------ logros nuevos y guardado
    MX.LOGROS[#MX.LOGROS + 1] = {id = "racha3", nombre = "IMPARABLE", txt = "GANA 3 CARRERAS SEGUIDAS", premio = 50, ok = function() return (save.rachaMax or 0) >= 3 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "racha5", nombre = "LEYENDA DE LA RACHA", txt = "GANA 5 CARRERAS SEGUIDAS", premio = 100, ok = function() return (save.rachaMax or 0) >= 5 end}
    MX.LOGROS[#MX.LOGROS + 1] = {id = "foto", nombre = "POR UN PELO", txt = "GANA O PIERDE EN FOTO FINISH", premio = 30, ok = function() return (save.stats.fotofinish or 0) >= 1 end}
    B.validarBase = MX.validarGuardado
    MX.validarGuardado = function()
        B.validarBase()
        save.racha = entero(save.racha, 0, 0, 9999)
        save.rachaMax = entero(save.rachaMax, 0, 0, 9999)
        save.stats.fotofinish = entero(save.stats.fotofinish, 0, 0, 99999999)
    end
end

-- ------------------------------------------------------------------ LOVE
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
    crearFuente()
    cargarSprites()
    crearFondo()
    AT.cerrar()   -- MaximotOS (optimizado): todos los dibujos quedan en una sola imagen (atlas)
    -- for i, def in ipairs(PISTAS_DEF) do PISTAS[i] = construirPista(def, i) end
    -- MaximotOS: cada pista se arma la primera vez que se usa (asi el juego abre mas rapido y gasta menos memoria)
    setmetatable(PISTAS, {__index = function(t, i)
        local def = PISTAS_DEF[i]
        if not def then return nil end
        -- se guardan pocas pistas armadas a la vez (la consola tiene poca memoria); las demas se vuelven a armar si hacen falta
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        if n >= 4 then
            for k in pairs(t) do
                if k ~= G.pistaIdx and k ~= fondo.pista then rawset(t, k, nil) end
            end
        end
        local P = construirPista(def, i)
        rawset(t, i, P)
        return P
    end})
    cargarSonidos()
    MX.sonidosNuevos()   -- MaximotOS (contenido nuevo)
    cargarGuardado()
    if not pilotoAbierto(save.piloto) then save.piloto = 1 end   -- MaximotOS: por si el guardado trae un piloto cerrado
    G.dif, G.piloto = 2, save.piloto
    love.resize(lg.getDimensions())
    tocarMusica(3, -2)
end

-- MaximotOS (arreglo): si sales con SELECT + START en EXPLORAR, tus monedas se guardan igual
function love.quit()
    if G.estado == "carrera" or G.estado == "pausa" then pcall(MX.salirExplorar) end
    return false
end

function love.resize(w, h)
    local s = math.min(w / W, h / H)
    -- escala = (s >= 1) and math.floor(s) or s  -- antes: solo saltos exactos (en 720 quedaba un cuadro de 600 con bordes negros)
    escala = s  -- MaximotOS: llena toda la pantalla (720 / 200 = 3.6)
    -- local nuevo = (escala >= 2) and math.min(6, math.floor(escala)) or 1
    local nuevo = (escala >= 2) and math.min(6, escala) or 1  -- MaximotOS: se dibuja directo a la resolucion de la pantalla
    -- if nuevo ~= RES or not canvas then   (antes)
    --     RES = nuevo   (antes)
    --     canvas = lg.newCanvas(math.floor(W * RES + 0.5), math.floor(H * RES + 0.5))   (antes)
    -- end   (antes)
    -- (2.0) el canvas grande solo se hace si de verdad se usa (cuando la escala es chiquita); si no, se dibuja directo
    if nuevo ~= RES then RES = nuevo; canvas = nil end
    offX = math.floor((w - W * escala) / 2)
    offY = math.floor((h - H * escala) / 2)
end

function love.update(dt)
    dt = math.min(dt, 1 / 20)
    G.reloj = G.reloj + dt
    MX.revisarCola()   -- MaximotOS (arreglo): teclas que esperaban por si eran eco de un boton
    stickMenus()
    if G.estado == "carrera" then actualizarCarrera(dt)
        -- MaximotOS (sprites nuevos): particulas de tu kart
        if MX.ultJug ~= G.jugador then MX.ultJug = G.jugador; MX.limpiarParticulas() end
        G.dtUlt = dt
        MX.actualizarParticulas(dt)
    elseif G.estado ~= "pausa" and G.estado ~= "resultado" then
        fondo.z = (fondo.z + 6500 * dt) % PISTAS[fondo.pista].largo
        local s = PISTAS[fondo.pista].segs[segIdx(PISTAS[fondo.pista], fondo.z)]
        fondo.cx = (fondo.cx or 0) + s.curva * dt * 8
    end
    if G.estado == "resultado" and G.pista then
        -- la carrera sigue de fondo un ratito
        G.msgT = 0
    end
end

function love.draw()
    -- lg.setCanvas(canvas)   (antes)
    -- lg.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)   (antes)
    -- lg.push("all")   (antes)
    -- (2.0) optimizado: si el canvas iba a salir del mismo tamano en la pantalla, se dibuja DIRECTO en la pantalla
    -- (antes se dibujaba todo en un canvas y luego el canvas en la pantalla: una pasada completa de mas para la consola)
    local directo = math.abs(RES - escala) < 0.0001
    if directo then
        lg.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
        MX.tijX, MX.tijY = offX, offY
        MX.tijW, MX.tijH = math.floor(W * RES + 0.5), math.floor(H * RES + 0.5)
        lg.push("all")
        lg.setScissor(MX.tijX, MX.tijY, MX.tijW, MX.tijH)   -- nada se sale del cuadro del juego
        lg.translate(offX, offY)
    else
        if not canvas then canvas = lg.newCanvas(math.floor(W * RES + 0.5), math.floor(H * RES + 0.5)) end
        MX.tijX, MX.tijY, MX.tijW, MX.tijH = 0, 0, nil, nil
        lg.setCanvas(canvas)
        lg.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
        lg.push("all")
    end
    lg.scale(RES, RES)
    lg.setLineStyle("rough")
    local e = G.estado
    if e == "carrera" or e == "pausa" or e == "resultado" then
        dibujarCarrera()
        if e == "pausa" then
            -- antes (optimizado): lg.setColor(C.fondo[1], C.fondo[2], C.fondo[3], 0.7); lg.rectangle("fill", 0, 0, W, H)
            lg.setColor(C.fondo[1], C.fondo[2], C.fondo[3], 0.7); rect(0, 0, W, H)
            centro("PAUSA", 50, 3, C.amarillo)
            --[===[ (antes) tablas nuevas en cada cuadro y sin flechas
            for i, op in ipairs({"SEGUIR", "REINICIAR", "SALIR AL MENU"}) do
                local sel = i == pausaSel
                panel(50, 84 + (i - 1) * 22, 100, 18, sel and C.amarillo or C.oscuro)
                centro(op, 90 + (i - 1) * 22, 1, sel and C.amarillo or C.blanco)
            end
            botones({{"A", "OK"}, {"START", "SEGUIR"}}, 186)
            ]===]
            MX.M3.pausa(pausaSel)   -- (menu) pausa con paneles que brillan y flechas
        elseif e == "resultado" then dibujarResultado() end
    elseif e == "tabla" then dibujarTabla()
    elseif e == "trofeo" then dibujarTrofeoFinal()
    else dibujarMenus() end
    lg.pop()
    -- lg.setCanvas()   (antes)
    -- lg.clear(0, 0, 0, 1)   (antes)
    -- lg.setColor(1, 1, 1)   (antes)
    -- lg.draw(canvas, offX, offY, 0, escala / RES, escala / RES)   (antes)
    if directo then   -- (2.0) bordes negros (como antes)
        local w, h = lg.getDimensions()
        lg.setColor(0, 0, 0, 1)
        if offX > 0 then lg.rectangle("fill", 0, 0, offX, h); lg.rectangle("fill", offX + MX.tijW, 0, w, h) end
        if offY > 0 then lg.rectangle("fill", 0, 0, w, offY); lg.rectangle("fill", 0, offY + MX.tijH, w, h) end
        lg.setColor(1, 1, 1)
    else
        lg.setCanvas()
        lg.clear(0, 0, 0, 1)
        lg.setColor(1, 1, 1)
        lg.draw(canvas, offX, offY, 0, escala / RES, escala / RES)
    end
end

-- ===================================================================== (menu) MENUS COMO EL DE EXCAVABOT
-- Titulo con la pista de fondo, logo con letras que suben y bajan, humo del kart y rayas de velocidad,
-- "PRESIONA A" en un panel con flechas, barra de monedas y trofeos, y ayuda de botones.
-- Menu principal, ajustes y pausa: la opcion elegida brilla y tiene flechas que se mueven.
-- Optimizado: no se crean tablas ni textos nuevos en cada cuadro (los textos se arman solo si cambian).
MX.M3 = MX.M3 or {}
do
    local M3 = MX.M3
    M3.BOT_TITULO = {{"A", "EMPEZAR"}}   -- (menu)
    M3.BOT_MENU = {{"+", "ELEGIR"}, {"A", "ACEPTAR"}}   -- (menu)
    M3.BOT_PAUSA = {{"A", "OK"}, {"START", "SEGUIR"}}   -- (menu)
    M3.PAUSA_OPS = {"SEGUIR", "REINICIAR", "SALIR AL MENU"}   -- (menu)
    M3.colL = {1, 1, 1}   -- (menu) color de cada letra (se reusa)
    M3.HUMO = {{-5, 0.0}, {5, 0.17}, {-4, 0.33}, {4, 0.5}, {-6, 0.67}, {6, 0.83}}   -- (menu) humo del escape
    M3.RAYAS = {{8, 0.0}, {22, 0.4}, {14, 0.75}, {186, 0.2}, {174, 0.55}, {192, 0.9}}   -- (menu) rayas de velocidad
    -- (menu) logo: cada letra sube y baja con su sombra; arcoiris o un color fijo
    function M3.logo(s, y, t, fase, fijo, alto)
        local x = W / 2 - anchoTxt(s, t) / 2
        local col = M3.colL
        for i = 1, #s do
            local ch = s:sub(i, i)
            local dy = math.sin(G.reloj * 3 + i * 0.7) * (alto or 2)
            if fijo then col[1], col[2], col[3] = fijo[1], fijo[2], fijo[3]
            else col[1], col[2], col[3] = arcoiris(fase + i * 0.08) end
            textoS(ch, x, y + dy, t, col)   -- (menu) con su sombra
            x = x + anchoTxt(ch, t) + punto(t)
        end
    end
    -- (menu) brillo y flechas de la opcion elegida
    function M3.brillo(x, y, w, h)
        local b = math.floor(G.reloj * 4) % 2
        lg.setColor(1, 0.86, 0.22, 0.10 + 0.06 * math.sin(G.reloj * 6))
        rect(x + 1, y + 1, w - 2, h - 2)
        local ty = y + h / 2 - 3.5 * punto(1)
        textoS(">", x - 7 + b, ty, 1, C.amarillo)   -- (menu) afuera del panel para no tapar el texto
        textoS("<", x + w + 3 - b, ty, 1, C.amarillo)
    end
    -- (menu) barra de abajo: monedas, trofeos y carreras (el texto se arma solo si cambia)
    function M3.txtBarra()
        local tro = 0
        for c = 1, #COPAS do
            local cp = save.copas[c]
            if cp then for d = 1, 3 do if (cp[d] or 0) > 0 then tro = tro + 1 end end end
        end
        local mon, car = save.monedas or 0, (save.stats and save.stats.carreras) or 0
        if mon ~= M3.bMon or tro ~= M3.bTro or car ~= M3.bCar or not M3.barra then
            M3.bMon, M3.bTro, M3.bCar = mon, tro, car
            M3.barra = "TROFEOS " .. tro .. "/" .. (#COPAS * 3) .. "    CARRERAS " .. car
            M3.barraMon = tostring(mon)
        end
        return M3.barra
    end
    function M3.titulo()
        dibujarFondoMenu(0.3)
        local t = G.reloj
        -- rayas de velocidad a los lados
        for k = 1, #M3.RAYAS do
            local r = M3.RAYAS[k]
            local f = (t * 1.6 + r[2]) % 1
            lg.setColor(1, 1, 1, 0.35 * (1 - f))
            rect(r[1], 96 + f * 90, 1, 6 + f * 10)
        end
        -- logo
        M3.logo("TURBO", 20, 5, t * 0.5, nil, 2.5)
        M3.logo("KARTS", 54, 3, 0, C.blanco, 1.5)
        -- subtitulo en una franja oscura
        -- lg.setColor(0, 0, 0, 0.5); rect(28, 79, 144, 10)   (antes)
        -- centro("JUEGO ORIGINAL PARA MAXIMOTOS", 81, 0.85, C.cian)   (antes)
        local lin, linC = MX.V4.lineaTitulo()   -- (4.0) cuanto le queda al DOOMSDAY y lo nuevo
        local la = anchoTxt(lin, 0.85) + 10
        lg.setColor(0, 0, 0, 0.65); rect(W / 2 - la / 2, 79, la, 10)
        centro(lin, 81, 0.85, linC)
        -- el kart (como antes)
        local by = 140 + math.sin(t * 6)
        local img = MX.spritesKart(save.piloto or 1, save.pintura[save.piloto or 1] or 1)[MX.kartMenu(t * 0.7)]
        lg.setColor(1, 1, 1)
        dspr(img, W / 2, by, 0, 2.2, 2.2, img.w / 2, img.h)
        -- humo del escape (sale de atras del kart)
        for k = 1, #M3.HUMO do
            local hm = M3.HUMO[k]
            local f = (t * 1.3 + hm[2]) % 1
            local s = 2 + f * 4
            lg.setColor(0.85, 0.85, 0.9, 0.6 * (1 - f))
            rect(W / 2 + hm[1] * (1 + f * 2.5) - s / 2, by - 3 + f * 7, s, s)
        end
        -- "PRESIONA A" en su panel con flechas
        panel(45, 145, 110, 14, C.amarillo, 0.95)
        M3.brillo(45, 145, 110, 14)
        centro(usaTeclado and "PRESIONA ESPACIO" or "PRESIONA A", 149, 1, C.amarillo)
        -- barra de monedas y trofeos
        local txt = M3.txtBarra()
        lg.setColor(0, 0, 0, 0.6); rect(0, 165, W, 11)
        local wm = anchoTxt(M3.barraMon, 0.85) + 10
        local x0 = W / 2 - (wm + 8 + anchoTxt(txt, 0.85)) / 2
        lg.setColor(1, 1, 1); dspr(S.moneda[1], x0, 166, 0, 1, 1)
        textoS(M3.barraMon, x0 + 10, 168, 0.85, C.oro)
        textoS(txt, x0 + wm + 8, 168, 0.85, C.amarillo)
        botones(M3.BOT_TITULO, 186)
        -- version y premios (como antes)
        -- derecha("V3.0", W - 3, 3, 1, C.cian)   -- (3.0)   (antes)
        derecha("V4.0", W - 3, 3, 1, C.naranja)   -- (4.0)
        if (save.doomsday or 0) > 0 then derecha("DOOMSDAY X" .. save.doomsday, W - 3, 12, 0.75, C.rojo) end   -- (3.0)
        if (save.racha or 0) >= 2 then derecha("RACHA X" .. save.racha, W - 3, 20, 0.75, C.oro) end   -- (3.0) racha de victorias
    end
    function M3.menu()
        dibujarFondoMenu()
        M3.logo("TURBO KARTS", 8, 2, G.reloj * 0.3, nil, 1.2)
        for i, op in ipairs(MENU) do
            local sel = i == G.sel
            -- local y = 23 + (i - 1) * 14.8   (antes: 10 opciones)
            local y = 23 + (i - 1) * 13.4   -- (4.0) 11 opciones con la FORJA
            panel(40, y, 120, 12.4, sel and C.amarillo or C.oscuro, sel and 0.95 or nil)
            if sel then M3.brillo(40, y, 120, 12.4) end
            if op == "FORJA" then op = MX.V4.FJ.textoMenu() end   -- (4.0)
            -- centro(op, y + 3, 1.1, sel and C.amarillo or C.blanco)   (antes)
            centro((op == "LOGROS" and MX.LG) and MX.LG.textoMenu() or op, y + 3, 1.1, sel and C.amarillo or C.blanco)   -- (logros) con sus PM
        end
        lg.setColor(0, 0, 0, 0.55); rect(0, 171, W, 11)
        centro(MX.MENU_TXT[G.sel] or "", 174, 0.85, C.cian)
        lg.setColor(1, 1, 1); dspr(S.moneda[1], 166 - 4, 15 - 4, 0, 1, 1)
        textoS(tostring(save.monedas), 171, 12, 1, C.oro)
        botones(M3.BOT_MENU, 186)
    end
    function M3.pausa(selP)
        for i = 1, #M3.PAUSA_OPS do
            local sel = i == selP
            -- local y = 84 + (i - 1) * 22   (antes: 4 opciones)
            local y = 78 + (i - 1) * 18.5   -- (4.0) 5 opciones con la FORJA
            panel(50, y, 100, 16, sel and C.amarillo or C.oscuro, sel and 0.95 or nil)
            if sel then M3.brillo(50, y, 100, 16) end
            -- centro(M3.PAUSA_OPS[i], 90 + (i - 1) * 22, 1, sel and C.amarillo or C.blanco)   (antes)
            local op = M3.PAUSA_OPS[i]   -- (logros) LOGROS con sus PM
            if op == "LOGROS" and MX.LG then op = MX.LG.textoMenu() end
            if op == "FORJA" then op = MX.V4.FJ.textoMenu() end   -- (4.0)
            -- centro(op, 90 + (i - 1) * 22, 1, sel and C.amarillo or C.blanco)   (antes)
            centro(op, y + 5, 1, sel and C.amarillo or C.blanco)   -- (4.0)
        end
        centro(MX.V4.EV.textoAviso(), 174, 0.85, MX.V4.EV.activo() and C.rojo or C.gris)   -- (4.0)
        botones(M3.BOT_PAUSA, 186)
    end
end

-- ===== (musica doom) INICIO =====
-- =====================================================================
-- (musica doom) (idea de Maximo) MUSICA NUEVA DEL DOOMSDAY
--   Cuando llega el Doomsday la musica de siempre se apaga despacito y entra
--   una cancion epica (rapida, con tambores). Cuando sale el REY DEL FIN suena
--   otra mas fuerte, la del jefe. Al terminar regresa la musica de siempre.
--   Las dos canciones son originales y se arman aqui mismo con ondas:
--   se van armando poquito a poco en cada cuadro para no trabar el juego.
--   Si el Doomsday llega antes de que esten listas, sigue la musica de siempre
--   y se arman mas rapido (pero sin congelar la consola) hasta que esten.
--   Todo vive en la tabla global DMus (no agrega locales de arriba).
-- =====================================================================
DMus = {listas = false, pistas = {}, SR = 22050, VOL = 0.8, POR_CUADRO = 2000, RAPIDO = 12000,
    factor = 1, m = nil, base = nil, puesto = nil, sem = 20261218,
    medida = {ms = 0, cuadros = 0, max = 0, listoEn = nil, t0 = nil}}
-- ---- lo de este juego (Karts Maximot) ----
DMus.TONO, DMus.PULSO = 3, 0.25
DMus.BPM_DOOM, DMus.BPM_JEFE = 164, 184
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {1, 3, 2, 4}, {3, 4, 1, 2}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en MX.V3.doom; cuando baja EL REY DEL FIN aparece MX.V3.doom.rey.
-- Al ganarle se borra el Doomsday pero sigue su escena final (cine "fin"): esa tambien es del jefe
function DMus.quiere()
    local V = MX.V3
    local d = V and V.doom
    if not d then
        if V and V.cine and V.cine.tipo == "fin" then return DMus.jefe end
        return nil
    end
    if d.rey then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es G.musica (la pone tocarMusica)
function DMus.normal() return G.musica end
-- AJUSTES: MUSICA SI / NO
function DMus.ajuste() return (save and save.musica) and 1 or 0 end
function DMus.pausado()
    if G.estado == "pausa" then return "pausa" end
    if G.estado ~= "carrera" then return "menu" end
end
-- notas MIDI; 0 = silencio, -1 = la nota de antes sigue sonando
DMus.MEL_DOOM = {
    74, 0, 74, 72, 70, 0, 69, 0,     70, 70, 69, 67, 69, -1, -1, 0,
    74, 0, 74, 77, 76, 0, 74, 73,    74, -1, -1, -1, 0, 0, 69, 0,
    77, 0, 77, 76, 74, 0, 72, 0,     70, 0, 72, 74, 73, -1, 69, 0,
    74, 76, 77, 79, 81, -1, 79, 77,  76, -1, 73, -1, 74, -1, 0, 0,
}
DMus.BAJO_DOOM = {38, 34, 38, 33, 41, 31, 38, 33}
DMus.MEL_JEFE = {
    62, 0, 62, 65, 64, 0, 62, 0,     69, 0, 68, 0, 67, 0, 66, 65,
    62, 0, 62, 65, 64, 0, 62, 0,     70, -1, 69, -1, 68, -1, 67, -1,
    74, 0, 74, 77, 76, 0, 74, 0,     81, 0, 80, 0, 79, 0, 78, 77,
    74, 77, 81, 77, 74, 77, 81, 77,  82, -1, 81, -1, 80, -1, 74, 0,
}
DMus.BAJO_JEFE = {38, 38, 38, 34, 38, 38, 38, 34}

-- ruido propio (no usa math.random para no cambiar los numeros del juego)
function DMus.ruido()
    DMus.sem = (DMus.sem * 16807) % 2147483647
    return DMus.sem / 1073741823.5 - 1
end
-- lee una variable local del juego escondida dentro de una funcion (por ejemplo musicaActual)
function DMus.leerLocal(fn, nombre)
    if type(fn) ~= "function" then return nil end
    local i = 1
    while true do
        local n, v = debug.getupvalue(fn, i)
        if not n then return nil end
        if n == nombre then return v end
        i = i + 1
    end
end
function DMus.hz(m) return 440 * 2 ^ ((m - 69) / 12) end
-- cada juego cambia un poquito la cancion: otro tono, otro orden de frases y otros cambios de notas
function DMus.variar(mel, orden, tono, cambios)
    local r = {}
    for f = 1, 4 do
        local de = (orden[f] - 1) * 16
        for k = 1, 16 do r[#r + 1] = mel[de + k] end
    end
    for k, v in pairs(cambios or {}) do r[k] = v end
    for k = 1, #r do if r[k] > 0 then r[k] = r[k] + tono end end
    return r
end
function DMus.nueva(nombre, bpm, mel, bajos, fuerte, tono)
    local paso = 60 / bpm / 2
    local n = math.floor(#mel * paso * DMus.SR)
    -- se calcula una vez cual nota suena en cada paso, desde cuando y su frecuencia
    local fm, ini, fb = {}, {}, {}
    local ult, desde = 0, 0
    for k = 1, #mel do
        local m = mel[k]
        if m ~= -1 then ult = m; desde = k - 1 end
        fm[k] = (ult > 0) and DMus.hz(ult) or 0; ini[k] = desde
        local r = bajos[math.floor((k - 1) / 8) % #bajos + 1] + tono
        if (k - 1) % 4 == 2 then r = r + 12 end
        fb[k] = DMus.hz(r)
    end
    local p = {nombre = nombre, paso = paso, n = n, i = 0, sd = love.sound.newSoundData(n, DMus.SR, 16, 1),
        fm = fm, ini = ini, fb = fb, fuerte = fuerte, largo = #mel, vol = 0}
    DMus.pistas[#DMus.pistas + 1] = p
    return p
end
function DMus.muestra(p, t)
    local paso = p.paso
    local k = math.floor(t / paso)
    if k >= p.largo then k = p.largo - 1 end
    local tt = t - k * paso
    local v = 0
    -- la melodia: onda de pulso + una voz mas grave para que suene gorda
    local f = p.fm[k + 1]
    if f > 0 then
        local dt = t - p.ini[k + 1] * paso
        local env = math.max(0.35, 1 - dt / (paso * 3))
        if dt < 0.01 then env = env * dt / 0.01 end
        local ph = (t * f) % 1
        v = v + ((ph < DMus.PULSO) and 1 or -1) * 0.055 * env
        local ph2 = (t * f * 0.5) % 1
        v = v + (math.abs(ph2 * 4 - 2) - 1) * 0.035 * env
    end
    -- el bajo: diente de sierra que salta de octava
    local tb = p.fuerte and (tt % (paso / 2)) or tt
    v = v + (((t * p.fb[k + 1]) % 1) * 2 - 1) * 0.05 * math.max(0, 1 - tb / paso * 0.9)
    -- tambores: bombo en cada tiempo, tarola en el 2 y el 4, platillito siempre
    if k % 2 == 0 and tt < 0.13 then
        v = v + math.sin(2 * math.pi * (150 * tt - 380 * tt * tt)) * (1 - tt / 0.13) * 0.13
    end
    if p.fuerte and k % 8 == 7 and tt < 0.1 then
        v = v + math.sin(2 * math.pi * (140 * tt - 350 * tt * tt)) * (1 - tt / 0.1) * 0.1
    end
    if k % 4 == 2 and tt < 0.11 then v = v + DMus.ruido() * (1 - tt / 0.11) * 0.065 end
    if tt < 0.025 then v = v + DMus.ruido() * (1 - tt / 0.025) * 0.022 end
    -- al empezar la cancion: un golpe de aviso
    if k == 0 and tt < 0.3 then v = v + DMus.ruido() * (1 - tt / 0.3) * 0.04 end
    return math.max(-1, math.min(1, v))
end
-- arma un pedacito de las canciones (primero la que se necesita ya)
function DMus.armar(cuantos, primero)
    local p = (primero and not primero.src) and primero or nil
    if not p then
        for _, q in ipairs(DMus.pistas) do if not q.src then p = q; break end end
    end
    if not p then DMus.listas = true; return end
    local md = DMus.medida
    local t0 = love.timer.getTime()
    if not md.t0 then md.t0 = t0 end
    local hasta = math.min(p.n - 1, p.i + cuantos - 1)
    local sd, sr = p.sd, DMus.SR
    for i = p.i, hasta do sd:setSample(i, DMus.muestra(p, i / sr)) end
    p.i = hasta + 1
    if p.i >= p.n then
        p.src = love.audio.newSource(p.sd, "static")
        p.src:setLooping(true); p.src:setVolume(0); p.vol = 0
    end
    local ms = (love.timer.getTime() - t0) * 1000
    md.ms = md.ms + ms; md.cuadros = md.cuadros + 1
    if ms > md.max then md.max = ms end
    local pt = md[cuantos] or {ms = 0, n = 0, max = 0}
    md[cuantos] = pt
    pt.ms, pt.n = pt.ms + ms, pt.n + 1
    if ms > pt.max then pt.max = ms end
    if p.src then
        local todas = true
        for _, q in ipairs(DMus.pistas) do if not q.src then todas = false end end
        if todas then md.listoEn = love.timer.getTime() - md.t0 end
    end
end
DMus.doom = DMus.nueva("doom", DMus.BPM_DOOM, DMus.variar(DMus.MEL_DOOM, DMus.ORDEN_DOOM, DMus.TONO, DMus.CAMBIOS_DOOM), DMus.BAJO_DOOM, false, DMus.TONO)
DMus.jefe = DMus.nueva("jefe", DMus.BPM_JEFE, DMus.variar(DMus.MEL_JEFE, DMus.ORDEN_JEFE, DMus.TONO, DMus.CAMBIOS_JEFE), DMus.BAJO_JEFE, true, DMus.TONO)

function DMus.update(dt)
    local fuera = DMus.pausado()       -- nil, "pausa" o "menu"
    local q = (fuera ~= "menu") and DMus.quiere() or nil
    if not DMus.listas then
        -- (antes) DMus.armar(DMus.quiere() and 10000000 or DMus.POR_CUADRO)  -- congelaba la consola
        DMus.armar(q and DMus.RAPIDO or DMus.POR_CUADRO, q)
    end
    if q and not q.src then q = nil end   -- todavia no esta lista: sigue sonando la de siempre
    DMus.q = q
    -- la musica de siempre baja cuando hay Doomsday y sube al terminar
    local m = DMus.normal()
    if m ~= DMus.m then
        if DMus.m and DMus.base then DMus.m:setVolume(DMus.base) end   -- la de antes recupera su volumen
        DMus.m = m
        DMus.base = m and m:getVolume() or nil
        DMus.puesto = DMus.base
    end
    local obj = (q and fuera == nil) and 0 or 1
    if DMus.factor ~= obj then
        local d = dt * ((obj == 0) and 1.5 or 0.5)
        DMus.factor = (DMus.factor < obj) and math.min(obj, DMus.factor + d) or math.max(obj, DMus.factor - d)
    end
    if m then
        local v = m:getVolume()
        if math.abs(v - DMus.puesto) > 0.001 then DMus.base = v end   -- el juego le cambio el volumen
        local nv = DMus.base * DMus.factor
        if math.abs(nv - v) > 0.0005 then m:setVolume(nv) end
        DMus.puesto = nv
    end
    local aj = DMus.ajuste()
    for _, p in ipairs(DMus.pistas) do
        if p.src then
            if fuera == "menu" then
                -- se salio al menu: la del Doomsday se calla de una vez
                p.vol = 0; p.src:setVolume(0)
                if p.src:isPlaying() then p.src:stop() end
            elseif fuera == "pausa" then
                -- en pausa se queda quieta y sigue donde iba al volver
                if p.src:isPlaying() then p.src:pause() end
            else
                local o = (p == q) and DMus.VOL * aj or 0
                if p.vol ~= o then
                    local d = dt * ((p == q) and 1.2 or 0.8)
                    p.vol = (p.vol < o) and math.min(o, p.vol + d) or math.max(o, p.vol - d)
                    p.src:setVolume(p.vol)
                end
                if p.vol > 0 and not p.src:isPlaying() then p.src:play() end
                if p.vol <= 0 and p.src:isPlaying() then p.src:stop() end
            end
        end
    end
end
DMus._update = love.update
function love.update(dt)
    DMus._update(dt)
    DMus.update(math.min(dt, 0.1))
end
-- (musica doom) fin

-- =====================================================================
-- (texturas) (idea de Maximo) TEXTURAS NUEVAS
--   * Karts, arboles, rocas, cajas y todos los dibujos: luz arriba y sombra abajo/derecha
--     (se pinta UNA vez al hacer cada dibujo; los contornos oscuros no se tocan).
--   * Montanas del fondo: antes eran una figura lisa; ahora tienen cresta con luz, vetas de roca
--     y se oscurecen hacia abajo (con puntitos, como en los juegos de pixeles). Hecho una vez en el atlas.
--   Todo vive en MX.TEX (sin locales nuevos). En cada cuadro se dibuja lo mismo que antes.
-- =====================================================================
MX.TEX = {BAYER = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5}}
-- luz y sombra de un dibujo (ImageData) recien hecho
function MX.TEX.sombrear(d)
    local w, h = d:getWidth(), d:getHeight()
    if w < 7 or h < 7 then return end
    local function lleno(x, y)
        if x < 0 or y < 0 or x >= w or y >= h then return false end
        local _, _, _, a = d:getPixel(x, y)
        return a > 0.5
    end
    local cambios = {}
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local r, g, b, a = d:getPixel(x, y)
            -- solo el color de adentro (los contornos oscuros quedan igual)
            if a > 0.5 and (r + g + b) > 0.45 then
                local f = 1
                if not lleno(x, y - 1) then f = 1.17
                elseif not lleno(x, y + 1) or not lleno(x + 1, y) then f = 0.82 end
                if f ~= 1 then cambios[#cambios + 1] = {x, y, f} end
            end
        end
    end
    for _, c in ipairs(cambios) do
        local r, g, b, a = d:getPixel(c[1], c[2])
        d:setPixel(c[1], c[2], math.min(1, r * c[3]), math.min(1, g * c[3]), math.min(1, b * c[3]), a)
    end
end
AT.tex = MX.TEX.sombrear   -- los dibujos de mapas (datosImagen) llaman a AT.tex
-- los karts (tambien los que se pintan en el GARAJE) pasan por aqui
MX.TEX.kartBase = MX.kartDatos
function MX.kartDatos(pi, pin)
    local res = MX.TEX.kartBase(pi, pin)
    for _, d in ipairs(res) do MX.TEX.sombrear(d) end
    return res
end
-- montanas: la imagen es blanca (se tine con el color del paisaje); los grises la sombrean
function MX.TEX.monte(d, capa)
    local w, h = d:getWidth(), d:getHeight()
    for x = 0, w - 1 do
        local top
        for y = 0, h - 1 do
            local _, _, _, a = d:getPixel(x, y)
            if a > 0 then top = y; break end
        end
        if top then
            local veta = ((x * 92821 + capa * 68917) % 997) < 90   -- vetas de roca (siempre en el mismo lugar)
            for y = top, h - 1 do
                local p = (y - top) / math.max(1, h - top)
                local v
                if y == top then v = 1
                elseif y == top + 1 then v = 0.95
                else
                    -- de 0.97 arriba a 0.82 abajo, con puntitos entre los dos tonos
                    local t = (1 - p) * 3
                    local i = math.floor(t)
                    local frac = t - i
                    local umbral = MX.TEX.BAYER[(y % 4) * 4 + (x % 4) + 1] / 16
                    local n = (frac > umbral) and (i + 1) or i
                    v = 0.82 + math.min(3, n) * 0.05
                    if veta and y - top > 2 and y - top < 2 + (x % 5) * 2 then v = v - 0.06 end
                end
                d:setPixel(x, y, v, v, v, 1)
            end
        end
    end
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Los 33 LOGROS que ya tenia el juego
--   (los que dan monedas) siguen igual y ahora cada uno da su logro nuevo con PUNTOS MAXIMOT y cartel.
--   El aviso viejo ("LOGRO: ... +monedas" en los resultados) ya no sale: no hay aviso doble.
--   La opcion LOGROS del menu abre la pantalla nueva; tambien esta en la PAUSA. Todo vive en MX.LG y MX.LGX.
-- =====================================================================
MX.LGX = {}
-- PM de cada logro viejo (10 facil, 25-50 medio, 100 dificil) y cuales son secretos
MX.LGX.PTS = {
    victoria = 10, carreras10 = 10, carreras50 = 50, derrape = 25, saltos = 10, atajo = 10, oro = 50, elim = 25,
    monedas30 = 25, jefe1 = 25, jefes = 100, fantasma = 25, limpio = 50, pinturas = 25, rico = 25, sorpresa = 25,
    copaLeyenda = 100, jefe4 = 100, probador = 25, congelador = 25, bombazo = 25, ultra = 25, rebufos = 25, dorado = 10,
    doom1 = 50, doom3 = 100, meteoros = 25, dorada = 25, reyfin = 100, pinturas12 = 50, racha3 = 50, racha5 = 100, foto = 25,
}
MX.LGX.SECRETO = {foto = true, dorada = true}
MX.LGX.LISTA = {
    {id = "primera", nombre = "BANDERA A CUADROS", txt = "TERMINA TU PRIMERA CARRERA", pts = 10},
}
for _, l in ipairs(MX.LOGROS) do
    MX.LGX.LISTA[#MX.LGX.LISTA + 1] = {id = "v_" .. l.id, nombre = l.nombre, txt = l.txt,
        pts = MX.LGX.PTS[l.id] or 25, secreto = MX.LGX.SECRETO[l.id]}
end
-- (4.0) CHOQUE DE PLANETAS, FORJA y COPA DOOMSDAY
MX.LGX.NUEVOS4 = {
    {id = "forja_1", nombre = "PRIMERA FORJA", txt = "FABRICA ALGO EN LA FORJA", pts = 10},
    {id = "forja_10", nombre = "HERRERO DE KARTS", txt = "FABRICA 10 COSAS EN LA FORJA", pts = 25, meta = 10},
    {id = "motor_ds", nombre = "MOTOR DEL FIN", txt = "FABRICA EL MOTOR DOOMSITA", pts = 50},
    {id = "cofre_ds", nombre = "COFRE DEL FIN", txt = "ABRE UN COFRE DOOMSITA", pts = 25},
    {id = "choque", nombre = "CHOQUE DE PLANETAS", txt = "VE CHOCAR LOS PLANETAS", pts = 25},
    {id = "copa_ds", nombre = "CAMPEON DEL FIN", txt = "TROFEO EN COPA DOOMSDAY", pts = 50},
    {id = "bloques_10", nombre = "CONSTRUCTOR", txt = "USA 10 BLOQUES O TORRETAS", pts = 25, cuenta = "bloques", meta = 10},
    {id = "pedrusco_10", nombre = "ROMPE PLANETAS", txt = "ROMPE 10 PEDRUSCOS", pts = 50, secreto = true, cuenta = "pedrusco", meta = 10},
}
table.foreachi(MX.LGX.NUEVOS4, function(_, l) MX.LGX.LISTA[#MX.LGX.LISTA + 1] = l end)
MX.LGX.LISTA[#MX.LGX.LISTA + 1] = {id = "ultimo", nombre = "EL QUE CIERRA", txt = "LLEGA EN ULTIMO LUGAR", pts = 10, secreto = true}
-- cada medio segundo: los logros viejos dan su logro nuevo
function MX.LGX.revisar()
    local LG = MX.LG
    if not save or not save.logros then return end
    if save.stats and (save.stats.carreras or 0) >= 1 then LG.ganar("primera") end
    for _, l in ipairs(MX.LOGROS) do
        if save.logros[l.id] then LG.ganar("v_" .. l.id) end
    end
    if MX.V4 and MX.V4.revisarLogros then MX.V4.revisarLogros(LG) end   -- (4.0)
end
-- secreto: llegar en ultimo lugar
MX.LGX.finBase = MX.finCarrera
MX.finCarrera = function(res)
    MX.LGX.finBase(res)
    if MX.LG and #res > 1 and G.lugarJugador == #res and G.modo ~= "crono" and G.modo ~= "explorar" then MX.LG.ganar("ultimo") end
end
MX.LG = require("logros")
MX.LG.iniciar({
    juego = "kartsmaximot", ancho = W, alto = H,
    lista = MX.LGX.LISTA,
    fondo = function() dibujarFondoMenu(0.6) end,
    actualizarFondo = function(dt)
        G.reloj = G.reloj + dt
        if PISTAS[fondo.pista] then fondo.z = (fondo.z + 6500 * dt) % PISTAS[fondo.pista].largo end
    end,
    revisar = MX.LGX.revisar,
    sonarMenu = function() sonar("mover") end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
MX.LG.enganchar()
-- la opcion LOGROS en la PAUSA (antes de SALIR AL MENU); en el menu ya estaba
table.insert(MX.M3.PAUSA_OPS, #MX.M3.PAUSA_OPS, "LOGROS")
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: en la escena de cine dos PLANETAS CHOCAN y el REY DEL FIN trae su MASCARA DE
--     METAL y TRAJE AZUL (evento.lua, el mismo archivo en todos los juegos). Mientras dura se ven los
--     planetas acercandose en el cielo, caen pedazos y ruedan PEDRUSCOS hacia ti (enemigo nuevo).
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega.
--   * LA FORJA (forja.lua): con TUERCAS (las dan las carreras, los cofres y los PEDRUSCOS), DOOMSITA y
--     MONEDAS se fabrican motores, llantas, escudos, BOMBAS DOOMSITA, TURBOS, BLOQUES, TORRETAS y mas.
--     Se abre en el MENU, en la PAUSA y en el GARAJE (boton X).
--     En la carrera: X usa lo de la FORJA y ARRIBA cambia cual (L1 sigue usando el objeto de las cajas).
--   * COFRES en la pista (MADERA, HIERRO, ORO y DOOMSITA) con texturas nuevas y tapa que se abre.
--   * COPA DOOMSDAY: 4 pistas nuevas (estan arriba, junto a las demas pistas).
--   Todo vive en MX.V4 (sin locales nuevas: por eso los bloques van adentro de funciones).
-- =====================================================================
MX.V4 = {sel = 1, animT = 9, torT = 0, torC = 0, pedT = 5, lluT = 0, escT = 0, cofreEn = 0, hudK = -1, hudS = "", cacheTit = -1}
MX.V4.EV = require("evento")
MX.V4.NOVEDADES = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "NUEVO 4.0: LA FORJA Y COFRES!", "NUEVO 4.0: COPA DOOMSDAY!"}
MX.V4.PAL_COFRE = {   -- o orilla, L tapa clara, S brillo, W madera, G veta, B fleje, R remache, K candado, k cerradura
    {o = {0.16, 0.09, 0.04}, L = {0.82, 0.57, 0.28}, S = {1, 0.95, 0.8}, W = {0.62, 0.38, 0.16}, G = {0.42, 0.24, 0.09},
     B = {0.52, 0.55, 0.6}, R = {0.88, 0.9, 0.95}, K = {1, 0.82, 0.2}, k = {0.35, 0.22, 0.05}},          -- MADERA
    {o = {0.1, 0.08, 0.08}, L = {0.62, 0.47, 0.32}, S = {1, 1, 1}, W = {0.46, 0.33, 0.22}, G = {0.3, 0.2, 0.12},
     B = {0.38, 0.43, 0.53}, R = {0.78, 0.84, 0.95}, K = {0.85, 0.88, 0.95}, k = {0.15, 0.15, 0.2}},      -- HIERRO
    {o = {0.2, 0.1, 0.02}, L = {0.62, 0.25, 0.18}, S = {1, 1, 0.8}, W = {0.45, 0.15, 0.12}, G = {0.3, 0.08, 0.07},
     B = {0.95, 0.72, 0.15}, R = {1, 0.95, 0.55}, K = {1, 0.2, 0.3}, k = {0.5, 0.05, 0.1}},               -- ORO
    {o = {0.04, 0.01, 0.06}, L = {0.32, 0.13, 0.42}, S = {1, 0.85, 1}, W = {0.18, 0.07, 0.25}, G = {0.1, 0.03, 0.14},
     B = {0.7, 0.2, 1}, R = {1, 0.65, 1}, K = {1, 0.15, 0.3}, k = {1, 0.8, 0.85}},                         -- DOOMSITA
}
MX.V4.DIB_COFRE = {   -- 12 x 10: la tapa son las 4 filas de arriba, el cuerpo las 6 de abajo
    ".oooooooooo.",
    "oSLLLLLLLLLo",
    "oRWGWWWWGWRo",
    "oBBBBKKBBBBo",
    "oBWWWKkWWWBo",
    "oBGWWkKWGWBo",
    "oBWWGWWWWGBo",
    "oRWWWWGWWWRo",
    "oBBBBBBBBBBo",
    ".oooooooooo.",
}
-- PEDRUSCO (pedazo de planeta con corazon de lava): letras de la paleta del juego
MX.V4.DIB_PED = {
    {"..kkkkkk..", ".kgssgggk.", "kgsggghggk", "kgwwggwwgk", "kgwkggwkgk", "kggggooggk", "khgoyyoghk", "khggooghhk", ".khhghhhk.", "..kk..kk.."},
    {"..kkkkkk..", ".kgssgggk.", "kgsggghggk", "kgwwggwwgk", "kgkwggkwgk", "kgggoyoggk", "khgyyyyghk", "khgooooghk", ".khhghhhk.", ".kk....kk."},
}
MX.V4.PIN_FORJA = #MX.PINTURAS   -- la pintura PLANETARIA (la ultima)
MX.V4.DIB_BLOQUE = {"rrrrkrrrrkrr", "RRRRkRRRRkRR", "kkkkkkkkkkkk", "rrkrrrrkrrrr", "RRkRRRRkRRRR", "kkkkkkkkkkkk", "rrrrkrrrrkrr", "RRRRkRRRRkRR"}
;(function()
    local V4, V, EV = MX.V4, MX.V3, MX.V4.EV

    -- ------------------------------------------------ dibujos nuevos: van al mismo atlas (se pintan UNA vez al abrir)
    V4.cerrarBase = AT.cerrar
    function AT.cerrar()
        V4.tapa, V4.cuerpo, V4.entero = {}, {}, {}
        local d = V4.DIB_COFRE
        for k = 1, 4 do
            local pal = V4.PAL_COFRE[k]
            V4.entero[k] = AT.poner(datosImagen(d, pal))
            V4.tapa[k] = AT.poner(datosImagen({d[1], d[2], d[3], d[4]}, pal))
            V4.cuerpo[k] = AT.poner(datosImagen({d[5], d[6], d[7], d[8], d[9], d[10]}, pal))
        end
        V4.ped = {crearImagen(V4.DIB_PED[1]), crearImagen(V4.DIB_PED[2])}
        V4.bloque = crearImagen(V4.DIB_BLOQUE)
        V4.cerrarBase()
    end

    -- ------------------------------------------------ los dos planetas en el cielo (COPA DOOMSDAY y durante el evento)
    function V4.planetas(cx)
        local cerca = 0.35 + 0.1 * math.sin(G.reloj * 0.3)
        local d = V.doom
        if d and G.estado ~= "titulo" and G.estado ~= "menu" then cerca = d.rey and 1 or (0.2 + 0.8 * (1 - d.t / V.DUR)) end
        local sep = 78 - 52 * cerca
        local x, y = W / 2 - (cx * 0.05) % 30 + 15, 32
        for k = -1, 1, 2 do
            local px, r = x + k * sep / 2, (k < 0) and 15 or 12
            if k < 0 then lg.setColor(1, 0.35, 0.15, 0.25) else lg.setColor(0.4, 0.5, 1, 0.25) end
            dspr(S.disco, px, y, 0, (r + 4) / 8, (r + 4) / 8, 8, 8)
            if k < 0 then lg.setColor(0.62, 0.2, 0.14) else lg.setColor(0.2, 0.32, 0.72) end
            dspr(S.disco, px, y, 0, r / 8, r / 8, 8, 8)
            if k < 0 then lg.setColor(0.88, 0.42, 0.2) else lg.setColor(0.42, 0.62, 0.95) end
            dspr(S.disco, px - k * r * 0.25, y - r * 0.25, 0, r * 0.6 / 8, r * 0.6 / 8, 8, 8)
            lg.setColor(0, 0, 0, 0.25)   -- crateres
            dspr(S.disco, px + r * 0.35, y + r * 0.3, 0, r * 0.2 / 8, r * 0.2 / 8, 8, 8)
            dspr(S.disco, px - r * 0.3, y + r * 0.45, 0, r * 0.14 / 8, r * 0.14 / 8, 8, 8)
        end
        lg.setColor(1, 0.75, 0.3, 0.25 + 0.2 * cerca + 0.1 * math.sin(G.reloj * 7))   -- chispazo en medio
        dspr(S.brillo, x, y, 0, 0.6 + 1.6 * cerca, 0.6 + 2.2 * cerca, 8, 8)
    end

    -- ------------------------------------------------ DOOMSDAY 2
    V4.prepBase = MX.prepararCarrera
    MX.prepararCarrera = function(P)
        V4.prepBase(P)
        if not EV.activo() then V.doomEn = nil end   -- (4.0) el evento termino el 28 de febrero de 2027
        V4.empezarCarrera()
    end
    V4.empezarBase = V.empezar
    V.empezar = function()
        if not EV.activo() then V.doomEn = nil; return end
        V4.empezarBase()
        V4.pedT = 3
        local j = G.jugador
        for k = 1, 2 do V4.ponerCofre(4, j.dist + 9000 + k * 12000) end   -- 2 cofres DOOMSITA
    end
    V4.reyBase = V.ganarRey
    V.ganarRey = function()
        V4.reyBase()
        V4.abrirCofre(4)
    end
    -- EL REY DEL FIN ahora es el de evento.lua (TRAJE AZUL, CAPA y MASCARA DE METAL)
    V4.reyViejo = V.dibRey   -- (antes) el robot de rectangulos con corona dorada de la 3.0
    V.dibRey = function(cx, cy, u, a, brazos)
        if a < 0.15 then return end
        local c = V.cine
        local modo = brazos and "furia" or "parado"
        if c then modo = (c.tipo == "inicio" and "risa") or (c.tipo == "fin" and "derrota") or "furia" end
        EV.dibujarVillano(cx, cy - 23 * u, u * 1.05, G.reloj, modo, false)
        lg.setColor(1, 1, 1)
    end

    -- ------------------------------------------------ PEDRUSCO: pedazo de planeta enojado que rueda hacia ti
    function V4.romper(o, r)
        o.vida = 0
        sonar("boom")
        local j = G.jugador
        if not (r and r.humano) or G.autopiloto then return end
        V4.darTuercas(2)
        aviso("PEDRUSCO ROTO! +2 TUERCAS", C.naranja, 1)
        if MX.LG then MX.LG.sumar("pedrusco", 1) end
        for c = 1, 10 do
            local an = c / 10 * 6.28
            MX.particula(W / 2 + (o.x - j.x) * 40, 120, math.cos(an) * 70, math.sin(an) * 40 - 45, 0.6, 0.75, 0.6, 0.45, 2, 140)
        end
    end
    MX.MOVER_OBJ.pedrusco = function(o, dt)
        o.t = o.t + dt
        o.dist = o.dist - 1500 * dt
        local j = G.jugador
        local d = o.dist - j.dist
        if d > 0 and d < 6000 then o.x = o.x + clamp(j.x - o.x, -1, 1) * dt * 0.35 end
        if d < -3000 then o.vida = 0 end
        for _, q in ipairs(G.objs) do   -- un disparo, una bomba o un bloque lo rompen
            local t = q.tipo
            if (t == "plasma" or t == "hielo" or t == "boom" or t == "bloque") and q.vida > 0 and math.abs(q.x - o.x) < (t == "boom" and 0.9 or 0.3)
                and math.abs(q.dist - o.dist) < (t == "boom" and 700 or 450) then
                if t ~= "boom" then q.vida = 0 end
                V4.romper(o, q.dueno)
                return
            end
        end
    end
    MX.CHOQUE_OBJ.pedrusco = function(o)
        if o.vida <= 0 then return end
        for _, q in ipairs(G.corredores) do
            if not q.fueraPos and math.abs(q.dist - o.dist) < 260 and math.abs(q.x - o.x) < 0.24 and (q.aire or 0) <= 0 then
                if golpear(q, "giro") then
                    o.vida = 0
                    if q.humano then aviso("PEDRUSCO!", C.rojo, 0.8) end
                else V4.romper(o, q) end   -- con escudo, cohete o estrella lo rompes tu
                return
            end
        end
    end
    MX.DIBUJO_OBJ.pedrusco = function(o, sx, sy, ss, s, alfa)
        if sy <= s.clip then
            lg.setColor(0, 0, 0, 0.35 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.8, ss * 0.6, 12, 3)
            lg.setColor(1, 0.5, 0.1, 0.4 * alfa); dspr(S.brillo, sx, sy - 7 * ss, 0, ss * 1.2, ss * 1.2, 8, 8)
        end
        local bote = math.abs(math.sin(o.t * 8)) * 3 * ss
        dibujarSprite(V4.ped[math.floor(o.t * 6) % 2 + 1], sx, sy - bote, ss * 1.3, s.clip, alfa)
    end

    -- ------------------------------------------------ COFRES en la pista
    V4.COFRES = {
        {mon = 8, tu = 1, txt = "COFRE DE MADERA!", pre = "+8 MONEDAS Y 1 TUERCA"},
        {mon = 15, tu = 3, txt = "COFRE DE HIERRO!", pre = "+15 MONEDAS Y 3 TUERCAS"},
        {mon = 40, tu = 5, txt = "COFRE DE ORO!", pre = "+40 MONEDAS, 5 TUERCAS Y TURBO", turbo = true},
        {mon = 25, tu = 4, txt = "COFRE DOOMSITA!", pre = "+25 MONEDAS, TUERCAS Y DOOMSITA", ds = true},
    }
    V4.COL = {C.naranja, C.blanco, C.oro, C.rosa}
    function V4.tipoCofre()
        local r = rnd()
        if V.doom then return r < 0.4 and 4 or 3 end
        if G.pista.tema.planetas and r < 0.25 then return 4 end   -- en la COPA DOOMSDAY salen mas
        r = rnd()
        return r < 0.12 and 3 or (r < 0.4 and 2 or 1)
    end
    function V4.ponerCofre(k, dist)
        G.objs[#G.objs + 1] = {tipo = "cofre", k = k, dist = dist, x = (rnd(3) - 2) * 0.5, z = dist % G.pista.largo, vida = 120, t = 0}
    end
    function V4.pasoCofre() return (110000 + rnd() * 70000) * (V4.FJ.tiene("amuleto") and 0.5 or 1) end
    MX.MOVER_OBJ.cofre = function(o, dt)
        o.t = o.t + dt
        if o.dist < G.jugador.dist - 4000 then o.vida = 0 end
    end
    MX.CHOQUE_OBJ.cofre = function(o)
        local j = G.jugador
        if o.vida > 0 and not j.fueraPos and math.abs(j.dist - o.dist) < 260 and math.abs(j.x - o.x) < 0.26 then
            o.vida = 0
            V4.abrirCofre(o.k)
        end
    end
    MX.DIBUJO_OBJ.cofre = function(o, sx, sy, ss, s, alfa)
        if sy <= s.clip then
            local c = V4.COL[o.k]
            lg.setColor(c[1], c[2], c[3], (0.35 + 0.15 * math.sin(o.t * 6)) * alfa); dspr(S.brillo, sx, sy - 6 * ss, 0, ss * 1.5, ss * 1.4, 8, 8)
            lg.setColor(0, 0, 0, 0.35 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.7, ss * 0.5, 12, 3)
        end
        dibujarSprite(V4.entero[o.k], sx, sy - (2 + math.sin(o.t * 4)) * ss, ss * 1.2, s.clip, alfa)
    end
    function V4.darTuercas(n)
        V4.FJ.agregar("tuercas", n)
        V4.tuercasCarrera = (V4.tuercasCarrera or 0) + n
    end
    function V4.abrirCofre(k)
        local c = V4.COFRES[k]
        save.monedas = math.min(999999, save.monedas + c.mon)
        MX.stat("monedasTot", c.mon)
        V4.darTuercas(c.tu)
        if c.turbo then G.jugador.turbo = math.max(G.jugador.turbo, 1.2) end
        if c.ds then
            V.darDoomsitas(rnd(3, 5))
            if MX.LG then MX.LG.ganar("cofre_ds") end
        end
        V4.animT, V4.animK = 0, k
        sonar("listo")
    end
    function V4.dibujarCofreAbierto()   -- la tapa se levanta y brincan las monedas
        local p, k = V4.animT / 1.6, V4.animK
        local c, t = V4.COL[k], 3
        local x, y = W / 2 - 18, 92
        local fin = p > 0.75 and (1 - p) * 4 or 1
        local ab = math.min(1, p * 5)
        lg.setColor(c[1], c[2], c[3], 0.5 * fin); dspr(S.brillo, W / 2, y + 12, 0, 4 * ab, 4.5 * ab, 8, 8)
        for i = 0, 7 do
            local an = i * 0.785 + p * 5
            lg.setColor(c[1], c[2], c[3], fin * (1 - p))
            rect(W / 2 + math.cos(an) * (10 + p * 34), y + 12 + math.sin(an) * (8 + p * 24), 1.6, 1.6)
        end
        lg.setColor(1, 1, 1, fin)
        dspr(V4.cuerpo[k], x, y + 4 * t, 0, t, t)
        dspr(V4.tapa[k], x, y + 4 * t, -ab * 1.2, t, t, 0, 4)
        for i = -1, 1 do
            local h = p * 1.5
            dspr(S.moneda[1], W / 2 - 4 + i * 24 * p, y + 4 - (h - h * h) * 70, 0, 1, 1)
        end
        centro(V4.COFRES[k].txt, y + 33, 1, c, fin)
        centro(V4.COFRES[k].pre, y + 43, 0.8, C.blanco, fin)
    end

    -- ------------------------------------------------ tu kart con lo de la FORJA (en CONTRARRELOJ no cuenta: los records son justos)
    function V4.empezarCarrera()
        local F, j = V4.FJ, G.jugador
        V4.torT, V4.animT, V4.lluT, V4.escT, V4.pedT = 0, 9, 0, 0, 5
        V4.tuercasCarrera = 0
        V4.cofreEn = 14000 + rnd() * 20000
        EV.limpiarLluvia()
        j.armado = nil
        V4.sirve = G.modo ~= "crono" and not G.autopiloto
        if not V4.sirve then return end
        if F.tiene("motor_ds") then j.skill = 1.05 elseif F.tiene("motor") then j.skill = 1.02 end
        if F.tiene("llantas") then j.pil = setmetatable({man = j.pil.man + 1, acel = j.pil.acel + 1}, {__index = j.pil}) end
        if F.tiene("defensa") then j.escudo = 9 end
    end

    -- ------------------------------------------------ X: BOMBA DOOMSITA, TURBO, BLOQUE y TORRETA
    V4.USABLES = {"bomba_ds", "turbo", "bloque", "torreta"}
    V4.NOMBRE_USO = {bomba_ds = "BOMBA DS", turbo = "TURBO", bloque = "BLOQUE", torreta = "TORRETA"}
    function V4.elegido()
        if not V4.sirve then return nil end
        for k = 0, 3 do
            local i = (V4.sel + k - 1) % 4 + 1
            if V4.FJ.cantidad(V4.USABLES[i]) > 0 then V4.sel = i; return V4.USABLES[i] end
        end
        return nil
    end
    function V4.cambiar()
        if G.estado ~= "carrera" or not V4.elegido() then return end
        V4.sel = V4.sel % 4 + 1
        V4.elegido()
        sonar("mover")
    end
    -- boton X (o E en la PC): primero lo de la FORJA; si no tienes nada, usa el objeto como siempre
    function V4.boton()
        if G.estado == "carrera" and V4.elegido() then V4.usar(); return true end
        return false
    end
    function V4.usar()
        local id, j = V4.elegido(), G.jugador
        if not id or G.cuenta > 0 or G.finT or V.cine or j.fin or j.fueraPos or j.giroGolpe > 0 then return end
        if id == "bomba_ds" then
            G.rayo, G.temblor = 0.35, 0.5
            for _, q in ipairs(G.corredores) do
                local d = q.dist - j.dist
                if q ~= j and d > -2500 and d < 9000 then golpear(q, "giro") end
            end
            for _, o in ipairs(G.objs) do
                if o.tipo == "pedrusco" and math.abs(o.dist - j.dist) < 12000 then V4.romper(o, j)
                elseif o.tipo == "meteoro" or o.tipo == "crater" then o.vida = 0 end
            end
            sonar("boom")
            aviso("BOMBA DOOMSITA!", C.rosa, 1)
        elseif id == "turbo" then
            j.turbo = math.max(j.turbo, 2)
            sonar("turbo")
        elseif id == "bloque" then
            G.objs[#G.objs + 1] = {tipo = "bloque", dist = j.dist - 420, x = j.x, z = 0, vida = 40, t = 0, dueno = j}
            sonar("soltar")
            if MX.LG then MX.LG.sumar("bloques", 1) end
        else
            if V4.torT > 0 then sonar("no"); return end
            V4.torT, V4.torC, j.armado = 15, 0.4, true
            sonar("escudo")
            if MX.LG then MX.LG.sumar("bloques", 1) end
        end
        V4.FJ.usar(id, 1)
        V4.elegido()
    end
    -- BLOQUE: el que choque se da un giro
    MX.MOVER_OBJ.bloque = function(o, dt) o.t = o.t + dt end
    MX.CHOQUE_OBJ.bloque = function(o)
        if o.vida <= 0 then return end
        for _, q in ipairs(G.corredores) do
            if not q.fueraPos and (q ~= o.dueno or o.t > 3) and math.abs(q.dist - o.dist) < 230 and math.abs(q.x - o.x) < 0.27 and (q.aire or 0) <= 0 then
                golpear(q, "giro")
                o.vida = 0
                sonar("choque", q)
                return
            end
        end
    end
    MX.DIBUJO_OBJ.bloque = function(o, sx, sy, ss, s, alfa)
        if sy <= s.clip then lg.setColor(0, 0, 0, 0.35 * alfa); dspr(S.sombra, sx, sy, 0, ss * 0.9, ss * 0.5, 12, 3) end
        dibujarSprite(V4.bloque, sx, sy, ss * 1.3, s.clip, alfa)
    end
    -- TORRETA montada en tu kart
    V4.efKart = MX.efectosKart
    MX.efectosKart = function(r, sx, sy, ss, salto, a)
        V4.efKart(r, sx, sy, ss, salto, a)
        if r.armado and not (V4.torT < 3 and math.floor(G.reloj * 8) % 2 == 0) then
            local y = sy - salto - 25 * ss
            lg.setColor(0.07, 0.07, 0.1, a); rect(sx - 6 * ss, y - 1 * ss, 12 * ss, 7 * ss); rect(sx - 2.5 * ss, y - 7 * ss, 5 * ss, 7 * ss)
            lg.setColor(0.6, 0.62, 0.7, a); rect(sx - 5 * ss, y, 10 * ss, 5 * ss)
            lg.setColor(0.62, 0.2, 0.9, a); rect(sx - 1.5 * ss, y - 6 * ss, 3 * ss, 8 * ss)
            lg.setColor(1, 0.5, 0.8, a); rect(sx - 1 * ss, y + 2 * ss, 2 * ss, 2 * ss)
        end
    end
    -- LLAVE DE REPARAR: el primer golpe se arregla solo
    V4.golpearBase = golpear
    golpear = function(r, tipo)
        local pego = V4.golpearBase(r, tipo)
        if pego and tipo == "giro" and r.humano and V4.sirve and V4.FJ.cantidad("reparar") > 0 then
            V4.FJ.usar("reparar", 1)
            r.giroGolpe = 0
            r.v = math.max(r.v, VMAX * 0.75)
            r.escudo = math.max(r.escudo, 1.5)
            aviso("REPARADO!", C.verde, 0.9)
            sonar("listo")
        end
        return pego
    end

    -- ------------------------------------------------ cada cuadro de la carrera
    V4.actBase = actualizarCarrera
    actualizarCarrera = function(dt)
        V4.actBase(dt)
        if G.estado ~= "carrera" or V.cine then return end
        if V4.animT < 1.6 then V4.animT = V4.animT + dt end
        local d = V.doom
        if d then V4.lluT = 3 end
        if V4.lluT > 0 then V4.lluT = V4.lluT - dt; EV.lluvia(dt, d and 14 or 0) end   -- (sin DOOMSDAY no se mueve nada)
        if G.cuenta > 0 then return end
        local j = G.jugador
        if j.fin or j.fueraPos or G.finT then return end
        if d then
            V4.pedT = V4.pedT - dt
            if V4.pedT <= 0 then
                V4.pedT = 5 + rnd() * 3
                G.objs[#G.objs + 1] = {tipo = "pedrusco", dist = j.dist + 17000, x = (rnd() - 0.5) * 1.4, z = 0, vida = 30, t = 0}
            end
        end
        if G.modo ~= "crono" and j.dist > V4.cofreEn - 20000 then   -- el siguiente cofre (aparece lejos, en el horizonte)
            V4.ponerCofre(V4.tipoCofre(), math.max(V4.cofreEn, j.dist + 9000))
            V4.cofreEn = V4.cofreEn + V4.pasoCofre()
        end
        if V4.torT > 0 then
            V4.torT, V4.torC = V4.torT - dt, V4.torC - dt
            if V4.torT <= 0 then j.armado = nil end
            if V4.torC <= 0 then
                V4.torC = 2.5
                G.objs[#G.objs + 1] = {tipo = "plasma", dist = j.dist + 380, x = j.x, v = math.max(j.v, VMAX * 0.5) + VMAX * 0.7,
                    vida = 3.2, dueno = j, esc = 1.2, z = 0}
                sonar("plasma")
            end
        end
        if V4.sirve and V4.FJ.tiene("armadura_ds") then   -- ARMADURA DOOMSITA: escudo nuevo cada 25 segundos
            if j.escudo > 0 then V4.escT = 0
            else
                V4.escT = V4.escT + dt
                if V4.escT >= 25 then V4.escT = 0; j.escudo = 9; sonar("escudo"); aviso("ESCUDO DOOMSITA!", C.rosa, 0.9) end
            end
        end
    end
    V4.efBase = MX.dibujarEfectos
    MX.dibujarEfectos = function(P, tema, j)
        V4.efBase(P, tema, j)
        if V4.lluT > 0 then EV.dibujarLluvia(W, H); lg.setColor(1, 1, 1) end
    end
    V4.hudBase = MX.hud
    MX.hud = function(P, j)
        V4.hudBase(P, j)
        if V.cine or j.fin then return end
        if V4.animT < 1.6 then V4.dibujarCofreAbierto() end
        local id = V4.elegido()
        if id then   -- que tienes listo para X
            local n = V4.FJ.cantidad(id)
            local k = V4.sel * 100 + n + (usaTeclado and 5000 or 0)
            if k ~= V4.hudK then V4.hudK = k; V4.hudS = (usaTeclado and "E: " or "X: ") .. V4.NOMBRE_USO[id] .. " " .. n end
            textoS(V4.hudS, 4, H - 44, 0.85, C.rosa)
        end
    end

    -- ------------------------------------------------ fin de la carrera: TUERCAS para la FORJA
    V4.finBase = MX.finCarrera
    MX.finCarrera = function(res)
        V4.finBase(res)
        local l = G.lugarJugador or 8
        local n = (G.modo == "crono") and 1 or (l == 1 and 4 or (l <= 3 and 3 or 2))
        V4.darTuercas(n)
        local nov = G.novedades or {}
        G.novedades = nov
        table.insert(nov, 1, "TUERCAS: +" .. V4.tuercasCarrera .. ". USALAS EN LA FORJA")
    end
    function V4.revisarLogros(LG)
        local F = V4.FJ
        if not F then return end
        LG.progreso("forja_1", F.fabricadas or 0, 1)
        LG.progreso("forja_10", F.fabricadas or 0)
        if F.tiene("motor_ds") then LG.ganar("motor_ds") end
        if (save.copas[8][1] or 0) + (save.copas[8][2] or 0) + (save.copas[8][3] or 0) > 0 then LG.ganar("copa_ds") end
    end
end)()

-- ---------------------------------------------------------------- menus: renglon del titulo, PAUSA, GARAJE
;(function()
    local V4, EV = MX.V4, MX.V4.EV
    table.insert(MX.M3.PAUSA_OPS, #MX.M3.PAUSA_OPS, "FORJA")   -- antes de SALIR AL MENU
    -- en el titulo se turnan: cuanto le queda al DOOMSDAY, lo nuevo y lo de siempre
    function V4.lineaTitulo()
        local n = math.floor(G.reloj / 3) % 7
        if n % 2 == 0 then return EV.textoAviso(), EV.activo() and C.rojo or C.gris end
        return V4.NOVEDADES[(n + 1) / 2], C.naranja
    end
    V4.accionBase = MX.accion
    MX.accion = function(a)
        if G.estado == "garaje" then
            if a == "objeto" then sonar("ok"); V4.FJ.pantalla(); return end
            local pin = MX.PINTURAS[G.sel]
            if (a == "aceptar" or a == "start") and pin and pin.forja and not save.pinturas[G.sel] then
                sonar("no"); MX.msgGaraje = "OPRIME X: FORJA"; MX.msgGarajeT = G.reloj + 2.5
                return
            end
        end
        return V4.accionBase(a)
    end
end)()

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
MX.V4.ICONO = {}
;(function()
    local g, V4 = love.graphics, MX.V4
    local I = V4.ICONO
    local CH, DS, DS2 = {0.62, 0.64, 0.72}, {0.62, 0.2, 0.9}, {1, 0.2, 0.35}
    local NEG, BLA, AMA = {0.16, 0.16, 0.22}, {1, 1, 1}, {1, 0.85, 0.3}
    local function r(c, x, y, w, h) g.setColor(c[1], c[2], c[3]); g.rectangle("fill", x, y, w, h) end
    local function motor(x, y, c1, c2)
        r(NEG, x + 1, y + 4, 14, 10); r(c1, x + 2, y + 5, 12, 8); r(c2, x + 3, y + 2, 3, 4); r(c2, x + 7, y + 2, 3, 4); r(c2, x + 11, y + 2, 2, 4)
        r(NEG, x + 4, y + 8, 8, 1); r(NEG, x + 4, y + 10, 8, 1); r(BLA, x + 2, y + 5, 12, 1)
    end
    I.motor = function(x, y) motor(x, y, CH, AMA) end
    I.motor_ds = function(x, y)
        g.setColor(0.8, 0.2, 1, 0.3 + 0.15 * math.sin(G.reloj * 5)); g.circle("fill", x + 8, y + 8, 8, 12)
        motor(x, y, DS, DS2)
    end
    I.llantas = function(x, y)
        g.setColor(0.16, 0.16, 0.22); g.circle("fill", x + 8, y + 8, 7, 14)
        g.setColor(0.62, 0.64, 0.72); g.circle("fill", x + 8, y + 8, 4, 12)
        g.setColor(1, 0.85, 0.3); g.circle("fill", x + 8, y + 8, 1.5, 8)
        for k = 0, 3 do r(CH, x + 7 + ((k == 1 and 6) or (k == 3 and -6) or 0), y + 7 + ((k == 0 and -6) or (k == 2 and 6) or 0), 2, 2) end
    end
    local function escudo(x, y, c1, c2)
        g.setColor(c1[1], c1[2], c1[3]); g.polygon("fill", x + 2, y + 2, x + 14, y + 2, x + 14, y + 9, x + 8, y + 15, x + 2, y + 9)
        r(c2, x + 7, y + 4, 2, 8); g.setColor(1, 1, 1, 0.45); g.rectangle("fill", x + 3, y + 3, 2, 6)
    end
    I.defensa = function(x, y) escudo(x, y, CH, NEG) end
    I.armadura_ds = function(x, y) escudo(x, y, DS, DS2) end
    I.bomba_ds = function(x, y)
        g.setColor(DS[1], DS[2], DS[3]); g.circle("fill", x + 8, y + 10, 5.5, 12)
        r(NEG, x + 7, y + 2, 2, 3); r(AMA, x + 9, y + 1, 2, 2); g.setColor(1, 0.7, 1); g.rectangle("fill", x + 5, y + 7, 2, 2)
    end
    I.turbo = function(x, y)
        r(DS2, x + 5, y + 4, 6, 9); r(CH, x + 6, y + 2, 4, 2); r(BLA, x + 6, y + 6, 4, 4); r(AMA, x + 6, y + 13, 4, 2)
    end
    I.reparar = function(x, y)
        g.setColor(0.62, 0.64, 0.72); g.setLineWidth(3); g.line(x + 5, y + 12, x + 11, y + 5); g.setLineWidth(1)
        r(CH, x + 9, y + 2, 2, 4); r(CH, x + 12, y + 4, 3, 2); r(CH, x + 2, y + 11, 4, 4); r(NEG, x + 3, y + 12, 2, 2)
    end
    I.bloque = function(x, y)
        for f = 0, 2 do
            for c = 0, 1 do r({0.8, 0.3, 0.2}, x + 1 + c * 7 + (f % 2) * 1, y + 3 + f * 4, 6, 3) end
        end
    end
    I.torreta = function(x, y)
        r(NEG, x + 2, y + 10, 12, 4); r(CH, x + 3, y + 8, 10, 4); r(DS, x + 5, y + 5, 6, 4); r(BLA, x + 7, y + 1, 2, 5)
    end
    I.amuleto = function(x, y)
        g.setColor(1, 0.85, 0.3); g.line(x + 4, y + 1, x + 8, y + 6, x + 12, y + 1)
        g.setColor(DS[1], DS[2], DS[3]); g.polygon("fill", x + 8, y + 5, x + 13, y + 10, x + 8, y + 15, x + 3, y + 10)
        g.setColor(1, 0.7, 1); g.rectangle("fill", x + 7, y + 8, 2, 2)
    end
    I.pint_ds = function(x, y)
        r(NEG, x + 3, y + 4, 10, 10); r(CH, x + 4, y + 5, 8, 8); r({1, 0.45, 0.1}, x + 4, y + 8, 8, 5); r({0.45, 0.2, 0.85}, x + 4, y + 8, 4, 5)
        r(CH, x + 4, y + 2, 8, 1)
    end
    I.vender = function(x, y)
        g.setColor(1, 0.85, 0.25); g.circle("fill", x + 10, y + 10, 5, 12)
        r(BLA, x + 9, y + 7, 2, 6); r(CH, x + 1, y + 2, 6, 5); r(NEG, x + 3, y + 3, 2, 2)
    end
    V4.RECETAS = {
        {id = "motor", nombre = "MOTOR DE TUERCAS", cat = "MOTORES", txt = "TU KART CORRE 2% MAS",
         costo = {tuercas = 6, monedas = 60}},
        {id = "motor_ds", nombre = "MOTOR DOOMSITA", cat = "MOTORES", txt = "TU KART CORRE 5% MAS",
         costo = {doomsita = 30, tuercas = 12}, requiere = "motor"},
        {id = "llantas", nombre = "LLANTAS CON PICOS", cat = "MOTORES", txt = "GIRA Y ARRANCA MEJOR",
         costo = {tuercas = 5, monedas = 50}},
        {id = "defensa", nombre = "DEFENSA DE METAL", cat = "ARMADURAS", txt = "EMPIEZAS CON ESCUDO",
         costo = {tuercas = 5, monedas = 60}},
        {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "ESCUDO NUEVO CADA 25 SEG",
         costo = {doomsita = 25, tuercas = 10}, requiere = "defensa"},
        {id = "bomba_ds", nombre = "BOMBA DOOMSITA", cat = "MUNICION", txt = "X: TUMBA A TODOS LOS DE CERCA",
         costo = {doomsita = 10, tuercas = 2}, cuantos = 3, max = 9},
        {id = "turbo", nombre = "TANQUE DE TURBO", cat = "MUNICION", txt = "X: TURBO LARGO DE 2 SEG",
         costo = {tuercas = 2, monedas = 30}, cuantos = 3, max = 9},
        {id = "reparar", nombre = "LLAVE DE REPARAR", cat = "MUNICION", txt = "ARREGLA SOLA UN GOLPE",
         costo = {tuercas = 3, monedas = 40}, cuantos = 2, max = 4},
        {id = "bloque", nombre = "BLOQUES DE LADRILLO", cat = "BLOQUES", txt = "X: DEJA UN MURO ATRAS DE TI",
         costo = {tuercas = 2, monedas = 20}, cuantos = 4, max = 12},
        {id = "torreta", nombre = "TORRETA DE KART", cat = "BLOQUES", txt = "X: DISPARA SOLA 15 SEG",
         costo = {tuercas = 8, monedas = 60}, cuantos = 2, max = 6},
        {id = "amuleto", nombre = "AMULETO DE COFRES", cat = "OBJETOS", txt = "SALEN EL DOBLE DE COFRES",
         costo = {doomsita = 15, tuercas = 5}},
        {id = "pint_ds", nombre = "PINTURA PLANETARIA", cat = "OBJETOS", txt = "PINTURA QUE SOLO SE FABRICA",
         costo = {doomsita = 20, tuercas = 6}},
        {id = "vender", nombre = "VENDER 5 TUERCAS", cat = "OBJETOS", txt = "TE PAGAN 40 MONEDAS",
         costo = {tuercas = 5}, repetir = true},
    }
    for _, rc in ipairs(V4.RECETAS) do rc.icono = I[rc.id] end
    function V4.alFabricar(id)
        if id == "vender" then
            save.monedas = math.min(999999, save.monedas + 40)
            MX.stat("monedasTot", 40)
        elseif id == "pint_ds" then
            save.pinturas[V4.PIN_FORJA] = true
            save.pintura[save.piloto] = V4.PIN_FORJA
        end
        for k, u in ipairs(V4.USABLES) do if u == id then V4.sel = k end end   -- lo que acabas de hacer queda listo
        guardar()
    end
    V4.FJ = require("forja")
    V4.FJ.iniciar({
        juego = "kartsmaximot", ancho = W, alto = H,
        materiales = {
            {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = C.rosa,
             tener = function() return save and save.doomsitas or 0 end,
             gastar = function(n) save.doomsitas = math.max(0, (save.doomsitas or 0) - n) end},
            {id = "tuercas", nombre = "TUERCAS", corto = "TUERCAS", col = {0.62, 0.64, 0.72}},   -- las guarda la FORJA
            {id = "monedas", nombre = "MONEDAS", corto = "MONEDAS", col = C.oro,
             tener = function() return save and save.monedas or 0 end,
             gastar = function(n) save.monedas = math.max(0, save.monedas - n) end},
        },
        recetas = V4.RECETAS,
        sonarMenu = function() sonar("mover") end,
        alFabricar = V4.alFabricar,
        colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
    })
    V4.FJ.enganchar()
end)()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "KARTS MAXIMOT", guardar = function() if save then guardar() end end})
