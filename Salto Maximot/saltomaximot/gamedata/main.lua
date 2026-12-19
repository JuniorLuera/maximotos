-- =====================================================================
-- SALTO MAXIMOT  -  juego de plataformas original para maximotOS (LOVE 11.x)
-- =====================================================================
-- VOLTIO, un robot grunon, apago los colores de la ISLA PIXEL.
-- MAXI, el robotito, cruza 5 mundos (PRADERA, CUEVA, CIELO, VOLCAN, ESPACIO) y 20 niveles
-- hasta la torre de VOLTIO.
--   * chispas: se juntan y compran colores para MAXI
--   * 3 gemas escondidas por nivel (33 en total = MAXI ARCOIRIS)
--   * cristales: golpealos desde abajo. Algunos dan DOBLE SALTO o ESCUDO
--   * antenas: guardan tu avance dentro del nivel
--   * bloques invisibles: salta donde menos te lo esperas
--
-- Consola: cruceta/stick mover, A saltar (mantener = mas alto),
--          B correr, Start pausa, Select+Start salir
-- PC:      WASD o flechas mover, W/espacio/Z saltar, Shift/X/K correr, Enter pausa, Esc atras
-- MaximotOS (Maximo pidio "muchisimo contenido"): MUNDO 6 GLACIAR (3 niveles + el jefe GLACIO),
--   4 enemigos nuevos, ARMAS (B o Y disparan; X/K en la PC) y un menu ARMAS para comprarlas.
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 33 logros con cartel, sonido y su pantalla (TITULO y PAUSA).
--   * (texturas) TEXTURAS NUEVAS: tierra, piedra, roca y ladrillos con motitas, piedritas y grietas
-- =====================================================================
local W, H = 200, 200
local canvas
local escala, offX, offY = 4, 0, 0
local rnd = love.math.random
-- MaximotOS (Maximo dijo que era "muy repetitivo"): aqui van las NOVEDADES (mecanicas, enemigos,
-- metas distintas y estrellas). Todo en una tabla para no llenar el archivo de variables nuevas.
local NV = {}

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
    -- MaximotOS: faltaban (el mapa dice "(MAS DIFICIL)" y salia en blanco)
    ["("]={"01","10","10","10","01"}, [")"]={"10","01","01","01","10"}, ["="]={"000","111","000","111","000"},
    ["*"]={"000","101","010","101","000"},
}

local function glifo(ch) return GLIFOS[ch] or GLIFOS[ch:upper()] or GLIFOS[" "] end

--[==[ antes: cada letra era un rectangulo por pixel (cientos de llamadas por cuadro, muy lento en la consola)
local function textoAncho(s, t)
    s = tostring(s)
    local w = 0
    for i = 1, #s do w = w + #glifo(s:sub(i, i))[1] + 1 end
    return math.max(0, w - 1) * (t or 1)
end

local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    x = math.floor(x); y = math.floor(y)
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
]==]
-- MaximotOS: las mismas letras pixel, pero hechas UNA vez como fuente de imagen (ImageFont):
-- cada texto es una sola llamada. Se guarda cada frase ya limpia y su ancho para no repetir el trabajo.
NV.txtLimpio, NV.txtAncho, NV.txtN = {}, {}, 0
function NV.prepararTexto(s)
    local limpio, w = {}, 0
    for i = 1, #s do
        local ch = s:sub(i, i)
        local g = glifo(ch)
        if not (rawget(GLIFOS, ch) or rawget(GLIFOS, ch:upper())) then ch = " " end
        limpio[i] = ch
        w = w + #g[1] + 1
    end
    if NV.txtN > 600 then NV.txtLimpio, NV.txtAncho, NV.txtN = {}, {}, 0 end   -- no crece sin fin
    NV.txtN = NV.txtN + 1
    NV.txtLimpio[s] = table.concat(limpio)
    NV.txtAncho[s] = math.max(0, w - 1)
end

function NV.crearFuente()
    local lista = {}
    for k in pairs(GLIFOS) do lista[#lista + 1] = k end
    for b = 97, 122 do   -- minusculas con la forma de la mayuscula (la x chiquita ya existe)
        local ch = string.char(b)
        if not rawget(GLIFOS, ch) then lista[#lista + 1] = ch end
    end
    table.sort(lista)
    local ancho = 1
    for _, ch in ipairs(lista) do ancho = ancho + #glifo(ch)[1] + 1 end
    local img = love.image.newImageData(ancho, 5)
    local x = 0
    local function separador() for y = 0, 4 do img:setPixel(x, y, 1, 0, 1, 1) end; x = x + 1 end
    separador()
    for _, ch in ipairs(lista) do
        local g = glifo(ch)
        for f = 1, 5 do
            for c = 1, #g[f] do
                if g[f]:sub(c, c) == "1" then img:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
            end
        end
        x = x + #g[1]
        separador()
    end
    NV.fuente = love.graphics.newImageFont(img, table.concat(lista), 1)
    NV.fuente:setFilter("nearest", "nearest")
    love.graphics.setFont(NV.fuente)
end

local function textoAncho(s, t)
    s = tostring(s)
    if not NV.txtAncho[s] then NV.prepararTexto(s) end
    return NV.txtAncho[s] * (t or 1)
end

local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    s = tostring(s)
    local l = NV.txtLimpio[s]
    if not l then NV.prepararTexto(s); l = NV.txtLimpio[s] end
    love.graphics.print(l, math.floor(x), math.floor(y), 0, t, t)
end

local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end

local function textoArcoiris(s, y, t, ondula)
    local x = math.floor((W - textoAncho(s, t)) / 2)
    local tm = love.timer.getTime()
    for i = 1, #s do
        local dy = ondula and math.floor(math.sin(tm * 3 + i) * 2) or 0
        local ch = s:sub(i, i)
        texto(ch, x, y + dy, t, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * t
    end
end

-- =====================================================================
-- (lo de arriba: colores y letras pixel, compartido con Galaxia Maximot)
-- =====================================================================

local T = 10              -- tamano de un bloque en pixeles
local FILAS = 20          -- alto de los niveles en bloques (toda la pantalla)

C.marron   = {0.55, 0.33, 0.18}
C.verdeOsc = {0.12, 0.55, 0.28}
C.negro    = {0.03, 0.03, 0.06}

local tiempo, temblor, finEspera = 0, 0, 0

-- ------------------------------------------------------------------ sprites
local PAL = {
    w = C.blanco, g = C.gris, k = C.oscuro, r = C.rojo, o = C.naranja, y = C.amarillo,
    v = C.verde, a = C.azul, m = C.morado, p = C.rosa, c = C.cian, n = C.marron,
    d = C.verdeOsc, b = C.negro,
}

-- cambio: tabla letra -> letra para recolorear (colores de MAXI)
local function crearSprite(mapa, cambio)
    local h, w = #mapa, 0
    for _, fila in ipairs(mapa) do w = math.max(w, #fila) end
    local img = love.image.newImageData(w, h)
    for y = 1, h do
        for x = 1, #mapa[y] do
            local ch = mapa[y]:sub(x, x)
            if cambio and cambio[ch] then ch = cambio[ch] end
            local col = PAL[ch]
            if col then img:setPixel(x - 1, y - 1, col[1], col[2], col[3], 1) end
        end
    end
    local im = love.graphics.newImage(img)
    im:setFilter("nearest", "nearest")
    return im
end

-- MAXI: el robotito (8x10). La letra "a" es su color (cambia con la tienda)
local MAXI_CABEZA = {
    "....y...",
    "....g...",
    "..aaaaa.",
    ".aacccca",
    ".aacbcba",
    ".aacccca",
    "..aaaaa.",
}
local function maxiCon(abajo)
    local t = {}
    for i, f in ipairs(MAXI_CABEZA) do t[i] = f end
    for _, f in ipairs(abajo) do t[#t + 1] = f end
    return t
end
local MAXI = {
    quieto = maxiCon({".gaaaaag", "..a..a..", ".bb..bb."}),
    paso1  = maxiCon({".gaaaaag", "..a...a.", ".bb...bb"}),
    paso2  = maxiCon({".gaaaaag", "...aa...", "..bbbb.."}),
    salto  = maxiCon({"gaaaaaag", ".a....a.", "bb....bb"}),
}

-- (4.0) colores fijos para chispazo (antes se creaba una tabla nueva en cada chispazo)
NV.K_AB, NV.K_GB, NV.K_CB, NV.K_NA = {C.amarillo, C.blanco}, {C.gris, C.blanco}, {C.cian, C.blanco}, {C.naranja, C.amarillo}
NV.K_MA, NV.K_BG, NV.K_CBM, NV.K_VB = {C.marron, C.amarillo}, {C.blanco, C.gris}, {C.cian, C.blanco, C.morado}, {C.verde, C.blanco}
NV.K_B, NV.K_CBA = {C.blanco}, {C.cian, C.blanco, C.azul}
local SKINS = {
    {id = "clasico",  nombre = "CLASICO",  costo = 0,   cuerpo = "a"},
    {id = "fuego",    nombre = "FUEGO",    costo = 150, cuerpo = "r"},
    {id = "menta",    nombre = "MENTA",    costo = 300, cuerpo = "v"},
    {id = "noche",    nombre = "NOCHE",    costo = 500, cuerpo = "m"},
    {id = "oro",      nombre = "ORO",      costo = 800, cuerpo = "y"},
    {id = "arcoiris", nombre = "ARCOIRIS", costo = 0,   cuerpo = "p", gemas = 33},
    -- MaximotOS: personajes nuevos (Maximo pidio poder cambiar de personaje). Misma forma de cuerpo,
    -- otra cabeza; la letra "a" se pinta del color del personaje
    {id = "gato", nombre = "GATO", costo = 200, cuerpo = "o", cabeza = {
        ".a....a.",
        ".aa..aa.",
        ".aaaaaa.",
        "aawbawba",
        "aaaaaaaa",
        "aaappaaa",
        ".aaaaaa.",
    }},
    {id = "alien", nombre = "ALIEN", costo = 400, cuerpo = "v", cabeza = {
        "y......y",
        ".g....g.",
        "..aaaa..",
        ".aaaaaa.",
        "abbaabba",
        ".aaaaaa.",
        "..aaaa..",
    }},
    {id = "dino", nombre = "DINO", costo = 600, cuerpo = "d", cabeza = {
        "...yy...",
        "..aaaay.",
        ".aaaaaa.",
        ".aawbaaa",
        ".aaaaaaa",
        ".aawwwa.",
        "..aaaa..",
    }},
    -- MaximotOS: personajes que se ganan con ESTRELLAS (3 por nivel)
    {id = "conejo", nombre = "CONEJO", costo = 0, estrellas = 12, cuerpo = "w", cabeza = {
        ".aa..aa.",
        ".ap..pa.",
        ".aa..aa.",
        ".aaaaaa.",
        "aabaabaa",
        "aaaaaaaa",
        ".aappaa.",
    }},
    {id = "pinguino", nombre = "PINGUINO", costo = 0, estrellas = 24, cuerpo = "k", cabeza = {
        "..aaaa..",
        ".aaaaaa.",
        "aawwwwaa",
        "awbwwbwa",
        "awwoowwa",
        "aawwwwaa",
        ".aaaaaa.",
    }},
    {id = "fantasma", nombre = "FANTASMA", costo = 0, estrellas = 40, cuerpo = "c", cabeza = {
        "..aaaa..",
        ".aaaaaa.",
        "aaaaaaaa",
        "aabaabaa",
        "aabaabaa",
        "aaaaaaaa",
        "a.aa.aa.",
    }},
}
local SPR_PERS = {}    -- [id][cuadro], solo personajes con cabeza propia
local COLORES_ARCO = {"r", "o", "y", "v", "a", "m"}
local SPR_MAXI = {}    -- [letra][cuadro]
local SPR = {}

--[==[ antes: sprites chiquitos sin contorno ni sombras (los de ahora estan en NV.cargarArte)
local function cargarSprites()
    for _, l in ipairs({"a", "r", "v", "m", "y", "p", "o"}) do
        SPR_MAXI[l] = {}
        local cambio = {a = l}
        if l == "y" then cambio.y = "w" end      -- MAXI dorado: foco blanco
        for nombre, mapa in pairs(MAXI) do SPR_MAXI[l][nombre] = crearSprite(mapa, cambio) end
    end
    -- personajes nuevos: su cabeza + el cuerpo de MAXI de cada cuadro
    for _, s in ipairs(SKINS) do
        if s.cabeza then
            SPR_PERS[s.id] = {}
            for nombre, mapa in pairs(MAXI) do
                local t = {}
                for i, f in ipairs(s.cabeza) do t[i] = f end
                for i = #MAXI_CABEZA + 1, #mapa do t[#t + 1] = mapa[i] end
                SPR_PERS[s.id][nombre] = crearSprite(t, {a = s.cuerpo})
            end
        end
    end
    SPR.gota1 = crearSprite({
        "..vvvv..",
        ".vvvvvv.",
        "vvwvvwvv",
        "vvbvvbvv",
        "vvvvvvvv",
        ".vvvvvv.",
    })
    SPR.gota2 = crearSprite({
        "........",
        "..vvvv..",
        ".vvvvvv.",
        "vvwvvwvv",
        "vvbvvbvv",
        "vvvvvvvv",
    })
    SPR.erizo1 = crearSprite({
        "m..m..m.",
        ".mmmmmm.",
        "mmmmmmmm",
        "mmmmwbmm",
        "mmmmmmmm",
        ".mmmmmm.",
        ".b.bb.b.",
    })
    SPR.erizo2 = crearSprite({
        ".m..m..m",
        ".mmmmmm.",
        "mmmmmmmm",
        "mmmmwbmm",
        "mmmmmmmm",
        ".mmmmmm.",
        "b.b..b.b",
    })
    SPR.dron1 = crearSprite({
        "ggg...ggg",
        "....k....",
        "..rrrrr..",
        ".rrwbwrr.",
        ".rrrrrrr.",
        "..rrrrr..",
        "...k.k...",
    })
    SPR.dron2 = crearSprite({
        "...ggg...",
        "....k....",
        "..rrrrr..",
        ".rrwbwrr.",
        ".rrrrrrr.",
        "..rrrrr..",
        "...k.k...",
    })
    -- MaximotOS: murcielago y platillo
    SPR.murci1 = crearSprite({"m.......m", "mm.....mm", "mmmmrmmmm", ".mmwmwmm.", "..mmmmm..", "...m.m..."})
    SPR.murci2 = crearSprite({".........", "...mmm...", ".mmmrmmm.", "mmmwmwmmm", "m.mmmmm.m", "...m.m..."})
    SPR.platillo1 = crearSprite({"...ccc...", "..cwwwc..", "ggggggggg", "gyggyggyg", ".ggggggg.", "..k...k.."})
    SPR.platillo2 = crearSprite({"...ccc...", "..cwwwc..", "ggggggggg", "ggyggyggg", ".ggggggg.", "..k...k.."})
    SPR.rana1 = crearSprite({
        ".v....v.",
        "vwv..vwv",
        "vbvvvvbv",
        "vvvvvvvv",
        "vvyyyyvv",
        ".vvvvvv.",
        "vv....vv",
    })
    SPR.rana2 = crearSprite({
        ".v....v.",
        "vwv..vwv",
        "vbvvvvbv",
        "vvvvvvvv",
        "vvyyyyvv",
        "v.vvvv.v",
        "v......v",
    })
    SPR.fuego = crearSprite({
        "..oo..",
        ".oyyo.",
        "oyywyo",
        "oyyyyo",
        ".oyyo.",
        "..oo..",
    })
    SPR.propulsor = crearSprite({
        "..gggg..",
        ".gaaaag.",
        ".gawwag.",
        ".gaaaag.",
        ".gaaaag.",
        "..g..g..",
        "..o..o..",
        "..y..y..",
    })
    SPR.escudo = crearSprite({
        "..ccc..",
        ".c...c.",
        "c.w...c",
        "c.....c",
        "c.....c",
        ".c...c.",
        "..ccc..",
    })
    -- MaximotOS (idea de Maximo): power-ups nuevos
    SPR.iman = crearSprite({
        "ww....ww",
        "rr....rr",
        "rr....rr",
        "rr....rr",
        "rrr..rrr",
        ".rrrrrr.",
        "..rrrr..",
    })
    SPR.zapatos = crearSprite({
        "..rrr...",
        "..rwr...",
        "..rrrrr.",
        ".rrrrrrr",
        "wwwwwwww",
        ".k.k.k..",
    })
    SPR.paraguas = crearSprite({
        "...pp...",
        ".pppppp.",
        "pppwpppp",
        "....n...",
        "....n...",
        "....n...",
        "..n.n...",
        "...n....",
    })
    SPR.traje = crearSprite({
        "...o....",
        "..oyo...",
        ".oyyo.o.",
        ".oyywyo.",
        "oyywwyyo",
        "oyywwyyo",
        ".oyyyyo.",
        "..oooo..",
    })
    SPR.jetpack = crearSprite({
        ".gg..gg.",
        "gccggccg",
        "gcwggcwg",
        "gccggccg",
        ".gg..gg.",
        ".o....o.",
        ".y....y.",
    })
    SPR.estrella = crearSprite({
        "...y...",
        "..yyy..",
        "yyywyyy",
        ".yyyyy.",
        "..yyy..",
        ".yy.yy.",
        "y.....y",
    })
    -- MaximotOS: enemigos y objetos nuevos (dibujos originales)
    SPR.topo = crearSprite({"..nnnn..", ".nnnnnn.", "nwbnnwbn", "nnnppnnn", "nnnnnnnn", ".nnnnnn.", "wn....nw"})
    SPR.estalactita = crearSprite({"kggggk", "kggggk", ".kggk.", ".kgwk.", ".kggk.", "..gk..", "..gk..", "..gk..", "...k.."})
    SPR.pajaro1 = crearSprite({"a.......a", "aa.....aa", ".aawwwaa.", "..wwbwwoo", "..wwwww..", "...y.y..."})
    SPR.pajaro2 = crearSprite({".........", "...www...", "aawwbwwoo", "aawwwwwaa", "a.wwwww.a", "...y.y..."})
    SPR.torreta = crearSprite({"..kkkk..", ".kggggk.", "kggrrggk", "kgrwwrgk", "kggrrggk", ".kggggk.", "..kkkk..", ".kkkkkk."})
    SPR.bomba = crearSprite({".....yo.", "....n...", "..kkkk..", ".kkgkkk.", "kkwbkwbk", "kkkkkkkk", ".kkkkkk.", "..b..b.."})
    SPR.llave = crearSprite({".yy......", "y..yyyyyy", "y..y..y.y", ".yy......"})
    SPR.bateria = crearSprite({"..gg..", ".kkkk.", ".kvvk.", ".kwvk.", ".kvvk.", ".kvvk.", ".kvvk.", ".kkkk."})
    SPR.reloj = crearSprite({".r...r.", "..www..", ".wwkww.", "wwwkwww", "wwwkkww", ".wwwww.", "..www.."})
    local VOLTIO = {
        "........yy........",
        ".......gyyg.......",
        "........gg........",
        "..gggggggggggggg..",
        ".gkkkkkkkkkkkkkkg.",
        ".gkrrrkkkkkkrrrkg.",
        ".gkrwrkkkkkkrwrkg.",
        ".gkrrrkkkkkkrrrkg.",
        ".gkkkkkkkkkkkkkkg.",
        ".gkkyykyykyykyykg.",
        ".gkkkkkkkkkkkkkkg.",
        "..gggggggggggggg..",
        "...gaaaaaaaaaag...",
        "gggga..yyyy..agggg",
        "g..ga...yy...ag..g",
        "...gaaaaaaaaaag...",
        "...gg........gg...",
        "..ggg........ggg..",
    }
    SPR.voltio = crearSprite(VOLTIO)
    SPR.voltioEnojado = crearSprite(VOLTIO, {r = "o", a = "r"})
end
]==]
-- MaximotOS: dibujos nuevos (con contorno, sombras y mas cuadros de animacion)
local function cargarSprites() NV.cargarArte() end

-- ------------------------------------------------------------------ ARTE NUEVO (MaximotOS: "optimizalos, los sprites, todo")
-- colores extra: tonos oscuros (sombra) y claros (brillo) para que los dibujos tengan volumen
PAL.l = {0.82, 0.84, 0.92}; PAL.z = {0.14, 0.13, 0.22}; PAL.R = {0.62, 0.1, 0.16}; PAL.O = {0.74, 0.36, 0.06}
PAL.Y = {0.86, 0.6, 0.1}; PAL.e = {0.62, 1, 0.55}; PAL.C = {0.08, 0.5, 0.66}; PAL.M = {0.36, 0.18, 0.6}
PAL.P = {0.72, 0.2, 0.5}; PAL.N = {0.33, 0.19, 0.1}; PAL.t = {0.98, 0.8, 0.6}; PAL.A = {0.12, 0.3, 0.68}
PAL.h = {0.62, 0.82, 1}; PAL.D = {0.06, 0.32, 0.16}; PAL.b = {0.08, 0.06, 0.14}

function NV.imagenDe(mapa, pal)
    local h, w = #mapa, 0
    for _, f in ipairs(mapa) do w = math.max(w, #f) end
    local img = love.image.newImageData(w, h)
    for y = 1, h do
        local fila = mapa[y]
        for x = 1, #fila do
            local ch = fila:sub(x, x)
            local col = (pal and pal[ch]) or PAL[ch]
            if col then img:setPixel(x - 1, y - 1, col[1], col[2], col[3], 1) end
        end
    end
    return img
end
function NV.sprite(mapa, pal)
    local im = love.graphics.newImage(NV.imagenDe(mapa, pal))
    im:setFilter("nearest", "nearest")
    return im
end
-- el cuerpo de cada personaje: color, sombra (A) y brillo (h)
function NV.palCuerpo(letra)
    local b = PAL[letra] or PAL.a
    local p = {a = b, A = {b[1] * 0.58, b[2] * 0.58, b[3] * 0.62 + 0.04},
        h = {b[1] + (1 - b[1]) * 0.5, b[2] + (1 - b[2]) * 0.5, b[3] + (1 - b[3]) * 0.5}}
    if letra == "y" then p.y = PAL.w end            -- MAXI dorado: foco blanco
    if letra == "w" then p.A = {0.7, 0.72, 0.84} end
    return p
end

-- MAXI 10x12: cabeza grande con visor y foco, cuerpo chiquito (los pies quedan en la fila 12)
NV.CAB_MAXI = {
    "....yy....",
    ".....k....",
    ".bbbbbbbb.",
    "bhhaaaaaAb",
    "bhzzzzzzAb",
    "bazzczczAb",
    "bazzzzzzAb",
    "baaaaaaaAb",
    ".bAAAAAAb.",
}
NV.CUERPOS = {
    quieto = {".gbhayAbg.", "..bAAAAb..", "..kk..kk.."},
    paso1  = {".gbhayAb..", "..bAAAAbg.", ".kk....kk."},
    paso2  = {"..bhayAbg.", ".gbAAAAb..", "...kkkk..."},
    salto  = {"g.bhayAb.g", "..bAAAAb..", "...k..k..."},
    cae    = {".gbhayAbg.", "g.bAAAAb.g", "..k....k.."},
}
NV.CABEZAS = {
    gato = {".b......b.", "bab....bab", "bhabbbbaAb", "bhaaaaaaAb", "bawbaawbAb",
            "baaappaaAb", "baaaaaaaAb", "baaaaaaaAb", ".bAAAAAAb."},
    alien = {"y........y", ".k......k.", "..bbbbbb..", ".bhaaaaAb.", "bhaaaaaaAb",
             "bazzaazzAb", "bazwaazwAb", ".baaaaaAb.", "..bAAAAb.."},
    dino = {"..y.y.....", ".bbbbbb...", "bhaaaaab..", "bhawbaabbb", "baaaaaaaab",
            "baaaaawawb", "bAaaaabbb.", "bAaaaab...", ".bAAAAb..."},
    conejo = {"..bb..bb..", "..bp..pb..", "..bp..pb..", ".bbabbabb.", "bhaaaaaaAb",
              "baabaaabAb", "baaappaaAb", "baaaaaaaAb", ".bAAAAAAb."},
    pinguino = {"..........", "..bbbbbb..", ".bhaaaaAb.", "bhawwwwaAb", "bawwbwwbAb",
                "bawwwwooOb", "bawwwwwwAb", "baawwwwaAb", ".bAAAAAAb."},
    fantasma = {"..........", "...bbbb...", "..bhhaab..", ".bhaaaaAb.", "bhaaaaaaAb",
                "bazzaazzAb", "bazzaazzAb", "baaaaaaaAb", ".bAAAAAAb."},
}
function NV.armarMaxi(cabeza, cuadro)
    local t = {}
    local cab = cabeza
    if cuadro == "parpadea" or cuadro == "ay" then   -- ojos cerrados / rojos (solo MAXI)
        cab = {}
        for i, f in ipairs(cabeza) do cab[i] = f end
        if cabeza == NV.CAB_MAXI then cab[6] = (cuadro == "ay") and "bazzrzrzAb" or "bazzzzzzAb" end
    end
    for i = 1, 9 do t[i] = cab[i] end
    local cu = NV.CUERPOS[cuadro] or NV.CUERPOS[(cuadro == "ay") and "cae" or "quieto"]
    for i = 1, 3 do t[9 + i] = cu[i] end
    return t
end
NV.CUADROS = {"quieto", "parpadea", "paso1", "paso2", "salto", "cae", "ay"}

function NV.cargarArte()
    -- MAXI en cada color de la tienda
    for _, l in ipairs({"a", "r", "v", "m", "y", "p", "o"}) do
        SPR_MAXI[l] = {}
        local pal = NV.palCuerpo(l)
        for _, cu in ipairs(NV.CUADROS) do SPR_MAXI[l][cu] = NV.sprite(NV.armarMaxi(NV.CAB_MAXI, cu), pal) end
    end
    -- personajes con cabeza propia
    for _, s in ipairs(SKINS) do
        local cab = NV.CABEZAS[s.id]
        if cab then
            SPR_PERS[s.id] = {}
            local pal = NV.palCuerpo(s.cuerpo)
            for _, cu in ipairs(NV.CUADROS) do SPR_PERS[s.id][cu] = NV.sprite(NV.armarMaxi(cab, cu), pal) end
        end
    end
    local S = NV.sprite
    -- enemigos (mismo tamano que antes para que los choques no cambien)
    SPR.gota1 = S({"..bbbb..", ".beevvb.", "bevwvwvb", "bvvbvbvb", "bvvvvvdb", ".bbbbbb."})
    SPR.gota2 = S({"........", "..bbbbb.", ".beevvvb", "bevwvwvb", "bvvbvbdb", "bbbbbbbb"})
    SPR.erizo1 = S({".w.w.w..", "bPbPbPb.", "bmmmmmmb", "bmmmmwbb", "bmmmmmpb", ".bbbbbb.", "..k..k.."})
    SPR.erizo2 = S({"..w.w.w.", ".bPbPbPb", "bmmmmmmb", "bmmmmwbb", "bmmmmmpb", ".bbbbbb.", ".k....k."})
    SPR.dron1 = S({"lll...lll", "....k....", "..bbbbb..", ".brwbwrb.", ".bRrrrRb.", "..bbbbb..", "...k.k..."})
    SPR.dron2 = S({"...lll...", "....k....", "..bbbbb..", ".brwbwrb.", ".bRrrrRb.", "..bbbbb..", "...k.k..."})
    SPR.murci1 = S({"b.......b", "Mb.....bM", "MMbmmmbMM", ".bmwmwmb.", "..bmrmb..", "...b.b..."})
    SPR.murci2 = S({".........", "...bbb...", "bMbmmmbMb", "MMmwmwmMM", "b.bmrmb.b", "...b.b..."})
    SPR.platillo1 = S({"...bcb...", "..bcwcb..", "bllllllgb", "gyggyggyg", ".bkkkkkb.", "..c...c.."})
    SPR.platillo2 = S({"...bcb...", "..bcwcb..", "bllllllgb", "ggyggyggg", ".bkkkkkb.", "...c.c..."})
    SPR.rana1 = S({".bb..bb.", "bwbbbwbb", "bvvvvvvb", "bvyyyyvb", "bvvvvvvb", ".bvvvvb.", "bvb..bvb"})
    SPR.rana2 = S({".bb..bb.", "bwbbbwbb", "bvvvvvvb", "bvyyyyvb", ".bvvvvb.", "bvbbbbvb", "b......b"})
    SPR.fuego = S({".oyo..", "oyyyo.", "oywyyo", "oyyyyo", ".oyyo.", "..oo.."})
    SPR.topo = S({"..bbbb..", ".bnnnnb.", "bnbnnbnb", "bnnppnnb", "bnttttnb", "bNnnnnNb", "wb....bw"})
    SPR.estalactita = S({"bgggkb", "bglgkb", ".bggb.", ".blgb.", ".bggb.", "..bk..", "..bk..", "..bg..", "...b.."})
    SPR.pajaro1 = S({"bb.......", "bab......", ".bhabbb..", "..bawwbOo", "..bAaab..", "...y.y..."})
    SPR.pajaro2 = S({".........", "...bbb...", "bbbhawbOo", "bAaaaab..", ".bAAab...", "...y.y..."})
    SPR.torreta = S({"..bbbb..", ".bgllgb.", "bgrrrrgb", "bgrwbrgb", "bgrrrrgb", ".bggggb.", ".bkkkkb.", "bkkkkkkb"})
    -- BOMBA: robotito con sirena y orugas (original)
    SPR.bomba = S({"...rr...", "..bRrb..", ".bllllb.", "blzzzzlb", "blzwzwlb", "bgggggkb", "bkbkbkbb", ".bbbbbb."})
    -- objetos y power-ups
    SPR.propulsor = S({"..bbbb..", ".bhaaab.", ".bawwab.", ".baaaab.", ".bAaaAb.", "..bbbb..", "..o..o..", "..y..y.."})
    SPR.escudo = S({"..bbb..", ".bcwcb.", "bcwhccb", "bchcccb", "bcccCcb", ".bcCcb.", "..bbb.."})
    SPR.iman = S({"bbb..bbb", "bwb..bwb", "brb..brb", "brRbbRrb", "brrrrrrb", ".bRrrRb.", "..bbbb.."})
    SPR.zapatos = S({"..bbb...", ".brwrb..", ".brrrbbb", "brrrrrrb", "bwwwwwwb", ".bbbbbb."})
    SPR.paraguas = S({"...bb...", ".bpwppb.", "bppppPPb", "b.b.nb.b", "....n...", "....n...", "..n.n...", "...n...."})
    SPR.traje = S({"...o....", "..boyb..", ".boyyob.", ".byywyb.", "boywwyob", "boyyyyob", ".boyyob.", "..bbbb.."})
    SPR.jetpack = S({".bb..bb.", "blcbblcb", "bccbbccb", "bCCbbCCb", ".bb..bb.", ".o....o.", ".y....y."})
    SPR.estrella = S({"...y...", "..yyy..", "yyywyyy", ".yyyyY.", "..yyY..", ".yY.YY.", "Y.....Y"})
    SPR.llave = S({".yy......", "yw.yyyyyy", "y..yY.y.Y", ".YY......"})
    SPR.bateria = S({"..ll..", ".bbbb.", ".bewb.", ".bevb.", ".bvvb.", ".bvvb.", ".bddb.", ".bbbb."})
    SPR.reloj = S({".r...r.", ".bbbbb.", "bwwkwwb", "bwwkwwb", "bwwkkwb", "bwwwwwb", ".bbbbb."})
    -- VOLTIO: robot grunon con pantalla de cara
    local VOLTIO = {
        "........yy........",
        ".......bywb.......",
        "........bb........",
        "..bbbbbbbbbbbbbb..",
        ".bllllllllllllllb.",
        ".bgzzzzzzzzzzzzkb.",
        ".bgzrrrzzzzrrrzkb.",
        ".bgzrwrzzzzrwrzkb.",
        ".bgzzzzzzzzzzzzkb.",
        ".bgzyyzyyzyyzyzkb.",
        ".bkkkkkkkkkkkkkkb.",
        "..bbbbbbbbbbbbbb..",
        "...bhaaayyaaaAb...",
        "gbbbaaaayyaaaAbbbg",
        "g..bAaaaaaaaaAb..g",
        "...bbbbbbbbbbbb...",
        "...bkkb....bkkb...",
        "..bkkkb....bkkkb..",
    }
    SPR.voltio = S(VOLTIO)
    SPR.voltioEnojado = S(VOLTIO, {r = PAL.o, a = PAL.r, A = PAL.R, h = PAL.p})
    -- destello blanco (golpes): un shader chiquito que pinta el dibujo de blanco
    local ok, sh = pcall(love.graphics.newShader, [[
        vec4 effect(vec4 c, Image t, vec2 tc, vec2 sc) { return vec4(1.0, 1.0, 1.0, Texel(t, tc).a * c.a); }
    ]])
    NV.blanco = ok and sh or nil
end

-- ------------------------------------------------------------------ mundos y bloques
local MUNDOS = {
    {nombre = "PRADERA", cieloA = {0.36, 0.62, 1}, cieloB = {0.75, 0.9, 1},
     tierra = {0.55, 0.33, 0.18}, tierraOsc = {0.42, 0.24, 0.12}, pasto = {0.23, 0.75, 0.3}, pastoClaro = {0.55, 0.92, 0.42},
     ladrillo = {0.86, 0.46, 0.2}, ladrilloOsc = {0.5, 0.24, 0.1}, plataforma = {0.72, 0.47, 0.24}, musica = "pradera"},
    {nombre = "CUEVA", cieloA = {0.06, 0.04, 0.12}, cieloB = {0.2, 0.1, 0.28}, techo = true,
     tierra = {0.38, 0.36, 0.46}, tierraOsc = {0.26, 0.24, 0.33}, pasto = {0.55, 0.4, 0.75}, pastoClaro = {0.78, 0.62, 0.98},
     ladrillo = {0.48, 0.34, 0.58}, ladrilloOsc = {0.26, 0.17, 0.33}, plataforma = {0.55, 0.55, 0.66}, musica = "cueva"},
    {nombre = "CIELO", cieloA = {0.98, 0.62, 0.78}, cieloB = {0.55, 0.82, 1},
     tierra = {0.93, 0.93, 1}, tierraOsc = {0.76, 0.8, 0.94}, pasto = {1, 0.84, 0.35}, pastoClaro = {1, 0.95, 0.62},
     ladrillo = {0.96, 0.7, 0.86}, ladrilloOsc = {0.7, 0.45, 0.6}, plataforma = {1, 0.72, 0.3}, musica = "cielo"},
    -- MaximotOS: 2 mundos nuevos despues de vencer a VOLTIO
    {nombre = "VOLCAN", cieloA = {0.2, 0.04, 0.06}, cieloB = {0.75, 0.25, 0.1},
     tierra = {0.3, 0.2, 0.2}, tierraOsc = {0.18, 0.11, 0.11}, pasto = {0.95, 0.45, 0.12}, pastoClaro = {1, 0.75, 0.25},
     ladrillo = {0.55, 0.22, 0.18}, ladrilloOsc = {0.3, 0.1, 0.08}, plataforma = {0.45, 0.35, 0.35}, musica = "volcan"},
    {nombre = "ESPACIO", cieloA = {0.01, 0.01, 0.06}, cieloB = {0.12, 0.05, 0.28}, gravedad = 0.7,
     tierra = {0.45, 0.45, 0.6}, tierraOsc = {0.3, 0.3, 0.42}, pasto = {0.4, 0.95, 1}, pastoClaro = {0.75, 1, 1},
     ladrillo = {0.5, 0.35, 0.85}, ladrilloOsc = {0.28, 0.18, 0.5}, plataforma = {0.7, 0.7, 0.85}, musica = "espacio"},
}
-- MaximotOS: MUNDO 6 (se abre al terminar el mundo 5): hielo y nieve
MUNDOS[6] = {nombre = "GLACIAR", cieloA = {0.05, 0.12, 0.26}, cieloB = {0.45, 0.7, 0.92},
    tierra = {0.45, 0.68, 0.9}, tierraOsc = {0.3, 0.5, 0.76}, pasto = {0.82, 0.92, 1}, pastoClaro = {0.66, 0.84, 1},
    ladrillo = {0.55, 0.76, 0.96}, ladrilloOsc = {0.25, 0.42, 0.66}, plataforma = {0.8, 0.88, 0.98}, musica = "glaciar"}

local CHISPA1 = {"..y..", ".yyy.", "yywyy", ".yyy.", "..y.."}
local CHISPA2 = {"..y..", "..y..", ".ywy.", "..y..", "..y.."}
local GEMA = {"...c...", "..ccc..", ".ccwcc.", "cccwccc", ".ccccc.", "..ccc..", "...c..."}
-- local NOMBRES_TILE = {"tierra", "pasto", "ladrillo", "cristal", "usado", "plataforma", "pinchos",
--     "resorte", "lava1", "lava2", "chispa1", "chispa2", "gema"}
-- MaximotOS: bloques nuevos (plataforma que se cae, bloque rompible, cintas, boton, bloques de color, candado, teletransporte)
local NOMBRES_TILE = {"tierra", "pasto", "ladrillo", "cristal", "usado", "plataforma", "pinchos",
    "resorte", "lava1", "lava2", "chispa1", "chispa2", "gema",
    "fragil", "fragil2", "rompible", "cintaA", "cintaB", "cintaIA", "cintaIB", "boton", "botonOn",
    "rojo", "rojoF", "azul", "azulF", "candado", "tele"}

local function ruido(x, y) return (x * 73 + y * 151 + x * y * 7) % 17 end
local function colorDeMapa(mapa, px, py)
    local h, w = #mapa, #mapa[1]
    local ox, oy = math.floor((T - w) / 2), math.floor((T - h) / 2)
    local fila = mapa[py - oy + 1]
    if not fila then return nil end
    local i = px - ox + 1
    if i < 1 then return nil end
    return PAL[fila:sub(i, i)]
end
local function mas(col, d) return {math.min(1, col[1] + d), math.min(1, col[2] + d), math.min(1, col[3] + d)} end
local function por(col, f) return {col[1] * f, col[2] * f, col[3] * f} end

local function colorTile(n, px, py, M)
    if n == "tierra" then
        return (ruido(px, py) == 0) and M.tierraOsc or M.tierra
    elseif n == "pasto" then
        if py == 0 then return M.pastoClaro end
        if py <= 2 then return M.pasto end
        if py == 3 and px % 3 ~= 1 then return M.pasto end
        return (ruido(px, py) == 0) and M.tierraOsc or M.tierra
    elseif n == "ladrillo" then
        if py == 0 or py == 5 then return M.ladrilloOsc end
        if (py < 5 and px == 2) or (py > 5 and px == 7) then return M.ladrilloOsc end
        if py == 1 or py == 6 then return mas(M.ladrillo, 0.12) end
        return M.ladrillo
    elseif n == "cristal" then
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return {0.16, 0.22, 0.6} end
        local d = math.abs(px - 4.5) + math.abs(py - 4.5)
        if d <= 1.5 then return C.blanco end
        if d <= 3 then return C.cian end
        return C.azul
    elseif n == "usado" then
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return C.oscuro end
        return {0.42, 0.42, 0.5}
    elseif n == "plataforma" then
        if py > 2 then return nil end
        if py == 2 then return por(M.plataforma, 0.6) end
        if py == 0 then return mas(M.plataforma, 0.1) end
        return M.plataforma
    elseif n == "pinchos" then
        if py < 3 then return nil end
        local cx = (px < 5) and 2 or 7
        if math.abs(px - cx) <= (py - 3) * 0.45 then return (py < 6) and C.blanco or C.gris end
        if py == T - 1 then return C.oscuro end
        return nil
    elseif n == "resorte" then
        if py == 0 then return C.blanco end
        if py <= 2 then return C.rojo end
        if py >= 8 then return C.oscuro end
        if px >= 2 and px <= 7 and ((px + py) % 4 == 0 or (px - py) % 4 == 0) then return C.gris end
        return nil
    elseif n == "lava1" or n == "lava2" then
        local f = (n == "lava2") and 3 or 0
        local ola = ((px + f) % 6 < 3) and 0 or 1
        if py <= ola then return C.amarillo end
        if py == ola + 1 then return C.naranja end
        if ruido(px + f, py) < 2 then return C.amarillo end
        return {0.86, 0.3, 0.08}
    elseif n == "chispa1" then return colorDeMapa(CHISPA1, px, py)
    elseif n == "chispa2" then return colorDeMapa(CHISPA2, px, py)
    elseif n == "gema" then return colorDeMapa(GEMA, px, py)
    -- MaximotOS: bloques nuevos
    elseif n == "fragil" or n == "fragil2" then   -- plataforma con grietas (se cae)
        if py > 3 then return nil end
        local base = (n == "fragil2") and {0.85, 0.35, 0.2} or M.plataforma
        if (px == 3 and py >= 1) or (px == 7 and py <= 2) or (px == 4 and py == 2) then return por(base, 0.45) end
        if py == 3 then return por(base, 0.6) end
        if py == 0 then return mas(base, 0.1) end
        return base
    elseif n == "rompible" then                   -- ladrillo rajado
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return M.ladrilloOsc end
        if px == py or (px + py == T - 1 and px > 3) or (px == 5 and py > 5) then return por(M.ladrilloOsc, 0.8) end
        return mas(M.ladrillo, 0.08)
    elseif n == "cintaA" or n == "cintaB" or n == "cintaIA" or n == "cintaIB" then   -- cinta que empuja
        local izq = (n == "cintaIA" or n == "cintaIB")
        local q = izq and (T - 1 - px) or px
        local f = (n == "cintaB" or n == "cintaIB") and 2 or 0
        if py == 0 or py == T - 1 then return C.oscuro end
        if py == 1 then return ((q + f) % 4 < 2) and C.amarillo or C.oscuro end
        if py >= 3 and py <= 6 then
            local d = math.floor(math.abs(py - 4.5))
            if (q - d + f) % 5 == 0 then return C.amarillo end
        end
        return {0.25, 0.25, 0.3}
    elseif n == "boton" or n == "botonOn" then
        local on = n == "botonOn"
        if py >= 7 then return C.oscuro end
        if py >= 5 then return C.gris end
        if py >= (on and 3 or 1) and px >= 2 and px <= 7 then return on and C.azul or C.rojo end
        return nil
    elseif n == "rojo" or n == "azul" then
        local col = (n == "rojo") and C.rojo or C.azul
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return por(col, 0.5) end
        if px == 1 or py == 1 then return mas(col, 0.2) end
        return col
    elseif n == "rojoF" or n == "azulF" then      -- bloque de color apagado (se atraviesa)
        local col = (n == "rojoF") and C.rojo or C.azul
        if (px == 0 or py == 0 or px == T - 1 or py == T - 1) and (px + py) % 2 == 0 then return col end
        return nil
    elseif n == "candado" then
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return {0.6, 0.45, 0.1} end
        if (px == 4 or px == 5) and py >= 3 and py <= 6 then return C.negro end
        if px >= 3 and px <= 6 and py == 3 then return C.negro end
        return C.amarillo
    elseif n == "tele" then
        if py < 6 then return nil end
        if py == 9 then return C.oscuro end
        if py == 8 then return C.morado end
        if (px + py) % 3 == 0 then return C.blanco end
        return C.cian
    end
    return nil
end

local ATLAS = {}
--[==[ antes: los 5 mundos usaban los mismos bloques (solo cambiaba el color)
local function atlasDe(m)
    if ATLAS[m] then return ATLAS[m] end
    local M = MUNDOS[m]
    local n = #NOMBRES_TILE
    local img = love.image.newImageData(T * n, T)
    for i, nombre in ipairs(NOMBRES_TILE) do
        for py = 0, T - 1 do
            for px = 0, T - 1 do
                local col = colorTile(nombre, px, py, M)
                if col then img:setPixel((i - 1) * T + px, py, col[1], col[2], col[3], 1) end
            end
        end
    end
    local im = love.graphics.newImage(img)
    im:setFilter("nearest", "nearest")
    local q = {}
    for i, nombre in ipairs(NOMBRES_TILE) do q[nombre] = love.graphics.newQuad((i - 1) * T, 0, T, T, T * n, T) end
    ATLAS[m] = {img = im, q = q}
    return ATLAS[m]
end
]==]
-- MaximotOS: cada mundo con sus propios bloques (pasto y tierra, piedra de cueva, nubes, roca de lava, metal),
-- con 3 variantes, orillas redondas, techo y bloques nuevos para las mecanicas.
NV.TILES = {"tierra", "tierra2", "tierra3", "pasto", "pasto2", "pasto3", "pastoI", "pastoD", "pastoID", "techo",
    "ladrillo", "cristal", "usado", "plataforma", "plataformaI", "plataformaD", "pinchos", "resorte",
    "lava1", "lava2", "lavaIn1", "lavaIn2", "chispa1", "chispa2", "chispa3", "chispa4", "gema", "gema2",
    "fragil", "fragil2", "rompible", "cintaA", "cintaB", "cintaIA", "cintaIB", "boton", "botonOn",
    "rojo", "rojoF", "azul", "azulF", "candado", "tele", "movilI", "movilM", "movilD", "ascI", "ascM", "ascD", "brillo"}
local function mezcla(a, b, t) return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t} end
NV.mezcla = mezcla
local function hsh(x, y, v) return (x * 37 + y * 91 + v * 53 + x * y * 13 + v * x * 7) % 23 end

-- el "cuerpo" de cada mundo (lo que va dentro de tierra, pasto y techo)
function NV.relleno(px, py, M, m, v)
    local h = hsh(px, py, v)
    if m == 1 then          -- PRADERA: tierra con piedritas
        if v == 2 and ((px == 2 and py == 5) or (px == 3 and py == 5) or (px == 7 and py == 8)) then return {0.72, 0.58, 0.44} end
        if v == 3 and py == 6 and px >= 4 and px <= 6 then return M.tierraOsc end
        if h == 0 then return M.tierraOsc end
        if h == 1 then return mas(M.tierra, 0.07) end
        return M.tierra
    elseif m == 2 then      -- CUEVA: bloques de piedra
        if py == 4 or py == 9 or (px == 3 and py < 4) or (px == 8 and py > 4) then return M.tierraOsc end
        if py == 0 or py == 5 then return mas(M.tierra, 0.08) end
        if v == 3 and ((px == 6 and py == 2) or (px == 5 and py == 7)) then return (py == 2) and C.cian or C.rosa end
        if h == 0 then return M.tierraOsc end
        return M.tierra
    elseif m == 3 then      -- CIELO: nube esponjosa
        local cx, cy = (v == 2) and 3 or 6, (v == 3) and 3 or 6
        local d = (px - cx) ^ 2 + (py - cy) ^ 2
        if d < 5 then return M.tierraOsc end
        if d < 9 and (px + py) % 2 == 0 then return M.tierraOsc end
        return M.tierra
    elseif m == 4 then      -- VOLCAN: roca con grietas que brillan
        if v >= 2 and ((v == 2 and (px == py or px == py + 1) and py > 2 and py < 8) or (v == 3 and px == 4 and py > 1 and py < 7)) then
            return (h % 3 == 0) and C.amarillo or C.naranja
        end
        if h == 0 or h == 1 then return M.tierraOsc end
        if h == 2 then return mas(M.tierra, 0.08) end
        return M.tierra
    elseif m == 6 then      -- MaximotOS GLACIAR: bloques de hielo con brillo
        if py == 0 or px == 0 then return mas(M.tierra, 0.12) end
        if v ~= 3 and py < 6 and (px == py + 2 or px == py + 3) then return mas(M.tierra, 0.3) end
        if v == 2 and py == 7 and px >= 5 and px <= 7 then return M.tierraOsc end
        if h == 0 then return M.tierraOsc end
        return M.tierra
    else                    -- ESPACIO: panel de metal con remaches
        if px == 0 or py == 0 then return mas(M.tierra, 0.14) end
        if px == T - 1 or py == T - 1 then return M.tierraOsc end
        if (px == 2 or px == 7) and (py == 2 or py == 7) then return (v == 3) and M.tierraOsc or PAL.l end
        if v == 2 and (py == 4 or py == 6) and px > 2 and px < 7 then return M.tierraOsc end
        if v == 3 and px >= 4 and px <= 5 and py >= 4 and py <= 5 then return C.cian end
        return M.tierra
    end
end

-- la orilla de arriba (pasto, musgo, borde de nube, costra de lava, luz de neon)
function NV.pastoPx(px, py, M, m, v)
    if m == 1 then
        if py == 0 then return (px % 3 == 1) and mas(M.pastoClaro, 0.06) or M.pastoClaro end
        if v == 2 and py == 1 and px == 6 then return C.amarillo end
        if v == 3 and py == 1 and px == 2 then return C.blanco end
        if py <= 2 then return (py == 2 and px % 4 == 0) and por(M.pasto, 0.8) or M.pasto end
        if py == 3 and (px + v) % 3 ~= 0 then return por(M.pasto, 0.75) end
        if py == 4 and (px + v) % 5 == 0 then return por(M.pasto, 0.75) end
    elseif m == 2 then
        if py == 0 then return M.pastoClaro end
        if py == 1 then return M.pasto end
        if py == 2 and (px + v) % 3 == 0 then return M.pasto end
        if py == 3 and (px + v) % 6 == 0 then return por(M.pasto, 0.7) end
    elseif m == 3 then
        local b = (px + v) % 5
        local alto = (b == 0 or b == 4) and 1 or 0
        if py < alto then return false end
        if py == alto then return C.blanco end
        if py == alto + 1 then return M.pastoClaro end
    elseif m == 4 then
        if py == 0 then return ((px + v) % 4 == 0) and C.amarillo or M.pastoClaro end
        if py == 1 then return M.pasto end
        if py == 2 then return ((px + v) % 3 == 0) and M.pasto or por(M.pasto, 0.55) end
    elseif m == 6 then   -- MaximotOS GLACIAR: nieve encima
        if py == 0 then return C.blanco end
        if py == 1 then return ((px + v) % 4 == 0) and M.pastoClaro or C.blanco end
        if py == 2 then return M.pasto end
        if py == 3 and (px + v) % 3 == 0 then return M.pasto end
    else
        if py == 0 then return C.blanco end
        if py == 1 then return M.pasto end
        if py == 2 then return por(M.pasto, 0.45) end
    end
    return nil
end

function NV.pixelTile(n, px, py, M, m)
    local v = 1
    local ult = n:sub(-1)
    if ult == "2" then v = 2 elseif ult == "3" then v = 3 end
    if n == "tierra" or n == "tierra2" or n == "tierra3" then
        return NV.relleno(px, py, M, m, v)
    elseif n == "pasto" or n == "pasto2" or n == "pasto3" or n == "pastoI" or n == "pastoD" or n == "pastoID" then
        local izq = (n == "pastoI" or n == "pastoID")
        local der = (n == "pastoD" or n == "pastoID")
        -- esquinas redondas
        if (izq and px == 0 and py <= 1) or (izq and px == 1 and py == 0) then return nil end
        if (der and px == T - 1 and py <= 1) or (der and px == T - 2 and py == 0) then return nil end
        local p = NV.pastoPx(px, py, M, m, v)
        if p == false then return nil end
        if p then
            if (izq and px <= 1) or (der and px >= T - 2) then return por(p, 0.82) end
            return p
        end
        local r = NV.relleno(px, py, M, m, v)
        if (izq and px == 0) or (der and px == T - 1) then return por(r, 0.8) end
        return r
    elseif n == "techo" then   -- abajo del bloque hay aire
        if m == 3 then
            local b = px % 5
            if py == T - 1 and (b == 0 or b == 4) then return nil end
            if py >= T - 2 then return M.tierraOsc end
        elseif m == 5 then
            if py == T - 1 then return (px % 3 == 1) and C.cian or M.tierraOsc end
        else
            if py == T - 1 then
                if m == 2 and px % 4 == 1 then return M.pastoClaro end
                if m == 4 and px % 5 == 2 then return C.naranja end
                if m == 1 and px % 4 == 2 then return M.pasto end
                if m == 6 and px % 4 == 1 then return C.blanco end   -- MaximotOS: carambanitos
                return nil
            end
            if py == T - 2 then return M.tierraOsc end
        end
        return NV.relleno(px, py, M, m, 1)
    elseif n == "ladrillo" or n == "rompible" then
        local col, osc = M.ladrillo, M.ladrilloOsc
        local mortero = (m == 3) and C.blanco or osc
        local c
        if m == 5 then   -- caja de metal con cruz
            if px == 0 or py == 0 or px == T - 1 or py == T - 1 then c = osc
            elseif px == py or px == T - 1 - py then c = por(col, 0.75)
            elseif px == 1 or py == 1 then c = mas(col, 0.15)
            else c = col end
        else
            if py == 4 or py == 9 or (py < 4 and px == 2) or (py > 4 and px == 7) then c = mortero
            elseif py == 0 or py == 5 then c = mas(col, 0.12)
            elseif py == 3 or py == 8 then c = por(col, 0.85)
            else c = col end
            if m == 4 and c == mortero and (px + py) % 4 == 0 then c = C.naranja end
        end
        if n == "rompible" then   -- grietas
            if (px == py and px > 1 and px < 8) or (px + py == 9 and px > 4 and px < 8) or (px == 5 and py > 6) then return C.negro end
            if (px == py + 1 and px > 2 and px < 8) then return mas(col, 0.25) end
        end
        return c
    elseif n == "cristal" then   -- bloque de cristal (se golpea desde abajo)
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return {0.1, 0.12, 0.35} end
        local d = math.abs(px - 4.5) + math.abs(py - 4.5)
        if d > 4.6 then return {0.16, 0.22, 0.6} end
        if px + py <= 6 and d <= 2.5 then return C.blanco end
        if px < 5 and py < 5 then return {0.6, 0.95, 1} end
        if px >= 5 and py >= 5 then return {0.15, 0.4, 0.95} end
        return C.cian
    elseif n == "usado" then
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return {0.2, 0.2, 0.28} end
        if (px == 2 or px == 7) and (py == 2 or py == 7) then return {0.3, 0.3, 0.38} end
        if px == 1 or py == 1 then return {0.55, 0.55, 0.62} end
        return {0.42, 0.42, 0.5}
    elseif n == "plataforma" or n == "plataformaI" or n == "plataformaD" or n == "fragil" or n == "fragil2" then
        local izq, der = n == "plataformaI", n == "plataformaD"
        if py > 3 then
            if m == 2 and py <= 6 and ((izq and px == 2) or (der and px == 7)) then return M.tierraOsc end   -- patas de madera
            return nil
        end
        if (izq and px == 0 and (py == 0 or py == 3)) or (der and px == T - 1 and (py == 0 or py == 3)) then return nil end
        local base = (n == "fragil2") and {0.85, 0.35, 0.2} or M.plataforma
        if n == "fragil" or n == "fragil2" then
            if (px == 3 and py >= 1) or (px == 7 and py <= 2) or (px == 4 and py == 2) then return por(base, 0.4) end
        end
        if m == 3 then   -- nube chiquita
            if py == 0 and (px % 5 == 0) then return nil end
            if py == 0 then return C.blanco end
            if py == 3 then return M.tierraOsc end
            return M.plataforma
        elseif m == 5 then   -- puente de energia
            if py == 0 then return C.blanco end
            if py == 1 then return M.pasto end
            if py == 2 then return (px % 3 == 0) and M.pasto or nil end
            return (px % 3 == 0) and por(M.pasto, 0.5) or nil
        elseif m == 4 then   -- rejilla de metal
            if py == 0 then return mas(base, 0.2) end
            if py == 3 then return por(base, 0.5) end
            if px % 2 == 0 then return C.negro end
            return base
        end
        if py == 0 then return mas(base, 0.14) end
        if py == 3 then return por(base, 0.55) end
        if (px == 1 or px == 8) and py == 1 then return por(base, 0.5) end   -- clavos
        if py == 2 and px % 3 == 0 then return por(base, 0.85) end
        return base
    elseif n == "pinchos" then
        if py < 2 then return nil end
        if py >= T - 2 then return (py == T - 1) and {0.2, 0.2, 0.28} or C.gris end
        local cx = (px < 5) and 2 or 7
        local w = (py - 2) * 0.42
        if math.abs(px - cx) <= w then
            if px < cx then return C.blanco end
            if px == cx then return PAL.l end
            return C.gris
        end
        return nil
    elseif n == "resorte" then
        if py == 0 then return (px > 0 and px < T - 1) and C.blanco or nil end
        if py <= 2 then return (px == 0 or px == T - 1) and C.rojo and {0.6, 0.1, 0.15} or C.rojo end
        if py >= 8 then return (py == 9) and {0.2, 0.2, 0.28} or C.gris end
        if px >= 2 and px <= 7 and (py % 2 == 1) then return (px == 2) and C.blanco or C.gris end
        if px == 4 or px == 5 then return {0.3, 0.3, 0.4} end
        return nil
    elseif n == "lava1" or n == "lava2" or n == "lavaIn1" or n == "lavaIn2" then
        local f = (n == "lava2" or n == "lavaIn2") and 3 or 0
        local fondo = {0.86, 0.3, 0.08}
        if n == "lava1" or n == "lava2" then
            local ola = ((px + f) % 6 < 3) and 0 or 1
            if py < ola then return nil end
            if py == ola then return C.blanco end
            if py == ola + 1 then return C.amarillo end
            if py == ola + 2 then return C.naranja end
        end
        local b = (px - 4 - f % 2) ^ 2 + (py - 5 + f) ^ 2
        if b < 2 then return C.amarillo end
        if ruido(px + f, py) < 2 then return C.naranja end
        return fondo
    elseif n:sub(1, 6) == "chispa" then   -- chispa que gira (4 cuadros)
        local k = tonumber(n:sub(7, 7))
        local w = ({3, 2, 0.6, 2})[k]
        local dx, dy = math.abs(px - 4.5), math.abs(py - 4.5)
        if dy > 3.2 then return nil end
        local borde = w * math.sqrt(math.max(0, 1 - (dy / 3.4) ^ 2))
        if dx > borde + 0.2 then return nil end
        if k == 3 then return C.naranja end
        if dx > borde - 0.9 then return {0.85, 0.5, 0.05} end
        if px < 5 and py < 4 then return C.blanco end
        return C.amarillo
    elseif n == "gema" or n == "gema2" then
        local dx, dy = math.abs(px - 4.5), py - 4.5
        if dy < -3.6 or dy > 3.6 then return nil end
        if dx + math.abs(dy) * ((dy < 0) and 0.7 or 1.15) > 4 then return nil end
        if n == "gema2" and (px == 3 or px == 4) and py >= 2 and py <= 4 then return C.blanco end
        if dy < -1.5 then return (px < 5) and C.blanco or {0.6, 0.95, 1} end
        if px < 4 then return C.cian end
        if px > 5 then return {0.1, 0.45, 0.75} end
        return {0.25, 0.7, 0.95}
    elseif n == "cintaA" or n == "cintaB" or n == "cintaIA" or n == "cintaIB" then   -- cinta que empuja
        local izq = (n == "cintaIA" or n == "cintaIB")
        local q = izq and (T - 1 - px) or px
        local f = (n == "cintaB" or n == "cintaIB") and 2 or 0
        if py == 0 then return {0.2, 0.2, 0.26} end
        if py == 1 then return ((q + f) % 4 < 2) and C.amarillo or {0.15, 0.15, 0.2} end
        if py == T - 1 then return {0.12, 0.12, 0.16} end
        if py == T - 2 then return ((q + f) % 4 < 2) and {0.4, 0.4, 0.48} or {0.2, 0.2, 0.26} end
        if py >= 3 and py <= 6 then
            local d = math.floor(math.abs(py - 4.5))
            if (q - d + f) % 5 == 0 then return C.amarillo end
            if (q - d + f) % 5 == 1 then return {0.75, 0.55, 0.1} end
        end
        return {0.25, 0.25, 0.32}
    elseif n == "boton" or n == "botonOn" then
        local on = n == "botonOn"
        if py >= 8 then return (py == 9) and {0.2, 0.2, 0.28} or C.gris end
        if py == 7 then return (px == 0 or px == T - 1) and nil or PAL.l end
        local top = on and 5 or 2
        if py >= top and px >= 2 and px <= 7 then
            local col = on and C.azul or C.rojo
            if py == top then return mas(col, 0.3) end
            if px == 7 then return por(col, 0.6) end
            return col
        end
        return nil
    elseif n == "rojo" or n == "azul" then
        local col = (n == "rojo") and C.rojo or C.azul
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return por(col, 0.45) end
        if px == 1 or py == 1 then return mas(col, 0.25) end
        if px == T - 2 or py == T - 2 then return por(col, 0.75) end
        -- simbolo: circulo (rojo) o cuadro (azul), para no depender solo del color
        if n == "rojo" then
            local d = (px - 4.5) ^ 2 + (py - 4.5) ^ 2
            if d < 4.5 and d > 1.2 then return mas(col, 0.35) end
        elseif (px == 3 or px == 6) and py >= 3 and py <= 6 or (py == 3 or py == 6) and px >= 3 and px <= 6 then
            return mas(col, 0.35)
        end
        return col
    elseif n == "rojoF" or n == "azulF" then      -- bloque de color apagado (se atraviesa)
        local col = (n == "rojoF") and C.rojo or C.azul
        if (px == 0 or py == 0 or px == T - 1 or py == T - 1) and (px + py) % 2 == 0 then return col end
        return nil
    elseif n == "candado" then
        if px == 0 or py == 0 or px == T - 1 or py == T - 1 then return {0.55, 0.38, 0.06} end
        if px == 1 or py == 1 then return {1, 0.97, 0.6} end
        if (px == 4 or px == 5) and py >= 4 and py <= 7 then return C.negro end
        if px >= 3 and px <= 6 and py >= 3 and py <= 4 then return C.negro end
        if px == T - 2 or py == T - 2 then return {0.8, 0.6, 0.1} end
        return C.amarillo
    elseif n == "tele" then
        if py < 5 then return nil end
        if py == 9 then return {0.2, 0.2, 0.28} end
        if py == 8 then return (px == 0 or px == T - 1) and C.gris or C.morado end
        if py == 7 then return (px == 0 or px == T - 1) and C.gris or C.cian end
        if py == 6 and px > 0 and px < T - 1 then return ((px + py) % 3 == 0) and C.blanco or {0.6, 0.95, 1} end
        if py == 5 and px > 1 and px < T - 2 then return {0.6, 0.95, 1} end
        return nil
    elseif n == "movilI" or n == "movilM" or n == "movilD" or n == "ascI" or n == "ascM" or n == "ascD" then
        local asc = n:sub(1, 3) == "asc"
        local izq, der = n:sub(-1) == "I", n:sub(-1) == "D"
        if py > 3 then return nil end
        if (izq and px == 0 and (py == 0 or py == 3)) or (der and px == T - 1 and (py == 0 or py == 3)) then return nil end
        local luz = asc and C.cian or C.amarillo
        if py == 0 then return PAL.l end
        if py == 3 then return {0.2, 0.2, 0.28} end
        if (izq and px == 1) or (der and px == T - 2) then return luz end
        return ((px + py) % 4 < 2) and luz or {0.25, 0.25, 0.32}
    elseif n == "brillo" then   -- destello que cruza los cristales
        if px == py or px == py + 1 then return {1, 1, 1, 0.75} end
        if px == py + 3 then return {1, 1, 1, 0.4} end
        return nil
    end
    return nil
end

local function atlasDe(m)
    if ATLAS[m] then return ATLAS[m] end
    local M = MUNDOS[m]
    local n = #NV.TILES
    local img = love.image.newImageData(T * n, T)
    for i, nombre in ipairs(NV.TILES) do
        for py = 0, T - 1 do
            for px = 0, T - 1 do
                local col = NV.pixelTile(nombre, px, py, M, m)
                if col then img:setPixel((i - 1) * T + px, py, col[1], col[2], col[3], col[4] or 1) end
            end
        end
        if NV.TEX then NV.TEX.tile(img, (i - 1) * T, nombre, M, m) end   -- (texturas) mas detalle (se hornea una vez)
    end
    local im = love.graphics.newImage(img)
    im:setFilter("nearest", "nearest")
    local q = {}
    for i, nombre in ipairs(NV.TILES) do q[nombre] = love.graphics.newQuad((i - 1) * T, 0, T, T, T * n, T) end
    ATLAS[m] = {img = im, q = q}
    return ATLAS[m]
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
    SFX.salto    = generar(0.14, function(t, p) return cuadrada(300 + 500 * p, t) end, 0.1)
    SFX.doble    = generar(0.16, function(t, p) return cuadrada(500 + 700 * p, t) end, 0.1)
    SFX.chispa   = generar(0.09, function(t, p) return cuadrada((p < 0.4) and 1318 or 1760, t) end, 0.08)
    SFX.gema     = generar(0.45, function(t, p)
        local notas = {784, 988, 1175, 1568}
        return cuadrada(notas[math.min(4, math.floor(p * 4) + 1)], t)
    end, 0.13)
    SFX.golpe    = generar(0.07, function(t, p) return cuadrada(160 - 60 * p, t) end, 0.14)
    SFX.pisar    = generar(0.12, function(t, p) return cuadrada(500 - 350 * p, t) end, 0.14)
    SFX.muerte   = generar(0.6, function(t, p) return cuadrada(520 - 420 * p, t) end, 0.18)
    SFX.poder    = generar(0.5, function(t, p)
        local notas = {523, 659, 784, 1046, 784, 1046}
        return cuadrada(notas[math.min(6, math.floor(p * 6) + 1)], t)
    end, 0.13)
    SFX.resorte  = generar(0.22, function(t, p) return cuadrada(200 + 900 * p * (1 - p) * 4, t) end, 0.12)
    SFX.antena   = generar(0.35, function(t, p) return cuadrada((p < 0.5) and 880 or 1175, t) end, 0.11)
    SFX.nivel    = generar(0.9, function(t, p)
        local notas = {523, 659, 784, 1046, 1318, 1568, 2093, 2093}
        return cuadrada(notas[math.min(8, math.floor(p * 8) + 1)], t)
    end, 0.13)
    SFX.menu     = generar(0.04, function(t) return cuadrada(660, t) end, 0.08)
    SFX.compra   = generar(0.4, function(t, p) return cuadrada((p < 0.3) and 988 or 1318, t) end, 0.12)
    SFX.jefe     = generar(0.5, function(t, p) return cuadrada(110 + 50 * math.sin(p * 30), t) end, 0.22)
    SFX.onda     = generar(0.35, function(t, p) return (love.math.random() * 2 - 1) * (1 - p) * 0.8 + cuadrada(70, t) * 0.4 end, 0.3)
    SFX.danio    = generar(0.25, function(t, p) return cuadrada(300 - 150 * p, t) * ((math.floor(p * 10) % 2 == 0) and 1 or 0.3) end, 0.15)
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

-- bajo que salta de octava, un acorde cada 16 pasos
local function patronBajo(raices)
    local t = {}
    for _, r in ipairs(raices) do
        for k = 0, 15 do
            if k % 4 == 0 then t[#t + 1] = r
            elseif k % 4 == 2 then t[#t + 1] = r + 12
            else t[#t + 1] = false end
        end
    end
    return t
end

local function cargarMusica()
    local _ = false
    MUS.titulo = componer(112,
        {0,_,4,_,7,_,4,_, 9,_,7,_,4,_,2,_, 0,_,4,_,7,_,12,_, 11,_,_,_,7,_,_,_,
         9,_,7,_,5,_,4,_, 5,_,4,_,2,_,0,_, 2,_,4,_,7,_,4,_, 0,_,_,_,_,_,_,_},
        392, patronBajo({0, 5, 7, 0}), 98, false)
    MUS.pradera = componer(132,
        {0,_,4,_,7,_,9,7, _,4,_,2,0,_,_,_, 2,_,5,_,9,_,11,9, _,7,_,5,4,_,_,_,
         0,_,4,_,7,_,12,_, 11,_,9,_,7,_,4,_, 5,_,4,_,2,_,7,_, 0,_,_,_,_,_,_,_},
        523.25, patronBajo({0, 5, 7, 0}), 130.81, true)
    MUS.cueva = componer(100,
        {0,_,_,3,_,_,7,_, 8,_,7,_,3,_,_,_, 0,_,_,3,_,_,7,_, 10,_,8,_,7,_,_,_,
         12,_,10,_,8,_,7,_, 8,_,7,_,5,_,3,_, 2,_,3,_,5,_,7,_, 0,_,_,_,_,_,_,_},
        440, patronBajo({0, 8, 5, 7}), 110, true)
    MUS.cielo = componer(120,
        {7,_,_,9,_,_,12,_, _,_,14,_,12,_,9,_, 7,_,_,5,_,_,4,_, 5,_,_,_,_,_,_,_,
         7,_,_,9,_,_,12,_, 16,_,14,_,12,_,14,_, 12,_,9,_,7,_,9,_, 5,_,_,_,_,_,_,_},
        349.23, patronBajo({0, 5, 2, 7}), 87.31, false)
    -- MaximotOS: musica de los mundos nuevos
    MUS.volcan = componer(140,
        {0,_,0,3,_,5,_,3, 0,_,-2,_,0,_,_,_, 0,_,0,3,_,7,_,5, 3,_,2,_,0,_,_,_,
         8,_,7,_,5,_,3,_, 5,_,3,_,2,_,0,_, -2,_,0,_,3,_,2,_, 0,_,_,_,_,_,_,_},
        293.66, patronBajo({0, -2, -4, -5}), 73.42, true)
    MUS.espacio = componer(108,
        {0,_,7,_,12,_,7,_, 14,_,12,_,7,_,_,_, 4,_,11,_,16,_,11,_, 14,_,_,_,12,_,_,_,
         9,_,12,_,16,_,12,_, 14,_,11,_,7,_,_,_, 5,_,9,_,12,_,14,_, 12,_,_,_,_,_,_,_},
        440, patronBajo({0, 4, 9, 5}), 110, false)
    MUS.jefe = componer(150,
        {0,0,_,0,3,_,0,_, 5,_,3,_,7,_,6,_, 0,0,_,0,3,_,0,_, 10,_,8,_,7,_,6,_,
         12,_,10,_,8,_,7,_, 8,_,7,_,5,_,3,_, 0,0,_,0,3,_,5,_, 6,_,5,_,3,_,_,_},
        329.63, patronBajo({0, 3, 5, 6}), 82.41, true)
end

local function tocarMusica(nombre)
    local m = MUS[nombre]
    if m == musicaActual then return end
    if musicaActual then musicaActual:stop() end
    musicaActual = m
    if m then m:setVolume(0.7); m:play() end
end

-- ------------------------------------------------------------------ niveles
-- Cada nivel se arma juntando TROZOS de 20 filas (los trozos se rellenan con aire arriba).
--   #  tierra            B  ladrillo          C  cristal (da chispa)   X  cristal con PROPULSOR
--   Y  cristal con ESCUDO H  bloque escondido  =  plataforma de un lado S  resorte
--   ^  pinchos           ~  lava              f  lava con bola de fuego
--   o  chispa            G  gema (3 por nivel)
--   @  inicio            K  antena (guarda)   P  portal de salida
--   g  gota   e  erizo (no se pisa)   d  dron   r  rana   V  VOLTIO (jefe)
local F = "################"
local TROZOS = {
    inicio = {
        "..o.o.o.........",
        "................",
        "................",
        "..@.............",
        F, F, F,
    },
    -- check = {
    --     "................",
    --     "................",
    --     "......K.........",
    --     F, F, F,
    -- },
    -- MaximotOS (idea de Maximo): bloque INVISIBLE (Q) arriba de la antena: si lo golpeas sale una puerta al tesoro
    -- check = {
    --     "...........Q....",
    --     "................",
    --     "................",
    --     "......K.........",
    --     F, F, F,
    -- },
    check = {
        "................",
        "................",
        "......K.........",
        F, F, F,
    },
    -- SALA DEL TESORO (a mitad del nivel): chispas, cristales y un regalo (R) que se guarda para despues
    t_tesoro = {
        "..oooooooooooooooooooo..",
        "........................",
        "..o..o..o........o..o..o",
        "........................",
        "..CCCC............CCCC..",
        "........................",
        "........................",
        "...........R............",
        "########################", "########################", "########################",
    },
    -- fin = {
    --     "..oooo..........",
    --     "................",
    --     "................",
    --     "..........P.....",
    --     F, F, F,
    -- },
    -- MaximotOS (idea de Maximo): si SALTAS el portal y sigues, al final hay una puerta secreta (Z)
    fin = {
        "..oooo..................",
        "........................",
        "........................",
        "..........P..........Z..",
        "########################", "########################", "########################",
    },
    -- la SALA SECRETA: muchas chispas, resortes y cristales (sin gemas)
    s_inicio = {
        "................",
        "..oooooooooooo..",
        "................",
        "................",
        "..@.............",
        F, F, F,
    },
    s_sala = {
        "....oooo........oooo....",
        "...o....o......o....o...",
        "........................",
        "..o......o....o......o..",
        "........................",
        "........................",
        "...CCXC.........CYCC....",
        "........................",
        "........................",
        "........................",
        "..........S.............",
        "########################", "########################", "########################",
    },
    s_sala2 = {
        "......oooooooooooo......",
        ".....o............o.....",
        "........................",
        "..ooo..............ooo..",
        "........................",
        "....CCCC........CCCC....",
        "........................",
        "........................",
        "...S................S...",
        "########################", "########################", "########################",
    },
    -- MaximotOS (idea de Maximo): cada sala es distinta segun el nivel
    t_tesoro2 = {   -- escalera de plataformas hasta el regalo
        "...................R....",
        "..................====..",
        "..ooo...................",
        ".............====.......",
        "........................",
        "........====.....ooo....",
        "........................",
        "...====.................",
        "........................",
        "..S.....................",
        "########################", "########################", "########################",
    },
    t_tesoro3 = {   -- lluvia de chispas y cristales con premio
        "oooooooooooooooooooooooo",
        "o......................o",
        "o..XCC.....R......CCY..o",
        "o.........===..........o",
        "o......................o",
        "o......................o",
        "o.....S..........S.....o",
        "########################", "########################", "########################",
    },
    t_tesoro4 = {   -- isla flotante con el regalo encima
        "..........oooo..........",
        "........................",
        "...........R............",
        ".........######.........",
        "........................",
        "...ooo............ooo...",
        "........................",
        "......S..........S......",
        "########################", "########################", "########################",
    },
    s_torre = {   -- torre de chispas con resortes
        "........oooooooo........",
        "........................",
        "....oooo........oooo....",
        "........................",
        "..oo....====....====..oo",
        "........................",
        "........................",
        "....S......XC.......S...",
        "........................",
        "########################", "########################", "########################",
    },
    s_cristales = {   -- techo de cristales para golpear
        "........................",
        "..CCCCCCCCCCCCCCCCCCCC..",
        "........................",
        "........................",
        "...o..o..o..o..o..o..o..",
        "########################", "########################", "########################",
    },
    s_fin = {
        "..oooooooooo....",
        "................",
        "................",
        "..........P.....",
        F, F, F,
    },
    llano = {
        "......ooo.......",
        "................",
        "................",
        "..........g.....",
        F, F, F,
    },
    llano2 = {
        "..ooo......ooo..",
        "................",
        "................",
        "....g......g....",
        F, F, F,
    },
    hueco = {
        ".......G........",
        "......o..o......",
        "................",
        "................",
        "#######..#######",
        "#######..#######",
        "#######..#######",
    },
    hueco3 = {
        "......ooo.......",
        "................",
        "................",
        "................",
        "######...#######",
        "######...#######",
        "######...#######",
    },
    cristales = {
        "......o.o.o.....",
        "....C..BXB...C..",
        "................",
        "................",
        "..........g.....",
        F, F, F,
    },
    escalones = {
        ".........oo.....",
        "........####....",
        "......######....",
        "....########..g.",
        F, F, F,
    },
    colina = {
        "..........G.....",
        "................",
        "........=====...",
        "................",
        "................",
        "....=====.......",
        "................",
        "................",
        F, F, F,
    },
    rana = {
        "...o..o..o..o...",
        "................",
        "................",
        "................",
        "........r.......",
        F, F, F,
    },
    resorte = {
        "...........G....",
        ".........######.",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "......S.........",
        F, F, F,
    },
    plataformas = {
        "...........G....",
        "......o.........",
        "................",
        ".....==...==....",
        "................",
        "................",
        "####........####",
        "####........####",
        "####........####",
    },
    pinchos = {
        ".......o........",
        "................",
        "................",
        ".....^^^........",
        F, F, F,
    },
    puente = {
        "....o..o..o.....",
        "................",
        "................",
        ".....g..........",
        "###BBBB..BBBB###",
        "###..........###",
        "###..........###",
    },
    torre = {
        "........G.......",
        "................",
        "........##......",
        "........##......",
        "........##......",
        "....o...##...o..",
        F, F, F,
    },
    secreto = {
        ".......G........",
        ".......H........",
        "................",
        "................",
        ".....H..........",
        "................",
        "................",
        "..o..........o..",
        F, F, F,
    },
    -- cueva
    c_llano = {
        "...o..o..o..o...",
        "................",
        "................",
        "..........e.....",
        F, F, F,
    },
    c_lava = {
        ".......o........",
        "................",
        "................",
        "................",
        "#####~~#f~######",
        "#####~~#~~######",
        "#####~~#~~######",
    },
    c_lava2 = {
        "....o...o...o...",
        ".....##..##.....",
        ".....##..##.....",
        "###~~##f~##~~###",
        "###~~##~~##~~###",
        "###~~##~~##~~###",
    },
    c_bajo = {
        F, F, F, F, F, F, F, F,
        "#######.########",
        "#######G########",
        "#######.########",
        "................",
        "...o..o..o..o...",
        "...........g....",
        F, F, F,
    },
    c_erizos = {
        "................",
        "......oo...oo...",
        ".....###...###..",
        "................",
        "................",
        "...e.......e....",
        F, F, F,
    },
    c_cristal = {
        "...........G....",
        "................",
        "................",
        "....CYC....BBB..",
        "................",
        "................",
        ".........g......",
        F, F, F,
    },
    c_escalera = {
        "....G...........",
        "................",
        "..====..........",
        "................",
        "................",
        ".......====.....",
        "................",
        "................",
        "..====......oo..",
        "................",
        "................",
        F, F, F,
    },
    c_pinchos = {
        ".......G........",
        "................",
        "....o......o....",
        "................",
        "....BB..BB......",
        "...^^^^^^^^^^...",
        F, F, F,
    },
    c_dron = {
        ".......G........",
        "................",
        "....d......d....",
        "................",
        "................",
        "###~~~###~~~####",
        "###~~~###~~~####",
        "###~~~###~~~####",
    },
    -- cielo (abajo no hay nada: si caes, pierdes)
    n_isla = {
        ".....o....o.....",
        "................",
        "................",
        "................",
        "####...####...##",
        "####...####...##",
        "................",
    },
    n_nubes = {
        "..........G.....",
        "................",
        "................",
        ".....===..===...",
        "................",
        "................",
        "###..........###",
        "###..........###",
        "................",
    },
    n_resortes = {
        "................",
        ".........G......",
        "........=====...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
        ".....S..........",
        "######...#######",
        "######...#######",
        "................",
    },
    n_drones = {
        "....o..o..o.....",
        "................",
        "....d.....d.....",
        "................",
        "................",
        "####..####..####",
        "####..####..####",
        "................",
    },
    n_pinchos = {
        "......o..o......",
        "................",
        "................",
        ".....^....^.....",
        "#######..#######",
        "#######..#######",
        "................",
    },
    n_escalera = {
        "................",
        "...........G....",
        "..........===...",
        "................",
        "................",
        "......===.......",
        "................",
        "................",
        "..===...........",
        "................",
        "................",
        "####.........###",
        "####.........###",
        "................",
    },
    n_puente = {
        "..o..o..o..o..o.",
        "................",
        "......e.........",
        "BBBBBBBBBBBBBBBB",
        "................",
        "................",
    },
    n_ranas = {
        "...o...o...o....",
        "................",
        "................",
        "....r.....r.....",
        "######..########",
        "######..########",
        "................",
    },
    -- MaximotOS: arena del jefe para los NIVELES RETO (se llega caminando desde la izquierda)
    arena_reto = {
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...................#",
        "...===........===..#",
        "...................#",
        "...................#",
        "...............V...#",
        "####################",
        "####################",
        "####################",
    },
    arena = {
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..===........===..#",
        "#..................#",
        "#..................#",
        "#.@............V...#",
        "####################",
        "####################",
        "####################",
    },
}

-- MaximotOS: trozo nuevo con murcielagos (m) que vuelan; se pueden pisar
TROZOS.v_murcielagos = {
    "................",
    "....m.......m...",
    "................",
    "......o.o.o.....",
    "................",
    "..===......===..",
    ".......G........",
    "......===.......",
    "................",
    F, F, F,
}
TROZOS.v_saltos = {
    "..........o.....",
    ".........===....",
    "....o...........",
    "...===......m...",
    "................",
    "................",
    "##....##....####",
    "##....##....####",
    "##~~~~##~~~~####",
}
-- MaximotOS (Maximo dijo "muy repetitivo"): trozos NUEVOS. Letras nuevas:
--   M  plataforma que se mueve de lado   U  plataforma que sube y baja   D  plataforma que se cae
--   E  bloque rompible (corre con B y choca, golpealo desde abajo o MACHUCON: abajo en el aire)
--   <  >  cintas que empujan   I  boton (saltale encima)   L/l  bloque rojo prendido/apagado   J/j  bloque azul
--   k  llave   O  candado   t  teletransporte (van en pares)   b  bateria   w  reloj (+10 segundos)
--   n  topo   a  estalactita   p  pajaro   u  torreta   x  bomba   q  bola que gira
-- Los trozos "sube_" son para los niveles VERTICALES: se apilan de abajo hacia arriba.
do
    local L = "####################"
    -- PRADERA: plataformas que se mueven y topos
    TROZOS.p_movil = {
        "........o.o.o.......",
        "....................",
        "....................",
        "....................",
        ".........MMM........",
        "....................",
        "....................",
        "####............####",
        "####............####",
        "####............####",
    }
    TROZOS.p_ascensor = {
        "..........G.........",
        "........######......",
        "....................",
        "....................",
        "....................",
        "....................",
        "....UUU.............",
        "....................",
        "....................",
        "....................",
        L, L, L,
    }
    TROZOS.p_movil2 = {
        "..........G.........",
        "....................",
        "....................",
        "....................",
        "......MMM...........",
        "....................",
        "..o.............o...",
        "####^^^^^^^^^^^^####",
        L, L,
    }
    TROZOS.p_topos = {
        "..o..o..o..o..o..o..",
        "....................",
        "....................",
        "....n.........n.....",
        L, L, L,
    }
    TROZOS.p_bat1 = {
        "........b...........",
        ".......====.........",
        "....................",
        "...b................",
        "..====..............",
        "....................",
        "....................",
        L, L, L,
    }
    TROZOS.p_bat2 = {
        "..............b.....",
        ".............###....",
        ".............###....",
        ".............###....",
        ".............###....",
        ".............###....",
        ".............###....",
        ".............###....",
        "....b.....S..###....",
        L, L, L,
    }
    TROZOS.p_bat3 = {
        "..........b.........",
        "....................",
        "....................",
        "....................",
        ".........MMM........",
        "....................",
        "....................",
        "####............####",
        "####............####",
        "####............####",
    }
    TROZOS.p_reloj1 = {
        "....................",
        "..o..o....w...o..o..",
        ".........===........",
        "....................",
        "....................",
        L, L, L,
    }
    TROZOS.p_reloj2 = {
        "....................",
        "....w...............",
        "...===....r.....w...",
        "....................",
        "....................",
        L, L, L,
    }
    -- CUEVA: bloques rompibles, cintas, estalactitas y llaves
    TROZOS.c_rompe = {
        "....................",
        "..o.o.o.............",
        "...........EE.......",
        "...........EE.......",
        "...........EE.......",
        "...........EE.......",
        "....g......EE.......",
        L, L, L,
    }
    TROZOS.c_suelo_roto = {
        "....................",
        "....................",
        "..o.o.o.o.o.o.o.o...",
        "....................",
        "....................",
        "######EEEEEE########",
        "######......########",
        "######..G...########",
        "######......########",
        L,
    }
    TROZOS.c_cinta = {
        "..........G.........",
        "....................",
        "....................",
        "....................",
        ".........<<<<<<.....",
        "....................",
        "....................",
        "##>>>>>>>###~~~~####",
        L, L,
    }
    TROZOS.c_estalactitas = {
        L, L,
        "...a.....a......a...",
        "....................",
        "..o..o..o..G..o..o..",
        "....................",
        "....................",
        "....................",
        "....................",
        L, L, L,
    }
    TROZOS.k_mina = {
        "................O...",
        "................O...",
        "..o.o.o.o.......O...",
        "................O...",
        "................O...",
        "######EEEEEE########",
        "######......########",
        "######..k...########",
        "######......########",
        L,
    }
    TROZOS.k_llave = {
        "..............O.....",
        "..............O.....",
        "..............O.....",
        "....k.........O.....",
        "...===........O.....",
        "..............O.....",
        "..o..o........O..o..",
        L, L, L,
    }
    -- CIELO: plataformas que se caen y pajaros
    TROZOS.n_fragil = {
        "..........G.........",
        "....................",
        "....................",
        "....................",
        "......DDD....DDD....",
        "....................",
        "....................",
        "###..............###",
        "###..............###",
        "....................",
    }
    TROZOS.n_gaviotas = {
        "....p.......p.......",
        "....................",
        "..........G.........",
        "..o..o..o..o..o..o..",
        "....................",
        "....................",
        "####....####....####",
        "####....####....####",
        "....................",
    }
    TROZOS.n_bat1 = {
        "..........b.........",
        ".........DDD........",
        "....................",
        "....b...............",
        "...DDD..............",
        "....................",
        "....................",
        "####..........######",
        "####..........######",
        "....................",
    }
    TROZOS.n_bat2 = {
        "....b.........b.....",
        "...===.......===....",
        "....................",
        "....................",
        ".........S..........",
        "######..#####..#####",
        "######..#####..#####",
        "....................",
    }
    -- VOLCAN: botones con bloques de color y torretas
    TROZOS.f_boton = {
        "....................",
        "...........L........",
        "...........L........",
        "...........L........",
        "...........L........",
        "...........L........",
        "....I......L...o....",
        L, L, L,
    }
    TROZOS.f_puente = {
        "....................",
        "....................",
        "......o.o.o.o.o.....",
        "....................",
        "....................",
        "....................",
        "..I.................",
        "####jjjjjjjjjj######",
        "####~~~~~~~~~~######",
        L,
    }
    TROZOS.f_torretas = {
        "....................",
        "..........G.........",
        "..o..o..o..o..o..o..",
        "....................",
        "...====......====...",
        "....................",
        "..........u.........",
        L, L, L,
    }
    -- ESPACIO: teletransportes, bolas que giran y bombas
    TROZOS.e_tele = {
        "..............tG....",
        ".............######.",
        "....................",
        "....................",
        "....................",
        "....................",
        "....................",
        "...t.......o.o......",
        L, L, L,
    }
    TROZOS.e_tele2 = {
        "...tG...............",
        "..######............",
        "....................",
        "....................",
        "....................",
        "....................",
        "....................",
        "...............t....",
        L, L, L,
    }
    TROZOS.e_bat = {
        "..............tb....",
        ".............######.",
        "....................",
        "....................",
        "....................",
        "....................",
        "....................",
        "...t.......o.o......",
        L, L, L,
    }
    TROZOS.e_orbitas = {
        "....................",
        "..o.o.o.o.o.o.o.o...",
        "......q.......q.....",
        "....................",
        "....................",
        L, L, L,
    }
    TROZOS.e_bombas = {
        "....................",
        "..o..o..o..o..o..o..",
        "...........EE.......",
        "...........EE.......",
        "....x......EE.......",
        L, L, L,
    }
    -- NIVELES VERTICALES (se apilan de abajo hacia arriba; las nubes = se atraviesan saltando)
    TROZOS.sube_base = {
        "....................",
        ".......======.......",
        "....................",
        "....................",
        "..............====..",
        "....................",
        "..@.................",
        L, L,
    }
    TROZOS.sube_zig = {
        "....................",
        "..====..............",
        "....................",
        "..........p.........",
        "........====........",
        "....................",
        "....................",
        "..............====..",
        "....................",
    }
    TROZOS.sube_zag = {
        "...............G....",
        "..............====..",
        "....................",
        "....................",
        "........====........",
        "....................",
        "....................",
        "..====..............",
        "....................",
    }
    TROZOS.sube_fragil = {
        "....................",
        "..DDDD..............",
        "....................",
        "..........p.........",
        "........DDDD........",
        "....................",
        "....................",
        "..............DDDD..",
        "....................",
    }
    TROZOS.sube_torre = {
        "...........G........",
        "..............====..",
        "....................",
        "...........u........",
        "........====........",
        "....................",
        "....................",
        "..====..............",
        "....................",
    }
    TROZOS.sube_check = {
        "....................",
        "..............====..",
        "....................",
        "......K.............",
        ".....=========......",
        "....................",
        "....................",
        "..====..............",
        "....................",
    }
    TROZOS.sube_movil = {
        "...........G........",
        "..........====......",
        "....................",
        "....................",
        "....................",
        "....................",
        "....................",
        "..............UUU...",
        "....................",
    }
    TROZOS.sube_cima = {
        "....................",
        "...o.o.o.o.o.o.o....",
        "....................",
        ".........P..........",
        "######========######",
        "....................",
        "....................",
        "...........====.....",
        "....................",
    }
end

-- MaximotOS: MUNDO 6 GLACIAR. Letras nuevas:
--   1 lanzanieves (te avienta bolas)   2 pingubot (se desliza hacia ti)   3 chispita (a veces da toques: no la pises)
--   4 grandote (hay que pisarlo 2 veces)   9 GLACIO (jefe)
--   5 lanzachispas   6 bolas de nieve   7 bumeran   8 botas resorte
do
    local L = "####################"
    TROZOS.g_rayo = {          -- aqui esta el LANZACHISPAS y una pared de bloques para romper
        "....................",
        "..o.o.o.....EE......",
        "............EE......",
        "....5.......EE......",
        "............EE...g..",
        L, L, L,
    }
    TROZOS.g_lanza = {
        "..o.o.o.............",
        "....................",
        "....................",
        "..........G.........",
        ".........====.......",
        "....................",
        "....1..........1....",
        L, L, L,
    }
    TROZOS.g_pingu = {
        "....................",
        "..o..o..o..o..o..o..",
        "....................",
        "....................",
        "......2.......2.....",
        L, L, L,
    }
    TROZOS.g_hueco = {
        "....................",
        "........o..o........",
        ".........G..........",
        "....................",
        "....................",
        "########....########",
        "########^^^^########",
        L, L,
    }
    TROZOS.g_botas = {         -- la gema esta alta: BOTAS RESORTE (o el resorte)
        ".........G..........",
        "....................",
        "....................",
        "....................",
        "........######......",
        "....................",
        "....................",
        "....................",
        "...8............S...",
        L, L, L,
    }
    TROZOS.g_medusas = {
        "..........G.........",
        "....................",
        "....3.........3.....",
        "....................",
        "........====........",
        "....................",
        "....................",
        "####^^^^....^^^^####",
        L, L,
    }
    TROZOS.g_medusas2 = {
        "....................",
        "...3.....3.....3....",
        "....................",
        "..o.o.o.o.o.o.o.o...",
        "....................",
        L, L, L,
    }
    TROZOS.g_grandote = {
        "....................",
        "..o.o.o.....o.o.o...",
        "....................",
        "....................",
        "....................",
        ".........4..........",
        L, L, L,
    }
    TROZOS.g_techo = {
        L, L,
        "...a.....a......a...",
        "....................",
        "..o..o..o.....o..o..",
        "....................",
        "....................",
        "...........G........",
        "....................",
        "....................",
        L, L, L,
    }
    TROZOS.g_nieve = {         -- aqui estan las BOLAS DE NIEVE
        "....................",
        "..o.o.o.............",
        "....................",
        "...6.........2......",
        L, L, L,
    }
    TROZOS.g_bumeran = {       -- aqui esta el BUMERAN
        "....................",
        "...o.o.o.o.o.o.o.o..",
        "....................",
        "....................",
        "...7................",
        L, L, L,
    }
    TROZOS.g_hueco2 = {
        "....................",
        "..o.o.o.o.o.o.o.o...",
        "....................",
        "....................",
        ".........MMM........",
        "....................",
        "....................",
        "####............####",
        "####............####",
        "####............####",
    }
    TROZOS.g_bat1 = {
        "..........b.........",
        ".........===........",
        "....................",
        "...b................",
        "..===.......2.......",
        "....................",
        "....................",
        L, L, L,
    }
    TROZOS.g_bat2 = {
        "..............b.....",
        ".............###....",
        ".............###....",
        ".............###....",
        ".............###....",
        "....b.....S..###....",
        L, L, L,
    }
    TROZOS.g_bat3 = {
        "....................",
        "..........G.........",
        ".........===........",
        "....................",
        "....b...............",
        "...====.............",
        "....................",
        "..............1.....",
        L, L, L,
    }
    -- la arena de GLACIO (con un LANZACHISPAS para ayudarte)
    TROZOS.arena_glacio = {
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..................#",
        "#..===........===..#",
        "#..................#",
        "#..................#",
        "#.@.5..........9...#",
        "####################",
        "####################",
        "####################",
    }
end

-- local NIVELES = {   (antes: todos los niveles eran "camina a la derecha hasta el portal")
--     {mundo = 1, nombre = "COLINAS FELICES",
--      trozos = {"inicio", "llano", "hueco", "cristales", "escalones", "check", "colina", "llano2", "resorte", "fin"}},
--     {mundo = 1, nombre = "BLOQUES SORPRESA",
--      trozos = {"inicio", "cristales", "hueco3", "secreto", "check", "rana", "torre", "colina", "pinchos", "fin"}},
--     {mundo = 1, nombre = "RANAS Y PUENTES",
--      trozos = {"inicio", "rana", "puente", "plataformas", "check", "hueco3", "rana", "secreto", "resorte", "fin"}},
--     {mundo = 1, nombre = "LA GRAN COLINA",
--      trozos = {"inicio", "escalones", "pinchos", "plataformas", "torre", "check", "puente", "colina", "hueco3", "llano2", "fin"}},
--     {mundo = 2, nombre = "CUEVA DE CRISTAL",
--      trozos = {"inicio", "c_llano", "c_cristal", "c_lava", "check", "secreto", "c_bajo", "c_erizos", "fin"}},
--     {mundo = 2, nombre = "RIO DE LAVA",
--      trozos = {"inicio", "c_lava", "c_lava2", "c_dron", "check", "c_pinchos", "c_escalera", "c_lava", "fin"}},
--     {mundo = 2, nombre = "NIDO DE ERIZOS",
--      trozos = {"inicio", "c_erizos", "c_bajo", "c_pinchos", "check", "c_cristal", "c_lava2", "c_erizos", "fin"}},
--     {mundo = 2, nombre = "EL ABISMO",
--      trozos = {"inicio", "c_escalera", "c_dron", "c_lava2", "check", "secreto", "c_pinchos", "c_dron", "c_lava", "fin"}},
--     {mundo = 3, nombre = "ISLAS FLOTANTES",
--      trozos = {"inicio", "n_isla", "n_nubes", "n_resortes", "check", "n_ranas", "n_isla", "n_escalera", "fin"}},
--     {mundo = 3, nombre = "VIENTO Y DRONES",
--      trozos = {"inicio", "n_drones", "n_nubes", "n_pinchos", "check", "n_puente", "n_resortes", "n_drones", "n_escalera", "fin"}},
--     {mundo = 3, nombre = "TORRE DE NUBES",
--      trozos = {"inicio", "n_escalera", "n_pinchos", "n_puente", "check", "n_drones", "n_ranas", "n_resortes", "n_isla", "n_nubes", "fin"}},
--     {mundo = 3, nombre = "VOLTIO", jefe = true, trozos = {"arena"}},
--     {mundo = 4, nombre = "VOLCAN DESPIERTO",
--      trozos = {"inicio", "v_murcielagos", "c_lava", "v_murcielagos", "check", "pinchos", "c_lava2", "secreto", "hueco3", "fin"}},
--     {mundo = 4, nombre = "PUENTES DE FUEGO",
--      trozos = {"inicio", "puente", "v_saltos", "rana", "check", "v_murcielagos", "c_lava2", "secreto", "c_pinchos", "fin"}},
--     {mundo = 4, nombre = "CUEVA DE MURCIELAGOS",
--      trozos = {"inicio", "v_murcielagos", "c_escalera", "c_dron", "check", "secreto", "v_murcielagos", "c_lava", "torre", "fin"}},
--     {mundo = 4, nombre = "CORAZON DEL VOLCAN",
--      trozos = {"inicio", "c_lava2", "v_saltos", "torre", "check", "c_pinchos", "v_murcielagos", "secreto", "c_lava2", "fin"}},
--     {mundo = 5, nombre = "LUNA SALTARINA",
--      trozos = {"inicio", "n_isla", "n_resortes", "v_murcielagos", "check", "hueco3", "secreto", "n_nubes", "plataformas", "fin"}},
--     {mundo = 5, nombre = "ANILLOS DE SATURNO",
--      trozos = {"inicio", "n_puente", "n_drones", "v_murcielagos", "check", "n_escalera", "secreto", "v_saltos", "n_isla", "fin"}},
--     {mundo = 5, nombre = "LLUVIA DE ESTRELLAS",
--      trozos = {"inicio", "n_nubes", "v_murcielagos", "n_pinchos", "check", "n_drones", "secreto", "v_murcielagos", "n_escalera", "fin"}},
--     {mundo = 5, nombre = "MEGA VOLTIO", jefe = true, hp = 5, trozos = {"arena"}},
-- }
-- MaximotOS: cada nivel con su META distinta y cada mundo con su mecanica y su enemigo:
--   meta: (nada) llegar al portal | "juntar" baterias para abrir el portal | "tiempo" contra el reloj
--         "escapa" algo te persigue | "auto" la pantalla avanza sola | vertical = subir (lavaSube = la lava sube)
--   consejo: letrero al empezar   mision / mision2: lo que pide la 3a y 2a estrella (la 2a es tiempo si no hay)
--   Los numeros de nivel no cambian (el guardado sigue sirviendo).
local NIVELES = {
    {mundo = 1, nombre = "COLINAS FELICES", consejo = {"PLATAFORMAS QUE SE MUEVEN:", "SUBETE Y TE LLEVAN"}, mision = {"caidas"},
     trozos = {"inicio", "llano", "p_movil", "cristales", "escalones", "check", "colina", "p_ascensor", "resorte", "fin"}},
    {mundo = 1, nombre = "BATERIAS PERDIDAS", meta = "juntar", consejo = {"JUNTA TODAS LAS BATERIAS", "PARA ABRIR EL PORTAL"}, mision = {"chispas", 0.7},
     trozos = {"inicio", "p_bat1", "cristales", "hueco3", "secreto", "check", "p_bat2", "torre", "p_bat3", "colina", "fin"}},
    {mundo = 1, nombre = "TOPOS TRAVIESOS", consejo = {"CUIDADO CON LOS TOPOS:", "PISALOS CUANDO SALGAN"}, mision = {"enemigos", 4},
     trozos = {"inicio", "p_topos", "puente", "p_movil2", "check", "hueco3", "p_topos", "secreto", "resorte", "fin"}},
    {mundo = 1, nombre = "CARRERA EN LA COLINA", meta = "tiempo", tiempo = 60, consejo = {"CARRERA! LLEGA ANTES QUE EL RELOJ", "LOS RELOJES DAN +10 SEGUNDOS"}, mision = {"gemas"},
     trozos = {"inicio", "escalones", "p_reloj1", "plataformas", "torre", "check", "p_movil", "p_reloj2", "colina", "llano2", "fin"}},
    {mundo = 2, nombre = "CUEVA DE CRISTAL", consejo = {"BLOQUES ROTOS: CORRE CON B Y CHOCA", "O EN EL AIRE PULSA ABAJO: MACHUCON"}, mision = {"chispas", 0.7},
     trozos = {"inicio", "c_llano", "c_rompe", "c_cristal", "check", "c_suelo_roto", "c_bajo", "c_erizos", "fin"}},
    {mundo = 2, nombre = "LA LLAVE DE LA MINA", consejo = {"BUSCA LA LLAVE PARA ABRIR EL CANDADO", "PISTA: MACHUCON EN EL PISO ROTO"}, mision = {"caidas"},
     trozos = {"inicio", "c_lava", "c_estalactitas", "k_mina", "check", "c_pinchos", "c_cinta", "c_lava2", "fin"}},
    {mundo = 2, nombre = "CINTAS Y ESTALACTITAS", consejo = {"LAS CINTAS TE EMPUJAN.", "OJO CON LAS ESTALACTITAS!"}, mision = {"chispas", 0.7},
     trozos = {"inicio", "c_cinta", "c_erizos", "c_estalactitas", "check", "c_rompe", "c_escalera", "c_cinta", "fin"}},
    {mundo = 2, nombre = "ESCAPA DEL DERRUMBE", meta = "escapa", consejo = {"LA CUEVA SE DERRUMBA!", "CORRE HACIA EL PORTAL!"}, mision = {"caidas"},
     trozos = {"inicio", "c_llano", "c_lava", "c_cristal", "check", "c_rompe", "c_lava2", "c_pinchos", "c_bajo", "fin"}},
    {mundo = 3, nombre = "SUBE A LAS NUBES", vertical = true, consejo = {"SUBE HASTA ARRIBA. LAS NUBES", "SE ATRAVIESAN SALTANDO"}, mision = {"gemas"},
     trozos = {"sube_base", "sube_zig", "sube_zag", "sube_fragil", "sube_check", "sube_zig", "sube_zag", "sube_movil", "sube_cima"}},
    {mundo = 3, nombre = "NUBES QUE SE CAEN", consejo = {"LAS PLATAFORMAS CON GRIETAS SE CAEN:", "NO TE QUEDES QUIETO!"}, mision = {"caidas"},
     trozos = {"inicio", "n_fragil", "n_isla", "n_gaviotas", "check", "n_resortes", "n_fragil", "n_puente", "n_escalera", "fin"}},
    {mundo = 3, nombre = "BATERIAS EN EL CIELO", meta = "juntar", consejo = {"JUNTA TODAS LAS BATERIAS.", "CUIDADO CON LOS PAJAROS!"}, mision = {"chispas", 0.7},
     trozos = {"inicio", "n_bat1", "n_drones", "n_nubes", "check", "n_bat2", "n_gaviotas", "p_bat2", "n_escalera", "fin"}},
    {mundo = 3, nombre = "VOLTIO", jefe = true, mision = {"caidas"}, trozos = {"arena"}},
    {mundo = 4, nombre = "BOTONES DE FUEGO", consejo = {"SALTA SOBRE LOS BOTONES: CAMBIAN", "LOS BLOQUES ROJOS Y AZULES"}, mision = {"gemas"},
     trozos = {"inicio", "f_boton", "c_lava", "f_torretas", "check", "f_puente", "v_murcielagos", "secreto", "hueco3", "fin"}},
    {mundo = 4, nombre = "LA LLAVE DE LAVA", consejo = {"BUSCA LA LLAVE.", "LAS TORRETAS DISPARAN: SALTA!"}, mision = {"enemigos", 3},
     trozos = {"inicio", "puente", "v_saltos", "f_torretas", "check", "k_llave", "c_lava2", "secreto", "c_pinchos", "fin"}},
    {mundo = 4, nombre = "OLA DE LAVA", meta = "escapa", consejo = {"LA OLA DE LAVA TE SIGUE!", "CORRE CON B!"}, mision = {"caidas"},
     trozos = {"inicio", "v_murcielagos", "c_lava", "f_boton", "check", "c_lava2", "v_saltos", "f_torretas", "torre", "fin"}},
    {mundo = 4, nombre = "ESCAPA DEL VOLCAN", vertical = true, lavaSube = true, consejo = {"LA LAVA SUBE!", "SUBE RAPIDO HASTA EL PORTAL"}, mision = {"gemas"},
     trozos = {"sube_base", "sube_zig", "sube_torre", "sube_fragil", "sube_check", "sube_zig", "sube_zag", "sube_movil", "sube_cima"}},
    {mundo = 5, nombre = "COHETE SIN FRENOS", meta = "auto", consejo = {"LA PANTALLA AVANZA SOLA:", "NO TE QUEDES ATRAS!"}, mision2 = {"chispas", 0.6}, mision = {"caidas"},
     trozos = {"inicio", "n_isla", "e_orbitas", "n_nubes", "check", "v_murcielagos", "e_orbitas", "n_escalera", "plataformas", "fin"}},
    {mundo = 5, nombre = "PORTALES ESPACIALES", consejo = {"PISA LOS TELETRANSPORTES", "PARA LLEGAR LEJOS"}, mision = {"gemas"},
     trozos = {"inicio", "e_tele", "e_orbitas", "n_drones", "check", "k_llave", "secreto", "e_tele2", "n_isla", "fin"}},
    {mundo = 5, nombre = "BATERIAS ESTELARES", meta = "juntar", consejo = {"JUNTA LAS BATERIAS. LAS BOMBAS", "EXPLOTAN: PISALAS Y ALEJATE"}, mision = {"caidas"},
     trozos = {"inicio", "e_bombas", "p_bat1", "n_nubes", "check", "e_orbitas", "n_bat2", "e_bat", "secreto", "n_escalera", "fin"}},
    -- {mundo = 5, nombre = "MEGA VOLTIO", jefe = true, hp = 5, estilo = "mega", mision = {"caidas"}, trozos = {"arena"}},
    -- MaximotOS (idea de Maximo): el jefe final tiene FASES (ver NV.FASES_MEGA); la pelea es mas larga: 4 minutos para la estrella
    {mundo = 5, nombre = "MEGA VOLTIO", jefe = true, hp = 5, estilo = "mega", fases = true, metaT = 240, mision = {"caidas"}, trozos = {"arena"}},
    -- MaximotOS (Maximo pidio "muchisimo contenido"): MUNDO 6 GLACIAR (se abre al vencer a MEGA VOLTIO)
    {mundo = 6, nombre = "VALLE NEVADO", consejo = {"AGARRA EL LANZACHISPAS", "Y DISPARA CON B: ROMPE BLOQUES"}, mision = {"enemigos", 6},
     trozos = {"inicio", "g_rayo", "g_lanza", "g_pingu", "check", "g_hueco", "g_medusas2", "g_botas", "g_grandote", "fin"}},
    {mundo = 6, nombre = "BATERIAS CONGELADAS", meta = "juntar", consejo = {"JUNTA LAS BATERIAS. LA NIEVE", "CONGELA: SUBETE AL HIELO"}, mision = {"chispas", 0.7},
     trozos = {"inicio", "g_nieve", "g_bat1", "g_pingu", "g_lanza", "check", "g_bat2", "g_grandote", "g_bat3", "g_medusas", "fin"}},
    {mundo = 6, nombre = "AVALANCHA", meta = "escapa", consejo = {"AVALANCHA! CORRE CON B", "EL BUMERAN VA Y VUELVE"}, mision = {"caidas"},
     trozos = {"inicio", "g_bumeran", "g_pingu", "g_hueco", "g_grandote", "check", "g_techo", "g_hueco2", "g_medusas", "fin"}},
    {mundo = 6, nombre = "GLACIO", jefe = true, glacio = true, letraJefe = "G", lema = "EL REY DEL HIELO TE ESPERA",
     metaT = 150, mision = {"caidas"}, trozos = {"arena_glacio"}},
}
-- MaximotOS (idea de Maximo): UN secreto de cada tipo por mundo, en lugares distintos y cada vez mas escondidos.
--   tesoro: bloque invisible en ese nivel (f = que tan adelante, alto = que tan arriba, pista = brillito)
--   fin: la puerta escondida detras del portal solo existe en esos niveles
local SECRETOS_MUNDO = {
    -- tesoro = {[2] = {f = 0.3, alto = 4, pista = true}, [7] = {f = 0.55, alto = 4, pista = true},
    --           [10] = {f = 0.8, alto = 5}, [15] = {f = 0.45, alto = 5}, [18] = {f = 0.7, alto = 5}},
    -- fin = {[3] = true, [6] = true, [11] = true, [14] = true, [19] = true},
    -- en los mundos 3, 4 y 5 el tesoro esta tan alto que necesitas DOBLE SALTO, escondido en otro bloque invisible (W)
    tesoro = {[2] = {f = 0.3, alto = 4, pista = true}, [7] = {f = 0.55, alto = 4, pista = true},
              [10] = {f = 0.8, alto = 7, poder = true}, [15] = {f = 0.45, alto = 7, poder = true},
              [18] = {f = 0.7, alto = 9, poder = true}},
    -- la puerta secreta (sala de chispas) ya no esta detras del portal: cada mundo en otra parte
    fin = {[3] = {modo = "arriba"}, [6] = {modo = "inicio"}, [11] = {modo = "aire", f = 0.55},
           [14] = {modo = "suelo", f = 0.5}, [19] = {modo = "arriba"}},
}
-- MaximotOS: secretos del mundo 6 GLACIAR
SECRETOS_MUNDO.tesoro[22] = {f = 0.6, alto = 7, poder = true}
SECRETOS_MUNDO.fin[23] = {modo = "aire", f = 0.4}
local GEMAS_TOTAL = 0
for _, n in ipairs(NIVELES) do if not n.jefe then GEMAS_TOTAL = GEMAS_TOTAL + 3 end end

-- MaximotOS: arma un nivel VERTICAL. Los trozos van de abajo (el primero) hacia arriba (el ultimo).
function NV.componerVertical(def, mapa, zona)
    local filas, w = 0, nil
    for _, nombre in ipairs(def.trozos) do
        local tz = assert(TROZOS[nombre], "falta el trozo " .. nombre)
        w = w or #tz[1]
        assert(#tz[1] == w, "trozo de otro ancho: " .. nombre)
        filas = filas + #tz
    end
    local r = 0
    for k = #def.trozos, 1, -1 do
        local nombre = def.trozos[k]
        for _, fila in ipairs(TROZOS[nombre]) do
            assert(#fila == w, "fila de otro largo en " .. nombre)
            r = r + 1
            mapa[r], zona[r] = {}, k
            for c = 1, w do mapa[r][c] = fila:sub(c, c) end
        end
    end
    return filas, w
end

-- MaximotOS: busca las letras nuevas del mapa (plataformas, teletransportes, enemigos y objetos nuevos)
NV.ENT = {n = true, a = true, p = true, u = true, x = true, q = true, k = true, b = true, w = true}
for _, l in ipairs({"1", "2", "3", "4", "5", "6", "7", "8", "9"}) do NV.ENT[l] = true end   -- MaximotOS: mundo 6
function NV.armar(niv)
    local mapa = niv.mapa
    niv.plats, niv.pads, niv.frag, niv.piezas, niv.totalBat = {}, {}, {}, {}, 0
    for r = 1, FILAS do
        local fila = mapa[r]
        local c = 1
        while c <= niv.ancho do
            local ch = fila[c]
            if ch == "M" or ch == "U" then
                local n = 0
                while fila[c + n] == ch do fila[c + n] = "."; n = n + 1 end
                local x, y = (c - 1) * T, (r - 1) * T
                niv.plats[#niv.plats + 1] = {tipo = ch, x0 = x, y0 = y, x = x, y = y, w = n * T, h = 4,
                    t = (c * 0.7 + r * 0.3) % 6, dx = 0, dy = 0}
                c = c + n
            else
                if ch == "t" then
                    niv.pads[#niv.pads + 1] = {c = c, r = r}
                elseif NV.ENT[ch] then
                    niv.enemigos[#niv.enemigos + 1] = {letra = ch, x = (c - 1) * T, y = (r - 1) * T, c = c, r = r}
                    if ch == "b" then niv.totalBat = niv.totalBat + 1 end
                    fila[c] = "."
                end
                c = c + 1
            end
        end
    end
    -- los teletransportes van en pares: de izquierda a derecha (o de abajo hacia arriba)
    table.sort(niv.pads, function(a, b) if niv.vertical then return a.r > b.r end return a.c < b.c end)
    for k = 1, #niv.pads - 1, 2 do niv.pads[k].otro, niv.pads[k + 1].otro = niv.pads[k + 1], niv.pads[k] end
end

local nivel     -- el nivel que se esta jugando (o que revisa el verificador)

local function tileEn(c, r)
    if r < 1 or r > FILAS then return "." end
    if c < 1 or c > nivel.ancho then return "#" end
    return nivel.mapa[r][c]
end

-- local SOLIDO = {["#"] = true, B = true, C = true, c = true, X = true, Y = true}
-- MaximotOS: E rompible, cintas, boton, bloque rojo (L) y azul (J) prendidos, candado (O)
local SOLIDO = {["#"] = true, B = true, C = true, c = true, X = true, Y = true,
    E = true, ["<"] = true, [">"] = true, I = true, L = true, J = true, O = true}
local hSolido = false   -- solo el verificador de niveles lo prende
local function esSolido(ch) return SOLIDO[ch] or (hSolido and ch == "H") end

-- MaximotOS: busca piso parejo (4 bloques) con "aire" bloques libres arriba; regresa columna y fila del piso
local function buscarPiso(mapa, ancho, desde, hasta, aire)
    for c = math.max(2, desde), math.min(hasta, ancho - 6) do
        local g
        for r = FILAS, 2, -1 do if SOLIDO[mapa[r][c]] and not SOLIDO[mapa[r - 1][c]] then g = r; break end end
        local ok = g and g - aire - 1 >= 1
        if ok then
            for cc = c, c + 3 do
                if not SOLIDO[mapa[g][cc]] then ok = false end
                for r = g - aire - 1, g - 1 do if mapa[r][cc] ~= "." then ok = false end end
            end
        end
        if ok then return c, g end
    end
end

local function armarNivel(i, defSecreta)
    -- local def = NIVELES[i]
    local def = defSecreta or NIVELES[i]   -- MaximotOS: la sala secreta usa el mismo numero de nivel
    local M = MUNDOS[def.mundo]
    local mapa = {}
    local zona = {}   -- MaximotOS: de que trozo es cada columna (o cada fila en los niveles verticales)
    -- for r = 1, FILAS do mapa[r] = {} end
    -- local ancho = 0
    local ancho = 0
    if def.vertical then   -- MaximotOS: nivel VERTICAL (los trozos se apilan hacia arriba)
        FILAS, ancho = NV.componerVertical(def, mapa, zona)
    else
    FILAS = 20
    for r = 1, FILAS do mapa[r] = {} end
    -- for _, nombre in ipairs(def.trozos) do
    for kz, nombre in ipairs(def.trozos) do
        local tz = assert(TROZOS[nombre], "falta el trozo " .. nombre)
        local w = #tz[1]
        local hueco = FILAS - #tz
        assert(hueco >= 0, "trozo muy alto: " .. nombre)
        for r = 1, FILAS do
            local fila = (r > hueco) and tz[r - hueco] or nil
            assert(not fila or #fila == w, "fila de otro largo en " .. nombre)
            for c = 1, w do
                local ch = fila and fila:sub(c, c) or "."
                if M.techo and r <= 3 and ch == "." then ch = "#" end
                mapa[r][ancho + c] = ch
            end
        end
        for c = 1, w do zona[ancho + c] = kz end
        ancho = ancho + w
    end
    end
    local niv = {mapa = mapa, ancho = ancho, mundo = def.mundo, indice = i, def = def,
        enemigos = {}, checks = {}, gemaEn = {}, totalChispas = 0, cristales = 0,
        zona = zona, vertical = def.vertical}
    local gemas = 0
    for r = 1, FILAS do
        for c = 1, ancho do
            local ch = mapa[r][c]
            local x, y = (c - 1) * T, (r - 1) * T
            if ch == "@" then
                niv.inicio = {x = x + 2, y = y + T - 9}; mapa[r][c] = "."
            elseif ch == "G" then
                gemas = gemas + 1
                if gemas <= 3 then niv.gemaEn[r * 1000 + c] = gemas else mapa[r][c] = "o" end
            elseif ch == "K" then
                niv.checks[#niv.checks + 1] = {x = x, y = y, activo = false}; mapa[r][c] = "."
            elseif ch == "P" then
                niv.portal = {x = x, y = y - T, w = T, h = 2 * T}; mapa[r][c] = "."
            elseif ch == "R" then
                niv.regalo = {x = x + 1, y = y + 1}; mapa[r][c] = "."
            elseif ch == "Q" then
                niv.qs = niv.qs or {}
                niv.qs[#niv.qs + 1] = {x = x, y = y, c = c, r = r}
            elseif ch == "Z" then
                -- niv.puertaSecreta = {x = x, y = y - T, w = T, h = 2 * T}; mapa[r][c] = "."
                -- if SECRETOS_MUNDO.fin[i] and not defSecreta then niv.puertaSecreta = {x = x, y = y - T, w = T, h = 2 * T} end
                mapa[r][c] = "."
            elseif ch == "g" or ch == "e" or ch == "d" or ch == "r" or ch == "V" or ch == "f" or ch == "m" then
                niv.enemigos[#niv.enemigos + 1] = {letra = ch, x = x, y = y, c = c, r = r}
                if ch == "V" then niv.portalJefeX = x - 6 * T end   -- MaximotOS: portal junto a la arena
                mapa[r][c] = (ch == "f") and "~" or "."
            end
        end
    end
    for r = 1, FILAS do
        for c = 1, ancho do
            local ch = mapa[r][c]
            if ch == "o" then niv.totalChispas = niv.totalChispas + 1
            elseif ch == "C" or ch == "H" then niv.cristales = niv.cristales + 1 end
        end
    end
    niv.gemas = math.min(3, gemas)
    -- MaximotOS: en los NIVELES RETO la mitad de las gotas son erizos (no se pueden pisar)
    if def.reto then
        for k, e in ipairs(niv.enemigos) do if e.letra == "g" and k % 2 == 1 then e.letra = "e" end end
    end
    -- MaximotOS: bloque invisible del tesoro (busca un lugar con piso parejo y aire arriba)
    local tz = not defSecreta and SECRETOS_MUNDO.tesoro[i]
    if tz then
        local c, g = buscarPiso(mapa, ancho, math.floor(ancho * tz.f), ancho, tz.alto)
        if c then
            local r = g - tz.alto
            mapa[r][c] = "Q"
            niv.qs = {{x = (c - 1) * T, y = (r - 1) * T, c = c, r = r, pista = tz.pista, alto = tz.alto}}
            if tz.poder then   -- el DOBLE SALTO escondido en otro bloque invisible, antes del tesoro
                local c2, g2 = buscarPiso(mapa, ancho, c - 30, c - 6, 4)
                if not c2 then c2, g2 = buscarPiso(mapa, ancho, 8, c - 6, 4) end
                if c2 then
                    mapa[g2 - 4][c2] = "W"
                    niv.qs[2] = {x = (c2 - 1) * T, y = (g2 - 5) * T, c = c2, r = g2 - 4, pista = true, alto = 4}
                end
            end
        end
    end
    -- MaximotOS: la puerta secreta (sala de chispas), en otra parte en cada mundo
    local fz = not defSecreta and SECRETOS_MUNDO.fin[i]
    if type(fz) == "table" then
        if fz.modo == "arriba" and niv.portal then        -- flotando arriba, antes del portal
            niv.puertaSecreta = {x = niv.portal.x - 3 * T, y = niv.portal.y - 3 * T, w = T, h = 2 * T}
        elseif fz.modo == "inicio" and niv.inicio then     -- atras de donde empiezas
            niv.puertaSecreta = {x = 0, y = niv.inicio.y + 9 - 2 * T, w = T, h = 2 * T}
        else                                               -- en el piso o flotando a medio nivel
            local c, g = buscarPiso(mapa, ancho, math.floor(ancho * (fz.f or 0.5)), ancho, 6)
            if c then
                local sy = (g - 2) * T   -- arriba del bloque donde te paras
                niv.puertaSecreta = {x = (c + 1) * T, y = (fz.modo == "aire") and (sy - 4 * T) or (sy - T), w = T, h = 2 * T}
            end
        end
    end
    NV.armar(niv)   -- MaximotOS: plataformas que se mueven, teletransportes, enemigos y objetos nuevos
    return niv
end

-- ------------------------------------------------------------------ fisica (la usan el juego y el verificador)
local FIS = {grav = 900, salto = 285, corte = 0.6, caida = 270, accSuelo = 1100, accAire = 700,
    fren = 1400, camina = 72, corre = 115, coyote = 0.09, buffer = 0.12, resorte = 440, doble = 255}

-- MaximotOS: copia de la fisica normal (los trucos de cada nivel la cambian y luego se regresa)
local FIS_BASE = {}
local LUZ   -- dibujo de la luz para los niveles de noche
for k, v in pairs(FIS) do FIS_BASE[k] = v end

-- MaximotOS (idea de Maximo): cada nivel normal tiene un TRUCO distinto
-- local TRUCOS = {
--     [1] = "gigante", [2] = "viento", [3] = "hielo", [4] = "noche",
--     [5] = "agua", [6] = "cae", [7] = "noche", [8] = "viento",
--     [9] = "hielo", [10] = "cae", [11] = "viento",
--     [13] = "noche", [14] = "rapido", [15] = "cae", [16] = "viento",
--     [17] = "hielo", [18] = "noche", [19] = "rapido",
-- }
-- Maximo decidio: los niveles normales quedan normales; los trucos solo en los NIVELES RETO
local TRUCOS = {}
local TRUCO_RETO = {"viento", "noche", "viento", "viento", "hielo"}
TRUCO_RETO[6] = "noche"   -- MaximotOS: RETO del mundo 6
local TRUCO_NOMBRE = {viento = "VIENTO", noche = "NOCHE", hielo = "HIELO"}
local TRUCO_TXT = {
    gigante = "SUPER SALTO!", viento = "CUIDADO: HAY VIENTO", hielo = "PISO DE HIELO: RESBALA",
    noche = "NIVEL DE NOCHE", agua = "BAJO EL AGUA: SALTA PARA NADAR", cae = "PLATAFORMAS QUE SE CAEN",
    rapido = "SUPER VELOCIDAD!",
}

local function hayColision(x, y, w, h)
    local c1, c2 = math.floor(x / T) + 1, math.floor((x + w - 0.01) / T) + 1
    local r1, r2 = math.floor(y / T) + 1, math.floor((y + h - 0.01) / T) + 1
    for r = r1, r2 do
        for c = c1, c2 do
            if esSolido(tileEn(c, r)) then return true end
        end
    end
    return false
end

-- un pasito de movimiento (nunca mas de 6 px, asi no atraviesa bloques aunque el juego vaya lento)
local function moverPaso(p, dt, ev, sinPlataformas)
    local dx = p.vx * dt
    if dx ~= 0 then
        p.x = p.x + dx
        if hayColision(p.x, p.y, p.w, p.h) then
            if dx > 0 then
                p.x = math.floor((p.x + p.w - 0.01) / T) * T - p.w
            else
                p.x = (math.floor(p.x / T) + 1) * T
            end
            p.vx = 0
            ev.pared = true
        end
    end
    local dy = p.vy * dt
    local fondoAntes, topeAntes = p.y + p.h, p.y
    p.y = p.y + dy
    local c1, c2 = math.floor(p.x / T) + 1, math.floor((p.x + p.w - 0.01) / T) + 1
    if dy > 0 then
        local r2 = math.floor((p.y + p.h - 0.01) / T) + 1
        local tope = (r2 - 1) * T
        local apoyo, resorte = false, false
        for c = c1, c2 do
            local ch = tileEn(c, r2)
            if esSolido(ch) then
                apoyo = true
            -- elseif (ch == "=" or ch == "S") and not sinPlataformas and fondoAntes <= tope + 0.01 then
            elseif (ch == "=" or ch == "S" or ch == "D") and not sinPlataformas and fondoAntes <= tope + 0.01 then   -- MaximotOS: D se cae
                apoyo = true
                if ch == "S" then resorte = true end
            end
        end
        if apoyo then
            p.y = tope - p.h; p.vy = 0
            ev.suelo = true; ev.resorte = resorte
        end
    elseif dy < 0 then
        local r1 = math.floor(p.y / T) + 1
        local fondoFila = r1 * T
        local centro = math.floor((p.x + p.w / 2) / T) + 1
        local mejor
        for c = c1, c2 do
            local ch = tileEn(c, r1)
            -- if esSolido(ch) or (ch == "H" and topeAntes >= fondoFila - 0.01) then
            if esSolido(ch) or ((ch == "H" or ch == "Q" or ch == "W") and topeAntes >= fondoFila - 0.01) then
                if not mejor or c == centro then mejor = c end
            end
        end
        if mejor then
            p.y = fondoFila; p.vy = 0
            if not ev.techoC then ev.techoC, ev.techoR = mejor, r1 end
        end
    end
end

-- mueve un cuerpo {x, y, w, h, vx, vy} contra los bloques. ev se reusa para no crear basura.
local function moverCuerpo(p, dt, ev, sinPlataformas)
    ev.pared, ev.suelo, ev.resorte, ev.techoC, ev.techoR = false, false, false, nil, nil
    local n = math.max(1, math.ceil(math.max(math.abs(p.vx), math.abs(p.vy)) * dt / 6))
    for _ = 1, n do moverPaso(p, dt / n, ev, sinPlataformas) end
end

local function tocaPeligro(p)
    local c1, c2 = math.floor(p.x / T) + 1, math.floor((p.x + p.w - 0.01) / T) + 1
    local r1, r2 = math.floor(p.y / T) + 1, math.floor((p.y + p.h - 0.01) / T) + 1
    for r = r1, r2 do
        for c = c1, c2 do
            local ch = tileEn(c, r)
            if ch == "^" then
                local tx, ty = (c - 1) * T, (r - 1) * T
                if p.x + p.w > tx + 1 and p.x < tx + T - 1 and p.y + p.h > ty + 5 then return true end
            elseif ch == "~" then
                if p.y + p.h > (r - 1) * T + 3 then return true end
            end
        end
    end
    return false
end

local function nuevoJugador(x, y)
    return {x = x, y = y, w = 6, h = 9, vx = 0, vy = 0, suelo = false, coyote = 0, buffer = 0,
        cortado = true, resorteo = false, mira = 1, poder = nil, escudo = false, dobleUsado = false, inv = 0}
end

-- un paso del jugador. inp = {izq, der, saltar (mantenido), saltoPulsado, correr}
local function pasoJugador(p, inp, dt, ev)
    local dir = (inp.der and 1 or 0) - (inp.izq and 1 or 0)
    if (p.paredT or 0) > 0 then p.paredT = p.paredT - dt; dir = p.paredDir end   -- (2.0) SALTO EN PARED: un momentito sales despedido
    local vmax = inp.correr and FIS.corre or FIS.camina
    if (p.zapatos or 0) > 0 then vmax = vmax * 1.35 end   -- MaximotOS: SUPER ZAPATOS
    vmax = vmax * (p.velX or 1)   -- MaximotOS: habilidad del personaje (DINO corre mas)
    if dir ~= 0 then
        local acc = p.suelo and FIS.accSuelo or FIS.accAire
        if p.vx * dir < 0 and p.suelo then acc = acc + FIS.fren end   -- dar la vuelta rapido
        local v = p.vx * dir
        if v < vmax then
            v = math.min(vmax, v + acc * dt)
        else
            -- venia mas rapido (soltaste correr): frena poco a poco hasta la velocidad normal
            v = math.max(vmax, v - FIS.fren * dt * (p.suelo and 1 or 0.3))
        end
        p.vx = v * dir
        p.mira = dir
    else
        local f = FIS.fren * dt * (p.suelo and 1 or 0.35)
        if math.abs(p.vx) <= f then p.vx = 0 else p.vx = p.vx - f * ((p.vx > 0) and 1 or -1) end
    end
    if p.suelo then p.coyote = FIS.coyote; p.dobleUsado = false else p.coyote = p.coyote - dt end
    if inp.saltoPulsado then p.buffer = FIS.buffer else p.buffer = p.buffer - dt end
    ev.salto = false
    if p.buffer > 0 and p.coyote > 0 then
        -- p.vy = -FIS.salto; p.coyote = 0; p.buffer = 0; p.cortado = false; p.resorteo = false
        -- p.vy = -FIS.salto * (((p.zapatos or 0) > 0) and 1.15 or 1) * (p.saltoX or 1); p.coyote = 0; p.buffer = 0; p.cortado = false; p.resorteo = false   (antes)
        -- MaximotOS: BOTAS RESORTE = salto mas alto
        p.vy = -FIS.salto * (((p.zapatos or 0) > 0) and 1.15 or 1) * (p.saltoX or 1) * ((((p.botas or 0) > 0) or p.botasSiempre) and 1.3 or 1)
        p.coyote = 0; p.buffer = 0; p.cortado = false; p.resorteo = false
        ev.salto = "normal"
    elseif p.buffer > 0 and not p.suelo and p.nadar then   -- MaximotOS: en el agua nadas (saltas en el aire)
        p.vy = -FIS.doble * 0.7; p.buffer = 0; p.cortado = false; p.resorteo = false
        ev.salto = "doble"
    elseif p.buffer > 0 and not p.suelo and p.pared and NV.paredJunto(p) ~= 0 then   -- (2.0) SALTO EN PARED (mejora)
        local lado = NV.paredJunto(p)
        p.vy = -FIS.salto * 0.92 * (p.saltoX or 1); p.vx = -lado * FIS.corre
        p.paredT, p.paredDir, p.mira = 0.14, -lado, -lado
        p.buffer = 0; p.cortado = false; p.resorteo = false; p.dobleUsado = false
        ev.salto = "doble"
    -- elseif p.buffer > 0 and not p.suelo and p.poder == "propulsor" and not p.dobleUsado then
    elseif p.buffer > 0 and not p.suelo and (p.poder == "propulsor" or p.dobleSiempre) and not p.dobleUsado then
        p.vy = -FIS.doble; p.dobleUsado = true; p.buffer = 0; p.cortado = false; p.resorteo = false
        ev.salto = "doble"
    end
    if not inp.saltar and p.vy < 0 and not p.cortado and not p.resorteo then
        p.vy = p.vy * FIS.corte; p.cortado = true
    end
    p.vy = math.min(FIS.caida, p.vy + FIS.grav * dt)
    -- MaximotOS: JETPACK (vuelas) y PARAGUAS (planeas) mientras mantienes saltar
    if inp.saltar and not p.suelo then
        if (p.jetT or 0) > 0 or (p.jetFuel or 0) > 0 then
            if p.vy > -40 then
                p.vy = math.max(-120, p.vy - 1500 * dt)
                if (p.jetT or 0) <= 0 then p.jetFuel = p.jetFuel - dt end
            end
        elseif (p.paraguas or 0) > 0 and p.vy > 32 then
            p.vy = 32
        elseif p.planea and p.vy > 55 then   -- MaximotOS: el FANTASMA cae despacito
            p.vy = 55
        end
    end
    if p.suelo and p.jetMax then p.jetFuel = p.jetMax end
    if p.machucon then p.vx = 0; p.vy = 340 end   -- MaximotOS: MACHUCON (abajo en el aire): cae rapido y rompe
    moverCuerpo(p, dt, ev)
    p.suelo = ev.suelo
    if ev.suelo then p.resorteo = false; p.combo = 0 end   -- (2.0) al pisar el suelo se acaba el COMBO
    if ev.resorte then
        p.vy = -FIS.resorte; p.suelo = false; p.resorteo = true; p.coyote = 0
    end
    ev.peligro = tocaPeligro(p)
    ev.cayo = p.y > FILAS * T + 10
    return ev
end

-- ------------------------------------------------------------------ guardado
local save

local function porDefecto()
    local s = {chispas = 0, abierto = 1, ultimo = 1, skin = "clasico", skins = {clasico = true},
        sonido = true, terminado = false, niveles = {}, reserva = nil, retos = {}, omega = false, omegaVeces = 0}   -- MaximotOS: TORRE OMEGA
    -- for i = 1, #NIVELES do s.niveles[i] = {hecho = false, gemas = {false, false, false}, mejor = 0, secreto = false} end
    for i = 1, #NIVELES do   -- MaximotOS: + 3 estrellas por nivel
        s.niveles[i] = {hecho = false, gemas = {false, false, false}, mejor = 0, secreto = false, estrellas = {false, false, false}}
    end
    s.armas, s.vistas = {}, {}   -- MaximotOS: armas compradas y armas ya encontradas (s.arma = la que llevas)
    s.mejoras = {}   -- (2.0) MEJORAS compradas en el menu MEJORAS
    s.doomsdays, s.mejorCombo, s.chispasTotal = 0, 0, 0   -- (3.0) DOOMSDAY sobrevividos y TROFEOS
    s.reyesFin, s.doomsitas, s.mejorRacha = 0, 0, 0   -- (3.0) REYES DEL FIN vencidos, DOOMSITAS y mejor RACHA
    return s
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

--[==[ antes: un solo archivo (si se apagaba la consola justo al guardar se perdia todo)
local function guardar()
    love.filesystem.write("progreso.lua", "return " .. serializar(save))
end
]==]
-- MaximotOS: primero la copia y luego el principal: si se apaga a la mitad, uno de los dos sirve
local function guardar()
    local txt = "return " .. serializar(save)
    love.filesystem.write("progreso-copia.lua", txt)
    love.filesystem.write("progreso.lua", txt)
end

local function skinPorId(id)
    for _, s in ipairs(SKINS) do if s.id == id then return s end end
    return nil
end

local function entero(v, min, max, def)
    if type(v) ~= "number" or v ~= v then return def end
    return math.max(min, math.min(max, math.floor(v)))
end

-- lee el guardado revisando cada dato: un archivo danado nunca truena el juego
local function cargarGuardado()
    save = porDefecto()
    -- if not love.filesystem.getInfo("progreso.lua") then return end
    -- local ok, d = pcall(function() return love.filesystem.load("progreso.lua")() end)
    -- if not ok or type(d) ~= "table" then return end
    -- MaximotOS: si el principal esta roto (se apago al guardar) se usa la copia
    local d
    for _, nombre in ipairs({"progreso.lua", "progreso-copia.lua"}) do
        if love.filesystem.getInfo(nombre) then
            local ok, r = pcall(function() return love.filesystem.load(nombre)() end)
            if ok and type(r) == "table" then d = r; break end
        end
    end
    if not d then return end
    save.chispas = entero(d.chispas, 0, 9999999, 0)
    save.abierto = entero(d.abierto, 1, #NIVELES, 1)
    save.ultimo = entero(d.ultimo, 1, save.abierto, 1)
    if type(d.sonido) == "boolean" then save.sonido = d.sonido end
    if type(d.terminado) == "boolean" then save.terminado = d.terminado end
    if save.terminado and save.abierto == 12 then save.abierto = 13 end   -- MaximotOS: mundo nuevo para quien ya gano
    if type(d.skins) == "table" then
        for _, s in ipairs(SKINS) do if d.skins[s.id] == true then save.skins[s.id] = true end end
    end
    if type(d.skin) == "string" and save.skins[d.skin] then save.skin = d.skin end
    if d.reserva == "estrella" then save.reserva = "estrella" end   -- MaximotOS
    -- if type(d.retos) == "table" then for m = 1, 5 do save.retos[m] = d.retos[m] == true end end   (antes)
    if type(d.retos) == "table" then for m = 1, #MUNDOS do save.retos[m] = d.retos[m] == true end end   -- MaximotOS: + RETO del mundo 6
    save.omega = d.omega == true   -- MaximotOS: ya venciste a OMEGA VOLTIO
    save.omegaVeces = entero(d.omegaVeces, 0, 9999, 0)
    NV.cargarArmas(d)   -- MaximotOS: armas (los guardados viejos no las traen)
    NV.cargarMejoras(d)   -- (2.0) MEJORAS (los guardados viejos no las traen: quedan vacias)
    V3.cargar(d)   -- (3.0) DOOMSDAY y trofeos (los guardados viejos no los traen: quedan en 0)
    if type(d.niveles) == "table" then
        for i = 1, #NIVELES do
            local n = d.niveles[i]
            if type(n) == "table" then
                local s = save.niveles[i]
                s.hecho = n.hecho == true
                s.mejor = entero(n.mejor, 0, 99999, 0)
                s.secreto = n.secreto == true
                if type(n.gemas) == "table" then
                    for k = 1, 3 do s.gemas[k] = n.gemas[k] == true end
                end
                -- MaximotOS: estrellas (los guardados viejos no las traen: un nivel terminado ya tiene la 1a)
                if type(n.estrellas) == "table" then
                    for k = 1, 3 do s.estrellas[k] = n.estrellas[k] == true end
                end
                if s.hecho then s.estrellas[1] = true end
            end
        end
    end
    -- MaximotOS: un nivel terminado siempre abre el siguiente (por si el guardado venia raro)
    for i = 1, #NIVELES do
        if save.niveles[i].hecho then save.abierto = math.max(save.abierto, math.min(#NIVELES, i + 1)) end
    end
    save.ultimo = math.max(1, math.min(save.ultimo, save.abierto))
end

local function secretosTotales()   -- MaximotOS: salas secretas encontradas
    local n, total = 0, 0
    for i = 1, #NIVELES do
        -- if not NIVELES[i].jefe then total = total + 1; if save.niveles[i].secreto then n = n + 1 end end
        if SECRETOS_MUNDO.fin[i] then total = total + 1; if save.niveles[i].secreto then n = n + 1 end end
    end
    return n, total
end

local function gemasTotales()
    local n = 0
    for i = 1, #NIVELES do
        if not NIVELES[i].jefe then for k = 1, 3 do if save.niveles[i].gemas[k] then n = n + 1 end end end
    end
    return n
end

-- ------------------------------------------------------------------ estado del juego
local estado = "titulo"   -- titulo | mapa | jugando | pausa | completo | final | colores | ajustes
local menu = {titulo = 1, mapa = 1, colores = 1, ajustes = 1, pausa = 1, borrar = 0}
local j                    -- jugador
local cam = 0
local ents, parts, flot = {}, {}, {}
local run = {}
local evJ, evE = {}, {}
local entrada = {izq = false, der = false, saltar = false, saltoPulsado = false, correr = false}
local saltoPendiente = false

local function chocan(a, b)
    return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
end

local function chispazo(x, y, n, cols)
    cols = cols or ARCOIRIS
    for _ = 1, n do
        if #parts >= 220 then return end
        local a = rnd() * math.pi * 2
        local v = 20 + rnd() * 55
        -- antes: parts[#parts + 1] = {x = ..., vida = ..., col = ...} (una tabla nueva por chispa)
        local p = NV.nuevaParticula()
        p.x, p.y, p.vx, p.vy = x, y, math.cos(a) * v, math.sin(a) * v - 25
        p.vida, p.col, p.g, p.tam = 0.3 + rnd() * 0.4, cols[rnd(#cols)], nil, (n >= 12 and rnd() < 0.3) and 2 or 1
        parts[#parts + 1] = p
    end
end

local function flotante(s, x, y, col)
    if #flot >= 20 then table.remove(flot, 1) end
    flot[#flot + 1] = {s = s, x = x, y = y, vida = 0.9, col = col or C.amarillo}
end

-- MaximotOS: enemigos mas rapidos (Maximo dijo que estaba muy facil) y cada nivel un poco mas que el anterior
-- MaximotOS (idea de Maximo): cada personaje tiene una habilidad especial
local HABILIDADES = {
    clasico  = {txt = "EQUILIBRADO"},
    fuego    = {txt = "LA LAVA NO LE HACE NADA", lava = true},
    menta    = {txt = "DOBLE SALTO SIEMPRE", doble = true},
    noche    = {txt = "VE DE NOCHE E IMAN CHICO", ve = true, iman = true},
    oro      = {txt = "CHISPAS DOBLES", oro = true},
    arcoiris = {txt = "SIEMPRE EMPIEZA CON ESCUDO", escudo = true},
    gato     = {txt = "SALTA MAS ALTO", salto = 1.18},
    alien    = {txt = "JETPACK CHIQUITO: MANTEN A", jet = 0.6},
    dino     = {txt = "CORRE MAS RAPIDO", vel = 1.22},
    -- MaximotOS: personajes de estrellas
    conejo   = {txt = "PISA ERIZOS SIN DANO", pisaTodo = true},
    pinguino = {txt = "NO RESBALA Y EL VIENTO NO LO MUEVE", firme = true},
    fantasma = {txt = "MANTEN A Y CAE DESPACITO", planea = true},
}
local function aplicarHabilidad(p)
    local h = HABILIDADES[save.skin] or HABILIDADES.clasico
    p.lava, p.dobleSiempre, p.ve, p.imanChico, p.oro = h.lava, h.doble, h.ve, h.iman, h.oro
    p.pisaTodo, p.firme, p.planea = h.pisaTodo, h.firme, h.planea   -- MaximotOS
    p.saltoX, p.velX = h.salto or 1, h.vel or 1
    p.jetMax, p.jetFuel = h.jet, h.jet
    if h.escudo then p.escudo = true end
    NV.aplicarArma(p)   -- MaximotOS: el arma que elegiste en ARMAS
    NV.aplicarMejoras(p)   -- (2.0) MEJORAS compradas
end
-- y cada mundo tiene su power-up (sale de los bloques X, a veces en vez del doble salto)
local PODER_MUNDO = {"zapatos", "iman", "paraguas", "traje", "jetpack"}
PODER_MUNDO[6] = "botas"   -- MaximotOS: mundo 6

local function rapidez() return 1.35 + 0.04 * ((nivel and nivel.indice or 1) - 1) end

local function crearEnemigo(e)
    local x, y = e.x, e.y
    local f = rapidez()
    if e.letra == "g" then
        -- return {tipo = "gota", x = x + 1, y = y + T - 6, w = 8, h = 6, vx = 0, vy = 0, dir = -1, vel = 18, pisable = true}
        return {tipo = "gota", x = x + 1, y = y + T - 6, w = 8, h = 6, vx = 0, vy = 0, dir = -1, vel = 18 * f, pisable = true}
    elseif e.letra == "e" then
        -- return {tipo = "erizo", x = x + 1, y = y + T - 7, w = 8, h = 7, vx = 0, vy = 0, dir = -1, vel = 22, pisable = false}
        return {tipo = "erizo", x = x + 1, y = y + T - 7, w = 8, h = 7, vx = 0, vy = 0, dir = -1, vel = 22 * f, pisable = false}
    elseif e.letra == "d" then
        return {tipo = "dron", x = x, y = y + 2, w = 9, h = 6, x0 = x, y0 = y + 2, t = rnd() * 6, pisable = true, rap = f}
    elseif e.letra == "r" then
        return {tipo = "rana", x = x + 1, y = y + T - 7, w = 8, h = 7, vx = 0, vy = 0, timer = 1 + rnd(), pisable = true}
    elseif e.letra == "f" then
        return {tipo = "fuego", x = x + 2, y = y + 2, w = 6, h = 6, vy = 0, y0 = y + 2, espera = 0.5 + rnd() * 1.5,
            oculto = true, pisable = false}
    elseif e.letra == "m" then
        -- MaximotOS: murcielago (en el espacio es un platillo): vuela en ochos
        return {tipo = "murcielago", x = x, y = y, w = 9, h = 6, x0 = x, y0 = y, t = rnd() * 6, pisable = true, rap = f}
    elseif e.letra == "V" then
        -- return {tipo = "jefe", x = x - 6, y = y + T - 16, w = 16, h = 16, vx = 0, vy = 0, hp = 3, fase = "intro",
        --[==[ antes: se regresaba directo
        return {tipo = "jefe", x = x - 6, y = y + T - 16, w = 16, h = 16, vx = 0, vy = 0, hp = (nivel and nivel.def.hp) or 3, fase = "intro",
            -- timer = 2.2, inv = 0, dir = -1, subio = false}
            timer = 2.2, inv = 0, dir = -1, subio = false,
            estilo = nivel and nivel.def.estilo, xMin = (nivel and nivel.def.reto) and (x - 15 * T) or nil,   -- MaximotOS: jefes distintos
            centro = (nivel and nivel.def.reto) and (x - 6 * T) or (W / 2)}   -- MaximotOS: centro de SU arena (en el RETO no es W / 2)
        ]==]
        local jefe = {tipo = "jefe", x = x - 6, y = y + T - 16, w = 16, h = 16, vx = 0, vy = 0, hp = (nivel and nivel.def.hp) or 3, fase = "intro",
            timer = 2.2, inv = 0, dir = -1, subio = false,
            estilo = nivel and nivel.def.estilo, xMin = (nivel and nivel.def.reto) and (x - 15 * T) or nil,   -- MaximotOS: jefes distintos
            centro = (nivel and nivel.def.reto) and (x - 6 * T) or (W / 2)}   -- MaximotOS: centro de SU arena (en el RETO no es W / 2)
        -- if nivel and nivel.def.fases then NV.prepararFases(jefe) end   (antes)
        if nivel and nivel.def.fases then NV.prepararFases(jefe, nivel.def.fasesLista) end   -- MaximotOS: MEGA VOLTIO y OMEGA VOLTIO tienen fases
        return jefe
    else
        return NV.crearEnemigo(e, f)   -- MaximotOS: enemigos y objetos nuevos
    end
end

-- local function iniciarNivel(i)
local function iniciarNivel(i, def)   -- MaximotOS: def = nivel especial (RETO)
    -- nivel = armarNivel(i)
    nivel = armarNivel(i, def)
    atlasDe(nivel.mundo)
    local ini = nivel.inicio
    j = nuevoJugador(ini.x, ini.y)
    aplicarHabilidad(j)   -- MaximotOS
    nivel.respawn = {x = ini.x, y = ini.y}
    ents, parts, flot = {}, {}, {}
    for _, e in ipairs(nivel.enemigos) do ents[#ents + 1] = crearEnemigo(e) end
    run = {chispas = 0, gemas = {false, false, false}, caidas = 0, t = 0, pisados = 0}
    cam = 0
    saltoPendiente = false
    save.ultimo = i
    estado = "jugando"
    -- tocarMusica(nivel.def.jefe and "jefe" or MUNDOS[nivel.mundo].musica)
    tocarMusica((nivel.def.jefe or nivel.def.reto) and "jefe" or MUNDOS[nivel.mundo].musica)
    -- MaximotOS: en el ESPACIO hay menos gravedad (saltas mas alto y caes despacio)
    for k, v in pairs(FIS_BASE) do FIS[k] = v end   -- MaximotOS: fisica normal y luego el truco
    local gm = MUNDOS[nivel.mundo].gravedad or 1
    FIS.grav, FIS.caida = 900 * gm, 270 * math.sqrt(gm)
    local tr
    if def then tr = def.truco else tr = TRUCOS[i] end
    nivel.truco = tr
    run.trucoT = tr and 3.5 or 0
    run.vientoT = 0
    -- if tr == "hielo" then FIS.accSuelo = FIS_BASE.accSuelo * 0.35; FIS.fren = FIS_BASE.fren * 0.15
    if tr == "hielo" and not j.firme then FIS.accSuelo = FIS_BASE.accSuelo * 0.35; FIS.fren = FIS_BASE.fren * 0.15   -- el PINGUINO no resbala
    elseif tr == "agua" then FIS.grav = FIS.grav * 0.55; FIS.caida = FIS.caida * 0.45; j.nadar = true
    elseif tr == "gigante" then FIS.salto = FIS_BASE.salto * 1.2; FIS.doble = FIS_BASE.doble * 1.15
    elseif tr == "rapido" then FIS.camina = FIS_BASE.camina * 1.3; FIS.corre = FIS_BASE.corre * 1.3 end
    NV.iniciar()   -- MaximotOS: metas del nivel (baterias, reloj, lo que persigue, camara)
end

-- MaximotOS: la SALA SECRETA (se llega saltando el portal del final). Guarda chispas y gemas que ya llevabas.
local function entrarSalaSecreta()
    local i = nivel.indice
    nivel = armarNivel(i, {mundo = nivel.mundo, nombre = "SALA SECRETA", secreta = true,
        -- trozos = {"s_inicio", "s_sala", "s_sala2", "s_sala", "s_fin"}})
        trozos = ({{"s_inicio", "s_sala", "s_sala2", "s_sala", "s_fin"},
                   {"s_inicio", "s_torre", "s_cristales", "s_torre", "s_fin"},
                   {"s_inicio", "s_cristales", "s_sala2", "s_torre", "s_fin"},
                   {"s_inicio", "s_sala2", "s_torre", "s_cristales", "s_sala", "s_fin"}})[(i - 1) % 4 + 1]})
    local ini = nivel.inicio
    local poder, escudo = j.poder, j.escudo
    -- local im, za, es = j.iman, j.zapatos, j.estrella
    local guardo = {}
    -- for _, k in ipairs({"iman", "zapatos", "estrella", "paraguas", "trajeFuego", "jetT"}) do guardo[k] = j[k] end   (antes)
    for _, k in ipairs({"iman", "zapatos", "estrella", "paraguas", "trajeFuego", "jetT", "arma", "botas"}) do guardo[k] = j[k] end   -- MaximotOS: + armas
    j = nuevoJugador(ini.x, ini.y)
    aplicarHabilidad(j)
    j.poder, j.escudo = poder, escudo or j.escudo
    -- j.iman, j.zapatos, j.estrella = im, za, es
    for k, v in pairs(guardo) do j[k] = v end
    nivel.respawn = {x = ini.x, y = ini.y}
    ents, parts, flot = {}, {}, {}
    cam = 0
    run.secreto = true
    run.chispas = run.chispas + 25
    sonar(SFX.poder)
    flotante("SALA SECRETA! +25", ini.x - 10, ini.y - 16, C.amarillo)
    chispazo(ini.x + 3, ini.y, 30)
end

-- MaximotOS: SALA DEL TESORO (a mitad del nivel). Al salir regresas a donde estabas.
local function entrarTesoro()
    local puerta = nivel.puertaTesoro
    nivel.puertaTesoro = nil
    run.volver = {nivel = nivel, ents = ents, x = puerta.x + 2 * T, y = j.y, cam = cam}
    nivel = armarNivel(run.volver.nivel.indice, {mundo = run.volver.nivel.mundo, nombre = "SALA DEL TESORO", volver = true,
        -- trozos = {"s_inicio", "t_tesoro", "s_fin"}})
        trozos = {"s_inicio", ({"t_tesoro", "t_tesoro2", "t_tesoro3", "t_tesoro4"})[(run.volver.nivel.indice - 1) % 4 + 1], "s_fin"}})
    local ini = nivel.inicio
    j.x, j.y, j.vx, j.vy = ini.x, ini.y, 0, 0
    j.sobre, j.machucon = nil, false   -- MaximotOS: no lo arrastra la plataforma del otro nivel
    nivel.respawn = {x = ini.x, y = ini.y}
    ents = {}
    if nivel.regalo then
        ents[1] = {tipo = "item", clase = "regalo", x = nivel.regalo.x, y = nivel.regalo.y, w = 8, h = 8, sale = 0, y0 = nivel.regalo.y, t = 0}
    end
    cam = 0
    sonar(SFX.poder)
    flotante("SALA DEL TESORO!", ini.x - 10, ini.y - 16, C.amarillo)
end

local function salirTesoro()
    local v = run.volver
    run.volver = nil
    nivel, ents, cam = v.nivel, v.ents, v.cam
    FILAS = #nivel.mapa   -- MaximotOS: los niveles verticales son mas altos
    atlasDe(nivel.mundo)
    j.x, j.y, j.vx, j.vy = v.x, v.y, 0, 0
    j.sobre, j.machucon = nil, false   -- MaximotOS
    sonar(SFX.antena)
end

local function usarReserva()
    if save.reserva ~= "estrella" or j.muerto then return end
    save.reserva = nil
    guardar()
    j.estrella = 10
    sonar(SFX.poder)
    flotante("ESTRELLA!", j.x - 14, j.y - 10, C.amarillo)
    chispazo(j.x + 3, j.y + 4, 25)
end

local function reaparecer()
    j.x, j.y = nivel.respawn.x, nivel.respawn.y
    j.vx, j.vy = 0, 0
    j.muerto = nil
    j.inv = 1.5
    j.poder, j.escudo = nil, false
    j.iman, j.zapatos, j.estrella = 0, 0, 0   -- MaximotOS
    j.paraguas, j.trajeFuego, j.jetT = 0, 0, 0
    aplicarHabilidad(j)
    j.suelo, j.cortado = false, true
    -- MaximotOS (idea de Maximo): si te caes muchas veces te llega una AYUDA
    if run.caidas >= 3 and run.caidas % 3 == 0 then
        j.escudo, j.poder = true, "propulsor"
        if run.caidas >= 6 then j.estrella = 6 end
        flotante("AYUDA: ESCUDO Y DOBLE SALTO!", math.max(cam + 2, j.x - 50), j.y - 14, C.verde)
        sonar(SFX.poder)
    end
    NV.alReaparecer()   -- MaximotOS
end

local function morir()
    if j.muerto then return end
    j.muerto = 1.1
    j.vx, j.vy = 0, -230
    run.caidas = run.caidas + 1
    j.flash = 0.15; temblor = math.max(temblor, 0.2)   -- MaximotOS
    sonar(SFX.muerte)
    chispazo(j.x + 3, j.y + 4, 14)
end

-- golpe de un enemigo o pinchos: primero se pierde el escudo, luego el poder, luego la vida
local function danar()
    if j.muerto or j.inv > 0 then return end
    if (j.estrella or 0) > 0 then return end   -- MaximotOS: la estrella te protege
    if j.escudo then
        -- j.escudo = false; j.inv = 1.5; sonar(SFX.danio); chispazo(j.x + 3, j.y + 4, 8, {C.cian, C.blanco})   (antes)
        j.escudo = false; j.inv = 1.5; sonar(SFX.danio); chispazo(j.x + 3, j.y + 4, 8, NV.K_CB)   -- (4.0) tabla fija
        j.flash = 0.12; temblor = math.max(temblor, 0.12)   -- MaximotOS: destello blanco
    elseif j.poder then
        -- j.poder = nil; j.inv = 1.5; sonar(SFX.danio); chispazo(j.x + 3, j.y + 4, 8, {C.gris, C.blanco})   (antes)
        j.poder = nil; j.inv = 1.5; sonar(SFX.danio); chispazo(j.x + 3, j.y + 4, 8, NV.K_GB)   -- (4.0) tabla fija
        j.flash = 0.12; temblor = math.max(temblor, 0.12)
    else
        morir()
    end
end

local function completarNivel()
    V3.alCompletar()   -- (3.0) DOOMSDAY superado y BOLSA DE CHISPAS
    -- MaximotOS: TORRE OMEGA superada (el bono de 500 ya va en run.chispas)
    if nivel.def.omega then
        run.omegaOK, run.omegaPrimera = true, not save.omega
        save.omega = true
        save.omegaVeces = (save.omegaVeces or 0) + 1
        save.chispas = math.min(9999999, save.chispas + run.chispas)
        guardar()
        sonar(SFX.nivel)
        finEspera = 0.8
        estado = "completo"
        tocarMusica("titulo")
        run.finalT = 0
        return
    end
    -- MaximotOS: NIVEL RETO superado
    if nivel.def.reto then
        save.retos = save.retos or {}
        save.retos[nivel.mundo] = true
        save.chispas = save.chispas + run.chispas + 100
        run.retoOK = true
        guardar()
        sonar(SFX.nivel)
        finEspera = 0.8
        estado = "completo"
        tocarMusica("titulo")
        run.finalT = 0
        return
    end
    local i = nivel.indice
    local s = save.niveles[i]
    s.hecho = true
    NV.darEstrellas(i, s)   -- MaximotOS: estrellas del nivel (y personajes que se desbloquean)
    for k = 1, 3 do if run.gemas[k] then s.gemas[k] = true end end
    s.mejor = math.max(s.mejor, run.chispas)
    if run.secreto then s.secreto = true end   -- MaximotOS
    save.chispas = save.chispas + run.chispas
    save.abierto = math.max(save.abierto, math.min(#NIVELES, i + 1))
    if i < #NIVELES then save.ultimo = i + 1 end
    if nivel.def.jefe then save.terminado = true end
    guardar()
    sonar(SFX.nivel)
    finEspera = 0.8
    -- estado = nivel.def.jefe and "final" or "completo"   (antes)
    -- tocarMusica(nivel.def.jefe and "titulo" or nil)
    local final = nivel.def.jefe and not nivel.def.glacio   -- MaximotOS: GLACIO da la pantalla normal de nivel completo
    estado = final and "final" or "completo"
    tocarMusica(final and "titulo" or nil)
    run.finalT = 0
end

local function golpearBloque(c, r)
    local ch = nivel.mapa[r] and nivel.mapa[r][c]
    local x, y = (c - 1) * T, (r - 1) * T
    if ch == "C" or ch == "H" then
        nivel.mapa[r][c] = "c"
        run.chispas = run.chispas + 1
        sonar(SFX.chispa)
        flotante("+1", x + 2, y - 6)
        -- chispazo(x + 5, y, 5, {C.amarillo, C.blanco})   (antes)
        chispazo(x + 5, y, 5, NV.K_AB)   -- (4.0) tabla fija
    elseif ch == "W" then   -- MaximotOS: bloque invisible con DOBLE SALTO (para llegar al tesoro)
        nivel.mapa[r][c] = "c"
        sonar(SFX.poder)
        ents[#ents + 1] = {tipo = "item", clase = "propulsor", x = x + 1, y = y - 1, w = 8, h = 8, sale = 0.5, y0 = y - 9, t = 0}
        chispazo(x + 5, y + 5, 12)
    elseif ch == "E" then   -- MaximotOS: bloque rompible
        NV.romper(c, r)
    elseif ch == "Q" then   -- MaximotOS: bloque invisible -> puerta al tesoro
        nivel.mapa[r][c] = "c"
        sonar(SFX.poder)
        -- nivel.puertaTesoro = {x = x + 3 * T, y = y + 2 * T, w = T, h = 2 * T}
        local alto = (nivel.qs and nivel.qs[1] and nivel.qs[1].alto) or 4
        nivel.puertaTesoro = {x = x + 3 * T, y = y + (alto - 2) * T, w = T, h = 2 * T}   -- un poco a la derecha, para que tu decidas entrar
        flotante("UNA PUERTA SECRETA!", x - 34, y - 8, C.amarillo)
        chispazo(x + 5, y + 5, 20)
    elseif ch == "X" or ch == "Y" then
        nivel.mapa[r][c] = "c"
        sonar(SFX.poder)
        -- ents[#ents + 1] = {tipo = "item", clase = (ch == "X") and "propulsor" or "escudo",
        --     x = x + 1, y = y - 1, w = 8, h = 8, sale = 0.5, y0 = y - 9, t = 0}
        -- MaximotOS: ahora hay 5 power-ups; cada bloque da uno al azar
        local clase
        -- if ch == "X" then clase = ({"propulsor", "iman", "zapatos"})[rnd(3)]
        -- if ch == "X" then clase = (rnd() < 0.5) and "propulsor" or PODER_MUNDO[nivel.mundo]   (antes)
        if ch == "X" then clase = NV.claseX()   -- MaximotOS: con el mundo 6 abierto tambien salen ARMAS
        else clase = (rnd() < 0.6) and "escudo" or "estrella" end
        ents[#ents + 1] = {tipo = "item", clase = clase,
            x = x + 1, y = y - 1, w = 8, h = 8, sale = 0.5, y0 = y - 9, t = 0}
    else
        sonar(SFX.golpe)
    end
    if nivel.mapa[r] and nivel.mapa[r][c] ~= ch then NV.tc(c, r) end   -- MaximotOS: el bloque cambio de dibujo
    -- lo que estaba parado arriba del bloque sale volando
    for _, e in ipairs(ents) do
        if e.pisable and not e.muerto and e.tipo ~= "dron" and e.x < x + T and e.x + e.w > x
            and math.abs((e.y + e.h) - y) < 2 then
            e.muerto = true
            run.pisados = run.pisados + 1
            chispazo(e.x + 4, e.y + 3, 8)
        end
    end
end

local function recogerTiles()
    local c1, c2 = math.floor(j.x / T) + 1, math.floor((j.x + j.w - 0.01) / T) + 1
    local r1, r2 = math.floor(j.y / T) + 1, math.floor((j.y + j.h - 0.01) / T) + 1
    for r = math.max(1, r1), math.min(FILAS, r2) do
        for c = math.max(1, c1), math.min(nivel.ancho, c2) do
            local ch = nivel.mapa[r][c]
            if ch == "o" then
                nivel.mapa[r][c] = "."
                -- run.chispas = run.chispas + 1
                run.chispas = run.chispas + (j.oro and 2 or 1)   -- MaximotOS: ORO junta doble
                run.recogidas = (run.recogidas or 0) + 1         -- MaximotOS: para la estrella de chispas
                sonar(SFX.chispa)
                -- chispazo((c - 1) * T + 5, (r - 1) * T + 5, 3, {C.amarillo, C.blanco})   (antes)
                chispazo((c - 1) * T + 5, (r - 1) * T + 5, 3, NV.K_AB)   -- (4.0) tabla fija
            elseif ch == "G" then
                nivel.mapa[r][c] = "."
                local k = nivel.gemaEn[r * 1000 + c]
                if k then run.gemas[k] = true end
                sonar(SFX.gema)
                flotante("GEMA!", (c - 1) * T - 6, (r - 1) * T - 4, C.cian)
                -- chispazo((c - 1) * T + 5, (r - 1) * T + 5, 12, {C.cian, C.blanco, C.azul})   (antes)
                chispazo((c - 1) * T + 5, (r - 1) * T + 5, 12, NV.K_CBA)   -- (4.0) tabla fija
            end
        end
    end
end

local function actualizarJefe(e, dt)
    if e.fase == "muere" then
        e.timer = e.timer - dt
        if rnd() < 0.3 then chispazo(e.x + rnd(0, 16), e.y + rnd(0, 16), 4) end
        temblor = 0.1
        if e.timer <= 0 then
            e.muerto = true
            -- nivel.portal = {x = 9 * T, y = 15 * T, w = T, h = 2 * T}
            nivel.portal = {x = nivel.portalJefeX or 9 * T, y = 15 * T, w = T, h = 2 * T}
            chispazo(e.x + 8, e.y + 8, 40)
            sonar(SFX.poder)
        end
        return
    end
    e.inv = math.max(0, e.inv - dt)
    if e.fases then NV.jefeFases(e, dt) end   -- MaximotOS: cambio de fase, piso electrico, chispas
    -- local enojo = 3 - e.hp
    local enojo = math.max(0, 3 - e.hp)   -- MaximotOS: con 5 de vida (MEGA VOLTIO) caminaba para atras
    if e.fases then enojo = e.etapa - 1 end   -- MaximotOS: con fases, cada fase es mas brava (0, 1, 2, 3)
    local embiste = e.estilo == "embiste" or e.estilo == "mega"   -- MaximotOS: jefes distintos
    local rayos = e.estilo == "rayos" or e.estilo == "mega"
    if e.fase == "intro" then
        e.vx = 0
        e.timer = e.timer - dt
        if e.timer <= 0 then e.fase = "camina"; e.timer = 1.2 end
    elseif e.fase == "camina" then
        e.dir = (j.x + 3 < e.x + 8) and -1 or 1
        e.vx = e.dir * (26 + enojo * 14)
        e.timer = e.timer - dt
        -- if e.timer <= 0 then e.fase = "prepara"; e.timer = 0.45 - enojo * 0.08 end
        -- MaximotOS: siempre avisa al menos 0.3 seg antes de atacar (con 4 fases el aviso se hacia muy corto)
        if e.timer <= 0 then e.fase = "prepara"; e.timer = e.fases and math.max(0.3, 0.45 - enojo * 0.08) or (0.45 - enojo * 0.08) end
    elseif e.fase == "lanza" then   -- MaximotOS: levanta los brazos y lanza un ataque especial (ayudantes, rayos, piso)
        e.vx = 0
        e.timer = e.timer - dt
        if e.timer <= 0 then e.fase = "camina"; e.timer = 1.0 / (e.k or 1) end
    elseif e.fase == "prepara" then
        e.vx = 0
        e.timer = e.timer - dt
        -- if e.timer <= 0 then
        --     e.fase = "salta"; e.vy = -360; e.subio = false
        --     e.vx = math.max(-95, math.min(95, (j.x - e.x) * 0.9))
        -- end
        if e.timer <= 0 then
            e.ataques = (e.ataques or 0) + 1
            --[==[ antes: solo saltar o embestir
            if embiste and e.ataques % 2 == 0 then   -- MaximotOS: EMBESTIDA por el piso (saltala!)
                e.fase = "embiste"; e.timer = 1.2
                e.dir = (j.x + 3 < e.x + 8) and -1 or 1
                flotante("!", e.x + 7, e.y - 10, C.rojo)
                sonar(SFX.jefe)
            else
                e.fase = "salta"; e.vy = -360; e.subio = false
                e.vx = math.max(-95, math.min(95, (j.x - e.x) * 0.9))
            end
            ]==]
            -- MaximotOS: con fases cada fase tiene su lista de ataques (NV.jefeAtaque lanza los especiales y regresa nil)
            local atk
            if e.fases then atk = NV.jefeAtaque(e)
            else atk = (embiste and e.ataques % 2 == 0) and "embiste" or "salta" end
            if atk == "embiste" then   -- MaximotOS: EMBESTIDA por el piso (saltala!)
                e.fase = "embiste"; e.timer = 1.2
                e.dir = (j.x + 3 < e.x + 8) and -1 or 1
                flotante("!", e.x + 7, e.y - 10, C.rojo)
                sonar(SFX.jefe)
            elseif atk == "salta" then
                local vmax = 95 * (e.k or 1)   -- MaximotOS: en las fases altas brinca mas lejos
                e.fase = "salta"; e.vy = -360; e.subio = false
                e.vx = math.max(-vmax, math.min(vmax, (j.x - e.x) * 0.9))
            end
        end
    elseif e.fase == "embiste" then
        e.vx = e.dir * (115 + enojo * 15)
        e.timer = e.timer - dt
        -- if rnd() < 0.4 then chispazo(e.x + 8, e.y + e.h, 1, {C.gris, C.blanco}) end   (antes)
        if rnd() < 0.4 then chispazo(e.x + 8, e.y + e.h, 1, NV.K_GB) end   -- (4.0) tabla fija
    elseif e.fase == "aturdido" then
        e.vx = 0
        e.timer = e.timer - dt
        if e.timer <= 0 then e.fase = "camina"; e.timer = 1.6 - enojo * 0.3 end
    end
    e.vy = math.min(FIS.caida * 1.5, e.vy + FIS.grav * dt)
    moverCuerpo(e, dt, evE, true)
    local fuera = e.xMin and e.x < e.xMin
    if fuera then e.x = e.xMin end   -- MaximotOS: el jefe del RETO no se sale de su arena
    -- if e.fase == "embiste" and (evE.pared or e.timer <= 0 or (e.xMin and e.x < e.xMin)) then   -- MaximotOS
    if e.fase == "embiste" and (evE.pared or e.timer <= 0 or fuera) then
        e.fase = "aturdido"; e.timer = 1.4; e.vx = 0
        if evE.pared then temblor = 0.3; sonar(SFX.onda) end
    end
    if e.vy < 0 or not evE.suelo then e.subio = true end
    if e.fase == "salta" and evE.suelo and e.subio then
        -- al caer manda dos ondas por el piso: hay que saltarlas
        e.fase = "aturdido"; e.timer = 1.1 - enojo * 0.2
        temblor = 0.3
        sonar(SFX.onda)
        local vel = 80 + enojo * 18
        for _, d in ipairs({-1, 1}) do
            ents[#ents + 1] = {tipo = "onda", x = e.x + 4 + d * 10, y = e.y + e.h - 6, w = 8, h = 6, vx = d * vel}
        end
        if rayos then   -- MaximotOS: al caer tambien caen piedras del cielo (cerca de ti, no encima)
            local y0 = MUNDOS[nivel.mundo].techo and 3 * T or -8
            for k = -1, 1, 2 do
                ents[#ents + 1] = {tipo = "meteoro", x = j.x + k * (26 + rnd(0, 20)), y = y0 - rnd(0, 20), w = 6, h = 6, vy = 20, pisable = false}
            end
        end
        if e.fases then NV.jefeAterriza(e) end   -- MaximotOS: mas piedras y (en la FASE FINAL) un segundo brinco
    end
end

local function actualizarEnemigo(e, dt)
    if e.congelado then   -- MaximotOS: congelado por una BOLA DE NIEVE: no se mueve (y sirve de piso)
        e.congelado = e.congelado - dt
        if e.congelado > 0 then return end
        e.congelado = nil
    end
    if e.tipo == "meteoro" then   -- MaximotOS: cae y se rompe contra el piso
        e.vy = math.min(140, e.vy + 160 * dt)
        e.y = e.y + e.vy * dt
        if e.y > FILAS * T or (e.y > 3 * T + 1 and hayColision(e.x, e.y, e.w, e.h)) then
            e.muerto = true
            -- chispazo(e.x + 3, e.y + 3, 6, {C.naranja, C.amarillo})   (antes)
            chispazo(e.x + 3, e.y + 3, 6, NV.K_NA)   -- (4.0) tabla fija
        end
        return
    end
    if e.tipo == "gota" or e.tipo == "erizo" then
        e.vx = e.dir * e.vel
        e.vy = math.min(FIS.caida, e.vy + FIS.grav * dt)
        moverCuerpo(e, dt, evE)
        if evE.pared then e.dir = -e.dir end
        if evE.suelo then
            -- en la orilla se da la vuelta (no se tira a los hoyos)
            local frente = (e.dir > 0) and (e.x + e.w + 1) or (e.x - 1)
            local ch = tileEn(math.floor(frente / T) + 1, math.floor((e.y + e.h + 1) / T) + 1)
            if not (esSolido(ch) or ch == "=") then e.dir = -e.dir end
        end
        e.t = (e.t or 0) + dt
    elseif e.tipo == "rana" then
        e.vy = math.min(FIS.caida, e.vy + FIS.grav * dt)
        if e.suelo then
            e.vx = 0
            e.timer = e.timer - dt
            if e.timer <= 0 then
                e.vy = -230
                e.vx = ((j.x < e.x) and -1 or 1) * 40
                -- e.timer = 1.3 + rnd() * 0.7
                e.timer = (1.3 + rnd() * 0.7) / rapidez()   -- MaximotOS: saltan mas seguido
            end
        end
        moverCuerpo(e, dt, evE)
        e.suelo = evE.suelo
    elseif e.tipo == "dron" then
        -- e.t = e.t + dt
        e.t = e.t + dt * (e.rap or 1)   -- MaximotOS: drones mas rapidos
        e.x = e.x0 + math.sin(e.t * 1.3) * 28
        e.y = e.y0 + math.sin(e.t * 2.6) * 3
    elseif e.tipo == "murcielago" then
        e.t = e.t + dt * (e.rap or 1)
        e.x = e.x0 + math.sin(e.t * 1.1) * 34
        e.y = e.y0 + math.sin(e.t * 2.2) * 14
    elseif e.tipo == "fuego" then
        if e.espera > 0 then
            e.espera = e.espera - dt
            e.oculto = true
            if e.espera <= 0 then e.vy = -330; e.oculto = false end
        else
            e.vy = e.vy + FIS.grav * dt
            e.y = e.y + e.vy * dt
            -- if e.vy > 0 and e.y >= e.y0 then e.y = e.y0; e.espera = 1.6; e.oculto = true end
            if e.vy > 0 and e.y >= e.y0 then e.y = e.y0; e.espera = 1.6 / rapidez(); e.oculto = true end
        end
    elseif e.tipo == "item" then
        e.t = e.t + dt
        if e.sale > 0 then
            e.sale = e.sale - dt
            e.y = e.y - 18 * dt
        else
            e.y = e.y0 + math.sin(e.t * 4) * 1.5
        end
    elseif e.tipo == "onda" then
        e.x = e.x + e.vx * dt
        local frente = (e.vx > 0) and (e.x + e.w) or e.x
        if esSolido(tileEn(math.floor(frente / T) + 1, math.floor((e.y + 2) / T) + 1)) then e.muerto = true end
    elseif e.tipo == "jefe" then
        actualizarJefe(e, dt)
    else
        NV.actualizarEnt(e, dt)   -- MaximotOS: enemigos nuevos
    end
    if e.y > FILAS * T + 20 then e.muerto = true end
end

local function tocarEnemigo(e, dt)
    if e.muerto or e.oculto then return end
    if not chocan(j, e) then return end
    if e.tipo == "item" then
        -- if e.clase == "propulsor" then j.poder = "propulsor" else j.escudo = true end
        -- flotante((e.clase == "propulsor") and "DOBLE SALTO!" or "ESCUDO!", e.x - 20, e.y - 8, C.cian)
        local txt
        if e.clase == "propulsor" then j.poder = "propulsor"; txt = "DOBLE SALTO!"
        elseif e.clase == "escudo" then j.escudo = true; txt = "ESCUDO!"
        elseif e.clase == "iman" then j.iman = 15; txt = "IMAN!"
        elseif e.clase == "zapatos" then j.zapatos = 15; txt = "SUPER ZAPATOS!"
        elseif e.clase == "estrella" then j.estrella = 8; txt = "ESTRELLA!"
        elseif e.clase == "paraguas" then j.paraguas = 20; txt = "PARAGUAS: MANTEN A Y PLANEAS"
        elseif e.clase == "traje" then j.trajeFuego = 20; txt = "TRAJE DE FUEGO: LA LAVA NO QUEMA"
        elseif e.clase == "jetpack" then j.jetT = 12; txt = "JETPACK: MANTEN A Y VUELAS"
        elseif e.clase == "llave" then run.llaves = (run.llaves or 0) + 1; txt = "LLAVE! BUSCA EL CANDADO"   -- MaximotOS
        elseif e.clase == "bateria" then txt = NV.tomarBateria()
        elseif e.clase == "reloj" then txt = NV.tomarReloj()
        elseif NV.ARMA[e.clase] then txt = NV.tomarArma(e.clase)   -- MaximotOS: armas y botas
        elseif e.clase == "regalo" then   -- MaximotOS: se guarda para usarla una vez (L o R)
            save.reserva = "estrella"; guardar(); txt = "ESTRELLA GUARDADA! USALA CON L O R"
            e.x = e.x + 40
        end
        e.muerto = true
        sonar(SFX.poder)
        flotante(txt, e.x - 20, e.y - 8, (e.clase == "estrella") and C.amarillo or C.cian)
        return
    end
    if NV.tocarEspecial(e, dt) then return end   -- MaximotOS: bomba, bala y explosion
    -- MaximotOS: el fuego de la lava no lastima con TRAJE DE FUEGO o con el personaje FUEGO
    if e.tipo == "fuego" and (j.lava or (j.trajeFuego or 0) > 0) then return end
    -- MaximotOS: con ESTRELLA tocas a los enemigos y salen volando (al jefe hay que pisarlo igual)
    if (j.estrella or 0) > 0 and e.tipo ~= "jefe" then
        e.muerto = true
        run.pisados = run.pisados + 1
        sonar(SFX.pisar)
        chispazo(e.x + 4, e.y + 3, 10)
        return
    end
    local cae = j.vy > 0 and (j.y + j.h - j.vy * dt) <= e.y + 5
    if e.tipo == "jefe" then
        -- mientras parpadea (recien golpeado) no hace dano: asi el rebote nunca te lastima
        if e.fase == "muere" or e.fase == "intro" or e.inv > 0 then return end
        if cae then
            j.y = e.y - j.h
            j.vy = -320; j.cortado = not entrada.saltar
            j.machucon = false   -- MaximotOS
            do
                e.hp = e.hp - 1
                e.inv = 1.0
                temblor = 0.25
                sonar(SFX.jefe)
                -- chispazo(e.x + 8, e.y, 12, {C.amarillo, C.blanco})   (antes)
                chispazo(e.x + 8, e.y, 12, NV.K_AB)   -- (4.0) tabla fija
                -- if e.hp <= 0 then
                if e.hp <= 0 and e.fases and e.etapa < #e.fases then
                    NV.cambioFase(e)   -- MaximotOS: todavia le quedan fases: se recarga y se pone mas bravo
                elseif e.hp <= 0 then
                    e.fase = "muere"; e.timer = 2.2
                    for _, o in ipairs(ents) do if o.tipo == "onda" then o.muerto = true end end
                    if e.fases then NV.jefeVencido(e) end   -- MaximotOS: bono por vencer la FASE FINAL
                else
                    e.fase = "salta"; e.vy = -300; e.subio = false
                    -- e.vx = (e.x + 8 < W / 2) and 80 or -80
                    e.vx = (e.x + 8 < (e.centro or W / 2)) and 80 or -80   -- MaximotOS: en el RETO siempre se iba a la izquierda
                end
            end
        else
            -- danar()
            if e.fases then NV.golpeJefe(e) else danar() end   -- MaximotOS: en las fases altas pega doble
        end
        return
    end
    -- if e.pisable and cae then
    if (e.pisable or (j.pisaTodo and e.tipo == "erizo")) and cae then   -- MaximotOS: el CONEJO pisa erizos
        e.muerto = true
        run.pisados = run.pisados + 1
        -- rebote: mas alto si mantienes A
        j.vy = entrada.saltar and -300 or -210
        j.cortado = not entrada.saltar
        j.machucon = false   -- MaximotOS
        sonar(SFX.pisar)
        chispazo(e.x + 4, e.y + 3, 8)
        NV.combo(e)   -- (2.0) COMBO de pisotones y PISOTON DE ORO
    else
        danar()
    end
end

-- =====================================================================
-- MaximotOS: NOVEDADES (para que no sea repetitivo)
-- =====================================================================
function NV.crearEnemigo(e, f)
    local x, y, l = e.x, e.y, e.letra
    if l == "n" then        -- TOPO: sale del piso cuando te acercas; pisalo cuando esta afuera
        return {tipo = "topo", x = x + 1, y = y + T - 7, w = 8, h = 7, estado = "abajo", timer = rnd(), oculto = true, pisable = true, rap = f}
    elseif l == "a" then    -- ESTALACTITA: tiembla y cae cuando pasas abajo
        return {tipo = "estalactita", x = x + 2, y = y, w = 6, h = 9, estado = "cuelga", vy = 0, timer = 0, pisable = false}
    elseif l == "p" then    -- PAJARO: vuela y se lanza en picada hacia ti
        return {tipo = "pajaro", x = x, y = y + 2, w = 9, h = 6, x0 = x, y0 = y + 2, t = rnd() * 6, estado = "vuela", espera = 1,
            vx = 0, vy = 0, pisable = true, rap = f}
    elseif l == "u" then    -- TORRETA: dispara bolitas por el piso (saltalas o pisala)
        return {tipo = "torreta", x = x + 1, y = y + T - 8, w = 8, h = 8, timer = 1 + rnd(), mira = -1, pisable = true, rap = f}
    elseif l == "x" then    -- BOMBA: camina; si la pisas se prende y explota (rompe bloques E)
        return {tipo = "bomba", x = x + 1, y = y + T - 8, w = 8, h = 8, vx = 0, vy = 0, dir = -1, vel = 16 * f, pisable = true}
    elseif l == "q" then    -- BOLA QUE GIRA alrededor de un punto
        return {tipo = "orbita", cx = x + 5, cy = y + 5, x = x + 2, y = y + 2, w = 6, h = 6, ang = rnd() * 6.28, pisable = false, rap = f}
    elseif l == "k" or l == "b" or l == "w" then
        local clase = (l == "k") and "llave" or ((l == "b") and "bateria" or "reloj")
        return {tipo = "item", clase = clase, x = x + 1, y = y + 1, w = 8, h = 8, sale = 0, y0 = y + 1, t = rnd() * 6}
    elseif NV.NUEVOS[l] then   -- MaximotOS: enemigos y jefe del mundo 6
        return NV.crearNuevo(e, f)
    elseif NV.LETRA_ITEM[l] then   -- MaximotOS: armas y botas en el mapa
        return {tipo = "item", clase = NV.LETRA_ITEM[l], x = x + 1, y = y + 1, w = 8, h = 8, sale = 0, y0 = y + 1, t = rnd() * 6}
    end
end

function NV.actualizarEnt(e, dt)
    local tp = e.tipo
    if tp == "topo" then
        e.timer = e.timer - dt
        if e.estado == "abajo" then
            e.oculto = true
            if e.timer <= 0 and math.abs(j.x - e.x) < 60 and not chocan(j, e) then e.estado = "sube"; e.timer = 0.45 end
        elseif e.estado == "sube" then
            -- if rnd() < 0.3 then chispazo(e.x + 4, e.y + e.h - 1, 1, {C.marron, C.amarillo}) end   (antes)
            if rnd() < 0.3 then chispazo(e.x + 4, e.y + e.h - 1, 1, NV.K_MA) end   -- (4.0) tabla fija
            if e.timer <= 0 then e.estado = "arriba"; e.oculto = false; e.timer = 1.6 / math.sqrt(e.rap) end
        elseif e.timer <= 0 then
            e.estado = "abajo"; e.oculto = true; e.timer = 1.3
        end
    elseif tp == "estalactita" then
        if e.estado == "cuelga" then
            if math.abs((j.x + 3) - (e.x + 3)) < 24 and j.y > e.y then e.estado = "tiembla"; e.timer = 0.4 end
        elseif e.estado == "tiembla" then
            e.timer = e.timer - dt
            if e.timer <= 0 then e.estado = "cae" end
        else
            e.vy = math.min(260, e.vy + 600 * dt)
            e.y = e.y + e.vy * dt
            if hayColision(e.x, e.y + e.h - 2, e.w, 2) then
                e.muerto = true; sonar(SFX.golpe)
                -- chispazo(e.x + 3, e.y + e.h, 6, {C.gris, C.blanco})   (antes)
                chispazo(e.x + 3, e.y + e.h, 6, NV.K_GB)   -- (4.0) tabla fija
            end
        end
    elseif tp == "pajaro" then
        e.t = e.t + dt * e.rap
        e.espera = math.max(0, e.espera - dt)
        if e.estado == "vuela" then
            e.x = e.x0 + math.sin(e.t * 1.5) * 16
            e.y = e.y0 + math.sin(e.t * 3) * 2
            local alto = (j.y + 4) - e.y
            if e.espera <= 0 and alto > 12 and alto < 110 and math.abs(j.x - e.x) < 64 then
                e.estado = "baja"
                e.vy = math.sqrt(2 * 160 * alto)
                e.vx = math.max(-80, math.min(80, (j.x - e.x) * 160 / e.vy))
            end
        elseif e.estado == "baja" then
            e.vy = e.vy - 160 * dt
            e.x = e.x + e.vx * dt; e.y = e.y + e.vy * dt
            if e.vy < -40 then e.estado = "sube" end
        else   -- regresa a su lugar
            local dx, dy = e.x0 + math.sin(e.t * 1.5) * 16 - e.x, e.y0 - e.y
            local d = math.sqrt(dx * dx + dy * dy)
            if d < 3 then e.estado = "vuela"; e.espera = 1.6
            else e.x = e.x + dx / d * 60 * dt; e.y = e.y + dy / d * 60 * dt end
        end
    elseif tp == "torreta" then
        e.mira = (j.x < e.x) and -1 or 1
        e.timer = e.timer - dt
        if e.timer <= 0 then
            e.timer = 2.6 / math.sqrt(e.rap)
            if math.abs(j.x - e.x) < 140 and math.abs(j.y - e.y) < 60 then
                ents[#ents + 1] = {tipo = "bala", x = e.x + ((e.mira > 0) and 8 or -4), y = e.y + 2, w = 4, h = 4,
                    vx = e.mira * 70, vida = 3, pisable = false}
                sonar(SFX.golpe)
            end
        end
    elseif tp == "bala" then
        e.x = e.x + e.vx * dt
        e.vida = e.vida - dt
        if e.vida <= 0 or hayColision(e.x, e.y, e.w, e.h) then e.muerto = true end
    elseif tp == "bomba" then
        e.vy = math.min(FIS.caida, e.vy + FIS.grav * dt)
        if e.mecha then
            e.vx = 0
            e.mecha = e.mecha - dt
            if e.mecha <= 0 then NV.explotar(e) end
        else
            e.vx = e.dir * e.vel
        end
        moverCuerpo(e, dt, evE)
        if not e.mecha then
            if evE.pared then e.dir = -e.dir end
            if evE.suelo then
                local frente = (e.dir > 0) and (e.x + e.w + 1) or (e.x - 1)
                local ch = tileEn(math.floor(frente / T) + 1, math.floor((e.y + e.h + 1) / T) + 1)
                if not (esSolido(ch) or ch == "=") then e.dir = -e.dir end
            end
        end
    elseif tp == "orbita" then
        e.ang = e.ang + dt * 1.6 * math.sqrt(e.rap)
        e.x = e.cx + math.cos(e.ang) * 22 - 3
        e.y = e.cy + math.sin(e.ang) * 22 - 3
    elseif tp == "explosion" then
        e.vida = e.vida - dt
        if e.vida <= 0 then e.muerto = true end
    elseif tp == "rayo" then   -- MaximotOS: rayo de MEGA VOLTIO: primero avisa (no lastima), luego cae
        if e.aviso > 0 then
            e.aviso = e.aviso - dt
            if e.aviso <= 0 then
                e.inofensivo = false
                sonar(SFX.onda); temblor = math.max(temblor, 0.15)
                chispazo(e.x + 4, e.h - 2, 6, NV.colRayo)
            end
        else
            e.on = e.on - dt
            if e.on <= 0 then e.muerto = true end
        end
    else
        NV.actualizarNuevo(e, dt)   -- MaximotOS: mundo 6 (enemigos, tiros y GLACIO)
    end
end

function NV.explotar(e)
    e.muerto = true
    local cx, cy = e.x + 4, e.y + 4
    sonar(SFX.onda); temblor = 0.3
    chispazo(cx, cy, 24, {C.naranja, C.amarillo, C.rojo, C.blanco})
    flotante("BOOM!", cx - 10, cy - 14, C.naranja)
    ents[#ents + 1] = {tipo = "explosion", x = cx - 20, y = cy - 20, w = 40, h = 40, vida = 0.35, pisable = false, inofensivo = true}
    local c0, r0 = math.floor(cx / T) + 1, math.floor(cy / T) + 1
    for r = r0 - 2, r0 + 2 do
        for c = c0 - 2, c0 + 2 do if tileEn(c, r) == "E" then NV.romper(c, r) end end
    end
    for _, o in ipairs(ents) do
        if o ~= e and not o.muerto and o.pisable and o.tipo ~= "item" and o.tipo ~= "jefe"
            and math.abs(o.x + o.w / 2 - cx) < 22 and math.abs(o.y + o.h / 2 - cy) < 22 then
            o.muerto = true; run.pisados = run.pisados + 1
            chispazo(o.x + 4, o.y + 3, 8)
        end
    end
    if math.abs(j.x + 3 - cx) < 16 and math.abs(j.y + 4 - cy) < 16 then danar() end
end

-- tocar enemigos especiales. Regresa true si ya se encargo.
function NV.tocarEspecial(e, dt)
    if e.inofensivo then return true end
    if NV.tocarNuevo(e, dt) then return true end   -- MaximotOS: congelados, grandote, chispita y GLACIO
    if e.tipo == "bomba" then
        if e.mecha then return true end   -- ya prendida: no lastima, la explosion si
        if (j.estrella or 0) > 0 then return false end
        local cae = j.vy > 0 and (j.y + j.h - j.vy * dt) <= e.y + 5
        if cae then
            e.mecha = 1.6
            j.vy = entrada.saltar and -300 or -210; j.cortado = not entrada.saltar; j.machucon = false
            sonar(SFX.pisar)
            flotante("ALEJATE!", e.x - 12, e.y - 10, C.naranja)
            return true
        end
    elseif e.tipo == "bala" then
        e.muerto = true
        if (j.estrella or 0) > 0 or j.lava or (j.trajeFuego or 0) > 0 then return true end
        danar()
        return true
    end
    return false
end

-- =====================================================================
-- MaximotOS (idea de Maximo): el JEFE FINAL (MEGA VOLTIO) tiene FASES. Cada fase tiene MAS VIDA y es mas peligrosa:
--   FASE 1: salta (ondas + 2 piedras) y embiste                          vida 3
--   FASE 2: mas rapido, 3 piedras y llama AYUDANTES (gotas que se pisan)  vida 5
--   FASE 3: RAYOS del cielo (avisan antes), 2 ayudantes, PEGA DOBLE       vida 7
--   FASE FINAL: PISO ELECTRICO (salta a lo verde), 3 rayos, 4 piedras,
--               brinca dos veces seguidas, 3 ayudantes, PEGA DOBLE        vida 9
-- Todo ataque avisa antes. Entre fases hay una pausa (no lastima ni se le puede pegar).
-- Los rayos y piedras nuevos se reusan (NV.tomar / NV.devolver) para no hacer basura.
-- =====================================================================
NV.FASES_MEGA = {
    {hp = 3, k = 1.0, nombre = "MEGA VOLTIO: FASE 1", banner = "FASE 1", sub = "",
     ciclo = {"salta", "embiste"}, meteoros = 2, minions = 0, rayos = 0, dano = 1},
    {hp = 5, k = 1.1, nombre = "MEGA VOLTIO: FASE 2", banner = "FASE 2", sub = "AHORA LLAMA AYUDANTES!",
     ciclo = {"salta", "embiste", "invoca"}, meteoros = 3, minions = 2, rayos = 0, dano = 1},
    {hp = 7, k = 1.2, nombre = "MEGA VOLTIO: FASE 3", banner = "FASE 3", sub = "CUIDADO CON LOS RAYOS!",
     ciclo = {"salta", "rayos", "embiste", "invoca", "salta", "rayos"}, meteoros = 3, minions = 2, rayos = 2, dano = 2},
    {hp = 9, k = 1.3, nombre = "MEGA VOLTIO: FASE FINAL", banner = "FASE FINAL", sub = "PISO ELECTRICO: BUSCA LO VERDE!",
     ciclo = {"piso", "salta", "rayos", "embiste", "piso", "invoca", "salta", "rayos"}, meteoros = 4, minions = 3, rayos = 3,
     dano = 2, rebote = true},
}
NV.INTRO_FASES = #NV.FASES_MEGA .. " FASES: SALTA SOBRE SU CABEZA"
NV.MAS_FUERTE = "MAS VIDA Y MAS FUERTE!"
NV.BONO_FINAL = 150
NV.VICTORIA = {banner = "GANASTE!", sub = "MEGA VOLTIO FUE DERROTADO!", sub2 = "BONO FINAL: +" .. NV.BONO_FINAL .. " CHISPAS"}
for _, f in ipairs(NV.FASES_MEGA) do f.sub2 = NV.MAS_FUERTE end
NV.CAMBIO_T = 2.4

-- =====================================================================
-- TORRE OMEGA (pedido de Maximo: "ya complete los niveles de reto, anadele un jefe")
-- Se abre al superar los 5 RETOS. Es un nivel largo con los trozos mas dificiles de TODOS los mundos,
-- con viento y meteoros, y al final OMEGA VOLTIO: 5 fases, cada una con todo lo de MEGA VOLTIO y mas.
-- =====================================================================
NV.FASES_OMEGA = {
    {hp = 4, k = 1.1, nombre = "OMEGA VOLTIO: FASE 1", banner = "FASE 1", sub = "SALTA LAS ONDAS Y LOS RAYOS",
     ciclo = {"salta", "rayos", "embiste"}, meteoros = 2, minions = 0, rayos = 2, dano = 1},
    {hp = 6, k = 1.2, nombre = "OMEGA VOLTIO: FASE 2", banner = "FASE 2", sub = "LLAMA AYUDANTES!",
     ciclo = {"salta", "invoca", "embiste", "rayos"}, meteoros = 3, minions = 2, rayos = 2, dano = 1},
    {hp = 8, k = 1.25, nombre = "OMEGA VOLTIO: FASE 3", banner = "FASE 3", sub = "PISO ELECTRICO: BUSCA LO VERDE!",
     ciclo = {"piso", "salta", "rayos", "embiste", "invoca"}, meteoros = 3, minions = 2, rayos = 3, dano = 2},
    {hp = 10, k = 1.3, nombre = "OMEGA VOLTIO: FASE 4", banner = "FASE 4", sub = "BRINCA DOS VECES SEGUIDAS!",
     ciclo = {"salta", "rayos", "piso", "embiste", "invoca", "salta"}, meteoros = 4, minions = 3, rayos = 3, dano = 2, rebote = true},
    {hp = 12, k = 1.4, nombre = "OMEGA VOLTIO: FASE OMEGA", banner = "FASE OMEGA", sub = "TODO JUNTO! TU PUEDES!",
     ciclo = {"piso", "rayos", "salta", "embiste", "piso", "invoca", "rayos", "salta"}, meteoros = 5, minions = 3, rayos = 3,
     dano = 2, rebote = true},
}
for _, f in ipairs(NV.FASES_OMEGA) do f.sub2 = NV.MAS_FUERTE end
NV.INTRO_OMEGA = #NV.FASES_OMEGA .. " FASES: SALTA SOBRE SU CABEZA"
NV.BONO_OMEGA = 500
NV.VICTORIA_OMEGA = {banner = "CAMPEON OMEGA!", sub = "OMEGA VOLTIO FUE DERROTADO!", sub2 = "BONO: +" .. NV.BONO_OMEGA .. " CHISPAS"}
NV.PISO_AVISO, NV.PISO_ON, NV.PISO_N = 1.5, 0.9, 6
NV.colChispa = {C.cian, C.blanco, C.amarillo}
NV.colRayo = {C.cian, C.blanco}
NV.colPiso = {C.cian, C.blanco, C.amarillo}
-- NV.TINTE = {{1, 1, 1}, {1, 0.8, 0.5}, {1, 0.66, 0.5}, {1, 0.6, 0.86}}   (antes: 4 fases)
NV.TINTE = {{1, 1, 1}, {1, 0.8, 0.5}, {1, 0.66, 0.5}, {1, 0.6, 0.86}, {0.75, 0.6, 1}}   -- la 5a es la FASE OMEGA (morado)
NV.bannerT, NV.flashT = 0, 0

-- que tan peligrosa es una fase (para la prueba: cada fase debe ser mas que la anterior)
function NV.peligroFase(f)
    local tipos = 0
    for k, atk in ipairs(f.ciclo) do
        local nuevo = true
        for q = 1, k - 1 do if f.ciclo[q] == atk then nuevo = false end end
        if nuevo then tipos = tipos + 1 end
    end
    return f.k * 10 + f.meteoros + f.minions + f.rayos + f.dano * 2 + tipos * 3 + (f.rebote and 3 or 0)
end

-- reusar tablas (rayos, piedras): nada de basura en cada ataque
NV.pool = {}
function NV.tomar(tipo)
    local p = NV.pool[tipo]
    local t
    if p and #p > 0 then
        t = p[#p]; p[#p] = nil
        for k in pairs(t) do t[k] = nil end
    else
        t = {}
    end
    t.tipo, t.pool = tipo, tipo
    return t
end
function NV.devolver(e)
    local p = NV.pool[e.pool]
    if not p then p = {}; NV.pool[e.pool] = p end
    if #p < 16 then p[#p + 1] = e end
end

-- function NV.prepararFases(e)   (antes: siempre las fases de MEGA VOLTIO)
function NV.prepararFases(e, lista)
    lista = lista or NV.FASES_MEGA
    local f = lista[1]
    e.fases, e.etapa = lista, 1
    e.hp, e.hpMax, e.k = f.hp, f.hp, f.k
    e.pisoY = e.y + e.h
    -- la arena: de pared a pared, en la fila justo arriba del piso
    local r = math.floor(e.pisoY / T)
    local c0 = math.floor((e.x + 8) / T) + 1
    local c = c0
    while c > 1 and not esSolido(tileEn(c - 1, r)) do c = c - 1 end
    e.ax1 = (c - 1) * T
    c = c0
    while c < nivel.ancho and not esSolido(tileEn(c + 1, r)) do c = c + 1 end
    e.ax2 = c * T
    if e.xMin then e.ax1 = math.max(e.ax1, e.xMin) end   -- MaximotOS: en la arena del RETO la izquierda esta abierta
    e.pisoT, e.pisoOn, e.safe1, e.safe2 = 0, 0, 1, 1
    e.peligros, e.chispaT, e.reboto = 0, 0, false
end

function NV.segmentoPiso(e, px)
    local s = math.floor((px - e.ax1) / ((e.ax2 - e.ax1) / NV.PISO_N)) + 1
    return math.max(1, math.min(NV.PISO_N, s))
end

-- cada cuadro (antes de la maquina de estados del jefe)
function NV.jefeFases(e, dt)
    if e.fase == "cambio" then
        e.vx = 0
        e.inv = 0.5   -- no lastima y no se le puede pegar
        e.timer = e.timer - dt
        if rnd() < 0.5 then chispazo(e.x + rnd(0, 16), e.y + rnd(0, 16), 1, NV.colChispa) end
        if e.timer <= 0 then NV.siguienteFase(e) end
    end
    -- piso electrico: primero avisa (amarillo), luego da toques (menos en lo verde)
    if e.pisoT > 0 then
        e.pisoT = e.pisoT - dt
        if e.pisoT <= 0 then
            e.pisoOn = NV.PISO_ON
            sonar(SFX.onda); temblor = math.max(temblor, 0.2)
        end
    elseif e.pisoOn > 0 then
        e.pisoOn = e.pisoOn - dt
        local s = NV.segmentoPiso(e, j.x + j.w / 2)
        if j.suelo and not j.muerto and j.y + j.h >= e.pisoY - 0.5 and s ~= e.safe1 and s ~= e.safe2 then danar() end
        if rnd() < 0.5 then
            local sx = e.ax1 + rnd() * (e.ax2 - e.ax1)
            local ss = NV.segmentoPiso(e, sx)
            if ss ~= e.safe1 and ss ~= e.safe2 then chispazo(sx, e.pisoY - 1, 1, NV.colPiso) end
        end
    end
    -- chispas que le salen en las fases altas
    if e.etapa >= 3 and e.fase ~= "muere" then
        e.chispaT = e.chispaT - dt
        if e.chispaT <= 0 then
            e.chispaT = (e.etapa >= 4) and 0.09 or 0.2
            chispazo(e.x + rnd(1, 15), e.y + rnd(0, 12), 1, NV.colChispa)
        end
    end
end

-- elige el ataque de la fase. "salta"/"embiste" los hace el codigo de antes; los especiales se lanzan aqui (regresa nil)
function NV.jefeAtaque(e)
    local f = e.fases[e.etapa]
    local atk = f.ciclo[(e.ataques - 1) % #f.ciclo + 1]
    if atk == "invoca" then
        if NV.contarAyudantes() >= f.minions then return "salta" end
        NV.lanzar(e, 0.8)
        NV.invocar(e, f)
    elseif atk == "rayos" then
        NV.lanzar(e, 0.9)
        NV.rayos(e, f)
    elseif atk == "piso" then
        if e.pisoT > 0 or e.pisoOn > 0 then return "salta" end
        NV.lanzar(e, NV.PISO_AVISO + NV.PISO_ON)
        NV.piso(e)
    else
        return atk
    end
    return nil
end

function NV.lanzar(e, t)
    e.fase, e.timer, e.vx = "lanza", t, 0
    flotante("!", e.x + 7, e.y - 10, C.amarillo)
    sonar(SFX.jefe)
end

function NV.contarAyudantes()
    local n = 0
    for _, o in ipairs(ents) do if o.ayudante and not o.muerto then n = n + 1 end end
    return n
end

NV.argAyudante = {letra = "g", x = 0, y = 0}
function NV.invocar(e, f)
    for d = -1, 1, 2 do
        if NV.contarAyudantes() < f.minions then
            NV.argAyudante.x = math.max(e.ax1 + 2, math.min(e.ax2 - 12, e.x + 4 + d * 8))
            NV.argAyudante.y = e.pisoY - T
            local m = crearEnemigo(NV.argAyudante)
            m.ayudante = true
            m.vy, m.dir = -170, d
            if e.etapa >= 3 then m.vel = m.vel * 1.3 end
            ents[#ents + 1] = m
            e.peligros = e.peligros + 1
            chispazo(m.x + 4, m.y + 3, 6, NV.colChispa)
        end
    end
end

function NV.rayos(e, f)
    local px = j.x + j.w / 2
    local lado = (rnd() < 0.5) and -1 or 1
    for k = 1, f.rayos do
        -- el primero cae donde estas; los otros a los lados y despues (asi siempre hay a donde moverse)
        local cx = px
        if k == 2 then cx = px + lado * 44 elseif k == 3 then cx = px - lado * 44 end
        cx = math.max(e.ax1 + 6, math.min(e.ax2 - 6, cx))
        local r = NV.tomar("rayo")
        r.x, r.y, r.w, r.h = cx - 4, 0, 8, e.pisoY
        r.aviso = ((e.etapa >= 4) and 0.85 or 1.0) + (k - 1) * 0.25
        r.on, r.inofensivo, r.pisable = 0.3, true, false
        ents[#ents + 1] = r
        e.peligros = e.peligros + 1
    end
end

function NV.piso(e)
    local pj = NV.segmentoPiso(e, j.x + j.w / 2)
    local sj = NV.segmentoPiso(e, e.x + e.w / 2)   -- donde esta el jefe (ahi no sirve un lugar seguro)
    -- un lugar seguro siempre queda junto a ti; el otro lejos (y nunca abajo del jefe)
    local s1 = math.max(1, math.min(NV.PISO_N, pj + rnd(-1, 1)))
    if s1 == sj then s1 = (pj ~= sj) and pj or ((sj > 1) and sj - 1 or sj + 1) end
    local s2 = rnd(1, NV.PISO_N)
    for _ = 1, 10 do
        if math.abs(s2 - s1) >= 2 and s2 ~= sj then break end
        s2 = rnd(1, NV.PISO_N)
    end
    if math.abs(s2 - s1) < 2 or s2 == sj then
        s2 = (s1 <= 3) and NV.PISO_N or 1
        if s2 == sj then s2 = (s1 <= 3) and NV.PISO_N - 1 or 2 end
    end
    e.safe1, e.safe2 = s1, s2
    e.pisoT, e.pisoOn = NV.PISO_AVISO, 0
    e.peligros = e.peligros + 3
    flotante("SALTA A LO VERDE!", math.max(2, math.min(W - 70, e.x - 26)), e.y - 20, C.verde)
end

function NV.jefeAterriza(e)
    local f = e.fases[e.etapa]
    e.peligros = e.peligros + 2 + f.meteoros
    for k = 3, f.meteoros do   -- las 2 primeras piedras ya las tira el codigo de antes
        local m = NV.tomar("meteoro")
        local lado = (k % 2 == 0) and -1 or 1
        m.x = math.max(e.ax1 + 2, math.min(e.ax2 - 8, j.x + lado * (52 + rnd(0, 24))))
        m.y, m.w, m.h, m.vy, m.pisable = -8 - rnd(0, 30), 6, 6, 20, false
        ents[#ents + 1] = m
    end
    if f.rebote and not e.reboto then   -- FASE FINAL: brinca otra vez enseguida (otras dos ondas)
        e.reboto = true
        local vmax = 95 * e.k
        e.fase, e.vy, e.subio = "salta", -280, false
        e.vx = math.max(-vmax, math.min(vmax, (j.x - e.x) * 0.9))
    else
        e.reboto = false
    end
end

-- se quitan ondas, piedras, rayos y ayudantes (al cambiar de fase, al vencerlo y al reaparecer)
function NV.limpiarPeligros(e, ayudantesToo)
    for _, o in ipairs(ents) do
        if o.tipo == "onda" or o.tipo == "meteoro" or o.tipo == "rayo" or (ayudantesToo and o.ayudante) then o.muerto = true end
    end
    if e then e.pisoT, e.pisoOn = 0, 0 end
end

function NV.cambioFase(e)
    local f = e.fases[e.etapa + 1]
    e.fase, e.timer, e.inv, e.vx = "cambio", NV.CAMBIO_T, 0.5, 0
    e.hp, e.hpMax = 0, f.hp   -- la barra se va llenando con la vida nueva
    NV.limpiarPeligros(e, true)
    temblor = 0.5; NV.flashT = 0.3
    NV.banner, NV.bannerT = f, NV.CAMBIO_T + 0.3
    sonar(SFX.poder)
    chispazo(e.x + 8, e.y + 8, 30, NV.colChispa)
end

function NV.siguienteFase(e)
    e.etapa = e.etapa + 1
    local f = e.fases[e.etapa]
    e.hp, e.hpMax, e.k = f.hp, f.hp, f.k
    e.fase, e.timer, e.ataques, e.inv, e.reboto = "camina", 0.8, 0, 0.6, false
    sonar(SFX.jefe); temblor = 0.3
end

function NV.jefeVencido(e)
    NV.limpiarPeligros(e, true)
    -- run.chispas = run.chispas + NV.BONO_FINAL   (antes: siempre el bono de MEGA VOLTIO)
    local omega = nivel.def.omega
    local bono = omega and NV.BONO_OMEGA or NV.BONO_FINAL
    run.chispas = run.chispas + bono
    local s = "BONO FINAL +" .. bono
    flotante(s, math.max(2, math.min(W - textoAncho(s, 1) - 2, e.x - 20)), e.y - 16, C.amarillo)
    NV.banner, NV.bannerT, NV.flashT = omega and NV.VICTORIA_OMEGA or NV.VICTORIA, 3, 0.3
end

-- el jefe te toca: en las fases altas pega DOBLE (te quita escudo y doble salto de un golpe)
function NV.golpeJefe(e)
    local f = e.fases[e.etapa]
    if f.dano >= 2 and j.escudo and j.poder and j.inv <= 0 and not j.muerto and (j.estrella or 0) <= 0 then
        j.poder = nil
        flotante("GOLPE DOBLE!", math.max(2, math.min(W - 50, j.x - 22)), j.y - 12, C.rojo)
    end
    danar()
end

-- cuadritos de fases abajo de la barra de vida: gris = ya pasaste, amarillo = esta, rojo = falta
function NV.dibujarPips(e)
    local g = love.graphics
    local n = #e.fases
    local x0 = 100 - n * 6
    color(C.negro, 0.7); g.rectangle("fill", x0 - 2, 28, n * 12 + 2, 5)
    for p = 1, n do
        local x = x0 + (p - 1) * 12
        local col, a = C.rojo, 0.55
        if p < e.etapa then col, a = C.oscuro, 1
        elseif p == e.etapa then col, a = C.amarillo, 1 end
        if e.fase == "cambio" and p == e.etapa + 1 then col, a = C.amarillo, (math.floor(tiempo * 8) % 2 == 0) and 1 or 0.3 end
        color(col, a); g.rectangle("fill", x, 29, 10, 3)
    end
end

-- letrero grande al cambiar de fase y al ganar (y un destello blanco)
function NV.dibujarBanner()
    local g = love.graphics
    if NV.flashT > 0 then g.setColor(1, 1, 1, math.min(1, NV.flashT / 0.3) * 0.7); g.rectangle("fill", 0, 0, W, H) end
    local b = NV.banner
    if NV.bannerT <= 0 or not b then return end
    local a = math.min(1, NV.bannerT * 2)
    color(C.negro, 0.65 * a); g.rectangle("fill", 0, 62, W, 50)
    textoArcoiris(b.banner, 67, 3, true)
    if b.sub ~= "" then textoCentro(b.sub, 89, 1, C.blanco, a) end
    textoCentro(b.sub2, 100, 1, C.amarillo, a)
    g.setColor(1, 1, 1, 1)
end

function NV.alReaparecerJefe()
    for _, o in ipairs(ents) do
        if o.tipo == "jefe" and o.fases then NV.limpiarPeligros(o, false) end
    end
end

function NV.romper(c, r)
    if not (nivel.mapa[r] and nivel.mapa[r][c] == "E") then return end
    nivel.mapa[r][c] = "."
    NV.tc(c, r)   -- MaximotOS: se rehace ese pedacito de los bloques
    local M = MUNDOS[nivel.mundo]
    chispazo((c - 1) * T + 5, (r - 1) * T + 5, 6, {M.ladrillo, M.ladrilloOsc, C.blanco})
    sonar(SFX.golpe)
    temblor = math.max(temblor, 0.06)
end

function NV.machucon()
    if j.muerto or j.suelo or j.machucon or j.sobre then return end
    j.machucon = true; j.vx = 0
    sonar(SFX.golpe)
end

function NV.boton(c, r)
    local z = nivel.vertical and nivel.zona[r] or nivel.zona[c]
    local m = nivel.mapa
    local cambia = NV.CAMBIA
    for rr = 1, FILAS do
        for cc = 1, nivel.ancho do
            local zz = nivel.vertical and nivel.zona[rr] or nivel.zona[cc]
            if zz == z then
                local n = cambia[m[rr][cc]]
                if n then m[rr][cc] = n end
            end
        end
    end
    nivel.botonOn = nivel.botonOn or {}
    local k = r * 1000 + c
    nivel.botonOn[k] = not nivel.botonOn[k]
    NV.lote.niv = nil   -- MaximotOS: cambiaron muchos bloques: se rehace todo el SpriteBatch
    sonar(SFX.antena); temblor = 0.1
    flotante("CLIC!", (c - 1) * T - 4, (r - 1) * T - 12, nivel.botonOn[k] and C.azul or C.rojo)
    -- si quedo dentro de un bloque que se prendio, sube
    for _ = 1, 30 do
        if hayColision(j.x, j.y, j.w, j.h) then j.y = j.y - 1 else break end
    end
end
NV.CAMBIA = {L = "l", l = "L", J = "j", j = "J"}

function NV.abrir(c, r)
    local m = nivel.mapa
    local pila = {{c, r}}
    while #pila > 0 do
        local p = table.remove(pila)
        local cc, rr = p[1], p[2]
        if m[rr] and m[rr][cc] == "O" then
            m[rr][cc] = "."
            NV.tc(cc, rr)
            -- chispazo((cc - 1) * T + 5, (rr - 1) * T + 5, 5, {C.amarillo, C.blanco})   (antes)
            chispazo((cc - 1) * T + 5, (rr - 1) * T + 5, 5, NV.K_AB)   -- (4.0) tabla fija
            pila[#pila + 1] = {cc + 1, rr}; pila[#pila + 1] = {cc - 1, rr}
            pila[#pila + 1] = {cc, rr + 1}; pila[#pila + 1] = {cc, rr - 1}
        end
    end
    sonar(SFX.poder)
    flotante("ABIERTO!", (c - 1) * T - 12, (r - 1) * T - 8, C.amarillo)
end

function NV.pisarFragil(c, r)
    if tileEn(c, r) ~= "D" or nivel.frag[r * 1000 + c] then return end
    local c1, c2 = c, c
    while tileEn(c1 - 1, r) == "D" do c1 = c1 - 1 end
    while tileEn(c2 + 1, r) == "D" do c2 = c2 + 1 end
    for cc = c1, c2 do
        if not nivel.frag[r * 1000 + cc] then nivel.frag[r * 1000 + cc] = {c = cc, r = r, t = 0.55, caido = false}; NV.tc(cc, r) end
    end
end

function NV.tomarBateria()
    run.baterias = (run.baterias or 0) + 1
    if nivel.def.meta == "juntar" then
        local tot = nivel.totalBat or 0
        if run.baterias >= tot then sonar(SFX.nivel); return "TODAS! EL PORTAL SE ABRIO" end
        return "BATERIA " .. run.baterias .. "/" .. tot
    end
    run.chispas = run.chispas + 5
    return "BATERIA +5"
end

function NV.tomarReloj()
    if nivel.def.meta == "tiempo" then run.reloj = (run.reloj or 0) + 10; return "+10 SEGUNDOS" end
    run.chispas = run.chispas + 3
    return "+3"
end

function NV.portalCerrado()
    return nivel.def.meta == "juntar" and (run.baterias or 0) < (nivel.totalBat or 0)
end

function NV.iniciar()
    local def = nivel.def
    run.baterias, run.llaves, run.recogidas = 0, 0, 0
    run.totalChispas = nivel.totalChispas
    run.consejoT = def.consejo and 5 or 0
    run.reloj = def.tiempo
    run.estrellas, run.nuevas, run.desbloqueo = nil, 0, nil
    nivel.muroX, nivel.muroEspera, nivel.muroVel = nivel.inicio.x - 150, 2.5, def.muroVel or 46
    nivel.autoCam, nivel.autoEspera = 0, 2
    nivel.lavaY, nivel.lavaEspera = FILAS * T + 30, 3
    NV.camY = nivel.vertical and math.max(0, math.min(FILAS * T - H, j.y - 120)) or 0
    NV.avisoT = 0
    NV.bannerT, NV.flashT, NV.banner = 0, 0, nil   -- MaximotOS: letrero de FASE del jefe final
end

-- MaximotOS: se estira al saltar, se aplasta al caer, sale polvito (solo se dibuja; no cambia la fisica)
function NV.jugo(dt, ev, sueloAntes, vyAntes)
    j.flash = math.max(0, (j.flash or 0) - dt)
    j.sqx, j.sqy = j.sqx or 1, j.sqy or 1
    if ev.salto then
        j.sqx, j.sqy = 0.75, 1.3
        if ev.salto == "normal" then NV.polvo(j.x + j.w / 2, j.y + j.h, 4) end
    elseif j.suelo and not sueloAntes and vyAntes > 120 then
        local f = math.min(1, vyAntes / 320)
        j.sqx, j.sqy = 1 + 0.35 * f, 1 - 0.3 * f
        NV.polvo(j.x + j.w / 2, j.y + j.h, (vyAntes > 250) and 6 or 3)
    elseif j.suelo and math.abs(j.vx) > 60 and (entrada.izq and j.vx > 0 or entrada.der and j.vx < 0) and rnd() < 0.4 then
        NV.polvo(j.x + j.w / 2, j.y + j.h, 1, (j.vx > 0) and -1 or 1)   -- frenando
    end
    local k = math.min(1, dt * 14)
    j.sqx = j.sqx + (1 - j.sqx) * k
    j.sqy = j.sqy + (1 - j.sqy) * k
    NV.actualizarEfectos(dt)
    if NV.bannerT > 0 then NV.bannerT = NV.bannerT - dt end   -- MaximotOS: letrero de FASE y destello
    if NV.flashT > 0 then NV.flashT = NV.flashT - dt end
end

function NV.alReaparecer()
    j.machucon, j.sobre, j.tpBloq, j.enBoton = false, nil, nil, false
    j.sqx, j.sqy, j.flash = 1, 1, 0
    local def = nivel.def
    if def.meta == "tiempo" and (run.reloj or 0) < 35 then run.reloj = 35 end
    if def.meta == "escapa" then nivel.muroX = nivel.respawn.x - 130; nivel.muroEspera = 1.5 end
    if def.meta == "auto" then
        nivel.autoCam = math.max(0, math.min(nivel.ancho * T - W, nivel.respawn.x - 40)); nivel.autoEspera = 1.5
        cam = nivel.autoCam
    end
    if def.lavaSube then nivel.lavaY = nivel.respawn.y + 9 + 80; nivel.lavaEspera = 1.5 end
    if def.fases then NV.alReaparecerJefe() end   -- MaximotOS: al reaparecer se apagan el piso electrico y los rayos
end

-- antes de mover a MAXI: se mueven las plataformas y lo llevan
function NV.antesJugador(dt)
    for _, p in ipairs(nivel.plats) do
        p.t = p.t + dt
        local ox, oy = p.x, p.y
        if p.tipo == "M" then p.x = p.x0 + math.sin(p.t * 1.3) * 35
        else p.y = p.y0 + math.sin(p.t * 1.1) * 35 end
        p.dx, p.dy = p.x - ox, p.y - oy
    end
    local p = j.sobre
    if p then
        if p.dx ~= 0 and not hayColision(j.x + p.dx, j.y, j.w, j.h) then j.x = j.x + p.dx end
        if p.dy ~= 0 and not hayColision(j.x, j.y + p.dy, j.w, j.h) then j.y = j.y + p.dy end
    end
    NV.vxAntes = j.vx
    NV.fondoAntes = j.y + j.h
end

-- despues de mover a MAXI: plataformas, machucon, cintas, botones, llaves, teletransportes y metas
-- MaximotOS: si MAXI quedo metido en un bloque (bloque que aparece, ascensor, boton) lo saca al hueco mas cercano
NV.SALIDAS = {}
for d = 1, 12 do
    NV.SALIDAS[#NV.SALIDAS + 1] = {0, -d}
    if d <= 6 then NV.SALIDAS[#NV.SALIDAS + 1] = {-d, 0}; NV.SALIDAS[#NV.SALIDAS + 1] = {d, 0} end
    NV.SALIDAS[#NV.SALIDAS + 1] = {0, d}
end
function NV.desatorar(p)
    if not hayColision(p.x, p.y, p.w, p.h) then return end
    for _, s in ipairs(NV.SALIDAS) do
        if not hayColision(p.x + s[1], p.y + s[2], p.w, p.h) then
            p.x, p.y = p.x + s[1], p.y + s[2]
            if s[2] < 0 and p.vy > 0 then p.vy = 0 end
            return
        end
    end
end

function NV.despuesJugador(dt, ev)
    NV.desatorar(j)
    -- aterrizar en una plataforma que se mueve
    j.sobre = nil
    if j.vy >= 0 then
        local fondo = j.y + j.h
        for _, p in ipairs(nivel.plats) do
            if j.x + j.w > p.x and j.x < p.x + p.w and NV.fondoAntes <= p.y + 2 and fondo >= p.y then
                j.y = p.y - j.h; j.vy = 0; j.suelo = true; j.sobre = p; j.resorteo = false
                ev.peligro = tocaPeligro(j); ev.cayo = false
                break
            end
        end
    end
    -- MACHUCON
    if j.machucon then
        -- if rnd() < 0.6 then chispazo(j.x + 3, j.y, 1, {C.blanco}) end   (antes)
        if rnd() < 0.6 then chispazo(j.x + 3, j.y, 1, NV.COL_BLANCO) end   -- (3.0) tabla fija
        if ev.resorte or j.sobre then
            j.machucon = false
        elseif ev.suelo then
            local r = math.floor((j.y + j.h + 1) / T) + 1
            local c1, c2 = math.floor((j.x - 3) / T) + 1, math.floor((j.x + j.w + 2) / T) + 1
            local rompio = false
            for c = c1, c2 do if tileEn(c, r) == "E" then NV.romper(c, r); rompio = true end end
            if rompio then
                j.suelo = false; j.vy = 200
            else
                j.machucon = false; temblor = 0.15; sonar(SFX.golpe)
                -- chispazo(j.x + 3, j.y + j.h, 8, {C.blanco, C.gris})   (antes)
                chispazo(j.x + 3, j.y + j.h, 8, NV.K_BG)   -- (4.0) tabla fija
                for _, e in ipairs(ents) do   -- el golpe tumba a los enemigos de al lado
                    if e.pisable and not e.muerto and not e.oculto and e.tipo ~= "item" and e.tipo ~= "jefe" and e.tipo ~= "bomba"
                        and math.abs(e.x + e.w / 2 - j.x - 3) < 20 and math.abs(e.y + e.h - j.y - j.h) < 4 then
                        e.muerto = true; run.pisados = run.pisados + 1; chispazo(e.x + 4, e.y + 3, 8)
                    end
                end
            end
        end
    end
    -- correr y chocar contra bloques rompibles
    local vxa = NV.vxAntes or 0
    if ev.pared then
        local d = (vxa > 0) and 1 or -1
        local c = (d > 0) and (math.floor((j.x + j.w + 1) / T) + 1) or (math.floor((j.x - 1) / T) + 1)
        local r1, r2 = math.floor(j.y / T), math.floor((j.y + j.h - 0.01) / T) + 1
        if math.abs(vxa) >= 88 then
            local rompio = false
            for cc = c, c + d, d do
                for r = r1, r2 do if tileEn(cc, r) == "E" then NV.romper(cc, r); rompio = true end end
            end
            if rompio then j.vx = vxa * 0.7; temblor = 0.12 end
        elseif tileEn(c, r2) == "E" and not NV.avisoE then
            NV.avisoE = true
            flotante("CORRE CON B Y CHOCA!", j.x - 36, j.y - 14, C.amarillo)
        end
    end
    local enPiso = j.suelo and not j.sobre
    local rp = math.floor((j.y + j.h + 1) / T) + 1
    local cc = math.floor((j.x + 3) / T) + 1
    local bajo = enPiso and tileEn(cc, rp) or "."
    -- cintas
    if bajo == ">" or bajo == "<" then
        local dx = ((bajo == ">") and 45 or -45) * dt
        if not hayColision(j.x + dx, j.y, j.w, j.h) then j.x = j.x + dx end
    end
    -- plataformas que se caen
    if enPiso then
        NV.pisarFragil(math.floor(j.x / T) + 1, rp)
        NV.pisarFragil(math.floor((j.x + j.w - 0.01) / T) + 1, rp)
    end
    for k, b in pairs(nivel.frag) do
        b.t = b.t - dt
        if not b.caido then
            if rnd() < 0.12 then chispazo((b.c - 1) * T + rnd(0, 9), (b.r - 1) * T + 3, 1, {C.marron, C.gris}) end
            if b.t <= 0 then
                b.caido = true; b.t = 3; nivel.mapa[b.r][b.c] = "."; NV.tc(b.c, b.r)
                nivel.piezas[#nivel.piezas + 1] = {x = (b.c - 1) * T, y = (b.r - 1) * T, vy = 0, vida = 1}
            end
        elseif b.t <= 0 then
            if j.x + j.w > (b.c - 1) * T and j.x < b.c * T and j.y + j.h > (b.r - 1) * T and j.y < b.r * T then b.t = 0.5
            else nivel.mapa[b.r][b.c] = "D"; nivel.frag[k] = nil; NV.tc(b.c, b.r) end
        end
    end
    for i = #nivel.piezas, 1, -1 do
        local p = nivel.piezas[i]
        p.vy = p.vy + 500 * dt; p.y = p.y + p.vy * dt; p.vida = p.vida - dt
        if p.vida <= 0 then table.remove(nivel.piezas, i) end
    end
    -- botones
    if bajo == "I" then
        if not j.enBoton then j.enBoton = true; NV.boton(cc, rp) end
    else
        j.enBoton = false
    end
    -- llaves y candados
    NV.avisoT = math.max(0, (NV.avisoT or 0) - dt)
    do
        local c1, c2 = math.floor((j.x - 2) / T) + 1, math.floor((j.x + j.w + 1) / T) + 1
        local r1, r2 = math.floor((j.y - 1) / T) + 1, math.floor((j.y + j.h - 1) / T) + 1
        for r = r1, r2 do
            for c = c1, c2 do
                if tileEn(c, r) == "O" then
                    if (run.llaves or 0) > 0 then
                        run.llaves = run.llaves - 1; NV.abrir(c, r)
                    elseif NV.avisoT <= 0 then
                        NV.avisoT = 2.5
                        flotante("NECESITAS UNA LLAVE", j.x - 36, j.y - 14, C.amarillo)
                    end
                end
            end
        end
    end
    -- teletransportes
    if #nivel.pads > 0 then
        local pc, pr = math.floor((j.x + 3) / T) + 1, math.floor((j.y + j.h - 1) / T) + 1
        local pad
        if tileEn(pc, pr) == "t" then
            for _, p in ipairs(nivel.pads) do if p.c == pc and p.r == pr then pad = p end end
        end
        if pad then
            if j.tpBloq ~= pad and pad.otro then
                local o = pad.otro
                -- chispazo(j.x + 3, j.y + 4, 12, {C.cian, C.blanco, C.morado})   (antes)
                chispazo(j.x + 3, j.y + 4, 12, NV.K_CBM)   -- (4.0) tabla fija
                j.x, j.y = (o.c - 1) * T + 2, o.r * T - j.h
                j.vx, j.vy = 0, 0
                j.tpBloq = o
                sonar(SFX.doble)
                -- chispazo(j.x + 3, j.y + 4, 12, {C.cian, C.blanco, C.morado})   (antes)
                chispazo(j.x + 3, j.y + 4, 12, NV.K_CBM)   -- (4.0) tabla fija
            end
        else
            j.tpBloq = nil
        end
    end
    NV.paradoEnHielo(ev)   -- MaximotOS: los enemigos congelados sirven de piso
    NV.metas(dt)
end

-- metas del nivel: reloj, lo que te persigue, la pantalla que avanza y la lava que sube
function NV.metas(dt)
    local def = nivel.def
    local meta = def.meta
    run.consejoT = math.max(0, (run.consejoT or 0) - dt)
    if meta == "tiempo" and run.reloj then
        local antes = run.reloj
        run.reloj = run.reloj - dt
        if run.reloj < 10 and math.floor(antes) ~= math.floor(run.reloj) then sonar(SFX.menu) end
        if run.reloj <= 0 then
            run.reloj = 0
            flotante("SE ACABO EL TIEMPO!", j.x - 36, j.y - 14, C.rojo)
            morir()
        end
    elseif meta == "escapa" then
        if nivel.muroEspera > 0 then
            nivel.muroEspera = nivel.muroEspera - dt
        else
            nivel.muroX = math.max(nivel.muroX + nivel.muroVel * dt, j.x - 190)
            if rnd() < 0.3 then temblor = math.max(temblor, 0.05) end
        end
        if j.x < nivel.muroX + 3 then morir() end
    elseif meta == "auto" then
        if nivel.autoEspera > 0 then
            nivel.autoEspera = nivel.autoEspera - dt
        else
            nivel.autoCam = math.min(nivel.ancho * T - W, nivel.autoCam + 34 * dt)
        end
        if j.x < nivel.autoCam + 1 then
            j.x = nivel.autoCam + 1
            if hayColision(j.x, j.y, j.w, j.h) then
                flotante("APLASTADO!", j.x, j.y - 14, C.rojo)
                morir()
            end
        end
        if j.x > nivel.autoCam + W - j.w - 1 then j.x = nivel.autoCam + W - j.w - 1 end
    end
    if def.lavaSube then
        if nivel.lavaEspera > 0 then
            nivel.lavaEspera = nivel.lavaEspera - dt
        else
            nivel.lavaY = math.min(nivel.lavaY - 10 * dt, j.y + j.h + 150)
        end
        if j.y + j.h > nivel.lavaY + 2 and not j.muerto then
            if j.lava or (j.trajeFuego or 0) > 0 then
                j.vy = -330; j.cortado = true; sonar(SFX.resorte)
                -- chispazo(j.x + 3, j.y + j.h, 6, {C.naranja, C.amarillo})   (antes)
                chispazo(j.x + 3, j.y + j.h, 6, NV.K_NA)   -- (4.0) tabla fija
            else
                morir()
            end
        end
    end
    -- portal cerrado (faltan baterias)
    if nivel.portal and NV.portalCerrado() and chocan(j, nivel.portal) and NV.avisoT <= 0 then
        NV.avisoT = 2.5
        local falta = (nivel.totalBat or 0) - (run.baterias or 0)
        flotante("FALTAN " .. falta .. " BATERIAS", j.x - 36, j.y - 14, C.amarillo)
    end
end

-- camara: vertical (sube y baja) y la que avanza sola. Regresa true si ya movio la camara de lado.
function NV.camara(dt)
    if nivel.vertical then
        local meta = j.y + 4 - H * 0.55
        NV.camY = (NV.camY or 0) + (meta - (NV.camY or 0)) * math.min(1, dt * 5)
        NV.camY = math.max(0, math.min(FILAS * T - H, NV.camY))
    else
        NV.camY = 0
    end
    if nivel.def.meta == "auto" then cam = nivel.autoCam; return true end
    return false
end

-- ------------------------------------------------------------------ estrellas
function NV.tiempoMeta(i)
    local d = NIVELES[i]
    if d.metaT then return d.metaT end
    if d.jefe then return d.hp and 90 or 70 end
    local n = 0
    for _, nombre in ipairs(d.trozos) do
        local tz = TROZOS[nombre]
        n = n + (d.vertical and #tz or #tz[1])
    end
    if d.vertical then return math.floor(n * T / 20 + 15) end
    return math.floor(n * T / 40 + 12)
end

function NV.mision(i, k)
    local d = NIVELES[i]
    if k == 2 then return d.mision2 or {"tiempo", NV.tiempoMeta(i)} end
    return d.mision or {"caidas"}
end

function NV.cumple(m)
    local tipo = m[1]
    if tipo == "caidas" then return run.caidas == 0
    elseif tipo == "chispas" then return (run.recogidas or 0) >= math.floor((run.totalChispas or 0) * m[2])
    elseif tipo == "enemigos" then return (run.pisados or 0) >= m[2]
    elseif tipo == "gemas" then return (run.gemas[1] and run.gemas[2] and run.gemas[3]) and true or false
    elseif tipo == "tiempo" then return run.t <= m[2]
    end
    return false
end

NV.META_TXT = {juntar = "JUNTA LAS BATERIAS Y SAL", tiempo = "GANALE AL RELOJ", escapa = "ESCAPA HASTA EL PORTAL",
    auto = "SIGUE A LA PANTALLA"}
function NV.textoMision(m)
    if m[1] == "tiempo" then return string.format("TERMINA EN MENOS DE %d:%02d", math.floor(m[2] / 60), m[2] % 60) end
    if m[1] == "chispas" then return "JUNTA EL " .. math.floor(m[2] * 100 + 0.5) .. "% DE LAS CHISPAS" end
    if m[1] == "enemigos" then return "PISA " .. m[2] .. " ENEMIGOS" end
    if m[1] == "gemas" then return "LAS 3 GEMAS EN UNA VUELTA" end
    return "SIN CAERTE NI UNA VEZ"
end

function NV.textoEstrella(i, k)
    local d = NIVELES[i]
    if k == 1 then
        if d.glacio then return "VENCE A GLACIO" end   -- MaximotOS
        if d.jefe then return d.hp and "VENCE A MEGA VOLTIO" or "VENCE A VOLTIO" end
        if d.lavaSube then return "SUBE ANTES QUE LA LAVA" end
        if d.vertical then return "SUBE HASTA EL PORTAL" end
        return NV.META_TXT[d.meta] or "LLEGA AL PORTAL"
    end
    return NV.textoMision(NV.mision(i, k))
end

function NV.estrellasTotales()
    local n = 0
    for i = 1, #NIVELES do
        local e = save.niveles[i].estrellas
        for k = 1, 3 do if e[k] then n = n + 1 end end
    end
    return n
end

function NV.darEstrellas(i, s)
    local antes = NV.estrellasTotales()
    local got = {true, NV.cumple(NV.mision(i, 2)), NV.cumple(NV.mision(i, 3))}
    run.estrellas, run.nuevas = got, 0
    for k = 1, 3 do
        if got[k] and not s.estrellas[k] then s.estrellas[k] = true; run.nuevas = run.nuevas + 1 end
    end
    local despues = NV.estrellasTotales()
    run.desbloqueo = nil
    for _, sk in ipairs(SKINS) do
        if sk.estrellas and despues >= sk.estrellas and not save.skins[sk.id] then
            save.skins[sk.id] = true; run.desbloqueo = sk.nombre
        end
    end
end

-- ------------------------------------------------------------------ dibujo de las novedades
function NV.dibujarMundo()
    local A = atlasDe(nivel.mundo)
    love.graphics.setColor(1, 1, 1, 1)
    for _, p in ipairs(nivel.plats) do
        local x, y = math.floor(p.x), math.floor(p.y)
        for k = 0, p.w / T - 1 do love.graphics.draw(A.img, A.q.plataforma, x + k * T, y) end
        color((p.tipo == "M") and C.amarillo or C.cian)
        love.graphics.rectangle("fill", x + p.w / 2 - 1, y + 3, 2, 2)
        love.graphics.setColor(1, 1, 1, 1)
    end
    for _, p in ipairs(nivel.piezas) do
        color(MUNDOS[nivel.mundo].plataforma, math.min(1, p.vida * 2))
        love.graphics.rectangle("fill", p.x + 1, math.floor(p.y), T - 2, 3)
    end
    for _, p in ipairs(nivel.pads) do   -- brillo de los teletransportes
        local x, y = (p.c - 1) * T, (p.r - 1) * T
        color(C.cian, 0.25 + 0.2 * math.sin(tiempo * 5 + p.c))
        love.graphics.rectangle("fill", x + 2, y + 2 + (tiempo * 12 + p.c) % 6, T - 4, 2)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function NV.dibujarEnt(e, x, y)
    local tp = e.tipo
    if tp == "topo" then
        if e.estado == "arriba" then
            love.graphics.draw(SPR.topo, x, y)
        else
            local s = (e.estado == "sube") and rnd(-1, 1) or 0
            color(C.marron); love.graphics.rectangle("fill", x + 1 + s, y + 4, 6, 3)
            color(MUNDOS[nivel.mundo].tierraOsc); love.graphics.rectangle("fill", x + 2 + s, y + 3, 4, 1)
            love.graphics.setColor(1, 1, 1, 1)
        end
    elseif tp == "estalactita" then
        love.graphics.draw(SPR.estalactita, x + ((e.estado == "tiembla") and rnd(-1, 1) or 0), y)
    elseif tp == "pajaro" then
        local im = (math.floor(tiempo * 8) % 2 == 0) and SPR.pajaro1 or SPR.pajaro2
        if (e.vx or 0) < 0 or (e.estado == "vuela" and j.x < e.x) then love.graphics.draw(im, x + 9, y, 0, -1, 1)
        else love.graphics.draw(im, x, y) end
    elseif tp == "torreta" then
        if e.mira > 0 then love.graphics.draw(SPR.torreta, x + 8, y, 0, -1, 1) else love.graphics.draw(SPR.torreta, x, y) end
        color(C.gris); love.graphics.rectangle("fill", (e.mira > 0) and (x + 7) or (x - 2), y + 3, 3, 2)
        if e.timer < 0.35 then color(C.blanco, 0.6); love.graphics.rectangle("fill", x + 2, y + 2, 4, 4) end
        love.graphics.setColor(1, 1, 1, 1)
    elseif tp == "bala" then
        color(C.naranja); love.graphics.circle("fill", x + 2, y + 2, 2.5)
        color(C.amarillo); love.graphics.rectangle("fill", x + 1, y + 1, 2, 2)
        love.graphics.setColor(1, 1, 1, 1)
    elseif tp == "bomba" then
        if e.dir > 0 then love.graphics.draw(SPR.bomba, x + 8, y, 0, -1, 1) else love.graphics.draw(SPR.bomba, x, y) end
        if e.mecha and math.floor(tiempo * (e.mecha < 0.6 and 16 or 8)) % 2 == 0 then
            color(C.rojo, 0.6); love.graphics.rectangle("fill", x, y + 2, 8, 6)
            love.graphics.setColor(1, 1, 1, 1)
        end
    elseif tp == "orbita" then
        color(C.gris, 0.7)
        for k = 1, 3 do
            love.graphics.rectangle("fill", math.floor(e.cx + (x + 3 - e.cx) * k / 4), math.floor(e.cy + (y + 3 - e.cy) * k / 4), 1, 1)
        end
        color(C.oscuro); love.graphics.circle("fill", e.cx, e.cy, 2)
        color(C.rojo); love.graphics.circle("fill", x + 3, y + 3, 4)
        color(C.blanco); love.graphics.rectangle("fill", x + 3, y - 1, 1, 8); love.graphics.rectangle("fill", x - 1, y + 3, 8, 1)
        color(C.gris); love.graphics.circle("fill", x + 3, y + 3, 2.5)
        love.graphics.setColor(1, 1, 1, 1)
    elseif tp == "explosion" then
        local f = 1 - e.vida / 0.35
        color(C.amarillo, 1 - f); love.graphics.circle("fill", x + 20, y + 20, 6 + f * 14)
        color(C.blanco, (1 - f) * 0.8); love.graphics.circle("line", x + 20, y + 20, 8 + f * 16)
        love.graphics.setColor(1, 1, 1, 1)
    elseif tp == "rayo" then
        NV.dibujarRayo(e, x, y)
    else
        NV.dibujarNuevo(e, x, y)   -- MaximotOS: mundo 6
    end
end

-- MaximotOS: rayo del jefe final. Aviso: linea punteada que parpadea y marca en el piso. Luego: rayo grueso.
function NV.dibujarRayo(e, x, y)
    local g = love.graphics
    local piso = y + e.h
    if e.aviso > 0 then
        local on = math.floor(tiempo * 12) % 2 == 0
        color(C.amarillo, on and 0.55 or 0.25)
        local d = math.floor(tiempo * 40) % 8
        for yy = y + 12 + d, piso - 6, 8 do g.rectangle("fill", x + 3, yy, 2, 4) end
        color(on and C.rojo or C.amarillo)
        g.rectangle("fill", x, piso - 2, 8, 2)            -- marca en el piso
        g.rectangle("fill", x + 3, 13, 2, 5)              -- "!" arriba
        g.rectangle("fill", x + 3, 20, 2, 2)
    else
        local a = math.min(1, e.on / 0.15)
        color(C.cian, 0.45 * a); g.rectangle("fill", x - 2, y, e.w + 4, e.h)
        local s = math.floor(tiempo * 30) % 3
        color(C.blanco, a)
        for yy = y, piso - 1, 10 do
            local o = ((yy / 10 + s) % 3) - 1
            g.rectangle("fill", x + 2 + o, yy, 4, 10)
        end
        color(C.amarillo, a); g.rectangle("fill", x - 3, piso - 3, e.w + 6, 3)
    end
    g.setColor(1, 1, 1, 1)
end

-- MaximotOS: el piso electrico (amarillo = aviso, verde = seguro, azul con chispas = da toques)
function NV.dibujarPiso(e)
    if e.pisoT <= 0 and e.pisoOn <= 0 then return end
    local g = love.graphics
    local n = NV.PISO_N
    local ancho = (e.ax2 - e.ax1) / n
    local y = e.pisoY
    local aviso = e.pisoT > 0
    local parp = math.floor(tiempo * (e.pisoT < 0.5 and 16 or 8)) % 2 == 0
    for s = 1, n do
        local x = math.floor(e.ax1 + (s - 1) * ancho)
        local w = math.floor(e.ax1 + s * ancho) - x
        if s == e.safe1 or s == e.safe2 then
            color(C.verde, 0.35 + 0.15 * math.sin(tiempo * 8)); g.rectangle("fill", x + 1, y - 8, w - 2, 8)
            color(C.verde); g.rectangle("fill", x + 1, y - 2, w - 2, 2)
            -- flechita que dice "aqui"
            local fy = y - 14 - math.floor(math.abs(math.sin(tiempo * 6)) * 3)
            g.rectangle("fill", x + w / 2 - 1, fy, 2, 3)
            g.rectangle("fill", x + w / 2 - 3, fy + 3, 6, 1)
            g.rectangle("fill", x + w / 2 - 2, fy + 4, 4, 1)
        elseif aviso then
            color(parp and C.amarillo or C.naranja, parp and 0.9 or 0.5)
            g.rectangle("fill", x + 1, y - 2, w - 2, 2)
            for k = 0, w - 6, 6 do g.rectangle("fill", x + 2 + k, y - 4, 3, 1) end
        else
            color(C.azul, 0.4); g.rectangle("fill", x, y - 10, w, 10)
            local sft = math.floor(tiempo * 30)
            for k = 0, w - 3, 4 do
                local h = 3 + (k + sft) % 5
                color(((k + sft) % 2 == 0) and C.cian or C.blanco)
                g.rectangle("fill", x + k + 1, y - h, 1, h)
            end
        end
    end
    g.setColor(1, 1, 1, 1)
end

-- MaximotOS: como se ve MEGA VOLTIO en cada fase (se dibuja encima del dibujo, con la misma vuelta y aplastado)
function NV.dibujarFaseJefe(e, ox, oy, fx, sy)
    local et = e.etapa
    if et < 2 then return end
    local g = love.graphics
    g.push()
    g.translate(ox, oy); g.scale(fx, sy); g.translate(-9, -18)
    -- grietas en la pantalla
    color(C.negro, 0.85)
    g.rectangle("fill", 4, 5, 1, 1); g.rectangle("fill", 5, 6, 1, 2); g.rectangle("fill", 6, 8, 1, 1); g.rectangle("fill", 4, 7, 1, 1)
    if et >= 3 then
        g.rectangle("fill", 13, 5, 1, 1); g.rectangle("fill", 12, 6, 1, 2); g.rectangle("fill", 11, 8, 1, 2); g.rectangle("fill", 13, 8, 1, 1)
        g.rectangle("fill", 5, 13, 1, 1); g.rectangle("fill", 6, 14, 2, 1)   -- grieta en la panza
        -- antena con chispa
        color((math.floor(tiempo * 10) % 2 == 0) and C.cian or C.blanco)
        g.rectangle("fill", 8, 0, 2, 1)
    end
    if et >= 4 then
        -- nucleo que brilla en el pecho y aura electrica
        local p = 0.5 + 0.5 * math.sin(tiempo * 9)
        color(C.cian, 0.35 + 0.3 * p); g.circle("fill", 9, 13.5, 3 + p)
        color(C.blanco, 0.9); g.rectangle("fill", 8, 13, 2, 1)
        color(C.cian, 0.25 + 0.2 * p); g.circle("line", 9, 9, 11 + p * 1.5)
        color(C.morado, 0.3); g.circle("line", 9, 9, 13 + (1 - p) * 1.5)
    end
    g.pop()
    g.setColor(1, 1, 1, 1)
end

-- lo que va enfrente: el derrumbe / la ola de lava, y la lava que sube
function NV.dibujarFrente(cx, cy)
    local def = nivel.def
    if def.meta == "escapa" and nivel.muroX > cx - 30 then
        local lava = nivel.mundo == 4
        local x0 = math.floor(nivel.muroX)
        for r = 0, math.ceil(H / T) do
            local y = cy + r * T - (cy % T)
            local borde = x0 + math.floor(math.sin(tiempo * 7 + r * 1.7) * 3)
            -- color(lava and {0.86, 0.3, 0.08} or {0.33, 0.27, 0.3})   (antes; abajo igual con la AVALANCHA de nieve)
            -- color(lava and C.amarillo or C.gris)
            -- color(lava and C.naranja or C.marron)
            local nieve = nivel.mundo == 6   -- MaximotOS: en el GLACIAR es una avalancha de nieve
            -- color(lava and {0.86, 0.3, 0.08} or (nieve and MUNDOS[6].pasto or {0.33, 0.27, 0.3}))   (antes: 2 tablas por fila cada cuadro)
            color(lava and V3.colLava or (nieve and MUNDOS[6].pasto or V3.colPiedra))   -- (3.0)
            love.graphics.rectangle("fill", cx - 1, y, borde - cx + 1, T)
            color(lava and C.amarillo or (nieve and C.blanco or C.gris))
            love.graphics.rectangle("fill", borde - 3, y, 3, T)
            color(lava and C.naranja or (nieve and MUNDOS[6].tierra or C.marron))
            love.graphics.rectangle("fill", borde - 8 - (r % 3) * 4, y + 3, 4, 4)
        end
        for k = 1, 4 do   -- piedras / gotas que caen
            local y = cy + (tiempo * 140 + k * 53) % H
            -- color(lava and C.amarillo or C.gris)   (antes)
            color(lava and C.amarillo or ((nivel.mundo == 6) and C.blanco or C.gris))
            love.graphics.rectangle("fill", x0 - 4 + k * 5, y, 2, 2)
        end
        love.graphics.setColor(1, 1, 1, 1)
    end
    if def.lavaSube and nivel.lavaY < cy + H then
        local y0 = math.floor(nivel.lavaY)
        -- color({0.86, 0.3, 0.08}); love.graphics.rectangle("fill", cx, y0 + 3, W, cy + H - y0)   (antes)
        color(V3.colLava); love.graphics.rectangle("fill", cx, y0 + 3, W, cy + H - y0)   -- (3.0) tabla fija
        for k = 0, W / 5 do
            local ola = math.floor(math.sin(tiempo * 4 + k * 0.9) * 1.5)
            color((k % 2 == 0) and C.amarillo or C.naranja)
            love.graphics.rectangle("fill", cx + k * 5, y0 + ola, 5, 3)
        end
        love.graphics.setColor(1, 1, 1, 1)
    end
end

function NV.dibujarHUD()
    local def = nivel.def
    local y = (save.reserva == "estrella") and 23 or 13
    local s, col
    if def.meta == "juntar" and (nivel.totalBat or 0) > 0 then
        -- s = "BATERIAS " .. (run.baterias or 0) .. "/" .. nivel.totalBat   (antes)
        s = NV.num(NV.num("BATERIAS ", run.baterias or 0) .. "/", nivel.totalBat)   -- (4.0) se arma una vez
        col = NV.portalCerrado() and C.amarillo or C.verde
        texto(s, W - textoAncho(s) - 2, y + 1, 1, C.negro); texto(s, W - textoAncho(s) - 3, y, 1, col)
        y = y + 9
    end
    if def.meta == "tiempo" and run.reloj then
        -- s = "TIEMPO " .. math.ceil(run.reloj)   (antes)
        s = NV.num("TIEMPO ", math.ceil(run.reloj))   -- (4.0) se arma una vez
        col = (run.reloj < 10 and math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.blanco
        texto(s, W - textoAncho(s) - 2, y + 1, 1, C.negro); texto(s, W - textoAncho(s) - 3, y, 1, col)
        y = y + 9
    end
    if (run.llaves or 0) > 0 then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(SPR.llave, W - 22, y)
        -- texto("x" .. run.llaves, W - 11, y, 1, C.amarillo)   (antes)
        texto(NV.num("x", run.llaves), W - 11, y, 1, C.amarillo)   -- (4.0) se arma una vez
        y = y + 9
    end
    -- letrero del consejo al empezar
    -- if (run.consejoT or 0) > 0 and def.consejo and not ((run.trucoT or 0) > 0 and nivel.truco) then
    if (run.consejoT or 0) > 0 and def.consejo and not ((run.trucoT or 0) > 0 and nivel.truco) and estado == "jugando" then   -- MaximotOS: no se encima con NIVEL COMPLETO
        local a = math.min(1, run.consejoT)
        local n = #def.consejo
        color(C.negro, 0.6 * a); love.graphics.rectangle("fill", 0, 38, W, 6 + n * 9)
        for k, l in ipairs(def.consejo) do textoCentro(l, 41 + (k - 1) * 9, 1, (k == 1) and C.amarillo or C.blanco, a) end
    end
    -- avisos de peligro
    if def.meta == "escapa" and nivel.muroEspera <= 0 and j.x - nivel.muroX < 110 and math.floor(tiempo * 4) % 2 == 0 then
        texto("<<", 3, 95, 2, C.rojo)
    end
    if def.lavaSube and nivel.lavaY - (j.y + j.h) < 70 and math.floor(tiempo * 4) % 2 == 0 then
        textoCentro("LA LAVA SUBE!", H - 12, 1, C.rojo)
    end
    if def.meta == "auto" and nivel.autoEspera > 0 then
        textoCentro("LISTO?", 70, 2, C.amarillo)
    end
end

local function actualizarJuego(dt)
    run.t = run.t + dt
    -- particulas y textos
    for i = #parts, 1, -1 do
        local p = parts[i]
        p.vida = p.vida - dt
        -- p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + 150 * dt
        p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt; p.vy = p.vy + (p.g or 150) * dt
        if p.vida <= 0 then parts[i] = parts[#parts]; parts[#parts] = nil; NV.soltarParticula(p) end   -- MaximotOS: se reusa
    end
    for i = #flot, 1, -1 do
        local f = flot[i]
        f.vida = f.vida - dt; f.y = f.y - 18 * dt
        if f.vida <= 0 then table.remove(flot, i) end
    end
    if j.muerto then
        j.muerto = j.muerto - dt
        j.vy = j.vy + FIS.grav * dt
        j.y = j.y + j.vy * dt
        if j.muerto <= 0 then reaparecer() end
        return
    end
    entrada.saltoPulsado = saltoPendiente
    saltoPendiente = false
    NV.antesJugador(dt)   -- MaximotOS: plataformas que se mueven
    local sueloAntes, vyAntes = j.suelo, j.vy
    local ev = pasoJugador(j, entrada, dt, evJ)
    NV.jugo(dt, ev, sueloAntes, vyAntes)   -- MaximotOS: se estira al saltar, se aplasta al caer, polvito
    NV.despuesJugador(dt, ev)   -- MaximotOS: machucon, cintas, botones, llaves, teletransportes, metas
    if j.muerto then return end
    if ev.salto == "normal" then sonar(SFX.salto)
    -- elseif ev.salto == "doble" then sonar(SFX.doble); chispazo(j.x + 3, j.y + j.h, 6, {C.cian, C.blanco}) end   (antes)
    elseif ev.salto == "doble" then sonar(SFX.doble); chispazo(j.x + 3, j.y + j.h, 6, V3.colDoble) end   -- (3.0) tabla fija
    if ev.resorte then sonar(SFX.resorte) end
    if ev.techoC then golpearBloque(ev.techoC, ev.techoR) end
    j.inv = math.max(0, j.inv - dt)
    -- MaximotOS: TRUCOS del nivel
    run.trucoT = math.max(0, (run.trucoT or 0) - dt)
    if nivel.truco == "viento" then   -- rafagas: 4 seg soplando, 1.5 seg calma, cambia de lado
        run.vientoT = (run.vientoT or 0) + dt
        local fase = run.vientoT % 11
        local dir = (fase < 4) and 1 or ((fase >= 5.5 and fase < 9.5) and -1 or 0)
        nivel.vientoDir = dir
        local dx = dir * 34 * dt
        -- if dx ~= 0 and not hayColision(j.x + dx, j.y, j.w, j.h) then j.x = j.x + dx end
        if dx ~= 0 and not j.firme and not hayColision(j.x + dx, j.y, j.w, j.h) then j.x = j.x + dx end   -- MaximotOS: al PINGUINO no lo mueve
    end
    if nivel.def.meteoros then   -- MaximotOS: NIVEL RETO: caen meteoritos cerca de ti
        run.metT = (run.metT or 1.5) - dt
        if run.metT <= 0 then
            run.metT = 0.9 + rnd() * 0.9
            local y0 = MUNDOS[nivel.mundo].techo and 3 * T or -8
            ents[#ents + 1] = {tipo = "meteoro", x = j.x + rnd(-50, 90), y = y0, w = 6, h = 6, vy = 30, pisable = false}
        end
    end
    if nivel.truco == "cae" then   -- las plataformas = se caen poquito despues de pisarlas
        nivel.cae = nivel.cae or {}
        if j.suelo then
            local c, r = math.floor((j.x + 3) / T) + 1, math.floor((j.y + j.h + 1) / T) + 1
            if tileEn(c, r) == "=" and not nivel.cae[r * 1000 + c] then
                for cc = c - 2, c + 2 do   -- toda la plataforma de ese lado
                    if tileEn(cc, r) == "=" then nivel.cae[r * 1000 + cc] = {r = r, c = cc, t = 0.6, caido = false} end
                end
            end
        end
        for k, b in pairs(nivel.cae) do
            b.t = b.t - dt
            if not b.caido then
                -- if rnd() < 0.15 then chispazo((b.c - 1) * T + rnd(0, 9), (b.r - 1) * T + 2, 1, {C.marron, C.gris}) end   (antes)
                if rnd() < 0.15 then chispazo((b.c - 1) * T + rnd(0, 9), (b.r - 1) * T + 2, 1, V3.colTierra) end   -- (3.0) tabla fija
                if b.t <= 0 then b.caido = true; b.t = 3; nivel.mapa[b.r][b.c] = "."; NV.tc(b.c, b.r); chispazo((b.c - 1) * T + 5, (b.r - 1) * T + 3, 4, {C.marron, C.gris}) end
            elseif b.t <= 0 then
                nivel.mapa[b.r][b.c] = "="; nivel.cae[k] = nil; NV.tc(b.c, b.r)
            end
        end
    end
    -- MaximotOS: los power-ups con tiempo
    j.iman = math.max(0, (j.iman or 0) - dt)
    j.zapatos = math.max(0, (j.zapatos or 0) - dt)
    j.estrella = math.max(0, (j.estrella or 0) - dt)
    j.paraguas = math.max(0, (j.paraguas or 0) - dt)
    j.trajeFuego = math.max(0, (j.trajeFuego or 0) - dt)
    j.jetT = math.max(0, (j.jetT or 0) - dt)
    NV.armasPaso(dt)   -- MaximotOS: botas, recarga del arma y tiros lejanos
    if j.estrella > 0 and rnd() < 0.5 then chispazo(j.x + 3, j.y + 4, 1) end
    -- if j.iman > 0 then   -- el IMAN jala las chispas cercanas
    -- local rad = (j.iman > 0) and 4 or (j.imanChico and 2 or 0)   -- el personaje NOCHE tiene un iman chico (antes)
    local rad = (j.iman > 0) and 4 or (j.imanGrande and 3) or (j.imanChico and 2 or 0)   -- (3.0) IMAN GIGANTE
    if rad > 0 then   -- el IMAN jala las chispas cercanas
        local jc, jr = math.floor((j.x + 3) / T) + 1, math.floor((j.y + 4) / T) + 1
        for r = math.max(1, jr - rad), math.min(FILAS, jr + rad) do
            for c = math.max(1, jc - rad), math.min(nivel.ancho, jc + rad) do
                if nivel.mapa[r][c] == "o" then
                    nivel.mapa[r][c] = "."
                    run.chispas = run.chispas + (j.oro and 2 or 1)
                    run.recogidas = (run.recogidas or 0) + 1   -- MaximotOS
                    sonar(SFX.chispa)
                    -- chispazo((c - 1) * T + 5, (r - 1) * T + 5, 3, {C.amarillo, C.blanco})   (antes)
                    chispazo((c - 1) * T + 5, (r - 1) * T + 5, 3, V3.colOro)   -- (3.0) tabla fija
                end
            end
        end
    end
    if ev.cayo then morir(); return end
    if ev.peligro then
        local c, r = math.floor((j.x + 3) / T) + 1, math.floor((j.y + j.h - 1) / T) + 1
        -- if tileEn(c, r) == "~" or tileEn(c, r + 1) == "~" then morir() else danar() end
        if tileEn(c, r) == "~" or tileEn(c, r + 1) == "~" then
            if j.lava or (j.trajeFuego or 0) > 0 then   -- MaximotOS: rebotas en la lava
                j.vy = -300; j.cortado = true; sonar(SFX.resorte)
                -- chispazo(j.x + 3, j.y + j.h, 6, {C.naranja, C.amarillo})   (antes)
                chispazo(j.x + 3, j.y + j.h, 6, NV.K_NA)   -- (4.0) tabla fija
            else morir() end
        else danar() end
        if j.muerto then return end
    end
    recogerTiles()
    -- antenas
    for _, k in ipairs(nivel.checks) do
        -- if not k.activo and j.x + j.w > k.x and j.x < k.x + T then
        if not k.activo and j.x + j.w > k.x and j.x < k.x + T and (not nivel.vertical or math.abs(j.y - k.y) < 2 * T) then   -- MaximotOS
            k.activo = true
            nivel.respawn = {x = k.x + 2, y = k.y + T - 9}
            sonar(SFX.antena)
            flotante("GUARDADO", k.x - 12, k.y - 14, C.verde)
            -- chispazo(k.x + 5, k.y - 10, 10, {C.verde, C.blanco})   (antes)
            chispazo(k.x + 5, k.y - 10, 10, NV.K_VB)   -- (4.0) tabla fija
        end
    end
    -- enemigos: solo los cercanos se mueven
    for _, e in ipairs(ents) do
        if not e.muerto and math.abs(e.x - (cam + W / 2)) < W then
            actualizarEnemigo(e, dt)
            tocarEnemigo(e, dt)
        end
    end
    -- for i = #ents, 1, -1 do if ents[i].muerto then table.remove(ents, i) end end
    for i = #ents, 1, -1 do
        local e = ents[i]
        if e.muerto then
            -- MaximotOS: el enemigo que se va en pantalla hace "puf"
            if NV.POOF[e.tipo] and e.x > cam - 10 and e.x < cam + W + 10 and e.y < FILAS * T then NV.poof(e) end
            table.remove(ents, i)
            if e.pool then NV.devolver(e) end   -- MaximotOS: rayos y piedras del jefe final se reusan
        end
    end
    if j.muerto then return end
    -- portal de salida
    -- if nivel.portal and chocan(j, nivel.portal) then completarNivel(); return end
    -- if nivel.portal and chocan(j, nivel.portal) then
    if nivel.portal and chocan(j, nivel.portal) and not NV.portalCerrado() then   -- MaximotOS: faltan baterias
        if nivel.def.volver then salirTesoro() else completarNivel() end
        return
    end
    if nivel.puertaTesoro and chocan(j, nivel.puertaTesoro) then entrarTesoro(); return end
    -- brillito junto a los bloques invisibles (pista chiquita)
    --[==[ (antes) creaba una tabla vacia y una lista de color en cada cuadro
    for _, q in ipairs(nivel.qs or {}) do
        -- if q.pista and (nivel.mapa[q.r][q.c] == "Q" or nivel.mapa[q.r][q.c] == "W") and math.abs(j.x - q.x) < 50 and rnd() < 0.02 then chispazo(q.x + 5, q.y + 5, 1, {C.blanco}) end   (antes)
        if q.pista and (nivel.mapa[q.r][q.c] == "Q" or nivel.mapa[q.r][q.c] == "W") and math.abs(j.x - q.x) < 50 and rnd() < 0.02 then chispazo(q.x + 5, q.y + 5, 1, NV.K_B) end   -- (4.0) tabla fija
    end
    ]==]
    for _, q in ipairs(nivel.qs or NV.VACIO) do   -- (2.0) sin tablas nuevas cada cuadro
        if q.pista and (nivel.mapa[q.r][q.c] == "Q" or nivel.mapa[q.r][q.c] == "W") and math.abs(j.x - q.x) < 50 and rnd() < 0.02 then chispazo(q.x + 5, q.y + 5, 1, NV.COL_BLANCO) end
    end
    -- if nivel.puertaSecreta and chocan(j, nivel.puertaSecreta) then entrarSalaSecreta(); return end
    if nivel.puertaSecreta and chocan(j, nivel.puertaSecreta) and not NV.portalCerrado() then entrarSalaSecreta(); return end   -- MaximotOS
    -- camara
    if not NV.camara(dt) then   -- MaximotOS: camara vertical y pantalla que avanza sola
    local meta = j.x + 3 - W / 2 + j.mira * 14
    cam = cam + (meta - cam) * math.min(1, dt * 6)
    cam = math.max(0, math.min(nivel.ancho * T - W, cam))
    end
end

-- =====================================================================
-- MaximotOS (Maximo: "anadele muchisimo contenido, armas, enemigos, niveles"): MUNDO 6 GLACIAR
--   ARMAS (B o Y disparan): LANZACHISPAS (rayo que rompe bloques E), BOLAS DE NIEVE (congelan: el
--   enemigo congelado sirve de piso), BUMERAN (va, vuelve y junta chispas). PODER: BOTAS RESORTE.
--   Se encuentran jugando (mundo 6 y bloques X de todos los mundos) y luego se compran en el menu ARMAS
--   para llevar UNA en cada nivel (tambien en los mundos de antes).
--   ENEMIGOS: LANZANIEVES, PINGUBOT, CHISPITA, GRANDOTE.   JEFE: GLACIO, el rey del hielo.
-- =====================================================================
NV.ARMAS = {
    {id = "rayo", nombre = "LANZACHISPAS", txt = "B: DISPARA RAYOS. ROMPE BLOQUES", costo = 300},
    {id = "nieve", nombre = "BOLAS DE NIEVE", txt = "B: CONGELA. SUBETE AL HIELO", costo = 450},
    {id = "bumeran", nombre = "BUMERAN", txt = "B: VA Y VUELVE. JUNTA CHISPAS", costo = 600},
    {id = "botas", nombre = "BOTAS RESORTE", txt = "SALTAS MUCHO MAS ALTO", costo = 400},
}
NV.ARMA = {}
for _, a in ipairs(NV.ARMAS) do NV.ARMA[a.id] = a end
NV.ARMA_HUD = {rayo = "B: RAYO", nieve = "B: NIEVE", bumeran = "B: BUMERAN"}
NV.LETRA_ITEM = {["5"] = "rayo", ["6"] = "nieve", ["7"] = "bumeran", ["8"] = "botas"}
NV.NUEVOS = {["1"] = true, ["2"] = true, ["3"] = true, ["4"] = true, ["9"] = true}
NV.MUNDO6 = 21            -- primer nivel del mundo 6
NV.TIRO_MAX = {rayo = 3, nieve = 2, bumeran = 1}
NV.LADOS = {-1, 1}
NV.colNieve = {C.blanco, C.cian, {0.66, 0.84, 1}}
NV.colJunta = {C.amarillo, C.blanco}
menu.armas = 1

-- ---- guardado: los guardados viejos no traen armas (se quedan vacias)
function NV.cargarArmas(d)
    save.armas, save.vistas = save.armas or {}, save.vistas or {}
    for _, a in ipairs(NV.ARMAS) do
        if type(d.armas) == "table" and d.armas[a.id] == true then save.armas[a.id] = true end
        if type(d.vistas) == "table" and d.vistas[a.id] == true then save.vistas[a.id] = true end
        if save.armas[a.id] then save.vistas[a.id] = true end
    end
    if type(d.arma) == "string" and save.armas[d.arma] then save.arma = d.arma end
end

-- el arma elegida en ARMAS (al empezar y al reaparecer). Las que encuentras se pierden al caerte.
function NV.aplicarArma(p)
    p.arma, p.botasSiempre, p.botas = nil, nil, 0
    local a = save and save.arma
    if a == "botas" then p.botasSiempre = true
    elseif a and NV.ARMA[a] then p.arma = a end
end

function NV.tomarArma(clase)
    if not save.vistas[clase] then save.vistas[clase] = true; guardar() end   -- ya se puede comprar en ARMAS
    if clase == "botas" then j.botas = 20; return "BOTAS RESORTE!" end
    j.arma, j.cadencia = clase, 0
    return NV.ARMA[clase].nombre .. "! USA B"
end

-- bloque X: con el mundo 6 abierto a veces sale un arma (asi se usan en los niveles de antes)
function NV.claseX()
    if save.abierto >= NV.MUNDO6 and rnd() < 0.35 then return NV.ARMAS[rnd(#NV.ARMAS)].id end
    return (rnd() < 0.5) and "propulsor" or PODER_MUNDO[nivel.mundo]
end

-- ---- disparar (B o Y al jugar)
function NV.disparar()
    if not j or j.muerto or not j.arma then return end
    if (j.cadencia or 0) > 0 then return end
    local cl = j.arma
    local n = 0
    for _, e in ipairs(ents) do if e.tipo == "tiro" and e.clase == cl and not e.muerto then n = n + 1 end end
    if n >= NV.TIRO_MAX[cl] then return end
    local d = j.mira
    local t = {tipo = "tiro", clase = cl, inofensivo = true, pisable = false, vy = 0, t = 0, dir = d}
    if cl == "rayo" then
        t.w, t.h, t.vx, t.vida = 6, 3, d * 200, 0.6
        t.x, t.y = j.x + 3 + d * 5 - 3, j.y + 3
        j.cadencia = 0.22
    elseif cl == "nieve" then
        t.w, t.h, t.vx, t.vy, t.vida, t.rebotes = 5, 5, d * 110, -70, 2.5, 4
        t.x, t.y = j.x + 3 + d * 5 - 2, j.y + 1
        j.cadencia = 0.35
    else
        t.w, t.h, t.vx, t.vida = 7, 7, d * 175, 3
        t.x, t.y = j.x + 3 + d * 5 - 3, j.y + 1
        j.cadencia = 0.3
    end
    ents[#ents + 1] = t
    sonar(SFX.disparo)
end

-- cada cuadro: botas, recarga y los tiros que se fueron lejos
function NV.armasPaso(dt)
    j.cadencia = math.max(0, (j.cadencia or 0) - dt)
    j.botas = math.max(0, (j.botas or 0) - dt)
    if j.botasSiempre and j.suelo and rnd() < 0.02 then chispazo(j.x + 3, j.y + j.h, 1, NV.colJunta) end
    local cx = cam + W / 2
    for _, e in ipairs(ents) do
        if e.tipo == "tiro" and math.abs(e.x - cx) > W - 8 then e.muerto = true end
    end
end

function NV.nievePuf(e)
    e.muerto = true
    chispazo(e.x + 2, e.y + 2, 5, NV.colNieve)
end

function NV.tiroPaso(e, dt)
    e.vida = e.vida - dt
    e.t = e.t + dt
    if e.vida <= 0 then e.muerto = true; return end
    local cl = e.clase
    if cl == "rayo" then
        local nx = e.x + e.vx * dt
        if hayColision(nx, e.y, e.w, e.h) then
            local c = math.floor(((e.vx > 0) and (nx + e.w) or nx) / T) + 1
            local r = math.floor((e.y + 1) / T) + 1
            if tileEn(c, r) == "E" then NV.romper(c, r) end   -- rompe los bloques rotos
            e.muerto = true
            chispazo(e.x + 3, e.y + 1, 3, NV.colRayo)
            return
        end
        e.x = nx
    elseif cl == "nieve" then
        e.vy = math.min(260, e.vy + 520 * dt)
        local nx = e.x + e.vx * dt
        if hayColision(nx, e.y, e.w, e.h) then NV.nievePuf(e); return end
        e.x = nx
        local ny = e.y + e.vy * dt
        if hayColision(e.x, ny, e.w, e.h) then
            if e.vy > 0 and e.rebotes > 0 then   -- rebota en el piso
                e.rebotes = e.rebotes - 1
                e.y = math.floor((ny + e.h) / T) * T - e.h
                e.vy = -90
            else NV.nievePuf(e); return end
        else
            e.y = ny
        end
    else   -- BUMERAN: va, frena y regresa a MAXI (atraviesa paredes)
        if not e.vuelta then
            e.vx = e.vx - e.dir * 330 * dt
            if e.vx * e.dir <= 0 then e.vuelta = true end
            e.x = e.x + e.vx * dt
        else
            local dx, dy = (j.x + 3) - (e.x + 3.5), (j.y + 4) - (e.y + 3.5)
            local d = math.sqrt(dx * dx + dy * dy)
            if d < 6 or j.muerto then e.muerto = true; return end
            e.x, e.y = e.x + dx / d * 190 * dt, e.y + dy / d * 190 * dt
        end
        local c, r = math.floor((e.x + 3) / T) + 1, math.floor((e.y + 3) / T) + 1   -- junta las chispas que toca
        if r >= 1 and r <= FILAS and c >= 1 and c <= nivel.ancho and nivel.mapa[r][c] == "o" then
            nivel.mapa[r][c] = "."
            run.chispas = run.chispas + (j.oro and 2 or 1)
            run.recogidas = (run.recogidas or 0) + 1
            sonar(SFX.chispa)
            chispazo((c - 1) * T + 5, (r - 1) * T + 5, 3, NV.colJunta)
        end
    end
    for _, o in ipairs(ents) do   -- choca con enemigos
        if o ~= e and not o.muerto and not o.oculto and NV.BLANCO[o.tipo] and chocan(e, o) then
            if NV.pegar(e, o) then return end
        end
    end
end

NV.BLANCO = {gota = true, erizo = true, dron = true, rana = true, murcielago = true, topo = true, pajaro = true,
    torreta = true, bomba = true, estalactita = true, bala = true, lanzanieves = true, pingubot = true, chispita = true,
    grandote = true, bolanieve = true, carambano = true, jefe = true, glacio = true}
NV.BALAS = {bala = true, bolanieve = true, carambano = true}

function NV.matar(o)
    o.muerto = true
    run.pisados = run.pisados + 1
    sonar(SFX.pisar)
    chispazo(o.x + o.w / 2, o.y + o.h / 2, 8)
end

-- un tiro le pega a algo. Regresa true si el tiro se acabo.
function NV.pegar(e, o)
    local cl = e.clase
    if o.tipo == "glacio" then
        if e.ting then return false end
        NV.glacioDisparo(o)
        if cl == "bumeran" then e.vuelta, e.ting = true, true; return false end
        e.muerto = true; return true
    elseif o.tipo == "jefe" then   -- a VOLTIO solo se le gana pisandolo
        if e.ting then return false end
        flotante("TING!", o.x, o.y - 8, C.gris)
        sonar(SFX.golpe)
        if cl == "bumeran" then e.vuelta, e.ting = true, true; return false end
        e.muerto = true; return true
    elseif NV.BALAS[o.tipo] then   -- los tiros deshacen bolas, balas y carambanos
        o.muerto = true
        chispazo(o.x + 2, o.y + 2, 4, NV.colNieve)
        if cl == "bumeran" then return false end
        e.muerto = true; return true
    end
    if cl == "nieve" then
        o.congelado = 5
        sonar(SFX.antena)
        chispazo(o.x + o.w / 2, o.y + o.h / 2, 8, NV.colNieve)
        e.muerto = true
        return true
    end
    if o.tipo == "grandote" and o.grande and not o.congelado then
        if (o.invT or 0) <= 0 then NV.encoger(o) end
    elseif o.tipo == "bomba" then
        NV.explotar(o)
    else
        NV.matar(o)
    end
    if cl == "rayo" then e.muerto = true; return true end
    return false
end

-- los enemigos congelados son como una plataforma
function NV.paradoEnHielo(ev)
    if j.vy < 0 or j.sobre then return end
    local fondo = j.y + j.h
    for _, e in ipairs(ents) do
        if e.congelado and not e.muerto and j.x + j.w > e.x and j.x < e.x + e.w
            and (NV.fondoAntes or fondo) <= e.y + 2 and fondo >= e.y then
            j.y = e.y - j.h; j.vy = 0; j.suelo = true; j.resorteo = false; j.machucon = false
            ev.cayo = false
            return
        end
    end
end

-- ---- enemigos nuevos
function NV.crearNuevo(e, f)
    local x, y, l = e.x, e.y, e.letra
    if l == "1" then        -- LANZANIEVES: muneco de nieve robot que te avienta bolas
        return {tipo = "lanzanieves", x = x + 1, y = y + T - 9, w = 8, h = 9, timer = 1 + rnd(), mira = -1, brazo = 0,
            pisable = true, rap = f}
    elseif l == "2" then    -- PINGUBOT: camina; si te ve se agacha y se desliza de panza
        return {tipo = "pingubot", x = x + 1, y = y + T - 7, w = 8, h = 7, vx = 0, vy = 0, dir = -1, vel = 20 * f,
            estado = "camina", timer = 0, espera = 1, pisable = true, rap = f}
    elseif l == "3" then    -- CHISPITA: flota; cuando se carga (amarilla) no se puede pisar
        return {tipo = "chispita", x = x + 1, y = y + 1, w = 8, h = 7, x0 = x + 1, y0 = y + 1, t = rnd() * 6,
            ciclo = rnd() * 2, pisable = true, rap = f}
    elseif l == "4" then    -- GRANDOTE: hay que pisarlo 2 veces (la 2a vez es chico y rapido)
        return {tipo = "grandote", x = x - 1, y = y + T - 12, w = 12, h = 12, vx = 0, vy = 0, dir = -1, vel = 14 * f,
            grande = true, invT = 0, pisable = true, rap = f}
    elseif l == "9" then
        return NV.crearGlacio(x, y)
    end
end

-- camina como la gota (se da la vuelta en paredes y orillas). Regresa true si debe dar la vuelta.
function NV.caminar(e, dt, vx)
    e.vx = vx
    e.vy = math.min(FIS.caida, e.vy + FIS.grav * dt)
    moverCuerpo(e, dt, evE)
    local giro = evE.pared
    if evE.suelo and vx ~= 0 then
        local frente = (vx > 0) and (e.x + e.w + 1) or (e.x - 1)
        local ch = tileEn(math.floor(frente / T) + 1, math.floor((e.y + e.h + 1) / T) + 1)
        if not (esSolido(ch) or ch == "=") then giro = true end
    end
    return giro
end

function NV.encoger(e)
    e.grande = false
    e.x, e.y, e.w, e.h = e.x + 2, e.y + 4, 8, 8
    e.vel = e.vel * 2
    e.invT = 0.35
    sonar(SFX.pisar); temblor = math.max(temblor, 0.1)
    chispazo(e.x + 4, e.y, 8)
    flotante("ENOJADO!", e.x - 10, e.y - 10, C.rojo)
end

function NV.actualizarNuevo(e, dt)
    local tp = e.tipo
    if tp == "tiro" then
        NV.tiroPaso(e, dt)
    elseif tp == "lanzanieves" then
        e.mira = (j.x < e.x) and -1 or 1
        e.brazo = math.max(0, e.brazo - dt)
        e.timer = e.timer - dt
        if e.timer <= 0 then
            e.timer = 2.4 / math.sqrt(e.rap)
            local dx = (j.x + 3) - (e.x + 4)
            if math.abs(dx) < 130 and math.abs(j.y - e.y) < 70 then
                ents[#ents + 1] = {tipo = "bolanieve", x = e.x + 2, y = e.y - 2, w = 4, h = 4,
                    vx = math.max(-95, math.min(95, dx / 0.85)), vy = -170, vida = 3, pisable = false}
                e.brazo = 0.3
                sonar(SFX.golpe)
            end
        end
    elseif tp == "bolanieve" then
        e.vy = e.vy + 400 * dt
        e.x = e.x + e.vx * dt; e.y = e.y + e.vy * dt
        e.vida = e.vida - dt
        if e.vida <= 0 or (e.vy > 0 and hayColision(e.x, e.y, e.w, e.h)) then NV.nievePuf(e) end
    elseif tp == "pingubot" then
        e.espera = math.max(0, e.espera - dt)
        if e.estado == "camina" then
            if NV.caminar(e, dt, e.dir * e.vel) then e.dir = -e.dir end
            local dx, dy = (j.x + 3) - (e.x + 4), (j.y + j.h) - (e.y + e.h)
            if e.espera <= 0 and math.abs(dx) < 80 and math.abs(dy) < 12 and evE.suelo and not j.muerto then
                e.estado, e.timer, e.dir = "agacha", 0.45, (dx < 0) and -1 or 1
            end
        elseif e.estado == "agacha" then
            NV.caminar(e, dt, 0)
            e.timer = e.timer - dt
            if e.timer <= 0 then e.estado, e.timer = "desliza", 1.4 end
        elseif e.estado == "desliza" then
            local giro = NV.caminar(e, dt, e.dir * 135 * math.sqrt(e.rap))
            e.timer = e.timer - dt
            if rnd() < 0.3 then chispazo(e.x + 4, e.y + e.h, 1, NV.colNieve) end
            if giro or e.timer <= 0 then e.estado, e.timer = "mareado", 0.8 end
        else
            NV.caminar(e, dt, 0)
            e.timer = e.timer - dt
            if e.timer <= 0 then e.estado, e.espera = "camina", 1.2 end
        end
    elseif tp == "chispita" then
        e.t = e.t + dt * e.rap
        e.ciclo = (e.ciclo + dt) % 3.2
        e.x = e.x0 + math.sin(e.t * 0.6) * 14
        e.y = e.y0 + math.sin(e.t * 1.8) * 8
        e.carga = e.ciclo > 2.1
        e.aviso = e.ciclo > 1.6 and not e.carga
        e.pisable = not e.carga
        if e.carga and rnd() < 0.25 then chispazo(e.x + rnd(0, 8), e.y + rnd(0, 7), 1, NV.colRayo) end
    elseif tp == "grandote" then
        e.invT = math.max(0, (e.invT or 0) - dt)
        if NV.caminar(e, dt, e.dir * e.vel) then e.dir = -e.dir end
    elseif tp == "carambano" then
        e.vy = math.min(240, e.vy + 520 * dt)
        e.y = e.y + e.vy * dt
        if e.y > 3 * T and hayColision(e.x, e.y + e.h - 2, e.w, 2) then
            e.muerto = true; sonar(SFX.golpe)
            chispazo(e.x + 2, e.y + e.h, 5, NV.colNieve)
        end
    elseif tp == "glacio" then
        NV.glacioPaso(e, dt)
    end
end

-- tocar los enemigos nuevos (true = ya se encargo)
function NV.tocarNuevo(e, dt)
    if e.congelado then return true end   -- congelado no lastima
    local tp = e.tipo
    if tp == "glacio" then
        local cae = j.vy > 0 and (j.y + j.h - j.vy * dt) <= e.y + 5
        NV.glacioToca(e, cae)
        return true
    elseif tp == "grandote" then
        if e.invT > 0 then return true end
        local cae = j.vy > 0 and (j.y + j.h - j.vy * dt) <= e.y + 5
        if e.grande and cae and (j.estrella or 0) <= 0 then
            NV.encoger(e)
            j.vy = entrada.saltar and -300 or -210; j.cortado = not entrada.saltar; j.machucon = false
            return true
        end
    elseif tp == "chispita" and e.carga and (j.estrella or 0) <= 0 then
        danar()   -- con la descarga no se puede pisar
        return true
    end
    return false
end

-- ---- GLACIO, el rey del hielo (jefe del mundo 6)
--   vuela arriba y suelta CARAMBANOS (parpadea antes), luego cae (2 ondas: saltalas) y se queda CANSADO: pisalo!
--   FASE 2: ademas rueda como bola de nieve (saltala) y llama PINGUBOTS.  FASE 3: todo mas rapido.
--   Con las armas: 4 tiros = 1 golpe.
NV.GLACIO_HP = 9
NV.BONO_GLACIO = 200
NV.FASES_GLACIO = {
    [2] = {banner = "FASE 2", sub = "RUEDA Y LLAMA PINGUBOTS!", sub2 = "SALTA LA BOLA DE NIEVE"},
    [3] = {banner = "FASE 3", sub = "MAS RAPIDO Y MAS HIELO!", sub2 = "TU PUEDES!"},
}
NV.VICTORIA_GLACIO = {banner = "GANASTE!", sub = "GLACIO FUE DERROTADO!", sub2 = "BONO: +" .. NV.BONO_GLACIO .. " CHISPAS"}
NV.argPingu = {letra = "2", x = 0, y = 0}

function NV.crearGlacio(x, y)
    return {tipo = "glacio", x = x - 4, y = y + T - 16, w = 18, h = 16, vx = 0, vy = 0, hp = NV.GLACIO_HP, hpMax = NV.GLACIO_HP,
        fase = "intro", timer = 2.4, inv = 0, dir = -1, etapa = 1, pisable = false, ax1 = T, ax2 = 19 * T, pisoY = y + T,
        caeT = 0, rebotes = 0, impactos = 0, aviso = 0}
end

function NV.glacioPaso(e, dt)
    e.inv = math.max(0, e.inv - dt)
    e.aviso = math.max(0, e.aviso - dt)
    local f = e.fase
    if f == "muere" then
        e.timer = e.timer - dt
        if rnd() < 0.3 then chispazo(e.x + rnd(0, 18), e.y + rnd(0, 16), 4, NV.colNieve) end
        temblor = 0.1
        if e.timer <= 0 then
            e.muerto = true
            nivel.portal = {x = 9 * T, y = 15 * T, w = T, h = 2 * T}
            chispazo(e.x + 9, e.y + 8, 40)
            sonar(SFX.poder)
        end
    elseif f == "intro" then
        e.timer = e.timer - dt
        if e.timer <= 0 then e.fase = "sube" end
    elseif f == "sube" then
        e.y = e.y - 95 * dt
        if e.y <= 36 then e.y = 36; e.fase, e.timer, e.caeT = "vuela", 3.4 - 0.4 * e.etapa, 0.9 end
    elseif f == "vuela" then
        local meta = math.max(e.ax1 + 2, math.min(e.ax2 - e.w - 2, j.x + 3 - e.w / 2))
        local v = 38 + e.etapa * 14
        local dx = meta - e.x
        e.x = e.x + math.max(-v * dt, math.min(v * dt, dx))
        if math.abs(dx) > 2 then e.dir = (dx < 0) and -1 or 1 end
        e.y = 36 + math.sin(tiempo * 3) * 3
        local antes = e.caeT
        e.caeT = e.caeT - dt
        if antes > 0.35 and e.caeT <= 0.35 then e.aviso = 0.35 end   -- parpadea: va a soltar un carambano
        if e.caeT <= 0 then
            e.caeT = (e.etapa >= 3) and 0.55 or ((e.etapa == 2) and 0.75 or 0.95)
            ents[#ents + 1] = {tipo = "carambano", x = e.x + 7, y = e.y + e.h - 2, w = 4, h = 8, vy = 30, pisable = false}
            sonar(SFX.golpe)
        end
        e.timer = e.timer - dt
        if e.timer <= 0 then e.fase, e.vy = "cae", 0; flotante("!", e.x + 8, e.y - 10, C.rojo) end
    elseif f == "cae" then
        e.vy = math.min(300, e.vy + 700 * dt)
        e.y = e.y + e.vy * dt
        if e.y + e.h >= e.pisoY then
            e.y, e.vy = e.pisoY - e.h, 0
            temblor = 0.3; sonar(SFX.onda)
            local vel = 70 + e.etapa * 15
            for _, d in ipairs(NV.LADOS) do
                ents[#ents + 1] = {tipo = "onda", x = e.x + 5 + d * 11, y = e.y + e.h - 6, w = 8, h = 6, vx = d * vel}
            end
            if e.etapa >= 2 then NV.glacioLlama(e) end
            e.fase, e.timer = "cansado", 2.6 - 0.3 * e.etapa
        end
    elseif f == "cansado" then
        e.timer = e.timer - dt
        if e.timer <= 0 then
            if e.etapa >= 2 then
                e.fase, e.rebotes = "rueda", 2
                e.dir = (j.x + 3 < e.x + 9) and -1 or 1
                flotante("CUIDADO!", e.x - 6, e.y - 10, C.rojo)
                sonar(SFX.jefe)
            else
                e.fase = "sube"
            end
        end
    elseif f == "rueda" then
        e.x = e.x + e.dir * (95 + e.etapa * 20) * dt
        if rnd() < 0.4 then chispazo(e.x + 9, e.y + e.h, 1, NV.colNieve) end
        if e.x <= e.ax1 or e.x + e.w >= e.ax2 then
            e.x = math.max(e.ax1, math.min(e.ax2 - e.w, e.x))
            e.dir = -e.dir; e.rebotes = e.rebotes - 1
            temblor = 0.2; sonar(SFX.onda)
            if e.rebotes < 0 then e.fase = "sube" end
        end
    end
end

function NV.glacioLlama(e)
    local n = 0
    for _, o in ipairs(ents) do if o.ayudante and not o.muerto then n = n + 1 end end
    local max = (e.etapa >= 3) and 3 or 2
    for _, d in ipairs(NV.LADOS) do
        if n < max then
            NV.argPingu.x = math.max(e.ax1 + 2, math.min(e.ax2 - 12, e.x + 5 + d * 24))
            NV.argPingu.y = e.pisoY - T
            local m = crearEnemigo(NV.argPingu)
            m.ayudante, m.dir, m.vy, m.espera = true, d, -150, 0.8
            ents[#ents + 1] = m
            n = n + 1
            chispazo(m.x + 4, m.y + 3, 6, NV.colNieve)
        end
    end
end

function NV.glacioToca(e, cae)
    if e.fase == "muere" or e.fase == "intro" or e.inv > 0 then return end
    if cae and e.fase ~= "rueda" then
        j.y = e.y - j.h; j.vy = -320; j.cortado = not entrada.saltar; j.machucon = false
        NV.glacioDano(e)
    elseif cae then   -- la bola rodando: rebotas, pero no le haces nada
        j.y = e.y - j.h; j.vy = -260; j.cortado = not entrada.saltar; j.machucon = false
        sonar(SFX.resorte)
    else
        danar()
    end
end

function NV.glacioDano(e)
    e.hp = e.hp - 1
    e.inv = 1.0
    temblor = 0.25
    sonar(SFX.jefe)
    chispazo(e.x + 9, e.y, 12, NV.colNieve)
    if e.hp <= 0 then
        e.fase, e.timer = "muere", 2.2
        for _, o in ipairs(ents) do
            if o.tipo == "onda" or o.tipo == "carambano" or o.ayudante then o.muerto = true end
        end
        run.chispas = run.chispas + NV.BONO_GLACIO
        flotante("BONO +" .. NV.BONO_GLACIO, math.max(2, e.x - 10), e.y - 16, C.amarillo)
        NV.banner, NV.bannerT, NV.flashT = NV.VICTORIA_GLACIO, 3, 0.3
        return
    end
    local et = (e.hp > 6) and 1 or ((e.hp > 3) and 2 or 3)
    if et > e.etapa then
        e.etapa = et
        NV.banner, NV.bannerT, NV.flashT = NV.FASES_GLACIO[et], 2.6, 0.3
        sonar(SFX.poder)
    end
    if e.fase == "cansado" then e.fase = "sube" end
end

function NV.glacioDisparo(o)
    if o.fase == "muere" or o.fase == "intro" or o.inv > 0 then return end
    o.impactos = o.impactos + 1
    chispazo(o.x + 9, o.y + 8, 4, NV.colNieve)
    sonar(SFX.golpe)
    if o.impactos >= 4 then o.impactos = 0; NV.glacioDano(o) end
end

-- ---- HUD: barra de GLACIO y el arma que llevas
function NV.hudNuevo()
    local g = love.graphics
    NV.hayGlacio = false
    for _, e in ipairs(ents) do
        if e.tipo == "glacio" and not e.muerto then
            NV.hayGlacio = true
            textoCentro("GLACIO", 14, 1, C.cian)
            local hpMax = e.hpMax
            color(C.negro, 0.7); g.rectangle("fill", 100 - hpMax * 7 - 2, 20, hpMax * 14 + 2, 7)
            for k = 1, hpMax do
                local x = 100 - hpMax * 7 + (k - 1) * 14
                local vivo = k <= e.hp
                local parpadea = (k == e.hp + 1) and e.inv > 0 and math.floor(tiempo * 16) % 2 == 0
                color(parpadea and C.blanco or (vivo and C.cian or C.oscuro))
                g.rectangle("fill", x, 21, 12, 5)
                if vivo then color(C.blanco, 0.45); g.rectangle("fill", x, 21, 12, 1) end
            end
            if e.fase == "intro" then
                color(C.negro, 0.6); g.rectangle("fill", 0, 70, W, 40)
                textoArcoiris("GLACIO!", 76, 3, true)
                textoCentro("EL REY DEL HIELO. PISALE LA CABEZA!", 98, 1, C.blanco)
            end
            break
        end
    end
    if j and j.arma and NV.ARMA_HUD[j.arma] then   -- abajo a la izquierda
        local s = NV.ARMA_HUD[j.arma]
        color(C.negro, 0.6); love.graphics.rectangle("fill", 0, H - 12, textoAncho(s, 1) + 5, 12)
        texto(s, 2, H - 9, 1, ((j.cadencia or 0) > 0) and C.gris or C.cian)
    elseif j and j.botasSiempre then
        color(C.negro, 0.6); love.graphics.rectangle("fill", 0, H - 12, textoAncho("BOTAS", 1) + 5, 12)
        texto("BOTAS", 2, H - 9, 1, C.verde)
    end
end

-- ---- dibujos nuevos
function NV.dibujarNuevo(e, x, y)
    local g = love.graphics
    local tp = e.tipo
    if tp == "tiro" then
        if e.clase == "rayo" then
            color(C.cian, 0.5); g.rectangle("fill", x - 1, y - 1, e.w + 2, e.h + 2)
            color(C.blanco); g.rectangle("fill", x, y + 1, e.w, 1)
        elseif e.clase == "nieve" then
            color(C.blanco); g.circle("fill", x + 2.5, y + 2.5, 2.5)
            color(MUNDOS[6].pastoClaro); g.rectangle("fill", x + 2, y + 3, 2, 1)
        else
            g.setColor(1, 1, 1, 1)
            g.draw(SPR.bumeran, x + 3.5, y + 3.5, tiempo * 18 * e.dir, 1, 1, 4, 4)
        end
    elseif tp == "lanzanieves" then
        g.setColor(1, 1, 1, 1)
        if e.mira > 0 then g.draw(SPR.lanzanieves, x + 8, y, 0, -1, 1) else g.draw(SPR.lanzanieves, x, y) end
        color(C.marron)
        g.rectangle("fill", (e.mira > 0) and (x + 7) or (x - 2), y + ((e.brazo > 0) and 2 or 5), 3, 1)
        if e.timer < 0.35 then color(C.blanco); g.circle("fill", (e.mira > 0) and (x + 9) or (x - 1), y + 1, 1.5) end
    elseif tp == "bolanieve" then
        color(C.blanco); g.circle("fill", x + 2, y + 2, 2.5)
        color(MUNDOS[6].pastoClaro); g.rectangle("fill", x + 1, y + 2, 2, 1)
    elseif tp == "pingubot" then
        g.setColor(1, 1, 1, 1)
        local im = SPR.pingu
        if e.estado == "desliza" then im = SPR.pinguDesliza elseif e.estado == "agacha" then im = SPR.pinguAgacha end
        local w, oy = im:getWidth(), e.h - im:getHeight()
        if e.dir > 0 then g.draw(im, x + w, y + oy, 0, -1, 1) else g.draw(im, x, y + oy) end
        if e.estado == "agacha" and math.floor(tiempo * 12) % 2 == 0 then texto("!", x + 3, y - 7, 1, C.rojo) end
        if e.estado == "mareado" then
            color(C.amarillo)
            for k = 0, 1 do g.rectangle("fill", x + 3 + math.cos(tiempo * 8 + k * 3.1) * 5, y - 3, 1, 1) end
        end
    elseif tp == "chispita" then
        g.setColor(1, 1, 1, 1)
        if e.carga or (e.aviso and math.floor(tiempo * 12) % 2 == 0) then g.draw(SPR.chispitaCarga, x, y)
        else g.draw(SPR.chispita, x, y) end
        if e.carga then color(C.amarillo, 0.5 + 0.3 * math.sin(tiempo * 30)); g.circle("line", x + 4, y + 3, 6) end
    elseif tp == "grandote" then
        g.setColor(1, 1, 1, 1)
        if e.grande then
            if e.dir > 0 then g.draw(SPR.grandote, x + 13, y - 2, 0, -1, 1) else g.draw(SPR.grandote, x - 1, y - 2) end
        else
            if e.dir > 0 then g.draw(SPR.grandoteChico, x + 8, y, 0, -1, 1) else g.draw(SPR.grandoteChico, x, y) end
        end
    elseif tp == "carambano" then
        color(MUNDOS[6].pastoClaro); g.polygon("fill", x, y, x + 4, y, x + 2, y + 8)
        color(C.blanco); g.rectangle("fill", x + 1, y, 1, 4)
    elseif tp == "glacio" then
        NV.dibujarGlacio(e, x, y)
    end
    if e.congelado then NV.dibujarHielo(e, x, y) end
    g.setColor(1, 1, 1, 1)
end

function NV.dibujarHielo(e, x, y)
    local g = love.graphics
    local a = (e.congelado < 1 and math.floor(tiempo * 10) % 2 == 0) and 0.3 or 0.55
    color(MUNDOS[6].pastoClaro, a); g.rectangle("fill", x - 1, y - 1, e.w + 2, e.h + 2)
    color(C.blanco, 0.85); g.rectangle("line", x - 0.5, y - 0.5, e.w + 1, e.h + 1)
    g.rectangle("fill", x + 1, y, 2, 1); g.rectangle("fill", x, y + 1, 1, 2)
    g.setColor(1, 1, 1, 1)
end

function NV.dibujarGlacio(e, x, y)
    local g = love.graphics
    color(C.negro, 0.3); g.rectangle("fill", x + 2, e.pisoY, e.w - 4, 2)   -- sombra en el piso
    if e.fase == "rueda" then   -- bola de nieve que rueda
        local cx, cy = x + 9, y + 8
        color(C.blanco); g.circle("fill", cx, cy, 9)
        color(MUNDOS[6].pastoClaro)
        local a = tiempo * 14 * e.dir
        for k = 0, 2 do
            local an = a + k * 2.09
            g.rectangle("fill", cx + math.cos(an) * 5 - 1, cy + math.sin(an) * 5 - 1, 3, 3)
        end
        color(C.cian, 0.7); g.circle("line", cx, cy, 9)
        g.setColor(1, 1, 1, 1)
        return
    end
    if e.fase == "vuela" or e.fase == "sube" then   -- propulsores de hielo
        color((math.floor(tiempo * 20) % 2 == 0) and C.cian or C.blanco, 0.8)
        g.rectangle("fill", x + 3, y + e.h, 3, 3); g.rectangle("fill", x + 12, y + e.h, 3, 3)
    end
    local im = (e.etapa >= 3 or e.fase == "muere") and SPR.glacioEnojado or SPR.glacio
    local blanco = NV.blanco and (e.inv > 0.8 or (e.aviso > 0 and math.floor(tiempo * 16) % 2 == 0))
    g.setColor(1, 1, 1, 1)
    if blanco then g.setShader(NV.blanco)
    elseif e.inv > 0 and math.floor(tiempo * 16) % 2 == 0 then g.setColor(1, 1, 1, 0.4) end
    local sy = (e.fase == "cansado") and 0.9 or 1
    g.draw(im, x + 9, y + 16, 0, (e.dir > 0) and -1 or 1, sy, 10, 18)
    g.setShader(); g.setColor(1, 1, 1, 1)
    if e.fase == "cansado" then   -- estrellitas: esta mareado, pisalo!
        color(C.amarillo)
        for k = 0, 2 do
            g.rectangle("fill", x + 8 + math.cos(tiempo * 6 + k * 2.1) * 10, y - 6 + math.sin(tiempo * 6 + k * 2.1) * 2, 2, 2)
        end
        g.setColor(1, 1, 1, 1)
    end
end

-- ---- sprites nuevos (mismo estilo: contorno negro, sombra y brillo)
function NV.arteNuevo()
    local S = NV.sprite
    SPR.rayo = S({"........", ".bbbbbb.", "bglllgcy", "bggggcwy", ".bbgbbb.", "..bgb...", "..bkb...", "..bbb..."})
    SPR.nieve = S({"..bbbb..", ".bwwwhb.", "bwwwwwhb", "bwwwwhhb", "bwwhwhhb", "bhwwhhhb", ".bhhhhb.", "..bbbb.."})
    SPR.bumeran = S({"bbbbb...", "boooob..", "bOoooob.", ".bbbOob.", "....bob.", "....bob.", "....bOb.", "....bbb."})
    SPR.botas = S({".bbb....", ".bvvb...", ".bvvb...", ".bvvbbb.", "bvvvvvvb", "bbbbbbbb", ".g.g.g..", "g.g.g.g."})
    SPR.lanzanieves = S({"..bkkb..", ".bbkkbb.", ".bwwwwb.", ".bwbwbhb", ".bwwowhb", "bhwwwwhb", "bwwwwwwb", "bhwcwwhb", ".bbbbbb."})
    SPR.pingu = S({"..bbbb..", ".bkkkkb.", "bobwkkkb", ".bwwwkkb", ".bwwwkkb", ".bwwwkb.", ".oo..oo."})
    SPR.pinguAgacha = S({"..bbbb..", ".bkkkkb.", "bobwkkkb", ".bwwwkkb", ".boo.oob"})
    SPR.pinguDesliza = S({"..bbbbbb.", ".bkkkkkkb", "obwkkkkkb", "bwwwwwkkb", ".bbbbbbo."})
    local MEDUSA = {"..bbbb..", ".bpppPb.", "bpwpppPb", "bppppppb", ".bbbbbb.", ".p.p.p..", "..p.p.p."}
    SPR.chispita = S(MEDUSA)
    SPR.chispitaCarga = S(MEDUSA, {p = C.amarillo, P = PAL.Y})
    local GRANDOTE = {
        "....bbbbbb....",
        "...bggggggb...",
        "..bglllllgkb..",
        ".bgzzzzzzzzkb.",
        ".bgzrrzzrrzkb.",
        ".bgzzzzzzzzkb.",
        ".bkkkkkkkkkkb.",
        "bbaaaaaaaaaabb",
        "gbhaaaaaaaaAbg",
        "gbaaaayyaaaAbg",
        ".baaaaaaaaaAb.",
        ".bbbbbbbbbbbb.",
        "..bkkb..bkkb..",
        ".bkkkb..bkkkb.",
    }
    SPR.grandote = S(GRANDOTE)
    SPR.grandoteChico = S({"..bbbb..", ".bggggb.", "bgzrzrkb", "bgzzzzkb", "bkkkkkkb", "brrrrrRb", ".bbbbbb.", ".bk..kb."})
    local GLACIO = {
        "...c.....cc.....c...",
        "..bhb...bhhb...bhb..",
        "..bhhbbbhhhhbbbhhb..",
        ".bhwwwwwwwwwwwwwwhb.",
        ".bwwzzzzzzzzzzzzwwb.",
        ".bwwzcczzzzzzcczwwb.",
        ".bwwzcwzzzzzzcwzwwb.",
        ".bwwzzzzzzzzzzzzwwb.",
        ".bwwzzwwwwwwwwzzwwb.",
        ".bwwwzzzzzzzzzzwwwb.",
        "bhwwwwwwwwwwwwwwwwhb",
        "bhhwwwwhhhhhhwwwwhhb",
        "bwhhwwhhcccchhwwhhwb",
        "bwhhhhhhcwwchhhhhhwb",
        ".bhhhhhhhhhhhhhhhhb.",
        "..bhhhhhb..bhhhhhb..",
        "..bAAAAAb..bAAAAAb..",
        ".bbbbbbbb..bbbbbbbb.",
    }
    SPR.glacio = S(GLACIO)
    SPR.glacioEnojado = S(GLACIO, {c = C.rojo, h = {0.62, 0.78, 1}})
end

-- ---- sonido del disparo y musica del GLACIAR (chiptune original)
function NV.sonidosNuevos()
    -- (las tablas NV.POOF y NV.PW se hacen mas abajo en el archivo: aqui ya existen)
    NV.POOF.lanzanieves, NV.POOF.pingubot, NV.POOF.chispita, NV.POOF.grandote = true, true, true, true
    NV.PW[#NV.PW + 1] = {"botas", "BOTAS", C.verde}
    SFX.disparo = generar(0.08, function(t, p) return cuadrada(900 - 600 * p, t) end, 0.08)
    local _ = false
    MUS.glaciar = componer(116,
        {12,_,_,11,_,_,7,_, 9,_,7,_,4,_,_,_, 5,_,_,7,_,_,9,_, 7,_,_,_,_,_,_,_,
         12,_,14,_,16,_,14,_, 12,_,11,_,9,_,7,_, 9,_,7,_,5,_,4,_, 0,_,_,_,_,_,_,_},
        523.25, patronBajo({0, 9, 5, 7}), 130.81, false)
end

-- ---- menu ARMAS (desde el titulo): comprar con chispas y elegir cual llevar
function NV.accionArmas(a)
    local n = #NV.ARMAS
    if a == "arriba" then menu.armas = (menu.armas - 2) % n + 1; sonar(SFX.menu)
    elseif a == "abajo" then menu.armas = menu.armas % n + 1; sonar(SFX.menu)
    elseif a == "atras" or a == "start" then estado = "titulo"; sonar(SFX.menu)
    elseif a == "aceptar" then
        local it = NV.ARMAS[menu.armas]
        if save.armas[it.id] then   -- ya es tuya: llevarla o dejarla
            if save.arma == it.id then save.arma = nil else save.arma = it.id end
            sonar(SFX.menu); guardar()
        elseif not save.vistas[it.id] then
            sonar(SFX.golpe)
        elseif save.chispas >= it.costo then
            save.chispas = save.chispas - it.costo
            save.armas[it.id] = true; save.arma = it.id
            sonar(SFX.compra); guardar()
        else
            sonar(SFX.golpe)
        end
    end
end

-- =====================================================================
-- (2.0) ACTUALIZACION 2.0: MEJORAS (se compran con chispas y duran para siempre),
--       SALTO EN PARED, COMBO de pisotones y PISOTON DE ORO
-- =====================================================================
NV.MEJORAS = {
    {id = "iman", spr = "iman", nombre = "IMAN DE CHISPAS", txt = "LAS CHISPAS CERCA VIENEN A TI", costo = 300},
    {id = "pared", spr = "zapatos", nombre = "SALTO EN PARED", txt = "PEGADO A UNA PARED EN EL AIRE: A", costo = 500},
    {id = "oro", spr = "estrella", nombre = "PISOTON DE ORO", txt = "CADA ENEMIGO PISADO: +2 CHISPAS", costo = 400},
    {id = "escudo", spr = "escudo", nombre = "ESCUDO INICIAL", txt = "EMPIEZAS CADA NIVEL CON ESCUDO", costo = 800},
}
menu.mejoras = 1
for _, m in ipairs(NV.MEJORAS) do m.costoTxt = m.costo .. " CHISPAS" end   -- se arma una vez
NV.colCombo = {C.amarillo, C.naranja, C.blanco}
NV.VACIO, NV.COL_BLANCO = {}, {C.blanco}   -- (2.0) tablas fijas (antes se creaban cada cuadro)

function NV.cargarMejoras(d)
    save.mejoras = save.mejoras or {}
    for _, m in ipairs(NV.MEJORAS) do
        if type(d.mejoras) == "table" and d.mejoras[m.id] == true then save.mejoras[m.id] = true end
    end
end

function NV.aplicarMejoras(p)
    local m = save and save.mejoras
    if not m then return end
    if m.iman then p.imanChico = true end
    if m.escudo then p.escudo = true end
    p.pared = m.pared == true
    p.pisotonOro = m.oro == true
end

-- -1 = pared a la izquierda, 1 = a la derecha, 0 = no hay pared pegada
function NV.paredJunto(p)
    if hayColision(p.x - 1.5, p.y + 1, p.w, p.h - 3) then return -1 end
    if hayColision(p.x + 1.5, p.y + 1, p.w, p.h - 3) then return 1 end
    return 0
end

-- pisaste un enemigo sin tocar el suelo: COMBO X2, X3... cada vez da mas chispas
NV.TXT_COMBO = {}
function NV.combo(e)
    j.combo = (j.combo or 0) + 1
    local extra = j.pisotonOro and 2 or 0
    if j.combo >= 2 then
        extra = extra + j.combo
        local n = math.min(j.combo, 20)
        local t = NV.TXT_COMBO[n]
        if not t then t = "COMBO X" .. n .. "!"; NV.TXT_COMBO[n] = t end
        flotante(t, e.x - 14, e.y - 10, NV.colCombo[(n - 2) % 3 + 1])
        chispazo(e.x + 4, e.y + 3, 6 + n, NV.colCombo)
        if j.combo >= 3 then temblor = math.max(temblor, 0.08) end
    end
    if extra > 0 then
        run.chispas = run.chispas + extra
        if extra >= 2 and j.combo < 2 then flotante("+2", e.x, e.y - 8, C.amarillo) end
    end
end

function NV.accionMejoras(a)
    local n = #NV.MEJORAS
    if a == "arriba" then menu.mejoras = (menu.mejoras - 2) % n + 1; sonar(SFX.menu)
    elseif a == "abajo" then menu.mejoras = menu.mejoras % n + 1; sonar(SFX.menu)
    elseif a == "atras" or a == "start" then estado = "titulo"; sonar(SFX.menu)
    elseif a == "aceptar" then
        local it = NV.MEJORAS[menu.mejoras]
        if save.mejoras[it.id] then sonar(SFX.menu)
        elseif it.doomsita then   -- (3.0) EXCLUSIVO: se paga con DOOMSITAS
            if V3.pagarDoomsitas(it.doomsita) then save.mejoras[it.id] = true; sonar(SFX.compra); guardar() else sonar(SFX.golpe) end
        elseif save.chispas >= it.costo then
            save.chispas = save.chispas - it.costo
            save.mejoras[it.id] = true
            sonar(SFX.compra); guardar()
        else
            sonar(SFX.golpe)
        end
    end
end

-- ------------------------------------------------------------------ menus y controles
local ultimo = {}
local mapaNodos = {}
for i = 1, #NIVELES do
    local k = (i - 1) % 4 + 1
    mapaNodos[i] = {x = 28 + (k - 1) * 48, y = (k % 2 == 1) and 72 or 100}
end

local function mundoDe(i) return NIVELES[i].mundo end

-- MaximotOS (idea de Maximo): NIVEL RETO de cada mundo (se abre al terminar todos sus niveles)
local function retoAbierto(m)
    for i, d in ipairs(NIVELES) do if d.mundo == m and not save.niveles[i].hecho then return false end end
    return true
end

local function iniciarReto(m)
    local lista, ult = {}, 1
    for i, d in ipairs(NIVELES) do
        -- if d.mundo == m and not d.jefe then
        if d.mundo == m and not d.jefe and not d.vertical then   -- MaximotOS: los trozos verticales no van en el RETO
            ult = i
            for _, tz in ipairs(d.trozos) do
                if tz ~= "inicio" and tz ~= "fin" and tz ~= "check" and tz ~= "secreto" then lista[#lista + 1] = tz end
            end
        end
    end
    local tr = {"inicio"}
    local desde = math.max(1, #lista - 8)   -- los trozos mas dificiles del mundo
    for k = desde, #lista do
        tr[#tr + 1] = lista[k]
        if k == desde + 4 then tr[#tr + 1] = "check" end
    end
    tr[#tr + 1] = "check"
    tr[#tr + 1] = "arena_reto"
    -- iniciarNivel(ult, {mundo = m, nombre = "RETO " .. MUNDOS[m].nombre, reto = true, hp = math.min(5, 1 + m),
    --     truco = TRUCO_RETO[m] or "viento", meteoros = true, trozos = tr})
    iniciarNivel(ult, {mundo = m, nombre = "RETO " .. MUNDOS[m].nombre, reto = true, hp = math.min(5, 1 + m),
        truco = TRUCO_RETO[m] or "viento", meteoros = true, trozos = tr,
        estilo = ({false, "rayos", "embiste", "rayos", "mega"})[m] or nil})   -- MaximotOS: cada jefe del RETO ataca distinto
end

-- MaximotOS: TORRE OMEGA (se abre con los 5 RETOS superados)
function NV.omegaAbierta()
    for m = 1, 5 do if not (save.retos and save.retos[m]) then return false end end
    return true
end
function NV.iniciarOmega()
    -- los 2 trozos mas dificiles de cada mundo (los ultimos de su lista), de facil a dificil
    local tr, ult = {"inicio"}, 1
    for m = 1, 5 do
        local lista = {}
        for i, d in ipairs(NIVELES) do
            if d.mundo == m and not d.jefe and not d.vertical then
                ult = i
                for _, tz in ipairs(d.trozos) do
                    if tz ~= "inicio" and tz ~= "fin" and tz ~= "check" and tz ~= "secreto" then lista[#lista + 1] = tz end
                end
            end
        end
        for k = math.max(1, #lista - 1), #lista do tr[#tr + 1] = lista[k] end
        tr[#tr + 1] = "check"
    end
    tr[#tr + 1] = "arena_reto"
    iniciarNivel(ult, {mundo = 5, nombre = "TORRE OMEGA", reto = true, omega = true, hp = NV.FASES_OMEGA[1].hp,
        truco = "viento", meteoros = true, trozos = tr, estilo = "mega", fases = true, fasesLista = NV.FASES_OMEGA})
end

local function moverMapa(d)
    local n = math.max(1, math.min(save.abierto, menu.mapa + d))
    if n ~= menu.mapa then menu.mapa = n; sonar(SFX.menu) end
end

local function accionSkin()
    local s = SKINS[menu.colores]
    if save.skins[s.id] then
        save.skin = s.id; sonar(SFX.menu); guardar()
    elseif s.gemas then
        if gemasTotales() >= s.gemas then
            save.skins[s.id] = true; save.skin = s.id; sonar(SFX.compra); guardar()
        else
            sonar(SFX.golpe)
        end
    elseif s.estrellas then   -- MaximotOS: personajes que se ganan con estrellas
        if NV.estrellasTotales() >= s.estrellas then
            save.skins[s.id] = true; save.skin = s.id; sonar(SFX.compra); guardar()
        else
            sonar(SFX.golpe)
        end
    elseif s.doomsday then   -- (3.0) TRAJE DOOMSDAY: se gana sobreviviendo un DOOMSDAY
        if (save.doomsdays or 0) >= s.doomsday then
            save.skins[s.id] = true; save.skin = s.id; sonar(SFX.compra); guardar()
        else
            sonar(SFX.golpe)
        end
    elseif s.doomsita then   -- (3.0) REY AZUL: se paga con DOOMSITAS
        if V3.pagarDoomsitas(s.doomsita) then
            save.skins[s.id] = true; save.skin = s.id; sonar(SFX.compra); guardar()
        else
            sonar(SFX.golpe)
        end
    elseif save.chispas >= s.costo then
        save.chispas = save.chispas - s.costo
        save.skins[s.id] = true; save.skin = s.id
        sonar(SFX.compra); guardar()
    else
        sonar(SFX.golpe)
    end
end

-- local TITULO_OPS = {"JUGAR", "COLORES", "AJUSTES", "SALIR"}   (antes)
-- local TITULO_OPS = {"JUGAR", "TORRE OMEGA", "COLORES", "AJUSTES", "SALIR"}   -- MaximotOS: TORRE OMEGA   (antes)
-- local TITULO_OPS = {"JUGAR", "TORRE OMEGA", "ARMAS", "COLORES", "AJUSTES", "SALIR"}   -- MaximotOS: + ARMAS (antes)
local TITULO_OPS = {"JUGAR", "TORRE OMEGA", "ARMAS", "MEJORAS", "COLORES", "AJUSTES", "SALIR"}   -- (2.0) + MEJORAS
local AJUSTES_OPS = {"SONIDO", "BORRAR PROGRESO", "VOLVER"}
local PAUSA_OPS = {"SEGUIR", "REINICIAR NIVEL", "SALIR AL MAPA"}

local function accion(a)
    if ultimo[a] and tiempo - ultimo[a] < 0.05 then return end   -- el mismo boton por dos lados
    ultimo[a] = tiempo
    if estado == "jugando" then
        if a == "aceptar" then saltoPendiente = true
        elseif a == "tabIzq" or a == "tabDer" then usarReserva()   -- MaximotOS: L o R usa la estrella guardada
        elseif a == "abajo" then NV.machucon()   -- MaximotOS: abajo en el aire = MACHUCON
        elseif a == "disparo" then NV.disparar()   -- MaximotOS: B / Y con un arma
        elseif a == "start" then estado = "pausa"; menu.pausa = 1; sonar(SFX.menu) end
    elseif estado == "titulo" then
        if a == "arriba" then menu.titulo = (menu.titulo - 2) % #TITULO_OPS + 1; sonar(SFX.menu)
        elseif a == "abajo" then menu.titulo = menu.titulo % #TITULO_OPS + 1; sonar(SFX.menu)
        elseif a == "aceptar" or a == "start" then
            local op = TITULO_OPS[menu.titulo]
            sonar(SFX.menu)
            if op == "JUGAR" then estado = "mapa"; menu.mapa = math.min(save.ultimo, save.abierto)
            elseif op == "TORRE OMEGA" then   -- MaximotOS
                if NV.omegaAbierta() then NV.iniciarOmega() else sonar(SFX.golpe) end
            elseif op == "ARMAS" then estado = "armas"   -- MaximotOS
            elseif op == "MEJORAS" then estado = "mejoras"   -- (2.0)
            elseif op == "TROFEOS" then estado = "trofeos"   -- (3.0)
            elseif op == "LOGROS" then NV.LG.pantalla()   -- (logros) la pantalla de LOGROS
            elseif op == "COLORES" then estado = "colores"
            elseif op == "AJUSTES" then estado = "ajustes"; menu.borrar = 0
            elseif op == "SALIR" then love.event.quit() end
        end
    elseif estado == "mapa" then
        if a == "der" or a == "abajo" then moverMapa(1)
        elseif a == "izq" or a == "arriba" then moverMapa(-1)
        elseif a == "reto" then   -- MaximotOS
            local m = mundoDe(menu.mapa)
            if retoAbierto(m) then sonar(SFX.menu); iniciarReto(m) else sonar(SFX.golpe) end
        elseif a == "tabDer" then
            -- local m = math.min(3, mundoDe(menu.mapa) + 1)
            local m = math.min(NIVELES[#NIVELES].mundo, mundoDe(menu.mapa) + 1)   -- MaximotOS: ahora hay 5 mundos
            moverMapa((m - 1) * 4 + 1 - menu.mapa)
        elseif a == "tabIzq" then
            local m = math.max(1, mundoDe(menu.mapa) - 1)
            moverMapa((m - 1) * 4 + 1 - menu.mapa)
        elseif a == "aceptar" or a == "start" then
            if menu.mapa <= save.abierto then sonar(SFX.menu); iniciarNivel(menu.mapa) end
        elseif a == "atras" then estado = "titulo"; sonar(SFX.menu) end
    elseif estado == "pausa" then
        if a == "arriba" then menu.pausa = (menu.pausa - 2) % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "abajo" then menu.pausa = menu.pausa % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "start" or a == "atras" then estado = "jugando"
        elseif a == "aceptar" then
            local op = PAUSA_OPS[menu.pausa]
            if op == "SEGUIR" then estado = "jugando"
            -- elseif op == "REINICIAR NIVEL" then iniciarNivel(nivel.indice)
            elseif op == "REINICIAR NIVEL" then   -- MaximotOS: en un RETO reiniciaba el nivel normal
                local base = run.volver and run.volver.nivel or nivel
                -- if base.def.reto then iniciarReto(base.mundo) else iniciarNivel(base.indice) end   (antes)
                if base.def.omega then NV.iniciarOmega()
                elseif base.def.reto then iniciarReto(base.mundo) else iniciarNivel(base.indice) end
            elseif op == "LOGROS" then NV.LG.pantalla()   -- (logros) la pantalla de LOGROS
            else estado = "mapa"; menu.mapa = nivel.indice; tocarMusica("titulo"); guardar() end
        end
    elseif estado == "completo" then
        if finEspera > 0 then return end
        if a == "aceptar" or a == "start" then
            estado = "mapa"; menu.mapa = math.min(save.abierto, nivel.indice + 1)
            tocarMusica("titulo")
        end
    elseif estado == "final" then
        if run.finalT < 2.5 then return end
        -- if a == "aceptar" or a == "start" then estado = "mapa"; menu.mapa = #NIVELES end
        if a == "aceptar" or a == "start" then estado = "mapa"; menu.mapa = math.min(save.abierto, #NIVELES) end
    elseif estado == "colores" then
        local k = menu.colores
        if a == "der" then menu.colores = k % #SKINS + 1; sonar(SFX.menu)
        elseif a == "izq" then menu.colores = (k - 2) % #SKINS + 1; sonar(SFX.menu)
        -- elseif a == "abajo" then menu.colores = (k + 2) % #SKINS + 1; sonar(SFX.menu)
        -- elseif a == "arriba" then menu.colores = (k - 4) % #SKINS + 1; sonar(SFX.menu)
        elseif a == "abajo" then menu.colores = (k + 3) % #SKINS + 1; sonar(SFX.menu)    -- MaximotOS: ahora 4 columnas
        elseif a == "arriba" then menu.colores = (k - 5) % #SKINS + 1; sonar(SFX.menu)
        elseif a == "aceptar" then accionSkin()
        elseif a == "atras" or a == "start" then estado = "titulo"; sonar(SFX.menu) end
    elseif estado == "ajustes" then
        if a == "arriba" then menu.ajustes = (menu.ajustes - 2) % #AJUSTES_OPS + 1; menu.borrar = 0; sonar(SFX.menu)
        elseif a == "abajo" then menu.ajustes = menu.ajustes % #AJUSTES_OPS + 1; menu.borrar = 0; sonar(SFX.menu)
        elseif a == "atras" or a == "start" then estado = "titulo"; sonar(SFX.menu)
        elseif a == "aceptar" or a == "izq" or a == "der" then
            local op = AJUSTES_OPS[menu.ajustes]
            if op == "SONIDO" then
                save.sonido = not save.sonido
                love.audio.setVolume(save.sonido and 1 or 0)
                guardar(); sonar(SFX.menu)
            elseif op == "BORRAR PROGRESO" and a == "aceptar" then
                menu.borrar = menu.borrar + 1
                sonar(SFX.golpe)
                if menu.borrar >= 3 then
                    local sonido = save.sonido
                    save = porDefecto(); save.sonido = sonido
                    guardar(); menu.borrar = 0
                    flotante("PROGRESO BORRADO", 50, 120, C.rojo)
                end
            elseif op == "VOLVER" and a == "aceptar" then estado = "titulo" end
        end
    elseif estado == "armas" then   -- MaximotOS
        NV.accionArmas(a)
    elseif estado == "mejoras" then   -- (2.0)
        NV.accionMejoras(a)
    elseif estado == "trofeos" then   -- (3.0)
        V3.accionTrofeos(a)
    end
end

-- MaximotOS: en la consola cada boton llega DOS veces: como boton del control y como tecla (el .gptk).
-- Si la misma tecla fisica llega por el OTRO lado en menos de 0.12 seg es el eco: se ignora.
-- (dos toques rapidos del mismo lado si cuentan; en la PC sin control no cambia nada)
NV.ECO = 0.12
NV.PAD_TECLA = {a = "z", x = "z", b = "x", y = "x", start = "return", back = "escape",
    leftshoulder = "q", rightshoulder = "e", dpup = "up", dpdown = "down", dpleft = "left", dpright = "right"}
NV.ecoT, NV.ecoF = {}, {}
NV.joys = {}
NV.pendT = {}   -- teclas Z/X en menus esperando a ver si el control manda A, X, B o Y
function NV.esEco(tecla, fuente)
    local ahora = love.timer.getTime()
    if fuente == "control" and NV.pendT[tecla] then   -- llego primero la tecla: gana el boton del control
        NV.pendT[tecla], NV.ecoF[tecla] = nil, nil
        return false
    end
    local f = NV.ecoF[tecla]
    if f and f ~= fuente and ahora - NV.ecoT[tecla] < NV.ECO then
        NV.ecoF[tecla] = nil   -- el eco se usa una sola vez
        return true
    end
    NV.ecoF[tecla], NV.ecoT[tecla] = fuente, ahora
    return false
end

function love.keypressed(k)
    if NV.esEco(k, "teclado") then return end   -- MaximotOS: eco del control
    -- en la consola la tecla Z puede venir de A o de X (y la X de B o de Y): en los menus hacen cosas
    -- distintas, asi que si hay control se espera un momentito al boton de verdad
    if NV.hayPad and estado ~= "jugando" and (k == "z" or k == "x") then NV.pendT[k] = love.timer.getTime(); return end
    NV.tecla(k)
end
function NV.revisarPendientes()
    local ahora = love.timer.getTime()
    for k, t in pairs(NV.pendT) do
        if ahora - t > 0.06 then NV.pendT[k] = nil; NV.tecla(k) end
    end
end
function NV.tecla(k)
    if (k == "w" or k == "up") and estado == "jugando" then accion("aceptar")   -- W tambien salta
    elseif k == "up" or k == "w" then accion("arriba")
    elseif k == "down" or k == "s" then accion("abajo")
    elseif k == "left" or k == "a" then accion("izq")
    elseif k == "right" or k == "d" then accion("der")
    elseif k == "z" or k == "space" or k == "j" then accion("aceptar")
    -- elseif k == "x" or k == "backspace" then if estado ~= "jugando" then accion("atras") end   (antes)
    elseif (k == "x" or k == "k") and estado == "jugando" then accion("disparo")   -- MaximotOS: disparar el arma
    elseif k == "x" or k == "backspace" then if estado ~= "jugando" then accion("atras") end
    elseif k == "r" or k == "c" then accion("reto")   -- MaximotOS
    elseif k == "q" then accion("tabIzq")
    elseif k == "e" then accion("tabDer")
    elseif k == "return" or k == "kpenter" then accion("start")
    elseif k == "escape" then
        if estado == "jugando" then accion("start") else accion("atras") end
    end
end

--[==[ antes: sin filtro de eco (A saltaba dos pantallas, START pausaba y despausaba, X abria el nivel normal)
function love.gamepadpressed(js, b)
    if b == "dpup" then accion("arriba")
    elseif b == "dpdown" then accion("abajo")
    elseif b == "dpleft" then accion("izq")
    elseif b == "dpright" then accion("der")
    elseif b == "a" then accion("aceptar")
    elseif b == "b" then if estado ~= "jugando" then accion("atras") end
    elseif b == "x" or b == "y" then accion("reto")   -- MaximotOS
    elseif b == "leftshoulder" then accion("tabIzq")
    elseif b == "rightshoulder" then accion("tabDer")
    elseif b == "start" then
        if js:isGamepadDown("back") then love.event.quit() else accion("start") end
    end
end
]==]
function love.gamepadpressed(js, b)
    -- Select + Start = salir (se revisa antes del eco: el Start siempre cuenta para salir)
    if b == "start" and (js:isGamepadDown("back") or love.keyboard.isDown("escape")) then love.event.quit(); return end
    local tecla = NV.PAD_TECLA[b]
    if tecla and NV.esEco(tecla, "control") then return end
    if b == "dpup" then
        -- la tecla de arriba tambien salta al jugar: igual con la cruceta (no importa que llegue primero)
        if estado == "jugando" then accion("aceptar") else accion("arriba") end
    elseif b == "dpdown" then accion("abajo")
    elseif b == "dpleft" then accion("izq")
    elseif b == "dpright" then accion("der")
    elseif b == "a" then accion("aceptar")
    -- elseif b == "b" then if estado ~= "jugando" then accion("atras") end   (antes)
    elseif (b == "b" or b == "y") and estado == "jugando" then accion("disparo")   -- MaximotOS: B / Y disparan el arma (y siguen corriendo)
    elseif b == "b" then accion("atras")
    elseif b == "x" and estado == "jugando" then accion("aceptar")   -- el .gptk dice X = A: al jugar X tambien salta
    elseif b == "x" or b == "y" then accion("reto")   -- MaximotOS
    elseif b == "leftshoulder" then accion("tabIzq")
    elseif b == "rightshoulder" then accion("tabDer")
    elseif b == "back" then   -- igual que la tecla Esc
        if estado == "jugando" then accion("start") else accion("atras") end
    elseif b == "start" then accion("start")
    end
end
function NV.revisarPads()
    NV.joys = love.joystick.getJoysticks()
    NV.hayPad = false
    for _, js in ipairs(NV.joys) do if js:isGamepad() then NV.hayPad = true end end
end
function love.joystickadded() NV.revisarPads() end
function love.joystickremoved() NV.revisarPads() end

-- botones mantenidos para jugar (teclado o control, cualquiera de los dos)
local function leerEntrada()
    local kb = love.keyboard.isDown
    local izq, der = kb("left", "a"), kb("right", "d")
    local saltar = kb("z", "space", "w", "up", "j")
    local correr = kb("x", "lshift", "rshift", "k")
    for _, js in ipairs(NV.joys) do   -- MaximotOS: lista guardada (antes: love.joystick.getJoysticks() creaba una tabla cada cuadro)
        if js:isGamepad() then
            local ax = js:getGamepadAxis("leftx")
            izq = izq or js:isGamepadDown("dpleft") or ax < -0.4
            der = der or js:isGamepadDown("dpright") or ax > 0.4
            -- saltar = saltar or js:isGamepadDown("a")
            saltar = saltar or js:isGamepadDown("a") or js:isGamepadDown("x")   -- MaximotOS: X = A (como el .gptk)
            correr = correr or js:isGamepadDown("b") or js:isGamepadDown("y")
        end
    end
    entrada.izq, entrada.der, entrada.saltar, entrada.correr = izq, der, saltar, correr
end

-- stick en menus y repetir al mantener una direccion
local stickListo = true
local function stickMenus()
    if estado == "jugando" then return end
    for _, js in ipairs(NV.joys) do   -- MaximotOS: lista guardada (antes: love.joystick.getJoysticks() creaba una tabla cada cuadro)
        if js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            if math.abs(ax) < 0.3 and math.abs(ay) < 0.3 then
                stickListo = true
            elseif stickListo then
                stickListo = false
                -- if math.abs(ay) > math.abs(ax) then accion(ay < 0 and "arriba" or "abajo")
                -- else accion(ax < 0 and "izq" or "der") end
                -- MaximotOS: el .gptk tambien manda el stick como flechas: mismo filtro de eco
                local a, tecla
                if math.abs(ay) > math.abs(ax) then a, tecla = (ay < 0) and "arriba" or "abajo", (ay < 0) and "up" or "down"
                else a, tecla = (ax < 0) and "izq" or "der", (ax < 0) and "left" or "right" end
                if not NV.esEco(tecla, "control") then accion(a) end
            end
        end
    end
end

local rep = {dir = nil, t = 0}
local function direccionMantenida()
    local kb = love.keyboard.isDown
    if kb("up", "w") then return "arriba" elseif kb("down", "s") then return "abajo"
    elseif kb("left", "a") then return "izq" elseif kb("right", "d") then return "der" end
    for _, js in ipairs(NV.joys) do   -- MaximotOS: lista guardada (antes: love.joystick.getJoysticks() creaba una tabla cada cuadro)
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
    if estado ~= rep.estado then rep.estado = estado; rep.dir = d; rep.soltar = d ~= nil end
    if estado == "jugando" then return end
    if rep.soltar then
        if d then return end
        rep.soltar = false
    end
    if d ~= rep.dir then rep.dir = d; rep.t = 0.32; return end
    if not d then return end
    rep.t = rep.t - dt
    if rep.t <= 0 then
        rep.t = 0.09
        ultimo[d] = nil
        accion(d)
    end
end

-- ------------------------------------------------------------------ LOVE
function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(false)
    NV.revisarPads()   -- MaximotOS
    NV.crearFuente()   -- MaximotOS: letras pixel como fuente de imagen
    canvas = love.graphics.newCanvas(W, H)
    cargarSprites()
    cargarSonidos()
    cargarMusica()
    NV.arteNuevo(); NV.sonidosNuevos()   -- MaximotOS: mundo 6, armas y GLACIO
    cargarGuardado()
    love.audio.setVolume(save.sonido and 1 or 0)
    for m = 1, #MUNDOS do atlasDe(m) end
    menu.mapa = math.min(save.ultimo, save.abierto)
    tocarMusica("titulo")
    love.resize(love.graphics.getDimensions())
end

function love.resize(w, h)
    local s = math.min(w / W, h / H)
    -- escala = (s >= 1) and math.floor(s) or s  -- antes: solo saltos exactos (en 720 quedaba un cuadro de 600 con bordes negros)
    escala = s  -- MaximotOS: llena toda la pantalla (720 / 200 = 3.6)
    offX = math.floor((w - W * escala) / 2)
    offY = math.floor((h - H * escala) / 2)
end

-- MaximotOS: la fisica va en pasos fijos de 1/60 seg (igual que el verificador de niveles). Antes, con la
-- consola lenta (30 cuadros) los saltos quedaban 2 px mas bajos y se atoraba en las orillas.
NV.PASO = 1 / 60
function love.update(dt)
    dt = math.max(0, dt)
    -- con vsync el dt baila un poquito alrededor de 1/60, 1/30...: se redondea al paso
    local n = math.floor(dt / NV.PASO + 0.5)
    if n >= 1 and math.abs(dt - n * NV.PASO) < 0.002 then dt = n * NV.PASO end
    NV.acum = math.min((NV.acum or 0) + dt, 4 * NV.PASO)   -- mas lento que 15 cuadros: el juego va mas lento
    while NV.acum >= NV.PASO - 1e-6 do
        NV.acum = NV.acum - NV.PASO
        NV.paso(NV.PASO)
    end
end
function NV.paso(dt)
    NV.revisarPendientes()   -- MaximotOS: teclas Z/X que esperaban al control
    --[==[ antes: dt = math.min(dt, 1 / 20) (el paso cambiaba con los cuadros por segundo) ]==]
    tiempo = tiempo + dt
    temblor = math.max(0, temblor - dt)
    finEspera = math.max(0, finEspera - dt)
    stickMenus()
    repetirMenus(dt)
    if estado == "jugando" then
        leerEntrada()
        actualizarJuego(dt)
    elseif estado == "final" then
        run.finalT = (run.finalT or 0) + dt
    end
    if estado ~= "jugando" then
        for i = #flot, 1, -1 do
            local f = flot[i]
            f.vida = f.vida - dt; f.y = f.y - 18 * dt
            if f.vida <= 0 then table.remove(flot, i) end
        end
    end
end

-- ------------------------------------------------------------------ dibujo
--[==[ antes: panel plano
local function panel(x, y, w, h, borde)
    color(C.panel, 0.92)
    love.graphics.rectangle("fill", x, y, w, h)
    color(borde or C.oscuro)
    love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
end
]==]
-- MaximotOS: panel con sombra, brillo arriba y esquinas redondas
local function panel(x, y, w, h, borde)
    color(C.negro, 0.45); love.graphics.rectangle("fill", x + 1, y + 2, w, h)
    color(C.panel, 0.94); love.graphics.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
    color(borde or C.oscuro)
    love.graphics.rectangle("fill", x + 1, y, w - 2, 1); love.graphics.rectangle("fill", x + 1, y + h - 1, w - 2, 1)
    love.graphics.rectangle("fill", x, y + 1, 1, h - 2); love.graphics.rectangle("fill", x + w - 1, y + 1, 1, h - 2)
    color(C.blanco, 0.1); love.graphics.rectangle("fill", x + 1, y + 1, w - 2, 1)
end

local COL_BOTON = {A = C.verde, B = C.rojo, START = C.amarillo, ["L1/R1"] = C.azul, ["+"] = C.gris, X = C.azul}
-- MaximotOS: la lista de botones se mide una vez (antes creaba tablas nuevas cada cuadro)
NV.botCache = {}
-- MaximotOS: la lista de botones sale de un texto fijo ("A|JUGAR|B|MENU") y se guarda; antes era una tabla nueva cada cuadro
NV.listas = {}
function NV.bl(clave)
    local l = NV.listas[clave]
    if l then return l end
    l = {}
    local partes = {}
    for p in (clave .. "|"):gmatch("([^|]*)|") do partes[#partes + 1] = p end
    for k = 1, #partes - 1, 2 do l[#l + 1] = {partes[k], partes[k + 1]} end
    NV.listas[clave] = l
    return l
end
local function botones(lista, y)
    local cache = NV.botCache[lista]
    if not cache then
        local partes, ancho = {}, 0
        for k, b in ipairs(lista) do
            local wb, wt = textoAncho(b[1], 1) + 4, textoAncho(b[2], 1)
            partes[k] = {b[1], b[2], wb, wt}
            ancho = ancho + wb + 3 + wt + ((k > 1) and 9 or 0)
        end
        cache = {partes, ancho}
        NV.botCache[lista] = cache
    end
    local partes, ancho = cache[1], cache[2]
    color(C.negro, 0.5); love.graphics.rectangle("fill", math.floor((W - ancho) / 2) - 3, y - 2, ancho + 6, 11)
    local x = math.floor((W - ancho) / 2)
    for k, p in ipairs(partes) do
        if k > 1 then x = x + 9 end
        local cb = COL_BOTON[p[1]] or C.gris
        -- color({cb[1] * 0.5, cb[2] * 0.5, cb[3] * 0.5}); love.graphics.rectangle("fill", x, y, p[3], 8)   (antes)
        love.graphics.setColor(cb[1] * 0.5, cb[2] * 0.5, cb[3] * 0.5, 1); love.graphics.rectangle("fill", x, y, p[3], 8)   -- (3.0) sin tabla nueva por boton
        color(cb); love.graphics.rectangle("fill", x, y - 1, p[3], 8)
        texto(p[1], x + 2, y + 1, 1, C.fondo)
        x = x + p[3] + 3
        texto(p[2], x, y + 1, 1, C.blanco)
        x = x + p[4]
    end
end

local function letraSkin(id)
    local s = skinPorId(id) or SKINS[1]
    if s.id == "arcoiris" then return COLORES_ARCO[math.floor(tiempo * 8) % #COLORES_ARCO + 1] end
    return s.cuerpo
end

--[==[ antes: dibujo de 8x10 sin estirar
local function dibujarMaxi(x, y, cuadro, mira, letra, esc, idPers)
    esc = esc or 1
    -- local im = SPR_MAXI[letra or letraSkin(save.skin)][cuadro]
    local id = idPers or ((letra == nil) and save.skin or nil)
    local im = (id and SPR_PERS[id]) and SPR_PERS[id][cuadro] or SPR_MAXI[letra or letraSkin(save.skin)][cuadro]
    love.graphics.setColor(1, 1, 1, 1)
    if mira < 0 then
        love.graphics.draw(im, math.floor(x) + 8 * esc, math.floor(y), 0, -esc, esc)
    else
        love.graphics.draw(im, math.floor(x), math.floor(y), 0, esc, esc)
    end
end
]==]
-- MaximotOS: dibujo de 10x12; los pies quedan donde estaban antes. sx/sy = aplastar/estirar al saltar y caer
local function dibujarMaxi(x, y, cuadro, mira, letra, esc, idPers, sx, sy)
    esc = esc or 1
    local id = idPers or ((letra == nil) and save.skin or nil)
    local tabla = (id and SPR_PERS[id]) or SPR_MAXI[letra or letraSkin(save.skin)] or SPR_MAXI.a
    local im = tabla[cuadro] or tabla.quieto
    local px, py = math.floor(x) + 4 * esc, math.floor(y) + 10 * esc
    sx, sy = (sx or 1) * esc, (sy or 1) * esc
    if not love.graphics.getShader() then love.graphics.setColor(1, 1, 1, 1) end
    love.graphics.draw(im, px, py, 0, (mira < 0) and -sx or sx, sy, 5, 12)
end

-- ------------------------------------------------------------------ FONDOS con capas (MaximotOS)
-- Cada mundo pinta UNA vez su cielo y 2 capas (lejos y medio) en canvas de 256 de ancho que se repiten.
-- Antes se dibujaban de 30 a 100 figuras cada cuadro; ahora son 5 dibujos + unos brillitos.
NV.fondos = {}
local function capaRepetida(dibujo)   -- dibuja algo en x, x-256 y x+256 para que la capa se repita sin costura
    for _, d in ipairs({-256, 0, 256}) do dibujo(d) end
end
function NV.pintarCielo(m)
    local M = MUNDOS[m]
    local img = love.image.newImageData(2, H)
    local bandas = 12
    local bayer = {{0.125, 0.625}, {0.875, 0.375}}
    for y = 0, H - 1 do
        local t = y / (H - 1) * (bandas - 1)
        local lo = math.floor(t)
        for x = 0, 1 do
            local k = (t - lo > bayer[y % 2 + 1][x + 1]) and lo + 1 or lo
            local c = mezcla(M.cieloA, M.cieloB, k / (bandas - 1))
            img:setPixel(x, y, c[1], c[2], c[3], 1)
        end
    end
    local im = love.graphics.newImage(img)
    im:setWrap("repeat", "clamp")
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(im, love.graphics.newQuad(0, 0, W, H, 2, H), 0, 0)
    local g = love.graphics
    if m == 1 then        -- sol
        -- (abajo del titulo SALTABOT, para no taparlo)
        color(C.amarillo, 0.25); g.circle("fill", 168, 84, 16)
        color(C.amarillo, 0.5); g.circle("fill", 168, 84, 11)
        color({1, 0.98, 0.8}); g.circle("fill", 168, 84, 7)
    elseif m == 2 then    -- vetas de cristal en el fondo
        for k = 0, 40 do
            color((k % 3 == 0) and C.cian or C.morado, 0.18)
            g.rectangle("fill", (k * 53) % W, (k * 37) % H, 1, 1 + k % 3)
        end
    elseif m == 3 then    -- sol del atardecer
        color({1, 0.9, 0.6}, 0.35); g.circle("fill", 40, 150, 30)
        color({1, 0.95, 0.75}, 0.6); g.circle("fill", 40, 150, 18)
    elseif m == 4 then    -- humo rojo
        for k = 0, 5 do color(C.negro, 0.12); g.circle("fill", (k * 47) % W, 20 + (k * 29) % 60, 20 + k * 3) end
    elseif m == 5 then    -- estrellas y nebulosa
        -- nebulosa suave (circulos chicos con poquito color)
        for k = 0, 7 do
            color((k % 3 == 0) and C.rosa or C.morado, 0.06)
            g.circle("fill", 40 + k * 9, 60 + math.sin(k) * 12, 16 + (k % 3) * 5)
        end
        for k = 0, 5 do
            color(C.azul, 0.06)
            g.circle("fill", 130 + k * 8, 130 + math.cos(k) * 10, 14 + (k % 2) * 6)
        end
        for k = 0, 90 do
            local b = (k % 7 == 0) and 1 or 0.45
            color(C.blanco, b); g.rectangle("fill", (k * 67 + k * k) % W, (k * 41) % H, 1, 1)
        end
    elseif m == 6 then    -- MaximotOS GLACIAR: aurora y estrellitas
        for k = 0, 9 do
            color((k % 2 == 0) and C.verde or C.cian, 0.1)
            g.ellipse("fill", 10 + k * 20, 34 + math.sin(k * 0.9) * 10, 16, 6)
        end
        for k = 0, 30 do color(C.blanco, (k % 5 == 0) and 0.9 or 0.4); g.rectangle("fill", (k * 67 + k * k) % W, (k * 29) % 80, 1, 1) end
    end
end
function NV.pintarCapa(m, capa)
    local M = MUNDOS[m]
    local g = love.graphics
    if m == 1 then
        if capa == 1 then   -- montanas azules con nieve
            local col = mezcla(M.cieloB, {0.25, 0.45, 0.55}, 0.55)
            capaRepetida(function(d)
                for k = 0, 3 do
                    local x, alto = d + k * 64, 70 + (k % 2) * 22
                    color(col); g.polygon("fill", x - 40, H, x + 30, H - alto, x + 100, H)
                    color(C.blanco, 0.9); g.polygon("fill", x + 30, H - alto, x + 21, H - alto + 13, x + 39, H - alto + 13)
                    color(mezcla(col, {0, 0, 0}, 0.15)); g.polygon("fill", x + 30, H - alto, x + 100, H, x + 55, H)
                end
            end)
        else                -- colinas con arbolitos
            capaRepetida(function(d)
                for k = 0, 3 do
                    local x = d + k * 64 + 20
                    color(por(M.pasto, 0.7)); g.circle("fill", x, H + 8, 46 + (k % 2) * 10)
                    color(por(M.pasto, 0.85)); g.circle("fill", x - 10, H + 14, 40)
                    local ax = x + 10
                    local ay = H - 40 - (k % 2) * 10
                    color(M.tierraOsc); g.rectangle("fill", ax - 1, ay, 3, 10)
                    color(por(M.pasto, 0.55)); g.circle("fill", ax, ay - 2, 7)
                    color(por(M.pasto, 0.75)); g.circle("fill", ax - 2, ay - 4, 4)
                end
            end)
        end
    elseif m == 2 then
        if capa == 1 then   -- estalactitas y estalagmitas lejanas
            local col = mezcla(M.cieloB, {0.4, 0.3, 0.5}, 0.4)
            capaRepetida(function(d)
                for k = 0, 7 do
                    local x = d + k * 32
                    color(col)
                    g.polygon("fill", x, 0, x + 18, 0, x + 9, 40 + (k * 13) % 40)
                    g.polygon("fill", x + 6, H, x + 26, H, x + 16, H - 30 - (k * 17) % 50)
                end
            end)
        else                -- cristales que brillan
            capaRepetida(function(d)
                for k = 0, 3 do
                    local x = d + k * 64 + 10
                    local cc = (k % 2 == 0) and C.cian or C.rosa
                    color(por(cc, 0.45)); g.polygon("fill", x, H, x + 8, H - 46, x + 16, H)
                    color(por(cc, 0.65)); g.polygon("fill", x + 12, H, x + 22, H - 30, x + 30, H)
                    color(por(cc, 0.3)); g.polygon("fill", x - 10, H, x - 4, H - 24, x + 4, H)
                    color(cc, 0.5); g.rectangle("fill", x + 7, H - 40, 1, 20)
                end
            end)
        end
    elseif m == 3 then
        if capa == 1 then   -- bancos de nubes lejanas
            capaRepetida(function(d)
                local c1, c2 = mezcla(M.cieloB, C.blanco, 0.35), mezcla(M.cieloB, C.blanco, 0.6)
                for k = 0, 5 do
                    local x, y = d + k * 44, H - 24 - (k % 3) * 8
                    color(c1); g.circle("fill", x, y, 18); g.circle("fill", x + 22, y + 6, 15)
                    color(c2); g.circle("fill", x - 3, y - 5, 8)
                end
                color(c1); g.rectangle("fill", d, H - 20, 256, 20)
            end)
        else                -- islitas flotantes
            capaRepetida(function(d)
                -- (lejos y clarito, para que no parezca una plataforma de verdad)
                for k = 0, 1 do
                    local x, y = d + k * 128 + 40, 60 + k * 55
                    local tono = mezcla(M.cieloA, M.cieloB, 0.5)
                    color(mezcla(tono, M.tierraOsc, 0.25)); g.polygon("fill", x - 10, y, x + 10, y, x + 3, y + 9, x - 3, y + 8)
                    color(mezcla(tono, M.pasto, 0.3)); g.rectangle("fill", x - 10, y - 2, 20, 2)
                end
            end)
        end
    elseif m == 4 then
        if capa == 1 then   -- volcanes con lava
            capaRepetida(function(d)
                for k = 0, 1 do
                    local x = d + k * 128 + 20
                    local cima = H - 90 - k * 15
                    color(mezcla(M.cieloA, {0, 0, 0}, 0.2)); g.polygon("fill", x - 30, H, x + 40, cima, x + 60, cima, x + 130, H)
                    color(C.naranja, 0.85); g.rectangle("fill", x + 40, cima - 1, 20, 3)
                    color(C.naranja, 0.6); g.polygon("fill", x + 46, cima, x + 52, cima, x + 34, H, x + 26, H)
                    color(C.amarillo, 0.6); g.rectangle("fill", x + 46, cima, 6, 2)
                end
            end)
        else                -- picos de roca cerca
            capaRepetida(function(d)
                for k = 0, 5 do
                    local x = d + k * 44
                    color(M.ladrilloOsc); g.polygon("fill", x, H, x + 12, H - 40 - (k * 19) % 30, x + 26, H)
                    color(C.naranja, 0.5); g.rectangle("fill", x + 11, H - 24, 1, 10)
                end
            end)
        end
    elseif m == 6 then   -- MaximotOS GLACIAR
        if capa == 1 then   -- montanas de hielo lejanas
            local col = mezcla(M.cieloB, {0.55, 0.7, 0.9}, 0.5)
            capaRepetida(function(d)
                for k = 0, 3 do
                    local x, alto = d + k * 64, 80 + (k % 2) * 25
                    color(col); g.polygon("fill", x - 40, H, x + 30, H - alto, x + 100, H)
                    color(C.blanco, 0.95); g.polygon("fill", x + 30, H - alto, x + 18, H - alto + 18, x + 42, H - alto + 18)
                    color(mezcla(col, {0, 0, 0.2}, 0.2)); g.polygon("fill", x + 30, H - alto, x + 100, H, x + 55, H)
                end
            end)
        else                -- pinos nevados
            capaRepetida(function(d)
                for k = 0, 4 do
                    local x = d + k * 52 + 14
                    local y = H - 20 - (k % 2) * 8
                    color(C.blanco, 0.8); g.rectangle("fill", x - 30, H - 14, 60, 14)
                    color({0.15, 0.38, 0.42}); g.polygon("fill", x - 9, y, x, y - 26, x + 9, y)
                    g.polygon("fill", x - 7, y - 12, x, y - 34, x + 7, y - 12)
                    color(C.blanco); g.polygon("fill", x - 3, y - 26, x, y - 34, x + 3, y - 26)
                    color(M.tierraOsc); g.rectangle("fill", x - 1, y, 3, 5)
                end
            end)
        end
    else
        if capa == 1 then   -- planeta con anillo y una luna
            capaRepetida(function(d)
                local x = d + 90
                color(C.morado); g.circle("fill", x, 60, 26)
                color(C.rosa, 0.6); g.circle("fill", x - 7, 53, 17)
                color(C.blanco, 0.35); g.circle("fill", x - 12, 48, 6)
                color(C.amarillo, 0.75); g.ellipse("line", x, 60, 42, 8)
                color(PAL.l); g.circle("fill", d + 210, 130, 8)
                color(C.gris); g.circle("fill", d + 213, 127, 2); g.circle("fill", d + 207, 133, 1.5); g.circle("fill", d + 213, 134, 1)
                color(C.negro, 0.2); g.circle("fill", d + 213, 132, 7)
            end)
        else                -- asteroides
            capaRepetida(function(d)
                for k = 0, 3 do
                    local x, y = d + k * 64 + 20, 40 + (k * 53) % 120
                    color({0.3, 0.28, 0.4}); g.polygon("fill", x, y, x + 8, y - 4, x + 14, y + 2, x + 9, y + 9, x + 1, y + 7)
                    color({0.45, 0.42, 0.55}); g.rectangle("fill", x + 3, y - 1, 3, 2)
                end
            end)
        end
    end
end
function NV.fondoDe(m)
    local F = NV.fondos[m]
    if F then return F end
    F = {}
    love.graphics.push("all")
    love.graphics.origin()
    love.graphics.setShader()
    F.cielo = love.graphics.newCanvas(W, H)
    love.graphics.setCanvas(F.cielo); love.graphics.clear(0, 0, 0, 0)
    NV.pintarCielo(m)
    F.lejos = love.graphics.newCanvas(256, H)
    love.graphics.setCanvas(F.lejos); love.graphics.clear(0, 0, 0, 0)
    NV.pintarCapa(m, 1)
    F.medio = love.graphics.newCanvas(256, H)
    love.graphics.setCanvas(F.medio); love.graphics.clear(0, 0, 0, 0)
    NV.pintarCapa(m, 2)
    love.graphics.pop()
    for _, cv in pairs(F) do cv:setFilter("nearest", "nearest") end
    NV.fondos[m] = F
    return F
end
function NV.capa(cv, desplaza, y)
    local o = math.floor(desplaza) % 256
    love.graphics.draw(cv, -o, y)
    love.graphics.draw(cv, 256 - o, y)
end
-- dy: que tanto subiste en un nivel vertical (las capas bajan un poquito)
local function dibujarFondo(m, desplaza, dy)
    local F = NV.fondoDe(m)
    dy = math.floor(dy or 0)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(F.cielo, 0, 0)
    NV.capa(F.lejos, desplaza * 0.12, math.floor(dy * 0.5))
    NV.capa(F.medio, desplaza * 0.3, dy)
    -- lo unico que se mueve solo: pocos puntitos
    local g = love.graphics
    if m == 1 or m == 3 then   -- nubes que pasan
        for k = 0, 2 do
            local x = (k * 90 - desplaza * 0.2 - tiempo * 4) % 300 - 50
            local y = 22 + k * 17 + ((m == 3) and 20 or 0)
            color(C.blanco, 0.55); g.rectangle("fill", x, y, 30, 5); g.rectangle("fill", x + 6, y - 3, 14, 3)
        end
    elseif m == 2 then          -- motas de luz
        for k = 1, 8 do
            color((k % 2 == 0) and C.cian or C.rosa, 0.35 + 0.3 * math.sin(tiempo * 2 + k))
            g.rectangle("fill", (k * 37 - desplaza * 0.5) % W, 50 + (k * 23 + math.sin(tiempo + k) * 6) % 100, 1, 1)
        end
    elseif m == 4 then          -- chispas de lava que suben
        for k = 0, 11 do
            local y = H - ((tiempo * (20 + k % 5 * 6) + k * 23) % H)
            color((k % 2 == 0) and C.naranja or C.amarillo, 0.75)
            g.rectangle("fill", (k * 37 - desplaza * 0.6) % W, y, 1, 1)
        end
    elseif m == 6 then          -- MaximotOS GLACIAR: copos de nieve que caen
        for k = 0, 13 do
            local y = (tiempo * (12 + k % 4 * 5) + k * 29) % H
            local x = (k * 41 - desplaza * 0.4 + math.sin(tiempo * 1.5 + k) * 5) % W
            color(C.blanco, 0.8); g.rectangle("fill", x, y, (k % 3 == 0) and 2 or 1, (k % 3 == 0) and 2 or 1)
        end
    else                        -- estrellas que titilan y una estrella fugaz
        for k = 0, 6 do
            color(C.blanco, 0.5 + 0.5 * math.sin(tiempo * 3 + k * 2))
            g.rectangle("fill", (k * 61 - desplaza * 0.05) % W, (k * 43) % 150 + 5, 1, 1)
        end
        local fx = (tiempo * 120) % 600 - 100
        local fy = 20 + (math.floor(tiempo / 5) * 37) % 60
        color(C.blanco, 0.9); g.rectangle("fill", fx, fy, 2, 1)
        color(C.cian, 0.4); g.rectangle("fill", fx - 12, fy, 12, 1)
    end
end

--[==[ antes: el fondo se dibujaba figura por figura cada cuadro
local function dibujarFondo(m, desplaza)
    local M = MUNDOS[m]
    for i = 0, 9 do
        local f = i / 9
        love.graphics.setColor(M.cieloA[1] + (M.cieloB[1] - M.cieloA[1]) * f, M.cieloA[2] + (M.cieloB[2] - M.cieloA[2]) * f,
            M.cieloA[3] + (M.cieloB[3] - M.cieloA[3]) * f)
        love.graphics.rectangle("fill", 0, i * 20, W, 20)
    end
    local px = desplaza * 0.3
    if m == 1 then
        -- colinas lejanas
        for k = 0, 6 do
            local x = (k * 70 - px) % 420 - 60
            color(M.pasto, 0.45); love.graphics.circle("fill", x, 190, 52)
            color(M.pastoClaro, 0.3); love.graphics.circle("fill", x + 35, 200, 40)
        end
        for k = 0, 4 do
            local x = (k * 95 - px * 0.5) % 480 - 40
            color(C.blanco, 0.85)
            love.graphics.rectangle("fill", x, 30 + (k % 3) * 14, 26, 6)
            love.graphics.rectangle("fill", x + 5, 26 + (k % 3) * 14, 14, 4)
        end
    elseif m == 2 then
        -- cristales y estalactitas al fondo
        for k = 0, 9 do
            local x = (k * 45 - px) % 450 - 20
            color(M.ladrilloOsc, 0.7)
            love.graphics.polygon("fill", x, 30, x + 14, 30, x + 7, 52 + (k % 3) * 12)
            color(C.morado, 0.35)
            love.graphics.polygon("fill", x + 20, 200, x + 30, 150 - (k % 4) * 10, x + 40, 200)
        end
        for k = 0, 14 do
            local x = (k * 37 - px * 0.6) % 520 - 20
            color((k % 2 == 0) and C.cian or C.rosa, 0.25 + 0.2 * math.sin(tiempo * 2 + k))
            love.graphics.rectangle("fill", x, 60 + (k * 23) % 90, 2, 2)
        end
    elseif m == 4 then
        -- MaximotOS: volcanes al fondo y chispas de lava que suben
        for k = 0, 4 do
            local x = (k * 110 - px) % 550 - 60
            color(M.ladrilloOsc, 0.8)
            love.graphics.polygon("fill", x, 200, x + 45, 110 + (k % 2) * 20, x + 60, 110 + (k % 2) * 20, x + 105, 200)
            color(C.naranja, 0.5 + 0.3 * math.sin(tiempo * 3 + k))
            love.graphics.rectangle("fill", x + 45, 108 + (k % 2) * 20, 15, 3)
        end
        for k = 0, 30 do
            local x = (k * 37 - px * 0.6) % 420 - 10
            local y = 200 - ((tiempo * (20 + k % 5 * 6) + k * 23) % 200)
            color((k % 2 == 0) and C.naranja or C.amarillo, 0.6)
            love.graphics.rectangle("fill", x, y, 1, 1)
        end
    elseif m == 5 then
        -- MaximotOS: estrellas, un planeta con anillo y estrellas fugaces
        for k = 0, 50 do
            local x = (k * 53 - px * 0.2) % 420 - 10
            color(C.blanco, 0.3 + 0.3 * math.sin(tiempo * 2 + k))
            love.graphics.rectangle("fill", x, (k * 31) % 190, 1, 1)
        end
        local x = (150 - px * 0.15) % 320 - 60
        color(C.morado, 0.8); love.graphics.circle("fill", x, 60, 26)
        color(C.rosa, 0.5); love.graphics.circle("fill", x - 6, 54, 18)
        color(C.amarillo, 0.7); love.graphics.ellipse("line", x, 60, 42, 8)
        local fx = (tiempo * 120) % 600 - 100
        color(C.blanco, 0.9); love.graphics.rectangle("fill", fx, 20 + (math.floor(tiempo / 5) * 37) % 60, 2, 1)
        color(C.cian, 0.4); love.graphics.line(fx, 20.5 + (math.floor(tiempo / 5) * 37) % 60, fx - 14, 20.5 + (math.floor(tiempo / 5) * 37) % 60)
    else
        -- nubes grandes
        for k = 0, 5 do
            local x = (k * 80 - px) % 480 - 60
            local y = 40 + (k % 3) * 45
            color(C.blanco, 0.55)
            love.graphics.circle("fill", x, y, 14)
            love.graphics.circle("fill", x + 14, y - 5, 16)
            love.graphics.circle("fill", x + 30, y, 12)
            love.graphics.rectangle("fill", x - 2, y, 34, 10)
        end
    end
end

]==]

--[==[ antes: se buscaba el dibujo de cada bloque visible cada cuadro (ahora va en un SpriteBatch, ver NV.lote)
local function quadDe(ch, c, r)
    if ch == "#" then
        if esSolido(tileEn(c, r - 1)) then return "tierra" end
        return "pasto"
    elseif ch == "B" then return "ladrillo"
    elseif ch == "C" or ch == "X" or ch == "Y" then return "cristal"
    elseif ch == "c" then return "usado"
    elseif ch == "=" then return "plataforma"
    elseif ch == "^" then return "pinchos"
    elseif ch == "S" then return "resorte"
    elseif ch == "~" then return (math.floor(tiempo * 3) % 2 == 0) and "lava1" or "lava2"
    elseif ch == "o" then return (math.floor(tiempo * 5) % 2 == 0) and "chispa1" or "chispa2"
    elseif ch == "G" then return "gema"
    -- MaximotOS: bloques nuevos
    elseif ch == "D" then return (nivel.frag and nivel.frag[r * 1000 + c]) and "fragil2" or "fragil"
    elseif ch == "E" then return "rompible"
    elseif ch == ">" then return (math.floor(tiempo * 8) % 2 == 0) and "cintaA" or "cintaB"
    elseif ch == "<" then return (math.floor(tiempo * 8) % 2 == 0) and "cintaIA" or "cintaIB"
    elseif ch == "I" then return (nivel.botonOn and nivel.botonOn[r * 1000 + c]) and "botonOn" or "boton"
    elseif ch == "L" then return "rojo"
    elseif ch == "l" then return "rojoF"
    elseif ch == "J" then return "azul"
    elseif ch == "j" then return "azulF"
    elseif ch == "O" then return "candado"
    elseif ch == "t" then return "tele"
    end
    return nil
end

]==]

--[==[ antes: dibujarNivel con cada bloque, enemigo y particula como llamada aparte (600-1000 llamadas por cuadro)
local function dibujarNivel()
    local cx = math.floor(cam)
    local cy = math.floor(NV.camY or 0)   -- MaximotOS: camara vertical
    dibujarFondo(nivel.mundo, cx)
    love.graphics.push()
    if temblor > 0 then love.graphics.translate(rnd(-2, 2), rnd(-1, 1)) end
    -- love.graphics.translate(-cx, 0)
    love.graphics.translate(-cx, -cy)
    local A = atlasDe(nivel.mundo)
    local c1 = math.max(1, math.floor(cx / T))
    local c2 = math.min(nivel.ancho, c1 + math.ceil(W / T) + 1)
    local f1 = math.max(1, math.floor(cy / T) + 1)          -- MaximotOS: solo las filas que se ven
    local f2 = math.min(FILAS, f1 + math.ceil(H / T) + 1)
    local yaTiene = save.niveles[nivel.indice].gemas
    -- for r = 1, FILAS do
    for r = f1, f2 do
        for c = c1, c2 do
            local ch = nivel.mapa[r][c]
            local q = quadDe(ch, c, r)
            if q then
                if ch == "G" then
                    local k = nivel.gemaEn[r * 1000 + c]
                    love.graphics.setColor(1, 1, 1, (k and yaTiene[k]) and 0.4 or 1)
                    love.graphics.draw(A.img, A.q[q], (c - 1) * T, (r - 1) * T + math.floor(math.sin(tiempo * 3 + c) * 1.5))
                else
                    love.graphics.setColor(1, 1, 1, 1)
                    love.graphics.draw(A.img, A.q[q], (c - 1) * T, (r - 1) * T)
                end
            end
        end
    end
    -- brillo de los cristales
    local brillo = (tiempo * 0.7) % 1
    if brillo < 0.2 then
        love.graphics.setColor(1, 1, 1, 0.5 - brillo * 2.5)
        -- for r = 1, FILAS do
        for r = f1, f2 do
            for c = c1, c2 do
                local ch = nivel.mapa[r][c]
                if ch == "C" or ch == "X" or ch == "Y" then love.graphics.rectangle("fill", (c - 1) * T + 1, (r - 1) * T + 1, T - 2, T - 2) end
            end
        end
    end
    -- antenas (guardan el avance)
    for _, k in ipairs(nivel.checks) do
        color(C.gris); love.graphics.rectangle("fill", k.x + 4, k.y - 10, 2, 20)
        color(C.oscuro); love.graphics.rectangle("fill", k.x + 2, k.y + 8, 6, 2)
        local on = k.activo
        color(on and C.verde or C.rojo, (on and math.floor(tiempo * 4) % 2 == 0) and 0.6 or 1)
        love.graphics.circle("fill", k.x + 5, k.y - 12, 3)
        if on then
            color(C.verde, 0.4)
            love.graphics.circle("line", k.x + 5, k.y - 12, 5 + (tiempo * 8) % 4)
        end
    end
    -- portal
    if nivel.portal then
        local p = nivel.portal
        local pcx, pcy = p.x + 5, p.y + 10
        local cerrado = NV.portalCerrado()   -- MaximotOS: gris hasta juntar las baterias
        for k = 1, 6 do
            -- color(ARCOIRIS[(k + math.floor(tiempo * 8)) % 6 + 1])
            color(cerrado and ((k % 2 == 0) and C.gris or C.oscuro) or ARCOIRIS[(k + math.floor(tiempo * 8)) % 6 + 1])
            love.graphics.ellipse("line", pcx, pcy, 2 + k * 1.2, 4 + k * 1.6)
        end
        color(C.blanco, 0.5 + 0.4 * math.sin(tiempo * 6))
        love.graphics.ellipse("fill", pcx, pcy, 2, 4)
        if cerrado then
            -- local s = (run.baterias or 0) .. "/" .. (nivel.totalBat or 0)   (antes)
            local s = V3.batTxt()   -- (3.0)
            texto(s, pcx - math.floor(textoAncho(s) / 2), p.y - 12, 1, C.amarillo)
        end
    end
    NV.dibujarMundo()   -- MaximotOS: plataformas que se mueven, pedazos que caen, teletransportes
    -- MaximotOS: puerta al tesoro (sale del bloque invisible)
    if nivel.puertaTesoro then
        local p = nivel.puertaTesoro
        color(C.marron); love.graphics.rectangle("fill", p.x, p.y, p.w, p.h)
        color(C.amarillo); love.graphics.rectangle("line", p.x + 0.5, p.y + 0.5, p.w - 1, p.h - 1)
        love.graphics.rectangle("fill", p.x + 6, p.y + 10, 2, 2)
        color(C.blanco, 0.5 + 0.5 * math.sin(tiempo * 6)); love.graphics.rectangle("fill", p.x + 4, p.y - 4, 2, 2)
    end
    -- MaximotOS: puerta secreta dorada (se ve solo de cerca)
    if nivel.puertaSecreta then
        local p = nivel.puertaSecreta
        -- local cerca = math.max(0, 1 - math.abs(j.x - p.x) / 70)
        local cerca = math.max(0, 1 - math.abs(j.x - p.x) / 45)
        if cerca > 0 then
            local pcx, pcy = p.x + 5, p.y + 10
            for k = 1, 5 do
                color(({C.amarillo, C.blanco, C.naranja or C.amarillo, C.amarillo, C.blanco})[(k + math.floor(tiempo * 10)) % 5 + 1], cerca)
                love.graphics.rectangle("line", pcx - 1 - k, pcy - 3 - k * 1.4, 2 + k * 2, 6 + k * 2.8)
            end
            color(C.amarillo, cerca * (0.5 + 0.4 * math.sin(tiempo * 8)))
            love.graphics.rectangle("fill", pcx - 2, pcy - 5, 4, 10)
        end
    end
    -- enemigos y objetos
    love.graphics.setColor(1, 1, 1, 1)
    for _, e in ipairs(ents) do
        local x, y = math.floor(e.x), math.floor(e.y)
        if e.tipo == "gota" then
            love.graphics.draw((math.floor(tiempo * 4) % 2 == 0) and SPR.gota1 or SPR.gota2, x, y)
        elseif e.tipo == "erizo" then
            local im = (math.floor(tiempo * 5) % 2 == 0) and SPR.erizo1 or SPR.erizo2
            if e.dir < 0 then love.graphics.draw(im, x + 8, y, 0, -1, 1) else love.graphics.draw(im, x, y) end
        elseif e.tipo == "dron" then
            love.graphics.draw((math.floor(tiempo * 12) % 2 == 0) and SPR.dron1 or SPR.dron2, x, y - 1)
        elseif e.tipo == "murcielago" then
            local a = math.floor(tiempo * 10) % 2 == 0
            if nivel.mundo == 5 then love.graphics.draw(a and SPR.platillo1 or SPR.platillo2, x, y)
            else love.graphics.draw(a and SPR.murci1 or SPR.murci2, x, y) end
        elseif e.tipo == "rana" then
            love.graphics.draw(e.suelo and SPR.rana1 or SPR.rana2, x, y)
        elseif e.tipo == "fuego" and not e.oculto then
            love.graphics.draw(SPR.fuego, x, y)
            color(C.naranja, 0.5); love.graphics.rectangle("fill", x + 2, y + 6, 2, 3)
            love.graphics.setColor(1, 1, 1, 1)
        elseif e.tipo == "meteoro" then
            color(C.amarillo, 0.5); love.graphics.rectangle("fill", x + 2, y - 6, 2, 6)
            color(C.naranja); love.graphics.circle("fill", x + 3, y + 3, 3.5)
            color(C.rojo); love.graphics.circle("fill", x + 3, y + 4, 1.5)
            love.graphics.setColor(1, 1, 1, 1)
        elseif e.tipo == "item" then
            -- love.graphics.draw((e.clase == "propulsor") and SPR.propulsor or SPR.escudo, x, y)
            if e.clase == "regalo" then   -- estrella grande que brilla
                color(ARCOIRIS[math.floor(tiempo * 10) % #ARCOIRIS + 1], 0.6)
                love.graphics.circle("fill", x + 3.5, y + 3.5, 7 + math.sin(tiempo * 6))
                love.graphics.setColor(1, 1, 1, 1)
                love.graphics.draw(SPR.estrella, x, y - math.abs(math.sin(tiempo * 4)) * 3)
            else
                love.graphics.draw(SPR[e.clase] or SPR.escudo, x, y)
            end
        elseif e.tipo == "onda" then
            color(C.amarillo); love.graphics.rectangle("fill", x, y + 2, e.w, e.h - 2)
            color(C.blanco); love.graphics.rectangle("fill", x + 2, y, e.w - 4, 2)
            love.graphics.setColor(1, 1, 1, 1)
        elseif e.tipo == "jefe" then
            local im = (e.hp <= 1) and SPR.voltioEnojado or SPR.voltio
            local tiembla = (e.fase == "prepara") and rnd(-1, 1) or 0
            if e.inv > 0 and math.floor(tiempo * 16) % 2 == 0 then love.graphics.setColor(1, 1, 1, 0.4) end
            love.graphics.draw(im, x - 1 + tiembla, y - 2)
            love.graphics.setColor(1, 1, 1, 1)
            if e.fase == "aturdido" then
                for k = 0, 2 do
                    color(C.amarillo)
                    love.graphics.rectangle("fill", x + 8 + math.cos(tiempo * 6 + k * 2.1) * 9, y - 6 + math.sin(tiempo * 6 + k * 2.1) * 2, 2, 2)
                end
                love.graphics.setColor(1, 1, 1, 1)
            end
        else
            NV.dibujarEnt(e, x, y)   -- MaximotOS: enemigos nuevos
        end
    end
    -- MAXI
    if not (j.inv > 0 and not j.muerto and math.floor(tiempo * 14) % 2 == 0) then
        local cuadro = "quieto"
        if j.muerto or not j.suelo then cuadro = "salto"
        elseif math.abs(j.vx) > 5 then
            cuadro = (math.floor(tiempo * (math.abs(j.vx) > 90 and 14 or 9)) % 2 == 0) and "paso1" or "paso2"
        end
        if j.poder == "propulsor" then
            color(C.gris); love.graphics.rectangle("fill", j.x + ((j.mira > 0) and -2 or 6), j.y + 5, 2, 4)
            if not j.suelo then
                color((math.floor(tiempo * 20) % 2 == 0) and C.amarillo or C.naranja)
                love.graphics.rectangle("fill", j.x + ((j.mira > 0) and -2 or 6), j.y + 9, 2, 2)
            end
        end
        if (j.estrella or 0) > 0 then   -- MaximotOS: brillo arcoiris
            color(ARCOIRIS[math.floor(tiempo * 16) % #ARCOIRIS + 1], 0.8)
            love.graphics.rectangle("fill", j.x - 2, j.y - 2, j.w + 4, j.h + 3)
        end
        dibujarMaxi(j.x - 1, j.y - 1, cuadro, j.mira)
        if (j.zapatos or 0) > 0 then
            color(C.rojo); love.graphics.rectangle("fill", j.x - 1, j.y + j.h - 1, j.w + 2, 2)
        end
        if (j.paraguas or 0) > 0 then
            color(C.rosa); love.graphics.rectangle("fill", j.x - 3, j.y - 6, j.w + 6, 2)
            love.graphics.rectangle("fill", j.x - 1, j.y - 8, j.w + 2, 2)
            color(C.marron); love.graphics.rectangle("fill", j.x + 3, j.y - 4, 1, 4)
        end
        if (j.trajeFuego or 0) > 0 or j.lava then
            color(C.naranja, 0.35 + 0.25 * math.sin(tiempo * 12)); love.graphics.rectangle("line", j.x - 1.5, j.y - 1.5, j.w + 3, j.h + 3)
        end
        if (j.jetT or 0) > 0 then
            color(C.gris); love.graphics.rectangle("fill", j.x + ((j.mira > 0) and -3 or 7), j.y + 2, 3, 5)
            if not j.suelo then
                color((math.floor(tiempo * 20) % 2 == 0) and C.amarillo or C.naranja)
                love.graphics.rectangle("fill", j.x + ((j.mira > 0) and -3 or 7), j.y + 7, 3, 3)
            end
        end
        if (j.iman or 0) > 0 then
            color(C.rojo, 0.35 + 0.2 * math.sin(tiempo * 10))
            love.graphics.circle("line", j.x + 3, j.y + 4, 14 + (tiempo * 20) % 6)
        end
        if j.escudo then
            color(C.cian, 0.5 + 0.3 * math.sin(tiempo * 8))
            love.graphics.circle("line", j.x + 3, j.y + 4, 8)
        end
    end
    -- particulas y textos
    for _, p in ipairs(parts) do
        color(p.col, math.min(1, p.vida * 3))
        love.graphics.rectangle("fill", math.floor(p.x), math.floor(p.y), 1, 1)
    end
    for _, f in ipairs(flot) do
        texto(f.s, f.x + 1, f.y + 1, 1, C.negro, math.min(1, f.vida * 2) * 0.8)
        texto(f.s, f.x, f.y, 1, f.col, math.min(1, f.vida * 2))
    end
    NV.dibujarFrente(cx, cy)   -- MaximotOS: derrumbe / ola de lava / lava que sube
    love.graphics.pop()
    -- MaximotOS: rayitas de viento
    if nivel.truco == "viento" and (nivel.vientoDir or 0) ~= 0 then
        color(C.blanco, 0.55)
        for k = 1, 16 do
            local x = ((k * 53 + tiempo * 160 * nivel.vientoDir) % (W + 40)) - 20
            local y = (k * 37) % (H - 20) + 14
            love.graphics.rectangle("fill", x, y, 8 + (k % 3) * 3, 1)
        end
    end
    -- MaximotOS: de noche solo ves cerca de ti
    -- if nivel.truco == "noche" then
    if nivel.truco == "noche" and not j.ve then   -- el personaje NOCHE ve en la oscuridad
        if not LUZ then
            local R = 120
            local d = love.image.newImageData(R * 2, R * 2)
            d:mapPixel(function(x, y)
                local dist = math.sqrt((x - R) ^ 2 + (y - R) ^ 2)
                return 0.02, 0.02, 0.08, math.max(0, math.min(1, (dist - 42) / 38)) * 0.93
            end)
            LUZ = love.graphics.newImage(d)
        end
        -- local lx, ly = math.floor(j.x + 3 - cx) - 120, math.floor(j.y + 4) - 120
        local lx, ly = math.floor(j.x + 3 - cx) - 120, math.floor(j.y + 4 - cy) - 120
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(LUZ, lx, ly)
        love.graphics.setColor(0.02, 0.02, 0.08, 0.93)
        if ly > 0 then love.graphics.rectangle("fill", 0, 0, W, ly) end
        if ly + 240 < H then love.graphics.rectangle("fill", 0, ly + 240, W, H - ly - 240) end
        if lx > 0 then love.graphics.rectangle("fill", 0, ly, lx, 240) end
        if lx + 240 < W then love.graphics.rectangle("fill", lx + 240, ly, W - lx - 240, 240) end
    end
    -- MaximotOS: en el agua todo se ve azul con burbujas
    if nivel.truco == "agua" then
        color(C.azul, 0.22); love.graphics.rectangle("fill", 0, 0, W, H)
        color(C.blanco, 0.5)
        for k = 1, 10 do
            love.graphics.circle("line", (k * 41 + math.sin(tiempo + k) * 6) % W, H - ((tiempo * 25 + k * 53) % H), 1.5)
        end
    end
end

]==]
-- ------------------------------------------------------------------ BLOQUES en un SpriteBatch (MaximotOS)
-- Todo el nivel va en UN SpriteBatch (un lugar fijo por casilla). Cada cuadro se dibuja solo el pedazo que se
-- ve (setDrawRange) en una llamada. Cuando un bloque cambia (se rompe, se abre, se cae) se cambia solo esa
-- casilla con NV.tc(c, r). Las chispas, la lava, las cintas y las gemas se animan aparte (son pocas).
NV.lote = {}
NV.ANIM = {o = true, ["~"] = true, [">"] = true, ["<"] = true, G = true, C = true, X = true, Y = true}
NV.CHISPAS = {"chispa1", "chispa2", "chispa3", "chispa4"}
function NV.quadCelda(ch, c, r)
    if ch == "#" then
        if r > 1 and not esSolido(tileEn(c, r - 1)) then   -- arriba hay aire: pasto (con orillas redondas)
            local iz, de = not esSolido(tileEn(c - 1, r)), not esSolido(tileEn(c + 1, r))
            if iz and de then return "pastoID" elseif iz then return "pastoI" elseif de then return "pastoD" end
            local v = (c * 7 + r * 3) % 5
            return (v == 0) and "pasto2" or ((v == 3) and "pasto3" or "pasto")
        end
        if r < FILAS and not esSolido(tileEn(c, r + 1)) then return "techo" end
        local v = (c * 13 + r * 7) % 7
        return (v == 0) and "tierra2" or ((v == 4) and "tierra3" or "tierra")
    elseif ch == "B" then return "ladrillo"
    elseif ch == "C" or ch == "X" or ch == "Y" then return "cristal"
    elseif ch == "c" then return "usado"
    elseif ch == "=" then
        local iz, de = tileEn(c - 1, r) ~= "=", tileEn(c + 1, r) ~= "="
        if iz and not de then return "plataformaI" elseif de and not iz then return "plataformaD" end
        return "plataforma"
    elseif ch == "^" then return "pinchos"
    elseif ch == "S" then return "resorte"
    elseif ch == "D" then return (nivel.frag and nivel.frag[r * 1000 + c]) and "fragil2" or "fragil"
    elseif ch == "E" then return "rompible"
    elseif ch == "I" then return (nivel.botonOn and nivel.botonOn[r * 1000 + c]) and "botonOn" or "boton"
    elseif ch == "L" then return "rojo"
    elseif ch == "l" then return "rojoF"
    elseif ch == "J" then return "azul"
    elseif ch == "j" then return "azulF"
    elseif ch == "O" then return "candado"
    elseif ch == "t" then return "tele"
    end
    return nil
end
function NV.construirLote()
    local L = NV.lote
    local A = atlasDe(nivel.mundo)
    if L.sb then L.sb:release(); L.sb = nil end
    local ancho, filas = nivel.ancho, FILAS
    L.sb = love.graphics.newSpriteBatch(A.img, ancho * filas, "dynamic")
    L.A, L.niv, L.mapa, L.mundo, L.filas, L.ancho = A, nivel, nivel.mapa, nivel.mundo, filas, ancho
    L.vert = nivel.vertical and true or false
    L.qv = A.q.tierra
    L.anim = {}
    local m, sb = nivel.mapa, L.sb
    local function una(c, r)
        local ch = m[r][c]
        local q = NV.quadCelda(ch, c, r)
        if q then sb:add(A.q[q], (c - 1) * T, (r - 1) * T) else sb:add(L.qv, 0, 0, 0, 0, 0) end
        if NV.ANIM[ch] then
            local k = L.vert and r or c
            local b = L.anim[k]
            if not b then b = {}; L.anim[k] = b end
            b[#b + 1] = r * 1024 + c
        end
    end
    if L.vert then
        for r = 1, filas do for c = 1, ancho do una(c, r) end end
    else
        for c = 1, ancho do for r = 1, filas do una(c, r) end end
    end
    L.cambios = 0
end
function NV.loteViejo()
    local L = NV.lote
    return not L.sb or L.niv ~= nivel or L.mapa ~= nivel.mapa or L.filas ~= FILAS or L.mundo ~= nivel.mundo
end
function NV.ponerCelda(c, r)
    local L = NV.lote
    if c < 1 or c > L.ancho or r < 1 or r > L.filas then return end
    local q = NV.quadCelda(nivel.mapa[r][c], c, r)
    local id = L.vert and ((r - 1) * L.ancho + c) or ((c - 1) * L.filas + r)
    if q then L.sb:set(id, L.A.q[q], (c - 1) * T, (r - 1) * T) else L.sb:set(id, L.qv, 0, 0, 0, 0, 0) end
end
-- un bloque cambio: se rehace esa casilla y sus vecinas (el pasto y las orillas dependen de las vecinas)
function NV.tc(c, r)
    if NV.loteViejo() then return end   -- se rehace todo al dibujar
    for rr = r - 1, r + 1 do for cc = c - 1, c + 1 do NV.ponerCelda(cc, rr) end end
    NV.lote.cambios = (NV.lote.cambios or 0) + 1
end
function NV.dibujarBloques(cx, cy)
    if NV.loteViejo() then NV.construirLote() end
    local L = NV.lote
    local c1 = math.max(1, math.floor(cx / T))
    local c2 = math.min(L.ancho, math.floor((cx + W) / T) + 2)
    local f1 = math.max(1, math.floor(cy / T))
    local f2 = math.min(L.filas, math.floor((cy + H) / T) + 2)
    if L.vert then L.sb:setDrawRange((f1 - 1) * L.ancho + 1, (f2 - f1 + 1) * L.ancho)
    else L.sb:setDrawRange((c1 - 1) * L.filas + 1, (c2 - c1 + 1) * L.filas) end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(L.sb)
    -- lo que se anima
    local A, m = L.A, nivel.mapa
    local fr = math.floor(tiempo * 9)
    local lava = math.floor(tiempo * 3) % 2 == 0
    local cinta = math.floor(tiempo * 8) % 2 == 0
    local yaTiene = save.niveles[nivel.indice].gemas
    local brillo = (tiempo * 0.7) % 1 < 0.12
    local k1, k2 = c1, c2
    if L.vert then k1, k2 = f1, f2 end
    local dib, q = love.graphics.draw, A.q
    for k = k1, k2 do
        local b = L.anim[k]
        if b then
            for i = 1, #b do
                local cel = b[i]
                local r = math.floor(cel / 1024)
                local c = cel - r * 1024
                if r >= f1 and r <= f2 and c >= c1 and c <= c2 then
                    local ch = m[r][c]
                    local x, y = (c - 1) * T, (r - 1) * T
                    if ch == "o" then dib(A.img, q[NV.CHISPAS[(fr + c) % 4 + 1]], x, y)
                    elseif ch == "~" then
                        if r > 1 and m[r - 1][c] == "~" then dib(A.img, lava and q.lavaIn1 or q.lavaIn2, x, y)
                        else dib(A.img, lava and q.lava1 or q.lava2, x, y) end
                    elseif ch == ">" then dib(A.img, cinta and q.cintaA or q.cintaB, x, y)
                    elseif ch == "<" then dib(A.img, cinta and q.cintaIA or q.cintaIB, x, y)
                    elseif ch == "G" then
                        local kk = nivel.gemaEn[r * 1000 + c]
                        love.graphics.setColor(1, 1, 1, (kk and yaTiene[kk]) and 0.45 or 1)
                        dib(A.img, ((tiempo * 0.8 + c * 0.1) % 1.5 < 0.15) and q.gema2 or q.gema, x, y + math.floor(math.sin(tiempo * 3 + c) * 1.5))
                        love.graphics.setColor(1, 1, 1, 1)
                    elseif brillo and (ch == "C" or ch == "X" or ch == "Y") then dib(A.img, q.brillo, x, y)
                    end
                end
            end
        end
    end
end

-- ------------------------------------------------------------------ PARTICULAS (MaximotOS): se reusan y van en 2 llamadas
NV.libres = {}
NV.pts = {{}, {}}      -- puntos de 1 px y de 2 px
NV.ptsCache = {{}, {}}
NV.ptsN = {0, 0}
function NV.nuevaParticula()
    local n = #NV.libres
    if n > 0 then local p = NV.libres[n]; NV.libres[n] = nil; return p end
    return {}
end
function NV.soltarParticula(p) if #NV.libres < 300 then NV.libres[#NV.libres + 1] = p end end
-- polvo: sale de los pies al saltar, caer o frenar
function NV.polvo(x, y, n, dir)
    local M = MUNDOS[nivel.mundo]
    for k = 1, n do
        if #parts >= 220 then return end
        local p = NV.nuevaParticula()
        p.x, p.y = x + rnd(-2, 2), y - rnd() * 2
        p.vx = (dir and dir * (10 + rnd() * 25) or (rnd() - 0.5) * 50)
        p.vy = -8 - rnd() * 14
        p.vida = 0.25 + rnd() * 0.2
        p.col = (k % 2 == 0) and C.blanco or ((nivel.mundo == 3) and C.gris or M.tierra)
        p.g, p.tam = -10, 2
        parts[#parts + 1] = p
    end
end
function NV.dibujarParticulas()
    local n1, n2 = 0, 0
    local P1, P2, K1, K2 = NV.pts[1], NV.pts[2], NV.ptsCache[1], NV.ptsCache[2]
    for i = 1, #parts do
        local p = parts[i]
        local a = math.min(1, p.vida * 3)
        local t
        if p.tam == 2 then
            n2 = n2 + 1; t = K2[n2]; if not t then t = {0, 0, 0, 0, 0, 0}; K2[n2] = t end
            P2[n2] = t; t[1], t[2] = math.floor(p.x) + 1, math.floor(p.y) + 1
        else
            n1 = n1 + 1; t = K1[n1]; if not t then t = {0, 0, 0, 0, 0, 0}; K1[n1] = t end
            P1[n1] = t; t[1], t[2] = math.floor(p.x) + 0.5, math.floor(p.y) + 0.5
        end
        local col = p.col
        t[3], t[4], t[5], t[6] = col[1], col[2], col[3], a
    end
    for k = n1 + 1, NV.ptsN[1] do P1[k] = nil end
    for k = n2 + 1, NV.ptsN[2] do P2[k] = nil end
    NV.ptsN[1], NV.ptsN[2] = n1, n2
    love.graphics.setColor(1, 1, 1, 1)
    if n1 > 0 then love.graphics.setPointSize(1); love.graphics.points(P1) end
    if n2 > 0 then love.graphics.setPointSize(2); love.graphics.points(P2); love.graphics.setPointSize(1) end
end

-- ------------------------------------------------------------------ EFECTOS (MaximotOS): enemigo pisado = destello blanco y se aplasta
NV.efectos = {}
NV.POOF = {gota = true, erizo = true, dron = true, murcielago = true, rana = true, topo = true, pajaro = true, torreta = true}
function NV.poof(e)
    if #NV.efectos >= 12 then table.remove(NV.efectos, 1) end
    NV.efectos[#NV.efectos + 1] = {e = e, t = 0.16}
    for k = 1, 6 do   -- estrellitas en anillo
        local p = NV.nuevaParticula()
        local a = k * math.pi / 3
        p.x, p.y, p.vx, p.vy = e.x + e.w / 2, e.y + e.h / 2, math.cos(a) * 55, math.sin(a) * 55 - 10
        p.vida, p.col, p.g, p.tam = 0.3, (k % 2 == 0) and C.blanco or C.amarillo, 60, 2
        if #parts < 220 then parts[#parts + 1] = p end
    end
end
function NV.actualizarEfectos(dt)
    for i = #NV.efectos, 1, -1 do
        local f = NV.efectos[i]
        f.t = f.t - dt
        if f.t <= 0 then table.remove(NV.efectos, i) end
    end
end

-- que dibujo de MAXI toca
function NV.cuadroMaxi()
    if j.muerto then return "ay" end
    if not j.suelo then return (j.vy < 40) and "salto" or "cae" end
    if math.abs(j.vx) > 5 then
        return (math.floor(tiempo * (math.abs(j.vx) > 90 and 14 or 9)) % 2 == 0) and "paso1" or "paso2"
    end
    if (j.flash or 0) > 0 then return "ay" end
    return (tiempo % 3.3 < 0.13) and "parpadea" or "quieto"
end

-- enemigos y objetos (antes estaba dentro de dibujarNivel)
function NV.dibujarEnemigo(e, x, y)
    local g = love.graphics
    local tp = e.tipo
    if tp == "gota" then
        g.draw((math.floor(tiempo * 4) % 2 == 0) and SPR.gota1 or SPR.gota2, x, y)
    elseif tp == "erizo" then
        local im = (math.floor(tiempo * 5) % 2 == 0) and SPR.erizo1 or SPR.erizo2
        if e.dir < 0 then g.draw(im, x + 8, y, 0, -1, 1) else g.draw(im, x, y) end
    elseif tp == "dron" then
        g.draw((math.floor(tiempo * 12) % 2 == 0) and SPR.dron1 or SPR.dron2, x, y - 1)
    elseif tp == "murcielago" then
        local a = math.floor(tiempo * 10) % 2 == 0
        if nivel.mundo == 5 then g.draw(a and SPR.platillo1 or SPR.platillo2, x, y)
        else g.draw(a and SPR.murci1 or SPR.murci2, x, y) end
    elseif tp == "rana" then
        g.draw(e.suelo and SPR.rana1 or SPR.rana2, x, y)
    elseif tp == "fuego" then
        if not e.oculto then
            local r = math.floor(tiempo * 12) % 4
            g.draw(SPR.fuego, x + 3, y + 3, r * math.pi / 2, 1, 1, 3, 3)
            color(C.naranja, 0.5); g.rectangle("fill", x + 2, y + 6, 2, 3)
            g.setColor(1, 1, 1, 1)
        end
    elseif tp == "meteoro" then
        if nivel.def.fases and NV.pisoSombra then   -- MaximotOS: en el jefe final la piedra marca donde va a caer
            local cerca = math.max(0, math.min(1, 1 - (NV.pisoSombra - y) / 200))
            local w = math.floor(3 + cerca * 6)
            color(C.negro, 0.5); g.rectangle("fill", x + 3 - math.floor(w / 2), NV.pisoSombra - 2, w, 2)
            color((math.floor(tiempo * 10) % 2 == 0) and C.rojo or C.naranja, 0.4 + 0.5 * cerca)
            g.rectangle("fill", x + 3 - math.floor(w / 2) + 1, NV.pisoSombra - 3, w - 2, 1)
        end
        color(C.amarillo, 0.5); g.rectangle("fill", x + 2, y - 6, 2, 6)
        color(C.naranja); g.circle("fill", x + 3, y + 3, 3.5)
        color(C.rojo); g.circle("fill", x + 3, y + 4, 1.5)
        g.setColor(1, 1, 1, 1)
    elseif tp == "item" then
        if e.clase == "regalo" then   -- estrella grande que brilla
            color(ARCOIRIS[math.floor(tiempo * 10) % #ARCOIRIS + 1], 0.6)
            g.circle("fill", x + 3.5, y + 3.5, 7 + math.sin(tiempo * 6))
            g.setColor(1, 1, 1, 1)
            g.draw(SPR.estrella, x, y - math.abs(math.sin(tiempo * 4)) * 3)
        else
            -- brillito detras para que se vea que se agarra
            color(C.blanco, 0.18 + 0.12 * math.sin(tiempo * 6 + x)); g.circle("fill", x + 4, y + 4, 6)
            g.setColor(1, 1, 1, 1)
            g.draw(SPR[e.clase] or SPR.escudo, x, y)
        end
    elseif tp == "onda" then
        color(C.amarillo); g.rectangle("fill", x, y + 2, e.w, e.h - 2)
        color(C.blanco); g.rectangle("fill", x + 2, y, e.w - 4, 2)
        g.setColor(1, 1, 1, 1)
    elseif tp == "jefe" then
        local im = (e.hp <= 1) and SPR.voltioEnojado or SPR.voltio
        local tiembla = (e.fase == "prepara") and rnd(-1, 1) or 0
        if e.fases then   -- MaximotOS: piso electrico, cara enojada en la FASE FINAL, tiembla al cambiar de fase
            NV.pisoSombra = e.pisoY
            NV.dibujarPiso(e)
            if e.etapa >= 4 or e.fase == "cambio" then im = SPR.voltioEnojado end
            if e.fase == "cambio" or e.fase == "lanza" then tiembla = rnd(-1, 1) end
        end
        -- sombra en el piso
        color(C.negro, 0.3); g.rectangle("fill", x + 1, y + e.h, e.w - 2, 2)
        g.setColor(1, 1, 1, 1)
        if e.fases then local t = NV.TINTE[e.etapa]; g.setColor(t[1], t[2], t[3], 1) end   -- MaximotOS: cambia de color en cada fase
        local blanco = e.inv > 0.82 and NV.blanco
        if e.fase == "cambio" then blanco = (math.floor(tiempo * 10) % 2 == 0) and NV.blanco end   -- MaximotOS: destella
        if blanco then g.setShader(NV.blanco)
        -- elseif e.inv > 0 and math.floor(tiempo * 16) % 2 == 0 then g.setColor(1, 1, 1, 0.4) end
        elseif e.inv > 0 and e.fase ~= "cambio" and math.floor(tiempo * 16) % 2 == 0 then g.setColor(1, 1, 1, 0.4) end
        -- se aplasta un poquito al caer y al preparar el salto
        local sy = (e.fase == "prepara") and 0.88 or ((e.fase == "aturdido" and e.timer > 0.9) and 0.9 or 1)
        if e.fase == "lanza" then sy = 1.06 + 0.04 * math.sin(tiempo * 24) end   -- MaximotOS: se infla al lanzar
        g.draw(im, x - 1 + tiembla + 9, y - 2 + 18, 0, (e.dir > 0) and -1 or 1, sy, 9, 18)
        g.setShader(); g.setColor(1, 1, 1, 1)
        if e.fases and not blanco then NV.dibujarFaseJefe(e, x - 1 + tiembla + 9, y - 2 + 18, (e.dir > 0) and -1 or 1, sy) end
        if e.fase == "aturdido" then
            for k = 0, 2 do
                color(C.amarillo)
                g.rectangle("fill", x + 8 + math.cos(tiempo * 6 + k * 2.1) * 9, y - 6 + math.sin(tiempo * 6 + k * 2.1) * 2, 2, 2)
            end
            g.setColor(1, 1, 1, 1)
        end
    else
        NV.dibujarEnt(e, x, y)   -- MaximotOS: enemigos nuevos
    end
end

local function dibujarNivel()
    local cx = math.floor(cam)
    local cy = math.floor(NV.camY or 0)   -- MaximotOS: camara vertical
    local g = love.graphics
    -- las capas del fondo bajan un poquito al subir en los niveles verticales
    local dy = nivel.vertical and math.max(0, math.min(50, math.floor((FILAS * T - H - cy) * 0.08))) or 0
    dibujarFondo(nivel.mundo, cx, dy)
    g.push()
    if temblor > 0 then   -- MaximotOS: temblor mas suave cuando es chiquito
        local a = (temblor > 0.15) and 2 or 1
        g.translate(rnd(-a, a), rnd(-1, 1))
    end
    g.translate(-cx, -cy)
    NV.dibujarBloques(cx, cy)
    -- antenas (guardan el avance)
    for _, k in ipairs(nivel.checks) do
        if k.x > cx - 20 and k.x < cx + W + 20 then
            color(C.oscuro); g.rectangle("fill", k.x + 1, k.y + 7, 8, 3)
            color(C.gris); g.rectangle("fill", k.x + 4, k.y - 10, 2, 18)
            color(PAL.l); g.rectangle("fill", k.x + 4, k.y - 10, 1, 18)
            local on = k.activo
            color(on and C.verde or C.rojo, (on and math.floor(tiempo * 4) % 2 == 0) and 0.7 or 1)
            g.rectangle("fill", k.x + 2, k.y - 15, 6, 5)
            color(C.blanco, 0.8); g.rectangle("fill", k.x + 3, k.y - 14, 2, 1)
            if on then
                color(C.verde, 0.4)
                g.circle("line", k.x + 5, k.y - 12, 5 + (tiempo * 8) % 4)
            end
        end
    end
    -- portal (solo si se ve)
    if nivel.portal and nivel.portal.x > cx - 30 and nivel.portal.x < cx + W + 30 then
        local p = nivel.portal
        local pcx, pcy = p.x + 5, p.y + 10
        local cerrado = NV.portalCerrado()   -- MaximotOS: gris hasta juntar las baterias
        if not cerrado then color(C.blanco, 0.12 + 0.06 * math.sin(tiempo * 4)); g.ellipse("fill", pcx, pcy, 12, 16) end
        for k = 1, 6 do
            color(cerrado and ((k % 2 == 0) and C.gris or C.oscuro) or ARCOIRIS[(k + math.floor(tiempo * 8)) % 6 + 1])
            g.ellipse("line", pcx, pcy, 2 + k * 1.2, 4 + k * 1.6)
        end
        color(C.blanco, 0.5 + 0.4 * math.sin(tiempo * 6))
        g.ellipse("fill", pcx, pcy, 2, 4)
        if cerrado then
            -- local s = (run.baterias or 0) .. "/" .. (nivel.totalBat or 0)   (antes)
            local s = V3.batTxt()   -- (3.0)
            texto(s, pcx - math.floor(textoAncho(s) / 2) + 1, p.y - 11, 1, C.negro)
            texto(s, pcx - math.floor(textoAncho(s) / 2), p.y - 12, 1, C.amarillo)
        end
    end
    NV.dibujarMundo()   -- MaximotOS: plataformas que se mueven, pedazos que caen, teletransportes
    -- MaximotOS: puerta al tesoro (sale del bloque invisible)
    if nivel.puertaTesoro then
        local p = nivel.puertaTesoro
        color(C.marron); g.rectangle("fill", p.x, p.y, p.w, p.h)
        color(PAL.N); g.rectangle("fill", p.x + 2, p.y + 2, p.w - 4, p.h - 2)
        color(C.amarillo); g.rectangle("line", p.x + 0.5, p.y + 0.5, p.w - 1, p.h - 1)
        g.rectangle("fill", p.x + 6, p.y + 10, 2, 2)
        color(C.blanco, 0.5 + 0.5 * math.sin(tiempo * 6)); g.rectangle("fill", p.x + 4, p.y - 4, 2, 2)
    end
    -- MaximotOS: puerta secreta dorada (se ve solo de cerca)
    if nivel.puertaSecreta then
        local p = nivel.puertaSecreta
        local cerca = math.max(0, 1 - math.abs(j.x - p.x) / 45)
        if cerca > 0 then
            local pcx, pcy = p.x + 5, p.y + 10
            for k = 1, 5 do
                color(((k + math.floor(tiempo * 10)) % 2 == 0) and C.amarillo or C.blanco, cerca)
                g.rectangle("line", pcx - 1 - k, pcy - 3 - k * 1.4, 2 + k * 2, 6 + k * 2.8)
            end
            color(C.amarillo, cerca * (0.5 + 0.4 * math.sin(tiempo * 8)))
            g.rectangle("fill", pcx - 2, pcy - 5, 4, 10)
        end
    end
    -- enemigos y objetos: solo los que se ven
    g.setColor(1, 1, 1, 1)
    local x1, x2, y1, y2 = cx - 30, cx + W + 30, cy - 40, cy + H + 40
    for _, e in ipairs(ents) do
        if e.x > x1 and e.x < x2 and e.y > y1 and e.y < y2 then
            NV.dibujarEnemigo(e, math.floor(e.x), math.floor(e.y))
        end
    end
    -- enemigos pisados: destello blanco y se aplastan
    if NV.blanco and #NV.efectos > 0 then
        g.setShader(NV.blanco)
        for _, f in ipairs(NV.efectos) do
            local e = f.e
            local k = f.t / 0.16
            g.push()
            g.translate(math.floor(e.x + e.w / 2), math.floor(e.y + e.h))
            g.scale(1 + (1 - k) * 0.6, k)
            g.translate(-math.floor(e.x + e.w / 2), -math.floor(e.y + e.h))
            g.setColor(1, 1, 1, k)
            NV.dibujarEnemigo(e, math.floor(e.x), math.floor(e.y))
            g.pop()
        end
        g.setShader(); g.setColor(1, 1, 1, 1)
    end
    -- MAXI
    if not (j.inv > 0 and not j.muerto and math.floor(tiempo * 14) % 2 == 0) then
        local cuadro = NV.cuadroMaxi()
        local sx, sy = j.sqx or 1, j.sqy or 1
        -- sombrita en el piso
        if j.suelo then color(C.negro, 0.25); g.rectangle("fill", j.x, j.y + j.h, j.w, 1) end
        if j.poder == "propulsor" then
            color(C.gris); g.rectangle("fill", j.x + ((j.mira > 0) and -2 or 6), j.y + 4, 2, 4)
            if not j.suelo then
                color((math.floor(tiempo * 20) % 2 == 0) and C.amarillo or C.naranja)
                g.rectangle("fill", j.x + ((j.mira > 0) and -2 or 6), j.y + 8, 2, 2)
            end
        end
        if (j.jetT or 0) > 0 then
            color(C.gris); g.rectangle("fill", j.x + ((j.mira > 0) and -3 or 7), j.y + 2, 3, 5)
            if not j.suelo then
                color((math.floor(tiempo * 20) % 2 == 0) and C.amarillo or C.naranja)
                g.rectangle("fill", j.x + ((j.mira > 0) and -3 or 7), j.y + 7, 3, 3)
            end
        end
        if (j.estrella or 0) > 0 and NV.blanco then   -- MaximotOS: contorno arcoiris (antes era un cuadro)
            g.setShader(NV.blanco)
            color(ARCOIRIS[math.floor(tiempo * 16) % #ARCOIRIS + 1], 0.9)
            dibujarMaxi(j.x - 2, j.y - 1, cuadro, j.mira, nil, 1, nil, sx, sy)
            dibujarMaxi(j.x, j.y - 1, cuadro, j.mira, nil, 1, nil, sx, sy)
            dibujarMaxi(j.x - 1, j.y - 2, cuadro, j.mira, nil, 1, nil, sx, sy)
            g.setShader()
        end
        if (j.flash or 0) > 0 and NV.blanco then g.setShader(NV.blanco) end
        g.setColor(1, 1, 1, 1)
        dibujarMaxi(j.x - 1, j.y - 1, cuadro, j.mira, nil, 1, nil, sx, sy)
        g.setShader()
        if (j.zapatos or 0) > 0 then
            color(C.rojo); g.rectangle("fill", j.x - 1, j.y + j.h - 1, j.w + 2, 1)
            color(C.blanco); g.rectangle("fill", j.x - 1, j.y + j.h, j.w + 2, 1)
        end
        if (j.paraguas or 0) > 0 then
            color(C.rosa); g.rectangle("fill", j.x - 3, j.y - 7, j.w + 6, 2)
            g.rectangle("fill", j.x - 1, j.y - 9, j.w + 2, 2)
            color(C.marron); g.rectangle("fill", j.x + 3, j.y - 5, 1, 4)
        end
        if (j.trajeFuego or 0) > 0 or j.lava then
            color(C.naranja, 0.35 + 0.25 * math.sin(tiempo * 12)); g.rectangle("line", j.x - 2.5, j.y - 3.5, j.w + 5, j.h + 5)
        end
        if (j.iman or 0) > 0 then
            color(C.rojo, 0.35 + 0.2 * math.sin(tiempo * 10))
            g.circle("line", j.x + 3, j.y + 4, 14 + (tiempo * 20) % 6)
        end
        if j.escudo then
            color(C.cian, 0.35 + 0.25 * math.sin(tiempo * 8))
            g.circle("line", j.x + 3, j.y + 3, 9)
            color(C.blanco, 0.6); g.rectangle("fill", j.x - 3, j.y - 2, 2, 2)
        end
    end
    -- particulas y textos
    NV.dibujarParticulas()
    for _, f in ipairs(flot) do   -- MaximotOS: los letreros no se salen de la pantalla
        -- local w = textoAncho(f.s)   (antes)
        local w = f.w or textoAncho(f.s); f.w = w   -- (3.0) el ancho se mide una vez
        local fx = math.max(cx + 1, math.min(cx + W - 2 - w, f.x))
        local fy = math.max(cy + 14, f.y)
        local a = math.min(1, f.vida * 2)
        texto(f.s, fx + 1, fy + 1, 1, C.negro, a * 0.8)
        texto(f.s, fx, fy, 1, f.col, a)
    end
    NV.dibujarFrente(cx, cy)   -- MaximotOS: derrumbe / ola de lava / lava que sube
    g.pop()
    -- MaximotOS: rayitas de viento
    if nivel.truco == "viento" and (nivel.vientoDir or 0) ~= 0 then
        color(C.blanco, 0.55)
        for k = 1, 12 do
            local x = ((k * 53 + tiempo * 160 * nivel.vientoDir) % (W + 40)) - 20
            local y = (k * 37) % (H - 20) + 14
            g.rectangle("fill", x, y, 8 + (k % 3) * 3, 1)
        end
    end
    -- MaximotOS: de noche solo ves cerca de ti
    if nivel.truco == "noche" and not j.ve then   -- el personaje NOCHE ve en la oscuridad
        if not LUZ then
            local R = 120
            local d = love.image.newImageData(R * 2, R * 2)
            d:mapPixel(function(x, y)
                local dist = math.sqrt((x - R) ^ 2 + (y - R) ^ 2)
                -- MaximotOS: en escalones (se ve pixel, y no tan duro)
                local a = math.max(0, math.min(1, (dist - 42) / 38))
                a = math.floor(a * 6 + 0.5) / 6
                return 0.02, 0.02, 0.08, a * 0.93
            end)
            LUZ = love.graphics.newImage(d)
        end
        local lx, ly = math.floor(j.x + 3 - cx) - 120, math.floor(j.y + 4 - cy) - 120
        g.setColor(1, 1, 1, 1)
        g.draw(LUZ, lx, ly)
        g.setColor(0.02, 0.02, 0.08, 0.93)
        if ly > 0 then g.rectangle("fill", 0, 0, W, ly) end
        if ly + 240 < H then g.rectangle("fill", 0, ly + 240, W, H - ly - 240) end
        if lx > 0 then g.rectangle("fill", 0, ly, lx, 240) end
        if lx + 240 < W then g.rectangle("fill", lx + 240, ly, W - lx - 240, 240) end
    end
    -- MaximotOS: en el agua todo se ve azul con burbujas
    if nivel.truco == "agua" then
        color(C.azul, 0.22); g.rectangle("fill", 0, 0, W, H)
        color(C.blanco, 0.5)
        for k = 1, 10 do
            g.circle("line", (k * 41 + math.sin(tiempo + k) * 6) % W, H - ((tiempo * 25 + k * 53) % H), 1.5)
        end
    end
end

-- MaximotOS: lista fija (antes se creaban 7 tablas nuevas cada cuadro)
NV.PW = {{"iman", "IMAN", C.rojo}, {"zapatos", "ZAPATOS", C.rojo}, {"estrella", "ESTRELLA", C.amarillo},
    {"paraguas", "PARAGUAS", C.rosa}, {"trajeFuego", "FUEGO", C.naranja}, {"jetT", "JETPACK", C.cian}}
NV.numTxt = setmetatable({}, {__mode = "v"})
function NV.num(pre, n)   -- "x12" sin crear un texto nuevo cada cuadro
    local t = NV.numTxt[pre]
    if not t then t = {}; NV.numTxt[pre] = t end
    local s = t[n]
    if not s then s = pre .. n; t[n] = s end
    return s
end
NV.hudPw = {}
local function dibujarHUD()
    -- color(C.negro, 0.55); love.graphics.rectangle("fill", 0, 0, W, 11)
    color(C.negro, 0.6); love.graphics.rectangle("fill", 0, 0, W, 11)
    color(C.blanco, 0.12); love.graphics.rectangle("fill", 0, 11, W, 1)
    local A = atlasDe(nivel.mundo)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(A.img, A.q.chispa1, 1, 0)
    -- texto("x" .. run.chispas, 11, 3, 1, C.amarillo)
    texto(NV.num("x", run.chispas), 11, 3, 1, C.amarillo)
    for k = 1, 3 do
        local tiene = run.gemas[k] or save.niveles[nivel.indice].gemas[k]
        love.graphics.setColor(1, 1, 1, tiene and 1 or 0.25)
        if nivel.def.jefe then love.graphics.setColor(1, 1, 1, 0) end
        love.graphics.draw(A.img, A.q.gema, 46 + (k - 1) * 9, 0)
    end
    -- local cod = mundoDe(nivel.indice) .. "-" .. ((nivel.indice - 1) % 4 + 1)   (antes)
    -- if nivel.def.omega then cod = "OMEGA" end   -- MaximotOS   (antes)
    local cod = V3.codNivel()   -- (3.0) se arma una vez por nivel
    texto(cod, W - textoAncho(cod, 1) - 3, 3, 1, C.blanco)
    if j.poder == "propulsor" then texto("DOBLE", 80, 3, 1, C.cian) end
    if j.escudo then texto("ESCUDO", j.poder and 105 or 80, 3, 1, C.cian) end
    -- MaximotOS: letrero del truco del nivel
    if (run.trucoT or 0) > 0 and nivel.truco and not nivel.def.secreta and not nivel.def.volver then
        -- local s = TRUCO_TXT[nivel.truco]
        -- local s = nivel.def.reto and ("RETO: " .. (TRUCO_NOMBRE[nivel.truco] or "VIENTO") .. ", METEORITOS Y JEFE") or TRUCO_TXT[nivel.truco]   (antes)
        local s = V3.retoTxt()   -- (3.0) se arma una vez por nivel
        local a = math.min(1, run.trucoT)
        color(C.negro, 0.6 * a); love.graphics.rectangle("fill", 0, 40, W, 16)
        textoCentro(s, 45, 1, C.amarillo, a)
    end
    -- MaximotOS: estrella guardada
    if save.reserva == "estrella" then
        local s = "L/R"
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(SPR.estrella, W - 26, 13)
        texto(s, W - 18, 14, 1, C.amarillo)
    end
    -- MaximotOS: power-ups con tiempo, abajo de la barra
    -- vida del jefe
    local hayJefe = false
    local pyJefe = 29   -- MaximotOS
    -- for _, e in ipairs(ents) do   (antes)
    for _, e in ipairs(V3.listaJefe()) do   -- (3.0) solo se recorre la lista si el nivel tiene jefe
        -- if e.tipo == "jefe" then
        if e.tipo == "jefe" and (not nivel.def.reto or math.abs(e.x - (cam + W / 2)) < W) then   -- MaximotOS: en el RETO sale al llegar
            -- MaximotOS: MEGA VOLTIO tiene 5 de vida
            -- local hpMax = nivel.def.hp or 3
            local hpMax = e.hpMax or nivel.def.hp or 3   -- MaximotOS: con fases cada fase tiene su vida
            hayJefe = true
            -- textoCentro(nivel.def.hp and "MEGA VOLTIO" or "VOLTIO", 14, 1, C.amarillo)
            textoCentro(e.fases and e.fases[e.etapa].nombre or (nivel.def.hp and "MEGA VOLTIO" or "VOLTIO"), 14, 1, C.amarillo)
            if e.fases then pyJefe = 35 end
            --[==[ antes: rayitas sueltas
            for k = 1, hpMax do
                color((k <= e.hp) and C.rojo or C.oscuro)
                love.graphics.rectangle("fill", 100 - hpMax * 7 + (k - 1) * 14, 21, 12, 4)
            end
            ]==]
            -- MaximotOS: barra con marco; el pedazo que acaba de perder parpadea
            local bx = 100 - hpMax * 7 - 2
            color(C.negro, 0.7); love.graphics.rectangle("fill", bx, 20, hpMax * 14 + 2, 7)
            for k = 1, hpMax do
                local x = 100 - hpMax * 7 + (k - 1) * 14
                local vivo = k <= e.hp
                local parpadea = (k == e.hp + 1) and e.inv > 0 and math.floor(tiempo * 16) % 2 == 0
                if e.fase == "cambio" then   -- MaximotOS: la barra se llena con la vida de la fase nueva
                    vivo = k <= math.floor(hpMax * math.min(1, (NV.CAMBIO_T - e.timer) / (NV.CAMBIO_T - 0.5)))
                    parpadea = false
                end
                color((vivo or parpadea) and (parpadea and C.blanco or C.rojo) or C.oscuro)
                love.graphics.rectangle("fill", x, 21, 12, 5)
                if vivo then color(C.blanco, 0.45); love.graphics.rectangle("fill", x, 21, 12, 1) end
            end
            if e.fases then NV.dibujarPips(e) end   -- MaximotOS: cuadritos de las fases
            if e.fase == "intro" then
                color(C.negro, 0.6); love.graphics.rectangle("fill", 0, 70, W, 40)
                textoArcoiris(nivel.def.hp and "MEGA VOLTIO!" or "VOLTIO!", 76, 3, true)
                -- textoCentro("SALTA SOBRE SU CABEZA " .. hpMax .. " VECES", 98, 1, C.blanco)
                textoCentro(e.fases and (nivel.def.omega and NV.INTRO_OMEGA or NV.INTRO_FASES) or ("SALTA SOBRE SU CABEZA " .. hpMax .. " VECES"), 98, 1, C.blanco)
            end
        end
    end
    NV.hudNuevo()   -- MaximotOS: barra de GLACIO y el arma que llevas
    if NV.hayGlacio then hayJefe = true end
    NV.dibujarBanner()   -- MaximotOS: "FASE 2", "FASE FINAL", "GANASTE!"
    -- MaximotOS: power-ups con tiempo (si hay jefe, abajo de su barra para que no se encimen)
    -- local px, py = 2, hayJefe and 29 or 13
    local px, py = 2, hayJefe and pyJefe or 13   -- MaximotOS: con fases un poco mas abajo (estan los cuadritos)
    for _, pw in ipairs(NV.PW) do
        local v = j[pw[1]] or 0
        if v > 0 then
            local s = NV.num(pw[2] .. " ", math.ceil(v))
            local w = textoAncho(s, 1)
            if px + w > W - 2 then px, py = 2, py + 9 end   -- no cabe: otro renglon
            texto(s, px + 1, py + 1, 1, C.negro); texto(s, px, py, 1, pw[3])
            px = px + textoAncho(s, 1) + 6
        end
    end
    NV.dibujarHUD()   -- MaximotOS: baterias, reloj, llaves, consejos y avisos
end

local function dibujarMapa()
    local m = mundoDe(menu.mapa)
    dibujarFondo(m, tiempo * 20)
    local M = MUNDOS[m]
    -- piso
    color(M.pasto); love.graphics.rectangle("fill", 0, 122, W, 4)
    color(M.tierra); love.graphics.rectangle("fill", 0, 126, W, 74)
    -- barra superior
    color(C.negro, 0.6); love.graphics.rectangle("fill", 0, 0, W, 22)
    texto("MUNDO " .. m, 4, 3, 1, C.gris)
    texto(M.nombre, 4, 11, 2, C.amarillo)
    local A = atlasDe(m)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(A.img, A.q.chispa1, 120, 2)
    texto(tostring(save.chispas), 131, 5, 1, C.amarillo)
    love.graphics.draw(A.img, A.q.gema, 120, 11)
    texto(gemasTotales() .. "/" .. GEMAS_TOTAL, 131, 14, 1, C.cian)
    love.graphics.setColor(1, 1, 1, 1)   -- MaximotOS: estrellas
    love.graphics.draw(SPR.estrella, 158, 12)
    texto(NV.estrellasTotales() .. "/" .. (#NIVELES * 3), 167, 14, 1, C.amarillo)
    -- camino entre niveles
    local base = (m - 1) * 4
    for k = 1, 3 do
        local a, b = mapaNodos[base + k], mapaNodos[base + k + 1]
        for s = 0, 8 do
            local f = s / 8
            color((base + k < save.abierto) and C.blanco or C.oscuro, 0.8)
            love.graphics.rectangle("fill", math.floor(a.x + (b.x - a.x) * f) - 1, math.floor(a.y + (b.y - a.y) * f) - 1, 2, 2)
        end
    end
    for k = 1, 4 do
        local i = base + k
        local n = mapaNodos[i]
        local sv = save.niveles[i]
        local abierto = i <= save.abierto
        local sel = i == menu.mapa
        --[==[ antes: circulo plano con "-" si estaba cerrado
        color(C.negro, 0.5); love.graphics.circle("fill", n.x, n.y + 2, 10)
        color(sv.hecho and C.amarillo or (abierto and C.blanco or C.oscuro))
        love.graphics.circle("fill", n.x, n.y, 10)
        color(sel and C.rojo or C.fondo)
        love.graphics.circle("line", n.x, n.y, sel and 11 + math.sin(tiempo * 6) or 10)
        local etiqueta = NIVELES[i].jefe and "V" or tostring(k)
        if not abierto then etiqueta = "-" end
        texto(etiqueta, n.x - math.floor(textoAncho(etiqueta, 2) / 2), n.y - 4, 2, C.fondo)
        ]==]
        -- MaximotOS: boton redondo con brillo; cerrado = candadito
        local base = sv.hecho and C.amarillo or (abierto and C.blanco or C.gris)
        color(C.negro, 0.5); love.graphics.circle("fill", n.x, n.y + 2, 10)
        color(base); love.graphics.circle("fill", n.x, n.y, 10)
        color(C.negro, 0.18); love.graphics.circle("fill", n.x + 1, n.y + 2, 8)
        color(base); love.graphics.circle("fill", n.x, n.y, 8)
        color(C.blanco, 0.6); love.graphics.rectangle("fill", n.x - 5, n.y - 7, 4, 2)
        if sel then
            color(C.rojo); love.graphics.circle("line", n.x, n.y, 11.5 + math.sin(tiempo * 6))
            color(C.blanco, 0.6); love.graphics.circle("line", n.x, n.y, 13 + math.sin(tiempo * 6))
        else
            color(C.fondo); love.graphics.circle("line", n.x, n.y, 10)
        end
        if abierto then
            local etiqueta = NIVELES[i].jefe and "V" or NV.num("", k)
            texto(etiqueta, n.x - math.floor(textoAncho(etiqueta, 2) / 2), n.y - 4, 2, NIVELES[i].jefe and C.rojo or C.fondo)
        else
            color(C.oscuro); love.graphics.rectangle("fill", n.x - 4, n.y - 1, 8, 6)
            love.graphics.rectangle("line", n.x - 2.5, n.y - 5.5, 5, 5)
            color(C.amarillo); love.graphics.rectangle("fill", n.x - 1, n.y + 1, 2, 2)
        end
        if abierto then   -- MaximotOS: 3 puntitos = estrellas del nivel
            for e = 1, 3 do
                color(sv.estrellas[e] and C.amarillo or C.oscuro)
                love.graphics.rectangle("fill", n.x - 6 + (e - 1) * 5, n.y + 12, 3, 3)
            end
        end
        if sel then dibujarMaxi(n.x - 4, n.y - 24 + math.abs(math.sin(tiempo * 5)) * -4, "quieto", 1) end
    end
    -- MaximotOS: NIVEL RETO del mundo
    local rm = save.retos and save.retos[m]
    if retoAbierto(m) then
        local s = rm and "RETO SUPERADO!  X: OTRA VEZ" or "X: NIVEL RETO (MAS DIFICIL)"
        textoCentro(s, 113, 1, rm and C.verde or ((math.floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo))
    else
        textoCentro("TERMINA EL MUNDO Y SE ABRE EL RETO", 113, 1, C.gris)
    end
    -- panel del nivel elegido
    local i = menu.mapa
    local sv = save.niveles[i]
    -- panel(6, 132, 188, 44, C.amarillo)
    -- texto(m .. "-" .. ((i - 1) % 4 + 1), 11, 137, 1, C.gris)
    -- textoCentro(NIVELES[i].nombre, 137, 1, C.amarillo)
    -- if NIVELES[i].jefe then
    --     textoCentro(NIVELES[i].hp and "VOLTIO REGRESO MAS FUERTE" or "LA TORRE DE VOLTIO", 150, 1, C.blanco)
    --     textoCentro(sv.hecho and "VENCIDO!" or "EL ULTIMO RETO", 162, 1, sv.hecho and C.verde or C.rojo)
    -- else
    --     texto("GEMAS", 11, 151, 1, C.gris)
    --     for k = 1, 3 do
    --         love.graphics.setColor(1, 1, 1, sv.gemas[k] and 1 or 0.25)
    --         love.graphics.draw(A.img, A.q.gema, 38 + (k - 1) * 11, 148)
    --     end
    --     texto("RECORD", 110, 151, 1, C.gris)
    --     texto(sv.mejor .. " CHISPAS", 110, 161, 1, C.amarillo)
    --     texto(sv.hecho and "COMPLETO" or "NUEVO", 11, 163, 1, sv.hecho and C.verde or C.blanco)
    -- end
    -- MaximotOS: panel mas grande con las 3 estrellas del nivel (y que pide cada una)
    panel(6, 120, 188, 60, C.amarillo)
    texto(m .. "-" .. ((i - 1) % 4 + 1), 11, 124, 1, C.gris)
    textoCentro(NIVELES[i].nombre, 124, 1, C.amarillo)
    if NIVELES[i].jefe then
        -- textoCentro(NIVELES[i].hp and "VOLTIO REGRESO MAS FUERTE" or "LA TORRE DE VOLTIO", 134, 1, sv.hecho and C.verde or C.blanco)   (antes)
        textoCentro(NIVELES[i].lema or (NIVELES[i].hp and "VOLTIO REGRESO MAS FUERTE" or "LA TORRE DE VOLTIO"), 134, 1, sv.hecho and C.verde or C.blanco)   -- MaximotOS: + GLACIO
    else
        texto("GEMAS", 11, 134, 1, C.gris)
        for k = 1, 3 do
            love.graphics.setColor(1, 1, 1, sv.gemas[k] and 1 or 0.25)
            love.graphics.draw(A.img, A.q.gema, 33 + (k - 1) * 10, 131)
        end
        local rec = "RECORD " .. sv.mejor
        texto(rec, 189 - textoAncho(rec), 134, 1, C.amarillo)
    end
    for k = 1, 3 do
        local yy = 145 + (k - 1) * 11
        love.graphics.setColor(1, 1, 1, sv.estrellas[k] and 1 or 0.25)
        love.graphics.draw(SPR.estrella, 11, yy - 1)
        texto(NV.textoEstrella(i, k), 22, yy, 1, sv.estrellas[k] and C.verde or C.blanco)
    end
    -- antes: botones({{"A", "JUGAR"}, {"L1/R1", "MUNDO"}, {"B", "MENU"}}, 186)
    botones(NV.bl("A|JUGAR|L1/R1|MUNDO|B|MENU"), 186)
end

local function dibujarTitulo()
    if MENU3 and MENU3.titulo then return MENU3.titulo() end   -- (menu) titulo nuevo como el de EXCAVABOT (esta al final del archivo)
    --[===[ (antes) el titulo de antes
    dibujarFondo(1, tiempo * 15)
    local M = MUNDOS[1]
    color(M.pasto); love.graphics.rectangle("fill", 0, 160, W, 4)
    color(M.tierra); love.graphics.rectangle("fill", 0, 164, W, 36)
    -- color(C.negro, 0.6); love.graphics.rectangle("fill", 20, 14, 160, 46)
    panel(20, 14, 160, 46, C.oscuro)   -- MaximotOS: marco con sombra (las nubes ya no se ven a traves del titulo)
    -- textoArcoiris("SALTO", 18, 4, true)
    -- textoCentro("MAXIMOT", 44, 2, C.amarillo)
    textoArcoiris("SALTA", 18, 4, true)   -- MaximotOS: nombre nuevo SALTABOT (Maximo lo pidio)
    textoCentro("BOT", 44, 2, C.amarillo)
    -- local salto = math.abs(math.sin(tiempo * 3)) * 18   (antes)
    local salto = math.abs(math.sin(tiempo * 3)) * 12   -- (3.0) brinca un poco menos: hay 8 opciones
    dibujarMaxi(W / 2 - 8, 140 - salto, (salto > 2) and "salto" or "quieto", 1, nil, 2)
    for i, op in ipairs(TITULO_OPS) do
        local sel = i == menu.titulo
        --[==[ antes: 4 opciones de 15 en 15
        panel(60, 64 + (i - 1) * 15, 80, 13, sel and C.amarillo or C.oscuro)
        textoCentro(op, 68 + (i - 1) * 15, 1, sel and C.amarillo or C.blanco)
        ]==]
        -- MaximotOS: 5 opciones (TORRE OMEGA): un poco mas juntas para que quepan
        -- local y = 62 + (i - 1) * 12   (antes)
        -- panel(56, y, 88, 11, sel and C.amarillo or C.oscuro)
        -- local y = 61 + (i - 1) * 10   -- MaximotOS: 6 opciones (ARMAS) (antes)
        -- panel(56, y, 88, 9, sel and C.amarillo or C.oscuro)   (antes)
        -- local y = 61 + (i - 1) * 9   -- (2.0) 7 opciones (MEJORAS): un poquito mas juntas (antes)
        -- panel(56, y, 88, 8, sel and C.amarillo or C.oscuro)   (antes)
        local y = 60 + (i - 1) * 8   -- (3.0) 8 opciones (TROFEOS)
        panel(56, y + 1, 88, 7, sel and C.amarillo or C.oscuro)
        y = y - 1
        if op == "TORRE OMEGA" and not NV.omegaAbierta() then
            textoCentro("OMEGA: GANA 5 RETOS", y + 3, 1, sel and C.amarillo or C.gris)
        elseif op == "TORRE OMEGA" then
            textoArcoiris(save.omega and "TORRE OMEGA *" or "TORRE OMEGA", y + 3, 1)
        else
            textoCentro(op, y + 3, 1, sel and C.amarillo or C.blanco)
        end
    end
    color(C.negro, 0.5); love.graphics.rectangle("fill", 0, 166, W, 20)
    textoCentro("VOLTIO APAGO LA ISLA PIXEL.", 168, 1, C.blanco)
    textoCentro("AYUDA A MAXI A LLEGAR A SU TORRE!", 176, 1, C.blanco)
    -- antes: botones({{"+", "ELEGIR"}, {"A", "ACEPTAR"}}, 189)
    botones(NV.bl("+|ELEGIR|A|ACEPTAR"), 189)
    -- texto("V2.0", 180, 2, 1, C.gris)   -- (2.0) (antes)
    texto("V3.0", 180, 2, 1, C.gris)   -- (3.0)
    if (save.doomsdays or 0) > 0 then texto(NV.num("DOOMSDAY X", save.doomsdays), 2, 2, 1, C.rojo) end   -- (3.0)
    ]===]
end

-- MaximotOS: menu ARMAS (comprar con chispas y elegir cual llevas a los niveles)
function NV.dibujarArmas()
    dibujarFondo(6, tiempo * 15)
    color(C.negro, 0.55); love.graphics.rectangle("fill", 0, 0, W, 20)
    textoCentro("ARMAS", 3, 1, C.amarillo)
    textoCentro("CHISPAS " .. save.chispas, 12, 1, C.blanco)
    local abierto = save.abierto >= NV.MUNDO6
    for k, a in ipairs(NV.ARMAS) do
        local y = 24 + (k - 1) * 31
        local sel = k == menu.armas
        local tuya, vista, puesta = save.armas[a.id], save.vistas[a.id], save.arma == a.id
        panel(6, y, 188, 28, sel and C.amarillo or (puesta and C.verde or C.oscuro))
        love.graphics.setColor(1, 1, 1, vista and 1 or 0.3)
        love.graphics.draw(SPR[a.id], 12, y + 6, 0, 2, 2)
        texto(vista and a.nombre or "???", 34, y + 5, 1, vista and C.blanco or C.gris)
        local info, col
        if puesta then info, col = "LA LLEVAS. A: QUITAR", C.verde
        elseif tuya then info, col = "TUYA. A: LLEVAR", C.blanco
        elseif vista then info, col = a.costo .. " CHISPAS", (save.chispas >= a.costo) and C.amarillo or C.gris
        elseif abierto then info, col = "ENCUENTRALA EN EL GLACIAR", C.cian
        else info, col = "TERMINA EL MUNDO 5", C.gris end
        texto(info, 34, y + 16, 1, col)
    end
    local a = NV.ARMAS[menu.armas]
    panel(6, 148, 188, 28, C.oscuro)
    textoCentro(save.vistas[a.id] and a.txt or "???", 153, 1, C.cian)
    textoCentro("LLEVAS UNA EN CADA NIVEL", 165, 1, C.blanco)
    botones(NV.bl("+|ELEGIR|A|ACEPTAR|B|VOLVER"), 189)
end

-- (2.0) menu MEJORAS (desde el titulo)
function NV.dibujarMejoras()
    dibujarFondo(2, tiempo * 15)
    color(C.negro, 0.55); love.graphics.rectangle("fill", 0, 0, W, 20)
    textoCentro("MEJORAS", 3, 1, C.amarillo)
    textoCentro(NV.num("CHISPAS ", save.chispas), 12, 1, C.blanco)
    -- (3.0) 8 mejoras: se ven 4 y la lista se recorre
    V3.mejTop = V3.mejTop or 0
    if menu.mejoras - 1 < V3.mejTop then V3.mejTop = menu.mejoras - 1 elseif menu.mejoras > V3.mejTop + 4 then V3.mejTop = menu.mejoras - 4 end
    if V3.mejTop > 0 then color(C.amarillo); love.graphics.polygon("fill", 194, 22, 198, 22, 196, 19) end
    if V3.mejTop + 4 < #NV.MEJORAS then color(C.amarillo); love.graphics.polygon("fill", 194, 144, 198, 144, 196, 147) end
    for k, m in ipairs(NV.MEJORAS) do
        -- local y = 24 + (k - 1) * 31   (antes)
        local y = 24 + (k - 1 - V3.mejTop) * 31   -- (3.0)
        if y >= 24 and y <= 117 then   -- (3.0) solo las 4 que se ven
        local sel = k == menu.mejoras
        local tuya = save.mejoras[m.id]
        panel(6, y, 188, 28, sel and C.amarillo or (tuya and C.verde or C.oscuro))
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(SPR[m.spr], 12, y + 6, 0, 2, 2)
        texto(m.nombre, 34, y + 5, 1, C.blanco)
        if tuya then texto("YA ES TUYA!", 34, y + 16, 1, C.verde)
        -- else texto(m.costoTxt, 34, y + 16, 1, (save.chispas >= m.costo) and C.amarillo or C.gris) end   (antes)
        elseif m.doomsita then texto(m.costoTxt, 34, y + 16, 1, ((save.doomsitas or 0) >= m.doomsita) and C.rosa or C.gris)   -- (3.0)
        else texto(m.costoTxt, 34, y + 16, 1, (save.chispas >= m.costo) and C.amarillo or C.gris) end
        end   -- (3.0)
    end
    local m = NV.MEJORAS[menu.mejoras]
    panel(6, 148, 188, 28, C.oscuro)
    textoCentro(m.txt, 153, 1, C.cian)
    textoCentro("DURAN PARA SIEMPRE", 165, 1, C.blanco)
    botones(NV.bl("+|ELEGIR|A|COMPRAR|B|VOLVER"), 189)
end

local function dibujarColores()
    dibujarFondo(3, tiempo * 15)
    color(C.negro, 0.55); love.graphics.rectangle("fill", 0, 0, W, 20)
    -- textoCentro("COLORES DE MAXI", 3, 1, C.amarillo)
    -- textoCentro("PERSONAJES Y COLORES", 3, 1, C.amarillo)
    -- textoCentro("CHISPAS " .. save.chispas .. "   GEMAS " .. gemasTotales() .. "/" .. GEMAS_TOTAL, 12, 1, C.blanco)
    -- local sn, st = secretosTotales()   (antes)
    -- textoCentro("CHISPAS " .. save.chispas .. "  GEMAS " .. gemasTotales() .. "/" .. GEMAS_TOTAL .. "  SECRETOS " .. sn .. "/" .. st, 12, 1, C.blanco)
    -- textoCentro("CHISPAS " .. save.chispas .. "  GEMAS " .. gemasTotales() .. "/" .. GEMAS_TOTAL .. "  SECRETOS " .. sn .. "/" .. st, 3, 1, C.blanco)   (antes)
    textoCentro(V3.cabColores(secretosTotales), 3, 1, C.blanco)   -- (3.0) se arma cuando cambia, no en cada cuadro
    local hb = HABILIDADES[SKINS[menu.colores].id] or HABILIDADES.clasico
    -- textoCentro("HABILIDAD: " .. hb.txt, 12, 1, C.cian)   (antes)
    textoCentro(V3.habTxt(hb), 12, 1, C.cian)   -- (3.0)
    -- (3.0) 15 personajes: se ven 3 filas y la lista se recorre con la seleccion
    local filaSel = math.floor((menu.colores - 1) / 4)
    V3.colTop = V3.colTop or 0
    if filaSel < V3.colTop then V3.colTop = filaSel elseif filaSel > V3.colTop + 2 then V3.colTop = filaSel - 2 end
    if V3.colTop > 0 then color(C.amarillo); love.graphics.polygon("fill", 194, 22, 198, 22, 196, 19) end
    if (V3.colTop + 3) * 4 < #SKINS then color(C.amarillo); love.graphics.polygon("fill", 194, 182, 198, 182, 196, 185) end
    for k, s in ipairs(SKINS) do
        -- local x = 8 + ((k - 1) % 3) * 63
        -- local y = 23 + math.floor((k - 1) / 3) * 54
        local x = 4 + ((k - 1) % 4) * 49   -- MaximotOS: 4 columnas (12 personajes)
        -- local y = 23 + math.floor((k - 1) / 4) * 54   (antes)
        local y = 23 + (math.floor((k - 1) / 4) - V3.colTop) * 54   -- (3.0)
        if y >= 23 and y <= 131 then   -- (3.0) solo las 3 filas que se ven
        local cx = x + 23                  -- centro del cuadro
        local sel = k == menu.colores
        local tiene = save.skins[s.id]
        local puesto = save.skin == s.id
        -- panel(x, y, 58, 50, sel and C.amarillo or (puesto and C.verde or C.oscuro))
        panel(x, y, 46, 50, sel and C.amarillo or (puesto and C.verde or C.oscuro))
        local letra = (s.id == "arcoiris") and COLORES_ARCO[math.floor(tiempo * 8) % 6 + 1] or s.cuerpo
        -- dibujarMaxi(x + 17, y + 3 + ((sel and math.floor(tiempo * 4) % 2 == 0) and -1 or 0), "quieto", 1, letra, 3, s.id)
        -- dibujarMaxi(cx - 12, y + 3 + ((sel and math.floor(tiempo * 4) % 2 == 0) and -1 or 0), "quieto", 1, letra, 3, s.id)
        -- MaximotOS: el dibujo nuevo es mas alto (10x12): x2 con su sombrita para que no tape el nombre
        color(C.negro, 0.35); love.graphics.rectangle("fill", cx - 8, y + 30, 16, 2)
        dibujarMaxi(cx - 8, y + 10 + ((sel and math.floor(tiempo * 4) % 2 == 0) and -1 or 0),
            (sel and tiempo % 2.5 < 0.12) and "parpadea" or "quieto", 1, letra, 2, s.id)
        -- texto(s.nombre, x + 29 - math.floor(textoAncho(s.nombre, 1) / 2), y + 34, 1, C.blanco)
        texto(s.nombre, cx - math.floor(textoAncho(s.nombre, 1) / 2), y + 34, 1, C.blanco)
        local info, col
        if puesto then info, col = "PUESTO", C.verde
        elseif tiene then info, col = "TUYO", C.blanco
        elseif s.doomsday then info, col = "DOOMSDAY", C.rojo   -- (3.0)
        elseif s.doomsita then info, col = s.doomsita .. " DOOMS", ((save.doomsitas or 0) >= s.doomsita) and C.rosa or C.gris   -- (3.0) DOOMSITAS
        elseif s.gemas then info, col = s.gemas .. " GEMAS", C.cian
        elseif s.estrellas then info, col = tostring(s.estrellas), (NV.estrellasTotales() >= s.estrellas) and C.amarillo or C.gris
        else info, col = s.costo .. " CH", (save.chispas >= s.costo) and C.amarillo or C.gris end
        -- texto(info, x + 29 - math.floor(textoAncho(info, 1) / 2), y + 42, 1, col)
        if s.estrellas and not tiene then   -- MaximotOS: numero de estrellas con su dibujo
            local wi = textoAncho(info, 1) + 9
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(SPR.estrella, cx - math.floor(wi / 2), y + 41)
            texto(info, cx - math.floor(wi / 2) + 9, y + 42, 1, col)
        else
            texto(info, cx - math.floor(textoAncho(info, 1) / 2), y + 42, 1, col)
        end
        end   -- (3.0) fin de la fila que se ve
    end
    -- antes: botones({{"+", "ELEGIR"}, {"A", "USAR/COMPRAR"}, {"B", "VOLVER"}}, 189)
    botones(NV.bl("+|ELEGIR|A|USAR/COMPRAR|B|VOLVER"), 189)
end

local function dibujarAjustes()
    dibujarFondo(2, tiempo * 15)
    textoCentro("AJUSTES", 30, 2, C.amarillo)
    for i, op in ipairs(AJUSTES_OPS) do
        local sel = i == menu.ajustes
        local txt = op
        if op == "SONIDO" then txt = "SONIDO: " .. (save.sonido and "SI" or "NO") end
        if op == "BORRAR PROGRESO" and menu.borrar > 0 then txt = "SEGURO? A " .. (3 - menu.borrar) .. " VECES MAS" end
        panel(30, 60 + (i - 1) * 20, 140, 15, sel and ((op == "BORRAR PROGRESO") and C.rojo or C.amarillo) or C.oscuro)
        if sel and MENU3 then MENU3.flechas(35, 162, 65 + (i - 1) * 20) end   -- (menu) flechas como EXCAVABOT
        textoCentro(txt, 65 + (i - 1) * 20, 1, sel and C.amarillo or C.blanco)
    end
    textoCentro("CONTROLES", 130, 1, C.gris)
    textoCentro("A SALTAR - MANTEN PARA MAS ALTO", 140, 1, C.blanco)
    textoCentro("B CORRER   START PAUSA", 149, 1, C.blanco)
    textoCentro("SELECT + START SALIR", 158, 1, C.blanco)
    textoCentro("ABAJO EN EL AIRE: MACHUCON", 167, 1, C.blanco)   -- MaximotOS
    for _, f in ipairs(flot) do texto(f.s, f.x, f.y, 1, f.col, math.min(1, f.vida * 2)) end
    -- antes: botones({{"A", "CAMBIAR"}, {"B", "VOLVER"}}, 186)
    botones(NV.bl("A|CAMBIAR|B|VOLVER"), 186)
end

local function dibujarCompleto()
    color(C.negro, 0.65); love.graphics.rectangle("fill", 0, 0, W, H)
    textoArcoiris("NIVEL", 34, 3, true)
    textoArcoiris("COMPLETO!", 54, 3, true)
    panel(30, 82, 140, 70, C.amarillo)
    local A = atlasDe(nivel.mundo)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(A.img, A.q.chispa1, 40, 88)
    -- texto("CHISPAS  " .. run.chispas, 54, 91, 1, C.amarillo)   (antes)
    V3.completoTxt(); texto(V3.ctChispas, 54, 91, 1, C.amarillo)   -- (3.0) textos armados una vez
    texto("GEMAS", 40, 106, 1, C.gris)
    for k = 1, 3 do
        local tiene = run.gemas[k] or save.niveles[nivel.indice].gemas[k]
        love.graphics.setColor(1, 1, 1, tiene and 1 or 0.25)
        love.graphics.draw(A.img, A.q.gema, 80 + (k - 1) * 12, 103)
    end
    local t = math.floor(run.t)
    -- texto(string.format("TIEMPO   %d:%02d", math.floor(t / 60), t % 60), 40, 121, 1, C.blanco)   (antes)
    texto(V3.ctTiempo, 40, 121, 1, C.blanco)   -- (3.0)
    -- texto("CAIDAS   " .. run.caidas, 40, 133, 1, (run.caidas == 0) and C.verde or C.blanco)   (antes)
    texto(V3.ctCaidas, 40, 133, 1, (run.caidas == 0) and C.verde or C.blanco)   -- (3.0)
    if run.caidas == 0 then texto("PERFECTO!", 108, 133, 1, C.verde) end
    if run.estrellas then   -- MaximotOS: las estrellas de esta vuelta
        texto("ESTRELLAS", 40, 145, 1, C.gris)
        for k = 1, 3 do
            love.graphics.setColor(1, 1, 1, (run.estrellas[k] or save.niveles[nivel.indice].estrellas[k]) and 1 or 0.25)
            love.graphics.draw(SPR.estrella, 80 + (k - 1) * 12, 143)
        end
        if (run.nuevas or 0) > 0 then texto("+" .. run.nuevas .. " NUEVAS", 118, 145, 1, C.verde) end
    end
    if run.secreto then textoCentro("ENCONTRASTE LA SALA SECRETA!", 158, 1, C.amarillo) end   -- MaximotOS
    if run.retoOK then textoCentro("RETO SUPERADO! +100 CHISPAS", 158, 1, C.amarillo) end
    if run.omegaOK then textoArcoiris(run.omegaPrimera and "ERES CAMPEON OMEGA!" or ("TORRE OMEGA x" .. save.omegaVeces .. "!"), 158, 1, true) end
    if run.desbloqueo then textoCentro("NUEVO PERSONAJE: " .. run.desbloqueo .. "!", 167, 1, C.verde) end
    V3.dibujarCompleto()   -- (3.0) SOBREVIVISTE AL DOOMSDAY / BOLSA DE CHISPAS
    -- antes: if finEspera <= 0 then botones({{"A", "CONTINUAR"}}, 176) end
    if finEspera <= 0 then botones(NV.bl("A|CONTINUAR"), 176) end
end

local function dibujarFinal()
    dibujarFondo(3, tiempo * 25)
    local t = run.finalT or 0
    color(C.negro, 0.45); love.graphics.rectangle("fill", 0, 0, W, H)
    textoArcoiris("GANASTE!", 20, 3, true)
    local salto = math.abs(math.sin(tiempo * 4)) * 10
    dibujarMaxi(W / 2 - 8, 58 - salto, "salto", 1, nil, 2)
    local lineas = {
        "VOLTIO FUE DERROTADO.",
        "LA ISLA PIXEL RECUPERO",
        "SUS COLORES.",
        "",
        "GEMAS " .. gemasTotales() .. "/" .. GEMAS_TOTAL .. "   CHISPAS " .. save.chispas,
        (gemasTotales() >= GEMAS_TOTAL) and "TODAS LAS GEMAS! MAXI ARCOIRIS LISTO" or "JUNTA LAS 33 GEMAS: MAXI ARCOIRIS",
        "",
        -- "SALTO MAXIMOT - HECHO PARA MAXIMOTOS",
        "SALTABOT - HECHO PARA MAXIMOTOS",
        "GRACIAS POR JUGAR!",
    }
    for k, l in ipairs(lineas) do
        if t > k * 0.25 then textoCentro(l, 88 + (k - 1) * 10, 1, (k >= 8) and C.amarillo or C.blanco) end
    end
    -- antes: if t >= 2.5 then botones({{"A", "CONTINUAR"}}, 186) end
    if t >= 2.5 then botones(NV.bl("A|CONTINUAR"), 186) end
end

function love.draw()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(C.fondo[1], C.fondo[2], C.fondo[3], 1)
    if estado == "jugando" or estado == "pausa" or estado == "completo" then
        dibujarNivel()
        dibujarHUD()
        if estado == "pausa" then
            color(C.negro, 0.65); love.graphics.rectangle("fill", 0, 0, W, H)
            textoCentro("PAUSA", 50, 3, C.amarillo)
            for i, op in ipairs(PAUSA_OPS) do
                local sel = i == menu.pausa
                -- panel(45, 80 + (i - 1) * 20, 110, 16, sel and C.amarillo or C.oscuro)   (antes)
                -- if sel and MENU3 then MENU3.flechas(50, 147, 85 + (i - 1) * 20) end   -- (menu) flechas como EXCAVABOT   (antes)
                -- textoCentro(op, 85 + (i - 1) * 20, 1, sel and C.amarillo or C.blanco)   (antes)
                -- (logros) 4 opciones (con LOGROS): un poco mas juntas para que no tapen el nombre del nivel
                -- local y = 74 + (i - 1) * 18   (antes)
                -- panel(45, y, 110, 15, sel and C.amarillo or C.oscuro)   (antes)
                local y = 70 + (i - 1) * 15   -- (4.0) 5 opciones (con la FORJA)
                panel(45, y, 110, 13, sel and C.amarillo or C.oscuro)
                if sel and MENU3 then MENU3.flechas(50, 147, y + 4) end
                if op == "LOGROS" then op = NV.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
                if op == "FORJA" then op = V3.V4.FJ.textoMenu() end   -- (4.0) "FORJA !" si ya puedes fabricar algo
                -- textoCentro(op, y + 5, 1, sel and C.amarillo or C.blanco)   (antes)
                textoCentro(op, y + 4, 1, sel and C.amarillo or C.blanco)   -- (4.0)
            end
            -- textoCentro(NIVELES[nivel.indice].nombre, 150, 1, C.gris)   (antes)
            textoCentro(NIVELES[nivel.indice].nombre, 147, 1, C.gris)   -- (4.0)
            V3.V4.dibujarAvisoTitulo(157)   -- (4.0) EVENTO DOOMSDAY: QUEDAN N DIAS
            -- antes: botones({{"A", "OK"}, {"START", "SEGUIR"}}, 176)
            botones(NV.bl("A|OK|START|SEGUIR"), 176)
        elseif estado == "completo" then
            dibujarCompleto()
        end
    elseif estado == "mapa" then dibujarMapa()
    elseif estado == "titulo" then dibujarTitulo()
    elseif estado == "colores" then dibujarColores()
    elseif estado == "armas" then NV.dibujarArmas()   -- MaximotOS
    elseif estado == "mejoras" then NV.dibujarMejoras()   -- (2.0)
    elseif estado == "trofeos" then V3.dibujarTrofeos()   -- (3.0)
    elseif estado == "ajustes" then dibujarAjustes()
    elseif estado == "final" then dibujarFinal()
    end
    love.graphics.setCanvas()
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(canvas, offX, offY, 0, escala, escala)
end


-- =====================================================================
-- (3.0) ACTUALIZACION 3.0 "DOOMSDAY" (Maximo: "anadele MUCHAS cosas y un evento de DOOMSDAY")
--   * DOOMSDAY: evento raro. El cielo se pone rojo, suena una sirena, una OLA DE LAVA te persigue
--     (en los niveles verticales la lava SUBE) y caen METEORITOS. Aguanta la cuenta regresiva o
--     llega al portal: +500 CHISPAS y el TRAJE DOOMSDAY.
--   * 3 personajes nuevos: TIBURON, ROBOREY y DOOMSDAY.
--   * 4 MEJORAS nuevas: PARACAIDAS, IMAN GIGANTE, BOLSA DE CHISPAS y DOBLE SALTO.
--   * Eventos chiquitos: LLUVIA DE CHISPAS y HORA DORADA (chispas x2).
--   * Menu TROFEOS (10 trofeos) con los DOOMSDAY que sobreviviste.
-- Todo va en la tabla global V3 (el archivo ya tiene muchas variables locales).
-- =====================================================================
V3 = V3 or {}
V3.DD_CUENTA = 50          -- segundos que dura la lava
V3.DD_AVISO = 3            -- segundos de aviso (rojo parpadeando) antes de que empiece
V3.DD_PREMIO = 500
V3.DD_CADA = 360           -- si llevas 6 minutos jugando sin DOOMSDAY, el siguiente nivel lo trae
V3.DD_PROB = 0.07          -- si no, 7% al empezar un nivel normal
V3.sinDD = 0
V3.dd = {activo = false}
V3.gotas, V3.gotasLibres = {}, {}
V3.lluviaT, V3.lluviaSpawn = 0, 0
V3.aviso, V3.avisoT, V3.avisoCol = nil, 0, C.amarillo
V3.ganoT = 0
V3.colLava = {0.86, 0.3, 0.08}
V3.colLavaOsc = {0.55, 0.12, 0.05}
V3.colMeteoro = {C.naranja, C.amarillo, C.rojo}
V3.colOro = {C.amarillo, C.blanco}
V3.colPiedra, V3.colDoble, V3.colTierra = {0.33, 0.27, 0.3}, {C.cian, C.blanco}, {C.marron, C.gris}   -- (3.0) tablas fijas

-- ---- personajes nuevos (3.0)
SKINS[#SKINS + 1] = {id = "tiburon", nombre = "TIBURON", costo = 1200, cuerpo = "C"}
SKINS[#SKINS + 1] = {id = "roborey", nombre = "ROBOREY", costo = 2500, cuerpo = "m"}
SKINS[#SKINS + 1] = {id = "doomsday", nombre = "DOOMSDAY", costo = 0, doomsday = 1, cuerpo = "R"}
NV.CABEZAS.tiburon = {"....bb....", "...bab....", "..bhab....", ".bhaaaaAb.", "bhaaaaaaAb",
                      "bawbaawbAb", "baaaaaaaAb", "bwbwbwbwAb", ".bAAAAAAb."}
NV.CABEZAS.roborey = {".y..yy..y.", ".yyyyyyyy.", ".bYoYYoYb.", "bhaaaaaaAb", "bhzzzzzzAb",
                      "bazczzczAb", "bazzzzzzAb", "baaaaaaaAb", ".bAAAAAAb."}
NV.CABEZAS.doomsday = {"..o.yo.o..", ".oyoyyoyo.", ".bbbbbbbb.", "bhaaaaaaAb", "bhzzzzzzAb",
                       "bazrzzrzAb", "bazzzzzzAb", "baaaaaaaAb", ".bAAAAAAb."}
HABILIDADES.tiburon = {txt = "CORRE Y SALTA UN POCO MAS", vel = 1.12, salto = 1.08}
HABILIDADES.roborey = {txt = "CHISPAS DOBLES Y DOBLE SALTO", oro = true, doble = true}
HABILIDADES.doomsday = {txt = "LAVA NO LE HACE NADA Y TIENE ESCUDO", lava = true, escudo = true}

-- ---- mejoras nuevas (3.0)
for _, m in ipairs({
    {id = "paracaidas", spr = "paraguas", nombre = "PARACAIDAS", txt = "MANTEN A EN EL AIRE: CAES DESPACIO", costo = 600},
    {id = "imanG", spr = "iman", nombre = "IMAN GIGANTE", txt = "JALAS CHISPAS DE MAS LEJOS", costo = 1000},
    {id = "bolsa", spr = "llave", nombre = "BOLSA DE CHISPAS", txt = "+30 CHISPAS AL TERMINAR UN NIVEL", costo = 700},
    {id = "doble", spr = "propulsor", nombre = "DOBLE SALTO", txt = "DOBLE SALTO EN TODOS LOS NIVELES", costo = 2500},
}) do
    m.costoTxt = m.costo .. " CHISPAS"
    NV.MEJORAS[#NV.MEJORAS + 1] = m
end
V3.aplicarMejorasBase = NV.aplicarMejoras
function NV.aplicarMejoras(p)
    V3.aplicarMejorasBase(p)
    local m = save and save.mejoras
    if not m then return end
    if m.paracaidas then p.planea = true end
    if m.imanG then p.imanGrande = true end
    if m.doble then p.dobleSiempre = true end
end

-- ---- guardado (3.0): campos nuevos con valor por defecto
function V3.cargar(d)
    save.doomsdays = entero(d.doomsdays, 0, 99999, 0)
    save.mejorCombo = entero(d.mejorCombo, 0, 999, 0)
    save.chispasTotal = entero(d.chispasTotal, 0, 99999999, 0)
    if save.doomsdays > 0 then save.skins.doomsday = true end
end

-- ---- COMBO: se guarda el mejor (trofeo)
V3.comboBase = NV.combo
function NV.combo(e)
    V3.comboBase(e)
    if j.combo and j.combo > (save.mejorCombo or 0) then save.mejorCombo = j.combo end
end

-- ---- sonidos (3.0): sirena del DOOMSDAY y fanfarria
V3.sonidosBase = NV.sonidosNuevos
function NV.sonidosNuevos()
    V3.sonidosBase()
    V3.sirena = generar(1.6, function(t, p)
        local f = 520 + 300 * math.sin(p * math.pi * 4 - math.pi / 2)
        return cuadrada(f, t) * (1 - p * 0.3)
    end, 0.12)
    V3.fanfarria = generar(1.3, function(t, p)
        local notas = {523, 659, 784, 1046, 784, 1046, 1318, 1568, 1568, 2093}
        return cuadrada(notas[math.min(10, math.floor(p * 10) + 1)], t)
    end, 0.13)
end

-- ---- al empezar un nivel: DOOMSDAY, HORA DORADA o LLUVIA DE CHISPAS
function V3.puedeDD(def)
    if def.jefe or def.reto or def.omega or def.secreta or def.volver or def.fases or def.lavaSube or def.glacio then return false end
    if def.meta == "escapa" or def.meta == "auto" or def.meta == "tiempo" or def.meta == "juntar" then return false end
    return true
end
V3.iniciarBase = NV.iniciar
function NV.iniciar()
    V3.iniciarBase()
    local dd = V3.dd
    dd.activo, dd.fase, dd.gano = false, nil, false
    V3.ganoT, V3.avisoT, V3.lluviaT = 0, 0, 0
    for i = #V3.gotas, 1, -1 do V3.gotasLibres[#V3.gotasLibres + 1] = V3.gotas[i]; V3.gotas[i] = nil end
    local def = nivel.def
    if not V3.puedeDD(def) then return end
    local forzar = V3.forzar
    V3.forzar = nil
    if forzar == "dd" or (forzar == nil and nivel.indice >= 2 and (V3.sinDD >= V3.DD_CADA or rnd() < V3.DD_PROB)) then
        V3.empezarDD()
    elseif forzar == "dorada" or (forzar == nil and rnd() < 0.07) then
        j.oro = true   -- HORA DORADA: chispas x2 en este nivel
        V3.letrero("HORA DORADA! CHISPAS X2", C.amarillo)
    elseif forzar == "lluvia" or (forzar == nil and rnd() < 0.08) then
        V3.lluviaT, V3.lluviaSpawn = 14, 1.5
        V3.letrero("LLUVIA DE CHISPAS!", C.cian)
    end
end
function V3.letrero(s, col) V3.aviso, V3.avisoT, V3.avisoCol = s, 3.5, col end

function V3.empezarDD()
    local dd = V3.dd
    dd.activo, dd.fase, dd.gano = true, "espera", false
    dd.espera = math.max(2.5, (run.consejoT or 0) + 0.5)   -- un momentito para ver el nivel (y que no se encime con el consejo)
    dd.t = V3.DD_CUENTA
    dd.avisoT = V3.DD_AVISO
    dd.vertical = nivel.vertical and true or false
    dd.muroX = j.x - 170
    dd.lavaY = FILAS * T + 30
    dd.pausa = 0
    dd.metT = 2
    dd.seg = V3.DD_CUENTA + 1
    V3.sinDD = 0
end

-- ---- cada paso (lo llama NV.metas, solo cuando MAXI esta vivo y jugando)
V3.metasBase = NV.metas
function NV.metas(dt)
    V3.metasBase(dt)
    V3.paso(dt)
end
function V3.inmune() return j.lava or (j.trajeFuego or 0) > 0 end
function V3.paso(dt)
    local dd = V3.dd
    if V3.avisoT > 0 then V3.avisoT = V3.avisoT - dt end
    if V3.ganoT > 0 then V3.ganoT = V3.ganoT - dt end
    if not dd.activo then V3.sinDD = V3.sinDD + dt end
    V3.pasoLluvia(dt)
    if not dd.activo or j.muerto then return end
    if nivel.def.volver then return end                  -- en la SALA DEL TESORO se pausa
    if nivel.def.secreta then V3.ganarDD(); return end   -- brincaste el portal: tambien cuenta
    if dd.fase == "espera" then
        dd.espera = dd.espera - dt
        if dd.espera <= 0 then
            dd.fase = "aviso"
            sonar(V3.sirena); temblor = math.max(temblor, 0.4)
        end
        return
    elseif dd.fase == "aviso" then
        dd.avisoT = dd.avisoT - dt
        temblor = math.max(temblor, 0.06)
        if dd.avisoT <= 0 then
            dd.fase = "lava"
            dd.muroX = math.max(dd.muroX, cam - 40)
            sonar(SFX.onda); temblor = math.max(temblor, 0.3)
        end
        return
    end
    -- fase "lava": cuenta regresiva
    dd.t = dd.t - dt
    local s = math.ceil(dd.t)
    if s ~= dd.seg then
        dd.seg = s
        if s <= 5 and s > 0 then sonar(SFX.menu) end
        if s == 20 or s == 10 then sonar(V3.sirena) end
    end
    if dd.t <= 0 then V3.ganarDD(); return end
    if rnd() < 0.015 then temblor = math.max(temblor, 0.1) end
    if dd.pausa > 0 then
        dd.pausa = dd.pausa - dt
    elseif dd.vertical then   -- la lava SUBE
        dd.lavaY = math.min(dd.lavaY - 9 * dt, j.y + j.h + 150)
        if j.y + j.h > dd.lavaY + 2 then
            if V3.inmune() then
                j.vy = -330; j.cortado = true; sonar(SFX.resorte)
                chispazo(j.x + 3, j.y + j.h, 6, V3.colMeteoro)
            else
                flotante("LA LAVA!", j.x - 14, j.y - 14, C.rojo); morir(); return
            end
        end
    else                       -- la OLA DE LAVA te persigue
        dd.muroX = math.max(dd.muroX + 38 * dt, j.x - 170)
        if j.x < dd.muroX + 3 and not V3.inmune() then
            flotante("LA LAVA!", j.x - 14, j.y - 14, C.rojo); morir(); return
        end
    end
    -- meteoritos cerca de MAXI
    dd.metT = dd.metT - dt
    if dd.metT <= 0 then
        dd.metT = 0.9 + rnd() * 0.9
        local y0
        if dd.vertical then y0 = math.floor(NV.camY or 0) - 8
        else y0 = MUNDOS[nivel.mundo].techo and 3 * T or -8 end
        local x = j.x + rnd(-40, 90)
        x = math.max(cam + 4, math.min(cam + W - 10, x))
        local m = {tipo = "meteoro", x = x, y = y0, w = 6, h = 6, vy = 30, pisable = false}
        ents[#ents + 1] = m
        V3.registrarMeteoro(m)   -- a veces deja una DOOMSITA
    end
end

-- al reaparecer: la lava se hace para atras
V3.alReaparecerBase = NV.alReaparecer
function NV.alReaparecer()
    V3.alReaparecerBase()
    local dd = V3.dd
    if dd.activo and dd.fase == "lava" then
        dd.muroX = nivel.respawn.x - 130
        dd.lavaY = nivel.respawn.y + 9 + 80
        dd.pausa = 1.5
    end
end

-- SOBREVIVISTE (se acabo la cuenta, llegaste al portal o brincaste a la sala secreta)
function V3.ganarDD()
    local dd = V3.dd
    if not dd.activo then return end
    dd.activo, dd.gano, dd.fase = false, true, nil
    local primera = (save.doomsdays or 0) == 0
    save.doomsdays = (save.doomsdays or 0) + 1
    save.chispas = math.min(9999999, save.chispas + V3.DD_PREMIO)
    save.chispasTotal = (save.chispasTotal or 0) + V3.DD_PREMIO
    V3.nuevoTraje = not save.skins.doomsday
    save.skins.doomsday = true
    guardar()
    V3.ganoT = 5
    V3.primera = primera
    for _, e in ipairs(ents) do if e.tipo == "meteoro" then e.muerto = true end end
    sonar(V3.fanfarria)
    if j then chispazo(j.x + 3, j.y + 4, 30) end
end

-- llamado al principio de completarNivel
function V3.alCompletar()
    if V3.dd.activo then V3.ganarDD() end
    if save.mejoras and save.mejoras.bolsa and not nivel.def.volver then
        run.chispas = run.chispas + 30
        run.bolsa = true
    end
    save.chispasTotal = (save.chispasTotal or 0) + run.chispas
end

-- ---- LLUVIA DE CHISPAS: caen chispas del cielo un rato (como mucho 24 a la vez, se reusan)
function V3.pasoLluvia(dt)
    local g = V3.gotas
    if V3.lluviaT > 0 then
        V3.lluviaT = V3.lluviaT - dt
        V3.lluviaSpawn = V3.lluviaSpawn - dt
        if V3.lluviaSpawn <= 0 and #g < 24 then
            V3.lluviaSpawn = 0.22
            local p = V3.gotasLibres[#V3.gotasLibres]
            if p then V3.gotasLibres[#V3.gotasLibres] = nil else p = {} end
            p.x = cam + rnd(4, W - 10)
            p.y = math.floor(NV.camY or 0) - 6
            p.vy = 35 + rnd() * 25
            g[#g + 1] = p
        end
    end
    local fondo = math.floor(NV.camY or 0) + H + 10
    for i = #g, 1, -1 do
        local p = g[i]
        p.y = p.y + p.vy * dt
        local tomo = p.x + 5 > j.x and p.x < j.x + j.w and p.y + 5 > j.y and p.y < j.y + j.h
        if tomo then
            run.chispas = run.chispas + (j.oro and 2 or 1)
            sonar(SFX.chispa)
            chispazo(p.x + 2, p.y + 2, 3, V3.colOro)
        end
        if tomo or p.y > fondo then
            g[i] = g[#g]; g[#g] = nil
            V3.gotasLibres[#V3.gotasLibres + 1] = p
        end
    end
end

-- ---- dibujo en el mundo (dentro de la camara)
V3.frenteBase = NV.dibujarFrente
function NV.dibujarFrente(cx, cy)
    V3.frenteBase(cx, cy)
    local gr = love.graphics
    -- chispas que caen
    if #V3.gotas > 0 then
        local A = atlasDe(nivel.mundo)
        gr.setColor(1, 1, 1, 1)
        local q = (math.floor(tiempo * 6) % 2 == 0) and A.q.chispa1 or A.q.chispa2
        for _, p in ipairs(V3.gotas) do gr.draw(A.img, q, math.floor(p.x), math.floor(p.y)) end
    end
    local dd = V3.dd
    if not dd.activo or dd.fase ~= "lava" or nivel.def.volver then return end
    if dd.vertical then
        if dd.lavaY < cy + H then
            local y0 = math.floor(dd.lavaY)
            color(V3.colLava); gr.rectangle("fill", cx, y0 + 3, W, cy + H - y0)
            color(V3.colLavaOsc, 0.6); gr.rectangle("fill", cx, y0 + 12, W, 3)
            for k = 0, W / 5 do
                local ola = math.floor(math.sin(tiempo * 4 + k * 0.9) * 1.5)
                color((k % 2 == 0) and C.amarillo or C.naranja)
                gr.rectangle("fill", cx + k * 5, y0 + ola, 5, 3)
            end
        end
    elseif dd.muroX > cx - 30 then
        local x0 = math.floor(dd.muroX)
        for r = 0, math.ceil(H / T) do
            local y = cy + r * T - (cy % T)
            local borde = x0 + math.floor(math.sin(tiempo * 7 + r * 1.7) * 3)
            color(V3.colLava); gr.rectangle("fill", cx - 1, y, borde - cx + 1, T)
            color(C.amarillo); gr.rectangle("fill", borde - 3, y, 3, T)
            color(C.naranja); gr.rectangle("fill", borde - 8 - (r % 3) * 4, y + 3, 4, 4)
            color(V3.colLavaOsc); gr.rectangle("fill", borde - 16 - (r % 2) * 6, y + 6, 3, 3)
        end
        for k = 1, 5 do   -- gotitas de lava que saltan
            local y = cy + H - ((tiempo * 90 + k * 41) % 70)
            color(C.amarillo); gr.rectangle("fill", x0 - 3 + k * 2, y, 2, 2)
        end
    end
    gr.setColor(1, 1, 1, 1)
end

-- ---- HUD (encima de todo, en coordenadas de pantalla)
V3.hudBase = NV.dibujarHUD
V3.numDD = {}
function V3.numero(n)
    local s = V3.numDD[n]
    if not s then s = tostring(n); V3.numDD[n] = s end
    return s
end
function NV.dibujarHUD()
    V3.hudBase()
    local gr = love.graphics
    local dd = V3.dd
    if dd.activo and not nivel.def.volver and dd.fase ~= "espera" then
        local parpadeo = math.floor(tiempo * 5) % 2 == 0
        if dd.fase == "aviso" then
            color(C.rojo, parpadeo and 0.45 or 0.25); gr.rectangle("fill", 0, 12, W, H - 12)
            color(C.negro, 0.65); gr.rectangle("fill", 0, 62, W, 52)
            color(C.rojo); gr.rectangle("fill", 0, 62, W, 2); gr.rectangle("fill", 0, 112, W, 2)
            textoCentro("!! DOOMSDAY !!", 68, 2, parpadeo and C.rojo or C.amarillo)
            textoCentro(dd.vertical and "LA LAVA VA A SUBIR!" or "VIENE UNA OLA DE LAVA!", 86, 1, C.blanco)
            textoCentro("AGUANTA O LLEGA AL PORTAL", 96, 1, C.amarillo)
            textoCentro(V3.numero(V3.DD_CUENTA) .. " SEGUNDOS", 104, 1, C.naranja)
        else
            -- cielo rojo: un tinte suave que late
            color(C.rojo, 0.24 + 0.06 * math.sin(tiempo * 4)); gr.rectangle("fill", 0, 12, W, H - 12)
            local s = V3.numero(math.max(0, math.ceil(dd.t)))
            local urgente = dd.t < 10
            color(C.negro, 0.6); gr.rectangle("fill", 70, 13, 60, 25)
            texto("DOOMSDAY", 100 - math.floor(textoAncho("DOOMSDAY", 1) / 2), 15, 1, (urgente and parpadeo) and C.amarillo or C.rojo)
            local w2 = textoAncho(s, 2)
            texto(s, 100 - math.floor(w2 / 2) + 1, 24, 2, C.negro)
            texto(s, 100 - math.floor(w2 / 2), 23, 2, (urgente and parpadeo) and C.rojo or C.blanco)
            if not dd.vertical and j.x - dd.muroX < 90 and parpadeo then texto("<< LAVA", 3, 95, 1, C.rojo) end
        end
    end
    if V3.ganoT > 0 and estado == "jugando" then
        local a = math.min(1, V3.ganoT)
        color(C.negro, 0.7 * a); gr.rectangle("fill", 0, 58, W, V3.nuevoTraje and 46 or 36)
        textoArcoiris("SOBREVIVISTE", 62, 2, true)
        -- textoCentro("AL DOOMSDAY!  +" .. V3.DD_PREMIO .. " CHISPAS", 80, 1, C.amarillo, a)   (antes)
        textoCentro(V3.TXT_DD, 80, 1, C.amarillo, a)   -- (3.0) texto fijo
        if V3.nuevoTraje then textoCentro("NUEVO PERSONAJE: TRAJE DOOMSDAY!", 92, 1, C.verde, a) end
    elseif V3.avisoT > 0 and V3.aviso and estado == "jugando" then
        local a = math.min(1, V3.avisoT)
        color(C.negro, 0.6 * a); gr.rectangle("fill", 0, 104, W, 16)
        textoCentro(V3.aviso, 109, 1, V3.avisoCol, a)
    end
end

-- en la pantalla de NIVEL COMPLETO
function V3.dibujarCompleto()
    if V3.dd.gano then
        color(C.negro, 0.6); love.graphics.rectangle("fill", 0, 4, W, 26)
        textoCentro("SOBREVIVISTE AL DOOMSDAY!", 7, 1, (math.floor(tiempo * 4) % 2 == 0) and C.rojo or C.amarillo)
        textoCentro("+" .. V3.DD_PREMIO .. " CHISPAS   DOOMSDAY X" .. (save.doomsdays or 0), 19, 1, C.blanco)
    elseif run.bolsa then
        textoCentro("BOLSA DE CHISPAS +30", 22, 1, C.amarillo)
    end
end

-- ---- TROFEOS (menu nuevo en el titulo)
table.insert(TITULO_OPS, #TITULO_OPS - 1, "TROFEOS")   -- antes de AJUSTES
menu.trofeos = 1
V3.TROFEOS = {
    {"PRIMER DOOMSDAY", "SOBREVIVE 1 DOOMSDAY", function() return (save.doomsdays or 0) >= 1 end},
    {"REY DEL FIN", "DERROTA AL REY DEL FIN CON PISOTONES", function() return (save.reyesFin or 0) >= 1 end},
    {"COMBO X5", "PISA 5 ENEMIGOS SIN TOCAR EL PISO", function() return (save.mejorCombo or 0) >= 5 end},
    {"MILLONARIO", "JUNTA 5000 CHISPAS EN TOTAL", function() return (save.chispasTotal or 0) >= 5000 end},
    {"HEROE DE LA ISLA", "VENCE A VOLTIO", function() return save.terminado end},
    {"CAMPEON OMEGA", "GANA LA TORRE OMEGA", function() return save.omega end},
    {"CAZAGEMAS", "JUNTA 33 GEMAS", function() return gemasTotales() >= 33 end},
    {"ESTRELLA", "JUNTA 30 ESTRELLAS", function() return NV.estrellasTotales() >= 30 end},
    {"EXPLORADOR", "ENCUENTRA 5 SALAS SECRETAS", function() return (secretosTotales()) >= 5 end},
    {"SUPER MAXI", "COMPRA TODAS LAS MEJORAS", function()
        for _, m in ipairs(NV.MEJORAS) do if not save.mejoras[m.id] then return false end end
        return true
    end},
}
function V3.accionTrofeos(a)
    if a == "atras" or a == "start" or a == "aceptar" then estado = "titulo"; sonar(SFX.menu) end
end
function V3.dibujarTrofeos()
    dibujarFondo(4, tiempo * 15)
    color(C.negro, 0.6); love.graphics.rectangle("fill", 0, 0, W, 21)
    V3.revisarTrofeos()   -- (3.0) se revisan cada medio segundo
    textoCentro(V3.trTxt1, 3, 1, C.amarillo)
    textoCentro(V3.trTxt2, 12, 1, C.rojo)
    for k, t in ipairs(V3.TROFEOS) do
        local y = 23 + (k - 1) * 16
        panel(6, y, 188, 15, t.ok and C.amarillo or C.oscuro)
        love.graphics.setColor(1, 1, 1, t.ok and 1 or 0.25)
        love.graphics.draw(SPR.estrella, 10, y + 4)
        texto(t[1], 22, y + 2, 1, t.ok and C.amarillo or C.gris)
        texto(t[2], 22, y + 9, 1, t.ok and C.blanco or C.gris)
    end
    botones(NV.bl("B|VOLVER"), 189)
end

-- =====================================================================
-- (3.0) EL REY DEL FIN, DOOMSITAS y ESCENAS DE CINE (Maximo: "hazlo como una pelicula", "bien chido")
--   * Al empezar el DOOMSDAY: escena de cine (barras negras, la camara tiembla) y EL REY DEL FIN
--     (robot rey con ARMADURA AZUL, corona dorada de picos y ojos rojos) dice "HA LLEGADO EL DOOMSDAY".
--   * Si aguantas la cuenta, EL REY DEL FIN habla y baja como JEFE FINAL. Se le gana con PISOTONES.
--     Premio: +1000 CHISPAS y 5 DOOMSITAS, y sale "DERROTASTE AL REY DEL FIN".
--   * DOOMSITA: cristal rojo y morado que brilla. Lo sueltan los meteoritos del DOOMSDAY y el REY.
--     Con DOOMSITAS se compra el personaje REY AZUL y la mejora CORONA DEL REY (exclusivos).
-- =====================================================================
V3.REY_HP = 5
V3.REY_PREMIO = 1000
V3.REY_DOOMSITAS = 5
V3.cine = nil
V3.rey = nil
V3.reyT = nil
V3.reyGanoT = 0
V3.evR = {}
V3.cristales, V3.cristalesLibres = {}, {}
V3.mets = {}
V3.colCristal = {C.rojo, C.morado, C.blanco}
V3.colMetal = {0.55, 0.6, 0.7}

-- ---- guardado: campos nuevos con valor por defecto
V3.cargarBase = V3.cargar
function V3.cargar(d)
    V3.cargarBase(d)
    save.reyesFin = entero(d.reyesFin, 0, 99999, 0)
    save.doomsitas = entero(d.doomsitas, 0, 999, 0)
end

-- ---- cosas EXCLUSIVAS que se compran con DOOMSITAS
SKINS[#SKINS + 1] = {id = "reyazul", nombre = "REY AZUL", costo = 0, doomsita = 10, cuerpo = "a"}
NV.CABEZAS.reyazul = {".y..yy..y.", ".yyyyyyyy.", ".bYrYYrYb.", "bhaaaaaaAb", "bhzzzzzzAb",
                      "bazrzzrzAb", "bazzzzzzAb", "baaaaaaaAb", ".bAAAAAAb."}
HABILIDADES.reyazul = {txt = "ESCUDO Y DOBLE SALTO (DOOMSITAS)", escudo = true, doble = true}
NV.MEJORAS[#NV.MEJORAS + 1] = {id = "corona", spr = "estrella", nombre = "CORONA DEL REY", txt = "CHISPAS X2 SIEMPRE (EXCLUSIVO)",
    costo = 6, doomsita = 6, costoTxt = "6 DOOMSITAS"}
V3.mejorasRey = NV.aplicarMejoras
function NV.aplicarMejoras(p)
    V3.mejorasRey(p)
    if save and save.mejoras and save.mejoras.corona then p.oro = true end
end
-- comprar con DOOMSITAS (lo llaman accionSkin y NV.accionMejoras)
function V3.pagarDoomsitas(n)
    if (save.doomsitas or 0) >= n then save.doomsitas = save.doomsitas - n; return true end
    return false
end

-- ---- sonido del REY
V3.sonidosRey = NV.sonidosNuevos
function NV.sonidosNuevos()
    V3.sonidosRey()
    V3.sndRey = generar(0.9, function(t, p) return cuadrada(90 - 40 * p, t) * (1 - p) end, 0.2)
end

-- ---- ESCENAS DE CINE: mientras se ven, el juego se queda quieto
function V3.verCine(modo, titulo, frases, dur, alFin)
    V3.cine = {modo = modo, titulo = titulo, frases = frases, dur = dur, t = 0, alFin = alFin}
    temblor = math.max(temblor, 0.3)
    V3.avisoT = 0
end
V3.pasoNV = NV.paso
function NV.paso(dt)
    local c = V3.cine
    if c and estado == "jugando" then
        tiempo = tiempo + dt
        temblor = math.max((c.modo == "habla") and 0.05 or 0.12, temblor - dt)   -- la camara tiembla
        c.t = c.t + dt
        if c.t >= c.dur then
            V3.cine = nil
            temblor = 0
            if c.alFin then c.alFin() end
        end
        return
    end
    V3.pasoNV(dt)
end

-- ---- al empezar un nivel se limpia todo lo del REY
V3.iniciarRey = NV.iniciar
function NV.iniciar()
    V3.cine, V3.rey, V3.reyT, V3.reyGanoT = nil, nil, nil, 0
    for i = #V3.cristales, 1, -1 do V3.cristalesLibres[#V3.cristalesLibres + 1] = V3.cristales[i]; V3.cristales[i] = nil end
    for i = #V3.mets, 1, -1 do V3.mets[i] = nil end
    V3.iniciarRey()
    if not V3.novVista then   -- NOVEDADES 3.0 (una vez)
        V3.novVista = true
        -- if V3.avisoT <= 0 then V3.letrero("NUEVO 3.0: DOOMSDAY Y EL REY DEL FIN!", C.rojo) end   (antes)
        -- if V3.avisoT <= 0 then V3.letrero("NUEVO: LOGROS Y TEXTURAS NUEVAS!", C.amarillo) end   -- (logros) (texturas) las novedades   (antes)
        if V3.avisoT <= 0 then V3.letrero("NUEVO 4.0: FORJA COFRES Y BLOQUES!", C.naranja) end   -- (4.0) las novedades
    end
end

-- los meteoritos del DOOMSDAY y del REY a veces dejan una DOOMSITA al romperse
function V3.registrarMeteoro(m)
    if #V3.mets < 12 then V3.mets[#V3.mets + 1] = m end
end
function V3.soltarCristal(x, y)
    if #V3.cristales >= 8 then return end
    local p = V3.cristalesLibres[#V3.cristalesLibres]
    if p then V3.cristalesLibres[#V3.cristalesLibres] = nil else p = {} end
    p.x, p.y, p.vida = x, y, 9
    V3.cristales[#V3.cristales + 1] = p
end

-- ---- cada paso: escena de cine al empezar, JEFE FINAL, cristales
V3.pasoRey = V3.paso
function V3.paso(dt)
    local dd = V3.dd
    local antes = dd.activo and dd.fase
    V3.pasoRey(dt)
    if antes == "espera" and dd.activo and dd.fase == "aviso" then
        dd.avisoT = 2
        sonar(V3.sndRey)
        V3.verCine("entra", "!! DOOMSDAY !!", {"HA LLEGADO", "EL DOOMSDAY!"}, 3.5)
    end
    if V3.reyGanoT > 0 then V3.reyGanoT = V3.reyGanoT - dt end
    -- meteoritos rotos -> DOOMSITA
    local ms = V3.mets
    for i = #ms, 1, -1 do
        local m = ms[i]
        if m.muerto then
            if m.y < FILAS * T and rnd() < 0.35 then V3.soltarCristal(m.x, m.y - 6) end
            ms[i] = ms[#ms]; ms[#ms] = nil
        end
    end
    -- juntar DOOMSITAS
    local cs = V3.cristales
    for i = #cs, 1, -1 do
        local p = cs[i]
        p.vida = p.vida - dt
        local toma = p.x + 7 > j.x and p.x < j.x + j.w and p.y + 7 > j.y and p.y < j.y + j.h
        if toma then
            save.doomsitas = math.min(999, (save.doomsitas or 0) + 1)
            sonar(SFX.gema)
            chispazo(p.x + 3, p.y + 3, 8, V3.colCristal)
            flotante("+1 DOOMSITA", p.x - 18, p.y - 8, C.rosa)
        end
        if toma or p.vida <= 0 then cs[i] = cs[#cs]; cs[#cs] = nil; V3.cristalesLibres[#V3.cristalesLibres + 1] = p end
    end
    -- despues de sobrevivir: EL REY DEL FIN habla y baja
    if V3.reyT then
        V3.reyT = V3.reyT - dt
        if V3.reyT <= 0 then
            V3.reyT = nil
            sonar(V3.sndRey)
            V3.verCine("habla", "EL REY DEL FIN", {"BASTA!", "YO MISMO", "TE VENCERE!"}, 3, function()
                V3.ganoT = math.min(V3.ganoT, 0.5)
                V3.ponerRey(j.x + 60)
                V3.letrero("PISALE LA CABEZA AL REY DEL FIN!", C.amarillo)
            end)
        end
    end
    if V3.rey then V3.pasoJefe(dt) end
end

-- solo si aguantaste la cuenta (no por portal ni sala secreta) baja EL REY DEL FIN
V3.ganarRey = V3.ganarDD
function V3.ganarDD()
    local dd = V3.dd
    local porCuenta = dd.activo and dd.fase == "lava" and dd.t <= 0 and not nivel.def.secreta
    V3.ganarRey()
    if porCuenta then V3.reyT = 2.5 end
end
-- al terminar el nivel (portal) el REY se va sin premio
V3.completarRey = V3.alCompletar
function V3.alCompletar()
    V3.rey, V3.reyT = nil, nil
    V3.completarRey()
end

-- ---- EL REY DEL FIN como jefe: anda hacia ti, salta y aplasta (salen ondas), tira meteoritos
function V3.ponerRey(x)
    local cy = math.floor(NV.camY or 0)
    local r = V3.rey or {}
    r.x = math.max(cam + 10, math.min(cam + W - 40, x)); r.y = cy - 40
    r.w, r.h, r.vx, r.vy = 26, 32, 0, 0
    r.hp = r.hp or V3.REY_HP; r.hpMax = V3.REY_HP
    r.estado, r.inv, r.saltoT, r.metT = "baja", 0.5, 2.5, 4
    V3.rey = r
end
function V3.reyOndas(r)
    for d = -1, 1, 2 do
        ents[#ents + 1] = {tipo = "onda", x = r.x + r.w / 2 - 4 + d * 14, y = r.y + r.h - 6, w = 8, h = 6, vx = d * 70}
    end
    temblor = math.max(temblor, 0.3); sonar(SFX.onda)
end
function V3.pasoJefe(dt)
    local r = V3.rey
    r.inv = math.max(0, r.inv - dt)
    local enojado = r.hp <= 2
    r.vy = math.min(FIS.caida * 1.3, r.vy + FIS.grav * 0.8 * dt)
    if r.estado == "anda" then
        local dir = (j.x + 3 > r.x + r.w / 2) and 1 or -1
        r.vx = dir * (enojado and 34 or 22)
        r.saltoT = r.saltoT - dt
        r.metT = r.metT - dt
        if r.saltoT <= 0 then
            r.estado = "salta"; r.vy = -310
            r.vx = math.max(-100, math.min(100, (j.x - r.x - r.w / 2) * 1.1))
            sonar(SFX.salto)
        end
        if r.metT <= 0 then   -- levanta los brazos: caen meteoritos cerca de MAXI
            r.metT = enojado and 4 or 5.5
            local y0 = MUNDOS[nivel.mundo].techo and 3 * T or (math.floor(NV.camY or 0) - 8)
            for k = -1, 1 do
                local m = {tipo = "meteoro", x = math.max(cam + 4, math.min(cam + W - 10, j.x + k * 30 + rnd(-6, 6))), y = y0 - rnd(0, 16), w = 6, h = 6, vy = 25, pisable = false}
                ents[#ents + 1] = m
                V3.registrarMeteoro(m)
            end
            sonar(SFX.antena)
        end
    end
    moverCuerpo(r, dt, V3.evR, true)
    if V3.evR.suelo and (r.estado == "baja" or (r.estado == "salta" and r.vy >= 0)) then
        r.estado = "anda"; r.saltoT = enojado and 2.2 or 3.2
        V3.reyOndas(r)
    end
    if r.estado ~= "anda" and V3.evR.suelo == false and r.estado == "salta" and V3.evR.pared then r.vx = 0 end
    -- se cayo a un hoyo o se quedo muy lejos: vuelve a bajar del cielo cerca de MAXI
    if r.y > FILAS * T + 20 or math.abs(r.x - j.x) > 170 then V3.ponerRey(j.x + ((j.x > r.x) and 50 or -50)) end
    -- pisoton en la cabeza
    if j.muerto then return end
    local tocaX = j.x + j.w > r.x + 2 and j.x < r.x + r.w - 2
    local pies = j.y + j.h
    if tocaX and j.vy > 0 and pies >= r.y - 2 and pies <= r.y + 12 and r.estado ~= "baja" then
        j.vy = -320; j.cortado = false
        if r.inv <= 0 then
            r.hp = r.hp - 1; r.inv = 1.0
            sonar(SFX.jefe); temblor = math.max(temblor, 0.25)
            chispazo(j.x + 3, j.y + j.h, 14, V3.colCristal)
            flotante((r.hp > 0) and "PISOTON!" or "LO VENCISTE!", r.x - 6, r.y - 12, C.amarillo)
            if r.hp <= 0 then V3.reyVencido() end
        end
        return
    end
    if r.inv <= 0.6 and chocan(j, r) then danar() end
end
function V3.reyVencido()
    local r = V3.rey
    V3.rey = nil
    NV.limpiarPeligros(nil)
    chispazo(r.x + 13, r.y + 16, 30, V3.colCristal)
    sonar(V3.sndRey)
    V3.verCine("cae", "!! VICTORIA !!", {"NOOOO...", "VOLVERE!"}, 3, V3.vencioRey)
end
function V3.vencioRey()
    save.reyesFin = (save.reyesFin or 0) + 1
    save.chispas = math.min(9999999, save.chispas + V3.REY_PREMIO)
    save.chispasTotal = (save.chispasTotal or 0) + V3.REY_PREMIO
    save.doomsitas = math.min(999, (save.doomsitas or 0) + V3.REY_DOOMSITAS)
    guardar()
    V3.reyGanoT = 5
    V3.ganoT = 0
    sonar(V3.fanfarria)
    if j then chispazo(j.x + 3, j.y + 4, 30) end
end
-- al reaparecer: EL REY vuelve a bajar cerca (con la vida que le quedaba)
V3.reaparecerRey = NV.alReaparecer
function NV.alReaparecer()
    V3.reaparecerRey()
    if V3.rey then V3.ponerRey(nivel.respawn.x + 70) end
end

-- ---- EL REY DEL FIN: robot rey con ARMADURA AZUL y metal, corona dorada de picos y ojos rojos.
-- Se dibuja con rectangulos, circulos y triangulos. cx, cy = centro del cuerpo; s = tamano.
function V3.dibRey(cx, cy, s, a, rojo)
    local gr = love.graphics
    local function r_(x, y, w, h) gr.rectangle("fill", math.floor(cx + x * s), math.floor(cy + y * s), math.max(1, math.floor(w * s + 0.5)), math.max(1, math.floor(h * s + 0.5))) end
    local m = rojo and 0.45 or 0
    gr.setColor(0.10 + m, 0.17, 0.42, a); r_(-12, 10, 8, 11); r_(4, 10, 8, 11)
    gr.setColor(0.55 + m, 0.60, 0.70, a); r_(-12, 14, 8, 2); r_(4, 14, 8, 2)
    gr.setColor(0.06 + m, 0.09, 0.24, a); r_(-14, 19, 11, 4); r_(3, 19, 11, 4)
    gr.setColor(0.13 + m, 0.22, 0.52, a); r_(-25, -7, 8, 17); r_(17, -7, 8, 17)
    gr.setColor(0.55 + m, 0.60, 0.70, a); r_(-25, 1, 8, 2); r_(17, 1, 8, 2)
    gr.setColor(0.42 + m, 0.46, 0.56, a); r_(-26, 8, 10, 7); r_(16, 8, 10, 7)
    gr.setColor(0.12 + m, 0.22, 0.55, a); r_(-16, -11, 32, 23)
    gr.setColor(0.22 + m, 0.40, 0.80, a); r_(-11, -7, 22, 13)
    gr.setColor(0.55 + m, 0.60, 0.70, a); r_(-16, 9, 32, 3); r_(-14, -10, 2, 2); r_(12, -10, 2, 2); r_(-14, 5, 2, 2); r_(12, 5, 2, 2)
    gr.setColor(0.55 + m, 0.60, 0.70, a)
    gr.circle("fill", cx - 18 * s, cy - 8 * s, 6.5 * s); gr.circle("fill", cx + 18 * s, cy - 8 * s, 6.5 * s)
    gr.setColor(0.16 + m, 0.30, 0.68, a)
    gr.circle("fill", cx - 18 * s, cy - 8 * s, 5 * s); gr.circle("fill", cx + 18 * s, cy - 8 * s, 5 * s)
    local pul = 0.6 + 0.4 * math.sin(tiempo * 6)
    gr.setColor(1, 0.15, 0.2, a * 0.35); gr.circle("fill", cx, cy - 1 * s, 5 * s)
    gr.setColor(1, 0.25 * pul, 0.2, a); gr.circle("fill", cx, cy - 1 * s, 3 * s)
    gr.setColor(0.14 + m, 0.26, 0.60, a); r_(-10, -27, 20, 16)
    gr.setColor(0.55 + m, 0.60, 0.70, a); r_(-10, -27, 20, 2); r_(-1, -27, 2, 5)
    gr.setColor(0.03, 0.04, 0.10, a); r_(-8, -22, 16, 6)
    gr.setColor(0.42, 0.46, 0.56, a); r_(-6, -14, 12, 2)
    gr.setColor(1, 0.1, 0.15, a * (0.25 + 0.2 * pul)); gr.circle("fill", cx - 4 * s, cy - 19 * s, 3.5 * s); gr.circle("fill", cx + 4 * s, cy - 19 * s, 3.5 * s)
    gr.setColor(1, 0.2 + 0.3 * pul, 0.2, a); r_(-6, -20, 4, 2); r_(2, -20, 4, 2)
    gr.setColor(1, 0.80, 0.22, a); r_(-11, -31, 22, 4)
    gr.polygon("fill", cx - 11 * s, cy - 31 * s, cx - 8 * s, cy - 38 * s, cx - 5 * s, cy - 31 * s)
    gr.polygon("fill", cx - 3 * s, cy - 31 * s, cx, cy - 40 * s, cx + 3 * s, cy - 31 * s)
    gr.polygon("fill", cx + 5 * s, cy - 31 * s, cx + 8 * s, cy - 38 * s, cx + 11 * s, cy - 31 * s)
    gr.setColor(1, 0.97, 0.66, a); r_(-11, -31, 22, 1)
    gr.setColor(0.9, 0.24, 0.28, a); r_(-7, -30, 2, 2); r_(5, -30, 2, 2)
    gr.setColor(0.70, 0.42, 1, a); r_(-1, -30, 2, 2)
    gr.setColor(1, 1, 1, 1)
end
-- dibujo de una DOOMSITA (cristal rojo y morado que brilla)
function V3.dibCristal(x, y)
    local gr = love.graphics
    local b = math.floor(math.sin(tiempo * 4 + x) * 1.5)
    y = y + b
    color(C.rosa, 0.25 + 0.15 * math.sin(tiempo * 6)); gr.circle("fill", x + 3.5, y + 3.5, 5)
    color(C.rojo); gr.polygon("fill", x + 3.5, y, x + 7, y + 3.5, x + 3.5, y + 7)
    color(C.morado); gr.polygon("fill", x + 3.5, y, x, y + 3.5, x + 3.5, y + 7)
    color(C.blanco); gr.rectangle("fill", x + 2, y + 2, 1, 2)
end

-- ---- dibujo en el mundo: EL REY y las DOOMSITAS
V3.frenteRey = NV.dibujarFrente
function NV.dibujarFrente(cx, cy)
    V3.frenteRey(cx, cy)
    for _, p in ipairs(V3.cristales) do V3.dibCristal(math.floor(p.x), math.floor(p.y)) end
    local r = V3.rey
    if r then
        color(C.negro, 0.35); love.graphics.ellipse("fill", r.x + 13, r.y + r.h, 12, 2)
        local herido = r.inv > 0 and math.floor(r.inv * 16) % 2 == 0
        V3.dibRey(r.x + 13, r.y + 20, 0.5, 1, herido)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- ---- HUD: barra de vida del REY, letrero de victoria y escenas de cine
V3.hudRey = NV.dibujarHUD
function NV.dibujarHUD()
    if not V3.cine then V3.hudRey() end   -- en la escena de cine no se ven los otros letreros
    local gr = love.graphics
    local r = V3.rey
    if r and not V3.cine then
        color(C.negro, 0.7); gr.rectangle("fill", 38, 182, 124, 16)
        textoCentro("REY DEL FIN", 183, 1, C.azul)
        color(C.oscuro); gr.rectangle("fill", 40, 192, 120, 4)
        color(C.rojo); gr.rectangle("fill", 40, 192, math.floor(120 * math.max(0, r.hp) / r.hpMax), 4)
    end
    if V3.reyGanoT > 0 and estado == "jugando" and not V3.cine then
        local a = math.min(1, V3.reyGanoT)
        color(C.negro, 0.75 * a); gr.rectangle("fill", 0, 56, W, 44)
        textoArcoiris("DERROTASTE", 60, 2, true)
        textoCentro("AL REY DEL FIN!", 77, 1, C.amarillo, a)
        -- textoCentro("+" .. V3.REY_PREMIO .. " CHISPAS   +" .. V3.REY_DOOMSITAS .. " DOOMSITAS", 88, 1, C.rosa, a)   (antes)
        textoCentro(V3.TXT_REY, 88, 1, C.rosa, a)   -- (3.0) texto fijo
    end
    if V3.cine and estado == "jugando" then V3.dibCine(V3.cine) end
    gr.setColor(1, 1, 1, 1)
end
function V3.dibCine(c)
    local gr = love.graphics
    local parpadeo = math.floor(tiempo * 5) % 2 == 0
    local barra = math.floor(26 * math.min(1, c.t / 0.35))
    color(C.negro, 0.4); gr.rectangle("fill", 0, 0, W, H)
    local tx, ty = rnd(-1, 1), rnd(-1, 1)
    local cy, a, rojo = 112, 1, false
    if c.modo == "entra" then
        local p = math.min(1, c.t * 1.4)
        cy = 112 - (1 - p) * (1 - p) * 90; a = math.min(1, c.t * 2.5)
    elseif c.modo == "cae" then
        cy = 112 + c.t * 12; a = math.max(0.15, 1 - c.t / c.dur); rojo = math.floor(c.t * 10) % 2 == 0
        tx, ty = rnd(-3, 3), rnd(-2, 2)
    end
    V3.dibRey(100 + tx, cy + ty, 2, a, rojo)
    color(C.negro); gr.rectangle("fill", 0, 0, W, barra); gr.rectangle("fill", 0, H - barra, W, barra)
    if barra >= 26 then
        local tw = textoAncho(c.titulo, 2)
        texto(c.titulo, 100 - math.floor(tw / 2) + 1, 8, 2, C.negro)
        texto(c.titulo, 100 - math.floor(tw / 2), 7, 2, parpadeo and C.rojo or C.amarillo)
        local i = math.min(#c.frases, math.floor(c.t / c.dur * #c.frases) + 1)
        local f = c.frases[i]
        texto("REY DEL FIN:", 6, H - 24, 1, C.azul)
        textoCentro(f, H - 15, 2, C.blanco)
    end
end

-- =====================================================================
-- (3.0) MAS COSAS (Maximo: "mejora los juegos, anadele mas cosas, optimizalos")
--   * ESTRELLAS FUGACES: a veces cruzan el cielo estrellas; si agarras una: +25 CHISPAS.
--   * GRAVEDAD LUNAR: a veces un nivel tiene poca gravedad (saltas altisimo y caes despacio).
--   * RACHA: si terminas niveles seguidos sin caerte, ganas chispas extra (+10 por nivel de racha, hasta +50).
--   * CONFETI al terminar un nivel (30 papelitos, sin crear tablas).
--   * Mejor racha guardada y un trofeo nuevo... en el letrero de NIVEL COMPLETO.
-- Y optimizaciones para la consola (textos que se armaban cada cuadro ahora se guardan).
-- =====================================================================
V3.fugaces, V3.fugacesLibres = {}, {}
V3.fugazT, V3.fugazSpawn = 0, 0
V3.racha = 0
V3.rachaBono = 0
V3.VACIA = {}
V3.colFugaz = {C.amarillo, C.blanco, C.cian}
V3.TXT_DD = "AL DOOMSDAY!  +" .. V3.DD_PREMIO .. " CHISPAS"
V3.TXT_REY = "+" .. V3.REY_PREMIO .. " CHISPAS   +" .. V3.REY_DOOMSITAS .. " DOOMSITAS"

-- eventos nuevos al empezar un nivel (si no toco otro evento)
V3.iniciarMas = NV.iniciar
function NV.iniciar()
    V3.jNivel = nil
    V3.fugazT = 0
    for i = #V3.fugaces, 1, -1 do V3.fugacesLibres[#V3.fugacesLibres + 1] = V3.fugaces[i]; V3.fugaces[i] = nil end
    local forzar = V3.forzar
    V3.iniciarMas()
    local def = nivel.def
    if V3.dd.activo or j.oro or V3.lluviaT > 0 or def.jefe or def.omega or def.volver or def.secreta then return end
    if forzar == "fugaz" or (forzar == nil and rnd() < 0.07) then
        V3.fugazT, V3.fugazSpawn = 15, 1
        V3.letrero("ESTRELLAS FUGACES! +25 CADA UNA", C.cian)
    elseif (forzar == "luna" or (forzar == nil and rnd() < 0.05)) and not nivel.truco and not def.reto then
        FIS.grav = FIS.grav * 0.62; FIS.caida = FIS.caida * 0.75
        V3.luna = true
        V3.letrero("GRAVEDAD LUNAR! SALTAS ALTISIMO", C.blanco)
    end
end

-- estrellas fugaces: cruzan en diagonal (como mucho 5 a la vez, se reusan)
V3.pasoMas = V3.paso
function V3.paso(dt)
    V3.pasoMas(dt)
    local fs = V3.fugaces
    if V3.fugazT > 0 then
        V3.fugazT = V3.fugazT - dt
        V3.fugazSpawn = V3.fugazSpawn - dt
        if V3.fugazSpawn <= 0 and #fs < 5 then
            V3.fugazSpawn = 1.3 + rnd() * 0.8
            local p = V3.fugacesLibres[#V3.fugacesLibres]
            if p then V3.fugacesLibres[#V3.fugacesLibres] = nil else p = {} end
            p.x = cam + rnd(40, W + 20); p.y = math.floor(NV.camY or 0) + rnd(-10, 20)
            p.vx, p.vy = -(45 + rnd() * 25), 32 + rnd() * 18
            fs[#fs + 1] = p
        end
    end
    if #fs == 0 then return end
    local fondo = math.floor(NV.camY or 0) + H + 10
    for i = #fs, 1, -1 do
        local p = fs[i]
        p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
        local toma = p.x + 7 > j.x and p.x - 1 < j.x + j.w and p.y + 7 > j.y and p.y - 1 < j.y + j.h
        if toma then
            run.chispas = run.chispas + (j.oro and 50 or 25)
            sonar(SFX.poder)
            chispazo(p.x + 3, p.y + 3, 10, V3.colFugaz)
            flotante("+25 ESTRELLA!", p.x - 20, p.y - 8, C.cian)
        end
        if toma or p.y > fondo or p.x < cam - 20 then
            fs[i] = fs[#fs]; fs[#fs] = nil; V3.fugacesLibres[#V3.fugacesLibres + 1] = p
        end
    end
end
V3.frenteMas = NV.dibujarFrente
function NV.dibujarFrente(cx, cy)
    V3.frenteMas(cx, cy)
    local fs = V3.fugaces
    if #fs == 0 then return end
    local gr = love.graphics
    for i = 1, #fs do
        local p = fs[i]
        local x, y = math.floor(p.x), math.floor(p.y)
        color(C.blanco, 0.25); gr.rectangle("fill", x + 6, y - 5, 6, 2)
        color(C.amarillo, 0.5); gr.rectangle("fill", x + 4, y - 3, 5, 2)
        color(C.amarillo); gr.rectangle("fill", x + 1, y, 5, 5)
        color(C.blanco); gr.rectangle("fill", x + 2, y + 1, 3, 3)
    end
    gr.setColor(1, 1, 1, 1)
end

-- RACHA: niveles seguidos sin caerte
V3.completarMas = V3.alCompletar
function V3.alCompletar()
    V3.completarMas()
    V3.rachaBono = 0
    if nivel.def.volver then return end
    if run.caidas == 0 then
        V3.racha = V3.racha + 1
        if V3.racha >= 2 then
            V3.rachaBono = math.min(50, V3.racha * 10)
            run.chispas = run.chispas + V3.rachaBono
        end
        if V3.racha > (save.mejorRacha or 0) then save.mejorRacha = V3.racha end
    else
        V3.racha = 0
    end
    V3.ctRun = nil
end
V3.cargarMas = V3.cargar
function V3.cargar(d)
    V3.cargarMas(d)
    save.mejorRacha = entero(d.mejorRacha, 0, 9999, 0)
end

-- en NIVEL COMPLETO: confeti y racha
V3.completoMas = V3.dibujarCompleto
function V3.dibujarCompleto()
    local gr = love.graphics
    local t = tiempo
    for k = 1, 30 do   -- confeti: la posicion sale de una cuenta (sin tablas nuevas)
        local x = (k * 37 + t * (18 + (k % 4) * 9)) % (W + 10) - 5
        local y = (k * 53 + t * (30 + (k % 5) * 8)) % (H + 10) - 5
        color(ARCOIRIS[k % #ARCOIRIS + 1], 0.85)
        gr.rectangle("fill", math.floor(x), math.floor(y), (k % 3 == 0) and 2 or 3, (k % 2 == 0) and 2 or 1)
    end
    V3.completoMas()
    if V3.rachaBono > 0 then
        if V3.rachaTxtN ~= V3.racha then V3.rachaTxtN = V3.racha; V3.rachaTxt = "RACHA X" .. V3.racha .. "  +" .. V3.rachaBono .. " CHISPAS" end
        color(C.negro, 0.6); gr.rectangle("fill", 0, 156, W, 12)
        textoCentro(V3.rachaTxt, 158, 1, (math.floor(t * 6) % 2 == 0) and C.naranja or C.amarillo)
    end
    gr.setColor(1, 1, 1, 1)
end

-- ---- optimizaciones: textos que antes se armaban en cada cuadro
-- NIVEL COMPLETO: se arman una vez
function V3.completoTxt()
    if V3.ctRun ~= run or V3.ctCh ~= run.chispas or V3.ctCa ~= run.caidas then
        V3.ctRun, V3.ctCh, V3.ctCa = run, run.chispas, run.caidas
        local t = math.floor(run.t)
        V3.ctChispas = "CHISPAS  " .. run.chispas
        V3.ctTiempo = string.format("TIEMPO   %d:%02d", math.floor(t / 60), t % 60)
        V3.ctCaidas = "CAIDAS   " .. run.caidas
    end
end
-- PERSONAJES: el letrero de arriba se arma cuando cambian las chispas (o cada medio segundo)
function V3.cabColores(sec)
    if V3.ccCh ~= save.chispas or tiempo - (V3.ccT or -9) > 0.5 or tiempo < (V3.ccT or 0) then
        V3.ccCh, V3.ccT = save.chispas, tiempo
        local sn, st = sec()
        V3.ccTxt = "CHISPAS " .. save.chispas .. "  GEMAS " .. gemasTotales() .. "/" .. GEMAS_TOTAL .. "  SECRETOS " .. sn .. "/" .. st
    end
    return V3.ccTxt
end
function V3.habTxt(hb)
    if not hb.txtH then hb.txtH = "HABILIDAD: " .. hb.txt end
    return hb.txtH
end
-- HUD: el nombre del nivel y el letrero del RETO se guardan en el nivel
function V3.codNivel()
    if not nivel.codTxt then
        nivel.codTxt = nivel.def.omega and "OMEGA" or (mundoDe(nivel.indice) .. "-" .. ((nivel.indice - 1) % 4 + 1))
    end
    return nivel.codTxt
end
function V3.retoTxt()
    if not nivel.retoTxt then
        nivel.retoTxt = nivel.def.reto and ("RETO: " .. (TRUCO_NOMBRE[nivel.truco] or "VIENTO") .. ", METEORITOS Y JEFE") or TRUCO_TXT[nivel.truco]
    end
    return nivel.retoTxt
end
-- HUD: solo se busca al jefe en la lista si el nivel tiene jefe
function V3.listaJefe()
    if V3.jNivel ~= nivel then
        V3.jNivel, V3.jHay = nivel, false
        for i = 1, #ents do if ents[i].tipo == "jefe" then V3.jHay = true; break end end
    end
    return V3.jHay and ents or V3.VACIA
end
-- PORTAL: "2/3" baterias
function V3.batTxt()
    local b, t = run.baterias or 0, nivel.totalBat or 0
    if V3.btB ~= b or V3.btT ~= t then V3.btB, V3.btT = b, t; V3.btS = b .. "/" .. t end
    return V3.btS
end
-- TROFEOS: se revisan cada medio segundo (no en cada cuadro)
function V3.revisarTrofeos()
    if tiempo - (V3.trT or -9) > 0.5 or tiempo < (V3.trT or 0) then
        V3.trT = tiempo
        local n = 0
        for _, t in ipairs(V3.TROFEOS) do
            t.ok = t[3]() and true or false
            if t.ok then n = n + 1 end
        end
        V3.trTxt1 = "TROFEOS " .. n .. "/" .. #V3.TROFEOS
        V3.trTxt2 = "DOOMSDAY: " .. (save.doomsdays or 0) .. "   DOOMSITAS: " .. (save.doomsitas or 0) .. "   RACHA: " .. (save.mejorRacha or 0)
    end
end
-- numeros al azar sin pasar por love.math.random (que hace basura y es mas lento en la consola).
-- Da los mismos tipos de numeros: rnd() de 0 a 1, rnd(n) de 1 a n, rnd(a, b) de a a b.
do
    local mr, fl = math.random, math.floor
    math.randomseed(os.time()); mr(); mr()
    -- rnd = love.math.random   (antes)
    rnd = function(l, u)   -- (3.0)
        local r = mr()
        if u then return fl(r * (u - l + 1)) + l elseif l then return fl(r * l) + 1 end
        return r
    end
end

-- =====================================================================
-- (menu) TITULO COMO EL DE EXCAVABOT (pedido de Maximo: "mejora el menu de los juegos, como el de Excavabot")
--  * Atras pasa una escena del juego: MAXI corre por la pradera y brinca al ERIZO, un PAJARO cruza
--    el cielo y suben CHISPAS del pasto.
--  * Logo SALTABOT con letras que suben y bajan y su sombra. Abajo una franja con la historia.
--  * Cada opcion en su panel; la elegida brilla y tiene flechas > < que se mueven.
--  * Barra de progreso: CHISPAS, ESTRELLAS, GEMAS y SECRETOS (el texto se arma solo cuando cambia).
--  * Las opciones y lo que hacen NO cambiaron. Todo vive en la tabla MENU3 (casi 200 locales).
-- =====================================================================
MENU3 = MENU3 or {}
MENU3.LOGO = {"S", "A", "L", "T", "A"}
MENU3.BOT = {"B", "O", "T"}
MENU3.HIST = {"VOLTIO APAGO LA ISLA PIXEL.", "AYUDA A MAXI A LLEGAR A SU TORRE!"}
MENU3.pv = {-1, -1, -1, -1, -1, -1}   -- numeros de la barra (para saber si cambiaron)
MENU3.l1, MENU3.l2, MENU3.revT = "", "", 0
MENU3.N_CHISPAS = 8                   -- tope de chispitas en el fondo

-- flechas > < que se mueven (para todos los menus)
function MENU3.flechas(x1, x2, y, col)
    local b = math.floor(tiempo * 4) % 2
    texto(">", x1 + b, y, 1, col or C.amarillo)
    texto("<", x2 - b, y, 1, col or C.amarillo)
end

-- la barra de progreso: se revisa 2 veces por segundo y el texto se arma solo si algo cambio
function MENU3.progreso()
    if tiempo < MENU3.revT and MENU3.l1 ~= "" then return end
    MENU3.revT = tiempo + 0.5
    local sn, st = secretosTotales()
    local v = MENU3.pv
    local a, b, c, d = save.chispas, NV.estrellasTotales(), gemasTotales(), sn
    if a ~= v[1] or b ~= v[2] or c ~= v[3] or d ~= v[4] or st ~= v[5] then
        v[1], v[2], v[3], v[4], v[5] = a, b, c, d, st
        MENU3.l1 = "CHISPAS " .. a .. "   ESTRELLAS " .. b .. "/" .. (#NIVELES * 3)
        MENU3.l2 = "GEMAS " .. c .. "/" .. GEMAS_TOTAL .. "   SECRETOS " .. d .. "/" .. st
    end
end

-- escena de fondo: MAXI corre y brinca al ERIZO, un pajaro y chispas (nada se crea en cada cuadro)
function MENU3.escena()
    local lg = love.graphics
    local t = tiempo
    if not MENU3.eh then MENU3.eh = SPR.erizo1:getHeight(); MENU3.pw = SPR.pajaro1:getWidth() end
    -- pajaro en el cielo
    local px = (150 - t * 22) % 290 - 40
    lg.setColor(1, 1, 1, 1)
    lg.draw((math.floor(t * 6) % 2 == 0) and SPR.pajaro1 or SPR.pajaro2, math.floor(px), math.floor(96 + math.sin(t * 3) * 3))
    -- chispas que suben del pasto (tope MENU3.N_CHISPAS)
    local AT = atlasDe(1)
    for k = 1, MENU3.N_CHISPAS do
        local ph = (t * 0.3 + k * 0.125) % 1
        local cx = (k * 53) % 190 + 2 + math.sin(t * 2 + k) * 3
        lg.setColor(1, 1, 1, math.sin(ph * math.pi))
        lg.draw(AT.img, (k % 2 == 0) and AT.q.chispa1 or AT.q.chispa2, math.floor(cx), math.floor(150 - ph * 46))
    end
    -- el ERIZO camina a la izquierda
    local ex = (170 - t * 16) % 250 - 30
    lg.setColor(1, 1, 1, 1)
    lg.draw((math.floor(t * 5) % 2 == 0) and SPR.erizo1 or SPR.erizo2, math.floor(ex), 160 - MENU3.eh)
    -- MAXI corre a la derecha y lo brinca
    local mx = (t * 28) % 250 - 25
    local d = ex + 4 - (mx + 5)
    local h, cuadro = 0, (math.floor(t * 8) % 2 == 0) and "paso1" or "paso2"
    if d > -8 and d < 22 then
        local f = (d - 7) / 15
        h = math.floor(14 * (1 - f * f))
        cuadro = (d > 7) and "salto" or "cae"
    end
    color(C.negro, 0.3); lg.rectangle("fill", math.floor(mx) + 1, 159, 8, 1)   -- sombrita
    dibujarMaxi(mx, 148 - h, cuadro, 1)
end

function MENU3.titulo()
    local lg = love.graphics
    dibujarFondo(1, tiempo * 15)
    local M = MUNDOS[1]
    color(M.pasto); lg.rectangle("fill", 0, 160, W, 4)
    color(M.tierra); lg.rectangle("fill", 0, 164, W, 36)
    MENU3.escena()
    -- logo con letras que suben y bajan, con sombra
    panel(20, 8, 160, 42, C.amarillo)
    local L = MENU3.LOGO
    local x = 100 - math.floor(textoAncho("SALTA", 4) / 2)
    for i = 1, #L do
        local ch = L[i]
        local dy = math.floor(math.sin(tiempo * 3 + i) * 2)
        texto(ch, x + 2, 12 + dy + 2, 4, C.negro, 0.6)
        texto(ch, x, 12 + dy, 4, ARCOIRIS[(i - 1) % 6 + 1])
        x = x + (#glifo(ch)[1] + 1) * 4
    end
    local B = MENU3.BOT
    x = 100 - math.floor(textoAncho("BOT", 2) / 2)
    for i = 1, #B do
        local ch = B[i]
        local dy = math.floor(math.sin(tiempo * 3 + i + 3) * 1)
        texto(ch, x + 1, 36 + dy + 1, 2, C.negro, 0.6)
        texto(ch, x, 36 + dy, 2, C.amarillo)
        x = x + (#glifo(ch)[1] + 1) * 2
    end
    -- franja con la historia (cambia cada 4 segundos)
    color(C.negro, 0.55); lg.rectangle("fill", 24, 51, 152, 9)
    textoCentro(MENU3.HIST[math.floor(tiempo / 4) % 2 + 1], 53, 1, C.blanco)
    -- opciones: cada una en su panel
    for i, op in ipairs(TITULO_OPS) do
        local sel = i == menu.titulo
        local y = 63 + (i - 1) * 9
        panel(54, y, 92, 8, sel and C.amarillo or C.oscuro)
        if sel then
            color(C.amarillo, 0.18); lg.rectangle("fill", 55, y + 1, 90, 6)
            MENU3.flechas(46, 151, y + 2)
        end
        if op == "TORRE OMEGA" and not NV.omegaAbierta() then
            textoCentro("OMEGA: GANA 5 RETOS", y + 2, 1, sel and C.amarillo or C.gris)
        elseif op == "TORRE OMEGA" then
            textoArcoiris(save.omega and "TORRE OMEGA *" or "TORRE OMEGA", y + 2, 1)
        elseif op == "LOGROS" then
            textoCentro(NV.LG.textoMenu(), y + 2, 1, sel and C.amarillo or C.blanco)   -- (logros) "LOGROS  120 PM"
        elseif op == "FORJA" then   -- (4.0) "FORJA !" si ya puedes fabricar algo
            textoCentro(V3.V4.FJ.textoMenu(), y + 2, 1, sel and C.naranja or C.blanco)
        else
            textoCentro(op, y + 2, 1, sel and C.amarillo or C.blanco)
        end
    end
    -- barra de progreso
    MENU3.progreso()
    color(C.negro, 0.6); lg.rectangle("fill", 0, 166, W, 18)
    textoCentro(MENU3.l1, 168, 1, C.amarillo)
    textoCentro(MENU3.l2, 176, 1, C.cian)
    botones(NV.bl("+|ELEGIR|A|ACEPTAR"), 189)
    -- texto("V3.0", 181, 3, 1, C.negro, 0.7); texto("V3.0", 180, 2, 1, C.gris)   (antes)
    texto("V4.0", 181, 3, 1, C.negro, 0.7); texto("V4.0", 180, 2, 1, C.naranja)   -- (4.0)
    V3.V4.dibujarAvisoTitulo(155)   -- (4.0) EVENTO DOOMSDAY: QUEDAN N DIAS (y lo NUEVO de la 4.0)
    if (save.doomsdays or 0) > 0 then texto(NV.num("DOOMSDAY X", save.doomsdays), 2, 2, 1, C.rojo) end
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
-- ---- lo de este juego (Salto Maximot) ----
DMus.TONO, DMus.PULSO = 2, 0.3
DMus.BPM_DOOM, DMus.BPM_JEFE = 160, 182
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {2, 3, 1, 4}, {3, 4, 1, 2}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en V3.dd (activo; "espera" es un momentito antes del aviso, ahi todavia no empieza).
-- Si aguantas la cuenta, V3.reyT cuenta y EL REY DEL FIN habla (escena "habla"), pelea (V3.rey)
-- y se cae (escena "cae").
function DMus.quiere()
    if V3.rey then return DMus.jefe end
    local c = V3.cine
    if c and (c.modo == "habla" or c.modo == "cae") then return DMus.jefe end
    if V3.reyT then return DMus.doom end
    local dd = V3.dd
    if dd and dd.activo and dd.fase ~= "espera" then return DMus.doom end
    return nil
end
-- la musica de siempre es musicaActual (la pone tocarMusica con volumen 0.7)
function DMus.normal() return musicaActual end
-- AJUSTES solo tiene SONIDO (apaga todo con love.audio.setVolume): no hay que hacer nada aqui
function DMus.ajuste() return 1 end
function DMus.pausado()
    if estado == "pausa" then return "pausa" end
    if estado ~= "jugando" then return "menu" end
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
-- (texturas) (idea de Maximo) TEXTURAS NUEVAS: la tierra, la piedra, la roca y los ladrillos con mas detalle
--   Se pintan UNA vez en el atlas de cada mundo (NV.pixelTile ya hizo el dibujo; aqui solo se le agrega):
--   motitas claras y oscuras con una semilla fija por lugar (no parpadea), una piedrita con luz y sombra
--   en la variante 2 y una grieta con su orilla clara en la variante 3. Nada cuesta por cuadro.
-- =====================================================================
NV.TEX = {}
NV.TEX.CUERPO = {tierra = 1, tierra2 = 2, tierra3 = 3, techo = 1, pasto = 1, pasto2 = 2, pasto3 = 3,
    pastoI = 1, pastoD = 1, pastoID = 1, ladrillo = 4, rompible = 4, usado = 4}
function NV.TEX.hash(x, y) return (x * 92821 + y * 68917 + (x * y) % 13 * 7919) % 997 end
function NV.TEX.tile(img, ox, nombre, M, m)
    local v = NV.TEX.CUERPO[nombre]
    if not v or m == 3 then return end   -- (las nubes del CIELO se quedan lisas)
    local fuerza = (m == 5 or m == 6) and 0.5 or 1   -- metal e hielo: mas suave
    local function mult(x, y, f)
        if x < 0 or y < 0 or x >= T or y >= T then return end
        local r, g, b, a = img:getPixel(ox + x, y)
        if a == 0 then return end
        f = 1 + (f - 1) * fuerza
        img:setPixel(ox + x, y, math.min(1, r * f), math.min(1, g * f), math.min(1, b * f), a)
    end
    local y0 = (nombre:sub(1, 5) == "pasto") and 5 or 0   -- en el pasto solo la tierra de abajo
    for y = y0, T - 1 do
        for x = 0, T - 1 do
            local h = NV.TEX.hash(ox + x + m * 131, y + v * 17)
            if h % 11 == 0 then mult(x, y, 1.14) elseif h % 13 == 0 then mult(x, y, 0.8) end
        end
    end
    if v == 2 and (m == 1 or m == 2 or m == 4) then
        -- piedrita: luz arriba a la izquierda y sombra abajo a la derecha
        mult(5, 6, 1.3); mult(6, 6, 1.15); mult(5, 7, 1.08); mult(6, 7, 0.9)
        mult(7, 7, 0.68); mult(6, 8, 0.68); mult(7, 8, 0.75)
    elseif v == 3 and m ~= 5 and m ~= 6 then
        -- grieta: raya oscura con su orilla clara justo abajo
        local G = {{1, 6}, {2, 6}, {3, 7}, {4, 7}, {5, 8}}
        for _, p in ipairs(G) do mult(p[1], p[2], 0.55); mult(p[1], p[2] + 1, 1.18) end
    elseif v == 4 and m ~= 5 then
        -- ladrillos: algun pixel de desgaste en la orilla
        mult(1, 1, 1.2); mult(8, 8, 0.7)
    end
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de SALTO MAXIMOT
--   y donde se ganan. Los 10 TROFEOS de la 3.0 siguen igual y ahora tambien dan su logro nuevo.
--   Todo vive en NV.LG y NV.LGX (no gasta locales).
-- =====================================================================
NV.LGX = {}
NV.LGX.LISTA = {
    -- saltar
    {id = "primer_salto",  nombre = "PRIMER BRINCO",      txt = "SALTA POR PRIMERA VEZ",            pts = 10,  cuenta = "saltos", meta = 1},
    {id = "saltos_1000",   nombre = "PIERNAS DE RESORTE", txt = "SALTA 1000 VECES",                 pts = 25,  cuenta = "saltos", meta = 1000},
    {id = "saltos_10000",  nombre = "CANGURO DE METAL",   txt = "SALTA 10000 VECES",                pts = 100, cuenta = "saltos", meta = 10000},
    {id = "doble",         nombre = "DOBLE BRINCO",       txt = "HAZ UN DOBLE SALTO",               pts = 10},
    {id = "resortes_50",   nombre = "BOING BOING",        txt = "REBOTA 50 VECES EN RESORTES",      pts = 25,  cuenta = "resortes", meta = 50},
    -- pisar enemigos
    {id = "pisar_1",       nombre = "PISOTON",            txt = "PISA A UN ENEMIGO",                pts = 10,  cuenta = "pisar", meta = 1},
    {id = "pisar_200",     nombre = "APLASTADOR",         txt = "PISA A 200 ENEMIGOS",              pts = 50,  cuenta = "pisar", meta = 200},
    {id = "pisar_2000",    nombre = "MARTILLO DE MAXI",   txt = "PISA A 2000 ENEMIGOS",             pts = 100, cuenta = "pisar", meta = 2000},
    {id = "combo_5",       nombre = "COMBO X5",           txt = "PISA 5 ENEMIGOS SIN TOCAR PISO",   pts = 25},
    -- avance
    {id = "nivel_1",       nombre = "PRIMER NIVEL",       txt = "COMPLETA UN NIVEL",                pts = 10},
    {id = "niveles_10",    nombre = "VIAJERO",            txt = "COMPLETA 10 NIVELES",              pts = 25,  meta = 10},
    {id = "jefe_1",        nombre = "CAZAJEFES",          txt = "VENCE A TU PRIMER JEFE",           pts = 25},
    {id = "voltio",        nombre = "HEROE DE LA ISLA",   txt = "VENCE A MEGA VOLTIO",              pts = 100},
    {id = "glacio",        nombre = "REY DEL HIELO",      txt = "VENCE A GLACIO",                   pts = 100},
    {id = "racha_5",       nombre = "EN RACHA",           txt = "HAZ UNA RACHA X5",                 pts = 25,  meta = 5},
    -- chispas, gemas, estrellas y secretos
    {id = "chispas_1000",  nombre = "BOLSILLO LLENO",     txt = "JUNTA 1000 CHISPAS EN TOTAL",      pts = 10,  meta = 1000},
    {id = "chispas_5000",  nombre = "MILLONARIO",         txt = "JUNTA 5000 CHISPAS EN TOTAL",      pts = 50,  meta = 5000},
    {id = "gema_1",        nombre = "GEMA ESCONDIDA",     txt = "ENCUENTRA UNA GEMA",               pts = 10},
    {id = "gemas_33",      nombre = "CAZAGEMAS",          txt = "JUNTA TODAS LAS GEMAS",            pts = 100},
    {id = "estrellas_30",  nombre = "ESTRELLA",           txt = "JUNTA 30 ESTRELLAS",               pts = 50,  meta = 30},
    {id = "explorador",    nombre = "EXPLORADOR",         txt = "ENCUENTRA 5 SALAS SECRETAS",       pts = 50,  meta = 5},
    -- tienda
    {id = "arma_1",        nombre = "ARMADO",             txt = "CONSIGUE UN ARMA",                 pts = 10},
    {id = "mejora_1",      nombre = "MEJORADO",           txt = "COMPRA UNA MEJORA",                pts = 10},
    {id = "super_maxi",    nombre = "SUPER MAXI",         txt = "COMPRA TODAS LAS MEJORAS",         pts = 100},
    {id = "color_1",       nombre = "NUEVO LOOK",         txt = "CONSIGUE OTRO PERSONAJE",          pts = 10},
    -- retos y TORRE OMEGA
    {id = "reto_1",        nombre = "RETADOR",            txt = "GANA UN NIVEL RETO",               pts = 25},
    {id = "omega",         nombre = "CAMPEON OMEGA",      txt = "GANA LA TORRE OMEGA",              pts = 100},
    -- DOOMSDAY y REY DEL FIN
    {id = "doom_1",        nombre = "PRIMER DOOMSDAY",    txt = "SOBREVIVE A UN DOOMSDAY",          pts = 25},
    {id = "rey_fin",       nombre = "REY DEL FIN",        txt = "VENCE AL REY DEL FIN",             pts = 100},
    {id = "doomsitas_10",  nombre = "CRISTAL MALDITO",    txt = "JUNTA 10 DOOMSITAS",               pts = 25,  meta = 10},
    -- (4.0) CHOQUE DE PLANETAS, FORJA, COFRES y BLOQUES
    {id = "forja_1",       nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",         pts = 10,  meta = 1},
    {id = "forja_10",      nombre = "HERRERO",            txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 25,  meta = 10},
    {id = "blaster_ds",    nombre = "CANON DEL FIN",      txt = "FABRICA EL BLASTER DOOMSITA",      pts = 50},
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",           pts = 25},
    {id = "choque",        nombre = "CHOQUE DE PLANETAS", txt = "MIRA COMO CHOCAN LOS PLANETAS",    pts = 25},
    {id = "bloques_30",    nombre = "CONSTRUCTOR",        txt = "PON 30 BLOQUES DE LA FORJA",       pts = 25,  cuenta = "bloques", meta = 30},
    {id = "rey_rayo",      nombre = "TIRO AL REY",        txt = "PEGALE AL REY DEL FIN CON RAYOS",  pts = 25,  secreto = true},
    -- secretos
    {id = "caidas_25",     nombre = "OTRA VEZ!",          txt = "PIERDE 25 VIDAS",                  pts = 10,  secreto = true, cuenta = "caidas", meta = 25},
    {id = "perfecto",      nombre = "SIN UN RASGUNO",     txt = "GANA UN NIVEL SIN CAERTE",         pts = 25,  secreto = true},
    {id = "arcoiris",      nombre = "MAXI ARCOIRIS",      txt = "JUEGA CON MAXI ARCOIRIS",          pts = 50,  secreto = true},
}
-- cada salto y cada resorte (se envuelve NV.jugo, que ya recibe lo que paso en el cuadro)
NV.LGX.jugo = NV.jugo
function NV.jugo(dt, ev, a, b)
    if NV.LG and ev then
        if ev.salto then
            NV.LG.sumar("saltos", 1)
            if ev.salto == "doble" then NV.LG.ganar("doble") end
        end
        if ev.resorte then NV.LG.sumar("resortes", 1) end
    end
    return NV.LGX.jugo(dt, ev, a, b)
end
-- cada enemigo pisado (NV.combo se llama en cada pisoton)
NV.LGX.combo = NV.combo
function NV.combo(e)
    NV.LGX.combo(e)
    if NV.LG then NV.LG.sumar("pisar", 1) end
end
-- cada medio segundo: los contadores y TROFEOS que el juego ya guarda
function NV.LGX.revisar()
    local LG = NV.LG
    if not save or not save.niveles then return end
    local hechos, jefe = 0, false
    for i, n in ipairs(NIVELES) do
        local s = save.niveles[i]
        if s and s.hecho then
            hechos = hechos + 1
            if n.jefe then
                jefe = true
                if n.nombre == "MEGA VOLTIO" then LG.ganar("voltio") end
                if n.glacio then LG.ganar("glacio") end
            end
        end
    end
    if hechos >= 1 then LG.ganar("nivel_1") end
    LG.progreso("niveles_10", hechos)
    if jefe or save.terminado then LG.ganar("jefe_1") end
    if save.terminado then LG.ganar("voltio") end
    LG.progreso("racha_5", save.mejorRacha or 0)
    LG.progreso("chispas_1000", save.chispasTotal or 0)
    LG.progreso("chispas_5000", save.chispasTotal or 0)
    local g = gemasTotales()
    if g >= 1 then LG.ganar("gema_1") end
    if g >= GEMAS_TOTAL then LG.ganar("gemas_33") end
    LG.progreso("estrellas_30", NV.estrellasTotales())
    LG.progreso("explorador", (secretosTotales()))
    if (save.mejorCombo or 0) >= 5 then LG.ganar("combo_5") end
    if next(save.armas or {}) then LG.ganar("arma_1") end
    local todas, una = true, false
    for _, m in ipairs(NV.MEJORAS) do if save.mejoras[m.id] then una = true else todas = false end end
    if una then LG.ganar("mejora_1") end
    if todas then LG.ganar("super_maxi") end
    local np = 0
    for _ in pairs(save.skins or {}) do np = np + 1 end
    if np >= 2 then LG.ganar("color_1") end
    if save.skin == "arcoiris" and estado == "jugando" then LG.ganar("arcoiris") end
    if next(save.retos or {}) then
        for _, v in pairs(save.retos) do if v then LG.ganar("reto_1") end end
    end
    if save.omega then LG.ganar("omega") end
    if V3.V4 then V3.V4.revisarLogros(LG) end   -- (4.0) FORJA
    -- DOOMSDAY y REY DEL FIN (los TROFEOS de la 3.0)
    if (save.doomsdays or 0) >= 1 then LG.ganar("doom_1") end
    if (save.reyesFin or 0) >= 1 then LG.ganar("rey_fin") end
    LG.progreso("doomsitas_10", save.doomsitas or 0)
    -- secretos: cada vida perdida (MAXI cae 1.1 s) y un nivel sin caerte
    if j and j.muerto then
        if NV.LGX.muerto ~= j then NV.LGX.muerto = j; LG.sumar("caidas", 1) end
    elseif NV.LGX.muerto == j then NV.LGX.muerto = nil end
    if estado == "completo" and run and (run.caidas or 0) == 0 and nivel and not nivel.def.volver then LG.ganar("perfecto") end
end
-- el fondo de la pantalla de LOGROS: el mismo del titulo (la pradera, MAXI que corre y brinca al erizo)
function NV.LGX.fondo()
    local lg = love.graphics
    dibujarFondo(1, tiempo * 15)
    local M = MUNDOS[1]
    color(M.pasto); lg.rectangle("fill", 0, 160, W, 4)
    color(M.tierra); lg.rectangle("fill", 0, 164, W, 36)
    MENU3.escena()
end
NV.LG = require("logros")
NV.LG.iniciar({
    juego = "saltomaximot", ancho = W, alto = H,
    lista = NV.LGX.LISTA,
    fondo = NV.LGX.fondo,
    actualizarFondo = function(dt) tiempo = tiempo + dt end,   -- MAXI sigue corriendo atras
    revisar = NV.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
NV.LG.enganchar()
-- la opcion LOGROS en el TITULO (antes de AJUSTES) y en la PAUSA (antes de SALIR AL MAPA)
table.insert(TITULO_OPS, #TITULO_OPS - 1, "LOGROS")
table.insert(PAUSA_OPS, #PAUSA_OPS, "LOGROS")
-- (logros) fin
-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: la escena de cine ahora es de PLANETAS QUE CHOCAN y el REY DEL FIN trae su
--     MASCARA DE METAL y TRAJE AZUL (evento.lua, el mismo archivo en todos los juegos).
--     Mientras dura la OLA DE LAVA caen pedazos de planeta ardiendo.
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega el DOOMSDAY.
--   * LA FORJA (forja.lua): con DOOMSITA, CHISPAS y TORNILLOS se fabrican armas, armaduras,
--     municion, BLOQUES (plataformas y resortes que pones con Y) y objetos. En el TITULO y la PAUSA.
--   * COFRES de MADERA, HIERRO, ORO y DOOMSITA en los niveles (con animacion al abrirse).
--   * NUEVO: personaje FORJADOR, LLUVIA DE TORNILLOS y la BRUJULA DE GEMAS.
--   Todo vive en V3.V4 (el archivo ya casi no tiene variables locales libres).
-- =====================================================================
V3.V4 = {
    tornis = {}, tornisLibres = {},             -- LLUVIA DE TORNILLOS (se reusan)
    tlT = 0, tlSpawn = 0,
    BLOQUES = {"plataformas", "resortes"},
    LETRA_BLOQUE = {plataformas = "=", resortes = "S"},
    NOMBRE_BLOQUE = {plataformas = "PLATAFORMA", resortes = "RESORTE"},
    bloque = 1, bruT = 0, bru = {ok = false, x = 0, y = 0},
    TORNI = {0.72, 0.78, 0.88},
    COLS_DS = {{0.7, 0.2, 1}, {1, 0.15, 0.3}, {1, 0.7, 1}},
    COLS_ORO = {C.amarillo, C.naranja, C.blanco},
    COLS_TORNI = {{0.72, 0.78, 0.88}, C.blanco, {0.45, 0.5, 0.6}},
    COLS_BLOQUE = {C.amarillo, C.blanco, {0.72, 0.78, 0.88}},
    cache = {},
}
V3.V4.EV = require("evento")

-- ---------------------------------------------------------------- COFRES: dibujo horneado UNA vez
-- o orilla, L tapa clara, S brillo, W madera, G veta, B fleje, R remache, K candado, k cerradura
V3.V4.PAL_COFRE = {
    madera   = {o = {0.16, 0.09, 0.04}, L = {0.82, 0.57, 0.28}, S = {1, 0.95, 0.8}, W = {0.62, 0.38, 0.16}, G = {0.42, 0.24, 0.09},
                B = {0.52, 0.55, 0.6}, R = {0.88, 0.9, 0.95}, K = {1, 0.82, 0.2}, k = {0.35, 0.22, 0.05}},
    hierro   = {o = {0.1, 0.08, 0.08}, L = {0.62, 0.47, 0.32}, S = {1, 1, 1}, W = {0.46, 0.33, 0.22}, G = {0.3, 0.2, 0.12},
                B = {0.38, 0.43, 0.53}, R = {0.78, 0.84, 0.95}, K = {0.85, 0.88, 0.95}, k = {0.15, 0.15, 0.2}},
    oro      = {o = {0.2, 0.1, 0.02}, L = {0.62, 0.25, 0.18}, S = {1, 1, 0.8}, W = {0.45, 0.15, 0.12}, G = {0.3, 0.08, 0.07},
                B = {0.95, 0.72, 0.15}, R = {1, 0.95, 0.55}, K = {1, 0.2, 0.3}, k = {0.5, 0.05, 0.1}},
    doomsita = {o = {0.04, 0.01, 0.06}, L = {0.32, 0.13, 0.42}, S = {1, 0.85, 1}, W = {0.18, 0.07, 0.25}, G = {0.1, 0.03, 0.14},
                B = {0.7, 0.2, 1}, R = {1, 0.65, 1}, K = {1, 0.15, 0.3}, k = {1, 0.8, 0.85}},
}
V3.V4.TIPOS_COFRE = {"madera", "hierro", "oro", "doomsita"}
V3.V4.DIB_COFRE = {   -- 10 x 9: la tapa son las filas 1-4 y el cuerpo las 5-9 (la veta cambia en cada tipo)
    {".oooooooo.", "oSLLLLLLLo", "oLWGWWWGLo", "oBBBKKBBBo", "oRWWKkWWRo", "oBWGWWWGBo", "oBWWWGWWBo", "oRGWWWWGRo", "oooooooooo"},
    {".oooooooo.", "oLSLLLLLLo", "oLWWGWWWLo", "oBBBKKBBBo", "oRWGKkWWRo", "oBWWWGWWBo", "oBGWWWWGBo", "oRWWGWWWRo", "oooooooooo"},
}
function V3.V4.hornearCofres()
    local V4 = V3.V4
    local id = love.image.newImageData(40, 9)
    for t, nombre in ipairs(V4.TIPOS_COFRE) do
        local pal = V4.PAL_COFRE[nombre]
        local dib = V4.DIB_COFRE[(t % 2) + 1]
        for y = 1, 9 do
            local fila = dib[y]
            for x = 1, 10 do
                local c = pal[fila:sub(x, x)]
                if c then id:setPixel((t - 1) * 10 + x - 1, y - 1, c[1], c[2], c[3], 1) end
            end
        end
    end
    V4.imgCofre = love.graphics.newImage(id)
    V4.imgCofre:setFilter("nearest", "nearest")
    V4.qCofre, V4.qTapa, V4.qCuerpo = {}, {}, {}
    for t = 1, 4 do
        V4.qCofre[t] = love.graphics.newQuad((t - 1) * 10, 0, 10, 9, 40, 9)
        V4.qTapa[t] = love.graphics.newQuad((t - 1) * 10, 0, 10, 4, 40, 9)
        V4.qCuerpo[t] = love.graphics.newQuad((t - 1) * 10, 4, 10, 5, 40, 9)
    end
end
V3.V4.hornearCofres()

-- los cofres viven en el nivel (la SALA DEL TESORO tiene los suyos: uno de ORO)
function V3.V4.lista()
    local l = nivel.v4cofres
    if not l then
        l = {}
        nivel.v4cofres = l
        if nivel.def.volver then V3.V4.ponerCofre(3, 4, nivel.ancho - 4) end
    end
    return l
end
-- pone un cofre sobre un piso parejo entre las columnas desde y hasta
function V3.V4.ponerCofre(tipo, desde, hasta)
    local V4 = V3.V4
    local L = V4.lista()
    if #L >= 4 or not nivel or nivel.vertical then return nil end
    for _ = 1, 8 do   -- si el lugar no sirve, prueba un poco mas adelante
        local c, g = buscarPiso(nivel.mapa, nivel.ancho, desde, hasta, 2)
        if not c then return nil end
        local x, y = c * T, (g - 1) * T - 9
        local ok = not (nivel.portal and math.abs(nivel.portal.x - x) < 30)
        for _, o in ipairs(L) do if math.abs(o.x - x) < 20 then ok = false end end
        if ok then
            local cf = {x = x, y = y, w = 10, h = 9, tipo = tipo, abierto = false, t = 0}
            L[#L + 1] = cf
            return cf
        end
        desde = c + 3
        if desde >= hasta then return nil end
    end
    return nil
end
function V3.V4.tipoPorMundo(m)
    local r = rnd()
    if m >= 5 then return (r < 0.6) and 3 or 2 end
    if m >= 3 then return (r < 0.65) and 2 or ((r < 0.85) and 1 or 3) end
    return (r < 0.8) and 1 or 2
end
function V3.V4.abrirCofre(cf)
    local V4 = V3.V4
    local F = V4.FJ
    cf.abierto, cf.t = true, 0
    local cx, cy = cf.x + 5, cf.y + 3
    local ch, tor, ds = 0, 0, 0
    if cf.tipo == 1 then ch, tor = rnd(8, 15), rnd(1, 2)
    elseif cf.tipo == 2 then ch, tor = rnd(15, 25), rnd(2, 3)
    elseif cf.tipo == 3 then ch, tor = rnd(30, 45), rnd(3, 4); if rnd() < 0.35 then ds = 1 end
    else ch, tor, ds = rnd(10, 20), rnd(2, 4), rnd(3, 5) end
    run.chispas = run.chispas + ch
    V4.ganarTornillos(tor)
    if ds > 0 then save.doomsitas = math.min(999, (save.doomsitas or 0) + ds) end
    local txt
    if cf.tipo == 4 then
        txt = "COFRE DOOMSITA: +" .. ds .. " DS +" .. tor .. " TORNILLOS"
        if NV.LG then NV.LG.ganar("cofre_ds") end
        sonar(SFX.gema)
        chispazo(cx, cy, 18, V4.COLS_DS)
    else
        txt = "+" .. ch .. " CHISPAS  +" .. tor .. " TORNILLOS" .. ((ds > 0) and " +1 DS" or "")
        sonar(SFX.compra)
        chispazo(cx, cy, 10, V4.COLS_ORO)
    end
    V3.letrero(txt, (cf.tipo == 4) and C.rosa or C.amarillo)
    flotante("COFRE!", cf.x - 6, cf.y - 10, C.amarillo)
end
function V3.V4.ganarTornillos(n)
    local V4 = V3.V4
    if save.skin == "forjador" then n = n * 2 end   -- el FORJADOR junta el doble
    V4.FJ.agregar("tornillos", n)
    return n
end

-- ---------------------------------------------------------------- personaje nuevo: FORJADOR (con DOOMSITAS)
SKINS[#SKINS + 1] = {id = "forjador", nombre = "FORJADOR", costo = 0, doomsita = 15, cuerpo = "o"}
NV.CABEZAS.forjador = {"..........", "..yyyyyy..", ".byyyyyyb.", "bhaaaaaaAb", "bhzzzzzzAb",
                       "bazwzzwzAb", "bazzzzzzAb", "bakkkkkkAb", ".bAAAAAAb."}
HABILIDADES.forjador = {txt = "ESCUDO Y TORNILLOS DOBLES", escudo = true}
-- (su dibujo lo hace NV.cargarArte al cargar el juego, como los demas personajes)

-- ---------------------------------------------------------------- MEJORAS de la FORJA (al empezar y al reaparecer)
V3.V4.mejorasBase = NV.aplicarMejoras
function NV.aplicarMejoras(p)
    V3.V4.mejorasBase(p)
    local F = V3.V4.FJ
    if not F then return end
    if F.tiene("armadura") then p.escudo = true end                       -- ARMADURA DE TORNILLOS: escudo al empezar
    p.escudoExtra = F.tiene("armadura_ds") and 1 or 0                    -- ARMADURA DOOMSITA: el escudo aguanta un golpe mas
    if F.tiene("botas_lava") then p.lava = true end                       -- BOTAS ANTILAVA
end

-- golpes: ARMADURA DOOMSITA y BOMBA DE CHOQUE
V3.V4.danarBase = danar
danar = function()
    local V4 = V3.V4
    local F = V4.FJ
    if j.muerto or j.inv > 0 or (j.estrella or 0) > 0 then return V4.danarBase() end
    if j.escudo and (j.escudoExtra or 0) > 0 then
        j.escudoExtra = j.escudoExtra - 1
        j.inv = 1.5; j.flash = 0.12; temblor = math.max(temblor, 0.12)
        sonar(SFX.danio)
        chispazo(j.x + 3, j.y + 4, 10, V4.COLS_DS)
        flotante("ARMADURA DOOMSITA!", j.x - 30, j.y - 12, C.rosa)
        return
    end
    if not j.escudo and not j.poder and F.cantidad("bomba") > 0 then V4.bomba(); return end
    return V4.danarBase()
end
function V3.V4.bomba()
    local V4 = V3.V4
    V4.FJ.usar("bomba", 1)
    j.inv = 2; j.flash = 0.2
    temblor = math.max(temblor, 0.4)
    for _, e in ipairs(ents) do
        if not e.muerto and e.pisable ~= nil and e.tipo ~= "jefe" and e.tipo ~= "tiro"
            and math.abs(e.x - j.x) < 70 and math.abs(e.y - j.y) < 60 then
            e.muerto = true
            chispazo(e.x + 3, e.y + 3, 6, V4.COLS_DS)
        end
    end
    local r = V3.rey
    if r and r.inv <= 0 and math.abs(r.x + 13 - j.x) < 80 then
        r.hp = r.hp - 1; r.inv = 1
        if r.hp <= 0 then V3.reyVencido() end
    end
    chispazo(j.x + 3, j.y + 4, 30, V4.COLS_DS)
    sonar(SFX.onda)
    V3.letrero("BOMBA DE CHOQUE! TE SALVO", C.rosa)
    V4.FJ.guardar()
end

-- disparar: BLASTER (mas tiros y mas rapido) y BOLAS DE HIELO sin arma
V3.V4.dispararBase = NV.disparar
function NV.disparar()
    local V4 = V3.V4
    local F = V4.FJ
    if not j or j.muerto then return end
    NV.TIRO_MAX.rayo = F.tiene("blaster") and 5 or 3
    if not j.arma and F.cantidad("bolas") > 0 then   -- sin arma: una BOLA DE HIELO de la FORJA
        if (j.cadencia or 0) > 0 then return end
        local n0 = #ents
        j.arma = "nieve"
        V4.dispararBase()
        j.arma = nil
        if #ents > n0 then F.usar("bolas", 1) end
        return
    end
    V4.dispararBase()
    if j.arma == "rayo" and F.tiene("blaster") and (j.cadencia or 0) > 0 then j.cadencia = j.cadencia * 0.6 end
end

-- ---------------------------------------------------------------- BLOQUES: PLATAFORMA y RESORTE (boton Y)
function V3.V4.hayBloques()
    local F = V3.V4.FJ
    for _, id in ipairs(V3.V4.BLOQUES) do if F.cantidad(id) > 0 then return true end end
    return false
end
function V3.V4.padAbajo(boton)   -- un boton (o la cruceta abajo) del control esta apretado
    for _, js in ipairs(NV.joys) do
        if js:isGamepad() then
            if boton and js:isGamepadDown(boton) then return true end
            if not boton and (js:isGamepadDown("dpdown") or js:getGamepadAxis("lefty") > 0.5) then return true end
        end
    end
    return false
end
function V3.V4.ponerBloque()
    local V4 = V3.V4
    local F = V4.FJ
    local L = V4.BLOQUES
    if not V4.hayBloques() then sonar(SFX.golpe); V3.letrero("SIN BLOQUES: HAZLOS EN LA FORJA", C.gris); return end
    if love.keyboard.isDown("down", "s") or V4.padAbajo() then   -- ABAJO + Y: cambia de bloque
        for _ = 1, #L do
            V4.bloque = V4.bloque % #L + 1
            if F.cantidad(L[V4.bloque]) > 0 then break end
        end
        sonar(SFX.menu)
        V3.letrero("BLOQUE: " .. V4.NOMBRE_BLOQUE[L[V4.bloque]] .. " (" .. F.cantidad(L[V4.bloque]) .. ")", C.naranja)
        return
    end
    if F.cantidad(L[V4.bloque]) <= 0 then
        for k = 1, #L do if F.cantidad(L[k]) > 0 then V4.bloque = k; break end end
    end
    local id = L[V4.bloque]
    local ch = V4.LETRA_BLOQUE[id]
    local cc = math.floor((j.x + j.w / 2) / T) + 1
    local rf = math.floor((j.y + j.h - 0.01) / T) + 1   -- la fila donde estan los pies
    local c, r
    if not j.suelo then c, r = cc, rf + 1                -- en el aire: abajo de tus pies (un puente)
    elseif ch == "S" then c, r = cc + j.mira, rf         -- el RESORTE enfrente, en el piso
    else c, r = cc + j.mira, rf - 1 end                  -- la PLATAFORMA enfrente, un escalon arriba
    local ok = r >= 2 and r <= FILAS and c >= 1 and c <= nivel.ancho and nivel.mapa[r][c] == "."
    if ok and ch == "S" and j.suelo then ok = esSolido(tileEn(c, r + 1)) end
    if ok and nivel.portal and chocan({x = (c - 1) * T, y = (r - 1) * T, w = T, h = T}, nivel.portal) then ok = false end
    if not ok then sonar(SFX.golpe); V3.letrero("AQUI NO SE PUEDE PONER", C.gris); return end
    nivel.mapa[r][c] = ch
    NV.tc(c, r)
    F.usar(id, 1)
    sonar(SFX.compra)
    chispazo((c - 1) * T + 5, (r - 1) * T + 3, 6, V4.COLS_BLOQUE)
    if NV.LG then NV.LG.sumar("bloques", 1) end
end

-- botones: FORJA en el TITULO y en la PAUSA; Y (o la tecla C) pone bloques al jugar
V3.V4.accionBase = accion
accion = function(a)
    local V4 = V3.V4
    if estado == "jugando" and V4.FJ then
        if (a == "disparo" and V4.padAbajo("y") and V4.hayBloques()) or a == "reto" then
            if ultimo["bloque"] and tiempo - ultimo["bloque"] < 0.05 then return end
            ultimo["bloque"] = tiempo
            if not j.muerto and not V3.cine then V4.ponerBloque() end
            return
        end
    end
    local forja = (a == "aceptar" or a == "start")
        and ((estado == "titulo" and TITULO_OPS[menu.titulo] == "FORJA") or (estado == "pausa" and a == "aceptar" and PAUSA_OPS[menu.pausa] == "FORJA"))
    if forja then
        if ultimo[a] and tiempo - ultimo[a] < 0.05 then return end
        ultimo[a] = tiempo
        sonar(SFX.menu)
        V4.FJ.pantalla()
        return
    end
    return V4.accionBase(a)
end
table.insert(TITULO_OPS, 5, "FORJA")              -- despues de MEJORAS
table.insert(PAUSA_OPS, #PAUSA_OPS, "FORJA")      -- antes de SALIR AL MAPA

-- ---------------------------------------------------------------- al empezar un nivel: COFRES y LLUVIA DE TORNILLOS
V3.V4.iniciarBase = NV.iniciar
function NV.iniciar()
    local V4 = V3.V4
    for i = #V4.tornis, 1, -1 do V4.tornisLibres[#V4.tornisLibres + 1] = V4.tornis[i]; V4.tornis[i] = nil end
    V4.tlT, V4.bru.ok, V4.bruT = 0, false, 0
    V4.EV.limpiarLluvia()
    local forzar = V3.forzar
    V4.iniciarBase()
    nivel.v4cofres = nivel.v4cofres or {}
    local def = nivel.def
    if def.omega or def.secreta or nivel.vertical then return end
    local n = (nivel.indice >= 9) and 2 or 1
    if rnd() < 0.25 then n = n - 1 end
    if forzar == "cofres" then n = 0 end   -- (prueba: los 4 tipos)
    for k = 1, n do
        local f = (k == 1) and (0.2 + rnd() * 0.3) or (0.55 + rnd() * 0.3)
        V4.ponerCofre(V4.tipoPorMundo(nivel.mundo), math.floor(nivel.ancho * f), nivel.ancho - 8)
    end
    if forzar == "cofres" then for t = 1, 4 do V4.ponerCofre(t, 6 + (t - 1) * 6, nivel.ancho - 8) end end
    if V3.dd.activo or j.oro or V3.lluviaT > 0 or V3.fugazT > 0 or V3.luna or def.jefe then return end
    if forzar == "tornillos" or (forzar == nil and rnd() < 0.06) then
        V4.tlT, V4.tlSpawn = 12, 1
        V3.letrero("LLUVIA DE TORNILLOS!", V4.TORNI)
    end
end

-- ---------------------------------------------------------------- DOOMSDAY 2: el choque de planetas
-- se acabo el evento (despues del 28 de febrero de 2027): ya no llega el DOOMSDAY
V3.V4.puedeBase = V3.puedeDD
function V3.puedeDD(def)
    if not V3.V4.EV.activo() then return false end
    return V3.V4.puedeBase(def)
end
-- al empezar: un COFRE DOOMSITA adelante
V3.V4.empezarBase = V3.empezarDD
function V3.empezarDD()
    V3.V4.empezarBase()
    V3.V4.EV.limpiarLluvia()
    local c = math.floor(j.x / T) + 1
    V3.V4.ponerCofre(4, c + 8, c + 40)
end
-- el REY DEL FIN ahora es el de evento.lua: TRAJE AZUL, CAPA y MASCARA DE METAL con visor rojo
V3.V4.dibReyViejo = V3.dibRey   -- (antes) robot rey con armadura azul y corona dorada
function V3.dibRey(cx, cy, s, a, rojo)
    local e = s * 1.5
    local modo = "parado"
    local c = V3.cine
    if c then modo = (c.modo == "cae") and "derrota" or ((c.modo == "habla") and "furia" or ((c.t > 1.6) and "risa" or "parado"))
    elseif V3.rey and V3.rey.hp <= 2 then modo = "furia" end
    V3.V4.EV.dibujarVillano(cx, cy - 40 * s + 7 * e, e, tiempo, modo, rojo)
end
-- la escena de cine: los planetas chocan detras del REY DEL FIN
V3.V4.dibCineViejo = V3.dibCine   -- (antes) el REY con fondo negro
function V3.dibCine(c)
    local gr = love.graphics
    local EV = V3.V4.EV
    local parpadeo = math.floor(tiempo * 5) % 2 == 0
    local barra = math.floor(26 * math.min(1, c.t / 0.35))
    if c.modo == "entra" then
        EV.dibujarChoque(c.t, 0, 0, W + 40, H, 1)   -- (mas ancho que la pantalla: los planetas quedan a la derecha del REY)
        if c.t > 2 and NV.LG then NV.LG.ganar("choque") end
    elseif c.modo == "habla" then
        EV.dibujarChoque(c.t + 3, 0, 0, W + 40, H, 0.8)   -- queda el planeta ardiendo
    else
        EV.dibujarChoque(c.t + 3.5, 0, 0, W + 40, H, 0.6)
        color(C.negro, 0.4); gr.rectangle("fill", 0, 0, W, H)
    end
    local tx, ty = rnd(-1, 1), rnd(-1, 1)
    local y = 70
    if c.modo == "entra" then y = 70 - math.max(0, 1 - c.t * 1.5) * 80
    elseif c.modo == "cae" then y = 70 + math.max(0, c.t - 1.8) * 18; tx, ty = rnd(-2, 2), rnd(-1, 1) end
    local flash = c.modo == "cae" and c.t < 1.8 and math.floor(c.t * 10) % 2 == 0
    local modo = (c.modo == "cae") and "derrota" or ((c.modo == "habla") and "furia" or ((c.t > 1.6) and "risa" or "parado"))
    EV.dibujarVillano(52 + tx, y + ty, 2.1, tiempo, modo, flash)
    color(C.negro); gr.rectangle("fill", 0, 0, W, barra); gr.rectangle("fill", 0, H - barra, W, barra)
    color(C.rojo, 0.8); gr.rectangle("fill", 0, barra - 1, W, 1); gr.rectangle("fill", 0, H - barra, W, 1)
    if barra >= 26 then
        local titulo = (c.modo == "entra") and "CHOQUE DE PLANETAS" or c.titulo
        local tw = textoAncho(titulo, (c.modo == "entra") and 1 or 2)
        if c.modo == "entra" then
            textoCentro("!! DOOMSDAY !!", 4, 2, parpadeo and C.rojo or C.amarillo)
            textoCentro(titulo, 17, 1, C.naranja)
        else
            texto(titulo, 100 - math.floor(tw / 2) + 1, 8, 2, C.negro)
            texto(titulo, 100 - math.floor(tw / 2), 7, 2, parpadeo and C.rojo or C.amarillo)
        end
        local i = math.min(#c.frases, math.floor(c.t / c.dur * #c.frases) + 1)
        texto("REY DEL FIN:", 6, H - 24, 1, C.azul)
        textoCentro(c.frases[i], H - 15, 2, C.blanco)
    end
    gr.setColor(1, 1, 1, 1)
end

-- ---------------------------------------------------------------- cada paso (solo jugando y con MAXI vivo)
V3.V4.pasoBase = V3.paso
function V3.paso(dt)
    V3.V4.pasoBase(dt)
    V3.V4.paso(dt)
end
function V3.V4.paso(dt)
    local V4 = V3.V4
    local F = V4.FJ
    -- COFRES: se abren al tocarlos
    for _, cf in ipairs(V4.lista()) do
        if cf.abierto then
            if cf.t < 1 then cf.t = cf.t + dt end
        elseif not j.muerto and chocan(j, cf) then
            V4.abrirCofre(cf)
        end
    end
    -- lluvia de pedazos de planeta (en el DOOMSDAY y con el REY)
    local dd = V3.dd
    local doom = (dd.activo and dd.fase == "lava") or V3.rey ~= nil
    V4.EV.lluvia(dt, doom and 20 or 0)
    -- LLUVIA DE TORNILLOS (como mucho 12 a la vez, se reusan)
    local g = V4.tornis
    if V4.tlT > 0 then
        V4.tlT = V4.tlT - dt
        V4.tlSpawn = V4.tlSpawn - dt
        if V4.tlSpawn <= 0 and #g < 12 then
            V4.tlSpawn = 0.7
            local p = V4.tornisLibres[#V4.tornisLibres]
            if p then V4.tornisLibres[#V4.tornisLibres] = nil else p = {} end
            p.x = cam + rnd(4, W - 10); p.y = math.floor(NV.camY or 0) - 6; p.vy = 30 + rnd() * 20
            g[#g + 1] = p
        end
    end
    if #g > 0 then
        local fondo = math.floor(NV.camY or 0) + H + 10
        for i = #g, 1, -1 do
            local p = g[i]
            p.y = p.y + p.vy * dt
            local toma = p.x + 6 > j.x and p.x < j.x + j.w and p.y + 6 > j.y and p.y < j.y + j.h
            if toma then
                local n = V4.ganarTornillos(1)
                sonar(SFX.chispa)
                chispazo(p.x + 3, p.y + 3, 4, V4.COLS_TORNI)
                flotante((n > 1) and "+2 TORNILLOS" or "+1 TORNILLO", p.x - 16, p.y - 8, V4.TORNI)
            end
            if toma or p.y > fondo then g[i] = g[#g]; g[#g] = nil; V4.tornisLibres[#V4.tornisLibres + 1] = p end
        end
    end
    -- BLASTER DOOMSITA: los rayos le pegan al REY DEL FIN
    local r = V3.rey
    if r and F.tiene("blaster_ds") then
        for _, e in ipairs(ents) do
            if e.tipo == "tiro" and e.clase == "rayo" and not e.muerto and chocan(e, r) then
                e.muerto = true
                chispazo(e.x + 3, e.y + 1, 5, V4.COLS_DS)
                if r.inv <= 0 then
                    r.hp = r.hp - 1; r.inv = 1
                    sonar(SFX.jefe)
                    flotante((r.hp > 0) and "RAYO DOOMSITA!" or "LO VENCISTE!", r.x - 10, r.y - 12, C.rosa)
                    if NV.LG then NV.LG.ganar("rey_rayo") end
                    if r.hp <= 0 then V3.reyVencido(); break end
                end
            end
        end
    end
    -- BRUJULA DE GEMAS: busca la gema mas cercana 2 veces por segundo
    if F.tiene("brujula") then
        V4.bruT = V4.bruT - dt
        if V4.bruT <= 0 then V4.bruT = 0.5; V4.buscarGema() end
    else V4.bru.ok = false end
end
function V3.V4.buscarGema()
    local B = V3.V4.bru
    local m = nivel.mapa
    local jc, jr = j.x / T + 1, j.y / T + 1
    local mejor, bx, by = 1e9, nil, nil
    for r = 1, FILAS do
        local fila = m[r]
        for c = 1, nivel.ancho do
            if fila[c] == "G" then
                local d = (c - jc) * (c - jc) + (r - jr) * (r - jr)
                if d < mejor then mejor, bx, by = d, c, r end
            end
        end
    end
    B.ok = bx ~= nil
    if bx then B.x, B.y = (bx - 1) * T + 5, (by - 1) * T + 5 end
end
-- el REY con el AMULETO DEL REY tiene 2 vidas menos
V3.V4.ponerReyBase = V3.ponerRey
function V3.ponerRey(x)
    V3.V4.ponerReyBase(x)
    local r = V3.rey
    if r and not r.v4 then
        r.v4 = true
        if V3.V4.FJ.tiene("amuleto") then r.hp = math.max(1, r.hp - 2) end
    end
    -- (4.0) arreglo: en la CUEVA (con techo) el REY caia ARRIBA del techo y no se podia alcanzar.
    -- Ahora baja desde abajo del techo.
    if r and r.estado == "baja" then
        local c = math.floor((r.x + r.w / 2) / T) + 1
        local f0 = math.max(1, math.floor((NV.camY or 0) / T) + 1)
        local f = f0
        while f < FILAS and esSolido(tileEn(c, f)) do f = f + 1 end
        if f > f0 then r.y = (f - 1) * T end
    end
end
-- un enemigo pisado a veces suelta un TORNILLO
V3.V4.comboBase = NV.combo
function NV.combo(e)
    V3.V4.comboBase(e)
    if rnd() < 0.1 and e then
        local n = V3.V4.ganarTornillos(1)
        flotante((n > 1) and "+2 TORNILLOS" or "+1 TORNILLO", e.x - 14, e.y - 10, V3.V4.TORNI)
    end
end
-- al terminar un nivel: MOCHILA DE CHISPAS y tornillos de premio
V3.V4.completarBase = V3.alCompletar
function V3.alCompletar()
    local V4 = V3.V4
    local dd = V3.dd.activo
    V4.completarBase()
    if nivel.def.volver then return end
    local n = V4.FJ.nivel("mochila")
    if n > 0 then run.chispas = math.floor(run.chispas * (1 + 0.15 * n)) end
    V4.ganarTornillos(dd and 3 or 1)
end

-- ---------------------------------------------------------------- dibujos en el nivel
-- COFRES (detras de MAXI y de los enemigos)
V3.V4.mundoBase = NV.dibujarMundo
function NV.dibujarMundo()
    V3.V4.mundoBase()
    local V4 = V3.V4
    local L = V4.lista()
    if #L == 0 then return end
    local g = love.graphics
    local x1, x2 = cam - 20, cam + W + 20
    for _, cf in ipairs(L) do
        if cf.x > x1 and cf.x < x2 then
            local x, y, t = cf.x, cf.y, cf.tipo
            if not cf.abierto then
                if t == 4 then   -- el COFRE DOOMSITA brilla
                    g.setColor(0.8, 0.25, 1, 0.18 + 0.1 * math.sin(tiempo * 5)); g.circle("fill", x + 5, y + 5, 9, 14)
                end
                g.setColor(1, 1, 1, 1)
                g.draw(V4.imgCofre, V4.qCofre[t], x, y)
                if math.floor(tiempo * 2 + x) % 5 == 0 then g.setColor(1, 1, 1, 0.8); g.rectangle("fill", x + 1 + math.floor(tiempo * 9) % 8, y + 1, 1, 1) end
            else
                local p = math.min(1, cf.t)
                local fin = (p > 0.7) and (1 - (p - 0.7) / 0.3) * 0.6 + 0.4 or 1
                if p < 1 then   -- sale luz del cofre
                    g.setBlendMode("add")
                    if t == 4 then g.setColor(0.8, 0.25, 1, (1 - p) * 0.4) else g.setColor(1, 0.85, 0.3, (1 - p) * 0.4) end
                    g.polygon("fill", x + 2, y + 4, x + 8, y + 4, x + 11, y - 10, x - 1, y - 10)
                    g.setBlendMode("alpha")
                end
                g.setColor(1, 1, 1, fin)
                g.draw(V4.imgCofre, V4.qCuerpo[t], x, y + 4)
                g.draw(V4.imgCofre, V4.qTapa[t], x, y + 4, -math.min(1, p * 3) * 1.9, 1, 1, 0, 4)
                if p < 1 then
                    local cols = (t == 4) and V4.COLS_DS or V4.COLS_ORO
                    for s = 0, 5 do
                        local ang = s * 1.05 + p * 4
                        local rr = 3 + p * 16
                        color(cols[s % 3 + 1], 1 - p)
                        g.rectangle("fill", math.floor(x + 5 + math.cos(ang) * rr), math.floor(y + 2 + math.sin(ang) * rr * 0.7), 1, 1)
                    end
                    for s = -1, 1 do   -- monedas (o cristales) que brincan
                        local h = p * 1.6
                        color((t == 4) and V4.COLS_DS[1] or C.amarillo, 1 - p * 0.5)
                        g.rectangle("fill", math.floor(x + 4 + s * 4 * p * 2), math.floor(y + 2 - (h - h * h) * 28), 2, 2)
                    end
                end
            end
        end
    end
    g.setColor(1, 1, 1, 1)
end
-- TORNILLOS que caen y la BRUJULA (encima de todo, dentro de la camara)
V3.V4.frenteBase = NV.dibujarFrente
function NV.dibujarFrente(cx, cy)
    V3.V4.frenteBase(cx, cy)
    local V4 = V3.V4
    local g = love.graphics
    for _, p in ipairs(V4.tornis) do
        local x, y = math.floor(p.x), math.floor(p.y)
        local gira = math.floor(tiempo * 8 + x) % 2
        color(C.negro, 0.5); g.rectangle("fill", x + 1, y + 1, 5, 5)
        color(V4.TORNI); g.rectangle("fill", x, y + 1, 5, 3); g.rectangle("fill", x + 1, y, 3, 5)
        color(C.blanco); g.rectangle("fill", x + 1, y + 1, 1, 1)
        color(C.oscuro); if gira == 0 then g.rectangle("fill", x + 1, y + 2, 3, 1) else g.rectangle("fill", x + 2, y + 1, 1, 3) end
    end
    local B = V4.bru
    if B.ok and not j.muerto and estado == "jugando" then
        local px, py = j.x + 3, j.y + 4
        local dx, dy = B.x - px, B.y - py
        local d = math.max(1, math.sqrt(dx * dx + dy * dy))
        if d > 14 then
            dx, dy = dx / d, dy / d
            local ax, ay = px + dx * 12, py + dy * 12
            local pul = 0.6 + 0.4 * math.sin(tiempo * 6)
            g.setColor(0.3, 0.95, 1, pul)
            g.polygon("fill", ax + dx * 3, ay + dy * 3, ax - dy * 2 - dx, ay + dx * 2 - dy, ax + dy * 2 - dx, ay - dx * 2 - dy)
        end
    end
    g.setColor(1, 1, 1, 1)
end
-- HUD: la lluvia de pedazos de planeta (debajo de los letreros) y el bloque que traes
V3.V4.hudBase = NV.dibujarHUD
function NV.dibujarHUD()
    local V4 = V3.V4
    local g = love.graphics
    if not V3.cine and estado == "jugando" then
        g.push(); g.translate(0, 12)
        V4.EV.dibujarLluvia(W, H - 12)
        g.pop()
    end
    V4.hudBase()
    if V3.cine or not V4.FJ or not V4.hayBloques() then return end
    local id = V4.BLOQUES[V4.bloque]
    local n = V4.FJ.cantidad(id)
    color(C.negro, 0.6); g.rectangle("fill", 1, 188, 26, 11)
    if n > 0 then
        local A = atlasDe(nivel.mundo)
        g.setColor(1, 1, 1, 1)
        g.draw(A.img, A.q[(id == "plataformas") and "plataforma" or "resorte"], 2, 188)
    end
    texto(NV.num("", n), 14, 191, 1, (n > 0) and C.blanco or C.gris)
end

-- ---------------------------------------------------------------- textos del TITULO y la PAUSA
V3.V4.NOVEDAD = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "FORJA COFRES Y BLOQUES!"}
-- (antes) "NUEVO: LOGROS Y TEXTURAS NUEVAS!"
function V3.V4.dibujarAvisoTitulo(y)
    local EV = V3.V4.EV
    local fase = math.floor(tiempo / 3) % 3   -- 0: el evento, 1 y 2: lo nuevo
    local s, col
    local K = V3.V4.cache
    if not K.avisoT or math.abs(tiempo - K.avisoT) > 1 then K.avisoT, K.aviso, K.activo = tiempo, EV.textoAviso(), EV.activo() end   -- una vez por segundo
    if fase == 0 then
        s = K.aviso
        col = K.activo and ((math.floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris
    else
        s = V3.V4.NOVEDAD[fase]
        col = (fase == 1) and C.naranja or V3.V4.TORNI
    end
    local w = textoAncho(s, 1)
    color(C.negro, 0.6); love.graphics.rectangle("fill", math.floor((W - w) / 2) - 4, y, w + 8, 9)
    textoCentro(s, y + 2, 1, col)
end

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa NV.LGX.revisar)
function V3.V4.revisarLogros(LG)
    local F = V3.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("blaster_ds") then LG.ganar("blaster_ds") end
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
V3.V4.ICONO = {}
do
    local g = love.graphics
    local I = V3.V4.ICONO
    local function blaster(x, y, c1, c2)
        g.setColor(c1[1] * 0.6, c1[2] * 0.6, c1[3] * 0.6); g.rectangle("fill", x + 4, y + 8, 4, 6)
        g.setColor(c1[1], c1[2], c1[3]); g.rectangle("fill", x + 2, y + 5, 12, 5)
        g.setColor(c2[1], c2[2], c2[3]); g.rectangle("fill", x + 12, y + 6, 3, 3); g.rectangle("fill", x + 4, y + 6, 6, 1)
        g.setColor(1, 1, 1, 0.6); g.rectangle("fill", x + 3, y + 5, 8, 1)
    end
    local function peto(x, y, c1, c2)
        g.setColor(c1[1] * 0.6, c1[2] * 0.6, c1[3] * 0.6); g.rectangle("fill", x + 1, y + 2, 4, 4); g.rectangle("fill", x + 11, y + 2, 4, 4)
        g.setColor(c1[1], c1[2], c1[3]); g.polygon("fill", x + 3, y + 2, x + 13, y + 2, x + 13, y + 11, x + 8, y + 15, x + 3, y + 11)
        g.setColor(c2[1], c2[2], c2[3]); g.rectangle("fill", x + 7, y + 4, 2, 8)
        g.setColor(1, 1, 1, 0.45); g.rectangle("fill", x + 4, y + 3, 2, 6)
    end
    local function torni(x, y)
        g.setColor(0.72, 0.78, 0.88); g.rectangle("fill", x, y + 1, 5, 3); g.rectangle("fill", x + 1, y, 3, 5)
        g.setColor(0.3, 0.3, 0.4); g.rectangle("fill", x + 1, y + 2, 3, 1)
    end
    I.blaster = function(x, y) blaster(x, y, {0.72, 0.78, 0.88}, C.cian) end
    I.blaster_ds = function(x, y)
        g.setColor(0.8, 0.2, 1, 0.3 + 0.15 * math.sin(tiempo * 5)); g.circle("fill", x + 8, y + 8, 8, 12)
        blaster(x, y, {0.6, 0.15, 0.85}, {1, 0.2, 0.35})
    end
    I.armadura = function(x, y) peto(x, y, {0.72, 0.78, 0.88}, C.cian) end
    I.armadura_ds = function(x, y) peto(x, y, {0.55, 0.15, 0.8}, {1, 0.2, 0.35}) end
    I.botas_lava = function(x, y)
        g.setColor(1, 0.45, 0.1); g.rectangle("fill", x + 2, y + 3, 4, 9); g.rectangle("fill", x + 9, y + 3, 4, 9)
        g.rectangle("fill", x + 2, y + 10, 6, 4); g.rectangle("fill", x + 9, y + 10, 6, 4)
        g.setColor(1, 0.9, 0.3); g.rectangle("fill", x + 2, y + 6, 4, 1); g.rectangle("fill", x + 9, y + 6, 4, 1)
        g.setColor(0.6, 0.15, 0.85); g.rectangle("fill", x + 2, y + 14, 6, 1); g.rectangle("fill", x + 9, y + 14, 6, 1)
    end
    I.bolas = function(x, y)
        for k = 0, 2 do
            g.setColor(0.66, 0.84, 1); g.circle("fill", x + 4 + k * 4, y + 11 - (k % 2) * 4, 3, 10)
            g.setColor(1, 1, 1); g.rectangle("fill", x + 3 + k * 4, y + 9 - (k % 2) * 4, 1, 1)
        end
    end
    I.bomba = function(x, y)
        g.setColor(0.2, 0.12, 0.3); g.circle("fill", x + 8, y + 9, 6, 14)
        g.setColor(1, 0.3, 0.4); g.ellipse("line", x + 8, y + 9, 7.5, 2.5, 16)
        g.setColor(0.6, 0.6, 0.65); g.rectangle("fill", x + 10, y + 1, 2, 3)
        g.setColor(1, 0.9, 0.3); g.rectangle("fill", x + 11, y, 1, 1)
        g.setColor(1, 1, 1, 0.5); g.rectangle("fill", x + 5, y + 6, 2, 2)
    end
    local function bloque(q) return function(x, y)
        local A = atlasDe(1)
        g.setColor(1, 1, 1, 1); g.draw(A.img, A.q[q], x - 2, y - 2, 0, 2, 2)
    end end
    I.plataformas, I.resortes = bloque("plataforma"), bloque("resorte")
    I.brujula = function(x, y)
        g.setColor(0.55, 0.4, 0.2); g.circle("fill", x + 8, y + 8, 7, 16)
        g.setColor(0.9, 0.92, 0.88); g.circle("fill", x + 8, y + 8, 5, 14)
        g.setColor(0.3, 0.95, 1); g.polygon("fill", x + 8, y + 3, x + 10, y + 8, x + 6, y + 8)
        g.setColor(1, 0.3, 0.3); g.polygon("fill", x + 8, y + 13, x + 10, y + 8, x + 6, y + 8)
    end
    I.mochila = function(x, y)
        g.setColor(0.45, 0.3, 0.18); g.rectangle("fill", x + 3, y + 3, 10, 12)
        g.setColor(1, 0.91, 0.23); g.rectangle("fill", x + 4, y + 8, 8, 5)
        g.setColor(0.3, 0.2, 0.1); g.rectangle("fill", x + 5, y + 1, 6, 2)
        torni(x + 6, y + 9)
    end
    I.amuleto = function(x, y)
        g.setColor(0.85, 0.85, 0.9); g.line(x + 4, y + 1, x + 8, y + 6, x + 12, y + 1)
        g.setColor(0.76, 0.79, 0.86); g.polygon("fill", x + 4, y + 6, x + 12, y + 6, x + 12, y + 11, x + 8, y + 15, x + 4, y + 11)
        g.setColor(1, 0.15 + 0.2 * math.sin(tiempo * 6), 0.15); g.rectangle("fill", x + 5, y + 8, 6, 2)
    end
end
V3.V4.RECETAS = {
    {id = "blaster", nombre = "BLASTER DE TORNILLOS", cat = "ARMAS", txt = "LANZACHISPAS: 5 TIROS Y MAS RAPIDO",
     costo = {tornillos = 6, chispas = 400}},
    {id = "blaster_ds", nombre = "BLASTER DOOMSITA", cat = "ARMAS", txt = "TUS RAYOS LE PEGAN AL REY DEL FIN",
     costo = {doomsita = 30, tornillos = 10}, requiere = "blaster"},
    {id = "armadura", nombre = "ARMADURA DE TORNILLOS", cat = "ARMADURAS", txt = "EMPIEZAS CADA NIVEL CON ESCUDO",
     costo = {tornillos = 5, chispas = 300}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "TU ESCUDO AGUANTA UN GOLPE MAS",
     costo = {doomsita = 25, tornillos = 8}, requiere = "armadura"},
    {id = "botas_lava", nombre = "BOTAS ANTILAVA", cat = "ARMADURAS", txt = "LA LAVA YA NO TE HACE NADA",
     costo = {doomsita = 15, tornillos = 6}},
    {id = "bolas", nombre = "BOLAS DE HIELO", cat = "MUNICION", txt = "B SIN ARMA: LANZA UNA QUE CONGELA",
     costo = {tornillos = 1, chispas = 80}, cuantos = 6, max = 18},
    {id = "bomba", nombre = "BOMBA DE CHOQUE", cat = "MUNICION", txt = "SE USA SOLA Y TE SALVA DE UN GOLPE",
     costo = {doomsita = 10, tornillos = 2}, cuantos = 2, max = 4},
    {id = "plataformas", nombre = "PLATAFORMAS", cat = "BLOQUES", txt = "Y: PON UNA (EN EL AIRE: UN PUENTE)",
     costo = {tornillos = 1, chispas = 40}, cuantos = 8, max = 40},
    {id = "resortes", nombre = "RESORTES", cat = "BLOQUES", txt = "Y: PON UN RESORTE Y SALTA ALTISIMO",
     costo = {tornillos = 1, chispas = 60}, cuantos = 4, max = 20},
    {id = "brujula", nombre = "BRUJULA DE GEMAS", cat = "OBJETOS", txt = "UNA FLECHA TE LLEVA A LAS GEMAS",
     costo = {tornillos = 4, chispas = 250}},
    {id = "mochila", nombre = "MOCHILA DE CHISPAS", cat = "OBJETOS", txt = "+15% DE CHISPAS POR NIVEL", max = 2,
     costo = {tornillos = 5, chispas = 300}, costos = {{tornillos = 5, chispas = 300}, {doomsita = 12, tornillos = 8}}},
    {id = "amuleto", nombre = "AMULETO DEL REY", cat = "OBJETOS", txt = "EL REY DEL FIN TIENE 2 VIDAS MENOS",
     costo = {doomsita = 40, tornillos = 10}},
}
for _, r in ipairs(V3.V4.RECETAS) do r.icono = V3.V4.ICONO[r.id] end
function V3.V4.alFabricar(id, nivelR)
    local V4 = V3.V4
    if id == "blaster" then   -- te da el LANZACHISPAS y lo deja puesto
        save.armas.rayo = true; save.vistas.rayo = true; save.arma = "rayo"
    elseif V4.LETRA_BLOQUE[id] then
        for k, b in ipairs(V4.BLOQUES) do if b == id then V4.bloque = k end end
    end
    if j and estado ~= "titulo" then aplicarHabilidad(j) end   -- la ARMADURA y las BOTAS se notan de una vez
    guardar()
end
V3.V4.FJ = require("forja")
V3.V4.FJ.iniciar({
    juego = "saltomaximot", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {0.7, 0.25, 1},
         tener = function() return save and save.doomsitas or 0 end,
         gastar = function(n) save.doomsitas = math.max(0, (save.doomsitas or 0) - n) end},
        {id = "tornillos", nombre = "TORNILLOS", corto = "TORNILLOS", col = V3.V4.TORNI},   -- los guarda la FORJA
        {id = "chispas", nombre = "CHISPAS", corto = "CHISPAS", col = C.amarillo,
         tener = function() return save and save.chispas or 0 end,
         gastar = function(n) save.chispas = math.max(0, save.chispas - n) end},
    },
    recetas = V3.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = V3.V4.alFabricar,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = C.fondo},
})
V3.V4.FJ.enganchar()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "SALTO MAXIMOT", guardar = function() if save then guardar() end end})
