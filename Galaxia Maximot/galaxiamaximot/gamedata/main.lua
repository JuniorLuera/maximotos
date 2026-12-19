-- =====================================================================
-- GALAXIA MAXIMOT  -  juego de naves original para maximotOS (LOVE 11.x)
-- =====================================================================
-- Modos:   INFINITO  cada 30 seg sube la dificultad y sueltan mas mejoras
--          NIVELES   15 niveles con oleadas y un jefe al final de cada uno
-- Subes de nivel con experiencia (y con el tiempo) y eliges una mejora:
--          disparo extra, ayudantes, laser, misiles, iman, escudo...
-- Cada jefe da una LLAVE. Las llaves abren COFRES con naves, canones,
-- municiones y perks. En el HANGAR eliges con que jugar.
--
-- MaximotOS (ideas de Maximo, dic 2026): INFINITO DIFICIL (boton Y en JUGAR), 6 naves nuevas,
--          muchos mas objetos de armas, prestigio hasta 30, talentos con muchos mas niveles,
--          y cada arma EVOLUCIONA (P5 y P15) con nombre, color y poder nuevo.
-- MaximotOS (dic 2026, Maximo pidio "muchisimo contenido"): MUNDO 2 - NEBULOSA OSCURA (planetas 16 a 20,
--          se abre al ganar el planeta 15), 5 enemigos nuevos, armas SIERRA, BUMERAN y LANZALLAMAS,
--          objetos TORRETA y ORBITAS, y el jefe HIDRA DEL VACIO (3 cabezas). Todo en el bloque "MUNDO 2".
-- (3.0) ACTUALIZACION 3.0 DOOMSDAY: agujero negro, ejercito de invasores y NAVE NODRIZA; nave HORIZONTE,
--          objetos NOVA y PUNTOS X2, enemigo RELAMPAGO, ANILLO ESTELAR, talento FAMA, LLUVIA DE ORO.
--          Todo en el bloque "ACTUALIZACION 3.0" al final del archivo (tabla V3).
-- (4.0) ACTUALIZACION 4.0 DOOMSDAY, CHOQUE DE PLANETAS: FORJA, cofres nuevos, PEDRUSCO y NAVE METEORA
--          (bloque "ACTUALIZACION 4.0" al final, tabla K.V4).
--
-- Consola: cruceta/stick mover, A disparar/aceptar, B bomba/atras,
--          Start pausa, Select+Start salir
-- PC:      WASD o flechas mover, espacio/Z/J disparar/aceptar, Q/X/K bomba/atras,
--          Enter pausa, Esc atras
-- =====================================================================

local W, H = 200, 200
local canvas
local escala, offX, offY = 4, 0, 0
local rnd = love.math.random
-- ajustes y estado interno juntos (Lua permite maximo 200 variables locales en el archivo)
local K = {}

-- ------------------------------------------------------------------ colores
local C = {
    fondo    = {0.07, 0.07, 0.12},
    panel    = {0.12, 0.12, 0.2},
    blanco   = {1, 1, 1},
    gris     = {0.55, 0.55, 0.65},
    oscuro   = {0.3, 0.3, 0.4},
    rojo     = {1, 0.23, 0.23},
    naranja  = {1, 0.62, 0.11},
    amarillo = {1, 0.91, 0.23},
    verde    = {0.23, 0.82, 0.44},
    azul     = {0.23, 0.55, 1},
    morado   = {0.61, 0.36, 1},
    rosa     = {1, 0.4, 0.8},
    cian     = {0.3, 0.95, 1},
}
local ARCOIRIS = {C.rojo, C.naranja, C.amarillo, C.verde, C.azul, C.morado}

local function color(c, a) love.graphics.setColor(c[1], c[2], c[3], a or 1) end

-- ------------------------------------------------------------------ fuente pixel 3x5
local GLIFOS = {
    A={"010","101","111","101","101"}, B={"110","101","110","101","110"}, C={"011","100","100","100","011"},
    D={"110","101","101","101","110"}, E={"111","100","110","100","111"}, F={"111","100","110","100","100"},
    G={"011","100","101","101","011"}, H={"101","101","111","101","101"}, I={"111","010","010","010","111"},
    J={"001","001","001","101","010"}, K={"101","101","110","101","101"}, L={"100","100","100","100","111"},
    M={"10001","11011","10101","10001","10001"}, N={"1001","1101","1011","1001","1001"}, O={"010","101","101","101","010"},
    P={"110","101","110","100","100"}, Q={"010","101","101","110","011"}, R={"110","101","110","101","101"},
    S={"011","100","010","001","110"}, T={"111","010","010","010","010"}, U={"101","101","101","101","111"},
    V={"101","101","101","101","010"}, W={"10001","10001","10101","11011","10001"}, X={"101","101","010","101","101"},
    Y={"101","101","010","010","010"}, Z={"111","001","010","100","111"},
    ["0"]={"111","101","101","101","111"}, ["1"]={"010","110","010","010","111"}, ["2"]={"110","001","010","100","111"},
    ["3"]={"110","001","010","001","110"}, ["4"]={"101","101","111","001","001"}, ["5"]={"111","100","110","001","110"},
    ["6"]={"011","100","111","101","111"}, ["7"]={"111","001","010","010","010"}, ["8"]={"111","101","111","101","111"},
    ["9"]={"111","101","111","001","110"}, ["."]={"000","000","000","000","010"}, ["!"]={"010","010","010","000","010"},
    ["-"]={"000","000","111","000","000"}, [":"]={"000","010","000","010","000"}, ["x"]={"000","101","010","101","000"},
    ["+"]={"000","010","111","010","000"}, ["/"]={"001","001","010","100","100"}, ["%"]={"101","001","010","100","101"},
    [","]={"000","000","000","010","100"}, ["?"]={"110","001","010","000","010"}, [">"]={"100","010","001","010","100"},
    ["<"]={"001","010","100","010","001"}, [" "]={"000","000","000","000","000"},
}

local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end

-- letras que no estan en la fuente: minuscula -> mayuscula, otras -> espacio (con memoria)
K.cacheTexto, K.nCacheTexto = {}, 0
local function normalizar(s)
    local r = K.cacheTexto[s]
    if r then return r end
    r = (s:gsub(".", function(ch)
        if GLIFOS[ch] then return ch end
        local u = ch:upper()
        return GLIFOS[u] and u or " "
    end))
    if K.nCacheTexto > 3000 then K.cacheTexto, K.nCacheTexto = {}, 0 end
    K.cacheTexto[s] = r; K.nCacheTexto = K.nCacheTexto + 1
    return r
end

-- TEXTO HD: el juego se dibuja a la resolucion real de la pantalla (RES veces 200x200)
local RES = 1
local usaTeclado = false
-- fuente ARCADE 5x7 (propia del juego): cada letra en 7 filas, "#" = punto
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

-- la fuente arcade se dibuja con puntos de 0.75 (pantalla 800x800: cada punto = 3x3 pixeles)
local FUENTE7
function K.punto(t) return (t or 1) * math.max(1, math.floor(0.75 * RES + 0.5)) / RES end
local function crearFuente7()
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
    FUENTE7 = love.graphics.newImageFont(img, table.concat(orden), 1)
    FUENTE7:setFilter("nearest", "nearest")
end
K.anchos, K.nAnchos, K.anchosRES = {}, 0, 0   -- (4.0) el ancho de cada texto se mide una sola vez
local function textoAncho(s, t)
    if K.anchosRES ~= RES or K.nAnchos > 1500 then K.anchos, K.nAnchos, K.anchosRES = {}, 0, RES end
    if s == nil then s = "nil" end
    local w0 = K.anchos[s]
    if not w0 then w0 = K.medirTexto(s, 1); K.anchos[s] = w0; K.nAnchos = K.nAnchos + 1 end
    t = t or 1
    if t == 1 then return w0 end
    if RES >= 3 and FUENTE7 then return w0 / K.punto(1) * K.punto(t) end
    return w0 * t
end
function K.medirTexto(s, t)   -- (4.0) (antes) esto era textoAncho: media letra por letra en cada cuadro
    s = tostring(s)
    if RES >= 3 and FUENTE7 then return math.max(0, FUENTE7:getWidth(normalizar(s)) - 1) * K.punto(t) end
    local w = 0
    for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
    return math.max(0, w - 1) * (t or 1)
end

-- OPTIMIZACION: la fuente pixel se convierte una vez en una imagen (ImageFont);
-- asi cada texto es una sola llamada en vez de un rectangulo por cada punto
local FUENTE
local function crearFuente()
    local orden = {}
    for ch in pairs(GLIFOS) do orden[#orden + 1] = ch end
    table.sort(orden)
    local ancho = 1
    for _, ch in ipairs(orden) do ancho = ancho + #GLIFOS[ch][1] + 1 end
    local img = love.image.newImageData(ancho, 5)
    local x = 0
    local function separador() for yy = 0, 4 do img:setPixel(x, yy, 1, 0, 1, 1) end; x = x + 1 end
    separador()
    for _, ch in ipairs(orden) do
        local g = GLIFOS[ch]
        for f = 1, 5 do
            for c = 1, #g[f] do
                if g[f]:sub(c, c) == "1" then img:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
            end
        end
        x = x + #g[1]
        separador()
    end
    FUENTE = love.graphics.newImageFont(img, table.concat(orden), 1)
    FUENTE:setFilter("nearest", "nearest")
end


local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    x = math.floor(x); y = math.floor(y)
    if RES >= 3 and FUENTE7 then
        if love.graphics.getFont() ~= FUENTE7 then love.graphics.setFont(FUENTE7) end
        -- 7 puntos de alto centrados en el espacio de 5 de la fuente vieja
        local p = K.punto(t)
        local yy = math.floor((y + (5 * t - 7 * p) / 2) * RES + 0.5) / RES
        love.graphics.print(normalizar(s), x, yy, 0, p, p)
        return
    end
    if FUENTE then
        if love.graphics.getFont() ~= FUENTE then love.graphics.setFont(FUENTE) end
        love.graphics.print(normalizar(s), x, y, 0, t, t)
        return
    end
    for i = 1, #s do
        local ch = s:sub(i, i)
        local g = glifo(ch)
        local ancho = #g[1]
        for f = 1, 5 do
            local fila = g[f]
            for c = 1, ancho do
                if fila:sub(c, c) == "1" then
                    love.graphics.rectangle("fill", x + (c - 1) * t, y + (f - 1) * t, t, t)
                end
            end
        end
        x = x + (ancho + 1) * t
    end
end

local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end

local function textoArcoiris(s, y, t, ondula)
    local x = math.floor((W - textoAncho(s, t)) / 2)
    local tm = love.timer.getTime()
    for i = 1, #s do
        local dy = ondula and math.floor(math.sin(tm * 3 + i) * 2) or 0
        local ch = s:sub(i, i)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + ((RES >= 3 and FUENTE7) and (textoAncho(ch, t) + K.punto(t)) or (#glifo(ch)[1] + 1) * t)
    end
end

-- ------------------------------------------------------------------ sprites
local PAL = {
    w = C.blanco, g = C.gris, r = C.rojo, o = C.naranja, y = C.amarillo,
    v = C.verde, a = C.azul, m = C.morado, p = C.rosa, c = C.cian,
    -- tonos oscuros (sombra) para dar volumen a los sprites
    W = {0.72, 0.75, 0.86}, G = {0.32, 0.32, 0.42}, R = {0.62, 0.1, 0.16}, O = {0.72, 0.36, 0.05},
    Y = {0.78, 0.6, 0.1}, V = {0.1, 0.5, 0.26}, A = {0.12, 0.28, 0.66}, M = {0.38, 0.2, 0.7},
    P = {0.66, 0.2, 0.5}, C = {0.1, 0.58, 0.68},
}

--[[ antes: sprite sin borde
local function crearSprite(mapa)
    local h, w = #mapa, 0
    for _, fila in ipairs(mapa) do w = math.max(w, #fila) end
    local img = love.image.newImageData(w, h)
    for y = 1, h do
        for x = 1, #mapa[y] do
            local col = PAL[mapa[y]:sub(x, x)]
            if col then img:setPixel(x - 1, y - 1, col[1], col[2], col[3], 1) end
        end
    end
    local im = love.graphics.newImage(img)
    im:setFilter("nearest", "nearest")
    return im
end
]]
-- MaximotOS: cada sprite lleva un BORDE oscuro de 1 punto (se ve mucho mejor sobre los fondos de colores)
-- y una SILUETA blanca para el destello cuando le pegas (K.BLANCO[imagen]).
K.BLANCO = {}
K.BORDE = {0.03, 0.02, 0.08}
local function crearSprite(mapa, sinBorde)
    local h, w = #mapa, 0
    for _, fila in ipairs(mapa) do w = math.max(w, #fila) end
    local m = sinBorde and 0 or 1
    local img = love.image.newImageData(w + 2 * m, h + 2 * m)
    local sil = love.image.newImageData(w + 2 * m, h + 2 * m)
    local lleno = {}
    for y = 1, h do
        for x = 1, #mapa[y] do
            local col = PAL[mapa[y]:sub(x, x)]
            if col then
                img:setPixel(x - 1 + m, y - 1 + m, col[1], col[2], col[3], 1)
                sil:setPixel(x - 1 + m, y - 1 + m, 1, 1, 1, 1)
                lleno[(y + m) * 1000 + x + m] = true
            end
        end
    end
    if m == 1 then
        -- borde: los puntos vacios que tocan (arriba, abajo o de lado) un punto lleno
        for y = 1, h + 2 do
            for x = 1, w + 2 do
                local k = y * 1000 + x
                if not lleno[k] and (lleno[k - 1] or lleno[k + 1] or lleno[k - 1000] or lleno[k + 1000]) then
                    img:setPixel(x - 1, y - 1, K.BORDE[1], K.BORDE[2], K.BORDE[3], 1)
                    sil:setPixel(x - 1, y - 1, 1, 1, 1, 0.55)
                end
            end
        end
    end
    if K.TEX then K.TEX.sombrear(img, lleno, w, h, m) end   -- (texturas) luz arriba y sombra abajo/derecha
    local im = love.graphics.newImage(img)
    im:setFilter("nearest", "nearest")
    local blanco = love.graphics.newImage(sil)
    blanco:setFilter("nearest", "nearest")
    K.BLANCO[im] = blanco
    return im
end

local SPR = {}

-- ------------------------------------------------------------------ iconos del equipo (7x7)
local ICONO = {}

local function cargarIconos()
    local function i(mapa) return crearSprite(mapa) end
    ICONO.canon = {
        normal = i({"...y...", "..yyy..", "...y...", "..waw..", "..waw..", ".wwaww.", ".g...g."}),
        disperso = i({"y..y..y", ".y.y.y.", "..www..", "..waw..", ".wwaww.", "ww.a.ww", ".g...g."}),
        laser = i({"...c...", "...c...", "..cwc..", "...c...", "..waw..", ".wwaww.", ".g...g."}),
        misiles = i({"...w...", "..wrw..", "..www..", "..waw..", ".wwwww.", ".r.o.r.", "...o..."}),
    }
    ICONO.armadura = {
        chaleco = i({".g...g.", "ggg.ggg", "gvgggvg", "gvvgvvg", "gvvyvvg", "gvvgvvg", ".ggggg."}),
        ion = i({"ccccccc", "cwaaawc", "cwawawc", "cwaaawc", ".cwawc.", "..cwc..", "...c..."}),
        capa = i({".m...m.", ".mmymm.", "mmmmmmm", "mpmmmpm", "mpmmmpm", "mmm.mmm", "mm...mm"}),
        nucleo = i({"..ooo..", ".oyyyo.", "oyywyyo", "oywwwyo", "oyywyyo", ".oyyyo.", "..ooo.."}),
    }
    ICONO.municion = {
        normal = i({"...y...", "..yyy..", "..yyy..", "..ooo..", "..ooo..", "..ooo..", ".ggggg."}),
        perforante = i({"...w...", "...w...", "..www..", "..www..", "..ggg..", "..ggg..", ".ggggg."}),
        explosiva = i({"....y..", "...o...", "..rrr..", ".rrrrr.", ".rwrrr.", ".rrrrr.", "..rrr.."}),
        helada = i({"c..c..c", ".c.c.c.", "..ccc..", "cccwccc", "..ccc..", ".c.c.c.", "c..c..c"}),
    }
    ICONO.perk = {
        ninguno = i({"g.....g", ".g...g.", "..g.g..", "...g...", "..g.g..", ".g...g.", "g.....g"}),
        bombas = i({"....y..", "...o.y.", "..ggg..", ".ggggg.", ".gwggg.", ".ggggg.", "..ggg.."}),
        iman = i({"ww...ww", "rr...rr", "rr...rr", "rr...rr", "rrr.rrr", ".rrrrr.", "..rrr.."}),
        escudo = i({"..aaa..", ".a...a.", "a.w...a", "a.....a", "a.....a", ".a...a.", "..aaa.."}),
        suerte = i({".vv.vv.", "vvvvvvv", ".vvwvv.", "vvvvvvv", ".vv.vv.", "...v...", "....v.."}),
        revivir = i({".rr.rr.", "rrrrrrr", "rrrwrrr", "rrwwwrr", ".rrwrr.", "..rrr..", "...r..."}),
        sabio = i({"..yyy..", ".yywyy.", ".yyyyy.", ".yyyyy.", "..yyy..", "..ggg..", "..ggg.."}),
        criogeno = i({"c..y..c", ".c.w.c.", "..cwc..", "ywwywwy", "..cwc..", ".c.w.c.", "c..y..c"}),
    }
    -- MaximotOS: iconos de lo DIVINO SS nuevo
    ICONO.armadura.egida = i({"yyyyyyy", "ywwwwwy", "ywyyywy", "ywywywy", ".ywywy.", "..ywy..", "...y..."})
    ICONO.municion.estelar = i({"...w...", "..wyw..", "wwyyyww", ".yyyyy.", "..yoy..", ".yy.yy.", "y.....y"})
    -- MaximotOS: iconos del arma ONDA y de las municiones nuevas
    ICONO.canon.onda = i({".c...c.", "c.c.c.c", "...c...", "..waw..", "..waw..", ".wwaww.", ".g...g."})
    ICONO.municion.rebote = i({"v.....v", ".v...v.", "..v.v..", "...v...", "..ooo..", "..ooo..", ".ggggg."})
    ICONO.municion.chispa = i({"...ya..", "..ya...", ".yyyya.", "...ay..", "..ay...", "..ooo..", ".ggggg."})
end

-- dibuja el icono centrado en (cx, cy) con escala esc; false si no hay icono
local function dibujarIcono(cat, id, cx, cy, esc)
    local im = ICONO[cat] and ICONO[cat][id]
    if not im then return false end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(im, math.floor(cx - im:getWidth() * esc / 2), math.floor(cy - im:getHeight() * esc / 2), 0, esc, esc)
    return true
end

-- MaximotOS (Maximo pidio mejores sprites): las 20 naves redibujadas, mas grandes (11 puntos de ancho),
-- con sombra (MAYUSCULA), cabina brillante y fuego del motor ("o"). El golpe sigue siendo de 7x6.
function K.navesNuevas()
    local N = {
        maximot = {".....w.....", "....wcw....", "....wCw....", "...wwaww...", "...WwawW...", "r..wwaww..r",
                   "rR.WwwwW.Rr", "rRRwWcWwRRr", "RR.WWWWW.RR", "R...o.o...R"},
        halcon = {".....w.....", ".....c.....", "....cwc....", "....cwc....", "...cCaCc...", "..cC.a.Cc..",
                  ".cC..A..Cc.", "cC...w...Cc", "C...o.o...C"},
        tortuga = {"....vvv....", "..vvVwVvv..", ".vVvwvwvVv.", "vVGvVvVvGVv", "vvGVvwvVGvv", "VvvGVvVGvvV",
                   ".VvvVVVvvV.", "..GG.o.GG.."},
        fenix = {"o....y....o", "Oo..yry..oO", "OOo.rwr.oOO", ".OOorRroOO.", "..OorwroO..", "...ORrRO...",
                 "....OyO....", "...o.y.o..."},
        titan = {"....mmm....", "...mwwwm...", "G.mmMwMmm.G", "GmmMmmmMmmG", "GmawamawamG", "GMmmmmmmmMG",
                 "GGMmMmMmMGG", ".G.MM.MM.G.", ".G.o...o.G."},
        rayo = {".....y.....", "....yWy....", "....ywY....", "...yyaYy...", "..y.yaY.Y..", ".y..ywY..Y.",
                "y...YAY...Y", "....yYy....", ".....o....."},
        escarabajo = {"..A.....A..", "...A...A...", "...aaaaa...", "..aVvwvVa..", ".aVvvwvvVa.", "aaVvvwvvVaa",
                      "a.aVvwvVa.a", "..aaVVVaa..", ".a..o.o..a."},
        cometa = {".....w.....", "....wcw....", "...wcCcw...", "...cCwCc...", "..cCcwcCc..", "...CcwcC...",
                  "....CcC....", "..o..c..o..", ".o...o...o."},
        fantasma = {"....www....", "..wwwwwww..", ".wwWwwwWww.", ".wwmmwmmww.", ".wwmwwwmwW.", ".wwwwwwwwW.",
                    ".wwWwwwWwW.", ".wW.wWw.WW.", ".W..W.W..W."},
        dragon = {"V.........V", "vV...r...Vv", "vvV.rRr.Vvv", ".vvVrwrVvv.", "..vVrRrVv..", "...VRrRV...",
                  "....RrR....", "....R.R....", "...o...o..."},
        estrella = {".....y.....", ".....w.....", "....yYy....", "yyyyYwYyyyy", ".YyyywyyyY.", "..YyywyyY..",
                    "..YyY.YyY..", ".yY..o..Yy.", "yY.......Yy"},
        pulsar = {".....p.....", "....pcp....", "...pPcPp...", "..pP.w.Pp..", ".pP.pwp.Pp.", "pP..PcP..Pp",
                  "P...pwp...P", "....o.o...."},
        mantarraya = {".....a.....", "....aAa....", "...aawaa...", ".aaAawaAaa.", "aAaaaAaaaAa", "AaaAaMaAaaA",
                      ".A..aMa..A.", ".....o....."},
        tornado = {"...ccccc...", "..cwwwwwc..", ".cwCcccCwc.", "cwCwwwwwCwc", ".cCcwcwcCc.", "..cCcwcCc..",
                   "...cCcCc...", "....cCc....", "...o...o..."},
        trueno = {"......y....", ".....yY....", "....yaY....", "...yawY.a..", "..yYwwaYa..", ".yY.ywaYY..",
                  "yY..YawY...", "Y...aY.....", "...o.o....."},
        satelite = {".....w.....", "....wgw....", "aA..gwg..Aa", "aAA.gcg.AAa", "aAAggcggAAa", "aAA.gGg.AAa",
                    "aA..g.g..Aa", "....o.o...."},
        asteroide = {"...GgggG...", "..GgWggOG..", ".GggOgggOG.", "GggggrggggG", "GgOgrwrgOgG", ".GggggrggG.",
                     "..GgOggG...", "...o...o..."},
        minero = {".....w.....", "....wgw....", "....gWg....", "...yYgYy...", "..yYoooYy..", ".yYoyoyoYy.",
                  "yYoOoOoOoYy", "Y.oOo.oOo.Y", "...o...o..."},
        corona = {"..y..y..y..", "..yy.y.yy..", "..yyyyyyy..", "...yywyy...", "...yyryy...", "..yyyyyyy..",
                  ".yyywwwyyy.", "yyyYyyyYyyy", "y..Yo.oY..y"},
        supernova = {".....w.....", "....wyw....", "...ywcwy...", "m.yywcwyy.m", "myyyywyyyym", "mYyywcwyyYm",
                     ".mY.yWy.Ym.", "..m.yYy.m..", "....o.o...."},
    }
    for id, mapa in pairs(N) do SPR[id] = crearSprite(mapa) end
    -- bala enemiga: bolita con borde rojo oscuro y centro blanco (se ve clara sobre cualquier fondo)
    SPR.balaEnemiga = crearSprite({".PpP.", "PpwpP", "pwwwp", "PpwpP", ".PpP."}, true)
    SPR.balaEnemiga2 = crearSprite({".RrR.", "RrprR", "rpwpr", "RrprR", ".RrR."}, true)
    -- corazon y bomba del HUD
    SPR.corazon = crearSprite({"rr.rr", "rwrrr", "rrrrr", ".rrr.", "..r.."})
    SPR.bomba = crearSprite({"...y.", "..o..", ".ggg.", "gwggg", "ggggg", ".ggg."})
end

local function cargarSprites()
    -- naves: cada una con un tono oscuro (letra MAYUSCULA) para dar volumen y brillo blanco arriba
    --[[ antes: naves de 9 puntos (ahora se dibujan mas grandes y detalladas en K.navesNuevas)
    SPR.maximot = crearSprite({
        "....w....",
        "...wcw...",
        "...wAw...",
        "..wwaww..",
        ".rWwawWr.",
        "rRwcwcwRr",
        "rR.WWW.Rr",
        "R..o.o..R",
    })
    SPR.halcon = crearSprite({
        "....c....",
        "....w....",
        "...cwc...",
        "..cCwCc..",
        ".cC.a.Cc.",
        "cC..A..Cc",
        "C...o...C",
    })
    SPR.tortuga = crearSprite({
        "...vvvvv...",
        "..vwVvVwv..",
        ".vVvvVvvVv.",
        "vvGvVwVvGvv",
        "VvGvvVvvGvV",
        ".VvVo.oVvV.",
        "..V.....V..",
    })
    SPR.fenix = crearSprite({
        "....y....",
        "...yry...",
        "o..rRr..o",
        "Oo.rwr.oO",
        "OoorRrooO",
        ".OorRroO.",
        "..o.y.o..",
    })
    SPR.titan = crearSprite({
        "....mmm....",
        "...mmwmm...",
        "..mMmwmMm..",
        "GmmMmmmMmmG",
        "GmmawamMmmG",
        "GMmmmmmmmMG",
        ".G.Mm.mM.G.",
        ".G.o...o.G.",
    })
    SPR.rayo = crearSprite({
        "....y....",
        "...ywy...",
        "...yaY...",
        "..y.w.Y..",
        ".y..w..Y.",
        "y...A...Y",
        "....o....",
    })
    SPR.escarabajo = crearSprite({
        "..A...A..",
        "...aaa...",
        "..aVvVa..",
        ".aVvwvVa.",
        "aVvvwvvVa",
        ".aVVvVVa.",
        "a.A.o.A.a",
    })
    SPR.cometa = crearSprite({
        "....w....",
        "...wcw...",
        "..wcCcw..",
        "..cCwCc..",
        "...CcC...",
        "..o.c.o..",
        ".o..o..o.",
    })
    SPR.fantasma = crearSprite({
        "...www...",
        "..wwwwW..",
        ".wwmwmwW.",
        ".wwwwwwW.",
        ".wwWwWwW.",
        ".wwgwgwW.",
        ".W.w.W.W.",
    })
    SPR.dragon = crearSprite({
        ".V.....V.",
        "vV..r..Vv",
        "vvVrRrVvv",
        ".vVrwrVv.",
        "..VrRrV..",
        "...RrR...",
        "...o.o...",
    })
    SPR.estrella = crearSprite({
        "....y....",
        "....w....",
        "...yYy...",
        "yyyYwYyyy",
        ".YyywyyY.",
        "..YyyyY..",
        ".yY.o.Yy.",
        "yY.....Yy",
    })
    SPR.pulsar = crearSprite({
        "....p....",
        "...pcp...",
        "..pPcPp..",
        ".pP.w.Pp.",
        "pP.pwp.Pp",
        "P..PpP..P",
        "...o.o...",
    })
    ]]
    SPR.ayudante = crearSprite({
        "..c..",
        ".cwc.",
        "cCwCc",
        "C.o.C",
    })
    -- enemigos
    SPR.bicho = crearSprite({
        ".v.....v.",
        "..V...V..",
        ".vVvvvVv.",
        "vVwrvrwVv",
        "vvVvvvVvv",
        "V.v...v.V",
        "..V...V..",
    })
    SPR.zigzag = crearSprite({
        "..ppp..",
        ".pPpPp.",
        "pwPpPwp",
        "PpppppP",
        ".P.p.P.",
        "P.....P",
    })
    SPR.tirador = crearSprite({
        "...o...",
        "..oYo..",
        ".oywyo.",
        "OoooooO",
        "O.oOo.O",
        "...O...",
    })
    SPR.kamikaze = crearSprite({
        "R.....R",
        "rR...Rr",
        ".rrwrr.",
        "..rRr..",
        "...R...",
    })
    -- MaximotOS: sprites de los enemigos nuevos
    SPR.divisor = crearSprite({
        "..y...y..",
        "...Y.Y...",
        ".yyyyyyy.",
        "yYwyYywYy",
        "yyyyYyyyy",
        ".Y.yYy.Y.",
        "Y..Y.Y..Y",
        "...Y.Y...",
    })
    SPR.mini = crearSprite({
        "y...y",
        ".yYy.",
        "ywYwy",
        ".Y.Y.",
    })
    SPR.escudero = crearSprite({
        "ccccccccc",
        "cCcCcCcCc",
        ".aaaaaaa.",
        "aAwaAawAa",
        "aaaaAaaaa",
        ".A.aAa.A.",
        "..A...A..",
    })
    SPR.orbitador = crearSprite({
        "...ggg...",
        ".gGpppGg.",
        ".gpPwPpg.",
        "gpPwwwPpg",
        "gpPwwwPpg",
        "gpPPwPPpg",
        ".gpPPPpg.",
        ".gGpppGg.",
        "...ggg...",
    })
    SPR.ovni = crearSprite({
        "....www....",
        "...wcccw...",
        ".YyyyyyyyY.",
        "YyrYyoYryyY",
        ".YYYYYYYYY.",
        "..o..o..o..",
    })
    SPR.meteoro = crearSprite({
        "..GGG..",
        ".GgWgG.",
        "GgggGgG",
        "GgGgggG",
        "GggggOG",
        ".GgOoG.",
        "..GoG..",
    })
    SPR.tanque = crearSprite({
        "..mmmmmmm..",
        ".mMmmmmmMm.",
        "mmwwmMmwwmm",
        "mmwamMmwamm",
        "MmmmmmmmmmM",
        "M.mM.m.Mm.M",
        "M..M...M..M",
    })
    SPR.jefe = crearSprite({
        "......rrrrrrrrr......",
        "....rrrrrrrrrrrrr....",
        "...rrooooooooooorr...",
        "..rrooyyyyyyyyyoorr..",
        ".rrooywwyyyyywwyoorr.",
        "rrrooywwyyyyywwyoorrr",
        "rrroooyyyyyyyyyooorrr",
        "rr.rrooooooooooorr.rr",
        "r...rrr.rrrrr.rrr...r",
        "r....r...r.r...r....r",
        ".........r.r.........",
    })
    -- jefes: 3 formas que cambian de color en cada capitulo
    local formas = {
        {mapa = {
            "......rrrrrrrrr......",
            "....rrrrrrrrrrrrr....",
            "...rrooooooooooorr...",
            "..rrooyyyyyyyyyoorr..",
            ".rrooywwyyyyywwyoorr.",
            "rrrooywwyyyyywwyoorrr",
            "rrroooyyyyyyyyyooorrr",
            "rr.rrooooooooooorr.rr",
            "r...rrr.rrrrr.rrr...r",
            "r....r...r.r...r....r",
            ".........r.r.........",
        }, letra = "r"},
        {mapa = {
            "........ppppp........",
            ".....ppppppppppp.....",
            "...ppppwwwwwwwpppp...",
            "..pppwwwaaaaawwwppp..",
            ".ppppwwaaayaaawwpppp.",
            ".ppppwwwaaaaawwwpppp.",
            "..pppppwwwwwwwppppp..",
            "...p.p.ppppppp.p.p...",
            "..p..p..p...p..p..p..",
            ".p...p..p...p..p...p.",
            "p....p...p.p...p....p",
        }, letra = "p"},
        {mapa = {
            "g........ggg........g",
            "gg......gmmmg......gg",
            "ggg...gmmmmmmmg...ggg",
            ".gggggmmwmmmwmmggggg.",
            "..ggmmmwwmmmwwmmmgg..",
            "...gmmmmmmmmmmmmmg...",
            "....gmmmrmmmrmmmg....",
            ".....ggmmmmmmmgg.....",
            "......g.g.g.g.g......",
            ".....g..g.g.g..g.....",
            "....g...g...g...g....",
        }, letra = "m"},
    }
    local coloresJefe = {"v", "p", "o", "a", "r", "c", "m", "y", "g"}
    SPR.jefes = {}
    for n = 1, 9 do
        local f = formas[(n - 1) % 3 + 1]
        local mapa = {}
        for i, fila in ipairs(f.mapa) do mapa[i] = (fila:gsub(f.letra, coloresJefe[n])) end
        SPR.jefes[n] = crearSprite(mapa)
    end
    SPR.jefe = SPR.jefes[1]
    SPR.rey = crearSprite({
        "......y...y...y...y...y......",
        "......yy.yyy.yyy.yyy.yy......",
        "......yyyyyyyyyyyyyyyyy......",
        "....mmmmmmmmmmmmmmmmmmmmm....",
        "..mmmmmwwwmmmmmmmmmwwwmmmmm..",
        ".mmmmmwrrwwmmmmmmmwwrrwmmmmm.",
        "mmmmmmwwwmmmmmmmmmmmwwwmmmmmm",
        "mmgmmmmmmmmmmmmmmmmmmmmmmmgmm",
        "mmggmmmmmmrrrrrrrrrmmmmmmggmm",
        ".mmggmmmmrwrwrwrwrwrmmmmggmm.",
        "..mmgggmmmmmmmmmmmmmmmgggmm..",
        "...m..ggg.mmmmmmmmm.ggg..m...",
        "..m...g.g..m.m.m.m..g.g...m..",
        ".m....g.g...........g.g....m.",
        "m.....g.g...........g.g.....m",
    })
    -- MaximotOS (Maximo pidio FASES en el jefe final): el REY cambia de aspecto en cada fase.
    -- FASE 1 normal, FASE 2 armadura AGRIETADA (grietas naranjas), FASE 3 AZUL con grietas cian,
    -- FASE 4 FURIA: ROJO con grietas amarillas y tentaculos de fuego. (Las piezas extra se dibujan en K.dibujarRey)
    do
        local base = {
            "......y...y...y...y...y......",
            "......yy.yyy.yyy.yyy.yy......",
            "......yyyyyyyyyyyyyyyyy......",
            "....mmmmmmmmmmmmmmmmmmmmm....",
            "..mmmmmwwwmmmmmmmmmwwwmmmmm..",
            ".mmmmmwrrwwmmmmmmmwwrrwmmmmm.",
            "mmmmmmwwwmmmmmmmmmmmwwwmmmmmm",
            "mmgmmmmmmmmmmmmmmmmmmmmmmmgmm",
            "mmggmmmmmmrrrrrrrrrmmmmmmggmm",
            ".mmggmmmmrwrwrwrwrwrmmmmggmm.",
            "..mmgggmmmmmmmmmmmmmmmgggmm..",
            "...m..ggg.mmmmmmmmm.ggg..m...",
            "..m...g.g..m.m.m.m..g.g...m..",
            ".m....g.g...........g.g....m.",
            "m.....g.g...........g.g.....m",
        }
        -- grietas: {fila, columna}
        local grietas = {{4, 8}, {4, 20}, {5, 4}, {5, 13}, {5, 14}, {6, 3}, {6, 15}, {6, 26}, {7, 2}, {7, 16},
            {7, 25}, {8, 5}, {8, 17}, {8, 24}, {9, 6}, {9, 23}, {10, 7}, {11, 12}, {11, 18}, {12, 14}}
        local function variante(cuerpo, grieta, tent)
            local mapa = {}
            for i, fila in ipairs(base) do
                fila = fila:gsub("m", cuerpo)
                if tent then fila = fila:gsub("g", tent) end
                mapa[i] = fila
            end
            if grieta then
                for _, p in ipairs(grietas) do
                    local f = mapa[p[1]]
                    if f:sub(p[2], p[2]) == cuerpo then mapa[p[1]] = f:sub(1, p[2] - 1) .. grieta .. f:sub(p[2] + 1) end
                end
            end
            return crearSprite(mapa)
        end
        SPR.reyFases = {SPR.rey, variante("m", "o"), variante("a", "c"), variante("r", "y", "o")}
    end
    --[[ antes: corona, supernova y las 6 naves nuevas (ahora en K.navesNuevas)
    SPR.corona = crearSprite({
        "...y.y.y...",
        "...yyyyy...",
        "....ywy....",
        "...yyryy...",
        "..yyyyyyy..",
        ".yyywwwyyy.",
        "yyy.yyy.yyy",
        "y...o.o...y",
    })
    -- MaximotOS: nave DIVINA SS
    SPR.supernova = crearSprite({
        ".....w.....",
        "....wyw....",
        "...ywcwy...",
        "m.yywcwyy.m",
        "myyyywyyyym",
        "mYy.ywy.yYm",
        ".m..yYy..m.",
        "....o.o....",
    })
    -- MaximotOS (idea de Maximo): 6 naves nuevas
    SPR.mantarraya = crearSprite({
        "....a....",
        "...aAa...",
        "..aawaa..",
        "aaAawaAaa",
        "AaaaAaaaA",
        ".A.aMa.A.",
        "....o....",
    })
    SPR.tornado = crearSprite({
        "...ccc...",
        "..cwwwc..",
        ".cwCccwc.",
        "cwCwwwCwc",
        ".cCcwcCc.",
        "..cCcCc..",
        "...o.o...",
    })
    SPR.trueno = crearSprite({
        "....y....",
        "...yYy...",
        "..yawYy..",
        ".yYwwYYy.",
        "yY.Ywa.Yy",
        "Y...wY..Y",
        "...o.o...",
    })
    SPR.satelite = crearSprite({
        "....w....",
        "...wgw...",
        "aA.gwg.Aa",
        "aAggcggAa",
        "aA.gGg.Aa",
        "...g.g...",
        "...o.o...",
    })
    SPR.asteroide = crearSprite({
        "..GgggG..",
        ".GgWggOG.",
        "GggOgggOG",
        "GgggrgggG",
        "GOgggggOG",
        ".GgOggG..",
        "..o...o..",
    })
    SPR.minero = crearSprite({
        "....w....",
        "...wgw...",
        "..yYwYy..",
        ".yYoooYy.",
        "yYoyoyoYy",
        "Y.oOoOo.Y",
        "...o.o...",
    })
    ]]
    K.navesNuevas()
    SPR.cofre = crearSprite({
        ".ooooooooooo.",
        "oyyyyyyyyyyyo",
        "oyoooooooooyo",
        "ooooooooooooo",
        "oyyyyywyyyyyo",
        "oyoooowooooyo",
        "oyoooooooooyo",
        "ooooooooooooo",
    })
    SPR.llave = crearSprite({
        ".yy.....",
        "y..yyyyy",
        "y..y.y.y",
        ".yy.....",
    })
end

-- ------------------------------------------------------------------ sonidos generados
local SFX = {}

local function generar(dur, fn, vol)
    local sr = 22050
    local n = math.floor(dur * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    for i = 0, n - 1 do
        local t = i / sr
        local env = 1 - i / n
        local v = fn(t, i / n) * env * (vol or 0.3)
        sd:setSample(i, math.max(-1, math.min(1, v)))
    end
    return love.audio.newSource(sd, "static")
end

local function cuadrada(f, t) return (math.sin(2 * math.pi * f * t) >= 0) and 1 or -1 end

local function cargarSonidos()
    SFX.disparo   = generar(0.07, function(t, p) return cuadrada(900 - 600 * p, t) end, 0.08)
    SFX.explosion = generar(0.3, function() return rnd() * 2 - 1 end, 0.3)
    SFX.golpe     = generar(0.04, function(t) return cuadrada(220, t) end, 0.1)
    SFX.objeto    = generar(0.22, function(t, p)
        local notas = {523, 659, 784, 1046}
        return cuadrada(notas[math.min(4, math.floor(p * 4) + 1)], t)
    end, 0.15)
    SFX.nivel     = generar(0.5, function(t, p)
        local notas = {392, 523, 659, 784, 1046, 1318}
        return cuadrada(notas[math.min(6, math.floor(p * 6) + 1)], t)
    end, 0.18)
    SFX.bomba     = generar(0.8, function(t, p) return (rnd() * 2 - 1) * (1 - p) + cuadrada(60, t) * 0.5 end, 0.4)
    SFX.muerte    = generar(0.7, function(t, p) return cuadrada(400 - 350 * p, t) end, 0.25)
    SFX.jefe      = generar(0.6, function(t, p) return cuadrada(110 + 40 * math.sin(p * 30), t) end, 0.25)
    SFX.laser     = generar(0.35, function(t, p) return cuadrada(1400 - 900 * p, t) * 0.6 + (rnd() - 0.5) * 0.4 end, 0.12)
    SFX.menu      = generar(0.04, function(t) return cuadrada(660, t) end, 0.08)
    SFX.xp        = generar(0.05, function(t, p) return cuadrada(1200 + 600 * p, t) end, 0.06)
    SFX.cofre     = generar(1.0, function(t, p)
        local notas = {523, 587, 659, 698, 784, 880, 988, 1046}
        return cuadrada(notas[math.min(8, math.floor(p * 8) + 1)], t)
    end, 0.15)
end

-- 4 voces fijas por sonido: se reusan en vez de crear copias nuevas cada vez
local voces = {}
local function sonar(s)
    if not s then return end
    local p = voces[s]
    if not p then p = {i = 0}; voces[s] = p end
    p.i = p.i % 4 + 1
    local v = p[p.i]
    if not v then v = s:clone(); p[p.i] = v end
    v:stop(); v:play()
end

-- ------------------------------------------------------------------ musica generada (chiptune original)
local MUS = {}
local musicaActual = nil

-- mel y bajo: listas de semitonos (false = silencio). Cada paso es un dieciseisavo.
local function componer(bpm, mel, baseMel, bajo, baseBajo, bateria)
    local sr = 22050
    local paso = 60 / bpm / 4
    local porPaso = math.floor(paso * sr)
    local sd = love.sound.newSoundData(porPaso * #mel, sr, 16, 1)
    local fase1, fase2, semilla = 0, 0, 1
    for s = 1, #mel do
        local fm = mel[s] and baseMel * 2 ^ (mel[s] / 12)
        local nb = bajo[(s - 1) % #bajo + 1]
        local fb = nb and baseBajo * 2 ^ (nb / 12)
        for i = 0, porPaso - 1 do
            local p = i / porPaso
            local v = 0
            if fm then
                fase1 = fase1 + fm / sr
                v = v + ((fase1 % 1 < 0.5) and 0.09 or -0.09) * (1 - p * 0.6)
            end
            if fb then
                fase2 = fase2 + fb / sr
                v = v + (4 * math.abs(fase2 % 1 - 0.5) - 1) * 0.16 * (1 - p * 0.3)
            end
            if bateria and s % 2 == 1 and p < 0.25 then
                semilla = (semilla * 1103515245 + 12345) % 2147483648
                v = v + (semilla / 2147483648 - 0.5) * 0.08 * (1 - p * 4)
            end
            sd:setSample((s - 1) * porPaso + i, math.max(-1, math.min(1, v)))
        end
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    return src
end

local function cargarMusica()
    local _ = false
    -- MENU: alegre, Do mayor
    MUS.menu = componer(112,
        {0,_,4,_,7,_,4,_, 5,_,9,_,12,_,9,_, 7,_,4,_,0,_,4,_, 2,_,_,_,_,_,_,_,
         0,_,4,_,7,_,12,_, 11,_,7,_,4,_,7,_, 5,_,4,_,2,_,_,_, 0,_,_,_,_,_,_,_},
        523.25,
        {0,_,12,_,0,_,12,_, 5,_,17,_,5,_,17,_, 0,_,12,_,0,_,12,_, 7,_,19,_,7,_,19,_,
         0,_,12,_,0,_,12,_, 7,_,19,_,7,_,19,_, 5,_,17,_,5,_,17,_, 0,_,12,_,0,_,12,_},
        130.81, false)
    -- BATALLA: energica, La menor
    MUS.batalla = componer(150,
        {0,_,0,3,_,5,_,7, _,5,3,_,0,_,_,_, -2,_,-2,0,_,3,_,5, _,3,0,_,-2,_,_,_,
         0,_,0,3,_,5,_,7, _,10,8,_,7,_,5,_, 3,_,5,_,7,_,3,_, 0,_,_,_,_,_,_,_},
        440,
        {0,0,12,0,0,12,0,12, 0,0,12,0,0,12,0,12, -4,-4,8,-4,-4,8,-4,8, -2,-2,10,-2,-2,10,-2,10},
        110, true)
    -- JEFE: tenso y rapido
    MUS.jefe = componer(170,
        {0,1,0,_,0,1,0,_, 3,1,0,_,-1,_,_,_, 0,1,0,_,0,1,0,_, 6,5,3,1,0,_,_,_,
         12,_,11,_,10,_,9,_, 8,_,7,_,6,_,5,_, 3,1,0,_,3,1,0,_, 6,_,5,_,3,_,1,_},
        440,
        {0,12,0,12,0,12,0,12, 1,13,1,13,0,12,0,12},
        55, true)
    -- MaximotOS: mas canciones de batalla, una distinta segun el planeta (antes siempre la misma)
    -- BATALLA 2: rapida y alegre, Re mayor
    MUS.batalla2 = componer(160,
        {0,_,4,7,_,4,9,_, 7,_,4,_,2,_,_,_, 0,_,4,7,_,12,11,_, 9,_,7,_,_,_,_,_,
         5,_,9,12,_,9,14,_, 12,_,9,_,7,_,_,_, 4,_,7,_,9,_,11,_, 12,_,_,_,_,_,_,_},
        587.33,
        {0,0,12,0,7,7,19,7, 5,5,17,5,7,7,19,7},
        146.83, true)
    -- BATALLA 3: misteriosa, Mi menor
    MUS.batalla3 = componer(132,
        {0,_,3,_,7,_,10,_, 8,_,7,_,3,_,_,_, 0,_,3,_,7,_,12,_, 10,_,8,_,7,_,_,_,
         5,_,8,_,12,_,8,_, 7,_,3,_,2,_,_,_, 0,_,2,3,_,2,0,_, -1,_,_,_,_,_,_,_},
        329.63,
        {0,_,0,_,0,_,0,12, -4,_,-4,_,-4,_,-4,8, -2,_,-2,_,-2,_,-2,10, -5,_,-5,_,-1,_,-1,11},
        82.41, true)
    -- BATALLA 4: heroica, Sol mayor
    MUS.batalla4 = componer(144,
        {7,_,_,7,9,_,11,_, 12,_,11,_,9,_,7,_, 4,_,_,4,7,_,9,_, 7,_,_,_,_,_,_,_,
         7,_,_,7,9,_,11,_, 12,_,14,_,16,_,14,_, 12,_,11,_,9,_,11,_, 12,_,_,_,_,_,_,_},
        392,
        {0,7,12,7,0,7,12,7, -3,4,9,4,-3,4,9,4, -7,0,5,0,-7,0,5,0, -5,2,7,2,-5,2,7,2},
        98, true)
    -- JEFE 2: pesado, Re menor
    MUS.jefe2 = componer(180,
        {0,_,0,_,3,_,0,_, 6,_,5,_,3,_,0,_, 0,_,0,_,3,_,0,_, 8,_,7,_,6,_,5,_,
         12,_,10,_,8,_,7,_, 6,_,5,_,3,_,2,_, 0,1,0,1,0,1,0,1, 0,_,_,_,_,_,_,_},
        293.66,
        {0,0,0,12,0,0,0,12, 1,1,1,13,1,1,1,13},
        73.42, true)
    -- FINAL: triunfal
    MUS.final = componer(100,
        {0,_,_,4,_,_,7,_, 12,_,_,_,11,_,12,_, 14,_,_,12,_,_,11,_, 12,_,_,_,_,_,_,_,
         9,_,_,7,_,_,5,_, 4,_,_,_,5,_,7,_, 9,_,7,_,5,_,4,_, 0,_,_,_,_,_,_,_},
        523.25,
        {0,_,7,_,12,_,7,_, 0,_,7,_,12,_,7,_, 5,_,12,_,17,_,12,_, 7,_,14,_,19,_,14,_},
        130.81, true)
end

local function musica(nombre)
    local src = nombre and MUS[nombre] or nil
    if src == musicaActual then return end
    if musicaActual then musicaActual:stop() end
    musicaActual = src
    if src then src:setVolume(0.7); src:play() end
end

-- ------------------------------------------------------------------ catalogos (se desbloquean en cofres)
-- cada nave tiene una ventaja y una desventaja
-- calor = cuanto se calienta el canon, caparazon = probabilidad de bloquear un golpe
local NAVES = {
    maximot = {nombre = "MAXIMOT", desc = "EQUILIBRADA",                vel = 85,  vidas = 3, dano = 1,    multi = 1},
    halcon  = {nombre = "HALCON",  desc = "MUY RAPIDA, PERO 2 VIDAS",   vel = 120, vidas = 2, dano = 1,    multi = 1},
    tortuga = {nombre = "TORTUGA", desc = "LENTA, CAPARAZON BLOQUEA 35%", vel = 58, vidas = 5, dano = 1,   multi = 1, caparazon = 0.35},
    fenix   = {nombre = "FENIX",   desc = "DOBLE DISPARO, -20% DANO",   vel = 90,  vidas = 3, dano = 0.8,  multi = 2},
    titan   = {nombre = "TITAN",   desc = "DANO X2, LENTA, TIRA LENTO", vel = 68,  vidas = 4, dano = 2,    multi = 1, cad = 1.25},
    rayo       = {nombre = "RAYO",       desc = "LA MAS VELOZ, PERO 2 VIDAS",  vel = 145, vidas = 2, dano = 1,    multi = 1, cad = 0.85},
    escarabajo = {nombre = "ESCARABAJO", desc = "AYUDANTE, -15% DANO",         vel = 80,  vidas = 4, dano = 0.85, multi = 1, ayudante = 1},
    cometa     = {nombre = "COMETA",     desc = "TIRA RAPIDO, SE CALIENTA",    vel = 95,  vidas = 3, dano = 0.8,  multi = 1, cad = 0.6, calor = 1.4},
    fantasma   = {nombre = "FANTASMA",   desc = "INVISIBLE AL GOLPE, 2 VIDAS", vel = 100, vidas = 2, dano = 1,    multi = 1, fantasma = true},
    dragon     = {nombre = "DRAGON",     desc = "TRIPLE, SE CALIENTA MAS",     vel = 80,  vidas = 3, dano = 0.9,  multi = 3, calor = 1.3},
    estrella   = {nombre = "ESTRELLA",   desc = "IMAN +20% EXP, -15% DANO",    vel = 90,  vidas = 3, dano = 0.85, multi = 1, iman = 60, xp = 1.2},
    pulsar     = {nombre = "PULSAR",     desc = "LASER, PERO 2 VIDAS",         vel = 90,  vidas = 2, dano = 1,    multi = 1, laser = 1},
    corona     = {nombre = "CORONA",     desc = "SECRETA: DEL CAMPEON",        vel = 115, vidas = 5, dano = 1.5,  multi = 2, cad = 0.85, iman = 30, secreta = true},
    -- MaximotOS (idea de Maximo): nave DIVINA SS, solo en cofres MAXIMOT y GALAXIA
    supernova  = {nombre = "SUPERNOVA",  desc = "DIVINA: TRIPLE, VELOZ, 5 VIDAS", vel = 125, vidas = 5, dano = 1.8, multi = 3, cad = 0.8, iman = 40, caparazon = 0.2, divino = true},
    -- MaximotOS (idea de Maximo): 6 naves nuevas, cada una con su poder (salen en cofres o se compran en TALENTOS)
    mantarraya = {nombre = "MANTARRAYA", desc = "TAMBIEN DISPARA DE LADO",      vel = 88,  vidas = 3, dano = 0.9,  multi = 1, lateral = true},
    tornado    = {nombre = "TORNADO",    desc = "ANILLO DE BALAS CADA 5 SEG",   vel = 95,  vidas = 3, dano = 0.9,  multi = 1, anillo = 5},
    trueno     = {nombre = "TRUENO",     desc = "RAYO EN CADENA CADA 4 SEG",    vel = 92,  vidas = 3, dano = 0.9,  multi = 1, cadena = 4},
    satelite   = {nombre = "SATELITE",   desc = "2 LUNAS TAPAN BALAS",          vel = 85,  vidas = 3, dano = 0.9,  multi = 1, lunas = 2},
    asteroide  = {nombre = "ASTEROIDE",  desc = "EMBISTE SIN DANO, MUY LENTA",  vel = 60,  vidas = 6, dano = 1.1,  multi = 1, embestir = true},
    minero     = {nombre = "MINERO",     desc = "+50% ORO Y +30% OBJETOS",      vel = 88,  vidas = 3, dano = 0.9,  multi = 1, oro = 1.5, suerte = 1.3},
}
-- ARMAS y ARMADURAS tienen rareza: C, B, A, S, S UNICO (desbloquea su poder especial),
-- y las rarisimas MITICO, CELESTIAL y DIVINO SS (la maxima)
local CANONES = {
    normal   = {nombre = "BLASTER",  desc = "DISPARO RECTO",      unico = "+2 BALAS"},
    disperso = {nombre = "DISPERSO", desc = "ABANICO ANCHO",      unico = "+3 BALAS"},
    laser    = {nombre = "LASER",    desc = "RAPIDO Y ATRAVIESA", unico = "ATRAVIESA TODO"},
    misiles  = {nombre = "MISILES",  desc = "BUSCAN ENEMIGOS",    unico = "MISILES EXPLOSIVOS"},
    -- MaximotOS: arma nueva
    onda     = {nombre = "ONDA",     desc = "ONDAS QUE SERPENTEAN", unico = "+2 ONDAS"},
    -- MaximotOS (dic 2026): armas nuevas del MUNDO 2 (tambien salen en cofres y en TALENTOS)
    sierra   = {nombre = "SIERRA",      desc = "DISCOS QUE REBOTAN",       unico = "+2 DISCOS"},
    bumeran  = {nombre = "BUMERAN",     desc = "VA Y REGRESA, PEGA 2 VECES", unico = "+2 BUMERANES"},
    llamas   = {nombre = "LANZALLAMAS", desc = "FUEGO CORTO MUY FUERTE",   unico = "LLAMAS MAS LARGAS"},
}
-- MaximotOS (idea de Maximo): cada arma EVOLUCIONA con el prestigio: forma II en P5 y forma III en P15
-- (nombre nuevo, color nuevo y poder nuevo). En P30 la forma III se llama "MAX".
K.EVO_CANON = {
    normal   = {"PLASMA",   "SUPERSOL",  d = {"BALAS DE PLASMA ATRAVIESAN", "BOLA SOLAR CADA 4 TIROS"}},
    disperso = {"AURORA",   "TEMPESTAD", d = {"+1 BALA, REBOTAN EN PAREDES", "+2 BALAS, REBOTAN 2 VECES"}},
    laser    = {"PRISMA",   "QUASAR",    d = {"+2 RAYOS EN DIAGONAL", "RAYOS GRUESOS ATRAVIESAN TODO"}},
    misiles  = {"ENJAMBRE", "HURACAN",   d = {"MISIL EXTRA EN CADA TIRO", "MISILES EXPLOTAN MAS GRANDE"}},
    onda     = {"MAREA",    "TSUNAMI",   d = {"ONDAS MAS ANCHAS, ATRAVIESAN", "ONDAS HELADAS +30% DANO"}},
    -- MaximotOS (dic 2026): armas nuevas
    sierra   = {"TRITURADORA",  "GIRASOL",       d = {"+1 DISCO MAS GRANDE", "DISCOS DE FUEGO EXPLOTAN"}},
    bumeran  = {"BUMERAN REAL", "BUMERAN POLAR", d = {"BUMERANES +30% DANO", "+1 BUMERAN Y CONGELAN"}},
    llamas   = {"LLAMA AZUL",   "INFIERNO",      d = {"FUEGO AZUL +25% DANO", "LLAMAS QUE EXPLOTAN"}},
}
K.EVO_P1, K.EVO_P2 = 5, 15
function K.etapaEvo(p)
    if p >= K.EVO_P2 then return 2 elseif p >= K.EVO_P1 then return 1 end
    return 0
end
local ARMADURAS = {
    chaleco = {nombre = "CHALECO",    desc = "VIDAS EXTRA",          unico = "+ESCUDO AL EMPEZAR"},
    ion     = {nombre = "ESCUDO ION", desc = "ESCUDO AUTOMATICO",    unico = "ESCUDO MAS LARGO"},
    capa    = {nombre = "CAPA",       desc = "MAS INVENCIBILIDAD",   unico = "ESQUIVA 25% BALAS"},
    nucleo  = {nombre = "NUCLEO",     desc = "BOMBAS QUE SE RECARGAN", unico = "BOMBA CADA 15 SEG"},
    -- MaximotOS (idea de Maximo): escudo DIVINO SS, siempre sale en la rareza maxima
    egida   = {nombre = "EGIDA",      desc = "ESCUDO DIVINO CADA 4 SEG", unico = "ESQUIVA 35% BALAS", divino = true},
}
local RAREZA = {
    {n = "C",       col = C.gris,    mult = 1.0},
    {n = "B",       col = C.verde,   mult = 1.2},
    {n = "A",       col = C.azul,    mult = 1.45},
    {n = "S",       col = C.naranja, mult = 1.75},
    {n = "S UNICO", col = C.rosa,    mult = 2.2,  corto = "SU", arco = true},
    {n = "MITICO",    col = C.rojo,     mult = 2.7, corto = "MIT"},
    {n = "CELESTIAL", col = C.cian,     mult = 3.3, corto = "CEL"},
    {n = "DIVINO SS", col = C.amarillo, mult = 4.2, corto = "SS", divino = true},
}
local R_UNICO, R_MAX = 5, #RAREZA
-- repetidos que hacen falta para subir desde cada rareza (las altas cuestan mas)
local REPETIDOS = {3, 3, 3, 3, 5, 7, 10}
-- oro brillante para DIVINO SS
local DORADO = {C.amarillo, C.blanco, C.amarillo, C.naranja}
local CON_RAREZA = {canon = true, armadura = true}
local MUNICIONES = {
    normal     = {nombre = "NORMAL",     desc = "SIN EFECTO",          col = C.amarillo},
    perforante = {nombre = "PERFORANTE", desc = "ATRAVIESA 2 ENEMIGOS", col = C.blanco},
    explosiva  = {nombre = "EXPLOSIVA",  desc = "DANO EN AREA",        col = C.naranja},
    helada     = {nombre = "HELADA",     desc = "CONGELA ENEMIGOS",    col = C.cian},
    -- MaximotOS (idea de Maximo): municion DIVINA SS
    estelar    = {nombre = "ESTELAR",    desc = "ATRAVIESA, EXPLOTA Y CONGELA", col = C.amarillo, divino = true},
    -- MaximotOS: municiones nuevas
    rebote     = {nombre = "REBOTE",     desc = "REBOTA 2 VECES EN PAREDES", col = C.verde},
    chispa     = {nombre = "CHISPA",     desc = "SALTA A OTRO ENEMIGO",      col = C.azul},
}
local PERKS = {
    ninguno = {nombre = "NINGUNO", desc = "SIN PERK"},
    bombas  = {nombre = "BOMBERO", desc = "+2 BOMBAS AL EMPEZAR"},
    iman    = {nombre = "IMAN",    desc = "ATRAE TODO DE LEJOS"},
    escudo  = {nombre = "ESCUDO",  desc = "EMPIEZAS CON ESCUDO"},
    suerte  = {nombre = "SUERTE",  desc = "+50% OBJETOS"},
    revivir = {nombre = "REVIVIR", desc = "REVIVES 1 VEZ"},
    sabio   = {nombre = "SABIO",   desc = "+30% EXPERIENCIA"},
    -- perk DIVINO SS: solo sale en el cofre MAXIMOT (0.5%)
    criogeno = {nombre = "CRIOGENO", desc = "CANON -70% CALOR, ENFRIA X2", unico = "CANON -70% CALOR, ENFRIA X2", divino = true},
}
-- antes:
-- local ORDEN = {
--     nave     = {"maximot", "halcon", "tortuga", "fenix", "titan", "rayo", "escarabajo", "cometa", "fantasma", "dragon", "estrella", "pulsar", "corona", "supernova"},
--     canon    = {"normal", "disperso", "laser", "misiles"},
--     armadura = {"chaleco", "ion", "capa", "nucleo", "egida"},
--     municion = {"normal", "perforante", "explosiva", "helada", "estelar"},
--     perk     = {"ninguno", "bombas", "iman", "escudo", "suerte", "revivir", "sabio", "criogeno"},
-- }
local ORDEN = {
    nave     = {"maximot", "halcon", "tortuga", "fenix", "titan", "rayo", "escarabajo", "cometa", "fantasma", "dragon", "estrella", "pulsar",
                "mantarraya", "tornado", "trueno", "satelite", "asteroide", "minero", "corona", "supernova"},
    -- canon    = {"normal", "disperso", "laser", "misiles", "onda"},   (antes)
    canon    = {"normal", "disperso", "laser", "misiles", "onda", "sierra", "bumeran", "llamas"},
    armadura = {"chaleco", "ion", "capa", "nucleo", "egida"},
    municion = {"normal", "perforante", "explosiva", "helada", "rebote", "chispa", "estelar"},
    perk     = {"ninguno", "bombas", "iman", "escudo", "suerte", "revivir", "sabio", "criogeno"},
}
local CATALOGO = {nave = NAVES, canon = CANONES, armadura = ARMADURAS, municion = MUNICIONES, perk = PERKS}
local NOMBRE_CAT = {nave = "NAVE", canon = "ARMA", armadura = "ARMADURA", municion = "MUNICION", perk = "PERK"}
local CATEGORIAS = {"nave", "canon", "armadura", "municion", "perk"}

-- ------------------------------------------------------------------ guardado
local save

local function porDefecto()
    return {
        llaves = 0, nivelMax = 1, recordInfinito = 0, mejorTiempo = 0, recordNiveles = 0,
        oro = 0, cuentaXP = 0, cuentaNivel = 1, sonido = true, musica = true,
        talentos = {},
        tiene = {nave = {maximot = true}, canon = {normal = true}, armadura = {chaleco = true}, municion = {normal = true}, perk = {ninguno = true}},
        equipo = {nave = "maximot", canon = "normal", armadura = "chaleco", municion = "normal", perk = "ninguno"},
        rareza = {canon = {normal = 1}, armadura = {chaleco = 1}},
        fragmentos = {canon = {}, armadura = {}},
        -- prestigio: sube cuando el arma/armadura ya es DIVINO SS (10 niveles) o con perks repetidos (5)
        prestigio = {canon = {}, armadura = {}, perk = {}},
        fragPrestigio = {canon = {}, armadura = {}},
        -- MaximotOS: logros y cuentas para los logros
        logros = {},
        -- cuenta = {enemigos = 0, jefes = 0, ovnis = 0, meteoros = 0, mejorCombo = 0},   (antes)
        cuenta = {enemigos = 0, jefes = 0, ovnis = 0, meteoros = 0, mejorCombo = 0, doomsday = 0, nodrizas = 0, reyes = 0, doomsita = 0,
            cazadores = 0, superIman = 0},   -- (3.0)
        -- MaximotOS: records del INFINITO (normal y DIFICIL) por oleada
        recordInfDif = 0, tiempoInfDif = 0, mejorOleada = 0, mejorOleadaDif = 0,
        -- MaximotOS (dic 2026): MUNDO 2 (0 = cerrado; 16..20 = ultimo planeta abierto) y premios ya dados
        nivelMax2 = 0, premiosMundo2 = {},
    }
end

local function rarezaDe(cat, id)
    if not CON_RAREZA[cat] then return nil end
    local r = tonumber(save.rareza[cat] and save.rareza[cat][id]) or 1
    return math.max(1, math.min(R_MAX, math.floor(r)))
end

-- K.PRESTIGIO_MAX, K.PRESTIGIO_PERK_MAX = 10, 5   -- antes: 10 y 5
K.PRESTIGIO_MAX, K.PRESTIGIO_PERK_MAX = 30, 15     -- MaximotOS (idea de Maximo): muchos mas prestigios
local function prestigioDe(cat, id)
    local t = save.prestigio and save.prestigio[cat]
    local maxp = (cat == "perk") and K.PRESTIGIO_PERK_MAX or K.PRESTIGIO_MAX
    return math.max(0, math.min(maxp, math.floor(tonumber(t and t[id]) or 0)))
end
-- titulos de las armaduras segun su prestigio
K.TITULOS_PRES = {{5, "EVO"}, {10, "OMEGA"}, {15, "NOVA"}, {20, "ASTRAL"}, {25, "SUPREMO"}, {30, "MAXIMOT"}}
-- con prestigio el arma o armadura evoluciona: EVO (5) y OMEGA (10)
-- antes:
-- local function nombreEvo(cat, id)
--     local item = CATALOGO[cat][id]
--     local p = prestigioDe(cat, id)
--     if cat ~= "perk" and p >= 10 then return item.nombre .. " OMEGA"
--     elseif cat ~= "perk" and p >= 5 then return item.nombre .. " EVO" end
--     return item.nombre
-- end
local function nombreEvo(cat, id)
    local item = CATALOGO[cat][id]
    local p = prestigioDe(cat, id)
    -- MaximotOS: las armas cambian de NOMBRE al evolucionar (P5 y P15)
    if cat == "canon" and K.EVO_CANON[id] then
        local e = K.etapaEvo(p)
        if e == 0 then return item.nombre end
        return K.EVO_CANON[id][e] .. ((p >= K.PRESTIGIO_MAX) and " MAX" or "")
    end
    if cat ~= "perk" then
        for k = #K.TITULOS_PRES, 1, -1 do
            if p >= K.TITULOS_PRES[k][1] then return item.nombre .. " " .. K.TITULOS_PRES[k][2] end
        end
    end
    return item.nombre
end
-- descripcion del arma ya evolucionada (o nil)
function K.descEvo(cat, id)
    if cat ~= "canon" or not K.EVO_CANON[id] then return nil end
    local e = K.etapaEvo(prestigioDe(cat, id))
    return (e > 0) and K.EVO_CANON[id].d[e] or nil
end

local function serializar(v)
    if type(v) == "table" then
        local partes = {}
        for k, x in pairs(v) do
            local clave = (type(k) == "number") and ("[" .. k .. "]=") or ("[" .. string.format("%q", k) .. "]=")
            partes[#partes + 1] = clave .. serializar(x)
        end
        return "{" .. table.concat(partes, ",") .. "}"
    elseif type(v) == "string" then
        return string.format("%q", v)
    else
        return tostring(v)
    end
end

-- local function guardar()
--     love.filesystem.write("guardado.lua", "return " .. serializar(save))
-- end
-- MaximotOS: tambien se escribe una COPIA. Si la consola se apaga justo al guardar y el archivo
-- queda roto, se carga la copia (antes se perdia todo el progreso).
local function guardar()
    local s = "return " .. serializar(save)
    if love.filesystem.write("guardado.lua", s) then love.filesystem.write("guardado-copia.lua", s) end
end

local function cargarGuardado()
    save = porDefecto()
    -- if love.filesystem.getInfo("guardado.lua") then
    --     local ok, datos = pcall(function() return love.filesystem.load("guardado.lua")() end)
    local ok, datos = false, nil
    for _, archivo in ipairs({"guardado.lua", "guardado-copia.lua"}) do
        if love.filesystem.getInfo(archivo) then
            ok, datos = pcall(function() return love.filesystem.load(archivo)() end)
            if ok and type(datos) == "table" then break end
        end
    end
    do
        if ok and type(datos) == "table" then
            for k, v in pairs(datos) do
                if type(v) == "table" and type(save[k]) == "table" then
                    for k2, v2 in pairs(v) do save[k][k2] = v2 end
                else
                    save[k] = v
                end
            end
        end
    end
    -- MaximotOS: revisa y arregla los datos (guardados viejos sin los campos nuevos)
    if K.validarGuardado then K.validarGuardado() end
end

-- ------------------------------------------------------------------ estado general
local estado = "lobby"   -- lobby | jugando | pausa | mejora | gameover | victoria
local tiempo = 0
local temblor = 0
local pausaSel = 1
local cofre = nil        -- animacion de cofre {t, premio}
local mejoraOpciones, mejoraSel, mejoraEspera = {}, 1, 0

local j, run
local balas, balasEnemigas, enemigos, objetos, particulas, textos, estrellas
local jefeActivo

-- ------------------------------------------------------------------ utilidades
local function choca(a, b)
    return math.abs(a.x - b.x) * 2 < (a.w + b.w) and math.abs(a.y - b.y) * 2 < (a.h + b.h)
end

-- quita de la lista los que tienen .muerto (sin crear tablas)
function K.limpiar(lista, pool)
    local n = 0
    for i = 1, #lista do
        if not lista[i].muerto then n = n + 1; lista[n] = lista[i]
        elseif pool and #pool < 400 then pool[#pool + 1] = lista[i] end
    end
    for i = #lista, n + 1, -1 do lista[i] = nil end
end

K.PARTICULAS_MAX = 350
-- MaximotOS: las particulas muertas se guardan y se vuelven a usar (menos basura para la consola)
K.poolPart = {}
local function explotar(x, y, n, colores)
    colores = colores or ARCOIRIS
    -- limite de particulas para que la consola no se alente con muchas explosiones juntas
    n = math.min(n, K.PARTICULAS_MAX - #particulas)
    local pool = K.poolPart
    for _ = 1, n do
        local ang = rnd() * math.pi * 2
        local v = 20 + rnd() * 60
        -- particulas[#particulas + 1] = {
        --     x = x, y = y, vx = math.cos(ang) * v, vy = math.sin(ang) * v,
        --     vida = 0.3 + rnd() * 0.5, col = colores[rnd(#colores)],
        -- }
        local p = pool[#pool]
        if p then pool[#pool] = nil else p = {} end
        p.x, p.y, p.vx, p.vy = x, y, math.cos(ang) * v, math.sin(ang) * v
        p.vida, p.col = 0.3 + rnd() * 0.5, colores[rnd(#colores)]
        p.tam = (rnd() < 0.3) and 2 or 1
        particulas[#particulas + 1] = p
    end
end

-- MaximotOS: onda de explosion (anillo). Maximo 24 a la vez.
K.ondas = {}
function K.onda(x, y, r, col, dur)
    if #K.ondas >= 16 then return end
    local o = K.poolOnda[#K.poolOnda]
    if o then K.poolOnda[#K.poolOnda] = nil else o = {} end
    o.x, o.y, o.r, o.col, o.dur, o.vida = x, y, r, col or C.blanco, dur or 0.3, dur or 0.3
    K.ondas[#K.ondas + 1] = o
end
K.poolOnda = {}

--[[ antes: los textos se encimaban (6 objetos a la vez = letras revueltas) y se salian de la pantalla
local function flotante(s, x, y, col)
    textos[#textos + 1] = {s = s, x = x, y = y, vida = 0.9, col = col or C.amarillo}
end
]]
local function flotante(s, x, y, col)
    -- dentro de la pantalla
    x = math.max(1, math.min(W - 1 - textoAncho(s, 1), x))
    y = math.max(20, y)
    -- si ya hay un texto en ese lugar, el nuevo va arriba
    for _ = 1, 4 do
        local movio = false
        for _, t in ipairs(textos) do
            if math.abs(t.y - y) < 7 and t.x < x + textoAncho(s, 1) + 2 and x < t.x + textoAncho(t.s, 1) + 2 then
                y = t.y - 7; movio = true
            end
        end
        if not movio then break end
    end
    if #textos >= 24 then table.remove(textos, 1) end
    textos[#textos + 1] = {s = s, x = x, y = math.max(20, y), vida = 0.9, col = col or C.amarillo}
end

local function aviso(s1, s2, dur)
    run.aviso = {s1 = s1, s2 = s2, t = dur or 2.2}
end

local function crearEstrellas()
    estrellas = {}
    for i = 1, 70 do
        local capa = rnd(1, 3)
        estrellas[i] = {
            x = rnd() * W, y = rnd() * H, v = 8 * capa + rnd() * 6, capa = capa,
            col = ARCOIRIS[rnd(#ARCOIRIS)],
        }
    end
end

-- dificultad actual (1, 2, 3...)
local function dificultad()
    -- if run.modo == "infinito" then return run.tier end
    -- MaximotOS (idea de Maximo): INFINITO DIFICIL empieza como la oleada 5
    if run.modo == "infinito" then return run.tier + (run.dificil and 4 or 0) end
    -- return run.nivel
    -- MaximotOS (idea de Maximo): en MODO DIFICIL el planeta 1 es como el planeta 10
    return run.nivel + (run.dificil and 9 or 0)
end

-- ------------------------------------------------------------------ nueva partida
local function nuevaPartida(modo, nivel, dificil)
    local eq = save.equipo
    local nave = NAVES[eq.nave] or NAVES.maximot
    local tl = save.talentos
    local rArma, rArm = rarezaDe("canon", eq.canon), rarezaDe("armadura", eq.armadura)
    local pArma, pArm, pPerk = prestigioDe("canon", eq.canon), prestigioDe("armadura", eq.armadura), prestigioDe("perk", eq.perk)
    j = {
        x = W / 2, y = H - 24, w = 7, h = 6,
        nave = eq.nave, canon = eq.canon, municion = eq.municion, perk = eq.perk, armadura = eq.armadura,
        rArma = rArma, rArmadura = rArm, armaUnica = (rArma >= R_UNICO), armaduraUnica = (rArm >= R_UNICO),
        -- antes:
        -- velBase = nave.vel * (1 + 0.06 * (tl.motor or 0)), vidas = nave.vidas + (tl.salud or 0),
        -- danoBase = nave.dano * RAREZA[rArma].mult * (1 + 0.15 * (tl.ataque or 0)) * (1 + 0.12 * pArma),
        -- multi = nave.multi + math.floor(pArma / 3), pArma = pArma, pArm = pArm, pPerk = pPerk,
        -- MaximotOS: talentos con muchos niveles (K.bono) y el prestigio da balas solo hasta P12
        velBase = nave.vel * (1 + K.bono("motor")), vidas = nave.vidas + K.bono("salud"),
        danoBase = nave.dano * RAREZA[rArma].mult * (1 + K.bono("ataque")) * (1 + 0.12 * pArma),
        multi = nave.multi + math.floor(math.min(pArma, 12) / 3), pArma = pArma, pArm = pArm, pPerk = pPerk,
        etapa = K.etapaEvo(pArma),   -- forma evolucionada del arma (0, 1 o 2)
        bombas = 2, cadencia = 0, escudo = 0, rapido = 0, poder = 0, invencible = 2,
        nivel = 1, xp = 0, xpSig = 8, xpTiempo = 0,
        -- mejoras dentro de la partida
        m = {disparo = 0, ayudante = 0, laser = 0, cadencia = 0, velocidad = 0, dano = 0, iman = 0, misil = 0, enfriador = 0, teledirigida = 0, tamano = 0},  -- tamano: idea de Maximo
        timerAyudante = 0, timerMisil = 0, laserCarga = 0, laserActivo = 0, calor = 0, sobrecalentado = 0,
        timerArmadura = 0, evo = {}, pres = {}, presTotal = 0,
        revivir = (eq.perk == "revivir") and (1 + math.floor(pPerk / 3)) or 0,
        cadNave = nave.cad or 1, imanNave = nave.iman or 0, xpNave = nave.xp or 1, fantasma = nave.fantasma,
        calorNave = nave.calor or 1, caparazon = nave.caparazon or 0,
        -- MaximotOS: poderes de las naves nuevas
        lateral = nave.lateral, anillo = nave.anillo, cadena = nave.cadena, lunas = nave.lunas or 0,
        embestir = nave.embestir, oroNave = nave.oro or 1, suerteNave = nave.suerte or 1,
        timerAnillo = 0, timerCadena = 0,
        -- MaximotOS: objetos de armas que duran unos segundos
        fuego = 0, hielo = 0, abanico = 0, rayoPick = 0, misilPick = 0, timerMisilPick = 0,
        -- MaximotOS: talentos nuevos
        critico = K.bono("critico"), frio = K.bono("frio"), gatillo = K.bono("gatillo"),
    }
    j.m.ayudante = nave.ayudante or 0
    j.m.laser = nave.laser or 0
    j.torreta, j.orbitas, j.timerTorreta = 0, 0, 0   -- MaximotOS (dic 2026): objetos TORRETA y ORBITAS
    -- (2.0) CRONO, TORMENTA e IMPULSO
    j.crono, j.m.tormenta, j.timerTormenta = 0, 0, 0
    j.dashT, j.dashCD, j.dashX, j.dashY, j.dirX, j.dirY = 0, 0, 0, -1, 0, -1
    -- if j.armaUnica and (j.canon == "normal" or j.canon == "disperso") then
    --     j.multi = j.multi + ((j.canon == "normal") and 2 or 3)
    -- end
    if j.armaUnica and (j.canon == "normal" or j.canon == "disperso" or j.canon == "onda") then
        j.multi = j.multi + ((j.canon == "disperso") and 3 or 2)
    end
    -- armadura
    if j.armadura == "chaleco" then
        j.vidas = j.vidas + ({1, 1, 2, 2, 3, 3, 4, 5})[rArm]
        if j.armaduraUnica then j.escudo = 12 end
    elseif j.armadura == "nucleo" then
        j.bombas = j.bombas + ({1, 1, 2, 2, 3, 3, 4, 5})[rArm]
    end
    -- if j.perk == "bombas" then j.bombas = j.bombas + 2 + pPerk end
    -- MaximotOS: con prestigio hasta 15, las bombas extra del perk llegan hasta +9
    if j.perk == "bombas" then j.bombas = j.bombas + 2 + math.min(pPerk, 7) end
    if j.perk == "escudo" then j.escudo = 20 + 5 * pPerk end
    -- prestigio de armadura: +1 vida cada 3 niveles y escudo al empezar desde EVO
    -- j.vidas = j.vidas + math.floor(pArm / 3)
    j.vidas = j.vidas + math.floor(math.min(pArm, 15) / 3)   -- MaximotOS: hasta +5 vidas
    if pArm >= 5 then j.escudo = math.max(j.escudo, 8 + pArm) end
    -- MaximotOS: el perk REVIVIR con prestigio alto revive hasta 4 veces
    if j.revivir > 0 then j.revivir = 1 + math.floor(math.min(pPerk, 9) / 3) end
    -- MaximotOS: talentos ESCUDO INICIAL y ARSENAL
    j.escudo = math.max(j.escudo, K.bono("blindaje"))
    j.bombas = j.bombas + K.bono("arsenal")
    balas, balasEnemigas, enemigos, objetos, particulas, textos = {}, {}, {}, {}, {}, {}
    K.ondas = {}
    jefeActivo = nil
    run = {
        modo = modo, t = 0, tier = 1, puntos = 0, jefes = 0,
        timerSalida = 1.5, jefePendiente = false,
        nivel = nivel or 1, oleada = 0, oleadasNivel = 0, porSalir = 0, nivelListo = 0,
        aviso = nil, nuevoRecord = false,
        -- dificil = (modo == "niveles") and dificil or nil,
        dificil = dificil and true or nil,   -- MaximotOS: ahora tambien hay INFINITO DIFICIL
        sinArma = 0, rayos = {},              -- MaximotOS: tiempo sin objetos de arma y rayos dibujados
    }
    if modo == "infinito" and run.dificil then
        aviso("INFINITO DIFICIL", "OLEADAS SIN FIN - MUCHO CUIDADO", 2.5)
    elseif modo == "infinito" then
        -- aviso("MODO INFINITO", "CADA 30 SEG MAS DIFICIL", 2.5)
        aviso("MODO INFINITO", "UNA OLEADA NUEVA CADA 30 SEG", 2.5)
    elseif run.dificil then
        aviso("MODO DIFICIL", "PLANETA " .. run.nivel .. " - MUCHO CUIDADO", 2.5)
    elseif modo == "niveles" and K.esMundo2(run.nivel) then
        aviso("MUNDO 2", K.nombrePlaneta(run.nivel), 2.5)   -- MaximotOS (dic 2026)
    end
    K.V4.alEmpezar()   -- (4.0) canon, placas y motor de la FORJA
    estado = "jugando"
end

local function stats()
    if K.stF == tiempo and K.stJ == j then return K.st1, K.st2, K.st3, K.st4, K.st5 end   -- (3.0) se calcula una vez por cuadro
    local vel = j.velBase * (1 + 0.12 * j.m.velocidad) * (j.evo.velocidad and 1.3 or 1)
    local dano = (j.danoBase + j.m.dano * 0.5) * (j.evo.dano and 1.3 or 1) * (1 + 0.04 * j.presTotal)
    local multi = j.multi + j.m.disparo + ((j.poder > 0) and 1 or 0)
    -- cada bala extra dispara un poco mas lento (+7% por nivel)
    local cad = 0.16 * (0.85 ^ j.m.cadencia) * (1 + 0.07 * j.m.disparo)
    if j.canon == "disperso" then cad = cad * 1.15
    elseif j.canon == "laser" then cad = cad * 0.6
    elseif j.canon == "misiles" then cad = cad * 1.4
    -- elseif j.canon == "onda" then cad = cad * 1.1 end   -- MaximotOS: arma ONDA   (antes)
    elseif j.canon == "onda" then cad = cad * 1.1   -- MaximotOS: arma ONDA
    elseif K.CAD_CANON[j.canon] then cad = cad * K.CAD_CANON[j.canon] end   -- MaximotOS (dic 2026): armas nuevas
    cad = cad * j.cadNave
    if j.rapido > 0 then cad = cad * 0.75 end
    cad = cad * (1 - (j.gatillo or 0))   -- MaximotOS: talento GATILLO
    -- local iman = 18 + 25 * j.m.iman + ((j.perk == "iman") and (60 + 20 * j.pPerk) or 0) + 10 * (save.talentos.iman or 0) + j.imanNave
    local iman = 18 + 25 * j.m.iman + ((j.perk == "iman") and (60 + 20 * j.pPerk) or 0) + K.bono("iman") + j.imanNave
    if j.evo.iman then iman = 999 end
    if (j.ultraIman or 0) > 0 then iman = 999 end   -- (3.0) SUPER IMAN
    -- return vel, dano, math.min(9, multi), cad, iman   (antes)
    K.stF, K.stJ, K.st1, K.st2, K.st3, K.st4, K.st5 = tiempo, j, vel, dano, math.min(9, multi), cad, iman   -- (3.0)
    return K.st1, K.st2, K.st3, K.st4, K.st5
end

-- ------------------------------------------------------------------ mejoras al subir de nivel
local MEJORAS = {
    {id = "disparo",   nombre = "DISPARO +1", desc = "+1 BALA, DISPARA MAS LENTO", max = 6,  col = C.rojo},
    {id = "ayudante",  nombre = "AYUDANTE",   desc = "USA TUS MEJORAS",     max = 2,  col = C.cian},
    {id = "laser",     nombre = "LASER",      desc = "RAYO AUTOMATICO",     max = 4,  col = C.azul},
    {id = "misil",     nombre = "MISILES",    desc = "MISILES QUE PERSIGUEN", max = 4, col = C.naranja},
    {id = "cadencia",  nombre = "CADENCIA",   desc = "MAS RAPIDO, CALIENTA MAS", max = 6,  col = C.amarillo},
    {id = "dano",      nombre = "DANO +",     desc = "BALAS MAS FUERTES",   max = 7,  col = C.rosa},
    {id = "velocidad", nombre = "VELOCIDAD",  desc = "TE MUEVES MAS RAPIDO", max = 4, col = C.verde},
    {id = "iman",      nombre = "IMAN",       desc = "ATRAE OBJETOS",       max = 4,  col = C.morado},
    -- MaximotOS (idea de Maximo): balas mas grandes y fuertes; al evolucionar atraviesan enemigos
    {id = "tamano",    nombre = "BALAS GRANDES", desc = "MAS GRANDES Y FUERTES", max = 4, col = C.naranja},
    {id = "vida",      nombre = "VIDA +1",    desc = "UNA VIDA EXTRA",      max = 99, col = C.verde, rara = 0.25},
    {id = "escudo",    nombre = "ESCUDO",     desc = "ESCUDO 12 SEG",       max = 99, col = C.cian},
    -- MUY RARA: solo aparece en el 6% de las subidas de nivel
    {id = "teledirigida", nombre = "TELEDIRIGIDAS", desc = "TUS BALAS PERSIGUEN ENEMIGOS", max = 3, col = C.cian, rara = 0.4},
    {id = "enfriador", nombre = "ENFRIADOR",  desc = "CANON -45% CALOR",    max = 1,  col = C.cian, rara = 0.06},
}
MEJORAS[#MEJORAS + 1] = {id = "tormenta", nombre = "TORMENTA", desc = "RAYOS QUE SALTAN SOLOS", max = 4, col = C.azul}   -- (2.0)

-- al llegar al maximo, la mejora puede EVOLUCIONAR (una vez) y despues subir de PRESTIGIO (5 veces)
local EVOLUCION = {
    disparo   = "TUS BALAS ATRAVIESAN +1",
    ayudante  = "AYUDANTES DANO X2",
    laser     = "LASER MAS ANCHO Y LARGO",
    misil     = "4 MISILES EXPLOSIVOS",
    cadencia  = "CANON -30% CALOR",
    dano      = "DANO X1.3",
    velocidad = "+30% VELOCIDAD",
    iman      = "ATRAE TODA LA PANTALLA",
    -- teledirigida = "BALAS BUSCADORAS +20% DANO",
    teledirigida = "SON MISILES! +35% DANO",
    tamano    = "BALAS GIGANTES ATRAVIESAN",
}
-- K.PRESTIGIO_MEJORA = 5
K.PRESTIGIO_MEJORA = 10   -- MaximotOS: el doble de prestigios para las mejoras de la partida

local function abrirMejoras()
    local disponibles = {}
    for _, mj in ipairs(MEJORAS) do
        local nivelActual = j.m[mj.id] or 0
        if nivelActual < mj.max then
            if not mj.rara or rnd() < mj.rara then disponibles[#disponibles + 1] = mj end
        elseif EVOLUCION[mj.id] and not j.evo[mj.id] then
            disponibles[#disponibles + 1] = {id = mj.id, evo = true, nombre = mj.nombre .. " EVO", desc = EVOLUCION[mj.id], max = 99, col = C.amarillo}
        elseif EVOLUCION[mj.id] and (j.pres[mj.id] or 0) < K.PRESTIGIO_MEJORA then
            local n = (j.pres[mj.id] or 0) + 1
            disponibles[#disponibles + 1] = {id = mj.id, pres = n, nombre = mj.nombre .. " P" .. n, desc = "PRESTIGIO: +4% DANO TOTAL", max = 99, col = C.amarillo}
        end
    end
    mejoraOpciones = {}
    for _ = 1, 3 do
        if #disponibles == 0 then break end
        local i = rnd(#disponibles)
        mejoraOpciones[#mejoraOpciones + 1] = table.remove(disponibles, i)
    end
    mejoraSel = 1
    mejoraEspera = 0.25
    estado = "mejora"
    sonar(SFX.nivel)
end

local function aplicarMejora(mj)
    if mj.evo then
        j.evo[mj.id] = true
        flotante("EVOLUCION!", j.x - 18, j.y - 14, C.amarillo)
    elseif mj.pres then
        j.pres[mj.id] = mj.pres
        j.presTotal = j.presTotal + 1
        flotante("PRESTIGIO!", j.x - 18, j.y - 14, C.amarillo)
    elseif mj.id == "vida" then
        j.vidas = math.min(9, j.vidas + 1)
    elseif mj.id == "escudo" then
        j.escudo = 12
    else
        j.m[mj.id] = (j.m[mj.id] or 0) + 1
    end
    j.invencible = math.max(j.invencible, 1)
    estado = "jugando"
end

local function ganarXP(n)
    if j.perk == "sabio" then n = n * (1.3 + 0.07 * j.pPerk) end
    -- n = n * (1 + 0.1 * (save.talentos.sabiduria or 0)) * j.xpNave
    n = n * (1 + K.bono("sabiduria")) * j.xpNave
    j.xp = j.xp + n
    if j.xp >= j.xpSig and estado == "jugando" then
        j.xp = j.xp - j.xpSig
        j.nivel = j.nivel + 1
        -- cada nivel cuesta mas orbes que el anterior, y cada vez sube mas
        j.xpSig = math.floor(8 * 1.17 ^ (j.nivel - 1) + 6 * (j.nivel - 1))
        abrirMejoras()
    end
end

-- ------------------------------------------------------------------ objetos que sueltan los aliens
local OBJ = {
    P = {col = C.rojo,     nombre = "PODER"},
    S = {col = C.cian,     nombre = "ESCUDO"},
    R = {col = C.amarillo, nombre = "RAPIDO"},
    B = {col = C.naranja,  nombre = "BOMBA"},
    V = {col = C.verde,    nombre = "VIDA"},
    X = {col = C.azul,     nombre = "+XP"},
    G = {col = C.morado,   nombre = ""},       -- gema: puntos y experiencia
    E = {col = C.verde,    nombre = ""},       -- orbe de experiencia que sueltan los enemigos
    -- MaximotOS (Maximo casi nunca veia armas): objetos de arma nuevos, duran unos segundos
    F = {col = C.naranja,  nombre = "FUEGO"},     -- balas que explotan
    H = {col = C.cian,     nombre = "HIELO"},     -- balas que congelan
    A = {col = C.rosa,     nombre = "ABANICO"},   -- +2 balas en abanico
    L = {col = C.azul,     nombre = "RAYO"},      -- laser automatico encendido
    M = {col = C.rojo,     nombre = "MISILES"},   -- 6 misiles ya y mas por unos segundos
    -- MaximotOS (dic 2026): objetos nuevos
    T = {col = C.verde,    nombre = "TORRETA"},   -- un dron que dispara solo
    O = {col = C.morado,   nombre = "ORBITAS"},   -- 3 cuchillas que giran y tapan balas
    C = {col = C.cian,     nombre = "CRONO"},     -- (2.0) los enemigos y sus balas van lento 6 seg
}
-- probabilidad de cada objeto por enemigo (antes en total 6.7%, ahora 15.7%) y tope total
-- K.PROB_OBJ = {{"P", 0.025}, {"S", 0.02}, {"R", 0.02}, {"B", 0.015}, {"X", 0.012},
--               {"F", 0.015}, {"H", 0.015}, {"A", 0.015}, {"L", 0.01}, {"M", 0.01}}   (antes)
K.PROB_OBJ = {{"P", 0.025}, {"S", 0.02}, {"R", 0.02}, {"B", 0.015}, {"X", 0.012},
              {"F", 0.015}, {"H", 0.015}, {"A", 0.015}, {"L", 0.01}, {"M", 0.01}, {"T", 0.01}, {"O", 0.01}}
K.PROB_OBJ[#K.PROB_OBJ + 1] = {"C", 0.008}   -- (2.0) objeto CRONO
K.PROB_TOPE = 0.36
-- K.ARMAS_OBJ = {"P", "F", "H", "A", "L", "M"}   (antes)
-- K.ES_ARMA = {P = true, F = true, H = true, A = true, L = true, M = true}   (antes)
K.ARMAS_OBJ = {"P", "F", "H", "A", "L", "M", "T", "O"}
K.ES_ARMA = {P = true, F = true, H = true, A = true, L = true, M = true, T = true, O = true}
K.PIEDAD = 12   -- si pasan 12 seg sin objeto de arma, el siguiente enemigo seguro suelta uno
-- duracion de los objetos con el talento POTENCIA
function K.dur(s) return s * (1 + K.bono("potencia")) end

-- los enemigos sueltan orbes de XP: hay que recogerlos para subir de nivel
K.ORBE_VIDA, K.ORBES_MAX = 5, 70
K.orbesEnPantalla = 0
local function soltarXP(x, y, total, atraer)
    local n = math.max(1, math.min(8, math.ceil(total / 3)))
    local v = total / n
    for _ = 1, n do
        if K.orbesEnPantalla >= K.ORBES_MAX and not atraer then
            -- demasiados orbes: la XP se suma a uno que ya esta (no se pierde y no se alenta el juego)
            for k = #objetos, 1, -1 do
                local o = objetos[k]
                if o.tipo == "E" and not o.muerto then o.xp = o.xp + v; o.tam = 3; break end
            end
        else
            K.orbesEnPantalla = K.orbesEnPantalla + 1
            objetos[#objetos + 1] = {x = x + rnd(-4, 4), y = y + rnd(-3, 3), w = 6, h = 6, vy = 6, vx = rnd(-14, 14),
                                     tipo = "E", xp = v, t = 0, atraer = atraer, tam = (v >= 3) and 3 or 2}
        end
    end
end

local function multiplicadorObjetos()
    local m = 1
    if run.modo == "infinito" then m = math.min(3, 1 + 0.2 * (run.tier - 1))
    else m = 1 + 0.08 * (run.nivel - 1) end
    if j.perk == "suerte" then m = m * (1.5 + 0.1 * j.pPerk) end
    -- return m * (1 + 0.1 * (save.talentos.fortuna or 0))
    -- MaximotOS: talento FORTUNA con mas niveles, nave MINERO y un poco mas en DIFICIL
    return m * (1 + K.bono("fortuna")) * (j.suerteNave or 1) * (run.dificil and 1.2 or 1)
end

local function soltarObjeto(x, y, forzar)
    local tipo = forzar
    if not tipo then
        local m = multiplicadorObjetos()
        local r = rnd()
        -- vida extra: rara (0.3%, la suerte casi no la sube); los jefes siempre sueltan una
        if rnd() < 0.003 * math.min(m, 1.5) then tipo = "V"
        -- antes: objetos que salen flotando: raros (cerca de 1 de cada 15 enemigos en total)
        -- elseif r < 0.015 * m then tipo = "P"
        -- elseif r < 0.030 * m then tipo = "S"
        -- elseif r < 0.045 * m then tipo = "R"
        -- elseif r < 0.057 * m then tipo = "B"
        -- elseif r < 0.067 * m then tipo = "X"
        -- elseif r < 0.55 then tipo = "G" end
        else
            -- MaximotOS: muchos mas objetos (cerca de 1 de cada 6 enemigos), con tope para no llenar la pantalla
            local total = 0
            for _, pr in ipairs(K.PROB_OBJ) do total = total + pr[2] end
            local esc = math.min(m, K.PROB_TOPE / total)
            local acc = 0
            for _, pr in ipairs(K.PROB_OBJ) do
                acc = acc + pr[2] * esc
                if r < acc then tipo = pr[1]; break end
            end
            -- si hace mucho que no sale un arma, sale una seguro
            if not tipo and (run.sinArma or 0) >= K.PIEDAD then tipo = K.ARMAS_OBJ[rnd(#K.ARMAS_OBJ)] end
            if not tipo and r < 0.55 then tipo = "G" end
        end
    end
    if tipo and K.ES_ARMA[tipo] then run.sinArma = 0 end
    if tipo then
        objetos[#objetos + 1] = {x = x, y = y, w = 7, h = 7, vy = 26, tipo = tipo, t = 0}
    end
end

local function recoger(o)
    if V3.recoger(o) then return end   -- (3.0) NOVA, PUNTOS X2 y monedas de la LLUVIA DE ORO
    sonar((o.tipo == "E") and SFX.xp or SFX.objeto)
    if o.tipo == "P" then
        -- PODER: +1 bala por 8 s (ya no es permanente, y no alenta el disparo)
        -- j.poder = 8
        j.poder = K.dur(8)   -- MaximotOS: el talento POTENCIA lo alarga
    elseif o.tipo == "S" then j.escudo = math.max(j.escudo, 6)
    -- elseif o.tipo == "R" then j.rapido = 6
    elseif o.tipo == "R" then j.rapido = K.dur(6)
    -- MaximotOS: objetos de arma nuevos
    elseif o.tipo == "F" then j.fuego = K.dur(10)
    elseif o.tipo == "H" then j.hielo = K.dur(10)
    elseif o.tipo == "A" then j.abanico = K.dur(10)
    elseif o.tipo == "L" then j.rayoPick = K.dur(4); sonar(SFX.laser)
    elseif o.tipo == "M" then
        j.misilPick = K.dur(8); j.timerMisilPick = 0.9
        K.lanzarMisiles(6)
    -- MaximotOS (dic 2026): TORRETA y ORBITAS
    elseif o.tipo == "T" then j.torreta = K.dur(10); j.timerTorreta = 0
    elseif o.tipo == "O" then j.orbitas = K.dur(10)
    elseif o.tipo == "C" then j.crono = K.dur(6); K.onda(j.x, j.y, 40, C.cian, 0.5)   -- (2.0) CRONO
    elseif o.tipo == "B" then j.bombas = math.min(9, j.bombas + 1)
    elseif o.tipo == "V" then j.vidas = math.min(9, j.vidas + 1)
    elseif o.tipo == "X" then ganarXP(j.xpSig * 0.25)
    elseif o.tipo == "G" then run.puntos = run.puntos + 50; ganarXP(1)
    elseif o.tipo == "E" then ganarXP(o.xp or 1)
    end
    if OBJ[o.tipo].nombre ~= "" then flotante(OBJ[o.tipo].nombre, o.x - 8, o.y - 6, OBJ[o.tipo].col) end
end

-- ------------------------------------------------------------------ enemigos
local DEF = {
    bicho    = {w = 9,  h = 7, vida = 1, puntos = 100, vel = 22, xp = 1},
    zigzag   = {w = 7,  h = 6, vida = 1, puntos = 150, vel = 30, xp = 1},
    tirador  = {w = 7,  h = 6, vida = 2, puntos = 200, vel = 26, xp = 2},
    kamikaze = {w = 7,  h = 5, vida = 1, puntos = 250, vel = 35, xp = 2},
    tanque   = {w = 11, h = 7, vida = 6, puntos = 400, vel = 14, xp = 4},
    -- MaximotOS: enemigos nuevos (para que no sea siempre lo mismo)
    divisor   = {w = 9, h = 8, vida = 3, puntos = 300, vel = 20, xp = 3},   -- al morir se parte en 2 minis
    mini      = {w = 5, h = 4, vida = 1, puntos = 80,  vel = 45, xp = 1},
    escudero  = {w = 9, h = 7, vida = 5, puntos = 350, vel = 18, xp = 3},   -- se para y dispara rafagas de 3
    orbitador = {w = 9, h = 9, vida = 4, puntos = 400, vel = 12, xp = 4},   -- da vueltas y suelta anillos
    -- MaximotOS: sorpresas
    ovni      = {w = 11, h = 6, vida = 10, puntos = 2000, vel = 38, xp = 6},  -- OVNI DORADO: cruza y escapa, suelta tesoro
    meteoro   = {w = 7, h = 7, vida = 2, puntos = 60, vel = 75, xp = 1},      -- LLUVIA DE METEORITOS
    -- MaximotOS (dic 2026): enemigos del MUNDO 2 (su movimiento esta en K.MOV)
    saltarin  = {w = 9, h = 8, vida = 3, puntos = 350, vel = 20, xp = 3},   -- se teletransporta y dispara
    minador   = {w = 11, h = 6, vida = 4, puntos = 300, vel = 40, xp = 3},  -- cruza de lado soltando minas
    gusano    = {w = 7, h = 7, vida = 3, puntos = 250, vel = 28, xp = 2},   -- cabeza de un gusano de 5 partes
    gusanoC   = {w = 6, h = 6, vida = 2, puntos = 80,  vel = 28, xp = 1},   -- cola del gusano
    rayador   = {w = 9, h = 8, vida = 5, puntos = 450, vel = 22, xp = 4},   -- avisa y tira un rayo hacia abajo
    sanador   = {w = 9, h = 9, vida = 4, puntos = 500, vel = 15, xp = 4},   -- cura a los enemigos cercanos
}
-- MaximotOS: modo NIVELES con 15 planetas (antes 10). El ultimo es el del REY ALIEN.
local NIVELES_MAX = 15

-- MaximotOS: cada segundo de la partida se pone un poquito mas dificil (Maximo lo pidio).
-- +0.3% por segundo: al minuto 1 los enemigos son 18% mas duros, a los 5 min 90%; tope 2.5x
local function presion() return math.min(2.5, 1 + (run.t or 0) * 0.003) end

-- MaximotOS: que tan fuerte es tu nave ahora (dano por bala y cuantas balas). 1 = nave inicial.
-- Los jefes usan esto completo y los enemigos normales un poco (raiz), para que las mejoras se sigan sintiendo.
local function fuerzaJugador()
    if not j or not j.danoBase then return 1 end
    local _, dano, multi = stats()
    return math.max(1, dano * (1 + 0.15 * ((multi or 1) - 1)))
end

local function crearEnemigo(tipo)
    local d = DEF[tipo]
    local dif = dificultad()
    local p = presion()
    enemigos[#enemigos + 1] = {
        tipo = tipo, spr = SPR[tipo], w = d.w, h = d.h,
        x = 12 + rnd() * (W - 24), y = -8,
        -- vida = d.vida * (1 + 0.18 * (dif - 1)), puntos = d.puntos, xp = d.xp,
        -- vel = d.vel * (1 + 0.06 * (dif - 1)), t = rnd() * 6, fase = rnd() * 6,
        -- vida = d.vida * (1 + 0.18 * (dif - 1)) * p, puntos = d.puntos, xp = d.xp,
        -- MaximotOS: mas vida en cada nivel (+25% por nivel en vez de 18%) y segun lo fuerte de tu nave
        vida = d.vida * (1 + 0.25 * (dif - 1)) * p * math.sqrt(fuerzaJugador()), puntos = d.puntos, xp = d.xp,
        vel = d.vel * (1 + 0.06 * (dif - 1)) * (1 + (p - 1) * 0.4), t = rnd() * 6, fase = rnd() * 6,
        recarga = 1 + rnd() * 2, golpe = 0, lento = 0,
        paradaY = 25 + rnd() * 50, vx = 0, vy = 0, lanzado = false,
    }
    K.alCrear(enemigos[#enemigos])   -- MaximotOS (dic 2026): arreglos de los enemigos nuevos
end
K.crearEnemigo = crearEnemigo

local function tipoAleatorio()
    -- MaximotOS (dic 2026): enemigos nuevos en el MUNDO 2 y en el INFINITO desde la oleada 5
    local nuevo = K.tipoNuevo()
    if nuevo then return nuevo end
    nuevo = V3.tipoExtra()   -- (3.0) enemigo RELAMPAGO
    if nuevo then return nuevo end
    local dif = dificultad()
    -- MaximotOS: los enemigos nuevos van apareciendo en los planetas mas lejanos
    local r2 = rnd()
    if dif >= 3 and r2 < 0.10 then return "divisor" end
    if dif >= 5 and r2 < 0.18 then return "escudero" end
    if dif >= 7 and r2 < 0.25 then return "orbitador" end
    local r = rnd()
    if dif >= 3 and r < 0.12 then return "tanque" end
    if dif >= 2 and r < 0.25 then return "kamikaze" end
    if dif >= 2 and r < 0.45 then return "tirador" end
    if r < 0.7 then return "zigzag" end
    return "bicho"
end

local NOMBRES_JEFE = {"CANGREJO VERDE", "MEDUSA ROSA", "CALAVERA DE FUEGO", "CANGREJO DE HIELO", "MEDUSA ROJA",
    "CALAVERA CIAN", "CANGREJO MORADO", "MEDUSA DORADA", "CALAVERA DEL VACIO"}

local function crearJefe()
    run.jefes = run.jefes + 1
    local n = (run.modo == "niveles") and run.nivel or run.jefes
    -- local vida = 50 + 35 * n
    -- MaximotOS (Maximo dijo que se ponia cada vez mas facil): cada jefe +30% de vida por nivel,
    -- y ademas crece con lo fuerte que sea tu nave (arma, rareza y mejoras)
    -- en MODO DIFICIL el jefe tiene la vida de un jefe 9 planetas mas adelante
    -- local nv = n + ((run.modo == "niveles" and run.dificil) and 9 or 0)
    -- MaximotOS: en INFINITO DIFICIL el jefe es como uno 3 mas adelante
    local nv = n + ((run.modo == "niveles" and run.dificil) and 9 or 0) + ((run.modo == "infinito" and run.dificil) and 3 or 0)
    local vida = math.floor((50 + 35 * nv) * (1 + 0.3 * (nv - 1)) * fuerzaJugador())
    jefeActivo = {
        tipo = "jefe", spr = SPR.jefes[(n - 1) % 9 + 1], w = 21, h = 11,
        x = W / 2, y = -20, vida = vida, vidaMax = vida, xp = 20,
        puntos = 3000 * n, t = 0, recarga = 1.5, golpe = 0, lento = 0, entrando = true, n = n,
    }
    -- if run.modo == "niveles" and n >= 10 then
    -- if run.modo == "niveles" and n >= NIVELES_MAX then   (antes: ahora el REY es solo el planeta 15)
    if run.modo == "niveles" and n >= K.NIVELES_TOTAL then
        K.hidraPoner(jefeActivo)   -- MaximotOS (dic 2026): jefe del MUNDO 2
    elseif run.modo == "niveles" and n == NIVELES_MAX then
        local e = jefeActivo
        e.rey, e.spr, e.w, e.h = true, SPR.rey, 29, 15
        -- antes: e.vida, e.vidaMax, e.puntos, e.invocar = vida * 2, vida * 2, 50000, 6
        -- MaximotOS: el REY tiene 4 FASES; cada una con su barra de vida completa (ver K.FASES_REY)
        e.vidaBase = vida * 1.2
        e.puntos, e.invocar = 50000, 7
        K.reyPonerFase(e, 1)
        aviso("JEFE FINAL", "EL REY ALIEN", 3)
    else
        aviso(NOMBRES_JEFE[(n - 1) % 9 + 1], "DERROTALO Y GANA UNA LLAVE", 2.5)
    end
    enemigos[#enemigos + 1] = jefeActivo
    sonar(SFX.jefe)
end

-- MaximotOS: las balas enemigas muertas se guardan y se reusan (en el jefe salen cientos)
K.poolBE = {}
--[==[ antes:
function K.balaEnemiga(x, y, vx, vy)
    local pool = K.poolBE
    local b = pool[#pool]
    if b then pool[#pool] = nil else b = {w = 3, h = 3} end
    b.x, b.y, b.vx, b.vy, b.muerto = x, y, vx, vy, nil
    balasEnemigas[#balasEnemigas + 1] = b
end
]==]
-- MaximotOS: tope de balas enemigas en pantalla (la consola RK3326 no se alenta en las fases del REY)
K.BE_MAX = 240
--[==[ antes (sin minas):
function K.balaEnemiga(x, y, vx, vy)
    if #balasEnemigas >= K.BE_MAX then return nil end
    local pool = K.poolBE
    local b = pool[#pool]
    if b then pool[#pool] = nil else b = {} end
    b.x, b.y, b.vx, b.vy, b.muerto = x, y, vx, vy, nil
    -- dano (vidas que quita), guia (orbe que te sigue) y tamano se borran al reusar
    b.w, b.h, b.dano, b.guia, b.orbe = 3, 3, nil, nil, nil
    balasEnemigas[#balasEnemigas + 1] = b
    return b
end
]==]
function K.balaEnemiga(x, y, vx, vy)
    if #balasEnemigas >= K.BE_MAX then return nil end
    local pool = K.poolBE
    local b = pool[#pool]
    if b then pool[#pool] = nil else b = {} end
    b.x, b.y, b.vx, b.vy, b.muerto = x, y, vx, vy, nil
    -- dano (vidas que quita), guia (orbe que te sigue), mina y tamano se borran al reusar
    b.w, b.h, b.dano, b.guia, b.orbe, b.mina = 3, 3, nil, nil, nil, nil
    balasEnemigas[#balasEnemigas + 1] = b
    return b
end
-- MaximotOS: manda todas las balas enemigas a la reserva (para reusarlas) y deja la lista vacia
function K.borrarBalasE()
    local pool = K.poolBE
    for i = #balasEnemigas, 1, -1 do
        if #pool < 400 then pool[#pool + 1] = balasEnemigas[i] end
        balasEnemigas[i] = nil
    end
end
local function dispararEnemigo(e, ang, vel)
    -- MaximotOS: en DIFICIL las balas enemigas van 15% mas rapido
    if run and run.dificil then vel = vel * 1.15 end
    -- MaximotOS: el REY va mas rapido en cada fase
    if e.velF then vel = vel * e.velF end
    -- balasEnemigas[#balasEnemigas + 1] = {
    --     x = e.x, y = e.y + (e.h or 6) / 2, w = 3, h = 3,
    --     vx = math.cos(ang) * vel, vy = math.sin(ang) * vel,
    -- }
    -- antes: K.balaEnemiga(e.x, e.y + (e.h or 6) / 2, math.cos(ang) * vel, math.sin(ang) * vel)
    local b = K.balaEnemiga(e.x, e.y + (e.h or 6) / 2, math.cos(ang) * vel, math.sin(ang) * vel)
    if b and e.danoF then b.dano = e.danoF end   -- MaximotOS: las balas del REY pegan mas en cada fase
    -- MaximotOS: en DIFICIL los enemigos (no el jefe) a veces tiran una bala de mas
    if run and run.dificil and e ~= jefeActivo and rnd() < 0.35 then
        local a2 = ang + ((rnd() < 0.5) and 0.2 or -0.2)
        -- balasEnemigas[#balasEnemigas + 1] = {
        --     x = e.x, y = e.y + (e.h or 6) / 2, w = 3, h = 3,
        --     vx = math.cos(a2) * vel, vy = math.sin(a2) * vel,
        -- }
        K.balaEnemiga(e.x, e.y + (e.h or 6) / 2, math.cos(a2) * vel, math.sin(a2) * vel)
    end
    return b
end

local function anguloAlJugador(e) return math.atan2(j.y - e.y, j.x - e.x) end

-- ------------------------------------------------------------------ MaximotOS: FASES DEL REY ALIEN
-- Maximo: "el jefe final debe tener fases, cada fase mucho mas dificil que la anterior".
-- 4 fases, cada una con su barra de vida completa y MAS vida, MAS dano por bala (vidas que quita),
-- balas mas rapidas, dispara mas seguido y ataques nuevos. Entre fases: 2 seg invencible, explota
-- su caparazon, se borran las balas y sale el letrero con lo que dice el REY.
-- dano 1.35 = un golpe quita 1 vida y cada 3 golpes una de mas; 2.46 = 2 vidas y a veces 3.
K.REY_TRANS = 2
K.FASES_REY = {
    {vida = 1.0, dano = 1.0, vel = 1.0, ritmo = 1.0, col = C.rojo,
        atq = {"abanico", "anillo", "apunta", "barrido"}},
    {vida = 1.5, dano = 1.35, vel = 1.1, ritmo = 1.2, col = C.naranja, inv = 7, nInv = 2,
        atq = {"abanico", "espiral", "apunta", "anillo", "barrido", "espiral"},
        titulo = "FASE 2", frase = "MI CORAZA SE ROMPE... Y ME ENOJO!"},
    {vida = 2.2, dano = 1.82, vel = 1.2, ritmo = 1.4, col = C.cian, inv = 6, nInv = 3,
        atq = {"laser", "abanico", "orbes", "espiral", "anillo", "laser", "apunta", "orbes"},
        titulo = "FASE 3", frase = "PRUEBA MI RAYO DEL REY!"},
    {vida = 3.2, dano = 2.46, vel = 1.32, ritmo = 1.65, col = C.rojo, inv = 4.5, nInv = 3,
        atq = {"anillos", "carga", "espiral", "laser", "orbes", "anillos", "carga", "barrido"},
        titulo = "FASE FINAL", frase = "FURIA DEL REY ALIEN!"},
}
K.ROMANOS = {"I", "II", "III", "IV"}

function K.reyPonerFase(e, f)
    local F = K.FASES_REY[f]
    e.fase = f
    e.vidaMax = math.floor(e.vidaBase * F.vida)
    e.vida = e.vidaMax
    e.danoF, e.velF, e.ritmo = F.dano, F.vel, F.ritmo
    e.spr = SPR.reyFases and SPR.reyFases[f] or SPR.rey
    e.pi, e.pt, e.recarga = 1, 0, 1
    e.invocar = F.inv or 99
    e.lzT, e.cg = nil, nil
    e.furia = (f >= 4) or nil
    e.mt = e.mt or 0
    e.esp = e.esp or 0
end

-- la vida de la fase llego a 0 (y no es la ultima): empieza el cambio de fase
function K.reyCambiarFase(e)
    local sig = e.fase + 1
    K.borrarBalasE()
    explotar(e.x, e.y, 70, {C.blanco, C.naranja, C.amarillo, C.rojo})
    K.onda(e.x, e.y, 60, C.blanco, 0.7); K.onda(e.x, e.y, 35, K.FASES_REY[sig].col, 0.5)
    temblor = 0.9
    sonar(SFX.jefe)
    run.puntos = run.puntos + 10000
    flotante("FASE " .. K.ROMANOS[e.fase] .. " SUPERADA! +10000", e.x - 40, e.y + 14, C.amarillo)
    K.reyPonerFase(e, sig)
    e.vida = 0
    e.trans = K.REY_TRANS
    local F = K.FASES_REY[sig]
    aviso(F.titulo, F.frase, 2.8)
end

function K.reySiguiente(e)
    local F = K.FASES_REY[e.fase]
    e.pi = e.pi % #F.atq + 1
    e.pt = 0
    e.lzT, e.cg = nil, nil
    e.recarga = 0.45   -- respiro corto entre ataques
end

-- un disparo del ataque; devuelve el tiempo hasta el siguiente
function K.reyDisparo(e, nombre)
    local n, f = e.n, e.fase
    local fac = math.max(0.55, 1 - n * 0.04)
    local pi = math.pi
    if nombre == "abanico" then
        local m = (f >= 3) and 3 or 2
        for k = -m, m do dispararEnemigo(e, pi / 2 + k * 0.25, 55 + n * 4) end
        return 1.1 * fac
    elseif nombre == "anillo" then
        local cant = 12 + 2 * (f - 1)
        for k = 0, cant - 1 do dispararEnemigo(e, k * 2 * pi / cant + e.t, 45) end
        return 1.3 * fac
    elseif nombre == "apunta" then
        dispararEnemigo(e, anguloAlJugador(e), 90)
        return 0.25 * fac
    elseif nombre == "barrido" then
        dispararEnemigo(e, pi / 2 + math.sin(e.t * 6) * 0.9, 70)
        return 0.1 * fac
    elseif nombre == "espiral" then
        -- espiral de 2 brazos (3 en la FASE FINAL)
        local brazos = (f >= 4) and 3 or 2
        for k = 0, brazos - 1 do dispararEnemigo(e, e.esp + k * 2 * pi / brazos, 50) end
        e.esp = (e.esp + 0.37) % (2 * pi)
        return 0.16
    elseif nombre == "orbes" then
        -- 2 orbes grandes y lentos que te siguen un rato (giran poco: se esquivan moviendote)
        local a = anguloAlJugador(e)
        for k = -1, 1, 2 do
            local b = dispararEnemigo(e, a + k * 0.7, 38)
            if b then b.w, b.h, b.orbe, b.guia = 5, 5, true, 2.4 end
        end
        return 1.6
    elseif nombre == "anillos" then
        -- anillos de 18 balas, cada uno corrido medio hueco (el hueco se ve y se puede pasar)
        e.alt = not e.alt
        for k = 0, 17 do dispararEnemigo(e, k * 2 * pi / 18 + (e.alt and pi / 18 or 0) + e.t * 0.3, 48) end
        return 0.75
    end
    return 1
end

-- RAYO DEL REY: 1 seg de AVISO (lineas rojas y la zona que va a barrer), luego el rayo barre
-- solo el lado donde estabas. Para esquivarlo: pasate al otro lado del REY.
function K.reyLaser(e, dtm)
    if not e.lzT then
        e.lzT = 0
        local s = (j.x < e.x) and 1 or -1
        e.lzA0 = math.pi / 2 + s * 0.85
        e.lzA1 = math.pi / 2 + s * 0.08
        e.lzA = e.lzA0
        e.lzAviso = (e.fase >= 4) and 0.85 or 1.1
        e.lzDur = 1.3
        sonar(SFX.jefe)
    end
    e.lzT = e.lzT + dtm
    local t = e.lzT - e.lzAviso
    if t < 0 then return end
    local p = math.min(1, t / e.lzDur)
    e.lzA = e.lzA0 + (e.lzA1 - e.lzA0) * p
    if t < e.lzDur then
        local c, s = math.cos(e.lzA), math.sin(e.lzA)
        local dx, dy = j.x - e.x, j.y - (e.y + 6)
        if dx * c + dy * s > 0 and math.abs(dx * s - dy * c) < 3.5 then K.perderVida(e.danoF) end
    end
    if t >= e.lzDur + 0.3 then K.reySiguiente(e) end
end

-- EMBESTIDA (FASE FINAL): se pone arriba de ti temblando con una columna roja de aviso,
-- y baja de golpe por esa columna. Para esquivarla: muevete de lado.
function K.reyCarga(e, dtm)
    if not e.cg then
        e.cg, e.cgT = 1, 0
        e.cgX = math.max(20, math.min(W - 20, j.x))
    end
    e.cgT = e.cgT + dtm
    if e.cg == 1 then
        e.x = e.x + (e.cgX - e.x) * math.min(1, 5 * dtm)
        e.y = e.y + (28 - e.y) * math.min(1, 3 * dtm)
        if e.cgT >= 0.95 then e.cg, e.cgT = 2, 0; temblor = math.max(temblor, 0.2) end
    elseif e.cg == 2 then
        e.y = e.y + 230 * dtm
        if e.y >= H - 22 then
            e.cg = 3
            temblor = math.max(temblor, 0.35)
            explotar(e.x, e.y + 6, 14, {C.rojo, C.naranja, C.amarillo})
            -- medio anillo hacia arriba al chocar con el piso
            for k = 0, 6 do dispararEnemigo(e, math.pi + k * math.pi / 6, 45) end
        end
    else
        e.y = e.y - 80 * dtm
        if e.y <= 34 then e.y = 34; K.reySiguiente(e) end
    end
end

function K.reyActualizar(e, dt, dtm)
    -- cambio de fase: invencible, se acomoda en el centro y la barra se vuelve a llenar
    if e.trans then
        e.trans = e.trans - dt
        e.vida = e.vidaMax * math.max(0, 1 - e.trans / K.REY_TRANS)
        e.x = e.x + (W / 2 - e.x) * math.min(1, 3 * dt)
        e.y = e.y + (34 - e.y) * math.min(1, 3 * dt)
        if rnd() < 0.3 then explotar(e.x + rnd(-14, 14), e.y + rnd(-7, 7), 3, {C.blanco, C.naranja, C.amarillo}) end
        temblor = math.max(temblor, 0.12)
        if e.trans <= 0 then
            e.trans = nil
            e.vida = e.vidaMax
            K.onda(e.x, e.y, 45, K.FASES_REY[e.fase].col, 0.5)
        end
        return
    end
    local F = K.FASES_REY[e.fase]
    -- aliados (desde la FASE 2): kamikazes; en la FASE 3 tambien un tirador
    if F.inv then
        e.invocar = e.invocar - dtm
        if e.invocar <= 0 then
            e.invocar = F.inv
            if #enemigos < 10 then
                for k = 1, F.nInv do
                    crearEnemigo((e.fase == 3 and k == 3) and "tirador" or "kamikaze")
                    local m = enemigos[#enemigos]
                    m.x, m.y = e.x + rnd(-15, 15), e.y + 8
                end
            end
        end
    end
    local nombre = F.atq[e.pi]
    e.pt = e.pt + dtm
    if nombre == "laser" then
        K.reyLaser(e, dtm)
    elseif nombre == "carga" then
        K.reyCarga(e, dtm)
    else
        e.mt = e.mt + dtm
        local objX = W / 2 + math.sin(e.mt * (0.8 + 0.2 * (e.fase - 1))) * 70
        e.x = e.x + (objX - e.x) * math.min(1, 4 * dt)
        e.y = e.y + (34 - e.y) * math.min(1, 3 * dt)
        e.recarga = e.recarga - dtm * e.ritmo
        if e.recarga <= 0 then e.recarga = K.reyDisparo(e, nombre) end
        if e.pt >= 4 then K.reySiguiente(e) end
    end
end

-- ------------------------------------------------------------------ MaximotOS: LOGROS, COMBO y sorpresas
-- Cada logro se gana una sola vez y da oro (o llaves). Sale un aviso en la partida.
local LOGROS = {
    {id = "enemigos100",  nombre = "CAZADOR",          premio = 200,  cond = function(c) return c.enemigos >= 100 end},
    {id = "enemigos1000", nombre = "EXTERMINADOR",     premio = 1000, cond = function(c) return c.enemigos >= 1000 end},
    {id = "enemigos5000", nombre = "LEYENDA GALACTICA", llaves = 5,   cond = function(c) return c.enemigos >= 5000 end},
    {id = "jefes5",       nombre = "MATA JEFES",       premio = 500,  cond = function(c) return c.jefes >= 5 end},
    {id = "jefes25",      nombre = "REY DE JEFES",     llaves = 3,    cond = function(c) return c.jefes >= 25 end},
    {id = "combo25",      nombre = "COMBO X25",        premio = 300,  cond = function(c) return c.mejorCombo >= 25 end},
    {id = "combo100",     nombre = "COMBO X100",       llaves = 2,    cond = function(c) return c.mejorCombo >= 100 end},
    {id = "ovni1",        nombre = "CAZA OVNIS",       premio = 400,  cond = function(c) return c.ovnis >= 1 end},
    {id = "ovni10",       nombre = "EXPERTO EN OVNIS", llaves = 3,    cond = function(c) return c.ovnis >= 10 end},
    {id = "meteoros50",   nombre = "ROMPE ROCAS",      premio = 300,  cond = function(c) return c.meteoros >= 50 end},
    {id = "meteoros500",  nombre = "ESCUDO PLANETARIO", llaves = 2,   cond = function(c) return c.meteoros >= 500 end},
}
local function revisarLogros()
    local c = save.cuenta
    for _, L in ipairs(LOGROS) do
        if not save.logros[L.id] and L.cond(c) then
            save.logros[L.id] = true
            if L.llaves then save.llaves = save.llaves + L.llaves else save.oro = save.oro + L.premio end
            -- if run then aviso("LOGRO: " .. L.nombre, L.llaves and ("+" .. L.llaves .. " LLAVES") or ("+" .. L.premio .. " ORO"), 2.5) end   (antes)
            -- sonar(SFX.cofre)   (antes)
            -- (logros) ahora cada uno tambien es un LOGRO nuevo con su cartel de PUNTOS MAXIMOT (sin aviso doble);
            -- el premio de oro o llaves se sigue dando igual
            if run and not K.LG then aviso("LOGRO: " .. L.nombre, L.llaves and ("+" .. L.llaves .. " LLAVES") or ("+" .. L.premio .. " ORO"), 2.5) end
            if not K.LG then sonar(SFX.cofre) end
            guardar()
        end
    end
end

-- COMBO: cada enemigo que matas seguido (sin que pasen 2.5 seg ni te peguen) suma.
-- Mas combo = mas puntos, y en x10, x25, x50, x100 te da oro extra al terminar.
local function sumarCombo(e)
    run.combo = (run.combo or 0) + 1
    run.comboT = 2.5
    local mult = math.min(4, 1 + math.floor(run.combo / 10) * 0.5)
    run.puntos = run.puntos + math.floor(e.puntos * (mult - 1))
    if run.combo > save.cuenta.mejorCombo then save.cuenta.mejorCombo = run.combo end
    for _, hito in ipairs({10, 25, 50, 100, 200}) do
        if run.combo == hito then
            run.oroCombo = (run.oroCombo or 0) + hito * 2
            flotante("COMBO X" .. hito .. "! +" .. hito * 2 .. " ORO", math.max(2, e.x - 30), e.y - 8, C.naranja)
            sonar(SFX.xp)
        end
    end
end

local function matarEnemigo(e)
    if e.muerto then return end
    e.muerto = true
    V3.alMorir(e)   -- (3.0) talento FAMA, PUNTOS X2 y NAVE NODRIZA
    run.puntos = run.puntos + e.puntos
    -- MaximotOS: combo, cuentas para logros y tesoros de sorpresas
    sumarCombo(e)
    local c = save.cuenta
    c.enemigos = c.enemigos + 1
    if e == jefeActivo then c.jefes = c.jefes + 1 end
    if e.tipo == "meteoro" then c.meteoros = c.meteoros + 1 end
    if e.tipo == "ovni" then
        c.ovnis = c.ovnis + 1
        for i = 1, 10 do soltarObjeto(e.x + rnd(-15, 15), e.y + rnd(-4, 4), (i <= 1) and "P" or "G") end
        run.oroCombo = (run.oroCombo or 0) + 150
        if rnd() < 0.3 then
            save.llaves = save.llaves + 1
            aviso("OVNI DERRIBADO!", "+150 ORO Y UNA LLAVE!", 2.5)
        else
            aviso("OVNI DERRIBADO!", "+150 ORO", 2)
        end
        explotar(e.x, e.y, 40, {C.amarillo, C.naranja, C.blanco})
    end
    revisarLogros()
    sonar(SFX.explosion)
    if e == jefeActivo then
        explotar(e.x, e.y, 90)
        K.onda(e.x, e.y, 50, C.amarillo, 0.7); K.onda(e.x, e.y, 30, C.blanco, 0.45)   -- MaximotOS
        temblor = 0.6
        for i = 1, 8 do soltarObjeto(e.x + rnd(-20, 20), e.y + rnd(-5, 5), (i <= 2) and "P" or "G") end
        soltarObjeto(e.x, e.y, "V")
        jefeActivo = nil
        save.llaves = save.llaves + 1
        guardar()
        aviso("LLAVE +1!", "ABRE COFRES EN EL MENU", 2.5)
        flotante("+" .. e.puntos, e.x - 12, e.y, C.amarillo)
        -- MaximotOS: premio extra por vencer las 4 FASES del REY (mas oro en DIFICIL)
        if e.rey then
            local bono = run.dificil and 4000 or 2000
            run.oroCombo = (run.oroCombo or 0) + bono
            run.puntos = run.puntos + 25000
            save.llaves = save.llaves + 2
            run.reyFases = #K.FASES_REY
            K.borrarBalasE()
            guardar()
            aviso("VENCISTE LAS 4 FASES!", "+3 LLAVES Y +" .. bono .. " ORO", 3)
        end
        if run.modo == "niveles" then run.nivelListo = 3 end
    else
        explotar(e.x, e.y, 12)
        K.onda(e.x, e.y, (e.w or 7) + 4, (e.tipo == "ovni") and C.amarillo or C.blanco, 0.25)   -- MaximotOS
        temblor = math.max(temblor, 0.08)
        soltarObjeto(e.x, e.y)
        -- el DIVISOR se parte en 2 minis rapidos
        if e.tipo == "divisor" then
            for k = -1, 1, 2 do
                crearEnemigo("mini")
                local m = enemigos[#enemigos]
                m.x, m.y = e.x + k * 5, e.y
                m.vx = k * 40
            end
        end
    end
    -- el jefe suelta su XP y vuela sola hacia ti
    soltarXP(e.x, e.y, e.xp, e == jefeActivo or e.jefe)
end

local function danar(e, d)
    if e.muerto or e.entrando then return end   -- los jefes no reciben dano mientras entran
    if e.trans then return end   -- MaximotOS: el REY es invencible mientras cambia de fase
    e.vida = e.vida - d
    e.golpe = 0.06
    -- antes: if e.vida <= 0 then matarEnemigo(e) end
    -- MaximotOS: el REY solo muere en su ultima fase; antes pasa a la siguiente
    if e.vida <= 0 then
        if e.rey and e.fase and e.fase < #K.FASES_REY then K.reyCambiarFase(e) else matarEnemigo(e) end
    end
end

-- ------------------------------------------------------------------ disparos del jugador
local function nuevaBala(x, y, vx, vy, dano, extra)
    -- local b = {x = x, y = y, w = 2, h = 5, vx = vx, vy = vy, dano = dano, golpeados = {}, perfora = (j.evo.disparo and 1 or 0)}
    -- MaximotOS: golpeados se crea solo al atravesar. (Se probo reusar las balas muertas, pero borrar
    -- sus campos con pairs() hacia el juego MAS lento con LuaJIT; por eso se crean nuevas.)
    local b = {}
    b.x, b.y, b.w, b.h, b.vx, b.vy, b.dano, b.perfora = x, y, 2, 5, vx, vy, dano, (j.evo.disparo and 1 or 0)
    local mun = j.municion
    if mun == "perforante" then b.perfora = 2
    elseif mun == "explosiva" then b.explosiva = true
    elseif mun == "helada" then b.helada = true
    elseif mun == "estelar" then b.perfora = 3; b.explosiva = true; b.helada = true   -- DIVINA SS
    elseif mun == "rebote" then b.rebota = 2      -- MaximotOS: municiones nuevas
    elseif mun == "chispa" then b.chispa = true end
    -- b.col = MUNICIONES[mun].col
    b.col = (MUNICIONES[mun] or MUNICIONES.normal).col
    -- MaximotOS: objetos FUEGO y HIELO
    if j.fuego > 0 then b.explosiva = true; b.col = C.naranja end
    if j.hielo > 0 then b.helada = true; b.col = C.cian end
    -- MaximotOS: talento CRITICO: a veces la bala hace el doble
    if j.critico > 0 and rnd() < j.critico then b.dano = b.dano * 2 end
    -- mejora TELEDIRIGIDAS: las balas giran hacia el enemigo mas cercano (mas fuerte con cada nivel)
    local tele = j.m.teledirigida or 0
    if tele > 0 then
        b.homing = true; b.tele = true
        b.giro = 0.9 + 0.9 * tele + (j.evo.teledirigida and 4 or 0)
        -- if j.evo.teledirigida then b.dano = b.dano * 1.2; b.col = C.cian end
        -- MaximotOS: al EVOLUCIONAR, tus balas se vuelven MISILES TELEDIRIGIDOS (idea de Maximo)
        if j.evo.teledirigida then
            b.dano = b.dano * 1.35; b.col = C.naranja
            b.misil = true; b.w = 3; b.h = 6
        end
    end
    if extra then for k, v in pairs(extra) do b[k] = v end end
    -- mejora BALAS GRANDES: +50% de tamano y +20% de dano por nivel; EVO: atraviesan 3 enemigos mas
    local tam = j.m.tamano or 0
    if tam > 0 then
        b.esc = 1 + 0.5 * tam
        b.w = math.ceil(b.w * b.esc); b.h = math.ceil(b.h * b.esc)
        b.dano = b.dano * (1 + 0.2 * tam)
    end
    if j.evo.tamano then b.perfora = b.perfora + 3 end
    -- MaximotOS (lag del INFINITO): maximo 400 balas tuyas a la vez; si hay mas se quita la mas vieja
    if #balas >= 400 then
        for k = 1, #balas do if not balas[k].muerto then balas[k].muerto = true; break end end
    end
    balas[#balas + 1] = b
    return b
end

-- MaximotOS: cada arma tiene su forma EVOLUCIONADA (j.etapa 1 en P5, 2 en P15) con otro color y poder
local function disparar()
    local _, dano, multi = stats()
    local e = j.etapa or 0
    if j.canon == "normal" then
        for i = 1, multi do
            local off = (i - (multi + 1) / 2)
            -- nuevaBala(j.x + off * 4, j.y - 4, off * 10, -200, dano)
            local b = nuevaBala(j.x + off * 4, j.y - 4, off * 10, -200, dano)
            if e >= 1 then   -- PLASMA: balas rosas mas grandes que atraviesan
                b.perfora = b.perfora + 1; b.w = b.w + 1; b.h = b.h + 1; b.col = C.rosa; b.dano = b.dano * 1.15
            end
        end
        if e >= 2 then   -- SUPERSOL: cada 4 tiros sale una bola solar que explota
            j.contTiro = (j.contTiro or 0) + 1
            if j.contTiro % 4 == 0 then
                local b = nuevaBala(j.x, j.y - 6, 0, -140, dano * 3, {explosiva = true, radio = 26})
                b.w = math.max(b.w, 7); b.h = math.max(b.h, 7); b.perfora = b.perfora + 2
                b.col = C.amarillo; b.sol = true
            end
        end
    elseif j.canon == "disperso" then
        -- local n = multi + 1
        local n = multi + 1 + e   -- AURORA +1 bala, TEMPESTAD +2
        for i = 1, n do
            local ang = -math.pi / 2 + (i - (n + 1) / 2) * 0.22
            -- nuevaBala(j.x, j.y - 4, math.cos(ang) * 180, math.sin(ang) * 180, dano * 0.8)
            local b = nuevaBala(j.x, j.y - 4, math.cos(ang) * 180, math.sin(ang) * 180, dano * 0.8)
            if e >= 1 then
                b.rebota = math.max(b.rebota or 0, e)   -- rebotan en las paredes
                -- AURORA: verde y cian; TEMPESTAD: morado y rosa
                if e >= 2 then b.col = (i % 2 == 0) and C.morado or C.rosa
                else b.col = (i % 2 == 0) and C.verde or C.cian end
                if e >= 2 then b.dano = b.dano * 1.2 end
            end
        end
    elseif j.canon == "laser" then
        for i = 1, multi do
            local off = (i - (multi + 1) / 2)
            local b = nuevaBala(j.x + off * 3, j.y - 5, 0, -320, dano * 0.7)
            b.perfora = b.perfora + (j.armaUnica and 99 or 2)
            b.h = 8; b.w = 1; b.col = j.armaUnica and C.rosa or C.cian
            if e >= 2 then b.w = 3; b.perfora = 99; b.dano = b.dano * 1.3; b.col = C.blanco end   -- QUASAR
        end
        if e >= 1 then   -- PRISMA: 2 rayos de colores en diagonal
            for k = -1, 1, 2 do
                local b = nuevaBala(j.x, j.y - 5, k * 70, -300, dano * 0.5)
                b.perfora = b.perfora + 2; b.h = 7; b.w = 1; b.prisma = true
            end
        end
    elseif j.canon == "misiles" then
        for i = 1, multi do
            local off = (i - (multi + 1) / 2)
            local b = nuevaBala(j.x + off * 5, j.y - 4, off * 30, -110, dano * 1.3, {homing = true, w = 3, h = 4})
            if j.armaUnica then b.explosiva = true; b.col = C.rosa end
            if e >= 2 then b.explosiva = true; b.radio = 28; b.dano = b.dano * 1.25; b.col = C.morado end   -- HURACAN
            if e >= 1 then   -- ENJAMBRE: un mini misil extra
                local m = nuevaBala(j.x + off * 5 + 3, j.y - 2, off * 30 + 40, -90, dano * 0.6, {homing = true, w = 2, h = 3})
                m.col = C.verde
            end
        end
    elseif j.canon == "onda" then
        -- MaximotOS: arma nueva ONDA: balas que serpentean de lado a lado
        for i = 1, multi do
            local off = (i - (multi + 1) / 2)
            local b = nuevaBala(j.x + off * 4, j.y - 4, 0, -170, dano * 1.1)
            b.onda = 70 + 20 * e; b.ondaT = 0; b.fase = (i % 2 == 0) and math.pi or 0
            b.col = C.azul
            if e >= 1 then b.perfora = b.perfora + 1; b.w = 3; b.h = 4; b.col = C.cian end    -- MAREA
            if e >= 2 then b.helada = true; b.dano = b.dano * 1.3; b.col = C.blanco end      -- TSUNAMI
        end
    elseif K.DISPARO[j.canon] then
        K.DISPARO[j.canon](dano, multi, e)   -- MaximotOS (dic 2026): SIERRA, BUMERAN y LANZALLAMAS
    end
    -- MaximotOS: objeto ABANICO (+2 balas en diagonal) y nave MANTARRAYA (dispara de lado)
    if j.abanico > 0 then
        for k = -1, 1, 2 do
            local a = -math.pi / 2 + k * 0.35
            local b = nuevaBala(j.x, j.y - 4, math.cos(a) * 190, math.sin(a) * 190, dano * 0.7)
            b.col = C.rosa
        end
    end
    if j.lateral then
        for k = -1, 1, 2 do nuevaBala(j.x + k * 3, j.y, k * 150, -100, dano * 0.6) end
    end
    sonar(SFX.disparo)
end

-- MaximotOS: lanza n misiles que buscan enemigos (objeto MISILES)
function K.lanzarMisiles(n)
    local _, dano = stats()
    for k = 1, n do
        local off = k - (n + 1) / 2
        nuevaBala(j.x + off * 4, j.y, off * 25, -80, dano * 2, {homing = true, w = 3, h = 4, col = C.naranja, perfora = 0, explosiva = true})
    end
end

-- MaximotOS: rayos dibujados (nave TRUENO y municion CHISPA)
function K.rayo(x1, y1, x2, y2)
    if not run or #run.rayos >= 12 then return end
    run.rayos[#run.rayos + 1] = {x1, y1, x2, y2, t = 0.15}
end

-- MaximotOS: enemigo mas cercano que no este en "excluir" y a menos de maxD
function K.cercano(x, y, excluir, maxD)
    local mejor, md = nil, (maxD or 9999) ^ 2
    for _, e in ipairs(enemigos) do
        if not e.muerto and e.y > 0 and not (excluir and excluir[e]) then
            local d = (e.x - x) ^ 2 + (e.y - y) ^ 2
            if d < md then mejor, md = e, d end
        end
    end
    return mejor
end

-- MaximotOS: lunas de la nave SATELITE: dan vueltas a tu alrededor
function K.posLuna(k)
    local a = tiempo * 3 + (k - 1) * 2 * math.pi / math.max(1, j.lunas)
    return j.x + math.cos(a) * 14, j.y + math.sin(a) * 14
end
-- MaximotOS: nivel del laser automatico (la mejora LASER, o 3 con el objeto RAYO)
function K.nivelLaser()
    local nl = j.m.laser or 0
    if (j.rayoPick or 0) > 0 then nl = math.max(nl, 3) end
    return nl
end
--[==[ antes (solo las lunas del SATELITE):
function K.lunaToca(x, y, r)
    r = r or 4
    for k = 1, j.lunas do
        local lx, ly = K.posLuna(k)
        if (lx - x) ^ 2 + (ly - y) ^ 2 < r * r then return true end
    end
    return false
end
]==]
-- MaximotOS (dic 2026): tambien las 3 cuchillas del objeto ORBITAS
function K.lunaToca(x, y, r)
    r = r or 4
    for k = 1, j.lunas do
        local lx, ly = K.posLuna(k)
        if (lx - x) ^ 2 + (ly - y) ^ 2 < r * r then return true end
    end
    if (j.orbitas or 0) > 0 then
        local r2 = (r + 1) * (r + 1)
        for k = 1, 3 do
            local ox, oy = K.posOrbita(k)
            if (ox - x) ^ 2 + (oy - y) ^ 2 < r2 then return true end
        end
    end
    return false
end

local function enemigoMasCercano(x, y)
    local mejor, md = nil, math.huge
    for _, e in ipairs(enemigos) do
        if not e.muerto and e.y > 0 then
            local d = (e.x - x) ^ 2 + (e.y - y) ^ 2
            if d < md then mejor, md = e, d end
        end
    end
    return mejor
end

local function usarBomba()
    if estado ~= "jugando" or j.bombas <= 0 then return end
    j.bombas = j.bombas - 1
    sonar(SFX.bomba)
    temblor = 0.5
    balasEnemigas = {}
    local _, dano = stats()
    for _, e in ipairs(enemigos) do danar(e, 10 * dano) end
    for _ = 1, 60 do explotar(rnd() * W, rnd() * H, 1, {C.blanco, C.amarillo, C.naranja}) end
    K.onda(j.x, j.y, 150, C.amarillo, 0.55)   -- MaximotOS: onda gigante de la bomba
    j.invencible = math.max(j.invencible, 1)
end

local finEspera = 0
local function terminarPartida()
    estado = "gameover"
    finEspera = 0.7
    -- MaximotOS: el INFINITO DIFICIL guarda sus propios records (puntos, tiempo y mejor oleada)
    if run.modo == "infinito" and run.dificil then
        if run.puntos > (save.recordInfDif or 0) then save.recordInfDif = run.puntos; run.nuevoRecord = true end
        if run.t > (save.tiempoInfDif or 0) then save.tiempoInfDif = run.t end
        if run.tier > (save.mejorOleadaDif or 0) then save.mejorOleadaDif = run.tier; run.nuevaOleada = true end
    elseif run.modo == "infinito" then
        if run.puntos > save.recordInfinito then save.recordInfinito = run.puntos; run.nuevoRecord = true end
        if run.t > save.mejorTiempo then save.mejorTiempo = run.t end
        if run.tier > (save.mejorOleada or 0) then save.mejorOleada = run.tier; run.nuevaOleada = true end
    else
        if run.puntos > save.recordNiveles then save.recordNiveles = run.puntos; run.nuevoRecord = true end
    end
    -- recompensas de cuenta (una sola vez por partida)
    if not run.recompensado then
        run.recompensado = true
        local oro = math.floor(run.puntos / 40) + run.jefes * 60
        oro = oro + (run.oroCombo or 0)   -- MaximotOS: oro de combos y OVNIS
        if run.modo == "niveles" then oro = oro + (run.nivel - 1) * 30 end
        -- MaximotOS: DIFICIL da +50% de oro, la nave MINERO +50% y el talento CODICIA mas
        oro = math.floor(oro * (run.dificil and 1.5 or 1) * (j.oroNave or 1) * (1 + K.bono("codicia")))
        run.oroGanado = oro
        save.oro = save.oro + oro
        run.xpCuenta = math.floor(run.t * 1.5) + run.jefes * 40 + j.nivel * 5
        save.cuentaXP = save.cuentaXP + run.xpCuenta
        run.subioCuenta = 0
        run.llavesCuenta, run.oroCuenta = 0, 0
        while save.cuentaXP >= 100 + 60 * (save.cuentaNivel - 1) do
            save.cuentaXP = save.cuentaXP - (100 + 60 * (save.cuentaNivel - 1))
            save.cuentaNivel = save.cuentaNivel + 1
            -- save.llaves = save.llaves + 1
            -- MaximotOS (idea de Maximo): mas recompensas por cada nivel de cuenta:
            -- 1 llave + oro (mas oro en niveles altos), y cada 5 niveles 2 llaves extra
            local llaves = 1 + ((save.cuentaNivel % 5 == 0) and 2 or 0)
            local oroN = 150 + 25 * save.cuentaNivel
            save.llaves = save.llaves + llaves
            save.oro = save.oro + oroN
            run.llavesCuenta = run.llavesCuenta + llaves
            run.oroCuenta = run.oroCuenta + oroN
            run.subioCuenta = run.subioCuenta + 1
        end
    end
    guardar()
end

-- antes: local function perderVida()
-- MaximotOS: dano = vidas que quita el golpe (las balas del REY pegan mas en cada fase; nil o 1 = una vida)
local function perderVida(dano)
    if j.invencible > 0 then return end
    -- caparazon (TORTUGA): a veces el golpe no hace dano
    if j.caparazon > 0 and rnd() < j.caparazon then
        j.invencible = 0.8
        sonar(SFX.golpe)
        flotante("BLOQUEADO", j.x - 18, j.y - 12, C.verde)
        explotar(j.x, j.y, 6, {C.verde, C.blanco})
        return
    end
    if j.escudo > 0 then
        j.escudo = 0
        j.invencible = 1
        sonar(SFX.golpe)
        explotar(j.x, j.y, 10, {C.cian, C.blanco})
        return
    end
    sonar(SFX.muerte)
    explotar(j.x, j.y, 40, {C.blanco, C.rojo, C.naranja})
    K.onda(j.x, j.y, 24, C.rojo, 0.4)   -- MaximotOS
    temblor = 0.4
    j.vidas = j.vidas - 1
    -- MaximotOS: lo que pasa de 1 se va juntando; cada vez que junta 1 entera quita una vida mas
    if dano and dano > 1 then
        j.heridaExtra = (j.heridaExtra or 0) + dano - 1
        local extra = math.floor(j.heridaExtra + 1e-6)
        if extra > 0 then
            j.heridaExtra = j.heridaExtra - extra
            j.vidas = j.vidas - extra
            flotante("-" .. (1 + extra) .. " VIDAS", j.x - 16, j.y - 16, C.rojo)
        end
    end
    if (run.combo or 0) >= 5 then flotante("COMBO PERDIDO", j.x - 24, j.y - 14, C.rojo) end
    run.combo = 0   -- MaximotOS: si te pegan se pierde el combo
    j.m.disparo = math.max(0, j.m.disparo - 1)
    j.invencible = 2.5
    if j.armadura == "capa" then j.invencible = j.invencible + ({0.5, 0.8, 1.1, 1.5, 2, 2.4, 2.8, 3.5})[j.rArmadura] end
    if j.fantasma then j.invencible = j.invencible + 1.5 end
    balasEnemigas = {}
    if j.vidas <= 0 then
        if j.revivir > 0 then
            j.revivir = j.revivir - 1
            j.vidas = 2
            aviso("REVIVISTE!", "PERK REVIVIR", 2)
        else
            terminarPartida()
        end
    end
end
K.perderVida = perderVida   -- MaximotOS: para el RAYO DEL REY (se define antes que esta funcion)

-- ------------------------------------------------------------------ control de oleadas
local function actualizarOleadas(dt)
    if run.modo == "infinito" then
        -- local tier = math.floor(run.t / 30) + 1
        -- MaximotOS: en DIFICIL las oleadas llegan cada 25 seg y hay jefe cada 3 oleadas (antes 4)
        local tier = math.floor(run.t / (run.dificil and 25 or 30)) + 1
        if tier > run.tier then
            run.tier = tier
            -- aviso("DIFICULTAD " .. tier, "MAS ENEMIGOS Y MAS MEJORAS!", 2.2)
            aviso("OLEADA " .. tier, "MAS ENEMIGOS Y MAS MEJORAS!", 2.2)
            -- if tier % 4 == 0 then run.jefePendiente = true end
            if tier % (run.dificil and 3 or 4) == 0 then run.jefePendiente = true end
        end
        if jefeActivo then
            run.timerSalida = run.timerSalida - dt * 0.3     -- pocos enemigos con el jefe
        else
            if run.jefePendiente then
                run.jefePendiente = false
                crearJefe()
                return
            end
            -- run.timerSalida = run.timerSalida - dt
            run.timerSalida = run.timerSalida - dt * presion()   -- MaximotOS: salen mas seguido con el tiempo
        end
        if run.timerSalida <= 0 then
            crearEnemigo(tipoAleatorio())
            -- run.timerSalida = math.max(0.18, 0.95 - 0.07 * (run.tier - 1))
            run.timerSalida = math.max(0.18, 0.95 - 0.07 * (run.tier - 1)) / (run.dificil and 1.35 or 1)   -- DIFICIL: mas enemigos
        end
    else
        -- modo niveles
        if run.nivelListo > 0 then
            run.nivelListo = run.nivelListo - dt
            if run.nivelListo <= 0 then
                -- if run.nivel >= 10 then
                --     save.nivelMax = 10
                -- MaximotOS (dic 2026): el planeta 20 (HIDRA) termina el MUNDO 2
                if run.nivel >= K.NIVELES_TOTAL then K.ganarMundo2(); return end
                -- if run.nivel >= NIVELES_MAX then   (antes)
                if run.nivel == NIVELES_MAX then
                    if run.dificil then
                        save.nivelMaxDif = NIVELES_MAX
                        if not save.ganoDificil then save.ganoDificil = true; save.llaves = save.llaves + 10 end
                    else
                        save.nivelMax = NIVELES_MAX
                        save.dificilAbierto = true   -- ganaste los 15 planetas: se abre el MODO DIFICIL
                        save.nivelMax2 = math.max(tonumber(save.nivelMax2) or 0, NIVELES_MAX + 1)   -- y el MUNDO 2
                        run.abrioMundo2 = true
                    end
                    terminarPartida()
                    run.primeraVez = not save.tiene.nave.corona
                    if run.primeraVez then
                        save.tiene.nave.corona = true
                        save.llaves = save.llaves + 3
                        guardar()
                    end
                    run.finalT = 0
                    estado = "final"
                    return
                end
                run.nivel = run.nivel + 1
                -- save.nivelMax = math.max(save.nivelMax, run.nivel)
                if run.dificil then save.nivelMaxDif = math.max(save.nivelMaxDif or 1, run.nivel)
                elseif K.esMundo2(run.nivel) then save.nivelMax2 = math.max(tonumber(save.nivelMax2) or 0, run.nivel)   -- MaximotOS (dic 2026)
                else save.nivelMax = math.max(save.nivelMax, run.nivel) end
                guardar()
                run.oleada = 0
                run.oleadasNivel = 0
                run.porSalir = 0
                run.timerSalida = 1.5
                aviso("NIVEL " .. run.nivel, "TUS MEJORAS SE QUEDAN", 2.5)
                K.premioPlaneta(run.nivel - 1)   -- MaximotOS (dic 2026): arma nueva al ganar el 16 y el 18
            end
            return
        end
        if run.oleadasNivel == 0 then
            -- run.oleadasNivel = 2 + math.ceil(run.nivel / 2)
            run.oleadasNivel = 2 + run.nivel   -- MaximotOS (idea de Maximo): nivel 1 = 3 oleadas, 2 = 4, 3 = 5 ... 10 = 12
            -- MaximotOS (dic 2026): en el MUNDO 2 hay menos oleadas (16 = 4 ... 20 = 8) pero mas llenas
            if K.esMundo2(run.nivel) then run.oleadasNivel = run.nivel - NIVELES_MAX + 3 end
            run.oleada = 0
        end
        -- run.timerSalida = run.timerSalida - dt
        run.timerSalida = run.timerSalida - dt * presion()   -- MaximotOS: salen mas seguido con el tiempo
        if run.porSalir > 0 then
            if run.timerSalida <= 0 then
                crearEnemigo(tipoAleatorio())
                run.porSalir = run.porSalir - 1
                run.timerSalida = math.max(0.2, 0.7 - run.nivel * 0.045)
            end
        elseif #enemigos == 0 and not jefeActivo and run.timerSalida <= 0 then
            if run.oleada < run.oleadasNivel then
                run.oleada = run.oleada + 1
                run.porSalir = 12 + run.nivel * 3 + run.oleada * 3   -- oleadas mas llenas (antes 8 + 2n + 2o)
                if K.esMundo2(run.nivel) then run.porSalir = 20 + (run.nivel - NIVELES_MAX) * 4 + run.oleada * 3 end   -- MaximotOS (dic 2026)
                run.timerSalida = 1.2
                aviso("NIVEL " .. run.nivel, "OLEADA " .. run.oleada .. "/" .. run.oleadasNivel, 1.8)
            else
                crearJefe()
            end
        end
    end
end

-- ------------------------------------------------------------------ actualizar partida
local function actualizarEnemigo(e, dt)
    local dtm = (e.lento > 0) and dt * 0.45 or dt
    e.lento = math.max(0, e.lento - dt)
    e.t = e.t + dt
    e.golpe = math.max(0, e.golpe - dt)
    local dif = dificultad()

    if e == jefeActivo then
        if e.entrando then
            e.y = e.y + 20 * dt
            if e.y >= 34 then e.entrando = false end
            return
        end
        --[==[ antes: el REY se enfurecia a la mitad de su vida (una sola vez)
        if e.rey and not e.furia and e.vida < e.vidaMax / 2 then
            e.furia = true
            balasEnemigas = {}
            temblor = 0.8
            aviso("EL REY SE ENFURECE!", "CUIDADO CON SUS ALIADOS", 2.5)
            sonar(SFX.jefe)
        end
        ]==]
        -- MaximotOS: el REY ahora tiene 4 FASES (K.reyActualizar)
        if e.rey and e.fase then K.reyActualizar(e, dt, dtm); return end
        if e.hidra then K.hidraActualizar(e, dt, dtm); return end   -- MaximotOS (dic 2026): HIDRA DEL VACIO
        -- MaximotOS: los jefes normales tienen una 2a fase sencilla a la mitad de su vida: disparan mas seguido
        if not e.rey and not e.enojado and e.vida < e.vidaMax / 2 then
            e.enojado = true
            temblor = math.max(temblor, 0.4)
            aviso("EL JEFE SE ENOJA!", "AHORA DISPARA MAS RAPIDO", 2)
            sonar(SFX.jefe)
        end
        e.x = W / 2 + math.sin(e.t * (e.furia and 1.4 or 0.8)) * 70
        if e.furia then
            e.invocar = e.invocar - dtm
            if e.invocar <= 0 then
                e.invocar = 5
                for _ = 1, 2 do
                    crearEnemigo("kamikaze")
                    local k = enemigos[#enemigos]
                    k.x, k.y = e.x + rnd(-15, 15), e.y + 8
                end
            end
        end
        -- antes: e.recarga = e.recarga - dtm * (e.furia and 1.5 or 1)
        e.recarga = e.recarga - dtm * (e.furia and 1.5 or 1) * (e.enojado and 1.3 or 1)
        if e.recarga <= 0 then
            local patron = math.floor(e.t / 4) % 4
            if patron == 0 then
                for k = -2, 2 do dispararEnemigo(e, math.pi / 2 + k * 0.25, 55 + e.n * 4) end
                e.recarga = 1.1
            elseif patron == 1 then
                for k = 0, 11 do dispararEnemigo(e, k * math.pi / 6 + e.t, 45) end
                e.recarga = 1.3
            elseif patron == 2 then
                dispararEnemigo(e, anguloAlJugador(e), 90)
                e.recarga = 0.25
            else
                dispararEnemigo(e, math.pi / 2 + math.sin(e.t * 6) * 0.9, 70)
                e.recarga = 0.1
            end
            if e.furia and rnd() < 0.3 then
                -- espiral de la furia
                for k = 0, 5 do dispararEnemigo(e, k * math.pi / 3 - e.t * 2, 50) end
            end
            e.recarga = e.recarga * math.max(0.55, 1 - e.n * 0.04)
        end
        return
    end

    if e.tipo == "bicho" then
        e.y = e.y + e.vel * dtm
        e.x = e.x + math.sin(e.t * 2 + e.fase) * 20 * dtm
    elseif e.tipo == "zigzag" then
        e.y = e.y + e.vel * dtm
        e.x = e.x + math.sin(e.t * 4 + e.fase) * 70 * dtm
    elseif e.tipo == "tirador" then
        if e.y < e.paradaY then
            e.y = e.y + e.vel * dtm
        else
            e.x = e.x + math.sin(e.t + e.fase) * 25 * dtm
            if e.t > 8 then e.y = e.y + e.vel * 1.5 * dtm end
        end
        e.recarga = e.recarga - dtm
        if e.recarga <= 0 and e.y > 5 then
            dispararEnemigo(e, anguloAlJugador(e), 60 + dif * 4)
            e.recarga = math.max(0.7, 2.2 - dif * 0.1)
        end
    elseif e.tipo == "kamikaze" then
        if not e.lanzado then
            e.y = e.y + e.vel * dtm
            if e.y > 30 + e.fase * 4 then
                e.lanzado = true
                local a = anguloAlJugador(e)
                e.vx, e.vy = math.cos(a) * e.vel * 3, math.sin(a) * e.vel * 3
            end
        else
            e.x = e.x + e.vx * dtm
            e.y = e.y + e.vy * dtm
        end
    elseif e.tipo == "tanque" then
        e.y = e.y + e.vel * dtm
        e.recarga = e.recarga - dtm
        if e.recarga <= 0 then
            for k = -1, 1 do dispararEnemigo(e, math.pi / 2 + k * 0.4, 50 + dif * 2) end
            e.recarga = 2
        end
    -- MaximotOS: OVNI DORADO cruza de lado a lado tirando balas, y METEORITOS que caen
    elseif e.tipo == "ovni" then
        e.x = e.x + e.vx * dtm
        e.y = 18 + math.sin(e.t * 3) * 4
        e.recarga = e.recarga - dtm
        if e.recarga <= 0 then
            dispararEnemigo(e, anguloAlJugador(e), 55)
            e.recarga = 1.2
        end
    elseif e.tipo == "meteoro" then
        e.x = e.x + (e.vx or 0) * dtm
        e.y = e.y + e.vel * dtm
    -- MaximotOS: enemigos nuevos
    elseif e.tipo == "divisor" then
        e.y = e.y + e.vel * dtm
        e.x = e.x + math.sin(e.t * 1.5 + e.fase) * 30 * dtm
    elseif e.tipo == "mini" then
        -- salen disparados de lado y luego bajan en zigzag rapido
        e.vx = (e.vx or 0) * (1 - 2 * dtm)
        e.x = e.x + (e.vx + math.sin(e.t * 6 + e.fase) * 50) * dtm
        e.y = e.y + e.vel * dtm
    elseif e.tipo == "escudero" then
        if e.y < e.paradaY then
            e.y = e.y + e.vel * dtm
        else
            e.x = e.x + math.sin(e.t * 0.8 + e.fase) * 35 * dtm
            if e.t > 10 then e.y = e.y + e.vel * 2 * dtm end
        end
        e.recarga = e.recarga - dtm
        if e.recarga <= 0 and e.y > 5 then
            -- rafaga de 3 balas hacia ti
            local a = anguloAlJugador(e)
            for k = -1, 1 do dispararEnemigo(e, a + k * 0.12, 70 + dif * 3) end
            e.recarga = math.max(1.2, 2.8 - dif * 0.1)
        end
    elseif e.tipo == "orbitador" then
        -- baja despacio dando vueltas
        e.cy = (e.cy or e.y) + e.vel * dtm
        e.cx = e.cx or e.x
        e.x = e.cx + math.cos(e.t * 2 + e.fase) * 22
        e.y = e.cy + math.sin(e.t * 2 + e.fase) * 12
        e.recarga = e.recarga - dtm
        if e.recarga <= 0 and e.y > 5 then
            for k = 0, 5 do dispararEnemigo(e, k * math.pi / 3 + e.t, 40 + dif * 2) end
            e.recarga = 3
        end
    -- MaximotOS (dic 2026): enemigos del MUNDO 2
    elseif K.MOV[e.tipo] then
        K.MOV[e.tipo](e, dtm, dif)
    end
    -- if e.tipo ~= "kamikaze" then e.x = math.max(4, math.min(W - 4, e.x)) end
    -- if e.tipo ~= "kamikaze" and e.tipo ~= "ovni" then e.x = math.max(4, math.min(W - 4, e.x)) end   (antes)
    if not K.SIN_LIMITE[e.tipo] then e.x = math.max(4, math.min(W - 4, e.x)) end
    -- tambien por arriba: un kamikaze lanzado hacia arriba se quedaba vivo fuera de pantalla
    -- y la oleada nunca terminaba
    if e.y > H + 10 or e.x < -15 or e.x > W + 15 or (e.lanzado and e.y < -15) then e.muerto = true; e.escapo = true end
end

-- =====================================================================
-- (2.0) ACTUALIZACION 2.0: CRONO, TORMENTA, IMPULSO y COMETA DE LA SUERTE
-- (todo dentro de K: el archivo ya casi llega al limite de 200 variables locales)
-- =====================================================================
K.CRONO_LENTO = 0.4      -- (2.0) con CRONO los enemigos y sus balas van al 40%
function K.factorCrono() return ((j.crono or 0) > 0) and K.CRONO_LENTO or 1 end

-- (2.0) mejora TORMENTA: cada pocos segundos un rayo salta solo entre enemigos cercanos
K.tocadosTormenta = {}
function K.tormenta(dt, dano)
    local n = j.m.tormenta or 0
    if n <= 0 then return end
    j.timerTormenta = (j.timerTormenta or 0) + dt
    if j.timerTormenta < 3.4 - 0.6 * n then return end
    local toc = K.tocadosTormenta
    for k in pairs(toc) do toc[k] = nil end
    local x0, y0, hubo = j.x, j.y, false
    for _ = 1, 1 + n do
        local e = K.cercano(x0, y0, toc, 110)
        if not e then break end
        toc[e] = true
        K.rayo(x0, y0, e.x, e.y)
        x0, y0 = e.x, e.y
        danar(e, dano * 3)
        hubo = true
    end
    if hubo then j.timerTormenta = 0; sonar(SFX.laser) end
end

-- (2.0) habilidad IMPULSO (boton X/Y en la consola, C en la PC): un empujon rapido que
-- te hace invencible un instante; si atraviesas aliens chiquitos, los rompes
K.IMPULSO_T, K.IMPULSO_CD = 0.16, 2.2
function K.impulso()
    if estado ~= "jugando" or not j or (j.dashCD or 0) > 0 then return end
    j.dashX, j.dashY = j.dirX or 0, j.dirY or -1
    j.dashT, j.dashCD = K.IMPULSO_T, K.IMPULSO_CD
    j.invencible = math.max(j.invencible, K.IMPULSO_T + 0.2)
    K.onda(j.x, j.y, 12, C.cian, 0.25)
    sonar(SFX.xp)
end
function K.moverImpulso(dt, vel, mx, my)
    if mx ~= 0 or my ~= 0 then
        local d = math.sqrt(mx * mx + my * my)
        j.dirX, j.dirY = mx / d, my / d
    end
    j.dashCD = math.max(0, (j.dashCD or 0) - dt)
    if (j.dashT or 0) > 0 then
        j.dashT = j.dashT - dt
        j.x = math.max(5, math.min(W - 5, j.x + j.dashX * vel * 2.6 * dt))
        j.y = math.max(22, math.min(H - 8, j.y + j.dashY * vel * 2.6 * dt))
    end
end

-- (2.0) COMETA DE LA SUERTE: cruza la pantalla de vez en cuando; tocalo o disparale y suelta premios
function K.actualizarCometa(dt)
    run.cometaT = (run.cometaT or (35 + rnd() * 25)) - dt
    local c = run.cometa
    if not c then
        if run.cometaT <= 0 then
            run.cometaT = 55 + rnd() * 35
            if not jefeActivo then
                local izq = rnd() < 0.5
                run.cometa = {x = izq and -10 or W + 10, y = 40 + rnd() * 70, vx = (izq and 1 or -1) * 55, t = 0}
                aviso("COMETA DE LA SUERTE!", "TOCALO O DISPARALE", 2)
                sonar(SFX.nivel)
            end
        end
        return
    end
    c.t = c.t + dt
    c.x = c.x + c.vx * dt
    c.y = c.y + math.sin(c.t * 3) * 12 * dt
    local tocado = math.abs(c.x - j.x) < 8 and math.abs(c.y - j.y) < 8
    if not tocado then
        for i = 1, #balas do
            local b = balas[i]
            if not b.muerto and math.abs(b.x - c.x) < 6 and math.abs(b.y - c.y) < 6 then b.muerto = true; tocado = true; break end
        end
    end
    if tocado then
        run.cometa = nil
        explotar(c.x, c.y, 30, {C.amarillo, C.blanco, C.naranja})
        K.onda(c.x, c.y, 26, C.amarillo, 0.5)
        for _ = 1, 3 do soltarObjeto(c.x + rnd(-14, 14), c.y + rnd(-4, 4), K.ARMAS_OBJ[rnd(#K.ARMAS_OBJ)]) end
        for _ = 1, 5 do soltarObjeto(c.x + rnd(-18, 18), c.y + rnd(-4, 4), "G") end
        run.oroCombo = (run.oroCombo or 0) + 100
        aviso("COMETA ATRAPADO!", "PREMIOS Y +100 ORO", 2)
        sonar(SFX.cofre)
    elseif c.x < -20 or c.x > W + 20 then
        run.cometa = nil
    end
end
function K.dibujarCometa()
    local c = run.cometa
    if not c then return end
    local s = (c.vx > 0) and -1 or 1
    for k = 6, 1, -1 do
        color((k % 2 == 0) and C.naranja or C.amarillo, 0.55 - k * 0.07)
        love.graphics.rectangle("fill", math.floor(c.x + s * k * 4) - 1, math.floor(c.y + math.sin(c.t * 3 - k * 0.3) * 1) - 1, 3, 3)
    end
    color(C.amarillo, 0.35); love.graphics.circle("fill", c.x, c.y, 6, 10)
    color(C.amarillo); love.graphics.circle("fill", c.x, c.y, 3.5, 10)
    love.graphics.setColor(1, 1, 1, 1); love.graphics.rectangle("fill", math.floor(c.x) - 1, math.floor(c.y) - 1, 2, 2)
    if math.floor(tiempo * 8) % 2 == 0 then
        love.graphics.rectangle("fill", math.floor(c.x) - 6, math.floor(c.y), 2, 1)
        love.graphics.rectangle("fill", math.floor(c.x) + 5, math.floor(c.y), 2, 1)
    end
end

-- (2.0) la nave hace "fantasmas" al usar el IMPULSO, y una barrita muestra cuando se recarga
function K.dibujarImpulso(imN)
    if (j.dashT or 0) > 0 then
        local w, h = imN:getWidth(), imN:getHeight()
        for k = 1, 3 do
            love.graphics.setColor(C.cian[1], C.cian[2], C.cian[3], 0.5 - k * 0.13)
            love.graphics.draw(imN, math.floor(j.x - j.dashX * k * 6 - w / 2), math.floor(j.y - j.dashY * k * 6 - h / 2))
        end
    end
    if (j.dashCD or 0) > 0 and estado == "jugando" then
        local bx, by = math.floor(j.x) - 6, math.floor(j.y) + 11
        color(C.oscuro, 0.8); love.graphics.rectangle("fill", bx, by, 12, 1)
        color(C.cian); love.graphics.rectangle("fill", bx, by, math.floor(12 * (1 - j.dashCD / K.IMPULSO_CD) + 0.5), 1)
    end
end

-- (2.0) mandos guardados: love.joystick.getJoysticks() hacia una tabla nueva 3 veces en cada cuadro
function K.listaMandos()
    if not K.mandos then K.mandos = love.joystick.getJoysticks() end
    return K.mandos
end
function love.joystickadded() K.mandos = nil end
function love.joystickremoved() K.mandos = nil end

local function actualizarPartida(dt)
    run.t = run.t + dt
    -- MaximotOS: el combo se acaba si pasan 2.5 seg sin matar
    if (run.comboT or 0) > 0 then
        run.comboT = run.comboT - dt
        if run.comboT <= 0 then run.combo = 0 end
    end
    -- MaximotOS: OVNI DORADO sorpresa (cada 40 a 75 seg, nunca con jefe)
    run.ovniT = (run.ovniT or (25 + rnd() * 20)) - dt
    if run.ovniT <= 0 then
        run.ovniT = 40 + rnd() * 35
        if not jefeActivo then
            crearEnemigo("ovni")
            local o = enemigos[#enemigos]
            local izq = rnd() < 0.5
            o.x, o.y = izq and -8 or W + 8, 18
            o.vx = (izq and 1 or -1) * o.vel
            o.recarga = 1.5
            aviso("OVNI DORADO!", "DERRIBALO ANTES DE QUE ESCAPE", 2)
            sonar(SFX.jefe)
        end
    end
    K.actualizarCometa(dt)   -- (2.0) COMETA DE LA SUERTE
    V3.actualizar(dt)   -- (3.0) DOOMSDAY, LLUVIA DE ORO, HORIZONTE y ANILLO ESTELAR
    -- MaximotOS: LLUVIA DE METEORITOS (desde el planeta 2, cada 50 a 90 seg, 7 seg de lluvia)
    if dificultad() >= 2 or run.modo == "infinito" then
        run.meteoroT = (run.meteoroT or (45 + rnd() * 30)) - dt
        if run.meteoroT <= 0 and not jefeActivo and (run.lluvia or 0) <= 0 then
            run.meteoroT = 50 + rnd() * 40
            run.lluvia = 7
            run.lluviaSig = 0
            aviso("LLUVIA DE METEORITOS!", "ROMPELOS O ESQUIVALOS", 2)
            temblor = 0.3
        end
        if (run.lluvia or 0) > 0 then
            run.lluvia = run.lluvia - dt
            run.lluviaSig = run.lluviaSig - dt
            if run.lluviaSig <= 0 then
                run.lluviaSig = 0.28
                crearEnemigo("meteoro")
                local m = enemigos[#enemigos]
                m.vx = rnd(-15, 15)
            end
        end
    end
    -- MaximotOS: tiempo sin objetos de arma (para soltar uno seguro) y rayos que se apagan
    run.sinArma = (run.sinArma or 0) + dt
    local nr = 0
    for i = 1, #run.rayos do
        local r = run.rayos[i]
        r.t = r.t - dt
        if r.t > 0 then nr = nr + 1; run.rayos[nr] = r end
    end
    for i = #run.rayos, nr + 1, -1 do run.rayos[i] = nil end
    local vel, dano, _, cad, iman = stats()

    -- mover nave
    local mx, my = 0, 0
    if love.keyboard.isDown("left", "a") then mx = mx - 1 end
    if love.keyboard.isDown("right", "d") then mx = mx + 1 end
    if love.keyboard.isDown("up", "w") then my = my - 1 end
    if love.keyboard.isDown("down", "s") then my = my + 1 end
    -- for _, js in ipairs(love.joystick.getJoysticks()) do   (antes)
    for _, js in ipairs(K.listaMandos()) do   -- (2.0)
        if js:isGamepad() then
            if js:isGamepadDown("dpleft") then mx = mx - 1 end
            if js:isGamepadDown("dpright") then mx = mx + 1 end
            if js:isGamepadDown("dpup") then my = my - 1 end
            if js:isGamepadDown("dpdown") then my = my + 1 end
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if math.abs(ax) > 0.3 then mx = mx + ax end
            if math.abs(ay) > 0.3 then my = my + ay end
        end
    end
    mx = math.max(-1, math.min(1, mx)); my = math.max(-1, math.min(1, my))
    j.x = math.max(5, math.min(W - 5, j.x + mx * vel * dt))
    j.y = math.max(22, math.min(H - 8, j.y + my * vel * dt))
    K.moverImpulso(dt, vel, mx, my)   -- (2.0) IMPULSO

    -- disparo principal
    local dispara = love.keyboard.isDown("z", "space", "j")
    -- for _, js in ipairs(love.joystick.getJoysticks()) do   (antes)
    for _, js in ipairs(K.listaMandos()) do   -- (2.0)
        if js:isGamepad() and (js:isGamepadDown("a") or js:isGamepadDown("rightshoulder")) then dispara = true end
    end
    -- calor del canon: dejar el boton apretado sin parar lo sobrecalienta (unos 3 seg);
    -- soltarlo un momento entre disparos lo enfria, asi que disparar a toques no se calienta
    j.cadencia = j.cadencia - dt
    if j.sobrecalentado > 0 then
        j.sobrecalentado = j.sobrecalentado - dt
        j.calor = math.max(0, j.calor - dt / 0.75 * ((j.perk == "criogeno") and 2 or 1))
        if j.sobrecalentado <= 0 then j.sobrecalentado = 0; j.calor = 0 end
    elseif dispara then
        if j.cadencia <= 0 then
            disparar()
            j.cadencia = cad
            -- cada nivel de CADENCIA calienta el canon un 18% mas rapido
            local calorTiro = 0.35 * cad * (1 + 0.18 * j.m.cadencia)
            if j.perk == "criogeno" then calorTiro = calorTiro * math.max(0.15, 0.3 - 0.03 * j.pPerk) end
            if j.m.enfriador > 0 then calorTiro = calorTiro * 0.55 end
            if j.evo.cadencia then calorTiro = calorTiro * 0.7 end
            calorTiro = calorTiro * j.calorNave
            calorTiro = calorTiro * (1 - (j.frio or 0))   -- MaximotOS: talento REFRIGERACION
            j.calor = j.calor + calorTiro
            if j.calor >= 1 then
                j.calor = 1; j.sobrecalentado = (j.perk == "criogeno") and 0.375 or 0.75
                flotante("SOBRECALENTADO", j.x - 26, j.y - 14, C.naranja)
                sonar(SFX.golpe)
            end
        end
    else
        j.calor = math.max(0, j.calor - 2.5 * dt * ((j.perk == "criogeno") and 2 or 1))
    end

    -- ayudantes: usan tus mejoras (cadencia, disparo +1, dano, municion y tipo de canon)
    if j.m.ayudante > 0 then
        j.timerAyudante = j.timerAyudante - dt
        if j.timerAyudante <= 0 then
            j.timerAyudante = math.max(0.12, 0.35 * cad / 0.16)
            local lados = {-14, 14}
            local n = 1 + math.floor(j.m.disparo / 2)
            local danoAy = dano * (j.evo.ayudante and 2 or 1)
            for i = 1, j.m.ayudante do
                for k = 1, n do
                    local off = k - (n + 1) / 2
                    local hx = j.x + lados[i] + off * 3
                    if j.canon == "laser" then
                        local b = nuevaBala(hx, j.y, 0, -300, danoAy * 0.45)
                        b.perfora = b.perfora + 1; b.h = 7; b.w = 1; b.col = C.cian
                    elseif j.canon == "misiles" then
                        nuevaBala(hx, j.y, off * 20, -110, danoAy * 0.8, {homing = true, w = 3, h = 4})
                    elseif j.canon == "disperso" then
                        nuevaBala(hx, j.y, off * 40 + (i == 1 and -15 or 15), -180, danoAy * 0.5)
                    else
                        nuevaBala(hx, j.y, off * 8, -190, danoAy * 0.6)
                    end
                end
            end
        end
    end

    -- misiles automaticos
    if j.m.misil > 0 then
        j.timerMisil = j.timerMisil - dt
        if j.timerMisil <= 0 then
            j.timerMisil = 2.4 - 0.5 * j.m.misil
            nuevaBala(j.x - 4, j.y, -40, -60, dano * 2, {homing = true, w = 3, h = 4, col = C.naranja, perfora = 0, explosiva = true})
            nuevaBala(j.x + 4, j.y, 40, -60, dano * 2, {homing = true, w = 3, h = 4, col = C.naranja, perfora = 0, explosiva = true})
            if j.evo.misil then
                nuevaBala(j.x - 6, j.y + 2, -80, -30, dano * 2, {homing = true, w = 3, h = 4, col = C.amarillo, perfora = 0, explosiva = true})
                nuevaBala(j.x + 6, j.y + 2, 80, -30, dano * 2, {homing = true, w = 3, h = 4, col = C.amarillo, perfora = 0, explosiva = true})
            end
        end
    end

    -- MaximotOS: objeto MISILES: 2 misiles cada 0.9 seg mientras dure
    if j.misilPick > 0 then
        j.timerMisilPick = j.timerMisilPick - dt
        if j.timerMisilPick <= 0 then j.timerMisilPick = 0.9; K.lanzarMisiles(2) end
    end
    -- MaximotOS: nave TORNADO: anillo de 10 balas
    if j.anillo then
        j.timerAnillo = j.timerAnillo + dt
        if j.timerAnillo >= j.anillo then
            j.timerAnillo = 0
            for k = 0, 9 do
                local a = k * math.pi / 5
                nuevaBala(j.x, j.y, math.cos(a) * 150, math.sin(a) * 150, dano * 0.8, {col = C.cian})
            end
        end
    end
    -- MaximotOS: nave TRUENO: un rayo salta entre los 3 enemigos mas cercanos
    if j.cadena then
        j.timerCadena = j.timerCadena + dt
        if j.timerCadena >= j.cadena then
            local x0, y0, tocados = j.x, j.y, {}
            for _ = 1, 3 do
                local e = K.cercano(x0, y0, tocados, 120)
                if not e then break end
                tocados[e] = true
                K.rayo(x0, y0, e.x, e.y)
                x0, y0 = e.x, e.y
                danar(e, dano * 5)
            end
            if next(tocados) then j.timerCadena = 0; sonar(SFX.laser) end
        end
    end
    K.tormenta(dt, dano)   -- (2.0) mejora TORMENTA

    -- laser automatico
    -- antes (solo con la mejora LASER):
    -- if j.m.laser > 0 then
    --     if j.laserActivo > 0 then
    --         j.laserActivo = j.laserActivo - dt
    --         local ancho = 2 + 2 * j.m.laser + (j.evo.laser and 3 or 0)
    --         for _, e in ipairs(enemigos) do
    --             if not e.muerto and e.y < j.y and math.abs(e.x - j.x) < (ancho + e.w) / 2 then
    --                 danar(e, 14 * j.m.laser * dano * dt)
    --             end
    --         end
    --     else
    --         j.laserCarga = j.laserCarga + dt
    --         if j.laserCarga >= 4.2 - 0.8 * j.m.laser then
    --             j.laserCarga = 0
    --             j.laserActivo = (0.5 + 0.15 * j.m.laser) * (j.evo.laser and 1.6 or 1)
    --             sonar(SFX.laser)
    --         end
    --     end
    -- end
    -- MaximotOS: el objeto RAYO tambien enciende el laser (como nivel 3) unos segundos
    local nl = K.nivelLaser()
    if nl > 0 then
        if j.laserActivo > 0 or j.rayoPick > 0 then
            j.laserActivo = math.max(0, j.laserActivo - dt)
            local ancho = 2 + 2 * nl + (j.evo.laser and 3 or 0)
            for _, e in ipairs(enemigos) do
                if not e.muerto and e.y < j.y and math.abs(e.x - j.x) < (ancho + e.w) / 2 then
                    danar(e, 14 * nl * dano * dt)
                end
            end
        elseif j.m.laser > 0 then
            j.laserCarga = j.laserCarga + dt
            if j.laserCarga >= 4.2 - 0.8 * j.m.laser then
                j.laserCarga = 0
                j.laserActivo = (0.5 + 0.15 * j.m.laser) * (j.evo.laser and 1.6 or 1)
                sonar(SFX.laser)
            end
        end
    end

    -- armaduras con efecto por tiempo
    -- if j.armadura == "ion" or j.armadura == "nucleo" then
    if j.armadura == "ion" or j.armadura == "nucleo" or j.armadura == "egida" then
        j.timerArmadura = j.timerArmadura + dt
        -- if j.armadura == "ion" then
        if j.armadura == "ion" or j.armadura == "egida" then
            -- local cada = ({20, 17, 14, 11, 8, 7, 6, 5})[j.rArmadura]
            local cada = (j.armadura == "egida") and 4 or ({20, 17, 14, 11, 8, 7, 6, 5})[j.rArmadura]
            if j.timerArmadura >= cada and j.escudo <= 0 then
                j.timerArmadura = 0
                -- j.escudo = j.armaduraUnica and 10 or 6
                j.escudo = (j.armadura == "egida") and 6 or (j.armaduraUnica and 10 or 6)
                flotante("ESCUDO", j.x - 10, j.y - 10, C.cian)
            end
        else
            local cada = ({60, 50, 40, 30, 15, 12, 10, 8})[j.rArmadura]
            if j.timerArmadura >= cada then
                j.timerArmadura = 0
                j.bombas = math.min(9, j.bombas + 1)
                flotante("+BOMBA", j.x - 10, j.y - 10, C.naranja)
            end
        end
    end

    -- temporizadores
    j.escudo = math.max(0, j.escudo - dt)
    j.poder = math.max(0, j.poder - dt)
    j.rapido = math.max(0, j.rapido - dt)
    j.invencible = math.max(0, j.invencible - dt)
    -- MaximotOS: objetos de arma nuevos
    j.fuego = math.max(0, j.fuego - dt)
    j.hielo = math.max(0, j.hielo - dt)
    j.abanico = math.max(0, j.abanico - dt)
    j.rayoPick = math.max(0, j.rayoPick - dt)
    j.misilPick = math.max(0, j.misilPick - dt)
    j.crono = math.max(0, (j.crono or 0) - dt)   -- (2.0) CRONO
    K.actualizarExtras(dt, dano)   -- MaximotOS (dic 2026): TORRETA y ORBITAS

    -- experiencia por tiempo (subes de nivel tambien solo por aguantar)
    j.xpTiempo = j.xpTiempo + dt
    if j.xpTiempo >= 3 then j.xpTiempo = 0; ganarXP(1) end
    if estado ~= "jugando" then return end

    -- actualizarOleadas(dt)   (antes)
    if not V3.pausaOleadas() then actualizarOleadas(dt) end   -- (3.0) en el DOOMSDAY solo llega su ejercito

    -- balas del jugador
    for _, b in ipairs(balas) do
        -- MaximotOS (lag del INFINITO): las teledirigidas que no le atinan se quedaban dando vueltas
        -- para siempre y se juntaban miles; ahora persiguen 2.5 seg y luego siguen derecho y se salen
        if b.homing then
            b.persigue = (b.persigue or 0) + dt
            if b.persigue > 2.5 then
                b.homing = false
                if math.abs(b.vx) + math.abs(b.vy) < 60 then b.vy = -150 end   -- por si iba casi parada
            end
        end
        if b.homing then
            b.buscar = (b.buscar or 0) - dt
            if b.buscar <= 0 or (b.obj and b.obj.muerto) then
                b.obj = enemigoMasCercano(b.x, b.y); b.buscar = 0.12
            end
            local obj = b.obj
            if b.tele and not b.velH then b.velH = math.sqrt(b.vx * b.vx + b.vy * b.vy) end
            if obj and not obj.muerto then
                local a = math.atan2(obj.y - b.y, obj.x - b.x)
                local v = b.velH or 170
                local g = math.min(1, (b.giro or 5) * dt)
                b.vx = b.vx + (math.cos(a) * v - b.vx) * g
                b.vy = b.vy + (math.sin(a) * v - b.vy) * g
            elseif not b.tele then
                b.vy = b.vy - 200 * dt
            end
        end
        -- MaximotOS: arma ONDA (serpentea) y balas que REBOTAN en las paredes
        if b.onda then b.ondaT = b.ondaT + dt; b.vx = math.cos(b.ondaT * 9 + b.fase) * b.onda end
        if b.bum or b.vidaB then K.moverExtra(b, dt) end   -- MaximotOS (dic 2026): BUMERAN y LANZALLAMAS
        b.x = b.x + b.vx * dt
        b.y = b.y + b.vy * dt
        if b.rebota and b.rebota > 0 and ((b.x < 2 and b.vx < 0) or (b.x > W - 2 and b.vx > 0)) then
            b.vx = -b.vx; b.rebota = b.rebota - 1
        end
        if b.y < -8 or b.y > H + 8 or b.x < -8 or b.x > W + 8 then b.muerto = true end
    end

    -- enemigos
    local dtE = dt * K.factorCrono()   -- (2.0) con CRONO los enemigos y sus balas van lento
    for _, e in ipairs(enemigos) do
        if not e.muerto then
            -- actualizarEnemigo(e, dt)   (antes)
            actualizarEnemigo(e, dtE)
            for _, b in ipairs(balas) do
                -- if not b.muerto and not e.muerto and not b.golpeados[e] and choca(b, e) then
                --     b.golpeados[e] = true
                -- MaximotOS: la lista de golpeados se crea solo si la bala atraviesa (menos basura)
                if not b.muerto and not e.muerto and not (b.golpeados and b.golpeados[e]) and choca(b, e) then
                    if b.perfora > 0 then b.golpeados = b.golpeados or {}; b.golpeados[e] = true end
                    sonar(SFX.golpe)
                    if b.helada then e.lento = 2 end
                    if b.explosiva then
                        explotar(b.x, b.y, 6, {C.naranja, C.amarillo})
                        for _, otro in ipairs(enemigos) do
                            -- if otro ~= e and (otro.x - b.x) ^ 2 + (otro.y - b.y) ^ 2 < 18 ^ 2 then danar(otro, b.dano * 0.5) end
                            if otro ~= e and (otro.x - b.x) ^ 2 + (otro.y - b.y) ^ 2 < (b.radio or 18) ^ 2 then danar(otro, b.dano * 0.5) end
                        end
                    end
                    danar(e, b.dano)
                    -- MaximotOS: municion CHISPA: salta a otro enemigo cercano
                    if b.chispa then
                        local otro = K.cercano(b.x, b.y, {[e] = true}, 45)
                        if otro then K.rayo(b.x, b.y, otro.x, otro.y); danar(otro, b.dano * 0.5) end
                    end
                    if b.perfora > 0 then b.perfora = b.perfora - 1 else b.muerto = true end
                end
            end
            -- MaximotOS: las LUNAS de la nave SATELITE danan a los enemigos que tocan
            -- if j.lunas > 0 and not e.muerto and K.lunaToca(e.x, e.y, e.w / 2 + 3) then danar(e, dano * 6 * dt) end   (antes)
            if (j.lunas > 0 or j.orbitas > 0) and not e.muerto and K.lunaToca(e.x, e.y, e.w / 2 + 3) then danar(e, dano * 6 * dt) end
            if not e.muerto and choca(e, j) then
                -- if e ~= jefeActivo then matarEnemigo(e) end
                -- perderVida()
                if e ~= jefeActivo then matarEnemigo(e) end
                -- MaximotOS: la nave ASTEROIDE embiste a los enemigos normales sin perder vida
                if j.embestir and e ~= jefeActivo then
                    flotante("PUM!", e.x - 6, e.y - 6, C.naranja)
                    temblor = math.max(temblor, 0.12)
                else
                    -- antes: perderVida()
                    perderVida(e.danoF)   -- MaximotOS: chocar con el REY pega segun su fase
                end
            end
        end
    end

    -- balas enemigas
    for _, b in ipairs(balasEnemigas) do
        -- MaximotOS: ORBES del REY: te siguen girando poco a poco por un rato
        if b.guia then
            -- b.guia = b.guia - dt   (antes)
            b.guia = b.guia - dtE   -- (2.0)
            if b.guia <= 0 then
                b.guia = nil
            else
                local v = math.sqrt(b.vx * b.vx + b.vy * b.vy)
                local a = math.atan2(b.vy, b.vx)
                local d = (math.atan2(j.y - b.y, j.x - b.x) - a + math.pi) % (2 * math.pi) - math.pi
                -- local giro = 1.8 * dt   (antes)
                local giro = 1.8 * dtE   -- (2.0)
                if d > giro then d = giro elseif d < -giro then d = -giro end
                a = a + d
                b.vx, b.vy = math.cos(a) * v, math.sin(a) * v
            end
        end
        -- b.x = b.x + b.vx * dt   (antes)
        -- b.y = b.y + b.vy * dt   (antes)
        b.x = b.x + b.vx * dtE   -- (2.0) CRONO
        b.y = b.y + b.vy * dtE
        -- if b.x < -5 or b.x > W + 5 or b.y < -5 or b.y > H + 5 then
        -- if j.lunas > 0 and K.lunaToca(b.x, b.y) then   (antes)
        if (j.lunas > 0 or j.orbitas > 0) and K.lunaToca(b.x, b.y) then
            -- MaximotOS: las LUNAS de la nave SATELITE tapan las balas enemigas
            b.muerto = true
            explotar(b.x, b.y, 2, {C.cian, C.blanco})
        elseif b.x < -5 or b.x > W + 5 or b.y < -5 or b.y > H + 5 then
            b.muerto = true
        -- elseif choca(b, {x = j.x, y = j.y, w = 3, h = 3}) then
        elseif math.abs(b.x - j.x) * 2 < (b.w + 3) and math.abs(b.y - j.y) * 2 < (b.h + 3) then   -- MaximotOS: sin tabla nueva
            b.muerto = true
            -- if j.armadura == "capa" and j.armaduraUnica and j.invencible <= 0 and rnd() < 0.25 then
            if ((j.armadura == "capa" and j.armaduraUnica and rnd() < 0.25) or (j.armadura == "egida" and rnd() < 0.35)) and j.invencible <= 0 then
                flotante("ESQUIVO", j.x - 12, j.y - 10, C.rosa)
            else
                -- antes: perderVida()
                perderVida(b.dano)   -- MaximotOS: las balas del REY quitan mas segun la fase
            end
        end
    end

    -- objetos con iman
    for _, o in ipairs(objetos) do
        o.t = o.t + dt
        local dx, dy = j.x - o.x, j.y - o.y
        local dist = math.sqrt(dx * dx + dy * dy)
        local radio = (o.tipo == "G") and iman + 15 or (o.tipo == "E") and iman + 25 or iman
        if (dist < radio or (o.atraer and o.t > 0.4)) and dist > 0 then
            local rap = (o.tipo == "E") and (140 + 200 * math.min(o.t, 1)) or 120
            o.x = o.x + dx / dist * rap * dt
            o.y = o.y + dy / dist * rap * dt
        else
            if o.vx then o.x = math.max(3, math.min(W - 3, o.x + o.vx * dt)); o.vx = o.vx * (1 - 3 * dt) end
            o.y = o.y + o.vy * dt
        end
        if choca(o, j) then
            o.muerto = true
            recoger(o)
        elseif o.y > H + 8 or (o.tipo == "E" and o.t > K.ORBE_VIDA and not o.atraer) then
            o.muerto = true
        end
    end

    -- limpiar muertos
    -- local function limpiar(lista) ... end   (antes: una funcion nueva en cada cuadro; ahora K.limpiar)
    local limpiar = K.limpiar
    -- limpiar(balas); limpiar(enemigos); limpiar(balasEnemigas); limpiar(objetos)
    limpiar(balas); limpiar(enemigos); limpiar(balasEnemigas, K.poolBE); limpiar(objetos)   -- MaximotOS: reusa balas enemigas
    local nOrbes = 0
    for k = 1, #objetos do if objetos[k].tipo == "E" then nOrbes = nOrbes + 1 end end
    K.orbesEnPantalla = nOrbes

    if run.aviso then
        run.aviso.t = run.aviso.t - dt
        if run.aviso.t <= 0 then run.aviso = nil end
    end
end

-- ------------------------------------------------------------------ cofres
-- prob = probabilidad (%) de cada rareza: C, B, A, S, S UNICO, MITICO, CELESTIAL, DIVINO SS
-- perkDivino = probabilidad (%) del perk DIVINO SS CRIOGENO
local TIPOS_COFRE = {
    {nombre = "BRONCE",  col = C.naranja,  base = C.naranja,  filo = C.rojo,     oro = 300, llaves = 0, prob = {72, 24, 4, 0, 0, 0, 0, 0}},
    {nombre = "PLATA",   col = C.blanco,   base = C.gris,     filo = C.blanco,   oro = 900, llaves = 0, prob = {0, 58, 35, 6.5, 0.5, 0, 0, 0}},
    {nombre = "DORADO",  col = C.amarillo, base = C.amarillo, filo = C.naranja,  oro = 0,   llaves = 1, prob = {0, 0, 55, 40, 4.5, 0.4, 0.1, 0}},
    -- perkDivino ahora es la probabilidad de CUALQUIER cosa DIVINA SS que te falte
    -- (perk CRIOGENO, nave SUPERNOVA, escudo EGIDA, municion ESTELAR). Antes 0.3 y 2.
    {nombre = "MAXIMOT", col = C.rosa,     base = C.morado,   filo = C.rosa,     oro = 0,   llaves = 3, prob = {0, 0, 0, 75, 21, 3, 0.9, 0.1}, perkDivino = 0.8},
    -- el mejor: caro, pero casi siempre da algo raro
    {nombre = "GALAXIA", col = C.cian,     base = C.azul,     filo = C.cian,     oro = 0,   llaves = 6, prob = {0, 0, 0, 0, 40, 35, 18, 7}, perkDivino = 4},
    -- (4.0) se abre con DOOMSITA y tambien trae CHATARRA para la FORJA
    {nombre = "DOOMSITA", col = C.rosa,    base = C.morado,   filo = C.rojo,     oro = 0,   llaves = 0, ds = 12, prob = {0, 0, 0, 55, 33, 8, 3, 1}, perkDivino = 2},
}

-- local function puedeAbrir(tc) return save.oro >= tc.oro and save.llaves >= tc.llaves end   (antes)
local function puedeAbrir(tc) return save.oro >= tc.oro and save.llaves >= tc.llaves and (save.cuenta.doomsita or 0) >= (tc.ds or 0) end   -- (4.0)

local function sortearRareza(prob)
    local r, acc = rnd() * 100, 0
    for i = 1, R_MAX do
        acc = acc + (prob[i] or 0)
        if r < acc then return i end
    end
    for i = R_MAX, 1, -1 do if (prob[i] or 0) > 0 then return i end end
    return 1
end

local function premiosSinRareza()
    local lista = {}
    for _, cat in ipairs({"nave", "municion", "perk"}) do
        for _, id in ipairs(ORDEN[cat]) do
            local secreta = cat == "nave" and NAVES[id].secreta
            -- local divino = cat == "perk" and PERKS[id].divino
            local divino = CATALOGO[cat][id].divino   -- lo DIVINO SS solo sale por su propia suerte
            if not save.tiene[cat][id] and not secreta and not divino then lista[#lista + 1] = {cat = cat, id = id} end
        end
    end
    return lista
end

-- MaximotOS: todo lo DIVINO SS que todavia no tienes (de cualquier categoria)
local function divinosQueFaltan()
    local lista = {}
    for _, cat in ipairs(CATEGORIAS) do
        for _, id in ipairs(ORDEN[cat]) do
            if CATALOGO[cat][id].divino and not save.tiene[cat][id] then lista[#lista + 1] = {cat = cat, id = id} end
        end
    end
    return lista
end

local function contarObjetos()
    local tiene, total = 0, 0
    for cat, ids in pairs(ORDEN) do
        for _, id in ipairs(ids) do
            total = total + 1
            if save.tiene[cat][id] then tiene = tiene + 1 end
        end
    end
    return tiene, total
end

local function abrirCofre(tc)
    if cofre then return end
    if not puedeAbrir(tc) then sonar(SFX.golpe); return end
    save.oro = save.oro - tc.oro
    save.llaves = save.llaves - tc.llaves
    if tc.ds then   -- (4.0) COFRE DOOMSITA
        save.cuenta.doomsita = save.cuenta.doomsita - tc.ds
        K.V4.FJ.agregar("chatarra", 6)
        if K.LG then K.LG.ganar("cofre_ds") end
    end

    local p
    local sinRareza = premiosSinRareza()
    -- perk repetido (12%): sube su prestigio
    local perkPres
    if rnd() < 0.12 then
        local lista = {}
        for _, id in ipairs(ORDEN.perk) do
            if id ~= "ninguno" and save.tiene.perk[id] and prestigioDe("perk", id) < K.PRESTIGIO_PERK_MAX then lista[#lista + 1] = id end
        end
        if #lista > 0 then perkPres = lista[rnd(#lista)] end
    end
    if perkPres then
        local n = prestigioDe("perk", perkPres) + 1
        save.prestigio.perk[perkPres] = n
        p = {cat = "perk", id = perkPres, tipo = "prestigioPerk", prestigio = n, rareza = PERKS[perkPres].divino and R_MAX or nil}
    -- elseif tc.perkDivino and not save.tiene.perk.criogeno and rnd() < tc.perkDivino / 100 then
    --     p = {cat = "perk", id = "criogeno", tipo = "nuevo", rareza = R_MAX}
    --     save.tiene.perk.criogeno = true
    elseif tc.perkDivino and #divinosQueFaltan() > 0 and rnd() < tc.perkDivino / 100 then
        -- algo DIVINO SS que todavia no tienes (MAXIMOT 0.8%, GALAXIA 4%)
        local lista = divinosQueFaltan()
        local d = lista[rnd(#lista)]
        p = {cat = d.cat, id = d.id, tipo = "nuevo", rareza = R_MAX}
        save.tiene[d.cat][d.id] = true
        if CON_RAREZA[d.cat] then save.rareza[d.cat][d.id] = R_MAX end
    elseif #sinRareza > 0 and rnd() < 0.35 then
        -- nave, municion o perk nuevo
        p = sinRareza[rnd(#sinRareza)]
        p.tipo = "nuevo"
        save.tiene[p.cat][p.id] = true
    else
        -- arma o armadura con rareza
        local cat = (rnd() < 0.5) and "canon" or "armadura"
        -- local id = ORDEN[cat][rnd(#ORDEN[cat])]
        -- (la EGIDA divina no sale aqui hasta que ya la tengas; despues sus repetidos suben su prestigio)
        local ids = {}
        for _, x in ipairs(ORDEN[cat]) do
            if not CATALOGO[cat][x].divino or save.tiene[cat][x] then ids[#ids + 1] = x end
        end
        local id = ids[rnd(#ids)]
        local r = sortearRareza(tc.prob)
        local actual = save.tiene[cat][id] and rarezaDe(cat, id) or nil
        p = {cat = cat, id = id, rareza = r, antes = actual}
        if not actual then
            p.tipo = "nuevo"
            save.tiene[cat][id] = true
            save.rareza[cat][id] = r
        elseif r > actual then
            p.tipo = "mejora"
            save.rareza[cat][id] = r
            save.fragmentos[cat][id] = 0
        elseif actual >= R_MAX then
            p.rareza = R_MAX
            local pr = prestigioDe(cat, id)
            if pr >= K.PRESTIGIO_MAX then
                p.tipo = "maximo"
                local reembolso = math.floor(tc.oro / 2) + tc.llaves * 200
                save.oro = save.oro + reembolso
                p.oro = reembolso
            else
                -- ya es DIVINO SS: los repetidos llenan su PRESTIGIO
                save.fragPrestigio[cat] = save.fragPrestigio[cat] or {}
                local f = (tonumber(save.fragPrestigio[cat][id]) or 0) + 1
                local necesita = 3 + pr
                p.necesita = necesita
                if f >= necesita then
                    save.prestigio[cat][id] = pr + 1
                    save.fragPrestigio[cat][id] = 0
                    p.tipo = "prestigio"; p.prestigio = pr + 1
                else
                    save.fragPrestigio[cat][id] = f
                    p.tipo = "fragPrestigio"; p.frag = f
                end
            end
        else
            local f = (tonumber(save.fragmentos[cat][id]) or 0) + 1
            local necesita = REPETIDOS[actual]
            p.necesita = necesita
            -- antes se fusionaba solo al juntar los repetidos; ahora lo haces tu en EQUIPO > FUSIONAR
            -- if f >= necesita then
            --     p.tipo = "fusion"
            --     save.rareza[cat][id] = actual + 1
            --     save.fragmentos[cat][id] = 0
            --     p.rareza = actual + 1
            -- else
                p.tipo = "fragmento"
                save.fragmentos[cat][id] = f
                p.frag = f
                p.rareza = actual
                p.listo = f >= necesita
            -- end
        end
    end
    guardar()
    cofre = {t = 0, premio = p, tc = tc}
    sonar(SFX.cofre)
end

-- MaximotOS (idea de Maximo): abrir de una vez todos los cofres de este tipo que te alcancen
-- (con llaves u oro), hasta 10 seguidos, y ver todos los premios juntos
local function abrirVarios(tc)
    if cofre then return end
    if not puedeAbrir(tc) then sonar(SFX.golpe); return end
    local premios = {}
    while puedeAbrir(tc) and #premios < 10 do
        cofre = nil
        abrirCofre(tc)
        if cofre and cofre.premio then premios[#premios + 1] = cofre.premio end
    end
    cofre = {t = 0, tc = tc, varios = premios}
    -- la rareza mas alta que salio, para los rayos
    local mejor
    for _, p in ipairs(premios) do if p.rareza and (not mejor or p.rareza > mejor) then mejor = p.rareza end end
    cofre.premio = mejor and {rareza = mejor} or nil
    cofre.mejor = mejor
end

-- ------------------------------------------------------------------ talentos permanentes (se compran con oro)
-- antes:
-- local TALENTOS = {
--     {id = "ataque",    nombre = "ATAQUE",    desc = "+15% DANO",     max = 5, col = C.rojo},
--     {id = "salud",     nombre = "VITALIDAD", desc = "+1 VIDA",       max = 3, col = C.verde},
--     {id = "motor",     nombre = "MOTOR",     desc = "+6% VELOCIDAD", max = 5, col = C.cian},
--     {id = "iman",      nombre = "IMAN",      desc = "+10 ALCANCE",   max = 5, col = C.morado},
--     {id = "sabiduria", nombre = "SABIDURIA", desc = "+10% EXP",      max = 5, col = C.azul},
--     {id = "fortuna",   nombre = "FORTUNA",   desc = "+10% OBJETOS",  max = 5, col = C.amarillo},
-- }
-- MaximotOS (Maximo los tenia todos al maximo y le sobraba oro): muchos mas niveles y talentos nuevos.
-- Los primeros niveles ("corte") dan el efecto de siempre (ef1); los nuevos dan un poco menos (ef2).
local TALENTOS = {
    {id = "ataque",    nombre = "ATAQUE",    desc = "+15% DANO",     desc2 = "+4% DANO",       max = 50, corte = 5, ef1 = 0.15, ef2 = 0.04,  col = C.rojo},
    {id = "salud",     nombre = "VITALIDAD", desc = "+1 VIDA",       max = 8,  ef1 = 1, col = C.verde, base = 200},
    {id = "motor",     nombre = "MOTOR",     desc = "+6% VELOCIDAD", desc2 = "+1.5% VELOCIDAD", max = 25, corte = 5, ef1 = 0.06, ef2 = 0.015, col = C.cian},
    {id = "iman",      nombre = "IMAN",      desc = "+10 ALCANCE",   max = 20, ef1 = 10, col = C.morado},
    {id = "sabiduria", nombre = "SABIDURIA", desc = "+10% EXP",      desc2 = "+3% EXP",        max = 50, corte = 5, ef1 = 0.1, ef2 = 0.03,  col = C.azul},
    {id = "fortuna",   nombre = "FORTUNA",   desc = "+10% OBJETOS",  desc2 = "+3% OBJETOS",    max = 50, corte = 5, ef1 = 0.1, ef2 = 0.03,  col = C.amarillo},
    -- talentos nuevos
    {id = "blindaje",  nombre = "ESCUDO INICIAL", desc = "+3 SEG DE ESCUDO AL EMPEZAR", max = 10, ef1 = 3,    col = C.cian,    base = 120},
    {id = "arsenal",   nombre = "ARSENAL",        desc = "+1 BOMBA AL EMPEZAR",        max = 5,  ef1 = 1,    col = C.naranja, base = 200},
    {id = "gatillo",   nombre = "GATILLO",        desc = "+2% CADENCIA",               max = 20, ef1 = 0.02, col = C.amarillo, base = 120},
    {id = "frio",      nombre = "REFRIGERACION",  desc = "-3% CALOR DEL CANON",        max = 15, ef1 = 0.03, col = C.azul,    base = 120},
    {id = "potencia",  nombre = "POTENCIA",       desc = "+5% DURACION DE OBJETOS",    max = 20, ef1 = 0.05, col = C.rosa,    base = 100},
    {id = "critico",   nombre = "CRITICO",        desc = "+1% GOLPE DOBLE",            max = 25, ef1 = 0.01, col = C.rojo,    base = 120},
    {id = "codicia",   nombre = "CODICIA",        desc = "+5% ORO AL TERMINAR",        max = 40, ef1 = 0.05, col = C.amarillo, base = 150},
}
K.TAL = {}
for _, t in ipairs(TALENTOS) do K.TAL[t.id] = t end

-- nivel comprado del talento (siempre entre 0 y su maximo)
function K.nivelTal(id)
    local t = K.TAL[id]
    if not t or not save or not save.talentos then return 0 end
    return math.max(0, math.min(t.max, math.floor(tonumber(save.talentos[id]) or 0)))
end
-- efecto total del talento
function K.bono(id)
    local t = K.TAL[id]
    if not t then return 0 end
    local n = K.nivelTal(id)
    local corte = t.corte or t.max
    return t.ef1 * math.min(n, corte) + (t.ef2 or t.ef1) * math.max(0, n - corte)
end

local function costoTalento(t)
    local nv = save.talentos[t.id] or 0
    -- return math.floor(150 * (nv + 1) ^ 1.5 / 10) * 10
    return math.floor((t.base or 150) * (nv + 1) ^ 1.5 / 10) * 10   -- MaximotOS: cada talento con su precio base
end

local function comprarTalento(t)
    local nv = save.talentos[t.id] or 0
    if nv >= t.max then sonar(SFX.golpe); return end
    local costo = costoTalento(t)
    if save.oro < costo then sonar(SFX.golpe); return end
    save.oro = save.oro - costo
    save.talentos[t.id] = nv + 1
    guardar()
    sonar(SFX.nivel)
end

-- MaximotOS: naves que se pueden comprar con oro en la pestana TALENTOS
K.PRECIO_NAVE = {mantarraya = 4000, tornado = 5000, trueno = 6000, satelite = 7000, asteroide = 8000, minero = 9000}
-- lista de la tienda: todos los talentos y despues las naves que te faltan (no las secretas ni divinas)
--[==[ antes (solo talentos y naves):
function K.listaTienda()
    -- MaximotOS: la lista solo cambia cuando tienes otra nave; se guarda y se reusa (antes: tablas nuevas cada cuadro)
    local clave = 0
    for i, id in ipairs(ORDEN.nave) do if save.tiene.nave[id] then clave = clave + 2 ^ i end end
    if K.tiendaCache and K.tiendaClave == clave then return K.tiendaCache end
    K.tiendaClave = clave
    local l = {}
    K.tiendaCache = l
    for _, t in ipairs(TALENTOS) do l[#l + 1] = {tal = t} end
    for _, id in ipairs(ORDEN.nave) do
        local nv = NAVES[id]
        if not save.tiene.nave[id] and not nv.secreta and not nv.divino then
            l[#l + 1] = {nave = id, precio = K.PRECIO_NAVE[id] or 3000}
        end
    end
    return l
end
]==]
-- MaximotOS (dic 2026): tambien se venden las 3 armas nuevas que te falten
K.CANONES_NUEVOS = {"sierra", "bumeran", "llamas"}
K.PRECIO_CANON = {sierra = 6000, bumeran = 7500, llamas = 9000}
function K.listaTienda()
    local clave = 0
    for i, id in ipairs(ORDEN.nave) do if save.tiene.nave[id] then clave = clave + 2 ^ i end end
    for i, id in ipairs(K.CANONES_NUEVOS) do if save.tiene.canon[id] then clave = clave + 2 ^ (30 + i) end end
    if K.tiendaCache and K.tiendaClave == clave then return K.tiendaCache end
    K.tiendaClave = clave
    local l = {}
    K.tiendaCache = l
    for _, t in ipairs(TALENTOS) do l[#l + 1] = {tal = t} end
    for _, id in ipairs(K.CANONES_NUEVOS) do
        if not save.tiene.canon[id] then l[#l + 1] = {canon = id, precio = K.PRECIO_CANON[id]} end
    end
    for _, id in ipairs(ORDEN.nave) do
        local nv = NAVES[id]
        if not save.tiene.nave[id] and not nv.secreta and not nv.divino then
            l[#l + 1] = {nave = id, precio = K.PRECIO_NAVE[id] or 3000}
        end
    end
    return l
end
function K.costoItem(it) return it.tal and costoTalento(it.tal) or it.precio end
function K.puedeComprar(it)
    if it.tal then return (save.talentos[it.tal.id] or 0) < it.tal.max and save.oro >= costoTalento(it.tal) end
    return save.oro >= it.precio
end
function K.comprarItem(it)
    -- MaximotOS (dic 2026): arma nueva comprada con oro (llega en rareza C)
    if it and it.canon then
        if save.oro < it.precio or save.tiene.canon[it.canon] then sonar(SFX.golpe); return end
        save.oro = save.oro - it.precio
        save.tiene.canon[it.canon] = true
        save.rareza.canon[it.canon] = math.max(1, math.floor(tonumber(save.rareza.canon[it.canon]) or 1))
        guardar()
        sonar(SFX.cofre)
        K.compra = {canon = it.canon}
        return
    end
    if not it then return end
    if it.tal then comprarTalento(it.tal); return end
    if save.oro < it.precio or save.tiene.nave[it.nave] then sonar(SFX.golpe); return end
    save.oro = save.oro - it.precio
    save.tiene.nave[it.nave] = true
    guardar()
    sonar(SFX.cofre)
    K.compra = {nave = it.nave}   -- se muestra "NAVE NUEVA!" en la pestana
end

local function hayTalentoBarato()
    -- for _, t in ipairs(TALENTOS) do
    --     if (save.talentos[t.id] or 0) < t.max and save.oro >= costoTalento(t) then return true end
    -- end
    for _, it in ipairs(K.listaTienda()) do
        if K.puedeComprar(it) then return true end
    end
    return false
end

-- MaximotOS: revisa el guardado al cargar (guardados viejos sin campos nuevos o con valores raros)
function K.validarGuardado()
    local def = porDefecto()
    local function num(v, d) v = tonumber(v); if not v or v ~= v then return d end; return v end
    for _, k in ipairs({"llaves", "nivelMax", "recordInfinito", "mejorTiempo", "recordNiveles", "oro", "cuentaXP", "cuentaNivel",
                        "recordInfDif", "tiempoInfDif", "mejorOleada", "mejorOleadaDif"}) do
        save[k] = math.max(0, num(save[k], def[k]))
    end
    save.oro = math.floor(save.oro); save.llaves = math.floor(save.llaves)
    save.cuentaNivel = math.max(1, math.floor(save.cuentaNivel))
    save.nivelMax = math.max(1, math.min(NIVELES_MAX, math.floor(save.nivelMax)))
    for _, k in ipairs({"talentos", "tiene", "equipo", "rareza", "fragmentos", "prestigio", "fragPrestigio", "logros", "cuenta"}) do
        if type(save[k]) ~= "table" then save[k] = def[k] end
    end
    -- talentos dentro de su maximo
    for _, t in ipairs(TALENTOS) do
        local n = tonumber(save.talentos[t.id])
        if n then save.talentos[t.id] = math.max(0, math.min(t.max, math.floor(n))) end
    end
    for _, cat in ipairs(CATEGORIAS) do
        if type(save.tiene[cat]) ~= "table" then save.tiene[cat] = def.tiene[cat] end
        for id in pairs(def.tiene[cat]) do save.tiene[cat][id] = true end
        -- equipo: debe existir y ser tuyo; si no, vuelve al de siempre
        local eq = save.equipo[cat]
        if type(eq) ~= "string" or not CATALOGO[cat][eq] or not save.tiene[cat][eq] then save.equipo[cat] = def.equipo[cat] end
    end
    for _, cat in ipairs({"canon", "armadura"}) do
        if type(save.rareza[cat]) ~= "table" then save.rareza[cat] = {} end
        if type(save.fragmentos[cat]) ~= "table" then save.fragmentos[cat] = {} end
        if type(save.fragPrestigio[cat]) ~= "table" then save.fragPrestigio[cat] = {} end
    end
    for _, cat in ipairs({"canon", "armadura", "perk"}) do
        if type(save.prestigio[cat]) ~= "table" then save.prestigio[cat] = {} end
        local maxp = (cat == "perk") and K.PRESTIGIO_PERK_MAX or K.PRESTIGIO_MAX
        for id, v in pairs(save.prestigio[cat]) do save.prestigio[cat][id] = math.max(0, math.min(maxp, math.floor(num(v, 0)))) end
    end
    for k, v in pairs(def.cuenta) do save.cuenta[k] = math.max(0, num(save.cuenta[k], v)) end
    -- MaximotOS: campos que antes no se revisaban (un guardado roto aqui cerraba el juego al abrir el menu)
    save.nivelMaxDif = math.max(1, math.min(NIVELES_MAX, math.floor(num(save.nivelMaxDif, 1))))
    -- save.ultimaTarjeta = math.max(0, math.min(NIVELES_MAX, math.floor(num(save.ultimaTarjeta, 0))))   (antes)
    save.ultimaTarjeta = math.max(0, math.min(K.NIVELES_TOTAL, math.floor(num(save.ultimaTarjeta, 0))))
    -- MaximotOS (dic 2026): MUNDO 2. Si ya ganaste el planeta 15 (guardado viejo), se abre el planeta 16.
    save.nivelMax2 = math.max(0, math.min(K.NIVELES_TOTAL, math.floor(num(save.nivelMax2, 0))))
    if save.nivelMax2 <= NIVELES_MAX and save.dificilAbierto == true then save.nivelMax2 = NIVELES_MAX + 1 end
    if type(save.premiosMundo2) ~= "table" then save.premiosMundo2 = {} end
    if save.ganoMundo2 ~= nil and type(save.ganoMundo2) ~= "boolean" then save.ganoMundo2 = (save.ganoMundo2 and true) or nil end
    for _, k in ipairs({"sonido", "musica"}) do
        if type(save[k]) ~= "boolean" then save[k] = true end
    end
    for _, k in ipairs({"ultimaDificil", "dificilAbierto", "ganoDificil"}) do
        if save[k] ~= nil and type(save[k]) ~= "boolean" then save[k] = (save[k] and true) or nil end
    end
    for cat, t in pairs(save.tiene) do
        if type(t) ~= "table" then save.tiene[cat] = def.tiene[cat] or {} end
    end
    for _, cat in ipairs({"canon", "armadura"}) do
        for id, v in pairs(save.rareza[cat]) do save.rareza[cat][id] = math.max(1, math.min(R_MAX, math.floor(num(v, 1)))) end
        for id, v in pairs(save.fragmentos[cat]) do save.fragmentos[cat][id] = math.max(0, math.floor(num(v, 0))) end
        for id, v in pairs(save.fragPrestigio[cat]) do save.fragPrestigio[cat][id] = math.max(0, math.floor(num(v, 0))) end
    end
    -- numeros gigantes o infinitos no se pueden guardar bien
    for _, k in ipairs({"oro", "llaves", "recordInfinito", "recordNiveles", "recordInfDif", "cuentaXP"}) do
        save[k] = math.min(save[k], 2 ^ 50)
    end
end

-- ------------------------------------------------------------------ menu principal (lobby)
local TABS = {"COFRES", "EQUIPO", "JUGAR", "TALENTOS", "AJUSTES"}
local PLANETAS = {
    {nombre = "LUNA VERDE",        col = C.verde},
    {nombre = "NEBULOSA ROSA",     col = C.rosa},
    {nombre = "CINTURON NARANJA",  col = C.naranja},
    {nombre = "MAR AZUL",          col = C.azul},
    {nombre = "DESIERTO ROJO",     col = C.rojo},
    {nombre = "HIELO CIAN",        col = C.cian},
    {nombre = "JUNGLA MORADA",     col = C.morado},
    {nombre = "VOLCAN AMARILLO",   col = C.amarillo},
    {nombre = "AGUJERO NEGRO",     col = C.gris},
    -- {nombre = "CORAZON MAXIMOT",   col = C.blanco},
    -- MaximotOS: 5 planetas nuevos antes del final
    {nombre = "PLANETA CRISTAL",   col = C.cian},
    {nombre = "MUNDO TORMENTA",    col = C.azul},
    {nombre = "LUNA DE LAVA",      col = C.naranja},
    {nombre = "BOSQUE ESTELAR",    col = C.verde},
    {nombre = "REINO FANTASMA",    col = C.rosa},
    {nombre = "CORAZON MAXIMOT",   col = C.blanco},
    -- MaximotOS (dic 2026): MUNDO 2 - NEBULOSA OSCURA
    {nombre = "ARRECIFE ESTELAR",  col = C.cian},
    {nombre = "CIUDAD NEON",       col = C.rosa},
    {nombre = "PANTANO TOXICO",    col = C.verde},
    {nombre = "CUEVA DE CRISTAL",  col = C.morado},
    {nombre = "TRONO DEL VACIO",   col = C.gris},
}
-- local CLIMA = {"esporas", "nebulosa", "brasas", "lluvia", "brasas", "nieve", "esporas", "brasas", "vacio",
--     "nieve", "rayos", "brasas", "esporas", "fantasmas", "nebulosa"}   (antes)
local CLIMA = {"esporas", "nebulosa", "brasas", "lluvia", "brasas", "nieve", "esporas", "brasas", "vacio",
    "nieve", "rayos", "brasas", "esporas", "fantasmas", "nebulosa",
    "burbujas", "neon", "esporas", "nieve", "vacio"}
K.PLANETAS = PLANETAS
local function temaFondo()
    if not run or estado == "lobby" or estado == "final" then return nil end
    local n = (run.modo == "niveles") and run.nivel or (((run.tier or 1) - 1) % #PLANETAS + 1)
    n = math.max(1, math.min(#PLANETAS, n))
    return n, PLANETAS[n].col, CLIMA[n] or "nebulosa"
end

local lob = {tab = 3, foco = "contenido", tarjeta = 0, equipoSel = 1, talentoSel = 1, cofreSel = 1, ajusteSel = 1, ayuda = false}

-- local function tarjetaAbierta(i) return i == 0 or i <= save.nivelMax end
-- local function tarjetaMax() return math.min(10, save.nivelMax + 1) end
-- MaximotOS: ahora son 15 planetas. Si ya le ganaste al rey en el 10 (tienes la nave CORONA), se abre el 11.
local function tarjetaAbierta(i)
    if save.nivelMax == 10 and save.tiene.nave.corona then save.nivelMax = 11 end
    -- MaximotOS (dic 2026): MUNDO 2 (planetas 16 a 20), solo en modo normal
    if i > NIVELES_MAX then return (not lob.dificil) and i <= (tonumber(save.nivelMax2) or 0) end
    -- if lob.dificil then return i >= 1 and i <= (save.nivelMaxDif or 1) end
    -- MaximotOS (idea de Maximo): el INFINITO DIFICIL (tarjeta 0) siempre esta abierto;
    -- los planetas en DIFICIL siguen pidiendo ganar los 15 planetas primero
    if lob.dificil then
        if i == 0 then return true end
        return (save.dificilAbierto and i >= 1 and i <= (save.nivelMaxDif or 1)) and true or false
    end
    return i == 0 or i <= save.nivelMax
end
-- local function tarjetaMax() return math.min(NIVELES_MAX, (lob.dificil and (save.nivelMaxDif or 1) or save.nivelMax) + 1) end -- se ve el siguiente capitulo bloqueado, no mas
local function tarjetaMax()
    if lob.dificil and not save.dificilAbierto then return 1 end   -- MaximotOS: se ve el planeta 1 bloqueado
    -- MaximotOS (dic 2026): al llegar al planeta 15 ya se ve el MUNDO 2 (bloqueado hasta ganarlo)
    if not lob.dificil and save.nivelMax >= NIVELES_MAX then
        return math.min(K.NIVELES_TOTAL, math.max(NIVELES_MAX + 1, (tonumber(save.nivelMax2) or 0) + 1))
    end
    return math.min(NIVELES_MAX, (lob.dificil and (save.nivelMaxDif or 1) or save.nivelMax) + 1)
end -- se ve el siguiente capitulo bloqueado, no mas

-- ------------------------------------------------------------------ FUSIONAR (idea de Maximo)
-- En EQUIPO, el boton Y abre la lista de tus armas y armaduras. Con los repetidos que juntas en
-- los cofres las subes de rareza (C > B > A > S ...). Si te faltan repetidos, puedes completarlos con oro.
-- antes:
-- local function listaFusion()
--     local l = {}
--     for _, cat in ipairs({"canon", "armadura"}) do
--         for _, id in ipairs(ORDEN[cat]) do
--             if save.tiene[cat][id] then l[#l + 1] = {cat = cat, id = id} end
--         end
--     end
--     return l
-- end
-- MaximotOS: ahora tambien salen los perks, y lo que ya es DIVINO SS sube de PRESTIGIO con oro
local function listaFusion()
    local l = {}
    for _, cat in ipairs({"canon", "armadura", "perk"}) do
        for _, id in ipairs(ORDEN[cat]) do
            if save.tiene[cat][id] and id ~= "ninguno" then l[#l + 1] = {cat = cat, id = id} end
        end
    end
    return l
end

-- rareza, repetidos que tienes, repetidos que hacen falta, oro para completar los que faltan
local function infoFusion(it)
    -- local r = rarezaDe(it.cat, it.id)
    local r = rarezaDe(it.cat, it.id) or R_MAX   -- MaximotOS: los perks no tienen rareza (cuentan como maxima)
    if r >= R_MAX then return r, 0, 0, 0 end
    local f = tonumber(save.fragmentos[it.cat][it.id]) or 0
    local n = REPETIDOS[r]
    return r, f, n, math.max(0, n - f) * 150 * r
end

-- MaximotOS: prestigio actual, maximo, repetidos, repetidos que faltan y oro para subir 1 prestigio
function K.infoPres(it)
    local pr = prestigioDe(it.cat, it.id)
    local maxp = (it.cat == "perk") and K.PRESTIGIO_PERK_MAX or K.PRESTIGIO_MAX
    if pr >= maxp then return pr, maxp, 0, 0, 0 end
    if it.cat == "perk" then return pr, maxp, 0, 1, 1500 * (pr + 1) end
    local f = tonumber(save.fragPrestigio[it.cat] and save.fragPrestigio[it.cat][it.id]) or 0
    local nec = 3 + pr
    f = math.min(f, nec)
    return pr, maxp, f, nec, math.max(1, nec - f) * 200 * (pr + 1)
end
function K.comprarPrestigio(it)
    local pr, maxp, _, _, costo = K.infoPres(it)
    if pr >= maxp or save.oro < costo then sonar(SFX.golpe); return end
    save.oro = save.oro - costo
    save.prestigio[it.cat][it.id] = pr + 1
    if it.cat ~= "perk" then save.fragPrestigio[it.cat] = save.fragPrestigio[it.cat] or {}; save.fragPrestigio[it.cat][it.id] = 0 end
    guardar()
    lob.fusionAnim = {cat = it.cat, id = it.id, r = rarezaDe(it.cat, it.id) or R_MAX, pres = pr + 1}
    sonar(SFX.cofre)
end

local function hayFusion()
    for _, it in ipairs(listaFusion()) do
        local r, f, n = infoFusion(it)
        if r < R_MAX and f >= n then return true end
    end
    return false
end

local function fusionar(it)
    if not it then return end
    local r, f, n, costo = infoFusion(it)
    -- if r >= R_MAX or (f < n and save.oro < costo) then sonar(SFX.golpe); return end
    if r >= R_MAX then K.comprarPrestigio(it); return end   -- MaximotOS: ya es maximo: sube de prestigio
    if f < n and save.oro < costo then sonar(SFX.golpe); return end
    if f < n then save.oro = save.oro - costo; f = n end
    save.fragmentos[it.cat][it.id] = f - n      -- los repetidos que sobran se quedan para la siguiente
    save.rareza[it.cat][it.id] = r + 1
    guardar()
    lob.fusionAnim = {cat = it.cat, id = it.id, r = r + 1}
    sonar(SFX.cofre)
end

-- jugar la tarjeta elegida (y recordarla para la proxima vez)
local ultimaPartida = nil
local function jugarTarjeta(i)
    if not tarjetaAbierta(i) then sonar(SFX.golpe); return end
    save.ultimaTarjeta = i
    save.ultimaDificil = lob.dificil and true or false   -- MaximotOS: recuerda si jugabas en DIFICIL
    guardar()
    sonar(SFX.objeto)
    -- ultimaPartida = (i == 0) and {"infinito"} or {"niveles", i}
    -- ultimaPartida = (i == 0) and {"infinito"} or {"niveles", i, lob.dificil}
    ultimaPartida = (i == 0) and {"infinito", 1, lob.dificil} or {"niveles", i, lob.dificil}   -- MaximotOS: INFINITO DIFICIL
    nuevaPartida(ultimaPartida[1], ultimaPartida[2], ultimaPartida[3])
end

local function cambiarTab(d)
    local nuevo = math.max(1, math.min(#TABS, lob.tab + d))
    if nuevo ~= lob.tab then lob.tab = nuevo; sonar(SFX.menu) end
end

local function cambiarEquipo(cat, d)
    local propios = {}
    for _, id in ipairs(ORDEN[cat]) do if save.tiene[cat][id] then propios[#propios + 1] = id end end
    local idx = 1
    for i, id in ipairs(propios) do if id == save.equipo[cat] then idx = i end end
    idx = idx + d
    if idx < 1 then idx = #propios elseif idx > #propios then idx = 1 end
    save.equipo[cat] = propios[idx]
    guardar()
    sonar(SFX.menu)
end

local function accionLobby(a)
    if cofre then
        if a == "aceptar" or a == "atras" or a == "start" then
            -- A durante la animacion la salta; A otra vez cierra
            if cofre.t < 1.2 then cofre.t = 1.2 else cofre = nil end
        end
        return
    end
    if lob.ayuda then
        if a == "aceptar" or a == "atras" or a == "start" then lob.ayuda = false end
        return
    end
    -- MaximotOS: aviso de nave comprada: cualquier boton lo cierra
    if K.compra then
        if a == "aceptar" or a == "atras" or a == "start" then K.compra = nil end
        return
    end
    -- pantalla FUSIONAR
    if lob.fusion then
        if lob.fusionAnim then
            if a == "aceptar" or a == "atras" or a == "start" then lob.fusionAnim = nil end
            return
        end
        local l = listaFusion()
        if a == "arriba" then lob.fusionSel = (lob.fusionSel - 2) % #l + 1; sonar(SFX.menu)
        elseif a == "abajo" then lob.fusionSel = lob.fusionSel % #l + 1; sonar(SFX.menu)
        elseif a == "aceptar" then fusionar(l[lob.fusionSel])
        elseif a == "atras" or a == "fusionar" then lob.fusion = false; sonar(SFX.menu) end
        return
    end
    if a == "fusionar" and lob.foco == "contenido" and TABS[lob.tab] == "EQUIPO" then
        lob.fusion = true; lob.fusionSel = 1; sonar(SFX.menu); return
    end
    -- MaximotOS: pantalla de LOGROS: cualquier boton la cierra; Y en AJUSTES la abre
    if lob.logros then
        if a == "atras" or a == "aceptar" or a == "fusionar" or a == "start" then lob.logros = false; sonar(SFX.menu) end
        return
    end
    if a == "fusionar" and lob.foco == "contenido" and TABS[lob.tab] == "TALENTOS" then K.V4.FJ.pantalla(); return end   -- (4.0)
    if a == "fusionar" and lob.foco == "contenido" and TABS[lob.tab] == "AJUSTES" then
        -- lob.logros = true; sonar(SFX.menu); return   (antes: la lista vieja de 18 logros)
        if K.LG then K.LG.pantalla() else lob.logros = true; sonar(SFX.menu) end   -- (logros) la pantalla nueva con PM
        return
    end
    -- MaximotOS: boton Y en JUGAR cambia entre NORMAL y MODO DIFICIL (cuando ya ganaste los 15 planetas)
    if a == "fusionar" and lob.foco == "contenido" and TABS[lob.tab] == "JUGAR" then
        -- if not save.dificilAbierto then sonar(SFX.golpe); return end
        lob.dificil = not lob.dificil
        -- lob.tarjeta = lob.dificil and math.max(1, math.min(NIVELES_MAX, save.nivelMaxDif or 1)) or math.min(NIVELES_MAX, save.nivelMax)
        -- MaximotOS: el INFINITO (tarjeta 0) se queda; en los planetas va al ultimo abierto
        if lob.tarjeta ~= 0 then
            if lob.dificil then
                lob.tarjeta = save.dificilAbierto and math.max(1, math.min(NIVELES_MAX, save.nivelMaxDif or 1)) or 0
            else
                lob.tarjeta = math.min(NIVELES_MAX, save.nivelMax)
            end
        end
        sonar(SFX.menu); return
    end
    if a == "tabIzq" then cambiarTab(-1); return end
    if a == "tabDer" then cambiarTab(1); return end
    -- START desde cualquier pestana: a jugar directo
    if a == "start" then lob.tab = 3; lob.foco = "contenido"; jugarTarjeta(lob.tarjeta); return end

    if lob.foco == "barra" then
        if a == "izq" then cambiarTab(-1)
        elseif a == "der" then cambiarTab(1)
        elseif a == "arriba" or a == "aceptar" then lob.foco = "contenido"; sonar(SFX.menu) end
        return
    end
    if a == "atras" then lob.foco = "barra"; sonar(SFX.menu); return end

    local tab = TABS[lob.tab]
    if tab == "JUGAR" then
        -- if a == "izq" then lob.tarjeta = math.max(lob.dificil and 1 or 0, lob.tarjeta - 1); sonar(SFX.menu)   -- en DIFICIL no hay infinito
        if a == "izq" then lob.tarjeta = math.max(0, lob.tarjeta - 1); sonar(SFX.menu)   -- MaximotOS: ahora hay INFINITO DIFICIL
        elseif a == "der" then
            if lob.tarjeta < tarjetaMax() then lob.tarjeta = lob.tarjeta + 1; sonar(SFX.menu) end
        elseif a == "abajo" then lob.foco = "barra"
        elseif a == "aceptar" then jugarTarjeta(lob.tarjeta) end
    elseif tab == "EQUIPO" then
        if a == "arriba" then lob.equipoSel = math.max(1, lob.equipoSel - 1); sonar(SFX.menu)
        elseif a == "abajo" then
            if lob.equipoSel == #CATEGORIAS then lob.foco = "barra" else lob.equipoSel = lob.equipoSel + 1 end
            sonar(SFX.menu)
        elseif a == "izq" then cambiarEquipo(CATEGORIAS[lob.equipoSel], -1)
        elseif a == "der" or a == "aceptar" then cambiarEquipo(CATEGORIAS[lob.equipoSel], 1) end
    elseif tab == "TALENTOS" then
        -- antes (cuadricula de 2 x 3):
        -- local s = lob.talentoSel
        -- if a == "izq" and s % 2 == 0 then lob.talentoSel = s - 1; sonar(SFX.menu)
        -- elseif a == "der" and s % 2 == 1 then lob.talentoSel = s + 1; sonar(SFX.menu)
        -- elseif a == "arriba" and s > 2 then lob.talentoSel = s - 2; sonar(SFX.menu)
        -- elseif a == "abajo" then
        --     if s > 4 then lob.foco = "barra" else lob.talentoSel = s + 2 end
        --     sonar(SFX.menu)
        -- elseif a == "aceptar" then comprarTalento(TALENTOS[s]) end
        -- MaximotOS: lista larga que se desplaza (talentos y naves a la venta)
        local l = K.listaTienda()
        local s = math.max(1, math.min(#l, lob.talentoSel))
        if a == "arriba" then lob.talentoSel = math.max(1, s - 1); sonar(SFX.menu)
        elseif a == "abajo" then
            if s >= #l then lob.foco = "barra" else lob.talentoSel = s + 1 end
            sonar(SFX.menu)
        elseif a == "izq" then lob.talentoSel = math.max(1, s - 5); sonar(SFX.menu)
        elseif a == "der" then lob.talentoSel = math.min(#l, s + 5); sonar(SFX.menu)
        elseif a == "aceptar" then K.comprarItem(l[s]); lob.talentoSel = math.max(1, math.min(#K.listaTienda(), s)) end
    elseif tab == "COFRES" then
        -- fila de arriba: 1 2 3 ; fila de abajo: 4 5
        local s, n = lob.cofreSel, #TIPOS_COFRE
        if a == "izq" and s ~= 1 and s ~= 4 then lob.cofreSel = s - 1; sonar(SFX.menu)
        elseif a == "der" and s ~= 3 and s < n then lob.cofreSel = s + 1; sonar(SFX.menu)
        elseif a == "arriba" and s > 3 then lob.cofreSel = s - 3; sonar(SFX.menu)
        elseif a == "abajo" then
            if s > 3 then lob.foco = "barra" else lob.cofreSel = s + 3 end   -- (4.0) 6 cofres
            sonar(SFX.menu)
        elseif a == "aceptar" then abrirCofre(TIPOS_COFRE[s])
        elseif a == "fusionar" then abrirVarios(TIPOS_COFRE[s]) end   -- boton Y: abrir todos los que alcancen
    elseif tab == "AJUSTES" then
        if a == "arriba" then lob.ajusteSel = math.max(1, lob.ajusteSel - 1); sonar(SFX.menu)
        elseif a == "abajo" then
            -- if lob.ajusteSel == 4 then lob.foco = "barra" else lob.ajusteSel = lob.ajusteSel + 1 end   (antes: 4 opciones)
            if lob.ajusteSel == #MENU3.ajustes then lob.foco = "barra" else lob.ajusteSel = lob.ajusteSel + 1 end   -- (logros) 5 con LOGROS
            sonar(SFX.menu)
        elseif a == "aceptar" or a == "izq" or a == "der" then
            if lob.ajusteSel == 1 then
                save.sonido = not save.sonido
                love.audio.setVolume(save.sonido and 1 or 0)
                guardar()
                sonar(SFX.menu)
            elseif lob.ajusteSel == 2 then
                save.musica = not save.musica
                if not save.musica then musica(nil) end
                guardar()
                sonar(SFX.menu)
            elseif lob.ajusteSel == 3 and a == "aceptar" then
                lob.ayuda = true
            -- elseif lob.ajusteSel == 4 and a == "aceptar" then   (antes)
            elseif MENU3.ajustes[lob.ajusteSel] == "LOGROS" and a == "aceptar" then K.LG.pantalla()   -- (logros)
            elseif MENU3.ajustes[lob.ajusteSel] == "FORJA" and a == "aceptar" then K.V4.FJ.pantalla()   -- (4.0)
            elseif MENU3.ajustes[lob.ajusteSel] == "SALIR DEL JUEGO" and a == "aceptar" then   -- (logros) ahora es la 5
                love.event.quit()
            end
        end
    end
end

-- ------------------------------------------------------------------ entrada unificada (teclado y mando)
local ultimo = {}
-- MaximotOS: en la consola cada boton fisico llega 2 veces: como boton del mando y como tecla
-- (el .gptk: a=z, b=x, x/y=c, l1=q, r1=e, start=enter, back=esc, cruceta=flechas).
-- Se ignora el "eco" del MISMO boton fisico que llega por la otra via en menos de 0.12 seg.
-- Dos toques rapidos de verdad en el mismo aparato si cuentan, y en la PC (solo teclado) nada cambia.
K.ECO = 0.12
K.FISICO_TECLA = {z = "a", x = "b", c = "y", q = "l1", e = "r1", ["return"] = "start", escape = "back",
    up = "arriba", down = "abajo", left = "izq", right = "der"}
K.FISICO_MANDO = {a = "a", b = "b", x = "y", y = "y", leftshoulder = "l1", rightshoulder = "r1", start = "start", back = "back",
    dpup = "arriba", dpdown = "abajo", dpleft = "izq", dpright = "der"}
K.ultimoFisico = {teclado = {}, mando = {}}
function K.esEco(fuente, fisico)
    if not fisico then return false end
    local ahora = love.timer.getTime()
    local otra = (fuente == "teclado") and K.ultimoFisico.mando or K.ultimoFisico.teclado
    local t = otra[fisico]
    if t and ahora - t < K.ECO then
        otra[fisico] = nil   -- cada toque tiene un solo eco: el siguiente toque real ya cuenta
        return true
    end
    K.ultimoFisico[fuente][fisico] = ahora
    return false
end
local function accion(a)
    -- antes: evita dobles (mando y teclado a la vez) con 0.08 seg por accion; fallaba cuando el eco
    -- llegaba como OTRA accion (B cerraba la pausa y el eco tiraba una bomba) o tarde.
    -- local ahora = love.timer.getTime()
    -- if ultimo[a] and ahora - ultimo[a] < 0.08 then return end
    -- ultimo[a] = ahora

    if estado == "lobby" then
        accionLobby(a)

    elseif estado == "jugando" then
        if a == "start" then pausaSel = 1; estado = "pausa"
        -- elseif a == "bomba" then usarBomba() end   (antes)
        elseif a == "bomba" then usarBomba()
        elseif a == "impulso" then K.impulso()   -- (2.0) IMPULSO
        elseif a == "forja" then K.V4.boton() end   -- (4.0) L1 con cosas de la FORJA

    elseif estado == "pausa" then
        -- if a == "arriba" or a == "abajo" then pausaSel = 3 - pausaSel; sonar(SFX.menu)   (antes: 2 opciones)
        if a == "arriba" or a == "abajo" then pausaSel = (pausaSel - 1 + ((a == "abajo") and 1 or -1)) % #K.OPS_PAUSA + 1; sonar(SFX.menu)   -- (logros)
        elseif a == "start" or a == "atras" then estado = "jugando"
        elseif a == "aceptar" then
            -- if pausaSel == 1 then estado = "jugando" else terminarPartida() end   (antes)
            local op = K.OPS_PAUSA[pausaSel]   -- (logros)
            if op == "SEGUIR" then estado = "jugando" elseif op == "LOGROS" then K.LG.pantalla()
            elseif op == "FORJA" then K.V4.FJ.pantalla()   -- (4.0)
            else terminarPartida() end
        end

    elseif estado == "mejora" then
        if mejoraEspera > 0 then return end
        if a == "izq" or a == "arriba" then mejoraSel = (mejoraSel - 2) % #mejoraOpciones + 1; sonar(SFX.menu)
        elseif a == "der" or a == "abajo" then mejoraSel = mejoraSel % #mejoraOpciones + 1; sonar(SFX.menu)
        elseif a == "aceptar" or a == "start" then
            if mejoraOpciones[mejoraSel] then aplicarMejora(mejoraOpciones[mejoraSel]) else estado = "jugando" end
            sonar(SFX.objeto)
        end

    elseif estado == "final" then
        if run.finalT > 2 and (a == "aceptar" or a == "start" or a == "atras") then estado = "victoria" end

    elseif estado == "gameover" or estado == "victoria" then
        if finEspera > 0 then return end
        if estado == "gameover" and ultimaPartida and (a == "aceptar" or a == "start") then
            -- reintentar al instante, mismo modo y capitulo
            sonar(SFX.objeto)
            nuevaPartida(ultimaPartida[1], ultimaPartida[2], ultimaPartida[3])
        elseif a == "aceptar" or a == "start" or a == "atras" then
            estado = "lobby"
            lob.foco = "contenido"
            lob.tab = 3
            -- if run.modo == "niveles" then lob.tarjeta = math.min(NIVELES_MAX, save.nivelMax) end
            if run.modo == "niveles" then
                lob.tarjeta = math.min(NIVELES_MAX, run.dificil and (save.nivelMaxDif or 1) or save.nivelMax)   -- MaximotOS
                -- MaximotOS (dic 2026): si jugabas el MUNDO 2 (o lo acabas de abrir) vuelves a su ultimo planeta
                if K.esMundo2(run.nivel) or run.abrioMundo2 then
                    lob.tarjeta = math.min(K.NIVELES_TOTAL, math.max(NIVELES_MAX + 1, tonumber(save.nivelMax2) or 0))
                end
            end
        end
    end
end

-- TECLADO DE PC (la consola manda z, x, enter, esc, q, e y flechas)
--   mover: WASD o flechas      disparar / aceptar: ESPACIO, J o Z
--   bomba: SHIFT, K o X        atras / pausa: ESC o BORRAR
--   jugar / pausa: ENTER       pestanas: Q y E       pantalla completa: F11
K.TECLAS_PC = {w = true, a = true, s = true, d = true, space = true, j = true, k = true, lshift = true, rshift = true, backspace = true, p = true, f11 = true}
function love.keypressed(k)
    if K.esEco("teclado", K.FISICO_TECLA[k]) then return end   -- MaximotOS: eco del boton del mando
    if K.TECLAS_PC[k] then usaTeclado = true end
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()); love.resize(love.graphics.getDimensions()); return end
    if k == "up" or k == "w" then accion("arriba")
    elseif k == "down" or k == "s" then accion("abajo")
    elseif k == "left" or k == "a" then accion("izq")
    elseif k == "right" or k == "d" then accion("der")
    elseif k == "z" or k == "space" or k == "j" then accion("aceptar")
    elseif k == "lshift" or k == "rshift" or k == "k" then
        if estado == "jugando" then accion("bomba") end
    elseif k == "x" then
        if estado == "jugando" then accion("bomba") else accion("atras") end
    elseif k == "backspace" then
        if estado == "jugando" then accion("start") else accion("atras") end
    elseif k == "p" then
        if estado == "jugando" or estado == "pausa" then accion("start") end
    elseif k == "q" then
        if estado == "jugando" then accion(K.V4.hayUsables() and "forja" or "bomba")   -- (4.0) antes siempre "bomba"
        else accion("tabIzq") end
    elseif k == "e" then
        if estado ~= "jugando" then accion("tabDer") end
    elseif k == "f" then
        if estado == "lobby" then accion("fusionar") end   -- FUSIONAR en la PC
    elseif k == "c" then
        if estado == "jugando" then accion("impulso") end   -- (2.0) IMPULSO en la PC (y el X/Y de la consola)
    elseif k == "return" or k == "kpenter" then accion("start")
    elseif k == "escape" then
        if estado == "jugando" then accion("start") else accion("atras") end
    end
end

function love.gamepadpressed(js, b)
    if K.esEco("mando", K.FISICO_MANDO[b]) then return end   -- MaximotOS: eco de la tecla del .gptk
    usaTeclado = false
    if b == "dpup" then accion("arriba")
    elseif b == "dpdown" then accion("abajo")
    elseif b == "dpleft" then accion("izq")
    elseif b == "dpright" then accion("der")
    elseif b == "a" then accion("aceptar")
    elseif b == "b" then
        if estado == "jugando" then accion("bomba") else accion("atras") end
    elseif b == "leftshoulder" then
        if estado == "jugando" then accion(K.V4.hayUsables() and "forja" or "bomba")   -- (4.0) antes siempre "bomba"
        else accion("tabIzq") end
    elseif b == "rightshoulder" then
        if estado ~= "jugando" then accion("tabDer") end
    elseif b == "y" or b == "x" then
        -- if estado == "lobby" then accion("fusionar") end   (antes)
        if estado == "lobby" then accion("fusionar")
        elseif estado == "jugando" then accion("impulso") end   -- (2.0) IMPULSO   -- FUSIONAR (X o Y, por si la consola los tiene al reves)
    elseif b == "start" then
        if js:isGamepadDown("back") then love.event.quit() else accion("start") end
    elseif b == "back" then
        -- MaximotOS: SELECT hace lo mismo que antes hacia su eco ESC (atras / pausa), pero una sola vez
        if estado == "jugando" then accion("start") else accion("atras") end
    end
end

-- stick izquierdo en menus
local stickListo = true
local function stickMenus()
    if estado == "jugando" then return end
    -- for _, js in ipairs(love.joystick.getJoysticks()) do   (antes)
    for _, js in ipairs(K.listaMandos()) do   -- (2.0)
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if math.abs(ax) < 0.3 and math.abs(ay) < 0.3 then
                stickListo = true
            elseif stickListo then
                stickListo = false
                -- if math.abs(ay) > math.abs(ax) then
                --     accion(ay < 0 and "arriba" or "abajo")
                -- else
                --     accion(ax < 0 and "izq" or "der")
                -- end
                -- MaximotOS: el stick tambien puede llegar como flechas del teclado: se filtra el eco
                local d
                if math.abs(ay) > math.abs(ax) then d = (ay < 0) and "arriba" or "abajo"
                else d = (ax < 0) and "izq" or "der" end
                if not K.esEco("mando", d) then accion(d) end
            end
        end
    end
end

-- mantener presionada una direccion en los menus la repite (rapido para recorrer listas)
local rep = {dir = nil, t = 0}
local function direccionMantenida()
    local kb = love.keyboard.isDown
    if kb("up", "w") then return "arriba" elseif kb("down", "s") then return "abajo"
    elseif kb("left", "a") then return "izq" elseif kb("right", "d") then return "der" end
    -- for _, js in ipairs(love.joystick.getJoysticks()) do   (antes)
    for _, js in ipairs(K.listaMandos()) do   -- (2.0)
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if js:isGamepadDown("dpup") or ay < -0.6 then return "arriba"
            elseif js:isGamepadDown("dpdown") or ay > 0.6 then return "abajo"
            elseif js:isGamepadDown("dpleft") or ax < -0.6 then return "izq"
            elseif js:isGamepadDown("dpright") or ax > 0.6 then return "der" end
        end
    end
    return nil
end
local function repetirMenus(dt)
    local d = direccionMantenida()
    if estado ~= rep.estado then
        -- al cambiar de pantalla (ej. subir de nivel mientras te mueves) hay que soltar primero
        rep.estado = estado; rep.dir = d; rep.soltar = d ~= nil
    end
    if estado == "jugando" or estado == "final" then return end
    if rep.soltar then
        if d then return end
        rep.soltar = false
    end
    if d ~= rep.dir then rep.dir = d; rep.t = 0.32; return end -- el primer toque ya lo atendio el evento
    if not d then return end
    rep.t = rep.t - dt
    if rep.t <= 0 then
        rep.t = 0.08
        ultimo[d] = nil
        accion(d)
    end
end

-- ------------------------------------------------------------------ LOVE
function love.load()
    crearFuente()
    crearFuente7()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
    -- canvas = love.graphics.newCanvas(W, H)
    canvas = nil   -- MaximotOS: love.resize lo crea del tamano de la pantalla (si no, quedaba de 200x200 al recargar)
    cargarSprites()
    cargarIconos()
    K.cargarNuevo()   -- MaximotOS (dic 2026): sprites del MUNDO 2 y de las armas nuevas
    cargarSonidos()
    cargarMusica()
    cargarGuardado()
    love.audio.setVolume(save.sonido and 1 or 0)
    -- el menu abre en el ultimo capitulo que jugaste
    local ut = save.ultimaTarjeta or 0
    lob.dificil = (save.ultimaDificil == true) or nil   -- MaximotOS: vuelve al modo (normal o DIFICIL) de la ultima vez
    lob.tarjeta = tarjetaAbierta(ut) and ut or 0
    crearEstrellas()
    balas, balasEnemigas, enemigos, objetos, particulas, textos = {}, {}, {}, {}, {}, {}
    love.resize(love.graphics.getDimensions())
end

function love.resize(w, h)
    local s = math.min(w / W, h / H)
    -- escala = (s >= 1) and math.floor(s) or s  -- antes: solo saltos exactos (en 720 quedaba un cuadro de 600 con bordes negros)
    escala = s  -- MaximotOS: llena toda la pantalla (720 / 200 = 3.6)
    K.cacheProb = {}   -- los anchos de texto cambian con la resolucion
    -- resolucion interna = la de la pantalla (hasta 6x), asi el texto se ve nitido
    -- local nuevo = (escala >= 2) and math.min(6, math.floor(escala)) or 1
    local nuevo = (escala >= 2) and math.min(6, escala) or 1  -- MaximotOS: se dibuja directo a la resolucion de la pantalla
    if nuevo ~= RES or not canvas then
        RES = nuevo
        canvas = love.graphics.newCanvas(math.floor(W * RES + 0.5), math.floor(H * RES + 0.5))
    end
    offX = math.floor((w - W * escala) / 2)
    offY = math.floor((h - H * escala) / 2)
end

K.BAT = {"batalla", "batalla2", "batalla3", "batalla4"}
K.OPS_PAUSA = {"SEGUIR", "SALIR AL MENU"}   -- (3.0)
function love.update(dt)
    dt = math.min(dt, 1 / 20)
    tiempo = tiempo + dt
    temblor = math.max(0, temblor - dt)
    stickMenus()
    repetirMenus(dt)
    finEspera = math.max(0, finEspera - dt)

    -- musica segun lo que pasa en pantalla
    if not save.musica then musica(nil)
    elseif estado == "jugando" or estado == "pausa" or estado == "mejora" then
        -- musica(jefeActivo and "jefe" or "batalla")
        -- MaximotOS: la cancion cambia segun el planeta
        local nt = temaFondo() or 1
        -- local BAT = {"batalla", "batalla2", "batalla3", "batalla4"}   (antes: tabla nueva en cada cuadro)
        local BAT = K.BAT
        -- musica(jefeActivo and ((nt % 2 == 0) and "jefe2" or "jefe") or BAT[(nt - 1) % #BAT + 1])   (antes)
        musica((jefeActivo or V3.enDoomsday()) and ((nt % 2 == 0) and "jefe2" or "jefe") or BAT[(nt - 1) % #BAT + 1])   -- (3.0)
    elseif estado == "final" or estado == "victoria" then musica("final")
    else musica("menu") end
    if musicaActual then musicaActual:setVolume((estado == "pausa") and 0.25 or 0.7) end

    for _, s in ipairs(estrellas) do
        s.y = s.y + s.v * dt * ((estado == "jugando") and 1 or 0.4)
        if s.y > H then s.y = 0; s.x = rnd() * W end
    end

    if estado == "jugando" then
        actualizarPartida(dt)
    elseif estado == "mejora" then
        mejoraEspera = math.max(0, mejoraEspera - dt)
    elseif estado == "final" then
        run.finalT = run.finalT + dt
    elseif estado == "lobby" and cofre then
        cofre.t = cofre.t + dt
    end

    if estado ~= "pausa" and estado ~= "mejora" then
        local n = 0
        local pool = K.poolPart
        for i = 1, #particulas do
            local p = particulas[i]
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.vida = p.vida - dt
            -- if p.vida > 0 then n = n + 1; particulas[n] = p end
            if p.vida > 0 then n = n + 1; particulas[n] = p
            elseif #pool < K.PARTICULAS_MAX then pool[#pool + 1] = p end   -- MaximotOS: se reusa
        end
        for i = #particulas, n + 1, -1 do particulas[i] = nil end
        -- MaximotOS: ondas de explosion
        local no = 0
        for i = 1, #K.ondas do
            local o = K.ondas[i]
            o.vida = o.vida - dt
            if o.vida > 0 then no = no + 1; K.ondas[no] = o
            elseif #K.poolOnda < 24 then K.poolOnda[#K.poolOnda + 1] = o end
        end
        for i = #K.ondas, no + 1, -1 do K.ondas[i] = nil end
        local m = 0
        for i = 1, #textos do
            local t = textos[i]
            t.y = t.y - 15 * dt
            t.vida = t.vida - dt
            if t.vida > 0 then m = m + 1; textos[m] = t end
        end
        for i = #textos, m + 1, -1 do textos[i] = nil end
    end
end

-- ------------------------------------------------------------------ dibujo
local function dibujarSprite(img, x, y, destello)
    love.graphics.setColor(1, 1, 1, 1)
    local px, py = math.floor(x - img:getWidth() / 2), math.floor(y - img:getHeight() / 2)
    love.graphics.draw(img, px, py)
    -- if destello then
    --     love.graphics.setBlendMode("add")
    --     love.graphics.draw(img, px, py)
    --     love.graphics.draw(img, px, py)
    --     love.graphics.setBlendMode("alpha")
    -- end
    -- MaximotOS: destello de golpe = silueta blanca encima (1 dibujo en vez de 2 y cambio de mezcla)
    if destello then
        local b = K.BLANCO[img]
        if b then love.graphics.setColor(1, 1, 1, 0.85); love.graphics.draw(b, px, py) end
    end
end

--[[ antes (probado y descartado: no era mas rapido que los rectangulos y los puntos pueden verse distinto en la consola)
-- MaximotOS: chispas como puntos con su color (las tablas de cada punto se guardan y se reusan)
K.ptos = {{}, {}}
K.ptosSobra = {}
function K.dibujarParticulas()
    local L1, L2 = K.ptos[1], K.ptos[2]
    local n1, n2 = 0, 0
    local sobra = K.ptosSobra
    local floor, min = math.floor, math.min
    for i = 1, #particulas do
        local p = particulas[i]
        local L, n
        if p.tam == 2 then n2 = n2 + 1; L, n = L2, n2 else n1 = n1 + 1; L, n = L1, n1 end
        local v = L[n]
        if not v then
            v = sobra[#sobra]
            if v then sobra[#sobra] = nil else v = {} end
            L[n] = v
        end
        local c, t = p.col, p.tam
        v[1], v[2] = floor(p.x) + t * 0.5, floor(p.y) + t * 0.5
        v[3], v[4], v[5], v[6] = c[1], c[2], c[3], min(1, p.vida * 2)
    end
    for i = #L1, n1 + 1, -1 do sobra[#sobra + 1] = L1[i]; L1[i] = nil end
    for i = #L2, n2 + 1, -1 do sobra[#sobra + 1] = L2[i]; L2[i] = nil end
    love.graphics.setColor(1, 1, 1, 1)
    if n1 > 0 then love.graphics.setPointSize(RES); love.graphics.points(L1) end
    if n2 > 0 then love.graphics.setPointSize(2 * RES); love.graphics.points(L2) end
end
]]

-- MaximotOS: color oscurecido sin crear tablas nuevas en cada cuadro (antes color({c[1] * f, ...}))
function K.colorF(c, f, a) love.graphics.setColor(c[1] * f, c[2] * f, c[3] * f, a or 1) end

-- MaximotOS (Maximo dijo que se veia siempre igual): cada planeta tiene su propio fondo.
-- clima: lluvia, nieve, brasas, esporas, rayos o fantasmas. En modo infinito cambia cada nivel.
local function dibujarFondoPlaneta()
    local n, col, clima = temaFondo()
    if not n then return end
    local t = tiempo
    -- cielo teñido del color del planeta
    -- color({col[1] * 0.12, col[2] * 0.12, col[3] * 0.16})   -- antes: una tabla nueva en cada cuadro
    -- love.graphics.rectangle("fill", 0, 0, W, H)
    -- MaximotOS: el cielo ya se pinta al limpiar la pantalla en love.draw (una capa menos para la grafica)
    -- nubes de nebulosa que se mueven lento
    for k = 1, 5 do
        local x = (k * 61 + t * (3 + k)) % (W + 80) - 40
        local y = (k * 47 + t * 6) % (H + 80) - 40
        color(col, 0.05)
        love.graphics.circle("fill", x, y, 26 + k * 6)
        love.graphics.circle("fill", x + 14, y + 8, 18 + k * 4)
    end
    -- el planeta grande al fondo, bajando muy despacio
    local py = ((t * 2) % (H + 140)) - 70
    local px = 40 + (n * 53) % 120
    local r = 28 + (n % 3) * 6
    -- color({col[1] * 0.3, col[2] * 0.3, col[3] * 0.35}, 0.9)
    if K.TEX then
        K.TEX.planeta(n, col, r, px, py)   -- (texturas) el planeta pintado con pixeles (hecho una vez por planeta)
    else
    love.graphics.setColor(col[1] * 0.3, col[2] * 0.3, col[3] * 0.35, 0.9)
    love.graphics.circle("fill", px, py, r)
    -- color({col[1] * 0.45, col[2] * 0.45, col[3] * 0.5}, 0.9)
    love.graphics.setColor(col[1] * 0.45, col[2] * 0.45, col[3] * 0.5, 0.9)
    love.graphics.circle("fill", px - r * 0.15, py - r * 0.15, r * 0.8)
    color(C.blanco, 0.08)
    love.graphics.circle("fill", px - r * 0.35, py - r * 0.35, r * 0.3)
    end   -- (texturas) lo de arriba es el planeta de (antes): 3 circulos lisos
    if n % 2 == 0 then
        color(col, 0.25)
        love.graphics.ellipse("line", px, py, r + 14, 5)
    end
    if clima == "vacio" then
        -- agujero negro que gira
        for k = 5, 1, -1 do
            color(k % 2 == 0 and C.morado or C.gris, 0.12)
            love.graphics.circle("line", W / 2, 70, k * 9 + math.sin(t * 2 + k) * 2)
        end
        return
    end
    -- clima del planeta (sin guardar nada: la posicion sale del tiempo)
    -- MaximotOS: el color de la lluvia y la nieve se pone una sola vez (antes 36 veces por cuadro)
    if clima == "lluvia" then color(C.azul, 0.35) elseif clima == "nieve" then color(C.blanco, 0.45) end
    for k = 1, 36 do
        local bx, by = (k * 37) % W, (k * 53) % H
        if clima == "lluvia" then
            local x, y = (bx - t * 20) % W, (by + t * 160 + k * 7) % H
            -- color(C.azul, 0.35); love.graphics.rectangle("fill", x, y, 1, 4)
            love.graphics.rectangle("fill", x, y, 1, 4)
        elseif clima == "nieve" then
            local x, y = (bx + math.sin(t + k) * 6) % W, (by + t * 18) % H
            -- color(C.blanco, 0.45); love.graphics.rectangle("fill", x, y, 1, 1)
            love.graphics.rectangle("fill", x, y, 1, 1)
        elseif clima == "brasas" then
            local x, y = (bx + math.sin(t * 2 + k) * 4) % W, (by - t * 25) % H
            color((k % 2 == 0) and C.naranja or C.amarillo, 0.5); love.graphics.rectangle("fill", x, y, 1, 1)
        elseif clima == "esporas" then
            local x, y = (bx + math.sin(t * 0.7 + k) * 10) % W, (by + t * 8) % H
            color(col, 0.4); love.graphics.circle("fill", x, y, 1 + (k % 2))
        elseif clima == "fantasmas" and k <= 6 then
            local x, y = (bx + t * 10) % (W + 20) - 10, (by + math.sin(t + k) * 8) % H
            color(C.blanco, 0.07 + 0.05 * math.sin(t * 2 + k))
            love.graphics.circle("fill", x, y, 6); love.graphics.rectangle("fill", x - 6, y, 12, 7)
        elseif clima == "nebulosa" and k <= 12 then
            local x, y = (bx + t * 5) % W, (by + t * 12) % H
            color(ARCOIRIS[k % 6 + 1], 0.3); love.graphics.rectangle("fill", x, y, 1, 1)
        end
    end
    -- tormenta: un rayo de vez en cuando
    if clima == "rayos" and (t % 4) < 0.12 then
        color(C.blanco, 0.18); love.graphics.rectangle("fill", 0, 0, W, H)
        color(C.cian, 0.7)
        local x = (math.floor(t / 4) * 71) % W
        local y = 0
        for _ = 1, 6 do
            local nx, ny = x + rnd(-10, 10), y + 18
            love.graphics.line(x, y, nx, ny); x, y = nx, ny
        end
    end
    K.climaNuevo(clima, col, t)   -- MaximotOS (dic 2026): burbujas y neon del MUNDO 2
end

--[[ antes: estrellas grises iguales en todos los planetas
local function dibujarEstrellas()
    dibujarFondoPlaneta()
    for _, s in ipairs(estrellas) do
        color(s.capa == 3 and s.col or C.gris, 0.35 + s.capa * 0.2)
        love.graphics.rectangle("fill", math.floor(s.x), math.floor(s.y), 1, s.capa == 3 and 2 or 1)
    end
end
]]
-- MaximotOS: 3 capas de estrellas (parallax): la lejana con el color del planeta, la del medio blanca
-- y la cercana titila y deja una estelita cuando vuelas
local function dibujarEstrellas()
    dibujarFondoPlaneta()
    local _, colP = temaFondo()
    local lejos = colP or C.gris
    local estela = (estado == "jugando") and 3 or 2
    for _, s in ipairs(estrellas) do
        local x, y = math.floor(s.x), math.floor(s.y)
        if s.capa == 1 then
            color(lejos, 0.45)
            love.graphics.rectangle("fill", x, y, 1, 1)
        elseif s.capa == 2 then
            love.graphics.setColor(0.8, 0.82, 0.95, 0.6)
            love.graphics.rectangle("fill", x, y, 1, 1)
        else
            color(s.col, 0.55 + 0.35 * math.sin(tiempo * 5 + s.x))
            love.graphics.rectangle("fill", x, y - estela + 1, 1, estela)
            love.graphics.setColor(1, 1, 1, 0.9)
            love.graphics.rectangle("fill", x, y, 1, 1)
        end
    end
end

local function panel(x, y, w, h, borde)
    -- MaximotOS: sombrita abajo y brillo arriba (los paneles se ven con relieve)
    color(K.BORDE, 0.6)
    love.graphics.rectangle("fill", x + 1, y + h, w - 1, 1)
    color(C.panel, 0.92)
    love.graphics.rectangle("fill", x, y, w, h)
    love.graphics.setColor(1, 1, 1, 0.06)
    love.graphics.rectangle("fill", x + 1, y + 1, w - 2, math.floor(h / 2))
    color(borde or C.oscuro)
    love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end

-- guia de botones: cada boton como una teclita de color + lo que hace
local COL_BOTON = {A = C.verde, B = C.rojo, START = C.amarillo, ["L1/R1"] = C.azul, ["+"] = C.gris, Y = C.morado}
-- en PC se muestran las teclas; con mando (o en la consola) los botones
usaTeclado = (love.system.getOS() ~= "Linux")
K.TECLA = {A = "ESPACIO", B = "ESC", START = "ENTER", ["+"] = "WASD", X = "X", Y = "F", L1 = "Q", R1 = "E", ["L1/R1"] = "Q/E", ["L1 R1"] = "Q E"}

K.partesBot = {}   -- (3.0) se reusan (antes: tablas nuevas en cada cuadro de cada menu)
local function botones(lista, y)
    -- local partes, ancho = {}, 0   (antes)
    local partes, ancho = K.partesBot, 0
    for k, b in ipairs(lista) do
        local etiqueta = usaTeclado and K.TECLA[b[1]] or b[1]
        local wb, wt = textoAncho(etiqueta, 1) + 4, textoAncho(b[2], 1)
        -- partes[k] = {etiqueta, b[2], wb, wt, b[1]}   (antes)
        local pt = partes[k] or {}
        partes[k] = pt
        pt[1], pt[2], pt[3], pt[4], pt[5] = etiqueta, b[2], wb, wt, b[1]
        ancho = ancho + wb + 3 + wt + ((k > 1) and 9 or 0)
    end
    for k = #lista + 1, #partes do partes[k] = nil end
    local x = math.floor((W - ancho) / 2)
    for k, p in ipairs(partes) do
        if k > 1 then x = x + 9 end
        local cb = COL_BOTON[p[5]] or C.gris
        K.colorF(cb, 0.5); love.graphics.rectangle("fill", x, y, p[3], 8)   -- antes: color({cb[1] * 0.5, ...})
        color(cb); love.graphics.rectangle("fill", x, y - 1, p[3], 8)
        texto(p[1], x + 2, y + 1, 1, C.fondo)
        x = x + p[3] + 3
        texto(p[2], x, y + 1, 1, C.blanco)
        x = x + p[4]
    end
end

--[[ antes: HUD sin fondo, vidas como triangulos (maximo 6 visibles) y estados que tapaban las bombas
local function dibujarHUD()
    local _, _, multi = stats()
    texto(string.format("%07d", run.puntos), 2, 2, 1, C.blanco)
    if run.modo == "infinito" then
        local m = math.floor(run.t / 60)
        local s = math.floor(run.t % 60)
        -- textoCentro(string.format("%d:%02d  D%d", m, s, run.tier), 2, 1, C.gris)
        -- MaximotOS: ahora se ve la OLEADA (en rojo si es DIFICIL)
        textoCentro(string.format("%d:%02d OLEADA %d", m, s, run.tier), 2, 1, run.dificil and C.rojo or C.gris)
    else
        textoCentro("NIVEL " .. run.nivel, 2, 1, C.gris)
    end
    for i = 1, math.min(j.vidas, 6) do
        local x = W - 5 - (i - 1) * 6
        color(C.rojo)
        love.graphics.polygon("fill", x, 2, x - 2, 7, x + 2, 7)
    end
    -- segunda linea
    texto("NV" .. j.nivel, 2, 10, 1, C.verde)
    local x = 22
    if multi > 1 then texto("x" .. multi, x, 10, 1, C.rojo); x = x + 12 end
    if j.escudo > 0 then texto("ESC", x, 10, 1, C.cian); x = x + 14 end
    if j.rapido > 0 then texto("RAP", x, 10, 1, C.amarillo); x = x + 14 end
    if j.poder > 0 then texto("POD", x, 10, 1, C.rojo); x = x + 14 end
    -- MaximotOS: objetos de arma activos
    if j.fuego > 0 then texto("FUE", x, 10, 1, C.naranja); x = x + 14 end
    if j.hielo > 0 then texto("HIE", x, 10, 1, C.cian); x = x + 14 end
    if j.abanico > 0 then texto("ABA", x, 10, 1, C.rosa); x = x + 14 end
    if j.rayoPick > 0 then texto("RAY", x, 10, 1, C.azul); x = x + 14 end
    if j.misilPick > 0 and x < 140 then texto("MIS", x, 10, 1, C.rojo); x = x + 14 end
    for i = 1, math.min(j.bombas, 9) do
        color(C.naranja)
        love.graphics.circle("fill", W - 4 - (i - 1) * 5, 12, 2)
    end
    -- llaves
    if save.llaves > 0 then
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(SPR.llave, W - 20, 17)
        texto(save.llaves, W - 10, 17, 1, C.amarillo)
    end
    -- barra de experiencia
    color(C.oscuro)
    love.graphics.rectangle("fill", 0, H - 2, W, 2)
    color(C.verde)
    love.graphics.rectangle("fill", 0, H - 2, W * math.min(1, j.xp / j.xpSig), 2)
    -- vida del jefe
    if jefeActivo and not jefeActivo.entrando then
        color(C.oscuro)
        love.graphics.rectangle("fill", 40, 19, W - 80, 3)
        color(C.rojo)
        love.graphics.rectangle("fill", 40, 19, (W - 80) * math.max(0, jefeActivo.vida) / jefeActivo.vidaMax, 3)
    end
end
]]
-- ------------------------------------------------------------------ MaximotOS: dibujo de las FASES DEL REY
--[==[ antes (primera version): marcas I II III IV debajo de la barra; tapaban la corona del REY cuando
-- estaba en el centro de la pantalla
function K.dibujarFasesHUD(e)
    local n = #K.FASES_REY
    for k = 1, n do
        local s = K.ROMANOS[k]
        local cx = 40 + (W - 80) * (k - 0.5) / n
        local x = math.floor(cx - textoAncho(s, 1) / 2)
        local col, a = C.gris, 0.8
        if k < e.fase then col, a = C.oscuro, 1
        elseif k == e.fase then col, a = K.FASES_REY[k].col, (math.floor(tiempo * 4) % 2 == 0) and 1 or 0.7 end
        color(K.BORDE, 0.7); love.graphics.rectangle("fill", x - 2, 26, textoAncho(s, 1) + 4, 7)
        texto(s, x, 27, 1, col, a)
        if k < e.fase then color(C.rojo, 0.8); love.graphics.rectangle("fill", x - 1, 29, textoAncho(s, 1) + 2, 1) end
    end
end
]==]
-- marcas de FASE a la izquierda de la barra: 4 cuadritos (pasadas en gris oscuro, la actual con el color
-- de la fase y parpadeando, las que faltan solo con borde) y el numero romano de la fase actual
function K.dibujarFasesHUD(e)
    local n = #K.FASES_REY
    color(K.BORDE, 0.75); love.graphics.rectangle("fill", 1, 19, 38, 8)
    for k = 1, n do
        local x = 3 + (k - 1) * 5
        if k < e.fase then
            color(C.oscuro); love.graphics.rectangle("fill", x, 21, 4, 3)
        elseif k == e.fase then
            color(K.FASES_REY[k].col, (math.floor(tiempo * 4) % 2 == 0) and 1 or 0.6); love.graphics.rectangle("fill", x, 21, 4, 3)
        else
            color(C.gris, 0.9); love.graphics.rectangle("line", x + 0.5, 21.5, 3, 2)
        end
    end
    texto(K.ROMANOS[e.fase], 23, 20, 1, K.FASES_REY[e.fase].col)
end

-- tinte rojo de la FURIA y los avisos del RAYO y la EMBESTIDA
function K.dibujarReyFondo(e)
    if e.fase >= 4 then
        love.graphics.setColor(1, 0.1, 0.1, 0.07 + 0.05 * math.sin(tiempo * 5))
        love.graphics.rectangle("fill", 0, 0, W, H)
    end
    if e.trans then
        -- destello al romperse el caparazon
        love.graphics.setColor(1, 1, 1, 0.25 * math.max(0, e.trans - K.REY_TRANS + 0.6) / 0.6)
        love.graphics.rectangle("fill", 0, 0, W, H)
    end
    local oy = e.y + 6
    if e.lzT then
        local largo = 320
        if e.lzT < e.lzAviso then
            -- AVISO: zona que va a barrer (sombra roja) y sus 2 bordes parpadeando
            local parpadeo = (math.floor(tiempo * 12) % 2 == 0)
            love.graphics.setColor(1, 0.2, 0.2, 0.12)
            love.graphics.polygon("fill", e.x, oy, e.x + math.cos(e.lzA0) * largo, oy + math.sin(e.lzA0) * largo,
                e.x + math.cos(e.lzA1) * largo, oy + math.sin(e.lzA1) * largo)
            color(parpadeo and C.rojo or C.amarillo, 0.9)
            love.graphics.line(e.x, oy, e.x + math.cos(e.lzA0) * largo, oy + math.sin(e.lzA0) * largo)
            color(C.rojo, 0.5)
            love.graphics.line(e.x, oy, e.x + math.cos(e.lzA1) * largo, oy + math.sin(e.lzA1) * largo)
        elseif e.lzT < e.lzAviso + e.lzDur then
            -- RAYO: grueso, con borde y centro blanco
            love.graphics.push()
            love.graphics.translate(e.x, oy)
            love.graphics.rotate(e.lzA)
            color(C.rojo, 0.45); love.graphics.rectangle("fill", 0, -4, largo, 8)
            color((math.floor(tiempo * 30) % 2 == 0) and C.rosa or C.naranja); love.graphics.rectangle("fill", 0, -2.5, largo, 5)
            love.graphics.setColor(1, 1, 1, 1); love.graphics.rectangle("fill", 0, -1, largo, 2)
            love.graphics.pop()
            color(C.blanco, 0.8); love.graphics.circle("fill", e.x, oy, 5, 12)
        end
    end
    if e.cg and e.cg <= 2 then
        -- columna de aviso de la EMBESTIDA
        local x0 = math.floor(e.cgX - e.w / 2)
        love.graphics.setColor(1, 0.15, 0.15, (e.cg == 1) and (0.12 + 0.1 * math.sin(tiempo * 25)) or 0.2)
        love.graphics.rectangle("fill", x0, 0, e.w, H)
        color(C.rojo, 0.8)
        for yy = math.floor(e.y) + 10, H, 8 do
            love.graphics.rectangle("fill", x0, yy, 1, 4); love.graphics.rectangle("fill", x0 + e.w - 1, yy, 1, 4)
        end
        if e.cg == 1 then texto("!", e.cgX - textoAncho("!", 2) / 2, H - 40, 2, (math.floor(tiempo * 8) % 2 == 0) and C.rojo or C.amarillo) end
    end
end

-- el REY con las piezas de su fase: cuernos y aura (FASE FINAL), canones de lado (3 y 4), nucleo que brilla
function K.dibujarRey(e)
    local f = e.fase
    local spr = e.spr
    if e.trans and math.floor(tiempo * 12) % 2 == 0 then spr = SPR.reyFases[math.max(1, f - 1)] end
    local x, y = e.x, e.y
    if e.cg == 1 or e.trans then x = x + ((math.floor(tiempo * 30) % 2 == 0) and 1 or -1) end
    if f >= 4 then
        -- aura de fuego
        color(C.rojo, 0.22 + 0.1 * math.sin(tiempo * 8)); love.graphics.circle("fill", x, y, 21 + 2 * math.sin(tiempo * 6), 20)
        -- cuernos
        color(C.rojo)
        love.graphics.polygon("fill", x - 11, y - 7, x - 18, y - 17, x - 7, y - 8)
        love.graphics.polygon("fill", x + 11, y - 7, x + 18, y - 17, x + 7, y - 8)
        color(C.amarillo)
        love.graphics.polygon("fill", x - 16, y - 14, x - 18, y - 17, x - 14, y - 14)
        love.graphics.polygon("fill", x + 16, y - 14, x + 18, y - 17, x + 14, y - 14)
    end
    if f >= 3 then
        -- canones de los lados con luz que parpadea
        local cp = (f >= 4) and C.rojo or C.azul
        color(K.BORDE); love.graphics.rectangle("fill", x - 23, y - 4, 7, 9); love.graphics.rectangle("fill", x + 16, y - 4, 7, 9)
        K.colorF(cp, 0.7); love.graphics.rectangle("fill", x - 22, y - 3, 5, 7); love.graphics.rectangle("fill", x + 17, y - 3, 5, 7)
        color((f >= 4) and C.amarillo or C.cian, 0.6 + 0.4 * math.sin(tiempo * 10))
        love.graphics.rectangle("fill", x - 21, y + 1, 3, 2); love.graphics.rectangle("fill", x + 18, y + 1, 3, 2)
    end
    dibujarSprite(spr, x, y, (e.golpe > 0 and math.floor(tiempo * 20) % 2 == 0) or (e.trans and math.floor(tiempo * 10) % 2 == 0)
        or (e.cg == 1 and math.floor(tiempo * 16) % 2 == 0))
    if f == 2 and math.floor(tiempo * 6) % 4 == 0 then
        -- chispas en las grietas
        color(C.amarillo); love.graphics.rectangle("fill", math.floor(x) - 8, math.floor(y) - 4, 1, 1)
        love.graphics.rectangle("fill", math.floor(x) + 6, math.floor(y) - 2, 1, 1)
    end
    if f >= 3 then
        -- nucleo que brilla (mas grande en la FASE FINAL)
        local r = ((f >= 4) and 3 or 2) + 0.7 * math.sin(tiempo * 9)
        color((f >= 4) and C.amarillo or C.cian, 0.4); love.graphics.circle("fill", x, y - 1, r + 2, 12)
        love.graphics.setColor(1, 1, 1, 0.95); love.graphics.circle("fill", x, y - 1, r, 10)
    end
end

-- =====================================================================
-- MaximotOS (dic 2026, Maximo: "anadele muchisimo contenido"): MUNDO 2 - NEBULOSA OSCURA
--   planetas 16 a 20 (se abren al ganar el 15), enemigos SALTARIN, MINADOR, GUSANO, RAYADOR y SANADOR,
--   armas SIERRA, BUMERAN y LANZALLAMAS, objetos TORRETA (T) y ORBITAS (O),
--   y el jefe del planeta 20: la HIDRA DEL VACIO (3 cabezas que se caen al bajarle la vida).
-- =====================================================================
K.NIVELES_TOTAL = 20
K.NUEVOS_ENEMIGOS = {"saltarin", "minador", "gusano", "rayador", "sanador"}
-- enemigos nuevos de cada planeta del MUNDO 2 (probabilidad de cada uno al salir un enemigo)
K.MUNDO2_ENEMIGOS = {
    [16] = {{"gusano", 0.16}, {"saltarin", 0.06}},
    [17] = {{"rayador", 0.14}, {"gusano", 0.06}, {"saltarin", 0.06}},
    [18] = {{"minador", 0.12}, {"sanador", 0.08}, {"rayador", 0.05}},
    [19] = {{"saltarin", 0.15}, {"sanador", 0.06}, {"minador", 0.06}},
    [20] = {{"gusano", 0.06}, {"saltarin", 0.06}, {"rayador", 0.06}, {"minador", 0.06}, {"sanador", 0.05}},
}
-- arma que regala cada planeta la primera vez que lo ganas
K.PREMIO_MUNDO2 = {[16] = "sierra", [18] = "bumeran", [20] = "llamas"}
K.CAD_CANON = {sierra = 1.6, bumeran = 1.7, llamas = 0.5}
K.SIN_LIMITE = {kamikaze = true, ovni = true, minador = true}
K.COL_HIDRA = {C.morado, C.rosa, C.blanco}
K.COL_SALTO = {C.rosa, C.morado, C.blanco}
K.COL_CURA = {C.verde, C.blanco}

function K.esMundo2(n) return (tonumber(n) or 0) > NIVELES_MAX end
function K.nombrePlaneta(n) local p = PLANETAS[n]; return p and p.nombre or "" end
function K.estadoMundo2(i)
    if (tonumber(save.nivelMax2) or 0) > i or (i == K.NIVELES_TOTAL and save.ganoMundo2) then return "COMPLETADO" end
    return (i == K.NIVELES_TOTAL) and "JEFE: HIDRA DEL VACIO" or "JEFE AL FINAL"
end

-- ------------------------------------------------------------------ sprites nuevos
function K.cargarNuevo()
    SPR.saltarin = crearSprite({"....m....", "...mMm...", "..mpwpm..", ".mPpwpPm.", "mMppppPMm", ".mPpMpPm.", "..m...m..", ".m.....m."})
    SPR.minador = crearSprite({"...vvvvv...", ".vVwvVvwVv.", "vvVvvVvvVvv", "VgGgGgGgGgV", ".r.r.r.r.r."})
    SPR.gusano = crearSprite({"..ooo..", ".oyoyo.", "owrorwo", "ooooooo", "OoOoOoO", ".OrrrO.", "..O.O.."})
    SPR.gusanoC = crearSprite({".oOOo.", "oOyyOo", "OyOOyO", "OyOOyO", "oOyyOo", ".oOOo."})
    SPR.rayador = crearSprite({"a.......a", "aA.aaa.Aa", ".aAawaAa.", "..aAwAa..", "..aaraa..", "...rwr...", "....r...."})
    SPR.sanador = crearSprite({"...vvv...", "..vVwVv..", ".vVvwvVv.", "vvwwwwwvv", "vVvvwvvVv", ".vVvwvVv.", "..vVvVv..", "...vvv..."})
    SPR.hidra = crearSprite({
        "...GGG.........GGG...",
        "..GmmmG.......GmmmG..",
        ".GmMmmmGGGGGGGmmmMmG.",
        "GmMmmmmmmmmmmmmmmmMmG",
        "GmmmMmmmwwwwwmmmMmmmG",
        "GmmmmMmmwrrrwmmMmmmmG",
        ".GmmmmmmwwwwwmmmmmmG.",
        "..GGmmmmmmmmmmmmmGG..",
        "....G.G.G...G.G.G....",
    })
    SPR.hidraCabeza = crearSprite({".mmmmm.", "mMwmwMm", "mmrmrmm", "mMmmmMm", ".mwmwm.", "..mmm.."})
    ICONO.canon.sierra = crearSprite({"...w...", ".w.g.w.", "..ggg..", "wggwggw", "..ggg..", ".w.g.w.", "...w..."})
    ICONO.canon.bumeran = crearSprite({"y.....y", "yY...Yy", ".yY.Yy.", "..yYy..", "...y...", "..ggg..", ".ggggg."})
    ICONO.canon.llamas = crearSprite({"...r...", "..ror..", ".royor.", ".oyyyo.", "..waw..", ".wwaww.", ".g...g."})
end

-- ------------------------------------------------------------------ que enemigo sale
function K.tipoNuevo()
    if not run then return nil end
    local lista
    if run.modo == "niveles" and K.esMundo2(run.nivel) then
        lista = K.MUNDO2_ENEMIGOS[math.min(K.NIVELES_TOTAL, run.nivel)]
    elseif run.modo == "infinito" and (run.tier or 1) >= 5 then
        if rnd() < 0.12 then
            local t = K.NUEVOS_ENEMIGOS[rnd(#K.NUEVOS_ENEMIGOS)]
            if t == "gusano" and #enemigos > 24 then return nil end
            return t
        end
        return nil
    end
    if not lista then return nil end
    local r, acc = rnd(), 0
    for _, p in ipairs(lista) do
        acc = acc + p[2]
        if r < acc then
            if p[1] == "gusano" and #enemigos > 24 then return nil end   -- el gusano son 5 enemigos
            return p[1]
        end
    end
    return nil
end

-- ------------------------------------------------------------------ al crear un enemigo
K.CREAR = {}
function K.alCrear(e)
    e.vidaIni = e.vida   -- para que el SANADOR sepa cuanto curar
    local f = K.CREAR[e.tipo]
    if f then f(e) end
end
function K.CREAR.gusano(e)
    e.cx = 55 + rnd() * (W - 110); e.x, e.y, e.t = e.cx, -10, 0
    e.recarga = 2 + rnd()
    for k = 1, 4 do
        K.crearEnemigo("gusanoC")
        local s = enemigos[#enemigos]
        s.cx, s.x, s.y, s.t = e.cx, e.cx, -10, -k * 0.2
    end
end
function K.CREAR.minador(e)
    local izq = rnd() < 0.5
    e.x, e.y = izq and -6 or W + 6, 24 + rnd() * 45
    e.vx = (izq and 1 or -1) * e.vel
    e.recarga = 0.5
end
function K.CREAR.saltarin(e) e.salto = 1.2 + rnd() end
function K.CREAR.rayador(e) e.rz, e.rt, e.rx = 0, 1.5, e.x end
function K.CREAR.sanador(e) e.cura = 2.5 end

-- ------------------------------------------------------------------ como se mueven
K.MOV = {}
-- SALTARIN: se teletransporta (lejos de ti) y al aparecer tira 3 balas
function K.MOV.saltarin(e, dtm, dif)
    if e.t > 13 then e.y = e.y + e.vel * 3 * dtm; return end   -- se cansa y se va
    if e.y < 20 then e.y = e.y + e.vel * 2 * dtm end
    e.x = e.x + math.sin(e.t * 2 + e.fase) * 15 * dtm
    e.salto = e.salto - dtm
    if e.salto <= 0 then
        explotar(e.x, e.y, 6, K.COL_SALTO)
        local nx, ny = e.x, e.y
        for _ = 1, 6 do
            nx, ny = 15 + rnd() * (W - 30), 24 + rnd() * 70
            if (nx - j.x) ^ 2 + (ny - j.y) ^ 2 > 3600 then break end
        end
        e.x, e.y = nx, ny
        e.salto = math.max(1.1, 2 - dif * 0.04)
        e.tiro = 0.35
        explotar(e.x, e.y, 6, K.COL_SALTO)
    end
    if e.tiro then
        e.tiro = e.tiro - dtm
        if e.tiro <= 0 then
            e.tiro = nil
            local a = anguloAlJugador(e)
            for k = -1, 1 do dispararEnemigo(e, a + k * 0.18, 55 + dif * 2) end
        end
    end
end
-- MINADOR: cruza la pantalla de lado soltando minas que bajan despacio
function K.MOV.minador(e, dtm, dif)
    e.x = e.x + e.vx * dtm
    e.y = e.y + math.sin(e.t * 3) * 6 * dtm
    e.recarga = e.recarga - dtm
    if e.recarga <= 0 and e.x > 8 and e.x < W - 8 then
        e.recarga = math.max(0.45, 0.9 - dif * 0.02)
        local b = K.balaEnemiga(e.x, e.y + 4, 0, 16)
        if b then b.mina = true; b.w, b.h = 5, 5 end
    end
end
-- GUSANO: cabeza y 4 partes de cola que serpentean por el mismo camino
function K.MOV.gusano(e, dtm, dif)
    local t = e.t
    if t < 0 then e.x, e.y = e.cx, -10; return end
    e.x = e.cx + math.sin(t * 2.2) * 50
    e.y = -8 + e.vel * t
    if e.tipo == "gusano" then
        e.recarga = e.recarga - dtm
        if e.recarga <= 0 and e.y > 5 then
            e.recarga = math.max(1.4, 2.6 - dif * 0.06)
            dispararEnemigo(e, anguloAlJugador(e), 60 + dif * 2)
        end
    end
end
K.MOV.gusanoC = K.MOV.gusano
-- RAYADOR: se para, avisa con una linea roja y tira un rayo hacia abajo (muevete de lado!)
function K.MOV.rayador(e, dtm, dif)
    if e.t > 15 then e.y = e.y + e.vel * 2 * dtm; e.rz = 0; return end
    if e.y < e.paradaY then e.y = e.y + e.vel * dtm; return end
    e.rt = e.rt - dtm
    if e.rz == 0 then
        e.x = e.x + math.sin(e.t + e.fase) * 30 * dtm
        if e.rt <= 0 then e.rz, e.rt, e.rx = 1, 1.0, e.x end
    elseif e.rz == 1 then
        if e.rt <= 0 then e.rz, e.rt = 2, 0.6; sonar(SFX.laser) end
    else
        if math.abs(j.x - e.rx) < 4 and j.y > e.y then K.perderVida() end
        if e.rt <= 0 then e.rz, e.rt = 0, math.max(1.2, 2.4 - dif * 0.06) end
    end
end
-- SANADOR: cada 3 seg cura a los enemigos que tiene cerca (matalo primero!)
function K.MOV.sanador(e, dtm, dif)
    if e.t > 16 then e.y = e.y + e.vel * 2.5 * dtm
    elseif e.y < e.paradaY then e.y = e.y + e.vel * 1.5 * dtm
    else e.x = e.x + math.sin(e.t * 0.7 + e.fase) * 25 * dtm end
    e.cura = e.cura - dtm
    if e.cura <= 0 and e.y > 5 then
        e.cura = math.max(2, 3 - dif * 0.03)
        local curo = false
        for _, o in ipairs(enemigos) do
            if o ~= e and not o.muerto and o ~= jefeActivo and o.vidaIni and o.vida < o.vidaIni
               and (o.x - e.x) ^ 2 + (o.y - e.y) ^ 2 < 2025 then
                o.vida = math.min(o.vidaIni, o.vida + o.vidaIni * 0.4)
                curo = true
            end
        end
        K.onda(e.x, e.y, 45, C.verde, 0.45)
        if curo then explotar(e.x, e.y, 5, K.COL_CURA) end
    end
end

-- ------------------------------------------------------------------ como se dibujan
K.DIBUJO = {}
function K.destelloE(e) return e.golpe > 0 and math.floor(tiempo * 20) % 2 == 0 end
function K.DIBUJO.saltarin(e)
    if e.salto < 0.35 and math.floor(tiempo * 20) % 2 == 0 then return end   -- parpadea antes de saltar
    dibujarSprite(e.spr, e.x, e.y, K.destelloE(e))
end
function K.DIBUJO.rayador(e)
    if e.rz == 1 then
        -- aviso: linea que parpadea donde va a caer el rayo
        color((math.floor(tiempo * 12) % 2 == 0) and C.rojo or C.amarillo, 0.75)
        love.graphics.rectangle("fill", math.floor(e.rx), e.y + 4, 1, H)
        love.graphics.setColor(1, 0.2, 0.2, 0.12)
        love.graphics.rectangle("fill", math.floor(e.rx) - 3, e.y + 4, 7, H)
    elseif e.rz == 2 then
        local x = math.floor(e.rx)
        color(C.rojo, 0.45); love.graphics.rectangle("fill", x - 3, e.y + 3, 7, H)
        color((math.floor(tiempo * 30) % 2 == 0) and C.rosa or C.naranja); love.graphics.rectangle("fill", x - 2, e.y + 3, 5, H)
        love.graphics.setColor(1, 1, 1, 1); love.graphics.rectangle("fill", x, e.y + 3, 1, H)
    end
    dibujarSprite(e.spr, e.x, e.y, K.destelloE(e))
end
function K.DIBUJO.sanador(e)
    color(C.verde, 0.15 + 0.1 * math.sin(tiempo * 4)); love.graphics.circle("fill", e.x, e.y, 9, 14)
    dibujarSprite(e.spr, e.x, e.y, K.destelloE(e))
    if e.cura < 0.6 then   -- avisa que va a curar
        color(C.verde, 0.8); love.graphics.circle("line", e.x, e.y, 6 + (0.6 - e.cura) * 20, 16)
    end
end
function K.dibujarMina(b)
    local x, y = math.floor(b.x), math.floor(b.y)
    color(K.BORDE); love.graphics.rectangle("fill", x - 2, y - 3, 5, 7); love.graphics.rectangle("fill", x - 3, y - 2, 7, 5)
    color(C.rojo); love.graphics.rectangle("fill", x - 1, y - 2, 3, 5); love.graphics.rectangle("fill", x - 2, y - 1, 5, 3)
    color((math.floor(tiempo * 6) % 2 == 0) and C.amarillo or C.blanco); love.graphics.rectangle("fill", x, y, 1, 1)
end

-- ------------------------------------------------------------------ armas nuevas
K.DISPARO = {}
function K.limpiarBalaNueva(b) b.homing, b.tele, b.misil = nil, nil, nil end
-- SIERRA: discos lentos que rebotan en las paredes y atraviesan
function K.DISPARO.sierra(dano, multi, e)
    local n = math.max(1, math.floor((multi + 1) / 2)) + (j.armaUnica and 2 or 0) + ((e >= 1) and 1 or 0)
    for i = 1, n do
        local a = -math.pi / 2 + (i - (n + 1) / 2) * 0.3
        local b = nuevaBala(j.x, j.y - 5, math.cos(a) * 140, math.sin(a) * 140, dano * 1.4)
        K.limpiarBalaNueva(b)
        b.disco = true; b.rebota = math.max(b.rebota or 0, 3); b.perfora = b.perfora + 2
        b.w = math.max(b.w, (e >= 1) and 7 or 5); b.h = b.w
        b.col = (e >= 2) and C.naranja or ((e >= 1) and C.cian or C.blanco)
        if e >= 2 then b.explosiva = true; b.radio = 16 end
    end
end
-- BUMERAN: sube, se frena y regresa a tu nave (pega a la ida y a la vuelta)
function K.DISPARO.bumeran(dano, multi, e)
    local n = math.max(1, math.floor((multi + 1) / 2)) + (j.armaUnica and 2 or 0) + ((e >= 2) and 1 or 0)
    for i = 1, n do
        local off = i - (n + 1) / 2
        local b = nuevaBala(j.x + off * 6, j.y - 5, off * 40, -260, dano * ((e >= 1) and 1.3 or 1))
        K.limpiarBalaNueva(b)
        b.bum = true; b.perfora = 99; b.w = math.max(b.w, 5); b.h = math.max(b.h, 5)
        b.col = (e >= 2) and C.cian or C.amarillo
        if e >= 2 then b.helada = true end
    end
end
-- LANZALLAMAS: muchas llamitas cortas (no llegan lejos, pero pegan fuerte)
function K.DISPARO.llamas(dano, multi, e)
    local n = 2 + math.floor(multi / 2)
    local vida = j.armaUnica and 0.5 or 0.34
    for i = 1, n do
        local a = -math.pi / 2 + (rnd() - 0.5) * 0.55
        local v = 140 + rnd() * 40
        local b = nuevaBala(j.x + rnd(-2, 2), j.y - 6, math.cos(a) * v, math.sin(a) * v, dano * 0.5 * ((e >= 1) and 1.25 or 1))
        K.limpiarBalaNueva(b)
        b.llama = true; b.vidaB = vida; b.edad = 0; b.perfora = b.perfora + 1
        b.w = math.max(b.w, 4); b.h = math.max(b.h, 4)
        b.azul = e >= 1
        if e >= 2 and i == 1 then b.explosiva = true; b.radio = 14 end
    end
end
function K.moverExtra(b, dt)
    if b.vidaB then
        b.vidaB = b.vidaB - dt
        b.edad = (b.edad or 0) + dt
        b.vx = b.vx * (1 - 2 * dt); b.vy = b.vy * (1 - 2 * dt)
        if b.vidaB <= 0 then b.muerto = true end
    end
    if b.bum then
        if not b.volver then
            b.vy = b.vy + 360 * dt
            b.vx = b.vx * (1 - 1.5 * dt)
            if b.vy >= 0 then b.volver = true; b.golpeados = nil end   -- de vuelta puede pegar otra vez
        else
            local dx, dy = j.x - b.x, j.y - b.y
            local d = math.sqrt(dx * dx + dy * dy)
            if d < 6 then b.muerto = true; return end
            b.vx, b.vy = dx / d * 220, dy / d * 220
        end
    end
end
function K.dibujarBalaNueva(b)
    if b.disco then
        local r = b.w / 2
        color(b.col or C.blanco, 0.35); love.graphics.circle("fill", b.x, b.y, r + 1, 10)
        color(b.col or C.blanco); love.graphics.circle("fill", b.x, b.y, r, 10)
        color(K.BORDE); love.graphics.circle("fill", b.x, b.y, math.max(1, r * 0.4), 8)
        color(C.gris)
        local a0 = tiempo * 20
        for k = 0, 3 do
            local a = a0 + k * math.pi / 2
            love.graphics.rectangle("fill", math.floor(b.x + math.cos(a) * r), math.floor(b.y + math.sin(a) * r), 1, 1)
        end
    elseif b.llama then
        local p = math.min(1, (b.edad or 0) / 0.4)
        local c
        if b.azul then c = (p < 0.35) and C.blanco or ((p < 0.7) and C.cian or C.azul)
        else c = (p < 0.35) and C.amarillo or ((p < 0.7) and C.naranja or C.rojo) end
        color(c, 1 - p * 0.6)
        love.graphics.circle("fill", b.x, b.y, 1.5 + p * 3, 8)
    else
        -- bumeran que gira
        love.graphics.push()
        love.graphics.translate(b.x, b.y)
        love.graphics.rotate(tiempo * 18)
        color(K.BORDE); love.graphics.polygon("fill", -4, -3, 0, 2, 4, -3, 4, 0, 0, 4, -4, 0)
        color(b.col or C.amarillo); love.graphics.polygon("fill", -3, -2, 0, 2, 3, -2, 3, 0, 0, 3, -3, 0)
        love.graphics.pop()
    end
end

-- ------------------------------------------------------------------ objetos TORRETA y ORBITAS
function K.posTorreta() return j.x - 13 + math.sin(tiempo * 2) * 2, j.y - 10 + math.cos(tiempo * 3) * 2 end
function K.posOrbita(k)
    local a = tiempo * 4 + (k - 1) * 2 * math.pi / 3
    return j.x + math.cos(a) * 17, j.y + math.sin(a) * 17
end
function K.actualizarExtras(dt, dano)
    if (j.torreta or 0) > 0 then
        j.torreta = math.max(0, j.torreta - dt)
        j.timerTorreta = (j.timerTorreta or 0) - dt
        if j.timerTorreta <= 0 then
            local tx, ty = K.posTorreta()
            local e = K.cercano(tx, ty, nil, 150)
            if e then
                j.timerTorreta = 0.22
                local a = math.atan2(e.y - ty, e.x - tx)
                local b = nuevaBala(tx, ty, math.cos(a) * 230, math.sin(a) * 230, dano * 0.6)
                K.limpiarBalaNueva(b)
                b.col = C.verde
            end
        end
    end
    if (j.orbitas or 0) > 0 then j.orbitas = math.max(0, j.orbitas - dt) end
end
function K.dibujarExtrasJugador()
    local t = j.torreta or 0
    if t > 0 and (t > 2 or math.floor(tiempo * 8) % 2 == 0) then
        local tx, ty = K.posTorreta()
        tx, ty = math.floor(tx), math.floor(ty)
        color(K.BORDE); love.graphics.rectangle("fill", tx - 4, ty - 2, 9, 6)
        color(C.verde); love.graphics.rectangle("fill", tx - 3, ty - 1, 7, 4)
        color(C.blanco); love.graphics.rectangle("fill", tx, ty - 4, 1, 3)
        color((math.floor(tiempo * 6) % 2 == 0) and C.amarillo or C.rojo); love.graphics.rectangle("fill", tx - 2, ty, 1, 1)
    end
    local o = j.orbitas or 0
    if o > 0 and (o > 2 or math.floor(tiempo * 8) % 2 == 0) then
        for k = 1, 3 do
            local ox, oy = K.posOrbita(k)
            color(C.morado, 0.45); love.graphics.circle("fill", ox, oy, 4, 10)
            color(C.rosa); love.graphics.circle("fill", ox, oy, 2.5, 8)
            love.graphics.setColor(1, 1, 1, 1); love.graphics.rectangle("fill", math.floor(ox), math.floor(oy) - 1, 1, 1)
        end
    end
end

-- ------------------------------------------------------------------ JEFE: HIDRA DEL VACIO (planeta 20)
-- 3 cabezas: al bajar a 66% y 33% de vida se cae una cabeza, se enoja y ataca mas rapido.
-- Ataques: MORDIDA (cada cabeza tira 3 balas), COLUMNAS (rayos del vacio que avisan antes),
-- MINAS (fila de minas con un hueco) y SALTO (desaparece, aparece del otro lado y tira un anillo).
K.HIDRA_ATQ = {"mordida", "columnas", "minas", "salto", "mordida", "columnas"}
K.CAB_X, K.CAB_Y = {-13, 0, 13}, {9, 13, 9}
function K.hidraPoner(e)
    e.hidra = true
    e.spr, e.w, e.h = SPR.hidra, 25, 22
    e.vida = math.floor(e.vida * 3.5); e.vidaMax = e.vida
    e.puntos = 80000
    e.cabezas, e.ai, e.at, e.recarga, e.mt = 3, 1, 0, 1.2, 0
    e.colX, e.nCol, e.colN = {0, 0, 0, 0}, 2, 0
    aviso("HIDRA DEL VACIO", "JEFE DEL MUNDO 2 - 3 CABEZAS", 3)
end
function K.cabezaViva(e, k)
    return k == 2 or (k == 1 and e.cabezas >= 2) or (k == 3 and e.cabezas >= 3)
end
function K.posCabeza(e, k)
    return e.x + K.CAB_X[k] + math.sin(tiempo * 2 + k) * 2, e.y + K.CAB_Y[k] + math.cos(tiempo * 2.6 + k) * 1.5
end
function K.hidraSig(e)
    e.ai = e.ai % #K.HIDRA_ATQ + 1
    e.at, e.colT, e.sal, e.cria, e.colN = 0, nil, nil, nil, 0
    e.recarga = 0.5
end
function K.hidraDisparo(e, nombre)
    local vf = e.velF or 1
    if nombre == "mordida" then
        for k = 1, 3 do
            if K.cabezaViva(e, k) then
                local hx, hy = K.posCabeza(e, k)
                local a = math.atan2(j.y - hy, j.x - hx)
                local v = 62 * vf
                for s = -1, 1 do K.balaEnemiga(hx, hy + 3, math.cos(a + s * 0.22) * v, math.sin(a + s * 0.22) * v) end
            end
        end
        return 1.0
    elseif nombre == "minas" then
        local hueco = rnd(0, 6)
        for k = 0, 6 do
            if k ~= hueco then
                local b = K.balaEnemiga(14 + k * 28, e.y + 8, 0, 24 * vf)
                if b then b.mina = true; b.w, b.h = 5, 5 end
            end
        end
        -- con menos cabezas llama a un gusano (una vez por ataque)
        if e.cabezas <= 2 and #enemigos < 14 and not e.cria then e.cria = true; K.crearEnemigo("gusano") end
        return 1.3
    end
    return 1
end
function K.hidraColumnas(e, dtm)
    if not e.colT then
        e.colT = 0
        e.nCol = 2 + (3 - e.cabezas)   -- 2, 3 o 4 columnas
        e.colX[1] = math.max(8, math.min(W - 8, j.x))   -- una siempre donde estas
        for k = 2, e.nCol do
            local x = 10 + rnd() * (W - 20)
            for _ = 1, 8 do
                local ok = true
                for m = 1, k - 1 do if math.abs(x - e.colX[m]) < 24 then ok = false end end
                if ok then break end
                x = 10 + rnd() * (W - 20)
            end
            e.colX[k] = x
        end
        sonar(SFX.laser)
    end
    e.colT = e.colT + dtm
    if e.colT >= 1.1 and e.colT < 1.7 then
        for k = 1, e.nCol do if math.abs(j.x - e.colX[k]) < 5 then K.perderVida() end end
    end
    if e.colT >= 2.0 then
        e.colN = (e.colN or 0) + 1
        e.colT = nil
        if e.colN >= 2 then K.hidraSig(e) end
    end
end
function K.hidraSalto(e, dtm)
    if not e.sal then e.sal, e.salT = 1, 0 end
    e.salT = e.salT + dtm
    if e.sal == 1 and e.salT >= 0.5 then
        e.sal, e.salT = 2, 0
        explotar(e.x, e.y, 16, K.COL_HIDRA)
        e.x = (e.x < W / 2) and (W - 45) or 45
        explotar(e.x, e.y, 16, K.COL_HIDRA)
    elseif e.sal == 2 and e.salT >= 0.4 then
        local cant = 12 + 2 * (3 - e.cabezas)
        for k = 0, cant - 1 do dispararEnemigo(e, k * 2 * math.pi / cant + tiempo, 48) end
        e.sal, e.salT = 3, 0
    elseif e.sal == 3 and e.salT >= 0.8 then
        K.hidraSig(e)
    end
end
function K.hidraActualizar(e, dt, dtm)
    -- se le caen las cabezas al bajarle la vida
    local deben = (e.vida > e.vidaMax * 0.66) and 3 or ((e.vida > e.vidaMax * 0.33) and 2 or 1)
    while e.cabezas > deben do
        local k = (e.cabezas == 3) and 3 or 1
        local hx, hy = K.posCabeza(e, k)
        e.cabezas = e.cabezas - 1
        explotar(hx, hy, 30, K.COL_HIDRA)
        K.onda(hx, hy, 30, C.morado, 0.5)
        temblor = 0.6
        sonar(SFX.jefe)
        K.borrarBalasE()
        run.puntos = run.puntos + 5000
        if e.cabezas == 2 then aviso("CORTASTE UNA CABEZA!", "LA HIDRA SE ENOJA", 2.2)
        else aviso("QUEDA UNA CABEZA!", "FURIA DEL VACIO", 2.2) end
        e.velF = (e.cabezas == 2) and 1.15 or 1.3
    end
    local ritmo = (e.cabezas == 3) and 1 or ((e.cabezas == 2) and 1.3 or 1.6)
    local nombre = K.HIDRA_ATQ[e.ai]
    e.at = e.at + dtm
    if nombre == "salto" then K.hidraSalto(e, dtm * ritmo); return end
    e.mt = e.mt + dtm
    local objX = W / 2 + math.sin(e.mt * 0.7) * 60
    e.x = e.x + (objX - e.x) * math.min(1, 3 * dt)
    e.y = e.y + (34 - e.y) * math.min(1, 3 * dt)
    if nombre == "columnas" then K.hidraColumnas(e, dtm * ritmo); return end
    e.recarga = e.recarga - dtm * ritmo
    if e.recarga <= 0 then e.recarga = K.hidraDisparo(e, nombre) end
    if e.at >= 3.6 then K.hidraSig(e) end
end
function K.dibujarImg(img, x, y, a, flash)
    local px, py = math.floor(x - img:getWidth() / 2), math.floor(y - img:getHeight() / 2)
    love.graphics.setColor(1, 1, 1, a); love.graphics.draw(img, px, py)
    if flash and K.BLANCO[img] then love.graphics.setColor(1, 1, 1, 0.85 * a); love.graphics.draw(K.BLANCO[img], px, py) end
end
function K.dibujarHidra(e)
    local a = 1
    if e.sal == 1 then a = math.max(0.2, 1 - e.salT / 0.5)
    elseif e.sal == 2 then a = math.min(1, 0.2 + e.salT / 0.5) end
    local flash = K.destelloE(e)
    -- cuellos
    love.graphics.setLineWidth(2)
    for k = 1, 3 do
        if K.cabezaViva(e, k) then
            local hx, hy = K.posCabeza(e, k)
            color(C.morado, a); love.graphics.line(e.x + K.CAB_X[k] * 0.6, e.y + 2, hx, hy)
        end
    end
    love.graphics.setLineWidth(1)
    K.dibujarImg(SPR.hidra, e.x, e.y, a, flash)
    for k = 1, 3 do
        if K.cabezaViva(e, k) then
            local hx, hy = K.posCabeza(e, k)
            K.dibujarImg(SPR.hidraCabeza, hx, hy, a, flash)
            if e.cabezas < 3 then   -- enojada: ojos que brillan
                color(C.amarillo, a * (0.5 + 0.5 * math.sin(tiempo * 10)))
                love.graphics.rectangle("fill", math.floor(hx) - 2, math.floor(hy) - 1, 1, 1)
                love.graphics.rectangle("fill", math.floor(hx) + 2, math.floor(hy) - 1, 1, 1)
            end
        else
            -- donde estaba la cabeza queda un munon con chispas
            local sx, sy = e.x + K.CAB_X[k] * 0.6, e.y + 5
            color(K.BORDE, a); love.graphics.circle("fill", sx, sy, 2.5, 8)
            if math.floor(tiempo * 8 + k) % 3 == 0 then color(C.rosa, a); love.graphics.rectangle("fill", math.floor(sx), math.floor(sy) + 2, 1, 1) end
        end
    end
end
function K.dibujarHidraFondo(e)
    if e.cabezas == 1 then
        love.graphics.setColor(0.5, 0.1, 0.8, 0.06 + 0.04 * math.sin(tiempo * 4))
        love.graphics.rectangle("fill", 0, 0, W, H)
    end
    if not e.colT then return end
    for k = 1, e.nCol do
        local x = math.floor(e.colX[k])
        if e.colT < 1.1 then
            -- aviso: franja morada y bordes que parpadean
            love.graphics.setColor(0.7, 0.2, 1, 0.12 + 0.08 * math.sin(tiempo * 25))
            love.graphics.rectangle("fill", x - 4, 0, 9, H)
            color((math.floor(tiempo * 12) % 2 == 0) and C.rosa or C.morado, 0.85)
            for yy = 30, H, 10 do
                love.graphics.rectangle("fill", x - 4, yy, 1, 5); love.graphics.rectangle("fill", x + 4, yy, 1, 5)
            end
        elseif e.colT < 1.7 then
            color(C.morado, 0.5); love.graphics.rectangle("fill", x - 4, 0, 9, H)
            color((math.floor(tiempo * 30) % 2 == 0) and C.rosa or C.blanco); love.graphics.rectangle("fill", x - 2, 0, 5, H)
            love.graphics.setColor(1, 1, 1, 1); love.graphics.rectangle("fill", x, 0, 1, H)
        end
    end
end
-- marcas en la barra de vida del jefe: ahi se cae cada cabeza (blancas = cabeza puesta, oscuras = ya cayo)
function K.dibujarHidraHUD(e)
    for k = 1, 2 do
        local x = math.floor(40 + (W - 80) * (k == 1 and 0.33 or 0.66))
        local puesta = (k == 1 and e.cabezas >= 2) or (k == 2 and e.cabezas >= 3)
        color(K.BORDE); love.graphics.rectangle("fill", x - 1, 19, 3, 7)
        color(puesta and C.blanco or C.morado); love.graphics.rectangle("fill", x, 20, 1, 5)
    end
end

-- ------------------------------------------------------------------ premios y final del MUNDO 2
function K.premioPlaneta(n)
    local id = K.PREMIO_MUNDO2[n]
    if not id or not save then return end
    if type(save.premiosMundo2) ~= "table" then save.premiosMundo2 = {} end
    if save.premiosMundo2[n] then return end
    save.premiosMundo2[n] = true
    local txt
    if not save.tiene.canon[id] then
        save.tiene.canon[id] = true
        save.rareza.canon[id] = math.max(2, math.floor(tonumber(save.rareza.canon[id]) or 1))   -- llega en rareza B
        txt = "ARMA NUEVA: " .. CANONES[id].nombre .. "!"
        aviso(txt, "EQUIPALA EN EL MENU EQUIPO", 3)
    else
        save.llaves = save.llaves + 2
        txt = "PREMIO: +2 LLAVES"
        aviso("PREMIO DEL PLANETA " .. n, "+2 LLAVES", 2.5)
    end
    guardar()
    return txt
end
function K.ganarMundo2()
    save.nivelMax2 = K.NIVELES_TOTAL
    run.ganoMundo2 = true
    local txt = K.premioPlaneta(K.NIVELES_TOTAL)
    if not save.ganoMundo2 then
        save.ganoMundo2 = true
        save.llaves = save.llaves + 5
        txt = (txt and (txt .. " +5 LLAVES")) or "+5 LLAVES"
    end
    run.premioMundo2 = txt
    run.aviso = nil
    terminarPartida()
    estado = "victoria"
end

-- ------------------------------------------------------------------ fondos y menus del MUNDO 2
function K.climaNuevo(clima, col, t)
    if clima == "burbujas" then
        color(C.cian, 0.35)
        for k = 1, 14 do
            local x = (k * 41 + math.sin(t + k) * 6) % W
            local y = H - ((k * 29 + t * (10 + (k % 4) * 4)) % (H + 10))
            love.graphics.circle("line", x, y, 1 + k % 3, 8)
        end
    elseif clima == "neon" then
        for k = 0, 5 do
            color((k % 2 == 0) and C.rosa or C.cian, 0.12)
            love.graphics.rectangle("fill", 0, math.floor((k * 40 + t * 30) % H), W, 1)
        end
        color(C.rosa, 0.07)
        for k = 0, 3 do love.graphics.rectangle("fill", k * 50 + 25, 0, 1, H) end
    end
end
-- 2 lunas moradas que giran alrededor de los planetas del MUNDO 2 (tarjeta del menu)
function K.dibujarLunasMundo2(cx, cy)
    for k = 0, 1 do
        local a = tiempo * (1.2 + k * 0.7) + k * math.pi
        color(k == 0 and C.morado or C.rosa)
        love.graphics.circle("fill", cx + math.cos(a) * 34, cy + math.sin(a) * 12, 3 - k, 8)
    end
end
function K.dibujarArmaComprada()
    local id = K.compra.canon
    color(C.fondo, 0.85); love.graphics.rectangle("fill", 0, 18, W, 152)
    panel(30, 50, 140, 70, C.naranja)
    textoArcoiris("ARMA NUEVA!", 56, 2, true)
    dibujarIcono("canon", id, W / 2, 84 + math.floor(math.sin(tiempo * 3) * 2), 3)
    textoCentro(CANONES[id].nombre, 100, 1, C.naranja)
    textoCentro("EQUIPALA EN EQUIPO", 110, 1, C.gris)
end

-- MaximotOS: HUD con franja oscura (se lee sobre cualquier planeta), corazones y bombas con numero
K.hudCache = {}   -- (2.0)
K.ESTADOS_HUD = {
    {"escudo", "ESC", C.cian}, {"rapido", "RAP", C.amarillo}, {"poder", "POD", C.rojo}, {"fuego", "FUE", C.naranja},
    {"hielo", "HIE", C.cian}, {"abanico", "ABA", C.rosa}, {"rayoPick", "RAY", C.azul}, {"misilPick", "MIS", C.rojo},
    {"torreta", "TOR", C.verde}, {"orbitas", "ORB", C.morado},   -- MaximotOS (dic 2026)
    {"crono", "CRO", C.cian},   -- (2.0)
}
local function dibujarHUD()
    local _, _, multi = stats()
    love.graphics.setColor(0.02, 0.02, 0.07, 0.6); love.graphics.rectangle("fill", 0, 0, W, 18)
    love.graphics.setColor(0.02, 0.02, 0.07, 0.35); love.graphics.rectangle("fill", 0, 18, W, 1)
    -- texto(string.format("%07d", run.puntos), 2, 2, 1, C.blanco)   (antes: un texto nuevo en cada cuadro)
    -- (2.0) los textos del HUD se arman solo cuando cambia el numero
    local hc = K.hudCache
    if hc.p ~= run.puntos then hc.p = run.puntos; hc.ps = string.format("%07d", run.puntos) end
    texto(hc.ps, 2, 2, 1, C.blanco)
    if run.modo == "infinito" then
        local m = math.floor(run.t / 60)
        local s = math.floor(run.t % 60)
        -- textoCentro(string.format("%d:%02d OLEADA %d", m, s, run.tier), 2, 1, run.dificil and C.rojo or C.gris)   (antes)
        local clave = (m * 60 + s) * 1000 + run.tier
        if hc.t ~= clave then hc.t = clave; hc.ts = string.format("%d:%02d OLEADA %d", m, s, run.tier) end
        textoCentro(hc.ts, 2, 1, run.dificil and C.rojo or C.gris)
    else
        -- textoCentro("NIVEL " .. run.nivel, 2, 1, C.gris)   (antes)
        if hc.n ~= run.nivel then hc.n = run.nivel; hc.ns = "NIVEL " .. run.nivel end
        textoCentro(hc.ns, 2, 1, C.gris)
    end
    -- vidas: hasta 5 corazones; con mas, un corazon y el numero
    love.graphics.setColor(1, 1, 1)
    if j.vidas <= 5 then
        for i = 1, j.vidas do love.graphics.draw(SPR.corazon, W - 8 - (i - 1) * 7, 1) end
    else
        local s = "x" .. j.vidas
        texto(s, W - 2 - textoAncho(s, 1), 2, 1, C.rojo)
        love.graphics.setColor(1, 1, 1); love.graphics.draw(SPR.corazon, W - 11 - textoAncho(s, 1), 1)
    end
    -- bombas a la derecha de la segunda linea
    local xb
    if j.bombas <= 4 then
        xb = W - 2 - j.bombas * 7
        love.graphics.setColor(1, 1, 1)
        for i = 1, j.bombas do love.graphics.draw(SPR.bomba, xb + (i - 1) * 7, 9) end
    else
        local s = "x" .. j.bombas
        texto(s, W - 2 - textoAncho(s, 1), 10, 1, C.naranja)
        xb = W - 10 - textoAncho(s, 1)
        love.graphics.setColor(1, 1, 1); love.graphics.draw(SPR.bomba, xb, 9)
    end
    -- segunda linea: nivel, multiplicador y objetos activos (sin pasar a las bombas)
    texto("NV" .. j.nivel, 2, 10, 1, C.verde)
    local x = 22
    if multi > 1 then texto("x" .. multi, x, 10, 1, C.rojo); x = x + 12 end
    for _, e in ipairs(K.ESTADOS_HUD) do
        if (j[e[1]] or 0) > 0 and x + 13 < xb then texto(e[2], x, 10, 1, e[3]); x = x + 14 end
    end
    -- llaves
    if save.llaves > 0 then
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(SPR.llave, W - 21, 20)
        texto(save.llaves, W - 10, 21, 1, C.amarillo)
    end
    -- barra de experiencia
    color(C.oscuro)
    love.graphics.rectangle("fill", 0, H - 2, W, 2)
    color(C.verde)
    love.graphics.rectangle("fill", 0, H - 2, W * math.min(1, j.xp / j.xpSig), 2)
    -- vida del jefe con marco (se pone blanca un instante cuando le pegas)
    if jefeActivo and not jefeActivo.entrando then
        color(K.BORDE); love.graphics.rectangle("fill", 39, 20, W - 78, 5)
        color(C.oscuro); love.graphics.rectangle("fill", 40, 21, W - 80, 3)
        -- antes: color(jefeActivo.golpe > 0 and C.blanco or C.rojo)
        -- MaximotOS: la barra del REY cambia de color en cada fase
        local colBarra = C.rojo
        if jefeActivo.fase then colBarra = K.FASES_REY[jefeActivo.fase].col end
        color(jefeActivo.golpe > 0 and C.blanco or colBarra)
        love.graphics.rectangle("fill", 40, 21, (W - 80) * math.max(0, jefeActivo.vida) / jefeActivo.vidaMax, 3)
        love.graphics.setColor(1, 1, 1, 0.3); love.graphics.rectangle("fill", 40, 21, (W - 80) * math.max(0, jefeActivo.vida) / jefeActivo.vidaMax, 1)
        if jefeActivo.fase then K.dibujarFasesHUD(jefeActivo) end
        if jefeActivo.hidra then K.dibujarHidraHUD(jefeActivo) end   -- MaximotOS (dic 2026)
    end
end

local function dibujarPartida()
    -- MaximotOS: tinte de FURIA y avisos del REY (rayo y embestida) debajo de todo
    if jefeActivo and jefeActivo.rey and jefeActivo.fase then K.dibujarReyFondo(jefeActivo) end
    if jefeActivo and jefeActivo.hidra then K.dibujarHidraFondo(jefeActivo) end   -- MaximotOS (dic 2026)
    -- objetos
    for _, o in ipairs(objetos) do
        local ob = OBJ[o.tipo]
        local brillo = 0.75 + 0.25 * math.sin(o.t * 10)
        color(ob.col, brillo)
        if o.tipo == "E" and not (o.t > K.ORBE_VIDA - 1.5 and math.floor(o.t * 10) % 2 == 0) then
            local r = o.tam or 2
            color(C.verde, 0.35)
            love.graphics.circle("fill", o.x, o.y, r + 1.5)
            color(C.verde)
            love.graphics.circle("fill", o.x, o.y, r)
            color(C.blanco, brillo)
            love.graphics.rectangle("fill", math.floor(o.x - 1), math.floor(o.y - 1), 1, 1)
        elseif o.tipo == "E" then
            -- parpadeo: este cuadro no se dibuja
        elseif o.tipo == "Y" or o.tipo == "Q" then
            V3.dibujarMoneda(o)   -- (3.0) moneda de la LLUVIA DE ORO y cristal DOOMSITA
        elseif o.tipo == "G" then
            love.graphics.polygon("fill", o.x, o.y - 3, o.x + 3, o.y, o.x, o.y + 3, o.x - 3, o.y)
            color(C.blanco, brillo); love.graphics.rectangle("fill", math.floor(o.x) - 1, math.floor(o.y) - 1, 1, 1)   -- MaximotOS: brillito
        else
            -- antes: cajita de 9x9 con la letra chiquita
            -- love.graphics.rectangle("fill", o.x - 4, o.y - 4, 9, 9)
            -- color(C.fondo)
            -- love.graphics.rectangle("fill", o.x - 3, o.y - 3, 7, 7)
            -- texto(o.tipo, o.x - 1, o.y - 2, 1, ob.col)
            -- MaximotOS: capsula redonda de 11x11 que flota y brilla, letra BLANCA grande sobre su color
            --[==[ (antes: 5 figuras y una letra en cada cuadro)
            local ox, oy = math.floor(o.x), math.floor(o.y + math.sin(o.t * 5) + 0.5)
            color(ob.col, 0.18 + 0.14 * math.sin(o.t * 10))
            love.graphics.rectangle("fill", ox - 7, oy - 7, 15, 15, 3, 3)
            color(K.BORDE)
            love.graphics.rectangle("fill", ox - 6, oy - 6, 13, 13, 2, 2)
            K.colorF(ob.col, 0.45)
            love.graphics.rectangle("fill", ox - 5, oy - 5, 11, 11, 2, 2)
            color(ob.col)
            love.graphics.rectangle("line", ox - 4.5, oy - 4.5, 10, 10, 2, 2)
            color(C.blanco, 0.35); love.graphics.rectangle("fill", ox - 3, oy - 4, 7, 1)
            texto(o.tipo, ox + 0.5 - textoAncho(o.tipo, 1) / 2, oy - 2, 1, C.blanco)
            ]==]
            V3.dibujarCapsula(o, ob)   -- (3.0) la capsula ya dibujada en una imagen
        end
    end

    K.dibujarCometa()   -- (2.0) COMETA DE LA SUERTE
    V3.dibujarFondo()   -- (3.0) AGUJERO NEGRO del DOOMSDAY y mini agujero de HORIZONTE
    -- enemigos
    for _, e in ipairs(enemigos) do
        -- dibujarSprite(e.spr, e.x, e.y, e.golpe > 0 or (e.furia and math.floor(tiempo * 6) % 4 == 0))
        -- MaximotOS: el destello parpadea (con el laser pegando siempre, el jefe se veia todo blanco)
        -- antes: dibujarSprite(e.spr, e.x, e.y, (e.golpe > 0 and math.floor(tiempo * 20) % 2 == 0) or (e.furia and math.floor(tiempo * 6) % 4 == 0))
        if e.rey and e.fase then
            K.dibujarRey(e)   -- MaximotOS: el REY se ve distinto en cada fase
        elseif e.hidra then
            K.dibujarHidra(e)   -- MaximotOS (dic 2026): HIDRA DEL VACIO
        elseif K.DIBUJO[e.tipo] then
            K.DIBUJO[e.tipo](e)   -- MaximotOS (dic 2026): enemigos del MUNDO 2 con dibujo propio
        else
            dibujarSprite(e.spr, e.x, e.y, (e.golpe > 0 and math.floor(tiempo * 20) % 2 == 0) or (e.furia and math.floor(tiempo * 6) % 4 == 0)
                or (e.enojado and math.floor(tiempo * 4) % 6 == 0))
        end
        if e.lento > 0 then
            color(C.cian, 0.5)
            love.graphics.rectangle("line", math.floor(e.x - e.w / 2) - 0.5, math.floor(e.y - e.h / 2) - 0.5, e.w + 1, e.h + 1)
        end
    end

    -- MaximotOS: contador de COMBO
    if (run.combo or 0) >= 5 and estado ~= "gameover" then
        local mult = math.min(4, 1 + math.floor(run.combo / 10) * 0.5)
        local col = (run.combo >= 50) and ARCOIRIS[math.floor(tiempo * 10) % 6 + 1] or ((run.combo >= 25) and C.naranja or C.amarillo)
        texto("COMBO " .. run.combo, 3, 24, 1, col)
        texto("PUNTOS X" .. mult, 3, 32, 1, C.gris)
        color(col, 0.8); love.graphics.rectangle("fill", 3, 40, 40 * math.max(0, run.comboT or 0) / 2.5, 1)
    end
    -- laser
    -- if j.laserActivo > 0 and estado ~= "gameover" then
    --     local ancho = 2 + 2 * j.m.laser + (j.evo.laser and 3 or 0)
    if (j.laserActivo > 0 or j.rayoPick > 0) and estado ~= "gameover" then   -- MaximotOS: tambien con el objeto RAYO
        local ancho = 2 + 2 * K.nivelLaser() + (j.evo.laser and 3 or 0)
        color(C.azul, 0.6)
        love.graphics.rectangle("fill", math.floor(j.x - ancho / 2 - 1), 0, ancho + 2, j.y - 4)
        color((math.floor(tiempo * 30) % 2 == 0) and C.cian or C.blanco)
        love.graphics.rectangle("fill", math.floor(j.x - ancho / 2), 0, ancho, j.y - 4)
    end

    -- balas
    local brilloBalas = #balas < 60   -- con muchas balas no se dibuja el brillo (la consola no se alenta)
    for _, b in ipairs(balas) do
        if b.misil then
            -- misil: cuerpo gris, punta naranja y fuego que parpadea atras, girado hacia donde va
            love.graphics.push()
            love.graphics.translate(b.x, b.y)
            love.graphics.rotate(math.atan2(b.vy, b.vx) + math.pi / 2)
            if b.esc then love.graphics.scale(b.esc, b.esc) end   -- misil grande con BALAS GRANDES
            color(C.blanco); love.graphics.rectangle("fill", -1, -2, 2, 5)
            color(C.naranja); love.graphics.rectangle("fill", -1, -4, 2, 2)
            color(C.rojo); love.graphics.rectangle("fill", -2, 2, 1, 2); love.graphics.rectangle("fill", 1, 2, 1, 2)
            color((math.floor(tiempo * 30) % 2 == 0) and C.amarillo or C.naranja)
            love.graphics.rectangle("fill", -1, 3, 2, 1 + math.floor(tiempo * 30) % 3)
            love.graphics.pop()
        elseif b.disco or b.llama or b.bum then
            K.dibujarBalaNueva(b)   -- MaximotOS (dic 2026): SIERRA, LANZALLAMAS y BUMERAN
        elseif b.sol then
            -- MaximotOS: bola solar del SUPERSOL
            color(C.naranja, 0.5); love.graphics.circle("fill", b.x, b.y, b.w / 2 + 1.5)
            color((math.floor(tiempo * 20) % 2 == 0) and C.amarillo or C.blanco); love.graphics.circle("fill", b.x, b.y, b.w / 2)
        else
            -- color(b.col or C.amarillo)
            -- MaximotOS: los rayos del PRISMA cambian de color
            -- if b.prisma then color(ARCOIRIS[math.floor(tiempo * 12 + b.x) % 6 + 1]) else color(b.col or C.amarillo) end
            -- love.graphics.rectangle("fill", math.floor(b.x - b.w / 2), math.floor(b.y - b.h / 2), b.w, b.h)
            -- MaximotOS: bala con brillo alrededor y centro blanco (el brillo se quita si hay muchisimas)
            local c = b.prisma and ARCOIRIS[math.floor(tiempo * 12 + b.x) % 6 + 1] or (b.col or C.amarillo)
            local bx, by = math.floor(b.x - b.w / 2), math.floor(b.y - b.h / 2)
            if brilloBalas then color(c, 0.3); love.graphics.rectangle("fill", bx - 1, by - 1, b.w + 2, b.h + 2) end
            color(c); love.graphics.rectangle("fill", bx, by, b.w, b.h)
            if b.h >= 4 then
                love.graphics.setColor(1, 1, 1, 0.85)
                love.graphics.rectangle("fill", bx + (b.w - 1) / 2, by + 1, 1, b.h - 2)
            end
        end
    end
    -- MaximotOS: rayos en cadena (TRUENO y CHISPA)
    for _, r in ipairs(run.rayos or {}) do
        color((math.floor(tiempo * 30) % 2 == 0) and C.amarillo or C.blanco, math.min(1, r.t * 8))
        love.graphics.line(r[1], r[2], r[3], r[4])
    end
    -- for _, b in ipairs(balasEnemigas) do
    --     color((math.floor(tiempo * 12) % 2 == 0) and C.rosa or C.blanco)
    --     love.graphics.rectangle("fill", math.floor(b.x - 1), math.floor(b.y - 1), 3, 3)
    -- end
    -- MaximotOS: balas enemigas = bolitas con borde (imagen de 5x5, LOVE las junta en un solo dibujo)
    local imBala = (math.floor(tiempo * 8) % 2 == 0) and SPR.balaEnemiga or SPR.balaEnemiga2
    love.graphics.setColor(1, 1, 1, 1)
    for _, b in ipairs(balasEnemigas) do
        -- antes: love.graphics.draw(imBala, math.floor(b.x - 2), math.floor(b.y - 2))
        if b.orbe then
            -- MaximotOS: ORBE del REY (grande, morado con centro blanco)
            color(C.morado, 0.45); love.graphics.circle("fill", b.x, b.y, 4.5, 10)
            color((math.floor(tiempo * 12) % 2 == 0) and C.rosa or C.morado); love.graphics.circle("fill", b.x, b.y, 3, 8)
            love.graphics.setColor(1, 1, 1, 1); love.graphics.rectangle("fill", math.floor(b.x) - 1, math.floor(b.y) - 1, 2, 2)
        elseif b.mina then
            K.dibujarMina(b)   -- MaximotOS (dic 2026): minas del MINADOR y de la HIDRA
            love.graphics.setColor(1, 1, 1, 1)
        else
            love.graphics.draw(imBala, math.floor(b.x - 2), math.floor(b.y - 2))
        end
    end

    -- jugador
    -- if estado ~= "gameover" and estado ~= "victoria" and (j.invencible <= 0 or math.floor(tiempo * 15) % 2 == 0) then   (antes)
    if estado ~= "gameover" and estado ~= "victoria" and (j.invencible <= 0 or (j.dashT or 0) > 0 or math.floor(tiempo * 15) % 2 == 0) then   -- (2.0) no parpadea en el IMPULSO
        -- dibujarSprite(SPR[j.nave] or SPR.maximot, j.x, j.y)
        -- color((math.floor(tiempo * 20) % 2 == 0) and C.naranja or C.amarillo)
        -- love.graphics.rectangle("fill", math.floor(j.x) - 1, math.floor(j.y) + 4, 2, 2)
        -- MaximotOS: fuego del motor que parpadea debajo de la nave (la nave es mas grande ahora)
        local imN = SPR[j.nave] or SPR.maximot
        local largo = 2 + (math.floor(tiempo * 24) % 3)
        local fy = math.floor(j.y - imN:getHeight() / 2) + imN:getHeight() - 1
        color(C.naranja, 0.8); love.graphics.rectangle("fill", math.floor(j.x) - 1, fy, 2, largo)
        color(C.amarillo); love.graphics.rectangle("fill", math.floor(j.x) - 1, fy, 2, 1)
        K.dibujarImpulso(imN)   -- (2.0)
        dibujarSprite(imN, j.x, j.y)
        if j.escudo > 0 then
            color(C.cian, 0.5 + 0.3 * math.sin(tiempo * 12))
            love.graphics.circle("line", j.x, j.y, 9)
        end
        local lados = {-14, 14}
        for i = 1, j.m.ayudante do
            dibujarSprite(SPR.ayudante, j.x + lados[i], j.y + 2 + math.sin(tiempo * 4 + i) * 1.5)
        end
        -- MaximotOS: lunas de la nave SATELITE
        for k = 1, j.lunas do
            local lx, ly = K.posLuna(k)
            color(C.azul, 0.5); love.graphics.circle("fill", lx, ly, 3)
            color(C.cian); love.graphics.circle("fill", lx, ly, 2)
        end
        K.dibujarExtrasJugador()   -- MaximotOS (dic 2026): TORRETA y ORBITAS
        -- barra de calor del canon (solo cuando se esta calentando)
        if estado == "jugando" and (j.calor > 0.25 or j.sobrecalentado > 0) then
            local bx, by = math.floor(j.x) - 6, math.floor(j.y) + 8
            color(C.negro or {0, 0, 0}, 0.7); love.graphics.rectangle("fill", bx - 1, by - 1, 14, 3)
            local parpadea = j.sobrecalentado > 0 and math.floor(tiempo * 10) % 2 == 0
            color(parpadea and C.blanco or (j.calor > 0.75 and C.rojo or C.naranja))
            love.graphics.rectangle("fill", bx, by, math.max(1, math.floor(12 * j.calor + 0.5)), 1)
        end
    end

    -- particulas y textos
    -- MaximotOS: ondas de explosion (anillo que crece y un destello blanco al principio)
    for _, o in ipairs(K.ondas) do
        local prog = 1 - o.vida / o.dur
        local r = 2 + (o.r - 2) * prog
        if prog < 0.35 then
            love.graphics.setColor(1, 1, 1, 0.7 * (1 - prog / 0.35))
            love.graphics.circle("fill", o.x, o.y, r * 0.6, 12)
        end
        color(o.col, 1 - prog)
        love.graphics.circle("line", o.x, o.y, r, 16)
    end
    -- for _, p in ipairs(particulas) do
    --     color(p.col, math.min(1, p.vida * 2))
    --     love.graphics.rectangle("fill", math.floor(p.x), math.floor(p.y), 1, 1)
    -- end
    -- K.dibujarParticulas()   -- probado: dibujar las chispas como puntos no fue mas rapido
    for _, p in ipairs(particulas) do
        color(p.col, math.min(1, p.vida * 2))
        love.graphics.rectangle("fill", math.floor(p.x), math.floor(p.y), p.tam, p.tam)   -- MaximotOS: chispas de 1 o 2
    end
    for _, t in ipairs(textos) do texto(t.s, t.x, t.y, 1, t.col) end
    -- (2.0) CRONO: la pantalla se pone azulita (parpadea cuando ya se acaba)
    if (j.crono or 0) > 0 and (j.crono > 1.5 or math.floor(tiempo * 8) % 2 == 0) then
        color(C.cian, 0.16); love.graphics.rectangle("fill", 0, 0, W, H)
    end

    V3.dibujarEncima()   -- (3.0) pantalla roja del DOOMSDAY
    dibujarHUD()
    V3.dibujarHUD()   -- (3.0) cuenta regresiva, vida de la NODRIZA y premio

    -- if run.aviso then
    if run.aviso and estado ~= "gameover" then   -- MaximotOS: el aviso ya no tapa la pantalla de FIN DEL JUEGO
        local a = math.min(1, run.aviso.t * 2)
        -- textoCentro(run.aviso.s1, 78, 2, ARCOIRIS[math.floor(tiempo * 8) % 6 + 1], a)
        -- MaximotOS: los avisos largos ("LOGRO: LEYENDA GALACTICA") se salian de la pantalla: van mas chicos
        local t1 = (textoAncho(run.aviso.s1, 2) > W - 4) and 1 or 2
        -- sombra oscura para que se lea sobre las balas
        textoCentro(run.aviso.s1, 79 + (2 - t1) * 3, t1, K.BORDE, a * 0.8)
        textoCentro(run.aviso.s1, 78 + (2 - t1) * 3, t1, ARCOIRIS[math.floor(tiempo * 8) % 6 + 1], a)
        if run.aviso.s2 then textoCentro(run.aviso.s2, 94, 1, C.blanco, a) end
    end
end

-- ------------------------------------------------------------------ menu principal estilo lobby
-- cofre dibujado a mano con los colores de su tipo (13x9 pixeles por escala)
K.BRILLO_X, K.BRILLO_Y = {2, 10, 4, 8}, {1, 2, 6, 5}
local function dibujarCofreTipo(tc, cx, cy, s)
    if K.V4 then K.V4.cofreLobby(tc, cx, cy, s); return end   -- (4.0) textura nueva; lo de abajo es (antes)
    local x, y = math.floor(cx - 6.5 * s), math.floor(cy - 4.5 * s)
    local function r(px, py, w, h, col) color(col); love.graphics.rectangle("fill", x + px * s, y + py * s, w * s, h * s) end
    -- local oscuro = {tc.base[1] * 0.55, tc.base[2] * 0.55, tc.base[3] * 0.55}
    tc.oscuro = tc.oscuro or {tc.base[1] * 0.55, tc.base[2] * 0.55, tc.base[3] * 0.55}   -- MaximotOS: se calcula una vez
    local oscuro = tc.oscuro
    r(0, 0, 13, 4, tc.base)          -- tapa
    r(0, 4, 13, 5, oscuro)           -- cuerpo
    r(0, 3, 13, 1, tc.filo)          -- borde de la tapa
    r(1, 0, 1, 9, tc.filo); r(11, 0, 1, 9, tc.filo)
    r(0, 8, 13, 1, tc.filo)
    r(5, 3, 3, 3, C.blanco); r(6, 4, 1, 1, C.fondo)   -- cerradura
    color(C.blanco, 0.45); love.graphics.rectangle("fill", x + 2 * s, y + s * 0.5, 9 * s, math.max(1, s * 0.5))
    if tc.nombre == "GALAXIA" then
        for k = 0, 3 do
            local a = 0.5 + 0.5 * math.sin(tiempo * 5 + k * 1.7)
            color(C.blanco, a)
            -- love.graphics.rectangle("fill", x + ({2, 10, 4, 8})[k + 1] * s, y + ({1, 2, 6, 5})[k + 1] * s, math.max(1, s * 0.5), math.max(1, s * 0.5))
            love.graphics.rectangle("fill", x + K.BRILLO_X[k + 1] * s, y + K.BRILLO_Y[k + 1] * s, math.max(1, s * 0.5), math.max(1, s * 0.5))
        end
    end
    if tc.nombre == "MAXIMOT" then
        for k = 0, 2 do
            local col = ARCOIRIS[(k + math.floor(tiempo * 8)) % 6 + 1]
            color(col); love.graphics.rectangle("fill", x + (3 + k * 3) * s, y + s, s, s)
        end
    end
end

local function moneda(x, y)
    color(C.naranja); love.graphics.circle("fill", x, y, 3)
    color(C.amarillo); love.graphics.circle("fill", x - 0.5, y - 0.5, 2)
end

local function boton3D(x, y, w, h, col, txt, t, activo)
    local hund = activo and math.floor(tiempo * 4) % 2 or 0
    K.colorF(col, 0.5)   -- antes: color({col[1] * 0.5, ...})
    love.graphics.rectangle("fill", x, y + 2, w, h)
    color(col)
    love.graphics.rectangle("fill", x, y + hund, w, h - 1)
    color(C.blanco, 0.35)
    love.graphics.rectangle("fill", x + 1, y + hund + 1, w - 2, 2)
    texto(txt, x + (w - textoAncho(txt, t)) / 2, y + hund + (h - 5 * t) / 2, t, C.blanco)
end

local function xpCuentaSig() return 100 + 60 * (save.cuentaNivel - 1) end

local function dibujarBarraSuperior()
    color(C.panel); love.graphics.rectangle("fill", 0, 0, W, 17)
    color(C.oscuro); love.graphics.rectangle("fill", 0, 17, W, 1)
    -- avatar
    color(C.fondo); love.graphics.rectangle("fill", 2, 2, 14, 14)
    color(C.amarillo); love.graphics.rectangle("line", 2.5, 2.5, 13, 13)
    dibujarSprite(SPR[save.equipo.nave] or SPR.maximot, 9, 9)
    texto("NV " .. save.cuentaNivel, 20, 3, 1, C.blanco)
    -- texto("V2.0", 72, 6, 1, C.cian)   -- (2.0)   (antes)
    -- texto("V3.0", 72, 6, 1, C.rojo)   -- (3.0)   (antes)
    texto("V4.0", 72, 6, 1, C.naranja)   -- (4.0)
    color(C.oscuro); love.graphics.rectangle("fill", 20, 11, 44, 3)
    color(C.verde); love.graphics.rectangle("fill", 20, 11, 44 * math.min(1, save.cuentaXP / xpCuentaSig()), 3)
    -- oro y llaves
    local oro = tostring(save.oro)
    color(C.fondo); love.graphics.rectangle("fill", 104, 4, 52, 10)
    moneda(110, 9)
    texto(oro, 116, 6, 1, C.amarillo)
    color(C.fondo); love.graphics.rectangle("fill", 160, 4, 38, 10)
    love.graphics.setColor(1, 1, 1); love.graphics.draw(SPR.llave, 162, 7)
    texto(save.llaves, 173, 6, 1, C.amarillo)
end

local function iconoTab(i, cx, cy, activo)
    local col = activo and C.amarillo or C.gris
    if i == 1 then
        love.graphics.setColor(1, 1, 1, activo and 1 or 0.6)
        love.graphics.draw(SPR.cofre, cx - 6, cy - 4)
    elseif i == 2 then
        love.graphics.setColor(1, 1, 1, activo and 1 or 0.6)
        local im = SPR[save.equipo.nave] or SPR.maximot
        love.graphics.draw(im, math.floor(cx - im:getWidth() / 2), math.floor(cy - im:getHeight() / 2))
    elseif i == 3 then
        color(activo and C.verde or C.oscuro)
        love.graphics.circle("fill", cx, cy, 7)
        color(C.blanco)
        love.graphics.polygon("fill", cx - 2, cy - 4, cx - 2, cy + 4, cx + 4, cy)
    elseif i == 4 then
        color(col)
        love.graphics.polygon("fill", cx, cy - 5, cx + 5, cy, cx + 2, cy, cx + 2, cy + 5, cx - 2, cy + 5, cx - 2, cy, cx - 5, cy)
    else
        color(col)
        love.graphics.circle("line", cx, cy, 4)
        for k = 0, 5 do
            local a = k * math.pi / 3 + tiempo * (activo and 1 or 0)
            love.graphics.rectangle("fill", math.floor(cx + math.cos(a) * 5) - 1, math.floor(cy + math.sin(a) * 5) - 1, 2, 2)
        end
    end
end

local function dibujarBarraInferior()
    local y0 = 170
    color(C.panel); love.graphics.rectangle("fill", 0, y0, W, H - y0)
    color(C.oscuro); love.graphics.rectangle("fill", 0, y0, W, 1)
    for i, nombre in ipairs(TABS) do
        local x = (i - 1) * 40
        local activo = i == lob.tab
        local yy = activo and y0 - 2 or y0
        if activo then
            color(C.fondo); love.graphics.rectangle("fill", x + 1, yy, 38, H - yy)
            color(C.amarillo); love.graphics.rectangle("line", x + 1.5, yy + 0.5, 37, H - yy)
        end
        iconoTab(i, x + 20, yy + 11, activo)
        texto(nombre, x + 20 - textoAncho(nombre, 1) / 2, yy + 21, 1, activo and C.amarillo or C.gris)
        -- avisos (!)
        -- local avisoTab = (i == 1 and (puedeAbrir(TIPOS_COFRE[1]) or puedeAbrir(TIPOS_COFRE[3]))) or (i == 4 and hayTalentoBarato())
        --     or (i == 2 and hayFusion())   -- MaximotOS: "!" en EQUIPO cuando puedes FUSIONAR algo
        -- MaximotOS: los avisos se revisan 4 veces por segundo (antes en cada cuadro, con muchas tablas nuevas)
        if not K.avisosT or tiempo - K.avisosT > 0.25 or tiempo < K.avisosT then
            K.avisosT = tiempo
            K.avisos = K.avisos or {}
            K.avisos[1] = puedeAbrir(TIPOS_COFRE[1]) or puedeAbrir(TIPOS_COFRE[3])
            K.avisos[2] = hayFusion()
            K.avisos[4] = hayTalentoBarato()
        end
        local avisoTab = K.avisos[i]
        if avisoTab then
            color(C.rojo); love.graphics.circle("fill", x + 33, yy + 4, 3)
            texto("!", x + 32, yy + 2, 1, C.blanco)
        end
    end
    if lob.foco == "barra" and math.floor(tiempo * 3) % 2 == 0 then
        local x = (lob.tab - 1) * 40
        -- texto("<", x - 3, y0 + 10, 1, C.amarillo)   (antes)
        -- texto(">", x + 40, y0 + 10, 1, C.amarillo)   (antes)
        texto(">", math.max(0, x - 3), y0 + 10, 1, C.amarillo)   -- (menu) apuntan a la pestana
        texto("<", math.min(W - 3, x + 40), y0 + 10, 1, C.amarillo)
    end
end

local function dibujarPlaneta(cx, cy, r, col, n)
    K.colorF(col, 0.35)   -- antes: color({col[1] * 0.35, ...})
    love.graphics.circle("fill", cx, cy, r + 3)
    color(col)
    love.graphics.circle("fill", cx, cy, r)
    K.colorF(col, 0.7)    -- antes: color({col[1] * 0.7, ...})
    for k = -2, 2 do
        love.graphics.rectangle("fill", cx - r * math.sqrt(1 - (k / 3) ^ 2) + 2, cy + k * r / 3, 2 * r * math.sqrt(1 - (k / 3) ^ 2) - 4, 2)
    end
    color(C.blanco, 0.5)
    love.graphics.circle("fill", cx - r / 3, cy - r / 3, r / 4)
    if n % 2 == 1 then
        color(C.amarillo, 0.8)
        love.graphics.ellipse("line", cx, cy, r + 12, 5)
    end
end

local function dibujarTabJugar()
    local i = lob.tarjeta
    local abierta = tarjetaAbierta(i)
    local x, y, w, h = 28, 22, 144, 104
    local col = (i == 0) and C.morado or PLANETAS[i].col
    -- color({col[1] * 0.18, col[2] * 0.18, col[3] * 0.25})
    love.graphics.setColor(col[1] * 0.18, col[2] * 0.18, col[3] * 0.25)
    love.graphics.rectangle("fill", x, y, w, h)
    color(col); love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    if abierta then MENU3.brilloTarjeta(x, y, w, h, col) end   -- (menu) el borde brilla
    -- estrellas de la tarjeta
    for k = 1, 18 do
        color(C.blanco, 0.3 + (k % 3) * 0.2)
        love.graphics.rectangle("fill", x + 4 + (k * 37) % (w - 8), y + 12 + (k * 53) % (h - 30), 1, 1)
    end
    if abierta then MENU3.orbita(y, false) end   -- (menu) tu nave, la mitad de atras
    if not abierta then
        textoCentro("CAPITULO " .. i, y + 5, 1, C.gris)
    elseif i == 0 then
        -- textoCentro("MODO INFINITO", y + 5, 1, C.blanco)
        textoCentro(lob.dificil and "INFINITO DIFICIL" or "MODO INFINITO", y + 5, 1, lob.dificil and C.rojo or C.blanco)
        -- agujero de gusano (rojo y naranja en DIFICIL)
        for k = 6, 1, -1 do
            -- color(ARCOIRIS[(k + math.floor(tiempo * 6)) % 6 + 1])
            if lob.dificil then color((k + math.floor(tiempo * 6)) % 2 == 0 and C.rojo or C.naranja)
            else color(ARCOIRIS[(k + math.floor(tiempo * 6)) % 6 + 1]) end
            love.graphics.circle("line", W / 2, y + 50, k * 5 + math.sin(tiempo * 3 + k) * 1.5)
        end
        -- local mt = math.floor(save.mejorTiempo)
        -- textoCentro(string.format("RECORD %d   MEJOR %d:%02d", save.recordInfinito, math.floor(mt / 60), mt % 60), y + 84, 1, C.gris)
        -- textoCentro("CADA 30 SEG MAS DIFICIL", y + 94, 1, C.amarillo)
        -- MaximotOS: records por oleada, distintos en normal y DIFICIL
        if lob.dificil then
            textoCentro(string.format("RECORD %d  OLEADA %d", save.recordInfDif or 0, save.mejorOleadaDif or 0), y + 84, 1, C.gris)
            textoCentro("MAS ENEMIGOS, BALAS Y VIDA", y + 94, 1, C.naranja)
        else
            textoCentro(string.format("RECORD %d  OLEADA %d", save.recordInfinito, save.mejorOleada or 0), y + 84, 1, C.gris)
            textoCentro("UNA OLEADA NUEVA CADA 30 SEG", y + 94, 1, C.amarillo)
        end
    else
        textoCentro("CAPITULO " .. i, y + 5, 1, C.blanco)
        dibujarPlaneta(W / 2, y + 50, 24, col, i)
        if K.esMundo2(i) then K.dibujarLunasMundo2(W / 2, y + 50) end   -- MaximotOS (dic 2026)
        textoCentro(PLANETAS[i].nombre, y + 84, 1, col)
        local mx = lob.dificil and (save.nivelMaxDif or 1) or save.nivelMax
        local estadoCap = lob.dificil and ((mx > i or (i == NIVELES_MAX and save.ganoDificil)) and "COMPLETADO" or "JEFE AL FINAL") or (save.nivelMax > i or (i == NIVELES_MAX and save.recordNiveles > 0 and save.nivelMax >= NIVELES_MAX)) and "COMPLETADO" or "JEFE AL FINAL"
        if K.esMundo2(i) then estadoCap = K.estadoMundo2(i) end   -- MaximotOS (dic 2026)
        textoCentro(estadoCap, y + 94, 1, C.gris)
    end
    if abierta then MENU3.orbita(y, true) end   -- (menu) tu nave, la mitad de adelante
    if not abierta then
        color(C.fondo, 0.8); love.graphics.rectangle("fill", x, y, w, h)
        color(C.gris)
        love.graphics.rectangle("fill", W / 2 - 7, y + 46, 14, 11)
        love.graphics.rectangle("line", W / 2 - 4.5, y + 39.5, 9, 8)
        textoCentro("BLOQUEADO", y + 64, 1, C.gris)
        -- textoCentro("COMPLETA EL CAPITULO " .. (i - 1), y + 74, 1, C.gris)
        if lob.dificil and not save.dificilAbierto then
            textoCentro("GANA LOS " .. NIVELES_MAX .. " PLANETAS PRIMERO", y + 74, 1, C.gris)   -- MaximotOS
        else
            textoCentro("COMPLETA EL CAPITULO " .. (i - 1), y + 74, 1, C.gris)
        end
    end
    -- flechas
    local parp = math.floor(tiempo * 3) % 2 == 0
    -- if i > (lob.dificil and 1 or 0) then texto("<", 14, y + 46, 2, parp and C.amarillo or C.gris) end
    -- if i > 0 then texto("<", 14, y + 46, 2, parp and C.amarillo or C.gris) end   (antes)
    -- if i < tarjetaMax() then texto(">", 180, y + 46, 2, parp and C.amarillo or C.gris) end   (antes)
    local mueve = math.floor(tiempo * 4) % 2 * 2   -- (menu) las flechas se mueven en vez de parpadear
    if i > 0 then texto("<", 13 - mueve, y + 46, 2, C.amarillo) end
    if i < tarjetaMax() then texto(">", 181 + mueve, y + 46, 2, C.amarillo) end
    -- puntitos
    -- for k = 0, 10 do
    -- for k = 0, NIVELES_MAX do   (antes: solo 15 planetas)
    --     color((k == i) and C.amarillo or (tarjetaAbierta(k) and C.gris or C.oscuro))
    --     love.graphics.rectangle("fill", 100 - (NIVELES_MAX + 1) * 4 + k * 8, y + h + 4, (k == i) and 5 or 3, 3)
    -- end
    -- MaximotOS (dic 2026): con el MUNDO 2 a la vista hay 20 puntitos (los del MUNDO 2 en morado)
    local nPuntos = math.max(NIVELES_MAX, tarjetaMax())
    for k = 0, nPuntos do
        local abiertaK = tarjetaAbierta(k)
        if k == i then color(C.amarillo)
        elseif K.esMundo2(k) then color(abiertaK and C.morado or C.oscuro)
        else color(abiertaK and C.gris or C.oscuro) end
        love.graphics.rectangle("fill", 100 - (nPuntos + 1) * 4 + k * 8, y + h + 4, (k == i) and 5 or 3, 3)
    end
    -- MaximotOS: aviso del MODO DIFICIL
    if lob.dificil then
        color(C.rojo); love.graphics.rectangle("line", x - 1.5, y - 1.5, w + 3, h + 3)
        -- textoCentro("MODO DIFICIL", y + 14, 1, (math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.naranja)
        -- MaximotOS: en la tarjeta del INFINITO el titulo ya dice DIFICIL
        if i ~= 0 then textoCentro("MODO DIFICIL", y + 14, 1, (math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.naranja) end
    -- elseif save.dificilAbierto then
    elseif K.esMundo2(i) then   -- MaximotOS (dic 2026): las tarjetas del MUNDO 2 dicen su nombre
        textoCentro("MUNDO 2 - NEBULOSA OSCURA", y + 14, 1, (math.floor(tiempo * 3) % 2 == 0) and C.morado or C.rosa)
    else   -- MaximotOS: el DIFICIL siempre se puede elegir (para el INFINITO DIFICIL)
        textoCentro((usaTeclado and "F" or "Y") .. ": MODO DIFICIL", y + 14, 1, C.gris)
    end
    do   -- (4.0) cuanto le queda al DOOMSDAY y las novedades
        local s, cs = K.V4.lineaLobby()
        local an = textoAncho(s, 1)
        color(C.fondo, 0.85); love.graphics.rectangle("fill", math.floor(W / 2 - an / 2) - 3, y + 20, an + 6, 9)
        textoCentro(s, y + 22, 1, cs)
    end
    -- boton jugar
    local activo = lob.foco == "contenido" and abierta
    boton3D(55, 136, 90, 20, abierta and C.verde or C.oscuro, abierta and "JUGAR" or "BLOQUEADO", abierta and 2 or 1, activo)
    if activo then MENU3.flechas(43, 151, 141, 2) end   -- (menu) flechas > < junto a JUGAR
end

-- s: texto a escribir (por defecto el nombre de la rareza)
local function textoRareza(r, x, y, t, s)
    local R = RAREZA[r]
    s = s or R.n
    if R.arco or R.divino then
        -- S UNICO brilla con arcoiris; DIVINO SS con un destello de oro que recorre las letras
        local cx = x
        for k = 1, #s do
            local ch = s:sub(k, k)
            local col
            if R.divino then col = DORADO[(k + math.floor(tiempo * 10)) % #DORADO + 1]
            else col = ARCOIRIS[(k + math.floor(tiempo * 8)) % 6 + 1] end
            texto(ch, cx, y, t, col)
            cx = cx + textoAncho(ch, t) + ((RES >= 3 and FUENTE7) and K.punto(t) or t)
        end
    else
        texto(s, x, y, t, R.col)
    end
end

-- brillo de fondo de una ranura segun la rareza (solo las de S UNICO para arriba)
local function brilloRareza(r, x, y, w, h)
    if not r or r < R_UNICO then return end
    local R = RAREZA[r]
    if R.divino then color(DORADO[math.floor(tiempo * 8) % #DORADO + 1], 0.22 + 0.1 * math.sin(tiempo * 6))
    elseif R.arco then color(ARCOIRIS[math.floor(tiempo * 6) % 6 + 1], 0.25)
    else color(R.col, 0.15 + 0.08 * math.sin(tiempo * 4)) end
    love.graphics.rectangle("fill", x, y, w, h)
end

K.POS_RANURAS = {canon = {3, 22}, armadura = {3, 58}, municion = {157, 22}, perk = {157, 58}}
local function dibujarTabEquipo()
    local eq = save.equipo
    -- nave grande
    color(C.azul, 0.15 + 0.05 * math.sin(tiempo * 2))
    love.graphics.circle("fill", W / 2, 55, 28)
    love.graphics.setColor(1, 1, 1)
    local im = SPR[eq.nave] or SPR.maximot
    -- love.graphics.draw(im, W / 2, 55 + math.sin(tiempo * 2) * 2, 0, 5, 5, im:getWidth() / 2, im:getHeight() / 2)
    love.graphics.draw(im, W / 2, 55 + math.sin(tiempo * 2) * 2, 0, 4, 4, im:getWidth() / 2, im:getHeight() / 2)   -- MaximotOS: nave nueva mas grande
    if lob.equipoSel == 1 and lob.foco == "contenido" then
        color(C.amarillo); love.graphics.rectangle("line", 68.5, 24.5, 63, 62)
    end
    -- ranuras
    -- local pos = {canon = {4, 22}, armadura = {4, 58}, municion = {160, 22}, perk = {160, 58}}
    -- MaximotOS: ranuras mas anchas (40) porque "ARMADURA" y "DIVINO SS" se salian del cuadro
    local pos = K.POS_RANURAS
    local AN = 40
    for k, cat in ipairs(CATEGORIAS) do
        local p = pos[cat]
        if p then
            local sel = lob.equipoSel == k and lob.foco == "contenido"
            local r = rarezaDe(cat, eq[cat]) or (CATALOGO[cat][eq[cat]].divino and R_MAX or nil)
            local borde = sel and C.amarillo or (r and RAREZA[r].col or C.oscuro)
            color(C.panel); love.graphics.rectangle("fill", p[1], p[2], AN, 32)
            brilloRareza(r, p[1], p[2], AN, 32)
            color(borde); love.graphics.rectangle("line", p[1] + 0.5, p[2] + 0.5, AN - 1, 31)
            local lbl = NOMBRE_CAT[cat]
            texto(lbl, p[1] + AN / 2 - math.floor(textoAncho(lbl, 1) / 2), p[2] + 3, 1, C.gris)
            local item = CATALOGO[cat][eq[cat]]
            local colItem = r and RAREZA[r].col or ((cat == "municion") and item.col or C.morado)
            if not dibujarIcono(cat, eq[cat], p[1] + AN / 2, p[2] + 16, 2) then
                local ini = item.nombre:sub(1, 1)
                texto(ini, p[1] + AN / 2 - math.floor(textoAncho(ini, 2) / 2), p[2] + 11, 2, colItem)
            end
            if r then
                -- local w = textoAncho(RAREZA[r].n, 1)
                -- textoRareza(r, p[1] + 18 - math.floor(w / 2), p[2] + 24, 1)
                local nr = RAREZA[r].n
                if textoAncho(nr, 1) > AN - 4 then nr = RAREZA[r].corto or nr end   -- nombre corto si no cabe
                local w = textoAncho(nr, 1)
                textoRareza(r, p[1] + AN / 2 - math.floor(w / 2), p[2] + 24, 1, nr)
            end
            -- nivel de prestigio a la izquierda del icono
            local pr = prestigioDe(cat, eq[cat])
            if pr > 0 then
                texto("P", p[1] + 3, p[2] + 11, 1, C.amarillo)
                texto(pr, p[1] + 2, p[2] + 17, 1, C.amarillo)
            end
        end
    end
    -- estadisticas reales
    local nave = NAVES[eq.nave]
    local tl = save.talentos
    local rArma, rArm = rarezaDe("canon", eq.canon), rarezaDe("armadura", eq.armadura)
    -- antes:
    -- local vidas = nave.vidas + (tl.salud or 0) + ((eq.armadura == "chaleco") and ({1, 1, 2, 2, 3, 3, 4, 5})[rArm] or 0)
    --     + math.floor(prestigioDe("armadura", eq.armadura) / 3)
    -- local dano = nave.dano * RAREZA[rArma].mult * (1 + 0.15 * (tl.ataque or 0)) * (1 + 0.12 * prestigioDe("canon", eq.canon))
    -- local vel = math.floor(nave.vel * (1 + 0.06 * (tl.motor or 0)))
    local _ = tl
    local vidas = nave.vidas + K.bono("salud") + ((eq.armadura == "chaleco") and ({1, 1, 2, 2, 3, 3, 4, 5})[rArm] or 0)
        + math.floor(math.min(prestigioDe("armadura", eq.armadura), 15) / 3)
    local dano = nave.dano * RAREZA[rArma].mult * (1 + K.bono("ataque")) * (1 + 0.12 * prestigioDe("canon", eq.canon))
    local vel = math.floor(nave.vel * (1 + K.bono("motor")))
    textoCentro(string.format("VIDAS %d   DANO %.1f   VEL %d", vidas, dano, vel), 93, 1, C.blanco)
    -- panel de lo seleccionado
    local cat = CATEGORIAS[lob.equipoSel]
    local item = CATALOGO[cat][eq[cat]]
    local r = rarezaDe(cat, eq[cat])
    local tiene, total = 0, #ORDEN[cat]
    for _, id in ipairs(ORDEN[cat]) do if save.tiene[cat][id] then tiene = tiene + 1 end end
    panel(4, 103, 192, 54, r and RAREZA[r].col or C.amarillo)
    texto(NOMBRE_CAT[cat] .. "  " .. tiene .. "/" .. total, 9, 107, 1, C.gris)
    if r then textoRareza(r, 191 - textoAncho(RAREZA[r].n, 1), 107, 1) end
    local nom = "< " .. nombreEvo(cat, eq[cat]) .. " >"
    textoCentro(nom, 117, 1, r and RAREZA[r].col or C.amarillo)
    dibujarIcono(cat, eq[cat], math.floor((W - textoAncho(nom, 1)) / 2) - 8, 119, 1)
    -- texto(item.desc, 9, 128, 1, C.blanco)
    local dEvo = K.descEvo(cat, eq[cat])   -- MaximotOS: el arma evolucionada tiene otro poder
    texto(dEvo or item.desc, 9, 128, 1, dEvo and C.amarillo or C.blanco)
    if r then
        local poder = r >= R_UNICO
        texto("S UNICO:", 9, 138, 1, poder and C.rosa or C.gris)
        texto(item.unico, 46, 138, 1, poder and C.rosa or C.gris)
        if r < R_MAX then
            local f = math.min(tonumber(save.fragmentos[cat][eq[cat]]) or 0, REPETIDOS[r])
            local n = REPETIDOS[r]
            texto("REPETIDOS " .. f .. "/" .. n .. " PARA SUBIR", 9, 148, 1, C.gris)
            local x0 = 192 - n * 8
            for k = 1, n do
                color((k <= f) and RAREZA[r + 1].col or C.oscuro)
                love.graphics.rectangle("fill", x0 + (k - 1) * 8, 148, 6, 5)
            end
        else
            -- DIVINO SS: ahora sube de PRESTIGIO con repetidos
            local pr = prestigioDe(cat, eq[cat])
            if pr >= K.PRESTIGIO_MAX then
                -- textoRareza(R_MAX, 9, 148, 1, "PRESTIGIO 10/10: OMEGA")
                textoRareza(R_MAX, 9, 148, 1, "PRESTIGIO " .. pr .. "/" .. K.PRESTIGIO_MAX .. ": MAXIMO")
            else
                local nec = 3 + pr
                local f = math.min(tonumber(save.fragPrestigio[cat] and save.fragPrestigio[cat][eq[cat]]) or 0, nec)
                -- textoRareza(R_MAX, 9, 148, 1, "PRESTIGIO " .. pr .. "/10")
                textoRareza(R_MAX, 9, 148, 1, "PRESTIGIO " .. pr .. "/" .. K.PRESTIGIO_MAX)
                -- local x0 = 192 - nec * 6
                -- for k = 1, nec do
                --     color((k <= f) and C.amarillo or C.oscuro)
                --     love.graphics.rectangle("fill", x0 + (k - 1) * 6, 148, 4, 5)
                -- end
                -- MaximotOS: con muchos repetidos los cuadritos no caben: se escribe el numero
                if nec <= 9 then
                    local x0 = 192 - nec * 6
                    for k = 1, nec do
                        color((k <= f) and C.amarillo or C.oscuro)
                        love.graphics.rectangle("fill", x0 + (k - 1) * 6, 148, 4, 5)
                    end
                else
                    local s = "REP " .. f .. "/" .. nec
                    texto(s, 191 - textoAncho(s, 1), 148, 1, C.amarillo)
                end
            end
        end
    else
        -- if item.divino then textoRareza(R_MAX, 9, 138, 1, "PERK DIVINO SS") else
        if item.divino then textoRareza(R_MAX, 9, 138, 1, NOMBRE_CAT[cat] .. " DIVINO SS") else texto("SIN RAREZA", 9, 138, 1, C.gris) end
        if cat == "perk" and eq.perk ~= "ninguno" then
            -- texto("PRESTIGIO " .. prestigioDe("perk", eq.perk) .. "/5  SUBE CON REPETIDOS", 9, 148, 1, C.amarillo)
            texto("PRESTIGIO " .. prestigioDe("perk", eq.perk) .. "/" .. K.PRESTIGIO_PERK_MAX .. "  REPETIDOS U ORO", 9, 148, 1, C.amarillo)
        end
    end
end

K.cacheProb = {}
local function textoProb(tc, y)
    -- MaximotOS: las partes no cambian; se arman una vez por cofre (antes tablas nuevas en cada cuadro)
    local partes = K.cacheProb[tc]
    if partes then
        local x = partes.x
        for _, p in ipairs(partes) do
            textoRareza(p[3], x, y, 1, p[1])
            texto(p[2], x + p[4], y, 1, RAREZA[p[3]].col)
            x = x + p[5] + partes.sep
        end
        return
    end
    partes = {}
    K.cacheProb[tc] = partes
    -- con muchas rarezas se usan los nombres cortos (SU, MIT, CEL, SS) para que quepan
    local cuantas = 0
    for i = 1, R_MAX do if (tc.prob[i] or 0) > 0 then cuantas = cuantas + 1 end end
    for i = 1, R_MAX do
        local pr = tc.prob[i] or 0
        if pr > 0 then
            local nombre = (cuantas > 2 and RAREZA[i].corto) or RAREZA[i].n
            partes[#partes + 1] = {nombre, " " .. pr .. "%", i}
        end
    end
    local sep = (#partes > 4) and 6 or 8
    local ancho = 0
    for k, p in ipairs(partes) do ancho = ancho + textoAncho(p[1] .. p[2], 1) + ((k > 1) and sep or 0) end
    local x = math.floor((W - ancho) / 2)
    partes.x, partes.sep = x, sep
    for _, p in ipairs(partes) do
        p[4], p[5] = textoAncho(p[1], 1), textoAncho(p[1] .. p[2], 1)
        textoRareza(p[3], x, y, 1, p[1])
        texto(p[2], x + textoAncho(p[1], 1), y, 1, RAREZA[p[3]].col)
        x = x + textoAncho(p[1] .. p[2], 1) + sep
    end
end

local function dibujarTabCofres()
    -- 5 cofres: 3 arriba y 2 abajo (centrados)
    for k, tc in ipairs(TIPOS_COFRE) do
        local x = 5 + ((k - 1) % 3) * 64   -- (4.0) 6 cofres: 3 y 3 (antes 2 abajo)
        local y = 21 + ((k <= 3) and 0 or 63)
        local cxp = x + 30
        local sel = lob.cofreSel == k and lob.foco == "contenido"
        local puede = puedeAbrir(tc)
        panel(x, y, 61, 59, sel and C.amarillo or C.oscuro)
        texto(tc.nombre, cxp - math.floor(textoAncho(tc.nombre, 1) / 2), y + 4, 1, tc.col)
        -- brillo detras
        color(tc.col, 0.18 + ((k >= 4) and 0.1 * math.sin(tiempo * 4) or 0))
        love.graphics.circle("fill", cxp, y + 28, 14)
        local brinco = (sel and puede) and math.abs(math.sin(tiempo * 4)) * 3 or 0
        dibujarCofreTipo(tc, cxp, y + 28 - brinco, 3)
        local x = x - 16
        -- costo
        local costoTxt, cx
        if tc.ds then   -- (4.0) se paga con DOOMSITA
            costoTxt = "12"
            cx = x + 46 - math.floor((10 + textoAncho(costoTxt, 1)) / 2)
            V3.dibujarDoomsita(cx + 3, y + 48, tiempo)
        elseif tc.llaves > 0 then
            costoTxt = tostring(tc.llaves)
            cx = x + 46 - math.floor((10 + textoAncho(costoTxt, 1)) / 2)
            love.graphics.setColor(1, 1, 1); love.graphics.draw(SPR.llave, cx, y + 46)
        else
            costoTxt = tostring(tc.oro)
            cx = x + 46 - math.floor((10 + textoAncho(costoTxt, 1)) / 2)
            moneda(cx + 3, y + 48)
        end
        texto(costoTxt, cx + 10, y + 46, 1, puede and C.amarillo or C.rojo)
    end
    local tcSel = TIPOS_COFRE[lob.cofreSel]
    -- local conPerk = tcSel.perkDivino and not save.tiene.perk.criogeno
    local conPerk = tcSel.perkDivino and #divinosQueFaltan() > 0
    textoProb(tcSel, conPerk and 146 or 150)
    if conPerk then
        -- local s = "+ PERK DIVINO " .. tcSel.perkDivino .. "%"
        local s = "+ DIVINO SS " .. tcSel.perkDivino .. "%"
        textoRareza(R_MAX, math.floor((W - textoAncho(s, 1)) / 2), 153, 1, s)
    end
end

local function dibujarCofreAbierto()
    color(C.fondo, 0.93); love.graphics.rectangle("fill", 0, 0, W, H)
    local tc = cofre.tc or TIPOS_COFRE[1]
    local p = cofre.premio
    local r = p and p.rareza
    local sacudir = 0
    if cofre.t < 1.2 then
        sacudir = math.sin(cofre.t * 60) * 2 * (1.2 - cofre.t)
        textoCentro("COFRE " .. tc.nombre, 30, 2, tc.col)
    end
    -- rayos de la rareza
    if cofre.t >= 1.2 and r then
        local col = RAREZA[r].col
        for k = 0, 11 do
            local a = k * math.pi / 6 + tiempo * ((r >= R_UNICO) and (0.5 + r * 0.25) or 0.5)
            if RAREZA[r].divino then color(DORADO[(k + math.floor(tiempo * 6)) % #DORADO + 1], 0.45)
            else color(RAREZA[r].arco and ARCOIRIS[k % 6 + 1] or col, 0.35) end
            love.graphics.polygon("fill", W / 2, 70, W / 2 + math.cos(a) * 80, 70 + math.sin(a) * 80,
                W / 2 + math.cos(a + 0.18) * 80, 70 + math.sin(a + 0.18) * 80)
        end
    end
    -- varios cofres a la vez: la lista de todo lo que salio
    if cofre.varios and cofre.t >= 1.2 then
        color(C.fondo, 0.8); love.graphics.rectangle("fill", 0, 0, W, H)
        textoCentro(#cofre.varios .. " COFRES " .. tc.nombre, 6, 2, tc.col)
        local TIPO = {nuevo = "NUEVO!", mejora = "SUBIO!", fragmento = "REPETIDO", fragPrestigio = "REPETIDO",
            prestigio = "PRESTIGIO!", prestigioPerk = "PRESTIGIO!", maximo = "+ORO", fusion = "FUSION!"}
        for i, p in ipairs(cofre.varios) do
            local y = 26 + (i - 1) * 15
            local r = p.rareza
            panel(8, y, 184, 13, r and RAREZA[r].col or C.oscuro)
            if p.cat == "nave" then dibujarSprite(SPR[p.id], 17, y + 6)
            else dibujarIcono(p.cat, p.id, 17, y + 6, 1) end
            texto(nombreEvo(p.cat, p.id), 27, y + 4, 1, r and RAREZA[r].col or C.blanco)
            if r then textoRareza(r, 100, y + 4, 1, RAREZA[r].corto or RAREZA[r].n) end
            local s = TIPO[p.tipo] or ""
            if p.listo then s = "FUSIONAR!" end
            local col = (p.tipo == "nuevo" or p.listo) and C.verde or ((p.tipo == "fragmento" or p.tipo == "fragPrestigio") and C.gris or C.amarillo)
            texto(s, 188 - textoAncho(s, 1), y + 4, 1, col)
        end
        botones({{"A", "LISTO"}}, 186)
        return
    end
    dibujarCofreTipo(tc, W / 2 + sacudir, 72, 4)
    if cofre.t < 1.2 then return end
    if not p then
        panel(20, 120, 160, 40, C.verde)
        textoCentro("YA TIENES TODO!", 128, 1, C.verde)
        botones({{"A", "LISTO"}}, 186)
        return
    end
    local item = CATALOGO[p.cat][p.id]
    if p.cat == "nave" then dibujarSprite(SPR[p.id], W / 2, 52)
    else dibujarIcono(p.cat, p.id, W / 2, 38 + math.floor(math.sin(tiempo * 3) * 2), 3) end   -- flota arriba del cofre
    local colPanel = r and RAREZA[r].col or C.amarillo
    panel(12, 112, 176, 62, colPanel)
    local titulo
    if p.tipo == "nuevo" then
        titulo = ((p.cat == "nave" or p.cat == "municion" or p.cat == "armadura") and "NUEVA " or "NUEVO ") .. NOMBRE_CAT[p.cat] .. "!"
    elseif p.tipo == "mejora" then titulo = "SUBIO DE RAREZA!"
    elseif p.tipo == "fusion" then titulo = "FUSION! " .. (p.necesita or 3) .. " REPETIDOS"
    elseif p.tipo == "fragmento" then titulo = "REPETIDO +1 FRAGMENTO"
    elseif p.tipo == "prestigio" then titulo = "PRESTIGIO " .. p.prestigio .. "! EVOLUCIONA"
    elseif p.tipo == "fragPrestigio" then titulo = "REPETIDO +1 PRESTIGIO"
    elseif p.tipo == "prestigioPerk" then titulo = "PERK REPETIDO! PRESTIGIO " .. p.prestigio
    else titulo = "YA ES DIVINO SS! +" .. (p.oro or 0) .. " ORO" end
    textoCentro(titulo, 116, 1, C.amarillo)
    textoCentro(nombreEvo(p.cat, p.id), 126, 2, r and RAREZA[r].col or C.blanco)
    if r then
        local s = "RAREZA "
        local w = textoAncho(s, 1) + textoAncho(RAREZA[r].n, 1)
        local x = math.floor((W - w) / 2)
        texto(s, x, 141, 1, C.gris)
        textoRareza(r, x + textoAncho(s, 1), 141, 1)
        if p.tipo == "fragmento" then
            -- textoCentro("FRAGMENTOS " .. p.frag .. "/" .. (p.necesita or 3), 151, 1, C.gris)
            if p.listo then
                textoCentro("REPETIDOS " .. p.frag .. "/" .. (p.necesita or 3) .. " - VE A FUSIONAR!", 151, 1, C.verde)
            else
                textoCentro("REPETIDOS " .. p.frag .. "/" .. (p.necesita or 3), 151, 1, C.gris)
            end
        elseif p.tipo == "fragPrestigio" then
            -- textoCentro("PRESTIGIO " .. prestigioDe(p.cat, p.id) .. "/10  REPETIDOS " .. p.frag .. "/" .. p.necesita, 151, 1, C.amarillo)
            textoCentro("PRESTIGIO " .. prestigioDe(p.cat, p.id) .. "/" .. K.PRESTIGIO_MAX .. "  REPETIDOS " .. p.frag .. "/" .. p.necesita, 151, 1, C.amarillo)
        elseif p.tipo == "prestigio" then
            -- textoCentro("+12% DANO, +1 BALA CADA 3 NIVELES", 151, 1, C.amarillo)
            -- MaximotOS: si el arma llega a P5 o P15 se avisa que EVOLUCIONO
            if p.cat == "canon" and (p.prestigio == K.EVO_P1 or p.prestigio == K.EVO_P2) then
                textoCentro("EVOLUCIONO! " .. (K.descEvo(p.cat, p.id) or ""), 151, 1, C.amarillo)
            else
                textoCentro("+12% DANO, +1 BALA CADA 3 NIVELES", 151, 1, C.amarillo)
            end
        elseif p.tipo == "prestigioPerk" then
            -- textoCentro("PRESTIGIO " .. p.prestigio .. "/5: PERK MAS FUERTE", 151, 1, C.amarillo)
            textoCentro("PRESTIGIO " .. p.prestigio .. "/" .. K.PRESTIGIO_PERK_MAX .. ": PERK MAS FUERTE", 151, 1, C.amarillo)
        elseif r >= R_UNICO then
            -- textoCentro("PODER: " .. item.unico, 151, 1, C.rosa)
            textoCentro("PODER: " .. (item.unico or item.desc), 151, 1, C.rosa)   -- naves y municiones divinas no tienen "unico"
        else
            textoCentro(item.desc, 151, 1, C.gris)
        end
        if math.floor(tiempo * 4) % 2 == 0 then
            if RAREZA[r].divino then
                local s = "DIVINO SS!"
                textoRareza(r, math.floor((W - textoAncho(s, 3)) / 2), 20, 3, s)
            elseif r > R_UNICO then
                textoCentro(RAREZA[r].n .. "!", 20, 3, RAREZA[r].col)
            elseif r == R_UNICO then
                textoArcoiris("S UNICO!", 20, 3, true)
            end
        end
    else
        textoCentro(item.desc, 144, 1, C.gris)
        -- if p.tipo == "prestigioPerk" then textoCentro("PRESTIGIO " .. p.prestigio .. "/5: PERK MAS FUERTE", 153, 1, C.amarillo) end
        if p.tipo == "prestigioPerk" then textoCentro("PRESTIGIO " .. p.prestigio .. "/" .. K.PRESTIGIO_PERK_MAX .. ": PERK MAS FUERTE", 153, 1, C.amarillo) end
    end
    textoCentro("EQUIPALO EN LA PESTANA EQUIPO", 162, 1, C.gris)
    botones({{"A", "LISTO"}}, 186)
end

-- MaximotOS: TALENTOS como lista que se desplaza: muchos niveles, talentos nuevos y naves a la venta
local function dibujarTabTalentos()
    local l = K.listaTienda()
    lob.talentoSel = math.max(1, math.min(#l, lob.talentoSel))
    local VIS, ALTO, Y0 = 7, 18, 28
    local ini = math.max(0, math.min(#l - VIS, lob.talentoSel - 4))
    textoCentro("MEJORAS PARA SIEMPRE CON ORO", 20, 1, C.gris)
    for v = 1, math.min(VIS, #l) do
        local k = ini + v
        local it = l[k]
        local y = Y0 + (v - 1) * ALTO
        local sel = lob.talentoSel == k and lob.foco == "contenido"
        panel(4, y, 192, ALTO - 1, sel and C.amarillo or C.oscuro)
        if it.tal then
            local t = it.tal
            local nv = math.min(t.max, save.talentos[t.id] or 0)
            texto(t.nombre, 8, y + 2, 1, t.col)
            local s = "NV " .. nv .. "/" .. t.max
            texto(s, 192 - textoAncho(s, 1), y + 2, 1, (nv >= t.max) and C.verde or C.gris)
            -- despues del "corte" cada nivel da un poco menos (se muestra lo que da el siguiente)
            local d = (t.desc2 and nv >= (t.corte or t.max)) and t.desc2 or t.desc
            texto(d, 8, y + 9, 1, C.blanco)
            if nv >= t.max then
                texto("MAXIMO", 192 - textoAncho("MAXIMO", 1), y + 9, 1, C.verde)
            else
                local costo = tostring(costoTalento(t))
                local cx = 192 - textoAncho(costo, 1)
                moneda(cx - 5, y + 11)
                texto(costo, cx, y + 9, 1, (save.oro >= costoTalento(t)) and C.amarillo or C.rojo)
            end
            -- barrita de progreso
            color(C.oscuro); love.graphics.rectangle("fill", 8, y + ALTO - 3, 184, 1)
            color(t.col); love.graphics.rectangle("fill", 8, y + ALTO - 3, 184 * nv / t.max, 1)
        elseif it.canon then
            -- MaximotOS (dic 2026): arma nueva a la venta
            local cn = CANONES[it.canon]
            dibujarIcono("canon", it.canon, 13, y + 8, 1)
            texto("ARMA " .. cn.nombre, 22, y + 2, 1, C.naranja)
            texto(cn.desc, 22, y + 9, 1, C.blanco)
            local costo = tostring(it.precio)
            local cx = 192 - textoAncho(costo, 1)
            moneda(cx - 5, y + 4)
            texto(costo, cx, y + 2, 1, (save.oro >= it.precio) and C.amarillo or C.rojo)
        else
            local nave = NAVES[it.nave]
            dibujarSprite(SPR[it.nave] or SPR.maximot, 13, y + 8)
            texto("NAVE " .. nave.nombre, 22, y + 2, 1, C.cian)
            texto(nave.desc, 22, y + 9, 1, C.blanco)
            if it.ds then V3.precioDS(it, y) else   -- (3.0) la nave HORIZONTE se compra con DOOMSITA
            local costo = tostring(it.precio)
            local cx = 192 - textoAncho(costo, 1)
            moneda(cx - 5, y + 4)
            texto(costo, cx, y + 2, 1, (save.oro >= it.precio) and C.amarillo or C.rojo)
            end
        end
    end
    -- flechitas si hay mas arriba o abajo
    if ini > 0 then color(C.amarillo); love.graphics.polygon("fill", 196, 23, 193, 27, 199, 27) end
    if ini + VIS < #l then color(C.amarillo); love.graphics.polygon("fill", 196, 159, 193, 155, 199, 155) end
    -- aviso de nave comprada
    if K.compra and K.compra.canon then
        K.dibujarArmaComprada()   -- MaximotOS (dic 2026): aviso de arma comprada
    elseif K.compra then
        local nave = NAVES[K.compra.nave]
        color(C.fondo, 0.85); love.graphics.rectangle("fill", 0, 18, W, 152)
        panel(30, 50, 140, 70, C.cian)
        textoArcoiris("NAVE NUEVA!", 56, 2, true)
        love.graphics.setColor(1, 1, 1)
        local im = SPR[K.compra.nave] or SPR.maximot
        love.graphics.draw(im, W / 2, 85 + math.sin(tiempo * 3) * 2, 0, 3, 3, im:getWidth() / 2, im:getHeight() / 2)
        textoCentro(nave.nombre, 100, 1, C.cian)
        textoCentro("EQUIPALA EN EQUIPO", 110, 1, C.gris)
    end
end

-- antes: talentos en cuadricula de 2 x 3
-- local function dibujarTabTalentos()
--     textoCentro("MEJORAS PERMANENTES CON ORO", 21, 1, C.gris)
--     for k, t in ipairs(TALENTOS) do
--         local cx = (k % 2 == 1) and 6 or 102
--         local cy = 30 + math.floor((k - 1) / 2) * 43
--         local sel = lob.talentoSel == k and lob.foco == "contenido"
--         local nv = save.talentos[t.id] or 0
--         panel(cx, cy, 92, 40, sel and C.amarillo or C.oscuro)
--         texto(t.nombre, cx + 5, cy + 4, 1, t.col)
--         -- pips de nivel
--         for p = 1, t.max do
--             color((p <= nv) and t.col or C.oscuro)
--             love.graphics.rectangle("fill", cx + 5 + (p - 1) * 7, cy + 12, 5, 3)
--         end
--         texto(t.desc, cx + 5, cy + 19, 1, C.blanco)
--         if nv >= t.max then
--             texto("MAXIMO", cx + 5, cy + 30, 1, C.verde)
--         else
--             local costo = costoTalento(t)
--             moneda(cx + 8, cy + 32)
--             texto(costo, cx + 14, cy + 30, 1, (save.oro >= costo) and C.amarillo or C.rojo)
--         end
--     end
-- end

local function dibujarTabAjustes()
    if MENU3.tabAjustes then MENU3.tabAjustes(); return end   -- (menu) la version nueva; lo de abajo es (antes)
    textoArcoiris("MAXIMOTOS", 26, 2, true)
    local ops = {"SONIDO: " .. (save.sonido and "SI" or "NO"), "MUSICA: " .. (save.musica and "SI" or "NO"), "COMO JUGAR", "SALIR DEL JUEGO"}
    for k, op in ipairs(ops) do
        local sel = lob.ajusteSel == k and lob.foco == "contenido"
        panel(40, 46 + (k - 1) * 20, 120, 16, sel and C.amarillo or C.oscuro)
        textoCentro(op, 51 + (k - 1) * 20, 1, sel and C.amarillo or C.blanco)
    end
    -- textoCentro("GALAXIA MAXIMOT", 132, 1, C.gris)
    textoCentro("GALAXIA INFINITA", 132, 1, C.gris)   -- MaximotOS: nombre nuevo (Maximo lo pidio)
    textoCentro("HECHO PARA MAXIMOTOS", 142, 1, C.gris)
end

local function dibujarAyuda()
    color(C.fondo, 0.95); love.graphics.rectangle("fill", 0, 0, W, H)
    textoCentro("COMO JUGAR", 10, 2, C.amarillo)
    -- (2.0) se agrego el boton del IMPULSO y las novedades de la 2.0
    local lineas = usaTeclado and {
        {"WASD / FLECHAS", "MOVER"}, {"ESPACIO / J", "DISPARAR / ACEPTAR"}, {"SHIFT / K", "BOMBA"},
        {"C", "IMPULSO"},
        {"ESC / BORRAR", "ATRAS / PAUSA"}, {"ENTER", "JUGAR / PAUSA"}, {"Q   E", "CAMBIAR PESTANA"}, {"F11", "PANTALLA COMPLETA"},
    } or {
        {"CRUCETA O STICK", "MOVER"}, {"A", "DISPARAR / ACEPTAR"}, {"B", "BOMBA / ATRAS"},
        {"X / Y", "IMPULSO"},
        {"START", "PAUSA"}, {"L1 R1", "CAMBIAR PESTANA"}, {"SELECT+START", "SALIR"},
    }
    for k, l in ipairs(lineas) do
        -- texto(l[1], 12, 30 + (k - 1) * 10, 1, C.amarillo)   (antes)
        -- texto(l[2], 90, 30 + (k - 1) * 10, 1, C.blanco)   (antes)
        texto(l[1], 12, 28 + (k - 1) * 9, 1, C.amarillo)
        texto(l[2], 90, 28 + (k - 1) * 9, 1, C.blanco)
    end
    --[[ (antes)
    local tips = {
        "SUBE DE NIVEL Y ELIGE MEJORAS",
        "LOS JEFES DAN LLAVES PARA COFRES",
        "EL ORO COMPRA TALENTOS PARA SIEMPRE",
        "EQUIPA LO NUEVO EN EQUIPO",
        "GANA EL PLANETA 15: SE ABRE EL MUNDO 2",   -- MaximotOS (dic 2026)
    }
    for k, t in ipairs(tips) do textoCentro(t, 104 + (k - 1) * 11, 1, C.gris) end
    ]]
    local tips = {
        "SUBE DE NIVEL Y ELIGE MEJORAS",
        "LOS JEFES DAN LLAVES PARA COFRES",
        "EL ORO COMPRA TALENTOS PARA SIEMPRE",
        "GANA EL PLANETA 15: SE ABRE EL MUNDO 2",   -- MaximotOS (dic 2026)
    }
    for k, t in ipairs(tips) do textoCentro(t, 104 + (k - 1) * 9, 1, C.gris) end
    -- (2.0) que hay de nuevo
    -- textoCentro("NUEVO EN LA 2.0", 142, 1, C.amarillo)   (antes)
    -- textoCentro("IMPULSO - OBJETO CRONO - MEJORA TORMENTA", 151, 1, C.cian)   (antes)
    -- textoCentro("Y EL COMETA DE LA SUERTE!", 160, 1, C.cian)   (antes)
    -- textoCentro("NUEVO EN LA 3.0: !! DOOMSDAY !!", 140, 1, C.rojo)   -- (3.0)   (antes)
    --[[ (antes)
    textoCentro("NUEVO: LOGROS, TEXTURAS Y DOOMSDAY!", 140, 1, C.rojo)   -- (logros) (texturas)
    textoCentro("AGUJERO NEGRO, NODRIZA Y EL REY DEL FIN", 149, 1, C.cian)
    -- textoCentro("NAVE HORIZONTE - NOVA - PUNTOS X2", 158, 1, C.cian)   (antes)
    textoCentro("DOOMSITA: COMPRA LA NAVE HORIZONTE", 158, 1, C.cian)   -- (3.0)
    textoCentro("RELAMPAGO - ANILLO - FAMA - LLUVIA DE ORO", 167, 1, C.cian)
    textoCentro("Y MAS: CAZADOR, SUPER IMAN, NAVE GUARDIAN", 176, 1, C.verde)   -- (3.0)
    ]]
    textoCentro("NUEVO 4.0: CHOQUE DE PLANETAS!", 140, 1, C.naranja)   -- (4.0)
    textoCentro("FORJA: EN AJUSTES, TALENTOS Y PAUSA", 149, 1, C.cian)
    textoCentro("JUNTA CHATARRA Y DOOMSITA EN LA PARTIDA", 158, 1, C.cian)
    textoCentro("L1 USA LO QUE FABRICAS. R1 + L1 LO CAMBIA", 167, 1, C.cian)
    textoCentro("COFRES NUEVOS Y LA NAVE METEORA", 176, 1, C.verde)
    botones({{"A", "VOLVER"}}, 184)
end

-- que hace cada boton en cada pestana del menu
local AYUDA_TAB = {
    -- JUGAR = {{"+", "CAPITULO"}, {"A", "JUGAR"}, {"L1/R1", "MENU"}},
    JUGAR = {{"+", "CAPITULO"}, {"A", "JUGAR"}, {"Y", "DIFICIL"}},
    -- EQUIPO = {{"+", "ELEGIR"}, {"A", "CAMBIAR"}, {"START", "JUGAR"}},
    EQUIPO = {{"+", "ELEGIR"}, {"A", "CAMBIAR"}, {"Y", "FUSIONAR"}},
    -- COFRES = {{"+", "ELEGIR"}, {"A", "ABRIR"}, {"START", "JUGAR"}},
    COFRES = {{"+", "ELEGIR"}, {"A", "ABRIR"}, {"Y", "ABRIR TODOS"}},
    -- TALENTOS = {{"+", "ELEGIR"}, {"A", "COMPRAR"}, {"START", "JUGAR"}},   (antes)
    TALENTOS = {{"+", "ELEGIR"}, {"A", "COMPRAR"}, {"Y", "FORJA"}},   -- (4.0)   -- (izq/der salta de 5 en 5)
    -- AJUSTES = {{"+", "ELEGIR"}, {"A", "CAMBIAR"}, {"START", "JUGAR"}},
    AJUSTES = {{"+", "ELEGIR"}, {"A", "CAMBIAR"}, {"Y", "LOGROS"}},
}

-- pantalla FUSIONAR: tus armas y armaduras, sus repetidos y lo que cuesta subirlas
-- MaximotOS: pantalla de LOGROS (en AJUSTES con el boton Y)
local function dibujarLogros()
    color(C.fondo, 0.96); love.graphics.rectangle("fill", 0, 0, W, H)
    local hechos = 0
    for _, L in ipairs(LOGROS) do if save.logros[L.id] then hechos = hechos + 1 end end
    textoArcoiris("LOGROS", 4, 2, true)
    -- textoCentro(hechos .. " DE " .. #LOGROS .. "   MEJOR COMBO " .. save.cuenta.mejorCombo, 20, 1, C.gris)   (antes)
    textoCentro(hechos .. " DE " .. #LOGROS .. "  COMBO " .. save.cuenta.mejorCombo .. "  DOOMSDAY " .. (save.cuenta.doomsday or 0) .. "  DOOMSITA " .. (save.cuenta.doomsita or 0), 19, 1, C.gris)   -- (3.0)
    for i, L in ipairs(LOGROS) do
        -- local y = 30 + (i - 1) * 13   (antes)
        -- local y = 27 + (i - 1) * 10   (antes)
        local y = 27 + math.floor((i - 1) * 8.5)   -- (3.0) mas juntos: ahora son 18 logros
        local ok = save.logros[L.id]
        -- panel(8, y, 184, 12, ok and C.verde or C.oscuro)   (antes)
        panel(8, y, 184, 8, ok and C.verde or C.oscuro)
        texto(ok and "OK" or "--", 12, y + 2, 1, ok and C.verde or C.gris)
        texto(L.nombre, 28, y + 2, 1, ok and C.blanco or C.gris)
        -- local s = L.llaves and ("+" .. L.llaves .. " LLAVES") or ("+" .. L.premio .. " ORO")   (antes: texto nuevo cada cuadro)
        local s = L.v3s or (L.llaves and ("+" .. L.llaves .. " LLAVES") or ("+" .. L.premio .. " ORO"))
        L.v3s = s   -- (3.0) se arma una sola vez
        texto(s, 188 - textoAncho(s, 1), y + 2, 1, ok and C.amarillo or C.oscuro)
    end
    botones({{"B", "VOLVER"}}, 182)
end

local function dibujarFusion()
    color(C.fondo, 0.94)
    love.graphics.rectangle("fill", 0, 0, W, H)
    textoArcoiris("FUSIONAR", 5, 2, true)
    moneda(78, 24); texto(save.oro .. " ORO", 86, 22, 1, C.amarillo)
    local l = listaFusion()
    -- antes (sin desplazar, solo armas y armaduras):
    -- for i, it in ipairs(l) do
    --     local y = 33 + (i - 1) * 14
    --     local sel = i == lob.fusionSel
    --     local r, f, n, costo = infoFusion(it)
    --     panel(6, y, 188, 12, sel and C.amarillo or C.oscuro)
    --     dibujarIcono(it.cat, it.id, 14, y + 6, 1)
    --     texto(CATALOGO[it.cat][it.id].nombre, 22, y + 3, 1, sel and C.amarillo or C.blanco)
    --     textoRareza(r, 86, y + 3, 1, RAREZA[r].corto or RAREZA[r].n)
    --     local s, col
    --     if r >= R_MAX then s, col = "MAXIMO", C.gris
    --     elseif f >= n then s, col = "LISTO! " .. f .. "/" .. n, C.verde
    --     else s, col = f .. "/" .. n .. "  " .. costo .. " ORO", (save.oro >= costo) and C.amarillo or C.rojo end
    --     texto(s, 189 - textoAncho(s, 1), y + 3, 1, col)
    -- end
    -- MaximotOS: lista que se desplaza (9 a la vez); lo que ya es DIVINO SS (y los perks) sube de PRESTIGIO con oro
    lob.fusionSel = math.max(1, math.min(#l, lob.fusionSel or 1))
    local VIS = 9
    local ini = math.max(0, math.min(#l - VIS, lob.fusionSel - 5))
    for v = 1, math.min(VIS, #l) do
        local i = ini + v
        local it = l[i]
        local y = 33 + (v - 1) * 14
        local sel = i == lob.fusionSel
        local r, f, n, costo = infoFusion(it)
        panel(6, y, 188, 12, sel and C.amarillo or C.oscuro)
        dibujarIcono(it.cat, it.id, 14, y + 6, 1)
        texto(CATALOGO[it.cat][it.id].nombre, 22, y + 3, 1, sel and C.amarillo or C.blanco)
        if it.cat == "perk" then texto("PERK", 82, y + 3, 1, C.morado)
        else textoRareza(r, 86, y + 3, 1, RAREZA[r].corto or RAREZA[r].n) end
        local s, col
        if r >= R_MAX then
            local pr, maxp, _, _, cp = K.infoPres(it)
            if pr >= maxp then s, col = "P" .. pr .. " MAXIMO", C.gris
            else s, col = "P" .. pr .. "  " .. cp .. " ORO", (save.oro >= cp) and C.amarillo or C.rojo end
        elseif f >= n then s, col = "LISTO! " .. f .. "/" .. n, C.verde
        else s, col = f .. "/" .. n .. "  " .. costo .. " ORO", (save.oro >= costo) and C.amarillo or C.rojo end
        texto(s, 189 - textoAncho(s, 1), y + 3, 1, col)
    end
    if ini > 0 then color(C.amarillo); love.graphics.polygon("fill", 197, 29, 194, 32, 200, 32) end
    if ini + VIS < #l then color(C.amarillo); love.graphics.polygon("fill", 197, 163, 194, 160, 200, 160) end
    local it = l[lob.fusionSel]
    if it then
        -- local r = rarezaDe(it.cat, it.id)
        local r = rarezaDe(it.cat, it.id) or R_MAX
        if r < R_MAX then
            local s1, s2 = RAREZA[r].n .. "  >  ", RAREZA[r + 1].n
            local x = math.floor((W - textoAncho(s1 .. s2, 1)) / 2)
            textoRareza(r, x, 166, 1, s1)
            textoRareza(r + 1, x + textoAncho(s1, 1), 166, 1, s2)
        else
            -- MaximotOS: siguiente prestigio, y si el arma va a EVOLUCIONAR se avisa
            local pr, maxp = K.infoPres(it)
            if pr < maxp then
                local s = "PRESTIGIO " .. pr .. " > " .. (pr + 1)
                if it.cat == "canon" and K.EVO_CANON[it.id] and (pr + 1 == K.EVO_P1 or pr + 1 == K.EVO_P2) then
                    s = s .. "  EVOLUCIONA A " .. K.EVO_CANON[it.id][K.etapaEvo(pr + 1)] .. "!"
                end
                textoCentro(s, 166, 1, C.amarillo)
            end
        end
    end
    local fa = lob.fusionAnim
    -- if not fa then botones({{"+", "ELEGIR"}, {"A", "FUSIONAR"}, {"B", "VOLVER"}}, 180) end
    if not fa then botones({{"+", "ELEGIR"}, {"A", "SUBIR"}, {"B", "VOLVER"}}, 180) end
    -- la fusion recien hecha
    if fa then
        color(C.fondo, 0.7); love.graphics.rectangle("fill", 0, 0, W, H)
        for k = 0, 11 do
            local a = k * math.pi / 6 + tiempo * 1.5
            if RAREZA[fa.r].divino then color(DORADO[(k + math.floor(tiempo * 6)) % #DORADO + 1], 0.45)
            else color(RAREZA[fa.r].col, 0.35) end
            love.graphics.polygon("fill", W / 2, 90, W / 2 + math.cos(a) * 90, 90 + math.sin(a) * 90,
                W / 2 + math.cos(a + 0.18) * 90, 90 + math.sin(a + 0.18) * 90)
        end
        dibujarIcono(fa.cat, fa.id, W / 2, 80 + math.floor(math.sin(tiempo * 3) * 2), 4)
        panel(25, 112, 150, 40, RAREZA[fa.r].col)
        if fa.pres then
            -- MaximotOS: prestigio comprado con oro (si llega a P5 o P15 el arma evoluciona)
            local evo = fa.cat == "canon" and (fa.pres == K.EVO_P1 or fa.pres == K.EVO_P2)
            textoArcoiris(evo and "EVOLUCION!" or "PRESTIGIO!", 117, 2, true)
            textoCentro(nombreEvo(fa.cat, fa.id) .. "  P" .. fa.pres, 138, 1, C.amarillo)
        else
        textoArcoiris("FUSION!", 117, 2, true)
        local s = CATALOGO[fa.cat][fa.id].nombre .. " AHORA ES "
        local w = textoAncho(s, 1) + textoAncho(RAREZA[fa.r].n, 1)
        texto(s, math.floor((W - w) / 2), 138, 1, C.blanco)
        textoRareza(fa.r, math.floor((W - w) / 2) + textoAncho(s, 1), 138, 1)
        end
        botones({{"A", "LISTO"}}, 180)
    end
end

local function dibujarLobby()
    MENU3.fondoLobby()   -- (menu) estrellas fugaces
    local tab = TABS[lob.tab]
    if tab == "JUGAR" then dibujarTabJugar()
    elseif tab == "EQUIPO" then dibujarTabEquipo()
    elseif tab == "TALENTOS" then dibujarTabTalentos()
    elseif tab == "COFRES" then dibujarTabCofres()
    elseif tab == "AJUSTES" then dibujarTabAjustes() end
    dibujarBarraSuperior()
    if lob.foco == "barra" then
        botones({{"+", "PESTANA"}, {"A", "ENTRAR"}, {"START", "JUGAR"}}, 160)
    else
        botones(AYUDA_TAB[tab], 160)
    end
    dibujarBarraInferior()
    if cofre then dibujarCofreAbierto() end
    if lob.ayuda then dibujarAyuda() end
    if lob.fusion then dibujarFusion() end
    if lob.logros then dibujarLogros() end
end

local function dibujarMejora()
    color(C.fondo, 0.75)
    love.graphics.rectangle("fill", 0, 0, W, H)
    textoArcoiris("SUBISTE DE NIVEL!", 22, 2, true)
    textoCentro("NIVEL " .. j.nivel .. "  ELIGE UNA MEJORA", 42, 1, C.blanco)
    for i, mj in ipairs(mejoraOpciones) do
        local y = 56 + (i - 1) * 38
        local sel = i == mejoraSel
        panel(15, y, 170, 32, sel and mj.col or C.oscuro)
        local actual = j.m[mj.id]
        local nombre = mj.nombre
        if actual and mj.max < 99 then nombre = nombre .. "  " .. actual .. "/" .. mj.max end
        texto(nombre, 22, y + 7, 1, sel and mj.col or C.blanco)
        texto(mj.desc, 22, y + 19, 1, C.gris)
        if mj.evo then
            textoRareza(R_MAX, 183 - textoAncho("EVOLUCION", 1), y + 7, 1, "EVOLUCION")
        elseif mj.pres then
            texto("PRESTIGIO", 183 - textoAncho("PRESTIGIO", 1), y + 7, 1, C.amarillo)
        end
        if mj.rara then
            local et = (mj.rara < 0.1) and "MUY RARA" or "RARA"
            texto(et, 183 - textoAncho(et, 1), y + 7, 1, (mj.rara < 0.1) and ARCOIRIS[math.floor(tiempo * 8) % 6 + 1] or C.verde)
        end
        if sel then texto(">", 17, y + 7, 1, mj.col) end
    end
    if mejoraEspera <= 0 then botones({{"+", "MOVER"}, {"A", "ELEGIR"}}, 176) end
end

-- ------------------------------------------------------------------ final del juego con creditos
local HISTORIA = {
    {"EL REY ALIEN CAYO!", C.amarillo, 2},
    {"VENCISTE SUS 4 FASES", C.naranja},   -- MaximotOS
    {""},
    -- {"LOS 10 PLANETAS VUELVEN A SER LIBRES", C.blanco},
    {"LOS " .. NIVELES_MAX .. " PLANETAS VUELVEN A SER LIBRES", C.blanco},
    {"Y LAS ESTRELLAS BRILLAN OTRA VEZ.", C.blanco},
    {""},
    -- {"LA GALAXIA MAXIMOT TE DA LAS GRACIAS,", C.cian},
    {"LA GALAXIA INFINITA TE DA LAS GRACIAS,", C.cian},
    {"PILOTO.", C.cian},
    {""}, {""},
    -- {"GALAXIA MAXIMOT", "arcoiris", 2},
    {"GALAXIA INFINITA", "arcoiris", 2},
    {""},
    {"HECHO PARA MAXIMOTOS", C.gris},
    {""},
    {"DISENO DEL JUEGO", C.amarillo},
    {"TUS IDEAS + CLAUDE", C.blanco},
    {""},
    {"NAVES", C.amarillo},
    {"MAXIMOT  HALCON  TORTUGA  FENIX", C.blanco},
    {"TITAN  RAYO  ESCARABAJO  COMETA", C.blanco},
    {"FANTASMA  DRAGON  ESTRELLA  PULSAR", C.blanco},
    {"MANTARRAYA  TORNADO  TRUENO", C.blanco},      -- MaximotOS: naves nuevas
    {"SATELITE  ASTEROIDE  MINERO", C.blanco},
    {""},
    {"JEFES", C.amarillo},
    {"CANGREJOS, MEDUSAS Y CALAVERAS", C.blanco},
    {"Y EL REY ALIEN", C.rosa},
    {""},
    {"MOTOR", C.amarillo},
    {"LOVE 11.5 Y PORTMASTER", C.blanco},
    {""}, {""},
    {"GRACIAS POR JUGAR!", "arcoiris", 2},
}
local ALTO_LINEA = 11

local function dibujarFinal()
    local t = run.finalT
    local y0 = H - t * 14
    local y = y0
    for _, l in ipairs(HISTORIA) do
        local esc = l[3] or 1
        if y > -20 and y < H + 10 and l[1] ~= "" then
            if l[2] == "arcoiris" then textoArcoiris(l[1], y, esc, true)
            else textoCentro(l[1], y, esc, l[2]) end
        end
        y = y + ALTO_LINEA * esc
    end
    -- al terminar los creditos: la nave secreta
    if y < H / 2 then
        local cy = math.max(80, y + 40)
        for k = 1, 3 do
            color(ARCOIRIS[(math.floor(tiempo * 8) + k) % 6 + 1], 0.5)
            love.graphics.circle("line", W / 2, cy, 24 + k * 5 + math.sin(tiempo * 4) * 2)
        end
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(SPR.corona, W / 2, cy + math.sin(tiempo * 2) * 2, 0, 4, 4, SPR.corona:getWidth() / 2, SPR.corona:getHeight() / 2)
        if run.primeraVez then
            textoCentro("NAVE SECRETA DESBLOQUEADA!", cy + 42, 1, C.amarillo)
            textoCentro("CORONA  +3 LLAVES", cy + 52, 1, C.blanco)
        else
            textoCentro("CORONA, LA NAVE DEL CAMPEON", cy + 42, 1, C.amarillo)
        end
    end
    if t > 2 then
        color(C.fondo); love.graphics.rectangle("fill", 0, 184, W, 16)
        if math.floor(tiempo * 2) % 2 == 0 then textoCentro("A CONTINUAR", 189, 1, C.gris) end
    end
end

function love.draw()
    love.graphics.setCanvas(canvas)
    -- love.graphics.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    -- MaximotOS: en la partida se limpia directo con el color del cielo del planeta
    local nPl, colPl = temaFondo()
    if nPl then love.graphics.clear(colPl[1] * 0.12, colPl[2] * 0.12, colPl[3] * 0.16, 1)
    else love.graphics.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1) end
    love.graphics.push("all")
    love.graphics.scale(RES, RES)
    love.graphics.setLineStyle("rough")

    love.graphics.push()
    -- if temblor > 0 then love.graphics.translate(rnd(-2, 2), rnd(-2, 2)) end
    -- MaximotOS: temblor suave segun lo fuerte del golpe (matar un bicho apenas mueve; el jefe y la bomba mas)
    if temblor > 0 then
        local a = math.min(2, 0.4 + temblor * 4)
        love.graphics.translate(math.floor((rnd() * 2 - 1) * a * RES + 0.5) / RES, math.floor((rnd() * 2 - 1) * a * RES + 0.5) / RES)
    end
    dibujarEstrellas()
    if run and (estado == "jugando" or estado == "pausa" or estado == "mejora" or estado == "gameover" or estado == "victoria") then
        dibujarPartida()
    end
    love.graphics.pop()

    if estado == "lobby" then dibujarLobby()
    elseif estado == "final" then dibujarFinal()
    elseif estado == "mejora" then dibujarMejora()
    elseif estado == "pausa" and MENU3.pausa then MENU3.pausa()   -- (menu) la pausa nueva; la de abajo es (antes)
    elseif estado == "pausa" then
        color(C.fondo, 0.7); love.graphics.rectangle("fill", 0, 0, W, H)
        textoCentro("PAUSA", 60, 3, C.amarillo)
        -- local ops = {"SEGUIR", "SALIR AL MENU"}   (antes: tabla nueva en cada cuadro)
        local ops = K.OPS_PAUSA   -- (3.0)
        for i, op in ipairs(ops) do
            local sel = i == pausaSel
            panel(55, 90 + (i - 1) * 20, 90, 16, sel and C.amarillo or C.oscuro)
            textoCentro(op, 95 + (i - 1) * 20, 1, sel and C.amarillo or C.blanco)
        end
        botones({{"A", "OK"}, {"START", "SEGUIR"}}, 176)
    elseif estado == "gameover" or estado == "victoria" then
        color(C.fondo, 0.7); love.graphics.rectangle("fill", 0, 0, W, H)
        if estado == "victoria" then
            textoArcoiris("GANASTE!", 30, 3, true)
            -- textoCentro("COMPLETASTE LOS " .. NIVELES_MAX .. " CAPITULOS", 54, 1, C.blanco)   (antes)
            -- MaximotOS (dic 2026): avisa que se abrio el MUNDO 2, o que lo ganaste
            if run.ganoMundo2 then
                textoCentro("VENCISTE A LA HIDRA DEL VACIO!", 50, 1, C.morado)
                if run.premioMundo2 then textoCentro(run.premioMundo2, 58, 1, C.amarillo) end
            elseif run.abrioMundo2 then
                textoCentro("COMPLETASTE LOS " .. NIVELES_MAX .. " CAPITULOS", 50, 1, C.blanco)
                textoCentro("NUEVO: MUNDO 2 ABIERTO!", 58, 1, (math.floor(tiempo * 4) % 2 == 0) and C.morado or C.rosa)
            else
                textoCentro("COMPLETASTE LOS " .. NIVELES_MAX .. " CAPITULOS", 54, 1, C.blanco)
            end
        else
            textoCentro("FIN DEL JUEGO", 34, 2, C.rojo)
        end
        if run.dificil and estado == "gameover" then textoCentro("MODO DIFICIL  ORO +50%", 56, 1, C.naranja) end   -- MaximotOS
        textoCentro("PUNTOS " .. run.puntos, 68, 1, C.blanco)
        if run.modo == "infinito" then
            local t = math.floor(run.t)
            -- textoCentro(string.format("AGUANTASTE %d:%02d", math.floor(t / 60), t % 60), 78, 1, C.gris)
            -- MaximotOS: oleada a la que llegaste (amarilla si es tu mejor)
            textoCentro(string.format("OLEADA %d   AGUANTASTE %d:%02d", run.tier, math.floor(t / 60), t % 60), 78, 1,
                run.nuevaOleada and C.amarillo or C.gris)
        else
            textoCentro("LLEGASTE AL CAPITULO " .. run.nivel, 78, 1, C.gris)
        end
        textoCentro("NIVEL DE NAVE " .. j.nivel .. "   JEFES " .. run.jefes, 88, 1, C.gris)
        if run.nuevoRecord and math.floor(tiempo * 3) % 2 == 0 then textoCentro("NUEVO RECORD!", 100, 2, C.amarillo) end
        -- recompensas
        -- panel(40, 116, 120, 44, C.amarillo)
        panel(30, 116, 140, ((run.subioCuenta or 0) > 0) and 55 or 44, C.amarillo)
        textoCentro("RECOMPENSAS", 120, 1, C.amarillo)
        moneda(70, 133)
        texto("+" .. (run.oroGanado or 0) .. " ORO", 78, 131, 1, C.amarillo)
        texto("+" .. (run.xpCuenta or 0) .. " EXP DE CUENTA", 62, 141, 1, C.verde)
        if (run.subioCuenta or 0) > 0 then
            -- textoCentro("NIVEL DE CUENTA " .. save.cuentaNivel .. "! +" .. run.subioCuenta .. ((run.subioCuenta == 1) and " LLAVE" or " LLAVES"), 151, 1, C.cian)
            textoCentro("SUBISTE A NIVEL DE CUENTA " .. save.cuentaNivel .. "!", 151, 1, C.cian)
            local ll = run.llavesCuenta or run.subioCuenta
            textoCentro("+" .. ll .. ((ll == 1) and " LLAVE" or " LLAVES") .. "  +" .. (run.oroCuenta or 0) .. " ORO", 161, 1, C.amarillo)
        end
        if finEspera <= 0 then
            if estado == "gameover" and ultimaPartida then
                botones({{"A", "REINTENTAR"}, {"B", "MENU"}}, 178)
            else
                botones({{"A", "CONTINUAR"}}, 178)
            end
        end
    end

    love.graphics.pop()
    love.graphics.setCanvas()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas, offX, offY, 0, escala / RES, escala / RES)
end

-- =====================================================================
-- (3.0) ACTUALIZACION 3.0 "DOOMSDAY" (Maximo pidio "muchas cosas y un evento DOOMSDAY")
--   DOOMSDAY: un AGUJERO NEGRO aparece y jala tu nave, llega un ejercito de INVASORES
--             y una NAVE NODRIZA gigante. Aguanta la cuenta regresiva y ganas un premio enorme
--             y la nave exclusiva HORIZONTE (con su propio mini agujero negro).
--   Ademas:   objetos NOVA y PUNTOS X2, enemigo RELAMPAGO, mejora ANILLO ESTELAR,
--             talento FAMA, LLUVIA DE ORO y 3 logros nuevos.
-- Todo vive en la tabla global V3 (el archivo ya esta en el limite de 200 variables locales).
-- =====================================================================
V3 = V3 or {}
V3.DD_DURACION = 50        -- (3.0) segundos que hay que aguantar
V3.DD_AVISO = 5            -- (3.0) segundos de aviso: 3 del REY DEL FIN y 2 del letrero DOOMSDAY
V3.DD_PREMIO_ORO, V3.DD_PREMIO_NODRIZA, V3.DD_PREMIO_LLAVES = 1500, 1000, 2
V3.PARTS = 32              -- (3.0) chispas que caen al agujero (tope fijo, se reusan)

-- (3.0) nave exclusiva DOOMSDAY (secreta: no sale en cofres; se compra solo con DOOMSITA)
NAVES.horizonte = {nombre = "HORIZONTE", desc = "DOOMSDAY: MINI AGUJERO NEGRO", vel = 105, vidas = 4, dano = 1.3, multi = 2, cad = 0.9,
    iman = 30, secreta = true, doomsday = true}
ORDEN.nave[#ORDEN.nave + 1] = "horizonte"

-- (3.0) objetos nuevos: NOVA (onda que pega a todos cerca), PUNTOS X2 y la MONEDA de la lluvia de oro
OBJ.N = {col = C.rosa,     nombre = "NOVA"}
OBJ.D = {col = C.amarillo, nombre = "PUNTOS X2"}
OBJ.Y = {col = C.amarillo, nombre = ""}
OBJ.Q = {col = C.morado,   nombre = "DOOMSITA"}   -- (3.0) cristal DOOMSITA: solo sale en el DOOMSDAY
V3.PRECIO_DS = 30          -- (3.0) la nave HORIZONTE cuesta 30 DOOMSITA
K.PROB_OBJ[#K.PROB_OBJ + 1] = {"N", 0.007}
K.PROB_OBJ[#K.PROB_OBJ + 1] = {"D", 0.007}
K.ESTADOS_HUD[#K.ESTADOS_HUD + 1] = {"dobleP", "X2", C.amarillo}

-- (3.0) enemigos nuevos: INVASOR (ejercito del Doomsday), RELAMPAGO y la NAVE NODRIZA
DEF.invasor   = {w = 9,  h = 6, vida = 2, puntos = 250,   vel = 30, xp = 1}
DEF.relampago = {w = 9,  h = 6, vida = 3, puntos = 350,   vel = 26, xp = 3}
DEF.nodriza   = {w = 31, h = 9, vida = 1, puntos = 15000, vel = 18, xp = 25}
DEF.reyfin    = {w = 26, h = 26, vida = 1, puntos = 50000, vel = 12, xp = 40}   -- (3.0) EL REY DEL FIN
V3.REY_TIEMPO, V3.REY_ORO, V3.REY_LLAVES = 45, 3000, 3

-- (3.0) mejora nueva dentro de la partida y talento nuevo
MEJORAS[#MEJORAS + 1] = {id = "anillo3", nombre = "ANILLO ESTELAR", desc = "ANILLO DE BALAS CADA POCO", max = 4, col = C.rosa}
TALENTOS[#TALENTOS + 1] = {id = "fama", nombre = "FAMA", desc = "+4% PUNTOS", max = 25, ef1 = 0.04, col = C.rosa, base = 100}
K.TAL.fama = TALENTOS[#TALENTOS]

-- (3.0) logros nuevos
LOGROS[#LOGROS + 1] = {id = "doomsday1", nombre = "SOBREVIVISTE AL DOOMSDAY", llaves = 3,  cond = function(c) return (c.doomsday or 0) >= 1 end}
LOGROS[#LOGROS + 1] = {id = "doomsday5", nombre = "AMO DEL DOOMSDAY",         llaves = 10, cond = function(c) return (c.doomsday or 0) >= 5 end}
LOGROS[#LOGROS + 1] = {id = "nodriza1",  nombre = "CAZA NODRIZAS",            premio = 1000, cond = function(c) return (c.nodrizas or 0) >= 1 end}
LOGROS[#LOGROS + 1] = {id = "reyfin1",   nombre = "VENCISTE AL REY DEL FIN",  llaves = 5,  cond = function(c) return (c.reyes or 0) >= 1 end}

-- ------------------------------------------------------------------ (3.0) sprites y sonido
V3.baseCargar = K.cargarNuevo
function K.cargarNuevo()
    V3.baseCargar()
    SPR.horizonte = crearSprite({".....w.....", "....wmw....", "...wmMmw...", "m.wmGGGmw.m", "mmwmGwGmwmm", "MmmmGGGmmmM",
                                 ".Mm.mmm.mM.", "..M.mMm.M..", "....o.o...."})
    SPR.invasor = crearSprite({"r.......r", "rR.rrr.Rr", "RrrwrwrrR", ".RrrrrrR.", "..RoRoR..", "...o.o..."})
    SPR.relampago = crearSprite({"....y....", "...yYy...", "aayywyyaa", ".AaywyaA.", "..AyYyA..", "...a.a..."})
    SPR.nodriza = crearSprite({
        "..........MMMMMMMMMMM..........",
        "......MMMMmmmmmmmmmmmMMMM......",
        "...MMMmmmmmmmcccccmmmmmmmMMM...",
        ".MMmmmmmmmmmcwwwwwcmmmmmmmmmMM.",
        "MmmmgggggggmmcccccmmgggggggmmmM",
        "MmmgGgGgGgGmmmmmmmmmGgGgGgGgmmM",
        ".MMmmmmmmmmmmmmmmmmmmmmmmmmmMM.",
        "...MMrr.rr.rr.MMM.rr.rr.rr.MM..",
        ".....o..o..o.......o..o..o.....",
    })
    -- sirena que sube y baja
    SFX.sirena = generar(1.0, function(t, p) return cuadrada(520 + 320 * math.sin(p * math.pi * 4), t) end, 0.16)
    -- chispas del agujero negro (se crean una sola vez)
    V3.part = {}
    for i = 1, V3.PARTS do V3.part[i] = {a = rnd() * 6.28, r = 10 + rnd() * 60, v = 1.5 + rnd() * 2, c = (i % 2 == 0) and C.naranja or C.morado} end
end

-- ------------------------------------------------------------------ (3.0) nuevos enemigos
function K.CREAR.invasor(e) e.recarga = 1 + rnd() * 1.5 end
function K.CREAR.relampago(e) e.rt, e.rfase = 0.8, 0 end
function K.CREAR.nodriza(e)
    local nv = dificultad()
    local vida = math.floor((50 + 35 * nv) * (1 + 0.3 * (nv - 1)) * fuerzaJugador() * 0.8)
    e.vida, e.vidaMax, e.vidaIni = vida, vida, nil   -- vidaIni = nil: el SANADOR no la cura
    e.x, e.y, e.entrando, e.recarga, e.hangar = W / 2, -12, true, 2, 4
end
-- INVASOR: baja, se mueve de lado, dispara y al final se lanza hacia abajo
function K.MOV.invasor(e, dtm, dif)
    if e.t > 9 then
        e.y = e.y + e.vel * 2.5 * dtm
        e.x = e.x + ((j.x > e.x) and 25 or -25) * dtm
        return
    end
    if e.y < e.paradaY then e.y = e.y + e.vel * 1.5 * dtm
    else e.x = e.x + math.sin(e.t * 1.5 + e.fase) * 40 * dtm end
    e.recarga = e.recarga - dtm
    if e.recarga <= 0 and e.y > 5 then
        dispararEnemigo(e, anguloAlJugador(e), 60 + dif * 2)
        e.recarga = 2.2
    end
end
-- RELAMPAGO: corre de lado muy rapido, se para y tira 3 balas
function K.MOV.relampago(e, dtm, dif)
    if e.t > 12 then e.y = e.y + e.vel * 3 * dtm; return end
    if e.y < e.paradaY then e.y = e.y + e.vel * 1.5 * dtm; return end
    e.rt = e.rt - dtm
    if e.rfase == 0 then
        e.x = e.x + (e.dirR or 1) * 120 * dtm
        if e.x < 10 or e.x > W - 10 then e.dirR = -(e.dirR or 1) end
        if e.rt <= 0 then e.rfase, e.rt = 1, 0.8 end
    else
        if e.rt <= 0 then
            local a = anguloAlJugador(e)
            for k = -1, 1 do dispararEnemigo(e, a + k * 0.2, 65 + dif * 2) end
            e.rfase, e.rt = 0, 0.5 + rnd() * 0.4
            e.dirR = (rnd() < 0.5) and -1 or 1
        end
    end
end
-- NAVE NODRIZA: entra, se pasea, tira abanicos de balas y suelta invasores de su hangar
function K.MOV.nodriza(e, dtm, dif)
    if e.huye then e.y = e.y - 35 * dtm; e.lanzado = true; return end
    if e.entrando then
        e.y = e.y + 18 * dtm
        if e.y >= 40 then e.entrando = false end
        return
    end
    e.x = math.max(22, math.min(W - 22, W / 2 + math.sin(e.t * 0.5) * 60))
    e.recarga = e.recarga - dtm
    if e.recarga <= 0 then
        for k = -3, 3 do dispararEnemigo(e, math.pi / 2 + k * 0.22, 55 + dif * 2) end
        e.recarga = 2.4
    end
    e.hangar = e.hangar - dtm
    if e.hangar <= 0 then
        e.hangar = 5
        if #enemigos < 40 then
            for k = -1, 1, 2 do
                crearEnemigo("invasor")
                local m = enemigos[#enemigos]
                m.x, m.y, m.dd = e.x + k * 12, e.y + 4, true
            end
        end
    end
end
function K.DIBUJO.invasor(e) dibujarSprite(e.spr, e.x, e.y, K.destelloE(e)) end
function K.DIBUJO.relampago(e)
    if e.rfase == 1 and math.floor(tiempo * 16) % 2 == 0 then
        color(C.amarillo, 0.5); love.graphics.circle("line", e.x, e.y, 7, 12)
    end
    dibujarSprite(e.spr, e.x, e.y, K.destelloE(e))
end
function K.DIBUJO.nodriza(e)
    -- escudo de energia mientras entra
    if e.entrando then color(C.cian, 0.25 + 0.15 * math.sin(tiempo * 10)); love.graphics.ellipse("fill", e.x, e.y, 20, 9) end
    dibujarSprite(e.spr, e.x, e.y, K.destelloE(e))
    -- luces que parpadean
    color((math.floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
    love.graphics.rectangle("fill", math.floor(e.x) - 14, math.floor(e.y) - 1, 1, 1)
    love.graphics.rectangle("fill", math.floor(e.x) + 14, math.floor(e.y) - 1, 1, 1)
end

-- (3.0) EL REY DEL FIN: villano original del DOOMSDAY (robot rey de metal oscuro, corona dorada y ojos rojos)
function V3.dibujarRey(x, y, s, flash, a)
    a = a or 1
    love.graphics.push()
    love.graphics.translate(math.floor(x), math.floor(y))
    love.graphics.scale(s, s)
    local function c(r, g, b) if flash then love.graphics.setColor(1, 1, 1, a) else love.graphics.setColor(r, g, b, a) end end
    -- (3.0) TRAJE AZUL: armadura azul con detalles de metal
    -- brazos y hombros
    c(0.12, 0.28, 0.7); love.graphics.rectangle("fill", -17, -2, 5, 15); love.graphics.rectangle("fill", 12, -2, 5, 15)
    c(0.72, 0.76, 0.84); love.graphics.rectangle("fill", -17, 9, 5, 2); love.graphics.rectangle("fill", 12, 9, 5, 2)
    c(0.25, 0.5, 0.95); love.graphics.rectangle("fill", -16, -3, 32, 6, 2, 2)
    c(0.72, 0.76, 0.84)
    for k = -14, 14, 28 do love.graphics.rectangle("fill", k - 1, -2, 2, 2) end
    -- cuerpo
    c(0.08, 0.18, 0.5); love.graphics.rectangle("fill", -11, 0, 22, 13, 2, 2)
    c(0.72, 0.76, 0.84); love.graphics.rectangle("fill", -11, 11, 22, 2)
    c(0.95, 0.75, 0.15); love.graphics.circle("fill", 0, 6, 3, 10)
    c(0.9, 0.15, 0.2); love.graphics.circle("fill", 0, 6, 1.5, 8)
    -- cabeza
    c(0.16, 0.36, 0.85); love.graphics.rectangle("fill", -8, -14, 16, 11, 2, 2)
    c(0.72, 0.76, 0.84); love.graphics.rectangle("fill", -8, -8, 2, 4); love.graphics.rectangle("fill", 6, -8, 2, 4)
    c(0.03, 0.05, 0.15); love.graphics.rectangle("fill", -5, -6, 10, ((V3.cine.t > 0 or V3.hablando) and math.floor(tiempo * 8) % 2 == 0) and 3 or 2)
    c(0.72, 0.76, 0.84)
    for k = -4, 3, 2 do love.graphics.rectangle("fill", k, -6, 1, 2) end
    -- corona dorada de picos
    c(1, 0.82, 0.2); love.graphics.rectangle("fill", -9, -17, 18, 3)
    for k = -8, 8, 4 do love.graphics.polygon("fill", k - 1.5, -17, k + 1.5, -17, k, -22) end
    c(0.9, 0.15, 0.25); love.graphics.rectangle("fill", -1, -16, 2, 1); love.graphics.rectangle("fill", -6, -16, 1, 1); love.graphics.rectangle("fill", 5, -16, 1, 1)
    -- ojos rojos que brillan
    if not flash then
        love.graphics.setColor(1, 0.1, 0.1, (0.3 + 0.2 * math.sin(tiempo * 6)) * a)
        love.graphics.circle("fill", -4, -10, 3, 10); love.graphics.circle("fill", 4, -10, 3, 10)
    end
    c(1, 0.15, 0.15); love.graphics.circle("fill", -4, -10, 1.6, 8); love.graphics.circle("fill", 4, -10, 1.6, 8)
    love.graphics.pop()
end
function K.CREAR.reyfin(e)
    local nv = dificultad()
    local vida = math.floor((50 + 35 * nv) * (1 + 0.3 * (nv - 1)) * fuerzaJugador() * 1.4)
    e.vida, e.vidaMax, e.vidaIni = vida, vida, nil
    e.x, e.y, e.entrando, e.recarga, e.ataque, e.hangar = W / 2, -24, true, 2, 0, 6
end
function K.MOV.reyfin(e, dtm, dif)
    if e.huye then e.y = e.y - 30 * dtm; e.lanzado = true; return end
    if e.entrando then
        e.y = e.y + 12 * dtm
        if e.y >= 58 then e.entrando = false end
        return
    end
    e.x = W / 2 + math.sin(e.t * 0.45) * 55
    e.y = 58 + math.sin(e.t * 0.9) * 5
    e.recarga = e.recarga - dtm
    if e.recarga <= 0 then
        e.ataque = e.ataque % 3 + 1
        if e.ataque == 1 then        -- abanico de 5 hacia ti
            local a = anguloAlJugador(e)
            for k = -2, 2 do dispararEnemigo(e, a + k * 0.2, 55 + dif * 2) end
            e.recarga = 1.8
        elseif e.ataque == 2 then    -- corona de 10 balas lentas
            for k = 0, 9 do dispararEnemigo(e, k * math.pi / 5 + e.t, 40) end
            e.recarga = 2.2
        else                         -- rayo de los ojos: 2 balas rapidas
            local a = anguloAlJugador(e)
            dispararEnemigo(e, a - 0.05, 85); dispararEnemigo(e, a + 0.05, 85)
            e.recarga = 1.4
        end
    end
    e.hangar = e.hangar - dtm
    if e.hangar <= 0 then
        e.hangar = 7
        if #enemigos < 30 then
            for k = -1, 1, 2 do crearEnemigo("invasor"); local m = enemigos[#enemigos]; m.x, m.y = e.x + k * 16, e.y end
        end
    end
end
function K.DIBUJO.reyfin(e)
    if e.entrando then color(C.morado, 0.25 + 0.15 * math.sin(tiempo * 10)); love.graphics.circle("fill", e.x, e.y, 20, 20) end
    V3.dibujarRey(e.x, e.y + 3, 1, K.destelloE(e))
end
K.SIN_LIMITE.reyfin = true

-- que enemigo nuevo sale (fuera del Doomsday): RELAMPAGO desde la oleada 3 o el planeta 4
function V3.tipoExtra()
    if not run then return nil end
    if (run.modo == "infinito" and (run.tier or 1) >= 3) or (run.modo == "niveles" and dificultad() >= 4) then
        if rnd() < 0.07 then return "relampago" end
    end
    return nil
end

-- ------------------------------------------------------------------ (3.0) objetos nuevos
function V3.recoger(o)
    if o.tipo == "Q" then   -- (3.0) DOOMSITA
        sonar(SFX.objeto)
        save.cuenta.doomsita = (save.cuenta.doomsita or 0) + 1
        flotante("+1 DOOMSITA", o.x - 20, o.y - 6, C.rosa)
        return true
    elseif o.tipo == "Y" then
        sonar(SFX.xp)
        run.oroCombo = (run.oroCombo or 0) + 3
        run.puntos = run.puntos + 100
        run.v3oroJuntado = (run.v3oroJuntado or 0) + 3
        return true
    elseif o.tipo == "N" then
        sonar(SFX.bomba)
        local _, dano = stats()
        K.onda(j.x, j.y, 60, C.rosa, 0.5); K.onda(j.x, j.y, 35, C.blanco, 0.3)
        for _, e in ipairs(enemigos) do
            if not e.muerto and (e.x - j.x) ^ 2 + (e.y - j.y) ^ 2 < 3600 then danar(e, dano * 8) end
        end
        for _, b in ipairs(balasEnemigas) do
            if (b.x - j.x) ^ 2 + (b.y - j.y) ^ 2 < 3600 then b.muerto = true end
        end
        temblor = math.max(temblor, 0.25)
        flotante("NOVA!", o.x - 8, o.y - 6, C.rosa)
        return true
    elseif o.tipo == "D" then
        sonar(SFX.objeto)
        j.dobleP = K.dur(12)
        flotante("PUNTOS X2", o.x - 16, o.y - 6, C.amarillo)
        return true
    end
    return false
end
function V3.dibujarMoneda(o)
    local x, y = math.floor(o.x), math.floor(o.y + 0.5)
    if o.tipo == "Q" then V3.dibujarDoomsita(x, y, o.t); return end
    local w = math.abs(math.cos(o.t * 6)) * 3 + 0.5   -- gira
    color(K.BORDE); love.graphics.ellipse("fill", x, y, w + 1, 4)
    color(C.amarillo); love.graphics.ellipse("fill", x, y, w, 3)
    color(C.naranja); love.graphics.rectangle("fill", x, y - 1, 1, 2)
    if math.floor(o.t * 5) % 3 == 0 then love.graphics.setColor(1, 1, 1, 1); love.graphics.rectangle("fill", x - 1, y - 2, 1, 1) end
end

-- (3.0) cristal DOOMSITA: rojo y morado, brilla
function V3.dibujarDoomsita(x, y, t)
    local b = 0.5 + 0.5 * math.sin((t or 0) * 8)
    love.graphics.setColor(0.8, 0.2, 0.9, 0.25 + 0.2 * b); love.graphics.circle("fill", x, y, 5, 10)
    color(K.BORDE); love.graphics.polygon("fill", x, y - 5, x + 4, y, x, y + 5, x - 4, y)
    love.graphics.setColor(0.6, 0.15, 0.85); love.graphics.polygon("fill", x, y - 4, x + 3, y, x, y + 4, x - 3, y)
    love.graphics.setColor(0.95, 0.15, 0.25); love.graphics.polygon("fill", x, y - 4, x + 3, y, x, y)
    love.graphics.setColor(1, 1, 1, 0.5 + 0.5 * b); love.graphics.rectangle("fill", x - 1, y - 2, 1, 1)
end
function V3.precioDS(it, y)
    local s = (save.cuenta.doomsita or 0) .. "/" .. it.precio
    local cx = 192 - textoAncho(s, 1)
    V3.dibujarDoomsita(cx - 5, y + 4, tiempo)
    texto(s, cx, y + 2, 1, ((save.cuenta.doomsita or 0) >= it.precio) and C.rosa or C.rojo)
    texto("DOOMSITA", 192 - textoAncho("DOOMSITA", 1), y + 9, 1, C.morado)
end
-- la tienda: la nave HORIZONTE se vende por DOOMSITA
V3.listaBase = K.listaTienda
function K.listaTienda()
    local l = V3.listaBase()
    if l ~= V3.listaHecha then
        V3.listaHecha = l
        if not save.tiene.nave.horizonte then l[#l + 1] = {nave = "horizonte", precio = V3.PRECIO_DS, ds = true} end
    end
    return l
end
V3.puedeBase = K.puedeComprar
function K.puedeComprar(it)
    if it and it.ds then return (save.cuenta.doomsita or 0) >= it.precio and not save.tiene.nave[it.nave] end
    return V3.puedeBase(it)
end
V3.comprarBase = K.comprarItem
function K.comprarItem(it)
    if it and it.ds then
        if (save.cuenta.doomsita or 0) < it.precio or save.tiene.nave[it.nave] then sonar(SFX.golpe); return end
        save.cuenta.doomsita = save.cuenta.doomsita - it.precio
        save.tiene.nave[it.nave] = true
        guardar()
        sonar(SFX.cofre)
        K.compra = {nave = it.nave}
        return
    end
    return V3.comprarBase(it)
end
-- (3.0) ESCENAS DE CINE: barras negras, el REY DEL FIN hablando y la pantalla que tiembla
V3.cine = {t = 0, dur = 1, l1 = "", l2 = ""}
function V3.escena(l1, l2, dur)
    local c = V3.cine
    c.l1, c.l2, c.dur, c.t = l1, l2, dur, dur
    temblor = math.max(temblor, 0.35)
end
function V3.actualizarCine(dt)
    local c = V3.cine
    if c.t <= 0 then return end
    c.t = c.t - dt
    if math.floor(c.t * 2) ~= math.floor((c.t + dt) * 2) then temblor = math.max(temblor, 0.12) end
end
function V3.barrasCine(k)
    local h = math.floor(26 * k)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, W, h); love.graphics.rectangle("fill", 0, H - h - 14, W, h + 14)
end
function V3.dibujarCine()
    local c = V3.cine
    if c.t <= 0 then return end
    local k = math.min(1, (c.dur - c.t) * 4, c.t * 4)
    V3.barrasCine(k)
    if k < 0.9 then return end
    texto("EL REY DEL FIN:", 4, 9, 1, C.azul)
    V3.dibujarRey(22, H - 18, 1, false, 1)
    local t2 = (textoAncho(c.l1, 2) <= W - 46 and textoAncho(c.l2, 2) <= W - 46) and 2 or 1
    texto(c.l1, 42, H - 36, t2, C.blanco)
    texto(c.l2, 42, H - 36 + 7 * t2, t2, C.amarillo)
end

-- puntos extra: talento FAMA y objeto PUNTOS X2; y la NAVE NODRIZA derribada
function V3.alMorir(e)
    local extra = K.bono("fama") + (((j.dobleP or 0) > 0) and 1 or 0)
    if extra > 0 then run.puntos = run.puntos + math.floor(e.puntos * extra) end
    if e.dd and rnd() < 0.35 then soltarObjeto(e.x, e.y, "Q") end   -- (3.0) los del DOOMSDAY sueltan DOOMSITA
    if e.tipo == "nodriza" then
        explotar(e.x, e.y, 70, {C.morado, C.rosa, C.blanco, C.naranja})
        K.onda(e.x, e.y, 60, C.morado, 0.7); K.onda(e.x, e.y, 35, C.blanco, 0.45)
        temblor = 0.6
        for i = 1, 6 do soltarObjeto(e.x + rnd(-15, 15), e.y + rnd(-4, 4), (i <= 2) and "P" or "G") end
        for i = 1, 4 do soltarObjeto(e.x + rnd(-15, 15), e.y + rnd(-4, 4), "Q") end   -- (3.0) DOOMSITA
        save.cuenta.nodrizas = (save.cuenta.nodrizas or 0) + 1
        if run.dd then run.dd.nodrizaVencida = true end
        aviso("NODRIZA DERRIBADA!", "+" .. V3.DD_PREMIO_NODRIZA .. " ORO AL SOBREVIVIR", 2.5)
    elseif e.tipo == "reyfin" then
        -- (3.0) DERROTASTE AL REY DEL FIN: premio todavia mas grande
        explotar(e.x, e.y, 90, {C.amarillo, C.rojo, C.morado, C.blanco})
        K.onda(e.x, e.y, 90, C.amarillo, 0.8); K.onda(e.x, e.y, 50, C.rojo, 0.5)
        temblor = 0.8
        K.borrarBalasE()
        for i = 1, 8 do soltarObjeto(e.x + rnd(-20, 20), e.y + rnd(-5, 5), (i <= 3) and "P" or "G") end
        soltarObjeto(e.x, e.y, "V")
        for i = 1, 8 do soltarObjeto(e.x + rnd(-20, 20), e.y + rnd(-6, 6), "Q") end   -- (3.0) DOOMSITA
        V3.escena("NOOO... ME VENCISTE!", "VOLVERE ALGUN DIA!", 3.5)        run.oroCombo = (run.oroCombo or 0) + V3.REY_ORO
        save.llaves = save.llaves + V3.REY_LLAVES
        save.cuenta.reyes = (save.cuenta.reyes or 0) + 1
        sonar(SFX.cofre)
        if run.dd then run.dd.fase, run.dd.t, run.dd.reyVencido = "fin2", 5, true end
        guardar()
    end
end

-- ------------------------------------------------------------------ (3.0) DOOMSDAY
function V3.enDoomsday() return run and run.dd and (run.dd.fase == "aviso" or run.dd.fase == "activo" or run.dd.fase == "rey") end
function V3.pausaOleadas() return run and run.dd and run.dd.fase ~= nil end   -- tambien 5 seg de descanso al final

function V3.forzarDoomsday()
    if not run or (run.dd and run.dd.fase) then return end
    run.ddHecho = true
    run.dd = {fase = "aviso", t = V3.DD_AVISO, sirena = 0, hx = W / 2, hy = 60, R = 1, spawn = 1.5, total = 0, nodriza = nil}
    K.borrarBalasE()
    temblor = 0.4
    for _, p in ipairs(V3.part or {}) do p.r = 10 + rnd() * 60 end
end

-- se revisa cada 15 seg: el DOOMSDAY es raro (una vez por partida como mucho)
function V3.revisarDoomsday(dt)
    if run.ddHecho or jefeActivo or (run.nivelListo or 0) > 0 then return end
    run.ddRevisa = (run.ddRevisa or 15) - dt
    if run.ddRevisa > 0 then return end
    run.ddRevisa = 15
    if run.modo == "infinito" then
        if run.t >= 90 and rnd() < 0.2 then V3.forzarDoomsday() end
    elseif run.nivel >= 3 and run.t >= 60 and rnd() < 0.1 then
        V3.forzarDoomsday()
    end
end

function V3.actualizarDoomsday(dt)
    local d = run.dd
    if not d or not d.fase then return end
    if d.fase == "aviso" then
        d.t = d.t - dt
        d.sirena = d.sirena - dt
        if d.sirena <= 0 then d.sirena = 1; sonar(SFX.sirena) end
        temblor = math.max(temblor, 0.08)
        run.aviso = nil   -- (3.0) que ningun otro letrero tape el aviso
        d.R = math.min(9, d.R + dt * 2)
        if d.t <= 0 then
            d.fase, d.t = "activo", V3.DD_DURACION
            aviso("SOBREVIVE " .. V3.DD_DURACION .. " SEGUNDOS", "NO TE ACERQUES AL AGUJERO NEGRO", 2.5)
            sonar(SFX.jefe)
        end
        return
    end
    if d.fase == "fin" then
        d.t = d.t - dt
        if d.t <= 0 then
            d.fase, d.t = "rey", V3.REY_TIEMPO   -- (3.0) ahora pelea el REY DEL FIN
            V3.escena("NADIE ESCAPA DEL", "REY DEL FIN!", 3)
        end
        return
    end
    if d.fase == "rey" then
        d.t = d.t - dt
        if d.t <= 0 and d.rey and not d.rey.muerto then
            d.rey.huye = true
            d.fase = nil
            K.borrarBalasE()
            V3.escena("ME VOY... POR AHORA!", "NOS VEREMOS OTRA VEZ!", 3)
        end
        return
    end
    if d.fase == "fin2" then
        d.t = d.t - dt
        if d.t <= 0 then d.fase = nil end
        return
    end
    -- activo
    d.t = d.t - dt
    local trans = V3.DD_DURACION - d.t
    d.R = math.min(11, 9 + trans * 0.05)
    d.hx = W / 2 + math.sin(trans * 0.35) * 60
    d.hy = 58 + math.sin(trans * 0.6) * 8
    -- el agujero negro jala la nave (se puede escapar moviendote)
    local dx, dy = d.hx - j.x, d.hy - j.y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist > 0.5 then
        local fuerza = math.min(55, 2600 / (dist + 10))
        if (j.dashT or 0) > 0 then fuerza = fuerza * 0.3 end   -- con el IMPULSO casi no te jala
        j.x = math.max(5, math.min(W - 5, j.x + dx / dist * fuerza * dt))
        j.y = math.max(22, math.min(H - 8, j.y + dy / dist * fuerza * dt))
    end
    if dist < d.R + 3 then
        K.perderVida()
        j.y = math.min(H - 8, j.y + 35)
    end
    -- sacudida suave de vez en cuando
    d.pulso = (d.pulso or 3) - dt
    if d.pulso <= 0 then d.pulso = 4 + rnd() * 2; temblor = math.max(temblor, 0.15) end
    -- ejercito de invasores
    d.spawn = d.spawn - dt
    if d.spawn <= 0 then
        d.spawn = math.max(0.65, 1.2 - trans * 0.012)
        if #enemigos < 40 then
            local r = rnd()
            crearEnemigo((r < 0.6) and "invasor" or ((r < 0.8) and "zigzag" or "kamikaze"))
            enemigos[#enemigos].dd = true
        end
    end
    -- la NAVE NODRIZA llega a los 12 segundos
    if trans >= 12 and not d.nodriza then
        crearEnemigo("nodriza")
        d.nodriza = enemigos[#enemigos]
        aviso("NAVE NODRIZA!", "DERRIBALA PARA UN PREMIO EXTRA", 2.5)
        sonar(SFX.jefe)
        temblor = 0.4
    end
    if d.t <= 0 then V3.ganarDoomsday() end
end

function V3.ganarDoomsday()
    local d = run.dd
    d.fase, d.t = "fin", 5
    -- el agujero se cierra y se lleva a los invasores
    K.onda(d.hx, d.hy, 120, C.morado, 0.8); K.onda(d.hx, d.hy, 70, C.blanco, 0.5)
    temblor = 0.7
    sonar(SFX.bomba)
    K.borrarBalasE()
    for _, e in ipairs(enemigos) do
        if e.dd and not e.muerto then
            explotar(e.x, e.y, 6, {C.morado, C.blanco})
            run.puntos = run.puntos + e.puntos
            e.muerto = true
        end
    end
    if d.nodriza and not d.nodriza.muerto then
        d.nodriza.huye = true
        d.nodrizaEscapo = true
    end
    -- premio
    local oro = V3.DD_PREMIO_ORO + (d.nodrizaVencida and V3.DD_PREMIO_NODRIZA or 0)
    run.oroCombo = (run.oroCombo or 0) + oro
    run.puntos = run.puntos + 25000
    save.llaves = save.llaves + V3.DD_PREMIO_LLAVES
    save.cuenta.doomsday = (save.cuenta.doomsday or 0) + 1
    d.oro = oro
    --[[ (antes: la nave HORIZONTE salia gratis la primera vez)
    if not save.tiene.nave.horizonte then
        save.tiene.nave.horizonte = true
        d.naveNueva = true
    end
    ]]
    save.cuenta.doomsita = (save.cuenta.doomsita or 0) + 5   -- (3.0) +5 DOOMSITA por sobrevivir
    run.ddGanado = true
    run.aviso = nil   -- (3.0) que no tape el letrero del premio
    guardar()
    sonar(SFX.cofre)
    revisarLogros()
    -- (3.0) y al final baja EL REY DEL FIN como jefe final
    crearEnemigo("reyfin")
    d.rey = enemigos[#enemigos]
end

-- (3.0) LLUVIA DE ORO: de vez en cuando caen monedas por 8 segundos
function V3.lluviaOro(dt)
    run.v3oroT = (run.v3oroT or (70 + rnd() * 40)) - dt
    if run.v3oroT <= 0 and (run.v3lluvia or 0) <= 0 then
        run.v3oroT = 80 + rnd() * 40
        if not jefeActivo and not V3.pausaOleadas() then
            run.v3lluvia, run.v3sig, run.v3oroJuntado = 8, 0, 0
            aviso("LLUVIA DE ORO!", "ATRAPA LAS MONEDAS", 2)
        end
    end
    if (run.v3lluvia or 0) > 0 then
        run.v3lluvia = run.v3lluvia - dt
        run.v3sig = run.v3sig - dt
        if run.v3sig <= 0 then
            run.v3sig = 0.22
            objetos[#objetos + 1] = {x = 8 + rnd() * (W - 16), y = -4, w = 7, h = 7, vy = 38, tipo = "Y", t = rnd()}
        end
        if run.v3lluvia <= 0 and (run.v3oroJuntado or 0) > 0 then
            aviso("LLUVIA DE ORO", "+" .. run.v3oroJuntado .. " ORO", 2)
        end
    end
end

-- (3.0) nave HORIZONTE: cada 7 seg crea un mini agujero negro delante que jala y dana enemigos y borra balas
function V3.horizonte(dt)
    if j.nave ~= "horizonte" then return end
    j.v3hT = (j.v3hT or 3) - dt
    if j.v3hT <= 0 then
        j.v3hT = 7
        V3.mini = V3.mini or {}
        V3.mini.x, V3.mini.y, V3.mini.t = j.x, math.max(32, j.y - 60), 3
        sonar(SFX.laser)
    end
    local m = V3.mini
    if not m or m.t <= 0 then return end
    m.t = m.t - dt
    local _, dano = stats()
    for _, e in ipairs(enemigos) do
        if not e.muerto then
            local dx, dy = m.x - e.x, m.y - e.y
            local d2 = dx * dx + dy * dy
            if d2 < 24 * 24 then
                danar(e, dano * 3 * dt)
                if e ~= jefeActivo and e.tipo ~= "nodriza" and d2 > 4 then
                    local dd = math.sqrt(d2)
                    e.x, e.y = e.x + dx / dd * 30 * dt, e.y + dy / dd * 30 * dt
                end
            end
        end
    end
    for _, b in ipairs(balasEnemigas) do
        if (b.x - m.x) ^ 2 + (b.y - m.y) ^ 2 < 24 * 24 then b.muerto = true end
    end
end

-- (3.0) mejora ANILLO ESTELAR: un anillo de balas alrededor de la nave cada 6, 5, 4 o 3 seg
function V3.anillo(dt)
    local n = j.m.anillo3 or 0
    if n <= 0 then return end
    j.v3aT = (j.v3aT or 0) + dt
    if j.v3aT < 7 - n then return end
    j.v3aT = 0
    local _, dano = stats()
    local cuantas = 6 + 2 * n
    for k = 1, cuantas do
        local a = k / cuantas * math.pi * 2
        local b = nuevaBala(j.x, j.y, math.cos(a) * 150, math.sin(a) * 150, dano)
        b.col = C.rosa
    end
    K.onda(j.x, j.y, 16, C.rosa, 0.3)
end

-- se llama en cada cuadro de la partida (desde actualizarPartida)
function V3.actualizar(dt)
    if (j.dobleP or 0) > 0 then j.dobleP = math.max(0, j.dobleP - dt) end
    V3.revisarDoomsday(dt)
    V3.actualizarDoomsday(dt)
    V3.actualizarCine(dt)
    V3.lluviaOro(dt)
    V3.horizonte(dt)
    V3.anillo(dt)
    -- chispas que caen en espiral al agujero (sin crear tablas)
    local d = run.dd
    if d and (d.fase == "aviso" or d.fase == "activo") and V3.part then
        for _, p in ipairs(V3.part) do
            p.a = p.a + p.v * dt * (1 + 20 / (p.r + 5))
            p.r = p.r - (12 + 120 / (p.r + 5)) * dt
            if p.r < d.R then p.r = 45 + rnd() * 30; p.a = rnd() * 6.28 end
        end
    end
end

-- ------------------------------------------------------------------ (3.0) dibujo
-- debajo de los enemigos: el agujero negro y el mini agujero de HORIZONTE
function V3.dibujarFondo()
    local m = V3.mini
    if m and m.t > 0 and j and j.nave == "horizonte" then
        color(C.morado, 0.15); love.graphics.circle("fill", m.x, m.y, 24, 20)
        color(C.morado, 0.6); love.graphics.circle("line", m.x, m.y, 8 + math.sin(tiempo * 12) * 2, 14)
        love.graphics.setColor(0, 0, 0, 1); love.graphics.circle("fill", m.x, m.y, 5, 12)
    end
    local d = run.dd
    if not d or (d.fase ~= "aviso" and d.fase ~= "activo") then return end   -- (3.0) el agujero se cierra al acabar la cuenta
    local x, y, R = d.hx, d.hy, d.R
    color(C.morado, 0.10); love.graphics.circle("fill", x, y, R * 4, 24)
    color(C.morado, 0.16); love.graphics.circle("fill", x, y, R * 2.4, 20)
    -- chispas
    for _, p in ipairs(V3.part) do
        color(p.c, 0.9)
        love.graphics.rectangle("fill", math.floor(x + math.cos(p.a) * p.r), math.floor(y + math.sin(p.a) * p.r * 0.5), 1, 1)
    end
    -- disco que gira
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(tiempo * 0.8)
    color(C.naranja, 0.8); love.graphics.ellipse("line", 0, 0, R * 2.2, R * 0.9, 20)
    love.graphics.rotate(-tiempo * 1.7)
    color(C.rosa, 0.6); love.graphics.ellipse("line", 0, 0, R * 1.7, R * 0.6, 18)
    love.graphics.pop()
    love.graphics.setColor(0, 0, 0, 1); love.graphics.circle("fill", x, y, R, 18)
    color(C.morado); love.graphics.circle("line", x, y, R + 0.5, 18)
end

-- encima de todo (antes del HUD): la pantalla roja
function V3.dibujarEncima()
    local d = run.dd
    if not d or not d.fase then return end
    if d.fase == "aviso" then
        if math.floor(tiempo * 6) % 2 == 0 then love.graphics.setColor(1, 0.05, 0.05, 0.28); love.graphics.rectangle("fill", 0, 0, W, H) end
    elseif d.fase == "activo" then
        local a = 0.35 + 0.25 * math.sin(tiempo * 5)
        love.graphics.setColor(1, 0.1, 0.1, a)
        love.graphics.rectangle("fill", 0, 0, W, 2); love.graphics.rectangle("fill", 0, H - 4, W, 2)
        love.graphics.rectangle("fill", 0, 0, 2, H); love.graphics.rectangle("fill", W - 2, 0, 2, H)
        if d.t < 5 and math.floor(tiempo * 4) % 2 == 0 then love.graphics.setColor(1, 0.1, 0.1, 0.10); love.graphics.rectangle("fill", 0, 0, W, H) end
    end
end

-- despues del HUD: letrero, cuenta regresiva, vida de la NODRIZA y premio
V3.cd = {}
function V3.dibujarHUD()
    local d = run.dd
    V3.hablando = false
    if not d or not d.fase or estado == "gameover" then V3.dibujarCine(); return end
    if d.fase == "aviso" and d.t > 2 then
        V3.hablando = true
        -- (3.0) escena de cine: aparece EL REY DEL FIN grande: "HA LLEGADO EL DOOMSDAY"
        local a = math.min(1, (V3.DD_AVISO - d.t) * 2)
        V3.barrasCine(math.min(1, (V3.DD_AVISO - d.t) * 4))
        V3.dibujarRey(W / 2, 80 + math.sin(tiempo * 2) * 2, 2.3, false, a)
        local t2 = (textoAncho("HA LLEGADO EL DOOMSDAY", 2) > W - 6) and 1 or 2
        textoCentro("HA LLEGADO EL DOOMSDAY", 125, t2, K.BORDE, a)
        textoCentro("HA LLEGADO EL DOOMSDAY", 124, t2, (math.floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo, a)
        textoCentro("EL REY DEL FIN", 9, 1, C.azul, a)
    elseif d.fase == "aviso" then
        local t1 = (textoAncho("!! DOOMSDAY !!", 3) > W - 6) and 2 or 3
        textoCentro("!! DOOMSDAY !!", 65, t1, K.BORDE)
        textoCentro("!! DOOMSDAY !!", 64, t1, (math.floor(tiempo * 8) % 2 == 0) and C.rojo or C.amarillo)
        textoCentro("EL CHOQUE ABRIO UN AGUJERO NEGRO", 92, 1, C.blanco)
        local n = math.ceil(d.t)
        if V3.cd.a ~= n then V3.cd.a = n; V3.cd.as = "EMPIEZA EN " .. n end
        textoCentro(V3.cd.as, 104, 1, C.naranja)
    elseif d.fase == "activo" then
        local n = math.max(0, math.ceil(d.t))
        if V3.cd.n ~= n then V3.cd.n = n; V3.cd.s = string.format("%d:%02d", math.floor(n / 60), n % 60) end
        local yy = jefeActivo and 27 or 21   -- debajo de la barra de un jefe
        texto("DOOMSDAY", 72, yy, 1, (math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.naranja)
        local col = (n <= 10 and math.floor(tiempo * 6) % 2 == 0) and C.blanco or C.rojo
        texto(V3.cd.s, 116, yy, 1, col)
        local e = d.nodriza
        if e and not e.muerto and not e.entrando and not e.huye then
            color(K.BORDE); love.graphics.rectangle("fill", 49, 29, W - 98, 4)
            color(C.oscuro); love.graphics.rectangle("fill", 50, 30, W - 100, 2)
            color(e.golpe > 0 and C.blanco or C.morado)
            love.graphics.rectangle("fill", 50, 30, (W - 100) * math.max(0, e.vida) / e.vidaMax, 2)
        end
    elseif d.fase == "fin" then
        local a = math.min(1, d.t)
        color(C.fondo, 0.75 * a); love.graphics.rectangle("fill", 10, 104, W - 20, 42)
        textoCentro("SOBREVIVISTE AL DOOMSDAY", 108, 1, ARCOIRIS[math.floor(tiempo * 8) % 6 + 1], a)
        if not V3.cd.ps or V3.cd.po ~= d.oro then V3.cd.po = d.oro; V3.cd.ps = "+" .. d.oro .. " ORO  +" .. V3.DD_PREMIO_LLAVES .. " LLAVES  +25000" end
        textoCentro(V3.cd.ps, 120, 1, C.amarillo, a)
        textoCentro(d.nodrizaVencida and "NODRIZA DERRIBADA!" or (d.nodrizaEscapo and "LA NODRIZA ESCAPO" or ""), 130, 1, C.morado, a)
        -- if d.naveNueva then textoCentro("NAVE NUEVA: HORIZONTE!", 140, 1, C.cian, a) end   (antes)
        textoCentro("+5 DOOMSITA", 140, 1, C.rosa, a)   -- (3.0)
        textoCentro("CUIDADO: BAJA EL REY DEL FIN!", 96, 1, (math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.amarillo, a)
    elseif d.fase == "rey" then
        local e = d.rey
        if e and not e.muerto and not e.huye then
            texto("REY DEL FIN", 40, 20, 1, C.amarillo)
            local n = math.max(0, math.ceil(d.t))
            if V3.cd.r ~= n then V3.cd.r = n; V3.cd.rs = tostring(n) end
            texto(V3.cd.rs, 160 - textoAncho(V3.cd.rs, 1), 20, 1, C.gris)
            color(K.BORDE); love.graphics.rectangle("fill", 39, 27, W - 78, 5)
            color(C.oscuro); love.graphics.rectangle("fill", 40, 28, W - 80, 3)
            color(e.golpe > 0 and C.blanco or C.morado)
            love.graphics.rectangle("fill", 40, 28, (W - 80) * math.max(0, e.vida) / e.vidaMax, 3)
        end
    elseif d.fase == "fin2" then
        local a = math.min(1, d.t)
        color(C.fondo, 0.8 * a); love.graphics.rectangle("fill", 8, 100, W - 16, 34)
        textoCentro("DERROTASTE AL REY DEL FIN", 104, 1, ARCOIRIS[math.floor(tiempo * 8) % 6 + 1], a)
        if not V3.cd.rp then V3.cd.rp = "+" .. V3.REY_ORO .. " ORO  +" .. V3.REY_LLAVES .. " LLAVES  +50000" end
        textoCentro(V3.cd.rp, 116, 1, C.amarillo, a)
        textoCentro("ERES UN HEROE DE LA GALAXIA!", 126, 1, C.cian, a)
    end
    V3.dibujarCine()   -- (3.0) escena de cine encima de todo
end

-- =====================================================================
-- (3.0) MAS COSAS (segunda ronda de la 3.0): mini jefe CAZADOR, objeto SUPER IMAN, nave GUARDIAN,
-- ESTELA del motor, ESTRELLAS FUGACES y 3 logros. Tambien capsulas dibujadas una sola vez (mas rapido).
-- =====================================================================
OBJ.U = {col = C.amarillo, nombre = "SUPER IMAN"}
K.PROB_OBJ[#K.PROB_OBJ + 1] = {"U", 0.008}
K.ESTADOS_HUD[#K.ESTADOS_HUD + 1] = {"ultraIman", "IMAN", C.amarillo}
DEF.cazador = {w = 15, h = 9, vida = 1, puntos = 8000, vel = 30, xp = 12}
K.SIN_LIMITE.cazador = true
NAVES.guardian = {nombre = "GUARDIAN", desc = "ONDA QUE TE PROTEGE CADA 8 SEG", vel = 92, vidas = 3, dano = 0.95, multi = 1}
ORDEN.nave[#ORDEN.nave + 1] = "guardian"
K.PRECIO_NAVE.guardian = 12000
LOGROS[#LOGROS + 1] = {id = "cazador1", nombre = "CAZA CAZADORES",  premio = 800, cond = function(c) return (c.cazadores or 0) >= 1 end}
LOGROS[#LOGROS + 1] = {id = "cazador5", nombre = "CAZADOR EXPERTO", llaves = 4,   cond = function(c) return (c.cazadores or 0) >= 5 end}
LOGROS[#LOGROS + 1] = {id = "iman10",   nombre = "SUPER IMAN X10",  premio = 500, cond = function(c) return (c.superIman or 0) >= 10 end}
-- particulas con tope fijo (se reusan, no se crean tablas al jugar)
V3.ESTELA, V3.FUGAZ = {}, {}
for i = 1, 20 do V3.ESTELA[i] = {t = 0, x = 0, y = 0} end
for i = 1, 3 do V3.FUGAZ[i] = {t = 0, x = 0, y = 0, vx = 0, vy = 0} end
V3.estelaSig, V3.fugazSig = 0, 3

V3.baseCargar2 = K.cargarNuevo
function K.cargarNuevo()
    V3.baseCargar2()
    SPR.cazador = crearSprite({"......rwr......", ".....rRwRr.....", "r...rRRwRRr...r", "Rr.rRRcccRRr.rR", "RRrRRcwwwcRRrRR",
                               ".RRRRRcccRRRRR.", "..RRMRRRRRMRR..", "...M.R...R.M...", "......o.o......"})
    SPR.guardian = crearSprite({".....c.....", "....cwc....", "..c.cwc.c..", ".cc.cMc.cc.", "ccwccMccwcc",
                                "cMcccMcccMc", ".M.ccccc.M.", "...c.M.c...", "....o.o...."})
    V3.hacerCapsulas()
end
-- OPTIMIZACION: cada capsula se dibuja una sola vez en una imagen chiquita (antes: 5 figuras y una letra cada cuadro)
function V3.hacerCapsulas()
    local lg = love.graphics
    V3.capImg = {}
    for tipo, ob in pairs(OBJ) do
        local cv = lg.newCanvas(13, 13)
        cv:setFilter("nearest", "nearest")
        lg.push("all")
        lg.setCanvas(cv)
        lg.clear(0, 0, 0, 0)
        lg.origin()
        color(K.BORDE); lg.rectangle("fill", 0, 0, 13, 13, 2, 2)
        K.colorF(ob.col, 0.45); lg.rectangle("fill", 1, 1, 11, 11, 2, 2)
        color(ob.col); lg.rectangle("line", 1.5, 1.5, 10, 10, 2, 2)
        color(C.blanco, 0.35); lg.rectangle("fill", 3, 2, 7, 1)
        texto(tipo, 6.5 - textoAncho(tipo, 1) / 2, 4, 1, C.blanco)
        lg.pop()
        V3.capImg[tipo] = cv
    end
end
function V3.dibujarCapsula(o, ob)
    local ox, oy = math.floor(o.x), math.floor(o.y + math.sin(o.t * 5) + 0.5)
    color(ob.col, 0.18 + 0.14 * math.sin(o.t * 10))
    love.graphics.rectangle("fill", ox - 7, oy - 7, 15, 15, 3, 3)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(V3.capImg[o.tipo], ox - 6, oy - 6)
end

-- SUPER IMAN: jala todo lo que hay en la pantalla por 8 segundos
V3.recogerBase = V3.recoger
function V3.recoger(o)
    if o.tipo == "U" then
        sonar(SFX.objeto)
        j.ultraIman = K.dur(8)
        flotante("SUPER IMAN", o.x - 20, o.y - 6, C.amarillo)
        save.cuenta.superIman = (save.cuenta.superIman or 0) + 1
        return true
    end
    return V3.recogerBase(o)
end

-- CAZADOR: mini jefe que se pasea, dispara de 3 en 3 y se lanza hacia ti (avisa con "!")
function K.CREAR.cazador(e)
    local nv = dificultad()
    local vida = math.floor((50 + 35 * nv) * (1 + 0.3 * (nv - 1)) * fuerzaJugador() * 0.3)
    e.vida, e.vidaMax, e.vidaIni = vida, vida, nil
    e.x, e.y, e.t, e.entrando, e.recarga, e.dashT, e.modo = W / 2, -10, 0, true, 1.5, 4, 0
end
function K.MOV.cazador(e, dtm, dif)
    if e.huye then e.y = e.y - 45 * dtm; e.lanzado = true; return end
    if e.entrando then e.y = e.y + 35 * dtm; if e.y >= 28 then e.entrando = false end; return end
    if e.t > 40 and e.modo == 0 then e.huye = true; return end
    if e.modo == 3 then                 -- avisa antes de lanzarse
        e.prep = e.prep - dtm
        if e.prep <= 0 then e.modo = 1 end
        return
    elseif e.modo == 1 then             -- se lanza hacia ti
        e.y = e.y + 120 * dtm
        e.x = e.x + math.max(-60, math.min(60, (j.x - e.x) * 2)) * dtm
        if e.y > H - 35 then e.modo = 2 end
        return
    elseif e.modo == 2 then             -- regresa arriba
        e.y = e.y - 70 * dtm
        if e.y <= 28 then e.modo = 0 end
        return
    end
    local tx = W / 2 + math.sin(e.t * 1.1) * 70
    e.x = e.x + (tx - e.x) * math.min(1, 3 * dtm)
    e.recarga = e.recarga - dtm
    if e.recarga <= 0 then
        local a = anguloAlJugador(e)
        for k = -1, 1 do dispararEnemigo(e, a + k * 0.18, 70 + dif * 2) end
        e.recarga = 1.6
    end
    e.dashT = e.dashT - dtm
    if e.dashT <= 0 then e.dashT, e.modo, e.prep = 5.5, 3, 0.6; sonar(SFX.golpe) end
end
function K.DIBUJO.cazador(e)
    if e.modo == 3 and math.floor(tiempo * 10) % 2 == 0 then texto("!", e.x - 1, e.y - 13, 1, C.rojo) end
    if math.floor(tiempo * 15) % 2 == 0 then color(C.naranja); love.graphics.rectangle("fill", e.x - 2, e.y + 5, 1, 2); love.graphics.rectangle("fill", e.x + 1, e.y + 5, 1, 2) end
    dibujarSprite(SPR.cazador, e.x, e.y, K.destelloE(e))
end
function V3.forzarCazador()
    crearEnemigo("cazador")
    run.caz = enemigos[#enemigos]
    aviso("!! CAZADOR !!", "UN MINI JEFE TE PERSIGUE", 2.5)
    sonar(SFX.jefe)
end
function V3.revisarCazador(dt)
    if jefeActivo or V3.pausaOleadas() or (run.nivelListo or 0) > 0 then return end
    if run.caz and not run.caz.muerto then return end
    run.cazT = (run.cazT or ((run.modo == "infinito") and 120 or 40)) - dt
    if run.cazT > 0 then return end
    run.cazT = 150
    if run.modo ~= "infinito" and (run.nivel < 4 or run.cazHecho) then return end
    run.cazHecho = true
    V3.forzarCazador()
end
V3.alMorirBase = V3.alMorir
function V3.alMorir(e)
    V3.alMorirBase(e)
    if e.tipo == "cazador" then
        explotar(e.x, e.y, 40, {C.rojo, C.naranja, C.blanco})
        K.onda(e.x, e.y, 40, C.naranja, 0.5)
        temblor = 0.4
        for i = 1, 5 do soltarObjeto(e.x + rnd(-12, 12), e.y + rnd(-4, 4), (i == 1) and "P" or "G") end
        run.oroCombo = (run.oroCombo or 0) + 400
        save.cuenta.cazadores = (save.cuenta.cazadores or 0) + 1
        aviso("CAZADOR DERRIBADO!", "+400 ORO", 2)
        revisarLogros()
    end
end

-- nave GUARDIAN: cada 8 segundos suelta una onda que tumba balas y lastima a los enemigos cerca
function V3.guardian(dt)
    if j.nave ~= "guardian" then return end
    run.v3gT = (run.v3gT or 8) - dt
    if run.v3gT > 0 then return end
    run.v3gT = 8
    local _, dano = stats()
    K.onda(j.x, j.y, 45, C.cian, 0.5)
    for _, e in ipairs(enemigos) do
        if not e.muerto and (e.x - j.x) ^ 2 + (e.y - j.y) ^ 2 < 2025 then danar(e, dano * 4) end
    end
    for _, b in ipairs(balasEnemigas) do
        if (b.x - j.x) ^ 2 + (b.y - j.y) ^ 2 < 2025 then b.muerto = true end
    end
    sonar(SFX.bomba)
end

-- ESTELA del motor y ESTRELLAS FUGACES
function V3.efectos(dt)
    V3.estelaSig = V3.estelaSig - dt
    if V3.estelaSig <= 0 then
        V3.estelaSig = 0.035
        for _, p in ipairs(V3.ESTELA) do
            if p.t <= 0 then p.t, p.x, p.y = 0.35, j.x + rnd(-1.5, 1.5), j.y + 5; break end
        end
    end
    for _, p in ipairs(V3.ESTELA) do
        if p.t > 0 then p.t = p.t - dt; p.y = p.y + 35 * dt end
    end
    V3.fugazSig = V3.fugazSig - dt
    if V3.fugazSig <= 0 then
        V3.fugazSig = 4 + rnd() * 5
        for _, p in ipairs(V3.FUGAZ) do
            if p.t <= 0 then p.t, p.x, p.y, p.vx, p.vy = 1.2, rnd(20, W - 20), -5, rnd(-70, 70), 110; break end
        end
    end
    for _, p in ipairs(V3.FUGAZ) do
        if p.t > 0 then p.t = p.t - dt; p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt end
    end
end

V3.actualizarBase = V3.actualizar
function V3.actualizar(dt)
    V3.actualizarBase(dt)
    if (j.ultraIman or 0) > 0 then j.ultraIman = math.max(0, j.ultraIman - dt) end
    V3.revisarCazador(dt)
    V3.guardian(dt)
    V3.efectos(dt)
end
V3.fondoBase = V3.dibujarFondo
function V3.dibujarFondo()
    for _, p in ipairs(V3.FUGAZ) do
        if p.t > 0 then
            love.graphics.setColor(1, 1, 1, math.min(1, p.t))
            love.graphics.line(p.x, p.y, p.x - p.vx * 0.07, p.y - p.vy * 0.07)
        end
    end
    for _, p in ipairs(V3.ESTELA) do
        if p.t > 0 then
            local k = p.t / 0.35
            if K.V4.FJ.tiene("motor") then love.graphics.setColor(0.75 + 0.25 * k, 0.15 + 0.5 * k, 1, k)   -- (4.0) MOTOR DOOMSITA
            else love.graphics.setColor(1, 0.35 + 0.55 * k, 0.1, k) end
            local s = (k > 0.5) and 2 or 1
            love.graphics.rectangle("fill", math.floor(p.x - s / 2), math.floor(p.y), s, s)
        end
    end
    V3.fondoBase()
end
V3.hudBase = V3.dibujarHUD
function V3.dibujarHUD()
    local e = run.caz
    if e and not e.muerto and not e.entrando and not e.huye and not jefeActivo and not (run.dd and run.dd.fase) then
        color(K.BORDE); love.graphics.rectangle("fill", 39, 20, W - 78, 5)
        color(C.oscuro); love.graphics.rectangle("fill", 40, 21, W - 80, 3)
        color(e.golpe > 0 and C.blanco or C.naranja)
        love.graphics.rectangle("fill", 40, 21, (W - 80) * math.max(0, e.vida) / e.vidaMax, 3)
    end
    V3.hudBase()
end

-- =====================================================================
-- (menu) MENUS mas bonitos, como el de EXCAVABOT (Maximo lo pidio): tu nave le da vueltas al planeta
-- de la tarjeta, estrellas fugaces, flechas > < que se mueven, logo con sombra y letras que suben y bajan,
-- y cada opcion de AJUSTES y PAUSA en su panel con flechas.
-- Nada se crea en cada cuadro: las estrellas fugaces se reusan y los textos se arman solo si cambian.
-- Todo vive en la tabla global MENU3 (el archivo ya esta en el limite de 200 variables locales).
-- =====================================================================
MENU3 = MENU3 or {}   -- (menu)
MENU3.fugaces = {}
MENU3.ajustes, MENU3.ajustesX = {}, {}
function MENU3.iniciar()   -- (menu) se crea una sola vez
    for k = 1, 3 do MENU3.fugaces[k] = {vida = 0, x = 0, y = 0, vx = 0, vy = 0} end
    MENU3.fugazT = 1
end
MENU3.iniciar()

-- (menu) cuanto avanza una letra (igual que textoArcoiris, sirve con la letra HD)
function MENU3.avance(ch, t)
    if RES >= 3 and FUENTE7 then return textoAncho(ch, t) + K.punto(t) end
    return (#glifo(ch)[1] + 1) * t
end
-- (menu) logo: letras de arcoiris que suben y bajan, con sombra (como EXCAVABOT)
function MENU3.logo(s, y, t, col)
    local x = math.floor((W - textoAncho(s, t)) / 2)
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = math.floor(math.sin(tiempo * 3 + i) * 2)
        texto(ch, x + 1, y + dy + 2, t, C.fondo, 0.8)
        texto(ch, x, y + dy, t, col or ARCOIRIS[(i - 1) % 6 + 1])
        x = x + MENU3.avance(ch, t)
    end
end
-- (menu) flechas > < que se mueven a los lados de algo elegido
function MENU3.flechas(x1, x2, y, t, col)
    local b = math.floor(tiempo * 4) % 2 * (t or 1)
    texto(">", x1 + b, y, t or 1, col or C.amarillo)
    texto("<", x2 - b, y, t or 1, col or C.amarillo)
end
-- (menu) un panel de opcion; el elegido amarillo, con brillo y flechas
function MENU3.opcion(x, y, w, h, txt, sel)
    panel(x, y, w, h, sel and C.amarillo or C.oscuro)
    local ty = y + math.floor((h - 5) / 2)
    if sel then
        color(C.amarillo, 0.12 + 0.06 * math.sin(tiempo * 6)); love.graphics.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
        MENU3.flechas(x + 4, x + w - 7, ty)
    end
    textoCentro(txt, ty, 1, sel and C.amarillo or C.blanco)
end

-- (menu) estrellas fugaces de fondo en el lobby (tope de 3)
function MENU3.fondoLobby()
    local dt = math.min(0.05, love.timer.getDelta())
    MENU3.fugazT = MENU3.fugazT - dt
    if MENU3.fugazT <= 0 then
        MENU3.fugazT = 0.8 + math.random() * 1.6
        for _, f in ipairs(MENU3.fugaces) do
            if f.vida <= 0 then
                f.vida = 0.7
                f.x, f.y = 20 + math.random() * 180, 18 + math.random() * 60
                f.vx, f.vy = -(90 + math.random() * 60), 40 + math.random() * 30
                break
            end
        end
    end
    for _, f in ipairs(MENU3.fugaces) do
        if f.vida > 0 then
            f.vida = f.vida - dt
            f.x, f.y = f.x + f.vx * dt, f.y + f.vy * dt
            local a = math.min(1, f.vida * 2)
            color(C.cian, 0.25 * a); love.graphics.line(f.x, f.y, f.x - f.vx * 0.08, f.y - f.vy * 0.08)
            color(C.blanco, a); love.graphics.rectangle("fill", math.floor(f.x), math.floor(f.y), 1, 1)
        end
    end
end

-- (menu) tu nave le da vueltas al planeta (o al agujero de gusano) de la tarjeta
-- delante = false: la mitad de atras (se dibuja antes del planeta); true: la de adelante
function MENU3.orbita(y, delante)
    local a = tiempo * 1.2
    local s = math.sin(a)
    if (s >= 0) ~= delante then return end
    local cx, cy = W / 2 + math.cos(a) * 44, y + 50 + s * 13
    local im = SPR[save.equipo.nave] or SPR.maximot
    -- fueguito del motor
    color((math.floor(tiempo * 12) % 2 == 0) and C.naranja or C.amarillo, delante and 1 or 0.5)
    love.graphics.rectangle("fill", math.floor(cx) - 1, math.floor(cy + im:getHeight() / 2), 2, 2)
    if delante then
        dibujarSprite(im, cx, cy)
    else
        love.graphics.setColor(0.55, 0.55, 0.7, 1)
        love.graphics.draw(im, math.floor(cx - im:getWidth() / 2), math.floor(cy - im:getHeight() / 2))
    end
end
-- (menu) el borde de la tarjeta brilla
function MENU3.brilloTarjeta(x, y, w, h, col)
    color(col, 0.25 + 0.2 * math.sin(tiempo * 4))
    love.graphics.rectangle("line", x - 1.5, y - 1.5, w + 3, h + 3)
end

-- (menu) AJUSTES: logo con sombra, cada opcion en su panel con flechas y el nombre en su franja
function MENU3.textosAjustes()
    local k = (save.sonido and 10 or 0) + (save.musica and 1 or 0)
    if k == MENU3.ajClave then return end
    MENU3.ajClave = k
    MENU3.ajustes[1] = "SONIDO: " .. (save.sonido and "SI" or "NO")
    MENU3.ajustes[2] = "MUSICA: " .. (save.musica and "SI" or "NO")
    MENU3.ajustes[3] = "COMO JUGAR"
    -- MENU3.ajustes[4] = "SALIR DEL JUEGO"   (antes)
    MENU3.ajustes[4] = K.LG and "LOGROS" or "SALIR DEL JUEGO"   -- (logros) LOGROS antes de SALIR
    -- if K.LG then MENU3.ajustes[5] = "SALIR DEL JUEGO" end   (antes)
    if K.LG then MENU3.ajustes[5] = "FORJA"; MENU3.ajustes[6] = "SALIR DEL JUEGO" end   -- (4.0)
end
function MENU3.tabAjustes()
    MENU3.logo("MAXIMOTOS", 24, 2)
    MENU3.textosAjustes()
    -- for k = 1, 4 do   (antes)
    --     MENU3.opcion(40, 46 + (k - 1) * 20, 120, 16, MENU3.ajustes[k], lob.ajusteSel == k and lob.foco == "contenido")
    -- end
    -- (logros) 5 opciones (con LOGROS y sus PM): un poco mas juntas
    for k = 1, #MENU3.ajustes do
        local op = MENU3.ajustes[k]
        if op == "LOGROS" then op = K.LG.textoMenu() end
        if op == "FORJA" then op = K.V4.FJ.textoMenu() end   -- (4.0) 6 opciones: mas juntas
        MENU3.opcion(40, 42 + (k - 1) * 14, 120, 12, op, lob.ajusteSel == k and lob.foco == "contenido")
    end
    local wn = textoAncho("GALAXIA INFINITA", 1)
    color(C.fondo, 0.75); love.graphics.rectangle("fill", math.floor((W - wn) / 2) - 5, 129, wn + 10, 10)
    color(C.oscuro); love.graphics.rectangle("fill", math.floor((W - wn) / 2) - 5, 138, wn + 10, 1)
    textoCentro("GALAXIA INFINITA", 131, 1, C.cian)   -- MaximotOS: nombre nuevo (Maximo lo pidio)
    textoCentro("HECHO PARA MAXIMOTOS", 143, 1, C.gris)
end

-- (menu) PAUSA: logo que se mueve y cada opcion en su panel con flechas
function MENU3.pausa()
    color(C.fondo, 0.7); love.graphics.rectangle("fill", 0, 0, W, H)
    color(C.fondo); love.graphics.rectangle("fill", 44, 50, 112, 98)   -- (menu) sin que se vea lo de atras   (4.0) antes 82
    panel(44, 50, 112, 98, C.amarillo)
    textoCentro(K.V4.EV.textoAviso(), 153, 1, K.V4.EV.activo() and C.rojo or C.gris)   -- (4.0)
    MENU3.logo("PAUSA", 58, 3, C.amarillo)
    for i, op in ipairs(K.OPS_PAUSA) do
        -- MENU3.opcion(55, 86 + (i - 1) * 20, 90, 16, op, i == pausaSel)   (antes: 2 opciones)
        if op == "LOGROS" and K.LG then op = K.LG.textoMenu() end   -- (logros) 3 opciones: mas juntas
        if op == "FORJA" then op = K.V4.FJ.textoMenu() end   -- (4.0)
        MENU3.opcion(55, 80 + (i - 1) * 17, 90, 14, op, i == pausaSel)
    end
    botones(MENU3.BOT_PAUSA, 176)
end
MENU3.BOT_PAUSA = {{"A", "OK"}, {"START", "SEGUIR"}}   -- (menu) antes era una tabla nueva en cada cuadro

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
-- ---- lo de este juego (Galaxia Maximot) ----
DMus.TONO, DMus.PULSO = 2, 0.2
DMus.BPM_DOOM, DMus.BPM_JEFE = 158, 180
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {3, 2, 1, 4}, {1, 3, 2, 4}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en run.dd.fase ("aviso", "activo", "fin" = festejo antes del rey);
-- el REY DEL FIN pelea en "rey" y "fin2" es su escena de cuando pierde
function DMus.quiere()
    local d = run and run.dd
    if not d or not d.fase then return nil end
    if d.fase == "rey" or d.fase == "fin2" then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es musicaActual (el juego le pone 0.7, o 0.25 en pausa, en cada cuadro)
function DMus.normal() return musicaActual end
-- AJUSTES: MUSICA SI / NO
function DMus.ajuste() return (save and save.musica) and 1 or 0 end
-- en "mejora" (escoger mejora) el juego sigue con su musica: la del Doomsday tambien
function DMus.pausado()
    if estado == "pausa" then return "pausa" end
    if estado ~= "jugando" and estado ~= "mejora" then return "menu" end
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
--   * Naves, enemigos y jefes: luz arriba y sombra abajo/derecha (se pinta una vez en crearSprite).
--   * El planeta grande del fondo: antes eran 3 circulos lisos; ahora es una imagen de pixeles con
--     luz de lado, sombra en tonos (dither), franjas o crateres y su brillo. Se hace UNA vez por
--     planeta (ImageData, sin canvas) y luego es un solo dibujo por cuadro (antes eran 3 circulos).
--   Todo vive en K.TEX (sin locales nuevos).
-- =====================================================================
K.TEX = {planetas = {}}
-- luz y sombra de un sprite recien hecho (img es su ImageData; lleno dice que puntos son del dibujo)
function K.TEX.sombrear(img, lleno, w, h, m)
    if w < 6 or h < 6 then return end
    local cambios = {}
    for y = 1, h do
        for x = 1, w do
            local k = (y + m) * 1000 + x + m
            if lleno[k] then
                local f = 1
                if not lleno[k - 1000] then f = 1.16
                elseif not lleno[k + 1000] or not lleno[k + 1] then f = 0.8 end
                if f ~= 1 then cambios[#cambios + 1] = {x - 1 + m, y - 1 + m, f} end
            end
        end
    end
    for _, c in ipairs(cambios) do
        local r, g, b, a = img:getPixel(c[1], c[2])
        img:setPixel(c[1], c[2], math.min(1, r * c[3]), math.min(1, g * c[3]), math.min(1, b * c[3]), a)
    end
end
-- el planeta de pixeles (se hace la primera vez que sale ese planeta y se guarda)
K.TEX.BAYER = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5}
function K.TEX.hacerPlaneta(n, col, r)
    local d = 2 * r + 3
    local id = love.image.newImageData(d, d)
    local rg = love.math.newRandomGenerator(n * 7919 + 17)
    -- crateres (planetas impares) o franjas (pares)
    local crat = {}
    if n % 2 == 1 then
        for k = 1, 4 + n % 4 do crat[k] = {rg:random() * 1.4 - 0.7, rg:random() * 1.4 - 0.7, 0.1 + rg:random() * 0.14} end
    end
    local fase = rg:random() * 6
    local niveles = {0.2, 0.28, 0.37, 0.47, 0.58}
    local c0 = r + 1
    for y = 0, d - 1 do
        for x = 0, d - 1 do
            local nx, ny = (x - c0) / (r + 0.5), (y - c0) / (r + 0.5)
            local q = nx * nx + ny * ny
            if q <= 1 then
                local nz = math.sqrt(1 - q)
                -- luz desde arriba a la izquierda
                local luz = math.max(0, -nx * 0.55 - ny * 0.55 + nz * 0.62)
                local v = 0.15 + luz * 0.5
                if n % 2 == 0 then v = v + 0.05 * math.sin(ny * 9 + fase + math.sin(nx * 3) * 0.6) end   -- franjas
                for _, c in ipairs(crat) do
                    local dx, dy = nx - c[1], ny - c[2]
                    local dd = math.sqrt(dx * dx + dy * dy)
                    if dd < c[3] then v = v - 0.07 elseif dd < c[3] + 0.06 and dy < 0 then v = v + 0.05 end   -- hoyo y su orilla
                end
                -- tonos con dither (como en los juegos de pixeles)
                local t = (v - niveles[1]) / (niveles[#niveles] - niveles[1]) * (#niveles - 1)
                local i = math.max(1, math.min(#niveles - 1, math.floor(t) + 1))
                local frac = t - (i - 1)
                local umbral = K.TEX.BAYER[(y % 4) * 4 + (x % 4) + 1] / 16
                local tono = (frac > umbral) and niveles[math.min(#niveles, i + 1)] or niveles[i]
                local a = 0.9
                if q > 0.86 and luz > 0.35 then tono = tono + 0.08 end   -- orilla con luz (atmosfera)
                id:setPixel(x, y, math.min(1, col[1] * tono * 1.1), math.min(1, col[2] * tono * 1.1), math.min(1, col[3] * tono * 1.2), a)
            end
        end
    end
    -- brillito
    for _, p in ipairs({{-0.45, -0.5}, {-0.38, -0.5}, {-0.45, -0.42}}) do
        local x, y = math.floor(c0 + p[1] * r), math.floor(c0 + p[2] * r)
        local rr, gg, bb, aa = id:getPixel(x, y)
        if aa > 0 then id:setPixel(x, y, math.min(1, rr + 0.12), math.min(1, gg + 0.12), math.min(1, bb + 0.12), aa) end
    end
    local im = love.graphics.newImage(id)
    im:setFilter("nearest", "nearest")
    return im
end
function K.TEX.planeta(n, col, r, px, py)
    local P = K.TEX.planetas
    local im = P[n]
    if not im or P[n .. "r"] ~= r then im = K.TEX.hacerPlaneta(n, col, r); P[n] = im; P[n .. "r"] = r end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(im, math.floor(px - r - 1), math.floor(py - r - 1))
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Galaxia Maximot. Los 18 LOGROS viejos (los que dan oro o llaves) se quedan igual y ahora
--   cada uno da tambien su logro nuevo con cartel (su aviso viejo ya no sale: no hay aviso doble).
--   La opcion LOGROS esta en AJUSTES (tambien con Y) y en la PAUSA. Todo vive en K.LG y K.LGX.
-- =====================================================================
K.LGX = {}
K.LGX.LISTA = {
    {id = "primer_enemigo", nombre = "PRIMER DISPARO",     txt = "DERRIBA A TU PRIMER ENEMIGO",      pts = 10},
    -- los 18 logros viejos (mismas metas; siguen dando su oro o llaves)
    {id = "v_enemigos100",  nombre = "CAZADOR",            txt = "DERRIBA A 100 ENEMIGOS",           pts = 10},
    {id = "v_enemigos1000", nombre = "EXTERMINADOR",       txt = "DERRIBA A 1000 ENEMIGOS",          pts = 25},
    {id = "v_enemigos5000", nombre = "LEYENDA GALACTICA",  txt = "DERRIBA A 5000 ENEMIGOS",          pts = 100},
    {id = "v_jefes5",       nombre = "MATA JEFES",         txt = "VENCE A 5 JEFES",                  pts = 25},
    {id = "v_jefes25",      nombre = "REY DE JEFES",       txt = "VENCE A 25 JEFES",                 pts = 100},
    {id = "v_combo25",      nombre = "COMBO X25",          txt = "HAZ UN COMBO DE 25",               pts = 25},
    {id = "v_combo100",     nombre = "COMBO X100",         txt = "HAZ UN COMBO DE 100",              pts = 100},
    {id = "v_ovni1",        nombre = "CAZA OVNIS",         txt = "DERRIBA UN OVNI",                  pts = 10},
    {id = "v_ovni10",       nombre = "EXPERTO EN OVNIS",   txt = "DERRIBA 10 OVNIS",                 pts = 50},
    {id = "v_meteoros50",   nombre = "ROMPE ROCAS",        txt = "ROMPE 50 METEOROS",                pts = 10},
    {id = "v_meteoros500",  nombre = "ESCUDO PLANETARIO",  txt = "ROMPE 500 METEOROS",               pts = 50},
    {id = "v_cazador1",     nombre = "CAZA CAZADORES",     txt = "VENCE A UN CAZADOR",               pts = 10},
    {id = "v_cazador5",     nombre = "CAZADOR EXPERTO",    txt = "VENCE A 5 CAZADORES",              pts = 25},
    -- planetas, modos y nave
    {id = "planetas_5",     nombre = "EXPLORADOR",         txt = "GANA 5 PLANETAS",                  pts = 25,  meta = 5},
    {id = "mundo2",         nombre = "NEBULOSA OSCURA",    txt = "GANA LOS 15 PLANETAS",             pts = 100},
    {id = "hidra",          nombre = "HIDRA DEL VACIO",    txt = "VENCE A LA HIDRA DEL MUNDO 2",     pts = 100},
    {id = "dificil",        nombre = "MODO DIFICIL",       txt = "ABRE EL MODO DIFICIL",             pts = 50},
    {id = "oleada_10",      nombre = "OLA INFINITA",       txt = "LLEGA A LA OLEADA 10 EN INFINITO", pts = 25,  meta = 10},
    {id = "piloto_10",      nombre = "PILOTO NIVEL 10",    txt = "SUBE TU CUENTA A NIVEL 10",        pts = 25,  meta = 10},
    -- cofres, hangar y talentos
    {id = "cofre",          nombre = "PRIMER COFRE",       txt = "ABRE UN COFRE CON UNA LLAVE",      pts = 10},
    {id = "naves_5",        nombre = "FLOTA ESTELAR",      txt = "TEN 5 NAVES EN EL HANGAR",         pts = 25,  meta = 5},
    {id = "fusion",         nombre = "FUSION",             txt = "SUBE LA RAREZA DE UN ARMA",        pts = 25},
    {id = "prestigio",      nombre = "PRESTIGIO",          txt = "SUBE EL PRESTIGIO DE ALGO",        pts = 50},
    {id = "talento",        nombre = "TALENTOSO",          txt = "COMPRA UN TALENTO",                pts = 10},
    {id = "oro_10000",      nombre = "COFRE DE ORO",       txt = "TEN 10000 DE ORO",                 pts = 25,  meta = 10000},
    -- DOOMSDAY (los 4 logros viejos de la 3.0)
    {id = "v_doomsday1",    nombre = "SOBREVIVISTE",       txt = "SOBREVIVE AL DOOMSDAY",            pts = 25},
    {id = "v_doomsday5",    nombre = "AMO DEL DOOMSDAY",   txt = "SOBREVIVE A 5 DOOMSDAY",           pts = 50},
    {id = "v_nodriza1",     nombre = "CAZA NODRIZAS",      txt = "DERRIBA LA NAVE NODRIZA",          pts = 50},
    {id = "v_reyfin1",      nombre = "ADIOS REY DEL FIN",  txt = "VENCE AL REY DEL FIN",             pts = 100},
    -- (4.0) CHOQUE DE PLANETAS y FORJA
    {id = "forja_1",        nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",         pts = 10},
    {id = "forja_10",       nombre = "HERRERO ESPACIAL",   txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},
    {id = "canon_ds",       nombre = "CANON DEL FIN",      txt = "FABRICA EL CANON DOOMSITA",        pts = 50},
    {id = "cofre_ds",       nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",           pts = 25},
    {id = "choque",         nombre = "CHOQUE DE PLANETAS", txt = "VE CHOCAR LOS PLANETAS",           pts = 25},
    {id = "bloques_10",     nombre = "CONSTRUCTOR",        txt = "PON 10 MUROS O TORRETAS",          pts = 25,  cuenta = "bloques", meta = 10},
    {id = "pedrusco_10",    nombre = "ROMPE PLANETAS",     txt = "ROMPE 10 PEDRUSCOS",               pts = 50,  secreto = true, cuenta = "pedrusco", meta = 10},
    -- secretos (salen como ??? hasta que los ganas)
    {id = "v_iman10",       nombre = "SUPER IMAN X10",     txt = "USA EL SUPER IMAN 10 VECES",       pts = 25,  secreto = true},
    {id = "horizonte",      nombre = "NAVE HORIZONTE",     txt = "COMPRALA CON DOOMSITA",            pts = 50,  secreto = true},
    {id = "derribado",      nombre = "OTRA VEZ SERA",      txt = "PIERDE UNA PARTIDA",               pts = 10,  secreto = true},
}
-- hay algo con valor mayor a "desde" en esta tabla (de tablas)?
function K.LGX.alguno(t, desde)
    for _, v in pairs(t or {}) do
        if type(v) == "table" then
            for _, x in pairs(v) do if (tonumber(x) or 0) > desde then return true end end
        elseif (tonumber(v) or 0) > desde then return true end
    end
    return false
end
-- cada medio segundo: los contadores y logros que el juego ya guarda
function K.LGX.revisar()
    local LG = K.LG
    if not save or not save.cuenta or not save.logros then return end
    local c = save.cuenta
    if (c.enemigos or 0) >= 1 then LG.ganar("primer_enemigo") end
    -- los logros viejos dan su logro nuevo
    for _, L in ipairs(LOGROS) do
        if save.logros[L.id] and LG.porId["v_" .. L.id] then LG.ganar("v_" .. L.id) end
    end
    LG.progreso("planetas_5", math.max(0, (save.nivelMax or 1) - 1))
    if (tonumber(save.nivelMax2) or 0) >= NIVELES_MAX + 1 then LG.ganar("mundo2") end
    if save.ganoMundo2 then LG.ganar("hidra") end
    if save.dificilAbierto then LG.ganar("dificil") end
    LG.progreso("oleada_10", math.max(save.mejorOleada or 0, save.mejorOleadaDif or 0))
    LG.progreso("piloto_10", save.cuentaNivel or 1)
    if cofre then LG.ganar("cofre") end
    local nn = 0
    for _ in pairs(save.tiene.nave or {}) do nn = nn + 1 end
    LG.progreso("naves_5", nn)
    if K.LGX.alguno(save.rareza, 1) then LG.ganar("fusion") end
    if K.LGX.alguno(save.prestigio, 0) then LG.ganar("prestigio") end
    if K.LGX.alguno(save.talentos, 0) then LG.ganar("talento") end
    LG.progreso("oro_10000", save.oro or 0)
    if save.tiene.nave and save.tiene.nave.horizonte then LG.ganar("horizonte") end
    if estado == "gameover" then LG.ganar("derribado") end
    if K.V4 and K.V4.revisarLogros then K.V4.revisarLogros(LG) end   -- (4.0)
end
-- el fondo de la pantalla de LOGROS: las estrellas del menu
function K.LGX.fondo()
    love.graphics.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    dibujarEstrellas()
end
K.LG = require("logros")
K.LG.iniciar({
    juego = "galaxiamaximot", ancho = W, alto = H,
    lista = K.LGX.LISTA,
    fondo = K.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,
    revisar = K.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
K.LG.enganchar()
-- la opcion LOGROS en la PAUSA (antes de SALIR AL MENU); en AJUSTES se pone sola (MENU3.textosAjustes)
table.insert(K.OPS_PAUSA, #K.OPS_PAUSA, "LOGROS")
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: en la escena de cine dos PLANETAS CHOCAN y el REY DEL FIN trae su MASCARA DE
--     METAL y TRAJE AZUL (evento.lua, el mismo archivo en todos los juegos). Mientras dura caen
--     pedazos de planeta y bajan PEDRUSCOS (enemigo nuevo: al romperse suelta 2 meteoritos).
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega.
--   * LA FORJA (forja.lua): con CHATARRA (la sueltan los enemigos y los cofres), DOOMSITA y ORO se
--     fabrican canones, armaduras, BOMBAS DOOMSITA, MISILES, MUROS, TORRETAS, la NAVE METEORA y mas.
--     Se abre en AJUSTES, en TALENTOS (boton Y) y en la PAUSA.
--     En la partida: L1 usa lo de la FORJA, R1 + L1 cambia cual (sin cosas de la FORJA, L1 sigue siendo bomba).
--   * COFRES con texturas nuevas (veta, flejes, candado) y tapa que se abre; COFRE DOOMSITA nuevo en
--     el menu, y cofres de MADERA, HIERRO, ORO y DOOMSITA que caen en la partida.
--   Todo vive en K.V4 (sin locales nuevas).
-- =====================================================================
K.V4 = {anims = {}, torretas = {}, muros = {}, sel = 1, pedT = 4, lluT = 0, hudK = -1, hudS = "", vidasAntes = 0, armT = 0}
K.V4.EV = require("evento")
K.V4.NOVEDADES = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "NUEVO 4.0: LA FORJA Y COFRES!", "NUEVO 4.0: NAVE METEORA!"}

-- ---------------------------------------------------------------- dibujos nuevos (se pintan UNA vez)
K.V4.PAL_COFRE = {   -- o orilla, L tapa clara, S brillo, W madera, G veta, B fleje, R remache, K candado, k cerradura
    {o = {0.16, 0.09, 0.04}, L = {0.82, 0.57, 0.28}, S = {1, 0.95, 0.8}, W = {0.62, 0.38, 0.16}, G = {0.42, 0.24, 0.09},
     B = {0.52, 0.55, 0.6}, R = {0.88, 0.9, 0.95}, K = {1, 0.82, 0.2}, k = {0.35, 0.22, 0.05}},          -- MADERA
    {o = {0.1, 0.08, 0.08}, L = {0.62, 0.47, 0.32}, S = {1, 1, 1}, W = {0.46, 0.33, 0.22}, G = {0.3, 0.2, 0.12},
     B = {0.38, 0.43, 0.53}, R = {0.78, 0.84, 0.95}, K = {0.85, 0.88, 0.95}, k = {0.15, 0.15, 0.2}},      -- HIERRO
    {o = {0.2, 0.1, 0.02}, L = {0.62, 0.25, 0.18}, S = {1, 1, 0.8}, W = {0.45, 0.15, 0.12}, G = {0.3, 0.08, 0.07},
     B = {0.95, 0.72, 0.15}, R = {1, 0.95, 0.55}, K = {1, 0.2, 0.3}, k = {0.5, 0.05, 0.1}},               -- ORO
    {o = {0.04, 0.01, 0.06}, L = {0.32, 0.13, 0.42}, S = {1, 0.85, 1}, W = {0.18, 0.07, 0.25}, G = {0.1, 0.03, 0.14},
     B = {0.7, 0.2, 1}, R = {1, 0.65, 1}, K = {1, 0.15, 0.3}, k = {1, 0.8, 0.85}},                         -- DOOMSITA
    -- los del menu (BRONCE, PLATA, DORADO, MAXIMOT, GALAXIA)
    {o = {0.18, 0.08, 0.03}, L = {0.78, 0.48, 0.24}, S = {1, 0.9, 0.7}, W = {0.56, 0.3, 0.14}, G = {0.38, 0.18, 0.07},
     B = {0.85, 0.5, 0.2}, R = {1, 0.78, 0.45}, K = {1, 0.85, 0.3}, k = {0.35, 0.15, 0.05}},
    {o = {0.1, 0.1, 0.14}, L = {0.6, 0.62, 0.72}, S = {1, 1, 1}, W = {0.4, 0.42, 0.52}, G = {0.28, 0.29, 0.38},
     B = {0.8, 0.84, 0.94}, R = {1, 1, 1}, K = {0.35, 0.75, 1}, k = {0.08, 0.2, 0.4}},
    {o = {0.22, 0.12, 0.02}, L = {0.95, 0.7, 0.2}, S = {1, 1, 0.85}, W = {0.78, 0.5, 0.1}, G = {0.58, 0.34, 0.05},
     B = {1, 0.88, 0.35}, R = {1, 1, 0.75}, K = {1, 0.25, 0.25}, k = {0.45, 0.05, 0.05}},
    {o = {0.12, 0.03, 0.18}, L = {0.75, 0.35, 0.85}, S = {1, 0.9, 1}, W = {0.5, 0.2, 0.68}, G = {0.34, 0.12, 0.5},
     B = {1, 0.5, 0.82}, R = {1, 0.85, 0.95}, K = {1, 0.9, 0.3}, k = {0.4, 0.2, 0.05}},
    {o = {0.02, 0.05, 0.16}, L = {0.2, 0.4, 0.85}, S = {0.85, 1, 1}, W = {0.1, 0.2, 0.55}, G = {0.05, 0.1, 0.36},
     B = {0.3, 0.9, 1}, R = {0.85, 1, 1}, K = {1, 1, 1}, k = {0.1, 0.3, 0.6}},
}
K.V4.DIB_COFRE = {   -- 12 x 10: la tapa son las 4 filas de arriba, el cuerpo las 6 de abajo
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
K.V4.DE_LOBBY = {BRONCE = 5, PLATA = 6, DORADO = 7, MAXIMOT = 8, GALAXIA = 9, DOOMSITA = 4}
function K.V4.imagen(dib, pal)
    local id = love.image.newImageData(#dib[1], #dib)
    for y = 1, #dib do
        for x = 1, #dib[y] do
            local c = pal[dib[y]:sub(x, x)]
            if c then id:setPixel(x - 1, y - 1, c[1], c[2], c[3], 1) end
        end
    end
    local im = love.graphics.newImage(id)
    im:setFilter("nearest", "nearest")
    return im
end
K.V4.cargarBase = K.cargarNuevo
function K.cargarNuevo()
    K.V4.cargarBase()
    local V4 = K.V4
    V4.tapa, V4.cuerpo, V4.entero = {}, {}, {}
    local d = V4.DIB_COFRE
    for k, pal in ipairs(V4.PAL_COFRE) do
        V4.entero[k] = V4.imagen(d, pal)
        V4.tapa[k] = V4.imagen({d[1], d[2], d[3], d[4]}, pal)
        V4.cuerpo[k] = V4.imagen({d[5], d[6], d[7], d[8], d[9], d[10]}, pal)
    end
    SPR.cofre = V4.entero[1]   -- (antes) el cofre amarillo liso de la pestana
    SPR.pedrusco1 = crearSprite({"...gggg...", ".ggwggggg.", "ggwgggGggg", "gwwgggwwgG", "ggwrggrwgG", "gGgggggggG", "ggooyyoogG", "GggoyyoggG", ".GGgoogGG.", "..GGGGGG.."})
    SPR.pedrusco2 = crearSprite({"..gggggg..", ".ggwgggGg.", "ggwwggwwgg", "gggrggrwgG", "gGggggggGG", "gggoyyoggG", "ggooyyoogG", "GggooooggG", ".GgggGgGG.", "...GGGG..."})
    SPR.meteora = crearSprite({".....y.....", "....yoy....", "...moOom...", "..mmwcwmm..", ".pmmcccmmp.", "ppmMmcmMmpp", "pMmMmmmMmMp",
                               "M.MMmmmMM.M", "..r.MoM.r..", "....o.o...."})
end

-- ---------------------------------------------------------------- COFRES del menu (textura nueva; la tapa se levanta al abrirlos)
function K.V4.cofreLobby(tc, cx, cy, s)
    local V4 = K.V4
    local k = V4.DE_LOBBY[tc.nombre] or 1
    local x, y = math.floor(cx - 6 * s), math.floor(cy - 5 * s)
    local lg = love.graphics
    local p = 0
    if cofre and s >= 4 and cofre.t > 1 then p = math.min(1, (cofre.t - 1) / 0.45) end   -- se esta abriendo
    if p > 0 then
        lg.setBlendMode("add")
        K.colorF(tc.col, 0.35 * p)
        lg.polygon("fill", x + 2 * s, y + 4 * s, x + 10 * s, y + 4 * s, x + 14 * s, y - 9 * s, x - 2 * s, y - 9 * s)
        lg.setBlendMode("alpha")
        lg.setColor(1, 0.95, 0.7, p); lg.rectangle("fill", x + s, y + 3 * s, 10 * s, s)
    end
    lg.setColor(1, 1, 1)
    lg.draw(V4.cuerpo[k], x, y + 4 * s, 0, s, s)
    if p > 0 then lg.draw(V4.tapa[k], x, y + 4 * s, -p * 1.1, s, s, 0, 4)
    else
        lg.draw(V4.tapa[k], x, y, 0, s, s)
        local b = math.floor(tiempo * 5 + k * 3) % 16   -- un brillito que recorre la tapa
        if b < 9 then lg.setColor(1, 1, 1, 0.8); lg.rectangle("fill", x + (1 + b) * s, y + s, s, s) end
    end
    if k == 4 or k >= 8 then   -- chispas de los mejores
        for i = 0, 3 do
            local a = 0.5 + 0.5 * math.sin(tiempo * 5 + i * 1.7)
            if k == 8 then color(ARCOIRIS[(i + math.floor(tiempo * 8)) % 6 + 1], a) else lg.setColor(1, 0.9, 1, a) end
            lg.rectangle("fill", x + K.BRILLO_X[i + 1] * s, y + K.BRILLO_Y[i + 1] * s, math.max(1, s * 0.5), math.max(1, s * 0.5))
        end
    end
end

-- ---------------------------------------------------------------- COFRES que caen en la partida
OBJ["1"] = {col = C.naranja,  nombre = ""}
OBJ["2"] = {col = C.gris,     nombre = ""}
OBJ["3"] = {col = C.amarillo, nombre = ""}
OBJ["4"] = {col = C.morado,   nombre = ""}
K.V4.COFRES = {
    ["1"] = {k = 1, oro = 50,  cha = 1, t1 = "COFRE DE MADERA!", t2 = "+50 ORO Y 1 CHATARRA"},
    ["2"] = {k = 2, oro = 100, cha = 3, t1 = "COFRE DE HIERRO!", t2 = "+100 ORO Y 3 CHATARRAS"},
    ["3"] = {k = 3, oro = 250, cha = 5, t1 = "COFRE DE ORO!", t2 = "+250 ORO, CHATARRA Y UN ARMA"},
    ["4"] = {k = 4, oro = 150, cha = 4, t1 = "COFRE DOOMSITA!", t2 = "+150 ORO Y DOOMSITA", ds = true},
}
function K.V4.tipoCofre()
    local r = rnd()
    if V3.enDoomsday() then return (r < 0.4) and "4" or "3" end
    if r < 0.08 then return "3" end
    if r < 0.3 then return "2" end
    return "1"
end
function K.V4.factorCofre() return K.V4.FJ.tiene("amuleto") and 2 or 1 end
function K.V4.abrirCofre(tipo, x, y)
    local V4 = K.V4
    local c = V4.COFRES[tipo]
    save.oro = save.oro + c.oro
    V4.FJ.agregar("chatarra", c.cha)
    if c.k == 3 then soltarObjeto(x, y - 20, K.ARMAS_OBJ[rnd(#K.ARMAS_OBJ)]) end
    if c.ds then
        local n = rnd(3, 5)
        save.cuenta.doomsita = (save.cuenta.doomsita or 0) + n
        flotante("+" .. n .. " DOOMSITA", x - 18, y - 8, C.rosa)
        if K.LG then K.LG.ganar("cofre_ds") end
    end
    explotar(x, y, 16, c.ds and V4.COL_DS or V4.COL_ORO)
    aviso(c.t1, c.t2, 1.6)
    sonar(SFX.cofre)
    local A, slot = V4.anims, nil   -- 4 animaciones a la vez como mucho; se reusan
    for n = 1, 4 do
        local a = A[n]
        if not a then a = {t = 9}; A[n] = a end
        if a.t >= 1 then slot = a; break end
    end
    slot = slot or A[1]
    slot.t, slot.x, slot.y, slot.k = 0, math.floor(x - 6), math.floor(math.max(34, y - 4)), c.k
end
K.V4.recogerBase = V3.recoger
function V3.recoger(o)
    if K.V4.COFRES[o.tipo] then K.V4.abrirCofre(o.tipo, o.x, o.y); return true end
    return K.V4.recogerBase(o)
end
K.V4.capBase = V3.dibujarCapsula
function V3.dibujarCapsula(o, ob)
    local c = K.V4.COFRES[o.tipo]
    if not c then return K.V4.capBase(o, ob) end
    local x, y = math.floor(o.x) - 6, math.floor(o.y + math.sin(o.t * 4) + 0.5) - 5
    color(ob.col, 0.2 + 0.12 * math.sin(o.t * 8)); love.graphics.rectangle("fill", x - 2, y - 2, 16, 14, 3, 3)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(K.V4.entero[c.k], x, y)
    local b = math.floor(tiempo * 5 + c.k * 3) % 12
    if b < 9 then love.graphics.rectangle("fill", x + 1 + b, y + 1, 1, 1) end
end
K.V4.COL_ORO = {C.amarillo, C.naranja, C.blanco}
K.V4.COL_DS = {C.morado, C.rojo, C.rosa}
function K.V4.dibujarAnims()
    local V4, lg = K.V4, love.graphics
    for n = 1, #V4.anims do
        local a = V4.anims[n]
        if a.t < 1 then
            local p, x, y = a.t, a.x, a.y
            local cols = (a.k == 4) and V4.COL_DS or V4.COL_ORO
            lg.setBlendMode("add")
            color(cols[1], (1 - p) * 0.4)
            lg.polygon("fill", x + 3, y + 4, x + 9, y + 4, x + 13, y - 12, x - 1, y - 12)
            lg.setBlendMode("alpha")
            local fin = (p > 0.7) and (1 - (p - 0.7) / 0.3) or 1
            lg.setColor(1, 1, 1, fin)
            lg.draw(V4.cuerpo[a.k], x, y + 4)
            lg.draw(V4.tapa[a.k], x, y + 4, -math.min(1, p * 3) * 1.9, 1, 1, 0, 4)
            for s = 0, 5 do
                local ang, rr = s * 1.05 + p * 4, 3 + p * 16
                color(cols[s % 3 + 1], 1 - p)
                lg.rectangle("fill", math.floor(x + 6 + math.cos(ang) * rr), math.floor(y + 3 + math.sin(ang) * rr * 0.7), 1, 1)
            end
            color(cols[1], fin)
            for s = -1, 1 do   -- monedas (o cristales) que brincan
                local h = p * 1.6
                lg.rectangle("fill", math.floor(x + 5 + s * 8 * p), math.floor(y + 2 - (h - h * h) * 26), 2, 2)
            end
        end
    end
    lg.setColor(1, 1, 1)
end

-- ---------------------------------------------------------------- PEDRUSCO: enemigo nuevo del DOOMSDAY
DEF.pedrusco = {w = 10, h = 10, vida = 5, puntos = 500, vel = 24, xp = 3}
function K.MOV.pedrusco(e, dtm)   -- baja girando y se va cargando hacia ti
    e.y = e.y + e.vel * dtm
    e.x = e.x + math.max(-22, math.min(22, (j.x - e.x) * 0.6)) * dtm
end
function K.DIBUJO.pedrusco(e)
    local f = math.floor(e.t * 4) % 2 == 0
    color(C.naranja, 0.35)   -- cola de fuego
    love.graphics.polygon("fill", e.x - 4, e.y - 3, e.x + 4, e.y - 3, e.x + (f and 1 or -1), e.y - 14)
    dibujarSprite(f and SPR.pedrusco1 or SPR.pedrusco2, e.x, e.y, K.destelloE(e))
end

-- ---------------------------------------------------------------- NAVE METEORA (solo en la FORJA)
NAVES.meteora = {nombre = "METEORA", desc = "DOS LUNAS Y MUCHO PODER", vel = 100, vidas = 4, dano = 1.4, multi = 2,
    lunas = 2, secreta = true, doomsday = true}
ORDEN.nave[#ORDEN.nave + 1] = "meteora"

-- ---------------------------------------------------------------- premios: CHATARRA y COFRES
K.V4.CHATARRA = {meteoro = 0.25, pedrusco = 1, ovni = 1, cazador = 1, nodriza = 1, reyfin = 1, mini = 0}
K.V4.CHATARRA_N = {pedrusco = 2, ovni = 3, cazador = 4, nodriza = 5, reyfin = 10}
K.V4.morirBase = V3.alMorir
function V3.alMorir(e)
    K.V4.morirBase(e)
    local V4 = K.V4
    local t = e.tipo
    local jefe = e == jefeActivo
    if rnd() < (jefe and 1 or V4.CHATARRA[t] or 0.07) then
        local n = jefe and 6 or V4.CHATARRA_N[t] or 1
        V4.FJ.agregar("chatarra", n)
        flotante("+" .. n .. " CHATARRA", e.x - 16, e.y - 6, C.gris)
    end
    if t == "pedrusco" then
        for k = -1, 1, 2 do   -- se parte en 2 meteoritos
            if #enemigos < 45 then
                crearEnemigo("meteoro")
                local m = enemigos[#enemigos]
                m.x, m.y, m.vx = e.x + k * 5, e.y, k * 18
                m.dd = e.dd
            end
        end
        if K.LG then K.LG.sumar("pedrusco", 1) end
    end
    if t == "reyfin" then soltarObjeto(e.x - 12, e.y, "4"); soltarObjeto(e.x + 12, e.y, "4")
    elseif t == "nodriza" or jefe then soltarObjeto(e.x, e.y + 4, "3")
    elseif t == "cazador" then soltarObjeto(e.x, e.y, "2")
    elseif rnd() < ((t == "ovni") and 0.5 or 0.012) * V4.factorCofre() then soltarObjeto(e.x, e.y, V4.tipoCofre()) end
end

-- ---------------------------------------------------------------- tu nave con lo de la FORJA (al empezar cada partida)
function K.V4.alEmpezar()
    local V4 = K.V4
    local F = V4.FJ
    if F.tiene("canon_ds") then j.danoBase = j.danoBase * 1.4 elseif F.tiene("canon") then j.danoBase = j.danoBase * 1.15 end
    if F.tiene("placas") then j.vidas = j.vidas + 1 end
    if F.tiene("armadura_ds") then j.escudo = math.max(j.escudo, 10) end
    if F.tiene("motor") then j.velBase = j.velBase * 1.1 end
    for k = 1, #V4.torretas do V4.torretas[k].t = 0 end
    for k = 1, #V4.muros do V4.muros[k].t = 0 end
    for k = 1, #V4.anims do V4.anims[k].t = 9 end
    V4.lluT, V4.armT, V4.vidasAntes = 0, 0, j.vidas
    V4.EV.limpiarLluvia()
end

-- ---------------------------------------------------------------- L1: BOMBA DOOMSITA, MISILES, MURO y TORRETA
K.V4.USABLES = {"bomba_ds", "misiles", "muro", "torreta"}
K.V4.NOMBRE_USO = {bomba_ds = "BOMBA DS", misiles = "MISILES", muro = "MURO", torreta = "TORRETA"}
function K.V4.hayUsables()
    local F = K.V4.FJ
    for k = 1, 4 do if F.cantidad(K.V4.USABLES[k]) > 0 then return true end end
    return false
end
function K.V4.elegido()
    local V4 = K.V4
    for k = 0, 3 do
        local i = (V4.sel + k - 1) % 4 + 1
        if V4.FJ.cantidad(V4.USABLES[i]) > 0 then V4.sel = i; return V4.USABLES[i] end
    end
    return nil
end
function K.V4.r1()
    if K.V4.r1Prueba then return true end
    if love.keyboard.isDown("e") then return true end
    for _, js in ipairs(K.listaMandos()) do
        if js:isGamepad() and js:isGamepadDown("rightshoulder") then return true end
    end
    return false
end
function K.V4.boton()   -- L1 en la partida
    local V4 = K.V4
    if V4.r1() then V4.sel = V4.sel % 4 + 1; V4.elegido(); sonar(SFX.menu) else V4.usar() end
end
function K.V4.usar()
    local V4 = K.V4
    local id = V4.elegido()
    if not id or estado ~= "jugando" then return end
    local ok = true
    if id == "bomba_ds" then
        sonar(SFX.bomba)
        temblor = 0.7
        K.borrarBalasE()
        local _, dano = stats()
        for i = 1, #enemigos do danar(enemigos[i], 30 * dano) end
        explotar(j.x, j.y - 20, 40, V4.COL_DS)
        K.onda(j.x, j.y, 160, C.morado, 0.7); K.onda(j.x, j.y, 110, C.rosa, 0.5)
        j.invencible = math.max(j.invencible, 1.5)
    elseif id == "misiles" then
        K.lanzarMisiles(8)
        j.misilPick = math.max(j.misilPick, K.dur(6))
        sonar(SFX.laser)
    elseif id == "muro" then ok = V4.poner(V4.muros, 3, 25, "YA HAY 3 MUROS")
    else ok = V4.poner(V4.torretas, 3, 20, "YA HAY 3 TORRETAS") end
    if ok then
        V4.FJ.usar(id, 1)
        if (id == "muro" or id == "torreta") and K.LG then K.LG.sumar("bloques", 1) end
        V4.elegido()
    end
end
function K.V4.poner(lista, tope, dur, lleno)   -- muros y torretas: se quedan donde los pones
    local slot
    for k = 1, tope do
        local t = lista[k]
        if not t then t = {t = 0}; lista[k] = t end
        if t.t <= 0 then slot = t; break end
    end
    if not slot then flotante(lleno, j.x - 24, j.y - 12, C.gris); sonar(SFX.golpe); return false end
    slot.t, slot.cd, slot.hp, slot.a = dur, 0.3, 12, nil
    slot.x, slot.y = math.floor(j.x), math.floor(math.max(40, j.y - 16))
    explotar(slot.x, slot.y, 8, K.V4.COL_MURO)
    sonar(SFX.objeto)
    return true
end
K.V4.COL_MURO = {C.gris, C.blanco, C.cian}
function K.V4.actualizarBloques(dt)
    local V4 = K.V4
    for k = 1, #V4.muros do
        local m = V4.muros[k]
        if m.t > 0 then
            m.t = m.t - dt
            for i = 1, #balasEnemigas do
                local b = balasEnemigas[i]
                if not b.muerto and math.abs(b.x - m.x) < 16 and math.abs(b.y - m.y) < 5 then
                    b.muerto = true; m.hp = m.hp - 1
                    explotar(b.x, b.y, 2, V4.COL_MURO)
                end
            end
            for i = 1, #enemigos do   -- los enemigos normales se estrellan (los jefes no)
                local e = enemigos[i]
                if not e.muerto and not e.vidaMax and math.abs(e.x - m.x) < 16 + e.w / 2 and math.abs(e.y - m.y) < 4 + e.h / 2 then
                    m.hp = m.hp - 2
                    matarEnemigo(e)
                end
            end
            if m.hp <= 0 then m.t = 0 end
            if m.t <= 0 then explotar(m.x, m.y, 12, V4.COL_MURO) end
        end
    end
    for k = 1, #V4.torretas do
        local t = V4.torretas[k]
        if t.t > 0 then
            t.t, t.cd = t.t - dt, t.cd - dt
            if t.cd <= 0 then
                t.cd = 0.25
                local e = K.cercano(t.x, t.y, nil, 150)
                if e then
                    local a = math.atan2(e.y - t.y, e.x - t.x)
                    local _, dano = stats()
                    t.a = a
                    local b = nuevaBala(t.x, t.y - 3, math.cos(a) * 230, math.sin(a) * 230, dano * 0.8)
                    K.limpiarBalaNueva(b)
                    b.col = C.rosa
                end
            end
        end
    end
end
function K.V4.dibujarBloques()
    local V4, lg = K.V4, love.graphics
    for k = 1, #V4.muros do
        local m = V4.muros[k]
        if m.t > 0 and not (m.t < 3 and math.floor(tiempo * 8) % 2 == 0) then
            local x, y = m.x - 15, m.y - 3
            color(K.BORDE); lg.rectangle("fill", x - 1, y - 1, 31, 8)
            for c = 0, 4 do   -- 5 bloques de metal (se van apagando al gastarse)
                local v = (c < m.hp * 5 / 12) and 1 or 0.4
                lg.setColor(0.45 * v, 0.5 * v, 0.62 * v); lg.rectangle("fill", x + c * 6, y, 5, 6)
                lg.setColor(0.75 * v, 0.82 * v, 0.95 * v); lg.rectangle("fill", x + c * 6, y, 5, 1)
                lg.setColor(0.3 * v, 0.9 * v, 1 * v); lg.rectangle("fill", x + c * 6 + 2, y + 3, 1, 1)
            end
        end
    end
    for k = 1, #V4.torretas do
        local t = V4.torretas[k]
        if t.t > 0 and not (t.t < 3 and math.floor(tiempo * 8) % 2 == 0) then
            local x, y, a = t.x, t.y, t.a or -1.57
            color(K.BORDE); lg.rectangle("fill", x - 6, y - 4, 13, 9)
            color(C.gris); lg.rectangle("fill", x - 5, y - 1, 11, 5)
            color(C.morado); lg.rectangle("fill", x - 3, y - 3, 7, 5)
            color(C.blanco); lg.rectangle("fill", math.floor(x - 0.5 + math.cos(a) * 4), math.floor(y - 1 + math.sin(a) * 4), 2, 2)
            color(C.rosa, 0.6 + 0.4 * math.sin(tiempo * 9)); lg.rectangle("fill", x, y - 1, 1, 1)
        end
    end
end

-- ---------------------------------------------------------------- DOOMSDAY 2: el choque de planetas
K.V4.forzarBase = V3.forzarDoomsday
function V3.forzarDoomsday()
    if not K.V4.EV.activo() then return end   -- (4.0) el evento termino el 28 de febrero de 2027
    K.V4.forzarBase()
    K.V4.pedT = 4
end
K.V4.escenaBase = V3.escena
function V3.escena(l1, l2, dur)
    K.V4.modoCine = (l1:sub(1, 4) == "NOOO" and "derrota") or (l1:sub(1, 5) == "ME VO" and "risa") or "furia"
    return K.V4.escenaBase(l1, l2, dur)
end
-- EL REY DEL FIN ahora es el de evento.lua (TRAJE AZUL, CAPA y MASCARA DE METAL)
K.V4.reyViejo = V3.dibujarRey   -- (antes) el REY de rectangulos con corona de la 3.0
function V3.dibujarRey(x, y, s, flash, a)
    if (a or 1) < 0.15 then return end
    local V4 = K.V4
    local d = run and run.dd
    local modo = "parado"
    if V3.cine.t > 0 then modo = V4.modoCine or "parado"
    elseif d and d.fase == "aviso" then modo = "risa"
    elseif d and d.fase == "rey" and d.t < 12 then modo = "furia" end
    V4.EV.dibujarVillano(x, y - 21 * s, s * 0.9, tiempo, modo, flash)
    love.graphics.setColor(1, 1, 1)
end
K.V4.hudBase = V3.dibujarHUD
function V3.dibujarHUD()
    local V4 = K.V4
    local d = run.dd
    if d and d.fase == "aviso" and d.t > 2 and estado ~= "gameover" then   -- los planetas chocan detras del REY
        local tc = (V3.DD_AVISO - d.t) * 1.45
        V4.EV.dibujarChoque(tc, 0, 0, W, H, 1)
        love.graphics.setColor(1, 1, 1)
        if tc > 2.2 and K.LG then K.LG.ganar("choque") end
    elseif estado ~= "gameover" and estado ~= "victoria" then
        local id = V4.hayUsables() and V4.elegido()
        if id then   -- que tienes listo para L1
            local n = V4.FJ.cantidad(id)
            local k = V4.sel * 100 + n + (usaTeclado and 5000 or 0)
            if k ~= V4.hudK then V4.hudK = k; V4.hudS = (usaTeclado and "Q: " or "L1: ") .. V4.NOMBRE_USO[id] .. " " .. n end
            texto(V4.hudS, 2, H - 10, 1, C.rosa)
        end
    end
    V4.hudBase()
end
K.V4.encimaBase = V3.dibujarEncima
function V3.dibujarEncima()
    local V4 = K.V4
    V4.dibujarBloques()
    V4.dibujarAnims()
    if V4.lluT > 0 then V4.EV.dibujarLluvia(W, H); love.graphics.setColor(1, 1, 1) end
    V4.encimaBase()
end
K.V4.actBase = V3.actualizar
function V3.actualizar(dt)
    K.V4.actBase(dt)
    local V4 = K.V4
    local f = run.dd and run.dd.fase
    for k = 1, #V4.anims do local a = V4.anims[k]; if a.t < 1 then a.t = a.t + dt end end
    local llueve = f == "activo" or f == "rey" or f == "fin"
    if llueve then V4.lluT = 3 end
    if V4.lluT > 0 then V4.lluT = V4.lluT - dt; V4.EV.lluvia(dt, llueve and 25 or 0) end   -- (sin DOOMSDAY no se mueve nada)
    V4.actualizarBloques(dt)
    if f == "activo" or f == "rey" then
        V4.pedT = V4.pedT - dt
        if V4.pedT <= 0 then
            V4.pedT = 5 + rnd() * 3
            if #enemigos < 35 then crearEnemigo("pedrusco"); enemigos[#enemigos].dd = true end
        end
    end
    -- ARMADURA DOOMSITA: el escudo regresa cada 25 segundos
    if V4.FJ.tiene("armadura_ds") then
        if j.escudo > 0 then V4.armT = 0
        else
            V4.armT = V4.armT + dt
            if V4.armT >= 25 then V4.armT = 0; j.escudo = 6; flotante("ESCUDO DS", j.x - 14, j.y - 10, C.rosa) end
        end
    end
    -- BOTIQUIN: cuando te quedas con 1 vida te da otra
    if j.vidas == 1 and V4.vidasAntes > 1 and V4.FJ.cantidad("botiquin") > 0 then
        V4.FJ.usar("botiquin", 1)
        j.vidas = 2
        flotante("BOTIQUIN! +1 VIDA", j.x - 24, j.y - 14, C.verde)
        sonar(SFX.objeto)
    end
    V4.vidasAntes = j.vidas
end

-- ---------------------------------------------------------------- menus
table.insert(K.OPS_PAUSA, #K.OPS_PAUSA, "FORJA")   -- antes de SALIR AL MENU
function K.V4.lineaLobby()   -- el aviso del evento y las novedades se turnan
    local V4 = K.V4
    local n = math.floor(tiempo / 3) % 6
    if n % 2 == 0 then return V4.EV.textoAviso(), V4.EV.activo() and C.rojo or C.gris end
    return V4.NOVEDADES[(n + 1) / 2], C.naranja
end

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa K.LGX.revisar)
function K.V4.revisarLogros(LG)
    local F = K.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0, 1)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("canon_ds") then LG.ganar("canon_ds") end
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
K.V4.ICONO = {}
function K.V4.hacerIconos()   -- (en una funcion: el archivo ya casi llega a las 200 locales)
    local g = love.graphics
    local I = K.V4.ICONO
    local CH, DS, DS2 = {0.62, 0.64, 0.72}, {0.62, 0.2, 0.9}, {1, 0.2, 0.35}
    local NEG, BLA, AMA = {0.2, 0.2, 0.26}, {1, 1, 1}, {1, 0.85, 0.3}
    local function r(c, x, y, w, h) g.setColor(c[1], c[2], c[3]); g.rectangle("fill", x, y, w, h) end
    local function canon(x, y, c1, c2)
        r(NEG, x + 4, y + 10, 8, 5); r(c1, x + 5, y + 3, 6, 9); r(c2, x + 4, y + 1, 8, 3)
        g.setColor(1, 1, 1, 0.5); g.rectangle("fill", x + 6, y + 4, 1, 7)
    end
    I.canon = function(x, y) canon(x, y, CH, AMA) end
    I.canon_ds = function(x, y)
        g.setColor(0.8, 0.2, 1, 0.3 + 0.15 * math.sin(tiempo * 5)); g.circle("fill", x + 8, y + 8, 8, 12)
        canon(x, y, DS, DS2)
    end
    I.placas = function(x, y)
        r(NEG, x + 2, y + 2, 12, 12); r(CH, x + 3, y + 3, 10, 10)
        r(NEG, x + 3, y + 7, 10, 1); r(NEG, x + 7, y + 3, 1, 10)
        r(BLA, x + 4, y + 4, 1, 1); r(BLA, x + 11, y + 4, 1, 1); r(BLA, x + 4, y + 11, 1, 1); r(BLA, x + 11, y + 11, 1, 1)
    end
    I.armadura_ds = function(x, y)
        g.setColor(DS[1], DS[2], DS[3]); g.polygon("fill", x + 2, y + 2, x + 14, y + 2, x + 14, y + 9, x + 8, y + 15, x + 2, y + 9)
        r(DS2, x + 7, y + 4, 2, 8); g.setColor(1, 1, 1, 0.45); g.rectangle("fill", x + 3, y + 3, 2, 6)
    end
    I.bomba_ds = function(x, y)
        g.setColor(DS[1], DS[2], DS[3]); g.circle("fill", x + 8, y + 10, 5.5, 12)
        r(NEG, x + 7, y + 2, 2, 3); r(AMA, x + 9, y + 1, 2, 2); g.setColor(1, 0.7, 1); g.rectangle("fill", x + 5, y + 7, 2, 2)
    end
    I.misiles = function(x, y)
        for k = 0, 2 do r(BLA, x + 2 + k * 5, y + 5, 3, 7); r(DS2, x + 2 + k * 5, y + 2, 3, 3); r(AMA, x + 3 + k * 5, y + 12, 1, 3) end
    end
    I.botiquin = function(x, y)
        r(CH, x + 6, y + 2, 4, 2); r(BLA, x + 2, y + 4, 12, 10)
        r(DS2, x + 7, y + 5, 2, 8); r(DS2, x + 4, y + 8, 8, 2)
    end
    I.muro = function(x, y)
        for f = 0, 1 do
            for c = 0, 2 do r(CH, x + 1 + c * 5, y + 4 + f * 5, 4, 4); r(BLA, x + 1 + c * 5, y + 4 + f * 5, 4, 1); r(C.cian, x + 2 + c * 5, y + 6 + f * 5, 1, 1) end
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
    I.motor = function(x, y)
        r(CH, x + 4, y + 2, 8, 5); r(NEG, x + 5, y + 7, 6, 2); r(DS, x + 5, y + 9, 6, 3); g.setColor(1, 0.6, 1); g.rectangle("fill", x + 6, y + 12, 4, 3)
    end
    I.nave_ds = function(x, y)
        g.setColor(1, 1, 1); if SPR.meteora then g.draw(SPR.meteora, x + 1, y + 2) end
    end
    I.vender = function(x, y)
        g.setColor(1, 0.85, 0.25); g.circle("fill", x + 10, y + 10, 5, 12)
        r(BLA, x + 9, y + 7, 2, 6); r(CH, x + 1, y + 2, 7, 5); r(NEG, x + 3, y + 3, 2, 2)
    end
end
K.V4.hacerIconos()
K.V4.RECETAS = {
    {id = "canon", nombre = "CANON DE CHATARRA", cat = "ARMAS", txt = "TUS ARMAS PEGAN 15% MAS",
     costo = {chatarra = 8, oro = 500}},
    {id = "canon_ds", nombre = "CANON DOOMSITA", cat = "ARMAS", txt = "TUS ARMAS PEGAN 40% MAS",
     costo = {doomsita = 30, chatarra = 15}, requiere = "canon"},
    {id = "placas", nombre = "PLACAS DE CHATARRA", cat = "ARMADURAS", txt = "+1 VIDA EN CADA PARTIDA",
     costo = {chatarra = 6, oro = 400}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "ESCUDO QUE VUELVE CADA 25 SEG",
     costo = {doomsita = 25, chatarra = 12}, requiere = "placas"},
    {id = "bomba_ds", nombre = "BOMBA DOOMSITA", cat = "MUNICION", txt = "L1: LIMPIA TODA LA PANTALLA",
     costo = {doomsita = 10, chatarra = 3}, cuantos = 2, max = 6},
    {id = "misiles", nombre = "CAJA DE MISILES", cat = "MUNICION", txt = "L1: 8 MISILES Y MAS POR 6 SEG",
     costo = {chatarra = 3, oro = 150}, cuantos = 3, max = 9},
    {id = "botiquin", nombre = "BOTIQUIN ESPACIAL", cat = "MUNICION", txt = "+1 VIDA CUANDO TE QUEDA 1",
     costo = {chatarra = 4, oro = 200}, cuantos = 2, max = 4},
    {id = "muro", nombre = "MURO ESPACIAL", cat = "BLOQUES", txt = "L1: TAPA BALAS Y ENEMIGOS",
     costo = {chatarra = 2, oro = 100}, cuantos = 4, max = 12},
    {id = "torreta", nombre = "TORRETA FIJA", cat = "BLOQUES", txt = "L1: DISPARA SOLA 20 SEG",
     costo = {chatarra = 6, oro = 250}, cuantos = 2, max = 6},
    {id = "amuleto", nombre = "AMULETO DE COFRES", cat = "OBJETOS", txt = "CAEN EL DOBLE DE COFRES",
     costo = {doomsita = 15, chatarra = 5}},
    {id = "motor", nombre = "MOTOR DOOMSITA", cat = "OBJETOS", txt = "10% MAS RAPIDO Y FUEGO MORADO",
     costo = {doomsita = 20, chatarra = 6}},
    {id = "nave_ds", nombre = "NAVE METEORA", cat = "OBJETOS", txt = "NAVE CON 2 LUNAS. VE A EQUIPO",
     costo = {doomsita = 40, chatarra = 20}},
    {id = "vender", nombre = "VENDER 5 CHATARRAS", cat = "OBJETOS", txt = "TE PAGAN 150 DE ORO",
     costo = {chatarra = 5}, repetir = true},
}
table.foreachi(K.V4.RECETAS, function(_, r) r.icono = K.V4.ICONO[r.id] end)   -- (sin for: no caben mas locales)
function K.V4.alFabricar(id)
    local V4 = K.V4
    if id == "vender" then save.oro = save.oro + 150
    elseif id == "nave_ds" then save.tiene.nave.meteora = true end
    for k, u in ipairs(V4.USABLES) do if u == id then V4.sel = k end end   -- lo que acabas de hacer queda listo
    guardar()
end
K.V4.FJ = require("forja")
K.V4.FJ.iniciar({
    juego = "galaxiamaximot", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = C.rosa,
         tener = function() return save and save.cuenta.doomsita or 0 end,
         gastar = function(n) save.cuenta.doomsita = math.max(0, (save.cuenta.doomsita or 0) - n) end},
        {id = "chatarra", nombre = "CHATARRA", corto = "CHATARRA", col = {0.62, 0.64, 0.72}},   -- la guarda la FORJA
        {id = "oro", nombre = "ORO", corto = "ORO", col = C.amarillo,
         tener = function() return save and save.oro or 0 end,
         gastar = function(n) save.oro = math.max(0, save.oro - n) end},
    },
    recetas = K.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = K.V4.alFabricar,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
K.V4.FJ.enganchar()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "GALAXIA MAXIMOT", guardar = function() if save then guardar() end end})
