-- =====================================================================
-- NEVABOT  -  juego original de Maximoto Games para MaximotOS (LOVE 11.5)
-- =====================================================================
-- NEVABOT es un robot chiquito con un canon de nieve. En cada piso hay
-- enemigos: lanzales nieve hasta dejarlos hechos una BOLA DE NIEVE y
-- luego patea la bola: rueda, rebota en las paredes, baja por los huecos
-- y tumba a todos los que toca (los combos dan premios grandes).
--   * 50 pisos en 5 zonas: BOSQUE NEVADO, CASTILLO, VOLCAN, CIELO, ESPACIO
--   * un JEFE cada 10 pisos y el TALLER para mejorar entre zonas
--   * pociones, letras F-R-I-O para una vida extra, estrellas por piso
--   * 3 dificultades, continuar, y modo SIN FIN (se gana al vencer al
--     jefe del CASTILLO)
-- Consola: cruceta/stick mover, A saltar (abajo + A baja de la plataforma),
--          B nieve / patear bola, X o Y bomba de nieve, START pausa,
--          SELECT + START salir
-- PC:      flechas/WASD, Z saltar, X nieve, C bomba, Enter pausa
-- CONTENIDO NUEVO (2026-12):
--   * ZONA 6: CUEVA DE CRISTAL (pisos 51 a 60) con su jefe CRISTALON
--     (se abre al vencer a PLATILLO X)
--   * 4 ARMAS nuevas en el TALLER: TRIPLE, GRANIZO, VENTISCA, BUMERAN
--     (L y R cambian de arma; Q y E en la PC)
--   * 4 ENEMIGOS nuevos: TOPO TALADRO, PINCHOGLOBO, SOPLON, ARANA DE HIELO
--   * pocion nueva: TODO LENTO
-- ACTUALIZACION 3.0:
--   * DOOMSDAY: LA GRAN VENTISCA (viento, carambanos, bolas gigantes y el YETI ROBOT) y al
--     final baja EL REY DEL FIN (jefe final). Premio grande y SKIN DOOMSDAY
--   * pocion SUPER NIEVE, PISO DORADO, PARAGUAS y TREBOL DORADO en el TALLER, SKINS en la PAUSA
--   * (3.0) EL REY DEL FIN con TRAJE AZUL, DOOMSITA (cristal rojo y morado del DOOMSDAY) que compra
--     la CAPA DOOMSDAY en el TALLER (y la SKIN REY AZUL), y ESCENAS DE CINE al empezar y al terminar
--   * (3.0) COPO DORADO, IMAN DOOMSITA (taller), REY DEL FIN EN FURIA, 6 LOGROS con la SKIN CRISTAL,
--     ESTELA de NEVABOT; y el juego mas ligero para la consola (teclado, ventisca y taller)
--   * (logros) LOGROS: GANA PUNTOS MAXIMOT (PM). 35 logros con cartel, sonido y su pantalla (TITULO y PAUSA).
--     Los 6 LOGROS de la 3.0 siguen igual (abren la SKIN CRISTAL) y tambien dan su logro nuevo.
--   * (texturas) TEXTURAS NUEVAS: plataformas y paredes con sombra, brillo, grietas, nieve y carambanos;
--     fondos con mas detalle y NEVABOT y los enemigos con luz y sombra
-- =====================================================================
local W, H = 200, 200
local DT = 1 / 60
local TOP, TS, COLS, FILAS = 16, 8, 25, 23
local XMIN, XMAX, SUELO = 8, 192, 192
local GRAV, SALTO = 520, -222
local lg = love.graphics
local rnd = love.math.random
local floor, min, max, abs, sin, cos, sqrt, pi = math.floor, math.min, math.max, math.abs, math.sin, math.cos, math.sqrt, math.pi
local tiempo = 0
local canvas
local escala, offX, offY = 3.6, 0, 0
local acumulado = 0
local DBG = {fuera = {}, n = 0, pasos = 0}

local C = {
    negro = {0, 0, 0}, blanco = {1, 1, 1}, gris = {0.62, 0.64, 0.74}, oscuro = {0.32, 0.34, 0.45},
    panel = {0.07, 0.09, 0.19}, rojo = {1, 0.32, 0.32}, naranja = {1, 0.62, 0.15}, amarillo = {1, 0.9, 0.25},
    verde = {0.38, 0.92, 0.46}, azul = {0.4, 0.62, 1}, cian = {0.5, 0.95, 1}, morado = {0.72, 0.48, 1},
    rosa = {1, 0.52, 0.8}, hielo = {0.82, 0.93, 1},
}
local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function solapan(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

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
    ["9"]={"111","101","111","001","110"}, ["."]={"0","0","0","0","1"}, ["!"]={"1","1","1","0","1"},
    ["-"]={"000","000","111","000","000"}, [":"]={"0","1","0","1","0"}, ["+"]={"000","010","111","010","000"},
    ["/"]={"001","001","010","100","100"}, [","]={"00","00","00","01","10"}, ["?"]={"110","001","010","000","010"},
    [">"]={"100","010","001","010","100"}, ["<"]={"001","010","100","010","001"}, [" "]={"00","00","00","00","00"},
    ["%"]={"101","001","010","100","101"}, ["("]={"01","10","10","10","01"}, [")"]={"10","01","01","01","10"},
}
local ARTE = {fuente = nil, raro = "[^ ]"}
ARTE.limpios, ARTE.nLimpios = {}, 0   -- (2.0) textos ya revisados

-- local function textoAncho(s, t)   (antes: media el texto con la fuente en cada llamada)
--     return max(0, ARTE.fuente:getWidth(s) - 1) * (t or 1)
-- end
-- (2.0) el ancho de cada texto se mide una vez y se recuerda
ARTE.anchos, ARTE.nAnchos = {}, 0
local function textoAncho(s, t)
    local w = ARTE.anchos[s]
    if not w then
        w = max(0, ARTE.fuente:getWidth(s) - 1)
        ARTE.nAnchos = ARTE.nAnchos + 1
        if ARTE.nAnchos > 600 then ARTE.anchos, ARTE.nAnchos = {}, 1 end   -- que no crezca sin fin
        ARTE.anchos[s] = w
    end
    return w * (t or 1)
end

local function texto(s, x, y, t, col, a)
    t = t or 1
    if col then color(col, a) end
    -- if s:find(ARTE.raro) then s = s:gsub(ARTE.raro, " ") end   (antes: se revisaba cada texto en cada cuadro)
    local limpio = ARTE.limpios[s]   -- (2.0) cada texto se revisa una sola vez
    if not limpio then
        limpio = s:find(ARTE.raro) and s:gsub(ARTE.raro, " ") or s
        ARTE.nLimpios = ARTE.nLimpios + 1
        if ARTE.nLimpios > 600 then ARTE.limpios, ARTE.nLimpios = {}, 1 end
        ARTE.limpios[s] = limpio
    end
    s = limpio
    x, y = floor(x), floor(y)
    if x < 0 or y < 0 or x + textoAncho(s, t) > W or y + 5 * t > H then
        if DBG.n < 60 then DBG.n = DBG.n + 1; DBG.fuera[DBG.n] = s .. " @" .. x .. "," .. y end
    end
    lg.print(s, x, y, 0, t, t)
end
local function textoCentro(s, y, t, col, a) texto(s, (W - textoAncho(s, t)) / 2, y, t, col, a) end
local function textoCentroEn(s, cx, y, t, col, a) texto(s, cx - textoAncho(s, t) / 2, y, t, col, a) end
local function textoSombra(s, x, y, t, col)
    t = t or 1
    texto(s, x + t, y + t, t, C.negro, 0.75); texto(s, x, y, t, col)
end
local function textoCentroSombra(s, y, t, col) textoSombra(s, floor((W - textoAncho(s, t)) / 2), y, t, col) end

local function envolver(s, ancho)
    local lineas, actual = {}, ""
    for palabra in s:gmatch("%S+") do
        local prueba = (actual == "") and palabra or (actual .. " " .. palabra)
        if textoAncho(prueba) > ancho and actual ~= "" then lineas[#lineas + 1] = actual; actual = palabra
        else actual = prueba end
    end
    if actual ~= "" then lineas[#lineas + 1] = actual end
    return lineas
end

-- ------------------------------------------------------------------ sonidos generados
local SFX = {}
local function generar(dur, fn, vol)
    local sr = 22050
    local n = floor(dur * sr)
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    for i = 0, n - 1 do
        local t = i / sr
        sd:setSample(i, max(-1, min(1, fn(t, i / n) * (1 - i / n) * (vol or 0.3))))
    end
    return love.audio.newSource(sd, "static")
end
local function cuadrada(f, t) return (sin(2 * pi * f * t) >= 0) and 1 or -1 end
local function ruido() return rnd() * 2 - 1 end

local function cargarSonidos()
    SFX.salto   = generar(0.13, function(t, p) return cuadrada(320 + 520 * p, t) end, 0.07)
    SFX.disparo = generar(0.07, function(t, p) return ruido() * 0.5 + cuadrada(900 - 500 * p, t) * 0.4 end, 0.06)
    SFX.nieve   = generar(0.06, function(t, p) return ruido() end, 0.06)
    SFX.bola    = generar(0.22, function(t, p) return cuadrada(({523, 659, 784, 1046})[min(4, floor(p * 4) + 1)], t) end, 0.08)
    SFX.patada  = generar(0.12, function(t, p) return cuadrada(140 - 60 * p, t) * 0.7 + ruido() * 0.3 end, 0.14)
    SFX.rebote  = generar(0.05, function(t, p) return cuadrada(210, t) end, 0.07)
    SFX.golpe   = generar(0.18, function(t, p) return cuadrada(420 + 900 * p, t) end, 0.08)
    SFX.moneda  = generar(0.12, function(t, p) return cuadrada((p < 0.35) and 1318 or 1760, t) end, 0.06)
    SFX.premio  = generar(0.12, function(t, p) return cuadrada(880 + 440 * p, t) end, 0.06)
    SFX.pocion  = generar(0.35, function(t, p) return cuadrada(({659, 784, 988, 1318, 1568})[min(5, floor(p * 5) + 1)], t) end, 0.08)
    SFX.letra   = generar(0.3, function(t, p) return cuadrada(({1046, 1318, 1568})[min(3, floor(p * 3) + 1)], t) end, 0.08)
    SFX.vida    = generar(0.9, function(t, p) return cuadrada(({523, 659, 784, 1046, 784, 1046, 1318, 1568})[min(8, floor(p * 8) + 1)], t) end, 0.1)
    SFX.dano    = generar(0.45, function(t, p) return cuadrada(500 - 380 * p, t) * ((floor(p * 12) % 2 == 0) and 1 or 0.3) end, 0.12)
    SFX.jefeGolpe = generar(0.16, function(t, p) return ruido() * 0.6 + cuadrada(90, t) * 0.4 end, 0.16)
    SFX.explota = generar(0.6, function(t, p) return ruido() * (1 - p) + cuadrada(50, t) * 0.4 end, 0.25)
    SFX.menu    = generar(0.04, function(t) return cuadrada(660, t) end, 0.07)
    SFX.no      = generar(0.18, function(t, p) return cuadrada((p < 0.5) and 220 or 165, t) end, 0.1)
    SFX.compra  = generar(0.35, function(t, p) return cuadrada((p < 0.3) and 988 or 1318, t) end, 0.1)
    SFX.bomba   = generar(0.7, function(t, p) return ruido() * 0.5 + cuadrada(1400 - 1100 * p, t) * 0.4 end, 0.16)
    SFX.piso    = generar(0.8, function(t, p) return cuadrada(({784, 988, 1175, 1568, 1175, 1568})[min(6, floor(p * 6) + 1)], t) end, 0.08)
    SFX.rayo    = generar(0.3, function(t, p) return ruido() end, 0.14)
    SFX.alerta  = generar(0.3, function(t, p) return cuadrada((floor(p * 4) % 2 == 0) and 880 or 660, t) end, 0.06)
    SFX.lanza   = generar(0.1, function(t, p) return ruido() * 0.4 + cuadrada(300 + 200 * p, t) * 0.3 end, 0.06)
end

-- 4 voces fijas por sonido: se reusan (no se crean copias nuevas cada vez)
local voces = {}
local function sonar(s, tono)
    if not s then return end
    local p = voces[s]
    if not p then p = {i = 0}; voces[s] = p end
    p.i = p.i % 4 + 1
    local v = p[p.i]
    if not v then v = s:clone(); p[p.i] = v end
    v:stop(); v:setPitch(tono or 1); v:play()
end

-- ------------------------------------------------------------------ musica (chiptune generado, se crea la primera vez que suena)
local PISTAS = {
    titulo = {bpm = 140, vol = 0.32, mel = {72,0,76,0,79,0,84,0, 83,0,79,0,76,0,79,0, 77,0,81,0,84,0,81,0, 79,0,0,0,76,0,0,0,
        72,0,76,0,79,0,84,0, 86,0,84,0,83,0,81,0, 79,0,77,0,76,0,74,0, 72,0,0,0,0,0,0,0},
        bajo = {48,48,52,52,53,53,55,55, 48,48,50,50,55,55,48,48}},
    z1 = {bpm = 128, vol = 0.3, mel = {69,0,72,0,76,0,72,0, 74,0,77,0,76,0,72,0, 71,0,74,0,79,0,77,0, 76,0,74,0,72,0,71,0,
        69,0,72,0,76,0,81,0, 79,0,77,0,76,0,74,0, 72,0,71,0,69,0,71,0, 69,0,0,0,0,0,0,0},
        bajo = {45,45,50,50,43,43,48,48, 45,45,41,41,40,40,45,45}},
    z2 = {bpm = 118, vol = 0.3, mel = {62,0,0,65,0,0,69,0, 70,0,69,0,67,0,65,0, 64,0,0,67,0,0,70,0, 69,0,67,0,65,0,64,0,
        62,0,0,65,0,0,69,0, 74,0,72,0,70,0,69,0, 67,0,65,0,64,0,61,0, 62,0,0,0,0,0,0,0},
        bajo = {38,38,43,43,45,45,45,45, 38,38,46,46,45,45,38,38}},
    z3 = {bpm = 156, vol = 0.3, mel = {64,0,64,65,0,64,0,0, 67,0,65,0,64,0,62,0, 64,0,64,65,0,67,0,69, 71,0,69,0,67,0,65,0,
        64,0,64,65,0,64,0,0, 72,0,71,0,69,0,67,0, 65,0,64,0,62,0,65,0, 64,0,0,0,64,0,0,0},
        bajo = {40,40,41,41,40,40,43,41, 40,40,45,45,41,41,40,40}},
    z4 = {bpm = 136, vol = 0.3, mel = {77,0,81,0,84,0,81,0, 79,0,76,0,72,0,76,0, 77,0,81,0,84,0,88,0, 86,0,84,0,81,0,79,0,
        77,0,0,81,0,0,84,0, 82,0,81,0,79,0,77,0, 76,0,77,0,79,0,76,0, 77,0,0,0,0,0,0,0},
        bajo = {41,41,48,48,46,46,48,48, 41,41,46,46,48,48,41,41}},
    z5 = {bpm = 112, vol = 0.3, mel = {69,0,0,76,0,0,74,0, 72,0,0,71,0,0,69,0, 67,0,0,71,0,0,74,0, 76,0,0,0,0,0,0,0,
        69,0,0,76,0,0,79,0, 77,0,0,76,0,0,74,0, 72,0,71,0,69,0,68,0, 69,0,0,0,0,0,0,0},
        bajo = {45,45,45,45,43,43,40,40, 45,45,41,41,40,40,45,45}},
    z6 = {bpm = 124, vol = 0.3, mel = {76,0,0,79,0,0,83,0, 81,0,79,0,76,0,74,0, 76,0,0,79,0,0,84,0, 83,0,81,0,79,0,0,0,
        72,0,0,76,0,0,79,0, 81,0,83,0,84,0,83,0, 81,0,79,0,76,0,74,0, 76,0,0,0,0,0,0,0},
        bajo = {40,40,47,47,45,45,43,43, 40,40,48,48,47,47,40,40}},
    jefe = {bpm = 168, vol = 0.3, mel = {69,0,72,0,69,0,75,0, 74,0,72,0,69,0,67,0, 69,0,72,0,69,0,76,0, 75,0,74,0,72,0,70,0,
        69,0,72,0,75,0,79,0, 78,0,75,0,72,0,70,0, 69,69,0,69,0,72,0,74, 76,0,74,0,72,0,69,0},
        bajo = {33,33,36,36,33,33,31,31, 33,33,39,39,38,38,33,33}},
    taller = {bpm = 120, vol = 0.3, mel = {72,0,74,76,0,72,0,0, 77,0,76,74,0,72,0,0, 74,0,76,77,0,79,0,0, 76,0,74,0,72,0,0,0,
        72,0,74,76,0,72,0,0, 81,0,79,77,0,76,0,0, 74,0,72,0,71,0,74,0, 72,0,0,0,0,0,0,0},
        bajo = {48,48,53,53,55,55,48,48, 48,48,53,53,55,55,48,48}},
}
local MUS = {fuentes = {}, actual = nil, nombre = nil}
local save

local function sintetizar(p)
    local sr = 16000
    local spp = floor(sr * 60 / p.bpm / 4)
    local n = spp * #p.mel
    local sd = love.sound.newSoundData(n, sr, 16, 1)
    local i, ph1, ph2 = 0, 0, 0
    for s = 1, #p.mel do
        local m = p.mel[s]
        local b = p.bajo[floor((s - 1) / 4) + 1] or 0
        local f1 = (m > 0) and (440 * 2 ^ ((m - 69) / 12) / sr) or 0
        local f2 = (b > 0) and (440 * 2 ^ ((b - 69) / 12) / sr) or 0
        for k = 0, spp - 1 do
            local env = 1 - k / spp * 0.75
            local v = 0
            if f1 > 0 then ph1 = (ph1 + f1) % 1; v = ((ph1 < 0.3) and 0.3 or -0.3) * env end
            if f2 > 0 then ph2 = (ph2 + f2) % 1; v = v + (abs(ph2 * 4 - 2) - 1) * 0.34 end
            if s % 2 == 1 and k < spp * 0.12 then v = v + (rnd() * 2 - 1) * 0.05 end
            sd:setSample(i, v * p.vol)
            i = i + 1
        end
    end
    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    return src
end

function MUS.tocar(nombre)
    if MUS.nombre == nombre and (MUS.actual or not save.musica) then return end
    if MUS.actual then MUS.actual:stop(); MUS.actual = nil end
    MUS.nombre = nombre
    if not save.musica or not nombre or not PISTAS[nombre] then return end
    local src = MUS.fuentes[nombre]
    if not src then src = sintetizar(PISTAS[nombre]); MUS.fuentes[nombre] = src end
    src:setVolume(0.55)
    src:play()
    MUS.actual = src
end
function MUS.refrescar()
    local n = MUS.nombre
    MUS.nombre = nil
    if MUS.actual then MUS.actual:stop(); MUS.actual = nil end
    MUS.tocar(n)
end

-- ------------------------------------------------------------------ datos del juego
local ZONAS = {
    {nombre = "BOSQUE NEVADO", tipos = {"slime", "pingu", "diablo"}, musica = "z1", col = C.hielo},
    {nombre = "CASTILLO", tipos = {"diablo", "caballero", "murcielago"}, musica = "z2", col = C.morado},
    {nombre = "VOLCAN", tipos = {"diablo", "murcielago", "slime"}, musica = "z3", col = C.naranja},
    {nombre = "CIELO", tipos = {"pingu", "murcielago", "chispa"}, musica = "z4", col = C.cian},
    {nombre = "ESPACIO", tipos = {"chispa", "caballero", "slime", "pingu"}, musica = "z5", col = C.rosa},
    -- zona nueva: se abre al vencer al jefe del ESPACIO
    {nombre = "CUEVA DE CRISTAL", tipos = {"topo", "pincho", "soplon", "arana"}, musica = "z6", col = C.cian},
}
-- enemigo nuevo que aparece en los pisos 5 a 9 de cada zona vieja
ZONAS[1].nuevo = "topo"; ZONAS[2].nuevo = "soplon"; ZONAS[3].nuevo = "pincho"; ZONAS[4].nuevo = "arana"; ZONAS[5].nuevo = "pincho"
local NZONAS = #ZONAS
local NPISOS = NZONAS * 10
local TIPOS = {
    slime      = {nombre = "GELATINA", spr = "slime", vel = 24, mover = "salta", armadura = 1, mancha = "v"},
    pingu      = {nombre = "PINGUBOT", spr = "pingu", vel = 30, mover = "camina", desliza = true, armadura = 1, mancha = "G"},
    diablo     = {nombre = "DIABLILLO", spr = "diablo", vel = 33, mover = "camina", lanza = true, armadura = 1, mancha = "r"},
    caballero  = {nombre = "CABALLERO TUERCA", spr = "caballero", vel = 20, mover = "camina", armadura = 0.65, mancha = "g"},
    murcielago = {nombre = "MURCIELAGO DE LAVA", spr = "murcielago", vel = 32, mover = "vuela", armadura = 1, mancha = "l"},
    chispa     = {nombre = "CHISPA", spr = "chispa", vel = 26, mover = "vuela", dispara = true, armadura = 0.85, mancha = "p"},
    -- nuevos
    topo       = {nombre = "TOPO TALADRO", spr = "topo", vel = 26, mover = "excava", armadura = 1, mancha = "n"},
    pincho     = {nombre = "PINCHOGLOBO", spr = "pincho", vel = 34, mover = "rebota", armadura = 0.8, mancha = "m"},
    soplon     = {nombre = "SOPLON", spr = "soplon", vel = 22, mover = "camina", sopla = true, armadura = 0.9, mancha = "o"},
    arana      = {nombre = "ARANA DE HIELO", spr = "arana", vel = 30, mover = "cuelga", armadura = 1, mancha = "c"},
}
local AEREOS = {vuela = true, rebota = true, cuelga = true}
local DIFS = {
    {nombre = "FACIL", vel = 0.72, nieve = 3, bolaT = 10, vidas = 5, prisa = 100, fuego = 0.45, jefeHP = 0.6, extra = -1, jefeVel = 0.75},
    {nombre = "NORMAL", vel = 1, nieve = 4, bolaT = 7, vidas = 3, prisa = 70, fuego = 1, jefeHP = 1, extra = 0, jefeVel = 1},
    {nombre = "DIFICIL", vel = 1.2, nieve = 5, bolaT = 5, vidas = 3, prisa = 50, fuego = 1.4, jefeHP = 1.35, extra = 1, jefeVel = 1.2},
}
local JEFES = {
    {nombre = "TRONCOLOSO", hp = 22, minion = "slime", maxMin = 3},
    {nombre = "YELMO GIGANTE", hp = 24, minion = "caballero", maxMin = 2},
    {nombre = "MAGMATRON", hp = 26, minion = "diablo", maxMin = 2},
    {nombre = "TORMENTON", hp = 26, minion = "murcielago", maxMin = 2},
    {nombre = "PLATILLO X", hp = 30, minion = "chispa", maxMin = 3},
    {nombre = "CRISTALON", hp = 32, minion = "arana", maxMin = 2},
}
local TALLER = {
    {id = "poder", nombre = "LANZANIEVE", desc = "CADA TIRO LLEVA MAS NIEVE", precios = {30, 60, 100}, icono = "tiroG"},
    {id = "alcance", nombre = "ALCANCE", desc = "TUS TIROS LLEGAN MAS LEJOS", precios = {25, 50, 90}, icono = "flecha"},
    {id = "botas", nombre = "BOTAS TURBO", desc = "CORRES MAS RAPIDO", precios = {25, 50, 90}, icono = "botas"},
    {id = "corazon", nombre = "CORAZON", desc = "EMPIEZAS CON UNA VIDA MAS", precios = {40, 100}, icono = "corazon"},
    {id = "iman", nombre = "IMAN", desc = "LAS MONEDAS VUELAN HACIA TI", precios = {30, 70}, icono = "iman"},
    -- (2.0) BOTAS RESORTE: en el aire aprieta A otra vez y saltas de nuevo
    {id = "resorte", nombre = "BOTAS RESORTE", desc = "EN EL AIRE APRIETA A OTRA VEZ: DOBLE SALTO", precios = {60}, icono = "resorte"},
    {id = "bombas", nombre = "BOMBA DE NIEVE", desc = "CON X O Y CONGELAS A TODOS. PUEDES TENER 3", precio = 20, max = 3, icono = "bombaN", consumible = true},
    -- armas nuevas (se cambian con L y R)
    {id = "triple", nombre = "ARMA: TRIPLE", desc = "3 TIROS A LA VEZ. CAMBIA DE ARMA CON L Y R", precios = {50}, icono = "armaT", arma = 2},
    {id = "granizo", nombre = "ARMA: GRANIZO", desc = "TIRO EN CURVA. AL CAER NEVA A TODOS LOS DE CERCA", precios = {80}, icono = "armaG", arma = 3, jefe = 1},
    {id = "ventisca", nombre = "ARMA: VENTISCA", desc = "MUCHOS COPITOS RAPIDOS. DEJA B APRETADO", precios = {120}, icono = "armaV", arma = 4, jefe = 3},
    {id = "bumeran", nombre = "ARMA: BUMERAN", desc = "VA Y REGRESA. NEVA A TODOS LOS QUE TOCA", precios = {150}, icono = "armaB", arma = 5, jefe = 5},
}
-- armas: la 1 es la de siempre; las otras se compran en el TALLER
local ARMAS = {
    {nombre = "LANZANIEVE", icono = "tiroG", cad = 0.2},
    {id = "triple", nombre = "TRIPLE", icono = "armaT", cad = 0.3},
    {id = "granizo", nombre = "GRANIZO", icono = "armaG", cad = 0.45},
    {id = "ventisca", nombre = "VENTISCA", icono = "armaV", cad = 0.085},
    {id = "bumeran", nombre = "BUMERAN", icono = "armaB", cad = 0.3},
}
local POCIONES = {
    {nombre = "VELOCIDAD!", col = "r", c = C.rojo},
    {nombre = "DISPARO LARGO!", col = "y", c = C.amarillo},
    {nombre = "DISPARO FUERTE!", col = "b", c = C.azul},
    {nombre = "GLOBO!", col = "v", c = C.verde},
    {nombre = "ESCUDO!", col = "p", c = C.morado},
    {nombre = "TODO LENTO!", col = "c", c = C.cian},
    {nombre = "MONEDAS X2!", col = "o", c = C.naranja},   -- (2.0) cada moneda vale 2 por un ratito
}
local LETRAS = {"F", "R", "I", "O"}
local FRUTAS = {
    {spr = "manzana", pts = 300}, {spr = "cereza", pts = 300}, {spr = "helado", pts = 800},
    {spr = "pastel", pts = 2000}, {spr = "gema", pts = 5000},
}
-- renglones de plataformas (23 cuadros entre las paredes; "=" plataforma, "." hueco)
local PATRONES = {
    "=======.........=======", "==========...==========", "....===============....",
    "=====.....=====..======", "===========......======", "..=======.....=======..",
    "====..====..====..=====", "========.......========", "...=================...",
    "======...=====...======", "==...===========...====", "=====......============",
}
-- pisos nuevos de la CUEVA DE CRISTAL
local PATRONES6 = {
    "====...====...====...==", "..===..===..===..===...", "=========.....=========",
    "===.......===.......===", "======..=======..======", "...=====.......=====...",
}
local JEFE_PAT = {[19] = "=====.............=====", [15] = "......===========......"}
local FILAS_PLAT = {19, 15, 11, 7}

-- ------------------------------------------------------------------ guardado
local ARCH, ARCH2 = "nevabot.lua", "nevabot-respaldo.lua"
local function entero(v, a, b, def)
    v = tonumber(v)
    if not v or v ~= v or v == math.huge or v == -math.huge then return def end
    v = floor(v)
    if v < a then return a elseif v > b then return b end
    return v
end
local function porDefecto()
    local s = {monedas = 0, dif = 2, maxPiso = 1, est = {}, jefes = {}, poder = 0, alcance = 0, botas = 0,
        corazon = 0, iman = 0, bombas = 1, sinFin = false, recordSF = 0, recordPts = 0, sonido = true, musica = true, finales = 0}
    -- (antes) for i = 1, 50 do s.est[i] = 0 end
    -- (antes) for i = 1, 5 do s.jefes[i] = false end
    for i = 1, NPISOS do s.est[i] = 0 end
    for i = 1, NZONAS do s.jefes[i] = false end
    -- campos nuevos: armas compradas (0 o 1) y el arma elegida
    s.triple = 0; s.granizo = 0; s.ventisca = 0; s.bumeran = 0; s.arma = 1
    s.resorte = 0   -- (2.0) las partidas viejas no lo tienen: empieza en 0
    s.paraguas = 0; s.trebol = 0; s.doomsday = 0; s.skin = 1   -- (3.0) las partidas viejas no lo tienen
    s.doomsita = 0; s.capa = 0   -- (3.0) cristales DOOMSITA y la CAPA DOOMSDAY
    s.imands = 0; s.dsTotal = 0; s.copos = 0; s.yetis = 0   -- (3.0) IMAN DOOMSITA y lo de los LOGROS
    return s
end
local function guardar()
    if not save then return end
    local est, jf = {}, {}
    -- (antes) for i = 1, 50 do est[i] = tostring(save.est[i] or 0) end
    -- (antes) for i = 1, 5 do jf[i] = save.jefes[i] and "1" or "0" end
    for i = 1, NPISOS do est[i] = tostring(save.est[i] or 0) end
    for i = 1, NZONAS do jf[i] = save.jefes[i] and "1" or "0" end
    -- (antes) local s = string.format("return {version=1,monedas=%d,dif=%d,maxPiso=%d,estrellas=%q,jefes=%q,poder=%d,alcance=%d,botas=%d,corazon=%d,iman=%d,bombas=%d,sinFin=%s,recordSF=%d,recordPts=%d,sonido=%s,musica=%s,finales=%d}",
    -- (antes)     save.monedas, save.dif, save.maxPiso, table.concat(est), table.concat(jf), save.poder, save.alcance, save.botas,
    -- (antes)     save.corazon, save.iman, save.bombas, tostring(save.sinFin), save.recordSF, save.recordPts,
    -- (antes)     tostring(save.sonido), tostring(save.musica), save.finales)
    -- (antes) local s = string.format("return {version=1,monedas=%d,dif=%d,maxPiso=%d,estrellas=%q,jefes=%q,poder=%d,alcance=%d,botas=%d,corazon=%d,iman=%d,bombas=%d,sinFin=%s,recordSF=%d,recordPts=%d,sonido=%s,musica=%s,finales=%d,triple=%d,granizo=%d,ventisca=%d,bumeran=%d,arma=%d}",
    -- (antes)     save.monedas, save.dif, save.maxPiso, table.concat(est), table.concat(jf), save.poder, save.alcance, save.botas,
    -- (antes)     save.corazon, save.iman, save.bombas, tostring(save.sinFin), save.recordSF, save.recordPts,
    -- (antes)     tostring(save.sonido), tostring(save.musica), save.finales, save.triple, save.granizo, save.ventisca, save.bumeran, save.arma)
    -- (2.0) + resorte (BOTAS RESORTE)
    -- (antes) local s = string.format("return {version=1,monedas=%d,dif=%d,maxPiso=%d,estrellas=%q,jefes=%q,poder=%d,alcance=%d,botas=%d,corazon=%d,iman=%d,bombas=%d,sinFin=%s,recordSF=%d,recordPts=%d,sonido=%s,musica=%s,finales=%d,triple=%d,granizo=%d,ventisca=%d,bumeran=%d,arma=%d,resorte=%d}",
    -- (antes)     save.monedas, save.dif, save.maxPiso, table.concat(est), table.concat(jf), save.poder, save.alcance, save.botas,
    -- (antes)     save.corazon, save.iman, save.bombas, tostring(save.sinFin), save.recordSF, save.recordPts,
    -- (antes)     tostring(save.sonido), tostring(save.musica), save.finales, save.triple, save.granizo, save.ventisca, save.bumeran, save.arma, save.resorte)
    -- (3.0) + paraguas, trebol, doomsday (cuantos sobreviviste) y skin
    -- (antes) local s = string.format("return {version=1,monedas=%d,dif=%d,maxPiso=%d,estrellas=%q,jefes=%q,poder=%d,alcance=%d,botas=%d,corazon=%d,iman=%d,bombas=%d,sinFin=%s,recordSF=%d,recordPts=%d,sonido=%s,musica=%s,finales=%d,triple=%d,granizo=%d,ventisca=%d,bumeran=%d,arma=%d,resorte=%d,paraguas=%d,trebol=%d,doomsday=%d,skin=%d}",
    -- (antes)     ... save.paraguas or 0, save.trebol or 0, save.doomsday or 0, save.skin or 1)
    -- (3.0) + doomsita y capa
    -- (antes) local s = string.format("return {...,doomsita=%d,capa=%d}", ... save.doomsita or 0, save.capa or 0)
    -- (3.0) + imands, dsTotal, copos y yetis (IMAN DOOMSITA y LOGROS)
    local s = string.format("return {version=1,monedas=%d,dif=%d,maxPiso=%d,estrellas=%q,jefes=%q,poder=%d,alcance=%d,botas=%d,corazon=%d,iman=%d,bombas=%d,sinFin=%s,recordSF=%d,recordPts=%d,sonido=%s,musica=%s,finales=%d,triple=%d,granizo=%d,ventisca=%d,bumeran=%d,arma=%d,resorte=%d,paraguas=%d,trebol=%d,doomsday=%d,skin=%d,doomsita=%d,capa=%d,imands=%d,dsTotal=%d,copos=%d,yetis=%d}",
        save.monedas, save.dif, save.maxPiso, table.concat(est), table.concat(jf), save.poder, save.alcance, save.botas,
        save.corazon, save.iman, save.bombas, tostring(save.sinFin), save.recordSF, save.recordPts,
        tostring(save.sonido), tostring(save.musica), save.finales, save.triple, save.granizo, save.ventisca, save.bumeran, save.arma, save.resorte,
        save.paraguas or 0, save.trebol or 0, save.doomsday or 0, save.skin or 1, save.doomsita or 0, save.capa or 0,
        save.imands or 0, save.dsTotal or 0, save.copos or 0, save.yetis or 0)
    love.filesystem.write(ARCH, s)
    love.filesystem.write(ARCH2, s)   -- copia de respaldo
end
local function leerArchivo(nombre)
    local info = love.filesystem.getInfo(nombre)
    if not info or (info.size or 0) > 20000 then return nil end
    local ok, d = pcall(function()
        local f = love.filesystem.load(nombre)
        setfenv(f, {})        -- el archivo no puede tocar nada del juego
        return f()
    end)
    if ok and type(d) == "table" then return d end
    return nil
end
local function cargarGuardado()
    save = porDefecto()
    local d = leerArchivo(ARCH)
    if not d then d = leerArchivo(ARCH2) end
    if not d then return false end
    save.monedas = entero(d.monedas, 0, 999999, 0)
    save.dif = entero(d.dif, 1, 3, 2)
    -- (antes) save.maxPiso = entero(d.maxPiso, 1, 50, 1)
    save.maxPiso = entero(d.maxPiso, 1, NPISOS, 1)
    if type(d.estrellas) == "string" then
        -- (antes) for i = 1, 50 do ... end   (los guardados viejos traen 50: los pisos nuevos quedan en 0)
        for i = 1, NPISOS do save.est[i] = entero(tonumber(d.estrellas:sub(i, i)), 0, 3, 0) end
    end
    if type(d.jefes) == "string" then
        -- (antes) for i = 1, 5 do ... end
        for i = 1, NZONAS do save.jefes[i] = d.jefes:sub(i, i) == "1" end
    end
    for _, t in ipairs(TALLER) do
        local mx = t.max or #t.precios
        save[t.id] = entero(d[t.id], 0, mx, save[t.id])
    end
    if type(d.sinFin) == "boolean" then save.sinFin = d.sinFin end
    if save.jefes[2] then save.sinFin = true end
    save.recordSF = entero(d.recordSF, 0, 9999, 0)
    save.recordPts = entero(d.recordPts, 0, 99999999, 0)
    if type(d.sonido) == "boolean" then save.sonido = d.sonido end
    if type(d.musica) == "boolean" then save.musica = d.musica end
    save.finales = entero(d.finales, 0, 999, 0)
    save.doomsday = entero(d.doomsday, 0, 9999, 0)   -- (3.0) los guardados viejos no lo tienen: 0
    save.skin = entero(d.skin, 1, 99, 1)             -- (3.0)
    save.doomsita = entero(d.doomsita, 0, 99999, 0)  -- (3.0) DOOMSITA (las viejas: 0; la CAPA se lee con el TALLER)
    save.dsTotal = entero(d.dsTotal, 0, 9999999, 0)  -- (3.0) LOGROS (el IMAN se lee con el TALLER)
    save.copos = entero(d.copos, 0, 9999999, 0)
    save.yetis = entero(d.yetis, 0, 9999999, 0)
    save.arma = entero(d.arma, 1, #ARMAS, 1)
    if ARMAS[save.arma].id and (save[ARMAS[save.arma].id] or 0) < 1 then save.arma = 1 end
    return true
end
local function DIF() return DIFS[save.dif] end

-- =====================================================================
-- ARTE: paleta, sprites dibujados en codigo, fondos y atlas
-- =====================================================================
local PAL = {
    k = {0.07, 0.07, 0.12}, w = {1, 1, 1}, W = {0.78, 0.88, 1}, b = {0.25, 0.55, 1}, B = {0.1, 0.18, 0.45},
    c = {0.45, 0.95, 1}, g = {0.68, 0.7, 0.78}, G = {0.36, 0.37, 0.48}, r = {0.95, 0.22, 0.22}, R = {0.55, 0.08, 0.12},
    o = {1, 0.58, 0.1}, y = {1, 0.9, 0.25}, Y = {0.82, 0.56, 0.08}, v = {0.35, 0.85, 0.35}, V = {0.12, 0.5, 0.25},
    p = {0.72, 0.42, 1}, P = {0.38, 0.16, 0.6}, n = {0.62, 0.38, 0.18}, N = {0.34, 0.2, 0.1}, m = {1, 0.52, 0.78},
    l = {1, 0.42, 0.05}, s = {1, 0.85, 0.65},
}
local Q = {}          -- Q[nombre] = {quad, w, h}
local lote            -- sprite batch unico para todo lo que se mueve

local function circ(x, y, cx, cy, r) local dx, dy = x - cx, y - cy; return dx * dx + dy * dy <= r * r end

function ARTE.defs()
    local D = {}
    local function S(id, filas, extra)
        local d = {id = id, filas = filas}
        if extra then for k, v in pairs(extra) do d[k] = v end end
        D[#D + 1] = d
    end
    local function F(id, w, h, pix, extra)
        local d = {id = id, w = w, h = h, pix = pix}
        if extra then for k, v in pairs(extra) do d[k] = v end end
        D[#D + 1] = d
    end
    -- NEVABOT (mira a la derecha)
    local cuerpo = {
        ".....y......",
        ".....g......",
        "...wwwwww...",
        "..wwwwwwww..",
        "..wBBBBBBw..",
        "..wBBcBBcw..",
        "..wwwwwwww..",
        "...bbbbbgggW",
        "..bbwwbbgggW",
        "..bbwwbbb...",
        "...bbbbb....",
    }
    local function robot(ultima, cambio)
        local t = {}
        for i = 1, #cuerpo do t[i] = cuerpo[i] end
        if cambio then for k, v in pairs(cambio) do t[k] = v end end
        t[12] = ultima
        return t
    end
    S("nb1", robot("...G...G...."))
    S("nb2", robot("....G.G....."))
    S("nbS", robot("..G.....G...", {[11] = "...bbbbb...."}))
    S("nbP", robot("...G...G....", {[8] = "...bbbbbbgggW", [9] = "..bbwwbbbgggW"}))
    S("nbAy", robot("..G.....G...", {[6] = "..wBrBBrBw.."}))
    F("nbG", 14, 15, function(x, y)
        if y == 0 and x == 7 then return "y" end
        if y == 1 and x == 7 then return "g" end
        if circ(x, y, 6.5, 7.5, 6.6) then
            if y >= 6 and y <= 8 and x >= 3 and x <= 11 then
                if y == 7 and (x == 6 or x == 9) then return "c" end
                return "B"
            end
            if circ(x, y, 4, 4.5, 1.5) then return "w" end
            return (x + y > 15) and "W" or "w"
        end
        if y == 14 and (x == 4 or x == 9) then return "G" end
    end)
    S("cabeza", {"...y...", ".wwwww.", "wBcBBcw", "wwwwwww", ".bbbbb.", "..G.G.."}, {borde = false})
    -- enemigos 10x10 (con contorno 12x12)
    local diablo = {
        "....oo....", "...oyyo...", "R..rrrr..R", "Rrrrrrrrrr", ".rwwrrwwr.",
        ".rwkrrwkr.", ".rrrrrrrr.", ".rrwRRwrr.", "..rrrrrr..", "..R....R..",
    }
    S("diablo1", diablo)
    local d2 = {}
    for i = 1, 9 do d2[i] = diablo[i] end
    d2[1] = "...oo....."; d2[2] = "..oyyo...."; d2[10] = "...R..R..."
    S("diablo2", d2)
    local pingu = {
        "....y.....", "....g.....", "..GGGGGG..", ".GGcGGcGG.", ".GGGGGooo.",
        ".GwwwwwGG.", "GGwwwwwGGG", ".GwwwwwGG.", "..GGGGGG..", "..oo..oo..",
    }
    S("pingu1", pingu)
    local p2 = {}
    for i = 1, 9 do p2[i] = pingu[i] end
    p2[10] = ".oo....oo."
    S("pingu2", p2)
    S("slime1", {
        "..........", "..........", "...vvvv...", "..vvvvvv..", ".vvwvvwvv.",
        ".vvkvvkvv.", "vvvvvvvvvv", "vvvvvvvvvv", "vVvvvvvvVv", "VVVVVVVVVV",
    })
    S("slime2", {
        "..........", "..........", "..........", "....vv....", ".vvvvvvvv.",
        "vvvwvvwvvv", "vvvkvvkvvv", "vvvvvvvvvv", "vVvvvvvvVv", "VVVVVVVVVV",
    })
    S("murcielago1", {
        "l........l", "ll......ll", "lll.PP.lll", ".llPPPPll.", "..PyPPyP..",
        "...PPPP...", "....PP....", "..........", "..........", "..........",
    })
    S("murcielago2", {
        "..........", "..........", "....PP....", "...PPPP...", "..PyPPyP..",
        ".llPPPPll.", "lll.PP.lll", "ll......ll", "l........l", "..........",
    })
    local cab = {
        "...rrr....", "..rr......", "..gggggg..", ".gGGGGGGg.", ".gGrGGrGg.",
        ".gggggggg.", ".GgwggwgG.", "..gggggg..", "..gG..Gg..", "..GG..GG..",
    }
    S("caballero1", cab)
    local c2 = {}
    for i = 1, 9 do c2[i] = cab[i] end
    c2[10] = ".GG....GG."
    S("caballero2", c2)
    S("chispa1", {
        "..........", "...pppp...", "..pccccp..", "..pcwwcp..", "pppppppppp",
        "PyPPyPPyPP", ".PPPPPPPP.", "...y..y...", "..........", "..........",
    })
    S("chispa2", {
        "..........", "...pppp...", "..pccccp..", "..pcwwcp..", "pppppppppp",
        "PPyPPyPPyP", ".PPPPPPPP.", "..y....y..", "...o..o...", "..........",
    })
    -- enemigos nuevos
    S("topo1", {
        "...yyyy...", "..gggggg..", ".nnnnnnnn.", ".nnwnnwnn.", ".nnknnknn.",
        "nnnnyynnnn", "nnnnyynnnn", ".nnnnnnnn.", "..NN..NN..", "..NN..NN..",
    })
    S("topo2", {
        "...yyyy...", "..gggggg..", ".nnnnnnnn.", ".nnwnnwnn.", ".nnknnknn.",
        "nnnnyynnnn", "nnnnyynnnn", ".nnnnnnnn.", ".NN....NN.", ".NN....NN.",
    })
    S("pincho1", {
        "....w.....", "..m.mm.m..", "...mmmm...", "wmmwmmmmmw", ".mmkmmkmm.",
        ".mmmmmmmm.", "wmmmRRmmmw", "...mmmm...", "..m.mm.m..", "....w.....",
    })
    S("pincho2", {
        ".....w....", ".m..mm..m.", "...mmmm...", ".mmwmmmmm.", "wmmkmmkmmw",
        ".mmmmmmmm.", ".mmmRRmmm.", "w..mmmm..w", ".m..mm..m.", ".....w....",
    })
    S("soplon1", {
        "...vvvv...", "..vVVVVv..", ".vVwVVwVv.", ".vVkVVkVv.", "..vvvvvv..",
        ".oooooooyw", "ooYooooyyw", ".oooooooyw", "..N....N..", "..NN..NN..",
    })
    S("soplon2", {
        "...vvvv...", "..vVVVVv..", ".vVwVVwVv.", ".vVkVVkVv.", "..vvvvvv..",
        ".oooooooy.", "ooYooooyyw", ".oooooooy.", "..N....N..", ".NN....NN.",
    })
    S("arana1", {
        "....bb....", "...bccb...", "B.bcwwcb.B", ".BbckkcbB.", "BBbccccbBB",
        "..bbbbbb..", ".B.B..B.B.", "B..B..B..B", "..........", "..........",
    })
    S("arana2", {
        "....bb....", "...bccb...", "..bcwwcb..", "BBbckkcbBB", ".Bbccccb.B",
        "B.bbbbbb.B", "..B.BB.B..", ".B..BB..B.", "..........", "..........",
    })
    -- armas nuevas (iconos) y sus tiros
    S("armaT", {"ww.....", "WW..ww.", "....WW.", "ww.....", "WW..ww.", "....WW."})
    F("armaG", 7, 7, function(x, y)
        if circ(x, y, 3, 3, 3.3) then
            if circ(x, y, 2, 2, 1) then return "w" end
            return ((x + y) % 3 == 0) and "b" or "c"
        end
    end)
    S("armaV", {"cc.w...", "...cc.w", "w.cc...", "..w.cc.", "cc...w."})
    S("armaB", {"cc.....", "ccc....", ".ccc...", "..ccccc", "...cccc"})
    F("granizo", 6, 6, function(x, y)
        if circ(x, y, 2.5, 2.5, 2.9) then
            if circ(x, y, 1.5, 1.5, 0.8) then return "w" end
            return (x + y > 5) and "b" or "c"
        end
    end)
    S("copo", {".w.", "wcw", ".w."}, {borde = false})
    S("bumeran", {"cc...", "ccc..", ".cccc", "..ccc", "...cc"})
    S("cristal", {".w.", "wcb", "wcb", "cbb", ".b.", ".b."})
    -- nieve encima de un enemigo (3 niveles, del tamano del sprite con contorno)
    for L = 1, 3 do
        F("nieve" .. L, 12, 12, function(x, y)
            local borde = (x == 0 or x == 11) and 2 or ((x == 1 or x == 10) and 1 or 0)
            local alto = L * 3 + ((x % 3 == 1) and 1 or 0) - borde
            if L == 3 and y >= 3 and y <= 5 and (x == 3 or x == 8) then return nil end
            if y >= 12 - alto then
                if y == 11 or x == 11 then return "W" end
                return "w"
            end
        end, {borde = false})
    end
    -- bolas de nieve: una por tipo, con un pedacito del enemigo asomando
    for tipo, T in pairs(TIPOS) do
        F("bola_" .. tipo, 12, 12, function(x, y)
            if not circ(x, y, 5.5, 5.5, 6) then return nil end
            if y <= 1 and x >= 4 and x <= 7 then return T.mancha end
            if y == 5 and (x == 4 or x == 7) then return "k" end
            if circ(x, y, 3.5, 3, 1.5) then return "w" end
            if (x - 5.5) + (y - 5.5) > 3.5 then return "W" end
            return "w"
        end)
    end
    -- jefes
    D[#D + 1] = {id = "jefe1a", w = 28, h = 30, blanco = true, pix = ARTE.jefe1(1)}
    D[#D + 1] = {id = "jefe1b", w = 28, h = 30, blanco = true, pix = ARTE.jefe1(2)}
    D[#D + 1] = {id = "jefe2a", w = 28, h = 28, blanco = true, pix = ARTE.jefe2(1)}
    D[#D + 1] = {id = "jefe2b", w = 28, h = 28, blanco = true, pix = ARTE.jefe2(2)}
    D[#D + 1] = {id = "jefe3a", w = 30, h = 30, blanco = true, pix = ARTE.jefe3(1)}
    D[#D + 1] = {id = "jefe3b", w = 30, h = 30, blanco = true, pix = ARTE.jefe3(2)}
    D[#D + 1] = {id = "jefe4a", w = 32, h = 24, blanco = true, pix = ARTE.jefe4(1)}
    D[#D + 1] = {id = "jefe4b", w = 32, h = 24, blanco = true, pix = ARTE.jefe4(2)}
    D[#D + 1] = {id = "jefe5a", w = 32, h = 22, blanco = true, pix = ARTE.jefe5(1)}
    D[#D + 1] = {id = "jefe5b", w = 32, h = 22, blanco = true, pix = ARTE.jefe5(2)}
    D[#D + 1] = {id = "jefe6a", w = 32, h = 24, blanco = true, pix = ARTE.jefe6(1)}
    D[#D + 1] = {id = "jefe6b", w = 32, h = 24, blanco = true, pix = ARTE.jefe6(2)}
    -- premios
    S("manzana", {"...V...", "..rV...", ".rrrrr.", "rrwrrrr", "rrrrrrr", "rrrrrrr", ".rrrrr."})
    S("cereza", {"....VV.", "...V.V.", "..V..V.", ".rr.rr.", "rwrrwrr", "rrrrrrr", ".rr.rr."})
    S("helado", {".mmmm..", "mmwmmm.", "mmmmmm.", ".nynyn.", "..nyn..", "..nyn..", "...n..."})
    S("pastel", {"...r...", "..www..", ".mmmmm.", "wwwwwww", "mmmmmmm", "nnnnnnn", "NNNNNNN"})
    S("gema", {"..ccc..", ".cwccc.", "ccccccc", ".bcccb.", "..bcb..", "...b..."})
    F("moneda1", 7, 7, function(x, y)
        if not circ(x, y, 3, 3, 3.3) then return nil end
        if x == 2 and y == 2 then return "w" end
        return circ(x, y, 3, 3, 2.2) and "y" or "Y"
    end)
    F("moneda2", 7, 7, function(x, y)
        local dx, dy = (x - 3) * 1.9, y - 3
        if dx * dx + dy * dy > 10.5 then return nil end
        return (abs(dx) < 1.2) and "y" or "Y"
    end)
    for i, po in ipairs(POCIONES) do
        local X = po.col
        S("pocion" .. i, {"..gg..", "..ww..", ".w" .. X .. X .. "w.", "w" .. X .. X .. X .. X .. "w",
            "w" .. X .. "w" .. X .. X .. "w", "w" .. X .. X .. X .. X .. "w", ".w" .. X .. X .. "w."})
    end
    for i, L in ipairs(LETRAS) do
        local gl = GLIFOS[L]
        F("letra" .. i, 9, 9, function(x, y)
            if not circ(x, y, 4, 4, 4.4) then return nil end
            if x >= 3 and x <= 5 and y >= 2 and y <= 6 and gl[y - 1]:sub(x - 2, x - 2) == "1" then return "B" end
            if not circ(x, y, 4, 4, 3.3) then return "b" end
            return "w"
        end)
        F("letraH" .. i, 7, 7, function(x, y)
            if not circ(x, y, 3, 3, 3.5) then return nil end
            if x >= 2 and x <= 4 and y >= 1 and y <= 5 and gl[y]:sub(x - 1, x - 1) == "1" then return "B" end
            if not circ(x, y, 3, 3, 2.6) then return "c" end
            return "w"
        end, {borde = false})
    end
    S("estrella", {"...y...", "...y...", "yyyyyyy", ".yyyyy.", "..yyy..", ".yy.yy.", "y.....y"})
    S("estrellaV", {"...G...", "...G...", "GGGGGGG", ".GGGGG.", "..GGG..", ".GG.GG.", "G.....G"})
    S("candado", {"..ggg..", ".g...g.", ".g...g.", "yyyyyyy", "yyYkYyy", "yyykyyy", "YYYYYYY"})
    S("flecha", {"....w..", "....ww.", "wwwwwww", "....ww.", "....w.."})
    S("botas", {".bbb...", ".bbb...", ".bbbbb.", "bbbbbbb", "GGGGGGG"})
    S("corazon", {".rr.rr.", "rrrrrrr", "rwrrrrr", "rrrrrrr", ".rrrrr.", "..rrr..", "...r..."})
    S("iman", {"gg...gg", "rr...bb", "rr...bb", "rr...bb", "rrr.bbb", ".rrrbb.", "..rrb.."})
    F("bombaN", 8, 8, function(x, y)
        if (x == 5 and y == 1) or (x == 6 and y == 0) then return "n" end
        if x == 7 and y == 0 then return "y" end
        if circ(x, y, 3.5, 4.5, 3.3) then return ((x + y) > 9) and "W" or "w" end
    end)
    -- disparos y proyectiles
    F("tiro", 4, 4, function(x, y) if circ(x, y, 1.5, 1.5, 2) then return (x + y > 3) and "W" or "w" end end)
    F("tiroG", 6, 6, function(x, y) if circ(x, y, 2.5, 2.5, 2.9) then return (x + y > 6) and "W" or "w" end end)
    F("fuego", 6, 6, function(x, y)
        if circ(x, y, 2.5, 2.5, 1.2) then return "y" end
        if circ(x, y, 2.5, 2.5, 2.2) then return "o" end
        if circ(x, y, 2.5, 2.5, 3) then return "r" end
    end)
    F("chispaT", 4, 4, function(x, y) if circ(x, y, 1.5, 1.5, 2) then return (x == 1 and y == 1) and "w" or "p" end end)
    F("morada", 6, 6, function(x, y)
        if circ(x, y, 2.5, 2.5, 1.3) then return "m" end
        if circ(x, y, 2.5, 2.5, 3) then return "P" end
    end)
    S("bellota", {"..N...", ".NNNN.", "NNNNNN", ".nnnn.", ".nnsn.", "..nn.."})
    F("rayo", 5, 14, function(x, y)
        local cx = 2 + ((floor(y / 3) % 2 == 0) and -1 or 1)
        if abs(x - cx) == 0 then return "w" end
        if abs(x - cx) == 1 then return "y" end
    end)
    F("anillo", 7, 7, function(x, y)
        if circ(x, y, 3, 3, 3.4) and not circ(x, y, 3, 3, 1.6) then return (y < 3) and "c" or "v" end
    end)
    F("nubarron", 14, 10, function(x, y)
        local dentro = circ(x, y, 4, 6, 3.6) or circ(x, y, 7, 4, 4) or circ(x, y, 10, 6, 3.6)
        if not dentro then return nil end
        if y == 5 and (x == 5 or x == 9) then return "r" end
        if y == 4 and (x == 4 or x == 10) then return "k" end
        if y >= 8 then return "P" end
        return "G"
    end)
    F("burbuja", 18, 18, function(x, y)
        if circ(x, y, 8.5, 8.5, 9) and not circ(x, y, 8.5, 8.5, 8) then return "c" end
        if circ(x, y, 5, 5, 1.2) then return "w" end
    end, {borde = false})
    -- (2.0) icono de las BOTAS RESORTE
    S("resorte", {"rrrrrrr", ".ggggg.", "g.....g", ".ggggg.", "g.....g", ".ggggg.", "GGGGGGG"})
    S("p1", {"w"}, {borde = false})
    S("p2", {"ww", "ww"}, {borde = false})
    -- cuadros de cada zona: plataforma y pared
    -- (antes) for z = 1, 5 do
    for z = 1, NZONAS do
        F("plat" .. z, 8, 8, ARTE.tile(z, false), {borde = false})
        F("muro" .. z, 8, 8, ARTE.tile(z, true), {borde = false})
    end
    return D
end

function ARTE.tile(z, muro)
    return function(x, y)
        if z == 1 then
            if muro then
                if x == 0 or x == 7 then return "N" end
                return (y % 4 == 0 and x % 3 == 1) and "N" or "n"
            end
            if y == 0 then return (x % 4 == 1) and "W" or "w" end
            if y == 1 then return (x % 3 == 0) and "w" or "W" end
            if x == 0 or x == 7 then return "N" end
            if y == 4 then return "N" end
            return "n"
        elseif z == 2 then
            if y == 0 and not muro then return "w" end
            if y == 3 or y == 7 then return "G" end
            if (y < 3 and x == 3) or (y > 3 and y < 7 and x == 7) then return "G" end
            if (x + y) % 5 == 0 then return "W" end
            return "g"
        elseif z == 3 then
            if y == 0 and not muro then return (x % 2 == 0) and "o" or "l" end
            local c = (x * 3 + y * 5) % 11
            if c == 0 or c == 1 then return "l" end
            if c == 5 then return "R" end
            return (y < 2) and "G" or "k"
        elseif z == 4 then
            if muro then
                if (x + y) % 4 == 0 then return "W" end
                return "w"
            end
            if y >= 6 and (x == 0 or x == 3 or x == 7) then return nil end
            if y == 7 then return "W" end
            if y == 0 then return (x == 0 or x == 7) and "W" or "w" end
            return (y >= 5) and "W" or "w"
        elseif z == 6 then
            if y == 0 and not muro then return (x % 3 == 0) and "w" or "c" end
            if (x + y) % 4 == 0 then return "p" end
            if (x - y) % 5 == 0 and not muro then return "c" end
            if muro and x % 4 == 0 then return "b" end
            return "P"
        else
            if y == 0 or y == 7 or x == 0 or x == 7 then return "G" end
            if (x == 1 or x == 6) and (y == 1 or y == 6) then return "w" end
            if y == 4 and not muro then return "c" end
            if x == 4 and muro then return "b" end
            return "g"
        end
    end
end

-- jefes dibujados con formas (cada uno con 2 cuadros de animacion)
function ARTE.jefe1(f)   -- TRONCOLOSO: un tronco gigante con gorro de nieve
    return function(x, y)
        local dx = x - 13.5
        if y >= 1 and y <= 7 and (dx * dx) / 169 + ((y - 6) ^ 2) / 25 <= 1 then
            if y <= 2 or (x + y) % 6 == 0 then return "W" end
            return "w"
        end
        local by = (f == 1) and 14 or 11
        if (x <= 3 or x >= 24) and y >= by and y <= by + 2 then
            if y == by and (x == 0 or x == 27) then return "v" end
            return "N"
        end
        if x >= 4 and x <= 23 and y >= 6 and y <= 29 then
            if y >= 12 and y <= 15 and ((x >= 7 and x <= 10) or (x >= 17 and x <= 20)) then
                if y >= 13 and (x == 9 or x == 10 or x == 17 or x == 18) then return "k" end
                return "y"
            end
            if x >= 6 and x <= 11 and y == 10 + floor((x - 6) / 3) then return "k" end
            if x >= 16 and x <= 21 and y == 11 - floor((x - 16) / 3) then return "k" end
            if y >= 19 and y <= 22 and x >= 9 and x <= 18 then
                if y == 19 and x % 3 == 0 then return "w" end
                return "k"
            end
            if y >= 27 and ((x * 7 + y * 3) % 5) < 2 then return "V" end
            if f == 2 and y == 29 and x % 4 == 0 then return nil end
            if x == 4 or x == 23 or x % 5 == 1 then return "N" end
            return "n"
        end
    end
end
function ARTE.jefe2(f)   -- YELMO GIGANTE: un casco encantado
    return function(x, y)
        if y <= 8 and ((x - 14) ^ 2) / 16 + ((y - 8) ^ 2) / 64 <= 1 then
            return ((x + y) % 3 == 0) and "P" or "p"
        end
        if circ(x, y, 13.5, 15, 12.5) and y >= 5 then
            if y >= 14 and y <= 17 and x >= 4 and x <= 23 then
                if y >= 15 and y <= 16 and ((x >= 8 and x <= 10) or (x >= 17 and x <= 19)) then return (f == 1) and "r" or "o" end
                return "k"
            end
            if y >= 19 and y <= 24 and x >= 9 and x <= 18 and x % 2 == 1 then return "G" end
            if y == 9 and x % 4 == 0 then return "y" end
            if circ(x, y, 8, 10, 2.2) then return "w" end
            if x > 20 or y > 24 then return "G" end
            return "g"
        end
    end
end
function ARTE.jefe3(f)   -- MAGMATRON: un golem de roca con grietas de lava
    return function(x, y)
        if y <= 4 and x >= 10 and x <= 20 then
            local fl = (x + f) % 3
            if y >= 4 - fl then return (fl == 0) and "y" or "o" end
            return nil
        end
        if circ(x, y, 14.5, 16, 14) then
            if y >= 10 and y <= 12 and ((x >= 8 and x <= 11) or (x >= 18 and x <= 21)) then
                return (y == 11 and (x == 10 or x == 19)) and "R" or "y"
            end
            if y >= 19 and y <= 22 and x >= 10 and x <= 19 then return (y == 20 or y == 21) and "y" or "l" end
            local g = abs(sin(x * 0.7 + f * 0.6) + cos(y * 0.55))
            if g < 0.16 then return "l" end
            if g < 0.3 then return "o" end
            if (x * 5 + y * 3) % 7 == 0 then return "N" end
            return (x + y > 32) and "k" or "G"
        end
    end
end
function ARTE.jefe4(f)   -- TORMENTON: una nube de tormenta enojada
    return function(x, y)
        local function dentro(px, py)
            return circ(px, py, 8, 14, 7) or circ(px, py, 16, 9, 9) or circ(px, py, 24, 13, 7) or circ(px, py, 16, 16, 7.5)
        end
        if not dentro(x, y) then return nil end
        local pup = (f == 1) and 0 or 1
        if circ(x, y, 11, 13, 2.6) or circ(x, y, 21, 13, 2.6) then
            if (x == 11 + pup or x == 21 + pup) and (y == 13 or y == 14) then return "k" end
            return "w"
        end
        if y == 9 and ((x >= 8 and x <= 13) or (x >= 19 and x <= 24)) then return "k" end
        if y == 19 and x >= 12 and x <= 20 then return ((x + f) % 2 == 0) and "k" or "G" end
        if not dentro(x, y - 2) then return "g" end
        if y >= 20 then return "P" end
        if (x * 3 + y) % 11 == 0 then return "y" end
        return "G"
    end
end
function ARTE.jefe5(f)   -- PLATILLO X: un platillo volador con un alien
    return function(x, y)
        if y <= 11 and ((x - 16) ^ 2) / 49 + ((y - 9) ^ 2) / 64 <= 1 then
            if circ(x, y, 16, 8, 3) then
                if x == 16 and y == 7 then return "k" end
                return "v"
            end
            if circ(x, y, 13, 4, 1.2) then return "w" end
            return (x < 11 or x > 21) and "b" or "c"
        end
        if ((x - 16) ^ 2) / 256 + ((y - 13) ^ 2) / 12 <= 1 then
            if y == 13 and x % 4 == ((f == 1) and 0 or 2) then return (x % 8 == 0) and "r" or "y" end
            if y >= 14 then return "G" end
            return "g"
        end
        if y >= 16 and y <= 18 and x >= 12 and x <= 20 then return (y == 18) and "c" or "G" end
    end
end

function ARTE.jefe6(f)   -- CRISTALON: una arana gigante de cristal
    local function seg(x, y, x1, y1, x2, y2)   -- esta el punto sobre la linea?
        local dx, dy = x2 - x1, y2 - y1
        local t = clamp(((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy), 0, 1)
        local px, py = x1 + dx * t - x, y1 + dy * t - y
        return px * px + py * py <= 0.5
    end
    return function(x, y)
        for k = 0, 2 do   -- picos de cristal en la espalda
            local px = 8 + k * 8
            if y <= 6 and abs(x - px) <= y / 2 then return (x <= px) and "w" or "c" end
        end
        local dx, dy = (x - 15.5) / 10.5, (y - 12) / 7
        if dx * dx + dy * dy <= 1 then
            if circ(x, y, 11, 11, 1.7) or circ(x, y, 20, 11, 1.7) then
                if (x == 10 or x == 19) and y == 10 then return "w" end
                return (f == 1) and "r" or "R"
            end
            if (x == 14 or x == 17) and y == 9 then return "r" end
            if y == 16 and x >= 12 and x <= 19 then return (x % 2 == 0) and "w" or "k" end
            if (x + y) % 6 == 0 then return "w" end
            if (x - y) % 7 == 0 then return "B" end
            return (y < 12) and "c" or "b"
        end
        -- patas: 2 de cada lado, con rodilla (se mueven en el cuadro 2)
        local o = (f == 1) and 0 or 1
        local mx = (x > 15) and (31 - x) or x
        local pie = (x > 15) and (1 - o) or o
        if seg(mx, y, 6, 12, 2, 6) or seg(mx, y, 2, 6, pie, 23) then return (y >= 21) and "c" or "B" end
        if seg(mx, y, 7, 16, 5, 13) or seg(mx, y, 5, 13, 5 + pie, 23) then return (y >= 21) and "c" or "B" end
    end
end

function ARTE.construir()
    local defs = ARTE.defs()
    local TAM = 512
    local id = love.image.newImageData(TAM, TAM)
    local cx, cy, alto = 0, 0, 0
    local k = PAL.k
    for _, d in ipairs(defs) do
        local w = d.w or #d.filas[1]
        local h = d.h or #d.filas
        local b = (d.borde == false) and 0 or 1
        local tw, th = w + 2 * b, h + 2 * b
        local function get(x, y)
            if x < 0 or y < 0 or x >= w or y >= h then return nil end
            local ch
            if d.filas then ch = d.filas[y + 1]:sub(x + 1, x + 1) else ch = d.pix(x, y) end
            if ch == nil or ch == "." or ch == " " or ch == "" then return nil end
            return ch
        end
        for copia = 1, (d.blanco and 2 or 1) do
            if cx + tw > TAM then cx = 0; cy = cy + alto + 1; alto = 0 end
            for y = 0, h - 1 do
                for x = 0, w - 1 do
                    local ch = get(x, y)
                    if ch then
                        local col = PAL[ch] or PAL.w
                        if copia == 2 then id:setPixel(cx + b + x, cy + b + y, 1, 1, 1, 1)
                        else id:setPixel(cx + b + x, cy + b + y, col[1], col[2], col[3], 1) end
                    end
                end
            end
            if b == 1 then
                for y = -1, h do
                    for x = -1, w do
                        if not get(x, y) and (get(x - 1, y) or get(x + 1, y) or get(x, y - 1) or get(x, y + 1)) then
                            if copia == 2 then id:setPixel(cx + 1 + x, cy + 1 + y, 1, 1, 1, 1)
                            else id:setPixel(cx + 1 + x, cy + 1 + y, k[1], k[2], k[3], 1) end
                        end
                    end
                end
            end
            Q[d.id .. ((copia == 2) and "_b" or "")] = {quad = lg.newQuad(cx, cy, tw, th, TAM, TAM), w = tw, h = th}
            cx = cx + tw + 1
            alto = max(alto, th)
        end
    end
    if ARTE.TEX then ARTE.TEX.final(id) end   -- (texturas) sombra, brillo y detalle en el atlas (una sola vez)
    ARTE.img = lg.newImage(id)
    ARTE.img:setFilter("nearest", "nearest")
    lote = lg.newSpriteBatch(ARTE.img, 1200, "stream")
end

function ARTE.crearFuente()
    local chars = {}
    for k in pairs(GLIFOS) do chars[#chars + 1] = k end
    table.sort(chars)
    local ancho = 1
    for _, ch in ipairs(chars) do ancho = ancho + #GLIFOS[ch][1] + 1 end
    local id = love.image.newImageData(ancho, 5)
    local x = 0
    for _, ch in ipairs(chars) do
        for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
        x = x + 1
        local gl = GLIFOS[ch]
        for f = 1, 5 do
            for c = 1, #gl[1] do
                if gl[f]:sub(c, c) == "1" then id:setPixel(x + c - 1, f - 1, 1, 1, 1, 1) end
            end
        end
        x = x + #gl[1]
    end
    for y = 0, 4 do id:setPixel(x, y, 1, 0, 1, 1) end
    ARTE.fuente = lg.newImageFont(id, table.concat(chars), 1)
    ARTE.fuente:setFilter("nearest", "nearest")
    local clase = {}
    for _, ch in ipairs(chars) do clase[#clase + 1] = ch:match("%w") and ch or ("%" .. ch) end
    ARTE.raro = "[^" .. table.concat(clase) .. "]"
    lg.setFont(ARTE.fuente)
end

-- fondos de cada zona (se dibujan una sola vez en un canvas)
function ARTE.fondo(z)
    local cv = lg.newCanvas(W, H)
    lg.setCanvas(cv)
    lg.clear(0, 0, 0, 1)
    local g = love.math.newRandomGenerator(z * 101 + 7)
    local function grad(a, b)
        for y = 0, H - 1, 4 do
            local t = y / H
            lg.setColor(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1)
            lg.rectangle("fill", 0, y, W, 4)
        end
    end
    if z == 1 then
        grad({0.08, 0.12, 0.3}, {0.4, 0.56, 0.82})
        lg.setColor(1, 1, 0.88, 0.9); lg.circle("fill", 152, 46, 10)
        lg.setColor(0.08, 0.12, 0.3, 1); lg.circle("fill", 156, 43, 9)
        for i = 1, 40 do lg.setColor(1, 1, 1, g:random() * 0.7); lg.rectangle("fill", g:random(0, W), g:random(16, 90), 1, 1) end
        lg.setColor(0.5, 0.6, 0.82, 1)
        lg.polygon("fill", -20, 170, 40, 90, 100, 170); lg.polygon("fill", 60, 170, 130, 80, 200, 170); lg.polygon("fill", 140, 170, 200, 100, 260, 170)
        lg.setColor(0.88, 0.93, 1, 1)
        lg.polygon("fill", 40, 90, 30, 102, 50, 102); lg.polygon("fill", 130, 80, 118, 96, 142, 96); lg.polygon("fill", 200, 100, 190, 112, 210, 112)
        for capa = 1, 2 do
            for i = 0, 16 do
                local x = i * 13 + g:random(-4, 4) + capa * 6
                local h = g:random(22, 40) + capa * 8
                local base = 186 + capa * 4
                local verde = (capa == 1) and {0.12, 0.32, 0.3} or {0.08, 0.24, 0.2}
                lg.setColor(0.25, 0.15, 0.1, 1); lg.rectangle("fill", x - 1, base - 6, 3, 6)
                for k = 0, 2 do
                    local yy = base - 6 - k * h / 4
                    local ww = (8 - k * 2) + capa
                    lg.setColor(verde[1], verde[2], verde[3], 1)
                    lg.polygon("fill", x - ww, yy, x + ww, yy, x, yy - h / 3)
                    lg.setColor(0.9, 0.95, 1, 1)
                    lg.polygon("fill", x - 2, yy - h / 3 + 3, x + 2, yy - h / 3 + 3, x, yy - h / 3)
                end
            end
        end
        lg.setColor(0.86, 0.92, 1, 1); lg.rectangle("fill", 0, 186, W, 14)
    elseif z == 2 then
        grad({0.1, 0.06, 0.18}, {0.22, 0.14, 0.3})
        for y = 16, H, 8 do
            for x = 0, W, 16 do
                local ox = ((y / 8) % 2 == 0) and 0 or 8
                lg.setColor(0.3, 0.22, 0.4, 0.35); lg.rectangle("fill", x + ox, y, 15, 7)
            end
        end
        for i = 0, 2 do
            local x = 30 + i * 60
            lg.setColor(0.05, 0.03, 0.1, 1); lg.rectangle("fill", x, 50, 20, 34); lg.circle("fill", x + 10, 50, 10)
            lg.setColor(1, 0.8, 0.3, 0.55); lg.rectangle("fill", x + 3, 52, 14, 30); lg.circle("fill", x + 10, 52, 7)
            lg.setColor(0.05, 0.03, 0.1, 1); lg.rectangle("fill", x + 9, 44, 2, 40); lg.rectangle("fill", x, 66, 20, 2)
        end
        for i = 0, 3 do
            local x = 4 + i * 60
            lg.setColor(0.7, 0.1, 0.15, 1); lg.polygon("fill", x, 100, x + 14, 100, x + 14, 140, x + 7, 132, x, 140)
            lg.setColor(1, 0.85, 0.2, 1); lg.rectangle("fill", x + 5, 108, 4, 4)
        end
        for i = 0, 3 do
            local x = 52 + i * 34
            lg.setColor(0.4, 0.25, 0.15, 1); lg.rectangle("fill", x, 150, 3, 10)
            lg.setColor(1, 0.55, 0.1, 0.9); lg.circle("fill", x + 1.5, 147, 3)
            lg.setColor(1, 0.9, 0.3, 0.9); lg.circle("fill", x + 1.5, 147, 1.5)
        end
    elseif z == 3 then
        grad({0.2, 0.03, 0.03}, {0.5, 0.12, 0.05})
        for i = 1, 30 do lg.setColor(1, 0.5, 0.1, g:random() * 0.6); lg.rectangle("fill", g:random(0, W), g:random(20, 150), 1, 1) end
        lg.setColor(0.14, 0.06, 0.06, 1)
        lg.polygon("fill", -10, 190, 70, 70, 90, 70, 170, 190)
        lg.polygon("fill", 110, 190, 170, 110, 182, 110, 240, 190)
        lg.setColor(1, 0.45, 0.05, 1)
        lg.rectangle("fill", 70, 66, 20, 6)
        lg.polygon("fill", 76, 72, 84, 72, 92, 150, 86, 150)
        lg.polygon("fill", 170, 108, 182, 108, 172, 160)
        lg.setColor(1, 0.8, 0.2, 0.25); lg.circle("fill", 80, 66, 20)
        lg.setColor(0.4, 0.35, 0.35, 0.5)
        for i = 0, 4 do lg.circle("fill", 80 + i * 6, 50 - i * 8, 6 + i * 2) end
        lg.setColor(1, 0.4, 0.05, 1); lg.rectangle("fill", 0, 184, W, 16)
    elseif z == 4 then
        grad({0.35, 0.6, 0.95}, {0.85, 0.93, 1})
        lg.setColor(1, 0.95, 0.6, 0.9); lg.circle("fill", 40, 40, 14)
        lg.setColor(1, 1, 0.8, 0.3); lg.circle("fill", 40, 40, 20)
        for i = 1, 9 do
            local x, y = g:random(-10, 200), g:random(50, 180)
            lg.setColor(1, 1, 1, 0.75)
            lg.circle("fill", x, y, 8); lg.circle("fill", x + 10, y - 4, 10); lg.circle("fill", x + 20, y, 8)
            lg.rectangle("fill", x, y, 20, 8)
        end
        lg.setColor(0.45, 0.32, 0.22, 1); lg.polygon("fill", 130, 70, 170, 70, 158, 86, 142, 86)
        lg.setColor(0.35, 0.75, 0.4, 1); lg.rectangle("fill", 130, 66, 40, 5)
    elseif z == 6 then   -- CUEVA DE CRISTAL
        grad({0.04, 0.06, 0.14}, {0.16, 0.08, 0.26})
        for i = 1, 5 do   -- brillos de fondo
            lg.setColor(0.4, 0.9, 1, 0.07); lg.circle("fill", g:random(10, 190), g:random(40, 170), g:random(18, 34))
        end
        lg.setColor(0.1, 0.08, 0.2, 1)   -- estalactitas
        for i = 0, 12 do
            local x = i * 16 + g:random(-3, 3)
            local h = g:random(10, 34)
            lg.polygon("fill", x - 6, 16, x + 6, 16, x, 16 + h)
        end
        local function cristalGrande(x, base, h, ancho, r, gg, b)
            lg.setColor(r * 0.55, gg * 0.55, b * 0.55, 1)
            lg.polygon("fill", x - ancho, base, x + ancho, base, x + ancho, base - h + ancho, x, base - h, x - ancho, base - h + ancho)
            lg.setColor(r, gg, b, 1)
            lg.polygon("fill", x - ancho, base, x, base, x, base - h, x - ancho, base - h + ancho)
            lg.setColor(1, 1, 1, 0.5); lg.rectangle("fill", x - ancho + 1, base - h + ancho, 1, h - ancho - 2)
        end
        for i = 1, 9 do
            local x = g:random(0, 200)
            local h = g:random(24, 60)
            if i % 2 == 0 then cristalGrande(x, 192, h, g:random(4, 7), 0.4, 0.85, 1)
            else cristalGrande(x, 192, h, g:random(4, 7), 0.8, 0.45, 1) end
        end
        lg.setColor(0.2, 0.12, 0.32, 1); lg.rectangle("fill", 0, 186, W, 14)
    else
        grad({0.02, 0.01, 0.06}, {0.12, 0.05, 0.2})
        for i = 1, 140 do
            local b = g:random()
            lg.setColor(0.8 + b * 0.2, 0.8 + b * 0.2, 1, 0.3 + b * 0.7)
            lg.rectangle("fill", g:random(0, W), g:random(16, H), 1, 1)
        end
        lg.setColor(0.5, 0.2, 0.7, 0.12); lg.circle("fill", 60, 120, 50)
        lg.setColor(0.2, 0.4, 0.8, 0.1); lg.circle("fill", 150, 80, 40)
        lg.setColor(0.9, 0.55, 0.3, 1); lg.circle("fill", 150, 60, 18)
        lg.setColor(0.7, 0.35, 0.2, 1); lg.rectangle("fill", 132, 56, 36, 3); lg.rectangle("fill", 134, 66, 32, 2)
        lg.setColor(1, 0.85, 0.6, 0.9); lg.ellipse("line", 150, 60, 30, 6)
        lg.setColor(0.7, 0.7, 0.8, 1); lg.circle("fill", 30, 40, 6)
    end
    lg.setColor(0, 0, 0.05, 0.28); lg.rectangle("fill", 0, 0, W, H)
    lg.setCanvas()
    lg.setColor(1, 1, 1, 1)
    return cv
end

-- dibujar en el lote (no crea tablas ni textos)
local function spr(id, x, y, flip, r, g, b, a)
    local q = Q[id]
    lote:setColor(r or 1, g or 1, b or 1, a or 1)
    if flip then lote:add(q.quad, floor(x) + q.w, floor(y), 0, -1, 1)
    else lote:add(q.quad, floor(x), floor(y)) end
end
local function sprRot(id, cx, cy, ang, a)
    local q = Q[id]
    lote:setColor(1, 1, 1, a or 1)
    lote:add(q.quad, floor(cx), floor(cy), ang, 1, 1, q.w / 2, q.h / 2)
end
local function sprEsc(id, x, y, s, flip, a)
    local q = Q[id]
    lote:setColor(1, 1, 1, a or 1)
    if flip then lote:add(q.quad, floor(x) + q.w * s, floor(y), 0, -s, s)
    else lote:add(q.quad, floor(x), floor(y), 0, s, s) end
end
local function caja(x, y, w, h, r, g, b, a)   -- un rectangulo dentro del lote
    lote:setColor(r, g, b, a or 1)
    lote:add(Q.p1.quad, x, y, 0, w, h)
end

-- =====================================================================
-- ESTADO DEL JUEGO
-- =====================================================================
local G = {
    estado = "titulo", sel = 1, zonaSel = 1, tallerSel = 1, pausaSel = 1, aviso = nil,
    entrada = {}, forzar = nil, modo = "aventura", piso = 1, zona = 1, puntos = 0, vidas = 3,
    letras = {false, false, false, false}, fase = "intro", faseT = 0, tPiso = 0, danado = false,
    nubSalio = false, comboMax = 0, temblor = 0, flash = 0, velMult = 1, esJefe = false,
    estrellasPiso = 0, contT = 0, tallerDesde = "menu", lluvia = 0, lluviaT = 0, continues = 0,
    knocks = 0, finT = 0, goT = 0, monedasRun = 0,
    lentoT = 0, finVar = 1,
}
local P = {x = 96, y = 182, w = 8, h = 10, vx = 0, vy = 0, dir = 1, suelo = true, ignorarY = -1, ignorarT = 0,
    inv = 0, muerto = false, muertoT = 0, tDisp = 0, anim = 0, globoT = 0, escudoT = 0, velPot = false,
    largoPot = false, fuertePot = false, bufSalto = 0, coyote = 0, vioA = false, patada = 0, combo = 0, giro = 0, golpeT = 0}
local ENE, TIROS, FUEGOS, PREM, PARTS, TEXTOS, AMB = {}, {}, {}, {}, {}, {}, {}
for i = 1, 16 do ENE[i] = {activo = false} end
-- (antes) for i = 1, 6 do TIROS[i] = {activo = false, x = 0, y = 0, w = 4, h = 4} end
for i = 1, 12 do TIROS[i] = {activo = false, x = 0, y = 0, w = 4, h = 4, modo = "normal", giro = 0} end
for i = 1, 28 do FUEGOS[i] = {activo = false, x = 0, y = 0, w = 4, h = 4} end
for i = 1, 48 do PREM[i] = {activo = false, x = 0, y = 0, w = 7, h = 7} end
for i = 1, 240 do PARTS[i] = {vida = 0} end
for i = 1, 12 do TEXTOS[i] = {t = 0, s = ""} end
for i = 1, 36 do AMB[i] = {x = 0, y = 0, v = 0, f = 0} end
local B = {activo = false, x = 0, y = 0, w = 24, h = 24, ignorarT = 0, ignorarY = -1}
local NUB = {activo = false, x = 0, y = 0, w = 12, h = 8}
local mapa = {}
for r = 1, FILAS do mapa[r] = {} for c = 1, COLS do mapa[r][c] = 0 end end
local TOPES, NTOPES = {}, 0
local JOYS = {}
local partIdx = 0

local Nivel, Jugador, Ene, Bola, Jefe, Juego, Menu, Taller, Dibujo = {}, {}, {}, {}, {}, {}, {}, {}, {}

local function avisar(txt, col, t) G.aviso = {txt = txt, col = col or C.blanco, t = t or 2} end

-- ------------------------------------------------------------------ particulas (piscina fija, sin basura)
local function particula(x, y, vx, vy, vida, r, g, b, grav, tam)
    partIdx = partIdx % #PARTS + 1
    local p = PARTS[partIdx]
    p.x, p.y, p.vx, p.vy, p.vida, p.max = x, y, vx, vy, vida, vida
    p.r, p.g, p.b, p.grav, p.tam = r, g, b, grav or 120, tam or 1
end
local function estallido(x, y, n, r, g, b, vel, vida, tam)
    for i = 1, n do
        local a = rnd() * pi * 2
        local v = (vel or 60) * (0.4 + rnd() * 0.6)
        particula(x, y, cos(a) * v, sin(a) * v - 20, (vida or 0.5) * (0.6 + rnd() * 0.5), r, g, b, 140, tam or ((rnd() < 0.3) and 2 or 1))
    end
end
local function textoFlotante(s, x, y, col)
    local mejor, tm = TEXTOS[1], 99
    for i = 1, #TEXTOS do if TEXTOS[i].t < tm then tm = TEXTOS[i].t; mejor = TEXTOS[i] end end
    for k = 1, #TEXTOS do   -- que no se encimen
        local o = TEXTOS[k]
        if o ~= mejor and o.t > 0.4 and abs(o.y - y) < 7 and abs(o.x + textoAncho(o.s) / 2 - x) < 50 then y = o.y - 7 end
    end
    mejor.s = s; mejor.x = clamp(x - textoAncho(s) / 2, 1, W - textoAncho(s) - 1); mejor.y = clamp(y, TOP + 1, H - 8)
    mejor.t = 1.1; mejor.col = col or C.blanco
end

-- =====================================================================
-- NIVEL: mapa de plataformas
-- =====================================================================
local function tileEn(x, top)
    local r = floor((top - TOP) / TS + 0.5) + 1
    local c = floor(x / TS) + 1
    local f = mapa[r]
    return f ~= nil and f[c] ~= nil and f[c] > 0
end
local function apoyo(x, w, top) return tileEn(x + 2, top) or tileEn(x + w - 3, top) end
local function topFila(r) return TOP + (r - 1) * TS end

-- gravedad + aterrizar en plataformas (solo se atraviesan de abajo hacia arriba)
local function caer(e, dt, grav, vmax)
    local prevPie = e.y + e.h
    e.vy = e.vy + (grav or GRAV) * dt
    local vm = vmax or 230
    if e.vy > vm then e.vy = vm end
    e.y = e.y + e.vy * dt
    if e.y < TOP then e.y = TOP; if e.vy < 0 then e.vy = 0 end end
    local pie = e.y + e.h
    local antes = e.suelo
    e.suelo = false
    if e.vy >= 0 then
        for i = 1, NTOPES do
            local top = TOPES[i]
            if top >= prevPie - 0.6 and top <= pie then
                if top == SUELO or ((e.ignorarT <= 0 or top ~= e.ignorarY) and apoyo(e.x, e.w, top)) then
                    e.y = top - e.h; e.vy = 0; e.suelo = true
                    break
                end
            end
        end
    end
    if e.y + e.h > SUELO then e.y = SUELO - e.h; e.vy = 0; e.suelo = true end
    return e.suelo and not antes
end
local function moverX(e, dx)
    e.x = e.x + dx
    if e.x < XMIN then e.x = XMIN; return -1 end
    if e.x + e.w > XMAX then e.x = XMAX - e.w; return 1 end
    return 0
end

local function segmentos(r)
    local segs, ini = {}, nil
    for c = 2, COLS do
        local hay = c < COLS and mapa[r][c] > 0
        if hay and not ini then ini = c end
        if not hay and ini then segs[#segs + 1] = {ini, c - 1}; ini = nil end
    end
    return segs
end
-- un segmento es alcanzable si hay otro abajo a 3 cuadros o menos (el salto llega a 5)
local function alcanzable(seg, r)
    if r + 4 >= FILAS then return true end
    for _, s in ipairs(segmentos(r + 4)) do
        if s[1] - 3 <= seg[2] and seg[1] <= s[2] + 3 then return true end
    end
    return false
end

function Nivel.generar(n, esJefe)
    for r = 1, FILAS do
        for c = 1, COLS do mapa[r][c] = 0 end
        mapa[r][1] = 2; mapa[r][COLS] = 2
    end
    for c = 1, COLS do mapa[FILAS][c] = 2 end
    local gen = love.math.newRandomGenerator(n * 7919 + 17)
    for _, r in ipairs(FILAS_PLAT) do
        local p
        if esJefe then p = JEFE_PAT[r]
        else
            -- (antes) p = PATRONES[gen:random(#PATRONES)]
            local lista = (G.zona == 6) and PATRONES6 or PATRONES
            p = lista[gen:random(#lista)]
            if gen:random() < 0.5 then p = p:reverse() end
        end
        if p then for i = 1, 23 do if p:sub(i, i) == "=" then mapa[r][i + 1] = 1 end end end
    end
    -- arreglo: cada pedazo de plataforma tiene que poder alcanzarse desde abajo
    for k = 2, #FILAS_PLAT do
        local r = FILAS_PLAT[k]
        for _, s in ipairs(segmentos(r)) do
            if not alcanzable(s, r) then
                local m = floor((s[1] + s[2]) / 2)
                for c = m - 1, m + 1 do if c > 1 and c < COLS then mapa[r + 4][c] = 1 end end
            end
        end
    end
    NTOPES = 0
    for r = 1, FILAS do
        local hay = false
        for c = 2, COLS - 1 do if mapa[r][c] > 0 then hay = true end end
        if hay then NTOPES = NTOPES + 1; TOPES[NTOPES] = topFila(r) end
    end
    for i = NTOPES + 1, #TOPES do TOPES[i] = nil end
end

function Nivel.construirCanvas()
    local z = G.zona
    lg.setCanvas(ARTE.escenario)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(ARTE.fondos[z], 0, 0)
    -- todos los cuadros en un solo lote (2 llamadas en vez de cientos)
    local qm, qp, qb = Q["muro" .. z].quad, Q["plat" .. z].quad, Q.p1.quad
    lote:clear()
    lote:setColor(0, 0, 0, 0.35)
    for r = 1, FILAS - 1 do
        for c = 2, COLS - 1 do
            if mapa[r][c] == 1 then lote:add(qb, (c - 1) * TS + 1, topFila(r) + 8, 0, 8, 2) end
        end
    end
    lote:setColor(1, 1, 1, 1)
    for r = 1, FILAS do
        for c = 1, COLS do
            if mapa[r][c] > 0 then lote:add((c == 1 or c == COLS) and qm or qp, (c - 1) * TS, topFila(r)) end
        end
    end
    lg.draw(lote)
    if ARTE.TEX then ARTE.TEX.decorar(z) end   -- (texturas) grietas, nieve y carambanos con semilla fija (solo al armar el piso)
    lote:clear()
    lg.setColor(0.03, 0.04, 0.1, 1); lg.rectangle("fill", 0, 0, W, TOP)
    lg.setColor(ZONAS[z].col[1], ZONAS[z].col[2], ZONAS[z].col[3], 0.5); lg.rectangle("fill", 0, TOP - 1, W, 1)
    lg.setCanvas()
    lg.setColor(1, 1, 1, 1)
end

function Nivel.ambiente()
    for i = 1, #AMB do
        local a = AMB[i]
        a.x = rnd() * W; a.y = TOP + rnd() * (H - TOP); a.v = 6 + rnd() * 14; a.f = rnd() * 6
    end
end

-- =====================================================================
-- ENEMIGOS, BOLAS DE NIEVE
-- =====================================================================
local function libre(pool) for i = 1, #pool do if not pool[i].activo then return pool[i] end end return nil end

function Ene.nuevo(tipo, x, y, minion)
    local e = libre(ENE)
    if not e then return nil end
    e.activo = true; e.tipo = tipo; e.T = TIPOS[tipo]; e.x = x; e.y = y; e.w = 10; e.h = 10
    e.vx = 0; e.vy = 0; e.dir = (rnd() < 0.5) and -1 or 1; e.suelo = false
    e.estado = "aparece"; e.aparT = 0.5 + rnd() * 0.5; e.nieve = 0; e.nieveT = 0; e.bolaT = 0
    e.rebotes = 0; e.combo = 0; e.t = rnd() * 3; e.tSalto = 1 + rnd() * 2; e.tEsp = 2 + rnd() * 3
    e.desliza = 0; e.ignorarY = -1; e.ignorarT = 0; e.enojado = false; e.baseY = y; e.fase = rnd() * 6
    e.giro = 0; e.golT = 0; e.rodT = 0; e.minion = minion; e.saltarBorde = nil; e.premioC = 0
    -- campos de los enemigos nuevos
    e.oculto = false; e.ocultoT = 0; e.ry = 1; e.soplaT = 0; e.baja = false; e.esperaT = 0; e.bumT = 0
    return e
end

function Ene.contar()
    local n = 0
    for i = 1, #ENE do
        local e = ENE[i]
        if e.activo and e.estado ~= "golpeado" and not e.minion then n = n + 1 end
    end
    return n
end
function Ene.contarMinions()
    local n = 0
    for i = 1, #ENE do local e = ENE[i]; if e.activo and e.minion and e.estado ~= "golpeado" then n = n + 1 end end
    return n
end

function Ene.convertir(e)
    e.estado = "bola"
    e.x = clamp(e.x - 1, XMIN, XMAX - 12); e.y = e.y + e.h - 12; e.w, e.h = 12, 12
    e.bolaT = DIF().bolaT; e.vx = 0; e.nieve = DIF().nieve
    -- (antes) if e.T.mover == "vuela" then e.vy = 0 end
    if AEREOS[e.T.mover] then e.vy = 0 end
    e.oculto = false; e.soplaT = 0; e.baja = false
    sonar(SFX.bola)
    estallido(e.x + 6, e.y + 6, 8, 1, 1, 1, 50, 0.4)
end
function Ene.liberar(e)
    e.estado = "vivo"; e.x = e.x + 1; e.y = e.y + 2; e.w, e.h = 10, 10
    e.nieve = 0; e.enojado = true; e.vy = -120; e.suelo = false; e.baseY = e.y
    estallido(e.x + 5, e.y + 5, 10, 0.85, 0.93, 1, 70, 0.5)
end
function Ene.nevar(e, cant)
    if e.estado == "bola" then e.bolaT = DIF().bolaT; estallido(e.x + 6, e.y + 6, 3, 1, 1, 1, 30, 0.25); return end
    e.nieve = e.nieve + cant * e.T.armadura
    e.nieveT = 0
    sonar(SFX.nieve)
    if e.nieve >= DIF().nieve - 0.001 then Ene.convertir(e) end
end

-- tumbar a un enemigo (con una bola, el globo o la bomba): suma al combo de "fuente"
function Ene.golpear(f, fuente, dir)
    if f.estado == "bola" or f.estado == "rodando" then f.x = f.x + 1; f.y = f.y + 2; f.w, f.h = 10, 10 end
    f.estado = "golpeado"; f.golT = 0.8; f.vx = dir * 60; f.vy = -180; f.giro = 0
    fuente.combo = fuente.combo + 1
    local c = fuente.combo
    f.premioC = c
    G.knocks = G.knocks + 1
    if c > G.comboMax then G.comboMax = c end
    Juego.puntos(min(12800, 400 * 2 ^ (c - 1)), f.x + 5, f.y - 4)
    if c >= 2 then textoFlotante("COMBO X" .. c, f.x + 5, f.y - 12, C.amarillo) end
    sonar(SFX.golpe, 1 + min(c, 8) * 0.09)
    estallido(f.x + 5, f.y + 5, 8, 1, 0.9, 0.4, 70, 0.4)
end

function Bola.patear(e, dir, combo)
    e.estado = "rodando"; e.vx = dir * 150; e.rebotes = 0; e.rodT = 0; e.combo = combo or 0
    if e.vy > 0 then e.vy = 0 end
    sonar(SFX.patada)
    estallido(e.x + 6, e.y + 10, 6, 1, 1, 1, 40, 0.3)
end
function Bola.romper(e)
    e.activo = false
    sonar(SFX.explota, 1.3)
    estallido(e.x + 6, e.y + 6, 18, 1, 1, 1, 90, 0.6)
    estallido(e.x + 6, e.y + 6, 6, 0.6, 0.85, 1, 60, 0.5)
    G.knocks = G.knocks + 1
    Juego.puntos(500, e.x + 6, e.y - 4)
    Juego.soltarPremios(e.x + 3, e.y + 2, max(1, e.combo))
    G.temblor = 0.15
end

function Bola.actualizar(e, dt)
    e.rodT = e.rodT + dt
    caer(e, dt)
    local choque = moverX(e, e.vx * dt)
    if choque ~= 0 then
        e.vx = -e.vx; e.rebotes = e.rebotes + 1
        sonar(SFX.rebote); G.temblor = 0.08
        estallido((choque > 0) and XMAX or XMIN, e.y + 6, 5, 1, 1, 1, 50, 0.3)
    end
    e.giro = e.giro + e.vx * dt * 0.18
    -- if e.rebotes >= 4 or e.rodT > 8 then Bola.romper(e); return end   (antes)
    if e.rebotes >= Juego.V4.rebotes() or e.rodT > 8 then Bola.romper(e); return end   -- (4.0) TALADRO DOOMSITA
    local dir = (e.vx > 0) and 1 or -1
    for i = 1, #ENE do
        local f = ENE[i]
        if f ~= e and f.activo and solapan(e, f) then
            -- (antes) if f.estado == "vivo" then Ene.golpear(f, e, dir)
            if f.estado == "vivo" and not f.oculto then Ene.golpear(f, e, dir)
            elseif f.estado == "bola" then Bola.patear(f, dir, e.combo); f.x = clamp(f.x + dir * 4, XMIN, XMAX - f.w) end
        end
    end
    if B.activo and not B.muriendo and solapan(e, B) then
        Jefe.danar(3 + e.combo, "bola")
        Bola.romper(e)
    end
end

local function dirHacia(x) return (x > 0) and 1 or -1 end
function Ene.fuego(tipo, x, y, vx, vy, grav, w)
    local f = libre(FUEGOS)
    if not f then return end
    f.activo = true; f.tipo = tipo; f.x = x; f.y = y; f.vx = vx; f.vy = vy; f.grav = grav or 0
    -- (antes) f.w = w or 4; f.h = (tipo == "rayo") and 12 or (w or 4); f.vida = 6
    f.w = w or 4; f.h = (tipo == "rayo") and 12 or ((tipo == "cristal") and 6 or (w or 4)); f.vida = 6
end

function Ene.actualizar(e, dt)
    e.t = e.t + dt
    e.ignorarT = e.ignorarT - dt
    local est = e.estado
    if est == "aparece" then
        if G.fase ~= "intro" then e.aparT = e.aparT - dt end
        if e.aparT <= 0 then e.estado = "vivo"; e.baseY = e.y end
        return
    elseif est == "golpeado" then
        e.vy = e.vy + 420 * dt
        e.y = e.y + e.vy * dt
        if moverX(e, e.vx * dt) ~= 0 then e.vx = -e.vx end
        e.giro = e.giro + dt * 14
        e.golT = e.golT - dt
        if e.golT <= 0 or e.y > SUELO - 4 then
            e.activo = false
            estallido(e.x + 5, e.y + 5, 6, 1, 1, 1, 40, 0.3)
            Juego.soltarPremios(e.x + 1, min(e.y, SUELO - 12), e.premioC)
        end
        return
    elseif est == "bola" then
        caer(e, dt)
        e.bolaT = e.bolaT - dt
        if e.bolaT <= 0 then Ene.liberar(e) end
        return
    elseif est == "rodando" then
        Bola.actualizar(e, dt)
        return
    end
    -- vivo
    local D = DIF()
    e.nieveT = e.nieveT + dt
    if e.nieve > 0 and e.nieveT > 1.4 then e.nieve = max(0, e.nieve - dt) end
    local frio = e.nieve / D.nieve
    local atascado = frio >= 0.5
    -- (antes) local vel = e.T.vel * G.velMult * (e.enojado and 1.3 or 1) * (1 - frio * 0.85)
    local vel = e.T.vel * G.velMult * (e.enojado and 1.3 or 1) * (1 - frio * 0.85) * ((G.lentoT > 0) and 0.5 or 1)
    local T = e.T
    if T.mover == "rebota" then   -- PINCHOGLOBO: rebota en diagonal por toda la pantalla
        if e.nieve > 0 then
            caer(e, dt, 200, 32)
        else
            if moverX(e, e.dir * vel * dt) ~= 0 then e.dir = -e.dir end
            e.y = e.y + e.ry * vel * 0.8 * dt
            if e.y < TOP + 2 then e.y = TOP + 2; e.ry = 1 end
            if e.y + e.h > SUELO then e.y = SUELO - e.h; e.ry = -1 end
        end
    elseif T.mover == "cuelga" then   -- ARANA DE HIELO: baja de su hilo cuando pasas abajo
        if e.nieve > 0 then
            caer(e, dt, 200, 40)
        else
            if not e.baja then
                e.x = clamp(e.x + clamp(P.x - e.x, -1, 1) * vel * 0.4 * dt, XMIN, XMAX - e.w)
                if e.y > TOP + 6 then e.y = max(TOP + 6, e.y - 28 * dt) end
                e.tEsp = e.tEsp - dt
                if e.tEsp <= 0 and abs(P.x - e.x) < 16 and P.y > e.y + 12 and not P.muerto then
                    e.baja = true; e.esperaT = 0.7; e.baseY = clamp(P.y, TOP + 6, SUELO - e.h)
                    sonar(SFX.lanza, 0.7)
                end
            else
                if e.y < e.baseY then e.y = min(e.baseY, e.y + 110 * dt * ((G.lentoT > 0) and 0.5 or 1))
                else
                    e.esperaT = e.esperaT - dt
                    if e.esperaT <= 0 then e.baja = false; e.tEsp = 2.2 + rnd() * 1.5 end
                end
            end
        end
    elseif T.mover == "excava" then   -- TOPO TALADRO: se mete bajo el piso y sale junto a ti
        if e.oculto then
            e.ocultoT = e.ocultoT - dt
            local d = dirHacia(P.x - e.x)
            local pie = e.y + e.h
            local frente = (d > 0) and (e.x + e.w + 1) or (e.x - 1)
            if abs(P.x - e.x) > 2 and (pie >= SUELO or tileEn(frente, pie)) then moverX(e, d * vel * 2.4 * dt) end
            e.dir = d
            if rnd() < 0.25 then particula(e.x + 5, pie - 1, (rnd() - 0.5) * 40, -40, 0.3, 0.62, 0.38, 0.18, 200, 1) end
            if e.ocultoT <= 0 then
                e.oculto = false; e.vy = -150; e.suelo = false
                estallido(e.x + 5, pie, 6, 0.62, 0.38, 0.18, 50, 0.4)
            end
        else
            local pie = e.y + e.h
            if e.suelo and not atascado then
                e.vx = e.dir * vel
                local frente = (e.dir > 0) and (e.x + e.w + 1) or (e.x - 1)
                if pie < SUELO and not tileEn(frente, pie) then e.dir = -e.dir; e.vx = -e.vx end
                e.tEsp = e.tEsp - dt
                if e.tEsp <= 0 and e.nieve <= 0 then
                    e.oculto = true; e.ocultoT = 1.3; e.tEsp = 3 + rnd() * 2; e.vx = 0
                    sonar(SFX.nieve, 0.5)
                end
            elseif atascado then e.vx = 0 end
        end
        caer(e, dt)
        if not e.oculto and moverX(e, e.vx * dt) ~= 0 then e.dir = -e.dir end
    elseif T.mover == "vuela" then
        if e.nieve > 0 then
            caer(e, dt, 200, 32)
            e.baseY = e.y
        else
            if moverX(e, e.dir * vel * dt) ~= 0 then e.dir = -e.dir end
            local objetivo = P.y - 6
            e.baseY = clamp(e.baseY + ((objetivo > e.baseY) and 9 or -9) * dt, TOP + 8, SUELO - 22)
            e.y = clamp(e.baseY + sin(e.t * 2.6 + e.fase) * 10, TOP + 2, SUELO - e.h)
            if T.dispara then
                e.tEsp = e.tEsp - dt * D.fuego
                if e.tEsp <= 0 then
                    e.tEsp = 3.2 + rnd() * 1.5
                    local dx, dy = P.x - e.x, P.y - e.y
                    local d = max(1, sqrt(dx * dx + dy * dy))
                    Ene.fuego("chispaT", e.x + 3, e.y + 6, dx / d * 52, dy / d * 52, 0, 4)
                    sonar(SFX.lanza, 1.4)
                end
            end
        end
    elseif T.mover == "salta" then
        if e.suelo then
            e.vx = 0
            if not atascado then
                e.tSalto = e.tSalto - dt * (1 - frio)
                if e.tSalto <= 0 then
                    e.tSalto = 0.55 + rnd() * 0.5
                    if rnd() < 0.25 then e.dir = -e.dir end
                    local arriba = tileEn(e.x + 5, e.y + e.h - 32) and (rnd() < 0.35 or P.y < e.y - 8)
                    e.vy = arriba and SALTO or -130
                    e.vx = e.dir * vel * 2.2
                    e.suelo = false
                end
            end
        end
        if caer(e, dt) then e.vx = 0 end
        if moverX(e, e.vx * dt) ~= 0 then e.dir = -e.dir; e.vx = -e.vx end
    else
        if e.suelo and not atascado then
            local v = vel
            if T.desliza then
                e.tEsp = e.tEsp - dt
                if e.tEsp <= 0 then e.tEsp = 3 + rnd() * 3; e.desliza = 0.7 end
                if e.desliza > 0 then e.desliza = e.desliza - dt; v = v * 2.4 end
            end
            e.vx = e.dir * v
            local pie = e.y + e.h
            local frente = (e.dir > 0) and (e.x + e.w + 1) or (e.x - 1)
            if pie < SUELO and not tileEn(frente, pie) then
                if e.saltarBorde == nil then e.saltarBorde = rnd() < 0.4 end
                if not e.saltarBorde then e.dir = -e.dir; e.vx = -e.vx; e.saltarBorde = nil end
            end
            e.tSalto = e.tSalto - dt
            if e.tSalto <= 0 then
                e.tSalto = 1.4 + rnd() * 2.2
                local hayArriba = tileEn(e.x + 5, pie - 32)
                if hayArriba and (rnd() < 0.5 or P.y + P.h < pie - 8) then
                    e.vy = SALTO * 0.98; e.suelo = false
                elseif pie < SUELO and rnd() < 0.25 then
                    e.ignorarY = pie; e.ignorarT = 0.25; e.suelo = false
                end
            end
            if T.lanza and D.fuego > 0 then
                e.tEsp = e.tEsp - dt * D.fuego
                local mismo = abs((P.y + P.h) - pie) < 8 and abs(P.x - e.x) < 110
                if e.tEsp <= 0 and mismo and not P.muerto then
                    e.tEsp = 3 + rnd() * 2
                    e.dir = dirHacia(P.x - e.x)
                    Ene.fuego("fuego", e.x + 3, e.y + 2, e.dir * 75, 0, 0, 4)
                    sonar(SFX.lanza)
                end
            end
            if T.sopla then   -- SOPLON: se para y sopla viento que te empuja
                local mismo = abs((P.y + P.h) - pie) < 10 and abs(P.x - e.x) < 90
                if e.soplaT > 0 then
                    e.soplaT = e.soplaT - dt; e.vx = 0
                    if mismo and dirHacia(P.x - e.x) == e.dir and P.globoT <= 0 and not P.muerto then moverX(P, e.dir * 50 * dt) end
                    if rnd() < 0.35 then particula(e.x + ((e.dir > 0) and 10 or 0), e.y + 3 + rnd() * 5, e.dir * 100, 0, 0.4, 0.85, 0.95, 1, 0, 1) end
                else
                    e.tEsp = e.tEsp - dt
                    if e.tEsp <= 0 and mismo and not P.muerto then
                        e.tEsp = 3.5 + rnd() * 2; e.soplaT = 1.6; e.dir = dirHacia(P.x - e.x); e.vx = 0
                        sonar(SFX.nieve, 0.4)
                    end
                end
            end
        elseif atascado then
            e.vx = 0
        end
        if caer(e, dt) then e.saltarBorde = nil end
        if moverX(e, e.vx * dt) ~= 0 then e.dir = -e.dir end
    end
    -- tocar a NEVABOT
    -- (antes) if not P.muerto and e.nieve < D.nieve * 0.5 and solapan(e, P) then
    if not P.muerto and not e.oculto and e.nieve < D.nieve * 0.5 and solapan(e, P) then
        if P.globoT > 0 then
            Ene.golpear(e, P, dirHacia(e.x - P.x))
        elseif P.inv <= 0 and P.escudoT <= 0 then
            Jugador.herir()
        end
    end
end

-- =====================================================================
-- JUGADOR
-- =====================================================================
local function velJugador() return 60 + save.botas * 7 + (P.velPot and 22 or 0) end

function Jugador.reiniciar()
    P.x = 96; P.y = SUELO - P.h; P.vx = 0; P.vy = 0; P.dir = 1; P.suelo = true; P.ignorarT = 0
    P.muerto = false; P.muertoT = 0; P.tDisp = 0; P.globoT = 0; P.escudoT = 0; P.bufSalto = 0; P.coyote = 0
    P.patada = 0; P.combo = 0; P.giro = 0
end
function Jugador.perderPociones() P.velPot = false; P.largoPot = false; P.fuertePot = false end

function Jugador.herir()
    if P.muerto or P.inv > 0 or P.escudoT > 0 or P.globoT > 0 then return end
    P.muerto = true; P.muertoT = 1.4; P.vy = -170; P.giro = 0
    G.danado = true
    Jugador.perderPociones()
    sonar(SFX.dano)
    G.temblor = 0.3
    estallido(P.x + 4, P.y + 5, 14, 0.5, 0.9, 1, 80, 0.6)
end

function Jugador.saltar()
    if P.muerto then return end
    if P.globoT > 0 then return end
    local pie = P.y + P.h
    if G.entrada.abajo and P.suelo and pie < SUELO - 0.5 then
        P.ignorarY = pie; P.ignorarT = 0.22; P.suelo = false; P.vy = 30
        return
    end
    P.bufSalto = 0.12
end

function Jugador.bolaCerca()
    for i = 1, #ENE do
        local b = ENE[i]
        if b.activo and b.estado == "bola" and P.y + P.h > b.y + 2 and P.y < b.y + b.h then
            local gap
            if P.dir > 0 then gap = b.x - (P.x + P.w) else gap = P.x - (b.x + b.w) end
            if gap >= -8 and gap <= 5 then return b end
        end
    end
    return nil
end

-- (antes) el disparo de siempre; ahora cada ARMA dispara distinto (ver abajo)
--[==[
function Jugador.disparar()
    if P.muerto or P.globoT > 0 then return end
    local b = Jugador.bolaCerca()
    if b then
        Bola.patear(b, P.dir, 0)
        P.patada = 0.2; P.tDisp = 0.22
        return
    end
    if P.tDisp > 0 then return end
    local t = libre(TIROS)
    if not t then return end
    t.activo = true
    t.grande = P.fuertePot
    t.w = t.grande and 6 or 4; t.h = t.w
    t.x = (P.dir > 0) and (P.x + P.w) or (P.x - t.w)
    t.y = P.y + 3
    t.vx = P.dir * 175; t.vy = -12
    t.vida = 0.24 + save.alcance * 0.06 + (P.largoPot and 0.14 or 0)
    t.poder = 1 + save.poder * 0.34 + (P.fuertePot and 1 or 0)
    P.tDisp = 0.2; P.patada = 0.1
    sonar(SFX.disparo)
end
]==]

function Jugador.tieneArma(i)
    local a = ARMAS[i]
    return a ~= nil and (not a.id or (save[a.id] or 0) >= 1)
end
function Jugador.cambiarArma(d)
    local n = #ARMAS
    local k = save.arma
    for _ = 1, n do
        k = (k - 1 + d) % n + 1
        if Jugador.tieneArma(k) then break end
    end
    if k == save.arma then avisar("COMPRA ARMAS NUEVAS EN EL TALLER", C.gris, 1.4); sonar(SFX.no); return end
    save.arma = k
    sonar(SFX.menu)
    textoFlotante(ARMAS[k].nombre, P.x + 4, P.y - 10, C.cian)
end

function Jugador.tiro(modo, vx, vy, vida, poder, w)
    local t = libre(TIROS)
    if not t then return nil end
    t.activo = true; t.modo = modo; t.grande = (w >= 6); t.w = w; t.h = w
    t.x = (P.dir > 0) and (P.x + P.w) or (P.x - w)
    t.y = P.y + 3
    t.vx = vx; t.vy = vy; t.vida = vida; t.poder = poder; t.giro = 0; t.dir0 = P.dir; t.vuelve = false
    return t
end

function Jugador.disparar()
    if P.muerto or P.globoT > 0 then return end
    local b = Jugador.bolaCerca()
    if b then
        Bola.patear(b, P.dir, 0)
        P.patada = 0.2; P.tDisp = 0.22
        return
    end
    if P.tDisp > 0 then return end
    if not Jugador.tieneArma(save.arma) then save.arma = 1 end
    local arma = save.arma
    local vida = 0.24 + save.alcance * 0.06 + (P.largoPot and 0.14 or 0)
    local poder = 1 + save.poder * 0.34 + (P.fuertePot and 1 or 0)
    local w = P.fuertePot and 6 or 4
    local d = P.dir
    if arma == 1 then
        if not Jugador.tiro("normal", d * 175, -12, vida, poder, w) then return end
    elseif arma == 2 then   -- TRIPLE: 3 tiros en abanico
        Jugador.tiro("normal", d * 170, -70, vida, poder * 0.7, w)
        Jugador.tiro("normal", d * 175, -12, vida, poder * 0.7, w)
        Jugador.tiro("normal", d * 170, 40, vida, poder * 0.7, w)
    elseif arma == 3 then   -- GRANIZO: tiro en curva que explota al caer
        if not Jugador.tiro("granizo", d * (95 + save.alcance * 12), -170, 1.6, poder * 1.3, 6) then return end
    elseif arma == 4 then   -- VENTISCA: copitos rapidos
        if not Jugador.tiro("copo", d * 240, -6 + (rnd() - 0.5) * 30, vida * 0.85, poder * 0.42, 3) then return end
    else   -- BUMERAN: solo uno a la vez
        for i = 1, #TIROS do if TIROS[i].activo and TIROS[i].modo == "bumeran" then return end end
        if not Jugador.tiro("bumeran", d * 190, 0, 2.2, poder * 0.8, 5) then return end
    end
    P.tDisp = ARMAS[arma].cad; P.patada = 0.1
    sonar(SFX.disparo, (arma == 4) and 1.4 or ((arma == 3) and 0.7 or 1))
end

function Jugador.actualizar(dt)
    local e = G.entrada
    if P.muerto then
        P.muertoT = P.muertoT - dt
        P.vy = P.vy + 320 * dt; P.y = P.y + P.vy * dt; P.giro = P.giro + dt * 9
        if P.muertoT <= 0 then Juego.trasMorir() end
        return
    end
    P.inv = max(0, P.inv - dt); P.escudoT = max(0, P.escudoT - dt); P.tDisp = max(0, P.tDisp - dt)
    P.ignorarT = P.ignorarT - dt; P.patada = max(0, P.patada - dt)
    if e.bDown and P.tDisp <= 0 then Jugador.disparar() end
    if P.globoT > 0 then
        P.globoT = P.globoT - dt
        local dx = (e.der and 1 or 0) - (e.izq and 1 or 0)
        local dy = (e.abajo and 1 or 0) - ((e.arriba or e.aDown) and 1 or 0)
        if dx ~= 0 then P.dir = dx end
        moverX(P, dx * 58 * dt)
        P.y = clamp(P.y + (dy * 58 - 10) * dt, TOP + 4, SUELO - P.h)
        P.vy = 0; P.suelo = false; P.anim = P.anim + dt
        if P.globoT <= 0 then P.inv = 1 end
        return
    end
    local dx = (e.der and 1 or 0) - (e.izq and 1 or 0)
    P.vx = dx * velJugador()
    if dx ~= 0 then P.dir = dx; P.anim = P.anim + dt else P.anim = 0 end
    if P.bufSalto > 0 then
        P.bufSalto = P.bufSalto - dt
        if P.suelo or P.coyote > 0 then
            P.vy = SALTO; P.suelo = false; P.coyote = 0; P.bufSalto = 0; P.vioA = false
            sonar(SFX.salto)
        end
    end
    if P.vy < 0 then
        if e.aDown then P.vioA = true elseif P.vioA and P.vy < -100 then P.vy = -100 end
    end
    -- empujar bolas de nieve al caminar contra ellas
    local mov = P.vx * dt
    moverX(P, mov)
    if mov ~= 0 then
        for i = 1, #ENE do
            local b = ENE[i]
            if b.activo and b.estado == "bola" and P.y + P.h > b.y + 3 and P.y < b.y + b.h - 2 and solapan(P, b) then
                if mov > 0 and P.x < b.x then
                    moverX(b, mov * 0.7); P.x = b.x - P.w
                elseif mov < 0 and P.x > b.x then
                    moverX(b, mov * 0.7); P.x = b.x + b.w
                end
            end
        end
    end
    local estaba = P.suelo
    caer(P, dt)
    if estaba and not P.suelo and P.vy >= 0 then P.coyote = 0.08 else P.coyote = max(0, P.coyote - dt) end
end

-- (antes) los tiros de siempre; ahora tambien GRANIZO y BUMERAN
--[==[
function Jugador.actualizarTiros(dt)
    for i = 1, #TIROS do
        local t = TIROS[i]
        if t.activo then
            t.vida = t.vida - dt
            t.x = t.x + t.vx * dt
            if t.vida < 0.08 then t.vy = t.vy + 500 * dt end
            t.y = t.y + t.vy * dt
            local fin = t.vida <= -0.15 or t.x < XMIN or t.x + t.w > XMAX or t.y > SUELO
            if not fin then
                for k = 1, #ENE do
                    local e = ENE[k]
                    if e.activo and (e.estado == "vivo" or e.estado == "bola") and solapan(t, e) then
                        Ene.nevar(e, t.poder); fin = true; break
                    end
                end
            end
            if not fin then
                for k = 1, #FUEGOS do
                    local f = FUEGOS[k]
                    if f.activo and (f.tipo == "fuego" or f.tipo == "chispaT") and solapan(t, f) then
                        f.activo = false; fin = true
                        estallido(f.x + 2, f.y + 2, 5, 0.7, 0.7, 0.8, 30, 0.3)
                        break
                    end
                end
            end
            if not fin and B.activo and not B.muriendo and solapan(t, B) then
                Jefe.danar(0.35 * t.poder, "tiro"); fin = true
            end
            if fin then
                t.activo = false
                estallido(t.x + t.w / 2, t.y + t.h / 2, 4, 1, 1, 1, 35, 0.25)
            end
        end
    end
end
]==]

-- GRANIZO: al caer neva a todos los que esten cerca
function Jugador.explotaGranizo(t)
    local cx, cy = t.x + 3, t.y + 3
    for k = 1, #ENE do
        local e = ENE[k]
        if e.activo and not e.oculto and (e.estado == "vivo" or e.estado == "bola") then
            local dx, dy = e.x + e.w / 2 - cx, e.y + e.h / 2 - cy
            if dx * dx + dy * dy < 22 * 22 then Ene.nevar(e, t.poder) end
        end
    end
    if B.activo and not B.muriendo then
        local dx, dy = B.x + B.w / 2 - cx, B.y + B.h / 2 - cy
        if abs(dx) < B.w / 2 + 14 and abs(dy) < B.h / 2 + 14 then Jefe.danar(0.35 * t.poder, "tiro") end
    end
    estallido(cx, cy, 12, 0.75, 0.92, 1, 70, 0.45)
    sonar(SFX.nieve, 0.6)
end

function Jugador.actualizarTiros(dt)
    for i = 1, #TIROS do
        local t = TIROS[i]
        if t.activo then
            local modo = t.modo
            t.vida = t.vida - dt
            local fin = false
            if modo == "granizo" then
                local pie0 = t.y + t.h
                t.vy = t.vy + 420 * dt
                t.y = t.y + t.vy * dt
                if moverX(t, t.vx * dt) ~= 0 then t.vx = -t.vx end
                local pie = t.y + t.h
                if t.vy > 0 then
                    for k = 1, NTOPES do
                        local top = TOPES[k]
                        if top >= pie0 - 0.5 and top <= pie and (top == SUELO or apoyo(t.x, t.w, top)) then fin = true; break end
                    end
                end
                if t.vida <= 0 or pie >= SUELO then fin = true end
            elseif modo == "bumeran" then
                if not t.vuelve then
                    t.vx = t.vx - t.dir0 * 330 * dt
                    if t.vx * t.dir0 <= 0 then t.vuelve = true end
                else   -- regresa hacia NEVABOT
                    t.vx = dirHacia(P.x + 2 - t.x) * 175
                    t.y = t.y + ((P.y + 3) - t.y) * min(1, dt * 5)
                end
                if moverX(t, t.vx * dt) ~= 0 then t.vuelve = true end
                t.giro = t.giro + dt * 18
                if t.vida <= 0 or P.muerto or (t.vuelve and solapan(t, P)) then fin = true end
            else
                t.x = t.x + t.vx * dt
                if t.vida < 0.08 then t.vy = t.vy + 500 * dt end
                t.y = t.y + t.vy * dt
                fin = t.vida <= -0.15 or t.x < XMIN or t.x + t.w > XMAX or t.y > SUELO or t.y < TOP
            end
            if not fin then
                for k = 1, #ENE do
                    local e = ENE[k]
                    if e.activo and not e.oculto and (e.estado == "vivo" or e.estado == "bola") and solapan(t, e) then
                        -- if modo == "bumeran" then   (antes)
                        if modo == "bumeran" or t.perfora then   -- (4.0) CANON DOOMSITA: atraviesa
                            if e.bumT < tiempo then e.bumT = tiempo + 0.35; Ene.nevar(e, t.poder) end
                        else
                            if modo ~= "granizo" then Ene.nevar(e, t.poder) end
                            fin = true; break
                        end
                    end
                end
            end
            if not fin then
                for k = 1, #FUEGOS do
                    local f = FUEGOS[k]
                    if f.activo and (f.tipo == "fuego" or f.tipo == "chispaT") and solapan(t, f) then
                        f.activo = false
                        if modo ~= "bumeran" then fin = true end
                        estallido(f.x + 2, f.y + 2, 5, 0.7, 0.7, 0.8, 30, 0.3)
                        break
                    end
                end
            end
            if not fin and B.activo and not B.muriendo and solapan(t, B) then
                if modo == "bumeran" then
                    if (B.bumT or 0) < tiempo then B.bumT = tiempo + 0.35; Jefe.danar(0.35 * t.poder, "tiro") end
                elseif modo ~= "granizo" then
                    Jefe.danar(0.35 * t.poder, "tiro"); fin = true
                else fin = true end
            end
            if fin then
                t.activo = false
                if modo == "granizo" then Jugador.explotaGranizo(t)
                else estallido(t.x + t.w / 2, t.y + t.h / 2, 4, 1, 1, 1, 35, 0.25) end
            end
        end
    end
end

-- =====================================================================
-- PREMIOS
-- =====================================================================
function Juego.premio(tipo, x, y, extra)
    local p = libre(PREM)
    if not p then return end
    p.activo = true; p.tipo = tipo; p.extra = extra
    p.x = clamp(x, XMIN + 1, XMAX - 8); p.y = clamp(y, TOP + 2, SUELO - 8)
    p.vx = (rnd() - 0.5) * 60; p.vy = -90 - rnd() * 50; p.suelo = false; p.t = 0
    p.vida = (tipo == "moneda" or tipo == "fruta") and 9 or 12
    p.ignorarT = 0; p.ignorarY = -1
end

function Juego.soltarPremios(x, y, c)
    if c <= 0 then c = 1 end
    local fr = (c == 1) and ((rnd() < 0.5) and 1 or 2) or min(5, c + 1)
    Juego.premio("fruta", x, y, fr)
    local mon = (c == 1) and ((rnd() < 0.6) and 1 or 0) or min(4, c - 1)
    for i = 1, mon do Juego.premio("moneda", x + i * 2, y) end
    -- (antes) if rnd() < ((c >= 2) and 0.3 or 0.12) then Juego.premio("pocion", x, y, rnd(1, 5)) end
    if rnd() < ((c >= 2) and 0.3 or 0.12) then Juego.premio("pocion", x, y, rnd(1, #POCIONES)) end
    if c >= 3 or (c >= 2 and rnd() < 0.5) then
        for i = 1, 4 do
            if not G.letras[i] then
                local ya = false
                for k = 1, #PREM do local q = PREM[k]; if q.activo and q.tipo == "letra" and q.extra == i then ya = true end end
                if not ya then Juego.premio("letra", x, y, i); break end
            end
        end
    end
end

function Juego.recoger(p)
    p.activo = false
    if p.tipo == "fruta" then
        local f = FRUTAS[p.extra]
        Juego.puntos(f.pts, p.x + 3, p.y - 6)
        sonar(SFX.premio)
    elseif p.tipo == "moneda" then
        save.monedas = min(999999, save.monedas + 1)
        G.monedasRun = G.monedasRun + 1
        G.puntos = G.puntos + 50
        sonar(SFX.moneda)
    elseif p.tipo == "pocion" then
        local k = p.extra
        if k == 1 then P.velPot = true
        elseif k == 2 then P.largoPot = true
        elseif k == 3 then P.fuertePot = true
        elseif k == 4 then P.globoT = 6; P.combo = 0
        -- (antes) else P.escudoT = 10 end
        elseif k == 5 then P.escudoT = 10
        -- (antes) else G.lentoT = 8 end
        elseif k == 6 then G.lentoT = 8
        else G.dobleT = 10 end   -- (2.0) MONEDAS X2
        textoFlotante(POCIONES[k].nombre, P.x + 4, P.y - 10, POCIONES[k].c)
        sonar(SFX.pocion)
    elseif p.tipo == "letra" then
        G.letras[p.extra] = true
        sonar(SFX.letra)
        local todas = G.letras[1] and G.letras[2] and G.letras[3] and G.letras[4]
        if todas then
            G.vidas = min(9, G.vidas + 1)
            if Juego.LGX then Juego.LGX.evento("frio") end   -- (logros) juntaste F R I O
            G.letras[1], G.letras[2], G.letras[3], G.letras[4] = false, false, false, false
            textoFlotante("F R I O: VIDA EXTRA!", P.x + 4, P.y - 12, C.verde)
            sonar(SFX.vida)
        else
            textoFlotante("LETRA " .. LETRAS[p.extra], P.x + 4, P.y - 10, C.cian)
        end
    end
    estallido(p.x + 3, p.y + 3, 5, 1, 1, 0.6, 40, 0.3)
end

local IMAN_R = {0, 26, 48}
function Juego.actualizarPremios(dt)
    local imanR = IMAN_R[save.iman + 1]
    local atraer = G.fase == "limpio" and G.faseT > 0.6
    for i = 1, #PREM do
        local p = PREM[i]
        if p.activo then
            p.t = p.t + dt
            local cx, cy = P.x + 4 - (p.x + 3), P.y + 5 - (p.y + 3)
            local d = sqrt(cx * cx + cy * cy)
            if not P.muerto and (atraer or (p.tipo == "moneda" and d < imanR)) then
                local v = atraer and 170 or 90
                p.x = p.x + cx / max(d, 1) * v * dt; p.y = p.y + cy / max(d, 1) * v * dt
            else
                caer(p, dt, 380)
                if p.suelo then p.vx = p.vx * (1 - min(1, dt * 8)) end
                moverX(p, p.vx * dt)
            end
            if p.t > p.vida then p.activo = false
            elseif not P.muerto and solapan(p, P) then Juego.recoger(p) end
        end
    end
end

-- =====================================================================
-- JEFES
-- =====================================================================
local JEFE_CAJA = {
    {w = 24, h = 28, sx = -3, sy = -3, spr = "jefe1"},
    {w = 24, h = 24, sx = -3, sy = -4, spr = "jefe2"},
    {w = 24, h = 26, sx = -4, sy = -4, spr = "jefe3"},
    {w = 28, h = 18, sx = -3, sy = -4, spr = "jefe4"},
    {w = 28, h = 14, sx = -3, sy = -4, spr = "jefe5"},
    {w = 28, h = 18, sx = -3, sy = -4, spr = "jefe6"},
}
local PLATILLO_PUNTOS = {{24, 40}, {148, 40}, {30, 112}, {142, 112}, {86, 172}}

function Jefe.iniciar(id, extraHP)
    local J, K = JEFES[id], JEFE_CAJA[id]
    B.activo = true; B.id = id; B.w = K.w; B.h = K.h
    B.hpMax = floor((J.hp + (extraHP or 0)) * DIF().jefeHP + 0.5); B.hp = B.hpMax
    B.t = 0; B.tAtq = 3; B.tMin = 4; B.flash = 0; B.dir = -1; B.fase = "normal"; B.faseT = 0
    B.vx = 0; B.vy = 0; B.suelo = false; B.muriendo = false; B.muerteT = 0; B.alfa = 1
    B.ignorarT = 0; B.ignorarY = -1; B.marcaT = 0; B.marcaX = 0; B.golpeT = 0; B.punto = 2
    B.x = 140; B.y = 60
    if id == 1 or id == 3 then B.x = 150; B.y = SUELO - B.h
    elseif id == 4 then B.x = 90; B.y = 26
    -- (antes) elseif id == 5 then B.x = 148; B.y = 40 end
    elseif id == 5 then B.x = 148; B.y = 40
    elseif id == 6 then B.x = 86; B.y = TOP + 14; B.fase = "techo"; B.bumT = 0 end
end

function Jefe.danar(d, fuente)
    if not B.activo or B.muriendo then return end
    if fuente == "tiro" and B.golpeT > 0 then d = d * 0.5 end
    B.hp = B.hp - d
    if fuente == "tiro" then
        estallido(B.x + B.w / 2 + rnd(-6, 6), B.y + B.h / 2 + rnd(-6, 6), 3, 1, 1, 1, 40, 0.25)
    else
        B.flash = 0.25
        sonar(SFX.jefeGolpe); G.temblor = 0.25
        textoFlotante("-" .. floor(d + 0.5), B.x + B.w / 2, B.y - 6, C.rojo)
        B.golpeT = 0.4
    end
    if B.hp <= 0 then
        B.hp = 0; B.muriendo = true; B.muerteT = 2.2
        sonar(SFX.explota)
        save.jefes[B.id] = true
        if B.id == 2 and not save.sinFin then
            save.sinFin = true
            avisar("MODO SIN FIN DESBLOQUEADO!", C.verde, 3)
        end
        for i = 1, #ENE do
            local e = ENE[i]
            if e.activo and e.estado ~= "golpeado" then Ene.golpear(e, P, dirHacia(e.x - 100)) end
        end
        for i = 1, #FUEGOS do FUEGOS[i].activo = false end
        Juego.puntos(20000 * min(5, B.id), B.x + B.w / 2, B.y)
    end
end

function Jefe.minion(tipo)
    if Ene.contarMinions() >= JEFES[B.id].maxMin + ((save.dif == 1) and -1 or 0) then return end
    local x = clamp(B.x + B.w / 2 - 5, XMIN, XMAX - 10)
    local e = Ene.nuevo(tipo, x, clamp(B.y, TOP + 2, SUELO - 20), true)
    if e then e.aparT = 0.4; e.vy = -100 end
end

function Jefe.actualizar(dt)
    if not B.activo then return end
    B.t = B.t + dt
    B.flash = max(0, B.flash - dt); B.golpeT = max(0, B.golpeT - dt)
    if B.muriendo then
        B.muerteT = B.muerteT - dt
        if rnd() < 0.5 then
            estallido(B.x + rnd() * B.w, B.y + rnd() * B.h, 4, 1, 0.7 + rnd() * 0.3, 0.3, 80, 0.5)
        end
        G.temblor = 0.1
        if B.muerteT <= 0 then
            B.activo = false
            estallido(B.x + B.w / 2, B.y + B.h / 2, 40, 1, 1, 1, 130, 0.8)
            G.lluvia = 14
        end
        return
    end
    if G.fase ~= "jugar" then return end
    local jv = DIF().jefeVel
    local id = B.id
    local cx = B.x + B.w / 2
    B.tAtq = B.tAtq - dt * jv
    B.tMin = B.tMin - dt
    if id == 1 then
        if B.suelo then
            B.dir = dirHacia(P.x - B.x)
            B.vx = B.dir * 14 * jv
        end
        if caer(B, dt) then G.temblor = 0.2; sonar(SFX.patada, 0.6) end
        moverX(B, B.vx * dt)
        if B.tAtq <= 0 then
            B.tAtq = 3.4
            if rnd() < 0.45 and B.suelo then
                B.vy = -210; B.vx = B.dir * 40; B.suelo = false
            else
                for k = 1, 3 do Ene.fuego("bellota", cx - 3, B.y + 4, B.dir * (25 + k * 22), -170 - k * 12, 300, 5) end
                sonar(SFX.lanza)
            end
        end
        if B.tMin <= 0 then B.tMin = 7; Jefe.minion("slime") end
    elseif id == 2 then
        B.faseT = B.faseT + dt
        local tx, ty
        if B.fase == "normal" then
            tx = 88 + sin(B.t * 0.7) * 64; ty = 36 + sin(B.t * 1.4) * 10
            if B.faseT > 6 then B.fase = "baja"; B.faseT = 0 end
        else
            tx = 88 + sin(B.t * 0.7) * 64; ty = (B.faseT < 2.6) and (SUELO - B.h - 2) or 36
            if B.faseT > 3.6 then B.fase = "normal"; B.faseT = 0 end
        end
        B.x = B.x + (tx - B.w / 2 - B.x) * min(1, dt * 2.5)
        B.y = B.y + (ty - B.y) * min(1, dt * 1.8)
        if B.tAtq <= 0 then
            B.tAtq = 3
            for k = -1, 1, 2 do
                local dx, dy = P.x - cx + k * 14, P.y - (B.y + B.h)
                local d = max(1, sqrt(dx * dx + dy * dy))
                Ene.fuego("morada", cx - 2, B.y + B.h - 4, dx / d * 55, dy / d * 55, 0, 5)
            end
            sonar(SFX.lanza, 0.8)
        end
        if B.tMin <= 0 then B.tMin = 8; Jefe.minion("caballero") end
    elseif id == 3 then
        if B.fase == "normal" then
            B.vx = B.dir * 18 * jv
            if moverX(B, B.vx * dt) ~= 0 then B.dir = -B.dir end
            if B.tAtq <= 0 then B.fase = "carga"; B.faseT = 0 end
        else
            B.faseT = B.faseT + dt
            if B.faseT > 0.7 then
                B.fase = "normal"; B.tAtq = 4.5
                for k = -2, 2 do Ene.fuego("fuego", cx - 3, B.y + 2, k * 34, -200, 260, 5) end
                sonar(SFX.explota, 1.5); G.temblor = 0.15
            end
        end
        caer(B, dt)
        if B.tMin <= 0 then B.tMin = 7; Jefe.minion("diablo") end
    elseif id == 4 then
        B.faseT = B.faseT + dt
        local ty = 26
        if B.fase == "baja" then ty = 104; if B.faseT > 3.2 then B.fase = "normal"; B.faseT = 0 end
        elseif B.faseT > 7 then B.fase = "baja"; B.faseT = 0 end
        B.y = B.y + (ty - B.y) * min(1, dt * 1.5)
        if moverX(B, B.dir * 30 * jv * dt) ~= 0 then B.dir = -B.dir end
        if B.marcaT > 0 then
            B.marcaT = B.marcaT - dt
            if B.marcaT <= 0 then
                Ene.fuego("rayo", B.marcaX - 2, B.y + B.h, 0, 240, 0, 5)
                sonar(SFX.rayo)
            end
        elseif B.tAtq <= 0 then
            B.tAtq = 2.6; B.marcaT = 0.7; B.marcaX = cx
            sonar(SFX.alerta)
        end
        if B.tMin <= 0 then B.tMin = 8; Jefe.minion("murcielago") end
    elseif id == 6 then   -- CRISTALON: camina por el techo, tira cristales y baja de su hilo
        B.faseT = B.faseT + dt
        local suelo = SUELO - B.h
        if B.fase == "techo" then
            B.y = max(TOP + 14, B.y - 60 * dt)   -- abajo de la barra de vida
            local d = clamp((P.x + 4) - cx, -1, 1)
            moverX(B, d * 26 * jv * dt)
            if B.tAtq <= 0 then
                B.tAtq = 2.6
                for k = -1, 1 do Ene.fuego("cristal", cx - 2 + k * 8, B.y + B.h, k * 30, 30, 220, 4) end
                sonar(SFX.lanza, 1.2)
            end
            if B.faseT > 7 then B.fase = "baja"; B.faseT = 0; sonar(SFX.alerta) end
        elseif B.fase == "baja" then
            B.y = min(suelo, B.y + 150 * dt)
            if B.y >= suelo then
                B.fase = "piso"; B.faseT = 0; G.temblor = 0.25; sonar(SFX.patada, 0.5)
                for k = -2, 2 do if k ~= 0 then Ene.fuego("cristal", cx - 2, B.y + 4, k * 40, -180, 300, 4) end end
            end
        else   -- en el piso: aqui le pegan las bolas de nieve
            moverX(B, dirHacia(P.x - B.x) * 12 * jv * dt)
            if B.faseT > 3 then B.fase = "techo"; B.faseT = 0; B.tAtq = 1.5 end
        end
        if B.tMin <= 0 then B.tMin = 8; Jefe.minion("arana") end
    else
        B.faseT = B.faseT + dt
        if B.fase == "normal" then
            B.alfa = min(1, B.alfa + dt * 2.5)
            if B.faseT > 4.5 then B.fase = "sale"; B.faseT = 0 end
        else
            B.alfa = max(0.1, 1 - B.faseT * 2.5)
            if B.faseT > 0.4 then
                local nuevo = rnd(1, #PLATILLO_PUNTOS)
                if nuevo == B.punto then nuevo = nuevo % #PLATILLO_PUNTOS + 1 end
                B.punto = nuevo
                B.x = PLATILLO_PUNTOS[nuevo][1]; B.y = PLATILLO_PUNTOS[nuevo][2]
                B.fase = "normal"; B.faseT = 0
                estallido(B.x + B.w / 2, B.y + B.h / 2, 12, 0.6, 1, 0.6, 60, 0.4)
            end
        end
        B.y = B.y + sin(B.t * 3) * 6 * dt
        if B.tAtq <= 0 and B.fase == "normal" then
            B.tAtq = 2.3
            local dx, dy = P.x - cx, P.y - (B.y + B.h / 2)
            local base = math.atan2(dy, dx)
            for k = -1, 1 do
                Ene.fuego("anillo", cx - 3, B.y + B.h / 2, cos(base + k * 0.35) * 58, sin(base + k * 0.35) * 58, 0, 5)
            end
            sonar(SFX.lanza, 1.6)
        end
        if B.tMin <= 0 then B.tMin = 8; Jefe.minion((rnd() < 0.5) and "chispa" or "pingu") end
    end
    -- tocar al jefe
    if not P.muerto and solapan(P, B) then
        if P.globoT > 0 then
            if B.golpeT <= 0 then Jefe.danar(1, "globo") end
        else Jugador.herir() end
    end
end

function Juego.actualizarFuegos(dt)
    for i = 1, #FUEGOS do
        local f = FUEGOS[i]
        if f.activo then
            f.vida = f.vida - dt
            f.vy = f.vy + f.grav * dt
            f.x = f.x + f.vx * dt; f.y = f.y + f.vy * dt
            if f.vida <= 0 or f.x < XMIN - 6 or f.x > XMAX + 6 or f.y > SUELO or f.y < TOP - 10 then
                f.activo = false
                if f.y > SUELO - 2 then estallido(f.x + 2, SUELO - 1, 4, 1, 0.6, 0.2, 40, 0.3) end
            elseif not P.muerto and solapan(f, P) then
                if P.escudoT > 0 or P.globoT > 0 then
                    f.activo = false
                    estallido(f.x + 2, f.y + 2, 4, 0.7, 0.5, 1, 40, 0.3)
                elseif P.inv <= 0 then
                    f.activo = false
                    Jugador.herir()
                end
            end
        end
    end
end

-- =====================================================================
-- FLUJO DEL JUEGO (pisos, jefes, continuar)
-- =====================================================================
function Juego.puntos(p, x, y)
    G.puntos = min(99999999, G.puntos + p)
    if x then textoFlotante(tostring(floor(p)), x, y, C.blanco) end
end

function Juego.zonaDePiso(n)
    if G.modo == "sinfin" then
        -- (antes) if n % 10 == 0 then return ((n / 10) - 1) % 5 + 1 end
        -- (antes) return floor((n - 1) / 5) % 5 + 1
        if n % 10 == 0 then return ((n / 10) - 1) % NZONAS + 1 end
        return floor((n - 1) / 5) % NZONAS + 1
    end
    -- (antes) return clamp(floor((n - 1) / 10) + 1, 1, 5)
    return clamp(floor((n - 1) / 10) + 1, 1, NZONAS)
end

function Juego.empezar(modo, piso)
    G.modo = modo
    G.aviso = nil
    G.puntos = 0; G.vidas = DIF().vidas + save.corazon
    G.letras[1], G.letras[2], G.letras[3], G.letras[4] = false, false, false, false
    G.continues = 0; G.monedasRun = 0
    Jugador.perderPociones()
    Juego.cargarPiso(piso)
end

function Juego.cargarPiso(n)
    G.estado = "juego"
    G.piso = n
    G.zona = Juego.zonaDePiso(n)
    G.esJefe = (n % 10 == 0)
    G.fase = "intro"; G.faseT = 0; G.tPiso = 0; G.danado = false; G.nubSalio = false; G.comboMax = 0
    G.lluvia = 0; G.lluviaT = 0; G.knocks = 0; G.lentoT = 0
    if G.modo == "sinfin" then G.velMult = 1 + min(0.4, n * 0.01) else G.velMult = 1 + (G.zona - 1) * 0.04 end
    G.velMult = G.velMult * DIF().vel
    Nivel.generar(n, G.esJefe)
    Nivel.construirCanvas()
    Nivel.ambiente()
    for i = 1, #ENE do ENE[i].activo = false end
    for i = 1, #TIROS do TIROS[i].activo = false end
    for i = 1, #FUEGOS do FUEGOS[i].activo = false end
    for i = 1, #PREM do PREM[i].activo = false end
    for i = 1, #PARTS do PARTS[i].vida = 0 end
    for i = 1, #TEXTOS do TEXTOS[i].t = 0 end
    NUB.activo = false
    B.activo = false
    Jugador.reiniciar()
    P.inv = 1.5
    if G.esJefe then
        -- (antes) local id = (G.modo == "sinfin") and (((n / 10) - 1) % 5 + 1) or G.zona
        local id = (G.modo == "sinfin") and (((n / 10) - 1) % NZONAS + 1) or G.zona
        local extra = (G.modo == "sinfin") and floor(n / 10) * 3 or 0
        Jefe.iniciar(id, extra)
        G.introTxt = "JEFE: " .. JEFES[id].nombre
        MUS.tocar("jefe")
    else
        G.introTxt = ZONAS[G.zona].nombre
        Juego.ponerEnemigos(n)
        MUS.tocar(ZONAS[G.zona].musica)
    end
end

function Juego.ponerEnemigos(n)
    local cuantos
    if G.modo == "sinfin" then cuantos = 3 + floor(n / 5)
    else
        local k = (n - 1) % 10 + 1
        cuantos = 3 + floor((k - 1) / 3) + floor((G.zona - 1) / 2)
    end
    cuantos = clamp(cuantos + DIF().extra, 2, 8)
    local tipos = ZONAS[G.zona].tipos
    -- lugares posibles: cuadros de plataforma de las filas de arriba
    local lugares = {}
    for _, r in ipairs({7, 11, 15}) do
        for c = 3, COLS - 2 do
            if mapa[r][c] > 0 and mapa[r][c - 1] > 0 then lugares[#lugares + 1] = {r, c} end
        end
    end
    for i = 1, cuantos do
        local tipo = tipos[(i + n) % #tipos + 1]
        -- enemigo nuevo en los pisos 5 a 9 de las zonas viejas
        local k = (n - 1) % 10 + 1
        if i == cuantos and k >= 5 and ZONAS[G.zona].nuevo then tipo = ZONAS[G.zona].nuevo end
        -- (antes) if TIPOS[tipo].mover == "vuela" then
        if TIPOS[tipo].mover == "cuelga" then
            Ene.nuevo(tipo, 20 + rnd() * 150, TOP + 6)
        elseif AEREOS[TIPOS[tipo].mover] then
            Ene.nuevo(tipo, 20 + rnd() * 150, 30 + rnd() * 70)
        elseif #lugares > 0 then
            local k = rnd(1, #lugares)
            local l = table.remove(lugares, k)
            Ene.nuevo(tipo, (l[2] - 1) * TS - 5, topFila(l[1]) - 10)
        else
            Ene.nuevo(tipo, 20 + rnd() * 150, topFila(7) - 10)
        end
    end
end

function Juego.bomba()
    if P.muerto then return end
    if save.bombas <= 0 then avisar("NO TIENES BOMBAS. COMPRALAS EN EL TALLER", C.gris, 1.6); sonar(SFX.no); return end
    save.bombas = save.bombas - 1
    if Juego.LGX then Juego.LGX.evento("bomba") end   -- (logros) usaste una bomba de nieve
    sonar(SFX.bomba)
    G.flash = 0.35; G.temblor = 0.3
    for i = 1, #ENE do
        local e = ENE[i]
        if e.activo and (e.estado == "vivo" or e.estado == "aparece") then
            if e.estado == "aparece" then e.estado = "vivo" end
            e.nieve = DIF().nieve
            Ene.convertir(e)
        end
    end
    if B.activo and not B.muriendo then Jefe.danar(3, "bomba") end
    for i = 1, #FUEGOS do FUEGOS[i].activo = false end
end

function Juego.trasMorir()
    G.vidas = G.vidas - 1
    for i = 1, #FUEGOS do FUEGOS[i].activo = false end
    if G.vidas <= 0 then
        G.estado = "continuar"; G.contT = 9.99
        save.recordPts = max(save.recordPts, G.puntos)
        guardar()
        MUS.tocar(nil)
        return
    end
    Jugador.reiniciar()
    P.inv = 2.5
    NUB.activo = false
    G.nubT = 0
end

function Juego.continuar()
    G.continues = G.continues + 1
    G.vidas = DIF().vidas + save.corazon
    G.puntos = 0
    G.letras[1], G.letras[2], G.letras[3], G.letras[4] = false, false, false, false
    Juego.cargarPiso(G.piso)
end

function Juego.finPiso()
    local s = 1
    if not G.danado then s = s + 1 end
    if not G.nubSalio then s = s + 1 end
    G.estrellasPiso = s
    G.resTxt = "+" .. (1000 * s) .. " PUNTOS"
    Juego.puntos(1000 * s)
    if G.modo == "aventura" then
        save.est[G.piso] = max(save.est[G.piso], s)
        -- (antes) save.maxPiso = max(save.maxPiso, min(50, G.piso + 1))
        save.maxPiso = max(save.maxPiso, min(NPISOS, G.piso + 1))
    else
        save.recordSF = max(save.recordSF, G.piso)
    end
    save.recordPts = max(save.recordPts, G.puntos)
    guardar()
    sonar(SFX.piso)
end

function Juego.siguiente()
    -- (antes) if G.modo == "aventura" and G.piso >= 50 then
    if G.modo == "aventura" and (G.piso == 50 or G.piso >= NPISOS) then
        G.finVar = (G.piso >= NPISOS) and 2 or 1
        save.finales = save.finales + 1
        save.sinFin = true
        guardar()
        G.estado = "final"; G.finT = 0
        MUS.tocar("titulo")
        return
    end
    if G.piso % 10 == 0 then
        Taller.abrir("juego")
        return
    end
    Juego.cargarPiso(G.piso + 1)
end

function Juego.actualizar(dt)
    G.temblor = max(0, G.temblor - dt); G.flash = max(0, G.flash - dt)
    G.lentoT = max(0, G.lentoT - dt)
    G.faseT = G.faseT + dt
    if G.fase == "intro" then
        if G.faseT > 1.4 then G.fase = "jugar"; G.faseT = 0 end
    elseif G.fase == "jugar" then
        G.tPiso = G.tPiso + dt
    end
    Jugador.actualizar(dt)
    Jugador.actualizarTiros(dt)
    for i = 1, #ENE do
        local e = ENE[i]
        if e.activo then Ene.actualizar(e, dt) end
    end
    Jefe.actualizar(dt)
    Juego.actualizarFuegos(dt)
    Juego.actualizarPremios(dt)
    -- lluvia de monedas (super combo o jefe vencido)
    if G.lluvia > 0 then
        G.lluviaT = G.lluviaT - dt
        if G.lluviaT <= 0 then
            G.lluviaT = 0.08; G.lluvia = G.lluvia - 1
            Juego.premio((G.lluvia % 3 == 0) and "fruta" or "moneda", 20 + rnd() * 160, TOP + 4, rnd(3, 5))
        end
    end
    -- nubarron: aparece si tardas mucho
    if G.fase == "jugar" and not G.esJefe then
        if not NUB.activo and G.tPiso > DIF().prisa then
            NUB.activo = true; NUB.x = 94; NUB.y = TOP + 2; G.nubSalio = true
            avisar("APURATE! LLEGO EL NUBARRON", C.morado, 2)
            sonar(SFX.alerta)
        end
        if NUB.activo and not P.muerto then
            local dx, dy = P.x - NUB.x, P.y - NUB.y
            local d = max(1, sqrt(dx * dx + dy * dy))
            local v = 15 * G.velMult
            NUB.x = NUB.x + dx / d * v * dt; NUB.y = NUB.y + dy / d * v * dt
            if solapan(NUB, P) then Jugador.herir() end
        end
    end
    -- piso limpio
    if G.fase == "jugar" then
        local limpio
        if G.esJefe then limpio = not B.activo else limpio = Ene.contar() == 0 end
        if limpio then
            G.fase = "limpio"; G.faseT = 0
            NUB.activo = false
            if not G.esJefe and G.knocks >= 3 and G.comboMax >= 3 then
                G.lluvia = 10; textoFlotante("SUPER COMBO!", 100, 90, C.amarillo)
            end
        end
    elseif G.fase == "limpio" then
        if G.faseT > 1.8 and G.lluvia <= 0 and not P.muerto then
            Juego.finPiso()
            G.fase = "resultado"; G.faseT = 0
        end
    elseif G.fase == "resultado" then
        if G.faseT > 2.4 then Juego.siguiente() end
    end
    -- efectos
    for i = 1, #PARTS do
        local p = PARTS[i]
        if p.vida > 0 then
            p.vida = p.vida - dt
            p.vy = p.vy + p.grav * dt
            p.x = p.x + p.vx * dt; p.y = p.y + p.vy * dt
        end
    end
    for i = 1, #TEXTOS do
        local t = TEXTOS[i]
        if t.t > 0 then t.t = t.t - dt; t.y = t.y - 14 * dt end
    end
    Juego.actualizarAmbiente(dt)
end

function Juego.actualizarAmbiente(dt)
    local z = G.zona
    for i = 1, #AMB do
        local a = AMB[i]
        a.f = a.f + dt
        -- (antes) if z == 1 or z == 4 then
        if z == 1 or z == 4 or z == 6 then
            a.y = a.y + a.v * dt; a.x = a.x + sin(a.f * 1.5) * 8 * dt
            if a.y > H then a.y = TOP; a.x = rnd() * W end
        elseif z == 3 then
            a.y = a.y - a.v * dt
            if a.y < TOP then a.y = H; a.x = rnd() * W end
        else
            a.x = a.x + a.v * 0.3 * dt
            if a.x > W then a.x = 0 end
        end
    end
end

-- =====================================================================
-- TALLER (tienda entre zonas)
-- =====================================================================
function Taller.abrir(desde)
    G.estado = "taller"; G.tallerDesde = desde; G.tallerSel = 1
    MUS.tocar("taller")
end
function Taller.info(i)
    local t = TALLER[i]
    local nv = save[t.id]
    local mx = t.max or #t.precios
    if nv >= mx then return nv, mx, nil end
    return nv, mx, t.precio or t.precios[nv + 1]
end
function Taller.bloqueada(i)
    local t = TALLER[i]
    return t.jefe ~= nil and not save.jefes[t.jefe]
end
function Taller.comprar()
    local t = TALLER[G.tallerSel]
    local nv, mx, precio = Taller.info(G.tallerSel)
    if precio and Taller.bloqueada(G.tallerSel) then
        avisar("PRIMERO VENCE A " .. JEFES[t.jefe].nombre, C.gris, 1.8); sonar(SFX.no); return false
    end
    if not precio then avisar((t.consumible and "YA TIENES EL MAXIMO") or "YA ESTA AL MAXIMO", C.gris, 1.4); sonar(SFX.no); return false end
    if save.monedas < precio then
        avisar("TE FALTAN " .. (precio - save.monedas) .. " MONEDAS", C.rojo, 1.6); sonar(SFX.no); return false
    end
    save.monedas = save.monedas - precio
    save[t.id] = nv + 1
    if Juego.LGX then Juego.LGX.evento("compra", t) end   -- (logros) compraste en el TALLER
    sonar(SFX.compra)
    -- (antes) avisar(t.nombre .. ((t.consumible) and " +1" or (" NIVEL " .. (nv + 1))), C.verde, 1.4)
    if t.arma then
        save.arma = t.arma
        avisar("ARMA NUEVA! CAMBIALA CON L Y R", C.verde, 2)
    else
        avisar(t.nombre .. ((t.consumible) and " +1" or (" NIVEL " .. (nv + 1))), C.verde, 1.4)
    end
    guardar()
    return true
end
function Taller.salir()
    guardar()
    if G.tallerDesde == "juego" then Juego.cargarPiso(G.piso + 1)
    else G.estado = "titulo"; MUS.tocar("titulo") end
end

-- =====================================================================
-- MENUS
-- =====================================================================
local OPCIONES = {"JUGAR", "SIN FIN", "TALLER", "ESTRELLAS", "DIFICULTAD", "SONIDO", "MUSICA", "SALIR"}
local PAUSA_OPS = {"SEGUIR", "SONIDO", "SALIR AL MENU"}

function Menu.titulo()
    G.estado = "titulo"
    MUS.tocar("titulo")
    Nivel.generar(1, true)
    G.zona = 1
    Nivel.ambiente()
end
-- (antes) function Menu.zonaAbierta(z) return save.maxPiso >= (z - 1) * 10 + 1 end
function Menu.zonaAbierta(z)
    if z == 6 and save.jefes[5] then return true end   -- la CUEVA se abre al vencer a PLATILLO X
    return save.maxPiso >= (z - 1) * 10 + 1
end
function Menu.estrellasZona(z)
    local s = 0
    for i = (z - 1) * 10 + 1, z * 10 do s = s + save.est[i] end
    return s
end

function Menu.accionTitulo(a)
    local n = #OPCIONES
    if a == "arriba" then G.sel = (G.sel - 2) % n + 1; sonar(SFX.menu)
    elseif a == "abajo" then G.sel = G.sel % n + 1; sonar(SFX.menu)
    elseif (a == "izq" or a == "der") and OPCIONES[G.sel] == "DIFICULTAD" then
        save.dif = (save.dif - 1 + ((a == "der") and 1 or -1)) % 3 + 1; sonar(SFX.menu); guardar()
    elseif a == "a" or a == "start" then
        local op = OPCIONES[G.sel]
        sonar(SFX.menu)
        if op == "JUGAR" then
            G.estado = "zonas"
            G.zonaSel = 1
            -- (antes) for z = 1, 5 do if Menu.zonaAbierta(z) then G.zonaSel = z end end
            for z = 1, NZONAS do if Menu.zonaAbierta(z) then G.zonaSel = z end end
        elseif op == "SIN FIN" then
            if save.sinFin then Juego.empezar("sinfin", 1)
            else avisar("VENCE AL JEFE DEL CASTILLO PARA ABRIRLO", C.gris, 2); sonar(SFX.no) end
        elseif op == "TALLER" then Taller.abrir("menu")
        elseif op == "ESTRELLAS" then G.estado = "estrellas"
        elseif op == "DIFICULTAD" then save.dif = save.dif % 3 + 1; guardar()
        elseif op == "SONIDO" then
            save.sonido = not save.sonido; love.audio.setVolume(save.sonido and 1 or 0); guardar()
        elseif op == "MUSICA" then
            save.musica = not save.musica; MUS.refrescar(); guardar()
        elseif op == "LOGROS" then Juego.LG.pantalla()   -- (logros) la pantalla de LOGROS
        elseif op == "SALIR" then
            guardar(); love.event.quit()
        end
    end
end

-- =====================================================================
-- ENTRADA
-- =====================================================================
local ESTADOS_MENU = {titulo = true, zonas = true, taller = true, estrellas = true, pausa = true, continuar = true, gameover = true, final = true}

local function accion(a)
    local e = G.estado
    if e == "juego" then
        if a == "start" then
            if G.fase == "resultado" then return end
            G.estado = "pausa"; G.pausaSel = 1; sonar(SFX.menu)
        elseif G.fase == "resultado" and a == "a" and G.faseT > 0.6 then Juego.siguiente()
        elseif a == "a" then Jugador.saltar()
        elseif a == "b" then Jugador.disparar()
        elseif a == "x" then Juego.bomba()
        elseif a == "l1" then Jugador.cambiarArma(-1)
        elseif a == "r1" then Jugador.cambiarArma(1) end
    elseif e == "titulo" then Menu.accionTitulo(a)
    elseif e == "zonas" then
        -- (antes) if a == "arriba" then G.zonaSel = (G.zonaSel - 2) % 5 + 1; sonar(SFX.menu)
        -- (antes) elseif a == "abajo" then G.zonaSel = G.zonaSel % 5 + 1; sonar(SFX.menu)
        if a == "arriba" then G.zonaSel = (G.zonaSel - 2) % NZONAS + 1; sonar(SFX.menu)
        elseif a == "abajo" then G.zonaSel = G.zonaSel % NZONAS + 1; sonar(SFX.menu)
        elseif a == "b" or a == "back" then G.estado = "titulo"; sonar(SFX.menu)
        elseif a == "a" or a == "start" then
            if Menu.zonaAbierta(G.zonaSel) then sonar(SFX.menu); Juego.empezar("aventura", (G.zonaSel - 1) * 10 + 1)
            else avisar("TERMINA LA ZONA ANTERIOR PRIMERO", C.gris, 1.6); sonar(SFX.no) end
        end
    elseif e == "taller" then
        local n = #TALLER
        if a == "arriba" then G.tallerSel = (G.tallerSel - 2) % n + 1; sonar(SFX.menu)
        elseif a == "abajo" then G.tallerSel = G.tallerSel % n + 1; sonar(SFX.menu)
        elseif a == "a" then Taller.comprar()
        elseif a == "b" or a == "start" or a == "back" then sonar(SFX.menu); Taller.salir() end
    elseif e == "estrellas" then
        if a == "a" or a == "b" or a == "start" or a == "back" then G.estado = "titulo"; sonar(SFX.menu) end
    elseif e == "pausa" then
        if a == "arriba" then G.pausaSel = (G.pausaSel - 2) % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "abajo" then G.pausaSel = G.pausaSel % #PAUSA_OPS + 1; sonar(SFX.menu)
        elseif a == "start" or a == "b" or a == "back" then G.estado = "juego"; sonar(SFX.menu)
        elseif a == "a" then
            local op = PAUSA_OPS[G.pausaSel]
            sonar(SFX.menu)
            if op == "SEGUIR" then G.estado = "juego"
            elseif op == "SONIDO" then save.sonido = not save.sonido; love.audio.setVolume(save.sonido and 1 or 0); guardar()
            elseif op == "SKIN" then Juego.V3.siguienteSkin()   -- (3.0) cambiar la skin
            elseif op == "LOGROS" then Juego.LG.pantalla()      -- (logros) la pantalla de LOGROS
            else
                save.recordPts = max(save.recordPts, G.puntos)
                guardar(); Menu.titulo()
            end
        end
    elseif e == "continuar" then
        if a == "a" or a == "start" then sonar(SFX.compra); Juego.continuar()
        elseif a == "b" then G.estado = "gameover"; G.goT = 0; sonar(SFX.no) end
    elseif e == "gameover" then
        if (a == "a" or a == "start" or a == "b") and G.goT > 0.8 then Menu.titulo() end
    elseif e == "final" then
        if (a == "a" or a == "start") and G.finT > 2 then Menu.titulo() end
    end
end

-- FILTRO DE ECO: en la consola cada boton llega dos veces (como control y como tecla por el .gptk).
-- Si el mismo boton llega por la otra via en menos de 0.12 s, es el eco y se ignora.
local ECO = {t = {}, via = {}}
local TECLA_BOTON = {z = "a", space = "a", j = "a", x = "b", backspace = "b", k = "b", c = "x", v = "x",
    q = "l1", e = "r1", ["return"] = "start", kpenter = "start", escape = "back"}
local PAD_BOTON = {a = "a", b = "b", x = "x", y = "x", leftshoulder = "l1", rightshoulder = "r1", start = "start", back = "back"}
local function esEco(id, via)
    local ahora = love.timer.getTime()
    local t = ECO.t[id]
    if t and ECO.via[id] ~= via and ahora - t < 0.12 then ECO.t[id] = nil; return true end
    ECO.t[id] = ahora; ECO.via[id] = via
    return false
end

local function salirDelJuego()
    if G.estado == "juego" or G.estado == "pausa" then save.recordPts = max(save.recordPts, G.puntos) end
    guardar()
    love.event.quit()
end

function love.keypressed(k)
    local id = TECLA_BOTON[k]
    if not id then
        if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()) end
        return
    end
    if esEco(id, "tecla") then return end
    if id == "start" and love.keyboard.isDown("escape") then salirDelJuego(); return end
    if id == "back" then
        if ESTADOS_MENU[G.estado] and G.estado ~= "titulo" then accion("back") end
        return
    end
    accion(id)
end

function love.gamepadpressed(js, b)
    local id = PAD_BOTON[b]
    if not id then return end
    if esEco(id, "control") then return end
    if id == "start" and js:isGamepadDown("back") then salirDelJuego(); return end
    if id == "back" then
        if ESTADOS_MENU[G.estado] and G.estado ~= "titulo" then accion("back") end
        return
    end
    accion(id)
end

function love.joystickadded() JOYS = love.joystick.getJoysticks() end
function love.joystickremoved() JOYS = love.joystick.getJoysticks() end

-- entrada continua: se leen las DOS vias (teclado del gptk y control)
local function leerEntrada()
    -- local kb = love.keyboard.isDown   (antes: le preguntaba al teclado tecla por tecla en cada cuadro)
    local kb = Juego.TEC.esta   -- (3.0) OPTIMIZACION: las teclas se apuntan cuando se aprietan y se sueltan
    Juego.TEC.revisar()
    local e = G.entrada
    e.izq = kb("left", "a"); e.der = kb("right", "d"); e.arriba = kb("up", "w"); e.abajo = kb("down", "s")
    e.aDown = kb("z", "space", "j"); e.bDown = kb("x", "backspace", "k")
    for i = 1, #JOYS do
        local js = JOYS[i]
        if js:isConnected() and js:isGamepad() then
            local ax, ay = js:getGamepadAxis("leftx"), js:getGamepadAxis("lefty")
            e.izq = e.izq or js:isGamepadDown("dpleft") or ax < -0.45
            e.der = e.der or js:isGamepadDown("dpright") or ax > 0.45
            e.arriba = e.arriba or js:isGamepadDown("dpup") or ay < -0.5
            e.abajo = e.abajo or js:isGamepadDown("dpdown") or ay > 0.5
            e.aDown = e.aDown or js:isGamepadDown("a")
            e.bDown = e.bDown or js:isGamepadDown("b")
        end
    end
    if G.forzar then for k, v in pairs(G.forzar) do e[k] = v end end
end

-- cruceta y stick en los menus (con repeticion al mantener)
local rep = {dir = nil, t = 0}
local function repetirMenus(dt)
    if not ESTADOS_MENU[G.estado] then rep.dir = nil; return end
    local e = G.entrada
    local d = nil
    if e.arriba then d = "arriba" elseif e.abajo then d = "abajo" elseif e.izq then d = "izq" elseif e.der then d = "der" end
    if d ~= rep.dir then
        rep.dir = d; rep.t = 0.35
        if d then accion(d) end
        return
    end
    if not d then return end
    rep.t = rep.t - dt
    if rep.t <= 0 then rep.t = 0.12; accion(d) end
end

-- =====================================================================
-- LOVE
-- =====================================================================
function love.load()
    lg.setDefaultFilter("nearest", "nearest")
    lg.setLineStyle("rough")
    love.mouse.setVisible(false)
    canvas = lg.newCanvas(W, H)
    ARTE.escenario = lg.newCanvas(W, H)
    cargarGuardado()
    cargarSonidos()
    ARTE.crearFuente()
    ARTE.construir()
    ARTE.fondos = {}
    -- (antes) for z = 1, 5 do ARTE.fondos[z] = ARTE.fondo(z) end
    for z = 1, NZONAS do ARTE.fondos[z] = ARTE.fondo(z) end
    JOYS = love.joystick.getJoysticks()
    love.audio.setVolume(save.sonido and 1 or 0)
    Menu.titulo()
    love.resize(lg.getDimensions())
end

function love.resize(w, h)
    escala = min(w / W, h / H)
    offX = floor((w - W * escala) / 2)
    offY = floor((h - H * escala) / 2)
end

local function paso(dt)
    tiempo = tiempo + dt
    DBG.pasos = DBG.pasos + 1
    leerEntrada()
    repetirMenus(dt)
    local e = G.estado
    if e == "juego" then Juego.actualizar(dt)
    elseif e == "continuar" then
        G.contT = G.contT - dt
        if G.contT <= 0 then G.estado = "gameover"; G.goT = 0 end
    elseif e == "gameover" then G.goT = G.goT + dt
    elseif e == "final" then G.finT = G.finT + dt; Juego.actualizarAmbiente(dt)
    elseif e ~= "pausa" then Juego.actualizarAmbiente(dt) end
    if G.aviso then G.aviso.t = G.aviso.t - dt; if G.aviso.t <= 0 then G.aviso = nil end end
end

-- paso fijo de 1/60 s, maximo 4 pasos por cuadro (si la consola se atrasa, el juego va mas lento, no salta)
function love.update(dt)
    acumulado = acumulado + min(dt, 0.25)
    local n = 0
    while acumulado >= DT - 1e-6 and n < 4 do
        paso(DT)
        acumulado = acumulado - DT
        n = n + 1
    end
    if n >= 4 then acumulado = 0 end
end

function love.quit()
    if save then guardar() end
end

-- =====================================================================
-- DIBUJO
-- =====================================================================
local function panel(x, y, w, h, borde, a)
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", x + 2, y + 2, w, h)
    lg.setColor(C.panel[1], C.panel[2], C.panel[3], a or 0.94); lg.rectangle("fill", x, y, w, h)
    lg.setColor(1, 1, 1, 0.05); lg.rectangle("fill", x + 1, y + 1, w - 2, floor(h / 3))
    color(borde or C.oscuro); lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1)
    lg.setColor(1, 1, 1, 0.13); lg.rectangle("fill", x + 1, y + 1, w - 2, 1)
end

local COL_BOTON = {A = C.verde, B = C.rojo, X = C.azul, START = C.amarillo}
-- leyendas de botones (tablas fijas: no se crean en cada cuadro)
local BOT = {
    pausa = {{"A", "ELEGIR"}, {"START", "SEGUIR"}}, sino = {{"A", "SI"}, {"B", "NO"}}, menuA = {{"A", "MENU"}},
    dif = {{"A", "CAMBIAR"}, {"<>", "ELEGIR"}}, elegir = {{"A", "ELEGIR"}}, zonas = {{"A", "JUGAR"}, {"B", "ATRAS"}},
    tallerJ = {{"A", "COMPRAR"}, {"B", "SEGUIR"}}, tallerM = {{"A", "COMPRAR"}, {"B", "SALIR"}}, atras = {{"B", "ATRAS"}},
}
local function botones(lista, y)
    local ancho = 0
    for _, b in ipairs(lista) do ancho = ancho + textoAncho(b[1]) + 4 + 3 + textoAncho(b[2]) + 8 end
    ancho = ancho - 8
    local x = floor((W - ancho) / 2)
    for _, b in ipairs(lista) do
        local wb = textoAncho(b[1]) + 4
        local c = COL_BOTON[b[1]] or C.gris
        color(c); lg.rectangle("fill", x, y - 1, wb, 7)
        texto(b[1], x + 2, y, 1, C.negro)
        texto(b[2], x + wb + 3, y, 1, C.blanco)
        x = x + wb + 3 + textoAncho(b[2]) + 8
    end
end

local function ambienteLote(z)
    for i = 1, #AMB do
        local a = AMB[i]
        if z == 6 then caja(floor(a.x), floor(a.y), 1, 1, (i % 2 == 0) and 0.5 or 0.9, (i % 2 == 0) and 0.95 or 0.55, 1, 0.3 + 0.6 * abs(sin(a.f * 3 + i)))
        elseif z == 1 or z == 4 then caja(floor(a.x), floor(a.y), (i % 3 == 0) and 2 or 1, (i % 3 == 0) and 2 or 1, 1, 1, 1, 0.8)
        elseif z == 3 then caja(floor(a.x), floor(a.y), 1, 1, 1, 0.5 + (i % 3) * 0.15, 0.1, 0.8)
        elseif z == 5 then caja(floor(a.x), floor(a.y), 1, 1, 1, 1, 1, 0.3 + 0.5 * abs(sin(a.f * 2 + i)))
        else caja(floor(a.x), floor(a.y), 1, 1, 1, 0.9, 0.6, 0.25) end
    end
end

-- nombres de sprites armados una sola vez (dibujar no crea textos nuevos)
local NOM = {anim = {}, bola = {}, nieve = {"nieve1", "nieve2", "nieve3"}, pocion = {}, letra = {}, letraH = {}, jefe = {}}
for tipo, T in pairs(TIPOS) do NOM.anim[tipo] = {T.spr .. "1", T.spr .. "2"}; NOM.bola[tipo] = "bola_" .. tipo end
-- (antes) for i = 1, 5 do NOM.pocion[i] = ...; NOM.jefe[i] = ... end
for i = 1, #POCIONES do NOM.pocion[i] = "pocion" .. i end
for i = 1, NZONAS do NOM.jefe[i] = {"jefe" .. i .. "a", "jefe" .. i .. "b", "jefe" .. i .. "a_b", "jefe" .. i .. "b_b"} end
for i = 1, 4 do NOM.letra[i] = "letra" .. i; NOM.letraH[i] = "letraH" .. i end

local HUD = {piso = -1,pisoS = "", pts = -1, ptsS = "", mon = -1, monS = "", bom = -1, bomS = "", vid = -1, vidS = ""}

function Dibujo.loteJuego()
    lote:clear()
    ambienteLote(G.zona)
    -- marca del rayo del jefe
    if B.activo and B.id == 4 and B.marcaT > 0 and floor(B.marcaT * 12) % 2 == 0 then
        caja(floor(B.marcaX) - 2, floor(B.y + B.h), 4, SUELO - floor(B.y + B.h), 1, 1, 0.4, 0.35)
    end
    -- premios
    for i = 1, #PREM do
        local p = PREM[i]
        if p.activo and (p.vida - p.t > 2 or floor(p.t * 10) % 2 == 0) then
            local id
            if p.tipo == "fruta" then id = FRUTAS[p.extra].spr
            elseif p.tipo == "moneda" then id = (floor(p.t * 6 + i) % 2 == 0) and "moneda1" or "moneda2"
            elseif p.tipo == "pocion" then id = NOM.pocion[p.extra]
            elseif p.tipo == "meteoro" then id = "v4_meteoro"   -- (4.0) PEDAZO DE PLANETA
            else id = NOM.letra[p.extra] end
            local bob = (p.tipo == "letra") and floor(sin(p.t * 5) * 1.5) or 0
            spr(id, p.x - 1, p.y - 1 + bob)
        end
    end
    -- jefe
    if B.activo and B.id == 6 and not B.muriendo then   -- hilo de CRISTALON
        caja(floor(B.x + B.w / 2), TOP, 1, max(0, floor(B.y) - TOP + 2), 0.85, 0.95, 1, 0.7)
    end
    if B.activo then
        local K = JEFE_CAJA[B.id]
        local cuadro = (floor(B.t * 4) % 2 == 0) and 1 or 2
        local flip = (B.id == 1 or B.id == 3) and B.dir > 0
        local dx = 0
        if B.muriendo then dx = rnd(-2, 2) end
        if B.flash > 0 or (B.muriendo and floor(B.muerteT * 10) % 2 == 0) then cuadro = cuadro + 2 end
        local id = NOM.jefe[B.id][cuadro]
        spr(id, B.x + K.sx + dx, B.y + K.sy, flip, 1, 1, 1, B.alfa)
    end
    -- enemigos
    local D = DIF()
    for i = 1, #ENE do
        local e = ENE[i]
        if e.activo then
            local est = e.estado
            local an = NOM.anim[e.tipo]
            local cuadro = (floor(e.t * 5) % 2 == 0) and 1 or 2
            if est == "aparece" then
                if floor(e.aparT * 14) % 2 == 0 then spr(an[1], e.x - 1, e.y - 1, e.dir < 0, 1, 1, 1, 0.6) end
            elseif est == "vivo" and e.oculto then   -- topo bajo tierra: solo se ve el monticulo
                local sx = floor(e.x) + ((floor(e.t * 12) % 2 == 0) and 0 or 1)
                caja(sx + 1, floor(e.y) + 7, 8, 3, 0.62, 0.38, 0.18, 1)
                caja(sx + 3, floor(e.y) + 5, 4, 2, 0.62, 0.38, 0.18, 1)
                caja(sx + 4, floor(e.y) + 4, 2, 1, 1, 0.9, 0.25, 1)
            elseif est == "vivo" then
                local atascado = e.nieve >= D.nieve * 0.5
                if atascado then cuadro = 1 end
                if e.tipo == "arana" and e.nieve <= 0 then caja(floor(e.x) + 5, TOP, 1, max(0, floor(e.y) - TOP + 1), 0.85, 0.95, 1, 0.6) end
                -- spr(an[cuadro], e.x - 1, e.y - 1, e.dir < 0)   (antes)
                if e.dorado then spr(an[cuadro], e.x - 1, e.y - 1, e.dir < 0, 1, 0.82, 0.25)   -- (2.0) ENEMIGO DORADO
                else spr(an[cuadro], e.x - 1, e.y - 1, e.dir < 0) end
                if e.nieve > 0 then
                    local L = min(3, floor(e.nieve / D.nieve * 3) + 1)
                    spr(NOM.nieve[L], e.x - 1, e.y - 1)
                end
            elseif est == "bola" then
                local dx = 0
                if e.bolaT < 1.6 then dx = (floor(e.bolaT * 20) % 2 == 0) and -1 or 1 end
                -- spr(NOM.bola[e.tipo], e.x - 1 + dx, e.y - 1)   (antes)
                if e.dorado then spr(NOM.bola[e.tipo], e.x - 1 + dx, e.y - 1, false, 1, 0.9, 0.45)   -- (2.0) bola dorada
                else spr(NOM.bola[e.tipo], e.x - 1 + dx, e.y - 1) end
            elseif est == "rodando" then
                sprRot(NOM.bola[e.tipo], e.x + 6, e.y + 6, e.giro)
            else
                sprRot(an[1], e.x + 5, e.y + 5, e.giro)
            end
        end
    end
    -- nubarron
    if NUB.activo then spr("nubarron", NUB.x - 2, NUB.y - 2 + floor(sin(tiempo * 4))) end
    -- NEVABOT
    if P.muerto then
        sprRot("nbAy", P.x + 4, P.y + 5, P.giro)
    elseif P.globoT > 0 then
        local a = (P.globoT < 1.5 and floor(P.globoT * 10) % 2 == 0) and 0.5 or 1
        spr("nbG", P.x - 4, P.y - 6, P.dir < 0, 1, 1, 1, a)
    elseif P.inv <= 0 or floor(P.inv * 12) % 2 == 0 then
        local id = "nb1"
        if not P.suelo then id = "nbS"
        elseif P.patada > 0 then id = "nbP"
        elseif P.anim > 0 and floor(P.anim * 8) % 2 == 1 then id = "nb2" end
        -- spr(id, P.x - 3, P.y - 3, P.dir < 0)   (antes)
        spr(id, P.x - 3, P.y - 3, P.dir < 0, Juego.V3.tinte())   -- (3.0) la SKIN de NEVABOT
    end
    if P.escudoT > 0 and not P.muerto and (P.escudoT > 2 or floor(P.escudoT * 10) % 2 == 0) then
        spr("burbuja", P.x - 5, P.y - 5, false, 1, 1, 1, 0.75)
    end
    -- tiros y proyectiles
    for i = 1, #TIROS do
        local t = TIROS[i]
        -- (antes) if t.activo then spr(t.grande and "tiroG" or "tiro", t.x - 1, t.y - 1) end
        if t.activo then
            if t.modo == "granizo" then spr("granizo", t.x - 1, t.y - 1)
            elseif t.modo == "copo" then spr("copo", t.x, t.y)
            elseif t.modo == "bumeran" then sprRot("bumeran", t.x + 2.5, t.y + 2.5, t.giro)
            else spr(t.grande and "tiroG" or "tiro", t.x - 1, t.y - 1) end
        end
    end
    for i = 1, #FUEGOS do
        local f = FUEGOS[i]
        if f.activo then spr(f.tipo, f.x - 1, f.y - 1) end
    end
    -- particulas
    for i = 1, #PARTS do
        local p = PARTS[i]
        if p.vida > 0 then
            caja(floor(p.x), floor(p.y), p.tam, p.tam, p.r, p.g, p.b, min(1, p.vida / p.max * 1.5))
        end
    end
    -- marcador: vidas, letras, moneda y bomba
    if G.vidas <= 5 then
        for i = 1, G.vidas do spr("cabeza", 3 + (i - 1) * 8, 9) end
    else spr("cabeza", 3, 9) end
    for i = 1, 4 do
        if G.letras[i] then spr(NOM.letraH[i], 82 + (i - 1) * 9, 8)
        else spr(NOM.letraH[i], 82 + (i - 1) * 9, 8, false, 0.35, 0.35, 0.45, 0.8) end
    end
    spr("moneda1", 164, 0)
    spr("bombaN", 164, 7)
    -- arma elegida (solo si ya compraste otra)
    if save.triple + save.granizo + save.ventisca + save.bumeran > 0 then
        local ic = ARMAS[save.arma].icono
        spr(ic, 58 + floor((9 - Q[ic].w) / 2), 8 + floor((9 - Q[ic].h) / 2))
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
end

function Dibujo.hudTextos()
    if HUD.piso ~= G.piso then HUD.piso = G.piso; HUD.pisoS = ((G.modo == "sinfin") and "SIN FIN " or "PISO ") .. G.piso end
    if HUD.pts ~= G.puntos then HUD.pts = G.puntos; HUD.ptsS = string.format("%08d", G.puntos) end
    if HUD.mon ~= save.monedas then HUD.mon = save.monedas; HUD.monS = tostring(min(save.monedas, 99999)) end
    if HUD.bom ~= save.bombas then HUD.bom = save.bombas; HUD.bomS = "X" .. save.bombas end
    if HUD.vid ~= G.vidas then HUD.vid = G.vidas; HUD.vidS = "X" .. G.vidas end
    texto(HUD.pisoS, 3, 2, 1, ZONAS[G.zona].col)
    texto(HUD.ptsS, 82, 2, 1, C.blanco)
    texto(HUD.monS, 174, 2, 1, C.amarillo)
    texto(HUD.bomS, 174, 9, 1, C.hielo)
    if G.vidas > 5 then texto(HUD.vidS, 12, 9, 1, C.blanco) end
    if G.lentoT > 0 and (G.lentoT > 2 or floor(G.lentoT * 8) % 2 == 0) then texto("LENTO", 128, 9, 1, C.cian) end
    -- (2.0) MONEDAS X2
    if (G.dobleT or 0) > 0 and (G.dobleT > 2 or floor(G.dobleT * 8) % 2 == 0) then texto("X2", 150, 9, 1, C.naranja) end
end

local function estrellasFila(n, cx, y)
    lote:clear()
    for i = 1, 3 do spr((i <= n) and "estrella" or "estrellaV", cx - 15 + (i - 1) * 10, y) end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
end

function Dibujo.juego()
    local sx, sy = 0, 0
    if G.temblor > 0 then sx = rnd(-1, 1); sy = rnd(-1, 1) end
    lg.push()
    lg.translate(sx, sy)
    lg.setColor(1, 1, 1, 1)
    lg.draw(ARTE.escenario, 0, 0)
    Dibujo.loteJuego()
    lg.pop()
    Dibujo.hudTextos()
    -- textos flotantes
    for i = 1, #TEXTOS do
        local t = TEXTOS[i]
        if t.t > 0 then texto(t.s, t.x, t.y, 1, t.col, min(1, t.t * 2)) end
    end
    -- barra del jefe
    if B.activo then
        local J = JEFES[B.id]
        texto(J.nombre, 10, 19, 1, C.blanco)
        lg.setColor(0, 0, 0, 0.7); lg.rectangle("fill", 99, 19, 92, 6)
        lg.setColor(1, 0.25, 0.25, 1); lg.rectangle("fill", 100, 20, floor(90 * max(0, B.hp) / B.hpMax), 4)
        lg.setColor(1, 1, 1, 0.5); lg.rectangle("line", 99.5, 19.5, 91, 5)
    end
    if G.flash > 0 then lg.setColor(1, 1, 1, G.flash * 2); lg.rectangle("fill", 0, TOP, W, H - TOP) end
    -- carteles
    if G.fase == "intro" then
        local a = min(1, (1.4 - G.faseT) * 3)
        panel(30, 78, 140, 34, ZONAS[G.zona].col, 0.9 * a)
        textoCentroSombra(G.introTxt, 84, 1, G.esJefe and C.rojo or ZONAS[G.zona].col)
        textoCentroSombra(HUD.pisoS, 96, 2, C.blanco)
    elseif G.fase == "resultado" then
        panel(36, 70, 128, 56, C.amarillo, 0.95)
        textoCentroSombra(G.esJefe and "JEFE VENCIDO!" or "PISO COMPLETO!", 76, 1, C.amarillo)
        estrellasFila(G.estrellasPiso, 100, 88)
        textoCentro(G.resTxt, 100, 1, C.blanco)
        local motivo = G.danado and "SIN PERDER VIDA: NO" or "SIN PERDER VIDA: SI"
        textoCentro(motivo, 110, 1, G.danado and C.gris or C.verde)
        textoCentro(G.nubSalio and "RAPIDO: NO" or "RAPIDO: SI", 117, 1, G.nubSalio and C.gris or C.verde)
    end
end

function Dibujo.pausa()
    Dibujo.juego()
    lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", 0, 0, W, H)
    -- panel(50, 62, 100, 74, C.cian)   (antes: 3 opciones)
    panel(46, 58, 108, 88, C.cian)   -- (3.0) 4 opciones
    textoCentroSombra("PAUSA", 64, 2, C.cian)
    for i, op in ipairs(PAUSA_OPS) do
        local s = op
        if op == "SONIDO" then s = save.sonido and "SONIDO: SI" or "SONIDO: NO" end
        if op == "SKIN" then s = Juego.V3.textoSkin() end   -- (3.0)
        -- local y = 88 + (i - 1) * 12   (antes)
        local y = 84 + (i - 1) * 12
        -- if i == G.pausaSel then lg.setColor(1, 0.9, 0.25, 0.22); lg.rectangle("fill", 54, y - 3, 92, 11) end   (antes)
        if i == G.pausaSel then lg.setColor(1, 0.9, 0.25, 0.22); lg.rectangle("fill", 50, y - 3, 100, 11) end
        textoCentro(s, y, 1, (i == G.pausaSel) and C.amarillo or C.blanco)
    end
    -- textoCentro("L Y R: CAMBIA ARMA", 125, 1, C.gris)   (antes)
    textoCentro("L Y R: CAMBIA ARMA", 134, 1, C.gris)
    Juego.V3.dibujarTrofeos(152)   -- (3.0)
    botones(BOT.pausa, 188)
end

function Dibujo.continuar()
    Dibujo.juego()
    lg.setColor(0, 0, 0, 0.65); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("CONTINUAR?", 60, 2, C.cian)
    textoCentroSombra(tostring(max(0, floor(G.contT))), 82, 5, C.amarillo)
    textoCentro("SIGUES EN EL PISO " .. G.piso .. " CON VIDAS NUEVAS", 120, 1, C.blanco)
    textoCentro("LOS PUNTOS EMPIEZAN EN CERO", 130, 1, C.gris)
    botones(BOT.sino, 160)
end

function Dibujo.gameover()
    lg.setColor(1, 1, 1, 1); lg.draw(ARTE.fondos[G.zona], 0, 0)
    lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("FIN DEL JUEGO", 70, 2, C.rojo)
    textoCentro("PUNTOS " .. G.puntos, 96, 1, C.blanco)
    textoCentro("RECORD " .. save.recordPts, 106, 1, C.amarillo)
    textoCentro("LLEGASTE AL PISO " .. G.piso, 116, 1, C.cian)
    if G.goT > 0.8 then botones(BOT.menuA, 160) end
end

ARTE.colsTitulo = {C.hielo, C.cian, C.azul, C.blanco, C.cian, C.hielo, C.azul}   -- (2.0)
local function tituloGrande(s, y, t)
    local x = floor((W - textoAncho(s, t)) / 2)
    -- local cols = {C.hielo, C.cian, C.azul, C.blanco, C.cian, C.hielo, C.azul}   (antes: tabla nueva en cada cuadro)
    local cols = ARTE.colsTitulo   -- (2.0)
    for i = 1, #s do
        local ch = s:sub(i, i)
        local dy = floor(sin(tiempo * 2.5 + i * 0.8) * 1.5)
        texto(ch, x + t, y + dy + t, t, C.negro, 0.7)
        texto(ch, x, y + dy, t, cols[(i - 1) % #cols + 1])
        x = x + textoAncho(ch, t) + t
    end
end

function Dibujo.fondoMenu()
    lg.setColor(1, 1, 1, 1)
    lg.draw(ARTE.fondos[1], 0, 0)
    lote:clear()
    ambienteLote(1)
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
end

function Dibujo.titulo()
    Dibujo.fondoMenu()
    tituloGrande("NEVABOT", 8, 4)
    textoCentro("MAXIMOTO GAMES", 32, 1, C.hielo)
    -- dibujos: nevabot, una bola y enemigos
    lote:clear()
    local b = floor(sin(tiempo * 3) * 2)
    sprEsc("nb1", 4, 132 + b, 3)
    sprEsc("bola_diablo", 160, 150, 2)
    sprEsc("diablo1", 172, 124 + floor(sin(tiempo * 4 + 1) * 2), 2, true)
    sprEsc("tiro", 48, 152, 2)
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    panel(52, 42, 96, 112, C.cian, 0.9)
    for i, op in ipairs(OPCIONES) do
        local s = op
        local col = C.blanco
        if op == "SIN FIN" and not save.sinFin then s = "SIN FIN (CERRADO)"; col = C.gris end
        if op == "DIFICULTAD" then s = "< " .. DIFS[save.dif].nombre .. " >" end
        if op == "SONIDO" then s = save.sonido and "SONIDO: SI" or "SONIDO: NO" end
        if op == "MUSICA" then s = save.musica and "MUSICA: SI" or "MUSICA: NO" end
        local y = 48 + (i - 1) * 13
        if i == G.sel then
            lg.setColor(1, 0.9, 0.25, 0.22); lg.rectangle("fill", 55, y - 3, 90, 11)
            col = (col == C.gris) and C.gris or C.amarillo
        end
        textoCentro(s, y, 1, col)
    end
    -- textoCentro("RECORD " .. save.recordPts .. "   MONEDAS " .. save.monedas, 160, 1, C.amarillo)   (antes: se armaba en cada cuadro)
    if HUD.tRec ~= save.recordPts or HUD.tMon ~= save.monedas then   -- (2.0) solo cuando cambia
        HUD.tRec, HUD.tMon = save.recordPts, save.monedas
        HUD.tRecS = "RECORD " .. save.recordPts .. "   MONEDAS " .. save.monedas
    end
    textoCentro(HUD.tRecS, 160, 1, C.amarillo)
    local ayuda = (OPCIONES[G.sel] == "DIFICULTAD") and BOT.dif or BOT.elegir
    botones(ayuda, 188)
    -- texto("V2.0", W - 18, 2, 1, C.blanco)   -- (2.0) la version, chiquita   (antes)
    texto("V3.0", W - 18, 2, 1, C.rojo)   -- (3.0)
    Juego.V3.dibujarTrofeos(170)   -- (3.0) DOOMSDAY sobrevividos
end

-- (antes) Dibujo.zonas de 5 zonas
--[==[
function Dibujo.zonas()
    Dibujo.fondoMenu()
    lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("ELIGE ZONA", 6, 2, C.cian)
    lote:clear()
    for z = 1, 5 do
        local y = 24 + (z - 1) * 31
        sprEsc("plat" .. z, 14, y + 6, 2)
        if not Menu.zonaAbierta(z) then spr("candado", 18, y + 8) end
        spr("estrella", 150, y + 16)
    end
    for z = 1, 5 do
        local y = 24 + (z - 1) * 31
        local abierta = Menu.zonaAbierta(z)
        panel(8, y, 184, 28, (z == G.zonaSel) and C.amarillo or C.oscuro, 0.85)
    end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    for z = 1, 5 do
        local y = 24 + (z - 1) * 31
        local abierta = Menu.zonaAbierta(z)
        local col = abierta and ZONAS[z].col or C.gris
        texto("ZONA " .. z .. ": " .. ZONAS[z].nombre, 36, y + 5, 1, col)
        texto("PISOS " .. ((z - 1) * 10 + 1) .. " A " .. (z * 10), 36, y + 12, 1, abierta and C.blanco or C.oscuro)
        texto(abierta and ("JEFE: " .. JEFES[z].nombre) or "CERRADO", 36, y + 19, 1, abierta and C.rojo or C.gris)
        texto(Menu.estrellasZona(z) .. "/30", 159, y + 17, 1, C.amarillo)
    end
    botones(BOT.zonas, 188)
end
]==]

function Dibujo.zonas()
    Dibujo.fondoMenu()
    lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("ELIGE ZONA", 4, 2, C.cian)
    local paso, alto, y0 = 26, 24, 20
    for z = 1, NZONAS do
        local y = y0 + (z - 1) * paso
        panel(8, y, 184, alto, (z == G.zonaSel) and C.amarillo or C.oscuro, 0.85)
    end
    lote:clear()
    for z = 1, NZONAS do
        local y = y0 + (z - 1) * paso
        sprEsc("plat" .. z, 14, y + 4, 2)
        if not Menu.zonaAbierta(z) then spr("candado", 18, y + 6) end
        spr("estrella", 150, y + 13)
    end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    for z = 1, NZONAS do
        local y = y0 + (z - 1) * paso
        local abierta = Menu.zonaAbierta(z)
        local col = abierta and ZONAS[z].col or C.gris
        texto("ZONA " .. z .. ": " .. ZONAS[z].nombre, 36, y + 3, 1, col)
        texto("PISOS " .. ((z - 1) * 10 + 1) .. " A " .. (z * 10), 36, y + 10, 1, abierta and C.blanco or C.oscuro)
        local candado = (z == 6) and "VENCE A PLATILLO X" or "CERRADO"
        texto(abierta and ("JEFE: " .. JEFES[z].nombre) or candado, 36, y + 17, 1, abierta and C.rojo or C.gris)
        texto(Menu.estrellasZona(z) .. "/30", 159, y + 14, 1, C.amarillo)
        if z == 6 then texto("NUEVO!", 159, y + 3, 1, C.verde) end
    end
    botones(BOT.zonas, 188)
end
-- (antes) Dibujo.taller de 5 zonas
--[==[
function Dibujo.taller()
    lg.setColor(1, 1, 1, 1); lg.draw(ARTE.fondos[2], 0, 0)
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("TALLER DE NEVABOT", 4, 2, C.amarillo)
    lote:clear()
    spr("moneda1", 70, 20)
    for i, t in ipairs(TALLER) do
        local y = 31 + (i - 1) * 20
        spr(t.icono, 14 + floor((10 - Q[t.icono].w) / 2), y + 5 + floor((10 - Q[t.icono].h) / 2))
        local _, _, precio = Taller.info(i)
        if precio then spr("moneda1", 160, y + 6) end
    end
    for i = 1, #TALLER do
        panel(8, 31 + (i - 1) * 20, 184, 18, (i == G.tallerSel) and C.amarillo or C.oscuro, 0.88)
    end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    texto("MONEDAS: " .. save.monedas, 80, 21, 1, C.amarillo)
    for i, t in ipairs(TALLER) do
        local y = 31 + (i - 1) * 20
        local nv, mx, precio = Taller.info(i)
        texto(t.nombre, 30, y + 4, 1, (i == G.tallerSel) and C.amarillo or C.blanco)
        if t.consumible then
            texto("TIENES " .. nv .. " DE " .. mx, 30, y + 11, 1, C.cian)
        else
            for k = 1, mx do
                if k <= nv then lg.setColor(0.4, 0.95, 1, 1) else lg.setColor(0.25, 0.27, 0.36, 1) end
                lg.rectangle("fill", 30 + (k - 1) * 9, y + 11, 7, 3)
            end
        end
        if precio then
            texto(tostring(precio), 170, y + 7, 1, (save.monedas >= precio) and C.amarillo or C.rojo)
        else
            texto("MAX", 166, y + 7, 1, C.verde)
        end
    end
    panel(8, 152, 184, 26, C.cian, 0.9)
    local lin = envolver(TALLER[G.tallerSel].desc, 176)
    for k, l in ipairs(lin) do texto(l, 12, 156 + (k - 1) * 8, 1, C.blanco) end
    botones((G.tallerDesde == "juego") and BOT.tallerJ or BOT.tallerM, 188)
end
]==]

function Dibujo.taller()
    lg.setColor(1, 1, 1, 1); lg.draw(ARTE.fondos[2], 0, 0)
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("TALLER DE NEVABOT", 4, 2, C.amarillo)
    -- se ven 6 cosas a la vez; la lista baja con la seleccion
    local n, vis = #TALLER, 6
    local ini = clamp(G.tallerSel - 3, 1, max(1, n - vis + 1))
    local fin = min(n, ini + vis - 1)
    for i = ini, fin do
        panel(8, 31 + (i - ini) * 20, 184, 18, (i == G.tallerSel) and C.amarillo or C.oscuro, 0.88)
    end
    lote:clear()
    spr("moneda1", 70, 20)
    for i = ini, fin do
        local t = TALLER[i]
        local y = 31 + (i - ini) * 20
        spr(t.icono, 14 + floor((10 - Q[t.icono].w) / 2), y + 5 + floor((10 - Q[t.icono].h) / 2))
        local _, _, precio = Taller.info(i)
        if precio and Taller.bloqueada(i) then spr("candado", 163, y + 5)
        -- elseif precio then spr("moneda1", 160, y + 6) end   (antes)
        elseif precio then spr(t.doomsita and "doomsita" or "moneda1", 160, y + 5 + (t.doomsita and 0 or 1)) end   -- (3.0)
    end
    if (save.doomsita or 0) > 0 then spr("doomsita", 150, 20) end   -- (3.0) cuantas DOOMSITA tienes
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    -- texto("MONEDAS: " .. save.monedas, 80, 21, 1, C.amarillo)   (antes: se armaba en cada cuadro)
    texto(Juego.V3.txtMonedas(), 80, 21, 1, C.amarillo)   -- (3.0)
    if (save.doomsita or 0) > 0 then texto(Juego.V3.numero(save.doomsita), 157, 21, 1, C.rosa) end   -- (3.0) DOOMSITA
    if ini > 1 then textoCentro("+", 27, 1, C.cian) end
    if fin < n then textoCentro("+ MAS ABAJO +", 152 - 2, 1, C.cian) end
    for i = ini, fin do
        local t = TALLER[i]
        local y = 31 + (i - ini) * 20
        local nv, mx, precio = Taller.info(i)
        texto(t.nombre, 30, y + 4, 1, (i == G.tallerSel) and C.amarillo or C.blanco)
        if t.consumible then
            -- texto("TIENES " .. nv .. " DE " .. mx, 30, y + 11, 1, C.cian)   (antes: un texto nuevo en cada cuadro)
            texto(Juego.V3.txtTienes(nv, mx), 30, y + 11, 1, C.cian)   -- (3.0)
        elseif t.arma then
            if nv >= 1 then texto((save.arma == t.arma) and "LA ESTAS USANDO" or "ES TUYA. USA L Y R", 30, y + 11, 1, C.verde)
            elseif Taller.bloqueada(i) then texto("VENCE A " .. JEFES[t.jefe].nombre, 30, y + 11, 1, C.gris)
            else texto("ARMA NUEVA", 30, y + 11, 1, C.cian) end
        else
            for k = 1, mx do
                if k <= nv then lg.setColor(0.4, 0.95, 1, 1) else lg.setColor(0.25, 0.27, 0.36, 1) end
                lg.rectangle("fill", 30 + (k - 1) * 9, y + 11, 7, 3)
            end
        end
        if precio and Taller.bloqueada(i) then
            -- el candado ya se dibujo
        elseif precio and t.doomsita then   -- (3.0) se paga con DOOMSITA
            texto(Juego.V3.numero(precio), 170, y + 7, 1, ((save.doomsita or 0) >= precio) and C.rosa or C.rojo)
        elseif precio then
            -- texto(tostring(precio), 170, y + 7, 1, (save.monedas >= precio) and C.amarillo or C.rojo)   (antes)
            texto(Juego.V3.numero(precio), 170, y + 7, 1, (save.monedas >= precio) and C.amarillo or C.rojo)   -- (3.0) texto guardado
        else
            texto(t.arma and "SI" or "MAX", t.arma and 170 or 166, y + 7, 1, C.verde)
        end
    end
    panel(8, 156, 184, 26, C.cian, 0.9)
    local lin = envolver(TALLER[G.tallerSel].desc, 176)
    for k, l in ipairs(lin) do texto(l, 12, 160 + (k - 1) * 8, 1, C.blanco) end
    botones((G.tallerDesde == "juego") and BOT.tallerJ or BOT.tallerM, 189)
end
-- (antes) Dibujo.estrellas de 5 zonas
--[==[
function Dibujo.estrellas()
    Dibujo.fondoMenu()
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("ESTRELLAS", 4, 2, C.amarillo)
    local total = 0
    for i = 1, 50 do total = total + save.est[i] end
    textoCentro("TOTAL " .. total .. " DE 150   SIN FIN: PISO " .. save.recordSF, 20, 1, C.blanco)
    for z = 1, 5 do
        local y = 30 + (z - 1) * 30
        panel(6, y, 188, 27, ZONAS[z].col, 0.8)
        texto(ZONAS[z].nombre, 10, y + 3, 1, ZONAS[z].col)
        for k = 1, 10 do
            local piso = (z - 1) * 10 + k
            local x = 10 + (k - 1) * 18
            texto(tostring(piso), x + 8 - textoAncho(tostring(piso)) / 2, y + 11, 1, (piso <= save.maxPiso) and C.blanco or C.oscuro)
            for s = 1, 3 do
                if s <= save.est[piso] then lg.setColor(1, 0.9, 0.25, 1) else lg.setColor(0.25, 0.27, 0.36, 1) end
                lg.rectangle("fill", x + 3 + (s - 1) * 4, y + 19, 3, 3)
            end
        end
    end
    botones(BOT.atras, 188)
end
]==]

function Dibujo.estrellas()
    Dibujo.fondoMenu()
    lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 0, 0, W, H)
    textoCentroSombra("ESTRELLAS", 4, 2, C.amarillo)
    local total = 0
    for i = 1, NPISOS do total = total + save.est[i] end
    textoCentro("TOTAL " .. total .. " DE " .. (NPISOS * 3) .. "   SIN FIN: PISO " .. save.recordSF, 20, 1, C.blanco)
    for z = 1, NZONAS do
        local y = 28 + (z - 1) * 26
        panel(6, y, 188, 24, ZONAS[z].col, 0.8)
        texto(ZONAS[z].nombre, 10, y + 3, 1, ZONAS[z].col)
        for k = 1, 10 do
            local piso = (z - 1) * 10 + k
            local x = 10 + (k - 1) * 18
            texto(tostring(piso), x + 8 - textoAncho(tostring(piso)) / 2, y + 10, 1, (piso <= save.maxPiso) and C.blanco or C.oscuro)
            for s = 1, 3 do
                if s <= save.est[piso] then lg.setColor(1, 0.9, 0.25, 1) else lg.setColor(0.25, 0.27, 0.36, 1) end
                lg.rectangle("fill", x + 3 + (s - 1) * 4, y + 17, 3, 3)
            end
        end
    end
    botones(BOT.atras, 188)
end
-- (antes) Dibujo.final de 5 zonas
--[==[
function Dibujo.final()
    lg.setColor(1, 1, 1, 1); lg.draw(ARTE.fondos[1], 0, 0)
    lote:clear()
    ambienteLote(1)
    local b = floor(abs(sin(G.finT * 5)) * 6)
    sprEsc("nb1", 82, 120 - b, 3)
    for k = 1, 5 do spr("estrella", 30 + k * 22, 104 + floor(sin(G.finT * 3 + k) * 3)) end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    tituloGrande("LO LOGRASTE!", 20, 2)
    textoCentroSombra("NEVABOT VENCIO A LOS 5 JEFES", 46, 1, C.blanco)
    textoCentroSombra("Y EL INVIERNO VOLVIO A SER FELIZ", 56, 1, C.blanco)
    textoCentroSombra("PUNTOS " .. G.puntos, 72, 1, C.amarillo)
    textoCentroSombra("MODO SIN FIN ABIERTO", 84, 1, C.verde)
    if G.finT > 2 then botones(BOT.menuA, 188) end
end
]==]

function Dibujo.final()
    lg.setColor(1, 1, 1, 1); lg.draw(ARTE.fondos[(G.finVar == 2) and 6 or 1], 0, 0)
    lote:clear()
    ambienteLote((G.finVar == 2) and 6 or 1)
    local b = floor(abs(sin(G.finT * 5)) * 6)
    sprEsc("nb1", 82, 120 - b, 3)
    for k = 1, 5 do spr("estrella", 30 + k * 22, 104 + floor(sin(G.finT * 3 + k) * 3)) end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    tituloGrande("LO LOGRASTE!", 20, 2)
    if G.finVar == 2 then
        textoCentroSombra("NEVABOT VENCIO A CRISTALON", 46, 1, C.blanco)
        textoCentroSombra("Y LA CUEVA BRILLA OTRA VEZ", 56, 1, C.blanco)
        textoCentroSombra("PUNTOS " .. G.puntos, 72, 1, C.amarillo)
        textoCentroSombra("ERES UN CAMPEON DE LA NIEVE!", 84, 1, C.verde)
    else
        textoCentroSombra("NEVABOT VENCIO A LOS 5 JEFES", 46, 1, C.blanco)
        textoCentroSombra("Y EL INVIERNO VOLVIO A SER FELIZ", 56, 1, C.blanco)
        textoCentroSombra("PUNTOS " .. G.puntos, 72, 1, C.amarillo)
        textoCentroSombra("MODO SIN FIN ABIERTO", 84, 1, C.verde)
        textoCentroSombra("ZONA NUEVA: CUEVA DE CRISTAL!", 94, 1, C.cian)
    end
    if G.finT > 2 then botones(BOT.menuA, 188) end
end
function Dibujo.aviso()
    if not G.aviso then return end
    local s = G.aviso.txt
    local w = textoAncho(s) + 8
    local x = floor((W - w) / 2)
    lg.setColor(0, 0, 0, 0.8); lg.rectangle("fill", x, 172, w, 11)
    texto(s, x + 4, 175, 1, G.aviso.col)
end

function love.draw()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    local f = Dibujo[G.estado]
    if f then f() end
    Dibujo.aviso()
    lg.setCanvas()
    lg.clear(0, 0, 0, 1)
    lg.setColor(1, 1, 1, 1)
    lg.draw(canvas, offX, offY, 0, escala, escala)
end

-- =====================================================================
-- (2.0) ACTUALIZACION 2.0: DOBLE SALTO, ENEMIGO DORADO, POCION MONEDAS X2,
-- GRITOS DE COMBO y musica que se prepara sin trabar el juego
-- (se envuelven las funciones de antes: X.base = F; function F(...) ... end)
-- =====================================================================
G.dobleT = 0; G.gritoT = 0; G.gritoTxt = ""
Juego.GRITOS = {[3] = "GENIAL!", [4] = "INCREIBLE!", [5] = "FANTASTICO!", [6] = "SUPER NEVABOT!"}

-- BOTAS RESORTE: en el aire, A otra vez = un segundo salto (uno por salto)
Jugador.saltarBase = Jugador.saltar
function Jugador.saltar()
    if not P.muerto and P.globoT <= 0 and not P.suelo and P.coyote <= 0 and (save.resorte or 0) >= 1 and not P.dobleUsado then
        P.dobleUsado = true
        P.vy = SALTO * 0.9; P.vioA = false; P.bufSalto = 0
        sonar(SFX.salto, 1.35)
        estallido(P.x + 4, P.y + P.h, 6, 1, 1, 1, 40, 0.3)
        return
    end
    Jugador.saltarBase()
end
Jugador.actualizarBase = Jugador.actualizar
function Jugador.actualizar(dt)
    Jugador.actualizarBase(dt)
    if P.suelo or P.globoT > 0 then P.dobleUsado = false end
end

-- ENEMIGO DORADO: a veces uno de los enemigos del piso brilla de oro y suelta 5 monedas
Ene.nuevoBase = Ene.nuevo
function Ene.nuevo(tipo, x, y, minion)
    local e = Ene.nuevoBase(tipo, x, y, minion)
    if e then e.dorado = false end
    return e
end
Juego.ponerEnemigosBase = Juego.ponerEnemigos
function Juego.ponerEnemigos(n)
    Juego.ponerEnemigosBase(n)
    if rnd() < 0.35 then
        local k = rnd(1, #ENE)
        for i = 0, #ENE - 1 do
            local e = ENE[(k + i - 1) % #ENE + 1]
            if e.activo and not e.minion then e.dorado = true; break end
        end
    end
end
function Juego.premioDorado(e)
    if not e.dorado then return end
    e.dorado = false
    for i = 1, 5 do Juego.premio("moneda", e.x + i, e.y) end
    textoFlotante("DORADO! +5", e.x + 5, e.y - 20, C.amarillo)
    estallido(e.x + 5, e.y + 5, 14, 1, 0.85, 0.25, 80, 0.6)
    sonar(SFX.letra, 1.2)
end
Ene.actualizarBase = Ene.actualizar
function Ene.actualizar(e, dt)
    Ene.actualizarBase(e, dt)
    if e.dorado and e.activo and rnd() < 0.1 then   -- brillitos dorados
        particula(e.x + rnd() * e.w, e.y + rnd() * e.h, 0, -12, 0.4, 1, 0.9, 0.3, 0, 1)
    end
end

-- golpes de bola: premio dorado y GRITOS de combo
Ene.golpearBase = Ene.golpear
function Ene.golpear(f, fuente, dir)
    Ene.golpearBase(f, fuente, dir)
    Juego.premioDorado(f)
    local c = fuente.combo
    if c >= 3 then
        G.gritoTxt = Juego.GRITOS[min(c, 6)]; G.gritoT = 1.3
        if c >= 4 then G.flash = max(G.flash, 0.12) end
    end
end
Bola.romperBase = Bola.romper
function Bola.romper(e)
    Bola.romperBase(e)
    Juego.premioDorado(e)
end

-- POCION MONEDAS X2
Juego.recogerBase = Juego.recoger
function Juego.recoger(p)
    local moneda = p.tipo == "moneda"
    Juego.recogerBase(p)
    if moneda and G.dobleT > 0 then
        save.monedas = min(999999, save.monedas + 1)
        G.monedasRun = G.monedasRun + 1
    end
end
Juego.actualizarBase = Juego.actualizar
function Juego.actualizar(dt)
    Juego.actualizarBase(dt)
    G.dobleT = max(0, G.dobleT - dt)
    G.gritoT = max(0, G.gritoT - dt)
end
Juego.cargarPisoBase = Juego.cargarPiso
function Juego.cargarPiso(n)
    G.dobleT = 0; G.gritoT = 0
    Juego.cargarPisoBase(n)
end
Dibujo.juegoBase = Dibujo.juego
function Dibujo.juego()
    Dibujo.juegoBase()
    if G.gritoT > 0 and G.fase ~= "resultado" then
        local col = ARTE.colsTitulo[floor(tiempo * 12) % #ARTE.colsTitulo + 1]
        if G.gritoTxt == "SUPER NEVABOT!" or G.gritoTxt == "FANTASTICO!" then col = (floor(tiempo * 12) % 2 == 0) and C.amarillo or C.naranja end
        textoCentroSombra(G.gritoTxt, 30 - floor(max(0, G.gritoT - 1.1) * 20), 2, col)
    end
end

-- MUSICA: antes cada cancion se armaba de golpe la primera vez que sonaba (la consola se trababa
-- un ratito al entrar a una zona nueva). Ahora, mientras estas en los menus, se arman poquito a poco.
function MUS.armarPoco(p)
    return coroutine.create(function()
        local sr = 16000
        local spp = floor(sr * 60 / p.bpm / 4)
        local n = spp * #p.mel
        local sd = love.sound.newSoundData(n, sr, 16, 1)
        local i, ph1, ph2 = 0, 0, 0
        for s = 1, #p.mel do
            local m = p.mel[s]
            local b = p.bajo[floor((s - 1) / 4) + 1] or 0
            local f1 = (m > 0) and (440 * 2 ^ ((m - 69) / 12) / sr) or 0
            local f2 = (b > 0) and (440 * 2 ^ ((b - 69) / 12) / sr) or 0
            for k = 0, spp - 1 do
                local env = 1 - k / spp * 0.75
                local v = 0
                if f1 > 0 then ph1 = (ph1 + f1) % 1; v = ((ph1 < 0.3) and 0.3 or -0.3) * env end
                if f2 > 0 then ph2 = (ph2 + f2) % 1; v = v + (abs(ph2 * 4 - 2) - 1) * 0.34 end
                if s % 2 == 1 and k < spp * 0.12 then v = v + (rnd() * 2 - 1) * 0.05 end
                sd:setSample(i, v * p.vol)
                i = i + 1
            end
            if s % 2 == 0 then coroutine.yield() end   -- un pedacito por cuadro
        end
        local src = love.audio.newSource(sd, "static")
        src:setLooping(true)
        return src
    end)
end
MUS.ORDEN = {"z1", "taller", "jefe", "z2", "z3", "z4", "z5", "z6"}
MUS.precargaI = 1
function MUS.precargar()
    if MUS.co then
        local ok, src = coroutine.resume(MUS.co)
        if not ok then MUS.co = nil; return end
        if coroutine.status(MUS.co) == "dead" then
            if src and not MUS.fuentes[MUS.coNombre] then MUS.fuentes[MUS.coNombre] = src end
            MUS.co = nil
        end
        return
    end
    while MUS.precargaI <= #MUS.ORDEN do
        local nombre = MUS.ORDEN[MUS.precargaI]
        MUS.precargaI = MUS.precargaI + 1
        if not MUS.fuentes[nombre] and PISTAS[nombre] then
            MUS.co = MUS.armarPoco(PISTAS[nombre]); MUS.coNombre = nombre
            return
        end
    end
end
-- se avanza en los menus (titulo, zonas, taller, estrellas), donde un cuadro mas lento no se nota
Juego.actualizarAmbienteBase = Juego.actualizarAmbiente
function Juego.actualizarAmbiente(dt)
    Juego.actualizarAmbienteBase(dt)
    local e = G.estado
    if save and save.musica and (e == "titulo" or e == "zonas" or e == "taller" or e == "estrellas") then MUS.precargar() end
end

-- =====================================================================
-- (3.0) ACTUALIZACION 3.0: DOOMSDAY (LA GRAN VENTISCA con el YETI ROBOT), POCION SUPER NIEVE,
-- PISO DORADO, PARAGUAS y TREBOL DORADO en el TALLER, SKINS de NEVABOT y TROFEOS
-- (todo vive en Juego.V3; se envuelven las funciones de antes: X.base = F; function F(...) ... end)
-- =====================================================================
Juego.V3 = {
    DURA = 45,                              -- segundos que dura el DOOMSDAY
    pisosSin = 0,                           -- pisos desde el ultimo DOOMSDAY
    forzar = false,                         -- (para probarlo)
    dd = nil,                               -- el DOOMSDAY que esta pasando
    CARAM = {}, RAFAGAS = {},               -- carambanos y rafagas de nieve (piscinas fijas: sin basura)
    BOLAG = {activo = false, x = 0, y = 0, w = 14, h = 14, vx = 0},
    YETI = {activo = false, x = 0, y = 0, w = 16, h = 17, vx = 0, vy = 0, suelo = false, ignorarT = 0, ignorarY = -1},
    superT = 0, paraguasUsado = false, gano = 0, ganoTxt = "", ganoTxt2 = nil,
    skinsVistas = nil, skinT = 0,
    TXT_NUM = {}, TXT_TROFEO = {}, TXT_SKIN = {}, cache = {},
    -- (3.0) DOOMSITA y ESCENAS DE CINE
    CRIS = {}, nCris = 0, cine = nil,
    -- (3.0) ronda 2: COPO DORADO, ESTELA, LOGROS y textos guardados
    COPO = {activo = false, x = 0, y = 0, w = 9, h = 9, t = 0, vx = 0, y0 = 0}, ESTELA = {}, estelaT = 0,
    logrosVistos = nil, TXT_TIENES = {},
    AZUL = {0.12, 0.3, 0.78}, AZUL_CLA = {0.35, 0.6, 1}, AZUL_OSC = {0.05, 0.11, 0.32}, METAL = {0.72, 0.76, 0.84},
    DICE_INI = {{"JA JA JA JA!", "SOY EL REY DEL FIN!"}, {"HA LLEGADO EL", "DOOMSDAY!"}, {"TE VOY A CONGELAR", "PARA SIEMPRE!"}},
    DICE_FIN = {{"NOOOO!", "NO PUEDE SER!"}, {"UN MUNECO DE NIEVE", "ME GANO..."}, {"VOLVERE EN EL", "OTRO DOOMSDAY!"}},
}
local V3 = Juego.V3
for i = 1, 10 do V3.CRIS[i] = {activo = false, x = 0, y = 0, w = 5, h = 6, vy = 0, quieto = false, vida = 0} end   -- (3.0)
for i = 1, 8 do V3.CARAM[i] = {activo = false, x = 0, y = 0, w = 3, h = 6, vy = 0, espera = 0} end
for i = 1, 30 do V3.RAFAGAS[i] = {x = rnd() * W, y = TOP + rnd() * (H - TOP), v = 120 + rnd() * 80, l = 3 + rnd(0, 5)} end

-- SKINS (colores de NEVABOT). Se cambian en la PAUSA. Cada una se abre con un reto.
V3.SKINS = {
    {nombre = "CLASICO",  col = {1, 1, 1},       pista = "",                       abierta = function() return true end},
    {nombre = "MENTA",    col = {0.6, 1, 0.75},  pista = "LLEGA AL PISO 10",       abierta = function() return save.maxPiso >= 10 end},
    {nombre = "FUEGO",    col = {1, 0.6, 0.45},  pista = "VENCE A UN JEFE",        abierta = function() return save.jefes[1] == true end},
    {nombre = "NOCHE",    col = {0.6, 0.6, 0.9}, pista = "LLEGA AL PISO 30",       abierta = function() return save.maxPiso >= 30 end},
    {nombre = "ORO",      col = {1, 0.85, 0.35}, pista = "TERMINA EL JUEGO",       abierta = function() return (save.finales or 0) >= 1 end},
    {nombre = "DOOMSDAY", doom = true,           pista = "SOBREVIVE A 1 DOOMSDAY", abierta = function() return (save.doomsday or 0) >= 1 end},
    {nombre = "ARCOIRIS", arcoiris = true,       pista = "SOBREVIVE A 3 DOOMSDAY", abierta = function() return (save.doomsday or 0) >= 3 end},
}
V3.ARCO = {{1, 0.4, 0.4}, {1, 0.7, 0.3}, {1, 0.95, 0.4}, {0.5, 1, 0.5}, {0.5, 0.75, 1}, {0.8, 0.55, 1}}
-- (3.0) SKIN REY AZUL: viene con la CAPA DOOMSDAY (al final: las skins guardadas no se mueven)
V3.SKINS[#V3.SKINS + 1] = {nombre = "REY AZUL", col = {0.45, 0.65, 1}, pista = "COMPRA LA CAPA DOOMSDAY", abierta = function() return (save.capa or 0) >= 1 end}

-- TALLER: 2 cosas nuevas (al final: los guardados viejos no se mueven)
TALLER[#TALLER + 1] = {id = "paraguas", nombre = "PARAGUAS", desc = "UN GOLPE DEL DOOMSDAY NO TE HACE NADA (UNO POR PISO)", precios = {60}, icono = "paraguas"}
TALLER[#TALLER + 1] = {id = "trebol", nombre = "TREBOL DORADO", desc = "SALEN MAS ENEMIGOS DORADOS (DAN 5 MONEDAS)", precios = {40, 90}, icono = "trebol"}
-- (3.0) CAPA DOOMSDAY: solo se compra con DOOMSITA (el cristal del DOOMSDAY)
TALLER[#TALLER + 1] = {id = "imands", nombre = "IMAN DOOMSITA", desc = "LA DOOMSITA CERCANA VUELA HACIA TI", precios = {50, 120}, icono = "imands"}   -- (3.0)
TALLER[#TALLER + 1] = {id = "capa", nombre = "CAPA DOOMSDAY", desc = "SOLO CON DOOMSITA: TUS TIROS CONGELAN EL DOBLE Y TE DA LA SKIN REY AZUL", precios = {12}, icono = "capa", doomsita = true}
-- POCION nueva: SUPER NIEVE (un tiro y el enemigo queda hecho bola)
POCIONES[#POCIONES + 1] = {nombre = "SUPER NIEVE!", col = "m", c = C.rosa}
NOM.pocion[#POCIONES] = "pocion" .. #POCIONES
V3.POCION = #POCIONES
-- la PAUSA tiene una opcion nueva: SKIN
table.insert(PAUSA_OPS, 3, "SKIN")

-- dibujos nuevos: YETI ROBOT, carambano, bola gigante y los iconos del taller
V3.defsBase = ARTE.defs
function ARTE.defs()
    local D = V3.defsBase()
    local function yeti(p1, p2)
        return {"....wwwwwwww....", "...wwwwwwwwww...", "..wwGGGGGGGGww..", "..wwGrrGGrrGww..", "..wwGGGGGGGGww..",
            "..wwwwkkkkwwww..", ".gwwwwwwwwwwwwg.", "ggwwwwwwwwwwwwgg", "gGwwwWWWWWWwwwGg", "gGwwWWccccWWwwGg",
            "gGwwWWccccWWwwGg", "ggwwWWWWWWWWwwgg", ".gwwwwwwwwwwwwg.", "..wwwwwwwwwwww..", p1, p2, "..GGGG....GGGG.."}
    end
    D[#D + 1] = {id = "yeti1", filas = yeti("..wwww....wwww..", "..gggg....gggg.."), blanco = true}
    D[#D + 1] = {id = "yeti2", filas = yeti("...wwww..wwww...", "...gggg..gggg..."), blanco = true}
    D[#D + 1] = {id = "carambano", filas = {"WWW", "WcW", "WcW", ".c.", ".c.", ".W."}}
    D[#D + 1] = {id = "bolaGig", w = 14, h = 14, pix = function(x, y)
        if not circ(x, y, 6.5, 6.5, 6.8) then return nil end
        if circ(x, y, 4.5, 4.5, 3.6) then return "w" end
        return ((x + y) > 15) and "g" or "W"
    end}
    D[#D + 1] = {id = "paraguas", filas = {"..rrr..", ".rrrrr.", "rrrrrrr", "...g...", "...g...", "...g...", ".g.g..."}}
    D[#D + 1] = {id = "trebol", filas = {".v.v.", "vvvvv", ".vvv.", "..V..", "..V.."}}
    -- (3.0) DOOMSITA (cristal rojo y morado) y la CAPA DOOMSDAY
    D[#D + 1] = {id = "doomsita", filas = {"..w..", ".mrp.", "mrrpp", "rrRPp", ".RRP.", "..P.."}}
    D[#D + 1] = {id = "capa", filas = {".yyyyy.", "bbbbbbb", "bBbbbBb", "bBbrbBb", "bBbbbBb", "bbBbBbb", "b.b.b.b"}}
    -- (3.0) COPO DORADO y el IMAN DOOMSITA
    D[#D + 1] = {id = "copoOro", filas = {"....y....", ".y..y..y.", "..y.y.y..", "...yYy...", "yyyYwYyyy", "...yYy...", "..y.y.y..", ".y..y..y.", "....y...."}}
    D[#D + 1] = {id = "imands", filas = {"r...r", "r...r", "r...r", "rr.rr", ".rmr.", "..m.."}}
    return D
end

-- ---------------------------------------------------------------- el DOOMSDAY
function V3.empezarDoom()
    if V3.dd then return end
    -- V3.dd = {t = V3.DURA, intro = 2.8, caramT = 3, bolaT = 6, viento = 1, vientoT = 7, yeti = false, bip = 6, sirena = false, fase = "cuenta"}   (antes)
    V3.dd = {t = V3.DURA, intro = 0, caramT = 2, bolaT = 5, viento = 1, vientoT = 7, yeti = false, bip = 6, sirena = false, fase = "cuenta"}   -- (3.0) el cine reemplaza el letrero
    V3.pisosSin = 0
    for i = 1, #V3.CARAM do V3.CARAM[i].activo = false end
    V3.BOLAG.activo = false; V3.YETI.activo = false
    G.introTxt = "!! DOOMSDAY !!"
end
function V3.acabarDoom()
    V3.dd = nil
    V3.cine = nil   -- (3.0)
    for i = 1, #V3.CARAM do V3.CARAM[i].activo = false end
    V3.BOLAG.activo = false
    if V3.YETI.activo then   -- el YETI se va
        V3.YETI.activo = false
        estallido(V3.YETI.x + 8, V3.YETI.y + 8, 16, 1, 1, 1, 80, 0.6)
    end
end

-- un golpe del DOOMSDAY (el PARAGUAS aguanta uno por piso)
function V3.golpe()
    if P.muerto or P.inv > 0 or P.escudoT > 0 or P.globoT > 0 then return end
    if (save.paraguas or 0) >= 1 and not V3.paraguasUsado then
        V3.paraguasUsado = true
        P.inv = 1.2
        textoFlotante("PARAGUAS!", P.x + 4, P.y - 10, C.rojo)
        sonar(SFX.rebote)
        estallido(P.x + 4, P.y, 8, 1, 0.4, 0.4, 50, 0.4)
        return
    end
    Jugador.herir()
end

function V3.ganarDoom()
    -- local rey = V3.dd and V3.dd.fase == "rey"   (antes)
    local rey = V3.dd and (V3.dd.fase == "rey" or V3.dd.fase == "fin")   -- (3.0) fin: la escena de cine del final
    V3.acabarDoom()
    save.doomsday = min(9999, (save.doomsday or 0) + 1)
    local mon = rey and 100 or 50     -- venciste al REY DEL FIN: premio todavia mas grande
    save.monedas = min(999999, save.monedas + mon)
    G.monedasRun = G.monedasRun + mon
    Juego.puntos(rey and 50000 or 20000)
    G.vidas = min(9, G.vidas + (rey and 2 or 1))
    G.lluvia = G.lluvia + 12          -- y llueven premios
    V3.ganoRey = rey
    V3.ganoTxt = rey and "+100 MONEDAS  +2 VIDAS" or "+50 MONEDAS  +1 VIDA"
    -- V3.ganoTxt2 = (save.doomsday == 1) and "NUEVA SKIN: DOOMSDAY! (EN PAUSA)" or nil   (antes)
    -- (3.0) el REY DEL FIN tambien suelta DOOMSITA: 3 al instante (y los que cayeron al piso)
    local ds = rey and 3 or 1
    save.doomsita = min(99999, (save.doomsita or 0) + ds)
    save.dsTotal = min(9999999, (save.dsTotal or 0) + ds)   -- (3.0) LOGROS
    V3.ganoTxt2 = (save.doomsday == 1) and ("+" .. ds .. " DOOMSITA Y SKIN DOOMSDAY!") or ("+" .. ds .. " DOOMSITA (TIENES " .. save.doomsita .. ")")
    V3.gano = 4.5
    sonar(SFX.vida)
    G.flash = 0.3; G.temblor = 0.25
    estallido(P.x + 4, P.y + 4, 24, 1, 0.9, 0.3, 100, 0.8)
    guardar()
end

function V3.actualizarDoom(dt)
    local d = V3.dd
    if G.fase == "intro" then return end
    G.tPiso = max(0, G.tPiso - dt)     -- el NUBARRON no sale durante el DOOMSDAY
    -- if not d.sirena then d.sirena = true; sonar(V3.sirena); G.temblor = 0.4 end   (antes)
    if not d.sirena then d.sirena = true; sonar(V3.sirena); G.temblor = 0.4; V3.empezarCine("ini"); return end   -- (3.0) ESCENA DE CINE
    if d.intro > 0 then d.intro = d.intro - dt; return end
    if d.fase == "cuenta" then d.t = d.t - dt end
    if G.temblor < 0.04 and rnd() < 0.02 then G.temblor = 0.1 end   -- sacudidas suaves
    local n = math.ceil(d.t)
    if n < d.bip and n <= 5 then d.bip = n; sonar(SFX.alerta) end
    if d.fase == "cuenta" and d.t <= 0 then V3.llegaRey() end
    -- la VENTISCA empuja (y cambia de lado)
    d.vientoT = d.vientoT - dt
    if d.vientoT <= 0 then d.vientoT = 6 + rnd() * 3; d.viento = -d.viento; avisar((d.viento > 0) and "EL VIENTO SOPLA -->" or "<-- EL VIENTO SOPLA", C.hielo, 1.5) end
    if not P.muerto and P.globoT <= 0 then moverX(P, d.viento * 24 * dt) end
    -- CARAMBANOS (con el REY DEL FIN, los avienta el)
    if d.fase == "rey" then V3.actualizarRey(dt); if not V3.dd then return end end
    d.caramT = d.caramT - dt
    if d.caramT <= 0 and d.fase == "cuenta" then
        d.caramT = (d.t < 15) and (0.7 + rnd() * 0.4) or (1 + rnd() * 0.6)
        for i = 1, #V3.CARAM do
            local c = V3.CARAM[i]
            if not c.activo then
                c.activo = true
                c.x = (rnd() < 0.4) and clamp(P.x + 3 + rnd(-16, 16), XMIN + 2, XMAX - 5) or (XMIN + 4 + rnd() * (XMAX - XMIN - 10))
                c.y = TOP + 1; c.vy = 0; c.espera = 0.9
                break
            end
        end
    end
    for i = 1, #V3.CARAM do
        local c = V3.CARAM[i]
        if c.activo then
            if c.espera > 0 then c.espera = c.espera - dt
            else
                local pie0 = c.y + c.h
                c.vy = min(260, c.vy + 420 * dt)
                c.y = c.y + c.vy * dt
                local pie = c.y + c.h
                local roto = pie >= SUELO
                if not roto then
                    for k = 1, NTOPES do
                        local top = TOPES[k]
                        if top > pie0 and top <= pie and tileEn(c.x + 1, top) then roto = true; break end
                    end
                end
                if not roto and solapan(c, P) then V3.golpe(); roto = true
                -- elseif roto and rnd() < 0.3 then V3.soltarCristal(c.x, c.y) end   -- (3.0) a veces sale DOOMSITA   (antes)
                elseif roto and rnd() < 0.3 then V3.soltarCristal(c.x, c.y)
                elseif roto and rnd() < 0.3 then Juego.premio("meteoro", c.x, c.y - 4) end   -- (4.0) o un PEDAZO DE PLANETA
                if roto then
                    c.activo = false
                    estallido(c.x + 1, c.y + c.h, 6, 0.75, 0.95, 1, 50, 0.35)
                    sonar(SFX.nieve, 1.4)
                end
            end
        end
    end
    -- BOLAS DE NIEVE GIGANTES por el piso de abajo
    local b = V3.BOLAG
    d.bolaT = d.bolaT - dt
    if not b.activo and d.bolaT <= 0 and d.fase == "cuenta" then
        d.bolaT = 6 + rnd() * 3
        b.activo = true; b.aviso = 1.2
        local izq = rnd() < 0.5
        b.x = izq and (XMIN - 14) or XMAX; b.y = SUELO - b.h; b.vx = izq and 80 or -80; b.giro = 0
    end
    if b.activo then
        if b.aviso > 0 then b.aviso = b.aviso - dt
        else
            b.x = b.x + b.vx * dt; b.giro = b.giro + b.vx * dt * 0.15
            if solapan(b, P) then V3.golpe() end
            if b.x < XMIN - 20 or b.x > XMAX + 6 then b.activo = false end
        end
    end
    -- el YETI ROBOT llega cuando faltan 25 segundos
    if not d.yeti and d.t <= 25 then
        d.yeti = true
        local Y = V3.YETI
        Y.activo = true; Y.hp = 12; Y.hpMax = 12; Y.x = clamp(200 - P.x - 8, XMIN, XMAX - Y.w); Y.y = TOP; Y.vx = 0; Y.vy = 0
        Y.suelo = false; Y.saltoT = 3; Y.flash = 0; Y.t = 0; Y.ignorarT = 0
        avisar("CUIDADO! LLEGO EL YETI ROBOT", C.rojo, 2.2)
        sonar(SFX.jefeGolpe)
    end
    V3.actualizarYeti(dt)
end

function V3.actualizarYeti(dt)
    local Y = V3.YETI
    if not Y.activo then return end
    Y.t = Y.t + dt; Y.flash = max(0, Y.flash - dt); Y.ignorarT = Y.ignorarT - dt
    if Y.suelo then
        local dir = (P.x + 4 > Y.x + 8) and 1 or -1
        moverX(Y, dir * 22 * dt)
        Y.dir = dir
        Y.saltoT = Y.saltoT - dt
        if Y.saltoT <= 0 then Y.saltoT = 3 + rnd() * 1.5; Y.vy = -190; Y.suelo = false end
    end
    if caer(Y, dt) then   -- aterrizo: la tierra tiembla
        G.temblor = 0.25
        sonar(SFX.explota, 0.7)
        estallido(Y.x + 8, Y.y + Y.h, 10, 1, 1, 1, 60, 0.4)
    end
    if solapan(Y, P) then V3.golpe() end
    -- tus tiros y tus bolas le pegan
    for i = 1, #TIROS do
        local t = TIROS[i]
        if t.activo and solapan(t, Y) then
            t.activo = false
            Y.hp = Y.hp - 0.35 * (t.poder or 1); Y.flash = 0.08
            estallido(t.x + 2, t.y + 2, 3, 1, 1, 1, 30, 0.25)
            sonar(SFX.nieve, 0.8)
        end
    end
    for i = 1, #ENE do
        local e = ENE[i]
        if e.activo and e.estado == "rodando" and solapan(e, Y) then
            Y.hp = Y.hp - 4 - (e.combo or 0); Y.flash = 0.2
            sonar(SFX.jefeGolpe)
            Bola.romper(e)
        end
    end
    if Y.hp <= 0 then
        Y.activo = false
        for i = 1, 10 do Juego.premio("moneda", Y.x + i, Y.y + 4) end
        Juego.puntos(10000, Y.x + 8, Y.y - 6)
        textoFlotante("YETI VENCIDO!", Y.x + 8, Y.y - 14, C.amarillo)
        save.yetis = min(9999999, (save.yetis or 0) + 1)   -- (3.0) LOGROS
        estallido(Y.x + 8, Y.y + 8, 30, 1, 1, 1, 110, 0.8)
        G.temblor = 0.3; G.flash = 0.2
        sonar(SFX.explota)
    end
end

-- ---------------------------------------------------------------- EL REY DEL FIN (jefe final del DOOMSDAY)
-- un robot rey gigante de metal morado oscuro, con corona dorada de picos y ojos rojos.   (antes)
-- (3.0) ahora con TRAJE AZUL: armadura azul con detalles de metal plateado, corona dorada y ojos rojos.
-- Baja al final de la cuenta, flota de lado a lado y suelta bombas de hielo. Tus tiros y tus
-- bolas le pegan; y si aguantas 25 segundos se cansa y se va derrotado.
function V3.llegaRey()
    local d = V3.dd
    d.fase = "rey"
    d.rey = {cx = 100, x = 87, y = -40, w = 26, h = 32, hp = 30, hpMax = 30, t = 0, tiro = 2, flash = 0}
    if V3.YETI.activo then   -- el YETI se va corriendo
        V3.YETI.activo = false
        estallido(V3.YETI.x + 8, V3.YETI.y + 8, 16, 1, 1, 1, 80, 0.6)
    end
    V3.BOLAG.activo = false
    avisar("BAJO EL REY DEL FIN! DISPARALE", C.azul, 2.5)   -- (3.0) traje azul (antes C.morado)
    sonar(V3.sirena)
    G.temblor = 0.4
end
function V3.actualizarRey(dt)
    local R = V3.dd.rey
    R.t = R.t + dt
    R.flash = max(0, R.flash - dt)
    R.y = R.y + (38 - R.y) * min(1, dt * 1.5)
    -- R.cx = 100 + sin(R.t * 0.7) * 70   (antes)
    -- (3.0) REY EN FURIA: con media vida se enoja (brilla rojo, se mueve mas rapido y suelta 2 carambanos)
    if R.hp < R.hpMax / 2 and not R.furia then
        R.furia = true
        avisar("EL REY SE ENOJO! CUIDADO", C.rojo, 2.2)
        G.temblor = 0.4
        if V3.voz then sonar(V3.voz) end
    end
    R.fase = (R.fase or 0) + dt * (R.furia and 1.1 or 0.7)
    R.cx = 100 + sin(R.fase) * 70
    R.x = R.cx - 13
    R.hp = R.hp - dt * R.hpMax / 25          -- se cansa: en 25 segundos se va
    if R.t > 2 then
        R.tiro = R.tiro - dt
        if R.tiro <= 0 then
            -- R.tiro = 0.9 + rnd() * 0.5   (antes: uno solo)
            R.tiro = R.furia and (1.2 + rnd() * 0.4) or (0.9 + rnd() * 0.5)
            local quedan = R.furia and 2 or 1   -- (3.0) en FURIA suelta 2 (separados, se pueden esquivar)
            for i = 1, #V3.CARAM do
                local c = V3.CARAM[i]
                if not c.activo and quedan > 0 then
                    -- c.activo = true; c.x = R.cx - 1; ...   (antes)
                    c.activo = true; c.x = clamp(R.cx - 1 + ((quedan == 2) and -14 or (R.furia and 14 or 0)), XMIN + 2, XMAX - 5)
                    c.y = R.y + 30; c.vy = 0; c.espera = R.furia and 0.4 or 0.25
                    quedan = quedan - 1
                end
            end
        end
    end
    for i = 1, #TIROS do
        local t = TIROS[i]
        if t.activo and solapan(t, R) then
            t.activo = false
            R.hp = R.hp - 0.35 * (t.poder or 1); R.flash = 0.08
            estallido(t.x + 2, t.y + 2, 3, 0.8, 0.5, 1, 30, 0.25)
            sonar(SFX.nieve, 0.7)
        end
    end
    for i = 1, #ENE do
        local e = ENE[i]
        if e.activo and e.estado == "rodando" and solapan(e, R) then
            R.hp = R.hp - 5 - (e.combo or 0); R.flash = 0.2
            sonar(SFX.jefeGolpe)
            Bola.romper(e)
        end
    end
    if solapan(R, P) then V3.golpe() end
    if R.hp <= 0 then
        estallido(R.cx, R.y + 16, 30, 0.8, 0.5, 1, 120, 0.8)
        estallido(R.cx, R.y + 4, 12, 1, 0.85, 0.3, 90, 0.6)
        sonar(SFX.explota)
        -- V3.ganarDoom()   (antes)
        -- (3.0) ESCENA DE CINE del final; el REY suelta DOOMSITA
        V3.dd.fase = "fin"
        for i = 1, #V3.CARAM do V3.CARAM[i].activo = false end
        for k = 1, 4 do V3.soltarCristal(R.cx - 12 + k * 5, R.y + 20) end
        V3.empezarCine("fin")
    end
end
-- dibujo del REY DEL FIN con rectangulos y circulos (cx, y: centro de arriba; s: tamano)
--[[ (antes) el REY DEL FIN morado
function V3.dibujarReyMorado(cx, y, s, flash)
    lg.push()
    lg.translate(floor(cx), floor(y))
    lg.scale(s, s)
    local k = flash and 1 or 0
    local brillo = 0.6 + 0.4 * sin(tiempo * 8)
    lg.setColor(1, 0.8, 0.2)
    lg.rectangle("fill", -8, 0, 16, 3)
    for p = 0, 4 do lg.polygon("fill", -8 + p * 3.5, 0, -6 + p * 3.5, -4, -4.5 + p * 3.5, 0) end
    lg.setColor(1, 0.25, 0.3); lg.rectangle("fill", -1, 1, 2, 1)
    lg.setColor(0.22 + k, 0.12 + k, 0.32 + k); lg.rectangle("fill", -7, 3, 14, 10)
    lg.setColor(0.1, 0.05, 0.15); lg.rectangle("fill", -6, 6, 12, 4)
    lg.setColor(1, 0.1, 0.1, 0.35 * brillo); lg.circle("fill", -3, 8, 2.6, 10); lg.circle("fill", 3, 8, 2.6, 10)
    lg.setColor(1, 0.15 + 0.2 * brillo, 0.1); lg.circle("fill", -3, 8, 1.3, 8); lg.circle("fill", 3, 8, 1.3, 8)
    lg.setColor(0.12, 0.06, 0.18); lg.rectangle("fill", -3, 13, 6, 2)
    lg.setColor(0.22 + k, 0.12 + k, 0.32 + k); lg.rectangle("fill", -11, 15, 22, 13)
    lg.setColor(0.36, 0.2, 0.48); lg.rectangle("fill", -11, 15, 22, 2)
    lg.setColor(0.12, 0.06, 0.18); lg.rectangle("fill", -15, 15, 5, 6); lg.rectangle("fill", 10, 15, 5, 6)
    lg.setColor(0.22 + k, 0.12 + k, 0.32 + k); lg.rectangle("fill", -14, 21, 4, 8); lg.rectangle("fill", 10, 21, 4, 8)
    lg.setColor(0.55, 0.55, 0.62); lg.rectangle("fill", -15, 28, 6, 4); lg.rectangle("fill", 9, 28, 6, 4)
    lg.setColor(1, 0.8, 0.2); lg.polygon("fill", 0, 18, 3, 21, 0, 24, -3, 21)
    lg.setColor(1, 0.2, 0.2, brillo); lg.circle("fill", 0, 21, 1, 6)
    lg.setColor(0.12, 0.06, 0.18); lg.rectangle("fill", -8, 28, 6, 5); lg.rectangle("fill", 2, 28, 6, 5)
    lg.pop()
end
]]
-- (3.0) el REY DEL FIN con TRAJE AZUL
function V3.dibujarRey(cx, y, s, flash)
    lg.push()
    lg.translate(floor(cx), floor(y))
    lg.scale(s, s)
    local k = flash and 1 or 0
    local A, AC, AO, M = V3.AZUL, V3.AZUL_CLA, V3.AZUL_OSC, V3.METAL
    local brillo = 0.6 + 0.4 * sin(tiempo * 8)
    lg.setColor(AO[1], AO[2], AO[3]); lg.polygon("fill", -12, 15, 12, 15, 15, 33, -15, 33)   -- capa
    lg.setColor(1, 0.8, 0.2)
    lg.rectangle("fill", -8, 0, 16, 3)
    for p = 0, 4 do lg.polygon("fill", -8 + p * 3.5, 0, -6 + p * 3.5, -4, -4.5 + p * 3.5, 0) end
    lg.setColor(1, 0.25, 0.3); lg.rectangle("fill", -1, 1, 2, 1)
    lg.setColor(A[1] + k, A[2] + k, A[3] + k); lg.rectangle("fill", -7, 3, 14, 10)
    lg.setColor(M[1], M[2], M[3]); lg.rectangle("fill", -7, 3, 14, 1); lg.rectangle("fill", -8, 6, 1, 5); lg.rectangle("fill", 7, 6, 1, 5)
    lg.setColor(0.03, 0.05, 0.14); lg.rectangle("fill", -6, 6, 12, 4)
    lg.setColor(1, 0.1, 0.1, 0.35 * brillo); lg.circle("fill", -3, 8, 2.6, 10); lg.circle("fill", 3, 8, 2.6, 10)
    lg.setColor(1, 0.15 + 0.2 * brillo, 0.1); lg.circle("fill", -3, 8, 1.3, 8); lg.circle("fill", 3, 8, 1.3, 8)
    lg.setColor(M[1], M[2], M[3]); lg.rectangle("fill", -2, 11, 4, 1)
    lg.setColor(M[1] * 0.6, M[2] * 0.6, M[3] * 0.6); lg.rectangle("fill", -3, 13, 6, 2)
    lg.setColor(A[1] + k, A[2] + k, A[3] + k); lg.rectangle("fill", -11, 15, 22, 13)
    lg.setColor(AC[1], AC[2], AC[3]); lg.rectangle("fill", -11, 15, 22, 2); lg.rectangle("fill", -9, 19, 2, 7); lg.rectangle("fill", 7, 19, 2, 7)
    lg.setColor(M[1], M[2], M[3]); lg.rectangle("fill", -11, 26, 22, 2)
    lg.setColor(M[1], M[2], M[3]); lg.rectangle("fill", -16, 14, 6, 6); lg.rectangle("fill", 10, 14, 6, 6)
    lg.setColor(1, 1, 1, 0.6); lg.rectangle("fill", -15, 14, 4, 1); lg.rectangle("fill", 11, 14, 4, 1)
    lg.setColor(A[1] + k, A[2] + k, A[3] + k); lg.rectangle("fill", -14, 20, 4, 8); lg.rectangle("fill", 10, 20, 4, 8)
    lg.setColor(M[1], M[2], M[3]); lg.rectangle("fill", -15, 28, 6, 4); lg.rectangle("fill", 9, 28, 6, 4)
    lg.setColor(1, 0.8, 0.2); lg.polygon("fill", 0, 18, 3, 21, 0, 24, -3, 21)
    lg.setColor(1, 0.2, 0.2, brillo); lg.circle("fill", 0, 21, 1, 6)
    lg.setColor(AO[1], AO[2], AO[3]); lg.rectangle("fill", -8, 28, 6, 3); lg.rectangle("fill", 2, 28, 6, 3)
    lg.setColor(M[1], M[2], M[3]); lg.rectangle("fill", -8, 31, 6, 2); lg.rectangle("fill", 2, 31, 6, 2)
    lg.pop()
end

-- rafagas de nieve que vuelan con el viento
function V3.actualizarRafagas(dt)
    local d = V3.dd
    if not d then return end
    for i = 1, #V3.RAFAGAS do
        local r = V3.RAFAGAS[i]
        r.x = r.x + r.v * d.viento * dt
        r.y = r.y + 18 * dt
        if r.x > W + 6 then r.x = -6; r.y = TOP + rnd() * (H - TOP)
        elseif r.x < -6 then r.x = W + 6; r.y = TOP + rnd() * (H - TOP) end
        if r.y > H then r.y = TOP end
    end
end

-- ---------------------------------------------------------------- skins
function V3.revisarSkins(callado)
    if not V3.skinsVistas then V3.skinsVistas = {}; callado = true end
    for i, s in ipairs(V3.SKINS) do
        if not V3.skinsVistas[i] and s.abierta() then
            V3.skinsVistas[i] = true
            if not callado then avisar("NUEVA SKIN: " .. s.nombre .. "! (EN PAUSA)", C.cian, 3) end
        end
    end
end
function V3.siguienteSkin()
    local n = #V3.SKINS
    local i = clamp(save.skin or 1, 1, n)
    for k = 1, n do
        local s = (i + k - 1) % n + 1
        if V3.SKINS[s].abierta() then save.skin = s; break end
    end
    guardar()
    for _, s in ipairs(V3.SKINS) do
        if not s.abierta() then avisar("SIGUIENTE: " .. s.pista, C.gris, 2.2); return end
    end
end
function V3.textoSkin()
    local i = clamp(save.skin or 1, 1, #V3.SKINS)
    local s = V3.TXT_SKIN[i]
    if not s then s = "SKIN: " .. V3.SKINS[i].nombre; V3.TXT_SKIN[i] = s end
    return s
end
-- el color de NEVABOT (r, g, b)
function V3.tinte()
    local s = V3.SKINS[save.skin or 1]
    if not s or save.skin == 1 then return 1, 1, 1 end
    if s.doom then
        local k = 0.6 + 0.4 * sin(tiempo * 6)
        return 1, 0.25 + 0.2 * k, 0.2 * k
    elseif s.arcoiris then
        local c = V3.ARCO[floor(tiempo * 6) % #V3.ARCO + 1]
        return c[1], c[2], c[3]
    end
    return s.col[1], s.col[2], s.col[3]
end

-- ---------------------------------------------------------------- se enganchan a lo de antes
-- cada piso nuevo: a veces DOOMSDAY (nunca en los pisos de jefe) o PISO DORADO
V3.cargarPisoBase = Juego.cargarPiso
function Juego.cargarPiso(n)
    V3.acabarDoom()
    for i = 1, #V3.CRIS do V3.CRIS[i].activo = false end; V3.nCris = 0   -- (3.0) los cristales no pasan de piso
    V3.COPO.activo = false
    V3.paraguasUsado = false
    V3.superT = 0
    V3.cargarPisoBase(n)
    if G.esJefe then return end
    V3.pisosSin = V3.pisosSin + 1
    -- if V3.forzar or (n >= 3 and V3.pisosSin >= 6 and rnd() < 0.08) then   (antes)
    if Juego.V4.EV.activo() and (V3.forzar or (n >= 3 and V3.pisosSin >= 5 and rnd() < 0.12)) then   -- (4.0) tiempo limitado
        V3.forzar = false
        V3.empezarDoom()
    elseif rnd() < 0.12 then   -- (3.0) COPO DORADO (vuela por el piso; atrapalo)
        V3.salirCopo()
    elseif rnd() < 0.06 then
        local hay = false
        for i = 1, #ENE do local e = ENE[i]; if e.activo and not e.minion then e.dorado = true; hay = true end end
        if hay then avisar("PISO DORADO! TODOS BRILLAN", C.amarillo, 2.2) end
    end
end
-- TREBOL DORADO: mas enemigos dorados
V3.ponerEnemigosBase = Juego.ponerEnemigos
function Juego.ponerEnemigos(n)
    V3.ponerEnemigosBase(n)
    local tr = save.trebol or 0
    if tr > 0 then
        for i = 1, #ENE do
            local e = ENE[i]
            if e.activo and not e.minion and not e.dorado and rnd() < 0.15 * tr then e.dorado = true end
        end
    end
end
-- mientras dura el DOOMSDAY el piso no se termina (hay que aguantar la cuenta)
V3.contarBase = Ene.contar
function Ene.contar()
    local n = V3.contarBase()
    if V3.dd then return max(n, 1) end
    return n
end
-- SUPER NIEVE: cada tiro congela de una vez
V3.nevarBase = Ene.nevar
function Ene.nevar(e, cant)
    if V3.superT > 0 then cant = cant * 10 end
    if (save.capa or 0) >= 1 then cant = cant * 2 end   -- (3.0) CAPA DOOMSDAY
    V3.nevarBase(e, cant)
end
V3.recogerBase = Juego.recoger
function Juego.recoger(p)
    if p.tipo == "pocion" and Juego.LGX then Juego.LGX.evento("pocion") end   -- (logros) cualquier pocion
    if p.tipo == "pocion" and p.extra == V3.POCION then
        p.activo = false
        V3.superT = 8
        textoFlotante(POCIONES[V3.POCION].nombre, P.x + 4, P.y - 10, C.rosa)
        sonar(SFX.pocion)
        estallido(p.x + 3, p.y + 3, 5, 1, 0.6, 0.9, 40, 0.3)
        return
    end
    V3.recogerBase(p)
end
V3.actualizarBase = Juego.actualizar
function Juego.actualizar(dt)
    if V3.cine then V3.actualizarCine(dt); return end   -- (3.0) ESCENA DE CINE: todo espera
    V3.actualizarBase(dt)
    V3.superT = max(0, V3.superT - dt)
    V3.gano = max(0, V3.gano - dt)
    V3.skinT = V3.skinT - dt
    -- if V3.skinT <= 0 then V3.skinT = 2; V3.revisarSkins() end   (antes)
    if V3.skinT <= 0 then V3.skinT = 2; V3.revisarSkins(); V3.revisarLogros() end   -- (3.0) + LOGROS
    if V3.COPO.activo then V3.actualizarCopo(dt) end   -- (3.0) COPO DORADO
    V3.actualizarEstela(dt)                            -- (3.0) ESTELA
    if V3.dd then V3.actualizarDoom(dt); V3.actualizarRafagas(dt) end
    if V3.nCris > 0 then V3.actualizarCristales(dt) end   -- (3.0) DOOMSITA
end

-- ---------------------------------------------------------------- dibujos
V3.loteBase = Dibujo.loteJuego
function Dibujo.loteJuego()
    V3.loteBase()
    local d = V3.dd
    -- if not d and not V3.YETI.activo then return end   (antes)
    -- if not d and not V3.YETI.activo and V3.nCris == 0 then return end   (antes)
    if not d and not V3.YETI.activo and V3.nCris == 0 and not V3.COPO.activo and V3.nEstela == 0 then return end   -- (3.0) + COPO y ESTELA
    lote:clear()
    local parpa = floor(tiempo * 10) % 2 == 0
    if d then
        for i = 1, #V3.RAFAGAS do
            local r = V3.RAFAGAS[i]
            caja(floor(r.x), floor(r.y), r.l, 1, 1, 1, 1, 0.45)
        end
        for i = 1, #V3.CARAM do
            local c = V3.CARAM[i]
            if c.activo then
                if c.espera > 0 then   -- aviso: tiembla pegado al techo
                    spr("carambano", c.x - 1 + (parpa and 1 or 0), c.y - 1)
                    if parpa then caja(floor(c.x) + 1, floor(c.y) + 9, 1, 3, 1, 0.3, 0.3, 0.9) end
                else spr("carambano", c.x - 1, c.y - 1) end
            end
        end
        local b = V3.BOLAG
        if b.activo then
            if b.aviso > 0 then   -- aviso: flecha roja del lado por donde viene
                if parpa then
                    local x = (b.vx > 0) and (XMIN + 1) or (XMAX - 9)
                    caja(x, SUELO - 10, 8, 6, 1, 0.25, 0.25, 0.85)
                end
            else sprRot("bolaGig", b.x + 8, b.y + 8, b.giro) end
        end
    end
    local Y = V3.YETI
    if Y.activo then
        local id = (Y.suelo and floor(Y.t * 4) % 2 == 1) and "yeti2" or "yeti1"
        if Y.flash > 0 then id = id .. "_b" end
        spr(id, Y.x - 1, Y.y - 1, (Y.dir or 1) < 0)
    end
    V3.dibujarCopoYEstela(parpa)   -- (3.0) COPO DORADO y ESTELA
    if V3.nCris > 0 then   -- (3.0) DOOMSITA que brilla
        local b = 0.75 + 0.25 * sin(tiempo * 7)
        for i = 1, #V3.CRIS do
            local c = V3.CRIS[i]
            if c.activo and (c.vida > 2 or parpa) then spr("doomsita", c.x, c.y + (c.quieto and floor(sin(tiempo * 4 + i) * 1.5) or 0), false, 1, b, 1) end
        end
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(lote)
end

function V3.numero(n)
    local s = V3.TXT_NUM[n]
    if not s then s = tostring(n); V3.TXT_NUM[n] = s end
    return s
end

V3.juegoBase = Dibujo.juego
function Dibujo.juego()
    V3.juegoBase()
    if V3.cine then V3.dibujarCine(); return end   -- (3.0) ESCENA DE CINE
    local d = V3.dd
    if d and G.fase ~= "intro" then
        -- la pantalla se pone fria y parpadea en rojo
        -- lg.setColor(0.8, 0.9, 1, 0.1); lg.rectangle("fill", 0, TOP, W, H - TOP)   (antes: dos capas sobre toda la pantalla)
        local a = 0.08 + 0.06 * sin(tiempo * 8) + ((d.intro > 0) and 0.1 * (floor(tiempo * 6) % 2) or 0)
        -- lg.setColor(1, 0.15, 0.15, a); lg.rectangle("fill", 0, TOP, W, H - TOP)   (antes)
        -- (3.0) OPTIMIZACION: una sola capa con la mezcla de las dos (se ve igual, la mitad de trabajo)
        local a2 = 0.1 + a - 0.1 * a
        lg.setColor((0.08 + a * 0.92) / a2, (0.09 + a * 0.135) / a2, (0.1 + a * 0.135) / a2, a2); lg.rectangle("fill", 0, TOP, W, H - TOP)
        local col = (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo
        if d.intro > 0 then
            -- (3.0) EL REY DEL FIN aparece grande: HA LLEGADO EL DOOMSDAY
            panel(14, 24, 172, 140, C.rojo, 0.94)
            V3.dibujarRey(W / 2, 38 + floor(sin(tiempo * 3) * 2), 2, false)
            textoCentroSombra("HA LLEGADO EL DOOMSDAY", 114, 1, col)
            textoCentro("LA GRAN VENTISCA DEL REY DEL FIN!", 126, 1, C.hielo)
            textoCentro("CAEN PEDAZOS DE PLANETA Y UN YETI", 136, 1, C.blanco)   -- (4.0) (antes) CARAMBANOS, BOLAS Y UN YETI ROBOT
            textoCentro("AGUANTA 45 SEGUNDOS!", 146, 1, C.amarillo)
        elseif d.fase == "rey" and d.rey then
            local R = d.rey
            if R.furia then   -- (3.0) aura roja de FURIA
                lg.setColor(1, 0.1, 0.1, 0.22 + 0.12 * sin(tiempo * 10)); lg.circle("fill", floor(R.cx), floor(R.y) + 15, 24, 16)
            end
            V3.dibujarRey(R.cx, R.y, 1, R.flash > 0 and floor(tiempo * 20) % 2 == 0)
            -- textoCentroSombra("REY DEL FIN", 19, 1, C.morado)   (antes: morado)
            textoCentroSombra("REY DEL FIN", 19, 1, C.azul)
            lg.setColor(0, 0, 0, 0.7); lg.rectangle("fill", 54, 27, 92, 5)
            -- lg.setColor(0.72, 0.48, 1, 1); lg.rectangle(...)   (antes)
            lg.setColor(0.35, 0.6, 1, 1); lg.rectangle("fill", 55, 28, floor(90 * max(0, R.hp) / R.hpMax), 3)
        else
            textoCentroSombra("!! DOOMSDAY !!", 19, 1, col)
            textoCentroSombra(V3.numero(max(0, math.ceil(d.t))), 27, 2, (d.t <= 10) and col or C.blanco)
            local Y = V3.YETI
            if Y.activo then   -- la vida del YETI
                lg.setColor(0, 0, 0, 0.7); lg.rectangle("fill", 69, 41, 62, 4)
                lg.setColor(1, 0.3, 0.3, 1); lg.rectangle("fill", 70, 42, floor(60 * max(0, Y.hp) / Y.hpMax), 2)
            end
        end
    end
    if V3.gano > 0 and G.fase ~= "resultado" then
        panel(14, 60, 172, 62, C.amarillo, 0.94)
        local col = (floor(tiempo * 8) % 2 == 0) and C.amarillo or C.naranja
        textoCentroSombra(V3.ganoRey and "DERROTASTE AL" or "SOBREVIVISTE AL", 66, 2, col)   -- (3.0)
        textoCentroSombra(V3.ganoRey and "REY DEL FIN!" or "DOOMSDAY!", 82, 2, col)
        textoCentro(V3.ganoTxt, 100, 1, C.blanco)
        if V3.ganoTxt2 then textoCentro(V3.ganoTxt2, 110, 1, C.cian) end
    end
    if V3.superT > 0 and (V3.superT > 2 or floor(V3.superT * 8) % 2 == 0) then textoSombra("SUPER NIEVE", 3, 19, 1, C.rosa) end
    -- (3.0) cuantas DOOMSITA llevas (en el DOOMSDAY o si hay cristales)
    if (d or V3.nCris > 0) and G.fase ~= "intro" then V3.dibujarContadorDS(W - 26, 19) end
end

-- trofeos: cuantos DOOMSDAY sobreviviste (titulo y pausa)
function V3.dibujarTrofeos(y)
    local n = save.doomsday or 0
    -- if n <= 0 then return end   (antes)
    local nd = save.doomsita or 0
    if n <= 0 and nd <= 0 then return end
    -- local s = V3.TXT_TROFEO[n]   (antes)
    local nl = V3.contarLogros()
    if y >= 160 then nl = 9 end   -- en el TITULO va corto (abajo estan los munecos); los LOGROS se ven en la PAUSA
    -- local clave = n * 100000 + nd   (antes)
    -- local clave = (n * 100000 + nd) * 10 + nl   (antes)
    local pm = (nl ~= 9 and Juego.LG) and Juego.LG.puntos() or 0   -- (logros) los PUNTOS MAXIMOT
    local clave = ((n * 100000 + nd) * 10 + nl) * 100000 + pm   -- (logros)
    local s = V3.TXT_TROFEO[clave]
    -- if not s then s = "DOOMSDAY SOBREVIVIDOS: " .. n; V3.TXT_TROFEO[n] = s end   (antes)
    -- if not s then s = "DOOMSDAY: " .. n .. "  DOOMSITA: " .. nd; ... end   (antes)
    if not s then
        if nl == 9 then s = "DOOMSDAY: " .. n .. "  DOOMSITA: " .. nd
        -- else s = "DOOMSDAY " .. n .. "  DOOMSITA " .. nd .. "  LOGROS " .. nl .. "/" .. #V3.LOGROS end   -- (3.0)   (antes)
        else s = "DOOMSDAY " .. n .. "  DOOMSITA " .. nd .. "  LOGROS " .. pm .. " PM" end   -- (logros)
        V3.TXT_TROFEO[clave] = s
    end
    textoCentroSombra(s, y, 1, C.rojo)
end

-- (3.0) OPTIMIZACION: el texto de las monedas del TALLER se arma solo cuando cambia
function V3.txtMonedas()
    local K = V3.cache
    if K.mon ~= save.monedas then K.mon = save.monedas; K.monS = "MONEDAS: " .. save.monedas end
    return K.monS
end

-- =====================================================================
-- (3.0) DOOMSITA: cristal rojo y morado que brilla. Sale de los carambanos del DOOMSDAY y del
-- REY DEL FIN. Con 12 DOOMSITA se compra la CAPA DOOMSDAY en el TALLER.
-- =====================================================================
function V3.soltarCristal(x, y)
    for i = 1, #V3.CRIS do
        local c = V3.CRIS[i]
        if not c.activo then
            c.activo = true; c.x = clamp(x, XMIN, XMAX - 5); c.y = y; c.vy = -60; c.quieto = false; c.vida = 9
            V3.nCris = V3.nCris + 1
            return
        end
    end
end
function V3.actualizarCristales(dt)
    for i = 1, #V3.CRIS do
        local c = V3.CRIS[i]
        if c.activo then
            c.vida = c.vida - dt
            local im = V3.IMAN_R[save.imands or 0] or 0   -- (3.0) IMAN DOOMSITA: vuela hacia ti
            local dx, dy = P.x + 4 - c.x - 2, P.y + 4 - c.y - 3
            if im > 0 and not P.muerto and dx * dx + dy * dy < im * im then
                local dd = max(1, sqrt(dx * dx + dy * dy))
                c.x = c.x + dx / dd * 110 * dt; c.y = c.y + dy / dd * 110 * dt; c.quieto = true
            elseif not c.quieto then
                local pie0 = c.y + c.h
                c.vy = min(200, c.vy + 300 * dt)
                c.y = c.y + c.vy * dt
                local pie = c.y + c.h
                if pie >= SUELO then c.y = SUELO - c.h; c.quieto = true
                elseif c.vy > 0 then
                    for k = 1, NTOPES do
                        local top = TOPES[k]
                        if top > pie0 and top <= pie and tileEn(c.x + 2, top) then c.y = top - c.h; c.quieto = true; break end
                    end
                end
            end
            if not P.muerto and solapan(c, P) then
                save.doomsita = min(99999, (save.doomsita or 0) + 1)
                save.dsTotal = min(9999999, (save.dsTotal or 0) + 1)   -- (3.0) LOGROS
                textoFlotante("+1 DOOMSITA", c.x + 2, c.y - 6, C.rosa)
                sonar(SFX.moneda)
                estallido(c.x + 2, c.y + 3, 6, 1, 0.3, 0.7, 40, 0.3)
                c.activo = false
            elseif c.vida <= 0 then c.activo = false end
            if not c.activo then V3.nCris = V3.nCris - 1 end
        end
    end
end
function V3.dibujarContadorDS(x, y)
    lg.setColor(0.6, 0.12, 0.85, 1); lg.polygon("fill", x + 3, y - 1, x + 6, y + 3, x + 3, y + 7, x, y + 3)
    lg.setColor(1, 0.15, 0.25, 1); lg.polygon("fill", x + 3, y - 1, x + 6, y + 3, x + 3, y + 3)
    textoSombra(V3.numero(save.doomsita or 0), x + 9, y, 1, C.rosa)
end
-- el TALLER: lo que se paga con DOOMSITA
V3.comprarBase = Taller.comprar
function Taller.comprar()
    local t = TALLER[G.tallerSel]
    if not t.doomsita then return V3.comprarBase() end
    local nv, mx, precio = Taller.info(G.tallerSel)
    if not precio then avisar("YA ES TUYA", C.gris, 1.4); sonar(SFX.no); return false end
    local tengo = save.doomsita or 0
    if tengo < precio then
        avisar("TE FALTAN " .. (precio - tengo) .. " DOOMSITA (SALEN EN EL DOOMSDAY)", C.rosa, 2); sonar(SFX.no); return false
    end
    save.doomsita = tengo - precio
    save[t.id] = nv + 1
    sonar(SFX.compra)
    avisar("NUEVA " .. t.nombre .. "! Y LA SKIN REY AZUL", C.azul, 2.2)
    guardar()
    return true
end

-- =====================================================================
-- (3.0) ESCENAS DE CINE: barras negras, el REY DEL FIN habla con letras grandes y la camara tiembla.
-- Mientras dura la escena todo espera (nada se mueve y nada te hace dano).
-- =====================================================================
function V3.empezarCine(tipo)
    V3.cine = {tipo = tipo, t = 0, dur = 5.4, frase = 0, dice = (tipo == "ini") and V3.DICE_INI or V3.DICE_FIN}
end
function V3.actualizarCine(dt)
    local c = V3.cine
    c.t = c.t + dt
    G.temblor = (c.tipo == "ini") and 0.3 or 0.2   -- la camara tiembla
    G.aviso = nil   -- los letreros de abajo no tapan lo que dice el REY
    local f = min(#c.dice, floor(c.t / 1.6) + 1)
    if f ~= c.frase then
        c.frase = f
        if V3.voz then sonar(V3.voz) end
        if c.tipo == "ini" and f == 2 then sonar(V3.sirena) end
    end
    if c.t >= c.dur then
        V3.cine = nil
        G.temblor = 0.1
        if c.tipo == "fin" then V3.ganarDoom() end
    end
end
function V3.dibujarCine()
    local c = V3.cine
    local ini = c.tipo == "ini"
    if ini then lg.setColor(1, 0.15, 0.15, 0.22 + 0.1 * sin(tiempo * 9)) else lg.setColor(0, 0, 0, 0.35) end
    lg.rectangle("fill", 0, 0, W, H)
    local tx, ty = rnd(-2, 2), rnd(-2, 2)
    local ry
    if ini then ry = 52 - max(0, 1 - c.t * 1.5) * 60 + floor(sin(tiempo * 3) * 2)
    else ry = 52 + max(0, c.t - 3.2) * 30 end
    local flash = (not ini) and floor(tiempo * 12) % 2 == 0 and c.t < 3.2
    V3.dibujarRey(W / 2 + tx, ry + ty, 2.6, flash)
    if not ini then   -- chispas azules y doradas
        for k = 1, 6 do
            local a = tiempo * 3 + k
            lg.setColor((k % 2 == 0) and 1 or 0.4, (k % 2 == 0) and 0.85 or 0.65, (k % 2 == 0) and 0.3 or 1, 0.8)
            lg.rectangle("fill", W / 2 + cos(a) * (30 + k * 4), ry + 40 + sin(a * 1.3) * 25, 2, 2)
        end
    end
    local b = floor(min(1, c.t * 3) * 36)
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, b); lg.rectangle("fill", 0, H - b, W, b)
    lg.setColor(1, 0.25, 0.25, 0.8); lg.rectangle("fill", 0, b - 1, W, 1); lg.rectangle("fill", 0, H - b, W, 1)
    if b < 36 then return end
    textoCentro(ini and "!! DOOMSDAY !!" or "FIN DEL DOOMSDAY", 6, 1, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
    textoCentro("EL REY DEL FIN DICE:", 20, 1, C.azul)
    local d = c.dice[c.frase] or c.dice[1]
    local col = ini and C.amarillo or C.blanco
    textoCentro(d[1], H - 31, 2, col)
    textoCentro(d[2], H - 17, 2, col)
end

-- =====================================================================
-- (3.0) RONDA 2: COPO DORADO, IMAN DOOMSITA, LOGROS, SKIN CRISTAL y ESTELA
-- =====================================================================
V3.IMAN_R = {[0] = 0, 32, 70}
V3.LOGROS = {
    {nombre = "SOBREVIVE A UN DOOMSDAY",  hecho = function() return (save.doomsday or 0) >= 1 end},
    {nombre = "VENCE AL REY 3 VECES",     hecho = function() return (save.doomsday or 0) >= 3 end},
    {nombre = "JUNTA 25 DOOMSITA",        hecho = function() return (save.dsTotal or 0) >= 25 end},
    {nombre = "COMPRA LA CAPA DOOMSDAY",  hecho = function() return (save.capa or 0) >= 1 end},
    {nombre = "ATRAPA UN COPO DORADO",    hecho = function() return (save.copos or 0) >= 1 end},
    {nombre = "VENCE AL YETI ROBOT",      hecho = function() return (save.yetis or 0) >= 1 end},
}
V3.SKINS[#V3.SKINS + 1] = {nombre = "CRISTAL", col = {1, 0.6, 0.92}, pista = "CONSIGUE 4 LOGROS", abierta = function() return V3.contarLogros() >= 4 end}
function V3.contarLogros()
    local n = 0
    for i = 1, #V3.LOGROS do if V3.LOGROS[i].hecho() then n = n + 1 end end
    return n
end
function V3.revisarLogros(callado)
    if not V3.logrosVistos then V3.logrosVistos = {}; callado = true end
    for i, l in ipairs(V3.LOGROS) do
        if not V3.logrosVistos[i] and l.hecho() then
            V3.logrosVistos[i] = true
            -- if not callado then avisar("LOGRO: " .. l.nombre .. "!", C.amarillo, 3); sonar(SFX.vida) end   (antes)
            -- (logros) ya no sale este aviso: ahora sale el cartel LOGRO DESBLOQUEADO (sin aviso doble)
        end
    end
end

-- COPO DORADO: cruza el piso volando en ondas. Atrapalo o dispárale: +5 MONEDAS y +1 DOOMSITA
function V3.salirCopo()
    local c = V3.COPO
    local izq = rnd() < 0.5
    c.activo = true; c.t = 0
    c.x = izq and (XMIN - 8) or (XMAX - 1); c.vx = izq and 22 or -22
    c.y0 = TOP + 30 + rnd() * 70; c.y = c.y0
    avisar("UN COPO DORADO! ATRAPALO", C.amarillo, 2)
end
function V3.actualizarCopo(dt)
    local c = V3.COPO
    if G.fase == "intro" then return end
    c.t = c.t + dt
    c.x = c.x + c.vx * dt
    c.y = c.y0 + sin(c.t * 2.2) * 14
    local atrapado = not P.muerto and solapan(c, P)
    if not atrapado then
        for i = 1, #TIROS do
            local t = TIROS[i]
            if t.activo and solapan(t, c) then t.activo = false; atrapado = true; break end
        end
    end
    if atrapado then
        c.activo = false
        save.monedas = min(999999, save.monedas + 5); G.monedasRun = G.monedasRun + 5
        save.doomsita = min(99999, (save.doomsita or 0) + 1)
        save.dsTotal = min(9999999, (save.dsTotal or 0) + 1)
        save.copos = min(9999999, (save.copos or 0) + 1)
        Juego.puntos(3000, c.x + 4, c.y - 6)
        textoFlotante("+5 MONEDAS +1 DOOMSITA", c.x + 4, c.y - 14, C.amarillo)
        sonar(SFX.vida)
        estallido(c.x + 4, c.y + 4, 14, 1, 0.85, 0.3, 70, 0.5)
    elseif c.x < XMIN - 12 or c.x > XMAX + 4 then c.activo = false end
end

-- ESTELA: chispitas detras de NEVABOT con las skins especiales o con SUPER NIEVE (14 fijas)
for i = 1, 14 do V3.ESTELA[i] = {vida = 0, x = 0, y = 0, r = 1, g = 1, b = 1} end
V3.nEstela = 0
function V3.actualizarEstela(dt)
    local E = V3.ESTELA
    local n = 0
    for i = 1, #E do
        local e = E[i]
        if e.vida > 0 then e.vida = e.vida - dt; e.y = e.y + 6 * dt; if e.vida > 0 then n = n + 1 end end
    end
    V3.nEstela = n
    local sk = save.skin or 1
    local e0 = G.entrada
    if P.muerto or not (sk >= 6 or V3.superT > 0) or (P.suelo and not e0.izq and not e0.der) then return end
    V3.estelaT = V3.estelaT - dt
    if V3.estelaT > 0 then return end
    V3.estelaT = 0.05
    for i = 1, #E do
        local e = E[i]
        if e.vida <= 0 then
            local r, g, b = V3.tinte()
            if V3.superT > 0 then r, g, b = 1, 0.55, 0.85 end
            e.vida = 0.45; e.x = P.x + 2 + rnd() * 4; e.y = P.y + 3 + rnd() * 5; e.r, e.g, e.b = r, g, b
            V3.nEstela = V3.nEstela + 1
            return
        end
    end
end
function V3.dibujarCopoYEstela(parpa)
    local E = V3.ESTELA
    for i = 1, #E do
        local e = E[i]
        if e.vida > 0 then caja(floor(e.x), floor(e.y), 1, 1, e.r, e.g, e.b, min(1, e.vida * 2.5)) end
    end
    local c = V3.COPO
    if c.activo then
        local b = 0.8 + 0.2 * sin(tiempo * 8)
        spr("copoOro", c.x, c.y, false, 1, b, b * 0.8)
    end
end

-- textos del TALLER ("TIENES 1 DE 3"): se arman una vez
function V3.txtTienes(nv, mx)
    local k = nv * 1000 + mx
    local s = V3.TXT_TIENES[k]
    if not s then s = "TIENES " .. nv .. " DE " .. mx; V3.TXT_TIENES[k] = s end
    return s
end

-- (3.0) OPTIMIZACION: el TECLADO. Antes, en cada cuadro se le preguntaba al teclado por 15 teclas.
-- Ahora se apunta cada tecla cuando se aprieta y cuando se suelta; cada medio segundo se revisa
-- que ninguna se haya quedado "pegada" (por si el menu rapido se trago el soltar).
Juego.TEC = {K = {}, t = 0}
function Juego.TEC.esta(a, b, c)
    local K = Juego.TEC.K
    return K[a] or K[b] or (c ~= nil and K[c]) or false
end
function Juego.TEC.revisar()
    Juego.TEC.t = Juego.TEC.t + 1
    if Juego.TEC.t < 30 then return end
    Juego.TEC.t = 0
    local kd = love.keyboard.isDown
    for k in pairs(Juego.TEC.K) do if not kd(k) then Juego.TEC.K[k] = nil end end
end
Juego.TEC.apretarBase = love.keypressed
function love.keypressed(k, ...)
    Juego.TEC.K[k] = true
    return Juego.TEC.apretarBase(k, ...)
end
Juego.TEC.soltarBase = love.keyreleased
function love.keyreleased(k, ...)
    Juego.TEC.K[k] = nil
    if Juego.TEC.soltarBase then return Juego.TEC.soltarBase(k, ...) end
end
Juego.TEC.focoBase = love.focus
function love.focus(f, ...)
    if not f then Juego.TEC.K = {} end
    if Juego.TEC.focoBase then return Juego.TEC.focoBase(f, ...) end
end

-- la SIRENA del DOOMSDAY (se hace una vez al cargar)
V3.loadBase = love.load
function love.load(...)
    V3.loadBase(...)
    local fase = 0
    V3.sirena = generar(1.8, function(t, p)
        local f = 520 + 330 * sin(p * pi * 6)
        fase = fase + f / 22050
        return (fase % 1 < 0.5) and 1 or -1
    end, 0.09)
    -- (3.0) la VOZ del REY DEL FIN: un zumbido grave que baja
    local fv = 0
    V3.voz = generar(0.45, function(t, p)
        local f = 150 - 70 * p + 25 * sin(p * pi * 10)
        fv = fv + f / 22050
        return (fv % 1 < 0.35) and 1 or -1
    end, 0.11)
    V3.revisarSkins(true)
    V3.revisarLogros(true)   -- (3.0)
    -- avisar("NUEVO V3.0: DOOMSDAY Y EL REY DEL FIN!", C.rojo, 4)   (antes)
    -- avisar("NUEVO: LOGROS Y TEXTURAS NUEVAS!", C.amarillo, 4)   -- (logros) (texturas) las novedades   (antes)
    avisar("NUEVO 4.0: CHOQUE DE PLANETAS Y FORJA!", C.naranja, 4)   -- (4.0)
end

-- =====================================================================
-- (menu) MENU CHIDO COMO EL DE EXCAVABOT (Maximo: "mejora el menu de los juegos, como el de Excavabot")
--   * TITULO: la luna brilla, pasa una nube, NEVABOT dispara nieve al DIABLITO (chispas de hielo
--     al pegarle), el subtitulo va en una franja oscura y CADA OPCION va en su panel: la escogida
--     brilla y tiene flechas > < que se mueven. Barra de record y monedas, version con sombra.
--   * PAUSA: cada opcion en su panel con flechas.
--   Todo se arma UNA vez (textos y tablas); en cada cuadro solo se dibuja.
-- =====================================================================
MENU3 = MENU3 or {}
MENU3.DIF_TXT = {}
for d = 1, #DIFS do MENU3.DIF_TXT[d] = "DIFICULTAD: " .. DIFS[d].nombre end
MENU3.CHISPAS = {}   -- direcciones fijas de las chispas de hielo (con tope de 10)
for k = 1, 10 do local a = (k / 10) * pi * 2; MENU3.CHISPAS[k] = {cos(a), sin(a) * 0.8 - 0.3} end
-- (menu) un panel de opcion: la escogida brilla, cambia de color y tiene flechas
function MENU3.opcion(x, y, w, h, s, sel, col)
    if sel then
        color(C.amarillo, 0.22 + 0.13 * sin(tiempo * 5)); lg.rectangle("fill", x - 1, y - 1, w + 2, h + 2)
        panel(x, y, w, h, C.amarillo, 0.96)
        lg.setColor(1, 0.9, 0.25, 0.16); lg.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
        local b = floor(tiempo * 4) % 2
        texto(">", x + 3 + b, y + floor((h - 5) / 2), 1, C.amarillo)
        texto("<", x + w - 6 - b, y + floor((h - 5) / 2), 1, C.amarillo)
    else
        panel(x, y, w, h, C.oscuro, 0.9)
    end
    textoCentro(s, y + floor((h - 5) / 2), 1, col)
end
function MENU3.titulo()
    Dibujo.fondoMenu()
    local t = tiempo
    -- la luna brilla y pasa una nube
    lg.setColor(0.82, 0.93, 1, 0.08 + 0.04 * sin(t * 2)); lg.circle("fill", 155, 44, 15 + sin(t * 2))
    local nx = (t * 5) % 260 - 40
    lg.setColor(0.82, 0.93, 1, 0.55); lg.rectangle("fill", nx, 52, 26, 5); lg.rectangle("fill", nx + 6, 49, 13, 4)
    -- NEVABOT dispara nieve al DIABLITO; al pegarle salen chispas de hielo
    lote:clear()
    local b = floor(sin(t * 3) * 2)
    sprEsc("nb1", 6, 110 + b, 3)
    local f = (t / 1.6) % 1
    local tx = 42 + f * 124
    sprEsc("tiro", tx, 122 - floor(sin(f * pi) * 14), 2)
    local golpe = f < 0.25
    sprEsc("diablo1", 168, 92 + floor(sin(t * 4 + 1) * 2), 2, true, golpe and (0.55 + 0.45 * (f / 0.25)) or 1)
    sprEsc("bola_diablo", 160, 126, 2)
    if golpe then
        local e = f / 0.25
        local CH = MENU3.CHISPAS
        for k = 1, #CH do
            caja(floor(178 + CH[k][1] * e * 18), floor(104 + CH[k][2] * e * 18), 1, 1, 0.82, 0.95, 1, 1 - e)
        end
    end
    lg.setColor(1, 1, 1, 1); lg.draw(lote)
    -- logo que se mueve (ya tenia sombra) y subtitulo en su franja
    tituloGrande("NEVABOT", 8, 4)
    lg.setColor(0, 0, 0, 0.5); lg.rectangle("fill", 58, 31, 84, 9)
    textoCentro("MAXIMOTO GAMES", 33, 1, C.hielo)
    -- cada opcion en su panel
    for i, op in ipairs(OPCIONES) do
        local s = op
        local col = C.blanco
        if op == "SIN FIN" and not save.sinFin then s = "SIN FIN (CERRADO)"; col = C.gris end
        -- if op == "DIFICULTAD" then s = "< " .. DIFS[save.dif].nombre .. " >" end   (antes)
        if op == "DIFICULTAD" then s = MENU3.DIF_TXT[save.dif] or s end   -- (menu) las flechas ya van a los lados
        if op == "SONIDO" then s = save.sonido and "SONIDO: SI" or "SONIDO: NO" end
        if op == "MUSICA" then s = save.musica and "MUSICA: SI" or "MUSICA: NO" end
        if op == "LOGROS" then s = Juego.LG.textoMenu() end   -- (logros) "LOGROS  120 PM"
        local sel = i == G.sel
        if sel and col ~= C.gris then col = C.amarillo end
        -- MENU3.opcion(48, 43 + (i - 1) * 13, 104, 11, s, sel, col)   (antes)
        if op == "FORJA" then s = Juego.V4.FJ.textoMenu() end   -- (4.0) "FORJA" o "FORJA !"
        -- MENU3.opcion(48, 41 + (i - 1) * 12, 104, 10, s, sel, col)   -- (logros) 9 opciones: un poco mas juntas   (antes)
        MENU3.opcion(48, 41 + (i - 1) * 10.8, 104, 9, s, sel, col)   -- (4.0) 10 opciones
    end
    -- barra de record y monedas (el texto solo se arma cuando cambia)
    if HUD.tRec ~= save.recordPts or HUD.tMon ~= save.monedas then
        HUD.tRec, HUD.tMon = save.recordPts, save.monedas
        HUD.tRecS = "RECORD " .. save.recordPts .. "   MONEDAS " .. save.monedas
    end
    lg.setColor(0, 0, 0, 0.62); lg.rectangle("fill", 0, 149, W, 11)
    textoCentro(HUD.tRecS, 152, 1, C.amarillo)
    local ayuda = (OPCIONES[G.sel] == "DIFICULTAD") and BOT.dif or BOT.elegir
    botones(ayuda, 188)
    -- texto("V3.0", W - 17, 3, 1, C.negro, 0.7); texto("V3.0", W - 18, 2, 1, C.rojo)   (antes)
    texto("V4.0", W - 17, 3, 1, C.negro, 0.7); texto("V4.0", W - 18, 2, 1, C.rojo)   -- (4.0)
    Juego.V3.dibujarTrofeos(163)   -- DOOMSDAY sobrevividos
end
-- (menu) PAUSA: cada opcion en su panel con flechas
function MENU3.pausa()
    Dibujo.juego()
    lg.setColor(0, 0, 0, 0.55); lg.rectangle("fill", 0, 0, W, H)
    panel(46, 58, 108, 88, C.cian)
    textoCentroSombra("PAUSA", 64, 2, C.cian)
    for i, op in ipairs(PAUSA_OPS) do
        local s = op
        if op == "SONIDO" then s = save.sonido and "SONIDO: SI" or "SONIDO: NO" end
        if op == "SKIN" then s = Juego.V3.textoSkin() end
        if op == "LOGROS" then s = Juego.LG.textoMenu() end   -- (logros)
        local sel = i == G.pausaSel
        -- MENU3.opcion(52, 82 + (i - 1) * 12, 96, 11, s, sel, sel and C.amarillo or C.blanco)   (antes)
        if op == "FORJA" then s = Juego.V4.FJ.textoMenu() end   -- (4.0)
        -- MENU3.opcion(52, 78 + (i - 1) * 11, 96, 10, s, sel, sel and C.amarillo or C.blanco)   -- (logros) 5 opciones   (antes)
        MENU3.opcion(52, 77 + (i - 1) * 10, 96, 9, s, sel, sel and C.amarillo or C.blanco)   -- (4.0) 6 opciones
    end
    -- textoCentro("L Y R: CAMBIA ARMA", 134, 1, C.gris)   (antes)
    textoCentro("L Y R: ARMA   Y: BLOQUE", 138, 1, C.gris)   -- (4.0)
    Juego.V3.dibujarTrofeos(152)
    botones(BOT.pausa, 188)
end
-- Dibujo.titulo, Dibujo.pausa = (las de arriba)   (antes)
MENU3.tituloBase, MENU3.pausaBase = Dibujo.titulo, Dibujo.pausa
Dibujo.titulo = MENU3.titulo   -- (menu)
Dibujo.pausa = MENU3.pausa     -- (menu)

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
-- ---- lo de este juego (Nevabot) ----
DMus.TONO, DMus.PULSO = 4, 0.35
DMus.BPM_DOOM, DMus.BPM_JEFE = 148, 174
DMus.ORDEN_DOOM, DMus.ORDEN_JEFE = {2, 1, 4, 3}, {2, 1, 3, 4}
DMus.CAMBIOS_DOOM, DMus.CAMBIOS_JEFE = {}, {}
-- el Doomsday vive en Juego.V3.dd; el REY DEL FIN baja en la fase "rey"
-- y "fin" (la escena de cine del final) solo llega despues de ganarle al rey
function DMus.quiere()
    local d = Juego and Juego.V3 and Juego.V3.dd
    if not d then return nil end
    if d.fase == "rey" or d.fase == "fin" then return DMus.jefe end
    return DMus.doom
end
-- la musica de siempre es MUS.actual (el juego le pone 0.55 al tocarla)
function DMus.normal() return MUS.actual end
-- AJUSTES: MUSICA SI / NO (el SONIDO apaga todo el audio solo)
function DMus.ajuste() return (save and save.musica) and 1 or 0 end
function DMus.pausado()
    if G.estado == "pausa" then return "pausa" end
    if G.estado ~= "juego" then return "menu" end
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
--   Todo se pinta UNA vez: en el atlas al cargar (ARTE.TEX.final), en los fondos al cargar
--   (ARTE.fondo envuelto) y en el escenario del piso al armarlo (ARTE.TEX.decorar). En cada
--   cuadro no se dibuja nada nuevo. Todo vive en ARTE.TEX (no gasta locales de arriba).
-- =====================================================================
ARTE.TEX = {
    -- NEVABOT y los enemigos: luz arriba a la izquierda y sombra abajo a la derecha
    PERSONAJES = {"nb1", "nb2", "nbS", "nbP", "nbAy", "nbG", "diablo1", "diablo2", "pingu1", "pingu2",
        "slime1", "slime2", "murcielago1", "murcielago2", "caballero1", "caballero2", "chispa1", "chispa2",
        "topo1", "topo2", "pincho1", "pincho2", "soplon1", "soplon2", "arana1", "arana2", "yeti1", "yeti2"},
    -- que calcomanias lleva cada zona: nieve encima, carambanos (o gotas) abajo y su color
    NIEVE = {[1] = true, [2] = true, [6] = true},
    GOTA = {[1] = {0.85, 0.95, 1}, [2] = {0.82, 0.93, 1}, [3] = {1, 0.5, 0.1}, [6] = {0.55, 0.95, 1}},
    TINTE_NIEVE = {[1] = {1, 1, 1}, [2] = {0.95, 0.97, 1}, [6] = {0.85, 0.95, 1}},
}
-- un hash fijo por lugar (no hace diagonales repetidas y no cambia entre cuadros)
function ARTE.TEX.hash(c, r) return (c * 92821 + r * 68917 + (c * r) % 13 * 7919) % 997 end
-- multiplica el color de un pixel (sin pasarse de 1)
function ARTE.TEX.mul(id, x, y, f)
    local r, g, b, a = id:getPixel(x, y)
    if a <= 0 then return end
    id:setPixel(x, y, math.min(1, r * f), math.min(1, g * f), math.min(1, b * f), a)
end
-- plataformas y paredes: motitas claras y oscuras, la orilla de abajo con sombra y una grieta en la pared
function ARTE.TEX.cuadro(id, x0, y0, z, muro)
    local T = ARTE.TEX
    for y = 0, 7 do
        for x = 0, 7 do
            local h = T.hash(x + z * 8 + (muro and 64 or 0), y + z * 3)
            local f = 1
            if muro then
                if x == 0 then f = 1.12 elseif x == 7 then f = 0.8 end
            else
                if y == 7 then f = 0.7 elseif y == 6 then f = 0.88 elseif y == 1 and z ~= 1 then f = 1.1 end
            end
            if f == 1 then
                if h % 11 == 0 then f = 1.15 elseif h % 11 == 1 then f = 0.82 end
            end
            if f ~= 1 then T.mul(id, x0 + x, y0 + y, f) end
        end
    end
    if muro then   -- grieta: raya oscura con su orilla clara abajo
        T.mul(id, x0 + 3, y0 + 2, 0.55); T.mul(id, x0 + 4, y0 + 3, 0.55); T.mul(id, x0 + 4, y0 + 4, 0.55)
        T.mul(id, x0 + 3, y0 + 3, 1.18); T.mul(id, x0 + 5, y0 + 4, 1.18)
    end
end
-- personajes: el contorno es lo transparente o lo negro que toca lo transparente
function ARTE.TEX.volumen(id, x0, y0, w, h)
    local T = ARTE.TEX
    local k = PAL.k
    local A, N = {}, {}
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local r, g, b, a = id:getPixel(x0 + x, y0 + y)
            local i = y * w + x
            A[i] = a > 0
            N[i] = a > 0 and math.abs(r - k[1]) < 0.02 and math.abs(g - k[2]) < 0.02 and math.abs(b - k[3]) < 0.02
        end
    end
    local function vacio(x, y)
        if x < 0 or y < 0 or x >= w or y >= h then return true end
        return not A[y * w + x]
    end
    local function borde(x, y)
        if vacio(x, y) then return true end
        if not N[y * w + x] then return false end
        return vacio(x - 1, y) or vacio(x + 1, y) or vacio(x, y - 1) or vacio(x, y + 1)
    end
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local i = y * w + x
            if A[i] and not N[i] then
                if borde(x, y - 1) or borde(x - 1, y) then T.mul(id, x0 + x, y0 + y, 1.16)
                elseif borde(x, y + 1) or borde(x + 1, y) then T.mul(id, x0 + x, y0 + y, 0.8) end
            end
        end
    end
end
-- (texturas) el gancho del atlas (lo llama ARTE.construir antes de hacer la imagen)
function ARTE.TEX.final(id)
    local T = ARTE.TEX
    for z = 1, NZONAS do
        local qp, qm = Q["plat" .. z], Q["muro" .. z]
        if qp then local x, y = qp.quad:getViewport(); T.cuadro(id, x, y, z, false) end
        if qm then local x, y = qm.quad:getViewport(); T.cuadro(id, x, y, z, true) end
    end
    for _, nom in ipairs(T.PERSONAJES) do
        local q = Q[nom]
        if q then local x, y, w, h = q.quad:getViewport(); T.volumen(id, x, y, w, h) end
    end
    T.hacerCalcomanias()
end
-- calcomanias de 8x8 en blanco y negro con transparencia (sirven para todas las zonas con su tinte)
function ARTE.TEX.hacerCalcomanias()
    local T = ARTE.TEX
    local d = love.image.newImageData(40, 8)
    local function p(n, x, y, v, a) d:setPixel(n * 8 + x, y, v, v, v, a) end
    -- 0: grieta
    p(0, 2, 2, 0, 0.5); p(0, 3, 3, 0, 0.5); p(0, 3, 4, 0, 0.45); p(0, 4, 5, 0, 0.4)
    p(0, 2, 3, 1, 0.25); p(0, 4, 4, 1, 0.25); p(0, 4, 6, 1, 0.2)
    -- 1: piedritas con luz arriba y sombra abajo
    p(1, 2, 3, 1, 0.35); p(1, 2, 4, 0, 0.45); p(1, 3, 4, 0, 0.35)
    p(1, 5, 2, 1, 0.3); p(1, 5, 3, 0, 0.4)
    -- 2: montoncito de nieve (se pone 3 pixeles arriba del cuadro)
    for x = 1, 6 do p(2, x, 2, 1, 1) end
    for x = 2, 5 do p(2, x, 1, 1, 1) end
    p(2, 3, 0, 1, 1); p(2, 4, 0, 1, 0.8)
    p(2, 2, 1, 1, 1); p(2, 5, 2, 0.75, 1); p(2, 6, 2, 0.75, 1)
    -- 3: carambano (o gota de lava) que cuelga abajo del cuadro
    p(3, 2, 0, 1, 0.95); p(3, 3, 0, 1, 0.95); p(3, 2, 1, 1, 0.9); p(3, 2, 2, 1, 0.75); p(3, 2, 3, 1, 0.5)
    p(3, 3, 1, 0.7, 0.8); p(3, 5, 0, 1, 0.9); p(3, 5, 1, 1, 0.6)
    -- 4: brillo chiquito (cristal o hielo)
    p(4, 3, 2, 1, 0.9); p(4, 2, 2, 1, 0.35); p(4, 4, 2, 1, 0.35); p(4, 3, 1, 1, 0.35); p(4, 3, 3, 1, 0.35)
    T.img = lg.newImage(d)
    T.img:setFilter("nearest", "nearest")
    T.q = {}
    for n = 0, 4 do T.q[n] = lg.newQuad(n * 8, 0, 8, 8, 40, 8) end
    T.lote = lg.newSpriteBatch(T.img, 400, "static")
end
-- (texturas) el gancho del escenario (lo llama Nivel.construirCanvas, una vez por piso)
function ARTE.TEX.decorar(z)
    local T = ARTE.TEX
    if not T.lote then return end
    local L = T.lote
    L:clear()
    local gota, nieve = T.GOTA[z], T.TINTE_NIEVE[z]
    for r = 1, FILAS do
        local fila, arriba, abajo = mapa[r], mapa[r - 1], mapa[r + 1]
        for c = 1, COLS do
            if fila[c] > 0 then
                local h = T.hash(c, r)
                local x, y = (c - 1) * TS, topFila(r)
                local k = h % 31
                L:setColor(1, 1, 1, 1)
                if k < 2 then L:add(T.q[0], x, y)
                elseif k < 4 then L:add(T.q[1], x, y)
                elseif k == 4 and (z == 6 or z == 2) then L:add(T.q[4], x, y) end
                local pared = c == 1 or c == COLS
                if not pared then
                    local h2 = (c * c * 31 + r * 17 + c * r * 7) % 11   -- otro hash (cuadrado: no hace filas seguidas)
                    if nieve and arriba and arriba[c] == 0 and h2 == 0 then
                        L:setColor(nieve[1], nieve[2], nieve[3], 1); L:add(T.q[2], x, y - 3)
                    end
                    if gota and abajo and abajo[c] == 0 and (h2 == 3 or h2 == 7) then
                        L:setColor(gota[1], gota[2], gota[3], 1); L:add(T.q[3], x, y + 8)
                    end
                end
            end
        end
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(L)
end
-- (texturas) los fondos de cada zona con mas detalle (se hacen una vez al cargar)
ARTE.TEX.fondoBase = ARTE.fondo
function ARTE.fondo(z)
    local cv = ARTE.TEX.fondoBase(z)
    lg.setCanvas(cv)
    local g = love.math.newRandomGenerator(z * 977 + 3)
    local function px(x, y, r, gg, b, a, w, hh) lg.setColor(r, gg, b, a); lg.rectangle("fill", x, y, w or 1, hh or 1) end
    if z == 1 then
        -- aurora tenue, nieve del suelo con montoncitos y brillitos
        for i = 0, 39 do
            local y = 26 + math.sin(i * 0.45) * 5
            px(i * 5, y, 0.4, 1, 0.75, 0.06, 5, 10); px(i * 5, y + 3, 0.5, 1, 0.85, 0.05, 5, 4)
        end
        for i = 1, 14 do local x = g:random(0, 196); px(x, 185, 1, 1, 1, 0.55, g:random(4, 9), 2); px(x + 1, 187, 0.55, 0.62, 0.85, 0.35, 5, 1) end
        for i = 1, 30 do px(g:random(0, 199), g:random(186, 199), 1, 1, 1, 0.8) end
    elseif z == 2 then
        -- ladrillos con luz arriba, sombra abajo y algunas grietas
        for y = 16, H, 8 do
            for x = 0, W, 16 do
                local ox = ((y / 8) % 2 == 0) and 0 or 8
                px(x + ox, y, 1, 0.9, 1, 0.05, 15, 1)
                px(x + ox, y + 6, 0, 0, 0, 0.12, 15, 1)
                if g:random(1, 9) == 1 then px(x + ox + g:random(3, 10), y + 2, 0, 0, 0, 0.25, 1, 3) end
            end
        end
    elseif z == 3 then
        -- brasas que suben y la roca de los volcanes con motitas
        for i = 1, 140 do px(g:random(0, 199), g:random(70, 185), 0, 0, 0, 0.18) end
        for i = 1, 40 do px(g:random(0, 199), g:random(16, 180), 1, 0.7, 0.2, 0.25 + g:random() * 0.4) end
        for x = 0, W, 4 do px(x, 184 + (x / 4) % 2, 1, 0.85, 0.3, 0.35, 2, 1) end
    elseif z == 4 then
        -- rayos de sol y franjas de bruma
        for i = 0, 5 do
            local a = i * 0.5 + 0.2
            lg.setColor(1, 1, 0.85, 0.05)
            lg.polygon("fill", 40, 40, 40 + math.cos(a) * 220, 40 + math.sin(a) * 220, 40 + math.cos(a + 0.12) * 220, 40 + math.sin(a + 0.12) * 220)
        end
        for i = 0, 4 do px(0, 120 + i * 14, 1, 1, 1, 0.05, W, 3) end
    elseif z == 6 then
        -- destellos en los cristales y polvito brillante
        for i = 1, 18 do
            local x, y = g:random(4, 196), g:random(120, 186)
            px(x, y, 1, 1, 1, 0.7); px(x - 1, y, 1, 1, 1, 0.25); px(x + 1, y, 1, 1, 1, 0.25); px(x, y - 1, 1, 1, 1, 0.25); px(x, y + 1, 1, 1, 1, 0.25)
        end
        for i = 1, 40 do px(g:random(0, 199), g:random(20, 180), 0.6, 0.9, 1, 0.3) end
    else
        -- espacio: estrellas que brillan en cruz y una nebulosa de puntitos
        for i = 1, 10 do
            local x, y = g:random(4, 196), g:random(20, 180)
            px(x, y, 1, 1, 1, 0.9); px(x - 1, y, 0.8, 0.85, 1, 0.35); px(x + 1, y, 0.8, 0.85, 1, 0.35); px(x, y - 1, 0.8, 0.85, 1, 0.35); px(x, y + 1, 0.8, 0.85, 1, 0.35)
        end
        for i = 1, 120 do
            local a = g:random() * math.pi * 2
            local d = g:random() * 38
            px(60 + math.cos(a) * d, 120 + math.sin(a) * d * 0.7, 0.75, 0.45, 1, 0.12)
        end
    end
    lg.setCanvas()
    lg.setColor(1, 1, 1, 1)
    return cv
end
-- (texturas) fin

-- =====================================================================
-- (logros) (idea de Maximo) LOGROS: GANA PUNTOS MAXIMOT
--   El modulo comun es logros.lua (el mismo en todos los juegos). Aqui esta la lista de
--   Nevabot y donde se ganan. Los 6 LOGROS de la 3.0 siguen igual (abren la SKIN CRISTAL)
--   y ahora tambien son logros nuevos con su cartel. Todo vive en Juego.LG y Juego.LGX.
-- =====================================================================
Juego.LGX = {prevK = 0, prevMon = nil}
Juego.LGX.LISTA = {
    -- tumbar enemigos (con la bola, la bomba o el globo)
    {id = "primer_tumbo",  nombre = "PRIMERA BOLA",       txt = "VENCE A TU PRIMER ENEMIGO",        pts = 10,  cuenta = "tumbar", meta = 1},
    {id = "tumbar_100",    nombre = "QUITANIEVES",        txt = "VENCE A 100 ENEMIGOS",             pts = 25,  cuenta = "tumbar", meta = 100},
    {id = "tumbar_1000",   nombre = "TORMENTA BLANCA",    txt = "VENCE A 1000 ENEMIGOS",            pts = 50,  cuenta = "tumbar", meta = 1000},
    {id = "tumbar_5000",   nombre = "ERA DE HIELO",       txt = "VENCE A 5000 ENEMIGOS",            pts = 100, cuenta = "tumbar", meta = 5000},
    {id = "combo_3",       nombre = "TRIPLE CHUZA",       txt = "HAZ UN COMBO X3 CON UNA BOLA",     pts = 10},
    {id = "combo_5",       nombre = "BOLA IMPARABLE",     txt = "HAZ UN COMBO X5 CON UNA BOLA",     pts = 25},
    {id = "bomba",         nombre = "BOMBA DE NIEVE",     txt = "USA UNA BOMBA DE NIEVE",           pts = 10},
    {id = "pocion",        nombre = "QUIMICO",            txt = "TOMA TU PRIMERA POCION",           pts = 10},
    {id = "frio",          nombre = "F R I O",            txt = "JUNTA LAS LETRAS F R I O",         pts = 25},
    -- monedas y TALLER
    {id = "monedas_50",    nombre = "ALCANCIA",           txt = "JUNTA 50 MONEDAS",                 pts = 10,  cuenta = "monedas", meta = 50},
    {id = "monedas_500",   nombre = "BOLSA DE MONEDAS",   txt = "JUNTA 500 MONEDAS EN TOTAL",       pts = 25,  cuenta = "monedas", meta = 500},
    {id = "primera_mejora", nombre = "MEJORADO",          txt = "COMPRA ALGO EN EL TALLER",         pts = 10},
    {id = "arma_nueva",    nombre = "NUEVA ARMA",         txt = "COMPRA UN ARMA NUEVA",             pts = 25},
    {id = "armas_4",       nombre = "ARSENAL HELADO",     txt = "TEN LAS 4 ARMAS NUEVAS",           pts = 50,  meta = 4},
    {id = "mejora_max",    nombre = "AL MAXIMO",          txt = "SUBE UNA MEJORA HASTA EL TOPE",    pts = 50},
    -- avance, estrellas y jefes
    {id = "piso_30",       nombre = "MEDIO CAMINO",       txt = "LLEGA AL PISO 30",                 pts = 25,  meta = 30},
    {id = "estrellas_3",   nombre = "PERFECTO",           txt = "SACA 3 ESTRELLAS EN UN PISO",      pts = 10},
    {id = "estrellas_100", nombre = "CIELO ESTRELLADO",   txt = "JUNTA 100 ESTRELLAS",              pts = 50,  meta = 100},
    {id = "jefe_1",        nombre = "ADIOS TRONCOLOSO",   txt = "VENCE A TRONCOLOSO",               pts = 25},
    {id = "jefes_3",       nombre = "CAZAJEFES",          txt = "VENCE A 3 JEFES DISTINTOS",        pts = 50,  meta = 3},
    {id = "platillo",      nombre = "INVASION FRUSTRADA", txt = "VENCE A PLATILLO X",               pts = 50},
    {id = "cristalon",     nombre = "ROMPECRISTALES",     txt = "VENCE A CRISTALON",                pts = 100},
    {id = "final",         nombre = "FIN DE LA AVENTURA", txt = "TERMINA EL JUEGO",                 pts = 100},
    {id = "sinfin",        nombre = "SIN FIN",            txt = "ABRE EL MODO SIN FIN",             pts = 25},
    {id = "sinfin_20",     nombre = "INFINITO Y MAS",     txt = "LLEGA AL PISO 20 EN SIN FIN",      pts = 50,  meta = 20},
    {id = "pts_100k",      nombre = "CIEN MIL",           txt = "HAZ 100000 PUNTOS",                pts = 25,  meta = 100000},
    -- DOOMSDAY (los 6 LOGROS de la 3.0)
    {id = "doom_1",        nombre = "SOBREVIVIENTE",      txt = "SOBREVIVE A UN DOOMSDAY",          pts = 25},
    {id = "rey_3",         nombre = "REY DESTRONADO",     txt = "VENCE AL REY DEL FIN 3 VECES",     pts = 100, meta = 3},
    {id = "ds_25",         nombre = "CAZADOR DE DOOMSITA", txt = "JUNTA 25 DOOMSITA",               pts = 25,  meta = 25},
    {id = "capa",          nombre = "CAPA REAL",          txt = "COMPRA LA CAPA DOOMSDAY",          pts = 50},
    {id = "copo",          nombre = "COPO DORADO",        txt = "ATRAPA UN COPO DORADO",            pts = 25},
    {id = "yeti",          nombre = "YETI DERRETIDO",     txt = "VENCE AL YETI ROBOT",              pts = 50},
    -- secretos (salen como ??? hasta que los ganas)
    {id = "congelado",     nombre = "CONGELADO",          txt = "PIERDE TODAS TUS VIDAS",           pts = 10,  secreto = true},
    {id = "vidas_9",       nombre = "GATO DE NIEVE",      txt = "TEN 9 VIDAS A LA VEZ",             pts = 50,  secreto = true},
    {id = "skins",         nombre = "DESFILE DE MODA",    txt = "ABRE TODAS LAS SKINS",             pts = 100, secreto = true},
    -- (4.0) CHOQUE DE PLANETAS, FORJA y COFRES
    {id = "choque",        nombre = "CHOQUE DE PLANETAS", txt = "VE CHOCAR LOS PLANETAS",           pts = 25},
    {id = "forja_1",       nombre = "PRIMERA FORJA",      txt = "FABRICA ALGO EN LA FORJA",         pts = 10},
    {id = "forja_10",      nombre = "HERRERO DE NIEVE",   txt = "FABRICA 10 COSAS EN LA FORJA",     pts = 50,  meta = 10},
    {id = "canon_ds",      nombre = "CANON DEL FIN",      txt = "FORJA EL CANON DOOMSITA",          pts = 100},
    {id = "meteoros",      nombre = "CAZAMETEOROS",       txt = "JUNTA 25 PEDAZOS DE PLANETA",      pts = 25,  meta = 25},
    {id = "cofre_ds",      nombre = "COFRE DEL FIN",      txt = "ABRE UN COFRE DOOMSITA",           pts = 50,  secreto = true},
    {id = "constructor",   nombre = "CONSTRUCTOR",        txt = "PON 10 BLOQUES EN UN PISO",        pts = 50,  secreto = true},
}
-- eventos que el juego no cuenta (una sola linea en cada lugar)
function Juego.LGX.evento(que, t)
    local LG = Juego.LG
    if not LG then return end
    if que == "frio" then LG.ganar("frio")
    elseif que == "bomba" then LG.ganar("bomba")
    elseif que == "pocion" then LG.ganar("pocion")
    elseif que == "compra" then
        LG.ganar("primera_mejora")
        if t and t.arma then LG.ganar("arma_nueva") end
    end
end
-- cada medio segundo: los contadores que el juego ya guarda
function Juego.LGX.revisar()
    local LG, X = Juego.LG, Juego.LGX
    if not save then return end
    -- enemigos tumbados: G.knocks vuelve a 0 en cada piso, se suma lo que subio
    if G.knocks < X.prevK then X.prevK = 0 end
    if G.knocks > X.prevK then LG.sumar("tumbar", G.knocks - X.prevK); X.prevK = G.knocks end
    -- monedas ganadas: lo que sube save.monedas (el TALLER solo las baja)
    if not X.prevMon then X.prevMon = save.monedas end
    if save.monedas > X.prevMon then LG.sumar("monedas", save.monedas - X.prevMon) end
    X.prevMon = save.monedas
    if G.estado == "juego" or G.estado == "pausa" then
        if G.comboMax >= 3 then LG.ganar("combo_3") end
        if G.comboMax >= 5 then LG.ganar("combo_5") end
        if G.vidas >= 9 then LG.ganar("vidas_9") end
    end
    if G.estado == "gameover" then LG.ganar("congelado") end
    -- TALLER
    local na, tope = 0, false
    for _, t in ipairs(TALLER) do
        local nv = save[t.id] or 0
        if t.arma and nv >= 1 then na = na + 1 end
        if not t.consumible and t.precios and #t.precios > 1 and nv >= #t.precios then tope = true end
    end
    if na >= 1 then LG.ganar("arma_nueva") end
    LG.progreso("armas_4", na)
    if tope then LG.ganar("mejora_max") end
    -- avance
    LG.progreso("piso_30", save.maxPiso or 1)
    local est, tres = 0, false
    for i = 1, NPISOS do local e = save.est[i] or 0; est = est + e; if e >= 3 then tres = true end end
    if tres then LG.ganar("estrellas_3") end
    LG.progreso("estrellas_100", est)
    local nj = 0
    for i = 1, NZONAS do if save.jefes[i] then nj = nj + 1 end end
    if save.jefes[1] then LG.ganar("jefe_1") end
    LG.progreso("jefes_3", nj)
    if save.jefes[5] then LG.ganar("platillo") end
    if save.jefes[6] then LG.ganar("cristalon") end
    if (save.finales or 0) >= 1 then LG.ganar("final") end
    if save.sinFin then LG.ganar("sinfin") end
    LG.progreso("sinfin_20", save.recordSF or 0)
    local pts = save.recordPts or 0
    if (G.estado == "juego" or G.estado == "pausa") and G.puntos > pts then pts = G.puntos end
    LG.progreso("pts_100k", pts)
    -- los 6 LOGROS de la 3.0 (Juego.V3.LOGROS) tambien dan su logro nuevo
    if (save.doomsday or 0) >= 1 then LG.ganar("doom_1") end
    LG.progreso("rey_3", save.doomsday or 0)
    LG.progreso("ds_25", save.dsTotal or 0)
    if (save.capa or 0) >= 1 then LG.ganar("capa") end
    if (save.copos or 0) >= 1 then LG.ganar("copo") end
    if (save.yetis or 0) >= 1 then LG.ganar("yeti") end
    -- secreto: todas las skins abiertas
    local todas = true
    for _, sk in ipairs(Juego.V3.SKINS) do if not sk.abierta() then todas = false; break end end
    if todas then LG.ganar("skins") end
    if Juego.V4 then Juego.V4.revisarLogros(LG) end   -- (4.0) FORJA y PEDAZOS DE PLANETA
end
Juego.LG = require("logros")
Juego.LG.iniciar({
    juego = "nevabot", ancho = W, alto = H,
    lista = Juego.LGX.LISTA,
    fondo = function() Dibujo.fondoMenu() end,   -- el mismo fondo del titulo (la luna y la nieve que cae)
    actualizarFondo = function(dt) tiempo = tiempo + dt; Juego.actualizarAmbiente(dt) end,
    revisar = Juego.LGX.revisar,
    sonarMenu = function() sonar(SFX.menu) end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = {0.03, 0.04, 0.1}},
})
Juego.LG.enganchar()
-- la opcion LOGROS en el TITULO (antes de SALIR) y en la PAUSA (antes de SALIR AL MENU)
table.insert(OPCIONES, #OPCIONES, "LOGROS")
table.insert(PAUSA_OPS, #PAUSA_OPS, "LOGROS")
-- (logros) fin

-- =====================================================================
-- (4.0) ACTUALIZACION 4.0 "DOOMSDAY: CHOQUE DE PLANETAS"  (ideas de Maximo)
--   * DOOMSDAY 2: empieza con la escena de DOS PLANETAS QUE CHOCAN y el REY DEL FIN con su MASCARA
--     DE METAL y TRAJE AZUL (evento.lua, el mismo en todos los juegos). En vez de carambanos caen
--     PEDAZOS DE PLANETA ardiendo, ruedan PLANETAS CHIQUITOS y llegan METEORINES.
--   * Evento por TIEMPO LIMITADO: hasta el 28 de febrero de 2027. Despues ya no llega el DOOMSDAY.
--   * LA FORJA (forja.lua): con DOOMSITA, PEDAZOS DE PLANETA y MONEDAS se fabrican canones, el
--     TALADRO DOOMSITA, ARMADURAS, MUNICION, BLOQUES (Y los pone) y OBJETOS.
--     Se abre en el TITULO, en la PAUSA (START) y en el TALLER (X).
--   * COFRES (nuevos en NEVABOT): MADERA, HIERRO y ORO en los pisos, DOOMSITA al vencer al REY,
--     y el PISO DEL TESORO con 4 cofres.
--   Todo vive en Juego.V4 (no gasta locales de arriba).
-- =====================================================================
Juego.V4 = {
    cofres = {},        -- cofres del piso {x, y, tipo, t, abierto}
    objetos = {},       -- TORRETAS y TRAMPOLINES puestos
    BLOQUES = {"bloque", "torreta", "trampolin"},
    NOMBRE = {bloque = "BLOQUE", torreta = "TORRETA", trampolin = "TRAMPOLIN"},
    bloque = 1, puestos = 0, armaPiso = false, armT = 0, meteoT = 6, espera = 0,
    ROSA = {1, 0.35, 0.6}, METEORO = {1, 0.5, 0.2},
    NOVEDAD = {"NUEVO 4.0: CHOQUE DE PLANETAS!", "NUEVO 4.0: FORJA, COFRES Y BLOQUES!"},
    nCuadro = 0,
}
Juego.V4.EV = require("evento")
TECLA_BOTON.g = "bloque"   -- en la PC la tecla G pone el bloque (en la consola es el boton Y)

-- ---------------------------------------------------------------- dibujos nuevos (al atlas, una sola vez)
-- colores propios: las claves largas no chocan con las letras de PAL
Juego.V4.PAL_COFRE = {
    madera   = {W = {0.62, 0.38, 0.18}, L = {0.8, 0.54, 0.28}, D = {0.4, 0.22, 0.1}, M = {0.5, 0.52, 0.6}, H = {0.88, 0.9, 0.95}, K = {0.98, 0.8, 0.22}, Y = {1, 1, 0.75}},
    hierro   = {W = {0.46, 0.5, 0.58}, L = {0.66, 0.7, 0.8}, D = {0.3, 0.32, 0.4}, M = {0.22, 0.24, 0.3}, H = {0.92, 0.94, 1}, K = {0.45, 0.85, 1}, Y = {1, 1, 1}},
    oro      = {W = {0.96, 0.72, 0.16}, L = {1, 0.9, 0.42}, D = {0.7, 0.46, 0.06}, M = {0.78, 0.18, 0.2}, H = {1, 1, 0.8}, K = {0.85, 0.12, 0.2}, Y = {1, 0.65, 0.65}},
    doomsita = {W = {0.46, 0.14, 0.62}, L = {0.68, 0.32, 0.9}, D = {0.26, 0.05, 0.38}, M = {0.92, 0.14, 0.3}, H = {1, 0.62, 0.82}, K = {1, 0.3, 0.5}, Y = {1, 1, 1}},
}
for tipo, p in pairs(Juego.V4.PAL_COFRE) do for k, c in pairs(p) do PAL[tipo .. k] = c end end
PAL.roca, PAL.rocaC, PAL.rocaO, PAL.lava, PAL.lavaC = {0.42, 0.26, 0.2}, {0.62, 0.42, 0.34}, {0.25, 0.14, 0.12}, {1, 0.5, 0.12}, {1, 0.86, 0.32}
-- un lienzo chiquito para pintar pixel por pixel
function Juego.V4.lienzo(w, h)
    local g = {}
    function g.p(x, y, k) if x >= 0 and y >= 0 and x < w and y < h then g[y * w + x] = k end end
    function g.r(x, y, rw, rh, k) for j = y, y + rh - 1 do for i = x, x + rw - 1 do g.p(i, j, k) end end end
    function g.e(cx, cy, rx, ry, k)
        for j = 0, h - 1 do for i = 0, w - 1 do
            local dx, dy = (i - cx) / rx, (j - cy) / ry
            if dx * dx + dy * dy <= 1 then g.p(i, j, k) end
        end end
    end
    function g.l(x0, y0, x1, y1, k)
        local n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i = 0, n do g.p(floor(x0 + (x1 - x0) * i / n + 0.5), floor(y0 + (y1 - y0) * i / n + 0.5), k) end
    end
    function g.def(id, alto) return {id = id, w = w, h = alto or h, pix = function(x, y) return g[y * w + x] end} end
    return g
end
-- un cofre de 14x12: tapa con brillo, vetas, flejes con remaches, candado y cerradura
function Juego.V4.dibCofre(tipo, abierto)
    local g = Juego.V4.lienzo(14, 12)
    local W1, L, D, M, H1, K, Y = tipo .. "W", tipo .. "L", tipo .. "D", tipo .. "M", tipo .. "H", tipo .. "K", tipo .. "Y"
    if abierto then
        g.r(1, 0, 12, 1, D); g.r(0, 1, 14, 2, W1); g.r(2, 1, 3, 1, D); g.r(8, 2, 4, 1, D)
        g.r(0, 3, 14, 2, "k")
        for k = 0, 4 do g.p(2 + k * 2 + (k % 2), 3 + (k % 2), (k % 2 == 0) and K or Y) end   -- el tesoro que brilla
        g.p(6, 3, "w")
    else
        g.r(1, 0, 12, 1, L); g.r(0, 1, 14, 3, W1)
        g.r(1, 1, 1, 3, L); g.r(3, 2, 3, 1, D); g.r(8, 1, 3, 1, D); g.r(9, 3, 3, 1, D)
        g.r(0, 4, 14, 1, D)
    end
    g.r(0, 5, 14, 6, W1)
    g.r(1, 6, 3, 1, D); g.r(8, 7, 4, 1, D); g.r(3, 9, 3, 1, D); g.r(9, 10, 2, 1, D)
    g.r(0, 11, 14, 1, D)
    for _, x in ipairs({2, 11}) do   -- flejes de metal con remaches
        g.r(x, 0, 1, 12, M)
        g.p(x, 1, H1); g.p(x, 6, H1); g.p(x, 10, H1)
    end
    if abierto then g.r(5, 5, 4, 3, K); g.p(5, 5, Y)
    else g.r(5, 3, 4, 4, K); g.p(5, 3, Y); g.p(6, 5, "k"); g.p(7, 5, "k"); g.p(6, 6, "k") end
    return g
end
TIPOS.meteorin = {nombre = "METEORIN", spr = "meteorin", vel = 36, mover = "rebota", armadura = 0.8, mancha = "lava"}
NOM.anim.meteorin = {"meteorin1", "meteorin2"}; NOM.bola.meteorin = "bola_meteorin"
Juego.V4.defsBase = ARTE.defs
function ARTE.defs()
    local V4 = Juego.V4
    local D = V4.defsBase()
    -- (antes) el carambano y la bola gigante eran de nieve: ahora son PEDAZOS DE PLANETA
    for i, d in ipairs(D) do
        if d.id == "carambano" then
            local g = V4.lienzo(5, 7)
            g.p(2, 0, "lavaC"); g.p(1, 1, "lava"); g.p(3, 1, "lava"); g.p(2, 1, "lavaC"); g.r(1, 2, 3, 1, "lava")
            g.e(2, 4.5, 2.4, 2.3, "roca"); g.p(1, 4, "lavaC"); g.p(2, 5, "lava"); g.p(3, 5, "rocaO"); g.p(3, 6, "rocaO")
            D[i] = g.def("carambano")
        elseif d.id == "bolaGig" then
            local g = V4.lienzo(14, 14)
            g.e(6.5, 6.5, 6.9, 6.9, "roca"); g.e(8, 8, 5, 5, "rocaO"); g.e(6, 6, 4.4, 4.4, "roca"); g.e(4, 4, 2, 2, "rocaC")
            g.l(1, 7, 5, 9, "lava"); g.l(5, 9, 8, 5, "lava"); g.l(8, 5, 12, 7, "lava"); g.l(5, 9, 6, 13, "lava"); g.p(5, 9, "lavaC"); g.p(8, 5, "lavaC")
            D[i] = g.def("bolaGig")
        end
    end
    for tipo in pairs(V4.PAL_COFRE) do
        local c = V4.dibCofre(tipo, false)
        D[#D + 1] = c.def("cofre_" .. tipo)
        D[#D + 1] = V4.dibCofre(tipo, true).def("cofreA_" .. tipo)
        D[#D + 1] = c.def("cofreT_" .. tipo, 5)   -- la tapa sola (sale volando al abrir)
    end
    -- PEDAZO DE PLANETA (se junta), BLOQUE DE PLANETA, TORRETA DE CRISTAL y TRAMPOLIN
    local g = V4.lienzo(7, 7)
    g.e(3, 3, 3.3, 3, "roca"); g.e(4, 4, 2, 1.8, "rocaO"); g.l(0, 3, 3, 4, "lava"); g.l(3, 4, 5, 1, "lava"); g.p(3, 4, "lavaC"); g.p(2, 1, "rocaC")
    D[#D + 1] = g.def("v4_meteoro")
    g = V4.lienzo(8, 8)
    g.r(0, 0, 8, 8, "roca"); g.r(0, 0, 8, 2, "rocaC"); g.r(0, 7, 8, 1, "rocaO"); g.r(7, 2, 1, 6, "rocaO")
    g.l(1, 2, 3, 5, "lava"); g.l(3, 5, 6, 3, "lava"); g.p(3, 5, "lavaC")
    D[#D + 1] = g.def("v4_bloque"); D[#D].borde = false
    g = V4.lienzo(10, 12)
    g.r(1, 9, 8, 3, "G"); g.r(1, 9, 8, 1, "g"); g.r(3, 6, 4, 3, "g"); g.e(4.5, 3.5, 3.6, 3.4, "c"); g.r(3, 1, 2, 2, "w"); g.r(7, 3, 3, 2, "W")
    D[#D + 1] = g.def("v4_torreta")
    g = V4.lienzo(12, 6)
    g.r(0, 0, 12, 2, "r"); g.r(0, 0, 12, 1, "m"); g.r(2, 2, 2, 3, "g"); g.r(8, 2, 2, 3, "g"); g.r(5, 3, 2, 1, "G"); g.r(0, 5, 12, 1, "G")
    D[#D + 1] = g.def("v4_trampolin")
    -- METEORIN (enemigo nuevo): roca ardiente con ojos enojados
    for f = 1, 2 do
        g = V4.lienzo(10, 10)
        for k = 0, 4 do g.r(k * 2, ((k + f) % 2 == 0) and 0 or 2, 2, 4, (k % 2 == 0) and "lava" or "lavaC") end
        g.e(4.5, 5.8, 4.9, 4.2, "roca"); g.e(6, 7.5, 3, 2.2, "rocaO"); g.l(1, 6, 3, 9, "lava"); g.l(8, 5, 8, 8, "lava")
        g.r(2, 4, 2, 2, "w"); g.r(6, 4, 2, 2, "w"); g.p(3, 5, "k"); g.p(6, 5, "k"); g.p(2, 3, "k"); g.p(3, 3, "k"); g.p(6, 3, "k"); g.p(7, 3, "k")
        g.r(4, 8, 2, 1, "lavaC")
        D[#D + 1] = g.def("meteorin" .. f)
    end
    return D
end

-- ---------------------------------------------------------------- DOOMSDAY 2: choque de planetas, MASCARA DE METAL y tiempo limitado
-- el REY DEL FIN con su MASCARA (antes: el robot azul de V3.dibujarRey, que se queda arriba)
Juego.V4.reyBase = V3.dibujarRey
function V3.dibujarRey(cx, y, s, flash)
    local R = V3.dd and V3.dd.rey
    Juego.V4.EV.dibujarVillano(cx, y, s * 0.85, tiempo, (R and R.furia) and "furia" or "parado", flash)
    lg.setColor(1, 1, 1, 1)
end
V3.DICE_INI = {{"JA JA JA JA!", "SOY EL REY DEL FIN!"}, {"HICE CHOCAR", "LOS PLANETAS!"}, {"HA LLEGADO EL", "DOOMSDAY!"}}
-- ESCENA DE CINE nueva (antes: V3.dibujarCine, solo el rey)
Juego.V4.cineBase = V3.dibujarCine
function V3.dibujarCine()
    local V4, c = Juego.V4, V3.cine
    local ini = c.tipo == "ini"
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, H)
    if ini then
        V4.EV.dibujarChoque(c.t, 0, 24, W, 140, 1)
        if c.t > 2 and Juego.LG then Juego.LG.ganar("choque") end   -- (logros)
        local k = clamp((c.t - 1.5) * 2.2, 0, 1)   -- primero se ven los planetas; con el choque sale el
        V4.EV.dibujarVillano(42, 60 - floor((1 - k) * 110), 1.7, c.t, "risa", false)
    else
        V4.EV.dibujarChoque(3.4, 0, 24, W, 140, 0.3)
        lg.setColor(0, 0, 0, 0.45); lg.rectangle("fill", 0, 24, W, 140)
        V4.EV.dibujarVillano(W / 2, 54 + max(0, c.t - 3.2) * 34, 2, c.t, "derrota", floor(tiempo * 12) % 2 == 0 and c.t < 2.4)
    end
    lg.setColor(0, 0, 0, 1); lg.rectangle("fill", 0, 0, W, 28); lg.rectangle("fill", 0, H - 38, W, 38)
    lg.setColor(1, 0.25, 0.25, 0.8); lg.rectangle("fill", 0, 27, W, 1); lg.rectangle("fill", 0, H - 38, W, 1)
    textoCentro(ini and ((c.t > 1.6) and "LOS PLANETAS CHOCARON!" or "!! DOOMSDAY !!") or "FIN DEL DOOMSDAY", 6, 1, (floor(tiempo * 6) % 2 == 0) and C.rojo or C.amarillo)
    textoCentro("EL REY DEL FIN DICE:", 17, 1, C.azul)
    local d = c.dice[c.frase] or c.dice[1]
    local col = ini and C.amarillo or C.blanco
    textoCentro(d[1], H - 32, 2, col)
    textoCentro(d[2], H - 17, 2, col)
end
Juego.V4.empezarBase = V3.empezarDoom
function V3.empezarDoom()
    if not Juego.V4.EV.activo() then return end   -- el evento ya termino
    Juego.V4.EV.limpiarLluvia()
    Juego.V4.meteoT = 6
    Juego.V4.empezarBase()
end
Juego.V4.ganarBase = V3.ganarDoom
function V3.ganarDoom()
    local rey = V3.dd and (V3.dd.fase == "rey" or V3.dd.fase == "fin")
    Juego.V4.ganarBase()
    Juego.V4.EV.limpiarLluvia()
    Juego.V4.cofreCerca(rey and "doomsita" or "oro")   -- el REY deja su cofre
end

-- ---------------------------------------------------------------- COFRES
Juego.V4.AVISO_COFRE = {madera = "COFRE DE MADERA!", hierro = "COFRE DE HIERRO!", oro = "COFRE DE ORO!", doomsita = "COFRE DOOMSITA!"}
function Juego.V4.ponerCofre(x, pie, tipo)
    local V4 = Juego.V4
    local k = {x = clamp(floor(x), XMIN, XMAX - 14), y = pie - 12, w = 14, h = 12, tipo = tipo, t = 0, abierto = false}
    V4.cofres[#V4.cofres + 1] = k
    return k
end
function Juego.V4.azar() local r = rnd(); return (r < 0.6) and "madera" or ((r < 0.88) and "hierro" or "oro") end
function Juego.V4.ponerCofres()
    local V4 = Juego.V4
    local cuantos = 0
    if V4.tesoro or (not V3.dd and rnd() < 0.04) then cuantos = 4; V4.tesoro = nil; avisar("PISO DEL TESORO! 4 COFRES", C.amarillo, 2.4)
    elseif rnd() < 0.45 then cuantos = 1 end
    if cuantos == 0 then return end
    local lugares = {}   -- dos cuadros de plataforma juntos
    for _, r in ipairs(FILAS_PLAT) do
        for c = 3, COLS - 3 do if mapa[r][c] > 0 and mapa[r][c + 1] > 0 then lugares[#lugares + 1] = {r, c} end end
    end
    for _ = 1, cuantos do
        for _ = 1, 8 do
            if #lugares == 0 then return end
            local l = table.remove(lugares, rnd(1, #lugares))
            local x, pie = (l[2] - 1) * TS + 1, topFila(l[1])
            local libreAhi = true
            for _, o in ipairs(V4.cofres) do if o.y == pie - 12 and abs(o.x - x) < 18 then libreAhi = false end end
            if libreAhi then V4.ponerCofre(x, pie, V4.azar()); break end
        end
    end
end
function Juego.V4.cofreCerca(tipo)   -- un cofre en el piso de abajo, a un lado de NEVABOT
    local k = Juego.V4.ponerCofre((P.x > 100) and (P.x - 40) or (P.x + 32), SUELO, tipo)
    k.doom = true
    estallido(k.x + 7, k.y + 6, 18, 1, 0.5, 0.8, 80, 0.6)
    avisar((tipo == "doomsita") and "EL REY DEJO UN COFRE DOOMSITA!" or "SALIO UN COFRE DE ORO!", C.rosa, 2.6)
    return k
end
function Juego.V4.abrirCofre(k)
    if k.abierto then return end
    k.abierto = true; k.t = 0
    local x, y, n = k.x + 4, k.y - 2, k.tipo
    local col = Juego.V4.PAL_COFRE[n].K
    sonar(SFX.compra); sonar(SFX.letra, 1.2)
    textoFlotante(Juego.V4.AVISO_COFRE[n], k.x + 7, k.y - 12, (n == "doomsita") and C.rosa or C.amarillo)
    estallido(k.x + 7, k.y + 2, 16, col[1], col[2], col[3], 80, 0.6)
    local mon, met = 3, 1
    if n == "hierro" then mon, met = 5, 2; Juego.premio("pocion", x, y, rnd(1, #POCIONES))
    elseif n == "oro" then
        mon, met = 8, 3
        Juego.premio("pocion", x, y, V3.POCION)
        for i = 1, 4 do if not G.letras[i] then Juego.premio("letra", x, y, i); break end end
    elseif n == "doomsita" then
        mon, met = 8, 3
        local ds = rnd(3, 5)
        save.doomsita = min(99999, (save.doomsita or 0) + ds)
        save.dsTotal = min(9999999, (save.dsTotal or 0) + ds)
        textoFlotante("+" .. ds .. " DOOMSITA", k.x + 7, k.y - 20, C.rosa)
        if Juego.LG then Juego.LG.ganar("cofre_ds") end
        guardar()
    end
    for i = 1, mon do Juego.premio("moneda", x + (i % 4) * 2, y) end
    for i = 1, met do Juego.premio("meteoro", x + i * 2, y) end
end
Juego.V4.recogerBase = Juego.recoger
function Juego.recoger(p)
    if p.tipo == "meteoro" then   -- PEDAZO DE PLANETA: para la FORJA
        local F = Juego.V4.FJ
        p.activo = false
        F.agregar("meteoro", 1); F.agregar("meteototal", 1)
        textoFlotante("+1 PLANETA", p.x + 3, p.y - 6, Juego.V4.METEORO)
        sonar(SFX.letra, 0.8)
        estallido(p.x + 3, p.y + 3, 6, 1, 0.5, 0.15, 45, 0.35)
        return
    end
    Juego.V4.recogerBase(p)
end
-- los enemigos vencidos a veces sueltan un PEDAZO DE PLANETA (los METEORINES siempre)
Juego.V4.golpearBase = Ene.golpear
function Ene.golpear(f, fuente, dir)
    local x, y = f.x, f.y
    Juego.V4.golpearBase(f, fuente, dir)
    if f.tipo == "meteorin" or rnd() < 0.1 then Juego.premio("meteoro", x, y) end
end
Juego.V4.romperBase = Bola.romper
function Bola.romper(e)
    local met, x, y = e.tipo == "meteorin", e.x, e.y
    Juego.V4.romperBase(e)
    if met then Juego.premio("meteoro", x, y) end
end

-- ---------------------------------------------------------------- LA FORJA: lo que hace cada cosa
Juego.V4.velBase = velJugador
velJugador = function()   -- BOTAS COHETE
    local v = Juego.V4.velBase()
    return Juego.V4.FJ.tiene("botas_cohete") and v * 1.15 or v
end
Juego.V4.tiroBase = Jugador.tiro
function Jugador.tiro(modo, vx, vy, vida, poder, w)
    local V4 = Juego.V4
    local F = V4.FJ
    local ds = F.tiene("canon_ds")
    if ds then poder = poder * 1.8 elseif F.tiene("canon_planeta") then poder = poder * 1.3 end
    local t = V4.tiroBase(modo, vx, vy, vida, poder, w)
    if not t then return nil end
    t.perfora = ds and modo ~= "granizo"   -- CANON DOOMSITA: los tiros atraviesan
    if not V4.balaLista and F.usar("balas_planeta") then V4.balaLista = true end
    t.v4 = V4.balaLista   -- BALA DE PLANETA: el doble de nieve
    if t.v4 then t.poder = t.poder * 2 end
    return t
end
Juego.V4.dispararBase = Jugador.disparar
function Jugador.disparar()
    Juego.V4.balaLista = false
    Juego.V4.dispararBase()
    Juego.V4.balaLista = false
end
-- TALADRO DOOMSITA: las bolas rebotan 2 veces mas y le quitan 3 mas a los jefes
function Juego.V4.rebotes() return Juego.V4.FJ.tiene("taladro_ds") and 6 or 4 end
Juego.V4.danarBase = Jefe.danar
function Jefe.danar(d, fuente)
    if fuente == "bola" and Juego.V4.FJ.tiene("taladro_ds") then d = d + 3 end
    Juego.V4.danarBase(d, fuente)
end
-- ARMADURAS: aguantan un golpe (la de PLANETA uno por piso, la DOOMSITA uno cada 15 segundos)
function Juego.V4.armaduraLista()
    local V4 = Juego.V4
    if V4.FJ.tiene("armadura_ds") then return V4.armT <= 0 end
    return V4.FJ.tiene("armadura_planeta") and not V4.armaPiso
end
Juego.V4.herirBase = Jugador.herir
function Jugador.herir()
    if P.muerto or P.inv > 0 or P.escudoT > 0 or P.globoT > 0 then return end
    local V4 = Juego.V4
    if V4.armaduraLista() then
        V4.armT = 15; V4.armaPiso = true
        P.inv = 1.5
        textoFlotante("ARMADURA!", P.x + 4, P.y - 10, V4.ROSA)
        sonar(SFX.rebote, 0.8); sonar(SFX.jefeGolpe)
        estallido(P.x + 4, P.y + 5, 14, 0.8, 0.35, 1, 70, 0.5)
        return
    end
    V4.herirBase()
end
-- CORAZON DE PLANETA: si se te acaban las vidas, sigues con una
Juego.V4.morirBase = Juego.trasMorir
function Juego.trasMorir()
    if G.vidas <= 1 and Juego.V4.FJ.usar("corazon_planeta") then
        G.vidas = 2
        avisar("EL CORAZON DE PLANETA TE SALVO!", C.rosa, 2.4)
        sonar(SFX.vida)
    end
    Juego.V4.morirBase()
end
-- BOMBA DOOMSITA: con ABAJO + X. Tumba a todos y le quita 8 a los jefes
function Juego.V4.bombaDS()
    if P.muerto or not Juego.V4.FJ.usar("bomba_ds") then return false end
    G.flash = 0.4; G.temblor = 0.5
    sonar(SFX.bomba, 0.6); sonar(SFX.explota)
    P.combo = 0
    for i = 1, #ENE do
        local e = ENE[i]
        if e.activo and e.estado ~= "golpeado" and e.estado ~= "rodando" then
            if e.estado == "bola" then Bola.romper(e) else e.oculto = false; Ene.golpear(e, P, dirHacia(e.x - P.x)) end
        end
    end
    P.combo = 0
    for i = 1, #FUEGOS do FUEGOS[i].activo = false end
    if B.activo and not B.muriendo then Jefe.danar(8, "bombaDS") end
    if V3.dd and V3.dd.fase == "rey" then V3.dd.rey.hp = V3.dd.rey.hp - 8; V3.dd.rey.flash = 0.3 end
    if V3.YETI.activo then V3.YETI.hp = V3.YETI.hp - 8; V3.YETI.flash = 0.2 end
    for k = 1, 20 do local a = k / 20 * pi * 2; particula(P.x + 4, P.y + 5, cos(a) * 150, sin(a) * 150, 0.7, 0.9, 0.3, 1, 0, 2) end
    return true
end

-- ---------------------------------------------------------------- BLOQUES: BLOQUE DE PLANETA, TORRETA y TRAMPOLIN
function Juego.V4.hayBloques()
    local F = Juego.V4.FJ
    return F.cantidad("bloque") + F.cantidad("torreta") + F.cantidad("trampolin") > 0
end
function Juego.V4.cambiarBloque(callado)
    local V4 = Juego.V4
    for k = 1, 3 do
        local b = (V4.bloque + k - 1) % 3 + 1
        if V4.FJ.cantidad(V4.BLOQUES[b]) > 0 then V4.bloque = b; break end
    end
    if not callado then sonar(SFX.menu); textoFlotante(V4.NOMBRE[V4.BLOQUES[V4.bloque]], P.x + 4, P.y - 10, C.cian) end
end
function Juego.V4.agregarTope(top)   -- la lista de alturas donde se puede aterrizar (en orden)
    for i = 1, NTOPES do if abs(TOPES[i] - top) < 0.1 then return end end
    NTOPES = NTOPES + 1
    local i = NTOPES
    while i > 1 and TOPES[i - 1] > top do TOPES[i] = TOPES[i - 1]; i = i - 1 end
    TOPES[i] = top
end
-- BLOQUE: una plataforma de 2 cuadros. En el suelo sale enfrente y arriba (para subirte); en el aire, bajo tus pies
function Juego.V4.ponerBloque()
    local V4 = Juego.V4
    local pie = P.y + P.h
    local r, c
    if P.suelo then
        r = floor((pie - TOP) / TS + 0.5) + 1 - 3
        c = floor((P.x + 4) / TS) + 1 + P.dir * 2
        if P.dir < 0 then c = c - 1 end
    else
        r = floor((pie - TOP) / TS) + 2
        c = floor((P.x + P.w / 2 - 4) / TS) + 1
    end
    c = clamp(c, 2, COLS - 2)
    if r < 3 or r >= FILAS then return false end
    if mapa[r][c] > 0 and mapa[r][c + 1] > 0 then return false end
    lg.push("all")
    lg.reset(); lg.setCanvas(ARTE.escenario)
    for k = c, c + 1 do
        if mapa[r][k] == 0 then
            mapa[r][k] = 1
            lg.setColor(0, 0, 0, 0.35); lg.rectangle("fill", (k - 1) * TS + 1, topFila(r) + 8, 8, 2)
            lg.setColor(1, 1, 1, 1); lg.draw(ARTE.img, Q.v4_bloque.quad, (k - 1) * TS, topFila(r))
        end
    end
    lg.pop()
    V4.agregarTope(topFila(r))
    estallido(c * TS, topFila(r) + 4, 8, 1, 0.5, 0.15, 40, 0.35)
    return true
end
function Juego.V4.usarBloque()
    local V4 = Juego.V4
    local F = V4.FJ
    if P.muerto or P.globoT > 0 or V3.cine or G.fase == "resultado" then return end
    if G.entrada.arriba then V4.cambiarBloque(); return end
    if F.cantidad(V4.BLOQUES[V4.bloque]) <= 0 then V4.cambiarBloque(true) end
    local id = V4.BLOQUES[V4.bloque]
    if F.cantidad(id) <= 0 then return end
    local ok = false
    if id == "bloque" then ok = V4.ponerBloque()
    elseif P.suelo and #V4.objetos < 6 then
        local w = (id == "torreta") and 10 or 12
        local h = (id == "torreta") and 12 or 6
        local x = clamp(P.x + 4 - w / 2 + P.dir * 12, XMIN, XMAX - w)
        local pie = P.y + P.h
        if pie >= SUELO - 0.5 or apoyo(x, w, pie) then
            V4.objetos[#V4.objetos + 1] = {tipo = id, x = x, y = pie - h, w = w, h = h, t = (id == "torreta") and 20 or 60, cd = 0.5, dir = P.dir, sal = 0}
            ok = true
        end
    end
    if not ok then sonar(SFX.no); textoFlotante("AQUI NO CABE", P.x + 4, P.y - 10, C.gris); return end
    F.usar(id)
    V4.puestos = V4.puestos + 1
    sonar(SFX.patada, 1.3)
    if V4.puestos >= 10 and Juego.LG then Juego.LG.ganar("constructor") end
end
function Juego.V4.torretaTira(o)   -- la TORRETA le tira nieve al enemigo mas cercano
    local ox, oy = o.x + 5, o.y + 3
    local mejor, md
    for k = 1, #ENE do
        local e = ENE[k]
        if e.activo and e.estado == "vivo" and not e.oculto then
            local d = (e.x - ox) ^ 2 + (e.y - oy) ^ 2
            if d < 110 * 110 and (not md or d < md) then mejor, md = e, d end
        end
    end
    if not mejor and B.activo and not B.muriendo then mejor = B end
    if not mejor and V3.YETI.activo then mejor = V3.YETI end
    if not mejor and V3.dd and V3.dd.fase == "rey" then mejor = V3.dd.rey end
    local t = mejor and libre(TIROS)
    o.cd = 0.15
    if not t then return end
    local dx, dy = mejor.x + mejor.w / 2 - ox, mejor.y + mejor.h / 2 - oy
    local d = max(1, sqrt(dx * dx + dy * dy))
    t.activo = true; t.modo = "normal"; t.grande = false; t.w = 4; t.h = 4; t.x = ox; t.y = oy
    t.vx = dx / d * 170; t.vy = dy / d * 170; t.vida = 0.75; t.poder = 1; t.giro = 0; t.dir0 = 1
    t.vuelve = false; t.perfora = false; t.v4 = false
    o.cd = 0.6; o.dir = (dx >= 0) and 1 or -1
    sonar(SFX.disparo, 1.3)
end
function Juego.V4.actualizarObjetos(dt)
    local O = Juego.V4.objetos
    for i = #O, 1, -1 do
        local o = O[i]
        o.t = o.t - dt; o.sal = max(0, o.sal - dt)
        if o.t <= 0 then
            estallido(o.x + o.w / 2, o.y + 4, 8, 0.6, 0.9, 1, 50, 0.4)
            table.remove(O, i)
        elseif o.tipo == "trampolin" then   -- salto altisimo al caerle encima
            if not P.muerto and P.globoT <= 0 and P.vy >= 0 and P.x + P.w > o.x and P.x < o.x + o.w and P.y + P.h >= o.y and P.y + P.h <= o.y + o.h + 2 then
                P.vy = SALTO * 1.4; P.suelo = false; P.vioA = false; P.bufSalto = 0; P.dobleUsado = false
                o.sal = 0.2
                sonar(SFX.salto, 0.7)
                estallido(o.x + 6, o.y, 8, 1, 0.5, 0.7, 50, 0.3)
            end
        else
            o.cd = o.cd - dt
            if o.cd <= 0 then Juego.V4.torretaTira(o) end
        end
    end
end

-- ---------------------------------------------------------------- cada piso y cada paso
Juego.V4.cargarBase = Juego.cargarPiso
function Juego.cargarPiso(n)
    local V4 = Juego.V4
    V4.cofres, V4.objetos = {}, {}
    V4.puestos, V4.armaPiso, V4.espera = 0, false, 0
    V4.cargarBase(n)
    if not G.esJefe then V4.ponerCofres() end
end
-- METEORINES: en el VOLCAN y en el ESPACIO siempre pueden salir; en las otras zonas, mientras dura el evento
Juego.V4.ponerBase = Juego.ponerEnemigos
function Juego.ponerEnemigos(n)
    Juego.V4.ponerBase(n)
    local prob = (G.zona == 3 or G.zona == 5) and 0.5 or ((n >= 4 and Juego.V4.EV.activo()) and 0.2 or 0)
    if rnd() < prob then Ene.nuevo("meteorin", 20 + rnd() * 150, 30 + rnd() * 60) end
end
Juego.V4.actualizarBase = Juego.actualizar
function Juego.actualizar(dt)
    local V4 = Juego.V4
    local cine = V3.cine
    V4.actualizarBase(dt)
    if cine or V3.cine then return end
    V4.armT = max(0, V4.armT - dt)
    if V3.dd and G.fase ~= "intro" then
        V4.EV.lluvia(dt, 10)
        if V3.dd.fase == "cuenta" then
            V4.meteoT = V4.meteoT - dt
            if V4.meteoT <= 0 then   -- llegan METEORINES (2 a la vez)
                V4.meteoT = 8 + rnd() * 4
                local n = 0
                for i = 1, #ENE do if ENE[i].activo and ENE[i].tipo == "meteorin" then n = n + 1 end end
                if n < 2 and Ene.nuevo("meteorin", 20 + rnd() * 150, TOP + 6, true) then avisar("UN METEORIN!", C.naranja, 1.4) end
            end
        end
    end
    local cerrados = false
    for i = 1, #V4.cofres do
        local k = V4.cofres[i]
        k.t = k.t + dt
        if not k.abierto then
            if not P.muerto and k.t > 0.4 and solapan(k, P) then V4.abrirCofre(k) else cerrados = true end
        end
    end
    -- el piso espera hasta 6 segundos a que abras el cofre (y si no, se abre solo)
    if cerrados and G.fase == "limpio" then
        if V4.espera == 0 then avisar("ABRE EL COFRE!", C.amarillo, 2) end
        V4.espera = V4.espera + dt
        if V4.espera < 6 then G.faseT = min(G.faseT, 0.5)
        else for i = 1, #V4.cofres do V4.abrirCofre(V4.cofres[i]) end end
    end
    if #V4.objetos > 0 then V4.actualizarObjetos(dt) end
end

-- ---------------------------------------------------------------- dibujo
Juego.V4.loteBase = Dibujo.loteJuego
function Dibujo.loteJuego()
    local V4 = Juego.V4
    if #V4.cofres > 0 or #V4.objetos > 0 then   -- atras de los enemigos
        lote:clear()
        for i = 1, #V4.cofres do
            local k = V4.cofres[i]
            if not k.abierto then
                spr("cofre_" .. k.tipo, k.x - 1, k.y - 1)
                if floor(tiempo * 3 + i) % 8 == 0 then caja(k.x + 3, k.y + 1, 1, 1, 1, 1, 1, 1); caja(k.x + 10, k.y + 7, 1, 1, 1, 1, 1, 0.9) end
            else
                spr("cofreA_" .. k.tipo, k.x - 1, k.y - 1)
                if k.t < 0.7 then   -- la tapa vuela y sale luz
                    local col, f = V4.PAL_COFRE[k.tipo].K, k.t / 0.7
                    caja(k.x + 2 - f * 3, k.y - 22 * (1 - f * 0.4) + 2, 10 + f * 6, 22 * (1 - f * 0.4), col[1], col[2], col[3], 0.4 * (1 - f))
                    sprRot("cofreT_" .. k.tipo, k.x + 7 - f * 12, k.y - sin(f * pi) * 18, -f * 5, 1 - f * 0.6)
                end
            end
        end
        for i = 1, #V4.objetos do
            local o = V4.objetos[i]
            if o.t > 3 or floor(o.t * 8) % 2 == 0 then
                if o.tipo == "torreta" then spr("v4_torreta", o.x - 1, o.y - 1, o.dir < 0)
                else spr("v4_trampolin", o.x - 1, o.y - 1 - ((o.sal > 0) and 2 or 0)) end
            end
        end
        lg.setColor(1, 1, 1, 1); lg.draw(lote)
    end
    V4.loteBase()
    for i = 1, #TIROS do   -- fueguito de las BALAS DE PLANETA
        local t = TIROS[i]
        if t.activo and t.v4 then
            lg.setColor(1, 0.55, 0.12, 0.9); lg.rectangle("fill", floor(t.x - t.vx * 0.02), floor(t.y) + 1, 3, 2)
            lg.setColor(1, 0.9, 0.35, 1); lg.rectangle("fill", floor(t.x) + 1, floor(t.y) + 1, 2, 2)
        end
    end
    if V3.dd and not V3.cine then V4.EV.dibujarLluvia(W, H) end
    lg.setColor(1, 1, 1, 1)
end
-- abajo a la izquierda: el bloque elegido, la municion de planeta y las bombas
Juego.V4.juegoBase = Dibujo.juego
function Dibujo.juego()
    local V4 = Juego.V4
    V4.juegoBase()
    if V3.cine or G.fase == "resultado" then return end
    local F = V4.FJ
    local x = 10
    if V4.hayBloques() then
        local id = V4.BLOQUES[V4.bloque]
        local q = Q["v4_" .. id]
        local e = min(1, 8 / q.h, 10 / q.w)
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", x, H - 8, 26, 8)
        lg.setColor(1, 1, 1, 1); lg.draw(ARTE.img, q.quad, x + 1, H - 8, 0, e, e)
        texto(V3.numero(F.cantidad(id)), x + 14, H - 6, 1, C.blanco)
        x = x + 29
    end
    local b = F.cantidad("balas_planeta")
    if b > 0 then
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", x, H - 8, 22, 8)
        lg.setColor(1, 0.55, 0.12, 1); lg.rectangle("fill", x + 2, H - 6, 4, 4)
        texto(V3.numero(b), x + 9, H - 6, 1, C.naranja)
        x = x + 25
    end
    local d = F.cantidad("bomba_ds")
    if d > 0 then
        lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", x, H - 8, 18, 8)
        lg.setColor(0.8, 0.25, 1, 1); lg.circle("fill", x + 4, H - 4, 3, 8)
        texto(V3.numero(d), x + 10, H - 6, 1, C.rosa)
    end
    -- la ARMADURA lista se ve como un brillo alrededor de NEVABOT
    if not P.muerto and P.globoT <= 0 and V4.armaduraLista() then
        color(F.tiene("armadura_ds") and C.morado or V4.METEORO, 0.45 + 0.2 * sin(tiempo * 4))
        lg.circle("line", floor(P.x) + 4, floor(P.y) + 5, 9, 14)
    end
    lg.setColor(1, 1, 1, 1)
end
-- TITULO: la barra de record tambien dice lo del evento y las novedades
Juego.V4.tituloBase = Dibujo.titulo
function Dibujo.titulo()
    local V4 = Juego.V4
    V4.tituloBase()
    local fase = floor(tiempo / 3) % 4
    if fase == 0 then return end
    local s, col
    if fase == 1 then
        s = V4.EV.textoAviso()
        col = V4.EV.activo() and ((floor(tiempo * 3) % 2 == 0) and C.rojo or C.amarillo) or C.gris
    else s = V4.NOVEDAD[fase - 1]; col = (fase == 2) and C.naranja or C.cian end
    lg.setColor(0.02, 0.03, 0.08, 1); lg.rectangle("fill", 0, 149, W, 11)
    textoCentro(s, 152, 1, col)
end
Juego.V4.pausaBase = Dibujo.pausa
function Dibujo.pausa()
    Juego.V4.pausaBase()
    lg.setColor(0, 0, 0, 0.6); lg.rectangle("fill", 0, 164, W, 10)
    textoCentro(Juego.V4.EV.textoAviso(), 167, 1, Juego.V4.EV.activo() and C.naranja or C.gris)
end

-- ---------------------------------------------------------------- (4.0) OPTIMIZACION
-- los menus se dibujan en uno si y uno no de los cuadros (30 por segundo): el trabajo baja a la mitad
-- y no se nota. Si cambia la pantalla o la opcion, se dibuja al instante.
Juego.V4.MENUS = {titulo = true, zonas = true, taller = true, estrellas = true, pausa = true}
Juego.V4.ult = {}
function Juego.V4.menuIgual()
    local u = Juego.V4.ult
    local igual = u.e == G.estado and u.a == G.sel and u.b == G.zonaSel and u.c == G.tallerSel and u.d == G.pausaSel and u.av == G.aviso
    u.e, u.a, u.b, u.c, u.d, u.av = G.estado, G.sel, G.zonaSel, G.tallerSel, G.pausaSel, G.aviso
    return igual
end
Juego.V4.dibujoBase = love.draw
function love.draw()
    local V4 = Juego.V4
    local igual = V4.menuIgual()
    V4.nCuadro = V4.nCuadro + 1
    local LG = Juego.LG   -- con el cartel o la pantalla de LOGROS se dibuja siempre (si no, parpadean)
    if igual and V4.MENUS[G.estado] and V4.nCuadro % 2 == 0 and not LG.cartel and not LG.estaAbierta() then
        lg.clear(0, 0, 0, 1)
        lg.setColor(1, 1, 1, 1)
        lg.draw(canvas, offX, offY, 0, escala, escala)
        return
    end
    V4.dibujoBase()
end
-- (antes) el TALLER partia el texto de abajo en renglones (tablas nuevas) en cada cuadro
Juego.V4.envolverBase, Juego.V4.renglones = envolver, {}
envolver = function(s, ancho)
    local k = s .. "|" .. ancho
    local c = Juego.V4.renglones[k]
    if not c then c = Juego.V4.envolverBase(s, ancho); Juego.V4.renglones[k] = c end
    return c
end

-- ---------------------------------------------------------------- botones: FORJA y BLOQUES
function Juego.V4.yApretado()
    for i = 1, #JOYS do local j = JOYS[i]; if j:isConnected() and j:isGamepad() and j:isGamepadDown("y") then return true end end
    return false
end
Juego.V4.accionBase = accion
accion = function(a)
    local V4, e = Juego.V4, G.estado
    if a == "bloque" or (a == "x" and e == "juego" and V4.yApretado()) then
        if e ~= "juego" then return end
        if V4.hayBloques() then V4.usarBloque(); return end
        if a == "bloque" then avisar("FABRICA BLOQUES EN LA FORJA", C.gris, 1.6); return end
        a = "x"   -- sin bloques, Y sigue siendo la bomba de nieve (como antes)
    end
    if a == "x" and e == "juego" and G.entrada.abajo and not V3.cine and V4.bombaDS() then return end
    if (a == "x" and e == "taller") or ((a == "a" or a == "start") and e == "titulo" and OPCIONES[G.sel] == "FORJA")
        or (a == "a" and e == "pausa" and PAUSA_OPS[G.pausaSel] == "FORJA") then
        sonar(SFX.menu); V4.FJ.pantalla(); return
    end
    V4.accionBase(a)
end
table.insert(OPCIONES, 4, "FORJA")                -- despues del TALLER
table.insert(PAUSA_OPS, #PAUSA_OPS - 1, "FORJA")  -- antes de LOGROS
BOT.tallerJ[#BOT.tallerJ + 1] = {"X", "FORJA"}; BOT.tallerM[#BOT.tallerM + 1] = {"X", "FORJA"}

-- ---------------------------------------------------------------- LOGROS de la 4.0 (los revisa Juego.LGX.revisar)
function Juego.V4.revisarLogros(LG)
    local F = Juego.V4.FJ
    if not F then return end
    LG.progreso("forja_1", F.fabricadas or 0)
    LG.progreso("forja_10", F.fabricadas or 0)
    if F.tiene("canon_ds") then LG.ganar("canon_ds") end
    LG.progreso("meteoros", F.material("meteototal"))
end

-- ---------------------------------------------------------------- LA FORJA: iconos y recetas
function Juego.V4.icono(id, x, y, e, col)
    local q = Q[id]
    e = e or 1
    if col then lg.setColor(col[1], col[2], col[3], 1) else lg.setColor(1, 1, 1, 1) end
    lg.draw(ARTE.img, q.quad, floor(x + 8 - q.w * e / 2), floor(y + 8 - q.h * e / 2), 0, e, e)
    lg.setColor(1, 1, 1, 1)
end
Juego.V4.ICONO = {
    canon_planeta = function(x, y) Juego.V4.icono("armaG", x, y, 1.3, {1, 0.65, 0.35}) end,
    canon_ds = function(x, y) lg.setColor(1, 0.35, 0.6, 0.35); lg.circle("fill", x + 8, y + 8, 8); Juego.V4.icono("armaG", x, y, 1.3, {0.9, 0.45, 1}) end,
    taladro_ds = function(x, y) Juego.V4.icono("bolaGig", x, y, 1, {0.95, 0.5, 1}) end,
    armadura_planeta = function(x, y) Juego.V4.icono("capa", x, y, 1.5, {1, 0.65, 0.35}) end,
    armadura_ds = function(x, y) Juego.V4.icono("capa", x, y, 1.5, {0.95, 0.5, 1}) end,
    botas_cohete = function(x, y) Juego.V4.icono("botas", x, y, 1.4, {1, 0.7, 0.4}) end,
    balas_planeta = function(x, y) Juego.V4.icono("tiroG", x, y, 1.6, {1, 0.6, 0.2}) end,
    bomba_ds = function(x, y) Juego.V4.icono("bombaN", x, y, 1.5, {0.9, 0.4, 1}) end,
    corazon_planeta = function(x, y) Juego.V4.icono("corazon", x, y, 1.5, {1, 0.7, 0.4}) end,
    bloque = function(x, y) Juego.V4.icono("v4_bloque", x, y, 1.5) end,
    torreta = function(x, y) Juego.V4.icono("v4_torreta", x, y, 1.1) end,
    trampolin = function(x, y) Juego.V4.icono("v4_trampolin", x, y, 1.1) end,
    vender_meteoro = function(x, y) Juego.V4.icono("v4_meteoro", x - 3, y - 2); Juego.V4.icono("moneda1", x + 3, y + 3) end,
    cristalizar = function(x, y) Juego.V4.icono("v4_meteoro", x - 3, y + 2); Juego.V4.icono("doomsita", x + 3, y - 2) end,
}
Juego.V4.RECETAS = {
    {id = "canon_planeta", nombre = "CANON DE PLANETA", cat = "ARMAS", txt = "TUS TIROS LLEVAN 30% MAS NIEVE", costo = {meteoro = 6, monedas = 40}},
    {id = "canon_ds", nombre = "CANON DOOMSITA", cat = "ARMAS", txt = "80% MAS NIEVE Y ATRAVIESA", costo = {doomsita = 30, meteoro = 12}, requiere = "canon_planeta"},
    {id = "taladro_ds", nombre = "TALADRO DOOMSITA", cat = "TALADROS", txt = "BOLAS: +2 REBOTES Y +3 A JEFES", costo = {doomsita = 15, meteoro = 6}},
    {id = "armadura_planeta", nombre = "ARMADURA DE PLANETA", cat = "ARMADURAS", txt = "AGUANTA 1 GOLPE EN CADA PISO", costo = {meteoro = 8, monedas = 60}},
    {id = "armadura_ds", nombre = "ARMADURA DOOMSITA", cat = "ARMADURAS", txt = "AGUANTA 1 GOLPE CADA 15 SEGUNDOS", costo = {doomsita = 25, meteoro = 10}, requiere = "armadura_planeta"},
    {id = "botas_cohete", nombre = "BOTAS COHETE", cat = "ARMADURAS", txt = "CORRES 15% MAS RAPIDO", costo = {meteoro = 5, monedas = 40}},
    {id = "balas_planeta", nombre = "BALAS DE PLANETA", cat = "MUNICION", txt = "B: CADA TIRO LLEVA DOBLE NIEVE", costo = {meteoro = 1, monedas = 15}, cuantos = 20, max = 60},
    {id = "bomba_ds", nombre = "BOMBA DOOMSITA", cat = "MUNICION", txt = "ABAJO+X: TUMBA A TODOS", costo = {doomsita = 10, meteoro = 2}, cuantos = 2, max = 6},
    {id = "corazon_planeta", nombre = "CORAZON DE PLANETA", cat = "MUNICION", txt = "TE SALVA EN TU ULTIMA VIDA", costo = {meteoro = 3, monedas = 30}, cuantos = 1, max = 3},
    {id = "bloque", nombre = "BLOQUE DE PLANETA", cat = "BLOQUES", txt = "Y: PLATAFORMA PARA SUBIR", costo = {meteoro = 1, monedas = 8}, cuantos = 6, max = 24},
    {id = "torreta", nombre = "TORRETA DE CRISTAL", cat = "BLOQUES", txt = "Y: TIRA NIEVE SOLA 20 SEGUNDOS", costo = {meteoro = 3, monedas = 30}, cuantos = 2, max = 6},
    {id = "trampolin", nombre = "TRAMPOLIN", cat = "BLOQUES", txt = "Y: SALTAS MUY ALTO ENCIMA", costo = {meteoro = 1, monedas = 12}, cuantos = 3, max = 9},
    {id = "vender_meteoro", nombre = "VENDER PEDAZO", cat = "OBJETOS", txt = "TE DAN 8 MONEDAS POR CADA UNO", costo = {meteoro = 1}, repetir = true},
    {id = "cristalizar", nombre = "CRISTALIZAR DOOMSITA", cat = "OBJETOS", txt = "4 PEDAZOS: 1 DOOMSITA", costo = {meteoro = 4, monedas = 60}, repetir = true},
}
for _, r in ipairs(Juego.V4.RECETAS) do r.icono = Juego.V4.ICONO[r.id] end
function Juego.V4.alFabricar(id)
    if not save then return end
    if id == "vender_meteoro" then save.monedas = min(999999, save.monedas + 8)
    elseif id == "cristalizar" then save.doomsita = min(99999, (save.doomsita or 0) + 1)
    else for k, b in ipairs(Juego.V4.BLOQUES) do if b == id then Juego.V4.bloque = k end end end
    guardar()
end
Juego.V4.FJ = require("forja")
Juego.V4.FJ.iniciar({
    juego = "nevabot", ancho = W, alto = H,
    materiales = {
        {id = "doomsita", nombre = "DOOMSITA", corto = "DOOMSITA", col = {1, 0.35, 0.6},
         tener = function() return save and save.doomsita or 0 end,
         gastar = function(n) if save then save.doomsita = max(0, (save.doomsita or 0) - n) end end},
        {id = "meteoro", nombre = "PEDAZO DE PLANETA", corto = "PLANETA", col = Juego.V4.METEORO},   -- lo guarda la FORJA
        {id = "monedas", nombre = "MONEDAS", corto = "MONEDAS", col = C.amarillo,
         tener = function() return save and save.monedas or 0 end,
         gastar = function(n) if save then save.monedas = max(0, save.monedas - n) end end},
    },
    recetas = Juego.V4.RECETAS,
    sonarMenu = function() sonar(SFX.menu) end,
    alFabricar = Juego.V4.alFabricar,
    fondo = function() Dibujo.fondoMenu() end,
    colores = {amarillo = C.amarillo, panel = C.panel, oscuro = C.oscuro, fondo = {0.03, 0.04, 0.1}},
})
Juego.V4.FJ.enganchar()
-- (4.0) fin

-- MaximotOS: MENU RAPIDO (SELECT en la consola, F1 en la PC): seguir, guardar, cargar, brillo, volumen, salir, apagar
require("menurapido").poner({nombre = "NEVABOT", guardar = function() guardar() end})
